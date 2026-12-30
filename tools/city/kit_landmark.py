"""The Red Dome: drum with hall, stair ramp and Purple Room, four towers with gold balls.
Facet k (of 24) is centred on angle 15k degrees from +Z towards +X; colliders in dome.gd use the same numbers."""
import numpy as np
from meshkit import *

R_OUT, R_IN, H1, H2 = 8.6, 8.2, 9.6, 15.2
RED, GOLD, PURPLE, IVORY = lin("c2202c"), WHITE, lin("6a35a0"), lin("efe6d4")
HOLE = range(11, 16)  # facets left open in the upper floor for the stair


def P(r, k, y):
    a = np.radians(15 * k)
    return (r * np.sin(a), y, r * np.cos(a))


def facet(m, k, r, y0, y1, layer, col, inward=False, hole=None, depth=.4, reveal=STONE):
    """One wall facet, optionally with a (half width, y0, y1) opening."""
    W = 2 * r * np.sin(np.radians(7.5))
    d = r * np.cos(np.radians(7.5))
    with m.at(0, 0, 0, ry=15 * k):
        off = k * W
        def q(x0, x1, a, b):
            if x1 - x0 < 1e-4 or b - a < 1e-4:
                return
            V = [(x0, a, d), (x1, a, d), (x1, b, d), (x0, b, d)]
            uv = [(v[0] + off, v[1]) for v in V]
            if inward:
                V, uv = V[::-1], uv[::-1]
            m.quad(V, layer, col, uv=uv)
        if hole is None:
            q(-W / 2, W / 2, y0, y1)
        else:
            h, a, b = hole
            q(-W / 2, -h, y0, y1); q(h, W / 2, y0, y1); q(-h, h, y0, a); q(-h, h, b, y1)
            if not inward:
                z0 = d - depth
                m.quad([(-h, a, d), (h, a, d), (h, a, z0), (-h, a, z0)], reveal)
                m.quad([(-h, b, z0), (h, b, z0), (h, b, d), (-h, b, d)], reveal)
                m.quad([(-h, a, z0), (-h, b, z0), (-h, b, d), (-h, a, d)], reveal)
                m.quad([(h, a, d), (h, b, d), (h, b, z0), (h, a, z0)], reveal)


DOORS1, DOORS2, WIN1 = (0,), (3, 15), (6, 9, 18, 21)
WIN2 = (1, 5, 7, 9, 17, 19, 21, 23)


def window_frame(m, k, h, a, b, r, gold):
    d = r * np.cos(np.radians(7.5)) - .2
    with m.at(0, 0, 0, ry=15 * k):
        c, l = (WHITE, BRASS) if gold else (lin("e9e0cb"), PAINT)
        for x in (-h + .05, 0, h - .05):
            m.box(x - .04, x + .04, a, b, d - .04, d + .04, l, c, skip="tb")
        for y in (a + .05, a + (b - a) * .38, a + (b - a) * .72, b - .05):
            m.box(-h, h, y - .04, y + .04, d - .04, d + .04, l, c, skip="lr")
        V = [(-h, a, d), (h, a, d), (h, b, d), (-h, b, d)]
        uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
        m.quad(V, GLASS, uv=uv)
        m.quad(V[::-1], LAMP, (1, .93, .78), uv=uv[::-1])


def drum():
    m = M(1)
    for k in range(24):
        o1 = (.95, 0, 3.2) if k in DOORS1 else (.45, 3.4, 6.6) if k in WIN1 else None
        o2 = (.65, H1, H1 + 2.5) if k in DOORS2 else (.72, H1 + .9, H1 + 4.4) if k in WIN2 else None
        facet(m, k, R_OUT, 0, H1, PLASTER, lin("e6dac2"), hole=o1)
        facet(m, k, R_OUT, H1, H2, PLASTER, lin("e6dac2"), hole=o2)
        facet(m, k, R_IN, 0, H1 - .3, PLASTER, lin("d9c9ac"), True, hole=o1)
        facet(m, k, R_IN, H1, H1 + .7, CLEAN, IVORY, True, hole=(.65, H1, H1 + .7) if k in DOORS2 else None)
        facet(m, k, R_IN, H1 + .7, H2, CLEAN, PURPLE, True, hole=(.65, H1 + .7, H1 + 2.5) if k in DOORS2 else o2)
        if k in WIN1:
            window_frame(m, k, .45, 3.4, 6.6, R_OUT, False)
        if k in WIN2:
            window_frame(m, k, .72, H1 + .9, H1 + 4.4, R_OUT, True)
        if k in DOORS1 + DOORS2:
            h, y = (.95, 3.2) if k in DOORS1 else (.65, H1 + 2.5)
            d = R_OUT * np.cos(np.radians(7.5))
            y0 = 0 if k in DOORS1 else H1
            with m.at(0, 0, 0, ry=15 * k):
                for s in (-1, 1):
                    m.box(s * (h + .14) - .14, s * (h + .14) + .14, y0, y, d - .05, d + .1, STONE, bev=.02)
                m.box(-h - .34, h + .34, y, y + .3, d - .05, d + .18, STONE, bev=.03)
    # mouldings, all deep enough to stand hands on
    for y, o, t in ((3.35, .22, .22), (6.7, .22, .2), (H2 - .35, .5, .35)):
        m.lathe([(R_OUT - .05, y), (R_OUT + o * .5, y + .02), (R_OUT + o, y + t * .5), (R_OUT + o, y + t), (R_OUT - .1, y + t)], 48, STONE)
    m.lathe([(R_OUT + .012, H2 - 1.05), (R_OUT + .012, H2 - .45)], 48, FRIEZE, (*RED, 1))
    m.lathe([(R_OUT + .3, 0), (R_OUT + .3, .35), (R_OUT + .1, .45), (R_OUT - .05, .45)], 48, STONE)
    # balcony ring
    m.lathe([(R_OUT - .05, H1 - .75), (R_OUT + .5, H1 - .6), (R_OUT + 1.5, H1 - .25), (R_OUT + 1.55, H1 - .22), (R_OUT + 1.55, H1), (R_OUT - .1, H1)], 48, STONE)
    for i in range(96):
        if i % 24 == 12:  # towers stand in the way here
            continue
        a = 2 * np.pi * i / 96
        with m.at((R_OUT + 1.42) * np.sin(a), H1, (R_OUT + 1.42) * np.cos(a)):
            m.lathe([(.05, 0), (.085, .22), (.045, .45), (.06, .62)], 6, STONE, WHITE)
    m.lathe([(R_OUT + 1.33, H1 + .62), (R_OUT + 1.52, H1 + .62), (R_OUT + 1.52, H1 + .75), (R_OUT + 1.33, H1 + .75), (R_OUT + 1.33, H1 + .62)], 48, STONE)
    # floors: stone hall, radial chequer upstairs with the stair hole
    m.disc(R_IN + .1, .03, 24, FLAGS)
    rings = [0, .9, 1.8, 2.7, 3.6, 4.5, 5.5, 6.5, 7.4, R_IN + .1]
    for j in range(9):
        for k in range(24):
            if j >= 7 and k in HOLE:
                continue
            c = lin("5b2c8c") if (j + k) % 2 else lin("eee6d6")
            a, b = k - .5, k + .5
            V = [P(rings[j], a, H1), P(rings[j + 1], a, H1), P(rings[j + 1], b, H1), P(rings[j], b, H1)]
            if j == 0:
                m.add(V[1:3] + [V[0]], [(0, 1, 2)], SCREED, c)
            else:
                m.quad(V, SCREED, c)
            m.quad([(v[0], H1 - .3, v[2]) for v in V][::-1], PLASTER, lin("cdbd9f")) if j else None
    a, b = HOLE[0] - .5, HOLE[-1] + .5
    for k in HOLE:  # screen wall round the stair, open at the landing
        if k != 15:
            facet(m, k, 6.62, H1 - .3, H1 + 3.2, CLEAN, PURPLE, True)
            d = 6.5 * np.cos(np.radians(7.5))
            W = 2 * 6.5 * np.sin(np.radians(7.5))
            with m.at(0, 0, 0, ry=15 * k):
                m.quad([(-W / 2, H1 - .3, d + .1), (W / 2, H1 - .3, d + .1), (W / 2, H1 + 3.2, d + .1), (-W / 2, H1 + 3.2, d + .1)], PLASTER, lin("d9c9ac"))
                m.box(-W / 2, W / 2, H1 + 3.2, H1 + 3.35, d - .06, d + .16, BRASS)
    for k in (a, b):
        V = [P(6.5, k, H1), P(R_IN, k, H1), P(R_IN, k, H1 - .3), P(6.5, k, H1 - .3)]
        m.quad(V, STONE); m.quad(V[::-1], STONE)
    m.disc(R_IN + .1, H2 - .02, 24, CLEAN, lin("7d4cb0"), down=True)
    for r in (3.0, 5.6, 7.9):
        m.lathe([(r, H2 - .02), (r + .06, H2 - .14), (r + .22, H2 - .14), (r + .28, H2 - .02)], 48, BRASS)
    w, d = R_IN * np.sin(np.radians(7.5)), R_IN * np.cos(np.radians(7.5))
    for k in range(24):  # the rail follows the wall's facets, and stops at the doors
        with m.at(0, 0, 0, ry=15 * k):
            for x0, x1 in ((-w, -.65), (.65, w)) if k in DOORS2 else ((-w, w),):
                m.box(x0, x1, H1 + .68, H1 + .78, d - .05, d + .02, BRASS)
    return m


STAIR0, STAIR1, STEPS = 2.0, 14.5, 60


def stair():
    """Steps along the wall from facet 2 up to the landing at facet 14.5-15.5."""
    m = M(2)
    for i in range(STEPS):
        k0 = STAIR0 + (STAIR1 - STAIR0) * i / STEPS
        k1 = STAIR0 + (STAIR1 - STAIR0) * (i + 1) / STEPS
        y = H1 * (i + 1) / STEPS
        lo = max(0, y - .5)
        V = [P(6.6, k0, y), P(R_IN, k0, y), P(R_IN, k1, y), P(6.6, k1, y)]
        g = m.r.uniform(.85, 1.02)
        m.quad(V, STONE, (g, g, g))
        yb = H1 * i / STEPS
        m.quad([P(6.6, k0, yb), P(R_IN, k0, yb), P(R_IN, k0, y), P(6.6, k0, y)], STONE, (.75, .75, .75))
        m.quad([P(6.6, k1, lo), P(6.6, k0, max(0, lo - .1)), P(6.6, k0, y), P(6.6, k1, y)], STONE)
        m.quad([P(6.6, k0, max(0, lo - .1)), P(6.6, k1, lo), P(R_IN, k1, lo), P(R_IN, k0, max(0, lo - .1))], PLASTER, (.7, .65, .6))
        if i % 3 == 0:
            a = P(6.66, (k0 + k1) / 2, y)
            m.tube([a, (a[0], y + .9, a[2])], .016, 5, IRON, caps=False)
    m.tube([P(6.66, STAIR0 + (STAIR1 - STAIR0) * i / 40, H1 * i / 40 + .95) for i in range(41)], .03, 6, BRASS)
    V = [P(6.5, 14.5, H1), P(R_IN, 14.5, H1), P(R_IN, 15.5, H1), P(6.5, 15.5, H1)]
    m.quad(V, STONE)
    m.quad([(v[0], H1 - .25, v[2]) for v in V][::-1], STONE)
    return m


def dome():
    """Glazed red scales, stone ribs, gold lantern. y=0 at the springing."""
    m = M(3)
    n = 14
    prof = [((R_OUT + .1) * np.cos(np.pi / 2 * i / n) ** .96, 9.1 * np.sin(np.pi / 2 * i / n)) for i in range(n + 1)]
    prof[-1] = (.75, prof[-1][1])
    m.lathe(prof, 48, TILEFAR, (*RED, 1))
    for i in range(12):
        a = 2 * np.pi * i / 12
        P_ = [((r + .02) * np.sin(a), y + .02, (r + .02) * np.cos(a)) for r, y in prof]
        m.tube(P_, .13, 6, BRASS, caps=False)
    y = 9.0
    m.lathe([(1.1, y - .2), (1.1, y + .1), (.85, y + .2), (.8, y + 1.5), (1.05, y + 1.6), (1.05, y + 1.75), (.75, y + 2.1), (.3, y + 2.6), (.12, y + 2.8)], 16, STONE)
    m.ball(.42, BRASS, n=16, y=y + 3.1)
    m.lathe([(.07, y + 3.4), (.05, y + 4.6), (0, y + 6.2)], 8, BRASS)
    return m


def tower():
    """Slender tower, 18.5 m to the gallery, gold ball above."""
    m = M(4)
    r = 1.45
    m.lathe([(r + .3, 0), (r + .3, .5), (r + .1, .7), (r, .75), (r, 18)], 20, PLASTER, lin("e6dac2"))
    for y in (4.2, 9.6, 14.2):
        m.lathe([(r - .02, y - .2), (r + .22, y - .08), (r + .22, y + .08), (r - .05, y + .1)], 20, STONE)
    m.lathe([(r + .012, 16.4), (r + .012, 17.3)], 20, FRIEZE, (*RED, 1))
    m.lathe([(r, 17.5), (r + .55, 18.2), (r + .55, 18.5), (0, 18.5)], 20, STONE)
    m.lathe([(.9, 18.5), (.8, 18.7), (.62, 19.4), (.75, 19.55)], 16, STONE)
    m.lathe([(1.45 * np.sin(np.pi * i / 14), 20.85 - 1.45 * np.cos(np.pi * i / 14)) for i in range(15)], 24, BRASS)
    m.lathe([(.12, 22.2), (.05, 23), (0, 23.6)], 8, BRASS)
    for i in range(5):
        a = 72 * i
        with m.at(0, 3 + 2.6 * i, 0, ry=a):
            m.box(-.16, .16, 0, .9, r - .1, r + .01, PLAIN, (.02, .018, .02), skip="k")
            m.box(-.24, .24, -.1, 0, r - .1, r + .1, STONE, skip="k")
    return m


def curtain():
    """Gathered drape 1.25 m wide, 4.4 m tall, caught in at the waist."""
    m = M(5)
    waist = lambda v: 1 - .42 * np.exp(-((v - .38) / .13) ** 2)
    f = lambda u, v: ((u - .5) * 1.25 * waist(v), 4.4 * v, .12 + .07 * np.sin(u * 7.5 * 2 * np.pi) * (1.05 - .3 * v))
    m.grid(f, 44, 14, LINEN, lin("7a3cc4"), uvscale=(2, 4.4))
    y = 4.4 * .38
    m.tube([(.40 * np.cos(a), y + .02 * np.sin(a * 2), .12 + .11 * np.sin(a)) for a in np.linspace(0, np.pi, 9)], .035, 6, BRASS)
    m.tube([(-.72, 4.42, .12), (.72, 4.42, .12)], .03, 7, BRASS)
    return m


def pieces():
    return {"drum": drum(), "stair": stair(), "dome": dome(), "dome_tower": tower(), "curtain": curtain()}
