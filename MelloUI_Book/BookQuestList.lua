--------------------------------------------------------------------------------
-- MelloUI Book - the Quest Log window's Quest List
--
-- (2.1.116; docs/plans/book-questlog.md) The user, 2026-12-06: "Yes" to the Quest List as the Quest Log window's second
-- ribbon, then "A" (the list and a notice: Workspace/BuildData/output/book_questlog_sketch/questlist_sketch.py, the pick
-- page published as "Quest List in the book: pick a layout"). MelloUI's Quest List (MelloUI_QuestList) on the Quest
-- Log's spread, the window's "list" view (BookQuestLog.lua: Page.SetView, its ribbons, its list and its search): the
-- Quest List's own engine (QL.Panel:Entries -- its groups, Done sections, filters and states; QL.Panel.Act -- the pin
-- and the hide; QL.Panel.Tip, .Options, .StateIcon, .Where, .Fold, .BeginsAt, .GroupSetup; QL.byChain; its other
-- characters' and group's lines) drawn in the book's pieces, as the Quest Log beside it (CLAUDE.md rule 5).
--
--   The left page: "Quest List", the group it shows on a plate (a click: the Quest List's Show Quests For), how many of
--     its quests are done, the cog (the Quest List's options: what quests start from, the level and completed hides,
--     the hidden quests); the groups (the Quest Log's zone plates, folding as the Quest List's own; a Done section a
--     sub-plate), each quest with its state icon, its difficulty pip, "[level] N. Title", its pin, "[N]" for your group,
--     who gives it (or takes it back) under it. A click picks it, Alt hides it for this character (or shows it again).
--     The banner's search searches it (title, giver, zone).
--   The right page, the notice: the name, "Level N - Requires level N - Zone" with its pip; whether it can be taken
--     now (or what keeps it back); where it begins and who takes it back; its chain step by step; your other characters
--     and your group. The foot: Show (its pin set, MelloUI's map at it -- else the game's, out of a fight), Route (the
--     pin and the way, as the Quest List's click; again: off), Hide / Show again, Open (its letter, once in your log).
--   Without Questie: the Quest List's own hint (QL.HINT). The Quest List off: no ribbon (the log's view).
--   With a pad: A picks, X routes, Y hides; LB / RB the two ribbons (BookQuestLog.lua).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Book = MelloUI.Book
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Quest List)")
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = Book.Pages and Book.Pages.questlog
if not Page then
	return
end

local max, min = math.max, math.min
local U = function(px)
	return Book.U(px)
end

local V = { rows = {}, search = nil }
Page.QL = V
Page.Views.list = V   -- (the window's views: BookQuestLog.lua)
local P = { heads = {}, steps = {}, others = {}, foot = {} }   -- the view's own parts
V.parts = P

local function QLib()
	local QL = rawget(MelloUI, "QuestList")
	return type(QL) == "table" and type(QL.Panel) == "table" and QL.Panel.Entries and QL or nil
end

-- the Quest List there and on (its ribbon shown)
function V.Available()
	local QL = QLib()
	return QL ~= nil and type(QL.M) == "table" and QL.M.isEnabled and true or false
end

--------------------------------------------------------------------------------
-- where things are (picture px of the trimmed 1469 x 1002 background; the sketch's places)
--------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local FLY = MEDIA .. "flyout.tga"
local VL = {
	GROUP = { 136, 307, 386, 337 }, DONE = { 396, 311, 560, 333 },
	CHIP = { 182, 98, 345, 142 }, CHIP_CAP = 28, FLY_W = 512,   -- the flyout's plate (the Professions page's count
	ARROW = 18,                                                 -- plate), its cut corners kept whole
	ICON = { 10, 5, 32, 27 }, PIP = { 38, 8, 54, 24 }, INK_X = 62, WHERE_X = 70, PIN = 16,
	ROW_ICON = 22, STATUS_H = 30, STEP = 28, STATE_W = 160, BEGIN_X = 34,
	FOOT_W = 86,
}
V.L = VL   -- (the tests)

local TEXT = {
	name = "Quest List", options = "Quest List options",
	begins = "Where it begins", chain = "The chain", others = "Others",
	available = "Available now", completed = "Completed", inLog = "In your quest log", ready = "Ready to turn in",
	readyTo = "Ready to turn in to %s", requires = "Requires level %d", level = "Level %d", event = "Only during %s",
	handIn = "Hand in to %s", hidden = "(hidden)", unknown = "quest giver unknown",
	stepDone = "Done", stepLog = "In your log", stepReady = "Ready", stepTake = "Available", stepThis = "This one",
	stepNot = "Not yet", stepAfter = "After step %d",
	show = "Show", route = "Route", routing = "Routing", hide = "Hide", unhide = "Show again", open = "Open",
	showTip = "Your map pin set where it begins, the map shown at it.",
	routeTip = "Your map pin set where it begins and the way shown there (Route). Click again to take it off.",
	hideTip = "Take it off the list and the map for this character. Show Hidden Quests in the options lists it again.",
	unhideTip = "Put it back on the list and the map.",
	openTip = "Its letter in the Quest Log (once you have taken it).",
	showNone = "This quest has no place on the map.",
	clickTip = "Click: its notice", clickHide = "Click: its notice   Alt-click: hide",
	clickShow = "Click: its notice   Alt-click: show again",
	pickTip = "Show Quests For: the quests of your zone, your continent, all of them, your class, dungeons, raids or events.",
	details = "Details", after = "After the fight",
}
V.TEXT = TEXT

function V.Name()
	return Tr(TEXT.name)
end

function V.OptionsTitle()
	return Tr(TEXT.options)
end

--------------------------------------------------------------------------------
-- the data: the Quest List's entries as the book's rows, the picked quest
--------------------------------------------------------------------------------

local function Kit()
	return Page.Kit
end

-- a quest's state as the Quest List's rows read it (BuildEntries), for the notice and its chain's steps
local function StateOf(row)
	local QL = QLib()
	local id = row[QL.F_ID]
	local completed = QL.IsCompleted(id)
	local onQuest = not completed and QL.IsOnQuest(id)
	local kind, a, b
	if not (completed or onQuest) then
		kind, a, b = QL.Unmet(row)
	end
	local level = QL.Plain(UnitLevel("player")) or 60
	return { row = row, completed = completed, onQuest = onQuest,
		ready = onQuest and QL.IsReadyForTurnIn(id) or false,
		available = not onQuest and not kind and row[QL.F_REQ] <= level,
		unmet = kind, unmetA = a, unmetB = b,
		hidden = not (completed or onQuest) and QL.IsHidden(id) or nil }
end
V.StateOf = StateOf

-- a quest's difficulty pip (the Quest List's gem: the client's tier, else its level's colour); none once done
local function Pip(QL, row, done)
	local QI = MelloUI.QuestInk
	local level = QL.ColourLevel(row)
	if done or not QI or level <= 0 then
		return nil
	end
	local tier = (QI.TierForQuest and QI.TierForQuest(row[QL.F_ID], level))
		or (QI.TierOfColour and QI.TierOfColour(QL.DifficultyColor(level)))
	return tier and Kit().TIER_PIP[tier] or nil
end

-- a quest's name: "[level] N. Title" (its step in a chain), "(hidden)", "[N]" for those of your group on it
local function RowName(QL, e)
	local row = e.row
	local name = row[QL.F_TITLE]
	if e.step then
		name = ("%d. %s"):format(e.step, name)
	end
	if row[QL.F_LEVEL] > 0 then
		name = ("[%d] %s"):format(row[QL.F_LEVEL], name)
	end
	if e.hidden then
		name = name .. "  " .. Tr(TEXT.hidden)
	end
	local party = QL.Party and QL.Party.On and #QL.Party.On(row[QL.F_ID]) or 0
	if party > 0 then
		name = ("%s  [%d]"):format(name, party)
	end
	return name
end

local function Read()
	local rows, n = V.rows, 0
	local QL = QLib()
	V.hint, V.title, V.done, V.total, V.empty = false, nil, 0, 0, nil
	local QS = MelloUI.QuestSource
	if not QL or (QS and QS.Questie and not QS.Questie()) then
		V.hint = QL ~= nil
	else
		local entries, title, done, total, empty = QL.Panel:Entries(V.search and V.search:lower() or "")
		V.title, V.done, V.total, V.empty = title, done or 0, total or 0, empty
		for _, e in ipairs(entries or {}) do
			n = n + 1
			local d = rows[n] or {}
			rows[n] = d
			d.ql, d.view, d.entry = true, "list", e
			if e.header then
				d.kind, d.depth, d.folds, d.pick, d.collapsed = e.sub and "sub" or "group", e.sub and 2 or 1, true, nil,
					e.collapsed
				d.name, d.index, d.id, d.row = Tr(e.name), "h:" .. e.key, nil, nil
				d.count = not e.sub and ("%d / %d"):format(e.done, e.total) or nil
				d.h, d.bandH, d.inkX, d.inkEnd = nil, nil, nil, nil
			else
				local row = e.row
				local id = row[QL.F_ID]
				d.kind, d.depth, d.folds, d.pick, d.collapsed = "qlquest", 1, nil, true, nil
				d.id, d.row, d.index = id, row, "q:" .. id
				d.name = RowName(QL, e)
				local where = QL.Panel.Where(e)
				d.where = where and where ~= "" and ("- " .. where) or nil   -- (the sketch's "- Giver")
				d.pip = Pip(QL, row, e.completed)
				d.pinned = QL.trackedQuestID ~= nil and QL.trackedQuestID == id
				d.faded = e.completed or e.hidden or false
				d.count = nil
				d.inkX, d.inkEnd = VL.INK_X, Page.L.LIST.w - 12
				d.h, d.bandH = Page.L.ROW + Page.L.LINE + Page.L.LINES_PAD, Page.L.ROW
			end
		end
	end
	for k = n + 1, #rows do
		rows[k] = nil
	end
	-- the picked quest kept (it may lie in a folded group: its notice stays); else the first quest
	if not V.pickedRow then
		for _, d in ipairs(rows) do
			if d.row then
				V.pickedRow = d.row
				break
			end
		end
	end
	return rows
end
V.Read = Read

function V.Selected()
	local QL, row = QLib(), V.pickedRow
	return (QL and row) and ("q:" .. row[QL.F_ID]) or nil
end

--------------------------------------------------------------------------------
-- the rows' own parts (on the Quest Log's list rows: Extras / DrawExtras call these)
--------------------------------------------------------------------------------

function V.Extras(r)
	local q = {}
	q.icon = r.content:CreateTexture(nil, "ARTWORK", nil, 3)
	q.pip = r.content:CreateTexture(nil, "ARTWORK", nil, 3)
	q.pin = r.content:CreateTexture(nil, "ARTWORK", nil, 4)
	MelloUI.Widgets.Icon(q.pin, "goal_pin")
	q.where = Book.Text(r.content, "GameFontHighlightSmall", "ink")
	q.where:SetJustifyH("LEFT")
	q.where:SetJustifyV("MIDDLE")
	q.where:SetWordWrap(false)
	r.ql = q
end

function V.DrawExtras(r, d)
	local q = r.ql
	if not q then
		return
	end
	local quest = d.ql and d.kind == "qlquest"
	q.icon:SetShown(quest)
	q.where:SetShown(quest)
	q.pip:SetShown(quest and d.pip ~= nil)
	q.pin:SetShown(quest and d.pinned or false)
	if not quest then
		return
	end
	local QL = QLib()
	if QL then
		QL.Panel.StateIcon(q.icon, d.entry)
	end
	local i = VL.ICON
	Book.Rect(q.icon, i[1], i[2], i[3], i[4], r.content)
	if d.pip then
		local p = VL.PIP
		Kit().Mark(q.pip, d.pip)
		Book.Rect(q.pip, p[1], p[2], p[3], p[4], r.content)
	end
	Book.Ink(r.ink, d.faded and "faded" or "text")
	local L = Page.L
	local y = L.ROW - 4
	Book.Rect(q.where, VL.WHERE_X, y, L.LIST.w - 16, y + L.LINE, r.content)
	q.where:SetText(d.where or "")
	if d.entry.ready then
		Kit().TierInk(q.where, 2)
	else
		Book.Ink(q.where, "faded")
	end
	if d.pinned then
		-- (the pin right after the name as it shows, cut at its room)
		local w = (Safe.Finite(r.ink:GetStringWidth()) or 0) / U(1)
		local x = min(VL.INK_X + w + 6, d.inkEnd - VL.PIN)
		local py = (L.ROW - VL.PIN) / 2
		Book.Rect(q.pin, x, py, x + VL.PIN, py + VL.PIN, r.content)
	end
end

--------------------------------------------------------------------------------
-- the list's acts: pick, fold, its tooltip
--------------------------------------------------------------------------------

local DrawNotice   -- (below)

function V.Select(row, quiet)
	if not row then
		return false
	end
	local QL = QLib()
	if V.pickedRow ~= row then
		V.pickedRow = row
		if not quiet then
			MelloUI:PlayUISound("click")
		end
		if P.scroll then
			P.scroll:SetVerticalScroll(0)
		end
	end
	local list = Page.parts.list
	if list and QL then
		for i, d in ipairs(V.rows) do
			if d.row == row then
				list.ShowEntry(i)
				break
			end
		end
		list.Draw()
	end
	DrawNotice()
	return true
end

function V.Pick(d)
	local QL = QLib()
	if not (QL and d.row) then
		return
	end
	if IsAltKeyDown() then
		QL.Panel.Act(d.entry, true)   -- (its sound and its line: QL.ToggleHidden)
		V.Update()
		return
	end
	V.Select(d.row)
end

function V.Fold(d)
	local QL = QLib()
	if not QL then
		return
	end
	QL.Panel.Fold(d.entry)
	V.Update()
end

function V.Tip(row)
	local d, QL = row and row.data, QLib()
	if not (QL and d and d.row) then
		return
	end
	QL.Panel.Tip(row, d.entry, "ANCHOR_RIGHT", false)
	local e = d.entry
	local line = e.hidden and TEXT.clickShow or (not (e.completed or e.onQuest) and TEXT.clickHide) or TEXT.clickTip
	Book.TipLine(Tr(line), "GREEN_FONT_COLOR")
	GameTooltip:Show()
end

--------------------------------------------------------------------------------
-- the left page's head: the group plate (Show Quests For), how many are done
--------------------------------------------------------------------------------

local function ChipPart(t, x0, x1)
	local c, w = VL.CHIP, VL.FLY_W
	t:SetTexture(FLY)
	t:SetTexCoord(x0 / w, x1 / w, c[2] / w, c[4] / w)
end

-- the plate laid by its two cut ends (kept whole) and its plain middle stretched
local function LayChip(g)
	local c, r = VL.CHIP, VL.GROUP
	local k = (r[4] - r[2]) / (c[4] - c[2])
	local cap = VL.CHIP_CAP * k
	ChipPart(g.l, c[1], c[1] + VL.CHIP_CAP)
	ChipPart(g.m, c[1] + VL.CHIP_CAP, c[3] - VL.CHIP_CAP)
	ChipPart(g.r, c[3] - VL.CHIP_CAP, c[3])
	Book.Rect(g.l, r[1], r[2], r[1] + cap, r[4])
	Book.Rect(g.m, r[1] + cap, r[2], r[3] - cap, r[4])
	Book.Rect(g.r, r[3] - cap, r[2], r[3], r[4])
end

local function Group_OnClick(self)
	local QL, menu = QLib(), rawget(_G, "MenuUtil")
	if not (QL and QL.Panel.GroupSetup and type(menu) == "table" and menu.CreateContextMenu) or Safe.GamepadUI() then
		return
	end
	MelloUI:PlayUISound("menu_open")
	menu.CreateContextMenu(self, QL.Panel.GroupSetup)
end

local function MakeHead(holder)
	local r = VL.GROUP
	local g = CreateFrame("Button", nil, holder)
	g:SetFrameLevel(holder:GetFrameLevel() + 6)
	Book.Rect(g, r[1], r[2], r[3], r[4])
	g.l = g:CreateTexture(nil, "ARTWORK", nil, 1)
	g.m = g:CreateTexture(nil, "ARTWORK", nil, 1)
	g.r = g:CreateTexture(nil, "ARTWORK", nil, 1)
	LayChip(g)
	g.lit = Book.Piece(g, "lit", "ARTWORK", 2)
	Book.Over(g.lit, r)
	g.lit:Hide()
	g.text = Book.Text(g, "GameFontNormal", "plate")
	g.text:SetJustifyH("LEFT")
	g.text:SetJustifyV("MIDDLE")
	g.text:SetWordWrap(false)
	Book.Rect(g.text, r[1] + 16, r[2], r[3] - 16 - VL.ARROW - 4, r[4])
	g.arrow = g:CreateTexture(nil, "ARTWORK", nil, 3)
	MelloUI.Widgets.Icon(g.arrow, "ctl_dropdown")
	local ay = (r[2] + r[4]) / 2
	Book.Rect(g.arrow, r[3] - 14 - VL.ARROW, ay - VL.ARROW / 2, r[3] - 14, ay + VL.ARROW / 2)
	g.tipTitle, g.tipLine = nil, Tr(TEXT.pickTip)
	Perf.SetScript(g, "OnClick", Group_OnClick)
	Perf.SetScript(g, "OnEnter", function(self)
		self.lit:Show()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.text:GetText() or "")
		Book.TipLine(self.tipLine)
		GameTooltip:Show()
	end)
	Perf.SetScript(g, "OnLeave", function(self)
		self.lit:Hide()
		GameTooltip_Hide()
	end)
	P.group = g
	P.done = Book.Text(holder, "GameFontHighlightSmall", "ink")
	Book.Rect(P.done, VL.DONE[1], VL.DONE[2], VL.DONE[3], VL.DONE[4])
	P.done:SetJustifyH("RIGHT")
	P.done:SetJustifyV("MIDDLE")
	Book.Ink(P.done, "faded")
	-- (the Quest List's own words while the list is empty; its hint without Questie)
	local Lx = Page.L.LIST
	P.empty = Book.Text(holder, "GameFontHighlight", "ink")
	Book.Ink(P.empty, "faded")
	Book.Rect(P.empty, Lx.x, Lx.y + 40, Lx.x + Lx.w, Lx.y + 80)
	P.empty:SetJustifyH("CENTER")
	P.hint = Book.Text(holder, "GameFontHighlight", "ink")
	Book.Rect(P.hint, Lx.x + 20, Lx.y + 40, Lx.x + Lx.w - 20, Lx.y + 200)
	P.hint:SetJustifyH("CENTER")
	P.hint:SetJustifyV("TOP")
	P.hint:SetWordWrap(true)
end

--------------------------------------------------------------------------------
-- the notice (the right page): the quest as the Quest List knows it
--------------------------------------------------------------------------------

local function Text(font, role, justify)
	return Kit().SheetText(font, role, justify, P.sheet)
end

-- a step of its chain (or where it begins): its icon, its words, its state at the right; -> the row
local function Step(i)
	local s = P.steps[i]
	if s then
		return s
	end
	s = {}
	s.icon = P.sheet:CreateTexture(nil, "ARTWORK", nil, 2)
	s.text = Text("GameFontHighlight", "ink")
	s.text:SetWordWrap(false)
	s.text:SetJustifyV("MIDDLE")
	s.state = Text("GameFontHighlightSmall", "ink", "RIGHT")
	s.state:SetWordWrap(false)
	s.state:SetJustifyV("MIDDLE")
	P.steps[i] = s
	return s
end

local function HideStep(s)
	s.icon:Hide()
	s.text:Hide()
	s.state:Hide()
end

-- (a step kept back by an earlier step of its chain: "After step N", the sketch's words)
local function StateWord(st, picked, QL, chain)
	if picked then
		return Tr(TEXT.stepThis)
	elseif st.completed then
		return Tr(TEXT.stepDone)
	elseif st.ready then
		return Tr(TEXT.stepReady)
	elseif st.onQuest then
		return Tr(TEXT.stepLog)
	elseif st.available then
		return Tr(TEXT.stepTake)
	elseif not st.unmet and st.row[QL.F_REQ] > (QL.Plain(UnitLevel("player")) or 60) then
		return Tr(TEXT.requires):format(st.row[QL.F_REQ])
	elseif st.unmet == "after" and not st.unmetB and chain then
		for _, r in ipairs(chain) do
			local step = r[QL.F_ID] == st.unmetA and QL.chainStep and QL.chainStep[r]
			if step then
				return Tr(TEXT.stepAfter):format(step)
			end
		end
	end
	return Tr(TEXT.stepNot)
end

-- the status line: whether it can be taken now, or what keeps it back; its ink
local function Status(QL, st)
	local row = st.row
	local text, ink
	if st.completed then
		text, ink = Tr(TEXT.completed), "faded"
	elseif st.ready then
		local ender = row[QL.F_ENDER] or ""
		text = (ender ~= "" and not QL.SameEnder(row)) and Tr(TEXT.readyTo):format(ender) or Tr(TEXT.ready)
		ink = "ready"
	elseif st.onQuest then
		text, ink = Tr(TEXT.inLog), "text"
	elseif st.available then
		text, ink = Tr(TEXT.available), "mark"
	elseif st.unmet then
		text, ink = QL.UnmetText(st.unmet, st.unmetA, st.unmetB) or Tr(TEXT.stepNot), "faded"
	else
		text, ink = Tr(TEXT.requires):format(row[QL.F_REQ]), "faded"
	end
	if st.hidden then
		text = text .. "  " .. Tr(TEXT.hidden)
	end
	return text, ink
end

local function Ink(fs, ink)
	if ink == "ready" then
		Kit().TierInk(fs, 2)
	else
		Book.Ink(fs, ink)
	end
end

-- the lines a tooltip would get (the Quest List's other characters' and group's: QL.RecordLines, QL.Party.TipLines),
-- their colour codes taken out (dark ink on the parchment)
local collected = {}
local collector = { AddLine = function(_, text)
	if type(text) == "string" and text ~= "" then
		collected[#collected + 1] = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	end
end }
local function OthersLines(QL, id)
	wipe(collected)
	if QL.RecordLines then
		pcall(QL.RecordLines, collector, id)
	end
	if QL.Party and QL.Party.TipLines then
		pcall(QL.Party.TipLines, collector, id)
	end
	return collected
end

local function FootLabel(b, text)
	b.text:SetText(Tr(text))
	Book.Fit(b.text, U(VL.FOOT_W - 24))
end

function DrawNotice()
	if not P.sheet then
		return
	end
	local QL, row = QLib(), V.pickedRow
	local LP = Page.parts
	local shown = QL ~= nil and row ~= nil and not V.hint
	P.scroll:SetShown(shown)
	P.footHolder:SetShown(shown)
	LP.info:SetShown(shown)
	LP.infoPip:Hide()
	LP.nameR:SetShown(shown)
	if not shown then
		LP.nameR:SetText("")
		return
	end
	local id = row[QL.F_ID]
	local st = StateOf(row)
	local L, K = Page.L, Kit()
	local W = L.PAGE[3] - L.PAGE[1]
	LP.nameR:SetText(row[QL.F_TITLE])
	Book.Fit(LP.nameR, U(L.NAME_R[3] - L.NAME_R[1]))
	-- the line under the name: its level, the level it needs, its zone; its pip
	local parts = {}
	if row[QL.F_LEVEL] > 0 then
		parts[#parts + 1] = Tr(TEXT.level):format(row[QL.F_LEVEL])
	end
	if row[QL.F_REQ] > 0 then
		parts[#parts + 1] = Tr(TEXT.requires):format(row[QL.F_REQ])
	end
	local zone = QL.ZoneShown(QL.ZoneOf(row))
	if zone and zone ~= "" then
		parts[#parts + 1] = zone
	end
	LP.info:SetText(table.concat(parts, "  -  "))
	Book.Ink(LP.info, "faded")
	local pip = Pip(QL, row, st.completed)
	if pip then
		local w = (Safe.Finite(LP.info:GetStringWidth()) or 0) / U(1)
		local cx, cy = (L.INFO[1] + L.INFO[3]) / 2 - w / 2 - 14, (L.INFO[2] + L.INFO[4]) / 2
		K.Mark(LP.infoPip, pip)
		Book.Rect(LP.infoPip, cx - 8, cy - 8, cx + 8, cy + 8)
		LP.infoPip:Show()
	end
	-- whether it can be taken now
	local y = 4
	local status, ink = Status(QL, st)
	P.status:SetText(status)
	Ink(P.status, ink)
	Book.Rect(P.status, 0, y, W, y + VL.STATUS_H, P.sheet)
	y = y + VL.STATUS_H + 4
	if row[QL.F_EVENT] ~= 0 then
		local data = QL.Data()
		P.event:SetText(Tr(TEXT.event):format(data.events and data.events[row[QL.F_EVENT]] or "its event"))
		y = y + K.Para(P.event, 0, y, W, P.sheet) + 6
	else
		P.event:Hide()
	end
	-- where it begins, who takes it back
	K.Heading(y, TEXT.begins, P.sheet, P.heads, W)
	y = y + L.HEAD_H + 2
	local b = VL.ROW_ICON
	local kind = QL.StarterKind(row)
	if not (kind and QL.SetStarterIcon(P.beginIcon, kind)) then
		MelloUI.Widgets.Icon(P.beginIcon, "quest_mark")
	end
	P.beginIcon:SetDesaturated(false)
	P.beginIcon:SetAlpha(1)
	Book.Rect(P.beginIcon, 4, y + 1, 4 + b, y + 1 + b, P.sheet)
	P.beginIcon:Show()
	P.begins:SetText(QL.Panel.BeginsAt and QL.Panel.BeginsAt(row) or Tr(TEXT.unknown))
	y = y + max(b + 4, K.Para(P.begins, VL.BEGIN_X, y + 3, W - VL.BEGIN_X, P.sheet) + 8)
	local ender = row[QL.F_ENDER] or ""
	if ender ~= "" and not QL.SameEnder(row) then
		local where = QL.EnderZoneName and QL.EnderZoneName(row)
		P.handIn:SetText(Tr(TEXT.handIn):format(where and (ender .. ", " .. where) or ender))
		y = y + K.Para(P.handIn, VL.BEGIN_X, y, W - VL.BEGIN_X, P.sheet) + 6
	else
		P.handIn:Hide()
	end
	-- its chain, step by step (the steps the Quest List would list for you)
	local n = 0
	local chainID = row[QL.F_CHAIN]
	local chain = chainID ~= 0 and QL.byChain and QL.byChain[chainID] or nil
	local data = QL.Data()
	P.rule1:SetShown(chain ~= nil)
	if chain and #chain > 1 then
		y = y + 6
		Book.Rect(P.rule1, L.RULE[1], y, L.RULE[2], y + 2, P.sheet)
		y = y + 12
		local h = K.Heading(y, TEXT.chain, P.sheet, P.heads, W)
		local name = data.chains and data.chains[chainID]
		if name then
			h:SetText(Tr(TEXT.chain) .. "  -  " .. name)
		end
		y = y + L.HEAD_H
		for _, r2 in ipairs(chain) do
			if r2 == row or QL.Eligible(r2) then
				n = n + 1
				local s = Step(n)
				local st2 = r2 == row and st or StateOf(r2)
				QL.Panel.StateIcon(s.icon, st2)
				Book.Rect(s.icon, 4, y + 3, 4 + VL.ROW_ICON - 2, y + 1 + VL.ROW_ICON, P.sheet)
				local step = QL.chainStep and QL.chainStep[r2]
				s.text:SetText(step and ("%d. %s"):format(step, r2[QL.F_TITLE]) or r2[QL.F_TITLE])
				Book.Rect(s.text, VL.BEGIN_X, y, W - VL.STATE_W - 8, y + VL.STEP, P.sheet)
				Book.Ink(s.text, r2 == row and "mark" or (st2.completed and "faded" or "text"))
				s.state:SetText(StateWord(st2, r2 == row, QL, chain))
				Book.Rect(s.state, W - VL.STATE_W, y, W, y + VL.STEP, P.sheet)
				Book.Ink(s.state, "faded")
				s.icon:Show()
				s.text:Show()
				s.state:Show()
				y = y + VL.STEP
			end
		end
	else
		P.rule1:Hide()
		local h = P.heads[TEXT.chain]
		if h then
			h:Hide()
		end
	end
	for i = n + 1, #P.steps do
		HideStep(P.steps[i])
	end
	-- your other characters, your group
	local lines = OthersLines(QL, id)
	local k = 0
	if #lines > 0 then
		y = y + 10
		P.rule2:Show()
		Book.Rect(P.rule2, L.RULE[1], y, L.RULE[2], y + 2, P.sheet)
		y = y + 12
		K.Heading(y, TEXT.others, P.sheet, P.heads, W)
		y = y + L.HEAD_H
		for _, text in ipairs(lines) do
			k = k + 1
			local fs = P.others[k]
			if not fs then
				fs = Text("GameFontHighlightSmall", "ink")
				Book.Ink(fs, "faded")
				P.others[k] = fs
			end
			fs:SetText(text)
			y = y + K.Para(fs, 4, y, W - 4, P.sheet) + 4
		end
	else
		P.rule2:Hide()
		local h = P.heads[TEXT.others]
		if h then
			h:Hide()
		end
	end
	for i = k + 1, #P.others do
		P.others[i]:Hide()
	end
	P.sheet:SetHeight(U(y + 10))
	P.range = max(0, y + 10 - (L.PAGE[4] - L.PAGE[2]))
	if (Safe.Finite(P.scroll:GetVerticalScroll()) or 0) > U(P.range) then
		P.scroll:SetVerticalScroll(U(P.range))
	end
	-- the foot
	local F = P.foot
	local pinned = QL.trackedQuestID ~= nil and QL.trackedQuestID == id
	FootLabel(F.route, pinned and TEXT.routing or TEXT.route)
	F.route:SetPicked(pinned)
	local canHide = not (st.completed or st.onQuest)
	FootLabel(F.hide, st.hidden and TEXT.unhide or TEXT.hide)
	F.hide.tipTitle = Tr(st.hidden and TEXT.unhide or TEXT.hide)
	F.hide.tipLine = Tr(st.hidden and TEXT.unhideTip or TEXT.hideTip)
	F.hide:SetEnabled(canHide)
	F.open:SetEnabled(st.onQuest and true or false)
	local where = (st.ready and QL.EndPoint(row)) or select(2, QL.GiverPoint(row))
		or (QL.InstanceStart(row) and QL.EntrancePoint(QL.InstanceStart(row)))
	F.show:SetEnabled(where and true or false)
	F.route:SetEnabled(where and true or false)
end
V.DrawNotice = DrawNotice

--------------------------------------------------------------------------------
-- the foot's acts
--------------------------------------------------------------------------------

-- the entry the Quest List's acts take: the picked quest's state
local function PickedEntry()
	local row = V.pickedRow
	return row and StateOf(row) or nil
end

-- Show: its pin set (as the Quest List's click: through Route when it is on), MelloUI's map at it; else the game's map
-- at its zone (its window: out of a fight). Never in the Gamepad UI (a map opened from MelloUI code there blocks its
-- bindings: QuestActs.Open's rule)
function V.ShowOnMap()
	local QL, e = QLib(), PickedEntry()
	if not (QL and e) then
		return
	end
	if Safe.GamepadUI() then
		local A = rawget(MelloUI, "QuestActs")
		MelloUI:Print(A and A.GAMEPAD or "")
		return
	end
	local id = e.row[QL.F_ID]
	if QL.trackedQuestID ~= id then
		local set, chimed = QL.SetWaypoint(e.row, e.ready)
		if not set then
			MelloUI:Announce(Tr(TEXT.showNone), "info")
			return
		end
		if not chimed then
			MelloUI:PlayUISound("waypoint_set")
		end
		if QL.RefreshPins then
			QL.RefreshPins()
		end
	end
	local mapID, x, y
	local ok, point = pcall(C_Map.GetUserWaypoint)
	if ok and type(point) == "table" then
		mapID = Safe.Finite(point.uiMapID)
		local pos = point.position
		if type(pos) == "table" then
			x, y = Safe.Finite(pos.x), Safe.Finite(pos.y)
		end
	end
	local map = MelloUI.GetModule and MelloUI:GetModule("Map")
	if map and map.isEnabled and map.ShowPoint then
		Book.Hide()
		local okShow, shown = pcall(map.ShowPoint, map, mapID, x, y)
		if not okShow then
			geterrorhandler()(shown)
		end
		return
	end
	if InCombatLockdown() then
		MelloUI:Announce(Tr(TEXT.after), "info")
		return
	end
	Book.Hide()
	local open = rawget(_G, "OpenWorldMap")
	if type(open) == "function" then
		pcall(open, mapID)
	end
end

local function FootClick(self)
	local QL, e = QLib(), PickedEntry()
	if not (QL and e) then
		return
	end
	local key = self.key
	if key == "show" then
		V.ShowOnMap()
		return
	elseif key == "route" then
		QL.Panel.Act(e)
	elseif key == "hide" then
		QL.Panel.Act(e, true)
	elseif key == "open" then
		Page.ToLetter(e.row[QL.F_ID])
		return
	end
	V.Update()
end

local FOOT = { "show", "route", "hide", "open" }
local FOOT_TIP = { show = "showTip", route = "routeTip", hide = "hideTip", open = "openTip" }

local function Scroll_OnWheel(self, delta)
	local cur = Safe.Finite(self:GetVerticalScroll()) or 0
	self:SetVerticalScroll(max(0, min(U(P.range or 0), cur - delta * U(Page.L.WHEEL))))
end

local function MakeNotice(holder)
	local L, K = Page.L, Kit()
	local p = L.PAGE
	local scroll = CreateFrame("ScrollFrame", nil, holder)
	Book.Rect(scroll, p[1], p[2], p[3], p[4])
	scroll:SetFrameLevel(holder:GetFrameLevel() + 4)
	scroll:EnableMouseWheel(true)
	Perf.SetScript(scroll, "OnMouseWheel", Scroll_OnWheel)
	local sheet = CreateFrame("Frame", nil, scroll)
	sheet:SetSize(U(p[3] - p[1]), U(p[4] - p[2]))
	scroll:SetScrollChild(sheet)
	P.scroll, P.sheet = scroll, sheet
	P.status = Text("GameFontNormalLarge", "ink", "CENTER")
	P.status:SetWordWrap(false)
	P.status:SetJustifyV("MIDDLE")
	P.event = Text("GameFontHighlightSmall", "ink", "CENTER")
	Book.Ink(P.event, "faded")
	P.beginIcon = sheet:CreateTexture(nil, "ARTWORK", nil, 2)
	P.begins = Text("GameFontHighlight", "ink")
	P.handIn = Text("GameFontHighlightSmall", "ink")
	Book.Ink(P.handIn, "faded")
	local QI = MelloUI.QuestInk
	local faded = QI and QI.INK and QI.INK.faded
	for _, key in ipairs({ "rule1", "rule2" }) do
		local t = sheet:CreateTexture(nil, "ARTWORK", nil, 1)
		if faded then
			t:SetColorTexture(faded[1], faded[2], faded[3], 0.45)
		end
		P[key] = t
	end
	-- the foot: four plates across the right page
	local foot = CreateFrame("Frame", nil, holder)
	foot:SetAllPoints(holder)
	foot:SetFrameLevel(holder:GetFrameLevel() + 6)
	P.footHolder = foot
	local gap = (p[3] - p[1] - #FOOT * VL.FOOT_W) / (#FOOT - 1)
	for i, key in ipairs(FOOT) do
		local x = p[1] + (i - 1) * (VL.FOOT_W + gap)
		local rect = { x, L.FOOT_Y, x + VL.FOOT_W, L.FOOT_Y + L.FOOT_H }
		K.Plate(foot, rect)
		local b = Book.Button(foot, rect, TEXT[key], FootClick, Tr(TEXT[key]), Tr(TEXT[FOOT_TIP[key]]))
		b.key = key
		P.foot[key] = b
	end
end

--------------------------------------------------------------------------------
-- the view's life (BookQuestLog.lua asks): made with the page, shown with its ribbon, read and drawn
--------------------------------------------------------------------------------

local listening = false
function V.Build(holder)
	MakeHead(holder)
	MakeNotice(holder)
	V.Show(false)
	if not listening then
		listening = true
		-- the Quest List's settings changed (its options, Show Quests For): read again while the view shows; another
		-- group or filter picks its first quest
		MelloUI:On("setting", function(name, key)
			local QL = QLib()
			if not (QL and QL.M and name == QL.M.name and Page.parts.built and V.shown) then
				return
			end
			if key == "filter" then
				V.pickedRow = nil
				local list = Page.parts.list
				if list then
					list.Reset()
				end
			end
			V.Update()
		end, "Book: Quest List")
	end
end

function V.Show(on)
	V.shown = on and true or false
	P.group:SetShown(V.shown)
	P.done:SetShown(V.shown)
	if not V.shown then
		P.empty:Hide()
		P.hint:Hide()
		P.scroll:Hide()
		P.footHolder:Hide()
	end
end

function V.Draw()
	local LP = Page.parts
	local list = LP.list
	if not (list and V.shown) then
		return
	end
	local QL = QLib()
	local hint = V.hint
	P.group:SetShown(not hint)
	P.done:SetShown(not hint)
	if not hint then
		P.group.text:SetText(V.title and Tr(V.title) or "")
		Book.Fit(P.group.text, U(VL.GROUP[3] - VL.GROUP[1] - 36 - VL.ARROW))
		P.done:SetText(MelloUI.Widgets.Tr("%d of %d done"):format(V.done or 0, V.total or 0))
	end
	list.data = V.rows
	list.Draw()
	P.empty:SetShown(not hint and #V.rows == 0)
	P.empty:SetText(V.empty and Tr(V.empty) or "")
	P.hint:SetShown(hint)
	if hint and QL and QL.HINT then
		P.hint:SetText(Tr(QL.HINT.title) .. "\n\n" .. Tr(QL.HINT.lines[1] or "") .. "\n" .. Tr(QL.HINT.lines[2] or ""))
	end
	DrawNotice()
	local tray = LP.optionsTray
	if tray and tray.frame:IsShown() then
		tray.Draw()
	end
end

function V.Update()
	if not V.shown then
		return
	end
	Read()
	V.Draw()
end

function V.SearchNow(want)
	if want == V.search then
		return
	end
	V.search = want
	V.pickedRow = nil
	local list = Page.parts.list
	if list then
		list.Reset()
	end
	V.Update()
end

-- the cog's rows: the Quest List's options (QL.Panel.Options: its gear menu's), each a checkbox
local optionRows = {}
local function Option_Click(r)
	r.opt.set()
end
function V.OptionRows()
	local QL = QLib()
	local list = QL and QL.Panel.Options and QL.Panel.Options() or {}
	for i, o in ipairs(list) do
		local r = optionRows[i] or {}
		optionRows[i] = r
		r.opt, r.label, r.kind, r.click = o, o.label, "check", Option_Click
		r.ticked = o.get()
		r.dim, r.tip = nil, nil
	end
	for i = #list + 1, #optionRows do
		optionRows[i] = nil
	end
	return optionRows
end

--------------------------------------------------------------------------------
-- the pad (BookQuestLog.lua asks): A picks, X routes (the pin), Y hides or shows again
--------------------------------------------------------------------------------

function V.PadKeys(c)
	local d = c and c.data
	local QL = QLib()
	if not (QL and d and d.row) then
		return Page.parts.list and Page.parts.list.PadKeys(c) or nil
	end
	local e = d.entry
	local pinned = QL.trackedQuestID ~= nil and QL.trackedQuestID == d.id
	local keys = { A = Tr(TEXT.details),
		X = { Tr(pinned and TEXT.routing or TEXT.route), function()
			QL.Panel.Act(e)
			V.Update()
		end } }
	if not (e.completed or e.onQuest) then
		keys.Y = { Tr(e.hidden and TEXT.unhide or TEXT.hide), function()
			QL.Panel.Act(e, true)
			V.Update()
		end }
	end
	return keys
end
