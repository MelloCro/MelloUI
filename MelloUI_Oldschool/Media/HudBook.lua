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
--   paper                              Media/Hud/paper.tga: the same, the paper in the chat's frame
--   sheet                              Media/Hud/tracker_sheet.tga (size): the Quest Tracker's frame WHOLE, ChatGPT's
--                                      painting itself -- px of the file: box = the rails' outer edges (left, top,
--                                      right, bottom), band = the stone band's rows, line = its lower line's end,
--                                      page = the page's edge in from the rail's outer edge, mid = from here the
--                                      page is even down its length, foot = the foot's first row; and the foot once
--                                      more under the painting, fading in over `fade` rows: foot_at = its first row
--                                      in the file, foot_rows = how many; rise = how far the top caps' paint
--                                      stands over the box's top (measured: the first row of alpha over 16)
--   inset                              a trade side's panel (the paper inside ChatGPT's inset outline: the pieces
--                                      inset_tl .. inset_br, the strips inset_top / inset_bottom, the rails
--                                      inset_left / inset_right): paper = how far in the paper starts, across /
--                                      down = an edge's one repeat, strip / rail = the units one copy of
--                                      strips.tga's width / rails.tga's height stands for
--   trade                              trade.tga, glow.tga: each piece's px (w, h), its share of its file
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
		button_out = 0.05,
		cap_out = {
			bl = { 6.667, 6.667 },
			br = { 7.333, 6.667 },
			tl = { 8.667, 6 },
			tr = { 8.667, 6 },
		},
		line = 10,
		radius = 0,
		ring_out = 0.08,
	},
	inset = {
		across = 21.333,
		down = 42.667,
		paper = 1.364,
		rail = 170.667,
		strip = 170.667,
	},
	paper = 106.923,
	pieces = {
		banner = { 216, 602, 517, 665, 0, 0, 60, 60 },
		bar_corner = { 707, 602, 761, 656, 0, 0, 0, 0 },
		bar_inner = { 981, 829, 1018, 866, 0, 0, 0, 0 },
		brass = { 753, 877, 970, 889, 0, 0, 15, 15 },
		cap_bl = { 438, 2, 503, 79, 33.935, 40.2, 0, 0 },
		cap_br = { 507, 2, 573, 79, 34.458, 40.2, 0, 0 },
		cap_tl = { 188, 2, 248, 86, 31.325, 43.855, 0, 0 },
		cap_tr = { 127, 2, 184, 91, 29.759, 46.465, 0, 0 },
		close = { 765, 602, 819, 656, 0, 0, 0, 0 },
		divider = { 2, 2, 23, 522, 0, 0, 60, 60 },
		head = { 368, 670, 827, 718, 0, 0, 32, 32 },
		icon_check = { 831, 670, 879, 718, 0, 0, 0, 0 },
		icon_check_s = { 258, 877, 284, 903, 0, 0, 0, 0 },
		icon_chevron = { 883, 670, 931, 718, 0, 0, 0, 0 },
		icon_chevron_s = { 288, 877, 314, 903, 0, 0, 0, 0 },
		icon_cross = { 935, 670, 983, 718, 0, 0, 0, 0 },
		icon_cross_s = { 318, 877, 344, 903, 0, 0, 0, 0 },
		icon_exclaim = { 2, 725, 50, 773, 0, 0, 0, 0 },
		icon_exclaim_s = { 348, 877, 374, 903, 0, 0, 0, 0 },
		icon_flag = { 54, 725, 102, 773, 0, 0, 0, 0 },
		icon_flag_s = { 378, 877, 404, 903, 0, 0, 0, 0 },
		icon_gear = { 106, 725, 154, 773, 0, 0, 0, 0 },
		icon_gear_s = { 408, 877, 434, 903, 0, 0, 0, 0 },
		icon_minus = { 158, 725, 206, 773, 0, 0, 0, 0 },
		icon_minus_s = { 438, 877, 464, 903, 0, 0, 0, 0 },
		icon_pin = { 210, 725, 258, 773, 0, 0, 0, 0 },
		icon_pin_s = { 468, 877, 494, 903, 0, 0, 0, 0 },
		icon_play = { 262, 725, 310, 773, 0, 0, 0, 0 },
		icon_play_s = { 498, 877, 524, 903, 0, 0, 0, 0 },
		icon_plus = { 314, 725, 362, 773, 0, 0, 0, 0 },
		icon_plus_s = { 528, 877, 554, 903, 0, 0, 0, 0 },
		icon_question = { 366, 725, 414, 773, 0, 0, 0, 0 },
		icon_question_s = { 558, 877, 584, 903, 0, 0, 0, 0 },
		icon_stop = { 418, 725, 466, 773, 0, 0, 0, 0 },
		icon_stop_s = { 588, 877, 614, 903, 0, 0, 0, 0 },
		in_corner = { 730, 877, 749, 896, 9.92, 9.92, 0, 0 },
		input = { 2, 877, 254, 909, 0, 0, 13, 13 },
		inset_bl = { 618, 877, 642, 901, 8, 8, 0, 0 },
		inset_br = { 646, 877, 670, 901, 8, 8, 0, 0 },
		inset_tl = { 674, 877, 698, 901, 8, 8, 0, 0 },
		inset_tr = { 702, 877, 726, 901, 8, 8, 0, 0 },
		line = { 2, 913, 188, 919, 0, 0, 20, 20 },
		medal_lit = { 762, 526, 826, 590, 0, 0, 0, 0 },
		medal_pressed = { 830, 526, 894, 590, 0, 0, 0, 0 },
		medal_rest = { 898, 526, 962, 590, 0, 0, 0, 0 },
		money = { 394, 829, 491, 872, 0, 0, 13, 13 },
		money_lit = { 720, 777, 820, 824, 0, 0, 15, 15 },
		name = { 495, 829, 708, 869, 0, 0, 6, 14 },
		quest_bar = { 470, 725, 475, 773, 0, 0, 14.4, 14.4 },
		quest_rule = { 2, 923, 394, 927, 0, 0, 98, 98 },
		ring = { 27, 2, 123, 98, 0, 0, 0, 0 },
		round_cog_lit = { 577, 2, 649, 74, 0, 0, 0, 0 },
		round_cog_pressed = { 653, 2, 725, 74, 0, 0, 0, 0 },
		round_cog_rest = { 729, 2, 801, 74, 0, 0, 0, 0 },
		round_fold_lit = { 805, 2, 877, 74, 0, 0, 0, 0 },
		round_fold_pressed = { 881, 2, 953, 74, 0, 0, 0, 0 },
		round_fold_rest = { 2, 526, 74, 598, 0, 0, 0, 0 },
		round_people_lit = { 78, 526, 150, 598, 0, 0, 0, 0 },
		round_people_pressed = { 154, 526, 226, 598, 0, 0, 0, 0 },
		round_people_rest = { 230, 526, 302, 598, 0, 0, 0, 0 },
		round_plain_lit = { 306, 526, 378, 598, 0, 0, 0, 0 },
		round_plain_pressed = { 382, 526, 454, 598, 0, 0, 0, 0 },
		round_plain_rest = { 458, 526, 530, 598, 0, 0, 0, 0 },
		round_small_lit = { 824, 777, 868, 821, 0, 0, 0, 0 },
		round_small_pressed = { 872, 777, 916, 821, 0, 0, 0, 0 },
		round_small_rest = { 920, 777, 964, 821, 0, 0, 0, 0 },
		round_speech_lit = { 534, 526, 606, 598, 0, 0, 0, 0 },
		round_speech_pressed = { 610, 526, 682, 598, 0, 0, 0, 0 },
		round_speech_rest = { 686, 526, 758, 598, 0, 0, 0, 0 },
		rule = { 192, 913, 872, 919, 0, 0, 30, 30 },
		section = { 712, 829, 977, 869, 0, 0, 27, 27 },
		slot = { 347, 2, 434, 80, 0, 0, 0, 0 },
		slot_lit = { 252, 2, 343, 83, 0, 0, 0, 0 },
		tab_hover = { 2, 829, 194, 873, 0, 0, 20, 20 },
		tab_lit = { 2, 602, 212, 666, 0, 0, 26, 26 },
		tab_rest = { 198, 829, 390, 873, 0, 0, 20, 20 },
		tbtn_lit = { 521, 602, 703, 657, 0, 0, 19, 19 },
		tbtn_off = { 823, 602, 1001, 653, 0, 0, 17, 17 },
		tbtn_pressed = { 185, 670, 364, 720, 0, 0, 17, 17 },
		tbtn_rest = { 2, 670, 181, 721, 0, 0, 17, 17 },
		trough = { 2, 777, 716, 825, 0, 0, 50, 50 },
	},
	rails = {
		bar_left = { 2, 39, 0 },
		bar_right = { 43, 80, 0 },
		fr_inner_left = { 84, 103, 9.92 },
		fr_inner_right = { 107, 126, 9.92 },
		fr_outer_left = { 130, 146, 8.353 },
		fr_outer_right = { 150, 166, 8.353 },
		inset_left = { 170, 184, 4.667 },
		inset_right = { 188, 202, 4.667 },
	},
	rails_size = { 256, 512 },
	sheet = {
		band = { 31, 76 },
		box = { 15, 19, 496.5, 747.5 },
		cap = 42,
		fade = 24,
		foot = 690,
		foot_at = 776,
		foot_rows = 102,
		line = 80,
		mid = 210,
		page = 13,
		past = 6.5,
		rise = 5,
		size = { 512, 1024 },
	},
	stone = 96,
	strips = {
		bar_bottom = { 2, 39, 0 },
		bar_top = { 43, 80, 0 },
		fr_inner_bottom = { 84, 103, 9.92 },
		fr_inner_top = { 107, 126, 9.92 },
		fr_outer_bottom = { 130, 146, 8.353 },
		fr_outer_top = { 150, 166, 8.353 },
		inset_bottom = { 170, 184, 4.667 },
		inset_top = { 188, 202, 4.667 },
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
	},
}
