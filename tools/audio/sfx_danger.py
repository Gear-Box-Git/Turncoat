"""Warnings that have to be understood by ear alone: eyes on the coat, a bucket coming up, a gust
on its way. Mono, placed by the game, each on the thing that makes it."""
import numpy as np

import strings as st
from dsp import SR, TAU, bp, hz, n_of, noise, rng, wander
from foley import bubble, fabric, level, looped, many, metal, put, splash, sweep_noise, thump


def stare_loop():
    """Somebody stares: two wet glass rims a hair apart, so the air between them trembles. The
    game raises pitch and loudness as they grow surer."""
    r = rng("stare")

    def make(sec):
        n = n_of(sec)
        y = np.zeros(n)
        for m, off, g in ((74, 0, 1), (74, 5.5, .8), (81, 2, .35), (86, -3, .18)):
            f = float(hz(m)) + off
            y += g * np.sin(TAU * np.cumsum(f * (1 + .0012 * wander(r, n, 3))) / SR + r.uniform(0, TAU))
        rub = bp(noise(r, n, -1), 900, 4200, 1)
        return y * (1 + .25 * wander(r, n, 2)) + .5 * rub
    return level(looped(4.0, make, .5), -11)[: n_of(4.0)]


def warden_look(r):
    """A warden's eyes find the coat: helmet brass ticks as the head turns, a low string asks."""
    y = np.zeros(n_of(1.0))
    put(y, metal(r, r.uniform(900, 990), .3, .13, 7, 6), 0, .35)
    put(y, metal(r, r.uniform(1050, 1150), .2, .08, 6, 6), .09, .22)
    for i, m in enumerate((62, 68)):
        put(y, st.pluck("oud_mute", m, .3, .9, i)[: n_of(.7)], .12 + i * .13, 3.2)
    return y


def bucket_raise(r):
    """0.4 s until the water leaves: the bail bites, the pail comes up and the water climbs in it."""
    y = np.zeros(n_of(.62))
    put(y, metal(r, r.uniform(560, 640), .35, .16, 9, 7), 0, .7)
    put(y, metal(r, r.uniform(700, 790), .2, .09, 7, 7), .11, .4)
    for i in range(6):
        put(y, bubble(r, 260 + 85 * i + r.uniform(-20, 20), .07, .5), .06 + i * .055, .55)
    put(y, splash(r, .22, .8, .7), .16, .5)
    put(y, sweep_noise(r, .42, [250, 1300], [900, 4800], [0, .3, 1, 0], .8), .02, .7)
    return y


def gust(r):
    """1.4 s of coming, then 2.4 s of blowing: a rising whistle in the rigging says when."""
    y = np.zeros(n_of(4.3))
    n = len(y)
    t = np.arange(n) / SR
    come = np.interp(t, [0, 1.4, 1.7, 3.2, 3.8, 4.3], [.04, .5, 1, .85, .3, 0])
    body = bp(noise(r, n, -3), 90, 700, 1) * come * (1 + .3 * wander(r, n, 2.5))
    y += body / np.abs(body).max()
    tone = np.interp(t, [0, 1.4, 3.6, 4.3], [420, 1050, 900, 500]) * (1 + .03 * wander(r, n, 2))
    whistle = np.sin(TAU * np.cumsum(tone) / SR) * (1 + .5 * wander(r, n, 9)) + .5 * np.sin(TAU * np.cumsum(tone * 1.5) / SR)
    y += .16 * whistle * np.interp(t, [0, .3, 1.4, 3.4, 4.3], [0, .5, 1, .7, 0])
    put(y, fabric(r, 1.1, [0, .3, 1], 1.3, 6), .3, .35)
    put(y, thump(r, 75, .25, .3), 1.4, .7)
    put(y, fabric(r, 2.2, [1, .7, .9, .5, 0], 1.4, 11), 1.4, .8)
    return y


SOUNDS = {
    "sfx/stare_loop": stare_loop, **many("sfx/warden_look", 3, warden_look, -9),
    **many("sfx/bucket_raise", 3, bucket_raise, -14), **many("sfx/gust", 2, gust, -15),
}
