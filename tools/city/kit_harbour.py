"""Harbour pieces: ships, masts, cranes, nets, quay furniture."""
import numpy as np
from meshkit import *
from kit_street import WARM, staves

TAR = lin("6d5a4a")


def rope_(m, a, b, sag=.0, r=.018, n=8):
    a, b = np.array(a, float), np.array(b, float)
    m.tube([a + (b - a) * t - np.array([0, sag * 4 * t * (1 - t), 0]) for t in np.linspace(0, 1, n if sag else 2)], r, 4, ROPE, caps=False)


def mast_into(m, h, r=.17, yards=((.62, 2.6), (.84, 1.9)), top=True):
    m.tube([(0, 0, 0), (0, h * .6, 0), (0, h, 0)], [r, r * .85, r * .45], 10, PLANK, WARM)
    for f, half in yards:
        y = h * f
        m.tube([(-half, y, r), (0, y, r + .02), (half, y, r)], [.05, .085, .05], 7, PLANK, WARM)
        n = 18  # furled sail lashed under the yard
        m.tube([(-half * .92 + half * 1.84 * i / n, y - .13 - .04 * (i % 3 == 1), r + .02) for i in range(n + 1)],
               [.06 + .055 * (i % 3 != 0) for i in range(n + 1)], 7, LINEN, lin("d8cbb0"))
        for s in (-1, 1):
            rope_(m, (s * half, y, r), (0, y + h * .12, 0))
    if top:  # crow's nest: a real perch 1.5 m across
        y = h * .74
        m.lathe([(.12, y - .4), (.72, y - .06), (.78, y - .06), (.78, y), (0, y)], 14, PLANK, WARM, smooth=False)
        m.lathe([(.76, y + .42), (.8, y + .42), (.8, y + .5), (.76, y + .5), (.76, y + .42)], 14, PLANK, WARM)
        for i in range(7):
            a = 2 * np.pi * i / 7
            m.bar((.75 * np.cos(a), y, .75 * np.sin(a)), (.78 * np.cos(a), y + .45, .78 * np.sin(a)), .05, .05, PLANK, WARM)


def mast():
    """Free standing 13 m mast on the quay with shrouds."""
    m = M(1)
    mast_into(m, 13)
    for i in range(6):
        a = 2 * np.pi * (i + .5) / 6
        rope_(m, (0, 9.2, 0), (2.2 * np.cos(a), .1, 2.2 * np.sin(a)))
    return m


def hull(m, L, W, H, planks=9):
    """Lofted planked hull: bow at -z. Deck at y=0."""
    ns = 18
    def sec(t, k):  # t bow..stern 0..1, k keel..gunwale 0..1
        z = -L / 2 + L * t
        beam = W / 2 * min(1, (1 - (1 - min(t / .42, 1)) ** 2.2)) * (1 - .32 * max(0, (t - .7) / .3) ** 2)
        sheer = .55 * (2 * t - 1) ** 2 + .35 * max(0, .25 - t) * 3
        x = beam * (k ** .42) * (.93 + .07 * k)
        y = -H + (H + .75 + sheer) * k
        rake = -1.5 * (1 - min(t / .3, 1)) * k ** 1.3
        return x, y, z + rake
    for s in (-1, 1):
        for j in range(planks):
            g = m.r.uniform(.72, 1.05)
            c = lin("41566e") if j == planks - 2 else tuple(v * g for v in TAR) if j < planks - 1 else tuple(v * g for v in WARM)
            k0, k1 = j / planks, (j + 1) / planks
            V, F, U = [], [], []
            for i in range(ns + 1):
                a, b = sec(i / ns, k0), sec(i / ns, k1)
                V += [(s * (a[0] + .025), a[1], a[2]), (s * b[0], b[1], b[2])]
            for i in range(ns):
                q = (2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1)
                if s > 0:
                    q = q[::-1]
                F.append(q); U.append([(V[p][2] + j * .37, V[p][1]) for p in q])
            m.add(V, F, PLANK, c, uvs=U, smooth=True)
            if j >= planks - 3:  # inboard face of the bulwark
                m.add([(v[0] * .93, v[1], v[2]) for v in V], [f[::-1] for f in F], PLANK, TAR)
    top = [sec(i / ns, 1) for i in range(ns + 1)]
    for s in (-1, 1):
        for i in range(ns):
            m.bar((s * top[i][0], top[i][1], top[i][2]), (s * top[i + 1][0], top[i + 1][1], top[i + 1][2]), .16, .09, PLANK, WARM)
    x, y, z = sec(1, 1)
    b = sec(1, .3)
    T = [(-x, y, z), (x, y, z), (b[0], b[1], z), (-b[0], b[1], z)]
    m.quad(T, PLANK, TAR)
    m.quad(T[::-1], PLANK, TAR)
    kd = H / (H + .75)
    n = ns
    for i in range(n):
        a, b = sec(i / n, kd * .98), sec((i + 1) / n, kd * .98)
        m.quad([(-a[0] * .97, 0, a[2]), (-b[0] * .97, 0, b[2]), (b[0] * .97, 0, b[2]), (a[0] * .97, 0, a[2])], PLANK, WARM,
               uv=[(a[2], -a[0]), (b[2], -b[0]), (b[2], b[0]), (a[2], a[0])])


def ship():
    """15 m coaster, deck at y=0, two masts and a hatch."""
    m = M(2)
    hull(m, 15, 4.6, 2.4)
    for z, h in ((-2.6, 13.5), (3.0, 11.5)):
        with m.at(0, 0, z):
            mast_into(m, h)
        for s in (-1, 1):
            for dz in (-.8, 0, .8):
                rope_(m, (0, h * .7, z), (s * 2.1, .85, z + dz))
            for k in range(1, 12):  # ratlines
                t = k / 13
                rope_(m, (s * 2.1 * (1 - t), .85 + (h * .7 - .85) * t, z - .8 * (1 - t)), (s * 2.1 * (1 - t), .85 + (h * .7 - .85) * t, z + .8 * (1 - t)), r=.012)
    m.box(-.8, .8, 0, .45, -.7, 1.2, PLANK, WARM, bev=.03)
    m.box(-1.2, 1.2, 0, 1.9, 5.0, 6.7, PLANK, WARM, bev=.03)
    m.box(-1.35, 1.35, 1.9, 2.0, 4.85, 6.85, PLANK, TAR, bev=.02)
    m.tube([(0, 1.6, -7.6), (0, 3.0, -11.2)], [.13, .06], 8, PLANK, WARM)
    rope_(m, (0, 3.0, -11.1), (0, 12.6, -2.6))
    rope_(m, (0, 12.6, -2.6), (0, 11, 3))
    return m


def rowboat():
    m = M(3)
    hull(m, 4.2, 1.5, .35, 4)
    for z in (-.8, .4, 1.3):
        m.box(-.6, .6, .28, .33, z - .13, z + .13, PLANK, WARM)
    m.bar((.35, .36, -1.4), (.45, .4, 1.6), .05, .05, PLANK, WARM)
    return m


def crane():
    """Timber harbour crane: 7 m post, jib reaching 7 m along +z at 9 m; the jib is walkable."""
    m = M(4)
    m.box(-1.3, 1.3, 0, .4, -1.3, 1.3, STONE, bev=.05)
    for x in (-.75, .75):
        for z in (-.75, .75):
            m.bar((x * 1.25, .4, z * 1.25), (x * .45, 6.9, z * .45), .24, .24, PLANK, WARM)
    for y, k in ((1.9, 1.06), (4.0, .8), (6.0, .56)):
        for s in (-1, 1):
            m.bar((-.75 * k * 1.1, y, s * .75 * k), (.75 * k * 1.1, y, s * .75 * k), .14, .18, PLANK, WARM)
            m.bar((s * .75 * k, y, -.75 * k * 1.1), (s * .75 * k, y, .75 * k * 1.1), .14, .18, PLANK, WARM)
    m.box(-.7, .7, 6.9, 7.1, -.7, .7, PLANK, WARM, bev=.03)
    m.bar((0, 7.1, -.4), (0, 9.0, 7.0), .3, .3, PLANK, WARM)
    m.bar((0, 7.0, 0), (0, 10.4, -.6), .22, .22, PLANK, WARM)
    rope_(m, (0, 10.4, -.6), (0, 9.05, 6.9), r=.025)
    rope_(m, (0, 10.4, -.6), (0, 7.1, -.7), r=.025)
    with m.at(0, 2.4, 0, rz=90):
        m.lathe([(.5, -.35), (.5, .35)], 16, PLANK, WARM)
        for y in (-.36, .36):
            m.lathe([(1.0, y - .04), (1.08, y - .04), (1.08, y + .04), (1.0, y + .04), (1.0, y - .04)], 20, PLANK, WARM)
            for i in range(8):
                a = np.pi * i / 4
                m.bar((.1 * np.cos(a), y, .1 * np.sin(a)), (1.0 * np.cos(a), y, 1.0 * np.sin(a)), .06, .05, PLANK, WARM)
    rope_(m, (0, 8.9, 6.9), (0, 3.4, 6.9), r=.028)
    with m.at(0, 3.0, 6.9):
        m.tube([(0, .42, 0), (0, .2, 0), (.1, .08, 0), (.08, -.06, 0), (-.05, -.08, 0), (-.1, .02, 0)], [.03, .03, .035, .035, .025, .012], 7, IRON)
    m.lathe([(0, 0), (.16, 0), (.16, .1), (0, .1)], 12, PLANK, WARM)
    return m


def net():
    """3 x 3 m hanging net, top edge at y=3, with cork floats. Climbable."""
    m = M(5)
    n, c = 13, lin("b59a6a")
    f = lambda u, v: np.array([3 * u - 1.5, 3 * v - .1 * np.sin(u * np.pi * 3) * (1 - v), .1 + .07 * np.sin(u * 9 + v * 4)])
    for k in range(-n, n):
        for d in (1, -1):
            P = []
            for i in range(9):
                v = i / 8
                u = k / n + v * 1.0 if d > 0 else (k + n) / n + 1e-9 - v
                if -1e-6 <= u <= 1 + 1e-6:
                    P.append(f(np.clip(u, 0, 1), v))
            if len(P) > 1:
                m.tube(P, .009, 3, ROPE, c, caps=False)
    m.tube([f(i / 10, 1) for i in range(11)], .02, 5, ROPE)
    m.tube([f(i / 10, 0) for i in range(11)], .02, 5, ROPE)
    for i in range(8):
        p = f((i + .5) / 8, .0)
        m.ball(.05, PLAIN, lin("a86c3a"), n=6, x=p[0], y=p[1], z=p[2])
    return m


def bollard():
    m = M(6)
    m.lathe([(.24, 0), (.2, .06), (.15, .15), (.14, .42), (.21, .5), (.22, .56), (.15, .62), (0, .64)], 14, IRON, lin("8a8580"))
    return m


def rope_coil():
    m = M(7)
    P = [(.34 * (1 - t * .1) * np.cos(a), .03 + .16 * t, .34 * (1 - t * .1) * np.sin(a)) for t, a in zip(np.linspace(0, 1, 60), np.linspace(0, 8 * np.pi, 60))]
    m.tube(P, .03, 5, ROPE)
    return m


def pier_unit():
    """2 m of 2.6 m wide timber pier along Z; deck at y=0."""
    m = M(8)
    for i in range(8):
        z = -1 + .25 * i
        o = m.r.uniform(-.03, .03, 2)
        m.box(-1.3 + o[0], 1.3 + o[1], -.06, m.r.uniform(-.008, .004), z + .008, z + .242, PLANK, tuple(np.array(WARM) * m.r.uniform(.75, 1.1)))
    for x in (-.95, .95):
        m.box(x - .09, x + .09, -.28, -.06, -1, 1, PLANK, TAR, skip="kf")
        m.tube([(x * 1.18, -3.2, 0), (x * 1.18, .45, 0)], .13, 9, PLANK, TAR)
    return m


def fish_crate():
    m = M(9)
    for s in (-1, 1):
        m.box(-.42, .42, 0, .2, s * .27 - .012, s * .27 + .012, PLANK, WARM)
        m.box(s * .42 - .012, s * .42 + .012, 0, .2, -.28, .28, PLANK, WARM)
    m.box(-.42, .42, .0, .03, -.27, .27, PLANK, WARM)
    for i in range(26):
        a = m.r.uniform(-25, 25) + (180 if m.r.random() < .5 else 0)
        with m.at(m.r.uniform(-.24, .24), .1 + .05 * m.r.random() + .002 * i, m.r.uniform(-.19, .19), ry=a, rx=m.r.uniform(-20, 20)):
            m.tube([(-.15, 0, 0), (-.1, 0, 0), (-.02, 0, 0), (.08, 0, 0), (.11, 0, 0), (.15, 0, 0)], [.004, .022, .03, .014, .008, .03], 6, PLAIN, lin("9fb0b8"), caps=False)
    return m


def pieces():
    return {"ship": ship(), "mast": mast(), "rowboat": rowboat(), "crane": crane(), "net": net(), "bollard": bollard(),
            "rope_coil": rope_coil(), "pier": pier_unit(), "fish_crate": fish_crate()}
