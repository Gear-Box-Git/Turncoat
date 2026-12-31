"""What the jobs put in the city to be found, carried and handed over. Everything stands on y = 0;
what is pinned to a wall lies in the plane z = 0 and faces +z."""
import numpy as np
from meshkit import *
from kit_street import WARM, basket, crate

FEATHER, PALE, BEAK = lin("8d8f94"), lin("d9d8d2"), lin("e0852c")
PAPER, INK, SEALWAX = lin("f0e7cf"), lin("3a3a44"), lin("b8202a")
CRUST, CRUMB, SPROUT = lin("b9763a"), lin("e0b878"), lin("6fa53e")
CHALK, SOOT, BRONZE = lin("f4f2ea"), lin("2b2a2c"), lin("a9793a")


def line(m, P, w, z, layer, col, plane="z"):
    """A flat stroke through points of a wall (x, y), or of a floor (x, z)."""
    for (ax, ay), (bx, by) in zip(P, P[1:]):
        d = np.array([bx - ax, by - ay])
        n = np.array([-d[1], d[0]]) / (np.hypot(*d) + 1e-9) * w / 2
        q = [(ax - n[0], ay - n[1]), (bx - n[0], by - n[1]), (bx + n[0], by + n[1]), (ax + n[0], ay + n[1])]
        if plane == "z":
            m.add([(x, y, z) for x, y in q], [(0, 1, 2, 3)], layer, col)
        else:
            m.add([(x, z, y) for x, y in q], [(3, 2, 1, 0)], layer, col)


def basket_goose():
    """Bernard. He looks towards +z, over the rim, and not kindly."""
    m = basket()
    m.ball(.225, PLAIN, FEATHER, n=14, sq=.72, y=.3, z=-.03)
    for s in (-1, 1):  # folded wings and the tail they end in
        with m.at(s * .16, .33, -.06, ry=s * 10, rz=s * 24):
            m.ball(.15, PLAIN, tuple(np.array(FEATHER) * .72), n=10, sq=.55)
    m.tube([(0, .36, -.2), (0, .43, -.29), (0, .47, -.33)], [.09, .05, .012], 8, PLAIN, PALE)
    m.tube([(0, .34, .1), (0, .46, .17), (0, .6, .165), (0, .72, .15), (0, .79, .17)], [.1, .07, .05, .046, .05], 10, PLAIN, FEATHER)
    m.ball(.062, PLAIN, FEATHER, n=11, sq=.92, y=.8, z=.19)
    with m.at(0, .79, .235, rx=97):
        m.lathe([(.032, 0), (.026, .045), (.012, .085), (0, .092)], 8, PLAIN, BEAK)
    for s in (-1, 1):
        m.ball(.0095, PLAIN, SOOT, n=6, x=s * .05, y=.822, z=.215)
    return m


def basket_onions():
    m = basket()
    for i in range(13):
        a, r = i * 2.4, .19 * np.sqrt((i % 9) / 8)
        c = tuple(np.array(lin("c07a34")) * m.r.uniform(.8, 1.15))
        with m.at(r * np.cos(a), .17 + .07 * (i > 8) + .05 * (1 - r / .19), r * np.sin(a), rx=m.r.uniform(-25, 25), rz=m.r.uniform(-25, 25)):
            m.lathe([(0, 0), (.04, .008), (.062, .045), (.05, .085), (.016, .11), (.009, .15), (.013, .165)], 10, PLAIN, c)
    return m


def loaf(m, L, r):
    """A long loaf along x with three cuts across its back."""
    m.tube([(-L, r * .5, 0), (-L * .8, r * .72, 0), (0, r * .8, 0), (L * .8, r * .72, 0), (L, r * .5, 0)], [r * .3, r * .8, r, r * .8, r * .3], 9, PLAIN, CRUST)
    for x in (-L * .45, 0, L * .45):
        m.bar((x - r * .3, r * 1.72, -r * .4), (x + r * .3, r * 1.72, r * .4), r * .26, r * .2, PLAIN, CRUMB)


def napkin(m, y):
    """A checked cloth over the rim, with a corner hanging out."""
    def fn(u, v):  # round, so no corner pokes through the wicker
        a, r = -2 * np.pi * u, .235 * v
        return r * np.cos(a), y + .02 * np.sin(a * 3) * v + .06 * v * v, r * np.sin(a)
    m.grid(fn, 16, 4, LINEN, lin("f0ece0"), 0.0)
    m.grid(lambda u, v: (.2 + .13 * v, y + .075 + .05 * np.sin(v * 3.1) - .15 * v * v, -.09 + .18 * u), 3, 5, LINEN, lin("f0ece0"), 0.0)


def basket_bread():
    m = basket()
    napkin(m, .2)
    for i, (x, z, a) in enumerate([(-.02, -.1, 8), (.02, .04, -6), (-.01, .14, 14)]):
        with m.at(x, .2 + .015 * i, z, ry=a, rz=(-1) ** i * 6):
            loaf(m, .19, .058)
    return m


def basket_crumbs():
    """Bread has been here: a heel, crumbs on a cloth, and a corner of paper."""
    m = basket()
    napkin(m, .19)
    with m.at(-.08, .19, .06, ry=30):
        loaf(m, .075, .05)
    for i in range(26):
        a, r = m.r.uniform(0, 6.28), .18 * np.sqrt(m.r.random())
        s = m.r.uniform(.006, .014)
        with m.at(r * np.cos(a), .2, r * np.sin(a), ry=m.r.uniform(0, 90)):
            m.box(-s, s, 0, s * 1.2, -s, s, PLAIN, CRUMB)
    with m.at(.09, .215, -.06, ry=35, rx=14):
        m.box(-.06, .06, 0, .004, -.045, .045, PLAIN, PAPER)
    return m


def basket_lunch():
    m = basket()
    napkin(m, .19)
    with m.at(-.05, .2, -.05, ry=20):
        loaf(m, .14, .05)
    m.ball(.05, PLAIN, lin("c23a26"), n=10, sq=.9, x=.12, y=.25, z=.06)
    with m.at(.0, .2, .1, ry=-24):  # a wedge of cheese
        m.add([(-.07, 0, 0), (.07, 0, -.05), (.07, 0, .05), (-.07, .06, 0), (.07, .06, -.05), (.07, .06, .05)],
              [(3, 5, 4), (0, 1, 2), (0, 2, 5, 3), (1, 4, 5, 2), (0, 3, 4, 1)], PLAIN, lin("eec24c"))
    return m


def basket_cat():
    """She was here first."""
    m = basket()
    c = lin("4a4644")
    P = [(.13 * np.cos(a), .2, .13 * np.sin(a)) for a in np.linspace(-.4, 4.3, 12)]
    m.tube(P, [.04, .07, .085, .092, .095, .095, .09, .085, .075, .06, .04, .02], 9, PLAIN, c)
    with m.at(.08, .33, .1):
        m.ball(.075, PLAIN, c, n=11, sq=.88)
        for s in (-1, 1):
            m.ball(.012, PLAIN, lin("b8c84a"), n=6, x=s * .03, y=.012, z=.064)
            with m.at(s * .042, .045, 0, rz=-s * 14):
                m.lathe([(.027, 0), (.014, .035), (0, .06)], 5, PLAIN, c)
        m.ball(.009, PLAIN, lin("c98a84"), n=5, y=-.012, z=.074)
    return m


def tray(m, w, d, h):
    m.box(-w, w, 0, .018, -d, d, PLANK, WARM, .4)
    for s in (-1, 1):
        m.box(-w, w, 0, h, s * d - .012, s * d + .012, PLANK, WARM, .4)
        m.box(s * w - .012, s * w + .012, 0, h, -d, d, PLANK, WARM, .4)


def seedlings():
    """Forty beans in a flat box, all leaning on each other."""
    m = M(61)
    tray(m, .3, .2, .1)
    m.box(-.288, .288, .018, .078, -.188, .188, SOIL, lin("4a3626"))
    for i in range(8):
        for j in range(5):
            x, z = -.245 + .07 * i + m.r.uniform(-.012, .012), -.15 + .075 * j + m.r.uniform(-.012, .012)
            h, l = m.r.uniform(.11, .19), m.r.uniform(.01, .045)
            c = tuple(np.array(SPROUT) * m.r.uniform(.75, 1.2))
            m.tube([(x, .075, z), (x + l * .4, .075 + h * .6, z), (x + l, .075 + h, z)], [.006, .005, .003], 4, PLAIN, c, caps=False)
            for s in (-1, 1):
                a = m.r.uniform(-.6, .6)
                ux, uz = s * np.cos(a) * .042, np.sin(a) * .042
                y = .075 + h
                q = [(x + l, y, z), (x + l + ux * .5 - uz * .35, y + .014, z + uz * .5 + ux * .35), (x + l + ux, y + .006, z + uz), (x + l + ux * .5 + uz * .35, y + .014, z + uz * .5 - ux * .35)]
                m.add(q, [(0, 1, 2, 3)], PLAIN, c)
                m.add(q, [(3, 2, 1, 0)], PLAIN, tuple(np.array(c) * .7))
    return m


def file_tray():
    m = M(62)
    tray(m, .25, .18, .11)
    for i in range(7):
        with m.at(m.r.uniform(-.015, .015), .02 + .014 * i, m.r.uniform(-.012, .012), ry=m.r.uniform(-5, 5)):
            m.box(-.2, .2, 0, .012, -.14, .14, PLAIN, tuple(np.array(PAPER) * m.r.uniform(.86, 1.04)))
    m.bar((-.21, .126, 0), (.21, .126, 0), .018, .006, PLAIN, SEALWAX)
    return m


def ledger():
    """Pell writes everything down, so it is thick."""
    m = M(63)
    c = lin("7a2f22")
    m.box(-.15, .15, 0, .012, -.2, .2, PLAIN, c)
    m.box(-.135, .145, .012, .078, -.188, .188, PLAIN, lin("e6dabb"))
    m.box(-.15, .15, .078, .09, -.2, .2, PLAIN, c)
    m.box(-.158, -.14, 0, .09, -.2, .2, PLAIN, tuple(np.array(c) * .8))
    for z in (-.12, 0, .12):
        m.box(-.164, -.14, 0, .094, z - .012, z + .012, PLAIN, tuple(np.array(c) * .55))
    m.box(-.07, .09, .09, .092, -.05, .05, PLAIN, PAPER)
    for z in (-.02, .01):
        line(m, [(-.04, z), (.06, z)], .008, .0935, PLAIN, INK, "y")
    m.box(.02, .035, .03, .034, .188, .25, PLAIN, SEALWAX)
    return m


def notice():
    """A sheet as big as a notice, by a hand that loves a curly g."""
    m = M(64)
    top = lambda u: .27 - .006 * np.sin(u * 9)
    m.grid(lambda u, v: (-.19 + .38 * u, -.27 + v * (.27 + top(u)), .012 + .014 * (1 - v) ** 3 * np.sin(u * 5)), 6, 6, PLAIN, PAPER, 0.0)
    line(m, [(-.12, .19), (.12, .19)], .03, .0165, PLAIN, INK)
    for i in range(6):
        y = .11 - i * .045
        P = [(x, y + .006 * np.sin(x * 90 + i * 2)) for x in np.linspace(-.145, .145 - .07 * (i % 3 == 2), 14)]
        line(m, P, .009, .0165 + .012 * (i > 4), PLAIN, INK)
    m.ball(.03, PLAIN, SEALWAX, n=9, sq=1.0, x=.09, y=-.19, z=.012)
    for x in (-.17, .17):
        m.ball(.011, IRON, lin("8a8580"), n=6, x=x, y=.245, z=.02)
    return m


def seed_label():
    """A pot, a stake, and a name that is not a vegetable's."""
    m = M(65)
    m.lathe([(0, 0), (.07, 0), (.095, .13), (.108, .13), (.108, .165), (.09, .165), (.085, .13)], 12, CLAY, lin("d98a5c"))
    m.disc(.088, .14, 10, SOIL, lin("4a3626"))
    m.bar((0, .13, 0), (0, .36, .0), .022, .01, PLANK, WARM)
    with m.at(0, .37, .008, rx=-12):
        m.box(-.12, .12, -.055, .055, -.006, .006, PAINT, lin("f2ead6"))
        for y, w in ((.02, .085), (-.015, .06)):
            line(m, [(x, y + .005 * np.sin(x * 120)) for x in np.linspace(-w, w, 10)], .009, .0075, PLAIN, INK)
    for s in (-1, 1):
        m.tube([(s * .03, .14, .03), (s * .05, .2, .045), (s * .075, .225, .06)], [.006, .005, .002], 4, PLAIN, SPROUT, caps=False)
    return m


def snuffer():
    """A long stick with a small hat. It lies along x."""
    m = M(66)
    m.tube([(-1.0, .02, 0), (.92, .02, 0)], .016, 7, PLANK, WARM)
    m.tube([(.9, .02, 0), (1.0, .02, 0), (1.06, .05, 0), (1.06, .085, 0)], .009, 6, IRON, lin("7a756c"))
    with m.at(1.06, .085, 0, rx=180):
        m.lathe([(.008, 0), (.03, .02), (.05, .085), (.045, .085), (.02, .02)], 11, BRASS)
    return m


def alarm_bell(muffled=False):
    """Hung in a frame of its own, 1.05 m tall, with a cord to pull. Its legs go on below the
    ground, so it stands straight on a pitched roof."""
    m = M(67)
    for s in (-1, 1):
        for z in (-1, 1):
            m.bar((s * .285, -.45, z * .3), (s * .24, .92, 0), .055, .055, PLANK, WARM)
        m.bar((s * .27, .06, -.2), (s * .27, .06, .2), .05, .05, PLANK, WARM)
    m.bar((-.33, .93, 0), (.33, .93, 0), .075, .075, PLANK, WARM)
    m.tube([(0, .93, 0), (0, .84, 0)], .018, 6, IRON, lin("6a6660"))
    prof = [(0, .85), (.05, .845), (.09, .81), (.105, .7), (.125, .58), (.175, .5), (.18, .475), (.165, .475), (.115, .57), (.08, .78)]
    m.lathe(prof[::-1], 18, BRASS, BRONZE)
    if muffled:  # a sock over the clapper and a scarf round the bell
        m.tube([(0, .56, 0), (0, .45, 0), (.0, .36, .01), (.05, .32, .03), (.1, .315, .05)], [.05, .062, .06, .055, .035], 9, LINEN, lin("c9503c"))
        for y in (.42, .5):
            m.lathe([(.064, y), (.066, y + .018), (.062, y + .036)], 9, LINEN, lin("f0ece0"))
        m.tube([(.145 * np.cos(a), .6 + .012 * np.sin(3 * a), .145 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 15)], .034, 7, LINEN, lin("3f7fae"))
        m.tube([(.12, .6, .1), (.15, .5, .14), (.14, .38, .15)], [.034, .032, .026], 6, LINEN, lin("3f7fae"))
    else:
        m.tube([(0, .6, 0), (0, .47, 0)], .01, 5, IRON, lin("6a6660"))
        m.ball(.032, IRON, lin("6a6660"), n=8, y=.45)
        m.tube([(0, .43, 0), (.0, .3, .01), (.01, .16, 0)], .008, 5, ROPE)
        m.ball(.02, ROPE, n=6, x=.01, y=.15)
    return m


def crate_m():
    """One of forty, with the same mark on every side."""
    m = crate()
    r, h = .412, .8
    for k in range(4):
        with m.at(ry=90 * k):
            s = r * .5
            line(m, [(-s, h * .3), (-s, h * .72), (0, h * .46), (s, h * .72), (s, h * .3)], r * .16, r + .012, PLAIN, SOOT)
    return m


def chalk_mark():
    """The pilots' mark, a lamp over two waves, drawn on a lid. Lies flat."""
    m = M(69)
    ring = lambda r, cy, n=13: [(r * np.cos(a), cy + r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, n)]
    line(m, ring(.07, -.1), .018, .004, PLAIN, CHALK, "y")
    for a in np.linspace(-2.6, -.5, 5):
        line(m, [(.1 * np.cos(a), -.1 + .1 * np.sin(a)), (.15 * np.cos(a), -.1 + .15 * np.sin(a))], .014, .004, PLAIN, CHALK, "y")
    for z in (.03, .1):
        line(m, [(x, z + .022 * np.sin(x * 30)) for x in np.linspace(-.2, .2, 17)], .018, .004, PLAIN, CHALK, "y")
    return m


def pen_case():
    m = M(70)
    m.box(-.2, .2, 0, .06, -.06, .06, PLAIN, lin("5a3a26"), 0.0, "", .012)
    for x in (-.11, .11):
        m.box(x - .012, x + .012, 0, .066, -.064, .064, PLAIN, lin("33221a"))
        m.box(x - .014, x + .014, .02, .044, .06, .07, BRASS)
    for i, c in enumerate(("e8e2d2", "7a756c", "a9793a")):  # three pens that did not fit
        with m.at(.02 * i - .02, .067 + .004 * i, -.02 + .02 * i, ry=4 - 5 * i):
            m.tube([(-.14, 0, 0), (.12, 0, 0), (.15, 0, 0)], [.006, .006, .001], 5, PLAIN, lin(c))
    return m


def wax_box():
    m = M(71)
    tray(m, .2, .13, .1)
    for i, c in enumerate(("b8202a", "2c5fb0", "e6b422", "2f9a56", "f0e7cf", "6b3f94", "f0e7cf")):
        m.box(-.16, .16, .03, .066, -.108 + i * .032, -.084 + i * .032, PLAIN, lin(c))
    return m


def loose_brick():
    """A bald patch in the plaster, 0.9 x 0.5 m, and the one brick that wobbles is another piece."""
    m = M(72)
    m.box(-.45, .45, -.26, .26, -.05, .004, PLAIN, lin("8f8272"))
    for j in range(5):
        for i in range(5):
            x0 = -.47 + i * .2 - (.1 if j % 2 else 0)
            a, b = max(x0 + .008, -.45), min(x0 + .192, .45)
            if b - a < .03 or (j == 2 and i == 2):
                continue
            y = -.25 + j * .1
            m.box(a, b, y + .006, y + .094, -.04, .016 + m.r.uniform(-.003, .004), PLAIN, tuple(np.array(lin("a4573e")) * m.r.uniform(.8, 1.15)))
    m.box(-.07, .122, -.05, .05, .003, .006, PLAIN, lin("1c1714"))
    return m


def desk():
    """Somebody writes here all day: 1.7 m wide, drawers on the side of the chair (+z), a board towards the visitors."""
    m = M(73)
    dark = tuple(np.array(WARM) * .62)
    m.box(-.85, .85, .775, .82, -.4, .4, PLANK, WARM)
    m.box(-.81, .81, .745, .775, -.36, .36, PLANK, dark)
    m.box(-.79, .79, .2, .745, -.33, -.305, PLANK, dark)
    for s in (-1, 1):
        x = s * .6
        m.box(x - .19, x + .19, .1, .745, -.305, .32, PLANK, WARM)
        for px in (x - .16, x + .16):
            for z in (-.27, .28):
                m.box(px - .03, px + .03, 0, .1, z - .03, z + .03, PLANK, dark)
        for j in range(3):
            y = .13 + j * .205
            m.box(x - .165, x + .165, y, y + .185, .32, .338, PLANK, tuple(np.array(WARM) * 1.15))
            with m.at(x, y + .095, .338, rx=90):
                m.lathe([(.008, 0), (.008, .012), (.017, .02), (.012, .032), (0, .034)], 8, PLAIN, BRONZE)
    m.box(-.62, -.18, .82, .823, -.16, .2, PLAIN, lin("2f5a4a"))
    with m.at(.7, .82, -.28):
        m.lathe([(.035, 0), (.04, .012), (.036, .045), (.018, .052), (.018, .062), (.012, .06), (0, .05)], 10, PLAIN, SOOT)
    m.tube([(.7, .85, -.28), (.725, .98, -.3), (.77, 1.07, -.32)], [.003, .012, .002], 5, PLAIN, PAPER)
    return m


def pieces():
    return {"basket_goose": basket_goose(), "basket_onions": basket_onions(), "basket_bread": basket_bread(), "basket_crumbs": basket_crumbs(),
            "basket_lunch": basket_lunch(), "basket_cat": basket_cat(), "seedlings": seedlings(), "file_tray": file_tray(), "ledger": ledger(), "notice": notice(),
            "seed_label": seed_label(), "snuffer": snuffer(), "alarm_bell": alarm_bell(), "alarm_bell_muffled": alarm_bell(True), "crate_m": crate_m(),
            "chalk_mark": chalk_mark(), "pen_case": pen_case(), "wax_box": wax_box(), "loose_brick": loose_brick(), "desk": desk()}
