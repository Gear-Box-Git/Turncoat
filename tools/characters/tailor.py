"""Garment construction. Every function returns a welded high-resolution Mesh
whose uv2 is in metres (the weave and dye pattern run along it) and whose vertex
colour holds: r height above the hem (0..1 over the garment), g closeness to a
trimmed edge, b dyeable, a unused."""
import numpy as np
from scipy.spatial import ConvexHull, cKDTree

import rig
from mesh import Mesh, clip, from_quads, grid, join, patch, rim, tube

I = rig.INDEX


def smoothstep(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def borrow(points, src, k=6):
    """Bone weights for new points from the nearest part of another surface."""
    d, i = cKDTree(src.v).query(points, k=k)
    w = 1 / np.maximum(d, 1e-4) ** 2
    out = np.einsum("nk,nkb->nb", w, src.w[i])
    return out / out.sum(1, keepdims=True)


def ring(m, origin, normal, n, start=0.0):
    """Outline of a surface where a plane cuts it: n points at even angles about
    the origin (0 is the front, -Z; positive to +X)."""
    normal = np.asarray(normal, float) / np.linalg.norm(normal)
    h = (m.v - origin) @ normal
    s = h[m.t]
    hit = (s.min(1) < 0) & (s.max(1) >= 0)
    seg = []
    for tri, q in zip(m.t[hit], s[hit]):
        p = [m.v[tri[a]] + q[a] / (q[a] - q[b]) * (m.v[tri[b]] - m.v[tri[a]])
             for a, b in ((0, 1), (1, 2), (2, 0)) if (q[a] < 0) != (q[b] < 0)]
        if len(p) == 2:
            seg.append(p)
    seg = np.array(seg)
    e1 = np.array([1.0, 0, 0])
    e2 = np.cross(e1, normal)
    e2 = -e2 if e2[2] > 0 else e2  # points to the front
    d = np.concatenate([seg[:, 0] * (1 - t) + seg[:, 1] * t for t in np.linspace(0, 1, 7)]) - origin
    a = np.arctan2(d @ e1, d @ e2)
    r = np.hypot(d @ e1, d @ e2)
    want = start + np.arange(n) * 2 * np.pi / n
    want = (want + np.pi) % (2 * np.pi) - np.pi
    R = np.zeros(n)
    w = np.pi / n * 1.3
    for i, x in enumerate(want):
        dd = np.abs((a - x + np.pi) % (2 * np.pi) - np.pi)
        near = dd < max(w, np.sort(dd)[3])
        R[i] = r[near].max()
    R = (np.roll(R, 1) + 2 * R + np.roll(R, -1)) / 4
    return origin + R[:, None] * (np.sin(want)[:, None] * e1 + np.cos(want)[:, None] * e2), want, R


def arclen(P, axis):
    d = np.linalg.norm(np.diff(P, axis=axis), axis=-1)
    z = np.zeros_like(np.take(d, [0], axis))
    return np.concatenate([z, np.cumsum(d, axis)], axis)


def sheet(P, w, closed=False, flip=False):
    """Grid with uv2 in metres: columns keep true width at mid height."""
    nv, nu = P.shape[:2]
    Q = np.concatenate([P, P[:, :1]], 1) if closed else P
    U = arclen(Q, 1).mean(0)
    V = arclen(P, 0).mean(1)
    uv = np.stack(np.meshgrid(U - U.mean(), V[-1] - V), -1)
    m = grid(P, closed, w, uv, flip)
    m.uv2 = m.uv.copy()
    return m


# --- upper body -------------------------------------------------------------
def top(fig, ease=0.012, sleeve_ease=0.01, cuff_ease=0.014, bottom=None, sleeve_end=1.93, smooth=14, layer=None):
    """Bodice with sleeves, closed up to the neck. `ease` is slack in metres."""
    m = (layer or fig.layer(1, smooth)).copy()
    bottom = fig.waist_y - 0.03 if bottom is None else bottom
    arm = fig.arm_w(m, "Left") + fig.arm_w(m, "Right")
    sL, sR = fig.arm_s(m.v, "Left"), fig.arm_s(m.v, "Right")
    s = np.where(m.v[:, 0] < 0, sL, sR)
    f = np.where(arm > 0.5, (sleeve_end - s) * 0.25, m.v[:, 1] - bottom)
    m = clip(m, f)
    arm = np.clip(fig.arm_w(m, "Left") + fig.arm_w(m, "Right"), 0, 1)
    s = np.where(m.v[:, 0] < 0, fig.arm_s(m.v, "Left"), fig.arm_s(m.v, "Right"))
    gap = ease * (1 - arm) + arm * (sleeve_ease + (cuff_ease - sleeve_ease) * np.clip(s - 0.3, 0, 1.7) / 1.7)
    neck = m.v[:, 1] > fig.neck_y - 0.02
    gap = np.where(neck, 0.006, gap)
    gap = m.smooth_field(gap, 6)
    fig.clear(m, gap)
    m.v += m.normals() * 0.001
    # Cloth bridges the hollows of the chest and back instead of following them.
    m.smooth(3, 0.5, mask=1 - arm)
    fig.clear(m, gap * 0.8, 2)
    hang(fig, m, 1 - arm)
    return m


def hang(fig, m, w):
    """Let the front of a bodice hang from its fullest point to the waist and
    span the middle, as cloth does, instead of clinging to the body."""
    from scipy.ndimage import gaussian_filter, map_coordinates
    x0, x1 = 0.15 * fig.scale, 0.01
    y0, y1 = fig.waist_y - 0.02, fig.neck_y - 0.07 * fig.scale
    k = (m.v[:, 2] < fig.j("Spine1")[2]) & (np.abs(m.v[:, 0]) < x0 + 0.03) & (w > 0.4)
    xs, ys = np.arange(-x0, x0 + x1, x1), np.arange(y0, y1 + x1, x1)
    gx, gy = np.meshgrid(xs, ys, indexing="ij")
    d, i = cKDTree(m.v[k][:, :2]).query(np.c_[gx.ravel(), gy.ravel()], k=4)
    q = 1 / (d + 1e-3)
    h = ((-m.v[k][i, 2] * q).sum(1) / q.sum(1)).reshape(gx.shape)
    e = h.copy()
    for _ in range(2):
        e = np.array([_envelope(ys, r) for r in e])
        e = np.array([_envelope(xs, r) for r in e.T]).T
    push = gaussian_filter(e - h, 1.5)
    at = [(m.v[:, 0] + x0) / x1, (m.v[:, 1] - y0) / x1]
    p = map_coordinates(push, at, order=1, mode="nearest")
    edge = smoothstep(x0 - 0.01, x0 - 0.06, np.abs(m.v[:, 0])) * smoothstep(0.35, 0.7, -m.normals()[:, 2]) * smoothstep(y1 + 0.03, y1 - 0.02, m.v[:, 1]) * smoothstep(y0 - 0.04, y0 + 0.02, m.v[:, 1])
    front = smoothstep(fig.j("Spine1")[2], fig.j("Spine1")[2] - 0.05, m.v[:, 2])
    k = m.smooth_field(edge * front * np.clip(w, 0, 1), 6)
    m.v[:, 2] -= np.clip(p, 0, 0.06) * k
    m.smooth(14, 0.5, mask=np.clip(k, 0, 1))


def _envelope(x, y):
    """Smallest concave curve over the samples."""
    keep = []
    for i in range(len(x)):
        while len(keep) > 1 and (y[keep[-1]] - y[keep[-2]]) * (x[i] - x[keep[-2]]) <= (y[i] - y[keep[-2]]) * (x[keep[-1]] - x[keep[-2]]):
            keep.pop()
        keep.append(i)
    return np.interp(x, x[keep], y[keep])


def neckline(fig, m, drop=0.0, slope=0.35, dy=0.0):
    """Trim the neck: the edge falls towards the front."""
    n = fig.j("Neck")
    f = (n[1] + dy + slope * (m.v[:, 2] - n[2]) - drop * smoothstep(0.0, -0.09, m.v[:, 2])) - m.v[:, 1]
    # Only round the neck: high shoulders must not be sliced open.
    return clip(m, f + 4 * np.maximum(0, np.abs(m.v[:, 0]) - 0.088 * fig.scale))


def open_front(fig, m, gap):
    """Cut the front open; gap(y) is the half width."""
    zc = fig.j("Spine1")[2] - 0.02
    return clip(m, np.abs(m.v[:, 0]) - gap(m.v[:, 1]) + 8 * np.maximum(0, m.v[:, 2] - zc))


def seams(fig, m):
    """Split a bodice along tailor's seams (sides, shoulders, armholes, sleeve
    halves) into flat-ish pieces."""
    out = []
    zs = 0.5 * (fig.j("LeftArm")[2] + fig.j("Hips")[2])
    rest = m
    for side, sg in (("Left", -1), ("Right", 1)):
        a, b, c = fig.j(side + "Arm"), fig.j(side + "ForeArm"), fig.j(side + "Hand")
        nrm = np.array([sg * 0.97, -0.24, 0.0])
        f = lambda x: (x.v - a - np.array([-sg * 0.004, 0, 0])) @ nrm
        sl = clip(rest, f(rest))
        rest = clip(rest, -f(rest))
        pn = np.cross(b - a, c - b)
        pn /= np.linalg.norm(pn)
        out += [clip(sl, (sl.v - b) @ pn), clip(sl, -(sl.v - b) @ pn)]
    out += [clip(rest, rest.v[:, 2] - zs), clip(rest, zs - rest.v[:, 2])]
    return [o for o in out if len(o.t)]


def leg_seams(fig, m):
    out = []
    for side, sg in (("Left", -1), ("Right", 1)):
        half = clip(m, sg * m.v[:, 0])
        y = np.array([fig.j(side + b)[1] for b in ("Foot", "Leg", "UpLeg")])
        z = np.array([fig.j(side + b)[2] for b in ("Foot", "Leg", "UpLeg")])
        g = lambda q: q.v[:, 2] - np.interp(q.v[:, 1], y, z)
        out += [clip(half, g(half)), clip(half, -g(half))]
    return [o for o in out if len(o.t)]


def unwrap(pieces):
    """Flatten each piece with Blender's unwrapper, true to size and upright, and
    weld them back into one surface."""
    import bpy
    done = []
    for m in pieces:
        me = bpy.data.meshes.new("u")
        me.from_pydata(m.v.tolist(), [], m.t.tolist())
        me.uv_layers.new(name="a")
        ob = bpy.data.objects.new("u", me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.001)
        bpy.ops.object.mode_set(mode="OBJECT")
        uv = np.zeros(len(me.loops) * 2)
        me.uv_layers["a"].data.foreach_get("uv", uv)
        uv = _patch_failed(m, uv.reshape(-1, 3, 2))
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)
        m = m.copy()
        m.uv2 = upright(m, uv)
        done.append(m)
    return weld(join(done))


def _patch_failed(m, uv):
    """Slivers the solver gives up on get a flat projection instead."""
    d1, d2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    a = np.abs(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0])
    lab = components(m)
    n = m.normals()
    for k in np.unique(lab):
        s = lab == k
        if a[s].sum() < 1e-10:
            ax = np.argmax(np.abs(n[m.t[s]].sum((0, 1))))
            keep = [x for x in (0, 2, 1) if x != ax]
            uv[s] = m.v[m.t[s]][..., keep]
    return uv


def components(m, uv=None):
    """Connected triangle groups (by vertex, or by vertex and uv)."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    key = m.t.reshape(-1)
    if uv is not None:
        rec = np.c_[key, np.round(uv.reshape(-1, 2) * 1e4)]
        key = np.unique(rec, axis=0, return_inverse=True)[1].reshape(-1)
    k = key.reshape(-1, 3)
    n = key.max() + 1
    e = np.vstack([k[:, [0, 1]], k[:, [1, 2]]])
    return connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)))[1][k[:, 0]]


def upright(m, uv):
    """Scale each chart to metres and turn it so that up is up."""
    uv = uv.copy()
    lab = components(m, uv)
    p = m.v[m.t]
    e1, e2 = p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]
    d1, d2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    a3 = np.linalg.norm(np.cross(e1, e2), axis=1)
    a2 = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]
    ok = np.abs(a2) > 1e-14
    inv = np.where(ok, 1 / np.where(ok, a2, 1), 0)
    # Gradient of height in the uv plane tells which way is up.
    gy = np.stack([(e1[:, 1] * d2[:, 1] - e2[:, 1] * d1[:, 1]) * inv, (e2[:, 1] * d1[:, 0] - e1[:, 1] * d2[:, 0]) * inv], 1)
    for k in np.unique(lab):
        s = lab == k
        g = (gy[s] * a3[s, None]).sum(0)
        g = g / max(np.linalg.norm(g), 1e-12)
        R = np.array([[g[1], -g[0]], [g[0], g[1]]])
        x = uv[s] @ R.T * np.sqrt(a3[s].sum() / max(np.abs(a2[s]).sum(), 1e-12))
        uv[s] = x - x.reshape(-1, 2).mean(0)
    return uv


def weld(m, tol=1e-6):
    key = np.round(m.v / tol / 10).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    t = inv.reshape(-1)[m.t]
    ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
    return Mesh(m.v[first], t[ok], m.w[first], m.uv[ok], m.uv2[ok], m.c[first], m.mat[ok], np.zeros(ok.sum(), int))


def collar(fig, src, profile, front=0.35, n=44, dy=0.0, slope=0.35, spread=None):
    """Loft a collar on the neck opening. profile: (out, up) metres from the
    neckline, from the inside seam to the outer edge; `front` is the half angle
    left open at the throat."""
    o = np.array([0, fig.j("Neck")[1] + dy, fig.j("Neck")[2]])
    P, a, R = ring(src, o, [0, 1, -slope], 72)
    a = np.where(a < 0, a + 2 * np.pi, a)
    order = np.argsort(a)
    want = np.linspace(front, 2 * np.pi - front, n)
    base = np.stack([np.interp(want, a[order], P[order, k], period=2 * np.pi) for k in range(3)], 1)
    out = np.stack([np.sin(want), np.zeros(n), -np.cos(want)], 1)
    prof = np.asarray(profile, float)
    k = np.ones(n) if spread is None else spread(np.abs(want - np.pi) / np.pi)
    G = base[None] + prof[:, 0][:, None, None] * out[None] * k[None, :, None] + prof[:, 1][:, None, None] * np.array([0, 1.0, 0])
    w = np.repeat(borrow(base, src)[None], len(prof), 0)
    # The standing part follows the neck a little.
    return sheet(G, w, flip=False)


# --- lower body --------------------------------------------------------------
def trousers(fig, ease=0.012, hem_ease=0.024, end=1.86, layer=None, top_y=None):
    m = (layer or fig.layer(1, 10)).copy()
    top_y = fig.waist_y + 0.03 if top_y is None else top_y
    lw = fig.leg_w(m, "Left") + fig.leg_w(m, "Right")
    arm = fig.arm_w(m, "Left") + fig.arm_w(m, "Right")
    s = np.where(m.v[:, 0] < 0, fig.leg_s(m.v, "Left"), fig.leg_s(m.v, "Right"))
    m = clip(m, np.minimum(np.where(arm > 0.3, -1, top_y - m.v[:, 1]), np.where(lw > 0.5, (end - s) * 0.4, 1)))
    s = np.where(m.v[:, 0] < 0, fig.leg_s(m.v, "Left"), fig.leg_s(m.v, "Right"))
    gap = ease + (hem_ease - ease) * smoothstep(0.7, 1.7, s)
    fig.clear(m, m.smooth_field(gap, 8))
    # Hang straight: below the knee no ring may be narrower than the one above by much.
    for side, sg in (("Left", -1), ("Right", 1)):
        a, b, c = fig.j(side + "UpLeg"), fig.j(side + "Leg"), fig.j(side + "Foot")
        k = (sg * m.v[:, 0] > 0) & (s > 1.0)
        ax = b + np.clip(loop(m.v, b, c), 0, 1.2)[:, None] * (c - b)
        d = m.v - ax
        d[:, 1] = 0
        r = np.linalg.norm(d, axis=1)
        want = 0.066 * fig.scale + hem_ease * 0.4
        f = np.where(k & (r < want), (want / np.maximum(r, 1e-4) - 1) * smoothstep(1.0, 1.45, s), 0)
        m.v += d * f[:, None]
    m.smooth(2, 0.4)
    return m


def loop(p, a, b):
    d = b - a
    return (p - a) @ d / (d @ d)


def hull_radius(points, centre, ang):
    """Distance to the convex outline of points (seen from above)."""
    q = points[:, [0, 2]] - centre
    h = q[ConvexHull(q).vertices]
    d = np.stack([np.sin(ang), -np.cos(ang)], 1)
    a, b = h, np.roll(h, -1, 0)
    e = b - a
    den = d[:, None, 0] * e[None, :, 1] - d[:, None, 1] * e[None, :, 0]
    den = np.where(np.abs(den) < 1e-9, 1e-9, den)
    t = (a[None, :, 0] * e[None, :, 1] - a[None, :, 1] * e[None, :, 0]) / den
    u = (a[None, :, 0] * d[:, None, 1] - a[None, :, 1] * d[:, None, 0]) / den
    ok = (t > 0) & (u >= -1e-6) & (u <= 1 + 1e-6)
    return np.where(ok, t, 0).max(1)


def skirt(fig, top_y, hem_y, ease=0.012, flare=0.10, folds=14, depth=0.012, nu=120, nv=22, opening=None, vent=None,
          seed=1, set_chains=True, curve=1.3):
    """Skirt or coat tails hung from the waist over everything worn so far.
    opening(t) is the half angle left open in front (None: closed); vent is the
    depth fraction where a back slit starts."""
    rng = np.random.default_rng(seed)
    hip = fig.j("Hips")
    c = hip[[0, 2]]
    P = np.vstack([p for p, _ in fig.solid])
    # Only the trunk and legs, never the hands beside the thighs.
    W = [borrow_arm(fig, p) for p, _ in fig.solid]
    P = P[~np.concatenate(W)]
    P = P[(P[:, 1] < top_y + 0.02) & (P[:, 1] > hem_y - 0.02)]
    t = np.linspace(0, 1, nv)
    seam = vent is not None
    closed = opening is None and not seam
    if closed:
        u = np.linspace(-np.pi, np.pi, nu, endpoint=False)
    else:
        u = np.linspace(-1, 1, nu)
    G = np.zeros((nv, nu, 3))
    A = np.zeros((nv, nu))
    ph = rng.uniform(0, 6.28, 4)
    for i, tt in enumerate(t):
        y = top_y + (hem_y - top_y) * tt
        if closed:
            a = u
        elif opening is not None and not seam:
            a = np.pi + u * (np.pi - opening(tt))  # front edge to front edge round the back
            a = (a + np.pi) % (2 * np.pi) - np.pi
        else:
            raise ValueError("vent needs two halves; use coat_tails")
        r = hull_radius(P[P[:, 1] > y - 0.03], c, a) + ease + flare * tt ** curve
        k = smoothstep(0.02, 0.8, tt)
        warp = a + 0.10 * np.sin(2 * a + ph[0]) + 0.07 * np.sin(5 * a + ph[1])
        r += depth * k * (np.cos(folds * warp + ph[2]) + 0.35 * np.cos(2 * folds * warp + ph[3]) - 0.2)
        G[i] = np.stack([c[0] + r * np.sin(a), np.full(nu, y), c[1] - r * np.cos(a)], 1)
        A[i] = a
    if set_chains:
        _place_chains(fig, G, A, t)
    w = chain_weights(A, np.repeat(t[:, None], nu, 1), opening is not None, 2.0)
    return sheet(G, w, closed)


def borrow_arm(fig, p):
    """True for points on or beside the arms (kept out of skirt outlines)."""
    out = np.abs(p[:, 0]) > 0.255 * fig.scale
    for s in ("Left", "Right"):
        a, b, c = fig.j(s + "Arm"), fig.j(s + "ForeArm"), fig.j(s + "Hand")
        for u, v, r in ((a, b, 0.1), (b, c, 0.085), (c, c + (c - b) * 0.9, 0.12)):
            k = np.clip(loop(p, u, v), 0, 1)
            out |= np.linalg.norm(p - (u + k[:, None] * (v - u)), axis=1) < r
    return out


def coat_tails(fig, top_y, hem_y, opening, vent=0.3, ease=0.012, flare=0.12, folds=9, depth=0.014, nu=54, nv=24, seed=1, curve=1.2):
    """Two mirrored-but-different tails with an open front and a back slit."""
    out = []
    hip = fig.j("Hips")
    c = hip[[0, 2]]
    P = np.vstack([p for p, _ in fig.solid])
    P = P[~np.concatenate([borrow_arm(fig, p) for p, _ in fig.solid])]
    P = P[(P[:, 1] < top_y + 0.02) & (P[:, 1] > hem_y - 0.02)]
    rng = np.random.default_rng(seed)
    t = np.linspace(0, 1, nv)
    for sg in (-1, 1):
        ph = rng.uniform(0, 6.28, 4)
        G, A = np.zeros((nv, nu, 3)), np.zeros((nv, nu))
        for i, tt in enumerate(t):
            y = top_y + (hem_y - top_y) * tt
            back = np.pi + (0.10 if sg > 0 else -0.02) * (tt < vent) - 0.05 * smoothstep(vent, 1, tt)
            a = np.linspace(opening(tt), back, nu) * sg
            r = hull_radius(P[P[:, 1] > y - 0.03], c, a) + ease + flare * tt ** curve
            k = smoothstep(0.05, 0.85, tt)
            warp = np.abs(a) + 0.12 * np.sin(2.3 * np.abs(a) + ph[0])
            edge = smoothstep(0, 0.35, np.abs(a) - opening(tt))  # the front edge hangs flat
            r += depth * k * edge * (np.cos(folds * warp + ph[2]) + 0.4 * np.cos(1.9 * folds * warp + ph[3]))
            r += 0.004 * (sg > 0) * smoothstep(np.pi - 0.3, np.pi, np.abs(a))
            G[i] = np.stack([c[0] + r * np.sin(a), np.full(nu, y), c[1] - r * np.cos(a)], 1)
            A[i] = a
        _place_chains(fig, G, A, t, sg)
        w = chain_weights(A, np.repeat(t[:, None], nu, 1), True, vent)
        out.append(sheet(G, w, False, flip=sg < 0))
    return out


def _place_chains(fig, G, A, t, sg=0):
    """Put the coat bones on the cloth they carry."""
    for name, deg in rig.CHAINS.items():
        a = np.radians(deg)
        if sg and np.sign(deg) != sg:
            continue
        for k in range(rig.LINKS):
            i = np.argmin(np.abs(t - k / rig.LINKS))
            row = G[max(0, i - 1): i + 2]
            d = np.abs((A[i] - a + np.pi) % (2 * np.pi) - np.pi)
            j = np.argsort(d)[:5]
            fig.J[I[f"Coat{name}{k+1}"]] = row[:, j].mean((0, 1))


def chain_weights(A, T, split_front, vent):
    """Smooth weights over the ring of coat bones. No blending across an open
    front or, below the vent, across the back slit."""
    names = list(rig.CHAINS)
    ang = np.radians([rig.CHAINS[n] for n in names])
    order = np.argsort(ang)
    a = A.reshape(-1)
    a = (a + np.pi) % (2 * np.pi) - np.pi
    t = np.clip(T.reshape(-1), 0, 1)
    n = len(a)
    side = np.zeros((n, len(names)))
    s = ang[order]
    k = np.searchsorted(s, a)
    lo, hi = (k - 1) % 6, k % 6
    gap = (s[hi] - s[lo]) % (2 * np.pi)
    x = smoothstep(0, 1, ((a - s[lo]) % (2 * np.pi)) / gap)
    if not split_front:  # a closed skirt: spread the pull between the legs as wide as it goes
        x = ((a - s[lo]) % (2 * np.pi)) / gap
    if split_front:
        fr = (lo == 2) & (hi == 3)
        x = np.where(fr, (a > 0).astype(float), x)
    bk = (lo == 5) & (hi == 0)
    hard = smoothstep(vent - 0.08, vent + 0.08, t)
    own = np.where(A.reshape(-1) > 0, 0.0, 1.0)
    x = np.where(bk, x * (1 - hard) + own * hard, x)
    np.add.at(side, (np.arange(n), order[lo]), 1 - x)
    np.add.at(side, (np.arange(n), order[hi]), x)
    pos = np.clip(t * rig.LINKS - 0.5, 0, rig.LINKS - 1)
    l0 = np.minimum(pos.astype(int), rig.LINKS - 2)
    fx = pos - l0
    w = np.zeros((n, rig.NB), np.float32)
    hold = 1 - smoothstep(0.0, 0.10, t)
    for c, name in enumerate(names):
        for l in range(rig.LINKS):
            u = np.where(l0 == l, 1 - fx, 0) + np.where(l0 + 1 == l, fx, 0)
            w[:, I[f"Coat{name}{l+1}"]] = side[:, c] * u * (1 - hold)
    w[:, I["Hips"]] += hold
    return w.reshape(A.shape + (rig.NB,))


# --- feet ---------------------------------------------------------------------
def boots(fig, height=1.7, ease=0.004, sole=0.02, heel=0.012):
    """Ankle boots: shaped uppers on a separate sole with a heel."""
    out = []
    lay = fig.layer(1, 4)
    for side, sg in (("Left", -1), ("Right", 1)):
        a = fig.j(side + "Foot")
        m = clip(lay, np.minimum(sg * lay.v[:, 0], fig.leg_s(lay.v, side) - height))
        fig.clear(m, ease, 2)
        # Round toe cap: lift the toes to a firm shape and flatten the tread.
        toe = fig.j(side + "ToeBase")
        f = smoothstep(toe[2] + 0.02, toe[2] - 0.06, m.v[:, 2])
        up = smoothstep(0.02, 0.05, m.v[:, 1])
        m.v[:, 1] += 0.012 * f * up
        m.smooth(5, 0.5, mask=(m.v[:, 1] < a[1] + 0.03).astype(float))
        floor = sole + heel * smoothstep(a[2] - 0.05, a[2] - 0.01, m.v[:, 2])
        # Sit the upper down on its sole all the way round.
        k = smoothstep(floor + 0.045, floor + 0.012, m.v[:, 1])
        m.v[:, 1] = np.maximum(m.v[:, 1] + (floor - 0.003 - m.v[:, 1]) * k * 0.9, floor - 0.003)
        out.append(m)
        low = m.v[m.v[:, 1] < sole + 0.035]
        c = np.array([low[:, 0].mean(), 0.5 * (low[:, 2].min() + low[:, 2].max())])
        ang = np.linspace(-np.pi, np.pi, 36, endpoint=False)
        r = hull_radius(np.c_[low[:, 0], low[:, 1], low[:, 2]], c, ang) + 0.0045
        x, z = c[0] + r * np.sin(ang), c[1] - r * np.cos(ang)
        hz = smoothstep(a[2] - 0.045, a[2] - 0.035, z)
        lvl = [sole + 0.006 + heel * smoothstep(a[2] - 0.05, a[2] - 0.01, z), sole * 0.45 + heel * smoothstep(a[2] - 0.05, a[2] - 0.01, z) * 0.5, np.zeros(36)]
        arch = np.exp(-((z - (a[2] - 0.055)) / 0.018) ** 2) * 0.012
        ringsP = [np.stack([c[0] + (x - c[0]) * 0.9, lvl[0], c[1] + (z - c[1]) * 0.96], 1), np.stack([x, lvl[0], z], 1), np.stack([x, lvl[1] + arch * 0.4, z], 1),
                  np.stack([c[0] + (x - c[0]) * 0.97, arch, c[1] + (z - c[1]) * 0.98], 1)]
        inner = np.stack([c[0] + (x - c[0]) * 0.1, arch * 0, c[1] + (z - c[1]) * 0.8], 1)
        G = np.stack(ringsP + [inner])
        t = smoothstep(toe[2] + 0.03, toe[2] - 0.02, G[..., 2])
        w = np.zeros(G.shape[:2] + (rig.NB,), np.float32)
        w[..., I[side + "ToeBase"]] = t
        w[..., I[side + "Foot"]] = 1 - t
        out.append(sheet(G, w, True))
        del hz
    return out


from notions import rbox, place, lathe, on_surface, button, band, tint, edge_distance  # noqa: E402  (needs sheet() above)
