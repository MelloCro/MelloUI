"""
The book's Group Finder spread (2.1.116; the user, 2026-12-06, on the Group Finder page's sketches: "A", one ribbon
per page): the Quest Log
spread (questlog.tga: the two plain pages, the list groove on the left) with
1. the Quest Log bookmark at rest again (spellbook.tga's own, where every bookmark but the Spellbook's rests),
2. the Group Finder bookmark lit: the lit Spellbook bookmark moved over (+848 px: the Group Finder tab's x0 1078
   against the Spellbook's 230) with its glow on the frame's top band, its book-and-flame icon swapped for the resting
   Group Finder bookmark's helmets (character.tga's, a rounded box with soft edges), as the sketch showed it and as
   the Guild's spread was made.
Into MelloUI_Book/Media/Oldschool/groupfinder.tga (BookGroupFinder.lua's page.art). Only the book's own shipped pictures: nothing
drawn. Checks that nothing outside the two bookmarks changed. Deterministic.

    python Tools/make_book_groupfinder.py             write it
    python Tools/make_book_groupfinder.py --check     exit 1 unless it is up to date
"""
import io
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from paths import ADDON

ART = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool")
OUT = os.path.join(ART, "groupfinder.tga")

QL0, QL1 = 647, 801          # the Quest Log bookmark's lit piece (its x0 657 less the piece's own 10 px margin)
SHIFT = 1078 - 230           # the Group Finder tab's x0 against the Spellbook's
BAND = 118                   # above it the lit bookmark itself; under it, over the frame's top band, only its glow
LIT = (220, 374)             # the lit Spellbook bookmark's piece in spellbook.tga
TOP = 142                    # the bookmarks' strip, top down
BANNER = (1088, 8, 1200, 94)  # the helmets' box on the resting Group Finder bookmark (character.tga)


def load(name):
    return Image.open(os.path.join(ART, name + ".tga")).convert("RGBA")


def build():
    ql, sb, char = load("questlog"), load("spellbook"), load("character")
    a = ql.copy()
    # 1. the Quest Log bookmark at rest
    a.paste(sb.crop((QL0, 0, QL1, TOP)), (QL0, 0))
    # 2. the Group Finder bookmark lit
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
    box = char.crop(BANNER)
    m = Image.new("L", box.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((8, 4, box.width - 8, box.height - 4), 18, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(5))
    box.putalpha(Image.composite(box.split()[3], Image.new("L", box.size, 0), m))
    a.alpha_composite(box, (BANNER[0], BANNER[1]))
    # the check: nothing changed outside the two bookmarks
    diff = np.abs(np.asarray(a).astype(int) - np.asarray(ql).astype(int)).sum(axis=2) > 0
    keep = np.ones_like(diff)
    keep[0:TOP, QL0:QL1] = False
    keep[0:TOP, x0:x1] = False
    outside = int((diff & keep).sum())
    if outside:
        raise SystemExit("changed outside the bookmarks: %d px" % outside)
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
