--------------------------------------------------------------------------------
-- MelloUI Dungeon Call - the caller's list (2.1.116)
--
-- Your call's one list, as the user's pick 1 showed it (2026-12-03; dungeon_call_sketch\call_list.png): the dungeon,
-- its levels and how many answered; the group's five places top right (you, your group, then the roles still open,
-- faint, "open" under them); the players who joined in the order they joined, the role they join as in front, their
-- name in their class's colour, their level and class, an Invite button each ("Invited" once asked); Call Again (its
-- wait counted down) and End Call at the foot. It opens by itself at the first join (in a fight: after it), and
-- /mello call list opens it. On MelloUI's own window shell (Kit:OwnWindow: its look, the pad, Escape, the mover).
-- Never an invite by itself: Invite asks the game for that one player (C_PartyInfo.InviteUnit). Made at its first
-- open; its countdown runs only while it shows and the wait lasts.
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

local function Row(i)
	local r = B.rows[i]
	if r then
		return r
	end
	local body = B.body
	r = CreateFrame("Frame", nil, body)
	r:SetHeight(L.ROW_H)
	r:SetPoint("TOPLEFT", body, "TOPLEFT", 8, -(L.ROWS_TOP + (i - 1) * L.ROW_H))
	r:SetPoint("RIGHT", body, "RIGHT", -8, 0)
	if i % 2 == 1 then
		r.band = W.Solid(r, "BACKGROUND", "raisedPanel", 0.6)
		r.band:SetAllPoints(r)
	end
	r.role = W.RoundIcon(r, L.ROLE, L.ICONS .. L.ICON.D)
	r.role:SetPoint("LEFT", r, "LEFT", 8, 0)
	r.role:EnableMouse(false)
	r.name = W.Text(r, "MelloUIFont_GameFontHighlight", nil, "text")
	r.name:SetPoint("LEFT", r.role, "RIGHT", 12, 0)
	r.class = W.Text(r, "MelloUIFont_GameFontHighlight", nil, "text")
	r.class:SetPoint("LEFT", r, "LEFT", L.CLASS_X, 0)
	r.invite = W.Button(r, TEXT.invite, L.INVITE_W, B.shell, { height = 24, gold = true })
	r.invite:SetPoint("RIGHT", r, "RIGHT", -6, 0)
	Perf.SetScript(r.invite, "OnClick", InviteClick)
	B.rows[i] = r
	return r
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
	local shell = MelloUI.Kit:OwnWindow(f, { area = "copy", ring = { at = "tl", texture = L.EMBLEM }, plate = "rail",
		title = W.Tr(TEXT.title), close = true, escape = true, fit = true, sounds = true, calm = true,
		mover = { key = "dungeonCallList", plainDrag = "always", label = W.Tr(TEXT.title) } })
	B.shell = shell
	local body = W.Panel(f)
	B.body = body
	local function Lay(sh)
		local edge, top = sh:Inset(L.EDGE, L.TOP)
		body:SetPoint("TOPLEFT", f, "TOPLEFT", edge, top)
		body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -edge, edge)
	end
	Lay(shell)
	shell:OnKit(Lay)
	B.head = W.Text(body, "MelloUIFont_GameFontNormalLarge", nil, "selectedTrim")
	B.head:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -16)
	B.sub = W.Text(body, "MelloUIFont_GameFontHighlight", nil, "text")
	B.sub:SetPoint("TOPLEFT", B.head, "BOTTOMLEFT", 0, -6)
	-- the group's five places, top right
	for i = 1, T.MAX do
		local p = W.RoundIcon(body, L.PLACE, L.ICONS .. L.ICON.D)
		p:EnableMouse(false)
		p:SetPoint("TOPRIGHT", body, "TOPRIGHT", -12 - (T.MAX - i) * (L.PLACE + L.PLACE_GAP), -L.PLACE_TOP)
		p.word = W.Text(body, "MelloUIFont_GameFontHighlightSmall", nil, "text")
		p.word:SetPoint("TOP", p, "BOTTOM", 0, -3)
		p.word:SetJustifyH("CENTER")
		B.places[i] = p
	end
	B.empty = W.Text(body, "MelloUIFont_GameFontHighlight", TEXT.empty, "text")
	B.empty:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -L.ROWS_TOP - 8)
	B.empty:SetPoint("RIGHT", body, "RIGHT", -16, 0)
	B.empty:SetWordWrap(true)
	B.more = W.Text(body, "MelloUIFont_GameFontHighlightSmall", nil, "text")
	B.more:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -(L.ROWS_TOP + L.ROWS * L.ROW_H + 6))
	B.again = W.Button(body, TEXT.again, L.AGAIN_W, shell, { height = 24 })
	B.again:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 16, L.FOOT)
	Perf.SetScript(B.again, "OnClick", AgainClick)
	B.stop = W.Button(body, TEXT.stop, L.STOP_W, shell, { height = 24 })
	B.stop:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -16, L.FOOT)
	Perf.SetScript(B.stop, "OnClick", StopClick)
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
	for i, p in ipairs(B.places) do
		local place = list[i]
		p:SetShown(place ~= nil)
		p.word:SetShown(place ~= nil)
		if place then
			p:SetIcon(L.ICONS .. L.ICON[place[1]])
			p:SetAlpha(place[3] and 0.55 or 1)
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
	local shown = math.min(#joins, L.ROWS)
	for i = 1, shown do
		local row = joins[i]
		local r = Row(i)
		r.invite.row = row
		r.role:SetIcon(L.ICONS .. (L.ICON[row.role] or L.ICON.D))
		r.name:SetText(ClassName(row.who, row.class))
		r.class:SetText(row.level and Tr(TEXT.who):format(row.level, ClassWord(row.class)) or ClassWord(row.class))
		r.invite:SetText(Tr(row.invited and TEXT.invited or TEXT.invite))
		r.invite:SetEnabled(not row.invited and c ~= nil)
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
	if c and wait > 0 then
		B.again:SetText(Tr(TEXT.againIn):format(floor(wait / 60), floor(wait % 60)))
		if not timer then
			timer = C_Timer.NewTimer(1, Count)
		end
	else
		B.again:SetText(Tr(TEXT.again))
	end
	B.again:SetEnabled(c ~= nil and wait <= 0)
	B.stop:SetEnabled(c ~= nil)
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
