"""
The minimap's "Book frame" in Oldschool's look, AS CHATGPT PAINTED IT (2.1.117; the user, 2026-12-08, of the frame
built from one painting cut to the map's height, a second painting's plate laid twice and buttons placed by shares:
"can we rework the Minimap, the ingame one deviates from the Concept too much, we have this "recreate from Concept"
issue there which causes it to lose the depth, detail and slight 3d effect that it has on the concept").
Plan: docs/plans/minimap-rework.md.

ChatGPT painted the concept's minimap again for the game's own map, 268 wide for 198 tall (the order MINIMAP 1, four
takes: masters/gilded_chronicle/production/minimap_whole_take4, painted over a guide made from take 3 whose opening was
too wide) -- the iron frame, the brass, the crimson cloth with the empty name label and time plate, the magnifier and
the compass sundial painted on the top corners, the empty services channel under the map -- and the same frame closing
right under the map (the order MINIMAP 1b) for a map whose Services stand elsewhere. Nothing of it is redrawn: each
painting is cropped and resized once; the map's grey opening is cut out, the frame's own shade on it kept as a shade
(black, its alpha the painted darkening of the grey).

  Media/Minimap/frame.tga    the painting with the services channel, as Kit.BookHud's sheet lays a painting (BH.Sheet):
                             from its top down as far as the frame goes, the channel's even middle laid again for each
                             further row of Services' buttons, its own foot (the channel's lower end, the lower rail and
                             brackets, its upper edge fading in) over the end
  Media/Minimap/closed.tga   the painting without the channel (the frame closes under the map)
  Media/Minimap/bar.tga      Services' bar standing alone under the closed frame (Services not merged): ChatGPT's
                             painting of the frame's channel as its own piece, laid as the frame is (BH.Sheet)
  Media/Minimap/parts.tga    the loose parts, each whole: the two painted corner buttons cut out of the stored frame
                             itself (the same px: laid over the painting they are the painting, lit by the button's own
                             light), the concept's round buttons (Services' rail, zoom in and out) and ChatGPT's further
                             ones (minimap_buttons_take1), the plain ring (minimap_pieces_take1_B's middle ring)
  Media/Minimap/preview.tga  the configurator's tile of the "Book frame" (128 px)
  Media/MinimapBook.lua      their numbers (ns.MinimapBookData)

    python Tools/make_book_minimap.py             write them
    python Tools/make_book_minimap.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np
from PIL import Image

from make_book_backpack import bleed, resize
from make_book_hud import sheet_parts
from make_book_tooltip import lua, r4, tga
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
CONCEPT = os.path.join(MASTERS, "gilded_chronicle", "request7_8", "minimap_tracker_concept_take1.png")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Minimap")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "MinimapBook.lua")
PAD = 2
GAP = 8                    # file rows between a painting and its foot
MAP_W = 268.0              # the game's map the paintings are for (Core/LayoutFit.lua's DESIGN, the module's default)
STORE = 2.4                # a frame's stored px a unit at that map's width (the Design Standard: at most 2.8)

# ------------------------------------------------------------------------------------------------------ the frames
# Master px. crop: the painting with what stands out past its rails (the corner buttons, the brackets); box: the
# rails' outer edges (left, top, one past the right and the bottom); open: the map's opening inside its black line;
# label / time: the name label's and the time plate's parchment; discs: the corner buttons' middle and outer radius
# (the brass and its dark outline); channel: the services channel's stone inside its rails (left, top, right, bottom);
# mid .. foot: the channel's even middle (what each further row of buttons lays again), `fade` rows before the foot
# fading in. The opening is found again on the master and must lie within OPEN_TOL of the measured one.
BODY = {"master": "minimap_whole_take4", "crop": (8, 44, 1246, 1204), "box": (64, 69, 1189, 1191),
        "open": (135, 258, 1118, 979), "label": (287, 124, 750, 221), "time": (828, 118, 1027, 221),
        "discs": {"track": (117.0, 159.5, 96.5), "clock": (1135.0, 160.0, 96.5)},
        "channel": (118, 1003, 1136, 1147), "mid": 1022, "foot": 1064, "fade": 40}
# The frame closing under the map: ChatGPT's own (the order MINIMAP 1b) made the map taller each time it was asked
# (1.26 and 1.28 : 1, where the game's map is 1.36), so the closed frame is the body above with the closed painting's
# lower end as its foot -- from its opening's lower line down: the line, the one lower rail, the small corner pieces and
# the large brackets -- its upper `fade` rows fading in over the body, as every painting's own foot is laid. Master px
# of the closed painting: its rails' outer edges (the body's are 2 px narrower: it is brought to the body's width),
# its opening (found again as the body's), the rows its foot is cut from (its line's first row, the painting's end).
CLOSED = {"master": "minimap_closed_take1", "box": (63, 82, 1190, 1112), "open": (135, 274, 1120, 1056),
          "rows": (1056, 1130), "fade": 40}
FILE = (1024, 1024)
OPEN_TOL = 3
REACH_A = 16               # a stored px's alpha from which it counts as painted (how far a painting reaches past its rails)
GREY_RING = (70, 110)      # the grey's own level: its median this far in from the opening's line (master px)
SHADE = (36, 56)           # the frame's shade on the grey: kept whole this far in, fading out to here (master px)
SHADE_MIN = 0.03           # (a darkening under this is the grey's own unevenness, not the shade)
LINE_L = 14                # the black line round the opening: darker than this (what it encloses is the opening)
PREVIEW = 128

# ------------------------------------------------------------------------------------------------------- the parts
# The round buttons as the concept has them (the user, 2026-12-08: "The buttons are too small on the edges of the map
# and the service bar buttons are not 1-1 the same"): each WHOLE -- ring, stone and glyph one picture -- out of
# ChatGPT's concept itself, a disc cut at its ring's outer edge (centre and radius fitted on the master, px). The
# corner buttons of the concept are the painting's own now (cut out of the stored frame below), the concept's
# crosshair has no job in the game. Stored twice, a large and a small copy (BH.Icon takes the small one for a button
# drawn under BH.ICON_SMALL screen px).
BUTTONS = (
    ("wing", 251.3, 651.1, 33.7, "rail"), ("pouch", 340.0, 651.1, 33.7, "rail"),
    ("anvil", 429.7, 651.1, 33.7, "rail"), ("book", 519.4, 651.1, 33.7, "rail"),
    ("horseshoe", 608.1, 651.1, 33.7, "rail"), ("mirror", 697.9, 651.1, 33.7, "rail"),
    ("scroll", 787.5, 651.1, 33.7, "rail"), ("gear", 877.3, 651.1, 33.7, "rail"),
    ("plus", 902.2, 187.6, 22.6, "zoom"), ("minus", 902.2, 264.9, 22.6, "zoom"),
)
BUTTON_OUT = 0.05                    # a button's square: its ring and this share of the ring more a side (the same
#                                      as make_book_hud.py's, Kit.BookHud's frame.button_out: BH.ButtonSide)
BUTTON_LINE, BUTTON_SOFT = 1.5, 1.2  # the disc: the ring's dark outer line kept; its edge fading over this (px)
BUTTON_PX = {"rail": (48, 28), "zoom": (46, 26)}
MORE = "minimap_buttons_take1"       # ChatGPT's further buttons for the same rail, 4 x 2 on transparency
MORE_ROWS = (4, 4)
MORE_NAMES = ("horn", "envelope", "bed", "gavel", "chest", "tongs", "helmet", "crosshair")
MORE_SKIP = ("crosshair",)
# the plain button for a Services kind with no button of its own (Services' own picture in it): ChatGPT's blank button
# in the rail's style (the order MINIMAP 2; its first take's stone too light and grey, its brass too bright and thick
# beside the concept's buttons), cut as the further buttons are, icon_b_ring
RING = "minimap_ring_take2"
DISC_SOFT = 0.75                     # file px: a painted corner button's cut edge fading
PARTS_SHEET = (1024, 512)


def gilded(name):
    with Image.open(os.path.join(PROD, name + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    # (ChatGPT's alpha stops at 252 or 253: a solid px is 255 here)
    a[..., 3] = np.clip(a[..., 3] * 255 / 252, 0, 255)
    return a


def lum(a):
    return a[..., :3] @ np.array([0.299, 0.587, 0.114], np.float32)


def found_opening(m, d):
    """the opening's grey found again on the master: the even grey's box round the middle, grown to its black line"""
    from scipy import ndimage
    L = lum(m)
    sat = m[..., :3].max(-1) - m[..., :3].min(-1)
    grey = (sat < 14) & (L > 60) & (L < 170)
    x0, y0, x1, y1 = d["open"]
    lab, _ = ndimage.label(grey)
    mid = lab[(y0 + y1) // 2, x0 + 80]          # (the grey beside the left edge: the middle may be stained)
    ins = lab == mid
    rows = np.flatnonzero(ins[:, x0 + 80])
    cols = np.flatnonzero(ins[y0 + 80])
    # the shade's darkest px next to the line are under 60: from the grey's end walk out to the line (L under 12)
    def walk(line, start, step):
        i = start
        while 0 < i < len(line) - 1 and line[i] >= 12:
            i += step
        return i
    top = walk(L[:, x0 + 80], rows.min(), -1) + 1
    bot = walk(L[:, x0 + 80], rows.max(), 1)
    left = walk(L[y0 + 80], cols.min(), -1) + 1
    right = walk(L[y0 + 80], cols.max(), 1)
    return left, top, right, bot


def cut_opening(m, d):
    """the painting with its grey opening cut out: what the black line round the opening encloses (its rounded
    corners stay the frame's, as painted) loses its grey; the frame's shade on it is kept as black, its alpha the
    painted darkening of the grey. -> (the painting, the grey's own level, how many px of the opening's box are the
    frame's)"""
    from scipy import ndimage
    got = found_opening(m, d)
    if max(abs(a - b) for a, b in zip(got, d["open"])) > OPEN_TOL:
        raise SystemExit("%s: the opening found %s is not the one measured %s" % (d["master"], got, d["open"]))
    x0, y0, x1, y1 = d["open"]
    h, w = m.shape[:2]
    L = lum(m)
    box = np.zeros((h, w), bool)
    box[y0:y1, x0:x1] = True
    lab, _ = ndimage.label(box & (L >= LINE_L))
    ins = lab == lab[(y0 + y1) // 2, x0 + 80]
    dist = ndimage.distance_transform_edt(ins)
    ring = ins & (dist > GREY_RING[0]) & (dist < GREY_RING[1])
    grey = float(np.median(L[ring]))
    dark = np.clip(1 - L / grey, 0, 1)
    dark = np.where(dark < SHADE_MIN, 0, dark)
    keep = np.clip((SHADE[1] - dist) / (SHADE[1] - SHADE[0]), 0, 1)
    out = m.copy()
    out[ins, :3] = 0
    out[ins, 3] = 255 * dark[ins] * keep[ins]
    return out, grey, int((box & ~ins).sum())


def fading(a, n):
    """a foot's upper n rows fading in (alpha only)"""
    a = a.copy()
    a[:n, :, 3] *= ((np.arange(n, dtype=np.float32) + 0.5) / n)[:, None]
    return a


def frames():
    """(the file -- the body, the channel's foot, the closed frame's foot --, the two frames' numbers in file px as
    Kit.BookHud's sheet reads them, the corner buttons' pictures, a line for the log)"""
    d = BODY
    m, grey, corners = cut_opening(gilded(d["master"]), d)
    cx0, cy0, cx1, cy1 = d["crop"]
    bx0, by0, bx1, by1 = d["box"]
    ox0, oy0, ox1, oy1 = d["open"]
    unit = MAP_W / (ox1 - ox0)                          # units a master px at the map's width
    k = STORE * unit                                    # stored px a master px
    W, H = FILE
    out = np.zeros((H, W, 4), np.float32)
    w, h = round((cx1 - cx0) * k), round((cy1 - cy0) * k)
    assert w <= W and h <= H, "the painting is larger than its file"
    out[:h, :w] = resize(m[cy0:cy1, cx0:cx1], w, h)
    # the channel's foot: the body's own end once more
    foot = fading(m[d["foot"] - d["fade"]:cy1, cx0:cx1], d["fade"])
    fh = round(foot.shape[0] * k)
    at = h + GAP
    out[at:at + fh, :w] = resize(foot, w, fh)
    # the closed frame's foot: the closed painting from its opening's lower line down, brought to the body's width and
    # place across, its line on the body's
    c = CLOSED
    cm, _, _ = cut_opening(gilded(c["master"]), c)
    kc = k * (bx1 - bx0) / float(c["box"][2] - c["box"][0])     # (its rails 2 px wider: the body's width)
    r0, r1 = c["rows"]
    n = c["fade"]
    left = c["box"][0] - (bx0 - cx0) * (bx1 - bx0) / float(c["box"][2] - c["box"][0])   # its column at the body's crop
    span = (cx1 - cx0) * (c["box"][2] - c["box"][0]) / float(bx1 - bx0)
    l0, l1 = int(round(left)), int(round(left + span))
    cfoot = fading(cm[r0 - n:r1, max(l0, 0):l1], n)
    if l0 < 0:
        cfoot = np.pad(cfoot, ((0, 0), (-l0, 0), (0, 0)))
    ch = round(cfoot.shape[0] * kc)
    cat = at + fh + GAP
    assert cat + ch <= H, "the closed frame's foot does not fit in the file"
    out[cat:cat + ch, :w] = resize(cfoot, w, ch)
    out = bleed(out)

    def X(v):
        return r4((v - cx0) * k)

    def Y(v):
        return r4((v - cy0) * k)

    def B(b):
        return (X(b[0]), Y(b[1]), X(b[2]), Y(b[3]))

    common = {"file": "frame", "size": (W, H), "row0": 0, "line": Y(oy0), "open": B(d["open"]),
              "label": B(d["label"]), "time": B(d["time"])}
    data = {
        # (BH.Sheet: a frame shorter than the painting is never asked for -- the map holds it -- so its band's line is
        #  the opening's top)
        "frame": dict(common, box=B(d["box"]), mid=Y(d["mid"]), foot=Y(d["foot"]), fade=r4(d["fade"] * k),
                      foot_at=at, foot_rows=fh, channel=B(d["channel"])),
        # (its foot's first row on the body's opening's lower line; its box's foot that line and the closed
        #  painting's own rows under it; laid as tall as that, nothing of it repeats)
        "closed": dict(common, box=(X(bx0), Y(by0), X(bx1), r4(Y(oy1) + (c["box"][3] - c["open"][3]) * kc)),
                       mid=Y(oy1), foot=Y(oy1), fade=r4(n * kc), foot_at=cat, foot_rows=ch),
    }
    discs, squares = {}, {}
    for name, (cx, cy, r) in d["discs"].items():
        # the corner button's square in the file, on whole px: laid there over the painting it IS the painting
        fx, fy, fr = (cx - cx0) * k, (cy - cy0) * k, r * k
        side = int(round(2 * fr * (1 + 2 * BUTTON_OUT)))
        sx, sy = int(round(fx - side / 2)), int(round(fy - side / 2))
        sq = out[sy:sy + side, sx:sx + side].copy()
        ys, xs = np.mgrid[0:side, 0:side].astype(np.float32) + 0.5
        dd = np.hypot(xs - (fx - sx), ys - (fy - sy))
        sq[..., 3] *= np.clip((fr - dd) / DISC_SOFT + 0.5, 0, 1)
        squares["icon_disc_" + name] = bleed(sq)
        # (its middle and its ring's width, the square's own: BH.ButtonSide of that ring is the square)
        discs[name] = (r4(sx + side / 2), r4(sy + side / 2), r4(side / (1 + 2 * BUTTON_OUT)))
    data["frame"]["discs"] = discs
    data["closed"]["discs"] = discs
    # (how far each reaches under its rails: its brackets -- the column's foot is the painting's lowest row)
    for key, foot_at, rows in (("frame", at, fh), ("closed", cat, ch)):
        f = data[key]
        f["reach"] = reach(out, foot_at, rows, f["foot"], f["fade"], f["box"][3])
    b = data["frame"]["box"]
    log = ("frame: %s, box %.1f x %.1f file px (%.1f x %.1f units at the map's width), file %d x %d; the channel's "
           "foot at row %d (%d rows), the closed frame's (%s) at row %d (%d rows); the grey's own level %.1f, %d "
           "master px of the opening's box the frame's corners" % (
               d["master"], b[2] - b[0], b[3] - b[1], (b[2] - b[0]) / STORE, (b[3] - b[1]) / STORE, W, H, at, fh,
               c["master"], cat, ch, grey, corners))
    return out, data, squares, log, unit


# Services' bar standing alone under the closed frame (Services not merged; the brain's decision 6, 2026-12-09: "the bar
# on the painting's own channel piece, the same rings as merged"): ChatGPT's painting of the frame's channel as its own
# piece (the order MINIMAP 3, minimap_bar_take1: its upper rail closing the top, the small brass corner pieces and the
# large brackets as on the frame's foot), stored at the frame's own density (its rails' outer edges as wide as the
# frame's in frame.tga) and laid by Kit.BookHud's sheet as the frame is: from its top down, the channel's even band
# (clear of the upper corner pieces and the lower brackets) again for each further row of buttons, its own foot (the
# brackets, the lower rail) over the end. Master px: crop, box (the rails' outer edges), channel (its stone inside the
# rails), mid .. foot (the even band), fade.
BAR = {"master": "minimap_bar_take1", "crop": (28, 180, 2144, 576), "box": (59, 188, 2111, 563),
       "channel": (138, 244, 2024, 488), "mid": 268, "foot": 352, "fade": 24}
BAR_FILE = (1024, 256)


def reach(out, foot_at, rows, foot, fade, bottom):
    """file px a painting reaches under its rails' lower edge (`bottom`): its foot's last painted row, the foot laid
    as the sheet lays it (its first row at `foot` less `fade`)"""
    al = out[foot_at:foot_at + rows, :, 3].max(axis=1)
    last = int(np.flatnonzero(al > REACH_A)[-1]) + 1
    return r4(max(foot - fade + last - bottom, 0))


def bar(frame_w):
    """(the bar's file -- its painting, its foot --, its numbers as Kit.BookHud's sheet reads them, a line for the log);
    `frame_w`: the frame's rails' width in frame.tga (file px)"""
    d = BAR
    m = gilded(d["master"])
    cx0, cy0, cx1, cy1 = d["crop"]
    bx0, by0, bx1, by1 = d["box"]
    k = frame_w / float(bx1 - bx0)                      # stored px a master px: the frame's density
    W, H = BAR_FILE
    out = np.zeros((H, W, 4), np.float32)
    w, h = round((cx1 - cx0) * k), round((cy1 - cy0) * k)
    assert w <= W and h <= H, "the bar is larger than its file"
    out[:h, :w] = resize(m[cy0:cy1, cx0:cx1], w, h)
    foot = fading(m[d["foot"] - d["fade"]:cy1, cx0:cx1], d["fade"])
    fh = round(foot.shape[0] * k)
    at = h + GAP
    assert at + fh <= H, "the bar's foot does not fit in its file"
    out[at:at + fh, :w] = resize(foot, w, fh)
    out = bleed(out)

    def X(v):
        return r4((v - cx0) * k)

    def Y(v):
        return r4((v - cy0) * k)

    # (the sheet's band alone is never asked for: the bar is never laid shorter than its painting, its line its top)
    data = {"file": "bar", "size": (W, H), "row0": 0, "line": Y(by0), "box": (X(bx0), Y(by0), X(bx1), Y(by1)),
            "channel": (X(d["channel"][0]), Y(d["channel"][1]), X(d["channel"][2]), Y(d["channel"][3])),
            "mid": Y(d["mid"]), "foot": Y(d["foot"]), "fade": r4(d["fade"] * k), "foot_at": at, "foot_rows": fh}
    data["reach"] = reach(out, at, fh, data["foot"], data["fade"], data["box"][3])
    b = data["box"]
    log = "bar: %s, box %.1f x %.1f file px, its foot at row %d (%d rows), reaching %.1f px under its rails" % (
        d["master"], b[2] - b[0], b[3] - b[1], at, fh, data["reach"])
    return out, data, log


def concept_buttons():
    """name -> a concept button on its square at a stored size (icon_b_<name>, icon_b_<name>_s)"""
    with Image.open(CONCEPT) as im:
        m = np.asarray(im.convert("RGBA")).astype(np.float32)
    out = {}
    for name, cx, cy, r, kind in BUTTONS:
        side = int(round(2 * r * (1 + 2 * BUTTON_OUT)))
        x0, y0 = int(round(cx - side / 2)), int(round(cy - side / 2))
        if x0 < 0 or y0 < 0 or x0 + side > m.shape[1] or y0 + side > m.shape[0]:
            raise SystemExit("the concept's button %s runs over the master's edge" % name)
        sq = m[y0:y0 + side, x0:x0 + side].copy()
        ys, xs = np.mgrid[0:side, 0:side].astype(np.float32) + 0.5
        d = np.hypot(xs - (cx - x0), ys - (cy - y0))
        sq[..., 3] = 255 * np.clip((r + BUTTON_LINE - d) / BUTTON_SOFT + 0.5, 0, 1)
        for suffix, px in zip(("", "_s"), BUTTON_PX[kind]):
            out["icon_b_" + name + suffix] = bleed(resize(sq, px, px))
    return out


def more_buttons():
    """name -> a button of ChatGPT's further sheet on its square at a stored size, as concept_buttons()"""
    m = gilded(MORE)
    boxes = [b for row in sheet_parts(m, MORE_ROWS, MORE) for b in row]
    out = {}
    for name, b in zip(MORE_NAMES, boxes):
        a = m[b[1]:b[3], b[0]:b[2]]
        ys, xs = np.where(a[..., 3] > 128)
        w, h = xs.max() - xs.min() + 1, ys.max() - ys.min() + 1
        if abs(w - h) > 0.03 * max(w, h):
            raise SystemExit("%s: the button %s is not round (%d x %d)" % (MORE, name, w, h))
        cx, cy = b[0] + (xs.min() + xs.max() + 1) / 2, b[1] + (ys.min() + ys.max() + 1) / 2
        side = int(round(max(w, h) * (1 + 2 * BUTTON_OUT)))
        x0, y0 = int(round(cx - side / 2)), int(round(cy - side / 2))
        if x0 < 0 or y0 < 0 or x0 + side > m.shape[1] or y0 + side > m.shape[0]:
            raise SystemExit("%s: the button %s runs over the sheet's edge" % (MORE, name))
        if name in MORE_SKIP:
            continue
        sq = m[y0:y0 + side, x0:x0 + side]
        for suffix, px in zip(("", "_s"), BUTTON_PX["rail"]):
            out["icon_b_" + name + suffix] = bleed(resize(sq, px, px))
    return out


def ring_button():
    """the blank button on its square at a stored size (icon_b_ring, icon_b_ring_s), as more_buttons()"""
    m = gilded(RING)
    ys, xs = np.where(m[..., 3] > 128)
    w, h = xs.max() - xs.min() + 1, ys.max() - ys.min() + 1
    if abs(w - h) > 0.03 * max(w, h):
        raise SystemExit("%s: the button is not round (%d x %d)" % (RING, w, h))
    cx, cy = (xs.min() + xs.max() + 1) / 2, (ys.min() + ys.max() + 1) / 2
    side = int(round(max(w, h) * (1 + 2 * BUTTON_OUT)))
    x0, y0 = int(round(cx - side / 2)), int(round(cy - side / 2))
    if x0 < 0 or y0 < 0 or x0 + side > m.shape[1] or y0 + side > m.shape[0]:
        raise SystemExit("%s: the button runs over the picture's edge" % RING)
    sq = m[y0:y0 + side, x0:x0 + side]
    return {"icon_b_ring" + suffix: bleed(resize(sq, px, px)) for suffix, px in zip(("", "_s"), BUTTON_PX["rail"])}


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
        atlas[y:y + h + 2 * PAD, x:x + w + 2 * PAD] = np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
        boxes[nm] = (x + PAD, y + PAD, x + PAD + w, y + PAD + h)
        x += w + 2 * PAD
        shelf = max(shelf, h + 2 * PAD)
    return atlas, boxes


def preview():
    """the configurator's tile: the painting with its channel, whole, on a square -- its opening cut as the game lays
    it (the frame's shade kept, the tile's stone showing through where the map lies; the master's grey and its
    stain never shown: seen on the configurator's tile, 2026-12-09)"""
    d = BODY
    m = cut_opening(gilded(d["master"]), d)[0]
    cx0, cy0, cx1, cy1 = d["crop"]
    a = m[cy0:cy1, cx0:cx1]
    side = max(a.shape[:2])
    sq = np.zeros((side, side, 4), np.float32)
    oy, ox = (side - a.shape[0]) // 2, (side - a.shape[1]) // 2
    sq[oy:oy + a.shape[0], ox:ox + a.shape[1]] = a
    return bleed(resize(sq, PREVIEW, PREVIEW))


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the minimap's "Book frame" (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_minimap.py (docs/plans/minimap-rework.md): do not edit by hand, run the tool again.
--   frames.frame (the frame with Services' channel under the map), frames.closed (the frame closing under the map):
--     a painting as Kit.BookHud's sheet lays it (BH.Sheet's data: size, box, row0, line, mid, foot, fade, foot_at,
--     foot_rows -- px of its file, Media/Minimap/<file>.tga) and, px of the same file: open (the opening inside its
--     black line: the map's place; what of it the line encloses holds the frame's shade on the map, its rounded
--     corners the frame as painted -- laid again over the map), label and time (the name label's and the
--     time plate's parchment), channel (the services channel's stone inside its rails), discs.track / discs.clock
--     (a painted corner button: its square's middle and the ring that square holds, BH.ButtonSide's size -- its
--     picture, parts' icon_disc_<name>, is those px of the file).
--   frames.<which>.reach, bar.reach: file px the painting reaches under its rails' lower edge (its brackets).
--   bar: Services' bar standing alone under the closed frame (Services not merged), Media/Minimap/bar.tga, as a
--     frame's painting (BH.Sheet's data; channel: its stone inside its rails), its rails as wide in file px as the
--     frame's.
--   unit: the frames' units a master px at the map's design width (for the record); map_w: that width.
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet: x0, y0, x1, y1, 0, 0).
--------------------------------------------------------------------------------
local _, ns = ...
ns.MinimapBookData = """


def build():
    files, log = {}, []
    data = {"frames": {}, "map_w": MAP_W}
    P = {}
    out, frames_data, squares, line, unit = frames()
    files[os.path.join(OUT_DIR, "frame.tga")] = tga(out)
    data["frames"] = frames_data
    data["unit"] = r4(unit)
    P.update(squares)
    log.append(line)
    fb = frames_data["frame"]["box"]
    bar_out, bar_data, bar_line = bar(fb[2] - fb[0])
    files[os.path.join(OUT_DIR, "bar.tga")] = tga(bar_out)
    data["bar"] = bar_data
    log.append(bar_line)
    P.update(concept_buttons())
    P.update(more_buttons())
    P.update(ring_button())
    atlas, boxes = pack(P, PARTS_SHEET)
    files[os.path.join(OUT_DIR, "parts.tga")] = tga(atlas)
    data["sheet"] = PARTS_SHEET
    data["parts"] = {n: (b[0], b[1], b[2], b[3], 0, 0) for n, b in boxes.items()}
    files[os.path.join(OUT_DIR, "preview.tga")] = tga(preview())
    used = max(b[3] for b in boxes.values())
    log.append("parts: %d pieces, %d of %d rows used" % (len(boxes), used, PARTS_SHEET[1]))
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
