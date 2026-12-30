"""Tileable noise and height helpers for the city textures."""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree


def norm(a, lo=0.5, hi=99.5):
    p, q = np.percentile(a, [lo, hi])
    return np.clip((a - p) / (q - p + 1e-9), 0, 1).astype(np.float32)


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def fbm(n, cell, seed, octaves=5, gain=0.55, aspect=(1.0, 1.0)):
    """Wrapping noise; `cell` is the largest feature as a fraction of the tile."""
    rng = np.random.default_rng(seed)
    out = np.zeros((n, n), np.float32)
    amp = 1.0
    for o in range(octaves):
        s = cell * n / (2.0 ** o) * 0.4
        if s < 0.35:
            break
        g = gaussian_filter(rng.standard_normal((n, n)).astype(np.float32),
                            (s * aspect[0], s * aspect[1]), mode="wrap")
        out += amp * g / (g.std() + 1e-9)
        amp *= gain
    return norm(out)


def grid(n):
    v, u = np.mgrid[0:n, 0:n].astype(np.float32) / n
    return u, v


def cells(n, count, seed, jitter=1.0, warp=0.0, rows=None):
    """Voronoi: returns F1, F2-F1 and cell id. rows=(ny,nx) gives a jittered brick grid."""
    rng = np.random.default_rng(seed)
    if rows:
        ny, nx = rows
        pts = [((x + (0.5 if y % 2 else 0) + 0.5 + rng.uniform(-.5, .5) * jitter * .5) / nx % 1,
                (y + 0.5 + rng.uniform(-.5, .5) * jitter * .5) / ny % 1)
               for y in range(ny) for x in range(nx)]
        pts = np.array(pts)
    else:
        pts = rng.random((count, 2))
    u, v = grid(n)
    if warp:
        u = (u + warp * (fbm(n, .2, seed + 7) - .5)) % 1
        v = (v + warp * (fbm(n, .2, seed + 8) - .5)) % 1
    d, i = cKDTree(pts, boxsize=1.0).query(np.stack([u.ravel(), v.ravel()], 1) % 1.0, k=2, workers=-1)
    return (d[:, 0].reshape(n, n).astype(np.float32),
            (d[:, 1] - d[:, 0]).reshape(n, n).astype(np.float32), i[:, 0].reshape(n, n))


def normal(h, strength):
    """Height (0..1) to tangent normal, OpenGL green-up with image rows running down."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    z = np.ones_like(h)
    l = np.sqrt(dx * dx + dy * dy + 1)
    return np.stack([-dx / l, dy / l, z / l], -1)


def cavity(h, r=6):
    """Cheap ambient occlusion: how far a point sits below its surroundings."""
    a = 0
    for s in (r * .5, r, r * 2.5):
        a = a + np.clip(gaussian_filter(h, s, mode="wrap") - h, 0, 1)
    return np.clip(1 - a * 1.6, 0, 1)


def ramp(t, stops):
    """Colour ramp through sRGB hex stops [(pos, 'rrggbb'), ...]."""
    xs = [s[0] for s in stops]
    cs = np.array([[int(s[1][i:i + 2], 16) / 255 for i in (0, 2, 4)] for s in stops])
    return np.stack([np.interp(t, xs, cs[:, k]) for k in range(3)], -1).astype(np.float32)


def bricks(n, ny, nx, gap, seed, wobble=0.004, offset=0.5, stagger=None):
    """Running bond. Returns distance into the brick (in v units), and per-brick random ids."""
    u, v = grid(n)
    u = u + wobble * (fbm(n, .15, seed + 1) - .5) * 2
    v = v + wobble * (fbm(n, .15, seed + 2) - .5) * 2
    row = np.floor(v * ny).astype(int)
    rng = np.random.default_rng(seed)
    off = (row % 2) * offset
    if stagger is not None:
        off = off + stagger[row % ny]
    x = u * nx + off
    col = np.floor(x).astype(int)
    fx, fy = x - col, v * ny - row
    dx = np.minimum(fx, 1 - fx) / nx
    dy = np.minimum(fy, 1 - fy) / ny
    r = rng.random((ny, nx, 4)).astype(np.float32)
    ids = r[row % ny, col % nx]
    d = np.minimum(dx, dy) - gap
    return d, ids, fx, fy


def shift(img, dx, dy):
    return map_coordinates(img, [dy, dx], order=1, mode="wrap")
