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


def clarify_ambiguous_weekday(
    extraction: Extraction,
    transcript: str,
    today: date | None = None,
) -> Extraction:
    match = re.search(
        r"\bnext\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b",
        transcript,
        re.IGNORECASE,
    )
    if not match:
        return extraction

    local_today = today or datetime.now(ZoneInfo("Asia/Kolkata")).date()
    weekday = _WEEKDAYS[match.group(1).lower()]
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
        return extraction

    target = extraction.items[target_index]
    updated_item = target.model_copy(update={"date": None, "status": ItemStatus.unclear})
    items = list(extraction.items)
    items[target_index] = updated_item
    questions = [question for question in extraction.questions if question.item_id != target.id]
    questions.append(
        ClarifyingQuestion(
            item_id=target.id,
            prompt=f"Which {match.group(1).capitalize()} did they mean?",
            source_phrase=target.source_phrase or source_phrase,
            choices=choices,
        )
    )
    return extraction.model_copy(update={"items": items, "questions": questions[:5]})


_PRIORITY = {"medicine": 0, "money": 1, "payment": 1, "deadline": 2, "appointment": 2}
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


def normalize_items(extraction: Extraction) -> Extraction:
    """Null out dates/times the model did not return in ISO form instead of guessing them."""
    items = []
    for item in extraction.items:
        update: dict = {}
        if not _valid_date(item.date):
            update["date"] = None
        if item.time is not None and not _TIME.match(item.time):
            update["time"] = None
        if update and item.status == ItemStatus.clear:
            update["status"] = ItemStatus.unclear
        items.append(item.model_copy(update=update) if update else item)
    return extraction.model_copy(update={"items": items})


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
                    prompt=f"Can you tell me more about this: {item.display_text}",
                    source_phrase=item.source_phrase,
                    choices=[],
                )
            )
    questions.sort(key=lambda q: _PRIORITY.get(by_id[q.item_id].category.lower(), 3))
    return extraction.model_copy(update={"questions": questions[:5]})
