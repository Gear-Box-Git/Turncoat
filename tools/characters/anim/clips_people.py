"""Manners, work and trouble."""
import numpy as np

import mocap as C
from clips_move import IDLE
from pose import ANK, key, make

A = ANK
ON_HIP = dict(hand=("h", 0.185, 0.09, 0.02), fd=("h", -0.55, -0.35, 0.75), pn=("h", -0.9, 0.1, -0.35), el=("h", 1, 0.15, -0.35), curl=0.3)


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
    f = dict(foot_l=("w", 0.12, A, 0.10), foot_r=("w", 0.13, A, -0.20), fr_r=("w", 0, 24))
    k = [key(0, IDLE),
         key(0.16, f, hips=(0, -0.10, -0.12), hr=(-8, 0, 0), spine=(-14, 8, 0), head=(-14, 0, 0), hand=("c", 0.24, 0.02, 0.26), fd=("c", 0.15, 1, 0.1), pn=("c", 0, 0, 1), el=("c", 0.6, -0.9, 0), curl=0.10),
         key(0.55, f, hips=(0, -0.16, -0.10), hr=(4, 0, 0), spine=(14, -8, 0), head=(20, 12, 0), shrug=(12, 0), hand=("c", 0.10, 0.06, 0.24), fd=("c", -0.3, 1, 0), pn=("c", 0, 0.1, 1), el=("c", 0.6, -0.9, 0.1), curl=0.22),
         key(1.0, f, hips=(0, -0.13, -0.08), hr=(4, 0, 0), spine=(18, -4, 0), head=(22, 6, 0), shrug=(10, 0), hand=("c", 0.10, -0.14, 0.26), fd=("c", -0.3, 0.8, 0.4), pn=("c", 0, 0.2, 1), el=("c", 0.6, -0.9, 0), curl=0.25),
         key(1.6, IDLE, spine=(16, 0, 0), head=(18, 0, 0))]
    return make(1.6, k)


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
             hand=("h", 0.13, 0.105, 0.36), fd=("h", -0.25, -0.12, 0.95), pn=("h", 0, -1, -0.1), el=("h", 0.9, -0.2, -0.5), curl=0.22)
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


ALL = [bow, cut, interact, caught, talk_a, talk_b, whisper, point_shout, stare, throw_water, buried, sit, sweep, haggle, sleep_stand]
