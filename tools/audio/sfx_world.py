"""Things in the city: pots, tiles, letters, coins, buckets, bells, gulls, doors, cranes."""
import numpy as np

import perc
from dsp import SR, TAU, bp, decay, fade, lp, modes, n_of, noise, rng, times, wander
from foley import bubble, clay, creak, drop, fabric, grains, grit, level, looped, many, metal, put, splash, sweep_noise, thump


def tile_clatter(r):
    """A loose tile skids down the roof and over the edge of its neighbours."""
    y = np.zeros(n_of(1.6))
    t, step = 0.0, r.uniform(.11, .14)
    while t < 1.0:
        put(y, clay(r, r.uniform(700, 1500), .18, .05), t, r.uniform(.4, 1) * (1 - .4 * t))
        t += step * r.uniform(.5, 1.3)
        step *= .93
    put(y, grains(r, .9, 120, lambda q, u: grit(q, 1800, 7000, 3)), 0, .4)
    return y


def pot_break(r):
    y = np.zeros(n_of(1.5))
    put(y, thump(r, 95, .12, .4), 0, 1)
    put(y, clay(r, r.uniform(420, 520), .3, .09), 0, 1.4)
    for _ in range(16):
        u = r.random() ** 1.7 * .75
        put(y, clay(r, r.uniform(900, 3200), .16, .045, False), .01 + u, r.uniform(.2, .9) * (1 - u))
    put(y, grains(r, .8, 160, lambda q, u: lp(grit(q, 900, 5000, 4), 4000, 1) * (1 - u), lambda u: u ** 1.5), .02, .6)  # soil
    return y


def bow_rustle(r):
    y = np.zeros(n_of(1.0))
    put(y, fabric(r, .4, [0, .8, 1, .4, 0], 1.1), 0, .9)
    put(y, creak(r, .25, 40, 70), .15, .12)
    put(y, fabric(r, .35, [0, .7, .8, .3, 0], 1.0), .5, .7)
    return y


def _paper(r, sec, env):
    n = n_of(sec)
    y = sweep_noise(r, sec, [1200, 1800], [6500, 9000], env, .8, -1) * .4
    return y + grains(r, sec, 130 * sec, lambda q, u: grit(q, 2200, 9500, 2.2) * np.interp(u, np.linspace(0, 1, len(env)), env))[:n]


def letter(r):
    y = np.zeros(n_of(.8))
    put(y, _paper(r, .3, [0, 1, .5, .2, 0]), 0, 1)
    put(y, _paper(r, .22, [.2, 1, .3, 0]), .3, .7)
    put(y, lp(noise(r, n_of(.03)), 1800, 1) * decay(n_of(.03), .02), .31, .5)
    return y


def seal(r):
    """Wax cracking, then the fold springing open."""
    y = np.zeros(n_of(.9))
    put(y, modes([1450, 2300, 3700], [1, .8, .5], [.02, .015, .01], .06, r), .02, .5)
    put(y, grains(r, .06, 14, lambda q, u: grit(q, 1800, 7000, 3)), .02, 1.2)
    put(y, _paper(r, .4, [0, .4, 1, .5, 0]), .14, .9)
    return y


def seal_press(r):
    y = np.zeros(n_of(.6))
    put(y, thump(r, 110, .09, .25), 0, 1)
    put(y, creak(r, .12, 60, 40), .02, .12)
    put(y, metal(r, 1900, .4, .25, 7, 4), .24, .35)
    return y


def coin(r, f=None):
    f = f or r.uniform(3100, 4600)
    p = np.array([1, 1.47, 2.09, 2.56, 3.1])
    y = modes(f * p, [1, .8, .6, .4, .2], [.28, .2, .14, .1, .06], .35, r)
    return fade(y, .0003, .1) * .25


def coins(r):
    y = np.zeros(n_of(1.0))
    t = 0.0
    for i in range(r.integers(5, 8)):
        put(y, coin(r), t, r.uniform(.4, 1))
        t += r.uniform(.03, .11)
    put(y, lp(noise(r, n_of(.06)), 900, 1) * decay(n_of(.06), .05), 0, .4)
    return y


def basket(r):
    y = np.zeros(n_of(.7))
    put(y, creak(r, .35, 50, 95), .03, .5)
    put(y, grains(r, .3, 45, lambda q, u: grit(q, 1500, 5500, 4)), 0, .5)
    put(y, thump(r, 130, .08, .2), .3, .5)
    return y


def basket_down(r):
    y = np.zeros(n_of(.6))
    put(y, thump(r, 105, .12, .35), 0, 1)
    put(y, creak(r, .2, 90, 50), .01, .3)
    put(y, grains(r, .2, 40, lambda q, u: grit(q, 1300, 5000, 4) * (1 - u)), 0, .6)
    return y


def bucket(r):
    """Pail swings, handle clanks, water leaves and lands."""
    y = np.zeros(n_of(1.9))
    put(y, metal(r, r.uniform(480, 560), .5, .22, 9, 7), .02, .45)
    put(y, sweep_noise(r, .4, [300, 700], [1500, 4200], [0, .4, 1, .3], .7), .08, .7)
    put(y, splash(r, .95, 1.3, 1), .42, 1.4)
    put(y, lp(noise(r, n_of(.16)), 900, 1) * decay(n_of(.16), .12), .42, 1.1)
    for _ in range(9):
        put(y, drop(r), r.uniform(.8, 1.6), r.uniform(.1, .4))
    return y


def big_splash(r):
    y = np.zeros(n_of(2.4))
    put(y, thump(r, 48, .35, .3), 0, 1.4)
    put(y, splash(r, 1.5, 1.8, .9), 0, 1.6)
    put(y, grains(r, 1.4, 150, lambda q, u: bubble(q, q.uniform(140, 700), q.uniform(.04, .12), .5) * (1 - u) * q.uniform(.1, .6)), .1, .8)
    return y


def gull(r):
    """Three to six falling cries; a harsh voiced source with moving pitch and two resonances."""
    y = np.zeros(n_of(3.0))
    t, n = 0.0, r.integers(3, 7)
    base = r.uniform(900, 1150)
    for i in range(n):
        d = r.uniform(.28, .42) * (1.25 if i == 0 else 1 - .06 * i)
        x = times(d)
        u = x / d
        f = base * (1.02 - .04 * i) * (1 + .28 * np.sin(np.pi * np.minimum(1, u * 1.5)) - .22 * u)
        ph = TAU * np.cumsum(f * (1 + .012 * np.sin(TAU * 38 * x))) / SR
        c = sum(np.sin(k * ph) * a for k, a in ((1, .5), (2, 1), (3, .7), (4, .35), (5, .15)))
        c = c * (1 + .35 * np.sin(TAU * 76 * x)) + .25 * bp(noise(r, len(x)), 1800, 4500, 1)
        put(y, fade(lp(c, 5200, 1) * np.sin(np.pi * u ** .8) ** .8, .01, .05), t, .3 * (1 - .07 * i))
        t += d + r.uniform(.04, .1)
    return y


def pigeon(r):
    y = np.zeros(n_of(1.7))
    t = 0.0
    for d, f in ((.22, 300), (.5, 340), (.35, 285)):
        x = times(d * r.uniform(.9, 1.1))
        u = np.linspace(0, 1, len(x))
        ph = TAU * np.cumsum(f * (1 + .12 * np.sin(np.pi * u))) / SR
        put(y, (np.sin(ph) + .2 * np.sin(2 * ph)) * (.6 + .4 * np.sin(TAU * 24 * x)) * np.sin(np.pi * u) ** .8, t, .4)
        t += d + .06
    return y


def wings(r):
    y = np.zeros(n_of(1.2))
    t, g = 0, 1.0
    while t < .9:
        put(y, lp(bp(noise(r, n_of(.05)), 300, 3200, 1), 3500) * np.hanning(n_of(.05)), t, g)
        t += r.uniform(.062, .078)
        g *= .92
    return y


def courts_bell(r):
    return perc.bell(r, 392, 1, 4.5, .9)


def noon_bell(r):
    """The dome's great bell; the finale begins on it."""
    y = perc.bell(r, 146.8, 1, 9, 1.2) + .5 * perc.bell(r, 73.4, 1, 9, .8)
    put(y, thump(r, 60, .2, .3), 0, .25)
    return y


def glasshouse(r):
    """Pane struck: thin ring, putty rattle."""
    y = np.zeros(n_of(1.2))
    put(y, modes(np.array([820, 1530, 2380, 3350, 4700, 6100]) * r.uniform(.94, 1.06), [1, .8, .7, .5, .3, .2], [.3, .25, .18, .12, .08, .05], .6, r), 0, .4)
    for _ in range(5):
        put(y, modes([r.uniform(1800, 3000), 4100], [1, .5], [.05, .03], .08, r), r.uniform(.03, .3), r.uniform(.05, .2))
    return y


def crane(r):
    y = np.zeros(n_of(2.6))
    put(y, creak(r, 2.2, 18, 36, .6), 0, 1)
    put(y, creak(r, 1.6, 11, 22, .3), .4, .8)
    for k in range(12):  # ratchet
        put(y, metal(r, r.uniform(620, 700), .12, .05, 6, 5), .1 + k * .17 + r.uniform(0, .02), .22)
    return y


def door_open(r):
    y = np.zeros(n_of(1.2))
    put(y, metal(r, 900, .15, .05, 7, 5), 0, .5)
    put(y, modes([240, 520, 810], [1, .6, .4], [.06, .05, .04], .1, r), .01, .4)
    put(y, creak(r, .8, 24, 52, .4), .12, .5)
    return y


def door_close(r):
    y = np.zeros(n_of(1.0))
    put(y, creak(r, .25, 50, 30, .4), 0, .3)
    put(y, thump(r, 72, .25, .4), .25, 1.3)
    put(y, modes([155, 310, 480, 720], [1, .7, .5, .3], [.14, .1, .07, .05], .3, r), .25, .5)
    put(y, metal(r, 850, .15, .05, 7, 5), .29, .4)
    return y


def shutter(r):
    y = np.zeros(n_of(.7))
    put(y, creak(r, .2, 60, 90, .4), 0, .3)
    for t in (.2, .27):
        put(y, modes([320, 610, 990, 1500], [1, .8, .5, .3], [.05, .04, .03, .02], .12, r), t, .6)
    return y


def dyes_loop():
    """Vats simmering."""
    r = rng("dyes")

    def make(sec):
        y = grains(r, sec, 34 * sec, lambda q, u: bubble(q, q.uniform(110, 420), q.uniform(.05, .14), q.uniform(.3, .9)) * q.uniform(.1, 1) ** 1.5)
        y += .4 * grains(r, sec, 60 * sec, lambda q, u: bubble(q, q.uniform(500, 1400), .03, .6) * q.uniform(.05, .5))
        return y[: n_of(sec)] + .03 * bp(noise(r, n_of(sec), -3), 150, 2000, 1)
    return level(looped(12.0, make, 1.0), -25)[: n_of(12.0)]


def fountain_loop():
    r = rng("fountain")

    def make(sec):
        n = n_of(sec)
        y = grains(r, sec, 190 * sec, lambda q, u: bubble(q, q.uniform(500, 2600), q.uniform(.012, .05), q.uniform(.2, .8)) * q.uniform(.05, 1) ** 2)[:n]
        return y + .16 * bp(noise(r, n, -1), 700, 7000, 1) * (1 + .15 * wander(r, n, 4))
    return level(looped(9.0, make, 1.0), -25)[: n_of(9.0)]


def fire_loop():
    r = rng("fire")

    def make(sec):
        n = n_of(sec)
        y = .25 * lp(noise(r, n, -3), 500, 1) * (1 + .4 * wander(r, n, 5))
        return y + .8 * grains(r, sec, 13 * sec, lambda q, u: grit(q, 1200, 7000, 4) * q.uniform(.1, 1) ** 2)[:n]
    return level(looped(8.0, make, 1.0), -27)[: n_of(8.0)]


SOUNDS = {
    **many("sfx/tile_clatter", 4, tile_clatter, -18), **many("sfx/pot_break", 3, pot_break, -15), **many("sfx/bow_rustle", 2, bow_rustle, -25),
    **many("sfx/letter", 3, letter, -21), **many("sfx/seal", 2, seal, -20), **many("sfx/seal_press", 2, seal_press, -20),
    **many("sfx/coins", 4, coins, -22), **many("sfx/basket", 3, basket, -23), **many("sfx/basket_down", 3, basket_down, -20),
    **many("sfx/bucket_throw", 3, bucket, -15), **many("sfx/splash", 3, big_splash, -15), **many("sfx/gull", 6, gull, -24),
    **many("sfx/pigeon", 3, pigeon, -28), **many("sfx/wings", 3, wings, -24), **many("sfx/courts_bell", 2, courts_bell, -20),
    **many("sfx/noon_bell", 1, noon_bell, -16), **many("sfx/glasshouse", 3, glasshouse, -20), **many("sfx/crane", 2, crane, -23),
    **many("sfx/door_open", 2, door_open, -21), **many("sfx/door_close", 2, door_close, -18), **many("sfx/shutter", 3, shutter, -20),
    "sfx/dyes_loop": dyes_loop, "sfx/fountain_loop": fountain_loop, "sfx/fire_loop": fire_loop,
}
