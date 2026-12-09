"""
Dungeon Call's card in Oldschool, take B (2.1.117; the user's pick on the picks page, 2026-12-09: "7. Dungeon Call
card: B"): the pieces the card lays inside the Book's window shell (Kit.BookWindow: its rail, ring, crimson banner,
close seat and parchment card are the shell's own), cut from ChatGPT's production sheet for take B, order DCC1
(masters/gilded_chronicle/production/dungeoncall_b_pieces_take1.png: the pieces painted on a clear canvas, the user's
download yes of 2026-12-09):

  b_picture        the wide gatehouse picture in its thin brass frame (over the parchment card)
  b_emblem         the gatehouse disc (in the window's ring: the shell fits it to the ring's dark inside, Dress's o.face)
  b_plate_taken    a role's plate when its places are taken: the plain parchment one
  b_plate_open     a role's plate while it has a place open: the lit one

The three role medallions on the same sheet are Oldschool's own art, one look for a role everywhere:
Tools/make_book_roles.py cuts them (with this file's `piece`), Kit:BookRole lays them. (Until DCC1 could be
downloaded the emblem and medallions were cut from the concept DCC0 and the picture from D's own card; those cuts are
gone.)

Nothing is painted here: each piece is the sheet's own pixels inside its own painted edge (the sheet's alpha, as
ChatGPT made it: one piece is one connected shape of it), scaled uniformly to its stored size. Every file a 32-bit
TGA on a power-of-two canvas, the piece at its top left. Deterministic.

    python Tools/make_dungeon_call_b.py            write them (MelloUI_DungeonCall/Media/oldschool/b_*.tga)
    python Tools/make_dungeon_call_b.py --check    exit 1 unless every file is up to date
Prints the pieces' table for DungeonCallLook's ART.oldschool (width px, height px, the canvas share across, down).
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import ADDON, MASTERS  # noqa: E402
from make_dungeon_call_d import canvas, tga, resize, r4  # noqa: E402

DCC1 = os.path.join(MASTERS, "gilded_chronicle", "production", "dungeoncall_b_pieces_take1.png")
OUT_DIR = os.path.join(ADDON, "MelloUI_DungeonCall", "Media", "oldschool")

# each piece: a point inside it on DCC1 (px of the 1536 x 1024 sheet, measured 2026-12-09 from its alpha's shapes),
# and its stored width in px (the card draws it at about 2 px a unit: the picture ~330 units across, stored at
# 2.5 px for 270 as D's was; the emblem ~56 units in the ring; a plate 82 units)
PIECES = {
    "b_picture": ((557, 199), 675),
    "b_emblem": ((1259, 219), 120),
    "b_plate_taken": ((450, 898), 156),
    "b_plate_open": ((1074, 899), 156),
}
ALPHA = 8         # the sheet's clear: alpha at or under this
PAD = 2           # px of the sheet round a shape (its soft edge, which the shape's threshold leaves out)


def load(path):
    with Image.open(path) as im:
        im.load()
        return np.array(im.convert("RGBA")).astype(np.float32)


def piece(a, lab, at, width):
    """the shape painted at `at`: its box (PAD round it), every other shape's pixels cleared, scaled to `width`"""
    x, y = at
    n = lab[y, x]
    assert n, "nothing painted at %r" % (at,)
    ys, xs = np.nonzero(lab == n)
    y0, y1 = max(ys.min() - PAD, 0), min(ys.max() + PAD + 1, a.shape[0])
    x0, x1 = max(xs.min() - PAD, 0), min(xs.max() + PAD + 1, a.shape[1])
    p = a[y0:y1, x0:x1].copy()
    box = lab[y0:y1, x0:x1]
    own = ndimage.binary_dilation(box == n, iterations=PAD)
    p[..., 3] *= own & ~((box > 0) & (box != n))
    return resize(p, width, p.shape[0] * width / p.shape[1])


def build():
    files, data = {}, {}
    sheet = load(DCC1)
    lab, _ = ndimage.label(sheet[..., 3] > ALPHA)
    for name, (at, width) in PIECES.items():
        p = piece(sheet, lab, at, width)
        c, sx, sy = canvas(p)
        files[name + ".tga"] = tga(c)
        data[name] = [p.shape[1], p.shape[0], r4(sx), r4(sy)]
    return files, data


def main():
    check = "--check" in sys.argv[1:]
    files, data = build()
    stale = []
    for name, blob in sorted(files.items()):
        path = os.path.join(OUT_DIR, name)
        old = None
        if os.path.exists(path):
            with open(path, "rb") as f:
                old = f.read()
        if old != blob:
            stale.append(path)
            if not check:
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
    for name in sorted(data):
        print("\t\t%s = { %s }," % (name, ", ".join(str(v) for v in data[name])))
    print("%d files written to %s" % (len(stale), OUT_DIR) if stale else "nothing changed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
