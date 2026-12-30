"""Small triangle-mesh toolkit used by every builder: clip, offset, smooth,
patch, rim, decimate. Vertices are welded; uv, uv2 and colour live on corners or
vertices so seams never split the surface until export."""
import numpy as np
from scipy import sparse


class Mesh:
    """v (n,3) positions, w (n,b) bone weights, c (n,4) vertex colour,
    t (m,3) triangles, uv / uv2 (m,3,2) corner coordinates, mat (m,) material
    slot, part (m,) smoothing part: normals are never shared between parts."""

    def __init__(self, v, t, w, uv=None, uv2=None, c=None, mat=0, part=0, n=None):
        self.v = np.asarray(v, float)
        self.t = np.asarray(t, int).reshape(-1, 3)
        self.w = np.asarray(w, np.float32)
        m = len(self.t)
        self.n = n  # optional fixed normals; zero rows mean 'compute'
        self.uv = np.zeros((m, 3, 2)) if uv is None else np.asarray(uv, float)
        self.uv2 = np.zeros((m, 3, 2)) if uv2 is None else np.asarray(uv2, float)
        self.c = np.ones((len(self.v), 4)) if c is None else np.asarray(c, float)
        self.mat = np.full(m, mat) if np.isscalar(mat) else np.asarray(mat)
        self.part = np.full(m, part) if np.isscalar(part) else np.asarray(part)

    def copy(self):
        return Mesh(self.v.copy(), self.t.copy(), self.w.copy(), self.uv.copy(), self.uv2.copy(),
                    self.c.copy(), self.mat.copy(), self.part.copy(), None if self.n is None else self.n.copy())

    def keep(self, tri_mask):
        """Keep some triangles and drop unused vertices."""
        t = self.t[tri_mask]
        used, inv = np.unique(t, return_inverse=True)
        return Mesh(self.v[used], inv.reshape(-1, 3), self.w[used], self.uv[tri_mask], self.uv2[tri_mask],
                    self.c[used], self.mat[tri_mask], self.part[tri_mask], None if self.n is None else self.n[used])

    def flipped(self):
        m = self.copy()
        m.t, m.uv, m.uv2 = m.t[:, ::-1], m.uv[:, ::-1], m.uv2[:, ::-1]
        return m

    def normals(self):
        p = self.v[self.t]
        fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        n = np.zeros_like(self.v)
        for k in range(3):
            np.add.at(n, self.t[:, k], fn)
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

    def edges(self):
        e = np.vstack([self.t[:, [0, 1]], self.t[:, [1, 2]], self.t[:, [2, 0]]])
        return np.unique(np.sort(e, 1), axis=0)

    def adjacency(self):
        e = self.edges()
        n = len(self.v)
        a = sparse.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n))
        a = (a + a.T).tocsr()
        d = np.maximum(np.asarray(a.sum(1)).ravel(), 1)
        return sparse.diags(1 / d) @ a

    def smooth_field(self, x, n=1, k=0.5):
        a = self.adjacency()
        x = np.asarray(x, float)
        for _ in range(n):
            x = x + k * (a @ x - x)
        return x

    def smooth(self, n=1, k=0.5, mask=None, taubin=False):
        a = self.adjacency()
        m = 1.0 if mask is None else np.asarray(mask, float)[:, None]
        for _ in range(n):
            self.v += m * k * (a @ self.v - self.v)
            if taubin:
                self.v -= m * k * 1.04 * (a @ self.v - self.v)
        return self

    def boundary(self):
        """Directed boundary edges (a, b) as they run in their triangle, and
        the triangle and corner that owns each."""
        e = np.vstack([self.t[:, [0, 1]], self.t[:, [1, 2]], self.t[:, [2, 0]]])
        tri = np.tile(np.arange(len(self.t)), 3)
        cor = np.repeat(np.arange(3), len(self.t))
        key = np.sort(e, 1)
        _, inv, cnt = np.unique(key, axis=0, return_inverse=True, return_counts=True)
        m = cnt[inv.ravel()] == 1
        return e[m], tri[m], cor[m]


def join(meshes):
    meshes = [m for m in meshes if m is not None and len(m.t)]
    off = np.cumsum([0] + [len(m.v) for m in meshes])
    part, base = [], 0
    for m in meshes:
        part.append(m.part + base)
        base += int(m.part.max()) + 1
    return Mesh(np.vstack([m.v for m in meshes]), np.vstack([m.t + o for m, o in zip(meshes, off)]),
                np.vstack([m.w for m in meshes]), np.vstack([m.uv for m in meshes]),
                np.vstack([m.uv2 for m in meshes]), np.vstack([m.c for m in meshes]),
                np.concatenate([m.mat for m in meshes]), np.concatenate(part),
                None if all(m.n is None for m in meshes) else np.vstack([np.zeros_like(m.v) if m.n is None else m.n for m in meshes]))


def from_quads(v, quads, w, uv=None):
    """Triangulate; quads (m,4), uv (m,4,2)."""
    q = np.asarray(quads)
    t = np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    u = None if uv is None else np.concatenate([uv[:, [0, 1, 2]], uv[:, [0, 2, 3]]])
    ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
    t, u = t[ok], None if u is None else u[ok]
    used, inv = np.unique(t, return_inverse=True)
    return Mesh(v[used], inv.reshape(-1, 3), w[used], u)


def clip(m, f, eps=1e-5):
    """Keep the part of the surface where the vertex scalar f is positive, with
    a clean cut through the triangles."""
    f = np.asarray(f, float).copy()
    f[np.abs(f) < eps] = eps
    pos = f > 0
    k = pos[m.t].sum(1)
    out = [m.keep(k == 3)] if (k == 3).any() else []
    cut = np.nonzero((k == 1) | (k == 2))[0]
    if len(cut) == 0:
        return out[0] if out else m.keep(np.zeros(len(m.t), bool))
    # Give every cut edge one shared new vertex so the result stays welded.
    new_id, nv, nw, nc = {}, [], [], []
    n0 = len(m.v)

    def edge(a, b):
        key = (min(a, b), max(a, b))
        if key not in new_id:
            a, b = key
            s = f[a] / (f[a] - f[b])
            new_id[key] = n0 + len(nv)
            nv.append(m.v[a] + s * (m.v[b] - m.v[a]))
            nw.append(m.w[a] + s * (m.w[b] - m.w[a]))
            nc.append(m.c[a] + s * (m.c[b] - m.c[a]))
        return new_id[key]

    T, U, U2, src = [], [], [], []
    for i in cut:
        tri = m.t[i]
        poly, pu, pu2 = [], [], []
        for a in range(3):
            b = (a + 1) % 3
            ia, ib = tri[a], tri[b]
            if pos[ia]:
                poly.append(ia)
                pu.append(m.uv[i, a])
                pu2.append(m.uv2[i, a])
            if pos[ia] != pos[ib]:
                s = f[ia] / (f[ia] - f[ib])
                poly.append(edge(ia, ib))
                pu.append(m.uv[i, a] + s * (m.uv[i, b] - m.uv[i, a]))
                pu2.append(m.uv2[i, a] + s * (m.uv2[i, b] - m.uv2[i, a]))
        for j in range(1, len(poly) - 1):
            ix = [0, j, j + 1]
            T.append([poly[x] for x in ix])
            U.append([pu[x] for x in ix])
            U2.append([pu2[x] for x in ix])
            src.append(i)
    full = np.nonzero(k == 3)[0]
    allv = Mesh(np.vstack([m.v, nv]), np.vstack([m.t[full], T]), np.vstack([m.w, nw]),
                np.concatenate([m.uv[full], U]), np.concatenate([m.uv2[full], U2]), np.vstack([m.c, nc]),
                np.concatenate([m.mat[full], m.mat[src]]), np.concatenate([m.part[full], m.part[src]]))
    return allv.keep(np.ones(len(allv.t), bool))


def rim(m, depth, direction=None, only=None):
    """A strip turned inward from the open edges, so cloth has thickness.
    `only(points)` limits it to some edges."""
    e, tri, cor = m.boundary()
    if only is not None:
        ok = only(m.v[e[:, 0]]) & only(m.v[e[:, 1]])
        e, tri, cor = e[ok], tri[ok], cor[ok]
    if len(e) == 0:
        return None
    n = m.normals() if direction is None else direction
    used, inv = np.unique(e, return_inverse=True)
    inv = inv.reshape(-1, 2)
    k = len(used)
    v = np.vstack([m.v[used], m.v[used] - n[used] * depth])
    a, b = inv[:, 0], inv[:, 1]
    t = np.vstack([np.c_[b, a, a + k], np.c_[b, a + k, b + k]])
    ua, ub = m.uv[tri, cor], m.uv[tri, (cor + 1) % 3]
    va, vb = m.uv2[tri, cor], m.uv2[tri, (cor + 1) % 3]
    uv = np.concatenate([np.stack([ub, ua, ua], 1), np.stack([ub, ua, ub], 1)])
    uv2 = np.concatenate([np.stack([vb, va, va], 1), np.stack([vb, va, vb], 1)])
    return Mesh(v, t, np.vstack([m.w[used]] * 2), uv, uv2, np.vstack([m.c[used]] * 2),
                np.concatenate([m.mat[tri]] * 2), 0)


def patch(m, f, lift, thick=None):
    """Raise the region f > 0 off its surface as a separate layer with a turned
    edge: lapels, pocket flaps, belts, cuffs."""
    p = clip(m, f)
    if len(p.t) == 0:
        return None
    n = p.normals()
    p.v = p.v + n * (lift if np.isscalar(lift) else lift(p)[:, None])
    return join([p, rim(p, thick if thick is not None else np.max(lift) * 1.2, n)])


def grid(P, closed_u, w, uv=None, flip=False):
    """Sheet from an (nv, nu, 3) array of points."""
    nv, nu = P.shape[:2]
    i = np.arange(nv * nu).reshape(nv, nu)
    j = np.arange(nu if closed_u else nu - 1)
    a, b = i[:-1][:, j], i[:-1][:, (j + 1) % nu]
    c, d = i[1:][:, (j + 1) % nu], i[1:][:, j]
    q = np.stack([a, b, c, d], -1).reshape(-1, 4)
    if uv is None:
        U = np.arange(nu + 1) / (nu if closed_u else max(nu - 1, 1))
        V = np.arange(nv) / max(nv - 1, 1)
        uv = np.stack(np.meshgrid(U, V), -1)
    k = np.arange(len(j))
    qu = np.stack([uv[:-1][:, k], uv[:-1][:, k + 1], uv[1:][:, k + 1], uv[1:][:, k]], 2).reshape(-1, 4, 2)
    if flip:
        q, qu = q[:, ::-1], qu[:, ::-1]
    return from_quads(P.reshape(-1, 3), q, w.reshape(nv * nu, -1), qu)


def tube(points, radius, w, sides=8, caps=True, uvscale=1.0, flat=1.0, up=None):
    """Tube round a polyline. radius may vary per point; flat < 1 makes a strap."""
    p = np.asarray(points, float)
    r = np.broadcast_to(np.asarray(radius, float), (len(p),))
    d = np.gradient(p, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    u = np.array([0, 1, 0.01]) if up is None else np.asarray(up, float)
    u = np.broadcast_to(u, p.shape)
    s = np.cross(d, u)
    s /= np.maximum(np.linalg.norm(s, axis=1, keepdims=True), 1e-9)
    n = np.cross(s, d)
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    P = p[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * s[:, None] + flat * np.sin(a)[None, :, None] * n[:, None])
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    uv = np.stack(np.meshgrid(np.arange(sides + 1) / sides, L * uvscale), -1)
    w = np.broadcast_to(np.asarray(w), (len(p), np.shape(w)[-1]))
    m = grid(P, True, np.repeat(w[:, None], sides, 1), uv)
    if caps:
        for k, fl in ((0, False), (len(p) - 1, True)):
            ring = np.arange(sides)
            t = np.c_[np.zeros(sides - 2, int), ring[1:-1], ring[2:]]
            if not fl:
                t = t[:, ::-1]
            m = join([m, Mesh(P[k], t, np.repeat(w[k][None], sides, 0))])
    return m


def subdivide(m, n=1):
    """Midpoint subdivision with a Loop-style smoothing of the inside."""
    for _ in range(n):
        e = np.sort(np.stack([m.t[:, [0, 1]], m.t[:, [1, 2]], m.t[:, [2, 0]]], 1), -1)
        u, inv = np.unique(e.reshape(-1, 2), axis=0, return_inverse=True)
        inv = inv.reshape(-1, 3) + len(m.v)
        mid = lambda x: np.vstack([x, 0.5 * (x[u[:, 0]] + x[u[:, 1]])])
        a, b, c = m.t.T
        ab, bc, ca = inv.T
        t = np.vstack([np.c_[a, ab, ca], np.c_[ab, b, bc], np.c_[ca, bc, c], np.c_[ab, bc, ca]])

        def cor(x):
            A, B, C = x[:, 0], x[:, 1], x[:, 2]
            AB, BC, CA = (A + B) / 2, (B + C) / 2, (C + A) / 2
            return np.concatenate([np.stack(s, 1) for s in ((A, AB, CA), (AB, B, BC), (CA, BC, C), (AB, BC, CA))])

        bnd = np.unique(m.boundary()[0])
        out = Mesh(mid(m.v), t, mid(m.w), cor(m.uv), cor(m.uv2), mid(m.c), np.tile(m.mat, 4), np.tile(m.part, 4))
        lock = np.ones(len(out.v))
        lock[bnd] = 0
        lock[np.unique(out.boundary()[0])] = 0
        out.smooth(1, 0.35, lock)
        m = out
    return m


def decimate(m, tris, keep_edges=True):
    """Collapse to about `tris` triangles with Blender's decimate, carrying uv,
    colour and weights. Edges between materials are protected by weighting."""
    if len(m.t) <= tris:
        return m
    import bpy
    me = bpy.data.meshes.new("d")
    me.from_pydata(m.v.tolist(), [], m.t.tolist())
    if len(me.polygons) != len(m.t):
        raise RuntimeError("degenerate faces")
    for name, uv in (("a", m.uv), ("b", m.uv2)):
        me.uv_layers.new(name=name).data.foreach_set("uv", uv.reshape(-1))
    me.materials.clear()
    keys = m.mat * 1000 + m.part
    uniq, kinv = np.unique(keys, return_inverse=True)
    for i in range(len(uniq)):
        me.materials.append(bpy.data.materials.new(f"m{i}"))
    me.polygons.foreach_set("material_index", kinv.astype(np.int32).ravel())
    ca = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", m.c.reshape(-1).astype(np.float32))
    ob = bpy.data.objects.new("d", me)
    bpy.context.scene.collection.objects.link(ob)
    used = np.nonzero(m.w.max(0) > 0)[0]
    for b in used:
        g = ob.vertex_groups.new(name=str(b))
        ix = np.nonzero(m.w[:, b] > 1e-3)[0]
        q = np.round(m.w[ix, b], 3)
        for val in np.unique(q):
            g.add(ix[q == val].tolist(), float(val), "REPLACE")
    mod = ob.modifiers.new("x", "DECIMATE")
    mod.ratio = tris / len(m.t)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    r = ev.to_mesh()
    r.calc_loop_triangles()
    nv, nt = len(r.vertices), len(r.loop_triangles)
    v = np.zeros(nv * 3)
    r.vertices.foreach_get("co", v)
    t = np.zeros(nt * 3, np.int32)
    r.loop_triangles.foreach_get("vertices", t)
    lo = np.zeros(nt * 3, np.int32)
    r.loop_triangles.foreach_get("loops", lo)
    mi = np.zeros(nt, np.int32)
    r.loop_triangles.foreach_get("material_index", mi)
    uvs = []
    for name in ("a", "b"):
        x = np.zeros(len(r.loops) * 2)
        r.uv_layers[name].data.foreach_get("uv", x)
        uvs.append(x.reshape(-1, 2)[lo].reshape(-1, 3, 2))
    c = np.zeros(nv * 4, np.float32)
    r.color_attributes["c"].data.foreach_get("color", c)
    w = np.zeros((nv, m.w.shape[1]), np.float32)
    for i, vert in enumerate(r.vertices):
        for g in vert.groups:
            w[i, used[g.group]] = g.weight
    w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    out = Mesh(v.reshape(-1, 3), t.reshape(-1, 3), w, uvs[0], uvs[1], c.reshape(-1, 4), uniq[mi] // 1000, uniq[mi] % 1000)
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return out
