--------------------------------------------------------------------------------
-- MelloUI Oldschool - the cast bars' and the stopwatch's art and numbers in the Book look (2.1.117: ChatGPT's CB1,
-- used as made). Made by Tools/make_book_cast.py (docs/plans/hud-meter-threat.md, docs/plans/design-overhaul.md): do
-- not edit by hand, run the tool again.
--   sheet, parts: Media/Cast/parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the
--     drawn width and depth, the two ends kept whole where the piece is cut in three (px of the file).
--   big (the player's and the overlay bar), small (the pet's): the frame's piece, its size (w, h) and in the same
--     measure from its left and top: trough (the dark slot: the game's bar's rect), icon (the spell's window), band
--     (where the name and the time stand), time (room kept at the band's right for the time), shield (its middle and
--     width). CastBarPanel.lua lays the frame by the bar's height: the trough's depth is the bar's.
--   spark: its width and height, of the bar's height; shield_aspect: the shield's height to its width.
--------------------------------------------------------------------------------
local _, ns = ...
ns.CastBookData = {
	shield_aspect = 1.2222,
	big = {
		h = 197,
		piece = "cast_big",
		time = 130,
		w = 851,
		band = { 206, 35, 790, 97 },
		icon = { 30, 29, 166, 167 },
		shield = { 170, 155, 56 },
		trough = { 186, 107, 796, 157 },
	},
	parts = {
		cast_big = { 344, 2, 718, 89, 187.22, 43.34, 101, 53 },
		cast_fill = { 104, 94, 548, 126, 222.0308, 16, 20, 20 },
		cast_shield = { 61, 94, 100, 142, 19.6364, 24, 0, 0 },
		cast_small = { 2, 2, 340, 90, 169.1429, 44, 106, 44 },
		cast_spark = { 878, 2, 942, 62, 32, 29.9259, 0, 0 },
		watch_coin_green = { 946, 2, 1000, 58, 27.1295, 28, 0, 0 },
		watch_coin_red = { 2, 94, 57, 150, 27.2708, 28, 0, 0 },
		watch_panel = { 722, 2, 874, 81, 76, 39.7479, 0, 0 },
		watch_playpause = { 587, 94, 615, 117, 14, 11.2941, 0, 0 },
		watch_reset = { 552, 94, 583, 126, 15.5152, 16, 0, 0 },
	},
	sheet = { 1024, 256 },
	small = {
		h = 154,
		piece = "cast_small",
		time = 110,
		w = 592,
		band = { 159, 32, 547, 76 },
		icon = { 28, 24, 130, 130 },
		shield = { 130, 126, 44 },
		trough = { 146, 86, 551, 121 },
	},
	spark = { 1.9248, 1.8 },
}
