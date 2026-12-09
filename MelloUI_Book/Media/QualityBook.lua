--------------------------------------------------------------------------------
-- MelloUI Book - the item quality glow's pieces (2.1.117: take C, ChatGPT's QG1 halos and QG2 lit corners, used as
-- made). Made by Tools/make_book_quality.py (docs/plans/quality-glow.md): do not edit by hand, run the tool again.
--   sheet                          Media/Oldschool/quality.tga's size (px)
--   halo[name] = { x0, y0, x1, y1, l, t, r, b }   a quality's halo: its px box on the sheet; its bright line's inner
--                                  edge (left, top, right, bottom as fractions of the box: the slot frame's outer edge)
--   corner[name] = { x0, y0, x1, y1, cx, cy }     a quality's top-left corner light: its px box; where its two lit
--                                  edges meet (fractions of the box: the slot's corner); the other three mirrored
-- name: uncommon (2), rare (3), epic (4), legendary (5), artifact (6). Laid by Book.Quality (BookQuality.lua).
--------------------------------------------------------------------------------
local _, ns = ...
ns.QualityBookData = {
	corner = {
		artifact = { 118, 204, 230, 318, 0.2573, 0.3066 },
		epic = { 902, 2, 1014, 119, 0.2489, 0.2722 },
		legendary = { 350, 204, 462, 313, 0.2718, 0.266 },
		rare = { 2, 204, 114, 319, 0.2534, 0.2773 },
		uncommon = { 234, 204, 346, 316, 0.2642, 0.2741 },
	},
	halo = {
		artifact = { 542, 2, 718, 190, 0.1895, 0.2546, 0.7843, 0.8098 },
		epic = { 2, 2, 178, 200, 0.1993, 0.2583, 0.8074, 0.7988 },
		legendary = { 362, 2, 538, 194, 0.1933, 0.2416, 0.8033, 0.8104 },
		rare = { 182, 2, 358, 195, 0.2, 0.2553, 0.8, 0.8055 },
		uncommon = { 722, 2, 898, 186, 0.2251, 0.2423, 0.8199, 0.819 },
	},
	sheet = { 1024, 512 },
}
