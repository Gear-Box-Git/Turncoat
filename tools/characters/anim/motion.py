"""Clips as arrays, rotation helpers, limb solving and cloth follow-through."""
import os
import sys

import numpy as np
from scipy.spatial.transform import Rotation as Rot

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import rig
from figure import Figure

I = rig.INDEX
FPS = 30
# The proportions every clip is made for (Ilo). Other figures replay the
# rotations and scale the hip travel by their hip height.
FIG = Figure("ilo", 1.76, dict(gender=1, age=0.44, muscle=0.58, weight=0.42, race={"african": 1.0}))
J = FIG.J.copy()
HIP = J[0].copy()
CORE = [n for n in rig.NAMES if not n.startswith(("Coat", "Scarf"))]
SG = {"Left": -1.0, "Right": 1.0}


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def frame(a, b):
    """Rotation whose first axis is a and second is b made square to it."""
    a = unit(a)
    b = unit(b - (a * b).sum(-1, keepdims=True) * a)
    return np.stack([a, b, np.cross(a, b)], -1)


def slerp_to(R, k):
    """R raised to the power k (k 0..1)."""
    return Rot.from_rotvec(Rot.from_matrix(R).as_rotvec() * k).as_matrix()


def euler(p, y, r):
    """Degrees: p forward pitch (nod down positive), y yaw to the left, r roll to the right."""
    p, y, r = (np.radians(np.asarray(x, float)) for x in (p, y, r))
    return Rot.from_euler("YXZ", np.stack(np.broadcast_arrays(y, -p, -r), -1)).as_matrix()


class Clip:
    """rot: {bone: (T,3,3)} local rotations; hips: (T,3)."""

    def __init__(self, T, loop=False, speed=0.0, source="authored"):
        self.T, self.loop, self.speed, self.source = T, loop, speed, source
        self.rot = {n: np.tile(np.eye(3), (T, 1, 1)) for n in CORE}
        self.hips = np.tile(HIP, (T, 1))
        self.wind = np.array([0, 0, speed])  # air moving past, for cloth
        self.events = {}

    def fk(self):
        G, P = {}, {}
        for n in CORE:
            q = rig.PARENT[I[n]]
            if q < 0:
                G[n], P[n] = self.rot[n], self.hips
            else:
                p = rig.NAMES[q]
                G[n] = G[p] @ self.rot[n]
                P[n] = P[p] + G[p] @ (J[I[n]] - J[q])
        return G, P

    @property
    def seconds(self):
        return (self.T if self.loop else self.T - 1) / FPS


# --- rest frames -----------------------------------------------------------------
HAND0, HINGE0 = {}, {}
for _s in SG:
    _f = unit(J[I[_s + "Middle1"]] - J[I[_s + "Hand"]])
    _t = J[I[_s + "Index1"]] - J[I[_s + "Pinky1"]]
    _n = unit(np.cross(_f, _t)) * -SG[_s]  # out of the palm
    HAND0[_s] = (_f, _n)
    HINGE0[_s] = unit(np.cross(J[I[_s + "ForeArm"]] - J[I[_s + "Arm"]], J[I[_s + "Hand"]] - J[I[_s + "ForeArm"]]))


def two_bone(root, target, l1, l2, pole):
    """Middle joint for a limb reaching a target, bending towards pole. Returns
    the joint, the reached end and the bend normal."""
    d = target - root
    D = np.linalg.norm(d, axis=-1, keepdims=True)
    lim = (l1 + l2) * 0.9995
    dn = d / np.maximum(D, 1e-9)
    D = np.clip(D, abs(l1 - l2) * 1.02 + 1e-4, lim)
    a = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
    h = np.sqrt(np.maximum(l1 * l1 - a * a, 0))
    p = pole - (pole * dn).sum(-1, keepdims=True) * dn
    p = unit(p)
    mid = root + dn * a + p * h
    return mid, root + dn * D, unit(np.cross(p, dn))


def solve_arm(c, G, P, s, target, fdir, palm, pole):
    """Set the arm so the wrist reaches target with the given hand attitude."""
    a, f, h = J[I[s + "Arm"]], J[I[s + "ForeArm"]], J[I[s + "Hand"]]
    l1, l2 = np.linalg.norm(f - a), np.linalg.norm(h - f)
    root = P[s + "Arm"]
    mid, end, _ = two_bone(root, target, l1, l2, pole)
    hinge = np.cross(pole, end - root)
    G1 = frame(mid - root, hinge) @ frame(f - a, HINGE0[s]).T
    G2 = frame(end - mid, hinge) @ frame(h - f, HINGE0[s]).T
    G3 = frame(fdir, palm) @ frame(*HAND0[s]).T
    set_arm(c, G, s, G1, G2, G3)


def set_arm(c, G, s, G1, G2, G3):
    """Write arm rotations, spreading twist so wrists and shoulders do not wring."""
    c.rot[s + "Arm"] = np.swapaxes(G[s + "Shoulder"], -1, -2) @ G1
    c.rot[s + "ForeArm"] = np.swapaxes(G1, -1, -2) @ G2
    ax = unit(J[I[s + "Hand"]] - J[I[s + "ForeArm"]])
    rel = np.swapaxes(G2, -1, -2) @ G3
    tw = twist_about(rel, ax) * 0.55
    c.rot[s + "ForeArmTwist"] = Rot.from_rotvec(tw[:, None] * ax).as_matrix()
    c.rot[s + "Hand"] = np.swapaxes(c.rot[s + "ForeArmTwist"], -1, -2) @ rel
    ax = unit(J[I[s + "ForeArm"]] - J[I[s + "Arm"]])
    tw = -twist_about(c.rot[s + "Arm"], ax) * 0.6
    c.rot[s + "ArmTwist"] = Rot.from_rotvec(tw[:, None] * ax).as_matrix()


def twist_about(R, ax):
    q = Rot.from_matrix(R).as_quat()
    a = 2 * np.arctan2(q[:, :3] @ ax, q[:, 3])
    return (a + np.pi) % (2 * np.pi) - np.pi


def solve_leg(c, G, P, s, ankle, foot, pole):
    """Ankle position, foot rotation (global) and knee direction."""
    a, k, f = J[I[s + "UpLeg"]], J[I[s + "Leg"]], J[I[s + "Foot"]]
    l1, l2 = np.linalg.norm(k - a), np.linalg.norm(f - k)
    root = P[s + "UpLeg"]
    mid, end, _ = two_bone(root, ankle, l1, l2, pole)
    fwd = np.array([0, 0, -1.0])
    G1 = frame(mid - root, pole) @ frame(k - a, fwd).T
    G2 = frame(end - mid, _shin_front(mid - root, end - mid, pole)) @ frame(f - k, fwd).T
    c.rot[s + "UpLeg"] = np.swapaxes(G["Hips"], -1, -2) @ G1
    c.rot[s + "Leg"] = np.swapaxes(G1, -1, -2) @ G2
    c.rot[s + "Foot"] = np.swapaxes(G2, -1, -2) @ foot


def _shin_front(th, sh, pole):
    """Front of the shin: the pole carried round the knee."""
    side = np.cross(unit(th), pole)
    return np.cross(side, unit(sh))


def sole_points(G, P, s):
    """Heel and toe-tip contact points of a shoe."""
    a, t = J[I[s + "Foot"]], J[I[s + "ToeBase"]]
    heel = P[s + "Foot"] + G[s + "Foot"] @ (np.array([a[0], 0.0, a[2] + 0.045]) - a)
    toe = P[s + "ToeBase"] + G[s + "ToeBase"] @ (np.array([t[0], 0.0, t[2] - 0.055]) - t)
    ball = P[s + "ToeBase"] + G[s + "ToeBase"] @ (np.array([t[0], 0.0, t[2]]) - t)
    return heel, ball, toe


def curl(c, s, amount, spread=0.0, thumb=None):
    """Finger curl 0 (flat) .. 1 (fist); scalar or per frame."""
    amount = np.broadcast_to(np.asarray(amount, float), (c.T,))
    f, n = HAND0[s]
    ax = unit(np.cross(f, n))
    for i, fn in enumerate(("Index", "Middle", "Ring", "Pinky")):
        for k, deg in ((1, 68), (2, 88), (3, 52)):
            base = -14 if k == 1 else -10  # the rest hand is already a little curled
            ang = np.radians(base + (deg - base) * np.clip(amount * (1 + 0.05 * i), 0, 1.1))
            r = Rot.from_rotvec(ang[:, None] * ax).as_matrix()
            if k == 1 and spread:
                r = Rot.from_rotvec(np.radians(spread * (1.5 - i)) * n * SG[s]).as_matrix()[None] @ r
            c.rot[f"{s}{fn}{k}"] = r
    t = amount if thumb is None else np.broadcast_to(np.asarray(thumb, float), (c.T,))
    td = unit(J[I[s + "Thumb3"]] - J[I[s + "Thumb1"]])
    tax = unit(np.cross(td, unit(0.55 * n + 0.45 * (J[I[s + "Pinky1"]] - J[I[s + "Thumb1"]]) / 0.09)))
    for k, deg in ((1, 26), (2, 34), (3, 42)):
        c.rot[f"{s}Thumb{k}"] = Rot.from_rotvec(np.radians(deg * t)[:, None] * tax).as_matrix()


# --- cloth -----------------------------------------------------------------------
def drape(c, wind_gain=1.0, rounds=3, stride=False):
    """Follow-through for coat and scarf chains: a small particle solve against
    the legs and trunk, run round the loop until it repeats, then baked.
    stride: walking and running. The cloth then swings mostly by its own weight, and
    drape.gdshaderinc lays it over the leg or parts it; else it rides on the thighs."""
    G, P = c.fk()
    T = c.T
    sub = 4
    dt = 1 / FPS / sub
    from scipy.ndimage import gaussian_filter1d
    # Side panels hang between front and back ones, so those are solved first.
    chains = [f"Coat{k}" for k in ("FL", "FR", "BL", "BR", "SL", "SR")] + ["ScarfL", "ScarfR"]
    solved = {}
    reps = rounds if c.loop else 1
    pre = 14
    seq = list(range(T)) * reps if c.loop else [0] * pre + list(range(T))
    caps = []
    for s in SG:
        caps += [(s + "UpLeg", s + "Leg", 0.098, 0.080), (s + "Leg", s + "Foot", 0.076, 0.070)]
    trunk = [("Hips", "Spine1", 0.150, 0.150), ("Spine1", "Neck", 0.145, 0.10)]
    rng = np.random.default_rng(5)
    out = {}
    for name in chains:
        scarf = name.startswith("Scarf")
        anchor = "Spine1" if scarf else "Hips"
        ids = [I[f"{name}{k+1}"] for k in range(rig.LINKS)]
        rest = [J[i] for i in ids]
        rest.append(rest[-1] + (rest[-1] - rest[-2]))
        rest = np.array(rest)
        L = np.linalg.norm(np.diff(rest, axis=0), axis=1)
        A = J[I[anchor]]
        x = None
        if name in ("CoatSL", "CoatSR"):
            f_, b_ = solved["CoatF" + name[5]], solved["CoatB" + name[5]]
            o = P[anchor][:, None] + np.einsum("tij,kj->tki", G[anchor], rest - A)
            side = "Left" if name[5] == "L" else "Right"
            mean = o + 0.5 * (f_[0] - f_[1]) + 0.5 * (b_[0] - b_[1])
            # A side panel rides on its thigh, or the leg would come through it,
            # and below the knee hangs between the front and the back.
            own = 0.65 if stride else 0.12
            X = own * mean + (1 - own) * _ride(P, G[anchor], side, rest, mean)
            for m in range(rig.LINKS):
                d = X[:, m + 1] - X[:, m]
                X[:, m + 1] = X[:, m] + unit(d) * L[m]
            _bake(c, G, out, name, anchor, rest, X)
            continue
        rec = np.zeros((len(seq), rig.LINKS + 1, 3))
        ph = rng.uniform(0, 6.28, 2)
        for f, i in enumerate(seq):
            nxt = seq[min(f + 1, len(seq) - 1)]
            for u in range(sub):
                a = u / sub
                g = G[anchor][i]
                o = P[anchor][i] * (1 - a) + P[anchor][nxt] * a
                if c.loop and nxt < i:
                    o = P[anchor][i]
                goal = o + (rest - A) @ g.T
                if x is None:
                    x = goal.copy()
                    v = np.zeros_like(x)
                tm = (f + a) / FPS
                flap = 1 + 0.35 * np.sin(tm * 11 + ph[0]) + 0.22 * np.sin(tm * 19 + ph[1])
                W = np.asarray(c.wind, float) * (0.75 if scarf else 0.40) * wind_gain
                W = W * np.array([1, 1, flap]) + np.array([0.5 * np.sin(tm * 9 + ph[1]) * (np.linalg.norm(c.wind) > 1), np.linalg.norm(W) * 0.10 * flap, 0])
                v[1:] += dt * (np.array([0, -9.8, 0]) + (5.0 if scarf else 6.5) * (W - v[1:]))
                k = 7.0 if scarf else 26.0  # cloth prefers its cut shape
                v[1:] += dt * k * (goal[1:] - x[1:]) * np.array([1.0, 0.65, 0.5 if scarf else 0.45])
                q = x + v * dt
                q[0] = goal[0]
                q[1:2] = goal[1:2] * (0.35 if not scarf else 0.15) + q[1:2] * (0.65 if not scarf else 0.85)
                for _ in range(3):
                    for m in range(rig.LINKS):
                        d = q[m + 1] - q[m]
                        q[m + 1] = q[m] + d * (L[m] / max(np.linalg.norm(d), 1e-6))
                    for b0, b1, r0, r1 in (trunk if scarf else [] if stride and name[4] == "F" else caps):
                        p0, p1 = P[b0][i], P[b1][i]
                        e = p1 - p0
                        s_ = np.clip((q[1:] - p0) @ e / (e @ e), 0, 1)
                        n = q[1:] - (p0 + s_[:, None] * e)
                        if not scarf and not name[5:].startswith("S"):
                            # Panels stay on their own side of the leg they cover.
                            want = np.array([0, 0, -1.0 if name[4] == "F" else 1.0]) @ g.T
                            along = n @ want
                            n = n + np.maximum(0, 0.03 - along)[:, None] * want
                        r = r0 + (r1 - r0) * s_ + (0.012 if not scarf else 0.0)
                        dist = np.linalg.norm(n, axis=1)
                        push = np.maximum(0, r - dist)
                        q[1:] += (n / np.maximum(dist, 1e-6)[:, None]) * push[:, None]
                    q[1:, 1] = np.maximum(q[1:, 1], 0.03)
                v = (q - x) / dt * 0.985
                sp = np.linalg.norm(v, axis=1, keepdims=True)
                v *= np.minimum(1, (9.0 if scarf else 5.0) / np.maximum(sp, 1e-6))
                x = q
            rec[f] = x
        X = rec[-T:]
        if c.loop:  # close what is left of the seam
            gap = rec[-1] + (rec[-1] - rec[-2]) - X[0]
            w = np.linspace(0, 1, T)[:, None, None] ** 2
            X = X - gap[None] * w
        X = X - P[anchor][:, None]
        X = gaussian_filter1d(X, 0.8 if scarf else 1.3, axis=0, mode="wrap" if c.loop else "nearest") + P[anchor][:, None]
        if not scarf:
            side = "Left" if name[5] == "L" else "Right"
            th = np.einsum("tji,tj->ti", G[anchor], unit(P[side + "Leg"] - P[side + "UpLeg"]))
            ang = np.degrees(np.arctan2(-th[:, 2] if name[4] == "F" else th[:, 2], -th[:, 1]))
            k = np.clip((ang - 1) / 12, 0, 1)
            k = gaussian_filter1d(k * k * (3 - 2 * k), 1.0, mode="wrap" if c.loop else "nearest")[:, None, None] * ((0.25 if name[4] == "F" else 0.45) if stride else 0.92)
            X = X * (1 - k) + k * _ride(P, G[anchor], side, rest, X)
            if stride:  # left and right never swing across each other, or a skirt pleats between the knees
                loc = np.einsum("tji,tkj->tki", G[anchor], X - P[anchor][:, None])
                sg = np.sign(rest[0, 0] - A[0])
                want = (rest - A)[None, :, 0] * sg
                loc[..., 0] = sg * np.maximum(loc[..., 0] * sg, want)
                X = P[anchor][:, None] + np.einsum("tij,tkj->tki", G[anchor], loc)
            for m in range(rig.LINKS):
                X[:, m + 1] = X[:, m] + unit(X[:, m + 1] - X[:, m]) * L[m]
            X = _limit(X, 50.0 if stride else 66.0 if name[4] == "B" else 100.0)
            solved[name] = (X, P[anchor][:, None] + np.einsum("tij,kj->tki", G[anchor], rest - A))
        _bake(c, G, out, name, anchor, rest, X)


def _ride(P, Ga, side, rest, X):
    """Where a panel goes when it lies on the thigh; past the knee it falls."""
    hip, knee = P[side + "UpLeg"], P[side + "Leg"]
    th = unit(knee - hip)
    reach = np.linalg.norm(knee - hip, axis=-1).mean()
    h0 = J[I[side + "UpLeg"]]
    out = X.copy()
    # Turn the panel's own offset from the leg with the thigh.
    turn = _aim_many(np.einsum("tij,j->ti", Ga, unit(J[I[side + "Leg"]] - h0)), th)
    for m in range(1, rig.LINKS + 1):
        s_ = h0[1] - rest[m][1]
        off = np.einsum("tij,tj->ti", turn, np.einsum("tij,j->ti", Ga, (rest[m] - h0) * [1.05, 0, 1.12]))
        on = hip + th * np.clip(s_, -0.1, reach)[..., None] + off
        rem = max(0.0, s_ - reach)
        if rem > 0:
            on = on + rem * unit(0.6 * unit(X[:, m] - X[:, m - 1]) + np.array([0, -0.5, 0]))
        out[:, m] = on
    return out


def _aim_many(a, b):
    q = np.c_[np.cross(a, b), 1 + (a * b).sum(-1)]
    return Rot.from_quat(q / np.linalg.norm(q, axis=1, keepdims=True)).as_matrix()


def _limit(X, deg):
    """Heavy cloth never lifts beyond an angle from hanging."""
    X = X.copy()
    m = np.cos(np.radians(deg))
    old = X.copy()
    for k in range(1, X.shape[1]):
        d = old[:, k] - old[:, k - 1]
        L = np.linalg.norm(d, axis=-1, keepdims=True)
        d = d / L
        hor = d * [1, 0, 1]
        hn = np.maximum(np.linalg.norm(hor, axis=-1, keepdims=True), 1e-6)
        over = -d[:, 1:2] < m
        lim = hor / hn * np.sqrt(1 - m * m) + np.array([0, -m, 0])
        X[:, k] = X[:, k - 1] + np.where(over, lim, d) * L
    return X


def _bake(c, G, out, name, anchor, rest, X):
    for m in range(rig.LINKS):
        par = G[anchor] if m == 0 else out[f"{name}{m}_g"]
        d0 = unit(rest[m + 1] - rest[m])
        d1 = np.einsum("tji,tj->ti", par, X[:, m + 1] - X[:, m])
        R = _aim(d0, unit(d1))
        c.rot[f"{name}{m+1}"] = R
        out[f"{name}{m+1}_g"] = par @ R


def _aim(a, b):
    """Shortest rotations from a fixed direction to many."""
    c = np.cross(a[None], b)
    w = 1 + b @ a
    q = np.c_[c, w]
    q /= np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-9)
    return Rot.from_quat(q).as_matrix()
