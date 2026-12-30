#!/usr/bin/env python3
"""Rough handling from outside: leaving the game at any moment, killing it while
it saves, two copies at once, a window pulled about, and a busy sound mixer.

    python3 tools/soak/edges.py <godot> [quit|kill|two|window|mixer|mixer-unfixed|close]...

Takes about four minutes. Each game has an empty home of its own. `window` needs
a display; with xvfb-run installed it brings its own. `mixer-unfixed` leaves the
fix for the mixer crash out: about 1 run in 16 should then crash (on 4 cores).
`close` opens and closes the game in a window 50 times, each from an empty shader
cache and half of them while something loads; about 9 minutes without a graphics card.
"""
import os
import random
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parents[2] / "game"
GODOT = str(Path(sys.argv[1]).expanduser()) if len(sys.argv) > 1 else sys.exit(__doc__)
TMP = Path(tempfile.mkdtemp(prefix="turncoat_edges_"))
## where, up to which frame, how many tries
QUITS = [("title", 90, 14), ("hub", 25, 6), ("play", 40, 14), ("yard", 30, 5), ("results", 30, 5), ("pause", 5, 3), ("busy", 3, 4)]
bad = []


def game(script, *args, home):
    home.mkdir(parents=True, exist_ok=True)
    return ([GODOT, "--headless", "--path", str(GAME), "-s", f"res://tests/soak/{script}.gd", "--", *map(str, args)],
            dict(os.environ, XDG_DATA_HOME=str(home), HOME=str(home), APPDATA=str(home)))


def leave(case):
    cmd, env = game("quitter", *case, home=TMP / f"{case[0]}{case[1]}")
    try:
        r = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=90)
    except subprocess.TimeoutExpired:
        return case, "hung"
    errors = re.findall(r"^(?:SCRIPT )?ERROR: .*", r.stdout + r.stderr, re.M)
    return case, "" if r.returncode == 0 and "LEAVING" in r.stdout and not errors else f"code {r.returncode} {errors[:2]}"


def quits():
    cases = [(w, n) for w, top, k in QUITS for n in sorted({round(top * i / (k - 1)) for i in range(k)})]
    with ThreadPoolExecutor(max(1, (os.cpu_count() or 2) - 1)) as ex:
        for case, why in ex.map(leave, cases):
            if why:
                bad.append(f"leaving {case[0]} at frame {case[1]}: {why}")
    print(f"left at {len(cases)} moments")


def kept(folder):
    cmd, env = game("save_writer", str(folder) + "/", "--check", home=TMP / "check")
    m = re.search(r"HAS (\d+) (\w+)", subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=60).stdout)
    return int(m[1]), m[2]


def kills(seconds=45):
    folder = TMP / "kill"
    folder.mkdir()
    cmd, env = game("save_writer", str(folder) + "/", home=TMP / "kill_home")
    end, n = time.time() + seconds, 0
    while time.time() < end:
        log = TMP / "kill.log"
        with open(log, "w") as f:
            p = subprocess.Popen(cmd, env=env, stdout=f, stderr=subprocess.STDOUT)
        t0 = time.time()
        while "SAVED" not in log.read_text() and p.poll() is None and time.time() - t0 < 30:
            time.sleep(0.005)
        time.sleep(random.random() * 0.4)
        p.kill()
        p.wait()
        said = [int(x) for x in re.findall(r"SAVED (\d+)\n", log.read_text())]
        if not said:
            bad.append("the game never saved: " + log.read_text()[-300:])
            return
        has, how = kept(folder)
        n += 1
        if has < said[-1] or how == "lost":
            bad.append(f"killed after save {said[-1]}, found {has} ({how})")
    print(f"killed {n} times while saving")


def two():
    """Whoever is behind must hold back, and the file must stay whole."""
    folder = TMP / "two"
    folder.mkdir()
    logs = [open(TMP / f"two{i}.log", "w+") for i in range(2)]
    ps = []
    for i, f in enumerate(logs):
        cmd, env = game("save_writer", str(folder) + "/", home=TMP / f"two_home{i}")
        ps.append(subprocess.Popen(cmd, env=env, stdout=f, stderr=subprocess.STDOUT))
    for _ in range(4):
        time.sleep(2)
        if kept(folder)[1] != "whole":
            bad.append("two copies left a damaged save")
    for p in ps:
        p.kill()
        p.wait()
    texts = [Path(f.name).read_text() for f in logs]
    if not any("REFUSED" in t for t in texts):
        bad.append("two copies saved over each other")
    print("two copies: saves", [t.count("SAVED") for t in texts], "held back", [t.count("REFUSED") for t in texts])


def shown(cmd):
    """The same with a window, on a display of its own if there is none."""
    cmd = [c for c in cmd if c != "--headless"]
    if not os.environ.get("DISPLAY") and shutil.which("xvfb-run"):
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24"] + cmd
    return cmd


def close_once(case):
    i, where, frame = case
    home = TMP / f"close{i}"
    cmd, env = game("quitter", where, frame, home=home)
    env["MESA_SHADER_CACHE_DISABLE"] = "true"
    cmd[2:2] = ["--resolution", "320x180"]
    t0 = time.time()
    p = subprocess.Popen(shown(cmd), env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, start_new_session=True)
    try:
        out = p.communicate(timeout=240)[0]
        why = "" if p.returncode == 0 and "LEAVING" in out else f"code {p.returncode}: {out[-200:]}"
    except subprocess.TimeoutExpired:
        os.killpg(p.pid, signal.SIGKILL)
        out = p.communicate()[0]
        why = "froze while closing" if "LEAVING" in out else "too slow to get there"
    shutil.rmtree(home, ignore_errors=True)
    return case, why, time.time() - t0, re.findall(r"^Vulkan .*|^OpenGL .*", out, re.M)


def close(times=50):
    """Odd ones leave while the laundry or a job is loading, even ones once a screen is up."""
    cases = [(i, *(random.choice([("hub", random.randint(0, 4)), ("play", random.randint(0, 6))]) if i % 2 else
                   random.choice([("title", random.randint(1, 60)), ("hub", random.randint(15, 60))]))) for i in range(times)]
    with ThreadPoolExecutor(max(1, (os.cpu_count() or 2) // 2)) as ex:
        done = list(ex.map(close_once, cases))
    for (_, where, frame), why, _, _ in done:
        if why:
            bad.append(f"closing {where} at frame {frame}: {why}")
    took = sorted(d[2] for d in done)
    print(f"closed cleanly {sum(not d[1] for d in done)} of {times} times, half while loading, {took[len(took) // 2]:.0f} s each; {done[0][3][:1]}")


def window():
    cmd, env = game("soak", "--node=window_probe", home=TMP / "window")
    cmd = shown(cmd)
    r = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=300)
    lines = re.findall(r"^(?:ok|FAIL)  .*", r.stdout, re.M)
    bad.extend(x for x in lines if x.startswith("FAIL"))
    if r.returncode != 0 or len(lines) < 7:
        bad.append(f"window: code {r.returncode} after {len(lines)} checks: {r.stderr[-300:]}")
    print(f"window: {len(lines)} checks")


def mixer(fixed=True, runs=48):
    n = 3 * (os.cpu_count() or 4)

    def one(i):
        cmd, env = game("soak", "--node=mixer", *([] if fixed else ["--fix=off"]), home=TMP / f"mixer{i % n}")
        cmd[1:1] = ["--fixed-fps", "60"]
        return subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=180).returncode
    with ThreadPoolExecutor(n) as ex:
        codes = list(ex.map(one, range(runs)))
    crashed = sum(c != 0 for c in codes)
    print(f"mixer{'' if fixed else ' without the fix'}: {crashed} of {runs} crashed")
    if crashed and fixed:
        bad.append(f"mixer: codes {sorted(set(codes))}")


if __name__ == "__main__":
    random.seed(7) # the same moments every time
    for what in sys.argv[2:] or ["quit", "kill", "two", "window", "mixer"]:
        {"quit": quits, "kill": kills, "two": two, "window": window, "mixer": mixer, "mixer-unfixed": lambda: mixer(False), "close": close}[what]()
    for b in bad:
        print("BAD", b)
    sys.exit(1 if bad else 0)
