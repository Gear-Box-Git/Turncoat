"""Minimal binary glTF writer for skinned meshes with several LOD nodes."""
import json
import struct

import numpy as np


def _split(m, tri, cos_limit):
    """Turn welded corner data into flat vertex arrays with smooth normals that
    break between parts and across sharp folds."""
    t = m.t[tri]
    p = m.v[t]
    fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    fu = fn / np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12)
    # Group corners by position and part, then average the faces that lie within the limit.
    q = np.unique(np.round(p.reshape(-1, 3) / 2e-5).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1)
    key = q * 4096 + np.repeat(m.part[tri], 3)
    order = np.argsort(key, kind="stable")
    ks = key[order]
    starts = np.r_[0, np.nonzero(np.diff(ks))[0] + 1, len(ks)]
    face = np.repeat(np.arange(len(t)), 3)
    # Angle weighting keeps long thin triangles from pulling the shading.
    e1 = np.roll(p, -1, 1) - p
    e2 = np.roll(p, 1, 1) - p
    cosang = (e1 * e2).sum(-1) / np.maximum(np.linalg.norm(e1, axis=-1) * np.linalg.norm(e2, axis=-1), 1e-12)
    ang = np.arccos(np.clip(cosang, -1, 1)).reshape(-1)
    nrm = np.zeros((len(face), 3))
    for a, b in zip(starts[:-1], starts[1:]):
        c = order[a:b]
        f = fu[face[c]]
        wgt = (f @ f.T > cos_limit) * ang[c][None]
        nrm[c] = wgt @ f
    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-12)
    return t, nrm


def surface(m, tri, cos_limit=0.35):
    t, nrm = _split(m, tri, cos_limit)
    if m.n is not None:
        own = m.n[t]
        nrm = np.where(np.linalg.norm(own, axis=-1, keepdims=True) > 0.1, own, nrm.reshape(-1, 3, 3)).reshape(-1, 3)
    vi = t.reshape(-1)
    uv, uv2 = m.uv[tri].reshape(-1, 2), m.uv2[tri].reshape(-1, 2)
    rec = np.hstack([vi[:, None].astype(float), np.round(uv, 5), np.round(uv2, 4), np.round(nrm, 2)])
    _, first, inv = np.unique(rec, axis=0, return_index=True, return_inverse=True)
    inv = inv.reshape(-1)
    v = vi[first]
    w = m.w[v]
    top = np.argsort(-w, axis=1)[:, :4]
    tw = np.take_along_axis(w, top, 1)
    tw[tw < 0.01] = 0
    tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
    # MikkTSpace-like tangents from the first uv set.
    P, U, N = m.v[v], uv[first], nrm[first]
    f = inv.reshape(-1, 3)
    e1, e2 = P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]]
    d1, d2 = U[f[:, 1]] - U[f[:, 0]], U[f[:, 2]] - U[f[:, 0]]
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    r = np.where(np.abs(det) > 1e-14, 1 / np.where(np.abs(det) > 1e-14, det, 1), 0)[:, None]
    td = np.clip(r, -1e6, 1e6) * (e1 * d2[:, 1:] - e2 * d1[:, 1:])
    bd = np.clip(r, -1e6, 1e6) * (e2 * d1[:, :1] - e1 * d2[:, :1])
    T, B = np.zeros_like(P), np.zeros_like(P)
    for k in range(3):
        np.add.at(T, f[:, k], td)
        np.add.at(B, f[:, k], bd)
    T -= N * (T * N).sum(1, keepdims=True)
    ln = np.linalg.norm(T, axis=1, keepdims=True)
    alt = np.cross(N, [0.0, 1.0, 0.001])
    T = np.where(ln > 1e-9, T / np.maximum(ln, 1e-9), alt / np.maximum(np.linalg.norm(alt, axis=1, keepdims=True), 1e-9))
    # Images have v running down, normal maps have green pointing up.
    h = np.where((np.cross(N, T) * B).sum(1) < 0, 1.0, -1.0)
    return dict(P=P, N=N, T=np.c_[T, h], U=U, U2=uv2[first], C=m.c[v], J=top, W=tw, I=f)


def write(path, name, lods, mat_names, bone_names, parent, joints, extras=None):
    """lods: list of (node_name, Mesh)."""
    buf, views, acc = bytearray(), [], []

    def add(a, ctype, typ, target=None, norm=False, mm=False):
        while len(buf) % 4:
            buf.append(0)
        d = a.tobytes()
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(d), **({"target": target} if target else {})})
        buf.extend(d)
        x = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(a) if typ != "SCALAR" else a.size, "type": typ}
        if norm:
            x["normalized"] = True
        if mm:
            x["min"], x["max"] = [float(q) for q in a.min(0)], [float(q) for q in a.max(0)]
        acc.append(x)
        return len(acc) - 1

    nb = len(bone_names)
    nodes = [{"name": name, "children": []}]
    for i, n in enumerate(bone_names):
        p = joints[i] - (joints[parent[i]] if parent[i] >= 0 else 0)
        nodes.append({"name": n, "translation": [float(x) for x in p]})
        q = parent[i] + 1
        nodes[q].setdefault("children", []).append(i + 1)
    ibm = np.tile(np.eye(4, dtype=np.float32), (nb, 1, 1))
    ibm[:, 3, :3] = -joints  # column-major translation
    skin = {"inverseBindMatrices": add(ibm.reshape(nb, 16), 5126, "MAT4"), "joints": list(range(1, nb + 1)), "skeleton": 1}
    meshes, used, stats = [], [], {}
    for lod, m in lods:
        prims = []
        for k in np.unique(m.mat):
            s = surface(m, np.nonzero(m.mat == k)[0])
            f4 = np.float32
            big = len(s["P"]) > 65535
            wq = np.round(s["W"] * 65535).astype(np.int64)
            wq[:, 0] += 65535 - wq.sum(1)
            a = {"POSITION": add(s["P"].astype(f4), 5126, "VEC3", 34962, mm=True), "NORMAL": add(s["N"].astype(f4), 5126, "VEC3", 34962),
                 "TANGENT": add(s["T"].astype(f4), 5126, "VEC4", 34962), "TEXCOORD_0": add(s["U"].astype(f4), 5126, "VEC2", 34962),
                 "TEXCOORD_1": add(s["U2"].astype(f4), 5126, "VEC2", 34962),
                 "COLOR_0": add(np.round(np.clip(s["C"], 0, 1) * 255).astype(np.uint8), 5121, "VEC4", 34962, norm=True),
                 "JOINTS_0": add(s["J"].astype(np.uint8), 5121, "VEC4", 34962),
                 "WEIGHTS_0": add(wq.astype(np.uint16), 5123, "VEC4", 34962, norm=True)}
            if k not in used:
                used.append(k)
            prims.append({"attributes": a, "indices": add(s["I"].astype(np.uint32 if big else np.uint16).reshape(-1), 5125 if big else 5123, "SCALAR", 34963),
                          "material": used.index(k)})
        meshes.append({"name": lod, "primitives": prims})
        nodes.append({"name": lod, "mesh": len(meshes) - 1, "skin": 0})
        nodes[0]["children"].append(len(nodes) - 1)
        stats[lod] = len(m.t)
    g = {"asset": {"version": "2.0", "generator": "turncoat tools/characters"}, "scene": 0, "scenes": [{"name": name, "nodes": [0]}],
         "nodes": nodes, "meshes": meshes, "skins": [skin], "materials": [{"name": mat_names[k], "doubleSided": True} for k in used],
         "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(buf)}]}
    if extras:
        g["scenes"][0]["extras"] = extras
    while len(buf) % 4:
        buf.append(0)
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(buf)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
    return stats
