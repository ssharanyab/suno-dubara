from datetime import date, datetime

import httpx
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.schemas import AskRecord, AskRequest, AskResponse, AskSource
from app.services.dates import clarify_ambiguous_weekday
from app.services.providers import _verify_ask
from app.services.reminder_time import IST, parse_reminder_time
from app.services.sample import SAMPLE_TRANSCRIPT, sample_extraction
from tests.test_api import mock_provider_client

client = TestClient(app)
NOW = datetime(2026, 12, 12, 21, 30, tzinfo=IST)  # Saturday evening


def _gemini(text: str) -> httpx.Response:
    return httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": text}]}}]})


# ---------------- reminder time ----------------


@pytest.mark.parametrize(
    "text, expected",
    [
        ("Mujhe kal shaam 6 baje yaad dilana", datetime(2026, 12, 13, 18, 0, tzinfo=IST)),
        ("कल सुबह 8 बजे", datetime(2026, 12, 13, 8, 0, tzinfo=IST)),
        ("tomorrow at 6 pm", datetime(2026, 12, 13, 18, 0, tzinfo=IST)),
        ("parso subah saade 7 baje", datetime(2026, 12, 14, 7, 30, tzinfo=IST)),
        ("Monday 9:15 am", datetime(2026, 12, 14, 9, 15, tzinfo=IST)),
        ("kal raat 10 baje", datetime(2026, 12, 13, 22, 0, tzinfo=IST)),
        ("kal dopahar 2 baje", datetime(2026, 12, 13, 14, 0, tzinfo=IST)),
        ("kal 18:30", datetime(2026, 12, 13, 18, 30, tzinfo=IST)),
    ],
)
def test_reminder_phrases(text, expected):
    assert parse_reminder_time(text, NOW).at == expected


def test_ambiguous_part_of_day_is_asked_not_guessed():
    parsed = parse_reminder_time("kal 6 baje yaad dilana", NOW)
    assert parsed.at is None and parsed.needs == "period"


def test_no_time_and_past_time_are_rejected():
    assert parse_reminder_time("yaad dilana", NOW).needs == "time"
    assert parse_reminder_time("aaj subah 8 baje", NOW).at is None  # already past


def test_reminder_endpoint_uses_parser_without_model(monkeypatch):
    monkeypatch.setattr(
        "app.services.providers.httpx.AsyncClient",
        lambda **_: (_ for _ in ()).throw(AssertionError("model must not be called")),
    )
    body = client.post("/api/reminder-time", json={"text": "kal shaam 6 baje", "language": "hi"}).json()
    assert body["at"].endswith("T18:00") and body["needs"] is None
    assert client.post("/api/reminder-time", json={"text": "6 baje", "language": "hi"}).json()["needs"] == "period"


# ---------------- ask your memory ----------------


RECORDS = [
    AskRecord(id=1, date="2026-11-30", summary="Doctor visit",
              transcript="Doctor bola subah Crocin 500 khane ke baad leni hai",
              actions=["Take Crocin 500 in the morning after eating"]),
    AskRecord(id=2, date="2026-12-01", summary="Bank visit", transcript="Bring PAN card on Friday",
              actions=["Bring PAN card"]),
]


def test_ask_keeps_only_answers_quoting_saved_words():
    request = AskRequest(question="Doctor ne kaunsi tablet bola tha?", language="hi", records=RECORDS)
    good = AskResponse(found=True, answer="On 30 Nov: Crocin 500 after eating.", spoken_answer="क्रोसिन 500",
                       sources=[AskSource(record_id=1, phrase="Crocin 500 khane ke baad")])
    assert _verify_ask(good, request).found is True
    invented = good.model_copy(update={"sources": [AskSource(record_id=1, phrase="Dolo 650 twice a day")]})
    assert _verify_ask(invented, request).found is False
    unknown_record = good.model_copy(update={"sources": [AskSource(record_id=9, phrase="Crocin 500")]})
    assert _verify_ask(unknown_record, request).found is False


def test_ask_endpoint_with_model(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    reply = AskResponse(found=True, answer="On 30 Nov the doctor said Crocin 500 after eating.",
                        spoken_answer="डॉक्टर ने क्रोसिन 500 खाने के बाद कहा था।",
                        sources=[AskSource(record_id=1, phrase="Crocin 500 khane ke baad")])
    mock = mock_provider_client(monkeypatch, _gemini(reply.model_dump_json()))
    body = client.post("/api/ask", json=AskRequest(question="kaunsi tablet?", language="hi",
                                                   records=RECORDS).model_dump()).json()
    assert body["found"] is True and body["sources"][0]["record_id"] == 1
    prompt = mock.kwargs["json"]["contents"][0]["parts"][0]["text"]
    assert "ONLY these saved conversation records" in prompt and "Devanagari" in prompt


def test_ask_without_key_is_labelled_sample(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", None)
    body = client.post("/api/ask", json=AskRequest(question="PAN card kab?", records=RECORDS).model_dump()).json()
    assert body["sample_mode"] is True and body["sources"][0]["record_id"] == 2


def test_ask_with_no_records():
    body = client.post("/api/ask", json={"question": "kya baaki hai?", "records": []}).json()
    assert body["found"] is False


# ---------------- spoken Hindi questions ----------------


def test_monday_question_has_hindi_spoken_version():
    result = clarify_ambiguous_weekday(sample_extraction(), SAMPLE_TRANSCRIPT, today=date(2026, 12, 12), language="hi")
    q = next(q for q in result.questions if q.item_id == "blood-test")
    assert q.prompt == "Which Monday did they mean?"
    assert q.spoken_prompt == "कौन सा सोमवार? 14 तारीख़ वाला, या 21 तारीख़ वाला?"


def test_extract_prompt_asks_for_hindi_spoken_prompts(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    monkeypatch.setattr("app.routes.api.settings.gemini_api_key", "test-key")
    mock = mock_provider_client(monkeypatch, _gemini(sample_extraction().model_copy(update={"sample_mode": False}).model_dump_json()))
    client.post("/api/extract", json={"transcript": SAMPLE_TRANSCRIPT, "language": "hi"})
    prompt = mock.kwargs["json"]["contents"][0]["parts"][0]["text"]
    assert "spoken_prompt" in prompt and "Devanagari" in prompt
