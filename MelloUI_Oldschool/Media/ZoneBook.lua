--------------------------------------------------------------------------------
-- MelloUI Oldschool - the brass flourishes beside the zone text's PvP line (2.1.117: ChatGPT's paintings, used as
-- made). Made by Tools/make_book_zone.py (docs/plans/buffs-book.md): do not edit by hand, run the tool again.
--   file, sheet, parts: Media/Zone/<file>.tga, its size, and each piece's px (x0, y0, x1, y1): left, right
--   mark: a flourish's size and place against the line's font size (em: times the size): w long, h tall, gap from
--     the text's end, y up from the line's middle -- measured on take 4 of the concept
--------------------------------------------------------------------------------
local _, ns = ...
ns.ZoneBookData = {
	file = "flourish",
	mark = {
		gap = 0.4155,
		h = 0.4356,
		w = 2.3427,
		y = 0,
	},
	parts = {
		left = { 2, 2, 126, 25 },
		right = { 130, 2, 254, 24 },
	},
	sheet = { 256, 32 },
}
