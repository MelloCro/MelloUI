--------------------------------------------------------------------------------
-- MelloUI Dungeon Call - its look per theme (2.1.116)
--
-- The user's picks of 2026-12-03, drawn with ChatGPT for each look (masters in Workspace\BuildData\masters:
-- dungeon_call_notice, dungeon_call_card; their game pieces built by dungeon_call_sketch\build_game_art.py, which
-- printed ART below): the notice "M1 o1 d1" (Modern's slate plaque in a gold rim with the gate in a big gold ring;
-- the Default skin's dark stone in burnished gold with the group finder's eye in a gold ring), the call card "MB, DB"
-- (the crowned window: the picture's socket in the middle of the top edge, the theme's ornament each side). Drawn as
-- picked, never stretched: the notice is a three-slice (its ends fixed, the plain middle laid side by side as the
-- words need), the card its drawing at 2 picture pixels a unit. The words are the game's, never painted in.
--
-- Oldschool wears D, the Gatehouse (the user's pick of 2026-12-06 for the books' style, "Parchment only":
-- docs/plans/dungeon-call-oldschool.md; masters in Workspace\BuildData\masters\dungeon_call_d, the game's pieces cut by
-- Tools/make_dungeon_call_d.py, which printed ART.oldschool): the notice a parchment bar in iron with the gate in its
-- niche (the gate's pieces wear the niche's shape), the card and the caller's list paintings of their own, every
-- word in the books' inks (QuestInk: dark on the parchment, ivory on the buttons), the buttons D's own in four states
-- (cut by the client: their ends kept, their middle stretched), the role medals in D's ring on D's plates.
--
--   D.Look.Theme() -> "modern" | "oldschool" | "default"     the look in use (MelloUI.Skin.Current)
--   D.Look.Art(theme) -> the theme's pieces (ART)
--   D.Look.Gatehouse(theme) -> true while the theme is D's
--   D.Look.Book(theme) -> true while the card wears take B (2.1.117: D's theme with MelloUI_Oldschool's Book shell)
--   D.Look.Lay(tex, theme, piece[, x0, x1])    a piece's file and its part of the canvas on a texture, sized in UI
--                                              units (x0, x1: a share of its width, for the middle cut short)
--   D.Look.Ink(fs, theme, role, key[, alpha])  a text in D's inks ("title", "text", "faded"; "plate", "lit",
--                                              "faint" the light ones), else painted by the palette key
--   D.Look.Codes(text, theme)                  a text's colour codes (a name in its class colour) in D's inks
--   D.Look.Button(parent, w, h, font, key, onClick) -> b   a drawn button (b.art, b.text)
--   D.Look.DressButton(b, theme, piece, kind)  its art in the theme: `piece` (the drawn one) or D's `kind`
--                                              ("wide", "small", "close") in its states
--   D.Look.Medal(parent, size) -> m            a role in D's ring (m:SetIcon(path), m:SetOn(on))
--------------------------------------------------------------------------------

local _, ns = ...
local D = ns.DungeonCall
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_DungeonCall (look)")
local Shared = Perf.Shared
local W = MelloUI.Widgets
local floor, rawget = math.floor, rawget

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
	-- (D: Tools/make_dungeon_call_d.py's table; cardAt and listAt in UI units from the painting's top left: its
	-- title's middle, the words' panel, the buttons' strip; the list's header plate and the group's places)
	oldschool = {
		gatehouse = true,
		card = { 680, 917, 0.6641, 0.8955 },
		cardAt = { h = 458.4682, panel = { 21.6397, 196.2244, 317.26, 389.1478 }, strip = { 389.1478, 445.6311 },
			title = 65.836, titleX = 169.4498, w = 340.0 },
		close = { 52, 52, 0.8125, 0.8125 },
		close_down = { 52, 52, 0.8125, 0.8125 },
		close_lit = { 52, 52, 0.8125, 0.8125 },
		left = { 691, 207, 0.6748, 0.8086 },
		list = { 1370, 999, 0.6689, 0.9756 },
		listAt = { h = 393.7664, k = 0.3942, panel = { 20.4964, 135.9854, 520.292, 337.7956 },
			places = { 271.9708, 80.0146, 520.292, 127.3139 }, plate = { 117.0657, 80.0146, 270.3942, 127.3139 },
			strip = { 337.7956, 380.365 }, title = { 270.0, 54.1971 }, w = 540.0 },
		mid = { 213, 207, 0.832, 0.8086 },
		-- (capAt: the socket's end, past the gate's right curtain -- 312 px -- where the arrival's unrolling starts)
		notice = { h = 69.0, mid = 38.6667, pic = { 52.1667, 29.8333, 57.6667 }, text = 104.6667, capAt = 104 },
		open = { 173, 173, 0.6758, 0.6758 },
		plate1 = { 118, 36, 0.9219, 0.5625 },
		plate2 = { 138, 62, 0.5391, 0.9688 },
		right = { 109, 207, 0.8516, 0.8086 },
		ring = { 91, 92, 0.7109, 0.7188 },
		rule = { 894, 5, 0.873, 0.625 },
		shut = { 173, 173, 0.6758, 0.6758 },
		small = { 139, 44, 0.543, 0.6875 },
		small_down = { 139, 44, 0.543, 0.6875 },
		small_lit = { 139, 44, 0.543, 0.6875 },
		small_off = { 139, 44, 0.543, 0.6875 },
		wide = { 203, 60, 0.793, 0.9375 },
		wide_down = { 201, 60, 0.7852, 0.9375 },
		wide_lit = { 204, 60, 0.7969, 0.9375 },
		wide_off = { 201, 60, 0.7852, 0.9375 },
		-- (2.1.117, take B: Tools/make_dungeon_call_b.py's table -- ChatGPT's pieces for take B, order DCC1: the
		-- picture, the ring's gatehouse and the role plates, taken plain and open lit; the role medallions are
		-- Oldschool's own, Kit:BookRole)
		b_emblem = { 120, 121, 0.9375, 0.9453 },
		b_picture = { 675, 273, 0.6592, 0.5332 },
		b_plate_open = { 156, 64, 0.6094, 1.0 },
		b_plate_taken = { 156, 64, 0.6094, 1.0 },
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

-- picture pixels a UI unit: the notices' pieces 3, the cards' and D's buttons, rings and plates 2, D's list its
-- painting's own (listAt.k units a pixel)
local PX = { left = 3, mid = 3, right = 3, open = 3, shut = 3, card = 2, join = 2, no = 2, close = 2,
	close_lit = 2, close_down = 2, ring = 2, plate1 = 2, plate2 = 2, rule = 2, list = 1 / ART.oldschool.listAt.k }
for _, kind in ipairs({ "wide", "small" }) do
	for _, state in ipairs({ "", "_lit", "_down", "_off" }) do
		PX[kind .. state] = 2
	end
end
-- (take B's: the picture at its stored 2.5 px a unit, 270 units across -- the card draws it as wide as its parchment;
-- a plate's 156 px 82 units; the ring's gatehouse is sized by the shell, to the ring's dark inside)
PX.b_picture = 2.5
PX.b_plate_taken, PX.b_plate_open = 156 / 82, 156 / 82
PX.b_emblem = 2
Look.PX = PX

function Look.Theme()
	local Skin = MelloUI.Skin
	local theme = Skin and Skin.Current and Skin.Current() or "modern"
	return ART[theme] and theme or "modern"
end

function Look.Art(theme)
	return ART[theme] or ART.modern
end

function Look.Gatehouse(theme)
	return Look.Art(theme).gatehouse == true
end

-- (2.1.117) take B (the user's pick of 2026-12-09, "7. Dungeon Call card: B"): Oldschool's card inside the Book's
-- window shell (MelloUI_Oldschool's Kit.BookWindow: the rail, the ring, the crimson banner, the close seat, the
-- parchment card; its role medallions Kit:BookRole's), D's own painting where the shell is not there
function Look.Book(theme)
	local Kit = MelloUI.Kit
	return Look.Gatehouse(theme) and Kit and Kit.BookShell and Kit.BookWindow and Kit.BookControl and Kit.BookRole
		and true or false
end

-- a piece's size in UI units
function Look.Size(theme, piece)
	local p = Look.Art(theme)[piece]
	return p[1] / PX[piece], p[2] / PX[piece]
end

-- (a texture D's button cut: its slicing taken off again for a whole piece)
local sliced   -- whether this client cuts textures (known at the first try)
local function Uncut(tex)
	if tex.melloCut then
		tex.melloCut = nil
		tex:SetTextureSliceMargins(0, 0, 0, 0)
		tex:SetScale(1)
	end
end

function Look.Lay(tex, theme, piece, x0, x1)
	local p = Look.Art(theme)[piece]
	x0, x1 = x0 or 0, x1 or 1
	Uncut(tex)
	tex:SetTexture(MEDIA .. theme .. "\\" .. piece .. ".tga")
	tex:SetTexCoord(p[3] * x0, p[3] * x1, 0, p[4])
	tex:SetSize(p[1] * (x1 - x0) / PX[piece], p[2] / PX[piece])
end

-- D's button on `tex` (laid on its button by the caller): its ends (CAP of its width, the sketch's cut) kept at the
-- piece's own scale, its middle stretched to the button's width by the client (a client without the calls shows
-- the piece whole)
local CAP = 0.14
local STRETCHED = (Enum and Enum.UITextureSliceMode and Enum.UITextureSliceMode.Stretched) or 0
local function Cut(tex, theme, piece)
	local p = Look.Art(theme)[piece]
	tex:SetTexture(MEDIA .. theme .. "\\" .. piece .. ".tga")
	tex:SetTexCoord(0, p[3], 0, p[4])
	if sliced == nil then
		sliced = (tex.SetTextureSliceMargins and tex.SetTextureSliceMode and tex.SetScale) and true or false
	end
	if sliced then
		local cap = floor(p[1] * CAP + 0.5)
		tex:SetTextureSliceMargins(cap, 0, cap, 0)
		tex:SetTextureSliceMode(STRETCHED)
		tex:SetScale(1 / PX[piece])
		tex.melloCut = true
	end
end

--------------------------------------------------------------------------------
-- The words: D's inks (QuestInk's, fixed as the books' are), else the palette's
--------------------------------------------------------------------------------

local LIGHT = { plate = "plate", lit = "plateLit", faint = "plateFaint", cream = "plateTitle" }

function Look.Ink(fs, theme, role, key, alpha)
	local QI = rawget(MelloUI, "QuestInk")
	local Kit = MelloUI.Kit
	if Look.Gatehouse(theme) and QI and QI.Ink and QI.INK then
		local light = LIGHT[role]
		if light then
			local c = QI.INK[light]
			if Kit then
				Kit:Unpaint(fs, "text")
			end
			fs:SetTextColor(c[1], c[2], c[3])
		else
			if Kit then
				Kit:Unpaint(fs, "text")
			end
			QI.Ink(fs, role)
		end
		fs:SetAlpha(alpha or 1)
		return
	end
	if QI and QI.Plain then
		QI.Plain(fs)
	end
	fs:SetAlpha(1)
	W.Paint(fs, key, "text", alpha)
end

function Look.Codes(text, theme)
	local QI = rawget(MelloUI, "QuestInk")
	if Look.Gatehouse(theme) and QI and QI.InkCodes then
		return QI.InkCodes(text)
	end
	return text
end

-- a player's name in their class's colour (the card's caller, the list's rows): MelloUI.Colours' -- the player's own
-- class colours from Look > Colours first, the game's after (2026-12-09: the card and the list each read the game's
-- RAID_CLASS_COLORS and skipped the player's picks; f124/customcolours D1)
function Look.ClassName(name, class)
	if type(name) ~= "string" then
		return ""
	end
	local C = rawget(MelloUI, "Colours")
	local hex = C and C.ClassHex and C.ClassHex(class)
	if type(hex) == "string" then
		return "|c" .. hex .. name .. "|r"
	end
	return name
end

--------------------------------------------------------------------------------
-- The buttons: a drawn piece with the hover light (Modern, Default), D's own in its states (rest, lit, pressed, off)
--------------------------------------------------------------------------------

local function ButtonLook(b)
	local kind = b.kind
	if not kind then
		return
	end
	local on = b:IsEnabled() and true or false
	local state = (not on and "_off") or (b.down and "_down") or (b.lit and "_lit") or ""
	if kind == "close" and state == "_off" then
		state = ""
	end
	local piece = kind .. state
	if b.laid ~= piece then
		b.laid = piece
		if kind == "close" then
			Look.Lay(b.art, b.theme, piece)
		else
			Cut(b.art, b.theme, piece)
		end
		b.art:ClearAllPoints()
		b.art:SetAllPoints(b)
	end
	local text = b.text
	if text then
		Look.Ink(text, b.theme, on and "plate" or "faint")
		text:ClearAllPoints()
		text:SetPoint("CENTER", b, "CENTER", 0, (on and b.down) and -1 or 0)
	end
end

local ButtonEnter = Shared("OnEnter on a Dungeon Call button", function(b)
	b.lit = true
	ButtonLook(b)
end, "script")

local ButtonLeave = Shared("OnLeave on a Dungeon Call button", function(b)
	b.lit, b.down = nil, nil
	ButtonLook(b)
end, "script")

local ButtonDown = Shared("OnMouseDown on a Dungeon Call button", function(b)
	b.down = true
	ButtonLook(b)
end, "script")

local ButtonUp = Shared("OnMouseUp on a Dungeon Call button", function(b)
	b.down = nil
	ButtonLook(b)
end, "script")

local ButtonState = Shared("OnEnable / OnDisable / OnShow on a Dungeon Call button", function(b)
	if not b:IsEnabled() then
		b.lit, b.down = nil, nil
	end
	ButtonLook(b)
end, "script")

-- its states followed (once per button)
local function Hooked(b)
	if b.melloStates then
		return
	end
	b.melloStates = true
	Perf.HookScript(b, "OnEnter", ButtonEnter)
	Perf.HookScript(b, "OnLeave", ButtonLeave)
	Perf.HookScript(b, "OnMouseDown", ButtonDown)
	Perf.HookScript(b, "OnMouseUp", ButtonUp)
	Perf.HookScript(b, "OnEnable", ButtonState)
	Perf.HookScript(b, "OnDisable", ButtonState)
	Perf.HookScript(b, "OnShow", ButtonState)
end

function Look.Button(parent, w, h, font, key, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	b.art = b:CreateTexture(nil, "ARTWORK")
	b.art:SetAllPoints()
	if font then
		b.text = W.Text(b, font, nil, key)
		b.text:SetPoint("CENTER", 1, 0)
		b.text:SetJustifyH("CENTER")
	end
	b.key = key
	if onClick then
		Perf.SetScript(b, "OnClick", onClick)
	end
	return b
end

-- the button's art in `theme`: D's `kind` in its states, else the drawn `piece` with the hover light (the button's
-- own size kept either way)
function Look.DressButton(b, theme, piece, kind)
	local w, h = b:GetSize()
	b.theme = theme
	b.laid = nil
	if Look.Gatehouse(theme) and kind then
		b.kind = kind
		Hooked(b)
		b.art:SetDesaturated(false)
		local hl = b.GetHighlightTexture and b:GetHighlightTexture()
		if hl then
			hl:SetAlpha(0)   -- (D's lit piece is its hover)
		end
		ButtonLook(b)
	else
		b.kind = nil
		Look.Lay(b.art, theme, piece)
		b.art:ClearAllPoints()
		b.art:SetAllPoints(b)
		W.HoverLight(b, piece == "close" and "round" or "square")
		local hl = b:GetHighlightTexture()
		if hl then
			hl:SetAlpha(1)
		end
		if b.text then
			Look.Ink(b.text, theme, nil, b.key)
			b.text:ClearAllPoints()
			b.text:SetPoint("CENTER", 1, 0)
		end
	end
	b:SetSize(w, h)
end

--------------------------------------------------------------------------------
-- D's role medal: the role's icon (its round middle) in D's ring
--------------------------------------------------------------------------------

local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local ICON_IN = 0.74          -- the icon's share of the ring (the sketch's)
local ICON_CROP = 0.172       -- the role icons' own rim cut away (their round middle)

local function MedalIcon(m, path)
	m.icon:SetTexture(path)
	m.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
	m.icon:SetShown(path ~= nil)
end

local function MedalOn(m, on)
	m.icon:SetDesaturated(not on)
end

function Look.Medal(parent, size)
	local m = CreateFrame("Button", nil, parent)
	m:SetSize(size, size)
	m.ring = m:CreateTexture(nil, "ARTWORK", nil, 0)
	Look.Lay(m.ring, "oldschool", "ring")
	m.ring:ClearAllPoints()
	m.ring:SetAllPoints(m)
	m.icon = m:CreateTexture(nil, "ARTWORK", nil, 1)
	m.icon:SetPoint("CENTER")
	m.icon:SetSize(size * ICON_IN, size * ICON_IN)
	local mask = m:CreateMaskTexture()
	mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(m.icon)
	m.icon:AddMaskTexture(mask)
	m.SetIcon, m.SetOn = MedalIcon, MedalOn
	W.HoverLight(m, "round")
	return m
end
