#!/usr/bin/env python3
"""Hours of play in one process, watched for leaks, drift and crashes.

    python3 tools/soak/soak.py <godot> [--hours 2] [--seed 1] [--out folder] [--only round] [--job id] [--picture]

Play is counted in the game's own time, which without a picture runs about three
times as fast as the clock. It uses an empty home of its own, so no real save is
touched. <godot> may also be a finished download, unpacked: its Turncoat.x86_64.
--picture draws it in a small window (through xvfb-run if there is no
display), which is far slower without a graphics card. Exit code 1 for a crash, a script error, a stuck scene or a leak.
Judges only the second half: the first fills caches (each job's props and people).
"""
import argparse
import csv
import json
import os
import shutil
import statistics
import subprocess
import sys
from pathlib import Path

from how import start

## what may be gained per hour of play, once warm
ALLOWED = {"mem_mb": 12.0, "nodes": 10.0, "orphans": 0.5, "links": 0.5, "objects": 400.0, "video_mb": 20.0, "frame_p50_ms": 0.6}


def slope(rows, key):
    """Gain per hour: the median of all pairs, which one odd round cannot sway."""
    clock = "played_s" if float(rows[-1]["played_s"]) > 600 else "wall_s" # menus alone: nothing is played
    pts = [(float(r[clock]) / 3600, float(r[key])) for r in rows]
    s = [(b[1] - a[1]) / (b[0] - a[0]) for i, a in enumerate(pts) for b in pts[i + 1:] if b[0] - a[0] > 0.05]
    return statistics.median(s) if s else 0.0


def judge(out):
    rows = list(csv.DictReader(open(out / "soak.csv")))
    bad = []
    if not rows:
        return ["no round was finished"]
    half = [r for r in rows if float(r["wall_s"]) >= float(rows[-1]["wall_s"]) / 2]
    print(f"{len(rows)} rounds, {float(rows[-1]['played_s']) / 3600:.2f} h of play in {float(rows[-1]['wall_s']) / 60:.0f} min")
    print(f"{'':14}{'first':>10}{'half way':>10}{'last':>10}{'per hour':>10}{'allowed':>10}")
    for k, most in ALLOWED.items():
        ## a round of menus has far cheaper frames than one of play
        some = [r for r in half if r["what"] in ("job", "trial", "again", "return")] if k.startswith("frame") else half
        g = slope(some, k) if some else 0.0
        print(f"{k:14}{float(rows[0][k]):10.2f}{float(half[0][k]):10.2f}{float(rows[-1][k]):10.2f}{g:10.2f}{most:10.2f}")
        if len(half) >= 10 and g > most:
            bad.append(f"{k} grows by {g:.2f} an hour")
    if float(rows[-1]["mem_mb"]) == 0:
        print("A finished download does not count its memory (mem_mb): look for leaks with the editor's engine. The system gave it %.0f MB at first, %.0f half way, %.0f at the end."
              % tuple(float(x["rss_mb"]) for x in (rows[0], half[0], rows[-1])))
    print("longest frame %.0f ms, 95 in 100 under %.1f ms" % (max(float(r["frame_max_ms"]) for r in rows),
          statistics.median(float(r["frame_p95_ms"]) for r in rows)))
    return bad


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("godot")
    ap.add_argument("--hours", type=float, default=2.0)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--out", type=Path, default=Path("build/soak"))
    ap.add_argument("--only", default="")
    ap.add_argument("--job", default="")
    ap.add_argument("--saves", type=Path, help="take up every save in this folder and play it to the end, and nothing else")
    ap.add_argument("--when", default="", help="with --only return: leave only at these moments, such as handed,carrying (all: WHEN in soak_player.gd)")
    ap.add_argument("--picture", action="store_true")
    ap.add_argument("--draw", type=int, default=15, help="with --picture, draw the city in one frame of so many")
    ap.add_argument("--minutes", type=float, default=0.0, help="stop after so long on the clock")
    a = ap.parse_args()
    out = a.out.resolve()
    (out / "home").mkdir(parents=True, exist_ok=True)
    for f in ("soak.csv", "soak.json"):
        (out / f).unlink(missing_ok=True)
    env = dict(os.environ, XDG_DATA_HOME=str(out / "home"), HOME=str(out / "home"), APPDATA=str(out / "home"))
    cmd = start(a.godot, "soak_player", engine=("--headless", "--fixed-fps", "60")) + [
           f"--seconds={a.hours * 3600:.0f}", f"--seed={a.seed}", f"--out={out / 'soak'}", f"--only={a.only}", f"--always={a.job}"]
    if a.saves:
        cmd.append(f"--saves={a.saves.resolve()}")
    if a.when:
        cmd.append(f"--when={a.when}")
    if a.minutes:
        cmd.append(f"--wall={a.minutes * 60:.0f}")
    if a.picture:
        cmd.remove("--headless")
        cmd[1:1] = ["--resolution", "320x180"]
        cmd.append(f"--draw={a.draw}")
        if not os.environ.get("DISPLAY") and shutil.which("xvfb-run"):
            cmd = ["xvfb-run", "-a", "-s", "-screen 0 640x480x24"] + cmd
    with open(out / "soak.log", "w") as log:
        code = subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, env=env).returncode
    bad = [f"ended with code {code}, see {out / 'soak.log'}"] if code != 0 else []
    bad += judge(out) if (out / "soak.csv").exists() else ["nothing was written"]
    if (out / "soak.json").exists():
        j = json.loads((out / "soak.json").read_text())
        print("rounds:", ", ".join(f"{k} {v}" for k, v in sorted(j["counts"].items())))
        print("jobs:", ", ".join(f"{k} {v:.0f} s" for k, v in sorted(j["jobs"].items())))
        print("difficulty:", ", ".join(f"{['gentle', 'standard', 'sharp'][int(k)]} {v:.0f} s" for k, v in sorted(j["grades"].items())))
        print("left and taken up again:", ", ".join(f"{k} {v}" for k, v in sorted(j["left"].items())) or "never")
        bad += j["problems"] + [f"{n} x {e}" for e, n in j["errors"].items() if not e.startswith("warning: ")]
    elif code == 0:
        bad.append("it did not get to the end")
    for b in bad:
        print("BAD", b)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
