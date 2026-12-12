--------------------------------------------------------------------------------
-- MelloUI Oldschool - the battleground parts in the Book look (2.1.117: ChatGPT's BG1 pieces, used as made). Made by
-- Tools/make_book_battle.py (docs/plans/window-shell.md): do not edit by hand, run the tool again.
--   store: px a unit; sheet: Media/Battle/parts.tga's px. Every piece: box (px of the file), w and h (drawn, units)
--   capture: the capture bar's frame whole -- its trough's middle from its own (dx, dy), its height, the fill span
--   marker: the gold marker; blue, grey, red, green: the fills (ends: px of the file, each rounded end)
--   status: the encounter bar's frame (ends: px of the file; inset: its trough's edges from its own, units)
--   panel: the score panel (corner: px of the file, each corner laid whole)
--   ring: the queue eye's ring (open: its opening's radius; dx, dy: the disc's middle from the box's, units); eye
--------------------------------------------------------------------------------
local _, ns = ...
ns.BattleBookData = {
	store = 3,
	blue = {
		h = 7,
		w = 45,
		box = { 445, 2, 580, 23 },
		ends = { 4, 4 },
	},
	capture = {
		dx = 0.0549,
		dy = 0.1097,
		h = 13.3333,
		span = 124,
		trough = 7.4619,
		w = 134,
		box = { 2, 2, 404, 42 },
	},
	eye = {
		h = 38,
		w = 36.6667,
		box = { 2, 330, 112, 444 },
	},
	green = {
		h = 8.3333,
		w = 61.3333,
		box = { 2, 46, 186, 71 },
		ends = { 5, 5 },
	},
	grey = {
		h = 7,
		w = 45.3333,
		box = { 584, 2, 720, 23 },
		ends = { 4, 4 },
	},
	marker = {
		h = 9,
		w = 11,
		box = { 408, 2, 441, 29 },
	},
	panel = {
		corner = 55,
		h = 65.6667,
		w = 272.6667,
		box = { 2, 129, 820, 326 },
		insert = { 288, 400 },
	},
	red = {
		h = 7,
		w = 47,
		box = { 724, 2, 865, 23 },
		ends = { 4, 4 },
	},
	ring = {
		dx = 0.0045,
		dy = -0.1502,
		h = 45,
		open = 18.4679,
		w = 43.6667,
		box = { 824, 129, 955, 264 },
	},
	sheet = { 1024, 512 },
	status = {
		h = 26.3333,
		w = 225.6667,
		box = { 190, 46, 867, 125 },
		ends = { 24, 75 },
		insert = { 225, 405 },
		inset = { 2.7273, 5.8442, 7.7922, 5.4545 },
	},
}
