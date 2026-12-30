#!/usr/bin/env python3
"""Takes the README's pictures again, straight from the game (docs/pictures/*.jpg).

    python3 tools/pictures/take.py ~/godot/godot                 all of them
    python3 tools/pictures/take.py ~/godot/godot hunt dome       only these
    python3 tools/pictures/take.py ~/godot/godot --draft /tmp/p  small and quick, somewhere else

Each picture is a run of its own with an empty home, so it never shows your saves or settings.
The day, the way Ilo moves and the camera are fixed in take.gd. Nothing is edited afterwards.
Needs a display; without one it uses xvfb-run. Import the project first: godot --headless --path game --import
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "tools/pictures"
NAMES = ["laundry", *re.findall(r'^\t"(\w+)": \{"job"', (HERE / "take.gd").read_text(), re.M)]
LARGEST = 400 * 1024


def take(godot: str, name: str, out: Path, draft: bool) -> str:
    """Returns what went wrong, or nothing."""
    path = out / f"{name}.jpg"
    path.unlink(missing_ok=True)
    cmd = [godot, "--path", str(ROOT / "game"), "--audio-driver", "Dummy", "--fixed-fps", "60",
           "--resolution", "960x540" if draft else "1920x1080",
           "-s", str(ROOT / "tools/characters/preview/late.gd"), "--", str(HERE / "take.gd"), name, str(path)]
    if sys.platform == "linux" and not os.environ.get("DISPLAY") and not os.environ.get("WAYLAND_DISPLAY"):
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", *cmd]
    with tempfile.TemporaryDirectory() as home:
        env = {**os.environ, "QUALITY": "2" if draft else "3", "XDG_DATA_HOME": home, "APPDATA": home}
        if sys.platform == "darwin":
            env["HOME"] = home
        try:
            run = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=1800)
        except subprocess.TimeoutExpired:
            return f"{name}: no picture after 30 minutes"
    if "SCRIPT ERROR" in run.stdout + run.stderr or not path.exists():
        return f"{name}: failed\n{(run.stdout + run.stderr)[-2000:]}"
    size = path.stat().st_size
    print(f"{path}: {size // 1024} KB", flush=True)
    return f"{name}: {size // 1024} KB is too large" if size > LARGEST else ""


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("godot")
    ap.add_argument("names", nargs="*", metavar="name", help=", ".join(NAMES))
    ap.add_argument("--draft", type=Path, metavar="FOLDER")
    ap.add_argument("--jobs", type=int, default=2, help="how many at once")
    a = ap.parse_args()
    if unknown := set(a.names) - set(NAMES):
        ap.error(f"no picture called {', '.join(sorted(unknown))}; there are {', '.join(NAMES)}")
    godot = shutil.which(os.path.expanduser(a.godot)) or ap.error(f"cannot run {a.godot}")
    out = (a.draft or ROOT / "docs/pictures").resolve()
    out.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(a.jobs) as pool:
        wrong = [w for w in pool.map(lambda n: take(godot, n, out, bool(a.draft)), a.names or NAMES) if w]
    if wrong:
        sys.exit("\n".join(wrong))


if __name__ == "__main__":
    main()
