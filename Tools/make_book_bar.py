"""The action bars in the Book's look (2.1.117): ChatGPT's paintings of the bar's frame, a button's slot and the
experience bar, cut for the game AS PAINTED (docs/plans/design-overhaul.md; the user, 2026-12-07: "And i want those
concepts to be like that in the game", and of the builds made from small pieces: "you keep insisting on Recreating the
Artwork Chat GPT Creates instead of just using the thing that he made for you").

Masters (Workspace/BuildData/masters/gilded_chronicle/production, ordered 2026-12-08 from the whole-screen concept's
action bar):
  bar_frame_empty_take1   the frame alone: the iron double rail with its rivets, four brass corner caps, the stone
  bar_frame_cross_take1   the same frame in the shape of a cross: how the rail turns round an inner corner (bars
                          snapped together give the outline inner corners), one of each direction
  bar_slots_take1         a button's slot, five in a row: empty, the edge alone, lit, pressed, checked
  bar_slot_pressed_face_take1   the pressed slot again with its face (2026-12-08): the sheet's pressed brass and a
                          translucent black face, a third darker -- the pressed piece cut from it
  bar_xp_take1            the experience bar: the empty trough with its pointed brass ends, the fill in a neutral grey
                          (the game colours it), the trough with ten ticks (ChatGPT: the plain one is the default)

Nothing is repainted here: a piece is a box of its painting, sized down at most, its alpha faded where it lies over
another piece (the frame's blocks over its strips, the strips' inner edge over the stone).

  Media/Bar/frame.tga   the frame's four corner blocks whole and one stretch of each side between two rivets' middles
  Media/Bar/stone.tga   the frame's stone, its even middle: one copy, laid turned over (the engine's MIRROR wrap)
  Media/Bar/parts.tga   the five slots, the trough, the ticked trough
  Media/Bar/swipe.tga   a cooldown's swipe on a slot: the edge's opening as its alpha (the face in its shape, the
                        brass left clear), cut from the edge alone's own alpha
  Media/Bar/fill.tga    the experience bar's fill, the neutral strip whole (its light line, its dark edges, its
                        rounded ends): a status bar's fill is one whole file, which the bar cuts at its value
  Media/BarBook.lua     their numbers (ns.BarBookData, read by Modules/KitBookBar.lua)

    python Tools/make_book_bar.py             write them
    python Tools/make_book_bar.py --check     exit 1 unless every file is up to date
    python Tools/make_book_bar.py --preview P a picture of the pieces to P
"""
import os
import sys

import numpy as np
from PIL import Image

from make_book_backpack import bleed, lua, r3, resize, tga
from make_book_chat import feather, gilded, pack
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
MEDIA = os.path.join(ADDON, "MelloUI_Oldschool", "Media")
OUT_DIR = os.path.join(MEDIA, "Bar")
DATA = os.path.join(MEDIA, "BarBook.lua")

# ------------------------------------------------------------------------------------------------------- the frame
# Master px, from the painting's own box. Stored at HALF the master's px: its rail, 30 px deep, is drawn about a
# quarter of a button deep (11 units of a 45-unit button), so the file holds 1.4 px a unit -- and about one and a half
# a screen px on a 1080 screen: the user, 2026-12-07, "ingame when its sized down looks way too sharp".
FRAME = "bar_frame_empty_take1"
FRAME_BOX = (33, 173, 2136, 553)       # 2103 x 380
FRAME_STORE = 0.5
RAIL = 30                              # the rail's depth, the dark line under it not counted
DEPTH = 58                             # a strip's depth: the rail and the stone's shaded edge under it
LAP = 74                               # where a side's strip starts, from the frame's corner (past the cap, 66 before
#                                        the first rivet's middle)
FADE = 10                              # a block's faded end over its strip; BLOCK = LAP + FADE
BLOCK = LAP + FADE
EDGE_FADE = 12                         # a strip's inner edge fading onto the stone
# the rivets' middles along the top and the foot rail (the same on both), and down the two side rails: read off the
# painting (the cuts between two rivets lie in plain rail, a few px either way show nothing)
RIVETS_X = (140, 273, 403, 532, 676, 802, 939, 1074, 1207, 1317, 1436, 1569, 1702, 1835, 1961)
RIVETS_Y = (87, 161, 254)
RUN_X = (LAP, 2103 - LAP)              # a top / foot rail between its two blocks: all of it, as painted
RUN_Y = (LAP, 380 - LAP)               # ... a side rail
STONE = (540, 62, 1564, 318)           # the stone's even middle, 1024 x 256
# the cross: its four inner corners (the outline's corner points, master px of that painting; its rail is as deep as
# the frame's), named by the quadrant that is empty there
CROSS = "bar_frame_cross_take1"
INNER = {"itl": (737, 242), "itr": (1245, 242), "ibl": (737, 544), "ibr": (1245, 544)}
INNER_LAP = 40                         # where a side's strip stops before an inner corner; the block reaches FADE more
FRAME_SHEET = (1024, 256)

# ------------------------------------------------------------------------------------------------------- the slots
SLOTS = "bar_slots_take1"
SLOT_RUNS = ((32, 306), (334, 605), (633, 903), (932, 1202), (1231, 1504))
SLOT_ROWS = (379, 649)
SLOT_NAMES = ("empty", "edge", "lit", "pressed", "checked")
SLOT_SIDE = 276                        # a slot's square in the master (its edge 272 and its soft outline)
SLOT_STORE = 138                       # ... and in the file: 3 px a unit on a 45-unit button
SWIPE_SOLID = 250                      # the edge's alpha from which a px is the brass itself (the face ends there)
# The pressed slot with its face (2026-12-08; the user of the game's light over the button: "the pressed action bar
# button ... looks awfull"): the sheet's pressed slot only dims the brass, its face delivered clear, so a pressed
# button barely changed. ChatGPT's answer to "the pressed slot again ... now with its FACE painted": the sheet's own
# pressed brass, px for px, with a translucent black face (a third darker, deeper along the inner edges). Its slot's
# square lies at PRESSED_AT in that file (matched on the brass against the sheet's pressed square)
PRESSED = "bar_slot_pressed_face_take1"
PRESSED_AT = (24, 20)

# ------------------------------------------------------------------------------------------------ the experience bar
XP = "bar_xp_take1"
XP_ROWS = {"trough": (24, 203, 2148, 280), "fill": (61, 335, 2111, 390), "ticks": (24, 449, 2148, 525)}
XP_STORE = 0.4                         # 31 px high for a bar about 11 units: 2.8 px a unit
XP_END = 96                            # a pointed end, master px (its brass point and the trough's first px)
XP_OPEN = (37, 13, 37, 14)             # the trough's opening inside its brass, master px from each side (l, t, r, b)
XP_FILL = (1024, 32)                   # the fill's file: the strip whole (the bar stretches it over its own rect)
# The colour the game gives the strip multiplies it, and the strip is a middle grey: under the game's own purple it
# shows far darker than the concept's bar. The tint under which it shows the CONCEPT's experience purple: least squares
# over the fill's rows, the whole-screen concept's bar against this strip (2026-12-08; each channel 1 at most) --
# 202, 99, 225 on the light line where the concept has 188, 116, 208; 128, 63, 142 in the middle for 123, 55, 152.
XP_TINT = (0.9, 0.44, 1.0)
PARTS_SHEET = (1024, 256)


def master(name):
    return gilded(os.path.join(PROD, name + ".png"))


def half(a):
    h, w = a.shape[:2]
    return resize(a, round(w * FRAME_STORE), round(h * FRAME_STORE))


def st(v):
    """a master px count in the file's px"""
    return round(v * FRAME_STORE)


def cuts(rivets, run):
    """a run's cuts between its rivets, the file's px from its start: its two ends and the middles between two rivets"""
    mids = [(a + b) / 2 for a, b in zip(rivets, rivets[1:])]
    return [0] + [st(m - run[0]) for m in mids] + [st(run[1] - run[0])]


def rivets(at, run):
    return [st(v - run[0]) for v in at]


def frame():
    m = master(FRAME)
    x0, y0, x1, y1 = FRAME_BOX
    a = m[y0:y1, x0:x1]
    H, W = a.shape[:2]
    P = {}
    # the four corners whole, each end fading over the strip that runs on under it and over the stone
    P["bf_tl"] = feather(a[:BLOCK, :BLOCK], "rb", FADE)
    P["bf_tr"] = feather(a[:BLOCK, W - BLOCK:], "lb", FADE)
    P["bf_bl"] = feather(a[H - BLOCK:, :BLOCK], "rt", FADE)
    P["bf_br"] = feather(a[H - BLOCK:, W - BLOCK:], "lt", FADE)
    # each side between its two blocks, its inner edge fading onto the stone
    P["bf_top"] = feather(a[:DEPTH, RUN_X[0]:RUN_X[1]], "b", EDGE_FADE)
    P["bf_bottom"] = feather(a[H - DEPTH:, RUN_X[0]:RUN_X[1]], "t", EDGE_FADE)
    P["bf_left"] = feather(a[RUN_Y[0]:RUN_Y[1], :DEPTH], "r", EDGE_FADE)
    P["bf_right"] = feather(a[RUN_Y[0]:RUN_Y[1], W - DEPTH:], "l", EDGE_FADE)
    # an inner corner whole: the rail's turn with its rivet, the two rails as far as the strips (fading over them),
    # the stone's shaded edge inside (fading onto the stone)
    c = master(CROSS)
    out = INNER_LAP + FADE
    for name, (cx, cy) in INNER.items():
        left, top = name[2] == "l", name[1] == "t"       # the empty quadrant's side
        xa, xb = (cx - out, cx + DEPTH) if left else (cx - DEPTH, cx + out)
        ya, yb = (cy - out, cy + DEPTH) if top else (cy - DEPTH, cy + out)
        b = feather(c[ya:yb, xa:xb], ("l" if left else "r") + ("t" if top else "b"), FADE)
        P["bf_" + name] = feather(b, ("r" if left else "l") + ("b" if top else "t"), EDGE_FADE)
    P = {k: (bleed(half(v)),) for k, v in P.items()}
    stone = a[STONE[1]:STONE[3], STONE[0]:STONE[2]].copy()
    assert stone[..., 3].min() > 250, "the stone's cut is not all stone"
    stone[..., 3] = 255
    return P, half(stone)


def slots():
    m = master(SLOTS)
    P = {}
    cy = (SLOT_ROWS[0] + SLOT_ROWS[1]) / 2
    h = SLOT_SIDE / 2
    for name, (xa, xb) in zip(SLOT_NAMES, SLOT_RUNS):
        cx = (xa + xb) / 2
        a = m[round(cy - h):round(cy - h) + SLOT_SIDE, round(cx - h):round(cx - h) + SLOT_SIDE]
        if name == "pressed":
            # (the pressed slot with its face, at the same square: its brass must be the sheet's where it lies)
            x0, y0 = PRESSED_AT
            face = master(PRESSED)[y0:y0 + SLOT_SIDE, x0:x0 + SLOT_SIDE]
            brass = a[..., 3] > 200
            off = np.abs((face[..., 3] > 200).astype(int) - brass.astype(int)).sum() / brass.sum()
            assert off < 0.02, "the pressed face's brass is not the sheet's at PRESSED_AT (%.3f off)" % off
            a = face
        P["bslot_" + name] = (bleed(resize(a, SLOT_STORE, SLOT_STORE)),)
    # the edge's opening and the brass's outer edge, shares of the square from each side: read along the square's two
    # middle lines of the edge alone, outward from the middle
    e = P["bslot_edge"][0][..., 3]
    mid = SLOT_STORE // 2

    def span(line, clear):
        a = b = mid
        while a > 0 and (line[a - 1] < 128) == clear:
            a -= 1
        while b < SLOT_STORE - 1 and (line[b + 1] < 128) == clear:
            b += 1
        return a, b

    (xa, xb), (ya, yb) = span(e[mid], True), span(e[:, mid], True)
    opening = (xa / SLOT_STORE, ya / SLOT_STORE, 1 - (xb + 1) / SLOT_STORE, 1 - (yb + 1) / SLOT_STORE)
    full = P["bslot_empty"][0][..., 3]
    (xa, xb), (ya, yb) = span(full[mid], False), span(full[:, mid], False)
    outer = (xa / SLOT_STORE, ya / SLOT_STORE, 1 - (xb + 1) / SLOT_STORE, 1 - (yb + 1) / SLOT_STORE)
    return P, opening, outer


def swipe(edge):
    """a cooldown's swipe on the slot's face only, in its shape: white where the edge alone is clear inside its brass
    (the opening, its notched corners and the soft fall of the inner bevel as painted), nothing on the brass or past it.
    `edge`: the edge alone's cut (its alpha is all this reads)"""
    from scipy import ndimage
    a = edge[..., 3]
    # the face: every px reached from the middle without crossing the brass (the ring is solid all round)
    inside, _ = ndimage.label(a < SWIPE_SOLID)
    face = inside == inside[SLOT_STORE // 2, SLOT_STORE // 2]
    out = np.zeros(edge.shape, np.float32)
    out[..., :3] = 255
    out[..., 3] = np.where(face, 255 - a, 0)
    return out


def xp():
    m = master(XP)
    P = {}
    for name in ("trough", "ticks"):
        x0, y0, x1, y1 = XP_ROWS[name]
        a = m[y0:y1, x0:x1]
        P["bxp_" + name] = (bleed(resize(a, round(a.shape[1] * XP_STORE), round(a.shape[0] * XP_STORE))),)
    return P


def fill():
    """the fill strip whole at the file's size, and its mean grey (0..1, where it is painted)"""
    x0, y0, x1, y1 = XP_ROWS["fill"]
    a = master(XP)[y0:y1, x0:x1]
    grey = float((a[..., :3].mean(axis=2) * a[..., 3]).sum() / a[..., 3].sum() / 255)
    return bleed(resize(a, XP_FILL[0], XP_FILL[1])), grey


def build():
    files = {}
    F, stone = frame()
    atlas, fb = pack(F, FRAME_SHEET)
    files[os.path.join(OUT_DIR, "frame.tga")] = tga(atlas)
    files[os.path.join(OUT_DIR, "stone.tga")] = tga(stone)
    S, opening, outer = slots()
    X = xp()
    parts = dict(S)
    parts.update(X)
    patlas, pb = pack(parts, PARTS_SHEET)
    # (a trough is laid in three, BH.LayThree: its two pointed ends whole -- a piece's 7th and 8th number)
    tip = round(XP_END * XP_STORE)
    for name in ("bxp_trough", "bxp_ticks"):
        pb[name] = list(pb[name][:4]) + [0, 0, tip, tip]
    files[os.path.join(OUT_DIR, "parts.tga")] = tga(patlas)
    files[os.path.join(OUT_DIR, "swipe.tga")] = tga(swipe(S["bslot_edge"][0]))
    strip, grey = fill()
    files[os.path.join(OUT_DIR, "fill.tga")] = tga(strip)
    data = {
        "frame": {
            "sheet": FRAME_SHEET, "parts": {k: fb[k] for k in F},
            "rail": st(RAIL), "depth": st(DEPTH), "lap": st(LAP), "block": st(BLOCK),
            "ilap": st(INNER_LAP), "iout": st(INNER_LAP + FADE),
            "cuts": {"across": cuts(RIVETS_X, RUN_X), "down": cuts(RIVETS_Y, RUN_Y)},
            "rivets": {"across": rivets(RIVETS_X, RUN_X), "down": rivets(RIVETS_Y, RUN_Y)},
            "stone": (st(STONE[2] - STONE[0]), st(STONE[3] - STONE[1])),
        },
        "parts": {"sheet": PARTS_SHEET, "boxes": {k: pb[k] for k in parts}},
        "slot": {"opening": [r3(v) for v in opening], "outer": [r3(v) for v in outer], "px": SLOT_STORE},
        "xp": {"tip": round(XP_END * XP_STORE), "high": pb["bxp_trough"][3] - pb["bxp_trough"][1],
               "open": [r3(v / (XP_ROWS["trough"][3] - XP_ROWS["trough"][1])) for v in XP_OPEN],
               "fill": {"size": XP_FILL, "gain": r3(1 / grey), "tint": XP_TINT}},
    }
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    return files, F, parts


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the action bars' art in the Book's look (2.1.117), as ChatGPT painted it. Made by
-- Tools/make_book_bar.py from ChatGPT's paintings (docs/plans/design-overhaul.md): do not edit by hand, run the tool
-- again.
--   frame                   Media/Bar/frame.tga (its size: sheet), at half the painting's px
--     parts[name] = { x0, y0, x1, y1 }   bf_tl / tr / bl / br: a corner block whole (block px a side, its ends fading
--                           over the strip under it); bf_top / bottom / left / right: that side between its two blocks
--                           as painted (depth px deep: the rail, rail px, and the stone's shaded edge)
--     lap                   where a side's strip starts, px from the frame's corner
--     bf_itl / itr / ibl / ibr   an inner corner whole (named by the quadrant that is empty there): the rail's turn,
--                           iout px of the two rails from the outline's corner and depth px into the frame; ilap:
--                           where a side's strip stops before it
--     cuts.across / .down   a strip's cuts between its rivets, px from its start (its ends too); rivets: their middles
--     stone = { w, h }      Media/Bar/stone.tga: the frame's stone, one copy, laid turned over
--   parts                   Media/Bar/parts.tga (sheet): boxes[name] = { x0, y0, x1, y1 } -- bslot_empty / edge / lit
--                           / pressed / checked (a button's slot whole), bxp_trough / bxp_ticks (a trough's 7th
--                           and 8th number: its pointed ends' px, BH.LayThree)
--   slot                    opening, outer = { l, t, r, b }: the edge's opening and its brass's outer edge, shares
--                           of the slot's square from each side; px = the square's side in the file
--                           Media/Bar/swipe.tga: a cooldown's swipe over the slot's square, white on the face alone
--                           (the edge's opening in its shape, nothing on the brass)
--   xp                      tip = a pointed end's px, high = the trough's px; open = { l, t, r, b }: the trough's
--                           opening inside its brass, shares of the trough's HEIGHT from each side
--     fill                  Media/Bar/fill.tga (its size): the fill strip whole, a neutral grey the game colours.
--                           gain = one over its mean grey: a colour times it (no channel past 1) shows on the strip
--                           about as bright as the colour itself; tint = { r, g, b }: the colour under which the
--                           strip shows the concept's experience purple
--------------------------------------------------------------------------------
local _, ns = ...
ns.BarBookData = """


def preview(path):
    files, F, parts = build()
    tiles = list(F.items()) + list(parts.items())
    W = 1400
    rows, x, y, shelf = [], 8, 8, 0
    for name, (a,) in tiles:
        h, w = a.shape[:2]
        if x + w + 8 > W:
            x, y, shelf = 8, y + shelf + 8, 0
        rows.append((name, a, x, y))
        x += w + 8
        shelf = max(shelf, h)
    out = Image.new("RGBA", (W, y + shelf + 8), (96, 30, 96, 255))
    for name, a, x, y in rows:
        out.alpha_composite(Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8), "RGBA"), (x, y))
    out.save(path)
    print("wrote", path)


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
