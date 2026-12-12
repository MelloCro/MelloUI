"""
Edit Layout's dock and right-click box in Oldschool's look, AS CHATGPT PAINTED THEM (2.1.117; the user's picks "4. Edit
Layout dock: 1" and "4. Edit Layout box: 3" of the concept editlayout_chrome_concept_take1: the dock on dark stone with
a brass rail, the box on dark stone in a brass frame with corner leaves; the plates stay plain). Plan:
docs/plans/buffs-book.md.

ChatGPT painted both again EMPTY as pieces to build with (the order ED1, the design chat, 2026-12-09:
masters/gilded_chronicle/production/editlayout_pieces_take1, on a transparent ground), their middles even so they can
be lengthened. Nothing is redrawn and nothing resized: each part is cropped at the painting's own density (about 2 px a
unit) and laid as made --
  * the box (as wide as Edit Layout's box, 360 units, its height following its rows): its own top band (the corners'
    leaves, the top diamond) and its own foot band, and between them a run of its even rows, repeated where the box
    is taller (the engine's tiled slices); the run picked where its first and last rows match best;
  * the dock (as tall as the dock, 46 units, its width following its buttons): its own two ends and a span of its
    even middle repeated between them, the span picked where its two ends match best; the diamonds at the middle of
    its top and foot are their own pieces (each with the rail behind it), laid over the middle once.

  Media/EditLayout/chrome.tga   the box's bands, the dock's ends and span, the two diamonds
  Media/EditLayoutBook.lua      their numbers (ns.EditLayoutBookData), read by Modules/EditLayoutBook.lua

    python Tools/make_book_editlayout.py             write them
    python Tools/make_book_editlayout.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np
from PIL import Image

from make_book_tooltip import lua, r4, tga
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
MASTER = "editlayout_pieces_take1"
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "EditLayout")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "EditLayoutBook.lua")

BOX_W = 360.0     # Edit Layout's box (Core/EditLayout.lua's BOX_W): the painting's body as wide
DOCK_H = 46.0     # the dock (DOCK.height): the painting's body as tall
BAND = 110        # the box's top and foot bands (px from the body's edge: past the corner leaves, ~75 px)
END = 60          # the dock's ends (px: past their chamfer and red corner, ~54 px)
RUN = 192         # the repeated run's length (px), the box's rows and the dock's span
SHEET = (1024, 1024)
PAD = 2


def rgba():
    with Image.open(os.path.join(PROD, MASTER + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    # (ChatGPT's alpha stops at 252 or 253: a solid px is 255 here)
    a[..., 3] = np.clip(a[..., 3] * 255 / 252, 0, 255)
    return a


def pieces(m):
    """the dock (top) and the box: (x0, y0, x1, y1) of each one's px with any alpha"""
    from scipy import ndimage
    lab, n = ndimage.label(m[..., 3] > 8)
    objs = ndimage.find_objects(lab)
    sizes = ndimage.sum(m[..., 3] > 8, lab, range(1, n + 1))
    big = sorted((objs[i] for i in np.argsort(sizes)[::-1][:2]), key=lambda s: s[0].start)
    if len(big) != 2:
        raise SystemExit("%s: expected two pieces, found %d" % (MASTER, len(big)))
    return [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in big]


def body(m, box):
    """the solid body (no diamond past it): the rows and columns over 90 % solid"""
    x0, y0, x1, y1 = box
    al = m[y0:y1, x0:x1, 3]
    rows = np.where((al > 128).mean(axis=1) > 0.9)[0]
    cols = np.where((al > 128).mean(axis=0) > 0.6)[0]
    return x0 + cols.min(), y0 + rows.min(), x0 + cols.max() + 1, y0 + rows.max() + 1


def best_run(strip, lo, hi, length):
    """in a strip [along, across, 4], the run [s, s + length) within [lo, hi) whose first and last lines match best"""
    best, at = None, lo
    for s in range(lo, hi - length):
        d = np.abs(strip[s] - strip[s + length]).mean()
        if best is None or d < best:
            best, at = d, s
    return at, best


def diamond(m, box, bod, top):
    """the diamond at the middle of the dock's top (or foot): its columns (where the painting passes the body), and
    the rows from the painting's edge to past the rail behind it"""
    x0, y0, x1, y1 = box
    bx0, by0, bx1, by1 = bod
    if top:
        rows = slice(y0, by0)
    else:
        rows = slice(by1, y1)
    al = m[rows, x0:x1, 3] > 64
    alone = al[al.mean(axis=1) < 0.05]   # the rows where the diamond stands alone past the rail
    cols = np.where(alone.any(axis=0))[0] if len(alone) else []
    if not len(cols):
        raise SystemExit("the dock: no diamond past its %s" % ("top" if top else "foot"))
    c0, c1 = x0 + cols.min() - 4, x0 + cols.max() + 1 + 4
    rail = 14   # px of the rail behind it, past the body's edge
    if top:
        return c0, y0, c1, by0 + rail
    return c0, by1 - rail, c1, y1


def build():
    m = rgba()
    dock_box, box_box = pieces(m)
    dock, box = body(m, dock_box), body(m, box_box)
    W, H = SHEET
    sheet = np.zeros((H, W, 4), np.float32)
    parts = {}

    # the box: its alpha top (the diamond's) to its alpha foot, its body's width
    bx0, by0, bx1, by1 = box
    ty0, ty1 = box_box[1], box_box[3]
    strip = m[by0 + BAND:by1 - BAND, bx0:bx1]
    s, seam_box = best_run(strip, 0, strip.shape[0], RUN)
    run0 = by0 + BAND + s
    top = m[ty0:by0 + BAND, bx0:bx1]
    mid = m[run0:run0 + RUN, bx0:bx1]
    foot = m[by1 - BAND:ty1, bx0:bx1]
    tile = np.concatenate([top, mid, foot], axis=0)
    th, tw = tile.shape[:2]
    if th + PAD > H or tw + PAD > W:
        raise SystemExit("the box does not fit the sheet: %dx%d" % (tw, th))
    sheet[0:th, 0:tw] = tile
    # (x0, y0, x1, y1, the slices' top and foot px, the body's edge from the piece's top and foot)
    parts["box"] = (0, 0, tw, th, top.shape[0], foot.shape[0], by0 - ty0, ty1 - by1)
    y = th + PAD + 2

    # the dock: its body's rows, its ends and the span between
    dx0, dy0, dx1, dy1 = dock_box[0], dock[1], dock_box[2], dock[3]
    strip = m[dy0:dy1, dx0 + END:dx1 - END].transpose(1, 0, 2)
    mid_lo = int(strip.shape[0] * 0.15)
    mid_hi = int(strip.shape[0] * 0.42)   # (left of the middle's diamond)
    s, seam_dock = best_run(strip, mid_lo, mid_hi, RUN)
    span0 = dx0 + END + s
    left = m[dy0:dy1, dx0:dx0 + END]
    span = m[dy0:dy1, span0:span0 + RUN]
    right = m[dy0:dy1, dx1 - END:dx1]
    bar = np.concatenate([left, span, right], axis=1)
    bh, bw = bar.shape[:2]
    sheet[y:y + bh, 0:bw] = bar
    parts["dock"] = (0, y, bw, y + bh, END, END)
    x = bw + PAD + 2
    for name, top in (("dock_top", True), ("dock_foot", False)):
        c0, r0, c1, r1 = diamond(m, dock_box, (dx0, dy0, dx1, dy1), top)
        piece = m[r0:r1, c0:c1]
        ph, pw = piece.shape[:2]
        sheet[y:y + ph, x:x + pw] = piece
        # (x0, y0, x1, y1, its middle from the dock's middle (px), the body's edge from the piece's top)
        mid_x = (c0 + c1) / 2.0 - (dx0 + dx1) / 2.0
        parts[name] = (x, y, x + pw, y + ph, r4(mid_x), (dy0 - r0) if top else (dy1 - r0))
        x += pw + PAD + 2
    data = {
        "file": "chrome",
        "sheet": SHEET,
        "parts": parts,
        "box": {"k": r4(BOX_W / (bx1 - bx0))},
        "dock": {"k": r4(DOCK_H / (dy1 - dy0))},
    }
    files = {
        os.path.join(OUT_DIR, "chrome.tga"): tga(sheet),
        DATA: (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8"),
    }
    log = ["dock %s, its body %s; box %s, its body %s (master px)" % (dock_box, (dx0, dy0, dx1, dy1), box_box, box),
           "the box: %.4f units a px (%d px wide for %d units); its run rows %d-%d (seam %.2f)" % (
               BOX_W / (bx1 - bx0), bx1 - bx0, BOX_W, run0, run0 + RUN, seam_box),
           "the dock: %.4f units a px (%d px tall for %d units); its span cols %d-%d (seam %.2f)" % (
               DOCK_H / (dy1 - dy0), dy1 - dy0, DOCK_H, span0, span0 + RUN, seam_dock),
           "parts %s" % parts]
    return files, log


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - Edit Layout's dock and box (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_editlayout.py (docs/plans/buffs-book.md): do not edit by hand, run the tool again.
--   file, sheet: Media/EditLayout/<file>.tga and its size
--   parts.box: x0, y0, x1, y1 (px), its top band's and foot band's px (the rows between repeat), the body's edge
--     from the piece's top and from its foot (the diamonds stand past it)
--   parts.dock: x0, y0, x1, y1, its left and right ends' px (the span between repeats)
--   parts.dock_top, dock_foot: x0, y0, x1, y1, the diamond's middle from the dock's middle (px), the dock's edge
--     from the piece's top (px)
--   box.k, dock.k: UI units a px of the file (the box as wide as Edit Layout's, the dock as tall)
--------------------------------------------------------------------------------
local _, ns = ...
ns.EditLayoutBookData = """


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
