#!/usr/bin/env python3
"""How long a run flows, from traces of game/tests/grey/feel_trace.gd.

    python3 tools/feel/flow.py tour.csv [...]

A run breaks when the runner is slower than 2 m/s for a quarter of a second.
Lists how long runs last, what stopped them, the beat of the jumps and what a
landing costs.
"""
import math
import sys
from collections import defaultdict
from statistics import median

from report import load

SLOW, LONG = 2.0, 0.25


def v3(r):
    return math.sqrt(r["vx"] ** 2 + r["vz"] ** 2 + (r["vy"] ** 2 if r["state"] in ("climb", "banner", "wallrun") else 0))


def flow(path):
    rows = load(path)
    slow, start, breaks = None, rows[0]["t"], []
    runs = []
    for i, r in enumerate(rows):
        if v3(r) < SLOW and i < len(rows) - 1:
            if slow is None:
                slow = i
        elif slow is not None:
            a, b = rows[slow], rows[i - 1]
            if b["t"] - a["t"] >= LONG:
                states = list(dict.fromkeys(x["state"] for x in rows[slow:i]))
                breaks.append((b["t"] - a["t"], "+".join(states), a["t"], (round(a["x"]), round(a["y"], 1), round(a["z"])), rows[max(0, slow - 6)]["state"]))
                runs.append(a["t"] - start)
                start = b["t"]
            slow = None
    total = rows[-1]["t"] - rows[0]["t"]
    lost = sum(b[0] for b in breaks)
    print(f"\n{path}: {total:.0f} s, {len(breaks)} breaks, {100 * lost / total:.0f}% of the time stopped; a run lasts {median(runs) if runs else total:.1f} s (longest {max(runs) if runs else total:.0f})")
    by = defaultdict(list)
    for b in breaks:
        by[b[1]].append(b)
    for k, v in sorted(by.items(), key=lambda x: -sum(b[0] for b in x[1])):
        print(f"  {k:28} x{len(v):<3} {sum(b[0] for b in v):6.1f} s, usually {median(b[0] for b in v):.2f}   e.g. {v[0][3]} at {v[0][2]:.0f} s")
    off, land = [], defaultdict(list)
    for i in range(1, len(rows) - 24):
        a, b = rows[i - 1]["state"], rows[i]["state"]
        if b == "air" and a != "air" and rows[i]["vy"] > 3:
            off.append(rows[i]["t"])
        if a == "air" and b in ("ground", "roll", "stumble", "slide", "hang", "mantle", "vault"):
            before = math.hypot(rows[i - 1]["vx"], rows[i - 1]["vz"])
            low = min(math.hypot(r["vx"], r["vz"]) for r in rows[i:i + 24])
            land[b].append((before, low, math.hypot(rows[i + 23]["vx"], rows[i + 23]["vz"])))
    gaps = [b - a for a, b in zip(off, off[1:])]
    if gaps:
        g = sorted(gaps)
        print(f"  jumps: {len(off)}, one every {median(gaps):.1f} s (middle half {g[len(g) // 4]:.1f} to {g[3 * len(g) // 4]:.1f}); {sum(x < 2 for x in gaps)} within 2 s of the last")
    for k, v in sorted(land.items(), key=lambda x: -len(x[1])):
        print(f"  landing in {k:8} x{len(v):<3} speed {sum(x[0] for x in v) / len(v):.1f}, slowest {sum(x[1] for x in v) / len(v):.1f}, after 0.4 s {sum(x[2] for x in v) / len(v):.1f}")
    speed = [v3(r) for r in rows]
    print(f"  speed: {sum(speed) / len(speed):.1f} m/s on average, above 6.5 for {100 * sum(s > 6.5 for s in speed) / len(speed):.0f}% of the time")


if __name__ == "__main__":
    for f in sys.argv[1:]:
        flow(f)
