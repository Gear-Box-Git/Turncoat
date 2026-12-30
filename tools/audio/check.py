"""Measures finished music and prints a table: python3 tools/audio/check.py [track ...]
       python3 tools/audio/check.py files     clipping and total size of everything
Loudness, true peak, octave balance, seam, key and tempo of every stem and of the calm and full mixes."""
import glob
import os
import sys

import numpy as np
from scipy import signal

from dsp import OUT, SR, lufs, read

NAMES = "C C# D Eb E F F# G Ab A Bb B".split()
BANDS = [(30, 120), (120, 250), (250, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000), (8000, 16000)]


def true_peak(x):
    return 20 * np.log10(max(np.abs(signal.resample_poly(x[i:i + 2 ** 18], 4, 1, axis=0)).max() for i in range(0, len(x), 2 ** 18)) + 1e-9)


def balance(x):
    f, p = signal.welch(x.mean(axis=1), SR, nperseg=8192)
    tot = p.sum()
    return [10 * np.log10(p[(f >= a) & (f < b)].sum() / tot + 1e-9) for a, b in BANDS]


def chroma(x):
    f, _, z = signal.stft(x.mean(axis=1), SR, nperseg=8192, noverlap=4096)
    k = (f > 100) & (f < 2000)
    pc = np.round(69 + 12 * np.log2(f[k] / 440)).astype(int) % 12
    e = np.sqrt(np.abs(z[k]) ** 2).sum(axis=1)
    c = np.array([e[pc == i].sum() for i in range(12)])
    return c / c.max()


def onset(x):
    _, _, z = signal.stft(x.mean(axis=1), SR, nperseg=1024, noverlap=1024 - 441)
    m = np.log1p(200 * np.abs(z))
    return np.maximum(np.diff(m, axis=1), 0).sum(axis=0)


def grid_fit(x, beat, div=2):
    """How much stronger onsets are on the written beat grid than off it (1 = no relation)."""
    o = onset(x)
    t = (np.arange(len(o)) + 1) * 441 / SR
    ph = (t / (beat / div)) % 1.0
    h = np.histogram(ph, 10, (0, 1), weights=o)[0] / np.maximum(np.histogram(ph, 10, (0, 1))[0], 1)
    near = (h[0] + h[9] + h[1]) / 3
    return near / h[3:7].mean()


HUNTED = {"bed": .8, "rhythm": .75, "lead": .55, "speed": .75, "suspicion": .8, "chase": 1.0}  # as MusicBox.layers()


def seam(x):
    """Step across the loop point against the usual step between samples."""
    d = np.abs(np.diff(x, axis=0))
    return float(np.abs(x[0] - x[-1]).max() / (np.percentile(d, 99.9) + 1e-9))


def report(name, x, beat):
    c = chroma(x)
    print("%-22s %6.1fs %6.1f LUFS %5.1f dBTP seam %.2f grid %.2f  [%s]  %s" % (
        name, len(x) / SR, lufs(x), true_peak(x), seam(x), grid_fit(x, beat),
        " ".join("%3.0f" % b for b in balance(x)), " ".join(NAMES[i] for i in np.argsort(-c)[:5])))


def every_file():
    """Clipping test over all files, decoded. Exits with an error if one reaches full scale."""
    bad, size = [], 0
    for root, _, files in os.walk(OUT):
        for f in files:
            if f.endswith(".ogg"):
                p = os.path.join(root, f)
                size += os.path.getsize(p)
                top = np.abs(read(p)).max()
                if top >= 0.999 or top < 0.01:
                    bad.append("%s %.3f" % (os.path.relpath(p, OUT), top))
    print("%.1f MB, %s" % (size / 1e6, "problems: " + ", ".join(bad) if bad else "no file clips or is empty"))
    sys.exit(1 if bad or size > 60e6 else 0)


def main(tracks):
    from build import MUSIC
    if tracks == ["files"]:
        every_file()
    for t in tracks or sorted(MUSIC):
        files = sorted(glob.glob(os.path.join(OUT, "music", t + "_*.ogg"))) or [os.path.join(OUT, "music", t + ".ogg")]
        xs = {os.path.basename(f)[:-4]: read(f) for f in files}
        beat = MUSIC[t]().song.beat
        assert len({len(x) for x in xs.values()}) == 1, "stem lengths differ in " + t
        for n, x in xs.items():
            report(n, x, beat)
        if len(xs) > 1:
            calm = sum(x for n, x in xs.items() if n.split("_")[-1] not in ("speed", "suspicion", "chase"))
            report(t + " = calm", calm, beat)
            if t + "_chase" in xs:
                report(t + " = hunted", sum(x * HUNTED[n.split("_")[-1]] for n, x in xs.items()), beat)
            c = chroma(calm)
            print(" " * 22, "shares its key with the calm mix:", ", ".join("%s %.2f" % (n.split("_")[-1], np.corrcoef(chroma(x), c)[0, 1]) for n, x in xs.items()))


if __name__ == "__main__":
    main(sys.argv[1:])
