--------------------------------------------------------------------------------
-- MelloUI - the public API for other addons (2.1.103; the user, 2026-11-29: "how can we make sure that in the future
-- all addons are able to interact with MelloUI?", then "Build stage 1" of docs/plans/public-api.md)
--
-- MelloUI stands its own frames in for the game's (Action Bars 1-8, the unit frames, the group frames). An addon that
-- looks for the game's frames finds hidden ones and misses ours; every case so far got a bridge of its own. This is
-- the one way in for all of them: the global MelloUI_API, documented in API.md at the repo's root.
--
-- Its answers come from the systems that own the frames (one system per job), each registering a source once:
--   PublicAPI.Source(kind, owner, fn)
--     "actions"  fn(add): add(button) for each action button of ours now (OwnActionBars.lua)
--     "units"    fn(unit) -> our frame for `unit` while it stands in, else nil (UnitFramesOwn.lua)
--     "groups"   fn(add): add(frame, kind) for each group frame of ours ("party" / "raid": MelloUI_GroupFrames)
--     "standin"  fn(name) -> ours standing in for the game's global `name`, else nil (OwnBars.lua, UnitFramesOwn.lua)
--     "bags"     fn(add): add(button, bag, slot, view) for each item button of ours ("bags" / "bank": BagWindow.lua)
--   PublicAPI.Changed(event)   a source's frames changed: the addons' callbacks run on the next frame, once
-- The suite's f124/publicapi checks that a file making a named secure button of ours registers a source (or says why
-- other addons have nothing to draw on there): new frames cannot be forgotten.
--
-- Nothing at login: tables and three bus listeners; lists are made per ask; a change with no callback costs nothing.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Safe = MelloUI.Safe
local Finite, Text = Safe.Finite, Safe.Text

local P = { sources = { actions = {}, units = {}, groups = {}, standin = {}, bags = {} }, callbacks = {}, waiting = {} }
MelloUI.PublicAPI = P

P.EVENTS = { ACTION_BUTTONS_CHANGED = true, UNIT_FRAMES_CHANGED = true, GROUP_FRAMES_CHANGED = true,
	BAG_BUTTONS_CHANGED = true }
P.UNITS = { "player", "target", "targettarget", "focus", "focustarget", "pet" }

-- a source of `kind` from `owner` (again: the old one replaced)
function P.Source(kind, owner, fn)
	local list = P.sources[kind]
	if not list or type(fn) ~= "function" or owner == nil then
		return false
	end
	for _, s in ipairs(list) do
		if s.owner == owner then
			s.fn = fn
			return true
		end
	end
	list[#list + 1] = { owner = owner, fn = fn }
	return true
end

-- each source of `kind` asked in turn (a raising one skipped: it never takes the others with it)
local function Each(kind, ...)
	local out
	for _, s in ipairs(P.sources[kind]) do
		local ok, v = pcall(s.fn, ...)
		if ok and v ~= nil then
			out = v
			break
		end
	end
	return out
end

-- a button's action slot now: its page and ID as the game's CalculateAction reads them (a display button: the slot it
-- shows); none: nil and "empty-slot"
function P.ActionSlot(button)
	local slot
	local calc = type(button) == "table" and button.CalcAction
	if type(calc) == "function" then
		local ok, v = pcall(calc, button)
		slot = ok and Finite(v) or nil
	end
	slot = slot or Finite(type(button) == "table" and button.action or nil)
	if slot and slot > 0 then
		return slot
	end
	return nil, "empty-slot"
end

function P.ActionButtons()
	local out, seen = {}, {}
	local function add(b)
		if type(b) == "table" and not seen[b] then
			seen[b] = true
			out[#out + 1] = b
		end
	end
	for _, s in ipairs(P.sources.actions) do
		pcall(s.fn, add)
	end
	return out
end

-- a frame's part by its keys, as the game's frames keep them (ours copy the game's: PlayerFrameContent... HealthBar)
local function Path(f, ...)
	local cur = f
	for i = 1, select("#", ...) do
		if type(cur) ~= "table" then
			return nil
		end
		cur = rawget(cur, (select(i, ...)))
	end
	return cur
end

local function Parts(f)
	local health = Path(f, "healthBar") or Path(f, "HealthBar")
		or Path(f, "PlayerFrameContent", "PlayerFrameContentMain", "HealthBarsContainer", "HealthBar")
		or Path(f, "TargetFrameContent", "TargetFrameContentMain", "HealthBarsContainer", "HealthBar")
		or Path(f, "HealthBarContainer", "HealthBar") or Path(f, "HealthBarsContainer", "HealthBar")
	local power = Path(f, "powerBar") or Path(f, "ManaBar")
		or Path(f, "PlayerFrameContent", "PlayerFrameContentMain", "ManaBarArea", "ManaBar")
		or Path(f, "TargetFrameContent", "TargetFrameContentMain", "ManaBar")
		or Path(f, "ManaBarContainer", "ManaBar")
	local portrait = Path(f, "Portrait") or Path(f, "PlayerFrameContainer", "PlayerPortrait")
		or Path(f, "TargetFrameContainer", "Portrait") or Path(f, "portrait")
	return health, power, portrait
end
P.Parts = Parts

function P.UnitFrame(unit)
	if type(unit) ~= "string" then
		return nil
	end
	local f = Each("units", unit)
	if type(f) ~= "table" then
		return nil
	end
	return f, Parts(f)
end

function P.GroupFrames()
	local out, seen = {}, {}
	local function add(f, kind)
		if type(f) ~= "table" or seen[f] then
			return
		end
		seen[f] = true
		local okV, visible = pcall(f.IsVisible, f)
		local okU, unit = pcall(rawget(_G, "SecureButton_GetUnit"), f)
		unit = okU and Text(unit) or nil
		if okV and visible == true and unit then
			local health, power = Parts(f)
			out[#out + 1] = { unit = unit, frame = f, healthBar = health, powerBar = power, kind = kind }
		end
	end
	for _, s in ipairs(P.sources.groups) do
		pcall(s.fn, add)
	end
	return out
end

-- the shown item buttons of MelloUI's bag window and bank: { button, bag, slot, view } (the game's
-- ContainerFrameItemButtonTemplate: GetBagID / GetID read as on the game's)
function P.BagButtons()
	local out, seen = {}, {}
	local function add(b, bag, slot, view)
		if type(b) ~= "table" or seen[b] then
			return
		end
		seen[b] = true
		local okV, visible = pcall(b.IsVisible, b)
		bag, slot = Finite(bag), Finite(slot)
		if okV and visible == true and bag and slot and slot > 0 then
			out[#out + 1] = { button = b, bag = bag, slot = slot, view = view }
		end
	end
	for _, s in ipairs(P.sources.bags) do
		pcall(s.fn, add)
	end
	return out
end

function P.StandIn(nameOrFrame)
	local name = nameOrFrame
	if type(nameOrFrame) == "table" then
		local ok, n = pcall(nameOrFrame.GetName, nameOrFrame)
		name = ok and Text(n) or nil
	end
	if type(name) ~= "string" or name == "" then
		return nil
	end
	return Each("standin", name)
end

function P.IsOn(part)
	if part == "actions" then
		return #P.ActionButtons() > 0
	elseif part == "unitframes" then
		for _, unit in ipairs(P.UNITS) do
			if Each("units", unit) then
				return true
			end
		end
		return false
	elseif part == "groupframes" then
		return #P.GroupFrames() > 0
	elseif part == "bags" then
		return #P.BagButtons() > 0
	end
	return false
end

-- the addons' callbacks: [event] = { { owner, fn } } in the order registered; run on the next frame after a change, once
local function Run()
	local waiting = P.waiting
	P.waiting = {}
	P.soon = false
	for event in pairs(waiting) do
		for _, c in ipairs(P.callbacks[event] or {}) do
			local ok, err = pcall(c.fn, event)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end
end

function P.Changed(event)
	local list = P.callbacks[event]
	if not (list and #list > 0) then
		return
	end
	P.waiting[event] = true
	if not P.soon then
		P.soon = true
		C_Timer.After(0, Run)
	end
end

function P.RegisterCallback(owner, event, fn)
	if owner == nil or not P.EVENTS[event] or type(fn) ~= "function" then
		return false
	end
	local list = P.callbacks[event] or {}
	P.callbacks[event] = list
	for _, c in ipairs(list) do
		if c.owner == owner then
			c.fn = fn
			return true
		end
	end
	list[#list + 1] = { owner = owner, fn = fn }
	return true
end

function P.UnregisterCallback(owner, event)
	for e, list in pairs(P.callbacks) do
		if event == nil or e == event then
			for i = #list, 1, -1 do
				if list[i].owner == owner then
					table.remove(list, i)
				end
			end
		end
	end
end

-- the frames' own bus: ours built again, come or gone
MelloUI:On("ownbars", function(part)
	if part == "actions" then
		P.Changed("ACTION_BUTTONS_CHANGED")
	end
end, "PublicAPI")
MelloUI:On("ownbars:padslots", function() P.Changed("ACTION_BUTTONS_CHANGED") end, "PublicAPI: controller slots")
MelloUI:On("units", function() P.Changed("UNIT_FRAMES_CHANGED") end, "PublicAPI: unit frames")
MelloUI:On("groupframes", function(what)
	if what == "layout" or what == "game" then
		P.Changed("GROUP_FRAMES_CHANGED")
	end
end, "PublicAPI: group frames")
MelloUI:On("bagwindow", function(shown)
	if shown then
		P.Changed("BAG_BUTTONS_CHANGED")
	end
end, "PublicAPI: bag window")

-- the global, read-only to others (its functions the ones above; the version of this contract)
local API = {
	API_VERSION = 1,
	IsOn = P.IsOn,
	StandIn = P.StandIn,
	ActionButtons = P.ActionButtons,
	ActionSlot = P.ActionSlot,
	UnitFrame = P.UnitFrame,
	GroupFrames = P.GroupFrames,
	BagButtons = P.BagButtons,
	RegisterCallback = P.RegisterCallback,
	UnregisterCallback = P.UnregisterCallback,
}
function API.GetAddonVersion()
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	local ok, v = pcall(get, "MelloUI", "Version")
	return ok and Text(v) or nil
end
rawset(_G, "MelloUI_API", setmetatable({}, {
	__index = API,
	__newindex = function() error("MelloUI_API is read-only", 2) end,
	__metatable = false,
}))
