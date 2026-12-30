"""Small sewn-on things (buttons, discs, boxes) and the vertex colours every
piece carries."""
import numpy as np
from scipy.spatial import cKDTree

import rig
from mesh import clip, patch, grid, join
from tailor import sheet, weld


def rbox(size, w, n=5, sharp=5.0, taper=0.0):
    """Rounded box centred on the origin."""
    s = np.asarray(size, float) / 2
    k = np.linspace(-1, 1, n)
    k = np.sign(k) * np.abs(k) ** 0.8
    parts = []
    for ax in range(3):
        for sg in (-1, 1):
            a, b = np.meshgrid(k, k)
            p = np.zeros((n, n, 3))
            p[..., ax] = sg
            p[..., (ax + 1) % 3] = a
            p[..., (ax + 2) % 3] = b
            q = p / (np.abs(p) ** sharp).sum(-1, keepdims=True) ** (1 / sharp)
            q[..., [0, 2]] *= 1 - taper * q[..., 1:2]
            parts.append(sheet(q * s, np.repeat(w[None], n * n, 0).reshape(n, n, -1), flip=sg < 0))
    m = weld(join(parts))
    return m


def place(m, pos, R=None):
    if R is not None:
        m.v = m.v @ np.asarray(R).T
    m.v = m.v + pos
    return m


def lathe(profile, n, w, sx=1.0, sz=1.0):
    """Turned shape: profile (radius, y) from top to rim."""
    a = np.linspace(-np.pi, np.pi, n, endpoint=False)
    p = np.asarray(profile, float)
    G = np.stack([p[:, 0][:, None] * np.sin(a)[None] * sx, np.repeat(p[:, 1][:, None], n, 1),
                  -p[:, 0][:, None] * np.cos(a)[None] * sz], -1)
    return sheet(G, np.repeat(np.repeat(w[None, None], len(p), 0), n, 1), True)


def on_surface(src, x, y, front=True):
    """Point and normal on the front (or back) of a surface at x, y."""
    n = src.normals()
    s = (n[:, 2] < -0.2) if front else (n[:, 2] > 0.2)
    ix = np.nonzero(s)[0]
    d = np.hypot(src.v[ix, 0] - x, src.v[ix, 1] - y)
    k = ix[np.argsort(d)[:4]]
    w = 1 / (np.sort(d)[:4] + 1e-4)
    w /= w.sum()
    p = w @ src.v[k]
    nn = w @ n[k]
    return np.array([x, y, p[2]]), nn / np.linalg.norm(nn), (w @ src.w[k]).astype(np.float32)


def button(src, x, y, r=0.009, front=True, lift=0.002):
    p, n, w = on_surface(src, x, y, front)
    prof = [(0.0005, 0.0035), (r * 0.6, 0.0035), (r * 0.92, 0.0028), (r, 0.0012), (r, -0.004)]
    m = lathe(prof, 10, w)
    return place(m, p + n * lift, rig.rot_between(np.array([0, 1.0, 0]), n))


def band(src, dist, half, lift, thick=None):
    """A strap or belt: the strip of `src` where |dist| < half, raised."""
    return patch(src, half - np.abs(dist), lift, thick)


def tint(m, height=None, trim=None, dye=1.0):
    """Fill the vertex channels."""
    m.c[:, 0] = 1.0 if height is None else np.clip(height, 0, 1)
    m.c[:, 1] = 0.0 if trim is None else np.clip(trim, 0, 1)
    m.c[:, 2] = dye
    return m


def edge_distance(m, only=None):
    """Metres from each vertex to the nearest open edge."""
    e, _, _ = m.boundary()
    ends = np.unique(e)
    if only is not None:
        ends = ends[only(m.v[ends])]
    if len(ends) == 0:
        return np.full(len(m.v), 9.0)
    a, b = m.v[e[:, 0]], m.v[e[:, 1]]
    keep = np.isin(e[:, 0], ends) & np.isin(e[:, 1], ends)
    pts = np.vstack([a[keep] * (1 - s) + b[keep] * s for s in (0, 0.25, 0.5, 0.75, 1)])
    return cKDTree(pts).query(m.v)[0]
