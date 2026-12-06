"""
The map in the book's look (2.1.116; the user, 2026-12-06: "we need to redesing the map now in the sam way we did the
backpack, only the map Layers settings stays on the map", picked concept C, the unrolled scroll -- "concept is the
map, dont recreate the concept yourself" -- then "Yes, build it"): the cut pieces of chat C's empty window and pieces
sheet turned into the textures MelloUI_Book's BookMap.lua draws, and the numbers it lays them by
(MelloUI_Book/Media/MapBook.lua). Plan: docs/plans/map-oldschool.md.

The pieces (read only): BuildData/output/map_cuts/out, made by map_cuts/cut_map.py from the two masters
(BuildData/output/ai_art/map_oldschool). Laid exactly as the approved sketch (BuildData/output/map_sketch/
map_sketch.py; the build matches the sketch): every number below is the sketch's.

Seven files, each a 32-bit TGA on a power-of-two canvas, every piece stored at about 1.5x to 2x the size it is drawn
at the user's UI scale (1.18 screen px a unit):
  map.tga              the fixed pieces: the frame's corners (the top band's ends with the compass and the close, the
                       foot band's ends with the painted grip), the two parchments' corners, the rollers' ends, the
                       cog rest / lit / pressed, the tick boxes, the slider's knob and its - / + ends, the field's ends,
                       the section band's, the row light's, the button's (rest, lit), the scrollbar's ends. Each
                       piece's border pixels repeated 2 px round it.
  map_strips.tga       the frame's middles that repeat across (the banner, the hint strip, the map's rollers, the map
                       parchment's top and bottom edges), each resampled to the file's 512 px width (its period).
  map_strips_small.tga the same for the narrow ones, 128 px a period: the Layers' rollers and edges, the field, the
                       slider, the band, the row light, the button.
  map_rails.tga        what repeats down, side by side, each one period resampled to 512 px: the side rails, the
                       parchments' left and right edges, the scrollbar's track and thumb.
  map_stone.tga        the stone inside the frame (REPEAT both ways).
  map_paper.tga        the map's parchment (under the map: where the map is see-through).
  map_scroll.tga       the Layers' parchment.

Sizes in UI units: the window at FR = 0.52 units a painting px (its close and compass as big as the Book's); the
sheet's controls at the sizes the sketch drew them.

    python Tools/make_book_map.py            write them
    python Tools/make_book_map.py --check    exit 1 unless every file is up to date
"""
import os
import sys

from make_book_backpack import extend, lua, periodic_resize, r3, resize, tga
import numpy as np
from PIL import Image

from paths import ADDON, OUTPUT

SRC = os.path.join(OUTPUT, "map_cuts", "out")
MEDIA = os.path.join(ADDON, "MelloUI_Book", "Media")
OUT_DIR = os.path.join(MEDIA, "Oldschool")
DATA = os.path.join(MEDIA, "MapBook.lua")

FR = 0.52           # UI units a painting px (the window)
FRAME_K = 0.9       # texture px a painting px for the frame's pieces (drawn at FR x 1.18 = 0.61 screen px)
PAD = 2             # px of each piece's own border repeated round it in the atlas

# the sheet's controls: UI units a px of the pieces sheet (the sketch's sizes), and the texture px a sheet px stored
FIELD_U = 50 / 82 * FR            # the field 53.7 painting px tall (map_sketch: 50 x 88 / 82)
ZOOM_U = 47 / 64 * FR              # the slider 51.4 painting px tall (47 x 70 / 64)
COG_U = 66 / 133 * FR              # the cog as the painting's (66 / 133 of the sheet's)
TICK_U = 17 / 72                   # the tick 17 units (the sketch's 17 PX / 72)
KNOB_U = 28 / 53 * FR              # the knob 28 / 53 of the sheet's, at FR
BAND_U = 24 / 77                   # the section band 24 units tall
GLOW_U = 32 / 58                   # the row light 32 units tall (a row's 26 and 3 above and below)
BTN_U = 22 / 91                    # the button 22 units tall (the Get button's)
TRACK_U = 12 / 49                  # the scrollbar's track 12 units wide
THUMB_U = 12 * 0.78 / 41           # its thumb 9.4 units wide
STORE = {"field": 0.6, "zoom": 0.75, "cog": 0.5, "tick": 0.5, "knob": 0.58, "band": 0.6, "glow": 1.0,
         "button": 0.45, "track": 0.5, "thumb": 0.45}

STRIP_W, SMALL_W, RAIL_H = 512, 128, 512

# The grade (map_sketch.py's: make_book_backpack.py's eased for chat C's art, its stone 48, banner 38, brass 138
# against the backpack's 52, 40, 156): every colour scaled by one gain read from its own luminance, its hue kept
GRADE = ((0, 0.72), (150, 0.72), (190, 0.93), (205, 0.97), (255, 1.0))


def grade(a):
    rgb = a[..., :3]
    lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    gain = np.interp(lum, [p[0] for p in GRADE], [p[1] for p in GRADE]).astype(np.float32)
    out = a.copy()
    out[..., :3] = np.clip(rgb * gain[..., None], 0, 255)
    return out


def load(name):
    with Image.open(os.path.join(SRC, name + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float32)
    return grade(a)


def stored(a, k):
    h, w = a.shape[:2]
    return a if k == 1 else resize(a, max(1, round(w * k)), max(1, round(h * k)))


# ------------------------------------------------------------------------------------------------------------- pieces
FRAME = ("top_left", "top_right", "foot_left", "foot_right",
         "msheet_tl", "msheet_tr", "msheet_bl", "msheet_br", "lsheet_tl", "lsheet_tr", "lsheet_bl", "lsheet_br",
         "mroll_top_left", "mroll_bot_left", "mroll_bot_right",
         "lroll_top_left", "lroll_top_right", "lroll_bot_left", "lroll_bot_right")
# name, its kind (STORE and its unit)
CONTROLS = (("cog_rest", "cog"), ("cog_lit", "cog"), ("cog_pressed", "cog"), ("tick_on", "tick"),
            ("tick_off", "tick"), ("knob", "knob"), ("field_left", "field"), ("field_right", "field"),
            ("zoom_left", "zoom"), ("zoom_right", "zoom"), ("band_left", "band"), ("band_right", "band"),
            ("glow_left", "glow"), ("glow_right", "glow"), ("button_rest_left", "button"),
            ("button_rest_right", "button"), ("button_lit_left", "button"), ("button_lit_right", "button"),
            ("track_top", "track"), ("track_bottom", "track"), ("thumb_top", "thumb"), ("thumb_bottom", "thumb"))
UNIT = {"field": FIELD_U, "zoom": ZOOM_U, "cog": COG_U, "tick": TICK_U, "knob": KNOB_U, "band": BAND_U,
        "glow": GLOW_U, "button": BTN_U, "track": TRACK_U, "thumb": THUMB_U}


def fixed_pieces():
    """the atlas's pieces: name -> (array at its stored size, its drawn size in UI units)"""
    P = {}
    for n in FRAME:
        a = load(n)
        h, w = a.shape[:2]
        P[n] = (stored(a, FRAME_K), (w * FR, h * FR))
    for n, kind in CONTROLS:
        a = load(n)
        h, w = a.shape[:2]
        u = UNIT[kind]
        P[n] = (stored(a, STORE[kind]), (w * u, h * u))
    return P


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


# ------------------------------------------------------------------------------------------------------------- repeats
# name, source, units a source px, texture px a source px (the strip's height)
STRIPS = (("top", "top_mid", FR, FRAME_K), ("foot", "foot_mid", FR, FRAME_K),
          ("mroll_top", "mroll_top_mid", FR, FRAME_K), ("mroll_bot", "mroll_bot_mid", FR, FRAME_K),
          ("msheet_t", "msheet_t", FR, FRAME_K), ("msheet_b", "msheet_b", FR, FRAME_K))
SMALL = (("lroll_top", "lroll_top_mid", FR, FRAME_K), ("lroll_bot", "lroll_bot_mid", FR, FRAME_K),
         ("lsheet_t", "lsheet_t", FR, FRAME_K), ("lsheet_b", "lsheet_b", FR, FRAME_K),
         ("field", "field_mid", FIELD_U, STORE["field"]), ("zoom", "zoom_mid", ZOOM_U, STORE["zoom"]),
         ("band", "band_mid", BAND_U, STORE["band"]), ("glow", "glow_mid", GLOW_U, STORE["glow"]),
         ("button_rest", "button_rest_mid", BTN_U, STORE["button"]),
         ("button_lit", "button_lit_mid", BTN_U, STORE["button"]))
RAILS = (("rail_left", "rail_left", FR, FRAME_K), ("rail_right", "rail_right", FR, FRAME_K),
         ("msheet_l", "msheet_l", FR, FRAME_K), ("msheet_r", "msheet_r", FR, FRAME_K),
         ("lsheet_l", "lsheet_l", FR, FRAME_K), ("lsheet_r", "lsheet_r", FR, FRAME_K),
         ("track", "track_mid", TRACK_U, STORE["track"]), ("thumb", "thumb_mid", THUMB_U, STORE["thumb"]))


def strips(spec, width):
    """the middles that repeat across: name -> (its rows in the file, its period and height in UI units)"""
    rows, out, y = {}, [], 0
    for name, src, unit, k in spec:
        a = load(src)
        h, w = a.shape[:2]
        th = max(1, round(h * k))
        s = periodic_resize(a, width, h, 1)
        s = resize(s, width, th) if th != h else s
        s = np.pad(s, ((PAD, PAD), (0, 0), (0, 0)), mode="edge")
        rows[name] = (y + PAD, y + PAD + th, w * unit, h * unit)
        out.append(s)
        y += th + 2 * PAD
    H = 1 << (y - 1).bit_length()
    canvas = np.zeros((H, width, 4), np.float32)
    yy = 0
    for s in out:
        canvas[yy:yy + s.shape[0]] = s
        yy += s.shape[0]
    return canvas, rows


def rails():
    """what repeats down, side by side: name -> (its columns in the file, its width and period in UI units)"""
    out, cols, x = [], {}, 0
    for name, src, unit, k in RAILS:
        a = load(src)
        h, w = a.shape[:2]
        tw = max(1, round(w * k))
        s = periodic_resize(a, w, RAIL_H, 0)
        s = resize(s, tw, RAIL_H) if tw != w else s
        s = np.pad(s, ((0, 0), (PAD, PAD), (0, 0)), mode="edge")
        cols[name] = (x + PAD, x + PAD + tw, w * unit, h * unit)
        out.append(s)
        x += tw + 2 * PAD
    W = 1 << (x - 1).bit_length()
    canvas = np.zeros((RAIL_H, W, 4), np.float32)
    xx = 0
    for s in out:
        canvas[:, xx:xx + s.shape[1]] = s
        xx += s.shape[1]
    return canvas, cols


def tile(name, w, h):
    a = load(name)
    th, tw = a.shape[:2]
    s = periodic_resize(a, w, th, 1)
    s = periodic_resize(s, w, h, 0)
    s[..., 3] = 255
    return s, (tw * FR, th * FR)


# ------------------------------------------------------------------------------------------------------------- the lay
# painting px of the empty window (its frame 71 .. 1466 across, 0 .. 1018 down) and of the sketch (map_sketch.py):
# the map's parchment from 112, 226 (its live inside DL, DT, DR, DB further in: cut_map.py's depth), the Layers'
# parchment 11 px right of the map's, 6 px higher; the window 46 px past the map's parchment with the Layers closed
FX0, FX1, FY1 = 71, 1466, 1018
# (the user in game, 2026-12-06: "the upper and right part of the map lose the charter texture", then "top is missing
# its texture") the empty window painted the map parchment's paper 17 px wide at the left, ~5 at the right and the
# bottom, ~6 at the top under its roller: the map's ring is now chat C's sheet painted again alone with its paper even
# (cut_map.py: map_oldschool_sheet_even.png, scaled to the window's left), its depth about 20 px on every side
DL, DT, DR, DB = 18, 20, 19, 20      # the map parchment's depth (lay.json msheet.depth)
LDL, LDT, LDR, LDB = 8, 7, 7, 4      # the Layers parchment's (lsheet.depth)
# its place in the window: across as the painting's (112 .. 1082); down, its paper clear of the rollers -- the top
# roller (194 .. 238, opaque to 234) and the bottom one (from 855) each over its torn outer edge by about 6 px
SHEET_TOP = 226 + 6
SHEET_BOT = 855 + 6
TOP_IN = SHEET_TOP + DT              # the map's top from the window's top
FOOT_IN = DB + (FY1 - SHEET_BOT)     # the map's foot from the window's foot
COL_TOP = 220 + LDT                  # the Layers' inside from the window's top (its parchment at 226 - 6)
COL_FOOT = (FY1 - 866) + LDB         # ... from the window's foot

# the chrome round the map (MelloUI_Map's Map.lua reads it while this look dresses the window): the map's live inside
# from the window's edges, the Layers' column from the map's right edge and top / foot, the window past the column
G = {
    "LEFT": (112 - FX0 + DL) * FR, "TOP": TOP_IN * FR, "BOTTOM": FOOT_IN * FR, "RIGHT0": (DR + FX1 - 1420) * FR,
    "COL_X": (DR + (1093 - 1082) + LDL) * FR, "COL_TOP": (TOP_IN - COL_TOP) * FR,
    "COL_BOTTOM": (COL_FOOT - FOOT_IN) * FR, "COL_RIGHT": (LDR + FX1 - 1428) * FR,
}

LAY = {
    # the bands and the rails: the top band 210 px, the foot band 128 (the rails under its soft top by 8), the middles
    # under the right ends' soft edges 32 px; the stone inside from the rails' inner shadow
    "top_h": 210 * FR, "foot_h": 128 * FR, "rail_under": 8 * FR, "soft": 32 * FR,
    "stone": ((109 - FX0 - 12) * FR, 100 * FR, (FX1 - 1430 - 12) * FR, 60 * FR),
    # the map's parchment round its live inside (its depth), its corners and edges; the Layers' the same
    "map_ring": (DL * FR, DT * FR, DR * FR, DB * FR), "map_corner": 90 * FR, "map_edge": 44 * FR,
    "col_ring": (LDL * FR, LDT * FR, LDR * FR, LDB * FR), "col_corner": 70 * FR, "col_edge": 40 * FR,
    # the rollers (from the map's live inside: its left, right, top, foot; the Layers' from the column's), the cog on
    # the map's top roller's end (its middle from the map's right and top), the rollers' middles under their right
    # ends 24 px
    "mroll_top": (DL + 6, 27 - DR, TOP_IN - 194), "mroll_bot": (DL + 6, DR + 8, (FY1 - 855) - FOOT_IN),
    "lroll_top": (LDL + 3, LDR + 5, COL_TOP - 189), "lroll_bot": (LDL + 3, LDR + 5, (FY1 - 851) - COL_FOOT),
    "roll_soft": 24 * FR, "cog": (-(27 - DR) * FR, (TOP_IN - 220) * FR, 64 * FR),
    # the title's middle between the compass's right edge and the banner's end (from the window's left / right), its
    # height and size; the close's middle from the right and the top, its size; the drag band's foot
    "title": (262 * FR, (FX1 - 1335) * FR, 66 * FR, 19), "close": ((FX1 - 1409) * FR, 45 * FR, 66 * FR),
    "grab": 128 * FR,
    # the search row: the field from the map's left (11 px past it), its top and height; the text inside it; the
    # slider (its top, its height, its width) the painting's gap after the field, its percent 16 px after it; the
    # knob's size; the row's middle
    "field": ((140 - FX0) * FR - (112 - FX0 + DL) * FR, (133 - 3 * 50 / 82) * FR, 50 * 88 / 82 * FR),
    "text_at": 84 * FR, "row_y": 158 * FR, "slider": ((830 - 731) * FR, (135 - 3 * 47 / 64) * FR,
                                                      47 * 70 / 64 * FR, (1209 - 830) * FR),
    "percent": 16 * FR, "knob": 62 * KNOB_U, "field_share": 0.5,
    # the foot: the hint line's start from the window's left and its middle from the foot, the coordinates' right
    # end from the window's right; the painted grip's middle from the right and the foot, its size
    "hint": ((150 - FX0 + 8) * FR, 72 * FR), "coords": (FX1 - 1340) * FR,
    "grip": (87 * FR, 70 * FR, 40 * FR),
    # the Layers' page: its heading's middle from the column's top, the rows' room
    "heading": 20,
}

# the Layers page's rows while this look dresses it (MapQuestLog.lua's LayLayers reads it): the sketch's
LG = {
    "TOP": 36, "ZONE": 24, "ZONE_GAP": 4, "ROW": 26, "ICON": 16, "ICON_X": 6, "LABEL_X": 30, "GROUP_GAP": 6,
    "BAR": 12, "BAR_GAP": 8, "SCROLL_RIGHT": 18, "BAND_X": 14, "TICK": 17, "TICK_RIGHT": 4, "GLOW_X": 4, "GLOW_Y": 3,
}

# the three-parts' right ends' soft left edges (the sketch's run_x soft: 32 px on the bands, 24 on the rollers, 8 on
# the sheet's controls), in units
SOFT = {"top": 32 * FR, "foot": 32 * FR, "mroll_top": 24 * FR, "mroll_bot": 24 * FR, "lroll_top": 24 * FR,
        "lroll_bot": 24 * FR, "field": 8 * FIELD_U, "zoom": 8 * ZOOM_U, "band": 8 * BAND_U, "glow": 8 * GLOW_U,
        "button_rest": 8 * BTN_U, "button_lit": 8 * BTN_U, "track": 6 * TRACK_U, "thumb": 6 * THUMB_U}


def scaled_lay():
    out = {}
    for k, v in LAY.items():
        if k in ("mroll_top", "mroll_bot", "lroll_top", "lroll_bot"):
            v = tuple(x * FR for x in v)
        out[k] = tuple(r3(x) for x in v) if isinstance(v, tuple) else r3(v)
    return out


# ------------------------------------------------------------------------------------------------------------- build
HEADER = """--------------------------------------------------------------------------------
-- MelloUI Book - the map's numbers (2.1.116). Made by Tools/make_book_map.py from the cut pieces of the approved
-- sketch (docs/plans/map-oldschool.md): do not edit by hand, run the tool again.
--   pieces[name] = { x0, y0, x1, y1, w, h }   map.tga (size: atlas): its px box, its drawn size (UI units)
--   strips[name] = { v0, v1, period, h }      map_strips.tga (size: strips_size): its rows, its repeat's width and
--                                             its height (units); u past 1 is the next copy (REPEAT across)
--   small[name]                               the same in map_strips_small.tga (size: small_size)
--   rails[name] = { u0, u1, w, period }       map_rails.tga (size: rails_size): its columns, its width and its
--                                             repeat's height (units; REPEAT down)
--   tiles[name] = { w, h }                    map_stone / map_paper / map_scroll.tga, one copy's size (units)
--   lay                                       where the window's parts are (units; BookMap.lua reads them)
--   G                                         the chrome round the map (MelloUI_Map's Map.lua reads it)
--   LG                                        the Layers page's rows (MelloUI_Map's MapQuestLog.lua reads it)
--   soft[name]                                a three-part's right end's soft left edge (units): the middle runs
--                                             under it so far
--------------------------------------------------------------------------------
local _, ns = ...
ns.MapBookData = """


def build():
    files, data = {}, {}
    pieces = fixed_pieces()
    atlas, boxes = pack(pieces, (1024, 512))
    files[os.path.join(OUT_DIR, "map.tga")] = tga(atlas)
    data["atlas"] = (1024, 512)
    data["pieces"] = {n: (*boxes[n], r3(pieces[n][1][0]), r3(pieces[n][1][1])) for n in boxes}
    s, rows = strips(STRIPS, STRIP_W)
    files[os.path.join(OUT_DIR, "map_strips.tga")] = tga(s)
    data["strips_size"] = (s.shape[1], s.shape[0])
    data["strips"] = {n: (v[0], v[1], r3(v[2]), r3(v[3])) for n, v in rows.items()}
    s, rows = strips(SMALL, SMALL_W)
    files[os.path.join(OUT_DIR, "map_strips_small.tga")] = tga(s)
    data["small_size"] = (s.shape[1], s.shape[0])
    data["small"] = {n: (v[0], v[1], r3(v[2]), r3(v[3])) for n, v in rows.items()}
    r, cols = rails()
    files[os.path.join(OUT_DIR, "map_rails.tga")] = tga(r)
    data["rails_size"] = (r.shape[1], r.shape[0])
    data["rails"] = {n: (v[0], v[1], r3(v[2]), r3(v[3])) for n, v in cols.items()}
    tiles = {}
    for name, src, w, h in (("stone", "stone_tile", 512, 512), ("paper", "msheet_tile", 512, 512),
                            ("scroll", "lsheet_tile", 256, 512)):
        t, (tw, th) = tile(src, w, h)
        files[os.path.join(OUT_DIR, "map_%s.tga" % name)] = tga(t)
        tiles[name] = (r3(tw), r3(th))
    data["tiles"] = tiles
    data["lay"] = scaled_lay()
    data["G"] = {k: r3(v) for k, v in G.items()}
    data["LG"] = LG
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


if __name__ == "__main__":
    main()
