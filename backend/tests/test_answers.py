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
    # Choices are worked out from today, so the chosen Monday is always in the future.
    extraction = clarify_ambiguous_weekday(sample_extraction(), SAMPLE_TRANSCRIPT)
    choice = next(q for q in extraction.questions if q.item_id == "blood-test").choices[1]
    response = client.post(
        "/api/answer",
        json={
            "transcript": SAMPLE_TRANSCRIPT,
            "item_id": "blood-test",
            "answer": choice,
            "extraction": extraction.model_dump(mode="json"),
        },
    )
    assert response.status_code == 200
    body = response.json()
    items = {item["id"]: item for item in body["items"]}
    assert items["blood-test"]["date"] == choice_to_iso(choice)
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


def test_targeted_answer_outage_keeps_words_in_limited_mode(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    mock_provider_client(monkeypatch, httpx.Response(500, json={}))
    extraction = sample_extraction()
    response = client.post(
        "/api/answer",
        json={"transcript": SAMPLE_TRANSCRIPT, "item_id": "night-tablet", "answer": "Dolo",
              "extraction": extraction.model_dump(mode="json")},
    )
    assert response.status_code == 200
    body = response.json()
    assert body["limited_mode"] is True and body["sample_mode"] is False
    night = next(i for i in body["items"] if i["id"] == "night-tablet")
    assert "(you said: Dolo)" in night["display_text"] and night["status"] == "unclear"
    # every other item is untouched
    assert body["items"][0] == extraction.items[0].model_dump(mode="json")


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
    items = normalize_items(extraction, today=date(2026, 11, 29)).items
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


def test_past_dates_from_the_model_are_not_trusted():
    extraction = Extraction(
        context="", emergency=False,
        items=[ActionItem(id="a", category="document", status=ItemStatus.clear, source_phrase="on Friday",
                          display_text="Bring PAN card", spoken_text="Bring PAN card", date="2025-05-23")],
    )
    item = normalize_items(extraction, today=date(2026, 11, 29)).items[0]
    assert item.date is None and item.status == ItemStatus.unclear
    # ...and the unclear item then gets a question instead of a silent wrong date
    assert order_questions(normalize_items(extraction, today=date(2026, 11, 29))).questions[0].item_id == "a"


def test_prompt_includes_todays_date():
    from app.services.dates import date_context
    text = date_context(date(2026, 11, 29))
    assert "Sunday, 29 November 2026 (2026-11-29)" in text and "kal" in text


def test_priority_matches_free_form_categories():
    from app.services.dates import category_priority
    assert category_priority("medication") == 0
    assert category_priority("payment") == 1
    assert category_priority("medical_test") == 2
    assert category_priority("document_submission") == 3


def test_transient_extraction_failure_is_retried_once(monkeypatch):
    import app.services.providers as providers
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    calls = {"n": 0}
    good = sample_extraction().model_copy(update={"sample_mode": False}).model_dump_json()

    class Flaky:
        async def __aenter__(self): return self
        async def __aexit__(self, *_): return None
        async def post(self, url, **kwargs):
            calls["n"] += 1
            r = httpx.Response(503, json={}) if calls["n"] == 1 else _gemini(good)
            r.request = httpx.Request("POST", url)
            return r

    monkeypatch.setattr(providers.httpx, "AsyncClient", lambda **_: Flaky())
    response = client.post("/api/extract", json={"transcript": SAMPLE_TRANSCRIPT})
    assert response.status_code == 200 and calls["n"] == 2


def test_fallback_questions_ask_for_the_missing_detail():
    from app.services.dates import fallback_question
    med = ActionItem(id="m", category="medication", status=ItemStatus.unclear, source_phrase="dusri raat ko",
                     display_text="Take second tablet at night", spoken_text="x")
    pay = ActionItem(id="p", category="payment", status=ItemStatus.unclear, source_phrase="fees bharni hai",
                     display_text="Pay fees", spoken_text="x")
    assert "name of the medicine" in fallback_question(med) and "dusri raat ko" in fallback_question(med)
    assert "how much" in fallback_question(pay)


def _blood_item(phrase: str) -> Extraction:
    return Extraction(context="", emergency=False, items=[
        ActionItem(id="b", category="medical_test", status=ItemStatus.clear, source_phrase=phrase,
                   display_text="Blood test", spoken_text="Blood test", date="2026-11-30")])


def test_next_weekday_in_hindi_and_hinglish_is_clarified():
    for transcript, phrase in [
        ("ब्लड टेस्ट नेक्स्ट मंडे।", "ब्लड टेस्ट नेक्स्ट मंडे"),
        ("ब्लड टेस्ट अगले सोमवार को है।", "ब्लड टेस्ट"),
        ("Blood test agle somvar hai.", "Blood test agle somvar"),
    ]:
        result = clarify_ambiguous_weekday(_blood_item(phrase), transcript, today=date(2026, 11, 29))
        assert result.items[0].date is None and result.items[0].status == ItemStatus.unclear, transcript
        q = result.questions[0]
        assert q.prompt == "Which Monday did they mean?"
        assert q.choices == ["Monday, 30 November 2026", "Monday, 7 December 2026"]


def test_plain_weekday_without_next_is_left_alone():
    result = clarify_ambiguous_weekday(_blood_item("Blood test on Monday"), "Blood test on Monday.", today=date(2026, 11, 29))
    assert result.questions == [] and result.items[0].date == "2026-11-30"


def test_guessed_date_is_removed_from_wording_when_asking():
    ext = Extraction(context="", emergency=False, items=[ActionItem(
        id="b", category="medical_test", status=ItemStatus.clear, source_phrase="ब्लड टेस्ट नेक्स्ट मंडे",
        display_text="Blood test on 2026-12-07", spoken_text="Blood test on 2026-12-07", date="2026-12-07")])
    item = clarify_ambiguous_weekday(ext, "ब्लड टेस्ट नेक्स्ट मंडे।", today=date(2026, 11, 30)).items[0]
    assert item.display_text == "Blood test" and item.date is None
