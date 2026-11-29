--------------------------------------------------------------------------------
-- MelloUI - our action buttons for the addons that draw on action buttons: ManaRise (2.1.71; the user, 2026-11-22:
-- "manarise addon full compatibility") and DoesItDiePlus (2.1.103, below): one list of ours (MR.Buttons, MR.Slot)
--
-- ManaRise (Natetrix, CurseForge; All Rights Reserved: nothing of it copied, only its public calls used) fills the
-- icons of the game's action buttons -- and of the bar addons it knows (Bartender4, Dominos, ElvUI, EllesmereUI) --
-- with the mana, rage, energy or focus their spells need, and flashes them once castable. While MelloUI's Action
-- Bars 1-8 are MelloUI's own buttons (Modules/OwnActionBars.lua) it never finds them: the game's buttons it fills
-- are hidden under ours. Its one call for other bar addons, ManaRise_RegisterBarAddon(def), takes ours:
--   name     "MelloUI" (its /mr status and /mr scan name it so)
--   buttons  our buttons now (MR.Buttons): Action Bars 1-8 while they are ours, and the controller bars' picture
--            buttons (Modules/OwnPadBars.lua) while those show -- read again at each of its discovers
--   slot     each one's own action slot (MR.Slot): a button's page and ID (B.CalcAction), a picture button's slot
-- and ManaRise_RefreshBarAddons() whenever ours are built again (the bus 'ownbars' "actions", 'ownbars:padslots'):
-- it looks for new buttons out of a fight (its own rule). It re-reads every slot on the page, bonus bar, form and
-- slot events that page our bars too. Its fill is its own frames on our buttons, under their cooldowns and texts,
-- clipped by their icon masks; nothing of ours is written by it, nor anything of its by us.
-- The Addons page's switch (Use with MelloUI, Core/Integrations.lua): off, ours are never registered (from the next
-- /reload: a registration stays for the session). Nothing at login but a look at its call (PLAYER_LOGIN).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("ManaRise compatibility")

local MR = { NAME = "MelloUI", registered = false }
MelloUI.ManaRiseCompat = MR   -- (the tests, the Addons page's part check)

-- our buttons now and each one's action slot: the public API's (2.1.103, Core/PublicAPI.lua -- MelloUI_API's
-- ActionButtons and ActionSlot, fed by OwnActionBars.lua): Action Bars 1-8's while ours stand in, the controller
-- bars' display buttons while those show; a fresh list each ask (ManaRise asks at its discovers, out of a fight)
-- (the API missing -- a /reload after an update made while the game runs cannot open its new file: none until a restart)
function MR.Buttons()
	return MelloUI.PublicAPI and MelloUI.PublicAPI.ActionButtons() or {}
end

function MR.Slot(button)
	if not MelloUI.PublicAPI then
		return nil, "empty-slot"
	end
	return MelloUI.PublicAPI.ActionSlot(button)
end

-- registered once (true: it took ours); never while the Addons page's switch is off or ManaRise is not there
function MR.Register()
	if MR.registered then
		return true
	end
	local I = MelloUI.Integrations
	if I and I.Use and not I.Use("ManaRise") then
		return false
	end
	local reg = rawget(_G, "ManaRise_RegisterBarAddon")
	if type(reg) ~= "function" then
		return false
	end
	local ok, done = pcall(reg, { name = MR.NAME, buttons = MR.Buttons, slot = MR.Slot })
	MR.registered = ok and done == true
	return MR.registered
end

-- ours built again (or ManaRise just loaded): registered if not yet, then told to look for them
function MR.Refresh()
	if not MR.Register() then
		return
	end
	local refresh = rawget(_G, "ManaRise_RefreshBarAddons")
	if type(refresh) == "function" then
		pcall(refresh)
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")
Perf.SetScript(events, "OnEvent", function(_, event, addon)
	if event == "PLAYER_LOGIN" then
		events:UnregisterEvent("PLAYER_LOGIN")
		MR.Refresh()
	elseif addon == "ManaRise" then
		MR.Refresh()
	end
end)
MelloUI:On("ownbars", function(part)
	if part == "actions" then
		MR.Refresh()
	end
end, "ManaRise compatibility")
MelloUI:On("ownbars:padslots", MR.Refresh, "ManaRise compatibility: controller slots")

--------------------------------------------------------------------------------
-- DoesItDiePlus (2.1.103; Wolvegrimm on Discord: "since you added manarise, think you could let DoesItDiePlus also
-- write over your Action Bars? It is nice to see the numbers in a clear way before you cast!")
--
-- DoesItDiePlus (Aryo, CurseForge; its folder UsefulPlatesAndTooltips; GPL-3.0-or-later: nothing of it copied, only
-- its public API used, API.md) draws its damage and healing numbers, its Trigger Glow and its range dimming on the
-- game's action buttons and the bar addons it knows (Bartender4, ElvUI, EllesmereUI, DaylightUI); MelloUI's own it
-- never finds. Its Frames API takes them: UsefulPlatesAndTooltips_API.Get("Frames").RegisterActionButtonSource(owner,
-- fn), fn(add) calling add(button, slotFn) for every button of ours now -- the same list and slots as ManaRise's
-- (MR.Buttons, MR.Slot). It gathers the buttons when a source registers, so ours are registered again (the same
-- owner: the old one replaced) whenever they are built again. Its labels and glows are its own regions on our
-- buttons (it writes no field on them); nothing of ours is written by it, nor anything of its by us.
-- The Addons page's switch (Use with MelloUI): off, ours are never handed over (from the next /reload).
--------------------------------------------------------------------------------
local DIDP = { NAME = "MelloUI", registered = false }
MelloUI.DoesItDiePlusCompat = DIDP   -- (the tests, the Addons page's part check)

-- its Frames API, or nil (not loaded, or an older one without it)
function DIDP.Frames()
	local api = rawget(_G, "UsefulPlatesAndTooltips_API")
	local get = type(api) == "table" and rawget(api, "Get")
	if type(get) ~= "function" then
		return nil
	end
	local ok, frames = pcall(get, "Frames")
	if ok and type(frames) == "table" and type(frames.RegisterActionButtonSource) == "function" then
		return frames
	end
	return nil
end

-- its source: every button of ours now, each with its slot (asked at its gathering, out of the per-frame path)
local function Source(add)
	for _, b in ipairs(MR.Buttons()) do
		add(b, MR.Slot)
	end
end

-- (2.1.103, the public API's next stage: docs/plans/public-api.md) its cast prediction, DoT marks, shields and heal
-- prediction on MelloUI's own unit frames, group frames and mana bar: its unit, group and power bar sources, answered
-- from the public API (MelloUI_API.UnitFrame / GroupFrames: nil while the game's own frame is in use, so it falls back
-- to its own search). It asks them as it draws.
-- (the API missing -- a /reload after an update made while the game runs cannot open its new file -- nothing)
function DIDP.UnitSource(unit)
	local api = MelloUI.PublicAPI and MelloUI.PublicAPI.UnitFrame
	if not api then
		return nil
	end
	local f, health, _, portrait = api(unit)
	if f then
		return f, health, portrait
	end
	return nil
end

function DIDP.GroupSource(out)
	local api = MelloUI.PublicAPI and MelloUI.PublicAPI.GroupFrames
	if not api then
		return out
	end
	for _, e in ipairs(api()) do
		out[#out + 1] = { unit = e.unit, bar = e.healthBar, host = e.frame, kind = e.kind }
	end
	return out
end

function DIDP.PowerSource(unit)
	local api = MelloUI.PublicAPI and MelloUI.PublicAPI.UnitFrame
	if not api then
		return nil
	end
	local f, _, power = api(unit or "player")
	return f and power or nil
end

-- handed over now (again: it gathers ours afresh); never while the Addons page's switch is off or it is not there
function DIDP.Register()
	local I = MelloUI.Integrations
	if I and I.Use and not I.Use("DoesItDiePlus") then
		return false
	end
	local frames = DIDP.Frames()
	if not frames then
		return false
	end
	local ok = pcall(frames.RegisterActionButtonSource, DIDP.NAME, Source)
	-- (2.1.103) the unit, group and power bar sources (an older one without them: the buttons alone)
	for _, reg in ipairs({ { "RegisterUnitFrameSource", DIDP.UnitSource }, { "RegisterGroupFramesSource", DIDP.GroupSource },
		{ "RegisterPowerBarSource", DIDP.PowerSource } }) do
		if type(frames[reg[1]]) == "function" then
			pcall(frames[reg[1]], DIDP.NAME, reg[2])
		end
	end
	DIDP.registered = DIDP.registered or ok
	return ok
end

local didpEvents = CreateFrame("Frame")
didpEvents:RegisterEvent("PLAYER_LOGIN")
didpEvents:RegisterEvent("ADDON_LOADED")
Perf.SetScript(didpEvents, "OnEvent", function(_, event, addon)
	if event == "PLAYER_LOGIN" then
		didpEvents:UnregisterEvent("PLAYER_LOGIN")
		DIDP.Register()
	elseif addon == "UsefulPlatesAndTooltips" or addon == "DoesItDiePlus" then
		DIDP.Register()
	end
end)
MelloUI:On("ownbars", function(part)
	if part == "actions" and DIDP.registered then
		DIDP.Register()
	end
end, "DoesItDiePlus compatibility")
MelloUI:On("ownbars:padslots", function()
	if DIDP.registered then
		DIDP.Register()
	end
end, "DoesItDiePlus compatibility: controller slots")
