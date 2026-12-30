#!/usr/bin/env python3
"""Sums up runs of game/tests/grey/clumsy_run.gd --first=bold,careful,climber.

    python3 tools/feel/first_time.py runs*.jsonl > report.md

Per job: how long, how much of it lost, which way in was found, and by stage.
Then where newcomers get lost, worst first (places within 8 m are one).
"""
import json
import math
import sys
from statistics import median


def main(files):
    runs = [json.loads(l) for f in files for l in open(f) if l.strip()]
    jobs = list(dict.fromkeys(r["job"] for r in runs))
    print(f"{len(runs)} runs. Times in seconds; lost means over 20 s without getting nearer to the marker.\n")
    print("| Job | Day | Finished | Time, median | Shortest to longest | On the move | Lost | Caught a run | Told off a run | Ways in found |")
    print("|---|---|---|---|---|---|---|---|---|---|")
    for j in jobs:
        for d in sorted({r["day"] for r in runs if r["job"] == j}):
            v = [r for r in runs if (r["job"], r["day"]) == (j, d)]
            t = [r["time"] for r in v]
            ways = {}
            for r in v:
                if r.get("way"):
                    ways[r["way"]] = ways.get(r["way"], 0) + 1
            print(f"| {j} | {d + 1} | {sum(r['done'] for r in v)}/{len(v)} | {median(t):.0f} | {min(t):.0f} to {max(t):.0f} | {median(r['moving'] for r in v):.0f} | "
                  f"{median(sum(s['lost'] for s in r['stages'].values()) for r in v):.0f} | {sum(len(r['catches']) for r in v) / len(v):.1f} | {sum(len(r['told']) for r in v) / len(v):.1f} | "
                  f"{', '.join(f'{k} {n}' for k, n in sorted(ways.items(), key=lambda x: -x[1])) or 'none'} |")
    print("\n## By stage\n\n| Job | Day | Stage | Reached | Passed | Time, median | Longest | Lost, median |\n|---|---|---|---|---|---|---|---|")
    for j in jobs:
        for d in sorted({r["day"] for r in runs if r["job"] == j}):
            v = [r for r in runs if (r["job"], r["day"]) == (j, d)]
            ids = list(dict.fromkeys(s for r in sorted(v, key=lambda r: -len(r["stages"])) for s in r["stages"]))
            for s in ids:
                got = [r for r in v if s in r["stages"]]
                if s == "end" or not got:
                    continue
                print(f"| {j} | {d + 1} | {s} | {len(got)} | {sum(r['done'] or r['stage'] != s for r in got)} | {median(r['stages'][s]['seconds'] for r in got):.0f} | "
                      f"{max(r['stages'][s]['seconds'] for r in got):.0f} | {median(r['stages'][s]['lost'] for r in got):.0f} |")
    places = []
    for r in runs:
        for e in r["lost"]:
            if e["seconds"] < 4:
                continue
            for p in places:
                if (p["job"], p["stage"]) == (r["job"], e["stage"]) and math.dist(p["at"], e["at"]) < 8:
                    break
            else:
                p = {"job": r["job"], "stage": e["stage"], "at": e["at"], "sec": 0.0, "who": set()}
                places.append(p)
            p["sec"] += e["seconds"]
            p["who"].add((r["day"], r["skill"], r["seed"]))
    print("\n## Where they get lost\n\n| Job | Stage | Around | Runs | Seconds, all runs |\n|---|---|---|---|---|")
    for p in sorted(places, key=lambda p: (-len(p["who"]), -p["sec"]))[:40]:
        print(f"| {p['job']} | {p['stage']} | {p['at']} | {len(p['who'])} | {p['sec']:.0f} |")


if __name__ == "__main__":
    main(sys.argv[1:])
