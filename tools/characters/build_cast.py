"""Build every figure: python3 build_cast.py [names...]
Writes <name>.glb and its textures into game/assets/characters."""
import json
import os
import sys
import time

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import atlas
import cast
import fabric
import glb
import hair
import imports
import rig
import skin
import tailor as T
import tuck
from mesh import Mesh, decimate, join

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/characters")
SKIN, CLOTH, HAIR, EYE = 0, 1, 2, 3
MATS = ["skin", "cloth", "hair", "eye"]


def save(img, path, quality=90):
    a = np.clip(np.asarray(img) * 255 + 0.5, 0, 255).astype(np.uint8)
    Image.fromarray(a).save(path, quality=quality, method=6, exact=True)


def swatch(color, fab="linen"):
    """A tiny flat chart: distant models point skin and hair at it."""
    v = np.array([[0, 0, 0], [0.03, 0, 0], [0.03, 0.03, 0], [0, 0.03, 0]]) + [0, -5, 0]
    m = Mesh(v, [[0, 1, 2], [0, 2, 3]], rig.one("Hips", 4))
    m.uv2 = v[m.t][..., :2] - [0, -5]
    return T.tint(m, dye=0), dict(fabric="flat", color=color, dye=False)


def crease(fig, m, gain):
    """Raise the big folds of sleeves and waist in the mesh itself, so that they
    show in the outline. What lies on the coat moves with it."""
    n = m.normals()
    h = fabric.limb_folds(fig, m.v, n, 1.0) + fabric.trunk_folds(fig, m.v, n, 1.0)
    m.v += n * m.smooth_field(h * gain, 1)[:, None]


def paint_cloth(fig, pieces, size, ao_of):
    meshes, specs = [], []
    for m, s in pieces:
        m = m.copy()
        if s.get("fold"):
            crease(fig, m, s["fold"])
        m.part[:] = 0
        meshes.append(m)
        specs.append(s)
    # join() numbers the parts, so part == piece index.
    big = join(meshes)
    boost = np.array([s.get("density", 1.0) for s in specs])[big.part]
    scale = atlas.pack(big, size, 3, boost)
    r = atlas.Raster(big, size)
    shade = ao_of(big.v)
    second = np.unique(big.t[np.array([s.get("option", 0) > 8 for s in specs])[big.part]])
    if len(second):
        shade[second] = ao_of(big.v[second], True)
    # A headscarf hides the hair, so hair just beneath must not blot it: each hat is shaded by itself alone.
    for o in (1, 2, 3):
        k = [i for i, s in enumerate(specs) if s.get("option", 0) == o]
        if k:
            hat = big.keep(np.isin(big.part, k))
            on = np.unique(big.t[np.isin(big.part, k)])
            shade[on] = atlas.occlusion(hat, 28)[cKDTree(hat.v).query(big.v[on])[1]][:, None]
    p, n, c = r.at(big.v), r.at(big.normals()), r.at(big.c)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    uv = r.corner(big.uv2)
    edge = fabric.border_distance(r, scale)
    ao = np.clip(r.at(shade)[:, 0], 0, 1)
    part = big.part[r.tri[r.hit]]
    N = len(p)
    rgb, code, ro, me, h = np.zeros((N, 3)), np.zeros(N), np.full(N, 0.8), np.zeros(N), np.zeros(N)
    for i, s in enumerate(specs):
        k = part == i
        if not k.any():
            continue
        if s["fabric"] == "flat":
            rgb[k] = s["color"]
            continue
        rgb[k], code[k], ro[k], me[k], h[k] = fabric.paint(fig, s, p[k], n[k], uv[k], c[k], ao[k], edge[k])
    alb = np.concatenate([fabric.to_srgb(r.full(rgb)), r.full(code)[..., None]], -1)
    nm = r.normal_map(r.full(h), 1 / scale)
    orm = np.stack([r.full(0.25 + 0.75 * ao), r.full(ro), r.full(me)], -1)
    return big, alb, nm, orm, scale


def build(name):
    t0 = time.time()
    fig, out, look = cast.CAST[name]()
    size = look.get("size", 1024)
    head, throat = fig.head_mesh()
    hands = [fig.hand_mesh(s) for s in ("Left", "Right")]
    hairm = look.get("hair_mesh")
    rest = [head, throat] + hands + ([hairm] if hairm is not None and look.get("hair_ao", True) else [])
    baked = []
    # What only some wear must not darken the rest, and each cut has its own shadows.
    for worn in ((0, 8), (0, 9, 10)) if any(s["option"] > 8 for _, s in out.pieces) else ((0, 5),):
        whole = join([m for m, s in out.pieces if s["option"] in worn] + rest)
        baked.append((cKDTree(whole.v), atlas.occlusion(whole, look.get("ao_rays", 28))))
    ao_of = lambda v, second=False: baked[second][1][baked[second][0].query(v)[1]][:, None]

    sk, alb, nm, orm = skin.bake(fig, look["skin"], size, ao_of)
    sk.mat[:] = SKIN
    base = f"{OUT}/{name}"
    save(alb, base + "_skin_albedo.webp", 92)
    save(nm, base + "_skin_normal.webp", 92)
    save(orm, base + "_skin_orm.webp", 88)

    sw_skin = swatch(np.array(look["skin"]["tone"]) * 0.92)
    sw_hair = swatch(np.array(look["hair_color"]) * 0.9)
    n0 = len(out.pieces)
    big, alb, nm, orm, scale = paint_cloth(fig, out.pieces + [sw_skin, sw_hair], size, ao_of)
    save(alb, base + "_cloth_albedo.webp", 90)
    save(nm, base + "_cloth_normal.webp", 90)
    save(orm, base + "_cloth_orm.webp", 86)
    dot = [big.uv[big.part == n0 + i].reshape(-1, 2).mean(0) for i in (0, 1)]
    cloth = big.keep(big.part < n0)
    cloth.mat[:] = CLOTH
    # Which people wear a piece: CharacterVisual.vary picks, coat.gdshader hides the rest.
    opt = np.array([s["option"] for _, s in out.pieces] + [0, 0])[cloth.part]
    cloth.c[cloth.t[opt > 0].ravel(), 2] = np.repeat(opt[opt > 0], 3) / 255
    cloth.c[np.setdiff1d(np.arange(len(cloth.v)), cloth.t[opt > 0]), 2] = 0
    cloth.c[cloth.c[:, 3] >= 0.5, 1] = 0
    cuts = opt.max() > 7
    if cuts:  # some wear the coat without its sleeves: green is how much of the arm a point follows
        arms = np.isin(cloth.part, [i for i, (_, s) in enumerate(out.pieces) if s.get("sleeves")])
        k = np.unique(cloth.t[arms])
        ix = [i for i, n in enumerate(rig.NAMES) if n.startswith(("Left", "Right")) and any(b in n for b in ("Arm", "Hand") + tuple(rig.FINGERS))]
        cloth.c[k, 1] = 0.1 + 0.9 * np.clip(cloth.w[k][:, ix].sum(1), 0, 1)
    # Pieces that can fall off (the helmet) are a mesh of their own near by.
    loose = np.isin(cloth.part, [i for i, (_, s) in enumerate(out.pieces) if s.get("loose")])
    body = cloth.keep(~loose) if loose.any() else cloth

    eyes = join([fig.eye_mesh("Left"), fig.eye_mesh("Right")])
    eyes.uv2 = eyes.uv.copy()
    eyes.mat[:] = EYE
    extra = [m for m in (hairm, look.get("curl_mesh")) if m is not None]
    if look.get("lashes", True):
        extra.append(hair.lashes(fig))
    for m in extra:
        m.mat[:] = HAIR

    B = look["budget"]
    is_hand = sk.w[:, [i for i, b in enumerate(rig.NAMES) if "Left" in b or "Right" in b]].sum(1)[sk.t].min(1) > 0.5
    is_hand &= sk.v[sk.t].mean(1)[:, 1] < fig.neck_y - 0.05
    hs, hd = sk.keep(~is_hand), sk.keep(is_hand)

    # Buttons and chains of people met face to face stay round.
    metal = np.isin(body.part, [i for i, (_, s) in enumerate(out.pieces) if s["fabric"] == "metal"])

    def lod(b):
        parts = [decimate(hs, b["head"]), decimate(hd, b["hands"])]
        if b.get("metal") and metal.any():
            parts += [body.keep(metal), _cloth(body.keep(~metal), b["cloth"] - int(metal.sum()), 0)]
        else:
            parts.append(_cloth(body, b["cloth"], b.get("option", 0), b.get("cut", 0)))
        for m in extra:
            if m is look.get("curl_mesh"):
                n = int(b.get("curls", 0)) // 4 * 4
                if n:
                    parts.append(m.keep(np.arange(len(m.t)) < n))
            elif len(m.t) and b.get("hair", 0):
                share = b["hair"] * len(m.t) / max(sum(len(x.t) for x in extra if x is not look.get("curl_mesh")), 1)
                if share > 12:
                    parts.append(decimate(m, int(share)))
        parts.append(decimate(eyes, b.get("eyes", 400)))
        return join(parts)

    lods = [("LOD0", lod(B[0])), ("LOD1", lod(B[1]))]
    if loose.any():
        lods.append(("Helmet", decimate(cloth.keep(loose), B[0]["loose"])))
    # The farthest model is one surface: skin and hair use flat swatches.
    far = [decimate(hs, B[2]["head"]), decimate(hd, B[2]["hands"]), _cloth(cloth, B[2]["cloth"], B[2].get("option", 0), B[2].get("cut", 0))]
    if hairm is not None:
        hl = hairm.keep(hairm.c[hairm.t, 1].min(1) >= hairm.c[:, 1].max() - 0.05) if len(hairm.t) else hairm
        far.append(decimate(hl, B[2]["hair"]))
    for m, d, kind in zip(far, (dot[0], dot[0], None, dot[1]), (1, 1, 0, 2)):
        m.mat[:] = CLOTH
        if d is not None:
            m.uv[:] = d
            m.c[:, 1] = kind / 255  # skin or hair, for its colour
            m.c[:, 2] = np.select([np.abs(m.c[:, 3] - 0.9) < 0.04, np.abs(m.c[:, 3] - 0.8) < 0.04], [6 / 255, 7 / 255]) if kind == 2 else 0
            m.c[:, 3] = 1
    lods.append(("LOD2", join(far)))
    lods = [(n, bearings(fig, m, cuts)) for n, m in lods]
    stats = glb.write(f"{base}.glb", name, lods, MATS, rig.NAMES, rig.PARENT, fig.J)
    tuck.mend(f"{base}.glb")
    info = {"height": fig.height, "hips": round(float(fig.J[0][1]), 4), "eye": [round(float(x), 4) for x in fig.eye],
            "hair": [round(float(x), 4) for x in look["hair_color"]], "iris": look.get("iris", [0.10, 0.05, 0.02]),
            "chains": bool(look.get("chains", True)), "scarf": bool(look.get("scarf", False)), "split": out.split, "tone": [round(float(x), 4) for x in look["skin"]["tone"]],
            "hats": len({s["option"] for _, s in out.pieces} & {1, 2, 3}), "cuts": bool(cuts), "scarf_on_head": out.scarf_on_head, "shawl": any(s["option"] == 4 for _, s in out.pieces), "tris": stats}
    write_info(name, info)
    print(f"{name}: {stats} {scale:.0f} px/m {time.time() - t0:.0f}s", flush=True)


def _cloth(m, tris, option=0, cut=0):
    """Falling cloth bends most, so it keeps a fixed share of the triangles;
    what only some people wear has a budget of its own."""
    second = (m.c[m.t, 3].max(1) < 0.5) & (m.c[m.t, 2].max(1) * 255 > 8.5)
    if cut and second.any():
        return join([_cloth(m.keep(~second), tris, option), decimate(m.keep(second), cut)])
    if option:
        some = (m.c[m.t, 2].max(1) > 0.5 / 255) & (m.c[m.t, 2].max(1) < 4.5 / 255)
        if some.any():
            return join([_cloth(m.keep(~some), tris), decimate(m.keep(some), option)])
    fall = m.c[m.t, 3].max(1) < 0.5
    if not fall.any() or tris < 1000:
        return decimate(m, tris)
    n = int(tris * 0.30)
    return join([decimate(m.keep(~fall), tris - n), decimate(m.keep(fall), n)])


def bearings(fig, m, cuts=False):
    """What drape.gdshaderinc needs of falling cloth: alpha is its bearing round
    the hips (0.45 front, 0..0.9 a full turn; 1 elsewhere), blue how free it is, green its layer: 4 cm over the range, 0.5 the outside of the skirt.
    Elsewhere blue is what the piece is an option of (Outfit.option) and green 1 skin, 2 hair, over 255.
    With cuts, blue of falling cloth is four ranges: worn by all, first cut (option 8), second (9), second and closed in front (10)."""
    k = m.c[:, 3] < 0.5
    over = m.c[k, 3] > 0.15  # an apron on top
    tuck = np.where(over, 0, np.clip(m.c[k, 3] / 0.1, 0, 1)) * 0.012
    hip = fig.j("Hips")
    a = np.arctan2(m.v[k, 0], -(m.v[k, 2] - hip[2]))
    n = m.normals()[k]
    lining = n[:, 0] * np.sin(a) - n[:, 2] * np.cos(a) < -0.2
    m.c[~k & ((m.c[:, 3] < 0.75) | (m.c[:, 3] > 0.95)), 3] = 1  # but for hair marked by hair.under_hat
    m.c[k, 3] = (a / (2 * np.pi) + 0.5) * 0.9
    free = T.smoothstep(fig.waist_y + 0.005, fig.waist_y - 0.05, m.v[k, 1])
    if cuts:
        free = (np.maximum(np.round(m.c[k, 2] * 255) - 7, 0) + 0.05 + 0.9 * free) / 4
    m.c[k, 2] = free
    m.c[k, 1] = 0.5 + np.where(over, np.where(lining, 0.007, 0.012), np.where(lining, -0.009, 0.0) - tuck) / 0.04
    return m


def write_info(name, info):
    """cast_data.gd: plain constants, so exports need no extra file filters."""
    path = f"{OUT}/cast_data.gd"
    d = {}
    if os.path.exists(path):
        with open(path) as f:
            d = json.loads(f.read().split("const CAST := ")[1])
    d[name] = info
    with open(path, "w") as f:
        f.write("extends RefCounted\n## Written by tools/characters/build_cast.py. Do not edit.\n\nconst CAST := ")
        f.write(json.dumps(dict(sorted(d.items())), indent="\t") + "\n")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if not os.path.exists(f"{OUT}/hair.webp") or "--hair" in sys.argv:
        hair.texture(f"{OUT}/hair.webp")
    for n in [a for a in sys.argv[1:] if a[0] != "-"] or list(cast.CAST):
        build(n)
    imports.write(OUT)
