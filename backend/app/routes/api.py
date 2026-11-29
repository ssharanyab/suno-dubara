from fastapi import APIRouter, File, HTTPException, UploadFile

from app.config import settings
from app.schemas import (
    AnswerRequest,
    CorrectionRequest,
    CorrectionResponse,
    ExtractRequest,
    TtsRequest,
    TtsResponse,
    TranscriptionResponse,
)
from app.services.audio import prepare_audio_chunks
from app.services.providers import correction, extract, speech, transcribe
from app.services.sample import sample_extraction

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
    if not settings.gemini_api_key:
        result = sample_extraction()
        result.context = "Sample mode — this is an example, not analysis of your recording."
        return result
    return await extract(request.transcript)


@router.post("/answer")
async def answer_question(request: AnswerRequest):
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
