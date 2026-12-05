"""
The Oldschool minimap's Cartographer's chart (2.1.116; the user, 2026-12-05: "Remake the ingame Minimap to follow the
Theme ... ChatGPT has to make the Concept for it, in the same way the Book Feature is made"; picked D, "there has to be
a option for With Parchment and Without it, and make sure that all current and Future Services fit into it", "Yes,
parchment default", then "Yes, build it"): ChatGPT's empty pieces turned into the textures MelloUI_Oldschool's
MinimapKit lays round the square map and the numbers it lays them by (Media/MinimapChart.lua). Plan:
docs/plans/minimap-oldschool.md.

The masters (read only): MelloUI-BuildData/masters/minimap_chart/sources -- D's own chat's empty redraws (a .json
beside each): minimap_d_frame_parchment.png, minimap_d_frame_plain.png (the frame with and without its parchment
margin), minimap_d_rail_slot.png (the Services rail, one slot at rest / lit / pressed), minimap_d_buttons.png (the five
corner buttons, rest / lit / pressed).

Cut as the approved sketch laid them (the session's sketch_d.py; the build matches the sketch):
  - frame (p with parchment, s without): ONE texture each, cut by the client (SetTextureSliceMargins, Tiled): its four
    corners whole -- the left one with the name label's (banner's) left end, the right one with the label's right end
    and the time box -- one seamless repeat of each side (the label's plain middle and its tick row, the sides' ticks),
    the map's opening empty. The map's size comes from Edit Mode, so the label grows with the map and the ticks repeat
    at one density. Our one fix (art-rules): the parchment's lower tick row under the coordinates painted over with the
    clean parchment above it, between the opening's sides (the line of text needs the room; the sketch's).
  - buttons: the five round buttons (tracking, calendar, mail, zoom in, zoom out) x rest / lit / pressed, one atlas.
  - rail: the Services rail, one texture cut by the client (corners with their brackets whole, sides and face
    repeated): any width, one row or more.
  - slot: one Services slot at rest / lit / pressed, one atlas (the lit one's glow past its body).
  - preview: the chart for the Square Border picker's tile.
Drawn at PX_UNIT texture px a UI unit; the frames and the rail at K UI units a sheet px (one art scale: about 0.25
screen px a sheet px on the user's 2560 x 1440 screen, the sketch's), the buttons and the slots at their own (26 units
across their body, 28 screen px there). Every file a 32-bit TGA on a power-of-two canvas. Deterministic.

    python Tools/make_minimap_chart.py            write them (MelloUI_Oldschool/Media/Minimap/, Media/MinimapChart.lua)
    python Tools/make_minimap_chart.py --check    exit 1 unless every file is up to date
    python Tools/make_minimap_chart.py --sketch <folder>   also lay the chart from the built files there (a check)
"""
import io
import os
import sys

import numpy as np
from PIL import Image

from paths import ADDON, MASTERS
from make_book_tooltip import canvas, img, lua, r4, resize, resize_wrap, seamless_xy, tga

SRC = os.path.join(MASTERS, "minimap_chart", "sources")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Minimap")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "MinimapChart.lua")

PX_UNIT = 4.0          # texture px a UI unit
K = 0.236              # UI units a sheet px: the frames and the rail (their sides 17 units with parchment, the sketch's)
F = PX_UNIT * K        # texture px a sheet px (the frames, the rail)
PERIOD = 24            # the parchment's ticks, sheet px apart (both sides)
STRIP = 4 * PERIOD     # one repeat of a side, sheet px
SEAM = 6               # the px a repeat's end is blended into what came before its start
BODY = 26.0            # a corner button's / a slot's body, UI units (28 screen px on the user's screen)

# the frames (sheet px of the trimmed picture): the label's (banner's) plain middle runs from `cut_l` to `cut_r` (the
# corners keep everything outside it), its text area `label`, the time box, the coordinates' line (its middle, px up
# from the frame's foot) and the brass caps' middles (in from the side, down from the top / up from the foot)
FRAMES = {
    "p": {"file": "minimap_d_frame_parchment.png", "cut_l": 180, "cut_r": 745, "label": (150, 775), "label_y": 78,
          "time": (838, 1062), "time_y": 78, "line_y": 56, "cap_top": (26, 27), "cap_foot": (26, 35), "ink": True,
          "paint_over": True},
    "s": {"file": "minimap_d_frame_plain.png", "cut_l": 130, "cut_r": 780, "label": (113, 790), "label_y": 77,
          "time": (855, 1078), "time_y": 76, "line_y": 52, "cap_top": (27, 27), "cap_foot": (27, 32), "ink": False,
          "paint_over": False},
}
# the buttons' sheet: five columns (tracking, calendar, mail, zoom in, zoom out), rows rest / lit / pressed; each
# BUTTON_CUT sheet px round its middle, its body BUTTON_BODY across
BUTTON_KINDS = ("track", "clock", "mail", "zoomIn", "zoomOut")
BUTTON_CUT, BUTTON_BODY = 270, 250
# the rail and slot sheet: the rail's box, each slot's middle; a slot SLOT_CUT px round its middle, its body SLOT_BODY
RAIL_BOX = (44, 199, 1492, 453)
RAIL_CORNER = 80       # sheet px: the corner brackets whole
SLOT_MIDS = ((303, 701), (767, 701), (1239, 702))
SLOT_CUT, SLOT_BODY = 330, 311
SLOT_ICON = 0.72       # an icon's side over a slot's body (the sketch's: 20 of 28)
# the rail round the slots (UI units: the sketch's 8 / 5 / 2 screen px)
RAIL_PAD, RAIL_ROW_GAP, RAIL_DROP = 7.5, 4.7, 2.0


# ---------------------------------------------------------------- reading
def sheet(name):
    with Image.open(os.path.join(SRC, name)) as im:
        im.load()
        return np.array(im.convert("RGBA")).astype(np.float32)


def trimmed(name):
    a = sheet(name)
    ys, xs = np.where(a[..., 3] > 128)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()


def lum(a):
    return a[..., 0] * 0.3 + a[..., 1] * 0.6 + a[..., 2] * 0.1


def opening(a):
    """the map's opening inside the iron line: the plain dark grey (the sketch's)"""
    L = lum(a)
    sat = a[..., :3].max(axis=2) - a[..., :3].min(axis=2)
    grey = (a[..., 3] > 200) & (L > 30) & (L < 100) & (sat < 28)
    H, W = L.shape

    def run_from(seq):
        for i in range(len(seq) - 14):
            if seq[i:i + 14].all():
                return i
        raise ValueError("no opening")
    y = int(H * 0.2)
    left = run_from(grey[y, :])
    right = W - run_from(grey[y, ::-1])
    x = left + 25
    top = run_from(grey[:, x])
    bottom = H - run_from(grey[::-1, x])
    return left, top, right, bottom


# ---------------------------------------------------------------- repeats
def best_start(a, lo, hi, length, axis, phase=None):
    """the start of a repeat `length` long between lo and hi along `axis` whose end meets its start best (its columns
    / rows a repeat apart most alike); with `phase`, only starts a whole number of periods from it"""
    best, at = None, None
    for s in range(lo, hi - length):
        if phase is not None and (s - phase) % PERIOD not in (0, 1, PERIOD - 1):
            continue
        if axis == 1:
            d = np.abs(a[:, s - 1:s + 2] - a[:, s + length - 1:s + length + 2]).mean()
        else:
            d = np.abs(a[s - 1:s + 2] - a[s + length - 1:s + length + 2]).mean()
        if best is None or d < best:
            best, at = d, s
    return at


def repeat(a, s, length, axis):
    """a[s : s + length] along `axis`, its end blended into what came before its start (so it flows into its next
    copy): one seamless repeat, its ticks kept sharp (no half-roll crossfade)"""
    if axis == 1:
        out = a[:, s:s + length].copy()
        for i in range(SEAM):
            w = (i + 1) / (SEAM + 1)
            out[:, length - SEAM + i] = out[:, length - SEAM + i] * (1 - w) + a[:, s - SEAM + i] * w
        return out
    t = np.transpose(a, (1, 0, 2))
    return np.transpose(repeat(t, s, length, 1), (1, 0, 2)).copy()


# ---------------------------------------------------------------- a frame
def build_frame(key, spec, files, log):
    a = trimmed(spec["file"])
    H, W = a.shape[:2]
    l, t, r, b = opening(a)
    if spec["paint_over"]:
        # the lower tick row under the coordinates: the clean parchment above it, between the opening's sides
        a[H - 50:H - 25, l:r] = a[H - 82:H - 57, l:r]
    a[t:b, l:r] = 0   # the map shows there
    cl, cr = spec["cut_l"], spec["cut_r"]
    ml, mr, mt, mb = round(cl * F), round((W - cr) * F), round(t * F), round((H - b) * F)
    st = round(STRIP * F)
    # the top and the foot: one repeat each from the label's (strip's) plain middle, a whole number of ticks on from
    # the left corner's cut; the sides: one repeat each from their middle
    xt = best_start(a[:t], cl + PERIOD, cr - PERIOD, STRIP, 1, phase=cl)
    xb = best_start(a[b:], cl + PERIOD, cr - PERIOD, STRIP, 1, phase=cl)
    ys = best_start(a, t + 3 * PERIOD, b - 3 * PERIOD, STRIP, 0, phase=t)
    top = resize_wrap(repeat(a[:t], xt, STRIP, 1), st, mt)
    foot = resize_wrap(repeat(a[b:], xb, STRIP, 1), st, mb)
    left = resize_wrap(repeat(a[:, :cl], ys, STRIP, 0), ml, st, wrap_x=False, wrap_y=True)
    right = resize_wrap(repeat(a[:, cr:], ys, STRIP, 0), mr, st, wrap_x=False, wrap_y=True)
    out = np.zeros((mt + st + mb, ml + st + mr, 4), np.float32)
    out[:mt, :ml] = resize(a[:t, :cl], ml, mt)
    out[:mt, ml + st:] = resize(a[:t, cr:], mr, mt)
    out[mt + st:, :ml] = resize(a[b:, :cl], ml, mb)
    out[mt + st:, ml + st:] = resize(a[b:, cr:], mr, mb)
    out[:mt, ml:ml + st] = top
    out[mt + st:, ml:ml + st] = foot
    out[mt:mt + st, :ml] = left
    out[mt:mt + st, ml + st:] = right
    c, u, v = canvas(out)
    files[os.path.join(OUT_DIR, "chart_" + key + ".tga")] = tga(c)
    k = K   # sheet px -> UI units
    lx0, lx1 = spec["label"]
    tx0, tx1 = spec["time"]
    data = {
        "file": "chart_" + key, "w": out.shape[1], "h": out.shape[0], "u": r4(u), "v": r4(v),
        "margins": (ml, mt, mr, mb), "scale": r4(1 / PX_UNIT),
        # the opening's edges in from the frame's (UI units): the map lies there
        "open": (r4(l * k), r4(t * k), r4((W - r) * k), r4((H - b) * k)),
        # the least the frame can be (its corners): wider and taller only
        "least": (r4((cl + W - cr) * k), r4((t + H - b) * k)),
        "label": {"l": r4(lx0 * k), "r": r4((W - lx1) * k), "y": r4(spec["label_y"] * k)},
        "time": {"x": r4((W - (tx0 + tx1) / 2) * k), "y": r4(spec["time_y"] * k), "w": r4((tx1 - tx0) * k)},
        "line": {"y": r4(spec["line_y"] * k), "l": r4(l * k), "r": r4((W - r) * k)},
        "caps": {"top": (r4(spec["cap_top"][0] * k), r4(spec["cap_top"][1] * k)),
                 "foot": (r4(spec["cap_foot"][0] * k), r4(spec["cap_foot"][1] * k))},
        "ink": spec["ink"],
    }
    log.append("%s frame: %dx%d px (canvas %dx%d), margins %s, opening %s units, least %s units" % (
        key, out.shape[1], out.shape[0], c.shape[1], c.shape[0], (ml, mt, mr, mb), data["open"], data["least"]))
    return data, out


# ---------------------------------------------------------------- the atlases
def cut_square(a, mx, my, side):
    h = side // 2
    return a[my - h:my - h + side, mx - h:mx - h + side].copy()


def runs(v):
    out, s = [], None
    for i, on in enumerate(v):
        if on and s is None:
            s = i
        if not on and s is not None:
            out.append((s, i))
            s = None
    if s is not None:
        out.append((s, len(v)))
    return [x for x in out if x[1] - x[0] > 8]


def build_buttons(files, log):
    a = sheet("minimap_d_buttons.png")
    al = a[..., 3] > 60
    rows = runs(al.any(axis=1))
    assert len(rows) == 3, rows
    cell = round(BUTTON_CUT * BODY * PX_UNIT / BUTTON_BODY)
    W, H = 1024, 512
    out = np.zeros((H, W, 4), np.float32)
    for ri, (y0, y1) in enumerate(rows):
        cols = runs(al[y0:y1].any(axis=0))
        assert len(cols) == 5, cols
        for ci, (x0, x1) in enumerate(cols):
            sub = al[y0:y1, x0:x1]
            yy = np.where(sub.any(axis=1))[0]
            my = y0 + (yy.min() + yy.max() + 1) // 2
            mx = (x0 + x1) // 2
            out[ri * cell:(ri + 1) * cell, ci * cell:(ci + 1) * cell] = resize(cut_square(a, mx, my, BUTTON_CUT), cell, cell)
    files[os.path.join(OUT_DIR, "chart_buttons.tga")] = tga(out)
    log.append("buttons: %d px cells in %dx%d" % (cell, W, H))
    return {"file": "chart_buttons", "w": W, "h": H, "cell": cell, "kinds": list(BUTTON_KINDS),
            "size": r4(BODY * BUTTON_CUT / BUTTON_BODY), "body": BODY}


def build_slot(files, log):
    a = sheet("minimap_d_rail_slot.png")
    cell = round(SLOT_CUT * BODY * PX_UNIT / SLOT_BODY)
    W, H = 512, 128
    out = np.zeros((H, W, 4), np.float32)
    for i, (mx, my) in enumerate(SLOT_MIDS):
        out[:cell, i * cell:(i + 1) * cell] = resize(cut_square(a, mx, my, SLOT_CUT), cell, cell)
    files[os.path.join(OUT_DIR, "chart_slot.tga")] = tga(out)
    log.append("slot: %d px cells in %dx%d" % (cell, W, H))
    return {"file": "chart_slot", "w": W, "h": H, "cell": cell, "size": r4(BODY * SLOT_CUT / SLOT_BODY), "body": BODY,
            "icon": SLOT_ICON}


def build_rail(files, log):
    s = sheet("minimap_d_rail_slot.png")
    x0, y0, x1, y1 = RAIL_BOX
    a = s[y0:y1, x0:x1].copy()
    H, W = a.shape[:2]
    c = RAIL_CORNER
    m = round(c * F)
    st = round(STRIP * F)
    sh = round(48 * F)   # (the sides' plain run is short: 254 - 2 x 80 px)
    xs = best_start(a[:c], c + 20, W - c - 20, STRIP, 1)
    xf = best_start(a[H - c:], c + 20, W - c - 20, STRIP, 1)
    ys = best_start(a, c + 2, H - c - 2, 48, 0)
    out = np.zeros((2 * m + sh, 2 * m + st, 4), np.float32)
    out[:m, :m] = resize(a[:c, :c], m, m)
    out[:m, m + st:] = resize(a[:c, W - c:], m, m)
    out[m + sh:, :m] = resize(a[H - c:, :c], m, m)
    out[m + sh:, m + st:] = resize(a[H - c:, W - c:], m, m)
    out[:m, m:m + st] = resize_wrap(repeat(a[:c], xs, STRIP, 1), st, m)
    out[m + sh:, m:m + st] = resize_wrap(repeat(a[H - c:], xf, STRIP, 1), st, m)
    out[m:m + sh, :m] = resize_wrap(repeat(a[:, :c], ys, 48, 0), m, sh, wrap_x=False, wrap_y=True)
    out[m:m + sh, m + st:] = resize_wrap(repeat(a[:, W - c:], ys, 48, 0), m, sh, wrap_x=False, wrap_y=True)
    # the face: one tile from its plain middle, seamless both ways
    face = seamless_xy(a[c:H - c, W // 2 - 47:W // 2 + 47].copy())
    face[..., 3] = 255
    out[m:m + sh, m:m + st] = resize_wrap(face, st, sh, wrap_x=True, wrap_y=True)
    cv, u, v = canvas(out)
    files[os.path.join(OUT_DIR, "chart_rail.tga")] = tga(cv)
    log.append("rail: %dx%d px, corners %d px (%.2f units)" % (out.shape[1], out.shape[0], m, m / PX_UNIT))
    return {"file": "chart_rail", "w": out.shape[1], "h": out.shape[0], "u": r4(u), "v": r4(v),
            "margins": (m, m, m, m), "scale": r4(1 / PX_UNIT), "pad": RAIL_PAD, "rowGap": RAIL_ROW_GAP,
            "drop": RAIL_DROP}, out


# ---------------------------------------------------------------- the client's Tiled cut, roughly (a check)
def lay_slice(dst, tex_a, w_px, h_px, margins, k, x, y):
    """`tex_a` cut as the client's Tiled slicing does (corners whole, sides and middle repeated from their start), at
    `k` screen px a texture px, onto `dst` (a PIL image) at x, y"""
    th, tw = tex_a.shape[:2]
    ml, mt, mr, mb = margins
    cols = [(0, ml, False), (ml, tw - mr, True), (tw - mr, tw, False)]
    rws = [(0, mt, False), (mt, th - mb, True), (th - mb, th, False)]
    fw, fh = round((ml + mr) * k), round((mt + mb) * k)
    yy = y
    for ry0, ry1, rt in rws:
        hh = (h_px - fh) if rt else round((ry1 - ry0) * k)
        xx = x
        for cx0, cx1, ct in cols:
            ww = (w_px - fw) if ct else round((cx1 - cx0) * k)
            p = tex_a[ry0:ry1, cx0:cx1]
            if ww > 0 and hh > 0 and p.size:
                ps = resize(p, max(1, round(p.shape[1] * k)), max(1, round(p.shape[0] * k)))
                reps = (int(np.ceil(hh / ps.shape[0])) + 1, int(np.ceil(ww / ps.shape[1])) + 1, 1)
                dst.alpha_composite(img(np.tile(ps, reps)[:hh, :ww]), (int(round(xx)), int(round(yy))))
            xx += ww
        yy += hh


def preview(frame_tex, data, files):
    """the Square Border picker's tile: the chart round a square map 150 units wide, at 128 px (its opening empty: the
    tile's stone shows there)"""
    o = data["open"]
    w = 150 + o[0] + o[2]
    h = 150 + o[1] + o[3]
    side = max(w, h)
    k = 128 / side / PX_UNIT * PX_UNIT
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    lay_slice(im, frame_tex, round(w * 128 / side), round(h * 128 / side), data["margins"], 128 / side / PX_UNIT,
              round((side - w) / 2 * 128 / side), round((side - h) / 2 * 128 / side))
    files[os.path.join(OUT_DIR, "chart_preview.tga")] = tga(np.asarray(im).astype(np.float32))
    return {"file": "chart_preview"}


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the minimap's Cartographer's chart: its numbers (2.1.116). Made by Tools/make_minimap_chart.py
-- from ChatGPT's empty pieces (docs/plans/minimap-oldschool.md): do not edit by hand, run the tool again.
--   p (Parchment on), s (off): the frame, ONE texture each (Media/Minimap/chart_<look>.tga), cut by the client
--     (SetTextureSliceMargins, Tiled): w, h the piece (px), u, v its share of the file, scale its own (UI units a px),
--     margins (left, top, right, bottom px). In UI units from the frame's edges: open (the map's opening: left, top,
--     right, bottom), least (the smallest frame: its corners), label (the name's text area: l, r in from the sides, y
--     its middle down from the top), time (the time box's middle: x in from the right, y down from the top; w its
--     width), line (the coordinates' line: y its middle up from the foot; l, r in from the sides), caps (the brass
--     caps' middles, where the corner buttons sit: top x, y; foot x, y up from the foot); ink: its text in dark ink
--   buttons: the corner buttons (tracking, calendar, mail, zoom in, zoom out) in a cell px grid, rows rest / lit /
--     pressed; size the cell, body the button's body (UI units)
--   rail: the Services rail (cut as the frames); pad its slots in from its edges, rowGap between two rows, drop under
--     the frame (UI units)
--   slot: one Services slot, cells rest / lit / pressed; size the cell, body its body (UI units), icon an icon's side
--     over the body
--   preview: the Square Border picker's tile
--------------------------------------------------------------------------------
local _, ns = ...
ns.MinimapChartData = """


def build():
    files, log, data = {}, [], {}
    texes = {}
    for key, spec in FRAMES.items():
        data[key], texes[key] = build_frame(key, spec, files, log)
    data["buttons"] = build_buttons(files, log)
    data["slot"] = build_slot(files, log)
    data["rail"], texes["rail"] = build_rail(files, log)
    data["preview"] = preview(texes["p"], data["p"], files)
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    return files, log, data, texes


def sketch(folder, data, texes, files):
    """the chart from the built files at the user's size (map 268 x 198 units, 1.07 screen px a unit), with and
    without parchment, seven and twelve slots, on mid grey: a look beside the approved sketch"""
    os.makedirs(folder, exist_ok=True)
    U = 1.07
    bt = np.array(Image.open(io.BytesIO(files[os.path.join(OUT_DIR, "chart_buttons.tga")])).convert("RGBA")).astype(np.float32)
    sl = np.array(Image.open(io.BytesIO(files[os.path.join(OUT_DIR, "chart_slot.tga")])).convert("RGBA")).astype(np.float32)
    B, S = data["buttons"], data["slot"]
    for key, n in (("p", 7), ("s", 7), ("p", 12)):
        d = data[key]
        o = d["open"]
        mw, mh = 268, 198
        fw, fh = mw + o[0] + o[2], mh + o[1] + o[3]
        rail = data["rail"]
        rows = -(-n // 9)
        per = -(-n // rows)
        rh = rows * S["body"] + (rows - 1) * rail["rowGap"] + 2 * rail["pad"]
        W, H = round((fw + 40) * U), round((fh + rh + 40) * U)
        im = Image.new("RGBA", (W, H), (90, 90, 90, 255))
        X, Y = 20 * U, 20 * U
        mp = Image.new("RGBA", (round(mw * U), round(mh * U)), (60, 92, 60, 255))
        im.alpha_composite(mp, (round(X + o[0] * U), round(Y + o[1] * U)))
        lay_slice(im, texes[key], round(fw * U), round(fh * U), d["margins"], d["scale"] * U, round(X), round(Y))
        ry = Y + (fh + rail["drop"]) * U
        lay_slice(im, texes["rail"], round(fw * U), round(rh * U), rail["margins"], rail["scale"] * U, round(X), round(ry))
        cs = round(S["size"] * U)
        for i in range(n):
            r_, kk = divmod(i, per)
            in_row = min(per, n - r_ * per)
            span = fw - 2 * rail["pad"]
            gx = (span - in_row * S["body"]) / max(1, in_row - 1) if in_row > 1 else 0
            sx = X + (rail["pad"] + kk * (S["body"] + gx) - (S["size"] - S["body"]) / 2) * U
            sy = ry + (rail["pad"] + r_ * (S["body"] + rail["rowGap"]) - (S["size"] - S["body"]) / 2) * U
            state = 1 if i == 2 else (2 if i == 4 else 0)
            cell = sl[:S["cell"], state * S["cell"]:(state + 1) * S["cell"]]
            im.alpha_composite(img(resize(cell, cs, cs)), (round(sx), round(sy)))
        bs = round(B["size"] * U)
        caps = d["caps"]
        spots = [(caps["top"][0], caps["top"][1]), (fw - caps["top"][0], caps["top"][1]),
                 (caps["foot"][0], fh - caps["foot"][1]), (fw - caps["foot"][0], fh - caps["foot"][1])]
        for ci, (sx, sy) in zip((0, 1, 2, 4), spots):
            cell = bt[:B["cell"], ci * B["cell"]:(ci + 1) * B["cell"]]
            im.alpha_composite(img(resize(cell, bs, bs)), (round(X + sx * U - bs / 2), round(Y + sy * U - bs / 2)))
        sx, sy = spots[3]
        cell = bt[:B["cell"], 3 * B["cell"]:4 * B["cell"]]
        im.alpha_composite(img(resize(cell, bs, bs)), (round(X + sx * U - bs / 2), round(Y + (sy - B["body"] - 2) * U - bs / 2)))
        im.save(os.path.join(folder, "check_%s_%d.png" % (key, n)))


def main():
    args = sys.argv[1:]
    check = "--check" in args
    sketch_dir = None
    if "--sketch" in args:
        i = args.index("--sketch")
        sketch_dir = args[i + 1] if i + 1 < len(args) else None
    bad = [a for a in args if a not in ("--check", "--sketch", sketch_dir)]
    if bad or ("--sketch" in args and not sketch_dir):
        print("unknown argument: %s (nothing written)\n" % " ".join(bad or ["--sketch"]))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    files, log, data, texes = build()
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
    if sketch_dir:
        sketch(sketch_dir, data, texes, files)
    print("\n".join(log))
    print("%d files written" % len(stale) if stale else "nothing changed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
