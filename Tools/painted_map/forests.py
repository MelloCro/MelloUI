"""The painted map's forests (build.py; docs/plans/painted-map.md): every tree the game places becomes a painted
crown, and crowns that touch join into one forest mass with a bumpy edge.
  broadleaf trees: a cloud of 4-6 round lobes; all lobes go into one height field, lit from the north-west in three
                   painted tones (shadow, body, light), darker in the creases between lobes, one ink line round the
                   outside of the whole mass and a soft shadow to the south-east
  palms:           a star of tapered fronds with an ink edge, drawn on top
The colour of a tree kind comes from the game's minimap at its places (build.py), pushed into the three tones here.
"""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

INK = np.array([0.17, 0.11, 0.08], np.float32)
LIGHT = np.array([-1.0, -1.0, 1.5], np.float32)
LIGHT /= np.linalg.norm(LIGHT)


def family(path):
    if "palm" in path:
        return "palm"
    return "broad"


def _box(cy, cx, n, rows, cols):
    r0, c0 = cy - n, cx - n
    r1, c1 = cy + n + 1, cx + n + 1
    a0, b0 = max(r0, 0), max(c0, 0)
    a1, b1 = min(r1, rows), min(c1, cols)
    if a1 <= a0 or b1 <= b0:
        return None
    return (slice(a0, a1), slice(b0, b1)), (slice(a0 - r0, a1 - r0), slice(b0 - c0, b1 - c0))


def tones(c):
    c = np.asarray(c, np.float32)
    shadow = np.clip(c * 0.52 + np.array([0.02, 0.03, 0.06]), 0, 1)
    body = np.clip(c * 1.0, 0, 1)
    light = np.clip(c * 1.28 + np.array([0.07, 0.06, 0.01]), 0, 1)
    return shadow, body, light


BROAD = dict(lobes=(3, 6), centre=0.62, dist=(0.38, 0.52), lrad=(0.42, 0.55), dark=0.52, lite=1.28, crease=0.45,
             gshadow=0.48, shift=2.5)
ROCK = dict(lobes=(1, 3), centre=0.70, dist=(0.25, 0.40), lrad=(0.50, 0.62), dark=0.45, lite=1.38, crease=0.30,
            gshadow=0.36, shift=1.6, grey=0.30)


def broadleaf(img, trees, shared, st=BROAD, clear=None):
    """trees: [(colour, x, y, r)] in painting pixels; st: the look (BROAD crowns, ROCK boulders)"""
    rows, cols = img.shape[:2]
    rng = shared
    Z = np.zeros((rows, cols), np.float32)
    CI = np.full((rows, cols), -1, np.int32)
    cols_list = []
    for i, it in enumerate(trees):
        c, x, y, r = it[:4]
        rng = np.random.default_rng(it[4]) if len(it) > 4 else shared
        c = np.asarray(c, np.float32)
        if st.get("grey"):
            c = c * (1 - st["grey"]) + np.array([0.56, 0.52, 0.48], np.float32) * st["grey"]
        cols_list.append(c * (1 + rng.uniform(-0.05, 0.05)))
        top = r * (1.0 + rng.uniform(-0.15, 0.15))
        lobes = [(0.0, 0.0, r * st["centre"])]
        k = int(rng.integers(st["lobes"][0], st["lobes"][1]))
        a0 = rng.uniform(0, 2 * math.pi)
        for j in range(k):
            ang = a0 + j * 2 * math.pi / k + rng.uniform(-0.35, 0.35)
            dist = r * rng.uniform(*st["dist"])
            lobes.append((math.cos(ang) * dist, math.sin(ang) * dist, r * rng.uniform(*st["lrad"])))
        for dx, dy, rl in lobes:
            lx, ly = x + dx, y + dy
            n = int(math.ceil(rl)) + 1
            cx, cy = int(round(lx)), int(round(ly))
            b = _box(cy, cx, n, rows, cols)
            if not b:
                continue
            (pr, pc), (tr, tc) = b
            yy, xx = np.mgrid[-n:n + 1, -n:n + 1].astype(np.float32)
            yy += cy - ly
            xx += cx - lx
            z = 1 - (xx * xx + yy * yy) / (rl * rl)
            z = np.where(z > 0, top * 0.55 + rl * np.sqrt(np.clip(z, 0, 1)), 0)[tr, tc]
            zs = Z[pr, pc]
            win = z > zs
            zs[win] = z[win]
            CI[pr, pc][win] = i
    if clear is not None:                             # roads, water, towns and doors stay open
        Z[clear] = 0
    mask = Z > 0
    if not mask.any():
        return img
    colours = np.array(cols_list, np.float32)
    base = np.where(mask[..., None], colours[np.clip(CI, 0, None)], 0)
    # light: the normal of the crowns' surface, three painted tones
    zs = ndi.gaussian_filter(Z, 0.7)
    gy, gx = np.gradient(zs)
    nrm = np.sqrt(gx * gx + gy * gy + 1)
    lam = (-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) / nrm
    lam = np.clip((lam - 0.35) / 0.6, 0, 1)
    t_dark = np.clip((0.42 - lam) / 0.12, 0, 1)
    t_lite = np.clip((lam - 0.72) / 0.10, 0, 1)
    sh, bo, li = tones(np.zeros(3))
    shadow = np.clip(base * st["dark"] + np.array([0.02, 0.03, 0.06]), 0, 1)
    light = np.clip(base * st["lite"] + np.array([0.07, 0.06, 0.01]), 0, 1)
    col = base * (1 - t_dark[..., None]) + shadow * t_dark[..., None]
    col = col * (1 - t_lite[..., None]) + light * t_lite[..., None]
    # creases between lobes and between trees
    crease = np.clip((ndi.gaussian_filter(Z, 1.6) - Z) / 1.2, 0, 1) * mask
    col *= (1 - st["crease"] * crease[..., None])
    # the shadow on the ground, to the south-east
    shift = ndi.shift(mask.astype(np.float32), (st["shift"], st["shift"]), order=0)
    gshadow = ndi.gaussian_filter(shift, 1.3) * (1 - mask)
    img = img * (1 - st["gshadow"] * gshadow[..., None])
    # one ink line round the whole mass
    edge = mask & ~ndi.binary_erosion(mask, iterations=1)
    col[edge] = col[edge] * 0.35 + INK * 0.65
    al = np.clip(ndi.gaussian_filter(mask.astype(np.float32), 0.45) * 1.25, 0, 1)[..., None]
    return img * (1 - al) + col * al


_PALM_CACHE = {}


def palm_sprite(r, ang, colour):
    key = (int(round(r * 2)), int(round(math.degrees(ang) / 30)) % 12, tuple(np.round(colour * 20).astype(int)))
    if key in _PALM_CACHE:
        return _PALM_CACHE[key]
    S = 4
    n = int(math.ceil(r)) + 2
    size = (2 * n + 1) * S
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = size / 2
    sh, bo, li = tones(colour)

    def rgba(v):
        return tuple(int(x * 255) for x in v) + (255,)
    fronds = 7
    for pass_ in (0, 1):
        for j in range(fronds):
            a = ang + j * 2 * math.pi / fronds
            L = r * S * (0.92 + 0.08 * math.sin(j * 2.3))
            w = r * S * 0.26
            tip = (c + math.cos(a) * L, c + math.sin(a) * L)
            mid = (c + math.cos(a) * L * 0.45, c + math.sin(a) * L * 0.45)
            px, py = -math.sin(a) * w, math.cos(a) * w
            poly = [(c, c), (mid[0] + px, mid[1] + py), tip, (mid[0] - px, mid[1] - py)]
            if pass_ == 0:
                d.polygon(poly, fill=rgba(INK))
            else:
                lit = (math.cos(a) * -1 + math.sin(a) * -1) > 0      # fronds facing the light
                inner = [(c, c), (mid[0] + px * 0.55, mid[1] + py * 0.55), (tip[0] * 0.9 + c * 0.1, tip[1] * 0.9 + c * 0.1),
                         (mid[0] - px * 0.55, mid[1] - py * 0.55)]
                d.polygon(inner, fill=rgba(li if lit else bo))
    d.ellipse((c - S * 1.2, c - S * 1.2, c + S * 1.2, c + S * 1.2), fill=rgba(sh))
    sm = np.asarray(im.resize((2 * n + 1, 2 * n + 1), Image.LANCZOS), np.float32) / 255
    _PALM_CACHE[key] = (n, sm)
    return n, sm


def palms(img, trees, rng):
    rows, cols = img.shape[:2]
    shade = np.zeros((rows, cols), np.float32)
    for it in trees:
        c, x, y, r = it[:4]
        n = int(math.ceil(r * 0.5)) + 1
        b = _box(int(round(y + r * 0.4)), int(round(x + r * 0.4)), n, rows, cols)
        if b:
            (pr, pc), (tr, tc) = b
            shade[pr, pc] = np.maximum(shade[pr, pc], 0.35)
    img = img * (1 - ndi.gaussian_filter(shade, 1.2)[..., None])
    for it in sorted(trees, key=lambda t: t[2]):
        c, x, y, r = it[:4]
        ang = np.random.default_rng(it[4]).uniform(0, 2 * math.pi) if len(it) > 4 else rng.uniform(0, 2 * math.pi)
        n, sp = palm_sprite(r, ang, np.asarray(c, np.float32))
        b = _box(int(round(y)), int(round(x)), n, rows, cols)
        if not b:
            continue
        (pr, pc), (tr, tc) = b
        a = sp[tr, tc, 3:4]
        img[pr, pc] = img[pr, pc] * (1 - a) + sp[tr, tc, :3] * a
    return img
