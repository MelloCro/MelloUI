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
import trails as TR  # noqa: E402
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
        "zephras": dict(wmap=2991, ui=2521, tiles=(25, 33, 22, 29), mm=None, ship="Z", sky=True)}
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
TINT_COL = {}   # (main(): liquid_colours())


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


# (2.1.104; the user: "check the whole map ... we dont want to confuse people") a water of its own colour (a
# swamp's, a mud's) painted in its static colour, lightened toward sand and wholly foam where narrow, drew Dustwallow's
# channels, Un'Goro's river and the Swamp of Sorrows' pools as pale lines, like roads; the client's minimap draws them
# nearly black (Un'Goro's swamp 0.06 0.07 0.04 against its static 0.66 0.61 0.11). Such a water takes the minimap's own
# colour over it -- the darkest quarter of what the minimap draws under its cells, a cell in from its shore (the rest
# is its rims and the ground beside a narrow channel) -- lighter at its shore; where it is measured well
# (TINT_SAMPLES cells or more: a hot spring's or a puddle's few cells keep their static colour)
TINT_SAMPLES = 1500
TINT_EDGE, TINT_DEEP = 1.4, 0.9


def liquid_colours(LIQ):
    """{liquid ID: the minimap's colour over it} for the "tint" waters measured well; kept in the cache"""
    path = os.path.join(CACHE, "liquid_colours.json")
    if os.path.exists(path):
        return {int(k): np.array(v, np.float32) for k, v in json.load(open(path)).items()}
    kinds = liquid_kinds()
    out = {}
    rng = np.random.default_rng(1)
    for lid in np.unique(LIQ):
        if kinds.get(int(lid), ("",))[0] != "tint":
            continue
        ys, xs = np.nonzero(ndi.binary_erosion(LIQ == lid, iterations=1))
        if len(ys) < TINT_SAMPLES:
            continue
        pick = rng.choice(len(ys), min(len(ys), 4000), replace=False)
        cols, pics = [], {}
        for y, x in zip(ys[pick], xs[pick]):
            t = (x // 128 + TX0, y // 128 + TY0)
            if t not in pics:
                mp = os.path.join(MM_DIR, "map%d_%d.png" % t)
                pics[t] = np.asarray(Image.open(mp).convert("RGB").resize((512, 512))) if os.path.exists(mp) else None
            if pics[t] is not None:
                cols.append(pics[t][(y % 128) * 4 + 2, (x % 128) * 4 + 2])
        if len(cols) >= TINT_SAMPLES:
            c = np.array(cols, np.float32) / 255
            dark = np.argsort(c @ np.array([0.3, 0.59, 0.11], np.float32))[:len(c) // 4]
            out[int(lid)] = c[dark].mean(axis=0).astype(np.float32)
    json.dump({str(k): v.tolist() for k, v in out.items()}, open(path, "w"))
    return out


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


# (2.1.104; the user: "some roads are not drawn ... there is a small road that you can climb in the upper left part of
# mulgore") a road texture's share decides the painted road by hysteresis: a pixel over ROAD_WEAK is road where it
# joins one over ROAD_STRONG, so a narrow road stays whole instead of breaking into dashes; specks under ROAD_SPECK
# pixels go. (Before: one cut at 0.42 and a binary opening, which took every road under 3 px -- 6 yards -- away: the
# climb from Mulgore's north-west fields, the thinning roads round Rog'mar)
ROAD_STRONG, ROAD_WEAK, ROAD_SPECK = 0.42, 0.18, 6
EIGHT = np.ones((3, 3), bool)


def road_mask(road):
    b = ndi.gaussian_filter(road, 0.8)
    weak = b > ROAD_WEAK
    lab, n = ndi.label(weak, structure=EIGHT)
    if n == 0:
        return weak
    keep = np.zeros(n + 1, bool)
    keep[np.unique(lab[b > ROAD_STRONG])] = True
    keep[0] = False
    sizes = ndi.sum(weak, lab, np.arange(n + 1))
    keep &= sizes >= ROAD_SPECK
    return keep[lab]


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


def trail_mask(P, X0, Y0, S):
    """(2.1.104) the trails (Tools/painted_map/trails.py: Forever's plateau west of Mulgore and Deadwind Pass draw
    them in a ground texture of their own, not a road texture) in this block's window, 3 px wide: painted as the roads
    are (the user's pick "A, like a road")"""
    tr = P.get("trails")
    m = np.zeros((S, S), bool)
    if tr is None:
        return m
    x = np.round(tr[0] - TX0 * TP - X0).astype(int)
    y = np.round(tr[1] - TY0 * TP - Y0).astype(int)
    keep = (x >= 0) & (x < S) & (y >= 0) & (y < S)
    m[y[keep], x[keep]] = True
    return ndi.binary_dilation(m, structure=np.ones((3, 3), bool))


# (2.1.104; the user: "Zephras isle is actually in the air, but i dont want a square sky texture around it, the sky
# texture should be more immersive", then "Build both" to the sketch) a map in the sky (CFG sky): its painting is
# see-through round its land -- the world's own ocean shows far below -- with soft clouds hugging its cliffs, thinning
# to nothing well inside its rectangle (no edge ever shows), the rock under its cliffs tapering down, and its shadow
# (and the clouds') on the sea below. Its own lakes and rivers stay water. Made once for the whole map (the clouds'
# noise is one field), cached in sky.npz
SKY_SHIFT = (150, 115)        # the isle's shadow: painting px down and to the right (the sun from the north-west)
SKY_SHADOW, SKY_CLOUD_SHADOW = 0.62, 0.28
SKY_LIT = np.array([0.98, 0.98, 0.97], np.float32)
SKY_SHADE = np.array([0.66, 0.72, 0.82], np.float32)
SKY_ROCK_TOP = np.array([0.36, 0.31, 0.26], np.float32)
SKY_ROCK_DEEP = np.array([0.12, 0.11, 0.12], np.float32)
SKY_VERSION = 2
SKY_FLOAT_MIN = 20            # painting px: a structure piece off the land smaller than this is left out


def _smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def _fbm(H, W, seed, scales, gains):
    out = np.zeros((H, W), np.float32)
    r = np.random.default_rng(seed)
    for s, g in zip(scales, gains):
        n = r.standard_normal((H // s + 3, W // s + 3)).astype(np.float32)
        n = np.asarray(Image.fromarray(n).resize(((W // s + 3) * s, (H // s + 3) * s), Image.BICUBIC))[:H, :W]
        out += g * n
    return out / out.std()


def sky_layer(P):
    """the sky round a map in the sky, over the whole painting: (its land's alpha, the sky's colour premultiplied,
    the sky's alpha, what floats off the land: its colour and alpha) -- HP x WP; or None for a map on the ground.
    (2.1.104; the user's look at Zephras' south: its pier to the floating islets and its airship towers are models
    out over the void, no terrain under them) a structure piece off the land is painted in, in the colour the client's
    minimap draws under it (its median: one colour a piece, as the build reads a texture's colour), an ink rim; it
    floats as the land does (the rock under it, its shadow)"""
    if not CFG.get("sky"):
        return None
    path = os.path.join(CACHE, "sky.npz")
    if os.path.exists(path):
        z = np.load(path)
        if int(z["version"]) == SKY_VERSION:
            return (z["land"].astype(np.float32), z["col"].astype(np.float32), z["alpha"].astype(np.float32),
                    z["fcol"].astype(np.float32), z["falpha"].astype(np.float32))
    H, W = HP, WP
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    wat = sample(P["water"].astype(np.float32), yy, xx, 2.0) > 0.5
    liq = sample((P["liquid"] > 0).astype(np.float32), yy, xx, 2.0, order=0) > 0.5
    solid = ndi.binary_fill_holes(ndi.binary_closing(~wat | liq, iterations=2))
    land = ndi.gaussian_filter(solid.astype(np.float32), 0.8)
    # what floats off the land: the structures out over the void, each piece in its minimap colour
    sm = structure_mask(P, 0, 0, max(H, W))[:H, :W] > 0.5
    extra = ndi.binary_closing(sm & ~solid, iterations=1) & ~solid
    lab, n = ndi.label(extra)
    fcol = np.zeros((H, W, 3), np.float32)
    falpha = np.zeros((H, W), np.float32)
    if n:
        sizes = ndi.sum(extra, lab, np.arange(n + 1))
        keep = sizes >= SKY_FLOAT_MIN
        keep[0] = False
        extra = keep[lab]
        mm = np.zeros((H, W, 3), np.float32)
        for tx in range(TX0, TX1 + 1):
            for ty in range(TY0, TY1 + 1):
                mp = os.path.join(MM_DIR, "map%d_%d.png" % (tx, ty))
                if os.path.exists(mp):
                    a = np.asarray(Image.open(mp).convert("RGB").resize((TP, TP), Image.BILINEAR)).astype(np.float32)
                    mm[(ty - TY0) * TP:(ty - TY0 + 1) * TP, (tx - TX0) * TP:(tx - TX0 + 1) * TP] = a / 255
        lab, n = ndi.label(extra)
        for k in range(1, n + 1):
            sel = lab == k
            c = np.median(mm[sel], axis=0)
            fcol[sel] = c * 1.05
        rim = ndi.binary_dilation(extra, iterations=1) & ~extra & ~solid
        fcol[rim] = INK
        falpha = ndi.gaussian_filter((extra | rim).astype(np.float32), 0.6)
        solid = solid | extra
    dist = ndi.distance_transform_edt(~solid)
    edge = np.minimum(np.minimum(yy, H - 1 - yy), np.minimum(xx, W - 1 - xx))
    keep_in = _smooth(20, 170, edge)
    near, far = np.exp(-dist / 95.0), np.exp(-dist / 240.0)
    dens = (_fbm(H, W, 21, (160, 80, 40, 20, 10, 5), (1.0, 0.55, 0.32, 0.18, 0.10, 0.05)) * 0.55
            + 1.25 * near + 0.55 * far - 0.95)
    cover = np.clip(_smooth(-0.15, 0.9, dens) * keep_in * _smooth(3, 16, dist), 0, 1) * 0.9
    blur = ndi.gaussian_filter(cover, 5)
    light = np.clip(0.55 + 6.0 * (blur - ndi.shift(blur, (6, 6), order=1)), 0, 1)[..., None]
    cloud = SKY_SHADE * (1 - light) + SKY_LIT * light
    isle_sh = ndi.shift(ndi.gaussian_filter(solid.astype(np.float32), 34), SKY_SHIFT, order=1) * keep_in
    cloud_sh = ndi.shift(ndi.gaussian_filter(cover, 9), (24, 18), order=1)
    rock_a = np.zeros((H, W), np.float32)
    rock_c = np.zeros((H, W, 3), np.float32)
    m = solid.copy()
    steps = 34
    for k in range(1, steps + 1):
        if k % 2 == 0:
            m = ndi.binary_erosion(m, iterations=3)
        sel = (ndi.shift(m.astype(np.float32), (k * 3.2, k * 1.2), order=0) > 0.5) & (rock_a == 0) & ~solid
        t = k / steps
        rock_c[sel] = SKY_ROCK_TOP * (1 - t) + SKY_ROCK_DEEP * t
        rock_a[sel] = 1 - 0.55 * t ** 1.5
    rock_c = np.clip(rock_c + (_fbm(H, W, 33, (40, 10, 4), (0.3, 0.5, 0.4)) * 0.06)[..., None], 0, 1)
    # the layers over nothing, bottom up (premultiplied): the isle's shadow and the clouds' (black), the clouds, rock
    col = np.zeros((H, W, 3), np.float32)
    alpha = np.zeros((H, W), np.float32)
    for c, a in ((None, SKY_SHADOW * isle_sh), (None, SKY_CLOUD_SHADOW * cloud_sh), (cloud, cover),
                 (rock_c, rock_a)):
        a = np.clip(a, 0, 1)
        col = col * (1 - a[..., None]) + (0 if c is None else c * a[..., None])
        alpha = alpha * (1 - a) + a
    np.savez(path, land=land.astype(np.float16), col=col.astype(np.float16), alpha=alpha.astype(np.float16),
             fcol=fcol.astype(np.float16), falpha=falpha.astype(np.float16), version=SKY_VERSION)
    return land, col, alpha, fcol, falpha


def sky_window(P, img, waves, LIQ, X0, Y0, S):
    """a block's painting (RGB, its window S x S at X0, Y0) in the sky: RGBA, the land over the sky; the swell's rings
    only on the isle's own waters"""
    land, col, alpha = P["sky"][:3]
    fcol, falpha = P["sky"][3:5] if len(P["sky"]) >= 5 else (None, None)
    a0, b0 = max(Y0, 0), max(X0, 0)
    a1, b1 = min(Y0 + S, land.shape[0]), min(X0 + S, land.shape[1])
    L = np.zeros((S, S), np.float32)
    C = np.zeros((S, S, 3), np.float32)
    A = np.zeros((S, S), np.float32)
    FC = np.zeros((S, S, 3), np.float32)
    FA = np.zeros((S, S), np.float32)
    if a1 > a0 and b1 > b0:
        sl = (slice(a0 - Y0, a1 - Y0), slice(b0 - X0, b1 - X0))
        L[sl] = land[a0:a1, b0:b1]
        C[sl] = col[a0:a1, b0:b1]
        A[sl] = alpha[a0:a1, b0:b1]
        if fcol is not None:
            FC[sl] = fcol[a0:a1, b0:b1]
            FA[sl] = falpha[a0:a1, b0:b1]
    # (what floats off the land laid over the painting there -- open water under it -- and counted as land)
    img = img * (1 - FA[..., None]) + FC * FA[..., None]
    L = np.maximum(L, FA)
    pc = img * L[..., None] + C * (1 - L[..., None])
    pa = L + A * (1 - L)
    rgb = np.where(pa[..., None] > 1e-4, pc / np.maximum(pa, 1e-4)[..., None], 0)
    out = np.concatenate([np.clip(rgb, 0, 1), pa[..., None]], axis=2)
    return out, [w & (LIQ > 0) for w in waves]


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
        if P.get("sky") is not None:
            img, waves = sky_window(P, img, waves, LIQ, X0, Y0, S)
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
    rd = road_mask(road) | trail_mask(P, X0, Y0, S)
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
    if P.get("sky") is not None:
        img, waves = sky_window(P, np.clip(img, 0, 1), waves, LIQ, X0, Y0, S)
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
        if kind == "tint" and int(lid) in TINT_COL:
            # (the minimap's own colour: lighter at its shore, darker in its depths; no foam, no rings)
            depth = np.clip(DS[sel] / 60.0, 0, 1)[:, None] ** 0.8
            col = TINT_COL[int(lid)]
            shade = TINT_EDGE * (1 - depth) + TINT_DEEP * depth
            out[sel] = np.clip(col * shade, 0, 1) * (1 + 0.03 * NB[sel][:, None])
            wet[sel] = False
        elif kind == "tint":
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


def half(im, h2):
    """a tile at half its size; RGBA by its premultiplied colour (a see-through edge never darkens)"""
    if im.shape[2] == 3:
        return cv2.resize(im, (h2, h2), interpolation=cv2.INTER_AREA)
    f = im.astype(np.float32) / 255
    pm = np.concatenate([f[..., :3] * f[..., 3:], f[..., 3:]], axis=2)
    pm = cv2.resize(pm, (h2, h2), interpolation=cv2.INTER_AREA)
    a = pm[..., 3:]
    rgb = np.where(a > 1e-4, pm[..., :3] / np.maximum(a, 1e-4), 0)
    return (np.concatenate([np.clip(rgb, 0, 1), a], axis=2) * 255 + 0.5).astype(np.uint8)


def ship():
    """the levels from the blocks -- level 0 the blocks themselves, each next level half as sharp with 2 x 2 tiles in
    one, padded with the open sea -- as BLPs (a tile that is only open sea is left out: sea.blp under it shows the
    same); each terrain tile's structure mask (BLP, 1-bit alpha, 512 a tile, its mips); the meta for the Lua file"""
    os.makedirs(SHIP, exist_ok=True)
    for f in os.listdir(SHIP):
        if f.endswith(".blp") or f.endswith(".tga"):
            os.remove(os.path.join(SHIP, f))
    sky = bool(CFG.get("sky"))
    nch = 4 if sky else 3
    sea = np.zeros(4, np.uint8) if sky else sea_u8()   # (a map in the sky: padded with nothing, not the open sea)
    cur = {}
    for by in range(NBY):
        for bx in range(NBX):
            p = os.path.join(OUT, "blocks", "%d_%d.png" % (bx, by))
            if os.path.exists(p):
                cur[(bx, by)] = np.asarray(Image.open(p).convert("RGBA" if sky else "RGB"))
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
            im = im.copy()
            im[..., :3] = (im[..., :3] * (1 - f) + WAVE_LINE * 255 * f + 0.5).astype(np.uint8)
        lined[(bx, by)] = im
    while True:
        kept = []
        for (c, r), im in sorted(cur.items(), key=lambda kv: (kv[0][1], kv[0][0])):
            if sky and im[..., 3].max() <= 2:
                continue
            if not sky and np.abs(im.astype(np.int16) - sea).max() <= 6:
                continue
            data = blp_dxt.encode_blp(np.ascontiguousarray(im), "dxt5", mips=True, effort=1) if sky else blp(im)
            open(os.path.join(SHIP, "%d_%d_%d.blp" % (level, c, r)), "wb").write(data)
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
                im = np.empty((BS, BS, nch), np.uint8)
                im[:] = sea
                for dy in (0, 1):
                    for dx in (0, 1):
                        part = cur.get((2 * c + dx, 2 * r + dy))
                        if part is not None:
                            h2 = BS // 2
                            im[dy * h2:(dy + 1) * h2, dx * h2:(dx + 1) * h2] = half(part, h2)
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
            "structures": structs, "waves": waves, "sky": sky}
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
        "--     one after another); sky = true: a map in the sky, its painting see-through round its land (the",
        "--     world's own ocean far below) }",
        "--   sea: the open sea's one colour under every painting; ocean: the whole world's sea by its depths, one",
        "--     picture over the ground's paintings, clear at the shores (Tools/painted_map/ocean.py)",
        "--------------------------------------------------------------------------------",
        "",
        "local _, ns = ...",
        "",
        "ns.MapPainted = {",
        '\tdir = "Interface\\\\AddOns\\\\MelloUI_Map\\\\Media\\\\Painted\\\\",',
        '\tsea = "sea",',
        "\tblock = %d,   -- terrain tiles a level-0 tile's side" % BT,
    ]
    if os.path.exists(os.path.join(SHIP_ROOT, "ocean.tga")):
        lines.insert(len(lines) - 1, '\tocean = "ocean",')
    for name in ("ek", "kalimdor", "zephras"):
        p = os.path.join(OUTPUT_ROOT, "painted_map", name, "meta.json")
        if not os.path.exists(p):
            continue
        m = json.load(open(p))
        lines.append("\t[%d] = { ui = %d, folder = \"%s\", x = %d, y = %d,%s levels = {"
                     % (m["wmap"], MAPS[name]["ui"], m["folder"], m["x"], m["y"],
                        " sky = true," if m.get("sky") else ""))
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
    P["sky"] = sky_layer(P)
    TINT_COL.update(liquid_colours(P["liquid"]))
    log("waters in the minimap's colour", sorted(TINT_COL))
    P["trails"] = TR.centres(WMAP, os.path.join(CACHE, "tiles"), CACHE)
    hand = TR.traced(MAP)
    if hand is not None:
        P["trails"] = hand if P["trails"] is None else (np.concatenate([P["trails"][0], hand[0]]),
                                                        np.concatenate([P["trails"][1], hand[1]]))
    log("trail pixels", 0 if P["trails"] is None else len(P["trails"][0]))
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
