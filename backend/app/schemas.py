from enum import StrEnum

from pydantic import BaseModel, Field


class ItemStatus(StrEnum):
    clear = "clear"
    unclear = "unclear"
    missing = "missing"
    conflicting = "conflicting"


class ActionItem(BaseModel):
    id: str = Field(min_length=1, max_length=128)
    category: str = Field(min_length=1, max_length=80)
    status: ItemStatus
    source_phrase: str | None = Field(max_length=2000)
    display_text: str = Field(min_length=1, max_length=2000)
    spoken_text: str = Field(min_length=1, max_length=2000)
    date: str | None = Field(default=None, max_length=64)
    time: str | None = Field(default=None, max_length=64)
    amount: str | None = Field(default=None, max_length=500)
    risk: str | None = Field(default=None, max_length=500)
    # "How I checked this": written by the server's own checks, never taken from the model.
    checks: list[str] = Field(default_factory=list, max_length=12)


class ClarifyingQuestion(BaseModel):
    item_id: str = Field(min_length=1, max_length=128)
    prompt: str = Field(min_length=1, max_length=2000)
    source_phrase: str = Field(min_length=1, max_length=2000)
    choices: list[str] = Field(default_factory=list, max_length=10)
    spoken_prompt: str | None = Field(default=None, max_length=2000)
    slot: str | None = Field(default=None, max_length=40)  # the empty field this question fills


class Extraction(BaseModel):
    context: str = Field(max_length=4000)
    emergency: bool
    items: list[ActionItem] = Field(max_length=50)
    questions: list[ClarifyingQuestion] = Field(default_factory=list, max_length=50)
    sample_mode: bool = False
    limited_mode: bool = False  # read with simple rules because no AI model was available
    # Gaps that do not block a reminder (medicine name, dose, food, documents, amount): listed for
    # the person to ask the doctor or check later, not asked aloud.
    ask_later: list[ClarifyingQuestion] = Field(default_factory=list, max_length=50)


class ExtractRequest(BaseModel):
    transcript: str = Field(min_length=1, max_length=20000)
    language: str | None = Field(default=None, max_length=8)


class AnswerRequest(BaseModel):
    transcript: str = Field(min_length=1, max_length=20000)
    item_id: str = Field(min_length=1, max_length=128)
    answer: str = Field(min_length=1, max_length=2000)
    extraction: Extraction | None = None


class CorrectionRequest(BaseModel):
    extraction: Extraction
    item_id: str = Field(min_length=1, max_length=128)
    field: str = Field(min_length=1, max_length=40)
    value: str | None = Field(max_length=2000)


class CorrectionResponse(BaseModel):
    extraction: Extraction
    undo: Extraction


class TranscriptionResponse(BaseModel):
    transcript: str
    language: str
    sample_mode: bool


class TtsRequest(BaseModel):
    text: str = Field(min_length=1, max_length=2000)
    language: str = Field(min_length=1, max_length=16)


class TtsResponse(BaseModel):
    provider: str
    audio_base64: str | None = None
    content_type: str | None = None


class AskRecord(BaseModel):
    id: int
    date: str = Field(max_length=40)
    summary: str = Field(default="", max_length=4000)
    transcript: str = Field(default="", max_length=4000)
    actions: list[str] = Field(default_factory=list, max_length=30)


class AskRequest(BaseModel):
    question: str = Field(min_length=1, max_length=1000)
    language: str = Field(default="en", max_length=8)
    records: list[AskRecord] = Field(default_factory=list, max_length=25)


class AskSource(BaseModel):
    record_id: int
    phrase: str = Field(min_length=1, max_length=1000)


class AskResponse(BaseModel):
    found: bool
    answer: str = Field(max_length=2000)
    spoken_answer: str = Field(max_length=2000)
    sources: list[AskSource] = Field(default_factory=list, max_length=5)
    sample_mode: bool = False
    limited_mode: bool = False


class ReminderTimeRequest(BaseModel):
    text: str = Field(min_length=1, max_length=500)
    language: str = Field(default="en", max_length=8)


class ReminderTimeResponse(BaseModel):
    at: str | None = None  # local Asia/Kolkata time, YYYY-MM-DDTHH:MM
    needs: str | None = None  # "time" or "period" when it must ask again
