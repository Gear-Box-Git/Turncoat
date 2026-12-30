#!/usr/bin/env python3
"""Fetches the pinned Godot and the export templates a release needs (Linux).

    python3 tools/release/get_godot.py <folder for the editor>

Checks both downloads against pinned SHA-512 sums. Does nothing when they are
already there, so CI can cache the folder and the templates.
"""
import hashlib
import shutil
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

VERSION = "4.7.2"
URL = f"https://github.com/godotengine/godot/releases/download/{VERSION}-stable/"
EDITOR = f"Godot_v{VERSION}-stable_linux.x86_64"
TEMPLATES = f"Godot_v{VERSION}-stable_export_templates.tpz"
SUMS = {
    EDITOR + ".zip": "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65",
    TEMPLATES: "ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079",
}
WANTED = ["linux_release.x86_64", "windows_release_x86_64.exe", "macos.zip", "version.txt"]


def fetch(name, to):
    with urllib.request.urlopen(URL + name) as r, open(to, "wb") as f:
        shutil.copyfileobj(r, f, 1 << 20)
    with open(to, "rb") as f:
        if hashlib.file_digest(f, "sha512").hexdigest() != SUMS[name]:
            sys.exit(f"{name} is not the file that was pinned")


def main():
    home = Path(sys.argv[1]).expanduser().resolve()
    templates = Path(f"~/.local/share/godot/export_templates/{VERSION}.stable").expanduser()
    home.mkdir(parents=True, exist_ok=True)
    templates.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        if not (home / "godot").exists():
            fetch(EDITOR + ".zip", Path(tmp) / "e.zip")
            with zipfile.ZipFile(Path(tmp) / "e.zip") as z:
                z.extract(EDITOR, tmp)
            shutil.move(Path(tmp) / EDITOR, home / "godot")
            (home / "godot").chmod(0o755)
        if not all((templates / w).exists() for w in WANTED):
            fetch(TEMPLATES, Path(tmp) / "t.zip")
            with zipfile.ZipFile(Path(tmp) / "t.zip") as z:
                for w in WANTED:
                    with z.open("templates/" + w) as a, open(templates / w, "wb") as b:
                        shutil.copyfileobj(a, b, 1 << 20)
    print(home / "godot")


if __name__ == "__main__":
    main()
