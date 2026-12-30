"""Keyed poses. A key names where hips, hands and feet are and which way the
spine and head turn; limbs are solved per frame, so contacts stay put between
keys. Positions are (out, up, forward) metres, angles are degrees."""
import numpy as np
from scipy.interpolate import PchipInterpolator

import motion as M
from motion import FPS, HIP, I, J, SG, Clip, euler, unit

ANK = J[I["LeftFoot"]][1]
# Spaces: w world (origin on the floor under the hips), h hips, c chest (hands
# are then measured from the shoulder joint).
BASE = {
    "hips": (0, 0, 0), "hr": (0, 0, 0), "spine": (0, 0, 0), "head": (0, 0, 0), "shrug": (0, 0),
    "hand": ("c", 0.085, -0.515, 0.05), "fd": ("c", 0.02, -1, 0.10), "pn": ("c", -1, 0, -0.05), "el": ("c", 0.35, -0.1, -1), "curl": 0.28,
    "foot": ("w", 0.105, ANK, 0.0), "fr": ("w", 0, 9), "kn": ("w", 0.10, 0, 1), "toe": 0,
    "jaw": 0, "lid": 0,
}
TWO = ("hand", "fd", "pn", "el", "curl", "foot", "fr", "kn", "toe")


def key(t, base=None, **kw):
    """Limb values may be given for both sides (hand=...) or one (hand_l=...)."""
    k = dict(BASE)
    for d in (base or {}, kw):
        for n, v in d.items():
            if n[-2:] in ("_l", "_r") and n[:-2] in TWO:
                k[n] = v
            else:
                k[n] = v
                if n in TWO:
                    k.pop(n + "_l", None)
                    k.pop(n + "_r", None)
    k["t"] = t
    return k


def _val(k, n, s):
    return k.get(f"{n}_{'l' if s == 'Left' else 'r'}", k[n])


def weights(times, length, loop, T):
    """(T, K) blend weights: smooth, no overshoot, still at the extremes."""
    t = np.arange(T) / FPS
    K = len(times)
    eye = np.eye(K)
    if loop:
        tt = np.r_[np.array(times) - length, times, np.array(times) + length]
        w = PchipInterpolator(tt, np.vstack([eye] * 3))(t)
        return w / w.sum(1, keepdims=True)
    if K == 1:
        return np.ones((T, 1))
    w = PchipInterpolator(times, eye)(np.clip(t, times[0], times[-1]))
    return w / w.sum(1, keepdims=True)  # monotone slopes do not add up to one by themselves


def make(length, keys, loop=False, wobble=None, speed=0.0, wind=None, ground=False):
    """Build a clip. wobble: {(name, axis): (amplitude, cycles, phase)}."""
    T = int(round(length * FPS)) + (0 if loop else 1)
    c = Clip(T, loop, speed)
    c.wind = np.array([0, 0, speed]) if wind is None else np.array(wind, float)
    W = weights([k["t"] for k in keys], length, loop, T)
    ph = np.arange(T) / (length * FPS) * 2 * np.pi

    def mix(n):
        v = W @ np.array([np.atleast_1d(np.asarray(k[n], float)) for k in keys])
        for (name, ax), (amp, cyc, p) in (wobble or {}).items():
            if name == n:
                v[:, ax] += amp * np.sin(cyc * ph + p)
        return v

    h, hr, sp, hd = mix("hips"), mix("hr"), mix("spine"), mix("head")
    c.hips = HIP + np.c_[h[:, 0], h[:, 1], -h[:, 2]]
    c.rot["Hips"] = euler(*hr.T)
    for n, f in (("LowerBack", 0.30), ("Spine", 0.35), ("Spine1", 0.35)):
        c.rot[n] = euler(*(sp * f).T)
    c.rot["Neck"] = euler(*(hd * 0.45).T)
    c.rot["Head"] = euler(*(hd * 0.55).T)
    c.rot["Jaw"] = euler(mix("jaw")[:, 0], 0, 0)
    for s in SG:
        c.rot[s + "Lid"] = euler(mix("lid")[:, 0], 0, 0)
    shr = mix("shrug")
    for s, sg in SG.items():
        c.rot[s + "Shoulder"] = euler(0, -sg * -shr[:, 1], -sg * -shr[:, 0] * -1)
    G, P = c.fk()

    def space(sp_, s):
        if sp_ == "w":
            return np.zeros((T, 3)), np.tile(np.eye(3), (T, 1, 1))
        if sp_ == "h":
            return P["Hips"], G["Hips"]
        return P[s + "Arm"], G["Spine1"]

    def point(n, s, direction=False):
        out = np.zeros((T, 3))
        for i, k in enumerate(keys):
            sp_, *v = _val(k, n, s)
            o, R = space(sp_, s)
            q = R @ np.array([SG[s] * v[0], v[1], -v[2]])
            out += W[:, i:i + 1] * (q if direction else o + q)
        return unit(out) if direction else out

    for s, sg in SG.items():
        M.solve_arm(c, G, P, s, point("hand", s), point("fd", s, True), point("pn", s, True), point("el", s, True))
        cu = W @ np.array([_val(k, "curl", s) for k in keys], float)
        M.curl(c, s, cu)
        ankle = point("foot", s)
        fr = np.zeros((T, 3, 3))
        for i, k in enumerate(keys):
            sp_, p, y = _val(k, "fr", s)
            fr += W[:, i, None, None] * (space(sp_, s)[1] @ euler(p, -sg * -y * -1, 0))
        u, _, vt = np.linalg.svd(fr)
        fr = u @ vt
        toe = W @ np.array([_val(k, "toe", s) for k in keys], float)
        if ground:
            # The sole may not sink: raise the ankle as the heel lifts.
            a, b = J[I[s + "Foot"]], J[I[s + "ToeBase"]]
            pts = np.array([[a[0], 0, a[2] + 0.045], [b[0], 0, b[2]]]) - a
            low = (ankle[:, None] + np.einsum("tij,kj->tki", fr, pts))[..., 1].min(1)
            ankle[:, 1] += np.maximum(0, -low)
        M.solve_leg(c, G, P, s, ankle, fr, point("kn", s, True))
        c.rot[s + "ToeBase"] = euler(-toe, 0, 0)
    return c


def overlay(c, keys, bones=None, length=None):
    """Replace the arms (and add to the spine) of an existing clip, e.g. carrying
    while walking. Hands are solved against the moving chest."""
    T = c.T
    L = length or T / FPS
    W = weights([k["t"] for k in keys], L, c.loop, T)
    sp = W @ np.array([k["spine"] for k in keys], float)
    hd = W @ np.array([k["head"] for k in keys], float)
    c.rot["Spine"] = c.rot["Spine"] @ euler(*(sp * 0.5).T)
    c.rot["Spine1"] = c.rot["Spine1"] @ euler(*(sp * 0.5).T)
    c.rot["Head"] = c.rot["Head"] @ euler(*hd.T)
    G, P = c.fk()
    for s in SG if bones is None else bones:
        def pt(n, direction):
            out = np.zeros((T, 3))
            for i, k in enumerate(keys):
                sp_, *v = _val(k, n, s)
                o, R = {"c": (P[s + "Arm"], G["Spine1"]), "h": (P["Hips"], G["Hips"]), "w": (0 * P["Hips"], np.tile(np.eye(3), (T, 1, 1)))}[sp_]
                q = R @ np.array([SG[s] * v[0], v[1], -v[2]])
                out += W[:, i:i + 1] * (q if direction else o + q)
            return unit(out) if direction else out
        M.solve_arm(c, G, P, s, pt("hand", False), pt("fd", True), pt("pn", True), pt("el", True))
        M.curl(c, s, W @ np.array([_val(k, "curl", s) for k in keys], float))
    return c
