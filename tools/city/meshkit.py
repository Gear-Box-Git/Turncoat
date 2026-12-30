"""Small mesh builder. Pieces are authored in game axes (X right, Y up, Z towards the
viewer), UVs in metres, UV2.x = texture layer, vertex colour = linear tint with alpha
saying how much of the instance's paint colour the face takes."""
import contextlib
import os
import numpy as np

PLASTER, BRICK, STONE, COBBLE, CLAY, SLATE, PLANK, PAINT, LINEN, ROPE, BRASS, IRON, SOIL, SCREED, FLAGS, WICKER = range(16)
GLASS, LIQUID, PANE, FRIEZE, TILEFAR, PLAIN, LAMP, CLOTHP, CLEAN = range(16, 25)
GRAINY = {PLANK, PAINT, IRON}
WHITE = (1, 1, 1)

# Level of detail the next pieces are built at: 0 as drawn, 1 middle distance, 2 far off.
LEVEL = 0
SLACK = (0, .015, .06)  # how far a simplified outline may stray, metres
SMALL = (0, .12, .35)  # parts smaller than this are left out


def level(n):
    global LEVEL
    LEVEL = n


def thin(P, tol):
    """Indices of the points of a path that matter to within tol."""
    keep, todo = {0, len(P) - 1}, [(0, len(P) - 1)]
    while todo:
        a, b = todo.pop()
        if b - a < 2:
            continue
        d = P[b] - P[a]
        t = np.clip((P[a + 1:b] - P[a]) @ d / max(d @ d, 1e-12), 0, 1)
        e = np.linalg.norm(P[a + 1:b] - P[a] - t[:, None] * d, axis=1)
        k = int(np.argmax(e))
        if e[k] > tol:
            k += a + 1
            keep.add(k)
            todo += [(a, k), (k, b)]
    return sorted(keep)


def lin(h):
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return tuple(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4))


def rotm(rx=0, ry=0, rz=0):
    a, b, c = np.radians([rx, ry, rz])
    X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return Y @ X @ Z


class M:
    def __init__(self, seed=1):
        self.v, self.f, self.uv, self.uv2, self.col, self.mat, self.sm = [], [], [], [], [], [], []
        self.xf = [(np.eye(3), np.zeros(3))]
        self.r = np.random.default_rng(seed)
        self.lv = LEVEL
        self.cards = 0

    @contextlib.contextmanager
    def at(self, x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1.0):
        R, t = self.xf[-1]
        self.xf.append((R @ rotm(rx, ry, rz) * s, R @ np.array([x, y, z], float) + t))
        try:
            yield self
        finally:
            self.xf.pop()

    def add(self, verts, faces, layer, col=WHITE, tint=0.0, uvs=None, smooth=False, mat="city", uv2=None):
        R, t = self.xf[-1]
        verts = np.asarray(verts, float)
        base = len(self.v)
        self.v.extend(verts @ R.T + t)
        per_face = isinstance(col, list)
        for k, fc in enumerate(faces):
            p = verts[list(fc)]
            if uvs is None:
                n = np.cross(p[1] - p[0], p[2] - p[0])
                ax = int(np.argmax(np.abs(n)))
                a, b = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[ax]
                if layer in GRAINY and np.ptp(p[:, b]) > np.ptp(p[:, a]):
                    a, b = b, a
                w = p[:, [a, b]]
            else:
                w = uvs[k]
            self.f.append([base + i for i in fc])
            self.uv.append(np.asarray(w, float))
            self.uv2.append((layer, 0.0) if uv2 is None else (uv2[k] if isinstance(uv2, list) else uv2))
            if isinstance(col, np.ndarray):  # one colour per vertex, blended across the face
                self.col.append(np.column_stack([col[list(fc)], np.full(len(fc), tint)]))
                self.mat.append(mat)
                self.sm.append(smooth)
                continue
            c = col[k] if per_face else col
            self.col.append((*c[:3], c[3] if len(c) > 3 else tint))
            self.mat.append(mat)
            self.sm.append(smooth)

    def box(self, x0, x1, y0, y1, z0, z1, layer, col=WHITE, tint=0.0, skip="", bev=0.0, mat="city"):
        """skip: letters of faces to leave out (l r b t k f = -x +x -y +y -z +z)."""
        if self.lv:
            keep = self.r.bit_generator.state
            if max(x1 - x0, y1 - y0, z1 - z0) < SMALL[self.lv]:
                if layer in GRAINY and not bev:
                    self.r.random(2)
                return
        if bev > 0 and not self.lv:
            return self.bevbox(x0, x1, y0, y1, z0, z1, layer, col, tint, bev)
        V = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
        F = {"k": (1, 0, 3, 2), "f": (4, 5, 6, 7), "l": (0, 4, 7, 3), "r": (5, 1, 2, 6), "b": (0, 1, 5, 4), "t": (7, 6, 2, 3)}
        V = np.array(V) 
        off = self.r.random(2) * 3 if layer in GRAINY else (0, 0)
        F = [f for k, f in F.items() if k not in skip]
        uvs = None
        if layer in GRAINY:
            uvs = []
            for fc in F:
                p = V[list(fc)]
                ax = int(np.argmin(np.ptp(p, 0)))
                a, b = [i for i in range(3) if i != ax]
                if np.ptp(p[:, b]) > np.ptp(p[:, a]):
                    a, b = b, a
                uvs.append(p[:, [a, b]] + off)
        self.add(V, F, layer, col, tint, uvs, mat=mat)
        if bev > 0:  # the full piece draws no luck for a bevelled box
            self.r.bit_generator.state = keep

    def bevbox(self, x0, x1, y0, y1, z0, z1, layer, col, tint, b):
        c = [(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]
        h = [(x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2]
        V, idx = [], {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for ax in range(3):
                        p = [s * (hh - (0 if ax == i else b)) for i, (s, hh) in enumerate(zip((sx, sy, sz), h))]
                        idx[(sx, sy, sz, ax)] = len(V)
                        V.append([p[i] + c[i] for i in range(3)])
        F = []
        for ax in range(3):
            o = [i for i in range(3) if i != ax]
            for s in (-1, 1):
                q = []
                for a, d in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    k = [0, 0, 0]; k[ax] = s; k[o[0]] = a; k[o[1]] = d
                    q.append(idx[(*k, ax)])
                F.append(q)
            for a in (-1, 1):
                for d in (-1, 1):
                    k = [0, 0, 0]; k[o[0]] = a; k[o[1]] = d
                    lo, hi = list(k), list(k); lo[ax] = -1; hi[ax] = 1
                    F.append([idx[(*lo, o[0])], idx[(*hi, o[0])], idx[(*hi, o[1])], idx[(*lo, o[1])]])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    F.append([idx[(sx, sy, sz, a)] for a in range(3)])
        VV, G = np.array(V), []
        for fc in F:
            p = VV[fc]
            if np.dot(np.cross(p[1] - p[0], p[2] - p[0]), p.mean(0) - c) < 0:
                fc = fc[::-1]
            G.append(fc)
        self.add(VV, G, layer, col, tint)

    def lathe(self, prof, n, layer, col=WHITE, tint=0.0, smooth=True, arc=360.0, cap=False, mat="city", inward=False):
        """prof: [(radius, y), ...] bottom to top."""
        full = arc >= 359.9
        if self.lv:
            Q = np.array(prof, float)
            if max(2 * Q[:, 0].max(), np.ptp(Q[:, 1])) < SMALL[self.lv]:
                return
            prof = [prof[i] for i in thin(Q, SLACK[self.lv])]
            n = max(5, n // (2 * self.lv))
        A = np.radians(np.linspace(0, arc, n + 1))
        V = [(r * np.cos(a), y, r * np.sin(a)) for r, y in prof for a in A]
        w, F, U = n + 1, [], []
        L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(np.array(prof, float), axis=0).T))])
        rm = max(p[0] for p in prof)
        for i in range(len(prof) - 1):
            for j in range(n):
                q = [i * w + j, (i + 1) * w + j, (i + 1) * w + j + 1, i * w + j + 1]
                uv = [(A[j] * rm, L[i]), (A[j] * rm, L[i + 1]), (A[j + 1] * rm, L[i + 1]), (A[j + 1] * rm, L[i])]
                if layer in GRAINY:
                    uv = [(b, a) for a, b in uv]
                if prof[i][0] < 1e-5:
                    q, uv = q[:3], uv[:3]
                elif prof[i + 1][0] < 1e-5:
                    q, uv = [q[0], q[1], q[3]], [uv[0], uv[1], uv[3]]
                if inward:
                    q, uv = q[::-1], uv[::-1]
                F.append(q); U.append(uv)
        if full:  # share the seam vertices so shading closes
            F = [[(k - n if k % w == n else k) for k in q] for q in F]
        self.add(V, F, layer, col, tint, U, smooth, mat)

    def disc(self, r, y, n, layer, col=WHITE, tint=0.0, down=False, mat="city"):
        A = np.linspace(0, 2 * np.pi, n, endpoint=False)
        V = [(r * np.cos(a), y, r * np.sin(a)) for a in A]
        F = list(range(n)) if down else list(range(n))[::-1]
        self.add(V, [F], layer, col, tint, [[(V[i][0], V[i][2]) for i in F]], mat=mat)

    def tube(self, pts, r, n, layer, col=WHITE, tint=0.0, caps=True, smooth=True, mat="city"):
        """r may be a number or one radius per point."""
        P = np.asarray(pts, float)
        R = np.full(len(P), r) if np.isscalar(r) else np.asarray(r, float)
        if self.lv:
            size = np.ptp(P, 0).max() + 2 * R.max()
            if size < SMALL[self.lv] or (self.lv == 2 and size < 2.0 and R.max() < .03):
                return
            i = thin(np.column_stack([P, R]), SLACK[self.lv])
            P, R = P[i], R[i]
            if R.max() < .03:  # a rope thinner than a pixel would break into dots
                R = R * (1, 1.4, 2.2)[self.lv]
            n = max(3, n // 2) if self.lv == 1 else 3 + (R.max() > .1)
            caps = caps and R.max() > .05
        T = np.gradient(P, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
        ref = np.array([0, 1, 0]) if abs(T[0][1]) < .9 else np.array([1, 0, 0])
        V, L = [], np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        for p, t, rr in zip(P, T, R):
            s = np.cross(ref, t); s /= np.linalg.norm(s) + 1e-9
            u = np.cross(t, s); ref = u
            for k in range(n):
                a = 2 * np.pi * k / n
                V.append(p + rr * (np.cos(a) * s + np.sin(a) * u))
        F, U = [], []
        c = 2 * np.pi * R.max() / n
        for i in range(len(P) - 1):
            for k in range(n):
                k2 = (k + 1) % n
                F.append([i * n + k, i * n + k2, (i + 1) * n + k2, (i + 1) * n + k])
                U.append([(L[i], k * c), (L[i], (k + 1) * c), (L[i + 1], (k + 1) * c), (L[i + 1], k * c)])
        self.add(V, F, layer, col, tint, U, smooth, mat)
        if caps:
            self.add(V[:n], [list(range(n))[::-1]], layer, col, tint, mat=mat)
            self.add(V[-n:], [list(range(n))], layer, col, tint, mat=mat)

    def bar(self, a, b, w, d, layer, col=WHITE, tint=0.0):
        """Square bar between two points."""
        a, b = np.array(a, float), np.array(b, float)
        t = b - a; L = np.linalg.norm(t); t /= L
        up = np.array([0, 1, 0]) if abs(t[1]) < .95 else np.array([0, 0, 1])
        s = np.cross(up, t); s /= np.linalg.norm(s); u = np.cross(t, s)
        V = [a + s * i * w / 2 + u * j * d / 2 + t * k * L for k in (0, 1) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        F = [(0, 3, 2, 1), (4, 5, 6, 7)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)]
        o = self.r.random() * 3
        if max(L, w, d) < SMALL[self.lv]:
            return
        U = [[(0, 0), (0, d), (w, d), (w, 0)], [(0, 0), (w, 0), (w, d), (0, d)]]
        U += [[(o, i * .3 + o), (o, i * .3 + w + o), (o + L, i * .3 + w + o), (o + L, i * .3 + o)] for i in range(4)]
        self.add(V, F, layer, col, tint, U)

    def quad(self, p, layer, col=WHITE, tint=0.0, uv=None, mat="city", smooth=False, uv2=None):
        self.add(p, [(0, 1, 2, 3)], layer, col, tint, None if uv is None else [uv], smooth, mat, uv2)

    def grid(self, fn, nu, nv, layer, col=WHITE, tint=0.0, smooth=True, uvscale=None, mat="city"):
        """fn(u, v) -> point, for u, v in 0..1."""
        if self.lv:
            nu, nv = max(2, nu // (2 * self.lv)), max(2, nv // (2 * self.lv))
        V = [fn(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
        w = nu + 1
        F = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(nv) for i in range(nu)]
        U = None
        if uvscale:
            U = [[(i / nu * uvscale[0], j / nv * uvscale[1]) for i, j in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))] for j in range(nv) for i in range(nu)]
        self.add(V, F, layer, col, tint, U, smooth, mat)

    def card(self, cell, w, h, x=0, y=0, z=0, rx=0, ry=0, rz=0, col=WHITE, tint=0.0, bend=0.0, pivot="base", inset=.0):
        """Foliage card from the atlas; bend curves it out of plane."""
        cx, cy = cell % 4, cell // 4
        y0 = {"base": 0, "mid": -h / 2, "top": -h}[pivot]
        self.cards += 1
        if self.lv == 2:  # half the leaves, each larger
            if self.cards % 2:
                return
            w, h = w * 1.35, h * 1.35
        nv = 2 if bend and not self.lv else 1
        V, U = [], []
        for j in range(nv + 1):
            for i in range(2):
                t = j / nv
                V.append(((i - .5) * w, y0 + h * t, bend * (4 * t * (1 - t) if pivot != "top" else (1 - t) ** 2)))
                U.append(((cx + inset + i * (1 - 2 * inset)) / 4, 1 - (cy + 1 - inset - t * (1 - 2 * inset)) / 4))
        F = [(j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2) for j in range(nv)]
        with self.at(x, y, z, rx, ry, rz):
            self.add(V, F, 0, col, tint, [[U[k] for k in f] for f in F], True, "foliage")

    def ball(self, r, layer, col=WHITE, tint=0.0, n=10, sq=1.0, x=0, y=0, z=0):
        k = max(3, n // 2)
        lv, self.lv = self.lv, 0  # small, but heaps of them are what a stall is seen by: never left out
        if lv:
            n, k = ((6, 3), (4, 2))[lv - 1]
        with self.at(x, y, z):
            self.lathe([(r * np.sin(np.pi * i / k), -r * np.cos(np.pi * i / k) * sq) for i in range(k + 1)], n, layer, col, tint)
        self.lv = lv

    def drop_undersides(self, first, ny=-.12):
        """Forgets faces added since `first` that look down at whatever they lie on."""
        keep = list(range(first))
        for i in range(first, len(self.f)):
            p = np.array([self.v[k] for k in self.f[i]])
            n = np.cross(p[1] - p[0], p[2] - p[0])
            if n[1] > ny * np.linalg.norm(n):
                keep.append(i)
        for name in ("f", "uv", "uv2", "col", "mat", "sm"):
            setattr(self, name, [getattr(self, name)[i] for i in keep])

    def tris(self):
        return sum(len(f) - 2 for f in self.f)

    def to_object(self, name, sharp=38.0):
        import bpy
        me = bpy.data.meshes.new(name)
        used = np.unique(np.concatenate([np.asarray(f) for f in self.f]))
        V, at = np.array(self.v)[used], np.full(len(self.v), -1)
        at[used] = np.arange(len(used))
        me.from_pydata(np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1).tolist(), [], [[int(at[k]) for k in f] for f in self.f])
        me.uv_layers.new(name="UVMap")
        me.uv_layers.new(name="UV2")
        me.uv_layers["UVMap"].data.foreach_set("uv", np.concatenate(self.uv).ravel())
        cnt = [len(f) for f in self.f]
        u2 = np.repeat(np.array(self.uv2, float), cnt, 0)
        u2[:, 1] = 1 - u2[:, 1]  # the exporter flips v
        me.uv_layers["UV2"].data.foreach_set("uv", u2.ravel())
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        ca.data.foreach_set("color", np.concatenate([np.broadcast_to(np.asarray(c, float), (n, 4)) for c, n in zip(self.col, cnt)]).ravel())
        me.color_attributes.active_color = ca
        me.color_attributes.render_color_index = 0
        names = sorted(set(self.mat))
        for n in names:
            me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
        me.polygons.foreach_set("material_index", [names.index(n) for n in self.mat])
        me.update()
        me.set_sharp_from_angle(angle=np.radians(sharp))
        me.polygons.foreach_set("use_smooth", self.sm)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def export(pieces, path):
    """pieces: {name: M}. Writes one glb with a node per piece."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    total = 0
    for name, m in pieces.items():
        m.to_object(name)
        total += m.tris()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_materials="EXPORT", export_animations=False, export_tangents=False)
    print(os.path.basename(path), len(pieces), "pieces", total, "tris", os.path.getsize(path) // 1024, "KB")
