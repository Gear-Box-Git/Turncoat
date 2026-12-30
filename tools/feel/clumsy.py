#!/usr/bin/env python3
"""Sums up runs of game/tests/grey/clumsy_run.gd.

    python3 tools/feel/clumsy.py runs*.jsonl > report.md

Per job: time, falls, catches, stalls. Then the places that gave trouble, worst
first: spots are merged when within 3 m of each other.
"""
import json
import math
import sys
from collections import defaultdict
from statistics import median

WANT = (600, 900)  # a first run, looking around included


def near(a, b):
    return math.dist(a, b) < 3.0


def main(files):
    runs = [json.loads(l) for f in files for l in open(f) if l.strip()]
    jobs = list(dict.fromkeys(r["job"] for r in runs))
    print("# Clumsy player\n")
    print(f"{len(runs)} runs. Times are medians in seconds. A first run should take {WANT[0]} to {WANT[1]} s.\n")
    print("| Job | Day | Skill | Finished | Time | Moving | Moving, of 600 s | Falls a run | Catches a run | Stalls over 5 s a run |")
    print("|---|---|---|---|---|---|---|---|---|---|")
    for j in jobs:
        for d in sorted({r["day"] for r in runs if r["job"] == j}):
            for s in ("new", "used"):
                v = [r for r in runs if (r["job"], r["day"], r["skill"]) == (j, d, s)]
                if not v:
                    continue
                n = len(v)
                m = median(r["moving"] for r in v)
                print(f"| {j} | {d + 1} | {s} | {sum(r['done'] for r in v)}/{n} | {median(r['time'] for r in v):.0f} | {m:.0f} | {100 * m / WANT[0]:.0f}% | "
                      f"{sum(len(r['falls']) for r in v) / n:.2f} | {sum(len(r['catches']) for r in v) / n:.2f} | {sum(len(r['stuck']) for r in v) / n:.2f} |")
    places = []
    for r in runs:
        who = f"{r['route']}/{r['skill']}{r['seed']}"
        for kind in ("falls", "catches", "stuck"):
            for e in r[kind]:
                at = e.get("from", e["at"])
                for p in places:
                    if (p["job"], p["day"], p["kind"]) == (r["job"], r["day"], kind) and near(p["at"], at):
                        break
                else:
                    p = {"job": r["job"], "day": r["day"], "kind": kind, "at": at, "n": 0, "who": set(), "more": set(), "sec": 0.0}
                    places.append(p)
                p["n"] += 1
                p["who"].add(who)
                p["sec"] += e.get("seconds", 0)
                p["more"].add(e.get("doing", "stage " + str(e["stage"])))
    print("\n## Places, worst first\n")
    print("Falls count from the last floor stood on. *Runs* is how many different runs met trouble there.\n")
    print("| Job | Day | Trouble | Position | Times | Runs | Seconds lost | Doing |")
    print("|---|---|---|---|---|---|---|---|")
    for p in sorted(places, key=lambda p: (-len(p["who"]), -p["n"])):
        print(f"| {p['job']} | {p['day'] + 1} | {p['kind']} | {p['at']} | {p['n']} | {len(p['who'])} | {p['sec']:.0f} | {'; '.join(sorted(p['more'])[:2])} |")
    leaps = defaultdict(lambda: {"tries": 0, "missed": 0, "how": defaultdict(int), "from": None})
    for r in runs:
        for l in r["leaps"]:
            k = (l["via"], tuple(round(x) for x in l["to"]), r["job"], r["day"])
            e = leaps[k]
            e["tries"] += l["tries"]
            e["missed"] += l["missed"]
            e["from"] = e["from"] or l["from"]
            for h in l["how"]:
                e["how"][h] += 1
    bad = [(k, e) for k, e in leaps.items() if e["missed"] * 3 > e["tries"] and e["tries"] >= 3]
    print(f"\n## Leaps missed in over a third of tries\n\nOf {len(leaps)} different leaps, those tried at least three times.\n")
    print("| Job | Day | Leap | From | To | Missed | How |\n|---|---|---|---|---|---|---|")
    for k, e in sorted(bad, key=lambda x: (-x[1]["missed"], x[0])):
        print(f"| {k[2]} | {k[3] + 1} | {k[0]} | {e['from']} | {list(k[1])} | {e['missed']}/{e['tries']} | {', '.join(f'{h} {n}' for h, n in e['how'].items())} |")


if __name__ == "__main__":
    main(sys.argv[1:])
