#!/usr/bin/env python3
"""Turns what is under Unreleased into a version, ready for its pull request.

    python3 tools/release/cut.py 1.2.3 [--intro intro.md] [--date 2027-01-31]

Moves the Unreleased lines of CHANGELOG.md under the new version, with the
intro above them, and sets the version in project.godot. Commits nothing.
"""
import argparse
import datetime
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/release"))
sys.dont_write_bytecode = True
from build import SEMVER  # noqa: E402
from notes import section  # noqa: E402


def main():
    a = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    a.add_argument("version")
    a.add_argument("--intro", type=Path)
    a.add_argument("--date", default=datetime.date.today().isoformat())
    o = a.parse_args()
    version = o.version.removeprefix("v")
    if not SEMVER.match(version):
        sys.exit(f"{version!r} is not a version like 1.2.3 or 1.2.3-beta.1")
    log = ROOT / "CHANGELOG.md"
    text = log.read_text(encoding="utf-8")
    new = section(text, "Unreleased")
    if not new:
        sys.exit("nothing is under Unreleased")
    if section(text, version):
        sys.exit(f"{version} is in the changelog already")
    if o.intro:
        new = o.intro.read_text(encoding="utf-8").strip() + "\n\n" + new
    head, rest = text.split("## [Unreleased]", 1)
    rest = re.sub(r"\A.*?(?=^## |\Z)", "", rest, count=1, flags=re.M | re.S)
    log.write_text(f"{head}## [Unreleased]\n\n## [{version}] - {o.date}\n\n{new}\n" + ("\n" + rest if rest else ""), encoding="utf-8")
    project = ROOT / "game/project.godot"
    text, n = re.subn(r'^config/version="[^"]*"', f'config/version="{version}"', project.read_text(encoding="utf-8"), flags=re.M)
    if n != 1:
        sys.exit("no version in project.godot")
    project.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    main()
