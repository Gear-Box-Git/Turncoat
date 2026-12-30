"""Reader for the CC0 MakeHuman/MPFB data files (base.obj, .target.gz, rig and
weight JSON). Written from the file formats; contains no MPFB code.

Everything is returned in game space: metres, Y up, the figure faces -Z, so the
figure's left hand is at -X."""
import gzip
import json
import os
from functools import lru_cache

import numpy as np

DATA = os.environ.get("MPFB_DATA", "/home/user/makehumancommunity/mpfb2/src/mpfb/data")
FLIP = np.array([-0.1, 0.1, -0.1])  # decimetres facing +Z -> metres facing -Z


class Base:
    """The base mesh: vertices, uv, quads and the named face groups."""

    def __init__(self):
        v, vt, faces, fuv, group = [], [], [], [], []
        g = ""
        with open(f"{DATA}/3dobjs/base.obj") as f:
            for line in f:
                p = line.split()
                if not p:
                    continue
                if p[0] == "v":
                    v.append([float(x) for x in p[1:4]])
                elif p[0] == "vt":
                    vt.append([float(x) for x in p[1:3]])
                elif p[0] == "g":
                    g = p[1]
                elif p[0] == "f":
                    a = [x.split("/") for x in p[1:]]
                    while len(a) < 4:
                        a.append(a[-1])
                    faces.append([int(x[0]) - 1 for x in a])
                    fuv.append([int(x[1]) - 1 for x in a])
                    group.append(g)
        self.v = np.array(v) * FLIP
        self.vt = np.array(vt)
        self.faces = np.array(faces)  # quads (a triangle repeats its last index)
        self.fuv = np.array(fuv)
        self.group = np.array(group)
        with open(f"{DATA}/mesh_metadata/basemesh_vertex_groups.json") as f:
            self.vgroups = {k: np.concatenate([np.arange(a, b + 1) for a, b in r])
                            for k, r in json.load(f).items()}
        self.island = self.islands()

    def islands(self):
        """uv island of every body face: head, mouth, body, handR, handL ..."""
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components
        q = self.fuv
        e = np.vstack([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]]])
        lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (len(self.vt),) * 2))[1][q[:, 0]]
        seeds = {"head": (0.8, 0.5), "mouth": (0.84, 0.07), "body": (0.4, 0.6), "handR": (0.45, 0.1), "handL": (0.67, 0.1)}
        c = self.vt[q].mean(1)
        out = np.full(len(q), "other", object)
        body = self.group == "body"
        for k, s in seeds.items():
            i = np.argmin(np.where(body, np.hypot(*(c - s).T), 9))
            out[lab == lab[i]] = k
        return out

    def group_faces(self, *names):
        m = np.zeros(len(self.faces), bool)
        for n in names:
            m |= self.group == n
        return np.nonzero(m)[0]


@lru_cache(maxsize=None)
def base():
    return Base()


@lru_cache(maxsize=None)
def target(path):
    """(indices, offsets) of one morph target, path without extension."""
    idx, off = [], []
    with gzip.open(f"{DATA}/targets/{path}.target.gz", "rt") as f:
        for line in f:
            p = line.split()
            if len(p) == 4 and p[0][0] != "#":
                idx.append(int(p[0]))
                off.append([float(x) for x in p[1:]])
    return np.array(idx, int), np.array(off).reshape(-1, 3) * FLIP


def _split(value, names):
    """Spread 0..1 over evenly spaced named steps: {name: weight}."""
    x = min(max(value, 0.0), 1.0) * (len(names) - 1)
    i = min(int(x), len(names) - 2)
    t = x - i
    return {k: w for k, w in ((names[i], 1 - t), (names[i + 1], t)) if w > 1e-4}


def macro(gender=0.5, age=0.5, muscle=0.5, weight=0.5, height=0.5, proportions=0.5, race=None):
    """Weights for the macro targets. gender 0 female 1 male; age 0.5 is 25
    years, 1 is 90."""
    race = race or {"caucasian": 1.0}
    out = {}
    gs = _split(gender, ["female", "male"])
    ages = _split((age - 0.5) * 2, ["young", "old"]) if age >= 0.5 else _split((age - 0.1875) / 0.3125, ["child", "young"])
    ms = _split(muscle, ["minmuscle", "averagemuscle", "maxmuscle"])
    ws = _split(weight, ["minweight", "averageweight", "maxweight"])
    for g, wg in gs.items():
        for a, wa in ages.items():
            for r, wr in race.items():
                out[f"macrodetails/{r}-{g}-{a}"] = wr * wg * wa
            for m, wm in ms.items():
                for w, ww in ws.items():
                    k = f"{g}-{a}-{m}-{w}"
                    c = wg * wa * wm * ww
                    out[f"macrodetails/universal-{k}"] = c
                    if height != 0.5:
                        n = "maxheight" if height > 0.5 else "minheight"
                        out[f"macrodetails/height/{k}-{n}"] = c * abs(height - 0.5) * 2
                    if proportions != 0.5:
                        n = "idealproportions" if proportions > 0.5 else "uncommonproportions"
                        out[f"macrodetails/proportions/{k}-{n}"] = c * abs(proportions - 0.5) * 2
    return {k: v for k, v in out.items() if os.path.exists(f"{DATA}/targets/{k}.target.gz")}


def shape(macros, details=None):
    """Vertices of a figure. Detail names may start with 'lr:' to drive both
    sides at once, e.g. 'lr:eyes/eye-scale-incr'."""
    v = base().v.copy()
    todo = dict(macro(**macros))
    for k, w in (details or {}).items():
        if k.startswith("lr:"):
            d, n = k[3:].split("/")
            todo[f"{d}/l-{n}"] = w
            todo[f"{d}/r-{n}"] = w
        else:
            todo[k] = w
    for k, w in todo.items():
        i, o = target(k)
        v[i] += o * w
    return v


@lru_cache(maxsize=None)
def rig(name):
    with open(f"{DATA}/rigs/standard/rig.{name}.json") as f:
        d = json.load(f)
    return d.get("bones", d)


@lru_cache(maxsize=None)
def weights(name):
    with open(f"{DATA}/rigs/standard/weights.{name}.json") as f:
        d = json.load(f)["weights"]
    return {k: (np.array([x[0] for x in w], int), np.array([x[1] for x in w])) for k, w in d.items() if w}


def joint(v, name):
    """Centre of a joint cube on a shaped figure."""
    n = name if name.startswith("joint") else "joint-" + name
    return v[base().vgroups[n]].mean(0)
