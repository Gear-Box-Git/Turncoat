"""Building blocks for effects: grains, bubbles, cloth, impacts, friction, and levelling."""
import numpy as np
from scipy import signal

from dsp import SR, TAU, bp, db, decay, fade, hp, k_weight, limit, lp, modes, n_of, noise, times, wander


def level(x, target=-18.0, ceiling=-1.5, window=0.05):
    """Set how loud the loudest 50 ms feels, then keep peaks in check. Trims silence at the end."""
    x = np.asarray(x, float)
    m = x if x.ndim == 1 else x.mean(axis=1)
    m = np.pad(m, (0, n_of(window)))
    e = np.convolve(k_weight(m) ** 2, np.ones(n_of(window)) / n_of(window), "valid") if len(m) < 2 ** 16 else \
        signal.fftconvolve(k_weight(m) ** 2, np.ones(n_of(window)) / n_of(window), "valid")
    x = limit(x * db(target - 10 * np.log10(e.max() + 1e-12)), ceiling, hold=0.002, release=0.03)
    a = np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1)
    last = np.nonzero(a > a.max() * 0.002)[0][-1]
    return fade(x[: min(len(x), last + 600)], 0.0005, 0.012)


def put(dst, x, t, gain=1.0):
    i = int(t * SR)
    if i < len(dst):
        m = min(len(x), len(dst) - i)
        dst[i:i + m] += x[:m] * gain
    return dst


def swell(sec, at=0.5, sharp=2.0):
    """0 to 1 to 0 with the crest at a fraction of the length."""
    u = np.linspace(0, 1, n_of(sec))
    return np.where(u < at, (u / at) ** sharp, ((1 - u) / (1 - at)) ** sharp)


def sweep_noise(r, sec, lo, hi, env, q=0.7, tilt=-2):
    """Noise through a moving band: lo and hi are curves over the sound's length."""
    n = n_of(sec)
    x = noise(r, n, tilt)
    seg = 1024
    hop = seg // 4
    win = np.hanning(seg + 1)[:-1]
    pad = np.pad(x, (seg, seg))
    out = np.zeros(len(pad))
    f = np.fft.rfftfreq(seg, 1 / SR)
    for i in range(0, len(pad) - seg, hop):
        u = np.clip((i - seg / 2) / n, 0, 1)
        a, b = np.interp(u, np.linspace(0, 1, len(lo)), lo), np.interp(u, np.linspace(0, 1, len(hi)), hi)
        g = 1 / (1 + (a / np.maximum(f, 1)) ** (4 * q)) / (1 + (f / b) ** (4 * q))
        out[i:i + seg] += np.fft.irfft(np.fft.rfft(pad[i:i + seg] * win) * g) * win
    y = out[seg:seg + n] / 1.5
    return y * np.interp(np.arange(n), np.linspace(0, n, len(env)), env)


def grains(r, sec, count, make, spread=None):
    """Scatter small sounds. spread(u) reshapes uniform randoms into arrival times 0..1."""
    y = np.zeros(n_of(sec + 0.25))
    for u in r.random(int(count)):
        u = spread(u) if spread else u
        g = make(r, u)
        put(y, g, u * sec)
    return y


def grit(r, lo=2500, hi=8000, ms=3.0, size=1.0):
    n = n_of(ms / 1000 * r.uniform(1.5, 4))
    return bp(noise(r, n), lo * r.uniform(.8, 1.2), hi, 1) * decay(n, ms / 1000 * 2) * r.uniform(.2, 1) ** 2 * size


def bubble(r, f, sec=0.05, rise=0.4):
    """Air closing under water: a small rising chirp."""
    t = times(sec)
    ph = TAU * f * (t + rise * t * t / sec / 2)
    return fade(np.sin(ph) * np.exp(-6.91 * t / (sec * .8)), .0008, sec * .2)


def drop(r, f=None, deep=1.0):
    """A drip landing: tick, then one or two bubbles."""
    f = f or r.uniform(900, 2300)
    y = np.zeros(n_of(.22))
    put(y, hp(noise(r, n_of(.004)), 3000) * decay(n_of(.004), .004), 0, .25)
    put(y, bubble(r, f, r.uniform(.03, .06), r.uniform(.3, .8)), .006, .6)
    if r.random() < .6:
        put(y, bubble(r, f * r.uniform(1.2, 1.7), .025, .6), r.uniform(.03, .07), .25 * deep)
    return y


def splash(r, sec, size=1.0, bright=1.0):
    """Sheet of water breaking up: a noise burst dissolving into bubbles and drops."""
    n = n_of(sec)
    body = sweep_noise(r, sec, [250 / size, 500, 900], [3500 * bright, 6500 * bright, 3000], [0, 1, .6, .3, .15, .06, 0], .6, -2)
    y = np.zeros(n + n_of(.25))
    y[:n] += body * 1.4
    y += .5 * grains(r, sec, 60 * sec * size, lambda q, u: bubble(q, q.uniform(350, 1900) / size ** .4, q.uniform(.015, .06), q.uniform(.2, .9)) * (1 - u) * q.uniform(.1, .7), lambda u: u ** 1.4)[: len(y)]
    y += .35 * grains(r, sec, 90 * sec, lambda q, u: grit(q, 2500, 9000, 3) * (1 - u), lambda u: u ** 1.2)[: len(y)]
    return y


def thump(r, f=70, sec=.18, hard=.3):
    """Weight arriving: a pitch-dropping low body with a dull skin on top."""
    y = modes([f, f * 1.7, f * 2.6], [1, .4, .2], [sec, sec * .6, sec * .4], sec * 1.3, r, .5, .02)
    n = len(y)
    return y * .6 + lp(noise(r, n), 500 + 1800 * hard, 1) * decay(n, sec * .5) * (.4 + hard)


def fabric(r, sec, env, weight=1.0, flutter=0.0, wet=0.0):
    """Cloth moving through air: turbulent noise with folds slapping at irregular times."""
    lo = [220 / weight, 380 / weight, 240 / weight]
    hi = np.array([2600, 5200, 2800]) / weight ** .5 * (1 - .55 * wet)
    y = sweep_noise(r, sec, lo, hi, env, .6, -3)
    n = len(y)
    y *= 1 + .45 * np.clip(wander(r, n, 14), -2, 2)
    if flutter:
        rate = flutter * (1 + .25 * wander(r, n, 3))
        ph = np.cumsum(rate) / SR
        y *= .35 + 1.3 * np.maximum(0, np.sin(TAU * ph)) ** 3
    folds = grains(r, sec * .9, 16 * sec * (1 + flutter * .1), lambda q, u: lp(noise(q, n_of(.03)), q.uniform(700, 2600) * (1 - .4 * wet), 1) * decay(n_of(.03), .02) * q.uniform(.1, .6) * np.interp(u, np.linspace(0, 1, len(env)), env))
    return y + .8 * folds[:n]


def creak(r, sec, f0, f1, rough=.5):
    """Stick-slip friction: a pulse train with wandering rate driving wood and fibre resonances."""
    n = n_of(sec)
    u = np.linspace(0, 1, n)
    rate = np.interp(u, [0, .3, .7, 1], [f0, f1, f1 * .9, f0 * .8]) * (1 + .13 * wander(r, n, 6) + .05 * wander(r, n, 40))
    ph = np.cumsum(np.maximum(rate, 5)) / SR
    k = np.nonzero(np.diff(np.floor(ph)))[0]
    p = np.zeros(n)
    p[k] = r.uniform(.4, 1, len(k)) * r.choice([1, 1, 1, .3], len(k))
    y = sum(signal.lfilter(*signal.iirpeak(f, q, SR), p) * g for f, q, g in
            ((410, 9, 1), (780, 12, .9), (1240, 14, .7), (2150, 12, .5), (3300, 10, .3)))
    y += rough * .02 * bp(noise(r, n), 900, 4000, 1) * (1 + wander(r, n, 25))
    return y * swell(sec, .45, .7)


def clay(r, f, sec=.16, ring=.07, hollow=True):
    """A fired tile or pot fragment struck."""
    p = np.array([1, 1.83, 2.71, 3.36, 4.52, 5.9]) * r.normal(1, .02, 6)
    a = np.array([1, .8, .6, .5, .35, .25]) * r.uniform(.5, 1.2, 6)
    y = modes(f * p, a, ring * r.uniform(.6, 1.3, 6) / np.arange(1, 7) ** .4, sec, r)
    if hollow:
        y += modes([f * .42], [.6], [ring * .8], sec, r)
    n = len(y)
    return fade(y * .25 + hp(noise(r, n), 2200, 1) * decay(n, .012) * .3, .0003, .03)


def metal(r, f, sec=.6, ring=.4, n=12, spread=8.0):
    p = np.sort(r.uniform(1, spread, n))
    p[0] = 1
    return fade(modes(f * p, r.uniform(.2, 1, n) / np.sqrt(np.arange(1, n + 1)), ring * r.uniform(.3, 1.2, n) / p ** .5, sec, r) * .22, .0004, sec * .3)


def looped(sec, fn, cross=1.0):
    """Make any texture loop by crossfading its overrun into its start (equal power)."""
    x = fn(sec + cross)
    n, c = n_of(sec), n_of(cross)
    x = x[: n + c]
    w = np.sin(np.linspace(0, np.pi / 2, c))
    if x.ndim == 2:
        w = w[:, None]
    head = x[:c] * w + x[n:n + c] * np.sqrt(1 - w ** 2)
    return np.concatenate([head, x[c:n]])


def many(prefix, count, fn, target, **kw):
    """{prefix_1: maker, ...}: numbered variations, each with its own seed."""
    from dsp import rng
    return {f"{prefix}_{i + 1}": (lambda i=i: level(fn(rng(prefix, i)), target, **kw)) for i in range(count)}
