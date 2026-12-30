#!/usr/bin/env python3
"""Keeps the skull inside the hair.

    python3 tools/characters/tuck.py [--check] game/assets/characters/*.glb

Thinning a mesh out moves its surface by some millimetres, and close-cropped hair
lies no higher than that, so scalp came through in patches. This looks along every
line from the middle of the head through the hair's solid layer and draws the skin
in under it. build_cast.py ends with it; on its own it mends files already built.
--check only says how far the skin stands out, and fails above LIMIT.
"""
import json
import struct
import sys

import numpy as np

UNDER = 0.0022  # metres the skin should lie below the hair
MOST = 0.012  # deeper than this is a bun or a curl that is meant to sit in the head
LIMIT = 0.0005
GRID = [(i / 6, j / 6, (6 - i - j) / 6) for i in range(7) for j in range(7 - i)]


def _hits(mid, d, p):
    """For each direction from `mid`: the outermost of the triangles p it meets,
    how far off, and the shares of the corners."""
    e1, e2, s = p[:, 1] - p[:, 0], p[:, 2] - p[:, 0], mid - p[:, 0]
    q = np.cross(s, e1)
    far = (e2 * q).sum(1)
    best, dist, share = np.full(len(d), -1), np.zeros(len(d)), np.zeros((len(d), 3))
    for a in range(0, len(d), 512):
        r = d[a:a + 512]
        h = np.cross(r[:, None], e2[None])
        det = (h * e1).sum(-1)
        f = 1 / np.where(np.abs(det) > 1e-14, det, np.inf)
        u, v, t = f * (h * s).sum(-1), f * (r @ q.T), f * far
        t = np.where((u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 0), t, 0)
        k = t.argmax(1)
        i = np.arange(len(r))
        ok = t[i, k] > 0
        best[a:a + 512] = np.where(ok, k, -1)
        dist[a:a + 512] = t[i, k]
        share[a:a + 512] = np.stack([1 - u[i, k] - v[i, k], u[i, k], v[i, k]], 1)
    return best, dist, share


def excess(skin, tri, hair, hair_tri, mid):
    """At points all over the hair: which skin triangle is behind or before it, how
    far that stands out beyond where it should be, and the shares of its corners."""
    pts = np.einsum("gc,tcx->tgx", np.array(GRID), hair[hair_tri]).reshape(-1, 3) - mid
    r = np.linalg.norm(pts, axis=1)
    k, dist, share = _hits(mid, pts / r[:, None], skin[tri])
    over = dist - r + UNDER
    over[(k < 0) | (over > MOST + UNDER)] = 0
    return k, over, share


def tuck(skin, tri, hair, hair_tri, mid, rounds=60):
    """The skin's points, those under the hair drawn towards `mid`."""
    skin = skin.copy()
    near = np.linalg.norm(skin[tri].mean(1) - mid, axis=1) < 0.2
    tri = tri[near]
    _, same = np.unique(np.round(skin / 2e-5).astype(np.int64), axis=0, return_inverse=True)
    same = same.reshape(-1)
    for _ in range(rounds):
        k, over, share = excess(skin, tri, hair, hair_tri, mid)
        bad = over > 1e-4
        if not bad.any():
            break
        move = np.zeros(same.max() + 1)
        for c in range(3):
            some = bad & (share[:, c] > 0.08)
            np.maximum.at(move, same[tri[k[some], c]], over[some])
        d = skin - mid
        skin = skin - d / np.linalg.norm(d, axis=1, keepdims=True) * (move[same] * 0.7)[:, None]
    return skin


class Glb:
    KINDS = {5126: "<f4", 5121: "u1", 5123: "<u2", 5125: "<u4"}

    def __init__(self, path):
        b = open(path, "rb").read()
        n = struct.unpack_from("<I", b, 12)[0]
        self.path, self.js, self.at = path, json.loads(b[20:20 + n]), 28 + n
        self.raw = bytearray(b)

    def array(self, i):
        a = self.js["accessors"][i]
        v = self.js["bufferViews"][a["bufferView"]]
        w = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(self.raw, self.KINDS[a["componentType"]], a["count"] * w, self.at + v["byteOffset"]).reshape(-1, w)

    def put(self, i, x):
        a = self.js["accessors"][i]
        v = self.js["bufferViews"][a["bufferView"]]
        if a["componentType"] == 5126:
            x = np.minimum(np.maximum(x, a["min"]), a["max"]).astype("<f4")  # points only move inwards, so the bounds still hold
        self.raw[self.at + v["byteOffset"]:self.at + v["byteOffset"] + x.nbytes] = x.tobytes()

    def models(self):
        """(name, skin accessor, skin points, triangles, hair points, triangles) of each model with hair."""
        for m in self.js["meshes"]:
            skin = hair = None
            for p in m["primitives"]:
                slot = self.js["materials"][p["material"]]["name"]
                a = p["attributes"]
                v, c, t = self.array(a["POSITION"]), self.array(a["COLOR_0"]), self.array(p["indices"]).reshape(-1, 3).astype(int)
                if slot == "skin":
                    skin = (a["POSITION"], v, t)
                elif slot == "hair":
                    solid = c[t, 2].max(1) < 96  # no lashes, no loose curls
                    solid &= c[t, 1].max(1) < c[t[solid], 1].min() + 8  # the lowest layer
                    hair = (v, t[solid])
                elif m["name"] == "LOD2":
                    whole = c[t, 3].min(1) > 250
                    skin = (a["POSITION"], v, t[whole & (c[t, 1] == 1).all(1)])
                    hair = (v, t[whole & (c[t, 1] == 2).all(1)])
            if skin and hair and len(hair[1]) and len(skin[2]):
                yield m["name"], *skin, *hair


def mark_under(g):
    """An underskirt overlaps the short coat above it by a hand, and a stride would push
    it through. Its red (height above the hem, of no use on undyed cloth) says how
    surely the coat covers it, 0 for wholly: coat.gdshader draws that part further back."""
    for m in g.js["meshes"]:
        for p in m["primitives"]:
            if g.js["materials"][p["material"]]["name"] != "cloth" or m["name"] == "LOD2":
                continue
            i = p["attributes"]["COLOR_0"]
            v, c = g.array(p["attributes"]["POSITION"]), g.array(i).copy()
            second = (c[:, 3] < 235) & (c[:, 2] >= 128)
            under = second & (np.abs(c[:, 1].astype(int) - 51) < 6)
            coat = second & (c[:, 1] > 100)
            if under.any() and coat.any():
                hem = v[coat, 1].min()
                c[under, 0] = np.round(np.clip((hem - 0.02 - v[under, 1]) / 0.08, 0, 1) * 255)
                g.put(i, c)


def mend(path, only_look=False):
    g = Glb(path)
    names = [n["name"] for n in g.js["nodes"]]
    parent = {c: i for i, n in enumerate(g.js["nodes"]) for c in n.get("children", [])}
    head, i = np.zeros(3), names.index("Head")
    while i in parent:
        head = head + g.js["nodes"][i].get("translation", [0, 0, 0])
        i = parent[i]
    worst = 0.0
    for name, at, skin, tri, hair, hair_tri in list(g.models()):
        mid = np.array([0.0, head[1] + 0.09, np.median(hair[hair_tri][:, :, 2]) * 0.5 + head[2] * 0.5])
        tri_near = tri[np.linalg.norm(skin[tri].mean(1) - mid, axis=1) < 0.2]
        out = excess(skin, tri_near, hair, hair_tri, mid)[1]
        share = (out > UNDER + LIMIT).mean()
        if not only_look and (out > 1e-4).any():
            new = tuck(skin, tri, hair, hair_tri, mid)
            g.put(at, new)
            out = excess(g.array(at), tri_near, hair, hair_tri, mid)[1]
        left = max(0.0, out.max() - UNDER)
        worst = max(worst, left)
        print(f"{path.split('/')[-1]:14} {name}: scalp through {share:6.1%} of the hair, now {(out > UNDER + LIMIT).mean():.1%}, at most {left * 1000:.1f} mm")
    if not only_look:
        mark_under(g)
        open(path, "wb").write(g.raw)
    return worst


if __name__ == "__main__":
    look = "--check" in sys.argv
    if max(mend(p, look) for p in sys.argv[1:] if p.endswith(".glb")) > LIMIT:
        sys.exit("scalp shows through the hair")
