"""Small things at the foot of a wall and on a window sill. Origin on the wall face, +Z out."""
import numpy as np
from meshkit import *
from kit_roof import barrel

EARTH = lin("5a4632")


def weeds(seed, rank):
    """A metre of what comes up between wall and paving: grass, a few broad leaves, moss."""
    m = M(seed)
    for i in range(7 if rank else 5):
        x = m.r.uniform(-.48, .48)
        g = m.r.uniform(.6, 1.0)
        k = (9, 9, 11, 9, 5, 9, 11)[i]
        s = m.r.uniform(.16, .30) * (1.35 if rank else 1.0)
        m.card(k, s * 1.15, s, x, -.02, m.r.uniform(.01, .07), rx=m.r.uniform(8, 34), ry=m.r.uniform(-55, 55), col=(g * .8, g * .92, g * .7), bend=.03)
    for i in range(3):  # leaves lying flat against the stones
        g = m.r.uniform(.5, .8)
        s = m.r.uniform(.12, .2)
        m.card(8, s, s, m.r.uniform(-.45, .45), .045, m.r.uniform(.05, .16), rx=-82, ry=m.r.uniform(0, 360), col=(g, g * 1.15, g * .8), pivot="mid")
    return m


def pot(m, x, z, r, h, cell, size):
    with m.at(x, 0, z, ry=m.r.uniform(0, 360)):
        m.lathe([(0, .004), (r * .68, 0), (r * .94, h * .78), (r * 1.08, h * .78), (r * 1.08, h), (r * .92, h), (r * .88, h * .86), (0, h * .86)], 12, CLAY, lin("c98a66"))
        m.lathe([(r * .88, h * .87), (0, h * .92)], 8, SOIL, EARTH)
        for i in range(3):
            g = m.r.uniform(.8, 1.05)
            m.card(cell, size, size, 0, h * .72, 0, rx=m.r.uniform(-6, 12), ry=i * 60 + m.r.uniform(-14, 14), col=(g, g, g), bend=.03, tint=.8 if cell == 10 else 0.0)


def sill_pots():
    """A geranium and a pot of herbs, standing on the ledge outside the glass."""
    m = M(52)
    pot(m, -.24, .055, .078, .13, 10, .30)
    pot(m, .19, .045, .062, .10, 11, .22)
    return m


def broken_tiles(seed, tall):
    """A hole in the tiles, about 0.8 m across, that wind has filled with earth and seeds. Framed like the
    tile patches: X along the eave, -Z up the slope, Y out of the roof. The clay shows its bare inside."""
    m = M(seed)
    m.lathe([(.31, .05), (.23, .115), (.12, .15), (0, .16)], 9, SOIL, EARTH)
    for i in range(8):
        a = i * 45 + m.r.uniform(-16, 16)
        q = m.r.uniform(.24, .4)
        c = np.clip(np.array(lin("b8694a")) * m.r.uniform(.7, 1.15), 0, 1)
        with m.at(q * np.cos(np.radians(a)), m.r.uniform(.07, .12), q * np.sin(np.radians(a)), rx=m.r.uniform(-22, 22), ry=m.r.uniform(0, 360), rz=m.r.uniform(-28, 28)):
            barrel(m, 0, -m.r.uniform(.07, .15), m.r.uniform(.05, .1), .075, .068, 0, 0, tuple(c), seg=4)
    for i in range(11 if tall else 8):
        g = m.r.uniform(.7, 1.05)
        s = m.r.uniform(.32, .46) * (1.3 if tall else 1.0)
        k = (11, 5, 9, 11, 9, 11, 5)[i % 7]
        m.card(k, s, s, m.r.uniform(-.17, .17), .1, m.r.uniform(-.17, .17), rx=m.r.uniform(-14, 24), ry=i * 52 + m.r.uniform(-15, 15), col=(g, g, g * .85), bend=.04)
    return m


def ivy_hang(seed, hand):
    """Ivy that has come over the eave and hangs down a wall: 1 m wide at the top (y 0), thin at 3 m below.
    The house corner is on the side of `hand`: a mirrored copy would be lit from behind."""
    m = M(seed)
    for i in range(3):
        x = m.r.uniform(-.2, .3) * hand
        P = [(x, .1, .03)]
        for k in range(6):
            P.append((P[-1][0] + m.r.uniform(-.1, .1), P[-1][1] - m.r.uniform(.3, .5), .03))
        m.tube(P, [.014 * (1 - k / 8) for k in range(7)], 4, PLANK, lin("4b3b2c"), caps=False)
    for i in range(66):
        t = m.r.random() ** 1.35
        w = .52 * (1 - .72 * t)
        s = .36 * m.r.uniform(.6, 1.15) * (1 - .3 * t)
        g = m.r.uniform(.62, 1.05)
        m.card((0, 1)[i % 2], s, s, hand * .12 + m.r.uniform(-w, w), -t * 2.85, .05 + .13 * m.r.random() * (1 - .5 * t), rx=m.r.uniform(-32, 6), ry=m.r.uniform(-38, 38), rz=m.r.uniform(-40, 40), col=(g, g, g), bend=.05, pivot="mid")
    return m


def pieces():
    return {"broken_tiles_a": broken_tiles(53, False), "broken_tiles_b": broken_tiles(54, True), "ivy_hang_r": ivy_hang(55, 1), "ivy_hang_l": ivy_hang(56, -1),
            "weeds_a": weeds(50, False), "weeds_b": weeds(51, True), "sill_pots": sill_pots()}
