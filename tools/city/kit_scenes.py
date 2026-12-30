"""Things to come across in a street: a wall painting on its way, fish hung to dry, cats, a wall
tree and the geese somebody clips from box."""
import numpy as np
from meshkit import *
from kit_street import WARM
from kit_garden import BARK

SKY, SEA, WHALE, FOAM = lin("bcd6da"), lin("3f7fae"), lin("27496d"), lin("eef2ea")


def flat(m, xs, top, low, z, col):
    """A patch of paint between two outlines over x."""
    V = [(x, low(x), z) for x in xs] + [(x, top(x), z) for x in xs]
    n = len(xs)
    m.add(V, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], PAINT, col, 0.0)


def mural():
    """3.8 x 2.7 m whale, painted from the left; the right is still a chalk drawing."""
    m = M(31)
    r = m.r
    for i in range(18):  # the sky in broad strokes that end where the painter stopped
        y = i * .15
        end = .75 + .5 * np.sin(i * 1.9) + r.uniform(-.15, .15)
        m.add([(-1.9 + r.uniform(0, .08), y, .012), (end, y, .012), (end + r.uniform(-.1, .1), y + .15, .012), (-1.9 + r.uniform(0, .08), y + .15, .012)],
              [(0, 1, 2, 3)], PAINT, tuple(np.array(SKY) * r.uniform(.93, 1.05)))
    back = lambda x: 1.42 + .42 * np.sin(np.clip((x + 1.3) / 2.5, 0, 1) * np.pi) ** .7
    belly = lambda x: 1.42 - .52 * np.sin(np.clip((x + 1.3) / 2.5, 0, 1) * np.pi) ** .8
    xs = np.linspace(-1.3, .72, 22)
    flat(m, xs, back, belly, .026, WHALE)
    flat(m, np.linspace(-.35, .72, 12), lambda x: belly(x) + .17 * np.clip((x + .35) * 2, 0, 1), belly, .038, FOAM)
    m.add([(-1.2, 1.5, .026), (-1.22, 1.36, .026), (-1.62, 1.72, .026), (-1.82, 2.12, .026), (-1.52, 1.98, .026), (-1.24, 2.16, .026), (-1.42, 1.78, .026)],
          [(0, 6, 2, 1), (6, 4, 3, 2), (6, 5, 4)], PAINT, WHALE)
    m.add([(-.1, 1.18, .05), (.16, 1.2, .05), (-.16, .74, .05)], [(0, 2, 1)], PAINT, tuple(np.array(WHALE) * .7))
    for s in (-1, 1):  # the spout falls to both sides
        P = [(.1 + s * .02, 1.86), (.1 + s * .1, 2.25), (.1 + s * .28, 2.38), (.1 + s * .42, 2.2)]
        for a, b, w in zip(P, P[1:], (.05, .06, .05)):
            m.bar((*a, .03), (*b, .03), .012, w * 1.6, PAINT, FOAM)
    ex = .48
    m.add([(ex + .05 * np.cos(a), 1.5 + .05 * np.sin(a), .04) for a in np.linspace(0, 2 * np.pi, 9)[:-1]], [tuple(range(8))], PAINT, FOAM)
    m.add([(ex + .012 + .025 * np.cos(a), 1.5 + .025 * np.sin(a), .052) for a in np.linspace(0, 2 * np.pi, 7)[:-1]], [tuple(range(6))], PAINT, lin("10151c"))
    for k, (y, c) in enumerate(((.62, SEA), (.4, FOAM), (.3, SEA))):  # waves, the harbour's own pattern
        end = 1.0 - .28 * k
        wave = lambda x, y=y, k=k: y + .07 * np.sin(x * 7.0 + k * 1.3)
        flat(m, np.linspace(-1.88, end, 44), wave, (lambda x: .0) if k == 2 else (lambda x, y=y: y - .24 + .07 * np.sin(x * 7.0 + (k + 1) * 1.3)), .05 + .012 * k, c)
    chalk = lin("f6f4ee")
    line = lambda P: m.tube([(x, y, .014) for x, y in P], .011, 3, PLAIN, chalk, caps=False)
    line([(x, back(x)) for x in np.linspace(.72, 1.2, 8)] + [(x, belly(x)) for x in np.linspace(1.2, .72, 8)])
    line([(x, .62 + .07 * np.sin(x * 7.0)) for x in np.linspace(1.0, 1.88, 14)])
    line([(x, .4 + .07 * np.sin(x * 7.0 + 1.3)) for x in np.linspace(.75, 1.88, 16)])
    line([(1.3, .78), (1.42, .66), (1.72, .66), (1.84, .78), (1.3, .78)])
    line([(1.56, .78), (1.56, 1.3), (1.78, .88), (1.56, .88)])
    return m


def scaffold():
    """3.6 m of planks on two trestles, 0.95 m up, with the painter's pots."""
    m = M(32)
    for x in (-1.35, 1.35):
        m.box(x - .05, x + .05, .8, .9, -.36, .36, PLANK, WARM)
        for z in (-1, 1):
            for s in (-1, 1):
                m.bar((x, .82, z * .28), (x + s * .24, 0, z * .34), .06, .06, PLANK, WARM)
    for i in range(3):
        o = m.r.uniform(-.08, .08)
        m.box(-1.8 + o, 1.8 + o, .9, .945, -.37 + i * .25, -.13 + i * .25, PLANK, tuple(np.array(WARM) * m.r.uniform(.85, 1.1)))
    for x, z, c in ((-1.2, .05, SEA), (-.88, -.12, WHALE), (.95, .02, FOAM)):
        with m.at(x, .945, z):
            m.lathe([(0, 0), (.09, 0), (.1, .19), (.094, .19), (.088, .15)], 12, IRON, lin("8f8f8a"))
            m.disc(.092, .155, 12, PAINT, c)
            m.tube([(-.1, .18, 0), (-.06, .27, 0), (.06, .27, 0), (.1, .18, 0)], .005, 4, IRON)
    m.bar((-.82, 1.12, -.12), (-.72, 1.36, -.16), .02, .02, PLANK, WARM)
    for i in range(9):  # drips
        with m.at(m.r.uniform(-1.5, 1.5), .948, m.r.uniform(-.3, .3)):
            m.disc(m.r.uniform(.015, .04), 0, 7, PAINT, (SEA, WHALE, FOAM)[i % 3])
    return m


def fish(m, L=.34):
    """Split fish hanging by its tail from the origin."""
    m.tube([(0, 0, 0), (0, -.05, 0), (0, -.1, 0), (0, -L * .55, 0), (0, -L * .85, 0), (0, -L, 0)], [.05, .012, .022, .04, .032, .006], 6, PLAIN,
           tuple(np.array(lin("8c9696")) * m.r.uniform(.8, 1.1)), caps=False)


def fish_line():
    """4 m rope along x, hung with fish. y 0 is where it is tied."""
    m = M(33)
    sag = lambda x: -.22 * (1 - (x / 2) ** 2)
    m.tube([(x, sag(x), 0) for x in np.linspace(-2, 2, 13)], .014, 5, ROPE)
    for i in range(15):
        x = -1.62 + i * .232 + m.r.uniform(-.03, .03)
        with m.at(x, sag(x), 0, rx=m.r.uniform(-8, 8), ry=m.r.uniform(0, 180), rz=m.r.uniform(-6, 6)):
            fish(m, m.r.uniform(.24, .33))
    return m


FUR = lin("c98a4a")


def cat():
    """Asleep in a ring, tail over the nose. Fur takes the instance colour."""
    m = M(34)
    P = [(.15 * np.cos(a) * k, .075, .13 * np.sin(a) * k) for a, k in zip(np.linspace(-.5, 4.1, 12), np.linspace(1.0, .85, 12))]
    m.tube(P, [.03, .06, .078, .086, .09, .092, .09, .084, .076, .066, .055, .03], 9, CLOTHP, WHITE, 1.0)
    m.ball(.07, CLOTHP, WHITE, 1.0, n=10, sq=.85, x=.12, y=.08, z=-.08)
    m.ball(.032, CLOTHP, lin("f0e6d8"), 0.0, n=7, sq=.8, x=.16, y=.065, z=-.12)
    for s in (-1, 1):
        with m.at(.11 + s * .035, .125, -.075 + s * .02, rz=-s * 12):
            m.lathe([(.024, 0), (.012, .03), (0, .05)], 5, CLOTHP, WHITE, 1.0)
    m.tube([(-.1, .05, -.1), (.0, .06, -.2), (.1, .05, -.19), (.19, .05, -.12)], [.026, .024, .022, .012], 7, CLOTHP, WHITE, 1.0)
    return m


def cat_up():
    """Sitting and looking up at something out of reach, facing +z."""
    m = M(35)
    m.tube([(0, .0, -.1), (0, .1, -.1), (0, .22, -.04), (0, .32, .02), (0, .38, .04)], [.085, .1, .082, .06, .045], 10, CLOTHP, WHITE, 1.0)
    for s in (-1, 1):
        m.tube([(s * .035, .26, .03), (s * .038, .12, .06), (s * .04, .012, .07), (s * .04, .012, .1)], [.034, .024, .022, .02], 6, CLOTHP, WHITE, 1.0)
        m.ball(.055, CLOTHP, WHITE, 1.0, n=8, sq=.9, x=s * .07, y=.05, z=-.04)
    m.tube([(0, .02, -.17), (.1, .02, -.22), (.2, .02, -.16), (.22, .02, -.06)], [.024, .022, .02, .012], 6, CLOTHP, WHITE, 1.0)
    with m.at(0, .43, .06, rx=-32):
        m.ball(.066, CLOTHP, WHITE, 1.0, n=10, sq=.88)
        m.ball(.03, CLOTHP, lin("f0e6d8"), 0.0, n=7, sq=.75, y=-.02, z=.056)
        m.ball(.008, PLAIN, lin("7a3a36"), n=5, y=-.008, z=.084)
        for s in (-1, 1):
            m.ball(.012, PLAIN, lin("20240f"), n=5, x=s * .027, y=.012, z=.054)
            with m.at(s * .038, .045, -.005, rz=-s * 14):
                m.lathe([(.026, 0), (.014, .034), (0, .058)], 5, CLOTHP, WHITE, 1.0)
    return m


def espalier():
    """Lemon trained flat on wires, 3.2 x 2.1 m, for a wall behind it (faces +z)."""
    m = M(36)
    for y in (.7, 1.2, 1.7):
        m.tube([(-1.6, y, .03), (1.6, y, .03)], .005, 3, IRON, caps=False)
    m.tube([(0, 0, .09), (.02, .7, .08), (-.01, 1.3, .07), (0, 1.75, .06)], [.055, .045, .034, .02], 7, PLANK, BARK, caps=False)
    for y in (.68, 1.18, 1.68):
        for s in (-1, 1):
            P = [(0, y - .12, .08), (s * .3, y - .01, .07), (s * .8, y + .01, .06), (s * 1.5, y + .02, .05)]
            m.tube(P, [.03, .026, .02, .009], 5, PLANK, BARK, caps=False)
            for i in range(9):
                x = s * (.22 + i * .15) + m.r.uniform(-.05, .05)
                g = m.r.uniform(.75, 1.1)
                w = m.r.uniform(.34, .48)
                m.card(12, w, w, x, y + m.r.uniform(-.05, .14), .1 + .08 * m.r.random(), rx=m.r.uniform(-28, 8), ry=m.r.uniform(-35, 35), rz=m.r.uniform(-60, 60), col=(g, g, g), bend=.05, pivot="mid")
            for i in range(3):
                m.ball(.042, PLAIN, lin("e8bb22"), n=7, sq=1.25, x=s * m.r.uniform(.3, 1.4), y=y - m.r.uniform(.04, .12), z=.15)
    return m


def leafy(m, r, n, x, y, z, sq=1.0, size=.3):
    """A clipped ball of leaves."""
    m.ball(r * .93, SOIL, lin("4f6d33"), n=9, sq=sq, x=x, y=y, z=z)
    for i in range(n):
        v = 1 - 2 * (i + .5) / n
        a, q = i * 2.399, np.sqrt(1 - v * v)
        m.card(8, size, size, x + r * q * np.sin(a), y + r * v * sq, z + r * q * np.cos(a), rx=-np.degrees(np.arcsin(v)), ry=np.degrees(a), rz=m.r.uniform(0, 360), pivot="mid")


def gosling():
    """Clipped gosling in a pot, 0.95 m tall, looking towards +z."""
    m = M(37)
    m.lathe([(0, 0), (.15, 0), (.2, .26), (.225, .26), (.225, .31), (.19, .31), (.18, .27)], 14, CLAY, lin("d98a5c"))
    m.disc(.18, .275, 12, SOIL, lin("5a4030"))
    m.tube([(0, .27, 0), (0, .45, 0)], .025, 5, PLANK, BARK, caps=False)
    leafy(m, .23, 26, 0, .58, -.03, .88, .24)
    leafy(m, .1, 9, 0, .62, -.27, .8, .16)
    leafy(m, .13, 13, 0, .86, .12, 1.0, .16)
    with m.at(0, .85, .24, rx=90):
        m.lathe([(.042, 0), (.03, .06), (0, .1)], 6, PAINT, lin("d9782a"))
    for s in (-1, 1):
        m.ball(.017, PLAIN, lin("14160f"), n=6, x=s * .1, y=.9, z=.2)
    return m


def moss_goose():
    """The mother, 1.9 m tall, in a tub."""
    m = M(38)
    m.lathe([(0, 0), (.36, 0), (.44, .4), (.4, .4), (.38, .34)], 16, PLANK, WARM)
    for y, r in ((.08, .385), (.3, .432)):
        m.lathe([(r, y), (r + .008, y), (r + .008, y + .045), (r, y + .045)], 16, IRON, lin("6a6660"))
    m.disc(.39, .35, 14, SOIL, lin("5a4030"))
    m.tube([(0, .34, 0), (0, .62, 0)], .05, 6, PLANK, BARK, caps=False)
    leafy(m, .46, 52, 0, .92, -.08, .82, .38)
    leafy(m, .2, 16, 0, 1.06, -.56, .8, .26)
    for y, z, r in ((1.28, .22, .19), (1.48, .29, .15), (1.66, .31, .15), (1.8, .36, .17)):
        leafy(m, r, 15, 0, y, z, 1.0, .2)
    with m.at(0, 1.79, .52, rx=94):
        m.lathe([(.07, 0), (.055, .1), (.03, .19), (0, .22)], 8, PAINT, lin("d9782a"))
    for s in (-1, 1):
        m.ball(.024, PLAIN, lin("14160f"), n=7, x=s * .14, y=1.86, z=.46)
    m.tube([(.19 * np.cos(a), 1.42 + .02 * np.sin(2 * a), .27 + .19 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 13)], .022, 5, CLOTHP, lin("2f9a56"), caps=False)
    return m


LEVELS = {"mural", "espalier", "fish_line", "gosling", "moss_goose", "scaffold"}


def pieces():
    return {"mural": mural(), "scaffold": scaffold(), "fish_line": fish_line(), "cat": cat(), "cat_up": cat_up(), "espalier": espalier(), "gosling": gosling(), "moss_goose": moss_goose()}
