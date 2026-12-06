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
Appearances keeps collections.tga), with the arch's top without the turn buttons on the canvas's empty part (the Toy
Box's: no_turns). Checks that nothing outside the left page changed. Deterministic.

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

# The Toy Box's arch without the three brass turn buttons (the user, 2026-12-06: "these buttons are not needed on the
# Toy Box since its only a icon"): the strip under them painted again from the arch's own ring, turned round the
# opening's middle (its edge traced down 46 columns beside the buttons, a circle within 2.5 px of it), the left half
# from the left and the right half from the right, its shading matched to the stone just beside it (the banner's
# shadow row by row at its top, one gain below); laid on the canvas's empty part (the painting's own ends at
# Book.lua's PIC_W), BookCollections.lua shows it over the arch while a toy is on the stage (L.NOTURN, L.NOTURN_AT).
PIC_W = 1469
ARCH = (388.7, 559.5)        # the opening's middle
NOTURN = (290, 266, 497, 329)
NOTURN_AT = (1488, 16)
NOTURN_DEG = 30
BUTTONS = ((299, 273, 349, 321), (368, 273, 418, 321), (437, 273, 487, 321))   # BookCollections.lua's L.TURN
SHADOW_ROWS = 12             # the banner's shadow over the strip's top rows
REF = 16                     # the stone beside the strip the shading is matched to


def no_turns(a):
    """The strip under the turn buttons painted again from the arch's ring (RGBA, its sides feathered)."""
    im = np.asarray(a).astype(np.float64)
    cx, cy = ARCH

    def sample(xs, ys):
        x0, y0 = np.floor(xs).astype(int), np.floor(ys).astype(int)
        fx, fy = (xs - x0)[..., None], (ys - y0)[..., None]
        top = im[y0, x0] * (1 - fx) + im[y0, x0 + 1] * fx
        low = im[y0 + 1, x0] * (1 - fx) + im[y0 + 1, x0 + 1] * fx
        return top * (1 - fy) + low * fy

    def turn(xs, ys, deg):
        t = np.radians(deg)
        dx, dy = xs - cx, ys - cy
        return cx + dx * np.cos(t) - dy * np.sin(t), cy + dx * np.sin(t) + dy * np.cos(t)

    def lum(p):
        return p[..., 0] * 0.299 + p[..., 1] * 0.587 + p[..., 2] * 0.114

    def smooth(r):
        return np.convolve(np.pad(r, 2, mode="edge"), np.ones(5) / 5, mode="valid")

    def ratio(c0, c1, deg):
        # the stone as painted over its turned twin, row by row
        yy, xx = np.mgrid[y0:y1, c0:c1].astype(np.float64)
        here = lum(im[y0:y1, c0:c1]).mean(axis=1)
        there = lum(sample(*turn(xx, yy, deg))).mean(axis=1)
        return smooth((here + 1) / (there + 1))

    x0, y0, x1, y1 = NOTURN
    ys, xs = np.mgrid[y0:y1, x0:x1].astype(np.float64)
    lx, ly = turn(xs, ys, -NOTURN_DEG)
    rx, ry = turn(xs, ys, NOTURN_DEG)
    left, right = sample(lx, ly), sample(rx, ry)
    used_l, used_r = xs < cx + 3, xs > cx - 3
    for bx0, by0, bx1, by1 in BUTTONS:
        for sx, sy, used in ((lx, ly, used_l), (rx, ry, used_r)):
            if (used & (sx > bx0 - 6) & (sx < bx1 + 6) & (sy > by0 - 6) & (sy < by1 + 6)).any():
                raise SystemExit("the arch's patch takes from a turn button")
    rl, rr = ratio(x0 - REF, x0, -NOTURN_DEG), ratio(x1, x1 + REF, NOTURN_DEG)
    shadow = smooth((rl + rr) / 2)
    row = np.arange(y1 - y0)
    rl = np.where(row < SHADOW_ROWS, shadow, np.median(rl[SHADOW_ROWS:]))
    rr = np.where(row < SHADOW_ROWS, shadow, np.median(rr[SHADOW_ROWS:]))
    wx = (xs - x0) / (x1 - 1 - x0)
    gain = (rl[:, None] * (1 - wx) + rr[:, None] * wx)[..., None]
    left[..., :3] *= gain
    right[..., :3] *= gain
    seam = np.clip((xs - (cx - 3)) / 6, 0, 1)[..., None]
    p = np.clip(left * (1 - seam) + right * seam, 0, 255)
    h, w = p.shape[:2]
    ex = np.minimum(np.arange(w), np.arange(w)[::-1])[None, :]
    ey = np.minimum(np.arange(h), np.arange(h)[::-1])[:, None]
    p[..., 3] = 255 * np.minimum(np.clip(ex / 8, 0, 1), np.clip(ey / 3, 0, 1))
    return Image.fromarray(np.rint(p).astype(np.uint8), "RGBA")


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
    patch = no_turns(a)
    px, py = NOTURN_AT
    if px < PIC_W + 8 or np.asarray(a)[py - 8:py + patch.size[1] + 8, px - 8:px + patch.size[0] + 8, 3].any():
        raise SystemExit("the arch's patch is not on the canvas's empty part")
    a.alpha_composite(patch, NOTURN_AT)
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
