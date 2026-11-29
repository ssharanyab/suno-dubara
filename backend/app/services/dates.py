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
