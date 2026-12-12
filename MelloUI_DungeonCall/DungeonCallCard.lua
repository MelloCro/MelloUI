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
-- (2.1.117) Oldschool's is take B now (the user's pick of 2026-12-09, "7. Dungeon Call card: B"; the design
-- overhaul's concept DCC0) wherever MelloUI_Oldschool's Book shell is there (Look.Book): the card inside the Book's
-- window painting (Kit.BookWindow -- its rail, the gatehouse in its ring, the title on the crimson banner, the close
-- on its seat, the parchment card; called, never edited), the gatehouse picture under the banner, the words on the
-- parchment, the roles as B's medallions on B's plates (the plain one taken, the lit one open), Join on the crimson
-- plate and Not now on the dark one. The pieces are ChatGPT's for take B (DCC1), cut by Tools/make_dungeon_call_b.py;
-- D's own painting stays where the shell is not.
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

-- (2.1.117) take B's places, in units from the painting's stone page (the dress's d:Page()): the picture's top and
-- its gap to the parchment card, the card's sides in from the page; from the card's top the dungeon, its levels, the
-- rule, who calls, the medallions' middles (B's medallions, MEDAL across, MEDAL_STEP apart), the role plates' tops (B's
-- plates from DCC1, PLATE_W across at their painting's shape: taken the plain one, open the lit one; a role's word and
-- its line WORD and SUB under a plate's top) and the card's room under them; the buttons on the stone under the card.
-- CARD the card's own height.
local BK = {
	W = 360, PROVISIONAL_H = 420, FRAME = "standard",   -- (the standard painting: B's ring, ~71 units across)
	PIC_TOP = 2, CARD_GAP = 3, CARD_SIDE = 4,
	HEAD = 20, LEVELS = 40, RULE = 52, FROM = 66, FROM_IN = 12,
	MEDAL = 60, MEDAL_Y = 114, MEDAL_STEP = 100, PLATE = 148, PLATE_W = 90, WORD = 11, SUB = 25.5, CARD = 189,
	ROLE_FACE = "DialogueOption", ROLE_SIZE = 17,
	BTN_GAP = 8, BTN_H = 30, BTN_FOOT = 8, JOIN_W = 150, NO_W = 112, BTN_SPACE = 12,
	ROLE = { T = "TANK", H = "HEALER", D = "DAMAGER" },   -- (the medallions: Kit:BookRole's, Oldschool's own art)
	OPEN = "b_plate_open", TAKEN = "b_plate_taken",
}

local B = { roles = {} }   -- the parts: frame, ground, title, head, levels, from, rule, roles, join, no, close (B's:
                           -- dress, picture, emblem, joinC, noC; a role's bmedal)
local shown, picked, laidTheme, laidBook

local ClassName = Look.ClassName   -- (the player's class colours first: DungeonCallLook.lua)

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

-- (the user, 2026-12-09, from their game: "there is a line on top of the text" -- a long name wrapped who calls to two
-- lines round its middle, the first over the rule) who calls hangs from its TOP: one line where it always stood (its
-- middle `mid` units under the card's top), its top never above the rule's foot (RULE_GAP under it: the concept's one
-- line sits right under the rule, the face's own room over its capitals the gap), a second line under the first; the
-- medallions, the plates, the card and the buttons move down by what it takes past that one line (the card grows: the
-- words stay at the concept's size, readability first). FROM_LINES at most (the concept's two), cut past them.
-- -> its top, and how far its foot is past the one line's
local FROM_LINES, RULE_GAP = 2, 0
local Num = MelloUI.Safe.Number
local function FromPlace(mid, ruleFoot)
	local fs = B.from
	local h, n = Num(fs:GetStringHeight()), Num(fs.GetNumLines and fs:GetNumLines() or 1)
	if not (h and n and h > 0 and n >= 1) then
		return mid, 0
	end
	local line = h / n
	local top = math.max(mid - line / 2, ruleFoot + RULE_GAP)
	return top, math.max(0, math.floor(top + h - (mid + line / 2) + 0.5))
end

-- (B's) a role's plate laid with DCC1's piece `kind`, BK.PLATE_W across at the painting's own shape
local function BookPlate(r, theme, kind)
	Look.Lay(r.plate, theme, kind)
	local w, h = Look.Size(theme, kind)
	r.plate:SetSize(BK.PLATE_W, h * BK.PLATE_W / w)
end

-- (B's) a plate's line in the concept's serif (the brain, 2026-12-09, by the user's "i want 1-1 similatiry to the
-- concept!": where the concept draws serif, the standard's serif role of its weight -- DialogueOption's Alegreya
-- SemiBold, at the concept's size, ROLE_SIZE (its words span two thirds of the plate); the player's own font pick
-- still wins: the Book shell's BW.Face),
-- written with its text so the face covers its alphabet; its own font object back by name outside take B (Unbook)
local roleBooked = {}   -- [a role's text] = true: it wears the role's face
local ROLE_FONT = "MelloUIFont_GameFontHighlightSmall"
local function RoleText(fs, text)
	local BW, Design = MelloUI.Kit.BookWindow, MelloUI.Design
	local face, size
	if BW and BW.Face then
		face, size = BW.Face(BK.ROLE_FACE, text, fs, nil, BK.ROLE_SIZE)
	end
	if face and MelloUI:SetFace(fs, face, size, Design:Flag("LP")) then
		roleBooked[fs] = true
	end
	fs:SetText(text)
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
		local medal = (laidBook and r.bmedal) or (gate and r.dmedal) or r.medal
		local n = D.Wants(c, letter)
		if laidBook then
			-- (B's: the medallion as painted; greyed only where a place is open but not yours -- a taken one's plate
			-- says so)
			local mine = can or n <= 0
			medal:SetOn(mine)
			medal:SetAlpha(mine and 1 or 0.5)
		else
			medal:SetOn(can)
			medal:SetAlpha(can and 1 or 0.5)
		end
		r.glow:SetShown(can and picked == letter)
		local sub = n <= 0 and Tr(TEXT.taken) or Tr(TEXT.open):format(n)
		if laidBook then
			RoleText(r.word, D.RoleName(letter))
			RoleText(r.sub, sub)
		else
			r.word:SetText(D.RoleName(letter))
			r.sub:SetText(sub)
		end
		if laidBook then
			-- (B's plate as the role stands: the plain one taken, the lit one open -- faint, words and all, only where
			-- a place is open but not yours, as the medallion; dark ink on the parchment)
			local mine = can or n <= 0
			local a = mine and 1 or G.FADED
			local kind = n <= 0 and BK.TAKEN or BK.OPEN
			if r.plateKind ~= kind then
				r.plateKind = kind
				BookPlate(r, theme, kind)
			end
			Look.Ink(r.word, theme, "title", nil, a)
			Look.Ink(r.sub, theme, "title", nil, a)
			r.plate:SetAlpha(a)
		elseif gate then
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
	if laidBook then
		-- (the Book's plate shows its off state; the label in the plates' light ink, faint while off)
		Look.Ink(B.join.text, theme, can and "plate" or "faint")
	elseif gate then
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

-- a take-B medallion lit (yours to take) or greyed
local function BookMedalOn(m, on)
	m.art:SetDesaturated(not on)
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
	B.from:SetMaxLines(FROM_LINES)
	-- (D's rule under the levels)
	B.rule = f:CreateTexture(nil, "ARTWORK")
	-- (take B's: the gatehouse picture under the banner, the gatehouse in the shell's ring -- shown with the dress)
	B.picture = f:CreateTexture(nil, "ARTWORK", nil, 1)
	B.picture:Hide()
	B.emblem = f:CreateTexture(nil, "ARTWORK")
	B.emblem:Hide()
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
		-- (take B's: the role's medallion as painted, its ring and colour its own -- Kit:BookRole, one look for a role
		-- wherever a painted piece shows one)
		local bm = CreateFrame("Button", nil, f)
		bm:SetSize(BK.MEDAL, BK.MEDAL)
		bm.art = bm:CreateTexture(nil, "ARTWORK")
		bm.letter = letter
		bm.SetOn = BookMedalOn
		W.HoverLight(bm, "round")
		Perf.SetScript(bm, "OnClick", RoleClick)
		bm:Hide()
		r.bmedal = bm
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
	-- (who calls: kept on the parchment, a long name in another language wrapping to a second line under the first)
	B.from:SetWidth(px1 - px0 - 2 * G.FROM_IN)
	local fromTop, extra = FromPlace(G.FROM, G.RULE[1] + G.RULE[3])
	B.from:ClearAllPoints()
	B.from:SetPoint("TOP", f, "TOPLEFT", cx, -(py0 + fromTop))
	B.fromExtra = extra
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
		m:SetPoint("CENTER", f, "TOPLEFT", mx, -(py0 + G.MEDAL_Y + extra))
		m:Show()
		r.glow:SetSize(G.MEDAL * C.GLOW_K, G.MEDAL * C.GLOW_K)
		r.glow:ClearAllPoints()
		r.glow:SetPoint("CENTER", m, "CENTER")
		Look.Lay(r.plate, theme, "plate2")
		r.plate:SetSize(plate[2], plate[3])
		r.plate:ClearAllPoints()
		r.plate:SetPoint("TOP", f, "TOPLEFT", mx, -(py0 + plate[1] + extra))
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

-- (2.1.117) take B's words in the concept's serif faces (the Design Standard's roles: the dungeon in the compact
-- chapter heading, the levels and who calls in the popup question's SemiBold -- the concept's dark ink at that weight,
-- the brain 2026-12-09: the story's Regular read light and thin there, the levels line SemiBold too as the concept
-- draws it; the player's own font pick still wins), in the parchment's inks; each written with its text, so the face
-- covers its alphabet. Their own font objects back by name outside take B.
local BOOK_TEXT = { head = { "ChapterHeadingCompact", "HeadingText", "MelloUIFont_GameFontNormalLarge" },
	levels = { "PopupQuestion", "PrimaryText", "MelloUIFont_GameFontHighlight" },
	from = { "PopupQuestion", "PrimaryText", "MelloUIFont_GameFontHighlight" } }
local booked = {}   -- [key] = true: its text wears the role's face

local function BookText(key)
	local Design, t, fs = MelloUI.Design, BOOK_TEXT[key], B[key]
	if not (laidBook and Design and Design.Ready and Design:Ready()) then
		return
	end
	booked[key] = true
	Design:Text(fs, t[1], "LP", t[2], nil, fs:GetText())
end

-- take B's parts put away and D's / the drawn card's own art back (another look, or the shell gone)
local function Unbook()
	for key in pairs(booked) do
		local fs = B[key]
		fs:SetFontObject(BOOK_TEXT[key][3])
		if fs.SetSpacing then
			fs:SetSpacing(0)
		end
		booked[key] = nil
	end
	for fs in pairs(roleBooked) do
		fs:SetFontObject(ROLE_FONT)
		if fs.SetSpacing then
			fs:SetSpacing(0)
		end
		roleBooked[fs] = nil
	end
	if B.dress and B.dress.on then
		B.dress:Disable()
	end
	B.picture:Hide()
	B.emblem:Hide()
	for _, letter in ipairs(T.ORDER) do
		B.roles[letter].bmedal:Hide()
	end
	B.ground:Show()
	B.title:Show()
	for _, b in ipairs({ B.join, B.no, B.close }) do
		b.art:SetAlpha(1)
	end
end

-- take B: the card inside the Book's window painting (its banner over the frame's top: the frame is the page under
-- it), the picture and the parchment card on the stone page, the words and roles on the card, the buttons on the Book's
-- plates under it. The frame's height follows the page's insets, known once the dress is on.
local function LayBook(theme)
	local f, Kit = B.frame, MelloUI.Kit
	B.ground:Hide()
	B.title:Hide()   -- (the shell writes the title on its banner)
	B.rule:Hide()
	if not B.dress then
		f:SetSize(BK.W, BK.PROVISIONAL_H)
		Look.Lay(B.emblem, theme, "b_emblem")
		B.cardBox = { 0, 0, 0, 0 }
		B.dress = Kit.BookWindow.Dress(f, { which = BK.FRAME, above = true, side = 0, titleText = Tr(TEXT.title),
			close = B.close, face = B.emblem, card = B.cardBox, crimson = { B.join } })
		if not B.dress then
			return false
		end
		B.joinC = Kit:BookControl("button", B.join, { flat = true })
		B.noC = Kit:BookControl("button", B.no, { flat = true })
	end
	local d = B.dress
	d.o.titleText = Tr(TEXT.title)
	if not d.on then
		d:Enable()
	end
	B.emblem:Show()
	local pl, pt, pr = d:Page()
	if not pl then
		return false
	end
	pt = math.max(pt, 0)
	-- the picture under the page's top, as wide as the parchment card under it (B's: the painting drawn larger, never
	-- stretched -- ~2 px a unit), the buttons under the card: the frame as long as these
	local pw, ph = Look.Size(theme, "b_picture")
	local wide = BK.W - pl - pr - 2 * BK.CARD_SIDE
	pw, ph = wide, ph * wide / pw
	local picTop = pt + BK.PIC_TOP
	local cardTop = picTop + ph + BK.CARD_GAP
	-- (who calls as wide as the card lets it, measured before the card's height: FromPlace)
	B.from:SetWidth(BK.W - pl - pr - 2 * (BK.CARD_SIDE + BK.FROM_IN))
	local fromTop, extra = FromPlace(BK.FROM, BK.RULE + G.RULE[3])
	B.fromExtra = extra
	local btnTop = cardTop + BK.CARD + extra + BK.BTN_GAP
	local _, _, _, pb = d:Page()
	local h = btnTop + BK.BTN_H + BK.BTN_FOOT + math.max(pb or 0, 0)
	local card = B.cardBox
	card[1], card[2], card[3], card[4] = pl + BK.CARD_SIDE, cardTop, pr + BK.CARD_SIDE, h - cardTop - BK.CARD - extra
	f:SetSize(BK.W, h)
	d:Lay()
	local cx = (pl + BK.W - pr) / 2
	Look.Lay(B.picture, theme, "b_picture")
	B.picture:SetSize(pw, ph)
	B.picture:ClearAllPoints()
	B.picture:SetPoint("TOPLEFT", f, "TOPLEFT", cx - pw / 2, -picTop)
	B.picture:Show()
	for _, line in ipairs({ { B.head, BK.HEAD, "title" }, { B.levels, BK.LEVELS, "text" }, { B.from, BK.FROM, "text" } }) do
		local fs = line[1]
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", f, "TOPLEFT", cx, -(cardTop + line[2]))
		fs:SetJustifyH("CENTER")
		Look.Ink(fs, theme, line[3])
	end
	B.from:ClearAllPoints()
	B.from:SetPoint("TOP", f, "TOPLEFT", cx, -(cardTop + fromTop))
	local rule = G.RULE
	Look.Lay(B.rule, theme, "rule")
	B.rule:SetSize(rule[2], rule[3])
	B.rule:ClearAllPoints()
	B.rule:SetPoint("TOPLEFT", f, "TOPLEFT", cx - rule[2] / 2, -(cardTop + BK.RULE))
	B.rule:SetAlpha(rule[4])
	B.rule:Show()
	for i, letter in ipairs(T.ORDER) do
		local r = B.roles[letter]
		local mx = cx + (i - 2) * BK.MEDAL_STEP
		r.medal:Hide()
		r.dmedal:Hide()
		local m = r.bmedal
		MelloUI.Kit:BookRole(m.art, BK.ROLE[letter])
		m.art:ClearAllPoints()
		m.art:SetAllPoints(m)
		m:SetSize(BK.MEDAL, BK.MEDAL)
		m:ClearAllPoints()
		m:SetPoint("CENTER", f, "TOPLEFT", mx, -(cardTop + BK.MEDAL_Y + extra))
		m:Show()
		r.glow:SetSize(BK.MEDAL * C.GLOW_K, BK.MEDAL * C.GLOW_K)
		r.glow:ClearAllPoints()
		r.glow:SetPoint("CENTER", m, "CENTER")
		BookPlate(r, theme, r.plateKind or BK.OPEN)
		r.plate:ClearAllPoints()
		r.plate:SetPoint("TOP", f, "TOPLEFT", mx, -(cardTop + BK.PLATE + extra))
		r.plate:Show()
		r.word:ClearAllPoints()
		r.word:SetPoint("CENTER", r.plate, "TOP", 0, -BK.WORD)
		r.sub:ClearAllPoints()
		r.sub:SetPoint("CENTER", r.plate, "TOP", 0, -BK.SUB)
	end
	-- the buttons on the Book's plates (Join on the crimson one), their own art stood down; the labels in the plates'
	-- light ink
	local left = cx - (BK.JOIN_W + BK.BTN_SPACE + BK.NO_W) / 2
	for _, b in ipairs({ { B.join, BK.JOIN_W, left }, { B.no, BK.NO_W, left + BK.JOIN_W + BK.BTN_SPACE } }) do
		local btn = b[1]
		btn.kind, btn.laid = nil, nil
		btn.art:SetAlpha(0)
		local hl = btn.GetHighlightTexture and btn:GetHighlightTexture()
		if hl then
			hl:SetAlpha(0)
		end
		btn:SetSize(b[2], BK.BTN_H)
		btn:ClearAllPoints()
		btn:SetPoint("TOPLEFT", f, "TOPLEFT", b[3], -btnTop)
		btn.text:ClearAllPoints()
		btn.text:SetPoint("CENTER", btn, "CENTER", 0, 0)
		Look.Ink(btn.text, theme, "plate")
	end
	-- the close on the painting's seat (the shell holds it there and draws its art)
	B.close.kind, B.close.laid = nil, nil
	B.close.art:SetAlpha(0)
	local hl = B.close.GetHighlightTexture and B.close:GetHighlightTexture()
	if hl then
		hl:SetAlpha(0)
	end
	local _, _, seat = d:Seat()
	if seat then
		B.close:SetSize(seat * 2, seat * 2)
	end
	return true
end

-- the card laid in the look in use (the drawing, the places of the words, the buttons)
local Lay
-- (after who calls was written: laid again if its lines are not the ones it was laid for -- a name, a face, the
-- call's end; a rarely shown card, nothing per frame)
local function Fit()
	if not (B.frame and laidTheme) then
		return
	end
	local mid, foot = G.FROM, G.RULE[1] + G.RULE[3]
	if laidBook then
		mid, foot = BK.FROM, BK.RULE + G.RULE[3]
	end
	local _, extra = FromPlace(mid, foot)
	if extra ~= B.fromExtra then
		Lay()
		Refresh()
	end
end

function Lay()
	local theme = Look.Theme()
	local A = Look.Art(theme).cardAt
	local f = B.frame
	laidBook = Look.Book(theme) and LayBook(theme) or false
	if not laidBook then
		Unbook()
		f:SetSize(A.w, A.h)
		Look.Lay(B.ground, theme, "card")
		if Look.Gatehouse(theme) then
			LayGate(theme, A)
		else
			LayDrawn(theme, A)
		end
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
	BookText("head")
	BookText("levels")
	BookText("from")
	B.fromExtra = nil   -- (laid before its words: Fit lays it again for them)
	-- the first role you can take is picked
	picked = nil
	for _, letter in ipairs(T.ORDER) do
		if Takes(c, letter) then
			picked = letter
			break
		end
	end
	Refresh()
	Fit()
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
		Fit()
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
