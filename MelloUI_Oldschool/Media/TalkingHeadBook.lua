--------------------------------------------------------------------------------
-- MelloUI Oldschool - the talking head in the Book look (2.1.117: ChatGPT's TH1 pieces, used as made). Made by
-- Tools/make_book_talkinghead.py (docs/plans/window-shell.md): do not edit by hand, run the tool again.
--   frame, face: the game's TalkingHeadFrame and its face (MainFrame.Model), units
--   panel: Media/TalkingHead/panel.tga, its px box (the game's whole text background; insert: the span laid in once
--     more, px of the painting)
--   parts: Media/TalkingHead/parts.tga -- ring.box (px), its drawn w and h, the disc's middle from the box's (dx,
--     dy), its opening's and its edge's radius (units); plate.box (px), its stored height and width (units), its ends
--     (px of the file)
--   hole: Media/TalkingHead/hole.tga over the ring's box, r: the hole's radius (units)
--------------------------------------------------------------------------------
local _, ns = ...
ns.TalkingHeadBookData = {
	face = 115,
	frame = { 570, 155 },
	hole = {
		file = "hole",
		r = 63.4127,
	},
	panel = {
		file = "panel",
		box = { 0, 0, 998, 271 },
		insert = { 614, 149 },
		sheet = { 1024, 512 },
	},
	parts = {
		file = "parts",
		sheet = { 512, 512 },
	},
	plate = {
		h = 30,
		w = 164,
		box = { 2, 253, 289, 305 },
		ends = { 32, 32 },
	},
	ring = {
		dx = 0.0298,
		dy = -0.2392,
		h = 141.1998,
		open = 57.5,
		out = 69.3254,
		w = 137.9761,
		box = { 2, 2, 243, 249 },
	},
}
