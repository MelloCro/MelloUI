"""The painted map's trails (2.1.104; the user: "the path between mulgore and the new zepelin area leading to the
skyborne area ... a small road that you can climb in the upper left part of mulgore", then "They match, make A" to the
traced trails drawn like a road). Forever's plateau west of Mulgore draws its trails in a ground texture of its own,
TRAILS (desolacecracks: on Kalimdor's tiles 26-31 x 31-36 only, none on the other maps), not a road texture: its thin
lines run in the middle of each trail, between the trail's two edges, where the client's minimap shows the trail
(checked across the trails: edges 1126 / 1154, the texture's middle 1138, the minimap and the data at zero offset). The
same texture also lies in speckled patches (dry ground): those are not trails.

    centres(wmap, tiles_dir, cache_dir) -> (px, py) of the trails' centre lines in the painting's pixels (256 a tile,
    from the map's own tile 0, 0), or None where no map tile has a TRAILS texture

In the trail frame (FRAME_PX a terrain tile, over the tiles with the texture and one round them):
  lines   the texture's share by hysteresis (STRONG seeds, WEAK grows); a patch's mesh (more than DENSE centre-line
          pixels in a WIN window) left out; the pieces long (centre line >= LONG px) and thin (area <= WIDE x length)
  joins   where the game paints a stretch of a trail in another texture (a mud crossing, a bridge, a gully): two line
          ends facing each other (within FACE degrees) SHORT px or less apart, or an end running into another line's
          middle, by a smooth curve; a longer gap (to REACH px) only along the texture itself, where it is faint
          (its mean strength >= BAND, no stretch of GAP px without it)
"""
import json
import os
import re
from collections import deque

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

# (2.1.104, the whole-map audit) Deadwind Pass draws its road to Karazhan in a texture of its own too, deadwindpassshale
# (checked against the minimap close up). Each texture is read in a frame of its own, on its own map only (the same
# texture elsewhere is no trail: Kalimdor's deadwindpassshale lies in rock): (world map, the texture's name)
TRAILS = [(1, re.compile(r"desolacecracks")), (0, re.compile(r"deadwindpassshale"))]
FRAME_PX = 512
STRONG, WEAK, LONG, WIDE = 0.6, 0.25, 140, 9
WIN, DENSE = 31, 62
REACH, PAIR, SHORT, FACE = 320.0, 40.0, 130.0, 25.0
BAND, GAP, HOLD, PAD = 0.45, 40, 30.0, 40
LOOP, SPUR = 8000, 25
VERSION = 2
EIGHT = np.ones((3, 3), bool)
NB = [(dy, dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]


def lines(share):
    """the texture's thin lines (bool, the share's shape): the trails' own pixels"""
    from skimage.morphology import skeletonize
    b = ndi.gaussian_filter(share, 1.0)
    w = b > WEAK
    lab, n = ndi.label(w, structure=EIGHT)
    if not n:
        return w
    seed = np.zeros(n + 1, bool)
    seed[np.unique(lab[b > STRONG])] = True
    seed[0] = False
    w = seed[lab]
    sk = skeletonize(w)
    dens = ndi.uniform_filter(sk.astype(np.float32), WIN) * WIN * WIN
    sk = sk & (dens <= DENSE)
    w = w & ndi.binary_dilation(sk, iterations=4)
    lab, n = ndi.label(w, structure=EIGHT)
    sk = sk & w
    area = ndi.sum(w, lab, np.arange(n + 1))
    length = ndi.sum(sk, lab, np.arange(n + 1))
    keep = (length >= LONG) & (area <= WIDE * np.maximum(length, 1))
    keep[0] = False
    return keep[lab]


def ends(sk, lab):
    """each centre line's ends: (y, x, its line, its heading (dy, dx) away from the line)"""
    ys, xs = np.nonzero(sk)
    pts = set(zip(ys.tolist(), xs.tolist()))
    out = []
    for y, x in zip(ys.tolist(), xs.tolist()):
        if sum((y + dy, x + dx) in pts for dy, dx in NB) != 1:
            continue
        path, prev, cur = [(y, x)], None, (y, x)
        for _ in range(20):
            nxt = [(cur[0] + dy, cur[1] + dx) for dy, dx in NB if (cur[0] + dy, cur[1] + dx) in pts
                   and (cur[0] + dy, cur[1] + dx) != prev and (cur[0] + dy, cur[1] + dx) not in path]
            if not nxt:
                break
            prev, cur = cur, nxt[0]
            path.append(cur)
        hy, hx = y - cur[0], x - cur[1]
        n = np.hypot(hy, hx)
        if n >= 5:
            out.append((y, x, int(lab[y, x]), (hy / n, hx / n)))
    return out


def curve(a, ta, b, tb):
    """a smooth curve from a (heading ta) to b (arriving against tb): [(y, x)]"""
    a, b = np.array(a, float), np.array(b, float)
    d = np.hypot(*(b - a))
    m0, m1 = np.array(ta) * d, -np.array(tb) * d
    t = np.linspace(0, 1, int(d * 2) + 2)[:, None]
    p = ((2 * t ** 3 - 3 * t ** 2 + 1) * a + (t ** 3 - 2 * t ** 2 + t) * m0 + (-2 * t ** 3 + 3 * t ** 2) * b
         + (t ** 3 - t ** 2) * m1)
    return [(int(round(q[0])), int(round(q[1]))) for q in p]


def along(strength, a, b):
    """the cheapest way from a to b along the texture (held near the straight join), smoothed, and its strengths"""
    from skimage.graph import route_through_array
    (ay, ax), (by, bx) = a, b
    y0, y1 = max(min(ay, by) - PAD, 0), min(max(ay, by) + PAD, strength.shape[0] - 1)
    x0, x1 = max(min(ax, bx) - PAD, 0), min(max(ax, bx) + PAD, strength.shape[1] - 1)
    cost = 1.0 / (0.03 + strength[y0:y1 + 1, x0:x1 + 1]) ** 2
    yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1].astype(np.float64)
    vy, vx = by - ay, bx - ax
    t = np.clip(((yy - ay) * vy + (xx - ax) * vx) / max(vx * vx + vy * vy, 1e-9), 0, 1)
    cost = cost * (1 + (np.hypot(yy - (ay + t * vy), xx - (ax + t * vx)) / HOLD) ** 2)
    path, _ = route_through_array(cost, (ay - y0, ax - x0), (by - y0, bx - x0), fully_connected=True, geometric=True)
    path = [(y + y0, x + x0) for y, x in path]
    vals = np.array([strength[p] for p in path])
    p = np.array(path, float)
    if len(p) > 15:
        k = np.ones(15) / 15
        ext = np.concatenate([np.repeat(p[:1], 7, axis=0), p, np.repeat(p[-1:], 7, axis=0)])
        p = np.stack([np.convolve(ext[:, q], k, mode="valid") for q in range(2)], axis=1)
    return [(int(round(q[0])), int(round(q[1]))) for q in p], vals


def joins(line_mask, share):
    """the joins across the stretches the game paints in another texture: [(kind, [(y, x)])]"""
    from skimage.morphology import skeletonize
    sk = skeletonize(line_mask)
    lab, _n = ndi.label(sk, structure=EIGHT)
    E = ends(sk, lab)
    strength = np.clip(ndi.gaussian_filter(share, 1.0) / 0.5, 0, 1)
    used, out = set(), []
    cpair, cface = np.cos(np.radians(PAIR)), np.cos(np.radians(FACE))
    for i, (y, x, c, (hy, hx)) in enumerate(E):
        if i in used:
            continue
        best, bd = None, REACH
        for j, (y2, x2, c2, (hy2, hx2)) in enumerate(E):
            if j == i or j in used or c2 == c:
                continue
            d = np.hypot(y2 - y, x2 - x)
            if not 4 <= d <= bd:
                continue
            if min(((y2 - y) * hy + (x2 - x) * hx) / d, (-(y2 - y) * hy2 - (x2 - x) * hx2) / d) >= cpair:
                best, bd = j, d
        if best is None:
            continue
        y2, x2, _c2, (hy2, hx2) = E[best]
        d = np.hypot(y2 - y, x2 - x)
        face = min(((y2 - y) * hy + (x2 - x) * hx) / d, (-(y2 - y) * hy2 - (x2 - x) * hx2) / d)
        if d <= SHORT and face >= cface:
            out.append(("short", curve((y, x), (hy, hx), (y2, x2), (hy2, hx2))))
            used.update((i, best))
            continue
        path, vals = along(strength, (y, x), (y2, x2))
        run = longest = 0
        for w in vals < BAND * 0.5:
            run = run + 1 if w else 0
            longest = max(longest, run)
        if len(vals) <= 1.25 * d + 10 and vals.mean() >= BAND and longest < GAP:
            out.append(("along", path))
            used.update((i, best))
    # an end running into another line's middle (a junction painted in another texture)
    sy, sx = np.nonzero(sk)
    for i, (y, x, c, (hy, hx)) in enumerate(E):
        if i in used:
            continue
        dy, dx = sy - y, sx - x
        d = np.hypot(dy, dx)
        ok = (d > 4) & (d <= SHORT) & (lab[sy, sx] != c) & ((dy * hy + dx * hx) / np.maximum(d, 1e-9) >= cface)
        if not ok.any():
            continue
        k = int(np.argmin(np.where(ok, d, np.inf)))
        u = (-(sy[k] - y) / d[k], -(sx[k] - x) / d[k])
        out.append(("short", curve((y, x), (hy, hx), (int(sy[k]), int(sx[k])), u)))
        used.add(i)
    return out


def endpoints(sk):
    nb = ndi.convolve(sk.astype(np.uint8), np.ones((3, 3), np.uint8), mode="constant") - sk
    return sk & (nb == 1)


def tidy(sk):
    """the centre lines without small loops (a line round a pond: an enclosed hole under LOOP px) and without spurs
    under SPUR px off a line (morphological pruning: a line's own ends stay)"""
    fat = ndi.binary_dilation(sk, iterations=2)
    holes = ndi.binary_fill_holes(fat) & ~fat
    lab, n = ndi.label(holes)
    if n:
        size = ndi.sum(holes, lab, np.arange(n + 1))
        small = size < LOOP
        small[0] = False
        # the rim of a small loop goes (the far side of a road beside it stays: only the ring round the hole)
        rim = ndi.binary_dilation(small[lab], iterations=3)
        ring = sk & rim
        lab2, n2 = ndi.label(sk & ~ring, structure=EIGHT)
        sk = sk & ~ring
        if n2:
            sizes = ndi.sum(sk, lab2, np.arange(n2 + 1))
            keep = sizes >= LONG / 2
            keep[0] = False
            sk = keep[lab2] | (ring & ~ndi.binary_dilation(small[lab], iterations=6))
    x1 = sk.copy()
    for _ in range(SPUR):
        x1 &= ~endpoints(x1)
    x3 = endpoints(x1)
    for _ in range(SPUR):
        x3 = ndi.binary_dilation(x3, structure=EIGHT) & sk
    return x1 | x3


def network(share):
    """the trails' centre lines (bool, the share's shape): the lines and their joins, tidied"""
    from skimage.morphology import skeletonize
    g = lines(share)
    jm = np.zeros_like(g)
    for _kind, pts in joins(g, share):
        for y, x in pts:
            if 0 <= y < jm.shape[0] and 0 <= x < jm.shape[1]:
                jm[y, x] = True
    return tidy(skeletonize(g | ndi.binary_dilation(jm, iterations=3)))


def centres(wmap, tiles_dir, cache_dir):
    import gamefiles as G
    path = os.path.join(cache_dir, "trails.npz")
    if os.path.exists(path):
        z = np.load(path)
        if int(z["version"]) == VERSION:
            return (z["px"], z["py"]) if len(z["px"]) else None
    have = {}
    names = {}
    for f in os.listdir(tiles_dir):
        if f.startswith("ids_"):
            tx, ty = [int(v) for v in f[4:-5].split("_")]
            have[(tx, ty)] = json.load(open(os.path.join(tiles_dir, f)))
    want = sorted({t for v in have.values() for t in v})
    names = G.names(want)
    pxs, pys = [], []
    for wm, rule in TRAILS:
        if wm != wmap:
            continue
        trail_ids = {t for t in want if rule.search(names.get(t, "").rsplit("/", 1)[-1])}
        got = frame_centres(have, trail_ids, tiles_dir)
        if got is not None:
            pxs.append(got[0])
            pys.append(got[1])
    px = np.concatenate(pxs) if pxs else np.zeros(0, np.float32)
    py = np.concatenate(pys) if pys else np.zeros(0, np.float32)
    os.makedirs(cache_dir, exist_ok=True)
    np.savez(path, px=px, py=py, version=VERSION)
    return (px, py) if len(px) else None


def frame_centres(have, trail_ids, tiles_dir):
    """one trail texture's centre lines over the tiles that have it (and one round them), in the painting's pixels"""
    on = [t for t, v in have.items() if trail_ids & set(v)]
    px = py = None
    if on:
        c0, c1 = min(t[0] for t in on) - 1, max(t[0] for t in on) + 1
        r0, r1 = min(t[1] for t in on) - 1, max(t[1] for t in on) + 1
        share = np.zeros(((r1 - r0 + 1) * FRAME_PX, (c1 - c0 + 1) * FRAME_PX), np.float32)
        for (tx, ty), ids in have.items():
            if not (c0 <= tx <= c1 and r0 <= ty <= r1) or not trail_ids & set(ids):
                continue
            w = np.load(os.path.join(tiles_dir, "w_%d_%d.npy" % (tx, ty))).astype(np.float32)
            sh = w / np.maximum(w.sum(axis=0), 1e-6)
            acc = sum(sh[i] for i, t in enumerate(ids) if t in trail_ids)
            a, b = (ty - r0) * FRAME_PX, (tx - c0) * FRAME_PX
            share[a:a + FRAME_PX, b:b + FRAME_PX] = np.asarray(
                Image.fromarray(acc.astype(np.float32)).resize((FRAME_PX, FRAME_PX), Image.BILINEAR))
        ys, xs = np.nonzero(network(share))
        # the painting's pixels (256 a tile from the map's tile 0, 0; the build subtracts its own first tile)
        px = ((c0 * FRAME_PX + xs) * 256.0 / FRAME_PX).astype(np.float32)
        py = ((r0 * FRAME_PX + ys) * 256.0 / FRAME_PX).astype(np.float32)
    return (px, py) if px is not None and len(px) else None


# (2.1.104; the user: "for the other roads, yes all 5") roads the client's minimap draws in a ground texture that also
# lies in plain patches round them (Stonetalon's road down to the Barrens, Western Plaguelands' path from Hearthglen,
# the pass road through Deadwind, Stranglethorn's brown trails, the Shimmering Flats' racetrack): no rule tells them
# from the patches, so they are traced once along the minimap's own road line and kept here (traced_roads.json)
TRACED = os.path.join(os.path.dirname(os.path.abspath(__file__)), "traced_roads.json")


def traced(map_name):
    """the traced roads of a map (build.py's map name) as centre-line pixels in the painting's pixels, or None"""
    if not os.path.exists(TRACED):
        return None
    data = json.load(open(TRACED)).get(map_name)
    if not data:
        return None
    xs, ys = [], []
    for lines in data.get("lines", {}).values():
        for ln in lines:
            p = np.array(ln, np.float32)
            for (ax, ay), (bx, by) in zip(p, p[1:]):
                n = max(2, int(np.ceil(np.hypot(bx - ax, by - ay) / 0.5)) + 1)
                xs.append(np.linspace(ax, bx, n))
                ys.append(np.linspace(ay, by, n))
    for pts in data.get("points", {}).values():
        p = np.array(pts, np.float32)
        if len(p):
            xs.append(p[:, 0])
            ys.append(p[:, 1])
    if not xs:
        return None
    return np.concatenate(xs).astype(np.float32), np.concatenate(ys).astype(np.float32)
