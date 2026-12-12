"""
The Character Book's green ribbon for a rogue's Poisons (2.1.118; the user, 2026-12-09, with their mark on the book's
lower edge: "maybe add a ribbon on the bottom size, and in green"): ChatGPT's painting (masters/gilded_chronicle/
production/poison_ribbon.png, its order PR1: the same ribbon at rest and lit, 550 x 566 px each, transparent) cut into
one file of two cells, at rest on the left, lit on the right (MelloUI_Book/Media/Oldschool/poison_ribbon.tga,
BookProfessions.lua's POISON).

Both cells are cut by the same box, so nothing moves as it lights; sized down once (premultiplied, no dark fringe) to
the size it is drawn at, in the painting's px: the ribbon 124 x 128 in a cell of 128 x 132. Deterministic.

    python Tools/make_book_poison.py             write it
    python Tools/make_book_poison.py --check     exit 1 unless it is up to date
"""
import io
import os
import sys

from PIL import Image

from paths import ADDON, MASTERS

SRC = os.path.join(MASTERS, "gilded_chronicle", "production", "poison_ribbon.png")
OUT = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool", "poison_ribbon.tga")

LEFT, TOP, W, H = (135, 849), 216, 550, 566   # the painting's px: the two ribbons' left edges, their top and size
PAD = 9                                       # px round each (the lit one's glow)
CELL = (128, 132)                             # px of a cell: the ribbon 124 x 128 in it
SHEET = 256


def build():
    with Image.open(SRC) as im:
        sheet = im.convert("RGBA")
    out = Image.new("RGBA", (SHEET, SHEET), (0, 0, 0, 0))
    for i, x in enumerate(LEFT):
        part = sheet.crop((x - PAD, TOP - PAD, x + W + PAD, TOP + H + PAD))
        out.paste(part.convert("RGBa").resize(CELL, Image.LANCZOS).convert("RGBA"), (i * CELL[0], 0))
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
