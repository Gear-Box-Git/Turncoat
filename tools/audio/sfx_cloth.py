"""Cloth, rope, dye and awnings: the sounds the coat and the washing lines make."""
import numpy as np

from dsp import SR, TAU, bp, decay, hp, lp, modes, n_of, noise, rng, times, wander
from foley import bubble, creak, drop, fabric, grains, grit, level, looped, many, put, splash, sweep_noise, thump


def whoosh(r):
    return fabric(r, r.uniform(.38, .5), [0, .3, 1, .5, .15, 0], 1.1)


def wet_slap(r):
    """Running through a soaked sheet: flat smack, water thrown off, heavy folds closing behind."""
    y = np.zeros(n_of(1.1))
    n = n_of(.12)
    put(y, lp(noise(r, n), 1500, 1) * decay(n, .07), 0, 1.5)
    put(y, bp(noise(r, n), 700, 5200, 1) * decay(n, .03), .002, 1.1)
    put(y, thump(r, 85, .16, .3), 0, .8)
    put(y, splash(r, .55, .7, .9), .015, .8)
    put(y, fabric(r, .6, [.5, 1, .5, .3, .1, 0], 1.7, 0, 1), .05, .9)
    return y


def soak(r):
    """Dye climbing the cloth: small bubbles gathering, then settling."""
    y = np.zeros(n_of(1.5))
    put(y, grains(r, 1.1, 75, lambda q, u: bubble(q, q.uniform(300, 1100) * (1 + .7 * u), q.uniform(.02, .07), .5) * np.sin(np.pi * u) * q.uniform(.1, .6)), 0, .8)
    put(y, sweep_noise(r, 1.1, [200, 500, 900], [900, 2200, 3000], [0, .7, 1, .4, 0], .8, -3), 0, .5)
    return y


def dry_flap(r):
    y = np.zeros(n_of(.7))
    put(y, fabric(r, .45, [0, 1, .4, .5, .15, 0], .8, 7), 0, 1)
    n = n_of(.03)
    put(y, bp(noise(r, n), 900, 5000, 1) * decay(n, .025), .07, .6)
    return y


def sheet_wind(r):
    return fabric(r, r.uniform(.9, 1.2), [0, .6, 1, .5, .8, .3, 0], 1.3, 4.5)


def rope(r):
    return creak(r, r.uniform(.55, .85), r.uniform(28, 40), r.uniform(60, 85), .9)


def swing(r):
    y = np.zeros(n_of(1.1))
    put(y, creak(r, .5, 45, 90, .7), 0, .5)
    put(y, sweep_noise(r, .95, [150, 420, 200], [900, 2800, 1000], [0, .3, 1, .4, 0], .8, -3), .08, 1.0)
    put(y, fabric(r, .8, [0, .5, 1, .4, 0], 1.0, 9), .12, .5)
    return y


def line_cut(r):
    """Knife through a taut line: snick, twang, whip of the loose end."""
    y = np.zeros(n_of(.9))
    n = n_of(.05)
    put(y, sweep_noise(r, .07, [2500, 4200], [7000, 11000], [0, 1, .4], 1), 0, .8)
    put(y, modes([3200, 5100, 7400], [1, .6, .4], [.05, .04, .03], .1, r), .03, .10)
    f = r.uniform(150, 175)
    put(y, modes([f, f * 2.02, f * 3.05, f * 4.1], [1, .7, .4, .25], [.28, .2, .14, .1], .5, r, .35, .05), .05, .40)
    put(y, sweep_noise(r, .28, [500, 1800], [3500, 7500], [0, .4, 1, 0], 1), .09, .7)
    put(y, hp(noise(r, n), 1500) * decay(n, .02), .34, .5)
    return y


def sheet_fall(r):
    y = np.zeros(n_of(1.7))
    put(y, fabric(r, .8, [0, .4, .8, 1, .6], 1.5, 5), 0, .9)
    put(y, thump(r, 60, .25, .15), .74, 1.0)
    put(y, fabric(r, .55, [1, .6, .25, .1, 0], 1.6), .74, 1.1)
    return y


def boing(r):
    """Canvas trampoline: a taut skin note that dips and recovers, frame ringing under it."""
    t = times(.75)
    f = r.uniform(98, 112)
    ph = TAU * np.cumsum(f * (1 - .28 * np.exp(-t / .05) + .22 * np.exp(-((t - .16) / .07) ** 2) + .03 * np.sin(TAU * 9 * t) * np.exp(-t / .2))) / SR
    y = (np.sin(ph) + .45 * np.sin(2 * ph + .5) + .2 * np.sin(3 * ph)) * np.exp(-t / .16) * np.minimum(1, t / .004)
    out = np.zeros(n_of(1.0))
    put(out, y, 0, .55)
    put(out, thump(r, 75, .15, .3), 0, .7)
    put(out, fabric(r, .5, [.3, 1, .5, .2, 0], 1.2, 11), .03, .8)
    put(out, creak(r, .3, 70, 130), .15, .15)
    return out


def tear(r):
    """Threads parting faster and faster, then the canvas gives."""
    y = np.zeros(n_of(1.25))
    put(y, grains(r, .7, 330, lambda q, u: grit(q, 1100 + 900 * u, 6500, 3.5) * (.4 + .9 * u), lambda u: u ** .65), 0, .9)
    put(y, sweep_noise(r, .72, [700, 1500], [3800, 7000], [0, .5, .8, 1, 0], .8), 0, .35)
    put(y, fabric(r, .5, [1, .6, .3, .1, 0], 1.3, 6), .66, 1.0)
    put(y, thump(r, 70, .2, .2), .66, .6)
    return y


def drip(r):
    return drop(r)


def banner_loop():
    r = rng("banner")

    def make(sec):
        n = n_of(sec)
        y = bp(noise(r, n, -3), 260, 3600, 1) * (1 + .3 * wander(r, n, 5))
        y += .5 * bp(noise(r, n), 1800, 6000, 1) * (.3 + .3 * np.abs(wander(r, n, 11)))
        fl = np.maximum(0, np.sin(TAU * np.cumsum(11 * (1 + .15 * wander(r, n, 2))) / SR)) ** 4
        return y * (.75 + .6 * fl)
    return level(looped(3.0, make, .5), -20)[: n_of(3.0)]


def coat_loop():
    """Coat tails streaming at a sprint."""
    r = rng("coat")

    def make(sec):
        n = n_of(sec)
        fl = np.maximum(0, np.sin(TAU * np.cumsum(6.5 * (1 + .2 * wander(r, n, 2))) / SR)) ** 3
        y = bp(noise(r, n, -3), 180, 2400, 1) * (.4 + 1.2 * fl)
        return y + .4 * lp(noise(r, n), 300, 1)
    return level(looped(4.0, make, .5), -26)[: n_of(4.0)]


SOUNDS = {
    **many("sfx/cloth_whoosh", 5, whoosh, -21), **many("sfx/wet_slap", 4, wet_slap, -14), **many("sfx/soak", 3, soak, -23),
    **many("sfx/dry_flap", 4, dry_flap, -20), **many("sfx/sheet_wind", 4, sheet_wind, -26), **many("sfx/drip", 8, drip, -27),
    **many("sfx/rope_creak", 4, rope, -25), **many("sfx/swing", 3, swing, -19), **many("sfx/line_cut", 3, line_cut, -16),
    **many("sfx/sheet_fall", 3, sheet_fall, -17), **many("sfx/awning_boing", 3, boing, -15), **many("sfx/awning_tear", 2, tear, -16),
    "sfx/banner_slide_loop": banner_loop, "sfx/coat_loop": coat_loop,
}
