"""Manners, work and trouble."""
import numpy as np

import mocap as C
from clips_move import IDLE
from pose import ANK, key, make

A = ANK
ON_HIP = dict(hand=("h", 0.185, 0.09, 0.02), fd=("h", -0.55, -0.35, 0.75), pn=("h", -0.9, 0.1, -0.35), el=("h", 1, 0.15, -0.35), curl=0.3)


ON_HIP_L = {n + "_l": v for n, v in ON_HIP.items()}
CROSSED = dict(hand_l=("c", -0.215, -0.235, 0.185), fd_l=("c", -0.9, 0.15, -0.15), pn_l=("c", 0, -0.2, -1), hand_r=("c", -0.18, -0.275, 0.215), fd_r=("c", -0.95, 0.1, -0.1), pn_r=("c", 0, -0.2, -1), el=("c", 0.6, -0.9, 0.1), curl=0.3)


def bow():
    k = [key(0, IDLE),
         key(0.55, IDLE, hr=(24, 0, 0), spine=(30, 0, 0), head=(16, 0, 0), hips=(0, -0.03, -0.10), hand_r=("c", -0.10, -0.27, 0.17), fd_r=("c", -0.95, 0.15, 0.1), pn_r=("c", 0, 0.1, -1), el_r=("c", 0.6, -0.7, 0), hand_l=("c", 0.20, -0.48, -0.10)),
         key(1.05, IDLE, hr=(25, 0, 0), spine=(31, 0, 0), head=(18, 0, 0), hips=(0, -0.03, -0.10), hand_r=("c", -0.10, -0.27, 0.17), fd_r=("c", -0.95, 0.15, 0.1), pn_r=("c", 0, 0.1, -1), el_r=("c", 0.6, -0.7, 0), hand_l=("c", 0.20, -0.48, -0.10)),
         key(1.7, IDLE)]
    return make(1.7, k)


def cut():
    """Right hand slashes across a taut line at head height."""
    k = [key(0, IDLE),
         key(0.16, IDLE, spine=(-4, -22, -4), head=(-10, 8, 0), hand_r=("c", 0.20, 0.10, 0.02), fd_r=("c", -0.2, 0.9, 0.2), pn_r=("c", -0.6, 0, 0.8), el_r=("c", 0.9, -0.2, -0.4), curl_r=0.85, hand_l=("c", -0.02, 0.05, 0.42), fd_l=("c", -0.1, 0.8, 0.5), curl_l=0.7),
         key(0.30, IDLE, spine=(10, 26, 4), head=(-4, -8, 0), hips=(0, -0.05, 0.03), hand_r=("c", -0.26, -0.16, 0.42), fd_r=("c", -0.8, -0.1, 0.6), pn_r=("c", -0.3, -0.9, 0), el_r=("c", 0.8, -0.4, 0), curl_r=0.85, hand_l=("c", -0.02, 0.04, 0.42), fd_l=("c", -0.1, 0.8, 0.5), curl_l=0.7),
         key(0.44, IDLE, spine=(8, 24, 4), hips=(0, -0.05, 0.03), hand_r=("c", -0.24, -0.34, 0.30), fd_r=("c", -0.7, -0.5, 0.5), pn_r=("c", -0.3, -0.9, 0), el_r=("c", 0.8, -0.4, 0), curl_r=0.85, hand_l=("c", 0.06, -0.25, 0.30), curl_l=0.4),
         key(0.7, IDLE)]
    return make(0.7, k)


def interact():
    r = dict(hand_r=("c", -0.02, -0.16, 0.46), fd_r=("c", -0.1, 0.1, 1), pn_r=("c", -0.5, -0.8, 0), el_r=("c", 0.6, -0.8, -0.2), spine=(9, 10, 0), head=(12, -4, 0), hips=(0, -0.02, 0.03))
    return make(0.9, [key(0, IDLE), key(0.28, IDLE, curl_r=0.12, **r), key(0.45, IDLE, curl_r=0.75, **r), key(0.9, IDLE)])


def caught():
    """Hauled up short by the collar, hands in the air, then the water comes: read
    from the outline alone, over in the time the wardens need."""
    f = dict(foot_l=("w", 0.12, A, 0.10), foot_r=("w", 0.13, A, -0.14), fr_r=("w", 0, 24))
    up = dict(fd=("c", 0.25, 1, 0.1), pn=("c", 0, 0, 1), el=("c", 0.8, -0.8, 0.1), curl=0.06)
    wring = dict(hand=("c", 0.26, -0.36, 0.14), fd=("c", 0.55, -0.7, 0.3), pn=("c", -0.4, -0.5, 0.6), el=("c", 0.8, -0.3, -0.5), curl=0.12)
    k = [key(0, IDLE),
         key(0.12, f, hips=(0, 0.045, -0.13), hr=(-10, 0, 0), spine=(-16, 6, 0), head=(-18, 0, 0), shrug=(26, 0), foot_l=("w", 0.12, A + 0.07, 0.13), fr_l=("w", 30, 9), foot_r=("w", 0.13, A + 0.05, -0.14), fr_r=("w", 26, 24),
             hand=("c", 0.32, 0.16, 0.16), **up),
         key(0.34, f, hips=(0, 0.03, -0.09), hr=(-6, 0, 0), spine=(-6, 4, 4), head=(2, -20, 8), shrug=(24, 0), foot_l=("w", 0.12, A + 0.05, 0.11), fr_l=("w", 22, 9), foot_r=("w", 0.13, A + 0.04, -0.14), fr_r=("w", 22, 24),
             hand=("c", 0.24, 0.20, 0.20), **up),
         key(0.80, f, hips=(0, 0.02, -0.08), hr=(-4, 0, 0), spine=(-4, 2, 4), head=(6, -24, 8), shrug=(22, 0), hand=("c", 0.23, 0.17, 0.21), **up),
         key(1.02, f, hips=(0, -0.15, -0.06), hr=(10, -4, 0), spine=(30, -8, 0), head=(26, 14, 0), shrug=(26, 0), hand=("c", -0.02, 0.15, 0.25), fd=("c", -0.45, 0.9, 0), pn=("c", 0, 0.1, 1), el=("c", 0.7, -0.7, 0.2), curl=0.2, lid=45),
         key(1.45, f, hips=(0, -0.13, -0.05), hr=(8, 0, 0), spine=(26, 0, 0), head=(24, 0, 0), shrug=(18, 0), lid=35, **wring),
         key(1.75, f, hips=(0, -0.08, -0.04), hr=(5, 0, 0), spine=(20, 0, 0), head=(22, 16, 0), shrug=(12, 0), lid=30, **wring),
         key(1.93, f, hips=(0, -0.08, -0.04), hr=(5, 0, 0), spine=(18, 0, 0), head=(20, -18, 0), shrug=(12, 0), lid=30, **wring),
         key(2.12, f, hips=(0, -0.07, -0.03), hr=(5, 0, 0), spine=(18, 0, 0), head=(26, 4, 0), shrug=(10, 0), lid=8, **wring),
         key(2.7, IDLE, spine=(14, 0, 0), head=(20, 0, 0))]
    return make(2.7, k)


def collar():
    """The warden's half of it: an arm goes out, takes hold and lifts; the other
    hand calls for the bucket."""
    f = dict(foot_l=("w", 0.12, A, 0.24), foot_r=("w", 0.14, A, -0.16), fr_r=("w", 0, 30))
    hold = dict(fd_r=("c", -0.25, 0.35, 0.9), pn_r=("c", -0.7, -0.7, 0), el_r=("c", 0.8, -0.6, 0), curl_r=0.9)
    call = dict(hand_l=("c", 0.16, 0.40, 0.10), fd_l=("c", 0.1, 1, 0.1), pn_l=("c", -0.3, 0, 1), el_l=("c", 0.9, -0.2, 0), curl_l=0.12)
    k = [key(0, IDLE),
         key(0.12, f, hips=(0, -0.07, 0.10), hr=(8, 14, 0), spine=(12, 16, 0), head=(-4, -24, 0), hand_r=("c", 0.0, -0.02, 0.53), hand_l=("c", 0.18, -0.36, -0.10), **(hold | dict(curl_r=0.2))),
         key(0.32, f, hips=(0, -0.01, 0.05), hr=(-3, 12, 0), spine=(-6, 14, 0), head=(4, -22, 0), hand_r=("c", 0.02, 0.10, 0.49), jaw=9, **hold, **call),
         key(0.62, f, hips=(0, -0.01, 0.05), hr=(-3, 12, 0), spine=(-6, 12, 0), head=(2, 26, 0), hand_r=("c", 0.02, 0.10, 0.49), jaw=11, **hold, **(call | dict(hand_l=("c", 0.05, 0.42, 0.12)))),
         key(0.95, f, hips=(0, -0.02, 0.03), hr=(-6, 8, 0), spine=(-10, 6, 0), head=(4, -26, -6), hand_r=("c", 0.04, 0.08, 0.50), hand_l=("c", 0.02, 0.06, 0.24), fd_l=("c", -0.3, 1, 0), pn_l=("c", 0, 0, 1), el_l=("c", 0.8, -0.6, 0), curl_l=0.12, **hold),
         key(1.35, f, hips=(0, -0.02, 0.02), hr=(-2, 6, 0), spine=(-2, 6, 0), head=(10, -8, 0), hand_r=("c", 0.06, -0.20, 0.36), fd_r=("c", 0, 0.2, 1), pn_r=("c", -1, 0, 0), el_r=("c", 0.5, -0.9, 0), curl_r=0.3, **ON_HIP_L),
         key(2.4, IDLE, hr=(-2, 0, 0), spine=(-3, 0, 0), head=(6, 0, 0), **ON_HIP_L)]
    return make(2.4, k)


def talk_a():
    return C.soften(C.standing("18_08", 8.5, 15.0))


def talk_b():
    return C.soften(C.standing("19_08", 0.3, 7.5))


def haggle():
    """Offers a price on an open palm, is shocked at the answer, counts it out."""
    f = dict(foot_l=("w", 0.11, A, 0.07), foot_r=("w", 0.12, A, -0.09), fr_r=("w", 0, 22))
    rest = dict(hand_l=("h", 0.185, 0.09, 0.02), fd_l=("h", -0.55, -0.35, 0.75), pn_l=("h", -0.9, 0.1, -0.35), el_l=("h", 1, 0.15, -0.35), curl_l=0.3)
    palm = dict(f, **rest, hand_r=("c", 0.06, -0.20, 0.38), fd_r=("c", 0.1, 0.15, 1), pn_r=("c", 0, 1, 0.1), el_r=("c", 0.45, -0.9, -0.1), curl_r=0.14, spine=(8, 8, 2), head=(4, -10, 5))
    both = dict(f, hand=("c", 0.22, -0.12, 0.26), fd=("c", 0.45, 0.35, 0.8), pn=("c", -0.1, 1, 0), el=("c", 0.5, -0.9, -0.2), curl=0.12, shrug=(9, 0), spine=(-6, 0, 0), head=(-4, 0, -8), hips=(0, -0.01, -0.035))
    count = dict(f, hand_l=("c", -0.03, -0.17, 0.27), fd_l=("c", -0.5, 0.2, 0.7), pn_l=("c", 0, 1, -0.2), el_l=("c", 0.6, -0.8, 0), curl_l=0.2, hand_r=("c", 0.00, -0.08, 0.27), fd_r=("c", -0.6, -0.35, 0.6), pn_r=("c", -0.2, -0.9, 0), el_r=("c", 0.75, -0.6, 0), curl_r=0.55, spine=(12, 0, 0), head=(16, 0, 0))
    tap = dict(count, hand_r=("c", 0.00, -0.125, 0.27))
    return make(5.6, [key(0, palm), key(0.35, palm, hand_r=("c", 0.06, -0.24, 0.40), head=(8, -8, 5), jaw=5), key(0.7, palm, jaw=2), key(1.05, palm, hand_r=("c", 0.07, -0.245, 0.40), jaw=6),
                      key(1.75, both, jaw=7), key(2.2, both, head=(-2, 14, -6), jaw=3), key(2.6, both, head=(-2, -12, -6), jaw=5), key(3.2, count), key(3.45, tap, jaw=5), key(3.7, count, jaw=2), key(3.95, tap, jaw=6),
                      key(4.2, count, jaw=2), key(4.45, tap, jaw=5), key(4.75, count, head=(4, -6, 3))], True)


def whisper():
    b = dict(IDLE, hips=(0.03, -0.03, 0.04), hr=(6, -10, 3), spine=(12, -8, 4), hand_r=("c", -0.115, 0.135, 0.20), fd_r=("c", -0.12, 1, 0.05), pn_r=("c", -0.85, 0, -0.45), el_r=("c", 0.5, -0.9, 0.1), curl_r=0.12)
    return make(3.0, [key(0, b, head=(8, -24, 6)), key(1.0, b, head=(11, -20, 8), spine=(14, -8, 4)), key(1.9, b, head=(6, -28, 5), jaw=3), key(2.4, b, head=(10, -22, 7))], True, {("jaw", 0): (2.2, 9, 0), ("head", 0): (0.8, 7, 1)})


def point_shout():
    f = dict(foot_l=("w", 0.11, A, 0.16), foot_r=("w", 0.13, A, -0.16), fr_r=("w", 0, 26))
    p = dict(f, hips=(0, -0.05, 0.06), hr=(4, 14, 0), spine=(4, 14, 0), head=(-2, -24, 0), hand_r=("c", 0.06, 0.02, 0.555), fd_r=("c", 0.0, 0.05, 1), pn_r=("c", -0.5, -0.85, 0), el_r=("c", 0.5, -0.9, 0), curl_r=0.72, hand_l=("c", 0.18, -0.40, -0.10), curl_l=0.6)
    c = make(1.8, [key(0, IDLE), key(0.14, p, spine=(-6, -8, 0), hand_r=("c", 0.16, -0.02, 0.20), fd_r=("c", 0, 0.7, 0.7)), key(0.34, p, jaw=13), key(0.62, p, jaw=5, spine=(6, 12, 0)), key(0.84, p, jaw=14, hand_r=("c", 0.06, -0.02, 0.555)),
                   key(1.15, p, jaw=6), key(1.4, p, jaw=1), key(1.8, IDLE)])
    # The pointing finger straightens out of the fist.
    from scipy.spatial.transform import Rotation as R
    t = np.arange(c.T) / 30
    w = np.clip((t - 0.1) / 0.15, 0, 1) * np.clip((1.75 - t) / 0.3, 0, 1)
    for k in (1, 2, 3):
        r = R.from_matrix(c.rot[f"RightIndex{k}"]).as_rotvec()
        c.rot[f"RightIndex{k}"] = R.from_rotvec(r * (1 - 0.97 * w[:, None])).as_matrix()
    return c


def stare():
    b = dict(IDLE, **ON_HIP) | dict(hips=(0.02, -0.012, 0.02), hr=(3, 0, 2), spine=(7, 0, -2), head=(-1, 0, 0))
    return make(3.6, [key(0, b, head=(0, 0, 4)), key(1.4, b, head=(4, 3, 7), spine=(10, 0, -2)), key(2.6, b, head=(-2, -3, 2))], True, {("spine", 0): (0.8, 1, 0)})


def throw_water():
    f = dict(foot_l=("w", 0.12, A, 0.20), foot_r=("w", 0.14, A, -0.18), fr_r=("w", 0, 30))
    g = dict(fd=("c", -0.5, -0.5, 0.6), pn=("c", -0.85, 0.2, -0.1), curl=0.6, el=("c", 0.8, -0.5, -0.4))
    k = [key(0, f, hand=("h", 0.13, 0.02, 0.24), spine=(8, 0, 0), **g),
         key(0.30, f, hips=(0, -0.09, -0.08), hr=(4, -26, 0), spine=(12, -26, 0), head=(-6, 40, 0), hand_l=("h", -0.02, -0.02, 0.24), hand_r=("h", 0.30, 0.04, 0.04), **g),
         key(0.52, f, hips=(0, -0.04, 0.10), hr=(6, 12, 0), spine=(2, 16, 0), head=(-4, -18, 0), hand=("c", 0.0, -0.06, 0.48), **(g | dict(fd=("c", -0.3, 0.3, 0.9)))),
         key(0.72, f, hips=(0, -0.05, 0.09), hr=(6, 16, 0), spine=(6, 20, 0), head=(0, -22, 0), hand=("c", 0.0, 0.05, 0.44), **(g | dict(fd=("c", -0.3, 0.6, 0.7)))),
         key(1.2, IDLE)]
    return make(1.2, k)


def buried():
    """Fighting out from under a wet sheet."""
    f = dict(foot_l=("w", 0.15, A, 0.12), foot_r=("w", 0.16, A, -0.14), fr=("w", 0, 14), fd=("c", 0, 0.8, 0.5), pn=("c", 0, 0.3, 0.9), el=("c", 0.9, -0.5, 0.1), curl=0.35)
    k = [key(0, f, hips=(0.03, -0.22, 0), hr=(12, 10, 4), spine=(24, 10, 5), head=(18, 8, 0), hand_l=("c", 0.05, 0.12, 0.30), hand_r=("c", 0.14, -0.04, 0.34)),
         key(0.35, f, hips=(-0.04, -0.17, 0.02), hr=(8, -14, -5), spine=(16, -16, -6), head=(8, -16, 0), hand_l=("c", 0.18, -0.02, 0.32), hand_r=("c", 0.04, 0.28, 0.20)),
         key(0.70, f, hips=(0.02, -0.26, -0.03), hr=(16, 6, 3), spine=(30, 4, 6), head=(22, 14, 0), hand_l=("c", 0.10, 0.25, 0.24), hand_r=("c", 0.22, 0.05, 0.28)),
         key(1.05, f, hips=(-0.02, -0.19, 0.01), hr=(10, -8, -4), spine=(20, -10, -5), head=(12, -10, 0), hand_l=("c", 0.02, 0.05, 0.38), hand_r=("c", 0.12, 0.20, 0.26))]
    return make(1.4, k, True)


SEAT = 0.46


def sit():
    h = SEAT + 0.085 - 0.95
    b = dict(hips=(0, h, -0.02), hr=(-6, 0, 0), spine=(12, 0, 0), head=(2, 0, 0), foot_l=("w", 0.13, A, 0.42), foot_r=("w", 0.14, A, 0.34), fr=("w", 0, 10), kn=("w", 0.12, 0.6, 1),
             hand=("h", 0.13, 0.150, 0.37), fd=("h", -0.25, -0.12, 0.95), pn=("h", 0, -1, -0.1), el=("h", 0.9, 0.1, -0.5), curl=0.22)
    return make(5.0, [key(0, b), key(2.0, b, head=(4, 24, 0), spine=(11, 5, 0)), key(3.6, b, head=(8, -10, 2), spine=(14, -2, 1))], True, {("spine", 0): (0.9, 2, 0)})


def sweep():
    """Broom held in both hands, bristles ahead of the feet; two strokes a loop."""
    f = dict(foot_l=("w", 0.12, A, 0.16), foot_r=("w", 0.13, A, -0.16), fr_r=("w", 0, 26))
    g = dict(curl=0.72, fd_l=("c", -0.7, -0.35, 0.5), fd_r=("c", -0.7, -0.2, 0.6), pn=("c", -0.45, -0.1, -0.8), el=("c", 0.8, -0.7, -0.2))
    k = [key(0, f, hr=(9, -8, 0), spine=(18, -12, 0), head=(10, 8, 0), hips=(-0.02, -0.05, 0), hand_l=("c", -0.05, -0.40, 0.30), hand_r=("c", 0.07, -0.19, 0.27), **g),
         key(0.7, f, hr=(10, 12, 0), spine=(20, 14, 0), head=(12, -12, 0), hips=(0.03, -0.06, 0.03), hand_l=("c", 0.14, -0.36, 0.36), hand_r=("c", -0.03, -0.17, 0.30), **g),
         key(1.05, f, hr=(8, 4, 0), spine=(16, 2, 0), head=(10, 0, 0), hips=(0.0, -0.04, 0.01), hand_l=("c", 0.04, -0.34, 0.34), hand_r=("c", 0.02, -0.16, 0.27), **g)]
    return make(1.4, k, True)


def sleep_stand():
    """Dozing on the feet with folded arms, back against something."""
    b = dict(hips=(0, -0.035, -0.10), hr=(-6, 0, 0), spine=(10, 0, 0), head=(30, 6, 6), foot_l=("w", 0.12, A, 0.16), foot_r=("w", 0.12, A, 0.10), fr=("w", 0, 12), shrug=(3, 0),
             hand_l=("c", -0.215, -0.235, 0.185), fd_l=("c", -0.9, 0.15, -0.15), pn_l=("c", 0, -0.2, -1), hand_r=("c", -0.18, -0.275, 0.215), fd_r=("c", -0.95, 0.1, -0.1), pn_r=("c", 0, -0.2, -1), el=("c", 0.6, -0.9, 0.1), curl=0.3, lid=30)
    return make(5.0, [key(0, b), key(2.4, b, head=(36, 9, 9), spine=(12, 0, 2), hips=(0.008, -0.045, -0.10)), key(2.9, b, head=(24, 4, 3), spine=(9, 0, 1)), key(3.5, b, head=(29, 6, 5))], True, {("spine", 0): (1.3, 2, 0)})


# --- standing about, each in their own way -----------------------------------------

def idle_hip():
    """Weight on one leg, a hand on the hip, and over to the other after a while."""
    a = dict(IDLE, **ON_HIP_L) | dict(hips=(0.045, -0.018, 0), hr=(0, 4, -4), spine=(4, -3, 5), head=(2, 6, -3))
    b = dict(IDLE) | dict(hips=(-0.045, -0.018, 0), hr=(0, -4, 4), spine=(5, 3, -5), head=(4, -8, 3), hand_r=("c", 0.05, -0.50, 0.08))
    return make(9.0, [key(0, a), key(2.2, a, head=(0, 24, -2)), key(3.8, a, head=(4, 2, -3)), key(4.8, b, **ON_HIP_L), key(6.4, b, head=(2, -26, 3), **ON_HIP_L), key(7.8, b, **ON_HIP_L)], True, {("spine", 0): (0.8, 3, 0)})


def idle_crossed():
    b = dict(IDLE, **CROSSED) | dict(hips=(0.03, -0.014, -0.01), hr=(-2, 0, -3), spine=(3, 0, 3), head=(3, 0, 0))
    c = dict(b, hips=(-0.035, -0.016, -0.01), hr=(-2, 0, 3), spine=(3, 0, -3))
    return make(8.0, [key(0, b), key(1.8, b, head=(1, 22, 3)), key(3.4, b, head=(6, -4, 0)), key(4.6, c, head=(3, -6, 0)), key(6.2, c, head=(0, -24, -4)), key(7.2, c)], True, {("spine", 0): (0.8, 3, 0)})


def idle_brow():
    """Wipes a hot brow, eases the back, goes on waiting."""
    b = dict(IDLE)
    w = dict(hand_r=("c", -0.10, 0.235, 0.155), fd_r=("c", -0.95, 0.2, 0.1), pn_r=("c", 0, -0.25, -1), el_r=("c", 0.9, -0.1, 0.4), curl_r=0.25, spine=(4, 4, 0))
    return make(8.5, [key(0, b), key(1.6, b, head=(0, 14, 0)), key(2.3, b, head=(10, 8, 0), **w), key(2.9, b, head=(12, -8, 3), **(w | dict(hand_r=("c", 0.01, 0.23, 0.13)))), key(3.8, b),
                      key(5.0, b, hr=(-6, 0, 0), spine=(-12, 0, 0), head=(-8, 0, 0), **ON_HIP), key(5.9, b, hr=(-6, 0, 0), spine=(-13, 5, 0), head=(-10, 6, 5), **ON_HIP), key(7.2, b, head=(4, -10, 0))], True, {("spine", 0): (0.8, 3, 0)})


# --- by trade -----------------------------------------------------------------------

def call_wares():
    """Calls across the street from behind a cupped hand, then shows what there is."""
    f = dict(foot_l=("w", 0.12, A, 0.10), foot_r=("w", 0.13, A, -0.08), fr_r=("w", 0, 22))
    cup = dict(hand_l=("c", -0.075, 0.115, 0.20), fd_l=("c", -0.15, 1, 0.15), pn_l=("c", -0.75, 0, -0.5), el_l=("c", 0.7, -0.8, 0.1), curl_l=0.16)
    show = dict(hand_r=("c", 0.26, -0.20, 0.34), fd_r=("c", 0.5, 0.1, 0.85), pn_r=("c", 0, 1, 0.1), el_r=("c", 0.6, -0.9, -0.1), curl_r=0.12)
    low = dict(hand_r=("c", 0.10, -0.42, 0.12), curl_r=0.3)
    a = dict(f, hips=(0, -0.01, 0.03), spine=(6, 0, 0), **cup)
    return make(5.6, [key(0, a, head=(-6, 26, 0), hr=(0, 10, 0), **low), key(0.3, a, head=(-10, 28, 0), hr=(0, 10, 0), jaw=15, **low), key(0.95, a, head=(-8, 24, 0), hr=(0, 8, 0), jaw=11, **low), key(1.15, a, head=(-4, 10, 0), jaw=2, **low),
                      key(1.6, a, head=(-8, -24, 0), hr=(0, -10, 0), jaw=15, **low), key(2.3, a, head=(-8, -26, 0), hr=(0, -10, 0), jaw=12, **low), key(2.6, a, head=(-2, -10, 0), jaw=2, **low),
                      key(3.2, f, spine=(9, 6, 0), head=(4, -6, 4), hand_l=("c", 0.16, -0.24, 0.30), fd_l=("c", 0.3, 0.1, 0.9), pn_l=("c", 0, 1, 0.1), el_l=("c", 0.6, -0.9, 0), curl_l=0.15, jaw=6, **show),
                      key(3.7, f, spine=(10, 8, 0), head=(6, 6, 5), hand_l=("c", 0.18, -0.27, 0.33), fd_l=("c", 0.4, 0, 0.9), pn_l=("c", 0, 1, 0.1), el_l=("c", 0.6, -0.9, 0), curl_l=0.12, jaw=3, **show),
                      key(4.7, f, spine=(5, 0, 0), head=(0, 14, 0), hand_l=("c", 0.10, -0.42, 0.12), **low)], True)


def browse():
    """Leans in, picks something up, turns it over, puts it back."""
    f = dict(foot_l=("w", 0.11, A, 0.10), foot_r=("w", 0.12, A, -0.08), fr_r=("w", 0, 20))
    r = dict(hand_r=("c", 0.0, -0.30, 0.42), fd_r=("c", -0.1, -0.35, 0.9), pn_r=("c", -0.2, -0.95, 0), el_r=("c", 0.6, -0.6, -0.3))
    up = dict(hand_r=("c", -0.06, -0.17, 0.30), fd_r=("c", -0.5, 0.35, 0.7), pn_r=("c", -0.4, 0.6, -0.4), el_r=("c", 0.6, -0.9, 0), curl_r=0.62, hand_l=("c", -0.05, -0.20, 0.29), fd_l=("c", -0.6, 0.1, 0.7), pn_l=("c", 0, 0.9, -0.3), el_l=("c", 0.6, -0.9, 0), curl_l=0.3)
    side = dict(hand_l=("c", 0.06, -0.44, 0.10), curl_l=0.3)
    return make(7.0, [key(0, f, spine=(10, 0, 0), head=(20, 14, 0), **side), key(1.1, f, spine=(12, -4, 0), head=(20, -12, 0), **side), key(1.8, f, hr=(6, 0, 0), spine=(20, 6, 0), head=(16, -10, 0), curl_r=0.12, **r, **side),
                      key(2.1, f, hr=(6, 0, 0), spine=(20, 6, 0), head=(16, -10, 0), curl_r=0.6, **r, **side), key(3.0, f, spine=(9, 0, 0), head=(26, -4, 6), **up), key(3.9, f, spine=(9, 0, 0), head=(26, 2, -5), **(up | dict(fd_r=("c", -0.5, 0.7, 0.3), pn_r=("c", 0.3, 0.4, -0.8)))),
                      key(4.8, f, spine=(9, 0, 0), head=(10, 0, 9), **up), key(5.6, f, hr=(6, 0, 0), spine=(19, 6, 0), head=(18, -8, 0), curl_r=0.35, **r, **side), key(6.3, f, spine=(10, 2, 0), head=(18, 4, 0), **side)], True)


def fold_wash():
    """Shakes a cloth out, brings the corners together, twice, and lays it down.
    CharacterVisual hangs the cloth between the hands."""
    f = dict(foot_l=("w", 0.12, A, 0.08), foot_r=("w", 0.12, A, -0.08), fr_r=("w", 0, 18))
    g = dict(fd=("c", -0.25, 0.15, 0.95), pn=("c", -0.75, -0.6, 0), el=("c", 0.8, -0.7, -0.1), curl=0.6)
    wide = dict(f, spine=(0, 0, 0), head=(14, 0, 0), hand=("c", 0.14, 0.02, 0.40), **g)
    shut = dict(f, spine=(6, 0, 0), head=(20, 0, 0), hand=("c", -0.15, -0.02, 0.36), **g)
    half = dict(f, spine=(8, 0, 0), head=(24, 0, 0), hand=("c", -0.04, -0.14, 0.34), **g)
    lay = dict(f, hr=(12, 0, 0), spine=(24, 10, 0), head=(14, 4, 0), hips=(0, -0.05, 0), hand=("c", -0.10, -0.36, 0.36), **g)
    return make(6.0, [key(0, wide), key(0.22, wide, hand=("c", 0.15, 0.09, 0.38), spine=(-3, 0, 0)), key(0.42, wide, hand=("c", 0.15, -0.07, 0.42), spine=(5, 0, 0)), key(0.9, wide), key(1.7, shut), key(2.1, shut, hand=("c", -0.15, -0.03, 0.35)),
                      key(2.7, half), key(3.4, dict(shut, hand=("c", -0.15, -0.14, 0.33))), key(4.2, lay), key(4.6, lay), key(5.3, f, spine=(12, 0, 0), head=(16, 6, 0), hand=("c", 0.06, -0.22, 0.36), **g)], True)


def shade_eyes():
    """Hand over the eyes against the sun, looking slowly along the street."""
    b = dict(IDLE, **ON_HIP_L) | dict(hips=(0.02, -0.012, 0.01), hr=(0, 0, -2), spine=(2, 0, 2), hand_r=("c", -0.045, 0.275, 0.175), fd_r=("c", -0.93, 0.16, 0.2), pn_r=("c", 0.05, -0.95, 0.1), el_r=("c", 0.95, -0.15, 0.25), curl_r=0.05)
    return make(6.0, [key(0, b, head=(-2, 20, 0), hr=(0, 6, -2)), key(1.4, b, head=(-3, 26, 0), hr=(0, 8, -2)), key(2.9, b, head=(0, -6, 0)), key(4.0, b, head=(-3, -26, 0), hr=(0, -8, -2)), key(4.9, b, head=(-3, -24, 0), hr=(0, -8, -2))], True, {("spine", 0): (0.7, 2, 0)})


# --- when something happens ------------------------------------------------------------

def _finger(c, a, b, side="Right"):
    """Straighten the pointing finger out of the fist between a and b seconds."""
    from scipy.spatial.transform import Rotation as R
    t = np.arange(c.T) / 30
    w = np.clip((t - a) / 0.15, 0, 1) * np.clip((b - t) / 0.3, 0, 1)
    for k in (1, 2, 3):
        r = R.from_matrix(c.rot[f"{side}Index{k}"]).as_rotvec()
        c.rot[f"{side}Index{k}"] = R.from_rotvec(r * (1 - 0.97 * w[:, None])).as_matrix()
    return c


def point_after():
    """There, that way: a neighbour's pointing arm, less than a shout."""
    p = dict(IDLE, hips=(0.02, -0.01, 0.02), hr=(0, 12, 0), spine=(3, 14, 0), head=(-2, -20, 0), hand_r=("c", 0.10, -0.03, 0.51), fd_r=("c", 0.05, 0.05, 1), pn_r=("c", -0.6, -0.75, 0), el_r=("c", 0.5, -0.9, 0), curl_r=0.72)
    return _finger(make(2.6, [key(0, IDLE), key(0.35, IDLE, head=(-2, -14, 0), hr=(0, 6, 0), hand_r=("c", 0.13, -0.20, 0.26), fd_r=("c", 0, 0.5, 0.8), pn_r=("c", -0.6, -0.7, 0), el_r=("c", 0.5, -0.9, 0), curl_r=0.6),
                              key(0.6, p, jaw=5), key(1.05, p, head=(-2, 24, 0), jaw=8), key(1.5, p, hand_r=("c", 0.10, 0.0, 0.52), head=(-3, -22, 0), jaw=2), key(1.9, p), key(2.6, IDLE)]), 0.3, 2.3)


def look_up():
    b = dict(IDLE, hips=(0, -0.01, -0.03), hr=(-5, 0, 0), spine=(-10, 0, 0), head=(-30, 0, 0), jaw=5, hand_r=("c", -0.07, -0.06, 0.24), fd_r=("c", -0.5, 0.8, 0.2), pn_r=("c", -0.2, 0, -1), el_r=("c", 0.6, -0.9, 0), curl_r=0.25)
    return make(3.0, [key(0, b), key(1.2, b, head=(-33, 9, 3)), key(2.2, b, head=(-29, -8, -2))], True, {("spine", 0): (0.7, 1, 0)})


def look_about():
    """Lost the trail: stops, leans, looks both ways and behind a shoulder."""
    f = dict(foot_l=("w", 0.13, A, 0.12), foot_r=("w", 0.14, A, -0.12), fr_r=("w", 0, 26), hand=("c", 0.13, -0.42, 0.12), curl=0.35, hips=(0, -0.05, 0.02))
    return make(3.2, [key(0, f, hr=(4, 14, 0), spine=(8, 16, 0), head=(-2, 34, 0)), key(0.7, f, hr=(4, 16, 0), spine=(8, 18, 0), head=(-2, 40, 4)), key(1.4, f, hr=(6, 0, 0), spine=(12, 0, 0), head=(4, 0, 0)),
                      key(1.95, f, hr=(4, -14, 0), spine=(8, -18, 0), head=(-2, -36, 0)), key(2.7, f, hr=(4, -16, 0), spine=(8, -18, 0), head=(-4, -42, -4))], True)


def gasp():
    """Did you see that? A hand flies to the mouth and the feet give a step."""
    f = dict(foot_l=("w", 0.11, A, 0.06), foot_r=("w", 0.13, A, -0.26), fr_r=("w", 0, 26))
    h = dict(hand_r=("c", -0.135, 0.085, 0.215), fd_r=("c", -0.45, 0.9, 0), pn_r=("c", -0.2, 0, -1), el_r=("c", 0.7, -0.8, 0.1), curl_r=0.14, hand_l=("c", 0.20, -0.18, 0.20), fd_l=("c", 0.3, 0.8, 0.5), pn_l=("c", 0, 0, 1), el_l=("c", 0.6, -0.9, 0), curl_l=0.08)
    return make(2.4, [key(0, IDLE), key(0.10, IDLE, head=(-8, 0, 0), shrug=(12, 0), jaw=10), key(0.20, IDLE, hips=(0, 0.0, -0.06), spine=(-8, 0, 0), head=(-8, 0, 0), shrug=(16, 0), foot_r=("w", 0.12, A + 0.06, -0.14), jaw=12, hand=("c", 0.12, -0.18, 0.22), fd=("c", 0, 0.8, 0.5), pn=("c", 0, 0, 1), el=("c", 0.6, -0.9, 0), curl=0.1),
                      key(0.38, f, hips=(0, -0.05, -0.14), hr=(-4, 0, 0), spine=(-6, 0, 0), head=(4, 0, 0), shrug=(14, 0), jaw=8, **h), key(1.25, f, hips=(0, -0.04, -0.12), hr=(-2, 0, 0), spine=(0, 0, 0), head=(6, 8, 0), shrug=(8, 0), jaw=4, **h),
                      key(1.7, f, hips=(0, -0.02, -0.07), spine=(4, 0, 0), head=(4, -6, 0), **(h | dict(hand_r=("c", -0.10, -0.10, 0.24)))), key(1.95, IDLE, hips=(0, -0.01, -0.02), foot_r=("w", 0.12, A + 0.05, -0.12)), key(2.4, IDLE)])


def nod():
    return make(1.5, [key(0, IDLE), key(0.25, IDLE, head=(17, 0, 0), spine=(8, 0, 0)), key(0.5, IDLE, head=(-3, 0, 0)), key(0.75, IDLE, head=(13, 0, 3), spine=(7, 0, 0)), key(1.5, IDLE)])


ALL = [bow, cut, interact, caught, collar, talk_a, talk_b, whisper, point_shout, stare, throw_water, buried, sit, sweep, haggle, sleep_stand,
       idle_hip, idle_crossed, idle_brow, call_wares, browse, fold_wash, shade_eyes, point_after, look_up, look_about, gasp, nod]
