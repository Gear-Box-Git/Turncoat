"""Market stalls and interior furniture."""
import numpy as np
from meshkit import *
from kit_street import FRUIT, WARM, fruit_pile, staves


def stall(kinds, seed, far=False):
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
            if far:
                far_pile(m, k, (w / 2 - .06, .48))
            else:
                fruit_pile(m, k, 1 if k == "cabbage" else 2, 0, box=(w / 2 - .05, .49))
    return m


def far_pile(m, kind, box):
    """The same fruit from across the street: few, low and round enough."""
    r, _, sq, cols = FRUIT[kind]
    d = max(r * 2.3, .13)
    for x in np.arange(-box[0] + d / 2, box[0], d):
        for z in np.arange(-box[1] + d / 2, box[1], d):
            c = np.array(lin(cols[1])) * m.r.uniform(.6, 1.0)
            m.ball(d * .56, PLAIN, tuple(c), n=6, sq=.8, x=x, y=max(r * .6, .02) + m.r.uniform(0, .04), z=z)


def folded(m, x, y, z, w, d, h, col, seed):
    """A length of cloth folded over and over: round at the front, loose edges behind."""
    k = max(2, round(h / .017))
    t = h / k
    prof = []
    for i in range(k):  # the front, one soft roll for each fold
        for a in (-60, 0, 60):
            prof.append((d / 2 - .012 + .013 * np.cos(np.radians(a)), t * (i + .5) + t * .5 * np.sin(np.radians(a))))
    prof += [(d * .25, h + .004), (-d * .2, h + .003)]
    for i in reversed(range(k)):  # the back, where the edges do not quite meet
        s = .01 * np.sin(seed + i * 2.3)
        prof += [(-d / 2 + s, t * (i + .92)), (-d / 2 + s, t * (i + .12)), (-d / 2 + .014, t * i)]
    n, S = len(prof), 5
    P = np.array(prof)
    V, C = [], []
    for s in range(S + 1):
        u = s / S - .5
        for q, (pz, py) in enumerate(P):
            soft = .006 * np.sin(seed * 3 + u * 5 + pz * 9) * py / h
            V.append((x + u * w + .004 * np.sin(q * 2.1 + seed), y + max(py + soft - .006 * (abs(u) > .45) * py / h, 0), z + pz + .006 * np.sin(seed + u * 4)))
            C.append(1.0)
    L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    F, U = [], []
    for s in range(S):
        for q in range(n - 1):
            F.append((s * n + q, (s + 1) * n + q, (s + 1) * n + q + 1, s * n + q + 1))
            U.append([(w * s / S, L[q]), (w * (s + 1) / S, L[q]), (w * (s + 1) / S, L[q + 1]), (w * s / S, L[q + 1])])
    m.add(V, F, LINEN, col, uvs=U, smooth=True)
    for s, e in ((0, 1), (S, -1)):  # the ends: a strip for each fold, dark in between
        for i in range(k):
            y0, y1 = y + t * (i + .1), y + t * (i + .9)
            X = x + (s / S - .5) * w + e * -.001
            q = [(X, y0, z - d / 2 + .01), (X, y0, z + d / 2 - .012), (X, y1, z + d / 2 - .012), (X, y1, z - d / 2 + .01)]
            m.quad(q if e > 0 else q[::-1], LINEN, tuple(np.array(col[:3]) * .82) + (col[3],))
        X = x + (s / S - .5) * w + e * .004
        q = [(X, y, z - d / 2 + .01), (X, y, z + d / 2 - .012), (X, y + h, z + d / 2 - .012), (X, y + h, z - d / 2 + .01)]
        m.quad(q if e > 0 else q[::-1], LINEN, tuple(np.array(col[:3]) * .3) + (col[3],))


def stall_cloth(seed, far=False):
    """Counter with folded lengths and rolled bolts of cloth that take the instance colour."""
    m = M(seed)
    m.box(-1.25, 1.25, .82, .87, -.6, .62, PLANK, WARM)
    m.box(-1.2, 1.2, .05, .82, -.5, .52, PLANK, WARM, skip="tb")
    for i in range(6):
        x = -1.0 + .4 * i
        y = .87
        for j in range(m.r.integers(3, 6)):
            g = m.r.uniform(.7, 1.05)
            c = (g, g * .985, g * .95, 1.0 if m.r.random() < .7 else 0.)
            w, h = .33 * m.r.uniform(.9, 1.03), m.r.uniform(.04, .075)
            ox, oz = m.r.uniform(-.014, .014, 2)
            if far:
                m.box(x - w / 2, x + w / 2, y, y + h, -.24, .3, LINEN, c, c[3], skip="b")
            else:
                folded(m, x + ox, y, .03 + oz, w, .54 * m.r.uniform(.94, 1.03), h, c, m.r.uniform(0, 6))
            y += h + .002
    for i in range(4):
        g = m.r.uniform(.75, 1.05)
        c = (g, g, g, 1.0 if i != 2 else 0.)
        with m.at(-.9 + .6 * i, .945, -.43, rz=90):
            if far:
                m.lathe([(0, -.28), (.075, -.28), (.075, .28), (0, .28)], 8, LINEN, c)
                continue
            m.lathe([(.077, -.26), (.074, -.1), (.076, .1), (.073, .26)], 16, LINEN, c)
            m.tube([(0, -.3, 0), (0, .3, 0)], .016, 7, PLANK, WARM)
            for e in (-1, 1):  # the end of the roll, turn on turn
                for q in range(5):
                    a, b = .016 + .012 * q, .016 + .012 * (q + 1)
                    ring = [(b, e * .258), (a + .003, e * .262), (a, e * .25)]
                    m.lathe(ring if e > 0 else ring[::-1], 16, LINEN, tuple(np.array(c[:3]) * .85) + (c[3],))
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
            "stall_c": stall(["orange", "apple", "lemon"], 3), "stall_cloth": stall_cloth(4),
            "stall_far_a": stall(["apple", "orange", "cabbage"], 1, True), "stall_far_b": stall(["lemon", "melon", "plum"], 2, True),
            "stall_far_c": stall(["orange", "apple", "lemon"], 3, True), "stall_far_cloth": stall_cloth(4, True), "awning_frame": awning_frame(),
            "table_round": table_round(), "letter": letter(), "floor_lamp": floor_lamp(), "chair": chair(), "shelf": shelf(),
            "jail_bars": jail_bars(), "cot": cot(), "wall_board": wall_board(), "jug": jug()}
