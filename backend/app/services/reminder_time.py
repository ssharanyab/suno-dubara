"""Turns a spoken reminder time ("kal shaam 6 baje", "tomorrow 6 pm") into a local datetime.

Deterministic first, so common Hindi, Hinglish and English phrasings work instantly and
offline. When the part of day is genuinely ambiguous ("6 baje") we ask instead of guessing.
"""
import re
from dataclasses import dataclass
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

from app.services.dates import _WEEKDAY_WORDS, _WORD_EDGE_AFTER, _WORD_EDGE_BEFORE

IST = ZoneInfo("Asia/Kolkata")

_NUMBERS = {
    "ek": 1, "do": 2, "teen": 3, "char": 4, "chaar": 4, "paanch": 5, "panch": 5, "chhe": 6, "che": 6,
    "chah": 6, "saat": 7, "aath": 8, "nau": 9, "das": 10, "gyarah": 11, "barah": 12, "baarah": 12,
    "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8,
    "nine": 9, "ten": 10, "eleven": 11, "twelve": 12,
    "एक": 1, "दो": 2, "तीन": 3, "चार": 4, "पांच": 5, "पाँच": 5, "छह": 6, "छः": 6, "सात": 7,
    "आठ": 8, "नौ": 9, "दस": 10, "ग्यारह": 11, "बारह": 12,
}
_MORNING = {"subah", "morning", "सुबह", "savere", "सवेरे"}
_AFTERNOON = {"dopahar", "dopehar", "afternoon", "दोपहर"}
_EVENING = {"shaam", "sham", "evening", "शाम"}
_NIGHT = {"raat", "night", "रात"}
_TODAY = {"aaj", "today", "आज"}
_TOMORROW = {"kal", "tomorrow", "कल"}
_DAY_AFTER = {"parso", "parson", "परसों", "परसो"}

# "do"/"दो" also means "give" ("yaad dila do") and "ek"/"one" means "a": they are an hour only
# when a clock word says so ("do baje", "saade ek").
_AMBIGUOUS_NUMBERS = {"do", "ek", "one", "एक", "दो"}
_CLOCK = {"baje", "bje", "बजे", "am", "pm", "o", "oclock"}
_BEFORE_HOUR = _MORNING | _AFTERNOON | _EVENING | _NIGHT | {"at"}
_PARTICLES = {"ko", "ke", "को", "के"}
# A number followed by one of these counts something else, not the hour.
_NOT_HOUR = {
    "tablet", "tablets", "goli", "goliyan", "गोली", "गोलियां", "din", "दिन", "day", "days",
    "ghante", "ghanta", "घंटे", "घंटा", "hour", "hours", "minute", "minutes", "min", "मिनट",
    "rupees", "rupaye", "रुपये", "hafte", "हफ्ते", "week", "weeks",
}
_MONTHS = {
    "january": 1, "february": 2, "march": 3, "april": 4, "may": 5, "june": 6, "july": 7,
    "august": 8, "september": 9, "october": 10, "november": 11, "december": 12,
    "jan": 1, "feb": 2, "mar": 3, "apr": 4, "jun": 6, "jul": 7, "aug": 8, "sep": 9, "sept": 9,
    "oct": 10, "nov": 11, "dec": 12,
    "जनवरी": 1, "फरवरी": 2, "फ़रवरी": 2, "मार्च": 3, "अप्रैल": 4, "मई": 5, "जून": 6, "जुलाई": 7,
    "अगस्त": 8, "सितंबर": 9, "अक्टूबर": 10, "नवंबर": 11, "दिसंबर": 12,
}
_MONTH = "(" + "|".join(sorted(_MONTHS, key=len, reverse=True)) + ")"
_DAY = r"(\d{1,2})(?:st|nd|rd|th)?"
_DAY_MONTH = re.compile(_WORD_EDGE_BEFORE + _DAY + r"\s+(?:of\s+)?" + _MONTH + _WORD_EDGE_AFTER)
_MONTH_DAY = re.compile(_WORD_EDGE_BEFORE + _MONTH + r"\s+" + _DAY + _WORD_EDGE_AFTER)
_DAY_ONLY = re.compile(
    _WORD_EDGE_BEFORE + r"(\d{1,2})(?:(?:st|nd|rd|th)" + _WORD_EDGE_AFTER + r"|\s*(?:tarikh|tareekh|तारीख़|तारीख))"
)


@dataclass
class ParsedTime:
    at: datetime | None
    needs: str | None  # "time", "period" or None


def _words(text: str) -> list[str]:
    return re.findall(r"[\wऀ-ॣ०-ॿ]+", text.lower())


def _hour_minute(text: str, words: list[str]) -> tuple[int, int] | None:
    t = text.lower()
    m = re.search(r"(\d{1,2})[:.](\d{2})", t)
    if m:
        return int(m.group(1)), int(m.group(2))
    # saade 6 = 6:30, sawa 6 = 6:15, paune 6 = 5:45
    for i, w in enumerate(words[:-1]):
        nxt = words[i + 1]
        n = int(nxt) if nxt.isdigit() else _NUMBERS.get(nxt)
        if n is None:
            continue
        if w in {"saade", "sade", "साढ़े", "साढे"}:
            return n, 30
        if w in {"sawa", "सवा"}:
            return n, 15
        if w in {"paune", "पौने"}:
            return (n - 1) or 12, 45
    numbers = []  # (position, value, word)
    for i, w in enumerate(words):
        n = int(w) if w.isdecimal() else _NUMBERS.get(w)
        if n is not None:
            numbers.append((i, n, w))

    def at(i: int) -> str:
        return words[i] if 0 <= i < len(words) else ""

    # 1. "6 baje", "do baje", "6 pm"
    for i, n, _ in numbers:
        if at(i + 1) in _CLOCK:
            return n, 0
    # 2. "shaam 6", "raat ko chhe", "at six"
    for i, n, w in numbers:
        previous = at(i - 2) if at(i - 1) in _PARTICLES else at(i - 1)
        if previous in _BEFORE_HOUR and w not in _AMBIGUOUS_NUMBERS and at(i + 1) not in _NOT_HOUR:
            return n, 0
    # 3. a lone number that cannot be read as anything else
    for i, n, w in numbers:
        if w not in _AMBIGUOUS_NUMBERS and at(i + 1) not in _NOT_HOUR:
            return n, 0
    return None


def _explicit_date(low: str, today: date) -> tuple[date | None, str]:
    """A calendar date such as "15 December" or "15 tarikh", and the text without it."""
    found = _DAY_MONTH.search(low)
    if found:
        day, month = int(found.group(1)), _MONTHS[found.group(2)]
    elif found := _MONTH_DAY.search(low):
        day, month = int(found.group(2)), _MONTHS[found.group(1)]
    elif found := _DAY_ONLY.search(low):
        day, month = int(found.group(1)), None
    else:
        return None, low
    rest = low[: found.start()] + " " + low[found.end() :]
    year = today.year
    if month is None:
        month = today.month
        if day < today.day:
            month, year = month % 12 + 1, year + month // 12
    elif (month, day) < (today.month, today.day):
        year += 1
    try:
        return date(year, month, day), rest
    except ValueError:
        return date.min, rest  # "31 April": ask again rather than pick another day


def parse_reminder_time(text: str, now: datetime | None = None) -> ParsedTime:
    now = now or datetime.now(IST)
    today = now.date()
    named_day, rest = _explicit_date(text.lower(), today)
    words = _words(rest)
    ws = set(words)
    hm = _hour_minute(rest, words)
    if named_day == date.min or hm is None:
        return ParsedTime(None, "time")
    hour, minute = hm
    if not (0 <= hour <= 23 and 0 <= minute <= 59):
        return ParsedTime(None, "time")

    low = rest
    # Only after a number: "amma ko" or "I am free" must not mean a.m.
    number = r"(?:\d|" + "|".join(sorted((n for n in _NUMBERS if n.isascii()), key=len, reverse=True)) + r")\s*"
    explicit_pm = bool(re.search(number + r"(?:pm|p\.m\.)(?![a-z])", low))
    explicit_am = bool(re.search(number + r"(?:am|a\.m\.)(?![a-z])", low))
    if hour <= 12:
        if explicit_pm:
            hour = hour % 12 + 12
        elif explicit_am:
            hour = hour % 12
        elif ws & _EVENING:
            hour = hour % 12 + 12
        elif ws & _AFTERNOON:
            hour = hour if hour in (10, 11) else hour % 12 + 12
        elif ws & _NIGHT:
            hour = 0 if hour == 12 else hour + 12 if hour >= 6 else hour
        elif ws & _MORNING:
            hour = hour % 12
        elif 1 <= hour <= 12:
            # "6 baje" could be morning or evening: ask, never guess.
            return ParsedTime(None, "period")

    day: date | None = named_day
    if day:
        pass
    elif ws & _DAY_AFTER:
        day = today + timedelta(days=2)
    elif ws & _TOMORROW:
        day = today + timedelta(days=1)
    elif ws & _TODAY:
        day = today
    else:
        for weekday, names in _WEEKDAY_WORDS.items():
            if any(re.search(_WORD_EDGE_BEFORE + re.escape(n) + _WORD_EDGE_AFTER, low) for n in names):
                day = today + timedelta(days=(weekday - today.weekday()) % 7 or 7)
                break
    candidate_day = day or today
    at = datetime(candidate_day.year, candidate_day.month, candidate_day.day, hour, minute, tzinfo=IST)
    if day is None and at <= now:
        at += timedelta(days=1)  # "6 pm" said after 6 pm means the next one; the app reads it back
    if at <= now:
        return ParsedTime(None, "time")  # a time in the past is never set
    return ParsedTime(at, None)
