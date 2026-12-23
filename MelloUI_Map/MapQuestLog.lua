--------------------------------------------------------------------------------
-- MelloUI Map - the quest log (docs/plans/seamless-map.md; the user, 2026-10-20:
-- "build the quest log into the map's side panel (the quests in your log, their
-- details, track, abandon, share), then point L at it", and of the sketch's
-- pick, BuildData/output/map_questlog_sketch A: "A, but make sure that when
-- somebody clicks on it, it has a smooth animation like the rest of the UI")
--
-- A column on the map's right: the quests in your log
-- under their zones, a quest's page in the same column. The list and a quest's
-- page are two pages of one W.Pager (the configurator's pages: the new one
-- fades and slides in, a quest's from the right, the list back from the left);
-- the list and the page scroll with the one smooth scroll.
--
-- (2.1.0; the user's pick B of Workspace/BuildData/output/map_window_sketch,
-- 2026-11-02: "fit the map but still have the Quest Log visible, and the Map
-- Layers Config and the Dungeon Info as tabs"; docs/plans/map-window-rail.md)
-- The column stands BESIDE the map now, never over it: the map, a rail of the
-- map's own round buttons (the log's list, the layers' gear, Dungeon Info's
-- door: the open page's lit), the column. The window grows by the column as
-- it comes out and narrows again as it folds (the lit button again, or the
-- column's fold), the map staying where it stands; the column trails in from
-- the rail as a drawer's content does. Reduce Motion lands each at once.
--
-- The quests' actions are the Quest Tracker's own (MelloUI.QuestActs: follow,
-- share, abandon with MelloUI's question, watch); the rows' gem, fonts and
-- marks the Quest List's and the tracker's. The game's quest log is only read
-- (and its selection set for the moment the game's own share and abandon need
-- it, as the tracker does): no Blizzard frame touched.
--
-- Built the first time the map opens; nothing runs while the map is closed
-- (the log's events are listened to only while it shows, a change laid once on
-- the next frame).
--
--   Log.Init(win)          the column on the map's window (Map.lua's Build)
--   Log.Shown() / Log.Hidden()   the window's show and hide
--   Log.Tick()             the window's beat: a change of the log laid once
--   Log.SetOut(out, instant)     out beside the rail (true) or folded back in
--   Log.IsOut()
--   Log.Select(questID)    a quest's page (from the list, the tracker, L)
--   Log.Back()             back to the list
--   Log.ShowQuest(questID) the map glides to where the quest is done (its
--                          open objectives, its turn-in once it is done), marks
--                          laid there
--   Log.Tab(key)           (M4) the column's tab: "quests" (the log) or "list" (the Quest
--                          List's own page, mounted here: QL.Panel:Mount; its Current
--                          zone the zone under the map's view, QL.ViewMap), slid in
--                          as the configurator's tabs (Anim:CrossFade)
--   Log.ViewChanged()      the map's view moved: the Quest List again when its zone did
--   Log.Unmount()          the map off: the Quest List's page back to the game's column
--   Log.Layers(spec)       (2.1.0) the layers' page (the gear's): spec = { switches, groups, on(key),
--                          set(key, on) } (Map.lua's SWITCHES, each with its group and icon); laid the first
--                          time it shows
--   Log.LayersChanged()    a layer switched elsewhere: the page's switches again
--   Log.Mode(mode)         (1.2.0) what the column holds: "log" (the quests: the tabs above), "layers"
--                          (2.1.0) or "dungeonInfo" (Dungeon Info's own page, MelloUI_DungeonInfo:
--                          J.Panel:Mount into it, as the Quest List's is)
--                          (2.1.117) or "guild" (your guild's members, MapGuild.lua's Guild.Page: the user,
--                          2026-12-08: "add a 'Guild' icon in the map sidebar", "guild display opens to the right and
--                          lists all players by last-online with currently online at the top")
--   Log.IsOn(mode)         the column out on that mode
--   Log.IsDungeonInfo()        the column out on Dungeon Info
--   Log.Share()            (2.1.0) the column's share out now, 0..1 (Map.lua's window width follows it)
--   S.showID               the quest whose places Show laid (the objectives layer leaves it to them)
--   Log.State()            the tests' and the dump's look in
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Map (QuestLog)")
local Safe = MelloUI.Safe
local Plain, Finite, Secret = Safe.Value, Safe.Finite, Safe.IsSecret
local W, Anim = MelloUI.Widgets, MelloUI.Anim
local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local pcall, type, ipairs, wipe = pcall, type, ipairs, wipe

local Log = {}
ns.QuestLog = Log

local T = {
	W = 340,                    -- the column's width (the sketch's 330 and its edge)
	OPEN = 0.28, CLOSE = 0.18,  -- the column out and back in (the whisper window's drawer)
	LAG = 0.35,                 -- the share of its width the column trails behind the rail
	RAIL = 46,                  -- (2.1.0) the rail between the map and the column
	GAP = 6,                    -- the room between the map, the rail and the column
	RAIL_TOP = 10, RAIL_STEP = 42,   -- the rail's buttons from its top, one under the other
	LAYER_ROW = 32, LAYER_ICON = 20, -- (2.1.0) the layers' page: a switch's row, its icon
	LAYER_DIM = 0.42,           -- (2.1.52) a row whose marks need Questie, without it
	HINT_LINE = 22, HINT_BUTTON = 22, HINT_GAP = 12,   -- the line under those rows, its button, the room after it
	HEAD = 36,                  -- the column's title row
	PAD = 10,                   -- room inside the column
	BAR = 3,                    -- the thin scroll bar, and its gap
	SLIDE = 12,                 -- the page switch's slide (the configurator's)
	MARK = 18,                  -- a quest's mark (track_todo / track_handin)
	CHECK = 16,                 -- its tracked box
	PARTY = 13,                 -- (2.1.54) the party mark beside it: someone in your group has the quest
	TITLE_X = 35,               -- a quest's title and lines from the row's left (the mark, the gem, their gaps)
	ROW_TOP = 7, ROW_GAP = 3, ROW_BOTTOM = 8,
	ZONE = 28,                  -- a zone's heading
	ALL = 24,                   -- (2.1.64, #34) the "All quests" line over the zones
	FOLD = 22,                  -- the fold button, the back button
	OPENER = 30,                -- the rail's buttons
	BUTTON = 34,                -- the page's round buttons
	BUTTON_ROW = 54,            -- with their labels
	REWARD = 28,                -- a reward's row (its icon 24)
	BAR_H = 3,                  -- an objective's progress bar
	LINE_ALPHA = 0.85,          -- a quest's objective line, a step under its title
	PLACES = 40,                -- Show: the marks laid at most
	MIN_BOX = 12,               -- Show: the least world units fitted (one spot: not the closest zoom)
	MARK_SIZE = 16,
	ORDER = 25,                 -- Show's marks: over the givers (20), under Route (30)
	KIND_ICON = { "kill", "pin_collect", "pin_collect", "obj_explore" },   -- QO's kinds: creature, object, item, area
	ICONS = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\",
}
Log.T = T

local TEXT = {
	title = "Quests",
	tabList = "Quest List",
	filter = "Map layers",
	filterTip = "Choose what the map shows.",
	empty = "Your quest log is empty.",
	back = "All quests",
	level = "Level %d",
	sep = "  \194\183  ",
	objectives = "Objectives",
	story = "The story",
	rewards = "Rewards",
	choose = "Choose one:",
	xp = "%d XP",
	handIn = "Ready to hand in",
	handInTo = "Ready to hand in: %s",
	show = "Show", route = "Route", routing = "Routing", share = "Share", tracked = "Tracked", track = "Track",
	abandon = "Abandon",
	read = "Read", stop = "Stop",
	readTip = "Read the quest aloud: its description in the quest giver's voice, then the recorded objectives when the voice pack has them (Voice Over). Again: stop.",
	readSpokenTip = "Play Spoken's recording of this quest. Again: stop.",   -- (2.1.96: Core/Spoken.lua)
	showTip = "The map goes to where this quest is done (its turn-in once it is ready).",
	showNone = "This quest has no place on the map.",   -- (2.1.65: a crafting writ, done wherever you craft)
	routeTip = "Follow this quest: Route shows the way to it. Click again to let it go.",
	shareTip = "Share this quest with your group.",
	shareOff = "Only a quest that can be shared, while you are in a group.",
	trackTip = "Show this quest in the Quest Tracker, or take it off.",
	abandonTip = "Abandon this quest (you are asked first).",
	fold = "Hide the quest log",
	opener = "Quest log",
	openerTip = "Your quests beside the map (L).",
	dungeonInfo = "Dungeon Info",
	dungeonInfoTip = "Dungeons and raids beside the map: their bosses, what they drop, their quests.",
	rowTip = "Click: its page   Shift-click: link it in the chat",
	trackBox = "Tracked in the Quest Tracker: click to take it off, or to show it there",
	collapse = "Click: fold or unfold this zone",
	-- (2.1.64, #34) the tracked boxes of a zone and of the whole log
	allQuests = "All quests",
	trackZone = "All quests of this zone in the Quest Tracker: click to show them all there, or to take them all off",
	trackAll = "All your quests in the Quest Tracker: click to show them all there, or to take them all off",
	needsQuestie = "Quests on the map come from Questie.",   -- (2.1.52, stage 2: the layers' page without Questie)
	-- (2.1.53) the layers' page's HandyNotes group without its plugin, and with MelloUI's look of it off
	needsTown = "These places come from the addon HandyNotes: NPCs (Forever).",
	townOff = "HandyNotes: NPCs (Forever) shows its own icons: MelloUI's look of it is off.",
	needsGuild = "Guild members come from the addon GuildMap or OneForAll.",   -- (2.1.117)
	noOwners = "No other addon has pins on the map now.",   -- (2.1.117: the other addons' pins' gear, empty)
	guild = "Guild",   -- (2.1.117: the rail's Guild button, its page's title)
	guildTip = "Your guild's members, online first, then by when they were last on. Click a name: the map goes to them.",
	planner = "Route Planner",   -- (2.1.128: the rail's button and its page's title, MapRouting.lua)
	routingTip = "Where you are going, your stops, your tracked quests in order, your group's destinations and the places you went lately.",
	addons = "Addons",
}

-- the state: one table (the file's locals stay few)
local S = {
	built = false, out = false, shown = false, dirty = false,
	mode = "log",     -- (1.2.0) the column's: the quests ("log"), the layers ("layers") or Dungeon Info ("dungeonInfo")
	e = 0,            -- (2.1.0) the column's share out now (0 folded, 1 out)
	fold = {},        -- its move (Anim:Drive's job: from, to, moving)
	entries = {}, n = 0, quests = 0,
	heads = {}, rows = {}, objs = {}, rewards = {}, layerHeads = {},
	collapsed = {},   -- [zone name] = true while folded (this session)
	selected = nil,   -- the quest whose page shows (or showed last: its row marked)
	listOffset = 0,   -- the list's scroll while a page shows (back to it)
	places = {}, moneyParts = {},
}

local function Acts()
	local A = rawget(MelloUI, "QuestActs")
	return type(A) == "table" and A or nil
end

-- fn(...) guarded: its first result, or nil when fn is missing, raised or answered a secret
local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, v = pcall(fn, ...)
	if ok and not Secret(v) then
		return v
	end
	return nil
end

-- (the user, 2026-10-20: "the VoiceOver Read Button is missing from the Quest Log") Voice Over's quest reading, when
-- it offers it (MelloUI_VoiceOver: ReadCan, Reading, ReadToggle -- its own button's on the game's quest log)
local function VoiceOver()
	local ok, vo = pcall(MelloUI.GetModule, MelloUI, "VoiceOver")
	return ok and type(vo) == "table" and type(vo.ReadToggle) == "function" and vo or nil
end

-- (2.1.96; the user picked "Spoken first") the quest read: Spoken's recording where it has one (Core/Spoken.lua),
-- else Voice Over's reading
local function SpokenStory(id)
	local SP = rawget(MelloUI, "Spoken")
	return SP and SP.Story("quest", id) or false
end

local function Reading(id)
	local SP, VO = rawget(MelloUI, "Spoken"), VoiceOver()
	return (SP and SP.Playing("quest", id)) or (VO and VO.Reading(id)) or false
end

local function Watched(id)
	local A = Acts()
	return A and A.Watched and A.Watched(id) or false
end

-- the thin bar follows the pager's scroll, its range worked out from the page's height (the scroll frame's own range
-- follows the child's size a frame later); dragged, the scroll follows it
local function BarSync(bar, pager)
	if not bar then
		return
	end
	local view = Finite(pager.scroll:GetHeight()) or 1
	local range = max(0, (Finite(pager.canvas:GetHeight()) or 0) - view)
	if range <= 0.5 then
		bar:Hide()
		return
	end
	bar.laying = true
	bar:SetMinMaxValues(0, range)
	bar:SetValue(min(range, Finite(pager.scroll:GetVerticalScroll()) or 0))
	bar.laying = false
	bar.thumb:SetHeight(max(16, (Finite(bar:GetHeight()) or view) * view / (view + range)))
	bar:Show()
end
local function SyncBar()
	BarSync(S.bar, S.pager)
end
-- (2.1.53) the layers' page's own scroll and bar (the town kinds make it longer than the column)
local function SyncLayersBar()
	BarSync(S.layersBar, S.layersPager)
end

-- a page's height: the pager's canvas follows it (the page on show), the bar too
local function PageHeight(page, h)
	S.pager:SetPageHeight(page, h)
	SyncBar()
end

--------------------------------------------------------------------------------
-- The log read: zone headings and their quests, in the game's order (a hidden
-- quest left out); the entries' tables reused
--------------------------------------------------------------------------------

-- (2.1.116) the log as MelloUI's one reader reads it (Core/QuestLogRead.lua: the book's Quest Log reads it so too)
local function Read()
	S.n, S.quests = 0, 0
	local QR = MelloUI.QuestLogRead
	if QR then
		S.n, S.quests = QR.Read(S.entries)
	end
end

local function EntryOf(id)
	for i = 1, S.n do
		local e = S.entries[i]
		if not e.header and e.id == id then
			return e
		end
	end
	return nil
end

-- a quest's log text: its story and its objectives' summary (the game's own words); who takes it back, and where
local function LogText(index)
	return MelloUI.QuestLogRead.Text(index)
end

local function TurnIn(id)
	return MelloUI.QuestLogRead.TurnIn(id)
end

-- a quest's line under its title: what is still to do, or where it goes back
local lineParts = {}
local function QuestLine(e)
	if e.complete then
		local name, _, _, _, zone = TurnIn(e.id)
		if name then
			return W.Tr(TEXT.handInTo):format(zone and (name .. ", " .. zone) or name)
		end
		return W.Tr(TEXT.handIn)
	end
	wipe(lineParts)
	local lines = MelloUI.QuestObjectives.Lines(e.id)
	for _, o in ipairs(lines) do
		if not o[2] then
			lineParts[#lineParts + 1] = o[6]
		end
	end
	if #lineParts > 0 then
		return table.concat(lineParts, "\n")
	end
	local _, summary = LogText(e.index)
	return summary or ""
end

--------------------------------------------------------------------------------
-- The list: a zone's heading (its name, its count, fold) and the quests' rows
-- (the mark, the difficulty gem, "[level] title", the tracked box, the line)
--------------------------------------------------------------------------------

local HeadClick = Perf.Shared("OnClick on the map's quest log headings", function(self)
	local zone = self.zone
	if zone then
		S.collapsed[zone] = not S.collapsed[zone] or nil
		MelloUI:PlayUISound("click")
		Log.Lay()
	end
end, "script")

local HeadEnter = Perf.Shared("OnEnter on the map's quest log headings", function(self)
	W.ShowTooltip(self, self.zone or "", TEXT.collapse)
end, "script")

-- a heading's look on `h` (a zone's; 2.1.0: the layers' page's groups too): its name in gold over the hairline
local function HeadLook(h)
	h:SetHeight(T.ZONE)
	h.label = W.Text(h, "GameFontNormal", nil, "selectedTrim")
	h.label:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 2, 7)
	h.label:SetWordWrap(false)
	h.line = W.Solid(h, "ARTWORK", "selectedTrim", 0.6)
	h.line:SetHeight(1)
	h.line:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 2)
	h.line:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 2)
	return h
end

-- (2.1.64, #34) Tracked boxes for many quests at once: a zone's (on its heading) and the whole log's (the "All
-- quests" line). Full: every one of them in the Quest Tracker; half strong: some; empty: none. A click puts them all
-- there, or takes them all off when every one is there already. The game's watch list may hold fewer than asked:
-- the boxes then show what it took
local Track = { zones = {}, all = {}, SOME = 0.45 }

-- "all", "some" or "none" of `ids` tracked
function Track.State(ids)
	local on = 0
	for _, id in ipairs(ids) do
		if Watched(id) then
			on = on + 1
		end
	end
	return (#ids > 0 and on == #ids) and "all" or (on > 0 and "some" or "none")
end

function Track.Paint(box, ids)
	local state = Track.State(ids)
	W.Icon(box.tex, state == "none" and "ctl_check_off" or "ctl_check_on")
	box.tex:SetAlpha(state == "some" and Track.SOME or 1)
end

-- every one of `ids` in the tracker, or every one taken off when all are there
function Track.Many(ids)
	local A = Acts()
	if not (A and A.Watch) or #ids == 0 then
		return
	end
	local on = Track.State(ids) ~= "all"
	for _, id in ipairs(ids) do
		if Watched(id) ~= on then
			A.Watch(id, on)
		end
	end
	MelloUI:PlayUISound(on and "check_on" or "check_off")
	Log.Lay()
end

Track.ZoneClick = Perf.Shared("OnClick on the map's quest log zone boxes", function(self)
	local zone = self:GetParent().zone
	Track.Many(zone and Track.zones[zone] or {})
end, "script")

Track.ZoneEnter = Perf.Shared("OnEnter on the map's quest log zone boxes", function(self)
	W.ShowTooltip(self, self:GetParent().zone or "", TEXT.trackZone)
end, "script")

Track.AllClick = Perf.Shared("OnClick on the map's quest log All box", function()
	Track.Many(Track.all)
end, "script")

Track.AllEnter = Perf.Shared("OnEnter on the map's quest log All box", function(self)
	W.ShowTooltip(self, TEXT.allQuests, TEXT.trackAll)
end, "script")

-- a tracked box as the quests' (CHECK), on `parent`
function Track.Box(parent, click, enter)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(T.CHECK, T.CHECK)
	b.tex = b:CreateTexture(nil, "ARTWORK")
	b.tex:SetAllPoints()
	Perf.SetScript(b, "OnClick", click)
	Perf.SetScript(b, "OnEnter", enter)
	Perf.SetScript(b, "OnLeave", W.TipLeave)
	return b
end

local function Head(i)
	local h = S.heads[i]
	if h then
		return h
	end
	h = HeadLook(CreateFrame("Button", nil, S.list))
	h.count = W.Text(h, "GameFontNormal", nil, "text")
	h.count:SetPoint("LEFT", h.label, "RIGHT", 6, 0)
	-- (2.1.64, #34; ChaosieKinder: "easily toggle quests en masse ... check/uncheck group or check/uncheck all", the
	-- German player's pick: a box on the zone) the zone's tracked box in the quests' boxes' column, the fold toggle
	-- left of it
	h.check = Track.Box(h, Track.ZoneClick, Track.ZoneEnter)
	h.check:SetPoint("RIGHT", h, "RIGHT", -4, 0)
	h.check:SetPoint("BOTTOM", h.label, "BOTTOM", 0, -2)
	h.toggle = h:CreateTexture(nil, "ARTWORK")
	h.toggle:SetSize(14, 14)
	h.toggle:SetPoint("RIGHT", h.check, "LEFT", -6, 0)
	h:RegisterForClicks("LeftButtonUp")
	Perf.SetScript(h, "OnClick", HeadClick)
	Perf.SetScript(h, "OnEnter", HeadEnter)
	Perf.SetScript(h, "OnLeave", W.TipLeave)
	S.heads[i] = h
	return h
end

local RowClick = Perf.Shared("OnClick on the map's quest log rows", function(self, button)
	local id = self.id
	if not id then
		return
	end
	local A = Acts()
	if button == "LeftButton" and A and A.Link and A.Link(id) then
		return
	end
	if button == "LeftButton" then
		MelloUI:PlayUISound("click")
		Log.Select(id)
	end
end, "script")

-- (2.1.54, the user: "we are in a group, but I can't see who has which quest") the Quest List's group reader
-- (MelloUI_QuestList/QuestListParty.lua), nil when that addon is off: who in your group has a quest
local function Party()
	local P = MelloUI.QuestParty
	return type(P) == "table" and type(P.On) == "function" and P or nil
end

local RowEnter = Perf.Shared("OnEnter on the map's quest log rows", function(self)
	local P = Party()
	if P and self.id and #P.On(self.id) > 0 then
		W.ShowTooltip(self, self.title:GetText())
		P.TipLines(GameTooltip, self.id)
		GameTooltip:Show()
	elseif self.title:IsTruncated() then
		W.ShowTooltip(self, self.title:GetText(), TEXT.rowTip)
	end
end, "script")

local CheckClick = Perf.Shared("OnClick on the map's quest log tracked boxes", function(self)
	local row = self:GetParent()
	local A = Acts()
	if row.id and A and A.Watch then
		local on = not Watched(row.id)
		A.Watch(row.id, on)
		MelloUI:PlayUISound(on and "check_on" or "check_off")
		S.dirty = true
	end
end, "script")

local CheckEnter = Perf.Shared("OnEnter on the map's quest log tracked boxes", function(self)
	W.ShowTooltip(self, TEXT.tracked, TEXT.trackBox)
end, "script")

local function Row(i)
	local r = S.rows[i]
	if r then
		return r
	end
	r = CreateFrame("Button", nil, S.list)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- the open quest's row: the selected tab's fill, a gold edge at its left (under the hover's wash)
	r.sel = W.Solid(r, "BACKGROUND", "selectedTab", 1)
	r.sel:SetAllPoints()
	r.selEdge = W.Solid(r, "BORDER", "selectedTrim", 1)
	r.selEdge:SetWidth(2)
	r.selEdge:SetPoint("TOPLEFT")
	r.selEdge:SetPoint("BOTTOMLEFT")
	r.mark = r:CreateTexture(nil, "ARTWORK")
	r.mark:SetSize(T.MARK, T.MARK)
	r.mark:SetPoint("TOPLEFT", r, "TOPLEFT", 4, -(T.ROW_TOP - 2))
	r.title = W.Text(r, "GameFontHighlight", nil, "text")
	r.title:SetWordWrap(false)
	r.line = W.Text(r, "GameFontHighlight", nil, "text")
	r.line:SetWordWrap(true)
	local QI = MelloUI.QuestInk
	r.titleSize, r.lineSize = 12, 12
	if QI and QI.RowFonts then
		r.titleSize, r.lineSize = QI.RowFonts(r.title, r.line)
	end
	W.Paint(r.line, "text", "text", T.LINE_ALPHA)
	r.title:SetPoint("TOPLEFT", r, "TOPLEFT", T.TITLE_X, -T.ROW_TOP)
	r.check = CreateFrame("Button", nil, r)
	r.check:SetSize(T.CHECK, T.CHECK)
	r.check:SetPoint("TOPRIGHT", r, "TOPRIGHT", -4, -(T.ROW_TOP - 1))
	r.check.tex = r.check:CreateTexture(nil, "ARTWORK")
	r.check.tex:SetAllPoints()
	r.title:SetPoint("RIGHT", r.check, "LEFT", -6, 0)
	-- (2.1.54) who in your group has it: the party mark and their count, left of the tracked box
	r.party = r:CreateTexture(nil, "ARTWORK")
	r.party:SetSize(T.PARTY, T.PARTY)
	r.party:SetPoint("RIGHT", r.check, "LEFT", -4, 0)
	W.Icon(r.party, "chan_party")
	r.party:Hide()
	r.partyCount = W.Text(r, "GameFontHighlightSmall", nil, "text")
	r.partyCount:SetPoint("RIGHT", r.party, "LEFT", -1, 0)
	r.partyCount:Hide()
	r.line:SetPoint("TOPLEFT", r.title, "BOTTOMLEFT", 0, -T.ROW_GAP)
	Perf.SetScript(r, "OnClick", RowClick)
	Perf.SetScript(r, "OnEnter", RowEnter)
	Perf.SetScript(r, "OnLeave", W.TipLeave)
	Perf.SetScript(r.check, "OnClick", CheckClick)
	Perf.SetScript(r.check, "OnEnter", CheckEnter)
	Perf.SetScript(r.check, "OnLeave", W.TipLeave)
	W.RowPlate(r)
	W.RowPlateChild(r, r.check)
	S.rows[i] = r
	return r
end

-- a quest's row filled; returns its height
local function FillRow(r, e, width)
	r.id = e.id
	W.Icon(r.mark, e.complete and "track_handin" or "track_todo")
	-- (2.1.107; a player: "add a 'Dungeon' label after quest names ... matching the native in-game quest list") the
	-- quest's kind after its name, where the game's log has one
	local name = e.tag and (e.title .. " " .. e.tag) or e.title
	r.title:SetText(e.level and ("[" .. e.level .. "] " .. name) or name)
	local QI = MelloUI.QuestInk
	if QI and QI.RowGem and QI.TierForQuest then
		QI.RowGem(r, r.title, r.titleSize, QI.TierForQuest(e.id, e.level))
	end
	W.Icon(r.check.tex, Watched(e.id) and "ctl_check_on" or "ctl_check_off")
	local P = Party()
	local party = P and #P.On(e.id) or 0
	r.party:SetShown(party > 0)
	r.partyCount:SetShown(party > 0)
	r.partyCount:SetText(party > 0 and tostring(party) or "")
	r.title:ClearAllPoints()
	r.title:SetPoint("TOPLEFT", r, "TOPLEFT", T.TITLE_X, -T.ROW_TOP)
	if party > 0 then
		r.title:SetPoint("RIGHT", r.partyCount, "LEFT", -4, 0)
	else
		r.title:SetPoint("RIGHT", r.check, "LEFT", -6, 0)
	end
	r.line:SetWidth(max(1, width - T.TITLE_X - 4))
	r.line:SetText(QuestLine(e))
	local on = e.id == S.selected
	r.sel:SetShown(on)
	r.selEdge:SetShown(on)
	local th = Finite(r.title:GetStringHeight()) or r.titleSize
	local lh = Finite(r.line:GetStringHeight()) or r.lineSize
	return floor(T.ROW_TOP + th + T.ROW_GAP + lh + T.ROW_BOTTOM + 0.5)
end

function Log.Lay()
	if not S.built then
		return
	end
	local page, width = S.list, S.pageW
	local y, nh, nr = 0, 0, 0
	local hidden = false
	-- (2.1.64, #34) each zone's quests and all of them, for the boxes (a folded zone's too)
	for _, ids in pairs(Track.zones) do
		for k = #ids, 1, -1 do
			ids[k] = nil
		end
	end
	for k = #Track.all, 1, -1 do
		Track.all[k] = nil
	end
	local zone
	for i = 1, S.n do
		local e = S.entries[i]
		if e.header then
			zone = e.title
			Track.zones[zone] = Track.zones[zone] or {}
		elseif e.id and zone then
			local ids = Track.zones[zone]
			ids[#ids + 1] = e.id
			Track.all[#Track.all + 1] = e.id
		end
	end
	local all = S.all
	all:SetShown(#Track.all > 0)
	if #Track.all > 0 then
		all:ClearAllPoints()
		all:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
		all:SetWidth(width)
		Track.Paint(all.check, Track.all)
		y = T.ALL
	end
	for i = 1, S.n do
		local e = S.entries[i]
		if e.header then
			nh = nh + 1
			local h = Head(nh)
			h.zone = e.title
			h.label:SetText(e.title:upper())
			h.count:SetText(e.count)
			hidden = S.collapsed[e.title] and true or false
			W.Icon(h.toggle, hidden and "btn_expand" or "btn_collapse")
			Track.Paint(h.check, Track.zones[e.title] or {})
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -y)
			h:SetWidth(width)
			h:Show()
			y = y + T.ZONE
		elseif not hidden then
			nr = nr + 1
			local r = Row(nr)
			local height = FillRow(r, e, width)
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -y)
			r:SetSize(width, height)
			r:Show()
			y = y + height
		end
	end
	for i = nh + 1, #S.heads do
		S.heads[i]:Hide()
	end
	for i = nr + 1, #S.rows do
		S.rows[i]:Hide()
		S.rows[i].id = nil
	end
	S.empty:SetShown(S.quests == 0)
	if S.quests == 0 then
		y = 40
	end
	local tab = S.tabs.quests
	tab:SetText(W.Tr(TEXT.title) .. (S.quests > 0 and ("  " .. S.quests) or ""))
	PanelTemplates_TabResize(tab, 8)
	PageHeight(page, max(y + T.PAD, 1))
end

--------------------------------------------------------------------------------
-- A quest's page: its title, level and zone; its objectives (a bar each that
-- counts); its story; its rewards; the five buttons (Show, Route, Share,
-- Tracked, Abandon)
--------------------------------------------------------------------------------

local function Obj(i)
	local o = S.objs[i]
	if o then
		return o
	end
	o = CreateFrame("Frame", nil, S.page)
	o.box = o:CreateTexture(nil, "ARTWORK")
	o.box:SetSize(14, 14)
	o.box:SetPoint("TOPLEFT", o, "TOPLEFT", 2, -1)
	o.text = W.Text(o, "GameFontHighlight", nil, "text")
	o.text:SetPoint("TOPLEFT", o, "TOPLEFT", 22, 0)
	o.track = W.Solid(o, "ARTWORK", "border", 1)
	o.track:SetHeight(T.BAR_H)
	o.track:SetPoint("TOPLEFT", o.text, "BOTTOMLEFT", 0, -4)
	o.track:SetPoint("RIGHT", o, "RIGHT", 0, 0)
	o.fill = W.Solid(o, "OVERLAY", "selectedTrim", 1)
	o.fill:SetHeight(T.BAR_H)
	o.fill:SetPoint("TOPLEFT", o.track, "TOPLEFT")
	S.objs[i] = o
	return o
end

local RewardEnter = Perf.Shared("OnEnter on the map's quest log rewards", function(self)
	if not (self.kind and self.index and S.selected) then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if not pcall(GameTooltip.SetQuestLogItem, GameTooltip, self.kind, self.index, S.selected) then
		GameTooltip:SetText(self.name:GetText() or "")
	end
	GameTooltip:Show()
end, "script")

-- (2.1.102; Agge on Discord: "Shift-clicking Vanq Sword in questlog ... for my personal bug") a reward's link, as the
-- game's own quest log has it: the quest's item link (its quest named, as the tooltip's), checked against the reward's
-- own name (a client that read the game's selected quest instead links nothing wrong); else the item's own link
local function RewardLink(b)
	return MelloUI.QuestLogRead.RewardLink(b.kind, b.index, S.selected, b.name:GetText(), b.itemID)
end

-- shift: the link into the chat; ctrl: the dressing room (the game's HandleModifiedItemClick, its own reward buttons')
local RewardClick = Perf.Shared("OnClick on the map's quest log rewards", function(self)
	if not (self.kind and self.index and S.selected) or not IsModifiedClick() then
		return
	end
	local link = RewardLink(self)
	local handle = rawget(_G, "HandleModifiedItemClick")
	if link and type(handle) == "function" then
		handle(link)
	end
end, "script")

local function Reward(i)
	local b = S.rewards[i]
	if b then
		return b
	end
	b = CreateFrame("Button", nil, S.page)
	b:SetHeight(T.REWARD)
	b.edge = W.Solid(b, "BACKGROUND", "border", 1)
	b.edge:SetSize(T.REWARD - 2, T.REWARD - 2)
	b.edge:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", b.edge, "TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", b.edge, "BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.count:SetPoint("BOTTOMRIGHT", b.edge, "BOTTOMRIGHT", -1, 1)
	b.name = W.Text(b, "GameFontHighlight", nil, "text")
	b.name:SetPoint("LEFT", b.edge, "RIGHT", 8, 0)
	b.name:SetPoint("RIGHT", b, "RIGHT", 0, 0)
	b.name:SetJustifyV("MIDDLE")
	b.name:SetWordWrap(false)
	Perf.SetScript(b, "OnEnter", RewardEnter)
	Perf.SetScript(b, "OnLeave", W.TipLeave)
	Perf.SetScript(b, "OnClick", RewardClick)
	S.rewards[i] = b
	return b
end

-- the rewards of one kind (`list`: the reader's "reward", every one, or "choice", one of them) from row `n` on, at
-- `y`; returns n, y
local function Rewards(list, kind, n, y)
	if kind == "choice" and #list > 1 then
		S.choose:ClearAllPoints()
		S.choose:SetPoint("TOPLEFT", S.page, "TOPLEFT", 0, -y)
		S.choose:Show()
		y = y + (Finite(S.choose:GetStringHeight()) or 12) + 6
	end
	for _, r in ipairs(list) do
		n = n + 1
		local b = Reward(n)
		b.kind, b.index, b.itemID = r.kind, r.index, r.itemID
		b.icon:SetTexture(r.icon or 134400)
		b.count:SetText(r.count > 1 and r.count or "")
		b.name:SetText(r.name)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", S.page, "TOPLEFT", 0, -y)
		b:SetWidth(S.pageW)
		b:Show()
		y = y + T.REWARD + 4
	end
	return n, y
end

-- a section's heading (the own windows' W.Header) at y; returns the y under it
local function Heading(h, y)
	h:ClearAllPoints()
	h:SetPoint("TOPLEFT", S.page, "TOPLEFT", -8, -y)
	h:SetPoint("RIGHT", S.page, "RIGHT", 8, 0)
	h:Show()
	return y + W.HEADER_HEIGHT + 2
end

local function Place(region, y, gap)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", S.page, "TOPLEFT", 0, -y)
	region:SetWidth(S.pageW)
	region:Show()
	return y + (Finite(region:GetStringHeight()) or 12) + (gap or 8)
end

-- the buttons as the quest is now: Route lit while followed, Share while it can be shared, the tracked box, Abandon
-- the page's buttons evenly across the page: the five, and Read while Voice Over offers it
local BUTTON_ORDER = { "show", "route", "share", "track", "abandon", "read" }
local function LayButtons()
	local B = S.buttons
	local n = 0
	for _, key in ipairs(BUTTON_ORDER) do
		if B[key]:IsShown() then
			n = n + 1
		end
	end
	local slot, i = S.pageW / max(n, 1), 0
	for _, key in ipairs(BUTTON_ORDER) do
		local b = B[key]
		if b:IsShown() then
			i = i + 1
			b:ClearAllPoints()
			b:SetPoint("TOP", B.row, "TOPLEFT", slot * (i - 0.5), 0)
		end
	end
end

-- Read's label as Voice Over reads (Stop while it reads)
local function ReadLabel()
	local b = S.buttons.read
	local reading = Reading(S.selected) and true or false
	if reading ~= b.reading then
		b.reading = reading
		b.label:SetText(W.Tr(reading and TEXT.stop or TEXT.read))
	end
end

local function Buttons(id)
	local A, B = Acts(), S.buttons
	local VO = VoiceOver()
	local canRead = (SpokenStory(id) or (VO and VO.ReadCan(id))) and true or false
	if B.read:IsShown() ~= canRead then
		B.read:SetShown(canRead)
		LayButtons()
	end
	if canRead then
		ReadLabel()
	end
	local followed = A and A.Followed and A.Followed() == id
	B.route.label:SetText(W.Tr(followed and TEXT.routing or TEXT.route))
	B.route:SetOn(A ~= nil)
	B.route.lit:SetShown(followed and true or false)
	B.share:SetOn(A and A.Shareable and A.Shareable(id) or false)
	local watched = Watched(id)
	B.track:SetIcon(T.ICONS .. (watched and "ctl_check_on" or "ctl_check_off"))
	B.track.label:SetText(W.Tr(watched and TEXT.tracked or TEXT.track))
	B.abandon:SetOn(A and A.CanAbandon and A.CanAbandon(id) or false)
end

local function FillPage(id)
	local e = EntryOf(id)
	if not e then
		return false
	end
	local P = S.pageParts
	local y = P.top
	local back = S.backButton
	if back then
		back:SetWidth(T.FOLD + 8 + ceil(Finite(back.text:GetStringWidth()) or 0))   -- (its words in this language)
	end
	P.title:SetText(e.title)
	y = Place(P.title, y, 4)
	local QI = MelloUI.QuestInk
	local info = e.level and W.Tr(TEXT.level):format(e.level) or ""
	-- (2.1.107) the quest's kind beside its level: "Level 42 · Dungeon"
	local kind = QI and QI.Tag and QI.Tag(id) or nil
	if kind then
		info = info ~= "" and (info .. TEXT.sep .. kind) or kind
	end
	if e.zone ~= "" then
		info = info ~= "" and (info .. TEXT.sep .. e.zone) or e.zone
	end
	local who = TurnIn(id)
	if who then
		info = info .. TEXT.sep .. who
	end
	local tier = QI and QI.TierForQuest and QI.TierForQuest(id, e.level)
	local c = tier and QI.TIER_COLOUR and QI.TIER_COLOUR[tier]
	local gem = c and QI.GemCode and QI.GemCode(c[1], c[2], c[3], 12)
	P.info:SetText((gem or "") .. info)
	y = Place(P.info, y, 12)
	-- the objectives: the game's lines (a box ticked when done, a bar while it counts), else its summary
	y = Heading(P.objHead, y)
	local lines = MelloUI.QuestObjectives.Lines(id)
	local n = 0
	for _, line in ipairs(lines) do
		n = n + 1
		local o = Obj(n)
		W.Icon(o.box, line[2] and "ctl_check_on" or "ctl_check_off")
		o.text:SetWidth(S.pageW - 22)
		o.text:SetText(line[6])
		local have, need = line[7], line[8]
		local counts = need and need > 1 and have
		o.track:SetShown(counts and true or false)
		o.fill:SetShown(counts and true or false)
		local th = Finite(o.text:GetStringHeight()) or 12
		local h = th + 4
		if counts then
			o.fill:SetWidth(max(1, (S.pageW - 22) * min(1, max(0, have / need))))
			h = h + T.BAR_H + 6
		end
		o:ClearAllPoints()
		o:SetPoint("TOPLEFT", S.page, "TOPLEFT", 0, -y)
		o:SetSize(S.pageW, h)
		o:Show()
		y = y + h + 4
	end
	for i = n + 1, #S.objs do
		S.objs[i]:Hide()
	end
	local story, summary = LogText(e.index)
	if n == 0 and summary then
		P.summary:SetText(summary)
		y = Place(P.summary, y, 8)
	else
		P.summary:Hide()
	end
	y = y + 6
	-- the story
	if story and story ~= "" then
		y = Heading(P.storyHead, y)
		P.story:SetText(story)
		y = Place(P.story, y, 14)
	else
		P.storyHead:Hide()
		P.story:Hide()
	end
	-- the rewards: every one, then the ones to choose from; the money and the experience
	S.choose:Hide()
	local top = y
	y = Heading(P.rewardHead, y)
	local QR = MelloUI.QuestLogRead
	local R = QR.Rewards(id, S.rewardRead)
	S.rewardRead = R
	local r = 0
	r, y = Rewards(R.reward, "reward", r, y)
	r, y = Rewards(R.choice, "choice", r, y)
	for i = r + 1, #S.rewards do
		S.rewards[i]:Hide()
	end
	local xp = R.xp
	local parts = wipe(S.moneyParts)
	local coins = QR.Coins(R.money)
	if coins then
		parts[#parts + 1] = coins
	end
	if xp > 0 then
		parts[#parts + 1] = W.Tr(TEXT.xp):format(xp)
	end
	if #parts > 0 then
		P.money:SetText(table.concat(parts, TEXT.sep))
		y = Place(P.money, y, 10)
	else
		P.money:Hide()
	end
	if r == 0 and #parts == 0 then
		P.rewardHead:Hide()
		y = top
	end
	-- the buttons
	y = y + 6
	local B = S.buttons
	B.row:ClearAllPoints()
	B.row:SetPoint("TOPLEFT", S.page, "TOPLEFT", 0, -y)
	B.row:SetWidth(S.pageW)
	Buttons(id)
	y = y + T.BUTTON_ROW + T.PAD
	PageHeight(S.page, y)
	return true
end

--------------------------------------------------------------------------------
-- Show: the map goes to where the quest is done, marks laid there
--------------------------------------------------------------------------------

local function ShowTip(pin)
	return pin.spec.title, pin.data
end

local function ShowMark(icon, title)
	local spec = S.markSpecs[icon]
	if not spec then
		-- (the objectives' marks wear the set's glow or shade; the turn-in's mark has none baked)
		spec = { icon = T.ICONS .. icon, size = T.MARK_SIZE, tip = ShowTip, sub = 1,
			lift = icon ~= "track_handin" and icon or nil }
		S.markSpecs[icon] = spec
	end
	spec.title = title
	return spec
end

-- the quest's places in world units (flat x, y pairs in S.places) and the marks laid there; how many
-- (the objectives layer leaves the quest shown here to these marks; laid again when that changes)
local function Showing(id)
	if S.showID ~= id then
		S.showID = id
		local O = ns.Objectives
		if O then
			O.Soon()
		end
	end
end

local function Places(id, title)
	local out, n = S.places, 0
	wipe(out)
	local pins, Layers = S.pins, ns.Layers
	pins:Clear("questlog")
	Showing(nil)
	local point = Layers and Layers.WorldPoint
	if not point then
		return 0
	end
	local e = EntryOf(id)
	if e and e.complete then
		local who, cont, wx, wy = TurnIn(id)
		local x, y
		if cont and wx and wy then
			x, y = point(cont, wx, wy)
		end
		if x and y then
			out[1], out[2], n = x, y, 1
			local pin = pins:Set("questlog", "turnin", x, y, ShowMark("track_handin", title))
			if pin then
				pin.data = who
			end
		end
		return n
	end
	local QO = MelloUI.QuestObjectives
	local O = ns.Objectives
	if O then
		O.Data()   -- (the Companion's data, asked for once: Show worked only after Route or the Quest List asked)
	end
	local data = QO.Of(id)
	if type(data) ~= "table" then
		return 0
	end
	Showing(id)
	local lines = QO.Lines(id)
	local itemLine = QO.ItemLine and QO.ItemLine(data, lines)
	-- the open objectives' places: every one, or every n-th past T.PLACES
	local total = 0
	for _, entry in ipairs(data) do
		local line = QO.Match(entry, lines, itemLine)
		if not (line and line[2]) then
			total = total + floor((#entry - 4) / 2)
		end
	end
	local step = max(1, ceil(total / T.PLACES))
	local k = 0
	for i, entry in ipairs(data) do
		local line = QO.Match(entry, lines, itemLine)
		if not (line and line[2]) then
			local icon = T.KIND_ICON[entry[1]] or "obj_explore"
			for j = 5, #entry - 1, 2 do
				k = k + 1
				if k % step == 0 or step == 1 then
					local x, y = point(entry[4], entry[j], entry[j + 1])
					if x and y then
						out[2 * n + 1], out[2 * n + 2] = x, y
						n = n + 1
						local pin = pins:Set("questlog", i * 10000 + j, x, y, ShowMark(icon, title))
						if pin then
							pin.data = line and line[6] or entry[2]
						end
					end
				end
			end
		end
	end
	return n
end

function Log.ShowQuest(id)
	local c = S.canvas
	local e = EntryOf(id)
	if not (c and c.places and e) then
		return false
	end
	-- (2.1.0) the quest's places on the world: out of a dungeon's plan first (MapDungeon.lua)
	local D = ns.Dungeon
	if D and D.Shown() then
		D.Hide()
	end
	local n = Places(id, e.title)
	if n > 0 then
		local p = S.places
		local x0, y0, x1, y1 = p[1], p[2], p[1], p[2]
		for i = 2, n do
			local x, y = p[2 * i - 1], p[2 * i]
			x0, x1 = min(x0, x), max(x1, x)
			y0, y1 = min(y0, y), max(y1, y)
		end
		local mx, my = max(0, (T.MIN_BOX - (x1 - x0)) / 2), max(0, (T.MIN_BOX - (y1 - y0)) / 2)
		S.pins:Lay()
		c:Glide(c:FitBox(x0 - mx, y0 - my, x1 + mx, y1 + my))
		return true
	end
	-- no place known: its zone (the log's heading over it)
	local found
	c:EachPlace(function(p)
		if not found and p.name == e.zone then
			found = p
		end
	end)
	if found then
		c:Glide(c:FitOf(found))
		return true
	end
	-- (2.1.65; Discord, 2026-11-21: "Show on map doesnt work with Crafting writs, its does nothing") no place known and
	-- a heading that is no map -- Forever's writs sit under "Crafting", a name-only area (AreaTable 16941,
	-- CraftingQuestNameOnly): the map the game gives the quest (GetQuestUiMapID, 0 for none: the game's own map opens
	-- on it, QuestMapFrame_ShowQuestDetails); the whole world is no place. None: false, the button says so (ButtonClick)
	local mapID = Finite(Ask(rawget(_G, "GetQuestUiMapID"), id))
	local p = mapID and mapID > 0 and c.byID and c.byID[mapID]
	if p and p.kind ~= "world" then
		c:Glide(c:FitOf(p))
		return true
	end
	return false
end

--------------------------------------------------------------------------------
-- The page's buttons
--------------------------------------------------------------------------------

local ButtonEnter = Perf.Shared("OnEnter on the map's quest page buttons", function(self)
	local body = self.tip
	if self == S.buttons.share and self.icon:IsDesaturated() then
		body = TEXT.shareOff
	elseif self == S.buttons.read and SpokenStory(S.selected) then
		body = TEXT.readSpokenTip
	end
	W.ShowTooltip(self, self.label:GetText(), body)
end, "script")

local ButtonClick = Perf.Shared("OnClick on the map's quest page buttons", function(self)
	local id, A = S.selected, Acts()
	if not id then
		return
	end
	local B = S.buttons
	if self == B.show then
		if not Log.ShowQuest(id) then
			MelloUI:Announce(TEXT.showNone, "info")   -- (nothing to show: said, not a silent click)
			return
		end
	elseif self == B.read then
		local SP, VO = rawget(MelloUI, "Spoken"), VoiceOver()
		if SP and SP.Toggle("quest", id) then   -- (Spoken's recording first: its own sound)
			ReadLabel()
		elseif VO then
			VO.ReadToggle(id)   -- (its own sound and line)
			ReadLabel()
		end
		return
	elseif not A then
		return
	elseif self == B.route then
		A.Follow(id)
	elseif self == B.share then
		if A.Shareable(id) then
			A.Share(id)
		end
	elseif self == B.track then
		A.Watch(id, not Watched(id))
	elseif self == B.abandon then
		A.Abandon(id)
		return
	end
	MelloUI:PlayUISound("click")
	S.dirty = true
end, "script")

local function PageButton(row, icon, label, tip)
	local b = W.RoundIcon(row, T.BUTTON, T.ICONS .. icon)   -- (laid by LayButtons)
	b.label = W.Text(row, "GameFontHighlight", label, "text")
	b.label:SetPoint("TOP", b, "BOTTOM", 0, -4)
	b.label:SetJustifyH("CENTER")
	b.tip = tip
	Perf.SetScript(b, "OnClick", ButtonClick)
	Perf.SetScript(b, "OnEnter", ButtonEnter)
	Perf.SetScript(b, "OnLeave", W.TipLeave)
	return b
end

--------------------------------------------------------------------------------
-- The column: the drawer, its title row, the pager with the list and the page
--------------------------------------------------------------------------------

local function Swallow() end

local Tabs   -- (M4, below: the tabs shown as the Quest List is there)
local Light   -- (2.1.0, below: the rail's buttons in their places, the open page's lit)

local TabClick = Perf.Shared("OnClick on the map's quest log tabs", function(self)
	if self.key ~= S.tab then
		MelloUI:PlayUISound("tab")
		Log.Tab(self.key)
	end
end, "script")

local FoldClick = Perf.Shared("OnClick on the map's quest log fold", function()
	MelloUI:PlayUISound("click")
	Log.SetOut(false)
end, "script")

-- (1.2.0) a mode's button on the rail (the log's list, 2.1.0: the layers' gear, Dungeon Info's door): the column out
-- on it; again while it shows there, folded
local function ModeClick(mode)
	MelloUI:PlayUISound("click")
	if S.out and S.mode == mode then
		Log.SetOut(false)
		return
	end
	Log.Mode(mode)
	Log.SetOut(true)
end

local OpenerClick = Perf.Shared("OnClick on the map's quest log opener", function()
	ModeClick("log")
end, "script")

local DoorClick = Perf.Shared("OnClick on the map's Dungeon Info button", function()
	ModeClick("dungeonInfo")
end, "script")

local GearClick = Perf.Shared("OnClick on the map's layers button", function()
	ModeClick("layers")
end, "script")

local GuildClick = Perf.Shared("OnClick on the map's Guild button", function()
	ModeClick("guild")
end, "script")

local RouteClick = Perf.Shared("OnClick on the map's Routing button", function()
	ModeClick("route")
end, "script")

local BackClick = Perf.Shared("OnClick on the map's quest page back", function()
	MelloUI:PlayUISound("click")
	Log.Back()
end, "script")

local TipEnter = Perf.Shared("OnEnter on the map's quest log buttons", function(self)
	W.ShowTooltip(self, self.tipTitle, self.tipBody)
end, "script")

local function BarChanged(self, value)
	if not self.laying then
		local pager = self.pager or S.pager   -- (2.1.53: the layers' page's bar its own pager)
		pager:ScrollTo(Finite(value) or 0, true)
	end
end

local function Events(f, on)
	local fn = on and f.RegisterEvent or f.UnregisterEvent
	fn(f, "QUEST_LOG_UPDATE")
	fn(f, "QUEST_WATCH_LIST_CHANGED")
	fn(f, "SUPER_TRACKING_CHANGED")
	fn(f, "GROUP_ROSTER_UPDATE")
	fn(f, "UNIT_QUEST_LOG_CHANGED")   -- (2.1.54: a group member's log, for the party marks)
end

-- (a group member's log changed: the rows again a moment later, once Questie has heard of it too)
local function PartyLater()
	S.partyWait = nil
	S.dirty = true
end

local function Column_OnEvent(_, event, unit)
	if event == "UNIT_QUEST_LOG_CHANGED" then
		if Plain(unit) ~= "player" and not S.partyWait and Party() then
			S.partyWait = true
			C_Timer.After(1.5, PartyLater)
		end
		return
	end
	S.dirty = true
end

function Log.Init(win)
	local canvas, frame, body = win.canvas, win.frame, win.body
	S.canvas, S.pins, S.module, S.win = canvas, win.pins, win.module, win
	S.markSpecs = {}
	win.pins:Layer("questlog", T.ORDER)
	-- (2.1.0) the rail beside the map, as tall as it; the column beside the rail in a holder as wide as the column
	-- shows (it clips the column while it moves), the window as wide as the two
	local rail = W.Panel(frame)
	rail:SetPoint("TOPLEFT", body, "TOPRIGHT", T.GAP, 0)
	rail:SetPoint("BOTTOMLEFT", body, "BOTTOMRIGHT", T.GAP, 0)
	rail:SetWidth(T.RAIL)
	rail:EnableMouse(true)
	local holder = CreateFrame("Frame", nil, frame)
	holder:SetPoint("TOPLEFT", rail, "TOPRIGHT", 0, 0)
	holder:SetPoint("BOTTOMLEFT", rail, "BOTTOMRIGHT", 0, 0)
	holder:SetWidth(1)
	holder:EnableMouse(false)
	local col = CreateFrame("Frame", nil, holder)
	W.Panel(col, { on = true })
	col:SetWidth(T.W)
	col:EnableMouse(true)
	col:EnableMouseWheel(true)
	Perf.SetScript(col, "OnMouseWheel", Swallow)
	col:Hide()
	S.rail, S.holder, S.col = rail, holder, col
	-- the title row: Quests and the count; the fold button
	-- (M4) the tabs: Quests (the log's count on it), the Quest List while it is there (the UI's own tabs, W.FlatTab)
	local function Tab(text, key)
		local tab = CreateFrame("Button", nil, col, "PanelTopTabButtonTemplate")
		tab:SetText(W.Tr(text))   -- (2.1.60: the layers' tab read "Map layers" in German; the Quests tab is set again
		                          -- with its count, translated, the other two kept this one)
		PanelTemplates_TabResize(tab, 8)
		tab.key = key
		W.FlatTab(tab, (win.shell and win.shell.kit) and win.shell or nil)   -- (as the configurator's: the ring with the kit)
		Perf.SetScript(tab, "OnClick", TabClick)
		return tab
	end
	S.tabs = { quests = Tab(TEXT.title, "quests"), list = Tab(TEXT.tabList, "list") }
	S.tabs.quests:SetPoint("TOPLEFT", col, "TOPLEFT", T.PAD - 4, -7)
	S.tabs.list:SetPoint("LEFT", S.tabs.quests, "RIGHT", 2, 0)
	-- (2.1.0) the layers' page's one tab, its title (no click: there is nothing beside it)
	local layersTab = Tab(TEXT.filter, "layers")
	layersTab:EnableMouse(false)
	layersTab:SetPoint("TOPLEFT", col, "TOPLEFT", T.PAD - 4, -7)
	layersTab:SetSelected(true)
	layersTab:Hide()
	S.layersTab = layersTab
	-- (2.1.117) the Guild page's title the same way
	local guildTab = Tab(TEXT.guild, "guild")
	guildTab:EnableMouse(false)
	guildTab:SetPoint("TOPLEFT", col, "TOPLEFT", T.PAD - 4, -7)
	guildTab:SetSelected(true)
	guildTab:Hide()
	S.guildTab = guildTab
	-- (2.1.128) the Routing page's title the same way
	local routeTab = Tab(TEXT.planner, "route")
	routeTab:EnableMouse(false)
	routeTab:SetPoint("TOPLEFT", col, "TOPLEFT", T.PAD - 4, -7)
	routeTab:SetSelected(true)
	routeTab:Hide()
	S.routeTab = routeTab
	-- the panes under the title row: the log's pages, the Quest List's page, (2.1.0) the layers' page
	S.paneQ = CreateFrame("Frame", nil, col)
	S.paneL = CreateFrame("Frame", nil, col)
	S.paneY = CreateFrame("Frame", nil, col)
	S.paneG = CreateFrame("Frame", nil, col)   -- (2.1.117: the Guild page)
	S.paneR = CreateFrame("Frame", nil, col)   -- (2.1.128: the Routing page)
	for _, pane in ipairs({ S.paneQ, S.paneL, S.paneY, S.paneG }) do
		pane:SetPoint("TOPLEFT", col, "TOPLEFT", T.PAD, -(T.HEAD + 6))
		pane:SetPoint("BOTTOMRIGHT", col, "BOTTOMRIGHT", -T.PAD, T.PAD)
	end
	S.paneL:Hide()
	S.paneY:Hide()
	S.paneG:Hide()
	-- (1.2.0) Dungeon Info's pane: the whole column under the fold button (its own tabs in the title row)
	S.paneJ = CreateFrame("Frame", nil, col)
	S.paneJ:SetPoint("TOPLEFT", col, "TOPLEFT", 0, 0)
	S.paneJ:SetPoint("BOTTOMRIGHT", col, "BOTTOMRIGHT", 0, 0)
	S.paneJ:Hide()
	local fold = W.RoundIcon(col, T.FOLD, T.ICONS .. "btn_arrow")
	fold:SetFrameLevel(col:GetFrameLevel() + 20)   -- (over Dungeon Info's pane)
	fold.icon:SetRotation(-math.pi / 2)
	fold:SetPoint("TOPRIGHT", col, "TOPRIGHT", -T.PAD, -8)
	fold.tipTitle = TEXT.fold
	Perf.SetScript(fold, "OnClick", FoldClick)
	Perf.SetScript(fold, "OnEnter", TipEnter)
	Perf.SetScript(fold, "OnLeave", W.TipLeave)
	local rule = W.HairSolid(col, "ARTWORK")
	rule:SetHeight(1)
	rule:SetPoint("TOPLEFT", col, "TOPLEFT", T.PAD, -T.HEAD)
	rule:SetPoint("TOPRIGHT", col, "TOPRIGHT", -T.PAD, -T.HEAD)
	S.foldButton, S.rule = fold, rule   -- (2.1.116: hidden in the Oldschool book's scroll, Log.SetLook)
	-- the pages: the list and a quest's, in one pager (the configurator's switch)
	local pager = W.Pager(S.paneQ, { step = 80, slide = T.SLIDE, outInstant = true })
	S.pager = pager
	local scroll = pager.scroll
	scroll:SetPoint("TOPLEFT", S.paneQ, "TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", S.paneQ, "BOTTOMRIGHT", -2 * T.BAR, 0)
	S.pageW = T.W - 2 * T.PAD - 2 * T.BAR
	S.list = pager:NewPage()
	S.list:SetWidth(S.pageW)
	S.page = pager:NewPage()
	S.page:SetWidth(S.pageW)
	S.empty = W.Text(S.list, "GameFontHighlight", TEXT.empty, "text")
	S.empty:SetPoint("TOPLEFT", S.list, "TOPLEFT", 2, -12)
	-- (2.1.64, #34) "All quests" and its box over the zones, the box in the quests' boxes' column
	local all = CreateFrame("Frame", nil, S.list)
	all:SetHeight(T.ALL)
	all.check = Track.Box(all, Track.AllClick, Track.AllEnter)
	all.check:SetPoint("RIGHT", all, "RIGHT", -4, 0)
	all.label = W.Text(all, "GameFontHighlightSmall", TEXT.allQuests, "text")
	all.label:SetPoint("RIGHT", all.check, "LEFT", -6, 0)
	all:Hide()
	S.all = all
	local bar = W.ThinScrollBar(S.paneQ, T.BAR)
	bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", T.BAR, 0)
	bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", T.BAR, 0)
	bar:Hide()
	Perf.SetScript(bar, "OnValueChanged", BarChanged)
	S.bar = bar
	Perf.hooksecurefunc(scroll, "SetVerticalScroll", SyncBar)
	Perf.SetScript(scroll, "OnSizeChanged", SyncBar)
	-- the page's parts (its rows pooled: Obj, Reward)
	local page = S.page
	local back = CreateFrame("Button", nil, page)
	back:SetSize(160, T.FOLD)
	back:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
	back.arrow = W.RoundIcon(back, T.FOLD, T.ICONS .. "btn_arrow")
	back.arrow.icon:SetRotation(math.pi / 2)
	back.arrow:SetPoint("LEFT", back, "LEFT", 0, 0)
	back.text = W.Text(back, "GameFontHighlight", TEXT.back, "text")
	back.text:SetPoint("LEFT", back.arrow, "RIGHT", 8, 0)
	Perf.SetScript(back, "OnClick", BackClick)
	Perf.SetScript(back.arrow, "OnClick", BackClick)
	-- (2.1.111; a controller player's report, TheLastAlliance, 2026-12-02: back on a quest's Back button "the selection
	-- highlight becomes significantly larger than the button itself") ONE stop for the pad: the row. Its arrow was a
	-- second stop under it -- the gold frame round the arrow at first (the A coin on the arrow itself: no free place
	-- beside it), round the whole row once the focus came back -- and the row was 160 wide whatever its words: now as
	-- wide as its arrow and words (FillPage)
	back.arrow.melloPadSkip = true
	local P = {}
	P.title = W.Text(page, "GameFontNormalLarge", nil, "selectedTrim")
	P.info = W.Text(page, "GameFontHighlight", nil, "text")
	P.objHead = W.Header(page, 0, TEXT.objectives)
	P.summary = W.Text(page, "GameFontHighlight", nil, "text")
	P.storyHead = W.Header(page, 0, TEXT.story)
	P.story = W.Text(page, "GameFontHighlight", nil, "text")
	P.story:SetSpacing(2)
	P.rewardHead = W.Header(page, 0, TEXT.rewards)
	P.money = W.Text(page, "GameFontHighlight", nil, "text")
	S.pageParts = P
	S.choose = W.Text(page, "GameFontHighlight", TEXT.choose, "text")
	S.choose:Hide()
	local row = CreateFrame("Frame", nil, page)
	row:SetHeight(T.BUTTON_ROW)
	local B = { row = row }
	B.show = PageButton(row, "goal_pin", TEXT.show, TEXT.showTip)
	B.route = PageButton(row, "btn_way", TEXT.route, TEXT.routeTip)
	B.share = PageButton(row, "btn_invite", TEXT.share, TEXT.shareTip)
	B.track = PageButton(row, "ctl_check_on", TEXT.tracked, TEXT.trackTip)
	B.abandon = PageButton(row, "btn_discard", TEXT.abandon, TEXT.abandonTip)
	-- (Voice Over's Read, while it offers it: Buttons)
	B.read = PageButton(row, "voice_page", TEXT.read, TEXT.readTip)
	B.read:Hide()
	-- (Route followed: the selected trim's ring round its button)
	B.route.lit = B.route:CreateTexture(nil, "OVERLAY", nil, 2)
	W.RoundGlow(B.route.lit)
	B.route.lit:SetPoint("CENTER")
	B.route.lit:SetSize(T.BUTTON + 10, T.BUTTON + 10)
	B.route.lit:SetBlendMode("ADD")
	B.route.lit:Hide()
	S.buttons = B
	LayButtons()
	-- the title and the parts under the back button
	S.backButton = back
	P.top = T.FOLD + 10
	-- (2.1.0) the rail's buttons, one under the other: the log's list, the layers' gear, Dungeon Info's door (while
	-- Dungeon Info is there); a light round the one whose page the column shows
	local function RailButton(icon, title, tip, click)
		local b = W.RoundIcon(rail, T.OPENER, T.ICONS .. icon)
		b.tipTitle, b.tipBody = title, tip
		Perf.SetScript(b, "OnClick", click)
		Perf.SetScript(b, "OnEnter", TipEnter)
		Perf.SetScript(b, "OnLeave", W.TipLeave)
		b.lit = b:CreateTexture(nil, "OVERLAY", nil, 2)
		W.RoundGlow(b.lit)
		b.lit:SetPoint("CENTER")
		b.lit:SetSize(T.OPENER + 10, T.OPENER + 10)
		b.lit:SetBlendMode("ADD")
		b.lit:Hide()
		return b
	end
	S.opener = RailButton("btn_list", TEXT.opener, TEXT.openerTip, OpenerClick)
	S.filter = RailButton("chat_settings", TEXT.filter, TEXT.filterTip, GearClick)
	S.door = RailButton("btn_dungeon", TEXT.dungeonInfo, TEXT.dungeonInfoTip, DoorClick)
	S.door:Hide()
	S.guild = RailButton("svc_guild", TEXT.guild, TEXT.guildTip, GuildClick)   -- (2.1.117, under the door)
	S.guild:Hide()
	S.route = RailButton("btn_way", TEXT.planner, TEXT.routingTip, RouteClick)   -- (2.1.128, under the Guild's)
	S.route:Hide()
	Perf.SetScript(col, "OnEvent", Column_OnEvent)
	S.built = true
	pager:Show(S.list, 0, true)
	local db = S.module and S.module.db
	S.tab = "quests"
	S.tabs.quests:SetSelected(true)
	S.tabs.list:SetSelected(false)
	Tabs()
	Log.SetOut(db and db.log == true, true)
	if db and db.logTab == "list" then
		Log.Tab("list", true)
	end
	if db and (db.logMode == "dungeonInfo" or db.logMode == "layers" or db.logMode == "guild" or db.logMode == "route") then
		Log.Mode(db.logMode, true)
	end
	Light()
end

--------------------------------------------------------------------------------
-- (M4) The tabs: the log and the Quest List (the user, 2026-10-20: "Yes, as a
-- tab"), its page the Quest List's own (QuestListPanel.lua), laid here
--------------------------------------------------------------------------------

local TAB_FADE = { slide = 0, axis = "x", outTime = 0.10, inTime = 0.15, outInstant = true, instant = false }

-- the Quest List's page, when the Quest List is there and on
local function QuestListPanel()
	local QL = rawget(MelloUI, "QuestList")
	local P = type(QL) == "table" and QL.Panel
	return (P and P.Mount and QL.M and QL.M.isEnabled) and QL or nil
end

-- the map under the view (the Quest List's Current zone: Canvas:ViewMap, the zone in the middle, or the continent
-- zoomed out, where the Quest List then takes the player's zone as on the game's map); over the sea the player's
function Log.ViewMap()
	local id = S.canvas and S.canvas:ViewMap()
	if id then
		return id
	end
	local ok, pid = pcall(C_Map.GetBestMapForUnit, "player")
	return ok and Finite(pid) or nil
end

-- the Quest List's page shown here or not: with its tab, the column out on the log and the map shown
local function ListShown()
	local QL = QuestListPanel()
	if QL and S.mounted then
		QL.Panel:HostShow(S.mode == "log" and S.tab == "list" and S.out and S.shown)
	end
end

-- (1.2.0) Dungeon Info, when it is there and on (MelloUI_DungeonInfo: its page, J.Panel)
local function DungeonInfo()
	local J = rawget(MelloUI, "DungeonInfo")
	local P = type(J) == "table" and J.Panel
	return (P and P.Mount and J.M and J.M.isEnabled) and J or nil
end

-- (2.1.117) your guild's members on the map, when you are in a guild (MapGuild.lua)
local function GuildThere()
	local G = ns.Guild
	return G ~= nil and G.InGuild() or false
end

-- (2.1.117) the Guild page laid again: its rows (MapGuild's Guild.Page) on its own pager's page, the thin bar beside
local function GuildBar()
	BarSync(S.guildBar, S.guildPager)
end

local function LayGuild()
	local pager, pane = S.guildPager, S.guildPane
	if not (pager and pane and ns.Guild) then
		return
	end
	local width = T.W - 2 * T.PAD - 2 * T.BAR
	pane:SetWidth(width)
	local h = ns.Guild.Page(pane, width, HeadLook)
	pager:SetPageHeight(pane, h)
	GuildBar()
end

local function GuildPage()
	if S.guildPager then
		return
	end
	local pager = W.Pager(S.paneG, { step = 80 })
	S.guildPager = pager
	local scroll = pager.scroll
	scroll:SetPoint("TOPLEFT", S.paneG, "TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", S.paneG, "BOTTOMRIGHT", -2 * T.BAR, 0)
	local pane = pager:NewPage()
	S.guildPane = pane
	local bar = W.ThinScrollBar(S.paneG, T.BAR)
	bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", T.BAR, 0)
	bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", T.BAR, 0)
	bar:Hide()
	bar.pager = pager
	Perf.SetScript(bar, "OnValueChanged", BarChanged)
	S.guildBar = bar
	Perf.hooksecurefunc(scroll, "SetVerticalScroll", GuildBar)
	Perf.SetScript(scroll, "OnSizeChanged", GuildBar)
	ns.Guild.onChange = LayGuild
	LayGuild()
	pager:Show(pane, 0, true)
end

-- (2.1.128) the Routing page (MapRouting.lua), while Route's Pathfinding 2.0 Beta is on
local function RouteThere()
	local R = ns.Routing
	return R ~= nil and R.There() or false
end

local function RouteBar()
	BarSync(S.routeBar, S.routePager)
end

local function LayRoute()
	local pager, pane = S.routePager, S.routePane
	if not (pager and pane and ns.Routing) then
		return
	end
	local width = T.W - 2 * T.PAD - 2 * T.BAR
	pane:SetWidth(width)
	local h = ns.Routing.Page(pane, width, HeadLook)
	pager:SetPageHeight(pane, h)
	RouteBar()
end

local function RoutePage()
	if S.routePager then
		return
	end
	local pager = W.Pager(S.paneR, { step = 80 })
	S.routePager = pager
	local scroll = pager.scroll
	scroll:SetPoint("TOPLEFT", S.paneR, "TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", S.paneR, "BOTTOMRIGHT", -2 * T.BAR, 0)
	local pane = pager:NewPage()
	S.routePane = pane
	local bar = W.ThinScrollBar(S.paneR, T.BAR)
	bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", T.BAR, 0)
	bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", T.BAR, 0)
	bar:Hide()
	bar.pager = pager
	Perf.SetScript(bar, "OnValueChanged", BarChanged)
	S.routeBar = bar
	Perf.hooksecurefunc(scroll, "SetVerticalScroll", RouteBar)
	Perf.SetScript(scroll, "OnSizeChanged", RouteBar)
	ns.Routing.onChange = LayRoute
	LayRoute()
	pager:Show(pane, 0, true)
end

-- its page shown here or not: the column out on it and the map shown; (2.1.117) the Guild page's too
local function DungeonInfoShown()
	local J = DungeonInfo()
	if J and S.jmounted then
		J.Panel:HostShow(S.mode == "dungeonInfo" and S.out and S.shown)
	end
	if ns.Guild and S.built then
		local on = S.mode == "guild" and S.out and S.shown and true or false
		ns.Guild.PageShown(on)
		if on then
			LayGuild()
		end
	end
	if ns.Routing and S.built then
		local on = S.mode == "route" and S.out and S.shown and true or false
		ns.Routing.PageShown(on)
		if on then
			LayRoute()
		end
	end
end

function Log.Tab(key, instant)
	if not S.built then
		return
	end
	local QL = QuestListPanel()
	if key == "list" and not QL then
		key = "quests"
	end
	local old = S.tab == "list" and S.paneL or S.paneQ
	local new = key == "list" and S.paneL or S.paneQ
	S.tab = key
	S.tabs.quests:SetSelected(key == "quests")
	S.tabs.list:SetSelected(key == "list")
	local db = S.module and S.module.db
	if db then
		db.logTab = key
	end
	if key == "list" and not S.mounted then
		S.mounted = QL.Panel:Mount(S.paneL)
		QL.ViewMap = Log.ViewMap
	end
	TAB_FADE.slide = key == "list" and T.SLIDE or -T.SLIDE
	TAB_FADE.instant = (instant or not S.col:IsVisible()) and true or false
	Anim:CrossFade(old ~= new and old or nil, new, TAB_FADE)
	ListShown()
end

-- the tabs shown as the Quest List is there (its tab only then); none on Dungeon Info (its own); the layers' title on
-- their page; Dungeon Info's door while Dungeon Info is there (the log again when it has gone)
function Tabs()
	local here = QuestListPanel() ~= nil
	local log = S.mode == "log"
	S.tabs.quests:SetShown(log)
	S.tabs.list:SetShown(here and log)
	S.layersTab:SetShown(S.mode == "layers" and not S.look)   -- (2.1.116: the scroll's heading is its own)
	S.guildTab:SetShown(S.mode == "guild")
	S.routeTab:SetShown(S.mode == "route")
	if not here and S.tab == "list" then
		Log.Tab("quests", true)
	end
	S.door:SetShown(DungeonInfo() ~= nil)
	if S.mode == "dungeonInfo" and not DungeonInfo() then
		Log.Mode("log", true)
	end
	S.guild:SetShown(GuildThere())   -- (2.1.117: while you are in a guild)
	if S.mode == "guild" and not GuildThere() then
		Log.Mode("log", true)
	end
	S.route:SetShown(RouteThere())   -- (2.1.128: while Route's Pathfinding 2.0 Beta is on)
	if S.mode == "route" and not RouteThere() then
		Log.Mode("log", true)
	end
end

--------------------------------------------------------------------------------
-- (2.1.0) The layers' page (the gear's; the user's pick B, 2026-11-02): the map's switches by group, a heading each,
-- a row a switch -- its icon (the map's own pin, as the look draws it), its name, MelloUI's switch. Laid the first time
-- it shows; Map.lua's SetLayer switches the layer as the menu did.
--------------------------------------------------------------------------------

local LayerRowClick = Perf.Shared("OnClick on the map's layers rows", function(self)
	self.switch:Click()
end, "script")

local function NoQuests()
	return false
end

-- (2.1.53) the button under a group's dimmed rows: the Addons page, where that addon's card or line is (its `addon`)
local GetAddonClick = Perf.Shared("OnClick on the map's layers page's Get button", function(self)
	MelloUI:PlayUISound("click")
	MelloUI.Integrations.Open(self.addon)
end, "script")

-- (2.1.117; the user: "add a Gear icon to the left of the "Guild Members" checkbox with an additional options
-- dropdown to allow toggling offline users") a row's gear (its switch's `options`): the game's menu, a tick a setting
local function LayerGearLook(cog, lit)
	W.Paint(cog.glyph, lit and "selectedTrim" or "text", "vertex", 1)
end

local LayerGearClick = Perf.Shared("OnClick on the map's layers row's gear", function(cog)
	local MU, spec = rawget(_G, "MenuUtil"), S.layers
	if not (MU and MU.CreateContextMenu and spec and spec.opt) then
		return
	end
	MelloUI:PlayUISound("menu_button")
	local sw = cog.switch
	MU.CreateContextMenu(cog, function(_, root)
		-- (2.1.117) the row's children first (a switch's own state each, on only while the row is), then its
		-- settings, then -- the other addons' pins -- an addon at a time
		local any = false
		for _, key in ipairs(spec.children and spec.children[sw.key] or {}) do
			root:CreateCheckbox(W.Tr(S.layerLabels[key] or key), function()
				return spec.own(key)
			end, function()
				spec.set(key, not spec.own(key))
			end)
			any = true
		end
		if sw.options then
			if any then
				root:CreateDivider()
			end
			for _, o in ipairs(sw.options) do
				local key = o.setting
				root:CreateCheckbox(W.Tr(o.label), function()
					return spec.opt(key)
				end, function()
					spec.setOpt(key, not spec.opt(key))
				end)
			end
		end
		if sw.owners and spec.owners then
			local list = spec.owners()
			if #list == 0 then
				root:CreateTitle(W.Tr(TEXT.noOwners))
			end
			for _, o in ipairs(list) do
				local id = o.id
				root:CreateCheckbox(o.label, function()
					return spec.ownerOn(id)
				end, function()
					spec.setOwner(id, not spec.ownerOn(id))
				end)
			end
		end
	end)
end, "script")

local LayerGearEnter = Perf.Shared("OnEnter on the map's layers row's gear", function(cog)
	LayerGearLook(cog, true)
	W.ShowTooltip(cog, W.Tr(cog.row.mapLabelKey or ""), W.Tr("Settings"))
end, "script")

local LayerGearLeave = Perf.Shared("OnLeave on the map's layers row's gear", function(cog)
	LayerGearLook(cog, false)
	W.TipLeave(cog)
end, "script")

local function LayerGear(r, sw)
	local cog = CreateFrame("Button", nil, r)
	cog:SetSize(18, 18)
	cog:RegisterForClicks("LeftButtonUp")
	cog.glyph = cog:CreateTexture(nil, "ARTWORK")
	cog.glyph:SetAllPoints(cog)
	W.Glyph(cog.glyph, "cog")
	cog.row, cog.switch = r, sw
	LayerGearLook(cog, false)
	Perf.SetScript(cog, "OnClick", LayerGearClick)
	Perf.SetScript(cog, "OnEnter", LayerGearEnter)
	Perf.SetScript(cog, "OnLeave", LayerGearLeave)
	cog:SetPoint("RIGHT", r.switch, "LEFT", -6, 0)
	return cog
end

-- the button's words for an addon that is not there: Get <its name> (a world without the Addons page: its name)
local function GetLabel(key)
	local I = rawget(MelloUI, "Integrations")
	return I and I.GetLabel(key) or key
end

-- (2.1.53) what a row's marks need that is not there now: the line to say so, the button's words and the addon's key
-- on the Addons page; nil while the row works. `questie`: Questie's quest data; `town`: the town marks' plugin
-- (MapTownMarks), missing or with MelloUI's look of it off
local function Missing(s)
	if s.questie then
		local QS = MelloUI.QuestSource
		if QS ~= nil and not QS.Questie() then
			return TEXT.needsQuestie, GetLabel("Questie"), "Questie"
		end
	elseif s.guild then
		-- (2.1.117) GuildMap's or OneForAll's guild members: neither loaded, the row dimmed and Get GuildMap
		if not ns.AddonPins.GuildThere() then
			return TEXT.needsGuild, GetLabel("GuildMap"), "GuildMap"
		end
	elseif s.town or s.townGroup then   -- (2.1.117: the vendors' row with the kinds)
		local Town = ns.TownMarks
		if not Town.There() then
			return TEXT.needsTown, GetLabel(Town.T.USE), Town.T.USE
		elseif not Town.Used() then
			return TEXT.townOff, TEXT.addons, Town.T.USE
		end
	end
	return nil
end

-- (2.1.52, stage 2; the user's pick A of the sketch, 2026-11-14: "The rows stay, dimmed") without Questie there are
-- no quests on the map (Core/QuestSource.lua): the rows whose marks are Questie's (`questie`) stand dimmed and off,
-- their group's last row followed by the line that says so and Get Questie (the Addons page, on Questie's card); the
-- rest of the page moves down. Questie is there or not for the whole session, so the page is laid once
-- (2.1.53) the HandyNotes group's rows the same way without their plugin, or with MelloUI's look of it off; the page
-- one page of a pager of its own with the thin bar beside it: with the town kinds it is longer than the column
-- (2.1.116) a group's name on its heading: in capitals (the heading's look), as written on the Oldschool scroll's band
local function GroupLabel(name)
	return S.look and W.Tr(name) or W.Tr(name):upper()
end

-- (2.1.116; docs/plans/map-oldschool.md) the layers' page laid: its pane, scroll and bar, its headings, rows and hint
-- lines one under the other -- in the Oldschool book's scroll by the scroll's measures (S.look: the dresser's LG,
-- MelloUI_Book/Media/MapBook.lua), else by the column's own
local function LayLayers()
	local pane, pager = S.layersPane, S.layersPager
	if not pane then
		return
	end
	local L = S.look
	local zone, zoneGap, rowH = L and L.ZONE or T.ZONE, L and L.ZONE_GAP or 2, L and L.ROW or T.LAYER_ROW
	local icon, iconX = L and L.ICON or T.LAYER_ICON, L and L.ICON_X or 4
	local labelX = L and L.LABEL_X or (4 + T.LAYER_ICON + 10)
	local groupGap, right = L and L.GROUP_GAP or 8, L and L.SCROLL_RIGHT or 2 * T.BAR
	local barW, barGap = L and L.BAR or T.BAR, L and L.BAR_GAP or T.BAR
	local paneY = S.paneY
	paneY:ClearAllPoints()
	paneY:SetPoint("TOPLEFT", S.col, "TOPLEFT", T.PAD, -(L and L.TOP or (T.HEAD + 6)))
	paneY:SetPoint("BOTTOMRIGHT", S.col, "BOTTOMRIGHT", -T.PAD, T.PAD)
	local scroll, bar = pager.scroll, S.layersBar
	scroll:ClearAllPoints()
	scroll:SetPoint("TOPLEFT", paneY, "TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", paneY, "BOTTOMRIGHT", -right, 0)
	bar:SetWidth(barW)
	bar.thumb:SetWidth(barW)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", barGap, 0)
	bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", barGap, 0)
	local width = T.W - 2 * T.PAD - right
	pane:SetWidth(width)
	local Icons = MelloUI.Icons
	local y = 0
	for _, e in ipairs(S.layerItems) do
		if e.head then
			local h = e.head
			h:SetHeight(zone)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -y)
			h:SetWidth(width)
			y = y + zone + zoneGap
		elseif e.row then
			local r = e.row
			r:SetSize(width, rowH)
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -y)
			if r.iconSize ~= icon then
				r.iconSize = icon
				r.icon:SetSize(icon, icon)
				Icons.Set(r.icon, r.iconName, icon)
			end
			r.icon:ClearAllPoints()
			r.icon:SetPoint("LEFT", r, "LEFT", iconX, 0)
			r.label:SetPoint("LEFT", r, "LEFT", labelX, 0)
			y = y + rowH
		elseif e.line then
			local line, b = e.line, e.button
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, -(y + 4))
			line:SetWidth(width - 8)
			-- (a line that takes two rows of the column: the button under it)
			local tall = max(T.HINT_LINE, ceil((Finite(line:GetStringHeight()) or 0) + 6))
			b:SetWidth(min(width - 8, max(60, floor((b:GetFontString():GetStringWidth() or 40) + 0.5) + 26)))
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, -(y + 4 + tall))
			y = y + 4 + tall + T.HINT_BUTTON + T.HINT_GAP
		else
			y = y + groupGap
		end
	end
	pager:SetPageHeight(pane, y)
	SyncLayersBar()
end

local function LayersPage()
	local spec = S.layers
	if S.layerRows or not spec then
		return
	end
	S.layerRows, S.layerItems, S.layerHints = {}, {}, {}
	S.layerLabels = {}   -- (2.1.117: a switch's label by its key, for its parent's gear)
	for _, s in ipairs(spec.switches) do
		S.layerLabels[s.key] = s.label
	end
	local items = S.layerItems
	local Icons = MelloUI.Icons
	local pager = W.Pager(S.paneY, { step = 80 })
	S.layersPager = pager
	local scroll = pager.scroll
	local pane = pager:NewPage()
	S.layersPane = pane
	local bar = W.ThinScrollBar(S.paneY, T.BAR)
	bar:Hide()
	bar.pager = pager
	Perf.SetScript(bar, "OnValueChanged", BarChanged)
	S.layersBar = bar
	Perf.hooksecurefunc(scroll, "SetVerticalScroll", SyncLayersBar)
	Perf.SetScript(scroll, "OnSizeChanged", SyncLayersBar)
	for g, name in ipairs(spec.groups) do
		local h = HeadLook(CreateFrame("Frame", nil, pane))
		h.mapLabelKey = name
		h.label:SetText(GroupLabel(name))
		S.layerHeads[#S.layerHeads + 1] = h
		items[#items + 1] = { head = h }
		local hint, hintButton, hintAddon = nil, nil, nil
		for _, s in ipairs(spec.switches) do
			if s.group == g and not s.parent then   -- (2.1.117: a child a tick of its parent's gear)
				local key = s.key
				local why, words, addon = Missing(s)
				local off = why ~= nil
				if off then
					hint, hintButton, hintAddon = why, words, addon
				end
				local r = CreateFrame("Button", nil, pane)
				r:RegisterForClicks("LeftButtonUp")
				r.icon = r:CreateTexture(nil, "ARTWORK")
				r.icon:SetSize(T.LAYER_ICON, T.LAYER_ICON)
				-- (2.1.53: a town kind's picture as its marks wear it, MapTownMarks' Icon)
				r.iconName = s.town and ns.TownMarks.Icon(s.town) or s.icon
				r.iconSize = T.LAYER_ICON
				Icons.Set(r.icon, r.iconName, T.LAYER_ICON)
				r.mapLabelKey = s.label
				r.label = W.Text(r, "GameFontHighlight", W.Tr(s.label), "text")
				r.label:SetPoint("LEFT", r, "LEFT", 4 + T.LAYER_ICON + 10, 0)
				r.switch = W.Switch(r, off and NoQuests or function()
					return spec.on(key)
				end, function(on)
					spec.set(key, on)
				end)
				r.switch:SetPoint("RIGHT", r, "RIGHT", -4, 0)
				-- (2.1.117: a row with settings of its own, while it works, its gear left of the switch)
				if (s.options or s.owners or spec.children and spec.children[key]) and not off
					and rawget(_G, "MenuUtil") then
					r.cog = LayerGear(r, s)
				end
				r.label:SetPoint("RIGHT", r.cog or r.switch, "LEFT", -8, 0)
				r.label:SetWordWrap(false)
				if off then
					-- (nothing to switch: the row no button, its switch off and out of reach, the whole dimmed)
					r:EnableMouse(false)
					r.switch:Disable()
					r.switch:EnableMouse(false)
					r:SetAlpha(T.LAYER_DIM)
					r.needsQuestie = s.questie and true or nil
					r.needs = addon   -- (2.1.53: the addon its marks wait for, by its key on the Addons page)
				else
					Perf.SetScript(r, "OnClick", LayerRowClick)
					r.plate = W.RowPlate(r)   -- (2.1.116: kept, the Oldschool scroll's row light stands in for it)
					W.RowPlateChild(r, r.switch)
					W.RowPlateChild(r, r.cog)
				end
				S.layerRows[#S.layerRows + 1] = r
				items[#items + 1] = { row = r }
			end
		end
		if hint then
			local line = W.Text(pane, "GameFontHighlight", hint, "text")
			line:SetJustifyH("LEFT")
			line:SetWordWrap(true)
			local b = W.Button(pane, hintButton, 60, nil, { onClick = GetAddonClick, height = T.HINT_BUTTON })
			b.addon = hintAddon
			local e = { line = line, button = b }
			items[#items + 1] = e
			S.layerHints[#S.layerHints + 1] = e
		end
		items[#items + 1] = { gap = true }
	end
	LayLayers()
	pager:Show(pane, 0, true)
end

function Log.Layers(spec)
	S.layers = spec
	if S.built and S.mode == "layers" then
		LayersPage()   -- (the column left on the layers: its page now)
		Log.LayersChanged()
	end
end

function Log.LayersChanged()
	for _, r in ipairs(S.layerRows or {}) do
		r.switch:Refresh()
	end
end

local function RefreshLayerLabels()
	for _, h in ipairs(S.layerHeads) do
		h.label:SetText(GroupLabel(h.mapLabelKey))
	end
	for _, r in ipairs(S.layerRows or {}) do
		if r.mapLabelKey then
			r.label:SetText(W.Tr(r.mapLabelKey))
		end
	end
end

MelloUI:On("language", function()
	if S.layerRows then
		RefreshLayerLabels()
	end
end, Log)

-- (2.1.116; docs/plans/map-oldschool.md) the Oldschool book's scroll (MelloUI_Book's BookMap.lua, through Map.lua's
-- M.Look) on the map or off: the column then only the Layers page, out and folded by the scroll's cog -- no rail, no
-- tabs, no fold button (the quest log and Dungeon Info are the book's then) -- beside the map where the scroll's chrome
-- has it (G: from the map's right edge, its top and foot), its rows by the scroll's measures (lg); `pad` the pad's stop
-- for it ({ rail, first }: the cog's). Off: all as it was
function Log.SetLook(on, lg, G, pad)
	if not S.built then
		return
	end
	on = on and true or false
	if on == (S.look ~= nil) then
		return
	end
	S.look, S.lookPad = on and lg or nil, on and pad or nil
	local body = S.win.body
	S.holder:ClearAllPoints()
	if on then
		S.holder:SetPoint("TOPLEFT", body, "TOPRIGHT", G.COL_X - T.GAP, G.COL_TOP)
		S.holder:SetPoint("BOTTOMLEFT", body, "BOTTOMRIGHT", G.COL_X - T.GAP, G.COL_BOTTOM)
	else
		S.holder:SetPoint("TOPLEFT", S.rail, "TOPRIGHT", 0, 0)
		S.holder:SetPoint("BOTTOMLEFT", S.rail, "BOTTOMRIGHT", 0, 0)
	end
	S.rail:SetShown(not on)
	S.foldButton:SetShown(not on)
	S.rule:SetShown(not on)
	if on then
		-- (the Layers alone: the column folded first when it showed another page; the Layers kept out when they showed)
		if S.out and S.mode ~= "layers" then
			Log.SetOut(false, true)
		end
		Log.Mode("layers", true)
	end
	Tabs()
	if S.layersPane then
		RefreshLayerLabels()
		LayLayers()
	end
end

-- the panes by mode, in the rail's order (a page further down the rail slides in from the right)
local ORDER = { log = 1, layers = 2, dungeonInfo = 3, guild = 4, route = 5 }
local function PaneOf(mode)
	if mode == "dungeonInfo" then
		return S.paneJ
	elseif mode == "guild" then
		return S.paneG
	elseif mode == "route" then
		return S.paneR
	elseif mode == "layers" then
		return S.paneY
	end
	return S.tab == "list" and S.paneL or S.paneQ
end

function Log.Mode(mode, instant)
	if not S.built then
		return
	end
	local J = DungeonInfo()
	if S.look then
		mode = "layers"   -- (2.1.116: the Oldschool scroll's column holds the Layers only)
	elseif not ORDER[mode] or (mode == "dungeonInfo" and not J) or (mode == "guild" and not GuildThere())
		or (mode == "route" and not RouteThere()) then
		mode = "log"
	end
	local db = S.module and S.module.db
	if db then
		db.logMode = mode
	end
	if mode == "layers" then
		LayersPage()
		Log.LayersChanged()
	elseif mode == "guild" then
		GuildPage()
	elseif mode == "route" then
		RoutePage()
	end
	if mode == S.mode and not instant then
		return
	end
	local old, new = PaneOf(S.mode), PaneOf(mode)
	TAB_FADE.slide = ORDER[mode] > ORDER[S.mode] and T.SLIDE or -T.SLIDE
	S.mode = mode
	if mode == "dungeonInfo" and not S.jmounted then
		S.jmounted = J.Panel:Mount(S.paneJ, T)
	end
	Tabs()
	TAB_FADE.instant = (instant or not S.col:IsVisible()) and true or false
	if old ~= new then
		Anim:CrossFade(old, new, TAB_FADE)
	elseif not new:IsShown() then
		new:Show()
	end
	ListShown()
	DungeonInfoShown()
	Light()
end

function Log.IsOn(mode)
	return S.out and S.mode == mode
end

function Log.IsDungeonInfo()
	return Log.IsOn("dungeonInfo")
end

function Log.ViewChanged()
	if S.tab ~= "list" or not (S.mounted and S.out and S.shown) then
		return
	end
	local id = Log.ViewMap()
	if id ~= S.viewID then
		S.viewID = id
		local QL = QuestListPanel()
		if QL then
			QL.Panel:Update(true)   -- (quiet: a zone with the same quests is not laid again)
		end
	end
end

function Log.Unmount()
	local J = rawget(MelloUI, "DungeonInfo")
	if S.jmounted and type(J) == "table" and J.Panel and J.Panel.Unmount then
		J.Panel:Unmount()
	end
	S.jmounted = false
	local QL = rawget(MelloUI, "QuestList")
	if S.mounted and type(QL) == "table" and QL.Panel and QL.Panel.Unmount then
		QL.Panel:Unmount()
	end
	if type(QL) == "table" and QL.ViewMap == Log.ViewMap then
		QL.ViewMap = nil
	end
	S.mounted = false
end

function Log.IsOut()
	return S.out
end

-- (2.1.0) the rail's buttons from its top, one under the other (Dungeon Info's door while it is there), the button
-- of what the column shows lit while it is out
function Light()
	local y = T.RAIL_TOP
	for _, b in ipairs({ S.opener, S.filter, S.door, S.guild, S.route }) do
		if b:IsShown() then
			b:ClearAllPoints()
			b:SetPoint("TOP", S.rail, "TOP", 0, -y)
			y = y + T.RAIL_STEP
		end
	end
	S.opener.lit:SetShown(S.out and S.mode == "log")
	S.filter.lit:SetShown(S.out and S.mode == "layers")
	S.door.lit:SetShown(S.out and S.mode == "dungeonInfo")
	S.guild.lit:SetShown(S.out and S.mode == "guild")
	S.route.lit:SetShown(S.out and S.mode == "route")
end

-- (2.1.0) the column `e` out (0..1): the holder that wide, the column trailing in it (a share of its width behind
-- the rail, as a drawer's content), the window as wide (Map.lua's Unfold: the map stays where it stands)
local function Reveal(e)
	S.e = e
	local x = T.GAP - (1 - e) * T.W * T.LAG
	S.holder:SetWidth(max(1, (T.GAP + T.W) * e))
	S.col:ClearAllPoints()
	S.col:SetPoint("TOPLEFT", S.holder, "TOPLEFT", x, 0)
	S.col:SetPoint("BOTTOMLEFT", S.holder, "BOTTOMLEFT", x, 0)
	if S.win.Unfold then
		S.win.Unfold(e)
	end
end

-- a move's step: out on the drawer's outCubic, in on its smoothstep
local function FoldStep(job, u)
	local p
	if job.to > job.from then
		local q = 1 - u
		p = 1 - q * q * q
	else
		p = u * u * (3 - 2 * u)
	end
	Reveal(job.from + (job.to - job.from) * p)
end

local function FoldDone(job)
	job.moving = false
	S.holder:SetClipsChildren(false)
	if not S.out then
		S.col:Hide()
	end
end

-- the column landed where it is going (a move under way ended at its end)
local function FoldLand()
	local job = S.fold
	if job.moving then
		Anim:Stop(job, "drive")
	end
	Reveal(S.out and 1 or 0)
	FoldDone(job)
end

function Log.SetOut(out, instant)
	if not S.built then
		return
	end
	out = out and true or false
	local db = S.module and S.module.db
	if db then
		db.log = out
	end
	if out == S.out and not instant then
		return
	end
	S.out = out
	-- (2.1.116: in the Oldschool scroll at once -- its parchment and rollers lie past the column, outside the drawer)
	instant = instant or S.look ~= nil or not S.win.frame:IsVisible()
	Light()
	if out then
		Read()
		Log.Lay()
		S.col:Show()
		if S.shown then
			Events(S.col, true)
		end
	else
		Events(S.col, false)
	end
	ListShown()
	DungeonInfoShown()
	if instant then
		FoldLand()
		return
	end
	local job = S.fold
	job.from, job.to, job.moving = S.e, out and 1 or 0, true
	S.holder:SetClipsChildren(true)
	Anim:Drive(job, FoldStep, out and T.OPEN or T.CLOSE, "linear", FoldDone)
end

function Log.Share()
	return S.e
end

local function MarkSelected()
	for _, r in ipairs(S.rows) do
		local on = r.id ~= nil and r.id == S.selected
		r.sel:SetShown(on)
		r.selEdge:SetShown(on)
	end
end

function Log.Select(id)
	if not S.built then
		return false
	end
	if not S.out then
		Log.SetOut(true)
	end
	if not EntryOf(id) then
		Read()
		Log.Lay()
	end
	local pager = S.pager
	if pager:Current() == S.list then
		S.listOffset = pager:Offset()
	end
	S.selected = id
	if not FillPage(id) then
		S.selected = nil
		return false
	end
	MarkSelected()
	-- (2.1.52; the game, 2026-11-14: a quest clicked in the tracker opened the map on the Quest List, its page out of
	-- sight behind that tab) the page is the Quests tab's, on the log: both brought forward, whatever the column stood
	-- on -- the Quest List, the layers, Dungeon Info (the tracker's click, a search result). Off the log the tab's
	-- panes are both out of sight: the tab set at once, then the mode's one fade
	if S.tab ~= "quests" then
		Log.Tab("quests", S.mode ~= "log")
	end
	if S.mode ~= "log" then
		Log.Mode("log")
	end
	pager:Show(S.page, 1)
	SyncBar()
	return true
end

function Log.Back()
	if not S.built then
		return
	end
	local pager = S.pager
	if pager:Current() ~= S.list then
		Log.Lay()
		pager:Show(S.list, -1)
		pager:ScrollTo(S.listOffset or 0, true)
		SyncBar()
	end
end

-- a change of the log laid once (the window's beat): the list again, the page again (back to the list when its
-- quest has left the log)
local function Refresh()
	S.dirty = false
	Read()
	Log.Lay()
	if S.pager:Current() == S.page and S.selected then
		if EntryOf(S.selected) then
			FillPage(S.selected)
		else
			S.selected = nil
			Log.Back()
		end
	end
end

function Log.Tick()
	if S.dirty and S.out then
		Refresh()
	end
	local read = S.buttons and S.buttons.read
	if read and read:IsVisible() then
		ReadLabel()   -- (Read again once the reading ends by itself)
	end
end

-- (2.1.49, the pad over the game's map: MapGamepad.lua through M.PadQuests) the column: the part of the window the
-- D-pad walks there
function Log.Column()
	return S.col
end

-- (2.1.58: the pad walks the rail beside the column -- MapGamepad's spec.also)
function Log.Rail()
	return S.lookPad and S.lookPad.rail or S.rail   -- (2.1.116: in the Oldschool scroll, its cog's)
end

-- (2.1.115; a controller player's report, 2026-12-03: the D-pad's right from the map skipped the rail's buttons) the
-- rail's button the focus comes onto from the map: `from` while it is the rail's and shows (the one the focus left
-- by), else the lit one (the page the column shows), else the first shown
function Log.PadRailFirst(from)
	if not S.built then
		return nil
	elseif S.lookPad then
		return S.lookPad.first   -- (2.1.116: the Oldschool scroll's cog)
	end
	local first, lit
	for _, b in ipairs({ S.opener, S.filter, S.door, S.guild, S.route }) do
		if b and b:IsShown() then
			if b == from then
				return b
			end
			first = first or b
			lit = lit or (b.lit and b.lit:IsShown() and b) or nil
		end
	end
	return lit or first
end

-- (the pad in the column, as the game's quest view: B steps back, Y "More") a page over the quest list showing: a
-- quest's, or the layers' (the map's options, Y on the map)
function Log.PadOnPage()
	return S.built and S.pager and (S.mode == "layers" or S.mode == "guild" or S.mode == "route"
		or S.pager:Current() ~= S.list) or false
end

-- B there: the layers' page back to the quests, the map's again ("map"); a quest's page back to the list ("list", its
-- row: the focus back where it was, as the game's)
function Log.PadBack()
	if not (S.built and S.pager) then
		return nil
	elseif S.look then
		Log.SetOut(false)   -- (2.1.116: the Oldschool scroll's Layers folded, back on the map)
		return "map"
	elseif S.mode == "layers" or S.mode == "guild" or S.mode == "route" then
		Log.Mode("log")
		return "map"
	elseif S.pager:Current() ~= S.list then
		Log.Back()
		for _, r in ipairs(S.rows) do
			if r.id and r.id == S.selected and r:IsShown() then
				return "list", r
			end
		end
		return "list"
	end
	return nil
end

-- the control the column's page starts on (the game's quest view opens on its first heading): the layers' first row,
-- a quest's page's first button, else the list's first heading (or row)
function Log.PadFirst()
	if not (S.built and S.pager) then
		return nil
	elseif S.mode == "layers" then
		local r = S.layerRows and S.layerRows[1]
		return r and r:IsShown() and r or nil
	elseif S.mode == "guild" then
		return ns.Guild and ns.Guild.FirstRow() or nil   -- (2.1.117: the Guild page's first name)
	elseif S.mode == "route" then
		return ns.Routing and ns.Routing.FirstRow() or nil   -- (2.1.128)
	elseif S.pager:Current() ~= S.list then
		return Log.PadMore(nil)
	end
	local h, r = S.heads[1], S.rows[1]
	return (h and h:IsShown() and h) or (r and r:IsShown() and r) or nil
end

-- Y on a control of the column: a quest's row opens its page; on a quest's page -> its first button shown (Show,
-- Route, Share, Tracked, Abandon), for the focus
function Log.PadMore(control)
	if not (S.built and S.pager and S.buttons) then
		return nil
	end
	if control and control.id and control:GetParent() == S.list and not Log.Select(control.id) then
		return nil
	end
	if S.pager:Current() == S.list then
		return nil
	end
	for _, key in ipairs(BUTTON_ORDER) do
		local b = S.buttons[key]
		if b and b:IsShown() then
			return b
		end
	end
	return nil
end

function Log.Shown()
	S.shown = true
	if not S.built then
		return
	end
	Tabs()
	Light()
	if S.out then
		Events(S.col, true)
		Refresh()
	end
	ListShown()
	DungeonInfoShown()
end

function Log.Hidden()
	S.shown = false
	if not S.built then
		return
	end
	Events(S.col, false)
	S.pins:Clear("questlog")
	Showing(nil)
	ListShown()
	DungeonInfoShown()
	FoldLand()   -- (a fold under way: at its end)
end

function Log.State()
	local pager = S.pager
	return {
		built = S.built, out = S.out, quests = S.quests, entries = S.n, selected = S.selected,
		page = pager and (pager:Current() == S.page and "quest" or pager:Current() == S.list and "list") or nil,
		mode = S.mode, share = S.e, moving = S.fold.moving or false,
	}
end

Log.S = S
