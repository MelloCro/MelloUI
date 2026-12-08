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
--                                      in the file, foot_rows = how many
--   minimap                            Media/Hud/minimap_sheet.tga: the minimap's frame WHOLE, ChatGPT's painting, and
--                                      Services' rail plate under it -- `frame` a sheet as above (row0 = its
--                                      first row in the file); `plate` the plate whole: pic = its picture's box, rim
--                                      = its rim's outer edges, inside = the rows its buttons stand in (first, one
--                                      past the last); open, label, time = the opening's, the parchment label's and
--                                      the time plate's boxes (px of the file: left, top, right, bottom). The round
--                                      buttons WHOLE (out of the concept, and ChatGPT's further ones) are pieces
--                                      icon_b_<name> (and _s), their square frame.button_out of the ring more a
--                                      side; the plain ring for a button without one: mm_mid_rest / _lit / _pressed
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
	minimap = {
		frame = {
			box = { 25.11, 23.477, 486.073, 485.665 },
			fade = 16.332,
			foot = 442.998,
			foot_at = 520,
			foot_rows = 85,
			line = 82.679,
			mid = 122.488,
			row0 = 0,
			size = { 512, 1024 },
		},
		label = { 80.434, 38.38, 347.049, 73.085 },
		open = { 37.767, 82.679, 473.825, 473.825 },
		plate = {
			inside = { 627.754, 666.035 },
			pic = { 19, 613, 492, 682 },
			rim = { 24.981, 620.178, 485.945, 675.206 },
		},
		time = { 377.263, 38.788, 467.904, 73.085 },
	},
	paper = 106.923,
	pieces = {
		banner = { 352, 602, 653, 665, 0, 0, 60, 60 },
		bar_corner = { 843, 602, 897, 656, 0, 0, 0, 0 },
		bar_inner = { 271, 929, 308, 966, 0, 0, 0, 0 },
		brass = { 589, 973, 806, 985, 0, 0, 15, 15 },
		cap_bl = { 606, 2, 671, 79, 33.935, 40.2, 0, 0 },
		cap_br = { 675, 2, 741, 79, 34.458, 40.2, 0, 0 },
		cap_tl = { 188, 2, 248, 86, 31.325, 43.855, 0, 0 },
		cap_tr = { 127, 2, 184, 91, 29.759, 46.465, 0, 0 },
		close = { 901, 602, 955, 656, 0, 0, 0, 0 },
		divider = { 2, 2, 23, 522, 0, 0, 60, 60 },
		head = { 550, 670, 1009, 718, 0, 0, 32, 32 },
		icon_b_anvil = { 2, 725, 50, 773, 0, 0, 0, 0 },
		icon_b_anvil_s = { 568, 929, 596, 957, 0, 0, 0, 0 },
		icon_b_bed = { 54, 725, 102, 773, 0, 0, 0, 0 },
		icon_b_bed_s = { 600, 929, 628, 957, 0, 0, 0, 0 },
		icon_b_book = { 106, 725, 154, 773, 0, 0, 0, 0 },
		icon_b_book_s = { 632, 929, 660, 957, 0, 0, 0, 0 },
		icon_b_chest = { 158, 725, 206, 773, 0, 0, 0, 0 },
		icon_b_chest_s = { 664, 929, 692, 957, 0, 0, 0, 0 },
		icon_b_compass = { 347, 2, 427, 82, 0, 0, 0, 0 },
		icon_b_envelope = { 210, 725, 258, 773, 0, 0, 0, 0 },
		icon_b_envelope_s = { 696, 929, 724, 957, 0, 0, 0, 0 },
		icon_b_gavel = { 262, 725, 310, 773, 0, 0, 0, 0 },
		icon_b_gavel_s = { 728, 929, 756, 957, 0, 0, 0, 0 },
		icon_b_gear = { 314, 725, 362, 773, 0, 0, 0, 0 },
		icon_b_gear_s = { 760, 929, 788, 957, 0, 0, 0, 0 },
		icon_b_helmet = { 366, 725, 414, 773, 0, 0, 0, 0 },
		icon_b_helmet_s = { 792, 929, 820, 957, 0, 0, 0, 0 },
		icon_b_horn = { 418, 725, 466, 773, 0, 0, 0, 0 },
		icon_b_horn_s = { 824, 929, 852, 957, 0, 0, 0, 0 },
		icon_b_horseshoe = { 470, 725, 518, 773, 0, 0, 0, 0 },
		icon_b_horseshoe_s = { 856, 929, 884, 957, 0, 0, 0, 0 },
		icon_b_magnifier = { 431, 2, 511, 82, 0, 0, 0, 0 },
		icon_b_minus = { 824, 829, 870, 875, 0, 0, 0, 0 },
		icon_b_minus_s = { 34, 973, 60, 999, 0, 0, 0, 0 },
		icon_b_mirror = { 522, 725, 570, 773, 0, 0, 0, 0 },
		icon_b_mirror_s = { 888, 929, 916, 957, 0, 0, 0, 0 },
		icon_b_plus = { 874, 829, 920, 875, 0, 0, 0, 0 },
		icon_b_plus_s = { 64, 973, 90, 999, 0, 0, 0, 0 },
		icon_b_pouch = { 574, 725, 622, 773, 0, 0, 0, 0 },
		icon_b_pouch_s = { 920, 929, 948, 957, 0, 0, 0, 0 },
		icon_b_scroll = { 626, 725, 674, 773, 0, 0, 0, 0 },
		icon_b_scroll_s = { 952, 929, 980, 957, 0, 0, 0, 0 },
		icon_b_tongs = { 678, 725, 726, 773, 0, 0, 0, 0 },
		icon_b_tongs_s = { 984, 929, 1012, 957, 0, 0, 0, 0 },
		icon_b_wing = { 730, 725, 778, 773, 0, 0, 0, 0 },
		icon_b_wing_s = { 2, 973, 30, 1001, 0, 0, 0, 0 },
		icon_check = { 782, 725, 830, 773, 0, 0, 0, 0 },
		icon_check_s = { 94, 973, 120, 999, 0, 0, 0, 0 },
		icon_chevron = { 834, 725, 882, 773, 0, 0, 0, 0 },
		icon_chevron_s = { 124, 973, 150, 999, 0, 0, 0, 0 },
		icon_cross = { 886, 725, 934, 773, 0, 0, 0, 0 },
		icon_cross_s = { 154, 973, 180, 999, 0, 0, 0, 0 },
		icon_exclaim = { 938, 725, 986, 773, 0, 0, 0, 0 },
		icon_exclaim_s = { 184, 973, 210, 999, 0, 0, 0, 0 },
		icon_flag = { 2, 777, 50, 825, 0, 0, 0, 0 },
		icon_flag_s = { 214, 973, 240, 999, 0, 0, 0, 0 },
		icon_gear = { 54, 777, 102, 825, 0, 0, 0, 0 },
		icon_gear_s = { 244, 973, 270, 999, 0, 0, 0, 0 },
		icon_minus = { 106, 777, 154, 825, 0, 0, 0, 0 },
		icon_minus_s = { 274, 973, 300, 999, 0, 0, 0, 0 },
		icon_pin = { 158, 777, 206, 825, 0, 0, 0, 0 },
		icon_pin_s = { 304, 973, 330, 999, 0, 0, 0, 0 },
		icon_play = { 210, 777, 258, 825, 0, 0, 0, 0 },
		icon_play_s = { 334, 973, 360, 999, 0, 0, 0, 0 },
		icon_plus = { 262, 777, 310, 825, 0, 0, 0, 0 },
		icon_plus_s = { 364, 973, 390, 999, 0, 0, 0, 0 },
		icon_question = { 314, 777, 362, 825, 0, 0, 0, 0 },
		icon_question_s = { 394, 973, 420, 999, 0, 0, 0, 0 },
		icon_stop = { 366, 777, 414, 825, 0, 0, 0, 0 },
		icon_stop_s = { 424, 973, 450, 999, 0, 0, 0, 0 },
		in_corner = { 566, 973, 585, 992, 9.92, 9.92, 0, 0 },
		input = { 312, 929, 564, 961, 0, 0, 13, 13 },
		inset_bl = { 454, 973, 478, 997, 8, 8, 0, 0 },
		inset_br = { 482, 973, 506, 997, 8, 8, 0, 0 },
		inset_tl = { 510, 973, 534, 997, 8, 8, 0, 0 },
		inset_tr = { 538, 973, 562, 997, 8, 8, 0, 0 },
		line = { 810, 973, 996, 979, 0, 0, 20, 20 },
		medal_lit = { 914, 526, 978, 590, 0, 0, 0, 0 },
		medal_pressed = { 2, 602, 66, 666, 0, 0, 0, 0 },
		medal_rest = { 70, 602, 134, 666, 0, 0, 0, 0 },
		mm_mid_lit = { 418, 777, 466, 825, 0, 0, 0, 0 },
		mm_mid_pressed = { 470, 777, 518, 825, 0, 0, 0, 0 },
		mm_mid_rest = { 522, 777, 570, 825, 0, 0, 0, 0 },
		money = { 442, 881, 539, 924, 0, 0, 13, 13 },
		money_lit = { 720, 829, 820, 876, 0, 0, 15, 15 },
		name = { 543, 881, 756, 921, 0, 0, 6, 14 },
		quest_bar = { 574, 777, 579, 825, 0, 0, 14.4, 14.4 },
		quest_rule = { 2, 1015, 394, 1019, 0, 0, 98, 98 },
		ring = { 27, 2, 123, 98, 0, 0, 0, 0 },
		round_cog_lit = { 745, 2, 817, 74, 0, 0, 0, 0 },
		round_cog_pressed = { 821, 2, 893, 74, 0, 0, 0, 0 },
		round_cog_rest = { 897, 2, 969, 74, 0, 0, 0, 0 },
		round_fold_lit = { 2, 526, 74, 598, 0, 0, 0, 0 },
		round_fold_pressed = { 78, 526, 150, 598, 0, 0, 0, 0 },
		round_fold_rest = { 154, 526, 226, 598, 0, 0, 0, 0 },
		round_people_lit = { 230, 526, 302, 598, 0, 0, 0, 0 },
		round_people_pressed = { 306, 526, 378, 598, 0, 0, 0, 0 },
		round_people_rest = { 382, 526, 454, 598, 0, 0, 0, 0 },
		round_plain_lit = { 458, 526, 530, 598, 0, 0, 0, 0 },
		round_plain_pressed = { 534, 526, 606, 598, 0, 0, 0, 0 },
		round_plain_rest = { 610, 526, 682, 598, 0, 0, 0, 0 },
		round_small_lit = { 924, 829, 968, 873, 0, 0, 0, 0 },
		round_small_pressed = { 972, 829, 1016, 873, 0, 0, 0, 0 },
		round_small_rest = { 2, 881, 46, 925, 0, 0, 0, 0 },
		round_speech_lit = { 686, 526, 758, 598, 0, 0, 0, 0 },
		round_speech_pressed = { 762, 526, 834, 598, 0, 0, 0, 0 },
		round_speech_rest = { 838, 526, 910, 598, 0, 0, 0, 0 },
		rule = { 2, 1005, 682, 1011, 0, 0, 30, 30 },
		section = { 2, 929, 267, 969, 0, 0, 27, 27 },
		slot = { 515, 2, 602, 80, 0, 0, 0, 0 },
		slot_lit = { 252, 2, 343, 83, 0, 0, 0, 0 },
		tab_hover = { 50, 881, 242, 925, 0, 0, 20, 20 },
		tab_lit = { 138, 602, 348, 666, 0, 0, 26, 26 },
		tab_rest = { 246, 881, 438, 925, 0, 0, 20, 20 },
		tbtn_lit = { 657, 602, 839, 657, 0, 0, 19, 19 },
		tbtn_off = { 2, 670, 180, 721, 0, 0, 17, 17 },
		tbtn_pressed = { 367, 670, 546, 720, 0, 0, 17, 17 },
		tbtn_rest = { 184, 670, 363, 721, 0, 0, 17, 17 },
		trough = { 2, 829, 716, 877, 0, 0, 50, 50 },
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
