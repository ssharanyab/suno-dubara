from fastapi import APIRouter, File, HTTPException, UploadFile

from app.config import settings
from datetime import datetime, timedelta

from app.schemas import (
    AnswerRequest,
    AskRequest,
    AskResponse,
    ReminderTimeRequest,
    ReminderTimeResponse,
    CorrectionRequest,
    CorrectionResponse,
    ExtractRequest,
    TtsRequest,
    TtsResponse,
    TranscriptionResponse,
)
from app.services.audio import prepare_audio_chunks
from app.services.providers import answer_item, ask, correction, extract, reminder_time_from_model, speech, transcribe
from app.services.reminder_time import IST, parse_reminder_time
from app.services.slots import is_off_topic
from app.services.dates import clarify_ambiguous_weekday, order_questions
from app.services.sample import SAMPLE_TRANSCRIPT, sample_extraction

router = APIRouter(prefix="/api")


@router.post("/transcribe", response_model=TranscriptionResponse)
async def transcribe_audio(file: UploadFile = File(...)):
    if file.content_type not in {"audio/webm", "audio/wav", "audio/x-wav", "audio/wave"}:
        raise HTTPException(415, "Upload a WebM or WAV recording.")
    data = await file.read(settings.max_audio_bytes + 1)
    if len(data) > settings.max_audio_bytes:
        raise HTTPException(413, "Recording is too large; please keep it under two minutes.")
    if not data:
        raise HTTPException(422, "The recording was empty. Try again.")
    chunks = prepare_audio_chunks(data, file.filename or "recording.wav")
    transcript, language, sample_mode = await transcribe(chunks)
    return TranscriptionResponse(transcript=transcript, language=language, sample_mode=sample_mode)


@router.post("/extract")
async def extract_actions(request: ExtractRequest):
    if is_off_topic(request.transcript):
        raise HTTPException(
            422, "I couldn’t find any words about a conversation. Please say it again, close to the phone."
        )
    if not settings.gemini_api_key:
        result = order_questions(clarify_ambiguous_weekday(sample_extraction(), SAMPLE_TRANSCRIPT))
        result.context = f"Sample mode (example, not your recording) — {result.context}"
        return result
    return await extract(request.transcript, request.language)


@router.post("/answer")
async def answer_question(request: AnswerRequest):
    if request.extraction is not None:
        return await answer_item(request.extraction, request.transcript, request.item_id, request.answer)
    if not settings.gemini_api_key:
        result = sample_extraction()
        result.context = "Sample mode — answers are not analyzed without a configured model."
        return result
    combined_transcript = (
        f"Original conversation:\n{request.transcript}\n"
        f"Clarification answer for item {request.item_id} (verbatim):\n{request.answer}"
    )
    return await extract(combined_transcript)


@router.post("/correct", response_model=CorrectionResponse)
async def correct_item(request: CorrectionRequest):
    updated, undo = correction(request.extraction, request.item_id, request.field, request.value)
    return CorrectionResponse(extraction=updated, undo=undo)


@router.post("/tts", response_model=TtsResponse)
async def text_to_speech(request: TtsRequest):
    return await speech(request.text, request.language)


@router.post("/ask", response_model=AskResponse)
async def ask_memory(request: AskRequest):
    return await ask(request)


@router.post("/reminder-time", response_model=ReminderTimeResponse)
async def reminder_time(request: ReminderTimeRequest):
    now = datetime.now(IST)
    parsed = parse_reminder_time(request.text, now)
    if parsed.at is not None:
        return ReminderTimeResponse(at=parsed.at.strftime("%Y-%m-%dT%H:%M"))
    if parsed.needs == "period":
        return ReminderTimeResponse(needs="period")
    try:
        day, time = await reminder_time_from_model(request.text)
    except HTTPException:
        return ReminderTimeResponse(needs="time")  # ask again rather than fail
    try:
        at = datetime.strptime(f"{day} {time}", "%Y-%m-%d %H:%M").replace(tzinfo=IST) if day and time else None
    except ValueError:
        at = None
    # Only a clearly stated, future time within a year is accepted.
    if at is None or at <= now or at > now + timedelta(days=366):
        return ReminderTimeResponse(needs="time")
    return ReminderTimeResponse(at=at.strftime("%Y-%m-%dT%H:%M"))
