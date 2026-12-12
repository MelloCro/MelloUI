--------------------------------------------------------------------------------
-- MelloUI Book - the Quest Log window
--
-- (2.1.116; docs/plans/book-questlog.md, its parity list docs/plans/book-questlog-parity.md) The user, 2026-12-05:
-- "continue on the Quest Log"; the sketch picked: "C" (the letter). The book's fifth bookmark is its own window: one
-- painted spread (questlog.tga: the Professions spread with the Quest Log bookmark lit; Workspace/BuildData/output/
-- book_questlog_sketch/ql_art.py), live text and the book's own pieces (the Reputation page's plates, fold buttons and
-- tick; the Spellbook's slot frames, box, ribbon and options tray; the stand-in pips of professions_marks.tga; the
-- Character page's tab plate cut narrower, questlog_plate.tga). The log is read by MelloUI's one reader
-- (Core/QuestLogRead.lua, the map's quest log's too); every act on a quest is the Quest Tracker's (MelloUI.QuestActs).
--
--   The left page: "Quest Log", the quests against the most you may hold, the cog (Show Objectives: the book's own
--     setting -- the game's is a CVar whose change runs the world map's quest log in MelloUI's taint), the quests under
--     their zones (Book.Tree: a zone's plate folds, its count at the right, a right click tracks or untracks the whole
--     zone; each quest "[level] Title (Dungeon)" with its difficulty pip, "[N]" for party members on it, the tracked
--     tick (a click tracks), the followed one in red ink, and with Show Objectives on its open objectives under it --
--     a done one's "Ready to hand in: who, where"). A click opens its letter, Shift tracks, a chat-link click links it,
--     a right click its menu (the game's: Track, Focus, Share, Abandon; and Link in Chat).
--   The right page, the giver's letter: the quest's name engraved, "Level N - Zone" with its pip, the story in italic
--     signed "- Giver, Where" (the Quest List's data, else the game's portrait giver), the task as a checklist (the
--     next waypoint, each objective with its box and have / need, a spell to learn, required money red while short,
--     the time left ticking, the group size), its summary under it; the payment (the items to choose from, the items
--     you receive, currencies, spells, then the money and experience, honor, skill points, a title). It scrolls with
--     the wheel when long.
--   The foot: Show (MelloUI's map at the quest, else the game's), Route (follows it), Share, Track / Untrack, Abandon
--     (asked first: MelloUI:Confirm, naming the items lost); Read beside "The task" while Spoken or Voice Over has it.
--   The banner: the title, the search (title, summary and objective lines; folded zones open while it searches).
--   Doors: L (claimed from MelloUI's map while the book stands in: Core/Keys.lua), the Quest Log micro button, the
--     bookmark; a quest opened from MelloUI's Quest Tracker opens its letter (MelloUI.QuestActs.Open: Book.OpenQuest).
--   With a pad (BookPad.lua asks): every zone, quest, reward and button a stop; A opens a letter, X tracks, Y follows.
--   (2.1.116; the user, 2026-12-06: "Yes" to the Quest List's ribbon, then "A") The second ribbon, Quest List: the
--     window's other view (D.view "list", Page.SetView; LB / RB with a pad), MelloUI's Quest List on the same spread
--     with a notice of the picked quest on the right page (BookQuestList.lua, Page.QL); its rows on this page's list.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Txt = Safe.Text
local Book = MelloUI.Book
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Quest Log)")
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "questlog", art = "questlog", window = "questlog", ownTitle = true }
Book.Pages = Book.Pages or {}
Book.Pages.questlog = Page

local floor, max, min = math.floor, math.max, math.min
local U = function(px)
	return Book.U(px)
end

-- the game's text by its global, else the English
local function G(global, english)
	local v = rawget(_G, global)
	return type(v) == "string" and v ~= "" and v or Tr(english)
end

local function Acts()
	local A = rawget(MelloUI, "QuestActs")
	return type(A) == "table" and A or nil
end

local function QR()
	return MelloUI.QuestLogRead
end

local function Ask(fn, ...)
	return QR().Ask(fn, ...)
end

local function QL(name)
	local t = rawget(_G, "C_QuestLog")
	return type(t) == "table" and t[name] or nil
end

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background; the sketch's places,
-- quest_sketch.py layout C)
--------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local MARKS = MEDIA .. "professions_marks.tga"
local PLATE_ART = MEDIA .. "questlog_plate.tga"
local ITALIC = "Interface\\AddOns\\MelloUI\\Media\\Fonts\\Alegreya\\Alegreya-Italic.ttf"
local L = {
	TITLE = { 610, 152, 860, 204 }, SEARCH = { 920, 157, 1250, 201 },
	NAME_L = { 200, 266, 564, 308 }, NAME_R = { 826, 266, 1190, 308 },
	COUNT = { 140, 311, 540, 333 }, COG = { 590, 322 }, TRAY = { 300, 346, 620 },
	LIST = { x = 136, y = 348, w = 474, rows = 16, groove = { 635, 255, 647, 873 } },
	ROW = 32, LINE = 20, LINES_PAD = 6,          -- a quest's own line; each objective line under it; room after them
	PIP = { 18, 8, 34, 24 }, INK_X = 42, LINE_X = 52, TICK = { 36, 6, 14, 26 }, TRACK_W = 44,
	INFO = { 790, 347, 1226, 369 },              -- "Level N - Zone" and its pip, centred on the right page
	PAGE = { 784, 376, 1244, 828 },              -- the letter (scrolled; clear of the foot's plates and shadow)
	STORY = { 16, 424 }, SIGN_R = 444, RULE = { 16, 432 },
	HEAD_H = 42, READ = { 356, 442 }, BOX = 28, CHECK_X = 42, COUNT_R = 452, CHECK_PITCH = 34,
	SLOT = { 46, 41 }, SLOT_PITCH = 226, SLOT_ROW = 50,
	FOOT_Y = 844, FOOT_X = 784, FOOT_W = 86, FOOT_GAP = 5, FOOT_H = 42,
	PLATE_PX = { 102, 58 }, PLATE_M = 8, PLATE_TEX = { 128, 64 }, PLATE_CAP = 32, PLATE_MID = { 64, 71 },
	STORY_SIZE = 15, SIGN_SIZE = 14,
	WHEEL = 40, DIM_A = 0.47,
}
Page.L = L   -- (the tests)

local MARK_W, MARK_H = 256, 64
local MARK = { optimal = { 66.5, 6.5, 93.5, 33.5 }, medium = { 98.5, 6.5, 125.5, 33.5 },
	easy = { 130.5, 6.5, 157.5, 33.5 }, trivial = { 162.5, 6.5, 189.5, 33.5 },
	impossible = { 194.5, 6.5, 221.5, 33.5 } }
-- QuestInk's tiers (1 trivial .. 5 red: the client's relative difficulty) -> the pips
local TIER_PIP = { "trivial", "easy", "medium", "optimal", "impossible" }

local TEXT = {
	count = "%d / %d quests", empty = "Your quest log is empty.", none = "No quests match.",
	level = "Level %d", task = "The task", pay = "The payment", choose = "The payment - choose one",
	also = "You will also receive:", xp = "%s experience", ready = "Ready to hand in", readyTo = "Ready to hand in: %s",
	show = "Show", route = "Route", routing = "Routing", share = "Share", track = "Track", untrack = "Untrack",
	abandon = "Abandon", read = "Read", stop = "Stop",
	showTip = "The map goes to where this quest is done (its turn-in once it is ready).",
	showNone = "This quest has no place on the map.",
	routeTip = "Follow this quest: Route shows the way to it. Click again to let it go.",
	shareTip = "Share this quest with your group.",
	shareOff = "Only a quest that can be shared, while you are in a group.",
	trackTip = "Show this quest in the Quest Tracker, or take it off.",
	abandonTip = "Abandon this quest (you are asked first).",
	readTip = "Read the quest aloud (Voice Over). Again: stop.",
	readSpokenTip = "Play Spoken's recording of this quest. Again: stop.",
	objectives = "Show Objectives", objectivesTip = "Each quest's open objectives under its name in the list.",
	after = "After the fight", follow = "Follow", unfollow = "Stop Following",
	list = "Quest List", listTip = "The quests you can still pick up: who gives them, where, and how many you have done.",
	dungeon = "Dungeon Info", dungeonTip = "Every dungeon and raid: its bosses and what they drop, its quests, your list of items.",
}
Page.TEXT = TEXT

--------------------------------------------------------------------------------
-- the data: the log as MelloUI's reader reads it, the list's rows, the picked quest
--------------------------------------------------------------------------------

local D = { entries = {}, n = 0, quests = 0, folds = {}, picked = nil, search = nil, view = "log" }

-- (2.1.116) the window's other views, by their ribbon's key, each registered by its own file: "list" MelloUI's Quest
-- List (BookQuestList.lua), "dungeon" Dungeon Info (BookDungeonInfo.lua). Each: Available, Name, OptionsTitle (nil: no
-- cog), Build, Show, Draw, Update, Read, Selected, Pick, Fold, Tip, Extras, DrawExtras, SearchNow, OptionRows, PadKeys,
-- Wants, search; ORDER the ribbons' order
Page.Views = {}
Page.ORDER = { "log", "list", "dungeon" }

-- the other view shown now (nil on the log's own)
local function View()
	return D.view ~= "log" and Page.Views[D.view] or nil
end
Page.View = View

-- the view a list row belongs to (its own rows: d.view; the Quest List's carry d.ql)
local function RowView(d)
	local key = d and (d.view or (d.ql and "list"))
	return key and Page.Views[key] or nil
end
Page.D = D   -- (the tests, the dumps)
local C = { rows = {}, details = {}, rewards = {} }
Page.C = C
local P = { lines = {}, checks = {}, slots = {}, foot = {}, ribbons = {} }
Page.parts = P
local list

-- the book's own Show Objectives (Book.M's profile), on until switched off
local function ShowObjectives()
	local db = Book.M and Book.M.db
	return not (db and db.questObjectives == false)
end
Page.ShowObjectives = ShowObjectives

local function EntryOf(id)
	for i = 1, D.n do
		local e = D.entries[i]
		if not e.header and e.id == id then
			return e
		end
	end
	return nil
end
Page.EntryOf = EntryOf

local function Watched(id)
	local A = Acts()
	return A and A.Watched and A.Watched(id) or false
end

local function Followed(id)
	local A = Acts()
	return A and A.Followed and A.Followed() == id or false
end

-- the game's watch cap (QuestMapQuestOptions_TrackQuest: past it, its red line and nothing tracked)
local function Watch(id, on)
	local A = Acts()
	if not (A and A.Watch) then
		return false
	end
	if on and not Watched(id) then
		local n = Num(Ask(QL("GetNumQuestWatches")))
		local consts = rawget(_G, "Constants")
		local cap = type(consts) == "table" and type(consts.QuestWatchConsts) == "table"
			and Num(consts.QuestWatchConsts.MAX_QUEST_WATCHES) or nil
		if n and cap and n >= cap then
			local err = rawget(_G, "UIErrorsFrame")
			local text = G("OBJECTIVES_WATCH_TOO_MANY", "You are tracking too many quests.")
			if err and not pcall(err.AddExternalErrorMessage or error, err, text) then
				local c = rawget(_G, "RED_FONT_COLOR")
				pcall(err.AddMessage, err, text, Book.Tree.RGB(c))
			end
			return false
		end
	end
	A.Watch(id, on)
	return true
end
Page.Watch = Watch

-- the game's count of party members on a quest (QuestUtils_GetNumPartyMembersOnQuest), 0 when it cannot say
local function Party(id)
	return Num(Ask(rawget(_G, "QuestUtils_GetNumPartyMembersOnQuest"), id)) or 0
end

-- a quest's open objective lines (Show Objectives): its unfinished lines, else (done) who takes it back, a required
-- money line while short; { text, role } each ("faded", "ready", "short")
local function QuestLines(e, out)
	wipe(out)
	if e.complete then
		local name, _, _, _, zone = QR().TurnIn(e.id)
		out[1] = { text = name and Tr(TEXT.readyTo):format(zone and (name .. ", " .. zone) or name) or Tr(TEXT.ready),
			role = "ready" }
		return out
	end
	for _, o in ipairs(MelloUI.QuestObjectives.Lines(e.id)) do
		if not o[2] and o[6] then
			out[#out + 1] = { text = o[6], role = "faded" }
		end
	end
	local need = Num(Ask(QL("GetRequiredMoney"), e.id)) or 0
	local have = Num(GetMoney and GetMoney()) or 0
	if need > 0 and have < need then
		local coins = QR().Coins(have) or "0"
		out[#out + 1] = { text = coins .. " / " .. (QR().Coins(need) or ""), role = "short" }
	end
	return out
end

-- what the search finds in a quest: its title, its summary, its objective lines (lower case, plain)
local function Matches(e, text)
	if e.title:lower():find(text, 1, true) then
		return true
	end
	local _, summary = QR().Text(e.index)
	if summary and summary:lower():find(text, 1, true) then
		return true
	end
	for _, o in ipairs(MelloUI.QuestObjectives.Lines(e.id)) do
		if type(o[1]) == "string" and o[1]:find(text, 1, true) then
			return true
		end
	end
	return false
end

local FADED_CODE
local function TagCode()
	if FADED_CODE == nil then
		local QI = MelloUI.QuestInk
		local c = QI and QI.INK and QI.INK.faded
		FADED_CODE = c and ("|cff%02x%02x%02x"):format(floor(c[1] * 255 + 0.5), floor(c[2] * 255 + 0.5),
			floor(c[3] * 255 + 0.5)) or false
	end
	return FADED_CODE
end

-- a quest's row text: "[N] [level] Title (Dungeon)" (the party count, the level with "+" for an elite one: Camelot's)
local function RowName(e)
	local name = e.title
	if e.level then
		name = ("[%d%s] %s"):format(e.level, (e.tag and e.tag:find(G("ELITE", "Elite"), 1, true)) and "+" or "", name)
	end
	local party = Party(e.id)
	if party > 0 then
		name = ("[%d] %s"):format(party, name)
	end
	if e.tag then
		local code = TagCode()
		name = name .. " " .. (code and (code .. e.tag .. "|r") or e.tag)
	end
	return name
end

local function Pip(id, level)
	local QI = MelloUI.QuestInk
	local tier = QI and QI.TierForQuest and QI.TierForQuest(id, level)
	return tier and TIER_PIP[tier] or nil
end

-- the list's rows from the log: zones and their quests (a folded zone its plate alone; while searching only what
-- matches, every zone open)
local function Flatten()
	local rows, n = C.rows, 0
	local search = D.search and D.search:lower() or nil
	local objectives = ShowObjectives()
	local zone, zoneRows
	local function Add()
		n = n + 1
		local d = rows[n]
		if not d then
			d = { lines = {} }
			rows[n] = d
		end
		return d
	end
	for i = 1, D.n do
		local e = D.entries[i]
		if e.header then
			zone = Add()
			zone.kind, zone.depth, zone.folds, zone.pick = "group", 1, true, nil
			zone.name, zone.zone, zone.index, zone.id = e.title, e.title, "zone:" .. e.title, nil
			zone.collapsed = (not search) and D.folds[e.title] or false
			zone.count, zone.h, zone.bandH, zone.inkX, zone.inkEnd = e.count, nil, nil, nil, nil
			zone.ids = wipe(zone.ids or {})
			zoneRows = 0
		elseif not search or Matches(e, search) then
			if zone then
				zone.ids[#zone.ids + 1] = e.id
			end
			zoneRows = (zoneRows or 0) + 1
			if not (zone and zone.collapsed) then
				local d = Add()
				d.kind, d.depth, d.pick, d.folds, d.collapsed = "quest", 1, true, nil, nil
				d.index, d.id, d.e = e.id, e.id, e
				d.name = RowName(e)
				d.inkX, d.inkEnd = L.INK_X, L.LIST.w - L.TRACK_W
				d.pip = Pip(e.id, e.level)
				d.tracked = Watched(e.id)
				d.followed = Followed(e.id)
				if objectives then
					QuestLines(e, d.lines)
				else
					wipe(d.lines)
				end
				local k = #d.lines
				d.h = L.ROW + k * L.LINE + (k > 0 and L.LINES_PAD or 0)
				d.bandH = L.ROW
			end
		end
		-- (a zone with nothing found while searching: its plate taken back)
		if search and zone and (i == D.n or D.entries[i + 1].header) and (zoneRows or 0) == 0 then
			if rows[n] == zone then
				n = n - 1
			end
			zone = nil
		end
	end
	for k = n + 1, #rows do
		rows[k] = nil
	end
	return rows
end
Page.Flatten = Flatten

-- the picked quest kept while it is in the log; else the followed one, else the first
local function SettlePick()
	if D.picked and EntryOf(D.picked) then
		return
	end
	D.picked = nil
	local followed = Acts() and Acts().Followed and Acts().Followed()
	if followed and EntryOf(followed) then
		D.picked = followed
		return
	end
	for i = 1, D.n do
		local e = D.entries[i]
		if not e.header then
			D.picked = e.id
			return
		end
	end
end

local function Read()
	D.n, D.quests = QR().Read(D.entries)
	SettlePick()
	Flatten()
end
Page.ReadLog = Read

--------------------------------------------------------------------------------
-- the list's rows (Book.Tree): a quest's pip, its tick and its objective lines; a zone's count
--------------------------------------------------------------------------------

local function Texture(parent, layer, sub)
	return parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
end

local function Mark(t, name)
	local r = MARK[name]
	t:SetTexture(MARKS)
	t:SetTexCoord(r[1] / MARK_W, r[3] / MARK_W, r[2] / MARK_H, r[4] / MARK_H)
end

local function Clicked()
	local fn = rawget(_G, "GetMouseButtonClicked")
	local ok, b = pcall(fn or error)
	return ok and b or "LeftButton"
end

local function TierInk(fs, tier)
	local QI = MelloUI.QuestInk
	local c = QI and QI.TIER_COLOUR and QI.TIER_COLOUR[tier]
	if c then
		fs:SetTextColor(c[1], c[2], c[3])
	end
end

-- the game's quest row tooltip (QuestMapLogTitleButton_OnEnter): the title, failed, the time left; the completion
-- text, or the summary, each objective (done ones grey) and the required money; the click's hint; party progress
local function QuestTip(row)
	local d = row and row.data
	if not (d and d.kind == "quest") then
		return
	end
	local e, id = d.e, d.id
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(e.title)
	if e.failed then
		Book.TipLine(G("FAILED", "Failed"), "RED_FONT_COLOR")
	end
	local add = rawget(_G, "GameTooltip_CheckAddQuestTimeToTooltip")
	if add then
		pcall(add, GameTooltip, id)
	end
	GameTooltip:AddLine(" ")
	if e.complete then
		local text = Txt(Ask(rawget(_G, "GetQuestLogCompletionText"), e.index))
		Book.TipLine(text or G("QUEST_WATCH_QUEST_READY", "Ready for turn-in"))
	else
		local _, summary = QR().Text(e.index)
		if summary then
			Book.TipLine(summary)
			GameTooltip:AddLine(" ")
		end
		local dash = G("QUEST_DASH", "- ")
		for _, o in ipairs(MelloUI.QuestObjectives.Lines(id)) do
			if o[6] then
				Book.TipLine(dash .. o[6], o[2] and "GRAY_FONT_COLOR" or "HIGHLIGHT_FONT_COLOR")
			end
		end
		local need = Num(Ask(QL("GetRequiredMoney"), id)) or 0
		if need > 0 then
			local have = min(need, Num(GetMoney and GetMoney()) or 0)
			Book.TipLine(dash .. (QR().Coins(have) or "0") .. " / " .. (QR().Coins(need) or ""),
				have >= need and "GRAY_FONT_COLOR" or "HIGHLIGHT_FONT_COLOR")
		end
	end
	GameTooltip:AddLine(" ")
	Book.TipHint(G("CLICK_QUEST_DETAILS", "Click to view quest details"), "GREEN_FONT_COLOR")
	if Party(id) > 0 and GameTooltip.SetQuestPartyProgress then
		GameTooltip:AddLine(" ")
		Book.TipLine(G("PARTY_QUEST_STATUS_ON", "Party members on this quest:"), "NORMAL_FONT_COLOR")
		pcall(GameTooltip.SetQuestPartyProgress, GameTooltip, id, true, true)
	end
	GameTooltip:Show()
end

local function Row_Leave(self)
	if GameTooltip:IsOwned(self) then
		GameTooltip_Hide()
	end
end

local function TrackDraw(r)
	local d = r.data
	local on = d and d.tracked
	r.tick:SetShown((on or r.trackOver) and true or false)
	r.tick:SetAlpha(on and 1 or 0.45)
end

local function Track_OnClick(self)
	local r = self:GetParent()
	local d = r.data
	if not (d and d.id) then
		return
	end
	if Watch(d.id, not Watched(d.id)) then
		MelloUI:PlayUISound(Watched(d.id) and "check_on" or "check_off")
	end
end

local function Track_OnEnter(self)
	local r = self:GetParent()
	r.trackOver = true
	TrackDraw(r)
	local d = r.data
	if d and d.id then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(Tr(Watched(d.id) and TEXT.untrack or TEXT.track))
		Book.TipLine(Tr(TEXT.trackTip))
		GameTooltip:Show()
	end
end

local function Track_OnLeave(self)
	local r = self:GetParent()
	r.trackOver = nil
	TrackDraw(r)
	GameTooltip_Hide()
end

local function Extras(r)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	for _, key in ipairs(Page.ORDER) do
		local V = Page.Views[key]
		if V and V.Extras then
			V.Extras(r)   -- (the other views' rows' own parts: BookQuestList.lua, BookDungeonInfo.lua)
		end
	end
	r.pip = Texture(r.content, "ARTWORK", 3)
	r.count = Book.Text(r.content, "GameFontNormalSmall", "plate")
	Book.Light(r.count, "faint")
	r.count:SetJustifyH("RIGHT")
	r.count:SetJustifyV("MIDDLE")
	r.tick = Book.Tree.Atlas(r.content, "tick", "ARTWORK", 3)
	r.track = CreateFrame("Button", nil, r)
	Perf.SetScript(r.track, "OnClick", Track_OnClick)
	Perf.SetScript(r.track, "OnEnter", Track_OnEnter)
	Perf.SetScript(r.track, "OnLeave", Track_OnLeave)
	local Pad = rawget(MelloUI, "Gamepad")
	if Pad and Pad.Skip then
		Pad.Skip(r.track)   -- (the pad's X tracks: no stop of its own beside the row)
	end
	r.lines = {}
end

local function DrawExtras(r, d)
	for _, key in ipairs(Page.ORDER) do
		local V = Page.Views[key]
		if V and V.DrawExtras then
			V.DrawExtras(r, d)   -- (each view's parts shown on its own rows, hidden on the others')
		end
	end
	local quest, zone = d.kind == "quest", d.kind == "group"
	local W = L.LIST.w
	r.count:SetShown(zone)
	r.pip:SetShown(quest and d.pip ~= nil)
	r.track:SetShown(quest)
	if zone then
		Book.Rect(r.count, W - 90, 0, W - 18, L.ROW, r.content)
		r.count:SetText(d.count)
	end
	if not quest then
		r.tick:Hide()
		for _, fs in ipairs(r.lines) do
			fs:Hide()
		end
		return
	end
	if d.pip then
		Mark(r.pip, d.pip)
		Book.Rect(r.pip, L.PIP[1], L.PIP[2], L.PIP[3], L.PIP[4], r.content)
	end
	local t = L.TICK
	Book.Rect(r.tick, W - t[1], t[2], W - t[3], t[4], r.content)
	Book.Rect(r.track, W - L.TRACK_W, 0, W, L.ROW, r)
	TrackDraw(r)
	-- (the followed quest's name in the red ink: the game marks its super-tracked quest in the list)
	Book.Ink(r.ink, d.followed and "mark" or "text")
	for k, ln in ipairs(d.lines) do
		local fs = r.lines[k]
		if not fs then
			fs = Book.Text(r.content, "GameFontHighlightSmall", "ink")
			fs:SetJustifyH("LEFT")
			fs:SetJustifyV("MIDDLE")
			fs:SetWordWrap(false)
			r.lines[k] = fs
		end
		local y = L.ROW + (k - 1) * L.LINE - 4
		Book.Rect(fs, L.LINE_X, y, W - 16, y + L.LINE, r.content)
		fs:SetText(ln.text)
		if ln.role == "ready" then
			TierInk(fs, 2)
		elseif ln.role == "short" then
			TierInk(fs, 5)
		else
			Book.Ink(fs, "faded")
		end
		fs:Show()
	end
	for k = #d.lines + 1, #r.lines do
		r.lines[k]:Hide()
	end
end

--------------------------------------------------------------------------------
-- picking, folding, the menus
--------------------------------------------------------------------------------

local DrawLetter   -- (below)

local function Draw()
	if not P.built then
		return
	end
	local V = View()
	if V then
		V.Draw()
		return
	end
	-- (the game's count: GetNumQuestLogEntries' second answer, its quests without the headings)
	local ok, _, n = pcall(QL("GetNumQuestLogEntries") or error)
	local numQuests = ok and Num(n) or D.quests
	local consts = rawget(_G, "Constants")
	local most = type(consts) == "table" and type(consts.QuestLogConsts) == "table"
		and Num(consts.QuestLogConsts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT) or Num(Ask(QL("GetMaxNumQuestsCanAccept")))
		or 20
	P.count:SetText(Tr(TEXT.count):format(numQuests, most))
	if numQuests > most then
		TierInk(P.count, 5)
	else
		Book.Ink(P.count, "faded")
	end
	list.data = C.rows
	list.Draw()
	P.none:SetShown(#C.rows == 0)
	P.none:SetText(Tr(D.search and TEXT.none or TEXT.empty))
	DrawLetter()
	if P.optionsTray and P.optionsTray.frame:IsShown() then
		P.optionsTray.Draw()
	end
end
Page.Draw = Draw

local function Update()
	if not P.built then
		return
	end
	local V = View()
	if V then
		V.Update()
		return
	end
	Read()
	Draw()
end
Page.Update = Update

-- a quest picked: its letter on the right page, scrolled to its top
function Page.Select(id, quiet)
	if not EntryOf(id) then
		return false
	end
	if D.picked ~= id then
		D.picked = id
		if not quiet then
			MelloUI:PlayUISound("click")
		end
		if P.scroll then
			P.scroll:SetVerticalScroll(0)
		end
	end
	if list then
		for i, d in ipairs(C.rows) do
			if d.id == id then
				list.ShowEntry(i)
				break
			end
		end
		list.Draw()
	end
	DrawLetter()
	return true
end

local function Menu(owner, id)
	local menu = rawget(_G, "MenuUtil")
	local A = Acts()
	if not (type(menu) == "table" and menu.CreateContextMenu and A) or Safe.GamepadUI() then
		return
	end
	menu.CreateContextMenu(owner, function(_, root)
		local e = EntryOf(id)
		if e then
			root:CreateTitle(e.title)
		end
		local watched = Watched(id)
		root:CreateButton(G(watched and "UNTRACK_QUEST" or "TRACK_QUEST", watched and "Untrack Quest" or "Track Quest"),
			function()
				Watch(id, not Watched(id))
			end)
		root:CreateButton(Followed(id) and G("STOP_SUPER_TRACK_QUEST", "Stop Focus") or G("SUPER_TRACK_QUEST", "Focus"),
			function()
				A.Follow(id)
			end)
		local share = root:CreateButton(G("SHARE_QUEST", "Share Quest"), function()
			A.Share(id)
		end)
		if not A.Shareable(id) and share.SetEnabled then
			share:SetEnabled(false)
		end
		root:CreateButton(G("SHARE_IN_CHAT", "Link in Chat"), function()
			A.LinkInChat(id)
		end)
		if A.CanAbandon(id) then
			root:CreateButton(G("ABANDON_QUEST", "Abandon Quest"), function()
				A.Abandon(id)
			end)
		end
	end)
end
Page.Menu = Menu

-- a zone's menu (the game's header right click): Track All, Untrack All
local function ZoneMenu(owner, d)
	local menu = rawget(_G, "MenuUtil")
	if not (type(menu) == "table" and menu.CreateContextMenu) or Safe.GamepadUI() then
		return
	end
	menu.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(d.zone)
		root:CreateButton(G("QUEST_LOG_TRACK_ALL", "Track All"), function()
			for _, id in ipairs(d.ids) do
				if not Watch(id, true) then
					break
				end
			end
		end)
		root:CreateButton(G("QUEST_LOG_UNTRACK_ALL", "Untrack All"), function()
			for _, id in ipairs(d.ids) do
				Watch(id, false)
			end
		end)
	end)
end

-- a quest row clicked as the game's (QuestMapLogTitleButton_OnClick): a chat-link click links it, Shift tracks, a
-- right click its menu, else its letter
local function Pick(d, row)
	local V = RowView(d)
	if V then
		V.Pick(d, row)
		return
	end
	local A, id = Acts(), d.id
	if not id then
		return
	end
	if A and A.Link and A.Link(id) then
		return
	end
	local button = Clicked()
	if button == "RightButton" then
		Menu(row, id)
		return
	end
	if IsModifiedClick("QUESTWATCHTOGGLE") or (rawget(_G, "IsModifiedClick") == nil and IsShiftKeyDown()) then
		Watch(id, not Watched(id))
		return
	end
	Page.Select(id)
end

local function Fold(d)
	local V = RowView(d)
	if V then
		V.Fold(d)
		return
	end
	if Clicked() == "RightButton" then
		ZoneMenu(list and list.hoveredRow or Book.frame, d)
		return
	end
	if D.search then
		return   -- (every zone open while searching)
	end
	D.folds[d.zone] = not D.folds[d.zone] or nil
	MelloUI:PlayUISound(D.folds[d.zone] and "menu_close" or "menu_open")
	Flatten()
	list.data = C.rows
	list.Draw()
end

local function Row_Enter(self)
	if list then
		list.hoveredRow = self
	end
	local V = RowView(self.data)
	if V then
		V.Tip(self)
		return
	end
	QuestTip(self)
end

--------------------------------------------------------------------------------
-- the options tray (the cog): Show Objectives
--------------------------------------------------------------------------------

local optionRows = {}
local function OptionRows()
	local r = optionRows[1] or {}
	optionRows[1] = r
	r.label, r.kind, r.tip = Tr(TEXT.objectives), "check", Tr(TEXT.objectivesTip)
	r.ticked = ShowObjectives()
	r.click = function()
		local db = Book.M and Book.M.db
		if not db then
			return false
		end
		db.questObjectives = not ShowObjectives()
		Flatten()
		Draw()
	end
	return optionRows
end

Page.OptionRows = OptionRows   -- (the tests)

local function TrayAt()
	return L.TRAY[1], L.TRAY[2], L.TRAY[3], 1
end

--------------------------------------------------------------------------------
-- the letter (the right page)
--------------------------------------------------------------------------------

local function Spells()
	return Book.Pages.spellbook and Book.Pages.spellbook.Shared
end

-- a text's height in picture px as laid now
local function TextH(fs)
	return (Safe.Finite(fs:GetStringHeight()) or 0) / U(1)
end

-- a wrapped text on the sheet (the letter's; the Quest List's notice its own) at (x, y), `w` px wide; -> its height (px)
local function Para(fs, x, y, w, sheet)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", sheet or P.sheet, "TOPLEFT", U(x), -U(y))
	fs:SetWidth(U(w))
	fs:Show()
	return TextH(fs)
end

local function SheetText(font, role, justify, sheet)
	local fs = Book.Text(sheet or P.sheet, font, role or "ink")
	fs:SetJustifyH(justify or "LEFT")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(true)
	return fs
end

-- the italic face on a text; a font file the game has not read yet this session answers false at first (the user's
-- game, 2026-12-06: the letter's story left with no font, "SetText(): Font not set"): tried again a few times, the
-- letter drawn again once it holds (its lines change height)
local ITALIC_TRIES, ITALIC_WAIT = 5, 0.2
local function ItalicFace(fs, size, tries)
	if MelloUI:SetFace(fs, ITALIC, size, "") then
		if tries and P.built and P.letter and P.letter:IsShown() then
			DrawLetter()
		end
		return
	end
	tries = (tries or 0) + 1
	if tries <= ITALIC_TRIES and C_Timer and C_Timer.After then
		C_Timer.After(ITALIC_WAIT, function()
			ItalicFace(fs, size, tries)
		end)
	end
end

-- the italic hand (Alegreya Italic through MelloUI:SetFace: other alphabets kept), in ink; the book's own font first,
-- so it is never without one
local function Italic(size, role, justify)
	local fs = P.sheet:CreateFontString(nil, "ARTWORK", MelloUI.Widgets.FontObject("GameFontHighlight"))
	ItalicFace(fs, size)
	Book.Ink(fs, role or "text")
	fs:SetJustifyH(justify or "LEFT")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(true)
	return fs
end

-- a plate laid round a button's rect (picture px from rel's top left): the cut plate, its soft shadow round it; at
-- another size than the foot's (Dungeon Info's chips, feet, back plate) in three slices: its octagon's ends kept, the
-- plate's plain strip stretched between them (its middle's lighter patch would smear)
local PLATE_PIECE = { 0, 0, L.PLATE_PX[1], L.PLATE_PX[2] }
local function Plate(parent, rect, rel)
	local m = L.PLATE_M
	if rect[3] - rect[1] ~= L.FOOT_W or rect[4] - rect[2] ~= L.FOOT_H then
		local s = (rect[4] - rect[2]) / L.FOOT_H
		local g = Book.Slices(parent, "ARTWORK", 0, PLATE_ART, L.PLATE_TEX[1], L.PLATE_TEX[2], PLATE_PIECE, L.PLATE_CAP,
			L.PLATE_MID)
		Book.LaySlices(g, rect[1] - m * s, rect[2] - m * s, rect[3] + m * s, rect[4] + m * s, rel)
		return g
	end
	local t = Texture(parent, "ARTWORK", 0)
	t:SetTexture(PLATE_ART)
	t:SetTexCoord(0, L.PLATE_PX[1] / L.PLATE_TEX[1], 0, L.PLATE_PX[2] / L.PLATE_TEX[2])
	Book.Rect(t, rect[1] - m, rect[2] - m, rect[3] + m, rect[4] + m, rel)
	return t
end

-- a heading in the red ink ("The task", "The payment"; the Quest List's notice: its own sheet and headings, `x1` its
-- right end)
local function Heading(y, text, sheet, heads, x1)
	heads, sheet = heads or P.heads, sheet or P.sheet
	local h = heads[text]
	if not h then
		h = SheetText("GameFontNormal", "ink", nil, sheet)
		Book.Ink(h, "mark")
		h:SetWordWrap(false)
		h:SetJustifyV("MIDDLE")
		heads[text] = h
	end
	h:SetText(Tr(text))
	Book.Rect(h, 0, y, x1 or (L.READ[1] - 8), y + L.HEAD_H, sheet)
	h:Show()
	return h
end

-- an objective's row: its box (ticked when done), its words, its count at the right
local function Check(i)
	local c = P.checks[i]
	if c then
		return c
	end
	local S = Spells()
	c = {}
	c.box = Texture(P.sheet, "ARTWORK", 1)
	if S then
		S.Art(c.box, "box")
	end
	c.tick = Book.Tree.Atlas(P.sheet, "tick", "ARTWORK", 2)
	c.text = SheetText("GameFontHighlight", "ink")
	c.count = SheetText("GameFontHighlight", "ink", "RIGHT")
	c.count:SetWordWrap(false)
	c.icon = Texture(P.sheet, "ARTWORK", 3)
	P.checks[i] = c
	return c
end

local function HideCheck(c)
	c.box:Hide()
	c.tick:Hide()
	c.text:Hide()
	c.count:Hide()
	c.icon:Hide()
end

-- one row of the task at y: text, done (ticked), its count ("7 / 10") or nil, its role; -> its height
local function LayCheck(i, y, text, done, count, ink, icon)
	local c = Check(i)
	local b = L.BOX
	-- (the tray's box and tick (BookSpells.lua: BOX_ART, PlaceRow) scaled from its 46 px box to this one)
	local k = b / 46
	local bx = 2
	Book.Rect(c.box, bx - 6 * k, y - 2 * k, bx + 50 * k, y + 52 * k, P.sheet)
	c.box:Show()
	local cx, cy = bx + b / 2, y + b / 2
	Book.Rect(c.tick, cx - 14 * k, cy - 13.5 * k, cx + 14 * k, cy + 11.5 * k, P.sheet)
	c.tick:SetShown(done and true or false)
	c.icon:SetShown(icon ~= nil)
	local x = L.CHECK_X
	if icon then
		c.icon:SetTexture(icon)
		Book.Rect(c.icon, x, y, x + b, y + b, P.sheet)
		x = x + b + 6
	end
	c.count:SetShown(count ~= nil)
	local right = L.COUNT_R
	if count then
		c.count:SetText(count)
		Book.Rect(c.count, L.COUNT_R - 110, y, L.COUNT_R, y + b, P.sheet)
		c.count:SetJustifyV("MIDDLE")
		local w = (Safe.Finite(c.count:GetStringWidth()) or 0) / U(1)
		right = L.COUNT_R - 10 - min(110, w)
		Book.Ink(c.count, done and "faded" or "text")
	end
	c.text:SetText(text)
	local h = Para(c.text, x, y + 3, right - x)
	if ink == "short" then
		TierInk(c.text, 5)
	else
		Book.Ink(c.text, done and "faded" or ink or "text")
	end
	return max(L.CHECK_PITCH, h + 12)
end

-- a reward's slot: its rimmed icon, its count, its name right of it; its tooltip and link
local function Slot_OnEnter(self)
	local r, id = self.reward, D.picked
	if not (r and id) then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok
	if r.spellID then
		ok = pcall(GameTooltip.SetSpellByID, GameTooltip, r.spellID)
	elseif r.currencyIndex then
		ok = pcall(GameTooltip.SetQuestLogCurrency, GameTooltip, "reward", r.currencyIndex, id)
	elseif r.kind then
		ok = pcall(GameTooltip.SetQuestLogItem, GameTooltip, r.kind, r.index, id)
	end
	if not ok then
		GameTooltip:SetText(r.name or "")
	end
	GameTooltip:Show()
end

local function Slot_OnClick(self)
	local r, id = self.reward, D.picked
	if not (r and id and r.kind) or not IsModifiedClick() then
		return
	end
	local link = QR().RewardLink(r.kind, r.index, id, r.name, r.itemID)
	local handle = rawget(_G, "HandleModifiedItemClick")
	if link and type(handle) == "function" then
		pcall(handle, link)
	end
end

local function Slot(i)
	local b = P.slots[i]
	if b then
		return b
	end
	b = CreateFrame("Button", nil, P.sheet)
	b.icon = Texture(b, "ARTWORK", 1)
	b.frame = Texture(b, "ARTWORK", 2)
	b.count = Book.Text(b, "NumberFontNormal", "plate")
	b.count:SetDrawLayer("OVERLAY", 7)
	b.count:SetJustifyH("RIGHT")
	b.name = Book.Text(b, "GameFontHighlightSmall", "ink")
	b.name:SetJustifyH("LEFT")
	b.name:SetJustifyV("MIDDLE")
	b.name:SetWordWrap(true)
	b.name:SetMaxLines(2)
	Perf.SetScript(b, "OnEnter", Slot_OnEnter)
	Perf.SetScript(b, "OnLeave", GameTooltip_Hide)
	Perf.SetScript(b, "OnClick", Slot_OnClick)
	P.slots[i] = b
	return b
end

-- the item's quality colour as parchment ink (QuestInk.InkOf), else the ink
local function QualityInk(fs, quality)
	local QI = MelloUI.QuestInk
	local get = rawget(_G, "C_Item") and C_Item.GetItemQualityColor or rawget(_G, "GetItemQualityColor")
	if quality and quality > 1 and QI and QI.InkOf and type(get) == "function" then
		local ok, r, g, b = pcall(get, quality)
		if ok and r then
			fs:SetTextColor(QI.InkOf(r, g, b))
			return
		end
	end
	Book.Ink(fs, "text")
end

-- the slots of `items` from slot n + 1 on, two to a row from y; -> n, y under them
local function LaySlots(items, n, y)
	local S = Spells()
	for k, r in ipairs(items) do
		n = n + 1
		local b = Slot(n)
		b.reward = r
		local col = (k - 1) % 2
		if k > 1 and col == 0 then
			y = y + L.SLOT_ROW
		end
		local x = 6 + col * L.SLOT_PITCH
		local sw, sh = L.SLOT[1], L.SLOT[2]
		Book.Rect(b, x, y, x + L.SLOT_PITCH - 12, y + sh, P.sheet)
		if S then
			S.InFrame(b.frame, b.icon, x, y, x + sw, y + sh, P.sheet)
		end
		b.icon:SetTexture(r.icon or 134400)
		b.icon:SetDesaturated(r.usable == false)
		b.count:SetText(r.count and r.count > 1 and r.count or "")
		Book.Rect(b.count, x, y + sh - 18, x + sw - 5, y + sh - 3, P.sheet)
		b.name:SetText(r.name or "")
		Book.Rect(b.name, x + sw + 8, y, x + L.SLOT_PITCH - 14, y + sh, P.sheet)
		if r.quality then
			QualityInk(b.name, r.quality)
		else
			Book.Ink(b.name, "text")
		end
		b:Show()
	end
	if #items > 0 then
		y = y + L.SLOT_ROW
	end
	return n, y
end

-- the money as the client writes it, the experience after it
local function PayLine(R)
	local parts = {}
	local coins = QR().Coins(R.money)
	if coins then
		parts[#parts + 1] = coins
	end
	if R.xp > 0 then
		local fmt = rawget(_G, "BreakUpLargeNumbers")
		local ok, xp = pcall(fmt or tostring, R.xp)
		parts[#parts + 1] = Tr(TEXT.xp):format(ok and xp or R.xp)
	end
	return table.concat(parts, "     ")
end

-- the extras after the coins: honor, skill points, a title, each its own line
local function ExtraLines(R, out)
	wipe(out)
	if R.honor then
		out[#out + 1] = ("%s: %d"):format(G("HONOR", "Honor"), R.honor)
	end
	if R.skill then
		out[#out + 1] = ("%s +%d"):format(R.skill.name, R.skill.points)
	end
	if R.title then
		out[#out + 1] = ("%s %s"):format(G("REWARD_TITLE", "Title:"), R.title)
	end
	return out
end

-- the time left as the game writes it (SecondsToTime), the timer's line
local function TimeText(s)
	local fn = rawget(_G, "SecondsToTime")
	local ok, t = pcall(fn or error, s)
	return ("%s %s"):format(G("TIME_REMAINING", "Time Remaining:"), ok and Txt(t) or tostring(floor(s)))
end

-- (a timed quest's time left, counted down on the book's clock while its letter shows: Book.Clock)
local function StopTimer()
	P.ends = nil
	Book.Clock("questlog", nil)
end

local function TimerTick()
	local s = P.ends and P.ends - GetTime()
	if not s or s <= 0 then
		StopTimer()
		return
	end
	P.time:SetText(TimeText(s))
end
Page.TimerTick = TimerTick   -- (the tests)

local function StartTimer(left)
	P.ends = GetTime() + left
	Book.Clock("questlog", TimerTick)
end

-- (the user, 2026-10-20, the map's: "the VoiceOver Read Button is missing from the Quest Log") Voice Over's quest
-- reading, when it offers it (MelloUI_VoiceOver: ReadCan, Reading, ReadToggle)
local function VoiceOver()
	local ok, vo = pcall(MelloUI.GetModule, MelloUI, "VoiceOver")
	return ok and type(vo) == "table" and type(vo.ReadToggle) == "function" and vo or nil
end

-- Read's words: Stop while Spoken or Voice Over reads this quest
-- a button's words changed (Track / Untrack, Route / Routing, Read / Stop): fitted to its plate again
local function Label(b, text)
	b.text:SetText(Tr(text))
	Book.Fit(b.text, U(L.FOOT_W - 24))
end

local function ReadLabel(id)
	local SP, VO = rawget(MelloUI, "Spoken"), VoiceOver()
	local reading = (SP and SP.Playing("quest", id)) or (VO and VO.Reading and VO.Reading(id)) or false
	Label(P.read, reading and TEXT.stop or TEXT.read)
end

local extra = {}
function DrawLetter()
	if not P.built then
		return
	end
	local id = D.picked
	local e = id and EntryOf(id)
	StopTimer()
	P.letter:SetShown(e ~= nil)
	P.footHolder:SetShown(e ~= nil)
	P.info:SetShown(e ~= nil)
	P.infoPip:SetShown(false)
	if not e then
		P.nameR:SetText("")
		P.nameR:Hide()
		return
	end
	P.nameR:SetText(e.title)
	P.nameR:Show()
	Book.Fit(P.nameR, U(L.NAME_R[3] - L.NAME_R[1]))
	-- the line under the name: its pip, level, kind and zone; failed in red
	local QI = MelloUI.QuestInk
	local info = e.level and Tr(TEXT.level):format(e.level) or ""
	local kind = QI and QI.Tag and QI.Tag(id) or nil
	for _, part in ipairs({ kind or false, e.zone ~= "" and e.zone or false }) do
		if part then
			info = info ~= "" and (info .. "  -  " .. part) or part
		end
	end
	local det = QR().Details(id, C.details)
	if det.failed then
		info = info .. "  -  " .. G("FAILED", "Failed")
	end
	P.info:SetText(info)
	if det.failed then
		TierInk(P.info, 5)
	else
		Book.Ink(P.info, "faded")
	end
	local pip = Pip(id, e.level)
	if pip then
		local w = (Safe.Finite(P.info:GetStringWidth()) or 0) / U(1)
		local cx, cy = (L.INFO[1] + L.INFO[3]) / 2 - w / 2 - 14, (L.INFO[2] + L.INFO[4]) / 2
		Mark(P.infoPip, pip)
		Book.Rect(P.infoPip, cx - 8, cy - 8, cx + 8, cy + 8)
		P.infoPip:Show()
	end
	-- the story, signed
	local y = 4
	local story, summary = QR().Text(e.index)
	local A = Acts()
	if story and story ~= "" then
		P.story:SetText(story)
		y = y + Para(P.story, L.STORY[1], y, L.STORY[2]) + 8
		local giver, where, item = QR().Giver(id)
		if giver then
			local sign = item and giver or (where and ("%s, %s"):format(giver, where) or giver)
			P.sign:SetText("- " .. sign)
			P.sign:ClearAllPoints()
			P.sign:SetPoint("TOPRIGHT", P.sheet, "TOPLEFT", U(L.SIGN_R), -U(y))
			P.sign:SetWidth(U(L.SIGN_R - 40))
			P.sign:Show()
			y = y + TextH(P.sign) + 10
		else
			P.sign:Hide()
		end
		P.rule:Show()
		Book.Rect(P.rule, L.RULE[1], y + 4, L.RULE[2], y + 6, P.sheet)
		y = y + 14
	else
		P.story:Hide()
		P.sign:Hide()
		P.rule:Hide()
	end
	-- the task: its heading and Read; the next waypoint, each objective, a spell, required money, time, group size
	Heading(y, TEXT.task)
	local SP, VO = rawget(MelloUI, "Spoken"), VoiceOver()
	local spoken = SP and SP.Story("quest", id) or false
	local canRead = spoken or (VO and VO.ReadCan and VO.ReadCan(id)) or false
	P.read:SetShown(canRead and true or false)
	P.readPlate:SetShown(canRead and true or false)
	if canRead then
		local rect = { L.READ[1], y, L.READ[2], y + L.FOOT_H }
		Book.Rect(P.read, rect[1], rect[2], rect[3], rect[4], P.sheet)
		local m = L.PLATE_M
		Book.Rect(P.readPlate, rect[1] - m, rect[2] - m, rect[3] + m, rect[4] + m, P.sheet)
		Book.Over(P.read.lit, rect, P.sheet)
		Book.Over(P.read.down, rect, P.sheet)
		ReadLabel(id)
		P.read.tipTitle = Tr(TEXT.read)
		P.read.tipLine = Tr(spoken and TEXT.readSpokenTip or TEXT.readTip)
	end
	y = y + L.HEAD_H + 4
	local n = 0
	if det.waypoint then
		n = n + 1
		y = y + LayCheck(n, y, det.waypoint, false, nil, "text")
	end
	for _, o in ipairs(MelloUI.QuestObjectives.Lines(id)) do
		-- (the game's details leave a spell and a log objective out: QuestInfo_ShowObjectives; the spell its own line)
		if o[6] and o[5] ~= "spell" and o[5] ~= "log" then
			n = n + 1
			local have, need = Num(o[7]), Num(o[8])
			local text, count = o[6], nil
			if have and need and need > 0 then
				-- (its count at the right instead: "Kobold slain: 3/10" and "3/10 Kobold slain" alike)
				text = text:gsub(":%s*%d+%s*/%s*%d+%s*$", ""):gsub("^%s*%d+%s*/%s*%d+%s*", "")
				count = ("%d / %d"):format(have, need)
			end
			y = y + LayCheck(n, y, text, o[2], count, "text")
		end
	end
	if det.spell then
		n = n + 1
		y = y + LayCheck(n, y, ("%s %s"):format(G("LEARN_SPELL_OBJECTIVE", "Learn Spell:"), det.spell.name),
			det.spell.done, nil, "text", det.spell.icon)
	end
	if det.requiredMoney then
		n = n + 1
		local have = Num(GetMoney and GetMoney()) or 0
		local short = have < det.requiredMoney
		y = y + LayCheck(n, y, ("%s %s"):format(G("REQUIRED_MONEY", "Required Money:"),
			QR().Coins(det.requiredMoney) or ""), not short, nil, short and "short" or "text")
	end
	for i = n + 1, #P.checks do
		HideCheck(P.checks[i])
	end
	local lines = {}
	if det.timeLeft then
		lines[#lines + 1] = { P.time, TimeText(det.timeLeft) }
	else
		P.time:Hide()
	end
	if det.groupSize and det.groupSize > 1 then
		local fmt = G("QUEST_SUGGESTED_GROUP_NUM", "Suggested Players: [%d]")
		local ok, text = pcall(string.format, fmt, det.groupSize)
		lines[#lines + 1] = { P.group, ok and text or fmt }
	else
		P.group:Hide()
	end
	if n == 0 and not summary then
		summary = Txt(e.complete and Ask(rawget(_G, "GetQuestLogCompletionText"), e.index))
	end
	if summary then
		lines[#lines + 1] = { P.summary, summary }
	else
		P.summary:Hide()
	end
	for _, ln in ipairs(lines) do
		ln[1]:SetText(ln[2])
		y = y + Para(ln[1], L.CHECK_X, y, L.COUNT_R - L.CHECK_X) + 6
	end
	if det.timeLeft then
		StartTimer(det.timeLeft)
	end
	y = y + 12
	-- the payment
	local R = QR().Rewards(id, C.rewards)
	local slots = 0
	if R.any then
		Heading(y, #R.choice > 1 and TEXT.choose or TEXT.pay)
		y = y + L.HEAD_H
		slots, y = LaySlots(R.choice, slots, y)
		local got = {}
		for _, r in ipairs(R.reward) do
			got[#got + 1] = r
		end
		for i, c in ipairs(R.currencies) do
			got[#got + 1] = { name = c.name, icon = c.icon, count = c.count, currencyIndex = i, quality = c.quality }
		end
		for _, s in ipairs(R.spells) do
			got[#got + 1] = { name = s.name, icon = s.icon, spellID = s.id }
		end
		if #R.choice > 0 and #got > 0 then
			P.also:SetText(Tr(TEXT.also))
			y = y + Para(P.also, 0, y, L.COUNT_R) + 6
		else
			P.also:Hide()
		end
		slots, y = LaySlots(got, slots, y)
		local pay = PayLine(R)
		if pay ~= "" then
			P.pay:SetText(pay)
			y = y + Para(P.pay, 4, y + 2, L.COUNT_R - 4) + 8
		else
			P.pay:Hide()
		end
		ExtraLines(R, extra)
		for i = 1, 3 do
			local fs = P.extra[i]
			if extra[i] then
				fs:SetText(extra[i])
				y = y + Para(fs, 4, y, L.COUNT_R - 4) + 4
			else
				fs:Hide()
			end
		end
	else
		P.also:Hide()
		P.pay:Hide()
		for i = 1, 3 do
			P.extra[i]:Hide()
		end
	end
	if not R.any then
		local h = P.heads[TEXT.pay]
		local h2 = P.heads[TEXT.choose]
		if h then
			h:Hide()
		end
		if h2 then
			h2:Hide()
		end
	elseif #R.choice > 1 then
		local h = P.heads[TEXT.pay]
		if h then
			h:Hide()
		end
	else
		local h = P.heads[TEXT.choose]
		if h then
			h:Hide()
		end
	end
	for i = slots + 1, #P.slots do
		P.slots[i]:Hide()
		P.slots[i].reward = nil
	end
	P.sheet:SetHeight(U(y + 10))
	local view = (L.PAGE[4] - L.PAGE[2])
	P.range = max(0, y + 10 - view)
	if (Safe.Finite(P.scroll:GetVerticalScroll()) or 0) > U(P.range) then
		P.scroll:SetVerticalScroll(U(P.range))
	end
	-- the foot
	local F = P.foot
	Label(F.route, Followed(id) and TEXT.routing or TEXT.route)
	F.route:SetPicked(Followed(id))
	F.share:SetEnabled(A and A.Shareable and A.Shareable(id) or false)
	F.share.tipLine = Tr(F.share:IsEnabled() and TEXT.shareTip or TEXT.shareOff)
	Label(F.track, Watched(id) and TEXT.untrack or TEXT.track)
	F.abandon:SetEnabled(A and A.CanAbandon and A.CanAbandon(id) or false)
	F.route:SetEnabled(A ~= nil)
end

--------------------------------------------------------------------------------
-- the foot's acts and Read
--------------------------------------------------------------------------------

-- Show: MelloUI's map at the quest while it is on, else the game's (its window: out of a fight). Never in the Gamepad
-- UI: a map opened from MelloUI code there blocks the Gamepad UI's bindings (QuestActs.Open's rule)
function Page.ShowOnMap(id)
	local A = Acts()
	if Safe.GamepadUI() then
		MelloUI:Print(A and A.GAMEPAD or "")
		return
	end
	local map = MelloUI.GetModule and MelloUI:GetModule("Map")
	if map and map.isEnabled and map.ShowQuest then
		Book.Hide()
		local ok, shown = pcall(map.ShowQuest, map, id)
		if not ok then
			geterrorhandler()(shown)
		elseif not shown then
			MelloUI:Announce(Tr(TEXT.showNone), "info")
		end
		return
	end
	if InCombatLockdown() then
		MelloUI:Announce(Tr(TEXT.after), "info")
		return
	end
	Book.Hide()
	local open = rawget(_G, "QuestMapFrame_OpenToQuestDetails")
	if type(open) == "function" then
		pcall(open, id)
	end
end

local function FootClick(self)
	local id, A = D.picked, Acts()
	if not (id and A) then
		return
	end
	local key = self.key
	if key == "show" then
		Page.ShowOnMap(id)
		return
	elseif key == "route" then
		A.Follow(id)
	elseif key == "share" then
		if A.Shareable(id) then
			A.Share(id)
		end
	elseif key == "track" then
		Watch(id, not Watched(id))
	elseif key == "abandon" then
		A.Abandon(id)
		return
	end
	DrawLetter()
end

-- Read: Spoken's recording first (its own sound), else Voice Over's reading (its own sound and line); as the map's
function Page.ReadAloud()
	local id = D.picked
	if not id then
		return
	end
	local SP, VO = rawget(MelloUI, "Spoken"), VoiceOver()
	if not (SP and SP.Toggle("quest", id)) and VO then
		VO.ReadToggle(id)
	end
	ReadLabel(id)
end

--------------------------------------------------------------------------------
-- the search
--------------------------------------------------------------------------------

function Page.SearchNow(box)
	local text = (Txt(box:GetText()) or ""):match("^%s*(.-)%s*$")
	local want = text ~= "" and text or nil
	local V = View()
	if V then
		V.SearchNow(want)   -- (each view its own search: the Quest List's quests, Dungeon Info's dungeons)
		return
	end
	if want == D.search then
		return
	end
	D.search = want
	if list then
		list.Reset()
	end
	Flatten()
	Draw()
end

--------------------------------------------------------------------------------
-- the pad (BookPad.lua asks): A opens a letter, X tracks, Y follows
--------------------------------------------------------------------------------

function Page.PadFirst()
	return list and list.PadFirst() or nil
end

function Page.PadKeys(c)
	local d = c and c.data
	local V = RowView(d)
	if V then
		return V.PadKeys(c)
	end
	if c and c.qlPad then
		return Page.QL.PadKeys(c)   -- (the notice's own stops)
	end
	if c and c.viewPad and Page.Views[c.viewPad] then
		return Page.Views[c.viewPad].PadKeys(c)   -- (a view's own stops on its right page)
	end
	if d and d.kind == "quest" then
		local id = d.id
		return { A = G("QUEST_DETAILS", "Quest Details"),
			X = { Tr(Watched(id) and TEXT.untrack or TEXT.track), function()
				Watch(id, not Watched(id))
			end },
			Y = { Tr(Followed(id) and TEXT.unfollow or TEXT.follow), function()
				local A = Acts()
				if A then
					A.Follow(id)
				end
			end } }
	end
	if c and c.reward then
		return { A = false }
	end
	if P.search and c == P.search then
		local keys = { A = G("SEARCH", "Search") }
		if (Txt(c:GetText()) or "") ~= "" then
			keys.X = { G("NARRATION_OBJECT_CLEAR_BUTTON", "Clear"), function()
				c:SetText("")
				c:ClearFocus()
				Page.SearchNow(c)
			end }
		end
		return keys
	end
	return list and list.PadKeys(c) or nil
end

function Page.PadPress(c)
	return P.optionsTray ~= nil and P.optionsTray.PadPress(c)
end

function Page.PadStep()
	return P.optionsTray and P.optionsTray.PadStep() or nil
end

function Page.PadFocus(c)
	if P.optionsTray then
		P.optionsTray.PadFocus(c)
	end
end

--------------------------------------------------------------------------------
-- the window's views (its ribbons): "log" the quest log, "list" MelloUI's Quest List (BookQuestList.lua), "dungeon"
-- Dungeon Info (BookDungeonInfo.lua), each shown while its feature is on; the lit ribbon, the left page's name, each
-- view's own search and the cog's rows
--------------------------------------------------------------------------------

-- a view there now (the log always)
local function Available(key)
	if key == "log" then
		return true
	end
	local V = Page.Views[key]
	return V ~= nil and V.Available() or false
end
Page.Available = Available

-- the views there now, in the ribbons' order (reused)
local shownViews = {}
local function ShownViews()
	wipe(shownViews)
	for _, key in ipairs(Page.ORDER) do
		if Available(key) then
			shownViews[#shownViews + 1] = key
		end
	end
	return shownViews
end
Page.ShownViews = ShownViews

-- each ribbon its view, top down without gaps (a feature switched off leaves no hole): its icon, its name, its tooltip
local RIBBON = {
	log = { "Interface\\Icons\\INV_Misc_Book_09" },
	list = { "Interface\\Icons\\INV_Misc_Note_01", "list", "listTip" },
	dungeon = { "Interface\\LFGFrame\\LFGIcon-Dungeon", "dungeon", "dungeonTip" },
}
local function DrawRibbons()
	local keys = ShownViews()
	local one = #keys < 2   -- (the log alone: its ribbon still shown, as before)
	for i, r in ipairs(P.ribbons) do
		local key = keys[i]
		local shown = key ~= nil and (i == 1 or not one)
		r:SetShown(shown)
		r.art:SetShown(shown)
		if shown then
			if r.view ~= key then
				r.view = key
				local rb = RIBBON[key]
				r.icon:SetTexture(rb[1])
				local name = key == "log" and G("QUEST_LOG", "Quest Log") or Tr(TEXT[rb[2]])
				r.label:SetText(name)
				Book.Fit(r.label, U(r.nameW))
				Book.Tip(r, name, rb[3] and Tr(TEXT[rb[3]]) or nil)
			end
			local on = key == D.view
			r.rest:SetShown(not on)
			r.lit:SetShown(on)
			Book.Light(r.label, on and "lit" or "plate")
		end
	end
end

local function ShowView()
	local V = View()
	P.nameL:SetText(V and V.Name() or G("QUEST_LOG", "Quest Log"))
	Book.Fit(P.nameL, U(L.NAME_L[3] - L.NAME_L[1]))
	P.count:SetShown(V == nil)
	if V then
		StopTimer()
		P.letter:Hide()
		P.footHolder:Hide()
		P.none:Hide()
	end
	for key, other in pairs(Page.Views) do
		other.Show(key == D.view)
	end
	if P.optionsTray then
		P.optionsTray.cog:SetShown(V == nil or V.OptionsTitle() ~= nil)   -- (a view with no options: no cog)
	end
	DrawRibbons()
end

function Page.SetView(view, quiet)
	if not Available(view) then
		view = "log"
	end
	local was = D.view
	local changed = was ~= view
	D.view = view
	if not P.built then
		return
	end
	if changed and not quiet then
		Book.TurnView(Page, was, view, Page.ORDER)   -- (the leaf turns: BookTurn.lua)
	end
	local V = View()
	if P.search then
		P.search:SetText((V and V.search or (not V and D.search)) or "")
		P.search:ClearFocus()
	end
	if P.optionsTray then
		P.optionsTray.frame:Hide()
		P.optionsTray.cog.tipTitle = V and V.OptionsTitle() or Tr(TEXT.objectives)
	end
	if changed and list then
		list.Reset()
	end
	ShowView()
	Update()
end

local function Ribbon_OnClick(self)
	Page.SetView(self.view)
end

-- LB / RB: the ribbons there, top down, while there is more than the log's
local shoulders
function Page.PadShoulders()
	if not P.built or #ShownViews() < 2 then
		return nil
	end
	if not shoulders then
		shoulders = { vertical = true, skip = {}, focus = Page.PadFirst }
		function shoulders.step(step)
			local keys = ShownViews()
			local at = 1
			for i, key in ipairs(keys) do
				if key == D.view then
					at = i
				end
			end
			local to = keys[at + (step > 0 and 1 or -1)]
			if not to then
				return false
			end
			Page.SetView(to)
			return true
		end
	end
	wipe(shoulders.skip)
	for _, r in ipairs(P.ribbons) do
		shoulders.skip[r] = true
	end
	local keys = ShownViews()
	shoulders.first, shoulders.last = P.ribbons[1], P.ribbons[#keys]
	return shoulders
end

--------------------------------------------------------------------------------
-- the page made (its first show)
--------------------------------------------------------------------------------

local function Name(holder, rect)
	local fs = Book.Text(holder, "Fancy24Font", "engraved")
	Book.Rect(fs, rect[1], rect[2], rect[3], rect[4])
	fs:SetJustifyH("CENTER")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

local function Scroll_OnWheel(self, delta)
	local cur = Safe.Finite(self:GetVerticalScroll()) or 0
	local to = max(0, min(U(P.range or 0), cur - delta * U(L.WHEEL)))
	self:SetVerticalScroll(to)
end

local FOOT = { "show", "route", "share", "track", "abandon" }
local FOOT_TIP = { show = "showTip", route = "routeTip", share = "shareTip", track = "trackTip", abandon = "abandonTip" }

local function MakeFoot(holder)
	local foot = CreateFrame("Frame", nil, holder)
	foot:SetAllPoints(holder)
	foot:SetFrameLevel(holder:GetFrameLevel() + 6)
	P.footHolder = foot
	for i, key in ipairs(FOOT) do
		local x = L.FOOT_X + (i - 1) * (L.FOOT_W + L.FOOT_GAP)
		local rect = { x, L.FOOT_Y, x + L.FOOT_W, L.FOOT_Y + L.FOOT_H }
		Plate(foot, rect)
		local b = Book.Button(foot, rect, TEXT[key], FootClick, Tr(TEXT[key]), Tr(TEXT[FOOT_TIP[key]]))
		b.key = key
		P.foot[key] = b
	end
end

local function MakeLetter(holder)
	local p = L.PAGE
	local scroll = CreateFrame("ScrollFrame", nil, holder)
	Book.Rect(scroll, p[1], p[2], p[3], p[4])
	scroll:SetFrameLevel(holder:GetFrameLevel() + 4)
	scroll:EnableMouseWheel(true)
	Perf.SetScript(scroll, "OnMouseWheel", Scroll_OnWheel)
	local sheet = CreateFrame("Frame", nil, scroll)
	sheet:SetSize(U(p[3] - p[1]), U(p[4] - p[2]))
	scroll:SetScrollChild(sheet)
	P.scroll, P.sheet, P.letter = scroll, sheet, scroll
	P.heads = {}
	P.story = Italic(L.STORY_SIZE, "text")
	P.sign = Italic(L.SIGN_SIZE, "faded", "RIGHT")
	local QI = MelloUI.QuestInk
	local ink = QI and QI.INK and QI.INK.faded
	P.rule = Texture(sheet, "ARTWORK", 1)
	if ink then
		P.rule:SetColorTexture(ink[1], ink[2], ink[3], 0.45)
	end
	P.time = SheetText("GameFontHighlightSmall", "ink")
	P.group = SheetText("GameFontHighlightSmall", "ink")
	P.summary = SheetText("GameFontHighlightSmall", "ink")
	for _, fs in ipairs({ P.time, P.group, P.summary }) do
		Book.Ink(fs, "faded")
	end
	P.also = SheetText("GameFontHighlightSmall", "ink")
	Book.Ink(P.also, "faded")
	P.pay = SheetText("GameFontHighlight", "ink")
	P.pay:SetWordWrap(false)
	P.extra = {}
	for i = 1, 3 do
		P.extra[i] = SheetText("GameFontHighlightSmall", "ink")
	end
	-- Read: a plate of its own beside "The task", scrolled with it
	local rect = { L.READ[1], 0, L.READ[2], L.FOOT_H }
	P.readPlate = Plate(sheet, rect, sheet)
	P.read = Book.Button(sheet, rect, TEXT.read, Page.ReadAloud, nil, nil, sheet)
	P.read:SetFrameLevel(sheet:GetFrameLevel() + 2)
end

-- the pieces the other views share (BookQuestList.lua, BookDungeonInfo.lua: the same spread, their right pages laid as
-- the letter is)
Page.Kit = { Texture = Texture, Mark = Mark, TierInk = TierInk, SheetText = SheetText, Para = Para, Heading = Heading,
	TextH = TextH, Plate = Plate, Clicked = Clicked, Spells = Spells, TIER_PIP = TIER_PIP, QualityInk = QualityInk }

function Page.Build(holder)
	P.holder = holder
	P.title = Book.Text(holder, "GameFontNormalLarge", "title")
	Book.Rect(P.title, L.TITLE[1], L.TITLE[2], L.TITLE[3], L.TITLE[4])
	P.title:SetJustifyH("CENTER")
	P.title:SetJustifyV("MIDDLE")
	P.title:SetText(G("QUEST_LOG", "Quest Log"))
	Book.Fit(P.title, U(L.TITLE[3] - L.TITLE[1]))
	P.nameL = Name(holder, L.NAME_L)
	P.nameL:SetText(G("QUEST_LOG", "Quest Log"))
	Book.Fit(P.nameL, U(L.NAME_L[3] - L.NAME_L[1]))
	P.nameR = Name(holder, L.NAME_R)
	P.count = Book.Text(holder, "GameFontHighlightSmall", "ink")
	Book.Rect(P.count, L.COUNT[1], L.COUNT[2], L.COUNT[3], L.COUNT[4])
	P.count:SetJustifyH("LEFT")
	P.count:SetJustifyV("MIDDLE")
	P.info = Book.Text(holder, "GameFontHighlightSmall", "ink")
	Book.Rect(P.info, L.INFO[1], L.INFO[2], L.INFO[3], L.INFO[4])
	P.info:SetJustifyH("CENTER")
	P.info:SetJustifyV("MIDDLE")
	P.info:SetWordWrap(false)
	P.infoPip = Texture(holder, "ARTWORK", 2)
	-- the ribbons: the Quest Log, the Quest List, Dungeon Info (each shown while its feature is on, top down: DrawRibbons
	-- gives each its view)
	local S = Spells()
	if S then
		for i = 1, #Page.ORDER do
			local r = S.Ribbon(holder, i)
			r.nameW = S.L.RIB_NAME[3]
			Perf.SetScript(r, "OnClick", Ribbon_OnClick)
			P.ribbons[i] = r
		end
	end
	if S and S.Tray then
		P.optionsTray = S.Tray(holder, { cog = L.COG, at = TrayAt, tip = Tr(TEXT.objectives), rows = function()
			local V = View()
			if V then
				return V.OptionRows()
			end
			return OptionRows()
		end })
	end
	list = Book.Tree.New({ data = C.rows, box = L.LIST, wheel = 1, Selected = function()
		local V = View()
		if V then
			return V.Selected()
		end
		return D.picked
	end, Pick = Pick, Fold = Fold, Extras = Extras, DrawExtras = DrawExtras, Tip = Row_Enter, Leave = Row_Leave })
	list.Build(holder)
	P.list = list
	P.none = Book.Text(holder, "GameFontHighlight", "ink")
	Book.Ink(P.none, "faded")
	Book.Rect(P.none, L.LIST.x, L.LIST.y + 40, L.LIST.x + L.LIST.w, L.LIST.y + 80)
	P.none:SetJustifyH("CENTER")
	MakeLetter(holder)
	MakeFoot(holder)
	P.search = Book.SearchBox(holder, L.SEARCH, G("SEARCH", "Search"), Page.SearchNow)
	for _, key in ipairs(Page.ORDER) do
		local V = Page.Views[key]
		if V then
			V.Build(holder)   -- (each view's own parts: the Quest List's group plate and notice, Dungeon Info's pages)
		end
	end
	P.built = true
	if not Available(D.view) then
		D.view = "log"
	end
	ShowView()
	Update()
end

--------------------------------------------------------------------------------
-- the page's life: read on its show and on the game's events while it shows
--------------------------------------------------------------------------------

Page.EVENTS = { "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "QUEST_WATCH_LIST_CHANGED", "SUPER_TRACKING_CHANGED",
	"GROUP_ROSTER_UPDATE", "PARTY_MEMBER_ENABLE", "PARTY_MEMBER_DISABLE", "PLAYER_MONEY", "GET_ITEM_INFO_RECEIVED",
	"QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA", "PLAYER_LEVEL_UP" }
-- (the Quest List's alone: a quest handed in, the zone its Current zone shows, the level its quests open at)
local LIST_ONLY = { QUEST_TURNED_IN = true, ZONE_CHANGED_NEW_AREA = true, PLAYER_LEVEL_UP = true }

function Page.Wants(event, unit)
	local V = View()
	if V and V.Wants then
		return V.Wants(event, unit)   -- (a view of its own: what it reads again)
	end
	local listView = D.view == "list"
	if event == "UNIT_QUEST_LOG_CHANGED" and unit ~= "player" then
		return listView and "list" or nil   -- (a group member's log: the Quest List's party marks)
	end
	if LIST_ONLY[event] then
		return listView and "list" or nil
	end
	if event == "GET_ITEM_INFO_RECEIVED" then
		return not listView and "letter" or nil
	end
	if listView and (event == "PLAYER_MONEY" or event == "QUEST_WATCH_LIST_CHANGED") then
		return nil   -- (the log's alone: required money, the tracked ticks)
	end
	return "list"
end

function Page.Refresh(what)
	if what == "all" or what.list then
		Update()
		return
	end
	if what.letter then
		DrawLetter()
	end
end

function Page.OnShow()
	local V = View()
	local search = V and V.search or (not V and D.search) or nil   -- (each view its own)
	if P.search and search then
		P.search:SetText(search)
	end
	Page.Refresh("all")
end

function Page.OnHide()
	StopTimer()
	if P.optionsTray then
		P.optionsTray.frame:Hide()
	end
	if P.search then
		P.search:ClearFocus()
	end
end

-- the Quest Log key and button do nothing while the game's rules shut the log (the world map, or the button)
function Page.KeyDead()
	local rules = rawget(_G, "C_GameRules")
	local E = rawget(_G, "Enum")
	local R = E and E.GameRule
	if not (rules and rules.IsGameRuleActive and R) then
		return false
	end
	for _, rule in ipairs({ R.WorldMapDisabled or false, R.QuestLogMicrobuttonDisabled or false }) do
		if rule then
			local ok, off = pcall(rules.IsGameRuleActive, rule)
			if ok and off == true then
				return true
			end
		end
	end
	return false
end

-- (a quest opened from MelloUI's Quest Tracker: MelloUI.QuestActs.Open) the book on its Quest Log, the quest's letter;
-- false while the book does not stand in (MelloUI's map or the game's opens it then) or the quest is not in the log
function Book.OpenQuest(id)
	id = Num(id)
	if not (id and Book.standing and Book.Active()) or Page.KeyDead() then
		return false
	end
	-- (a quest not in the log: the map's or the game's, which can show a quest that is not taken)
	if Safe.GamepadUI() or not Num(Ask(QL("GetLogIndexForQuestID"), id)) then
		return false
	end
	local f = Book.frame
	if not (f and f:IsShown() and Book.page == Page) then
		Book.Show("questlog")
	end
	if not (Book.frame and Book.frame:IsShown()) then
		return false
	end
	return Page.ToLetter(id, true)
end

-- a quest of the log's letter shown, the book open on the Quest Log: its own view, the search cleared, its zone unfolded
-- (Book.OpenQuest; the Quest List's Open)
function Page.ToLetter(id, quiet)
	if D.view ~= "log" then
		Page.SetView("log", quiet)   -- (a quest of the log: the Quest Log's own view)
	end
	if D.search and P.search then
		P.search:SetText("")
		D.search = nil
		Update()
	end
	local e = EntryOf(id)
	if e and D.folds[e.zone] then
		D.folds[e.zone] = nil
		Update()
	end
	return Page.Select(id, true)
end
