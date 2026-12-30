"""CMU motion capture: read BVH, put it on our skeleton, make clean loops."""
import os
import subprocess
from functools import lru_cache

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial.transform import Rotation as Rot

import motion as M
from motion import FPS, HIP, I, J, SG, Clip, unit

REPO = os.environ.get("CMU_MOCAP", "/home/user/una-dinosauria/cmu-mocap")
CACHE = os.environ.get("CMU_CACHE", "/tmp/characters/bvh")
FLIP = np.diag([-1.0, 1.0, -1.0])
SPINE = ["Hips", "LowerBack", "Spine", "Spine1", "Neck", "Head"]


@lru_cache(maxsize=None)
def read(name):
    """Global rotations and positions per joint, facing -Z, in source units."""
    os.makedirs(CACHE, exist_ok=True)
    path = f"{CACHE}/{name}.bvh"
    if not os.path.exists(path) or os.path.getsize(path) == 0:
        d = f"{int(name.split('_')[0]):03d}"
        with open(path, "wb") as f:
            subprocess.run(["git", "show", f"HEAD:data/{d}/{name}.bvh"], cwd=REPO, stdout=f, check=True)
    names, parent, off, nch, stack = [], [], [], [], []
    with open(path) as f:
        end = False
        for line in f:
            p = line.split()
            if not p:
                continue
            if p[0] in ("ROOT", "JOINT"):
                names.append(p[1])
                parent.append(stack[-1] if stack else -1)
                pending = len(names) - 1
            elif p[0] == "End":
                end = True
            elif p[0] == "{":
                stack.append(-9 if end else pending)
            elif p[0] == "}":
                if stack.pop() == -9:
                    end = False
            elif p[0] == "OFFSET" and not end:
                off.append([float(x) for x in p[1:]])
            elif p[0] == "CHANNELS":
                nch.append(int(p[1]))
            elif p[0] == "Time:" or p[:2] == ["Frame", "Time:"]:
                break
        dt = float(p[-1])
        data = np.array([[float(x) for x in l.split()] for l in f if l.strip()])
    step = max(1, int(round(1 / 60 / dt)))
    data = np.vstack([data[:1], data[1::step]])  # 60 Hz; frame 0 is a T-pose
    G, P, c = {}, {}, 0
    off = np.array(off) @ FLIP
    for i, n in enumerate(names):
        if nch[i] == 6:
            pos = data[:, c:c + 3] @ FLIP
            c += 3
        R = Rot.from_euler("ZYX", data[:, c:c + 3], degrees=True).as_matrix()
        R = FLIP @ R @ FLIP
        c += 3
        q = parent[i]
        if q < 0:
            G[n], P[n] = R, pos
        else:
            G[n] = G[names[q]] @ R
            P[n] = P[names[q]] + G[names[q]] @ off[i]
    return G, P, 60.0


def retarget(name, a=0.0, b=None):
    """Clip of our skeleton from seconds a..b, at 60 Hz, still travelling."""
    G, P, hz = read(name)
    ref = {n: g[0] for n, g in G.items()}
    i0, i1 = 1 + int(a * hz), len(P["Hips"]) if b is None else 1 + int(b * hz)
    i1 = min(i1, len(P["Hips"]))
    sl = slice(i0, i1)
    k = HIP[1] / (P["Hips"][0, 1] - min(P["LeftToeBase"][0, 1], P["RightToeBase"][0, 1]) + 0.35)
    c = Clip(i1 - i0, source=f"CMU {name}")
    delta = {n: G[n][sl] @ ref[n].T for n in G}
    glob = {}
    for n in SPINE:
        glob[n] = delta[n]
    glob["Neck"] = delta["Neck1"]
    for s, sg in SG.items():
        d = lambda x, y: unit(P[s + y][0] - P[s + x][0])
        glob[s + "Shoulder"] = delta[s + "Shoulder"]
        out = np.array([sg, 0, 0.0])
        fwd = np.array([0, 0, -1.0])
        hinge = np.cross(out, fwd)
        for bone, child, tip in (("Arm", "ForeArm", "Arm"), ("ForeArm", "Hand", "ForeArm")):
            A = M.frame(d(bone, child), hinge) @ M.frame(J[I[s + child]] - J[I[s + bone]], M.HINGE0[s]).T
            glob[s + bone] = delta[s + tip] @ A
        # In the T-pose the palm faces the floor and the thumb points forward.
        A = M.frame(d("ForeArm", "Hand"), np.array([0, -1.0, 0])) @ M.frame(*M.HAND0[s]).T
        glob[s + "Hand"] = delta[s + "Hand"] @ A
        for bone, child in (("UpLeg", "Leg"), ("Leg", "Foot")):
            A = M.frame(d(bone, child), fwd) @ M.frame(J[I[s + child]] - J[I[s + bone]], fwd).T
            glob[s + bone] = delta[s + bone] @ A
        glob[s + "Foot"] = delta[s + "Foot"]
        glob[s + "ToeBase"] = delta[s + "ToeBase"]
    c.hips = (P["Hips"][sl] - P["Hips"][0]) * k
    c.hips[:, 1] = P["Hips"][sl][:, 1] * k
    write_globals(c, glob)
    # Stand on the floor: the lowest shoe point of the take touches zero.
    G2, P2 = c.fk()
    low = min(np.percentile(np.minimum(*[x[:, 1] for x in M.sole_points(G2, P2, s)[:2]]), 4) for s in SG)
    c.hips[:, 1] -= low
    c.hz = hz
    for s in SG:
        M.curl(c, s, 0.30)
    return c


def write_globals(c, glob):
    full = {}
    for n in M.CORE:
        q = M.rig.PARENT[I[n]]
        par = np.eye(3)[None] if q < 0 else full[M.rig.NAMES[q]]
        full[n] = glob.get(n, par @ c.rot[n] if n in c.rot else par)
        full[n] = np.broadcast_to(full[n], (c.T, 3, 3))
    for n in ("Hips", "LowerBack", "Spine", "Spine1", "Neck", "Head", "LeftShoulder", "RightShoulder"):
        q = M.rig.PARENT[I[n]]
        c.rot[n] = full[n] if q < 0 else np.swapaxes(full[M.rig.NAMES[q]], -1, -2) @ full[n]
    for s in SG:
        M.set_arm(c, full, s, full[s + "Arm"], full[s + "ForeArm"], full[s + "Hand"])
        c.rot[s + "UpLeg"] = np.swapaxes(full["Hips"], -1, -2) @ full[s + "UpLeg"]
        for a, b in (("UpLeg", "Leg"), ("Leg", "Foot"), ("Foot", "ToeBase")):
            c.rot[s + b] = np.swapaxes(full[s + a], -1, -2) @ full[s + b]


def face_forward(c, travel=True):
    """Turn the clip so it travels (or looks) towards -Z and starts at the origin."""
    if travel:
        d = c.hips[-1] - c.hips[0]
    else:
        d = -(c.rot["Hips"][:, :, 2].mean(0))
    a = np.arctan2(-d[0], -d[2])
    R = M.rig.ry(-np.degrees(a))
    c.hips = c.hips @ R.T
    c.rot["Hips"] = R @ c.rot["Hips"]
    c.hips[:, [0, 2]] -= c.hips[0, [0, 2]]
    return c


def resample(c, seconds, loop, speed=None):
    """New length at FPS; loops are sampled over [0, seconds)."""
    n = int(round(seconds * FPS))
    t_old = np.linspace(0, 1, c.T)
    t = np.arange(n) / n if loop else np.linspace(0, 1, n)
    o = Clip(n, loop, source=c.source)
    from scipy.spatial.transform import Slerp
    for k, r in c.rot.items():
        o.rot[k] = Slerp(t_old, Rot.from_matrix(r))(t).as_matrix()
    o.hips = np.stack([np.interp(t, t_old, c.hips[:, i]) for i in range(3)], 1)
    if speed is not None:
        o.speed = speed
        o.wind = np.array([0, 0, speed])
    return o


def best_cycle(c, lo, hi):
    """Start frame and length whose ends match best in pose and velocity."""
    keys = ["LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftArm", "RightArm", "Spine", "LeftForeArm", "RightForeArm"]
    X = np.concatenate([c.rot[k].reshape(c.T, 9) * (2.0 if "Leg" in k else 0.8) for k in keys] + [c.hips[:, 1:2] * 6], 1)
    V = np.gradient(X, axis=0) * 6
    Y = np.concatenate([X, V], 1)
    best = (1e9, 0, 0)
    for L in range(int(lo * 60), int(hi * 60) + 1):
        if L >= c.T - 2:
            break
        e = ((Y[:-L] - Y[L:]) ** 2).sum(1)
        i = int(np.argmin(e))
        if e[i] / 1.0 < best[0]:
            best = (e[i], i, L)
    return best


def cut(c, i, n):
    o = Clip(n, source=c.source)
    for k in c.rot:
        o.rot[k] = c.rot[k][i:i + n].copy()
    o.hips = c.hips[i:i + n].copy()
    return o


def seamless(c, L):
    """c holds L+1 frames; spread the mismatch between ends over the cycle."""
    w = np.linspace(0, 1, L + 1)
    for k, r in c.rot.items():
        gap = Rot.from_matrix(r[-1].T @ r[0]).as_rotvec()
        c.rot[k] = r @ Rot.from_rotvec(gap[None] * w[:, None]).as_matrix()
    d = c.hips[0, 1] - c.hips[-1, 1]
    c.hips[:, 1] += d * w
    return c


def locomotion(name, a, b, lo, hi, speed, period=None, source_note=""):
    """In-place loop travelling at `speed` when played at normal rate. Phase 0 is
    the left foot landing, so gaits can be crossfaded in step."""
    c = face_forward(retarget(name, a, b))
    e, i, L = best_cycle(c, lo, hi)
    c = cut(c, i, L + 1)
    c = face_forward(c)
    dist = -(c.hips[-1, 2] - c.hips[0, 2])
    nat = dist / (L / 60)
    w = np.linspace(0, 1, L + 1)
    c.hips[:, 2] += dist * w  # out goes the travel; the surge within a stride stays
    c.hips[:, 0] -= np.linspace(c.hips[0, 0], c.hips[-1, 0], L + 1)
    c = seamless(c, L)
    c.hips[:, [0, 2]] -= c.hips[:, [0, 2]].mean(0) - HIP[[0, 2]]
    T = period or (L / 60) * nat / speed
    c = resample(c, T, True, speed)
    print(f"  {name}: cycle {L/60:.2f}s natural {nat:.2f} m/s -> {T:.2f}s at {speed} m/s, mismatch {e:.2f}")
    treadmill(c, speed)
    return phase_zero(c)


def contacts(c, G, P, height=0.045):
    """Per foot: frames on the ground."""
    out = {}
    for s in SG:
        pts = M.sole_points(G, P, s)
        low = np.min([p[:, 1] for p in pts], 0)
        out[s] = low
    return out


def treadmill(c, v, stance=None):
    """Lock planted feet to a belt moving at v, so nothing slides."""
    G, P = c.fk()
    T = c.T
    dt = 1 / FPS
    fr = stance or np.interp(v, [1.6, 4.6, 7.4], [0.60, 0.33, 0.24])
    n = max(3, int(round(fr * T)))
    tgt, rots = {}, {}
    for s in SG:
        ank = P[s + "Foot"].copy()
        low = np.min([p[:, 1] for p in M.sole_points(G, P, s)[:2]], 0)
        # Stance: the window of n frames that is lowest overall.
        cost = np.array([low[(np.arange(n) + i) % T].sum() for i in range(T)])
        i0 = int(np.argmin(cost))
        ix = (np.arange(n) + i0) % T
        t = (np.arange(n) - (n - 1) / 2) * dt
        zc = ank[ix, 2].mean()
        xc = ank[ix, 0].mean()
        want = ank[ix].copy()
        want[:, 2] = zc + v * t
        want[:, 0] = xc
        d = np.zeros((T, 3))
        # Shoes rest on the floor through stance.
        fy = -low[ix]
        want[:, 1] += fy
        d[ix] = want - ank[ix]
        # Swing: carry the correction across with matched ends.
        m = T - n
        a0, a1 = d[ix[-1]], d[ix[0]]
        s0 = (d[ix[-1]] - d[ix[-2]])
        s1 = (d[ix[1]] - d[ix[0]])
        for j in range(1, m + 1):
            u = j / (m + 1)
            h00, h10 = 2 * u ** 3 - 3 * u ** 2 + 1, u ** 3 - 2 * u ** 2 + u
            h01, h11 = -2 * u ** 3 + 3 * u ** 2, u ** 3 - u ** 2
            d[(ix[-1] + j) % T] = h00 * a0 + h10 * s0 * (m + 1) + h01 * a1 + h11 * s1 * (m + 1)
        new = ank + d
        # Swinging shoes clear the floor.
        lift = np.maximum(0, 0.012 - (low + d[:, 1]))
        sw = np.ones(T, bool)
        sw[ix] = False
        new[sw, 1] += lift[sw]
        tgt[s] = new
        rots[s] = G[s + "Foot"].copy()
        c.events[s] = i0
    # Lower the hips when a planted leg cannot reach.
    need = np.zeros(T)
    for s in SG:
        L = np.linalg.norm(J[I[s + "Leg"]] - J[I[s + "UpLeg"]]) + np.linalg.norm(J[I[s + "Foot"]] - J[I[s + "Leg"]])
        r = P[s + "UpLeg"] - tgt[s]
        hor = np.hypot(r[:, 0], r[:, 2])
        maxh = np.sqrt(np.maximum((L * 0.994) ** 2 - hor ** 2, 0.01))
        need = np.maximum(need, r[:, 1] - maxh)
    need = np.clip(need, 0, 0.16)
    need = np.maximum(need, gaussian_filter1d(need, T * 0.06, mode="wrap"))
    c.hips[:, 1] -= gaussian_filter1d(need, max(T * 0.04, 0.8), mode="wrap")
    G, P = c.fk()
    for s in SG:
        pole = knee_pole(G, P, s)
        M.solve_leg(c, G, P, s, tgt[s], rots[s], pole)
    return c


def knee_pole(G, P, s):
    """Keep the knee pointing where the take had it."""
    h, k, a = P[s + "UpLeg"], P[s + "Leg"], P[s + "Foot"]
    d = unit(a - h)
    p = (k - h) - ((k - h) * d).sum(-1, keepdims=True) * d
    f = G[s + "UpLeg"] @ np.array([0, 0, -1.0])
    return unit(p + 0.03 * f)


def phase_zero(c):
    k = c.events["Left"]
    for n in c.rot:
        c.rot[n] = np.roll(c.rot[n], -k, 0)
    c.hips = np.roll(c.hips, -k, 0)
    c.events = {"Left": 0, "Right": (c.events["Right"] - k) % c.T}
    return c


def soften(c, sigma=1.0):
    """Light low-pass against capture jitter."""
    mode = "wrap" if c.loop else "nearest"
    for n, r in c.rot.items():
        q = Rot.from_matrix(r).as_quat()
        for i in range(1, len(q)):
            if q[i] @ q[i - 1] < 0:
                q[i] *= -1
        if c.loop and q[0] @ q[-1] < 0:
            continue
        c.rot[n] = Rot.from_quat(gaussian_filter1d(q, sigma, axis=0, mode=mode)).as_matrix()
    c.hips = gaussian_filter1d(c.hips, sigma, axis=0, mode=mode)
    return c


def standing(name, a, b, seconds=None, plant=True, loop=True):
    """A stretch of a take on the spot: facing us, feet planted, ends joined."""
    c = retarget(name, a, b)
    face_forward(c, travel=False)
    c.hips[:, [0, 2]] -= c.hips[:, [0, 2]].mean(0) - HIP[[0, 2]]
    n = c.T
    c = resample(c, seconds or n / 60, False)
    if loop:
        c = close_loop(c)
    if plant:
        G, P = c.fk()
        for s in SG:
            low = np.min([p[:, 1] for p in M.sole_points(G, P, s)], 0)
            ank = P[s + "Foot"].copy()
            ank[:, 1] += np.maximum(-low, 0)
            M.solve_leg(c, G, P, s, ank, G[s + "Foot"], knee_pole(G, P, s))
    return c


def close_loop(c, blend=0.4):
    """Crossfade the tail into the head."""
    k = int(blend * FPS)
    n = c.T - k
    o = Clip(n, True, source=c.source)
    w = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, k))
    for b, r in c.rot.items():
        q = r[:n].copy()
        rel = Rot.from_matrix(np.swapaxes(r[n:n + k], -1, -2) @ r[:k]).as_rotvec()
        q[:k] = r[n:n + k] @ Rot.from_rotvec(rel * w[:, None]).as_matrix()
        o.rot[b] = q
    o.hips = c.hips[:n].copy()
    o.hips[:k] = c.hips[n:n + k] * (1 - w[:, None]) + c.hips[:k] * w[:, None]
    return o
