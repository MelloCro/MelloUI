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
      iron_<state>, cloth_<state>, chip_<state>     (2.1.117, the Design Standard: docs/DESIGN-STANDARD.md 2.4, 4.5,
      tick_off_<state>, tick_on_<state>             4.7 and 4.8, "Tints for the existing dark control art") the same
      knob_<state>, thumb_<state>, close_<state>    pieces in the standard's states -- rest, hover, selected, pressed,
      field_<state>, zoom_<state>, glass            disabled -- after the review of them (4.8): a piece's painted rim
      track_light, track_dark                       drawn in the outer two units of its shape (thinned(): the shape and
      focus_plate, focus_chip, focus_round_<size>   its notches as they were), the rim's own light and dark laid on the
                                                    state's three metals and the face's on its three tones, none past
                                                    them (ramp()), every colour read from the document. A plate is
                                                    laid in nine slices at one density (its `u`), so its rim is two
                                                    units at every size. The crimson plate is the brass plate with a
                                                    cloth face (cloth()); the plain track has no ball ends (trough());
                                                    the magnifier stands alone (glass()); a focus line is its piece's
                                                    own outline, white, one unit wide and one clear of it (outline())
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
from scipy import ndimage

import make_design_standard as design
from make_book_backpack import extend, lua, premul, r3, resize, tga, unpremul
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
# (2.1.117) the Design Standard's states, after them: a control's five, a tick box's, a knob's, a thumb's and a close's
# four, an input's three, the slider frame's two. Packed tallest first among themselves (the sheet has no room for
# shelves of mixed heights). Once 2.1.117 has shipped their boxes stand too: a piece added after that goes into a
# group of its own behind them
STATES = ("rest", "hover", "selected", "pressed", "disabled")
FOUR = ("rest", "hover", "pressed", "disabled")
STATED = tuple("tick_%s_%s" % (v, st) for st in FOUR for v in ("off", "on"))
STATED += ("field_rest", "field_hover", "field_disabled", "zoom_rest", "zoom_disabled", "glass")
STATED += tuple("iron_" + st for st in STATES) + tuple("cloth_" + st for st in STATES)
STATED += tuple("thumb_" + st for st in FOUR) + ("thumb_disabled_light",) + tuple("knob_" + st for st in FOUR)
STATED += tuple("chip_" + st for st in STATES) + ("track_light", "track_dark") + tuple("close_" + st for st in FOUR)
STATED += ("focus_plate", "focus_chip", "focus_round_26", "focus_round_20")
# the document's own names of the states (4.7's crimson table and 4.8's, 4.5's thumbs)
ROW = {"rest": "Rest", "hover": "Hover", "selected": "Selected", "pressed": "Pressed", "disabled": "Disabled"}
THUMB_ROW = {"rest": "Resting thumb", "hover": "Hovered thumb", "pressed": "Dragged thumb",
             "disabled": "Disabled thumb"}
# a piece's painted rim: how deep it runs in the source (px from the shape's edge, the outline and the inner shadow
# with it: measured, the brass share by depth), and the height in UI units its solid part is drawn at -- the standard's
# control heights (4.7) -- which says how many px two units are. RIM: the rim's units (4.8: "2 px total").
RIM = 2
PAINTED = {"plate": 16.0, "field": 14.0, "zoom": 12.5, "tick": 11.0, "chip": 7.6}
UNITS = {"plate": 26, "field": 26, "zoom": 18, "tick": 16, "chip": 24, "close": 26}
# the face behind the thinned rim is stretched over this many px (more than the rim gave up, less than what is left
# to the shape's middle; the field's ends short of where a magnifier once stood)
TAPER = {"plate": 18.0, "field": 10.0, "zoom": 10.0, "tick": 8.0, "chip": 8.0}
# the round close: its brass ring this deep (px), its cross (by its gold) no nearer the edge than this
CLOSE_RING, CLOSE_CROSS = 4.6, 9.5
# the crimson cloth: the soft shade along the rim falls to this of the cloth's colour (section 3's crimson surfaces:
# the darkest spot behind text of each is that share of its base), over this many units; the nap's and the weave's
# light in levels (section 3: "Fabric grain: subtle, approximately +-2-3 RGB levels")
CLOTH_SHADE, CLOTH_NAP, CLOTH_WEAVE = 0.82, 1.6, 1.2
# a face's soft shade along its rim: this many units wide; an iron face keeps this share of its painted grain, what
# is wider than FACE_FLAT units (its shading, its blotches, the seam of its cut pieces) left out
FACE_SOFT, FACE_GRAIN, FACE_FLAT = 4.0, 0.7, 1.8
# a recess the document gives one colour (a tick box's, a disabled input's): its grain within this share of it
GRAIN = 0.12
LUMA = np.array([0.299, 0.587, 0.114], np.float32)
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


# ------------------------------------------------------------------------------------------- the standard's states
def standard():
    """the states' colours from docs/DESIGN-STANDARD.md: cloth[state] = (face, rim), scroll[part] = (on parchment, on
    a dark material), ruled[table][row] = the row's colours (4.8, what the review of the controls ruled)"""
    d = design.parse(design.read_doc())
    return ({n: (c, r) for n, c, r in d["cloth"]}, {n: (light, dark) for n, light, dark in d["scroll"]},
            {title: dict(rows) for title, _, rows in d["ruled"]})


def rgb_of(hx):
    return np.array([int(hx[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def hex_of(rgb):
    return "%02X%02X%02X" % tuple(int(round(float(np.clip(v, 0, 255)))) for v in rgb)


def blur(field, radius):
    """a Gaussian blur of a plain field, its edges held"""
    return ndimage.gaussian_filter(field.astype(np.float32), radius, mode="nearest")


def rim_mask(a):
    """0..1 a pixel: the brass (warm, saturated and lit) against the dark face and the piece's own dark outline"""
    rgb = a[..., :3] / 255
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    warm = (rgb[..., 0] >= rgb[..., 1]) & (rgb[..., 1] >= rgb[..., 2])
    return np.clip((sat - 0.22) / 0.16, 0, 1) * np.clip((mx - 0.10) / 0.08, 0, 1) * warm


def tone(rgb, w, target):
    """rgb with its mean under the weights w brought onto target, a channel at a time: darker by a factor, lighter
    along a curve that leaves black and white where they are (a factor would burn the highlights flat)"""
    out = np.empty_like(rgb)
    total = max(float(w.sum()), 1e-3)
    for c in range(3):
        ch = np.clip(rgb[..., c], 0, 255)
        mean = float((ch * w).sum()) / total
        if target[c] <= mean:
            out[..., c] = ch * (target[c] / max(mean, 1e-3))
            continue
        lo, hi = 0.02, 1.0
        for _ in range(30):
            g = (lo + hi) / 2
            if float((255 * (ch / 255) ** g * w).sum()) / total > target[c]:
                lo = g
            else:
                hi = g
        out[..., c] = 255 * (ch / 255) ** ((lo + hi) / 2)
    return out


def toned(a, target):
    """a piece of one metal (a knob, a thumb, the tick): its mean on target"""
    out = a.copy()
    out[..., :3] = tone(a[..., :3], a[..., 3] / 255, rgb_of(target))
    return out


def depth(a):
    """how deep each pixel lies in the piece's shape (px from its edge, 0 outside it), and the way inward there"""
    mask = a[..., 3] > 128
    d = ndimage.distance_transform_edt(np.pad(mask, 1))[1:-1, 1:-1].astype(np.float32)
    d = np.where(mask, d - 0.5, 0).astype(np.float32)
    gy, gx = np.gradient(blur(d, 1.2))
    n = np.maximum(np.hypot(gx, gy), 1e-3)
    return d, gy / n, gx / n


def thinned(a, painted, rim, taper):
    """the piece with its painted rim -- the outer `painted` px of its shape -- drawn in the outer `rim`: every pixel
    takes its colour from further in along the way inward, the face behind the rim stretched over `taper` px to fill
    what the rim gave up. The shape itself (its alpha, its notched corners) stays as it was. -> the piece, the depth"""
    d, ny, nx = depth(a)
    if rim >= painted:
        return a.copy(), d
    s = np.where(d <= rim, d * (painted / rim - 1), (painted - rim) * np.clip(1 - (d - rim) / taper, 0, 1))
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)
    out = a.copy()
    for c in range(3):
        out[..., c] = ndimage.map_coordinates(a[..., c], [yy + ny * s, xx + nx * s], order=1, mode="nearest")
    return out, d


def ramp(lum, sel, stops, lo, hi):
    """the light of every pixel as a colour: its `lo`, middle and `hi` share among the pixels `sel` on the three stops
    (hex), held there past both ends -- so the painting keeps its own light and dark, and none of it leaves the range"""
    p = np.percentile(lum[sel], (lo, 50, hi)).astype(np.float64)
    cols = np.array([rgb_of(s) for s in stops], np.float64)
    # (never more contrast than the painting has: a flat face is not stretched over the whole range, which would
    # draw the seam of two cut pieces and every faint crack)
    light = cols @ LUMA.astype(np.float64)
    p[0] = min(p[0], p[1] - max(light[1] - light[0], 0.5))
    p[2] = max(p[2], p[1] + max(light[2] - light[1], 0.5))
    return np.stack([np.interp(lum, p, cols[:, c]) for c in range(3)], -1).astype(np.float32)


def shaded(lum, w, colour, lo, hi):
    """one colour under the painting's own shading: every pixel's light against the middle of the pixels `w`, held
    within lo .. hi of the colour"""
    mid = max(float((lum * w).sum()) / max(float(w.sum()), 1e-3), 1)
    return rgb_of(colour)[None, None, :] * np.clip(lum / mid, lo, hi)[..., None]


def near(hx, share=GRAIN):
    """a colour the document gives alone, as three stops: its grain within `share` of it"""
    c = rgb_of(hx)
    return hex_of(c * (1 - share)), hx, hex_of(c * (1 + share))


def metal_like(rest, rim, top=None):
    """a metal the document names by its rim alone (the input's pewter, its brass under the pointer): that rim in its
    own hue as dark and as light as the resting row's shadow and highlight stand to its rim; top: the highlight the
    document gives it"""
    c = rgb_of(rim)
    base = max(float(rgb_of(rest[1]) @ LUMA), 1)
    return (hex_of(c * float(rgb_of(rest[0]) @ LUMA) / base), rim,
            top or hex_of(c * float(rgb_of(rest[2]) @ LUMA) / base))


def rim_px(a, kind):
    """two units of the piece in its own px: its solid part's height is UNITS[kind] units"""
    _, y0, _, y1 = solid(a)
    return RIM * (y1 - y0) / UNITS[kind]


def stated(a, kind, metal, face, pressed=False, cloth=None):
    """the piece in a state: its rim thinned to two units and its light laid on the three metals `metal` (shadow, rim,
    highlight), its face's on the three tones `face` (darkest, face, lightest) -- or, cloth = the cloth's colour, a
    cloth face. pressed: the rim is lit from below (its light mirrored top to bottom). -> the piece, the depth"""
    rn = rim_px(a, kind)
    t, d = thinned(a, PAINTED[kind], rn, TAPER[kind])
    inside = a[..., 3] > 128
    m = np.where(inside, np.clip(rn + 0.5 - d, 0, 1), 1)[..., None]
    lum = t[..., :3] @ LUMA
    rl = lum
    if pressed:
        _, y0, _, y1 = solid(a)
        rl = lum.copy()
        rl[y0:y1] = lum[y0:y1][::-1]
    out = t.copy()
    rim = ramp(rl, inside & (d <= rn), metal, 5, 95)
    unit = (solid(a)[3] - solid(a)[1]) / UNITS[kind]
    if cloth:
        body = cloth_face(a.shape[:2], d, rn, unit, cloth)
    else:
        body = iron_face(lum, d, rn, unit, face)
    out[..., :3] = rim * m + body * (1 - m)
    return out, d


def soft(d, rn, unit):
    """0 at the rim .. 1 where its soft shade on the face ends (FACE_SOFT units in)"""
    t = np.clip((d - rn) / (FACE_SOFT * unit), 0, 1)
    return t * t * (3 - 2 * t)


def iron_face(lum, d, rn, unit, stops):
    """a dark face behind a label on its three tones (darkest, face, lightest): the painting's own fine grain alone,
    a share of it (4.8: "reduce the intensity of cracks and grain", "preserve the material") -- its shading and the
    seam of its cut pieces left out -- under a soft shade along the rim down to the darkest tone; none of it past
    the tones"""
    cols = np.array([rgb_of(s) for s in stops], np.float64)
    light = cols @ LUMA.astype(np.float64)
    down, up = max(light[1] - light[0], 0.5), max(light[2] - light[1], 0.5)
    v = FACE_GRAIN * (lum - blur(lum, FACE_FLAT * unit)) - down * (1 - soft(d, rn, unit))
    return np.stack([np.interp(v, (-down, 0, up), cols[:, c]) for c in range(3)], -1).astype(np.float32)


def cloth_face(shape, d, rn, unit, colour):
    """a cloth face (4.7: generated, "fine nap and soft inner shading", no fold and no bright stripe): the colour
    itself, a soft shade along the rim, an even fine nap over a wider weave"""
    rng = np.random.default_rng(1171)
    nap, weave = blur(rng.standard_normal(shape), 0.8), blur(rng.standard_normal(shape), 3)
    shade = CLOTH_SHADE + (1 - CLOTH_SHADE) * soft(d, rn, unit)
    grain = CLOTH_NAP * nap / max(float(nap.std()), 1e-3) + CLOTH_WEAVE * weave / max(float(weave.std()), 1e-3)
    return np.clip(rgb_of(colour)[None, None, :] * shade[..., None] + grain[..., None], 0, 255)


def slider(a, metal, trough=None, sign=None):
    """the slider's frame in a state: its rim thinned and on `metal`; trough + sign: its inside too -- the dark trough
    on `trough`, the minus, the plus and the groove (what is light in it) on `sign` (a disabled slider)"""
    rn = rim_px(a, "zoom")
    t, d = thinned(a, PAINTED["zoom"], rn, TAPER["zoom"])
    inside = a[..., 3] > 128
    m = np.where(inside, np.clip(rn + 0.5 - d, 0, 1), 1)[..., None]
    lum = t[..., :3] @ LUMA
    body = t[..., :3]
    if trough:
        lit = np.clip((lum - 40) / 70, 0, 1)[..., None]
        body = rgb_of(trough) * (1 - lit) + rgb_of(sign) * lit * np.clip(lum / 150, 0.75, 1.15)[..., None]
    out = t.copy()
    out[..., :3] = ramp(lum, inside & (d <= rn), metal, 5, 95) * m + body * (1 - m)
    return out


def glass():
    """the search line's magnifier alone (the field's left end holds it painted in): what is lighter than the recess
    there, cut to its own box"""
    a = load("field_left")
    d, _, _ = depth(a)
    lum = a[..., :3] @ LUMA
    a = a.copy()
    a[..., 3] = np.clip((lum - 45) / 35, 0, 1) * (d > PAINTED["field"] + 2) * 255
    ys, xs = np.where(a[..., 3] > 40)
    return a[int(ys.min()) - 1:int(ys.max()) + 2, int(xs.min()) - 1:int(xs.max()) + 2]


def closed(a, face, metal, cross):
    """the round close in a state: its brass ring on `metal`, its face in `face` and its cross in `cross`, each under
    the painting's own shading"""
    d, _, _ = depth(a)
    inside = a[..., 3] > 128
    rgb = a[..., :3]
    lum = rgb @ LUMA
    ring = np.where(inside, np.clip(CLOSE_RING + 0.5 - d, 0, 1), 1)
    x = np.clip((rgb[..., 1] / np.maximum(rgb[..., 0], 1) - 0.5) / 0.2, 0, 1) * np.clip((lum - 70) / 40, 0, 1)
    x = x * (d > CLOSE_CROSS)
    disc = np.where(inside, 1 - ring, 0) * (1 - x)
    al = a[..., 3] / 255
    out = a.copy()
    body = ramp(lum, inside & (d <= CLOSE_RING), metal, 5, 95) * ring[..., None]
    body += shaded(lum, disc * al, face, 0.6, 1.3) * disc[..., None]
    body += shaded(lum, x * al, cross, 0.8, 1.08) * x[..., None]
    out[..., :3] = np.clip(body, 0, 255)
    return out


def outline(a, unit):
    """a piece's focus line (4.8: it follows the control's outline, one unit wide, one unit clear, no glow): white, to
    be coloured where it is drawn. unit: the piece's px a UI unit. -> the line, how far it stands past the piece (px)"""
    grow = int(np.ceil(2 * unit)) + 2
    mask = np.pad(a[..., 3] > 128, grow)
    out = ndimage.distance_transform_edt(~mask) - 0.5
    line = np.clip(out - unit + 0.5, 0, 1) * np.clip(2 * unit - out + 0.5, 0, 1)
    o = np.zeros(mask.shape + (4,), np.float32)
    o[..., :3] = 255
    o[..., 3] = line * 255
    return o, grow


def short(a, l, r, keep):
    """a piece cut in three with its middle cut down to its `keep` middle px (a middle that is one line or one plain
    dark: the client stretches it, and the sheet has no room for what it does not need)"""
    mid = a[:, l:a.shape[1] - r]
    if mid.shape[1] <= keep:
        return a
    x = (mid.shape[1] - keep) // 2
    return np.concatenate([a[:, :l], mid[:, x:x + keep], a[:, a.shape[1] - r:]], axis=1)


def calm(a, w, h):
    """a resampled to w x h without overshoot (resize()'s Lanczos rings beside a light rim: the face next to it comes
    out darker than its darkest tone, the rim lighter than its highlight)"""
    p = premul(a)
    chans = [np.asarray(Image.fromarray(p[..., c]).resize((w, h), Image.HAMMING)) for c in range(4)]
    return unpremul(np.clip(np.stack(chans, -1), 0, 255))


def notch(a):
    """how far a notched piece's corners are cut (px, the larger of across and down)"""
    x0, y0, x1, y1 = solid(a)
    al = a[..., 3] > 128
    return max(int(np.argmax(al[y0 + 1, x0:x1])), int(np.argmax(al[y0:y1, x0 + 1])))


def trough(interior, edge):
    """the scroll bar's plain track (4.5: a cap of 3 px at most, so no ball ends): the wooden track's own middle,
    its groove toned to `interior` and its two sides to `edge`, closed at each end by a line of the edge a third of
    its width long. -> the piece, its two caps (px)"""
    whole, t, b = down("track")
    seg = whole[t:whole.shape[0] - b]
    seg = np.tile(seg, (24 // seg.shape[0] + 1, 1, 1))[:24].copy()
    x0, _, x1, _ = solid(seg)
    cx, half = (x0 + x1 - 1) / 2, (x1 - x0) / 2
    side = np.clip((np.abs(np.arange(seg.shape[1]) - cx) / half - 0.58) / 0.16, 0, 1)[None, :].repeat(24, 0)
    cap = max(2, round((x1 - x0) / 3))
    side[:cap], side[-cap:] = 1, 1
    al = seg[..., 3] / 255
    seg[..., :3] = (tone(seg[..., :3], (1 - side) * al, rgb_of(interior)) * (1 - side[..., None])
                    + tone(seg[..., :3], side * al, rgb_of(edge)) * side[..., None])
    return seg, cap, cap


def pieces():
    """name -> (array at its stored size, its solid box in it, the caps of a three-slice one, its nine's corners)"""
    out = {}

    def put(name, a, kind, caps=(0, 0), nine=None, units=0):
        k = STORE[kind]
        h, w = a.shape[:2]
        s = a if k == 1 else (calm if name in STATED else resize)(a, max(1, round(w * k)), max(1, round(h * k)))
        box = solid(s)
        out[name] = (s, box, (caps[0] * k, caps[1] * k), nine and (nine[0] * k, nine[1] * k) or (0, 0), units)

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
    # (2.1.117) the Design Standard's states, as the review of them ruled (4.8)
    cloth, scroll, ruled = standard()
    metal, iron, box_of = ruled["The metal of a rim"], ruled["The iron face behind a label"], ruled["The tick box"]
    off, field_of, shut = ruled["A disabled slider"], ruled["An input"], ruled["The round close button"]
    tones = lambda st: (iron[ROW[st]][1], iron[ROW[st]][0], iron[ROW[st]][2])   # darkest, face, lightest
    for st in STATES:
        s, _ = stated(a, "chip", metal[ROW[st]], tones(st), st == "pressed")
        put("chip_" + st, s, "chip", (l, r))
    line, grow = outline(a, (solid(a)[3] - solid(a)[1]) / UNITS["chip"])
    put("focus_chip", short(line, l + grow, r + grow, 8), "chip", (l + grow, r + grow))
    a, l, r = across("button_rest")
    unit = (solid(a)[3] - solid(a)[1]) / UNITS["plate"]
    corner = notch(a) + RIM * unit + 4
    for st in STATES:
        s, _ = stated(a, "plate", metal[ROW[st]], tones(st), st == "pressed")
        put("iron_" + st, s, "button", (l, r), (corner, corner), UNITS["plate"])
        s, _ = stated(a, "plate", metal[ROW[st]], None, st == "pressed", cloth[ROW[st]][0])
        put("cloth_" + st, s, "button", (l, r), (corner, corner), UNITS["plate"])
    line, grow = outline(a, unit)
    put("focus_plate", short(line, l + grow, r + grow, 8), "button", (l + grow, r + grow),
        (corner + grow, corner + grow), UNITS["plate"] + 2 * RIM)
    box, tick, knob = load("tick_off"), mark(), load("knob")
    thumb, t, b = down("thumb")
    recess = {"rest": ("Unchecked recess", "Checked recess"), "hover": ("Hover recess",) * 2,
              "pressed": ("Pressed recess",) * 2, "disabled": ("Disabled recess",) * 2}
    for st in FOUR:
        ink = box_of["Disabled checkmark" if st == "disabled" else "Active checkmark"][0]
        for i, v in enumerate(("off", "on")):
            s, _ = stated(box, "tick", metal[ROW[st]], near(box_of[recess[st][i]][0]), st == "pressed")
            if v == "on":
                over(s, toned(tick, ink), MARK_IN, MARK_IN)
            put("tick_%s_%s" % (v, st), s, "tick")
        if st == "disabled":   # (one grey: a brass toned a channel at a time turns blue in its shade)
            grey = knob.copy()
            grey[..., :3] = shaded(knob[..., :3] @ LUMA, knob[..., 3] / 255, off["Knob"][0], 0.55, 1.35)
            put("knob_" + st, grey, "knob")
        else:
            put("knob_" + st, toned(knob, scroll[THUMB_ROW[st]][1]), "knob")
        put("thumb_" + st, toned(thumb, scroll[THUMB_ROW[st]][1]), "thumb", (t, b))
        put("close_" + st, closed(close(), shut[ROW[st]][0], metal[ROW[st]], shut[ROW[st]][2]), "close")
    put("thumb_disabled_light", toned(thumb, scroll["Disabled thumb"][0]), "thumb", (t, b))
    for i, ground in enumerate(("light", "dark")):
        a, t, b = trough(scroll["Track interior"][i], scroll["Track edge"][i])
        put("track_" + ground, a, "track", (t, b))
    # the input: its pewter rim (the resting brass's bevel at the pewter's own lightness), brass under the pointer
    a, l, r = across("field", mirror=True)
    pewter = metal_like(metal["Rest"], field_of["Resting pewter rim"][0], field_of["Maximum resting rim highlight"][0])
    dark = (near(field_of["Face"][0])[0], field_of["Face"][0], field_of["Lightest text-area background"][0])
    unit = (solid(a)[3] - solid(a)[1]) / UNITS["field"]
    corner = notch(a) + RIM * unit + 4
    for st, m, f in (("rest", pewter, dark), ("hover", metal_like(metal["Rest"], field_of["Hover rim"][0]), dark),
                     ("disabled", metal["Disabled"], near(field_of["Disabled face"][0]))):
        s, _ = stated(a, "field", m, f)
        put("field_" + st, short(s, l, r, 24), "field", (l, r), (corner, corner), UNITS["field"])
    put("glass", glass(), "field")
    a, l, r = across("zoom", even=True)
    put("zoom_rest", short(slider(a, pewter), l, r, 16), "zoom", (l, r))
    put("zoom_disabled", short(slider(a, (metal["Disabled"][0], off["Frame"][0], off["Frame highlight maximum"][0]),
                                      off["Trough"][0], off["Minus/plus symbols"][0]), l, r, 16), "zoom", (l, r))
    for size in (26, 20):
        line, _ = outline(close(), close().shape[0] / size)
        put("focus_round_%d" % size, line, "close")
    return out


def pack(P):    return out


def pack(P):
    """shelves, tallest first, the LATE ones after them, then the STATED ones (tallest first again); each piece at its
    box's top left + PAD"""
    tall = lambda n: (-P[n][0].shape[0], n)
    order = (sorted((n for n in P if n not in LATE and n not in STATED), key=tall) + [n for n in LATE if n in P]
             + sorted((n for n in STATED if n in P), key=tall))
    if len(order) != len(P):
        raise SystemExit("a piece is in no group of the sheet")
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
--                    cx, cy,           as a panel in nine slices: its corners, from the solid part's edges (px)
--                    u }               a piece laid at one density (a plate, an input, a focus line: its rim keeps
--                                      its width at every size): its solid part's height in UI units; 0: none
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
        "pieces": {n: (*boxes[n], *P[n][1], r3(P[n][2][0]), r3(P[n][2][1]), r3(P[n][3][0]), r3(P[n][3][1]), P[n][4]) for n in P},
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
