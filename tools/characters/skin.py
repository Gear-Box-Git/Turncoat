"""Skin: chart layout and painting of faces, throats and hands."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import cKDTree

import mh_data as mh
import rig
import tailor as T
from atlas import Raster, noise3
from fabric import to_srgb
from mesh import clip, join
from tailor import smoothstep

I = rig.INDEX


def layout(fig):
    """Head, throat and hand meshes sharing one 0..1 chart sheet. The head keeps
    the MakeHuman layout so its CC0 region masks can be used."""
    head, throat = fig.head_mesh()
    mouth = head.uv[..., 1].mean(1) < 0.142
    src = head.uv.copy()

    def put(uv, lo, k, at):
        q = (uv - lo) * k + at
        q[..., 1] = 1 - q[..., 1]
        return q

    head.uv[~mouth] = put(src[~mouth], [0.6405, 0.1485], 1.475, [0.003, 0.007])
    head.uv[mouth] = put(src[mouth], [0.758, 0.012], 0.8, [0.86, 0.004])
    nz = fig.j("Neck")[2]
    throat = T.unwrap([clip(throat, throat.v[:, 2] - nz), clip(throat, nz - throat.v[:, 2])])
    lab = T.components(throat, throat.uv2)
    y = 0.57
    for k in np.unique(lab):
        s = lab == k
        q = throat.uv2[s]
        lo, hi = q.reshape(-1, 2).min(0), q.reshape(-1, 2).max(0)
        f = min(0.44 / (hi - lo)[0], 0.2 / (hi - lo)[1])
        throat.uv[s] = put(q, lo, f, [0.545, y])
        y += 0.21
    hands = []
    for side in ("Left", "Right"):
        h = fig.hand_mesh(side)
        h.uv = put(h.uv, [0.360, 0.011], 2.12, [0.545, 0.14])
        hands.append(h)
    masks = {}
    for n in ("lips", "ears", "eyelids", "fingernails"):
        masks[n] = np.asarray(Image.open(f"{mh.DATA}/textures/mpfb_{n}.jpg").convert("L"), float) / 255
    return head, throat, hands, masks, src


def _sample(img, uv):
    h, w = img.shape
    x = np.clip((uv[:, 0] * w).astype(int), 0, w - 1)
    y = np.clip(((1 - uv[:, 1]) * h).astype(int), 0, h - 1)
    return img[y, x]


def bake(fig, look, size, ao_of):
    """look: tone (linear rgb), blush, beard, brow (rgb), brow_full, lips (rgb),
    age 0..1, freckle, hair region painter. Returns the skin mesh and images."""
    head, throat, hands, masks, src = layout(fig)
    solo = join([head, throat, hands[0]])
    solo.part[:] = 0
    nh, nt = len(head.t), len(throat.t)
    r = Raster(solo, size)
    p, n = r.at(solo.v), r.at(solo.normals())
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    ao = np.clip(r.at(ao_of(solo.v))[:, 0], 0, 1)
    tri = r.tri[r.hit]
    is_head, is_hand = tri < nh, tri >= nh + nt
    muv = np.zeros((len(solo.t), 3, 2))
    muv[:nh] = src
    muv[nh + nt:] = np.stack([(hands[0].uv[..., 0] - 0.545) / 2.12 + 0.360, (1 - hands[0].uv[..., 1] - 0.14) / 2.12 + 0.011], -1)
    q = r.corner(muv)
    lips = _sample(masks["lips"], q) * is_head
    ears = _sample(masks["ears"], q) * is_head
    lids = _sample(masks["eyelids"], q) * is_head
    nails = np.maximum(_sample(masks["fingernails"], q), _sample(masks["fingernails"], q * [-1, 1] + [1.124, 0])) * is_hand
    s = fig.scale
    N = len(p)
    tone = np.array(look["tone"], float)
    light = float(np.clip((tone.mean() - 0.08) / 0.45, 0, 1))  # 0 deep, 1 pale
    age = look.get("age", 0.0)
    E = fig.eye
    ex = abs(fig.j("LeftEye")[0])
    # Landmarks.
    hv = fig.v[:13380]
    mid = hv[(np.abs(hv[:, 0]) < 0.004) & (hv[:, 1] < E[1]) & (hv[:, 1] > fig.chin[1])]
    nose = mid[np.argmin(mid[:, 2])]
    lipc = p[(lips > 0.5)]
    mouth = lipc.mean(0) if len(lipc) else fig.chin + [0, 0.04, 0]
    blob = lambda c, rad: np.exp(-(((p - c) / rad) ** 2).sum(1))
    x = np.abs(p[:, 0])
    ap = np.c_[x, p[:, 1:]]
    ablob = lambda c, rad: np.exp(-(((ap - c) / rad) ** 2).sum(1))

    big, m1, m2 = noise3(p, 14, 1, 3), noise3(p, 60, 2, 3), noise3(p, 260, 3, 2)
    col = np.repeat(tone[None], N, 0)
    col *= (1 + 0.055 * big + 0.05 * m1 + 0.035 * m2)[:, None]
    # Blood near the surface: cheeks, nose, ears, chin, knuckles, fingertips.
    red = 0.75 * ablob([0.040 * s, nose[1] + 0.012, nose[2] + 0.045], [0.024, 0.020, 0.05])
    red += 0.75 * blob(nose, [0.013, 0.013, 0.02]) + 0.55 * ears + 0.25 * blob(fig.chin, [0.02, 0.018, 0.03])
    if is_hand.any():
        tips = np.array([fig.j(f"Left{f}3") + 0.8 * (fig.j(f"Left{f}3") - fig.j(f"Left{f}2")) for f in rig.FINGERS])
        kn = np.array([fig.j(f"Left{f}{k}") for f in rig.FINGERS for k in (1, 2)])
        d1, d2 = cKDTree(tips).query(p)[0], cKDTree(kn).query(p)[0]
        red += is_hand * (0.5 * np.exp(-(d1 / 0.012) ** 2) + 0.4 * np.exp(-(d2 / 0.011) ** 2))
    red = np.clip(red * look.get("blush", 1.0) * (0.8 + 0.4 * m1), 0, 1.4)
    warm = np.array([1.06, 0.70, 0.66]) * light + np.array([1.03, 0.84, 0.80]) * (1 - light)
    col *= 1 + red[:, None] * (warm - 1)
    life = look.get("life", 0.0)
    if life:
        # Seen up close no face is one colour: blood shows in patches, the skin is
        # yellower between them, cheeks and nose carry fine veins, age leaves spots.
        patch = noise3(p, 34, 21, 3) + 0.5 * noise3(p, 110, 22, 2)
        col *= 1 + life * np.clip(patch, -1, 1)[:, None] * np.array([0.035, -0.085, -0.075])
        glow = np.clip(ears + 1.1 * blob(nose, [0.017, 0.016, 0.03]) + ablob([0.043 * s, nose[1] + 0.014, nose[2] + 0.045], [0.027, 0.023, 0.05]), 0, 1.2)
        col *= 1 + life * glow[:, None] * np.array([0.10, -0.17, -0.19])
        vein = smoothstep(0.86, 1.0, 1 - np.abs(noise3(p, 170, 23, 2))) * smoothstep(0.35, 0.9, glow) * (1 - ears)
        col *= 1 - life * light * vein[:, None] * np.array([0.04, 0.22, 0.20])
        pale = blob(mouth + [0, 0.014, 0], [0.026, 0.008, 0.03]) + ablob([0.016 * s, E[1] + 0.045, E[2] - 0.02], [0.03, 0.012, 0.04])
        col *= 1 + life * pale[:, None] * np.array([-0.03, 0.05, 0.03]) * (1 - lips[:, None])
        spots = smoothstep(0.52, 0.72, noise3(p, 120, 24, 2)) * smoothstep(-0.1, 0.5, noise3(p, 18, 25, 2)) * smoothstep(0.3, 1.0, age)
        col *= 1 - 0.55 * life * spots[:, None] * np.array([0.22, 0.34, 0.42])
    # Thin skin round the eyes, shadowed sockets, darker temples and jaw line.
    sock = ablob([ex, E[1] - 0.004, E[2]], [0.021, 0.015, 0.03])
    col *= 1 - sock[:, None] * np.array([0.16, 0.22, 0.17]) * (0.8 + 0.8 * age)
    lid_edge = np.clip(lids * 1.0, 0, 1)
    col *= 1 - 0.18 * lid_edge[:, None]
    fold = ablob([0.021 * s, nose[1] - 0.003, nose[2] + 0.018], [0.006, 0.011, 0.02])
    col *= 1 - 0.16 * fold[:, None]
    # Palms and nails are lighter, most of all on dark skin.
    if is_hand.any():
        hc, fw = fig.j("LeftHand"), fig.j("LeftMiddle1") - fig.j("LeftHand")
        side = np.cross(fw, fig.j("LeftIndex1") - fig.j("LeftPinky1"))
        side /= np.linalg.norm(side)
        th = fig.j("LeftThumb3") - hc
        side *= np.sign(side @ th) or 1
        palm = is_hand * smoothstep(-0.25, 0.9, n @ side)
        pal = tone * (1 - light) * 1.5 + np.array([0.10, 0.045, 0.035]) * (1 - light) + tone * light * np.array([1.06, 0.93, 0.9])
        col = col * (1 - palm[:, None] * 0.75) + palm[:, None] * 0.75 * pal * (1 + 0.06 * m1)[:, None]
        nc = tone * 0.6 + np.array([0.34, 0.20, 0.17])
        col = col * (1 - nails[:, None] * 0.7) + nails[:, None] * 0.7 * nc
    # Lips.
    lipcol = np.array(look["lips"], float)
    lw = np.clip(lips * 1.15, 0, 1)
    up = smoothstep(mouth[1] - 0.001, mouth[1] + 0.002, p[:, 1])
    lp = lipcol * (1 - 0.18 * up)[:, None] * (1 + 0.10 * m2 + 0.06 * m1)[:, None]
    col = col * (1 - lw[:, None] * 0.82) + lp * lw[:, None] * 0.82
    part = np.exp(-((p[:, 1] - mouth[1]) / 0.0016) ** 2) * (np.abs(p[:, 0]) < 0.026 * s) * (p[:, 2] < mouth[2] + 0.012) * lw
    col *= 1 - 0.45 * part[:, None]
    # Shaved beard shadow or stubble.
    beard = look.get("beard", 0.0)
    if beard > 0:
        jaw = smoothstep(nose[1] - 0.004, nose[1] - 0.022, p[:, 1]) * smoothstep(0.03, 0.012, p[:, 2] - fig.head_c[2] - 0.0) * is_head
        jaw *= (1 - lw) * (1 - ablob([0.03, mouth[1] + 0.012, mouth[2]], [0.010, 0.012, 0.02]) * 0.5)
        jaw *= smoothstep(fig.chin[1] - 0.035, fig.chin[1] - 0.01, p[:, 1])
        speck = 0.6 + 0.8 * (noise3(p, 900, 12, 1) > 0.1)
        bc = np.array(look.get("beard_color", (0.05, 0.045, 0.045)))
        k = np.clip(jaw * beard * speck, 0, 0.9)[:, None]
        col = col * (1 - k) + bc * k
    if look.get("freckle"):
        f = (noise3(p, 170, 31, 1) > 0.62) * smoothstep(0.06, 0.0, np.abs(p[:, 1] - nose[1] - 0.012)) * is_head
        col *= 1 - f[:, None] * look["freckle"] * np.array([0.25, 0.4, 0.5])
    if age > 0.3:
        f = smoothstep(0.55, 0.75, noise3(p, 48, 41, 2)) * (0.4 + 0.6 * is_hand)
        col *= 1 - f[:, None] * (age - 0.3) * np.array([0.25, 0.4, 0.5])
    col *= (0.72 + 0.28 * ao)[:, None] ** np.array([0.8, 1.05, 1.1])

    # Relief: pores, lip creases, lines of age.
    h = 0.00006 * noise3(p, 700, 7, 1) + 0.00005 * m2
    h -= 0.00010 * (noise3(p, 520, 8, 1) > 0.55) * is_head * (1 - lw)
    h += lw * 0.00012 * noise3(p * [6, 1, 1], 260, 22, 2)
    if age > 0:
        fore = smoothstep(E[1] + 0.022, E[1] + 0.034, p[:, 1]) * smoothstep(E[1] + 0.075, E[1] + 0.055, p[:, 1]) * (p[:, 2] < E[2] + 0.045)
        h -= age * fore * 0.0010 * np.clip(np.sin((p[:, 1] + 0.004 * np.sin(p[:, 0] * 60) + 0.002 * big) * 620), 0, 1) ** 3
        crow = ablob([ex + 0.026, E[1], E[2] + 0.018], [0.013, 0.016, 0.02])
        ang = np.arctan2(p[:, 1] - E[1], x - ex - 0.008)
        h -= age * crow * 0.0010 * np.clip(np.sin(ang * 14 + big), 0, 1) ** 3
        h -= age * is_hand * 0.0004 * np.clip(noise3(p, 140, 17, 2), 0, 1)
        h += age * 0.0002 * noise3(p, 110, 18, 3)
    rough = 0.56 + 0.05 * m1 + 0.05 * m2
    oil = blob(nose, [0.012, 0.03, 0.03]) + blob([0, E[1] + 0.04, nose[2] + 0.02], [0.035, 0.02, 0.04])
    rough -= 0.10 * np.clip(oil, 0, 1) + 0.17 * lw + 0.12 * nails - 0.10 * age
    img = r.full(np.clip(col, 0, 1))
    # Hairs drawn as strokes.
    texel = np.stack(np.nonzero(r.hit), 1)
    ss = 2 if size <= 1024 else 1
    ink = Image.new("L", (size * ss, size * ss), 0)
    dr = ImageDraw.Draw(ink)
    tree = cKDTree(p[is_head])
    tpos = texel[is_head][:, ::-1]
    rng = np.random.default_rng(look.get("seed", 1))

    def stroke(pts, width, value):
        i = tree.query(pts)[1]
        t = (tpos[i] + 0.5) * ss
        if np.abs(np.diff(t, axis=0)).max() < size * 0.03 * ss:
            dr.line([tuple(a) for a in t], fill=int(value), width=width)

    front = lambda qx, qy: _front(hv, qx, qy)
    full = look.get("brow_full", 1.0)
    for sg in (-1, 1):
        for _ in range(int(400 * full)):
            a = rng.beta(1.25, 1.5)
            b = np.clip(rng.normal(0, 0.55), -1.25, 1.25)
            thick = 0.0050 * (1 - 0.65 * a) * smoothstep(-0.12, 0.10, a) * full ** 0.5
            bx = (0.010 + 0.043 * a) * s
            by = E[1] + look.get("brow_y", 0.0205) * s + 0.006 * np.sin(np.pi * min(a * 0.75 + 0.1, 1)) - 0.006 * a ** 2 + b * thick
            L = 0.0065 * (1 - 0.35 * a) * rng.uniform(0.7, 1.2)
            th = np.radians(62 - 58 * min(a * 1.5, 1) - 14 * b + rng.normal(0, 7))
            ts = np.linspace(0, 1, 4)
            px, py = bx + L * ts * np.cos(th), by + L * ts * np.sin(th) * 0.8
            stroke(front(sg * px, py), max(1, round(size * ss / 1500)), rng.uniform(95, 235))
        # A dark root line where the lashes grow.
    ed = np.asarray(ink.filter(ImageFilter.GaussianBlur(0.7 * size * ss / 2048)).resize((size, size), Image.LANCZOS), np.float32) / 255
    ed = np.clip(ed * 1.05, 0, 1)[..., None]
    img = img * (1 - ed * 0.9) + np.array(look["brow"]) * ed * 0.9
    H = r.full(h)
    mpt = 1 / (size * _density(solo, r))
    nm = r.normal_map(H, mpt)
    orm = np.stack([r.full(0.35 + 0.65 * ao), np.maximum(r.full(np.clip(rough, 0.2, 0.9)), 0.9 * ed[..., 0]), ed[..., 0]], -1)
    full_mesh = join([head, throat, hands[0], hands[1]])
    full_mesh.part[:] = 0
    full_mesh.uv2 = full_mesh.uv.copy()
    return full_mesh, to_srgb(img), nm, orm


def _density(m, r):
    """uv units per metre on the face, for turning heights into slopes."""
    a = m.uv[:, 1] - m.uv[:, 0]
    d = m.v[m.t[:, 1]] - m.v[m.t[:, 0]]
    return float(np.median(np.linalg.norm(a, axis=1) / np.maximum(np.linalg.norm(d, axis=1), 1e-6)))


def _front(hv, x, y):
    """Points of the face surface at x, y."""
    k = hv[(np.abs(hv[:, 0]) < 0.08) & (hv[:, 1] > y.min() - 0.02) & (hv[:, 1] < y.max() + 0.02)]
    k = k[k[:, 2] < k[:, 2].min() + 0.08]
    d = np.hypot(k[:, 0][None] - x[:, None], k[:, 1][None] - y[:, None])
    w = np.where(k[:, 2][None] < 9, 1 / (d + 5e-4) ** 3, 0)
    # Only the outermost sheet counts, not the eye sockets behind it.
    near = d < 0.006
    zmin = np.where(near, k[:, 2][None], 9).min(1, keepdims=True)
    w = np.where(near & (k[:, 2][None] < zmin + 0.006), w, 0)
    z = (w * k[:, 2][None]).sum(1) / np.maximum(w.sum(1), 1e-9)
    z = np.where(w.sum(1) > 0, z, k[:, 2].min())
    return np.stack([x, y, z], 1)
