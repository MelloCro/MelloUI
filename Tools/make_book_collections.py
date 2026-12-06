"""
The book's Collections spread (2.1.116; the user, 2026-12-06, on the Collections page's sketches: "A", the stage): the
Character spread (character.tga: the stone alcove with its name plate and its three brass turn buttons, the slot
frames down its two pillars and along its foot) with
1. the Character bookmark at rest (the Quest Log spread's own, where every bookmark but its own rests),
2. its painted ribbons off (the Quest Log spread's edge: the page's ribbons are live, as on every other window's),
3. the Quest Log spread's right page in place of the stat boxes and their tab plates (plain parchment, its carved rule)
   and its banner's search plate,
4. the Collections bookmark lit: the lit Spellbook bookmark moved over (+988 px: the Collections tab's x0 1218 against
   the Spellbook's 230) with its glow on the frame's top band, its book-and-flame icon swapped for the resting
   Collections bookmark's horse (character.tga's, a rounded box with soft edges), as the Guild's and the Group
   Finder's spreads were made and as the sketch showed it.
Into MelloUI_Book/Media/Oldschool/collections.tga (BookCollections.lua's page.art). Only the book's own shipped
pictures: nothing drawn. Checks that nothing outside those parts changed. Deterministic.

    python Tools/make_book_collections.py             write it
    python Tools/make_book_collections.py --check     exit 1 unless it is up to date
"""
import io
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from paths import ADDON

ART = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool")
OUT = os.path.join(ART, "collections.tga")

TOP = 142                    # the bookmarks' strip, top down
REST = (0, 268)              # the Character bookmark and its glow (the Quest Log spread's at rest)
EDGE = (1318, 142, 1469, 1002)   # the ribbons' edge
PAGE = (700, 195, 1310, 935)     # the right page
SEARCH = (900, 140, 1270, 205)   # the banner's search plate
SHIFT = 1218 - 230           # the Collections tab's x0 against the Spellbook's
BAND = 118                   # above it the lit bookmark itself; under it, over the frame's top band, only its glow
LIT = (220, 374)             # the lit Spellbook bookmark's piece in spellbook.tga
HORSE = (1228, 8, 1340, 94)  # the horse's box on the resting Collections bookmark (character.tga)


def load(name):
    return Image.open(os.path.join(ART, name + ".tga")).convert("RGBA")


def build():
    char, ql, sb = load("character"), load("questlog"), load("spellbook")
    a = char.copy()
    # 1. the Character bookmark at rest
    a.paste(ql.crop((REST[0], 0, REST[1], TOP)), (REST[0], 0))
    # 2. the painted ribbons off
    a.paste(ql.crop(EDGE), EDGE[:2])
    # 3. the right page and the banner's search plate
    a.paste(ql.crop(PAGE), PAGE[:2])
    a.paste(ql.crop(SEARCH), SEARCH[:2])
    # 4. the Collections bookmark lit
    x0, x1 = LIT[0] + SHIFT, LIT[1] + SHIFT
    lit = sb.crop((LIT[0], 0, LIT[1], BAND))
    under = a.crop((x0, 0, x1, BAND))
    under.alpha_composite(lit)
    a.alpha_composite(under, (x0, 0))
    glow = (np.asarray(sb.crop((LIT[0], BAND, LIT[1], TOP))).astype(np.float32)
            - np.asarray(char.crop((LIT[0], BAND, LIT[1], TOP))).astype(np.float32))
    glow = np.clip(glow, 0, 255)
    glow[..., 3] = 0
    dst = np.asarray(a.crop((x0, BAND, x1, TOP))).astype(np.float32)
    a.paste(Image.fromarray(np.clip(dst + glow, 0, 255).astype(np.uint8), "RGBA"), (x0, BAND))
    box = char.crop(HORSE)
    m = Image.new("L", box.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((8, 4, box.width - 8, box.height - 4), 18, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(5))
    box.putalpha(Image.composite(box.split()[3], Image.new("L", box.size, 0), m))
    a.alpha_composite(box, (HORSE[0], HORSE[1]))
    # the check: nothing changed outside those parts
    diff = np.abs(np.asarray(a).astype(int) - np.asarray(char).astype(int)).sum(axis=2) > 0
    keep = np.ones_like(diff)
    keep[0:TOP, REST[0]:REST[1]] = False
    keep[EDGE[1]:EDGE[3], EDGE[0]:EDGE[2]] = False
    keep[PAGE[1]:PAGE[3], PAGE[0]:PAGE[2]] = False
    keep[SEARCH[1]:SEARCH[3], SEARCH[0]:SEARCH[2]] = False
    keep[0:TOP, x0:x1] = False
    outside = int((diff & keep).sum())
    if outside:
        raise SystemExit("changed outside the parts: %d px" % outside)
    buf = io.BytesIO()
    a.save(buf, format="TGA")
    return buf.getvalue()


def main():
    check = "--check" in sys.argv
    data = build()
    old = open(OUT, "rb").read() if os.path.exists(OUT) else None
    if old == data:
        print("up to date: " + os.path.relpath(OUT, ADDON))
        return
    if check:
        print("stale: " + os.path.relpath(OUT, ADDON))
        sys.exit(1)
    with open(OUT, "wb") as f:
        f.write(data)
    print("wrote: " + os.path.relpath(OUT, ADDON))


if __name__ == "__main__":
    main()
