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
-- Its tables are its own (not its public API: Core/OneForAll.lua): each read guarded, one gone or changed reads as
-- nothing. Its coordinates are percent of a zone map; a book's zone its English name, found by OneForAll's own lookup.
--
--   OM.There() -> bool                   OneForAll loaded and used with MelloUI (the layers page's rows)
--   OM.Init(canvas, pins)                the layers made (the map window's first open)
--   OM.Open()                            the map opened: the books again, the rest once
--   OM.Plan(c, mapID)                    a dungeon's plan made (MapDungeon's Make): its people laid on it
--   OM.PlansChanged()                    its switch thrown: every plan made laid again
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Finite, Text = Safe.Finite, Safe.Text
local W = MelloUI.Widgets
local ipairs, pairs, type, pcall, tonumber = ipairs, pairs, type, pcall, tonumber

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

function OM.Init(canvas, pins)
	S.canvas, S.pins = canvas, pins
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
end

return OM
