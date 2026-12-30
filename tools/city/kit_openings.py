"""Windows, shutters and doors. Origin: bottom centre of the opening on the wall face, +Z out."""
import numpy as np
from meshkit import *

CREAM = lin("e9e0cb")
STYLE = {"a": (1.0, 1.4), "b": (.95, 1.8), "c": (1.1, 1.75)}


def louvre(m, w, h, slats):
    """One shutter leaf hinged at x=0, spanning +x, thickness 4 cm, facing +z."""
    st, t = .065, .02
    P = (1, 1, 1, 1)
    m.box(0, st, 0, h, -t, t, PAINT, P)
    m.box(w - st, w, 0, h, -t, t, PAINT, P)
    for y0, y1 in ((0, .09), (h * .5 - .035, h * .5 + .035), (h - .08, h)):
        m.box(st, w - st, y0, y1, -t, t, PAINT, P, skip="lr")
    for lo, hi in ((.09, h * .5 - .035), (h * .5 + .035, h - .08)):
        n = max(2, int(slats * (hi - lo) / h))
        step = (hi - lo) / n
        for i in range(n):
            y = lo + step * (i + .5)
            j = m.r.uniform(-.004, .004)
            d, e = step * .62, .017
            V = [(st, y - d + j, e), (w - st, y - d, e), (w - st, y + d, -e), (st, y + d + j, -e)]
            m.quad(V, PAINT, P)
            m.quad([(x, yy, zz - .004) for x, yy, zz in V[::-1]], PAINT, P)  # seen when folded back
            m.quad([V[3], V[2], (w - st, y + d - .008, -e - .004), (st, y + d - .008, -e - .004)][::-1], PAINT, (.6, .6, .6, 1))
    m.box(-.01, .03, h * .2, h * .2 + .05, t, t + .012, IRON, skip="k")
    m.box(-.01, .03, h * .8, h * .8 + .05, t, t + .012, IRON, skip="k")


def shutters(m, w, h, angles, slats=17, z=.03):
    """angles: degrees each leaf is swung open from closed (0) to flat on the wall (180)."""
    for side, a in ((-1, angles[0]), (1, angles[1])):
        if a is None:
            continue
        with m.at(side * w / 2, 0.01, z, ry=side * a):
            lw = w / 2 - .01
            if side < 0:
                louvre(m, lw, h - .02, slats)
            else:
                with m.at(0, 0, 0, ry=180):
                    louvre(m, lw, h - .02, slats)


def sill(m, w, proud=.16):
    s = m.r.uniform(-.006, .006)
    m.box(-w / 2 - .14, w / 2 + .14, -.1, 0.0 + s, -.25, proud, STONE, bev=.012)
    m.box(-w / 2 - .09, w / 2 + .09, -.16, -.1, 0, proud * .55, STONE, skip="tk")


def glazing(m, w, h, cols, rows, arch=False, curtain=True):
    z, fw = -.19, .055
    m.box(-w / 2, -w / 2 + fw, 0, h, z - .03, z + .03, PAINT, CREAM, skip="kl")
    m.box(w / 2 - fw, w / 2, 0, h, z - .03, z + .03, PAINT, CREAM, skip="kr")
    m.box(-w / 2 + fw, w / 2 - fw, 0, fw * 1.2, z - .03, z + .035, PAINT, CREAM, skip="klr")
    m.box(-w / 2 + fw, w / 2 - fw, h - fw, h, z - .03, z + .03, PAINT, CREAM, skip="klrt")
    for i in range(1, cols):
        x = -w / 2 + w * i / cols
        b = .034 if i * 2 == cols else .016
        m.box(x - b, x + b, fw, h - fw, z - .02, z + (.034 if i * 2 == cols else .016), PAINT, CREAM, skip="ktb")
    for i in range(1, rows):
        y = h * i / rows
        m.box(-w / 2 + fw, w / 2 - fw, y - .016, y + .016, z - .02, z + .014, PAINT, CREAM, skip="klr")
    # Each pane leans a hair differently so reflections break up.
    for i in range(cols):
        for j in range(rows):
            x0, x1 = -w / 2 + w * i / cols, -w / 2 + w * (i + 1) / cols
            y0, y1 = h * j / rows, h * (j + 1) / rows
            t = m.r.uniform(-.006, .006, 4)
            zz = z - .012
            V = [(x0, y0, zz + t[0]), (x1, y0, zz + t[1]), (x1, y1, zz + t[2]), (x0, y1, zz + t[3])]
            m.quad(V, GLASS, uv=[(p[0] / w + .5, p[1] / h) for p in V])


def window(style, state, seed):
    m = M(seed)
    w, h = STYLE[style]
    glazing(m, w, h, 2, {"a": 2, "b": 3, "c": 3}[style])
    sill(m, w)
    if style == "a":
        m.box(-w / 2 - .12, w / 2 + .12, h, h + .15, -.02, .045, STONE, bev=.01)
    elif style == "b":
        for s in (-1, 1):
            m.box(s * (w / 2 + .055) - .055, s * (w / 2 + .055) + .055, 0, h, -.02, .035, STONE, skip="kb")
        m.box(-w / 2 - .11, w / 2 + .11, h, h + .13, -.02, .035, STONE, skip="k")
        m.box(-w / 2 - .2, w / 2 + .2, h + .13, h + .2, -.02, .13, STONE, bev=.014)
    else:  # round head: a stone plate with the arch cut from it
        r, cy, n = w / 2, h - w / 2, 10
        A = np.linspace(0, np.pi, n + 1)
        arc = [(r * np.cos(a), cy + r * np.sin(a)) for a in A]
        out = [((r + .13) * np.cos(a), cy + (r + .13) * np.sin(a)) for a in A]
        for i in range(n):
            a, b, c, d = arc[i], arc[i + 1], out[i + 1], out[i]
            g = .92 + .12 * m.r.random()
            m.quad([(*a, .04), (*d, .04), (*c, .04), (*b, .04)], STONE, (g, g, g))
            m.quad([(*d, .04), (*d, 0), (*c, 0), (*c, .04)], STONE, (g, g, g))
            m.quad([(*a, -.19), (*a, .04), (*b, .04), (*b, -.19)], STONE)
        for s in (-1, 1):  # spandrels behind the ring fill the square hole
            k = [p for p in arc if p[0] * s >= -1e-6]
            k = k if s > 0 else k[::-1]
            for i in range(len(k) - 1):
                V = [(*k[i], .005), (s * r, h, .005), (*k[i + 1], .005)]
                m.add(V, [(0, 1, 2) if s > 0 else (0, 2, 1)], STONE)
            m.box(s * (r + .065) - .065, s * (r + .065) + .065, 0, cy, -.02, .04, STONE, skip="kbt")
    if state == "open":
        shutters(m, w, h if style != "c" else h - w / 2 * .15, (172, 169))
    elif state == "half":
        shutters(m, w, h if style != "c" else h - w / 2 * .15, (176, 58))
    elif state == "closed":
        shutters(m, w, h if style != "c" else h - w / 2 * .15, (4, 7), z=.05)
    return m


def window_far(shut):
    """Unit opening (scaled by the builder): glass, bars and two plain leaves."""
    m = M(3)
    m.quad([(-.5, 0, -.18), (.5, 0, -.18), (.5, 1, -.18), (-.5, 1, -.18)], GLASS, uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    m.box(-.035, .035, 0, 1, -.18, -.15, PAINT, CREAM, skip="kbt")
    m.box(-.5, .5, .48, .52, -.18, -.15, PAINT, CREAM, skip="klr")
    m.box(-.62, .62, -.09, 0, -.18, .16, STONE, skip="k")
    m.box(-.6, .6, 1, 1.1, -.02, .045, STONE, skip="k")
    if shut:
        for s in (-1, 1):
            m.box(s * .76 - .24, s * .76 + .24, 0, 1, .02, .06, PAINT, (.86, .86, .86, 1), skip="kb")
    return m


def window_inner():
    """Unit window seen from inside a room: bright pane, frame, board. +Z into the room."""
    m = M(4)
    m.quad([(-.5, 0, -.03), (.5, 0, -.03), (.5, 1, -.03), (-.5, 1, -.03)], LAMP, (.95, .97, 1), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    for x in (-.47, 0, .47):
        m.box(x - .03, x + .03, 0, 1, -.03, .01, PAINT, CREAM, skip="ktb")
    for y in (.02, .34, .67, .98):
        m.box(-.5, .5, y - .02, y + .02, -.03, .012, PAINT, CREAM, skip="klr")
    m.box(-.58, .58, -.05, 0, -.03, .12, PLANK, skip="k")
    return m


def door(kind):
    m = M(9)
    w, h = (1.1, 2.3) if kind == "a" else (1.9, 2.7)
    T = (1, 1, 1, 1)
    for s in (-1, 1):
        for i in range(6):
            o = .03 * (i % 2)
            y0, y1 = h * i / 6, h * (i + 1) / 6 - .008
            m.box(min(s * w / 2, s * (w / 2 + .2 + o)), max(s * w / 2, s * (w / 2 + .2 + o)), y0, y1, -.1, .06, STONE, bev=.01)
    if kind == "a":
        m.box(-w / 2 - .26, w / 2 + .26, h, h + .24, -.1, .09, STONE, bev=.015)
    else:
        n, r = 9, w / 2 + .24
        for i in range(n):
            a0, a1 = np.pi * i / n + .008, np.pi * (i + 1) / n - .008
            z = .11 if i == n // 2 else .06
            k = 1.12 if i == n // 2 else 1
            P = [(w / 2 * np.cos(a0), h - .3 + .3 * np.sin(a0)), (r * k * np.cos(a0), h - .3 + .62 * k * np.sin(a0)),
                 (r * k * np.cos(a1), h - .3 + .62 * k * np.sin(a1)), (w / 2 * np.cos(a1), h - .3 + .3 * np.sin(a1))]
            m.quad([(*p, z) for p in P], STONE)
            m.quad([(*P[0], -.1), (*P[0], z), (*P[3], z), (*P[3], -.1)], STONE)
            m.quad([(*P[1], z), (*P[1], 0), (*P[2], 0), (*P[2], z)], STONE)
    leaves = 1 if kind == "a" else 2
    lw = w / leaves
    for k in range(leaves):
        x0 = -w / 2 + k * lw
        nb = 5
        for i in range(nb):
            z = -.12 + m.r.uniform(-.005, .005)
            m.box(x0 + lw * i / nb + .003, x0 + lw * (i + 1) / nb - .003, .03, h, z - .03, z + .02, PAINT, T, skip="kb")
        for y in (.32, h * .5, h - .42):
            m.box(x0 + .05, x0 + lw - .05, y - .035, y + .035, -.1, -.085, IRON, skip="k")
            for i in range(4):
                m.box(x0 + .1 + i * (lw - .25) / 3, x0 + .13 + i * (lw - .25) / 3, y - .014, y + .014, -.085, -.072, IRON, skip="k")
        hx = x0 + (lw - .12 if k == 0 else .12)
        m.ball(.035, BRASS, n=8, x=hx, y=1.02, z=-.065)
    worn_step(m, w)
    return m


def worn_step(m, w):
    """A threshold hollowed by feet, and a flat slab in front of it, let into the street."""
    for x1, y0, y1, z0, z1, dip in ((w / 2 + .22, -.02, .095, -.1, .34, .034), (w / 2 + .1, -.02, .03, .33, .78, .012)):
        n = 10
        X = [-x1 + 2 * x1 * i / n for i in range(n + 1)]
        sag = lambda x, k: y1 - dip * k * max(0.0, 1 - (x / (w * .46)) ** 2)
        for a, b in zip(X, X[1:]):
            g = .8 - .1 * max(0.0, 1 - (a / x1) ** 2)
            zm = z1 - .035
            m.quad([(a, sag(a, .5), z0), (a, sag(a, 1), zm), (b, sag(b, 1), zm), (b, sag(b, .5), z0)], STONE, (g, g, g), smooth=True)
            m.quad([(a, sag(a, 1), zm), (a, sag(a, 1.7) - .02, z1), (b, sag(b, 1.7) - .02, z1), (b, sag(b, 1), zm)], STONE, (g, g, g))
            m.quad([(a, y0, z1), (b, y0, z1), (b, sag(b, 1.7) - .02, z1), (a, sag(a, 1.7) - .02, z1)], STONE, (.66, .64, .6))
        for s in (-1, 1):
            V = [(s * x1, y0, z0), (s * x1, y0, z1), (s * x1, y1 - .02, z1), (s * x1, y1, z0)]
            m.quad(V[::-1] if s > 0 else V, STONE, (.66, .64, .6))


def balcony():
    """Small iron balcony, 1.6 m wide."""
    m = M(12)
    m.box(-.85, .85, -.14, 0, 0, .8, STONE, bev=.02)
    for x in (-.6, .6):
        m.add([(x - .07, -.14, 0), (x + .07, -.14, 0), (x + .07, -.14, .55), (x - .07, -.14, .55), (x - .07, -.6, 0), (x + .07, -.6, 0)],
              [(4, 5, 2, 3), (0, 3, 4), (1, 5, 2)], STONE)
    I = lin("9a9a9a")
    for a, b in (((-.8, .95, .02), (-.8, .95, .75)), ((-.8, .95, .75), (.8, .95, .75)), ((.8, .95, .75), (.8, .95, .02)),
                 ((-.8, .1, .02), (-.8, .1, .75)), ((-.8, .1, .75), (.8, .1, .75)), ((.8, .1, .75), (.8, .1, .02))):
        m.bar(a, b, .035, .035, IRON, I)
    for i in range(15):
        x = -.8 + 1.6 * i / 14
        m.bar((x, 0, .75), (x, .95, .75), .014, .014, IRON, I)
    for s in (-1, 1):
        for i in range(1, 6):
            m.bar((s * .8, 0, .75 * i / 6), (s * .8, .95, .75 * i / 6), .014, .014, IRON, I)
    return m


def pieces():
    out = {}
    for i, st in enumerate("abc"):
        for j, state in enumerate(("open", "half", "closed", "bare")):
            out[f"win_{st}_{state}"] = window(st, state, 40 + i * 4 + j)
    out["win_inner"] = window_inner()
    out["win_far_shut"], out["win_far_bare"] = window_far(True), window_far(False)
    out["door_a"], out["door_b"], out["balcony"] = door("a"), door("b"), balcony()
    return out
