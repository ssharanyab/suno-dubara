"""Deterministic Hindi / Hinglish / English normalisation: numbers, money, clock times and
relative dates, worked out in Python (Asia/Kolkata). Nothing here guesses: an ambiguous
value comes back as ambiguous, with the readings it could be.
"""
import re
from dataclasses import dataclass, field
from datetime import date, timedelta

_WORD_CHARS = r"[\wऀ-ॣ०-ॿ]"  # Devanagari letters, not the । ॥ stops
_TOKEN = re.compile(r"\d[\d,]*(?:\.\d+)?|" + _WORD_CHARS + "+|₹")

UNITS = {
    # Hinglish
    "ek": 1, "do": 2, "teen": 3, "tin": 3, "char": 4, "chaar": 4, "paanch": 5, "panch": 5, "chhe": 6, "che": 6,
    "chah": 6, "chhah": 6, "saat": 7, "aath": 8, "nau": 9, "das": 10, "gyarah": 11, "gyaarah": 11, "barah": 12,
    "baarah": 12, "terah": 13, "chaudah": 14, "pandrah": 15, "pandra": 15, "solah": 16, "satrah": 17,
    "atharah": 18, "unnis": 19, "bees": 20, "pachchis": 25, "pachees": 25, "pachis": 25, "tees": 30,
    "chalis": 40, "chaalis": 40, "pachaas": 50, "pachas": 50, "pachaas": 50, "sattar": 70, "assi": 80,
    "nabbe": 90, "nabbe": 90,
    # English
    "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9,
    "ten": 10, "eleven": 11, "twelve": 12, "fifteen": 15, "twenty": 20, "thirty": 30, "forty": 40,
    "fifty": 50,
    # Devanagari
    "एक": 1, "दो": 2, "तीन": 3, "चार": 4, "पांच": 5, "पाँच": 5, "छह": 6, "छः": 6, "सात": 7, "आठ": 8,
    "नौ": 9, "दस": 10, "ग्यारह": 11, "बारह": 12, "पंद्रह": 15, "पन्द्रह": 15, "बीस": 20, "पच्चीस": 25,
    "तीस": 30, "चालीस": 40, "पचास": 50,
}
# "saath" is 60 but also means "with": only read it as a number before a multiplier or money word.
AMBIGUOUS_UNITS = {"saath": 60, "साठ": 60}
FRACTIONS = {"dedh": 1.5, "dedhh": 1.5, "डेढ़": 1.5, "डेढ": 1.5, "dhai": 2.5, "dhaai": 2.5, "ढाई": 2.5}
PREFIX = {"sawa": 0.25, "सवा": 0.25, "saade": 0.5, "sade": 0.5, "saadhe": 0.5, "साढ़े": 0.5, "साढे": 0.5,
          "paune": -0.25, "पौने": -0.25}
MULTIPLIERS = {"sau": 100, "so": 100, "सौ": 100, "hundred": 100, "hazaar": 1000, "hazar": 1000,
               "हज़ार": 1000, "हजार": 1000, "thousand": 1000, "lakh": 100000, "लाख": 100000}
MONEY = {"rs", "rupees", "rupee", "rupaye", "rupaiye", "rupay", "rupiya", "rupaya", "₹", "inr", "रुपये",
         "रुपए", "रुपया", "rupe", "fee", "fees", "फीस"}


PREFIX_MONEY = {"₹", "rs", "inr", "fee", "fees", "फीस"}


@dataclass
class Num:
    value: float
    start: int
    end: int


def _tokens(text: str) -> list[tuple[str, int, int]]:
    return [(m.group(0).lower(), m.start(), m.end()) for m in _TOKEN.finditer(text)]


def _digit(tok: str) -> float | None:
    if tok[0].isdigit():
        try:
            return float(tok.replace(",", ""))
        except ValueError:
            return None
    return None


def parse_numbers(text: str) -> list[Num]:
    """All numbers in the text, with Hinglish words, fractions and multipliers resolved.

    dedh = 1.5, dhai sau = 250, sawa do = 2.25, saade teen sau = 350, paune do sau = 175,
    do hazaar paanch sau = 2500, pandrah = 15, pachaas = 50.
    """
    toks = _tokens(text)
    out: list[Num] = []
    i = 0
    while i < len(toks):
        tok, start, end = toks[i]
        prefix = 0.0
        j = i
        if tok in PREFIX and j + 1 < len(toks):
            prefix = PREFIX[tok]
            j += 1
            tok = toks[j][0]
        base = _digit(tok)
        if base is None:
            base = UNITS.get(tok) or FRACTIONS.get(tok)
        if base is None and tok in AMBIGUOUS_UNITS and j + 1 < len(toks):
            nxt = toks[j + 1][0]
            if nxt in MULTIPLIERS or nxt in MONEY:
                base = AMBIGUOUS_UNITS[tok]
        if base is None:
            i += 1
            continue
        value = base + prefix if prefix else base
        total, current = 0.0, value
        k = j + 1
        # Multipliers and following parts: "do hazaar paanch sau" = 2000 + 500
        while k < len(toks):
            t = toks[k][0]
            if t in MULTIPLIERS:
                mult = MULTIPLIERS[t]
                if mult >= 1000:
                    total += current * mult
                    current = 0.0
                else:
                    current *= mult
                k += 1
                continue
            nxt_val = _digit(t) or UNITS.get(t)
            if nxt_val is not None and (total or current) and k + 1 < len(toks) and toks[k + 1][0] in MULTIPLIERS:
                # "do hazaar paanch sau": the next part has its own multiplier
                total += current
                current = nxt_val
                k += 1
                continue
            break
        out.append(Num(total + current, start, toks[k - 1][2]))
        i = k
    return out


def parse_amounts(text: str) -> list[float]:
    """Rupee amounts: a number next to a money word or ₹ sign."""
    toks = _tokens(text)
    # Word forms ("500 rupees") own the number before them; prefix forms ("₹500", "Rs 500",
    # "fees 500") own the number after them. So "rupees 5 tarikh" does not read 5 as money.
    before = [(st, en) for t, st, en in toks if t in MONEY and t not in PREFIX_MONEY]
    after = [(st, en) for t, st, en in toks if t in PREFIX_MONEY]
    if not before and not after:
        return []
    out = []
    for n in parse_numbers(text):
        near = any(0 <= ms - n.end <= 3 for ms, _ in before) or any(0 <= n.start - me <= 3 for _, me in after)
        if near and n.value not in out:
            out.append(n.value)
    return out


def format_amount(value: float) -> str:
    whole = int(value) if float(value).is_integer() else value
    if isinstance(whole, int):
        s = f"{whole:,}"
        # Indian grouping: 1,00,000
        if whole >= 100000:
            head, tail = str(whole)[:-3], str(whole)[-3:]
            head = re.sub(r"(\d)(?=(\d\d)+$)", r"\1,", head)
            s = f"{head},{tail}"
        return f"₹{s}"
    return f"₹{value:,.2f}"


# ---------------- clock times ----------------

_MORNING = {"subah", "savere", "morning", "सुबह", "सवेरे"}
_AFTERNOON = {"dopahar", "dopehar", "afternoon", "दोपहर"}
_EVENING = {"shaam", "sham", "evening", "शाम"}
_NIGHT = {"raat", "night", "रात"}
PART_OF_DAY = _MORNING | _AFTERNOON | _EVENING | _NIGHT


def parse_times(text: str) -> list[str]:
    """Clock times as HH:MM. '6 baje' without a part of day is skipped (ambiguous)."""
    low = text.lower()
    words = set(t for t, _, _ in _tokens(low))
    out: list[str] = []
    for m in re.finditer(r"(\d{1,2})[:.](\d{2})\s*(am|pm)?", low):
        h, mi = int(m.group(1)), int(m.group(2))
        if m.group(3) == "pm" and h < 12:
            h += 12
        if m.group(3) == "am" and h == 12:
            h = 0
        if h < 24 and mi < 60:
            out.append(f"{h:02d}:{mi:02d}")
    clock = re.compile(
        r"(?<![\d:.])((?:sawa|saade|sade|paune|सवा|साढ़े|पौने)\s+)?(\d{1,2}|" + "|".join(map(re.escape, UNITS)) +
        r")\s*(baje|bje|बजे|am|pm|o'?clock)", re.IGNORECASE)
    for m in clock.finditer(low):
        n = parse_numbers(m.group(0))
        if not n:
            continue
        v = n[0].value
        if v >= 24:
            continue
        h, mi = int(v), int(round((v - int(v)) * 60))
        suffix = m.group(3)
        if suffix == "pm" or words & (_EVENING | _AFTERNOON) or (words & _NIGHT and h >= 6):
            if h < 12:
                h += 12
        elif not (suffix == "am" or words & _MORNING):
            continue  # "6 baje": morning or evening? Not guessed.
        t = f"{h % 24:02d}:{mi:02d}"
        if t not in out:
            out.append(t)
    return out


# ---------------- relative dates ----------------

_FUTURE = re.compile(
    r"\b(jana|jaana|aana|ana|lena|leni|dena|deni|karna|karni|bharna|bharni|hai|hoga|hogi|milega|milegi|"
    r"aayega|aayegi|jayenge|chahiye|will|tomorrow|को|जाना|आना|लेना|देना|करना|भरना|होगा|मिलेगा)\b",
    re.IGNORECASE)
_PAST = re.compile(
    r"\b(tha|thi|the|gaya|gayi|gaye|kiya|kiye|liya|mila|mili|hua|hui|yesterday|"
    r"था|थी|थे|गया|गई|किया|लिया|मिला|हुआ)\b", re.IGNORECASE)
_WEEKDAYS = {
    0: ["monday", "somvar", "somwar", "मंडे", "सोमवार"],
    1: ["tuesday", "mangalvar", "mangalwar", "मंगलवार"],
    2: ["wednesday", "budhvar", "budhwar", "बुधवार"],
    3: ["thursday", "guruvar", "guruwar", "गुरुवार"],
    4: ["friday", "shukravar", "shukrawar", "फ्राइडे", "शुक्रवार"],
    5: ["saturday", "shanivar", "shaniwar", "शनिवार"],
    6: ["sunday", "ravivar", "raviwar", "संडे", "रविवार"],
}
_MONTHS = {m: i + 1 for i, names in enumerate([
    ["january", "jan", "जनवरी"], ["february", "feb", "फ़रवरी", "फरवरी"], ["march", "mar", "मार्च"],
    ["april", "apr", "अप्रैल"], ["may", "मई"], ["june", "jun", "जून"], ["july", "jul", "जुलाई"],
    ["august", "aug", "अगस्त"], ["september", "sep", "sept", "सितंबर"], ["october", "oct", "अक्टूबर"],
    ["november", "nov", "नवंबर"], ["december", "dec", "दिसंबर"]]) for m in names}


@dataclass
class DateMention:
    phrase: str
    value: date | None = None  # one clear date
    choices: list[date] = field(default_factory=list)  # ambiguous: these readings
    vague: bool = False  # "agle hafte": a period, not a day
    past: bool = False  # about the past, so not an action date


def _edge(word: str) -> str:
    return r"(?<!" + _WORD_CHARS + ")" + re.escape(word) + r"(?!" + _WORD_CHARS + ")"


def _has(word_list, text: str) -> re.Match | None:
    for w in word_list:
        m = re.search(_edge(w), text, re.IGNORECASE)
        if m:
            return m
    return None


def resolve_dates(text: str, today: date) -> list[DateMention]:
    """Dates said in one sentence. 'kal' and 'parso' mean tomorrow / day after when the verb looks
    ahead, yesterday / day before when it looks back, and stay ambiguous otherwise."""
    out: list[DateMention] = []
    future = bool(_FUTURE.search(text))
    past = bool(_PAST.search(text))
    if m := _has(["aaj", "today", "आज"], text):
        out.append(DateMention(m.group(0), today))
    if m := _has(["tomorrow"], text):
        out.append(DateMention(m.group(0), today + timedelta(days=1)))
    for words, days in ((["kal", "कल"], 1), (["parso", "parson", "परसों", "परसो"], 2)):
        if m := _has(words, text):
            ahead, behind = today + timedelta(days=days), today - timedelta(days=days)
            if past and not future:
                out.append(DateMention(m.group(0), past=True))
            elif future and not past:
                out.append(DateMention(m.group(0), ahead))
            else:
                out.append(DateMention(m.group(0), choices=[ahead, behind]))
    if m := re.search(r"(agle|agla|agli|next|अगले|अगला)\s+(hafte|hafta|week|हफ्ते|हफ़्ते|सप्ताह|mahine|month|महीने)",
                      text, re.IGNORECASE):
        out.append(DateMention(m.group(0), vague=True))
    for m in re.finditer(r"(\d{1,2}|" + "|".join(map(re.escape, UNITS)) + r")\s+(din|days?|दिन)\s+(baad|bad|mein|later|बाद|में)",
                         text, re.IGNORECASE):
        n = parse_numbers(m.group(1))
        if n:
            out.append(DateMention(m.group(0), today + timedelta(days=int(n[0].value))))
    # "15 tarikh", "15th", "15 December", "December 15"
    for m in re.finditer(r"(\d{1,2})\s*(?:st|nd|rd|th)?\s*(tarikh|tareekh|तारीख़|तारीख|" + "|".join(_MONTHS) + r")\b",
                         text, re.IGNORECASE):
        day_n = int(m.group(1))
        unit = m.group(2).lower()
        month = _MONTHS.get(unit)
        out.append(DateMention(m.group(0), _next_date(today, day_n, month)))
    for m in re.finditer(r"\b(" + "|".join(k for k in _MONTHS if k.isascii()) + r")\s+(\d{1,2})\b", text, re.IGNORECASE):
        out.append(DateMention(m.group(0), _next_date(today, int(m.group(2)), _MONTHS[m.group(1).lower()])))
    # a weekday on its own ("Friday ko"); "next Monday" is clarified elsewhere
    if not re.search(r"(next|agle|agla|अगले|नेक्स्ट)\s+\S+", text, re.IGNORECASE):
        for wd, names in _WEEKDAYS.items():
            if m := _has(names, text):
                out.append(DateMention(m.group(0), today + timedelta(days=(wd - today.weekday()) % 7 or 7)))
    return [d for d in out if d.value is None or d.value >= today or d.past]


def _next_date(today: date, day_n: int, month: int | None) -> date | None:
    if not 1 <= day_n <= 31:
        return None
    for add in range(0, 13):
        y = today.year + (today.month - 1 + add) // 12
        mth = month or ((today.month - 1 + add) % 12 + 1)
        if month and add:
            y = today.year + (1 if month < today.month or (month == today.month and day_n < today.day) else 0)
        try:
            d = date(y, mth, day_n)
        except ValueError:
            if month:
                return None
            continue
        if d >= today:
            return d
        if month:
            continue
    return None


def distinct_dates(mentions: list[DateMention]) -> list[date]:
    seen: list[date] = []
    for m in mentions:
        if m.value and m.value not in seen:
            seen.append(m.value)
    return seen
