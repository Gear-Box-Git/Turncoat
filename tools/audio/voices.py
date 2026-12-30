"""Wordless speech. A glottal pulse (harmonics) and breath pass through moving vowel shapes, with
soft consonants between, so it has the melody of talk without any words. Subtitles carry the text."""
import numpy as np

from dsp import SR, TAU, fade, noise, rng, wander
from foley import level
from lines import CR, HOP, additive, up

VOWELS = {  # first four formants, adult male
    "a": (730, 1180, 2500, 3400), "e": (500, 1800, 2520, 3500), "i": (300, 2200, 2900, 3600),
    "o": (480, 860, 2450, 3300), "u": (330, 760, 2300, 3300), "E": (600, 1680, 2480, 3450), "@": (510, 1380, 2450, 3400),
}
CONS = {  # closure level, noise level, noise centre, voiced, place of the second formant
    "m": (.35, 0, 0, 1, 1000), "n": (.35, 0, 0, 1, 1600), "l": (.5, 0, 0, 1, 1300), "r": (.45, .03, 2000, 1, 1350),
    "b": (.05, .10, 700, 1, 900), "d": (.05, .16, 3200, 1, 1700), "g": (.05, .14, 1800, 1, 2000), "v": (.3, .08, 3500, 1, 1100),
    "t": (0, .35, 4200, 0, 1750), "k": (0, .30, 2000, 0, 1900), "p": (0, .22, 900, 0, 900), "s": (0, .45, 6200, 0, 1700),
    "f": (0, .22, 4500, 0, 1100), "-": (1, 0, 0, 1, 0),
}
CAST = {
    # pitch Hz, vocal tract scale (higher is smaller), syllables per second, breathiness, roughness, liveliness (semitones)
    "ilo": (172, 1.08, 6.2, .10, .05, 5.0), "oda": (188, 1.13, 4.7, .14, .16, 5.5), "mordant": (96, .97, 4.1, .16, .04, 3.0),
    "warden": (120, .95, 5.4, .06, .14, 3.2), "judge": (108, .98, 3.9, .08, .10, 4.0),
    "folk_a": (128, 1.0, 5.8, .08, .08, 4.5), "folk_b": (214, 1.16, 6.0, .12, .05, 5.0), "folk_c": (248, 1.22, 6.6, .12, .03, 6.0),
    "folk_d": (142, 1.02, 4.8, .12, .22, 4.0), "folk_e": (196, 1.14, 6.8, .10, .08, 5.5), "folk_f": (112, .96, 5.0, .10, .10, 3.5),
}
TALK = (3, 4, 6, 8, 11, 14)
WHISPER = (3, 5, 7, 10)
SHOUT = (2, 2, 3, 4)


def _plan(r, count):
    """Rhythm of a short phrase: open syllables, now and then a pause between word groups."""
    out, last = [], ""
    for i in range(count):
        c = r.choice(list("mnlrbdgvtkpsf-"), p=np.array([8, 9, 8, 8, 6, 9, 5, 6, 10, 8, 6, 8, 4, 5]) / 100)
        v = r.choice(list("aeiouE@"), p=[.24, .18, .13, .19, .07, .09, .10])
        while v == last:
            v = r.choice(list("aeioE"))
        last = v
        stress = (i % 3 == int(count > 4)) or i == count - 2 or count < 3
        gap = .13 if (i and count > 7 and i in (count // 2, )) else 0.0
        out.append((str(c), str(v), bool(stress), gap))
    return out


def speak(who, kind, take, count):
    f0, tract, pace, breath, rough, lively = CAST[who]
    r = rng("voice", who, kind, take)
    plan = _plan(r, count)
    shout, whisper = kind == "shout", kind == "whisper"
    if shout:
        f0, pace, lively = f0 * 1.55, pace * .62, lively * 1.3
    if whisper:
        pace *= .95
    sylls, t = [], .03
    for i, (c, v, st, gap) in enumerate(plan):
        d = r.normal(1, .12) / pace * (1.3 if st else .85) * (1.45 if i == count - 1 else 1)
        t += gap
        sylls.append((t, d, c, v, st))
        t += d
    n = int((t + .16) * CR)
    x = np.arange(n) / CR
    amp = np.zeros(n)
    fric, fc = np.zeros(n), np.full(n, 3000.0)
    keys, tracks = [], []
    asks = r.random() < .3
    semis = np.full(n, 0.0)
    for i, (s, d, c, v, st) in enumerate(sylls):
        close, nz, centre, voiced, locus = CONS[c]
        cl = (.055 if not voiced else .045) * (1.2 if nz else 1) if c != "-" else .012
        peak = (1.0 if st else .72) * (1 - .22 * i / max(count, 1))
        a = np.interp(x, [s, s + cl, s + cl + .035, s + d * .72, s + d], [close * .5, close * peak * .6, peak, peak * .85, .25 if i < count - 1 else 0], left=0, right=0)
        amp = np.maximum(amp, a)
        if nz:
            w = np.exp(-.5 * ((x - s - cl * (.55 if c in "sf" else .9)) / (.022 if c in "sf" else .007)) ** 2)
            fric = np.maximum(fric, w * nz)
            fc[(x > s - .02) & (x < s + cl + .03)] = centre
        F = np.array(VOWELS[v], float) * tract * (1, r.normal(1, .03), 1, 1)
        if shout:
            F[0] = F[0] * 1.15 + 60
        if whisper:
            F[0] *= 1.12
        L = np.array([280, locus or F[1], 2400 * tract, 3300 * tract])
        keys += [s, s + cl + .03, s + d * .75]
        tracks += [L * .6 + F * .4, F, F * .96 + np.array(VOWELS["@"]) * tract * .04]
        semis += (lively * (.75 if st else -.1) * (1 + .25 * r.normal())) * np.exp(-.5 * ((x - s - d * .5) / (d * .55)) ** 2)
    u = x / t
    semis += lively * (.35 - .8 * u)
    if asks and not shout:
        semis += lively * 1.5 * np.clip((u - .8) / .2, 0, 1) ** 1.5
    if shout:
        semis += 2.5 * np.sin(np.pi * np.clip(u, 0, 1))
    semis += .22 * wander(r, n, 5, sr=CR) + rough * .9 * wander(r, n, 45, sr=CR)
    pitch = f0 * 2 ** (semis / 12)
    order = np.argsort(keys)
    F = np.stack([np.interp(x, np.array(keys)[order], np.array(tracks)[order][:, k]) for k in range(4)])
    k = np.hanning(17)
    F = np.stack([np.convolve(np.pad(q, 8, mode="edge"), k / k.sum(), "valid") for q in F])
    amp = np.convolve(np.pad(amp, 4), np.hanning(11)[1:-1] / np.hanning(11).sum(), "valid")[:n]
    bw = (70, 95, 150, 230) if not whisper else (150, 180, 240, 320)
    gain = (1.0, .55, .28, .14) if not shout else (1.0, .8, .45, .22)

    def tract_gain(f, i=slice(None)):
        g = .015
        for q in range(4):
            b = bw[q] * tract * (1.5 if shout else 1.15)
            g = g + gain[q] / np.sqrt(1 + ((f - F[q][i]) / b) ** 2) ** 1.5
        return g

    tilt = .6 if shout else .8
    N = n * HOP
    y = np.zeros(N)
    if not whisper:
        y = additive(pitch, amp ** 1.2, lambda k, a, f: k ** -tilt * tract_gain(f) * np.clip(a, .05, 1) ** (.03 * k), int(min(60, 5200 / f0)), r, .03 + rough * .25)
        y *= 1 + rough * .5 * up(wander(r, n, 60, sr=CR))[:N]
    # breath and consonants: noise shaped frame by frame with the same mouth
    seg = 512
    hop = seg // 4
    win = np.hanning(seg + 1)[:-1]
    nz = np.pad(noise(r, N), (seg, seg))
    out = np.zeros(len(nz))
    f = np.fft.rfftfreq(seg, 1 / SR)
    for i in range(0, len(nz) - seg, hop):
        j = int(np.clip((i - seg // 2) / HOP, 0, n - 1))
        lv = amp[j] * (.55 if whisper else breath * .30)
        g = lv * tract_gain(f, j) * (f / 900) ** .25 + fric[j] * (.55 if whisper else .5) * np.exp(-.5 * (np.log2(np.maximum(f, 50) / fc[j]) / .55) ** 2)
        g = g / (1 + (f / 9000) ** 4)
        out[i:i + seg] += np.fft.irfft(np.fft.rfft(nz[i:i + seg] * win) * g) * win
    y += out[seg:seg + N] / 1.5
    y = fade(y, .005, .04)
    return level(y, {"talk": -21, "whisper": -25, "shout": -14}[kind], window=.12)


def effort(take, kind):
    """Ilo's breath on a leap, a landing, a fall. Short and light."""
    r = rng("effort", kind, take)
    d = {"jump": .16, "land": .2, "fall": .75}[kind] * r.uniform(.9, 1.15)
    n = int((d + .08) * CR)
    x = np.arange(n) / CR
    u = np.clip(x / d, 0, 1)
    amp = np.sin(np.pi * u ** (.5 if kind != "fall" else .35)) ** 1.2
    F = np.array(VOWELS["@" if kind != "fall" else "a"]) * 1.08
    pitch = 185 * 2 ** ({"jump": 3 * u, "land": -4 * u, "fall": 8 * np.sin(np.pi * u) + 3}[kind] / 12) * (1 + .01 * wander(r, n, 30, sr=CR))

    def g(f):
        return .02 + sum(a / (1 + ((f - q) / b) ** 2) for a, q, b in zip((1, .5, .25, .1), F, (110, 130, 180, 260)))
    y = additive(pitch, amp, lambda k, a, f: k ** -1.1 * g(f), 26, r, .06) * .7
    nz = np.convolve(noise(r, len(y)), [.5, .5], "same")
    S = np.fft.rfft(nz)
    f = np.fft.rfftfreq(len(nz), 1 / SR)
    y += np.fft.irfft(S * g(f) * (f / 900) ** .4, len(nz)) * up(amp) * .5
    return level(fade(y, .008, .04), {"jump": -25, "land": -23, "fall": -19}[kind])


def _open(r, who, sec, vowel, semis, shape, breath):
    """One open vowel. semis and shape are curves over 0..1."""
    f0, tract, _, _, rough, _ = CAST[who]
    n = int((sec + .06) * CR)
    u = np.clip(np.arange(n) / CR / sec, 0, 1)
    F = np.array(VOWELS[vowel]) * tract * r.normal(1, .02)

    def g(f):
        return .02 + sum(a / (1 + ((f - q) / b) ** 2) for a, q, b in zip((1, .6, .35, .2), F, (100, 130, 180, 250)))
    x = np.arange(n) / CR
    vib = 1 + .012 * np.sin(TAU * 5.4 * x) * np.clip((x - .15) / .2, 0, 1)
    pitch = f0 * 2 ** (np.interp(u, *semis) / 12) * vib * (1 + .008 * wander(r, n, 6, sr=CR) + rough * .04 * wander(r, n, 45, sr=CR))
    amp = np.interp(u, *shape)
    y = additive(pitch, amp, lambda k, a, f: k ** -.75 * g(f), int(min(36, 6500 / f0)), r, .05) * (1 - breath)
    f = np.fft.rfftfreq(len(y), 1 / SR)
    return fade(y + np.fft.irfft(np.fft.rfft(noise(r, len(y))) * g(f) * (f / 900) ** .4, len(y)) * up(amp)[: len(y)] * breath, .01, .04)


# A seller has one tune and sings it all day: (semitones above the speaking voice, length, vowel).
WARES = [[(5, .22, "e"), (5, .20, "@"), (9, .62, "a"), (4, .5, "o")], [(9, .5, "o"), (7, .2, "a"), (4, .7, "e")], [(4, .18, "a"), (7, .18, "i"), (4, .18, "a"), (9, .75, "E")]]


def call(who, take):
    """Calling wares: words long worn away, the tune still there."""
    r = rng("call", who, take)
    notes = WARES[take]
    y = np.zeros(int(sum(d for _, d, _ in notes) * SR) + SR // 2)
    t = .0
    for i, (m, d, v) in enumerate(notes):
        d *= r.uniform(.92, 1.1)
        last = i + 1 == len(notes)
        x = _open(r, who, d, v, ([0, .1, .8, 1], [m - 1.5, m, m, m - (3 if last else .5)]), ([0, .08, .7, 1], [0, 1, .85, 0]), .1)
        j = int(t * SR)
        y[j:j + len(x)] += x[: len(y) - j]
        t += d * .96
    return level(y, -17, window=.12)


def breath_in(who, take):
    """One person who has just seen it."""
    r = rng("gasp", who, take)
    d = r.uniform(.26, .36)
    y = np.zeros(SR)
    x = _open(r, who, d, r.choice(["a", "@"]), ([0, 1], [4, 9]), ([0, .5, .8, 1], [0, 1, .5, 0]), .85)
    y[:len(x)] += x
    if take:
        o = _open(r, who, .22, "o", ([0, .3, 1], [5, 7, 3]), ([0, .2, .6, 1], [0, 1, .5, 0]), .3)
        j = int((d + .05) * SR)
        y[j:j + len(o)] += o * .5
    return level(y, -23)


SOUNDS = {}
for _w in CAST:
    if _w.startswith("folk"):
        SOUNDS.update({f"voice/{_w}_call_{i + 1}": (lambda w=_w, i=i: call(w, i)) for i in range(3)})
        SOUNDS.update({f"voice/{_w}_gasp_{i + 1}": (lambda w=_w, i=i: breath_in(w, i)) for i in range(2)})
    for _k, _c in (("talk", TALK), ("whisper", WHISPER), ("shout", SHOUT)):
        for _i, _n in enumerate(_c):
            SOUNDS[f"voice/{_w}_{_k}_{_i + 1}"] = lambda w=_w, k=_k, i=_i, n=_n: speak(w, k, i, n)
for _k, _c in (("jump", 5), ("land", 3), ("fall", 2)):
    for _i in range(_c):
        SOUNDS[f"voice/ilo_{_k}_{_i + 1}"] = lambda k=_k, i=_i: effort(i, k)
