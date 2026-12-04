--------------------------------------------------------------------------------
-- MelloUI Dungeon Call - its look per theme (2.1.116)
--
-- The user's picks of 2026-12-03, drawn with ChatGPT for each look (masters in Workspace\BuildData\masters:
-- dungeon_call_notice, dungeon_call_card; their game pieces built by dungeon_call_sketch\build_game_art.py, which
-- printed ART below): the notice "M1 o1 d1" (Modern's slate plaque in a gold rim with the gate in a big gold ring;
-- Oldschool's carved stone in aged gold with acanthus ends and the gate in a square gold frame; the Default skin's
-- dark stone in burnished gold with the group finder's eye in a gold ring), the call card "MB, OB, DB" (the crowned
-- window: the picture's socket in the middle of the top edge, the theme's ornament each side). Drawn as picked, never
-- stretched: the notice is a three-slice (its ends fixed, the plain middle laid side by side as the words need), the
-- card its drawing at 2 picture pixels a unit. The words are the game's, never painted in.
--
--   D.Look.Theme() -> "modern" | "oldschool" | "default"     the look in use (MelloUI.Skin.Current)
--   D.Look.Art(theme) -> the theme's pieces (ART)
--   D.Look.Lay(tex, theme, piece[, x0, x1])    a piece's file and its part of the canvas on a texture, sized in UI
--                                              units (x0, x1: a share of its width, for the middle cut short)
--------------------------------------------------------------------------------

local _, ns = ...
local D = ns.DungeonCall
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI

local Look = {}
D.Look = Look

local MEDIA = "Interface\\AddOns\\MelloUI_DungeonCall\\Media\\"

-- each piece: { width px, height px, its share of the canvas across, down }; the notice at 3 px a unit, the card's
-- pieces at 2 (build_game_art.py's GAME_PX, the card builder's PX)
local ART = {
	modern = {
		left = { 282, 244, 0.550781, 0.953125 },
		mid = { 925, 244, 0.903320, 0.953125 },
		right = { 105, 244, 0.820312, 0.953125 },
		open = { 173, 173, 0.675781, 0.675781 },
		shut = { 173, 173, 0.675781, 0.675781 },
		notice = { h = 81.33, text = 94.0, mid = 40.67, pic = { 48.98, 40.5, 57.67 } },
		card = { 796, 689, 0.777344, 0.672852 },
		join = { 300, 60, 0.585938, 0.937500 },
		no = { 220, 60, 0.859375, 0.937500 },
		close = { 52, 53, 0.812500, 0.828125 },
		cardAt = { w = 398.0, h = 344.5, panel = { 7.0, 56.5, 391.0, 336.5 }, title = 76.5, words = 100.5 },
	},
	oldschool = {
		left = { 336, 227, 0.656250, 0.886719 },
		mid = { 1262, 227, 0.616211, 0.886719 },
		right = { 178, 227, 0.695312, 0.886719 },
		open = { 161, 161, 0.628906, 0.628906 },
		shut = { 161, 161, 0.628906, 0.628906 },
		notice = { h = 75.67, text = 112.33, mid = 39.84, pic = { 67.49, 37.23, 53.67 } },
		card = { 791, 640, 0.772461, 0.625000 },
		join = { 300, 60, 0.585938, 0.937500 },
		no = { 220, 60, 0.859375, 0.937500 },
		close = { 52, 51, 0.812500, 0.796875 },
		cardAt = { w = 395.5, h = 320.0, panel = { 5.5, 48.0, 389.5, 313.0 }, title = 53.0, words = 77.0 },
	},
	default = {
		left = { 306, 245, 0.597656, 0.957031 },
		mid = { 1143, 245, 0.558105, 0.957031 },
		right = { 92, 245, 0.718750, 0.957031 },
		open = { 208, 208, 0.812500, 0.812500 },
		shut = { 208, 208, 0.812500, 0.812500 },
		notice = { h = 81.67, text = 102.67, mid = 41.16, pic = { 42.12, 40.51, 69.33 } },
		card = { 796, 671, 0.777344, 0.655273 },
		join = { 300, 60, 0.585938, 0.937500 },
		no = { 220, 60, 0.859375, 0.937500 },
		close = { 52, 52, 0.812500, 0.812500 },
		cardAt = { w = 398.0, h = 335.5, panel = { 5.5, 48.0, 389.5, 326.5 }, title = 66.5, words = 90.5 },
	},
}
Look.ART = ART

-- picture pixels a UI unit: the notice's pieces 3, the card's 2
local PX = { left = 3, mid = 3, right = 3, open = 3, shut = 3, card = 2, join = 2, no = 2, close = 2 }
Look.PX = PX

function Look.Theme()
	local Skin = MelloUI.Skin
	local theme = Skin and Skin.Current and Skin.Current() or "modern"
	return ART[theme] and theme or "modern"
end

function Look.Art(theme)
	return ART[theme] or ART.modern
end

-- a piece's size in UI units
function Look.Size(theme, piece)
	local p = Look.Art(theme)[piece]
	return p[1] / PX[piece], p[2] / PX[piece]
end

function Look.Lay(tex, theme, piece, x0, x1)
	local p = Look.Art(theme)[piece]
	x0, x1 = x0 or 0, x1 or 1
	tex:SetTexture(MEDIA .. theme .. "\\" .. piece .. ".tga")
	tex:SetTexCoord(p[3] * x0, p[3] * x1, 0, p[4])
	tex:SetSize(p[1] * (x1 - x0) / PX[piece], p[2] / PX[piece])
end
