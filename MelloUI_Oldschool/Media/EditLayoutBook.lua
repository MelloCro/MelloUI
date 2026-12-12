--------------------------------------------------------------------------------
-- MelloUI Oldschool - Edit Layout's dock and box (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_editlayout.py (docs/plans/buffs-book.md): do not edit by hand, run the tool again.
--   file, sheet: Media/EditLayout/<file>.tga and its size
--   parts.box: x0, y0, x1, y1 (px), its top band's and foot band's px (the rows between repeat), the body's edge
--     from the piece's top and from its foot (the diamonds stand past it)
--   parts.dock: x0, y0, x1, y1, its left and right ends' px (the span between repeats)
--   parts.dock_top, dock_foot: x0, y0, x1, y1, the diamond's middle from the dock's middle (px), the dock's edge
--     from the piece's top (px)
--   box.k, dock.k: UI units a px of the file (the box as wide as Edit Layout's, the dock as tall)
--------------------------------------------------------------------------------
local _, ns = ...
ns.EditLayoutBookData = {
	file = "chrome",
	box = {
		k = 0.4905,
	},
	dock = {
		k = 0.4792,
	},
	parts = {
		box = { 0, 0, 734, 428, 118, 118, 8, 8 },
		dock = { 0, 432, 312, 528, 60, 60 },
		dock_foot = { 342, 432, 364, 453, 0, 14 },
		dock_top = { 316, 432, 338, 452, 0, 6 },
	},
	sheet = { 1024, 1024 },
}
