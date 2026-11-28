"""MelloUI Map's painted continents (docs/plans/painted-map.md; the user, 2026-11-28: "recreate the whole map in higher
resolution and a newer artstyle but still be accurate", look A, then "now bring it into the MelloUI map").

Each continent painted from the game's own data, block by block (4 x 4 terrain tiles, 1024 px, a margin round each),
from fields shared across the continent so no seam shows:
  - the terrain (heights, water) and its distances (to the coast, to the bigger land) on the terrain's own grid
  - seamless noise and the gentle warps from coarse lattices, sampled at each block's pixels
  - each ground texture's colour and each tree/rock model's colour from one pass over all tiles (the client's minimap
    pictures sampled: colours only, no pixel of theirs is kept)
  - every tree's random crown shape seeded by its own position, so a tree across a block edge is the same on both sides
  - the forest opened along roads, water, buildings, dungeon doors and caves
Names, pins and lines are the map's own layers (MapLayers); the towns' buildings are the client's own minimap pictures
by file ID at runtime, under each block's town mask written here (no Blizzard pixels ship).

    python Tools/painted_map/build.py --map kalimdor|ek|zephras [--force]   prep (cached), structures (cached),
        blocks, levels, BLPs, structure masks, Lua
    python Tools/painted_map/build.py --lua                          only MelloUI_Map/MapPainted.lua again
Needs the local exports (Workspace/GameData/WoWExport: terrain_raw, tex0_raw, obj0_raw, m2_raw; db2) and the
simulator's minimap PNGs. Output: MelloUI_Map/Media/Painted/<K|E>/ and MelloUI_Map/MapPainted.lua; the blocks as PNG
and the cache in BuildData (output/painted_map, cache/painted_map).
"""
import json
import math
import os
import pickle
import struct
import sys
import time

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, TOOLS)
import gamefiles as G  # noqa: E402
import structures as ST  # noqa: E402
import forests as F  # noqa: E402
import trace_terrain as TT  # noqa: E402
import blp_dxt  # noqa: E402
from paths import CACHE as CACHE_ROOT, OUTPUT as OUTPUT_ROOT  # noqa: E402

REPO = os.path.dirname(TOOLS)

# the continents: the game's map id, its tiles (x0, x1, y0, y1), its minimap folder, its folder in the addon
# (mm: the client's minimap pictures the colours are read from -- every map's now the current client's, exported by
# file ID to WoWExport/minimap_now and made PNGs in the cache (minimap_pngs); the simulator's pack was older: the user's
# screenshot of Stranglethorn's reshaped coast, 2026-11-28)
MAPS = {"kalimdor": dict(wmap=1, ui=1414, tiles=(19, 48, 9, 55), mm=None, ship="K"),   # (stray 0..2 corner out)
        "ek": dict(wmap=0, ui=1415, tiles=(23, 45, 20, 61), mm=None, ship="E"),
        # (the user, 2026-11-28: "Yes, paint it") Zephras Isle, its own world map, on no continent: its minimap
        # pictures exported by file ID (MapData.minimap[2991]; not in the simulator's pack), made PNGs in the cache
        "zephras": dict(wmap=2991, ui=2521, tiles=(25, 33, 22, 29), mm=None, ship="Z")}
MAP = sys.argv[sys.argv.index("--map") + 1] if "--map" in sys.argv else "kalimdor"
CFG = MAPS[MAP]
WMAP = CFG["wmap"]
OUT = os.path.join(OUTPUT_ROOT, "painted_map", MAP)
CACHE = os.path.join(CACHE_ROOT, "painted_map", MAP)
SHIP_ROOT = os.path.join(REPO, "MelloUI_Map", "Media", "Painted")
SHIP = os.path.join(SHIP_ROOT, CFG["ship"])
LUA = os.path.join(REPO, "MelloUI_Map", "MapPainted.lua")
MM_DIR = os.path.join(G.WS, "Software", "wowsim", "assets", "blizzard", "_forever-1.60.1.70425", "world",
                      "minimaps", CFG["mm"]) if CFG["mm"] else os.path.join(CACHE, "minimaps")

TX0, TX1, TY0, TY1 = CFG["tiles"]
TP = 256                                       # painting pixels a tile
PX = G.TILE / TP                               # 2.083 yards a pixel
UNIT = G.TILE / 128                            # the terrain grid: 4.17 yards
BT = 4                                         # tiles a block side
BS = BT * TP                                   # 1024
MARGIN = 96
WP = (TX1 - TX0 + 1) * TP
HP = (TY1 - TY0 + 1) * TP
NBX = math.ceil((TX1 - TX0 + 1) / BT)
NBY = math.ceil((TY1 - TY0 + 1) / BT)
INK = np.array([0.30, 0.17, 0.11], np.float32)
CROWN_CAP = 24.0 / PX                         # the widest crown, in painting pixels
DEEP = np.array([0.20, 0.31, 0.40], np.float32)   # the open sea (sea.blp): every tile's sea far from land
SHALLOW = np.array([0.47, 0.64, 0.66], np.float32)  # the sea by the shore
ROOF = np.array([0.55, 0.40, 0.30], np.float32)    # a structure painted in (no minimap picture to show there)
FOAM = np.array([0.86, 0.91, 0.86], np.float32)
# (2.1.98; the user: "make the wave ripplets on the map animated") the swell's rings, yards out from the big land,
# each with its spacing to the next: three phases, each ring a third of its spacing nearer the shore than the last;
# the map fades them one after another (MapCanvas' waves), the coarser levels wear the first phase painted in
RINGS = ((28.0, 34.0), (62.0, 48.0), (110.0, 48.0))
WAVE_PHASES = 3
WAVE_LINE = np.array([0.80, 0.88, 0.86], np.float32)   # a ring's colour ...
WAVE_MIX = 0.45                                        # ... over the water (the map's vertex alpha too)
SEA_EDGE = 300.0                               # painting px from the painting's edge where the sea is already flat
PLAIN_RISE = 1.5                               # yards over a sea floor with no water table still counted sea
SEA_SHARE = 1.0                                # % of the drawn ground below such a sea's level
DRAWN_MIN = 0.25                               # a land part the minimap draws less of: sea
MM_DARK = 12                                   # a minimap pixel's brightest channel under this: nothing drawn
STRUCT_KEEP = 128                              # a structure mask's alpha from here on is the structure's (1 bit)
MM_BLACK, MM_BLANK = 10, 400                   # a minimap pixel under MM_BLACK, in a stretch of MM_BLANK: nothing drawn
STRUCT_HOLE = 160                              # a hole inside a structure smaller than this (pixels) is filled

def log(*a):
    print(time.strftime("%H:%M:%S"), *a, flush=True)


# ------------------------------------------------------------------------------------------------- small helpers
def smoothstep_lines(field, every, width):
    f = np.mod(field, every)
    return (f < width) | (f > every - width)


def mix(a, b, t):
    t = np.asarray(t, np.float32)
    if t.ndim >= 1 and t.shape[-1] != 3:
        t = t[..., None]
    return a * (1 - t) + b * t


def hsv_adjust(img, sat, val_mul, val_add):
    hsv = cv2.cvtColor((np.clip(img, 0, 1) * 255).astype(np.uint8), cv2.COLOR_RGB2HSV).astype(np.float32)
    hsv[..., 1] = np.clip(hsv[..., 1] * sat, 0, 255)
    hsv[..., 2] = np.clip(hsv[..., 2] * val_mul + val_add, 0, 255)
    return cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2RGB).astype(np.float32) / 255


def seed_of(x, y):
    return (int(round(x * 8)) * 73856093 ^ int(round(y * 8)) * 19349663) & 0x7FFFFFFF


# ------------------------------------------------------------------------------------------------- the prep pass
_liquid_kinds = {}


def liquid_kinds():
    """(2.1.98; the user: "Felwood water is normally green colour, make sure that the water colours are accurate,
    ungoro crater has lava etc.") the client's liquids (WoWExport/forever_live/db2/LiquidType.csv): {ID: (kind, rgb)}
    -- "water" (the minimap's own water colour: the sea's blues), "tint" (a water of its own colour: swamps, Desolace,
    sandy puddles, hot springs, fel-tainted lakes), "lava" (magma, molten lava), "fel" (the fel's bright pools),
    "tar", "slime"; the colour the minimap's (MinimapStaticCol)"""
    if _liquid_kinds:
        return _liquid_kinds
    import csv
    path = os.path.join(G.EXPORT, "forever_live", "db2", "LiquidType.csv")
    for r in csv.DictReader(open(path, encoding="utf-8")) if os.path.exists(path) else []:
        name = r["Name"].lower()
        c = int(r["MinimapStaticCol"] or 0) & 0xFFFFFF
        rgb = np.array([(c >> 16) & 255, (c >> 8) & 255, c & 255], np.float32) / 255
        if "tar pit" in name:
            kind = "tar"
        elif "lava" in name or "magma" in name:
            kind = "lava"
        elif "fx - fel" in name:
            kind = "fel"
        elif "slime" in name:
            kind = "slime"
        elif c in (0, 0x12a0d5, 0xb6f4f5):
            kind = "water"
        else:
            kind = "tint"
        _liquid_kinds[int(r["ID"])] = (kind, rgb)
    return _liquid_kinds


def liquid_grid():
    """each terrain cell's liquid (its chunk's top layer: the client's LiquidType ID, 0 none), 128 cells a terrain
    tile over the painting's tiles; kept in the cache"""
    path = os.path.join(CACHE, "liquid.npy")
    if os.path.exists(path):
        return np.load(path)
    out = np.zeros(((TY1 - TY0 + 1) * 128, (TX1 - TX0 + 1) * 128), np.int32)
    for (tx, ty), v in G.maid(WMAP).items():
        if TX0 <= tx <= TX1 and TY0 <= ty <= TY1:
            q = np.repeat(np.repeat(G.liquids(v[0]), 8, axis=0), 8, axis=1)
            out[(ty - TY0) * 128:(ty - TY0 + 1) * 128, (tx - TX0) * 128:(tx - TX0 + 1) * 128] = q
    np.save(path, out)
    return out


def flat_to_sea(hf, water):
    """(the user, 2026-11-28: "what is this above azshara?") a land part whose ground lies all at exactly zero, with no
    water table over it, is a placeholder in the game's terrain (Kalimdor's thin L-shaped strip north-east of
    Azshara, tiles 45-48 x 20-21), never an island (every real one rises above zero): sea"""
    lab, n = ndi.label(~water)
    if n == 0:
        return water
    top = ndi.maximum(np.abs(hf), lab, index=np.arange(1, n + 1))
    flat = 1 + np.nonzero(top < 0.05)[0]
    if len(flat):
        water = water | np.isin(lab, flat)
    return water


def drawn_ground(shape):
    """where the client's own minimap pictures draw ground (not near black), on the terrain grid; None without them"""
    out = np.zeros(shape, bool)
    seen = False
    for ty in range(TY0, TY1 + 1):
        for tx in range(TX0, TX1 + 1):
            p = os.path.join(MM_DIR, "map%d_%d.png" % (tx, ty))
            if not os.path.exists(p):
                continue
            seen = True
            m = np.asarray(Image.open(p).convert("RGB").resize((128, 128), Image.BOX)).max(axis=2) >= MM_DARK
            r, c = (ty - TY0) * 128, (tx - TX0) * 128
            out[r:r + 128, c:c + 128] = m[:min(128, shape[0] - r), :min(128, shape[1] - c)]
    return out if seen else None


def plain_sea(hf, water):
    """(Zephras Isle, the user's "Yes, paint it") a world map whose open sea has no water table: its ground runs on
    flat (Zephras Isle's floor at about 1.5 yards) out to the painting's edge. When most of the painting's border is
    dry ground the sea has a level of its own: the lowest ground the client's minimap draws (SEA_SHARE of it lies
    lower; Zephras Isle's: about 160 yards; without minimap pictures, PLAIN_RISE over the border's ground). Dry ground
    joined to the border under that level is sea. A continent's border is sea or missing tiles: nothing changes there"""
    border = np.zeros(water.shape, bool)
    border[0, :] = border[-1, :] = border[:, 0] = border[:, -1] = True
    dry = border & ~water
    if dry.sum() < 0.5 * border.sum():
        return water
    def flood(level):
        low = ~water & (hf < level)
        lab, _ = ndi.label(low)
        keep = np.unique(lab[border & low])
        return water | np.isin(lab, keep[keep > 0])

    floor = flood(float(np.median(hf[dry])) + PLAIN_RISE)   # the flat floor itself (a few of its cells drawn too)
    drawn = drawn_ground(water.shape)
    if drawn is None or not (drawn & ~floor).any():
        return floor
    level = float(np.percentile(hf[drawn & ~floor], SEA_SHARE))
    sea = flood(level)
    # (needles of ground along the terrain's chunk edges stand out of such a sea: a land part the minimap hardly draws
    # is sea too)
    lab, n = ndi.label(~sea)
    if n:
        share = ndi.mean(drawn.astype(np.float32), lab, index=np.arange(1, n + 1))
        sea = sea | np.isin(lab, 1 + np.nonzero(share < DRAWN_MIN)[0])
    log("a sea with no water table: its level %.1f yards; %d land parts, %d of them undrawn" % (
        level, n, int((share < DRAWN_MIN).sum()) if n else 0))
    return sea


def distances(water, hf):
    """the sea's and the land's distances, and the distance to the big land parts (each yards)"""
    ds = (ndi.distance_transform_edt(water) * UNIT).astype(np.float32)
    dl = (ndi.distance_transform_edt(~water) * UNIT).astype(np.float32)
    lab, n = ndi.label(~water)
    area = ndi.sum(np.ones_like(hf), lab, index=np.arange(1, n + 1))
    big = np.isin(lab, 1 + np.nonzero(area >= 1500)[0])
    dd = (ndi.distance_transform_edt(~big) * UNIT).astype(np.float32)
    return ds, dl, dd


def minimap_pngs():
    """the current client's minimap pictures of this map (WoWExport/minimap_now, by MapData.minimap's file IDs) as
    MM_DIR's map<tx>_<ty>.png, made once"""
    os.makedirs(MM_DIR, exist_ok=True)
    made = 0
    for (tx, ty), fd in minimap_files().items():
        out = os.path.join(MM_DIR, "map%d_%d.png" % (tx, ty))
        src = os.path.join(G.EXPORT, "minimap_now", "%d.blp" % fd)
        if not os.path.exists(out) and os.path.exists(src):
            Image.open(src).convert("RGB").save(out)
            made += 1
    if made:
        log("minimap pictures made", made)


def prep():
    path = os.path.join(CACHE, "prep.pkl")
    if os.path.exists(path):
        P = pickle.load(open(path, "rb"))
        if not P.get("flat_rule"):
            # (a cache from before the flat-ground rule: the rule and the distances again, the rest kept)
            water = flat_to_sea(P["h"], P["water"])
            if (water != P["water"]).any():
                log("flat ground to sea:", int((water != P["water"]).sum()), "cells")
                P["water"] = water
                P["ds"], P["dl"], P["dd"] = distances(water, P["h"])
            P["flat_rule"] = True
            pickle.dump(P, open(path, "wb"), protocol=4)
        return P
    os.makedirs(os.path.join(CACHE, "tiles"), exist_ok=True)
    if not CFG["mm"]:
        minimap_pngs()
    log("terrain")
    hg, wg, gx0, gy0 = TT.continent_heights(WMAP)
    r0, c0 = (TY0 - gy0) * 128, (TX0 - gx0) * 128
    NR, NC = (TY1 - TY0 + 1) * 128 + 1, (TX1 - TX0 + 1) * 128 + 1
    h = hg[r0:r0 + NR, c0:c0 + NC].astype(np.float32)
    w = wg[r0:r0 + NR, c0:c0 + NC].astype(np.float32)
    del hg, wg
    gone = ~np.isfinite(h)
    hf = np.where(gone, -200.0, h).astype(np.float32)
    water = (np.isfinite(w) & (w > hf + 0.3)) | gone
    # sea floor with no water table only right at the open ocean (an edge tile's missing chunks); dry ground below
    # the sea's level inland (Thousand Needles' canyon, Un'Goro's crater, Mulgore's low fields) stays land
    near_ocean = ndi.distance_transform_edt(~gone) < 128
    low = ~np.isfinite(w) & (hf < -1.0) & near_ocean
    lab, _ = ndi.label(water | low)
    keep = np.unique(lab[water])
    water |= low & np.isin(lab, keep[keep > 0])
    water = ~ndi.binary_opening(~water, iterations=1)      # one-cell slivers of land at tile edges are sea
    water = plain_sea(hf, water)
    water = flat_to_sea(hf, water)
    log("distances")
    ds, dl, dd = distances(water, hf)
    tiles = {k: v for k, v in G.maid(WMAP).items() if TX0 <= k[0] <= TX1 and TY0 <= k[1] <= TY1}
    log("tiles", len(tiles))
    tex_samples, model_samples = {}, {}
    items, boxes = [], []
    allids = set()
    obj = {}
    for (tx, ty), (root, o0, t0) in tiles.items():
        d, wm = G.obj0(o0)
        obj[(tx, ty)] = d
        boxes += [b for _, b in wm]
        allids.update(m for m, *_ in d if isinstance(m, int))
    nm = G.names(list(allids))
    mboxes = {}
    for n_, ((tx, ty), (root, o0, t0)) in enumerate(sorted(tiles.items())):
        if n_ % 50 == 0:
            log("prep tile", n_, "/", len(tiles))
        ids, W = G.tex0(t0)
        w256 = None
        if W is not None:
            w256 = W.reshape(len(ids), TP, 4, TP, 4).mean(axis=(2, 4)).astype(np.float16)
            np.save(os.path.join(CACHE, "tiles", "w_%d_%d.npy" % (tx, ty)), w256)
            json.dump(ids, open(os.path.join(CACHE, "tiles", "ids_%d_%d.json" % (tx, ty)), "w"))
        p = os.path.join(MM_DIR, "map%d_%d.png" % (tx, ty))
        mm = None
        if os.path.exists(p):
            mm = np.asarray(Image.open(p).convert("RGB").resize((TP, TP), Image.LANCZOS), np.uint8)
            np.save(os.path.join(CACHE, "tiles", "mm_%d_%d.npy" % (tx, ty)), mm)
        gr, gc = (ty - TY0) * 128, (tx - TX0) * 128
        land = ~(ndi.zoom(water[gr:gr + 128, gc:gc + 128].astype(np.float32), 2, order=1) > 0.5)
        if mm is not None and w256 is not None:
            mmf = mm.astype(np.float32) / 255
            for i, tid in enumerate(ids):
                pick = (w256[i] > 0.6) & land & (mmf.max(axis=2) > 0.05)   # (a reshaped tile's black picture: none)
                if pick.sum() >= 20:
                    tex_samples.setdefault(tid, []).append(np.median(mmf[pick], axis=0))
        for m, e, s, hh, sc in obj[(tx, ty)]:
            pth = nm.get(m, "") if isinstance(m, int) else (m or "")
            k = G.kind_of(pth)
            if k not in ("tree", "bush", "rock"):
                continue
            x, y = e / PX - TX0 * TP, s / PX - TY0 * TP
            if not (0 <= x < WP and 0 <= y < HP):
                continue
            gy_, gx_ = int(y / 2), int(x / 2)
            if water[min(gy_, NR - 1), min(gx_, NC - 1)]:
                continue
            if isinstance(m, int) and m not in mboxes:
                mboxes[m] = G.m2_box(m)
            b = mboxes.get(m) if isinstance(m, int) else None
            if b:
                r = 0.40 * 0.5 * ((b[3] - b[0]) + (b[4] - b[1])) * min(sc, 4.0) / PX
            else:
                r = {"tree": 8.0, "bush": 2.4, "rock": 3.2}[k] * min(sc, 2.2) / PX
            if k == "bush" and r < 1.4:
                continue
            items.append((k, pth, float(x), float(y), float(r), seed_of(x, y)))
            if mm is not None:
                lx, ly = int(x - (tx - TX0) * TP), int(y - (ty - TY0) * TP)
                q = max(1, int(r * 0.5))
                a0, a1 = max(ly - q, 0), min(ly + q + 1, TP)
                b0, b1 = max(lx - q, 0), min(lx + q + 1, TP)
                if a1 > a0 and b1 > b0:
                    model_samples.setdefault(pth, []).append(
                        np.median(mm[a0:a1, b0:b1].reshape(-1, 3).astype(np.float32) / 255, axis=0))
    tex_col = {t: np.median(np.array(v), axis=0).astype(np.float32) for t, v in tex_samples.items()}
    fallback = np.median(np.array(list(tex_col.values())), axis=0).astype(np.float32)
    model_col = {}
    for pth, v in model_samples.items():
        c = np.median(np.array(v), axis=0)
        model_col[pth] = hsv_adjust(c[None, None].astype(np.float32), 1.25, 1.10, 8)[0, 0]
    tex_names = G.names(list(tex_col))
    roads = {t for t, n_ in tex_names.items() if "road" in n_ or "cobble" in n_ or "path" in n_.rsplit("/", 1)[-1]}
    # the coarse ground (32 px a tile) for each spot's surroundings
    log("coarse ground")
    coarse = np.zeros(((TY1 - TY0 + 1) * 32, (TX1 - TX0 + 1) * 32, 3), np.float32)
    for (tx, ty) in tiles:
        flat = tile_flat(tx, ty, tex_col, fallback, roads)[0]
        if flat is None:
            continue
        coarse[(ty - TY0) * 32:(ty - TY0) * 32 + 32, (tx - TX0) * 32:(tx - TX0) * 32 + 32] = \
            cv2.resize(flat, (32, 32), interpolation=cv2.INTER_AREA)
    local = np.stack([ndi.gaussian_filter(coarse[..., i], 5) for i in range(3)], axis=-1)
    # seamless noise lattices
    rng = np.random.default_rng(7)
    nb = ndi.gaussian_filter(rng.standard_normal((HP // 16 + 4, WP // 16 + 4)).astype(np.float32), 3.75)
    nf = ndi.gaussian_filter(rng.standard_normal((HP // 2 + 4, WP // 2 + 4)).astype(np.float32), 2.0)
    wx = ndi.gaussian_filter(rng.standard_normal((HP // 8 + 4, WP // 8 + 4)).astype(np.float32), 2.75)
    wy = ndi.gaussian_filter(rng.standard_normal((HP // 8 + 4, WP // 8 + 4)).astype(np.float32), 2.75)
    nb /= nb.std()
    nf /= nf.std()
    wx *= 7.0 / wx.std()
    wy *= 7.0 / wy.std()
    # a broad, gentle warp of the ground's colours only (never the shapes, roads, trees): the game switches a zone's
    # ground textures along straight tile lines; this lets those borders run like a painter's edge (up to ~60 yards)
    wx2 = ndi.gaussian_filter(rng.standard_normal((HP // 64 + 4, WP // 64 + 4)).astype(np.float32), 2.5)
    wy2 = ndi.gaussian_filter(rng.standard_normal((HP // 64 + 4, WP // 64 + 4)).astype(np.float32), 2.5)
    wx2 *= 26.0 / wx2.std()
    wy2 *= 26.0 / wy2.std()
    out = dict(h=hf, water=water, ds=ds, dl=dl, dd=dd, tex_col=tex_col, fallback=fallback, roads=roads,
               model_col=model_col, items=items, boxes=boxes, local=local, nb=nb, nf=nf, wx=wx, wy=wy,
               wx2=wx2, wy2=wy2, flat_rule=True,
               tiles=sorted(tiles))
    pickle.dump(out, open(path, "wb"), protocol=4)
    log("prep done: items", len(items), "boxes", len(boxes), "textures", len(tex_col), "models", len(model_col))
    return out


def tile_flat(tx, ty, tex_col, fallback, roads):
    """a tile's ground at 256 px: each texture's share times its colour; and its road share"""
    p = os.path.join(CACHE, "tiles", "w_%d_%d.npy" % (tx, ty))
    if not os.path.exists(p):
        return None, None
    w = np.load(p).astype(np.float32)
    ids = json.load(open(os.path.join(CACHE, "tiles", "ids_%d_%d.json" % (tx, ty))))
    tot = np.maximum(w.sum(axis=0), 1e-6)
    flat = np.zeros((TP, TP, 3), np.float32)
    road = np.zeros((TP, TP), np.float32)
    for i, tid in enumerate(ids):
        share = w[i] / tot
        flat += share[..., None] * tex_col.get(tid, fallback)
        if tid in roads:
            road += share
    return flat, road


# ------------------------------------------------------------------------------------------------- one block
def sample(arr, ys, xs, scale, order=1):
    return ndi.map_coordinates(arr, [ys / scale, xs / scale], order=order, mode="nearest").astype(np.float32)


def structure_mask(P, X0, Y0, S):
    """the structures over a block's painting pixels (X0, Y0, S x S): 0..1, from each terrain tile's footprint (512 a
    tile) brought to the painting's TP"""
    out = np.zeros((S, S), np.float32)
    for tx in range(TX0 + int(math.floor(X0 / TP)), TX0 + int(math.floor((X0 + S) / TP)) + 1):
        for ty in range(TY0 + int(math.floor(Y0 / TP)), TY0 + int(math.floor((Y0 + S) / TP)) + 1):
            path = P["struct"].get((tx, ty))
            if not path:
                continue
            a = cv2.resize(np.asarray(Image.open(path)), (TP, TP), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
            ox, oy = (tx - TX0) * TP - X0, (ty - TY0) * TP - Y0
            x0, y0 = max(ox, 0), max(oy, 0)
            x1, y1 = min(ox + TP, S), min(oy + TP, S)
            if x1 > x0 and y1 > y0:
                out[y0:y1, x0:x1] = np.maximum(out[y0:y1, x0:x1], a[y0 - oy:y1 - oy, x0 - ox:x1 - ox])
    return out


def render_block(P, bx, by):
    S = BS + 2 * MARGIN
    X0 = bx * BS - MARGIN
    Y0 = by * BS - MARGIN
    yy, xx = np.mgrid[Y0:Y0 + S, X0:X0 + S].astype(np.float32)
    H = sample(P["h"], yy, xx, 2.0)
    wat = sample(P["water"].astype(np.float32), yy, xx, 2.0) > 0.5
    wat = ndi.binary_closing(ndi.binary_opening(np.pad(wat, 4, mode="edge"), iterations=1), iterations=1)[4:-4, 4:-4]
    land = ~wat
    DS = sample(P["ds"], yy, xx, 2.0)
    DL = sample(P["dl"], yy, xx, 2.0)
    DD = sample(P["dd"], yy, xx, 2.0)
    LG = P["liquid"]
    LIQ = LG[np.clip((yy / 2).astype(int), 0, LG.shape[0] - 1), np.clip((xx / 2).astype(int), 0, LG.shape[1] - 1)]
    # (the noise fades out toward the painting's edge: the open sea there is exactly sea.blp's one colour)
    NB = sample(P["nb"], yy, xx, 16.0, order=3) * np.clip(np.minimum(np.minimum(xx, WP - xx), np.minimum(yy, HP - yy))
                                                          / SEA_EDGE, 0, 1)
    NF = sample(P["nf"], yy, xx, 2.0, order=1)
    gy, gx = np.gradient(ndi.gaussian_filter(H, 1.2), PX)
    slope = np.hypot(gx, gy)

    def shade(az, alt):
        az, alt = math.radians(az), math.radians(alt)
        lx, ly, lz = math.sin(az) * math.cos(alt), -math.cos(az) * math.cos(alt), math.sin(alt)
        n = np.sqrt(gx * gx + gy * gy + 1)
        return np.clip((-gx * lx - gy * ly + lz) / n, 0, 1)
    HS = 0.65 * shade(315, 40) + 0.35 * shade(0, 55)
    elev = np.clip(H, 0, 700) / 700.0
    if not land.any():
        img, waves = water(DS, DD, NB, NF, LIQ)
        return img[MARGIN:-MARGIN, MARGIN:-MARGIN], None, [w[MARGIN:-MARGIN, MARGIN:-MARGIN] for w in waves]
    # the ground
    flat = np.zeros((S, S, 3), np.float32)
    road = np.zeros((S, S), np.float32)
    blank = np.ones((S, S), bool)   # (2.1.98: where the client's minimap picture draws nothing -- or there is none)
    t_a, t_b = (X0 // TP) - 1, (X0 + S) // TP + 1
    u_a, u_b = (Y0 // TP) - 1, (Y0 + S) // TP + 1
    for ltx in range(t_a, t_b + 1):
        for lty in range(u_a, u_b + 1):
            tx, ty = ltx + TX0, lty + TY0
            ox, oy = ltx * TP - X0, lty * TP - Y0
            a0, b0 = max(oy, 0), max(ox, 0)
            a1, b1 = min(oy + TP, S), min(ox + TP, S)
            if a1 <= a0 or b1 <= b0:
                continue
            fl, rd = tile_flat(tx, ty, P["tex_col"], P["fallback"], P["roads"])
            if fl is not None:
                flat[a0:a1, b0:b1] = fl[a0 - oy:a1 - oy, b0 - ox:b1 - ox]
                road[a0:a1, b0:b1] = rd[a0 - oy:a1 - oy, b0 - ox:b1 - ox]
            else:
                flat[a0:a1, b0:b1] = P["fallback"]
            mp = os.path.join(CACHE, "tiles", "mm_%d_%d.npy" % (tx, ty))
            if os.path.exists(mp):
                blank[a0:a1, b0:b1] = np.load(mp)[a0 - oy:a1 - oy, b0 - ox:b1 - ox].max(axis=2) < MM_BLACK
    local = np.stack([sample(P["local"][..., i], yy, xx, 8.0) for i in range(3)], axis=-1)
    flat = flat * 0.62 + local * 0.38
    WX = sample(P["wx"], yy, xx, 8.0, order=3) + sample(P["wx2"], yy, xx, 64.0, order=3)
    WY = sample(P["wy"], yy, xx, 8.0, order=3) + sample(P["wy2"], yy, xx, 64.0, order=3)
    ly_, lx_ = np.mgrid[0:S, 0:S].astype(np.float32)
    flat_w = cv2.remap(flat, lx_ + WX, ly_ + WY, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    flat_w = cv2.GaussianBlur(flat_w, (0, 0), 1.2)
    base = hsv_adjust(flat_w, 0.92, 1.10, 8)
    base = mix(base, np.array([0.95, 0.85, 0.70], np.float32), 0.22 * elev)
    base *= (1 + 0.05 * NB[..., None] + 0.03 * NF[..., None])
    base = np.round(base * 30) / 30
    lit = base * (0.46 + 0.72 * HS[..., None]) + (1 - HS[..., None]) * np.array([0.16, 0.06, 0.10]) * 0.30
    hatch = smoothstep_lines(H, 28.0, 2.2) & (slope > 0.6) & land
    lit[hatch] *= 0.82
    beach = np.clip(1 - DL / 30.0, 0, 1) * land
    lit = mix(lit, np.array([0.92, 0.82, 0.60], np.float32), 0.40 * beach)
    rd = ndi.gaussian_filter(road, 0.8) > 0.42
    rd = ndi.binary_opening(rd, iterations=1)
    edge = ndi.binary_dilation(rd, iterations=1) & ~rd
    lit[edge] = lit[edge] * 0.45 + np.array([0.30, 0.18, 0.12]) * 0.55
    lit[rd] = lit[rd] * 0.30 + np.array([0.90, 0.78, 0.58]) * 0.70
    # (2.1.98, the detail: Tools/painted_map/structures.py) the structures -- every building's real footprint, the
    # bridges', docks' and boardwalks' boxes -- here, at the painting's size: the trees keep clear of them (the map
    # draws the client's minimap picture there at runtime, under each terrain tile's own structure mask)
    m = structure_mask(P, X0, Y0, S)
    # (2.1.98; a reshaped stretch of coast -- the Riverglades boat's harbour in Tanaris, Nesingwary's in Stranglethorn --
    # whose minimap picture the client has not drawn yet, all black: the map has no picture to show there) the
    # structures painted in themselves: a roof's colour, lit as the ground, an ink outline
    roofs = (m > 0.5) & ndi.binary_opening(blank, iterations=2)
    if roofs.any():
        shade = (0.70 + 0.45 * HS[roofs])[:, None]
        lit[roofs] = ROOF * shade
        rim = ndi.binary_dilation(roofs, iterations=1) & ~roofs
        lit[rim] = INK
    # what the trees must leave open: roads, rivers and lakes, towns, and the doors of caves and dungeons
    clear = ndi.binary_dilation(rd, iterations=3) | ndi.binary_dilation(wat, iterations=2) | \
        ndi.binary_dilation(m > 0.3, iterations=4)
    for (px_, py_) in P["pois_px"]:
        cx, cy = int(px_ - X0), int(py_ - Y0)
        if -14 <= cx < S + 14 and -14 <= cy < S + 14:
            a0, b0 = max(cy - 12, 0), max(cx - 12, 0)
            a1, b1 = min(cy + 13, S), min(cx + 13, S)
            if a1 > a0 and b1 > b0:
                gy_, gx_ = np.mgrid[a0 - cy:a1 - cy, b0 - cx:b1 - cx]
                clear[a0:a1, b0:b1] |= (gx_ * gx_ + gy_ * gy_) <= 144
    # bushes, rocks, trees
    sel = [it for it in P["items"] if X0 - it[4] - 4 <= it[2] <= X0 + S + it[4] + 4 and
           Y0 - it[4] - 4 <= it[3] <= Y0 + S + it[4] + 4]
    mc = P["model_col"]
    fb = np.array([0.45, 0.40, 0.30], np.float32)
    bushes = [it for it in sel if it[0] == "bush"]
    if bushes:
        shadow = np.zeros((S, S), np.float32)
        for k, pth, x, y, r, sd in bushes:
            cx, cy = int(round(x - X0 + r * 0.45)), int(round(y - Y0 + r * 0.45))
            n = int(math.ceil(r)) + 1
            a0, b0 = max(cy - n, 0), max(cx - n, 0)
            a1, b1 = min(cy + n + 1, S), min(cx + n + 1, S)
            if a1 > a0 and b1 > b0:
                shadow[a0:a1, b0:b1] = np.maximum(shadow[a0:a1, b0:b1], 0.22)
        lit *= (1 - ndi.gaussian_filter(shadow, 1.0)[..., None] * 0.65)
        for k, pth, x, y, r, sd in bushes:
            n = int(math.ceil(r)) + 2
            cx, cy = int(round(x - X0)), int(round(y - Y0))
            a0, b0 = max(cy - n, 0), max(cx - n, 0)
            a1, b1 = min(cy + n + 1, S), min(cx + n + 1, S)
            if a1 <= a0 or b1 <= b0:
                continue
            gy_, gx_ = np.mgrid[a0 - cy:a1 - cy, b0 - cx:b1 - cx].astype(np.float32)
            dist = np.hypot(gx_, gy_)
            al = np.clip(r + 0.5 - dist, 0, 1)[..., None] * 0.75
            light = np.clip(0.5 - (gx_ + gy_) / (2.6 * max(r, 1)), 0, 1)[..., None]
            c = mc.get(pth, fb) * (1 + ((sd % 1000) / 1000 - 0.5) * 0.1)
            col = c * (0.80 + 0.45 * light)
            lit[a0:a1, b0:b1] = lit[a0:a1, b0:b1] * (1 - al) + col * al
    rocks = [(pth, mc.get(pth, fb), x - X0, y - Y0, r, sd) for k, pth, x, y, r, sd in sel if k == "rock"]
    if rocks:
        lit = F.broadleaf(lit, [it[1:] for it in rocks], None, F.ROCK, clear=clear)
    # crowns a little narrower than the model's full spread, the giants held to about 24 yards, so the land shows
    trees = [(pth, mc.get(pth, fb), x - X0, y - Y0, min(r * 0.8, CROWN_CAP), sd)
             for k, pth, x, y, r, sd in sel if k == "tree"]
    if trees:
        broad = [it[1:] for it in trees if F.family(it[0]) == "broad"]
        palms = [it[1:] for it in trees if F.family(it[0]) == "palm"]
        if broad:
            lit = F.broadleaf(lit, broad, None, clear=clear)
        if palms:
            palms = [it for it in palms if not clear[min(max(int(it[2]), 0), S - 1), min(max(int(it[1]), 0), S - 1)]]
            lit = F.palms(lit, palms, None)
    wimg, waves = water(DS, DD, NB, NF, LIQ)
    img = np.where(wat[..., None], wimg, lit)
    coast = land & (DL < 1.6 * PX)
    img[coast] = INK
    waves = [w & wat for w in waves]
    return (np.clip(img, 0, 1)[MARGIN:-MARGIN, MARGIN:-MARGIN], m[MARGIN:-MARGIN, MARGIN:-MARGIN],
            [w[MARGIN:-MARGIN, MARGIN:-MARGIN] for w in waves])


def water(DS, DD, NB, NF, LIQ):
    """the water by its liquid: the sea's blues from the shore out (the open sea, every water the minimap draws in its
    own blue), a water of its own colour (swamps, Desolace, sandy puddles, hot springs) in it, lava and fel as a glowing
    crust with bright cracks and a lit rim, tar black with a sheen, slime green; foam along the shore and the swell's
    rings only on water. Returns (the picture, the rings' phases)"""
    kinds = liquid_kinds()
    t = np.clip(DS / 450.0, 0, 1) ** 0.7
    out = mix(SHALLOW, DEEP, t) * (1 + 0.025 * NB[..., None])
    wet = np.ones(DS.shape, bool)   # (water of some colour: foam and rings)
    for lid in np.unique(LIQ):
        k = kinds.get(int(lid))
        if not k or k[0] == "water":
            continue
        sel = LIQ == lid
        kind, rgb = k
        if kind == "tint":
            lake = np.clip(DS[sel] / 90.0, 0, 1)[:, None] ** 0.8
            shallow = mix(rgb, np.array([0.90, 0.88, 0.80], np.float32), 0.25)
            col = shallow * (1 - lake) + rgb * 0.55 * lake
            out[sel] = col * (1 + 0.025 * NB[sel][:, None])
        elif kind == "fel":
            # (Felwood's rivers and pools: the minimap draws them in this static green -- glowing water, brighter at
            # its edges and in swirls, darker in its depths)
            depth = np.clip(DS[sel] / 40.0, 0, 1)[:, None]
            swirl = np.clip(NF[sel] * 0.25, -0.15, 0.15)[:, None]
            edge = np.minimum(rgb * 1.10 + 0.12, 1)
            deep = rgb * 0.42 + np.array([0.02, 0.06, 0.03], np.float32)
            out[sel] = np.clip(edge * (1 - depth) + deep * depth + swirl * rgb, 0, 1)
            wet[sel] = False
        elif kind == "lava":
            crust = rgb * 0.16 + np.array([0.05, 0.03, 0.02], np.float32)
            bright = np.minimum(rgb * 1.15 + 0.08, 1)
            crack = np.clip(1 - np.abs(NF[sel]) / 0.45, 0, 1) ** 1.5
            rim = np.clip(1 - DS[sel] / 8.0, 0, 1)
            f = np.maximum(crack, 0.85 * rim)[:, None]
            out[sel] = crust * (1 - f) + bright * f
            wet[sel] = False
        elif kind == "tar":
            sheen = np.clip((NF[sel] - 0.9) / 0.6, 0, 1)[:, None]
            out[sel] = np.array([0.07, 0.07, 0.09], np.float32) * (1 - sheen) + np.array([0.30, 0.30, 0.36]) * sheen
            wet[sel] = False
        else:   # slime
            g = np.clip(NF[sel] * 0.4 + 0.5, 0, 1)[:, None]
            out[sel] = rgb * (0.75 + 0.35 * g)
            wet[sel] = False
    waves = []
    for p in range(WAVE_PHASES):
        m = np.zeros(DS.shape, bool)
        for ring, gap in RINGS:
            m |= np.abs(DD - (ring - p * gap / WAVE_PHASES)) < 1.6 * PX
        waves.append(m & (NF > -0.2) & (DS > 14.0) & wet)
    foam = (DS < 9.0) & wet
    out[foam] = out[foam] * 0.45 + FOAM * 0.55
    return out, waves


# ------------------------------------------------------------------------------------------------- places
def to_px(wx, wy):
    """world yards (x north, y west) to the painting's pixels"""
    return (G.ZERO - wy) / PX - TX0 * TP, (G.ZERO - wx) / PX - TY0 * TP


def pois():
    """dungeon and raid doors (QuestListData's entrances) and caves (MapData.caves), in the painting's pixels"""
    import re
    out = []
    ql = open(os.path.join(REPO, "Media", "QuestListData.lua"), encoding="utf-8").read()
    i = ql.find("\tentrances = {")
    j = ql.find("\n\t},", i)
    for m in re.finditer(r'\{(\d+),"([^"]+)",(\d+),(-?[\d.]+),(-?[\d.]+),(\d+),(-?[\d.]+),(-?[\d.]+),(\d)', ql[i:j]):
        if int(m.group(3)) != WMAP:
            continue
        x, y = to_px(float(m.group(4)), float(m.group(5)))
        if 0 <= x < WP and 0 <= y < HP:
            out.append({"kind": "raid" if m.group(9) == "2" else "dungeon", "name": m.group(2),
                        "x": round(x, 1), "y": round(y, 1)})
    md = open(os.path.join(REPO, "MelloUI_Map", "MapData.lua"), encoding="utf-8").read()
    i = md.find("\tcaves = {")
    i = md.find("[%d] = {" % WMAP, i)
    if i < 0:   # (a world map with no caves listed: Zephras Isle)
        return out
    j = md.find("\n\t\t},", i)
    for m in re.finditer(r'\n\t\t\t\{ (-?[\d.]+), (-?[\d.]+), ', md[i:j]):
        x, y = (float(m.group(1)) - TX0) * TP, (float(m.group(2)) - TY0) * TP
        if 0 <= x < WP and 0 <= y < HP:
            out.append({"kind": "cave", "name": "Cave", "x": round(x, 1), "y": round(y, 1)})
    return out


# ------------------------------------------------------------------------------------------------- the addon's files
def blp(rgb):
    """an opaque RGB uint8 image (sides powers of two) as a BLP: DXT1 with its mips"""
    rgba = np.empty(rgb.shape[:2] + (4,), np.uint8)
    rgba[..., :3] = rgb
    rgba[..., 3] = 255
    return blp_dxt.encode_blp(np.ascontiguousarray(rgba), "dxt1", mips=True, effort=1)


def sea_u8():
    return (DEEP * 255 + 0.5).astype(np.uint8)


def ship():
    """the levels from the blocks -- level 0 the blocks themselves, each next level half as sharp with 2 x 2 tiles in
    one, padded with the open sea -- as BLPs (a tile that is only open sea is left out: sea.blp under it shows the
    same); each terrain tile's structure mask (BLP, 1-bit alpha, 512 a tile, its mips); the meta for the Lua file"""
    os.makedirs(SHIP, exist_ok=True)
    for f in os.listdir(SHIP):
        if f.endswith(".blp") or f.endswith(".tga"):
            os.remove(os.path.join(SHIP, f))
    sea = sea_u8()
    cur = {}
    for by in range(NBY):
        for bx in range(NBX):
            p = os.path.join(OUT, "blocks", "%d_%d.png" % (bx, by))
            if os.path.exists(p):
                cur[(bx, by)] = np.asarray(Image.open(p).convert("RGB"))
    cols, rows, level = NBX, NBY, 0
    levels = []
    wdir = os.path.join(OUT, "waves")

    def wave(bx, by, k):
        wp = os.path.join(wdir, "%d_%d_%d.png" % (bx, by, k))
        return np.asarray(Image.open(wp)) > 127 if os.path.exists(wp) else None
    lined = {}
    for (bx, by), im in cur.items():
        w = wave(bx, by, 0)
        if w is not None:
            f = (w * WAVE_MIX)[..., None]
            im = (im * (1 - f) + WAVE_LINE * 255 * f + 0.5).astype(np.uint8)
        lined[(bx, by)] = im
    while True:
        kept = []
        for (c, r), im in sorted(cur.items(), key=lambda kv: (kv[0][1], kv[0][0])):
            if np.abs(im.astype(np.int16) - sea).max() <= 6:
                continue
            open(os.path.join(SHIP, "%d_%d_%d.blp" % (level, c, r)), "wb").write(blp(im))
            kept += [c, r]
        levels.append({"cols": cols, "rows": rows, "tiles": kept})
        log("level", level, "%d x %d" % (cols, rows), "tiles", len(kept) // 2)
        if cols == 1 and rows == 1:
            break
        nc, nr = math.ceil(cols / 2), math.ceil(rows / 2)
        if level == 0:
            cur = lined   # (the coarser levels: the first phase's rings painted in; level 0 the map's own waves)
        nxt = {}
        for r in range(nr):
            for c in range(nc):
                im = np.empty((BS, BS, 3), np.uint8)
                im[:] = sea
                for dy in (0, 1):
                    for dx in (0, 1):
                        part = cur.get((2 * c + dx, 2 * r + dy))
                        if part is not None:
                            h2 = BS // 2
                            im[dy * h2:(dy + 1) * h2, dx * h2:(dx + 1) * h2] = cv2.resize(
                                part, (h2, h2), interpolation=cv2.INTER_AREA)
                nxt[(c, r)] = im
        cur, cols, rows, level = nxt, nc, nr, level + 1
    structs = []
    pictures = minimap_files()
    for (tx, ty), path in sorted(structures().items()):
        a = np.asarray(Image.open(path)) >= STRUCT_KEEP
        drawn = drawn_picture(pictures.get((tx, ty)))
        if drawn is not None:
            # (the user's screenshot of Stranglethorn's reshaped coast, 2026-11-28: the camp's buildings black on the
            # sea -- the client has no minimap picture of a reshaped tile yet, all black there) a structure shows
            # the client's picture only where that picture draws something
            a &= drawn
            if not a.any():
                continue
        # (a building's triangles leave hairline gaps when laid, a dock's planks are each a box: one surface, the
        # holes inside it under STRUCT_HOLE pixels filled -- a courtyard keeps its own. The tile's edge carried on
        # past it while that is done (else the edge wears away: a seam at every tile line inside a town), and a
        # "hole" reaching the edge is the outside, never filled)
        pad = 4
        a = ndi.binary_closing(ndi.binary_dilation(np.pad(a, pad, mode="edge"), iterations=1),
                               iterations=2)[pad:-pad, pad:-pad]
        lab, n = ndi.label(~a)
        if n:
            size = ndi.sum(np.ones_like(lab), lab, index=np.arange(1, n + 1))
            edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
            small = 1 + np.nonzero(size < STRUCT_HOLE)[0]
            a |= np.isin(lab, small[~np.isin(small, edge)])
        rgba = np.full((ST.TP, ST.TP, 4), 255, np.uint8)
        rgba[..., 3] = np.where(a, 255, 0)
        open(os.path.join(SHIP, "s_%d_%d.blp" % (tx - TX0, ty - TY0)), "wb").write(
            blp_dxt.encode_blp(np.ascontiguousarray(rgba), "dxt1a", mips=True, effort=1))
        structs += [tx - TX0, ty - TY0]
    waves = []
    for by in range(NBY):
        for bx in range(NBX):
            ph = [wave(bx, by, k) for k in range(WAVE_PHASES)]
            if all(w is None for w in ph):
                continue
            for j in range(BT):
                for i in range(BT):
                    cut = [None if w is None else w[j * TP:(j + 1) * TP, i * TP:(i + 1) * TP] for w in ph]
                    if not any(c is not None and c.any() for c in cut):
                        continue
                    col, row = bx * BT + i, by * BT + j
                    for k, c in enumerate(cut):
                        rgba = np.zeros((TP, TP, 4), np.uint8)
                        rgba[..., :3] = (WAVE_LINE * 255 + 0.5).astype(np.uint8)
                        if c is not None:
                            rgba[..., 3] = np.where(c, 255, 0)
                        open(os.path.join(SHIP, "w_%d_%d_%d.blp" % (col, row, k)), "wb").write(
                            blp_dxt.encode_blp(np.ascontiguousarray(rgba), "dxt1a", mips=True, effort=1))
                    waves += [col, row]
    sea_file = os.path.join(SHIP_ROOT, "sea.blp")
    if not os.path.exists(sea_file):
        open(sea_file, "wb").write(blp(np.tile(sea, (64, 64, 1))))
    meta = {"wmap": WMAP, "ui": CFG["ui"], "folder": CFG["ship"], "x": TX0, "y": TY0, "levels": levels,
            "structures": structs, "waves": waves}
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"))
    log("shipped", CFG["ship"], "levels", len(levels), "structure masks", len(structs) // 2, "wave tiles",
        len(waves) // 2)


def lua_list(nums, per=24, indent="\t\t\t\t"):
    out = []
    for i in range(0, len(nums), per):
        out.append(indent + ", ".join(str(v) for v in nums[i:i + per]) + ",")
    return "\n".join(out)


def minimap_files():
    """this map's terrain tiles' client minimap pictures by file ID (MapData.minimap's grid of the map, the same the
    map draws at runtime): {(tx, ty): file id}"""
    import re
    src = open(os.path.join(REPO, "MelloUI_Map", "MapData.lua"), encoding="utf-8").read()
    i = src.index("minimap = {")
    j = src.index("[%d] = {" % WMAP, i)
    a = src.index("tiles = {", j)
    nums = [int(n) for n in re.findall(r"-?\d+", src[a:src.index("}", a)])]
    return {(nums[k], nums[k + 1]): nums[k + 2] for k in range(0, len(nums) - 2, 3)}


def drawn_picture(fdid):
    """where the client's current minimap picture (WoWExport/minimap_now, exported by file ID) draws something, at
    the structure masks' 512 a tile: a bool array, or None without the file. A near-black stretch bigger than a
    building's shadow (MM_BLANK pixels joined) is nothing drawn"""
    if not fdid:
        return None
    path = os.path.join(G.EXPORT, "minimap_now", "%d.blp" % fdid)
    if not os.path.exists(path):
        return None
    a = np.asarray(Image.open(path).convert("RGB").resize((ST.TP, ST.TP), Image.BILINEAR)).max(axis=2) < MM_BLACK
    lab, n = ndi.label(a)
    if n:
        size = ndi.sum(a, lab, index=np.arange(1, n + 1))
        a = np.isin(lab, 1 + np.nonzero(size >= MM_BLANK)[0])
    return ~ndi.binary_dilation(a, iterations=2)


def structures():
    """this map's terrain tiles with structures: {(tx, ty): its footprint mask (PNG, 512 a tile)} -- made once
    (Tools/painted_map/structures.py), kept in the cache"""
    tiles = [t for t in G.maid(WMAP) if TX0 <= t[0] <= TX1 and TY0 <= t[1] <= TY1]
    return ST.footprints(WMAP, tiles, os.path.join(CACHE, "struct"))


def write_lua():
    """MelloUI_Map/MapPainted.lua from each continent's meta.json (both, whichever was painted last)"""
    lines = [
        "--------------------------------------------------------------------------------",
        "-- MelloUI Map's painted continents, made by Tools/painted_map/build.py (docs/plans/painted-map.md) from the",
        "-- client's own terrain, ground layers and placed models: never edit by hand (run the tool).",
        "--   [world map ID] = { folder, x, y: its first terrain tile (the minimap grid's column, row), levels: from 0",
        "--     (a tile 4 x 4 terrain tiles) up, each twice the last: cols, rows, tiles = { col, row, ... } (the files",
        "--     <level>_<col>_<row>; a tile left out is open sea), ui: its continent's uiMapID, structures = { col,",
        "--     row, ... }: the terrain tiles (from x, y) with structures -- buildings, bridges, docks -- each its mask",
        "--     s_<col>_<row>, where the client's own minimap picture of that terrain tile shows; waves = { col, row,",
        "--     ... }: the terrain tiles with the swell's rings, each its phases w_<col>_<row>_<0..2> (the map fades them",
        "--     one after another) }",
        "--------------------------------------------------------------------------------",
        "",
        "local _, ns = ...",
        "",
        "ns.MapPainted = {",
        '\tdir = "Interface\\\\AddOns\\\\MelloUI_Map\\\\Media\\\\Painted\\\\",',
        '\tsea = "sea",',
        "\tblock = %d,   -- terrain tiles a level-0 tile's side" % BT,
    ]
    for name in ("ek", "kalimdor", "zephras"):
        p = os.path.join(OUTPUT_ROOT, "painted_map", name, "meta.json")
        if not os.path.exists(p):
            continue
        m = json.load(open(p))
        lines.append("\t[%d] = { ui = %d, folder = \"%s\", x = %d, y = %d, levels = {"
                     % (m["wmap"], MAPS[name]["ui"], m["folder"], m["x"], m["y"]))
        for lv in m["levels"]:
            lines.append("\t\t{ cols = %d, rows = %d, tiles = {" % (lv["cols"], lv["rows"]))
            if lv["tiles"]:
                lines.append(lua_list(lv["tiles"]))
            lines.append("\t\t} },")
        lines.append("\t}, structures = {")
        if m.get("structures"):
            lines.append(lua_list(m["structures"], per=24, indent="\t\t"))
        lines.append("\t}, waves = {")
        if m.get("waves"):
            lines.append(lua_list(m["waves"], per=24, indent="\t\t"))
        lines.append("\t} },")
    lines.append("}")
    open(LUA, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    log("wrote", LUA)


# ------------------------------------------------------------------------------------------------- run
def main():
    if "--lua" in sys.argv:
        write_lua()
        return
    force = "--force" in sys.argv
    os.makedirs(os.path.join(OUT, "blocks"), exist_ok=True)
    P = prep()
    P["struct"] = structures()
    P["liquid"] = liquid_grid()
    os.makedirs(os.path.join(OUT, "waves"), exist_ok=True)
    log("structure tiles", len(P["struct"]))
    P["pois_px"] = [(p["x"], p["y"]) for p in pois()]
    log("doors and caves", len(P["pois_px"]))
    t0 = time.time()
    done = 0
    for by in range(NBY):
        for bx in range(NBX):
            p = os.path.join(OUT, "blocks", "%d_%d.png" % (bx, by))
            if os.path.exists(p) and not force:
                continue
            img, _m, waves = render_block(P, bx, by)
            Image.fromarray((img * 255 + 0.5).astype(np.uint8)).save(p)
            for k, w in enumerate(waves):
                wp = os.path.join(OUT, "waves", "%d_%d_%d.png" % (bx, by, k))
                if w.any():
                    Image.fromarray((w * 255).astype(np.uint8)).save(wp)
                elif os.path.exists(wp):
                    os.remove(wp)
            done += 1
            log("block %d,%d  (%d done, %.0f s each)" % (bx, by, done, (time.time() - t0) / done))
    ship()
    write_lua()


if __name__ == "__main__":
    main()
