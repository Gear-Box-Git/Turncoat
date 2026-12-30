"""Painters for clothes: per texel colour, roughness, metal and a height (metres)
that becomes the normal map. Folds are placed where cloth really gathers: inside
elbows, above cuffs, over the belt, behind knees, down skirts."""
import numpy as np
from scipy import ndimage

from atlas import noise3
from tailor import smoothstep

ROUGH = {"wool": 0.88, "linen": 0.82, "silk": 0.5, "leather": 0.5, "sole": 0.8, "metal": 0.28, "straw": 0.75, "velvet": 0.95}


def ridge(x):
    """Soft pleat profile, 0..1."""
    return (0.5 + 0.5 * np.cos(x)) ** 1.7


def limb_folds(fig, p, n, amount):
    """Height of the gathers on sleeves and trouser legs."""
    h = np.zeros(len(p))
    for side in ("Left", "Right"):
        a, b, c = fig.j(side + "Arm"), fig.j(side + "ForeArm"), fig.j(side + "Hand")
        s = fig.arm_s(p, side)
        ax = np.where((s < 1)[:, None], a + s[:, None] * (b - a), b + (s - 1)[:, None] * (c - b))
        near = np.linalg.norm(p - ax, axis=1) < 0.095 * fig.scale
        near &= (s > 0.05) & (np.sign(p[:, 0]) == np.sign(a[0]))
        inner = -((b - a) / np.linalg.norm(b - a) - (c - b) / np.linalg.norm(c - b))
        inner /= np.linalg.norm(inner)
        side_in = n @ inner  # +1 in the crook of the elbow, -1 on the point
        wob = noise3(p, 9, 5, 2)
        crook = np.exp(-((s - 1.0) / 0.20) ** 2) * (0.35 + 0.65 * smoothstep(-0.6, 0.8, side_in))
        h += near * crook * 0.0048 * ridge(s * 31 + 2.2 * wob + 1.4 * side_in)
        twist = np.exp(-((s - 1.62) / 0.30) ** 2)
        h += near * twist * 0.0026 * ridge(s * 22 + 4.0 * side_in + 3.0 * wob)
        pit = np.exp(-((s - 0.12) / 0.18) ** 2) * smoothstep(0.2, -0.7, n[:, 1])
        h += near * pit * 0.004 * ridge(s * 26 + 3 * wob)
        a, b, c = fig.j(side + "UpLeg"), fig.j(side + "Leg"), fig.j(side + "Foot")
        s = fig.leg_s(p, side)
        leg = (p[:, 1] < a[1] - 0.02) & (np.sign(p[:, 0]) == np.sign(a[0])) & (np.abs(p[:, 0]) < 0.30)
        knee = np.exp(-((s - 1.03) / 0.13) ** 2) * (0.3 + 0.7 * smoothstep(-0.4, 0.8, n[:, 2]))
        h += leg * knee * 0.0045 * ridge(s * 34 + 2.5 * wob + n[:, 0] * 1.5)
        hem = smoothstep(1.55, 1.85, s)
        h += leg * hem * 0.0050 * ridge(s * 26 + 3.5 * wob + 1.2 * n[:, 0])
    return h * amount


def trunk_folds(fig, p, n, amount):
    y = p[:, 1] - fig.waist_y
    ang = np.arctan2(p[:, 0], -p[:, 2] + fig.j("Hips")[2])
    wob = noise3(p, 7, 9, 2)
    arm = np.abs(p[:, 0]) > 0.2 * fig.scale
    k = np.exp(-(np.clip(y - 0.03, 0, 9) / 0.075) ** 2) * (y > 0) * ~arm
    h = k * 0.0042 * ridge(ang * 15 + 4 * wob)  # blousing over the belt
    # Slanting pulls from the armpit towards the waist.
    q = np.exp(-((np.abs(p[:, 0]) - 0.13 * fig.scale) / 0.05) ** 2) * smoothstep(0.1, 0.3, y) * smoothstep(0.42, 0.32, y) * ~arm
    h += q * 0.0028 * ridge((p[:, 1] * 1.0 + np.abs(p[:, 0]) * 1.1) * 105 + 3 * wob)
    return h * amount


def fall_folds(fig, p, amount):
    """Narrow pleats running down a skirt, on top of the modelled ones."""
    d = np.clip((fig.waist_y - p[:, 1]) / 0.5, 0, 1)
    ang = np.arctan2(p[:, 0], -p[:, 2] + fig.j("Hips")[2])
    q = np.c_[np.cos(ang) * 1.6, np.sin(ang) * 1.6, p[:, 1] * 0.55]
    return amount * (0.0052 * noise3(q, 3.2, 21, 3) * smoothstep(0, 0.25, d) + 0.003 * ridge(ang * 40 + 3 * noise3(p, 4, 2, 2)) * smoothstep(0.2, 0.0, d))


def paint(fig, spec, p, n, uv, c, ao, edge):
    """p position, n normal, uv metres, c vertex channels, ao 0..1, edge metres
    to the chart border. Returns rgb (linear), dye code, rough, metal, height."""
    fab = spec["fabric"]
    k = spec.get("detail", 1.0)
    N = len(p)
    big, mid, fine = noise3(p, 3.5, 1), noise3(p, 17, 2), noise3(p, 130, 3, 2)
    col = np.array(spec["color"], float)
    rough = np.full(N, ROUGH[fab])
    metal = np.zeros(N)
    h = np.zeros(N)
    cloth = fab in ("wool", "linen", "silk", "velvet")
    if cloth:
        below = p[:, 1] < fig.waist_y - 0.01
        if spec.get("soft"):
            h += 0.0016 * mid + 0.001 * noise3(p * [3, 1, 3], 25, 8, 2)
        else:
            h += limb_folds(fig, p, n, k) + trunk_folds(fig, p, n, k)
            if spec.get("fall"):
                h += fall_folds(fig, p, k) * below
            h += k * (0.0012 * big + 0.0007 * mid)
        # Stitched seams: a pressed groove and a slightly raised, worn ridge.
        h += -0.0012 * np.exp(-((edge - 0.0005) / 0.0016) ** 2) + 0.0005 * np.exp(-((edge - 0.006) / 0.003) ** 2)
        shade = 0.93 + 0.055 * big + 0.05 * mid + 0.035 * fine
        wear = np.exp(-(edge / 0.004) ** 2) * (0.5 + 0.5 * mid)
        shade *= 1 + 0.10 * np.clip(wear, 0, 1)
        shade *= 0.80 + 0.20 * ao
        # Dust and damp at the bottom of anything that hangs near the street.
        dirt = smoothstep(0.55, 0.1, p[:, 1] + 0.10 * mid) * spec.get("dirt", 0.6)
        rgb = col * shade[:, None]
        rgb = rgb * (1 - 0.30 * dirt[:, None]) + 0.30 * dirt[:, None] * np.array([0.20, 0.165, 0.12]) * (0.5 if spec["dye"] else 0.6)
        rough = rough - 0.05 * np.clip(big, -1, 1) - 0.08 * wear
        if spec.get("stripe"):  # woven stripes for undyed cloth
            s2 = np.array(spec["stripe"])
            t = smoothstep(0.55, 0.65, 0.5 + 0.5 * np.sin(uv[:, 0] * 2 * np.pi / 0.035))
            rgb = rgb * (1 - t[:, None]) + t[:, None] * s2 * shade[:, None]
        if spec.get("gold_edge"):
            g = smoothstep(spec["gold_edge"] + 0.002, spec["gold_edge"] - 0.002, edge) * (edge > 0.0015)
            braid = 0.8 + 0.2 * np.sin(uv[:, 0] * 900) * np.sin(uv[:, 1] * 900)
            rgb = rgb * (1 - g[:, None]) + g[:, None] * np.array([0.62, 0.42, 0.13]) * braid[:, None]
            rough = rough * (1 - g) + 0.42 * g
            metal = metal + 0.75 * g
            h += g * 0.0012
    elif fab in ("leather", "sole", "straw"):
        crack = np.abs(noise3(p, 60, 4, 2))
        h += 0.0004 * mid + 0.00025 * smoothstep(0.12, 0.0, crack) * -1
        if spec.get("boot"):  # creases across the ball of the foot and ankle
            for s in ("Left", "Right"):
                t = fig.j(s + "ToeBase")
                q = (np.sign(p[:, 0]) == np.sign(t[0])) & (n[:, 1] > 0.1)
                h += q * 0.0018 * np.exp(-((p[:, 2] - t[2] - 0.012) / 0.016) ** 2) * np.sin(p[:, 2] * 700 + 3 * mid) * -1
                a = fig.j(s + "Foot")
                q = (np.sign(p[:, 0]) == np.sign(t[0]))
                h += q * 0.0022 * np.exp(-((p[:, 1] - a[1] - 0.01) / 0.025) ** 2) * ridge(p[:, 1] * 420 + 3 * mid)
                # Laces over the tongue.
                x = np.abs(p[:, 0] - t[0] * 1.0 - (p[:, 2] - t[2]) * 0)
                lace = q & (n[:, 1] > 0.35) & (x < 0.017) & (p[:, 2] > t[2] + 0.01) & (p[:, 1] > 0.05)
                h += lace * 0.0016 * (np.sin(p[:, 2] * 520) > 0.2)
        scuff = smoothstep(0.15, 0.75, mid + 0.35 * fine) * smoothstep(0.25, 0.0, p[:, 1] - 0.02) + 0.7 * np.exp(-(edge / 0.003) ** 2)
        rgb = col * (0.9 + 0.18 * big + 0.12 * mid)[:, None] * (0.72 + 0.28 * ao)[:, None]
        rgb = rgb + np.clip(scuff, 0, 1)[:, None] * np.array([0.05, 0.036, 0.022])
        rough = rough + 0.16 * np.clip(scuff, 0, 1) + 0.07 * mid
    elif fab == "metal":
        tarn = smoothstep(0.0, 0.9, mid + 0.6 * big)
        dents = noise3(p, 22, 14, 2)
        rgb = col * (0.92 + 0.10 * big - 0.22 * tarn * (1 - ao * 0.5))[:, None]
        rough = rough + 0.20 * tarn + 0.05 * fine
        metal[:] = 1.0
        h += 0.0005 * dents
        streak = noise3(p * [1, 9, 1], 30, 6, 2)
        rough += 0.05 * streak
        if spec.get("links"):  # a chain: flat oval links, a small ring between
            q = np.abs((uv[:, 1] / spec["links"]) % 1 - 0.5) * 2  # 0 the middle of a link, 1 between two
            x = np.cos(uv[:, 0] * 2 * np.pi)
            big_ = 1 - (np.abs(np.hypot(q * 1.12, x) - 0.72) / 0.27) ** 2
            small = 1 - (np.hypot((q - 1) * 2.6, x * 1.6) / 0.8) ** 2
            ring = np.clip(np.maximum(big_, small), 0, 1) ** 0.5
            h += 0.0022 * ring
            rgb *= (0.10 + 0.90 * smoothstep(0.1, 0.6, ring))[:, None]
            rough += 0.3 * (1 - ring)
    code = np.zeros(N)
    if spec["dye"]:
        code = 0.5 + 0.5 * np.clip(c[:, 1], 0, 1)
        lum = rgb @ [0.3, 0.59, 0.11]
        rgb = np.repeat((lum / max(col @ [0.3, 0.59, 0.11], 1e-3) * 0.9)[:, None], 3, 1)
    return np.clip(rgb, 0, 1), code, np.clip(rough, 0.05, 1), np.clip(metal, 0, 1), h


def border_distance(r, scale):
    """Metres from each texel to the edge of its chart."""
    d = ndimage.distance_transform_edt(np.pad(r.hit, 1))[1:-1, 1:-1]
    return d[r.hit] / scale


def to_srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055)
