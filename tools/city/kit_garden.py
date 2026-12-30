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
    m.box(-.5, .5, 0, 1.02, -.32, .32, SOIL, lin("5c7a3a"), skip="lr")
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
        m.box(x - .022, x + .022, 0, 3, .1, .125, PAINT, (.95, .95, .95, .75), skip="b")
    for i in range(10):
        y = .15 + 2.7 * i / 9
        m.box(-1.02, 1.02, y - .022, y + .022, .125, .15, PAINT, (.95, .95, .95, .75))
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
        for i in range(4):
            z = -1 + .5 * i
            m.box(s * hw - .025, s * hw + .025, .68, GH_EAVE, z - .02, z + .02, PAINT, P, skip="tb")
            m.bar((s * hw, GH_EAVE, z), (0, GH_RIDGE, z), .045 if i % 2 == 0 else .025, .05, PAINT, P)
        for y in (1.45, 2.2, GH_EAVE):
            m.box(s * hw - .03, s * hw + .03, y - .025, y + .025, -1, 1, PAINT, P, skip="kf")
        for t in (.33, .66):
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


def pieces():
    return {"tree_oak": tree("oak"), "tree_olive": tree("olive"), "tree_lemon": tree("lemon"), "cypress": cypress(), "hedge": hedge(),
            "topiary": topiary(), "ivy_a": wall_plant([0, 1], 46, 1.7, 3.1, 21, .5), "ivy_b": wall_plant([1, 0, 2], 30, 1.3, 2.6, 22, .46),
            "vine_a": wall_plant([3], 34, 2.2, 3.0, 23, .55), "trellis": trellis(), "grass": tuft(9, .5, .42, 3, 24), "lavender": tuft(14, .6, .62, 3, 25),
            "fern": tuft(11, .7, .66, 4, 26), "glass_bay": glass_bay(), "glass_end": glass_end(), "planter": planter(), "pergola": pergola()}
