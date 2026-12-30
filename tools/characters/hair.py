"""Hair as layered shells and cards, and things worn on the head."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import rig
import tailor as T
from atlas import noise3
from mesh import Mesh, clip, join
from tailor import smoothstep

HEAD = rig.one("Head")[0]


def sph(fig, p):
    """Azimuth (0 front, + to the right) and elevation about the head centre."""
    d = (p - fig.head_c) / fig.head_r
    return np.arctan2(d[:, 0], -d[:, 2]), np.arctan2(d[:, 1], np.hypot(d[:, 0], d[:, 2]))


def hairline(front=0.62, temple=0.50, side=0.05, ear=0.10, nape=-0.78):
    """Lowest elevation (radians) with hair, by azimuth."""
    xs = np.radians([0, 25, 42, 58, 72, 84, 100, 115, 140, 180])
    ys = np.array([front, front + 0.02, temple, side + 0.10, side - 0.22, ear, ear - 0.12, -0.35, nape, nape])
    return lambda a: np.interp(np.abs(a), xs, ys)


def scalp(fig, line, wobble=0.03):
    """Head surface above the hairline with a margin field in c[:,0]."""
    head, throat = fig.head_mesh()
    m = T.weld(join([head, throat]))
    a, e = sph(fig, m.v)
    r = np.linalg.norm((m.v - fig.head_c) / fig.head_r, axis=1)
    f = e - line(a) + wobble * noise3(m.v, 60, 3, 2)
    ear = (np.abs(m.v[:, 0]) > fig.head_r[0] * 0.93) & (m.v[:, 1] < fig.head_c[1] + 0.012) & (np.abs(m.v[:, 2] - fig.head_c[2] - 0.012) < 0.035)
    f = np.where((r < 0.72) | ear, -0.2, f)
    m = clip(m, f)
    lab = T.components(m)
    big = np.argmax(np.bincount(lab))
    m = m.keep(lab == big)
    a, e = sph(fig, m.v)
    m.c[:, 0] = np.clip((e - line(a)) / 0.35, 0, 1)
    m.w = np.repeat(HEAD[None], len(m.v), 0)
    return m


def strand_uv(fig, m, pole, across=9.0, along=2.2):
    """Texture coordinates that run from the crown (pole) to the tips."""
    pole = np.asarray(pole, float) / np.linalg.norm(pole)
    d = (m.v - fig.head_c) / fig.head_r
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    e1 = np.cross(pole, [1.0, 0.02, 0.03])
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(pole, e1)
    ang = np.arctan2(d @ e2, d @ e1) / (2 * np.pi)
    dist = np.arccos(np.clip(d @ pole, -1, 1)) / np.pi
    A = ang[m.t]
    A = np.where(A - A[:, :1] > 0.5, A - 1, np.where(A - A[:, :1] < -0.5, A + 1, A))
    m.uv = np.stack([A * across, dist[m.t] * along * 0.5], -1)
    m.uv2 = m.uv.copy()
    return m


def shells(fig, line, thick, pole=(0, 0.75, 0.65), layers=3, lump=0.003, across=9.0, flat=None, seed=1, smooth=4):
    """Close-lying hair: a solid base and thinning layers above it. thick(a, e)
    gives the full depth in metres."""
    base = scalp(fig, line)
    a, e = sph(fig, base.v)
    out = []
    n = base.normals()
    d = (base.v - fig.head_c) / fig.head_r
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    n = 0.5 * n + 0.5 * d
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    T_ = thick(a, e) if callable(thick) else np.full(len(base.v), thick)
    root = smoothstep(0, 0.6, base.c[:, 0])
    lumps = lump * noise3(base.v, 28, seed, 2)
    for k in range(layers):
        f = (k + 1) / layers
        m = base.copy()
        m.v = m.v + n * (0.0012 + (T_ * f + lumps * f) * (0.12 + 0.88 * root))[:, None]
        m.smooth(smooth, 0.5, mask=root)
        m.c[:, 1] = f  # layer height for shading and density
        m.c[:, 2] = 0.0
        strand_uv(fig, m, pole, across)
        out.append(m)
    return join(out)


def curls(fig, line, thick, count, size=0.034, seed=2, spread=0.55):
    """Cards of curled clumps standing out of the scalp."""
    rng = np.random.default_rng(seed)
    base = scalp(fig, line)
    p = base.v[base.t]
    area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)
    pick = rng.choice(len(area), count, p=area / area.sum())
    b = rng.dirichlet([1, 1, 1], count)
    o = (p[pick] * b[..., None]).sum(1)
    a, e = sph(fig, o)
    d = (o - fig.head_c) / fig.head_r
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    tk = thick(a, e) if callable(thick) else np.full(count, thick)
    rim_ = np.clip((e - line(a)) / 0.4, 0, 1)
    V, F, UV, C, Nn = [], [], [], [], []
    for i in range(count):
        out = d[i] + spread * rng.normal(0, 1, 3) * 0.6 + np.array([0, -0.15, 0])
        out /= np.linalg.norm(out)
        side = np.cross(out, rng.normal(size=3))
        side /= np.linalg.norm(side)
        L = tk[i] * (0.45 + 0.55 * rim_[i]) * rng.uniform(0.85, 1.2) + 0.006
        w = size * rng.uniform(0.7, 1.15) * (0.55 + 0.45 * rim_[i]) * 0.5
        bend = np.cross(side, out) * rng.uniform(-0.5, 0.5) * L
        root = o[i] + d[i] * 0.001 - out * 0.004
        k = len(V)
        tile = rng.integers(0, 4)
        flip = rng.random() < 0.5
        for j, t in enumerate((0, 0.55, 1.0)):
            c = root + out * L * t + bend * t * t
            for s in (-1, 1):
                V.append(c + side * s * w * (0.75 + 0.35 * t))
                u = 0.5 + 0.5 * (s if flip else -s) * 0.98
                UV.append([(tile + u) / 4, 0.995 - 0.47 * t])
                q = 0.75 * d[i] + 0.35 * out + 0.25 * s * side
                Nn.append(q / np.linalg.norm(q))
                C.append([0.35 + 0.65 * rim_[i], 0.3 + 0.7 * t, 1.0, 1])
        for j in range(2):
            q = k + 2 * j
            F += [[q, q + 1, q + 3], [q, q + 3, q + 2]]
    V, F, UV = np.array(V), np.array(F), np.array(UV)
    m = Mesh(V, F, np.repeat(HEAD[None], len(V), 0), UV[F], UV[F], np.array(C), n=np.array(Nn))
    return m


def bun(fig, pos, r, pole=(0, 0, 1)):
    """A coiled bun with strands wound round it."""
    n, k = 16, 11
    th = np.linspace(0.02, np.pi - 0.02, k)
    ph = np.linspace(0, 2 * np.pi, n, endpoint=False)
    G = np.stack([np.sin(th)[:, None] * np.cos(ph), np.sin(th)[:, None] * np.sin(ph), np.repeat(np.cos(th)[:, None], n, 1)], -1)
    wob = 1 + 0.06 * np.sin(3 * ph[None] + 5 * th[:, None])
    G = G * wob[..., None] * np.array([r, r * 0.92, r * 0.72]) + pos
    m = T.sheet(G, np.broadcast_to(HEAD, (k, n, rig.NB)), True, flip=True)
    U, V = np.meshgrid(np.arange(n + 1) / n * 1.5, th / np.pi * 5)
    j = np.arange(n)
    uv = np.stack([V, U + V * 0.12], -1) * [1.0, 0.33]
    q = np.stack([uv[:-1][:, j], uv[:-1][:, j + 1], uv[1:][:, j + 1], uv[1:][:, j]], 2).reshape(-1, 4, 2)[:, ::-1]
    m.uv = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    m.uv2 = m.uv.copy()
    m.c[:] = [1, 0.9, 0, 1]
    return m


def lashes(fig):
    """The helper lash strips, trimmed to a neat width."""
    import mh_data as mh
    from mesh import from_quads
    b = mh.base()
    f = b.group_faces("helper-l-eyelashes-1", "helper-r-eyelashes-1", "helper-l-eyelashes-2", "helper-r-eyelashes-2")
    uv = b.vt[b.fuv[f]].copy()
    m = from_quads(fig.v, b.faces[f], fig.W, uv)
    lab = T.components(m)
    for k in np.unique(lab):
        s = lab == k
        q = m.uv[s].reshape(-1, 2)
        lo, hi = q.min(0), q.max(0)
        m.uv[s] = (m.uv[s] - lo) / (hi - lo)
    m.uv2 = m.uv.copy()
    m.c[:] = [1, 1, 0.5, 1]
    return m


def texture(path, seed=4):
    """Shared sheet, 1024 square: top half tiling strands (r brightness, g
    height threshold), bottom half four curl clumps with alpha."""
    rng = np.random.default_rng(seed)
    S = 1024
    # Strands: long thin vertical streaks, periodic in x.
    im = Image.new("L", (S, S // 2), 128)
    for width, count, lo, hi in ((7, 260, 70, 150), (4, 700, 50, 200), (2, 1900, 40, 245)):
        d = ImageDraw.Draw(im)
        for _ in range(count):
            x, y = rng.uniform(0, S), rng.uniform(-200, S // 2)
            L = rng.uniform(150, 480)
            ph, am = rng.uniform(0, 6.28), rng.uniform(1, 6)
            pts = [(x + am * np.sin(ph + t * 3), y + L * t) for t in np.linspace(0, 1, 9)]
            v = int(rng.uniform(lo, hi))
            for sx in (-S, 0, S):
                for sy in (-S // 2, 0):
                    d.line([(a + sx, b + sy) for a, b in pts], fill=v, width=width)
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    top = np.asarray(im, float)
    al = np.asarray(Image.fromarray(top.astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)), float)
    rank = al.reshape(-1).argsort().argsort().reshape(al.shape) / al.size * 255
    out = np.zeros((S, S, 4), np.uint8)
    out[:S // 2, :, 0] = top
    out[:S // 2, :, 3] = np.clip(rank, 1, 255)
    # Curls: coils that wander outward from the root (bottom edge).
    K = 2
    for tile in range(4):
        L = Image.new("L", (256 * K, 512 * K), 0)
        A = Image.new("L", (256 * K, 512 * K), 0)
        dl, da = ImageDraw.Draw(L), ImageDraw.Draw(A)
        for k in range(64):
            x0 = rng.normal(128, 40)
            x1 = np.clip(x0 + rng.normal(0, 46), 30, 226)
            r = rng.uniform(9, 24)
            turns = rng.uniform(4, 8)
            ph = rng.uniform(0, 6.28)
            t = np.linspace(0, 1, 150)
            top_y = rng.uniform(25, 230)
            yy = 508 - (508 - top_y) * t
            cx = x0 + (x1 - x0) * t + 9 * np.sin(5 * t + ph)
            grow = 0.35 + 0.65 * t
            px = cx + r * grow * np.cos(2 * np.pi * turns * t + ph)
            py = yy + r * 0.75 * grow * np.sin(2 * np.pi * turns * t + ph)
            base = rng.uniform(70, 170)
            for i in range(len(t) - 1):
                sh = base + 65 * np.cos(2 * np.pi * turns * t[i] + ph + 0.8)
                q = [(px[i] * K, py[i] * K), (px[i + 1] * K, py[i + 1] * K)]
                w = int(round((3.6 - 1.6 * t[i]) * K))
                dl.line(q, fill=int(np.clip(sh, 20, 255)), width=w)
                da.line(q, fill=255, width=w)
        l = np.asarray(L.filter(ImageFilter.GaussianBlur(3 * K)).resize((256, 512)), float)
        aa = np.asarray(A.filter(ImageFilter.GaussianBlur(3 * K)).resize((256, 512)), float)
        crisp = np.asarray(L.resize((256, 512), Image.LANCZOS), float)
        a = np.asarray(A.resize((256, 512), Image.LANCZOS), float)
        fill = l / np.maximum(aa, 1) * 255
        c = np.where(a > 128, crisp, fill)
        out[512:, tile * 256:(tile + 1) * 256, 0] = np.clip(c, 0, 255)
        out[512:, tile * 256:(tile + 1) * 256, 3] = a
    out[..., 1] = out[..., 0]
    out[..., 2] = out[..., 0]
    Image.fromarray(out).save(path, lossless=False, quality=88, method=6, exact=True)


# --- headwear -------------------------------------------------------------------
def head_ring(fig, y, extra=0.0):
    """Half width, half depth and centre z of the head (with hair) at height y."""
    v = fig.v[:13380]
    k = v[(np.abs(v[:, 1] - y) < 0.012) & (np.abs(v[:, 0]) < 0.1)]
    ears = (np.abs(k[:, 2] - fig.head_c[2] - 0.012) < 0.035) & (k[:, 1] < fig.head_c[1] + 0.012)
    k = k[~ears] if (~ears).sum() > 20 else k
    return np.abs(k[:, 0]).max() + extra, 0.5 * np.ptp(k[:, 2]) + extra, 0.5 * (k[:, 2].min() + k[:, 2].max())


def headscarf(fig, seed=1, thick=0.011, ears=True):
    """Square of cloth tied at the nape: smooth over the crown, gathered to a knot."""
    line = lambda a: np.interp(np.abs(a), np.radians([0, 30, 60, 85, 110, 140, 180]), [0.60, 0.52, 0.12, -0.36, -0.62, -0.74, -0.78])
    head, throat = fig.head_mesh()
    m = T.weld(join([head, throat]))
    r = np.linalg.norm((m.v - fig.head_c) / fig.head_r, axis=1)
    a, e = sph(fig, m.v)
    # Drape a ball-shaped sheet, then pull it on to the skull.
    na, ne = 56, 26
    az = np.linspace(-np.pi, np.pi, na, endpoint=False)
    lo = line(az)
    keep = r > 0.8
    pts, rad = m.v[keep], r[keep]
    from scipy.spatial import cKDTree
    dirs = (pts - fig.head_c) / fig.head_r
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    tr = cKDTree(dirs)
    G = np.zeros((ne, na, 3))
    R = np.zeros((ne, na))
    for i, t in enumerate(np.linspace(0, 1, ne)):
        el = np.pi / 2 - 0.02 + (lo - np.pi / 2 + 0.02) * t
        d = np.stack([np.cos(el) * np.sin(az), np.sin(el), -np.cos(el) * np.cos(az)], 1)
        dd, ii = tr.query(d, k=6)
        R[i] = rad[ii].max(1)
        G[i] = d
    from scipy import ndimage
    R = ndimage.maximum_filter(R, (3, 5), mode=("nearest", "wrap"))
    R = ndimage.gaussian_filter(R, (1.2, 1.6), mode=("nearest", "wrap"))
    t = np.linspace(0, 1, ne)[:, None]
    back = smoothstep(1.2, 2.9, np.abs(az))[None]
    fold = np.cos(az * 13 + 1.5 * np.sin(3 * az)) * back * smoothstep(0.3, 0.9, t) * 0.0035
    P = fig.head_c + G * (R[..., None] * fig.head_r + (thick * (1 - 0.35 * t) + fold)[..., None])
    w = np.broadcast_to(HEAD, (ne, na, rig.NB)).copy()
    low = smoothstep(fig.neck_y + 0.045, fig.neck_y + 0.005, P[..., 1])[..., None]
    w = (w * (1 - low * 0.4) + low * 0.4 * rig.one("Neck")[0]).astype(np.float32)
    cap = T.sheet(P, w, True)
    k = P[-1, 0] + np.array([0, 0.012, 0.010])
    w0 = w[-1, 0]
    knot = T.place(T.rbox((0.040, 0.030, 0.026), w0, 5, 2.6), k)
    out = [cap, knot]
    rng = np.random.default_rng(seed)
    for sg in (-1, 1):  # two loose corners
        n = 9
        s = np.linspace(0, 1, n)
        c = k + np.stack([sg * (0.012 + 0.035 * s), -0.105 * s, 0.012 + 0.012 * np.sin(2.5 * s)], 1)
        u = np.linspace(-1, 1, 7)
        hw = 0.010 + 0.024 * np.sin(np.minimum(s * 1.5, 1) * np.pi / 2) * (1 - 0.75 * smoothstep(0.65, 1, s))
        Q = c[:, None] + np.stack([hw[:, None] * u * 0.95, np.zeros((n, 7)), 0.004 * np.cos(u * 5 + rng.uniform(0, 6))[None] * np.ones((n, 1))], -1)
        out.append(T.sheet(Q, np.broadcast_to(w0, (n, 7, rig.NB)).copy(), flip=True))
    return out


def flat_cap(fig):
    """Eight-piece cap with a short peak."""
    y0 = fig.eye[1] + 0.043 * fig.scale
    rx, rz, zc = head_ring(fig, y0 + 0.012, 0.010)
    H = fig.crown - y0
    prof = [(0.005, H + 0.020), (0.35, H + 0.019), (0.75, H + 0.010), (1.06, H - 0.012), (1.17, H - 0.034), (1.14, H - 0.052), (1.03, 0.026), (1.0, 0.022), (1.0, 0.0), (0.97, -0.002), (0.94, 0.02)]
    m = T.lathe([(max(r, 0.03), y) for r, y in prof], 40, HEAD, rx, rz)
    up = smoothstep(0.02, 0.05, m.v[:, 1])
    f = smoothstep(rz * 0.2, -rz, m.v[:, 2])
    m.v[:, 2] -= up * 0.012
    m.v[:, 1] -= up * f * 0.022  # the crown leans on the peak
    ang = np.arctan2(m.v[:, 0], -m.v[:, 2])
    m.v += up[:, None] * 0.0022 * np.cos(8 * ang)[:, None] * np.array([1, 1, 1])
    m.v = m.v @ rig.rx(-5).T + [0, y0, zc]
    a = np.linspace(-1.05, 1.05, 21)
    s = np.linspace(0, 1, 6)
    G = np.zeros((2 * len(s), len(a), 3))
    for i, t in enumerate(np.r_[s, s[::-1]]):
        ext = 0.045 * t * np.cos(a * 1.42) ** 0.8 if t > 0 else 0 * a
        under = -0.0035 if i >= len(s) else 0
        G[i] = np.stack([(rx + ext * 0.4) * np.sin(a), 0.006 - 0.014 * t ** 1.3 - 0.018 * t * np.sin(a) ** 2 + under, -(rz + ext) * np.cos(a)], 1)
    peak = T.sheet(G, np.broadcast_to(HEAD, G.shape[:2] + (rig.NB,)).copy())
    peak.v = peak.v @ rig.rx(-5).T + [0, y0, zc]
    return [m, peak]


def judge_cap(fig):
    """Stiff four-cornered cap and its band."""
    y0 = fig.eye[1] + 0.047 * fig.scale
    rx, rz, zc = head_ring(fig, y0 + 0.012, 0.009)
    n = 48
    a = np.linspace(-np.pi, np.pi, n, endpoint=False)
    sq = 1 + 0.17 * np.abs(np.cos(2 * a + np.pi / 2)) ** 1.6
    rows = [(0.03, 0.098, 0), (0.5, 0.100, 0.5), (0.98, 0.104, 1), (1.10, 0.102, 1), (1.12, 0.092, 1), (1.04, 0.05, 0.45), (1.0, 0.03, 0.05), (1.0, 0.0, 0), (0.97, -0.002, 0), (0.95, 0.02, 0)]
    G = np.stack([np.stack([rx * r * (1 + (sq - 1) * k) * np.sin(a), np.full(n, y), -rz * r * (1 + (sq - 1) * k) * np.cos(a)], 1) for r, y, k in rows])
    m = T.sheet(G, np.broadcast_to(HEAD, G.shape[:2] + (rig.NB,)).copy(), True)
    band = T.lathe([(1.0, 0.033), (1.05, 0.031), (1.05, 0.002), (1.0, 0.000)], n, HEAD, rx, rz)
    tuft = T.lathe([(0.001, 0.016), (0.009, 0.013), (0.012, 0.006), (0.008, 0.0)], 12, HEAD)
    T.place(tuft, np.array([0, 0.098, 0]))
    out = [m, band, tuft]
    for q in out:
        q.v = q.v @ rig.rx(-4).T + [0, y0, zc]
    return out


def helmet(fig, brow=0.030):
    """Brass bell helmet: brim just above the brows, comb button, chin strap."""
    y0 = fig.eye[1] + brow * fig.scale
    rx, rz, zc = head_ring(fig, y0 + 0.02, 0.011)
    H = fig.crown - y0 + 0.028
    t = np.linspace(0, 1, 12)
    prof = [(0.004, H)] + [(np.sin(x * np.pi / 2) ** 0.92, H * np.cos(x * np.pi / 2) ** 0.80) for x in t[1:-1]]
    prof = [(p[0] if p[0] > 0.01 else 0.02, p[1]) for p in prof]
    prof += [(1.0, 0.012), (1.05, 0.004), (1.17, -0.004), (1.29, -0.013), (1.335, -0.014), (1.34, -0.018), (1.31, -0.0185), (1.15, -0.010), (0.99, -0.004), (0.96, 0.02), (0.9, 0.05)]
    m = T.lathe(prof, 40, HEAD, rx, rz)
    m.v = m.v @ rig.rx(-3).T + np.array([0, y0, zc])
    knob = T.lathe([(0.0008, 0.018), (0.006, 0.016), (0.009, 0.010), (0.007, 0.004), (0.012, 0.001), (0.014, -0.004)], 12, HEAD)
    T.place(knob, np.array([0, y0 + H, zc]) + np.array([0, -0.001, 0]))
    # Band riveted round the base of the bowl.
    band = T.lathe([(0.99, 0.033), (1.052, 0.030), (1.058, 0.011), (1.02, 0.006)], 40, HEAD, rx, rz)
    band.v = band.v @ rig.rx(-3).T + np.array([0, y0, zc])
    return m, knob, band, strap(fig, y0 + 0.004)


def strap(fig, top):
    """Leather chin strap lying on the cheeks and under the chin."""
    head, throat = fig.head_mesh()
    m = T.weld(join([head, throat]))
    a = np.array([0.0, fig.chin[1] - 0.004, fig.chin[2] + 0.024])
    b = np.array([0.0, top, fig.head_c[2] - 0.026])
    n = np.cross(b - a, [1.0, 0, 0])
    n /= np.linalg.norm(n)
    mid = 0.5 * (a + b)
    P, ang, R = T.ring(m, mid, n, 72)
    # Keep the outside of the face only, then let the strap bridge hollows.
    for _ in range(3):
        R = np.maximum(R, 0.5 * (np.roll(R, 1) + np.roll(R, -1)))
    e1 = np.array([1.0, 0, 0])
    e2 = np.cross(e1, n)
    e2 = -e2 if e2[2] > 0 else e2
    Q = mid + (R + 0.0022)[:, None] * (np.sin(ang)[:, None] * e1 + np.cos(ang)[:, None] * e2)
    order = np.argsort((ang + 2 * np.pi) % (2 * np.pi))
    Q = Q[order]
    keep = Q[:, 1] < top + 0.012
    # Walk from one temple under the chin to the other.
    i = np.nonzero(keep)[0]
    gap = np.nonzero(np.diff(i) > 1)[0]
    if len(gap):
        i = np.r_[i[gap[0] + 1:], i[:gap[0] + 1]]
    Q = Q[i]
    out = Q - mid
    from mesh import tube
    jaw = smoothstep(fig.chin[1] + 0.03, fig.chin[1], Q[:, 1])
    w = (1 - jaw)[:, None] * HEAD + jaw[:, None] * (0.4 * HEAD + 0.6 * rig.one("Jaw")[0])
    s = tube(Q, 0.0056, w, 6, True, 1.0, 0.32, up=n)
    s.uv2 = s.uv * [0.03, 1]
    del out
    return s
