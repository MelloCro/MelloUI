--------------------------------------------------------------------------------
-- MelloUI Map - OneForAll's places on MelloUI's map (2.1.119; the user, 2026-12-08: "Marking flight masters on the map
-- that you have not learned yet, Additional data for syncing boat/zepplin times ..., map landmarks. library books", "We
-- should prefer Mello's maps but look at anything worth adding with the OneForAll data")
--
-- OneForAll draws its landmarks on the game's world map only (frames on WorldMapFrame's canvas), so none of them show
-- on this one. The ones MelloUI has no mark of its own for are laid here from OneForAll's own tables, each its row on
-- the layers page's OneForAll group (Map.lua's SWITCHES, `ofa`: dimmed with Get OneForAll while it is not there):
--   ofa_books        the Library Books you have not found yet (OneForAll.BOOKS, its :GetBookState "missing"; those
--                    its list says are not in Forever left out): name, place and OneForAll's note; a click opens
--                    OneForAll's Books tab (OneForAll_API.OpenTab, its public API). Laid at each open (found since)
--   ofa_skyborne     the Skyborne spots (OneForAll.SKYBORNE_SPOTS): your side's -- the Ley Lines for the Alliance,
--                    the Elemental Convergences for the Horde. Off until switched
-- (the zone crossings and the paths through dungeons were tried and taken out, the user 2026-12-08: "Zone crossings and
-- paths through dungeons dont really look great. I'd say scrap them")
-- Inside a dungeon, on its plan (MapDungeon.lua; the same yards east and south of the terrain grid as OneForAll's
-- dungeon maps, so a point of its is u - e0, v - s0 on ours; an artist's sheet, d.credit, has no place of the world:
-- nothing laid there):
--   ofa_npcs         its rares, quest givers and the objects that start or end a quest (OneForAll.DUNGEON_MAP_NPCS,
--                    from the cmangos classic-db): name, level and kind on hover. Its switches: the
--                    rares the map's Rares (every source's, 2.1.119), the rest ofaDungeonQuests
--   ofa_quests       without Questie: its quest givers and turn-ins (OneForAll.QUEST_PINS, read by its own
--                    MapQuests._mapData), on the map's Quest givers row, by its own quest icon switches
-- Its tables are its own (not its public API: Core/OneForAll.lua): each read guarded, one gone or changed reads as
-- nothing. Its coordinates are percent of a zone map; a book's zone its English name, found by OneForAll's own lookup.
--
--   OM.There() -> bool                   OneForAll loaded and used with MelloUI (the layers page's rows)
--   OM.Init(canvas, pins)                the layers made (the map window's first open)
--   OM.Open()                            the map opened: the books again, the rest once
--   OM.Plan(c, mapID)                    a dungeon's plan made (MapDungeon's Make): its people laid on it
--   OM.PlansChanged()                    its switch thrown: every plan made laid again
--   OM.StandsIn() -> bool                no Questie, and OneForAll there: its quest givers and zone levels are used
--   OM.ZoneLevels(uiMapID) -> { lo, hi } a zone's level range, or nil
--   OM.QuestsSoon() / OM.Tick(elapsed)   the quest givers laid again after a burst, a few zones a frame
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Finite, Text, Plain = Safe.Finite, Safe.Text, Safe.Value
local W = MelloUI.Widgets
local ipairs, pairs, type, pcall, tonumber, wipe = ipairs, pairs, type, pcall, tonumber, wipe
local floor = math.floor

local OM = {}
ns.OneForAllMap = OM

local T = {
	SIZE = 18,
	BOOK = "Interface\\Icons\\INV_Misc_Book_09",
	LEY = "Interface\\Icons\\Spell_Arcane_Arcane04",
	CONV = "Interface\\Icons\\Spell_Nature_StormReach",
	SEAL = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\badge_disc",
	ORDER = { skyborne = 12, books = 16 },   -- (MapLayers' T.ORDER: over the docks, under the quests)
	BOOKS_FROM = 2.5,     -- a zone's zoom on (the flight masters' FLIGHTS_FROM)
	NOT_HERE = "not-in-forever",   -- a book OneForAll's list says is not in Forever
	-- (a dungeon's plan)
	NPC_SIZE = 16,
	NPC_ORDER = 20,                -- (MapDungeon's layers: over the plan, under you)
	NPC_ICON = { r = "kill_rare", q = "quest_mark", o = "obj_use" },
	ICONS = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\",
	QUEST_SIZE = 20,
	QUEST_ORDER = 16,              -- (MapAddonPins' ORDER.zone: as Questie's)
	QUEST_WAIT = 0.7,              -- after the log's last change (past MapObjectives' WAIT: its turn-ins are laid first)
	QUEST_MS = 2,                  -- at most this long a frame
	ABOVE = 10,                    -- a quest more than this many levels over you is not shown (OneForAll's own)
	GREY_ALPHA = 0.6,
	-- the librarians' quests any Library Book opens (OneForAll's own list)
	ANY_BOOK = { [78150] = true, [79536] = true, [82208] = true },
}
OM.T = T

local TEXT = {
	book = "Library Book",
	bookClick = "Click: OneForAll's Library Books",
	ley = "Ley Line",
	conv = "Elemental Convergence",
	skyborne = "Skyborne spot (OneForAll)",
	npc = { r = "Rare", q = "Quest giver", o = "Starts or ends a quest" },
	level = "Level %d",
	from = "From OneForAll",
	turnin = "Turn in: %s",
}

local S = { canvas = nil, pins = nil, built = false, plans = {} }

local function Addon()
	local OFA = rawget(MelloUI, "OneForAll")
	return OFA and OFA.Addon() or nil
end

function OM.There()
	return Addon() ~= nil
end

local function Field(F, key)
	local ok, v = pcall(rawget, F, key)
	return ok and v or nil
end

-- a seal with a picture in it, as the map's capitals are (MapLayers' CAPITAL)
local function Seal(emblem, tip, click)
	return { icon = T.SEAL, size = T.SIZE, tint = "selectedTrim", core = "raisedPanel", rim = 2, disc = "innerPanel",
		edge = 1, emblem = emblem, tip = tip, click = click, sub = 1, plain = true }
end

local function Pct(v)
	v = Finite(tonumber(v))
	return v and v >= 0 and v <= 100 and v / 100 or nil
end

--------------------------------------------------------------------------------
-- The Library Books
--------------------------------------------------------------------------------

local function BookTip(pin)
	local b = pin.data
	if type(b) ~= "table" then
		return nil
	end
	local lines = { W.Tr(TEXT.book) }
	local where = Text(b.subzone)
	if where then
		lines[#lines + 1] = where
	end
	local note = Text(b.note)
	if note then
		lines[#lines + 1] = note
	end
	lines[#lines + 1] = W.Tr(TEXT.bookClick)
	return Text(b.name), table.concat(lines, "\n")
end

local function BookClick(_, button)
	if button ~= "LeftButton" then
		return
	end
	local api = rawget(_G, "OneForAll_API")
	if type(api) == "table" and type(api.OpenTab) == "function" then
		MelloUI:PlayUISound("click")
		pcall(api.OpenTab, "books")
	end
end

local BOOK = Seal(T.BOOK, BookTip, BookClick)

-- a zone's English name to its map, OneForAll's own way (its MAP_IDS, then its lookup by the client's names)
local function MapOf(F, zone)
	local ids = Field(F, "MAP_IDS")
	local id = type(ids) == "table" and Finite(ids[zone])
	if id then
		return id
	end
	local find = Field(F, "FindMapID")
	if type(find) == "function" then
		local ok, v = pcall(find, F, zone)
		return ok and Finite(v) or nil
	end
	return nil
end

local function Books()
	local pins = S.pins
	pins:Clear("ofa_books")
	local F = Addon()
	local list = F and Field(F, "BOOKS")
	local state = F and Field(F, "GetBookState")
	if type(list) ~= "table" or type(state) ~= "function" then
		return
	end
	for i, b in ipairs(list) do
		if type(b) == "table" and b.status ~= T.NOT_HERE then
			local okS, st = pcall(state, F, b)
			local x, y = Pct(b.x), Pct(b.y)
			local zone = Text(b.zone)
			local map = okS and st == "missing" and x and zone and MapOf(F, zone)
			if map then
				local pin = pins:SetAt("ofa_books", i, map, x, y, BOOK)
				if pin then
					pin.data = b
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The Skyborne spots, your side's
--------------------------------------------------------------------------------

local function SkyTip(pin)
	return W.Tr(pin.data), W.Tr(TEXT.skyborne)
end

local LEY, CONV = Seal(T.LEY, SkyTip), Seal(T.CONV, SkyTip)

local function Skyborne()
	local F = Addon()
	local spots = F and Field(F, "SKYBORNE_SPOTS")
	if type(spots) ~= "table" then
		return false
	end
	local ok, side = pcall(UnitFactionGroup, "player")
	local list, spec, word
	if ok and side == "Alliance" then
		list, spec, word = spots.ley, LEY, TEXT.ley
	elseif ok and side == "Horde" then
		list, spec, word = spots.conv, CONV, TEXT.conv
	end
	for i, p in ipairs(type(list) == "table" and list or {}) do
		local map, x, y = type(p) == "table" and Finite(p[1]), Pct(p and p[2]), Pct(p and p[3])
		if map and x and y then
			local pin = S.pins:SetAt("ofa_skyborne", i, map, x, y, spec)
			if pin then
				pin.data = word
			end
		end
	end
	return true
end

--------------------------------------------------------------------------------
-- A dungeon's plan: its people
--------------------------------------------------------------------------------

local function SwitchOn(key)
	local M = MelloUI.modules and MelloUI.modules.Map
	if type(M) ~= "table" or type(M.LayerOn) ~= "function" then
		return true
	end
	local ok, on = pcall(M.LayerOn, M, key)
	return not ok or on ~= false
end

-- OneForAll's dungeons on that instance map: their names (several wings may share one)
local function Names(F, mapID)
	local maps = rawget(F, "DUNGEON_MAPS")
	local out = {}
	for name, m in pairs(type(maps) == "table" and maps or {}) do
		if type(m) == "table" and Finite(m.map) == mapID then
			out[#out + 1] = name
		end
	end
	return out
end

local function NpcTip(pin)
	local n = pin.data
	if type(n) ~= "table" then
		return nil
	end
	local kind = W.Tr(TEXT.npc[n.kind] or TEXT.npc.q)
	local lv = Finite(n.level)
	local body = lv and lv > 0 and (W.Tr(TEXT.level):format(lv) .. "  " .. kind) or kind
	return n.name, body .. "\n" .. W.Tr(TEXT.from)
end

local NPC = {}
for kind, icon in pairs(T.NPC_ICON) do
	NPC[kind] = { icon = T.ICONS .. icon, size = T.NPC_SIZE, tip = NpcTip, sub = 1 }
end

local function LayPlan(P)
	local c, d = P.c, P.c.dungeon
	local F = rawget(MelloUI, "OneForAll") and MelloUI.OneForAll.Addon()
	local pins = c.pins
	pins:Clear("ofa_npcs")
	if F and type(d) == "table" and not d.credit and Finite(d.e0) and Finite(d.s0) then
		local e0, s0 = d.e0, d.s0
		local names = Names(F, P.mapID)
		local npcs = rawget(F, "DUNGEON_MAP_NPCS")
		-- (2.1.119) the rares by the map's Rares row, the quest givers and objects by their own; a person listed twice
		-- at the same point laid once
		local want = { r = SwitchOn("rares"), q = SwitchOn("ofaDungeonQuests") }
		want.o = want.q
		local laid = {}
		for _, name in ipairs(names) do
			local people = type(npcs) == "table" and npcs[name]
			for i, n in ipairs(type(people) == "table" and people or {}) do
				local u, v = type(n) == "table" and Finite(n[4]), type(n) == "table" and Finite(n[5])
				local kind = type(n) == "table" and NPC[n[3]] and want[n[3]] and n[3]
				local once = kind and u and v and (tostring(n[2]) .. "@" .. math.floor(u) .. ":" .. math.floor(v))
				if once and not laid[once] then
					laid[once] = true
					local pin = pins:Set("ofa_npcs", name .. i, u - e0, v - s0, NPC[kind])
					if pin then
						pin.data = { name = Text(n[2]), kind = kind, level = n[6] }
					end
				end
			end
		end
	end
	pins:Lay()
end

function OM.Plan(c, mapID)
	if type(c) ~= "table" or not c.pins or S.plans[c] then
		return
	end
	local P = { c = c, mapID = mapID }
	S.plans[c] = P
	c.pins:Layer("ofa_npcs", T.NPC_ORDER)
	LayPlan(P)
end

function OM.PlansChanged()
	for _, P in pairs(S.plans) do
		LayPlan(P)
	end
end

--------------------------------------------------------------------------------
-- The quest givers and turn-ins, while there is no Questie
--------------------------------------------------------------------------------

local Q = { zones = nil, at = nil, wait = nil, laid = {}, inLog = {}, ready = {}, me = {}, bags = {}, bookOf = nil }
OM.Q = Q

function OM.StandsIn()
	local QS = MelloUI.QuestSource
	return (QS == nil or QS.GameOnly()) and Addon() ~= nil
end

function OM.ZoneLevels(id)
	local F = OM.StandsIn() and Addon()
	local list = F and Field(F, "ZONE_LEVELS")
	local z = type(list) == "table" and list[id]
	return type(z) == "table" and Finite(z[1]) and Finite(z[2]) and z or nil
end

local function Option(key)
	return MelloUI.OneForAll.Option(key)
end

local function Done(id)
	local ok, v = pcall(C_QuestLog.IsQuestFlaggedCompleted, id)
	return ok and Plain(v) == true
end

local function Has(mask, n)
	return floor(mask / 2 ^ (n - 1)) % 2 == 1   -- (the race masks go past 32 bits)
end

local function ReadLog()
	wipe(Q.inLog)
	wipe(Q.ready)
	wipe(Q.bags)
	local okN, n = pcall(C_QuestLog.GetNumQuestLogEntries)
	for i = 1, okN and Finite(n) or 0 do
		local ok, info = pcall(C_QuestLog.GetInfo, i)
		local id = ok and type(info) == "table" and not Plain(info.isHeader) and Finite(info.questID)
		if id then
			Q.inLog[id] = true
			local okC, complete = pcall(C_QuestLog.IsComplete, id)
			Q.ready[id] = okC and Plain(complete) == true or nil
		end
	end
end

local function ReadMe()
	local me = Q.me
	me.level = Finite(UnitLevel("player")) or 1
	local side = UnitFactionGroup("player")
	me.side = side == "Horde" and "H" or side == "Alliance" and "A" or nil
	me.race, me.class = Finite((select(3, UnitRace("player")))), Finite((select(3, UnitClass("player"))))
	local okR, range = pcall(rawget(_G, "GetQuestGreenRange"), "player")
	range = okR and Finite(range)
		or (me.level <= 5 and 5 or me.level <= 39 and floor(me.level / 10) + 5 or 8)
	me.grey = me.level - range
end

local function InBags(item)
	if Q.bags[item] == nil then
		local ok, n = pcall(C_Item.GetItemCount, item)
		Q.bags[item] = ok and (Finite(n) or 0) > 0
	end
	return Q.bags[item]
end

-- a librarian offers a book's quest only while you carry the book
local function BookThere(F, id)
	if not Q.bookOf then
		Q.bookOf = {}
		local books = Field(F, "BOOKS")
		for _, b in ipairs(type(books) == "table" and books or {}) do
			if type(b) == "table" and b.questId and b.itemId then
				Q.bookOf[b.questId] = b.itemId
			end
		end
	end
	if Q.bookOf[id] then
		return InBags(Q.bookOf[id])
	elseif T.ANY_BOOK[id] then
		for _, item in pairs(Q.bookOf) do
			if InBags(item) then
				return true
			end
		end
		return false
	end
	return true
end

-- whether you can take a quest now: OneForAll's own rules (its MapQuests' `available`)
local function CanTake(F, q, grey)
	local me = Q.me
	if q.req > me.level or (q.lvl < me.grey and not grey) or (q.max > 0 and me.level > q.max)
		or q.lvl > me.level + T.ABOVE then
		return false
	end
	if (q.side ~= "" and me.side and q.side ~= me.side) or (q.race and me.race and not Has(q.race, me.race))
		or (q.class > 0 and me.class and not Has(q.class, me.class)) then
		return false
	end
	if Q.inLog[q.id] or Done(q.id) or not BookThere(F, q.id) then
		return false
	end
	for _, id in ipairs(q.excl or {}) do
		if Q.inLog[id] or Done(id) then
			return false
		end
	end
	if q.bc and (Q.inLog[q.bc] or Done(q.bc)) then
		return false
	end
	for _, id in ipairs(q.preAll or {}) do
		if not Done(id) then
			return false
		end
	end
	if q.pre1 then
		for _, id in ipairs(q.pre1) do
			if Done(id) then
				return true
			end
		end
		return false
	end
	return true
end

-- a name of its data in the client's language, its own way
local function Named(name)
	local F = Addon()
	local fn = F and Field(F, "Name")
	if type(fn) == "function" then
		local ok, v = pcall(fn, name)
		return ok and Text(v) or Text(name) or ""
	end
	return Text(name) or ""
end

local function Title(id, name)
	local ok, v = pcall(C_QuestLog.GetTitleForQuestID, id)
	v = ok and Text(v)
	return v and v ~= "" and v or Named(name)
end

local function QuestTip(tooltip, pin)
	local d = pin.data
	tooltip:SetText(Named(d.who))
	for _, id in ipairs(d.turnins) do
		tooltip:AddLine(W.Tr(TEXT.turnin):format(Title(id)), 0.4, 0.9, 0.4, true)
	end
	for _, q in ipairs(d.quests) do
		local c = GetQuestDifficultyColor(q.lvl)
		tooltip:AddLine("[" .. q.lvl .. "] " .. Title(q.id, q.name), c.r, c.g, c.b, true)
	end
	tooltip:AddLine(W.Tr(TEXT.from), 0.6, 0.6, 0.6)
end

local function QuestClick(pin, button)
	if button ~= "LeftButton" then
		return
	end
	local d = pin.data
	local done = d.turnins[1]
	local q = d.quests[1]
	local title = done and Title(done) or Title(q.id, q.name)
	local routed, label = ns.AddonPins.GiverWay(done and "ender" or "giver", title, Named(d.who), d.map, d.x, d.y)
	if not routed and ns.Map and ns.Map.PinOn then
		ns.Map:PinOn(pin, label)
	end
end

local function QuestSpec(icon, alpha)
	return { icon = T.ICONS .. icon, size = T.QUEST_SIZE, alpha = alpha, fillTip = QuestTip, click = QuestClick,
		sub = 1, lift = icon, quest = true }
end
local GIVER, GREY, TURNIN = QuestSpec("quest_mark"), QuestSpec("quest_mark", T.GREY_ALPHA), QuestSpec("turnin_mark")

-- the map's objectives mark that quest's turn-in at the game's own point (MapObjectives' Game)
local function TurninShown(id)
	local layer = S.pins.layers.objectives
	return layer and layer.on and layer.pins["game:" .. id] ~= nil
end

local function LayZone(F, map, givers, turnins, grey)
	local MQ = Field(F, "MapQuests")
	local read = type(MQ) == "table" and Field(MQ, "_mapData")
	local ok, data = pcall(read or error, map)
	local spots = {}
	local function Spot(e)
		local x, y = Pct(e.x), Pct(e.y)
		local key = x and y and (map .. ":" .. e.x .. ":" .. e.y)
		if key and not spots[key] then
			spots[key] = { who = e.name, map = map, x = x, y = y, quests = {}, turnins = {} }
		end
		return key and spots[key]
	end
	if ok and type(data) == "table" then
		for _, g in ipairs(givers and data.starts or {}) do
			for _, q in ipairs(g.quests) do
				local spot = CanTake(F, q, grey) and Spot(g)
				if spot then
					spot.quests[#spot.quests + 1] = q
				end
			end
		end
		for _, e in ipairs(turnins and data.ends or {}) do
			for _, id in ipairs(e.ids) do
				local spot = Q.ready[id] and not TurninShown(id) and Spot(e)
				if spot then
					spot.turnins[#spot.turnins + 1] = id
				end
			end
		end
	end
	for key in pairs(Q.laid[map] or {}) do
		if not spots[key] then
			S.pins:Remove("ofa_quests", key)
		end
	end
	for key, spot in pairs(spots) do
		local spec = #spot.turnins > 0 and TURNIN or GREY
		for _, q in ipairs(spot.quests) do
			if spec == GREY and q.lvl >= Q.me.grey then
				spec = GIVER
			end
		end
		local pin = S.pins:SetAt("ofa_quests", key, map, spot.x, spot.y, spec)
		if pin then
			pin.data = spot
		end
	end
	Q.laid[map] = spots
end

function OM.QuestsSoon()
	Q.wait = T.QUEST_WAIT
end

local function QuestsBegin()
	local F = Addon()
	local layer = S.pins.layers.ofa_quests
	local want = OM.StandsIn() and layer.on and Option("mapQuests") ~= false
	if not want then
		S.pins:Clear("ofa_quests")
		wipe(Q.laid)
		Q.at = nil
		S.pins:Lay()
		return
	end
	if not Q.zones then
		local list = Field(F, "QUEST_PINS")
		Q.zones = {}
		for map in pairs(type(list) == "table" and list or {}) do
			Q.zones[#Q.zones + 1] = map
		end
		table.sort(Q.zones)
	end
	ReadLog()
	ReadMe()
	Q.givers, Q.turnins = Option("mapQuestGivers") ~= false, Option("mapQuestTurnins") ~= false
	Q.grey = Option("mapQuestsGrey") == true
	Q.at = 1
end

function OM.Tick(elapsed)
	if Q.wait then
		Q.wait = Q.wait - elapsed
		if Q.wait <= 0 then
			Q.wait = nil
			QuestsBegin()
		end
	end
	local F = Q.at and Addon()
	if not F then
		Q.at = nil
		return
	end
	local t0 = debugprofilestop()
	while Q.zones[Q.at] and debugprofilestop() - t0 < T.QUEST_MS do
		LayZone(F, Q.zones[Q.at], Q.givers, Q.turnins, Q.grey)
		Q.at = Q.at + 1
	end
	if not Q.zones[Q.at] then
		Q.at = nil
		S.pins:Lay()
	end
end

--------------------------------------------------------------------------------

function OM.Init(canvas, pins)
	S.canvas, S.pins = canvas, pins
	pins:Layer("ofa_quests", T.QUEST_ORDER, { minZ = T.BOOKS_FROM })
	pins:Layer("ofa_books", T.ORDER.books, { minZ = T.BOOKS_FROM })
	pins:Layer("ofa_skyborne", T.ORDER.skyborne, { minZ = T.BOOKS_FROM, yield = true })
end

function OM.Open()
	if not S.pins then
		return
	end
	if not S.built and Addon() then
		S.built = Skyborne()
	end
	Books()
	Q.wait = 0
end

return OM
