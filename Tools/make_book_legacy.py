"""
The book's Legacy pieces (2.1.116; the user, 2026-12-06, of the Legacy page's sketches "All A", then of ChatGPT's sheet
"Yes, save it"): ChatGPT's sheet (masters/book_legacy/sources/book_legacy_sheet.png, its chat and prompt in
BuildData/output/ai_art/book_legacy/) cut into two files for MelloUI_Book/BookLegacy.lua:

- legacy_pieces.tga (512 x 512): row 1 the four emblems in cells of EMBLEM px (the Legacy shield, then the trees:
  Professions, Adventure, Progression; set into the book's slot frames, which crop them to their openings); under
  them the reward road (the empty track, the gold one), the two milestone medallions (reached brass, not yet iron)
  and the points seal, each in a cell of its own.
- legacy_cards.tga (1024 x 256): the challenge card at rest (left) and picked (right), laid in nine slices by the page.

Every piece is found on the sheet by its alpha (no px typed for the art), scaled down with premultiplied alpha (no dark
fringe), never up. Prints the rects (file px) BookLegacy.lua's ART table holds; --check fails when a file or that
table is stale. Deterministic.

    python Tools/make_book_legacy.py             write them
    python Tools/make_book_legacy.py --check     exit 1 unless they are up to date
"""
import io
import os
import re
import sys
from collections import deque

import numpy as np
from PIL import Image

from paths import ADDON, MASTERS

SRC = os.path.join(MASTERS, "book_legacy", "sources", "book_legacy_sheet.png")
MEDIA = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool")
OUT_PIECES = os.path.join(MEDIA, "legacy_pieces.tga")
OUT_CARDS = os.path.join(MEDIA, "legacy_cards.tga")
LUA = os.path.join(ADDON, "MelloUI_Book", "BookLegacy.lua")

ALPHA = 24          # what counts as a piece
MIN_PX = 400        # smaller blobs are specks
EMBLEM = 128        # px of an emblem's cell (drawn 40 to 60 UI units in the slot frames)
TRACK_K = 0.5       # the road: 52 x 323 on the sheet, about 10 units wide in the book
ROUND = 64          # px of a medallion's or the seal's cell (drawn 16 to 20 units)
CARD_W = 512        # px of a card (drawn about 250 units wide)


def pieces(alpha):
    """The sheet's pieces: (x0, y0, x1, y1) boxes, top to bottom then left to right by rows."""
    m = alpha > ALPHA
    h, w = m.shape
    seen = np.zeros_like(m)
    boxes = []
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            if m[y, x] and not seen[y, x]:
                q = deque([(y, x)])
                seen[y, x] = True
                x0 = x1 = x
                y0 = y1 = y
                n = 0
                while q:
                    cy, cx = q.popleft()
                    n += 1
                    x0, x1, y0, y1 = min(x0, cx), max(x1, cx), min(y0, cy), max(y1, cy)
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < h and 0 <= nx < w and m[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True
                            q.append((ny, nx))
                if n > MIN_PX:
                    boxes.append((x0, y0, x1 + 1, y1 + 1))
    # rows: pieces whose tops lie within 80 px of each other
    boxes.sort(key=lambda b: b[1])
    rows = []
    for b in boxes:
        if rows and abs(b[1] - rows[-1][0][1]) < 80:
            rows[-1].append(b)
        else:
            rows.append([b])
    return [sorted(r) for r in rows]


def scaled(sheet, box, size):
    piece = sheet.crop(box)
    return piece.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


def tga(img):
    buf = io.BytesIO()
    img.save(buf, format="TGA")
    return buf.getvalue()


def build():
    with Image.open(SRC) as im:
        sheet = im.convert("RGBA")
    rows = pieces(np.asarray(sheet)[..., 3])
    assert [len(r) for r in rows] == [4, 5, 2], [len(r) for r in rows]
    emblems, (track, gold, brass, iron, seal), (card, picked) = rows
    art = {}
    out = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    for i, (name, box) in enumerate(zip(("shield", "professions", "adventure", "progression"), emblems)):
        out.paste(scaled(sheet, box, (EMBLEM, EMBLEM)), (i * EMBLEM, 0))
        art[name] = (i * EMBLEM, 0, (i + 1) * EMBLEM, EMBLEM)
    x, y = 4, EMBLEM + 8
    for name, box in (("track", track), ("trackGold", gold)):
        w = int(round((box[2] - box[0]) * TRACK_K))
        h = int(round((box[3] - box[1]) * TRACK_K))
        out.paste(scaled(sheet, box, (w, h)), (x, y))
        art[name] = (x, y, x + w, y + h)
        x += w + 8
    for name, box in (("medal", brass), ("medalOff", iron), ("seal", seal)):
        side = max(box[2] - box[0], box[3] - box[1])
        cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
        sq = (int(round(cx - side / 2)), int(round(cy - side / 2)))
        sq = (sq[0], sq[1], sq[0] + side, sq[1] + side)
        out.paste(scaled(sheet, sq, (ROUND, ROUND)), (x, y))
        art[name] = (x, y, x + ROUND, y + ROUND)
        x += ROUND + 8
    cards = Image.new("RGBA", (1024, 256), (0, 0, 0, 0))
    for i, (name, box) in enumerate((("card", card), ("cardLit", picked))):
        w = CARD_W
        h = int(round((box[3] - box[1]) * CARD_W / (box[2] - box[0])))
        cards.paste(scaled(sheet, box, (w, h)), (i * CARD_W, 0))
        art[name] = (i * CARD_W, 0, i * CARD_W + w, h)
    return {OUT_PIECES: tga(out), OUT_CARDS: tga(cards)}, art


def table(art):
    order = ("shield", "professions", "adventure", "progression", "track", "trackGold", "medal", "medalOff", "seal",
             "card", "cardLit")
    return "\n".join("\t%s = { %d, %d, %d, %d }," % ((k,) + art[k]) for k in order)


def main():
    files, art = build()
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
    want = table(art)
    if os.path.exists(LUA):
        with open(LUA, encoding="utf-8") as f:
            lua = f.read()
        m = re.search(r"-- \(Tools/make_book_legacy\.py\)\n(.*?)\n}", lua, re.S)
        if not m or m.group(1) != want:
            print("stale: BookLegacy.lua's ART table; it should read:\n" + want)
            if check:
                sys.exit(1)
    else:
        print(want)
    if check and stale:
        sys.exit(1)
    if not stale:
        print("up to date")


if __name__ == "__main__":
    main()
