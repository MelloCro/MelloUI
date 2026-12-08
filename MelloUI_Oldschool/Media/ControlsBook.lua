--------------------------------------------------------------------------------
-- MelloUI Oldschool - the controls' art in the Book's look (2.1.116). Made by Tools/make_book_controls.py from the
-- Book's own cut pieces (docs/plans/oldschool-controls-unified.md): do not edit by hand, run the tool again.
--   file, size             Media/Controls/controls.tga and its px
--   stone, stoneUnits      Media/Controls/stone.tga (REPEAT both ways), one copy's size in UI units
--   pieces[name] = { x0, y0, x1, y1,   its box in the file (px)
--                    l, t, r, b,       its solid part in that box (px from the box's top left): what is laid on the
--                                      control's rect, the soft edge round it past it
--                    a, b,             a three-slice piece's ends (px: left and right, or top and bottom); 0: whole
--                    cx, cy,           as a panel in nine slices: its corners, from the solid part's edges (px)
--                    u }               a piece laid at one density (a plate, an input, a focus line: its rim keeps
--                                      its width at every size): its solid part's height in UI units; 0: none
-- Handed to the widget set (MelloUI.Widgets.BookControls), which draws them while Oldschool's painted look dresses a
-- window of MelloUI's.
--------------------------------------------------------------------------------
local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local W = MelloUI and MelloUI.Widgets
if not (W and W.BookControls) or (MelloUI.Oldschool and MelloUI.Oldschool.refused) then
	return
end
W.BookControls({
	file = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Controls\\controls",
	pieces = {
		button_lit = { 458, 2, 545, 62, 2, 2, 85, 58, 23.76, 23.76, 0, 0, 0 },
		button_rest = { 549, 2, 636, 62, 2, 2, 85, 58, 23.76, 23.76, 0, 0, 0 },
		chip = { 330, 202, 483, 242, 1, 0, 151, 39, 22, 24, 0, 0, 0 },
		chip_disabled = { 405, 411, 558, 451, 1, 0, 151, 39, 22, 24, 0, 0, 0 },
		chip_hover = { 562, 411, 715, 451, 1, 0, 151, 39, 22, 24, 0, 0, 0 },
		chip_pressed = { 719, 411, 872, 451, 1, 0, 151, 39, 22, 24, 0, 0, 0 },
		chip_rest = { 2, 467, 155, 507, 1, 0, 151, 39, 22, 24, 0, 0, 0 },
		chip_selected = { 159, 467, 312, 507, 1, 0, 151, 39, 22, 24, 0, 0, 0 },
		close = { 640, 2, 697, 59, 2, 2, 55, 55, 0, 0, 0, 0, 0 },
		close_disabled = { 457, 347, 514, 404, 2, 2, 55, 55, 0, 0, 0, 0, 0 },
		close_hover = { 518, 347, 575, 404, 2, 2, 55, 55, 0, 0, 0, 0, 0 },
		close_pressed = { 579, 347, 636, 404, 2, 2, 55, 55, 0, 0, 0, 0, 0 },
		close_rest = { 640, 347, 697, 404, 2, 2, 55, 55, 0, 0, 0, 0, 0 },
		cloth_disabled = { 505, 279, 592, 339, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		cloth_hover = { 596, 279, 683, 339, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		cloth_pressed = { 687, 279, 774, 339, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		cloth_rest = { 778, 279, 865, 339, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		cloth_selected = { 869, 279, 956, 339, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		field = { 171, 2, 286, 64, 2, 2, 113, 60, 28, 28, 25.9, 25.2, 0 },
		field_disabled = { 274, 279, 347, 341, 2, 2, 71, 60, 28, 28, 19.115, 19.115, 26 },
		field_hover = { 351, 279, 424, 341, 2, 2, 71, 60, 28, 28, 19.115, 19.115, 26 },
		field_rest = { 428, 279, 501, 341, 2, 2, 71, 60, 28, 28, 19.115, 19.115, 26 },
		field_search = { 290, 2, 454, 64, 2, 2, 162, 60, 77, 28, 0, 0, 0 },
		focus_chip = { 2, 411, 68, 463, 4, 3, 61, 48, 28, 30, 0, 0, 0 },
		focus_plate = { 564, 202, 629, 274, 4, 4, 61, 68, 29.7, 29.7, 23.455, 23.455, 30 },
		focus_round_20 = { 487, 202, 560, 275, 4, 4, 69, 69, 0, 0, 0, 0, 0 },
		focus_round_26 = { 633, 202, 704, 273, 5, 5, 66, 66, 0, 0, 0, 0, 0 },
		glass = { 316, 467, 347, 498, 1, 1, 30, 30, 0, 0, 0, 0, 0 },
		glow = { 2, 202, 240, 248, 3, 2, 236, 43, 35.2, 35.2, 0, 0, 0 },
		iron_disabled = { 2, 347, 89, 407, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		iron_hover = { 93, 347, 180, 407, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		iron_pressed = { 184, 347, 271, 407, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		iron_rest = { 275, 347, 362, 407, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		iron_selected = { 366, 347, 453, 407, 2, 2, 85, 58, 23.76, 23.76, 17.515, 17.515, 26 },
		knob = { 244, 202, 287, 245, 4, 3, 40, 40, 0, 0, 0, 0, 0 },
		knob_disabled = { 217, 411, 260, 454, 4, 3, 40, 40, 0, 0, 0, 0, 0 },
		knob_hover = { 264, 411, 307, 454, 4, 3, 40, 40, 0, 0, 0, 0, 0 },
		knob_pressed = { 311, 411, 354, 454, 4, 3, 40, 40, 0, 0, 0, 0, 0 },
		knob_rest = { 358, 411, 401, 454, 4, 3, 40, 40, 0, 0, 0, 0, 0 },
		mark = { 291, 202, 326, 237, 2, 1, 33, 29, 0, 0, 0, 0, 0 },
		thumb = { 967, 2, 992, 54, 2, 2, 23, 50, 14.4, 14.4, 0, 0, 0 },
		thumb_disabled = { 72, 411, 97, 463, 2, 2, 23, 50, 14.4, 14.4, 0, 0, 0 },
		thumb_disabled_light = { 101, 411, 126, 463, 2, 2, 23, 50, 14.4, 14.4, 0, 0, 0 },
		thumb_hover = { 130, 411, 155, 463, 2, 2, 23, 50, 14.4, 14.4, 0, 0, 0 },
		thumb_pressed = { 159, 411, 184, 463, 2, 2, 23, 50, 14.4, 14.4, 0, 0, 0 },
		thumb_rest = { 188, 411, 213, 463, 2, 2, 23, 50, 14.4, 14.4, 0, 0, 0 },
		tick_off = { 35, 2, 99, 66, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		tick_off_disabled = { 708, 202, 772, 266, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		tick_off_hover = { 776, 202, 840, 266, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		tick_off_pressed = { 844, 202, 908, 266, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		tick_off_rest = { 912, 202, 976, 266, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		tick_on = { 103, 2, 167, 66, 3, 3, 61, 61, 0, 0, 0, 0, 0 },
		tick_on_disabled = { 2, 279, 66, 343, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		tick_on_hover = { 70, 279, 134, 343, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		tick_on_pressed = { 138, 279, 202, 343, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		tick_on_rest = { 206, 279, 270, 343, 4, 3, 62, 61, 0, 0, 0, 0, 0 },
		track = { 2, 2, 31, 198, 2, 2, 27, 194, 25.2, 25.2, 0, 0, 0 },
		track_dark = { 351, 467, 380, 481, 4, 0, 24, 14, 6.6, 6.6, 0, 0, 0 },
		track_light = { 384, 467, 413, 481, 4, 0, 24, 14, 6.6, 6.6, 0, 0, 0 },
		zoom = { 701, 2, 963, 58, 2, 3, 260, 53, 56, 56, 0, 0, 0 },
		zoom_disabled = { 701, 347, 826, 403, 2, 3, 123, 53, 56, 56, 0, 0, 0 },
		zoom_rest = { 830, 347, 955, 403, 2, 3, 123, 53, 56, 56, 0, 0, 0 },
	},
	size = { 1024, 512 },
	stone = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Controls\\stone",
	stoneUnits = 310,
})
