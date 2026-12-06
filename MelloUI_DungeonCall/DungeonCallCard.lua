--------------------------------------------------------------------------------
-- MelloUI Dungeon Call - the call card (2.1.116)
--
-- A click on a call's notice opens its card (the user, 2026-12-03: "i also want the window when you click on the
-- notification"; the pick "MB, OB, DB": the crowned window, each look's own drawing, DungeonCallLook.lua): the title
-- under the crown, the dungeon, its levels, who calls and as what, the three roles (the ones still open and yours to
-- take lit, the others faint, with how many are open), then Join as <role> and Not Now. A role medallion picks the
-- role you join as. Laid as the sketch laid it (dungeon_call_sketch\build_card_art.py: the words' region 380 units
-- wide under the title, the buttons on the panel's foot, the close top right). Oldschool's is D's (the user's pick of
-- 2026-12-06, the Gatehouse; Tools/make_dungeon_call_d.py --sketch): its title on the painting's plate, the words
-- centred on the parchment under the gate's picture, a rule under the levels, the roles in D's rings on D's plates
-- (the role and how many are open on the plate), D's buttons on the strip at the foot. The pad walks it
-- (MelloUI.Gamepad). Made at its first open.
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
	GLOW_K = 1.45,      -- the pick's light round its ring, the ring's size times this
}

-- D's places (Tools/make_dungeon_call_d.py --sketch), in units: from the words' panel's top (the dungeon's name,
-- its levels, the rule, who calls, the medals' middles, the plates' tops), the medals' step, the buttons on the
-- strip's middle (their left from the panel's middle), the close from the right and above the title's middle
local G = {
	HEAD = 22, LEVELS = 42, RULE = { 54, 240, 2.5, 0.75 }, FROM = 70, FROM_IN = 12,
	MEDAL = 46, MEDAL_Y = 110, MEDAL_STEP = 86,
	PLATE = { 137, 68, 31 }, WORD = 11.33, SUB = 20.47, FADED = 0.55,
	JOIN = { -141, 152, 30 }, NO = { 19, 112, 30 },
	CLOSE = { 50, 12, 24 },
}

local B = { roles = {} }   -- the parts: frame, ground, title, head, levels, from, rule, roles, join, no, close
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
	local theme = laidTheme
	local gate = Look.Gatehouse(theme)
	local over = Ended(c)
	for _, letter in ipairs(T.ORDER) do
		local r = B.roles[letter]
		local can = Takes(c, letter) and not over
		local medal = gate and r.dmedal or r.medal
		medal:SetOn(can)
		medal:SetAlpha(can and 1 or 0.5)
		r.glow:SetShown(can and picked == letter)
		local n = D.Wants(c, letter)
		r.word:SetText(D.RoleName(letter))
		if n <= 0 then
			r.sub:SetText(Tr(TEXT.taken))
		else
			r.sub:SetText(Tr(TEXT.open):format(n))
		end
		if gate then
			-- (on D's plate: both lines in the title ink, the plate and its words faint when not yours to take)
			local a = can and 1 or G.FADED
			Look.Ink(r.word, theme, "title", nil, a)
			Look.Ink(r.sub, theme, "title", nil, a)
			r.plate:SetAlpha(a)
		else
			Look.Ink(r.word, theme, nil, can and "text" or "mutedText")
			Look.Ink(r.sub, theme, nil, can and "selectedTrim" or "mutedText")
		end
	end
	local can = picked and not over
	B.join.text:SetText(Tr(TEXT.joinAs):format(D.RoleName(picked or "D")))
	B.join:SetEnabled(can and true or false)
	if gate then
		B.join:SetAlpha(1)   -- (D's off piece shows it)
	else
		B.join.art:SetDesaturated(not can)
		B.join:SetAlpha(can and 1 or 0.6)
	end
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
	B.from = W.Text(f, "MelloUIFont_GameFontHighlight", nil, "text")
	-- (D's rule under the levels)
	B.rule = f:CreateTexture(nil, "ARTWORK")
	for _, letter in ipairs(T.ORDER) do
		local r = {}
		r.glow = f:CreateTexture(nil, "ARTWORK")
		r.glow:SetTexture(C.GLOW)
		r.glow:SetBlendMode("ADD")
		-- (the pick's soft light round its ring, not over its name)
		W.Paint(r.glow, "selectedTrim", "vertex", 0.8)
		r.medal = W.RoundIcon(f, C.ROLE, C.ICONS .. C.ICON[letter])
		r.medal.letter = letter
		Perf.SetScript(r.medal, "OnClick", RoleClick)
		-- (D's: the role in D's ring, its plate under it)
		r.dmedal = Look.Medal(f, G.MEDAL)
		r.dmedal:SetIcon(C.ICONS .. C.ICON[letter])
		r.dmedal.letter = letter
		Perf.SetScript(r.dmedal, "OnClick", RoleClick)
		r.plate = f:CreateTexture(nil, "BORDER")
		r.word = W.Text(f, "MelloUIFont_GameFontHighlightSmall", nil, "text")
		r.word:SetJustifyH("CENTER")
		r.sub = W.Text(f, "MelloUIFont_GameFontHighlightSmall", nil, "selectedTrim")
		r.sub:SetJustifyH("CENTER")
		B.roles[letter] = r
	end
	B.join = Look.Button(f, C.JOIN[1], C.JOIN[2], "MelloUIFont_GameFontNormal", "selectedTrim", JoinClick)
	B.no = Look.Button(f, C.NO[1], C.NO[2], "MelloUIFont_GameFontNormal", "text", NoClick)
	B.close = Look.Button(f, C.CLOSE, C.CLOSE, nil, nil, CloseClick)
	-- (2.1.49's pad: the D-pad walks its buttons, B closes it)
	local Pad = rawget(MelloUI, "Gamepad")
	if Pad and Pad.Window then
		Pad.Window(f, {})
	end
	return f
end

local function Title(theme, gate)
	local Kit = MelloUI.Kit
	if Kit and Kit.TitleFont then
		pcall(Kit.TitleFont, Kit, B.title, true)
	end
	Look.Ink(B.title, theme, gate and "title" or nil, "selectedTrim")
end

-- Modern's and the Default skin's: the drawn card, the words from the left of their region
local function LayDrawn(theme, A)
	local f = B.frame
	local px0, py1 = A.panel[1], A.panel[4]
	local py0, px1 = A.panel[2], A.panel[3]
	local cx = (px0 + px1) / 2
	B.title:ClearAllPoints()
	B.title:SetPoint("TOP", f, "TOPLEFT", cx + 2, -(A.title + 2))
	Title(theme, false)
	local left = cx - C.WORDS_W / 2
	B.head:ClearAllPoints()
	B.head:SetPoint("TOPLEFT", f, "TOPLEFT", left + C.HEAD[1], -(A.words + C.HEAD[2]))
	B.levels:ClearAllPoints()
	B.levels:SetPoint("TOPLEFT", B.head, "BOTTOMLEFT", 0, -4)
	B.from:ClearAllPoints()
	B.from:SetPoint("TOPLEFT", B.levels, "BOTTOMLEFT", 0, -10)
	B.from:SetWidth(0)
	for _, fs in ipairs({ B.head, B.levels, B.from }) do
		fs:SetJustifyH("LEFT")
	end
	Look.Ink(B.head, theme, nil, "selectedTrim")
	Look.Ink(B.levels, theme, nil, "text")
	Look.Ink(B.from, theme, nil, "text")
	B.rule:Hide()
	local total = 3 * C.ROLE + 2 * C.ROLE_GAP
	for i, letter in ipairs(T.ORDER) do
		local r = B.roles[letter]
		r.medal:ClearAllPoints()
		r.medal:SetPoint("TOPLEFT", f, "TOPLEFT", cx - total / 2 + (i - 1) * (C.ROLE + C.ROLE_GAP),
			-(A.words + C.ROLE_TOP))
		r.medal:Show()
		r.dmedal:Hide()
		r.plate:Hide()
		r.glow:SetSize(C.ROLE * C.GLOW_K, C.ROLE * C.GLOW_K)
		r.glow:ClearAllPoints()
		r.glow:SetPoint("CENTER", r.medal, "CENTER")
		r.word:ClearAllPoints()
		r.word:SetPoint("TOP", r.medal, "BOTTOM", 0, -3)
		r.sub:ClearAllPoints()
		r.sub:SetPoint("TOP", r.word, "BOTTOM", 0, -1)
	end
	local by = py1 - C.BTN_FOOT - C.JOIN[2]
	B.join:SetSize(C.JOIN[1], C.JOIN[2])
	B.join:ClearAllPoints()
	B.join:SetPoint("TOPLEFT", f, "TOPLEFT", cx - C.BTN_GAP - C.JOIN[1], -by)
	B.no:SetSize(C.NO[1], C.NO[2])
	B.no:ClearAllPoints()
	B.no:SetPoint("TOPLEFT", f, "TOPLEFT", cx + C.BTN_GAP, -by)
	Look.DressButton(B.join, theme, "join")
	Look.DressButton(B.no, theme, "no")
	B.close:SetSize(C.CLOSE, C.CLOSE)
	Look.DressButton(B.close, theme, "close")
	B.close:ClearAllPoints()
	B.close:SetPoint("TOPLEFT", f, "TOPLEFT", px1 - C.CLOSE - C.CLOSE_IN, -(py0 + C.CLOSE_IN))
end

-- D's: the title on the painting's plate, the words centred on the parchment, the roles on D's plates
local function LayGate(theme, A)
	local f = B.frame
	local px0, py0, px1 = A.panel[1], A.panel[2], A.panel[3]
	local cx = (px0 + px1) / 2
	B.title:ClearAllPoints()
	B.title:SetPoint("CENTER", f, "TOPLEFT", A.titleX, -(A.title + 0.5))
	Title(theme, true)
	for _, line in ipairs({ { B.head, G.HEAD, "title" }, { B.levels, G.LEVELS, "text" }, { B.from, G.FROM, "text" } }) do
		local fs = line[1]
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", f, "TOPLEFT", cx, -(py0 + line[2]))
		fs:SetJustifyH("CENTER")
		Look.Ink(fs, theme, line[3])
	end
	-- (who calls: kept on the parchment, a long name in another language wrapping to a second line)
	B.from:SetWidth(px1 - px0 - 2 * G.FROM_IN)
	local rule = G.RULE
	Look.Lay(B.rule, theme, "rule")
	B.rule:SetSize(rule[2], rule[3])
	B.rule:ClearAllPoints()
	B.rule:SetPoint("TOPLEFT", f, "TOPLEFT", cx - rule[2] / 2, -(py0 + rule[1]))
	B.rule:SetAlpha(rule[4])
	B.rule:Show()
	local plate = G.PLATE
	for i, letter in ipairs(T.ORDER) do
		local r = B.roles[letter]
		local mx = cx + (i - 2) * G.MEDAL_STEP
		r.medal:Hide()
		local m = r.dmedal
		m:ClearAllPoints()
		m:SetPoint("CENTER", f, "TOPLEFT", mx, -(py0 + G.MEDAL_Y))
		m:Show()
		r.glow:SetSize(G.MEDAL * C.GLOW_K, G.MEDAL * C.GLOW_K)
		r.glow:ClearAllPoints()
		r.glow:SetPoint("CENTER", m, "CENTER")
		Look.Lay(r.plate, theme, "plate2")
		r.plate:SetSize(plate[2], plate[3])
		r.plate:ClearAllPoints()
		r.plate:SetPoint("TOP", f, "TOPLEFT", mx, -(py0 + plate[1]))
		r.plate:Show()
		r.word:ClearAllPoints()
		r.word:SetPoint("CENTER", r.plate, "TOP", 0, -G.WORD)
		r.sub:ClearAllPoints()
		r.sub:SetPoint("CENTER", r.plate, "TOP", 0, -G.SUB)
	end
	local fy = (A.strip[1] + A.strip[2]) / 2
	for _, b in ipairs({ { B.join, G.JOIN }, { B.no, G.NO } }) do
		local at = b[2]
		b[1]:SetSize(at[2], at[3])
		b[1]:ClearAllPoints()
		b[1]:SetPoint("TOPLEFT", f, "TOPLEFT", cx + at[1], -(fy - at[3] / 2))
		Look.DressButton(b[1], theme, nil, "wide")
	end
	local close = G.CLOSE
	B.close:SetSize(close[3], close[3])
	Look.DressButton(B.close, theme, nil, "close")
	B.close:ClearAllPoints()
	B.close:SetPoint("TOPLEFT", f, "TOPLEFT", A.w - close[1], -(A.title - close[2]))
end

-- the card laid in the look in use (the drawing, the places of the words, the buttons)
local function Lay()
	local theme = Look.Theme()
	local A = Look.Art(theme).cardAt
	local f = B.frame
	f:SetSize(A.w, A.h)
	Look.Lay(B.ground, theme, "card")
	if Look.Gatehouse(theme) then
		LayGate(theme, A)
	else
		LayDrawn(theme, A)
	end
	B.no.text:SetText(Tr(TEXT.notNow))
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
	local from
	if c.level and c.level > 0 then
		from = Tr(TEXT.from):format(who, D.RoleName(c.role), c.level)
	else
		from = Tr(TEXT.fromNoLevel):format(who, D.RoleName(c.role))
	end
	-- (the caller's name in the class colour: deepened to stand on D's parchment)
	B.from:SetText(Look.Codes(from, laidTheme))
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

-- the look switched while it shows: laid again (a Default / Modern switch on the bus's 'skin'; Oldschool on or off
-- on its area's, 'look:copy': the reskin's switch comes after the skin's)
local function Relay()
	if B.frame and B.frame:IsShown() and laidTheme ~= Look.Theme() then
		D.OpenCard(shown)
	end
end
MelloUI:On("skin", Relay, "Dungeon Call's card")
MelloUI:On("look:copy", Relay, "Dungeon Call's card")

-- (the tests')
D.CardParts = B
