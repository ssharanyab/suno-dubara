import asyncio
import base64
import json
import re

import httpx
from fastapi import HTTPException

from app.config import settings
from app.schemas import Extraction
from app.services.dates import clarify_ambiguous_weekday
from app.services.sample import SAMPLE_TRANSCRIPT, sample_extraction

GEMINI_URL = "https://generativelanguage.googleapis.com"
GEMINI_TTS_MODEL = "gemini-3.8-flash-lite-tts"


def _candidate_text(payload: dict) -> str:
    candidates = payload.get("candidates")
    if not isinstance(candidates, list) or not candidates:
        raise ValueError("Missing Gemini response candidates")
    candidate = candidates[0]
    content = candidate.get("content") if isinstance(candidate, dict) else None
    if not isinstance(content, dict):
        raise ValueError("Missing Gemini response content")
    parts = content.get("parts")
    if not isinstance(parts, list):
        raise ValueError("Missing Gemini response parts")
    return "".join(
        part["text"]
        for part in parts
        if isinstance(part, dict) and isinstance(part.get("text"), str)
    ).strip()


def _headers() -> dict[str, str]:
    if not settings.gemini_api_key:
        raise HTTPException(503, "Gemini is not configured.")
    return {"x-goog-api-key": settings.gemini_api_key}


def _is_hindi(text: str) -> bool:
    return (
        any("\u0900" <= char <= "\u097f" for char in text)
        or bool(
            re.search(
                r"\b(hai|hain|bola|boli|subah|raat|khane|len[ai])\b",
                text,
                re.IGNORECASE,
            )
        )
    )


async def transcribe(chunks: list[tuple[bytes, str]]) -> tuple[str, str, bool]:
    if not chunks:
        return "", "en", False
    if not settings.gemini_api_key:
        return SAMPLE_TRANSCRIPT, "hi", True

    transcripts = []
    language = "en"
    language_detected = False
    url = f"{GEMINI_URL}/v1beta/models/{settings.gemini_model}:generateContent"
    prompt = (
        "Transcribe only words that are actually spoken. Preserve the wording, "
        "names, Hindi/Hinglish words, and script exactly as heard; do not translate, "
        "paraphrase, clean up, or add speaker labels. If there is no speech, return "
        "an empty response."
    )
    async with httpx.AsyncClient(timeout=90) as client:
        for index, (data, _) in enumerate(chunks, 1):
            payload = None
            for attempt in range(2):
                try:
                    response = await client.post(
                        url,
                        headers=_headers(),
                        json={
                            "systemInstruction": {"parts": [{"text": prompt}]},
                            "contents": [
                                {
                                    "parts": [
                                        {
                                            "inline_data": {
                                                "mime_type": "audio/wav",
                                                "data": base64.b64encode(data).decode("ascii"),
                                            }
                                        }
                                    ]
                                }
                            ],
                            "generationConfig": {"temperature": 0},
                        },
                    )
                    if (response.status_code == 429 or response.status_code >= 500) and attempt == 0:
                        await asyncio.sleep(0.4)
                        continue
                    response.raise_for_status()
                    payload = response.json()
                    break
                except (httpx.HTTPError, ValueError) as exc:
                    if attempt == 0:
                        await asyncio.sleep(0.4)
                        continue
                    raise HTTPException(
                        502,
                        f"Transcription failed on audio segment {index}; retry the recording.",
                    ) from exc
            if not isinstance(payload, dict):
                raise HTTPException(
                    502,
                    f"Transcription returned an invalid response for segment {index}; retry the recording.",
                )
            try:
                text = _candidate_text(payload)
            except ValueError as exc:
                raise HTTPException(
                    502,
                    f"Transcription returned an invalid response for segment {index}; retry the recording.",
                ) from exc
            if text:
                transcripts.append(text)
                if not language_detected:
                    language = "hi" if _is_hindi(text) else "en"
                    language_detected = True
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
    if not settings.gemini_api_key:
        return sample_extraction()
    schema = Extraction.model_json_schema()
    prompt = (
        "Extract only actions explicitly supported by this transcript. Every source_phrase and question "
        "source_phrase must be copied verbatim as a contiguous substring from this transcript; never "
        "combine separate phrases. Preserve exact source phrases, "
        "use null for unknown values, use English display_text/spoken_text, flag unclear or conflicting "
        "details, and ask at most five questions. Dates use Asia/Kolkata. Return JSON matching this schema: "
        f"{json.dumps(schema)}\nTranscript:\n{transcript}"
    )
    url = f"{GEMINI_URL}/v1beta/models/{settings.gemini_model}:generateContent"
    async with httpx.AsyncClient(timeout=60) as client:
        try:
            response = await client.post(
                url,
                headers=_headers(),
                json={
                    "systemInstruction": {
                        "parts": [
                            {
                                "text": "You extract conversation actions without guessing. Return JSON only."
                            }
                        ]
                    },
                    "contents": [{"parts": [{"text": prompt}]}],
                    "generationConfig": {
                        "responseMimeType": "application/json",
                        "temperature": 0,
                    },
                },
            )
            response.raise_for_status()
            payload = response.json()
            if not isinstance(payload, dict):
                raise ValueError("Invalid Gemini response")
            result = Extraction.model_validate_json(_candidate_text(payload))
            result = result.model_copy(update={"sample_mode": False})
            _verify_sources(result, transcript)
            return clarify_ambiguous_weekday(result, transcript)
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as exc:
            raise HTTPException(502, "Conversation analysis failed; your recording is safe to retry.") from exc


async def speech(text: str, language: str) -> dict:
    if not settings.gemini_api_key:
        return {"provider": "browser", "audio_base64": None, "content_type": None}
    async with httpx.AsyncClient(timeout=60) as client:
        try:
            response = await client.post(
                f"{GEMINI_URL}/v1beta/interactions",
                headers=_headers(),
                json={
                    "model": GEMINI_TTS_MODEL,
                    "input": [
                        {
                            "type": "user_input",
                            "content": [
                                {
                                    "type": "text",
                                    "text": text,
                                    "annotations": [
                                        {
                                            "type": "speech_metadata",
                                            "style": (
                                                "Hindi pronunciation"
                                                if language == "hi"
                                                else "English pronunciation"
                                            ),
                                        }
                                    ],
                                }
                            ],
                        }
                    ],
                    "response_format": {"type": "audio"},
                    "generation_config": {
                        "speech_config": [{"voice": "Kore"}],
                    },
                },
            )
            response.raise_for_status()
            payload = response.json()
            steps = payload.get("steps") if isinstance(payload, dict) else None
            if not isinstance(steps, list):
                raise ValueError("Invalid Gemini speech response")
            audio_data = next(
                (
                    block.get("data")
                    for step in steps
                    if isinstance(step, dict) and isinstance(step.get("content"), list)
                    for block in step["content"]
                    if isinstance(block, dict)
                    and block.get("type") == "audio"
                    and isinstance(block.get("data"), str)
                ),
                None,
            )
            if not audio_data:
                raise ValueError("Missing Gemini speech audio")
            base64.b64decode(audio_data, validate=True)
            return {
                "provider": "gemini",
                "audio_base64": audio_data,
                "content_type": "audio/wav",
            }
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as exc:
            raise HTTPException(502, "Speech playback failed; the text is still available.") from exc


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
