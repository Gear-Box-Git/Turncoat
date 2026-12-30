"""Sustained instruments. A whole phrase becomes one continuous pitch and pressure curve, so
notes connect, bend and breathe; harmonics then follow the pressure."""
import numpy as np

from dsp import SR, TAU, bp, hz, lp, n_of, noise, rng, wander

CR = 441  # control points per second
HOP = SR // CR


def curve(notes, r, glide=0.035, attack=0.05, release=0.09, vib=(5.3, 14.0, 0.35), scoop=0.0, detach=0.0, swell=0.12, tongue=0.0):
    """notes: [(start, dur, midi, vel, slide)] sorted, one phrase. Returns (t0, f0, amp) curves."""
    t0 = notes[0][0] - 0.02
    end = max(s + d for s, d, *_ in notes) + release + 0.05
    n = int((end - t0) * CR) + 2
    t = t0 + np.arange(n) / CR
    pitch = np.full(n, float(notes[0][2]))
    amp = np.zeros(n)
    depth = np.zeros(n)
    prev_end, prev = -9.0, notes[0][2]
    for i, (s, d, m, v, slide) in enumerate(notes):
        joined = s - prev_end < 0.03 and detach == 0
        g = 0.11 if slide else glide
        k = t >= s - g * 0.5
        if joined or slide:
            u = np.clip((t[k] - (s - g * 0.5)) / g, 0, 1)
            pitch[k] = prev + (m - prev) * (0.5 - 0.5 * np.cos(np.pi * u))
        else:
            u = np.clip((t[k] - s) / 0.07, 0, 1)
            pitch[k] = m - scoop * (1 - u) ** 2
        gate = d if detach == 0 else max(0.05, d * (1 - detach))
        nxt = i + 1 < len(notes) and notes[i + 1][0] - (s + d) < 0.03 and detach == 0
        a = attack * (0.75 if joined else 1.0) * (1.25 - 0.5 * v)
        rel = 0.05 if nxt else release
        up = np.clip((t - s + (0.02 if joined else 0)) / a, 0, 1)
        dn = np.clip((s + gate + rel - t) / rel, 0, 1)
        env = np.sin(up * np.pi / 2) ** 2 * np.sin(dn * np.pi / 2) ** 2
        u = np.clip((t - s) / max(gate, 0.05), 0, 1)
        body = v * (1 - swell + swell * 2 * np.sin(np.pi * np.minimum(u * 0.9 + 0.08, 1)))
        amp = np.maximum(amp, env * body)
        if joined and not slide:  # tongue some notes, slur others
            amp *= 1 - tongue * r.choice([1.0, .2]) * np.exp(-((t - s + 0.004) / 0.016) ** 2)
        if d > 0.3:
            w = np.clip((t - s - vib[2] * 0.5) / max(vib[2], 0.01), 0, 1) * np.clip((s + d - t) / 0.08, 0, 1)
            depth = np.maximum(depth, w * min(1.0, d / 0.9))
        prev_end, prev = s + d, m
    rate = vib[0] * (1 + 0.06 * wander(r, n, 0.8, sr=CR))
    ph = np.cumsum(rate) / CR * TAU + r.uniform(0, TAU)
    pitch = pitch + depth * vib[1] / 100 * np.sin(ph) + 0.025 * wander(r, n, 3, sr=CR)
    amp = amp * (1 + 0.05 * depth * np.sin(ph + 0.8)) * (1 + 0.03 * wander(r, n, 7, sr=CR))
    return t0, hz(pitch), np.maximum(amp, 0)


FRAC = (np.arange(HOP) / HOP).astype(np.float32)


def up(a):
    """Control rate to audio rate, straight lines between points."""
    a = np.asarray(a, np.float32)
    step = np.diff(a, append=a[-1:])
    return (a[:, None] + step[:, None] * FRAC).ravel()


def additive(f0, amp, spectrum, nh, r, rough=0.04):
    """Sum of harmonics. spectrum(k, amp, freq) gives each one's strength at control rate."""
    step = np.diff(f0, append=f0[-1:])
    ph = np.cumsum((f0[:, None] + step[:, None] * FRAC.astype(float)).ravel()) / SR * TAU
    z = np.exp(1j * ph).astype(np.complex64)
    p = np.ones(len(z), np.complex64)
    y = np.zeros(len(z), np.float32)
    for k in range(1, nh + 1):
        p *= z
        f = k * f0
        a = amp * spectrum(k, amp, f) * np.clip((SR * 0.42 - f) / 2000, 0, 1)
        q = r.uniform(0, TAU)
        if a.max() < 2e-4:
            continue
        if rough:
            a = a * (1 + rough * min(k, 6) ** 0.5 * wander(r, len(a), 9, sr=CR))
        y += up(a) * (p.real * np.float32(np.sin(q)) + p.imag * np.float32(np.cos(q)))
    return y.astype(float)


def _bells(f, items):
    g = 0
    for f0, bw, a in items:
        g = g + a / (1 + ((f - f0) / bw) ** 2)
    return g


def _flute(k, a, f):
    base = [1.0, 0.42, 0.26, 0.10, 0.07, 0.035, 0.02, 0.012][k - 1]
    return base * np.clip(a, 0.02, 1) ** (0.32 * (k - 1)) * (1 + _bells(f, [(900, 500, .3)]))


def _low_reed(k, a, f):  # conical double reed: strong upper partials under two formants
    return k ** -0.55 * (0.12 + _bells(f, [(480, 190, 1.0), (1150, 260, .38), (2100, 500, .12)])) * np.clip(a, 0.05, 1) ** (0.10 * (k - 1) ** 0.8)


def _dark_reed(k, a, f):  # cylindrical: odd partials lead, warm nasal ring
    odd = 1.0 if k % 2 else 0.34
    return odd * k ** -0.75 * (0.25 + _bells(f, [(600, 320, .9), (1400, 420, .35), (2900, 700, .10)])) * np.clip(a, 0.05, 1) ** (0.12 * (k - 1) ** 0.8)


def _free_reed(k, a, f):
    return k ** -0.62 * (1 + _bells(f, [(750, 350, .7), (1900, 600, .45)])) / (1 + (f / 3400) ** 2) * np.clip(a, 0.05, 1) ** (0.08 * (k - 1) ** 0.7)


def _bow(k, a, f):
    body = 0.30 + _bells(f, [(105, 35, .7), (185, 45, .8), (290, 70, .6), (440, 90, .6), (720, 160, .5), (1250, 300, .45), (2400, 600, .25)])
    return k ** -0.95 * body * np.clip(a, 0.05, 1) ** (0.07 * (k - 1) ** 0.7)


def _brass(k, a, f):
    return k ** -0.35 * (0.3 + _bells(f, [(500, 300, .8), (1200, 500, .4)])) * np.clip(a, 0.05, 1) ** (0.28 * (k - 1) ** 0.85)


KINDS = {
    "flute": dict(fn=_flute, nh=8, level=.26, breath=(700, 6500, .055), chiff=.5, glide=.028, attack=.055, vib=(5.0, 13, .45), scoop=.25, tongue=.5),
    "low_reed": dict(fn=_low_reed, nh=26, level=.17, breath=(900, 4000, .010), chiff=.12, glide=.025, attack=.035, vib=(5.2, 9, .5), scoop=.15, tongue=.45),
    "dark_reed": dict(fn=_dark_reed, nh=20, level=.24, breath=(700, 3500, .022), chiff=.18, glide=.055, attack=.07, vib=(5.0, 20, .35), scoop=.5, tongue=.3),
    "bow": dict(fn=_bow, nh=32, level=.24, breath=(1200, 6000, .016), chiff=.25, glide=.05, attack=.085, vib=(5.4, 13, .3), scoop=.1, tongue=.25),
    "brass": dict(fn=_brass, nh=18, level=.16, breath=(500, 2500, .008), chiff=.08, glide=.03, attack=.06, vib=(4.8, 5, .6), scoop=.3, tongue=.4),
    "free_reed": dict(fn=_free_reed, nh=22, level=.105, breath=(900, 3000, .004), chiff=0, glide=.004, attack=.04, vib=(5, 0, 1), scoop=0),
}


def phrase(kind, notes, seed, **over):
    """Render one connected phrase. Returns (start time, mono samples)."""
    k = KINDS[kind]
    r = rng("line", kind, seed)
    o = dict(glide=k["glide"], attack=k["attack"], vib=k["vib"], scoop=k["scoop"], tongue=k.get("tongue", 0.0))
    o.update({a: b for a, b in over.items() if a not in ("trem",)})
    t0, f0, amp = curve(notes, r, **o)
    n = len(amp) * HOP
    amp_a = up(amp)
    y = additive(f0, amp, k["fn"], k["nh"], r)
    lo, hi, lev = k["breath"]
    br = bp(noise(r, n, -2), lo, hi, 2)
    y += br * lev * 4 * amp_a ** 0.8 * up(1 + 0.25 * wander(r, len(amp), 12, sr=CR))
    if k["chiff"]:
        for s, d, m, v, *_ in notes:
            i = int((s - t0) * SR)
            c = n_of(0.045)
            if i < 0 or i + c > n:
                continue
            f = float(hz(m))
            ch = bp(noise(r, c), f * 1.5, min(f * 5, 9000), 1) * np.hanning(c) ** 0.7
            y[i:i + c] += ch * k["chiff"] * v * 0.35
    if over.get("trem"):
        y *= tremolo(r, n, over["trem"])
    return t0, y * k["level"]


def inhale(r):
    """The player's own breath, just audible in the gap."""
    n = n_of(0.2)
    return bp(noise(r, n, -2), 700, 4200, 1) * np.sin(np.linspace(0, np.pi, n) ** 1.0) ** 2 * 0.012


def tremolo(r, n, rate=13.0):
    """Uneven bow strokes, quick enough to shimmer."""
    m = n // HOP + 1
    ph = np.cumsum(rate * (1 + 0.10 * wander(r, m, 2.5, sr=CR))) / CR
    s = np.abs(np.sin(np.pi * ph)) ** 0.7
    return up((0.28 + 0.72 * s) * (1 + 0.12 * wander(r, m, rate * 0.7, sr=CR)))[:n]


def section(kind, notes, seed, players=4, cents=7.0, late=0.018, **over):
    """Several players on the same phrase, each a little different. Returns stereo."""
    r = rng("section", kind, seed)
    parts = []
    for p in range(players):
        dt, dc = r.normal(0, late), r.normal(0, cents) / 100
        ns = [(s + dt + r.normal(0, late * 0.4), d, m + dc, v * r.uniform(.85, 1.1), sl) for s, d, m, v, sl in notes]
        ns = [(max(a[0], 1e-6 + ns[0][0]), *a[1:]) for a in ns]
        parts.append((phrase(kind, ns, f"{seed}/{p}", **over), (p / max(players - 1, 1) - 0.5) * 1.1))
    t0 = min(a[0][0] for a in parts)
    n = max(int((a[0][0] - t0) * SR) + len(a[0][1]) for a in parts)
    out = np.zeros((n, 2))
    for (t, y), pan in parts:
        i = int((t - t0) * SR)
        a = (pan + 1) * np.pi / 4
        out[i:i + len(y), 0] += y * np.cos(a) * 1.414
        out[i:i + len(y), 1] += y * np.sin(a) * 1.414
    return t0, out / players ** 0.6


def concertina(notes, seed, bellows=None, wet=9.0, low=True):
    """Free reeds: two beating ranks and a softer octave below. notes may overlap (chords).
    bellows: function(t array) giving pressure 0..1. Returns (t0, stereo)."""
    r = rng("squeeze", seed)
    t0 = min(n[0] for n in notes) - 0.02
    end = max(n[0] + n[1] for n in notes) + 0.2
    out = np.zeros((int((end - t0) * SR) + 4 * HOP, 2))
    for s, d, m, v, *_ in notes:
        pan = np.clip((m - 66) / 26, -0.6, 0.6)
        ranks = [(0, -wet / 2, 1.0, -.25), (0, wet / 2, .85, .25)] + ([(-12, 1.5, .45, 0)] if low else [])
        for oc, ct, lv, off in ranks:
            nc = int((d + 0.14) * CR) + 2
            t = np.arange(nc) / CR
            e = np.sin(np.clip(t / (0.03 + 0.03 * (1 - v)), 0, 1) * np.pi / 2) ** 2 * np.cos(np.clip((t - d) / 0.09, 0, 1) * np.pi / 2) ** 2
            press = bellows(s + t) if bellows is not None else 1.0
            a = e * v * press
            f0 = hz(m + oc + (ct + r.normal(0, .8)) / 100 - 0.10 * np.exp(-t / 0.03)) * np.ones(nc)
            y = additive(f0, a, _free_reed, 22, r, 0.02) * KINDS["free_reed"]["level"] * lv
            i = int((s - t0) * SR)
            q = (np.clip(pan + off, -1, 1) + 1) * np.pi / 4
            y = y[: len(out) - i]
            out[i:i + len(y), 0] += y * np.cos(q) * 1.414
            out[i:i + len(y), 1] += y * np.sin(q) * 1.414
        c = n_of(0.02)
        i = int((s - t0) * SR)
        if i + c < len(out):
            out[i:i + c] += (lp(noise(r, c), 2500) * np.exp(-np.arange(c) / 150) * 0.006 * v)[:, None]
    return t0, out
