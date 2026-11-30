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


class ClarifyingQuestion(BaseModel):
    item_id: str = Field(min_length=1, max_length=128)
    prompt: str = Field(min_length=1, max_length=2000)
    source_phrase: str = Field(min_length=1, max_length=2000)
    choices: list[str] = Field(default_factory=list, max_length=10)


class Extraction(BaseModel):
    context: str = Field(max_length=4000)
    emergency: bool
    items: list[ActionItem] = Field(max_length=50)
    questions: list[ClarifyingQuestion] = Field(default_factory=list, max_length=50)
    sample_mode: bool = False


class ExtractRequest(BaseModel):
    transcript: str = Field(min_length=1, max_length=20000)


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
