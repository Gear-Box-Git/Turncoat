#!/usr/bin/env python3
"""Clean-install test: unpacks a finished download as a player would, on a
computer that has never had the game, and plays it.

    python3 tools/release/smoke.py <folder with the archives> [--picture] [--window] [--keep folder]

Picks the archive for this computer. Phases: first start and save, second
start, every packed file opens, the first job played to its end by the bot,
with --picture (needs a display) the title and the city drawn, and with
--window (needs a display) quitting while the title's builder thread works.
"""
import argparse
import hashlib
import json
import os
import platform
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
NAME = {"Windows": "windows", "Linux": "linux", "Darwin": "macos"}[platform.system()]
LIMIT = 900


def unpack(archive, to):
    if archive.name.endswith(".tar.gz"):
        with tarfile.open(archive) as t:
            t.extractall(to, filter="data")
    elif NAME == "macos":  # as Finder does, keeping file modes
        subprocess.run(["ditto", "-x", "-k", archive, to], check=True)
    else:
        with zipfile.ZipFile(archive) as z:
            z.extractall(to)


def binary(app):
    return app / "Contents/MacOS/Turncoat" if app.suffix == ".app" else app


def home_env(home):
    """An empty home, so nothing from this computer can help the game along."""
    env = {k: v for k, v in os.environ.items() if not k.startswith(("XDG_DATA", "XDG_CONFIG", "XDG_CACHE", "GODOT"))}
    env.update(HOME=str(home), USERPROFILE=str(home), APPDATA=str(home / "Roaming"), LOCALAPPDATA=str(home / "Local"))
    for d in (home / "Roaming", home / "Local"):
        d.mkdir(parents=True, exist_ok=True)
    return env


def main():
    a = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    a.add_argument("folder", type=Path)
    a.add_argument("--picture", action="store_true")
    a.add_argument("--window", action="store_true")
    a.add_argument("--keep", type=Path, help="where to leave reports, logs and pictures")
    o = a.parse_args()
    folder = o.folder.resolve()
    build = json.loads((folder / "build.json").read_text())
    entry = build["builds"][NAME]
    archive = folder / entry["file"]
    sums = dict(reversed(x.split("  ")) for x in (folder / "SHA256SUMS.txt").read_text().splitlines())
    if hashlib.sha256(archive.read_bytes()).hexdigest() != sums[archive.name]:
        sys.exit(f"{archive.name} does not match its checksum")

    failed = []
    with tempfile.TemporaryDirectory(prefix="turncoat smoke ", ignore_cleanup_errors=True) as tmp:  # a space, on purpose
        tmp = Path(tmp).resolve()
        shipped = tmp / "Fresh install"
        shipped.mkdir()
        unpack(archive, shipped)
        app = shipped / entry["start"]
        papers = shipped if NAME == "macos" else app.parent
        for need in ("README.txt", "licences/Turncoat.txt", "licences/Godot.txt", "licences/CREDITS.md"):
            if not (papers / need).exists():
                failed.append(f"{need} is missing from the download")
        if NAME == "macos":
            r = subprocess.run(["codesign", "--verify", "--deep", "--strict", "--verbose=2", app], capture_output=True, text=True)
            if r.returncode:
                failed.append("the app's signature is broken: " + r.stderr.strip())
        env = home_env(tmp / "home")

        def as_shipped(when):
            """With nothing beside it. It is closed at several moments, because
            what is left open depends on when a player quits."""
            for frames in (1, 10, 20, 40, 60, 120, 300):
                r = subprocess.run([binary(app), "--headless", "--verbose", "--quit-after", str(frames)], cwd=tmp, env=env,
                                   timeout=LIMIT, stdin=subprocess.DEVNULL, capture_output=True, text=True,
                                   encoding="utf-8", errors="replace")
                said = (r.stdout + r.stderr).splitlines()
                bad = [x.strip() for x in said if "ERROR" in x]
                what = f"as shipped, {when}, closed after {frames} frames"
                if r.returncode or bad:
                    # --verbose names what was still held when the game closed.
                    left = [x.strip() for x in said if "still in use:" in x or "Leaked instance:" in x]
                    failed.append(f"{what}: exit {r.returncode}\n    " + "\n    ".join(bad[:10] + left[:60]))
                print(f"{'FAIL' if r.returncode or bad else 'ok  '} {what}", flush=True)

        as_shipped("new computer")
        shutil.rmtree(tmp / "home")
        env = home_env(tmp / "home")

        probe = tmp / "smoke_probe.gd"
        shutil.copy(HERE / "smoke_probe.gd", probe)
        hook = binary(app).parent / "override.cfg"
        hook.write_text(f'[autoload]\nSmoke="*{probe.as_posix()}"\n', encoding="utf-8")
        reports = tmp / "reports"
        reports.mkdir()
        for phase in ["boot", "again", "files", "job"] + (["picture"] if o.picture else []) + (["quit engine", "quit window", "quit button"] if o.window else []):
            phase, _, way = phase.partition(" ")
            out = reports / f"{phase}.json"
            out.unlink(missing_ok=True)
            args = [binary(app)]
            size = {"picture": "960x540", "quit": "320x180"}.get(phase)
            args += ["--resolution", size, "--audio-driver", "Dummy", "--verbose"] if size else ["--headless"]
            args += ["--fixed-fps", "60"] if phase in ("job", "picture") else []
            t0 = time.time()
            with open(reports / f"{phase}.log", "wb") as log:
                try:
                    code = subprocess.run([*args, "--", f"--phase={phase}", f"--way={way}", f"--out={out.as_posix()}"], cwd=tmp, env=env,
                                          timeout=LIMIT, stdin=subprocess.DEVNULL, stdout=log, stderr=log).returncode
                except subprocess.TimeoutExpired:
                    code = "timed out"
            rep = json.loads(out.read_text(encoding="utf-8")) if out.exists() else {"ok": False, "problems": ["no report"], "facts": {}}
            bad = list(rep["problems"])
            text = (reports / f"{phase}.log").read_text(encoding="utf-8", errors="replace")
            if phase == "quit":
                # What came before is in the report, but for the engine trying
                # one graphics driver after another, which is no fault.
                after = text.partition("PROBE LEAVES")[2].splitlines()
                bad += [x.strip() for x in after if "ERROR" in x or "did not finish" in x][:10]
            if code != 0:
                bad.append(f"exit {code}")
            f = rep["facts"]
            if f and (f["version"] != build["version"] or not f["template"] or f["debug"]):
                bad.append(f"not the release build that was asked for: {f}")
            if f and not Path(f["user_dir"]).resolve().is_relative_to(tmp):
                bad.append(f"not a clean start: used {f['user_dir']}")
            print(f"{'FAIL' if bad else 'ok  '} {phase} {way}{' ' if way else ''}({time.time() - t0:.0f} s) {json.dumps(f)}", flush=True)
            if bad:
                failed.append(f"{phase} {way}".strip() + ": " + "\n    ".join(bad))
                print("\n".join(x for x in text.splitlines() if not x.strip().startswith("VK_"))[-4000:])
        # Again as it ships: past the first-run pages now, so it reaches the title.
        hook.unlink()
        as_shipped("played before")
        if o.keep:
            shutil.copytree(reports, o.keep, dirs_exist_ok=True)
    if failed:
        sys.exit("\nFAILED\n  " + "\n  ".join(failed))
    print(f"{archive.name}: installed clean, started, saved and played")


if __name__ == "__main__":
    main()
