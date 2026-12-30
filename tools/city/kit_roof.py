"""Clay tile patches, ridges, verges, chimneys, gutters.
Tile patches lie in XZ: X along the eave, -Z up the slope, Y out of the roof; 1.2 x 1.2 m."""
import numpy as np
from meshkit import *

TW, TL, NX, NZ = .2, .4, 6, 3
CLAYS = [lin(c) for c in ("c4633f", "b85537", "cf7449", "a94c33", "d58a5c", "bf5f3c", "b98a6a", "c96d47", "8f4a38", "cb7a55")]


def barrel(m, cx, z0, z1, r0, r1, y, yaw, col, lip=True, seg=5, sq=1.0, cell=(CLAY, 0)):
    A = np.linspace(0, np.pi, seg + 1)
    V = []
    for z, r, yy in ((z1, r0, y + .022), (z0, r1, y - .004)):
        for a in A:
            V.append((cx - r * np.cos(a) + yaw * (z1 - z), yy + r * sq * np.sin(a), z))
    w = seg + 1
    F = [(i, i + 1, w + i + 1, w + i) for i in range(seg)]
    U = [[(p[0] * 1.0, -p[2]) for p in (V[i], V[i + 1], V[w + i + 1], V[w + i])] for i in range(seg)]
    m.add(V, F, CLAY, col, 1.0, U, True, uv2=cell)
    if lip:
        L = V[:w] + [(cx - (r0 - .018) * np.cos(a), y + .022 + (r0 - .018) * sq * np.sin(a) - .002, z1 - .002) for a in A]
        dk = tuple(c * .72 for c in col)
        m.add(L, [(i, w + i, w + i + 1, i + 1) for i in range(seg)], CLAY, dk, 1.0, uv2=cell)
        m.add([L[w + i] for i in range(w)], [list(range(w))], CLAY, (.02, .012, .01), 0, uv2=cell)


def patch(seed):
    m = M(seed)
    for j in range(NZ):
        for i in range(NX):
            z1 = -j * TL + .035 + m.r.uniform(-.022, .022)
            z0 = z1 - TL - .05
            x = -.6 + (i + .5) * TW
            c = np.array(CLAYS[m.r.integers(len(CLAYS))]) * m.r.uniform(.82, 1.14)
            c = tuple(np.clip(c, 0, 1))
            y = .03 + m.r.uniform(-.006, .008)
            barrel(m, x + m.r.uniform(-.007, .007), z0, z1, .079, .066, y, m.r.uniform(-.03, .03), c, cell=(i, j))
            d = tuple(v * .5 for v in c)  # the pan tile between two covers
            zz = z1 + .02
            m.quad([(x + .02, .034, zz), (x + .18, .034, zz), (x + .18, .012, zz - TL), (x + .02, .012, zz - TL)], CLAY, (*d, 1.0), uv2=(i, j))
            m.quad([(x + .02, .0, zz), (x + .18, .0, zz), (x + .18, .034, zz), (x + .02, .034, zz)], CLAY, (*[v * .5 for v in d], 1.0), uv2=(i, j))
    return m


def patch_far():
    """Three stepped courses; the barrel shape comes from the shader."""
    m = M(5)
    for j in range(NZ):
        z1, z0 = -j * TL, -(j + 1) * TL
        m.quad([(-.6, .085, z1), (.6, .085, z1), (.6, .05, z0), (-.6, .05, z0)], TILEFAR, (*CLAYS[0], 1),
               uv=[(-.6, -z1), (.6, -z1), (.6, -z0), (-.6, -z0)])
        if j == 0:
            m.quad([(-.6, .0, z1), (.6, .0, z1), (.6, .085, z1), (-.6, .085, z1)], CLAY, (*[c * .5 for c in CLAYS[0]], 1))
    return m


def ridge(seed, far=False):
    """1.2 m of ridge along X with mortar bedding."""
    m = M(seed)
    if far:
        A = np.linspace(0, np.pi, 4)
        m.add([(x, -.05 + .13 * np.sin(a) * 1.1, -.13 * np.cos(a)) for x in (-.6, .6) for a in A], [(i, i + 1, i + 5, i + 4) for i in range(3)], CLAY, CLAYS[0], 1.0)
        return m
    for i in range(3):
        x = -.6 + .4 * i
        c = tuple(np.array(CLAYS[m.r.integers(len(CLAYS))]) * m.r.uniform(.85, 1.1))
        with m.at(x, m.r.uniform(-.055, -.035), m.r.uniform(-.012, .012), ry=90 + m.r.uniform(-2.5, 2.5)):
            barrel(m, 0, -.02, .44, .135, .12, 0, 0, c, seg=6)
    n = 12
    for s in (-1, 1):  # mortar squeezed out below
        V = [(-.6 + 1.2 * k / n, y + m.r.uniform(-.012, .012) * (k not in (0, n)), s * z) for y, z in ((-.13, .19), (-.02, .125)) for k in range(n + 1)]
        F = [(k, k + 1, k + n + 2, k + n + 1) for k in range(n)]
        m.add(V, F if s > 0 else [f[::-1] for f in F], PLASTER, lin("b9ab97"))
    return m


def verge(seed):
    """0.4 m barrel covering the gable edge; same axes as a patch, x=0 at the edge."""
    m = M(seed)
    c = tuple(np.array(CLAYS[m.r.integers(len(CLAYS))]) * m.r.uniform(.85, 1.1))
    barrel(m, -.02, -.44, .03 + m.r.uniform(-.015, .015), .1, .086, .035, m.r.uniform(-.02, .02), c)
    return m


def chimney(kind):
    """Origin at roof level; the stack runs 1.2 m below so it always meets the slope."""
    m = M(20 + kind)
    w, d, h = ((.95, .6, 1.5), (1.25, .6, 1.9), (.65, .65, 1.25))[kind]
    lay = BRICK if kind < 2 else PLASTER
    m.box(-w / 2, w / 2, -1.2, h, -d / 2, d / 2, lay, skip="b")
    for k, (e, y0, y1) in enumerate(((.05, h, h + .08), (.1, h + .08, h + .16), (.05, h + .16, h + .24))):
        m.box(-w / 2 - e, w / 2 + e, y0, y1, -d / 2 - e, d / 2 + e, BRICK if k < 2 else STONE)
    pots = (2, 3, 1)[kind]
    for i in range(pots):
        x = (i - (pots - 1) / 2) * .38 + m.r.uniform(-.02, .02)
        hh = m.r.uniform(.42, .72)
        c = CLAYS[m.r.integers(6)]
        with m.at(x, h + .22, 0, rz=m.r.uniform(-3, 3), rx=m.r.uniform(-3, 3)):
            m.lathe([(.14, 0), (.135, .06), (.112, .1), (.102, hh), (.128, hh + .02), (.128, hh + .07), (.1, hh + .07)], 12, CLAY, c)
            m.disc(.1, hh + .03, 12, PLAIN, (.01, .008, .007))
    return m


def smokestack():
    """Round brick works chimney, 1 m high unit scaled by the builder in Y only."""
    m = M(30)
    m.lathe([(1.7, 0), (1.62, 2), (1.15, 23)], 28, BRICK)
    m.lathe([(1.15, 23), (1.32, 23.2), (1.32, 23.9), (1.2, 24.1), (1.2, 24.5), (.95, 24.5), (.95, 22)], 28, STONE)
    for y in (6, 11, 16):
        r = 1.62 - (y - 2) * .0224
        m.lathe([(r + .02, y), (r + .02, y + .09)], 28, IRON)
    return m


def gutter():
    """1 m of half-round gutter along X; back edge at z=0."""
    m = M(31)
    A = np.linspace(0, np.pi, 6)
    V = [(x, -.065 * np.sin(a) , .07 - .065 * np.cos(a)) for x in (-.5, .5) for a in A]
    F = [(i, i + 6, i + 7, i + 1) for i in range(5)]
    c = lin("8d8a86")
    m.add(V, F, IRON, c, smooth=True)
    m.add(V, [f[::-1] for f in F], IRON, tuple(x * .5 for x in c), smooth=True)
    m.box(-.02, .02, -.08, .015, 0, .14, IRON, c, skip="t")
    return m


def downpipe():
    """1 m of pipe with one bracket, scaled in Y."""
    m = M(32)
    c = lin("8d8a86")
    m.tube([(0, 0, .09), (0, 1, .09)], .042, 7, IRON, c, caps=False)
    m.box(-.055, .055, .48, .5, 0, .14, IRON, c)
    return m


def pieces():
    return {"tiles_0": patch(1), "tiles_1": patch(2), "tiles_2": patch(3), "tiles_far": patch_far(),
            "ridge": ridge(6), "ridge_far": ridge(6, True), "verge": verge(7),
            "chimney_0": chimney(0), "chimney_1": chimney(1), "chimney_2": chimney(2),
            "smokestack": smokestack(), "gutter": gutter(), "downpipe": downpipe()}
