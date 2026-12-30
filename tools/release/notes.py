#!/usr/bin/env python3
"""Prints the CHANGELOG section for a version, as release notes.

    python3 tools/release/notes.py 1.2.3

Fails when there is no such section or it is empty, so nothing is released
without saying what changed.
"""
import re
import sys
from pathlib import Path

LOG = Path(__file__).resolve().parents[2] / "CHANGELOG.md"


def section(text, version):
    m = re.search(rf"^## \[{re.escape(version)}\][^\n]*\n(.*?)(?=^## |^\[[^\]]+\]: |\Z)", text, re.M | re.S)
    return m.group(1).strip() if m else ""


if __name__ == "__main__":
    want = sys.argv[1].removeprefix("v")
    notes = section(LOG.read_text(encoding="utf-8"), want)
    if not notes:
        sys.exit(f"CHANGELOG.md has nothing under [{want}]")
    print(notes)
