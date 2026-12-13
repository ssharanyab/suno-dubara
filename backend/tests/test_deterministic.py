from datetime import date

import httpx
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.schemas import ActionItem, ClarifyingQuestion, Extraction, ItemStatus
from app.services import hinglish as hg
from app.services.slots import apply_deterministic, detect_category, is_off_topic
from tests.conversations import CASES, check
from tests.test_api import MockAsyncClient

client = TestClient(app)
SUN = date(2026, 12, 13)


async def _no_sleep(*_):
    return None


# ---------------- 20 conversations ----------------


@pytest.mark.parametrize("case", CASES, ids=[c["id"] for c in CASES])
def test_conversation(case):
    assert check(case) == []


# ---------------- numbers and money ----------------


@pytest.mark.parametrize("text, value", [
    ("dedh goli", 1.5), ("dhai sau", 250), ("sawa do", 2.25), ("saade teen sau", 350),
    ("paune do sau", 175), ("do hazaar paanch sau", 2500), ("pandrah", 15), ("pachaas", 50),
    ("ढाई सौ", 250), ("डेढ़ हज़ार", 1500), ("₹2,400", 2400), ("dhai lakh", 250000),
])
def test_hinglish_numbers(text, value):
    assert hg.parse_numbers(text)[0].value == value


def test_amounts_need_a_money_word_and_saath_means_with():
    assert hg.parse_amounts("dhai sau rupaye") == [250]
    assert hg.parse_amounts("pandrah din") == []
    assert hg.parse_numbers("saath mein jana") == []
    assert hg.parse_amounts("saath hazaar rupees") == [60000]
    assert hg.format_amount(250000) == "₹2,50,000"


# ---------------- times and dates ----------------


@pytest.mark.parametrize("text, times", [
    ("shaam 6 baje", ["18:00"]), ("saade 7 baje subah", ["07:30"]), ("raat 10 baje", ["22:00"]),
    ("9:30 am", ["09:30"]), ("6 baje", []), ("dopahar sawa do baje", ["14:15"]),
])
def test_times(text, times):
    assert hg.parse_times(text) == times


def test_kal_and_parso_follow_the_verb():
    assert hg.resolve_dates("kal jana hai", SUN)[0].value == date(2026, 12, 14)
    assert hg.resolve_dates("kal gaye the", SUN)[0].past is True
    ambiguous = hg.resolve_dates("kal bank", SUN)[0]
    assert ambiguous.value is None and ambiguous.choices == [date(2026, 12, 14), date(2026, 12, 12)]
    assert hg.resolve_dates("parso fees bharni hai", SUN)[0].value == date(2026, 12, 15)


def test_next_week_is_vague_and_numbered_days():
    assert hg.resolve_dates("agle hafte report lena", SUN)[0].vague is True
    assert hg.resolve_dates("3 din baad aana", SUN)[0].value == date(2026, 12, 16)
    assert hg.resolve_dates("15 tarikh tak", SUN)[0].value == date(2026, 12, 15)
    assert hg.resolve_dates("5 tarikh ko", SUN)[0].value == date(2027, 1, 5)  # already passed this month
    assert hg.resolve_dates("Friday ko", SUN)[0].value == date(2026, 12, 18)


# ---------------- slots on the model's output ----------------


def test_model_item_missing_medicine_name_gets_risk_first_question():
    transcript = "School mein PTM hai. Gaadi ka kaam 900 rupees ka hai. Subah tablet khane ke baad leni hai."
    extraction = Extraction(context="", emergency=False, items=[
        ActionItem(id="s", category="school", status=ItemStatus.clear, source_phrase="School mein PTM hai",
                   display_text="Parent-teacher meeting at school", spoken_text="PTM"),
        ActionItem(id="g", category="vehicle", status=ItemStatus.clear, source_phrase="Gaadi ka kaam 900 rupees ka hai",
                   display_text="Car repair costs 900 rupees", spoken_text="Car repair"),
        ActionItem(id="m", category="medication", status=ItemStatus.clear,
                   source_phrase="Subah tablet khane ke baad leni hai",
                   display_text="Take the tablet in the morning after food", spoken_text="Take the tablet"),
    ])
    result = apply_deterministic(extraction, transcript, "hi", SUN)
    by_id = {i.id: i for i in result.items}
    assert by_id["m"].status == ItemStatus.missing  # no name: it cannot be "clear"
    assert by_id["s"].status == ItemStatus.missing  # no date for the PTM
    assert by_id["g"].amount == "₹900" and by_id["g"].status == ItemStatus.clear
    # Only the missing date blocks a reminder, so only it is asked aloud; the medicine name goes to
    # the ask-the-doctor list.
    assert [q.item_id for q in result.questions] == ["s"] and result.questions[0].slot == "date"
    q = result.ask_later[0]
    assert q.item_id == "m" and q.slot == "medicine_name" and q.spoken_prompt == "इस दवा का नाम क्या है?"
    assert q.source_phrase == "Subah tablet khane ke baad leni hai"


def test_model_question_is_kept_and_capped_at_five():
    transcript = ". ".join(f"Tablet {n} lena" for n in range(1, 8))
    items = [ActionItem(id=f"t{n}", category="medicine", status=ItemStatus.unclear, source_phrase=f"Tablet {n} lena",
                        display_text="Take a tablet", spoken_text="Take a tablet") for n in range(1, 8)]
    result = apply_deterministic(Extraction(context="", emergency=False, items=items), transcript, "en", SUN)
    assert result.questions == []  # no tablet lacks a day or time
    assert len(result.ask_later) == 7 and all(q.slot == "medicine_name" for q in result.ask_later)


def test_detect_category():
    assert detect_category("KYC ke liye PAN card") == "bank"
    assert detect_category("Blood test parso") == "health"
    assert detect_category("brake ka kaam") == "garage"
    assert detect_category("hello there") == "other"


# ---------------- errors and the fallback chain ----------------


def test_off_topic_speech_is_a_friendly_retryable_error():
    for text in ["hmm", "[music]", "ok ok la", "(inaudible) haan"]:
        assert is_off_topic(text), text
        r = client.post("/api/extract", json={"transcript": text})
        assert r.status_code == 422 and "say it again" in r.json()["detail"]
    assert not is_off_topic("Crocin")


def _wav_chunk():
    return [(b"RIFF....WAVEfmt ", "part-0.wav")]


def test_transcription_rate_limit_is_friendly_429_after_both_models(monkeypatch):
    from app.services import providers
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(providers.asyncio, "sleep", _no_sleep)
    calls = []

    class Busy(MockAsyncClient):
        async def post(self, url, **kwargs):
            calls.append(url.split("/models/")[1].split(":")[0])
            return await super().post(url, **kwargs)

    monkeypatch.setattr(providers.httpx, "AsyncClient", lambda **_: Busy(httpx.Response(429, json={})))
    import asyncio
    with pytest.raises(Exception) as err:
        asyncio.run(providers.transcribe(_wav_chunk()))
    assert err.value.status_code == 429 and err.value.headers["Retry-After"] == "30"
    assert "busy" in err.value.detail and "saved" in err.value.detail
    assert calls == ["gemini-3.1-flash-lite", "gemini-3.1-flash-lite", "gemini-3.5-flash-lite"]


def test_transcription_timeout_is_friendly_504(monkeypatch):
    from app.services import providers
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(providers.asyncio, "sleep", _no_sleep)

    class Slow(MockAsyncClient):
        async def post(self, url, **kwargs):
            raise httpx.ReadTimeout("slow", request=httpx.Request("POST", url))

    monkeypatch.setattr(providers.httpx, "AsyncClient", lambda **_: Slow(None))
    import asyncio
    with pytest.raises(Exception) as err:
        asyncio.run(providers.transcribe(_wav_chunk()))
    assert err.value.status_code == 504 and "took too long" in err.value.detail


def test_second_model_answers_when_main_model_is_rate_limited(monkeypatch):
    from app.services import providers
    from app.services.sample import SAMPLE_TRANSCRIPT, sample_extraction
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr("app.routes.api.settings.gemini_api_key", "test-key")
    monkeypatch.setattr(providers.asyncio, "sleep", _no_sleep)
    good = sample_extraction().model_copy(update={"sample_mode": False}).model_dump_json()
    calls = []

    class Mixed(MockAsyncClient):
        async def post(self, url, **kwargs):
            model = url.split("/models/")[1].split(":")[0]
            calls.append(model)
            self.response = (httpx.Response(429, json={}) if model == "gemini-3.1-flash-lite" else
                             httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": good}]}}]}))
            return await super().post(url, **kwargs)

    monkeypatch.setattr(providers.httpx, "AsyncClient", lambda **_: Mixed(None))
    body = client.post("/api/extract", json={"transcript": SAMPLE_TRANSCRIPT}).json()
    assert calls == ["gemini-3.1-flash-lite", "gemini-3.1-flash-lite", "gemini-3.5-flash-lite"]
    assert body["limited_mode"] is False and body["sample_mode"] is False
    assert any(q["slot"] == "medicine_name" or q["item_id"] == "morning-tablet" for q in body["questions"] + body["ask_later"])


def test_noise_markers_are_removed_from_transcripts():
    from app.services.providers import _clean_transcript
    assert _clean_transcript("[music] Doctor bola (inaudible) tablet lo") == "Doctor bola tablet lo"
    assert _clean_transcript("[background noise]") == ""


def test_one_sentence_with_several_model_tasks_keeps_values_on_the_right_task():
    """Found in a live Gemini run: values from a shared sentence must not leak across tasks."""
    garage = "Mechanic ne bola gaadi parso tak ready hogi, kharcha 1500 rupees, nahi 2000 rupees."
    phrase = "gaadi parso tak ready hogi, kharcha 1500 rupees, nahi 2000 rupees"
    ext = Extraction(context="", emergency=False, items=[
        ActionItem(id="ready", category="service", status=ItemStatus.clear, source_phrase=phrase,
                   display_text="Car will be ready by Tuesday", spoken_text="Car ready", date="2026-12-15"),
        ActionItem(id="cost", category="payment", status=ItemStatus.unclear, source_phrase=phrase,
                   display_text="Repair cost is either 1500 or 2000 rupees", spoken_text="Repair cost"),
    ])
    r = apply_deterministic(ext, garage, "hi", SUN)
    by_id = {i.id: i for i in r.items}
    assert by_id["cost"].status == ItemStatus.conflicting
    assert by_id["ready"].status != ItemStatus.conflicting and by_id["ready"].amount is None
    allq = r.questions + r.ask_later
    assert [q.item_id for q in allq].count("cost") == 1
    assert len([q for q in allq if q.prompt.startswith("You mentioned two amounts")]) == 1

    kyc = "Bank wale ne kaha KYC ke liye PAN card aur do photo 15 tarikh tak jama karna hai, fees dhai sau rupaye."
    kphrase = "KYC ke liye PAN card aur do photo 15 tarikh tak jama karna hai, fees dhai sau rupaye"
    ext = Extraction(context="", emergency=False, items=[
        ActionItem(id="docs", category="document_submission", status=ItemStatus.clear, source_phrase=kphrase,
                   display_text="Submit PAN card and two photos for KYC", spoken_text="Submit documents"),
        ActionItem(id="fee", category="payment", status=ItemStatus.clear, source_phrase=kphrase,
                   display_text="Pay 250 rupees fee", spoken_text="Pay fee"),
    ])
    r = apply_deterministic(ext, kyc, "hi", SUN)
    by_id = {i.id: i for i in r.items}
    assert by_id["docs"].amount is None and by_id["fee"].amount == "₹250"
    assert by_id["docs"].date == by_id["fee"].date == "2026-12-15"


def test_task_values_come_from_its_own_words_and_generic_questions_give_way():
    """Found in a live Gemini run: 'kal shaam 6 baje' belonged to the doctor visit, not the tablet."""
    t = "Dolo 650 ek goli subah khane ke baad lena hai, aur kal shaam 6 baje doctor ko dikhana hai."
    from app.schemas import ClarifyingQuestion
    ext = Extraction(context="", emergency=False, items=[
        ActionItem(id="med", category="medication", status=ItemStatus.unclear,
                   source_phrase="Dolo 650 ek goli subah khane ke baad lena hai",
                   display_text="Take one Dolo 650 tablet after breakfast.", spoken_text="Take Dolo", amount="1 tablet",
                   date="2026-12-14"),  # the model borrowed the visit's date
        ActionItem(id="visit", category="appointment", status=ItemStatus.clear,
                   source_phrase="kal shaam 6 baje doctor ko dikhana hai",
                   display_text="Visit the doctor tomorrow at 6:00 PM.", spoken_text="Visit the doctor"),
    ], questions=[ClarifyingQuestion(item_id="med", prompt="About “Dolo 650 ek goli subah khane ke baad lena hai”: what is the name of the medicine, and how much should be taken?",
                                     source_phrase="Dolo 650 ek goli subah khane ke baad lena hai")])
    r = apply_deterministic(ext, t, "hi", SUN)
    by_id = {i.id: i for i in r.items}
    assert by_id["med"].date is None
    assert by_id["visit"].date == "2026-12-14" and by_id["visit"].time == "18:00"
    assert r.questions == []  # name, dose, timing and food are all in the words


def test_garage_ready_task_is_not_asked_for_money():
    t = "Mechanic ne bola gaadi parso tak ready hogi, kharcha 1500 rupees."
    ext = Extraction(context="", emergency=False, items=[
        ActionItem(id="ready", category="service", status=ItemStatus.clear, source_phrase="gaadi parso tak ready hogi",
                   display_text="Car will be ready by Tuesday", spoken_text="Car ready"),
        ActionItem(id="cost", category="payment", status=ItemStatus.clear, source_phrase="kharcha 1500 rupees",
                   display_text="Repair costs 1500 rupees", spoken_text="Repair cost"),
    ])
    r = apply_deterministic(ext, t, "hi", SUN)
    by_id = {i.id: i for i in r.items}
    assert by_id["ready"].date == "2026-12-15" and by_id["ready"].status == ItemStatus.clear
    assert by_id["cost"].amount == "₹1,500" and by_id["cost"].status == ItemStatus.clear
    assert r.questions == []


def test_medical_test_label_is_not_a_medicine():
    assert detect_category("Parso blood test karana hai", "medical test") == "health"
    assert detect_category("Get a blood test done", "medical appointment") == "health"
    assert detect_category("Dolo 650 ek goli raat ko", "medication") == "medicine"


def test_model_conflict_does_not_keep_one_of_the_choices():
    transcript = "Bijli ka bill dhai hazaar hai, nahi teen hazaar, 20 tarikh tak bharna hai."
    item = ActionItem(id="b", category="bill payment", status=ItemStatus.conflicting,
                      source_phrase=transcript.rstrip("."), display_text="Pay the electricity bill",
                      spoken_text="Pay the electricity bill", amount="3000")
    q = ClarifyingQuestion(item_id="b", prompt="Is it 2500 or 3000?", source_phrase=item.source_phrase,
                           choices=["2500", "3000"])
    out = apply_deterministic(Extraction(context="c", emergency=False, items=[item], questions=[q]),
                              transcript, "hi", SUN)
    assert out.items[0].amount is None and out.items[0].status == ItemStatus.conflicting
    assert out.questions == [] and out.ask_later[0].choices == ["2500", "3000"]


def test_emergency_words_set_the_banner_even_if_the_model_missed_them():
    transcript = "Papa ko seene mein dard ho raha hai, kal doctor ke paas jaana hai."
    base = Extraction(context="c", emergency=False, items=[], questions=[])
    assert apply_deterministic(base, transcript, "hi", SUN).emergency is True
    assert apply_deterministic(base, "Kal blood test karana hai.", "hi", SUN).emergency is False


def test_only_day_and_time_questions_are_asked_aloud_at_most_two():
    transcript = "Kal subah Dolo leni hai. BP ki goli leni hai. Sugar test karana hai. Bank jaana hai. Bill bharna hai."
    phrases = ["Kal subah Dolo leni hai", "BP ki goli leni hai", "Sugar test karana hai", "Bank jaana hai", "Bill bharna hai"]
    items = [ActionItem(id=f"i{n}", category="other", status=ItemStatus.unclear, source_phrase=p,
                        display_text=p, spoken_text=p) for n, p in enumerate(phrases)]
    r = apply_deterministic(Extraction(context="c", emergency=False, items=items), transcript, "hi", SUN)
    assert len(r.questions) <= 2
    assert all(q.slot in {"date", "deadline", "pickup", "time", "timing"} for q in r.questions)
    assert {q.slot for q in r.ask_later} & {"medicine_name", "food", "dose"}
    asked = {(q.item_id, q.prompt) for q in r.questions}
    assert not asked & {(q.item_id, q.prompt) for q in r.ask_later}  # never both asked and listed


def test_how_i_checked_this_comes_from_python_not_the_model():
    transcript = "Parso blood test karana hai. Kal subah Dolo leni hai."
    items = [
        ActionItem(id="t", category="medical test", status=ItemStatus.clear, source_phrase="Parso blood test karana hai",
                   display_text="Blood test", spoken_text="Blood test", checks=["made up by the model"]),
        ActionItem(id="d", category="medication", status=ItemStatus.unclear, source_phrase="Kal subah Dolo leni hai",
                   display_text="Take Dolo", spoken_text="Take Dolo"),
    ]
    r = apply_deterministic(Extraction(context="c", emergency=False, items=items), transcript, "hi", SUN)
    test, dolo = r.items
    assert "made up by the model" not in test.checks
    assert test.checks[0] == "Your exact words were found in the recording: “Parso blood test karana hai”"
    assert any("Date worked out from “Parso”: Tuesday, 15 December 2026" in c for c in test.checks)
    assert any(c.startswith("Recognised as a medicine") for c in dolo.checks)
    assert any(c.startswith("Asked you:") or c.startswith("Not needed for the reminder") for c in dolo.checks)
