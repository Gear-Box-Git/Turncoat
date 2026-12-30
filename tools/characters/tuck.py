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
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import ConvexHull, cKDTree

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
            x = np.minimum(np.maximum(x, a.get("min", -np.inf)), a.get("max", np.inf)).astype("<f4")  # points only move inwards, so the bounds still hold
        self.raw[self.at + v["byteOffset"]:self.at + v["byteOffset"] + x.nbytes] = x.tobytes()

    def replace(self, prim, attributes, faces):
        """Other arrays for one surface; everything is packed anew."""
        want = {i: x for (k, x), i in zip(((k, attributes[k]) for k in prim["attributes"]), prim["attributes"].values())}
        want[prim["indices"]] = faces.reshape(-1, 1)
        acc, views, buf = self.js["accessors"], self.js["bufferViews"], bytearray()
        for i, a in enumerate(acc):
            v = views[a["bufferView"]]
            x = want.get(i)
            if x is None:
                d = bytes(self.raw[self.at + v["byteOffset"]:self.at + v["byteOffset"] + v["byteLength"]])
            else:
                x = x.astype(self.KINDS[a["componentType"]])
                a["count"], d = len(x), x.tobytes()
                if "min" in a:
                    a["min"], a["max"] = [float(q) for q in x.min(0)], [float(q) for q in x.max(0)]
            buf += b"\0" * (-len(buf) % 4)
            v["byteOffset"], v["byteLength"] = len(buf), len(d)
            buf += d
        buf += b"\0" * (-len(buf) % 4)
        self.js["buffers"][0]["byteLength"] = len(buf)
        self.pack(buf)

    def pack(self, buf):
        js = json.dumps(self.js, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        self.raw = bytearray(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)) + struct.pack("<II", len(js), 0x4E4F534A)
                             + js + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
        self.at = 28 + len(js)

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


def round_helmet(g, around=12):
    """Thinned to the farthest model, the warden's helmet crumpled and hair came through
    it, and the spyglass shows that model up close. Lay a clean dome and brim of few
    triangles over the full helmet instead."""
    mesh = {m["name"]: m["primitives"] for m in g.js["meshes"]}
    if "Helmet" not in mesh or g.js["asset"].get("extras", {}).get("round_helmet"):
        return
    a = {k: g.array(i) for k, i in mesh["Helmet"][0]["attributes"].items()}
    tri = g.array(mesh["Helmet"][0]["indices"]).reshape(-1, 3).astype(int)
    v = a["POSITION"].astype(float)
    lo = v[tri].min(1)
    wide = np.hypot(v[:, 0], v[:, 2] - v[:, 2].mean())
    brim_y = np.median(v[wide > np.quantile(wide, 0.97), 1])
    shell = tri[lo[:, 1] > brim_y - 0.035]  # without the strap
    edge = v[np.unique(shell)]
    mid = np.array([(edge[:, 0].min() + edge[:, 0].max()) / 2, brim_y + 0.012, (edge[:, 2].min() + edge[:, 2].max()) / 2])
    p = v[shell]
    rows = []  # (points, triangles they lie on, shares) from the brow of the dome to the brim
    turn = np.linspace(0, 2 * np.pi, around, endpoint=False)
    for up in (89.9, 62, 36, 14):
        c = np.cos(np.radians(up))
        d = np.stack([np.sin(turn) * c, np.full(around, np.sin(np.radians(up))), -np.cos(turn) * c], 1)
        k, dist, share = _hits(mid, d, p)
        rows.append((mid + d * dist[:, None], k, share))
    rel = v - mid
    who = np.unique(shell)
    rim = []
    for t in turn:  # the farthest corner that way
        rim.append(who[np.argmax(rel[who, 0] * np.sin(t) - rel[who, 2] * np.cos(t))])
    parts = {k: [] for k in a}
    for pts, k, share in rows:
        for name, x in a.items():
            if name in ("JOINTS_0", "WEIGHTS_0", "COLOR_0"):
                parts[name].append(x[shell[k][:, 0]])
            else:
                y = (x[shell[k]].astype(float) * share[..., None]).sum(1)
                if name == "NORMAL":
                    y /= np.linalg.norm(y, axis=1, keepdims=True)
                if name == "TANGENT":
                    y[:, 3] = x[shell[k][:, 0], 3]
                parts[name].append(y)
        parts["POSITION"][-1] = pts
    for name, x in a.items():
        parts[name].append(x[rim])
    inner = {k: x[-1].copy() for k, x in parts.items()}  # under the brim, back to the brow
    inner["POSITION"] = mid + (inner["POSITION"] - mid) * [0.66, 0, 0.66] + [0, 0.004, 0]
    inner["NORMAL"] = np.tile([0.0, -1.0, 0.0], (around, 1))
    for k in parts:
        parts[k].append(inner[k])
    size = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) * (p[:, :, 1].min(1) > mid[1] + 0.03)
    for name in ("TEXCOORD_0", "TEXCOORD_1"):  # plain brass from the dome: its picture is in pieces
        parts[name] = [np.tile(a[name][shell[size.argmax()]].mean(0), (len(x), 1)) for x in parts[name]]
    new = []
    for r in range(len(parts["POSITION"]) - 1):
        for i in range(around):
            j = (i + 1) % around
            q = [r * around + i, r * around + j, (r + 1) * around + i, (r + 1) * around + j]
            new += ([] if r == 0 else [[q[0], q[1], q[2]]]) + [[q[1], q[3], q[2]]]
    new = np.array(new)
    far = mesh["LOD2"][0]
    old = {k: g.array(i) for k, i in far["attributes"].items()}
    ot = g.array(far["indices"]).reshape(-1, 3).astype(int)
    box = a["TEXCOORD_0"].min(0) - 1e-3, a["TEXCOORD_0"].max(0) + 1e-3
    uv = old["TEXCOORD_0"][ot]
    crumpled = ((uv > box[0]) & (uv < box[1])).all((1, 2)) & (old["COLOR_0"][ot, 1] == 0).all(1) & (old["POSITION"][ot][:, :, 1].min(1) > brim_y - 0.03)
    whole = {k: np.vstack([old[k], np.vstack(parts[k]).astype(old[k].dtype)]) for k in old}
    whole["COLOR_0"][len(old["COLOR_0"]):] = old["COLOR_0"][ot[crumpled][0, 0]]
    faces = np.vstack([ot[~crumpled], new + len(old["POSITION"])])
    used, inv = np.unique(faces, return_inverse=True)
    g.js["asset"].setdefault("extras", {})["round_helmet"] = True
    g.replace(far, {k: x[used] for k, x in whole.items()}, inv.reshape(-1, 3))
    print(f"far helmet: {crumpled.sum()} crumpled triangles out, {len(new)} in")


def plug_shoulders(g):
    """Thinning opened slits between the farthest model's sleeves and its coat, and the
    sky showed through. Fill each shoulder with a small solid of the edges around it."""
    if g.js["asset"].get("extras", {}).get("plugged"):
        return
    far = next(m for m in g.js["meshes"] if m["name"] == "LOD2")["primitives"][0]
    old = {k: g.array(i) for k, i in far["attributes"].items()}
    tri = g.array(far["indices"]).reshape(-1, 3).astype(int)
    v, slot = old["POSITION"], old["COLOR_0"][:, 1]
    _, same = np.unique(np.round(v, 4), axis=0, return_inverse=True)
    same = same.ravel()
    cloth = ~np.isin(slot, (1, 2))
    edges = {}
    for t in tri[cloth[tri].all(1)]:
        for a, b in ((0, 1), (1, 2), (2, 0)):
            edges.setdefault((same[t[a]], same[t[b]]), (t[a], t[b]))
    rim = np.unique([i for (a, b), e in edges.items() if a != b and (b, a) not in edges for i in e])
    more, faces, n = {k: [] for k in old}, [], len(v)
    wide = np.abs(v[:, 0])
    for s in (-1, 1):
        out = rim[(v[rim, 0] * s > 0.15) & (wide[rim] < 0.27)]
        if not len(out):
            continue
        top = v[out, 1].max()
        near = rim[(v[rim, 0] * s > 0.10) & (wide[rim] < 0.27) & (v[rim, 1] > top - 0.17) & (v[rim, 1] < top + 0.05)]
        pts, first = np.unique(np.round(v[near], 3), axis=0, return_index=True)
        if len(pts) < 5:
            continue
        hull = ConvexHull(pts)
        used = hull.vertices
        ids = near[first][used]
        look = near[np.bincount(slot[near]).argmax() == slot[near]][0]  # dyed as the coat is
        mid = pts[used].mean(0)
        for k in old:
            x = old[k][ids].copy()
            if k == "POSITION":
                x = (mid + (pts[used] - mid) * 0.93).astype(x.dtype)
            elif k == "NORMAL":
                d = pts[used] - mid
                x = (d / np.linalg.norm(d, axis=1, keepdims=True)).astype(x.dtype)
            elif k not in ("JOINTS_0", "WEIGHTS_0"):
                x[:] = old[k][look]
            more[k].append(x)
        at = {u: i for i, u in enumerate(used)}
        for f, eq in zip(hull.simplices, hull.equations):
            a, b, c = pts[f]
            f = f if np.dot(np.cross(b - a, c - a), eq[:3]) > 0 else f[::-1]
            faces.append([n + at[i] for i in f])
        n += len(used)
    g.js["asset"].setdefault("extras", {})["plugged"] = True
    if faces:
        g.replace(far, {k: np.vstack([old[k], *more[k]]) for k in old}, np.vstack([tri, faces]))
    print(f"shoulders: {len(faces)} triangles in")


def hang_stole(g):
    """The two ends of a judge's stole lie on the robe, but knew nothing of the legs, and
    sank into it at every stride. They now move as the robe under them does, a finger's
    breadth outside it: green 151 tells coat.gdshader."""
    hips = next(n for n in g.js["nodes"] if n.get("name") == "Hips")["translation"]
    for m in g.js["meshes"]:
        for p in m["primitives"]:
            if g.js["materials"][p["material"]]["name"] != "cloth":
                continue
            a = p["attributes"]
            v, c = g.array(a["POSITION"]), g.array(a["COLOR_0"]).copy()
            f = g.array(p["indices"]).reshape(-1, 3).astype(int)
            _, same = np.unique(np.round(v, 4), axis=0, return_inverse=True)
            e = same.ravel()[np.concatenate([f[:, :2], f[:, 1:]])]
            part = connected_components(coo_matrix((np.ones(len(e)), e.T), shape=(same.max() + 1,) * 2))[1][same.ravel()]
            robe = np.where((c[:, 1] == 128) & (c[:, 3] < 235))[0]
            for k in np.unique(part):
                q = np.where(part == k)[0]
                lo, hi = v[q].min(0), v[q].max(0)
                if not (0.35 < lo[1] < 0.5 and 1.0 < hi[1] < 1.12 and np.abs(v[q, 0]).max() < 0.14 and hi[2] < 0):
                    continue
                on = robe[cKDTree(v[robe]).query(v[q])[1]]
                turn = np.arctan2(v[q, 0] - hips[0], hips[2] - v[q, 2])  # as drape.gdshaderinc reads it
                c[q, 1], c[q, 2], c[q, 3] = 151, c[on, 2], np.round((turn / (2 * np.pi) + 0.5) * 0.9 * 255)
                for key in ("JOINTS_0", "WEIGHTS_0"):
                    x = g.array(a[key]).copy()
                    x[q] = x[on]
                    g.put(a[key], x)
                g.put(a["COLOR_0"], c)


def mend(path, only_look=False):
    g = Glb(path)
    if not only_look:
        round_helmet(g)
        plug_shoulders(g)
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
        if path.endswith("judge.glb"):
            hang_stole(g)
        open(path, "wb").write(g.raw)
    return worst


if __name__ == "__main__":
    look = "--check" in sys.argv
    if max(mend(p, look) for p in sys.argv[1:] if p.endswith(".glb")) > LIMIT:
        sys.exit("scalp shows through the hair")
