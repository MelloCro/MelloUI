--------------------------------------------------------------------------------
-- MelloUI - OneForAll (2.1.119; the user, 2026-12-08: "for the minimap we should force OneForAll's minimap button
-- thing off. We should prefer Mello's maps but look at anything worth adding with the OneForAll data")
--
-- The one place MelloUI reaches into OneForAll (beyond the guild members, MelloUI_Map/MapGuild.lua). OneForAll's
-- public API (OneForAll_API, its API.md) has its options to read, its BiS lists, recipes and tabs; its books,
-- landmarks, boat loops, gear values and junk list are its own tables (the global OneForAll), which its author says
-- may change with any version: every read here is guarded, and a table gone or changed shape reads as nothing.
--
-- Some of its parts are held off while MelloUI does the same job, each its own setting kept and given back when MelloUI
-- stops: OneForAllDB.oneForAllKept = { [key] = its value before }.
--   mmCollect       its minimap button collector, while Services' AddOns group collects them (one collector)
--   dungeonMapKey   its dungeon map on the M key, while MelloUI's map holds the key (MelloUI's own dungeon map opens)
--   flightTimes     its flight timer, while Route's Flight Window is there and on (one window a flight)
-- All are its own switches (QoL.Set, its own setter: its listeners apply the change at once; ApplyDungeonMapKey).
--
--   OFA.Addon() -> table|nil        the global OneForAll, while it is loaded and "Use with MelloUI" is on
--   OFA.Hold()                      the holds set by what MelloUI does now (Services, the Map and Route call it)
--   OFA.Held(key) -> bool           MelloUI holds that part off now (the Addons page's lines)
--   OFA.Option(key) -> value        one of its own options (its QoL.Get; nil without it)
--   OFA.OnWishlist(itemID) -> bool  the item is on this character's wishlist of its Gear Planner
--   OFA.Wishlist(out) -> out        (2.1.119) that wishlist's items, sorted, into `out` (reused); empty while its planner
--                                   plans for another character (its list is that one's then)
--   OFA.Upgrade(itemID, link)       "up" (an upgrade you can wear now by its Gear Value), "spec" (only for another
--                                   spec of one of its gear sets) or nil -- as its own bag marks work it out; nil too
--                                   while its Gear Value switch is off or its planner plans for another character
--   OFA.GearMark(itemID) -> mark    (2.1.119, Dungeon Info's drops) "up" / "spec" as OFA.Upgrade, "later" (an upgrade
--                                   once you reach its level), false (none of them) or nil (not known yet: the game has
--                                   not loaded the item, or no Gear Value now)
--   OFA.GearGen() -> key|nil        changes whenever a mark may change (its own GV.gen: worn gear, weights, spec; your
--                                   level; its planner's character): marks are kept by it; nil, no marks now
--   OFA.Bis(itemID) -> list         its pre-raid BiS lists' places of the item for your class (its public API's
--                                   GetBisRank), your spec's first: { { spec, rank, slot, mine }, ... }; {} for none
--   OFA.Listen()                    its WISHLIST_CHANGED heard (its public API, once): "oneForAll:gear" fired
--   OFA.InSet(link) -> bool         the item is in one of its gear sets
--   OFA.IsJunk(itemID) -> bool      on its junk list (sold by its Sell Junk)
--   OFA.DungeonName(map, encounters) its own name of a dungeon (by its boss fights, else its instance map); nil: none
--   OFA.OpenDungeon(name) -> bool   its window on that dungeon's page (its public API)
--   OFA.QuestChain(questID)         the quests before it, the first first: { { id, name, optional }, ... } or nil
--   OFA.QuestStep(questID)          a chain step's start and level: { pickup, level } or nil
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Plain = MelloUI.Safe.Value

local OFA = {}
MelloUI.OneForAll = OFA

function OFA.Addon()
	local F = rawget(_G, "OneForAll")
	if type(F) ~= "table" then
		return nil
	end
	local I = rawget(MelloUI, "Integrations")
	if I and not I.Use("OneForAll") then
		return nil
	end
	return F
end

local function Kept()
	local db = MelloUI.db
	if type(db) ~= "table" then
		db = rawget(_G, "MelloUIDB")
	end
	if type(db) ~= "table" then
		return nil
	end
	if type(db.oneForAllKept) ~= "table" then
		db.oneForAllKept = {}
	end
	return db.oneForAllKept
end

local function Module(name)
	local m = MelloUI.modules and MelloUI.modules[name]
	return type(m) == "table" and m or nil
end

-- what MelloUI does now, for each part held
local WANT = {
	mmCollect = function()
		local S = Module("Services")
		return S ~= nil and type(S.CollectsButtons) == "function" and S.CollectsButtons() == true
	end,
	dungeonMapKey = function()
		local M = Module("Map")
		return M ~= nil and M.isEnabled == true
	end,
	flightTimes = function()
		local R = Module("Route")
		return R ~= nil and R.isEnabled == true and type(R.db) == "table" and R.db.flightWindow == true
	end,
}

-- one of its QoL options
local function Option(key)
	return {
		get = function(F)
			local Q = rawget(F, "QoL")
			if type(Q) ~= "table" or type(Q.Get) ~= "function" then
				return nil
			end
			local ok, v = pcall(Q.Get, key)
			return ok and Plain(v) == true or false
		end,
		set = function(F, v)
			local Q = rawget(F, "QoL")
			if type(Q) == "table" and type(Q.Set) == "function" then
				pcall(Q.Set, key, v)
			end
		end,
	}
end

-- each part read and written by OneForAll's own way
local PART = {
	mmCollect = Option("mmCollect"),
	flightTimes = Option("flightTimes"),
	dungeonMapKey = {
		get = function()
			local db = rawget(_G, "OneForAllDB")
			if type(db) ~= "table" then
				return nil
			end
			return db.dungeonMapKey ~= false
		end,
		set = function(F, v)
			local db = rawget(_G, "OneForAllDB")
			if type(db) ~= "table" then
				return
			end
			db.dungeonMapKey = v and true or false
			local apply = rawget(F, "ApplyDungeonMapKey")
			if type(apply) == "function" then
				pcall(apply)
			end
		end,
	},
}

local held = {}

function OFA.Hold()
	local kept = Kept()
	if not kept then
		return
	end
	local F = OFA.Addon()
	for key, part in pairs(PART) do
		local want = F ~= nil and WANT[key]()
		local now = F and part.get(F)
		if want and now ~= nil then
			if kept[key] == nil then
				kept[key] = now
			end
			if now then
				part.set(F, false)
			end
			held[key] = true
		else
			held[key] = nil
			if kept[key] ~= nil then
				-- (given back only while OneForAll is here to take it; else kept until it is)
				local G = rawget(_G, "OneForAll")
				if type(G) == "table" and part.get(G) ~= nil then
					part.set(G, kept[key])
					kept[key] = nil
				end
			end
		end
	end
	-- (its collector let go: the buttons it gave back to the minimap, MelloUI's AddOns group takes them)
	local S = Module("Services")
	if held.mmCollect and S and type(S.ButtonsSoon) == "function" then
		S.ButtonsSoon()
	end
end

function OFA.Held(key)
	return held[key] == true
end

--------------------------------------------------------------------------------
-- Its gear and junk, read (the bag marks, Modules/OneForAllBags.lua; the roll rows, Modules/LootRollWindow.lua)
--------------------------------------------------------------------------------

local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b = pcall(fn, ...)
	if ok then
		return a, b
	end
	return nil
end

function OFA.Option(key)
	local F = OFA.Addon()
	local Q = F and rawget(F, "QoL")
	if type(Q) ~= "table" then
		return nil
	end
	return (Call(Q.Get, key))
end

function OFA.OnWishlist(id)
	local F = OFA.Addon()
	return (F and id and Call(rawget(F, "IsOnWishlist"), id) == true) or false
end

local function Planning(F)
	local who = rawget(F, "Who")
	return type(who) == "table" and Call(who.Active) and true or false
end

function OFA.Wishlist(out)
	out = out or {}
	for i = #out, 1, -1 do
		out[i] = nil
	end
	local F = OFA.Addon()
	if not F or Planning(F) then
		return out
	end
	local list = Call(rawget(F, "Wishlist"))
	if type(list) ~= "table" then
		return out
	end
	for id, on in pairs(list) do
		if on and type(id) == "number" then
			out[#out + 1] = id
		end
	end
	table.sort(out)
	return out
end

-- its Gear Value marks for you now: off while its switch is off or its planner plans for another character
local function Gear(F)
	if not OFA.Option("gearValue") then
		return nil
	end
	local who = rawget(F, "Who")
	if type(who) == "table" and Call(who.Active) then
		return nil
	end
	local GV = rawget(F, "GearValue")
	return type(GV) == "table" and GV or nil
end

function OFA.Upgrade(id, link)
	local F = id and OFA.Addon()
	local GV = F and Gear(F)
	if not GV then
		return nil
	end
	local info = C_Item and C_Item.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant")
	local okI, _, _, _, loc, _, cid, sub = pcall(info, id)
	local slots = rawget(F, "GEAR_LOC_SLOTS")
	if not (okI and loc and type(slots) == "table" and slots[loc]) then
		return nil
	end
	local canUse = rawget(F, "GearCanUse")
	if type(canUse) == "function" and not Call(canUse, loc, cid, sub) then
		return nil
	end
	local getInfo = C_Item and C_Item.GetItemInfo or rawget(_G, "GetItemInfo")
	local okL, _, _, _, _, minLevel = pcall(getInfo, id)
	local level = UnitLevel("player")
	if okL and type(minLevel) == "number" and type(level) == "number" and minLevel > level then
		return nil
	end
	local kind = Call(GV.Change, id, link)
	if kind == "up" or kind == "new" then
		return "up"
	end
	if Call(GV.OtherUp, id, link) then
		return "spec"
	end
	return nil
end

-- (2.1.119; the user, 2026-12-09: "Anything we can do with gear upgrades? Maybe show which items in a dungeon we've
-- starred? Or are upgrades?") OFA.Upgrade for an item you need not hold: the same checks, its level apart -- an
-- upgrade above your level is "later" (Dungeon Info shows it faded). Nil while the game has not loaded the item (its
-- Gear Value has no data yet): asked for, the caller asks again when it comes (GET_ITEM_INFO_RECEIVED)
function OFA.GearMark(id)
	local F = id and OFA.Addon()
	local GV = F and Gear(F)
	if not GV then
		return nil
	end
	local info = C_Item and C_Item.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant")
	local okI, _, _, _, loc, _, cid, sub = pcall(info, id)
	local slots = rawget(F, "GEAR_LOC_SLOTS")
	if not (okI and type(slots) == "table") then
		return nil
	end
	if not (loc and slots[loc]) then
		return false
	end
	local canUse = rawget(F, "GearCanUse")
	if type(canUse) == "function" and not Call(canUse, loc, cid, sub) then
		return false
	end
	local getInfo = C_Item and C_Item.GetItemInfo or rawget(_G, "GetItemInfo")
	local okL, name, _, _, _, minLevel = pcall(getInfo, id)
	if not (okL and name) then
		if C_Item and C_Item.RequestLoadItemDataByID then
			pcall(C_Item.RequestLoadItemDataByID, id)
		end
		return nil
	end
	local kind = Call(GV.Change, id)
	if kind == nil then
		return nil
	end
	local up = (kind == "up" or kind == "new") and "up" or (Call(GV.OtherUp, id) and "spec") or false
	local level = UnitLevel("player")
	if up and type(minLevel) == "number" and type(level) == "number" and minLevel > level then
		return "later"
	end
	return up
end

function OFA.GearGen()
	local F = OFA.Addon()
	local GV = F and Gear(F)
	if not GV then
		return nil
	end
	local gen = rawget(GV, "gen")
	local who = rawget(F, "Who")
	local other = type(who) == "table" and Call(who.Active) and 1 or 0
	return tostring(type(gen) == "number" and gen or 0) .. ":" .. tostring(UnitLevel("player") or 0) .. ":" .. other
end

local BIS_NONE = {}
function OFA.Bis(id)
	local api = id and OFA.Addon() and rawget(_G, "OneForAll_API")
	if type(api) ~= "table" then
		return BIS_NONE
	end
	local list = Call(api.GetBisRank, id)
	if type(list) ~= "table" or #list == 0 then
		return BIS_NONE
	end
	local _, class = UnitClass("player")
	-- your spec: its Gear Value's ("Balance", "Feral Tank"), matched to a list's name as either holds the other
	local F = OFA.Addon()
	local GV = F and rawget(F, "GearValue")
	local spec = type(GV) == "table" and Call(GV.SpecName) or nil
	spec = type(spec) == "string" and spec:lower() or nil
	local out = {}
	for _, e in ipairs(list) do
		if type(e) == "table" and e.class == class and type(e.spec) == "string" and type(e.rank) == "number" then
			local s = e.spec:lower()
			local mine = spec ~= nil and (s == spec or s:find(spec, 1, true) ~= nil or spec:find(s, 1, true) ~= nil)
			out[#out + 1] = { spec = e.spec, rank = e.rank, slot = e.slot, mine = mine }
		end
	end
	table.sort(out, function(a, b)
		if a.mine ~= b.mine then
			return a.mine
		end
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		return a.spec < b.spec
	end)
	return out
end

local listening = false
function OFA.Listen()
	if listening then
		return
	end
	local api = OFA.Addon() and rawget(_G, "OneForAll_API")
	if type(api) ~= "table" or type(api.On) ~= "function" then
		return
	end
	listening = true
	pcall(api.On, "WISHLIST_CHANGED", function(itemID, onList)
		MelloUI:Fire("oneForAll:gear", itemID, onList)
	end)
	pcall(api.OnOptionChanged, "gearValue", function()
		MelloUI:Fire("oneForAll:gear")
	end)
end

function OFA.InSet(link)
	local F = link and OFA.Addon()
	local GV = F and Gear(F)
	return (GV and Call(GV.InSet, link) == true) or false
end

function OFA.IsJunk(id)
	local F = id and OFA.Addon()
	local Q = F and rawget(F, "QoL")
	return (type(Q) == "table" and Call(Q.IsJunk, id) == true) or false
end

--------------------------------------------------------------------------------
-- Its dungeons (Dungeon Info's pages, MelloUI_DungeonInfo/DungeonInfoPanel.lua; the user, 2026-12-08: "at a minimum
-- I'd like to be able to link to the OneForAll Dungeon record next to the Show/Route/Pick up Quests", "the big one is
-- the full quest chains")
--------------------------------------------------------------------------------

-- its own name of the dungeon an instance of Dungeon Info's is: by the boss fights (its DUNGEON_ENCOUNTERS, encounter
-- -> its dungeon's key; the Scarlet Monastery's wings, Dire Maul's and Blackrock Spire's halves share an instance),
-- else the one dungeon of its on that instance map (its DUNGEONS' instanceID); nil when it has none
function OFA.DungeonName(instanceMap, encounters)
	local F = OFA.Addon()
	local list = F and rawget(F, "DUNGEONS")
	if type(list) ~= "table" then
		return nil
	end
	local fights, key = rawget(F, "DUNGEON_ENCOUNTERS"), nil
	if type(fights) == "table" and type(encounters) == "table" then
		for _, id in ipairs(encounters) do
			local e = fights[id]
			if type(e) == "table" and type(e[1]) == "string" then
				key = e[1]
				break
			end
		end
	end
	local onMap, count = nil, 0
	for _, d in ipairs(list) do
		if type(d) == "table" and type(d.name) == "string" then
			if key and d.key == key then
				return d.name
			end
			if instanceMap and d.instanceID == instanceMap then
				onMap, count = d.name, count + 1
			end
		end
	end
	return count == 1 and onMap or nil
end

-- its dungeon page opened (its public API, OneForAll_API.OpenDungeon); false when it has no such page
function OFA.OpenDungeon(name)
	local api = OFA.Addon() and rawget(_G, "OneForAll_API")
	return (name and type(api) == "table" and Call(api.OpenDungeon, name) == true) or false
end

-- its picture (its .toc's IconTexture), for a button that opens it
function OFA.Icon()
	local meta = C_AddOns and C_AddOns.GetAddOnMetadata or rawget(_G, "GetAddOnMetadata")
	local icon = meta and Call(meta, "OneForAll", "IconTexture")
	return type(icon) == "string" and icon ~= "" and icon or nil
end

-- a quest's chain as its list has it (its QUEST_PREREQ_CHAINS: the quests before it, the first first, its breadcrumbs
-- and story lead-ins marked optional): a fresh list { { id, name, optional }, ... }, the quest itself left out; nil
-- when it has none
function OFA.QuestChain(questID)
	local F = questID and OFA.Addon()
	local chains = F and rawget(F, "QUEST_PREREQ_CHAINS")
	local chain = type(chains) == "table" and chains[questID]
	if type(chain) ~= "table" then
		return nil
	end
	local out = {}
	for _, step in ipairs(chain) do
		if type(step) == "table" and type(step.id) == "number" and step.id ~= questID then
			out[#out + 1] = { id = step.id, name = type(step.name) == "string" and step.name or nil,
				optional = step.optional == true }
		end
	end
	return #out > 0 and out or nil
end

-- a step's own line in its list (its QUEST_PREREQ_DETAILS): where it starts ("Name, Zone (x, y)", the place cut off)
-- and its level; nil when it has none
function OFA.QuestStep(questID)
	local F = questID and OFA.Addon()
	local details = F and rawget(F, "QUEST_PREREQ_DETAILS")
	local d = type(details) == "table" and details[questID]
	if type(d) ~= "table" then
		return nil
	end
	local pickup = type(d.pickup) == "string" and d.pickup:gsub("%s*%([%d%.,%s]+%)%s*$", "") or nil
	return { pickup = pickup, level = type(d.level) == "number" and d.level or nil }
end

-- its Map buttons (books, vendors, quest starts ...) on MelloUI's map while it is on, your pin set there; its own
-- function -- the game's map -- in the Gamepad UI, for a place MelloUI's map has not, and for an area, whose outline
-- it draws on the game's map
local function WrapMap()
	local F = rawget(_G, "OneForAll")
	if type(F) ~= "table" then
		return
	end
	local function Ours()
		local M = OFA.Addon() and not MelloUI.Safe.GamepadUI() and Module("Map")
		return M and M.isEnabled and M.ShowPlace and M or nil
	end
	local show, showZone = rawget(F, "ShowOnMap"), rawget(F, "ShowZoneMap")
	if type(show) == "function" then
		F.ShowOnMap = function(self, place, ...)
			local M = type(place) == "table" and not place.area and Ours()
			local x, y = tonumber(M and place.x), tonumber(M and place.y)
			if x and y then
				local map = place.mapID or Call(rawget(F, "FindMapID"), F, place.zone)
				if map and Call(M.ShowPlace, M, map, x / 100, y / 100, MelloUI.Safe.Text(place.label or place.name)) then
					return
				end
			end
			return show(self, place, ...)
		end
	end
	if type(showZone) == "function" then
		F.ShowZoneMap = function(self, zone, ...)
			local M = Ours()
			local map = M and Call(rawget(F, "FindMapID"), F, zone)
			if map and Call(M.ShowZone, M, map) then
				return
			end
			return showZone(self, zone, ...)
		end
	end
end

-- at login every addon is loaded and the modules are on: the holds set once
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
	self:UnregisterAllEvents()
	OFA.Hold()
	WrapMap()
end)
