--------------------------------------------------------------------------------
-- MelloUI Map - the quest givers without Questie
--
-- With Questie its own givers and turn-ins stand on this map (MapAddonPins). With its quest data alone (QuestieDB,
-- brought by another quest addon: MelloUI.QuestSource.Alone) nobody marks a giver here, so this map does: every giver
-- of a quest you can take now, by the Quest List's own rules (QL.Eligible, QL.Closed, QL.Unmet, its hidden quests),
-- without the grey ones and the seasonal ones. The turn-ins are the game's points (MapObjectives, QO.Game).
--
-- Thousands of quests are asked, so a pass takes T.STEP_MS a frame while the map shows; the marks of the pass before
-- stay until it is through. Nothing runs with the map closed, with Questie, or with the Quest List off.
--
--   Givers.Init(pins)        the layer made (the window's first open)
--   Givers.Open() / Close()  the window shown (a new pass) / hidden
--   Givers.Tick()            the window's OnUpdate
--   Givers.Changed()         the quest log changed: a new pass if what the marks show moved
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Map (MapGivers)")
local W = MelloUI.Widgets
local ipairs, pairs, type = ipairs, pairs, type

local Givers = {}
ns.Givers = Givers

local T = {
	LAYER = "quests_own",
	FROM = 2.5,       -- from a zone's zoom on, as Questie's givers
	SIZE = 20,
	STEP_MS = 2,      -- at most this many ms a frame
	SETTLE = 0.5,     -- s after a change of the log (its burst)
}
Givers.T = T

local S = { pins = nil, shown = false, dirty = false, at = nil, pass = nil, sums = {} }
Givers.S = S

-- the Quest List with its rows indexed, while this map marks the givers; else nil
local function QuestList()
	local QS, QL = MelloUI.QuestSource, rawget(MelloUI, "QuestList")
	if not (QS and QS.Alone and QS.Alone()) or type(QL) ~= "table" then
		return nil
	end
	return QL.M and QL.M.isEnabled and QL.byZone and QL or nil
end

-- the game's grey for a quest too low to be worth it
local function Grey(QL, row)
	local r, g, b = QL.DifficultyColor(row[QL.F_LEVEL])
	return r == g and g == b
end

local function Available(QL, row, level)
	local id = row[QL.F_ID]
	return row[QL.F_REQ] <= level and (row[QL.F_EVENT] or 0) == 0 and not QL.IsItemStart(row) and QL.StartShown(row)
		and not Grey(QL, row) and not QL.IsCompleted(id) and not QL.IsOnQuest(id) and not QL.IsHidden(id)
		and QL.Eligible(row) and not QL.Unmet(row)
end
Givers.Available = Available

local function Tip(tip, pin)
	local QL, g = QuestList(), pin.data
	if not QL then
		return
	end
	QL.TipTitle(tip, g.giver ~= "" and g.giver or W.Tr("Quest giver"), g.npc and "friend" or nil)
	for _, row in ipairs(g.rows) do
		tip:AddLine(("%s (%d)"):format(row[QL.F_TITLE], row[QL.F_LEVEL]), QL.DifficultyColor(row[QL.F_LEVEL]))
	end
	QL.TipLine(tip, W.Tr("Click: waypoint") .. "   " .. W.Tr("Alt-click: hide"), "pinHint")
end

local function Click(pin, button)
	local QL, g = QuestList(), pin.data
	if not QL or button ~= "LeftButton" then
		return
	end
	if IsAltKeyDown() then
		for _, row in ipairs(g.rows) do
			QL.SetHidden(row[QL.F_ID], true)
		end
		MelloUI:PlayUISound("option_off")
		if QL.Panel and QL.Panel.Update then
			QL.Panel:Update()
		end
		S.pins:Remove(T.LAYER, pin.key)
		S.pins:Lay()
		S.dirty = true
		return
	end
	local set, chimed = QL.SetWaypoint(g.rows[1])
	if set and not chimed then
		MelloUI:PlayUISound("waypoint_set")
	end
end

local SPEC = { atlas = MelloUI.QuestieLook.ICONS.available.atlas, size = T.SIZE, fillTip = Tip, click = Click, sub = 2 }

local function Finish(QL, groups)
	local pins = S.pins
	pins:Clear(T.LAYER)
	for key, g in pairs(groups) do
		table.sort(g.rows, QL.ByLevel)
		local pin = pins:SetAt(T.LAYER, key, g.map, g.x, g.y, SPEC)
		if pin then
			pin.data = g
		end
	end
	pins:Lay()
end

-- a stretch of the pass: the rows asked, the givers gathered by where they stand
local function Step(QL, p)
	local maps = rawget(_G, "MelloUI_AreaMaps") or {}
	local t0 = debugprofilestop()
	while p.i <= #p.rows do
		local row = p.rows[p.i]
		p.i = p.i + 1
		local zone, x, y = row[QL.F_GIVERZONE], row[QL.F_X], row[QL.F_Y]
		local map = maps[zone]
		if map and (x ~= 0 or y ~= 0) and Available(QL, row, p.level) then
			local key = ("%d:%.1f:%.1f:%s"):format(zone, x, y, row[QL.F_GIVER])
			local g = p.groups[key]
			if not g then
				g = { giver = row[QL.F_GIVER], npc = (row[QL.F_NPC] or 0) ~= 0, map = map, x = x / 100, y = y / 100, rows = {} }
				p.groups[key] = g
			end
			g.rows[#g.rows + 1] = row
		end
		if debugprofilestop() - t0 >= T.STEP_MS then
			return
		end
	end
	S.pass = nil
	Finish(QL, p.groups)
end

function Givers.Tick()
	local layer = S.pins and S.pins.layers[T.LAYER]
	if not (S.shown and layer and layer.on) or not (S.dirty or S.at or S.pass) then
		return
	end
	local QL = QuestList()
	if not QL then
		return
	end
	if S.at and GetTime() >= S.at then
		S.at = nil
		if QL.QuestsMoved(S.sums) ~= false then
			S.dirty = true
		end
	end
	if S.dirty then
		S.dirty = false
		local data = QL.Data()
		S.pass = { rows = type(data) == "table" and data.quests or {}, i = 1, groups = {},
			level = QL.Plain(UnitLevel("player")) or 60 }
	end
	if S.pass then
		Step(QL, S.pass)
	end
end

function Givers.Changed()
	if S.shown then
		S.at = S.at or GetTime() + T.SETTLE
	end
end

-- a quest hidden or shown again in the Quest List
local function Watch()
	local QL = QuestList()
	if S.watched or not (QL and QL.RefreshPins) then
		return
	end
	S.watched = true
	Perf.hooksecurefunc(QL, "RefreshPins", function()
		S.dirty = true
	end)
end

function Givers.Open()
	S.shown, S.dirty = true, true
	Watch()
end

function Givers.Close()
	S.shown, S.pass, S.at = false, nil, nil
end

function Givers.Init(pins)
	S.pins = pins
	pins:Layer(T.LAYER, ns.Layers.T.ORDER.quests, { minZ = T.FROM })
end
