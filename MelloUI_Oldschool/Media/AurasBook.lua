--------------------------------------------------------------------------------
-- MelloUI Oldschool - the brass rings of your buffs and debuffs (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_auras.py (docs/plans/buffs-book.md): do not edit by hand, run the tool again.
--   file, sheet, parts: Media/Auras/<file>.tga, its size, and each piece's px (x0, y0, x1, y1): ring (the buff
--     ring), band (the debuff's band, white, for the type colour), shade (the ring's shade on the icon) -- each the
--     same square, laid over each other
--   ring: the ring's outer edge across the square (a share of it); open: the opening's; icon: the round icon's
--   fit: the ring's outer edge across a button of the rows (a share of the button's side: take B's rings)
--------------------------------------------------------------------------------
local _, ns = ...
ns.AurasBookData = {
	file = "rings",
	fit = 1.0552,
	icon = 0.7738,
	open = 0.7438,
	ring = 0.95,
	parts = {
		band = { 86, 2, 166, 82 },
		ring = { 2, 2, 82, 82 },
		shade = { 170, 2, 250, 82 },
	},
	sheet = { 256, 128 },
}
