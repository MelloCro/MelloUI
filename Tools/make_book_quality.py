"""
The item quality glow on the Book's slots (2.1.117; the user's pick of 2026-12-09, take C of ChatGPT's QG0 sheet:
"light from behind the frame: a halo outside the brass, the corner studs lit like gems"): ChatGPT's production pieces
for it, used as made -- QG1 (masters/gilded_chronicle/production/quality_glow_c_pieces_take1.png: per quality the halo,
a hollow square glow with a crisp bright line round its empty middle) and QG2 (quality_glow_c_corners_take1.png: per
quality the frame's top-left chamfered corner as light, a facet's glint and a fade along its two edges), both on a clear
ground, the five qualities left to right: uncommon, rare, epic, legendary, artifact (the user's download yes of
2026-12-09). MelloUI_Book/BookQuality.lua (Book.Quality) lays them on the Backpack's and the character page's slots.

Each piece is cut by its column of the sheet (the halos' faint light runs into each other's: the columns' middles part
them), its painted box with PAD round it, and scaled uniformly to STORE_HALO / STORE_CORNER px across; nothing is
painted here. Measured on each: a halo's bright line's inner edge (the square it lights round: where the slot frame's
outer edge goes, from the brightest column and row of the light's profile through the halo's middle on each side, then
inward to half that light) and a corner's point
(where its two lit edges meet: the brightest row right of its facet and the brightest column under it). All ten on one
sheet (MelloUI_Book/Media/Oldschool/quality.tga), their numbers into MelloUI_Book/Media/QualityBook.lua
(ns.QualityBookData). Deterministic.

    python Tools/make_book_quality.py            write them
    python Tools/make_book_quality.py --check    exit 1 unless both files are up to date
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import ADDON, MASTERS  # noqa: E402
from make_book_backpack import bleed, resize  # noqa: E402
from make_book_loot import pack, tga  # noqa: E402
from make_book_tooltip import lua, r4  # noqa: E402
from make_dungeon_call_b import load  # noqa: E402

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
QG1 = os.path.join(PROD, "quality_glow_c_pieces_take1.png")
QG2 = os.path.join(PROD, "quality_glow_c_corners_take1.png")
OUT = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool", "quality.tga")
DATA = os.path.join(ADDON, "MelloUI_Book", "Media", "QualityBook.lua")
SHEET = (1024, 512)
QUALITIES = (2, 3, 4, 5, 6)     # the columns, left to right: uncommon, rare, epic, legendary, artifact
NAMES = {2: "uncommon", 3: "rare", 4: "epic", 5: "legendary", 6: "artifact"}
ALPHA = 2                       # a px counts as painted over this alpha
PAD = 4                         # px of the sheet round a piece's painted box
STORE_HALO = 176                # px a halo across, stored (drawn ~70 units round a 41-unit frame)
STORE_CORNER = 112              # px a corner across, stored
# the sheets' parts (px of the 1536 x 1024 masters, measured 2026-12-09): QG1's halos in its upper half (its studs,
# not used, under them), QG2's corners; the columns part where the light between two pieces is faintest
HALO_ROWS = (0, 620)


def columns(al, rows):
    """the sheet's five columns: x ranges, parted at the faintest column between each two painted runs"""
    y0, y1 = rows
    prof = al[y0:y1].sum(axis=0)
    xs = np.nonzero(prof > ALPHA)[0]
    lo, hi = int(xs.min()), int(xs.max()) + 1
    cuts = [lo]
    for i in range(1, len(QUALITIES)):
        mid = lo + (hi - lo) * i // len(QUALITIES)
        win = prof[mid - 60:mid + 60]
        cuts.append(mid - 60 + int(np.argmin(win)))
    cuts.append(hi)
    return [(cuts[i], cuts[i + 1]) for i in range(len(QUALITIES))]


def box(al, x0, x1, rows):
    """the painted box in a column (PAD round it, kept inside the column)"""
    y0, y1 = rows
    sub = al[y0:y1, x0:x1] > ALPHA
    ys, xs = np.nonzero(sub)
    return (max(x0 + int(xs.min()) - PAD, x0), max(y0 + int(ys.min()) - PAD, 0),
            min(x0 + int(xs.max()) + 1 + PAD, x1), min(y0 + int(ys.max()) + 1 + PAD, al.shape[0]))


def light(p):
    """a piece's light: its colour's mean times its alpha"""
    return p[..., :3].mean(axis=2) * (p[..., 3] / 255.0)


def inner(prof, peak, step):
    """from a bright line's peak towards the halo's middle (step -1 or 1): where its light falls under half the peak's
    (the line's crisp inner edge, the frame's outer edge in the game: the light starts there, behind the frame)"""
    half = prof[peak] / 2.0
    i = peak
    while 0 < i < len(prof) - 1 and prof[i + step] >= half:
        i += step
    return i + (0.5 if step > 0 else -0.5) + 0.5


def halo_line(p):
    """the inner edge of the halo's bright line (left, top, right, bottom) as fractions of the piece, from the light's
    profile through its middle (a band 21 px wide): the brightest on each side, then inward to half its light"""
    L = light(p)
    h, w = L.shape
    cy, cx = h // 2, w // 2
    row = L[cy - 10:cy + 11].mean(axis=0)
    col = L[:, cx - 10:cx + 11].mean(axis=1)
    left, right = int(np.argmax(row[:cx])), cx + int(np.argmax(row[cx:]))
    top, bottom = int(np.argmax(col[:cy])), cy + int(np.argmax(col[cy:]))
    return (inner(row, left, 1) / w, inner(col, top, 1) / h, inner(row, right, -1) / w, inner(col, bottom, -1) / h)


def corner_point(p):
    """where the corner's two lit edges meet, as fractions of the piece: the brightest row right of the facet (the
    piece's right half) and the brightest column under it (its lower half)"""
    L = light(p)
    h, w = L.shape
    row = int(np.argmax(L[:, w // 2:].sum(axis=1)))
    col = int(np.argmax(L[h // 2:, :].sum(axis=0)))
    return (col + 0.5) / w, (row + 0.5) / h


def build():
    P, meta = {}, {}
    for path, kind, store, rows in ((QG1, "halo", STORE_HALO, HALO_ROWS), (QG2, "corner", STORE_CORNER, None)):
        a = load(path)
        al = a[..., 3]
        rows = rows or (0, a.shape[0])
        for q, (x0, x1) in zip(QUALITIES, columns(al, rows)):
            bx0, by0, bx1, by1 = box(al, x0, x1, rows)
            p = a[by0:by1, bx0:bx1].copy()
            at = halo_line(p) if kind == "halo" else corner_point(p)
            w = store
            h = int(round(p.shape[0] * store / float(p.shape[1])))
            name = "%s%d" % (kind, q)
            P[name] = bleed(resize(p, w, h))
            meta[name] = (kind, q, at)
    atlas, boxes = pack(P, SHEET)
    data = {"sheet": SHEET, "halo": {}, "corner": {}}
    for name, (x0, y0, x1, y1) in boxes.items():
        kind, q, at = meta[name]
        data[kind][NAMES[q]] = tuple([x0, y0, x1, y1] + [r4(v) for v in at])
    return atlas, data


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Book - the item quality glow's pieces (2.1.117: take C, ChatGPT's QG1 halos and QG2 lit corners, used as
-- made). Made by Tools/make_book_quality.py (docs/plans/quality-glow.md): do not edit by hand, run the tool again.
--   sheet                          Media/Oldschool/quality.tga's size (px)
--   halo[name] = { x0, y0, x1, y1, l, t, r, b }   a quality's halo: its px box on the sheet; its bright line's inner
--                                  edge (left, top, right, bottom as fractions of the box: the slot frame's outer edge)
--   corner[name] = { x0, y0, x1, y1, cx, cy }     a quality's top-left corner light: its px box; where its two lit
--                                  edges meet (fractions of the box: the slot's corner); the other three mirrored
-- name: uncommon (2), rare (3), epic (4), legendary (5), artifact (6). Laid by Book.Quality (BookQuality.lua).
--------------------------------------------------------------------------------
local _, ns = ...
ns.QualityBookData = """


def main():
    args = sys.argv[1:]
    check = "--check" in args
    bad = [a for a in args if a != "--check"]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    atlas, data = build()
    files = {OUT: tga(atlas), DATA: (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")}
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
    h, c = data["halo"], data["corner"]
    for q in QUALITIES:
        n = NAMES[q]
        print("%-9s halo %s line %s  corner %s point %s" % (n, h[n][:4], h[n][4:], c[n][:4], c[n][4:]))
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    np.seterr(all="ignore")
    sys.exit(main())
