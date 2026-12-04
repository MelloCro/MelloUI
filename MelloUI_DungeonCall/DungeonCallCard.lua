--------------------------------------------------------------------------------
-- MelloUI Dungeon Call - the call card (2.1.116)
--
-- A click on a call's notice opens its card (the user, 2026-12-03: "i also want the window when you click on the
-- notification"; the pick "MB, OB, DB": the crowned window, each look's own drawing, DungeonCallLook.lua): the title
-- under the crown, the dungeon, its levels, who calls and as what, the three roles (the ones still open and yours to
-- take lit, the others faint, with how many are open), then Join as <role> and Not Now. A role medallion picks the
-- role you join as. Laid as the sketch laid it (dungeon_call_sketch\build_card_art.py: the words' region 380 units
-- wide under the title, the buttons on the panel's foot, the close top right). The pad walks it (MelloUI.Gamepad).
-- Made at its first open.
--
--   D.OpenCard(call)   D.CloseCard()   D.CardEnded(call)
--------------------------------------------------------------------------------

local _, ns = ...
local D = ns.DungeonCall
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_DungeonCall (card)")
local Shared = Perf.Shared
local W = MelloUI.Widgets
local Look = D.Look
local T, Tr = D.T, D.Tr
local ipairs, pcall, rawget = ipairs, pcall, rawget

local TEXT = {
	title = "Dungeon Call",
	levels = "Levels %d to %d",
	from = "%s (%s, level %d) is looking for:",
	fromNoLevel = "%s (%s) is looking for:",
	ended = "This call has ended.",
	taken = "taken",
	open = "%d open",
	notYours = "not your class",
	joinAs = "Join as %s",
	notNow = "Not now",
}

local C = {
	WORDS_W = 380,      -- the words' region (the sketch's), centred on the panel
	HEAD = { 14, 12 },
	ROLE = 44, ROLE_GAP = 34, ROLE_TOP = 92,
	JOIN = { 150, 30 }, NO = { 110, 30 }, BTN_GAP = 6, BTN_FOOT = 12,
	CLOSE = 26, CLOSE_IN = 6,
	ICONS = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\",
	ICON = { T = "role_tank", H = "role_healer", D = "role_damage" },
	GLOW = "Interface\\AddOns\\MelloUI\\Media\\Textures\\SoftGlowRound.tga",
}

local B = { roles = {} }   -- the parts: frame, ground, title, head, levels, from, roles, join, no, close
local shown, picked, laidTheme

local function ClassName(name, class)
	local colours = rawget(_G, "RAID_CLASS_COLORS")
	local c = colours and class and colours[class]
	if c and c.WrapTextInColorCode then
		local ok, text = pcall(c.WrapTextInColorCode, c, name)
		if ok and type(text) == "string" then
			return text
		end
	end
	return name
end

-- the role you can take: open in the call and your class's
local function Takes(c, letter)
	if D.Wants(c, letter) <= 0 then
		return false
	end
	for _, mine in ipairs(D.ClassLetters()) do
		if mine == letter then
			return true
		end
	end
	return false
end

local function Ended(c)
	return c.ended or (D.Now() - c.at > T.LIFE)
end

-- the roles, the Join button's words, as the call and your pick stand
local function Refresh()
	local c = shown
	if not c then
		return
	end
	local over = Ended(c)
	for _, letter in ipairs(T.ORDER) do
		local r = B.roles[letter]
		local can = Takes(c, letter) and not over
		r.medal:SetOn(can)
		r.medal:SetAlpha(can and 1 or 0.5)
		r.glow:SetShown(can and picked == letter)
		local n = D.Wants(c, letter)
		r.word:SetText(D.RoleName(letter))
		W.Paint(r.word, can and "text" or "mutedText", "text")
		if n <= 0 then
			r.sub:SetText(Tr(TEXT.taken))
		elseif not Takes(c, letter) then
			r.sub:SetText(Tr(TEXT.open):format(n))
		else
			r.sub:SetText(Tr(TEXT.open):format(n))
		end
		W.Paint(r.sub, can and "selectedTrim" or "mutedText", "text")
	end
	local can = picked and not over
	B.join.text:SetText(Tr(TEXT.joinAs):format(D.RoleName(picked or "D")))
	B.join:SetEnabled(can and true or false)
	B.join.art:SetDesaturated(not can)
	B.join:SetAlpha(can and 1 or 0.6)
	if over then
		B.from:SetText(Tr(TEXT.ended))
	end
end

local RoleClick = Shared("OnClick on a Dungeon Call role", function(self)
	if shown and Takes(shown, self.letter) and not Ended(shown) then
		picked = self.letter
		MelloUI:PlayUISound("check_on")
		Refresh()
	end
end, "script")

local JoinClick = Shared("OnClick on Dungeon Call's Join", function()
	local c = shown
	if c and picked and D.Join(c, picked) then
		MelloUI:PlayUISound("check_on")
		D.CloseCard()
	else
		Refresh()
	end
end, "script")

local NoClick = Shared("OnClick on Dungeon Call's Not Now", function()
	D.NotNow(shown)
	D.CloseCard()
end, "script")

local CloseClick = Shared("OnClick on the Dungeon Call card's close", function()
	D.CloseCard()
end, "script")

-- its standard place: over the game screen's middle
local function CardPlace(f)
	MelloUI:PlayPoint(f, "CENTER", "CENTER", 0, 60)
	return true
end

local function Live()
	return D.M.isEnabled
end

-- a drawn button: its art, its words, the hover light
local function Button(parent, piece, w, h, font, key, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	b.art = b:CreateTexture(nil, "ARTWORK")
	b.art:SetAllPoints()
	b.piece = piece
	b.text = W.Text(b, font, nil, key)
	b.text:SetPoint("CENTER", 1, 0)
	b.text:SetJustifyH("CENTER")
	W.HoverLight(b, "square")
	Perf.SetScript(b, "OnClick", onClick)
	return b
end

local function Build()
	if B.frame then
		return B.frame
	end
	local f = CreateFrame("Frame", "MelloUIDungeonCallCard", UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	B.frame = f
	-- dragged by itself, its place kept (the one mover and store)
	MelloUI:RegisterMover(f, f, { key = "dungeonCallCard", plainDrag = "always", group = "window", label = TEXT.title,
		page = "DungeonCall", default = CardPlace, when = Live })
	B.ground = f:CreateTexture(nil, "BACKGROUND")
	B.ground:SetPoint("TOPLEFT")
	B.title = W.Text(f, "MelloUIFont_GameFontNormalLarge", TEXT.title, "selectedTrim")
	B.title:SetJustifyH("CENTER")
	B.head = W.Text(f, "MelloUIFont_GameFontNormalLarge", nil, "selectedTrim")
	B.levels = W.Text(f, "MelloUIFont_GameFontHighlight", nil, "text")
	B.levels:SetPoint("TOPLEFT", B.head, "BOTTOMLEFT", 0, -4)
	B.from = W.Text(f, "MelloUIFont_GameFontHighlight", nil, "text")
	B.from:SetPoint("TOPLEFT", B.levels, "BOTTOMLEFT", 0, -10)
	for _, letter in ipairs(T.ORDER) do
		local r = {}
		r.glow = f:CreateTexture(nil, "ARTWORK")
		r.glow:SetTexture(C.GLOW)
		r.glow:SetBlendMode("ADD")
		-- (the pick's soft light round its ring, not over its name)
		r.glow:SetSize(C.ROLE * 1.45, C.ROLE * 1.45)
		W.Paint(r.glow, "selectedTrim", "vertex", 0.8)
		r.medal = W.RoundIcon(f, C.ROLE, C.ICONS .. C.ICON[letter])
		r.medal.letter = letter
		Perf.SetScript(r.medal, "OnClick", RoleClick)
		r.glow:SetPoint("CENTER", r.medal, "CENTER")
		r.word = W.Text(f, "MelloUIFont_GameFontHighlightSmall", nil, "text")
		r.word:SetPoint("TOP", r.medal, "BOTTOM", 0, -3)
		r.word:SetJustifyH("CENTER")
		r.sub = W.Text(f, "MelloUIFont_GameFontHighlightSmall", nil, "selectedTrim")
		r.sub:SetPoint("TOP", r.word, "BOTTOM", 0, -1)
		r.sub:SetJustifyH("CENTER")
		B.roles[letter] = r
	end
	B.join = Button(f, "join", C.JOIN[1], C.JOIN[2], "MelloUIFont_GameFontNormal", "selectedTrim", JoinClick)
	B.no = Button(f, "no", C.NO[1], C.NO[2], "MelloUIFont_GameFontNormal", "text", NoClick)
	B.close = CreateFrame("Button", nil, f)
	B.close:SetSize(C.CLOSE, C.CLOSE)
	B.close.art = B.close:CreateTexture(nil, "ARTWORK")
	B.close.art:SetAllPoints()
	W.HoverLight(B.close, "round")
	Perf.SetScript(B.close, "OnClick", CloseClick)
	-- (2.1.49's pad: the D-pad walks its buttons, B closes it)
	local Pad = rawget(MelloUI, "Gamepad")
	if Pad and Pad.Window then
		Pad.Window(f, {})
	end
	return f
end

-- the card laid in the look in use (the drawing, the places of the words, the buttons)
local function Lay()
	local theme = Look.Theme()
	local A = Look.Art(theme).cardAt
	local f = B.frame
	f:SetSize(A.w, A.h)
	Look.Lay(B.ground, theme, "card")
	local px0, py0, px1, py1 = A.panel[1], A.panel[2], A.panel[3], A.panel[4]
	local cx = (px0 + px1) / 2
	B.title:ClearAllPoints()
	B.title:SetPoint("TOP", f, "TOPLEFT", cx + 2, -(A.title + 2))
	local Kit = MelloUI.Kit
	if Kit and Kit.TitleFont then
		pcall(Kit.TitleFont, Kit, B.title, true)
	end
	local left = cx - C.WORDS_W / 2
	B.head:ClearAllPoints()
	B.head:SetPoint("TOPLEFT", f, "TOPLEFT", left + C.HEAD[1], -(A.words + C.HEAD[2]))
	local total = 3 * C.ROLE + 2 * C.ROLE_GAP
	for i, letter in ipairs(T.ORDER) do
		local medal = B.roles[letter].medal
		medal:ClearAllPoints()
		medal:SetPoint("TOPLEFT", f, "TOPLEFT", cx - total / 2 + (i - 1) * (C.ROLE + C.ROLE_GAP),
			-(A.words + C.ROLE_TOP))
	end
	local by = py1 - C.BTN_FOOT - C.JOIN[2]
	B.join:ClearAllPoints()
	B.join:SetPoint("TOPLEFT", f, "TOPLEFT", cx - C.BTN_GAP - C.JOIN[1], -by)
	B.no:ClearAllPoints()
	B.no:SetPoint("TOPLEFT", f, "TOPLEFT", cx + C.BTN_GAP, -by)
	for _, b in ipairs({ B.join, B.no }) do
		local w, h = b:GetSize()
		Look.Lay(b.art, theme, b.piece)
		b.art:ClearAllPoints()
		b.art:SetAllPoints()
		b:SetSize(w, h)
	end
	B.no.text:SetText(Tr(TEXT.notNow))
	Look.Lay(B.close.art, theme, "close")
	B.close.art:ClearAllPoints()
	B.close.art:SetAllPoints()
	B.close:ClearAllPoints()
	B.close:SetPoint("TOPLEFT", f, "TOPLEFT", px1 - C.CLOSE - C.CLOSE_IN, -(py0 + C.CLOSE_IN))
	laidTheme = theme
end

function D.OpenCard(c)
	if not c then
		return
	end
	local f = Build()
	shown = c
	Lay()
	B.title:SetText(Tr(TEXT.title))
	B.head:SetText(c.name or "")
	B.levels:SetText(Tr(TEXT.levels):format(c.lo or 0, c.hi or 0))
	local who = ClassName(c.who or "", c.class)
	if c.level and c.level > 0 then
		B.from:SetText(Tr(TEXT.from):format(who, D.RoleName(c.role), c.level))
	else
		B.from:SetText(Tr(TEXT.fromNoLevel):format(who, D.RoleName(c.role)))
	end
	-- the first role you can take is picked
	picked = nil
	for _, letter in ipairs(T.ORDER) do
		if Takes(c, letter) then
			picked = letter
			break
		end
	end
	Refresh()
	if not f:IsShown() then
		if f:GetNumPoints() == 0 then
			CardPlace(f)   -- (a place of the player's own is put back as it shows: the mover)
		end
		MelloUI:PlayUISound("window_open")
	end
	f:Show()
end

function D.CloseCard()
	local f = B.frame
	if f and f:IsShown() then
		f:Hide()
		MelloUI:PlayUISound("window_close")
	end
	shown = nil
end

function D.CardEnded(c)
	if shown == c and B.frame and B.frame:IsShown() then
		Refresh()
	end
end

-- the look switched while it shows: laid again
MelloUI:On("skin", function()
	if B.frame and B.frame:IsShown() and laidTheme ~= Look.Theme() then
		D.OpenCard(shown)
	end
end, "Dungeon Call's card")

-- (the tests')
D.CardParts = B
