--------------------------------------------------------------------------------
-- MelloUI Book - the backpack's numbers (2.1.116). Made by Tools/make_book_backpack.py from the cut pieces of the
-- approved sketch (docs/plans/backpack-oldschool.md): do not edit by hand, run the tool again.
--   pieces[name] = { x0, y0, x1, y1, w, h }   backpack.tga (size: atlas): its px box, its drawn size (UI units)
--   strips[name] = { v0, v1, period, h }      backpack_strips.tga (size: strips): its rows, its repeat's width and
--                                             its height (units); u past 1 is the next copy (REPEAT across)
--   rails[name] = { u0, u1, w, period }       backpack_rails.tga (size: rails): its columns, its width and its
--                                             repeat's height (units; REPEAT down)
--   stone = { w, h }                          backpack_stone.tga, one copy's size (units; REPEAT both ways)
--   paper = side                              backpack_paper.tga, one copy's side (units; REPEAT both ways): the
--                                             money strip's paper, under the foot band's hole (lay.foot_paper)
--   lay                                       where the window's parts are (units; BookBag.lua reads them)
--   G                                         the bag window's heights and insets while this look dresses it
--   hole                                      the slot frame's hole (px of its 87 x 85)
--   soft[name]                                a three-part's right end's soft left edge (units): the middle runs
--                                             under it so far
--------------------------------------------------------------------------------
local _, ns = ...
ns.BackpackBookData = {
	G = {
		FOLD_IN = 22,
		FOLD_W = 11,
		FOOT = 81.4,
		FOOT_LEFT = 35.4,
		FOOT_MID = 57.05,
		GROUP_H = 29,
		GROUP_HEAD_H = 22,
		GROUP_TEXT_IN = 28,
		HEAD = 22,
		HEAD_H = 18,
		HEAD_PAD = 30,
		LINE_GAP = 13,
		MONEY_IN = -3.65,
		ROW_GAP = 15,
		SELL_IN = 9,
		SELL_W = 72,
		SIDE = 25,
		TEXT_IN = 11,
		TOP = 107,
		WORTH_IN = 9,
	},
	atlas = { 1024, 512 },
	hole = { 7, 7, 80, 80 },
	lay = {
		button = 33,
		button_y = 82.6,
		buttons = { 42.7, 78.4, 115.5 },
		close = { 31.85, 33.6, 26 },
		field = { 25.9, 68.25, 33.25 },
		field_end = 20.3,
		field_mid_y = 15.925,
		foot_h = 80.15,
		foot_paper = { 28.35, 27.3, 42, 72.1 },
		grab = 59.5,
		rail_under = 7,
		soft = 11.2,
		stone = { 21.35, 42, 18.55, 42 },
		strip_in = 26.25,
		strip_y = 55.65,
		text_at = 33.25,
		title = { 91.35, 44.8, 36.75, 17 },
		top_h = 105,
	},
	paper = 93.403,
	pieces = {
		bin_lit = { 150, 216, 214, 280, 35.376, 35.376 },
		bin_pressed = { 218, 216, 282, 280, 35.376, 35.376 },
		bin_rest = { 286, 216, 350, 280, 35.376, 35.376 },
		broom_lit = { 354, 216, 418, 280, 35.376, 35.376 },
		broom_pressed = { 422, 216, 486, 280, 35.376, 35.376 },
		broom_rest = { 490, 216, 554, 280, 35.376, 35.376 },
		cog_lit = { 558, 216, 622, 280, 35.376, 35.376 },
		cog_pressed = { 626, 216, 690, 280, 35.376, 35.376 },
		cog_rest = { 694, 216, 758, 280, 35.376, 35.376 },
		divider = { 762, 216, 777, 269, 7.7, 26.6 },
		field_left = { 2, 216, 93, 282, 45.5, 33.25 },
		field_right = { 97, 216, 146, 282, 24.5, 33.25 },
		foot_left = { 402, 2, 529, 162, 63.35, 80.15 },
		foot_right = { 533, 2, 658, 162, 62.3, 80.15 },
		line_left = { 64, 286, 101, 306, 16.8, 9.2 },
		line_right = { 105, 286, 142, 306, 16.8, 9.2 },
		plate_group_left = { 833, 216, 897, 250, 33.882, 18 },
		plate_group_right = { 901, 216, 955, 250, 28.588, 18 },
		plate_sub_left = { 959, 216, 1021, 250, 32.824, 18 },
		plate_sub_right = { 2, 286, 60, 320, 30.706, 18 },
		plus = { 781, 216, 829, 264, 20, 19.87 },
		rim = { 662, 2, 749, 87, 41, 40.057 },
		rim_pale = { 753, 2, 840, 87, 41, 40.057 },
		slot = { 844, 2, 931, 87, 41, 40.057 },
		top_left = { 2, 2, 227, 212, 112.35, 105 },
		top_right = { 231, 2, 398, 212, 83.3, 105 },
	},
	rails = {
		rail_left = { 2, 66, 31.85, 175 },
		rail_right = { 70, 128, 29.05, 175 },
	},
	rails_size = { 256, 256 },
	soft = {
		field = 8.4,
		line = 4.8,
		plate_group = 10.588,
		plate_sub = 10.588,
	},
	stone = { 224, 189 },
	strips = {
		field = { 380, 446, 105, 33.25 },
		foot = { 216, 376, 105, 80.15 },
		line = { 526, 546, 80, 9.2 },
		plate_group = { 488, 522, 158.824, 18 },
		plate_sub = { 450, 484, 158.824, 18 },
		top = { 2, 212, 154, 105 },
	},
	strips_size = { 256, 1024 },
}
