"""Plucked strings: a digital waveguide solved in the frequency domain, which allows exact
tuning, stiffness and frequency-dependent loss. Two polarisations give the two-stage decay."""
import numpy as np
from scipy.fft import irfft, next_fast_len, rfft

from dsp import SR, TAU, bp, decay, fade, hp, hz, lp, n_of, noise, rng

# t60: ring at low frequency; fc: where the ring has halved; pos: pluck point; edge: hardness (Hz)
# tilt: harmonic roll-off power; stiff: inharmonicity; courses: strings per note
KINDS = {
    "oud": dict(t60=2.1, fc=2100, pos=0.13, edge=3600, tilt=0.55, stiff=4e-5, courses=2, spread=4.0,
                body="oud", click=0.05, lag=0.004),
    "oud_mute": dict(t60=0.28, fc=900, pos=0.10, edge=2200, tilt=0.6, stiff=4e-5, courses=2, spread=3.0,
                     body="oud", click=0.08, lag=0.003),
    "oud_bass": dict(t60=2.6, fc=1000, pos=0.17, edge=1700, tilt=0.6, stiff=9e-5, courses=1, spread=0.0,
                     body="oud", click=0.03, lag=0),
    "guitar": dict(t60=2.3, fc=2000, pos=0.20, edge=2600, tilt=0.6, stiff=5e-5, courses=1, spread=0.0,
                   body="guitar", click=0.03, lag=0),
    "mandola": dict(t60=1.6, fc=2800, pos=0.11, edge=5200, tilt=0.45, stiff=6e-5, courses=2, spread=5.0,
                    body="guitar", click=0.05, lag=0.0025),
    "harp": dict(t60=3.6, fc=2200, pos=0.38, edge=3400, tilt=0.6, stiff=3e-5, courses=1, spread=0.0,
                 body="harp", click=0.008, lag=0),
    "pizz": dict(t60=0.7, fc=900, pos=0.22, edge=1900, tilt=0.6, stiff=1e-4, courses=1, spread=0.0,
                 body="cello", click=0.03, lag=0),
    "pizz_bass": dict(t60=1.3, fc=620, pos=0.24, edge=1300, tilt=0.55, stiff=1.6e-4, courses=1, spread=0.0,
                      body="bass", click=0.04, lag=0),
}
_BODY = {
    # main air/wood resonances (Hz, gain, t60), diffuse range, direct share
    "oud": ([(104, 1.0, .16), (196, .9, .10), (285, .8, .08), (402, .6, .06), (560, .5, .05), (930, .35, .03)], (300, 4200), .5),
    "guitar": ([(98, .9, .18), (188, .9, .12), (255, .5, .09), (398, .6, .07), (590, .4, .05), (1250, .3, .03)], (300, 5200), .55),
    "harp": ([(145, .5, .14), (240, .6, .10), (380, .6, .08), (640, .4, .06), (1100, .3, .04)], (300, 6000), .8),
    "cello": ([(98, .9, .12), (175, 1., .09), (220, .7, .08), (430, .6, .05), (960, .4, .03)], (300, 3200), .4),
    "bass": ([(62, .9, .16), (110, 1., .12), (180, .7, .09), (350, .5, .06)], (200, 2200), .4),
}
_body, _notes = {}, {}


def body_ir(name):
    """Minimum-phase body: drawn as a magnitude curve so no note falls into a null."""
    if name not in _body:
        main, (lo, hi), direct = _BODY[name]
        r = rng("body", name)
        n = 16384
        f = np.fft.rfftfreq(n, 1 / SR)
        g = np.full(len(f), direct + 0.4)
        for f0, a, d in main:
            bw = 2.2 / d + f0 * 0.04
            g += a * 1.1 / np.sqrt(1 + ((f - f0) / bw) ** 2)
        for f0 in np.exp(r.uniform(np.log(lo), np.log(hi), 45)):
            g *= 10 ** (r.normal(0, 3.2) / 20 / (1 + ((f - f0) / (f0 * 0.025)) ** 2))
        g /= (1 + (f / (hi * 1.6)) ** 2) ** 0.5
        c = np.fft.irfft(np.log(g), n)
        c[1:n // 2] *= 2
        c[n // 2 + 1:] = 0
        ir = np.fft.irfft(np.exp(np.fft.rfft(c)), n)[: n_of(0.2)]
        _body[name] = ir * np.cos(np.linspace(0, np.pi / 2, len(ir))) ** 2
    return _body[name]


def pluck(kind, midi, dur=None, vel=0.7, take=0, damp=0.09):
    """One note. `dur` is when the finger lifts; None lets it ring. `take` picks a variation."""
    vq = round(float(np.clip(vel, 0.1, 1.0)) * 7) / 7
    key = (kind, round(float(midi), 2), vq, take % 4)
    if key not in _notes:
        _notes[key] = _render(*key)
    x = _notes[key] * (0.35 + 0.65 * vel) / (0.35 + 0.65 * vq) * vel
    if dur is not None and n_of(dur + damp) < len(x):
        n, m = n_of(dur + damp), n_of(damp)
        x = x[:n].copy()
        x[n - m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
    return x


def _render(kind, midi, vel, take):
    k = KINDS[kind]
    r = rng("pluck", kind, midi, vel, take)
    f0 = float(hz(midi))
    reg = (220.0 / f0) ** 0.45  # low strings ring longer
    t60 = np.clip(k["t60"] * reg, 0.12, 5.0)
    sec = min(t60 * 1.05 + 0.15, 4.5)
    n = next_fast_len(n_of(sec + 0.6 * t60 + 0.3))
    f = np.fft.rfftfreq(n, 1 / SR)
    out = np.zeros(n)
    for c in range(k["courses"]):
        fc = f0 * 2 ** ((r.normal(0, 1.2) + (k["spread"] if c else 0)) / 1200)
        x = f / fc
        pos = k["pos"] * r.uniform(0.9, 1.12)
        edge = k["edge"] * (0.45 + 0.9 * vel) * r.uniform(0.9, 1.1)
        exc = (1 - np.exp(-1j * TAU * np.minimum(x, 1e6) * pos)) / (1 + (f / edge) ** 2) ** 0.9
        exc = exc / np.maximum(x, 0.5) ** k["tilt"]
        bumps = np.interp(np.log(np.maximum(f, 20)), np.linspace(3, 10, 40), r.normal(0, 1.6, 40))
        exc = exc * 10 ** (bumps / 20)
        grit = np.zeros(n)
        m = max(8, int(SR / fc))
        grit[:m] = r.standard_normal(m) / np.sqrt(m) * 0.35 * (0.4 + vel)
        exc = exc * (1 + rfft(grit))
        phase = np.exp(-1j * TAU * x / np.sqrt(1 + k["stiff"] * x * x))
        y = 0
        for share, scale, det in ((0.62, 0.42, 0.0), (0.38, 1.0, 0.0006)):
            loss = np.exp(-6.91 / (t60 * scale) * (1 + (f / k["fc"]) ** 2 * (0.6 if scale == 1 else 1)) / fc)
            y = y + share / (1 - loss * phase * np.exp(-1j * TAU * x * det))
        lag = int((k["lag"] * r.uniform(0.6, 1.4)) * SR) * c
        out += irfft(exc * y * np.exp(-1j * TAU * f * lag / SR), n) * (0.85 if c else 1.0)
    ir = body_ir(k["body"])
    out = irfft(rfft(out) * rfft(ir, n), n)[: n_of(sec)]
    out = hp(out, max(35, f0 * 0.6), 2)
    out /= np.sqrt(np.mean(out[: n_of(0.12)] ** 2)) + 1e-9
    m = n_of(0.03)
    ck = bp(noise(r, m), 900, 6500) * np.exp(-np.arange(m) / SR / 0.004)
    out[:m] += ck * k["click"] * 6 * (0.5 + vel)
    out *= 0.16 * (0.35 + 0.65 * vel)
    return fade(out, 0.0008, sec * 0.25)


def strum(kind, notes, dur, vel, r, up=False, spread=0.018):
    """Chord rolled across the strings; returns [(offset, samples), ...]."""
    seq = list(reversed(notes)) if up else list(notes)
    return [(i * spread * r.uniform(0.8, 1.25), pluck(kind, m, dur, vel * r.uniform(0.82, 1.0), int(r.integers(4))))
            for i, m in enumerate(seq)]


def finger_slide(r, sec=0.09):
    """Squeak of a finger moving along a wound string."""
    n = n_of(sec)
    x = bp(noise(r, n), 1400, 4200) * np.hanning(n)
    return lp(x, 3800) * 0.02 * decay(n, 0.4)
