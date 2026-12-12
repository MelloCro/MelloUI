"""
The goods windows' own pieces on the Book window shell (2.1.117, docs/plans/windows-sheet3.md): the trade window, the
merchant, the bank and guild bank, the auction house -- what the shared shell (Tools/make_book_window.py,
Kit.BookWindow) has no piece for. ChatGPT's paintings used as made: nothing is drawn here, every piece is cut out of a
master (BuildData/masters/gilded_chronicle/production), brought to the size it has in the game and packed.

  - goods_card_rest / _lit: the item card of the concept's merchant window (window_pieces_2_take1): a row's dark stone
    cell in its brass edge with the octagon's cut corners. Its own painted slot is left out (its left brass end, its
    even stone, its right end): the game's item button stands where it stands, and its slot is the shell's square
    (Kit:BookControl "square") laid on the button itself. Laid in three across (the stone drawn out).
  - goods_money: the parchment money plate in its brass edge (window_pieces_2_take1), in three across.
  - goods_ring: the medallion ring of the window's own frame painting (window_frame_empty_take2) cut out alone, a disc
    at its brass edge, its dark inside with it: the trade window's second ring (the other player's), the same ring as
    the frame's own at the same size.

Each texture's file name carries the first 8 hex digits of its bytes' SHA-1 (parts_<hash>.tga): a changed sheet is a
NEW file, its old one removed, so a /reload never draws old pixels with new numbers.

    python Tools/make_book_goods.py             write them (MelloUI_Oldschool/Media/Goods/, Media/GoodsBook.lua)
    python Tools/make_book_goods.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np

from make_book_backpack import bleed, resize
from make_book_chat import gilded
from make_book_loot import pack, square, tga
from make_book_tooltip import lua, r4
from make_book_window import named
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Goods")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "GoodsBook.lua")
PARTS_STORE = 2.0          # stored px a unit of a part's drawn size (the shell's parts')
PARTS_SHEET = (512, 512)
WIN2 = "window_pieces_2_take1"
FRAME = "window_frame_empty_take2"

# name: (master, its columns in master px: the left end, the middle, the right end -- each (x0, x1) -- its rows
# (y0, y1), its drawn depth in units) -- a long piece put together from the painting's own columns (its painted slot
# left out) and cut in three: its two ends whole, its middle the client's to draw out
COMPOSED = {
    # the item card: its box 56..745 x 48..237 (189 px deep); its painted slot at 86..229 left out. Drawn 50 units deep:
    # the game's merchant item (153 x 44) with ~3 units of card round it
    "goods_card_rest": (WIN2, ((56, 84), (240, 700), (700, 745)), (48, 237), 50.0),
    "goods_card_lit": (WIN2, ((792, 820), (976, 1436), (1436, 1481)), (48, 237), 50.0),
}
# name: (master, its box in master px, its drawn depth in units, its two ends in master px) -- in three across
BANDS = {
    # the money plate: its brass box 532..835 x 304..407 (103 px deep), drawn round the game's money box (~22 deep)
    "goods_money": (WIN2, (530, 302, 837, 409), 24.0 * 107 / 103.0, (42, 42)),
}
# name: (master, the disc's middle, its radius in master px (the brass's outer edge), the units it is drawn across) --
# a round piece cut out of a painting as a disc, its edge softened over 2 px
DISCS = {
    # the frame's ring: its middle 148, 231; its dark inside 72.5 px, its brass 86 (window-shell.md §10); the frame is
    # drawn 404 units across its 972 px box, so the brass is 2 * 86 * 404 / 972 = 71.5 units across
    "goods_ring": (FRAME, (148.0, 231.0), 87.0, 2 * 87.0 * 404 / 972.0),
}
DIVIDER = "window_trade_divider_take1"   # W1: the rail 484..538 px across, its medallion 432..590 round 511, 750
GLOW = "window_trade_glow_take1"         # W2: the glow frame 73..1122 x 135..878, the tick 1198..1454 x 391..653
# name: (master, its columns (x0, x1), its rows: the top end, the middle, the foot end -- each (y0, y1) -- its drawn
# width in units) -- a standing piece put together from the painting's own rows (the medallion left out) and cut in
# three down its length (BH.LayThreeDown): the trade's divider rail, its two rounded ends whole
COMPOSED_DOWN = {
    "goods_divider": (DIVIDER, (474, 550), ((10, 90), (120, 640), (1440, 1525)), 7.5 * 76 / 54.0),
}
# name: (master, its middle, its side in master px, what is measured (px) and its drawn size in units) -- a square
# piece whole (as make_book_window's SQUARES)
SQUARES = {
    # the swap medallion of the divider: 158 px across, drawn so the rail (54 px) is 7.5 units: 22 units
    "goods_swap": (DIVIDER, (511.0, 750.0), 172, 158, 158 * 7.5 / 54.0),
    # the accepted side's tick: 256 px across, drawn 15 units (the concept's ~12; a little over for its tick to read)
    "goods_tick": (GLOW, (1326.0, 522.0), 270, 256, 15.0),
    # the Bank window's emblem (W3, take 2: the door as large as the concept's; take 1 drew it small): its vault door
    # on its dark disc, ~1104 px across (1095 x 1114: its foot's shadow); its square at the shell's emblem share
    # (1100 / 1072, make_book_window's friends), drawn as the ring's dark inside (61 units) -- the shell finds it by
    # its name (o.emblem = "bank")
    "window_emblem_bank": ("window_emblem_bank_take2", (620.0, 630.5), 1133, 1104, 61.0),
    # the Auction House window's emblem (W4): its gavel on its dark disc, ~1097 px across (1090 x 1104: its foot's
    # shadow); the same share and size as the bank's (o.emblem = "auction")
    "window_emblem_auction": ("window_emblem_auction_take1", (618.5, 631.5), 1126, 1097, 61.0),
}
# name: (master, its box in master px, its corners in master px, the units a master px is drawn) -- a frame whose
# middle is empty, laid by nine regions (its corners whole, its sides drawn out): the accepted side's green glow, its
# bright line ~26 px in, its light ~72 px deep: drawn ~6 units
NINES = {
    "goods_glow": (GLOW, (66, 128, 1130, 886), 112, 6.0 / 72.0),
}
# of a piece's side, the part the game's own region covers: the ring's dark inside (the portrait's disc); the money
# plate's brass box; the glow's: from its outer edge to its bright line (units), what stands outside a panel's edge
SHARES = {"ring": 2 * 72.5 / np.ceil(2 * 87.0 + 4), "money": 103 / 107.0, "glow_out": round(26 * 6.0 / 72.0, 4)}


def composed(m, cols, rows):
    """(the piece put together from the painting's own columns, the two ends' widths in master px)"""
    y0, y1 = rows
    parts = [m[y0:y1, a:b] for a, b in cols]
    return np.concatenate(parts, axis=1), (cols[0][1] - cols[0][0], cols[2][1] - cols[2][0])


def disc(m, mid, radius):
    side = int(np.ceil(radius * 2 + 4))
    a = square(m, mid, side)
    # (square's own corner: the disc's middle in the square, px centres at +0.5)
    cx = mid[0] - int(round(mid[0] - side / 2.0)) - 0.5
    cy = mid[1] - int(round(mid[1] - side / 2.0)) - 0.5
    yy, xx = np.mgrid[0:side, 0:side].astype(np.float32)
    r = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    a[..., 3] *= np.clip((radius - r) / 2.0 + 0.5, 0, 1)
    return a


def parts():
    masters = {}

    def M(name):
        if name not in masters:
            masters[name] = gilded(os.path.join(PROD, name + ".png"))
        return masters[name]

    P, meta = {}, {}
    for name, (master, cols, rows, depth) in COMPOSED.items():
        a, (ea, eb) = composed(M(master), cols, rows)
        k = depth * PARTS_STORE / float(rows[1] - rows[0])
        w, h = max(int(round(a.shape[1] * k)), 2), max(int(round(a.shape[0] * k)), 2)
        P[name] = bleed(resize(a, w, h))
        meta[name] = (depth * a.shape[1] / float(a.shape[0]), depth, int(round(ea * k)), int(round(eb * k)))
    for name, (master, (x0, y0, x1, y1), depth, ends) in BANDS.items():
        a = M(master)[y0:y1, x0:x1]
        k = depth * PARTS_STORE / (y1 - y0)
        w, h = max(int(round((x1 - x0) * k)), 2), max(int(round((y1 - y0) * k)), 2)
        P[name] = bleed(resize(a, w, h))
        meta[name] = (depth * (x1 - x0) / float(y1 - y0), depth, int(round(ends[0] * k)), int(round(ends[1] * k)))
    for name, (master, (x0, x1), ends, width) in COMPOSED_DOWN.items():
        m = M(master)
        a = np.concatenate([m[y0:y1, x0:x1] for y0, y1 in ends], axis=0)
        k = width * PARTS_STORE / float(x1 - x0)
        w, h = max(int(round((x1 - x0) * k)), 2), max(int(round(a.shape[0] * k)), 2)
        P[name] = bleed(resize(a, w, h))
        ta, tb = ends[0][1] - ends[0][0], ends[2][1] - ends[2][0]
        meta[name] = (width, width * a.shape[0] / float(x1 - x0), int(round(ta * k)), int(round(tb * k)))
    for name, (master, mid, side, measured, units) in SQUARES.items():
        drawn = units * side / float(measured)
        px = max(int(round(drawn * PARTS_STORE)), 2)
        P[name] = bleed(resize(square(M(master), mid, side), px, px))
        meta[name] = (drawn, drawn, 0, 0)
    for name, (master, (x0, y0, x1, y1), corner, unit) in NINES.items():
        a = M(master)[y0:y1, x0:x1]
        k = unit * PARTS_STORE
        w, h = max(int(round((x1 - x0) * k)), 2), max(int(round((y1 - y0) * k)), 2)
        P[name] = bleed(resize(a, w, h))
        c = int(round(corner * k))
        meta[name] = ((x1 - x0) * unit, (y1 - y0) * unit, c, c)
    for name, (master, mid, radius, units) in DISCS.items():
        a = disc(M(master), mid, radius)
        drawn = units * a.shape[0] / (2 * radius)
        px = max(int(round(drawn * PARTS_STORE)), 2)
        P[name] = bleed(resize(a, px, px))
        meta[name] = (drawn, drawn, 0, 0)
    atlas, boxes = pack(P, PARTS_SHEET)
    pieces = {}
    for name, (bx0, by0, bx1, by1) in boxes.items():
        dw, dh, ea, eb = meta[name]
        pieces[name] = (bx0, by0, bx1, by1, r4(dw), r4(dh), ea, eb)
    return atlas, pieces


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the goods windows' own pieces on the Book window shell (2.1.117: ChatGPT's paintings, used as
-- made). Made by Tools/make_book_goods.py (docs/plans/windows-sheet3.md): do not edit by hand, run the tool again.
--   sheet, parts_file, parts: the parts' sheet (Media/Goods/<parts_file>.tga; its name carries its content's hash) and
--     its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn width and depth (units), then a
--     band's two ends (px of the file; a standing band's top and foot; a nine's corner; 0 for a round piece): the item
--     card at rest and lit, the money plate, the ring, the trade's divider (standing) and swap medallion, the accepted
--     side's glow (a nine, its middle empty) and tick.
--   share: of a piece's own side (a band's depth) the part the game's own region covers -- the ring's dark inside
--     (ring: the portrait's disc), the money plate's brass box (money); glow_out: units from the glow's outer edge to
--     its bright line (the line on the panel's edge).
--------------------------------------------------------------------------------
local _, ns = ...
ns.GoodsBookData = """


def build():
    files, log = {}, []
    atlas, pieces = parts()
    raw = tga(atlas)
    data = {"sheet": PARTS_SHEET, "share": {k: r4(v) for k, v in SHARES.items()}, "parts": pieces,
            "parts_file": named("parts", raw)}
    files[os.path.join(OUT_DIR, data["parts_file"] + ".tga")] = raw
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
    gone = sorted(os.path.join(OUT_DIR, f) for f in (os.listdir(OUT_DIR) if os.path.isdir(OUT_DIR) else [])
                  if f.lower().endswith(".tga") and os.path.join(OUT_DIR, f) not in files)
    for path in gone:
        stale.append(path)
        if not check:
            os.remove(path)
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
            print("%d files out of date or to remove (of %d):" % (len(stale), len(files)))
            for p in stale:
                print("  " + os.path.relpath(p, ADDON))
            return 1
        print("all %d files up to date" % len(files))
        return 0
    print("\n".join(log))
    print("%d files, %d written or removed" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
