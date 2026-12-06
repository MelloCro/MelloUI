--------------------------------------------------------------------------------
-- MelloUI Dungeon Call - the caller's list (2.1.116)
--
-- Your call's one list, as the user's pick 1 showed it (2026-12-03; dungeon_call_sketch\call_list.png): the dungeon,
-- its levels and how many answered; the group's five places top right (you, your group, then the roles still open,
-- faint, "open" under them); the players who joined in the order they joined, the role they join as in front, their
-- name in their class's colour, their level and class, an Invite button each ("Invited" once asked); Call Again (its
-- wait counted down) and End Call at the foot. It opens by itself at the first join (in a fight: after it), and
-- /mello call list opens it. On MelloUI's own window shell (Kit:OwnWindow: its look, the pad, Escape, the mover).
-- Oldschool's is D's (the Gatehouse, the user's pick of 2026-12-06; Tools/make_dungeon_call_d.py --sketch): the
-- shell covered (shell:Cover) and D's painting standing in for the kit's dressing -- the title on its plate, the
-- dungeon on the header's plate beside the gate's picture, the places in D's rings on D's plates, the rows on the
-- parchment with a rule between them, D's buttons (Invited its off piece), every word in the books' inks.
-- Never an invite by itself: Invite asks the game for that one player (C_PartyInfo.InviteUnit). Made at its first
-- open, D's parts at its first open in D; its countdown runs only while it shows and the wait lasts.
--
--   D.ShowList([force])   D.ListChanged()   D.HideList()
--------------------------------------------------------------------------------

local _, ns = ...
local D = ns.DungeonCall
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_DungeonCall (list)")
local Shared = Perf.Shared
local C_Timer = Perf.C_Timer
local W = MelloUI.Widgets
local Look = D.Look
local T, S, Tr = D.T, D.S, D.Tr
local ipairs, pcall, rawget, type = ipairs, pcall, rawget, type
local floor = math.floor

local TEXT = {
	title = "Dungeon Call",
	levels = "Levels %d to %d",
	answers = "%s  -  %d answers",
	empty = "No one has answered yet. The MelloUI players who fit your listing see your call.",
	you = "You",
	open = "open",
	invite = "Invite",
	invited = "Invited",
	again = "Call Again",
	againIn = "Call Again (%d:%02d)",
	stop = "End Call",
	who = "Level %d %s",
	more = "and %d more",
	over = "Your call has ended.",
}

local L = {
	W = 520, H = 440, EDGE = 24, TOP = -64,   -- (EDGE, TOP: the painted look's, under its corner ring)
	PLACE = 26, PLACE_GAP = 16, PLACE_TOP = 12,
	ROWS_TOP = 78, ROW_H = 36, ROWS = 6, ROLE = 24, CLASS_X = 250, INVITE_W = 86,
	AGAIN_W = 150, STOP_W = 100, FOOT = 10,
	ICONS = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\",
	ICON = { T = "role_tank", H = "role_healer", D = "role_damage" },
	EMBLEM = W.IconPath("svc_call_on_b"),   -- (the Services switch's gate: each look its own, through Icons.Set)
	FONT = "MelloUIFont_GameFontHighlight",
	SMALL = "MelloUIFont_GameFontHighlightSmall",
}

-- D's places (the sketch's), in units from the painting's top left: the close from the right and above the title's
-- middle; the header's words from its plate's left, their middles at shares of its height; the places' rings (their
-- middles at a share of their span's height) and the plates under them; the rows from the panel's top (the medal's
-- middle, the name, the class, Invite from the right with its inset, the rule's inset, weight and alpha); "and N
-- more" under the sixth; the foot's buttons on the strip's middle (their left from the window's middle); the drag
-- band's foot under the title's middle
local G = {
	CLOSE = { 52, 12, 24 },
	HEAD_IN = 12, HEAD_Y = 0.36, SUB_Y = 0.72, HEAD_RIGHT = 4,
	PLACE = 28, PLACE_Y = 0.4, PLATE = { 16, 42, 15 }, OPEN = 0.55,
	ROWS_TOP = 6, ROW_H = 29, MEDAL = 23, MEDAL_X = 18, NAME_X = 36, CLASS_X = 200, INVITE = { 92, 82, 4 },
	RULE = { 8, 1.8, 0.45 }, MORE = { 12, 7 }, EMPTY_IN = 16,
	AGAIN = { -166, 170, 30 }, STOP = { 20, 120, 30 },
	GRAB = 22,
}

local B = { rows = {}, places = {} }
local timer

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

-- the class's name in the game's language (the game's table; else asked once of GetClassInfo, by its token)
local classWords
local function ClassWord(class)
	if not class then
		return ""
	end
	local names = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
	local word = type(names) == "table" and names[class]
	if type(word) == "string" then
		return word
	end
	if not classWords then
		classWords = {}
		local Info = rawget(_G, "GetClassInfo")
		for id = 1, (Info and 20 or 0) do
			local ok, name, token = pcall(Info, id)
			if ok and type(name) == "string" and type(token) == "string" then
				classWords[token] = name
			end
		end
	end
	return classWords[class] or ""
end

-- the game's invite for one player (its own call: a click on Invite)
local function Invite(name)
	local P = rawget(_G, "C_PartyInfo")
	local fn = P and P.InviteUnit or rawget(_G, "InviteUnit")
	if type(fn) == "function" then
		return pcall(fn, name)
	end
	return false
end

local InviteClick = Shared("OnClick on a Dungeon Call row's Invite", function(self)
	local row = self.row
	if row and not row.invited then
		row.invited = Invite(row.name) and true or false
		MelloUI:PlayUISound("check_on")
		D.ListChanged()
	end
end, "script")

local AgainClick = Shared("OnClick on Dungeon Call's Call Again", function()
	D.CallAgain()
end, "script")

local StopClick = Shared("OnClick on Dungeon Call's End Call", function()
	D.EndCall(false)
end, "script")

-- a row's parts in D's look (made at its first dressing in D)
local function RowGate(r)
	if r.dmedal then
		return
	end
	r.dmedal = Look.Medal(r, G.MEDAL)
	r.dmedal:EnableMouse(false)
	r.dinvite = Look.Button(r, G.INVITE[2], G.ROW_H - 2 * G.INVITE[3], L.SMALL, nil, InviteClick)
	r.rule = r:CreateTexture(nil, "BORDER")
	Look.Lay(r.rule, "oldschool", "rule")
	r.rule:SetAlpha(G.RULE[3])
end

-- a row laid in the look the list wears (`gate`: D's)
local function RowLay(r, i)
	local body, gate = B.body, B.gate
	r:ClearAllPoints()
	if gate then
		local pan = Look.Art("oldschool").listAt.panel
		r:SetHeight(G.ROW_H)
		r:SetPoint("TOPLEFT", B.frame, "TOPLEFT", pan[1], -(pan[2] + G.ROWS_TOP + (i - 1) * G.ROW_H))
		r:SetWidth(pan[3] - pan[1])
		RowGate(r)
		r.dmedal:ClearAllPoints()
		r.dmedal:SetPoint("CENTER", r, "LEFT", G.MEDAL_X, 0)
		r.name:ClearAllPoints()
		r.name:SetPoint("LEFT", r, "LEFT", G.NAME_X, -0.5)
		r.class:ClearAllPoints()
		r.class:SetPoint("LEFT", r, "LEFT", G.CLASS_X, -0.5)
		r.dinvite:ClearAllPoints()
		r.dinvite:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(G.INVITE[1] - G.INVITE[2]), -G.INVITE[3])
		Look.DressButton(r.dinvite, "oldschool", nil, "small")
		r.rule:ClearAllPoints()
		r.rule:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", G.RULE[1], 1 - G.RULE[2])
		r.rule:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -G.RULE[1], 1 - G.RULE[2])
		r.rule:SetHeight(G.RULE[2])
		Look.Ink(r.class, "oldschool", "text")
		Look.Ink(r.name, "oldschool", "title")
	else
		r:SetHeight(L.ROW_H)
		r:SetPoint("TOPLEFT", body, "TOPLEFT", 8, -(L.ROWS_TOP + (i - 1) * L.ROW_H))
		r:SetPoint("RIGHT", body, "RIGHT", -8, 0)
		r.name:ClearAllPoints()
		r.name:SetPoint("LEFT", r.role, "RIGHT", 12, 0)
		r.class:ClearAllPoints()
		r.class:SetPoint("LEFT", r, "LEFT", L.CLASS_X, 0)
		local theme = Look.Theme()
		Look.Ink(r.class, theme, nil, "text")
		Look.Ink(r.name, theme, nil, "text")
	end
	if r.band then
		r.band:SetShown(not gate)
	end
	r.role:SetShown(not gate)
	r.invite:SetShown(not gate)
	if r.dmedal then
		r.dmedal:SetShown(gate)
		r.dinvite:SetShown(gate)
		r.rule:SetShown(gate)
	end
end

local function Row(i)
	local r = B.rows[i]
	if r then
		return r
	end
	local body = B.body
	r = CreateFrame("Frame", nil, body)
	if i % 2 == 1 then
		r.band = W.Solid(r, "BACKGROUND", "raisedPanel", 0.6)
		r.band:SetAllPoints(r)
	end
	r.role = W.RoundIcon(r, L.ROLE, L.ICONS .. L.ICON.D)
	r.role:SetPoint("LEFT", r, "LEFT", 8, 0)
	r.role:EnableMouse(false)
	r.name = W.Text(r, L.FONT, nil, "text")
	r.class = W.Text(r, L.FONT, nil, "text")
	r.invite = W.Button(r, TEXT.invite, L.INVITE_W, B.shell, { height = 24, gold = true })
	r.invite:SetPoint("RIGHT", r, "RIGHT", -6, 0)
	Perf.SetScript(r.invite, "OnClick", InviteClick)
	B.rows[i] = r
	RowLay(r, i)
	return r
end

-- the list's parts in D's look (made at its first dressing in D): the painting, the places' rings and plates, the
-- foot's buttons
local function MakeGate()
	if B.ground then
		return
	end
	local f, body = B.frame, B.body
	B.ground = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	Look.Lay(B.ground, "oldschool", "list")
	B.ground:ClearAllPoints()
	B.ground:SetPoint("TOPLEFT")
	for _, p in ipairs(B.places) do
		p.dmedal = Look.Medal(body, G.PLACE)
		p.dmedal:EnableMouse(false)
		p.plate = body:CreateTexture(nil, "BORDER")
		Look.Lay(p.plate, "oldschool", "plate1")
		p.plate:SetSize(G.PLATE[2], G.PLATE[3])
	end
	B.dagain = Look.Button(body, G.AGAIN[2], G.AGAIN[3], "MelloUIFont_GameFontNormal", nil, AgainClick)
	B.dstop = Look.Button(body, G.STOP[2], G.STOP[3], "MelloUIFont_GameFontNormal", nil, StopClick)
end

-- the shell's close in D's look (its own plate set aside under a hidden frame, D's close in its states on it), or
-- back in its own
local function DressClose(on)
	local close = B.shell.close
	if not close then
		return
	end
	if on then
		if not close.art then
			close.art = close:CreateTexture(nil, "ARTWORK", nil, 1)
			B.stash = B.stash or CreateFrame("Frame")
			B.stash:Hide()
		end
		local plate = close.melloPlate
		if plate and plate:GetParent() ~= B.stash then
			plate:SetParent(B.stash)
		end
		close.art:Show()
		close:SetSize(G.CLOSE[3], G.CLOSE[3])
		Look.DressButton(close, "oldschool", nil, "close")
		local at = Look.Art("oldschool").listAt
		close:ClearAllPoints()
		close:SetPoint("TOPLEFT", B.frame, "TOPLEFT", at.w - G.CLOSE[1], -(at.title[2] - G.CLOSE[2]))
	elseif close.art then
		close.kind = nil
		close.art:Hide()
		if close.melloPlate then
			close.melloPlate:SetParent(close)
		end
		local size = B.shell.closeSize
		if size then
			close:SetSize(size, size)
		end
		B.shell:LayClose()
	end
end

-- the list laid in the look its shell wears (the shell's OnKit, after every switch): D's under Oldschool (the shell
-- covered), else the window's own on the shell's panel
local function LayLook(sh, on)
	local f, body = B.frame, B.body
	local gate = (on and Look.Gatehouse(Look.Theme())) and true or false
	B.gate = gate
	body.panelFill:SetShown(not gate)
	for _, edge in ipairs(body.panelEdges) do
		edge:SetShown(not gate)
	end
	body:ClearAllPoints()
	local theme = gate and "oldschool" or Look.Theme()
	if gate then
		MakeGate()
		local at = Look.Art("oldschool").listAt
		f:SetSize(at.w, at.h)
		body:SetAllPoints(f)
		B.ground:Show()
		-- the title on the painting's plate, in the title face and ink
		local title = sh.title
		if title then
			title:ClearAllPoints()
			title:SetPoint("CENTER", f, "TOPLEFT", at.title[1], -(at.title[2] + 0.5))
			MelloUI.Kit:TitleFont(title, true)
			Look.Ink(title, "oldschool", "title")
			B.titleInked = true
		end
		-- the dungeon and its answers on the header's plate
		local p = at.plate
		local ph = p[4] - p[2]
		B.head:ClearAllPoints()
		B.head:SetPoint("LEFT", f, "TOPLEFT", p[1] + G.HEAD_IN, -(p[2] + ph * G.HEAD_Y))
		B.sub:ClearAllPoints()
		B.sub:SetPoint("LEFT", f, "TOPLEFT", p[1] + G.HEAD_IN, -(p[2] + ph * G.SUB_Y))
		B.sub:SetFontObject(W.FontObject(L.SMALL))
		for _, fs in ipairs({ B.head, B.sub }) do
			fs:SetWidth(p[3] - p[1] - G.HEAD_IN - G.HEAD_RIGHT)
			fs:SetWordWrap(false)
		end
		Look.Ink(B.head, theme, "title")
		Look.Ink(B.sub, theme, "text")
		-- the places: rings across their span, a plate under each
		local q = at.places
		local span = q[3] - q[1]
		local my = q[2] + (q[4] - q[2]) * G.PLACE_Y
		for i, pl in ipairs(B.places) do
			local x = q[1] + span * (i - 0.5) / #B.places
			pl.dmedal:ClearAllPoints()
			pl.dmedal:SetPoint("CENTER", f, "TOPLEFT", x, -my)
			pl.plate:ClearAllPoints()
			pl.plate:SetPoint("TOP", f, "TOPLEFT", x, -(my + G.PLATE[1]))
			pl.word:ClearAllPoints()
			pl.word:SetPoint("CENTER", pl.plate, "CENTER", 0, -0.6)
			Look.Ink(pl.word, theme, "title")
		end
		local pan = at.panel
		B.empty:ClearAllPoints()
		B.empty:SetPoint("TOPLEFT", f, "TOPLEFT", pan[1] + G.EMPTY_IN, -(pan[2] + G.EMPTY_IN))
		B.empty:SetWidth(pan[3] - pan[1] - 2 * G.EMPTY_IN)
		Look.Ink(B.empty, theme, "text")
		B.more:ClearAllPoints()
		B.more:SetPoint("LEFT", f, "TOPLEFT", pan[1] + G.MORE[1], -(pan[2] + G.ROWS_TOP + L.ROWS * G.ROW_H + G.MORE[2]))
		Look.Ink(B.more, theme, "faded")
		local fy = (at.strip[1] + at.strip[2]) / 2
		for _, b in ipairs({ { B.dagain, G.AGAIN }, { B.dstop, G.STOP } }) do
			local spec = b[2]
			b[1]:ClearAllPoints()
			b[1]:SetPoint("TOPLEFT", f, "TOPLEFT", at.w / 2 + spec[1], -(fy - spec[3] / 2))
			Look.DressButton(b[1], "oldschool", nil, "wide")
		end
		sh:Cover(true, -(at.title[2] + G.GRAB))
	else
		f:SetSize(L.W, L.H)
		local edge, top = sh:Inset(L.EDGE, L.TOP)
		body:SetPoint("TOPLEFT", f, "TOPLEFT", edge, top)
		body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -edge, edge)
		if B.ground then
			B.ground:Hide()
		end
		if sh.title and B.titleInked then
			-- (back from D's ink: the shell's own gold, the game's window title under the Default skin)
			B.titleInked = nil
			Look.Ink(sh.title, theme, nil, "selectedTrim")
			if sh.game then
				sh:LayGame()
			end
		end
		B.head:ClearAllPoints()
		B.head:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -16)
		B.sub:ClearAllPoints()
		B.sub:SetPoint("TOPLEFT", B.head, "BOTTOMLEFT", 0, -6)
		Look.Ink(B.head, theme, nil, "selectedTrim")
		Look.Ink(B.sub, theme, nil, "text")
		B.sub:SetFontObject(W.FontObject(L.FONT))
		for _, fs in ipairs({ B.head, B.sub }) do
			fs:SetWidth(0)
			fs:SetWordWrap(true)
		end
		for i, pl in ipairs(B.places) do
			pl:ClearAllPoints()
			pl:SetPoint("TOPRIGHT", body, "TOPRIGHT", -12 - (T.MAX - i) * (L.PLACE + L.PLACE_GAP), -L.PLACE_TOP)
			pl.word:ClearAllPoints()
			pl.word:SetPoint("TOP", pl, "BOTTOM", 0, -3)
			Look.Ink(pl.word, theme, nil, "text")
		end
		B.empty:ClearAllPoints()
		B.empty:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -L.ROWS_TOP - 8)
		B.empty:SetPoint("RIGHT", body, "RIGHT", -16, 0)
		Look.Ink(B.empty, theme, nil, "text")
		B.more:ClearAllPoints()
		B.more:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -(L.ROWS_TOP + L.ROWS * L.ROW_H + 6))
		Look.Ink(B.more, theme, nil, "text")
	end
	B.again:SetShown(not gate)
	B.stop:SetShown(not gate)
	if B.dagain then
		B.dagain:SetShown(gate)
		B.dstop:SetShown(gate)
	end
	DressClose(gate)
	for i, r in ipairs(B.rows) do
		RowLay(r, i)
	end
	if f:IsShown() then
		D.ListChanged()
	end
end

local function Build()
	if B.frame then
		return B.frame
	end
	local f = CreateFrame("Frame", "MelloUIDungeonCallList", UIParent)
	f:SetSize(L.W, L.H)
	f:SetFrameStrata("HIGH")
	f:Hide()
	B.frame = f
	-- (cover: under Oldschool D's painting stands in for the kit's dressing, LayLook)
	local shell = MelloUI.Kit:OwnWindow(f, { area = "copy", ring = { at = "tl", texture = L.EMBLEM }, plate = "rail",
		title = W.Tr(TEXT.title), close = true, escape = true, fit = true, sounds = true, calm = true, cover = true,
		mover = { key = "dungeonCallList", plainDrag = "always", label = W.Tr(TEXT.title) } })
	B.shell = shell
	B.body = W.Panel(f)
	local body = B.body
	B.head = W.Text(body, "MelloUIFont_GameFontNormalLarge", nil, "selectedTrim")
	B.sub = W.Text(body, L.FONT, nil, "text")
	-- the group's five places, top right
	for i = 1, T.MAX do
		local p = W.RoundIcon(body, L.PLACE, L.ICONS .. L.ICON.D)
		p:EnableMouse(false)
		p.word = W.Text(body, L.SMALL, nil, "text")
		p.word:SetJustifyH("CENTER")
		B.places[i] = p
	end
	B.empty = W.Text(body, L.FONT, TEXT.empty, "text")
	B.empty:SetWordWrap(true)
	B.more = W.Text(body, L.SMALL, nil, "text")
	B.again = W.Button(body, TEXT.again, L.AGAIN_W, shell, { height = 24 })
	B.again:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 16, L.FOOT)
	Perf.SetScript(B.again, "OnClick", AgainClick)
	B.stop = W.Button(body, TEXT.stop, L.STOP_W, shell, { height = 24 })
	B.stop:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -16, L.FOOT)
	Perf.SetScript(B.stop, "OnClick", StopClick)
	LayLook(shell, shell.kit)
	shell:OnKit(LayLook)
	return f
end

-- the group's places: you, your group's roles, then the roles still open (faint, "open")
local function Places(c)
	local list = { { D.MyRole(), TEXT.you } }
	local n = 0
	local ok, members = pcall(rawget(_G, "GetNumGroupMembers") or function() return 0 end)
	if ok and type(members) == "number" then
		n = members
	end
	for i = 1, n - 1 do
		local okR, role = pcall(UnitGroupRolesAssigned, "party" .. i)
		list[#list + 1] = { okR and T.LETTER[role] or "D", "" }
	end
	if c then
		for _, letter in ipairs(T.ORDER) do
			for _ = 1, D.Wants(c, letter) do
				list[#list + 1] = { letter, TEXT.open, true }
			end
		end
	end
	local gate = B.gate
	for i, p in ipairs(B.places) do
		local place = list[i]
		local icon = place and p.dmedal and gate and p.dmedal or p
		p:SetShown(place ~= nil and not gate)
		if p.dmedal then
			p.dmedal:SetShown(place ~= nil and gate)
			p.plate:SetShown(place ~= nil and gate)
		end
		p.word:SetShown(place ~= nil)
		if place then
			icon:SetIcon(L.ICONS .. L.ICON[place[1]])
			icon:SetAlpha(place[3] and (gate and G.OPEN or 0.55) or 1)
			p.word:SetText(Tr(place[2]))
			p.word:SetAlpha(place[3] and 0.7 or 1)
		end
	end
end

local function Seconds()
	local c = S.call
	if not c then
		return 0
	end
	return math.max(0, T.AGAIN - (D.Now() - (c.sent or 0)))
end

-- Call Again's countdown: once a second while the list shows and the wait lasts
local Count = Shared("Dungeon Call's Call Again countdown", function()
	timer = nil
	D.ListChanged()
end, "timer")

-- a button's words and state, the window's own and D's alike
local function Say(flat, drawn, text, on)
	flat:SetText(text)
	flat:SetEnabled(on)
	if drawn then
		drawn.text:SetText(text)
		drawn:SetEnabled(on)
	end
end

function D.ListChanged()
	local f = B.frame
	if not (f and f:IsShown()) then
		return
	end
	local c = S.call
	local joins = c and c.joins or {}
	if c then
		local name = c.name or D.ActivityFacts(c.acts[1])
		B.head:SetText(name or Tr(TEXT.title))
		B.sub:SetText(Tr(TEXT.answers):format(Tr(TEXT.levels):format(c.lo or 0, c.hi or 0), #joins))
	else
		B.head:SetText(Tr(TEXT.title))
		B.sub:SetText(Tr(TEXT.over))
	end
	local gate = B.gate
	local shown = math.min(#joins, L.ROWS)
	for i = 1, shown do
		local row = joins[i]
		local r = Row(i)
		r.invite.row = row
		local icon = L.ICONS .. (L.ICON[row.role] or L.ICON.D)
		r.role:SetIcon(icon)
		-- (the name in its class's colour; on D's parchment the colour deepened to stand on it)
		r.name:SetText(Look.Codes(ClassName(row.who, row.class), gate and "oldschool" or Look.Theme()))
		r.class:SetText(row.level and Tr(TEXT.who):format(row.level, ClassWord(row.class)) or ClassWord(row.class))
		local said = Tr(row.invited and TEXT.invited or TEXT.invite)
		if r.dmedal then
			r.dmedal:SetIcon(icon)
			r.dinvite.row = row
			r.rule:SetShown(gate and i < shown)
		end
		Say(r.invite, r.dinvite, said, not row.invited and c ~= nil)
		r:Show()
	end
	for i = shown + 1, #B.rows do
		B.rows[i]:Hide()
	end
	-- (the first six who answered have a row; the rest are counted)
	B.more:SetShown(#joins > shown)
	B.more:SetText(Tr(TEXT.more):format(#joins - shown))
	B.empty:SetShown(#joins == 0 and c ~= nil)
	Places(c)
	local wait = Seconds()
	local again = Tr(TEXT.again)
	if c and wait > 0 then
		again = Tr(TEXT.againIn):format(floor(wait / 60), floor(wait % 60))
		if not timer then
			timer = C_Timer.NewTimer(1, Count)
		end
	end
	Say(B.again, B.dagain, again, c ~= nil and wait <= 0)
	Say(B.stop, B.dstop, Tr(TEXT.stop), c ~= nil)
end

local function Open()
	local f = Build()
	f:Show()
	D.ListChanged()
end

-- the list shown (at a join, or asked for); in a fight, after it (the shared combat queue)
function D.ShowList(force)
	if not S.call and not force then
		return
	end
	if not force and InCombatLockdown and InCombatLockdown() then
		MelloUI.Schedule:WhenOutOfCombat(Open, "Dungeon Call's list")
		return
	end
	Open()
end

function D.HideList()
	if B.frame then
		B.frame:Hide()
	end
	if timer then
		timer:Cancel()
		timer = nil
	end
end

-- (the tests')
D.ListParts = B
