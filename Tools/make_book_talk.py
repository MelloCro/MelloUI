"""
The NPC talk scroll's art (2.1.117, the design overhaul: docs/plans/design-overhaul.md, docs/plans/npc-talk-scroll.md).
ChatGPT's paintings used as made -- the user, 2026-12-07: "you keep insisting on Recreating the Artwork Chat GPT Creates
instead of just using the thing that he made for you"; 2026-12-08: "Continue working on NPC gossip scroll, both gossip,
shop and quests". Nothing is drawn here: every piece is cut out of a master (BuildData/masters/gilded_chronicle/
production), brought to the size it has in the game and packed.

  - scroll.tga / scroll_dark.tga: the scroll itself (the Parchment switch on / off), three pieces of ONE painting --
    the top roller with its ribbons and the sheet's first rows under it, whole; the sheet under it, shown from its top
    down as far as the scroll is unrolled; the bottom roller with the sheet's torn end over it, whole, its upper edge
    fading onto the sheet (the one place the painting is cut: where the scroll grows).
  - parts.tga: the loose parts (the name plate, the rules, the section plate, the gold band of the row under the
    pointer, the coin plate, the key cap, the picture frame, the portrait ring, the buttons in their states, the
    scroll bar, the coin piles, the XP badge, the tag and the wax seal) and the row icons, each whole.
  - Media/TalkBook.lua: their numbers (ns.TalkBookData), every size in UI units.

The sizes are the concepts' (masters/gilded_chronicle/sheets/talk_scroll_quest_offer_reward_c1,
talk_scroll_shop_progress_c2; sheet 1's gossip scroll): the sheet 300 units wide where the concepts' is 620 px.

    python Tools/make_book_talk.py             write them (MelloUI_Oldschool/Media/Talk/, Media/TalkBook.lua)
    python Tools/make_book_talk.py --check     exit 1 unless every file is up to date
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
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Talk")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "TalkBook.lua")
PAD = 2
CONCEPT = 620 / 300.0      # the concepts' px a UI unit (their sheet 620 px wide, the game's 300 units)

# ------------------------------------------------------------------------------------------------------ the scroll
# Master px. edge: the sheet's two sides (the middle of its torn edges); box: the scroll's own box down the picture
# (the top caps' upper edge, the bottom caps' foot); top / sheet / foot: the three pieces; roller: the top roller's
# foot (its caps'); tail: where its ribbons end (the page starts under them); base: the bottom roller's upper edge
# (its caps': the page ends over it); fade: the foot piece's upper rows fading onto the sheet.
PAPER_W = 300.0
SCROLLS = {
    "paper": {"master": "talk_scroll_empty_take1", "edge": (62, 947), "box": (12, 1525),
              "top": (4, 6, 1020, 182), "sheet": (36, 182, 972, 1372), "foot": (4, 1372, 1020, 1536),
              "roller": 150, "tail": 178, "base": 1385, "fade": 18},
    # (SCROLLP6: the same scroll on a dark sheet, a little smaller in its picture)
    "dark": {"master": "talk_scroll_dark_take1", "edge": (95, 927), "box": (28, 1500),
             "top": (20, 20, 1004, 206), "sheet": (70, 206, 954, 1352), "foot": (20, 1352, 1004, 1516),
             "roller": 172, "tail": 200, "base": 1368, "fade": 18},
}
SCROLL_STORE = 1.5         # stored px a unit (the user, 2026-12-07: "ingame when its sized down looks way too sharp")
SCROLL_SHEET = (1024, 1024)

# ------------------------------------------------------------------------------------------------------- the parts
# name: (master, its box in master px, its drawn depth in units -- or its drawn width where `across` --, its two ends
# in master px (a piece cut in three: kept whole) or None, how it is stored)
# The tag: a small scroll of its own, whole. TAG_UNIT units a px of its master; its sheet between the middles of its
# torn edges (x), from the caps' upper edge to the sheet's foot (y); the line of its words under the ribbons' tails.
TAG_UNIT = 0.18
TAG_SHEET = (132, 858)
TAG_BOX = (342, 668)
TAG_LINE = 578
TAG_PIECE = (37, 342)
SEAL = 50.0                # the wax seal's depth, units; its flat field's share of it
SEAL_FIELD = 0.62
P1, P2, P5 = "talk_parts_1_take1", "talk_parts_2_take1", "talk_tag_seal_take1"
PARTS_STORE = 2.0          # stored px a unit of a part's drawn size
M = 4                      # a part's box grown by this (its soft edge)


def u(px):
    return px / CONCEPT


PARTS = {
    # the first sheet: plates, rules, frames
    "talk_plate": (P1, (147, 34, 1388, 195), u(55), (110, 110)),
    "talk_rule": (P1, (276, 228, 1242, 289), u(284), None, "across"),
    "talk_label": (P1, (457, 323, 1067, 431), u(37), (80, 80)),
    "talk_band": (P1, (56, 456, 1480, 573), u(60), (110, 110)),
    "talk_goldrule": (P1, (130, 600, 1406, 666), u(590), None, "across"),
    "talk_coinplate": (P1, (96, 782, 442, 889), u(32), (70, 70)),
    "talk_cap": (P1, (531, 777, 660, 902), u(36), None),
    "talk_frame": (P1, (753, 714, 1005, 964), u(76), None),
    "talk_ring": (P1, (1092, 671, 1421, 1000), u(151), None),
    # the second sheet: buttons, the scroll bar, coins
    "talk_main": (P2, (30, 127, 385, 257), u(65), (64, 64)),
    "talk_main_lit": (P2, (406, 127, 758, 257), u(65), (64, 64)),
    "talk_main_down": (P2, (778, 127, 1133, 257), u(65), (64, 64)),
    "talk_main_off": (P2, (1152, 127, 1509, 257), u(65), (64, 64)),
    "talk_quiet": (P2, (79, 418, 406, 540), u(53), (60, 60)),
    "talk_quiet_lit": (P2, (449, 418, 775, 540), u(53), (60, 60)),
    "talk_quiet_down": (P2, (815, 418, 1142, 540), u(53), (60, 60)),
    # (the scroll bar stands in its master: stored lying, its upper end at the file's left -- Kit.BookChat.LayUp)
    "talk_track": (P2, (1231, 311, 1336, 939), u(20), (104, 104), "lying"),
    "talk_thumb": (P2, (1380, 447, 1441, 637), u(20) * 61 / 105, (34, 34), "lying"),
    "talk_coins_gold": (P2, (71, 690, 290, 823), u(43), None),
    "talk_coins_silver": (P2, (356, 692, 569, 820), u(43), None),
    "talk_coins_copper": (P2, (634, 696, 845, 820), u(43), None),
    "talk_xp": (P2, (910, 665, 1119, 852), u(42), None),
    # the name plate once more, cut in nine (its notched corners whole): a small panel (the how-many box)
    "talk_panel": (P1, (147, 34, 1388, 195), u(55), (52, 52)),
    # the tag and the wax seal
    "talk_tag": (P5, (37, 342, 961, 676), 334 * TAG_UNIT, None),
    "talk_seal": (P5, (1003, 269, 1478, 739), SEAL, None),
}
# the row icons, each in its frame (talk_icons_take1: four rows of four), drawn up to the item's frame's size; a
# small copy of each for a talk's rows (a piece drawn far under its stored size glitters)
ICONS = "talk_icons_take1"
ICON_NAMES = ("speech", "quest", "turnin", "vendor", "repair", "coins", "trainer", "flight",
              "inn", "bank", "battle", "guild", "spirit", "farewell", "stable", "auction")
ICON_X = ((38, 308), (342, 610), (644, 913), (946, 1216))
ICON_Y = ((40, 308), (341, 610), (643, 910), (943, 1212))
ICON_BIG, ICON_SMALL = 64, 40      # stored px
ICON_UNITS = 76 / CONCEPT          # an icon's frame at its largest, units

# the openings, shares of a piece's own size from each of its edges: what the frame's picture and the ring's portrait
# fill (the frame's dark inside is painted: the picture lies over it)
OPEN = {"frame": 0.115, "ring": 0.105}
PARTS_SHEET = (1024, 1024)


def tga(a):
    buf = io.BytesIO()
    Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8), "RGBA").save(buf, format="TGA")
    return buf.getvalue()


def padded(a):
    return np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")


def scroll(key):
    """(the scroll's file, its data)"""
    d = SCROLLS[key]
    m = gilded(os.path.join(PROD, d["master"] + ".png"))
    unit = PAPER_W / (d["edge"][1] - d["edge"][0])     # units a master px
    k = SCROLL_STORE * unit                            # stored px a master px
    W, H = SCROLL_SHEET
    atlas = np.zeros((H, W, 4), np.float32)
    out = {"file": "scroll" if key == "paper" else "scroll_" + key, "atlas": SCROLL_SHEET, "w": r4(PAPER_W),
           "h": r4((d["box"][1] - d["box"][0]) * unit), "roller": r4((d["roller"] - d["box"][0]) * unit),
           "tail": r4((d["tail"] - d["box"][0]) * unit), "base": r4((d["box"][1] - d["base"]) * unit)}
    x = y = 0
    for name in ("sheet", "top", "foot"):
        x0, y0, x1, y1 = d[name]
        a = m[y0:y1, x0:x1].copy()
        if name == "foot":
            n = d["fade"]
            a[:n, :, 3] *= ((np.arange(n, dtype=np.float32) + 0.5) / n)[:, None]
        w, h = round((x1 - x0) * k), round((y1 - y0) * k)
        a = bleed(resize(a, w, h))
        assert x + w + 2 * PAD <= W and y + h + 2 * PAD <= H, "the scroll's %s does not fit its file" % name
        atlas[y:y + h + 2 * PAD, x:x + w + 2 * PAD] = padded(a)
        piece = {"box": (x + PAD, y + PAD, x + PAD + w, y + PAD + h),
                 "x": r4((x0 - d["edge"][0]) * unit), "w": r4((x1 - x0) * unit), "h": r4((y1 - y0) * unit)}
        if name == "foot":
            piece["up"] = r4((d["box"][1] - y0) * unit)      # its upper edge over the box's foot
            piece["fade"] = r4(d["fade"] * unit)
        else:
            piece["y"] = r4((y0 - d["box"][0]) * unit)       # its upper edge under the box's top
        out[name] = piece
        if name == "sheet":      # (the two rollers beside the sheet, one under the other)
            x += w + 2 * PAD
        else:
            y += h + 2 * PAD
    return atlas, out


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
    P, meta = {}, {}
    for name, spec in PARTS.items():
        master, (x0, y0, x1, y1), size, ends = spec[:4]
        how = spec[4] if len(spec) > 4 else None
        if master not in masters:
            masters[master] = gilded(os.path.join(PROD, master + ".png"))
        m = masters[master]
        x0, y0, x1, y1 = max(x0 - M, 0), max(y0 - M, 0), min(x1 + M, m.shape[1]), min(y1 + M, m.shape[0])
        a = m[y0:y1, x0:x1]
        pw, ph = x1 - x0, y1 - y0
        if how == "across":        # `size` is its drawn width
            dw, dh = size * pw / (pw - 2 * M), size * ph / (pw - 2 * M)
        elif how == "lying":       # `size` is its drawn width standing; stored with its length across the file
            dw, dh = size * pw / (pw - 2 * M), size * ph / (pw - 2 * M)
        else:                      # `size` is its drawn depth
            dw, dh = size * pw / (ph - 2 * M), size * ph / (ph - 2 * M)
        sw, sh = max(round(dw * PARTS_STORE), 2), max(round(dh * PARTS_STORE), 2)
        a = bleed(resize(a, sw, sh))
        ea = eb = 0
        if ends:
            along = ph if how == "lying" else pw
            stored = sh if how == "lying" else sw
            ea, eb = round((ends[0] + M) * stored / along), round((ends[1] + M) * stored / along)
        if how == "lying":
            a = a.transpose(1, 0, 2)     # (its upper end at the file's left, its left side on the file's top)
            dw, dh = dh, dw
        P[name] = a
        meta[name] = (dw, dh, ea, eb)
    m = gilded(os.path.join(PROD, ICONS + ".png"))
    for i, name in enumerate(ICON_NAMES):
        (x0, x1), (y0, y1) = ICON_X[i % 4], ICON_Y[i // 4]
        a = m[y0:y1, x0:x1]
        for tail, px in (("", ICON_BIG), ("_s", ICON_SMALL)):
            key = "icon_talk_" + name + tail
            P[key] = bleed(resize(a, px, px))
            meta[key] = (ICON_UNITS, ICON_UNITS, 0, 0)
    atlas, boxes = pack(P, PARTS_SHEET)
    pieces = {}
    for name, (bx0, by0, bx1, by1) in boxes.items():
        dw, dh, ea, eb = meta[name]
        pieces[name] = (bx0, by0, bx1, by1, r4(dw), r4(dh), ea, eb)
    return atlas, pieces


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the NPC talk scroll's art and numbers (2.1.117: ChatGPT's paintings of the scroll, used as
-- made). Made by Tools/make_book_talk.py (docs/plans/npc-talk-scroll.md, docs/plans/design-overhaul.md): do not edit
-- by hand, run the tool again.
--   Every size in UI units; a box is px of its file (Media/Talk/<file>.tga, `atlas` its size).
--   scroll.paper (Parchment on), scroll.dark (off): w, h = the painting's box (the sheet between the middles of its
--     torn edges; from the top caps' upper edge to the bottom caps' foot), roller = the top roller's depth; three
--     pieces of the one painting, each x from the box's left --
--       top: the upper roller, its ribbons and the sheet's first rows, whole (y: its upper edge under the box's top);
--       sheet: the sheet under it, shown from its top down as far as the scroll is unrolled (y the same);
--       foot: the lower roller with the sheet's torn end, whole (up: its upper edge over the box's foot, its first
--         `fade` units fading onto the sheet).
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth, the two ends kept whole where the piece is cut in three (px of the file). A piece named
--     icon_talk_<name> is a row's icon in its frame (BH.Icon's "talk_<name>"; <name>_s its small copy).
--   open: what a frame's picture and the ring's portrait fill -- a share of the piece's size in from each edge.
--   tag: the small scroll beside an NPC (the piece talk_tag, whole): x, y = its sheet's corner inside the piece (the
--     middle of its torn edge; the caps' upper edge), w, h = the sheet's box, line = its words' middle under y.
--   seal: the wax seal's size, and its flat field's share of it.
--   scroll.*.tail: where the upper roller's ribbons end under the box's top (the page starts under them);
--     scroll.*.base: the lower roller's upper edge over the box's foot (the page ends over it).
--------------------------------------------------------------------------------
local _, ns = ...
ns.TalkBookData = """


def build():
    files, log = {}, []
    data = {"scroll": {}, "sheet": PARTS_SHEET, "open": {k: r4(v) for k, v in OPEN.items()},
            "tag": {"x": r4((TAG_SHEET[0] - TAG_PIECE[0] + M) * TAG_UNIT), "w": r4((TAG_SHEET[1] - TAG_SHEET[0]) * TAG_UNIT),
                    "y": r4((TAG_BOX[0] - TAG_PIECE[1] + M) * TAG_UNIT), "h": r4((TAG_BOX[1] - TAG_BOX[0]) * TAG_UNIT),
                    "line": r4((TAG_LINE - TAG_BOX[0]) * TAG_UNIT)},
            "seal": {"size": SEAL, "field": SEAL_FIELD}}
    for key in SCROLLS:
        atlas, d = scroll(key)
        files[os.path.join(OUT_DIR, d["file"] + ".tga")] = tga(atlas)
        data["scroll"][key] = d
        log.append("scroll %s: %s, %.1f x %.1f units, sheet %.1f long" % (
            key, SCROLLS[key]["master"], d["w"], d["h"], d["sheet"]["h"]))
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
    # (the first build's two files -- the paper tile and the drawn seal of Tools/make_talk_scroll.py -- are no longer
    #  made: removed)
    for n in gone:
        os.remove(os.path.join(OUT_DIR, n))
        log.append("removed " + n)
    print("\n".join(log))
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
