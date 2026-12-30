#!/usr/bin/env python3
"""Exports Turncoat for Windows, Linux and macOS and packs each for download.

    python3 tools/release/build.py [--version 1.2.3] [--only linux] [--out dist]

Works on a copy of game/, so the project folder is never changed. Needs Godot
(GODOT, or `godot` on the PATH) and its export templates: see get_godot.py.
"""
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
GODOT = os.environ.get("GODOT_BIN", "godot")
SEMVER = re.compile(r"^\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?$")
TARGETS = {
    # preset, file Godot writes, platform tag in the archive's name, how to start it
    "windows": ("Windows", "Turncoat.exe", "windows-x86_64.zip", "Turncoat.exe"),
    "linux": ("Linux", "Turncoat.x86_64", "linux-x86_64.tar.gz", "Turncoat.x86_64"),
    "macos": ("macOS", "Turncoat.zip", "macos-universal.zip", "Turncoat.app"),
}


def godot(*args, cwd):
    """Godot can report an export error and still return 0, so read what it says."""
    r = subprocess.run([GODOT, "--headless", *map(str, args)], cwd=cwd, text=True, encoding="utf-8",
                       errors="replace", stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    bad = [x for x in r.stdout.splitlines() if re.search(r"\b(ERROR|SCRIPT ERROR|Parse Error)\b", x)]
    return r.returncode, bad, r.stdout


def project_version(text):
    return re.search(r'^config/version="([^"]+)"', text, re.M).group(1)


def stage(work, version):
    """A copy of the project with the version stamped in and the texture format
    that Apple chips need switched on."""
    game = work / "game"
    # Reuse the import cache when there is one; tests and tools stay out.
    shutil.copytree(ROOT / "game", game, ignore=lambda d, names: ["tests"] if Path(d) == ROOT / "game" else [])
    p = game / "project.godot"
    text = p.read_text(encoding="utf-8")
    text = re.sub(r'^config/version="[^"]*"', f'config/version="{version}"', text, flags=re.M)
    if "import_etc2_astc" not in text:
        text = text.replace("[rendering]\n", "[rendering]\n\ntextures/vram_compression/import_etc2_astc=true\n", 1)
    if "import_etc2_astc=true" not in text:
        sys.exit("could not switch on ETC2/ASTC textures, which the macOS build needs")
    p.write_text(text, encoding="utf-8")
    number = version.split("-")[0]
    p = game / "export_presets.cfg"
    text = p.read_text(encoding="utf-8")
    for key, v in (("application/file_version", number + ".0"), ("application/product_version", number + ".0"),
                   ("application/short_version", number), ("application/version", number)):
        text = re.sub(rf'^{key}=".*"', f'{key}="{v}"', text, flags=re.M)
    p.write_text(text, encoding="utf-8")
    code, bad, log = godot("--path", game, "--import", cwd=work)
    if code or bad:  # a first import can trip over the order of things; a second must not
        code, bad, log = godot("--path", game, "--import", cwd=work)
    if code or bad:
        sys.exit(log + "\nimport failed")
    return game


def papers(work, version):
    """What goes beside the game: how to start it, licences and credits."""
    d = work / "papers"
    (d / "licences").mkdir(parents=True)
    text = (HERE / "PLAYERS.txt").read_text(encoding="utf-8").replace("{version}", version)
    (d / "README.txt").write_text(text, encoding="utf-8", newline="\r\n")
    shutil.copy(ROOT / "LICENSE", d / "licences" / "Turncoat.txt")
    shutil.copy(ROOT / "CREDITS.md", d / "licences" / "CREDITS.md")
    for f in sorted((ROOT / "game/assets/fonts").glob("*OFL*.txt")):
        shutil.copy(f, d / "licences" / f.name)
    engine = d / "licences" / "Godot.txt"
    code, bad, log = godot("-s", HERE / "notices.gd", "--", engine, cwd=work)
    if code or bad or not engine.exists():
        sys.exit(log + "\ncould not write the engine notices")
    return d


def pack(name, made, paper, dest, top):
    if name == "macos":
        # Godot's own zip keeps the bundle's file modes; add the papers to it.
        shutil.copy(made / "Turncoat.zip", dest)
        with zipfile.ZipFile(dest, "a", zipfile.ZIP_DEFLATED) as z:
            for f in sorted(x for x in paper.rglob("*") if x.is_file()):
                z.write(f, f.relative_to(paper).as_posix())
        return
    files = [(f, f.relative_to(base)) for base in (made, paper) for f in sorted(base.rglob("*")) if f.is_file()]
    if name == "windows":
        with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
            for f, rel in files:
                z.write(f, f"{top}/{rel.as_posix()}")
        return

    def tidy(i):
        i.uid = i.gid = 0
        i.uname = i.gname = ""
        i.mode = 0o755 if i.name.endswith(".x86_64") else 0o644
        return i
    with tarfile.open(dest, "w:gz", compresslevel=6) as t:
        for f, rel in files:
            t.add(f, f"{top}/{rel.as_posix()}", filter=tidy)


def main():
    a = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    a.add_argument("--version", help="defaults to the one in project.godot; a leading v is dropped")
    a.add_argument("--only", choices=TARGETS, action="append")
    a.add_argument("--out", default=ROOT / "dist", type=Path)
    o = a.parse_args()
    version = o.version or project_version((ROOT / "game/project.godot").read_text(encoding="utf-8"))
    version = version.removeprefix("v")
    if not SEMVER.match(version):
        sys.exit(f"{version!r} is not a version like 1.2.3 or 1.2.3-beta.1")
    out = o.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    for old in list(out.glob("Turncoat-*")) + [out / "SHA256SUMS.txt", out / "build.json"]:
        old.unlink(missing_ok=True)
    sums, builds = [], {}
    with tempfile.TemporaryDirectory(prefix="turncoat-build-") as tmp:
        work = Path(tmp)
        game = stage(work, version)
        paper = papers(work, version)
        for name in o.only or TARGETS:
            preset, file, tag, start = TARGETS[name]
            made = work / name
            made.mkdir()
            code, bad, log = godot("--path", game, "--export-release", preset, made / file, cwd=work)
            if code or bad or not (made / file).exists():
                sys.exit(f"{log}\nexport for {name} failed")
            top = f"Turncoat-{version}"
            dest = out / f"{top}-{tag}"
            pack(name, made, paper, dest, top)
            shutil.rmtree(made)
            sums.append(f"{hashlib.sha256(dest.read_bytes()).hexdigest()}  {dest.name}")
            builds[name] = {"file": dest.name, "start": start if name == "macos" else f"{top}/{start}"}
            print(f"{dest.name}  {dest.stat().st_size / 1e6:.0f} MB", flush=True)
    (out / "SHA256SUMS.txt").write_text("\n".join(sums) + "\n", newline="\n")
    (out / "build.json").write_text(json.dumps({"version": version, "builds": builds}, indent=2) + "\n")


if __name__ == "__main__":
    main()
