--------------------------------------------------------------------------------
-- MelloUI Oldschool - the damage meter's art and numbers in the Book look (2.1.117: ChatGPT's paintings, used as
-- made). Made by Tools/make_book_meter.py (docs/plans/hud-meter-threat.md, docs/plans/design-overhaul.md): do not
-- edit by hand, run the tool again.
--   frame: the meter window's painting as Kit.BookHud's sheet lays it at one density (BH.Sheet's `data`: size, box,
--     row0, line, mid, foot, fade, foot_at, foot_rows, unit, cols -- px of its files, Media/Meter/<file>.tga: `file`
--     the rails, caps and band, `body` the stone inside the rails; `under`: the band's lower rail's first row, where
--     the breakdown window's painting starts), and in UI units from the box's left and top:
--     band (the band's stone, its first and last row), seat (the settings seat's middle IN from the box's right and
--     under its top, the radius of its dark inside and of its brass), bracket (the band's end, in from the box's
--     right), page (the body's stone: left, top, in from the box's right, its lower end over the box's foot), wide
--     (the box's width).
--   fill: a row's fill (Media/Meter/fill.tga, the status bar's texture).
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth, the two ends kept whole where the piece is cut in three (px of the file).
--   share: of a round piece's own side -- the settings button's ring (gear), the minimize button's (minimize), the
--     biggest type icon (icon).
--------------------------------------------------------------------------------
local _, ns = ...
ns.MeterBookData = {
	fill = {
		file = "fill",
		size = { 1024, 64 },
	},
	frame = {
		body = "body",
		bracket = 50.7368,
		fade = 12.6316,
		file = "frame",
		foot = 255.4737,
		foot_at = 308,
		foot_rows = 57,
		line = 58.7368,
		mid = 84.9474,
		row0 = 0,
		under = 53.3684,
		unit = 0.6667,
		wide = 307.7895,
		band = { 7.7895, 33.0526 },
		box = { 2.2105, 2.5263, 463.8947, 298.1053 },
		cols = { 54, 382, 467, 475, 3 },
		page = { 8.8421, 37.4737, 8.4211, 8.8421 },
		seat = { 27.7895, 19.3684, 11.3684, 13.2632 },
		size = { 1024, 512 },
	},
	parts = {
		meter_gear_lit = { 542, 2, 597, 57, 27.7279, 27.7279, 0, 0 },
		meter_gear_pressed = { 601, 2, 656, 57, 27.7279, 27.7279, 0, 0 },
		meter_gear_rest = { 660, 2, 715, 57, 27.7279, 27.7279, 0, 0 },
		meter_icon_absorbs = { 2, 2, 58, 58, 28.2353, 28.2353, 0, 0 },
		meter_icon_avoidable = { 62, 2, 118, 58, 28.2353, 28.2353, 0, 0 },
		meter_icon_damage = { 122, 2, 178, 58, 28.2353, 28.2353, 0, 0 },
		meter_icon_deaths = { 182, 2, 238, 58, 28.2353, 28.2353, 0, 0 },
		meter_icon_dispels = { 242, 2, 298, 58, 28.2353, 28.2353, 0, 0 },
		meter_icon_enemy = { 302, 2, 358, 58, 28.2353, 28.2353, 0, 0 },
		meter_icon_healing = { 362, 2, 418, 58, 28.2353, 28.2353, 0, 0 },
		meter_icon_interrupts = { 422, 2, 478, 58, 28.2353, 28.2353, 0, 0 },
		meter_icon_taken = { 482, 2, 538, 58, 28.2353, 28.2353, 0, 0 },
		meter_minus_lit = { 665, 62, 705, 102, 20, 20, 0, 0 },
		meter_minus_pressed = { 709, 62, 749, 102, 20, 20, 0, 0 },
		meter_minus_rest = { 753, 62, 793, 102, 20, 20, 0, 0 },
		meter_plate_lit = { 797, 62, 943, 102, 73.2258, 20, 13, 13 },
		meter_plate_pressed = { 2, 120, 148, 160, 73.0645, 20, 13, 13 },
		meter_plate_rest = { 152, 120, 298, 160, 73.0645, 20, 13, 13 },
		meter_plus_lit = { 302, 120, 342, 160, 20, 20, 0, 0 },
		meter_plus_pressed = { 346, 120, 386, 160, 20, 20, 0, 0 },
		meter_plus_rest = { 390, 120, 430, 160, 20, 20, 0, 0 },
		meter_trough = { 2, 62, 661, 116, 329.4915, 27, 18, 18 },
	},
	share = {
		gear = 0.9567,
		icon = 0.85,
		minimize = 0.9,
	},
	sheet = { 1024, 256 },
}
