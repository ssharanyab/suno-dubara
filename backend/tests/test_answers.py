from datetime import date

import httpx
from fastapi.testclient import TestClient

from app.main import app
from app.schemas import ActionItem, ClarifyingQuestion, Extraction, ItemStatus
from app.services.dates import choice_to_iso, clarify_ambiguous_weekday, normalize_items, order_questions
from app.services.sample import SAMPLE_TRANSCRIPT, sample_extraction
from tests.test_api import mock_provider_client

client = TestClient(app)


def _gemini(text: str) -> httpx.Response:
    return httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": text}]}}]})


def test_choice_to_iso_parses_question_choices():
    assert choice_to_iso("Monday, 30 November 2026") == "2026-11-30"
    assert choice_to_iso("Monday, 7 December 2026") == "2026-12-07"
    assert choice_to_iso("next week") is None


def test_date_choice_answer_resolves_only_target_without_model(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    monkeypatch.setattr(
        "app.services.providers.httpx.AsyncClient",
        lambda **_: (_ for _ in ()).throw(AssertionError("model must not be called")),
    )
    extraction = sample_extraction()
    response = client.post(
        "/api/answer",
        json={
            "transcript": SAMPLE_TRANSCRIPT,
            "item_id": "blood-test",
            "answer": "Monday, 7 December 2026",
            "extraction": extraction.model_dump(mode="json"),
        },
    )
    assert response.status_code == 200
    body = response.json()
    items = {item["id"]: item for item in body["items"]}
    assert items["blood-test"]["date"] == "2026-12-07"
    assert items["blood-test"]["status"] == "clear"
    assert items["morning-tablet"] == extraction.items[0].model_dump(mode="json")
    assert all(q["item_id"] != "blood-test" for q in body["questions"])


def test_targeted_answer_keeps_id_and_source_and_other_items(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    extraction = sample_extraction()
    model_item = extraction.items[0].model_copy(
        update={"id": "changed", "source_phrase": "invented", "display_text": "Take Crocin after breakfast.",
                "status": ItemStatus.clear, "date": "tomorrow"}
    )
    mock = mock_provider_client(monkeypatch, _gemini(model_item.model_dump_json()))
    response = client.post(
        "/api/answer",
        json={"transcript": SAMPLE_TRANSCRIPT, "item_id": "morning-tablet", "answer": "Crocin",
              "extraction": extraction.model_dump(mode="json")},
    )
    assert response.status_code == 200
    items = response.json()["items"]
    assert items[0]["id"] == "morning-tablet"
    assert items[0]["source_phrase"] == "subah tablet khane ke baad"
    assert items[0]["display_text"] == "Take Crocin after breakfast."
    # an unparseable date is dropped and the item is no longer "clear"
    assert items[0]["date"] is None and items[0]["status"] == "unclear"
    assert items[1:] == [i.model_dump(mode="json") for i in extraction.items[1:]]
    assert "User answer (verbatim):\nCrocin" in mock.kwargs["json"]["contents"][0]["parts"][0]["text"]


def test_targeted_answer_failure_is_retryable_error(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    mock_provider_client(monkeypatch, httpx.Response(500, json={}))
    response = client.post(
        "/api/answer",
        json={"transcript": SAMPLE_TRANSCRIPT, "item_id": "night-tablet", "answer": "Dolo",
              "extraction": sample_extraction().model_dump(mode="json")},
    )
    assert response.status_code == 502
    assert "try again" in response.json()["detail"]


def test_sample_answer_is_labelled(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", None)
    response = client.post(
        "/api/answer",
        json={"transcript": SAMPLE_TRANSCRIPT, "item_id": "night-tablet", "answer": "Dolo",
              "extraction": sample_extraction().model_dump(mode="json")},
    )
    assert response.status_code == 200
    assert response.json()["sample_mode"] is True
    assert "You said: Dolo" in response.json()["items"][1]["display_text"]


def test_normalize_items_drops_non_iso_dates_and_times():
    extraction = Extraction(
        context="", emergency=False,
        items=[ActionItem(id="a", category="deadline", status=ItemStatus.clear, source_phrase="x",
                          display_text="d", spoken_text="d", date="next Monday", time="9am"),
               ActionItem(id="week-date", category="deadline", status=ItemStatus.clear, source_phrase="x",
                          display_text="d", spoken_text="d", date="2026-W49-1"),
               ActionItem(id="b", category="deadline", status=ItemStatus.clear, source_phrase="y",
                          display_text="d", spoken_text="d", date="2026-12-01", time="09:00")],
    )
    items = normalize_items(extraction).items
    assert (items[0].date, items[0].time, items[0].status) == (None, None, ItemStatus.unclear)
    assert (items[1].date, items[1].status) == (None, ItemStatus.unclear)
    assert (items[2].date, items[2].time, items[2].status) == ("2026-12-01", "09:00", ItemStatus.clear)


def test_questions_are_ordered_medicine_money_deadline_and_capped():
    items = [
        ActionItem(id=f"i{n}", category=cat, status=ItemStatus.unclear, source_phrase=f"p{n}",
                   display_text=f"t{n}", spoken_text=f"t{n}")
        for n, cat in enumerate(["other", "deadline", "money", "medicine", "other", "other"])
    ]
    extraction = Extraction(context="", emergency=False, items=items,
                            questions=[ClarifyingQuestion(item_id="i1", prompt="When?", source_phrase="p1")])
    questions = order_questions(extraction).questions
    assert [q.item_id for q in questions] == ["i3", "i2", "i1", "i0", "i4"]


def test_sample_monday_question_on_29_november_2026():
    result = clarify_ambiguous_weekday(sample_extraction(), SAMPLE_TRANSCRIPT, today=date(2026, 11, 29))
    question = next(q for q in result.questions if q.item_id == "blood-test")
    assert question.choices == ["Monday, 30 November 2026", "Monday, 7 December 2026"]


def test_sample_extract_endpoint_has_monday_choices(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.gemini_api_key", None)
    body = client.post("/api/extract", json={"transcript": "anything"}).json()
    assert body["sample_mode"] is True
    assert body["questions"][0]["item_id"] == "morning-tablet"
    assert any(len(q["choices"]) == 2 for q in body["questions"])
