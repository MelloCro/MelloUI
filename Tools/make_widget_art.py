"""
Build the widget column's two textures (0.16.0; Core/Reminders.lua, "The
column": Voice Over and the other widgets, the user's picked look of
2026-09-29, docs/plans/next-update-refs/voiceover_widget_picked.jpg):

    Textures/ProgressRing.tga    the gold ring round a widget's face that
                                 fills clockwise as its time runs (drawn by
                                 a Cooldown frame's swipe, SetSwipeTexture,
                                 so the engine animates it: no Lua per frame)
    Textures/WidgetGlyphs.tga    the small buttons' glyphs (pause, play,
                                 skip, stop, list, lock, unlock, check,
                                 cross, the way, reply), one 32 px cell each
    Textures/MapDot.tga          (0.19.5) the Quest List's objective places
                                 on the zoomed-in world map: a white dot in
                                 a BLACK ring, one piece (the user,
                                 2026-10-06: "colored dots with black
                                 outline"; two round masks stacked at 10 px
                                 were blurred) -- tinted, the white takes the
                                 palette's colour and the ring stays black
    Textures/QuestAreaEdge.tga   (1.2.0) the quest areas' edge (Core/QuestAreas.lua; the user's look A of
                                 BuildData/output/animation_previews/map_marks.html): ONE picture across a
                                 Line's thickness -- a dark casing, the WHITE core, the casing, the same both
                                 ways (no Line's way matters, the joints close) -- tinted gold (the casing
                                 stays black)
    Textures/QuestAreaGlow.tga   (1.2.0) the areas' glow: a soft white dab (a Gaussian), a row of them inside
                                 the edge overlapping into one band with no seams
    Textures/GildedRim.tga       (1.2.0) MelloUI's gold rim round a bar (Core/Widgets.lua W.RimArt; the user's
                                 pick A of BuildData/output/animation_previews/prd_looks.html, the Personal
                                 Display): a nine-slice -- a rounded rail, a dark casing either side of WHITE
                                 metal lit from above (the top rail 1, the sides RIM_SIDE, the bottom darker),
                                 a soft shade under the top rail inside -- tinted the palette's selectedTrim
                                 (the casings and the shade stay black)
    Textures/DungeonInfoStar.tga     (1.2.0) Dungeon Info's star (MelloUI_DungeonInfo; the loot roll row's badge,
                                 Core/Reminders.lua): two 64 px cells, a filled star (an item on your list) and its
                                 outline (one not), WHITE lit from above in a black casing, tinted selectedTrim

Both are WHITE where they draw, their alpha the picture, so the game tints
them with a palette colour (the ring with selectedTrim, its dim track with
innerPanel; a glyph with text): every palette gets them in its own colours.

The ring (128 x 128): a band from RING_IN to RING_OUT of the half-width.
Its colour channels carry the metal's relief: bright along the band's
middle, falling to EDGE at both sides (the kit art rule: a rail keeps its
dark edge lines, its shadow), so a gold tint reads as a gilt rim with dark
edges. Drawn by the swipe over a frame RING_FRAME times the face's size,
the band lies just outside the face's round rim.

The glyphs (256 x 192: 8 x 6 cells of 32 px; 8 x 4 until 1.2.4, in GLYPHS order, left to right,
top row first; 0.17.0 grew it from 8 x 2 for the chat column's buttons):
drawn at 8 times the size with PIL and averaged down, so their edges are
smooth at any size. Cell 15 stays empty on purpose: the whisper window's
Report link draws that cell (MelloUI_Chat/Chat.lua REPORT_LINK), a clickable
area with nothing in it.

Writes the TGA masters (MelloUI-BuildData/masters/Media/Textures/,
Tools/paths.py) and byte copies into the addon's Media/Textures/ so they
ship at once; `texture_pack.py ship` keeps them as their masters' bytes
(STAY_TGA: smooth alpha ramps, DXT bands them). Deterministic: the same
script gives the same bytes.

    python Tools/make_widget_art.py            write them
    python Tools/make_widget_art.py --check    exit 1 unless all are up to date
"""
import hashlib
import io
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from paths import ADDON_MEDIA, master

RING_NAME = ("Textures", "ProgressRing.tga")
DOT_NAME = ("Textures", "MapDot.tga")
DOT_SIZE = 32                 # the map dot's texture (drawn at about 10 px)
DOT_FILL, DOT_OUT = 0.60, 0.94   # the white dot to DOT_FILL of the half-width, the black ring to DOT_OUT
GLYPH_NAME = ("Textures", "WidgetGlyphs.tga")
EDGE_NAME = ("Textures", "QuestAreaEdge.tga")
EDGE_W, EDGE_H = 8, 8             # u along the line, v across it: drawn about 7 px thick, so about one texel a
                                  # pixel (the client draws addon art bilinear with no mipmaps: a profile of more
                                  # rows than pixels would be read one row in four and shimmer -- the icons' lesson)
# the edge's profile across the Line, shares of its thickness from one side (the same from the other): clear to
# CASE, the casing to CORE, the core in the middle (drawn 7 px: the core 2 px, a casing 1.7 px each side)
EDGE_CASE, EDGE_CORE = 0.12, 0.36
EDGE_CASE_A = 0.60                # the casing's alpha
GLOW_NAME = ("Textures", "QuestAreaGlow.tga")
GLOW_SIZE, GLOW_SIGMA = 32, 0.36  # the dab, its Gaussian's spread (shares of the half-width: about 0.02 at the rim)
RIM_NAME = ("Textures", "GildedRim.tga")
RIM_SIZE, RIM_CORNER = 32, 7      # the texture, its nine-slice corners (W.RimArt's RIM_CORNER): the outer radius
RIM_RAIL = 4                      # the rail, texels from the outside (W.RimArt's RIM_RAIL): drawn about 2.7 UI px,
                                  # so about one texel a pixel (no mipmaps: the icons' lesson)
RIM_CASE = 1.0                    # the dark casing either side of the metal (texels), its alpha
RIM_CASE_A = 0.80
RIM_SIDE, RIM_LIGHT = 0.72, 0.28  # the metal lit from above: RIM_SIDE + RIM_LIGHT * its face's upward share
RIM_SHADE, RIM_SHADE_A = 3.0, 0.30   # the soft shade inside under the top rail: its depth (texels), its strength

STAR_NAME = ("Textures", "DungeonInfoStar.tga")
STAR_CELL, STAR_R, STAR_IN = 64, 0.44, 0.47   # a cell; the star's points (shares of the cell), its inner corners
STAR_CASE, STAR_LINE = 0.075, 0.085           # the black casing round it, the outline star's white line (cell shares)

RING_SIZE = 128
RING_IN, RING_OUT = 0.870, 0.985   # the band, shares of the half-width
RING_FRAME = 1.16                  # the swipe's frame against the face (Core/Reminders.lua RING_FRAME)
EDGE = 0.30                        # the band's edge brightness (its middle: 1)
SUPER = 4

CELL = 32
BIG = 8                            # drawn at CELL * BIG, averaged down
GLYPHS = ("pause", "play", "skip", "stop", "list", "padlock", "padlockOpen", "check",
          "cross", "way", "reply", "friend", "invite", "ignore", "report", None,
          # (0.17.0: the chat's own buttons, the game's column dressed -- the user's pick C of
          # BuildData/output/chat_menu_sketch: the chat menu, Channels, Friends)
          "chat", "channels", "friends",
          # (0.17.0: Combat Text's feed, a small mark per kind -- the user's sketch combat_text_looks:
          # a hit taken, a heal, a proc or notice, an avoided blow, a resource gained)
          "hit", "heal", "proc", "avoid", "gain",
          # (0.17.0: the damage meter -- the user's pick, meter_sketch/meter_three_values: this fight's
          # DPS, this run's, and the Fight History's chat button, a rising bar chart)
          "sword", "hourglass", "chart",
          # (0.18.2: the Discard button on the bag and loot windows -- the user's pick A of
          # BuildData/output/discard_sketch: a bin on the Sort button's cog plate)
          "bin",
          # (0.19.5: the Quest List's objective marks, one mark per kind -- the user's pick, C's behaviour with D's
          # marks of BuildData/output/objective_marks_sketch: a bag to collect, a cog to use, a flag to explore; the
          # sword to kill is the meter's)
          "bag", "cog", "flag",
          # (1.2.4: Edit Layout's dock and Elements picker -- the user's pick A + C's settings panel of
          # BuildData/output/editlayout_dock_sketch: the dock's toggles, its buttons, the picker's rows)
          "grid", "magnet", "moon", "crosshair", "layers", "keys", "reset", "question",
          "eye", "eyeOff", "solo", "search", "pin",
          # (2.1.24: the chat's Copy Chat button -- the user's pick B of BuildData/output/copychat_tracked_sketch, shown
          # on hover; a picture of the icon set can take its place later)
          "copy",
          # (2.1.117: the Quest Tracker's fold on the Book's round button -- the drawing's chevron, pointing up)
          "chevron")


def smootherstep(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * t * (t * (t * 6 - 15) + 10)


def ring():
    n = RING_SIZE * SUPER
    c = (np.arange(n) + 0.5) / n * 2.0 - 1.0
    r = np.sqrt(c[None, :] ** 2 + c[:, None] ** 2)
    aa = 1.5 / RING_SIZE   # a texel and a half of soft edge
    a = smootherstep((r - RING_IN) / aa + 0.5) * (1.0 - smootherstep((r - RING_OUT) / aa + 0.5))
    mid = (RING_IN + RING_OUT) / 2
    half = (RING_OUT - RING_IN) / 2
    t = np.clip(np.abs(r - mid) / half, 0.0, 1.0)
    # the relief: a soft round top, dark lines at both edges
    light = EDGE + (1.0 - EDGE) * (1.0 - smootherstep((t - 0.25) / 0.75))
    a = a.reshape(RING_SIZE, SUPER, RING_SIZE, SUPER).mean(axis=(1, 3))
    light = light.reshape(RING_SIZE, SUPER, RING_SIZE, SUPER).mean(axis=(1, 3))
    img = np.zeros((RING_SIZE, RING_SIZE, 4), np.uint8)
    v = np.clip(light * 255 + 0.5, 0, 255).astype(np.uint8)
    img[..., 0] = v
    img[..., 1] = v
    img[..., 2] = v
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    return img


def glyph(name):
    s = CELL * BIG
    im = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(im)
    k = s / 32.0   # glyph units: a 32-unit cell

    def P(*pts):
        return [(x * k, y * k) for x, y in pts]

    def box(x0, y0, x1, y1, r=0):
        d.rounded_rectangle((x0 * k, y0 * k, x1 * k, y1 * k), radius=r * k, fill=255)

    def line(pts, w):
        d.line(P(*pts), fill=255, width=int(w * k), joint="curve")
        for x, y in pts:   # round caps
            d.ellipse(((x - w / 2) * k, (y - w / 2) * k, (x + w / 2) * k, (y + w / 2) * k), fill=255)

    if name == "pause":
        box(9, 7, 14, 25, 1.2)
        box(18, 7, 23, 25, 1.2)
    elif name == "play":
        d.polygon(P((10, 6.5), (25.5, 16), (10, 25.5)), fill=255)
    elif name == "skip":
        d.polygon(P((7.5, 7), (19.5, 16), (7.5, 25)), fill=255)
        box(20.5, 7, 24.5, 25, 1)
    elif name == "stop":
        box(8, 8, 24, 24, 2.5)
    elif name == "list":
        for y in (9, 16, 23):
            d.ellipse(((6.5) * k, (y - 2) * k, (10.5) * k, (y + 2) * k), fill=255)
            box(13, y - 1.7, 26, y + 1.7, 1.5)
    elif name in ("padlock", "padlockOpen"):
        box(8, 14, 24, 27, 2.5)
        # the shackle: a thick arch, open (lifted to the right) when unlocked
        w = 3.2
        x0, x1 = (11, 21) if name == "padlock" else (15, 25)
        top = 5 if name == "padlock" else 3
        d.arc((x0 * k, top * k, x1 * k, (top + 11) * k), 180, 360, fill=255, width=int(w * k))
        box(x0, top + 5, x0 + w, 15, 0)
        # (open: the lifted leg stops short of the body)
        box(x1 - w, top + 5, x1, 15 if name == "padlock" else 11, 0)
        # the keyhole
        d.ellipse((14.2 * k, 17.5 * k, 17.8 * k, 21.1 * k), fill=0)
        d.polygon(P((15.2, 20), (16.8, 20), (17.3, 24), (14.7, 24)), fill=0)
    elif name == "check":
        line([(7.5, 16.5), (13.5, 22.5), (24.5, 9.5)], 3.6)
    elif name == "cross":
        line([(9, 9), (23, 23)], 3.6)
        line([(23, 9), (9, 23)], 3.6)
    elif name == "way":
        # a map pin: a round head over a point, a hole in the head
        d.ellipse((8 * k, 4.5 * k, 24 * k, 20.5 * k), fill=255)
        d.polygon(P((9.3, 16), (22.7, 16), (16, 28)), fill=255)
        d.ellipse((12.8 * k, 9.3 * k, 19.2 * k, 15.7 * k), fill=0)
    elif name == "reply":
        box(5, 7, 27, 21, 4.5)
        d.polygon(P((9, 19), (15, 19), (8, 27)), fill=255)
    # (0.16.0, the whisper window's header, user 2026-09-30: add friend, invite, ignore, report)
    elif name in ("friend", "ignore"):
        # a person: the head and the shoulders
        d.ellipse((7 * k, 5 * k, 15 * k, 13 * k), fill=255)
        d.pieslice((4 * k, 14 * k, 18 * k, 30 * k), 180, 360, fill=255)
        if name == "friend":
            line([(23.5, 10), (23.5, 20)], 3.4)
            line([(18.5, 15), (28.5, 15)], 3.4)
        else:
            # a "no" sign over the shoulder
            d.ellipse((16 * k, 14 * k, 29 * k, 27 * k), fill=0)
            d.ellipse((17 * k, 15 * k, 28 * k, 26 * k), outline=255, width=int(2.6 * k))
            line([(19.3, 23.7), (25.7, 17.3)], 2.6)
    elif name == "invite":
        # two people and a plus: a group
        for ox in (0, 8):
            d.ellipse(((5 + ox) * k, 7 * k, (11 + ox) * k, 13 * k), fill=255)
            d.pieslice(((3 + ox) * k, 14 * k, (13 + ox) * k, 27 * k), 180, 360, fill=255)
        line([(25.5, 14), (25.5, 24)], 3.2)
        line([(20.5, 19), (30.5, 19)], 3.2)
    elif name == "report":
        # a flag on its pole
        line([(9, 5), (9, 27)], 3.2)
        d.polygon(P((10, 5.5), (25, 10), (10, 15.5)), fill=255)
    elif name == "chat":
        # a speech bubble with three dots (the chat menu; Reply's bubble has none)
        box(4.5, 6, 27.5, 21.5, 5)
        d.polygon(P((9, 19.5), (15.5, 19.5), (8, 27.5)), fill=255)
        for x in (10.5, 16, 21.5):
            d.ellipse(((x - 2) * k, 11.8 * k, (x + 2) * k, 15.8 * k), fill=0)
    elif name == "channels":
        # a hash: two leaning uprights, two bars (the channels)
        line([(13.5, 6), (11, 26)], 3.2)
        line([(21.5, 6), (19, 26)], 3.2)
        line([(7, 12.5), (26, 12.5)], 3.2)
        line([(6, 19.5), (25, 19.5)], 3.2)
    elif name == "friends":
        # two people: one behind, one in front with a gap round it
        d.ellipse((17 * k, 4.5 * k, 25 * k, 12.5 * k), fill=255)
        d.pieslice((14 * k, 13.5 * k, 28 * k, 29 * k), 180, 360, fill=255)
        d.ellipse((5 * k, 6.5 * k, 15.5 * k, 17 * k), fill=0)
        d.pieslice((1.5 * k, 16 * k, 19 * k, 33.5 * k), 180, 360, fill=0)
        d.ellipse((6.5 * k, 8 * k, 14 * k, 15.5 * k), fill=255)
        d.pieslice((3 * k, 17.5 * k, 17.5 * k, 33 * k), 180, 360, fill=255)
    elif name == "hit":
        # a hit taken: a point, upwards
        d.polygon(P((16, 4), (28, 27), (4, 27)), fill=255)
    elif name == "heal":
        # a heal: a plus
        box(12.5, 4, 19.5, 28, 1.5)
        box(4, 12.5, 28, 19.5, 1.5)
    elif name == "proc":
        # a proc or a notice: a four-pointed star
        d.polygon(P((16, 2), (19.5, 12.5), (30, 16), (19.5, 19.5), (16, 30), (12.5, 19.5), (2, 16), (12.5, 12.5)), fill=255)
    elif name == "avoid":
        # a blow avoided: a ring
        d.ellipse((4.5 * k, 4.5 * k, 27.5 * k, 27.5 * k), outline=255, width=int(3.6 * k))
    elif name == "gain":
        # a resource gained: a drop
        d.ellipse((7.5 * k, 12 * k, 24.5 * k, 29 * k), fill=255)
        d.polygon(P((16, 2.5), (24, 17), (8, 17)), fill=255)
    elif name == "sword":
        # this fight: a sword, point up-right (the blade, the guard, the grip)
        line([(11.5, 20.5), (26, 6)], 4)
        d.polygon(P((26.5, 3.5), (28.5, 5.5), (27.5, 8)), fill=255)
        line([(6.5, 17.5), (14.5, 25.5)], 3.4)
        line([(10, 22), (5.5, 26.5)], 3.6)
    elif name == "hourglass":
        # this run: an hourglass, two caps and two bulbs
        box(7, 3.5, 25, 7.5, 1.5)
        box(7, 24.5, 25, 28.5, 1.5)
        d.polygon(P((9, 7), (23, 7), (17.6, 16), (23, 25), (9, 25), (14.4, 16)), fill=255)
        d.polygon(P((12.2, 9.5), (19.8, 9.5), (16, 14)), fill=0)
    elif name == "chart":
        # the Fight History: three bars rising, on a base line
        box(5, 17, 10.5, 25.5, 1)
        box(13.25, 11, 18.75, 25.5, 1)
        box(21.5, 5, 27, 25.5, 1)
        box(3.5, 26.5, 28.5, 29, 1)
    elif name == "bin":
        # Discard: a bin -- its handle, the lid, the body narrowing down, three slots cut in it
        box(12, 3, 20, 7.5, 1.6)
        d.rounded_rectangle((14 * k, 4.8 * k, 18 * k, 7.5 * k), radius=0.6 * k, fill=0)
        box(5, 7, 27, 10.5, 1.2)
        d.polygon(P((7.5, 12.5), (24.5, 12.5), (22.6, 29), (9.4, 29)), fill=255)
        for x in (12.4, 16, 19.6):
            d.rounded_rectangle(((x - 0.95) * k, 15.5 * k, (x + 0.95) * k, 26 * k), radius=0.9 * k, fill=0)
    elif name == "bag":
        # collect: a sack -- its full body, the neck gathered by a tie, the cloth flaring out above it
        d.ellipse((5 * k, 11.5 * k, 27 * k, 30 * k), fill=255)
        d.polygon(P((10.5, 14), (21.5, 14), (19, 9.5), (13, 9.5)), fill=255)
        d.rounded_rectangle((11 * k, 8.4 * k, 21 * k, 10.8 * k), radius=1.2 * k, fill=0)
        d.polygon(P((13, 8.6), (19, 8.6), (24, 3.5), (20, 4.6), (16, 2.8), (12, 4.6), (8, 3.5)), fill=255)
    elif name == "cog":
        # use: a cog -- eight teeth round a wheel, a hole in its middle
        for i in range(8):
            a = i * math.pi / 4
            cx, cy = 16 + 11 * math.cos(a), 16 + 11 * math.sin(a)
            ux, uy = math.cos(a), math.sin(a)
            vx, vy = -uy, ux
            w, h = 2.6, 3.2
            d.polygon(P((cx - vx * w - ux * h, cy - vy * w - uy * h), (cx + vx * w - ux * h, cy + vy * w - uy * h),
                        (cx + vx * w * 0.8 + ux * h, cy + vy * w * 0.8 + uy * h),
                        (cx - vx * w * 0.8 + ux * h, cy - vy * w * 0.8 + uy * h)), fill=255)
        d.ellipse((6 * k, 6 * k, 26 * k, 26 * k), fill=255)
        d.ellipse((12 * k, 12 * k, 20 * k, 20 * k), fill=0)
    elif name == "flag":
        # explore: a flag on its pole, the cloth waving
        line([(8.5, 4.5), (8.5, 28.5)], 3.2)
        d.polygon(P((10, 5), (16, 3.5), (22, 6), (27.5, 5), (27.5, 16.5), (22, 17.5), (16, 15), (10, 16.5)), fill=255)
    elif name == "grid":
        # the grid: a frame and two lines each way
        d.rounded_rectangle((4.5 * k, 4.5 * k, 27.5 * k, 27.5 * k), radius=2.5 * k, outline=255, width=int(2.6 * k))
        for at in (12.2, 19.8):
            box(at - 1.15, 5, at + 1.15, 27)
            box(5, at - 1.15, 27, at + 1.15)
    elif name == "magnet":
        # snap: a horseshoe magnet, poles up, their caps cut off by a line
        d.arc((5 * k, 7.5 * k, 27 * k, 29.5 * k), 0, 180, fill=255, width=int(5.4 * k))
        box(5, 4, 10.4, 19)
        box(21.6, 4, 27, 19)
        d.rectangle((4 * k, 8.6 * k, 28 * k, 10.2 * k), fill=0)
    elif name == "moon":
        # dim the world: a crescent moon
        d.ellipse((4 * k, 4 * k, 28 * k, 28 * k), fill=255)
        d.ellipse((11 * k, 0.5 * k, 33 * k, 22.5 * k), fill=0)
    elif name == "crosshair":
        # coordinates: a ring with four ticks out of it and a dot in its middle
        d.ellipse((7.5 * k, 7.5 * k, 24.5 * k, 24.5 * k), outline=255, width=int(2.6 * k))
        for (x0, y0, x1, y1) in ((16, 2.5, 16, 9), (16, 23, 16, 29.5), (2.5, 16, 9, 16), (23, 16, 29.5, 16)):
            line([(x0, y0), (x1, y1)], 2.6)
        d.ellipse((13.6 * k, 13.6 * k, 18.4 * k, 18.4 * k), fill=255)
    elif name == "layers":
        # the Elements: two layers, the top one whole, the one under it its edge
        d.polygon(P((16, 3.5), (29, 10.5), (16, 17.5), (3, 10.5)), fill=255)
        line([(4, 17), (16, 23.5), (28, 17)], 2.8)
        line([(4, 23), (16, 29.5), (28, 23)], 2.8)
    elif name == "keys":
        # Keybind Mode: a keyboard, its keys and the space bar
        d.rounded_rectangle((2.5 * k, 7.5 * k, 29.5 * k, 25.5 * k), radius=3 * k, outline=255, width=int(2.4 * k))
        for row, y in ((0, 11.2), (1, 15.4)):
            for x in (7, 11.5, 16, 20.5, 25) if row == 0 else (9.25, 13.75, 18.25, 22.75):
                box(x - 1.4, y - 1.2, x + 1.4, y + 1.2, 0.4)
        box(9, 19.4, 23, 21.8, 0.8)
    elif name == "reset":
        # Reset all: an arrow going round, back to its start
        d.arc((5 * k, 5 * k, 27 * k, 27 * k), 200, 500, fill=255, width=int(3.2 * k))
        d.polygon(P((2.5, 7), (12, 7.5), (6.2, 15.8)), fill=255)
    elif name == "question":
        # how it works: a question mark
        d.arc((9 * k, 3.5 * k, 23 * k, 17.5 * k), 190, 420, fill=255, width=int(3.4 * k))
        line([(16, 16.5), (16, 20.5)], 3.4)
        d.ellipse((13.8 * k, 23.8 * k, 18.2 * k, 28.2 * k), fill=255)
    elif name in ("eye", "eyeOff"):
        # a plate shown (an open eye) or not (the eye struck through)
        d.chord((2 * k, 6 * k, 30 * k, 30 * k), 200, 340, fill=255)
        d.chord((2 * k, 2 * k, 30 * k, 26 * k), 20, 160, fill=255)
        d.chord((5.5 * k, 9 * k, 26.5 * k, 26.5 * k), 205, 335, fill=0)
        d.chord((5.5 * k, 5.5 * k, 26.5 * k, 23 * k), 25, 155, fill=0)
        d.ellipse((11 * k, 11 * k, 21 * k, 21 * k), fill=255)
        if name == "eyeOff":
            line([(5, 27), (27, 5)], 5.6)
            d.line(P((5, 27), (27, 5)), fill=0, width=int(2.2 * k))
            line([(6, 28), (28, 6)], 2.4)
    elif name == "solo":
        # shown alone: a target, its ring and its middle
        d.ellipse((3.5 * k, 3.5 * k, 28.5 * k, 28.5 * k), outline=255, width=int(2.8 * k))
        d.ellipse((10 * k, 10 * k, 22 * k, 22 * k), fill=255)
    elif name == "search":
        # find: a magnifying glass
        d.ellipse((4 * k, 4 * k, 21 * k, 21 * k), outline=255, width=int(3.2 * k))
        line([(19, 19), (27, 27)], 4.2)
    elif name == "pin":
        # keep open: a pin, its head, its collar and the point
        box(10, 3, 22, 7, 1.5)
        d.polygon(P((12, 7), (20, 7), (21, 15), (11, 15)), fill=255)
        box(7, 15, 25, 18.5, 1.2)
        line([(16, 18.5), (16, 29)], 2.4)
    elif name == "chevron":
        line([(8, 20.5), (16, 12), (24, 20.5)], 3.6)
    elif name == "copy":
        # copy: two sheets, the one behind as an outline, the front one solid with its lines cut out
        d.rounded_rectangle((12 * k, 3.5 * k, 27 * k, 21.5 * k), radius=2.5 * k, outline=255, width=int(2.6 * k))
        d.rounded_rectangle((3.6 * k, 8.1 * k, 21.4 * k, 29.4 * k), radius=3.4 * k, fill=0)
        box(5.5, 10, 19.5, 27.5, 2.5)
        for y in (15, 19, 23):
            d.rounded_rectangle((8.5 * k, (y - 0.9) * k, 16.5 * k, (y + 0.9) * k), radius=0.9 * k, fill=0)
    else:
        raise ValueError(name)
    return im.resize((CELL, CELL), Image.BOX)


def glyph_sheet():
    cols, rows = 8, 6
    sheet = np.zeros((rows * CELL, cols * CELL, 4), np.uint8)
    sheet[..., :3] = 255
    for i, name in enumerate(GLYPHS):
        if name is None:
            continue   # (an empty cell: Report's link)
        x, y = (i % cols) * CELL, (i // cols) * CELL
        sheet[y:y + CELL, x:x + CELL, 3] = np.asarray(glyph(name), np.uint8)
    return sheet


def map_dot():
    """a white dot in a black ring: alpha the whole disc, the colour white inside, black in the ring (smooth edges:
    drawn SUPER times larger and averaged down)"""
    n = DOT_SIZE * SUPER
    c = (np.arange(n) + 0.5) / n * 2.0 - 1.0
    r = np.sqrt(c[None, :] ** 2 + c[:, None] ** 2)
    aa = 1.2 / DOT_SIZE
    a = 1.0 - smootherstep((r - DOT_OUT) / aa + 0.5)
    white = 1.0 - smootherstep((r - DOT_FILL) / aa + 0.5)
    a = a.reshape(DOT_SIZE, SUPER, DOT_SIZE, SUPER).mean(axis=(1, 3))
    white = white.reshape(DOT_SIZE, SUPER, DOT_SIZE, SUPER).mean(axis=(1, 3))
    img = np.zeros((DOT_SIZE, DOT_SIZE, 4), np.uint8)
    v = np.clip(white * 255 + 0.5, 0, 255).astype(np.uint8)
    img[..., 0] = v
    img[..., 1] = v
    img[..., 2] = v
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    return img


def area_edge():
    """the quest areas' edge across a Line (rows: one side to the other, the same both ways), drawn SUPER x 4 times
    finer and averaged down: colour white in the core, black in the casing; alpha the profile"""
    n = EDGE_H * SUPER * 16
    v = (np.arange(n) + 0.5) / n
    w = np.minimum(v, 1 - v)                        # the share from the nearer side
    soft = 0.02                                     # the casing's and the core's soft edges (box-filtered to a row)
    case = smootherstep((w - EDGE_CASE) / soft + 0.5)
    core = smootherstep((w - EDGE_CORE) / soft + 0.5)
    a = np.maximum(case * EDGE_CASE_A, core)
    white = core                                    # premultiplied white (the casing black)
    a = a.reshape(EDGE_H, -1).mean(axis=1)
    white = white.reshape(EDGE_H, -1).mean(axis=1)
    col = np.where(a > 0, np.clip(white / np.maximum(a, 1e-6), 0, 1), 0.0)
    img = np.zeros((EDGE_H, EDGE_W, 4), np.uint8)
    img[..., 0] = img[..., 1] = img[..., 2] = np.clip(col * 255 + 0.5, 0, 255).astype(np.uint8)[:, None]
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)[:, None]
    return img


def area_glow():
    """the areas' glow dab: white, its alpha a Gaussian of the distance from the middle (SUPER times finer)"""
    n = GLOW_SIZE * SUPER
    c = (np.arange(n) + 0.5) / n * 2.0 - 1.0
    r2 = c[None, :] ** 2 + c[:, None] ** 2
    a = np.exp(-r2 / (2 * GLOW_SIGMA * GLOW_SIGMA)) * (r2 < 1)
    a = a.reshape(GLOW_SIZE, SUPER, GLOW_SIZE, SUPER).mean(axis=(1, 3))
    img = np.full((GLOW_SIZE, GLOW_SIZE, 4), 255, np.uint8)
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    return img


def gilded_rim():
    """the gold rim: a rounded rail round the texture's edge (its outer radius RIM_CORNER), drawn SUPER x 2 times
    finer and averaged down; white metal lit from above, black casings and the shade (colour premultiplied)"""
    k = SUPER * 2
    n = RIM_SIZE * k
    c = (np.arange(n) + 0.5) / k - RIM_SIZE / 2.0
    x, y = c[None, :], c[:, None]                   # y down: row 0 the top
    half = RIM_SIZE / 2.0 - RIM_CORNER
    qx, qy = np.abs(x) - half, np.abs(y) - half
    ox, oy = np.maximum(qx, 0), np.maximum(qy, 0)
    out = np.hypot(ox, oy)
    depth = RIM_CORNER - out - np.minimum(np.maximum(qx, qy), 0)   # from the outer edge inward
    # the face's upward share: the corners' round, the top and bottom rails straight (the sides none)
    corner = (qx > 0) & (qy > 0)
    face = np.where(corner, oy / np.maximum(out, 1e-6), (qy >= qx).astype(float))
    up = face * np.where(y < 0, 1.0, -1.0)
    metal = (depth >= RIM_CASE) & (depth < RIM_RAIL - RIM_CASE)
    case = ((depth >= 0) & (depth < RIM_CASE)) | ((depth >= RIM_RAIL - RIM_CASE) & (depth < RIM_RAIL))
    inner = depth - RIM_RAIL
    shade = (inner >= 0) & (inner < RIM_SHADE)
    a = np.zeros_like(depth)
    white = np.zeros_like(depth)
    a[metal] = 1.0
    white[metal] = RIM_SIDE + RIM_LIGHT * up[metal]
    a[case] = RIM_CASE_A
    sa = RIM_SHADE_A * np.maximum(up, 0) * (1 - inner / RIM_SHADE)
    a[shade] = sa[shade]
    a = a.reshape(RIM_SIZE, k, RIM_SIZE, k).mean(axis=(1, 3))
    white = white.reshape(RIM_SIZE, k, RIM_SIZE, k).mean(axis=(1, 3))
    col = np.where(a > 0, np.clip(white / np.maximum(a, 1e-6), 0, 1), 0.0)
    img = np.zeros((RIM_SIZE, RIM_SIZE, 4), np.uint8)
    img[..., 0] = img[..., 1] = img[..., 2] = np.clip(col * 255 + 0.5, 0, 255).astype(np.uint8)
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    return img


def star():
    """Dungeon Info's star, two cells: filled, then its outline; drawn BIG times finer and averaged down (colour
    premultiplied). White metal lit from above (RIM_SIDE + RIM_LIGHT at the top), a black casing round each"""
    from PIL import ImageDraw
    k = BIG
    n = STAR_CELL * k

    def points(r):
        out = []
        for i in range(10):
            ang = -math.pi / 2 + i * math.pi / 5
            rr = r if i % 2 == 0 else r * STAR_IN
            out.append((n / 2 + rr * math.cos(ang), n / 2 + rr * math.sin(ang) + n * 0.02))
        return out

    def cell(filled):
        a = Image.new("L", (n, n), 0)
        w = Image.new("L", (n, n), 0)
        da, dw = ImageDraw.Draw(a), ImageDraw.Draw(w)
        r = STAR_R * n
        casing = STAR_CASE * n
        da.polygon(points(r + casing), fill=int(255 * RIM_CASE_A))
        if filled:
            da.polygon(points(r), fill=255)
            dw.polygon(points(r), fill=255)
        else:
            line = STAR_LINE * n
            da.polygon(points(r), fill=255)
            dw.polygon(points(r), fill=255)
            da.polygon(points(r - line), fill=int(255 * RIM_CASE_A))
            dw.polygon(points(r - line), fill=0)
            da.polygon(points(r - line - casing), fill=0)
        aa = np.asarray(a, float) / 255
        ww = np.asarray(w, float) / 255
        shade = RIM_SIDE + RIM_LIGHT * (1 - np.linspace(0, 1, n))[:, None]   # lit from above
        lum = ww * shade                                                    # premultiplied white
        aa = aa.reshape(STAR_CELL, k, STAR_CELL, k).mean(axis=(1, 3))
        lum = lum.reshape(STAR_CELL, k, STAR_CELL, k).mean(axis=(1, 3))
        col = np.where(aa > 0, np.clip(lum / np.maximum(aa, 1e-6), 0, 1), 0.0)
        img = np.zeros((STAR_CELL, STAR_CELL, 4), np.uint8)
        img[..., 0] = img[..., 1] = img[..., 2] = np.clip(col * 255 + 0.5, 0, 255).astype(np.uint8)
        img[..., 3] = np.clip(aa * 255 + 0.5, 0, 255).astype(np.uint8)
        return img

    return np.concatenate([cell(True), cell(False)], axis=1)


def tga(img):
    buf = io.BytesIO()
    Image.fromarray(img, "RGBA").save(buf, format="TGA")
    return buf.getvalue()


def main():
    # an argument it does not know (--help, a typo) writes nothing
    bad = [a for a in sys.argv[1:] if a != "--check"]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    files = [(RING_NAME, tga(ring())), (GLYPH_NAME, tga(glyph_sheet())), (DOT_NAME, tga(map_dot())),
             (EDGE_NAME, tga(area_edge())), (GLOW_NAME, tga(area_glow())), (RIM_NAME, tga(gilded_rim())),
             (STAR_NAME, tga(star()))]
    stale = []
    for name, data in files:
        targets = [master(*name), os.path.join(ADDON_MEDIA, *name)]
        digest = hashlib.sha256(data).hexdigest()
        if "--check" in sys.argv:
            for path in targets:
                try:
                    with open(path, "rb") as f:
                        if f.read() != data:
                            stale.append(path)
                except OSError:
                    stale.append(path)
            continue
        for path in targets:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
            print("->", os.path.normpath(path))
        print(name[-1], "sha256", digest)
    if "--check" in sys.argv:
        for path in stale:
            print("stale:", os.path.normpath(path))
        print("ok" if not stale else "STALE")
        return 1 if stale else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
