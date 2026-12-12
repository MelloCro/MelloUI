--------------------------------------------------------------------------------
-- MelloUI Oldschool - the loot window's and the Loot Rolls window's art and numbers (2.1.117: ChatGPT's paintings,
-- used as made). Made by Tools/make_book_loot.py (docs/plans/loot-book.md, docs/plans/design-overhaul.md): do not
-- edit by hand, run the tool again.
--   frames.window (the game's loot window), frames.rolls (MelloUI's Loot Rolls window): a painting as Kit.BookHud's
--     sheet lays it (BH.Sheet's `data`: size, box, row0, line, mid, foot, fade, foot_at, foot_rows -- px of its file,
--     Media/Loot/<file>.tga), and in UI units from the box's left and top at `wide` units across the box: banner
--     (the cloth's upper and lower row), ring and seat (the medallion ring's and the close seat's middle, the radius
--     of the dark inside and of the brass), page (the parchment's left and top, its right in from the box's right,
--     its lower end over the box's foot).
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth, the two ends kept whole where the piece is cut in three (px of the file).
--   share: of a round or square piece's own side -- the item ring's dark inside (medal), a medallion's circle (bag),
--     a roll button's ring (button), the close button's ring (close), the item slot's well (slot).
--------------------------------------------------------------------------------
local _, ns = ...
ns.LootBookData = {
	frames = {
		rolls = {
			fade = 22.0069,
			file = "rolls",
			foot = 413.1799,
			foot_at = 460,
			foot_rows = 61,
			line = 64.3702,
			mid = 171.1038,
			row0 = 0,
			unit = 0.6667,
			wide = 424,
			banner = { 8.436, 30.4429 },
			box = { 2.7509, 8.8028, 638.7509, 448.9412 },
			page = { 8.436, 37.045, 8.0692, 9.9031 },
			ring = { 35.3945, 17.0554, 18.5225, 22.3737 },
			seat = { 400.8927, 18.5225, 10.2699, 12.8374 },
			size = { 1024, 1024 },
		},
		window = {
			fade = 14.472,
			file = "frame",
			foot = 500.7329,
			foot_at = 534,
			foot_rows = 40,
			line = 44.8634,
			mid = 131.6957,
			row0 = 0,
			unit = 0.6667,
			wide = 233,
			banner = { 4.824, 23.1553 },
			box = { 2.1708, 3.9798, 351.6708, 524.25 },
			page = { 7.236, 27.2557, 8.442, 6.2712 },
			ring = { 28.2205, 15.0751, 13.0248, 15.9193 },
			seat = { 215.5129, 15.5575, 6.8742, 8.9244 },
			size = { 512, 1024 },
		},
	},
	parts = {
		loot_bag = { 388, 2, 467, 81, 39.4485, 39.4485, 0, 0 },
		loot_chest = { 471, 2, 550, 81, 39.4485, 39.4485, 0, 0 },
		loot_close_lit = { 554, 2, 610, 58, 28.0183, 28.0183, 0, 0 },
		loot_close_pressed = { 614, 2, 670, 58, 28.0183, 28.0183, 0, 0 },
		loot_close_rest = { 674, 2, 730, 58, 28.0183, 28.0183, 0, 0 },
		loot_greed_lit = { 734, 2, 789, 57, 27.5758, 27.5758, 0, 0 },
		loot_greed_off = { 793, 2, 848, 57, 27.5758, 27.5758, 0, 0 },
		loot_greed_pressed = { 852, 2, 907, 57, 27.5758, 27.5758, 0, 0 },
		loot_greed_rest = { 911, 2, 966, 57, 27.5758, 27.5758, 0, 0 },
		loot_light = { 2, 217, 902, 256, 698.9474, 30, 149, 149 },
		loot_mark_greed = { 906, 217, 936, 247, 15.1429, 15.1429, 0, 0 },
		loot_mark_need = { 940, 217, 970, 247, 15.1429, 15.1429, 0, 0 },
		loot_mark_pass = { 974, 217, 1004, 247, 15.1429, 15.1429, 0, 0 },
		loot_mark_wait = { 2, 260, 32, 290, 15.1429, 15.1429, 0, 0 },
		loot_medal_lit = { 210, 2, 295, 87, 42.3925, 42.3925, 0, 0 },
		loot_medal_rest = { 299, 2, 384, 87, 42.3925, 42.3925, 0, 0 },
		loot_need_lit = { 2, 106, 57, 161, 27.5758, 27.5758, 0, 0 },
		loot_need_off = { 61, 106, 116, 161, 27.5758, 27.5758, 0, 0 },
		loot_need_pressed = { 120, 106, 175, 161, 27.5758, 27.5758, 0, 0 },
		loot_need_rest = { 179, 106, 234, 161, 27.5758, 27.5758, 0, 0 },
		loot_pass_lit = { 238, 106, 293, 161, 27.5758, 27.5758, 0, 0 },
		loot_pass_off = { 297, 106, 352, 161, 27.5758, 27.5758, 0, 0 },
		loot_pass_pressed = { 356, 106, 411, 161, 27.5758, 27.5758, 0, 0 },
		loot_pass_rest = { 415, 106, 470, 161, 27.5758, 27.5758, 0, 0 },
		loot_rule = { 70, 260, 685, 270, 307.381, 5, 57, 57 },
		loot_slot_lit = { 2, 2, 102, 102, 50.129, 50.129, 0, 0 },
		loot_slot_rest = { 106, 2, 206, 102, 50.129, 50.129, 0, 0 },
		loot_star = { 36, 260, 66, 290, 15.1429, 15.1429, 0, 0 },
		loot_you = { 2, 165, 703, 213, 350.4, 24, 107, 107 },
	},
	share = {
		bag = 0.9379,
		button = 0.9429,
		close = 0.928,
		medal = 0.6369,
		slot = 0.7381,
	},
	sheet = { 1024, 512 },
}
