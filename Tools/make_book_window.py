"""
The shared window shell's art (2.1.117, the design overhaul: docs/plans/design-overhaul.md,
docs/plans/window-shell.md). ChatGPT's paintings used as made -- the user: "i want 1-1 similatiry to the concept!",
"at full resolution the artwork looks fine, but ingame when its sized down looks way too sharp, keep that in mind".
Nothing is drawn here: every piece is cut out of a master (BuildData/masters/gilded_chronicle/production), brought to
the size it has in the game and packed.

  - frame.tga: the window's frame WHOLE (the order O1, take 2: the Merchant window of the concept's sheet 2 A,
    emptied) -- its iron rail, the brass corner brackets and straps, the crimson banner, the medallion ring and the
    close seat, the cracked stone -- as Kit.BookHud's sheet lays a painting at one density (BH.Sheet with `cols`):
    the left column (ring, bracket, the banner's left end) and the right column (the banner's right fold, the seat,
    bracket) whole, the even middle between them cut short or turned over and back for the window's width, the
    painting from its top down as far as the window goes and its own foot over the end. The right column is stored
    a second time beside the painting, its first px fading in: it lies over the middle's end, so a cut middle meets
    it without a seam.
  - parts.tga: the loose parts -- the close button at rest, lit and pressed (the shared window pieces, WINDOWP1),
    the Friends list's emblem on its dark disc (O2), and the controls Kit:BookControl lays on the game's own
    (KitBookWindow.lua; the stage 2 orders, docs/plans/window-shell.md §12): the dark and the crimson plate in four
    states (O3, window_buttons_take2), the search field, the dropdown at rest and lit, the check box empty and ticked,
    the square menu button, the list's rule and its two row lights (BANDS, laid in three across), the scroll bar's
    track and thumb (DOWNS, three down) and its arrow box (SQUARES). Each control's `share` is the part of its piece
    the game's own control covers (the rest is the painting's rim and shadow).
  - Media/WindowBook.lua: their numbers (ns.WindowBookData), with each texture's file name.

Each texture's file name carries the first 8 hex digits of its bytes' SHA-1 (frame_<hash>.tga, parts_<hash>.tga): a
sheet whose pixels or layout change is a NEW file, its old one removed, the new name in WindowBook.lua. So an update
followed by a /reload never draws the old cached pixels with the new numbers (a new file is unknown to a client started
before it, until a full restart: the art is missing then, never scrambled).

    python Tools/make_book_window.py             write them (MelloUI_Oldschool/Media/Window/, Media/WindowBook.lua)
    python Tools/make_book_window.py --check     exit 1 unless every file is up to date
"""
import hashlib
import os
import sys

import numpy as np

from make_book_backpack import bleed, resize
from make_book_chat import gilded
from make_book_loot import pack, square, tga
from make_book_tooltip import lua, r4
from paths import ADDON, MASTERS

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Window")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "WindowBook.lua")
STORE = 1.5                # a frame's stored px a unit (the user, 2026-12-07: "ingame when its sized down looks way
#                            too sharp")
PARTS_STORE = 2.0          # stored px a unit of a part's drawn size
GAP = 8                    # file px between the painting and its foot, and between it and the right column's copy
COL_FADE = 8               # master px over which the right column's copy fades in (ChatGPT's ruling: at most 8
#                            painted px for a join)

# ------------------------------------------------------------------------------------------------------- the frame
# Master px. box: the rails' outer edges (left, top, one past the right and the bottom); crop: the painting with what
# stands out past the rails (the ring, the brackets, the shadow); line: the banner's lower end (the stone under it);
# mid: from here to the foot the stone is even down its length (what a window taller than the painting repeats);
# foot: the foot's first row, `fade` rows before it fading in; cols: the left column's end and the right column's
# start (between them the painting is even across: the rails, the cloth, the stone); banner: the cloth's upper and
# lower row; ring / seat: the medallion ring's and the close seat's middle, the radius of its dark inside and of its
# brass; page: the stone's edges inside the rails; wide: the units the box is drawn wide (the density: the Friends
# list, 385 units, with the seat on its close button); file: the file's size.
FRAMES = {
    "standard": {"master": "window_frame_empty_take2", "box": (26, 170, 998, 1399), "crop": (14, 136, 1010, 1410),
                 "line": 300, "mid": 360, "foot": 1230, "fade": 40, "cols": (280, 830), "banner": (193, 272),
                 "ring": (148.0, 231.0, 72.5, 86.0), "seat": (942.0, 218.5, 32.8, 40.5),
                 "page": (52, 300, 972, 1374), "wide": 404.0, "file": (1024, 1024), "name": "frame"},
    # (the controls, stage 2) the dark list panel of sheet 6 (O6): its stone inside a slim brass-and-iron rim, laid
    # under a window's list (Kit:BookControl "inset"); no banner, ring or seat. Its rim ~19 master px, the concept's
    # ~4.5 units: `wide` so.
    "list": {"master": "window_list_dark_take1", "box": (73, 58, 1463, 966), "crop": (73, 58, 1463, 966),
             "line": 100, "mid": 160, "foot": 880, "fade": 30, "cols": (160, 1376), "page": (93, 78, 1443, 946),
             "wide": 330.0, "file": (1024, 512), "name": "list"},
    # (the small panels, §13) the same O1 painting at a second density for the small windows (Split Stack, Ready
    # Check, Colour Picker): its two columns ~100 units, its ring ~40 across (the sketch beside sheet 4: no S1)
    "small": {"master": "window_frame_empty_take2", "box": (26, 170, 998, 1399), "crop": (14, 136, 1010, 1410),
              "line": 300, "mid": 360, "foot": 1230, "fade": 40, "cols": (280, 830), "banner": (193, 272),
              "ring": (148.0, 231.0, 72.5, 86.0), "seat": (942.0, 218.5, 32.8, 40.5),
              "page": (52, 300, 972, 1374), "wide": 230.0, "file": (512, 1024), "name": "frame_small"},
    # (§13.7) the small frame without the close seat (P2, window_frame_noseat_take1; the brain, 2026-12-08: an empty
    # seat is not the concept): the banner ending in a folded tail short of the right bracket, the rail plain where the
    # seat stood -- for a small panel the game gives no close button (Kit.BookWindow takes "<which>_noseat" then).
    # Ring, banner and page as take 2's (measured on it: the same rows and edges within a px); tail: the cloth's right
    # end
    "small_noseat": {"master": "window_frame_noseat_take1", "box": (26, 170, 998, 1399),
                     "crop": (14, 136, 1010, 1410), "line": 300, "mid": 360, "foot": 1230, "fade": 40,
                     "cols": (280, 830), "banner": (193, 270), "ring": (148.0, 231.0, 72.5, 86.0), "tail": 903.0,
                     "page": (52, 300, 972, 1374), "wide": 230.0, "file": (512, 1024), "name": "frame_small_noseat"},
    # (2.1.117) the same no-seat painting at the standard density: a big window the game gives no close button (the
    # chat settings window, ChatConfigFrame: its Okay and Cancel close it)
    "standard_noseat": {"master": "window_frame_noseat_take1", "box": (26, 170, 998, 1399),
                        "crop": (14, 136, 1010, 1410), "line": 300, "mid": 360, "foot": 1230, "fade": 40,
                        "cols": (280, 830), "banner": (193, 270), "ring": (148.0, 231.0, 72.5, 86.0), "tail": 903.0,
                        "page": (52, 300, 972, 1374), "wide": 404.0, "file": (1024, 1024),
                        "name": "frame_noseat"},
    # (2.1.117, the brain: hud1's Level Up cover, hud2's dressing room side list) the bare small frame (LV1,
    # levelup_frame_take1): the iron rail with its brass strip, a brass bracket at each corner, the dark stone -- no
    # cloth, ring or seat. At the small frame's density: its rails as thick (25-31 master px, the small frame's 25-28),
    # so the box 336.25 units wide as the small frame's 972 px are 230. Measured on the master: the alpha's edges (box;
    # crop the brackets' few px past them), the stone's (page: the rails' inner dark line outside it), the brackets'
    # reach (top-left to x 127 / y 160, bottom-right from x 1405 / y 865: cols, line and foot clear of them), the
    # stone's torn top under the rail in the band
    "small_bare": {"master": "levelup_frame_take1", "box": (57, 91, 1478, 933), "crop": (53, 88, 1481, 936),
                   "line": 180, "mid": 220, "foot": 850, "fade": 30, "cols": (160, 1376),
                   "page": (82, 122, 1450, 904), "wide": 1421 * 230 / 972.0, "file": (1024, 512),
                   "name": "frame_small_bare"},
    # the confirm dialog's frame (S2, sheet 4's destroy-item question): the rail, the brackets, the stone and the
    # medallion seat at the top middle -- cut in two halves at the medallion's middle, each laid as a sheet half the
    # window wide (its own columns either side of the medallion), so the medallion stays whole in the middle at any
    # width; medal: its middle, the radius of its dark inside and of its brass (the left half carries it). One density
    # for both: 300 units across the whole box.
    "dialog_l": {"master": "window_dialog_take1", "box": (54, 244, 765, 856), "crop": (37, 117, 765, 879),
                 "line": 400, "mid": 460, "foot": 790, "fade": 30, "cols": (200, 560),
                 "medal": (764.5, 254.0, 104.0, 131.5),
                 "page": (90, 275, 765, 817), "wide": 711 * 300 / 1425.0, "file": (512, 512), "name": "dialog_l"},
    "dialog_r": {"master": "window_dialog_take1", "box": (765, 244, 1479, 856), "crop": (765, 117, 1498, 879),
                 "line": 400, "mid": 460, "foot": 790, "fade": 30, "cols": (960, 1300),
                 "page": (765, 275, 1443, 817), "wide": 714 * 300 / 1425.0, "file": (512, 512), "name": "dialog_r"},
    # the parchment card under a dialog's text (S3: sheet 4's question and Ready Check): the paper in a slim brass rim
    # (~17 master px, ~3.6 units at 300 across), laid by Kit:BookControl "card"
    # (hud2's measure, 2026-12-09: a card past the painting's 146 units -- the mail letter -- showed a dark band where
    # the page turned over: mid 260 and foot 820 lay in the paper's top and lower shading, -8.8% and -15.7% of its
    # middle's brightness.) mid and foot where the paper is even (rows 352 and 650: -0.1% and -0.6%, the shading
    # starting under them), so a longer card repeats only the even middle and the shaded foot stands at its real foot;
    # the longer foot strip needs the taller file
    "card": {"master": "window_card_take1", "box": (63, 176, 1473, 862), "crop": (63, 176, 1473, 862),
             "line": 210, "mid": 352, "foot": 650, "fade": 30, "cols": (160, 1376), "page": (80, 196, 1456, 846),
             "wide": 300.0, "file": (512, 512), "name": "card"},
}

# ------------------------------------------------------------------------------------------------------- the parts
# name: (master, the square's middle in master px, the square's side in master px, what is measured (master px) and
# its drawn size in units) -- a round piece whole in its square, its soft edge and its light with it.
WIN1 = "window_pieces_1_take1"
WIN2 = "window_pieces_2_take1"
WIN3 = "window_pieces_3_take1"
EMBLEM_FRIENDS = "window_emblem_friends_take1"
SCROLL2 = "window_scroll_take2"
PTAB2 = "window_btab_open_take2"   # (PT1 take 2) the open bottom tab, lit warm brown
HDR = "window_header_take2"   # (the shell's gaps) sheet 3's results header: the band, a column divider, the sort arrows
OWN_EMBLEMS = "own_window_emblems_take1"   # (2.1.117, minimap-opus) the own windows' five emblems, one RGB sheet
SQUARES = {
    # the close button (its brass ring 219 px across)
    "window_close_rest": (WIN1, (380.5, 155.0), 236, 219, 26.0),
    "window_close_lit": (WIN1, (763.5, 155.0), 236, 219, 26.0),
    "window_close_pressed": (WIN1, (1155.0, 155.5), 236, 219, 26.0),
    # the Friends list's emblem: its dark disc 1072 px across, drawn as the ring's dark inside
    "window_emblem_friends": (EMBLEM_FRIENDS, (621.0, 633.5), 1100, 1072, 61.0),
    # the AddOn list's (O8): its disc 1108 px across (1122 down: its lower edge a little heavier), its square at the
    # friends' share
    "window_emblem_addons": ("window_emblem_addons_take1", (621.0, 627.0), 1137, 1108, 61.0),
    # (the small panels, S4) the confirm dialog's "!" (its disc 1082 px across, 1096 down) and Split Stack's backpack
    # (1085, 1098), at the size their medallions draw them: the dialog's ~44 units, the small frame's ring ~34
    "window_emblem_alert": ("window_emblem_alert_take1", (619.5, 624.5), 1111, 1082, 44.0),
    "window_emblem_split": ("window_emblem_split_take1", (618.0, 626.5), 1114, 1085, 34.0),
    # the colour picker's colour wheel (S4c; its disc 1089 px across, 1098 down), in the small frame's ring
    "window_emblem_wheel": ("window_emblem_wheel_take1", (620.5, 626.0), 1118, 1089, 34.0),
    # (2.1.117, batch 3) the help window's question mark and the chat settings' speech scroll, in the standard ring as
    # the friends' (their discs 1084 / 1085 px across); the zone map's compass in the small frame's ring
    "window_emblem_help": ("window_emblem_help_take1", (619.5, 624.5), 1113, 1084, 61.0),
    "window_emblem_chat": ("window_emblem_chat_take1", (620.0, 624.5), 1114, 1085, 61.0),
    "window_emblem_compass": ("window_emblem_compass_take1", (621.5, 627.0), 1125, 1096, 34.0),
    # (2.1.117, minimap-opus: MelloUI's own windows, docs/plans/own-windows-book.md) ChatGPT's five emblems on one
    # sheet, RGB, the discs on a near-black ground (ROUND_CUT): Restock's sack and the road recorder's signpost in the
    # small frame's ring, Keybind Mode's key on its bar's, the copy window's quill and Fight History's swords in the
    # standard ring; each disc's middle and its diameter by its area (403.8 / 400.3 / 399.7 / 401.5 / 401.3 px), its
    # square at the friends' share
    "window_emblem_restock": (OWN_EMBLEMS, (233.7, 318.1), 414, 403.8, 34.0),
    "window_emblem_copy": (OWN_EMBLEMS, (663.1, 317.7), 411, 400.3, 61.0),
    "window_emblem_fight": (OWN_EMBLEMS, (1087.0, 317.4), 410, 399.7, 61.0),
    "window_emblem_keybind": (OWN_EMBLEMS, (1512.1, 317.3), 412, 401.5, 34.0),
    "window_emblem_road": (OWN_EMBLEMS, (1938.5, 317.6), 412, 401.3, 34.0),
    # (the controls, stage 2) a check box empty and ticked, at rest and lit (its brass square 123 px across; the lit
    # tick stands out over its top, so every square is cut round the plain box's middle)
    "window_tick_rest": (WIN3, (101.5, 593.5), 140, 123, 22.0),
    "window_tick_lit": (WIN3, (265.5, 593.5), 140, 123, 22.0),
    "window_ticked_rest": (WIN3, (430.0, 593.5), 140, 123, 22.0),
    "window_ticked_lit": (WIN3, (593.5, 593.5), 140, 123, 22.0),
    # a square button (a side tab, the Battle.net menu): the slot's brass square 155 px across, at rest and lit
    "window_square_rest": (WIN2, (168.5, 357.0), 170, 155, 40.0),
    "window_square_lit": (WIN2, (376.0, 357.0), 170, 155, 40.0),
    # a side tab (O4, its icon the game's): not selected at rest and lit, and selected (window_tabsel); the brass
    # square 402 px across
    "window_tab_rest": ("window_tabs_take2", (281.5, 503.5), 420, 402, 40.0),
    "window_tab_lit": ("window_tabs_take2", (769.0, 504.0), 420, 402, 40.0),
    "window_tabsel_rest": ("window_tabs_take2", (1255.0, 504.0), 420, 402, 40.0),
    # the scroll bar's arrow box (pointing up; turned over for down) at rest, lit, pressed and off (O5, take 2): its
    # brass square 205 px across
    "window_arrow_rest": (SCROLL2, (482.5, 753.0), 224, 205, 16.0),
    "window_arrow_lit": (SCROLL2, (744.5, 753.0), 224, 205, 16.0),
    "window_arrow_pressed": (SCROLL2, (1008.5, 753.0), 224, 205, 16.0),
    "window_arrow_off": (SCROLL2, (1269.0, 753.0), 224, 205, 16.0),
    # a column header's sort arrow pointing up and down (each triangle 59 px across)
    "window_sort_up": (HDR, (753.5, 620.5), 70, 59, 10.0),
    "window_sort_down": (HDR, (947.5, 620.5), 70, 59, 10.0),
}
# name: (master, its box in master px (soft edge, glow and all), its drawn depth in units, its two ends in master px)
# -- a long piece cut in three: its ends whole, its middle the client's to draw out. A button's four states are cut
# at one depth (the lit one's glow and all), so each lies on the button's rect the same way.
BTN2 = "window_buttons_take2"   # O3: the plates without rivets, 347 x 117 px each (the lit one's light 6 px past it)
BANDS = {
    "window_plate_dark_rest": (BTN2, (35, 364, 394, 500), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_dark_lit": (BTN2, (405, 364, 764, 500), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_dark_pressed": (BTN2, (773, 364, 1132, 500), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_dark_off": (BTN2, (1142, 364, 1501, 500), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_crimson_rest": (BTN2, (35, 533, 394, 669), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_crimson_lit": (BTN2, (405, 533, 764, 669), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_crimson_pressed": (BTN2, (773, 533, 1132, 669), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_crimson_off": (BTN2, (1142, 533, 1501, 669), 22.0 * 136 / 117.0, (50, 50)),
    # (S5) the Ready Check's green plate, its own sheet: each box round its plate as the crimson row's (7 / 6 px past its
    # sides, 10 over, 10 under)
    "window_plate_green_rest": ("window_plate_green_take1", (30, 453, 395, 589), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_green_lit": ("window_plate_green_take1", (402, 453, 766, 589), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_green_pressed": ("window_plate_green_take1", (771, 453, 1134, 589), 22.0 * 136 / 117.0, (50, 50)),
    "window_plate_green_off": ("window_plate_green_take1", (1140, 453, 1506, 589), 22.0 * 136 / 117.0, (50, 50)),
    # the dark text field (a search box), its brass box 92 px deep
    "window_field": (WIN2, (906, 305, 1455, 407), 22.0 * 102 / 92.0, (40, 40)),
    # the dropdown, at rest and lit: its brass box 95 px deep, the right end its arrow's cap
    "window_drop_rest": (WIN3, (712, 532, 1094, 640), 24.0 * 108 / 95.0, (40, 100)),
    "window_drop_lit": (WIN3, (1123, 532, 1505, 640), 24.0 * 108 / 95.0, (40, 100)),
    # a list's rule line (the loot window's: Kit.BookLoot's loot_rule)
    "window_rule": (WIN2, (123, 969, 1414, 990), 5.0, (120, 120)),
    # a list row's light: under the pointer (the pale one) and selected (the gold one)
    "window_light_hover": (WIN2, (114, 893, 1418, 942), 26.0, (220, 220)),
    "window_light_selected": (WIN2, (104, 827, 1432, 884), 30.0, (220, 220)),
    # (the shell's gaps, 2026-12-09) a text tab on a window's foot (sheet 2 A's Merchant / Buyback): window_pieces_1's
    # third row -- not selected, lit, selected (its joint flared at its foot: turned over for a tab under the window).
    # Each box its brass body (450 x 122 px) and 23 px round it, the selected one's feet (18 px past its body) within
    "window_btab_rest": (WIN1, (34, 539, 530, 706), 23.0 * 167 / 122.0, (72, 72)),
    "window_btab_lit": (WIN1, (517, 539, 1014, 706), 23.0 * 167 / 122.0, (72, 72)),
    # (2.1.117, hud2's ask through the brain: sheet 2 A's open Merchant tab is a LIT plate, warm brown, where the
    # pieces sheet's selected tab is dark) PT1 take 2, window_btab_open_take2: the open tab's deep warm brown face in
    # its bright brass rim, the joint rising 48 px over the body's top corners -- painted UP (the bottom tab's way; a
    # top tab turns it over). Its body 1901 x 381 px (x 135-2036, y 199-580); its box 70 px round it, the other tabs'
    # share of the depth (122 / 167), so the body is 23 units deep as theirs; its ends take the joint whole
    "window_btab_selected": (PTAB2, (65, 129, 2106, 650), 23.0 * 521 / 381.0, (275, 285)),
    # a table's column header band (sheet 3's results: dark stone, its warm groove at its foot; 1412 x 71 px), its box
    # 5 px over and under it; its ends cut straight
    "window_header": (HDR, (62, 361, 1474, 441), 18.0 * 80 / 71.0, (40, 40)),
}
# name: master px boxes cleared in a band's box before it is cut (a neighbour's edge within it: the selected tab's foot
# beside the lit one)
CLEAR = {
    "window_btab_lit": [(1002, 539, 1014, 706)],
}
BAND_LONG = 600
# name: (master, its box in master px, its drawn width in units, its two ends (top, foot) in master px) -- a standing
# piece cut in three down its length (Kit.BookHud's BH.LayThreeDown): the scroll bar's track and its thumb
DOWNS = {
    # (O5, take 2) the track's brass 98 px across; the thumb's 118, cut at one box in its three states (the lit one's
    # light and all)
    "window_track": (SCROLL2, (142, 29, 244, 995), 7.5 * 102 / 98.0, (50, 50)),
    "window_thumb_rest": (SCROLL2, (493, 200, 619, 496), 9.0 * 126 / 118.0, (60, 60)),
    "window_thumb_lit": (SCROLL2, (773, 200, 899, 496), 9.0 * 126 / 118.0, (60, 60)),
    "window_thumb_pressed": (SCROLL2, (1053, 200, 1179, 496), 9.0 * 126 / 118.0, (60, 60)),
    # the groove between two column headers (18 x 106 px; its two ends whole)
    "window_divider": (HDR, (556, 567, 578, 677), 3.0 * 22 / 18.0, (20, 20)),
}
PARTS_SHEET = (1024, 512)
# (2026-12-09) pieces cut after the first sheet was in the test client's game: a sheet of their own, so the first keeps
# its file (a texture file the client did not have at its start is not drawn until it starts again: a new name for the
# first sheet would take every piece off the screen of a running test client)
LATER = ("window_btab_rest", "window_btab_lit", "window_btab_selected", "window_header", "window_divider",
         "window_sort_up", "window_sort_down")
LATER_SHEET = (1024, 128)
# shares of a piece's square: the close button's ring, an emblem's disc, a check box's, a square button's and an
# arrow box's brass square; of a band's depth: a plate's, the field's and the dropdown's brass box
SHARES = {"close": 219 / 236.0, "emblem": 1072 / 1100.0, "tick": 123 / 140.0, "ticked": 123 / 140.0,
          "square": 155 / 170.0, "tab": 402 / 420.0, "arrow": 205 / 224.0, "plate_dark": 117 / 136.0, "plate_crimson": 117 / 136.0, "plate_green": 117 / 136.0,
          "field": 92 / 102.0, "drop": 95 / 108.0, "btab": 122 / 167.0, "header": 71 / 80.0, "divider": 18 / 22.0,
          "sort": 59 / 70.0}


def frame(key):
    """(the frame's file, its numbers as Kit.BookHud's sheet reads them: file px)"""
    d = FRAMES[key]
    m = gilded(os.path.join(PROD, d["master"] + ".png"))
    cx0, cy0, cx1, cy1 = d["crop"]
    unit = d["wide"] / (d["box"][2] - d["box"][0])      # units a master px
    k = STORE * unit                                    # stored px a master px
    W, H = d["file"]
    out = np.zeros((H, W, 4), np.float32)
    w, h = round((cx1 - cx0) * k), round((cy1 - cy0) * k)
    out[:h, :w] = resize(m[cy0:cy1, cx0:cx1], w, h)
    foot = m[d["foot"] - d["fade"]:cy1, cx0:cx1].copy()
    n = d["fade"]
    foot[:n, :, 3] *= ((np.arange(n, dtype=np.float32) + 0.5) / n)[:, None]
    fh = round(foot.shape[0] * k)
    at = h + GAP
    assert at + fh <= H, "the %s frame's foot does not fit under the painting" % key
    out[at:at + fh, :w] = resize(foot, w, fh)

    def X(v):
        return r4((v - cx0) * k)

    def Y(v):
        return r4((v - cy0) * k)

    # the right column again beside the painting (its rows and its foot's), its first COL_FADE master px fading in
    c0, c1 = int(round((d["cols"][0] - cx0) * k)), int(round((d["cols"][1] - cx0) * k))
    cf = max(int(round(COL_FADE * k)), 1)
    x0 = w + GAP
    cw = w - c1 + cf
    assert x0 + cw <= W, "the %s frame's right column does not fit beside the painting" % key
    right = out[:, c1 - cf:w].copy()
    right[:, :cf, 3] *= ((np.arange(cf, dtype=np.float32) + 0.5) / cf)[None, :]
    out[:, x0:x0 + cw] = right
    out = bleed(out)

    bx0, by0, bx1, by1 = d["box"]
    px0, py0, px1, py1 = d["page"]
    data = {
        "file": d["name"], "size": d["file"], "row0": 0, "unit": r4(1 / STORE),
        "box": (X(bx0), Y(by0), X(bx1), Y(by1)),
        "line": Y(d["line"]), "mid": Y(d["mid"]), "foot": Y(d["foot"]), "fade": r4(d["fade"] * k),
        "foot_at": at, "foot_rows": fh,
        # across, file px: the left column's end, the right column's start, the painting's width, the right
        # column's copy's first px, its fading px
        "cols": (c0, c1, w, x0, cf),
        # past the painting's width its middle turned over and back in pairs that end where it ends (BH.Sheet's
        # Across): every join continuous, the last on the right column's start
        "pairs": True,
        # in units, from the box's left and top at `wide` units across the box (the right column's: from the box's
        # right): the banner's cloth (its upper and lower row), the medallion ring (its middle from the box's left),
        # the close seat (its middle IN from the box's right), the radius of the dark inside and of the brass; the
        # page (left, top, in from the box's right, and its lower end over the box's foot)
        "page": (r4((px0 - bx0) * unit), r4((py0 - by0) * unit), r4((bx1 - px1) * unit), r4((by1 - py1) * unit)),
        "wide": d["wide"],
    }
    if "banner" in d:                                   # (a window's frame; the list panel has none of these)
        rx, ry, rin, rout = d["ring"]
        data["banner"] = (r4((d["banner"][0] - by0) * unit), r4((d["banner"][1] - by0) * unit))
        data["ring"] = (r4((rx - bx0) * unit), r4((ry - by0) * unit), r4(rin * unit), r4(rout * unit))
        if "seat" in d:
            sx, sy, sin_, sout = d["seat"]
            data["seat"] = (r4((bx1 - sx) * unit), r4((sy - by0) * unit), r4(sin_ * unit), r4(sout * unit))
    if "tail" in d:                                     # (no seat: the cloth's right end, in from the box's right)
        data["tail"] = r4((bx1 - d["tail"]) * unit)
    if "medal" in d:                                    # (the dialog's medallion: its middle from the box's left)
        mx, my, min_, mout = d["medal"]
        data["medal"] = (r4((mx - bx0) * unit), r4((my - by0) * unit), r4(min_ * unit), r4(mout * unit))
    return out, data


# (2.1.117, minimap-opus) squares cut from a master with no alpha (OWN_EMBLEMS): the disc kept, its ground clear -- the
# alpha a disc of the measured diameter round the disc's middle, its edge soft over ROUND_SOFT master px (the ring lies
# over it)
ROUND_CUT = {"window_emblem_restock", "window_emblem_copy", "window_emblem_fight", "window_emblem_keybind",
             "window_emblem_road"}
ROUND_SOFT = 2.0


def round_cut(a, mid, side, diameter):
    x0, y0 = int(round(mid[0] - side / 2.0)), int(round(mid[1] - side / 2.0))
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    r = np.hypot(xx - (mid[0] - x0), yy - (mid[1] - y0))
    a = a.copy()
    a[..., 3] *= np.clip((diameter / 2.0 - r) / ROUND_SOFT + 0.5, 0, 1)
    return a


def parts():
    """(the parts' sheet, the pieces as Kit.BookHud reads them: x0, y0, x1, y1 in the sheet, the drawn size in
    units, the two ends in sheet px)"""
    masters = {}

    def M(name):
        if name not in masters:
            masters[name] = gilded(os.path.join(PROD, name + ".png"))
        return masters[name]

    P, meta = {}, {}
    for name, (master, mid, side, measured, units) in SQUARES.items():
        drawn = units * side / float(measured)          # the square's drawn side
        px = max(int(round(drawn * PARTS_STORE)), 2)
        a = square(M(master), mid, side)
        if name in ROUND_CUT:
            a = round_cut(a, mid, side, measured)
        P[name] = bleed(resize(a, px, px))
        meta[name] = (drawn, drawn, 0, 0)
    for name, (master, (x0, y0, x1, y1), depth, ends) in BANDS.items():
        a = M(master)[y0:y1, x0:x1]
        if name in CLEAR:
            a = a.copy()
            for cx0, cy0, cx1, cy1 in CLEAR[name]:
                a[max(cy0 - y0, 0):max(cy1 - y0, 0), max(cx0 - x0, 0):max(cx1 - x0, 0)] = 0
        # (a soft band as long as BAND_LONG px at the most: its depth stored with it, so its ends keep their shape)
        k = min(depth * PARTS_STORE / (y1 - y0), BAND_LONG / float(x1 - x0))
        w, h = max(int(round((x1 - x0) * k)), 2), max(int(round((y1 - y0) * k)), 2)
        P[name] = bleed(resize(a, w, h))
        meta[name] = (depth * (x1 - x0) / float(y1 - y0), depth, int(round(ends[0] * k)), int(round(ends[1] * k)))
    for name, (master, (x0, y0, x1, y1), width, ends) in DOWNS.items():
        a = M(master)[y0:y1, x0:x1]
        k = width * PARTS_STORE / (x1 - x0)
        w, h = max(int(round((x1 - x0) * k)), 2), max(int(round((y1 - y0) * k)), 2)
        P[name] = bleed(resize(a, w, h))
        meta[name] = (width, width * (y1 - y0) / float(x1 - x0), int(round(ends[0] * k)), int(round(ends[1] * k)))
    sheets = []
    for names, size in ((sorted(n for n in P if n not in LATER), PARTS_SHEET), (LATER, LATER_SHEET)):
        atlas, boxes = pack({n: P[n] for n in names}, size)
        pieces = {}
        for name, (bx0, by0, bx1, by1) in boxes.items():
            dw, dh, ea, eb = meta[name]
            pieces[name] = (bx0, by0, bx1, by1, r4(dw), r4(dh), ea, eb)
        sheets.append((atlas, pieces))
    return sheets


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the shared window shell's art and numbers (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_window.py (docs/plans/window-shell.md, docs/plans/design-overhaul.md): do not edit by hand, run the
-- tool again.
--   frames.standard (a game window of the standard size, the Friends list's): a painting as Kit.BookHud's sheet lays
--     it at one density (BH.Sheet's `data`: size, box, row0, line, mid, foot, fade, foot_at, foot_rows, unit, cols
--     -- px of its file, Media/Window/<file>.tga; a file's name carries its content's hash: a changed sheet is a new
--     file, so a /reload never draws old pixels with new numbers), and in UI units from the box's left and top at `wide` units across
--     the box: banner (the cloth's upper and lower row), ring (the medallion ring's middle, the radius of its dark
--     inside and of its brass), seat (the close seat's the same way, its middle IN from the box's right), tail (a
--     painting without a seat: the cloth's right end in from the box's right), page (the stone's left and top, its
--     right in from the box's right, its lower end over the box's foot); pairs (past its width the middle turned over
--     and back in pairs that end where it ends: every join continuous).
--   sheet, parts_file, parts: the parts' sheet (Media/Window/<parts_file>.tga) and its pieces as Kit.BookHud reads
--     them (BH.AddSheet); sheet2, parts2_file, parts2 the same for the pieces cut later (a text tab) -- x0, y0, x1, y1,
--     the drawn
--     width and depth (px of the file), then a band's or a down piece's two ends (px of the file; 0 for a round or
--     square piece).
--   popup: sheet 4's popup at the dialog painting's medallion, units -- plate (a plate's height brass edge to brass
--     edge), card (the plate's top over the card's foot), question and word (the question's and a button word's size
--     in Alegreya: their capitals as the concept's)
--   share: of a piece's own side (a band's depth) the part the game's own control covers -- the close button's ring
--     (close), an emblem's disc (emblem), the check box (tick, ticked), the menu button (square), the scroll bar's
--     arrow box (arrow), a plate (plate_dark, plate_crimson), the search field (field), a dropdown (drop), a text
--     tab's brass body (btab), a column header's band (header), its divider's groove (divider), a sort arrow (sort).
--------------------------------------------------------------------------------
local _, ns = ...
ns.WindowBookData = """


# ---------------------------------------------------------------------------------------------------- the popup's type
# (the brain, 2026-12-09, from the overhaul review: "measure on sheet 4 the plate's height, the button word's cap height
# and the question's against the medallion") sheet 4's popup ("Are you sure you want to destroy this item?") measured
# against its medallion and brought to the dialog painting's (its brass radius, units): popup.plate the plate's height
# brass edge to brass edge (the plates' share: the game's button covers that part of the piece), popup.card how far
# the plate's top stands over the card's foot (the concept's plates hang past the parchment onto the stone), and the
# question's and a button word's size for Alegreya (the roles' face, DialogueText A400 and DialogueOption A600; a
# player's own face is brought to the same capitals in the game, MelloUI:FaceSize): the capital's ink rows over
# Alegreya's cap height of its size (ascent and descent, as the client sets a line)
CONCEPT_POPUP = os.path.join(MASTERS, "gilded_chronicle", "sheets", "sheet4_small_panels_take1.png")
POPUP_MEDAL_COL, POPUP_MEDAL_ROWS = 270, (12, 95)   # down the medallion's middle: its outer brass top and bottom
POPUP_PLATE_COL, POPUP_PLATE_ROWS = 200, (150, 215)  # down the Yes plate: its gold edge over and under the crimson
POPUP_CARD_COL, POPUP_CARD_ROWS = 90, (150, 200)     # down the card beside the plates: the parchment's last row
POPUP_QUESTION_CAP = (147, 100, 162, 122)            # the question's "A" (of "Are"): dark ink on the parchment
POPUP_WORD_CAP = (165, 176, 178, 200)                # the "Y" of "Yes": cream on the crimson
POPUP_FACES = {"question": "Alegreya-Regular.ttf", "word": "Alegreya-SemiBold.ttf"}


def runs(flags):
    """(the [first, last] index pairs of the True runs in a 1-d bool array)"""
    out, start = [], None
    for i, f in enumerate(list(flags) + [False]):
        if f and start is None:
            start = i
        elif not f and start is not None:
            out.append((start, i - 1))
            start = None
    return out


def popup_numbers(medal_brass):
    """{plate, card, question, word}: units at the dialog painting's medallion (brass radius `medal_brass` units)"""
    from PIL import Image, ImageFont
    a = np.asarray(Image.open(CONCEPT_POPUP).convert("RGB")).astype(int)
    y0, y1 = POPUP_MEDAL_ROWS
    brass = runs(a[y0:y1, POPUP_MEDAL_COL].mean(axis=1) > 140)
    assert len(brass) >= 3, "the medallion's brass not found down its middle"
    ring = brass[-1][1] - brass[0][0] + 1                      # its outer brass, top to bottom (px)
    assert 60 <= ring <= 80, "the medallion measured %d px: the box moved?" % ring
    y0, y1 = POPUP_PLATE_ROWS
    col = a[y0:y1, POPUP_PLATE_COL]
    edge = np.nonzero((col[:, 0] > 190) & (col[:, 2] < 100))[0] + y0   # gold, never the parchment (its blue over 100)
    plate = int(edge[-1] - edge[0] + 1)
    assert 34 <= plate <= 46, "the plate measured %d px" % plate
    y0, y1 = POPUP_CARD_ROWS
    paper = np.nonzero(a[y0:y1, POPUP_CARD_COL].mean(axis=1) > 100)[0]
    card = int(paper[-1]) + y0 + 1 - int(edge[0])              # the parchment's foot under the plate's top (px)
    assert 0 < card < plate, "the card's foot measured %d px under the plate's top" % card

    def cap(box, ink):
        x0, y0, x1, y1 = box
        rows = np.nonzero(ink(a[y0:y1, x0:x1]).any(axis=1))[0]
        return int(rows[-1] - rows[0] + 1)

    question = cap(POPUP_QUESTION_CAP, lambda p: p.sum(axis=2) < 200)
    word = cap(POPUP_WORD_CAP, lambda p: (p[..., 0] > 210) & (p[..., 1] > 200) & (p[..., 2] > 175))
    k = medal_brass / (ring / 2.0)                             # units a concept px
    out = {"plate": r4(plate * k), "card": r4(card * k)}
    for key, px in (("question", question), ("word", word)):
        f = ImageFont.truetype(os.path.join(ADDON, "Media", "Fonts", "Alegreya", POPUP_FACES[key]), 1000)
        ascent, descent = f.getmetrics()
        box = f.getbbox("H")
        out[key] = r4(px * k * (ascent + descent) / float(box[3] - box[1]))
    return out


def named(base, data):
    """(a texture's file name: its base and the first 8 hex digits of its bytes' SHA-1)"""
    return "%s_%s" % (base, hashlib.sha1(data).hexdigest()[:8])


def build():
    files, log = {}, []
    data = {"frames": {}, "sheet": PARTS_SHEET, "share": {k: r4(v) for k, v in SHARES.items()}}
    for key in FRAMES:
        atlas, d = frame(key)
        raw = tga(atlas)
        d["file"] = named(d["file"], raw)
        files[os.path.join(OUT_DIR, d["file"] + ".tga")] = raw
        data["frames"][key] = d
        log.append("%s: %s, %d x %d px of %d x %d, foot at row %d (%d rows), the right column's copy at %d" % (
            key, FRAMES[key]["master"], round(d["box"][2] - d["box"][0]), round(d["box"][3] - d["box"][1]),
            d["size"][0], d["size"][1], d["foot_at"], d["foot_rows"], d["cols"][3]))
    (atlas, pieces), (atlas2, pieces2) = parts()
    raw = tga(atlas)
    data["parts_file"] = named("parts", raw)
    files[os.path.join(OUT_DIR, data["parts_file"] + ".tga")] = raw
    data["parts"] = pieces
    used = max(b[3] for b in pieces.values())
    log.append("parts: %d pieces, %d of %d rows used" % (len(pieces), used, PARTS_SHEET[1]))
    raw = tga(atlas2)
    data["sheet2"], data["parts2_file"], data["parts2"] = LATER_SHEET, named("parts2", raw), pieces2
    files[os.path.join(OUT_DIR, data["parts2_file"] + ".tga")] = raw
    log.append("parts2: %d pieces, %d of %d rows used" % (len(pieces2), max(b[3] for b in pieces2.values()),
                                                        LATER_SHEET[1]))
    data["popup"] = popup_numbers(data["frames"]["dialog_l"]["medal"][3])
    log.append("popup: a plate %(plate)s units, its top %(card)s over the card's foot; the question %(question)s and "
               "a button word %(word)s (Alegreya's size)" % data["popup"])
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
    # a texture of ours no longer made (a sheet's old name): removed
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
