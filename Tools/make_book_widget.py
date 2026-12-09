"""
The widget column's rows in Oldschool's Book look (2.1.117, the design overhaul: docs/plans/hud-meter-threat.md,
docs/plans/design-overhaul.md; the user, 2026-12-08, of the concept WGT0: "1. Yey"): Core/Reminders.lua's rows on
ChatGPT's paintings, used as made. Nothing is drawn here: every piece is cut out of a master
(BuildData/masters/gilded_chronicle/production), brought to the size it has in the game and packed.

  - frame.tga: a row's frame (the order WGT1: the concept's row emptied -- the iron rail, the brass caps at its right
    end, the dark stone) as Kit.BookHud's sheet lays a painting at one density (BH.Sheet with `cols`): its left end
    (under the portrait's ring) and its right column (the caps) whole, the even middle between them cut short or
    turned over and back for the row's width, the painting from its top down as far as the row goes and its own foot
    over the end; the right column stored a second time beside the painting, its first px fading in.
  - parts.tga: WGT2's pieces -- the portrait ring (a hollow ring drawn over the face: Kit:BookCoin's `whole` with
    `over`, its square the Book's button_out of the ring more a side), the count badge, the rare star in silver and
    gold, the title plate (cut in three: its square left end and its angled right end whole), the round answer coins
    (green, red and stone, each at rest, lit and pressed); WGT3's glyphs (BH.Icon's icon_w_<name>, each twice: for a
    medallion and for a small coin); WGT4's emblems (a row whose subject is no unit: its kind's emblem in the ring);
    WGT6's (the brain, 2026-12-09, by WGT0: "order the full-length painted bar ... and the bolder title plate"): the
    bar's trough, its glossy red and gold fills (each cut in three: its round ends whole, laid over the bar's own
    fill so the end stays round at any value), the bolder title plate (in place of WGT2's thin one) and the slim
    plate of the "+N more" row (w_fold).
  - Media/WidgetBook.lua: their numbers (ns.WidgetBookData).

    python Tools/make_book_widget.py             write them (MelloUI_Oldschool/Media/Widget/, Media/WidgetBook.lua)
    python Tools/make_book_widget.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np

from make_book_backpack import bleed, resize
from make_book_chat import gilded
from make_book_hud import icon_set
from make_book_loot import pack, square, tga
from make_book_tooltip import lua, r4
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Widget")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "WidgetBook.lua")
STORE = 1.5                # a frame's stored px a unit (the meter's: the user, 2026-12-07, of a sharper store: "ingame
#                            when its sized down looks way too sharp")
PARTS_STORE = 2.0          # stored px a unit of a part's drawn size
GAP = 8                    # file px between the painting and its foot, and between it and the right column's copy
COL_FADE = 8               # master px over which the right column's copy fades in (ChatGPT's ruling: at most 8
#                            painted px for a join)

# ------------------------------------------------------------------------------------------------------- the frame
# Master px. box: the rails' outer edges (left, top, one past the right and the bottom); crop: the painting with what
# stands out past the rails (the caps, the shadow); line: a row never stands as its band alone (the first rows of the
# rail: the sheet's band-alone case never comes); mid: from here to the foot the stone is even down its length;
# foot: the foot's first row (the lower rails and the lower caps), `fade` rows before it fading in; cols: the left
# end's last px and the right column's first (between them the painting is even across); height: the units the
# rails' box takes in a row of the column's standard height (Kit.BookWidget's FRAME_TOP and FRAME_FOOT under and over
# it: the painting's density, ppu, follows from it).
FRAME = {"master": "widget_frame_empty_take1", "box": (35, 369, 1497, 653), "crop": (29, 362, 1504, 660),
         "line": 380, "mid": 480, "foot": 538, "fade": 20, "cols": (140, 1360), "height": 60.0, "file": (1024, 256)}
# (mid and foot inside the right column's plain rail, between the upper cap's band (to row 470) and the lower one's
# (from 546): a row taller than the standard repeats rail and stone only -- at 430..600 it took cap pieces with it,
# a broken right edge on the Whisper row; the foot then is the painting's whole lower part, so the file is 256 deep)

# ------------------------------------------------------------------------------------------------------- the parts
PARTS = "widget_parts_take1"
PARTS2 = "widget_parts_take2"   # WGT6 (2026-12-09): the trough, the fills, the bolder plate, the fold's plate
GLYPHS = "widget_glyphs_take1"
EMBLEMS = "widget_emblems_take1"
BUTTON_OUT = 0.05          # the Book's button_out (Media/HudBook.lua's frame.button_out: Kit:BookCoin's square round
#                            a whole button's ring)
# the portrait ring: its middle, its width (master px, the rivets' heads past it left out) and its opening's
RING = {"mid": (242.0, 223.0), "outer": 372.0, "inner": 298.0, "units": 66.0}
# name: (master, the square's middle in master px, the square's side in master px, what is measured (master px) and
# its drawn size in units) -- a round piece whole in its square, its soft edge and its light with it.
SQUARES = {
    "w_badge": (PARTS, (976.5, 225.5), 172, 153, 22.0),
    "w_star_silver": (PARTS, (1194.5, 220.0), 186, 167, 20.0),
    "w_star_gold": (PARTS, (1406.0, 219.5), 186, 166, 20.0),
}
# the answer coins (their brass rings 158 master px across, side by side: each square holds its own coin alone)
COIN_MIDS = {
    "w_yes": ((109.0, 848.0), (268.5, 848.5), (428.0, 848.5)),
    "w_no": ((615.0, 848.5), (774.0, 849.0), (933.5, 848.5)),
    "w_coin": ((1109.5, 848.5), (1270.0, 848.5), (1430.0, 848.5)),
}
COIN_SIDE, COIN_MEASURED, COIN_UNITS = 160, 158, 26.0
# the bands cut in three: (master, its box in master px (soft edge and all), its drawn depth in units, its two ends in
# master px, kept whole): the title plate (WGT6's bolder one: its square left end with the rim, its angled right end;
# WGT2's thin one was (PARTS, (170, 462, 1384, 680), 20.0, (34, 96))); the bar's trough (its chamfered ends, its
# opening ~0.69 of its depth); its red and gold fills (their round ends); the fold row's slim plate. The depths are
# Kit.BookWidget's (WidgetRowPainted.lua's PLATE_H, TROUGH, BAR_H, FOLD_H).
BANDS = {
    "w_plate": (PARTS2, (70, 953, 952, 1197), 20.0, (43, 103)),
    "w_trough": (PARTS2, (37, 185, 986, 325), 13.0, (44, 44)),
    "w_fill_red": (PARTS2, (36, 463, 987, 573), 8.5, (38, 38)),
    "w_fill_gold": (PARTS2, (36, 702, 987, 812), 8.5, (38, 38)),
    "w_fold": (PARTS2, (145, 1315, 880, 1412), 22.0, (23, 48)),
}
BAND_LONG = 520
# the glyphs (WGT3, a 4 x 3 grid, row by row; reply: the quill)
GLYPH_NAMES = ("w_pause", "w_play", "w_skip", "w_stop",
               "w_list", "w_padlock", "w_padlockOpen", "w_check",
               "w_cross", "w_way", "w_reply")
# the emblems (WGT4, a 3 x 3 grid, row by row): each disc cut to its round, stored EMBLEM_PX across
EMBLEM_NAMES = ("corpse", "timed", "summon",
                "resurrect", "ready", "whisper",
                "auction", "fight", "threat")
EMBLEM_GRID = (3, 3)
EMBLEM_PX = 112
PARTS_SHEET = (1024, 512)

# -------------------------------------------------------------------------------------------------------- the type
# Where the texts stand as the concept WGT0 draws them, measured off its painting: its ring CONCEPT_RING master px for
# the ring's RING["units"] (the scale of WidgetRowPainted.lua's other numbers). Their SIZES are the column's own (the
# brain, 2026-12-09: "text stays at today's size (readability first)"); the title's SEAT is the painting's: its
# capitals in the middle of the plate's inner face, as WGT0's sit (the brain: "Centre it on the plate's inner face,
# measured from the sheet") -- the face of the plate the game draws (w_plate), its dark stone between the rails (the
# upper rail's bronze under its gold is rail). Each box holds one capital or figure of a text (no accent, no
# descender): the rows of its ink are its capitals. title: the kind on the plate (T of Threat, S of Summons); value: a
# value on the title's line (7 of 78%, 0 of 0:42). drop: (the value's box, the title's box) in one row, a title-line
# value's cap top under the title's.
CONCEPT = os.path.join(MASTERS, "gilded_chronicle", "sheets", "widget_rows_concept_take1.png")
CONCEPT_RING = 295.0
CAPS = {
    "title": ((400, 92, 432, 158), (392, 425, 425, 485)),
    "value": ((880, 115, 915, 178), (880, 445, 915, 505)),
}
# the plate's face: its dark rows (every channel under FACE_DARK) in columns FACE_COLS of w_plate's box's width
FACE_DARK = 110
FACE_COLS = (0.2, 0.3, 0.4, 0.5, 0.6, 0.7)
# tips: (the title's whole word, the plate's rows) -- the room from the word's last ink to the plate's tip (the brass's
# last px a few rows round the plate's middle)
TIPS = (((390, 100, 600, 145), (60, 200)), ((385, 430, 660, 470), (400, 520)))
DROPS = ((CAPS["value"][0], CAPS["title"][0]), (CAPS["value"][1], CAPS["title"][1]))
# the face the numbers are for: the title's, WGT0's serif (2026-12-09, the brain's Q2: the Design Standard's
# DialogueSpeaker, Alegreya Bold; WidgetRowPainted.lua's D.Serif), of the size it is drawn at (the dress places the
# title for the size Modules/Fonts.lua draws that face at: D.Place; a face the player picked keeps its own, these
# numbers then near). The client sets a line by the face's ascent
# and descent (a size is the two together; DESIGN-STANDARD.md 1.5: Noto Sans' baseline 0.785 of the size under the
# string's top, measured in the client): a capital is the face's cap height over its ascent and descent of the size,
# its top its ascent less its cap height under the string's top.
FACE = os.path.join(ADDON, "Media", "Fonts", "Alegreya", "Alegreya-Bold.ttf")


def ink_rows(a, box):
    """the first and the last row of a box's cream ink (two px or more in a row), master px"""
    x0, y0, x1, y1 = box
    p = a[y0:y1, x0:x1]
    r, g, b = p[..., 0], p[..., 1], p[..., 2]
    m = (r > 185) & (g > 165) & (b > 105) & ((r - b) < 120)
    rows = np.where(m.sum(axis=1) >= 2)[0]
    if not len(rows):
        raise SystemExit("no ink in the concept's box %r" % (box,))
    return y0 + int(rows[0]), y0 + int(rows[-1]) + 1


def inner_face(a, x, span):
    """a plate's inner face down one column, master px: its longest run of dark rows (the stone between the rails)"""
    dark = list(a[span[0]:span[1], x].max(axis=1) < FACE_DARK) + [False]
    best, start = (0, 0), None
    for i, on in enumerate(dark):
        if on and start is None:
            start = i
        elif not on and start is not None:
            if i - start > best[1] - best[0]:
                best = (start, i)
            start = None
    if best[1] - best[0] < 4:
        raise SystemExit("no plate face in column %d" % x)
    return span[0] + best[0], span[0] + best[1]


def brass_rows(a, x, span):
    """the first and the last brass row of a plate's rim down one column, master px"""
    col = a[span[0]:span[1], x]
    r, g, b = col[:, 0], col[:, 1], col[:, 2]
    rows = np.where((r > 150) & (g > 95) & (b < 110) & ((r - b) > 70))[0]
    if not len(rows):
        raise SystemExit("no plate rim in the concept's column %d" % x)
    return span[0] + int(rows[0]), span[0] + int(rows[-1]) + 1


def type_numbers():
    """the texts' cap heights and places in units, and the face's numbers (of its size)"""
    from PIL import Image, ImageFont
    a = np.asarray(Image.open(CONCEPT).convert("RGB")).astype(int)
    unit = CONCEPT_RING / RING["units"]
    out = {}
    # the drawn plate's inner face (w_plate: its middle under the plate's top, units of its drawn depth; the median of
    # its columns): where the title's capitals are centred
    master, (x0, y0, x1, y1), depth, _ = BANDS["w_plate"]
    pa = gilded(os.path.join(PROD, master + ".png"))[..., :3].astype(int)
    faces = sorted(inner_face(pa, int(x0 + f * (x1 - x0)), (y0, y1)) for f in FACE_COLS)
    f0 = float(np.median([f[0] for f in faces]))
    f1 = float(np.median([f[1] for f in faces]))
    out["face"] = r4(((f0 + f1) / 2.0 - y0) * depth / float(y1 - y0))
    tips = []
    for (x0, y0, x1, y1), span in TIPS:
        p = a[y0:y1, x0:x1]
        r, g, b = p[..., 0], p[..., 1], p[..., 2]
        cols = np.where(((r > 185) & (g > 165) & (b > 105) & ((r - b) < 120)).sum(axis=0) >= 1)[0]
        end = x0 + int(cols[-1]) + 1
        p0, p1 = brass_rows(a, end + 20, span)
        mid = (p0 + p1) // 2
        band = a[mid - 12:mid + 13, end:end + 150]
        r, g, b = band[..., 0], band[..., 1], band[..., 2]
        xs = np.where(((r > 150) & (g > 95) & (b < 110) & ((r - b) > 70)).any(axis=0))[0]
        tips.append(int(xs[-1]) + 1)
    out["tip"] = r4(sum(tips) / float(len(tips)) / unit)
    drops = [ink_rows(a, v)[0] - ink_rows(a, t)[0] for v, t in DROPS]
    out["drop"] = r4(sum(drops) / float(len(drops)) / unit)
    f = ImageFont.truetype(FACE, 1000)
    ascent, descent = f.getmetrics()
    box = f.getbbox("H")
    cap = box[3] - box[1]
    out["cap"] = r4(cap / float(ascent + descent))
    out["top"] = r4((ascent - cap) / float(ascent + descent))
    return out


def frame():
    """(frame.tga, its numbers as Kit.BookHud's sheet reads them: file px; and in units)"""
    d = FRAME
    m = gilded(os.path.join(PROD, d["master"] + ".png"))
    bx0, by0, bx1, by1 = d["box"]
    ppu = (by1 - by0) / d["height"]                     # master px a unit
    k = STORE / ppu                                     # stored px a master px
    cx0, cy0, cx1, cy1 = d["crop"]
    W, H = d["file"]
    w, h = round((cx1 - cx0) * k), round((cy1 - cy0) * k)
    assert w <= W, "the frame is wider than its file"
    c0, c1 = int(round((d["cols"][0] - cx0) * k)), int(round((d["cols"][1] - cx0) * k))
    cf = max(int(round(COL_FADE * k)), 1)
    x0 = w + GAP
    cw = w - c1 + cf
    assert x0 + cw <= W, "the frame's right column does not fit beside the painting"
    out = np.zeros((H, W, 4), np.float32)
    out[:h, :w] = resize(m[cy0:cy1, cx0:cx1], w, h)
    foot = m[d["foot"] - d["fade"]:cy1, cx0:cx1].copy()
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

    def Y(v):
        return r4((v - cy0) * k)

    def X(v):
        return r4((v - cx0) * k)

    data = {
        "file": "frame", "size": d["file"], "row0": 0, "unit": r4(1 / STORE),
        "box": (X(bx0), Y(by0), X(bx1), Y(by1)),
        "line": Y(d["line"]), "mid": Y(d["mid"]), "foot": Y(d["foot"]), "fade": r4(d["fade"] * k),
        "foot_at": at, "foot_rows": fh,
        # across, file px: the left end's last px, the right column's start, the painting's width, the right
        # column's copy's first px, its fading px
        "cols": (c0, c1, w, x0, cf),
        "height": d["height"],
    }
    return bleed(out), data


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
    # the ring: its square the Book's button_out of the ring more a side (Kit:BookCoin lays it so)
    side = int(round(RING["outer"] * (1 + 2 * BUTTON_OUT)))
    squares["icon_w_ring"] = (PARTS, RING["mid"], side, RING["outer"], RING["units"])
    for kind, mids in COIN_MIDS.items():
        for state, mid in zip(("rest", "lit", "pressed"), mids):
            squares[kind + "_" + state] = (PARTS, mid, COIN_SIDE, COIN_MEASURED, COIN_UNITS)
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
    for name, a in icon_set(GLYPHS, GLYPH_NAMES).items():
        P[name] = a
        meta[name] = (0, 0, 0, 0)
    for name, a in emblems(M(EMBLEMS)).items():
        P[name] = a
        meta[name] = (0, 0, 0, 0)
    atlas, boxes = pack(P, PARTS_SHEET)
    pieces = {}
    for name, (bx0, by0, bx1, by1) in boxes.items():
        dw, dh, ea, eb = meta[name]
        pieces[name] = (bx0, by0, bx1, by1, r4(dw), r4(dh), ea, eb)
    return atlas, pieces


def emblems(m):
    """name -> the emblem's disc cut to its round (its middle and width by its alpha), stored EMBLEM_PX across"""
    H, W = m.shape[:2]
    cols, rws = EMBLEM_GRID
    out = {}
    for i, name in enumerate(EMBLEM_NAMES):
        r, c = divmod(i, cols)
        cy0, cx0 = r * H // rws, c * W // cols
        cell = m[cy0:(r + 1) * H // rws, cx0:(c + 1) * W // cols]
        ys, xs = np.where(cell[..., 3] > 128)
        if not len(xs):
            raise SystemExit("%s has no emblem in the cell of %s" % (EMBLEMS, name))
        side = int(round(max(xs.max() - xs.min() + 1, ys.max() - ys.min() + 1)))
        mid = (cx0 + (xs.min() + xs.max() + 1) / 2.0, cy0 + (ys.min() + ys.max() + 1) / 2.0)
        out["w_emb_" + name] = bleed(resize(square(m, mid, side), EMBLEM_PX, EMBLEM_PX))
    return out


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the widget column's rows in the Book look (2.1.117: ChatGPT's paintings, used as made). Made
-- by Tools/make_book_widget.py (docs/plans/hud-meter-threat.md, docs/plans/design-overhaul.md): do not edit by hand,
-- run the tool again.
--   frame: a row's frame as Kit.BookHud's sheet lays a painting at one density (BH.Sheet's `data`: size, box, row0,
--     line, mid, foot, fade, foot_at, foot_rows, unit, cols -- px of Media/Widget/frame.tga); height: the units its
--     rails' box takes in a row of the column's standard height.
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth, the two ends kept whole where the piece is cut in three (px of the file): icon_w_ring (the
--     portrait ring, Kit:BookCoin's), w_badge, w_star_silver, w_star_gold, the three-slices w_plate, w_trough,
--     w_fill_red, w_fill_gold, w_fold, w_yes / w_no / w_coin _rest / _lit / _pressed (the answer coins),
--     icon_w_<glyph> (and _s; BH.Icon), w_emb_<kind> (an emblem).
--   ring: the ring's opening, of its width. share: of a round piece's own square, its measured part (BH.Part's
--     share): coin (an answer coin's ring), badge, star_silver, star_gold.
--   type: where the texts stand as the concept WGT0 draws them, in units (their sizes the column's own) -- face, the
--     drawn plate's (w_plate's) inner face's middle under its top, the title's capitals centred on it; drop, a
--     title-line value's cap top under the title's; tip, the plate's tip past its word's last ink -- and the
--     title face's numbers of the size it is drawn at (Alegreya Bold, as the client sets a line): cap, a capital's
--     height; top, a capital's top under the string's top.
--------------------------------------------------------------------------------
local _, ns = ...
ns.WidgetBookData = """


def build():
    files, log = {}, []
    fa, d = frame()
    files[os.path.join(OUT_DIR, "frame.tga")] = tga(fa)
    log.append("frame: %s, %d x %d px of %d x %d, foot at row %d (%d rows), the right column's copy at %d" % (
        FRAME["master"], round(d["box"][2] - d["box"][0]), round(d["box"][3] - d["box"][1]), d["size"][0],
        d["size"][1], d["foot_at"], d["foot_rows"], d["cols"][3]))
    atlas, pieces = parts()
    files[os.path.join(OUT_DIR, "parts.tga")] = tga(atlas)
    used = max(b[3] for b in pieces.values())
    log.append("parts: %d pieces, %d of %d rows used" % (len(pieces), used, PARTS_SHEET[1]))
    # shares of a round piece's square (BH.Part's): what its measured part takes
    share = {"coin": r4(COIN_MEASURED / float(COIN_SIDE))}
    for name, (_, _, side, measured, _) in SQUARES.items():
        share[name[2:]] = r4(measured / float(side))
    t = type_numbers()
    log.append("type: the plate's inner face's middle %.2f under its top (the title's capitals centred there), a value's "
               "%.2f under the title's, the plate's tip %.2f past its word; the face's cap %.3f of its size, its top "
               "%.3f" % (t["face"], t["drop"], t["tip"], t["cap"], t["top"]))
    data = {"frame": d, "sheet": PARTS_SHEET, "parts": pieces, "ring": r4(RING["inner"] / RING["outer"]),
            "share": share, "type": t}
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
