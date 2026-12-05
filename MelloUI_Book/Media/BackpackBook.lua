--------------------------------------------------------------------------------
-- MelloUI Book - the backpack's numbers (2.1.116). Made by Tools/make_book_backpack.py from the cut pieces of the
-- approved sketch (docs/plans/backpack-oldschool.md): do not edit by hand, run the tool again.
--   pieces[name] = { x0, y0, x1, y1, w, h }   backpack.tga (size: atlas): its px box, its drawn size (UI units)
--   strips[name] = { v0, v1, period, h }      backpack_strips.tga (size: strips): its rows, its repeat's width and
--                                             its height (units); u past 1 is the next copy (REPEAT across)
--   rails[name] = { u0, u1, w, period }       backpack_rails.tga (size: rails): its columns, its width and its
--                                             repeat's height (units; REPEAT down)
--   stone = { w, h }                          backpack_stone.tga, one copy's size (units; REPEAT both ways)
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
		GROUP_H = 29,
		GROUP_HEAD_H = 22,
		GROUP_TEXT_IN = 28,
		HEAD = 22,
		HEAD_H = 18,
		HEAD_PAD = 30,
		LINE_GAP = 13,
		MONEY_IN = 8,
		MONEY_Y = 48.65,
		ROW_GAP = 15,
		SELL_IN = 9,
		SELL_W = 72,
		SIDE = 25,
		TEXT_IN = 11,
		TOP = 107,
		WORTH_IN = 9,
	},
	atlas = { 512, 512 },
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
	pieces = {
		bin_lit = { 386, 186, 450, 250, 35.376, 35.376 },
		bin_pressed = { 2, 327, 66, 391, 35.376, 35.376 },
		bin_rest = { 70, 327, 134, 391, 35.376, 35.376 },
		broom_lit = { 138, 327, 202, 391, 35.376, 35.376 },
		broom_pressed = { 206, 327, 270, 391, 35.376, 35.376 },
		broom_rest = { 274, 327, 338, 391, 35.376, 35.376 },
		cog_lit = { 342, 327, 406, 391, 35.376, 35.376 },
		cog_pressed = { 410, 327, 474, 391, 35.376, 35.376 },
		cog_rest = { 2, 395, 66, 459, 35.376, 35.376 },
		divider = { 250, 395, 263, 441, 7.7, 26.6 },
		field_left = { 70, 395, 148, 452, 45.5, 33.25 },
		field_right = { 152, 395, 194, 452, 24.5, 33.25 },
		foot_left = { 346, 2, 455, 139, 63.35, 80.15 },
		foot_right = { 2, 186, 109, 323, 62.3, 80.15 },
		line_left = { 64, 463, 101, 483, 16.8, 9.2 },
		line_right = { 105, 463, 142, 483, 16.8, 9.2 },
		plate_group_left = { 267, 395, 331, 429, 33.882, 18 },
		plate_group_right = { 335, 395, 389, 429, 28.588, 18 },
		plate_sub_left = { 393, 395, 455, 429, 32.824, 18 },
		plate_sub_right = { 2, 463, 60, 497, 30.706, 18 },
		plus = { 198, 395, 246, 443, 20, 19.87 },
		rim = { 113, 186, 200, 271, 41, 40.057 },
		rim_pale = { 204, 186, 291, 271, 41, 40.057 },
		slot = { 295, 186, 382, 271, 41, 40.057 },
		top_left = { 2, 2, 195, 182, 112.35, 105 },
		top_right = { 199, 2, 342, 182, 83.3, 105 },
	},
	rails = {
		rail_left = { 2, 57, 31.85, 175 },
		rail_right = { 61, 111, 29.05, 175 },
	},
	rails_size = { 128, 256 },
	soft = {
		field = 8.4,
		line = 4.8,
		plate_group = 10.588,
		plate_sub = 10.588,
	},
	stone = { 224, 189 },
	strips = {
		field = { 327, 384, 105, 33.25 },
		foot = { 186, 323, 105, 80.15 },
		line = { 464, 484, 80, 9.2 },
		plate_group = { 426, 460, 158.824, 18 },
		plate_sub = { 388, 422, 158.824, 18 },
		top = { 2, 182, 154, 105 },
	},
	strips_size = { 256, 512 },
}
