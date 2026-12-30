"""Tiling twill weave: rg normal, b thread shade."""
import os

import numpy as np
from PIL import Image

S = 256


def main(path):
    y, x = np.mgrid[0:S, 0:S] / S
    n = 16
    u, v = x * n, y * n
    i, j = np.floor(u), np.floor(v)
    over = ((i + j) % 4) < 2  # 2/2 twill
    a = np.sin(np.pi * (u % 1)) ** 0.6
    b = np.sin(np.pi * (v % 1)) ** 0.6
    rng = np.random.default_rng(2)
    fuzz = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(S, S))) * np.exp(-(np.fft.fftfreq(S)[:, None] ** 2 + np.fft.fftfreq(S)[None] ** 2) * 90)))
    fuzz /= fuzz.std()
    h = np.where(over, a * (0.75 + 0.25 * np.sin(np.pi * ((v + i) % 2) / 2)), b * (0.75 + 0.25 * np.sin(np.pi * ((u + j) % 2) / 2))) + 0.10 * fuzz
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    k = 1.3
    nz = 1 / np.sqrt(1 + (k * gx) ** 2 + (k * gy) ** 2)
    sh = np.clip(0.62 + 0.38 * h, 0, 1)
    img = np.stack([0.5 - 0.5 * k * gx * nz, 0.5 + 0.5 * k * gy * nz, sh], -1)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(path, quality=92, method=6)


if __name__ == "__main__":
    main(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/characters/weave.webp"))
