"""
The role medallions in Oldschool's Book look (2.1.117): the tank, healer and damage medallions ChatGPT painted for
take B of the Dungeon Call card (order DCC1: masters/gilded_chronicle/production/dungeoncall_b_pieces_take1.png, the
user's download yes of 2026-12-09), kept as Oldschool's own art so that every painted piece shows a role the same way
(the brain, 2026-12-09: one look for a role everywhere -- the Dungeon Call card, the role poll): Kit:BookRole
(Modules/KitBookWidget.lua) lays them.

Each medallion is cut along its own painted edge (the sheet's alpha as ChatGPT made it: make_dungeon_call_b.piece) and
scaled uniformly, STORE px a unit at UNITS units across; nothing is painted here. The three go on one sheet
(Media/Roles/roles.tga) and their numbers into Media/RolesBook.lua (ns.RolesBookData: the sheet and its parts as
Kit.BookHud reads them -- x0, y0, x1, y1, the drawn width and height, no ends). Deterministic.

    python Tools/make_book_roles.py            write them
    python Tools/make_book_roles.py --check    exit 1 unless both files are up to date
"""
import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import ADDON  # noqa: E402
from make_book_backpack import bleed  # noqa: E402
from make_book_loot import pack, tga  # noqa: E402
from make_book_tooltip import lua, r4  # noqa: E402
from make_dungeon_call_b import ALPHA, DCC1, load, piece  # noqa: E402

OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Roles")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "RolesBook.lua")
SHEET = (512, 128)
UNITS = 60.0      # a medallion's width as the Dungeon Call card draws it
STORE = 2.0       # px a unit
# a point inside each medallion on DCC1 (px of the 1536 x 1024 sheet, its alpha's shapes, measured 2026-12-09)
ROLES = {
    "role_tank": (345, 591),
    "role_healer": (760, 591),
    "role_damager": (1175, 590),
}


def build():
    sheet = load(DCC1)
    lab, _ = ndimage.label(sheet[..., 3] > ALPHA)
    P, meta = {}, {}
    for name, at in ROLES.items():
        p = piece(sheet, lab, at, UNITS * STORE)
        P[name] = bleed(p)
        meta[name] = (UNITS, UNITS * p.shape[0] / float(p.shape[1]))
    atlas, boxes = pack(P, SHEET)
    parts = {}
    for name, (x0, y0, x1, y1) in boxes.items():
        dw, dh = meta[name]
        parts[name] = (x0, y0, x1, y1, r4(dw), r4(dh), 0, 0)
    return atlas, {"sheet": SHEET, "parts": parts}


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the role medallions in the Book look (2.1.117: ChatGPT's DCC1 pieces, used as made). Made by
-- Tools/make_book_roles.py (docs/plans/dungeon-call-oldschool.md, docs/plans/design-overhaul.md): do not edit by
-- hand, run the tool again.
--   sheet, parts: Media/Roles/roles.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1,
--     the drawn width and height in units, no ends. Laid by Kit:BookRole (Modules/KitBookWidget.lua).
--------------------------------------------------------------------------------
local _, ns = ...
ns.RolesBookData = """


def main():
    args = sys.argv[1:]
    check = "--check" in args
    bad = [a for a in args if a != "--check"]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    atlas, data = build()
    files = {os.path.join(OUT_DIR, "roles.tga"): tga(atlas),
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
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    np.seterr(all="ignore")
    sys.exit(main())
