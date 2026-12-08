"""
The tooltip in the Book's look, AS CHATGPT PAINTED IT: the art MelloUI_Oldschool's TooltipPanel draws its OWN tooltip
with, and the numbers it lays it by (Media/TooltipBook.lua). Plan: docs/plans/design-overhaul.md (the build order's
tooltip); the earlier builds: docs/plans/book-tooltip.md.

2.1.117, the whole-screen concept's tooltip (the user, 2026-12-07: "And i want those concepts to be like that in the
game", and of the builds made from small pieces: "you keep insisting on Recreating the Artwork Chat GPT Creates
instead of just using the thing that he made for you, compare the Tooltips, it has depth, style, perfect positioning,
size, font coloring"). Nothing of the art is drawn or coloured here: ChatGPT's production paintings are cropped,
sized once and faded (alpha only) where two parts meet.
  - the panel (tooltip_panel_take1 the parchment, tooltip_panel_dark_take2 the dark stone, each in its twisted gilded
    rope with a knot a corner), laid by Kit.BookChat's painted frame (Frame:Panel):
      * the SHEET: the painting inside its rope, whole on a file of its own -- its shaded edges and corners as
        painted, its even middle alone growing with the tooltip (cut in nine by the game);
      * the ROPE over it at the painted density: a corner block whole (its knot, the rope's first px both ways, their
        ends faded) and a strip a side (the rope, a lip of the paper fading onto the sheet), which the game lays
        along a side as painted, forth and back turned over where a side is longer than the painting's.
  - the parts (tooltip_parts_take1): the icon's frame (its middle empty: the icon shows through), the rule for the
    parchment and for the stone, the health bar's trough (three-slice) and its neutral fill (the game's colour goes
    on it), the Equipped tab for the parchment and for the stone (cut in nine).
The layout is the concept's (its Hearthstone tooltip), in UI units: the icon at the top left, the name beside it and
the lines that fit beside it, the rest under it, a rule before the flavour text. The type is the Design Standard's
(ChatGPT's ruling, 2026-12-08: "Keep ItemName as Noto Sans SemiBold 16 UI units on both materials ... the serif in
the concept is illustrative and does not override the Design Standard").
The book's Alegreya with its lining figures is still made here for the chat bubbles and the talk scroll (OFL 1.1; its
licence copied along). Deterministic.

    python Tools/make_book_tooltip.py                   write them (MelloUI_Oldschool/Media/Tooltip/, TooltipBook.lua)
    python Tools/make_book_tooltip.py --check           exit 1 unless every file is up to date
    python Tools/make_book_tooltip.py --preview <png>   the cut parts laid as the game lays them, a few sizes (a
                                                        model picture: for the cut's own check, never a proof)
"""
import importlib
import io
import os
import sys

import numpy as np
from PIL import Image

import make_design_standard as design
from make_book_backpack import bleed, resize
from make_book_chat import feather, gilded, pack
from paths import ADDON, MASTERS, OUTPUT

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
OLD_SKETCH = os.path.join(OUTPUT, "book_tooltip_sketch")   # (its work/lining_figures.py: Alegreya's figures)
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Tooltip")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "TooltipBook.lua")
FONT_SRC = os.path.join(ADDON, "Media", "Fonts", "Alegreya")
CAP = 0.714            # Noto Sans' capitals, of its size (OS/2 sCapHeight 714 / 1000)
NOTO = 1069 / 1362.0   # ... and where its line stands in its box: the ascent's share (hhea 1069 / -293)
PAD = 2

# ------------------------------------------------------------------------------------------------------- the panel
# Master px. The outline: the rope's outer edge (its alpha at one half), the median along each side's middle half --
# the tooltip's own box in the game. The painting is the concept's tooltip nearly five times enlarged: 0.2 units a px
# (its rope 24 px deep: 4.8 units, the concept's 4 to 5).
PANELS = {
    "b": ("tooltip_panel_take1", (61, 55, 1475, 971)),
    # (take 2: ChatGPT's own repaint of take 1 with the stone at the Design Standard's Tooltip stone -- take 1's stone
    #  measured #3C3E3F where the text stands, the standard says #151412, and two of the standard's inks fell under
    #  4.5 : 1 on it (v140/tooltipcombat B1, B2, U7); take 2 measures #161513, the rope and the knots the same)
    "c": ("tooltip_panel_dark_take2", (56, 56, 1481, 966)),
}
U = 0.2                # units a master px
STORE = 0.3            # stored px a master px: 1.5 px a unit, about one and two thirds a screen px on a 1080 screen
#                        (the user, 2026-12-07: "ingame when its sized down looks way too sharp")
OUT = 20               # the painting past the outline: a knot's bulge, the rope's soft dark edge
KNOT = 60              # a knot's reach from the outline's corner along a side
BLOCK = 90             # ... and a corner block's: the knot and the rope's first px
DEPTH = 40             # a strip's depth inside the outline: the rope (30) and a lip of the paper
FEATHER = 5            # a block's faded end over its strip, stored px
LIP = 3                # a strip's inner edge fading onto the sheet, stored px
SHEET_IN = 16          # the sheet's box inside the outline: under the rope
SHEET_STORE = 0.35
SHEET_MARGIN = 200     # the sheet's shaded edge, kept as painted (its even middle alone grows)
SHEET_SHARE = 0.36     # ... and of a small tooltip at most this share of its width or depth: the even middle
#                        keeps the rest (squeezed into a few px it shows as a light line)
PANEL_SHEET = (512, 256)
PAPER_SHEET = (512, 512)

# ------------------------------------------------------------------------------------------------------- the parts
PARTS = "tooltip_parts_take1"
# the icon's frame: its painted box (the soft outline with it), the frame's own outer edge and its opening
RING_BOX = (60, 48, 348, 345)
RING_OUTER = (64, 50, 343, 338)
RING_OPEN = (94, 82, 312, 308)
ICON = 52              # the frame's outer width, units (the concept's icon: three lines of the title block high)
RULES = {"b": (409, 109, 1718, 127), "c": (407, 245, 1720, 266)}
RULE_STORE = (480, 8)
RULE_H = 2.4           # a rule's depth, units (its soft edges with it: the line itself about one unit)
TROUGH_BOX = (51, 396, 1723, 474)
TROUGH_STORE = (480, 22)
TROUGH_H = 11          # the trough's painted depth (72 px, its soft outline not counted), units
TROUGH_SOLID = 72
TROUGH_CAP = 48        # a rounded end, master px
TROUGH_CHAN = (411, 456)   # the dark channel's rows; its first column TROUGH_IN px inside the box
TROUGH_IN = 17
FILL_BOX = (52, 515, 1722, 568)
FILL_FILE = (512, 16)
# the comparison's "Equipped" tab a look: (its master, its box, its painted depth in master px -- drawn TAB_H units
# deep --, its knot and the rope's first px along it in master px: kept as painted). The parchment's is the parts
# sheet's; the dark one is ChatGPT's repaint of it alone in the darker panel's stone (tooltip_tab_dark_take2: the
# parts sheet's dark tab, (959, 655, 1534, 826) there, kept take 1's lighter stone and stood on the darker panel as
# a grey plate)
TABS = {"b": (PARTS, (242, 655, 817, 826), 168, 45),
        "c": ("tooltip_tab_dark_take2", (275, 147, 1895, 575), 420, 130)}
TAB_H = 26             # a tab's painted depth in units
TAB_STORE = 2.0        # stored px a unit (the ring's too)
PARTS_SHEET = (512, 256)

# ------------------------------------------------------------------------------------------------------- the layout
# UI units, measured on the whole-screen concept's Hearthstone tooltip (0.92 units a concept px: its body text 15 px
# for the standard's 14) from the panel's outer edge.
ICON_X, ICON_Y = 15.5, 16   # the icon's frame
ICON_GAP = 12.5        # the frame to the text beside it
NAME_DROP = 1.5        # the name's capitals' top under the frame's top
TEXT = 20              # a text's margin, left and right
TOP = 16.5             # a first line's box under the panel's top where there is no icon
TITLE_GAP = 7          # the title block's box to the first line's
BELOW = 13             # the icon's foot to the first line under it
PAST = 4               # a line beside the icon may end this far under the icon's foot
GROUP = 9              # a group of lines to its rule, the rule to the next group; half of it before the sell price
RULE = 16.5            # a rule's ends, and the health bar's, from the panel's sides
PAD_B = 15             # the panel's foot under the last line's box
SUB_GAP = 2            # a unit's name to its level line
COIN, COIN_GAP, COIN_NEXT = 12, 3, 8   # a coin's size, an amount to its coin, a coin to the next amount
MIN_WRAP = 220         # a line the game may wrap is never wrapped narrower
RIGHT_GAP = 20         # a left text to the right-hand text on its line, at least
# the inks without the standard's data (the earlier concepts': a fallback)
INKS = {
    "b": {"ink": (70, 42, 16), "muted": (84, 36, 22)},
    "c": {"cream": (245, 233, 208), "gold": (246, 201, 76), "green": (100, 228, 34), "muted": (177, 150, 122)},
}


def r4(v):
    return round(float(v), 4)


def tga(a):
    buf = io.BytesIO()
    Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8), "RGBA").save(buf, format="TGA")
    return buf.getvalue()


def padded(a):
    return np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")


def panel(key):
    """(the rope's atlas, the sheet's file, the panel's data)"""
    name, (L, T, R, B) = PANELS[key]
    m = gilded(os.path.join(PROD, name + ".png"))
    k = STORE
    x0, y0, x1, y1 = L - OUT, T - OUT, R + OUT, B + OUT
    W, H = round((x1 - x0) * k), round((y1 - y0) * k)
    small = resize(m[y0:y1, x0:x1], W, H)
    blk, dep, cut, out = round((OUT + BLOCK) * k), round((OUT + DEPTH) * k), round((OUT + KNOT) * k), round(OUT * k)
    f = FEATHER
    # a block: its ends toward the strips faded, the page's quadrant inside the knot cut to an L (the sheet shows)
    parts = {
        "tl": feather(small[:blk, :blk], "rb", n=f, corner=(cut, cut, 1, 1), cut=LIP),
        "tr": feather(small[:blk, W - blk:], "lb", n=f, corner=(blk - cut, cut, -1, 1), cut=LIP),
        "bl": feather(small[H - blk:, :blk], "rt", n=f, corner=(cut, blk - cut, 1, -1), cut=LIP),
        "br": feather(small[H - blk:, W - blk:], "lt", n=f, corner=(blk - cut, blk - cut, -1, -1), cut=LIP),
        # a strip: from under a block's faded end to under the next one's (in register with the painting both ends)
        "top": feather(small[:dep, blk - f:W - blk + f], "b", n=LIP),
        "bottom": feather(small[H - dep:, blk - f:W - blk + f], "t", n=LIP),
        "left": feather(small[blk - f:H - blk + f, :dep], "r", n=LIP),
        "right": feather(small[blk - f:H - blk + f, W - dep:], "l", n=LIP),
    }
    AW, AH = PANEL_SHEET
    atlas = np.zeros((AH, AW, 4), np.float32)
    boxes = {}

    def put(nm, x, y):
        a = bleed(parts[nm])
        h, w = a.shape[:2]
        assert x + w + 2 * PAD <= AW and y + h + 2 * PAD <= AH, "%s does not fit the sheet" % nm
        assert not atlas[y:y + h + 2 * PAD, x:x + w + 2 * PAD, 3].any(), "%s lies over another part" % nm
        atlas[y:y + h + 2 * PAD, x:x + w + 2 * PAD] = padded(a)
        boxes[nm] = (x + PAD, y + PAD, x + PAD + w, y + PAD + h)

    row = dep + 2 * PAD
    put("top", 0, 0)
    put("bottom", 0, row)
    for i, nm in enumerate(("tl", "tr", "bl", "br")):
        put(nm, i * (blk + 2 * PAD), 2 * row)
    put("left", AW - 2 * row, 0)
    put("right", AW - row, 0)
    # the sheet: the painting inside its rope, whole
    sx0, sy0, sx1, sy1 = L + SHEET_IN, T + SHEET_IN, R - SHEET_IN, B - SHEET_IN
    sw, sh = round((sx1 - sx0) * SHEET_STORE), round((sy1 - sy0) * SHEET_STORE)
    assert sw + 2 * PAD <= PAPER_SHEET[0] and sh + 2 * PAD <= PAPER_SHEET[1], "the sheet does not fit its file"
    page = resize(m[sy0:sy1, sx0:sx1], sw, sh)
    page[..., 3] = 255
    sheet = np.zeros((PAPER_SHEET[1], PAPER_SHEET[0], 4), np.float32)
    sheet[:sh + 2 * PAD, :sw + 2 * PAD] = padded(page)
    data = {
        "file": key + "_panel", "atlas": PANEL_SHEET, "px": r4(U / STORE), "feather": FEATHER, "exact": True,
        "out": out, "block": blk, "knot": cut, "parts": boxes,
        "sheet": {"file": key + "_sheet", "atlas": PAPER_SHEET, "box": (PAD, PAD, PAD + sw, PAD + sh),
                  "margin": round(SHEET_MARGIN * SHEET_STORE), "px": r4(U / SHEET_STORE), "inset": r4(SHEET_IN * U),
                  "share": SHEET_SHARE},
    }
    return atlas, sheet, data


def parts():
    """(the parts' atlas, the trough's file, the fill's file, the data: shared and by look)"""
    m = gilded(os.path.join(PROD, PARTS + ".png"))
    P = {}
    # the icon's frame, at TAB_STORE px a unit of its drawn size
    bx0, by0, bx1, by1 = RING_BOX
    ox0, oy0, ox1, oy1 = RING_OUTER
    rk = ICON * TAB_STORE / (ox1 - ox0)
    P["ring"] = (bleed(resize(m[by0:by1, bx0:bx1], round((bx1 - bx0) * rk), round((by1 - by0) * rk))),)
    ru = ICON / (ox1 - ox0)   # units a master px of the frame
    px0, py0, px1, py1 = RING_OPEN
    ring = {
        "px": r4(1 / TAB_STORE),
        # the piece's corner from the frame's (the soft outline past it), the opening inside the frame: units
        "off": (r4((ox0 - bx0) * ru), r4((oy0 - by0) * ru)),
        "open": (r4((px0 - ox0) * ru), r4((py0 - oy0) * ru), r4((px1 - px0) * ru), r4((py1 - py0) * ru)),
        "h": r4((oy1 - oy0) * ru),
    }
    for key, (x0, y0, x1, y1) in RULES.items():
        P["rule_" + key] = (bleed(resize(m[y0:y1, x0:x1], *RULE_STORE)),)
    tks = {}
    for key, (master, (x0, y0, x1, y1), solid, _) in TABS.items():
        tm = m if master == PARTS else gilded(os.path.join(PROD, master + ".png"))
        tks[key] = tk = TAB_H * TAB_STORE / solid
        P["tab_" + key] = (bleed(resize(tm[y0:y1, x0:x1], round((x1 - x0) * tk), round((y1 - y0) * tk))),)
    atlas, boxes = pack(P, PARTS_SHEET)
    # the trough: whole at the top left of a file of its own (three-slice: its ends whole, its middle along the bar),
    # one px of its own edge over and under it
    x0, y0, x1, y1 = TROUGH_BOX
    tw, th = TROUGH_STORE
    tr = np.pad(bleed(resize(m[y0:y1, x0:x1], tw, th)), ((1, 1), (0, 0), (0, 0)), mode="edge")
    tfile = np.zeros((32, 512, 4), np.float32)
    tfile[:th + 2, :tw] = tr
    tfile[th + 2:, :tw] = tr[-1:]
    tfile[:, tw:] = tfile[:, tw - 1:tw]
    ky = th / (y1 - y0)                      # stored px a master px
    tpx = TROUGH_H / (TROUGH_SOLID * ky)     # units a stored px
    cap = round(TROUGH_CAP * tw / (x1 - x0))
    trough = {
        "file": "trough", "w": tw, "h": th + 2, "u": r4(tw / 512), "v": r4((th + 2) / 32), "px": r4(tpx),
        "margins": (cap, 1, cap, 1), "caps": (cap, cap),
        "chan": (r4((TROUGH_CHAN[0] - y0) * ky), r4((TROUGH_CHAN[1] - y0) * ky)),
        "inset": r4(TROUGH_IN * tw / (x1 - x0)),
    }
    # the fill: the neutral strip whole (the bar stretches it over its own rect), and its mean grey
    x0, y0, x1, y1 = FILL_BOX
    fa = m[y0:y1, x0:x1]
    grey = float((fa[..., :3].mean(axis=2) * fa[..., 3]).sum() / fa[..., 3].sum() / 255)
    fill = bleed(resize(fa, *FILL_FILE))
    shared = {"ring": dict(ring, box=boxes["ring"]), "trough": trough,
              "fill": {"file": "fill", "gain": r4(1 / grey)}, "sheet": PARTS_SHEET}
    by_look = {}
    for key in RULES:
        by_look[key] = {
            "rule": boxes["rule_" + key],
            "tab": {"file": "parts", "atlas": PARTS_SHEET, "box": boxes["tab_" + key],
                    "margin": round(TABS[key][3] * tks[key]), "px": r4(1 / TAB_STORE),
                    "h": r4((TABS[key][1][3] - TABS[key][1][1]) * tks[key] / TAB_STORE)},
        }
    return atlas, tfile, fill, shared, by_look


def layout(roles, ring_h):
    """the panel's numbers, UI units: the concept's places with the standard's type"""
    name, small = roles["ItemName"][1], roles["SpellRank"][1]

    def cap(size):   # a line's capitals' top under its box's top
        return (NOTO - CAP) * size
    return {k: r4(v) for k, v in {
        "text_l": TEXT, "text_r": TEXT,
        "icon_x": ICON_X, "icon_y": ICON_Y, "icon": ICON, "icon_h": ring_h, "icon_gap": ICON_GAP,
        "name_top": ICON_Y + NAME_DROP,                    # the name's capitals' top beside an icon
        "name_top_plain": TOP + cap(name),                 # ... without one
        "pad_t": TOP,                                      # a first line's box where the title is on the body
        "sub": name + SUB_GAP + cap(small) - cap(name),    # a level line's capitals' top under the name's
        "title_gap": TITLE_GAP, "below": BELOW, "past": PAST,
        "group": GROUP, "pad_b": PAD_B,
        "rule_l": RULE, "rule_r": RULE, "rule_h": RULE_H,
        "bar_l": RULE, "bar_r": RULE,
        "coin": COIN, "coin_gap": COIN_GAP, "coin_next": COIN_NEXT,
    }.items()}


def lua(v, ind=""):
    if isinstance(v, dict):
        inner = ind + "\t"
        rows = []
        for k in sorted(v, key=lambda x: (not isinstance(v[x], (int, float, str, bool)) or v[x] is None, str(x))):
            if v[k] is None:
                continue
            key = k if k.isidentifier() else '["%s"]' % k
            rows.append("%s%s = %s," % (inner, key, lua(v[k], inner)))
        return "{\n" + "\n".join(rows) + "\n" + ind + "}"
    if isinstance(v, (list, tuple)):
        return "{ " + ", ".join(lua(x, ind) for x in v) + " }"
    if isinstance(v, str):
        return '"%s"' % v
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (float, np.floating)):
        s = ("%.4f" % v).rstrip("0").rstrip(".")
        return s if s not in ("-0", "") else "0"
    return str(int(v))


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the book tooltip's art and numbers (2.1.117: ChatGPT's paintings of the whole-screen concept's
-- tooltip, used as made). Made by Tools/make_book_tooltip.py (docs/plans/design-overhaul.md): do not edit by hand,
-- run the tool again.
--   b (Parchment on), c (off). Every place in UI units (P = 1); a piece's px are its file's, `px` units each.
--   panel: Kit.BookChat's painted frame lays it (Frame:Panel) -- file (Media/Tooltip/<file>.tga) and atlas, parts
--     (the rope's corner blocks tl / tr / bl / br and its strips top / bottom / left / right: their boxes), out (the
--     painting past the tooltip's box), block, knot (a block's and a knot's reach from the painting's corner),
--     feather (a block's faded end), exact (a strip at the painted density only); sheet: the parchment / stone
--     inside the rope on its own file (box, margin: its shaded edge kept as painted), `inset` units inside the box.
--     (share: of a small tooltip the shaded edge takes at most this share a side.)
--   rule: the rule's box in parts.tga; tab: the Equipped tab (cut in nine: box, margin), h units deep.
--   shared: ring (the icon's frame: its box in parts.tga, off = the frame's corner inside it, open = the opening
--     inside the frame, h = the frame's depth for layout.icon wide), trough (three-slice: caps, the channel's rows,
--     the bar's inset), fill (the bar's neutral strip: the game's colour times gain), minWrap, rightGap.
--   layout: the whole-screen concept's places -- the icon's frame, the text beside it, the name's capitals' top
--     (beside an icon / without), a level line under it, the title block to the first line (title_gap), the icon's
--     foot to the first line under it (below; a line beside the icon may end `past` under the foot), a group's gap
--     and its rule, the foot, the coins. The type, the inks and the colours are asked of MelloUI.Design; the inks
--     here are the earlier concepts' (a fallback without the standard's data).
--------------------------------------------------------------------------------
local _, ns = ...
ns.TooltipBookData = """


def build():
    sys.path.insert(0, os.path.join(OLD_SKETCH, "work"))
    lf = importlib.import_module("lining_figures")
    files, log, data = {}, [], {}
    roles = {r[0]: r[1:] for r in design.parse(design.read_doc())["roles"]}
    atlas, trough, fill, shared, by_look = parts()
    files[os.path.join(OUT_DIR, "parts.tga")] = tga(atlas)
    files[os.path.join(OUT_DIR, "trough.tga")] = tga(trough)
    files[os.path.join(OUT_DIR, "fill.tga")] = tga(fill)
    lay = layout(roles, shared["ring"]["h"])
    for key in ("b", "c"):
        rope, sheet, pd = panel(key)
        files[os.path.join(OUT_DIR, key + "_panel.tga")] = tga(rope)
        files[os.path.join(OUT_DIR, key + "_sheet.tga")] = tga(sheet)
        look = {"P": 1, "panel": pd, "layout": lay, "shadow": key == "c"}
        look.update(by_look[key])
        look.update({k: list(v) for k, v in INKS[key].items()})
        data[key] = look
        log.append("%s: panel %s, sheet %d x %d px, rope atlas %d parts" % (
            key, PANELS[key][0], pd["sheet"]["box"][2] - PAD, pd["sheet"]["box"][3] - PAD, len(pd["parts"])))
    data["shared"] = dict(shared, minWrap=MIN_WRAP, rightGap=RIGHT_GAP)
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    # the book's face for the chat bubbles and the talk scroll: lining figures as the plain digits
    tmp = os.path.join(OLD_SKETCH, "work", "_lf.ttf")
    for cut in ("Regular", "SemiBold"):
        lf.main(os.path.join(FONT_SRC, "Alegreya-%s.ttf" % cut), tmp)
        with open(tmp, "rb") as f:
            files[os.path.join(OUT_DIR, "Alegreya-%s-LF.ttf" % cut)] = f.read()
    os.remove(tmp)
    with open(os.path.join(FONT_SRC, "OFL.txt"), "rb") as f:
        files[os.path.join(OUT_DIR, "OFL.txt")] = f.read()
    return files, log


# ------------------------------------------------------------------------------------------------------ the preview
def over(dst, src, x, y):
    """src over dst at (x, y), clipped"""
    h, w = src.shape[:2]
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, dst.shape[1]), min(y + h, dst.shape[0])
    if x1 <= x0 or y1 <= y0:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    a = s[..., 3:4] / 255
    d = dst[y0:y1, x0:x1]
    d[..., :3] = s[..., :3] * a + d[..., :3] * (1 - a)
    d[..., 3:4] = 255 * (a + d[..., 3:4] / 255 * (1 - a))


def model(key, w, h, zoom=2.0):
    """the panel w x h units as Frame:Panel lays it, zoom px a unit"""
    rope, sheet, d = panel(key)
    px = d["px"]
    keep = (d["knot"] - d["out"]) * px
    kk = min(1, w / (2 * keep), h / (2 * keep))
    px *= kk
    z = zoom
    out = d["out"] * px
    FW, FH = w + 2 * out, h + 2 * out
    img = np.zeros((int(round(FH * z)), int(round(FW * z)), 4), np.float32)

    def part(nm):
        x0, y0, x1, y1 = d["parts"][nm]
        return rope[y0:y1, x0:x1]

    def place(a, x0, y0, x1, y1):
        X0, Y0, X1, Y1 = (int(round(v * z)) for v in (x0, y0, x1, y1))
        if X1 > X0 and Y1 > Y0:
            over(img, resize(a, X1 - X0, Y1 - Y0), X0, Y0)

    s = d["sheet"]
    b, m = s["box"], s["margin"]
    ins = s["inset"] * kk
    x0, y0, x1, y1 = out + ins, out + ins, FW - out - ins, FH - out - ins
    mx, my = min(m * s["px"] * kk, (x1 - x0) * s["share"]), min(m * s["px"] * kk, (y1 - y0) * s["share"])
    xs, ys = (x0, x0 + mx, x1 - mx, x1), (y0, y0 + my, y1 - my, y1)
    us, vs = (b[0], b[0] + m, b[2] - m, b[2]), (b[1], b[1] + m, b[3] - m, b[3])
    for j in range(3):
        for i in range(3):
            place(sheet[vs[j]:vs[j + 1], us[i]:us[i + 1]], xs[i], ys[j], xs[i + 1], ys[j + 1])
    B, E = d["block"] * px, d["feather"] * px

    def run(nm, s0, s1, c, down):
        a = part(nm)
        if s1 - s0 < 2 * E:
            mid = (s0 + s1) / 2
            s0, s1 = mid - E, mid + E
        length = (a.shape[0] if down else a.shape[1])
        depth = (a.shape[1] if down else a.shape[0]) * px
        at, fwd = s0, True
        while at < s1 - 0.01:
            leg = min(length * px, s1 - at)
            n = max(1, int(round(leg / px)))
            piece = (a[:n] if fwd else a[::-1][:n]) if down else (a[:, :n] if fwd else a[:, ::-1][:, :n])
            if down:
                place(piece, c, at, c + depth, at + leg)
            else:
                place(piece, at, c, at + leg, c + depth)
            at, fwd = at + leg, not fwd

    dep = part("top").shape[0] * px
    run("top", B - E, FW - B + E, 0, False)
    run("bottom", B - E, FW - B + E, FH - dep, False)
    run("left", B - E, FH - B + E, 0, True)
    run("right", B - E, FH - B + E, FW - dep, True)
    place(part("tl"), 0, 0, B, B)
    place(part("tr"), FW - B, 0, FW, B)
    place(part("bl"), 0, FH - B, B, FH)
    place(part("br"), FW - B, FH - B, FW, FH)
    return img


def preview(path):
    sizes = ((283, 183), (180, 47), (240, 110), (330, 420), (90, 30))
    z = 2.0
    pics = [[model(key, w, h, z) for (w, h) in sizes] for key in ("b", "c")]
    gap = 16
    W = gap + sum(p.shape[1] + gap for p in pics[0])
    H = gap + sum(max(p.shape[0] for p in row) + gap for row in pics)
    sheet = np.zeros((H, W, 4), np.float32)
    sheet[..., :3], sheet[..., 3] = 96, 255
    y = gap
    for row in pics:
        x = gap
        for p in row:
            over(sheet, p, x, y)
            x += p.shape[1] + gap
        y += max(p.shape[0] for p in row) + gap
    Image.fromarray(np.clip(np.rint(sheet[..., :3]), 0, 255).astype(np.uint8), "RGB").save(path)
    print("preview: %s (%d x %d, %g px a unit)" % (path, W, H, z))


def main():
    args = sys.argv[1:]
    if args[:1] == ["--preview"] and len(args) == 2:
        preview(args[1])
        return 0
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
    made = {os.path.normcase(p) for p in files}
    gone = [n for n in sorted(os.listdir(OUT_DIR)) if os.path.normcase(os.path.join(OUT_DIR, n)) not in made]
    if check:
        if stale or gone:
            print("%d of %d files out of date, %d no longer made:" % (len(stale), len(files), len(gone)))
            for p in stale:
                print("  " + os.path.relpath(p, ADDON))
            for n in gone:
                print("  (old) " + n)
            return 1
        print("all %d files up to date" % len(files))
        return 0
    # the earlier builds' pieces (the worn edge, the paper tile, the concept's ring and trough) no longer made: removed
    for n in gone:
        os.remove(os.path.join(OUT_DIR, n))
        log.append("removed " + n)
    print("\n".join(log))
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
