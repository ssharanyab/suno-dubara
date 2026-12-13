"""Prints the pass rate of the 20 made-up conversations (deterministic, offline)."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tests.conversations import CASES, check  # noqa: E402

passed = 0
for case in CASES:
    fails = check(case)
    passed += not fails
    print(("PASS " if not fails else "FAIL ") + case["id"] + ("" if not fails else "  ->  " + "; ".join(fails)))
print(f"\n{passed}/{len(CASES)} passed ({100 * passed / len(CASES):.0f}%)")
