"""
The calendar's own pieces in Oldschool's Book look (2.1.117, the design overhaul: docs/plans/calendar-levelup-book.md,
docs/plans/design-overhaul.md; the user, 2026-12-09: "8. Calendar dates: Big numbers (concept)"): sheet 6's Calendar
on ChatGPT's paintings, used as made. Nothing is drawn here: every piece is cut out of a master
(BuildData/masters/gilded_chronicle/production), brought to the size it has in the game and packed.

  - parts.tga: CAL2's day cells (four parchment cells, each with its ink rule on the right and the bottom, laid in
    turn over the grid so the paper does not repeat; the dimmed cell of another month's day; the weekday row's tile)
    and CAL1's pieces (the "31" emblem on its dark disc, for the window's ring; today's gold frame, its line on the
    day's edge).
  - Media/CalendarBook.lua: their numbers (ns.CalendarBookData).

    python Tools/make_book_calendar.py             write them (MelloUI_Oldschool/Media/Calendar/, Media/CalendarBook.lua)
    python Tools/make_book_calendar.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np

from make_book_backpack import resize
from make_book_chat import gilded
from make_book_loot import pack, tga
from make_book_tooltip import lua, r4
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Calendar")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "CalendarBook.lua")
STORE = 1.5                # stored px a unit of a piece's drawn size
SHEET = (512, 512)

CELL = 91.0                # CalendarDayButtonTemplate: a day 91 x 91 units, the grid's days side by side
HEAD = (91.0, 28.0)        # a weekday's tile (the row 28 units deep over the grid)
# Master px (left, top, one past the right and the bottom): each piece's painted box, its soft outer px with it.
CELLS = {"master": "calendar_cells_take1",
         "cell1": (67, 74, 470, 478), "cell2": (567, 74, 969, 478), "cell3": (1066, 74, 1470, 478),
         "cell4": (67, 546, 470, 950), "dim": (567, 546, 969, 950), "head": (1051, 673, 1481, 809)}
# CAL1: the disc square on its circle (724 px across from x 134; the px under it a shadow the ring covers); today's
# frame whole with its glow, `line` its gold line's middle (left, top, right, bottom master px) -- the line laid on
# the day's own edge, LINE_IN units inside it
EMBLEM = {"master": "calendar_emblem_today_take1", "disc": (134, 75, 858, 799), "disc_units": 64.0,
          "today": (989, 141, 1596, 746), "line": (1012, 162, 1572, 722)}
LINE_IN = 2.0


def cut(m, box, w_units, h_units):
    x0, y0, x1, y1 = box
    w, h = round(w_units * STORE), round(h_units * STORE)
    return resize(m[y0:y1, x0:x1], w, h), (w_units, h_units)


def build():
    files, log = {}, []
    cells = gilded(os.path.join(PROD, CELLS["master"] + ".png"))
    emb = gilded(os.path.join(PROD, EMBLEM["master"] + ".png"))
    P, units = {}, {}
    for name in ("cell1", "cell2", "cell3", "cell4", "dim"):
        P[name], units[name] = cut(cells, CELLS[name], CELL, CELL)
    P["head"], units["head"] = cut(cells, CELLS["head"], HEAD[0], HEAD[1])
    P["disc"], units["disc"] = cut(emb, EMBLEM["disc"], EMBLEM["disc_units"], EMBLEM["disc_units"])
    # today's frame: its line square to the day less LINE_IN a side, the glow round it at the same density
    tx0, ty0, tx1, ty1 = EMBLEM["today"]
    lx0, ly0, lx1, ly1 = EMBLEM["line"]
    k = (CELL - 2 * LINE_IN) / float(lx1 - lx0)          # units a master px
    P["today"], units["today"] = cut(emb, EMBLEM["today"], (tx1 - tx0) * k, (ty1 - ty0) * k)
    # where the line's square lies in the piece (units from its left / top): the piece is centred on the day by it
    today = {"left": r4((lx0 - tx0) * k), "top": r4((ly0 - ty0) * k), "right": r4((tx1 - lx1) * k),
             "bottom": r4((ty1 - ly1) * k)}
    atlas, boxes = pack(P, SHEET)
    files[os.path.join(OUT_DIR, "parts.tga")] = tga(atlas)
    parts = {}
    for name, b in boxes.items():
        parts[name] = [b[0], b[1], b[2], b[3], r4(units[name][0]), r4(units[name][1])]
        log.append("%-6s %3d x %3d px, %.1f x %.1f units" % (name, b[2] - b[0], b[3] - b[1], units[name][0],
                                                              units[name][1]))
    used = max(b[3] for b in boxes.values())
    log.append("parts: %d pieces, %d of %d rows used" % (len(boxes), used, SHEET[1]))
    data = {"sheet": list(SHEET), "parts": parts, "today": today, "cells": 4}
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    return files, log


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the calendar's own art and numbers (2.1.117: ChatGPT's paintings CAL1 and CAL2 of sheet 6's
-- Calendar, used as made). Made by Tools/make_book_calendar.py (docs/plans/calendar-levelup-book.md): do not edit by
-- hand, run the tool again.
--   sheet: Media/Calendar/parts.tga's size in px. parts: name = { x0, y0, x1, y1 (px of the sheet), w, h (the units
--     it is drawn at) } -- cell1..cell<cells> a day's parchment with its ink rule right and bottom (laid in turn),
--     dim another month's day, head a weekday's tile, disc the "31" emblem for the window's ring, today today's gold
--     frame. today: the units from the piece's edges to its gold line's middle (the line lies on the day's edge).
--------------------------------------------------------------------------------
local _, ns = ...
ns.CalendarBookData = """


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
