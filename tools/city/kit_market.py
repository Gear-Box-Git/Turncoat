"""Market stalls and interior furniture."""
import numpy as np
from meshkit import *
from kit_street import WARM, fruit_pile, staves


def stall(kinds, seed):
    """2.4 x 1.2 m counter with tilted fruit trays; awning cloth is separate."""
    m = M(seed)
    for i in range(7):
        x = -1.2 + 2.4 * i / 7
        m.box(x + .004, x + 2.4 / 7 - .004, .06, .82, .52, .55, PLANK, tuple(np.array(WARM) * m.r.uniform(.75, 1.1)), skip="k")
    for s in (-1, 1):
        for i in range(3):
            z = -.55 + 1.1 * i / 3
            m.box(s * 1.18 - .015, s * 1.18 + .015, .06, .82, z + .004, z + .36, PLANK, tuple(np.array(WARM) * m.r.uniform(.75, 1.1)))
        for z in (-.5, .5):
            m.box(s * 1.16 - .05, s * 1.16 + .05, 0, .85, z - .05, z + .05, PLANK, WARM)
    m.box(-1.25, 1.25, .82, .87, -.6, .62, PLANK, WARM)
    n = len(kinds)
    for i, k in enumerate(kinds):
        w = 2.4 / n
        with m.at(-1.2 + w * (i + .5), .93, .02, rx=9):
            for a in ((-w / 2 + .02, w / 2 - .02, .5, .53), (-w / 2 + .02, w / 2 - .02, -.53, -.5)):
                m.box(a[0], a[1], -.03, .1, a[2], a[3], PLANK, WARM)
            for s in (-1, 1):
                x = s * (w / 2 - .035)
                m.box(x - .012, x + .012, -.03, .1, -.5, .5, PLANK, WARM)
            m.box(-w / 2 + .03, w / 2 - .03, -.03, 0, -.5, .5, PLANK, WARM, skip="b")
            fruit_pile(m, k, {"melon": 11, "cabbage": 13, "plum": 60}.get(k, 42), 0, 0, (w / 2 - .09, .43))
    return m


def stall_cloth(seed):
    """Counter with folded bolts of cloth that take the instance colour."""
    m = M(seed)
    m.box(-1.25, 1.25, .82, .87, -.6, .62, PLANK, WARM)
    m.box(-1.2, 1.2, .05, .82, -.5, .52, PLANK, WARM, skip="tb")
    P = (1, 1, 1, 1)
    for i in range(6):
        x = -1.0 + .4 * i
        for j in range(m.r.integers(2, 5)):
            g = m.r.uniform(.7, 1.05)
            c = (g, g, g, 1.0 if m.r.random() < .7 else 0.)
            o = m.r.uniform(-.02, .02, 2)
            m.bevbox(x - .17 + o[0], x + .17 + o[0], .87 + .075 * j, .94 + .075 * j, -.3 + o[1], .3 + o[1], LINEN, c, 1, .025)
    for i in range(4):
        with m.at(-.9 + .6 * i, 1.0, -.45, rz=90):
            m.lathe([(0, -.28), (.075, -.28), (.075, .28), (0, .28)], 10, LINEN, P)
    return m


def awning_frame():
    """Two arms and a front pole for a 1 m wide unit; scaled by the builder in X and Z."""
    m = M(5)
    for s in (-.5, .5):
        m.bar((s, -.9, .02), (s, -.38, .97), .035, .035, PLANK, WARM)
    m.tube([(-.55, -.36, 1), (.55, -.36, 1)], .028, 6, PLANK, WARM)
    m.box(-.52, .52, -.02, .05, 0, .06, PLANK, WARM)
    return m


def table_round():
    """The Purple Room table: 4.6 m across, inlaid gold leaf top, letters."""
    m = M(6)
    m.lathe([(2.25, .74), (2.32, .78), (2.32, .86), (2.25, .9), (1.95, .9)], 48, PLANK, lin("8a5436"))
    m.disc(1.96, .895, 48, LINEN, lin("e2b04c"))
    m.disc(2.25, .745, 48, PLANK, lin("5a3826"), down=True)
    m.lathe([(.9, 0), (.9, .1), (.5, .2), (.32, .4), (.4, .6), (.9, .75)], 20, PLANK, lin("6a4028"))
    for x, z, a in ((-.9, -.8, 10), (.5, -1.0, -14), (1.0, -.3, 22)):
        with m.at(x, .9, z, ry=a):
            m.box(-.2, .2, 0, .008, -.13, .13, PLAIN, lin("efe6d2"))
    return m


def letter():
    m = M(7)
    m.box(-.2, .2, 0, .012, -.13, .13, PLAIN, lin("f2ead6"))
    for s in (-1, 1):
        m.add([(s * .2, .013, -.13), (s * .2, .013, .13), (0, .014, 0)], [(0, 1, 2) if s < 0 else (1, 0, 2)], PLAIN, lin("e2d8c0"))
    m.lathe([(0, .026), (.03, .026), (.042, .018), (.044, .01)][::-1], 14, PLAIN, lin("b8202a"))
    return m


def floor_lamp():
    m = M(8)
    m.lathe([(.2, 0), (.2, .03), (.05, .07), (.025, .15), (.022, 1.7), (.05, 1.74), (.04, 1.8)], 12, BRASS)
    m.ball(.16, LAMP, n=14, y=1.93)
    return m


def chair():
    m = M(9)
    for x in (-.2, .2):
        for z in (-.2, .2):
            m.box(x - .02, x + .02, 0, 1.0 if z < 0 else .45, z - .02, z + .02, PLANK, WARM)
    m.box(-.23, .23, .43, .48, -.23, .23, PLANK, WARM, bev=.01)
    for y in (.65, .85):
        m.box(-.2, .2, y, y + .08, -.21, -.19, PLANK, WARM)
    return m


def shelf():
    m = M(10)
    for x in (-.9, .9):
        m.box(x - .025, x + .025, 0, 2.1, -.2, .2, PLANK, WARM)
    for i in range(5):
        y = .1 + .48 * i
        m.box(-.88, .88, y, y + .03, -.2, .2, PLANK, WARM)
        x = -.8
        while x < .75 and i < 4:
            w = m.r.uniform(.12, .26)
            if m.r.random() < .5:
                m.bevbox(x, x + w, y + .03, y + .03 + m.r.uniform(.12, .3), -.15, .15, LINEN, (*([m.r.uniform(.6, 1)] * 3), 1.0), 1, .02)
            else:
                with m.at(x + w / 2, y + .03, 0):
                    m.lathe([(w * .36, 0), (w * .46, .1), (w * .3, .2), (w * .32, .23)], 10, CLAY, lin("c08860"))
            x += w + .03
    return m


def jail_bars():
    """1 m wide, 2.6 m tall unit of bars."""
    m = M(11)
    for i in range(7):
        m.tube([(-.5 + (i + .5) / 7, 0, 0), (-.5 + (i + .5) / 7, 2.6, 0)], .017, 7, IRON, caps=False)
    for y in (.05, 1.3, 2.5):
        m.box(-.5, .5, y, y + .05, -.02, .02, IRON)
    return m


def cot():
    m = M(12)
    m.box(-.45, .45, .35, .42, -.95, .95, PLANK, WARM)
    for x in (-.4, .4):
        for z in (-.88, .88):
            m.box(x - .035, x + .035, 0, .36, z - .035, z + .035, PLANK, WARM)
    m.bevbox(-.42, .42, .42, .54, -.9, .9, LINEN, lin("b8a888"), 0, .04)
    m.bevbox(-.3, .3, .54, .64, -.88, -.55, LINEN, lin("cfc4ac"), 0, .04)
    return m


def wall_board():
    """2.6 x 1.7 m framed board for the laundry map."""
    m = M(13)
    m.box(-1.3, 1.3, -.85, .85, 0, .03, PLAIN, lin("efe4cc"), skip="k")
    for a in ((-1.4, 1.4, .85, .97), (-1.4, 1.4, -.97, -.85), (-1.4, -1.3, -.85, .85), (1.3, 1.4, -.85, .85)):
        m.box(*a, 0, .08, PLANK, lin("9a6a44"), bev=.012)
    return m


def jug():
    """A stoppered bottle, 0.46 m, half in wicker, sealed in red wax, with a scrap of letter tied to its neck."""
    m = M(14)
    m.lathe([(0, 0), (.13, 0), (.165, .05), (.172, .14), (.168, .2)], 16, WICKER, lin("b98d52"))
    m.lathe([(.172, .19), (.178, .2), (.178, .215), (.166, .225)], 16, ROPE, lin("8a6a3c"))
    m.lathe([(.166, .2), (.16, .25), (.13, .3), (.075, .335), (.042, .36), (.038, .41), (.05, .414), (.05, .428), (.036, .43)], 16, PLAIN, lin("1f5a43"))
    m.lathe([(.046, .4), (.055, .418), (.05, .438), (.034, .444), (.032, .462), (0, .466)], 12, PLAIN, lin("b8202a"))
    m.tube([(.036, .4, 0), (.1, .405, 0), (.135, .36, 0), (.137, .285, 0)], [.013, .015, .014, .012], 7, PLAIN, lin("1f5a43"))
    m.lathe([(.043, .362), (.05, .368), (.05, .376), (.042, .382)], 10, ROPE, lin("d8c69a"))
    with m.at(.07, .345, .1, rx=-30, ry=35, rz=8):  # the scrap, over the shoulder
        for z, f in ((.004, (0, 1, 2, 3)), (.003, (3, 2, 1, 0))):
            m.add([(-.055, -.13, z), (.05, -.12, z), (.045, 0, z), (-.05, .005, z)], [f], PLAIN, lin("f2ead6"))
        for i in range(3):
            m.box(-.035, .03 - i * .012, -.045 - i * .024, -.038 - i * .024, .005, .007, PLAIN, lin("4a3a30"), skip="k")
    return m


LEVELS = {"stall_a", "stall_b", "stall_c", "shelf"}


def pieces():
    return {"stall_a": stall(["apple", "orange", "cabbage"], 1), "stall_b": stall(["lemon", "melon", "plum"], 2),
            "stall_c": stall(["orange", "apple", "lemon"], 3), "stall_cloth": stall_cloth(4), "awning_frame": awning_frame(),
            "table_round": table_round(), "letter": letter(), "floor_lamp": floor_lamp(), "chair": chair(), "shelf": shelf(),
            "jail_bars": jail_bars(), "cot": cot(), "wall_board": wall_board(), "jug": jug()}
