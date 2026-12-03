"""The map's clouds (2.1.108; the user, 2026-12-01, of ocean_sketch: "B, but when zoomed all the way out, make animated
clauds just for the sake of detail, and add cloud effect on the map edges, which disappear after a certain zoom level";
the picks of its second version: "Few + Thin"), drawn here from numbers alone, the sketch's own:

  MelloUI_Map/Media/Clouds/cloud.tga   the drifting clouds, "1 Few": one tile that wraps (the map lays it by the world's
                                       own coordinates, REPEAT, and slides it through itself) -- soft, see-through
                                       clouds lit from the top left, each with its shadow under it, down and right
  MelloUI_Map/Media/Clouds/bank.tga    the edge's bank of cloud: a tile that wraps, mostly cloud
  MelloUI_Map/Media/Clouds/edge.tga    where the bank shows, "I Thin": full at the map window's edge, gone a little
                                       inside it, its inner line cloud-shaped (a straight one would be a frame). Its
                                       colour is the haze under the bank, its alpha the reach: the map draws it as the
                                       haze and uses it as the bank's mask

    python Tools/map_cloud_art.py [--check]
"""
import os
import struct
import sys

import numpy as np
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "MelloUI_Map", "Media", "Clouds")

TILE = 512                       # a cloud tile's side
LIT = (1.0, 1.0, 1.0)            # a cloud's lit side
SHADE = (0.76, 0.83, 0.93)       # ... and its far side
SHADOW = (0.03, 0.08, 0.16)      # its shadow on the map
MIST = (230, 240, 250)           # the haze under the edge's bank
EDGE = (600, 400)                # the reach as the sketch drew it (the window's shape there), saved square
EDGE_PX = 512
EDGE_BAND = 0.075                # the bank's reach, in window widths ("I Thin")


def smooth(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tile_fbm(n, sigmas, seed):
    """noise that wraps at the tile's edges: several sizes of blur added, each about half the one before"""
    r = np.random.RandomState(seed)
    acc = np.zeros((n, n), np.float32)
    amp, tot = 1.0, 0.0
    for s in sigmas:
        x = ndi.gaussian_filter(r.randn(n, n).astype(np.float32), s, mode="wrap")
        acc += amp * x / (x.std() + 1e-6)
        tot += amp
        amp *= 0.55
    return acc / tot


def cloud_tile(sigmas, cover, seed, gather=0.35, soft=0.6, peak=0.74, shadow=(7, 10), dark=0.24):
    """one tile of cloud seen from above, that wraps (RGBA uint8). cover: the share of the tile that is cloud; gather:
    how much the clouds flock; soft: how wide a cloud's rim is; peak: its thickest alpha; shadow: its shadow's offset
    (px right, px down) and strength"""
    n = TILE
    f = tile_fbm(n, sigmas, seed) + gather * tile_fbm(n, (n / 6.0,), seed + 1)
    thr = np.quantile(f, 1 - cover)
    a = smooth(f, thr, thr + soft)
    # (the rim frays: a fine noise eats into the thin parts)
    fray = tile_fbm(n, (2.2, 1.1), seed + 2)
    fray = (fray - fray.min()) / (fray.max() - fray.min() + 1e-6)
    a = np.clip(a * 1.12 - 0.30 * (1 - a) * fray, 0, 1)
    body = ndi.gaussian_filter(a, 3, mode="wrap")
    gy, gx = np.gradient(ndi.gaussian_filter(f, 2.0, mode="wrap"))
    g = gx + gy
    g = np.clip(g / (2.5 * g.std() + 1e-6), -1, 1)
    lit = np.clip(0.66 + 0.34 * g + 0.2 * body, 0, 1)[..., None]
    rgb = np.array(SHADE, np.float32) * (1 - lit) + np.array(LIT, np.float32) * lit
    alpha = a * peak
    sh = np.roll(np.roll(ndi.gaussian_filter(a, 6, mode="wrap"), shadow[1], axis=0), shadow[0], axis=1) * dark
    under = sh * (1 - alpha)
    out_a = alpha + under
    out = (rgb * alpha[..., None] + np.array(SHADOW, np.float32) * under[..., None]) / np.maximum(out_a, 1e-4)[..., None]
    # (where nothing is drawn the colour is a cloud's: a clear pixel never darkens its neighbour when the map smooths)
    out = np.where(out_a[..., None] > 1e-3, out, np.array(SHADE, np.float32))
    return np.dstack([np.round(np.clip(out, 0, 1) * 255), np.round(np.clip(out_a, 0, 1) * 255)]).astype(np.uint8)


def edge_reach():
    """the edge's reach (RGBA uint8, EDGE_PX square): the haze's colour, its alpha full at the window's edge and gone
    EDGE_BAND inside it, thicker in the corners, swelling and thinning by a cloud-sized noise"""
    w, h = EDGE
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = (np.minimum(xx, w - 1 - xx) + 0.5) / w
    dy = (np.minimum(yy, h - 1 - yy) + 0.5) / w
    d = (dx ** -3 + dy ** -3) ** (-1.0 / 3)
    r = np.random.RandomState(401)
    puff = np.zeros((h, w), np.float32)
    for s, amp in ((w / 16.0, 1.0), (w / 34.0, 0.55), (w / 70.0, 0.3), (w / 150.0, 0.15)):
        x = ndi.gaussian_filter(r.randn(h, w).astype(np.float32), s)
        puff += amp * x / (x.std() + 1e-6)
    puff /= 1.6
    a = smooth(1 - d / EDGE_BAND + 0.62 * puff, -0.1, 0.85)
    a = ndi.zoom(a, (EDGE_PX / float(h), EDGE_PX / float(w)), order=1)
    a = np.clip(a, 0, 1)
    out = np.empty((EDGE_PX, EDGE_PX, 4), np.uint8)
    out[..., :3] = MIST
    out[..., 3] = np.round(a * 255)
    return out


def tga(rgba):
    """32-bit uncompressed TGA, top-left origin (as Tools/map_fog_art.py's)"""
    h, w = rgba.shape[:2]
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 0x28)
    return head + np.ascontiguousarray(rgba[..., [2, 1, 0, 3]]).tobytes()


def pictures():
    return {
        "cloud.tga": tga(cloud_tile((9, 5, 2.5, 1.2), 0.075, 101)),
        "bank.tga": tga(cloud_tile((24, 12, 6, 3), 0.72, 307, gather=0.25, soft=0.9, peak=0.9, shadow=(5, 7), dark=0.16)),
        "edge.tga": tga(edge_reach()),
    }


def main():
    check = "--check" in sys.argv[1:]
    stale = []
    for name, data in sorted(pictures().items()):
        path = os.path.join(OUT, name)
        old = open(path, "rb").read() if os.path.isfile(path) else None
        if old != data:
            stale.append(name)
            if not check:
                os.makedirs(OUT, exist_ok=True)
                open(path, "wb").write(data)
    if check:
        print("map cloud art: %s" % ("up to date" if not stale else "stale: " + ", ".join(stale)))
        sys.exit(1 if stale else 0)
    print("map cloud art: %d written" % len(stale))


if __name__ == "__main__":
    main()
