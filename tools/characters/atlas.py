"""Texture atlas: packs charts, rasterises them and runs painters per texel."""
import numpy as np
from scipy import ndimage

import tailor as T


def pack(m, size, gutter=4, boost=None):
    """Arrange the metric uv2 charts of a mesh in the unit square; sets m.uv.
    boost: optional per-triangle texel density factor. Returns texels/metre."""
    lab = T.components(m, m.uv2)
    ids = np.unique(lab)
    boxes = []
    for k in ids:
        s = np.nonzero(lab == k)[0]
        uv = m.uv2[s].reshape(-1, 2)
        b = 1.0 if boost is None else float(boost[s].mean())
        lo, hi = uv.min(0), uv.max(0)
        boxes.append([s, lo, (hi - lo) * b, b])
    total = sum((b[2][0] + 1e-4) * (b[2][1] + 1e-4) for b in boxes)
    scale = size / np.sqrt(total) * 0.98
    order = sorted(range(len(boxes)), key=lambda i: -boxes[i][2][1])
    while True:
        # Skyline packing on a coarse grid keeps odd-sized charts tight.
        pos, ok = {}, True
        sky = np.zeros(size, int)
        for i in order:
            w = int(np.ceil(boxes[i][2][0] * scale)) + 2 * gutter
            h = int(np.ceil(boxes[i][2][1] * scale)) + 2 * gutter
            if w > size:
                ok = False
                break
            cand = np.arange(0, size - w + 1, 4)
            tops = np.array([sky[c:c + w].max() for c in cand])
            j = int(np.argmin(tops))
            if tops[j] + h > size:
                ok = False
                break
            pos[i] = (cand[j], tops[j])
            sky[cand[j]:cand[j] + w] = tops[j] + h
        if ok:
            break
        scale *= 0.97
    for i, (s, lo, _, b) in enumerate(boxes):
        p = np.array(pos[i]) + gutter
        m.uv[s] = ((m.uv2[s] - lo) * b * scale + p) / size
    return scale


class Raster:
    """Which triangle covers each texel, and where in it. Image rows run
    downwards with v, as in glTF."""

    def __init__(self, m, size, uv=None):
        self.m, self.size = m, size
        self.tri = np.full((size, size), -1, np.int32)
        self.bar = np.zeros((size, size, 3), np.float32)
        UV = (m.uv if uv is None else uv) * size - 0.5
        lo = np.floor(UV.min(1)).astype(int)
        hi = np.ceil(UV.max(1)).astype(int) + 1
        a, b, c = UV[:, 0], UV[:, 1], UV[:, 2]
        det = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])
        for i in np.nonzero(np.abs(det) > 1e-9)[0]:
            x0, y0 = max(lo[i, 0], 0), max(lo[i, 1], 0)
            x1, y1 = min(hi[i, 0], size), min(hi[i, 1], size)
            if x1 <= x0 or y1 <= y0:
                continue
            X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
            u = ((X - a[i, 0]) * (c[i, 1] - a[i, 1]) - (Y - a[i, 1]) * (c[i, 0] - a[i, 0])) / det[i]
            v = ((Y - a[i, 1]) * (b[i, 0] - a[i, 0]) - (X - a[i, 0]) * (b[i, 1] - a[i, 1])) / det[i]
            ok = (u >= -1e-4) & (v >= -1e-4) & (u + v <= 1 + 1e-4)
            yy, xx = Y[ok], X[ok]
            self.tri[yy, xx] = i
            self.bar[yy, xx] = np.stack([1 - u[ok] - v[ok], u[ok], v[ok]], 1)
        self.hit = self.tri >= 0
        # Every empty texel copies its nearest painted one.
        self.near = ndimage.distance_transform_edt(~self.hit, return_distances=False, return_indices=True)

    def at(self, vals):
        """Interpolate a per-vertex array at the covered texels."""
        t = self.tri[self.hit]
        return np.einsum("ik,ikd->id", self.bar[self.hit], vals[self.m.t[t]].reshape(len(t), 3, -1))

    def corner(self, vals):
        t = self.tri[self.hit]
        return np.einsum("ik,ikd->id", self.bar[self.hit], vals[t])

    def full(self, x):
        """Covered-texel values back to an image, bled into the gaps."""
        x = np.asarray(x, np.float32)
        out = np.zeros((self.size, self.size) + x.shape[1:], np.float32)
        out[self.hit] = x
        return out[tuple(self.near)]

    def normal_map(self, h, metres_per_texel, strength=1.0):
        """Tangent-space normals from a height image in metres. Differences
        across chart borders are ignored."""
        lab = np.where(self.hit, 1, 0)
        gx = np.zeros_like(h)
        gy = np.zeros_like(h)
        gx[:, 1:-1] = (h[:, 2:] - h[:, :-2]) / 2
        gy[1:-1] = (h[2:] - h[:-2]) / 2
        e = ndimage.binary_erosion(lab, iterations=1)
        gx, gy = gx * e / metres_per_texel * strength, gy * e / metres_per_texel * strength
        n = np.stack([-gx, gy, np.ones_like(h)], -1)  # +Y up in uv, OpenGL style
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        n = np.where(self.hit[..., None], n, [0, 0, 1])
        return n[tuple(self.near)] * 0.5 + 0.5


def occlusion(m, rays=48, reach=0.35, seed=0, extra=None):
    """Per-vertex ambient occlusion by ray casting against the whole figure."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    v, t = m.v, m.t
    bvh = BVHTree.FromPolygons(v.tolist(), t.tolist())
    n = m.normals()
    rng = np.random.default_rng(seed)
    d = rng.normal(size=(rays, 3))
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    out = np.ones(len(v))
    for i in range(len(v)):
        dirs = d + n[i] * 1.02
        o = Vector(v[i] + n[i] * 0.0015)
        s = 0.0
        for q in dirs:
            hit = bvh.ray_cast(o, Vector(q), reach)[3]
            if hit is not None:
                s += 1 - hit / reach
        out[i] = 1 - s / rays
    return m.smooth_field(out, 2)


def noise3(p, freq, seed=0, octaves=4, gain=0.5):
    """Cheap fractal value noise at points, about -1..1."""
    rng = np.random.default_rng(seed)
    tab = rng.uniform(-1, 1, (32, 32, 32)).astype(np.float32)
    out, amp, tot = np.zeros(len(p), np.float32), 1.0, 0.0
    for _ in range(octaves):
        q = np.asarray(p) * freq + rng.uniform(0, 32, 3)
        out += amp * ndimage.map_coordinates(tab, q.T % 32, order=1, mode="grid-wrap")
        tot += amp
        amp *= gain
        freq *= 2.03
    return out / tot * 1.6
