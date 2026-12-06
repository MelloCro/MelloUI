"""
The book's favourite stars (2.1.116; the user, 2026-12-06, on the book's Dungeon Info: "clicking on items to favorite
is barely noticable in the dungeon info, we need 2 custom buttons made, 1 gray when not favorited, and 1 golden when
favorited", then of ChatGPT's three pairs "C", the stamped emblem): ChatGPT's sheet (masters/book_stars/sources/
book_stars_sheet.png, its chat and prompt in BuildData/output/ai_art/book_stars/), its third row cut into one file of
two square cells, grey (not starred) on the left, gold (starred) on the right
(MelloUI_Book/Media/Oldschool/stars.tga, BookDungeonInfo.lua's STARS).

Both cells share one square (the larger emblem's side plus PAD), each emblem centred in its own, so the star does not
move or change size when it toggles. Scaled down with premultiplied alpha (no dark fringe), never up: a cell is CELL
px, the emblems about 300 on the sheet. Deterministic.

    python Tools/make_book_stars.py             write it
    python Tools/make_book_stars.py --check     exit 1 unless it is up to date
"""
import io
import os
import sys

import numpy as np
from PIL import Image

from paths import ADDON, MASTERS

SRC = os.path.join(MASTERS, "book_stars", "sources", "book_stars_sheet.png")
OUT = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool", "stars.tga")

ROW = (690, 1024)                    # sheet px: the third row's band (the stamped emblems, pick C)
HALVES = ((300, 768), (768, 1236))   # sheet px: the grey emblem's columns, the gold one's
ALPHA = 8                            # what counts as the emblem (its soft edge included)
PAD = 6                              # sheet px round the larger emblem
CELL = 128                           # px of a cell (drawn at 12 to 22 UI units: never bigger than its file)


def bounds(alpha, x0, x1):
    ys, xs = np.where(alpha[ROW[0]:ROW[1], x0:x1] > ALPHA)
    return x0 + xs.min(), ROW[0] + ys.min(), x0 + xs.max() + 1, ROW[0] + ys.max() + 1


def build():
    with Image.open(SRC) as im:
        sheet = im.convert("RGBA")
    alpha = np.asarray(sheet)[..., 3]
    boxes = [bounds(alpha, x0, x1) for x0, x1 in HALVES]
    side = max(max(b[2] - b[0], b[3] - b[1]) for b in boxes) + 2 * PAD
    out = Image.new("RGBA", (2 * CELL, CELL), (0, 0, 0, 0))
    for i, (x0, y0, x1, y1) in enumerate(boxes):
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        left, top = int(round(cx - side / 2)), int(round(cy - side / 2))
        square = sheet.crop((left, top, left + side, top + side))
        cell = square.convert("RGBa").resize((CELL, CELL), Image.LANCZOS).convert("RGBA")
        out.paste(cell, (i * CELL, 0))
    buf = io.BytesIO()
    out.save(buf, format="TGA")
    return {OUT: buf.getvalue()}


def main():
    files = build()
    check = "--check" in sys.argv
    stale = []
    for path, raw in files.items():
        old = None
        if os.path.exists(path):
            with open(path, "rb") as f:
                old = f.read()
        if old != raw:
            stale.append(path)
            if not check:
                with open(path, "wb") as f:
                    f.write(raw)
    for path in stale:
        print(("stale: " if check else "wrote: ") + os.path.relpath(path, ADDON))
    if check and stale:
        sys.exit(1)
    if not stale:
        print("up to date")


if __name__ == "__main__":
    main()
