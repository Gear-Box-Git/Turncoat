"""People as a body: the murmur of a street, the same street frightened, a gasp, a cheer.
Mono, because the game places them where the people are."""
import numpy as np

from dsp import SR, fade, lp, n_of, noise, rng, wander
from foley import level, many, put
from lines import CR, additive, up
from voices import CAST, VOWELS, speak

FOLK = [w for w in CAST if w.startswith("folk")]


def _wrapped(sec, parts):
    """Adds (start, samples, gain) into a loop; what runs over the end comes in at the start."""
    n = n_of(sec)
    y = np.zeros(n)
    for t, x, g in parts:
        i = (int(t * SR) + np.arange(len(x))) % n
        np.add.at(y, i, x * g)
    return y


def _murmur(seed, sec, kinds, target):
    r = rng(seed)
    parts = []
    for kind, count, gain, far in kinds:
        for k in range(count):
            who = FOLK[int(r.integers(len(FOLK)))]
            x = lp(speak(who, kind, 40 + k, int(r.integers(3, 12) if kind != "shout" else r.integers(1, 3))), far, 1)
            parts.append(((k + r.uniform(0, .9)) * sec / count, x, gain * r.uniform(.4, 1)))  # evenly spread, so the level holds
    return level(_wrapped(sec, parts), target, window=1.0)


def murmur_loop():
    return _murmur("murmur", 14.0, [("talk", 70, 1.0, 3200)], -27)


def murmur_tense_loop():
    """Quicker, lower, closer together: whispers over a few worried voices."""
    return _murmur("murmur_tense", 12.0, [("whisper", 80, 1.5, 7000), ("talk", 18, .5, 2600), ("shout", 4, .12, 1800)], -26)


def _call(r, who, sec, vowel, semis, shape, breath):
    """One open vowel, sung by nobody in particular. semis and shape are curves over 0..1."""
    f0, tract, _, _, rough, _ = CAST[who]
    n = int((sec + .06) * CR)
    u = np.clip(np.arange(n) / CR / sec, 0, 1)
    F = np.array(VOWELS[vowel]) * tract * r.normal(1, .03)

    def g(f):
        return .02 + sum(a / (1 + ((f - q) / b) ** 2) for a, q, b in zip((1, .6, .35, .2), F, (110, 140, 190, 260)))
    pitch = f0 * r.uniform(.94, 1.06) * 2 ** (np.interp(u, *semis) / 12) * (1 + .012 * wander(r, n, 6, sr=CR) + rough * .05 * wander(r, n, 45, sr=CR))
    amp = np.interp(u, *shape)
    y = additive(pitch, amp, lambda k, a, f: k ** -.8 * g(f), int(min(36, 6000 / f0)), r, .05) * (1 - breath)
    f = np.fft.rfftfreq(len(y), 1 / SR)
    return fade(y + np.fft.irfft(np.fft.rfft(noise(r, len(y))) * g(f) * (f / 900) ** .4, len(y)) * up(amp)[: len(y)] * breath, .01, .05)


def gasp(r):
    """Half a dozen people see it at once: breath drawn in, one small 'oh'."""
    y = np.zeros(n_of(1.1))
    for i in range(7):
        d = r.uniform(.28, .45)
        put(y, _call(r, FOLK[i % len(FOLK)], d, r.choice(["a", "@", "E"]), ([0, 1], [3, 8]), ([0, .55, .8, 1], [0, 1, .5, 0]), .8), abs(r.normal(0, .06)), r.uniform(.4, 1))
    put(y, _call(r, r.choice(FOLK), .32, "o", ([0, .3, 1], [4, 6, 1]), ([0, .15, .6, 1], [0, 1, .5, 0]), .25), r.uniform(.22, .35), .5)
    return y


def cheer(r):
    """A square that has made up its mind."""
    y = np.zeros(n_of(3.4))
    for i in range(26):
        d = r.uniform(1.0, 2.2)
        top = r.uniform(7, 13)
        put(y, _call(r, FOLK[i % len(FOLK)], d, r.choice(["a", "e", "E"]), ([0, .2, .7, 1], [top - 5, top, top - 1, top - 6]), ([0, .12, .6, 1], [0, 1, .7, 0]), .2),
            abs(r.normal(0, .3)), r.uniform(.3, 1))
    for _ in range(90):  # hands
        k = n_of(.03)
        put(y, lp(noise(r, k), r.uniform(1800, 4200), 1) * np.exp(-np.arange(k) / SR / .006), .5 + 2.3 * r.beta(1.6, 2.2), r.uniform(.1, .5))
    return y


SOUNDS = {
    "sfx/murmur_loop": murmur_loop, "sfx/murmur_tense_loop": murmur_tense_loop,
    **many("sfx/crowd_gasp", 3, gasp, -20), **many("sfx/crowd_cheer", 2, cheer, -17),
}
