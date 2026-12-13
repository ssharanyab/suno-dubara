"""20 made-up conversations for the deterministic layer (no real people or records).

Each case runs through the rule-based path (limited mode), which is fully deterministic,
and lists what must come out. `check(case)` returns the failed expectations.
Today is fixed to Sunday 13 December 2026.
"""
from datetime import date

from app.services.slots import rule_based_extract

TODAY = date(2026, 12, 13)

CASES = [
    {"id": "01-doctor-hinglish",
     "transcript": "Doctor bola subah tablet khane ke baad leni hai, dusri raat ko. Blood test parso karwana hai.",
     "categories": ["medicine", "health"], "dates": {1: "2026-12-15"}, "first_slot": "medicine_name"},
    {"id": "02-medicine-complete",
     "transcript": "Dolo 650 ek goli subah khane ke baad lena hai.",
     "categories": ["medicine"], "no_question_for": [0]},
    {"id": "03-medicine-food-missing",
     "transcript": "Crocin 500 raat ko lena hai.",
     "categories": ["medicine"], "first_slot": "food"},
    {"id": "04-kyc-complete",
     "transcript": "KYC ke liye PAN card aur do photo 15 tarikh tak branch mein jama karna hai.",
     "categories": ["bank"], "dates": {0: "2026-12-15"}, "no_question_for": [0]},
    {"id": "05-kyc-next-week",
     "transcript": "Bank wale bole KYC update karna hai agle hafte.",
     "categories": ["bank"], "first_slot": "date", "dates": {0: None}},
    {"id": "06-emi-dedh-hazaar",
     "transcript": "Loan ki EMI dedh hazaar rupees 5 tarikh ko deni hai.",
     "categories": ["bank"], "amounts": {0: "₹1,500"}, "dates": {0: "2027-01-05"}},
    {"id": "07-aadhaar-bill-parso",
     "transcript": "Aadhaar kendra mein address change ke liye bijli ka bill le jana hai, parso.",
     "categories": ["government"], "dates": {0: "2026-12-15"}, "no_question_for": [0]},
    {"id": "08-electricity-bill",
     "transcript": "Bijli ka bill 2400 rupees 20 December tak bharna hai.",
     "categories": ["government"], "amounts": {0: "₹2,400"}, "dates": {0: "2026-12-20"}},
    {"id": "09-passport-sawa-do-hazaar",
     "transcript": "Passport office 3 din baad jana hai, fees sawa do hazaar.",
     "categories": ["government"], "amounts": {0: "₹2,250"}, "dates": {0: "2026-12-16"}},
    {"id": "10-school-ptm-dhai-sau",
     "transcript": "Teacher ne bola PTM parso hai, aur school fees dhai sau rupaye jama karni hai.",
     "categories": ["school"], "amounts": {0: "₹250"}, "dates": {0: "2026-12-15"}},
    {"id": "11-school-no-date",
     "transcript": "School mein uniform ke liye paise dene hain.",
     "categories": ["school"], "first_slot": "date"},
    {"id": "12-garage-amount-conflict",
     "transcript": "Mechanic ne bola gaadi parso tak ready hogi, kharcha 1500 rupees, nahi 2000 rupees.",
     "categories": ["garage"], "conflict": True, "choices": ["₹1,500", "₹2,000"]},
    {"id": "13-garage-kal-shaam",
     "transcript": "Mechanic ne kaha brake ka kaam 800 rupees ka hai, kal shaam 6 baje gaadi le jana.",
     "categories": ["garage"], "amounts": {0: "₹800"}, "dates": {0: "2026-12-14"}, "times": {0: "18:00"}},
    {"id": "14-appointment-date-conflict",
     "transcript": "Doctor appointment 15 tarikh ko hai, nahi 18 tarikh ko.",
     "categories": ["health"], "conflict": True,
     "choices": ["Tuesday, 15 December 2026", "Friday, 18 December 2026"]},
    {"id": "15-kal-ambiguous",
     "transcript": "Kal bank ka kaam.",
     "categories": ["bank"], "first_slot": "date",
     "choices": ["Monday, 14 December 2026", "Saturday, 12 December 2026"]},
    {"id": "16-kal-past",
     "transcript": "Kal doctor ke paas gaye the, unhone dawai badal di.",
     "categories": ["medicine"], "dates": {0: None}, "first_slot": "medicine_name"},
    {"id": "17-medicine-time-conflict",
     "transcript": "Dawai subah 8 baje leni hai, nahi subah 9 baje.",
     "categories": ["medicine"], "conflict": True, "choices": ["08:00", "09:00"]},
    {"id": "18-emergency",
     "transcript": "Papa ko seene mein dard ho raha hai, doctor ne turant hospital aane ko kaha.",
     "emergency": True},
    {"id": "19-english-complete",
     "transcript": "The pharmacist said take Metformin 500 mg twice a day after meals for 30 days.",
     "categories": ["medicine"], "no_question_for": [0]},
    {"id": "20-devanagari-test",
     "transcript": "डॉक्टर ने कहा पाँच दिन बाद टेस्ट कराना है।",
     "categories": ["health"], "dates": {0: "2026-12-18"}},
]


def check(case: dict) -> list[str]:
    """Run one conversation and return every expectation that was not met."""
    result = rule_based_extract(case["transcript"], "hi", TODAY)
    fails: list[str] = []
    items = result.items
    if not result.limited_mode:
        fails.append("not marked limited_mode")
    for i in items:  # strict source validation: every phrase is verbatim
        if i.source_phrase and i.source_phrase not in case["transcript"]:
            fails.append(f"item {i.id} source phrase not verbatim")
    allq = result.questions + result.ask_later  # asked aloud, then the ask-later list
    for q in allq:
        if q.source_phrase not in case["transcript"]:
            fails.append(f"question for {q.item_id} source phrase not verbatim")
    if "categories" in case and [i.category for i in items] != case["categories"]:
        fails.append(f"categories {[i.category for i in items]} != {case['categories']}")
    for idx, want in case.get("dates", {}).items():
        got = items[idx].date if idx < len(items) else "missing item"
        if got != want:
            fails.append(f"item {idx} date {got} != {want}")
    for idx, want in case.get("amounts", {}).items():
        got = items[idx].amount if idx < len(items) else "missing item"
        if got != want:
            fails.append(f"item {idx} amount {got} != {want}")
    for idx, want in case.get("times", {}).items():
        got = items[idx].time if idx < len(items) else "missing item"
        if got != want:
            fails.append(f"item {idx} time {got} != {want}")
    if case.get("conflict") and not any(i.status.value == "conflicting" for i in items):
        fails.append("conflict not flagged")
    if "first_slot" in case and case["first_slot"] not in [q.slot for q in allq]:
        fails.append(f"no question for slot {case['first_slot']}")
    if "choices" in case and case["choices"] not in [q.choices for q in allq]:
        fails.append(f"no question with choices {case['choices']}")
    if len(result.questions) > 2:
        fails.append("more than two questions asked aloud")
    for idx in case.get("no_question_for", []):
        if idx < len(items) and any(q.item_id == items[idx].id for q in allq):
            fails.append(f"unexpected question for item {idx}")
    if case.get("emergency") and not result.emergency:
        fails.append("emergency not flagged")
    if any(i.status.value == "clear" for i in items):
        fails.append("an item is 'clear' in limited mode")
    return fails
