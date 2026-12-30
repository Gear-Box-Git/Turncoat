#!/usr/bin/env python3
"""What the processor has to do per frame: the bot plays whole jobs in an
exported game while jobs.gd times every frame. Nothing is drawn.

    python3 tools/perf/jobs.py [--godot godot] [--jobs a,b] [--day 0] [--passes 3] [--build folder] [--out folder] [--top 5]
    python3 tools/perf/jobs.py --out folder --read     only the table, from files made before

A job runs the same way frame by frame every time. So of several passes each part of
a frame counts with its fastest time: what remains is the game, and what differs is
whatever else this computer was doing. Needs Godot with its export templates.
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
JOBS = ("first_wash before_noon swinging_crane letter_writer hidden_book purple_room "
        "under_glass high_wind running_orange everyones_colours").split()
PRESET = {"linux": ("Linux", "Turncoat.x86_64"), "win32": ("Windows", "Turncoat.exe")}
GOAL, HITCH = 6.0, 25.0  # ms: 99th percentile, worst


def export(godot, folder):
    name, file = PRESET[sys.platform]
    folder.mkdir(parents=True, exist_ok=True)
    for args in (["--import"], ["--export-release", name, str(folder / file)]):
        subprocess.run([godot, "--headless", "--path", ROOT / "game", *args], check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=1200)
    script = (ROOT / "tools/perf/jobs.gd").as_posix()
    (folder / "override.cfg").write_text(
        '[application]\nrun/main_scene="res://missions/play.tscn"\n[autoload]\nPerf="*%s"\n' % script)
    return folder / file


def play(app, job, day, to):
    with tempfile.TemporaryDirectory() as home:  # its saves are not the player's
        env = {k: v for k, v in os.environ.items() if not k.startswith("XDG_DATA")}
        env.update(HOME=home, APPDATA=home)
        r = subprocess.run([app, "--headless", "--fixed-fps", "60", "--", f"--job={job}", f"--day={day}",
                            "--bot", "--quiet", f"--out={to}"], env=env, capture_output=True, text=True, timeout=1800)
    done = [x for x in r.stdout.splitlines() if x.startswith("DONE")]
    print(done[0] if done else f"{job}: did not finish\n{r.stdout[-2000:]}{r.stderr[-2000:]}", file=sys.stderr, flush=True)


def at(values, part):
    v = sorted(values)
    return v[min(len(v) - 1, int(len(v) * part))]


def together(passes):
    """One list of frames from several passes: [ms, four parts, crowd, ...]"""
    if len({len(p) for p in passes}) > 1:
        sys.exit("the passes differ in length, so they were not the same game")
    out = []
    for same in zip(*passes):
        parts = [min(f[k] for f in same) for k in range(1, 5)]
        out.append([sum(parts), *parts, min(f[5] for f in same), *same[0][6:]])
    return out


def table(folder, jobs, top):
    every, worst, pace = [], [], []
    print("| Job | Frames | Median | 99th | Worst | Physics step 99th | Frame scripts 99th | Crowd 99th |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|")
    for job in jobs:
        files = sorted(folder.glob(f"{job}.*.jsonl"))
        if not files:
            continue
        passes = [[json.loads(x) for x in f.read_text().splitlines()] for f in files]
        pace += [f[13] for p in passes for f in p if f[13] > 0]
        m = together(passes)
        every += m
        worst += [(f[0], job, f) for f in m]
        line(job, m)
    line("**All**", every)
    over = sum(f[0] > HITCH for f in every)
    print(f"\n99th percentile {at([f[0] for f in every], .99):.2f} ms (aim {GOAL:g}), {over} frames over {HITCH:g} ms, "
          f"{100 * sum(f[0] > 1000 / 60 for f in every) / len(every):.3f} % over 16.7 ms. "
          f"Pace: {at(pace, 0):.3f} ms at best, {at(pace, .5):.3f} ms usually.\n")
    print("| ms | Job | Second | Place | Stage | In that frame |\n|---:|---|---:|---|---|---|")
    for ms, job, f in sorted(worst, key=lambda w: -w[0])[:top]:
        what = ", ".join(k if n == 1 else f"{k} x{n}" for k, n in f[12].items())
        print(f"| {ms:.1f} | {job} | {f[10]:.1f} | {f[7]:g}, {f[8]:g}, {f[9]:g} | {f[11]} | {what} |")


def line(name, m):
    p = lambda k, part: f"{at([f[k] for f in m], part):.2f}"
    print(f"| {name} | {len(m)} | {p(0, .5)} | {p(0, .99)} | {p(0, 1):s} | {p(1, .99)} | {p(3, .99)} | {p(5, .99)} |")


def main():
    a = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    a.add_argument("--godot", default="godot")
    a.add_argument("--jobs", default=",".join(JOBS))
    a.add_argument("--day", type=int, default=0)
    a.add_argument("--passes", type=int, default=3)
    a.add_argument("--at-once", type=int, default=1, help="games side by side; more is quicker and noisier")
    a.add_argument("--build", type=Path, help="a folder with an export made here before; made anew without")
    a.add_argument("--out", type=Path, default=Path(tempfile.gettempdir()) / "turncoat-perf")
    a.add_argument("--read", action="store_true")
    a.add_argument("--top", type=int, default=10)
    o = a.parse_args()
    jobs = o.jobs.split(",")
    out = o.out.resolve()
    if not o.read:
        out.mkdir(parents=True, exist_ok=True)
        app = o.build.resolve() / PRESET[sys.platform][1] if o.build else export(o.godot, out / "build")
        for n in range(o.passes):
            with ThreadPoolExecutor(o.at_once) as pool:
                list(pool.map(lambda j: play(app, j, o.day, out / f"{j}.{n}.jsonl"), jobs))
    table(out, jobs, o.top)


if __name__ == "__main__":
    main()
