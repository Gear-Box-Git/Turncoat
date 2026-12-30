"""Shared dressing steps built from tailor.py. An Outfit collects pieces, each a
high-resolution mesh with the fabric it is made of."""
import numpy as np

import rig
import tailor as T
from mesh import clip, join, patch, rim, tube
from tailor import smoothstep

I = rig.INDEX


def with_rim(m, depth, only=None):
    r = rim(m, depth, only=only)
    return m if r is None else T.weld(join([m, r]))


class Outfit:
    def __init__(self, fig, seed=1):
        self.fig = fig
        self.pieces = []  # (Mesh, spec)
        self.seed = seed
        self.option = 0  # what follows is worn by some: 1..3 headgear, 4 round the neck, 5 part of the apron, 8 or 9 one cut or the other, 10 is 9 but closed in front
        self.scarf_on_head = False  # the first headgear is a headscarf, which hides all hair
        self.split = False  # an open-fronted coat: its panels part round a raised thigh

    def add(self, m, fabric="wool", color=(0.5, 0.5, 0.5), dye=False, slot="cloth", hem=None, trim=None, detail=1.0, **kw):
        """hem: (low, high) heights that map to 0..1 for the soak; trim: metres
        of patterned band along edges, given as a per-vertex distance array."""
        h = None if hem is None else (m.v[:, 1] - hem[0]) / (hem[1] - hem[0])
        if isinstance(trim, tuple):  # distances measured before a rim was added
            trim = _carry(trim[0], trim[1], m.v)
        T.tint(m, h, None if trim is None else 1 - np.minimum(trim, 0.1) / 0.1, 1.0 if dye else 0.0)
        if kw.get("fall"):
            m.c[:, 3] = 0.3 if kw.get("over") else 0  # falling cloth: build_cast turns this into its bearing
        kw.setdefault("option", self.option)
        self.pieces.append((m, dict(fabric=fabric, color=color, dye=dye, slot=slot, detail=detail) | kw))
        return m

    def fold(self, gain):
        """Model the sleeve and waist folds of everything worn so far (build_cast.crease)."""
        for m, spec in self.pieces:
            if spec["fabric"] in ("wool", "linen", "silk") and not spec.get("fall") and not spec.get("soft"):
                spec["fold"] = gain

    # --- garments ---------------------------------------------------------
    def shirt(self, color, ease=0.005, dy=0.012, fabric="linen", front_only=True, down=-0.02, collar=True, inside=None, **kw):
        f = self.fig
        m = T.top(f, ease, 0.004, 0.004, smooth=8, bottom=f.waist_y + down)
        m = T.neckline(f, m, 0.0, dy=dy)
        if front_only:
            arm = f.arm_w(m, "Left") + f.arm_w(m, "Right")
            m = clip(m, np.minimum(0.12 * f.scale - np.abs(m.v[:, 0]), 0.35 - arm))
        f.wear(m)
        if inside is not None:  # only what shows in the opening of a coat
            m = clip(m, np.minimum(inside(m.v[:, 1]) + 0.045 - np.abs(m.v[:, 0]), 0.02 - m.v[:, 2]))
        m = T.unwrap(T.seams(f, m))
        if collar:
            c = T.collar(f, m, [(0.0, -0.012), (-0.002, 0.008), (-0.003, 0.026), (0.002, 0.03), (0.009, 0.022), (0.014, 0.002)], front=0.10, dy=dy - 0.004)
            self.add(c, fabric, color, detail=0.6, **kw)
        return self.add(with_rim(m, 0.004), fabric, color, **kw)

    def trousers(self, color, fabric="wool", ease=0.010, hem=0.022, end=1.88, **kw):
        f = self.fig
        m = T.trousers(f, ease, hem, end)
        f.wear(m)
        m = T.unwrap(T.leg_seams(f, m))
        low = lambda p: p[:, 1] < f.j("LeftFoot")[1] + 0.12
        t = T.edge_distance(m, low)
        return self.add(with_rim(m, 0.02, low), fabric, color, trim=(m.v, t), **kw)

    def boots(self, color=(0.09, 0.055, 0.035), height=1.7, **kw):
        for i, m in enumerate(T.boots(self.fig, height, sole=self.fig.sole)):
            if i % 2 == 0:
                self.fig.wear(m)
                m = T.unwrap([clip(m, m.v[:, 0] - m.v[:, 0].mean()), clip(m, m.v[:, 0].mean() - m.v[:, 0])])
                self.add(m, "leather", color, boot=True, **kw)
            else:
                self.add(m, "sole", tuple(0.45 * np.array(color)), **kw)

    def coat_top(self, color, dye, open_gap=None, ease=0.014, sleeve=0.011, cuff=0.018, sleeve_end=1.9, neck_dy=-0.006,
                 bottom=None, fabric="wool", hem=None, smooth=16, trim_cuffs=True, neck_drop=0.0, **kw):
        """Fitted upper with set-in sleeves. Returns the finished surface so
        lapels, belts and straps can be cut from it."""
        f = self.fig
        m = T.top(f, ease, sleeve, cuff, bottom=bottom, sleeve_end=sleeve_end, smooth=smooth)
        m = T.neckline(f, m, neck_drop, dy=neck_dy)
        if open_gap is not None:
            m = T.open_front(f, m, open_gap)
        f.wear(m)
        m = T.unwrap(T.seams(f, m))
        cuffs = lambda p: np.abs(p[:, 0]) > np.abs(f.j("LeftForeArm")[0]) + 0.02
        t = T.edge_distance(m, cuffs) if trim_cuffs else None
        fin = with_rim(m, 0.035, cuffs)
        rest = rim(m, 0.008, only=lambda p: ~cuffs(p))
        if rest is not None:
            fin = T.weld(join([fin, rest]))
        if t is not None:
            t = T.edge_distance(m, cuffs)
            t = _carry(m.v, t, fin.v)
        self.add(fin, fabric, color, dye, hem=hem, trim=t, sleeves=dye, **kw)
        return m

    def tails(self, color, dye, hem_y, opening, vent=0.35, flare=0.10, folds=8, depth=0.013, top_dy=0.014, fabric="wool", hem=None, ease=0.012, trim=True, **kw):
        f = self.fig
        self.split = True
        for i, m in enumerate(T.coat_tails(f, f.waist_y + top_dy, hem_y, opening, vent, ease, flare, folds, depth, seed=self.seed)):
            t = m.v[:, 1] - hem_y if trim else None
            m = with_rim(m, 0.009, lambda p: p[:, 1] < f.waist_y)
            t = m.v[:, 1] - hem_y if trim else None
            self.add(m, fabric, color, dye, hem=hem, trim=t, fall=True, **kw)

    def skirt(self, color, dye, hem_y, flare=0.14, folds=22, depth=0.012, top_dy=0.010, fabric="linen", hem=None, trim=True, ease=0.01, **kw):
        f = self.fig
        m = T.skirt(f, f.waist_y + top_dy, hem_y, ease, flare, folds, depth, seed=self.seed)
        self.last_skirt = m
        fin = with_rim(m, 0.009, lambda p: p[:, 1] < f.waist_y - 0.1)
        self.skirt_at = len(self.pieces)
        return self.add(fin, fabric, color, dye, hem=hem, trim=(fin.v[:, 1] - hem_y) if trim else None, fall=True, **kw)

    def lapels(self, src, color, dye, gap, y0, y1, width=0.062, notch=0.55, hem=None, fabric="wool", lift=0.0045, trim=False, **kw):
        """Notched lapels: the coat surface beside the opening, turned back."""
        def f(m):
            y, x = m.v[:, 1], np.abs(m.v[:, 0])
            s = np.clip((y - y0) / (y1 - y0), 0, 1.3)
            edge = gap(y) + width * np.where(s < notch, np.sin(np.clip(s / notch, 0, 1) * np.pi / 2) ** 0.85, 1.0)
            edge -= width * 0.42 * np.exp(-(((s - notch - 0.07) / 0.045) ** 2)) * (s > notch)  # the notch
            edge -= width * 0.9 * smoothstep(1.0, 1.28, s)
            front = (self.fig.j("Spine1")[2] + 0.0) - m.v[:, 2]
            return np.minimum(np.minimum(edge - x, (y - y0) * 0.5), front)
        lf = lambda p: lift + 0.004 * smoothstep(0, 0.03, np.abs(p.v[:, 0]) - gap(p.v[:, 1]))
        m = patch(src, f(src), lf, 0.007)
        if m is not None:
            t = T.edge_distance(m) if trim else None
            self.add(T.weld(m), fabric, color, dye, hem=hem, trim=t, **kw)

    def pocket(self, src, x, y, w, h, color, dye, hem=None, fabric="wool", flap=0.4, **kw):
        """Patch pocket with a flap, taken from the surface it sits on."""
        for sg in (-1, 1):
            cx = sg * x
            front = np.where(src.normals()[:, 2] < 0.1, 1.0, -1.0) * 0.05
            px, py = src.v[:, 0] - cx, src.v[:, 1] - y
            body = np.minimum.reduce([w / 2 - np.abs(px), h / 2 - np.abs(py), front])
            m = patch(src, body, 0.003, 0.004)
            if m is None:
                continue
            self.add(T.weld(m), fabric, color, dye, hem=hem, **kw)
            fl = np.minimum.reduce([w / 2 + 0.004 - np.abs(px), h / 2 + 0.006 - py,
                                    py - (h / 2 - h * flap) - 0.012 * np.abs(px) / (w / 2), front])
            m = patch(src, fl, 0.0065, 0.005)
            if m is not None:
                self.add(T.weld(m), fabric, color, dye, hem=hem, **kw)

    def belt(self, color=(0.10, 0.06, 0.035), dy=0.012, half=0.024, lift=0.010, buckle=(0.62, 0.45, 0.2), ease=0.004, fabric="leather", dye=False, hem=None):
        f = self.fig
        y = f.waist_y + dy
        P = np.vstack([p for p, _ in f.solid])
        P = P[~np.concatenate([T.borrow_arm(f, p) for p, _ in f.solid])]
        c = f.j("Hips")[[0, 2]]
        a = np.linspace(-np.pi, np.pi, 72, endpoint=False)
        prof = [(-0.004, half), (lift * 0.7, half * 0.96), (lift, half * 0.5), (lift, -half * 0.5), (lift * 0.7, -half * 0.96), (-0.004, -half)]
        r = T.hull_radius(P[(np.abs(P[:, 1] - y) < half + 0.012) & (np.abs(P[:, 0]) < 0.24 * f.scale)], c, a) + ease
        G = np.stack([np.stack([c[0] + (r + o) * np.sin(a), np.full(72, y + u), c[1] - (r + o) * np.cos(a)], 1) for o, u in prof])
        w = np.broadcast_to(0.45 * rig.one("Hips") + 0.55 * rig.one("LowerBack"), (len(prof), 72, rig.NB)).copy()
        m = self.add(T.sheet(G, w, True), fabric, color, dye, hem=hem)
        if buckle is not None:
            zf = c[1] - r[36]
            q = [np.array([sx * 0.024, sy * (half + 0.005), 0]) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1), (1, -1))]
            b = tube(np.array(q)[:5] + [0, y, zf - lift - 0.003], 0.0035, w[0, 0], 6, True, 1.0, up=[0, 0, 1])
            b.uv2 = b.uv * 0.02
            self.add(b, "metal", buckle)
            pin = tube(np.array([[-0.024, y, zf - lift - 0.006], [0.02, y, zf - lift - 0.005]]), 0.0025, w[0, 0], 5)
            pin.uv2 = pin.uv * 0.02
            self.add(pin, "metal", buckle)
        return m

    def buttons(self, src, xs, ys, color, r=0.009, fabric="metal"):
        for x in xs:
            for y in ys:
                self.add(T.button(src, x, y, r), fabric, color)

    def scarf(self, color, dye=False, dy=0.012, thick=0.021, tails=True, length=0.62, fabric="linen", hem=None, back=True):
        """Two loose turns of cloth round the neck with ends down the back."""
        f = self.fig
        n = f.j("Neck")
        rng = np.random.default_rng(self.seed + 5)
        P = np.vstack([p for p, _ in f.solid])
        a = np.linspace(-np.pi, np.pi, 56, endpoint=False)
        for k, (lift, drop, tk, h) in enumerate(((0.014, 0.018, 0.75, 0.027), (-0.008, 0.046, 0.9, 0.032))):
            yc = n[1] + dy + lift - drop * np.cos(a) - 0.012 * np.cos(2 * a) + 0.006 * np.sin(a + k)
            near = P[(np.hypot(P[:, 0], P[:, 2] - n[2]) < 0.16) & (np.abs(P[:, 1] - yc.mean()) < 0.03)]
            r = T.hull_radius(near, n[[0, 2]], a) * 0.5 + 0.5 * np.clip(T.hull_radius(near, n[[0, 2]], a), 0.05, 0.085)
            r = np.convolve(np.r_[r[-3:], r, r[:3]], np.ones(7) / 7, "valid") + thick * tk * 0.5 + 0.012 * np.clip(np.cos(a), 0, 1)
            q = np.linspace(-np.pi, np.pi, 26, endpoint=False)
            ph = rng.uniform(0, 6.28, 3)
            G = []
            for qq in q:
                fold = 1 + 0.17 * np.sin(5 * qq + 1.5 * np.sin(a + ph[0]) + ph[1]) + 0.10 * np.sin(9 * qq - 2 * a + ph[2])
                R = r + thick * tk * fold * np.cos(qq) * (1 + 0.25 * np.cos(a))
                G.append(np.stack([n[0] + R * np.sin(a), yc + h * fold * np.sin(qq) * (1 + 0.2 * np.cos(a)), n[2] - R * np.cos(a)], 1))
            G = np.array(G + G[:1])[::-1]
            t = smoothstep(0.03, -0.05, G[..., 1] - n[1])
            w = (1 - t)[..., None] * (0.75 * rig.one("Neck")[0] + 0.25 * rig.one("Spine1")[0]) + t[..., None] * (0.3 * rig.one("Neck")[0] + 0.7 * rig.one("Spine1")[0])
            self.add(T.sheet(G, w.astype(np.float32), True), fabric, color, dye, hem=hem, soft=True)
        if tails:
            self._scarf_tails(color, dye, n, length, fabric, hem)

    def underskirt(self, color, hem_y, over_y, **kw):
        """Undyed, long, and just inside a skirt that ends at over_y. What that one hides is left out."""
        m = self.skirt(color, False, hem_y, trim=False, ease=0.002, **kw)
        m, spec = clip(m, over_y + 0.11 - m.v[:, 1]), self.pieces[self.skirt_at][1]
        rel = (m.v - self.fig.j("Hips")) * [1, 0, 1]
        m.v -= rel / np.maximum(np.linalg.norm(rel, axis=1, keepdims=True), 1e-6) * 0.014 * smoothstep(over_y - 0.05, over_y + 0.02, m.v[:, 1])[:, None]
        m.c[:, 3] = 0.1  # build_cast.bearings: tucked in
        self.pieces[self.skirt_at] = (m, spec)

    def apron(self, src_skirt, color, width=0.9, drop=0.82, fabric="linen", bib=None):
        """Cloth hung over the front of a skirt, optionally with a bib cut from
        the bodice surface."""
        f = self.fig
        top = f.waist_y - 0.005
        low = top - drop * (top - src_skirt.v[:, 1].min())
        def field(v):
            ang = np.abs(np.arctan2(v[:, 0], -(v[:, 2] - f.j("Hips")[2])))
            return np.minimum.reduce([(width - ang) * 0.2, v[:, 1] - low, top + 0.02 - v[:, 1]])

        m = patch(src_skirt, field(src_skirt.v), 0.0065, 0.004)
        # The skirt stops just inside the apron, or its folds would show through.
        under, spec = self.pieces[self.skirt_at]
        under = clip(under, 0.03 - field(under.v))
        tuck = smoothstep(-0.004, 0.01, field(under.v))
        rel = (under.v - f.j("Hips")) * [1, 0, 1]
        under.v -= rel / np.maximum(np.linalg.norm(rel, axis=1, keepdims=True), 1e-6) * 0.010 * tuck[:, None]
        under.c[:, 3] = 0.1 * tuck  # build_cast.bearings keeps it inside the apron when they are pushed
        self.pieces[self.skirt_at] = (under, spec)
        self.add(T.weld(m), fabric, color, fall=True, over=True, dirt=1.0)
        if bib is not None:
            was, self.option = self.option, 5
            y1 = f.neck_y - 0.17 * f.scale
            g = np.minimum.reduce([0.10 * f.scale - np.abs(bib.v[:, 0]), y1 - bib.v[:, 1], 0.02 - bib.v[:, 2]])
            m = patch(bib, g, 0.006, 0.004)
            if m is not None:
                self.add(T.weld(m), fabric, color)
            x = np.abs(bib.v[:, 0]) - 0.075 * f.scale
            st = patch(bib, np.minimum.reduce([0.011 - np.abs(x), bib.v[:, 1] - y1 + 0.02]), 0.005, 0.004)
            if st is not None:
                self.add(T.weld(st), fabric, color)
            self.option = was

    def shawl(self, src, color, dye=False, fabric="wool", **kw):
        """A three-cornered shawl: over both shoulders, its point down the back, crossed in front."""
        f = self.fig
        x, y, z = np.abs(src.v[:, 0]), src.v[:, 1], src.v[:, 2]
        front = smoothstep(0.02, -0.05, z - f.j("Spine1")[2])
        low = f.neck_y - (0.34 - 0.75 * x) * (1 - front) * f.scale - (0.10 + 0.5 * np.maximum(0.15 - x, 0)) * front * f.scale
        g = np.minimum((y - np.minimum(low, f.neck_y - 0.09)) * 0.8, 0.235 * f.scale - x)
        m = patch(src, g, lambda p: 0.012 + 0.003 * np.cos(p.v[:, 0] * 95) * smoothstep(f.neck_y, f.neck_y - 0.15, p.v[:, 1]), 0.007)
        if m is not None:
            self.add(T.weld(m), fabric, color, dye, soft=True, **kw)

    def strap(self, src, p0, p1, half=0.017, color=(0.12, 0.07, 0.04), below=None):
        """Leather strap over one shoulder: the slice of the coat through two
        points and the body axis."""
        a, b = np.asarray(p0, float), np.asarray(p1, float)
        n = np.cross(b - a, [0, 0, 1.0])
        n /= np.linalg.norm(n)
        d = (src.v - a) @ n
        arm = self.fig.arm_w(src, "Left") + self.fig.arm_w(src, "Right")
        m = patch(src, np.minimum(half - np.abs(d), 0.5 - arm), 0.006, 0.005)
        return self.add(T.weld(m), "leather", color)

    def satchel(self, side=1, color=(0.15, 0.085, 0.045)):
        """A flat bag resting behind the hip."""
        f = self.fig
        w = (0.65 * rig.one("Hips") + 0.35 * rig.one("LowerBack"))[0]
        P = np.vstack([p for p, _ in f.solid])
        ang = side * np.radians(118)
        y = f.waist_y - 0.115
        P = P[(np.abs(P[:, 1] - y) < 0.10) & (np.abs(P[:, 0]) < 0.27)]
        r = T.hull_radius(P, f.j("Hips")[[0, 2]], np.array([ang]))[0] + 0.036
        R = rig.ry(-np.degrees(ang)) @ rig.rx(-4)
        c = np.array([r * np.sin(ang), y, f.j("Hips")[2] - r * np.cos(ang)])
        body = T.place(T.rbox((0.235, 0.185, 0.062), w, 7, 7.0), c, R)
        self.add(body, "leather", color)
        u = np.linspace(-1, 1, 11)
        path = [(0.035, 0.088), (0.012, 0.098), (-0.018, 0.0985), (-0.034, 0.088), (-0.0385, 0.05), (-0.0385, 0.0), (-0.037, -0.045)]
        G = np.array([[(0.121 * x * (1 - 0.10 * smoothstep(3, 6, i) * abs(x) ** 3), yy - 0.018 * (i == 6) * (1 - x * x) * -1 - 0.0, z) for x in u] for i, (z, yy) in enumerate(path)])
        flap = T.sheet(G, np.broadcast_to(w, G.shape[:2] + (rig.NB,)).copy())
        self.add(T.place(with_rim(flap, 0.004), c, R), "leather", tuple(np.array(color) * 0.85))
        for sx in (-0.06, 0.06):
            b = T.place(T.rbox((0.018, 0.075, 0.005), w, 4, 6.0), c + R @ np.array([sx, -0.035, -0.0405]), R)
            self.add(b, "leather", tuple(np.array(color) * 0.6))
            q = T.place(T.rbox((0.024, 0.016, 0.006), w, 4, 6.0), c + R @ np.array([sx, -0.045, -0.043]), R)
            self.add(q, "metal", (0.62, 0.45, 0.2))
        return c, R, w

    def _scarf_tails(self, color, dye, n, length, fabric, hem):
        f = self.fig
        P = np.vstack([p for p, _ in f.solid])
        rng = np.random.default_rng(self.seed + 9)
        for c, sg in (("L", -1), ("R", 1)):
            L = length * (1.0 if sg < 0 else 0.82)
            nv, nu = 22, 15
            G, Tt = np.zeros((nv, nu, 3)), np.zeros((nv, nu))
            ph = rng.uniform(0, 6.28, 2)
            for i, t in enumerate(np.linspace(0, 1, nv)):
                y = n[1] + 0.02 - L * t
                x0 = sg * (0.026 + 0.03 * t)
                k = P[(np.abs(P[:, 1] - y) < 0.03) & (np.abs(P[:, 0] - x0) < 0.07)]
                zb = (k[:, 2].max() if len(k) else n[2] + 0.1) + 0.014 + 0.004 * sg
                hw = 0.034 + 0.032 * smoothstep(0, 0.5, t)
                u = np.linspace(-1, 1, nu)
                z = zb + 0.0065 * (1 - 0.4 * t) * np.cos(7 * u + ph[0]) + 0.004 * np.sin(11 * u + ph[1])
                G[i] = np.stack([x0 + hw * u, np.full(nu, y), z], 1)
                Tt[i] = t
            # The strap must fall in one line; smooth its depth down the back.
            for _ in range(6):
                G[1:-1, :, 2] = np.maximum(G[1:-1, :, 2], 0.5 * (G[:-2, :, 2] + G[2:, :, 2]))
            w = np.zeros((nv, nu, rig.NB), np.float32)
            pos = np.clip(Tt * rig.LINKS - 0.5, 0, rig.LINKS - 1)
            l0 = np.minimum(pos.astype(int), rig.LINKS - 2)
            for l in range(rig.LINKS):
                w[..., I[f"Scarf{c}{l+1}"]] = np.where(l0 == l, 1 - (pos - l0), 0) + np.where(l0 + 1 == l, pos - l0, 0)
                f.J[I[f"Scarf{c}{l+1}"]] = G[int(round(l / rig.LINKS * (nv - 1))), nu // 2]
            hold = smoothstep(0.10, 0.0, Tt)[..., None]
            w = w * (1 - hold) + hold * rig.one("Spine1")[0]
            self.add(T.sheet(G, w, False, flip=True), fabric, color, dye, hem=hem, soft=True, ends=True)


def _carry(src, val, dst):
    from scipy.spatial import cKDTree
    d, i = cKDTree(src).query(dst)
    return np.where(d < 1e-3, val[i], val[i] + d)
