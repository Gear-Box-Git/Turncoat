#!/usr/bin/env python3
"""Sums up traces written by game/tests/grey/feel_trace.gd.

    python3 tools/feel/report.py a.csv [b.csv ...] [--moments]

Camera: how fast it turns and moves, how often something stands before the
runner, and whether the place a jump lands is in the picture at take-off.
Runner: the speed kept through each kind of move, and time spent stuck.
--moments lists the worst of each with times, to photograph them.
"""
import csv
import math
import sys
from collections import defaultdict


def load(path):
    rows = []
    for r in csv.DictReader(open(path)):
        rows.append({k: (v if k == "state" else float(v)) for k, v in r.items()})
    return rows[60:]  # the first second is the view settling


def project(r, p):
    """Where p is in the picture: -1..1 each way, or None when behind."""
    f = (r["fx"], r["fy"], r["fz"])
    n = math.hypot(f[0], f[2]) or 1e-6
    right = (-f[2] / n, 0.0, f[0] / n)
    up = (right[1] * f[2] - right[2] * f[1], right[2] * f[0] - right[0] * f[2], right[0] * f[1] - right[1] * f[0])
    d = [p[i] - r[k] for i, k in enumerate(("cx", "cy", "cz"))]
    z = sum(a * b for a, b in zip(d, f))
    if z < 0.1:
        return None
    half = math.tan(math.radians(r["fov"]) / 2)
    return (sum(a * b for a, b in zip(d, right)) / z / half / (16 / 9), sum(a * b for a, b in zip(d, up)) / z / half)


def inside(q, x=0.9, y=0.9):
    return q is not None and abs(q[0]) < x and abs(q[1]) < y


def pos(r):
    return (r["x"], r["y"], r["z"])


def pct(v, q):
    v = sorted(v)
    return v[min(len(v) - 1, int(q * len(v)))] if v else 0.0


def report(path, moments):
    rows = load(path)
    n = len(rows)
    turn, accel, last = [], [], None
    for a, b in zip(rows, rows[1:]):
        dot = max(-1, min(1, a["fx"] * b["fx"] + a["fy"] * b["fy"] + a["fz"] * b["fz"]))
        dt = b["t"] - a["t"]
        w = math.degrees(math.acos(dot)) / dt
        turn.append((w, b["t"], b["state"]))
        if last is not None:
            accel.append((abs(w - last), b["t"], b["state"]))
        last = w
    moving = [i for i, r in enumerate(rows) if math.hypot(r["vx"], r["vz"]) > 2.0 and i + 60 < n]
    ahead = [i for i in moving if inside(project(rows[i], pos(rows[i + 60])))]
    hid = defaultdict(lambda: [0, 0])
    for r in rows:
        hid[r["state"]][0] += r["hid"] >= 2
        hid[r["state"]][1] += 1
    off = [r for r in rows if abs(r["bx"]) > 0.75 or abs(r["by"]) > 0.8]
    jumps = []
    i = 1
    while i < n:
        if rows[i]["state"] == "air" and rows[i - 1]["state"] != "air":
            j = i
            while j < n and rows[j]["state"] == "air":
                j += 1
            if j < n and rows[j]["t"] - rows[i]["t"] > 0.35:
                before = rows[max(0, i - 12)]
                jumps.append((rows[i]["t"], rows[i - 1]["state"], rows[j]["state"], inside(project(before, pos(rows[j]))),
                              inside(project(rows[(i + j) // 2], pos(rows[j])))))
            i = j
        i += 1
    speeds = defaultdict(list)
    i = 1
    while i < n:
        s = rows[i]["state"]
        if s != rows[i - 1]["state"]:
            j = i
            while j < n and rows[j]["state"] == s:
                j += 1
            if j + 6 < n:
                v = [math.hypot(rows[k]["vx"], rows[k]["vz"]) for k in (i - 1, j + 5)]
                speeds[s].append((rows[j]["t"] - rows[i]["t"], v[0], v[1]))
            i = j
        else:
            i += 1
    stuck = sum(1 for r in rows if r["state"] == "ground" and math.hypot(r["dx"], r["dz"]) > 0.5 and math.hypot(r["vx"], r["vz"]) < 0.5)
    print(f"\n{path}: {rows[-1]['t']:.0f} s")
    print(f"  view turns     median {pct([w[0] for w in turn], .5):.0f}, 95% {pct([w[0] for w in turn], .95):.0f}, most {max(turn)[0]:.0f} deg/s;"
          f" change per frame 99% {pct([w[0] for w in accel], .99):.0f}, most {max(accel)[0]:.0f}")
    print(f"  way ahead      in the picture a second early {100 * len(ahead) / max(1, len(moving)):.0f}% of {len(moving)} moving frames")
    if jumps:
        print(f"  landings       in the picture before take-off {sum(j[3] for j in jumps)}/{len(jumps)}, half way {sum(j[4] for j in jumps)}/{len(jumps)}")
    print(f"  runner hidden  {100 * sum(h[0] for h in hid.values()) / n:.1f}%  "
          + ", ".join(f"{k} {100 * h[0] / h[1]:.0f}%" for k, h in sorted(hid.items(), key=lambda x: -x[1][0]) if h[0]))
    dist = [math.dist((r["x"], r["y"] + 1.5, r["z"]), (r["cx"], r["cy"], r["cz"])) for r in rows]
    print(f"  view crowded   nearer than 1 m {100 * sum(d < 1 for d in dist) / n:.1f}%, than 1.6 m {100 * sum(d < 1.6 for d in dist) / n:.1f}%")
    print(f"  runner off to the edge of the picture {100 * len(off) / n:.1f}%")
    print(f"  pushing but not moving {stuck / 60:.1f} s")
    for s, v in sorted(speeds.items(), key=lambda x: -len(x[1])):
        print(f"    {s:9} x{len(v):<3} {sum(x[0] for x in v) / len(v):.2f} s, speed {sum(x[1] for x in v) / len(v):.1f} -> {sum(x[2] for x in v) / len(v):.1f}")
    if moments:
        for name, v in (("fastest turns", turn), ("jolts", accel)):
            out = []
            for w, t, s in sorted(v, reverse=True):
                if all(abs(t - o[1]) > 1 for o in out):
                    out.append((w, t, s))
                if len(out) == 6:
                    break
            print(f"  {name}: " + ", ".join(f"{t:.1f}s {s} {w:.0f}" for w, t, s in out))
        print("  landings out of the picture: " + ", ".join(f"{j[0]:.1f}s {j[1]}>{j[2]}" for j in jumps if not j[3]))
        gone, out = -9, []
        for r in rows:
            if r["hid"] >= 2:
                if r["t"] - gone > 0.5:
                    out.append([r["t"], r["state"], 0])
                gone = r["t"]
                out[-1][2] += 1
        print("  hidden: " + ", ".join(f"{t:.1f}s {s} {c}f" for t, s, c in sorted(out, key=lambda x: -x[2])[:12]))


if __name__ == "__main__":
    files = [a for a in sys.argv[1:] if not a.startswith("--")]
    for f in files:
        report(f, "--moments" in sys.argv)
