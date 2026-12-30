"""What only one job or another needs: a lamp put out, a flag run up, a goose, a crane about to
move, paper on the wind, rain heard from a doorway, a crowd stepping aside."""
import numpy as np

from dsp import SR, TAU, bp, decay, fade, hp, lp, modes, n_of, noise, rng, wander
from foley import bubble, creak, drop, fabric, grains, grit, level, looped, many, metal, put, sweep_noise, thump


def lamp_out(r):
    """The little door squeaks, a cap goes over the flame, the wick hisses, the door clicks to."""
    y = np.zeros(n_of(1.25))
    put(y, creak(r, .16, 420, 640, .4), 0, .12)
    put(y, metal(r, r.uniform(1300, 1500), .3, .12, 7, 6), .2, .55)
    put(y, thump(r, 230, .05, .3), .2, .4)
    put(y, sweep_noise(r, .5, [2600, 1500], [9000, 5000], [0, 1, .35, .12, 0], .6), .22, .7)
    put(y, metal(r, r.uniform(1700, 1900), .2, .07, 6, 6), .84, .4)
    return y


def flag_hoist(r):
    """A halyard run hand over hand through a dry block, the stop, and the cloth cracks open."""
    y = np.zeros(n_of(3.6))
    for k in range(5):
        t = k * .3 + r.uniform(0, .04)
        put(y, creak(r, .2, 300 + 20 * k, 420 + 20 * k, .5), t, .16)
        put(y, sweep_noise(r, .22, [500, 900], [3000, 4200], [0, 1, .5, 0], .8), t, .55)
    put(y, metal(r, 820, .3, .12, 7, 6), 1.55, .35)
    for t, g in ((1.72, 1.0), (2.02, .7), (2.26, .8), (2.6, .5), (2.85, .55)):
        put(y, lp(noise(r, n_of(.03)), 2800, 1) * decay(n_of(.03), .02), t, 1.2 * g)
        put(y, thump(r, 120, .08, .2), t, .5 * g)
    put(y, fabric(r, 1.8, [.4, 1, .8, .9, .4, 0], 1.3, 11), 1.65, .7)
    return y


def goose_honk(r):
    """Two notes through a reed, the second lower and longer. He means it."""
    y = np.zeros(n_of(.95))
    t0 = 0.0
    for k in range(int(r.integers(2, 4))):
        sec = r.uniform(.14, .2) if k == 0 else r.uniform(.2, .3)
        n = n_of(sec)
        u = np.linspace(0, 1, n)
        f0 = r.uniform(440, 480) * (1 if k == 0 else .84)
        f = f0 * np.interp(u, [0, .15, .7, 1], [.72, 1.06, 1, .8]) * (1 + .03 * wander(r, n, 40))
        ph = TAU * np.cumsum(f) / SR
        reed = sum(np.sin(h * ph) / h ** .35 for h in range(1, 13))
        mouth = 1.3 * bp(reed, 850, 1350, 1) + .8 * bp(reed, 2100, 3000, 1) + .3 * lp(reed, 700, 1)
        mouth *= 1 + .35 * np.sin(TAU * 58 * u * sec)
        put(y, mouth * np.interp(u, [0, .08, .7, 1], [0, 1, .8, 0]), t0, .5)
        t0 += sec + r.uniform(.03, .07)
    return y


def crane_ready(r):
    """1.3 s before the load moves: somebody lets the pawl rattle over the wheel."""
    y = np.zeros(n_of(1.5))
    for k in range(11):
        t = k * .105
        put(y, thump(r, 170 + 4 * k, .07, .5), t, .4)
        put(y, metal(r, r.uniform(640, 720), .28, .13, 7, 6), t, .8)
        put(y, metal(r, r.uniform(1650, 1800), .2, .09, 6, 6), t + .012, .7)
    put(y, creak(r, .4, 60, 95, .8), 1.0, .35)
    return y


def paper_loop():
    """A letter over the roofs: it flutters, snaps flat and flutters again."""
    r = rng("paper_flight")

    def make(sec):
        n = n_of(sec)
        rate = np.cumsum(17 * (1 + .35 * wander(r, n, 2))) / SR
        beat = np.maximum(0, np.sin(TAU * rate)) ** 5
        y = hp(noise(r, n, -1), 1100, 1) * beat * (.7 + .4 * wander(r, n, 3))
        return y + .5 * grains(r, sec, 60 * sec, lambda q, u: grit(q, 2200, 8500, 2.5))[:n]
    return level(looped(3.0, make, .4), -17)[: n_of(3.0)]


def rain_eaves_loop():
    """From under a porch: the rain is out there, and the edge of the boards drips close by."""
    r = rng("rain_eaves")

    def make(sec):
        n = n_of(sec)
        y = .5 * lp(noise(r, n, -3), 1500, 1) / 3
        y += .35 * grains(r, sec, 70 * sec, lambda q, u: thump(q, q.uniform(240, 520), .03, .3) * q.uniform(.05, .4))[:n]
        return y + 1.3 * grains(r, sec, 5 * sec, lambda q, u: drop(q) * q.uniform(.2, 1))[:n]
    return level(looped(6.0, make, .8), -24, window=.5)[: n_of(6.0)]


def part_loop():
    """People shuffling up: soles, skirts, a basket held out of the way."""
    r = rng("part")

    def make(sec):
        n = n_of(sec)
        y = grains(r, sec, 11 * sec, lambda q, u: thump(q, q.uniform(100, 170), .06, .2) * q.uniform(.2, .8))[:n]
        y += .8 * grains(r, sec, 9 * sec, lambda q, u: sweep_noise(q, .16, [700, 1000], [3000, 4500], [0, 1, .4, 0], .8) * q.uniform(.3, 1))[:n]
        return y + .6 * grains(r, sec, 3 * sec, lambda q, u: fabric(q, .5, [0, 1, .7, 0], 1.1, 5))[:n]
    return level(looped(4.0, make, .5), -20, window=.3)[: n_of(4.0)]


def lid(r):
    """A crate is opened a hand's breadth and let down again."""
    y = np.zeros(n_of(.95))
    put(y, creak(r, .32, 130, 210, .6), 0, .5)
    put(y, thump(r, 150, .08, .4), .52, 1.0)
    put(y, modes([310, 520, 870], [1, .6, .3], [.07, .05, .03], .15, r), .52, .4)
    put(y, thump(r, 170, .05, .4), .61, .35)
    return y


def slosh(r):
    """Something half full is shaken by the ear."""
    y = np.zeros(n_of(.9))
    for k in range(3):
        put(y, sweep_noise(r, .2, [300, 600], [1500, 2600], [0, 1, .3, 0], .8), k * .23, .6)
        for i in range(3):
            put(y, bubble(r, r.uniform(320, 620), .06, .4), k * .23 + r.uniform(.02, .14), .4)
    return y


SOUNDS = {
    **many("sfx/lamp_out", 2, lamp_out, -20), "sfx/flag_hoist": lambda: level(flag_hoist(rng("flag_hoist")), -13),
    **many("sfx/goose_honk", 4, goose_honk, -13), **many("sfx/crane_ready", 2, crane_ready, -8), "sfx/paper_loop": paper_loop,
    "amb/rain_eaves": rain_eaves_loop, "sfx/part_loop": part_loop,
    **many("sfx/lid", 2, lid, -15), **many("sfx/slosh", 2, slosh, -16),
}
