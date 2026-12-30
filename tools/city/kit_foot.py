"""Small things at the foot of a wall and on a window sill. Origin on the wall face, +Z out."""
import numpy as np
from meshkit import *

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


def pieces():
    return {"weeds_a": weeds(50, False), "weeds_b": weeds(51, True), "sill_pots": sill_pots()}
