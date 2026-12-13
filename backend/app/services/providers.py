import asyncio
from datetime import datetime
from zoneinfo import ZoneInfo
import os
import base64
import json
import hashlib
import io
import re
import time
import wave
from pathlib import Path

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
from app.services import hinglish
from app.services.slots import apply_deterministic, rule_based_extract

GEMINI_URL = "https://generativelanguage.googleapis.com"
_IST = ZoneInfo("Asia/Kolkata")
# Natural voice: each Gemini TTS model has its own small free daily quota, so they are tried in turn
# (best sounding first). A model that answers 429 is skipped until its quota resets.
GEMINI_TTS_MODELS = [m.strip() for m in (os.getenv("GEMINI_TTS_MODELS") or os.getenv("GEMINI_TTS_MODEL") or
                     "gemini-3.8-flash-tts,gemini-3.8-flash-lite-tts,gemini-3.1-flash-tts-preview,"
                     "gemini-2.5-flash-preview-tts").split(",") if m.strip()]
GEMINI_TTS_VOICE = os.getenv("GEMINI_TTS_VOICE") or "Aoede"  # natural female Hindi, chosen by the team from voice samples; Leda bright, Sulafat warm, Achird male
TTS_CACHE_DIR = Path(os.getenv("TTS_CACHE_DIR") or Path(__file__).resolve().parents[2] / ".tts_cache")
_tts_exhausted: dict[str, float] = {}  # model -> time its quota resets


def speech_style(language: str) -> str:
    """How the line should sound. Sent as a separate style tag, never inside the spoken text
    (inline instructions are sometimes read aloud)."""
    if language == "hi":
        return ("Everyday spoken Hindustani from North India, like a caring granddaughter talking to her "
                "grandmother on the phone: warm, a gentle smile in the voice, relaxed pace, small pauses at commas "
                "and full stops, rising tone on questions. Say English words such as tablet, test or doctor the way "
                "Indians do in Hindi, not with an American accent. Conversational, not a newsreader, not formal "
                "or Sanskritised, not an announcement.")
    return ("Natural Indian English, like a caring grandchild talking to an older relative on the phone: warm, "
            "a gentle smile in the voice, relaxed pace, small pauses at commas, rising tone on questions. "
            "Not a newsreader, not an announcement.")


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
    prompt = (
        "Transcribe only words that are actually spoken. Preserve the wording, "
        "names, Hindi/Hinglish words, and script exactly as heard; do not translate, "
        "paraphrase, clean up, or add speaker labels. If there is no speech, return "
        "an empty response."
    )
    async with httpx.AsyncClient(timeout=90) as client:
        for index, (data, _) in enumerate(chunks, 1):
            payload = None
            last_exc: Exception | None = None
            # Main model twice, then the second model once. A segment is never dropped.
            attempts = [settings.gemini_model, settings.gemini_model] + _models()[1:]
            for attempt, model in enumerate(attempts):
                url = f"{GEMINI_URL}/v1beta/models/{model}:generateContent"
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
                    response.raise_for_status()
                    payload = response.json()
                    break
                except (httpx.HTTPError, ValueError) as exc:
                    last_exc = exc
                    if attempt < len(attempts) - 1:
                        await asyncio.sleep(0.4)
                        continue
                    raise _provider_error(
                        exc, f"Transcription failed on audio segment {index}; retry the recording."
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
            text = _clean_transcript(text)
            if text:
                transcripts.append(text)
                if not language_detected:
                    language = "hi" if _is_hindi(text) else "en"
                    language_detected = True
    return " ".join(transcripts), language, False


RETRYABLE = {429, 502, 503, 504}
BUSY = "The service is busy right now. Please wait a minute and try again. Your words are saved."
SLOW = "The service took too long to answer. Please try again. Your words are saved."


def _models() -> list[str]:
    """The main model, then a second model with its own quota."""
    fallback = settings.gemini_fallback_model
    return [settings.gemini_model] + ([fallback] if fallback and fallback != settings.gemini_model else [])


def _provider_error(exc: Exception, message: str) -> HTTPException:
    """Turn a provider failure into a friendly, retryable error."""
    if isinstance(exc, httpx.HTTPStatusError) and exc.response.status_code == 429:
        return HTTPException(429, BUSY, headers={"Retry-After": "30"})
    if isinstance(exc, httpx.TimeoutException):
        return HTTPException(504, SLOW)
    return HTTPException(502, message)


async def _with_models(make_call):
    """Retry the main model once, then try the second model once. Raises the last error."""
    last: HTTPException | None = None
    for index, model in enumerate(_models()):
        try:
            if index == 0:
                return await _retry_once(lambda: make_call(model))
            return await make_call(model)
        except HTTPException as exc:
            if exc.status_code not in RETRYABLE:
                raise
            last = exc
    assert last is not None
    raise last


_NOISE = re.compile(r"[\[\(](?:music|noise|background noise|inaudible|unintelligible|silence|laughs?|"
                    r"applause|crosstalk|no speech)[^\]\)]*[\]\)]", re.IGNORECASE)


def _clean_transcript(text: str) -> str:
    """Drop transcription markers such as [music] or (inaudible)."""
    return re.sub(r"\s{2,}", " ", _NOISE.sub(" ", text)).strip()


def _verify_sources(extraction: Extraction, transcript: str) -> Extraction:
    for item in extraction.items:
        if item.source_phrase and item.source_phrase.casefold() not in transcript.casefold():
            raise HTTPException(502, "The analysis included a phrase that was not in the recording; please retry.")
    for question in extraction.questions:
        if question.source_phrase.casefold() not in transcript.casefold():
            raise HTTPException(502, "The analysis included a phrase that was not in the recording; please retry.")
    return extraction


async def _retry_once(make_call):
    """One automatic retry for transient model failures (rate limits, timeouts, 5xx, bad JSON)."""
    try:
        return await make_call()
    except HTTPException as exc:
        if exc.status_code not in RETRYABLE:
            raise
        await asyncio.sleep(0.6)
        return await make_call()


async def extract(transcript: str, language: str | None = None) -> Extraction:
    if not settings.gemini_api_key:
        return sample_extraction()
    try:
        return await _with_models(lambda model: _extract_once(transcript, language, model))
    except HTTPException as exc:
        if exc.status_code not in RETRYABLE:
            raise
        # Limited mode: no model answered, so read the transcript with deterministic rules.
        return _verify_sources(rule_based_extract(transcript, language), transcript)


# How Hindi meant for the ear should be written: everyday words, names as said, numbers as words.
_SPOKEN_HINDI = (
    "natural spoken Hindi as an Indian family member would say it aloud, written in Devanagari; use everyday "
    "words (दवाई, गोली, टेस्ट, डॉक्टर) rather than formal or Sanskritised Hindi; keep medicine and person names "
    "exactly as said; write times, doses and amounts as spoken words (सुबह आठ बजे, दो गोली, पाँच सौ रुपये)"
)


def _spoken_text_rule(language: str | None) -> str:
    if language == "hi":
        return f" spoken_text: the same action in {_SPOKEN_HINDI}, under 20 words,"
    return " English spoken_text,"


def _spoken_rule(language: str | None) -> str:
    if language == "hi":
        return (
            " For every question also give spoken_prompt: the same question in " + _SPOKEN_HINDI +
            ", under 15 words, polite and calm."
        )
    return " Set spoken_prompt to null."


async def _extract_once(transcript: str, language: str | None = None, model: str | None = None) -> Extraction:
    schema = Extraction.model_json_schema()
    prompt = (
        "Extract only actions explicitly supported by this transcript. Every source_phrase and question "
        "source_phrase must be copied verbatim as a contiguous substring from this transcript; never "
        "combine separate phrases. Preserve exact source phrases, "
        "use null for unknown values, use English display_text," + _spoken_text_rule(language) + " flag unclear or conflicting "
        "details. For every item whose status is not clear, add one entry to questions with that item_id, a short, specific question in simple English asking for exactly the missing or unclear detail (for example the medicine name, the dose, the time, which date, or how much), and choices only when the transcript itself offers alternatives; at most five questions." + _spoken_rule(language) + " " + date_context() + " Return JSON matching this schema: "
        f"{json.dumps(schema)}\nTranscript:\n{transcript}"
    )
    url = f"{GEMINI_URL}/v1beta/models/{model or settings.gemini_model}:generateContent"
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
            result = order_questions(clarify_ambiguous_weekday(result, transcript, language=language))
            # Deterministic layer: Python dates and amounts, conflicts, slot questions (riskiest first).
            return _verify_sources(apply_deterministic(result, transcript, language), transcript)
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as exc:
            raise _provider_error(exc, "Conversation analysis failed; your recording is safe to retry.") from exc


def _next_quota_reset(now: float | None = None) -> float:
    """Gemini free quotas reset at midnight US Pacific time."""
    pacific = ZoneInfo("America/Los_Angeles")
    current = datetime.fromtimestamp(now or time.time(), pacific)
    midnight = current.replace(hour=0, minute=0, second=0, microsecond=0)
    from datetime import timedelta
    return (midnight + timedelta(days=1)).timestamp()


def _retry_after(response: httpx.Response, now: float | None = None) -> float:
    """Seconds until Google will accept this model again. A per-minute limit says a few seconds and
    the daily quota says hours; without either hint, assume the daily quota (midnight US Pacific)."""
    now = now or time.time()
    try:
        error = response.json().get("error", {})
    except ValueError:
        error = {}
    for detail in error.get("details", []) if isinstance(error, dict) else []:
        delay = detail.get("retryDelay") if isinstance(detail, dict) else None
        if isinstance(delay, str) and (m := re.fullmatch(r"([\d.]+)s", delay)):
            return float(m.group(1))
    message = error.get("message", "") if isinstance(error, dict) else ""
    m = re.search(r"retry in (?:(\d+)h)?(?:(\d+)m)?(?:([\d.]+)s)?", message)
    if m and any(m.groups()):
        hours, minutes, seconds = (float(g) if g else 0.0 for g in m.groups())
        return hours * 3600 + minutes * 60 + seconds
    return _next_quota_reset(now) - now


def _wav_bytes(data: bytes) -> bytes:
    """Gemini returns WAV or raw 24 kHz 16-bit mono PCM; browsers need WAV."""
    if data[:4] == b"RIFF":
        return data
    out = io.BytesIO()
    with wave.open(out, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(24000)
        w.writeframes(data)
    return out.getvalue()


def _wav_seconds(data: bytes) -> float:
    try:
        with wave.open(io.BytesIO(data)) as w:
            return w.getnframes() / float(w.getframerate())
    except (wave.Error, EOFError, ZeroDivisionError):
        return 0.0


def _plausible_length(seconds: float, text: str) -> bool:
    """Reject audio far longer than the text: a sign the model also spoke its style instructions."""
    return 0.2 < seconds <= 4.0 + 0.2 * len(text)


def _tts_cache_path(text: str, language: str) -> Path:
    key = hashlib.sha256(f"v2|{GEMINI_TTS_VOICE}|{language}|{speech_style(language)}|{text}".encode()).hexdigest()
    return TTS_CACHE_DIR / f"{key[:40]}.wav"


def _audio_from_interaction(payload: dict) -> bytes:
    steps = payload.get("steps") if isinstance(payload, dict) else None
    if not isinstance(steps, list):
        raise ValueError("Invalid Gemini speech response")
    audio_data = next(
        (
            block.get("data")
            for step in steps
            if isinstance(step, dict) and isinstance(step.get("content"), list)
            for block in step["content"]
            if isinstance(block, dict) and block.get("type") == "audio" and isinstance(block.get("data"), str)
        ),
        None,
    )
    if not audio_data:
        raise ValueError("Missing Gemini speech audio")
    return base64.b64decode(audio_data, validate=True)


_TTS_NO_STYLE: set[str] = set()  # models that refuse a separate style tag


async def _speak_plain(client: httpx.AsyncClient, model: str, text: str) -> bytes:
    """Older/preview TTS models: the words only, no style text that could be read aloud."""
    response = await client.post(
        f"{GEMINI_URL}/v1beta/models/{model}:generateContent",
        headers=_headers(),
        json={
            "contents": [{"parts": [{"text": text}]}],
            "generationConfig": {
                "responseModalities": ["AUDIO"],
                "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": GEMINI_TTS_VOICE}}},
            },
        },
    )
    response.raise_for_status()
    part = response.json()["candidates"][0]["content"]["parts"][0]["inlineData"]
    return _wav_bytes(base64.b64decode(part["data"], validate=True))


async def _speak_once(client: httpx.AsyncClient, model: str, text: str, language: str) -> bytes:
    if model in _TTS_NO_STYLE:
        return await _speak_plain(client, model, text)
    try:
        return await _speak_styled(client, model, text, language)
    except httpx.HTTPStatusError as exc:
        if exc.response.status_code == 400 and "not supported" in exc.response.text:
            _TTS_NO_STYLE.add(model)
            return await _speak_plain(client, model, text)
        raise


async def _speak_styled(client: httpx.AsyncClient, model: str, text: str, language: str) -> bytes:
    response = await client.post(
        f"{GEMINI_URL}/v1beta/interactions",
        headers=_headers(),
        json={
            "model": model,
            "input": [{"type": "user_input", "content": [{
                "type": "text",
                "text": text,
                "annotations": [{"type": "speech_metadata", "style": speech_style(language)}],
            }]}],
            "response_format": {"type": "audio"},
            "generation_config": {"speech_config": [{"voice": GEMINI_TTS_VOICE}]},
        },
    )
    response.raise_for_status()
    return _wav_bytes(_audio_from_interaction(response.json()))


def _speech_result(audio: bytes, source: str) -> dict:
    return {"provider": "gemini", "audio_base64": base64.b64encode(audio).decode("ascii"),
            "content_type": "audio/wav", "cached": source == "cache"}


_speech_in_flight: dict[tuple[str, str], "asyncio.Future[dict]"] = {}


async def speech(text: str, language: str) -> dict:
    """Requests for the same line at the same moment (a prefetch and a replay) share one generation."""
    key = (language, text)
    pending = _speech_in_flight.get(key)
    if pending is not None:
        return await asyncio.shield(pending)
    task = asyncio.ensure_future(_generate_speech(text, language))
    _speech_in_flight[key] = task
    try:
        return await task
    finally:
        _speech_in_flight.pop(key, None)


async def _generate_speech(text: str, language: str) -> dict:
    """Natural Gemini voice. Cached on disk, so a line is generated once and replayed free;
    several TTS models are tried in turn, so one model's daily quota does not end the natural voice."""
    if not settings.gemini_api_key:
        return {"provider": "browser", "audio_base64": None, "content_type": None}
    cache = _tts_cache_path(text, language)
    if cache.exists():
        return _speech_result(cache.read_bytes(), "cache")
    last_exc: Exception | None = None
    async with httpx.AsyncClient(timeout=60) as client:
        for model in GEMINI_TTS_MODELS:
            if _tts_exhausted.get(model, 0) > time.time():
                continue
            for _attempt in range(2):  # a second take if the first one spoke the style aloud
                try:
                    audio = await _speak_once(client, model, text, language)
                except httpx.HTTPStatusError as exc:
                    last_exc = exc
                    if exc.response.status_code == 429:
                        _tts_exhausted[model] = time.time() + _retry_after(exc.response)
                    break  # next model
                except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as exc:
                    last_exc = exc
                    break
                if _plausible_length(_wav_seconds(audio), text):
                    try:
                        TTS_CACHE_DIR.mkdir(parents=True, exist_ok=True)
                        cache.write_bytes(audio)
                    except OSError:
                        pass  # caching is a bonus; the voice still plays
                    return _speech_result(audio, model)
                last_exc = ValueError("Gemini speech audio was not the requested line")
    out_of_quota = isinstance(last_exc, httpx.HTTPStatusError) and last_exc.response.status_code == 429
    if last_exc is None or out_of_quota:  # every model is out of quota for today
        raise HTTPException(429, "The voice is busy right now. Please try again later; the text is still shown.",
                            headers={"Retry-After": "3600"})
    raise HTTPException(502, "Speech playback failed; the text is still available.") from last_exc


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
        "display_text and keep names exactly as spoken. Write spoken_text in the same language and script as the "
        "item's current spoken_text; if that is Hindi, use " + _SPOKEN_HINDI + ". Return only the item as JSON "
        f"matching this schema: {json.dumps(ActionItem.model_json_schema())}\n"
        f"Original conversation:\n{transcript}\n"
        f"Item:\n{target.model_dump_json()}\n"
        f"Question asked:\n{question.prompt if question else 'Clarify this item.'}\n"
        f"User answer (verbatim):\n{answer}"
    )
    try:
        updated = await _with_models(lambda model: _answer_once(prompt, model))
    except HTTPException as exc:
        if exc.status_code not in RETRYABLE:
            raise
        return _rule_answer(extraction, target, question, answer)
    updated = updated.model_copy(update={"id": target.id, "source_phrase": target.source_phrase,
                                         "checks": (target.checks + [f"You answered: “{answer.strip()}”"])[-12:]})
    return _replace_item(extraction, updated).model_copy(update={"sample_mode": False})


def _rule_answer(extraction: Extraction, target: ActionItem, question, answer: str) -> Extraction:
    """Limited mode: fill only what Python can read for sure (a date, an amount or a time)."""
    slot = (question.slot if question else None) or ""
    update: dict = {}
    if slot in ("date", "deadline", "pickup"):
        dates = hinglish.distinct_dates(hinglish.resolve_dates(answer, datetime.now(_IST).date()))
        if len(dates) == 1:
            update = {"date": dates[0].isoformat(), "status": ItemStatus.clear}
    elif slot == "amount":
        found = hinglish.parse_amounts(answer) or [n.value for n in hinglish.parse_numbers(answer)]
        if len(found) == 1:
            update = {"amount": hinglish.format_amount(found[0]), "status": ItemStatus.clear}
    elif slot == "time":
        times = hinglish.parse_times(answer)
        if len(times) == 1:
            update = {"time": times[0], "status": ItemStatus.clear}
    if not update:
        # Keep the person's words with the item; it stays to confirm.
        update = {"display_text": f"{target.display_text} (you said: {answer.strip()})"}
    update["checks"] = (target.checks + [f"You answered: “{answer.strip()}” (read with simple rules)"])[-12:]
    return _replace_item(extraction, target.model_copy(update=update)).model_copy(
        update={"sample_mode": False, "limited_mode": True})


async def _answer_once(prompt: str, model: str | None = None) -> ActionItem:
    url = f"{GEMINI_URL}/v1beta/models/{model or settings.gemini_model}:generateContent"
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
            raise _provider_error(exc, "Could not understand the answer right now; please try again.") from exc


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
    try:
        return await _with_models(lambda model: _ask_once(request, model))
    except HTTPException as exc:
        if exc.status_code not in RETRYABLE:
            raise
        return _keyword_answer(request).model_copy(update={"sample_mode": False, "limited_mode": True})


async def _ask_once(request: AskRequest, model: str | None = None) -> AskResponse:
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
    url = f"{GEMINI_URL}/v1beta/models/{model or settings.gemini_model}:generateContent"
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
            raise _provider_error(exc, "Could not search your conversations right now; please try again.") from exc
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
