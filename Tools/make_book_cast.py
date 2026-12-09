"""
The cast bars' and the stopwatch's art in Oldschool's Book look (2.1.117, the design overhaul: docs/plans/hud-meter-threat.md,
docs/plans/design-overhaul.md): the game's player, overlay and pet cast bars and the stopwatch on ChatGPT's CB1 (the
concept CB0's pieces painted empty on a transparent canvas), used as made. Nothing is drawn here: every piece is cut
out of the master (BuildData/masters/gilded_chronicle/production/castbar_pieces_take1.png), brought to the size it has
in the game and packed.

  - parts.tga: the big frame (the spell's window, the band for the name and the time, the trough, the brass caps:
    the player's bar), the small one (the pet's), the fill as a near-white tint map (the cast's colour is the vertex
    colour), the spark, the shield, the stopwatch's panel with its title plate, its green and red coins and its two
    glyphs.
  - Media/CastBook.lua: their numbers (ns.CastBookData).

    python Tools/make_book_cast.py             write them (MelloUI_Oldschool/Media/Cast/, Media/CastBook.lua)
    python Tools/make_book_cast.py --check     exit 1 unless every file is up to date
"""
import os
import sys

from make_book_backpack import bleed, resize
from make_book_chat import gilded
from make_book_loot import pack, tga
from make_book_tooltip import lua, r4
from paths import ADDON, MASTERS

MASTER = os.path.join(MASTERS, "gilded_chronicle", "production", "castbar_pieces_take1.png")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Cast")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "CastBook.lua")
STORE = 2.0                # stored px a unit of a piece's drawn size
SHEET = (1024, 256)

# A frame: box, the piece with its soft edge (master px: left, top, one past the right and the bottom); ends, the
# whole left and right ends (master px from the box's sides: between them the painting is even across, the client
# draws it out); trough, the dark slot the game's bar fills (its rect is the bar's); icon, the spell's window; band,
# the stone over the trough where the name and the time stand; time, room kept at the band's right for the time;
# shield, the shield's middle and its width; bar, the game's bar height in units the frame is drawn at by default.
# All in master px; the Lua's numbers are from the box's left and top.
FRAMES = {
    "big": {"piece": "cast_big", "box": (30, 141, 881, 338), "ends": (230, 121), "trough": (216, 248, 826, 298),
            "icon": (60, 170, 196, 308), "band": (236, 176, 820, 238), "time": 130, "shield": (200, 296, 56),
            "bar": 11.0},
    "small": {"piece": "cast_small", "box": (915, 162, 1507, 316), "ends": (185, 77),
              "trough": (1061, 248, 1466, 283), "icon": (943, 186, 1045, 292), "band": (1074, 194, 1462, 238),
              "time": 110, "shield": (1045, 288, 44), "bar": 10.0},
}
# The fill: a long piece cut in three (its rounded ends whole), stored DEPTH units deep; the spark and the shield
# whole; the stopwatch's pieces whole at their drawn size in units.
FILL = {"box": (74, 441, 976, 506), "ends": (40, 40), "depth": 16.0}
WHOLE = {
    "cast_spark": ((1056, 414, 1164, 515), 32.0),
    "cast_shield": ((1289, 402, 1397, 534), 24.0),
    "watch_panel": ((54, 585, 641, 892), 76.0),
    "watch_coin_green": ((698, 663, 885, 856), 28.0),
    "watch_coin_red": ((911, 664, 1098, 856), 28.0),
    "watch_reset": ((1335, 692, 1463, 824), 16.0),
    "watch_playpause": ((1160, 708, 1279, 804), 14.0),
}
SPARK_DEPTH = 1.8          # the spark's height, of the bar's (CB0: the star over the fill's leading edge)


def build():
    m = gilded(MASTER)
    P, meta = {}, {}
    for kind, d in FRAMES.items():
        x0, y0, x1, y1 = d["box"]
        k = d["bar"] / float(d["trough"][3] - d["trough"][1])   # units a master px at the default bar
        s = k * STORE
        w, h = max(int(round((x1 - x0) * s)), 2), max(int(round((y1 - y0) * s)), 2)
        P[d["piece"]] = bleed(resize(m[y0:y1, x0:x1], w, h))
        meta[d["piece"]] = ((x1 - x0) * k, (y1 - y0) * k, int(round(d["ends"][0] * w / float(x1 - x0))),
                            int(round(d["ends"][1] * w / float(x1 - x0))))
    x0, y0, x1, y1 = FILL["box"]
    s = FILL["depth"] * STORE / float(y1 - y0)
    w, h = int(round((x1 - x0) * s)), int(round(FILL["depth"] * STORE))
    P["cast_fill"] = bleed(resize(m[y0:y1, x0:x1], w, h))
    meta["cast_fill"] = ((x1 - x0) * FILL["depth"] / float(y1 - y0), FILL["depth"],
                         int(round(FILL["ends"][0] * s)), int(round(FILL["ends"][1] * s)))
    for name, ((x0, y0, x1, y1), units) in WHOLE.items():
        # (units: the piece's larger side drawn)
        side = max(x1 - x0, y1 - y0)
        s = units * STORE / float(side)
        w, h = max(int(round((x1 - x0) * s)), 2), max(int(round((y1 - y0) * s)), 2)
        P[name] = bleed(resize(m[y0:y1, x0:x1], w, h))
        meta[name] = ((x1 - x0) * units / float(side), (y1 - y0) * units / float(side), 0, 0)
    atlas, boxes = pack(P, SHEET)
    parts = {}
    for name, (bx0, by0, bx1, by1) in boxes.items():
        dw, dh, ea, eb = meta[name]
        parts[name] = (bx0, by0, bx1, by1, r4(dw), r4(dh), ea, eb)
    data = {"sheet": SHEET, "parts": parts}
    for kind, d in FRAMES.items():
        bx, by = d["box"][0], d["box"][1]

        def rel(r):
            return [r4(r[0] - bx), r4(r[1] - by), r4(r[2] - bx), r4(r[3] - by)]
        sx, sy, sw = d["shield"]
        data[kind] = {"piece": d["piece"], "w": d["box"][2] - bx, "h": d["box"][3] - by, "trough": rel(d["trough"]),
                      "icon": rel(d["icon"]), "band": rel(d["band"]), "time": d["time"],
                      "shield": [sx - bx, sy - by, sw]}
    sp = WHOLE["cast_spark"][0]
    data["spark"] = [r4(SPARK_DEPTH * (sp[2] - sp[0]) / float(sp[3] - sp[1])), SPARK_DEPTH]
    sh = WHOLE["cast_shield"][0]
    data["shield_aspect"] = r4((sh[3] - sh[1]) / float(sh[2] - sh[0]))
    used = max(b[3] for b in boxes.values())
    return atlas, data, "parts: %d pieces, %d of %d rows used" % (len(parts), used, SHEET[1])


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the cast bars' and the stopwatch's art and numbers in the Book look (2.1.117: ChatGPT's CB1,
-- used as made). Made by Tools/make_book_cast.py (docs/plans/hud-meter-threat.md, docs/plans/design-overhaul.md): do
-- not edit by hand, run the tool again.
--   sheet, parts: Media/Cast/parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the
--     drawn width and depth, the two ends kept whole where the piece is cut in three (px of the file).
--   big (the player's and the overlay bar), small (the pet's): the frame's piece, its size (w, h) and in the same
--     measure from its left and top: trough (the dark slot: the game's bar's rect), icon (the spell's window), band
--     (where the name and the time stand), time (room kept at the band's right for the time), shield (its middle and
--     width). CastBarPanel.lua lays the frame by the bar's height: the trough's depth is the bar's.
--   spark: its width and height, of the bar's height; shield_aspect: the shield's height to its width.
--------------------------------------------------------------------------------
local _, ns = ...
ns.CastBookData = """


def main():
    args = sys.argv[1:]
    check = "--check" in args
    bad = [a for a in args if a != "--check"]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    atlas, data, log = build()
    files = {os.path.join(OUT_DIR, "parts.tga"): tga(atlas),
             DATA: (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")}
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
    print(log)
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
