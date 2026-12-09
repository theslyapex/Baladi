#!/usr/bin/env python3
"""Validate the Baladi level bank for structural and letter-multiset errors."""
import json
import sys
import unicodedata
from collections import Counter
from pathlib import Path

path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("data/levels/levels.json")
data = json.loads(path.read_text(encoding="utf-8"))
levels = data.get("levels", [])

def normalize(value: str) -> str:
    value = unicodedata.normalize("NFC", value)
    return value.replace("ي", "ی").replace("ك", "ک").replace("\u200c", "").replace("ۀ", "ه").replace("ة", "ه")

errors = []
ids = [level.get("id") for level in levels]
if len(levels) != 1000 or ids != list(range(1, 1001)):
    errors.append("Level IDs must be exactly 1..1000.")

for level in levels:
    level_id = level.get("id")
    letters = Counter(normalize("".join(level.get("letters", []))))
    answers = level.get("answers", [])
    if len(answers) != len(set(answers)):
        errors.append(f"Level {level_id}: duplicate answers.")
    if 101 <= level_id <= 190 and len(answers) != 4:
        errors.append(f"Level {level_id}: expected exactly four answers.")
    for answer in answers:
        remaining = letters.copy()
        for char in normalize(answer):
            if remaining[char] <= 0:
                errors.append(f"Level {level_id}: '{answer}' cannot be formed from its letters.")
                break
            remaining[char] -= 1

if errors:
    print("\n".join(errors))
    raise SystemExit(1)
print(f"Validated {len(levels)} levels; letter counts and answer uniqueness are consistent.")
