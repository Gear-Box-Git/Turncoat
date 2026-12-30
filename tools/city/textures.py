"""Paints every city texture: a 16 layer PBR set (two 4x4 sheets), noise and foliage.
   python3 tools/city/textures.py [layer names]    repaints only those layers when named"""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from noise import *

OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/city/tex")
N = 1024


def pack(col, h, rough, strength, ao=None):
    nm = normal(h, strength)
    ao = cavity(h) if ao is None else ao
    a = np.concatenate([np.clip(col, 0, 1), h[..., None]], -1)
    b = np.stack([nm[..., 0] * .5 + .5, nm[..., 1] * .5 + .5, np.clip(rough, 0.02, 1), ao], -1)
    return a, b


def specks(n, count, seed, rmin, rmax):
    f, _, i = cells(n, count, seed)
    r = np.random.default_rng(seed + 5).uniform(rmin, rmax, count)[i]
    return smooth(1.0, 0.6, f / r)


def cracks(seed, count, width, warp=.09):
    _, e, _ = cells(N, count, seed, warp=warp)
    e = e + .004 * (fbm(N, .03, seed + 3) - .5)
    keep = smooth(.45, .62, fbm(N, .22, seed + 4, 3))
    return smooth(width, 0.0, e) * keep


def plaster():
    """3 m of wall: hairline cracks a pixel or two wide, sand grain and trowel sweeps."""
    big, mid, fine = fbm(N, .4, 1), fbm(N, .08, 2), fbm(N, .008, 3, 3)
    trowel = fbm(N, .1, 4, 4, aspect=(.35, 1.6))
    cr = cracks(11, 34, .0011, .12)
    pits = specks(N, 1600, 6, .0006, .0016) * (fbm(N, .2, 7) > .5)
    h = .55 + .16 * (big - .5) + .2 * (trowel - .5) + .1 * (mid - .5) + .1 * (fine - .5)
    h = h - .1 * cr - .05 * pits
    t = np.clip(.5 + .4 * (big - .5) + .4 * (mid - .5) + .3 * (fine - .5) + .15 * (trowel - .5), 0, 1)
    col = ramp(t, [(0, "c8beae"), (.35, "dcd3c3"), (.65, "e9e2d4"), (1, "f3eee4")])
    col = col * (1 - .16 * cr - .07 * pits)[..., None]
    return pack(col, np.clip(h, 0, 1), .88 + .08 * (mid - .5), 11)


def brick():
    d, ids, _, fy = bricks(N, 16, 5, .0042, 21, .0035)
    fine, mid, chip = fbm(N, .02, 22, 4), fbm(N, .1, 23), fbm(N, .04, 24, 3)
    d = d - .006 * np.clip(chip - .62, 0, 1) * 2.4
    face = smooth(-.0015, .0035, d)
    h = face * (.62 + .16 * ids[..., 1] + .16 * (fine - .5)) + (1 - face) * (.28 + .16 * (fine - .5))
    t = np.clip(ids[..., 0] * .75 + .3 * (mid - .3), 0, 1)
    b = ramp(t, [(0, "7c3a2a"), (.3, "a04d35"), (.6, "b8603f"), (.85, "c97a55"), (1, "d09a78")])
    b = b * (.8 + .35 * fine)[..., None]
    lime = smooth(.6, .85, fbm(N, .12, 25)) * .45
    b = b * (1 - lime[..., None]) + np.array([.82, .77, .69]) * lime[..., None]
    m = ramp(fine, [(0, "a2968a"), (1, "cfc3b1")])
    col = b * face[..., None] + m * (1 - face[..., None])
    return pack(col, np.clip(h, 0, 1), .88 - .1 * face * fine, 22)


def stone():
    big, mid, fine = fbm(N, .35, 31), fbm(N, .07, 32), fbm(N, .008, 33, 2)
    tool = fbm(N, .03, 34, 3, aspect=(2.4, .3))
    pits = specks(N, 1900, 35, .0006, .0018)
    h = .6 + .16 * (mid - .5) + .1 * (tool - .5) + .1 * (fine - .5) - .12 * pits
    t = np.clip(.5 + .6 * (big - .5) + .4 * (mid - .5) + .2 * (fine - .5), 0, 1)
    col = ramp(t, [(0, "a89d8b"), (.4, "cfc4b0"), (.7, "e0d7c5"), (1, "ece5d6")])
    lichen = smooth(.7, .82, fbm(N, .06, 36, 4)) * .35
    col = col * (1 - lichen[..., None]) + np.array([.55, .53, .44]) * lichen[..., None]
    return pack(col * (1 - .16 * pits)[..., None], np.clip(h, 0, 1), .8 + .12 * (fine - .5), 12)


def setts(ny, nx, gap, radius, seed, wobble):
    """Rows of rounded blocks of uneven width. Distance into the block and its random numbers."""
    rng = np.random.default_rng(seed)
    u, v = grid(N)
    u = u + wobble * (fbm(N, .06, seed + 1) - .5) * 2
    v = (v + wobble * (fbm(N, .06, seed + 2) - .5) * 2) % 1
    row = np.floor(v * ny).astype(int) % ny
    d, ids = np.zeros((N, N), np.float32), np.zeros((N, N, 4), np.float32)
    for r in range(ny):
        m = row == r
        w = rng.uniform(.72, 1.28, nx)
        edge = np.concatenate([[0], np.cumsum(w / w.sum())])
        x = (u[m] + rng.random()) % 1
        k = np.clip(np.searchsorted(edge, x, side="right") - 1, 0, nx - 1)
        hw, hh = (edge[k + 1] - edge[k]) / 2, .5 / ny
        px, py = np.abs(x - (edge[k + 1] + edge[k]) / 2), np.abs(v[m] - (r + .5) / ny)
        rad = radius * (.6 + .8 * rng.random(nx))[k]
        qx, qy = px - (hw - gap - rad), py - (hh - gap - rad)
        d[m] = rad - np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - np.minimum(np.maximum(qx, qy), 0)
        ids[m] = rng.random((nx, 4)).astype(np.float32)[k]
    return d, ids


def cobbles():
    """2.4 m of worn setts, 10 to 18 cm, bedded in sand that nearly fills the joints."""
    d, rng = setts(20, 16, .0014, .011, 41, .0035)
    fine, mid = fbm(N, .012, 43, 3), fbm(N, .2, 44)
    top = smooth(-.0012, .0016, d)
    dome = np.sqrt(smooth(-.001, .016, d)) * (.8 + .2 * rng[..., 0])
    h = .3 + .55 * dome * top + .1 * (fine - .5)
    t = np.clip(rng[..., 1] * .75 + .35 * (fine - .3), 0, 1)
    s = ramp(t, [(0, "77706a"), (.35, "8b847b"), (.7, "a0978b"), (1, "b5aa9a")])
    s = s * (.86 + .14 * smooth(0, .008, d))[..., None]
    g = ramp(fine * .6 + mid * .4, [(0, "655b4d"), (.6, "7a6e5c"), (1, "857a64")])
    col = s * top[..., None] + g * (1 - top[..., None])
    return pack(col, np.clip(h, 0, 1), .84 - .2 * top * smooth(.5, .95, dome), 13, np.clip(cavity(h), .62, 1))


def clay():
    big, mid, fine = fbm(N, .3, 51), fbm(N, .06, 52), fbm(N, .01, 53, 3)
    run = fbm(N, .05, 54, 4, aspect=(2.5, .5))
    lich = smooth(.7, .84, fbm(N, .035, 55, 4) * .7 + fbm(N, .3, 56) * .3)
    pits = specks(N, 700, 57, .001, .006) * .7
    h = .6 + .14 * (mid - .5) + .16 * (fine - .5) + .1 * lich - .3 * pits
    t = np.clip(.5 + .7 * (big - .5) + .5 * (run - .5) + .3 * (fine - .5), 0, 1)
    col = ramp(t, [(0, "a89c93"), (.4, "cfc4ba"), (.75, "e6ddd2"), (1, "f4ece2")])
    col = col * (1 - .35 * pits)[..., None]
    col = col * (1 - .5 * lich[..., None]) + np.array([.62, .62, .5]) * .5 * lich[..., None]
    return pack(col, np.clip(h, 0, 1), .78 + .16 * (mid - .5) + .1 * lich, 10)


def slate():
    st = np.random.default_rng(60).random(10) * .5
    d, ids, _, fy = bricks(N, 10, 6, .0025, 61, .004, .5, st)
    fine, mid = fbm(N, .012, 62, 3), fbm(N, .12, 63)
    layer = fbm(N, .05, 64, 4, aspect=(.5, 1.6))
    face = smooth(-.001, .003, d)
    tilt = (1 - fy) * .16 * ids[..., 3]
    h = face * (.55 + .18 * ids[..., 1] + tilt + .14 * (layer - .5) + .06 * (fine - .5)) + (1 - face) * .15
    t = np.clip(ids[..., 0] * .75 + .35 * (mid - .3), 0, 1)
    s = ramp(t, [(0, "7f7a76"), (.35, "989089"), (.7, "aba196"), (1, "c2b5a4")])
    col = s * (.86 + .28 * layer)[..., None]
    moss = smooth(.62, .8, mid) * (1 - face * .75)
    col = col * (.3 + .7 * face[..., None])
    col = col * (1 - .6 * moss[..., None]) + np.array([.36, .37, .24]) * .6 * moss[..., None]
    return pack(col, np.clip(h, 0, 1), .8 - .16 * face * layer, 20)


def grain(seed, ny, knots=True):
    """Boards running along u, stacked in v."""
    u, v = grid(N)
    row = np.floor(v * ny).astype(int) % ny
    fy = v * ny - np.floor(v * ny)
    r = np.random.default_rng(seed).random((ny, 4)).astype(np.float32)[row]
    ln = fbm(N, .05, seed + 1, 5, aspect=(.12, 5.0))
    fibre = fbm(N, .012, seed + 2, 3, aspect=(.25, 9.0))
    wob = fbm(N, .2, seed + 3, 3)
    ring = .5 + .5 * np.sin((v * ny * 5 + wob * 5 + r[..., 1] * 9) * 2 * np.pi)
    d = np.minimum(fy, 1 - fy) / ny
    return ln * .5 + fibre * .3 + ring * .2, fibre, r, d


def planks():
    g, fibre, r, d = grain(71, 8)
    face = smooth(.0004, .0026, d)
    split = smooth(.78, .9, fbm(N, .03, 75, 3, aspect=(.12, 6.))) * .8
    h = (.45 + .55 * face) * (.6 + .12 * r[..., 0] + .22 * (g - .5) + .1 * (fibre - .5) - .35 * split)
    t = np.clip(.15 + .6 * g + .35 * (r[..., 2] - .4), 0, 1)
    col = ramp(t, [(0, "4c392a"), (.35, "7c6048"), (.65, "a18467"), (1, "c4ad90")])
    grey = (.25 + .45 * fbm(N, .25, 76))[..., None]
    col = col * (1 - grey) + col.mean(-1, keepdims=True) * np.array([1.03, 1.0, .95]) * grey
    col = col * (.58 + .42 * face)[..., None] * (1 - .32 * split)[..., None]
    return pack(col, np.clip(h, 0, 1), .84 + .1 * (fibre - .5), 16)


def paint():
    """Near white so it can be tinted; alpha channel (height) drops where paint has peeled."""
    g, fibre, r, _ = grain(81, 4)
    m = fbm(N, .05, 85, 5) * .55 + fbm(N, .02, 86, 4, aspect=(.25, 3.)) * .45
    peel = smooth(.66, .7, m)
    brush = fbm(N, .01, 87, 3, aspect=(.3, 6.))
    h = (1 - peel) * (.62 + .1 * (brush - .5) + .08 * (g - .5)) + peel * (.3 + .16 * (g - .5))
    pc = ramp(np.clip(.4 + .6 * fbm(N, .2, 88) + .2 * (brush - .5), 0, 1), [(0, "cfcac0"), (1, "fbf8f2")])
    wc = ramp(g, [(0, "6b5442"), (.6, "9c8469"), (1, "bfa98c")])
    col = pc * (1 - peel[..., None]) + wc * peel[..., None]
    return pack(col, np.clip(h, 0, 1), .55 + .3 * peel + .1 * (brush - .5), 14)


def linen():
    u, v = grid(N)
    k = 96
    wu = .05 * (fbm(N, .08, 91, 3) - .5)
    a = np.sin((u + wu * .1) * np.pi * k * 2) ** 2
    b = np.sin((v + wu * .1) * np.pi * k * 2) ** 2
    chk = (np.floor(u * k * 2) + np.floor(v * k * 2)) % 2
    th = np.where(chk > 0, a, b)
    slub = fbm(N, .01, 92, 2, aspect=(.4, 8.)) * .5 + fbm(N, .01, 93, 2, aspect=(8., .4)) * .5
    h = np.clip(.25 + .5 * th + .35 * (slub - .5), 0, 1)
    col = ramp(np.clip(.3 + .5 * th + .5 * (slub - .5), 0, 1), [(0, "c9c2b4"), (1, "ffffff")])
    return pack(col, h, .9 - .1 * th, 7)


def rope():
    u, v = grid(N)
    s = np.abs(np.sin((u * 4 + v * 4) * np.pi))
    f = .5 + .5 * np.sin((u * 60 - v * 22) * 2 * np.pi + 5 * fbm(N, .1, 101))
    h = np.clip(s ** .6 * .75 + .15 * f + .1 * fbm(N, .01, 102, 2), 0, 1)
    col = ramp(np.clip(h * .8 + .2 * fbm(N, .1, 103), 0, 1), [(0, "4a3a26"), (.5, "a2855a"), (1, "d5bd90")])
    return pack(col, h, .92 * np.ones_like(h), 16)


def brass():
    big, sc = fbm(N, .25, 111), fbm(N, .01, 112, 3, aspect=(.3, 7.))
    dent = fbm(N, .09, 113, 3)
    h = .5 + .25 * (dent - .5) + .06 * (sc - .5)
    tar = smooth(.6, .85, big * .6 + fbm(N, .05, 114) * .4)
    col = ramp(np.clip(.6 + .4 * (big - .5), 0, 1), [(0, "b07a2c"), (.6, "e0ae4c"), (1, "f4cf78")])
    col = col * (1 - .6 * tar[..., None]) + np.array([.36, .27, .13]) * .6 * tar[..., None]
    return pack(col, h, .24 + .3 * tar + .1 * sc, 5)


def iron():
    big, fine = fbm(N, .15, 121), fbm(N, .015, 122, 3)
    rust = smooth(.55, .75, big * .6 + fine * .4)
    h = .5 + .3 * (fine - .5) + .15 * rust * fine
    base = ramp(fine, [(0, "232324"), (1, "46423f")])
    rc = ramp(fine, [(0, "4a2716"), (.6, "7d4524"), (1, "a5653a")])
    col = base * (1 - .75 * rust[..., None]) + rc * .75 * rust[..., None]
    return pack(col, np.clip(h, 0, 1), .5 + .4 * rust, 9)


def soil():
    f, e, i = cells(N, 1400, 131, warp=.03)
    r = np.random.default_rng(132).random(1400).astype(np.float32)[i]
    fine = fbm(N, .02, 133, 4)
    clod = np.sqrt(smooth(.0, .012, e)) * (.4 + .6 * r)
    h = np.clip(.65 * clod + .35 * fine, 0, 1)
    col = ramp(np.clip(h * .7 + .3 * r, 0, 1), [(0, "1f150e"), (.5, "4a3524"), (1, "7a5c42")])
    return pack(col, h, .95 * np.ones_like(h), 18)


def screed():
    """Limewashed flat roof: pale, patched, water stained."""
    big, mid, fine = fbm(N, .45, 141), fbm(N, .1, 142), fbm(N, .01, 143, 3)
    stain = smooth(.45, .5, big) * smooth(.62, .5, big)
    cr = cracks(145, 9, .003, .05)
    h = .55 + .15 * (mid - .5) + .1 * (fine - .5) - .3 * cr
    t = np.clip(.55 + .6 * (big - .5) + .35 * (mid - .5) + .15 * (fine - .5) - .22 * stain, 0, 1)
    col = ramp(t, [(0, "9c917f"), (.4, "c4b9a5"), (.75, "d8cfbd"), (1, "e8e1d2")]) * (1 - .5 * cr)[..., None]
    return pack(col, np.clip(h, 0, 1), .88 + .08 * (fine - .5), 9)


def flags():
    st = np.random.default_rng(150).random(5) * .4
    d, ids, _, _ = bricks(N, 5, 4, .0012, 151, .003, .4, st)
    fine, mid = fbm(N, .01, 152, 3), fbm(N, .1, 153)
    face = smooth(-.0008, .0016, d)
    worn = smooth(0, .02, d)
    h = face * (.5 + .1 * worn + .08 * ids[..., 1] + .16 * (mid - .5) + .08 * (fine - .5)) + (1 - face) * (.34 + .1 * fine)
    t = np.clip(ids[..., 0] * .5 + .5 * (mid - .1) + .15 * (fine - .5), 0, 1)
    col = ramp(t, [(0, "91877a"), (.4, "a89d8c"), (.75, "bbb09d"), (1, "cbc1ae")])
    col = col * (.66 + .34 * face)[..., None] * (.94 + .06 * worn)[..., None]
    return pack(col, np.clip(h, 0, 1), .8 - .1 * face * mid, 13, np.clip(cavity(h), .62, 1))


def wicker():
    u, v = grid(N)
    k = 12
    row = np.floor(v * k * 2)
    wave = np.sin(u * k * np.pi * 2 + (row % 2) * np.pi)
    fy = v * k * 2 - row
    rod = np.sqrt(np.clip(1 - (fy * 2 - 1) ** 2, 0, 1))
    h = np.clip(rod * (.5 + .4 * wave), 0, 1)
    fine = fbm(N, .01, 161, 3, aspect=(.3, 6.))
    col = ramp(np.clip(h * .8 + .3 * (fine - .4), 0, 1), [(0, "2e1f10"), (.4, "85602f"), (.8, "b98f51"), (1, "d9b67c")])
    return pack(col, h, .75 * np.ones_like(h), 14)


LAYERS = [plaster, brick, stone, cobbles, clay, slate, planks, paint, linen, rope, brass, iron, soil, screed, flags, wicker]


def noise_map(n=512):
    """R large fbm, G medium fbm, B crack web, A vertical streaks."""
    _, e, _ = cells(n, 26, 201, warp=.12)
    web = 1 - smooth(0, .012, e)
    return np.stack([fbm(n, .3, 202, 6), fbm(n, .09, 203, 5), web, fbm(n, .05, 204, 4, aspect=(6., .35))], -1)


def save(a, name):
    p = os.path.join(OUT, name)
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(p, compress_level=7)
    print(name, os.path.getsize(p) // 1024, "KB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]
    A, B = np.zeros((4 * N, 4 * N, 4), np.float32), np.zeros((4 * N, 4 * N, 4), np.float32)
    if only:
        A, B = (np.asarray(Image.open(os.path.join(OUT, n)), np.float32) / 255 for n in ("city_albedo.png", "city_surface.png"))
        A, B = A.copy(), B.copy()
    for i, f in enumerate(LAYERS):
        if only and f.__name__ not in only:
            continue
        y, x = divmod(i, 4)
        A[y * N:(y + 1) * N, x * N:(x + 1) * N], B[y * N:(y + 1) * N, x * N:(x + 1) * N] = f()
    save(A, "city_albedo.png")
    save(B, "city_surface.png")
    if not only:
        save(noise_map(), "city_noise.png")
    os.makedirs("/tmp/city-art", exist_ok=True)
    Image.fromarray((A[::2, ::2, :3] * 255).astype(np.uint8)).save("/tmp/city-art/albedo.jpg")
    Image.fromarray((B[::2, ::2, :3] * 255).astype(np.uint8)).save("/tmp/city-art/surface.jpg")
