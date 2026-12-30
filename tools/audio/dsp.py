"""Shared signal tools: filters, rooms, a wrap-around mixing canvas, loudness, export."""
import os
import subprocess

import numpy as np
from scipy import signal
from scipy.fft import irfft, next_fast_len, rfft

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "audio")
TAU = 2 * np.pi


def rng(*key):
    """Same key, same numbers, on every machine."""
    h = 2166136261
    for c in "/".join(str(k) for k in key).encode():
        h = ((h ^ c) * 16777619) & 0xFFFFFFFF
    return np.random.default_rng(h)


def db(x):
    return 10.0 ** (x / 20.0)


def n_of(sec):
    return max(1, int(round(sec * SR)))


def times(sec):
    return np.arange(n_of(sec)) / SR


def hz(midi):
    return 440.0 * 2.0 ** ((np.asarray(midi, float) - 69) / 12)


def _sos(kind, f, order):
    f = np.clip(np.asarray(f, float), 8, SR * 0.49)
    return signal.butter(order, f, kind, fs=SR, output="sos")


def lp(x, f, order=2):
    return signal.sosfilt(_sos("low", f, order), x, axis=0)


def hp(x, f, order=2):
    return signal.sosfilt(_sos("high", f, order), x, axis=0)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(_sos("band", (lo, hi), order), x, axis=0)


def shape(x, gain):
    """Zero-phase filter from a gain curve gain(freqs). Pads so nothing wraps."""
    n = next_fast_len(len(x) + 8192)
    g = gain(np.fft.rfftfreq(n, 1 / SR))
    if x.ndim == 2:
        g = g[:, None]
    return irfft(rfft(x, n, axis=0) * g, n, axis=0)[: len(x)]


def peak(f, f0, width, gain_db):
    """Bell in dB on a log-frequency axis (width in octaves)."""
    return db(gain_db * np.exp(-0.5 * (np.log2(np.maximum(f, 1) / f0) / width) ** 2))


def noise(r, n, tilt=0.0):
    """White noise; tilt in dB per octave above 100 Hz (-3 is pink)."""
    x = r.standard_normal(n)
    if tilt:
        m = next_fast_len(n)
        f = np.fft.rfftfreq(m, 1 / SR)
        x = irfft(rfft(x, m) * (np.maximum(f, 60) / 1000) ** (tilt / 6.02), m)[:n]
    return x


def loop_noise(r, n, gain):
    """Noise with a given spectrum whose end meets its start exactly."""
    f = np.fft.rfftfreq(n, 1 / SR)
    x = irfft(rfft(r.standard_normal(n)) * gain(f), n)
    return x / (np.std(x) + 1e-12)


def wander(r, n, rate, loop=False, sr=SR):
    """Slow random curve, unit variance, moving at about `rate` Hz."""
    k = max(4, int(n / sr * rate * 2) + 4)
    pts = r.standard_normal(k)
    if loop:
        pts = np.concatenate([pts[-3:], pts, pts[:3]])
        x = np.linspace(3, 3 + k, n, endpoint=False)
    else:
        x = np.linspace(1, k - 2, n)
    grid = np.linspace(x[0], x[-1], max(8, min(n, k * 24)))
    i = np.clip(grid.astype(int), 1, len(pts) - 3)
    u = grid - i
    a, b, c, d = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
    y = b + 0.5 * u * (c - a + u * (2 * a - 5 * b + 4 * c - d + u * (3 * (b - c) + d - a)))
    return np.interp(x, grid, y)


def adsr(n, a, r, curve=2.0):
    """Smooth attack and release over a sustained body."""
    e = np.ones(n)
    na, nr = min(n, n_of(a)), min(n, n_of(r))
    e[:na] *= np.sin(np.linspace(0, np.pi / 2, na)) ** curve
    e[n - nr:] *= np.cos(np.linspace(0, np.pi / 2, nr)) ** curve
    return e


def fade(x, a=0.002, b=0.01):
    x = np.array(x, float)
    na, nb = min(len(x), n_of(a)), min(len(x), n_of(b))
    w = np.ones(len(x))
    w[:na] *= np.linspace(0, 1, na)
    w[len(x) - nb:] *= np.linspace(1, 0, nb)
    return x * (w[:, None] if x.ndim == 2 else w)


def decay(n, t60):
    return np.exp(-6.91 * np.arange(n) / SR / t60)


def modes(freqs, amps, t60s, sec, r=None, glide=0.0, glide_t=0.02):
    """Struck object: decaying partials, optional pitch drop just after the hit."""
    t = times(sec)
    warp = t + glide * glide_t * (1 - np.exp(-t / glide_t))
    y = np.zeros(len(t))
    for f, a, d in zip(freqs, amps, t60s):
        if f > SR * 0.45:
            continue
        ph = r.uniform(0, TAU) if r is not None else 0.0
        y += a * np.sin(TAU * f * warp + ph) * np.exp(-6.91 * t / d)
    k = min(len(y), 44)
    y[:k] *= np.linspace(0, 1, k)
    return y


def fconv(x, ir):
    n = len(x) + len(ir) - 1
    m = next_fast_len(n)
    return irfft(rfft(x, m, axis=0) * rfft(ir, m, axis=0), m, axis=0)[:n]


# --- rooms -----------------------------------------------------------------
_ROOMS = {
    # rt60 at low, mid, high; pre-delay; early reflection spread (s); brightness
    "street": (1.0, 1.15, 0.65, 0.014, 0.055, 7000),
    "court": (1.9, 1.7, 0.8, 0.022, 0.080, 6000),
    "harbour": (1.3, 1.2, 0.6, 0.028, 0.095, 6500),
    "garden": (1.1, 1.35, 0.9, 0.015, 0.060, 9000),
    "attic": (0.6, 0.55, 0.35, 0.006, 0.030, 6000),
    "dome": (3.6, 3.0, 1.2, 0.035, 0.110, 5000),
    "hall": (2.1, 1.9, 0.9, 0.020, 0.075, 7500),
}
_ir = {}


def room(name):
    """Stereo impulse response built from band-wise decaying noise and sparse reflections."""
    if name in _ir:
        return _ir[name]
    lo, mid, hi, pre, spread, bright = _ROOMS[name]
    r = rng("room", name)
    n = n_of(max(lo, mid) * 1.15)
    t = np.arange(n) / SR
    edges = [40, 120, 250, 500, 1000, 2000, 4000, 8000, 15000]
    out = np.zeros((n, 2))
    for i in range(len(edges) - 1):
        c = np.sqrt(edges[i] * edges[i + 1])
        x = np.log2(c / 1000)
        rt = mid + (lo - mid) * np.clip(-x / 3, 0, 1) + (hi - mid) * np.clip(x / 3.2, 0, 1)
        nz = signal.sosfiltfilt(_sos("band", (edges[i], edges[i + 1]), 1), r.standard_normal((n, 2)), axis=0)
        out += nz * np.exp(-6.91 * t / rt)[:, None] / np.sqrt(1 + (c / bright) ** 2)
    out *= (1 - np.exp(-t / (spread * 0.5)))[:, None]
    out /= np.sqrt((out ** 2).sum(axis=0, keepdims=True))
    early = np.zeros((n, 2))
    for ch in range(2):
        for _ in range(11):
            d = spread * r.uniform(0.12, 1.0)
            early[n_of(d), ch] += r.choice([-1, 1]) * 0.42 * np.exp(-d / spread * 1.3)
    early = lp(early, 5200, 1)
    ir = np.vstack([np.zeros((n_of(pre), 2)), 0.8 * out + 0.55 * early])
    _ir[name] = ir
    return ir


class Canvas:
    """Stereo buffer. A looping canvas wraps note tails and reverb round to the start,
    so the last sample meets the first without a seam."""

    def __init__(self, sec=None, samples=None, loop=True):
        self.n = samples if samples else n_of(sec)
        self.loop = loop
        self.dry = np.zeros((self.n, 2))
        self.wet = np.zeros((self.n, 2))

    def add(self, x, t, gain=1.0, pan=0.0, send=0.2):
        x = np.asarray(x, float)
        if x.ndim == 1:
            a = (np.clip(pan, -1, 1) + 1) * np.pi / 4
            # a few samples between the ears makes the position less like a knob
            d = int(round(abs(pan) * 14))
            l, q = np.cos(a) * x * 1.414, np.sin(a) * x * 1.414
            z = np.zeros((len(x) + d, 2))
            if pan > 0:
                z[d:, 0], z[: len(x), 1] = l, q
            else:
                z[: len(x), 0], z[d:, 1] = l, q
            x = z
        i = int(round(t * SR))
        if self.loop:
            i %= self.n
            while len(x):
                m = min(len(x), self.n - i)
                self.dry[i:i + m] += x[:m] * gain
                self.wet[i:i + m] += x[:m] * gain * send
                x, i = x[m:], 0
        else:
            if i < 0:
                x, i = x[-i:], 0
            m = min(len(x), self.n - i)
            if m > 0:
                self.dry[i:i + m] += x[:m] * gain
                self.wet[i:i + m] += x[:m] * gain * send

    def mix(self, room_name, amount=1.0):
        ir = room(room_name)
        if self.loop:
            h = np.zeros((self.n, 2))
            for k in range(0, len(ir), self.n):
                seg = ir[k:k + self.n]
                h[: len(seg)] += seg
            w = irfft(rfft(self.wet, axis=0) * rfft(h, axis=0), self.n, axis=0)
        else:
            w = fconv(self.wet, ir)[: self.n]
        return self.dry + amount * w


def loop_filter(x, gain):
    """Circular zero-phase filter for looping material."""
    g = gain(np.fft.rfftfreq(len(x), 1 / SR))
    return irfft(rfft(x, axis=0) * (g[:, None] if x.ndim == 2 else g), len(x), axis=0)


# --- level -----------------------------------------------------------------
def k_weight(x):
    # ITU-R BS.1770 pre-filter and RLB filter, redesigned for 44.1 kHz
    f = np.array
    s1 = signal.lfilter(f([1.5308412300498355, -2.6509799951536985, 1.1690790799210682]),
                        f([1, -1.6636551132560204, 0.7125954280732254]), x, axis=0)
    return signal.lfilter(f([1.0, -2.0, 1.0]), f([1, -1.9891696736297957, 0.9891990357870394]), s1, axis=0)


def lufs(x):
    if x.ndim == 1:
        x = x[:, None]
    e = np.cumsum(np.vstack([np.zeros((1, x.shape[1])), k_weight(x) ** 2]), axis=0)
    w, h = n_of(0.4), n_of(0.1)
    if len(x) <= w:
        p = np.array([e[-1].sum() / len(x)])
    else:
        i = np.arange(0, len(x) - w + 1, h)
        p = ((e[i + w] - e[i]) / w).sum(axis=1)
    l = -0.691 + 10 * np.log10(p + 1e-12)
    g = p[l > -70]
    if not len(g):
        return -99.0
    rel = -0.691 + 10 * np.log10(g.mean()) - 10
    g = p[(l > -70) & (l > rel)]
    return float(-0.691 + 10 * np.log10(g.mean()))


def limit(x, ceiling=-1.5, loop=False, hold=0.004, release=0.06):
    """Look-ahead limiter; only touches what is over the ceiling."""
    c = db(ceiling)
    m = np.abs(x).max(axis=1) if x.ndim == 2 else np.abs(x)
    if m.max() <= c:
        return x
    need = np.minimum(1.0, c / np.maximum(m, 1e-9))
    from scipy.ndimage import minimum_filter1d
    mode = "wrap" if loop else "nearest"
    w = n_of(hold) | 1
    g = minimum_filter1d(need, w * 2 + 1, mode=mode)
    k = np.hanning(w + 2)[1:-1]
    k /= k.sum()
    pad = len(k)
    ext = np.concatenate([g[-pad:], g, g[:pad]]) if loop else np.pad(g, pad, mode="edge")
    g = signal.fftconvolve(ext, k, "same")[pad:-pad]
    y = x * (g[:, None] if x.ndim == 2 else g)
    return np.clip(y, -c, c)


def warm(x, drive=1.0):
    """Very light tape-like rounding."""
    return np.tanh(x * drive) / drive


def norm(x, peak_db=-3.0):
    return x * db(peak_db) / (np.abs(x).max() + 1e-12)


def write(path, x, q=4.0):
    """Encode to OGG Vorbis under game/assets/audio. The file appears whole or not at all, because an
    open Godot editor would import a half-written one and mark it broken."""
    full = os.path.join(OUT, path + ".ogg")
    os.makedirs(os.path.dirname(full), exist_ok=True)
    x = np.asarray(x, np.float32)
    ch = 1 if x.ndim == 1 else x.shape[1]
    assert np.isfinite(x).all() and np.abs(x).max() <= 1.0, path
    part = full + ".part"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(ch), "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", str(q), "-f", "ogg", part], input=x.tobytes(), check=True)
    os.replace(part, full)
    return full


def read(path):
    p = path if path.endswith(".ogg") else os.path.join(OUT, path + ".ogg")
    ch = int(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels", "-of", "csv=p=0", p],
                            capture_output=True, text=True, check=True).stdout.strip().strip(","))
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, ch).astype(float)
