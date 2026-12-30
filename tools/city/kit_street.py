"""Street and roof clutter: beams, poles, lanterns, pots, crates, barrels, vats, benches, wells, carts, ladders."""
import numpy as np
from scipy.ndimage import gaussian_filter1d
from meshkit import *
from kit_roof import CLAYS

DARK = lin("8c8078")
WARM = lin("f2dcc0")


def rough_beam(L=1.0):
    """Unit beam along Z, 0.3 wide, top at y=0; the builder stretches Z."""
    m = M(1)
    m.bevbox(-.15, .15, -.26, 0, -L / 2, L / 2, PLANK, WARM, 0, .02)
    return m


def pole():
    m = M(2)
    m.box(-.07, .07, 0, 1, -.07, .07, PLANK, WARM, skip="b")
    return m


def lantern():
    """Wall lantern on an iron arm; origin on the wall."""
    m = M(3)
    m.box(-.05, .05, -.2, .25, 0, .025, IRON, DARK, skip="k")
    m.tube([(0, .15, .02), (0, .22, .25), (0, .2, .55)], .014, 6, IRON, DARK)
    m.tube([(0, -.12, .02), (0, .02, .2), (0, .18, .42)], .01, 5, IRON, DARK)
    with m.at(0, -.28, .55):
        m.lathe([(.18, .32), (.17, .34), (.05, .42), (.03, .48), (0, .5)], 6, IRON, DARK, smooth=False)
        m.lathe([(.1, 0), (.145, .32)], 6, LAMP, WHITE, smooth=False)
        m.lathe([(0, -.05), (.1, -.03), (.11, .01)], 6, IRON, DARK, smooth=False)
        for i in range(6):
            a = np.pi * i / 3
            m.bar((.103 * np.cos(a), 0, .103 * np.sin(a)), (.15 * np.cos(a), .33, .15 * np.sin(a)), .014, .014, IRON, DARK)
    return m


def lamp_post():
    m = M(4)
    m.lathe([(.17, 0), (.17, .12), (.1, .2), (.085, .7), (.06, .8), (.045, 2.7), (.07, 2.75), (.05, 2.85)], 10, IRON, DARK)
    with m.at(0, 2.85, 0):
        m.lathe([(.24, .44), (.23, .47), (.06, .58), (.03, .66), (0, .72)], 6, IRON, DARK, smooth=False)
        m.lathe([(.12, .02), (.2, .44)], 6, LAMP, WHITE, smooth=False)
        m.lathe([(.05, -.02), (.13, .02)], 6, IRON, DARK, smooth=False)
        for i in range(6):
            a = np.pi * i / 3
            m.bar((.124 * np.cos(a), 0, .124 * np.sin(a)), (.205 * np.cos(a), .46, .205 * np.sin(a)), .018, .018, IRON, DARK)
    return m


POT = [(0, .0), (.15, .0), (.155, .02), (.2, .2), (.225, .33), (.255, .335), (.262, .42), (.235, .425), (.22, .37), (.2, .34)]


def plant(m, cell, n, w, h, y, col=WHITE, tint=0., spread=.08, tilt=16):
    for i in range(n):
        a = 360 * i / n + m.r.uniform(-20, 20)
        s = m.r.uniform(.8, 1.15)
        ra = np.radians(a)
        m.card(cell, w * s, h * s, spread * np.sin(ra), y, spread * np.cos(ra), rx=tilt * m.r.uniform(.5, 1.4), ry=a, bend=.05, col=col, tint=tint)


def pot(cell, seed):
    m = M(seed)
    m.lathe(POT, 14, CLAY, CLAYS[seed % 6])
    m.disc(.21, .36, 14, SOIL)
    plant(m, cell, 5, .62, .62, .33)
    return m


def shard(m, a0, a1, y0, y1, seed, col):
    """A curved, jagged piece of the pot wall with real thickness."""
    r = np.random.default_rng(seed)
    n = 9
    edge = lambda: gaussian_filter1d(r.uniform(-.055, .055, n), .7)
    lo, hi = y0 + edge(), y1 + edge()
    if y1 > .4:
        hi[:] = y1
    P = np.array(POT[1:7], float)
    f = lambda y: np.interp(y, P[:, 1], P[:, 0])
    A = np.linspace(a0, a1, n)
    V, k = [], 4
    for j in range(k):
        for i in range(n):
            y = lo[i] + (hi[i] - lo[i]) * j / (k - 1)
            for t in (0, .02):
                rr = f(y) - t
                V.append((rr * np.cos(A[i]), y, rr * np.sin(A[i])))
    V = np.array(V); V -= V.mean(0)
    q = lambda j, i, t: (j * n + i) * 2 + t
    F = []
    for j in range(k - 1):
        for i in range(n - 1):
            F.append((q(j, i, 0), q(j + 1, i, 0), q(j + 1, i + 1, 0), q(j, i + 1, 0)))
            F.append((q(j, i, 1), q(j, i + 1, 1), q(j + 1, i + 1, 1), q(j + 1, i, 1)))
    for i in range(n - 1):
        F.append((q(0, i, 0), q(0, i + 1, 0), q(0, i + 1, 1), q(0, i, 1)))
        F.append((q(k - 1, i, 1), q(k - 1, i + 1, 1), q(k - 1, i + 1, 0), q(k - 1, i, 0)))
    for j in range(k - 1):
        F.append((q(j, 0, 1), q(j + 1, 0, 1), q(j + 1, 0, 0), q(j, 0, 0)))
        F.append((q(j, n - 1, 0), q(j + 1, n - 1, 0), q(j + 1, n - 1, 1), q(j, n - 1, 1)))
    m.add(V, F, CLAY, col, smooth=True)


def clods(m, n, R, h):
    for i in range(n):
        d = R * m.r.random() ** .8
        a = m.r.uniform(0, 6.28)
        s = m.r.uniform(.008, .032) * (1.3 - d / R * .6)
        y = h * max(0, 1 - d / R * 1.5) * m.r.random() + s * .4
        V = np.array([(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]) * m.r.uniform(.6, 1.2, (6, 1)) * s
        with m.at(d * np.cos(a), y, d * np.sin(a), *m.r.uniform(0, 360, 3)):
            m.add(V, [(0, 2, 4), (4, 2, 1), (1, 2, 5), (5, 2, 0), (4, 3, 0), (1, 3, 4), (5, 3, 1), (0, 3, 5)], SOIL, tuple([m.r.uniform(.6, 1.2)] * 3))


def pot_broken():
    m = M(17)
    c = CLAYS[0]
    m.lathe([(.34, 0), (.24, .04), (.1, .1), (0, .12)], 12, SOIL)
    spec = [(0, 1.3, .0, .42, .34, .3, 80), (1.4, 2.5, .05, .42, -.3, .25, -70), (2.7, 3.7, .0, .3, -.2, -.36, 95),
            (3.9, 5.1, .15, .42, .28, -.3, 60), (5.2, 6.1, .0, .25, .5, .05, 100), (.3, .9, .2, .42, -.5, -.05, 85)]
    for i, (a, b, y0, y1, x, z, tip) in enumerate(spec):
        with m.at(x, .075, z, rx=tip, ry=m.r.uniform(0, 360)):
            shard(m, a, b, y0, y1, i, c)
    clods(m, 120, .62, .16)
    for i in range(3):
        with m.at(m.r.uniform(-.1, .1), .1, .06, ry=120 * i):
            m.card(13, .7, .55, 0, 0, 0, rx=100, pivot="top")
    with m.at(0, .1, 0, rz=12):
        plant(m, 1, 6, .34, .42, 0, spread=.03, tilt=20)
    return m


def shards_only(i):
    m = M(50 + i)
    shard(m, i * 1.3, i * 1.3 + 1.1, .05 * i, .42 if i % 2 else .3, i + 9, CLAYS[0])
    return m


def flower_box():
    """0.95 m box hung under a sill; origin at the sill edge. Flowers take the instance colour."""
    m = M(18)
    m.box(-.47, .47, -.24, 0, .02, .24, CLAY, CLAYS[1], bev=.015)
    m.box(-.44, .44, -.02, -.005, .05, .21, SOIL, skip="b")
    for i in range(6):
        x = -.4 + .8 * i / 5
        m.card(10, .42, .4, x, -.03, .12 + m.r.uniform(-.03, .03), rx=m.r.uniform(-5, 30), ry=m.r.uniform(-50, 50), bend=.05, tint=1.0)
    for i in range(3):
        m.card(2, .34, .38, -.3 + .3 * i, -.01, .25, rx=-6, bend=.04, pivot="top")
    return m


def crate(s=.8):
    m = M(19)
    h = s / 2
    m.box(-h + .03, h - .03, .03, s - .03, -h + .03, h - .03, PLANK, tuple(.45 * c for c in WARM), skip="b")
    for ax in range(4):
        with m.at(0, 0, 0, ry=90 * ax):
            for i in range(4):
                y = .02 + (s - .04) * i / 4
                j = m.r.uniform(-.006, .006)
                m.box(-h + .02, h - .02, y + .006, y + (s - .04) / 4 - .006, h - .03 + j, h - .008 + j, PLANK, tuple(np.array(WARM) * m.r.uniform(.8, 1.1)), skip="k")
            for x in (-h + .06, h - .06):
                m.box(x - .05, x + .05, 0, s, h - .01, h + .012, PLANK, WARM, skip="k")
    for i in range(5):
        x = -h + s * i / 5
        m.box(x + .006, x + s / 5 - .006, s - .035, s - .008, -h, h, PLANK, tuple(np.array(WARM) * m.r.uniform(.8, 1.1)), skip="b")
    return m


def staves(m, prof, n, hoops, col=WARM):
    m.lathe([(r - .008, y) for r, y in prof], n // 2, PLANK, tuple(c * .3 for c in col))  # or daylight shows between them
    for i in range(n):
        a0, a1 = 360 * i / n + .5, 360 * (i + 1) / n - .5
        g = m.r.uniform(.75, 1.12)
        with m.at(0, 0, 0, ry=-a0):
            m.lathe(prof, 1, PLANK, tuple(c * g for c in col), arc=a1 - a0, smooth=False)
    for y in hoops:
        r = np.interp(y, [p[1] for p in prof], [p[0] for p in prof])
        m.lathe([(r, y - .03), (r + .012, y - .03), (r + .012, y + .03), (r, y + .03)], n, IRON, lin("a8a29a"))


def barrel_():
    m = M(20)
    staves(m, [(.27, 0), (.33, .22), (.35, .45), (.33, .68), (.27, .9)], 16, (.1, .28, .62, .8))
    m.disc(.27, .86, 16, PLANK, WARM)
    return m


def vat(dye=True):
    """Open dye tub, 1.9 m across, 0.95 m tall; liquid takes the instance colour."""
    m = M(21)
    staves(m, [(.86, 0), (.95, .95)], 26, (.18, .74))
    m.lathe([(.88, .95), (.80, .1)], 26, PLANK, (.5, .4, .32))
    m.lathe([(.95, .95), (.88, .95)], 26, PLANK, WARM)
    A = 26
    m.lathe([(.873, .8), (.0001, .8)], A, LIQUID, WHITE, 1.0, smooth=True)
    m.bar((.3, .5, .1), (.75, 1.65, .35), .05, .05, PLANK, WARM)
    return m


def basket(full=None):
    m = M(22)
    m.lathe([(0, 0), (.2, 0), (.27, .16), (.3, .28), (.32, .3), (.29, .31), (.24, .1), (0, .03)], 14, WICKER)
    m.tube([(.29 * np.cos(a), .29 + .24 * np.sin(a), 0) for a in np.linspace(0, np.pi, 9)], .014, 5, WICKER)
    if full == "cloth":
        for i in range(5):
            x, z = m.r.uniform(-.1, .1, 2)
            m.ball(.15, LINEN, (.95, .93, .88), 1.0, 8, .55, x, .27 + .03 * i, z)
    elif full:
        fruit_pile(m, full, 2, .2, R=.27)
    return m


# radius, sides, height over width, colours (shade side, sun side, odd one out)
FRUIT = {"apple": (.05, 10, .88, ("8e1c1a", "c23a26", "a9b440")), "orange": (.053, 10, .95, ("d9701a", "ee9430", "dfa034")),
         "lemon": (.046, 10, 1.3, ("dcae1c", "f4d44c", "b8bc3c")), "melon": (.105, 16, .9, ("4c6a30", "9db266", "6d8a3c")),
         "plum": (.041, 10, 1.12, ("33183a", "6a3a60", "7c4a34")), "cabbage": (.105, 0, .85, ("47702c", "b4c468", "7d9a4a"))}


def fruit(m, kind, size=1.0):
    """One piece of fruit standing on the origin's height, stalk up."""
    r, n, sq, cols = FRUIT[kind]
    r *= size
    dark, sun, odd = (np.array(lin(c)) for c in cols)
    if m.r.random() < .12:
        dark, sun = odd * .85, odd * 1.1
    if kind == "cabbage":
        if m.lv:
            return m.ball(r, PLAIN, tuple(dark * .4 + sun * .6), n=12, sq=.92)
        return cabbage(m, r, dark, sun)
    # polar profile: (radius, height) from the bottom to the dimple round the stalk
    P = {"apple": [(0, -.86), (.45, -.93), (.86, -.5), (1, .1), (.86, .66), (.45, .95), (.12, .76)],
         "orange": [(0, -.98), (.55, -.84), (.94, -.34), (.98, .2), (.72, .7), (.3, .95), (0, .93)],
         "lemon": [(0, -1.0), (.2, -.84), (.72, -.6), (1, 0), (.74, .58), (.25, .82), (0, 1.0)],
         "melon": [(0, -1), (.5, -.87), (.87, -.5), (1, 0), (.87, .5), (.5, .87), (.1, .97)],
         "plum": [(0, -1), (.62, -.78), (.99, -.12), (.8, .6), (.36, .93), (0, .86)]}[kind]
    if m.lv:  # further off: fewer sides and rings
        n, P = ((6, [P[0], P[2], P[3], P[4], (0, P[-1][1])]), (4, [P[0], P[3], (0, P[-1][1])]))[m.lv - 1]
    A = 2 * np.pi * np.arange(n) / n
    blush, wob = m.r.uniform(0, 6.28), m.r.uniform(-.035, .035, n)
    V, C = [], []
    for rr, y in P:
        for k, a in enumerate(A):
            q = r * rr * (1 + wob[k] * (kind != "lemon"))
            if kind == "plum":  # the seam
                q *= 1 - .1 * (k == 0)
            V.append((q * np.cos(a), y * r * sq, q * np.sin(a)))
            t = .5 + .4 * np.cos(a - blush) + .18 * y
            if kind == "melon":
                t = .95 if k % 4 == 0 else .15 + .2 * (k % 4 == 2)
            elif kind == "apple":
                t += m.r.uniform(-.16, .16)
                if rr < .2 and y > 0:
                    t = 1.1
            c = dark + (sun - dark) * np.clip(t, 0, 1.1)
            C.append(c * (.72 if y < -.8 or (rr < .2 and y > 0 and kind == "apple") else 1))
    F = []
    for i in range(len(P) - 1):
        for k in range(n):
            a, b, c, d = i * n + k, (i + 1) * n + k, (i + 1) * n + (k + 1) % n, i * n + (k + 1) % n
            if P[i][0] == 0:
                F.append((a, b, c))
            elif P[i + 1][0] == 0:
                F.append((a, b, d))
            else:
                F.append((a, b, c, d))
    m.add(V, F, PLAIN, np.array(C), smooth=True)
    if m.lv:
        return
    if kind in ("apple", "melon"):
        m.tube([(0, .7 * r * sq, 0), (.03 * r, 1.0 * r * sq, 0), (.12 * r, 1.22 * r * sq, 0)], .045 * r + .0012, 4, PLAIN, lin("5a4228"))
    elif kind == "orange":
        m.disc(.13 * r, .945 * r * sq, 5, PLAIN, lin("5c7034"))
    if kind in ("orange", "lemon") and m.r.random() < .16:  # picked with a leaf on
        with m.at(0, .93 * r * sq, 0, ry=m.r.uniform(0, 360), rz=m.r.uniform(5, 25)):
            L = np.array([(0, 0, 0), (.03, .008, .013), (.07, 0, 0), (.03, .008, -.013), (.034, .001, 0)]) * 1.15
            leaf = lin("48702c")
            m.add(L, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], PLAIN, leaf)
            m.add(L - (0, .001, 0), [(4, 1, 0), (4, 2, 1), (4, 3, 2), (4, 0, 3)], PLAIN, leaf)


def cabbage(m, r, dark, sun):
    """A tight pale heart inside leaves that curl away from it."""
    with m.at(0, .0, 0):
        m.ball(r * .84, PLAIN, tuple(sun * 1.05), n=12, sq=.92)
    for i in range(8):
        inner = i % 2
        a0 = 360 * i / 8 + m.r.uniform(-10, 10)
        wide, tall = (84, 2.75) if inner else (88, 2.15)
        out, seed = m.r.uniform(.12, .3) * (1 - .6 * inner), m.r.uniform(0, 6)
        V, C = [], []
        for j in range(6):
            v = j / 5
            for k in range(7):
                u = k / 3 - 1
                half = np.radians(wide) * (.35 + .65 * np.sin(np.pi * (.18 + .62 * v))) * .5
                a, h = u * half, -np.pi / 2 + tall * v
                q = r * (.93 - .05 * inner + out * v ** 3 + .05 * np.sin(seed + u * 7) * v ** 2 - .035 * (abs(u) < .1))
                V.append((q * np.cos(h) * np.cos(a), q * np.sin(h) * .92, q * np.cos(h) * np.sin(a)))
                C.append((dark + (sun - dark) * np.clip(.15 + .5 * v + .1 * np.sin(seed + u * 11), 0, 1)) if abs(u) > .1 else sun * 1.18)
        F = [(j * 7 + k, (j + 1) * 7 + k, (j + 1) * 7 + k + 1, j * 7 + k + 1) for j in range(5) for k in range(6)]
        with m.at(ry=a0):
            m.add(V, F, PLAIN, np.array(C), smooth=True)
            m.add(np.array(V) * .985, [f[::-1] for f in F[12:]], PLAIN, np.array(C) * 1.1, smooth=True)


def fruit_pile(m, kind, layers, y, R=None, box=None):
    """Fruit packed side by side on a floor at y, each layer resting in the hollows of the last."""
    r, _, sq, _ = FRUIT[kind]
    long = r * max(sq, 1)  # lemons lie along x and need the room
    dx, dz = long * 2.04, r * 2.04 * .88
    for layer in range(layers):
        first = len(m.f)
        ex, ez = (box[0] - long, box[1] - r) if box else (R - long, R - r)
        ex, ez = ex - layer * dx * .5, ez - layer * dz
        nz = int(2 * ez / dz) + 1
        full = int(2 * ex / dx) + 1
        for j in range(nz):
            z = (j - (nz - 1) / 2) * min(dz * 1.08, 2 * ez / max(nz - 1, 1))
            nx = full - (j % 2) if full > 2 else full
            for i in range(nx):
                x = (i - (nx - 1) / 2) * min(dx * 1.06, 2 * ex / max(full - 1, 1))
                if not box and np.hypot(x, z) > R - r - layer * r + .012:
                    continue
                if layer and m.r.random() < .16:  # somebody has bought a few
                    continue
                x += m.r.uniform(-.05, .05) * r
                z += m.r.uniform(-.05, .05) * r
                a, b, c = m.r.uniform(-1, 1), m.r.uniform(0, 360), m.r.uniform(-1, 1)
                tip = {"lemon": (0, 16 * a, 90 + 8 * c), "cabbage": (14 * a, b, 14 * c)}.get(kind, (50 * a, b, 50 * c))
                with m.at(x, y + r * .98 + layer * r * 1.6, z, *tip):
                    n = len(m.f)
                    own, m.r = m.r, np.random.default_rng(m.r.integers(1 << 30))  # the heap lies the same at every level
                    fruit(m, kind, m.r.uniform(.92, 1.03))
                    m.r = own
                    middle = m.xf[-1][1][1]
                    for k in range(n, len(m.f)):  # daylight does not reach between them
                        up = (np.array([m.v[q][1] for q in m.f[k]]) - middle) / r
                        shade = np.interp(up, [-.9, -.1, .6], [.22, .62, 1]) * (1 if layer or layers == 1 else .86)
                        col = np.array(np.broadcast_to(np.asarray(m.col[k], float), (len(up), 4)))
                        col[:, :3] *= shade[:, None]
                        m.col[k] = col
        m.drop_undersides(first, -.8 if layer or layers == 1 else -.45)


def bench():
    m = M(23)
    for z in (-.14, 0, .14):
        m.box(-.8, .8, .42, .47, z - .062, z + .062, PLANK, WARM, bev=.008)
    for x in (-.62, .62):
        m.box(x - .05, x + .05, 0, .42, -.18, .18, STONE, bev=.015)
    return m


def well():
    m = M(24)
    n = 14
    for j in range(3):
        for i in range(n):
            a = 360 * (i + .5 * (j % 2)) / n
            with m.at(0, j * .29, 0, ry=a):
                m.box(-.21, .21, .005, .285, .78, 1.05, STONE, tuple([m.r.uniform(.75, 1.05)] * 3), bev=.018)
    m.disc(.86, .45, 18, LIQUID, (.05, .09, .1))
    m.lathe([(.82, .9), (.82, .3)], 18, STONE, (.4, .4, .4))
    for s in (-1, 1):
        m.box(s * .92 - .07, s * .92 + .07, .8, 2.3, -.07, .07, PLANK, WARM)
    m.tube([(-1, 1.95, 0), (1, 1.95, 0)], .07, 8, PLANK, WARM)
    m.tube([(.0, 1.9, .06), (.0, 1.1, .06)], .012, 5, ROPE)
    with m.at(0, .85, .06):
        staves(m, [(.12, 0), (.15, .28)], 10, (.05, .22))
    for s in (-1, 1):
        for i in range(5):
            with m.at(0, 2.42, 0, rx=s * 38):
                z0 = .03 + .16 * i
                m.box(-1.15, 1.15, -.02 - .012 * i, .012 - .012 * i, min(s * z0, s * (z0 + .18)), max(s * z0, s * (z0 + .18)), PLANK, tuple(np.array(WARM) * m.r.uniform(.8, 1.1)))
    m.box(-1.17, 1.17, 2.385, 2.45, -.055, .055, PLANK, WARM)
    return m


def wheel(m, r):
    m.lathe([(r - .07, -.035), (r, -.035), (r, .035), (r - .07, .035), (r - .07, -.035)], 20, PLANK, WARM)
    m.lathe([(r, -.03), (r + .012, -.03), (r + .012, .03), (r, .03)], 20, IRON)
    m.lathe([(0, -.09), (.07, -.09), (.08, 0), (.07, .09), (0, .09)], 10, PLANK, WARM)
    for i in range(10):
        a = 2 * np.pi * i / 10
        m.bar((.06 * np.cos(a), 0, .06 * np.sin(a)), ((r - .05) * np.cos(a), 0, (r - .05) * np.sin(a)), .04, .03, PLANK, WARM)


def cart():
    m = M(25)
    for s in (-1, 1):
        with m.at(s * .68, .52, .1, rz=90):
            wheel(m, .52)
    m.box(-.62, .62, .58, .66, .06, .14, PLANK, WARM)
    for i in range(5):
        m.box(-.56 + .224 * i, -.56 + .224 * (i + 1) - .008, .66, .7, -.9, .9, PLANK, tuple(np.array(WARM) * m.r.uniform(.8, 1.1)))
    for s in (-1, 1):
        for y in (.74, .9):
            m.box(s * .57 - .015, s * .57 + .015, y, y + .13, -.9, .9, PLANK, WARM)
        m.bar((s * .45, .62, .8), (s * .4, .78, 2.1), .06, .06, PLANK, WARM)
        m.bar((s * .45, .62, -.8), (s * .45, 0, -.95), .06, .06, PLANK, WARM)
    for y in (.74, .9):
        m.box(-.57, .57, y, y + .13, -.915, -.885, PLANK, WARM)
    return m


def ladder():
    """3.2 m ladder leaning into -z at the top; flat against z=0."""
    m = M(26)
    for s in (-1, 1):
        m.box(s * .24 - .03, s * .24 + .03, 0, 3.3, .04, .1, PLANK, lin("e0c79a"))
    for i in range(10):  # rungs worn pale: the sign for "Ilo can climb this"
        m.tube([(-.24, .25 + .32 * i, .07), (.24, .25 + .32 * i, .07)], .024, 6, PLANK, lin("fff0cc"), caps=False)
    return m


def sack():
    m = M(27)
    m.lathe([(0, 0), (.24, .01), (.29, .12), (.27, .35), (.18, .5), (.07, .56), (.1, .64), (.13, .66), (.05, .62)], 12, LINEN, lin("bfa27a"))
    m.lathe([(.075, .545), (.09, .56), (.075, .575)], 10, ROPE)
    return m


def fountain():
    m = M(28)
    m.lathe([(2.3, 0), (2.3, .12), (2.1, .15), (2.05, .55), (2.2, .6), (2.2, .72), (1.9, .72), (1.85, .3)], 24, STONE)
    m.disc(1.9, .58, 24, LIQUID, (.16, .26, .28))
    m.lathe([(.5, .3), (.34, .6), (.22, .9), (.2, 1.5), (.3, 1.6), (.85, 1.78), (.9, 1.86), (.8, 1.86), (.2, 1.72)], 18, STONE)
    m.disc(.82, 1.82, 18, LIQUID, (.16, .26, .28))
    m.lathe([(.16, 1.7), (.13, 2.2), (.2, 2.28), (.14, 2.4), (.05, 2.55), (.11, 2.68), (0, 2.8)], 12, STONE)
    return m


def pieces():
    return {"beam": rough_beam(), "pole": pole(), "lantern": lantern(), "lamp_post": lamp_post(),
            "pot_herb": pot(11, 14), "pot_ivy": pot(1, 15), "pot_lemon": pot(12, 16), "pot_broken": pot_broken(),
            "shard_0": shards_only(0), "shard_1": shards_only(1), "shard_2": shards_only(2),
            "flower_box": flower_box(), "crate": crate(), "barrel": barrel_(), "vat": vat(),
            "basket": basket(), "basket_cloth": basket("cloth"), "basket_fruit": basket("apple"), "basket_lemon": basket("lemon"),
            "bench": bench(), "well": well(), "cart": cart(), "ladder": ladder(), "sack": sack(), "fountain": fountain()}
