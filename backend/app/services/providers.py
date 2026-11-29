import asyncio
import base64
import json
import re

import httpx
from fastapi import HTTPException

from app.config import settings
from app.schemas import ActionItem, Extraction, ItemStatus
from app.services.dates import (
    choice_to_iso,
    clarify_ambiguous_weekday,
    normalize_items,
    order_questions,
)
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
            result = normalize_items(result)
            return order_questions(clarify_ambiguous_weekday(result, transcript))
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


def _replace_item(extraction: Extraction, item: ActionItem) -> Extraction:
    items = [item if existing.id == item.id else existing for existing in extraction.items]
    questions = extraction.questions
    if item.status == ItemStatus.clear:
        questions = [q for q in questions if q.item_id != item.id]
    return normalize_items(extraction.model_copy(update={"items": items, "questions": questions}))


async def answer_item(extraction: Extraction, transcript: str, item_id: str, answer: str) -> Extraction:
    """Apply one clarification answer to exactly one item; every other item is left untouched."""
    target = next((item for item in extraction.items if item.id == item_id), None)
    if target is None:
        raise HTTPException(404, "Action not found.")
    question = next((q for q in extraction.questions if q.item_id == item_id), None)
    if question:
        chosen = next((c for c in question.choices if c.casefold() == answer.strip().casefold()), None)
        iso = choice_to_iso(chosen) if chosen else None
        if iso:
            return _replace_item(extraction, target.model_copy(update={"date": iso, "status": ItemStatus.clear}))
    if not settings.gemini_api_key:
        updated = target.model_copy(
            update={"display_text": f"{target.display_text} (You said: {answer.strip()})", "status": ItemStatus.clear}
        )
        return _replace_item(extraction, updated).model_copy(update={"sample_mode": True})
    prompt = (
        "Update exactly one action item using the user's clarification answer. Do not guess: if the "
        "answer does not clearly resolve the question (for example it is off-topic, inaudible or "
        "'I don't know'), keep status 'unclear' and leave unknown fields null. Keep the same id and "
        "source_phrase. Dates are ISO YYYY-MM-DD in Asia/Kolkata, times are HH:MM 24-hour. Use English "
        "display_text and spoken_text and keep names exactly as spoken. Return only the item as JSON "
        f"matching this schema: {json.dumps(ActionItem.model_json_schema())}\n"
        f"Original conversation:\n{transcript}\n"
        f"Item:\n{target.model_dump_json()}\n"
        f"Question asked:\n{question.prompt if question else 'Clarify this item.'}\n"
        f"User answer (verbatim):\n{answer}"
    )
    url = f"{GEMINI_URL}/v1beta/models/{settings.gemini_model}:generateContent"
    async with httpx.AsyncClient(timeout=60) as client:
        try:
            response = await client.post(
                url,
                headers=_headers(),
                json={
                    "systemInstruction": {"parts": [{"text": "You update one action item without guessing. Return JSON only."}]},
                    "contents": [{"parts": [{"text": prompt}]}],
                    "generationConfig": {"responseMimeType": "application/json", "temperature": 0},
                },
            )
            response.raise_for_status()
            payload = response.json()
            if not isinstance(payload, dict):
                raise ValueError("Invalid Gemini response")
            updated = ActionItem.model_validate_json(_candidate_text(payload))
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as exc:
            raise HTTPException(502, "Could not understand the answer right now; please try again.") from exc
    updated = updated.model_copy(update={"id": target.id, "source_phrase": target.source_phrase})
    return _replace_item(extraction, updated).model_copy(update={"sample_mode": False})
