"""
MelloUI's own controls in the Book's look (2.1.116; the user, 2026-12-06: "go trough the configurator and look at the
different sliders, checkboxes, dropdown menues buttons etc ... we need to adjust apropriatelly to create a unified look
everywhere", scope "Only the controlls", and of the sketches' takes "Go with your relcomendation"): the Book's own
control pieces turned into the texture the widget set (Core/Widgets.lua, KC.Book) draws them with while Oldschool's
painted look dresses a window of MelloUI's, and the numbers it lays them by (MelloUI_Oldschool/Media/ControlsBook.lua).
Plan: docs/plans/oldschool-controls-unified.md.

The pieces (read only): BuildData/output/map_cuts/out, cut by map_cuts/cut_map.py from the map's master sheet (ChatGPT's
pieces sheet in the Book's style: BuildData/output/ai_art/map_oldschool). The same pieces the map's Layers wear, toned
as the map's are (make_book_map.py's grade), so a control here and one in the Book are one art.

Two files, each a 32-bit TGA on a power-of-two canvas:
  Controls/controls.tga   every piece, stored at about twice the size it is drawn at 1.19 screen px a unit, its own
                          border pixels repeated 2 px round it:
      button_rest, button_lit   the brass plate (three slices across: its notched ends, its middle stretched)
      tick_off, tick_on         the tick box
      mark                      the tick alone (the dropdown list's picked entry)
      zoom                      the slider's iron frame with its - and + ends (three slices across)
      knob                      the brass knob
      field                     the iron field, both ends plain (three slices across; in nine: the dropdown's list)
      field_search              the same with the magnifier in its left end
      glow                      the row light (three slices across)
      track, thumb              the scroll bar's wooden track and brass thumb (three slices down)
      close                     the round red close
      chip                      the Book's chip, a closed dropdown's box (three slices across; the pick "A: the Book's
                                chip" of the sketch "Dropdowns and Link Chips"): not a map cut but the Book's own
                                finished art, MelloUI_Book/Media/Oldschool/flyout.tga's chip as BookGuild.lua lays it,
                                cut clean here (the user, 2026-12-06: "this button texture is not cut cleanly" -- the
                                Book's sheet keeps bits of its tan ground round the plate, a band under it and a smudge
                                at each end, which stood out on the configurator's dark stone): chip()
  Controls/stone.tga      the dark stone inside the dropdown's list (REPEAT both ways)

A three-slice piece's right (or lower) end fades in over its middle on the cut sheet: here the middle runs on under it,
so the stored picture is whole and the client cuts it by `cap` px at each end.

    python Tools/make_book_controls.py            write them
    python Tools/make_book_controls.py --check    exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np
from PIL import Image

from make_book_backpack import extend, lua, r3, resize, tga
from make_book_map import grade, tile
from paths import ADDON, OUTPUT

SRC = os.path.join(OUTPUT, "map_cuts", "out")
MEDIA = os.path.join(ADDON, "MelloUI_Oldschool", "Media")
OUT_DIR = os.path.join(MEDIA, "Controls")
DATA = os.path.join(MEDIA, "ControlsBook.lua")
ATLAS = (1024, 512)
PAD = 2
STONE = 512            # the stone tile's file size (px)
STONE_UNITS = 310      # one copy's size in UI units (the sheet's 369 px at 1.19 screen px a unit, as the sketch drew it)
# what each piece is stored at (a share of its sheet px): about twice its drawn size at 1.19 screen px a unit
STORE = {"button": 0.66, "tick": 0.8, "zoom": 0.8, "knob": 0.7, "field": 0.7, "glow": 0.8, "track": 0.6, "thumb": 0.6,
         "close": 1.0, "chip": 1.0}
# the round close in the frame's top right corner piece: its middle and radius (px of top_right.png)
CLOSE = (259, 53, 28)
# the Book's chip in its own finished picture (BookGuild.lua's L.CHIP and L.CHIP_CAP): its box, its cut ends
BOOK_FLY = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool", "flyout.tga")
CHIP, CHIP_CAP = (182, 98, 345, 142), 28
# its clean cut: the plate is what is this solid and joined to its middle, with the top rail above its flat top (the
# Book's own cut fades those rows) down to CHIP_RAIL
CHIP_SOLID, CHIP_RAIL = 250, 150
# pieces added after the sheet first shipped, in the order they came: packed after all the others, so every earlier
# box stays where it was (a client that still holds the old picture until its restart draws the old controls right)
LATE = ("chip",)
# the tick's own mark inside its box: this far in from the piece's edges (px), its gold kept by its lightness
MARK_IN, MARK_LUM = 18, (70, 130)
# the field as a panel (the dropdown's list): its corners this far in from its solid box (sheet px)
NINE = (37, 36)


def load(name):
    with Image.open(os.path.join(SRC, name + ".png")) as im:
        return grade(np.asarray(im.convert("RGBA")).astype(np.float32))


def over(dst, src, x, y):
    """src laid over dst at (x, y), clipped (straight alpha)"""
    h, w = src.shape[:2]
    H, W = dst.shape[:2]
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, W), min(y + h, H)
    if x1 <= x0 or y1 <= y0:
        return
    s, d = src[y0 - y:y1 - y, x0 - x:x1 - x], dst[y0:y1, x0:x1]
    sa, da = s[..., 3:4] / 255, d[..., 3:4] / 255
    oa = sa + da * (1 - sa)
    d[..., :3] = np.where(oa > 1e-6, (s[..., :3] * sa + d[..., :3] * da * (1 - sa)) / np.maximum(oa, 1e-6), 0)
    d[..., 3:4] = oa * 255


def joined(first, mid, last, mirror=False, even=False):
    """first + mid + last along the columns: the last one fades in over the middle running on under it. mirror: the
    first end is the last one turned round (the field without its magnifier). even: the middle is its first half and
    that half turned round (the slider's groove: the painting's own ends in a faded line and a piece of the knob's
    shadow, and the client stretches the middle), and what runs on under the last one is that one's own first solid
    column (the plain trough, no groove beginning again)"""
    n = last.shape[1]
    col = last[last.shape[0] // 2, :, 3]
    soft = int(np.argmax(col >= 0.95 * col.max()))
    if even:
        half = mid[:, :mid.shape[1] // 2]
        mid = np.concatenate([half, half[:, ::-1]], axis=1)
        run = np.repeat(last[:, soft:soft + 1], n, axis=1).copy()
    else:
        run = np.tile(mid, (1, n // mid.shape[1] + 2, 1))[:, :n].copy()
    # the middle only under the end's soft start, the two crossed there by the end's own rising alpha (premultiplied:
    # a piece that is a light, never opaque, joins without a step); past it the end alone, its notched corners clear
    if soft > 0:
        t = np.clip(col[:soft] / max(col[soft], 1e-3), 0, 1)[None, :, None]
        pm = lambda a: np.concatenate([a[..., :3] * a[..., 3:4] / 255, a[..., 3:4]], -1)
        mix = pm(run[:, :soft]) * (1 - t) + pm(last[:, :soft])   # (the end's alpha there is its own times t already)
        al = np.maximum(mix[..., 3:4], 1e-3)
        run[:, :soft, :3] = np.where(mix[..., 3:4] > 0.5, mix[..., :3] * 255 / al, 0)
        run[:, :soft, 3:4] = mix[..., 3:4]
    run[:, soft:] = last[:, soft:]
    if mirror:
        first = run[:, ::-1]
    return np.concatenate([first, mid, run], axis=1), first.shape[1], n


def across(prefix, mirror=False, even=False):
    return joined(load(prefix + "_left"), load(prefix + "_mid"), load(prefix + "_right"), mirror, even)


def down(prefix):
    t = lambda a: a.transpose(1, 0, 2)
    whole, a, b = joined(t(load(prefix + "_top")), t(load(prefix + "_mid")), t(load(prefix + "_bottom")))
    return t(whole), a, b


def solid(a):
    ys, xs = np.where(a[..., 3] > 128)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def close():
    cx, cy, r = CLOSE
    a = load("top_right")[cy - r:cy + r + 1, cx - r:cx + r + 1].copy()
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    d = np.hypot(xx - r, yy - r)
    a[..., 3] = np.clip(r - 0.5 - d, 0, 1) * 255      # (the disc alone: the corner piece round it left out)
    return a


def mark():
    a = load("tick_on")[MARK_IN:-MARK_IN, MARK_IN:-MARK_IN].copy()
    lum = a[..., :3] @ np.array([0.299, 0.587, 0.114], np.float32)
    lo, hi = MARK_LUM
    a[..., 3] = np.clip((lum - lo) / (hi - lo), 0, 1) * 255
    return a


def chip():
    """the Book's chip cut clean, and its two cut ends (px): only the plate itself, in a one-pixel soft edge of its own
    colours -- nothing of the sheet's ground round it (a tan band under the plate and a smudge at each end, at part
    alpha: unseen on the Book's parchment, bright on the configurator's dark stone)"""
    with Image.open(BOOK_FLY) as im:
        a = np.asarray(im.convert("RGBA").crop(CHIP)).astype(np.float32)
    h, w = a.shape[:2]
    hard = a[..., 3] >= CHIP_SOLID
    # the plate: the solid part joined to the middle (a smudge beside it is not)
    plate = np.zeros((h, w), bool)
    todo = [(h // 2, w // 2)]
    while todo:
        y, x = todo.pop()
        if 0 <= y < h and 0 <= x < w and hard[y, x] and not plate[y, x]:
            plate[y, x] = True
            todo += [(y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)]
    cols = np.where(plate.any(axis=0))[0]
    top = np.array([np.argmax(plate[:, x]) for x in cols])
    # the top rail's rows above its flat top
    for x in cols[top == top.min()]:
        y = top.min() - 1
        while y >= 0 and a[y, x, 3] >= CHIP_RAIL:
            plate[y, x] = True
            y -= 1
    # the plate's colours carried one pixel out, then a soft edge from its shape alone
    out = a.copy()
    out[~plate] = 0
    ring = np.zeros((h, w), bool)
    total, count = np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dy or dx:
                moved = np.zeros((h, w), bool)
                rgb = np.zeros((h, w, 3), np.float32)
                ys, xs = slice(max(dy, 0), h + min(dy, 0)), slice(max(dx, 0), w + min(dx, 0))
                yo, xo = slice(max(-dy, 0), h + min(-dy, 0)), slice(max(-dx, 0), w + min(-dx, 0))
                moved[ys, xs] = plate[yo, xo]
                rgb[ys, xs] = a[yo, xo, :3] * plate[yo, xo, None]
                ring |= moved
                total += rgb
                count += moved
    ring &= ~plate
    out[ring, :3] = total[ring] / count[ring, None]
    soft = np.pad(plate.astype(np.float32), 1)
    soft = sum(soft[1 + dy:1 + dy + h, 1 + dx:1 + dx + w] * k
               for dy, dx, k in ((0, 0, 4), (0, 1, 2), (0, -1, 2), (1, 0, 2), (-1, 0, 2), (1, 1, 1), (1, -1, 1),
                                 (-1, 1, 1), (-1, -1, 1))) / 16
    out[..., 3] = soft * 255
    ys, xs = np.where(out[..., 3] > 0)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    out = out[int(ys.min()):int(ys.max()) + 1, x0:x1]
    # (the Book's own cut ends, less what the clean cut took off each side)
    return out, CHIP_CAP - x0, CHIP_CAP - (w - x1)


def pieces():
    """name -> (array at its stored size, its solid box in it, the caps of a three-slice one, its nine's corners)"""
    out = {}

    def put(name, a, kind, caps=(0, 0), nine=None):
        k = STORE[kind]
        h, w = a.shape[:2]
        s = a if k == 1 else resize(a, max(1, round(w * k)), max(1, round(h * k)))
        box = solid(s)
        out[name] = (s, box, (caps[0] * k, caps[1] * k), nine and (nine[0] * k, nine[1] * k) or (0, 0))

    for state in ("rest", "lit"):
        a, l, r = across("button_" + state)
        put("button_" + state, a, "button", (l, r))
    put("tick_off", load("tick_off"), "tick")
    put("tick_on", load("tick_on"), "tick")
    put("mark", mark(), "tick")
    a, l, r = across("zoom", even=True)
    put("zoom", a, "zoom", (l, r))
    put("knob", load("knob"), "knob")
    a, l, r = across("field", mirror=True)
    put("field", a, "field", (l, r), NINE)
    a, l, r = across("field")
    put("field_search", a, "field", (l, r))
    a, l, r = across("glow")
    put("glow", a, "glow", (l, r))
    for name in ("track", "thumb"):
        a, t, b = down(name)
        put(name, a, name, (t, b))
    put("close", close(), "close")
    a, l, r = chip()
    put("chip", a, "chip", (l, r))
    return out


def pack(P):
    """shelves, tallest first, the LATE ones after them; each piece at its box's top left + PAD"""
    order = sorted((n for n in P if n not in LATE), key=lambda n: (-P[n][0].shape[0], n)) + [n for n in LATE if n in P]
    W, H = ATLAS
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


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the controls' art in the Book's look (2.1.116). Made by Tools/make_book_controls.py from the
-- Book's own cut pieces (docs/plans/oldschool-controls-unified.md): do not edit by hand, run the tool again.
--   file, size             Media/Controls/controls.tga and its px
--   stone, stoneUnits      Media/Controls/stone.tga (REPEAT both ways), one copy's size in UI units
--   pieces[name] = { x0, y0, x1, y1,   its box in the file (px)
--                    l, t, r, b,       its solid part in that box (px from the box's top left): what is laid on the
--                                      control's rect, the soft edge round it past it
--                    a, b,             a three-slice piece's ends (px: left and right, or top and bottom); 0: whole
--                    cx, cy }          as a panel in nine slices: its corners, from the solid part's edges (px)
-- Handed to the widget set (MelloUI.Widgets.BookControls), which draws them while Oldschool's painted look dresses a
-- window of MelloUI's.
--------------------------------------------------------------------------------
local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local W = MelloUI and MelloUI.Widgets
if not (W and W.BookControls) or (MelloUI.Oldschool and MelloUI.Oldschool.refused) then
	return
end
W.BookControls("""


def build():
    files = {}
    P = pieces()
    atlas, boxes = pack(P)
    files[os.path.join(OUT_DIR, "controls.tga")] = tga(atlas)
    stone, _ = tile("stone_tile", STONE, STONE)
    files[os.path.join(OUT_DIR, "stone.tga")] = tga(stone)
    data = {
        "file": "Interface\\\\AddOns\\\\MelloUI_Oldschool\\\\Media\\\\Controls\\\\controls",
        "stone": "Interface\\\\AddOns\\\\MelloUI_Oldschool\\\\Media\\\\Controls\\\\stone",
        "size": ATLAS,
        "stoneUnits": STONE_UNITS,
        "pieces": {n: (*boxes[n], *P[n][1], r3(P[n][2][0]), r3(P[n][2][1]), r3(P[n][3][0]), r3(P[n][3][1])) for n in P},
    }
    files[DATA] = (HEADER + lua(data) + ")\n").replace("\n", "\r\n").encode("utf-8")
    return files


def main():
    files = build()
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
