"""
Your buffs and debuffs on the Book's brass rings in Oldschool's look, AS CHATGPT PAINTED THEM (2.1.117; the user's
pick B of the concept aura_rows_concept_take1: "2. Buffs and debuffs: B" -- round brass rings, round icons, the time
under the icon, the count in its corner). Plan: docs/plans/buffs-book.md.

ChatGPT painted take B's ring again as pieces to build with (the order AB1, the design chat, 2026-12-09:
masters/gilded_chronicle/production/aura_ring_pieces_take1, on a transparent ground): 1 the buff ring, 2 the same ring
for a debuff with a light grey band just inside the brass (for the game to tint in the debuff's type colour), 3 the
soft shade the ring casts inward onto the icon's edge. Nothing is redrawn: each piece is cropped and resized once to
one square (the painted rings stand about 3 % taller than wide: made round), the band is the debuff ring's grey part
alone (by its lack of colour), lightened so its brightest is white (the engine's vertex colour then gives the type
colour itself, the painted shading kept), and the shade is set in the same square with its darkest round on the
ring's opening (it fades inward over the icon's edge, its outer half under the brass).

  Media/Auras/rings.tga   the three pieces side by side (ring, band, shade), each in one square of the same size
  Media/AurasBook.lua     their numbers (ns.AurasBookData), read by Modules/KitBookAuras.lua

    python Tools/make_book_auras.py             write them
    python Tools/make_book_auras.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np
from PIL import Image

from make_book_backpack import bleed, resize
from make_book_tooltip import lua, r4, tga
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
MASTER = "aura_ring_pieces_take1"
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Auras")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "AurasBook.lua")

BUTTON = 30.0           # the rows' button the paintings are for (Auras' playerSize, its default)
# take B's rings at the game's size (output/buffs_book/take_B_rows_crop.png, measured): 51 px across at a pitch of
# 58 px, the concept's buttons 30 units 6 apart (36 units a pitch) -- the ring's outer edge 1.055 of the button
FIT = 51.0 / 58.0 * 36.0 / BUTTON
STORE = 2.4             # stored px a unit at that size (the Design Standard: at most 2.8)
SIDE = 80               # a piece's square (px); the ring's outer edge RING of it
RING = int(round(FIT * BUTTON * STORE))      # 76
PAD = 2                 # px round each piece on the sheet
SHEET = (256, 128)
ICON_OVER = 0.03        # the round icon reaches this share of the square past the opening, under the brass's dark line


def gilded():
    with Image.open(os.path.join(PROD, MASTER + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    # (ChatGPT's alpha stops at 252 or 253: a solid px is 255 here)
    a[..., 3] = np.clip(a[..., 3] * 255 / 252, 0, 255)
    return a


def pieces(m):
    """the three painted pieces, left to right: (x0, y0, x1, y1) of each one's px with any alpha"""
    from scipy import ndimage
    lab, n = ndimage.label(m[..., 3] > 8)
    objs = ndimage.find_objects(lab)
    sizes = ndimage.sum(m[..., 3] > 8, lab, range(1, n + 1))
    big = sorted((objs[i] for i in np.argsort(sizes)[::-1][:3]), key=lambda s: s[1].start)
    if len(big) != 3:
        raise SystemExit("%s: expected three pieces, found %d" % (MASTER, len(big)))
    return [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in big]


def square(m, box, out_w, out_h, side):
    """the master's px round `box` (x0, y0, x1, y1), the box's width taken to out_w px and its height to out_h, in the
    middle of a `side` square"""
    x0, y0, x1, y1 = box
    cx, cy = (x0 + x1) / 2.0, (y0 + y1) / 2.0
    sx, sy = (x1 - x0) / float(out_w), (y1 - y0) / float(out_h)     # master px a square px
    hw, hh = side / 2.0 * sx, side / 2.0 * sy
    L, T, R, B = int(round(cx - hw)), int(round(cy - hh)), int(round(cx + hw)), int(round(cy + hh))
    H, W = m.shape[:2]
    pad = ((max(0, -T), max(0, B - H)), (max(0, -L), max(0, R - W)), (0, 0))
    crop = np.pad(m, pad)[T + pad[0][0]:B + pad[0][0], L + pad[1][0]:R + pad[1][0]]
    return resize(crop, side, side)


def opening(a):
    """the ring's opening on a piece: its radius (px of the square) where the alpha first reaches half, the median of
    many rays from the middle"""
    side = a.shape[0]
    c = (side - 1) / 2.0
    radii = []
    for ang in np.linspace(0, 2 * np.pi, 72, endpoint=False):
        rs = np.arange(0, side / 2.0, 0.25)
        xs = np.clip(np.rint(c + rs * np.cos(ang)).astype(int), 0, side - 1)
        ys = np.clip(np.rint(c + rs * np.sin(ang)).astype(int), 0, side - 1)
        hit = np.where(a[ys, xs, 3] >= 128)[0]
        if len(hit):
            radii.append(rs[hit[0]])
    return float(np.median(radii))


def band_of(m, box):
    """the debuff ring's grey band alone, lightened so its brightest is white (its shading kept): the master's px of
    `box` with little colour get the band's share of their alpha"""
    x0, y0, x1, y1 = box
    a = m.copy()
    rgb = a[..., :3]
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1.0)
    w = np.clip((0.45 - sat) / 0.25, 0, 1)
    # only the inside of the ring (the brass never greys out, but a dark speck of it might): within 0.86 of its radius
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    cx, cy = (x0 + x1 - 1) / 2.0, (y0 + y1 - 1) / 2.0
    r = np.hypot((xx - cx) / ((x1 - x0) / 2.0), (yy - cy) / ((y1 - y0) / 2.0))
    w *= (r < 0.86)
    lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    inside = (w > 0.9) & (a[..., 3] > 200)
    top = float(np.percentile(lum[inside], 95))
    v = np.clip(lum * 255.0 / top, 0, 255)
    a[..., 0] = a[..., 1] = a[..., 2] = v
    a[..., 3] = a[..., 3] * w
    return a, top


def shade_of(m, box, open_master):
    """the shade piece set to the ring: its darkest round (median over rays) on the ring's opening; returns the master
    px (scaled) and its box as the ring's box would be at that scale"""
    x0, y0, x1, y1 = box
    cx, cy = (x0 + x1 - 1) / 2.0, (y0 + y1 - 1) / 2.0
    peaks = []
    for ang in np.linspace(0, 2 * np.pi, 72, endpoint=False):
        rs = np.arange(0, (x1 - x0) / 2.0 + 8)
        xs = np.clip(np.rint(cx + rs * np.cos(ang)).astype(int), 0, m.shape[1] - 1)
        ys = np.clip(np.rint(cy + rs * np.sin(ang)).astype(int), 0, m.shape[0] - 1)
        v = m[ys, xs, 3]
        peaks.append(rs[int(np.argmax(v))])
    peak = float(np.median(peaks))
    return peak


def build():
    m = gilded()
    ring_box, debuff_box, shade_box = pieces(m)
    ring = square(m, ring_box, RING, RING, SIDE)
    band_m, top = band_of(m, debuff_box)
    band = square(band_m, debuff_box, RING, RING, SIDE)
    # the shade: its peak round on the ring's opening, in the ring's square
    open_px = opening(ring)                                       # the ring's opening radius, px of the square
    peak = shade_of(m, shade_box, None)                           # the shade's darkest radius, master px
    k = open_px / peak                                            # square px a master px of the shade
    sx0, sy0, sx1, sy1 = shade_box
    shade = square(m, shade_box, (sx1 - sx0) * k, (sy1 - sy0) * k, SIDE)

    W, H = SHEET
    sheet = np.zeros((H, W, 4), np.float32)
    parts = {}
    x = 0
    for name, a in (("ring", ring), ("band", band), ("shade", shade)):
        a = bleed(a)
        cell = np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
        cell[:PAD, ..., 3] = cell[-PAD:, ..., 3] = 0
        cell[:, :PAD, 3] = cell[:, -PAD:, 3] = 0
        sheet[0:SIDE + 2 * PAD, x:x + SIDE + 2 * PAD] = cell
        parts[name] = (x + PAD, PAD, x + PAD + SIDE, PAD + SIDE)
        x += SIDE + 2 * PAD
    if x > W:
        raise SystemExit("the sheet is too narrow: %d px for %d" % (x, W))

    open_share = 2 * open_px / SIDE
    data = {
        "file": "rings",
        "sheet": SHEET,
        "parts": parts,
        "ring": r4(RING / float(SIDE)),
        "open": r4(open_share),
        "icon": r4(open_share + ICON_OVER),
        "fit": r4(FIT),
    }
    files = {
        os.path.join(OUT_DIR, "rings.tga"): tga(sheet),
        DATA: (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8"),
    }
    log = ["pieces (master px): ring %s, debuff %s, shade %s" % (ring_box, debuff_box, shade_box),
           "square %d px, the ring %d px across (fit %.3f of a %d-unit button at %.1f px a unit)" % (
               SIDE, RING, FIT, BUTTON, STORE),
           "opening %.2f px radius (%.3f of the square); the band's grey top %.0f made white; the shade's peak %.1f "
           "master px set on the opening (%.3f)" % (open_px, open_share, top, peak, k)]
    return files, log


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the brass rings of your buffs and debuffs (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_auras.py (docs/plans/buffs-book.md): do not edit by hand, run the tool again.
--   file, sheet, parts: Media/Auras/<file>.tga, its size, and each piece's px (x0, y0, x1, y1): ring (the buff
--     ring), band (the debuff's band, white, for the type colour), shade (the ring's shade on the icon) -- each the
--     same square, laid over each other
--   ring: the ring's outer edge across the square (a share of it); open: the opening's; icon: the round icon's
--   fit: the ring's outer edge across a button of the rows (a share of the button's side: take B's rings)
--------------------------------------------------------------------------------
local _, ns = ...
ns.AurasBookData = """


def main():
    args = sys.argv[1:]
    check = "--check" in args
    bad = [a for a in args if a != "--check"]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    files, log = build()
    stale = []
    for path, blob in sorted(files.items()):
        old = None
        if os.path.exists(path):
            with open(path, "rb") as f:
                old = f.read()
        if old != blob:
            stale.append(path)
            if not check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "wb") as f:
                    f.write(blob)
    if check:
        if stale:
            print("%d of %d files out of date:" % (len(stale), len(files)))
            for p in stale:
                print("  " + os.path.relpath(p, ADDON))
            return 1
        print("all %d files up to date" % len(files))
        return 0
    print("\n".join(log))
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
