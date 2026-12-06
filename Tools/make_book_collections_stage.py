"""
The book's Collections stage spread (2.1.116; the user, 2026-12-06, on why the gear slots stand beside toys and pets:
"Yes, i agree" to Mounts, Pets and the Toy Box on their own spread without the slot frames and with a bigger alcove,
then "Yes" to the sketch and to saving ChatGPT's picture): the shipped Collections spread (collections.tga, made by
make_book_collections.py) with its left page taken from ChatGPT's edit of it (masters/book_collections_stage/sources/
book_collections_stage.png, its chat and prompt in the .json beside it): the slot frames gone, the stone alcove and its
pedestal much bigger, the name plate and the three brass turn buttons kept. Only the left page's inside is taken (the
frame, the bookmarks, the banner, the close button, the gutter and the right page stay the shipped picture's, so the
window keeps its size and every place on it); ChatGPT's picture scaled onto the painting where its frame lines up with
the shipped one (measured: 1385 x 1012 at (0, 2)), its edge feathered into the shipped stone. Into
MelloUI_Book/Media/Oldschool/collections_stage.tga (BookCollections.lua's art for Mounts, Pets and the Toy Box;
Appearances keeps collections.tga). Checks that nothing outside the left page changed. Deterministic.

    python Tools/make_book_collections_stage.py             write it
    python Tools/make_book_collections_stage.py --check     exit 1 unless it is up to date

(The master is read from MASTERS: set MELLOUI_BUILD_DATA to a worktree's Workspace/BuildData to read its copy.)
"""
import io
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from paths import ADDON, MASTERS

ART = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool")
BASE = os.path.join(ART, "collections.tga")
OUT = os.path.join(ART, "collections_stage.tga")
SRC = os.path.join(MASTERS, "book_collections_stage", "sources", "book_collections_stage.png")

SIZE = (1385, 1012)          # ChatGPT's 1484 x 1060 on the painting's scale (its frame on the shipped frame)
AT = (0, 2)
LEFT = (80, 212, 692, 926)   # the left page's inside: within the frame's pillar, the gutter, the page's foot, the banner
FEATHER = 5


def build():
    base = Image.open(BASE).convert("RGBA")
    with Image.open(SRC) as im:
        if im.size != (1484, 1060):
            raise SystemExit("the master is %d x %d, not ChatGPT's 1484 x 1060" % im.size)
        new = im.convert("RGBA").resize(SIZE, Image.LANCZOS)
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    layer.alpha_composite(new, AT)
    m = Image.new("L", base.size, 0)
    x0, y0, x1, y1 = LEFT
    # (the blur's tail reaches about three of its radius: the rectangle drawn twice the feather inside, so the edge
    # fades out within the left page)
    ImageDraw.Draw(m).rectangle((x0 + 2 * FEATHER, y0 + 2 * FEATHER, x1 - 2 * FEATHER, y1 - 2 * FEATHER), fill=255)
    m = m.filter(ImageFilter.GaussianBlur(FEATHER / 2))
    layer.putalpha(m)
    a = base.copy()
    a.alpha_composite(layer)
    # the check: nothing changed outside the left page
    diff = np.abs(np.asarray(a).astype(int) - np.asarray(base).astype(int)).sum(axis=2) > 0
    keep = np.ones_like(diff)
    keep[y0:y1, x0:x1] = False
    outside = int((diff & keep).sum())
    if outside:
        raise SystemExit("changed outside the left page: %d px" % outside)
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
