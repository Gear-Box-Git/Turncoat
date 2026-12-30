"""Small life and handiwork: water that lands apart from its bucket, a rolling helmet, bees, a
galley, a broom, washing being folded. Mono, placed by the game."""
import numpy as np

from dsp import SR, TAU, bp, decay, fade, hp, lp, modes, n_of, noise, rng, wander
from foley import drop, fabric, grains, grit, level, looped, many, metal, put, splash, sweep_noise, thump
from sfx_cloth import wet_slap


def bucket_throw(r):
    """The pail swings, its handle clanks and the water leaves. Where it lands is another sound."""
    y = np.zeros(n_of(.9))
    put(y, metal(r, r.uniform(480, 560), .5, .22, 9, 7), .02, .45)
    put(y, sweep_noise(r, .42, [300, 700], [1500, 4200], [0, .4, 1, .3, 0], .7), .06, .9)
    put(y, splash(r, .3, 1.0, .8), .2, .35)
    put(y, metal(r, r.uniform(500, 580), .3, .12, 7, 6), .5, .2)
    return y


def _patter(r, y, first, last, count, gain):
    for _ in range(count):
        t = first + (last - first) * r.beta(1.1, 2.4)
        put(y, drop(r), t, r.uniform(.1, 1) * gain * (1 - .6 * (t - first) / (last - first)))


def bucket_land(r):
    """On stone: a flat smack, a sheet running out, then the drops that were thrown highest."""
    y = np.zeros(n_of(1.9))
    put(y, lp(noise(r, n_of(.14)), 1100, 1) * decay(n_of(.14), .1), 0, 1.2)
    put(y, splash(r, .8, 1.3, 1), 0, 1.4)
    _patter(r, y, .25, 1.6, 16, .4)
    return y


def bucket_hit(r):
    """On a coat: heavier and duller, no stone in it, and it goes on running off."""
    y = np.zeros(n_of(1.7))
    put(y, wet_slap(r), 0, .8)
    put(y, thump(r, 85, .14, .35), 0, .9)
    put(y, splash(r, .55, 1.1, .7), .02, .9)
    _patter(r, y, .3, 1.5, 11, .35)
    return y


def helmet_clank(r):
    """Thin brass on stone: a short bright ring over a tin knock. No two bounces alike."""
    y = np.zeros(n_of(.8))
    f = r.uniform(690, 760)
    p = np.array([1, 1.52, 2.24, 2.87, 3.76, 5.1, 6.4])
    ring = modes(f * p * r.normal(1, .006, 7), np.array([.7, 1, .8, .7, .5, .3, .2]) * r.uniform(.4, 1.2, 7), np.array([.42, .36, .3, .22, .16, .1, .07]), .75, r)
    put(y, ring, .002, .3)
    put(y, hp(noise(r, n_of(.012)), 1800, 1) * decay(n_of(.012), .008), 0, .5)
    put(y, thump(r, 190, .05, .4), 0, .5)
    return y


def helmet_roll_loop():
    """The brim going round on the stones: uneven, once a turn, with the shell humming."""
    r = rng("helmet_roll")

    def make(sec):
        n = n_of(sec)
        turn = np.maximum(0, np.sin(TAU * np.cumsum(1.9 * (1 + .1 * wander(r, n, 1))) / SR)) ** 2
        y = .5 * bp(noise(r, n, -2), 380, 2600, 1) * (.3 + .9 * turn)
        y += .8 * grains(r, sec, 26 * sec, lambda q, u: modes(np.array([720, 1100, 1630, 2080]) * q.uniform(.97, 1.03), q.uniform(.2, 1, 4), [.09, .08, .06, .04], .12, q) * q.uniform(.05, .3))[:n]
        return y
    return level(looped(4.0, make, .5), -24)[: n_of(4.0)]


def bee_loop():
    """Seven or so round a hive, each with its own pitch, near and gone again."""
    r = rng("bees")

    def make(sec):
        n = n_of(sec)
        y = np.zeros(n)
        for _ in range(7):
            f = r.uniform(185, 255) * (1 + .035 * wander(r, n, 1.2) + .012 * wander(r, n, 9))
            ph = TAU * np.cumsum(f) / SR
            near = np.clip(.35 + .5 * wander(r, n, .7), .02, 1.6) ** 1.5
            y += near * sum(np.sin(k * ph + r.uniform(0, TAU)) * a for k, a in ((1, .5), (2, 1), (3, .6), (4, .45), (5, .25), (7, .12)))
        return y * (1 + .1 * wander(r, n, 30))
    return level(looped(8.0, make, 1.0), -27, window=.5)[: n_of(8.0)]


def galley_loop():
    """A ship's stove heard through its flue: a low fire, fat in a pan, a lid that will not sit still."""
    r = rng("galley")

    def make(sec):
        n = n_of(sec)
        y = .3 * lp(noise(r, n, -3), 420, 1) * (1 + .4 * wander(r, n, 4))
        y += .10 * bp(noise(r, n), 2600, 7500, 1) * (.5 + .5 * np.abs(wander(r, n, 2)))
        y += .7 * grains(r, sec, 16 * sec, lambda q, u: grit(q, 1500, 7000, 4) * q.uniform(.1, 1) ** 2)[:n]
        y += .25 * grains(r, sec, 1.6 * sec, lambda q, u: metal(q, q.uniform(820, 900), .2, .08, 6, 5) * q.uniform(.2, 1))[:n]
        return y
    return level(looped(11.0, make, 1.0), -27)[: n_of(11.0)]


def sweep(r):
    """One stroke of a twig broom over stone."""
    d = r.uniform(.42, .52)
    y = np.zeros(n_of(.7))
    put(y, sweep_noise(r, d, [900, 1500, 1100], [5200, 7500, 4500], [0, .5, 1, .6, 0], .8, -1), 0, .6)
    put(y, grains(r, d * .9, 150, lambda q, u: grit(q, 1600, 7500, 2.5) * np.sin(np.pi * u) ** .7), .02, .9)
    return y


def fold(r):
    """Damp linen shaken out: one snap, then the cloth settling."""
    y = np.zeros(n_of(.9))
    put(y, fabric(r, .3, [0, .5, 1, .4], .9, 9), 0, .5)
    put(y, lp(noise(r, n_of(.025)), 3400, 1) * decay(n_of(.025), .016), .2, 1.0)
    put(y, fabric(r, .5, [.8, .5, .2, 0], 1.2), .21, .5)
    return y


def pat(r):
    """Cloth laid down and smoothed with the flat of the hand."""
    y = np.zeros(n_of(.6))
    put(y, thump(r, 120, .06, .15), 0, .6)
    put(y, fabric(r, .4, [.5, 1, .5, .1, 0], 1.1), .02, .5)
    return y


SOUNDS = {
    **many("sfx/bucket_throw", 3, bucket_throw, -18), **many("sfx/bucket_land", 3, bucket_land, -15), **many("sfx/bucket_hit", 3, bucket_hit, -14),
    **many("sfx/helmet_clank", 5, helmet_clank, -17), "sfx/helmet_roll_loop": helmet_roll_loop, "sfx/bee_loop": bee_loop,
    "sfx/galley_loop": galley_loop, **many("sfx/sweep", 5, sweep, -25), **many("sfx/fold", 3, fold, -23), **many("sfx/pat", 3, pat, -26),
}
