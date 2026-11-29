from enum import StrEnum

from pydantic import BaseModel, Field


class ItemStatus(StrEnum):
    clear = "clear"
    unclear = "unclear"
    missing = "missing"
    conflicting = "conflicting"


class ActionItem(BaseModel):
    id: str
    category: str
    status: ItemStatus
    source_phrase: str | None
    display_text: str
    spoken_text: str
    date: str | None = None
    time: str | None = None
    amount: str | None = None
    risk: str | None = None


class ClarifyingQuestion(BaseModel):
    item_id: str
    prompt: str
    source_phrase: str
    choices: list[str] = Field(default_factory=list)


class Extraction(BaseModel):
    context: str
    emergency: bool
    items: list[ActionItem]
    questions: list[ClarifyingQuestion] = Field(default_factory=list)
    sample_mode: bool = False


class ExtractRequest(BaseModel):
    transcript: str = Field(min_length=1, max_length=20000)


class AnswerRequest(BaseModel):
    transcript: str = Field(min_length=1, max_length=20000)
    item_id: str
    answer: str = Field(min_length=1, max_length=2000)
    extraction: Extraction | None = None


class CorrectionRequest(BaseModel):
    extraction: Extraction
    item_id: str
    field: str
    value: str | None


class CorrectionResponse(BaseModel):
    extraction: Extraction
    undo: Extraction


class TranscriptionResponse(BaseModel):
    transcript: str
    language: str
    sample_mode: bool


class TtsRequest(BaseModel):
    text: str = Field(min_length=1, max_length=2000)
    language: str


class TtsResponse(BaseModel):
    provider: str
    audio_base64: str | None = None
    content_type: str | None = None
