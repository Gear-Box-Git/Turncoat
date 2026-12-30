"""Who everybody is: body shape, clothes and colouring. Colours are linear."""
import numpy as np

import hair as H
import rig
import tailor as T
from figure import Figure
from outfit import Outfit
from tailor import smoothstep

CREAM = (0.86, 0.80, 0.66)
BRASS = (0.72, 0.50, 0.20)
GOLD = (0.80, 0.55, 0.20)
BLACK = (0.022, 0.021, 0.023)

# People of the story are met face to face.
STORY = [dict(head=5600, hands=2600, cloth=14500, hair=1500, eyes=420, metal=True), dict(head=1400, hands=600, cloth=3400, hair=400, eyes=100),
         dict(head=200, hands=80, cloth=800, hair=100)]
FOLK = [dict(head=1900, hands=640, cloth=3900, hair=640, eyes=160, option=1500, cut=1100), dict(head=480, hands=150, cloth=1180, hair=200, eyes=60, option=480, cut=380),
        dict(head=110, hands=44, cloth=480, hair=80, option=210, cut=130)]


def ilo():
    f = Figure("ilo", 1.76, dict(gender=1, age=0.44, muscle=0.58, weight=0.42, race={"african": 1.0}))
    o = Outfit(f, 3)
    hem_y, hem = 0.40, (0.40, f.neck_y)
    o.boots((0.10, 0.055, 0.032))
    o.trousers((0.20, 0.125, 0.07))
    yb = f.waist_y + 0.05
    gap = lambda y: 0.004 + 0.062 * smoothstep(yb, f.neck_y + 0.01, y) ** 0.9
    o.shirt(CREAM, inside=gap)
    m = o.coat_top(CREAM, True, gap, hem=hem)
    o.tails(CREAM, True, hem_y, lambda t: 0.05 + 0.26 * t, hem=hem, flare=0.055)
    o.lapels(m, CREAM, True, gap, yb, f.neck_y - 0.02, hem=hem)
    c = T.collar(f, m, [(0.0, -0.01), (-0.002, 0.012), (0.0, 0.03), (0.007, 0.034), (0.02, 0.022), (0.036, -0.006), (0.044, -0.022)], front=0.75, dy=-0.012)
    o.add(c, "wool", CREAM, True, hem=hem)
    o.pocket(m, 0.085 * f.scale, f.waist_y + 0.215, 0.088, 0.095, CREAM, True, hem=hem)
    o.belt(half=0.021)
    c, R, w = o.satchel(1)
    o.strap(m, [-0.105 * f.scale, f.neck_y - 0.02, 0], [0.150 * f.scale, f.waist_y - 0.02, 0])
    for z in (-0.055, 0.03):  # strap ends run over the belt to the bag
        a = np.array([0.148 * f.scale, f.waist_y + 0.03, z - 0.02])
        b = c + R @ np.array([0.09 * (1 if z < 0 else -1), 0.085, 0.0])
        q = T.tube(np.array([a, a * 0.45 + b * 0.55 + [0.012, 0, 0], b]), 0.013, w, 6, True, 1.0, 0.25, up=[1, 0, 0])
        q.uv2 = q.uv * [0.08, 1]
        o.add(q, "leather", (0.12, 0.07, 0.04))
    o.scarf(CREAM)
    o.fold(2.0)
    line = H.hairline(0.62, 0.56, 0.08, -0.08, -0.72)
    thick = lambda a, e: 0.014 + 0.018 * smoothstep(-0.5, 0.8, e)
    look = dict(
        size=2048, scarf=True, hair_color=(0.050, 0.030, 0.019), iris=[0.030, 0.013, 0.006],
        skin=dict(tone=(0.170, 0.078, 0.043), lips=(0.185, 0.078, 0.062), brow=(0.010, 0.006, 0.004), blush=0.7, brow_full=1.5, beard=0.05),
        hair_mesh=H.afro(f, line, thick),
        curl_mesh=H.curls(f, line, 0.013, 760, 0.030, spread=0.7, start=thick, wobble=0.05, ear=(-0.002, 0.024)),
        budget=[dict(head=6400, hands=3000, cloth=21000, hair=1500, curls=3040, eyes=504),
                dict(head=1600, hands=700, cloth=3600, hair=500, curls=800, eyes=120),
                dict(head=260, hands=100, cloth=900, hair=120)])
    return f, o, look


def _skin(tone, blush=1.0, **kw):
    """Lips follow the skin unless given."""
    t = np.array(tone)
    lips = t * np.array([1.0, 0.62, 0.62]) + np.array([0.05, 0.005, 0.01])
    return dict(tone=tuple(t), lips=tuple(lips), brow=(0.03, 0.02, 0.012), blush=blush) | kw


def oda():
    f = Figure("oda", 1.58, dict(gender=0, age=0.93, muscle=0.42, weight=0.56, race={"caucasian": 0.6, "asian": 0.4}),
               {"nose/nose-scale-vert-incr": 0.2, "lr:eyes/eye-bag-incr": 0.4, "mouth/mouth-angles-up": 0.5, "eyebrows/eyebrows-angle-up": 0.3})
    o = Outfit(f, 11)
    c = (0.155, 0.115, 0.185)
    o.boots((0.05, 0.035, 0.03))
    m = o.coat_top(c, False, None, ease=0.010, sleeve=0.012, cuff=0.012, fabric="linen", neck_dy=0.022)
    col = T.collar(f, m, [(0.0, -0.008), (-0.003, 0.010), (-0.003, 0.020), (0.001, 0.021)], front=0.05, dy=0.02)
    o.add(col, "linen", c)
    o.skirt(c, False, 0.13, flare=0.10, folds=20, depth=0.012)
    o.buttons(m, [0.0], np.linspace(f.waist_y + 0.06, f.neck_y - 0.03, 7), (0.35, 0.28, 0.2), 0.006, "leather")
    o.apron(o.last_skirt, (0.52, 0.47, 0.38), 0.95, 0.85)
    o.belt((0.50, 0.45, 0.37), half=0.016, lift=0.006, buckle=None, fabric="linen")
    o.scarf((0.80, 0.47, 0.055), length=0.42, thick=0.018)
    line = H.hairline(0.60, 0.50, 0.12, 0.10, -0.62)
    pole = (0, 0.42, 1.0)
    hm = H.shells(f, line, lambda a, e: 0.007 + 0.008 * smoothstep(-0.3, 0.8, e), pole, 3, 0.002, 10)
    back = f.head_c + np.array([0, 0.045, f.head_r[2] + 0.022])
    hm = H.join([hm, H.bun(f, back, 0.037)])
    o.fold(1.5)
    return f, o, dict(scarf=True, hair_color=(0.62, 0.60, 0.57), iris=[0.06, 0.08, 0.085], hair_mesh=hm, budget=STORY, size=2048,
                      skin=_skin((0.50, 0.305, 0.215), 1.0, life=1.0, age=1.0, brow=(0.45, 0.43, 0.40), brow_full=0.6))


def mordant():
    f = Figure("mordant", 1.90, dict(gender=1, age=0.76, muscle=0.42, weight=0.30, race={"caucasian": 1.0}),
               {"head/head-rectangular": 0.6, "nose/nose-hump-incr": 0.5, "nose/nose-scale-vert-incr": 0.4, "nose/nose-width1-decr": 0.5,
                "lr:cheek/cheek-bones-incr": 0.6, "lr:cheek/cheek-volume-decr": 0.7, "mouth/mouth-angles-down": 0.6, "chin/chin-height-incr": 0.4,
                "eyebrows/eyebrows-angle-down": 0.8, "mouth/mouth-lowerlip-volume-decr": 0.5, "mouth/mouth-upperlip-volume-decr": 0.5})
    o = Outfit(f, 21)
    c = (0.040, 0.041, 0.047)
    o.boots((0.02, 0.018, 0.018))
    o.trousers((0.025, 0.025, 0.028))
    m = o.coat_top(c, False, None, ease=0.013, sleeve=0.010, cuff=0.014, neck_dy=0.0)
    o.tails(c, False, 0.30, lambda t: 0.012 + 0.10 * t, vent=0.25, flare=0.05, folds=7, depth=0.010, gold_edge=0.011)
    col = T.collar(f, m, [(0.0, -0.012), (-0.002, 0.018), (0.001, 0.040), (0.006, 0.045), (0.009, 0.040), (0.006, 0.0)], front=0.16, dy=0.0)
    o.add(col, "wool", c, gold_edge=0.009)
    # A gold-edged placket down the front and turned-back cuffs.
    x, y = m.v[:, 0], m.v[:, 1]
    zc = f.j("Spine1")[2]
    o.add(T.weld(T.patch(m, np.minimum.reduce([0.034 - np.abs(x - 0.012), f.neck_y - 0.012 - y, zc - m.v[:, 2]]), 0.005, 0.005)), "wool", c, gold_edge=0.008)
    o.buttons(m, [0.012], np.linspace(f.waist_y + 0.07, f.neck_y - 0.05, 8), GOLD, 0.0085)
    for side in ("Left", "Right"):
        s = f.arm_s(m.v, side)
        cuff = T.patch(m, np.minimum(np.where(np.sign(x) == np.sign(f.j(side + "Hand")[0]), 1, -1), (s - 1.62) * 0.24), 0.006, 0.006)
        if cuff is not None:
            o.add(T.weld(cuff), "wool", c, gold_edge=0.009)
    o.belt((0.030, 0.026, 0.024), half=0.018, buckle=GOLD)
    # Chain of office.
    n = f.j("Neck")
    P = []
    for t in np.linspace(-1, 1, 49):
        px = 0.092 * f.scale * np.sin(t * np.pi / 2) * (1 - 0.22 * abs(t) ** 6)
        py = f.neck_y - 0.004 - 0.235 * (1 - abs(t) ** 2.0)
        p, nn, w = T.on_surface(m, px, py)
        P.append((p + nn * 0.007, w, nn))
    pts = np.array([p for p, _, _ in P])
    for _ in range(4):
        pts[1:-1] = (pts[:-2] + 2 * pts[1:-1] + pts[2:]) / 4
    ch = T.tube(pts, 0.0072, np.array([w for _, w, _ in P]), 8, flat=0.5, up=np.array([n for _, _, n in P]))
    ch.uv2 = ch.uv.copy()
    o.add(ch, "metal", GOLD, links=0.017, density=2.0)
    p, nn, w = T.on_surface(m, 0, pts[24, 1] - 0.028)
    med = T.lathe([(0.001, 0.006), (0.012, 0.0055), (0.015, 0.003), (0.024, 0.004), (0.027, 0.002), (0.027, -0.003)], 24, w)
    o.add(T.place(med, p + nn * 0.011, rig.rot_between(np.array([0, 1.0, 0]), nn)), "metal", GOLD)
    line = H.hairline(0.80, 0.86, 0.22, 0.10, -0.66)
    hm = H.shells(f, line, lambda a, e: 0.006 + 0.007 * smoothstep(-0.4, 0.7, e), (0, 0.25, 1.0), 3, 0.0015, 11)
    o.fold(1.5)
    return f, o, dict(hair_color=(0.21, 0.205, 0.20), iris=[0.075, 0.10, 0.12], hair_mesh=hm, budget=STORY, size=2048,
                      skin=_skin((0.52, 0.335, 0.255), 0.7, life=1.0, age=0.55, beard=0.35, beard_color=(0.20, 0.19, 0.19), brow=(0.10, 0.095, 0.09), brow_full=1.3))


def warden():
    f = Figure("warden", 1.83, dict(gender=1, age=0.60, muscle=0.72, weight=0.55, race={"caucasian": 1.0}),
               {"head/head-square": 0.5, "chin/chin-width-incr": 0.4, "chin/chin-prominent-incr": 0.3, "mouth/mouth-angles-down": 0.3, "eyebrows/eyebrows-angle-down": 0.4})
    o = Outfit(f, 31)
    c = BLACK
    o.boots((0.018, 0.016, 0.015))
    o.trousers((0.018, 0.018, 0.020))
    o.shirt((0.035, 0.035, 0.038), ease=0.004)
    y0 = f.waist_y + 0.17
    gap = lambda y: 0.0 + 0.058 * smoothstep(y0, f.neck_y + 0.0, y)
    m = o.coat_top(c, False, lambda y: gap(y) - 0.02 * (y < y0), ease=0.014, sleeve=0.012, cuff=0.018, neck_dy=0.010)
    o.tails(c, False, 0.33, lambda t: 0.004 + 0.14 * t, vent=0.3, flare=0.075, folds=8, depth=0.012)
    o.lapels(m, c, False, gap, y0, f.neck_y - 0.02, width=0.070)
    col = T.collar(f, m, [(0.0, -0.01), (-0.002, 0.016), (0.0, 0.036), (0.007, 0.040), (0.016, 0.028), (0.024, 0.004), (0.028, -0.008)], front=0.50, dy=0.004)
    o.add(col, "wool", c)
    o.buttons(m, [-0.062, 0.062], np.linspace(f.waist_y + 0.06, y0 - 0.005, 3), BRASS, 0.0105)
    o.belt((0.035, 0.022, 0.014), half=0.027, lift=0.011, buckle=BRASS)
    helm, knob, band, strap = H.helmet(f)
    o.add(helm, "metal", BRASS, density=1.5, loose=True)
    o.add(knob, "metal", BRASS, loose=True)
    o.add(band, "metal", tuple(np.array(BRASS) * 0.8), loose=True)
    o.add(strap, "leather", (0.03, 0.019, 0.012), loose=True)
    line = lambda a, base=H.hairline(0.62, 0.50, 0.05, 0.05, -0.70): base(a)
    hm = H.shells(f, line, 0.004, (0, 1.0, 0.1), 2, 0.0006, 12)
    return f, o, dict(hair_color=(0.055, 0.035, 0.022), iris=[0.07, 0.10, 0.13], hair_mesh=hm, budget=[
        dict(head=2700, hands=1000, cloth=6300, hair=420, eyes=300, loose=1100), dict(head=700, hands=260, cloth=2300, hair=120, eyes=80),
        dict(head=130, hands=60, cloth=560, hair=30)],
        skin=_skin((0.55, 0.335, 0.245), 1.1, age=0.15, beard=0.30, beard_color=(0.13, 0.10, 0.09), brow=(0.05, 0.032, 0.02), brow_full=1.2))


def judge():
    f = Figure("judge", 1.74, dict(gender=0.15, age=0.80, muscle=0.4, weight=0.66, race={"african": 0.55, "caucasian": 0.45}),
               {"head/head-round": 0.4, "neck/neck-double-incr": 0.4, "mouth/mouth-angles-down": 0.3})
    o = Outfit(f, 41)
    c = (0.145, 0.040, 0.235)
    o.boots((0.03, 0.02, 0.018))
    o.shirt((0.80, 0.77, 0.70), ease=0.004, dy=0.016)
    m = o.coat_top(c, True, lambda y: 0.030 * smoothstep(f.neck_y - 0.13, f.neck_y, y) + 0.002, ease=0.020, sleeve=0.020, cuff=0.058, sleeve_end=1.90, hem=(0.06, f.neck_y), smooth=20)
    o.skirt(c, True, 0.06, flare=0.13, folds=15, depth=0.016, fabric="wool", hem=(0.06, f.neck_y))
    # Broad stole over both shoulders.
    x, y = np.abs(m.v[:, 0]), m.v[:, 1]
    arm = f.arm_w(m, "Left") + f.arm_w(m, "Right")
    st = T.patch(m, np.minimum.reduce([0.034 - np.abs(x - 0.075 * f.scale), 0.4 - arm, y - f.waist_y]), 0.006, 0.005)
    o.add(T.weld(st), "silk", (0.62, 0.42, 0.13), gold_edge=0.006)
    ang = np.arctan2(o.last_skirt.v[:, 0], -(o.last_skirt.v[:, 2] - f.j("Hips")[2]))
    sk = o.last_skirt
    st = T.patch(sk, np.minimum.reduce([0.034 - np.abs(np.abs(sk.v[:, 0]) - 0.078 * f.scale), sk.v[:, 1] - 0.42, -sk.v[:, 2]]), 0.006, 0.005)
    o.add(T.weld(st), "silk", (0.62, 0.42, 0.13), gold_edge=0.006)
    o.belt((0.62, 0.42, 0.13), half=0.017, lift=0.008, buckle=None, fabric="silk")
    cap, band, tuft = H.judge_cap(f)
    o.add(cap, "velvet", c, True)
    o.add(band, "silk", (0.62, 0.42, 0.13))
    o.add(tuft, "silk", (0.62, 0.42, 0.13))
    line = H.hairline(0.62, 0.55, 0.14, 0.08, -0.66)
    hm = H.shells(f, line, lambda a, e: 0.010 + 0.004 * smoothstep(1.5, 2.6, np.abs(a)), (0, 0.3, 1.0), 3, 0.003, 13)
    hm = H.clip(hm, f.eye[1] + 0.062 - hm.v[:, 1])
    del ang
    o.fold(1.5)
    return f, o, dict(hair_color=(0.27, 0.26, 0.25), iris=[0.035, 0.017, 0.008], hair_mesh=hm, budget=STORY, size=2048, dye=6,
                      skin=_skin((0.255, 0.135, 0.085), 0.8, life=1.0, age=0.65, brow=(0.08, 0.075, 0.07), brow_full=0.8))


STRAW, FELT, KNIT = (0.52, 0.38, 0.17), (0.075, 0.062, 0.052), (0.10, 0.095, 0.11)


def _hats(f, o, *kinds):
    """Things for the head, one of which (or none) a person wears; see CharacterVisual.vary."""
    for i, k in enumerate(kinds):
        o.option = i + 1
        if k == "scarf":
            o.scarf_on_head = i == 0
            for q in H.headscarf(f, 3 + i):
                o.add(q, "linen", CREAM, True, soft=True)
        elif k == "flat":
            for q in H.flat_cap(f):
                o.add(q, "wool", (0.085, 0.075, 0.065))
        elif k == "knit":
            o.add(H.knit_cap(f), "wool", KNIT, soft=True)
        else:
            hat, band = H.brimmed_hat(f, *((0.085, 0.022, 0.018) if k == "straw" else (0.055, 0.040, 0.008)))
            o.add(hat, "linen" if k == "straw" else "wool", STRAW if k == "straw" else FELT, soft=True)
            o.add(band, "linen", (0.10, 0.06, 0.045) if k == "straw" else (0.02, 0.018, 0.018), soft=True)
    o.option = 4


def folk_a():
    """Young market woman: dress and apron."""
    f = Figure("folk_a", 1.65, dict(gender=0, age=0.52, muscle=0.5, weight=0.52, race={"caucasian": 0.7, "african": 0.3}))
    o = Outfit(f, 51)
    hem = (0.17, f.neck_y)
    o.boots((0.08, 0.045, 0.028))
    m = o.coat_top(CREAM, True, None, ease=0.008, sleeve=0.012, cuff=0.010, sleeve_end=1.72, fabric="linen", hem=hem, neck_dy=0.004, neck_drop=0.03)
    o.option = 9  # a short coat-dress over an undyed skirt
    o.underskirt((0.30, 0.24, 0.19), 0.15, 0.60, flare=0.12, folds=17, depth=0.012)
    o.skirt(CREAM, True, 0.60, flare=0.10, folds=13, depth=0.014, hem=(0.60, f.neck_y))
    o.option = 8
    o.skirt(CREAM, True, 0.17, flare=0.13, folds=20, depth=0.013, hem=hem)
    o.apron(o.last_skirt, (0.60, 0.54, 0.43), 0.85, 0.80, bib=m)
    o.option = 0
    o.belt((0.55, 0.49, 0.39), half=0.015, lift=0.007, buckle=None, fabric="linen")
    _hats(f, o, "scarf", "straw")
    o.shawl(m, (0.30, 0.25, 0.22))
    hm = H.shells(f, H.hairline(0.60, 0.50, 0.10, 0.08, -0.62), 0.017, (0, 0.4, 1), 3, 0.004, 10)
    hm = H.under_hat(f, H.join([hm, H.bun(f, f.head_c + np.array([0, -0.01, f.head_r[2] + 0.018]), 0.036)]))
    return f, o, dict(hair_color=(0.05, 0.028, 0.016), iris=[0.05, 0.03, 0.014], hair_mesh=hm, budget=FOLK, lashes=False,
                      skin=_skin((0.42, 0.245, 0.165), 1.1))


def folk_b():
    """Dock hand: work coat and trousers."""
    f = Figure("folk_b", 1.79, dict(gender=1, age=0.58, muscle=0.75, weight=0.60, race={"african": 0.8, "asian": 0.2}))
    o = Outfit(f, 61)
    hem = (0.74, f.neck_y)
    o.boots((0.07, 0.045, 0.03))
    o.trousers((0.085, 0.080, 0.085))
    yb = f.waist_y + 0.10
    gap = lambda y: 0.003 + 0.05 * smoothstep(yb, f.neck_y, y)
    o.shirt((0.62, 0.58, 0.50), inside=gap, stripe=(0.12, 0.13, 0.17))
    m = o.coat_top(CREAM, True, gap, ease=0.016, sleeve=0.013, cuff=0.018, hem=hem, neck_dy=0.008)
    o.option = 9
    o.tails(CREAM, True, 0.46, lambda t: 0.008 + 0.12 * t, vent=0.4, flare=0.055, folds=7, depth=0.010, hem=(0.46, f.neck_y))
    o.option = 8
    o.tails(CREAM, True, 0.74, lambda t: 0.008 + 0.07 * t, vent=2.0, flare=0.022, folds=6, depth=0.005, hem=hem)
    o.option = 0
    o.belt(CREAM, half=0.019, lift=0.005, buckle=None, fabric="wool", dye=True, hem=hem)
    o.lapels(m, CREAM, True, gap, yb, f.neck_y - 0.02, 0.05, hem=hem)
    c = T.collar(f, m, [(0.0, -0.01), (0.0, 0.016), (0.004, 0.028), (0.014, 0.018), (0.023, -0.006)], front=0.55, dy=0.002)
    o.add(c, "wool", CREAM, True, hem=hem)
    o.pocket(m, 0.08 * f.scale, f.waist_y + 0.22, 0.085, 0.09, CREAM, True, hem=hem)
    o.buttons(m, [0.012], np.linspace(f.waist_y + 0.02, yb, 2), (0.10, 0.07, 0.05), 0.010, "leather")
    _hats(f, o, "flat", "knit", "felt")
    o.scarf((0.30, 0.25, 0.22), tails=False, thick=0.014)
    hm = H.shells(f, H.hairline(0.6, 0.5, 0.05, 0.05, -0.66), 0.005, (0, 1.0, 0.1), 2, 0.001, 14)
    hm = H.under_hat(f, hm)
    return f, o, dict(hair_color=(0.018, 0.013, 0.010), iris=[0.03, 0.014, 0.007], hair_mesh=hm, budget=FOLK, lashes=False,
                      skin=_skin((0.115, 0.056, 0.034), 0.7, beard=0.35, beard_color=(0.012, 0.010, 0.010)))


def folk_c():
    """Older gentleman: long buttoned coat, bald crown, grey beard shadow."""
    f = Figure("folk_c", 1.72, dict(gender=1, age=0.88, muscle=0.4, weight=0.70, race={"caucasian": 0.8, "asian": 0.2}), {"stomach/stomach-tone-decr": 0.4})
    o = Outfit(f, 71)
    hem = (0.46, f.neck_y)
    o.boots((0.04, 0.028, 0.02))
    o.trousers((0.10, 0.088, 0.075))
    yb = f.waist_y + 0.20
    gap = lambda y: 0.002 + 0.045 * smoothstep(yb, f.neck_y, y)
    o.shirt((0.66, 0.63, 0.56), inside=gap)
    m = o.coat_top(CREAM, True, gap, ease=0.015, hem=hem, neck_dy=0.008)
    o.option = 9
    o.tails(CREAM, True, 0.78, lambda t: 0.01 + 0.08 * t, vent=2.0, flare=0.024, folds=6, depth=0.005, hem=(0.78, f.neck_y))
    o.option = 8
    o.tails(CREAM, True, 0.46, lambda t: 0.01 + 0.10 * t, vent=0.4, flare=0.05, folds=7, depth=0.010, hem=hem)
    o.option = 0
    o.belt(CREAM, half=0.019, lift=0.005, buckle=None, fabric="wool", dye=True, hem=hem)
    o.lapels(m, CREAM, True, gap, yb, f.neck_y - 0.02, 0.058, hem=hem)
    c = T.collar(f, m, [(0.0, -0.01), (0.0, 0.018), (0.004, 0.032), (0.014, 0.021), (0.023, -0.005)], front=0.55, dy=0.002)
    o.add(c, "wool", CREAM, True, hem=hem)
    o.buttons(m, [0.012], np.linspace(f.waist_y - 0.01, yb - 0.01, 4), (0.22, 0.16, 0.10), 0.010, "leather")
    _hats(f, o, "felt", "flat")
    o.scarf((0.30, 0.25, 0.22), tails=False, thick=0.014)
    hm = H.under_hat(f, H.bald_crown(f, H.shells(f, H.hairline(1.30, 1.15, 0.45, 0.12, -0.62), 0.007, (0, 0.6, 0.8), 3, 0.003, 11), 0.72))
    return f, o, dict(hair_color=(0.50, 0.485, 0.46), iris=[0.07, 0.09, 0.08], hair_mesh=hm, budget=FOLK, lashes=False,
                      skin=_skin((0.54, 0.335, 0.250), 1.3, age=0.85, beard=0.6, beard_color=(0.42, 0.40, 0.38), brow=(0.34, 0.33, 0.31), brow_full=1.2))


def folk_d():
    """Tall woman in a long coat over trousers, hair in a bun."""
    f = Figure("folk_d", 1.75, dict(gender=0, age=0.62, muscle=0.55, weight=0.42, race={"african": 1.0}))
    o = Outfit(f, 81)
    hem = (0.52, f.neck_y)
    o.boots((0.05, 0.03, 0.022))
    o.trousers((0.055, 0.050, 0.060), hem=0.018)
    m = o.coat_top(CREAM, True, None, ease=0.012, sleeve=0.011, cuff=0.014, hem=hem, neck_dy=0.002)
    o.option = 10  # a full skirt
    o.skirt(CREAM, True, 0.17, flare=0.14, folds=19, depth=0.014, hem=(0.17, f.neck_y), fabric="wool")
    o.option = 8
    o.tails(CREAM, True, 0.52, lambda t: 0.006 + 0.20 * t, vent=0.4, flare=0.075, folds=8, depth=0.012, hem=hem)
    o.option = 0
    c = T.collar(f, m, [(0.0, -0.012), (0.0, 0.014), (0.004, 0.030), (0.010, 0.026), (0.014, 0.004)], front=0.14, dy=0.0)
    o.add(c, "wool", CREAM, True, hem=hem)
    o.buttons(m, [-0.028, 0.028], np.linspace(f.waist_y + 0.07, f.neck_y - 0.06, 5), BRASS, 0.008)
    o.belt((0.07, 0.042, 0.027), half=0.020)
    hm = H.shells(f, H.hairline(0.62, 0.52, 0.10, 0.08, -0.62), 0.010, (0, 0.9, 0.55), 3, 0.002, 14)
    hm = H.under_hat(f, H.join([hm, H.bun(f, f.head_c + np.array([0, f.head_r[1] * 0.95, f.head_r[2] * 0.55]), 0.042)]))
    _hats(f, o, "scarf", "straw")
    o.shawl(m, (0.30, 0.25, 0.22))
    return f, o, dict(hair_color=(0.016, 0.011, 0.009), iris=[0.028, 0.013, 0.006], hair_mesh=hm, budget=FOLK, lashes=False,
                      skin=_skin((0.088, 0.042, 0.026), 0.7))


def folk_e():
    """Stout grandmother: long skirt and apron."""
    f = Figure("folk_e", 1.57, dict(gender=0, age=0.90, muscle=0.45, weight=0.80, race={"asian": 0.7, "caucasian": 0.3}))
    o = Outfit(f, 91)
    hem = (0.14, f.neck_y)
    o.boots((0.045, 0.03, 0.025))
    m = o.coat_top(CREAM, True, None, ease=0.012, sleeve=0.015, cuff=0.013, fabric="wool", hem=hem, neck_dy=0.010)
    o.option = 9
    o.underskirt((0.20, 0.15, 0.13), 0.12, 0.45, flare=0.10, folds=16, depth=0.012, fabric="wool")
    o.skirt(CREAM, True, 0.45, flare=0.09, folds=14, depth=0.014, hem=(0.45, f.neck_y), fabric="wool")
    o.option = 8
    o.skirt(CREAM, True, 0.14, flare=0.10, folds=18, depth=0.013, hem=hem, fabric="wool")
    o.apron(o.last_skirt, (0.16, 0.135, 0.12), 1.0, 0.86)
    o.option = 0
    o.belt((0.15, 0.125, 0.11), half=0.016, lift=0.007, buckle=None, fabric="linen")
    _hats(f, o, "scarf", "straw")
    o.shawl(m, (0.30, 0.25, 0.22))
    hm = H.shells(f, H.hairline(0.60, 0.50, 0.12, 0.10, -0.62), 0.016, (0, 0.42, 1), 3, 0.004, 10)
    hm = H.under_hat(f, H.join([hm, H.bun(f, f.head_c + np.array([0, 0.03, f.head_r[2] + 0.018]), 0.036)]))
    return f, o, dict(hair_color=(0.42, 0.41, 0.39), iris=[0.03, 0.016, 0.008], hair_mesh=hm, budget=FOLK, lashes=False,
                      skin=_skin((0.43, 0.255, 0.165), 1.2, age=0.95, brow=(0.22, 0.21, 0.20), brow_full=0.6))


def folk_f():
    """Young clerk: waistcoat-length jacket, scarf, side-parted hair."""
    f = Figure("folk_f", 1.70, dict(gender=0.9, age=0.40, muscle=0.42, weight=0.36, race={"asian": 0.9, "caucasian": 0.1}))
    o = Outfit(f, 101)
    hem = (0.80, f.neck_y)
    o.boots((0.06, 0.038, 0.026))
    o.trousers((0.12, 0.095, 0.065), hem=0.016)
    yb = f.waist_y + 0.12
    gap = lambda y: 0.004 + 0.045 * smoothstep(yb, f.neck_y, y)
    o.shirt((0.72, 0.70, 0.64), inside=gap)
    m = o.coat_top(CREAM, True, gap, ease=0.012, hem=hem, neck_dy=0.008)
    o.option = 9
    o.tails(CREAM, True, 0.50, lambda t: 0.008 + 0.10 * t, vent=0.4, flare=0.055, folds=7, depth=0.010, hem=(0.50, f.neck_y))
    o.option = 8
    o.tails(CREAM, True, 0.80, lambda t: 0.008 + 0.06 * t, vent=2.0, flare=0.018, folds=5, depth=0.004, hem=hem)
    o.option = 0
    o.belt(CREAM, half=0.019, lift=0.005, buckle=None, fabric="wool", dye=True, hem=hem)
    o.lapels(m, CREAM, True, gap, yb, f.neck_y - 0.02, 0.048, hem=hem)
    c = T.collar(f, m, [(0.0, -0.01), (0.0, 0.014), (0.004, 0.026), (0.013, 0.016), (0.021, -0.006)], front=0.55, dy=0.002)
    o.add(c, "wool", CREAM, True, hem=hem)
    o.buttons(m, [0.012], np.linspace(f.waist_y + 0.02, yb, 2), (0.30, 0.22, 0.12), 0.009, "leather")
    hm = H.shells(f, H.hairline(0.56, 0.50, 0.10, 0.10, -0.66), lambda a, e: 0.007 + 0.016 * smoothstep(0.1, 1.0, e), (0.35, 0.9, -0.05), 4, 0.005, 9)
    hm = H.under_hat(f, hm)
    _hats(f, o, "flat", "felt", "knit")
    o.scarf((0.30, 0.25, 0.22), tails=False, thick=0.014)
    return f, o, dict(hair_color=(0.020, 0.015, 0.012), iris=[0.028, 0.014, 0.007], hair_mesh=hm, budget=FOLK, lashes=False,
                      skin=_skin((0.50, 0.305, 0.195), 0.9, brow=(0.02, 0.014, 0.010)))


CAST = {f.__name__: f for f in (ilo, oda, mordant, warden, judge, folk_a, folk_b, folk_c, folk_d, folk_e, folk_f)}
