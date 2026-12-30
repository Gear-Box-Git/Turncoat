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
        m.lathe([(0, .5), (.03, .48), (.05, .42), (.17, .34), (.18, .32)], 6, IRON, DARK, smooth=False)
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
        m.lathe([(0, .72), (.03, .66), (.06, .58), (.23, .47), (.24, .44)], 6, IRON, DARK, smooth=False)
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
    m.lathe([(0, 0), (.2, 0), (.27, .16), (.3, .28), (.32, .3), (.29, .31), (.24, .1)], 14, WICKER)
    m.tube([(.29 * np.cos(a), .29 + .24 * np.sin(a), 0) for a in np.linspace(0, np.pi, 9)], .014, 5, WICKER)
    if full == "cloth":
        for i in range(5):
            x, z = m.r.uniform(-.1, .1, 2)
            m.ball(.15, LINEN, (.95, .93, .88), 1.0, 8, .55, x, .27 + .03 * i, z)
    elif full:
        fruit_pile(m, full, 16, .22, .26)
    return m


def fruit_pile(m, kind, n, R, y, box=None):
    C = {"apple": ("b02a22", "c4452a", "a8b23c"), "orange": ("e07a1c", "e88c2a", "d96c14"), "lemon": ("e8c02c", "f0cc40", "dcb020"),
         "melon": ("5c7a34", "6d8a3c", "88a050"), "plum": ("4c2444", "5c2c50", "38203c"), "cabbage": ("8fae5c", "a4bc70", "7a9c4c")}[kind]
    s = {"apple": .046, "orange": .05, "lemon": .042, "melon": .11, "plum": .034, "cabbage": .1}[kind]
    for i in range(n):
        if box:
            x, z = m.r.uniform(-box[0], box[0]), m.r.uniform(-box[1], box[1])
            hh = .10 * (1 - abs(x) / box[0] * .7) * m.r.random()
        else:
            d, a = R * np.sqrt(m.r.random()), m.r.uniform(0, 6.28)
            x, z = d * np.cos(a), d * np.sin(a)
            hh = .12 * (1 - d / R)
        turn, r = m.r.uniform(-40, 40, 3), s * m.r.uniform(.88, 1.1)
        if m.lv == 2:  # from far off a third of them, each larger, make the same heap
            if i % 3:
                continue
            r *= 1.6
        with m.at(x, y + hh + s * .6, z, *turn):
            m.ball(r, PLAIN, lin(C[i % 3]), n=8 if s < .08 else 12, sq=1.25 if kind == "lemon" else .92)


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
