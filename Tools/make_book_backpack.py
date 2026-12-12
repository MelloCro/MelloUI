"""
The backpack in the book's look (2.1.116; the user, 2026-12-05: "Remake the Backpack to follow the Theme", picked
"A: Book's sibling", then "Yes, build it, make sure that the Item Icons actually fit the Borders this time"): the cut
pieces of ChatGPT's empty window and pieces sheet (and the Book's own slot frame and list plates) turned into the
textures MelloUI_Book's BookBag.lua draws, and the numbers it lays them by (MelloUI_Book/Media/BackpackBook.lua).
Plan: docs/plans/backpack-oldschool.md.

The pieces (read only): BuildData/output/backpack_cuts/out, made by backpack_cuts/cut_backpack.py from the two masters
(BuildData/output/ai_art/backpack_oldschool) and the Book's flyout.tga / reputation_states.tga. Laid exactly as the
approved sketch (BuildData/output/backpack_sketch/bp_sketch.py; the build matches the sketch).

Four files, each a 32-bit TGA on a power-of-two canvas (TGAs have no mipmaps: every piece stored at about 1.45x to
2.4x the size it is drawn at the user's UI scale -- never drawn bigger than its file there, and never more than about
2x down where it has thin lines):
  backpack.tga         the fixed pieces: the frame's corners (the top band's ends with the emblem and the close, the
                       foot band's ends), the field's ends, the three buttons rest / lit / pressed, the slot (its well
                       dark), its rim with the well cut out (laid OVER the item's icon, so the icon's edge always hides
                       under it), the rim in pale grey (tinted: a special bag's slots), the list plates' and the
                       line's ends, the strip's divider, the brass +. Each piece's border pixels repeated 2 px round
                       it (the client's filtering at a piece's edge reads its own colour, never a neighbour's).
  backpack_strips.tga  the middles that repeat across, one under another, each resampled to the file's 256 px width
                       (its period: REPEAT across, a texture's u past 1 is the next copy): the top band (banner), the
                       foot band (money strip), the field, the two plates, the line.
  backpack_rails.tga   the side rails side by side, each one period (500 painting px) resampled to 256 px down (REPEAT
                       down).
  backpack_stone.tga   the inside: the window's own stone, one period both ways (REPEAT both ways).
  backpack_paper.tga   the money strip's paper: the one parchment's tile (REPEAT both ways), under the foot band's hole.

Sizes in UI units: the frame at FR = 0.35 units a painting px (its close as big as the Book's), the plates 18 units
tall, the slot frame 41 units round a 37 unit item, the line 9.2 units tall; the button art 35.4 units (its canvas).

    python Tools/make_book_backpack.py            write them
    python Tools/make_book_backpack.py --check    exit 1 unless every file is up to date
"""
import io
import os
import sys

import numpy as np
from PIL import Image

from paths import ADDON, OUTPUT

SRC = os.path.join(OUTPUT, "backpack_cuts", "out")
MEDIA = os.path.join(ADDON, "MelloUI_Book", "Media")
OUT_DIR = os.path.join(MEDIA, "Oldschool")
DATA = os.path.join(MEDIA, "BackpackBook.lua")

FR = 0.35            # UI units a painting px (the frame, the field, the strip's divider)
FRAME_K = 0.7        # texture px a painting px for the frame's fixed pieces and the field: 2 px a UI unit (the
#                      Design Standard's "How a file is stored": preferred 2.0; it was 0.6, 1.71 px a unit, which the
#                      user's 2560 x 1440 screen at UI scale 1, 1.875 px a unit, drew bigger than its file)
PLATE_K = 18 / 34    # UI units a plate px (the Book's list plates, 34 px tall: 18 units)
ATLAS = (1024, 512)  # backpack.tga's px (512 x 512 until the frame's pieces went to 2 px a unit)
LINE_U = 0.2         # UI units a px of the line (the pieces sheet's groove)
BTN_U = 94 / 186 * FR  # UI units a px of the sheet's buttons (186 px: as big as the painting's 94 px)
SLOT_U = 41 / 87     # UI units a px of the slot frame (41 units round a 37 unit item)
PAD = 2              # px of each piece's own border repeated round it in the atlas
STRIP_W = 256        # the strips' file width: every repeating middle's period resampled to it


# The grade (the user in game, 2026-12-05: "the colours overall in that bag are a bit brighter than the Character
# Book"): ChatGPT's pieces brought to the Character book's own painting (character.tga), each material measured in
# both (median luminance, then the 90th percentile; book / bag): the banner's cloth 33 / 46 and 64 / 101, the stone
# 34 / 53, the iron 37 / 50 and 83 / 134, the brass 102 / 157 and 179 / 201, the parchment 193 / 203 and 205 / 212.
# Every colour is scaled by one gain read from its own luminance (its hue and saturation kept): the darks and mids by
# about two thirds, the bright parchment and the brass's light nearly as they were. The Book's own pieces (its flyout's
# slot frame, its list plates) stay as the Book draws them.
GRADE = ((0, 0.66), (160, 0.66), (200, 0.91), (215, 0.96), (255, 1.0))   # (luminance, gain)
BOOK_OWN = {"slot", "slot_rim_pale", "plate_sub_left", "plate_sub_right", "plate_sub_mid", "plate_group_left",
            "plate_group_right", "plate_group_mid"}


def grade(a):
    rgb = a[..., :3]
    lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    gain = np.interp(lum, [p[0] for p in GRADE], [p[1] for p in GRADE]).astype(np.float32)
    out = a.copy()
    out[..., :3] = np.clip(rgb * gain[..., None], 0, 255)
    return out


# ------------------------------------------------------------------------------------------------------------- helpers
FOOT = ("foot_left", "foot_mid", "foot_right")
# (2.1.117, the Design Standard's art request 5 -- ChatGPT's ruling, BuildData/output/design_standard/gpt/
# answer_art_request4_5.md: "keep the shipped painted border, stone band, rail and brass corners exactly as they are,
# replace only the paper inside the border's inner line with the tiled v2 fill", "Remove the original paper's inner
# shading") The money strip's own paper is cut out of the foot band and the one parchment lies under the hole
# (backpack_paper.tga, laid by BookBag.lua). Px of the three pieces side by side (FOOT_SIZE): the paper's first and
# last px inside the border's dark line (left, top, right, bottom); its four clipped corners, each the first paper px
# along the corner's diagonal (px across plus px down from the box's corner px: top left, top right, bottom left,
# bottom right); the line: where a side's median luminance is under FOOT_LINE the px is the line's, the next one in
# is the paper's first. The hole's edge: none of the hole on the line's last px, half on the paper's first, all of
# it from the next ("Approximately 2 source px boundary falloff: Approved"). FOOT_UNDER: the px the paper lies on
# under the band past the hole, on every side.
FOOT_SIZE = (659, 229)
FOOT_PAPER = (84, 26, 577, 105)
FOOT_CLIP = (13, 13, 11, 12)
FOOT_LINE = 46
FOOT_UNDER = 3
MONEY_PAD = 13   # SmallMoneyFrameTemplate: its last coin stands this far in from the frame's right edge (units)
# ChatGPT's insets for what is written on the strip (units from the paper's inner edge): the left block's start, the
# money's end
FOOT_TEXT = (6, 6)
_foot = {}


def foot_corners():
    x0, y0, x1, y1 = FOOT_PAPER
    return ((x0, y0, 1, 1), (x1, y0, -1, 1), (x0, y1, 1, -1), (x1, y1, -1, -1))


def foot_check(a):
    """the painting still has its dark line where FOOT_PAPER and FOOT_CLIP say (else: measure it again)"""
    lum = a[..., :3] @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    x0, y0, x1, y1 = FOOT_PAPER
    mid = slice(x0 + 26, x1 - 26)
    rows = slice(y0 + 19, y1 - 15)
    sides = {"top": (lum[y0 - 1, mid], lum[y0, mid]), "bottom": (lum[y1 + 1, mid], lum[y1, mid]),
             "left": (lum[rows, x0 - 1], lum[rows, x0]), "right": (lum[rows, x1 + 1], lum[rows, x1])}
    for (cx, cy, sx, sy), c, name in zip(foot_corners(), FOOT_CLIP, ("top left", "top right", "bottom left",
                                                                    "bottom right")):
        def along(s):
            return np.array([lum[cy + sy * (s - dx), cx + sx * dx] for dx in range(3, s - 2)])
        sides[name + " corner"] = (along(c - 1), along(c))
    for name, (line, paper) in sides.items():
        if not (np.median(line) < FOOT_LINE <= np.median(paper)):
            raise SystemExit("the foot band's dark line is not where FOOT_PAPER / FOOT_CLIP say (%s: %.1f, %.1f): "
                             "measure the painting again" % (name, np.median(line), np.median(paper)))


def foot_hole(h, w):
    """how much of each px is the hole (0 .. 1): all of it inside the paper's box and its clipped corners"""
    x0, y0, x1, y1 = FOOT_PAPER
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    ramps = [xx - (x0 - 1), (x1 + 1) - xx, yy - (y0 - 1), (y1 + 1) - yy]
    for (cx, cy, sx, sy), c in zip(foot_corners(), FOOT_CLIP):
        ramps.append(sx * (xx - cx) + sy * (yy - cy) - (c - 1))
    return np.clip(np.minimum.reduce(ramps) / 2, 0, 1)


def foot(name):
    """The foot band's three pieces with the money strip's paper cut out (see FOOT). The three are cut as one
    picture, so they still meet; nothing outside the hole is touched."""
    if not _foot:
        parts = [raw(n) for n in FOOT]
        a = np.concatenate(parts, axis=1)
        assert (a.shape[1], a.shape[0]) == FOOT_SIZE, a.shape
        foot_check(a)
        a[..., 3] *= 1 - foot_hole(*a.shape[:2])
        x = 0
        for n, p in zip(FOOT, parts):
            _foot[n] = a[:, x:x + p.shape[1]].copy()
            x += p.shape[1]
    return _foot[name]


def foot_paper():
    """The money strip's paper: (the file's picture, one copy's side in units, what was measured). The family's tile
    (book_tooltip_paper.family_tile: the picture MelloUI_Oldschool/Media/Hud/paper.tga holds, the Book's own copy of
    it so the bags never wait on that addon's version), and the strip as the client lays it -- the tile at its
    density under the cut band -- measured where letters stand: inside ChatGPT's clearances (FOOT_TEXT across, 5
    units from the top and the bottom)."""
    import book_tooltip_paper as paper
    from scipy import ndimage
    tile, units, report, limits = paper.family_tile("Bag and map footer")
    w, h = FOOT_SIZE
    band = np.concatenate([foot(n) for n in FOOT], axis=1)
    x0, y0, x1, y1 = FOOT_PAPER
    # a px of the band is FR units; the tile's first px at the paper's own top left (FOOT_UNDER out of the hole)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    k = FR / units * tile.shape[0]
    at = [(yy - (y0 - FOOT_UNDER)) * k, (xx - (x0 - FOOT_UNDER)) * k]
    under = np.dstack([ndimage.map_coordinates(tile[..., c], at, order=1, mode="grid-wrap") for c in range(3)])
    alpha = band[..., 3:4] / 255
    laid = band[..., :3] * alpha + under * (1 - alpha)
    ix, iy = int(np.ceil(FOOT_TEXT[0] / FR)), int(np.ceil(5 / FR))
    area = laid[y0 + iy:y1 + 1 - iy, x0 + ix:x1 + 1 - ix]
    v = paper.fill_numbers(area, FR / paper.P, mode="nearest", limits=limits)
    report = ["footer: " + line for line in report]
    report.append("footer as laid, the reading area %d x %d px of the band (%.1f x %.1f units): mean %s (off the "
                  "nominal %s by %+d %+d %+d), reading tones %s to %s, under the darkest limit %.1f %%, over the "
                  "lightest %.1f %%"
                  % (area.shape[1], area.shape[0], area.shape[1] * FR, area.shape[0] * FR, paper.hexa(v["mean"]),
                     paper.hexa(limits[1]), *[int(round(x)) for x in v["off"]], paper.hexa(v["dark"]),
                     paper.hexa(v["light"]), v["under"] * 100, v["over"] * 100))
    if v["under"] or v["over"]:
        raise SystemExit("the footer's paper as laid is outside its limits: it goes back to ChatGPT; " + report[-1])
    return tile, units, report


def raw(name):
    with Image.open(os.path.join(SRC, name + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    return a if name in BOOK_OWN else grade(a)


def load(name):
    return foot(name) if name in FOOT else raw(name)


def premul(a):
    out = a.copy()
    out[..., :3] *= a[..., 3:4] / 255
    return out


def unpremul(a):
    out = a.copy()
    al = np.maximum(a[..., 3:4], 1e-3)
    out[..., :3] = np.where(a[..., 3:4] > 0.5, a[..., :3] * 255 / al, 0)
    return out


def resize(a, w, h):
    """a resampled to w x h (Lanczos on premultiplied colour: no dark fringe where the alpha falls off)"""
    p = premul(a)
    chans = [np.asarray(Image.fromarray(p[..., c]).resize((w, h), Image.LANCZOS)) for c in range(4)]
    return unpremul(np.clip(np.stack(chans, -1), 0, 255))


def bleed(a):
    """a's colour carried into its empty px (each takes the nearest px's that has any): the client blends neighbours'
    colours whatever their alpha, so an empty px left black darkens the edge beside it"""
    from scipy import ndimage
    empty = a[..., 3] <= 0.5
    if not empty.any() or empty.all():
        return a
    at = ndimage.distance_transform_edt(empty, return_distances=False, return_indices=True)
    out = a.copy()
    out[..., :3] = a[at[0], at[1], :3]
    return out


# the money strip's divider: its first px across that are the old paper alone (the ground it is lifted off), and the
# lift -- a px this far (levels, its strongest channel) from its own row's paper is none of the line, this far all of it
DIVIDER_PAPER = 14
DIVIDER_LIFT = (20, 80)


def divider():
    """The money strip's divider lifted off the paper it was painted on (2.1.117, art request 5: the strip's paper is
    the one parchment now, and the piece's own paper showed on it as a patch; lifting a piece off its ground is the
    developer's in the Design Standard's three hands). A px is the line's by how far it stands from its own row's
    paper, and keeps the colour that gives the painted px back on that paper: the line and its highlight as painted,
    nothing of them changed."""
    a = raw("strip_divider")
    ground = np.median(a[:, :DIVIDER_PAPER, :3], axis=1, keepdims=True)
    diff = a[..., :3] - ground
    lo, hi = DIVIDER_LIFT
    alpha = np.clip((np.abs(diff).max(-1) - lo) / (hi - lo), 0, 1)
    alpha[:, :DIVIDER_PAPER] = 0    # (the old paper alone: none of its mottle stays)
    own = ground + diff / np.maximum(alpha, 0.05)[..., None]
    a[..., :3] = np.where(alpha[..., None] > 0, np.clip(own, 0, 255), ground)
    a[..., 3] *= alpha
    return a


def periodic_resize(a, w, h, axis):
    """a piece that repeats along `axis` (1 across, 0 down) resampled to w x h, its wrap kept: padded with its own
    other end before the resample, the pad cut off after"""
    n = 24
    if axis == 1:
        big = np.concatenate([a[:, -n:], a, a[:, :n]], axis=1)
        k = w / a.shape[1]
        out = resize(big, round(big.shape[1] * k), h)
        m = round(n * k)
        return out[:, m:m + w]
    big = np.concatenate([a[-n:], a, a[:n]], axis=0)
    k = h / a.shape[0]
    out = resize(big, w, round(big.shape[0] * k))
    m = round(n * k)
    return out[m:m + h]


def extend(a, pad):
    """the piece with its border pixels repeated `pad` px round it"""
    return np.pad(a, ((pad, pad), (pad, pad), (0, 0)), mode="edge")


def tga(a):
    buf = io.BytesIO()
    Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8), "RGBA").save(buf, format="TGA")
    return buf.getvalue()


def r3(v):
    return round(float(v), 3)


# ------------------------------------------------------------------------------------------------------------- pieces
def fixed_pieces():
    """the atlas's pieces: name -> (array at its stored size, its drawn size in UI units)"""
    P = {}

    def frame(name, src=None):
        a = load(src or name)
        h, w = a.shape[:2]
        P[name] = (resize(a, round(w * FRAME_K), round(h * FRAME_K)), (w * FR, h * FR))

    for n in ("top_left", "top_right", "foot_left", "foot_right", "field_left", "field_right"):
        frame(n)
    div = divider()
    P["divider"] = (bleed(resize(div, round(div.shape[1] * FRAME_K), round(div.shape[0] * FRAME_K))),
                    (div.shape[1] * FR, div.shape[0] * FR))
    for kind in ("cog", "bin", "broom"):
        for state in ("rest", "lit", "pressed"):
            a = load("button_%s_%s" % (kind, state))
            P["%s_%s" % (kind, state)] = (resize(a, 64, 64), (a.shape[1] * BTN_U, a.shape[0] * BTN_U))
    slot = load("slot")
    sh, sw = slot.shape[:2]
    P["slot"] = (slot, (sw * SLOT_U, sh * SLOT_U))
    rim = slot.copy()
    rim[HOLE[1]:HOLE[3], HOLE[0]:HOLE[2], 3] = 0
    P["rim"] = (rim, (sw * SLOT_U, sh * SLOT_U))
    pale = load("slot_rim_pale")
    P["rim_pale"] = (pale, (sw * SLOT_U, sh * SLOT_U))
    for n in ("plate_sub_left", "plate_sub_right", "plate_group_left", "plate_group_right"):
        a = load(n)
        P[n] = (a, (a.shape[1] * PLATE_K, a.shape[0] * PLATE_K))
    for n in ("line_left", "line_right"):
        a = load(n)
        h, w = a.shape[:2]
        P[n] = (resize(a, round(w * 0.435), round(h * 0.435)), (w * LINE_U, h * LINE_U))
    plus = load("plus")
    P["plus"] = (resize(plus, 48, 48), (20, 20 * plus.shape[0] / plus.shape[1]))
    return P


# the slot frame's hole (its well, a px in from the well's own edge: the rim's inner shadow stays on the rim)
HOLE = (7, 7, 80, 80)


def pack(pieces, size):
    """shelves, tallest first; each piece at its box's top left + PAD"""
    order = sorted(pieces, key=lambda n: (-pieces[n][0].shape[0], n))
    x = y = shelf = 0
    boxes = {}
    W, H = size
    for n in order:
        a = pieces[n][0]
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
        canvas[y0 - PAD:y1 + PAD, x0 - PAD:x1 + PAD] = extend(pieces[n][0], PAD)
    return canvas, boxes


def strips():
    """the middles that repeat across: name -> (its rows in the file, its period and height in UI units)"""
    spec = (  # name, source, period px, units a px
        ("top", "top_mid", FR), ("foot", "foot_mid", FR), ("field", "field_mid", FR),
        ("plate_sub", "plate_sub_mid", PLATE_K), ("plate_group", "plate_group_mid", PLATE_K),
        ("line", "line_mid", LINE_U))
    rows, out, y = {}, [], 0
    for name, src, unit in spec:
        a = load(src)
        h, w = a.shape[:2]
        th = round(h * FRAME_K) if unit == FR else (h if unit == PLATE_K else round(h * 0.435))
        s = periodic_resize(a, STRIP_W, h, 1)
        s = resize(s, STRIP_W, th) if th != h else s
        s = np.pad(s, ((PAD, PAD), (0, 0), (0, 0)), mode="edge")
        rows[name] = (y + PAD, y + PAD + th, w * unit, h * unit)
        out.append(s)
        y += th + 2 * PAD
    H = 1 << (y - 1).bit_length()
    canvas = np.zeros((H, STRIP_W, 4), np.float32)
    yy = 0
    for s in out:
        canvas[yy:yy + s.shape[0]] = s
        yy += s.shape[0]
    return canvas, rows


def rails():
    left, right = load("rail_left"), load("rail_right")
    out, cols, x = [], {}, 0
    for name, a in (("rail_left", left), ("rail_right", right)):
        h, w = a.shape[:2]
        tw = round(w * FRAME_K)
        s = periodic_resize(a, tw, 256, 0)
        s = np.pad(s, ((0, 0), (PAD, PAD), (0, 0)), mode="edge")
        cols[name] = (x + PAD, x + PAD + tw, w * FR, h * FR)
        out.append(s)
        x += tw + 2 * PAD
    W = 1 << (x - 1).bit_length()
    canvas = np.zeros((256, W, 4), np.float32)
    xx = 0
    for s in out:
        canvas[:, xx:xx + s.shape[1]] = s
        xx += s.shape[1]
    return canvas, cols


def stone():
    a = load("stone_tile")
    h, w = a.shape[:2]
    s = periodic_resize(a, 512, h, 1)
    s = periodic_resize(s, 512, 256, 0)
    s[..., 3] = 255
    # (2.1.117, the Design Standard's art request 4 -- ChatGPT's ruling: "approve the stone exactly as shipped": the
    # limits govern the tones a letter stands on, not single specks of grain; nothing is pressed here)
    return s, (w * FR, h * FR)


# ------------------------------------------------------------------------------------------------------------- the lay
# where the window's parts are, painting px of the empty window (its frame 149 .. 1168 across, 0 .. 1194 down) in UI
# units: from the frame's left / right edge, or its top / bottom edge
FX0, FX1, FH = 149, 1168, 1194
LAY = {
    # the bands and the rails (the top band to 300 px, the foot band from its foot up 229 px, the rails between, under
    # the foot band's soft top by 20 px), the stone inside from the rails' inner shadow
    "top_h": 300 * FR, "foot_h": 229 * FR, "rail_under": 20 * FR, "soft": 32 * FR,
    "stone": (61 * FR, 120 * FR, (FX1 - 1115) * FR, 120 * FR),
    # the search field (its piece's top left, its height; the box inside it: the text's start and the middle), the
    # buttons' middles (from the right edge; their middle's y), the field's piece ending this far left of the cog's
    # middle, the close's middle (from the right edge) and its size, the title's middle between the emblem's right edge
    # and the banner's end, the drag band's foot
    "field": ((223 - FX0) * FR, 195 * FR, 95 * FR), "text_at": 95 * FR, "field_mid_y": 45.5 * FR,
    "buttons": ((FX1 - 1046) * FR, (FX1 - 944) * FR, (FX1 - 838) * FR), "button_y": 236 * FR, "button": 33,
    "field_end": 62 * FR - 4 * FR, "close": ((FX1 - 1077) * FR, 96 * FR, 26),
    "title": ((410 - FX0) * FR, (FX1 - 1040) * FR, 105 * FR, 17), "grab": 170 * FR,
    # the money strip's middle above the window's foot; the parchment's ends in from the sides
    "strip_y": (FH - 1035) * FR, "strip_in": 75 * FR,
    # the money strip's paper under the foot band's hole: in from the window's left, right and foot, and its top above
    # the foot (FOOT_UNDER px under the band on every side)
    "foot_paper": ((FOOT_PAPER[0] - FOOT_UNDER) * FR, (FOOT_SIZE[0] - 1 - FOOT_PAPER[2] - FOOT_UNDER) * FR,
                   (FOOT_SIZE[1] - 1 - FOOT_PAPER[3] - FOOT_UNDER) * FR, (FOOT_SIZE[1] - FOOT_PAPER[1] + FOOT_UNDER) * FR),
}
# the right ends' soft left edges (cut_backpack.py's soft_edge: 24 px on the field's and the line's, 20 on the
# plates'), in units: the middle runs under them so far
SOFT = {"field": 24 * FR, "line": 24 * LINE_U, "plate_sub": 20 * PLATE_K, "plate_group": 20 * PLATE_K}

# the content's heights, from the sketch (BagWindow.lua's G while this look dresses it); the rows the concept's (round
# 2, the user's pick "Concept's, ivory": bp_org_sketch.py's lay_concept): room for a seam between rows, a group's plate
# with room under it, a name's plate 30 wider than its name
LOOK_G = {
    "TOP": 107, "SIDE": 25, "FOOT": 81.4,
    # what is written on the money strip (ChatGPT's ruling on art request 5): its middle on the paper's (the paper's
    # 28 units, "Vertical centre: 14 units from inner paper edge"), the left block FOOT_TEXT[0] in from the paper's
    # left edge, the money's last coin FOOT_TEXT[1] in from its right edge (MONEY_IN: the money frame's right edge
    # past the content's side)
    "FOOT_MID": round((FOOT_SIZE[1] - (FOOT_PAPER[1] + FOOT_PAPER[3] + 1) / 2) * FR, 2),
    "FOOT_LEFT": round(FOOT_PAPER[0] * FR + FOOT_TEXT[0], 2),
    "MONEY_IN": round((FOOT_SIZE[0] - 1 - FOOT_PAPER[2]) * FR + FOOT_TEXT[1] - MONEY_PAD - 25, 2),
    "HEAD": 22, "HEAD_H": 18, "GROUP_H": 29, "GROUP_HEAD_H": 22, "LINE_GAP": 13, "HEAD_PAD": 30, "FOLD_W": 11,
    "TEXT_IN": 11, "FOLD_IN": 22, "WORTH_IN": 9, "SELL_W": 72, "SELL_IN": 9, "GROUP_TEXT_IN": 28, "ROW_GAP": 15,
}


# ------------------------------------------------------------------------------------------------------------- build
def lua(v, ind=""):
    if isinstance(v, dict):
        inner = ind + "\t"
        parts = []
        for k in sorted(v, key=str):
            key = k if str(k).isidentifier() else '["%s"]' % k
            parts.append("%s%s = %s," % (inner, key, lua(v[k], inner)))
        return "{\n" + "\n".join(parts) + "\n" + ind + "}"
    if isinstance(v, (list, tuple)):
        return "{ " + ", ".join(lua(x, ind) for x in v) + " }"
    if isinstance(v, str):
        return '"%s"' % v
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        s = ("%.3f" % v).rstrip("0").rstrip(".")
        return s if s not in ("-0", "") else "0"
    return str(v)


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Book - the backpack's numbers (2.1.116). Made by Tools/make_book_backpack.py from the cut pieces of the
-- approved sketch (docs/plans/backpack-oldschool.md): do not edit by hand, run the tool again.
--   pieces[name] = { x0, y0, x1, y1, w, h }   backpack.tga (size: atlas): its px box, its drawn size (UI units)
--   strips[name] = { v0, v1, period, h }      backpack_strips.tga (size: strips): its rows, its repeat's width and
--                                             its height (units); u past 1 is the next copy (REPEAT across)
--   rails[name] = { u0, u1, w, period }       backpack_rails.tga (size: rails): its columns, its width and its
--                                             repeat's height (units; REPEAT down)
--   stone = { w, h }                          backpack_stone.tga, one copy's size (units; REPEAT both ways)
--   paper = side                              backpack_paper.tga, one copy's side (units; REPEAT both ways): the
--                                             money strip's paper, under the foot band's hole (lay.foot_paper)
--   lay                                       where the window's parts are (units; BookBag.lua reads them)
--   G                                         the bag window's heights and insets while this look dresses it
--   hole                                      the slot frame's hole (px of its 87 x 85)
--   soft[name]                                a three-part's right end's soft left edge (units): the middle runs
--                                             under it so far
--------------------------------------------------------------------------------
local _, ns = ...
ns.BackpackBookData = """


REPORT = []    # what the last build measured (printed after the files)


def build():
    files, data = {}, {}
    pieces = fixed_pieces()
    atlas, boxes = pack(pieces, ATLAS)
    files[os.path.join(OUT_DIR, "backpack.tga")] = tga(atlas)
    data["atlas"] = ATLAS
    data["pieces"] = {n: (*boxes[n], r3(pieces[n][1][0]), r3(pieces[n][1][1])) for n in boxes}
    s, rows = strips()
    files[os.path.join(OUT_DIR, "backpack_strips.tga")] = tga(s)
    data["strips_size"] = (s.shape[1], s.shape[0])
    data["strips"] = {n: (v[0], v[1], r3(v[2]), r3(v[3])) for n, v in rows.items()}
    r, cols = rails()
    files[os.path.join(OUT_DIR, "backpack_rails.tga")] = tga(r)
    data["rails_size"] = (r.shape[1], r.shape[0])
    data["rails"] = {n: (v[0], v[1], r3(v[2]), r3(v[3])) for n, v in cols.items()}
    st, (sw, sh) = stone()
    files[os.path.join(OUT_DIR, "backpack_stone.tga")] = tga(st)
    data["stone"] = (r3(sw), r3(sh))
    pp, paper_units, report = foot_paper()
    files[os.path.join(OUT_DIR, "backpack_paper.tga")] = tga(pp)
    data["paper"] = r3(paper_units)
    REPORT[:] = report
    data["lay"] = {k: (tuple(r3(x) for x in v) if isinstance(v, tuple) else r3(v)) for k, v in LAY.items()}
    data["G"] = LOOK_G
    data["hole"] = HOLE
    data["soft"] = {k: r3(v) for k, v in SOFT.items()}
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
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
                with open(path, "wb") as f:
                    f.write(raw)
    for path in stale:
        print(("stale: " if check else "wrote: ") + os.path.relpath(path, ADDON))
    if check and stale:
        sys.exit(1)
    if not stale:
        print("up to date")
    for line in REPORT:
        print(line)


if __name__ == "__main__":
    main()
