#!/usr/bin/env python3
"""Paints the portrait in the Purple Room: python3 tools/city/portrait.py game/assets/city/tex/portrait.png

A bust is modelled as a signed distance field, lit by one window from the left,
then worked over as an old canvas: dabs of the brush, varnish and fine cracks.
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

W, H = 512, 768
rng = np.random.default_rng(16)


def length(p):
    return np.sqrt((p * p).sum(-1))


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def ell(p, c, r):
    q = (p - np.array(c)) / np.array(r)
    k = length(q)
    return (k - 1) * min(r)


def cap(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return length(p - a - t[..., None] * d) - (ra + (rb - ra) * t)


def turned(p, yaw, tilt=0.0):
    c, s = np.cos(yaw), np.sin(yaw)
    x, z = c * p[..., 0] - s * p[..., 2], s * p[..., 0] + c * p[..., 2]
    c, s = np.cos(tilt), np.sin(tilt)
    return np.stack([c * x - s * p[..., 1], s * x + c * p[..., 1], z], -1)


def head(p):
    """Skin only. The face looks along +z; one unit is about a head's half height."""
    x = np.abs(p[..., 0:1])
    m = np.concatenate([x, p[..., 1:]], -1)  # both sides alike
    d = ell(p, (0, 0.18, -0.12), (0.72, 0.86, 0.84))
    d = smin(d, ell(p, (0, -0.42, 0.14), (0.5, 0.52, 0.54)), 0.22)
    d = smin(d, ell(m, (0.36, -0.12, 0.44), (0.2, 0.17, 0.2)), 0.16)  # cheekbones
    d = smax(d, -ell(m, (0.44, -0.47, 0.52), (0.17, 0.25, 0.14)), 0.16)  # hollow cheeks
    d = smin(d, cap(m, (0.08, 0.25, 0.66), (0.43, 0.24, 0.47), 0.075, 0.05), 0.1)  # brow
    d = smax(d, -ell(m, (0.27, 0.08, 0.74), (0.17, 0.12, 0.15)), 0.09)  # sockets
    d = smin(d, ell(m, (0.265, 0.075, 0.5), (0.128, 0.1, 0.115)), 0.02)  # lids and balls
    d = smin(d, cap(p, (0, 0.2, 0.66), (0, -0.2, 0.9), 0.055, 0.095), 0.07)  # nose, a little hooked
    d = smin(d, ell(p, (0, 0.02, 0.8), (0.06, 0.1, 0.07)), 0.05)
    d = smin(d, ell(m, (0.085, -0.22, 0.78), (0.06, 0.05, 0.08)), 0.04)
    d = smin(d, ell(m, (0.74, 0.0, -0.1), (0.07, 0.2, 0.13)), 0.04)  # ears
    d = smin(d, cap(p, (0, -0.6, -0.1), (0, -1.3, -0.2), 0.46, 0.5), 0.12)
    return d


def hair(p):
    x = np.abs(p[..., 0:1])
    m = np.concatenate([x, p[..., 1:]], -1)
    d = ell(p, (0, -0.72, 0.42), (0.42, 0.42, 0.34))  # beard
    d = smin(d, cap(p, (0, -0.8, 0.5), (0.05, -1.35, 0.56), 0.27, 0.06), 0.14)
    d = smin(d, cap(m, (0.4, -0.6, 0.24), (0.62, 0.12, 0.08), 0.14, 0.06), 0.14)
    d = smin(d, cap(m, (0.04, -0.345, 0.79), (0.3, -0.47, 0.64), 0.07, 0.035), 0.03)  # moustache
    d = smin(d, cap(m, (0.68, 0.2, -0.2), (0.62, -0.5, -0.3), 0.17, 0.13), 0.08)
    wave = np.sin(p[..., 0] * 34 + np.sin(p[..., 1] * 9) * 1.6) * np.sin(p[..., 1] * 7 + p[..., 0] * 5)
    return d + 0.013 * wave


def brows(p):
    m = np.concatenate([np.abs(p[..., 0:1]), p[..., 1:]], -1)
    return cap(m, (0.12, 0.23, 0.77), (0.42, 0.29, 0.56), 0.035, 0.028) + 0.008 * np.sin(p[..., 0] * 60 + p[..., 1] * 40)


def hat(p):
    d = smax(length(p[..., [0, 2]] - np.array([0, -0.12])) - (0.76 + 0.1 * (p[..., 1] - 0.6)), np.abs(p[..., 1] - 0.92) - 0.36, 0.06)
    return smin(d, cap(p, (-0.5, 0.56, 0.28), (0.5, 0.56, 0.28), 0.1, 0.1) + 0.12, 0.05)


def robe(p):
    d = ell(p, (0, -3.0, -0.35), (1.95, 1.62, 0.95))
    d = smin(d, cap(p, (-1.35, -2.2, -0.2), (-1.7, -3.9, 0.2), 0.52, 0.6), 0.3)
    d = smin(d, cap(p, (1.35, -2.2, -0.2), (1.6, -3.5, 0.25), 0.52, 0.55), 0.3)
    d = smin(d, cap(p, (1.6, -3.5, 0.25), (0.55, -3.45, 1.0), 0.5, 0.34), 0.2)  # the arm that holds the letter
    a = p[..., 0] * 5.2 + np.sin(p[..., 1] * 1.3) * 1.1 + p[..., 2]
    b = p[..., 0] * 11 - p[..., 1] * 3.0
    fade = np.clip((-1.6 - p[..., 1]) / 0.8, 0, 1)
    return d + fade * (0.075 * np.sin(a) + 0.02 * np.sin(b))


def stole(p):
    m = np.concatenate([np.abs(p[..., 0:1]), p[..., 1:]], -1)
    return smax(robe(p) - 0.05, np.abs(m[..., 0] - 0.5 - 0.05 * (p[..., 1] + 2)) - 0.2, 0.03)


def ruff(p):
    q = p - np.array([0, -1.32, 0.0])
    r = np.sqrt(q[..., 0] ** 2 + (q[..., 2] * 1.05) ** 2)
    a = np.arctan2(q[..., 0], q[..., 2])
    y = q[..., 1] + 0.28 * np.clip(r - 0.4, 0, 1) - 0.055 * np.sin(a * 26)
    return np.maximum(np.maximum(np.abs(y) - 0.075, r - 1.0), -(r - 0.3)) * 0.6


def hand(p):
    d = ell(p, (0.33, -3.36, 1.2), (0.26, 0.19, 0.15))
    for i in range(4):
        y = -3.24 - 0.1 * i
        d = smin(d, cap(p, (0.24, y, 1.3), (-0.06, y - 0.02, 1.4), 0.062, 0.05), 0.025)
    return smin(d, cap(p, (0.3, -3.2, 1.24), (0.02, -3.0, 1.36), 0.07, 0.052), 0.04)


def letter(p):
    q = turned(p - np.array([-0.18, -3.18, 1.32]), -0.25, 0.22)
    return np.max(np.abs(q) - np.array([0.42, 0.3, 0.012]), -1)


def chain(p):
    m = np.abs(p[..., 0])
    y = -1.75 - 1.05 * np.clip(1 - m / 0.85, 0, 1) ** 0.75
    on = np.sqrt((p[..., 1] - y) ** 2 + (robe(p) - 0.09) ** 2)
    link = 0.045 + 0.014 * np.sin(m * 46)
    d = np.where(m < 0.85, on - link, 9.0) * 0.6
    q = p - np.array([0, -2.92, 0.0])
    disc = np.maximum(np.sqrt(q[..., 0] ** 2 + q[..., 1] ** 2) - 0.19, np.abs(robe(p) - 0.09) - 0.05)
    return np.minimum(d, disc)


YAW, TILT = -0.5, 0.06
LOW = np.array([0, 0.34, 0])  # the hand rests below the medal
PARTS = [
    (lambda p: head(turned(p, YAW, TILT)), (0.80, 0.53, 0.38), 0.25),
    (lambda p: hair(turned(p, YAW, TILT)), (0.80, 0.77, 0.70), 0.05),
    (lambda p: brows(turned(p, YAW, TILT)), (0.62, 0.58, 0.52), 0.0),
    (lambda p: hat(turned(p, YAW, TILT)), (0.17, 0.075, 0.25), 0.15),
    (lambda p: robe(turned(p, YAW * 0.45)), (0.27, 0.085, 0.38), 0.3),
    (lambda p: stole(turned(p, YAW * 0.45)), (0.40, 0.17, 0.10), 0.3),
    (lambda p: ruff(turned(p, YAW * 0.45)), (0.88, 0.84, 0.74), 0.05),
    (lambda p: chain(turned(p, YAW * 0.45)), (0.86, 0.60, 0.20), 1.0),
    (lambda p: hand(p + LOW), (0.78, 0.52, 0.38), 0.2),
    (lambda p: letter(p + LOW), (0.90, 0.84, 0.68), 0.05),
]


def field(p):
    return np.stack([f(p) for f, _, _ in PARTS], -1)


def march(o, d, far, steps, cut=0.004):
    t = np.zeros(len(o))
    live = np.arange(len(o))
    for _ in range(steps):
        s = field(o[live] + d[live] * t[live, None]).min(-1)
        t[live] += s * 0.75
        live = live[(s > cut) & (t[live] < far)]
        if len(live) == 0:
            break
    return t


def bust(w, h):
    x = (np.arange(w) + 0.5) / w * 2 - 1
    y = 1 - (np.arange(h) + 0.5) / h * 2
    gx, gy = np.meshgrid(x, y)
    o = np.stack([gx * 2.05, gy * 2.05 * h / w - 1.45, np.full_like(gx, 8.0)], -1).reshape(-1, 3)
    d = np.zeros_like(o)
    d[:, 2] = -1
    t = march(o, d, 11.0, 90)
    hit = t < 10.0
    p = (o + d * t[:, None])[hit]
    which = field(p).argmin(-1)
    n = np.zeros_like(p)
    for i in range(3):
        e = np.zeros(3)
        e[i] = 0.006
        n[:, i] = field(p + e).min(-1) - field(p - e).min(-1)
    n /= length(n)[:, None] + 1e-9
    sun = np.array([-0.62, 0.55, 0.56])
    sun /= np.linalg.norm(sun)
    s = march(p + n * 0.05, np.tile(sun, (len(p), 1)), 4.0, 36, 0.006)
    lit = np.clip(n @ sun, 0, 1) * np.clip((s - 3.0) / 0.9, 0, 1)
    ao = np.clip(field(p + n * 0.22).min(-1) / 0.22, 0, 1) * 0.6 + 0.4
    tone = np.array([c for _, c, _ in PARTS])[which]
    gloss = np.array([g for _, _, g in PARTS])[which]
    # a face is not one colour: warm at cheek, nose and ear, grey at the jaw
    q = turned(p, YAW, TILT)
    skin = which == 0
    warm = np.exp(-(((np.abs(q[:, 0]) - 0.36) / 0.2) ** 2 + ((q[:, 1] + 0.16) / 0.17) ** 2)) + np.exp(-((q[:, 0] / 0.12) ** 2 + ((q[:, 1] + 0.18) / 0.12) ** 2))
    tone = np.where(skin[:, None], tone * (1 + warm[:, None] * np.array([0.1, -0.2, -0.24])), tone)
    ex, ey = np.abs(q[:, 0]) - 0.265, q[:, 1] - 0.07
    front = skin & (q[:, 2] > 0.4)
    ball = front & ((ex / 0.105) ** 2 + (ey / 0.042) ** 2 < 1)
    iris = ball & (((np.abs(q[:, 0]) - 0.265 + np.sign(q[:, 0]) * 0.02) ** 2 + (ey - 0.006) ** 2) < 0.041 ** 2)
    rim = front & ~ball & ((ex / 0.125) ** 2 + (ey / 0.06) ** 2 < 1)
    tone[ball] = (0.66, 0.6, 0.52)
    tone[rim] *= 0.42
    tone[iris] = (0.07, 0.045, 0.03)
    lips = front & (np.abs(q[:, 0]) < 0.15) & (np.abs(q[:, 1] + 0.47) < 0.03)
    tone[lips] = (0.5, 0.2, 0.16)
    # writing and a seal on the letter
    v = turned(p + LOW - np.array([-0.18, -3.18, 1.32]), -0.25, 0.22)
    page = which == 9
    ink = page & (np.abs(((v[:, 1] + 0.3) * 13) % 1 - 0.5) < 0.16) & (np.abs(v[:, 0]) < 0.33) & (v[:, 1] > -0.08) & (np.sin(v[:, 0] * 60 + np.floor((v[:, 1] + 0.3) * 13) * 2.1) > -0.75)
    tone[ink] *= 0.45
    tone[page & ((v[:, 0] + 0.2) ** 2 + (v[:, 1] + 0.17) ** 2 < 0.075 ** 2)] = (0.55, 0.07, 0.06)
    half = sun + np.array([0, 0, 1.0])
    half /= np.linalg.norm(half)
    shine = np.clip(n @ half, 0, 1) ** 26 * gloss * np.clip((s - 3.0) / 0.9, 0, 1)
    sky = 0.5 + 0.5 * n[:, 1]
    c = tone * (lit[:, None] * np.array([1.55, 1.36, 1.05]) + ao[:, None] * (0.10 + 0.09 * sky[:, None]) * np.array([0.9, 0.86, 1.0])) + shine[:, None] * np.array([0.8, 0.7, 0.5])
    glint = front & (((q[:, 0] - np.sign(q[:, 0]) * 0.265 + 0.03) ** 2 + (ey - 0.022) ** 2) < 0.013 ** 2)
    c[glint] = 0.9
    # behind: umber, lighter where the window falls
    out = np.empty((w * h, 3))
    fall = np.exp(-(((gx - 0.42) / 0.75) ** 2 + ((gy - 0.3) / 0.7) ** 2)).reshape(-1, 1)
    out[:] = np.array([0.055, 0.042, 0.036]) + fall * np.array([0.115, 0.085, 0.058])
    out[hit] = c
    return out.reshape(h, w, 3), hit.reshape(h, w)


def blur(a, r):
    n = int(r * 3) + 1
    k = np.exp(-0.5 * (np.arange(-n, n + 1) / r) ** 2)
    k /= k.sum()
    for axis in (0, 1):
        pad = [(n, n) if i == axis else (0, 0) for i in (0, 1)]
        a = np.apply_along_axis(np.convolve, axis, np.pad(a, pad, mode="reflect"), k, "valid")
    return a


def dabs(img, passes):
    """Lay strokes over the picture along its forms, large ones first."""
    from math import atan2, cos, sin
    from PIL import ImageDraw
    k = 2
    src = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    out = src.filter(ImageFilter.GaussianBlur(7)).resize((W * k, H * k))
    lum = blur(img.mean(-1), 2.0)
    gy, gx = np.gradient(lum)
    for size, count, need in passes:
        soft = np.asarray(src.filter(ImageFilter.GaussianBlur(size * 0.35)))
        near = np.asarray(out.resize((W, H), Image.BOX)).astype(float)
        off = np.abs(near - soft).mean(-1)
        pen = ImageDraw.Draw(out)
        xs, ys = rng.integers(0, W, count), rng.integers(0, H, count)
        for x, y in zip(xs, ys):
            if off[y, x] < need:
                continue
            g = np.hypot(gx[y, x], gy[y, x])
            a = atan2(gy[y, x], gx[y, x]) + np.pi / 2 if g > 0.002 else 0.9 + rng.normal(0, 0.5)
            l = size * rng.uniform(1.0, 2.3)
            c = np.clip(soft[y, x] * rng.uniform(0.93, 1.07) + rng.normal(0, 2.0, 3), 0, 255).astype(int)
            dx, dy = cos(a) * l * 0.5, sin(a) * l * 0.5
            pen.line([((x - dx) * k, (y - dy) * k), ((x + dx) * k, (y + dy) * k)], tuple(c), max(1, int(size * k * 0.62)))
    return np.asarray(out.resize((W, H), Image.LANCZOS)) / 255.0


def cracks():
    """Edges of a fine cell pattern, stretched as canvas stretches."""
    n = 1500
    pts = np.stack([rng.uniform(0, W, n), rng.uniform(0, H, n)], -1)
    small = np.zeros((H, W), np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    wob = blur(rng.normal(0, 1, (H, W)), 5) * 26
    for r in range(0, H, 32):
        a = np.stack([xx[r:r + 32] + wob[r:r + 32], yy[r:r + 32] * 0.8 + wob[r:r + 32] * 0.6 + 0.1 * H], -1).reshape(-1, 2)
        keep = pts[np.abs(pts[:, 1] - (r * 0.8 + 0.1 * H + 13)) < 90]
        d = np.sort(np.linalg.norm(a[:, None] - keep[None], axis=-1), axis=-1)
        small[r:r + 32] = (d[:, 1] - d[:, 0]).reshape(-1, W)
    patchy = np.clip(blur(rng.normal(0, 1, (H, W)), 34) * 34 + 0.35, 0, 1)
    return np.clip(1 - small / 1.1, 0, 1) * patchy


def main(path):
    img, _ = bust(W, H)
    img = np.clip(img, 0, None)
    img = (img / (1 + img * 0.22)) ** (1 / 1.9)
    img = dabs(img, [(26, 1500, 0), (13, 7000, 3), (6.5, 26000, 4), (3.2, 60000, 6)])
    weave = 0.5 + 0.25 * np.sin(np.arange(W) * np.pi * 0.66)[None] + 0.25 * np.sin(np.arange(H) * np.pi * 0.66)[:, None]
    img *= (0.975 + 0.05 * weave)[..., None]
    y, x = np.mgrid[0:H, 0:W]
    edge = np.clip(1.12 - 0.62 * (np.abs(x / W - 0.5) * 2) ** 3 - 0.5 * (np.abs(y / H - 0.46) * 2) ** 3, 0.3, 1)
    grime = 0.92 + 0.6 * blur(rng.normal(0, 1, (H, W)), 24)
    img = img * edge[..., None] * np.clip(grime, 0.8, 1.05)[..., None]
    img = img * np.array([1.02, 0.955, 0.80]) + np.array([0.018, 0.012, 0.0])  # yellowed varnish
    img *= (1 - 0.42 * cracks())[..., None]
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(path, optimize=True)


if __name__ == "__main__":
    main(sys.argv[1])
