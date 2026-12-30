"""Hand percussion from membrane and metal modes plus skin noise. Every call varies."""
import numpy as np

from dsp import SR, bp, decay, fade, hp, lp, modes, n_of, noise, times

MEMBRANE = np.array([1.0, 1.594, 2.136, 2.296, 2.653, 2.918, 3.156, 3.501, 3.600, 4.060, 4.60, 5.13])


def drum(r, f, sec, ring, tight, slap, centre, vel=1.0, bend=0.10):
    """centre 1 = middle of the skin (deep), 0 = rim (bright)."""
    v = 0.4 + 0.6 * vel
    a = np.where(np.arange(12) == 0, centre * 1.0 + 0.12, (1 - centre * 0.8) * 0.75 / (1 + np.arange(12) * tight))
    a = a * r.uniform(0.75, 1.25, 12)
    d = ring / (1 + 0.55 * np.arange(12)) * r.uniform(0.85, 1.15, 12)
    y = modes(f * MEMBRANE * r.normal(1, 0.004, 12), a, d, sec, r, bend * v, 0.022)
    n = len(y)
    s = noise(r, n)
    y += slap * v * (bp(s, 900, 5200, 1) * decay(n, 0.045) + 0.5 * lp(s, 700, 1) * decay(n, 0.03))
    return fade(y, 0.0004, sec * 0.3) * vel


def doum(r, v=1.0, f=88):
    return drum(r, f * r.normal(1, .008), .55, .42, .9, .10, .95, v, .16) * .62


def tek(r, v=1.0, f=88):
    y = drum(r, f * 3.9 * r.normal(1, .012), .22, .16, .25, .42, .1, v, .02) * .40
    n = len(y)
    return y + bp(noise(r, n), 2800, 7800, 1) * decay(n, .035) * .16 * v


def ka(r, v=1.0, f=88):
    return lp(tek(r, v, f * .9), 4200, 1) * .75


def slap(r, v=1.0, f=88):
    y = drum(r, f * 2.6, .16, .07, .3, .9, .1, v, .02) * .34
    return y + hp(noise(r, len(y)), 1800) * decay(len(y), .05) * .10 * v


def frame(r, v=1.0, f=72, centre=.85):
    """Big frame drum; snares of gut buzz against the skin."""
    y = drum(r, f * r.normal(1, .01), .9, .75, .8, .10, centre, v, .10) * .6
    buzz = hp(noise(r, len(y)), 1200, 1) * np.maximum(0, np.sin(2 * np.pi * f * times(.9)[: len(y)])) ** 3 * decay(len(y), .28)
    return y + buzz * .030 * v


def davul(r, v=1.0, f=54):
    y = drum(r, f * r.normal(1, .01), 1.0, .85, 1.1, .16, 1.0, v, .22) * .85
    return y + modes([f * 6.3, f * 9.1], [.06, .04], [.05, .04], 1.0, r)[: len(y)] * v


def switch(r, v=1.0):
    n = n_of(.12)
    y = bp(noise(r, n), 1600, 6000, 1) * decay(n, .03) + modes([310, 520, 980], [.5, .4, .2], [.05, .04, .03], .12, r)
    return fade(y, .0003) * .22 * v


def finger(r, v=1.0, f=185):
    return drum(r, f * r.normal(1, .015), .3, .24, .6, .16, .6, v, .05) * .42


def jingle(r, v=1.0, sec=.22):
    """A handful of small brass discs meeting a few times."""
    n = n_of(sec)
    y = np.zeros(n)
    for _ in range(r.integers(3, 6)):
        i = int(r.uniform(0, .022) * SR)
        f = r.uniform(4200, 11500, 9)
        m = modes(f, r.uniform(.3, 1, 9), r.uniform(.04, .20, 9), sec, r)
        y[i:] += m[: n - i] * r.uniform(.3, 1)
    return fade(y, .0005, .04) * .038 * v


def shaker(r, v=1.0, sec=.09):
    n = n_of(sec)
    grains = (r.random(n) < .03) * r.standard_normal(n)
    e = np.sin(np.linspace(0, np.pi, n)) ** 1.6
    return bp(grains + noise(r, n) * .05, 4200, 11000, 1) * e * .75 * v


def clap(r, v=1.0):
    n = n_of(.25)
    y = np.zeros(n)
    for _ in range(4):
        i = int(abs(r.normal(.008, .006)) * SR)
        m = n - i
        y[i:] += bp(noise(r, m), r.uniform(700, 1000), r.uniform(2200, 3400), 1) * decay(m, r.uniform(.04, .08))
    return fade(y, .0005) * .22 * v


def block(r, v=1.0, f=780):
    return modes([f, f * 2.42, f * 3.9], [1, .4, .15], [.07, .04, .02], .14, r) * .22 * v


def bell(r, f, v=1.0, sec=3.0, bright=1.0):
    """Small struck bell: hum, prime, tierce, quint, nominal and upper partials, each a beating pair."""
    p = np.array([.5, 1, 1.19, 1.5, 2.0, 2.51, 2.67, 3.01, 4.1, 5.43])
    a = np.array([.45, .7, .5, .22, .9, .35, .3, .3, .2, .12]) * bright ** np.arange(10)
    d = sec * np.array([1.2, .8, .6, .5, .5, .3, .28, .25, .16, .1])
    y = modes(f * p, a, d, sec, r) + modes(f * p * 1.0016, a * .7, d, sec, r)
    return fade(y, .0008, sec * .3) * .10 * v


def glass(r, f, v=1.0, sec=2.5):
    y = modes([f, f * 2.76, f * 5.4, f * 1.003], [1, .22, .06, .5], [sec, sec * .4, .15, sec * .9], sec, r)
    return fade(lp(y, 5000), .012, sec * .4) * .12 * v


PLAY = {"D": doum, "T": tek, "k": ka, "S": slap, "F": frame, "V": davul, "w": switch, "f": finger,
        "j": jingle, "s": shaker, "c": clap, "b": block}
