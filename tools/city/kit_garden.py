"""Plants, trellises and glasshouse bays."""
import numpy as np
from meshkit import *
from kit_street import WARM

BARK = lin("a08a72")


def limb(m, p, a, L, r, depth, tips, bend=.3):
    P, d = [np.array(p, float)], np.array(a, float)
    n = 5
    for i in range(n):
        d = d + m.r.uniform(-bend, bend, 3) * .5 + np.array([0, .06, 0])
        d /= np.linalg.norm(d)
        P.append(P[-1] + d * L / n)
    m.tube(P, [r * (1 - .55 * i / n) for i in range(n + 1)], 8 if depth > 1 else 5, PLANK, BARK, caps=False)
    if depth == 0:
        tips.append(P[-1]); tips.append(P[-3])
        return
    for k in range(3 if depth > 1 else 2):
        q = P[-1] if k < 2 else P[-2]
        b = d + m.r.uniform(-.85, .85, 3) * np.array([1, .45, 1])
        limb(m, q, b / np.linalg.norm(b), L * .66, r * .5, depth - 1, tips, bend)


def crown(m, tips, cells, size, n, centre):
    for i in range(n):
        t = tips[i % len(tips)] + m.r.normal(0, .28, 3)
        out = t - centre
        yaw = np.degrees(np.arctan2(out[0], out[2])) + m.r.uniform(-50, 50)
        g = np.clip(.62 + .16 * out[1] + m.r.uniform(-.1, .12), .45, 1.12)
        s = size * m.r.uniform(.75, 1.2)
        m.card(cells[i % len(cells)], s, s, *t, rx=m.r.uniform(-55, 25), ry=yaw, rz=m.r.uniform(0, 360), col=(g, g, g), bend=.16 * s, pivot="mid")


def tree(kind):
    m = M({"oak": 3, "olive": 5, "lemon": 8}[kind])
    tips = []
    h, r = {"oak": (2.6, .26), "olive": (1.5, .22), "lemon": (1.2, .1)}[kind]
    m.lathe([(r * 1.7, -.1), (r * 1.15, .25), (r, .6)], 9, PLANK, BARK)
    limb(m, (0, .3, 0), (0, 1, 0), h, r, 2, tips, .35)
    c = np.mean(tips, 0) - np.array([0, .4, 0])
    if kind == "oak":
        crown(m, tips, [4, 5, 5], 1.9, 86, c)
    elif kind == "olive":
        crown(m, tips, [6], 1.35, 80, c)
    else:
        crown(m, tips, [12], .95, 40, c)
    return m


def cypress():
    m = M(6)
    m.tube([(0, -.1, 0), (0, 5.8, 0)], [.13, .02], 7, PLANK, BARK, caps=False)
    n = 96
    for i in range(n):
        t = i / n
        R = .72 * np.sin(np.pi * (.12 + .86 * t) ** .75) ** .8 * (1 - t * .45)
        a = i * 2.4
        g = m.r.uniform(.7, 1.05)
        m.card(7, .95, 1.3, R * .62 * np.sin(a), .15 + 5.4 * t, R * .62 * np.cos(a), rx=m.r.uniform(-2, 14), ry=np.degrees(a) + m.r.uniform(-25, 25), col=(g, g, g), bend=.1)
    return m


def hedge():
    """1 m of clipped box hedge, 0.8 thick, 1.1 tall."""
    m = M(7)
    m.box(-.5, .5, 0, 1.02, -.32, .32, SOIL, lin("5c7a3a"))
    for s in (-1, 1):  # the ends of a run
        for j in range(4):
            m.card(8, .56, .56, s * (.52 + .02 * (j % 2)), .28 + .5 * (j // 2), -.17 + .34 * (j % 2), ry=90 * s, rz=90 * j, pivot="mid")
    for s in (0, 180):
        with m.at(0, 0, 0, ry=s):
            for i in range(3):
                for j in range(3):
                    g = m.r.uniform(.72, 1.05)
                    m.card(8, .58, .58, -.35 + .35 * i, .2 + .33 * j, .36 + m.r.uniform(0, .05), rx=m.r.uniform(-14, 14), ry=m.r.uniform(-14, 14), rz=m.r.uniform(0, 360), col=(g, g, g), pivot="mid")
    for i in range(3):
        for j in range(3):
            m.card(8, .55, .55, -.34 + .34 * i, 1.06 + m.r.uniform(-.02, .05), -.26 + .26 * j, rx=-90 + m.r.uniform(-14, 14), ry=m.r.uniform(0, 360), pivot="mid", col=(1.1, 1.1, 1.05))
    return m


def topiary():
    m = M(8)
    m.tube([(0, 0, 0), (0, .8, 0)], .04, 6, PLANK, BARK, caps=False)
    m.ball(.46, SOIL, lin("4f6d33"), n=12, y=1.15)
    for i in range(54):
        z = 1 - 2 * (i + .5) / 54
        a = i * 2.399
        q = np.sqrt(1 - z * z)
        m.card(8, .42, .42, .48 * q * np.sin(a), 1.15 + .48 * z, .48 * q * np.cos(a), rx=-np.degrees(np.arcsin(z)), ry=np.degrees(a), rz=m.r.uniform(0, 360), pivot="mid")
    return m


def wall_plant(cell, n, w, h, seed, size, stems=True):
    """Climber panel on a wall, denser at the bottom and trailing at the edges."""
    m = M(seed)
    if stems:
        for i in range(4):
            x = m.r.uniform(-w * .35, w * .35)
            P = [(x, 0, .02)]
            for k in range(6):
                P.append((P[-1][0] + m.r.uniform(-.14, .14), P[-1][1] + h / 6.2, .025))
            m.tube(P, [.022 * (1 - k / 8) for k in range(7)], 5, PLANK, BARK, caps=False)
    for i in range(n):
        t = m.r.random() ** 1.15
        x = m.r.normal(0, w * .24) * (1 - .3 * t)
        s = size * m.r.uniform(.6, 1.1) * (1 - .3 * t)
        g = m.r.uniform(.72, 1.1)
        m.card(cell[i % len(cell)], s, s, np.clip(x, -w / 2, w / 2), t * h, .05 + .13 * m.r.random(), rx=m.r.uniform(-32, 6), ry=m.r.uniform(-38, 38), rz=m.r.uniform(-40, 40), col=(g, g, g), bend=.06, pivot="mid")
    return m


def trellis():
    """2 x 3 m climbable lattice standing 12 cm off the wall."""
    m = M(10)
    for i in range(8):
        x = -1 + 2 * i / 7
        m.box(x - .022, x + .022, 0, 3, .1, .125, PAINT, (.98, .96, .88, .3), skip="b")
    for i in range(10):
        y = .15 + 2.7 * i / 9
        m.box(-1.02, 1.02, y - .022, y + .022, .125, .15, PAINT, (.98, .96, .88, .3))
    for x in (-.95, .95):
        for y in (.3, 2.7):
            m.box(x - .03, x + .03, y - .03, y + .03, -.24, .1, PLANK, WARM, skip="k")
    return m


def tuft(cell, w, h, n, seed):
    m = M(seed)
    for i in range(n):
        m.card(cell, w, h, m.r.uniform(-.1, .1), -.02, m.r.uniform(-.1, .1), rx=m.r.uniform(4, 16), ry=180 * i / n + m.r.uniform(-12, 12), bend=.03)
    return m


GH_W, GH_EAVE, GH_RIDGE = 6.0, 3.0, 5.0


def glass_bay():
    """2 m bay along Z of a 6 m wide glasshouse; brick plinth 0.6 m."""
    m = M(12)
    P = lin("e8eee6")
    hw = GH_W / 2
    for s in (-1, 1):
        m.box(s * hw - .12, s * hw + .12, 0, .6, -1, 1, BRICK, skip="bkf")
        m.box(s * hw - .16, s * hw + .16, .6, .68, -1, 1, STONE, skip="kf")
        for i in range(0, 4, 2 if m.lv == 2 else 1):
            z = -1 + .5 * i
            m.box(s * hw - .025, s * hw + .025, .68, GH_EAVE, z - .02, z + .02, PAINT, P, skip="tb")
            m.bar((s * hw, GH_EAVE, z), (0, GH_RIDGE, z), .045 if i % 2 == 0 else .025, .05, PAINT, P)
        for y in (1.45, 2.2, GH_EAVE):
            m.box(s * hw - .03, s * hw + .03, y - .025, y + .025, -1, 1, PAINT, P, skip="kf")
        for t in (.33, .66) if m.lv < 2 else ():
            x, y = s * hw * (1 - t), GH_EAVE + (GH_RIDGE - GH_EAVE) * t
            m.box(x - .02, x + .02, y - .02, y + .02, -1, 1, PAINT, P, skip="kf")
        A, B = [(s * hw, .68, -1), (s * hw, .68, 1), (s * hw, GH_EAVE, 1), (s * hw, GH_EAVE, -1)], [(s * hw, GH_EAVE, -1), (s * hw, GH_EAVE, 1), (0, GH_RIDGE, 1), (0, GH_RIDGE, -1)]
        for q in (A, B):
            uv = [(p[2], p[1]) for p in q]
            m.add(q, [(0, 1, 2, 3)], PANE, uvs=[uv], mat="glass")
    m.box(-.05, .05, GH_RIDGE - .05, GH_RIDGE + .04, -1, 1, PAINT, P, skip="kf")
    return m


def glass_end():
    """Gable end at z=0 facing +z with a 1.6 m door gap in the middle."""
    m = M(13)
    P = lin("e8eee6")
    hw = GH_W / 2
    for s in (-1, 1):
        a, b = sorted((s * .8, s * hw))
        m.box(a, b, 0, .6, -.12, .12, BRICK, skip="b")
        m.box(a, b, .6, .68, -.16, .16, STONE)
        for i in range(1, 5):
            x = s * (.8 + (hw - .8) * i / 4)
            top = GH_EAVE + (GH_RIDGE - GH_EAVE) * (1 - abs(x) / hw)
            m.box(x - .02, x + .02, .68, top, -.025, .025, PAINT, P, skip="tb")
        m.box(s * .8 - .05, s * .8 + .05, 0, 2.5, -.05, .05, PAINT, P)
        m.bar((s * hw, GH_EAVE, 0), (0, GH_RIDGE, 0), .07, .07, PAINT, P)
        V = [(s * .8, .68, 0), (s * hw, .68, 0), (s * hw, GH_EAVE, 0), (s * .8, GH_EAVE + (GH_RIDGE - GH_EAVE) * (1 - .8 / hw), 0)]
        m.add(V, [(0, 1, 2, 3)], PANE, uvs=[[(p[0], p[1]) for p in V]], mat="glass")
    m.box(-hw, hw, 2.45, 2.52, -.03, .03, PAINT, P)
    m.box(-hw, hw, GH_EAVE - .03, GH_EAVE + .03, -.03, .03, PAINT, P)
    V = [(-.8, 2.5, 0), (.8, 2.5, 0), (.8, 4.47, 0), (0, GH_RIDGE, 0), (-.8, 4.47, 0)]
    m.add(V, [(0, 1, 2, 3, 4)], PANE, uvs=[[(p[0], p[1]) for p in V]], mat="glass")
    return m


def planter():
    """2 m raised bed with herbs."""
    m = M(14)
    m.box(-1, 1, 0, .45, -.4, -.34, PLANK, WARM); m.box(-1, 1, 0, .45, .34, .4, PLANK, WARM)
    m.box(-1, -.94, 0, .45, -.34, .34, PLANK, WARM); m.box(.94, 1, 0, .45, -.34, .34, PLANK, WARM)
    m.box(-.94, .94, .3, .4, -.34, .34, SOIL, skip="blrkf")
    for i in range(12):
        c = (11, 9, 10, 14)[i % 4]
        m.card(c, .55, .6, -.8 + 1.6 * (i // 2) / 5, .38, -.15 + .3 * (i % 2), rx=m.r.uniform(-8, 8), ry=m.r.uniform(0, 180), bend=.05, tint=.0)
    return m


def pergola():
    """3 x 3 m frame, 2.6 m tall, leaves on top; walkable beams."""
    m = M(15)
    for x in (-1.4, 1.4):
        for z in (-1.4, 1.4):
            m.box(x - .08, x + .08, 0, 2.5, z - .08, z + .08, PLANK, WARM, skip="b")
        m.box(x - .07, x + .07, 2.5, 2.68, -1.7, 1.7, PLANK, WARM)
    for i in range(7):
        z = -1.5 + .5 * i
        m.box(-1.7, 1.7, 2.68, 2.8, z - .04, z + .04, PLANK, WARM)
    for i in range(34):
        x, z = m.r.uniform(-1.6, 1.6, 2)
        g = m.r.uniform(.75, 1.1)
        m.card(3, .8, .8, x, 2.8 + m.r.uniform(-.1, .12), z, rx=-90 + m.r.uniform(-30, 30), ry=m.r.uniform(0, 360), pivot="mid", col=(g, g, g))
    for i in range(12):
        s = 1 if i % 2 else -1
        m.card(3 if i % 3 else 2, .6, .8, m.r.uniform(-1.5, 1.5), 2.7, s * 1.6, ry=m.r.uniform(-30, 30), pivot="top", bend=.05)
    return m


def plate(m, P, t, layer, col=WHITE):
    """Flat cut-out in the XY plane, t thick. P runs anticlockwise; ears are clipped here."""
    P = [np.array(p, float) for p in P]
    cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    I, T = list(range(len(P))), []
    while len(I) > 3:
        for k in range(len(I)):
            i, j, l = I[k - 1], I[k], I[(k + 1) % len(I)]
            if cr(P[i], P[j], P[l]) <= 1e-9:
                continue
            if any(q not in (i, j, l) and min(cr(P[i], P[j], P[q]), cr(P[j], P[l], P[q]), cr(P[l], P[i], P[q])) >= 0 for q in I):
                continue
            T.append((i, j, l)); I.pop(k)
            break
        else:
            break
    T.append(tuple(I[:3]))
    n = len(P)
    V = [(p[0], p[1], t / 2) for p in P] + [(p[0], p[1], -t / 2) for p in P]
    m.add(V, T + [tuple(k + n for k in f[::-1]) for f in T] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)], layer, col)


def smooth_(P, k=4):
    """Closed Catmull-Rom curve through P."""
    P, out = np.array(P, float), []
    for i in range(len(P)):
        a, b, c, d = P[i - 1], P[i], P[(i + 1) % len(P)], P[(i + 2) % len(P)]
        for t in np.arange(k) / k:
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


GOOSE = [(-.62, .3), (-.42, .18), (-.16, .12), (.12, .14), (.3, .26), (.34, .42), (.32, .56), (.38, .64), (.56, .62), (.4, .74), (.27, .74), (.2, .62), (.2, .46), (.12, .38), (-.1, .42), (-.34, .4)]
FISH = [(-.6, .52), (-.5, .33), (-.6, .14), (-.36, .27), (-.1, .16), (.2, .17), (.46, .3), (.5, .34), (.44, .4), (.16, .5), (.02, .6), (-.06, .5), (-.36, .4)]


def vane(shape):
    """Weathervane 1.5 m tall: a cut brass figure over an arrow, with the four winds below."""
    m = M(16)
    m.tube([(0, 0, 0), (0, 1.0, 0)], [.03, .018], 7, IRON)
    m.lathe([(.07, 0), (.05, .05), (.03, .09)], 9, IRON)
    m.ball(.06, BRASS, n=9, y=.34); m.ball(.035, BRASS, n=8, y=.86)
    for a in (0, 90):
        with m.at(0, .55, 0, ry=a + 20):
            m.tube([(-.34, 0, 0), (.34, 0, 0)], .01, 5, IRON)
            for s in (-1, 1):
                m.ball(.026, BRASS, n=6, x=s * .35)
    with m.at(0, .82, 0, ry=35):
        m.tube([(-.62, .06, 0), (.6, .06, 0)], .012, 5, BRASS)
        plate(m, [(.56, -.03), (.8, .06), (.56, .15), (.62, .06)], .014, BRASS)
        plate(m, [(-.8, -.05), (-.56, .06), (-.8, .17), (-.7, .06)], .014, BRASS)
        plate(m, smooth_(shape), .016, BRASS)
    return m


def clover(seed=17):
    """Low patch about 1.2 m across: round leaves lying at all angles, a few white heads."""
    m = M(seed)
    for i in range(44):
        a, r = m.r.uniform(0, 2 * np.pi), .62 * np.sqrt(m.r.random())
        g = m.r.uniform(.7, 1.05)
        m.card(8, .19, .19, r * np.cos(a), .035 + .05 * (1 - r) * m.r.random(), r * np.sin(a), rx=-90 + m.r.uniform(-24, 24), ry=m.r.uniform(0, 360), col=(g * 1.2, g * 1.4, g * 1.1), pivot="mid")
    for i in range(9):
        a, r = m.r.uniform(0, 2 * np.pi), .5 * np.sqrt(m.r.random())
        x, z = r * np.cos(a), r * np.sin(a)
        m.ball(.022, LINEN, lin("efe6da"), n=6, x=x, y=.13, z=z)
        m.tube([(x, 0, z), (x, .12, z)], .004, 3, SOIL, lin("6d8a3c"), caps=False)
    return m


def litter():
    """Fallen leaves over about 3 m, thicker towards the middle."""
    m = M(18)
    for i in range(26):
        a, r = m.r.uniform(0, 2 * np.pi), 1.5 * m.r.random() ** .7
        g = m.r.uniform(.65, 1.1)
        m.card(15, .5, .5, r * np.cos(a), .015 + .02 * m.r.random(), r * np.sin(a), rx=-90 + m.r.uniform(-9, 9), ry=m.r.uniform(0, 360), col=(g, g, g), pivot="mid")
    return m


def tall_grass():
    """1 m of uncut grass for the foot of a wall, leaning out from it (+z)."""
    m = M(19)
    for i in range(9):
        g = m.r.uniform(.7, 1.1)
        m.card(9 if i % 4 else 14, .5, m.r.uniform(.35, .75), -.5 + i / 8, -.02, m.r.uniform(-.02, .16), rx=m.r.uniform(4, 26), ry=m.r.uniform(-50, 50), col=(g * .72, g * .92, g * .7), bend=.06)
    return m


LEVELS = {"tree_oak", "tree_olive", "tree_lemon", "cypress", "topiary", "glass_bay", "glass_end", "pergola"}


def hive():
    """Box hive on legs, its lid a little askew; the painted boxes take the instance colour."""
    m = M(20)
    for x in (-.2, .2):
        for z in (-.18, .18):
            m.box(x - .025, x + .025, 0, .3, z - .025, z + .025, PLANK, WARM)
    m.box(-.3, .3, .28, .33, -.27, .36, PLANK, WARM)
    for i, w in enumerate((.25, .25, .23)):
        m.box(-w, w, .33 + .21 * i, .53 + .21 * i, -w * .9, w * .9, PAINT, (.95, .95, .95, .85), bev=.008)
        m.box(-.06, .06, .43 + .21 * i, .46 + .21 * i, w * .9, w * .9 + .02, PLANK, lin("6d5a4a"))
    m.box(-.1, .1, .34, .36, .225, .24, SOIL, lin("201810"))
    with m.at(0, .95, 0, rz=2.5):
        m.box(-.29, .29, 0, .05, -.27, .27, BRASS, lin("c8c4b8"), bev=.01)
    return m


def pieces():
    return {"tree_oak": tree("oak"), "tree_olive": tree("olive"), "tree_lemon": tree("lemon"), "cypress": cypress(), "hedge": hedge(),
            "topiary": topiary(), "ivy_a": wall_plant([0, 1], 46, 1.7, 3.1, 21, .5), "ivy_b": wall_plant([1, 0, 2], 30, 1.3, 2.6, 22, .46),
            "vine_a": wall_plant([3], 34, 2.2, 3.0, 23, .55), "trellis": trellis(), "grass": tuft(9, .5, .42, 3, 24), "lavender": tuft(14, .6, .62, 3, 25),
            "fern": tuft(11, .7, .66, 4, 26), "glass_bay": glass_bay(), "glass_end": glass_end(), "planter": planter(), "pergola": pergola(),
            "vane_goose": vane(GOOSE), "vane_fish": vane(FISH), "clover": clover(), "litter": litter(), "hive": hive(), "tall_grass": tall_grass()}
