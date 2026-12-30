"""Moves: jumps, rolls, hands, climbing, wind past the ears."""
import numpy as np

from dsp import bp, decay, hp, lp, n_of, noise, rng, wander
from foley import fabric, grains, grit, level, looped, many, put, sweep_noise, thump


def _pat(r, bright=.5):
    """A palm or fingers meeting plaster."""
    n = n_of(.06)
    return lp(noise(r, n), 900 + 2200 * bright, 1) * decay(n, .03) + .4 * thump(r, 140, .05, .2)[:n]


def jump(r):
    y = np.zeros(n_of(.6))
    put(y, thump(r, 90, .08, .4), 0, .7)
    put(y, grains(r, .07, 40, lambda q, u: grit(q, 1800, 7000, 2.5)), 0, .5)
    put(y, fabric(r, .42, [0, 1, .6, .25, 0], .9), .02, 1)
    return y


def roll(r):
    y = np.zeros(n_of(1.1))
    for t, g, f in ((0, .9, 75), (.12, .8, 90), (.27, 1, 65), (.46, .7, 95)):
        put(y, thump(r, f * r.uniform(.95, 1.05), .12, .15), t + r.uniform(0, .015), g)
    put(y, fabric(r, .75, [.4, 1, .7, .9, .5, .1, 0], 1.2, 5), 0, 1)
    put(y, grains(r, .6, 90, lambda q, u: grit(q, 1200, 5500, 3)), .02, .35)
    return y


def vault(r):
    y = np.zeros(n_of(.7))
    put(y, _pat(r, .5), 0, 1.2)
    put(y, _pat(r, .3), r.uniform(.02, .04), .8)
    put(y, fabric(r, .45, [0, .8, 1, .3, 0], 1), .04, 1)
    return y


def grab(r):
    y = np.zeros(n_of(.45))
    for i in range(2):
        put(y, _pat(r, .7), i * r.uniform(.025, .05), 1)
    put(y, grains(r, .12, 45, lambda q, u: grit(q, 1500, 6500, 3) * (1 - u)), .02, .6)
    put(y, fabric(r, .25, [.5, 1, .3, 0], 1), .02, .5)
    return y


def mantle(r):
    y = np.zeros(n_of(.95))
    put(y, _pat(r, .5), 0, .9)
    put(y, sweep_noise(r, .5, [300, 600], [2200, 3600], [0, .7, 1, .5, 0], .7), .06, .6)
    put(y, grains(r, .45, 80, lambda q, u: grit(q, 1300, 5500, 3)), .08, .45)
    put(y, fabric(r, .5, [0, .6, 1, .3, 0], 1.1), .15, .8)
    put(y, thump(r, 85, .09, .3), .55, .8)
    return y


def climb(r):
    y = np.zeros(n_of(.4))
    put(y, _pat(r, .4), 0, 1)
    put(y, grains(r, .15, 40, lambda q, u: grit(q, 1200, 5000, 3)), .03, .5)
    return y


def scrape(r):
    """Shoes slipping on tile before a drop."""
    y = np.zeros(n_of(.6))
    put(y, grains(r, .4, 170, lambda q, u: grit(q, 1400, 6500, 3.5) * np.sin(np.pi * u)), 0, 1)
    put(y, sweep_noise(r, .42, [700, 500], [4200, 2600], [0, 1, .6, 0], .8), 0, .5)
    return y


def slide_loop():
    r = rng("slide")

    def make(sec):
        n = n_of(sec)
        g = grains(r, sec, 260 * sec, lambda q, u: grit(q, 1300, 6000, 3.5))[:n]
        return g + .35 * bp(noise(r, n, -2), 350, 2600, 1) * (1 + .3 * wander(r, n, 8))
    return level(looped(2.5, make, .5), -21)[: n_of(2.5)]


def air_loop():
    """Rushing air, used for sprints and falls; the runtime raises pitch and level with speed."""
    r = rng("air")

    def make(sec):
        n = n_of(sec)
        return bp(noise(r, n, -3), 180, 1500, 1) * (1 + .28 * wander(r, n, 1.5)) + .25 * hp(noise(r, n, -3), 1500, 1) * (1 + .4 * wander(r, n, 3))
    return level(looped(5.0, make, 1.0), -25)[: n_of(5.0)]


SOUNDS = {
    **many("sfx/jump", 5, jump, -20), **many("sfx/roll", 3, roll, -18), **many("sfx/vault", 4, vault, -19), **many("sfx/grab", 5, grab, -19),
    **many("sfx/mantle", 3, mantle, -20), **many("sfx/climb", 5, climb, -23), **many("sfx/scrape", 3, scrape, -21),
    "sfx/slide_loop": slide_loop, "sfx/air_loop": air_loop,
}
