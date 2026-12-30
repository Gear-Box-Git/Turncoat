"""Stereo beds that loop without a seam: weather, sea, and the air of each quarter."""
import numpy as np

import perc
from dsp import SR, TAU, Canvas, db, fade, limit, loop_filter, loop_noise, lp, lufs, n_of, rng, times, wander
from foley import bubble, creak, drop, grit, metal, put
from sfx_feet import stone
from sfx_world import gull, pigeon, wings
from voices import CAST, speak


def _bed(r, n, gain, width=.7):
    """Two loops of the same colour sharing some of their noise, for natural width."""
    a, b, c = (loop_noise(r, n, gain) for _ in range(3))
    return np.stack([a * width + c * (1 - width), b * width + c * (1 - width)], 1)


def _band(lo, hi, tilt=-3.0, order=2):
    def g(f):
        f = np.maximum(f, 1)
        return (f / 1000) ** (tilt / 6.02) / np.sqrt(1 + (lo / f) ** (2 * order)) / np.sqrt(1 + (f / hi) ** (2 * order))
    return g


def _done(x, target, ceiling=-3.0):
    return limit(x * db(target - lufs(x)), ceiling, loop=True)


def _scatter(cv, r, count, make, gain, wide=.9, send=.5):
    for _ in range(count):
        cv.add(make(r), r.uniform(0, cv.n / SR), gain * r.uniform(.35, 1), r.uniform(-wide, wide), send)


def wind_soft():
    r = rng("wind_soft")
    n = n_of(24)
    x = _bed(r, n, _band(90, 700, -4))
    x *= (1 + .45 * wander(r, n, .25, True))[:, None]
    leaves = _bed(r, n, _band(1500, 6000, -1)) * (.5 + .4 * np.clip(wander(r, n, .4, True), -1, 2))[:, None]
    return _done(x + .10 * leaves, -33)


def wind_strong():
    r = rng("wind_strong")
    n = n_of(28)
    gust = np.clip(1 + .6 * wander(r, n, .35, True) + .2 * wander(r, n, 1.6, True), .15, 3)
    x = _bed(r, n, _band(110, 900, -4)) * gust[:, None]
    x += .35 * _bed(r, n, _band(700, 4000, -3)) * (gust ** 2)[:, None]
    for f, pan in ((410, .3), (620, -.4), (880, .1)):  # lines and chimneys whistling, softly
        w = loop_noise(r, n, lambda q, f=f: np.exp(-.5 * ((q - f) / (f * .035)) ** 2)) * np.clip(gust - 1.1, 0, 2)
        x += .22 * np.stack([w * (1 - pan), w * (1 + pan)], 1)
    return _done(x, -25)


def _rain(seed, sec, drops, bright, roar):
    r = rng(seed)
    n = n_of(sec)
    x = _bed(r, n, _band(700, 9000 * bright, -1)) * (.16 * (1 + .12 * wander(r, n, .4, True)))[:, None]
    x += roar * _bed(r, n, _band(90, 500, -4))
    cv = Canvas(sec)
    cv.dry += x
    kit = [grit(r, 1500, 9000 * bright, r.uniform(1.5, 5)) for _ in range(60)] + [bubble(r, r.uniform(700, 3400), r.uniform(.01, .04), r.uniform(.2, .9)) * .6 for _ in range(60)]
    near = r.integers(0, len(kit), int(drops * sec))
    for k in near:
        cv.add(kit[k], r.uniform(0, sec), r.uniform(.05, 1) ** 2.2 * 1.5, r.uniform(-1, 1), .05)
    return cv, r


def rain():
    cv, r = _rain("rain", 26, 420, 1, .16)
    _scatter(cv, r, 90, drop, .8, send=.3)
    return _done(cv.mix("street", .5), -25)


def rain_roof():
    """The same storm from under the tiles."""
    cv, r = _rain("rain_roof", 24, 260, .5, .4)
    x = loop_filter(cv.mix("attic", 1.0), lambda f: 1 / np.sqrt(1 + (f / 1500) ** 3))
    return _done(x, -29)


def sea():
    r = rng("sea")
    sec = 36.0
    n = n_of(sec)
    t = np.arange(n) / SR
    x = .5 * _bed(r, n, _band(60, 400, -4))
    for k, (per, pan, ph) in enumerate(((9.0, -.5, 0), (12.0, .5, 3.1), (7.2, 0, 5.0))):  # periods divide the loop
        u = ((t + ph) / per) % 1.0
        e = np.where(u < .32, (u / .32) ** 2.2, np.exp(-(u - .32) * 5.5))
        w = _bed(r, n, _band(220, 2600, -2.5))
        hiss = _bed(r, n, _band(1800, 9000, -1)) * np.where(u < .3, 0, np.exp(-(u - .3) * 4) * np.minimum(1, (u - .3) * 14))[:, None]
        x += (w * e[:, None] * .55 + hiss * .20) * np.array([1 - pan * .5, 1 + pan * .5])
    cv = Canvas(sec)
    cv.dry += x
    _scatter(cv, r, 150, lambda q: bubble(q, q.uniform(180, 700), q.uniform(.04, .11), .5), .35)
    return _done(cv.mix("harbour", .6), -28)


def harbour():
    """Rigging, hulls and far gulls; the sea is a separate loop."""
    r = rng("harbour")
    cv = Canvas(34.0)
    cv.dry += .02 * _bed(r, cv.n, _band(150, 900, -4))
    _scatter(cv, r, 22, lambda q: metal(q, q.uniform(1500, 2300), .5, .3, 6, 4), .10)
    _scatter(cv, r, 9, lambda q: creak(q, q.uniform(.8, 1.5), q.uniform(14, 22), q.uniform(26, 40), .4), .22)
    _scatter(cv, r, 5, lambda q: lp(gull(q), 2600, 1), .22, send=1.2)
    _crowd(cv, r, 26, .10, 1.2)
    return _done(cv.mix("harbour", 1.0), -31)


_talk = {}


def _crowd(cv, r, count, gain, send, kinds=("talk",)):
    """Wordless conversation at a distance: many short phrases, softened by the air between."""
    who = [w for w in CAST if w.startswith("folk")]
    for _ in range(count):
        key = (who[r.integers(len(who))], kinds[r.integers(len(kinds))], int(r.integers(20, 26)))
        if key not in _talk:
            _talk[key] = lp(speak(*key, int(rng(*key).integers(4, 12))), 2600, 1)
        cv.add(_talk[key], r.uniform(0, cv.n / SR), gain * r.uniform(.3, 1), r.uniform(-1, 1), send)


def market():
    r = rng("market")
    cv = Canvas(36.0)
    cv.dry += .012 * _bed(r, cv.n, _band(200, 1500, -3))
    _crowd(cv, r, 210, .22, .8)
    _crowd(cv, r, 9, .16, 1.6, ("shout",))
    from sfx_world import basket, basket_down, coins
    _scatter(cv, r, 9, lambda q: basket(q), .25)
    _scatter(cv, r, 8, lambda q: basket_down(q), .22)
    _scatter(cv, r, 6, lambda q: coins(q), .16)
    _scatter(cv, r, 45, lambda q: stone(q, False), .22)
    _scatter(cv, r, 3, wings, .2)
    return _done(cv.mix("street", 1.0), -28)


def courts():
    r = rng("courts")
    cv = Canvas(36.0)
    cv.dry += .012 * _bed(r, cv.n, _band(120, 700, -4))
    _crowd(cv, r, 38, .16, 2.0)
    _scatter(cv, r, 7, pigeon, .13, send=1)
    _scatter(cv, r, 3, wings, .3, send=1)
    for k in range(3):  # somebody crossing the yard
        t0, pan, d = r.uniform(0, 30), r.uniform(-.8, .8), r.choice([-1, 1])
        for i in range(14):
            cv.add(stone(r, False), t0 + i * .55 + r.normal(0, .015), .30 * np.sin(np.pi * (i + 1) / 16), np.clip(pan + d * i * .06, -1, 1), 1.8)
    return _done(cv.mix("court", 1.0), -32)


def _song(kind):
    """Small birds: each kind repeats its own pattern of whistles and trills."""
    def go(r):
        y = np.zeros(n_of(2.4))
        t = 0.0
        if kind == "finch":
            for i in range(r.integers(6, 12)):
                d = r.uniform(.05, .08)
                x = times(d)
                f = np.linspace(4600, 3300, len(x)) * r.uniform(.97, 1.03)
                put(y, np.sin(TAU * np.cumsum(f) / SR) * np.hanning(len(x)), t, .3)
                t += d + .035
        elif kind == "thrush":
            for i in range(r.integers(3, 6)):
                d = r.uniform(.12, .25)
                x = times(d)
                f = r.choice([2100, 2360, 2650, 2980, 3150]) * (1 + r.uniform(-.12, .12) * np.sin(np.pi * x / d)) * (1 + .02 * np.sin(TAU * 28 * x))
                put(y, (np.sin(TAU * np.cumsum(f) / SR)) * np.sin(np.pi * x / d) ** .7, t, .35)
                t += d + r.uniform(.05, .14)
        else:
            for i in range(r.integers(4, 8)):
                x = times(.045)
                put(y, np.sin(TAU * np.cumsum(5200 + 900 * np.sin(np.pi * x / .045)) / SR) * np.hanning(len(x)), t, .2)
                t += .11
        return y
    return go


def garden():
    r = rng("garden")
    cv = Canvas(38.0)
    leaves = _bed(r, cv.n, _band(1200, 7000, -1.5))
    cv.dry += .014 * leaves * (1 + .5 * np.clip(wander(r, cv.n, .3, True), -1.5, 2))[:, None]
    for kind, c, g in (("finch", 9, .5), ("thrush", 12, .6), ("tit", 10, .5)):
        for home in r.uniform(-.9, .9, 2):  # each bird keeps to its own tree
            for _ in range(c // 2):
                cv.add(_song(kind)(r), r.uniform(0, 38), g * r.uniform(.4, 1), home, .7)
    _scatter(cv, r, 4, pigeon, .4, send=.8)
    n = cv.n
    t = np.arange(n) / SR
    cic = loop_noise(r, n, lambda f: np.exp(-.5 * ((f - 5400) / 500) ** 2)) * (.5 + .5 * np.sin(TAU * round(38 * 21.0) / 38 * t)) ** 2
    cv.add(cic * np.clip(wander(r, n, .15, True), 0, 1.5) * .010, 0, 1, .5, .3)
    _crowd(cv, r, 12, .07, 1.2)
    return _done(cv.mix("garden", 1.0), -31)


def attic():
    """The laundry: drips into vats, embers, timber settling."""
    r = rng("attic")
    cv = Canvas(30.0)
    cv.dry += .010 * _bed(r, cv.n, _band(70, 450, -4))
    for pan, per in ((-.6, 1.875), (.5, 3.0)):
        f = r.uniform(900, 1500)
        for k in range(int(30 / per)):
            cv.add(drop(r, f * r.uniform(.96, 1.04)), k * per + r.normal(0, .06), .16 * r.uniform(.5, 1), pan, .8)
    _scatter(cv, r, 220, lambda q: bubble(q, q.uniform(120, 420), q.uniform(.05, .12), .5), .10, .5)
    _scatter(cv, r, 170, lambda q: grit(q, 1200, 6000, 4), .10, .3)
    _scatter(cv, r, 5, lambda q: creak(q, q.uniform(.5, 1), 12, 30, .3), .10)
    return _done(cv.mix("attic", 1.0), -33)


def dome():
    """Under the Red Dome: a very large, very quiet room."""
    r = rng("dome")
    cv = Canvas(32.0)
    cv.dry += .03 * _bed(r, cv.n, _band(45, 260, -5))
    _crowd(cv, r, 12, .07, 3.0, ("whisper", "talk"))
    _scatter(cv, r, 9, lambda q: stone(q, False), .12, send=3)
    _scatter(cv, r, 2, lambda q: fade(perc.bell(q, 587, .4, 3)), .10, send=3)
    return _done(cv.mix("dome", 1.0), -34)


SOUNDS = {"amb/" + f.__name__: f for f in (wind_soft, wind_strong, rain, rain_roof, sea, harbour, market, courts, garden, attic, dome)}
