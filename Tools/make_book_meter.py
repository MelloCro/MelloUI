"""
The damage meter's art in Oldschool's Book look (2.1.117, the design overhaul: docs/plans/hud-meter-threat.md,
docs/plans/design-overhaul.md): the game's meter window (Blizzard_DamageMeter's session windows) on ChatGPT's
paintings, used as made. Nothing is drawn here: every piece is cut out of a master
(BuildData/masters/gilded_chronicle/production), brought to the size it has in the game and packed.

  - frame.tga, body.tga: the meter's frame (the order MTR1: the concept sheet 5's "Damage" panel, emptied) as
    Kit.BookHud's sheet lays a painting at one density (BH.Sheet with `cols`): the left column and the right column
    (the band's bracket, the settings seat, the corner caps) whole, the even middle between them cut short or turned
    over and back for the window's width, the painting from its top down as far as the window goes and its own foot
    over the end; the right column stored a second time beside the painting, its first px fading in. The painting is
    split in two files of one layout: frame.tga the rails, the caps, the band and its line (the stone inside the
    rails taken out), body.tga that stone alone -- the game's Background Transparency is the body's alpha.
  - fill.tga: a row's fill (MTR2's neutral grey bar, its left end round): the status bar's texture, the game's class
    colour over it.
  - parts.tga: MTR2's row trough, the settings button, the minimize button's minus and plus, the session plate, each
    at rest, lit and pressed; MTR3's type icons.
  - Media/MeterBook.lua: their numbers (ns.MeterBookData).

    python Tools/make_book_meter.py             write them (MelloUI_Oldschool/Media/Meter/, Media/MeterBook.lua)
    python Tools/make_book_meter.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np

from make_book_backpack import bleed, resize
from make_book_chat import gilded
from make_book_loot import pack, square, tga
from make_book_tooltip import lua, r4
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Meter")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "MeterBook.lua")
STORE = 1.5                # a frame's stored px a unit (the user, 2026-12-07: "ingame when its sized down looks way
#                            too sharp")
PARTS_STORE = 2.0          # stored px a unit of a part's drawn size
GAP = 8                    # file px between the painting and its foot, and between it and the right column's copy
COL_FADE = 8               # master px over which the right column's copy fades in (ChatGPT's ruling: at most 8
#                            painted px for a join)
CAP_ROOM = 6               # master px round a brass cap that stays with the frame (its dark edge and shadow)

# ------------------------------------------------------------------------------------------------------- the frame
# Master px. box: the rails' outer edges (left, top, one past the right and the bottom); crop: the painting with what
# stands out past the rails (the caps, the shadow); band: the stone band's first and last row (the header's controls
# stand on it); line: the band's lower line's end (what a meter folded to its header shows: the painting down to here);
# mid: from here to the foot the body is even down its length; foot: the foot's first row, `fade` rows before it
# fading in; cols: the left column's end and the right column's start (between them the painting is even across);
# seat: the settings seat's middle, the radius of its dark inside and of its brass; bracket: the band's bracket at its
# right end (its first px: the band's stone ends there); page: the stone inside the rails under the band (left, top,
# one past the right and the bottom: body.tga's); caps: the corners whose brass caps reach into the page (x0, y0, x1,
# y1); under: the band's line's first row under the settings seat's ring (the breakdown window's painting starts
# there: the line its top edge, no band); ppu: master px a unit (the band's stone 120 px for the header's 32 units with its line under
# it).
FRAME = {"master": "meter_frame_empty_take1", "box": (36, 39, 1498, 975), "crop": (29, 31, 1507, 982),
         "band": (76, 196), "line": 217, "mid": 300, "foot": 840, "fade": 40, "cols": (200, 1240),
         "seat": (1366.0, 131.0, 54.0, 63.0), "bracket": 1257, "page": (78, 217, 1458, 933),
         "caps": ((29, 850, 170, 982), (1366, 850, 1507, 982)), "under": 200, "ppu": 4.75, "file": (1024, 512)}

# ------------------------------------------------------------------------------------------------------- the fill
# (2026-12-09, the order MTR4; the brain's (a) by the rule "painted art is changed by ChatGPT, never by my scripts")
# MTR2's fill was mid grey (luminance 0.45): the class colour, multiplied by the vertex colour, came out pale. MTR4 is
# the same fill painted again as a tint map, near white under the same gloss (0.84): the colour reaches the bar.
FILL = {"master": "meter_fill_tint_take1", "box": (43, 279, 2129, 442), "file": (1024, 64)}

# ------------------------------------------------------------------------------------------------------- the parts
# name: (master, the square's middle in master px, the square's side in master px, what is measured (master px) and
# its drawn size in units) -- a round piece whole in its square, its soft edge and its light with it.
PARTS = "meter_parts_take1"
ICONS = "meter_icons_take2"   # (MTR3 again in the concept's steel and gold: take 1 was in the icons' own colours)
GEAR_UNITS = 2 * 63.0 / 4.75          # the settings button's brass ring: the seat's own
SQUARES = {
    "meter_gear_rest": (PARTS, (195.5, 582.5), 300, 287, GEAR_UNITS),
    "meter_gear_lit": (PARTS, (504.0, 581.5), 300, 287, GEAR_UNITS),
    "meter_gear_pressed": (PARTS, (809.0, 582.0), 300, 287, GEAR_UNITS),
    # the minimize button (its ring 144 px across): minus while the window is open, plus while it is folded
    "meter_minus_rest": (PARTS, (1088.5, 499.5), 160, 144, 18.0),
    "meter_minus_lit": (PARTS, (1250.0, 500.0), 160, 144, 18.0),
    "meter_minus_pressed": (PARTS, (1411.5, 499.5), 160, 144, 18.0),
    "meter_plus_rest": (PARTS, (1088.5, 663.5), 160, 144, 18.0),
    "meter_plus_lit": (PARTS, (1250.0, 663.5), 160, 144, 18.0),
    "meter_plus_pressed": (PARTS, (1411.5, 663.5), 160, 144, 18.0),
}
# the type icons: each in a square of ICON_SIDE master px on its own middle, the biggest of them ICON_MEASURED px
# across drawn ICON_UNITS wide (the concept's crossed swords beside the title)
ICON_SIDE, ICON_MEASURED, ICON_UNITS = 400, 340, 24.0
ICON_MIDS = {
    "damage": (232.5, 219.0), "healing": (633.5, 220.0), "absorbs": (1026.5, 217.0),
    "interrupts": (228.5, 616.5), "dispels": (623.5, 614.5), "taken": (1026.0, 616.5),
    "avoidable": (222.5, 1010.5), "deaths": (625.0, 1007.5), "enemy": (1024.0, 1010.5),
}
# name: (master, its box in master px (soft edge and all), its drawn depth in units, its two ends in master px) --
# a long piece cut in three: its ends whole, its middle the client's to draw out
BANDS = {
    "meter_trough": (PARTS, (48, 99, 1488, 217), 27.0, (40, 40)),
    "meter_plate_rest": (PARTS, (47, 806, 500, 930), 20.0, (40, 40)),
    "meter_plate_lit": (PARTS, (541, 806, 995, 930), 20.0, (40, 40)),
    "meter_plate_pressed": (PARTS, (1036, 806, 1489, 930), 20.0, (40, 40)),
}
BAND_LONG = 700
PARTS_SHEET = (1024, 256)
# shares of a piece's square: the settings button's ring, the minimize button's ring, an icon's biggest
SHARES = {"gear": 287 / 300.0, "minimize": 144 / 160.0, "icon": ICON_MEASURED / float(ICON_SIDE)}


def page_mask(m):
    """1 where the painting is the body's stone (body.tga's), 0 where it is the frame's (frame.tga's)"""
    from scipy import ndimage
    d = FRAME
    mask = np.zeros(m.shape[:2], np.float32)
    px0, py0, px1, py1 = d["page"]
    mask[py0:py1, px0:px1] = 1
    for x0, y0, x1, y1 in d["caps"]:
        part = m[y0:y1, x0:x1]
        r, g, b, a = part[..., 0], part[..., 1], part[..., 2], part[..., 3]
        brass = (a > 16) & (r > 110) & (r - b > 55) & (g > 60)
        brass = ndimage.binary_dilation(brass, iterations=CAP_ROOM)
        mask[y0:y1, x0:x1][brass] = 0
    return mask


def frame():
    """(frame.tga, body.tga, their numbers as Kit.BookHud's sheet reads them: file px; and in units)"""
    d = FRAME
    m = gilded(os.path.join(PROD, d["master"] + ".png"))
    mask = page_mask(m)
    unit = 1 / d["ppu"]                                 # units a master px
    k = STORE * unit                                    # stored px a master px
    cx0, cy0, cx1, cy1 = d["crop"]
    W, H = d["file"]
    w, h = round((cx1 - cx0) * k), round((cy1 - cy0) * k)
    assert w <= W, "the frame is wider than its file"
    c0, c1 = int(round((d["cols"][0] - cx0) * k)), int(round((d["cols"][1] - cx0) * k))
    cf = max(int(round(COL_FADE * k)), 1)
    x0 = w + GAP
    cw = w - c1 + cf
    assert x0 + cw <= W, "the frame's right column does not fit beside the painting"

    def lay(src):
        out = np.zeros((H, W, 4), np.float32)
        out[:h, :w] = resize(src[cy0:cy1, cx0:cx1], w, h)
        foot = src[d["foot"] - d["fade"]:cy1, cx0:cx1].copy()
        n = d["fade"]
        foot[:n, :, 3] *= ((np.arange(n, dtype=np.float32) + 0.5) / n)[:, None]
        fh = round(foot.shape[0] * k)
        at = h + GAP
        assert at + fh <= H, "the frame's foot does not fit under the painting"
        out[at:at + fh, :w] = resize(foot, w, fh)
        # the right column again beside the painting (its rows and its foot's), its first COL_FADE px fading in
        right = out[:, c1 - cf:w].copy()
        right[:, :cf, 3] *= ((np.arange(cf, dtype=np.float32) + 0.5) / cf)[None, :]
        out[:, x0:x0 + cw] = right
        return bleed(out), at, fh

    framed = m.copy()
    framed[..., 3] *= 1 - mask
    body = m.copy()
    body[..., 3] *= mask
    fa, at, fh = lay(framed)
    ba, _, _ = lay(body)

    def Y(v):
        return r4((v - cy0) * k)

    def X(v):
        return r4((v - cx0) * k)

    bx0, by0, bx1, by1 = d["box"]
    sx, sy, sin_, sout = d["seat"]
    px0, py0, px1, py1 = d["page"]
    data = {
        "file": "frame", "body": "body", "size": d["file"], "row0": 0, "unit": r4(1 / STORE),
        "box": (X(bx0), Y(by0), X(bx1), Y(by1)),
        "line": Y(d["line"]), "mid": Y(d["mid"]), "foot": Y(d["foot"]), "fade": r4(d["fade"] * k),
        "foot_at": at, "foot_rows": fh, "under": Y(d["under"]),
        # across, file px: the left column's end, the right column's start, the painting's width, the right
        # column's copy's first px, its fading px
        "cols": (c0, c1, w, x0, cf),
        # in units, from the box's left and top (the right column's: from the box's right): the band's stone (its
        # first and last row), the settings seat (its middle IN from the box's right, under the top; the radius of
        # its dark inside and of its brass), the band's bracket (in from the box's right: the stone ends there), the
        # page (left, top, in from the box's right, its lower end over the box's foot)
        "band": (r4((d["band"][0] - by0) * unit), r4((d["band"][1] - by0) * unit)),
        "seat": (r4((bx1 - sx) * unit), r4((sy - by0) * unit), r4(sin_ * unit), r4(sout * unit)),
        "bracket": r4((bx1 - d["bracket"]) * unit),
        "page": (r4((px0 - bx0) * unit), r4((py0 - by0) * unit), r4((bx1 - px1) * unit), r4((by1 - py1) * unit)),
        "wide": r4((bx1 - bx0) * unit),
    }
    return fa, ba, data


def fill():
    d = FILL
    m = gilded(os.path.join(PROD, d["master"] + ".png"))
    x0, y0, x1, y1 = d["box"]
    W, H = d["file"]
    return bleed(resize(m[y0:y1, x0:x1], W, H)), {"file": "fill", "size": d["file"]}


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
    for name, mid in ICON_MIDS.items():
        squares["meter_icon_" + name] = (ICONS, mid, ICON_SIDE, ICON_MEASURED, ICON_UNITS)
    for name, (master, mid, side, measured, units) in squares.items():
        drawn = units * side / float(measured)          # the square's drawn side
        px = max(int(round(drawn * PARTS_STORE)), 2)
        P[name] = bleed(resize(square(M(master), mid, side), px, px))
        meta[name] = (drawn, drawn, 0, 0)
    for name, (master, (x0, y0, x1, y1), depth, ends) in BANDS.items():
        a = M(master)[y0:y1, x0:x1]
        # (a band as long as BAND_LONG px at the most: its depth stored with it, so its ends keep their shape)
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
-- MelloUI Oldschool - the damage meter's art and numbers in the Book look (2.1.117: ChatGPT's paintings, used as
-- made). Made by Tools/make_book_meter.py (docs/plans/hud-meter-threat.md, docs/plans/design-overhaul.md): do not
-- edit by hand, run the tool again.
--   frame: the meter window's painting as Kit.BookHud's sheet lays it at one density (BH.Sheet's `data`: size, box,
--     row0, line, mid, foot, fade, foot_at, foot_rows, unit, cols -- px of its files, Media/Meter/<file>.tga: `file`
--     the rails, caps and band, `body` the stone inside the rails; `under`: the band's lower rail's first row, where
--     the breakdown window's painting starts), and in UI units from the box's left and top:
--     band (the band's stone, its first and last row), seat (the settings seat's middle IN from the box's right and
--     under its top, the radius of its dark inside and of its brass), bracket (the band's end, in from the box's
--     right), page (the body's stone: left, top, in from the box's right, its lower end over the box's foot), wide
--     (the box's width).
--   fill: a row's fill (Media/Meter/fill.tga, the status bar's texture).
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth, the two ends kept whole where the piece is cut in three (px of the file).
--   share: of a round piece's own side -- the settings button's ring (gear), the minimize button's (minimize), the
--     biggest type icon (icon).
--------------------------------------------------------------------------------
local _, ns = ...
ns.MeterBookData = """


def build():
    files, log = {}, []
    fa, ba, d = frame()
    files[os.path.join(OUT_DIR, "frame.tga")] = tga(fa)
    files[os.path.join(OUT_DIR, "body.tga")] = tga(ba)
    log.append("frame: %s, %d x %d px of %d x %d, foot at row %d (%d rows), the right column's copy at %d" % (
        FRAME["master"], round(d["box"][2] - d["box"][0]), round(d["box"][3] - d["box"][1]), d["size"][0],
        d["size"][1], d["foot_at"], d["foot_rows"], d["cols"][3]))
    fl, fd = fill()
    files[os.path.join(OUT_DIR, "fill.tga")] = tga(fl)
    atlas, pieces = parts()
    files[os.path.join(OUT_DIR, "parts.tga")] = tga(atlas)
    used = max(b[3] for b in pieces.values())
    log.append("parts: %d pieces, %d of %d rows used" % (len(pieces), used, PARTS_SHEET[1]))
    data = {"frame": d, "fill": fd, "sheet": PARTS_SHEET, "parts": pieces,
            "share": {k: r4(v) for k, v in SHARES.items()}}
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
