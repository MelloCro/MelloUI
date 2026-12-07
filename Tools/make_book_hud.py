"""
The chat, the quest tracker, the action bars' backdrop and the trade window in the Book's look, Oldschool (2.1.117;
the user, 2026-12-06: "there are few more things i want to have reskined to fit the new Character Book theme, its the
Quest Tracker, the Chat, Action Bar Backdrop look, Trade Window"; the picks 2026-12-07: "I like the A Version of Chat,
HUD, and Objective Tracker, however ... no chrimson Cloth on chat and Quest Tracker", "Trade A", and of the sketch
"Yes, but about the chat, dont place the channel names on top, we have them on the left side of the chat").
Plan: docs/plans/hud-trade-oldschool.md.

The pieces: ChatGPT's round-2 redraws of the picks, saved in BuildData/output/ai_art/hud_trade_oldschool (read only):
  hud_a_no_crimson     the pick itself (HUD A without the crimson): the frame's iron rail, its paper's shadow and
                       its brass caps
  hud_a_frames_empty   the chat's and the tracker's frames, empty: the paper (one even surface)
  hud_a_backdrop       the bars' backdrop parts: the capped outer corner, the inner corner, the rail, the stone, the
                       experience bar's trough
  hud_a_plates         the plates: tabs (rest, picked, under the mouse), the heading, a section, the input, the ink
                       rule
  hud_a_buttons        the round buttons (speech, people, cog, fold, plain) at rest, lit and pressed
  trade_a_empty        the trade window, empty
  trade_a_pieces       its buttons (rest, lit, pressed, off), money plates, the ink line, the brass rule, the glow
and the Character Book's own (MelloUI_Book/Media/Oldschool, 1:1): its item slot and lit ring (flyout.tga), its close
button (character.tga). Every colour toned to the Book's measured levels as the backpack's are (make_book_backpack.py's grade).

The files (32-bit TGA, power-of-two canvases) in MelloUI_Oldschool/Media/Hud and their numbers in
MelloUI_Oldschool/Media/HudBook.lua:
  hud.tga      the whole pieces and the three-slice ones (stored whole: the client cuts their ends)
  strips.tga   what repeats across, one row each (REPEAT across): the frame's outer rail and inner line, the bars'
               rail, each as its top and its bottom
  rails.tga    the same turned to repeat down, one column each (REPEAT down): the left and the right
  stone.tga    the stone of the bands and the backdrops (REPEAT both ways)
  paper.tga    the paper inside the chat's and the tracker's frame (REPEAT both ways)
  trade.tga    the trade window's frame, nine slices (its middle the stone)
  panel.tga    a trade side's parchment panel, nine slices
  glow.tga     the "accepted" light round a side's panel, nine slices
  bar_preview.tga   the configurator's tile of the bars' "Book" backdrop (128 px)

    python Tools/make_book_hud.py             write them
    python Tools/make_book_hud.py --check     exit 1 unless every file is up to date
    python Tools/make_book_hud.py --preview P write a picture of every piece to P (for a look by eye)
"""
import os
import sys

import numpy as np
from PIL import Image

from make_book_backpack import extend, grade, lua, periodic_resize, r3, resize, tga
from paths import ADDON, OUTPUT

SRC = os.path.join(OUTPUT, "ai_art", "hud_trade_oldschool")
MEDIA = os.path.join(ADDON, "MelloUI_Oldschool", "Media")
OUT_DIR = os.path.join(MEDIA, "Hud")
DATA = os.path.join(MEDIA, "HudBook.lua")
PAD = 2
ATLAS = (1024, 1024)
STRIP_W = 512          # a strip's one repeat, px (its row of strips.tga is exactly that wide)
RAIL_H = 512           # a rail's one repeat (its column of rails.tga is exactly that tall)

# ------------------------------------------------------------------------------------------------------------ scales
# UI units a px of the masters, from the approved sketch at the user's 1.2 screen px a unit: the frame's parts at
# 0.716 screen px a capture px (the capture 1344 px wide of the 1536 px master)
FRAME_U = 0.716 * 1344 / 1536 / 1.2          # 0.522
# the bars' rail band as a share of an action button: the sketch's ~18 screen px on its 51 px buttons
BAR_BAND = 18 / 51 * 45 / 45                 # (of a button's side)
# the stone: one copy this many UI units (the sketch's bars: 0.3 screen px a capture px of the 261 px square)
STONE_UNITS = 96


def master(name):
    with Image.open(os.path.join(SRC, name + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    # (ChatGPT's alpha stops at 253 or 254: a solid px is 255 here)
    a[..., 3] = np.clip(a[..., 3] * 255 / 252, 0, 255)
    return grade(a)


def lum(a):
    return a[..., :3] @ np.array([0.299, 0.587, 0.114], np.float32)


def box(a, b):
    x0, y0, x1, y1 = b
    return a[y0:y1, x0:x1].copy()


def tight(a, thr=8):
    """the piece cut to where its alpha is over thr"""
    ys, xs = np.where(a[..., 3] > thr)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()


def seamless(a, period, fade, axis):
    """a repeating piece `period` px long along `axis` (1 across, 0 down) from a longer cut: its last `fade` px laid
    over its first ones by a ramp, so its end meets its start"""
    if axis == 0:
        return seamless(a.transpose(1, 0, 2), period, fade, 1).transpose(1, 0, 2)
    assert a.shape[1] >= period + fade
    out = a[:, :period].copy()
    t = np.linspace(0, 1, fade, dtype=np.float32)[None, :, None]
    out[:, :fade] = a[:, period:period + fade] * (1 - t) + a[:, :fade] * t
    return out


def shade_out(a, rows, lp):
    """rows (a slice down a piece lying across) over the parchment: the parchment's darkening there kept as a black
    shadow (its alpha what the paper lost against its own light lp), the paper itself left out"""
    seg = a[rows]
    s = np.clip(1 - lum(seg) / lp, 0, 1)
    s[s < 0.06] = 0
    seg[..., :3] = 0
    seg[..., 3] = s * 255
    a[rows] = seg
    return a


# ------------------------------------------------------------------------------------------------------- the frame
# (the user in the game, 2026-12-07: "The quest tracker and the chat have sharp edges and dont respect the shape of the
# concept art") from the pick itself (hud_a_no_crimson), not the empty frames' redraw (its rails stitched in light
# dashes, its caps plain, its paper's corners square): the tracker's right side, master px -- one iron rail 1454 ..
# 1469 (its outer edge the last column) with the paper's shadow on its inner side from 1440 (the paper's own light
# about 165), rows 150 .. 440 (clear of the caps and the plates). The pick draws the same iron at the frame's edge and
# under its bands, so the outer rail and the inner line are one rail, the inner one with the paper's shadow
FR_ROWS = (150, 440)
FR_RAIL = (1454, 1470)
FR_SHADE = 1440
FR_PAPER = 165
# its four brass caps: the pick's chat's (the tracker's touch its plates and its fold button), a box round each
# (master px), the brass told by its hue
CAPS = {"tl": (63, 97, 104, 140), "tr": (931, 98, 973, 140), "bl": (63, 556, 104, 597), "br": (932, 557, 973, 597)}
# the inner line's round corner: its radius (px, on the paper's side)
IN_RADIUS = 10
# the paper: an even tile from the empty frames' redraw (asked of it as "one even surface with no stains or marks near
# its edges"), master px of the tracker's paper; drawn at FRAME_U (one copy 256 px)
PAPER_BOX = (1130, 380, 1418, 668)


def frame_profiles():
    """the outer rail and the inner line (with the paper's shadow), as columns repeating down (the outer edge at x 0)"""
    m = master("hud_a_no_crimson")
    y0, y1 = FR_ROWS
    x0, x1 = FR_RAIL
    outer = seamless(m[y0:y1, x0:x1][:, ::-1].copy(), 256, 24, 0)       # (turned: its outer edge at x 0)
    inner = m[y0:y1, FR_SHADE:x1][:, ::-1].copy()
    n = x1 - x0
    inner = shade_out(inner, (slice(None), slice(n, None)), FR_PAPER)
    inner = seamless(inner, 256, 24, 0)
    outer[..., 3] = 255
    inner[:, :n, 3] = 255
    return outer, inner, n


def paper():
    """the paper tile: one copy 256 px square, seamless both ways"""
    a = box(master("hud_a_frames_empty"), PAPER_BOX)
    a = seamless(seamless(a, 256, 32, 1), 256, 32, 0)
    a[..., 3] = 255
    return a


def brass_mask(a):
    rgb = a[..., :3] / 255
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    sat = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    return (hue > 15) & (hue < 62) & (sat > 0.3) & (mx > 0.16) & (a[..., 3] > 128)


def cap(m, b):
    from scipy import ndimage
    a = box(m, b)
    mk = brass_mask(a)
    lab, n = ndimage.label(mk)
    sizes = ndimage.sum(mk, lab, range(1, n + 1))
    keep = ndimage.binary_fill_holes(lab == (int(np.argmax(sizes)) + 1))
    keep = ndimage.binary_dilation(keep, iterations=2) & (a[..., 3] > 128)
    soft = ndimage.gaussian_filter(keep.astype(np.float32), 0.7)
    a[..., 3] = np.minimum(a[..., 3], soft * 255)
    return tight(a)


def inner_corner(inner, n):
    """the inner line turned round the paper's corner (its top left; the others its mirrors): the line's own profile
    swept round a quarter circle of IN_RADIUS px on the paper's side, the straight profile past the circle's middle,
    so it meets the straight lines (and their shadow) at its edges. Its box: the strip's whole depth square, the
    line's stone side at its top and left edges"""
    prof = inner[inner.shape[0] // 2]          # (the profile across, at one row: its px from the stone side)
    depth = prof.shape[0]
    r = IN_RADIUS
    c = n + r                                   # the circle's middle, from the box's top left (both ways)
    ys, xs = np.mgrid[0:depth, 0:depth].astype(np.float32) + 0.5
    dist = np.hypot(xs - c, ys - c)
    # px in from the line's stone side: round the circle in its quarter, straight past its middle (the nearer line's)
    d = np.where((xs < c) & (ys < c), (r + n) - dist, np.minimum(np.where(xs >= c, ys, 1e9), np.where(ys >= c, xs, 1e9)))
    lo = np.clip(np.floor(d), 0, depth - 1).astype(int)
    hi = np.clip(lo + 1, 0, depth - 1)
    t = np.clip(d - lo, 0, 1)[..., None]
    out = prof[lo] * (1 - t) + prof[hi] * t
    out[..., 3] *= (d < depth) * np.clip(d + 0.5, 0, 1)
    return out, (n, n)


# -------------------------------------------------------------------------------------------------------- the bars
# hud_a_backdrop, master px: the straight rail (its outer double line on top, its inner single line under the stone)
BAR_RAIL = (960, 278, 1470, 352)
# the capped outer corner (its top left): the cap, the two bands' crossing and the inner line's round fillet; its band
# 93 px deep (the rail's 74: drawn at 74 / 93 of its px)
BAR_CORNER = (80, 129, 216, 265)
BAR_CORNER_BAND = 93
# the inner corner (an outline's notch): the two bands' crossing, the notch at its top right
BAR_INNER = (552, 278, 626, 352)
BAR_RAIL_BAND = 74
# the experience bar's trough: whole, its ends cut by the client (px from each end), its inside (rows) the fill's
BAR_TROUGH = (55, 834, 1482, 930)
TROUGH_ENDS = (100, 100)
TROUGH_FILL = (23, 74)                          # (rows of the cut: the dark trough between its two lines)
BAR_STONE = (296, 448, 601, 754)


def stone():
    m = master("hud_a_backdrop")
    a = box(m, BAR_STONE)
    a = seamless(seamless(a, 288, 16, 1), 288, 16, 0)
    s = periodic_resize(a, 512, 288, 1)
    s = periodic_resize(s, 512, 512, 0)
    s[..., 3] = 255
    return s


# ------------------------------------------------------------------------------------------------------- the plates
# hud_a_plates (master px, boxes round each: cut tight by alpha)
PLATES = {
    "tab_rest": (70, 220, 470, 330), "tab_lit": (540, 195, 990, 352), "tab_hover": (1060, 220, 1465, 330),
    "head": (40, 498, 610, 605), "section": (642, 505, 952, 597), "input": (982, 510, 1500, 590),
    "rule": (90, 770, 1450, 796),
}
# each one's ends (px of its tight cut) for three slices; drawn by its height
PLATE_ENDS = {"tab_rest": 40, "tab_lit": 52, "tab_hover": 40, "head": 46, "section": 40, "input": 26, "rule": 60}
PLATE_STORE = {"rule": 0.5}
# the round buttons: a grid of 5 x 3 (master px): columns speech, people, cog, fold, plain; rows rest, lit, pressed
ROUND_COLS = ("speech", "people", "cog", "fold", "plain")
ROUND_ROWS = ("rest", "lit", "pressed")
ROUND_X = (60, 348, 636, 924, 1212)              # (each cell 280 px wide from here)
ROUND_Y = (70, 360, 660)                          # (each 300 tall)
ROUND_STORE = 72                                  # px a side, stored


def rounds():
    m = master("hud_a_buttons")
    out = {}
    for i, col in enumerate(ROUND_COLS):
        for j, row in enumerate(ROUND_ROWS):
            a = tight(box(m, (ROUND_X[i], ROUND_Y[j], ROUND_X[i] + 280, ROUND_Y[j] + 290)), 24)
            side = max(a.shape[:2])
            sq = np.zeros((side, side, 4), np.float32)
            y, x = (side - a.shape[0]) // 2, (side - a.shape[1]) // 2
            sq[y:y + a.shape[0], x:x + a.shape[1]] = a
            out["round_%s_%s" % (col, row)] = sq
    return out


# ------------------------------------------------------------------------------------------------------- the trade
# trade_a_pieces (master px)
TRADE_PIECES = {
    "tbtn_rest": (12, 50, 382, 168), "tbtn_lit": (390, 44, 765, 172), "tbtn_pressed": (775, 50, 1145, 166),
    "tbtn_off": (1160, 50, 1528, 166), "money": (74, 240, 280, 340), "money_lit": (306, 236, 520, 346),
    "line": (580, 276, 960, 296), "brass": (1018, 268, 1462, 304),
}
TRADE_ENDS = {"tbtn_rest": 34, "tbtn_lit": 38, "tbtn_pressed": 34, "tbtn_off": 34, "money": 26, "money_lit": 30,
              "line": 40, "brass": 30}
TRADE_GLOW = (536, 366, 998, 990)
# trade_a_empty (master px): the window; its banner, the portrait ring, the name plate, a side's panel, the divider
TR_WINDOW = (36, 10, 1220, 1236)
TR_BANNER = (232, 4, 1026, 128)
TR_RING = (130, 112, 270, 252)
TR_NAME = (258, 136, 582, 222)
TR_PANEL = (94, 224, 616, 1088)
TR_DIVIDER = (606, 140, 648, 1180)
TR_CORNER = 160        # the window's corner ornaments' square (master px)
PANEL_EDGE = 26        # a side's panel's edge (master px: the sketch's nine)
GLOW_EDGE = 40         # the glow's (master px)
# the Character Book's flyout atlas (MelloUI_Book/Media/Oldschool/flyout.tga, BookFlyout.lua's PIECE): its slot frame
# (the dark well 6, 6 - 81, 74) and the lit ring round it (2 px out)
BOOK_FLYOUT = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool", "flyout.tga")
BOOK_SLOTS = {"slot": (0, 98, 87, 176), "slot_lit": (89, 98, 180, 179)}
# the Book's painted close button (MelloUI_Book/Media/Oldschool/character.tga: Book.lua's close, 1286, 132 - 1340,
# 186), cut round from the ornament it sits in
BOOK_CHARACTER = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool", "character.tga")
BOOK_CLOSE = (1286, 132, 1340, 186)


def banner(a):
    """the crimson banner alone (the rail and the rings round it left out): its cloth told by its red"""
    from scipy import ndimage
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mk = (r > g * 1.35) & (r > b * 1.2) & (r > 40) & (a[..., 3] > 128)
    lab, n = ndimage.label(mk)
    sizes = ndimage.sum(mk, lab, range(1, n + 1))
    keep = ndimage.binary_fill_holes(lab == (int(np.argmax(sizes)) + 1))
    keep = ndimage.binary_closing(keep, iterations=3)
    keep = ndimage.binary_dilation(keep, iterations=1) & (a[..., 3] > 128)
    out = a.copy()
    out[..., 3] = np.minimum(out[..., 3], ndimage.gaussian_filter(keep.astype(np.float32), 0.7) * 255)
    return tight(out)


def keyed_glow(a):
    """the glow: a light, its alpha from its brightness over the sheet's ground"""
    g = a[..., :3]
    al = np.clip((g.max(-1) - 24) / 200, 0, 1) * (a[..., 3] / 255)
    out = np.zeros_like(a)
    out[..., :3] = np.clip(g / np.maximum(al[..., None], 1e-3), 0, 255) * (al[..., None] > 0.01)
    out[..., 3] = al * 255
    return out


# -------------------------------------------------------------------------------------------------------- assemble
def pieces():
    """name -> (array at its stored size, its drawn size in units (w, h) or None, its ends px (a, b) or None)"""
    P = {}
    # the frame's caps and the inner line's corner
    fm = master("hud_a_no_crimson")
    outer, inner, n = frame_profiles()
    for k, b in CAPS.items():
        a = cap(fm, b)
        P["cap_" + k] = (a, (a.shape[1] * FRAME_U, a.shape[0] * FRAME_U), None)
    ic, _ = inner_corner(inner, n)
    P["in_corner"] = (ic, (ic.shape[1] * FRAME_U, ic.shape[0] * FRAME_U), None)
    # the bars' corners: stored at the rail's density (its band 37 px)
    bm = master("hud_a_backdrop")
    k = 37 / BAR_RAIL_BAND
    a = box(bm, BAR_CORNER)
    kc = k * BAR_RAIL_BAND / BAR_CORNER_BAND
    a = resize(a, round(a.shape[1] * kc), round(a.shape[0] * kc))
    P["bar_corner"] = (a, None, None)
    a = box(bm, BAR_INNER)
    a = resize(a, round(a.shape[1] * k), round(a.shape[0] * k))
    P["bar_inner"] = (a, None, None)
    a = box(bm, BAR_TROUGH)
    a = resize(a, round(a.shape[1] * 0.5), round(a.shape[0] * 0.5))
    P["trough"] = (a, None, (TROUGH_ENDS[0] * 0.5, TROUGH_ENDS[1] * 0.5))
    # the plates
    pm = master("hud_a_plates")
    for name, b in PLATES.items():
        a = tight(box(pm, b), 24)
        st = PLATE_STORE.get(name, 0.5)
        e = PLATE_ENDS[name]
        a = resize(a, round(a.shape[1] * st), max(2, round(a.shape[0] * st)))
        P[name] = (a, None, (e * st, e * st))
    # the round buttons
    for name, a in rounds().items():
        P[name] = (resize(a, ROUND_STORE, ROUND_STORE), None, None)
    # the trade window's pieces
    tp = master("trade_a_pieces")
    for name, b in TRADE_PIECES.items():
        a = tight(box(tp, b), 24)
        st = 0.5
        e = TRADE_ENDS[name]
        a = resize(a, round(a.shape[1] * st), max(2, round(a.shape[0] * st)))
        P[name] = (a, None, (e * st, e * st))
    te = master("trade_a_empty")
    a = banner(box(te, TR_BANNER))
    P["banner"] = (resize(a, round(a.shape[1] * 0.6), round(a.shape[0] * 0.6)), None, None)
    a = box(te, TR_RING)
    P["ring"] = (resize(ring_hollow(a), 96, 96), None, None)
    a = tight(box(te, TR_NAME), 24)
    P["name"] = (resize(a, round(a.shape[1] * 0.5), round(a.shape[0] * 0.5)), None, (20, 20))
    a = box(te, TR_DIVIDER)
    P["divider"] = (resize(a, round(a.shape[1] * 0.5), round(a.shape[0] * 0.5)), None, (60, 60))
    # the trade window's item slots: the Character Book's own slot frame and its lit ring, 1:1 (the sketch's; copied in,
    # so Oldschool never needs MelloUI_Book's files)
    with Image.open(BOOK_FLYOUT) as im:
        fly = np.asarray(im.convert("RGBA")).astype(np.float32)
    for name, b in BOOK_SLOTS.items():
        P[name] = (box(fly, b), None, None)
    with Image.open(BOOK_CHARACTER) as im:
        ch = np.asarray(im.convert("RGBA")).astype(np.float32)
    a = box(ch, BOOK_CLOSE)
    h, w = a.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    d = np.hypot(xs - w / 2, ys - h / 2)
    a[..., 3] *= np.clip(min(w, h) / 2 - 0.5 - d, 0, 1)
    P["close"] = (a, None, None)
    return P


def ring_hollow(a):
    """the portrait ring without its dark inside (the portrait shows through)"""
    h, w = a.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    d = np.hypot(xs - w / 2, ys - h / 2)
    r = min(w, h) / 2
    out = a.copy()
    out[..., 3] *= np.clip(r - 1 - d, 0, 1) * np.clip(d - (r - 15), 0, 1)
    return out


def pack(P, size):
    order = sorted(P, key=lambda n: (-P[n][0].shape[0], n))
    W, H = size
    x = y = shelf = 0
    boxes = {}
    for n in order:
        a = P[n][0]
        w, h = a.shape[1] + 2 * PAD, a.shape[0] + 2 * PAD
        if x + w > W:
            x, y, shelf = 0, y + shelf, 0
        if y + h > H:
            raise SystemExit("the atlas is full at " + n)
        boxes[n] = (x + PAD, y + PAD, x + PAD + a.shape[1], y + PAD + a.shape[0])
        x += w
        shelf = max(shelf, h)
    canvas = np.zeros((H, W, 4), np.float32)
    for n, (x0, y0, x1, y1) in boxes.items():
        canvas[y0 - PAD:y1 + PAD, x0 - PAD:x1 + PAD] = extend(P[n][0], PAD)
    return canvas, boxes


def strips_and_rails():
    """the repeating pieces: rows of strips.tga (across), columns of rails.tga (down). Each named by its side; its
    depth in px of the file and in units"""
    outer, inner, n = frame_profiles()
    bm = master("hud_a_backdrop")
    rail = seamless(box(bm, BAR_RAIL), 448, 40, 1)            # (outer on top, across)
    k = 37 / BAR_RAIL_BAND
    rail = periodic_resize(rail, STRIP_W, round(rail.shape[0] * k), 1)
    # the frame's: the left column turned to the top (its outer edge up), stored at the master's px
    left = {"outer": periodic_resize(outer, outer.shape[1], RAIL_H, 0),
            "inner": periodic_resize(inner, inner.shape[1], RAIL_H, 0)}
    rows, cols = {}, {}
    for name, a in left.items():
        top = a.transpose(1, 0, 2)                               # (x <-> y: the outer edge up)
        top = periodic_resize(top, STRIP_W, top.shape[0], 1)
        rows["fr_%s_top" % name] = (top, a.shape[1] * FRAME_U)
        rows["fr_%s_bottom" % name] = (top[::-1].copy(), a.shape[1] * FRAME_U)
        cols["fr_%s_left" % name] = (a, a.shape[1] * FRAME_U)
        cols["fr_%s_right" % name] = (a[:, ::-1].copy(), a.shape[1] * FRAME_U)
    rows["bar_top"] = (rail, None)
    rows["bar_bottom"] = (rail[::-1].copy(), None)
    vert = rail.transpose(1, 0, 2)                               # (the outer edge left)
    vert = periodic_resize(vert, vert.shape[1], RAIL_H, 0)
    cols["bar_left"] = (vert, None)
    cols["bar_right"] = (vert[:, ::-1].copy(), None)
    # rows stacked, each padded by its own edge rows
    y, sy = 0, {}
    for nme in sorted(rows):
        h = rows[nme][0].shape[0]
        sy[nme] = (y + PAD, y + PAD + h)
        y += h + 2 * PAD
    SH = 1 << (y - 1).bit_length()
    sc = np.zeros((SH, STRIP_W, 4), np.float32)
    for nme, (a, _) in rows.items():
        y0, y1 = sy[nme]
        sc[y0 - PAD:y1 + PAD] = np.pad(a, ((PAD, PAD), (0, 0), (0, 0)), mode="edge")
    x, rx = 0, {}
    for nme in sorted(cols):
        w = cols[nme][0].shape[1]
        rx[nme] = (x + PAD, x + PAD + w)
        x += w + 2 * PAD
    RW = 1 << (x - 1).bit_length()
    rc = np.zeros((RAIL_H, RW, 4), np.float32)
    for nme, (a, _) in cols.items():
        x0, x1 = rx[nme]
        rc[:, x0 - PAD:x1 + PAD] = np.pad(a, ((0, 0), (PAD, PAD), (0, 0)), mode="edge")
    strips = {nme: (sy[nme][0], sy[nme][1], r3(rows[nme][1] or 0)) for nme in rows}
    rails = {nme: (rx[nme][0], rx[nme][1], r3(cols[nme][1] or 0)) for nme in cols}
    return sc, rc, strips, rails, n


def nine_file(a, size):
    """a nine-slice piece at its file's top left: the canvas, its share (u, v)"""
    W, H = size
    c = np.zeros((H, W, 4), np.float32)
    c[:a.shape[0], :a.shape[1]] = a
    return c, (a.shape[1] / W, a.shape[0] / H)


def trade_frame():
    """the empty window's frame: its insides the stone (the panels, the rings and the plates are laid over it at the
    game's places) but for the corner ornaments' brass, the banner taken off the top rail (laid on its own above it):
    the foot rail turned over in its place"""
    from scipy import ndimage
    te = master("trade_a_empty")
    a = box(te, TR_WINDOW)
    orig = a.copy()
    h, w = a.shape[:2]
    st = stone()
    IN, CORNER = 58, TR_CORNER
    tile = np.tile(st, (h // 512 + 1, w // 512 + 1, 1))[:h - 2 * IN, :w - 2 * IN].copy()
    tile[..., :3] *= 0.82
    a[IN:h - IN, IN:w - IN] = tile
    # the ornaments back over it in each corner square: their brass and what it holds
    for x0, y0 in ((0, 0), (w - CORNER, 0), (0, h - CORNER), (w - CORNER, h - CORNER)):
        o = orig[y0:y0 + CORNER, x0:x0 + CORNER]
        mk = ndimage.binary_closing(brass_mask(o), iterations=2)
        # (only the ornament: the brass joined to the window's own edge -- not the rings' and plates' brass)
        lab, n = ndimage.label(mk)
        edge = np.zeros_like(mk)
        ex = slice(0, 40) if x0 == 0 else slice(CORNER - 40, CORNER)
        ey = slice(0, 40) if y0 == 0 else slice(CORNER - 40, CORNER)
        edge[:, ex] = True
        edge[ey, :] = True
        ids = set(np.unique(lab[edge & mk])) - {0}
        mk = ndimage.binary_fill_holes(np.isin(lab, list(ids)))
        mk = ndimage.binary_dilation(mk, iterations=2)
        t = ndimage.gaussian_filter(mk.astype(np.float32), 0.8)[..., None]
        a[y0:y0 + CORNER, x0:x0 + CORNER] = o * t + a[y0:y0 + CORNER, x0:x0 + CORNER] * (1 - t)
    # the top rail under the banner: the foot rail turned over (its studs where the painting has them)
    a[0:IN, CORNER:w - CORNER] = orig[h - IN:h, CORNER:w - CORNER][::-1]
    return a


def trade_panel():
    """a side's parchment panel: its top edge its own foot turned over (the portrait ring overlaps its top left in the
    painting)"""
    te = master("trade_a_empty")
    pn = box(te, TR_PANEL)
    k = 70
    pn[:k] = pn[-k:][::-1]
    return pn


def bar_preview(P, sc, strips, rc, rails, st):
    """the configurator's tile of the Book backdrop (ActionBarPanel's choice "book"): the rail round the Book's stone,
    a capped corner on each, as KitBackdrop.lua's DrawBook lays them (128 px; the rail's band B)"""
    S, M, B = 128, 4, 16
    band = 37
    Q = round(B * P["bar_corner"][0].shape[0] / band)
    out = np.zeros((S, S, 4), np.float32)
    x0, y0, x1, y1 = M, M, S - M, S - M
    # the stone, inset as the backdrop's (26 of the band's 29)
    k = round(B * 26 / 29)
    cell = round(B * STONE_UNITS / 29)
    tile = resize(st, cell, cell)
    reps = -(-(S) // cell)
    big = np.tile(tile, (reps, reps, 1))
    out[y0 + k:y1 - k, x0 + k:x1 - k] = big[:y1 - y0 - 2 * k, :x1 - x0 - 2 * k]

    def over(a, x, y):
        h, w = a.shape[:2]
        al = a[..., 3:4] / 255
        out[y:y + h, x:x + w, :3] = a[..., :3] * al + out[y:y + h, x:x + w, :3] * (1 - al)
        out[y:y + h, x:x + w, 3:4] = np.maximum(out[y:y + h, x:x + w, 3:4], a[..., 3:4])

    def row(name, length):
        v0, v1 = strips[name][0], strips[name][1]
        a = resize(sc[v0:v1], round(STRIP_W * B / band), B)
        return np.tile(a, (1, -(-length // a.shape[1]), 1))[:, :length]

    def col(name, length):
        u0, u1 = rails[name][0], rails[name][1]
        a = resize(rc[:, u0:u1], B, round(RAIL_H * B / band))
        return np.tile(a, (-(-length // a.shape[0]), 1, 1))[:length]

    n = x1 - x0 - 2 * Q
    over(row("bar_top", n), x0 + Q, y0)
    over(row("bar_bottom", n), x0 + Q, y1 - B)
    over(col("bar_left", n), x0, y0 + Q)
    over(col("bar_right", n), x1 - B, y0 + Q)
    c = resize(P["bar_corner"][0], Q, Q)
    over(c, x0, y0)
    over(c[:, ::-1].copy(), x1 - Q, y0)
    over(c[::-1].copy(), x0, y1 - Q)
    over(c[::-1, ::-1].copy(), x1 - Q, y1 - Q)
    return out


def build():
    files = {}
    P = pieces()
    atlas, boxes = pack(P, ATLAS)
    files[os.path.join(OUT_DIR, "hud.tga")] = tga(atlas)
    sc, rc_canvas, strips, rails, n = strips_and_rails()
    files[os.path.join(OUT_DIR, "strips.tga")] = tga(sc)
    files[os.path.join(OUT_DIR, "rails.tga")] = tga(rc_canvas)
    st = stone()
    files[os.path.join(OUT_DIR, "stone.tga")] = tga(st)
    files[os.path.join(OUT_DIR, "paper.tga")] = tga(paper())
    files[os.path.join(OUT_DIR, "bar_preview.tga")] = tga(bar_preview(P, sc, strips, rc_canvas, rails, st))
    tf = trade_frame()
    tw, th = tf.shape[1], tf.shape[0]
    k = 1024 / max(tw, th)
    tf = resize(tf, round(tw * k), round(th * k))
    canvas, share = nine_file(tf, (1024, 1024))
    files[os.path.join(OUT_DIR, "trade.tga")] = tga(canvas)
    pn = trade_panel()
    pn = resize(pn, round(pn.shape[1] * 0.5), round(pn.shape[0] * 0.5))
    pcanvas, pshare = nine_file(pn, (512, 512))
    files[os.path.join(OUT_DIR, "panel.tga")] = tga(pcanvas)
    tp = master("trade_a_pieces")
    gl = keyed_glow(box(tp, TRADE_GLOW))
    gl = resize(gl, round(gl.shape[1] * 0.5), round(gl.shape[0] * 0.5))
    gcanvas, gshare = nine_file(gl, (256, 512))
    files[os.path.join(OUT_DIR, "glow.tga")] = tga(gcanvas)
    data = {
        "atlas": ATLAS, "strips_size": (STRIP_W, sc.shape[0]), "rails_size": (rc_canvas.shape[1], RAIL_H),
        "pieces": {nm: (*boxes[nm], r3(P[nm][1][0]) if P[nm][1] else 0, r3(P[nm][1][1]) if P[nm][1] else 0,
                        r3(P[nm][2][0]) if P[nm][2] else 0, r3(P[nm][2][1]) if P[nm][2] else 0) for nm in P},
        "strips": {nm: v for nm, v in strips.items()},
        "rails": {nm: v for nm, v in rails.items()},
        "frame": {"U": r3(FRAME_U), "line": n, "radius": IN_RADIUS},
        "bar": {"band": 37, "corner_band": 37, "share": r3(BAR_BAND), "trough_fill": TROUGH_FILL},
        "stone": STONE_UNITS,
        "paper": r3(256 * FRAME_U),
        # (each nine's corner square, px of its file: the frame's ornaments' square, the panel's and the glow's edge)
        "trade": {"frame": {"w": tf.shape[1], "h": tf.shape[0], "u": r3(share[0]), "v": r3(share[1]),
                            "margin": round(TR_CORNER * k)},
                  "panel": {"w": pn.shape[1], "h": pn.shape[0], "u": r3(pshare[0]), "v": r3(pshare[1]),
                            "margin": round(PANEL_EDGE * 0.5)},
                  "glow": {"w": gl.shape[1], "h": gl.shape[0], "u": r3(gshare[0]), "v": r3(gshare[1]),
                           "margin": round(GLOW_EDGE * 0.5)}},
    }
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    return files, P, atlas, sc, rc_canvas


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the chat's and the quest tracker's frames, the action bars' backdrop and the trade window in
-- the Book's look (2.1.117). Made by Tools/make_book_hud.py from ChatGPT's redraws of the picks
-- (docs/plans/hud-trade-oldschool.md): do not edit by hand, run the tool again.
--   pieces[name] = { x0, y0, x1, y1, w, h, a, b }   Media/Hud/hud.tga (size: atlas): its px box; its drawn size in
--                                                  UI units (0: drawn by its use's size); a three-slice piece's ends
--                                                  (px of the file; 0: whole)
--   strips[name] = { v0, v1, depth }   Media/Hud/strips.tga (size: strips_size): its rows, repeating across (u past 1
--                                      the next copy); its depth in units (0: by its use)
--   rails[name] = { u0, u1, depth }    Media/Hud/rails.tga (size: rails_size): its columns, repeating down
--   frame                              the chat's and tracker's frame: U units a px of its pieces, the inner line's
--                                      px (the rest of in_corner's and fr_inner's depth the shadow on the paper),
--                                      its corner's radius (px)
--   bar                                the bars' backdrop: the rail's band (px of its strip and of the corners),
--                                      its share of an action button's side; the trough's fill rows (px of the master
--                                      cut, at half)
--   stone                              Media/Hud/stone.tga: one copy's size (units; REPEAT both ways)
--   paper                              Media/Hud/paper.tga: the same, the paper in the chat's and tracker's frame
--   trade                              trade.tga, panel.tga, glow.tga: each piece's px (w, h), its share of its file
--                                      (u, v: nine slices from the file's top left) and its corner square (margin, px)
--------------------------------------------------------------------------------
local _, ns = ...
ns.HudBookData = """


def preview(path):
    files, P, atlas, sc, rc = build()
    W = 1400
    rows = []
    for nm in sorted(P):
        rows.append((nm, P[nm][0]))
    y = 0
    canvas = Image.new("RGBA", (W, 4000), (40, 110, 40, 255))
    x = 0
    shelf = 0
    for nm, a in rows:
        im = Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8), "RGBA")
        if im.width > W:
            im = im.resize((W, max(1, im.height * W // im.width)))
        if x + im.width > W:
            x, y, shelf = 0, y + shelf + 6, 0
        canvas.alpha_composite(im, (x, y))
        x += im.width + 6
        shelf = max(shelf, im.height)
    y += shelf + 10
    s = Image.fromarray(np.clip(sc + 0.5, 0, 255).astype(np.uint8), "RGBA")
    canvas.alpha_composite(s, (0, y))
    r = Image.fromarray(np.clip(rc + 0.5, 0, 255).astype(np.uint8), "RGBA")
    canvas.alpha_composite(r, (600, y))
    y += max(s.height, r.height) + 10
    x = 0
    for nm in ("trade.tga", "panel.tga", "glow.tga", "stone.tga"):
        raw = files[os.path.join(OUT_DIR, nm)]
        import io
        im = Image.open(io.BytesIO(raw)).convert("RGBA")
        im = im.resize((im.width // 2, im.height // 2))
        canvas.alpha_composite(im, (x, y))
        x += im.width + 8
    y += 520
    canvas = canvas.crop((0, 0, W, y))
    canvas.convert("RGB").save(path)
    print("preview", path)


def main():
    if "--preview" in sys.argv:
        preview(sys.argv[sys.argv.index("--preview") + 1])
        return
    files = build()[0]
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
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "wb") as f:
                    f.write(raw)
    for path in stale:
        print(("STALE " if check else "wrote ") + os.path.relpath(path, ADDON))
    if not stale:
        print("up to date")
    if check and stale:
        sys.exit(1)


if __name__ == "__main__":
    main()
