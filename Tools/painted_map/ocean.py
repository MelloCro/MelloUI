"""MelloUI Map's open ocean (2.1.108; the user, 2026-12-01, with a picture of the world's view and each continent's
painting boxed in green: "can we add more detail to the open ocean area ... the cutoff where open sea is, which leaves
the other part of the sea with less detail, lets make the water area more beautifull and detailed"; the pick of
ocean_sketch: "B", Depths).

Before: each continent's painting carried its own sea (a faint noise that faded out toward the painting's edge), and
past it the open sea was one flat colour (sea.blp): the noise ended in a box round each continent.

Now ONE picture of the whole world's sea lies over the paintings (MapCanvas' place kind "paintocean"), see-through at
the shores: a lighter shelf round every coast, then deeper and darker the farther from every shore, mottled all over.
Its colour is by the distance from the real coastlines of every painted continent together (each painting's own water
grid, laid where the map lays the painting), so nothing ends at a painting's edge. The paintings stay as they are:
their land and their shore water show through where the picture is clear (out to SHORE[0] yards from the land, gone
at SHORE[1]), the picture hides their far sea.

    python Tools/painted_map/ocean.py [--check]     ->   MelloUI_Map/Media/Painted/ocean.tga

Needs each painted continent's cache (Workspace/BuildData/cache/painted_map/<map>/prep.pkl: build.py's prep) and its
meta.json; the world's land is cached beside them (ocean_land.npz), so a second run needs neither the 500 MB pickles
nor a minute. A map in the sky (Zephras Isle) is no coast: the sea runs deep under it.
"""
import json
import os
import pickle
import re
import struct
import sys

import cv2
import numpy as np
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
sys.path.insert(0, TOOLS)
from paths import CACHE as CACHE_ROOT, OUTPUT as OUTPUT_ROOT  # noqa: E402

REPO = os.path.dirname(TOOLS)
OUT = os.path.join(REPO, "MelloUI_Map", "Media", "Painted", "ocean.tga")
DATA = os.path.join(REPO, "MelloUI_Map", "MapData.lua")
LAND = os.path.join(CACHE_ROOT, "painted_map", "ocean_land.npz")
MAPS = ("ek", "kalimdor", "zephras")           # build.py's names (a sky map among them is skipped)

W, H = 1002, 668                               # the map's world, in its units (MapCanvas' Canvas.W, Canvas.H)
TILE_YD = 1600.0 / 3                           # a terrain tile's side, yards
GRID = 4                                       # cells a world unit the sea is worked out on (about 11 yards a cell)
PX_W, PX_H = 2048, 1024                        # the picture (stretched over the world: about 22 x 29 yards a pixel)
# the sketch's numbers were pixels of the simulator's picture of the world's view (1347 px across 1002 units)
SKETCH_YD = None                               # (set in main: yards a sketch pixel)
SHORE = (3.0, 17.0)                            # the painting's own shore water: all of it to here, none from here (sketch px)
SHELF = np.array([0.33, 0.52, 0.60], np.float32)
MIDSEA = np.array([0.20, 0.34, 0.47], np.float32)
ABYSS = np.array([0.09, 0.17, 0.29], np.float32)
SHELF_TO = (4.0, 70.0)                         # the shelf's colour gives way to the mid sea's over these (sketch px)
ABYSS_TO = (60.0, 300.0)                       # ... and the mid sea's to the abyss's
WANDER = ((46.0, 26.0, 11), (14.0, 7.0, 23))   # the coast's distance wanders: (the noise's size, its reach, its seed)
GRAIN = (2.2, 31)                              # a fine grain: its size (sketch px), its seed
MOTTLE = (0.045, 0.02)                         # how much the mid noise and the grain lighten and darken the colour
SOFT = (14.0, 10.0, 60.0)                      # far from the shore the distance is softened (no crease where two
#                                                coasts' distances meet): the blur, from where, to where (sketch px)
CHANNEL = 150.0                                # water joined to the open sea only through a channel narrower than
#                                                twice this (yards) is inland: a lake and its river stay the painting's


def log(*a):
    print(*a, flush=True)


def smooth(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def noise(shape, sigma, seed):
    """soft noise, -1 .. 1: white noise blurred (worked out at a size the blur allows, then enlarged)"""
    step = max(1, int(sigma // 6))
    h, w = (shape[0] + step - 1) // step, (shape[1] + step - 1) // step
    r = np.random.RandomState(seed).randn(h, w).astype(np.float32)
    n = ndi.gaussian_filter(r, sigma / step)
    if step > 1:
        n = cv2.resize(n, (shape[1], shape[0]), interpolation=cv2.INTER_CUBIC)
    n -= n.mean()
    return n / (np.abs(n).max() + 1e-6)


def grids():
    """each painted map's terrain grid on the world: MapData.minimap's [mapID] = { x, y, w, h } (a tile's place and
    size, shares of the world)"""
    text = open(DATA, encoding="utf-8").read()
    at = text.index("minimap = {")
    out = {}
    for m in re.finditer(r"\[(\d+)\] = \{ x = ([-\d.]+), y = ([-\d.]+), w = ([-\d.]+), h = ([-\d.]+),", text[at:]):
        out[int(m.group(1))] = tuple(float(m.group(i)) for i in (2, 3, 4, 5))
    return out


def sources():
    """the painted maps with ground under them: (name, its pickle, its meta)"""
    out = []
    for name in MAPS:
        meta = os.path.join(OUTPUT_ROOT, "painted_map", name, "meta.json")
        prep = os.path.join(CACHE_ROOT, "painted_map", name, "prep.pkl")
        if os.path.exists(meta) and os.path.exists(prep):
            m = json.load(open(meta))
            if not m.get("sky"):
                out.append((name, prep, m))
    return out


def world_land():
    """the land of every painted continent on the world's grid (H * GRID rows, W * GRID columns; the share of each
    cell that is not water, lakes counted water here), cached by the pickles' times"""
    src = sources()
    stamp = json.dumps([[n, os.path.getmtime(p), m["x"], m["y"]] for n, p, m in src] + [W, H, GRID])
    if os.path.exists(LAND):
        z = np.load(LAND, allow_pickle=False)
        if str(z["stamp"]) == stamp:
            return z["land"]
    g = grids()
    land = np.zeros((H * GRID, W * GRID), np.float32)
    for name, prep, m in src:
        gx, gy, gw, gh = g[m["wmap"]]
        log("reading", name, "(its water grid)")
        water = pickle.load(open(prep, "rb"))["water"]
        rows, cols = (water.shape[0] - 1) // 128, (water.shape[1] - 1) // 128
        # the grid's rect on the world, in cells
        x0, y0 = (gx + m["x"] * gw) * W * GRID, (gy + m["y"] * gh) * H * GRID
        x1, y1 = x0 + cols * gw * W * GRID, y0 + rows * gh * H * GRID
        ix0, iy0, ix1, iy1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
        part = cv2.resize((~water[:rows * 128, :cols * 128]).astype(np.float32), (ix1 - ix0, iy1 - iy0),
                          interpolation=cv2.INTER_AREA)
        cx0, cy0, cx1, cy1 = max(ix0, 0), max(iy0, 0), min(ix1, W * GRID), min(iy1, H * GRID)
        land[cy0:cy1, cx0:cx1] = np.maximum(land[cy0:cy1, cx0:cx1], part[cy0 - iy0:cy1 - iy0, cx0 - ix0:cx1 - ix0])
        log("  ", name, "tiles %d x %d at cells %d, %d .. %d, %d; land %.1f %%" % (cols, rows, ix0, iy0, ix1, iy1,
                                                                                 100 * part.mean()))
    np.savez_compressed(LAND, land=land, stamp=stamp)
    return land


def paint():
    """the picture: RGBA float (0..1), PX_H x PX_W"""
    cell_yd = TILE_YD / (grids()[0][2] * W) / GRID          # yards a cell (a tile is g.w * W units wide)
    sk = SKETCH_YD
    land = world_land() >= 0.5
    sea = ~land
    # the open sea: water joined to the world's edge through channels wider than twice CHANNEL; the rest of the water
    # (lakes, their rivers) is the painting's own, as the land
    wide = ndi.distance_transform_edt(sea) * cell_yd > CHANNEL
    lab, _ = ndi.label(wide)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    core = np.isin(lab, edge[edge > 0])
    open_sea = sea & (ndi.distance_transform_edt(~core) * cell_yd <= CHANNEL + 2 * cell_yd)
    dk = (ndi.distance_transform_edt(open_sea) * cell_yd).astype(np.float32)   # yards out from the land and its lakes
    log("cells %d x %d, %.1f yards each; land %.1f %%, inland water %.1f %%" % (
        land.shape[1], land.shape[0], cell_yd, 100 * land.mean(), 100 * (sea & ~open_sea).mean()))
    soft = ndi.gaussian_filter(dk, SOFT[0] * sk / cell_yd)
    t = smooth(dk, SOFT[1] * sk, SOFT[2] * sk)
    dc = dk * (1 - t) + soft * t
    shape = dk.shape
    low = noise(shape, WANDER[0][0] * sk / cell_yd, WANDER[0][2])
    mid = noise(shape, WANDER[1][0] * sk / cell_yd, WANDER[1][2])
    fine = noise(shape, GRAIN[0] * sk / cell_yd, GRAIN[1])
    warp = dc + WANDER[0][1] * sk * low + WANDER[1][1] * sk * mid
    col = mix(mix(SHELF, MIDSEA, smooth(warp, SHELF_TO[0] * sk, SHELF_TO[1] * sk)), ABYSS,
              smooth(warp, ABYSS_TO[0] * sk, ABYSS_TO[1] * sk))
    col = np.clip(col * (1 + MOTTLE[0] * mid + MOTTLE[1] * fine)[..., None], 0, 1)
    alpha = smooth(dk, SHORE[0] * sk, SHORE[1] * sk)
    rgba = np.dstack([col, alpha]).astype(np.float32)
    # (to the picture's size by its premultiplied colour: the clear shore never darkens its neighbours)
    pm = np.dstack([rgba[..., :3] * rgba[..., 3:], rgba[..., 3:]])
    pm = cv2.resize(pm, (PX_W, PX_H), interpolation=cv2.INTER_AREA)
    flat = cv2.resize(rgba[..., :3], (PX_W, PX_H), interpolation=cv2.INTER_AREA)
    a = pm[..., 3:]
    rgb = np.where(a > 0.02, pm[..., :3] / np.maximum(a, 1e-4), flat)
    return np.dstack([np.clip(rgb, 0, 1), a])


def tga(rgba):
    """32-bit uncompressed TGA, top-left origin (as Tools/map_fog_art.py's)"""
    h, w = rgba.shape[:2]
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 0x28)
    return head + np.ascontiguousarray(rgba[..., [2, 1, 0, 3]]).tobytes()


def main():
    global SKETCH_YD
    # a sketch pixel in yards: the sketch's picture showed the world's W units across 1347 px
    SKETCH_YD = TILE_YD / (grids()[0][2] * W) * W / 1347.0
    log("a sketch pixel: %.1f yards" % SKETCH_YD)
    img = paint()
    u8 = (img * 255 + 0.5).astype(np.uint8)
    data = tga(u8)
    old = open(OUT, "rb").read() if os.path.isfile(OUT) else None
    if "--check" in sys.argv[1:]:
        print("map ocean art: %s" % ("up to date" if old == data else "stale"))
        sys.exit(0 if old == data else 1)
    if old != data:
        open(OUT, "wb").write(data)
    # a look at it over a flat ground, for the eye (BuildData, never shipped)
    look = os.path.join(OUTPUT_ROOT, "painted_map", "ocean_check.png")
    ground = np.array([0.42, 0.40, 0.30], np.float32)
    cv2.imwrite(look, ((img[..., :3] * img[..., 3:] + ground * (1 - img[..., 3:]))[..., ::-1] * 255 + 0.5).astype(np.uint8))
    log("wrote", OUT, "%d KB" % (len(data) // 1024), "(changed)" if old != data else "(the same)", "; a look:", look)


if __name__ == "__main__":
    main()
