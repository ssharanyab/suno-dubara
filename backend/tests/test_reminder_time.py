from datetime import datetime

import pytest

from app.services.reminder_time import IST, parse_reminder_time

NOW = datetime(2026, 12, 13, 9, 17, tzinfo=IST)  # Sunday


@pytest.mark.parametrize(
    "text, expected",
    [
        ("kal shaam 6 baje", "2026-12-14 18:00"),
        ("kal shaam 6 baje yaad dila do", "2026-12-14 18:00"),
        ("yaad dila do kal shaam ko chhe baje", "2026-12-14 18:00"),
        ("raat do baje", "2026-12-14 02:00"),
        ("dopahar do baje yaad dila do", "2026-12-13 14:00"),
        ("ek baar shaam 7 baje yaad dilana", "2026-12-13 19:00"),
        ("कल शाम ६ बजे", "2026-12-14 18:00"),
        ("कल शाम को याद दिला दो ७ बजे", "2026-12-14 19:00"),
        ("tomorrow 6 pm", "2026-12-14 18:00"),
        ("tomorrow at six pm", "2026-12-14 18:00"),
        ("shaam saade chhe baje", "2026-12-13 18:30"),
        ("15 December ko shaam 6 baje", "2026-12-15 18:00"),
        ("December 15 at 9 am", "2026-12-15 09:00"),
        ("15 tarikh ko subah 10 baje", "2026-12-15 10:00"),
        ("5 January ko subah 10 baje", "2027-01-05 10:00"),
        ("amma ko kal shaam 6 baje", "2026-12-14 18:00"),
        ("raat 12 baje", "2026-12-14 00:00"),
        ("2 goli kal raat 9 baje", "2026-12-14 21:00"),
    ],
)
def test_clear_times(text, expected):
    result = parse_reminder_time(text, NOW)
    assert result.at is not None, result
    assert result.at.strftime("%Y-%m-%d %H:%M") == expected


@pytest.mark.parametrize(
    "text",
    [
        "shaam ko yaad dila do",
        "kal subah yaad dila do",
        "kal yaad dila do",
        "ek baar shaam ko yaad dilana",
        "2 ghante baad",
        "31 April ko 6 pm",
    ],
)
def test_no_time_is_invented(text):
    result = parse_reminder_time(text, NOW)
    assert result.at is None
    assert result.needs == "time"


def test_bare_hour_asks_morning_or_evening():
    assert parse_reminder_time("kal 6 baje", NOW).needs == "period"
