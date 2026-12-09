--------------------------------------------------------------------------------
-- MelloUI Oldschool - the widget column's rows in the Book look (2.1.117: ChatGPT's paintings, used as made). Made
-- by Tools/make_book_widget.py (docs/plans/hud-meter-threat.md, docs/plans/design-overhaul.md): do not edit by hand,
-- run the tool again.
--   frame: a row's frame as Kit.BookHud's sheet lays a painting at one density (BH.Sheet's `data`: size, box, row0,
--     line, mid, foot, fade, foot_at, foot_rows, unit, cols -- px of Media/Widget/frame.tga); height: the units its
--     rails' box takes in a row of the column's standard height.
--   sheet, parts: parts.tga and its pieces as Kit.BookHud reads them (BH.AddSheet) -- x0, y0, x1, y1, the drawn
--     width and depth, the two ends kept whole where the piece is cut in three (px of the file): icon_w_ring (the
--     portrait ring, Kit:BookCoin's), w_badge, w_star_silver, w_star_gold, the three-slices w_plate, w_trough,
--     w_fill_red, w_fill_gold, w_fold, w_yes / w_no / w_coin _rest / _lit / _pressed (the answer coins),
--     icon_w_<glyph> (and _s; BH.Icon), w_emb_<kind> (an emblem).
--   ring: the ring's opening, of its width. share: of a round piece's own square, its measured part (BH.Part's
--     share): coin (an answer coin's ring), badge, star_silver, star_gold.
--   type: where the texts stand as the concept WGT0 draws them, in units (their sizes the column's own) -- face, the
--     drawn plate's (w_plate's) inner face's middle under its top, the title's capitals centred on it; drop, a
--     title-line value's cap top under the title's; tip, the plate's tip past its word's last ink -- and the
--     title face's numbers of the size it is drawn at (Alegreya Bold, as the client sets a line): cap, a capital's
--     height; top, a capital's top under the string's top.
--------------------------------------------------------------------------------
local _, ns = ...
ns.WidgetBookData = {
	ring = 0.8011,
	frame = {
		fade = 6.338,
		file = "frame",
		foot = 55.7746,
		foot_at = 102,
		foot_rows = 45,
		height = 60,
		line = 5.7042,
		mid = 37.3944,
		row0 = 0,
		unit = 0.6667,
		box = { 1.9014, 2.2183, 465.2113, 92.2183 },
		cols = { 35, 422, 467, 475, 3 },
		size = { 1024, 256 },
	},
	parts = {
		icon_w_check = { 800, 151, 848, 199, 0, 0, 0, 0 },
		icon_w_check_s = { 950, 267, 976, 293, 0, 0, 0, 0 },
		icon_w_cross = { 852, 151, 900, 199, 0, 0, 0, 0 },
		icon_w_cross_s = { 980, 267, 1006, 293, 0, 0, 0, 0 },
		icon_w_list = { 904, 151, 952, 199, 0, 0, 0, 0 },
		icon_w_list_s = { 2, 319, 28, 345, 0, 0, 0, 0 },
		icon_w_padlock = { 956, 151, 1004, 199, 0, 0, 0, 0 },
		icon_w_padlockOpen = { 2, 267, 50, 315, 0, 0, 0, 0 },
		icon_w_padlockOpen_s = { 32, 319, 58, 345, 0, 0, 0, 0 },
		icon_w_padlock_s = { 62, 319, 88, 345, 0, 0, 0, 0 },
		icon_w_pause = { 54, 267, 102, 315, 0, 0, 0, 0 },
		icon_w_pause_s = { 92, 319, 118, 345, 0, 0, 0, 0 },
		icon_w_play = { 106, 267, 154, 315, 0, 0, 0, 0 },
		icon_w_play_s = { 122, 319, 148, 345, 0, 0, 0, 0 },
		icon_w_reply = { 158, 267, 206, 315, 0, 0, 0, 0 },
		icon_w_reply_s = { 152, 319, 178, 345, 0, 0, 0, 0 },
		icon_w_ring = { 2, 2, 147, 147, 72.5645, 72.5645, 0, 0 },
		icon_w_skip = { 210, 267, 258, 315, 0, 0, 0, 0 },
		icon_w_skip_s = { 182, 319, 208, 345, 0, 0, 0, 0 },
		icon_w_stop = { 262, 267, 310, 315, 0, 0, 0, 0 },
		icon_w_stop_s = { 212, 319, 238, 345, 0, 0, 0, 0 },
		icon_w_way = { 314, 267, 362, 315, 0, 0, 0, 0 },
		icon_w_way_s = { 242, 319, 268, 345, 0, 0, 0, 0 },
		w_badge = { 747, 151, 796, 200, 24.732, 24.732, 0, 0 },
		w_coin_lit = { 234, 151, 287, 204, 26.3291, 26.3291, 0, 0 },
		w_coin_pressed = { 291, 151, 344, 204, 26.3291, 26.3291, 0, 0 },
		w_coin_rest = { 348, 151, 401, 204, 26.3291, 26.3291, 0, 0 },
		w_emb_auction = { 151, 2, 263, 114, 0, 0, 0, 0 },
		w_emb_corpse = { 267, 2, 379, 114, 0, 0, 0, 0 },
		w_emb_fight = { 383, 2, 495, 114, 0, 0, 0, 0 },
		w_emb_ready = { 499, 2, 611, 114, 0, 0, 0, 0 },
		w_emb_resurrect = { 615, 2, 727, 114, 0, 0, 0, 0 },
		w_emb_summon = { 731, 2, 843, 114, 0, 0, 0, 0 },
		w_emb_threat = { 847, 2, 959, 114, 0, 0, 0, 0 },
		w_emb_timed = { 2, 151, 114, 263, 0, 0, 0, 0 },
		w_emb_whisper = { 118, 151, 230, 263, 0, 0, 0, 0 },
		w_fill_gold = { 452, 319, 599, 336, 73.4864, 8.5, 6, 6 },
		w_fill_red = { 603, 319, 750, 336, 73.4864, 8.5, 6, 6 },
		w_fold = { 464, 267, 797, 311, 166.701, 22, 10, 22 },
		w_no_lit = { 405, 151, 458, 204, 26.3291, 26.3291, 0, 0 },
		w_no_pressed = { 462, 151, 515, 204, 26.3291, 26.3291, 0, 0 },
		w_no_rest = { 519, 151, 572, 204, 26.3291, 26.3291, 0, 0 },
		w_plate = { 801, 267, 946, 307, 72.2951, 20, 7, 17 },
		w_star_gold = { 366, 267, 411, 312, 22.4096, 22.4096, 0, 0 },
		w_star_silver = { 415, 267, 460, 312, 22.2754, 22.2754, 0, 0 },
		w_trough = { 272, 319, 448, 345, 88.1214, 13, 8, 8 },
		w_yes_lit = { 576, 151, 629, 204, 26.3291, 26.3291, 0, 0 },
		w_yes_pressed = { 633, 151, 686, 204, 26.3291, 26.3291, 0, 0 },
		w_yes_rest = { 690, 151, 743, 204, 26.3291, 26.3291, 0, 0 },
	},
	share = {
		badge = 0.8895,
		coin = 0.9875,
		star_gold = 0.8925,
		star_silver = 0.8978,
	},
	sheet = { 1024, 512 },
	type = {
		cap = 0.4835,
		drop = 5.4814,
		face = 10.1639,
		tip = 12.8644,
		top = 0.263,
	},
}
