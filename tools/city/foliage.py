"""Paints the foliage atlas: 4x4 cells of real leaf outlines layered back to front.
   python3 tools/city/foliage.py
Cells: 0-1 ivy clumps, 2 hanging ivy, 3 vine, 4 oak sprig, 5 oak crown, 6 olive, 7 cypress,
8 box hedge, 9 grass, 10 geranium, 11 herbs, 12 lemon, 13 roots, 14 lavender, 15 dry leaves."""
import os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt

OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/city/tex")
S = 1024  # painted cell, halved on save


def outline(kind, k=60):
    """Half outline points (x across, y along 0..1) mirrored into a leaf."""
    t = np.linspace(0, 1, k)
    if kind == "ivy":
        pts = [(0, 0), (.16, -.1), (.42, -.04), (.5, .14), (.36, .28), (.3, .36), (.4, .5), (.26, .6), (.16, .72), (0, 1)]
    elif kind == "vine":
        pts = [(0, .02), (.18, -.12), (.42, -.08), (.4, .06), (.56, .16), (.5, .3), (.4, .36), (.5, .52), (.42, .62), (.28, .6), (.2, .76), (.1, .84), (0, 1)]
    elif kind == "oak":
        w = .26 * np.sin(np.pi * t ** .8) * (1 + .38 * np.sin(t * 2 * np.pi * 4 - 1)) + .015
        pts = list(zip(w, t))
    elif kind == "round":
        pts = list(zip(.42 * np.sin(np.pi * t ** .9) ** .6 * (1 + .06 * np.sin(t * 40)), t))
    elif kind == "blade":
        pts = list(zip(.035 * (1 - t) ** .6 + .002, t))
    elif kind == "olive":
        pts = list(zip(.13 * np.sin(np.pi * t) ** .8, t))
    else:  # lance
        pts = list(zip(.23 * np.sin(np.pi * t ** .85) ** .9, t))
    p = np.array(pts, float)
    return np.concatenate([p, (p * [-1, 1])[::-1]])


class Cell:
    def __init__(self, seed):
        self.im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        self.dr = ImageDraw.Draw(self.im)
        self.nm = Image.new("RGB", (S, S), (128, 128, 255))
        self.nd = ImageDraw.Draw(self.nm)
        self.r = np.random.default_rng(seed)

    def leaf(self, kind, x, y, size, ang, base, tip, light=1.0, fold=.5):
        """Two halves shaded apart by the fold, with midrib and side veins."""
        o = outline(kind) * size
        sq = self.r.uniform(.72, 1.0)
        o[:, 0] *= sq
        bend = self.r.uniform(-.18, .18) * size
        o[:, 0] += bend * (o[:, 1] / size) ** 2
        c, s = np.cos(ang), np.sin(ang)
        rot = np.array([[c, s], [-s, c]])
        P = o @ rot + [x, y]
        n = len(P) // 2
        rib = np.stack([bend * np.linspace(0, 1, 12) ** 2, np.linspace(0, 1, 12) * size], 1) @ rot + [x, y]
        b, t = np.array(base, float), np.array(tip, float)
        mixc = lambda f, l: tuple(int(v) for v in np.clip((b * (1 - f) + t * f) * l * light, 0, 255)) + (255,)
        lit = [1.12, .84] if self.r.random() < .5 else [.86, 1.1]
        for side, half in enumerate((P[:n], P[n:][::-1])):
            self.dr.polygon([tuple(q) for q in half] + [tuple(q) for q in rib[::-1]], fill=mixc(self.r.uniform(.2, .8), lit[side]))
            d = (1 if side == 0 else -1) * fold
            nx, ny = d * c, -d * s
            self.nd.polygon([tuple(q) for q in half] + [tuple(q) for q in rib[::-1]],
                            fill=(int(128 + 110 * nx), int(128 - 110 * ny), 215))
        if size > 40:
            vein = mixc(1, 1.25)
            self.dr.line([tuple(q) for q in rib], fill=vein, width=max(1, int(size * .018)))
            if kind not in ("blade", "olive"):
                for i in range(2, 10, 2):
                    for sd in (P[:n], P[n:][::-1]):
                        q = sd[min(n - 1, int(n * (i + 2) / 12))]
                        e = rib[i] * .3 + q * .7
                        self.dr.line([tuple(rib[i]), tuple(e)], fill=vein, width=max(1, int(size * .009)))

    def stem(self, pts, w0, w1, col):
        for i in range(len(pts) - 1):
            w = w0 + (w1 - w0) * i / len(pts)
            self.dr.line([tuple(pts[i]), tuple(pts[i + 1])], fill=tuple(col) + (255,), width=max(1, int(w)))

    def scatter(self, kind, count, size, base, tip, box=(.5, .5, .4, .4), hang=0.0, dark=.5):
        for i in range(count):
            f = i / count
            a, d = self.r.uniform(0, 2 * np.pi), np.sqrt(self.r.random()) * (1.02 - .3 * f)
            x, y = S * (box[0] + box[2] * d * np.cos(a)), S * (box[1] + box[3] * d * np.sin(a))
            ang = self.r.uniform(-1.2, 1.2) if hang else a + self.r.uniform(-.9, .9)
            if not hang:
                ang = np.arctan2(np.cos(a), np.sin(a)) + self.r.uniform(-.9, .9)
            z = size * self.r.uniform(.6, 1.1)
            self.leaf(kind, x, y - z * .4, z, ang, base, tip, dark + (1.05 - dark) * f)

    def branch(self, kind, x, y, ang, length, nleaf, size, base, tip, bark, curl=.6, light=1.0):
        pts, a = [np.array([x, y], float)], ang
        for _ in range(14):
            a += self.r.uniform(-.12, .12) * curl
            pts.append(pts[-1] + length / 14 * np.array([np.sin(a), np.cos(a)]))
        self.stem(pts, size * .09 + 2, 2, bark)
        for i in range(nleaf):
            f = (i + .6) / nleaf
            p = pts[min(14, int(f * 14))]
            sd = 1 if i % 2 else -1
            self.leaf(kind, *p, size * self.r.uniform(.7, 1.1) * (1.1 - .4 * f), a + sd * self.r.uniform(.5, 1.2), base, tip, light * self.r.uniform(.8, 1.1))
        self.leaf(kind, *pts[-1], size * .8, a, base, tip, light)


def paint(i):
    c = Cell(300 + i)
    r = c.r
    G = lambda a, b: (a, b)
    ivy = ((34, 58, 24), (104, 138, 58))
    if i in (0, 1):
        c.scatter("ivy", 95 if i == 0 else 60, 190, *ivy, box=(.5, .5, .42, .42), hang=1, dark=.42)
    elif i == 2:
        for k in range(7):
            c.branch("ivy", S * (.12 + .125 * k), 0, r.uniform(-.1, .1), S * r.uniform(.6, .93), 16, 125, *ivy, (70, 54, 34), light=.75 + .05 * k)
    elif i == 3:
        c.scatter("vine", 34, 290, (48, 74, 26), (140, 160, 66), box=(.5, .5, .38, .4), hang=1, dark=.45)
    elif i in (4, 5):
        cnt = 11 if i == 4 else 20
        for k in range(cnt):
            a = 2 * np.pi * k * .618
            c.branch("oak", S * .5, S * .5, a, S * r.uniform(.3, .44), 12, 150, (44, 66, 28), (120, 142, 58), (82, 64, 44), light=.55 + .5 * k / cnt)
    elif i == 6:
        for k in range(15):
            c.branch("olive", S * .5, S * .52, 2 * np.pi * k * .618, S * r.uniform(.3, .45), 18, 120, (78, 92, 62), (158, 168, 128), (104, 92, 76), light=.6 + .45 * k / 15)
    elif i == 7:
        for k in range(26):
            c.branch("blade", S * (.5 + r.uniform(-.16, .16)), S * (.95 - .75 * (k % 13) / 13), np.pi + r.uniform(-.75, .75), S * r.uniform(.14, .26), 34, 85, (24, 42, 26), (74, 98, 52), (58, 50, 34), light=.6 + .45 * k / 26)
    elif i == 8:
        c.scatter("round", 620, 62, (36, 62, 24), (112, 146, 56), box=(.5, .5, .47, .47), dark=.38)
    elif i == 9:
        for k in range(110):
            c.leaf("blade", S * r.uniform(.12, .88), S * .99, S * r.uniform(.35, .92), np.pi + r.uniform(-.45, .45), (62, 84, 34), (158, 160, 82), .55 + .5 * k / 110)
    elif i == 10:
        c.scatter("round", 70, 175, (52, 84, 34), (118, 148, 66), box=(.5, .62, .42, .32), dark=.45)
        for k in range(16):
            x, y = S * r.uniform(.14, .86), S * r.uniform(.1, .5)
            c.stem([np.array([x, y]), np.array([x * .8 + S * .1, S * .7])], 5, 4, (92, 118, 58))
            for q in range(26):
                a = r.uniform(0, 6.28); d = 62 * np.sqrt(r.random())
                c.leaf("round", x + d * np.cos(a), y + d * np.sin(a) * .8 - 14, 36, r.uniform(0, 6.28), (225, 222, 216), (255, 252, 248), .7 + .3 * q / 26)
    elif i == 11:
        for k in range(18):
            c.branch("lance", S * r.uniform(.35, .65), S * .98, np.pi + r.uniform(-.7, .7), S * r.uniform(.45, .85), 15, 135, (50, 84, 32), (142, 168, 74), (96, 108, 56), light=.55 + .5 * k / 18)
    elif i == 12:
        for k in range(14):
            c.branch("lance", S * .5, S * .5, 2 * np.pi * k * .618, S * r.uniform(.3, .43), 11, 165, (34, 66, 26), (104, 142, 48), (92, 80, 54), light=.55 + .5 * k / 14)
        for k in range(6):
            x, y = S * r.uniform(.2, .8), S * r.uniform(.25, .85)
            for q in range(14):
                c.dr.ellipse([x - 44 + q * 2, y - 56 + q * 2, x + 44 - q * 3.4, y + 56 - q * 4], fill=(int(196 + q * 4), int(142 + q * 6), int(24 + q * 5), 255))
    elif i == 13:
        def root(p, a, ln, w):
            pts = [p]
            for _ in range(16):
                a += r.uniform(-.3, .3)
                pts.append(pts[-1] + ln / 16 * np.array([np.sin(a), np.cos(a)]))
                if w > 4 and r.random() < .4:
                    root(pts[-1], a + r.uniform(-.9, .9), ln * .5, w * .5)
            c.stem(pts, w, 2, tuple(int(v) for v in np.array([176, 152, 112]) * r.uniform(.7, 1.1)))
        for k in range(16):
            root(np.array([S * .5 + r.uniform(-30, 30), 10.]), r.uniform(-.8, .8), S * r.uniform(.5, .9), r.uniform(8, 17))
    elif i == 14:
        for k in range(46):
            x, a = S * r.uniform(.25, .75), np.pi + r.uniform(-.5, .5)
            L = S * r.uniform(.45, .85)
            top = np.array([x + L * np.sin(a), S * .99 + L * np.cos(a)])
            c.stem([np.array([x, S * .99]), top], 5, 4, (112, 128, 84))
            for q in range(16):
                p = top + (np.array([x, S * .99]) - top) * q / 16 * .32
                c.leaf("lance", *p, 34, a + r.uniform(-1.2, 1.2), (104, 88, 142), (176, 156, 206), .6 + .45 * k / 46)
    else:
        c.scatter("oak", 60, 150, (112, 76, 36), (196, 148, 72), box=(.5, .5, .44, .44), dark=.6)
    im = np.asarray(c.im.resize((S // 2, S // 2), Image.LANCZOS), np.float32) / 255
    nm = np.asarray(c.nm.resize((S // 2, S // 2), Image.LANCZOS), np.float32) / 255
    a = im[..., 3]
    a[[0, 1, -1, -2]] = 0 if i not in (2, 13) else a[[0, 1, -1, -2]]
    a[:, [0, 1, -1, -2]] = 0
    hard = a > .5
    _, idx = distance_transform_edt(~hard, return_indices=True)
    im[..., :3], nm = im[idx[0], idx[1], :3], nm[idx[0], idx[1]]
    ao = np.clip(.45 + .55 * im[..., :3].max(-1) / (gaussian_filter(im[..., :3].max(-1), 40) + 1e-3), .4, 1)
    im[..., 3] = a
    return im, np.dstack([nm, ao])


if __name__ == "__main__":
    h = S // 2
    A, B = np.zeros((4 * h, 4 * h, 4)), np.zeros((4 * h, 4 * h, 4))
    for i in range(16):
        y, x = divmod(i, 4)
        A[y * h:(y + 1) * h, x * h:(x + 1) * h], B[y * h:(y + 1) * h, x * h:(x + 1) * h] = paint(i)
    q = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))
    q(A).save(os.path.join(OUT, "foliage.png"))
    q(B[..., :3]).save(os.path.join(OUT, "foliage_normal.png"))
    bg = np.ones((4 * h, 4 * h, 3)) * [.5, .55, .62]
    q(bg * (1 - A[..., 3:]) + A[..., :3] * A[..., 3:]).resize((1200, 1200)).save("/tmp/city-art/foliage.jpg")
