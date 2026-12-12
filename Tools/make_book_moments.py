"""
The moments' art (2.1.117, the design overhaul: docs/plans/design-overhaul.md, docs/plans/hud-moments-feed.md; the
brain's GO for concept sheet 5, 2026-12-08). ChatGPT's paintings used as made: nothing is drawn here, every piece is
cut out of a master (BuildData/masters/gilded_chronicle/production), brought to the size it has in the game and
packed.

  - banner_quest.tga: the quest moments' banner (the order MOM1, moment_banner_empty): the crimson cloth over the
    parchment plate, its hanging cloth and brass finials -- whole, as Kit.BookMoments lays it (its two ends whole,
    whole copies of its even middle between them).
  - banner_level.tga: the level line's banner (MOM2, moment_level_banner_empty): the oxblood band in its brass rims,
    its hanging cloth and finials.
  - parts.tga: the medallions and marks (MOM3, moment_medals): the crimson and the green medallion, the laurel's
    gold disc, the "!" and the tick, each whole in its square. With them the feed's pieces (the user's answer "As
    concept", 2026-12-08): the brass icon frame (FED1, feed_band_frame) whole, and once more as its ring alone -- the
    dark well cut out (its pixels made clear, the brass and the corner rivets as painted) so an item's icon lies
    between the two -- the coin pile, the shield, the XP badge and the gold, silver and copper coin (FED2, feed_icons).
  - feed_band.tga: the feed line's band (FED1B, feed_band_take2): the dark slate with its two gold rules, whole.
  - ring_base / ring_dim / ring_lit / ring_clamp.tga and progress.tga: the progress and objective moments' ring
    (MOP1; the orders PRG1, PRG1B, PRG2: progress_parts_take1, progress_parts_lit_take1, progress_ribbon_take1), the
    count's plate, the ribbon, the tick badge, and the well's five emblems (PRG3, objective_emblems_take1).
  - Media/MomentsBook.lua: their numbers (ns.MomentsBookData).

    python Tools/make_book_moments.py             write them (MelloUI_Oldschool/Media/Moments/, Media/MomentsBook.lua)
    python Tools/make_book_moments.py --check     exit 1 unless every file is up to date
"""
import io
import os
import sys

import numpy as np
from PIL import Image

from make_book_backpack import bleed, resize
from make_book_chat import gilded
from make_book_tooltip import lua, r4
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Moments")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "MomentsBook.lua")
PAD = 2
STORE = 2.0                # stored px a unit (the art rules: about 2, judged at the drawn size)

# ----------------------------------------------------------------------------------------------------- the banners
# Master px. box: the painting with its soft edges (left, top, one past the right and the bottom); tips: the left and
# the right finial's tip; ends: where the left end stops and the right end starts (the even middle between them);
# span: two rows and the units between them in the game (measured on concept sheet 5 at 1.4 px a unit, its crop at 2.8);
# medal: the medallion's middle; room: where the words may start and where they must end; cloth / plate: that band's
# upper and lower row; file: the file's size.
BANNERS = {
    # the order MOM1: the finial's top to the tails' foot 62.5 units, the medallion's middle in from the left tip and
    # under the top as the painting has it, the words between the medallion (and 4 more) and the right tail. (Measured
    # again 2026-12-08 on sheet 5 at 1.4 px a unit: the cloth's top to the plate's foot 48 units -- the master's rows
    # 243 to 480 --, the rims' outer edges 54 -- its 233 to 496; the first measure, 52 for the whole span, drew the
    # banner a fifth smaller than the concept's, its words then crowding the cloth and the plate.)
    "quest": {
        "master": "moment_banner_empty_take1", "box": (56, 205, 2116, 540), "tips": (64, 2107),
        "ends": (420, 1770), "span": (213, 520, 62.5), "medal": (548, 331), "room": (755, 1795),
        "cloth": (243, 337), "plate": (355, 478), "file": (1024, 256),
    },
    # the order MOM2: the band (its brass rims with it) 43 units (the concept's 120 crop px), the laurel's middle 97.5
    # units in from the left tip and 5 under the band's middle, the words from the laurel (and 7 more) to 55 units in
    # from the right tip
    "level": {
        "master": "moment_level_banner_empty_take1", "box": (48, 236, 2124, 516), "tips": (56, 2116),
        "ends": (340, 1840), "span": (262, 472, 43.0), "medal": (532, 391), "room": (827, 1847),
        "cloth": (278, 454), "plate": (278, 454), "file": (1024, 128),
    },
}

# ------------------------------------------------------------------------------------------------------- the parts
# name: (master, the square's middle in master px, the square's side, what is measured (master px), its drawn size in
# units) -- a medallion or a mark whole in its square, its soft edge with it. The order MOM3; measured on the concept:
# a medallion's ring (its rivets with it) 62 units, the laurel 111 wide, the "!" 44 tall, the tick 39 wide.
PARTS = {
    "medal_quest": ("moment_medals_take1", (296.5, 253), 400, 377, 63),
    "medal_done": ("moment_medals_take1", (766.5, 253), 400, 379, 63),
    "medal_level": ("moment_medals_take1", (311, 743.5), 540, 528, 108),
    "mark_quest": ("moment_medals_take1", (800, 744.5), 340, 321, 44),     # (its height measured)
    "mark_done": ("moment_medals_take1", (1248.5, 747.5), 300, 287, 39),
    # the feed (FED1, FED2), measured on concept sheet 5's feed: the icon frame 44 units across, the coin pile 46, the
    # shield 42, the XP badge 43.5, a coin in the money line 18 (beside the concept's text of about 17)
    "feed_frame": ("feed_band_frame_take1", (768, 680.5), 344, 331, 44),
    "feed_ring": ("feed_band_frame_take1", (768, 680.5), 344, 331, 44),
    "feed_coins": ("feed_icons_take1", (285, 287), 400, 390, 46),
    "feed_shield": ("feed_icons_take1", (768, 278.5), 410, 362, 42),
    "feed_xp": ("feed_icons_take1", (1248, 273), 360, 350, 43.5),
    "coin_gold": ("feed_icons_take1", (280.5, 754.5), 310, 289, 18),
    "coin_silver": ("feed_icons_take1", (765, 753.5), 310, 292, 18),
    "coin_copper": ("feed_icons_take1", (1252, 754), 310, 290, 18),
    # a skill went up: the open book on its blue plate (the user's pick of the four, 2026-12-09: "Skill emblem: Book"),
    # its plate's width as wide as the item's frame (44 units: the concept draws no skill line)
    "feed_skill": ("feed_skill_emblems_take1", (484.5, 272), 400, 368, 44),
}
PARTS_SHEET = (512, 512)
# parts added after the sheet's first cut, laid after all the others in this order: the pieces already in the game
# keep their places (a game that has not restarted still draws the old file, and reads the new numbers after a reload)
PARTS_LATE = ("feed_skill",)
ACROSS = {name: p[4] for name, p in PARTS.items()}

# the frame's dark well (master px: left, top, one past the right and the bottom), measured from its middle out to the
# brass: the ring is the frame with the well's own pixels made clear (a near-grey dark px: red over blue by less than 25,
# no channel over 120), the icon is laid on the well between the frame and the ring
WELL = (638, 552, 899, 809)

# the feed line's band (FED1B): its painting with the soft ends (master px, as WELL), its two gold rules' rows and the
# units between them (the concept's 44); stored whole in feed_band.tga
FEED_BAND = {"master": "feed_band_take2", "box": (26, 435, 1499, 587), "rules": (443, 578, 44.0), "file": (1024, 128)}

# ------------------------------------------------------------------------------------------- the progress ring (MOP1)
# The orders PRG1 (the ring unlit, its clamp, the tick badge, the count plate) and PRG1B (the same painting, the ring's
# channel lit), measured on the masters (px): the circles fitted to the ring's outer edge and to the well's border
# (least squares along rays clear of the four rivets): outer r 393.6, the well 297.8 round (456.1, 484.2); the channel
# between the inner rim and the outer rim from 306.8 to 366.3 (the dark run on PRG1's rays); the square's middle
# between the two circles' middles. PRG1B lies one px to the left of PRG1 (its alpha matched best moved by +1, 0).
# piece: the component of the master's alpha that holds this point (the other pieces' px left out).
RING = {
    "dim": "progress_parts_take1", "lit": "progress_parts_lit_take1", "lit_shift": (1, 0),
    "mid": (456.8, 487.9), "half": 420, "piece": (300, 150),
    "outer": 393.6, "well": (456.1, 484.2, 297.8), "channel": (306.8, 366.3), "file": 256,
    # the clamp (PRG1's, painted 166 px long, about 2.8 channels): its box, the length it is drawn at in channel
    # widths (across the channel and a little onto both rims, as the concept's), its square (room to turn whole)
    "clamp": {"box": (1117, 138, 1201, 304), "over": 1.2, "room": 1.5, "file": 64},
}

# the progress sheet (progress.tga): name -> (master, the painted box (px: the alpha's component, its soft edge left
# for EDGE), what is measured across in px, its drawn units, square). Measured on MOP1 at about 4.41 of its px a unit:
# the badge 21.5 across, the count plate 71.5 wide, the ribbon 182.5 from finial tip to tip (PRG2's tips at 67 and
# 2011, its rod's rows 179 to 224 at its middle). A square piece is laid by Kit.BookMoments.Piece, a wide one by Wide.
PROGRESS = {
    "prog_badge": ("progress_parts_take1", (1054, 370, 1264, 584), 210, 21.5, True),
    "prog_plate": ("progress_parts_take1", (837, 654, 1483, 870), 646, 71.5, False),
    "prog_ribbon": ("progress_ribbon_take1", (67, 114, 2011, 631), 1944, 182.5, False),
    # (PRG3, the well's picture where the game gives none) each a dark slate disc about 444 px across with its gold
    # relief, measured across the disc and drawn as the progress ring's well (61.3 units) and the little past it the
    # picture is laid (x 1.03): 63 units
    "emblem_kill": ("objective_emblems_take1", (48, 36, 491, 486), 444, 63, True),
    "emblem_use": ("objective_emblems_take1", (544, 36, 988, 485), 444, 63, True),
    "emblem_explore": ("objective_emblems_take1", (1039, 36, 1483, 486), 444, 63, True),
    "emblem_loot": ("objective_emblems_take1", (49, 544, 493, 991), 444, 63, True),
    "emblem_quest": ("objective_emblems_take1", (542, 543, 987, 992), 444, 63, True),
}
PROGRESS_SHEET = (512, 512)
EDGE = 6
RIBBON_ROD = (179, 224)


def tga(a):
    buf = io.BytesIO()
    Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8), "RGBA").save(buf, format="TGA")
    return buf.getvalue()


def padded(a):
    return np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")


def banner(key):
    """(the banner's file, its numbers as Kit.BookMoments reads them)"""
    d = BANNERS[key]
    m = gilded(os.path.join(PROD, d["master"] + ".png"))
    x0, y0, x1, y1 = d["box"]
    st, sf, su = d["span"]
    unit = su / float(sf - st)                          # units a master px
    k = STORE * unit                                    # stored px a master px
    W, H = d["file"]
    w, h = round((x1 - x0) * k), round((y1 - y0) * k)
    assert w <= W and h <= H, "the %s banner is larger than its file" % key
    out = np.zeros((H, W, 4), np.float32)
    out[:h, :w] = resize(m[y0:y1, x0:x1], w, h)
    out = bleed(out)

    def X(v):
        return r4((v - x0) * k)

    def U(v):
        return r4(v * unit)

    tl, tr = d["tips"]
    ea, eb = d["ends"]
    mx, my = d["medal"]
    rl, rr = d["room"]
    data = {
        "file": key == "quest" and "banner_quest" or "banner_level", "size": d["file"],
        "rows": (0, h), "tips": (X(tl), X(tr)), "ends": (X(ea) - X(tl), X(tr) - X(eb)),
        "h": U(y1 - y0),
        # in units from the left tip and the top: the medallion's middle, the words' room (from the left tip, in from
        # the right tip), the cloth's and the plate's upper and lower row
        "medal": (U(mx - tl), U(my - y0)), "room": (U(rl - tl), U(tr - rr)),
        "cloth": (U(d["cloth"][0] - y0), U(d["cloth"][1] - y0)),
        "plate": (U(d["plate"][0] - y0), U(d["plate"][1] - y0)),
    }
    return out, data


def square(m, mid, side):
    x0, y0 = int(round(mid[0] - side / 2.0)), int(round(mid[1] - side / 2.0))
    assert x0 >= 0 and y0 >= 0 and x0 + side <= m.shape[1] and y0 + side <= m.shape[0], "a square runs off its master"
    return m[y0:y0 + side, x0:x0 + side].copy()


def pack(P, size, late=()):
    """the parts on shelves, the tallest first, then `late` in its order; -> the sheet and each part's box"""
    W, H = size
    atlas = np.zeros((H, W, 4), np.float32)
    boxes = {}
    x = y = shelf = 0
    order = sorted((n for n in P if n not in late), key=lambda n: (-P[n].shape[0], n)) + [n for n in late if n in P]
    for nm in order:
        a = P[nm]
        h, w = a.shape[:2]
        if x + w + 2 * PAD > W:
            x, y, shelf = 0, y + shelf, 0
        assert y + h + 2 * PAD <= H, "the parts do not fit their sheet (at %s)" % nm
        atlas[y:y + h + 2 * PAD, x:x + w + 2 * PAD] = padded(a)
        boxes[nm] = (x + PAD, y + PAD, x + PAD + w, y + PAD + h)
        x += w + 2 * PAD
        shelf = max(shelf, h + 2 * PAD)
    return atlas, boxes


def parts():
    masters = {}

    def M(name):
        if name not in masters:
            masters[name] = gilded(os.path.join(PROD, name + ".png"))
        return masters[name]

    P, meta, share = {}, {}, {}
    well = None
    for name, (master, mid, side, measured, units) in PARTS.items():
        drawn = units * side / float(measured)          # the square's drawn side
        px = max(int(round(drawn * STORE)), 2)
        sq = square(M(master), mid, side)
        if name == "feed_ring":
            # (the well cut out: its own dark px clear, the brass round it and the rivets in its corners as painted)
            x0, y0 = int(round(mid[0] - side / 2.0)), int(round(mid[1] - side / 2.0))
            wl, wt, wr, wb = WELL[0] - x0, WELL[1] - y0, WELL[2] - x0, WELL[3] - y0
            box = sq[wt:wb, wl:wr]
            dark = ((box[..., 0] - box[..., 2]) < 25) & (box[..., :3].max(axis=2) < 120)
            box[..., 3] = np.where(dark, 0, box[..., 3])
            u = units / float(measured)
            well = (r4(wl * u), r4(wt * u), r4((side - wr) * u), r4((side - wb) * u))
        P[name] = bleed(resize(sq, px, px))
        meta[name] = (drawn, drawn, 0, 0)
        share[name] = r4(measured / float(side))
    atlas, boxes = pack(P, PARTS_SHEET, PARTS_LATE)
    pieces = {}
    for name, (bx0, by0, bx1, by1) in boxes.items():
        dw, dh, ea, eb = meta[name]
        pieces[name] = (bx0, by0, bx1, by1, r4(dw), r4(dh), ea, eb)
    return atlas, pieces, share, well


def component(m, at):
    """m with every px but those of the alpha component holding `at` (and its soft edge) made clear"""
    from scipy import ndimage
    solid = m[..., 3] > 24
    lab, _ = ndimage.label(solid)
    keep = lab == lab[at[1], at[0]]
    keep = ndimage.binary_dilation(keep, iterations=6) & (m[..., 3] > 0)
    out = m.copy()
    out[..., 3] = np.where(keep, m[..., 3], 0)
    return out


def ring():
    """(the ring's files, its numbers): the base (PRG1's ring with its well), the dim and the lit ring with the well
    made clear (the well's own px inside its border, a one px soft edge), each the same square; the clamp upright in
    a square of its own"""
    d = RING
    dim = component(gilded(os.path.join(PROD, d["dim"] + ".png")), d["piece"])
    lit = gilded(os.path.join(PROD, d["lit"] + ".png"))
    sx, sy = d["lit_shift"]
    lit = np.roll(np.roll(lit, sy, 0), sx, 1)
    lit = component(lit, d["piece"])
    mx, my = d["mid"]
    hf = d["half"]
    x0, y0 = int(round(mx - hf)), int(round(my - hf))
    side = 2 * hf
    assert x0 >= 0 and y0 >= 0 and x0 + side <= dim.shape[1] and y0 + side <= dim.shape[0], "the ring runs off"
    wx, wy, wr = d["well"]
    yy, xx = np.mgrid[0:side, 0:side].astype(np.float32)
    r = np.hypot(xx + x0 + 0.5 - wx, yy + y0 + 0.5 - wy)
    clear = np.clip(r - (wr - 1.0), 0, 1)          # 0 inside the well, 1 a px past its border
    files, n = {}, d["file"]

    def cut(a, wellClear):
        sq = a[y0:y0 + side, x0:x0 + side].copy()
        if wellClear:
            sq[..., 3] = sq[..., 3] * clear
        return tga(bleed(resize(sq, n, n)))

    files["ring_base"] = cut(dim, False)
    files["ring_dim"] = cut(dim, True)
    files["ring_lit"] = cut(lit, True)
    c = d["clamp"]
    bx0, by0, bx1, by1 = c["box"]
    length = by1 - by0
    cs = int(round(length * c["room"]))
    raw = gilded(os.path.join(PROD, d["dim"] + ".png"))
    sq = np.zeros((cs, cs, 4), np.float32)
    ox, oy = (cs - (bx1 - bx0)) // 2, (cs - length) // 2
    sq[oy:oy + length, ox:ox + bx1 - bx0] = raw[by0:by1, bx0:bx1]
    files["ring_clamp"] = tga(bleed(resize(sq, c["file"], c["file"])))
    cin, cout = d["channel"]
    data = {
        "files": {"base": "ring_base", "dim": "ring_dim", "lit": "ring_lit", "clamp": "ring_clamp"},
        "share": r4(2 * d["outer"] / side), "well": r4(2 * wr / side),
        "wellAt": (r4((wx - mx) / side), r4((my - wy) / side)),
        "channel": (r4(cin / side), r4(cout / side)),
        # the clamp's square in channel widths: drawn `over` channels long
        "clamp": r4(cs / float(length) * c["over"]),
    }
    return files, data


def progress():
    """(the progress sheet, its pieces, their shares, the ribbon's rod as a share of its piece's height from its top)"""
    masters = {}
    P, meta, share = {}, {}, {}
    rod = None
    for name, (master, box, measured, units, sq) in PROGRESS.items():
        if master not in masters:
            masters[master] = gilded(os.path.join(PROD, master + ".png"))
        m = masters[master]
        x0, y0, x1, y1 = box
        # (the piece's middle; the ribbon's: its rod's)
        at = ((x0 + x1) // 2, sum(RIBBON_ROD) // 2 if name == "prog_ribbon" else (y0 + y1) // 2)
        iso = component(m, at)
        if sq:
            side = max(x1 - x0, y1 - y0) + 2 * EDGE
            mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
            cut = square(iso, (mx, my), side)
            w = h = side
        else:
            cut = iso[y0 - EDGE:y1 + EDGE, x0 - EDGE:x1 + EDGE].copy()
            h, w = cut.shape[:2]
        unit = units / float(measured)                  # units a master px
        dw, dh = w * unit, h * unit
        P[name] = bleed(resize(cut, max(2, int(round(dw * STORE))), max(2, int(round(dh * STORE)))))
        meta[name] = (dw, dh)
        share[name] = r4(measured / float(w))
        if name == "prog_ribbon":
            rod = r4(((RIBBON_ROD[0] + RIBBON_ROD[1]) / 2.0 - (y0 - EDGE)) / float(h))
    atlas, boxes = pack(P, PROGRESS_SHEET)
    pieces = {}
    for name, (bx0, by0, bx1, by1) in boxes.items():
        dw, dh = meta[name]
        pieces[name] = (bx0, by0, bx1, by1, r4(dw), r4(dh), 0, 0)
    return atlas, pieces, share, rod


def band():
    """(the feed band's file, its numbers): the painting whole at the concept's 44 units between its rules"""
    d = FEED_BAND
    m = gilded(os.path.join(PROD, d["master"] + ".png"))
    x0, y0, x1, y1 = d["box"]
    ra, rb, ru = d["rules"]
    unit = ru / float(rb - ra)
    k = STORE * unit
    W, H = d["file"]
    w, h = round((x1 - x0) * k), round((y1 - y0) * k)
    assert w <= W and h <= H, "the feed band is larger than its file"
    out = np.zeros((H, W, 4), np.float32)
    out[:h, :w] = resize(m[y0:y1, x0:x1], w, h)
    out = bleed(out)
    # where it stands solid: the first and the last column whose middle (between the rules) is 0.9 of its fullest
    a = m[ra:rb, x0:x1, 3].mean(axis=0)
    solid = np.where(a >= 0.9 * a.max())[0]
    data = {
        "file": "feed_band", "size": d["file"], "px": (w, h), "w": r4((x1 - x0) * unit), "h": r4((y1 - y0) * unit),
        # in units from the painting's top: the upper and the lower rule; from its left and in from its right: where
        # it stands solid
        "rules": (r4((ra - y0) * unit), r4((rb - y0) * unit)),
        "solid": (r4(solid[0] * unit), r4((x1 - x0 - 1 - solid[-1]) * unit)),
    }
    return out, data


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the moments' art and numbers (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_moments.py (docs/plans/hud-moments-feed.md): do not edit by hand, run the tool again.
--   banners.quest (Quest Complete, Quest Accepted), banners.level (the level line, a new standing): a banner as
--     Kit.BookMoments lays it -- file, size (px of Media/Moments/<file>.tga), rows (its first and last row), tips (the
--     finials' tips), ends (the left and the right end's px from the tips, kept whole); h, the drawn height in units;
--     in units at that height from the left tip and the top: medal (the medallion's middle), room (where the words
--     may start, and how far in from the right tip they must end), cloth and plate (that band's upper and lower row).
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth (px of the file).
--   share: of a piece's own side, what is measured (a medallion's ring, a mark's own size); across: the drawn widths.
--   well: the icon frame's well (feed_frame, feed_ring), in units in from its square's left, top, right and bottom.
--   feed: the feed line's band, Media/Moments/feed_band.tga -- size (the file's px), px (the painting's), w and h
--     (its drawn units), rules (the gold rules' rows, units from its top), solid (where it stands solid: units from
--     its left, and in from its right).
--   ring: the progress ring (MOP1) -- files (Media/Moments/<file>.tga, each the same square: base the ring with its
--     well, dim and lit the ring with the well clear, clamp the brass clamp upright in a square of its own), share
--     (the ring's outer edge across, of the square's side), well (the well across, of the side), wellAt (the well's
--     middle from the square's, right and up, of the side), channel (its inner and outer radius, of the side), clamp
--     (the clamp's square in channel widths), rod (the ribbon's rod, of its piece's height from its top).
--   progress: progress.tga and its pieces (prog_badge, prog_plate, prog_ribbon; emblem_kill, emblem_use,
--     emblem_explore, emblem_loot, emblem_quest: the well's picture where the game gives none), as the parts.
--------------------------------------------------------------------------------
local _, ns = ...
ns.MomentsBookData = """


def build():
    files, log = {}, []
    data = {"banners": {}, "sheet": PARTS_SHEET, "across": ACROSS}
    for key in BANNERS:
        atlas, d = banner(key)
        files[os.path.join(OUT_DIR, d["file"] + ".tga")] = tga(atlas)
        data["banners"][key] = d
        log.append("%s: %s, %d x %d px in %d x %d" % (key, BANNERS[key]["master"], d["tips"][1] - d["tips"][0],
                                                      d["rows"][1], d["size"][0], d["size"][1]))
    atlas, pieces, share, well = parts()
    files[os.path.join(OUT_DIR, "parts.tga")] = tga(atlas)
    data["parts"], data["share"], data["well"] = pieces, share, well
    used = max(b[3] for b in pieces.values()) if pieces else 0
    log.append("parts: %d pieces, %d of %d rows used" % (len(pieces), used, PARTS_SHEET[1]))
    atlas, d = band()
    files[os.path.join(OUT_DIR, d["file"] + ".tga")] = tga(atlas)
    data["feed"] = d
    # (MOP1) the progress ring's files, the progress sheet
    rfiles, rd = ring()
    for name, blob in rfiles.items():
        files[os.path.join(OUT_DIR, name + ".tga")] = blob
    atlas, pieces, pshare, rod = progress()
    rd["rod"] = rod
    data["ring"] = rd
    files[os.path.join(OUT_DIR, "progress.tga")] = tga(atlas)
    data["progress"] = {"sheet": PROGRESS_SHEET, "parts": pieces}
    data["share"].update(pshare)
    log.append("ring: %s / %s, %d px squares; the clamp %d px; progress: %d pieces, %d of %d rows used" % (
        RING["dim"], RING["lit"], RING["file"], RING["clamp"]["file"], len(pieces),
        max(b[3] for b in pieces.values()), PROGRESS_SHEET[1]))
    log.append("feed band: %s, %d x %d px in %d x %d, %.1f x %.1f units, solid from %.1f to %.1f in" % (
        FEED_BAND["master"], d["px"][0], d["px"][1], d["size"][0], d["size"][1], d["w"], d["h"], d["solid"][0],
        d["solid"][1]))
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
