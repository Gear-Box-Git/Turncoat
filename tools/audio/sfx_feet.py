"""Footsteps: leather soles on eight surfaces, walking and running, five of each, and landings."""
import numpy as np

from dsp import bp, decay, hp, lp, modes, n_of, noise
from foley import bubble, clay, fabric, grains, grit, many, metal, put, splash, thump


def _shoe(r, run, soft=.5, body=.5):
    """The sole itself: heel, then the ball of the foot, closer together when running."""
    y = np.zeros(n_of(.38))
    gap = r.uniform(.025, .04) if run else r.uniform(.075, .10)
    for t, g, f in ((0, 1.0, 95), (gap, .7 if not run else 1.05, 120)):
        put(y, thump(r, f * r.uniform(.93, 1.07), .07 if not run else .09, .25), t, g * body)
        n = n_of(.02)
        put(y, bp(noise(r, n), 500, 2600 * (1.2 - soft), 1) * decay(n, .012), t, g * 1.1 * (1 - soft))
    return y, gap


def _scuff(r, sec, lo, hi, count, size=.5):
    return grains(r, sec, count, lambda q, u: grit(q, lo, hi, 2.5, size) * np.sin(np.pi * min(1, u + .1)))


def stone(r, run):
    y, g = _shoe(r, run, .1, .16)
    put(y, _scuff(r, .09, 2200, 8000, 45), .005, .5)
    for t in (0, g):
        put(y, modes([1150 * r.uniform(.9, 1.1), 1900, 2900], [.5, .3, .2], [.018, .014, .01], .05, r), t, .3)
    return y


def tile(r, run):
    y, g = _shoe(r, run, .3, .16)
    for t in (.002, g):
        put(y, clay(r, r.uniform(620, 860), .2, .06), t, r.uniform(.45, .75))
    for _ in range(r.integers(1, 4)):  # neighbours rattle in their bed
        put(y, clay(r, r.uniform(900, 1500), .12, .03), r.uniform(.04, .15), r.uniform(.06, .2))
    put(y, _scuff(r, .08, 2600, 7000, 18), .01, .4)
    return y


def wood(r, run):
    y, g = _shoe(r, run, .15, .2)
    f = r.uniform(125, 160)
    for t in (0, g):
        put(y, modes([f, f * 1.9, f * 3.1, f * 4.6, f * 6.9], [.7, .8, .7, .5, .3], [.10, .08, .07, .05, .04], .2, r), t, .30)
    if r.random() < .35:
        from foley import creak
        put(y, creak(r, .14, 60, 95), .05, .10)
    return y


def cloth(r, run):
    y = np.zeros(n_of(.38))
    put(y, thump(r, r.uniform(75, 90), .14, .08), 0, .9)
    put(y, fabric(r, .22, [0, 1, .5, .2, 0], 1.3), 0, .7)
    return y


def earth(r, run):
    y, g = _shoe(r, run, .85)
    put(y, lp(noise(r, n_of(.09)), 700, 1) * decay(n_of(.09), .08), 0, .8)
    put(y, _scuff(r, .13, 900, 4200, 60, .7), .004, .55)
    return y


def metal_(r, run):
    y, g = _shoe(r, run, .2, .16)
    f = r.uniform(210, 260)
    for t in (0, g):
        put(y, metal(r, f, .45, .22, 14, 14), t, .8)
    put(y, metal(r, f * 5.3, .1, .03, 6, 4), r.uniform(.05, .11), .15)
    return y


def grass(r, run):
    y, g = _shoe(r, run, .95)
    sw = grains(r, .16 if run else .22, 130, lambda q, u: hp(grit(q, 2800, 9500, 4), 1800) * np.sin(np.pi * u) ** .6)
    n = n_of(.24)
    air = bp(noise(r, n), 2600, 8500, 1) * np.sin(np.linspace(0, np.pi, n)) ** 2
    put(y, sw, 0, .8)
    put(y, air, 0, .22)
    return y * .8


def water(r, run):
    y = np.zeros(n_of(.7))
    put(y, thump(r, 80, .1, .1), 0, .6)
    put(y, splash(r, .38 if run else .28, .8, .9), 0, 1.0 if run else .7)
    for _ in range(4):
        put(y, bubble(r, r.uniform(280, 800), .06, .5), r.uniform(.02, .3), .25)
    return y


SURFACES = dict(stone=stone, tile=tile, wood=wood, cloth=cloth, earth=earth, metal=metal_, grass=grass, water=water)
SOUNDS = {}
for _n, _f in SURFACES.items():
    SOUNDS.update(many(f"sfx/step_{_n}_walk", 5, lambda r, f=_f: f(r, False), -25))
    SOUNDS.update(many(f"sfx/step_{_n}_run", 5, lambda r, f=_f: f(r, True), -20))


def _land(r, f):
    y = np.zeros(n_of(.9))
    put(y, thump(r, 58, .22, .35), 0, 1.3)
    put(y, f(r, True), 0, 1.0)
    put(y, f(r, True), r.uniform(.03, .05), .8)
    put(y, fabric(r, .4, [.3, 1, .4, .15, 0], 1.2), .02, .8)
    return y


for _n, _f in SURFACES.items():
    SOUNDS.update(many(f"sfx/land_{_n}", 3, lambda r, f=_f: _land(r, f), -16))
