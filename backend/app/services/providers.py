import asyncio
import json
import re

import httpx
from fastapi import HTTPException

from app.config import settings
from app.schemas import Extraction
from app.services.dates import clarify_ambiguous_weekday
from app.services.sample import SAMPLE_TRANSCRIPT, sample_extraction

SARVAM_URL = "https://api.sarvam.ai"


async def transcribe(chunks: list[tuple[bytes, str]]) -> tuple[str, str, bool]:
    if not settings.sarvam_api_key:
        return SAMPLE_TRANSCRIPT, "hi", True
    transcripts = []
    language = "en"
    async with httpx.AsyncClient(timeout=60) as client:
        for index, (data, name) in enumerate(chunks, 1):
            response = None
            for attempt in range(2):
                try:
                    response = await client.post(
                        f"{SARVAM_URL}/speech-to-text",
                        headers={"api-subscription-key": settings.sarvam_api_key},
                        data={"model": "saaras:v4", "mode": "codemix", "language_code": "unknown"},
                        files={"file": (name, data, "audio/wav")},
                    )
                    if response.status_code == 429 or response.status_code >= 500:
                        if attempt == 0:
                            await asyncio.sleep(0.4)
                            continue
                    response.raise_for_status()
                    break
                except httpx.HTTPError as exc:
                    if attempt == 0:
                        await asyncio.sleep(0.4)
                        continue
                    raise HTTPException(502, f"Transcription failed on audio segment {index}; retry the recording.") from exc
            if response is None or response.is_error:
                raise HTTPException(502, f"Transcription failed on audio segment {index}; retry the recording.")
            try:
                result = response.json()
            except ValueError as exc:
                raise HTTPException(502, f"Transcription returned an invalid response for segment {index}; retry the recording.") from exc
            text = result.get("transcript", "").strip()
            if not text:
                raise HTTPException(502, f"Audio segment {index} was unclear; retry the recording.")
            transcripts.append(text)
            reported_language = result.get("language_code", "")
            if index == 1:
                is_hindi = (
                    reported_language.startswith("hi")
                    or any("\u0900" <= char <= "\u097f" for char in text)
                    or re.search(r"\b(hai|hain|bola|boli|subah|raat|khane|len[ai])\b", text, re.IGNORECASE)
                )
                language = "hi" if is_hindi else "en"
    return " ".join(transcripts), language, False


def _verify_sources(extraction: Extraction, transcript: str) -> Extraction:
    for item in extraction.items:
        if item.source_phrase and item.source_phrase.casefold() not in transcript.casefold():
            raise HTTPException(502, "The analysis included a phrase that was not in the recording; please retry.")
    for question in extraction.questions:
        if question.source_phrase.casefold() not in transcript.casefold():
            raise HTTPException(502, "The analysis included a phrase that was not in the recording; please retry.")
    return extraction


async def extract(transcript: str) -> Extraction:
    if not settings.llm_api_key or not settings.llm_model:
        return sample_extraction()
    schema = Extraction.model_json_schema()
    prompt = (
        "Extract only actions explicitly supported by this transcript. Preserve exact source phrases, "
        "use null for unknown values, use English display_text/spoken_text, flag unclear or conflicting "
        "details, and ask at most five questions. Dates use Asia/Kolkata. Return JSON matching this schema: "
        f"{json.dumps(schema)}\nTranscript:\n{transcript}"
    )
    async with httpx.AsyncClient(timeout=45) as client:
        try:
            response = await client.post(
                f"{settings.llm_base_url}/chat/completions",
                headers={"Authorization": f"Bearer {settings.llm_api_key}"},
                json={
                    "model": settings.llm_model,
                    "response_format": {"type": "json_object"},
                    "messages": [
                        {"role": "system", "content": "You extract conversation actions without guessing."},
                        {"role": "user", "content": prompt},
                    ],
                },
            )
            response.raise_for_status()
            body = response.json()["choices"][0]["message"]["content"]
            result = _verify_sources(Extraction.model_validate_json(body), transcript)
            return clarify_ambiguous_weekday(result, transcript)
        except (httpx.HTTPError, KeyError, ValueError) as exc:
            raise HTTPException(502, "Conversation analysis failed; your recording is safe to retry.") from exc


async def speech(text: str, language: str) -> dict:
    if not settings.sarvam_api_key:
        return {"provider": "browser", "audio_base64": None, "content_type": None}
    language_code = "hi-IN" if language == "hi" else "en-IN"
    async with httpx.AsyncClient(timeout=45) as client:
        try:
            response = await client.post(
                f"{SARVAM_URL}/text-to-speech",
                headers={"api-subscription-key": settings.sarvam_api_key},
                json={
                    "text": text,
                    "language_code": language_code,
                    "speaker": "shubh",
                    "model": "bulbul:v3",
                },
            )
            response.raise_for_status()
            audio = response.json()["audios"][0]
            return {"provider": "sarvam", "audio_base64": audio, "content_type": "audio/wav"}
        except (httpx.HTTPError, KeyError, IndexError) as exc:
            raise HTTPException(502, "Speech playback failed; please retry.") from exc


def correction(extraction: Extraction, item_id: str, field: str, value: str | None) -> tuple[Extraction, Extraction]:
    allowed = {"display_text", "spoken_text", "date", "time", "amount", "source_phrase", "status"}
    if field not in allowed:
        raise HTTPException(422, "That field cannot be edited.")
    previous = extraction.model_copy(deep=True)
    target = next((item for item in extraction.items if item.id == item_id), None)
    if target is None:
        raise HTTPException(404, "Action not found.")
    try:
        updated = type(target).model_validate({**target.model_dump(), field: value})
    except ValueError as exc:
        raise HTTPException(422, "That correction is not valid for this item.") from exc
    new_items = [updated if item.id == item_id else item for item in extraction.items]
    return extraction.model_copy(update={"items": new_items}), previous
