--------------------------------------------------------------------------------
-- MelloUI Oldschool - the chat's and the quest tracker's frames, the action bars' backdrop and the trade window in
-- the Book's look (2.1.117). Made by Tools/make_book_hud.py from ChatGPT's redraws of the picks
-- (docs/plans/hud-trade-oldschool.md): do not edit by hand, run the tool again.
--   pieces[name] = { x0, y0, x1, y1, w, h, a, b }   Media/Hud/hud.tga (size: atlas): its px box; its drawn size in
--                                                  UI units (0: drawn by its use's size); a three-slice piece's ends
--                                                  (px of the file; 0: whole)
--   strips[name] = { v0, v1, depth }   Media/Hud/strips.tga (size: strips_size): its rows, repeating across (u past 1
--                                      the next copy); its depth in units (0: by its use)
--   rails[name] = { u0, u1, depth }    Media/Hud/rails.tga (size: rails_size): its columns, repeating down
--   frame                              the chat's and tracker's frame: U units a px of its pieces, the inner line's
--                                      px (the rest of in_corner's and fr_inner's depth the shadow on the paper),
--                                      its corner's radius (px)
--   bar                                the bars' backdrop: the rail's band (px of its strip and of the corners),
--                                      its share of an action button's side; the trough's fill rows (px of the master
--                                      cut, at half)
--   stone                              Media/Hud/stone.tga: one copy's size (units; REPEAT both ways)
--   paper                              Media/Hud/paper.tga: the same, the paper in the chat's and tracker's frame
--   trade                              trade.tga, panel.tga, glow.tga: each piece's px (w, h), its share of its file
--                                      (u, v: nine slices from the file's top left) and its corner square (margin, px)
--------------------------------------------------------------------------------
local _, ns = ...
ns.HudBookData = {
	atlas = { 1024, 1024 },
	bar = {
		band = 37,
		corner_band = 37,
		share = 0.353,
		trough_fill = { 23, 74 },
	},
	frame = {
		U = 0.522,
		line = 16,
		radius = 10,
	},
	paper = 133.653,
	pieces = {
		banner = { 672, 526, 973, 589, 0, 0, 0, 0 },
		bar_corner = { 188, 602, 242, 656, 0, 0, 0, 0 },
		bar_inner = { 237, 761, 274, 798, 0, 0, 0, 0 },
		brass = { 568, 761, 785, 773, 0, 0, 15, 15 },
		cap_bl = { 2, 761, 41, 800, 20.361, 20.361, 0, 0 },
		cap_br = { 45, 761, 84, 799, 20.361, 19.839, 0, 0 },
		cap_tl = { 939, 713, 978, 754, 20.361, 21.405, 0, 0 },
		cap_tr = { 982, 713, 1022, 753, 20.883, 20.883, 0, 0 },
		close = { 246, 602, 300, 656, 0, 0, 0, 0 },
		divider = { 2, 2, 23, 522, 0, 0, 60, 60 },
		head = { 2, 713, 276, 757, 0, 0, 23, 23 },
		in_corner = { 534, 761, 564, 791, 15.662, 15.662, 0, 0 },
		input = { 278, 761, 530, 793, 0, 0, 13, 13 },
		line = { 789, 761, 975, 767, 0, 0, 20, 20 },
		money = { 672, 713, 769, 756, 0, 0, 13, 13 },
		money_lit = { 720, 661, 820, 708, 0, 0, 15, 15 },
		name = { 773, 713, 935, 756, 0, 0, 20, 20 },
		ring = { 27, 2, 123, 98, 0, 0, 0, 0 },
		round_cog_lit = { 313, 2, 385, 74, 0, 0, 0, 0 },
		round_cog_pressed = { 389, 2, 461, 74, 0, 0, 0, 0 },
		round_cog_rest = { 465, 2, 537, 74, 0, 0, 0, 0 },
		round_fold_lit = { 541, 2, 613, 74, 0, 0, 0, 0 },
		round_fold_pressed = { 617, 2, 689, 74, 0, 0, 0, 0 },
		round_fold_rest = { 693, 2, 765, 74, 0, 0, 0, 0 },
		round_people_lit = { 769, 2, 841, 74, 0, 0, 0, 0 },
		round_people_pressed = { 845, 2, 917, 74, 0, 0, 0, 0 },
		round_people_rest = { 921, 2, 993, 74, 0, 0, 0, 0 },
		round_plain_lit = { 2, 526, 74, 598, 0, 0, 0, 0 },
		round_plain_pressed = { 78, 526, 150, 598, 0, 0, 0, 0 },
		round_plain_rest = { 154, 526, 226, 598, 0, 0, 0, 0 },
		round_speech_lit = { 230, 526, 302, 598, 0, 0, 0, 0 },
		round_speech_pressed = { 306, 526, 378, 598, 0, 0, 0, 0 },
		round_speech_rest = { 382, 526, 454, 598, 0, 0, 0, 0 },
		rule = { 2, 804, 682, 810, 0, 0, 30, 30 },
		section = { 88, 761, 233, 799, 0, 0, 20, 20 },
		slot = { 222, 2, 309, 80, 0, 0, 0, 0 },
		slot_lit = { 127, 2, 218, 83, 0, 0, 0, 0 },
		tab_hover = { 280, 713, 472, 757, 0, 0, 20, 20 },
		tab_lit = { 458, 526, 668, 590, 0, 0, 26, 26 },
		tab_rest = { 476, 713, 668, 757, 0, 0, 20, 20 },
		tbtn_lit = { 2, 602, 184, 657, 0, 0, 19, 19 },
		tbtn_off = { 304, 602, 482, 653, 0, 0, 17, 17 },
		tbtn_pressed = { 669, 602, 848, 652, 0, 0, 17, 17 },
		tbtn_rest = { 486, 602, 665, 653, 0, 0, 17, 17 },
		trough = { 2, 661, 716, 709, 0, 0, 50, 50 },
	},
	rails = {
		bar_left = { 2, 39, 0 },
		bar_right = { 43, 80, 0 },
		fr_inner_left = { 84, 114, 15.662 },
		fr_inner_right = { 118, 148, 15.662 },
		fr_outer_left = { 152, 168, 8.353 },
		fr_outer_right = { 172, 188, 8.353 },
	},
	rails_size = { 256, 512 },
	stone = 96,
	strips = {
		bar_bottom = { 2, 39, 0 },
		bar_top = { 43, 80, 0 },
		fr_inner_bottom = { 84, 114, 15.662 },
		fr_inner_top = { 118, 148, 15.662 },
		fr_outer_bottom = { 152, 168, 8.353 },
		fr_outer_top = { 172, 188, 8.353 },
	},
	strips_size = { 512, 256 },
	trade = {
		frame = {
			h = 1024,
			margin = 134,
			u = 0.966,
			v = 1,
			w = 989,
		},
		glow = {
			h = 312,
			margin = 20,
			u = 0.902,
			v = 0.609,
			w = 231,
		},
		panel = {
			h = 432,
			margin = 13,
			u = 0.51,
			v = 0.844,
			w = 261,
		},
	},
}
