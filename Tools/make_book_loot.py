"""
The loot window's and the Loot Rolls window's art (2.1.117, the design overhaul: docs/plans/design-overhaul.md,
docs/plans/loot-book.md). ChatGPT's paintings used as made -- the user, 2026-12-07: "you keep insisting on Recreating
the Artwork Chat GPT Creates instead of just using the thing that he made for you"; 2026-12-08: "Yes sync, whats
next?" (the loot windows). Nothing is drawn here: every piece is cut out of a master (BuildData/masters/
gilded_chronicle/production), brought to the size it has in the game and packed.

  - frame.tga / rolls.tga: each window's frame WHOLE (the orders LOOTP1B and LOOTP2B) -- its iron rail, the brass
    corners, the crimson banner with the medallion ring and the close button's seat, the parchment page -- as
    Kit.BookHud's sheet lays a painting (BH.Sheet): the painting from its top down as far as the window goes, and its
    own foot (the page's lower end, the lower rail and its corners, its upper edge fading in) over the end.
  - parts.tga: the loose parts, each whole -- the three round roll buttons in their four states (LOOTP3); the item
    ring at rest and lit, the bag and the chest for the banner's medallion, the list marks, the star and the band
    under your own line (LOOTP3B); the close button, the item slot, the row's rule and the row's light (the shared
    window pieces, WINDOWP2 / WINDOWP3).
  - Media/LootBook.lua: their numbers (ns.LootBookData).

    python Tools/make_book_loot.py             write them (MelloUI_Oldschool/Media/Loot/, Media/LootBook.lua)
    python Tools/make_book_loot.py --check     exit 1 unless every file is up to date
"""
import io
import os
import sys

import numpy as np
from PIL import Image

from make_book_backpack import bleed, resize
from make_book_chat import gilded
from make_book_tooltip import lua, r4
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Loot")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "LootBook.lua")
PAD = 2
STORE = 1.5                # a frame's stored px a unit (the user, 2026-12-07: "ingame when its sized down looks way
#                            too sharp")
GAP = 8                    # file rows between a painting and its foot

# ------------------------------------------------------------------------------------------------------ the frames
# Master px. box: the rails' outer edges (left, top, one past the right and the bottom); crop: the painting with its
# corners (they stand out past the rails); line: the banner's lower end (the page under it); mid: from here to the
# foot the page is even down its length (what a window taller than the painting repeats); foot: the foot's first row,
# `fade` rows before it fading in; ring / seat: the medallion ring's and the close seat's middle, the radius of its
# dark inside and of its brass; wide: the units the box is drawn wide at the window's own width; file: the file's size.
FRAMES = {
    # the game's loot window (220 units): the frame 6.5 past each side, so that the seat lies on the game's close
    # button (11 in from the window's right, 12 under its top)
    "window": {"master": "loot_frame_empty_take2", "box": (30, 67, 996, 1505), "crop": (24, 56, 1001, 1510),
               "line": 180, "mid": 420, "foot": 1440, "fade": 40, "banner": (87, 163),
               "ring": (147.0, 129.5, 54.0, 66.0), "seat": (923.5, 131.5, 28.5, 37.0),
               "page": (60, 180, 961, 1479), "wide": 233.0, "file": (512, 1024), "name": "frame"},
    # MelloUI's Loot Rolls window (424 units): the rails' outer edges on the window's own
    "rolls": {"master": "loot_rolls_frame_empty_take2", "box": (49, 225, 1205, 1025), "crop": (44, 209, 1210, 1031),
              "line": 326, "mid": 520, "foot": 960, "fade": 40, "banner": (248, 308),
              "ring": (145.5, 271.5, 50.5, 61.0), "seat": (1142.0, 275.5, 28.0, 35.0),
              "page": (72, 326, 1183, 998), "wide": 424.0, "file": (1024, 1024), "name": "rolls"},
}

# ------------------------------------------------------------------------------------------------------- the parts
# name: (master, the square's middle in master px, the square's side in master px, what is measured (master px) and
# its drawn size in units) -- a round or square piece whole in its square, its soft edge and its light with it.
BUTTONS = "loot_roll_buttons_take1"
PARTS1 = "loot_parts_take1"
WIN1, WIN2 = "window_pieces_1_take1", "window_pieces_2_take1"
PARTS_STORE = 2.0          # stored px a unit of a part's drawn size
BTN_X = (193.0, 576.5, 960.5, 1344.5)
BTN_Y = (184.0, 514.0, 844.5)
BTN_SIDE, BTN_RING = 280, 264          # a button's square, its brass ring across
BTN_UNITS = 26.0                       # the ring's drawn width (the concept's: 44 of the window's 700 px)
SQUARES = {
    # the item ring: its dark inside 107 px in radius -- an item's icon fills it
    "loot_medal_rest": (PARTS1, (570.0, 171.5), 336, 214, 27.0),
    "loot_medal_lit": (PARTS1, (962.5, 172.0), 336, 214, 27.0),
    # the banner's medallions: a full circle, 272 px across
    "loot_bag": (PARTS1, (572.0, 493.5), 290, 272, 37.0),
    "loot_chest": (PARTS1, (959.0, 494.0), 290, 272, 37.0),
    # the list marks and the star
    "loot_mark_need": (PARTS1, (254.5, 767.0), 212, 196, 14.0),
    "loot_mark_greed": (PARTS1, (512.0, 768.0), 212, 196, 14.0),
    "loot_mark_pass": (PARTS1, (764.0, 767.0), 212, 196, 14.0),
    "loot_mark_wait": (PARTS1, (1021.0, 767.5), 212, 196, 14.0),
    "loot_star": (PARTS1, (1291.0, 764.5), 212, 196, 14.0),
    # the close button (its brass ring 219 px across), the item slot (its well 124 px across)
    "loot_close_rest": (WIN1, (380.5, 155.0), 236, 219, 26.0),
    "loot_close_lit": (WIN1, (763.5, 155.0), 236, 219, 26.0),
    "loot_close_pressed": (WIN1, (1155.0, 155.5), 236, 219, 26.0),
    "loot_slot_rest": (WIN2, (168.5, 357.0), 168, 124, 37.0),
    "loot_slot_lit": (WIN2, (376.0, 357.0), 168, 124, 37.0),
}
# name: (master, its box in master px (soft edge and all), its drawn depth in units, its two ends in master px) --
# a long piece cut in three: its ends whole, its middle the client's to draw out
BANDS = {
    "loot_you": (PARTS1, (113, 911, 1427, 1001), 24.0, (200, 200)),
    "loot_rule": (WIN2, (123, 969, 1414, 990), 5.0, (120, 120)),
    "loot_light": (WIN2, (104, 827, 1432, 884), 30.0, (220, 220)),
}
BAND_LONG = 900
PARTS_SHEET = (1024, 512)
# shares of a piece's square: the item ring's dark inside, a medallion's circle, a button's ring, the close button's
# ring, the slot's well
SHARES = {"medal": 214 / 336.0, "bag": 272 / 290.0, "button": BTN_RING / float(BTN_SIDE), "close": 219 / 236.0,
          "slot": 124 / 168.0}


def tga(a):
    buf = io.BytesIO()
    Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8), "RGBA").save(buf, format="TGA")
    return buf.getvalue()


def padded(a):
    return np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")


def frame(key):
    """(the frame's file, its numbers as Kit.BookHud's sheet reads them: file px)"""
    d = FRAMES[key]
    m = gilded(os.path.join(PROD, d["master"] + ".png"))
    cx0, cy0, cx1, cy1 = d["crop"]
    unit = d["wide"] / (d["box"][2] - d["box"][0])      # units a master px
    k = STORE * unit                                    # stored px a master px
    W, H = d["file"]
    out = np.zeros((H, W, 4), np.float32)
    whole = m[cy0:cy1, cx0:cx1]
    w, h = round((cx1 - cx0) * k), round((cy1 - cy0) * k)
    assert w <= W, "the %s frame is wider than its file" % key
    out[:h, :w] = resize(whole, w, h)
    foot = m[d["foot"] - d["fade"]:cy1, cx0:cx1].copy()
    n = d["fade"]
    foot[:n, :, 3] *= ((np.arange(n, dtype=np.float32) + 0.5) / n)[:, None]
    fh = round(foot.shape[0] * k)
    at = h + GAP
    assert at + fh <= H, "the %s frame's foot does not fit under the painting" % key
    out[at:at + fh, :w] = resize(foot, w, fh)
    out = bleed(out)

    def X(v):
        return r4((v - cx0) * k)

    def Y(v):
        return r4((v - cy0) * k)

    rx, ry, rin, rout = d["ring"]
    sx, sy, sin_, sout = d["seat"]
    bx0, by0, bx1, by1 = d["box"]
    px0, py0, px1, py1 = d["page"]
    data = {
        "file": d["name"], "size": d["file"], "row0": 0, "unit": r4(1 / STORE),
        "box": (X(bx0), Y(by0), X(bx1), Y(by1)),
        "line": Y(d["line"]), "mid": Y(d["mid"]), "foot": Y(d["foot"]), "fade": r4(d["fade"] * k),
        "foot_at": at, "foot_rows": fh,
        # in units, from the box's left and top: the banner's cloth (its upper and lower row), the medallion ring and
        # the close seat (the middle, the radius of the dark inside and of the brass), the page (left, top, in from
        # the box's right, and its lower end over the box's foot)
        "banner": (r4((d["banner"][0] - by0) * unit), r4((d["banner"][1] - by0) * unit)),
        "ring": (r4((rx - bx0) * unit), r4((ry - by0) * unit), r4(rin * unit), r4(rout * unit)),
        "seat": (r4((sx - bx0) * unit), r4((sy - by0) * unit), r4(sin_ * unit), r4(sout * unit)),
        "page": (r4((px0 - bx0) * unit), r4((py0 - by0) * unit), r4((bx1 - px1) * unit), r4((by1 - py1) * unit)),
        "wide": d["wide"],
    }
    return out, data


def square(m, mid, side):
    x0, y0 = int(round(mid[0] - side / 2.0)), int(round(mid[1] - side / 2.0))
    assert x0 >= 0 and y0 >= 0 and x0 + side <= m.shape[1], "a square runs off its master"
    a = np.zeros((side, side, 4), np.float32)
    part = m[max(y0, 0):y0 + side, x0:x0 + side]
    a[:part.shape[0]] = part       # (a piece whose light touches the master's edge: the rest stays clear)
    return a


def pack(P, size):
    """the parts on shelves, the tallest first; -> the sheet and each part's box"""
    W, H = size
    atlas = np.zeros((H, W, 4), np.float32)
    boxes = {}
    x = y = shelf = 0
    for nm in sorted(P, key=lambda n: (-P[n].shape[0], n)):
        a = P[nm]
        h, w = a.shape[:2]
        if x + w + 2 * PAD > W:
            x, y, shelf = 0, y + shelf, 0
        assert y + h + 2 * PAD <= H, "the parts do not fit their sheet (at %s)" % nm
        atlas[y:y + h + 2 * PAD, x:x + w + 2 * PAD] = padded(a)
        boxes[nm] = (x + PAD, y + PAD, x + PAD + w, y + PAD + h)
        x += w + 2 * PAD
        shelf = max(shelf, h + 2 * PAD)
    return atlas, boxes


def parts():
    """(the parts' sheet, the pieces as Kit.BookHud reads them: x0, y0, x1, y1 in the sheet, the drawn size in
    units, the two ends in sheet px)"""
    masters = {}

    def M(name):
        if name not in masters:
            masters[name] = gilded(os.path.join(PROD, name + ".png"))
        return masters[name]

    P, meta = {}, {}
    squares = dict(SQUARES)
    for r, kind in enumerate(("need", "greed", "pass")):
        for c, state in enumerate(("rest", "lit", "pressed", "off")):
            squares["loot_%s_%s" % (kind, state)] = (BUTTONS, (BTN_X[c], BTN_Y[r]), BTN_SIDE, BTN_RING, BTN_UNITS)
    for name, (master, mid, side, measured, units) in squares.items():
        drawn = units * side / float(measured)          # the square's drawn side
        px = max(int(round(drawn * PARTS_STORE)), 2)
        P[name] = bleed(resize(square(M(master), mid, side), px, px))
        meta[name] = (drawn, drawn, 0, 0)
    for name, (master, (x0, y0, x1, y1), depth, ends) in BANDS.items():
        a = M(master)[y0:y1, x0:x1]
        # (a soft band as long as BAND_LONG px at the most: its depth stored with it, so its ends keep their shape)
        k = min(depth * PARTS_STORE / (y1 - y0), BAND_LONG / float(x1 - x0))
        w, h = max(int(round((x1 - x0) * k)), 2), max(int(round((y1 - y0) * k)), 2)
        P[name] = bleed(resize(a, w, h))
        meta[name] = (depth * (x1 - x0) / float(y1 - y0), depth, int(round(ends[0] * k)), int(round(ends[1] * k)))
    atlas, boxes = pack(P, PARTS_SHEET)
    pieces = {}
    for name, (bx0, by0, bx1, by1) in boxes.items():
        dw, dh, ea, eb = meta[name]
        pieces[name] = (bx0, by0, bx1, by1, r4(dw), r4(dh), ea, eb)
    return atlas, pieces


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the loot window's and the Loot Rolls window's art and numbers (2.1.117: ChatGPT's paintings,
-- used as made). Made by Tools/make_book_loot.py (docs/plans/loot-book.md, docs/plans/design-overhaul.md): do not
-- edit by hand, run the tool again.
--   frames.window (the game's loot window), frames.rolls (MelloUI's Loot Rolls window): a painting as Kit.BookHud's
--     sheet lays it (BH.Sheet's `data`: size, box, row0, line, mid, foot, fade, foot_at, foot_rows -- px of its file,
--     Media/Loot/<file>.tga), and in UI units from the box's left and top at `wide` units across the box: banner
--     (the cloth's upper and lower row), ring and seat (the medallion ring's and the close seat's middle, the radius
--     of the dark inside and of the brass), page (the parchment's left and top, its right in from the box's right,
--     its lower end over the box's foot).
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth, the two ends kept whole where the piece is cut in three (px of the file).
--   share: of a round or square piece's own side -- the item ring's dark inside (medal), a medallion's circle (bag),
--     a roll button's ring (button), the close button's ring (close), the item slot's well (slot).
--------------------------------------------------------------------------------
local _, ns = ...
ns.LootBookData = """


def build():
    files, log = {}, []
    data = {"frames": {}, "sheet": PARTS_SHEET, "share": {k: r4(v) for k, v in SHARES.items()}}
    for key in FRAMES:
        atlas, d = frame(key)
        files[os.path.join(OUT_DIR, d["file"] + ".tga")] = tga(atlas)
        data["frames"][key] = d
        log.append("%s: %s, %d x %d px of %d x %d, foot at row %d (%d rows)" % (
            key, FRAMES[key]["master"], round(d["box"][2] - d["box"][0]), round(d["box"][3] - d["box"][1]),
            d["size"][0], d["size"][1], d["foot_at"], d["foot_rows"]))
    atlas, pieces = parts()
    files[os.path.join(OUT_DIR, "parts.tga")] = tga(atlas)
    data["parts"] = pieces
    used = max(b[3] for b in pieces.values())
    log.append("parts: %d pieces, %d of %d rows used" % (len(pieces), used, PARTS_SHEET[1]))
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    return files, log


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
    for path, data in sorted(files.items()):
        old = None
        if os.path.exists(path):
            with open(path, "rb") as f:
                old = f.read()
        if old != data:
            stale.append(path)
            if not check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "wb") as f:
                    f.write(data)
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
