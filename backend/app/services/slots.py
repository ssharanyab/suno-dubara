"""Deterministic layer on top of the model's extraction.

1. Slot templates: each category (medicine, bank/KYC, government, school, garage) has
   required fields. Empty slots become clarification questions, riskiest first.
2. Python normalisation of dates, amounts and times from the item's own sentence; values
   that disagree within the sentence are flagged as conflicting, never chosen silently.
3. A rule-based extractor for "limited mode" when no model is available.

Every question and item keeps a source phrase copied verbatim from the transcript.
"""
import re
from dataclasses import dataclass
from datetime import date, datetime
from zoneinfo import ZoneInfo

from app.schemas import ActionItem, ClarifyingQuestion, Extraction, ItemStatus
from app.services import hinglish as hg

IST = ZoneInfo("Asia/Kolkata")
MAX_QUESTIONS = 5


def _today() -> date:
    return datetime.now(IST).date()


# ---------------- categories ----------------

MEDICINE_NAMES = {
    "crocin", "dolo", "paracetamol", "calpol", "combiflam", "disprin", "metformin", "glycomet", "amlodipine",
    "telma", "telmisartan", "atorvastatin", "rosuvastatin", "pantoprazole", "omeprazole", "rantac",
    "ranitidine", "azithromycin", "azithral", "amoxicillin", "augmentin", "cetirizine", "allegra",
    "montair", "levocetirizine", "ecosprin", "aspirin", "thyronorm", "eltroxin", "insulin", "vitamin",
    "shelcal", "becosules", "digene", "ors", "ibuprofen", "brufen", "voveran", "zerodol", "losartan",
    "glimepiride", "januvia", "clopidogrel", "क्रोसिन", "डोलो", "पैरासिटामोल",
}
GENERIC_MEDICINE = {
    "tablet", "tablets", "goli", "goliyan", "dawai", "dawa", "dava", "medicine", "medicines", "capsule",
    "capsules", "syrup", "injection", "drops", "pill", "pills", "टैबलेट", "टेबलेट", "गोली", "दवा", "दवाई",
    "कैप्सूल", "सिरप", "इंजेक्शन",
}

CATEGORY_WORDS: dict[str, set[str]] = {
    "medicine": GENERIC_MEDICINE | MEDICINE_NAMES | {"dose", "mg", "ml", "inhaler", "prescription", "pharmacist"},
    "health": {"test", "checkup", "check-up", "x-ray", "xray", "scan", "mri", "ultrasound", "sonography",
               "appointment", "report", "lab", "blood", "sugar", "bp", "ecg", "dentist", "opd", "follow-up",
               "टेस्ट", "जांच", "रिपोर्ट", "अपॉइंटमेंट"},
    "bank": {"bank", "kyc", "account", "khata", "passbook", "branch", "loan", "emi", "cheque", "check", "atm",
             "debit", "credit", "nominee", "fd", "deposit", "बैंक", "खाता", "केवाईसी", "लोन"},
    "government": {"aadhaar", "aadhar", "passport", "ration", "voter", "tehsil", "municipal", "nigam",
                   "certificate", "pension", "sarkari", "government", "office", "electricity", "bijli",
                   "bill", "challan", "property", "tax", "panchayat", "आधार", "पासपोर्ट", "राशन", "दफ्तर",
                   "बिजली", "पेंशन", "सरकारी"},
    "school": {"school", "teacher", "class", "ptm", "exam", "homework", "uniform", "principal", "admission",
               "tuition", "result", "report card", "स्कूल", "टीचर", "परीक्षा", "फीस"},
    "garage": {"garage", "mechanic", "car", "bike", "scooter", "gaadi", "gadi", "service", "servicing",
               "tyre", "brake", "engine", "oil", "repair", "battery", "clutch", "गाड़ी", "गाडी", "मैकेनिक"},
}
# Riskiest first: medicine, tests and appointments, money, official paperwork, school, the garage.
RISK = {"medicine": 0, "health": 1, "bank": 2, "government": 3, "school": 4, "garage": 5, "other": 6}

DOCUMENT_WORDS = {
    "pan", "aadhaar", "aadhar", "passport", "photo", "photos", "photograph", "form", "salary slip", "statement",
    "passbook", "voter id", "ration card", "certificate", "receipt", "rc", "licence", "license", "copy",
    "photocopy", "xerox", "documents", "papers", "kagaz", "kaagaz", "bill", "पैन", "आधार", "फोटो", "फॉर्म", "कागज़",
    "कागज", "फोटोकॉपी",
}
BRING_WORDS = re.compile(r"\b(bring|le aana|leke aana|lekar aana|le ke aana|lana|laana|jama|submit|dikhana|"
                         r"le jana|लाना|ले आना|लेकर आना|जमा)\b", re.IGNORECASE)
PAY_WORDS = re.compile(r"\b(pay|payment|fee|fees|charge|charges|bharna|bharni|bharo|dena|deni|paise|"
                       r"rupaye|rupees|₹|estimate|kharcha|cost|फीस|भरना|पैसे|बिल|खर्चा)\b", re.IGNORECASE)
FOOD_WORDS = re.compile(r"(khane ke (pehle|pahle|baad|bad)|khana khane|khali pet|empty stomach|before (food|meal|"
                        r"breakfast|lunch|dinner)|after (food|meal|breakfast|lunch|dinner|eating)|nashte|"
                        r"खाने के (पहले|बाद)|खाली पेट|नाश्ते)", re.IGNORECASE)
TIMING_WORDS = re.compile(r"(subah|savere|dopahar|shaam|sham|raat|morning|afternoon|evening|night|daily|roz|"
                          r"rozana|twice|once|thrice|baar|har \w+ ghante|every \w+ hours|सुबह|दोपहर|शाम|रात|रोज़|रोज|बार)",
                          re.IGNORECASE)
DOSE_WORDS = re.compile(r"(\d+(\.\d+)?\s*(mg|ml|tablet|tablets|goli|capsule|spoon|chammach|drops|puff|unit)|"
                        r"\b(ek|do|teen|aadhi|adhi|half|one|two|dedh|डेढ़|आधी|एक|दो)\s+(goli|tablet|tablets|capsule|"
                        r"chammach|spoon|गोली|टैबलेट|चम्मच)|\b\w+\s+\d{2,4}\b)", re.IGNORECASE)


def _words(text: str) -> set[str]:
    return set(re.findall(r"[\wऀ-ॣ०-ॿ]+", text.lower()))


def detect_category(text: str, model_category: str = "") -> str:
    """Category from the item's own words (and the model's label as a hint)."""
    low = f"{text} {model_category}".lower()
    words = _words(low)
    scores = {}
    for cat, vocab in CATEGORY_WORDS.items():
        hits = sum(1 for v in vocab if (v in words if " " not in v else v in low))
        if hits:
            scores[cat] = hits
    mc = model_category.lower()
    # The model's label is only a hint, and "medical test" or "medical appointment" are not medicines.
    if re.search(r"\b(medicine|medicines|medication|medications|tablet|tablets|drug|drugs|dose|prescription)\b", mc):
        scores["medicine"] = scores.get("medicine", 0) + 2
    if not scores:
        return "other"
    # On a tie, the riskier category wins so its safety questions are asked.
    return min(scores, key=lambda c: (-scores[c], RISK[c]))


# ---------------- slot templates ----------------


@dataclass(frozen=True)
class Slot:
    name: str
    question: str
    spoken_hi: str


SLOT_TEXT = {
    "medicine_name": Slot("medicine_name", "What is the name of this medicine?", "इस दवा का नाम क्या है?"),
    "dose": Slot("dose", "How much should be taken each time?", "एक बार में कितनी लेनी है?"),
    "timing": Slot("timing", "When should it be taken?", "यह कब लेनी है?"),
    "food": Slot("food", "Should it be taken before or after food?", "खाने से पहले लेनी है या बाद में?"),
    "documents": Slot("documents", "Which documents should be taken?", "कौन से कागज़ ले जाने हैं?"),
    "deadline": Slot("deadline", "By which date does this need to be done?", "यह किस तारीख़ तक करना है?"),
    "date": Slot("date", "On which date is this?", "यह किस तारीख़ को है?"),
    "amount": Slot("amount", "How much money is it?", "कितने पैसे हैं?"),
    "pickup": Slot("pickup", "When will it be ready to collect?", "यह कब तक तैयार होगी?"),
}


def required_slots(category: str, text: str, money_task: bool | None = None) -> list[str]:
    """Required fields for this task, in the order they are asked. `text` is the task's own words."""
    if category == "medicine":
        return ["medicine_name", "dose", "timing", "food"]
    pay = bool(PAY_WORDS.search(text)) if money_task is None else money_task
    bring = bool(BRING_WORDS.search(text))
    if category == "bank":
        return (["documents"] if bring or "kyc" in text.lower() or "केवाईसी" in text else []) + \
               ["deadline"] + (["amount"] if pay else [])
    if category == "government":
        return (["documents"] if bring else []) + ["deadline"] + (["amount"] if pay else [])
    if category == "school":
        return ["date"] + (["amount"] if pay else [])
    if category == "health":
        return ["date"]
    if category == "garage":
        if money_task is None:
            return ["amount", "pickup"]
        return ["amount"] if money_task else ["pickup"]
    return []


def medicine_name_in(text: str) -> bool:
    words = _words(text)
    if words & MEDICINE_NAMES:
        return True
    # A capitalised brand-like word with a strength, e.g. "Rocin 500"; not "tablet 1"
    for m in re.finditer(r"\b([A-Z][a-z]{2,})\s?(\d{2,4})\s?(mg)?\b", text):
        if m.group(1).lower() not in GENERIC_MEDICINE:
            return True
    return False


def slot_filled(slot: str, item: ActionItem, text: str) -> bool:
    if slot == "medicine_name":
        return medicine_name_in(f"{item.display_text} {text}")
    if slot == "dose":
        return bool(item.amount) or bool(DOSE_WORDS.search(f"{item.display_text} {text}"))
    if slot == "timing":
        return bool(item.time) or bool(TIMING_WORDS.search(f"{item.display_text} {text}"))
    if slot == "food":
        return bool(FOOD_WORDS.search(f"{item.display_text} {text}"))
    if slot == "documents":
        low = f"{item.display_text} {text}".lower()
        return any((w in _words(low)) if " " not in w else (w in low) for w in DOCUMENT_WORDS)
    if slot in ("deadline", "date", "pickup"):
        return bool(item.date)
    if slot == "amount":
        return bool(item.amount)
    return True


def _sentence_of(transcript: str, phrase: str | None) -> str:
    if not phrase:
        return ""
    idx = transcript.casefold().find(phrase.casefold())
    if idx < 0:
        return phrase
    left = max(transcript.rfind(c, 0, idx) for c in ".!?।\n")
    rights = [i for i in (transcript.find(c, idx + len(phrase)) for c in ".!?।\n") if i != -1]
    return transcript[left + 1: min(rights) if rights else len(transcript)].strip()


def _fmt_date(d: date) -> str:
    return f"{d:%A}, {d.day} {d:%B %Y}"


# ---------------- the deterministic pass ----------------


def apply_deterministic(extraction: Extraction, transcript: str, language: str | None = None,
                        today: date | None = None) -> Extraction:
    """Normalise each item from its own sentence, flag conflicts, ask for empty slots."""
    today = today or _today()
    hi = language == "hi"
    items: list[ActionItem] = []
    questions: list[ClarifyingQuestion] = list(extraction.questions)
    asked = {q.item_id for q in questions}
    rank: dict[str, tuple[int, int]] = {}

    def ask(item: ActionItem, prompt: str, spoken: str | None, slot: str, choices: list[str] | None = None,
            replace: bool = False):
        nonlocal questions
        if item.id in asked and not replace:
            return
        questions = [q for q in questions if q.item_id != item.id]
        questions.append(ClarifyingQuestion(
            item_id=item.id, prompt=prompt, source_phrase=item.source_phrase or "",
            choices=choices or [], spoken_prompt=spoken if hi else None, slot=slot))
        asked.add(item.id)

    for item in extraction.items:
        sentence = _sentence_of(transcript, item.source_phrase) or item.source_phrase or ""
        # Values are read from the task's own quoted words: one sentence can hold several tasks.
        seg = item.source_phrase or sentence
        category = detect_category(f"{seg} {item.display_text}", item.category)
        own_words = seg if item.display_text == seg else item.display_text
        update: dict = {}
        generic = next((q for q in questions if q.item_id == item.id and q.slot is None
                        and q.prompt.startswith("About “")), None)

        # Dates: Python reads the item's own words. Conflicts and ambiguity become questions.
        mentions = hg.resolve_dates(seg, today)
        clear_dates = hg.distinct_dates(mentions)
        conflict_q = None
        if len(clear_dates) > 1:
            update.update(date=None, status=ItemStatus.conflicting)
            conflict_q = ("You mentioned more than one date. Which is right?",
                          "आपने एक से ज़्यादा तारीख़ बोली। कौन सी सही है?", "date",
                          [_fmt_date(d) for d in clear_dates])
        elif len(clear_dates) == 1 and not any(m.choices or m.vague for m in mentions):
            if item.date != clear_dates[0].isoformat():
                update["date"] = clear_dates[0].isoformat()
        else:
            ambiguous = next((m for m in mentions if m.choices), None)
            vague = next((m for m in mentions if m.vague), None)
            if ambiguous:
                update.update(date=None, status=ItemStatus.unclear)
                conflict_q = (f"Does “{ambiguous.phrase}” mean {_fmt_date(ambiguous.choices[0])}?",
                              f"“{ambiguous.phrase}” यानी आने वाला दिन या बीता हुआ?", "date",
                              [_fmt_date(d) for d in ambiguous.choices])
            elif vague and not item.date:
                update.update(date=None, status=ItemStatus.unclear)
                conflict_q = ("Which day exactly?", "ठीक किस दिन?", "date", [])

        # Amounts: Hinglish numbers to rupees; two different amounts in one sentence conflict.
        # Only for a money task: one sentence can hold several tasks ("ready by Tuesday, costs 1500").
        amounts = hg.parse_amounts(seg)
        money_task = bool(item.amount) or bool(PAY_WORDS.search(own_words)) or (
            category != "medicine" and len(amounts) > 0 and item.display_text == seg)
        if category != "medicine" and money_task:
            if len(amounts) > 1:
                update.update(amount=None, status=ItemStatus.conflicting)
                conflict_q = conflict_q or ("You mentioned two amounts. Which is right?",
                                            "आपने दो रकम बोलीं। कौन सी सही है?", "amount",
                                            [hg.format_amount(a) for a in amounts])
            elif len(amounts) == 1:
                update["amount"] = hg.format_amount(amounts[0])
            elif item.amount:
                parsed = hg.parse_amounts(item.amount + " rupees") if not hg.parse_amounts(item.amount) else hg.parse_amounts(item.amount)
                if len(parsed) == 1:
                    update["amount"] = hg.format_amount(parsed[0])

        # Clock times: two different times conflict.
        times = hg.parse_times(seg)
        time_task = bool(item.time) or bool(TIMING_WORDS.search(item.display_text)) or bool(
            hg.parse_times(item.display_text)) or item.display_text == seg
        if not time_task:
            times = []
        if len(times) > 1:
            update.update(time=None, status=ItemStatus.conflicting)
            conflict_q = conflict_q or ("You mentioned two times. Which is right?",
                                        "आपने दो समय बोले। कौन सा सही है?", "time", times)
        elif len(times) == 1 and not item.time:
            update["time"] = times[0]

        updated = item.model_copy(update=update) if update else item
        # The model flagged a conflict and offered choices: a value it filled in is one of those
        # choices, picked silently. Clear it until the person chooses.
        model_q = next((q for q in questions if q.item_id == item.id and len(q.choices) > 1), None)
        if not conflict_q and updated.status == ItemStatus.conflicting and model_q:
            def _key(v: str) -> str:
                return re.sub(r"[^\w]", "", v).lower()
            offered = {_key(c) for c in model_q.choices}
            cleared = {f: None for f in ("amount", "date", "time")
                       if getattr(updated, f) and _key(getattr(updated, f)) in offered}
            if cleared:
                updated = updated.model_copy(update=cleared)
        if conflict_q:
            prompt, spoken, slot, choices = conflict_q
            ask(updated, prompt, spoken, slot, choices, replace=True)

        # Slots: what this kind of task needs. The first empty one becomes the question.
        missing = [s for s in required_slots(category, own_words, money_task) if not slot_filled(s, updated, seg)]
        if missing:
            if updated.status == ItemStatus.clear:
                updated = updated.model_copy(update={"status": ItemStatus.missing})
            first = SLOT_TEXT[missing[0]]
            # A slot question replaces a generic fallback question; a model's specific one is kept.
            ask(updated, first.question, first.spoken_hi, first.name, replace=generic is not None and not conflict_q)
        elif generic is not None and not conflict_q:
            # Every required slot is filled: the vague fallback question is dropped (it is still
            # read back for a yes or no before saving).
            questions = [q for q in questions if q is not generic]
        rank[updated.id] = (RISK[category], 0 if conflict_q else 1)
        items.append(updated)

    # A date the model copied from another task's words is borrowed, not said for this task.
    claimed: dict[str, str] = {}
    for it in items:
        for m in hg.resolve_dates(it.source_phrase or "", today):
            if m.value:
                claimed[m.value.isoformat()] = it.id
    fixed = []
    for it in items:
        own = hg.resolve_dates(it.source_phrase or "", today)
        owner = claimed.get(it.date or "")
        if it.date and not own and owner and owner != it.id:
            it = it.model_copy(update={"date": None})
        fixed.append(it)
    items = fixed

    by_id = {i.id: i for i in items}
    questions = [q for q in questions if q.item_id in by_id and q.source_phrase]
    # The same question about the same words is asked once.
    seen: set[tuple] = set()
    unique = []
    for q in questions:
        key = (q.prompt, tuple(q.choices), q.source_phrase)
        if key not in seen:
            seen.add(key)
            unique.append(q)
    questions = unique
    questions.sort(key=lambda q: rank.get(q.item_id, (RISK["other"], 1)))
    # Ask aloud only what blocks a reminder (which day, what time); at most two. Every other gap
    # goes to the "ask the doctor / check later" list, so nothing is lost and nothing is guessed.
    blocking = [q for q in questions if blocks_reminder(q)]
    asked_aloud = blocking[:MAX_SPOKEN_QUESTIONS]
    later = [q for q in questions if q not in asked_aloud]
    # Emergency words show the 112 banner whatever the model decided.
    emergency = extraction.emergency or bool(EMERGENCY.search(transcript))
    items = [_with_checks(i, transcript, today, asked_aloud, later) for i in items]
    return extraction.model_copy(update={"items": items, "questions": asked_aloud,
                                         "ask_later": later[:MAX_LATER], "emergency": emergency})


def _with_checks(item: ActionItem, transcript: str, today: date, asked: list[ClarifyingQuestion],
                 later: list[ClarifyingQuestion]) -> ActionItem:
    """The trail behind one item, from Python's own checks. Any text the model put here is replaced."""
    seg = item.source_phrase or ""
    checks: list[str] = []
    if seg and seg.casefold() in transcript.casefold():
        checks.append(f"Your exact words were found in the recording: “{seg}”")
    if detect_category(f"{seg} {item.display_text}", "") == "medicine":
        checks.append("Recognised as a medicine from your words, not from the AI’s label")
    for m in hg.resolve_dates(seg, today):
        if m.value:
            checks.append(f"Date worked out from “{m.phrase}”: {_fmt_date(m.value)} (today is {_fmt_date(today)})")
        elif m.choices:
            checks.append(f"“{m.phrase}” could mean {' or '.join(_fmt_date(d) for d in m.choices)}, so I asked")
        elif m.vague:
            checks.append(f"“{m.phrase}” is not one day, so I did not pick one")
    times = hg.parse_times(seg)
    if len(times) == 1 and item.time == times[0]:
        checks.append(f"Time read from your words: {times[0]}")
    amounts = hg.parse_amounts(seg)
    if len(amounts) == 1 and item.amount == hg.format_amount(amounts[0]):
        checks.append(f"Amount read from your words: {item.amount}")
    if item.status == ItemStatus.conflicting:
        checks.append("Two different values were said, so I did not choose one")
    for q in asked:
        if q.item_id == item.id:
            checks.append(f"Asked you: “{q.prompt}”")
    for q in later:
        if q.item_id == item.id:
            checks.append(f"Not needed for the reminder, so not asked aloud; listed to check: “{q.prompt}”")
    return item.model_copy(update={"checks": checks[:12]})


MAX_SPOKEN_QUESTIONS = 2
MAX_LATER = 10
_WHEN_SLOTS = {"date", "deadline", "pickup", "time", "timing"}
_WHEN_WORDS = re.compile(
    r"\b(when|which day|what day|which date|what date|what time|which time|date|day|time|o'clock|morning|"
    r"evening|night|monday|tuesday|wednesday|thursday|friday|saturday|sunday|tomorrow|yesterday|kab|"
    r"kis din|tarikh|baje)\b|कब|किस दिन|तारीख़|तारीख|बजे|समय", re.IGNORECASE)


def blocks_reminder(question: ClarifyingQuestion) -> bool:
    """A question is asked aloud only when its answer is needed to set the reminder: which day or what time."""
    if question.slot:
        return question.slot in _WHEN_SLOTS
    return bool(_WHEN_WORDS.search(question.prompt))


# ---------------- limited mode: rule-based extraction ----------------

ACTION_CUES = re.compile(
    r"(lena|leni|lene|le aana|lana|laana|jama|bharna|bharni|bharne|dena|deni|dene|jana|jaana|jane|aana|aane|"
    r"karna|karni|karne|karwana|karwani|lena hai|chahiye|"
    r"milna|dikhana|bring|take|pay|submit|collect|visit|test|appointment|checkup|due|deadline|tak|ko|"
    r"लेनी|लेना|लाना|जमा|भरना|देना|जाना|आना|करना|टेस्ट)", re.IGNORECASE)
EMERGENCY = re.compile(r"(chest pain|seene mein dard|saans nahi|saans lene|behosh|unconscious|accident|bleeding|"
                       r"khoon beh|emergency|heart attack|stroke|सीने में दर्द|बेहोश|सांस नहीं|खून)", re.IGNORECASE)


def _sentences(transcript: str) -> list[str]:
    parts = re.split(r"(?<=[.!?।\n])\s*", transcript)
    return [p.strip(" .!?।\n") for p in parts if p and p.strip(" .!?।\n")]


def rule_based_extract(transcript: str, language: str | None = None, today: date | None = None) -> Extraction:
    """Limited mode: one item per sentence that holds a task cue, a date, an amount or a medicine.
    Display text keeps the person's own words; everything is marked to confirm."""
    today = today or _today()
    items: list[ActionItem] = []
    for sentence in _sentences(transcript):
        words = _words(sentence)
        has_medicine = bool(words & (GENERIC_MEDICINE | MEDICINE_NAMES))
        has_date = bool(hg.resolve_dates(sentence, today))
        has_amount = bool(hg.parse_amounts(sentence))
        if not (has_medicine or has_date or has_amount or ACTION_CUES.search(sentence)):
            continue
        if len(words) < 2:
            continue
        category = detect_category(sentence)
        items.append(ActionItem(
            id=f"r{len(items) + 1}",
            category=category,
            status=ItemStatus.unclear,
            source_phrase=sentence,  # verbatim from the transcript
            display_text=sentence,
            spoken_text=sentence,
            risk="Confirm medicine instructions with a doctor or pharmacist." if category == "medicine" else None,
        ))
    base = Extraction(
        context="Limited mode: the AI service was unavailable, so this was read with simple rules. "
                "Please check every item.",
        emergency=bool(EMERGENCY.search(transcript)),
        items=items,
        questions=[],
        limited_mode=True,
    )
    result = apply_deterministic(base, transcript, language, today)
    # In limited mode nothing is "clear": every item still needs the person to confirm it.
    result = result.model_copy(update={"items": [
        i if i.status != ItemStatus.clear else i.model_copy(update={"status": ItemStatus.unclear})
        for i in result.items]})
    return result


# ---------------- off-topic / empty speech ----------------

_FILLER = {"hmm", "hm", "um", "umm", "uh", "uhh", "ah", "aa", "haan", "ha", "ok", "okay", "la", "na", "acha",
           "achha", "theek", "hello", "hi", "test", "testing", "mic", "music", "noise", "silence", "inaudible",
           "हम्म", "हाँ", "अच्छा", "ठीक", "हेलो"}


def is_off_topic(transcript: str) -> bool:
    """No usable words: only fillers, noise markers or symbols."""
    cleaned = re.sub(r"[\[\(].*?[\]\)]", " ", transcript)
    words = [w for w in re.findall(r"[\wऀ-ॣ०-ॿ]+", cleaned.lower())]
    if not words:
        return True
    meaningful = [w for w in words if w not in _FILLER and not w.isdigit()]
    return len(meaningful) == 0
