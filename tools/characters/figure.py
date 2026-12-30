"""A shaped, posed-for-tailoring body plus the measurements garments need."""
from functools import lru_cache

import numpy as np
from scipy.spatial import cKDTree

import mh_data as mh
import rig
from mesh import Mesh, clip, from_quads, join, subdivide

I = rig.INDEX


@lru_cache(maxsize=1)
def reference_joints():
    """Bone directions everyone shares at rest: the stock A-pose with the legs
    brought under the hips so skirts hang narrow."""
    v = mh.shape(dict(gender=0.6, age=0.5, muscle=0.5, weight=0.5))
    J = rig.joints(v)
    local = {}
    for s, *_, sg in rig.SIDES:
        hip, knee, ank = (J[I[s + b]] for b in ("UpLeg", "Leg", "Foot"))
        a = rig.rot_between(knee - hip, np.array([sg * 0.022, -0.385, -0.012]))
        b = rig.rot_between(ank - knee, np.array([sg * 0.012, -0.42, 0.022]))
        local[s + "UpLeg"] = a
        local[s + "Leg"] = a.T @ b
        # Keep the soles flat and toes turned out a little.
        local[s + "Foot"] = b.T @ rig.ry(-sg * 4)
    return rig.fk(J, local)[1]


def loop_field(p, a, b):
    """Position of points along the axis a->b in units of its length."""
    d = b - a
    return (p - a) @ d / (d @ d)


class Figure:
    def __init__(self, name, height, macros, details=None, sole=0.018):
        self.name = name
        ref = reference_joints()
        v = mh.shape(macros, details)
        J = rig.joints(v)
        v = rig.canonical(v, J, ref)
        body = v[:13380]
        s = (height - sole) / (body[:, 1].max() - body[:, 1].min())
        v = v * s
        v[:, 1] += sole - v[:13380, 1].min()
        mid = rig.joints(v)[0]
        v[:, 2] -= mid[2]
        self.v, self.scale, self.height, self.sole = v, s, height, sole
        self.J = rig.joints(v)
        self.W = rig.base_weights()
        b = mh.base()
        f = b.group_faces("body")
        self.body = from_quads(v, b.faces[f], self.W, b.vt[b.fuv[f]])
        n = np.zeros_like(v)
        p = v[b.faces[f]]
        fn = np.cross(p[:, 2] - p[:, 0], p[:, 3] - p[:, 1])
        for k in range(4):
            np.add.at(n, b.faces[f][:, k], fn)
        self.n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        self.solid = [(v[:13380], self.n[:13380])]
        self._landmarks()

    def j(self, n):
        return self.J[I[n]]

    def _landmarks(self):
        v = self.v[:13380]
        eye = 0.5 * (self.j("LeftEye") + self.j("RightEye"))
        self.eye = eye
        self.crown = v[:, 1].max()
        front = v[(np.abs(v[:, 0]) < 0.006) & (v[:, 1] > eye[1] - 0.16) & (v[:, 1] < eye[1] - 0.05)]
        z0 = front[:, 2].min()
        chin = front[front[:, 2] < z0 + 0.022]
        self.chin = chin[np.argmin(chin[:, 1])]
        head = v[(v[:, 1] > eye[1] + 0.01)]
        self.head_c = np.array([0, eye[1] + 0.012, 0.5 * (head[:, 2].min() + head[:, 2].max())])
        self.head_r = np.array([np.abs(head[:, 0]).max(), self.crown - self.head_c[1], 0.5 * np.ptp(head[:, 2])])
        self.neck_y = self.j("Neck")[1]
        self.waist_y = self.j("LowerBack")[1] + 0.045 * self.scale

    # --- surfaces -----------------------------------------------------------
    def layer(self, subdiv=1, smooth=6):
        """The smooth body-stocking helper mesh: the pattern block for cloth."""
        b = mh.base()
        f = b.group_faces("helper-tights")
        m = from_quads(self.v, b.faces[f], self.W, None)
        m = subdivide(m, subdiv)
        m.smooth(smooth, 0.5)
        return m

    def clear(self, m, gap, rounds=3, mask=None, relax=0.35):
        """Push a garment out until it clears everything under it by `gap`
        metres (scalar or per vertex), relaxing between rounds."""
        P = np.vstack([p for p, _ in self.solid])
        N = np.vstack([n for _, n in self.solid])
        tree = cKDTree(P)
        for r in range(rounds):
            d, i = tree.query(m.v, k=4)
            h = ((m.v[:, None] - P[i]) * N[i]).sum(-1)
            near = d < d[:, :1] + 0.012
            h = np.where(near, h, 9).min(1)
            nn = N[i[:, 0]]
            push = np.clip(gap - h, 0, 0.05)
            if mask is not None:
                push = push * mask
            m.v += nn * push[:, None]
            if r < rounds - 1:
                m.smooth(1, relax)
        return m

    def wear(self, m):
        """Later garments must clear this one too."""
        self.solid.append((m.v.copy(), m.normals()))

    # --- fields on any points -------------------------------------------------
    def arm_s(self, p, side):
        """0 shoulder, 1 elbow, 2 wrist."""
        a, b, c = self.j(side + "Arm"), self.j(side + "ForeArm"), self.j(side + "Hand")
        s1, s2 = loop_field(p, a, b), loop_field(p, b, c)
        return np.where(s2 > 0, 1 + s2, np.minimum(s1, 1.0))

    def arm_w(self, m, side):
        ix = [i for i, n in enumerate(rig.NAMES) if n.startswith(side) and any(
            k in n for k in ("Arm", "Hand") + rig.FINGERS) ]
        return m.w[:, ix].sum(1)

    def leg_w(self, m, side):
        return m.w[:, [I[side + b] for b in ("UpLeg", "Leg", "Foot", "ToeBase")]].sum(1)

    def leg_s(self, p, side):
        """0 hip, 1 knee, 2 ankle."""
        a, b, c = self.j(side + "UpLeg"), self.j(side + "Leg"), self.j(side + "Foot")
        s1, s2 = loop_field(p, a, b), loop_field(p, b, c)
        return np.where(s2 > 0, 1 + s2, np.minimum(s1, 1.0))

    # --- visible skin ---------------------------------------------------------
    def _island(self, name, mask=None):
        b = mh.base()
        f = np.nonzero(b.island == name)[0]
        if mask is not None:
            f = f[mask(self.v[b.faces[f]].mean(1))]
        return from_quads(self.v, b.faces[f], self.W, b.vt[b.fuv[f]].copy())

    def head_mesh(self, neck_drop=0.045):
        """Head, and the throat below it as a second chart."""
        head = join([self._island("head"), self._island("mouth")])
        head.part[:] = 0
        n = self.j("Neck")
        lo = self._island("body", lambda c: (c[:, 1] > n[1] - 0.1) & (np.hypot(c[:, 0], c[:, 2] - n[2]) < 0.13))
        r = np.hypot(lo.v[:, 0], lo.v[:, 2] - n[2])
        # A sloped cut that follows the collar: lower in front than behind.
        cut = lo.v[:, 1] - (n[1] - neck_drop + 0.35 * (lo.v[:, 2] - n[2]))
        return head, clip(lo, np.minimum(cut, 0.1 * self.scale - r))

    def hand_mesh(self, side, sleeve=0.05):
        h = self._island("handL" if side == "Left" else "handR")
        if h.uv[..., 0].mean() > 0.56:  # both hands share the same texels
            h.uv[..., 0] = 0.562 * 2 - h.uv[..., 0]
        a, c = self.j(side + "ForeArm"), self.j(side + "Hand")
        L = np.linalg.norm(c - a)
        w = self._island("body", lambda p: np.linalg.norm(p - c, axis=1) < sleeve + 0.05)
        w.uv[:] = (0.40, 0.17)
        w = clip(w, self.arm_s(w.v, side) - (2 - sleeve / L))
        m = join([h, w])
        m.part[:] = 0
        return m

    def eye_mesh(self, side, seg=14, rings=9):
        """Eyeball with a gentle corneal bulge; uv is a flat map of the front."""
        b = mh.base()
        h = self.v[b.vgroups["helper-l-eye" if side == "Left" else "helper-r-eye"]]
        c = 0.5 * (h.min(0) + h.max(0))
        r = 0.5 * np.ptp(h[:, 0])
        th = np.linspace(0, np.pi * 0.62, rings) ** 1.0
        ph = np.linspace(0, 2 * np.pi, seg, endpoint=False)
        rr = r * (1 + 0.055 * np.clip(1 - th / 0.5, 0, 1) ** 1.2)
        P = np.stack([rr[:, None] * np.sin(th)[:, None] * np.cos(ph)[None], rr[:, None] * np.sin(th)[:, None] * np.sin(ph)[None],
                      np.repeat(-(rr * np.cos(th))[:, None], seg, 1)], -1) + c
        i = np.arange(rings * seg).reshape(rings, seg)
        q = np.stack([i[:-1], i[1:], np.roll(i[1:], -1, 1), np.roll(i[:-1], -1, 1)], -1).reshape(-1, 4)[:, ::-1]
        uvp = 0.5 + 0.5 * (th / (np.pi * 0.62))[:, None, None] * np.stack([np.cos(ph), np.sin(ph)], -1)[None]
        m = from_quads(P.reshape(-1, 3), q, rig.one(side + "Eye", rings * seg), uvp.reshape(-1, 2)[q])
        self.eye_c = getattr(self, "eye_c", {}) | {side: (c, r)}
        return m
