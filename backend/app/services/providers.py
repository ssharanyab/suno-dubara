import asyncio
import os
import base64
import json
import re
from collections import OrderedDict

import httpx
from fastapi import HTTPException

from app.config import settings
from app.schemas import ActionItem, AskRequest, AskResponse, AskSource, Extraction, ItemStatus
from app.services.dates import (
    choice_to_iso,
    clarify_ambiguous_weekday,
    date_context,
    normalize_items,
    order_questions,
)
from app.services.sample import SAMPLE_TRANSCRIPT, sample_extraction

GEMINI_URL = "https://generativelanguage.googleapis.com"
GEMINI_TTS_MODEL = os.getenv("GEMINI_TTS_MODEL") or "gemini-3.8-flash-lite-tts"  # flash-tts: only 10 requests/day on the free tier
GEMINI_TTS_VOICE = os.getenv("GEMINI_TTS_VOICE") or "Kore"


def speech_style(language: str) -> str:
    """Ask for a warm, natural human delivery rather than a flat read-out."""
    accent = "a natural Indian Hindi speaker" if language == "hi" else "a natural Indian English speaker"
    return (
        f"Speak like {accent}: warm, calm and caring, at an unhurried conversational pace, "
        "like a kind family member helping an older person. Natural intonation and pauses, not robotic."
    )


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


async def _retry_once(make_call):
    """One automatic retry for transient model failures (rate limits, 5xx, malformed JSON)."""
    try:
        return await make_call()
    except HTTPException as exc:
        if exc.status_code != 502:
            raise
        await asyncio.sleep(0.6)
        return await make_call()


async def extract(transcript: str, language: str | None = None) -> Extraction:
    if not settings.gemini_api_key:
        return sample_extraction()
    return await _retry_once(lambda: _extract_once(transcript, language))


def _spoken_rule(language: str | None) -> str:
    if language == "hi":
        return (
            " For every question also give spoken_prompt: the same question in simple spoken Hindi, "
            "written in Devanagari, under 15 words, polite and calm; keep medicine and person names as said."
        )
    return " Set spoken_prompt to null."


async def _extract_once(transcript: str, language: str | None = None) -> Extraction:
    schema = Extraction.model_json_schema()
    prompt = (
        "Extract only actions explicitly supported by this transcript. Every source_phrase and question "
        "source_phrase must be copied verbatim as a contiguous substring from this transcript; never "
        "combine separate phrases. Preserve exact source phrases, "
        "use null for unknown values, use English display_text/spoken_text, flag unclear or conflicting "
        "details. For every item whose status is not clear, add one entry to questions with that item_id, a short, specific question in simple English asking for exactly the missing or unclear detail (for example the medicine name, the dose, the time, which date, or how much), and choices only when the transcript itself offers alternatives; at most five questions." + _spoken_rule(language) + " " + date_context() + " Return JSON matching this schema: "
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
            return order_questions(clarify_ambiguous_weekday(result, transcript, language=language))
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as exc:
            raise HTTPException(502, "Conversation analysis failed; your recording is safe to retry.") from exc


# Generated speech by (language, text). The free TTS tier allows only a few requests a day,
# and the app repeats the same phrases (headlines, questions after a reload), so reuse them.
SPEECH_CACHE_SIZE = 128
_speech_cache: "OrderedDict[tuple[str, str], dict]" = OrderedDict()
_speech_in_flight: dict[tuple[str, str], "asyncio.Future[dict]"] = {}


async def speech(text: str, language: str) -> dict:
    if not settings.gemini_api_key:
        return {"provider": "browser", "audio_base64": None, "content_type": None}
    key = (language, text)
    if key in _speech_cache:
        _speech_cache.move_to_end(key)
        return _speech_cache[key]
    pending = _speech_in_flight.get(key)
    if pending is not None:
        return await asyncio.shield(pending)
    task = asyncio.ensure_future(_generate_speech(text, language))
    _speech_in_flight[key] = task
    try:
        result = await task
    finally:
        _speech_in_flight.pop(key, None)
    _speech_cache[key] = result
    if len(_speech_cache) > SPEECH_CACHE_SIZE:
        _speech_cache.popitem(last=False)
    return result


async def _generate_speech(text: str, language: str) -> dict:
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
                                            "style": speech_style(language),
                                        }
                                    ],
                                }
                            ],
                        }
                    ],
                    "response_format": {"type": "audio"},
                    "generation_config": {
                        "speech_config": [{"voice": GEMINI_TTS_VOICE}],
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
        except httpx.HTTPStatusError as exc:
            if exc.response.status_code == 429:
                raise HTTPException(429, "Spoken replies are paused for now; the text is still available.") from exc
            raise HTTPException(502, "Speech playback failed; the text is still available.") from exc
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
        "source_phrase. Times are HH:MM 24-hour. " + date_context() + " Use English "
        "display_text and spoken_text and keep names exactly as spoken. Return only the item as JSON "
        f"matching this schema: {json.dumps(ActionItem.model_json_schema())}\n"
        f"Original conversation:\n{transcript}\n"
        f"Item:\n{target.model_dump_json()}\n"
        f"Question asked:\n{question.prompt if question else 'Clarify this item.'}\n"
        f"User answer (verbatim):\n{answer}"
    )
    updated = await _retry_once(lambda: _answer_once(prompt))
    updated = updated.model_copy(update={"id": target.id, "source_phrase": target.source_phrase})
    return _replace_item(extraction, updated).model_copy(update={"sample_mode": False})


async def _answer_once(prompt: str) -> ActionItem:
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
            return ActionItem.model_validate_json(_candidate_text(payload))
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as exc:
            raise HTTPException(502, "Could not understand the answer right now; please try again.") from exc


# ---------------- ask your memory ----------------


def _record_text(record) -> str:
    return "\n".join([record.summary, record.transcript, *record.actions])


def _keyword_answer(request: AskRequest) -> AskResponse:
    """Sample mode: a plain word-overlap search, clearly labelled."""
    q = set(re.findall(r"[\w\u0900-\u097F]{3,}", request.question.casefold()))
    best, score = None, 0
    for record in request.records:
        words = set(re.findall(r"[\w\u0900-\u097F]{3,}", _record_text(record).casefold()))
        if len(q & words) > score:
            best, score = record, len(q & words)
    if best is None:
        return AskResponse(found=False, answer="Not found in your saved conversations.",
                           spoken_answer="", sources=[], sample_mode=True)
    phrase = (best.actions[0] if best.actions else best.summary or best.transcript)[:300]
    return AskResponse(found=True, answer=f"From {best.date}: {phrase}", spoken_answer=phrase,
                       sources=[AskSource(record_id=best.id, phrase=phrase)], sample_mode=True)


def _verify_ask(result: AskResponse, request: AskRequest) -> AskResponse:
    """Only answers backed by a phrase that really is in a saved record survive."""
    by_id = {r.id: _record_text(r).casefold() for r in request.records}
    sources = [s for s in result.sources if s.record_id in by_id and s.phrase.casefold() in by_id[s.record_id]]
    if not result.found or not sources:
        return AskResponse(found=False, answer="Not found in your saved conversations.",
                           spoken_answer="", sources=[], sample_mode=False)
    return result.model_copy(update={"sources": sources, "sample_mode": False})


async def ask(request: AskRequest) -> AskResponse:
    if not request.records:
        return AskResponse(found=False, answer="There are no saved conversations yet.", spoken_answer="", sources=[])
    if not settings.gemini_api_key:
        return _keyword_answer(request)
    return await _retry_once(lambda: _ask_once(request))


async def _ask_once(request: AskRequest) -> AskResponse:
    records = json.dumps([r.model_dump() for r in request.records], ensure_ascii=False)
    spoken = ("in simple spoken Hindi written in Devanagari, under 25 words" if request.language == "hi"
              else "in simple spoken English, under 25 words")
    prompt = (
        "Answer the user's question using ONLY these saved conversation records. Never guess or add "
        "anything that is not in them. If the records do not answer it, set found to false. "
        "answer: a short plain English answer that names the date of the record. "
        f"spoken_answer: the same answer {spoken}. sources: for each record used, its id and a phrase "
        "copied verbatim (a contiguous substring) from that record's summary, transcript or actions. "
        "Medicines: add that a doctor or pharmacist should confirm. " + date_context() +
        f" Return JSON matching this schema: {json.dumps(AskResponse.model_json_schema())}\n"
        f"Records:\n{records}\nQuestion (verbatim):\n{request.question}"
    )
    url = f"{GEMINI_URL}/v1beta/models/{settings.gemini_model}:generateContent"
    async with httpx.AsyncClient(timeout=60) as client:
        try:
            response = await client.post(
                url,
                headers=_headers(),
                json={
                    "systemInstruction": {"parts": [{"text": "You answer only from the given records. Return JSON only."}]},
                    "contents": [{"parts": [{"text": prompt}]}],
                    "generationConfig": {"responseMimeType": "application/json", "temperature": 0},
                },
            )
            response.raise_for_status()
            payload = response.json()
            if not isinstance(payload, dict):
                raise ValueError("Invalid Gemini response")
            result = AskResponse.model_validate_json(_candidate_text(payload))
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as exc:
            raise HTTPException(502, "Could not search your conversations right now; please try again.") from exc
    return _verify_ask(result, request)


# ---------------- reminder time (model fallback) ----------------


async def reminder_time_from_model(text: str) -> tuple[str | None, str | None]:
    """Returns (date, time) as YYYY-MM-DD and HH:MM, or None for anything not clearly said."""
    if not settings.gemini_api_key:
        return None, None
    prompt = (
        "Read when the user wants to be reminded. " + date_context() +
        " Return JSON {\"date\": \"YYYY-MM-DD\" or null, \"time\": \"HH:MM\" 24-hour or null}. "
        "Use null when the day or the part of the day (morning or evening) is not clear; never guess.\n"
        f"User (verbatim): {text}"
    )
    url = f"{GEMINI_URL}/v1beta/models/{settings.gemini_model}:generateContent"
    async with httpx.AsyncClient(timeout=30) as client:
        try:
            response = await client.post(
                url,
                headers=_headers(),
                json={
                    "contents": [{"parts": [{"text": prompt}]}],
                    "generationConfig": {"responseMimeType": "application/json", "temperature": 0},
                },
            )
            response.raise_for_status()
            data = json.loads(_candidate_text(response.json()))
            return data.get("date"), data.get("time")
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError, AttributeError) as exc:
            raise HTTPException(502, "Could not understand the time right now; please try again.") from exc
