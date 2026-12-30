#!/usr/bin/env python3
"""Makes the repository's labels match .github/labels.json, with the gh CLI.

    python3 tools/release/labels.py OWNER/REPO

Adds and updates. Never deletes: labels that are not in the file are listed.
"""
import json
import subprocess
import sys
from pathlib import Path
from urllib.parse import quote

FILE = Path(__file__).resolve().parents[2] / ".github/labels.json"


def api(*args):
    return subprocess.run(["gh", "api", *args], check=True, capture_output=True, text=True).stdout


def main():
    at = f"repos/{sys.argv[1]}/labels"
    have = {x["name"].lower(): x for x in json.loads(api(at + "?per_page=100"))}
    for want in json.loads(FILE.read_text(encoding="utf-8")):
        old = have.pop(want["name"].lower(), None)
        fields = [x for k in ("color", "description") for x in ("-f", f"{k}={want[k]}")]
        if old is None:
            api("-X", "POST", at, "-f", f"name={want['name']}", *fields)
            print("added  ", want["name"])
        elif any((old[k] or "") != want[k] for k in ("color", "description")):
            api("-X", "PATCH", f"{at}/{quote(old['name'], safe='')}", *fields)
            print("updated", want["name"])
    for name in have:
        print("not in the file:", name)


if __name__ == "__main__":
    main()
