"""
The brass flourishes beside the zone text's PvP line in Oldschool's look, AS CHATGPT PAINTED THEM (2.1.117; the
user's pick "3. Zone text: 4" of the concept timers_zone_concept_take1: gold serif words, a soft shadow, no panel,
brass flourishes either side of the PvP line). Plan: docs/plans/buffs-book.md.

ChatGPT painted take 4's two flourishes again as pieces to build with, beside take 1's mirror timer (the order ZT1,
the design chat, 2026-12-09: masters/gilded_chronicle/production/mirror_zone_pieces_take1, on a transparent ground;
the timer's plate and fill are Tools/make_book_timers.py's). Nothing is redrawn: each flourish is cropped to its
painted px and resized once, its proportions kept.

Their size and place on the line come from the concept itself, measured here: the flourishes' length and the gap to
the text against the PvP line's font size (the text's painted width over Alegreya Bold's width of the same words, the
standard's serif the line wears), so the game lays them as the concept drew them at any size.

  Media/Zone/flourish.tga   the two flourishes side by side (left, right)
  Media/ZoneBook.lua        their numbers (ns.ZoneBookData), read by Modules/CentreTextBook.lua

    python Tools/make_book_zone.py             write them
    python Tools/make_book_zone.py --check     exit 1 unless every file is up to date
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
# take 4's PvP line in the concept (px): the flourishes and "(Contested Territory)" between them
CONCEPT_BOX = (1000, 672, 1690, 728)
CONCEPT_TEXT = "(Contested Territory)"
FACE = os.path.join(ADDON, "Media", "Fonts", "Alegreya", "Alegreya-Bold.ttf")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Zone")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "ZoneBook.lua")

PVP_SIZE = 22.0   # the PvP line's font size in the game (PVPInfoTextFont)
STORE = 2.4       # stored px a unit at that size (the Design Standard: at most 2.8)
PAD = 2           # px round each piece on the sheet
SHEET = (256, 32)


def rgba(name):
    with Image.open(os.path.join(PROD, name + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    # (ChatGPT's alpha stops at 252 or 253: a solid px is 255 here)
    a[..., 3] = np.clip(a[..., 3] * 255 / 252, 0, 255)
    return a


def flourishes(m):
    """the two flourishes (the top row's two pieces), left then right: (x0, y0, x1, y1)"""
    from scipy import ndimage
    lab, n = ndimage.label(m[..., 3] > 8)
    objs = ndimage.find_objects(lab)
    sizes = ndimage.sum(m[..., 3] > 8, lab, range(1, n + 1))
    big = [objs[i] for i in np.argsort(sizes)[::-1][:4]]
    if len(big) != 4:
        raise SystemExit("%s: expected four pieces, found %d" % (MASTER, len(big)))
    top = sorted(sorted(big, key=lambda s: s[0].start)[:2], key=lambda s: s[1].start)
    return [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in top]


def measure():
    """take 4 in the concept: (flourish length, gap to the text, the text's font size), concept px"""
    with Image.open(os.path.join(PROD, CONCEPT + ".png")) as im:
        c = np.asarray(im.convert("RGB")).astype(int)
    x0, y0, x1, y1 = CONCEPT_BOX
    c = c[y0:y1, x0:x1]
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    gold = (r > 170) & (g > 100) & (b < 110) & (r - b > 90)
    cols = np.where(gold.any(axis=0))[0]
    runs, start, prev = [], cols[0], cols[0]
    for x in cols[1:]:
        if x - prev > 6:
            runs.append((start, prev))
            start = x
        prev = x
    runs.append((start, prev))
    if len(runs) != 4:
        raise SystemExit("%s: take 4's PvP line: expected 4 runs (flourish, two words, flourish), found %d" % (
            CONCEPT, len(runs)))
    (la, lb), (ta, _), (_, tb), (ra, rb) = runs
    length = ((lb - la + 1) + (rb - ra + 1)) / 2.0
    gap = ((ta - lb - 1) + (ra - tb - 1)) / 2.0
    font = ImageFont.truetype(FACE, 100)
    box = font.getbbox(CONCEPT_TEXT)
    size = (tb - ta + 1) / ((box[2] - box[0]) / 100.0)
    return length, gap, size


def build():
    m = rgba(MASTER)
    boxes = flourishes(m)
    length, gap, size = measure()
    w_em = length / size
    out_w = int(round(w_em * PVP_SIZE * STORE))
    W, H = SHEET
    sheet = np.zeros((H, W, 4), np.float32)
    parts, x, h_em = {}, 0, []
    for name, (bx0, by0, bx1, by1) in zip(("left", "right"), boxes):
        piece = m[by0:by1, bx0:bx1]
        out_h = int(round(out_w * (by1 - by0) / float(bx1 - bx0)))
        h_em.append(out_h / (PVP_SIZE * STORE))
        if out_h + 2 * PAD > H:
            raise SystemExit("the sheet is too low: %d px for %d" % (H, out_h + 2 * PAD))
        sheet[PAD:PAD + out_h, x + PAD:x + PAD + out_w] = bleed(resize(piece, out_w, out_h))
        parts[name] = (x + PAD, PAD, x + PAD + out_w, PAD + out_h)
        x += out_w + 2 * PAD
    if x > W:
        raise SystemExit("the sheet is too narrow: %d px for %d" % (x, W))
    data = {
        "file": "flourish",
        "sheet": SHEET,
        "parts": parts,
        "mark": {"w": r4(w_em), "h": r4(max(h_em)), "gap": r4(gap / size), "y": 0},
    }
    files = {
        os.path.join(OUT_DIR, "flourish.tga"): tga(sheet),
        DATA: (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8"),
    }
    log = ["flourishes (master px): left %s, right %s" % tuple(boxes),
           "take 4: a flourish %.1f px long, %.1f px from the text, the text's size %.1f px (Alegreya Bold): "
           "%.3f / %.3f em" % (length, gap, size, w_em, gap / size),
           "stored %d px long (%.1f units at the PvP line's %d, %.1f px a unit)" % (
               out_w, w_em * PVP_SIZE, PVP_SIZE, STORE)]
    return files, log


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the brass flourishes beside the zone text's PvP line (2.1.117: ChatGPT's paintings, used as
-- made). Made by Tools/make_book_zone.py (docs/plans/buffs-book.md): do not edit by hand, run the tool again.
--   file, sheet, parts: Media/Zone/<file>.tga, its size, and each piece's px (x0, y0, x1, y1): left, right
--   mark: a flourish's size and place against the line's font size (em: times the size): w long, h tall, gap from
--     the text's end, y up from the line's middle -- measured on take 4 of the concept
--------------------------------------------------------------------------------
local _, ns = ...
ns.ZoneBookData = """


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
