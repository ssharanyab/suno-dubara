import re
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

from app.schemas import ActionItem, ClarifyingQuestion, Extraction, ItemStatus

_WEEKDAYS = {
    "monday": 0,
    "tuesday": 1,
    "wednesday": 2,
    "thursday": 3,
    "friday": 4,
    "saturday": 5,
    "sunday": 6,
}

# Weekday names as they appear in English, Hinglish and Devanagari transcripts.
_WEEKDAY_WORDS = {
    0: ["monday", "somvar", "somwar", "मंडे", "सोमवार"],
    1: ["tuesday", "mangalvar", "mangalwar", "ट्यूज़डे", "ट्यूसडे", "ट्यूजडे", "मंगलवार"],
    2: ["wednesday", "budhvar", "budhwar", "वेडनेसडे", "वेनसडे", "वेन्सडे", "बुधवार"],
    3: ["thursday", "guruvar", "guruwar", "veervar", "थर्सडे", "गुरुवार", "वीरवार"],
    4: ["friday", "shukravar", "shukrawar", "फ्राइडे", "फ्रायडे", "शुक्रवार"],
    5: ["saturday", "shanivar", "shaniwar", "सैटरडे", "सेटरडे", "शनिवार"],
    6: ["sunday", "ravivar", "raviwar", "संडे", "रविवार", "इतवार"],
}
_NEXT_WORDS = ["next", "agle", "agla", "agli", "नेक्स्ट", "अगले", "अगला", "अगली"]
_WORD_EDGE_BEFORE = r"(?<![\w\u0900-\u0963\u0966-\u097F])"  # Devanagari letters, not the । ॥ stops
_WORD_EDGE_AFTER = r"(?![\w\u0900-\u0963\u0966-\u097F])"
_NEXT_WEEKDAY = re.compile(
    _WORD_EDGE_BEFORE
    + "(" + "|".join(_NEXT_WORDS) + r")\s+("
    + "|".join(w for words in _WEEKDAY_WORDS.values() for w in words)
    + ")" + _WORD_EDGE_AFTER,
    re.IGNORECASE,
)


def _weekday_of(word: str) -> int:
    word = word.casefold()
    return next(day for day, words in _WEEKDAY_WORDS.items() if word in (w.casefold() for w in words))


def _sentence_around(text: str, start: int, end: int) -> str:
    left = max(text.rfind(mark, 0, start) for mark in ".!?।\n")
    rights = [i for i in (text.find(mark, end) for mark in ".!?।\n") if i != -1]
    return text[left + 1 : min(rights) if rights else len(text)]


_HI_WEEKDAYS = ["सोमवार", "मंगलवार", "बुधवार", "गुरुवार", "शुक्रवार", "शनिवार", "रविवार"]


def clarify_ambiguous_weekday(
    extraction: Extraction,
    transcript: str,
    today: date | None = None,
    language: str | None = None,
) -> Extraction:
    """'next Monday' (or 'agle somvar', 'नेक्स्ट मंडे') is ambiguous: ask which of the two dates."""
    match = _NEXT_WEEKDAY.search(transcript)
    if not match:
        return extraction

    local_today = today or datetime.now(ZoneInfo("Asia/Kolkata")).date()
    weekday = _weekday_of(match.group(2))
    days_until = (weekday - local_today.weekday()) % 7 or 7
    first_date = local_today + timedelta(days=days_until)
    second_date = first_date + timedelta(days=7)
    choices = [
        f"{first_date:%A}, {first_date.day} {first_date:%B %Y}",
        f"{second_date:%A}, {second_date.day} {second_date:%B %Y}",
    ]
    source_phrase = match.group(0)
    target_index = next(
        (
            index
            for index, item in enumerate(extraction.items)
            if item.source_phrase and source_phrase.casefold() in item.source_phrase.casefold()
        ),
        None,
    )
    if target_index is None:
        # The model may quote only part of the sentence ("Blood test"): use the item quoted from it.
        sentence = _sentence_around(transcript, match.start(), match.end()).casefold()
        target_index = next(
            (
                index
                for index, item in enumerate(extraction.items)
                if item.source_phrase and item.source_phrase.casefold() in sentence
            ),
            None,
        )
    if target_index is None:
        return extraction

    target = extraction.items[target_index]
    def without_guess(text: str) -> str:
        # The model's guessed date must not survive in the wording while we ask which date it is.
        return re.sub(r"\s*(on|by|for)?\s*\d{4}-\d{2}-\d{2}", "", text).strip() or text

    updated_item = target.model_copy(
        update={
            "date": None,
            "status": ItemStatus.unclear,
            "display_text": without_guess(target.display_text),
            "spoken_text": without_guess(target.spoken_text),
        }
    )
    items = list(extraction.items)
    items[target_index] = updated_item
    questions = [question for question in extraction.questions if question.item_id != target.id]
    questions.append(
        ClarifyingQuestion(
            item_id=target.id,
            prompt=f"Which {first_date:%A} did they mean?",
            spoken_prompt=(
                f"कौन सा {_HI_WEEKDAYS[first_date.weekday()]}? "
                f"{first_date.day} तारीख़ वाला, या {second_date.day} तारीख़ वाला?"
                if language == "hi"
                else None
            ),
            source_phrase=target.source_phrase or source_phrase,
            choices=choices,
        )
    )
    return extraction.model_copy(update={"items": items, "questions": questions[:5]})


def category_priority(category: str) -> int:
    """Medicine first, then money, then deadlines/appointments/tests, then everything else.
    The model names categories freely (medicine, medication, payment, medical_test...)."""
    c = category.lower()
    if any(w in c for w in ("test", "appoint", "deadline", "visit")):
        return 2
    if any(w in c for w in ("medic", "tablet", "dose", "drug", "pill")):
        return 0
    if any(w in c for w in ("money", "pay", "fee", "bill", "loan", "bank")):
        return 1
    return 3
_TIME = re.compile(r"^([01]\d|2[0-3]):[0-5]\d$")


def choice_to_iso(choice: str) -> str | None:
    """Turn a date choice such as 'Monday, 30 November 2026' into '2026-11-30'."""
    try:
        return datetime.strptime(choice.strip(), "%A, %d %B %Y").date().isoformat()
    except ValueError:
        return None


def _valid_date(value: str | None) -> bool:
    if value is None:
        return True
    if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", value):
        return False
    try:
        date.fromisoformat(value)
    except ValueError:
        return False
    return True


def kolkata_today() -> date:
    return datetime.now(ZoneInfo("Asia/Kolkata")).date()


def date_context(today: date | None = None) -> str:
    """Tells the model today's date so relative dates resolve correctly."""
    d = today or kolkata_today()
    return (
        f"Today is {d:%A}, {d.day} {d:%B %Y} ({d.isoformat()}) in Asia/Kolkata. Resolve relative dates "
        "such as today, tomorrow, parso or 'on Friday' from today to ISO YYYY-MM-DD. Hindi 'kal' can mean "
        "yesterday or tomorrow: if the context does not make it clear, leave the date null and mark the "
        "item unclear. Never give a past date for something still to be done."
    )


def normalize_items(extraction: Extraction, today: date | None = None) -> Extraction:
    """Null out dates/times that are not ISO, or dates already in the past, instead of guessing them."""
    local_today = today or kolkata_today()
    items = []
    for item in extraction.items:
        update: dict = {}
        if not _valid_date(item.date) or (item.date and date.fromisoformat(item.date) < local_today):
            update["date"] = None
        if item.time is not None and not _TIME.match(item.time):
            update["time"] = None
        if update and item.status == ItemStatus.clear:
            update["status"] = ItemStatus.unclear
        items.append(item.model_copy(update=update) if update else item)
    return extraction.model_copy(update={"items": items})


def fallback_question(item: ActionItem) -> str:
    """A specific question built from what is missing, used when the model asked none."""
    priority = category_priority(item.category)
    quote = f"“{item.source_phrase}”" if item.source_phrase else item.display_text
    if priority == 0:
        return f"About {quote}: what is the name of the medicine, and how much should be taken?"
    if priority == 1 and not item.amount:
        return f"About {quote}: how much needs to be paid?"
    if not item.date:
        return f"About {quote}: on which date does this need to happen?"
    if item.status == ItemStatus.conflicting:
        return f"About {quote}: you mentioned different details. Which one is right?"
    return f"About {quote}: what detail is unclear or missing?"


def order_questions(extraction: Extraction) -> Extraction:
    """Ask about medicine first, then money, deadlines and others; at most five; one per item."""
    by_id = {item.id: item for item in extraction.items}
    questions: list[ClarifyingQuestion] = []
    seen: set[str] = set()
    for question in extraction.questions:
        if question.item_id in by_id and question.item_id not in seen:
            seen.add(question.item_id)
            questions.append(question)
    for item in extraction.items:
        if item.status != ItemStatus.clear and item.id not in seen and item.source_phrase:
            seen.add(item.id)
            questions.append(
                ClarifyingQuestion(
                    item_id=item.id,
                    prompt=fallback_question(item),
                    source_phrase=item.source_phrase,
                    choices=[],
                )
            )
    questions.sort(key=lambda q: category_priority(by_id[q.item_id].category))
    return extraction.model_copy(update={"questions": questions[:5]})
