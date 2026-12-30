"""Movement clips. Forward is towards the obstacle; `path` is how the body's
origin travels while the clip plays (up, forward), taken back out of the poses so
that hands and feet hold still in the world when the controller follows it."""
import numpy as np
from scipy.interpolate import PchipInterpolator

import mocap as C
import motion as M
from motion import FPS, HIP
from pose import ANK, key, make, overlay

A = ANK
LEDGE = 2.00  # height of the hands above the origin when hanging
WALL = 0.34  # distance from the body axis to a wall face
GRIP = dict(fd=("w", 0, 0.75, 0.55), pn=("w", 0, -0.55, 0.75), curl=0.45, el=("w", 0.7, -0.8, -0.35))


def pathed(c, pts):
    t = np.arange(c.T) / FPS
    k = np.array(pts, float)
    p = PchipInterpolator(k[:, 0], k[:, 1:])(np.clip(t, k[0, 0], k[-1, 0]))
    c.path = np.c_[np.zeros(c.T), p[:, 0], -p[:, 1]]
    c.hips = c.hips - c.path
    return c


def amplify(c, k, bones):
    from scipy.spatial.transform import Rotation as R
    for b in bones:
        r = R.from_matrix(c.rot[b])
        m = r.mean()
        c.rot[b] = (m * R.from_rotvec((m.inv() * r).as_rotvec() * k)).as_matrix()
    return c


def gait(name, a, b, lo, hi, speed, period, lean=0.0, swing=1.0, arms=1.0, bounce=1.0):
    c = C.face_forward(C.retarget(name, a, b))
    e, i, L = C.best_cycle(c, lo, hi)
    c = C.face_forward(C.cut(c, i, L + 1))
    dist = -(c.hips[-1, 2] - c.hips[0, 2])
    c.hips[:, 2] += dist * np.linspace(0, 1, L + 1)
    c.hips[:, 0] -= np.linspace(c.hips[0, 0], c.hips[-1, 0], L + 1)
    c = C.seamless(c, L)
    c.hips[:, [0, 2]] -= c.hips[:, [0, 2]].mean(0) - HIP[[0, 2]]
    natural = dist / (L / 60)
    c = C.resample(c, period, True, speed)
    c = C.soften(c, 0.8)
    if swing != 1:
        amplify(c, swing, ["LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg"])
    if arms != 1:
        amplify(c, arms, ["LeftArm", "RightArm", "LeftForeArm", "RightForeArm"])
    c.hips[:, 1] = c.hips[:, 1].mean() + (c.hips[:, 1] - c.hips[:, 1].mean()) * bounce
    if lean:
        r = M.euler(lean * 0.5, 0, 0)
        c.rot["Hips"] = r @ c.rot["Hips"]
        c.rot["Spine"] = c.rot["Spine"] @ r
        c.rot["Neck"] = c.rot["Neck"] @ M.euler(-lean * 0.7, 0, 0)
    for s_ in M.SG:
        M.curl(c, s_, 0.34 if speed < 3 else 0.62, thumb=0.45 if speed < 3 else 0.8)
    C.treadmill(c, speed)
    c = C.phase_zero(c)
    c.source += f" ({natural:.2f} m/s)"
    return c


def walk():
    return gait("07_12", 0, None, 0.7, 1.3, 1.6, 1.0)


def jog():
    return gait("16_45", 0, None, 0.5, 0.95, 4.6, 0.667, lean=6, swing=1.12)


def sprint():
    return gait("09_02", 0, None, 0.5, 0.9, 7.4, 0.533, lean=13, swing=1.34, arms=1.25, bounce=0.8)


def warden_run():
    c = gait("16_45", 0, None, 0.5, 0.95, 5.0, 0.70, lean=9, swing=1.10, arms=0.85, bounce=1.15)
    return c


def carry_walk():
    c = gait("07_12", 0, None, 0.7, 1.3, 1.4, 1.067)
    return overlay(c, [CARRY(0)])


def CARRY(t):
    return key(t, spine=(-5, 0, 0), hand=("c", 0.0, -0.33, 0.33), fd=("c", -0.55, 0.05, 0.85), pn=("c", -0.25, 0.95, -0.1), el=("c", 0.5, -0.7, -0.45), curl=0.38)


def carry_idle():
    return make(3.2, [key(0, CARRY(0), hips=(0.008, -0.012, 0)), key(1.6, CARRY(0), hips=(-0.008, -0.016, 0), spine=(-6, 0, 1))], True,
                {("spine", 0): (0.8, 1, 0), ("head", 1): (3, 1, 1)})


IDLE = dict(foot_l=("w", 0.11, A, 0.03), foot_r=("w", 0.12, A, -0.04), fr_l=("w", 0, 10), fr_r=("w", 0, 18), hips=(0.012, -0.010, 0), hr=(0, -4, 1.5),
            spine=(2, 3, -2), head=(1, 1, 0), hand_l=("c", 0.075, -0.51, 0.06), hand_r=("c", 0.095, -0.505, 0.045))


def idle():
    return make(4.0, [key(0, IDLE), key(2.1, IDLE, hips=(0.018, -0.013, 0.004), spine=(3.2, 2, -2.5), head=(0, 3, 0.5))], True,
                {("spine", 0): (0.9, 2, 0), ("shrug", 0): (0.9, 2, 0.4), ("lid", 0): (0, 1, 0)})


def idle_look():
    k = [key(0, IDLE), key(0.7, IDLE, head=(-3, 38, 0), spine=(2, 14, -2), hips=(0.02, -0.012, 0)), key(1.5, IDLE, head=(-4, 42, 2), spine=(2, 15, -2), hips=(0.02, -0.012, 0)),
         key(2.4, IDLE, head=(-6, -40, 0), spine=(1, -14, 0), hips=(-0.01, -0.012, 0)), key(3.3, IDLE, head=(4, -44, -2), spine=(4, -16, 0), hips=(-0.012, -0.014, 0)), key(4.2, IDLE)]
    return make(4.2, k, False)


def turn_180():
    """Starts still facing the old way, unwinds to the new one."""
    low = dict(IDLE, hand=("c", 0.16, -0.46, 0.08))
    k = [key(0, low, hr=(0, 180, 0), hips=(0, -0.03, 0), foot_l=("w", -0.10, A, 0.10), foot_r=("w", -0.13, A, -0.10), fr_l=("w", 0, 170), fr_r=("w", 0, -170), kn_l=("w", 0, 0, -1), kn_r=("w", 0, 0, -1)),
         key(0.18, low, hr=(4, 118, -5), spine=(6, -22, -4), head=(0, -35, 0), hips=(0, -0.07, 0), foot_l=("w", 0.02, A, 0.14), foot_r=("w", 0.0, A + 0.03, -0.12), fr_l=("w", 0, 60), fr_r=("w", 14, -120), kn_l=("w", 0.9, 0, -0.2), kn_r=("w", -1, 0, -0.3)),
         key(0.36, low, hr=(4, 45, -3), spine=(5, -16, -2), head=(0, -12, 0), hips=(0, -0.07, 0), foot_l=("w", 0.09, A, 0.06), foot_r=("w", 0.12, A + 0.05, 0.0), fr_l=("w", 0, 14), fr_r=("w", 10, -20), kn_r=("w", -0.2, 0, 1)),
         key(0.55, IDLE)]
    return make(0.55, k)


AIR = dict(foot_l=("h", 0.10, -0.60, -0.42), foot_r=("h", 0.09, -0.62, 0.42), fr_l=("h", 42, 0), fr_r=("h", 4, 2), hr=(10, 0, 0), spine=(8, -10, 0), head=(-12, 6, 0),
           hand_l=("c", 0.40, -0.04, 0.24), hand_r=("c", 0.42, -0.10, -0.20), fd_l=("c", 0.8, 0.2, 0.55), fd_r=("c", 0.95, -0.1, -0.3), pn=("c", 0, -1, 0.1),
           el=("c", 0.2, -0.7, -0.7), curl=0.12, kn=("h", 0.10, 0, 1))


def jump_start():
    k = [key(0, hips=(0, -0.14, 0.02), hr=(16, 0, 0), spine=(14, 8, 0), head=(-16, 0, 0), foot_l=("w", 0.09, A + 0.05, -0.18), fr_l=("w", 24, 4), toe_l=-24, foot_r=("h", 0.09, -0.62, 0.12), fr_r=("h", 30, 2),
             hand_l=("c", 0.16, -0.40, -0.22), hand_r=("c", 0.16, -0.38, 0.10), curl=0.4),
         key(0.12, AIR, hips=(0, 0.02, 0.05), hr=(8, 0, 0), foot_l=("w", 0.09, A + 0.12, -0.36), fr_l=("w", 58, 4), toe_l=-30, foot_r=("h", 0.09, -0.42, 0.36), fr_r=("h", 8, 2),
             hand_l=("c", 0.26, -0.15, 0.34), hand_r=("c", 0.30, -0.30, -0.24)),
         key(0.32, AIR, hips=(0, 0.04, 0))]
    return make(0.32, k)


def fall():
    k = [key(0, AIR, foot_l=("h", 0.12, -0.64, -0.26), foot_r=("h", 0.12, -0.60, 0.22), hr=(4, 0, 2), hand_l=("c", 0.43, 0.10, 0.10), hand_r=("c", 0.44, 0.06, -0.02), spine=(6, 0, 0), head=(12, 0, 0)),
         key(0.4, AIR, foot_l=("h", 0.13, -0.60, -0.14), foot_r=("h", 0.12, -0.66, 0.10), hr=(6, 0, -2), hand_l=("c", 0.44, 0.02, 0.02), hand_r=("c", 0.42, 0.14, 0.10), spine=(8, 4, 0), head=(14, 0, 0))]
    return make(0.8, k, True, wind=(0, 7.0, 2.0))


def land():
    k = [key(0, hips=(0, -0.10, 0), hr=(8, 0, 0), spine=(8, 0, 0), foot_l=("w", 0.12, A + 0.03, 0.10), foot_r=("w", 0.12, A + 0.03, -0.08), fr=("w", 12, 8), toe=-12, hand=("c", 0.36, -0.20, 0.12), fd=("c", 0.6, -0.6, 0.3), curl=0.15),
         key(0.10, hips=(0, -0.27, -0.02), hr=(20, 0, 0), spine=(18, 0, 0), head=(-20, 0, 0), foot_l=("w", 0.12, A, 0.10), foot_r=("w", 0.12, A, -0.08), hand=("c", 0.26, -0.42, 0.22), fd=("c", 0.4, -0.9, 0.3), curl=0.2),
         key(0.24, hips=(0, -0.20, 0), hr=(14, 0, 0), spine=(12, 0, 0), head=(-12, 0, 0), foot_l=("w", 0.12, A, 0.08), foot_r=("w", 0.12, A, -0.06), hand=("c", 0.18, -0.48, 0.16)),
         key(0.45, IDLE)]
    return make(0.45, k)


def land_hard():
    f = dict(foot_l=("w", 0.17, A, 0.14), foot_r=("w", 0.16, A + 0.06, -0.14), fr_l=("w", 0, 14), fr_r=("w", 30, 10), toe_r=-30)
    k = [key(0, f, hips=(0, -0.14, 0), hr=(8, 0, 0), spine=(8, 0, 0), hand=("c", 0.40, -0.10, 0.12), fd=("c", 0.7, -0.5, 0.3), curl=0.1),
         key(0.12, f, hips=(0, -0.55, -0.02), hr=(34, 0, 0), spine=(34, 0, 0), head=(-28, 0, 0), hand_r=("w", 0.24, 0.10, 0.42), fd_r=("w", 0.2, -0.45, 0.9), pn_r=("w", 0, -1, -0.3), hand_l=("w", 0.34, 0.42, 0.30), curl=0.12),
         key(0.42, f, hips=(0, -0.56, -0.02), hr=(33, 0, 0), spine=(36, 0, 0), head=(-14, 0, 0), hand_r=("w", 0.24, 0.10, 0.42), fd_r=("w", 0.2, -0.45, 0.9), pn_r=("w", 0, -1, -0.3), hand_l=("w", 0.24, 0.50, 0.26), curl=0.2),
         key(0.80, f, hips=(0, -0.26, 0), hr=(20, 0, 0), spine=(22, 0, 0), head=(-10, 0, 0), hand_r=("w", 0.20, 0.62, 0.20), hand_l=("w", 0.17, 0.66, 0.18), foot_r=("w", 0.13, A, -0.06), fr_r=("w", 0, 14), toe_r=0),
         key(1.15, IDLE)]
    return make(1.15, k, ground=True)


def roll():
    """Shoulder roll over 2.6 m: in place, the hips turn a full circle."""
    tuck = dict(foot=("h", 0.10, -0.36, 0.30), fr=("h", 20, 0), kn=("h", 0.25, 0.3, 1), hand=("h", 0.14, -0.02, 0.36), fd=("h", -0.3, -0.6, 0.6), el=("h", 0.8, -0.3, 0), curl=0.35, spine=(52, 0, 0), head=(34, 0, 0))
    k = [key(0, hips=(0, -0.22, 0), hr=(30, 0, 0), spine=(24, 0, 0), foot_l=("w", 0.12, A, 0.08), foot_r=("w", 0.12, A + 0.05, -0.25), fr_r=("w", 30, 0), hand=("w", 0.20, 0.55, 0.42), fd=("w", 0, -0.7, 0.7), pn=("w", 0, -0.8, -0.5), curl=0.15),
         key(0.14, tuck, hips=(0, -0.48, 0.05), hr=(85, -10, 12), hand=("w", 0.17, 0.09, 0.42), fd=("w", 0, -0.2, 1), pn=("w", 0, -1, 0), curl=0.1, foot=("h", 0.10, -0.62, 0.10)),
         key(0.28, tuck, hips=(0, -0.50, 0.02), hr=(160, -14, 14)),
         key(0.40, tuck, hips=(0, -0.70, 0), hr=(230, -8, 8)),
         key(0.52, tuck, hips=(0, -0.72, -0.04), hr=(300, 0, 0), foot=("h", 0.10, -0.40, 0.34)),
         key(0.64, hips=(0, -0.52, -0.02), hr=(372, 0, 0), spine=(30, 0, 0), head=(-10, 0, 0), foot_l=("w", 0.12, A, 0.16), foot_r=("w", 0.12, A + 0.04, -0.12), fr_r=("w", 26, 4), hand=("c", 0.20, -0.34, 0.30), curl=0.3),
         key(0.85, hips=(0, -0.12, 0), hr=(374, 0, 0), spine=(12, 0, 0), head=(-10, 0, 0), foot_l=("w", 0.11, A + 0.02, 0.18), foot_r=("w", 0.11, A + 0.05, -0.28), fr_r=("w", 35, 4), hand_l=("c", 0.13, -0.40, -0.16), hand_r=("c", 0.13, -0.34, 0.26), curl=0.4)]
    c = make(0.85, k)
    # The back stays round and just touches the floor.
    G, P = c.fk()
    low = np.min([P[n][:, 1] - r for n, r in (("Hips", 0.13), ("Spine", 0.13), ("Spine1", 0.14), ("Neck", 0.09), ("Head", 0.05))], 0)
    c.hips[:, 1] += np.maximum(0, -low)
    c.speed = 3.6
    c.wind = np.array([0, 0, 2.0])
    return c


def roll_quick():
    """The well-timed roll: a smaller ball that comes up already driving into a sprint."""
    tuck = dict(foot=("h", 0.09, -0.27, 0.30), fr=("h", 26, 0), kn=("h", 0.20, 0.3, 1), hand=("h", 0.13, -0.10, 0.37), fd=("h", -0.4, -0.7, 0.5), el=("h", 0.7, -0.4, 0), curl=0.5, spine=(62, 0, 0), head=(42, 0, 0))
    k = [key(0, hips=(0, -0.24, 0), hr=(34, 0, 0), spine=(28, 0, 0), foot_l=("w", 0.11, A, 0.08), foot_r=("w", 0.11, A + 0.05, -0.25), fr_r=("w", 30, 0), hand=("w", 0.18, 0.50, 0.42), fd=("w", 0, -0.7, 0.7), pn=("w", 0, -0.8, -0.5), curl=0.15),
         key(0.11, tuck, hips=(0, -0.52, 0.05), hr=(95, -12, 14), hand=("w", 0.16, 0.09, 0.40), fd=("w", 0, -0.2, 1), pn=("w", 0, -1, 0), curl=0.1, foot=("h", 0.09, -0.52, 0.14)),
         key(0.22, tuck, hips=(0, -0.60, 0.02), hr=(175, -14, 14)),
         key(0.33, tuck, hips=(0, -0.76, 0), hr=(250, -8, 8)),
         key(0.43, tuck, hips=(0, -0.72, -0.02), hr=(322, 0, 0), foot=("h", 0.09, -0.36, 0.30)),
         key(0.54, hips=(0, -0.40, 0.04), hr=(394, 0, 0), spine=(24, -8, 0), head=(-22, 0, 0), foot_l=("w", 0.10, A, 0.10), foot_r=("w", 0.10, A + 0.10, -0.30), fr_r=("w", 44, 2), toe_r=-28, hand_l=("c", 0.17, -0.36, -0.16), hand_r=("c", 0.15, -0.20, 0.32), curl=0.6),
         # off the left foot, right knee through, arms already pumping
         key(0.68, hips=(0, -0.08, 0.06), hr=(382, 6, 0), spine=(14, -10, 0), head=(-20, 4, 0), foot_l=("w", 0.09, A + 0.08, -0.36), fr_l=("w", 48, 2), toe_l=-30, foot_r=("h", 0.09, -0.44, 0.40), fr_r=("h", 6, 0), hand_l=("c", 0.17, -0.16, 0.36), hand_r=("c", 0.20, -0.36, -0.26), curl=0.62)]
    c = make(0.68, k)
    G, P = c.fk()
    low = np.min([P[n][:, 1] - r for n, r in (("Hips", 0.13), ("Spine", 0.13), ("Spine1", 0.14), ("Neck", 0.09), ("Head", 0.05))], 0)
    c.hips[:, 1] += np.maximum(0, -low)
    c.speed = 5.0
    c.wind = np.array([0, 0, 3.0])
    return c


def soar():
    """Let go of a line at the very best moment: chest first, everything stretched long and wide."""
    k = [key(0, AIR, hips=(0, 0, 0.02), hr=(-14, 0, 0), spine=(-4, 0, 0), head=(-2, 0, 0), foot=("h", 0.09, -0.76, 0.16), fr=("h", 40, 2), hand=("c", 0.20, 0.52, 0.10), fd=("c", 0.2, 1, 0.1), curl=0.3),
         key(0.16, AIR, hips=(0, 0.04, 0.05), hr=(16, 0, 0), spine=(-20, 0, 0), head=(-16, 0, 0), foot_l=("h", 0.15, -0.74, -0.34), foot_r=("h", 0.13, -0.78, -0.10), fr=("h", 58, 2), toe=-26,
             hand=("c", 0.52, 0.34, -0.12), fd=("c", 0.9, 0.5, -0.2), pn=("c", 0, -0.6, 0.7), el=("c", 0.4, -0.4, -0.9), curl=0.04),
         key(0.44, AIR, hips=(0, 0.04, 0.04), hr=(20, 0, 2), spine=(-18, 3, 0), head=(-14, 0, 0), foot_l=("h", 0.16, -0.70, -0.40), foot_r=("h", 0.13, -0.78, -0.04), fr=("h", 58, 2), toe=-26,
             hand=("c", 0.55, 0.24, -0.16), fd=("c", 0.95, 0.25, -0.25), pn=("c", 0, -0.7, 0.6), el=("c", 0.4, -0.5, -0.9), curl=0.04),
         key(0.70, AIR, foot_l=("h", 0.12, -0.64, -0.26), foot_r=("h", 0.12, -0.60, 0.22), hr=(4, 0, 2), hand_l=("c", 0.43, 0.10, 0.10), hand_r=("c", 0.44, 0.06, -0.02), spine=(6, 0, 0), head=(12, 0, 0))]
    return make(0.70, k, wind=(0, 1.0, 5.0))


def vault():
    """Speed vault, 1.0 m high obstacle whose near edge is 0.55 m ahead."""
    top = 1.0
    k = [key(0, hips=(0, -0.08, 0), hr=(10, 0, 0), spine=(10, 6, 0), foot_l=("w", 0.09, A, 0.12), foot_r=("w", 0.09, A + 0.10, -0.45), fr_r=("w", 40, 0), hand_l=("w", 0.20, 1.15, 0.45), hand_r=("c", 0.14, -0.36, -0.18)),
         key(0.14, hips=(0.02, 0.10, 0.30), hr=(18, 10, 14), spine=(12, 6, 4), head=(-12, 0, 0), foot_l=("w", 0.09, A + 0.10, 0.06), fr_l=("w", 50, 0), toe_l=-25, foot_r=("h", 0.24, -0.46, 0.28), fr_r=("h", 10, 10),
             hand_l=("w", 0.17, top + 0.03, 0.70), fd_l=("w", 0.35, -0.15, 0.9), pn_l=("w", 0, -1, 0), curl=0.12, hand_r=("c", 0.30, -0.18, 0.20)),
         key(0.32, hips=(0.10, 0.52, 0.85), hr=(24, 16, 26), spine=(14, 0, 6), head=(-16, -10, -10), foot_l=("h", 0.02, -0.34, 0.20), fr_l=("h", 30, 0), foot_r=("h", 0.26, -0.52, 0.48), fr_r=("h", 6, 8),
             hand_l=("w", 0.17, top + 0.03, 0.70), fd_l=("w", 0.35, -0.15, 0.9), pn_l=("w", 0, -1, 0), curl=0.12, hand_r=("c", 0.42, -0.06, 0.10), fd_r=("c", 0.9, -0.1, 0.3)),
         key(0.48, hips=(0.04, 0.36, 1.45), hr=(10, 6, 8), spine=(8, 0, 2), head=(-6, 0, 0), foot_l=("h", 0.10, -0.62, -0.10), fr_l=("h", 30, 0), foot_r=("h", 0.12, -0.80, 0.26), fr_r=("h", 4, 4), hand_l=("c", 0.32, -0.28, -0.20), hand_r=("c", 0.32, -0.12, 0.26), curl=0.2),
         key(0.62, hips=(0, -0.10, 1.95), hr=(12, 0, 0), spine=(10, -6, 0), foot_r=("w", 0.09, A, 2.10), foot_l=("h", 0.09, -0.62, -0.25), fr_l=("h", 40, 0), hand_l=("c", 0.13, -0.36, 0.24), hand_r=("c", 0.14, -0.36, -0.20), curl=0.35)]
    return pathed(make(0.62, k), [(0, 0, 0), (0.14, 0.10, 0.30), (0.32, 0.45, 0.85), (0.48, 0.30, 1.45), (0.62, 0, 1.95)])


def step_up():
    """On to a 0.5 m step 0.45 m ahead."""
    h = 0.5
    k = [key(0, hips=(0, -0.05, 0), hr=(8, 0, 0), spine=(8, 5, 0), foot_l=("w", 0.09, A, 0.05), foot_r=("w", 0.09, A + 0.09, -0.36), fr_r=("w", 36, 0), hand_l=("c", 0.12, -0.38, 0.22), hand_r=("c", 0.12, -0.38, -0.20), curl=0.4),
         key(0.14, hips=(0, 0.0, 0.24), hr=(16, 0, 0), spine=(14, -4, 0), head=(-10, 0, 0), foot_l=("w", 0.09, A + 0.05, 0.02), fr_l=("w", 26, 0), toe_l=-26, foot_r=("w", 0.09, h + A + 0.04, 0.58), fr_r=("w", -4, 0), hand_l=("c", 0.13, -0.36, -0.16), hand_r=("c", 0.13, -0.34, 0.26), curl=0.4),
         key(0.28, hips=(0, 0.32, 0.55), hr=(14, 0, 0), spine=(12, -6, 0), head=(-8, 0, 0), foot_l=("h", 0.09, -0.70, -0.32), fr_l=("h", 46, 0), foot_r=("w", 0.09, h + A, 0.62), hand_l=("c", 0.13, -0.36, 0.22), hand_r=("c", 0.13, -0.38, -0.18), curl=0.4),
         key(0.42, hips=(0, h - 0.04, 0.88), hr=(8, 0, 0), spine=(8, 4, 0), foot_l=("w", 0.09, h + A, 1.02), foot_r=("w", 0.09, h + A + 0.08, 0.50), fr_r=("w", 38, 0), hand_l=("c", 0.12, -0.40, -0.16), hand_r=("c", 0.12, -0.36, 0.22), curl=0.4)]
    return pathed(make(0.42, k), [(0, 0, 0), (0.14, 0.05, 0.24), (0.28, 0.34, 0.55), (0.42, h, 0.88)])


def wallrun_up():
    """Two driving steps up a wall and a reach for the edge; rises 1.2 m."""
    w = WALL
    def f(up, s=0.02):
        return ("w", 0.09, up, w - 0.10 + s)
    k = [key(0, hips=(0, -0.08, -0.14), hr=(2, 0, 0), spine=(6, 0, 0), head=(-22, 0, 0), foot_r=f(0.42), fr_r=("w", -50, 4), foot_l=("w", 0.09, A + 0.04, -0.30), fr_l=("w", 28, 0), hand_l=("w", 0.18, 1.55, 0.18), hand_r=("c", 0.18, -0.36, 0.05), curl=0.15),
         key(0.16, hips=(0, 0.35, -0.10), hr=(4, 6, 0), spine=(4, 0, 0), head=(-26, 0, 0), foot_r=f(0.44), fr_r=("w", -30, 4), foot_l=f(0.98), fr_l=("w", -52, 4), hand_r=("w", 0.18, 1.95, 0.22), hand_l=("w", 0.20, 1.45, 0.20), fd=("w", 0, 0.8, 0.5), pn=("w", 0, -0.3, 1), el=("w", 0.8, -0.6, -0.3), curl=0.15),
         key(0.32, hips=(0, 0.85, -0.04), hr=(2, -4, 0), spine=(0, 0, 0), head=(-28, 0, 0), foot_l=f(1.02), fr_l=("w", -18, 4), foot_r=("h", 0.10, -0.52, 0.16), fr_r=("h", 10, 4), hand_l=("w", 0.18, 2.55, 0.24), hand_r=("w", 0.20, 1.98, 0.24), fd=("w", 0, 0.85, 0.4), pn=("w", 0, -0.3, 1), el=("w", 0.8, -0.6, -0.3), curl=0.15),
         key(0.50, hips=(0, 1.18, 0), hr=(-2, 0, 0), spine=(-3, 0, 0), head=(-24, 0, 0), foot_l=("h", 0.10, -0.80, -0.04), fr_l=("h", 34, 4), foot_r=("h", 0.10, -0.66, 0.10), fr_r=("h", 22, 4), hand=("w", 0.19, LEDGE + 1.2, 0.27), fd=("w", 0, 0.8, 0.5), pn=("w", 0, -0.55, 0.8), el=("w", 0.6, -0.8, -0.2), curl=0.25)]
    return pathed(make(0.50, k), [(0, 0, 0), (0.16, 0.38, 0), (0.32, 0.85, 0), (0.5, 1.2, 0)])


HANG = dict(GRIP, hips=(0, 0.03, 0.02), hr=(-3, 0, 0), spine=(-3, 0, 0), head=(-18, 0, 0), shrug=(14, 0), hand=("w", 0.20, LEDGE - 0.035, WALL - 0.02),
            foot_l=("w", 0.10, 0.20, WALL - 0.13), foot_r=("w", 0.11, 0.30, WALL - 0.13), fr=("w", -38, 6), kn=("w", 0.45, 0, 1))


def hang():
    return make(2.6, [key(0, HANG), key(1.3, HANG, hips=(0.012, 0.018, 0.015), spine=(-4, 0, 1.5), head=(-12, 10, 0))], True, {("spine", 0): (1.0, 2, 0)})


def _shimmy(sg):
    """Hand over hand along a ledge at 0.8 m/s; both edges of each hold are fixed
    in the world."""
    v, L, n = 0.8, 0.8, 12
    ks = []
    for i in range(n):
        u = i / n
        def held(ph, stance=0.62):
            x = (u + ph) % 1.0
            if x < stance:
                return v * L * (stance / 2 - x) / 1.0, 0.0
            y = (x - stance) / (1 - stance)
            e = y * y * (3 - 2 * y)
            return v * L * (-stance / 2 + e * stance), np.sin(np.pi * y)
        hx, hl = held(0.0)
        tx, tl = held(0.5)
        fx, fl = held(0.25)
        gx, gl = held(0.75)
        lead, trail = ("l", "r") if sg < 0 else ("r", "l")
        # `out` is measured away from the middle, so travel flips on the trailing side.
        kw = {f"hand_{lead}": ("w", 0.21 + hx, LEDGE - 0.035 + 0.05 * hl, WALL - 0.02 - 0.03 * hl), f"hand_{trail}": ("w", 0.21 - tx, LEDGE - 0.035 + 0.05 * tl, WALL - 0.02 - 0.03 * tl),
              f"foot_{lead}": ("w", 0.11 + 0.8 * fx, 0.24 + 0.05 * fl, WALL - 0.13 - 0.05 * fl), f"foot_{trail}": ("w", 0.11 - 0.8 * gx, 0.27 + 0.05 * gl, WALL - 0.13 - 0.05 * gl)}
        ks.append(key(u * L, HANG, hr=(-3, 0, 5 * np.sin(2 * np.pi * u) * sg), head=(-10, -sg * 34, 0), hips=(0.02 * np.sin(2 * np.pi * u), 0.02 + 0.012 * np.cos(4 * np.pi * u), 0.02), **kw))
    c = make(L, ks, True)
    c.speed = v
    c.wind = np.array([-sg * 0.6, 0, 0.0])
    return c


def shimmy_l():
    return _shimmy(-1)


def shimmy_r():
    return _shimmy(1)


def mantle():
    """Hang to standing on the ledge: up 2.0 m, forward 0.75 m."""
    e = WALL - 0.02
    push = dict(fd=("w", -0.25, 0.0, 1), pn=("w", 0, -1, 0), curl=0.10)
    k = [key(0, HANG),
         key(0.22, HANG, hips=(0, 0.42, 0.0), hr=(6, 0, 0), spine=(6, 0, 0), foot_l=("w", 0.10, 0.62, WALL - 0.12), foot_r=("w", 0.12, 0.95, WALL - 0.12), fr=("w", -45, 6), shrug=(8, 0)),
         key(0.45, HANG, hips=(0, 1.02, -0.02), hr=(26, 0, 0), spine=(20, 0, 0), head=(-26, 0, 0), foot_l=("w", 0.10, 1.05, WALL - 0.14), foot_r=("h", 0.14, -0.55, 0.10), fr_r=("h", 30, 4), hand=("w", 0.22, LEDGE + 0.03, e + 0.06), el=("w", 0.75, 0.5, -0.7), shrug=(6, 0), **push),
         key(0.68, hips=(0, 1.62, 0.20), hr=(42, 0, 0), spine=(26, 0, 0), head=(-34, 0, 0), foot_r=("w", 0.16, LEDGE + A + 0.03, 0.52), fr_r=("w", 0, 14), foot_l=("h", 0.10, -0.72, -0.22), fr_l=("h", 46, 0), hand=("w", 0.24, LEDGE + 0.03, e + 0.10), el=("w", 0.6, 0.3, -0.8), kn=("w", 0.4, 0, 1), **push),
         key(0.90, hips=(0, 1.72, 0.52), hr=(34, 0, 0), spine=(24, 0, 0), head=(-24, 0, 0), foot_r=("w", 0.13, LEDGE + A, 0.58), foot_l=("w", 0.11, LEDGE + A + 0.10, 0.48), fr_l=("w", 36, 4), hand=("c", 0.18, -0.45, 0.22), fd=("c", 0.1, -0.9, 0.4), curl=0.2),
         key(1.15, IDLE, hips=(0.012, LEDGE - 0.01, 0.75), foot_l=("w", 0.11, LEDGE + A, 0.78), foot_r=("w", 0.12, LEDGE + A, 0.68))]
    c = make(1.15, k)
    return pathed(c, [(0, 0, 0), (0.22, 0.38, 0), (0.45, 0.98, 0), (0.68, 1.62, 0.20), (0.90, 1.92, 0.52), (1.15, LEDGE, 0.75)])


def _climb(up=True):
    """Hand and opposite foot; holds are fixed, the body rises 0.9 m a cycle."""
    v, L, n = 0.9, 1.0, 14
    ks = []
    for i in range(n):
        u = i / n
        def hold(ph, top, stance=0.66):
            x = (u + ph) % 1.0
            if x < stance:
                return top - v * L * x, 0.0
            y = (x - stance) / (1 - stance)
            e = y * y * (3 - 2 * y)
            return top - v * L * stance * (1 - e), np.sin(np.pi * y)
        hl, a = hold(0.0, 1.92)
        hr, b = hold(0.5, 1.92)
        fr, c_ = hold(0.02, 0.80)
        fl, d = hold(0.52, 0.80)
        s = np.sin(2 * np.pi * u)
        ks.append(key(u * L, GRIP, hips=(0.03 * s, -0.02, 0.0), hr=(4, 0, 6 * s), spine=(2, 0, -5 * s), head=(-24, 8 * s, 0),
                      hand_l=("w", 0.17, hl, WALL - 0.03 - 0.09 * a), hand_r=("w", 0.17, hr, WALL - 0.03 - 0.09 * b), fd=("w", 0, 0.8, 0.45), pn=("w", 0, -0.35, 0.9), el=("w", 0.75, -0.75, -0.35), curl=0.55,
                      foot_l=("w", 0.15, fl, WALL - 0.13 - 0.10 * d), foot_r=("w", 0.15, fr, WALL - 0.13 - 0.10 * c_), fr=("w", -8, 22), kn=("w", 0.75, 0.1, 0.8)))
    c = make(L, ks, True)
    if not up:
        for b_ in c.rot:
            c.rot[b_] = c.rot[b_][::-1].copy()
        c.hips = c.hips[::-1].copy()
    c.speed = v
    c.wind = np.array([0, -0.9 if up else 0.9, 0])
    return c


def climb_up():
    return _climb(True)


def climb_down():
    return _climb(False)


def slide():
    k = lambda t, **kw: key(t, dict(hips=(0, -0.66, -0.12), hr=(-34, 12, 6), spine=(22, -6, 0), head=(18, -4, 0), foot_l=("w", 0.12, 0.13, 0.66), fr_l=("w", -26, 6), kn_l=("w", 0.1, 1, 0.3),
        foot_r=("w", 0.20, 0.13, 0.10), fr_r=("w", 12, -48), kn_r=("w", 0.55, 0.75, 0.6), hand_r=("w", 0.40, 0.11, -0.34), fd_r=("w", 0.5, -0.25, -0.8), pn_r=("w", 0, -1, 0), el_r=("w", 0.6, 0.5, -0.5),
        hand_l=("c", 0.30, -0.18, 0.34), fd_l=("c", 0.4, 0.1, 0.9), pn_l=("c", -0.3, -1, 0), curl=0.15), **kw)
    c = make(0.6, [k(0), k(0.3, spine=(20, -4, 0), hand_l=("c", 0.32, -0.14, 0.32))], True, {("head", 1): (1.5, 1, 0)}, 5.0, wind=(0, 0.5, 4.5))
    return c


def banner_slide():
    b = dict(GRIP, hips=(0, 0.02, -0.03), hr=(-6, 0, 0), spine=(8, 0, 0), head=(16, 14, 0), shrug=(10, 0), hand_l=("w", 0.055, 1.93, 0.24), hand_r=("w", 0.06, 1.72, 0.24),
             fd_l=("w", -0.75, 0.3, 0.35), fd_r=("w", -0.75, 0.3, 0.35), pn=("w", -0.2, -0.2, 0.95), curl=0.78, el=("w", 0.8, -0.7, -0.2),
             foot_l=("w", 0.045, 0.34, 0.20), foot_r=("w", 0.055, 0.25, 0.27), fr_l=("w", 34, -12), fr_r=("w", 28, -14), kn=("w", 0.65, 0.1, 0.9))
    return make(0.7, [key(0, b), key(0.35, b, hips=(0.012, 0.012, -0.045), head=(20, 18, 0))], True, wind=(0, 5.0, 0.6))


def swing():
    """Under a line: hands fixed at the grip. The controller tilts the whole
    figure along the arc; the clip adds only the lag of the body and legs."""
    n, L = 12, 1.6
    ks = []
    for i in range(n):
        u = i / n
        a = np.radians(7 * np.sin(2 * np.pi * u))
        r = LEDGE - HIP[1] - 0.02
        tuck = 0.5 - 0.5 * np.cos(2 * np.pi * u * 2 + 0.6)
        ks.append(key(u * L, GRIP, hips=(0, LEDGE - r * np.cos(a) - HIP[1], r * np.sin(a)), hr=(-np.degrees(a), 0, 0), spine=(8 * np.sin(2 * np.pi * u), 0, 0), head=(-6, 0, 0), shrug=(14, 0),
                      hand=("w", 0.17, LEDGE, 0.0), fd=("w", 0, 0.5, 0.85), pn=("w", 0, -0.85, 0.5), curl=0.85, el=("w", 0.8, -0.5, -0.5),
                      foot_l=("h", 0.09, -0.80 + 0.18 * tuck, 0.10 + 0.22 * np.cos(2 * np.pi * u)), foot_r=("h", 0.09, -0.78 + 0.10 * tuck, 0.02 + 0.20 * np.cos(2 * np.pi * u)), fr=("h", 32, 2)))
    return make(L, ks, True, wind=(0, 0, 0.5))


def balance_walk():
    v, L, n = 1.1, 1.0, 12
    ks = []
    for i in range(n):
        u = i / n
        def ft(ph, st=0.60):
            x = (u + ph) % 1.0
            if x < st:
                return v * L * (st / 2 - x), 0.0, 0.0, 6 * max(0, 1 - x * 12) * -1 + 20 * max(0, (x - 0.45) / 0.15)
            y = (x - st) / (1 - st)
            e = y * y * (3 - 2 * y)
            return v * L * (-st / 2 + e * st), 0.09 * np.sin(np.pi * y), 0.09 * np.sin(np.pi * y), 20 * (1 - y) - 6 * y
        l, r = ft(0), ft(0.5)
        s = np.sin(2 * np.pi * u)
        ks.append(key(u * L, hips=(0.018 * np.sin(2 * np.pi * u + 0.7), -0.045 + 0.012 * np.cos(4 * np.pi * u), 0), hr=(3, 5 * np.cos(2 * np.pi * u), 3 * s), spine=(4, -6 * np.cos(2 * np.pi * u), -6 * s), head=(14, 0, 3 * s),
                      hand_l=("c", 0.50, -0.10 + 0.07 * s, 0.06), hand_r=("c", 0.50, -0.10 - 0.07 * s, 0.06), fd=("c", 1, 0.12, 0.15), pn=("c", 0, -1, 0), el=("c", 0.1, -0.6, -0.8), curl=0.08,
                      foot_l=("w", 0.025 + l[2], A + l[1] + 0.0015 * max(l[3], 0), l[0]), foot_r=("w", 0.025 + r[2], A + r[1] + 0.0015 * max(r[3], 0), r[0]), fr_l=("w", l[3], 5), fr_r=("w", r[3], 5)))
    return make(L, ks, True, speed=v)


def balance_idle():
    b = dict(hips=(0, -0.05, 0), hr=(2, 0, 0), spine=(4, 0, 0), head=(12, 0, 0), foot_l=("w", 0.02, A, 0.16), foot_r=("w", 0.02, A, -0.14), fr=("w", 0, 5), hand=("c", 0.50, -0.10, 0.05), fd=("c", 1, 0.12, 0.15), pn=("c", 0, -1, 0), el=("c", 0.1, -0.6, -0.8), curl=0.08)
    return make(2.4, [key(0, b, hand_l=("c", 0.50, -0.02, 0.05), hand_r=("c", 0.49, -0.20, 0.05), spine=(4, 0, 4), hr=(2, 0, -2)),
                      key(1.0, b, hand_l=("c", 0.49, -0.20, 0.08), hand_r=("c", 0.50, 0.02, 0.04), spine=(5, 0, -5), hr=(2, 0, 3)), key(1.7, b)], True)


def awning_bounce():
    k = [key(0, AIR, hips=(0, -0.12, 0), hr=(6, 0, 0), foot=("w", 0.16, A, 0.06), fr=("w", 0, 12), hand=("c", 0.42, 0.02, 0.10)),
         key(0.12, hips=(0, -0.44, -0.05), hr=(20, 0, 0), spine=(22, 0, 0), head=(-22, 0, 0), foot=("w", 0.17, A, 0.08), fr=("w", 0, 14), hand=("c", 0.30, -0.38, -0.12), fd=("c", 0.4, -0.8, -0.3), curl=0.2),
         key(0.28, AIR, hips=(0, 0.05, 0.02), hr=(4, 0, 0), spine=(-6, 0, 0), head=(-14, 0, 0), foot=("w", 0.14, A + 0.10, 0), fr=("w", 48, 8), toe=-30, hand=("c", 0.26, 0.36, 0.22), fd=("c", 0.3, 0.9, 0.2), curl=0.1),
         key(0.5, AIR, hips=(0, 0.06, 0), foot_l=("h", 0.13, -0.50, 0.10), foot_r=("h", 0.12, -0.58, 0.24), hand=("c", 0.42, 0.12, 0.10))]
    return make(0.5, k)


def crouch_perch():
    b = dict(hips=(0, -0.50, -0.10), hr=(26, 0, 0), spine=(26, 0, 0), head=(-34, 0, 0), foot_l=("w", 0.13, A, 0.12), foot_r=("w", 0.13, A + 0.055, -0.10), fr_l=("w", 0, 14), fr_r=("w", 28, 16), toe_r=-28, kn=("w", 0.35, 0, 1),
             hand_l=("w", 0.17, 0.50, 0.38), fd_l=("w", -0.45, -0.8, 0.3), pn_l=("w", -0.4, -0.5, -0.5), hand_r=("w", 0.10, 0.12, 0.42), fd_r=("w", 0.1, -0.35, 0.9), pn_r=("w", 0, -1, -0.2), curl=0.2)
    return make(4.0, [key(0, b), key(2.0, b, head=(-30, 26, 0), spine=(27, 8, 0), hips=(0.01, -0.505, -0.10)), key(3.1, b, head=(-32, -18, 0), spine=(26, -5, 0))], True, {("spine", 0): (0.9, 2, 0)})


ALL = [idle, idle_look, walk, jog, sprint, turn_180, jump_start, fall, land, land_hard, roll, roll_quick, soar, vault, step_up, wallrun_up, hang, shimmy_l, shimmy_r, mantle,
       climb_up, climb_down, slide, banner_slide, swing, balance_walk, balance_idle, awning_bounce, carry_walk, carry_idle, crouch_perch, warden_run]
