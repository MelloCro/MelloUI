--------------------------------------------------------------------------------
-- MelloUI Oldschool - the controls' art in the Book's look (2.1.116). Made by Tools/make_book_controls.py from the
-- Book's own cut pieces (docs/plans/oldschool-controls-unified.md): do not edit by hand, run the tool again.
--   file, size             Media/Controls/controls.tga and its px
--   stone, stoneUnits      Media/Controls/stone.tga (REPEAT both ways), one copy's size in UI units
--   pieces[name] = { x0, y0, x1, y1,   its box in the file (px)
--                    l, t, r, b,       its solid part in that box (px from the box's top left): what is laid on the
--                                      control's rect, the soft edge round it past it
--                    a, b,             a three-slice piece's ends (px: left and right, or top and bottom); 0: whole
--                    cx, cy }          as a panel in nine slices: its corners, from the solid part's edges (px)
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
		button_lit = { 458, 2, 545, 62, 2, 2, 85, 58, 23.76, 23.76, 0, 0 },
		button_rest = { 549, 2, 636, 62, 2, 2, 85, 58, 23.76, 23.76, 0, 0 },
		chip = { 330, 202, 483, 242, 1, 0, 151, 39, 22, 24, 0, 0 },
		close = { 640, 2, 697, 59, 2, 2, 55, 55, 0, 0, 0, 0 },
		field = { 171, 2, 286, 64, 2, 2, 113, 60, 28, 28, 25.9, 25.2 },
		field_search = { 290, 2, 454, 64, 2, 2, 162, 60, 77, 28, 0, 0 },
		glow = { 2, 202, 240, 248, 3, 2, 236, 43, 35.2, 35.2, 0, 0 },
		knob = { 244, 202, 287, 245, 4, 3, 40, 40, 0, 0, 0, 0 },
		mark = { 291, 202, 326, 237, 2, 1, 33, 29, 0, 0, 0, 0 },
		thumb = { 967, 2, 992, 54, 2, 2, 23, 50, 14.4, 14.4, 0, 0 },
		tick_off = { 35, 2, 99, 66, 4, 3, 62, 61, 0, 0, 0, 0 },
		tick_on = { 103, 2, 167, 66, 3, 3, 61, 61, 0, 0, 0, 0 },
		track = { 2, 2, 31, 198, 2, 2, 27, 194, 25.2, 25.2, 0, 0 },
		zoom = { 701, 2, 963, 58, 2, 3, 260, 53, 56, 56, 0, 0 },
	},
	size = { 1024, 512 },
	stone = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Controls\\stone",
	stoneUnits = 310,
})
