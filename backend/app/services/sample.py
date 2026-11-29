from app.schemas import ActionItem, ClarifyingQuestion, Extraction, ItemStatus

SAMPLE_TRANSCRIPT = (
    "Doctor bola subah tablet khane ke baad leni hai, dusri raat ko. "
    "Blood test next Monday."
)


def sample_extraction() -> Extraction:
    return Extraction(
        context="A doctor visit, two tablets, and a blood test.",
        emergency=False,
        sample_mode=True,
        items=[
            ActionItem(
                id="morning-tablet",
                category="medicine",
                status=ItemStatus.unclear,
                source_phrase="subah tablet khane ke baad",
                display_text="Take the first tablet after breakfast.",
                spoken_text="Take the first tablet after breakfast.",
                risk="Confirm medicine name and instructions with a healthcare professional.",
            ),
            ActionItem(
                id="night-tablet",
                category="medicine",
                status=ItemStatus.unclear,
                source_phrase="dusri raat ko",
                display_text="Take the second tablet at night.",
                spoken_text="Take the second tablet at night.",
                risk="Confirm medicine name and instructions with a healthcare professional.",
            ),
            ActionItem(
                id="blood-test",
                category="deadline",
                status=ItemStatus.unclear,
                source_phrase="Blood test next Monday",
                display_text="Get a blood test; confirm which Monday.",
                spoken_text="Get a blood test; confirm which Monday.",
                risk=None,
            ),
        ],
        questions=[
            ClarifyingQuestion(
                item_id="morning-tablet",
                prompt="What is the name of the first tablet?",
                source_phrase="subah tablet khane ke baad",
                choices=[],
            ),
            ClarifyingQuestion(
                item_id="night-tablet",
                prompt="What is the name of the second tablet?",
                source_phrase="dusri raat ko",
                choices=[],
            ),
            ClarifyingQuestion(
                item_id="blood-test",
                prompt="Which Monday did they mean?",
                source_phrase="Blood test next Monday",
                choices=["Monday, 30 November 2026", "Monday, 7 December 2026"],
            ),
        ],
    )
