"""
The mirror timers (breath, fatigue, feign death) in Oldschool's look, AS CHATGPT PAINTED THEM (2.1.117; the user's
pick "3. Mirror timers: 1" of the concept timers_zone_concept_take1: the fill in an iron frame on the Book's stone, the
word under it). Plan: docs/plans/buffs-book.md.

ChatGPT painted take 1's timer again as pieces to build with, beside take 4's zone flourishes (the order ZT1, the
design chat, 2026-12-09: masters/gilded_chronicle/production/mirror_zone_pieces_take1, on a transparent ground; the
flourishes are Tools/make_book_zone.py's): the empty plate (the bronze-rimmed iron frame, the dark channel the fill
runs in, the divider rail, the stone strip the word sits on) and the fill alone, light grey for the game to tint.
Nothing is redrawn: each is cropped to its painted px and resized once.

Measured here, so the game lays the painting as made: the plate's channel and stone strip (shares of the plate), from
the plate itself; from the concept's take 1, each fill's colour (the tint the grey fill takes for breath, fatigue
and feign death: the concept's colour over the grey fill's own) and the word's size (Alegreya SemiBold, the concept's
letters, against the plate's height).

  Media/Timers/plate.tga   the empty plate
  Media/Timers/fill.tga    the fill strip (the whole file: a status bar crops it by its value)
  Media/TimersBook.lua     their numbers (ns.TimersBookData), read by Modules/MirrorTimerBook.lua

    python Tools/make_book_timers.py             write them
    python Tools/make_book_timers.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFont

from make_book_backpack import bleed, resize
from make_book_tooltip import lua, r4, tga
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
MASTER = "mirror_zone_pieces_take1"
CONCEPT = "timers_zone_concept_take1"
# take 1 in the concept (px): the Breath plate, its word, and each timer's channel (where its fill's colour is read)
CONCEPT_PLATE = (172, 111, 760, 199)
CONCEPT_WORD = (300, 158, 650, 200)
CONCEPT_WORD_TEXT = "Breath"
CONCEPT_FILLS = {   # (x0, y0, x1, y1) of the channel, the colour test
    "BREATH": ((175, 115, 700, 160), lambda r, g, b: (b > 150) & (b - r > 60)),
    "EXHAUSTION": ((175, 225, 600, 275), lambda r, g, b: (r > 180) & (g > 140) & (b < 90)),
    "FEIGNDEATH": ((175, 340, 700, 385), lambda r, g, b: (g > 150) & (g - r > 50) & (g - b > 50)),
}
WORD_FACE = os.path.join(ADDON, "Media", "Fonts", "Alegreya", "Alegreya-SemiBold.ttf")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Timers")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "TimersBook.lua")

FRAME_H = 32.0    # the game's timer frame's height (MirrorTimerTemplate: 206 x 32): the plate as tall
STORE = 2.4       # stored px a unit (the Design Standard: at most 2.8)
PLATE_SHEET = (512, 128)
FILL_FILE = (512, 32)


def rgba(name):
    with Image.open(os.path.join(PROD, name + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    # (ChatGPT's alpha stops at 252 or 253: a solid px is 255 here)
    a[..., 3] = np.clip(a[..., 3] * 255 / 252, 0, 255)
    return a


def pieces(m):
    """the plate and the fill (the two lower pieces of the sheet, top to bottom): (x0, y0, x1, y1)"""
    from scipy import ndimage
    lab, n = ndimage.label(m[..., 3] > 8)
    objs = ndimage.find_objects(lab)
    sizes = ndimage.sum(m[..., 3] > 8, lab, range(1, n + 1))
    big = [objs[i] for i in np.argsort(sizes)[::-1][:4]]
    if len(big) != 4:
        raise SystemExit("%s: expected four pieces, found %d" % (MASTER, len(big)))
    low = sorted(big, key=lambda s: s[0].start)[2:]
    return [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in low]


def runs(mask):
    """the runs of True in a 1-d mask: [(start, stop)]"""
    out, start = [], None
    for i, v in enumerate(list(mask) + [False]):
        if v and start is None:
            start = i
        elif not v and start is not None:
            out.append((start, i))
            start = None
    return out


def channel_and_strip(p):
    """the plate's channel and stone strip: (x0, y0, x1, y1) in the plate's px, found by the plate's own dark parts"""
    h, w = p.shape[:2]
    lum = p[..., :3].mean(axis=2)
    mid = lum[:, w // 2]
    dark = runs(mid < 60)
    # the two long dark runs down the middle: the channel, then the stone strip
    dark = sorted([r for r in dark if r[1] - r[0] > h * 0.15], key=lambda r: r[0])
    if len(dark) != 2:
        raise SystemExit("the plate: expected the channel and the strip down its middle, found %s" % dark)
    out = []
    for y0, y1 in dark:
        row = lum[(y0 + y1) // 2]
        across = [r for r in runs(row < 60) if r[1] - r[0] > w * 0.5]
        if len(across) != 1:
            raise SystemExit("the plate: no one dark run across at row %d: %s" % ((y0 + y1) // 2, across))
        out.append((across[0][0], y0, across[0][1], y1))
    return out


def concept():
    """take 1: each fill's median colour, and the word's size against the plate's height"""
    with Image.open(os.path.join(PROD, CONCEPT + ".png")) as im:
        c = np.asarray(im.convert("RGB")).astype(float)
    colours = {}
    for kind, ((x0, y0, x1, y1), test) in CONCEPT_FILLS.items():
        s = c[y0:y1, x0:x1]
        m = test(s[..., 0], s[..., 1], s[..., 2])
        colours[kind] = np.median(s[m], axis=0) / 255.0
    x0, y0, x1, y1 = CONCEPT_WORD
    s = c[y0:y1, x0:x1]
    cream = (s[..., 0] > 200) & (s[..., 1] > 180) & (s[..., 2] > 130)
    xs = np.where(cream.any(axis=0))[0]
    font = ImageFont.truetype(WORD_FACE, 100)
    box = font.getbbox(CONCEPT_WORD_TEXT)
    em = (xs.max() - xs.min() + 1) / ((box[2] - box[0]) / 100.0)
    plate_h = CONCEPT_PLATE[3] - CONCEPT_PLATE[1]
    return colours, em / plate_h


def build():
    m = rgba(MASTER)
    (px0, py0, px1, py1), (fx0, fy0, fx1, fy1) = pieces(m)
    plate = m[py0:py1, px0:px1]
    ph, pw = plate.shape[:2]
    chan, strip = channel_and_strip(plate)
    colours, word = concept()
    fill = m[fy0:fy1, fx0:fx1].copy()
    # the fill lightened so its brightest is white (its 95th percentile: the engine's vertex colour then gives the
    # timer's colour itself, the painted swirl kept), as the aura rings' band (Tools/make_book_auras.py)
    solid = fill[..., 3] > 128
    top = np.percentile(fill[..., :3][solid].mean(axis=1), 95)
    fill[..., :3] = np.clip(fill[..., :3] * 255.0 / top, 0, 255)
    grey = np.median(fill[..., :3][solid].mean(axis=1)) / 255.0

    out_h = int(round(FRAME_H * STORE))
    out_w = int(round(out_h * pw / float(ph)))
    W, H = PLATE_SHEET
    if out_w > W or out_h > H:
        raise SystemExit("the plate's sheet is too small: %dx%d for %dx%d" % (W, H, out_w, out_h))
    sheet = np.zeros((H, W, 4), np.float32)
    sheet[:out_h, :out_w] = bleed(resize(plate, out_w, out_h))
    fw, fh = FILL_FILE
    fillpx = resize(fill, fw, fh)
    fillpx[..., 3] = 255.0   # (the strip is whole: its frayed alpha would show the channel through the fill's edge)

    def share(box):
        return (r4(box[0] / float(pw)), r4(box[1] / float(ph)), r4(box[2] / float(pw)), r4(box[3] / float(ph)))

    # each tint: take 1's colour over the fill's grey, its hue kept (scaled down as a whole where a channel passes 1)
    tint = {}
    for k, c in sorted(colours.items()):
        t = c / grey
        t = t / max(1.0, t.max())
        tint[k] = tuple(r4(v) for v in t)
    tint["DEATH"] = tint["EXHAUSTION"]   # (the game draws DEATH with fatigue's fill, MirrorTimerAtlas)
    data = {
        "plate": "plate",
        "fill": "fill",
        "sheet": PLATE_SHEET,
        "box": (0, 0, out_w, out_h),
        "aspect": r4(pw / float(ph)),
        "channel": share(chan),
        "strip": share(strip),
        "word": r4(word),
        "tint": tint,
    }
    files = {
        os.path.join(OUT_DIR, "plate.tga"): tga(sheet),
        os.path.join(OUT_DIR, "fill.tga"): tga(fillpx),
        DATA: (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8"),
    }
    log = ["plate (master px) %s, %dx%d; fill %s; the fill's top grey %.0f made white, its median then %.3f" % (
               (px0, py0, px1, py1), pw, ph, (fx0, fy0, fx1, fy1), top, grey),
           "channel %s, strip %s (plate px)" % (chan, strip),
           "stored %dx%d (%.1f x %.0f units)" % (out_w, out_h, out_w / STORE, FRAME_H),
           "take 1: the word %.3f of the plate's height (%.1f at %d); tints %s" % (word, word * FRAME_H, FRAME_H, tint)]
    return files, log


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the mirror timers' plate and fill (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_timers.py (docs/plans/buffs-book.md): do not edit by hand, run the tool again.
--   plate, sheet, box: Media/Timers/<plate>.tga, its size, the plate's px (x0, y0, x1, y1); aspect: its width over
--     its height
--   fill: Media/Timers/<fill>.tga, the whole file the fill (light grey: tinted)
--   channel, strip: where the fill runs and where the word sits (x0, y0, x1, y1 as shares of the plate)
--   word: the word's font size as a share of the plate's height (take 1)
--   tint: each timer's fill colour (the game's timer names), take 1's colours over the grey fill
--------------------------------------------------------------------------------
local _, ns = ...
ns.TimersBookData = """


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
