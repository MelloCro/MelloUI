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
  hud_a_frames_empty   the chat's and the tracker's frames, empty (its paper no longer used: see paper.tga)
  hud_a_backdrop       the bars' backdrop parts: the capped outer corner, the inner corner, the rail, the stone, the
                       experience bar's trough
  hud_a_plates         the plates: tabs (rest, picked, under the mouse), the input, the ink rule (its section plate
                       is drawn nowhere and not cut; its heading plate and the trade window's name plate are
                       ChatGPT's own pictures of art request 6, masters/book_hud/gpt_request6: static_plate)
  hud_a_buttons        the round buttons (speech, people, cog, fold, plain) at rest, lit and pressed
  trade_a_empty        the trade window, empty
  trade_a_pieces       its buttons (rest, lit, pressed, off), money plates, the ink line, the brass rule, the glow
and the Character Book's own (MelloUI_Book/Media/Oldschool, 1:1): its item slot and lit ring (flyout.tga), its close
button (character.tga). Every colour toned to the Book's measured levels as the backpack's are (make_book_backpack.py's grade).

Since 2026-12-07 late evening (the user, of ChatGPT's concept drawings: "And i want those concepts to be like that in
the game") the chat's and the tracker's frame, its caps and paper and the tracker's own pieces are ChatGPT's building
art for those drawings, never toned here (BuildData/masters/gilded_chronicle/production, read only):
  tracker_frame_empty_take1   the empty frame: its slim iron rail, the band's lower line and its shade, the four
                       brass caps (each standing out past the frame's corner as painted: HudBook's frame.cap_out)
                       and the page inside, which is paper.tga
  tracker_pieces_take1 the heading plate ("head"), the section plate ("section"), the round button at rest, lit and
                       pressed ("round_plain_*", and "round_small_*" for the tracker's own small buttons), a quest's
                       medallion the same three ways ("medal_*"), the rule between two quests ("quest_rule") and the
                       short rule beside a medallion ("quest_bar")

The files (32-bit TGA, power-of-two canvases) in MelloUI_Oldschool/Media/Hud and their numbers in
MelloUI_Oldschool/Media/HudBook.lua:
  hud.tga      the whole pieces and the three-slice ones (stored whole: the client cuts their ends)
  strips.tga   what repeats across, one row each (REPEAT across): the frame's outer rail and inner line, the bars'
               rail, each as its top and its bottom
  rails.tga    the same turned to repeat down, one column each (REPEAT down): the left and the right
  stone.tga    the stone of the bands and the backdrops (REPEAT both ways)
  tracker_sheet.tga   the Quest Tracker's frame WHOLE: ChatGPT's painting tracker_frame_empty_take1 itself at half
               its size (rail, caps, stone band and the page with its shaded edges together), and its foot once more
               under it, fading in -- the tracker lays it as painted, never from pieces (the user, 2026-12-07)
  paper.tga    the paper inside the chat's and the tracker's frame (REPEAT both ways): the page of ChatGPT's
               tracker frame itself (tracker_frame_empty_take1), a seamless tile of its even middle, never toned here
  trade.tga    the trade window's frame, nine slices (its middle the stone)
  (a trade side's parchment panel is the paper, paper.tga, inside ChatGPT's inset outline -- the Design Standard's
   ART REQUEST 3 -- cut by Tools/book_inset_outline.py: its corners in hud.tga, its edges' repeats in strips.tga and
   rails.tga)
  glow.tga     the "accepted" light round a side's panel, nine slices
  bar_preview.tga   the configurator's tile of the bars' "Book" backdrop (128 px)
  minimap_sheet.tga   the minimap's frame WHOLE (ChatGPT's minimap_frame_empty_take1, its opening cut out), its foot
               once more, and Services' rail plate whole (minimap_pieces_take1)
  minimap_preview.tga   the configurator's tile of the minimap's "Book frame" (128 px)

    python Tools/make_book_hud.py             write them
    python Tools/make_book_hud.py --check     exit 1 unless every file is up to date
    python Tools/make_book_hud.py --preview P write a picture of every piece to P (for a look by eye)
"""
import os
import sys

import numpy as np
from PIL import Image

import book_inset_outline
from make_book_backpack import bleed, extend, grade, lua, periodic_resize, r3, resize, tga
from paths import ADDON, MASTERS, OUTPUT

SRC = os.path.join(OUTPUT, "ai_art", "hud_trade_oldschool")
MEDIA = os.path.join(ADDON, "MelloUI_Oldschool", "Media")
OUT_DIR = os.path.join(MEDIA, "Hud")
DATA = os.path.join(MEDIA, "HudBook.lua")
PAD = 2
ATLAS = (1024, 1024)
STRIP_W = 512          # a strip's one repeat, px (its row of strips.tga is exactly that wide)
RAIL_H = 512           # a rail's one repeat (its column of rails.tga is exactly that tall)

# ------------------------------------------------------------------------------------------------------------ scales
# UI units a px of the masters, from the approved sketch at its 1.2 screen px a unit (the sketch's scale: the user's
# own screen, 2560 x 1440 at UI scale 1, is 1.875 px a unit): the frame's parts at
# 0.716 screen px a capture px (the capture 1344 px wide of the 1536 px master)
FRAME_U = 0.716 * 1344 / 1536 / 1.2          # 0.522
# the bars' rail band as a share of an action button: the sketch's ~18 screen px on its 51 px buttons
BAR_BAND = 18 / 51 * 45 / 45                 # (of a button's side)
# the stone: one copy this many UI units (the sketch's bars: 0.3 screen px a capture px of the 261 px square)
STONE_UNITS = 96
# ... and this many px in its file: 2.67 px a UI unit (the Design Standard's "How a file is stored": at most 2.8, and
# never enlarged -- its cut of the master is 288 px; the file was 512 px, 5.33 px a unit, which the client's plain
# filter drew harsher than the painting on every screen: ChatGPT's ruling of 2026-12-07, "an authorised technical
# correction")
STONE_PX = 256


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
# (the user, 2026-12-07: "And i want those concepts to be like that in the game, do whatever you need to do to make that
# happen") ChatGPT's own picture of the Quest Tracker's empty frame, ordered for the build
# (masters/gilded_chronicle/production/tracker_frame_empty_take1, tall 1024 x 1536, in its final colours: never toned
# here; docs/plans/design-overhaul.md): a slim blackened iron rail round it (G_RAIL px, its outer edges G_BOX), a
# sculpted brass cap on each corner standing a little out past it, the stone heading band under the top rail, the
# band's lower line (rows G_LINE) with its shade on the Book's parchment (G_SHADE rows), the paper even inside.
# Before it the frame was cut from the pick HUD A (hud_a_no_crimson): its numbers' meaning stands, so the parts that
# lay it (KitBookHud.lua's Kit:BookFrame) read the same data.
GILDED = os.path.join(MASTERS, "gilded_chronicle", "production")
G_FRAME = "tracker_frame_empty_take1"
G_BOX = (30, 38, 993, 1495)       # the rails' outer edges: left, top, and one past the right and the bottom
G_RAIL = 24
G_STORE = 16 / G_RAIL             # stored px a master px: the rail 16 px, as the frame's before it
G_SIDE = (190, 1360)              # the left rail's rows clear of the caps
G_LINE = (150, 165)               # the band's lower line, rows
G_SHADE = 14                      # ... and its shade on the paper under it
G_ACROSS = (85, 940)              # ... its columns clear of its two ends
G_PERIOD, G_FADE = 768, 36        # one repeat of a rail (512 px stored) and what of its end is laid over its start
# a box round each brass cap (master px), wide of it
G_CAPS = {"tl": (4, 12, 170, 210), "tr": (854, 12, 1020, 210), "bl": (4, 1330, 170, 1526), "br": (854, 1330, 1020, 1526)}
# the paper: a square of the page clear of every shade (its left, its top, its side: one copy 512 px, the rest laid
# over its start), stored 256 px -- 2.4 px a unit where the tracker draws it (G_WEIGHT: KitBookHud.lua's
# BH.TRACKER_K, the weight the tracker lays the frame at)
G_PAPER = (224, 480, 576)
G_WEIGHT = 0.6
# the inner line's corner: square (the painting's caps round the paper's corners themselves)
IN_RADIUS = 0


def gilded(name):
    with Image.open(os.path.join(GILDED, name + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    a[..., 3] = np.clip(a[..., 3] * 255 / 252, 0, 255)
    return a


def frame_profiles():
    """the outer rail and the inner line (with the paper's shade), as columns repeating down (the outer edge at x 0),
    at their stored size; and the line's px"""
    m = gilded(G_FRAME)
    y0, y1 = G_SIDE
    outer = seamless(m[y0:y1, G_BOX[0]:G_BOX[0] + G_RAIL].copy(), G_PERIOD, G_FADE, 0)
    outer[..., 3] = 255
    r0, r1 = G_LINE
    x0, x1 = G_ACROSS
    n = r1 - r0
    inner = m[r0:r1 + G_SHADE, x0:x1].transpose(1, 0, 2).copy()        # (down its length, its stone side at x 0)
    lp = float(np.median(lum(m[r1 + G_SHADE + 8:r1 + G_SHADE + 40, x0:x1])))
    inner = shade_out(inner, (slice(None), slice(n, None)), lp)
    inner = seamless(inner, G_PERIOD, G_FADE, 0)
    inner[:, :n, 3] = 255
    long = round(G_PERIOD * G_STORE)
    outer = periodic_resize(outer, round(outer.shape[1] * G_STORE), long, 0)
    inner = periodic_resize(inner, round(inner.shape[1] * G_STORE), long, 0)
    n = round(n * G_STORE)
    outer[..., 3] = 255
    inner[:, :n, 3] = 255
    return outer, inner, n


# (the user, 2026-12-07, of the first build cut into caps, thin rails and a flat paper tile: "you keep insisting on
#  Recreating the Artwork Chat GPT Creates instead of just using the thing that he made for you ... super detailed
#  parchment, depth, shadowing, almost 3D-Like, thats what i want for everything else") The tracker's frame WHOLE:
#  ChatGPT's painting itself at half its size -- the rail, the caps, the stone band and the page with its shaded edges
#  together, nothing of it redrawn -- and under it in the same file its own foot once more, its upper edge fading in
#  (alpha only): laid over the end of the body, wherever a shorter tracker cuts it. Master px:
SHEET_K = 0.5
SHEET_FILE = (512, 1024)
SHEET_BAND = (62, 152)     # the stone band between the upper rail and its lower line, rows
SHEET_LINE = 160           # the lower line's end: the page under it
SHEET_MID = 420            # from here to the foot the page is even down its length: what a very tall tracker repeats
SHEET_FOOT = 1380          # the foot's first row: the page's lower end, the rail and the lower caps
SHEET_FADE = 48            # ... over this many rows before it the foot fades in
SHEET_PAGE = 26            # the page's edge from the rail's outer edge, px (the rail, its inner line and its shade)
SHEET_GAP = 8              # file rows between the painting and its foot
SHEET_CAP = 84             # a corner's cap reaches this far in from the rail's outer edge, px
SHEET_PAST = 13            # ... and stands this far out past it


def sheet():
    """(the file's picture, its numbers in file px)"""
    m = gilded(G_FRAME)
    h, w = m.shape[:2]
    k = SHEET_K
    fw, fh = SHEET_FILE
    out = np.zeros((fh, fw, 4), np.float32)
    whole = resize(m, round(w * k), round(h * k))
    out[:whole.shape[0], :whole.shape[1]] = whole
    foot = m[SHEET_FOOT - SHEET_FADE:].copy()
    foot[:SHEET_FADE, :, 3] *= (np.arange(SHEET_FADE, dtype=np.float32) / SHEET_FADE)[:, None]
    foot = resize(foot, round(w * k), round(foot.shape[0] * k))
    at = whole.shape[0] + SHEET_GAP
    assert at + foot.shape[0] <= fh, "the foot does not fit under the painting"
    out[at:at + foot.shape[0], :foot.shape[1]] = foot
    data = {
        "size": SHEET_FILE,
        # the rails' outer edges (left, top, right, bottom), the band's rows, its lower line's end, where the even
        # page starts, the foot's first row, the painting's last row
        "box": tuple(r3(v * k) for v in G_BOX),
        "band": tuple(r3(v * k) for v in SHEET_BAND),
        "line": r3(SHEET_LINE * k), "mid": r3(SHEET_MID * k), "foot": r3(SHEET_FOOT * k), "fade": r3(SHEET_FADE * k),
        "page": r3(SHEET_PAGE * k), "cap": r3(SHEET_CAP * k), "past": r3(SHEET_PAST * k),
        # the foot's copy: its first row in the file (the fade's start) and its rows
        "foot_at": at, "foot_rows": foot.shape[0],
    }
    return out, data


def paper():
    """the paper tile, seamless both ways: (the file's picture, one copy's side in units, what was measured) -- the
    new frame's own page, ChatGPT's painting of the Book's parchment (the paler family tile of the Design Standard's
    art request 2 led away from the Book: dropped, the user 2026-12-07 "I like the parchment in the book")"""
    m = gilded(G_FRAME)
    x, y, s = G_PAPER
    a = m[y:y + s, x:x + s].copy()
    a = seamless(seamless(a, 512, s - 512, 1), 512, s - 512, 0)
    a[..., 3] = 255
    out = periodic_resize(periodic_resize(a, 256, 512, 1), 256, 256, 0)
    out[..., 3] = 255
    units = 512 * G_STORE * FRAME_U * G_WEIGHT
    med = np.median(out[..., :3].reshape(-1, 3), 0)
    report = ["the tracker frame's own page, median #%02X%02X%02X, 256 px a copy, %.2f px a unit at the tracker"
              % (int(med[0]), int(med[1]), int(med[2]), 256 / units)]
    return out, units, report


def brass_mask(a):
    rgb = a[..., :3] / 255
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    sat = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    return (hue > 15) & (hue < 62) & (sat > 0.3) & (mx > 0.16) & (a[..., 3] > 128)


def warm(a):
    """a's hue (degrees), its saturation and its value, and where it is solid"""
    rgb = a[..., :3] / 255
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return hue, np.where(mx > 0, d / np.maximum(mx, 1e-6), 0), mx, a[..., 3] > 128


def cap(m, key):
    """a corner's brass cap alone, at its stored size, and how far it stands out past the frame's corner (stored px:
    across, down). The brass is told by its hue and its strong colour (the iron rails are of that hue, but dull). The
    parchment beside the lower caps is of that colour too, a dark outline between them: the paper is found first (the
    even warm ground joined to the box's far corner) and taken off; the cap is the brass joined to the frame's own
    corner, with the outline round it"""
    from scipy import ndimage
    x0, y0, x1, y1 = G_CAPS[key]
    a = m[y0:y1, x0:x1].copy()
    hue, sat, val, solid = warm(a)
    tone = (hue > 15) & (hue < 62) & solid
    h, w = a.shape[:2]
    # the paper: from the box's corner farthest from the frame's
    lab, n = ndimage.label(ndimage.binary_opening(tone & (val > 0.5) & (sat > 0.3) & (sat < 0.75), iterations=2))
    py = slice(4, 28) if key[0] == "b" else slice(h - 28, h - 4)
    px = slice(w - 28, w - 4) if key[1] == "l" else slice(4, 28)
    ids = np.bincount(lab[py, px][lab[py, px] > 0])
    page = ndimage.binary_dilation(lab == int(np.argmax(ids)), iterations=2) if len(ids) else np.zeros_like(tone)
    loose = tone & (val > 0.16) & ~page
    lab, n = ndimage.label(ndimage.binary_opening(loose & (sat > 0.55), iterations=2))
    # (the frame's corner in the box, a little in: the cap's rivet stands there)
    cx = (G_BOX[0] + 16 if key[1] == "l" else G_BOX[2] - 16) - x0
    cy = (G_BOX[1] + 16 if key[0] == "t" else G_BOX[3] - 16) - y0
    seed = lab[cy - 14:cy + 14, cx - 14:cx + 14]
    ids = np.bincount(seed[seed > 0])
    if not len(ids):
        raise SystemExit("no brass at the %s corner of %s" % (key, G_FRAME))
    keep = lab == int(np.argmax(ids))
    keep = ndimage.binary_dilation(keep, iterations=3) & loose
    # (its rivet is dull metal in a ring of brass: the ring closed first, then what it holds)
    keep = ndimage.binary_fill_holes(ndimage.binary_closing(np.pad(keep, 8), iterations=4)[8:-8, 8:-8] | keep)
    edge = np.ones_like(keep)
    edge[2:-2, 2:-2] = False
    if (keep & edge).any():
        raise SystemExit("the %s cap of %s runs out of its box" % (key, G_FRAME))
    keep = ndimage.binary_dilation(keep, iterations=3) & solid & ~page          # (its dark outline)
    soft = ndimage.gaussian_filter(keep.astype(np.float32), 0.8)
    a[..., 3] = np.minimum(a[..., 3], soft * 255)
    ys, xs = np.where(a[..., 3] > 8)
    left, top, right, bottom = x0 + xs.min(), y0 + ys.min(), x0 + xs.max() + 1, y0 + ys.max() + 1
    out_x = (G_BOX[0] - left) if key[1] == "l" else (right - G_BOX[2])
    out_y = (G_BOX[1] - top) if key[0] == "t" else (bottom - G_BOX[3])
    a = tight(a)
    a = resize(a, round(a.shape[1] * G_STORE), round(a.shape[0] * G_STORE))
    return a, (out_x * G_STORE, out_y * G_STORE)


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


def stone(px=STONE_PX):
    """the stone's repeat, px a side (the trade window's frame holds it at 512 px a copy, in its master's own px)"""
    m = master("hud_a_backdrop")
    a = box(m, BAR_STONE)
    a = seamless(seamless(a, 288, 16, 1), 288, 16, 0)
    s = periodic_resize(a, px, 288, 1)
    s = periodic_resize(s, px, px, 0)
    s[..., 3] = 255
    return s


# ------------------------------------------------------------------------------------------------------- the plates
# hud_a_plates (master px, boxes round each: cut tight by alpha)
PLATES = {
    "tab_rest": (70, 220, 470, 330), "tab_lit": (540, 195, 990, 352), "tab_hover": (1060, 220, 1465, 330),
    "input": (982, 510, 1500, 590),
    "rule": (90, 770, 1450, 796),
}
# each one's ends (px of its tight cut) for three slices; drawn by its height
PLATE_ENDS = {"tab_rest": 40, "tab_lit": 52, "tab_hover": 40, "input": 26, "rule": 60}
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
# trade_a_empty (master px): the window; its banner, the portrait ring, a side's panel, the divider
TR_WINDOW = (36, 10, 1220, 1236)
TR_BANNER = (232, 4, 1026, 128)
TR_RING = (130, 112, 270, 252)
TR_DIVIDER = (606, 140, 648, 1180)
TR_CORNER = 160        # the window's corner ornaments' square (master px)
# a side's panel: the paper inside ChatGPT's inset outline (one complete outline on a flat ground; its rulings:
# BuildData/output/design_standard/gpt/answer_art_request3_*.md)
INSET_SRC = os.path.join(MASTERS, "book_hud", "gpt_request3", "trade_inset_outline_take1.png")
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


# the static plates (2.1.117, the Design Standard's 4.8; ChatGPT's art request 6, its rulings in
# BuildData/output/design_standard/gpt/answer_art_request6_*.md): the Quest Tracker's heading plate and the trade
# window's name plate, each ChatGPT's own picture of the whole plate on a flat ground, in its final colours -- no tone
# curve and no redrawn rim. Each: its picture, and its stored height px (two a unit of its drawn height: 24 and 20)
STATIC_DIR = os.path.join(MASTERS, "book_hud", "gpt_request6")
STATIC = {"name": ("name_plate_take2.png", 40)}     # (the heading plate: the tracker's pieces, below)
STATIC_WARM = 14       # a px this much redder than blue is the rim's metal (the ground and the face are grey)
STATIC_END = 3         # an end reaches to where outline and face run straight, and this many painted px on


def static_plate(name):
    """a static plate lifted off its picture's ground (all its metal rim closes) at its stored size by one resize,
    and its two ends (stored px): what a plate drawn in three parts keeps whole, the middle between them stretched"""
    from scipy import ndimage
    file, high = STATIC[name]
    with Image.open(os.path.join(STATIC_DIR, file)) as im:
        rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    metal = ndimage.binary_opening((rgb[..., 0] - rgb[..., 2]) > STATIC_WARM, iterations=1)
    lab, n = ndimage.label(metal)
    rim = lab == (int(np.argmax(ndimage.sum(metal, lab, range(1, n + 1)))) + 1)
    whole = ndimage.binary_fill_holes(rim)
    ys, xs = np.nonzero(whole)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    face = (whole & ~rim)[y0:y1, x0:x1]
    lab, n = ndimage.label(face)
    face = lab == (int(np.argmax(ndimage.sum(face, lab, range(1, n + 1)))) + 1)
    rim, whole = rim[y0:y1, x0:x1], whole[y0:y1, x0:x1]
    # (the outline's last px are part ground: left out, so the plate's edge is its own metal)
    a = np.dstack([rgb[y0:y1, x0:x1], ndimage.binary_erosion(whole, iterations=1) * np.float32(255)])
    # the ends: the columns before the outline and the face run straight (told on the middle third's)
    cols = np.arange(whole.shape[1])
    edge = [ndimage.median_filter(np.array([f(np.nonzero(m[:, x])[0]) if m[:, x].any() else -1 for x in cols]), 9)
            for m, f in ((whole, np.min), (whole, np.max), (face, np.min), (face, np.max))]
    third = slice(len(cols) // 3, 2 * len(cols) // 3)
    straight = np.all([np.abs(e - np.median(e[third])) <= 2 for e in edge], axis=0)
    # (the middle: the longest run of straight columns -- a column of an end may be straight by itself)
    step = np.flatnonzero(np.diff(np.concatenate([[0], straight.astype(np.int8), [0]])))
    runs = step.reshape(-1, 2)
    first, last = runs[np.argmax(runs[:, 1] - runs[:, 0])]
    if last - first < len(cols) // 2:
        raise SystemExit("the %s plate's middle does not run straight between its ends: it goes back to ChatGPT" % name)
    k = high / a.shape[0]
    ends = tuple(int(np.ceil((v + STATIC_END) * k)) for v in (first, len(cols) - last))
    return bleed(resize(a, round(a.shape[1] * k), high)), ends


BANNER_END = 60   # px of the stored banner: an end with its tip and its first fold


def keyed_glow(a):
    """the glow: a light, its alpha from its brightness over the sheet's ground"""
    g = a[..., :3]
    al = np.clip((g.max(-1) - 24) / 200, 0, 1) * (a[..., 3] / 255)
    out = np.zeros_like(a)
    out[..., :3] = np.clip(g / np.maximum(al[..., None], 1e-3), 0, 255) * (al[..., None] > 0.01)
    out[..., 3] = al * 255
    return out


# ------------------------------------------------------------------------------------ the tracker's pieces, redrawn
# ChatGPT's sheet of the Quest Tracker's separate pieces, ordered for the build with the frame
# (masters/gilded_chronicle/production/tracker_pieces_take1, 1536 x 1024 on transparency, final colours), row by row:
# the heading plate; the section plate; the round collapse button at rest, lit and pressed; the quest row's medallion
# ring the same three ways; a rule across and a short rule down. Every piece empty: the game lays its own words,
# glyphs and icons.
G_PIECES = "tracker_pieces_take1"
G_ROWS = (1, 1, 3, 3, 2)
G_HEAD_PX, G_SECTION_PX = 48, 40      # stored heights: two px a unit of the plates' 24 and 20
G_COIN_PX, G_MEDAL_PX = 72, 64        # a round piece's stored square (the medallion two px a unit at its 26)
G_SMALL_PX = 44                       # the coin again for the tracker's own small buttons (two px a unit at their 18:
                                      # a piece drawn at a third of its stored size glitters, the atlas has no mips)
G_RING_OUT = 0.08                     # ... which holds its ring and this share of the ring more a side (its light)
CAP_OUT = {}                          # [corner] = how far its cap stands out past the frame's (stored px), by pieces()


def sheet_parts(m, rows, name=G_PIECES):
    """the separate pieces of a sheet on transparency: their boxes, row by row from the top, each row left to right"""
    from scipy import ndimage
    lab, _ = ndimage.label(ndimage.binary_dilation(m[..., 3] > 40, iterations=6))
    boxes = [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in ndimage.find_objects(lab)]
    boxes = sorted((b for b in boxes if (b[2] - b[0]) * (b[3] - b[1]) > 600), key=lambda b: b[1] + b[3])
    if len(boxes) != sum(rows):
        raise SystemExit("%s holds %d pieces, not the %d ordered" % (name, len(boxes), sum(rows)))
    out, i = [], 0
    for count in rows:
        out.append(sorted(boxes[i:i + count]))
        i += count
    return out


def plate3(a, high):
    """a plate cut in three at its stored height: its picture, and its two ends (stored px) -- to where its outline
    runs straight and a little on, the middle between them the client's to stretch"""
    al = a[..., 3] > 128
    cols = np.arange(al.shape[1])
    top = np.array([np.argmax(al[:, x]) if al[:, x].any() else -9 for x in cols])
    foot = np.array([np.argmax(al[::-1, x]) if al[:, x].any() else -9 for x in cols])
    third = slice(len(cols) // 3, 2 * len(cols) // 3)
    straight = (np.abs(top - np.median(top[third])) <= 1) & (np.abs(foot - np.median(foot[third])) <= 1)
    step = np.flatnonzero(np.diff(np.concatenate([[0], straight.astype(np.int8), [0]])))
    runs = step.reshape(-1, 2)
    first, last = runs[np.argmax(runs[:, 1] - runs[:, 0])]
    if last - first < len(cols) // 2:
        raise SystemExit("a plate of %s does not run straight between its ends" % G_PIECES)
    k = high / a.shape[0]
    more = 0.3 * a.shape[0]            # (the rim's cut corner ends inside the outline's)
    ends = tuple(int(np.ceil((v + more) * k)) for v in (first, len(cols) - last))
    return bleed(resize(a, round(a.shape[1] * k), high)), None, ends


def round_set(m, boxes, store):
    """a round piece's three states, each on one square of `store` px: the ring as it is at rest in the square's
    middle, G_RING_OUT of it clear round it (the lit one's light), its dark stone inside as painted"""
    rest = m[boxes[0][1]:boxes[0][3], boxes[0][0]:boxes[0][2]]
    ys, xs = np.where(rest[..., 3] > 128)
    d = max(xs.max() - xs.min(), ys.max() - ys.min()) + 1
    side = int(round(d * (1 + 2 * G_RING_OUT)))
    out = []
    for b in boxes:
        a = m[b[1]:b[3], b[0]:b[2]]
        ys, xs = np.where(a[..., 3] > 128)
        cx, cy = b[0] + (xs.min() + xs.max() + 1) / 2, b[1] + (ys.min() + ys.max() + 1) / 2
        x0, y0 = int(round(cx - side / 2)), int(round(cy - side / 2))
        sq = m[y0:y0 + side, x0:x0 + side].copy()
        out.append(bleed(resize(sq, store, store)))
    return out


# ----------------------------------------------------------------------------------- the tracker's glyphs, painted
# ChatGPT's sheet of glyphs for the tracker's coins and medallions (masters/gilded_chronicle/production/
# tracker_icons_take1, 1536 x 1024 on transparency, final colours; the user, 2026-12-08, of MelloUI's own drawn glyphs
# on those coins: "dont ever use icons that are not generated by ChatGPT, these ones clearly dont fit"). A strict grid
# of 4 x 3, row by row. Each glyph on one square -- the longest glyph's long side and G_ICON_OUT of it more a side --
# so every one keeps the weight ChatGPT painted it at beside the others; stored twice, for a medallion and for a small
# coin (the atlas has no mips: a piece drawn far under its stored size glitters).
G_ICONS = "tracker_icons_take1"
G_ICON_GRID = (4, 3)
G_ICON_NAMES = ("chevron", "exclaim", "question", "flag",
                "play", "stop", "check", "pin",
                "plus", "minus", "gear", "cross")
G_ICON_OUT = 0.06
G_ICON_PX = (("", 48), ("_s", 26))


def icon_set(sheet=G_ICONS, names=G_ICON_NAMES):
    """name -> the glyph on its square at a stored size (icon_<name>, icon_<name>_s)"""
    m = gilded(sheet)
    H, W = m.shape[:2]
    cols, rws = G_ICON_GRID
    cut = []
    for i, name in enumerate(names):
        r, c = divmod(i, cols)
        cell = m[r * H // rws:(r + 1) * H // rws, c * W // cols:(c + 1) * W // cols]
        ys, xs = np.where(cell[..., 3] > 24)
        if not len(xs):
            raise SystemExit("%s has no glyph in the cell of %s" % (sheet, name))
        if xs.min() == 0 or ys.min() == 0 or xs.max() == cell.shape[1] - 1 or ys.max() == cell.shape[0] - 1:
            raise SystemExit("%s: the glyph %s runs over its cell's edge" % (sheet, name))
        cut.append((name, cell[ys.min():ys.max() + 1, xs.min():xs.max() + 1]))
    side = int(round(max(max(a.shape[:2]) for _, a in cut) * (1 + 2 * G_ICON_OUT)))
    out = {}
    for name, a in cut:
        sq = np.zeros((side, side, 4), np.float32)
        h, w = a.shape[:2]
        oy, ox = (side - h) // 2, (side - w) // 2
        sq[oy:oy + h, ox:ox + w] = a
        for suffix, px in G_ICON_PX:
            out["icon_" + name + suffix] = bleed(resize(sq, px, px))
    return out


# --------------------------------------------------------------------------------------- the minimap, as painted
# ChatGPT's minimap for the build (masters/gilded_chronicle/production; the user, 2026-12-08, of the tracker built this
# way: "It looks good now, start on the minimap"): the frame WHOLE (minimap_frame_empty_take1, 1254 x 1254: the iron
# rail, the brass caps, the crimson cloth with the parchment label and the time plate, as one picture), Services' rail
# plate (minimap_pieces_take1) and the round buttons whole (below). Nothing of it is redrawn: the frame's opening,
# painted a flat grey for the map to stand in, is cut out (the shade the frame throws on it kept, as a shade), the
# rest only resized.
# minimap_sheet.tga holds the frame, its foot once more (fading in, as the tracker's) and the plate (whole: with
# Services on it, it is the frame's foot, as the concept has it -- the frame is then laid without its own).
M_FRAME = "minimap_frame_empty_take1"
M_PIECES = "minimap_pieces_take1"
M_ROWS = (1, 3, 3, 3)                      # the pieces: the plate; the rings middle, large, small (rest, lit, pressed)
M_FILE = (512, 1024)
M_BOX = (61.5, 57.5, 1190.5, 1189.5)       # the rails' outer edges (master px; the caps stand out past them)
M_OPEN = (92.5, 202.5, 1160.5, 1160.5)     # the opening: the middle of the black line round it
M_GREY = 43.0                              # the opening's grey beside the frame's shade
M_SHADE = (10, 14)                         # the shade reaches this far in; cut fading out to here
M_MID, M_FOOT, M_FADE = 300, 1085, 40      # the even side rails from here to the foot; the foot's first row; its fade
M_LABEL = (197, 94, 850, 179)              # the parchment label and the time plate
M_TIME = (924, 95, 1146, 179)
M_GAP = 8
M_PLATE_IN, M_PLATE_END = 19, 115          # the plate's inside: its rows under its rim's upper edge (its px)
M_MID_PX = 48                                           # the middle ring's stored square
M_PREVIEW = 128


def minimap_frame():
    """the frame's painting with its opening cut out: the grey gone, the frame's shade on it kept as black"""
    from scipy import ndimage
    m = gilded(M_FRAME).copy()
    h, w = m.shape[:2]
    L = lum(m)
    sat = m[..., :3].max(-1) - m[..., :3].min(-1)
    flat = (L >= 24) & (L <= 50) & (sat < 10) & (m[..., 3] > 200)
    lab, _ = ndimage.label(flat)
    inside = lab == lab[h // 2, w // 2]
    ys, xs = np.where(inside)
    got = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    if max(abs(a - b) for a, b in zip(got, M_OPEN)) > 4:
        raise SystemExit("%s: the opening found %s is not the one measured %s" % (M_FRAME, got, M_OPEN))
    dist = ndimage.distance_transform_edt(inside)
    key = np.clip(1 - L / M_GREY, 0, 1)
    alpha = np.where(inside, key * np.clip((M_SHADE[1] - dist) / (M_SHADE[1] - M_SHADE[0]), 0, 1), -1)
    # (the two px between the grey and the black line: the line's own soft edge)
    edge = ndimage.binary_dilation(inside, iterations=2) & ~inside & (L < 30) & (sat < 20)
    alpha = np.where(edge, key, alpha)
    cut = alpha >= 0
    m[cut, :3] = 0
    m[cut, 3] = alpha[cut] * 255
    return m


def minimap_sheet():
    """(the file's picture, its numbers in file px, the picker's picture)"""
    m = minimap_frame()
    h, w = m.shape[:2]
    fw, fh = M_FILE
    k = fw / w
    out = np.zeros((fh, fw, 4), np.float32)
    whole = resize(m, fw, round(h * k))
    out[:whole.shape[0]] = whole
    foot = m[M_FOOT - M_FADE:].copy()
    foot[:M_FADE, :, 3] *= (np.arange(M_FADE, dtype=np.float32) / M_FADE)[:, None]
    foot = resize(foot, fw, round(foot.shape[0] * k))
    at = whole.shape[0] + M_GAP
    out[at:at + foot.shape[0]] = foot
    frame = {
        "size": M_FILE, "row0": 0,
        "box": tuple(r3(v * k) for v in M_BOX),
        "line": r3(M_OPEN[1] * k), "mid": r3(M_MID * k), "foot": r3(M_FOOT * k), "fade": r3(M_FADE * k),
        "foot_at": at, "foot_rows": foot.shape[0],
    }
    # the plate WHOLE: its rim as wide as the frame's rails, at their place across the file
    gp = gilded(M_PIECES)
    rows = sheet_parts(gp, M_ROWS, M_PIECES)
    a = box(gp, rows[0][0])
    solid = a[..., 3] > 128
    cols = np.flatnonzero(solid[a.shape[0] // 2])
    rws = np.flatnonzero(solid[:, a.shape[1] // 2])
    rim = (cols.min(), rws.min(), cols.max() + 1, rws.max() + 1)        # the rim's outer edges, px of the cut
    kp = (M_BOX[2] - M_BOX[0]) * k / (rim[2] - rim[0])
    plate = resize(a, round(a.shape[1] * kp), round(a.shape[0] * kp))
    px = int(round(M_BOX[0] * k - rim[0] * kp))
    py = at + foot.shape[0] + M_GAP
    assert px >= 0 and px + plate.shape[1] <= fw and py + plate.shape[0] <= fh, "the plate does not fit in the file"
    out[py:py + plate.shape[0], px:px + plate.shape[1]] = plate
    data = {
        "frame": frame,
        # the plate's picture, its rim's outer edges, and its inside's rows (what the buttons stand in)
        "plate": {
            "pic": (px, py, px + plate.shape[1], py + plate.shape[0]),
            "rim": (r3(px + rim[0] * kp), r3(py + rim[1] * kp), r3(px + rim[2] * kp), r3(py + rim[3] * kp)),
            "inside": (r3(py + (rim[1] + M_PLATE_IN) * kp), r3(py + (rim[1] + M_PLATE_END) * kp)),
        },
        # px of the file: the opening, the label, the time plate
        "open": tuple(r3(v * k) for v in M_OPEN),
        "label": tuple(r3(v * k) for v in M_LABEL),
        "time": tuple(r3(v * k) for v in M_TIME),
    }
    # the picker's picture: the frame as painted, its opening dark
    pm = gilded(M_FRAME)
    side = max(pm.shape[:2])
    sq = np.zeros((side, side, 4), np.float32)
    sq[:pm.shape[0], :pm.shape[1]] = pm
    return out, data, resize(sq, M_PREVIEW, M_PREVIEW), rows


# The round buttons, as the concept has them (the user, 2026-12-08, of the build that put the icons sheet's glyphs on
# the pieces sheet's rings: "The buttons are too small on the edges of the map and the service bar buttons are not 1-1
# the same"): each button WHOLE -- ring, stone and glyph one picture -- out of ChatGPT's concept itself
# (masters/gilded_chronicle/request7_8/minimap_tracker_concept_take1, 1122 x 1402), a disc cut at its ring's outer
# edge, nothing of it redrawn. The circles are the brass's outer edge, fitted on the master (centre and radius, px).
# A button is stored twice, as a glyph is (icon_b_<name>, icon_b_<name>_s: Kit.BookHud's Icon draws either, its Button
# lights it). The buttons the concept does not show are ChatGPT's second sheet, painted to stand on the same rail
# (minimap_buttons_take1, 1536 x 1024 on transparency, 4 x 2: horn, envelope, bed, gavel, chest, hammer and tongs,
# helmet, crosshair -- each whole; its ring's outer edge is its own alpha's). The crosshair, the concept's own button
# in the map's lower right, has no job in the game and is not stored. A Services button of a kind neither shows keeps
# its own picture in a plain ring: the middle ring of the pieces sheet's second picture (_B), whose rings are as heavy
# as the concept's.
M_CONCEPT = os.path.join(MASTERS, "gilded_chronicle", "request7_8", "minimap_tracker_concept_take1.png")
M_BUTTONS = (
    ("wing", 251.3, 651.1, 33.7, "rail"), ("pouch", 340.0, 651.1, 33.7, "rail"),
    ("anvil", 429.7, 651.1, 33.7, "rail"), ("book", 519.4, 651.1, 33.7, "rail"),
    ("horseshoe", 608.1, 651.1, 33.7, "rail"), ("mirror", 697.9, 651.1, 33.7, "rail"),
    ("scroll", 787.5, 651.1, 33.7, "rail"), ("gear", 877.3, 651.1, 33.7, "rail"),
    ("magnifier", 175.2, 77.3, 50.2, "corner"), ("compass", 938.1, 75.5, 48.7, "corner"),
    ("plus", 902.2, 187.6, 22.6, "zoom"), ("minus", 902.2, 264.9, 22.6, "zoom"),
)
M_BUTTON_OUT = 0.05                        # a button's square: its ring and this share of the ring more a side
M_BUTTON_LINE, M_BUTTON_SOFT = 1.5, 1.2    # the disc: the ring's dark outer line kept; its edge fading over this (px)
M_BUTTON_PX = {"rail": (48, 28), "corner": (80,), "zoom": (46, 26)}        # stored: large, small (the atlas is full)
M_MORE = "minimap_buttons_take1"
M_MORE_ROWS = (4, 4)
M_MORE_NAMES = ("horn", "envelope", "bed", "gavel", "chest", "tongs", "helmet", "crosshair")
M_MORE_SKIP = ("crosshair",)
M_RINGS = "minimap_pieces_take1_B"
M_RING_KINDS = (("mm_mid", 1, M_MID_PX),)                                   # (the sheet's row, its stored square)


def minimap_buttons():
    """name -> a concept button on its square at a stored size (icon_b_<name>, icon_b_<name>_s)"""
    with Image.open(M_CONCEPT) as im:
        m = np.asarray(im.convert("RGBA")).astype(np.float32)
    out = {}
    for name, cx, cy, r, kind in M_BUTTONS:
        side = int(round(2 * r * (1 + 2 * M_BUTTON_OUT)))
        x0, y0 = int(round(cx - side / 2)), int(round(cy - side / 2))
        if x0 < 0 or y0 < 0 or x0 + side > m.shape[1] or y0 + side > m.shape[0]:
            raise SystemExit("the concept's button %s runs over the master's edge" % name)
        sq = m[y0:y0 + side, x0:x0 + side].copy()
        ys, xs = np.mgrid[0:side, 0:side].astype(np.float32) + 0.5
        d = np.hypot(xs - (cx - x0), ys - (cy - y0))
        sq[..., 3] = 255 * np.clip((r + M_BUTTON_LINE - d) / M_BUTTON_SOFT + 0.5, 0, 1)
        for suffix, px in zip(("", "_s"), M_BUTTON_PX[kind]):
            out["icon_b_" + name + suffix] = bleed(resize(sq, px, px))
    return out


def more_buttons():
    """name -> a button of ChatGPT's second sheet on its square at a stored size, as minimap_buttons()"""
    m = gilded(M_MORE)
    boxes = [b for row in sheet_parts(m, M_MORE_ROWS, M_MORE) for b in row]
    out = {}
    for name, b in zip(M_MORE_NAMES, boxes):
        a = m[b[1]:b[3], b[0]:b[2]]
        ys, xs = np.where(a[..., 3] > 128)
        w, h = xs.max() - xs.min() + 1, ys.max() - ys.min() + 1
        if abs(w - h) > 0.03 * max(w, h):
            raise SystemExit("%s: the button %s is not round (%d x %d)" % (M_MORE, name, w, h))
        cx, cy = b[0] + (xs.min() + xs.max() + 1) / 2, b[1] + (ys.min() + ys.max() + 1) / 2
        side = int(round(max(w, h) * (1 + 2 * M_BUTTON_OUT)))
        x0, y0 = int(round(cx - side / 2)), int(round(cy - side / 2))
        if x0 < 0 or y0 < 0 or x0 + side > m.shape[1] or y0 + side > m.shape[0]:
            raise SystemExit("%s: the button %s runs over the sheet's edge" % (M_MORE, name))
        if name in M_MORE_SKIP:
            continue
        sq = m[y0:y0 + side, x0:x0 + side]
        for suffix, px in zip(("", "_s"), M_BUTTON_PX["rail"]):
            out["icon_b_" + name + suffix] = bleed(resize(sq, px, px))
    return out


def minimap_pieces(P):
    """the concept's buttons, ChatGPT's further ones, and the plain ring into the atlas"""
    for name, a in list(minimap_buttons().items()) + list(more_buttons().items()):
        P[name] = (a, None, None)
    gp = gilded(M_RINGS)
    rows = sheet_parts(gp, M_ROWS, M_RINGS)
    for kind, row, px in M_RING_KINDS:
        for state, a in zip(ROUND_ROWS, round_set(gp, rows[row], px)):
            P[kind + "_" + state] = (a, None, None)


# -------------------------------------------------------------------------------------------------------- assemble
def pieces():
    """name -> (array at its stored size, its drawn size in units (w, h) or None, its ends px (a, b) or None)"""
    P = {}
    # the frame's caps and the inner line's corner
    fm = gilded(G_FRAME)
    outer, inner, n = frame_profiles()
    for k in G_CAPS:
        a, CAP_OUT[k] = cap(fm, k)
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
    for name in STATIC:
        a, ends = static_plate(name)
        P[name] = (a, None, ends)
    # the round buttons
    for name, a in rounds().items():
        P[name] = (resize(a, ROUND_STORE, ROUND_STORE), None, None)
    # the Quest Tracker's pieces as ChatGPT drew them for the build: the heading plate (in the static one's place),
    # the section plate, the round button (the coin: in round_plain's place), the medallion ring, the two rules
    gp = gilded(G_PIECES)
    rows = sheet_parts(gp, G_ROWS)
    P["head"] = plate3(tight(box(gp, rows[0][0]), 24), G_HEAD_PX)
    P["section"] = plate3(tight(box(gp, rows[1][0]), 24), G_SECTION_PX)
    for state, a in zip(ROUND_ROWS, round_set(gp, rows[2], G_COIN_PX)):
        P["round_plain_" + state] = (a, None, None)
    for state, a in zip(ROUND_ROWS, round_set(gp, rows[2], G_SMALL_PX)):
        P["round_small_" + state] = (a, None, None)
    for state, a in zip(ROUND_ROWS, round_set(gp, rows[3], G_MEDAL_PX)):
        P["medal_" + state] = (a, None, None)
    a = tight(box(gp, rows[4][0]), 24)
    a = resize(a, round(a.shape[1] * 0.5), max(2, round(a.shape[0] * 0.5)))
    P["quest_rule"] = (bleed(a), None, (a.shape[1] * 0.25, a.shape[1] * 0.25))
    a = tight(box(gp, rows[4][1]), 24)
    a = resize(a, max(2, round(a.shape[1] * 0.5)), round(a.shape[0] * 0.5))
    P["quest_bar"] = (bleed(a), None, (a.shape[0] * 0.3, a.shape[0] * 0.3))
    # the glyphs on the round buttons and the medallions, ChatGPT's own
    for name, a in icon_set().items():
        P[name] = (a, None, None)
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
    # (2.1.117: its ends, px -- a banner that resizes keeps them whole and repeats what lies between, BH.LayBanner)
    P["banner"] = (resize(a, round(a.shape[1] * 0.6), round(a.shape[0] * 0.6)), None, (BANNER_END, BANNER_END))
    a = box(te, TR_RING)
    P["ring"] = (resize(ring_hollow(a), 96, 96), None, None)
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


def strips_and_rails(inset):
    """the repeating pieces: rows of strips.tga (across), columns of rails.tga (down). Each named by its side; its
    depth in px of the file and in units. `inset`: the trade inset's cut (its edges' repeats, laid whole along the
    file, never resized)"""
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
    for side, tile in inset["edges"].items():
        depth = inset["depth"] / inset["px"]
        if side in ("top", "bottom"):
            assert STRIP_W % tile.shape[1] == 0, tile.shape
            rows["inset_" + side] = (np.tile(tile, (1, STRIP_W // tile.shape[1], 1)), depth)
        else:
            assert RAIL_H % tile.shape[0] == 0, tile.shape
            cols["inset_" + side] = (np.tile(tile, (RAIL_H // tile.shape[0], 1, 1)), depth)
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
    st = stone(512)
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


REPORT = []    # what the last build measured (printed after the files)


def build():
    files = {}
    P = pieces()
    msh, minimap_data, mprev, _ = minimap_sheet()
    minimap_pieces(P)
    inset = book_inset_outline.cut(INSET_SRC)
    for nm, c in inset["corners"].items():
        P["inset_" + nm] = (c, (c.shape[1] / inset["px"], c.shape[0] / inset["px"]), None)
    atlas, boxes = pack(P, ATLAS)
    files[os.path.join(OUT_DIR, "hud.tga")] = tga(atlas)
    sc, rc_canvas, strips, rails, n = strips_and_rails(inset)
    files[os.path.join(OUT_DIR, "strips.tga")] = tga(sc)
    files[os.path.join(OUT_DIR, "rails.tga")] = tga(rc_canvas)
    st = stone()
    files[os.path.join(OUT_DIR, "stone.tga")] = tga(st)
    pp, paper_units, paper_report = paper()
    REPORT[:] = ["paper: " + line for line in paper_report]
    REPORT.append("paper: one copy %.3f units a side on the screen" % paper_units)
    REPORT.extend("inset: " + line for line in inset["report"])
    files[os.path.join(OUT_DIR, "paper.tga")] = tga(pp)
    sh, sheet_data = sheet()
    files[os.path.join(OUT_DIR, "tracker_sheet.tga")] = tga(sh)
    files[os.path.join(OUT_DIR, "minimap_sheet.tga")] = tga(msh)
    files[os.path.join(OUT_DIR, "minimap_preview.tga")] = tga(mprev)
    files[os.path.join(OUT_DIR, "bar_preview.tga")] = tga(bar_preview(P, sc, strips, rc_canvas, rails, st))
    tf = trade_frame()
    tw, th = tf.shape[1], tf.shape[0]
    k = 1024 / max(tw, th)
    tf = resize(tf, round(tw * k), round(th * k))
    canvas, share = nine_file(tf, (1024, 1024))
    files[os.path.join(OUT_DIR, "trade.tga")] = tga(canvas)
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
        # (cap_out: how far each cap stands out past the frame's corner, px across and down; ring_out: what a round
        #  piece's square holds round its ring, a share of the ring; button_out: the same of a whole button's)
        "frame": {"U": r3(FRAME_U), "line": n, "radius": IN_RADIUS,
                  "cap_out": {k: (r3(v[0]), r3(v[1])) for k, v in CAP_OUT.items()},
                  "ring_out": G_RING_OUT, "button_out": M_BUTTON_OUT},
        "bar": {"band": 37, "corner_band": 37, "share": r3(BAR_BAND), "trough_fill": TROUGH_FILL},
        "stone": STONE_UNITS,
        "paper": r3(paper_units),
        "sheet": sheet_data,
        "minimap": minimap_data,
        # a trade side's panel: its paper `paper` units in from its box (hidden under the outline on every side and
        # round every corner), an edge's one repeat across and down, and the units one copy of strips.tga's width
        # and of rails.tga's height stand for
        "inset": {"paper": r3(inset["inset"]), "across": r3(inset["tile"]["top"] / inset["px"]),
                  "down": r3(inset["tile"]["left"] / inset["px"]), "strip": r3(STRIP_W / inset["px"]),
                  "rail": r3(RAIL_H / inset["px"])},
        # (each nine's corner square, px of its file: the frame's ornaments' square and the glow's edge)
        "trade": {"frame": {"w": tf.shape[1], "h": tf.shape[0], "u": r3(share[0]), "v": r3(share[1]),
                            "margin": round(TR_CORNER * k)},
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
--   paper                              Media/Hud/paper.tga: the same, the paper in the chat's frame
--   sheet                              Media/Hud/tracker_sheet.tga (size): the Quest Tracker's frame WHOLE, ChatGPT's
--                                      painting itself -- px of the file: box = the rails' outer edges (left, top,
--                                      right, bottom), band = the stone band's rows, line = its lower line's end,
--                                      page = the page's edge in from the rail's outer edge, mid = from here the
--                                      page is even down its length, foot = the foot's first row; and the foot once
--                                      more under the painting, fading in over `fade` rows: foot_at = its first row
--                                      in the file, foot_rows = how many
--   minimap                            Media/Hud/minimap_sheet.tga: the minimap's frame WHOLE, ChatGPT's painting, and
--                                      Services' rail plate under it -- `frame` a sheet as above (row0 = its
--                                      first row in the file); `plate` the plate whole: pic = its picture's box, rim
--                                      = its rim's outer edges, inside = the rows its buttons stand in (first, one
--                                      past the last); open, label, time = the opening's, the parchment label's and
--                                      the time plate's boxes (px of the file: left, top, right, bottom). The round
--                                      buttons WHOLE (out of the concept, and ChatGPT's further ones) are pieces
--                                      icon_b_<name> (and _s), their square frame.button_out of the ring more a
--                                      side; the plain ring for a button without one: mm_mid_rest / _lit / _pressed
--   inset                              a trade side's panel (the paper inside ChatGPT's inset outline: the pieces
--                                      inset_tl .. inset_br, the strips inset_top / inset_bottom, the rails
--                                      inset_left / inset_right): paper = how far in the paper starts, across /
--                                      down = an edge's one repeat, strip / rail = the units one copy of
--                                      strips.tga's width / rails.tga's height stands for
--   trade                              trade.tga, glow.tga: each piece's px (w, h), its share of its file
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
    for nm in ("trade.tga", "glow.tga", "stone.tga"):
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
    for line in REPORT:
        print(line)
    if check and stale:
        sys.exit(1)


if __name__ == "__main__":
    main()
