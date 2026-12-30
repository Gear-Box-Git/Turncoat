"""The one skeleton every figure shares, and its weights.

All rest rotations are identity, so a pose rotation is simply a turn about the
world axes at rest and any figure can play any clip."""
from functools import lru_cache

import numpy as np

import mh_data as mh

SIDES = (("Left", "l", "L", -1.0), ("Right", "r", "R", 1.0))
FINGERS = ("Thumb", "Index", "Middle", "Ring", "Pinky")
CHAINS = {"FL": -24.0, "FR": 24.0, "SL": -90.0, "SR": 90.0, "BL": -156.0, "BR": 156.0}  # degrees from the front
LINKS = 4


def _bones():
    b = [("Hips", None), ("LowerBack", "Hips"), ("Spine", "LowerBack"), ("Spine1", "Spine"),
         ("Neck", "Spine1"), ("Head", "Neck"), ("Jaw", "Head")]
    for s, *_ in SIDES:
        b += [(f"{s}Eye", "Head"), (f"{s}Lid", "Head"), (f"{s}Brow", "Head"), (f"{s}Smile", "Head")]
    for s, *_ in SIDES:
        b += [(f"{s}Shoulder", "Spine1"), (f"{s}Arm", f"{s}Shoulder"), (f"{s}ArmTwist", f"{s}Arm"),
              (f"{s}ForeArm", f"{s}Arm"), (f"{s}ForeArmTwist", f"{s}ForeArm"), (f"{s}Hand", f"{s}ForeArmTwist")]
        for f in FINGERS:
            for k in (1, 2, 3):
                b.append((f"{s}{f}{k}", f"{s}{f}{k-1}" if k > 1 else f"{s}Hand"))
        b += [(f"{s}UpLeg", "Hips"), (f"{s}Leg", f"{s}UpLeg"), (f"{s}Foot", f"{s}Leg"), (f"{s}ToeBase", f"{s}Foot")]
    for c in CHAINS:
        for k in range(1, LINKS + 1):
            b.append((f"Coat{c}{k}", f"Coat{c}{k-1}" if k > 1 else "Hips"))
    for c in "LR":
        for k in range(1, LINKS + 1):
            b.append((f"Scarf{c}{k}", f"Scarf{c}{k-1}" if k > 1 else "Spine1"))
    return b


BONES = _bones()
NAMES = [n for n, _ in BONES]
INDEX = {n: i for i, n in enumerate(NAMES)}
PARENT = np.array([-1 if p is None else INDEX[p] for _, p in BONES])
NB = len(NAMES)


def _weight_map():
    m = {"root": "Hips", "spine05": "Hips", "spine04": "LowerBack", "spine03": "Spine", "spine02": "Spine1",
         "spine01": "Spine1", "neck01": "Neck", "neck02": "Neck", "neck03": {"Neck": 0.4, "Head": 0.6}, "head": "Head"}
    for n in ("jaw", "special04", "oris01", "oris06", "tongue00", "tongue01", "tongue02", "tongue03", "tongue04"):
        m[n] = "Jaw"
    for s, _, x, _ in SIDES:
        m |= {f"pelvis.{x}": "Hips", f"breast.{x}": "Spine1", f"clavicle.{x}": f"{s}Shoulder",
              f"shoulder01.{x}": {f"{s}Shoulder": 0.55, f"{s}ArmTwist": 0.45},
              f"upperarm01.{x}": {f"{s}ArmTwist": 0.7, f"{s}Arm": 0.3}, f"upperarm02.{x}": f"{s}Arm",
              f"lowerarm01.{x}": f"{s}ForeArm", f"lowerarm02.{x}": f"{s}ForeArmTwist", f"wrist.{x}": f"{s}Hand",
              f"upperleg01.{x}": f"{s}UpLeg", f"upperleg02.{x}": f"{s}UpLeg", f"lowerleg01.{x}": f"{s}Leg",
              f"lowerleg02.{x}": f"{s}Leg", f"foot.{x}": f"{s}Foot", f"eye.{x}": f"{s}Eye",
              f"orbicularis03.{x}": f"{s}Lid", f"oris06.{x}": "Jaw", f"oris07.{x}": "Jaw",
              f"tongue05.{x}": "Jaw", f"tongue06.{x}": "Jaw", f"tongue07.{x}": "Jaw"}
        for k in range(1, 5):
            m[f"metacarpal{k}.{x}"] = f"{s}Hand"
        for i, f in enumerate(FINGERS):
            for k in (1, 2, 3):
                m[f"finger{i+1}-{k}.{x}"] = f"{s}{f}{k}"
        for i in range(1, 6):
            for k in (1, 2, 3):
                m[f"toe{i}-{k}.{x}"] = f"{s}ToeBase"
    return m


# Bones for expressions: where they sit on the base mesh, and how far they reach.
FACE = {"Brow": ((0.0265, 0.7490, -0.146), (0.0165, 0.0095, 0.03)), "Smile": ((0.0252, 0.6621, -0.144), (0.0125, 0.0105, 0.03))}


def _face_field(name, sg):
    c, r = FACE[name]
    d = (mh.base().v - np.array(c) * [sg, 1, 1]) / r
    return np.exp(-(d ** 2).sum(1))


@lru_cache(maxsize=1)
def base_weights():
    """(n_base_vertices, NB) weights for the raw base mesh."""
    w = np.zeros((len(mh.base().v), NB), np.float32)
    table = _weight_map()
    for k, (i, x) in mh.weights("default").items():
        to = table.get(k, "Head")
        for b, f in (to.items() if isinstance(to, dict) else ((to, 1.0),)):
            w[i, INDEX[b]] += x * f
    s = w.sum(1, keepdims=True)
    w[s[:, 0] < 1e-6, INDEX["Hips"]] = 1.0
    w /= np.maximum(w.sum(1, keepdims=True), 1e-6)
    for s, *_, sg in SIDES:
        for n in FACE:
            g = _face_field(n, sg) * (w[:, INDEX["Head"]] + w[:, INDEX["Jaw"]])
            g = np.where(g > 0.03, g, 0).astype(np.float32)
            w *= 1 - g[:, None]
            w[:, INDEX[s + n]] += g
    return w


def one(name, n=1):
    w = np.zeros((n, NB), np.float32)
    w[:, INDEX[name]] = 1
    return w


def joints(v):
    """Rest head position of every bone for a shaped figure. Coat and scarf
    chains get stand-in places; garments move them."""
    j = lambda n: mh.joint(v, n)
    p = {"Hips": j("pelvis"), "LowerBack": j("spine-4"), "Spine": j("spine-3"), "Spine1": j("spine-2"),
         "Neck": j("neck"), "Head": j("head")}
    eyes = {}
    for s, x, X, sg in SIDES:
        eyes[s] = j(f"{x}-eye")
        p |= {f"{s}Eye": eyes[s], f"{s}Lid": eyes[s], f"{s}Shoulder": j(f"{x}-clavicle"), f"{s}Arm": j(f"{x}-shoulder"),
              f"{s}ArmTwist": j(f"{x}-shoulder"), f"{s}ForeArm": j(f"{x}-elbow"),
              f"{s}ForeArmTwist": 0.5 * (j(f"{x}-elbow") + j(f"{x}-hand")), f"{s}Hand": j(f"{x}-hand"),
              f"{s}UpLeg": j(f"{x}-upper-leg"), f"{s}Leg": j(f"{x}-knee"), f"{s}Foot": j(f"{x}-ankle"),
              f"{s}ToeBase": j(f"{x}-foot-1")}
        for n in FACE:
            p[s + n] = v[np.argmax(_face_field(n, sg)[:13380])]
        for i, f in enumerate(FINGERS):
            for k in (1, 2, 3):
                p[f"{s}{f}{k}"] = j(f"{x}-finger-{i+1}-{k}")
    # The jaw hinge sits below and in front of the ear, level with the head joint.
    e = 0.5 * (eyes["Left"] + eyes["Right"])
    p["Jaw"] = np.array([0, e[1] - 0.035, p["Head"][2] - 0.012])
    hip = p["Hips"]
    for c, a in CHAINS.items():
        a = np.radians(a)
        for k in range(LINKS):
            r = 0.15 + 0.03 * k
            p[f"Coat{c}{k+1}"] = np.array([r * np.sin(a), hip[1] + 0.08 - 0.17 * k, hip[2] - r * 0.8 * np.cos(a)])
    for i, c in enumerate("LR"):
        for k in range(LINKS):
            p[f"Scarf{c}{k+1}"] = p["Neck"] + np.array([(i * 2 - 1) * 0.045, -0.02 - 0.12 * k, 0.1 + 0.015 * k])
    return np.array([p[n] for n in NAMES])


def rot_between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    c = np.cross(a, b)
    d = float(a @ b)
    k = np.array([[0, -c[2], c[1]], [c[2], 0, -c[0]], [-c[1], c[0], 0]])
    return np.eye(3) + k + k @ k / (1 + d)


def rx(d):
    a = np.radians(d)
    return np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])


def ry(d):
    a = np.radians(d)
    return np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])


def rz(d):
    a = np.radians(d)
    return np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])


def fk(J, local, hips=None):
    """Global rotations and positions from local rotations {name: 3x3}."""
    G = np.zeros((NB, 3, 3))
    P = np.zeros((NB, 3))
    for i, n in enumerate(NAMES):
        r = local.get(n, np.eye(3))
        q = PARENT[i]
        if q < 0:
            G[i], P[i] = r, J[i] if hips is None else hips
        else:
            G[i], P[i] = G[q] @ r, P[q] + G[q] @ (J[i] - J[q])
    return G, P


def skin(v, w, J, G, P):
    """Linear blend skinning."""
    T = P - np.einsum("bij,bj->bi", G, J)
    return np.einsum("nb,bij,nj->ni", w, G, v, optimize=True) + w @ T


AIM = {}
for _s, *_ in SIDES:
    AIM |= {f"{_s}Arm": f"{_s}ForeArm", f"{_s}ForeArm": f"{_s}Hand", f"{_s}Hand": f"{_s}Middle1",
            f"{_s}UpLeg": f"{_s}Leg", f"{_s}Leg": f"{_s}Foot", f"{_s}Foot": f"{_s}ToeBase"}


def canonical(v, J, ref):
    """Turn the limbs so every bone points the way it does on the reference
    figure; the same pose then looks the same on everybody."""
    local, G = {}, {}
    for i, n in enumerate(NAMES):
        q = PARENT[i]
        g = np.eye(3) if q < 0 else G[NAMES[q]]
        if n in AIM:
            c = INDEX[AIM[n]]
            want = rot_between(J[c] - J[i], ref[c] - ref[i])
            local[n] = g.T @ want
            g = want
        G[n] = g
    GG, PP = fk(J, local)
    return skin(v, base_weights(), J, GG, PP)
