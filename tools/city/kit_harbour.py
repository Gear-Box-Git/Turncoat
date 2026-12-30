"""Harbour pieces: ships, masts, cranes, nets, quay furniture."""
import numpy as np
from meshkit import *
from kit_street import WARM, staves

TAR = lin("6d5a4a")
SAIL = lin("ded2b8")


def rope_(m, a, b, sag=.0, r=.018, n=8):
    a, b = np.array(a, float), np.array(b, float)
    m.tube([a + (b - a) * t - np.array([0, sag * 4 * t * (1 - t), 0]) for t in np.linspace(0, 1, n if sag else 2)], r, 4, ROPE, caps=False)


def block(m, x, y, z, s=1.0):
    """Wooden pulley block on its rope."""
    with m.at(x, y, z, s=s):
        m.lathe([(0, -.11), (.055, -.08), (.075, 0), (.055, .08), (0, .11)], 8, PLANK, WARM)
        m.tube([(-.06, 0, 0), (.06, 0, 0)], .02, 5, IRON)


def furled(m, half, y, z):
    """Sail rolled under a yard, bulging between its gaskets."""
    n = 30
    m.tube([(-half * .92 + half * 1.84 * i / n, y - .15 - .05 * np.sin(np.pi * i / 5) ** 2, z) for i in range(n + 1)],
           [(.055 + .075 * np.sin(np.pi * i / 5) ** 2) * (1 - .35 * abs(2 * i / n - 1) ** 3) for i in range(n + 1)], 8, LINEN, SAIL)
    for i in range(0, n + 1, 5):
        m.tube([(-half * .92 + half * 1.84 * i / n + .085 * np.cos(a) * .2, y - .1 + .12 * np.sin(a), z + .12 * np.cos(a)) for a in np.linspace(0, 2 * np.pi, 9)], .012, 4, ROPE, caps=False)


def sail(m, top, foot, drop, y, z, belly=.7):
    """A square sail drawing wind, seen from both sides, with seams and reef points."""
    def f(u, v):
        w = top + (foot - top) * (1 - v)
        b = belly * np.sin(np.pi * u) ** .8 * np.sin(np.pi * min(1, .12 + .88 * (1 - v)) * .72)
        lift = .16 * drop * np.sin(np.pi * u) * (1 - v) ** 2  # the foot is cut in a curve
        return np.array([(u - .5) * 2 * w, y - drop * (1 - v) + lift, z - b])
    for s in (1, -1):
        g = (lambda u, v: f(u, v)) if s > 0 else (lambda u, v: f(1 - u, v))
        m.grid(g, 14, 9, LINEN, SAIL, uvscale=(top * 2, drop))
    m.tube([f(i / 14, 0) for i in range(15)], .02, 5, ROPE, caps=False)
    for u in (0, 1):
        m.tube([f(u, i / 9) for i in range(10)], .018, 5, ROPE, caps=False)
    for i in range(1, 12):
        q = f(i / 12, .72)
        rope_(m, q, q + np.array([0, -.28, -.03]), r=.008)


def mast_into(m, h, r=.17, yards=((.62, 2.6), (.84, 1.9)), top=True, set_=False):
    m.tube([(0, 0, 0), (0, h * .3, 0), (0, h * .74, 0), (0, h * .76, 0), (0, h, 0)], [r, r * .95, r * .78, r * .6, r * .32], 12, PLANK, WARM)
    for y in (.09, .11, .3, .32, .5):  # iron bands and rope wooldings
        m.lathe([(r * 1.0, h * y), (r * 1.12, h * y + .02), (r * 1.12, h * y + .1), (r * 1.0, h * y + .12)], 12, IRON if y < .2 else ROPE, WHITE)
    m.ball(.085, PLANK, WARM, n=8, sq=.6, y=h)
    for k, (f, half) in enumerate(yards):
        y = h * f
        m.tube([(-half, y, r), (-half * .5, y, r + .02), (0, y, r + .03), (half * .5, y, r + .02), (half, y, r)], [.04, .075, .09, .075, .04], 8, PLANK, WARM)
        m.lathe([(.13, y - .1), (.16, y - .06), (.16, y + .06), (.13, y + .1)], 9, IRON)
        if set_:
            lo = h * yards[k - 1][0] + .25 if k else 1.9
            sail(m, half * .93, half * (1.05 if k else .98), y - lo, y - .07, -.02, .75 if k == 0 else .5)
        else:
            furled(m, half, y, r + .03)
        for s in (-1, 1):
            rope_(m, (s * half * .97, y, r), (0, y + h * .12, 0))
            rope_(m, (s * half * .97, y, r), (s * .25, max(.9, y - h * .3), .1), sag=.05, r=.012)  # brace
            block(m, s * half * .97, y - .13, r, .8)
            rope_(m, (s * half * .9, y - .05, r + .06), (s * .12, y - .05, r + .1), sag=.32, r=.012)  # foot rope
    if top:  # crow's nest: a real perch 1.5 m across
        y = h * .74
        m.lathe([(.12, y - .4), (.72, y - .06), (.78, y - .06), (.78, y), (0, y)], 14, PLANK, WARM, smooth=False)
        m.lathe([(.76, y + .42), (.8, y + .42), (.8, y + .5), (.76, y + .5), (.76, y + .42)], 14, PLANK, WARM)
        for i in range(7):
            a = 2 * np.pi * i / 7
            m.bar((.75 * np.cos(a), y, .75 * np.sin(a)), (.78 * np.cos(a), y + .45, .78 * np.sin(a)), .05, .05, PLANK, WARM)


def mast():
    """Free standing 13 m mast on the quay with shrouds."""
    m = M(1)
    mast_into(m, 13)
    m.lathe([(.42, 0), (.42, .22), (.34, .3), (.18, .3)], 10, STONE)
    for i in range(6):
        a = 2 * np.pi * (i + .5) / 6
        c, s = 2.2 * np.cos(a), 2.2 * np.sin(a)
        rope_(m, (0, 9.2, 0), (c, .1, s))
        block(m, c * .93, .72, s * .93, 1.1)
    return m


class Hull:
    """Round-bilged hull, bow at -z, deck at y=0, keel at -H, side F above the deck.
    `flat` is how full the middle is: 2 is a circle, more is boxier."""

    def __init__(self, L, W, H, F, sheer=.55, flat=2.5, rake=1.5, stern=.68):
        self.__dict__.update(L=L, W=W, H=H, F=F, sheer=sheer, flat=flat, rake=rake, stern=stern)

    def beam(self, t):
        fore = 1 - (1 - min(t / .42, 1)) ** 2.2
        aft = 1 - (1 - self.stern) * max(0, (t - .62) / .38) ** 2
        return self.W / 2 * fore * aft

    def top(self, t):
        return self.F + self.sheer * (2 * t - 1) ** 2 + self.sheer * 1.9 * max(0, .25 - t)

    def at(self, t, k, grow=0.0):
        """t bow to stern, k keel to rail."""
        ends = min(1, t / .38) * (1 - .35 * max(0, (t - .72) / .28))
        e = 1.15 + (self.flat - 1.15) * ends ** 1.3
        x = (1 - (1 - min(k * 1.22, 1)) ** e) ** (1 / e) * self.beam(t)
        x *= 1 - .06 * max(0, (k - .8) / .2)  # sides lean in towards the rail
        rise = .34 * self.H * max(0, (t - .72) / .28) ** 2 + .3 * self.H * max(0, 1 - t / .2) ** 2
        y0, y1 = -self.H + rise, self.top(t)
        z = -self.L / 2 + self.L * t - self.rake * (1 - min(t / .3, 1)) * k ** 1.3
        return np.array([x + grow + .012, y0 + (y1 - y0) * k, z])

    def k_low(self, y):
        """Lowest k that reaches height y anywhere, so an inner skin from there leaves no gap."""
        return min(self.k_at(t, y) for t in np.linspace(0, 1, 21))

    def k_at(self, t, y):
        lo, hi = 0.0, 1.0
        for _ in range(18):
            mid = (lo + hi) / 2
            lo, hi = (mid, hi) if self.at(t, mid)[1] < y else (lo, mid)
        return lo


def planked(m, h, strakes, ns, water, lap, sheer_col, inner=0.0, tar=lin("2c2622")):
    """Outer skin of strakes, each lapping `lap` over the one below; tarred up to the
    water line, then a pale boot top, oiled boards and a painted sheer strake."""
    if m.lv:
        strakes, ns, lap = (strakes, ns // 2, 0) if m.lv == 1 else (6, 8, 0)
    for s in (-1, 1):
        for j in range(strakes):
            g = m.r.uniform(.78, 1.08)
            k0, k1 = j / strakes, (j + 1) / strakes
            mid = h.at(.5, (k0 + k1) / 2)[1]
            col = tuple(v * g for v in (tar if mid < water else WARM))
            if j == strakes - 2:
                col = sheer_col
            elif water <= mid < water + h.H * .13:
                col = lin("b8ab90")
            V, U = [], []
            for i in range(ns + 1):
                t = i / ns
                a, b = h.at(t, k0, lap), h.at(t, k1, 0.0)
                c = h.at(t, k0, -.004)
                for p in (c, a, b):
                    V.append((s * p[0], p[1], p[2]))
            F = []
            for i in range(ns):
                for q0, q1, w in ((0, 1, lap), (1, 2, .25)):
                    if q0 == 0 and lap <= 0:
                        continue
                    q = (3 * i + q0, 3 * i + 3 + q0, 3 * i + 3 + q1, 3 * i + q1)
                    F.append(q[::-1] if s > 0 else q)
                    o = j * .37 + (3 * m_joint(i, j))
                    U.append([(V[p][2] + o, (V[p][1] if q0 else 0) + j * .13) for p in F[-1]])
            painted = j == strakes - 2
            m.add(V, F, PAINT if painted else PLANK, col, 0.0, U, True)
        if inner is not None:  # one closed skin inside, so no daylight shows between boards
            nk = 6 if not m.lv else 2
            V = [(s * max(0, h.at(i / ns, inner + (1 - inner) * j / nk)[0] - .07), h.at(i / ns, inner + (1 - inner) * j / nk)[1], h.at(i / ns, inner + (1 - inner) * j / nk)[2]) for j in range(nk + 1) for i in range(ns + 1)]
            w = ns + 1
            F = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(nk) for i in range(ns)]
            F = [f if s > 0 else f[::-1] for f in F]
            m.add(V, F, PLANK, lin("8a7058"), 0.0, [[(V[p][2], V[p][1]) for p in f] for f in F], True)
    if m.lv:
        ns = 8
    # rail, stem, keel and transom
    for s in (-1, 1):
        R = [h.at(i / ns, 1.0) for i in range(ns + 1)]
        for i in range(ns):
            a, b = R[i], R[i + 1]
            m.bar((s * (a[0] - .03), a[1] + .02, a[2]), (s * (b[0] - .03), b[1] + .02, b[2] + .01), .035 * h.W ** .5 + .06, .07, PLANK, WARM)
    P = [h.at(0, k) for k in np.linspace(0, 1, 8)]
    for a, b in zip(P[:-1], P[1:]):
        m.bar((0, a[1] - .02, a[2] - .03), (0, b[1] + .03, b[2] - .05), .1 + .012 * h.L, .14 + .008 * h.L, PLANK, WARM)
    ks = np.linspace(0, 1, 7)
    T = [h.at(1, k) for k in ks]
    V = [(-p[0], p[1], p[2]) for p in T] + [(p[0], p[1], p[2]) for p in T]
    F = [(i, i + 7, i + 8, i + 1) for i in range(6)]
    m.add([(x, y, z + .02) for x, y, z in V], F, PLANK, WARM)
    m.add([(x, y, z - .05) for x, y, z in V], [f[::-1] for f in F], PLANK, lin("8a7058"))


def m_joint(i, j):
    """Boards are a few frames long; the butts step along from strake to strake."""
    return (i + j * 3) // 7


def ship_into(m, set_=False):
    h = Hull(15, 4.6, 2.4, .75, stern=.74, flat=2.9)
    planked(m, h, 11, 26, -.72, .014, lin("2c5fa6"), inner=h.k_low(-.07))
    # wales, the thick boards that take the rubbing
    for f, r in ((.80, .06), (.62, .05)):
        for s in (-1, 1):
            m.tube([(s * (h.at(t, f)[0] + .02), h.at(t, f)[1], h.at(t, f)[2]) for t in np.linspace(.02, 1, 22)], r, 6, PLANK, TAR, caps=False)
    # deck, planked fore and aft
    ns = 20
    for i in range(ns):
        a, b = h.at(i / ns, h.k_at(i / ns, 0)), h.at((i + 1) / ns, h.k_at((i + 1) / ns, 0))
        m.quad([(-a[0], 0, a[2]), (-b[0], 0, b[2]), (b[0], 0, b[2]), (a[0], 0, a[2])], PLANK, lin("b09878"), uv=[(a[2], -a[0]), (b[2], -b[0]), (b[2], b[0]), (a[2], a[0])])
    for z, H in ((-2.6, 13.5), (3.0, 11.5)):
        with m.at(0, 0, z):
            mast_into(m, H, set_=set_)
            m.lathe([(.32, 0), (.3, .09), (.18, .12)], 10, PLANK, TAR)
        for s in (-1, 1):
            for dz in (-.8, 0, .8):
                rope_(m, (0, H * .7, z), (s * 2.12, .95, z + dz), r=.022)
                block(m, s * 2.12, 1.02, z + dz, 1.0)
                m.bar((s * 2.2, .3, z + dz), (s * 2.13, .95, z + dz), .035, .02, IRON)
            m.bar((s * 2.22, .78, z - 1.0), (s * 2.22, .78, z + 1.0), .16, .05, PLANK, WARM)
            for k in range(1, 13):  # ratlines
                t = k / 14
                x, y = s * 2.12 * (1 - t), .95 + (H * .7 - .95) * t
                rope_(m, (x, y, z - .8 * (1 - t)), (x, y, z + .8 * (1 - t)), sag=.02, r=.012)
    # hatch with a grating, deckhouse, windlass, rudder
    m.box(-.8, .8, 0, .4, -.7, 1.2, PLANK, WARM, bev=.03)
    for i in range(7):
        m.box(-.7 + .2 * i, -.62 + .2 * i + .04, .4, .45, -.62, 1.12, PLANK, TAR, skip="b")
    m.box(-1.2, 1.2, 0, 1.9, 5.0, 6.7, PLANK, lin("a89070"), bev=.03)
    m.box(-1.35, 1.35, 1.9, 2.0, 4.85, 6.85, PLANK, TAR, bev=.02)
    m.box(-.36, .36, .1, 1.62, 4.96, 5.0, PAINT, lin("2c5fa6"))
    for s in (-1, 1):
        m.box(s * .78 - .2, s * .78 + .2, 1.0, 1.4, 4.965, 5.0, GLASS, lin("a0b0b0"))
        m.box(s * 1.2 - .02, s * 1.2 + .02, 1.0, 1.4, 5.5, 6.1, GLASS, lin("a0b0b0"))
    with m.at(0, .42, -5.0, rz=90):
        m.lathe([(.16, -.7), (.2, -.66), (.16, -.6), (.16, .6), (.2, .66), (.16, .7)], 10, PLANK, WARM)
    for s in (-1, 1):
        m.box(s * .78 - .07, s * .78 + .07, 0, .62, -5.12, -4.88, PLANK, TAR)
    P = h.at(1, .1)
    m.box(-.05, .05, -2.0, .55, P[2] + .06, P[2] + .62, PLANK, TAR, bev=.02)
    for y in (-1.6, -.7, .1):
        m.box(-.07, .07, y, y + .08, P[2] - .02, P[2] + .4, IRON)
    # bowsprit, stays, anchor at the bow
    m.tube([(0, 1.6, -7.6), (0, 3.0, -11.2)], [.13, .06], 8, PLANK, WARM)
    for z1, y1 in ((-11.1, 12.6), (-9.6, 9.4)):
        rope_(m, (0, 3.0 if z1 < -10 else 2.4, z1), (0, y1, -2.6), sag=.03)
    rope_(m, (0, 3.0, -11.1), (0, -.3, -8.4), r=.022)
    rope_(m, (0, 12.6, -2.6), (0, 11, 3))
    rope_(m, (0, 11, 3), (0, 1.4, 7.4))
    q = h.at(.13, .78)
    with m.at(q[0] + .12, q[1] - .5, q[2], ry=24):
        m.tube([(0, .6, 0), (0, -.45, 0)], .035, 6, IRON)
        m.tube([(0, -.2, -.38), (0, -.42, -.22), (0, -.5, 0), (0, -.42, .22), (0, -.2, .38)], [.02, .04, .045, .04, .02], 6, IRON)
        m.bar((-.3, .5, 0), (.3, .5, 0), .06, .06, PLANK, WARM)
        m.tube([(.07 * np.cos(a), .67 + .07 * np.sin(a), 0) for a in np.linspace(0, 2 * np.pi, 9)], .014, 5, IRON, caps=False)
    if not set_:  # working gear: coils, fenders, a cask
        for x, z in ((1.55, -4.0), (-1.5, 1.9), (1.5, 4.2)):
            m.tube([(x + .24 * np.cos(a), .03 + .1 * a / 25, z + .24 * np.sin(a)) for a in np.linspace(0, 25, 44)], .026, 5, ROPE)
        for s in (-1, 1):
            for t in (.34, .5, .66, .82):
                a = h.at(t, .72)
                with m.at(s * (a[0] + .13), a[1] - .1, a[2]):
                    m.lathe([(0, -.32), (.1, -.26), (.13, 0), (.1, .26), (0, .32)], 8, ROPE, lin("c8b088"))
                rope_(m, (s * (a[0] + .13), a[1] + .2, a[2]), (s * h.at(t, 1)[0], h.at(t, 1)[1], a[2]), r=.014)


def ship():
    """15 m coaster, deck at y=0, two masts and a hatch."""
    m = M(2)
    ship_into(m)
    return m


def ship_out():
    """The same coaster lying off with her sails set."""
    m = M(2)
    ship_into(m, True)
    return m


def rowboat():
    """4.4 m clinker boat; the water line is at y=-0.35 and the seats at 0.25."""
    m = M(3)
    h = Hull(4.4, 1.7, .72, .42, sheer=.22, flat=2.1, rake=.45, stern=.62)
    planked(m, h, 7, 16, -.30, .02, lin("2c5fa6"), inner=h.k_low(-.2))
    for i in range(12):  # floorboards out to the sides
        a, b = [h.at(t, h.k_at(t, -.16)) for t in (i / 12, (i + 1) / 12)]
        m.quad([(-a[0], -.16, a[2]), (-b[0], -.16, b[2]), (b[0], -.16, b[2]), (a[0], -.16, a[2])], PLANK, lin("8a7058"), uv=[(a[2], -a[0]), (b[2], -b[0]), (b[2], b[0]), (a[2], a[0])])
    for i in range(6):  # ribs
        t = .2 + .13 * i
        for s in (-1, 1):
            P = [h.at(t, k) for k in np.linspace(h.k_at(t, -.16), .97, 6)]
            m.tube([(s * max(.02, p[0] - .085), p[1], p[2]) for p in P], .022, 5, PLANK, WARM, caps=False)
    for z, w in ((-.95, .0), (.2, .0), (1.35, .0)):
        t = (z + 2.2) / 4.4
        x = h.at(t, h.k_at(t, .22))[0] - .06
        m.box(-x, x, .2, .25, z - .14, z + .14, PLANK, WARM, bev=.01)
        m.bar((0, -.16, z), (0, .2, z), .05, .05, PLANK, WARM)
    for s, z0 in ((-1, -1.5), (1, -1.3)):  # oars laid along the thwarts
        m.tube([(s * .28, .29, z0), (s * .34, .3, z0 + 1.9)], .026, 6, PLANK, lin("d8c09a"))
        m.box(s * .28 - .075, s * .28 + .075, .275, .3, z0 - .5, z0 + .02, PLANK, lin("d8c09a"), bev=.008)
        a = h.at(.6, 1)
        m.bar((s * (a[0] - .03), a[1], a[2]), (s * (a[0] - .03), a[1] + .13, a[2]), .03, .03, IRON)
    m.tube([(.1 + .17 * np.cos(a), -.13 + .008 * a, -1.35 + .13 * np.sin(a)) for a in np.linspace(0, 19, 34)], .018, 5, ROPE)
    m.lathe([(.1, -.16), (.13, .08), (.12, .08), (.09, -.14), (0, -.14)], 9, PLANK, TAR)
    return m


def crane():
    """Timber harbour crane: 7 m post, jib reaching 7 m along +z at 9 m; the jib is walkable."""
    m = M(4)
    m.box(-1.3, 1.3, 0, .4, -1.3, 1.3, STONE, bev=.05)
    for x in (-.75, .75):
        for z in (-.75, .75):
            m.bar((x * 1.25, .4, z * 1.25), (x * .45, 6.9, z * .45), .24, .24, PLANK, WARM)
    for y, k in ((1.9, 1.06), (4.0, .8), (6.0, .56)):
        for s in (-1, 1):
            m.bar((-.75 * k * 1.1, y, s * .75 * k), (.75 * k * 1.1, y, s * .75 * k), .14, .18, PLANK, WARM)
            m.bar((s * .75 * k, y, -.75 * k * 1.1), (s * .75 * k, y, .75 * k * 1.1), .14, .18, PLANK, WARM)
    m.box(-.7, .7, 6.9, 7.1, -.7, .7, PLANK, WARM, bev=.03)
    m.bar((0, 7.1, -.4), (0, 9.0, 7.0), .3, .3, PLANK, WARM)
    m.bar((0, 7.0, 0), (0, 10.4, -.6), .22, .22, PLANK, WARM)
    rope_(m, (0, 10.4, -.6), (0, 9.05, 6.9), r=.025)
    rope_(m, (0, 10.4, -.6), (0, 7.1, -.7), r=.025)
    with m.at(0, 2.4, 0, rz=90):
        m.lathe([(.5, -.35), (.5, .35)], 16, PLANK, WARM)
        for y in (-.36, .36):
            m.lathe([(1.0, y - .04), (1.08, y - .04), (1.08, y + .04), (1.0, y + .04), (1.0, y - .04)], 20, PLANK, WARM)
            for i in range(8):
                a = np.pi * i / 4
                m.bar((.1 * np.cos(a), y, .1 * np.sin(a)), (1.0 * np.cos(a), y, 1.0 * np.sin(a)), .06, .05, PLANK, WARM)
    rope_(m, (0, 8.9, 6.9), (0, 3.4, 6.9), r=.028)
    with m.at(0, 3.0, 6.9):
        m.tube([(0, .42, 0), (0, .2, 0), (.1, .08, 0), (.08, -.06, 0), (-.05, -.08, 0), (-.1, .02, 0)], [.03, .03, .035, .035, .025, .012], 7, IRON)
    m.lathe([(0, 0), (.16, 0), (.16, .1), (0, .1)], 12, PLANK, WARM)
    return m


def net():
    """3 x 3 m hanging net, top edge at y=3, with cork floats. Climbable."""
    m = M(5)
    n, c = 11, lin("dccfae")
    f = lambda u, v: np.array([3 * u - 1.5, 3 * v - .1 * np.sin(u * np.pi * 3) * (1 - v), .1 + .07 * np.sin(u * 9 + v * 4)])
    for k in range(-n, n):
        for d in (1, -1):
            P = []
            for i in range(9):
                v = i / 8
                u = k / n + v * 1.0 if d > 0 else (k + n) / n + 1e-9 - v
                if -1e-6 <= u <= 1 + 1e-6:
                    P.append(f(np.clip(u, 0, 1), v))
            if len(P) > 1:
                m.tube(P, .013, 3, ROPE, c, caps=False)
    pale = lin("f2e8cc")  # a bright border: what Ilo can climb is pale wood or pale rope
    for v in (0, 1):
        m.tube([f(i / 10, v) for i in range(11)], .035, 6, ROPE, pale)
        m.tube([f(v, i / 10) for i in range(11)], .03, 6, ROPE, pale)
    for i in range(8):
        p = f((i + .5) / 8, .0)
        m.ball(.05, PLAIN, lin("a86c3a"), n=6, x=p[0], y=p[1], z=p[2])
    return m


def bollard():
    m = M(6)
    m.lathe([(.24, 0), (.2, .06), (.15, .15), (.14, .42), (.21, .5), (.22, .56), (.15, .62), (0, .64)], 14, IRON, lin("8a8580"))
    return m


def rope_coil():
    m = M(7)
    P = [(.34 * (1 - t * .1) * np.cos(a), .03 + .16 * t, .34 * (1 - t * .1) * np.sin(a)) for t, a in zip(np.linspace(0, 1, 60), np.linspace(0, 8 * np.pi, 60))]
    m.tube(P, .03, 5, ROPE)
    return m


def pier_unit():
    """2 m of 2.6 m wide timber pier along Z; deck at y=0."""
    m = M(8)
    for i in range(8):
        z = -1 + .25 * i
        o = m.r.uniform(-.03, .03, 2)
        m.box(-1.3 + o[0], 1.3 + o[1], -.06, m.r.uniform(-.008, .004), z + .008, z + .242, PLANK, tuple(np.array(WARM) * m.r.uniform(.75, 1.1)))
    for x in (-.95, .95):
        m.box(x - .09, x + .09, -.28, -.06, -1, 1, PLANK, TAR, skip="kf")
        X = x * 1.18
        m.tube([(X, -3.2, 0), (X * 1.01, -1.2, .01), (X, .4, 0), (X, .46, 0)], [.15, .14, .13, .1], 10, PLANK, TAR)
        m.tube([(X + .145 * np.cos(a), .1 + .011 * a, .145 * np.sin(a)) for a in np.linspace(0, 6 * np.pi, 34)], .017, 4, ROPE, caps=False)
        m.bar((x * 1.1, -.35, .08), (-x * .2, -1.75, .1), .08, .1, PLANK, TAR)
    return m


def fish_crate():
    m = M(9)
    for s in (-1, 1):
        m.box(-.42, .42, 0, .2, s * .27 - .012, s * .27 + .012, PLANK, WARM)
        m.box(s * .42 - .012, s * .42 + .012, 0, .2, -.28, .28, PLANK, WARM)
    m.box(-.42, .42, .0, .03, -.27, .27, PLANK, WARM)
    for i in range(26):
        a = m.r.uniform(-25, 25) + (180 if m.r.random() < .5 else 0)
        with m.at(m.r.uniform(-.24, .24), .1 + .05 * m.r.random() + .002 * i, m.r.uniform(-.19, .19), ry=a, rx=m.r.uniform(-20, 20)):
            m.tube([(-.15, 0, 0), (-.1, 0, 0), (-.02, 0, 0), (.08, 0, 0), (.11, 0, 0), (.15, 0, 0)], [.004, .022, .03, .014, .008, .03], 6, PLAIN, lin("9fb0b8"), caps=False)
    return m


def jug():
    """Corked green bottle with a rolled letter in it, 0.3 m tall."""
    m = M(10)
    G = lin("4d7a52")
    m.lathe([(0, .012), (.05, 0), (.062, .015), (.062, .16), (.05, .19), (.022, .22), (.02, .275), (.027, .28), (.027, .295), (.018, .3)], 14, GLASS, G)
    m.lathe([(0, .285), (.019, .285), (.017, .325), (0, .327)], 8, PLANK, lin("c8a070"))
    m.lathe([(.0625, .05), (.0632, .05), (.0632, .13), (.0625, .13)], 14, LINEN, lin("e8dcc0"))
    m.tube([(.03 * np.cos(a), .212 + .003 * np.sin(a * 3), .03 * np.sin(a)) for a in np.linspace(0, 4 * np.pi, 22)], .005, 4, ROPE, caps=False)
    return m


def hoist():
    """A load on a rope, hanging from y=0: hook, sling and a tied bale."""
    m = M(11)
    rope_(m, (0, .05, 0), (0, -1.75, 0), r=.022)
    block(m, 0, -1.7, 0, 1.1)
    m.tube([(0, -1.8, 0), (0, -1.9, 0), (.05, -1.97, 0), (.03, -2.05, 0), (-.04, -2.04, 0), (-.06, -1.98, 0)], [.02, .02, .022, .022, .018, .01], 6, IRON)
    for s in (-1, 1):
        for z in (-1, 1):
            rope_(m, (0, -2.0, 0), (s * .3, -2.36, z * .2), r=.014)
    m.box(-.36, .36, -2.9, -2.35, -.26, .26, LINEN, lin("d2bd92"), bev=.07)
    for x in (-.2, .2):
        m.box(x - .012, x + .012, -2.92, -2.33, -.275, .275, ROPE, lin("e2d2a8"))
    m.box(-.375, .375, -2.64, -2.61, -.275, .275, ROPE, lin("e2d2a8"))
    return m


def nest():
    """A gull's nest of twigs and rope ends with one egg for each quarter."""
    m = M(12)
    for i in range(70):
        a, r = m.r.uniform(0, 2 * np.pi), m.r.uniform(.2, .3)
        y = .02 + .12 * m.r.random()
        t = a + np.pi / 2 + m.r.uniform(-.5, .5)
        p, d = np.array([r * np.cos(a), y, r * np.sin(a)]), np.array([np.cos(t), m.r.uniform(-.15, .25), np.sin(t)]) * m.r.uniform(.08, .16)
        m.tube([p - d, p + d], .007, 3, PLANK if i % 4 else ROPE, tuple(np.array(lin("b89a6c")) * m.r.uniform(.6, 1.2)), caps=False)
    bowl = [(0, .02), (.2, .03), (.25, .1)]
    m.lathe(bowl, 12, WICKER, lin("8a7048"))
    m.lathe([(r, y + .006) for r, y in bowl[::-1]], 12, WICKER, lin("8a7048"))
    for (x, z), c in zip(((.07, .06), (-.08, .05), (.06, -.08), (-.06, -.07)), ("e8b420", "c8362c", "2f6fc4", "2f9a56")):
        with m.at(x, .1, z, rx=m.r.uniform(-30, 30), rz=m.r.uniform(40, 90)):
            m.lathe([(0, -.055), (.028, -.045), (.04, -.015), (.036, .02), (.018, .05), (0, .058)], 10, PLAIN, lin(c))
    return m


LEVELS = {"ship", "ship_out", "mast", "rowboat", "crane", "net", "pier"}


def pieces():
    return {"ship": ship(), "ship_out": ship_out(), "mast": mast(), "rowboat": rowboat(), "crane": crane(), "net": net(), "bollard": bollard(),
            "rope_coil": rope_coil(), "pier": pier_unit(), "fish_crate": fish_crate(), "jug": jug(), "hoist": hoist(), "nest": nest()}
