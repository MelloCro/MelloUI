--------------------------------------------------------------------------------
-- MelloUI - Tweaks
--
-- Small quality of life switches:
--   * hide the micro menu (character / spellbook / ... buttons)
--   * hide the bag bar (the bag slots then dock under the open bag window,
--     with or without Combine Bags, so bags can still be equipped and removed)
--   * the bag bar's fold: the game's arrow beside the backpack folds the bag
--     slots away and brings them back (the game's own expandBagBar setting)
--   * world text scale (floating combat text / damage numbers)
--   * (0.22.0) the split box: the mouse wheel moves its amount, a ½ button halves the stack
--   * (one look, D3) Quality Gems and Grey Out Junk on every bag, bank and guild
--     bank slot, dressed or not (MelloUI.ItemGems, below)
--
-- Hidden frames are re-parented to an invisible frame instead of calling Hide(),
-- so Blizzard code that calls Show() on them cannot bring them back. While Edit
-- Mode is active they are shown again so their layout can still be changed.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Area = MelloUI.Area   -- (2.1.6: the level badge's roll on the player frame, the XP bar's light: their areas')
local Perf = MelloUI.Perf:Scope("Tweaks")
local hooksecurefunc, C_Timer = Perf.hooksecurefunc, Perf.C_Timer
local Num = MelloUI.Safe.Number
local W = MelloUI.Widgets

-- (fr-18) the game's frame by its global name, or MelloUI's own standing in for it (the bag bar and its buttons, the
-- status bars: MelloUI.OwnBars, Modules/OwnBars.lua)
local function OwnG(name)
	local OB = MelloUI.OwnBars
	local own = OB and OB.Frame(name)
	if own then
		return own
	end
	return _G[name]
end

-- MelloUI's bag buttons are secure: defer changes to them until combat ends. Returns true if deferred.
local function BagsLater(fn, key)
	if not InCombatLockdown() then
		return false
	end
	local pack = OwnG("MainMenuBarBackpackButton")
	local ok, protected = pcall(function()
		return pack ~= nil and pack:IsProtected()
	end)
	if ok and protected then
		MelloUI.Kit:WhenOutOfCombat(fn, key)
		return true
	end
	return false
end

-- (the same, for a reader that took the game's frame with rawget)
local function OwnRaw(name)
	local OB = MelloUI.OwnBars
	return (OB and OB.Frame(name)) or rawget(_G, name)
end

-- (0.19.9) the bars' and the buffs' layouts (below, after the module): the
-- options' get / missing / set ask it (the registration names nothing else
-- of the file's: its choices are written in it)
local Layout = {}

local M = MelloUI:RegisterModule("Tweaks", {
	title = "Tweaks",
	desc = "Hide the micro menu and bag bar, and scale the floating combat text.",
	icon = "Interface\\Icons\\INV_Misc_Wrench_01",
	flavour = "Small knobs with a big effect. Hide what you never click, scale what you never see.",
	tweak = { label = "Tweaks", desc = "", order = 15, always = true },
	keep = { "savedWorldTextScale", "menuTipShown", "keptCVars" },   -- the player's own text scale and (2.1.117) game settings to give back, a one-time tip: never in a profile
	defaults = {
		hideMicroMenu = false,
		hideBagBar = false,
		bagSlotsOnBags = true,
		bagBarFold = true,
		-- (2.1.41) MelloUI's own line under the minimap (Core/Coords.lua); the game's own line is always hidden
		-- (HIDE_ALWAYS). Took the place of Hide Minimap Coordinates: a saved off of that carried (Core.lua's merges)
		minimapCoords = false,
		worldTextScale = 1,
		chatNotices = true,
		-- the on-screen notice's (Core/Notice.lua reads them, Tweaks on or off)
		noticeOnScreen = true,
		noticeToChat = false,
		noticeOutline = false,
		noticeSounds = true,
		-- (0.16.0: one Text Shade for the zone text, the centre texts and the
		-- Route's arrow and marker; Core/Notice.lua, Core/CentreText.lua and
		-- Modules/Route.lua read it as saved)
		textShade = true,
		menuTipShown = false,
		-- (0.19.9: the bar the Bar Layout rows set; their values and the Buff
		-- Layout rows' are the game's or Buffs & Debuffs', never kept here)
		barLayoutBar = 1,
		-- (0.22.0) the split box's mouse wheel and ½ button
		splitWheel = true,
		splitHalf = true,
		craftSeveral = true,   -- (2.1.108: Create Several, the professions window's count for a recipe without reagents)
		-- (one look, D3: Backpack Kit's until then; Core.lua's MergeSettings
		-- carries a saved off) the item slots' quality gems and junk grey
		qualityGems = true,
		greyJunk = true,
		-- (one look C13b: Unit Frames' until then, under Unit Frame Tweaks;
		-- Core.lua's MergeSettings carries a saved off) Level Up and XP Gain
		levelUp = true,
		levelCard = true,
		xpGain = true,
		questXP = true,   -- (2.1.116: Quest XP)
		repGain = true,
		-- (2.1.117: Duels, Faster Auto Loot, Screen Effects, Game Popups -- the user's Leatrix Plus list; "Some on")
		blockDuels = false,
		duelGuild = true,
		duelCommunities = true,
		fastLoot = false,
		weatherOn = false, weather = 3,
		cameraZoomOn = false, cameraZoom = 2.6,
		viewDistanceOn = false, viewDistance = 1000,
		terrainDistanceOn = false, terrainDistance = 2000,
		grassDistanceOn = false, grassDistance = 140,
		grassDensityOn = false, grassDensity = 64,
		particlesOn = false, particles = 100,
		noDrunkHaze = false,
		hideTalentAlert = false,
		hideBagAlert = false,
	},
	options = {
		{ type = "header", name = "Hide Frames" },
		{ type = "toggle", key = "hideMicroMenu", name = "Hide Micro Menu",
		  desc = "Hides the micro menu. It shows in Edit Mode." },
		{ type = "toggle", key = "hideBagBar", name = "Hide Bag Bar",
		  desc = "Hides the bag bar. Your bag keys still work; it shows in Edit Mode." },
		-- (2.1.41; players: "Enable Map and minimap Coordinates"; the user's pick A of coords_sketch)
		{ type = "toggle", key = "minimapCoords", name = "Minimap Coordinates",
		  desc = "Your coordinates under the minimap, and the mouse's while it is over the minimap." },
		{ type = "toggle", key = "bagSlotsOnBags", parent = "hideBagBar", name = "Bag Slots On Bag Window",
		  desc = "With the bag bar hidden, the bag slots show under the bag window, so you can still swap bags." },
		{ type = "toggle", key = "bagBarFold", name = "Collapse Arrow",
		  desc = "An arrow beside the backpack folds the bag slots away." },
		{ type = "header", name = "Chat" },
		{ type = "toggle", key = "chatNotices", name = "Chat Notices",
		  desc = "MelloUI's own lines in the chat, like hints and learned entrances. Replies to commands always show." },
		{ type = "header", name = "Notices" },
		{ type = "toggle", key = "noticeOnScreen", name = "On-screen Notices",
		  desc = "A short line near the top of the screen when MelloUI has news, like a route set or finished. Move it in Edit Layout." },
		{ type = "toggle", key = "noticeToChat", parent = "noticeOnScreen", name = "Send To Chat Instead",
		  desc = "The notices go to the chat instead of the screen." },
		{ type = "toggle", key = "noticeSounds", parent = "noticeOnScreen", name = "Notice Sounds",
		  desc = "A short chime with each notice." },
		{ type = "toggle", key = "textShade", name = "Text Shade",
		  desc = "A soft dark shadow behind on-screen text (zone names, messages, names on unit frames and nameplates, chat tags on parchment), so it stays readable on bright ground." },
		-- (not under On-screen Notices: it sets the zone text's and the
		-- centre texts' outline too, which show with the notices off)
		{ type = "toggle", key = "noticeOutline", name = "Outlined Text",
		  desc = "An outline on MelloUI's on-screen text: notices, Combat Text, Gains and, with Text Shade on, the zone text and the messages in the middle of the screen. Off: soft text on a dark shadow." },
		{ type = "header", name = "Combat Text" },
		{ type = "slider", key = "worldTextScale", name = "Game Damage Numbers Size", min = 0.5, max = 3, step = 0.1,
		  format = function(v) return string.format("%.1fx", v) end, search = "world text scale numbers over enemies",
		  desc = "The size of the game's own damage numbers over enemies (Combat Damage Style: Game)." },
		-- (0.19.9, L1 of keybind_layout_sketch: Action Bars > Bars > Layout)
		{ type = "header", name = "Bar Layout" },
		{ type = "dropdown", key = "barLayoutBar", name = "Which Bar", values = {
			{ value = 1, label = "Action Bar 1" }, { value = 2, label = "Action Bar 2" },
			{ value = 3, label = "Action Bar 3" }, { value = 4, label = "Action Bar 4" },
			{ value = 5, label = "Action Bar 5" }, { value = 6, label = "Action Bar 6" },
			{ value = 7, label = "Action Bar 7" }, { value = 8, label = "Action Bar 8" },
			{ value = 11, label = "Stance Bar" }, { value = 12, label = "Pet Bar" } },
		  desc = "The bar the rows below set: its rows, icons, icon size and padding. MelloUI's own action bars change at once; the stance and pet bars (and the game's bars with UI Modifications off) are saved into your active Edit Mode layout once you let a slider go, and show after a /reload." },
		{ type = "slider", key = "barRows", name = "Rows", min = 1, max = 4, step = 1,
		  get = function(db) return Layout.BarGet(db, "barRows") end, missing = function() return Layout.BarMissing("barRows") end,
		  search = "bar rows columns",
		  desc = "How many rows the bar's buttons stand in." },
		{ type = "slider", key = "barIcons", name = "Icons", min = 6, max = 12, step = 1,
		  get = function(db) return Layout.BarGet(db, "barIcons") end, missing = function() return Layout.BarMissing("barIcons") end,
		  search = "bar buttons count",
		  desc = "How many of the bar's buttons show." },
		{ type = "slider", key = "barIconSize", name = "Icon Size", min = 50, max = 200, step = 10,
		  format = function(v) return string.format("%d%%", v) end,
		  get = function(db) return Layout.BarGet(db, "barIconSize") end, missing = function() return Layout.BarMissing("barIconSize") end,
		  search = "bar button size scale",
		  desc = "The size of the bar's buttons. 100% is the game's size." },
		{ type = "slider", key = "barPadding", name = "Padding", min = 2, max = 10, step = 1,
		  get = function(db) return Layout.BarGet(db, "barPadding") end, missing = function() return Layout.BarMissing("barPadding") end,
		  search = "bar button spacing gap",
		  desc = "The space between the bar's buttons." },
		{ type = "shape", key = "barShape", name = "The Bar's Shape",
		  get = function(db) return Layout.BarShape(db) end, missing = function() return Layout.BarMissing() end,
		  desc = "A preview of the bar's layout." },
		-- (0.19.9: Unit Frames > Buffs & Debuffs > Layout, the player's: MelloUI's
		-- own buff rows while they show, else the game's buff and debuff bars
		-- in the Edit Mode layout -- one set of rows for both)
		{ type = "header", name = "Buff Layout" },
		{ type = "slider", key = "buffSize", name = "Icon Size", min = 15, max = 60, step = 1,
		  get = function(db) return Layout.BuffGet("buffSize") end, missing = function() return Layout.BuffMissing("buffSize") end,
		  search = "buffs debuffs aura size",
		  desc = "The size of your buff and debuff icons. The game's own bar changes after a /reload." },
		{ type = "slider", key = "buffSpacing", name = "Spacing", min = 5, max = 15, step = 1,
		  get = function(db) return Layout.BuffGet("buffSpacing") end, missing = function() return Layout.BuffMissing("buffSpacing") end,
		  search = "buffs debuffs aura padding gap",
		  desc = "The space between your buff and debuff icons." },
		{ type = "slider", key = "buffPerRow", name = "Per Row", min = 2, max = 32, step = 1,
		  get = function(db) return Layout.BuffGet("buffPerRow") end, missing = function() return Layout.BuffMissing("buffPerRow") end,
		  search = "buffs debuffs icons per row limit",
		  desc = "How many buffs fit in a row before a new row starts." },
		{ type = "dropdown", key = "buffGrow", name = "Grow", values = { { value = "left", label = "Left" }, { value = "right", label = "Right" } },
		  get = function(db) return Layout.BuffGet("buffGrow") end, missing = function() return Layout.BuffMissing("buffGrow") end,
		  search = "buffs debuffs direction left right",
		  desc = "Which way a row of buffs grows." },
		{ type = "dropdown", key = "buffNewRows", name = "New Rows", values = { { value = "down", label = "Down" }, { value = "up", label = "Up" } },
		  get = function(db) return Layout.BuffGet("buffNewRows") end, missing = function() return Layout.BuffMissing("buffNewRows") end,
		  search = "buffs debuffs wrap down up",
		  desc = "Whether new rows of buffs go below or above." },
		-- (0.22.0, a player's request "QoL: Split Stack"; Windows > Split stack > Behaviour)
		{ type = "header", name = "Split Stack" },
		{ type = "toggle", key = "splitWheel", name = "Mouse Wheel Amount",
		  search = "split stack amount scroll wheel shift",
		  desc = "In the split box (Shift-click a stack), the mouse wheel changes the amount; hold Shift for steps of ten." },
		{ type = "toggle", key = "splitHalf", name = "Half Button",
		  search = "split stack half halve",
		  desc = "A ½ button in the split box that sets half the stack." },
		-- (2.1.108; Jin on Discord: "cannot do Create All for poisons, have to manually click create every time"; the
		-- user: "Yes, build it"; Windows > Professions > Behaviour) M.Craft, below
		{ type = "toggle", key = "craftSeveral", name = "Create Several",
		  search = "create all poisons reagent economy craft repeat count",
		  desc = "A recipe that needs no reagents, such as a poison with the Legacy talent Reagent Economy, gets a count and a second Create button in the professions window. The game itself offers no Create All for it." },
		-- (one look, D3: moved from Backpack Kit, the same rows on Windows >
		-- Bags / Bank / Guild Bank > Look; MelloUI.ItemGems below)
		{ type = "header", name = "Item Slots" },
		{ type = "toggle", key = "qualityGems", name = "Quality Gems",
		  desc = "A small gem on each item in your bags and bank, in the item's quality colour." },
		{ type = "toggle", key = "greyJunk", name = "Grey Out Junk",
		  desc = "Junk items show grey in your bags and bank." },
		-- (0.21.3; the user, 2026-10-13: "Yes to all" to the animation previews; one look C13b: Unit Frames' until then)
		{ type = "toggle", key = "levelUp", name = "Level Up", play = "level",
		  desc = "A level up fills the bar with light and announces your new level." },
		-- (1.2.4, an-06; the user, 2026-10-30: "Yes, on by default" to BuildData/output/levelup_sketch)
		{ type = "toggle", key = "levelCard", name = "Level Up Card",
		  desc = "A level up shows a small window with the stats you gained and the spells now at your class trainer." },
		-- (0.22.1; the user, 2026-10-14: "build all 5" to the animation previews)
		{ type = "toggle", key = "xpGain", name = "XP Gain",
		  desc = "The part of the experience bar you just gained lights up." },
		-- (2.1.116; the user, 2026-12-05: the XP of quests ready to turn in, yellow on the XP bar, up to the level's end)
		{ type = "toggle", key = "questXP", name = "Quest XP",
		  desc = "The experience you would get for turning in your finished quests shows on the experience bar in yellow, up to your next level." },
		-- (1.2.0, animations round 4; the user, 2026-10-22: "all of them" to the round 4 previews)
		{ type = "toggle", key = "repGain", name = "Reputation Gain",
		  desc = "The part of the reputation bar you just gained lights up; a new standing is announced." },
		-- (2.1.117; the user, 2026-12-06: the Leatrix Plus helpers -- duels, loot, the game's settings, its popups)
		{ type = "header", name = "Duels" },
		{ type = "toggle", key = "blockDuels", name = "Block Duels", new = "2.1.128",
		  search = "duel challenge decline refuse leatrix",
		  desc = "Duel challenges are declined at once, and chat says who sent them." },
		{ type = "toggle", key = "duelGuild", parent = "blockDuels", name = "Allow From Guild", new = "2.1.128",
		  desc = "Challenges from your guild still come through." },
		{ type = "toggle", key = "duelCommunities", parent = "blockDuels", name = "Allow From Communities", new = "2.1.128",
		  desc = "Challenges from members of your communities still come through." },
		{ type = "header", name = "Loot" },
		{ type = "toggle", key = "fastLoot", name = "Faster Auto Loot", new = "2.1.128",
		  search = "auto loot fast quick instant leatrix",
		  desc = "With auto loot, everything is taken the moment the loot opens, without waiting for the loot window." },
		{ type = "header", name = "Screen Effects" },
		{ type = "toggle", key = "weatherOn", name = "Set Weather Density", new = "2.1.128",
		  search = "weather rain snow density leatrix",
		  desc = "Sets how much rain, snow and dust falls. Off: your own setting comes back." },
		{ type = "slider", key = "weather", parent = "weatherOn", name = "Weather Density", min = 0, max = 3, step = 1,
		  new = "2.1.128", desc = "0 is no weather, 3 the most." },
		{ type = "toggle", key = "cameraZoomOn", name = "Set Camera Distance", new = "2.1.128",
		  search = "camera zoom distance max far",
		  desc = "Lets the camera zoom out further than the game's own setting allows. Off: your own setting comes back." },
		{ type = "slider", key = "cameraZoom", parent = "cameraZoomOn", name = "Camera Distance", min = 1, max = 2.6,
		  step = 0.1, new = "2.1.128", desc = "How far the camera can zoom out, as a multiple of the game's normal distance." },
		{ type = "toggle", key = "viewDistanceOn", name = "Set View Distance", new = "2.1.128",
		  search = "view draw distance farclip render",
		  desc = "How far away the world is drawn, past the graphics menu's highest step. Off: your own setting comes back." },
		{ type = "slider", key = "viewDistance", parent = "viewDistanceOn", name = "View Distance", min = 200, max = 2000,
		  step = 50, new = "2.1.128", desc = "In yards." },
		{ type = "toggle", key = "terrainDistanceOn", name = "Set Terrain Distance", new = "2.1.128",
		  search = "terrain horizon distance render",
		  desc = "How far away distant terrain is drawn in detail. Off: your own setting comes back." },
		{ type = "slider", key = "terrainDistance", parent = "terrainDistanceOn", name = "Terrain Distance", min = 400,
		  max = 6000, step = 100, new = "2.1.128", desc = "In yards." },
		{ type = "toggle", key = "grassDistanceOn", name = "Set Grass Distance", new = "2.1.128",
		  search = "grass ground clutter distance",
		  desc = "How far away grass and ground clutter are drawn. Off: your own setting comes back." },
		{ type = "slider", key = "grassDistance", parent = "grassDistanceOn", name = "Grass Distance", min = 40, max = 500,
		  step = 10, new = "2.1.128", desc = "In yards." },
		{ type = "toggle", key = "grassDensityOn", name = "Set Grass Density", new = "2.1.128",
		  search = "grass ground clutter density thick",
		  desc = "How thick grass and ground clutter grow. Off: your own setting comes back." },
		{ type = "slider", key = "grassDensity", parent = "grassDensityOn", name = "Grass Density", min = 16, max = 256,
		  step = 8, new = "2.1.128", desc = "Higher is thicker." },
		{ type = "toggle", key = "particlesOn", name = "Set Spell Particles", new = "2.1.128",
		  search = "particle spell effects density detail",
		  desc = "How many particles spells and effects show. Off: your own setting comes back." },
		{ type = "slider", key = "particles", parent = "particlesOn", name = "Spell Particles", min = 10, max = 100,
		  step = 10, new = "2.1.128", desc = "In percent of the most." },
		{ type = "toggle", key = "noDrunkHaze", name = "No Drunken Haze", new = "2.1.128",
		  search = "drunk haze blur glow screen effect leatrix",
		  desc = "Turns off the haze when your character is drunk. The game uses the same setting for its screen glow, so that goes too." },
		{ type = "header", name = "Game Popups" },
		{ type = "toggle", key = "hideTalentAlert", name = "Hide Unspent Talents Popup", new = "2.1.128",
		  search = "talent points unspent popup alert help tip",
		  desc = "The game's yellow popup about unspent talent points no longer shows." },
		{ type = "toggle", key = "hideBagAlert", name = "Hide Unopened Items Popup", new = "2.1.128",
		  search = "unopened items bags popup alert help tip open",
		  desc = "The game's yellow popup about items in your bags you can open no longer shows." },
	},
})

--------------------------------------------------------------------------------
-- Frame hiding
--------------------------------------------------------------------------------

local hiddenParent = CreateFrame("Frame", "MelloUIHiddenFrame", UIParent)
hiddenParent:Hide()

local HIDE_TARGETS = {
	hideMicroMenu = function() return MicroMenuContainer end,
	hideBagBar = function() return OwnG("BagsBar") end,
	gameMinimapCoords = function()
		return (Minimap and Minimap.PlayerCoords)
			or (MinimapCluster and MinimapCluster.MinimapContainer and MinimapCluster.MinimapContainer.PlayerCoords)
			or (MinimapCluster and MinimapCluster.PlayerCoords)
	end,
}

-- (2.1.41) hidden whenever Tweaks is on, no switch of their own: the game's line under the minimap (MelloUI's own
-- takes its place, Minimap Coordinates; never two)
local HIDE_ALWAYS = { gameMinimapCoords = true }

local originalParents = setmetatable({}, { __mode = "k" })
local editModeActive = false
local UpdateBagSlots = nil   -- defined in the bag slots section
local Fold = {}             -- the bag bar's fold (its section below)

local function SetFrameHidden(frame, hidden)
	if not frame or not frame.SetParent then
		return
	end
	if hidden then
		if frame:GetParent() ~= hiddenParent then
			originalParents[frame] = frame:GetParent() or UIParent
			frame:SetParent(hiddenParent)
		end
	else
		if frame:GetParent() == hiddenParent then
			frame:SetParent(originalParents[frame] or UIParent)
		end
	end
end

local hiddenBy = {}   -- [key] = the frame hidden for it (fr-18: the bag bar's frame may change -- ours or the game's)
local function UpdateHiddenFrames()
	if BagsLater(UpdateHiddenFrames, "Tweaks: frames hidden and the bag bar") then
		return
	end
	local db = M.db
	for key, getter in pairs(HIDE_TARGETS) do
		local frame = getter()
		local shouldHide = M.isEnabled and db and (HIDE_ALWAYS[key] or db[key]) and not editModeActive
		local was = hiddenBy[key]
		if was and was ~= frame then
			SetFrameHidden(was, false)
		end
		hiddenBy[key] = shouldHide and frame or nil
		SetFrameHidden(frame, shouldHide)
	end
	if UpdateBagSlots then
		UpdateBagSlots()
	end
	if Fold.Apply then
		Fold.Apply()
	end
end

local callbacksRegistered = false

-- (through the kit's one Edit Mode registration, the bus's 'editmode';
-- audit, 2026-09-24)
local function RegisterEditModeCallbacks()
	if callbacksRegistered then
		return
	end
	callbacksRegistered = true
	MelloUI:On("editmode", function(entering)
		editModeActive = entering
		UpdateHiddenFrames()
	end, M)
end

--------------------------------------------------------------------------------
-- Bag slots on the bag window
--
-- With the bag bar hidden the four bag slot buttons (and the reagent bag and
-- key ring when this client has them) are re-parented to a small holder that
-- sits under the first open bag window: the combined bags frame, or the
-- backpack when bags are separate. Both stack upwards from the bottom right of
-- the screen, so the strip below them, where the bag bar was, is always free.
-- Blizzard's BagsBar:Layout() re-anchors the buttons whenever the cursor picks
-- something up; a hook puts them back.
--------------------------------------------------------------------------------

local BAG_SLOT_NAMES = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }
local SLOT_GAP = 2
local SLOT_SCALE = 0.8

local holder = nil
local slotsAttached = false
local slotParents = setmetatable({}, { __mode = "k" })
local bagHooksDone = false

local function SlotButtons()
	local list = {}
	for _, name in ipairs(BAG_SLOT_NAMES) do
		local button = OwnG(name)
		if button then
			list[#list + 1] = button
		end
	end
	local reagentSlots = Constants and Constants.InventoryConstants and Constants.InventoryConstants.NumReagentBagSlots
	local reagent, keyRing = OwnG("CharacterReagentBag0Slot"), OwnG("KeyRingButton")
	if reagent and reagentSlots and reagentSlots > 0 then
		list[#list + 1] = reagent
	end
	if keyRing and keyRing:IsShown() then
		list[#list + 1] = keyRing
	end
	return list
end

-- Another module may take the bag slots over while a window of its own shows
-- them (the Backpack panel's painted bag bar): ns.BagSlotOverride returns
-- true when it has placed them itself.
local function LayoutBagSlots()
	if not (slotsAttached and holder) or BagsLater(LayoutBagSlots, "Tweaks: the bag slots laid on the bag window") then
		return
	end
	if ns.BagSlotOverride and ns.BagSlotOverride(SlotButtons(), holder) then
		return
	end
	local previous, width = nil, 0
	for _, button in ipairs(SlotButtons()) do
		button:ClearAllPoints()
		if previous then
			button:SetPoint("RIGHT", previous, "LEFT", -SLOT_GAP, 0)
			width = width + SLOT_GAP
		else
			button:SetPoint("RIGHT", holder, "RIGHT", 0, 0)
		end
		width = width + button:GetWidth()
		previous = button
	end
	holder:SetWidth(math.max(width, 1))
end

-- The bag window the slots hang from: the first one shown, which is the one
-- in the bottom right corner. The bag window by kind (Modules/BagWindow.lua)
-- first, while it shows: the game's own bag window is then never seen.
local function FirstBagFrame()
	local own = ns.BagWindowShown and ns.BagWindowShown()
	if own then
		return own
	end
	-- (2.1.124; a controller player's /mellobug reports, 2.1.116 to 2.1.122: "Not the game's: MelloUI:
	-- ContainerFrameSettingsManager.bagsShown, MerchantFrame.selectedTab", then the vendor's bag click, its footer and
	-- every pad binding set MelloUI's: "forbidden SetPreferredGamepadInteractTarget()") the game's list of the bags
	-- shown is only READ here, never asked of its GetBagsShown: on an empty cache (a bag just shown or hidden) that
	-- builds the list and writes it in MelloUI's run, and the vendor's show (OpenAllBags, then its tab) reads it. Its
	-- iterator is not called either (it fills a cache of its own). The game's order by hand: Combined Bags, then each bag.
	local S = rawget(_G, "ContainerFrameSettingsManager")
	local shown = type(S) == "table" and rawget(S, "bagsShown") or nil
	if type(shown) == "table" and shown[1] and shown[1]:IsShown() then
		return shown[1]
	end
	local combined = rawget(_G, "ContainerFrameCombinedBags")
	if combined and combined:IsShown() then
		return combined
	end
	for i = 1, (NUM_CONTAINER_FRAMES or 13) do
		local f = rawget(_G, "ContainerFrame" .. i)
		if f and f:IsShown() then
			return f
		end
	end
	return nil
end

local function PositionBagSlots()
	if not holder or BagsLater(PositionBagSlots, "Tweaks: the bag slots placed under the bag window") then
		return
	end
	if slotsAttached and ns.BagSlotOverride and ns.BagSlotOverride(SlotButtons(), holder) then
		holder:Show()
		return
	end
	local anchor = slotsAttached and FirstBagFrame()
	if not anchor then
		holder:Hide()
		return
	end
	holder:ClearAllPoints()
	holder:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", -4 / SLOT_SCALE, -4 / SLOT_SCALE)
	holder:Show()
end

local function ScheduleBagSlotUpdate()
	if slotsAttached then
		C_Timer.After(0, PositionBagSlots)
	end
end

local function HookBagFrames()
	if bagHooksDone then
		return
	end
	bagHooksDone = true
	if type(UpdateContainerFrameAnchors) == "function" then
		hooksecurefunc("UpdateContainerFrameAnchors", ScheduleBagSlotUpdate)
	end
	-- the bag window by kind shown, laid out or hidden
	MelloUI:On("bagwindow", ScheduleBagSlotUpdate, "Tweaks bag slots")
	local frames = { ContainerFrameCombinedBags }
	for i = 1, (NUM_CONTAINER_FRAMES or 13) do
		frames[#frames + 1] = _G["ContainerFrame" .. i]
	end
	for _, frame in ipairs(frames) do
		if frame and frame.HookScript then
			Perf.HookScript(frame, "OnShow", ScheduleBagSlotUpdate)
			Perf.HookScript(frame, "OnHide", ScheduleBagSlotUpdate)
		end
	end
	-- (fr-18: the game's bar hooked only while it is the one on the screen; MelloUI's own tells its passes on the bus)
	local OB = MelloUI.OwnBars
	local gameBar = rawget(_G, "BagsBar")
	if gameBar and gameBar.Layout and not (OB and OB.On("bags")) then
		hooksecurefunc(gameBar, "Layout", function()
			if slotsAttached then
				LayoutBagSlots()
			end
		end)
	end
	MelloUI:On("ownbars:bags", function()
		if slotsAttached then
			LayoutBagSlots()
		end
	end, "Tweaks bag slots: the bag bar of ours laid out")
	-- Picking something up expands the bag bar, which runs BagsBar:Layout()
	-- through a callback registered with the original function at load time,
	-- so the hook above never sees it. Re-anchor a frame later instead.
	local function Relayout()
		if slotsAttached then
			C_Timer.After(0, LayoutBagSlots)
		end
	end
	if EventRegistry and EventRegistry.RegisterCallback then
		EventRegistry:RegisterCallback("MainMenuBarManager.OnExpandChanged", Relayout, M)
	end
	MelloUI:On("ownbars:bagexpand", Relayout, "Tweaks bag slots: the bag bar of ours opened or folded")
	local cursorFrame = CreateFrame("Frame")
	cursorFrame:RegisterEvent("CURSOR_CHANGED")
	cursorFrame:RegisterEvent("BAG_UPDATE_DELAYED")
	Perf.SetScript(cursorFrame, "OnEvent", Relayout)
end

local function AttachBagSlots()
	if slotsAttached then
		return
	end
	if not holder then
		holder = CreateFrame("Frame", "MelloUIBagSlots", UIParent)
		holder:SetSize(1, 45)
		holder:SetScale(SLOT_SCALE)
		holder:SetFrameStrata("MEDIUM")
		holder:SetFrameLevel(20)
		holder:Hide()
	end
	for _, button in ipairs(SlotButtons()) do
		slotParents[button] = button:GetParent()
		button:SetParent(holder)
	end
	slotsAttached = true
	HookBagFrames()
	LayoutBagSlots()
	PositionBagSlots()
end

local function DetachBagSlots()
	if not slotsAttached then
		return
	end
	slotsAttached = false
	for button, parent in pairs(slotParents) do
		if button:GetParent() == holder then
			button:SetParent(parent)
		end
	end
	if holder then
		holder:Hide()
	end
	-- the game's own anchors again, laid by hand (its Layout is never run)
	Fold.Chain()
end

function UpdateBagSlots()
	if BagsLater(UpdateBagSlots, "Tweaks: the bag slots docked or given back") then
		return
	end
	local db = M.db
	local want = M.isEnabled and db and db.hideBagBar and db.bagSlotsOnBags and not editModeActive and BagsBar ~= nil
	if want then
		-- (the fold's hidden slots out first: the dock takes the ones shown)
		if Fold.Release then
			Fold.Release()
		end
		AttachBagSlots()
	else
		DetachBagSlots()
	end
end

--------------------------------------------------------------------------------
-- The bag bar's fold (0.19.1; the user, 2026-10-04: "make the bag button to be
-- able to collapse itself into a 1 bag but also expendable"; picked: the arrow
-- between the backpack and the bags, and the bags out by themselves while an
-- item is on the cursor). The game has the whole of it -- BagBarExpandToggle,
-- the expandBagBar CVar its click sets and the game keeps, and
-- MainMenuBarBagManager's state (that CVar, or an item on the cursor) -- and
-- this client turns it off (BagsBar.hideExpandToggle). Here the arrow is shown
-- and laid, its click left the game's own; the bag slots and the key ring are
-- hidden while the bar is folded. Never a key on the game's frames and never
-- its layout run: after each of its passes the slots are chained from the
-- arrow with the game's own anchors (BagsBarMixin:Layout's). The bar keeps
-- its size (the game centres the bottom row on it, so a fold moves nothing
-- else) and the backpack its place at the bar's end; should the arrow not
-- fit in the bar's own room, the last bag runs past the bar's far end by
-- the rest. The game's frame art round the bar follows what shows. The
-- arrow's look: the game's art, or the kit's flat arrow (ActionBarPanel).
-- Told on the bus: 'bagbar' (the backdrops).
--------------------------------------------------------------------------------

Fold.CVAR = "expandBagBar"
Fold.SLOTS = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
	"CharacterReagentBag0Slot", "KeyRingButton" }
Fold.POOLS = { "HorizontalDividersPool", "VerticalDividersPool" }
Fold.ART = { -6, 6, 5, -5 }   -- the frame art round the bar (BagsBar.BorderArt's own offsets)
Fold.hid = setmetatable({}, { __mode = "k" })   -- [slot] = true: hidden by the fold (shown again by it alone)
Fold.hooked = setmetatable({}, { __mode = "k" })     -- [bag bar] = true: its passes hooked (fr-18: ours or the game's)
Fold.artPoints = setmetatable({}, { __mode = "k" })  -- [frame art] = its own points before the fold laid it
Fold.list = {}
Fold.on = false

-- a frame's length along the bar (its width on a row, its height in a column)
function Fold.Len(frame, horizontal)
	local ok, w, h = pcall(frame.GetSize, frame)
	if not ok then
		return 0
	end
	return Num(horizontal and w or h) or 0
end

-- the bag buttons in the game's order (the backpack first)
function Fold.Buttons()
	local list = Fold.list
	wipe(list)
	local mgr = OwnG("MainMenuBarBagManager")
	if mgr and mgr.EnumerateBagButtons then
		for _, button in mgr:EnumerateBagButtons() do
			list[#list + 1] = button
		end
	end
	return list
end

function Fold.Active()
	local db = M.db
	if not (M.isEnabled and db and db.bagBarFold and not db.hideBagBar and not slotsAttached) then
		return false
	end
	if not (OwnG("BagsBar") and OwnG("BagBarExpandToggle") and OwnG("MainMenuBarBackpackButton")
		and OwnG("MainMenuBarBagManager")) then
		return false
	end
	local get = (C_CVar and C_CVar.GetCVar) or GetCVar
	local ok, value = pcall(get, Fold.CVAR)
	return ok and value ~= nil
end

-- the game's state: the player's (the CVar) or an item on the cursor
function Fold.Open()
	local mgr = OwnG("MainMenuBarBagManager")
	local ok, open = pcall(mgr.ShouldBarExpand, mgr)
	if not ok then
		return true
	end
	return open and true or false
end

function Fold.Turn(texture, angle)
	if texture and texture.SetRotation then
		texture:SetRotation(angle)
	end
end

function Fold.HideDividers(bar)
	for _, key in ipairs(Fold.POOLS) do
		local pool = rawget(bar, key)
		if pool and pool.EnumerateActive then
			for divider in pool:EnumerateActive() do
				divider:Hide()
			end
		end
	end
end

-- The frame art round what shows: from the backpack's corners, out along the
-- bar by `beyond` on the bags' side
function Fold.FitArt(bar, pack, point, beyond)
	local art = rawget(bar, "BorderArt")
	if not (art and art.SetPoint) then
		return
	end
	if not Fold.artPoints[art] then
		local saved = {}
		for i = 1, art:GetNumPoints() do
			saved[i] = { art:GetPoint(i) }
		end
		Fold.artPoints[art] = saved
	end
	local A = Fold.ART
	local l, t, r, b = A[1], A[2], A[3], A[4]
	if point == "RIGHT" then
		l = l - beyond
	elseif point == "LEFT" then
		r = r + beyond
	elseif point == "BOTTOM" then
		t = t + beyond
	else
		b = b - beyond
	end
	art:ClearAllPoints()
	art:SetPoint("TOPLEFT", pack, "TOPLEFT", l, t)
	art:SetPoint("BOTTOMRIGHT", pack, "BOTTOMRIGHT", r, b)
end

function Fold.Lay(open)
	local bar, toggle, pack = OwnG("BagsBar"), OwnG("BagBarExpandToggle"), OwnG("MainMenuBarBackpackButton")
	for _, name in ipairs(Fold.SLOTS) do
		local slot = OwnG(name)
		if slot then
			if open then
				if Fold.hid[slot] then
					Fold.hid[slot] = nil
					slot:Show()
				end
			elseif slot:IsShown() then
				Fold.hid[slot] = true
				slot:Hide()
			end
		end
	end
	local ok, point, relativePoint, x, y = pcall(bar.GetBagButtonAnchorPoints, bar)
	local okH, horizontal = pcall(bar.IsHorizontal, bar)
	if not (ok and okH and point) then
		return
	end
	-- the arrow at the game's size (its long side across the bar), beside the
	-- backpack toward the bags, as BagsBarMixin:Layout lays it
	toggle:SetSize(horizontal and Fold.w or Fold.h, horizontal and Fold.h or Fold.w)
	toggle:ClearAllPoints()
	toggle:SetPoint(point, pack, relativePoint)
	toggle:Show()
	-- which way it points (BagBarExpandToggleMixin:GetRotation's: its art
	-- points left unturned; open, toward the backpack)
	local angle
	if horizontal then
		angle = (open == (bar:IsDirectionLeft() and true or false)) and math.pi or 0
	else
		angle = (open == (bar:IsDirectionUp() and true or false)) and (math.pi / 2) or (3 * math.pi / 2)
	end
	Fold.Turn(toggle:GetNormalTexture(), angle)
	Fold.Turn(toggle:GetPushedTexture(), angle)
	Fold.Turn(toggle:GetHighlightTexture(), angle)
	-- the slots that show, chained from the arrow
	local beyond, anchor, gap = Fold.Len(toggle, horizontal), toggle, math.abs((horizontal and x or y) or 0)
	for _, button in ipairs(Fold.Buttons()) do
		if button ~= pack and button:IsShown() then
			button:ClearAllPoints()
			button:SetPoint(point, anchor, relativePoint, x, y)
			anchor = button
			beyond = beyond + gap + Fold.Len(button, horizontal)
		end
	end
	-- the backpack at the bar's end, open or folded: stepping it out by what
	-- the bar has no room for (the arrow) while open made it jump on every
	-- fold; the rest runs past the bar's far end, on the bags' side
	pack:ClearAllPoints()
	pack:SetPoint(point, bar, point)
	-- folded: no divider between buttons that are not there
	if not open then
		Fold.HideDividers(bar)
	end
	Fold.FitArt(bar, pack, point, beyond)
end

-- The game's own chain (BagsBarMixin:Layout's anchors) laid by hand, its
-- pass never run: the backpack at the bar's end, the arrow beside it while
-- it shows, the slots that show chained on from there. For the fold gone and
-- for the slots back from the bag window (Hide Bag Bar or Bag Slots on Bag
-- Window off, Edit Mode opened).
function Fold.Chain()
	local bar, toggle, pack = OwnG("BagsBar"), OwnG("BagBarExpandToggle"), OwnG("MainMenuBarBackpackButton")
	if not (bar and pack and bar.GetBagButtonAnchorPoints) then
		return
	end
	local ok, point, relativePoint, x, y = pcall(bar.GetBagButtonAnchorPoints, bar)
	if not (ok and point) then
		return
	end
	pack:ClearAllPoints()
	pack:SetPoint(point, bar, point)
	local anchor = pack
	if toggle and toggle:IsShown() then
		toggle:ClearAllPoints()
		toggle:SetPoint(point, pack, relativePoint)
		anchor = toggle
	end
	for _, button in ipairs(Fold.Buttons()) do
		if button ~= pack and button:IsShown() then
			button:ClearAllPoints()
			button:SetPoint(point, anchor, relativePoint, x, y)
			anchor = button
		end
	end
end

-- the fold gone (the option off, the bar hidden, its slots docked): the
-- slots back, the arrow hidden, the game's own chain from the backpack laid
-- again (its pass not run), the frame art on its own anchors
function Fold.Release()
	if not Fold.on or BagsLater(Fold.Release, "Tweaks: the bag bar's fold let go") then
		return
	end
	Fold.on = false
	for slot in pairs(Fold.hid) do
		slot:Show()
	end
	wipe(Fold.hid)
	local bar = OwnG("BagsBar")
	OwnG("BagBarExpandToggle"):Hide()
	Fold.Chain()
	local art = rawget(bar, "BorderArt")
	local points = art and Fold.artPoints[art]
	if points then
		art:ClearAllPoints()
		for _, p in ipairs(points) do
			art:SetPoint(unpack(p))
		end
	end
	Fold.told = nil
	MelloUI:Fire("bagbar")
end

function Fold.Apply()
	if BagsLater(Fold.Apply, "Tweaks: the bag bar's fold laid") then
		return
	end
	if not Fold.Active() then
		Fold.Release()
		return
	end
	if not Fold.w then
		-- the arrow's own size (10 x 16 on a row)
		local toggle = OwnG("BagBarExpandToggle")
		local ok, w, h = pcall(toggle.GetSize, toggle)
		w, h = ok and Num(w), ok and Num(h)
		Fold.w, Fold.h = (w and w > 0) and w or 10, (h and h > 0) and h or 16
	end
	Fold.Hook()
	Fold.on = true
	local open = Fold.Open()
	Fold.Lay(open)
	-- (told only when it changed: the backdrops re-lay on the bar's own
	-- passes as well)
	if Fold.told ~= open then
		Fold.told = open
		MelloUI:Fire("bagbar")
	end
end

-- After the game's pass (its Layout run directly, or through the expand
-- callback it took at load, which a hook never sees): laid again now and
-- once more a frame later, whichever came first
local function FoldNext()
	Fold.pending = false
	Fold.Apply()
end

Fold.Changed = Perf.Shared("the bag bar's layout and expand state (the fold)", function()
	if not Fold.on then
		return
	end
	Fold.Apply()
	if not Fold.pending then
		Fold.pending = true
		C_Timer.After(0, FoldNext)
	end
end, "hook")

-- The arrow clicked: the slots shown or hidden BEFORE the game's own click
-- handler sets the CVar and its pass runs, so its dividers come out right
Fold.PreClick = Perf.Shared("PreClick on the bag bar's arrow", function()
	if not Fold.on or BagsLater(Fold.Apply, "Tweaks: the bag bar's fold laid") then
		return
	end
	local mgr = OwnG("MainMenuBarBagManager")
	local okU, user = pcall(mgr.IsBarUserExpanded, mgr)
	Fold.Lay((okU and not user) or rawget(mgr, "expandBarAuto") == true)
end, "script")

-- (fr-18: per bar -- MelloUI's own bag bar, or the game's while it is the one on the screen; the expand state's change
-- from the game's manager and from ours)
function Fold.Hook()
	local bar, toggle = OwnG("BagsBar"), OwnG("BagBarExpandToggle")
	if Fold.hooked[bar] then
		return
	end
	Fold.hooked[bar] = true
	if bar.Layout then
		hooksecurefunc(bar, "Layout", Fold.Changed)
	end
	if not Fold.listening then
		Fold.listening = true
		if EventRegistry and EventRegistry.RegisterCallback then
			EventRegistry:RegisterCallback("MainMenuBarManager.OnExpandChanged", Fold.Changed, Fold)
		end
		MelloUI:On("ownbars:bagexpand", Fold.Changed, "Tweaks: the fold of the bag bar of ours")
	end
	Perf.HookScript(toggle, "PreClick", Fold.PreClick)
end

-- (fr-18) MelloUI's own bag bar came or went: the bag slots given back to the bar that went, then hiding, the dock and
-- the fold laid on the one that stands now
function Fold.OwnBars(part)
	if part ~= "bags" then
		return
	end
	if Fold.on then
		Fold.on = false
		for slot in pairs(Fold.hid) do
			slot:Show()
		end
		wipe(Fold.hid)
		Fold.told = nil
	end
	DetachBagSlots()
	UpdateHiddenFrames()
end

--------------------------------------------------------------------------------
-- The split box (0.22.0; a player's request, 2026-10-14, "QoL: Split Stack": "change quantity of the split stack size
-- with the mouse wheel (default step size 1; shift scroll - step size 10)" and "a button to halve the stack (e.g. stack
-- size is 191 -> set split stack size to 95)"; the user's pick A of MelloUI-BuildData/output/split_half_sketch: the ½
-- inside the field, at its empty left end). The game's StackSplitFrame keeps its amount, its typing and its OK: the
-- wheel and the ½ move the amount only by the game's own arrows (StackSplitLeftButton_OnClick /
-- StackSplitRightButton_OnClick: one step of the box's minSplit each, within its bounds); nothing is written on the
-- box. Made on the box's first show: a frame of our own over it that takes the wheel and no click, and the ½ (the
-- shared W.Button) -- the kit's dress of the box (StackSplitPanel) on or off.
--------------------------------------------------------------------------------

local Split = {
	SHIFT = 10,        -- steps a wheel turn makes while Shift is held
	HALF_W = 18, HALF_H = 16, HALF_X = 4,   -- the ½: its size, its gap from the left arrow (inside the field)
	MULTI_DY = 12,     -- (the amount's line above the arrows' while splitting into stacks: the game's 30 against 18)
	TEXT = { half = "Half The Stack", halfTip = "The amount set to half the stack: %d of %d.",
		halfBundles = "The amount set to half of what you can buy, in whole bundles: %d of %d." },
}

function Split.Box()
	local f = rawget(_G, "StackSplitFrame")
	return type(f) == "table" and f.GetChildren and f or nil
end

-- the box's amount, step and maximum (the game's own fields, read)
function Split.Read(f)
	if not f then
		return nil, 1, nil
	end
	return Num(f.split), Num(f.minSplit) or 1, Num(f.maxStack)
end

-- the amount moved n steps (up: more) by the game's own arrows, never past its bounds
function Split.Step(n)
	local fn = rawget(_G, n > 0 and "StackSplitRightButton_OnClick" or "StackSplitLeftButton_OnClick")
	if type(fn) ~= "function" then
		return
	end
	for _ = 1, math.abs(n) do
		local split, step, max = Split.Read(Split.Box())
		if not split or (n > 0 and (not max or split >= max)) or (n < 0 and split <= step) then
			return
		end
		fn()
	end
end

-- half the stack, in whole steps (a merchant's bundles), at least one step
function Split.Target()
	local split, step, max = Split.Read(Split.Box())
	if not (split and max) then
		return nil
	end
	return math.max(step, math.floor(max / 2 / step) * step), max, step
end

Split.Wheel = Perf.Shared("OnMouseWheel over the split box", function(_, delta)
	if M.db and M.db.splitWheel == false then
		return
	end
	local n = IsShiftKeyDown() and Split.SHIFT or 1
	Split.Step((Num(delta) or 0) > 0 and n or -n)
end, "script")

Split.HalfClick = Perf.Shared("OnClick on the split box's ½", function()
	local target, _, step = Split.Target()
	local split = Split.Read(Split.Box())
	if target and split then
		Split.Step(math.floor((target - split) / step + 0.5))
	end
end, "script")

Split.HalfEnter = Perf.Shared("OnEnter on the split box's ½", function(b)
	local target, max, step = Split.Target()
	if target then
		W.ShowTooltip(b, Split.TEXT.half, (step > 1 and Split.TEXT.halfBundles or Split.TEXT.halfTip):format(target, max))
	end
end, "script")

-- a region's centre height, secret-safe
function Split.CenterY(obj)
	local ok, _, y = pcall(obj.GetCenter, obj)
	return ok and Num(y) or nil
end

-- the ½ and the wheel as the options and the box are: the ½ on the amount's line (the arrows' for one item, above
-- them for stacks), only while there is something to halve
function Split.Lay()
	local f, half = Split.Box(), Split.half
	if not (f and half) then
		return
	end
	local db = M.db
	Split.catcher:EnableMouseWheel((db and db.splitWheel ~= false) and true or false)
	local _, step, max = Split.Read(f)
	local on = db and db.splitHalf ~= false and max and max >= 2 * step and f.LeftButton
	half:SetShown(on and true or false)
	if on then
		local ay, ty = Split.CenterY(f.LeftButton), f.StackSplitText and Split.CenterY(f.StackSplitText)
		local dy = (ay and ty) and (ty - ay) or (f.isMultiStack == true and Split.MULTI_DY or 0)
		half:ClearAllPoints()
		half:SetPoint("LEFT", f.LeftButton, "RIGHT", Split.HALF_X, dy)
	end
end

-- made the first time the box shows (nothing at login)
function Split.Make(f)
	if Split.half then
		return
	end
	local catcher = MelloUI.Safe.CreateFrame("Frame", nil, f)
	catcher:SetAllPoints(f)
	catcher:EnableMouse(false)   -- (the arrows, the amount's typing and OK / Cancel stay the box's)
	Perf.SetScript(catcher, "OnMouseWheel", Split.Wheel)
	Split.catcher = catcher
	local half = W.Button(f, "½", Split.HALF_W, nil, { height = Split.HALF_H, onClick = Split.HalfClick })
	Perf.HookScript(half, "OnEnter", Split.HalfEnter)
	Perf.HookScript(half, "OnLeave", W.TipLeave)
	-- (2.1.81) inside the game's split box: kept out of the game's pad navigation (Core.lua, Safe.PadIgnore)
	if MelloUI.Safe.PadIgnore then
		MelloUI.Safe.PadIgnore(half)
	end
	Split.half = half
end

Split.Shown = Perf.Shared("OnShow on the split box (the wheel, the ½)", function(f)
	Split.Make(f)
	Split.Lay()
end, "script")

-- (the box's own show, and its re-layout for one item or for stacks and a new maximum while it shows)
function Split.Hook()
	local f = Split.Box()
	if Split.hooked or not f then
		return
	end
	Split.hooked = true
	Perf.HookScript(f, "OnShow", Split.Shown)
	for _, method in ipairs({ "ChooseFrameType", "UpdateStackSplitFrame" }) do
		if type(f[method]) == "function" then
			hooksecurefunc(f, method, Split.Lay)
		end
	end
end
M.Split = Split   -- (the tests')

--------------------------------------------------------------------------------
-- Create Several (2.1.108; Jin on Discord, 2026-12-01: "cannot do Create All for poisons, have to manually click
-- create every time"; the user: "Yes, build it"). The game's crafting page shows Create All and its count only for a
-- recipe its own data marks canCreateMultiple (Blizzard_ProfessionsCrafting.lua, ValidateControls). A recipe that
-- needs no reagents is not marked so -- a rogue's poisons with the Legacy talent Reagent Economy -- and the page
-- shows Create alone: one click a poison.
--
-- (2.1.119) The live build names such a recipe itself (C_TradeSkillUI.HasNoReagentCost: its page hides Create All for it
-- whatever canCreateMultiple says, and a poison's says true): that answer goes first, the data's the fallback.
--
-- For exactly that recipe -- learned, no recraft, no enchant, no salvage, and costing no reagents by the game's word, or
-- canCreateMultiple false and no reagent its schematic requires -- with the game's Create shown and enabled and its Create All hidden, MelloUI stands a count
-- and a button of its own left of the game's Create: "Create 5". Its click asks the game for that many, by the call
-- the game's own Create makes (C_TradeSkillUI.CraftRecipe(recipe, count)), from the click itself. Whether the client
-- repeats a recipe it does not mark so is the client's: not proven outside the game when this was written.
--
-- Own frames on the crafting page (nothing of the game's written: its buttons read only, one post-hook on the page's
-- ValidateControls); made the first time such a recipe shows; kept out of the game's pad navigation. The professions
-- window is the game's own addon, loaded when first opened: hooked then (ADDON_LOADED), or at once when it is there.
--------------------------------------------------------------------------------
do
	local Craft = { COUNT_W = 34, BUTTON_W = 96, H = 22, GAP = 6, MIN = 2, MAX = 99, count = 5,
		TEXT = { tip = "Create Several",
			body = "Makes this recipe as many times as the number beside it says. The game offers no Create All for a recipe that needs no reagents.",
			count = "How Many", countBody = "From %d to %d. The mouse wheel changes it." } }

	function Craft.Page()
		local f = rawget(_G, "ProfessionsFrame")
		return type(f) == "table" and f.CraftingPage or nil
	end

	-- a region of the game's read: shown / enabled, nil where it is not there or does not answer plainly
	function Craft.Is(region, method)
		if type(region) ~= "table" or type(region[method]) ~= "function" then
			return nil
		end
		local ok, v = pcall(region[method], region)
		return ok and MelloUI.Safe.Value(v) or nil
	end

	-- the switch (the Book's professions page asks it too: MelloUI_Book/BookProfessions.lua)
	function Craft.On()
		return (M.isEnabled and M.db ~= nil and M.db.craftSeveral ~= false) and true or false
	end

	-- the recipe the page shows when MelloUI's count is for it, else nil
	function Craft.Recipe()
		local page = Craft.Page()
		local form = page and page.SchematicForm
		local T = rawget(_G, "C_TradeSkillUI")
		if not (form and type(form.GetRecipeInfo) == "function" and type(T) == "table") then
			return nil
		end
		local ok, info = pcall(form.GetRecipeInfo, form)
		if not ok or type(info) ~= "table" then
			return nil
		end
		local Plain = MelloUI.Safe.Value
		local id = Num(info.recipeID)
		if not id or Plain(info.learned) ~= true or Plain(info.isRecraft) == true
			or Plain(info.isEnchantingRecipe) == true or Plain(info.isSalvageRecipe) == true
			or Plain(info.isDummyRecipe) == true or Plain(info.isGatheringRecipe) == true then
			return nil
		end
		if type(T.HasNoReagentCost) == "function" then
			local okF, free = pcall(T.HasNoReagentCost, id)
			if okF and Plain(free) == true then
				return id
			end
		end
		if Plain(info.canCreateMultiple) ~= false then
			return nil
		end
		-- (no reagent its schematic requires: a recipe with reagents the game keeps to one a click is left so)
		local okS, schematic = pcall(T.GetRecipeSchematic, id, false)
		local slots = okS and type(schematic) == "table" and schematic.reagentSlotSchematics
		if okS and slots == nil then
			return id
		end
		if type(slots) ~= "table" then
			return nil
		end
		for _, slot in ipairs(slots) do
			if type(slot) ~= "table" or (Plain(slot.required) ~= false and (Num(slot.quantityRequired) or 1) > 0) then
				return nil
			end
		end
		return id
	end

	function Craft.Word()
		local word = rawget(_G, "CREATE_PROFESSION")
		return (type(word) == "string" and word ~= "") and word or "Create"
	end

	function Craft.Set(n)
		n = math.floor((Num(n) or Craft.count) + 0.5)
		Craft.count = math.max(Craft.MIN, math.min(Craft.MAX, n))
		if Craft.button then
			Craft.button:SetText(Craft.Word() .. " " .. Craft.count)
		end
	end

	Craft.Click = Perf.Shared("OnClick on Create Several", function()
		local id = Craft.Recipe()
		local T = rawget(_G, "C_TradeSkillUI")
		if Craft.box then
			Craft.box:ClearFocus()
		end
		if id and type(T) == "table" and type(T.CraftRecipe) == "function" then
			pcall(T.CraftRecipe, id, Craft.count)
		end
	end, "script")

	Craft.Typed = Perf.Shared("OnTextChanged on Create Several's count", function(box, user)
		if user then
			local n = Num(tonumber(box:GetText()))
			if n then
				Craft.Set(n)
			end
		end
	end, "script")

	-- (the typing done: the count as it is kept, back in the box)
	Craft.Done = Perf.Shared("the count's typing done", function(box)
		box:SetText(tostring(Craft.count))
		box:ClearFocus()
	end, "script")

	Craft.Wheel = Perf.Shared("OnMouseWheel over Create Several's count", function(box, delta)
		Craft.Set(Craft.count + ((Num(delta) or 0) > 0 and 1 or -1) * (IsShiftKeyDown() and 10 or 1))
		box:SetText(tostring(Craft.count))
	end, "script")

	Craft.Enter = Perf.Shared("OnEnter on Create Several", function(b)
		if b == Craft.box then
			W.ShowTooltip(b, Craft.TEXT.count, W.Tr(Craft.TEXT.countBody):format(Craft.MIN, Craft.MAX))
		else
			W.ShowTooltip(b, Craft.TEXT.tip, Craft.TEXT.body)
		end
	end, "script")

	-- made the first time a recipe of its kind shows (nothing at login, nothing with the window alone)
	function Craft.Make(page)
		if Craft.holder then
			return
		end
		local host = MelloUI.Safe.CreateFrame("Frame", nil, page)
		host:SetSize(Craft.COUNT_W + Craft.GAP + Craft.BUTTON_W, Craft.H)
		host:SetPoint("RIGHT", page.CreateButton, "LEFT", -Craft.GAP, 0)
		local button = W.Button(host, Craft.Word() .. " " .. Craft.count, Craft.BUTTON_W, nil,
			{ height = Craft.H, onClick = Craft.Click })
		button:SetPoint("RIGHT", host, "RIGHT", 0, 0)
		local box = MelloUI.Safe.CreateFrame("EditBox", nil, host, "InputBoxTemplate")
		box:SetSize(Craft.COUNT_W, Craft.H)
		box:SetPoint("RIGHT", button, "LEFT", -Craft.GAP, 0)
		box:SetAutoFocus(false)
		box:SetNumeric(true)
		box:SetMaxLetters(2)
		box:SetJustifyH("CENTER")
		box:SetText(tostring(Craft.count))
		box:EnableMouseWheel(true)
		if W.FlatField then
			W.FlatField(box)
		end
		Perf.SetScript(box, "OnTextChanged", Craft.Typed)
		Perf.SetScript(box, "OnEnterPressed", Craft.Done)
		Perf.SetScript(box, "OnEscapePressed", Craft.Done)
		Perf.SetScript(box, "OnEditFocusLost", Craft.Done)
		Perf.SetScript(box, "OnMouseWheel", Craft.Wheel)
		for _, r in ipairs({ box, button }) do
			Perf.HookScript(r, "OnEnter", Craft.Enter)
			Perf.HookScript(r, "OnLeave", W.TipLeave)
			if MelloUI.Safe.PadIgnore then
				MelloUI.Safe.PadIgnore(r)
			end
		end
		Craft.holder, Craft.button, Craft.box = host, button, box
	end

	-- shown or not as the page stands now (after each of the game's own passes over its buttons)
	Craft.Lay = Perf.Shared("ValidateControls on the crafting page (Create Several)", function()
		local page = Craft.Page()
		if not page then
			return
		end
		local on = Craft.On()
			and Craft.Is(page.CreateButton, "IsShown") == true and Craft.Is(page.CreateButton, "IsEnabled") == true
			and Craft.Is(page.CreateAllButton, "IsShown") ~= true and Craft.Recipe() ~= nil
		if on and not Craft.holder then
			Craft.Make(page)
		end
		if Craft.holder then
			Craft.holder:SetShown(on and true or false)
		end
	end, "hook")

	-- the page's own pass hooked, once the professions window is there
	function Craft.Hook()
		local page = Craft.Page()
		if Craft.hooked or not (page and type(page.ValidateControls) == "function") then
			return Craft.hooked == true
		end
		Craft.hooked = true
		hooksecurefunc(page, "ValidateControls", Craft.Lay)
		if Craft.frame then
			Craft.frame:UnregisterEvent("ADDON_LOADED")
		end
		Craft.Lay()
		return true
	end

	Craft.Loaded = Perf.Shared("ADDON_LOADED (the professions window, for Create Several)", function(_, _, name)
		if name == "Blizzard_Professions" then
			Craft.Hook()
		end
	end, "script")

	-- at the module's start: hooked at once where the window is loaded, else when it loads
	function Craft.Listen()
		if Craft.Hook() or Craft.frame then
			return
		end
		Craft.frame = MelloUI.Safe.CreateFrame("Frame")
		Craft.frame:RegisterEvent("ADDON_LOADED")
		Perf.SetScript(Craft.frame, "OnEvent", Craft.Loaded)
	end
	M.Craft = Craft
end

--------------------------------------------------------------------------------
-- World text scale
--------------------------------------------------------------------------------

-- (2026-10-30, the user on Forever: "/run SetCVar("WorldTextScale_v2", X" sizes the numbers) the client's own name
-- for the cvar: the first of these it answers for, nil when it has none (a name found is kept; Combat Text and the
-- configurator's row ask here too). Forever has only the _v2 one, so 0.20.1 found "no cvar" and left the row out.
local WORLD_TEXT_CVARS = { "WorldTextScale_v2", "WorldTextScale" }
function MelloUI.WorldTextCVar()
	local found = M.worldTextCVar
	if found then
		return found
	end
	local get = C_CVar and C_CVar.GetCVar
	for _, name in ipairs(get and WORLD_TEXT_CVARS or {}) do
		local ok, v = pcall(get, name)
		if ok and type(v) == "string" and not (issecretvalue and issecretvalue(v)) then
			M.worldTextCVar = name
			return name
		end
	end
	return nil
end
local worldTextWarned = false

-- The player's own WorldTextScale is kept in the saved settings
-- (db.savedWorldTextScale, as Chat keeps the class colour cvar), taken ONCE,
-- just before this module first writes the cvar, and never taken again
-- while it is kept: a reload or the next login find MelloUI's own value in
-- the cvar and must not keep that as the player's (the 2026-09-24 review:
-- the original was read once per session, so after a /reload switching the
-- module off gave back MelloUI's value). The slider is written only once
-- the player has moved it -- a value other than the default, or the
-- original already kept -- so a scale set in the game's options is not
-- overwritten with 1.0 at every login. Written back and forgotten when the
-- module goes off. This session's copy of it (`keptWorldTextScale`) is the
-- one written back when both are there. (Loading a profile once cleared the
-- saved one too; it is a personal key now, kept by Core's ApplySettingsText,
-- and the session copy stays as a second guard.)
local keptWorldTextScale = nil

local function ReadWorldTextScale()
	local name = MelloUI.WorldTextCVar()
	if not name then
		return nil
	end
	local ok, current = pcall(C_CVar.GetCVar, name)
	if not ok or type(current) ~= "string" or (issecretvalue and issecretvalue(current)) then
		return nil
	end
	return current
end

-- The client accepts a cvar it knows and ignores the rest without a word
-- (user, 2026-09-22: the slider did nothing, Config.wtf never got the
-- entry): a name this build does not have is reported once.
local function ApplyWorldTextScale(value)
	if not C_CVar or not C_CVar.SetCVar then
		return
	end
	local current = ReadWorldTextScale()
	if current == nil then
		-- (0.20.1: no cvar, no slider -- Core/ConfigLayout.lua lays it only where the client has one; nothing said)
		return
	end
	value = tonumber(value) or 1
	local db = M.db
	if db and db.savedWorldTextScale == nil then
		db.savedWorldTextScale = keptWorldTextScale or current   -- the player's own, before the first write
	end
	keptWorldTextScale = db and db.savedWorldTextScale or keptWorldTextScale
	if math.abs((tonumber(current) or -1) - value) < 0.001 then
		return   -- already so
	end
	local name = MelloUI.WorldTextCVar()
	local okS, done = pcall(C_CVar.SetCVar, name, string.format("%.2f", value))
	if not (okS and done) and not worldTextWarned then
		worldTextWarned = true
		MelloUI:Print("Tweaks: the client refused '%s'; the World Text Scale slider cannot work on it.", name)
	end
end

-- At login: the slider's value only once the player has moved it
local function WorldTextScaleWanted(db)
	if db.savedWorldTextScale ~= nil then
		return true
	end
	return math.abs((tonumber(db.worldTextScale) or 1) - 1) > 0.001
end

-- The player's own value back (the module off)
local function RestoreWorldTextScale()
	local db = M.db
	local saved = keptWorldTextScale or (db and db.savedWorldTextScale)
	keptWorldTextScale = nil
	if db then
		db.savedWorldTextScale = nil
	end
	local name = MelloUI.WorldTextCVar()
	if saved ~= nil and name and C_CVar and C_CVar.SetCVar then
		pcall(C_CVar.SetCVar, name, saved)
	end
end

--------------------------------------------------------------------------------
-- Layouts (0.19.9, keybind_layout_sketch L1 and its buffs; docs/plans/
-- keybind-bar-layout.md). The game keeps a bar's rows, icons, icon size and
-- padding, and its buff and debuff bars' size, padding, icons per row,
-- direction and wrap, in the active Edit Mode layout: the Bar Layout rows,
-- and the Buff Layout rows while the game's buff bars show, read them from
-- there and write them back through MelloUI:EditModeSettingsSoon
-- (Core/EditModeLayout.lua: held while a slider moves, written once it is let
-- go, out of combat, a preset copied after asking). While MelloUI's own buff
-- rows show (Buffs & Debuffs on, Your Buffs And Debuffs on) the Buff Layout
-- rows are theirs, kept in Buffs & Debuffs' settings (playerSize in pixels,
-- playerSpacing, playerPerRow, playerGrow, playerNewRows). Nothing of either
-- is kept here: a profile carries Buffs & Debuffs' own, never the game's.
--------------------------------------------------------------------------------

Layout.barSetting = { barRows = "NumRows", barIcons = "NumIcons", barIconSize = "IconSize", barPadding = "IconPadding" }
Layout.buffOwn = { buffSize = "playerSize", buffSpacing = "playerSpacing", buffPerRow = "playerPerRow",
	buffGrow = "playerGrow", buffNewRows = "playerNewRows" }
Layout.BUFF_PX = 30   -- a buff icon at 100 % (the game's aura button): the game keeps the size as (% - 50) / 10
Layout.shape = {}     -- the preview's numbers (one table)
Layout.TEXT = {
	noLayout = "Your Edit Mode layout could not be read.",
	noSetting = "The game has no such setting for this bar.",
	column = "Your buffs grow away from the minimap column while they are attached to it (Buffs & Debuffs).",
}

-- an enum's value (nil on a client without it)
local function EnumOf(group, name)
	local e = Enum and Enum[group]
	return e and name and e[name]
end

local function Clamp(v, lo, hi)
	return math.max(lo, math.min(hi, v))
end

-- (fr-18b) MelloUI's own action bar stands in for the chosen bar (Bars 1-8 while UI Modifications is on): its own
-- settings are the rows' (Own Bars' "bar<n>Rows" ..., at once), never the Edit Mode layout's
Layout.ownSuffix = { barRows = "Rows", barIcons = "Icons", barIconSize = "IconSize", barPadding = "Padding" }
function Layout.Own(db)
	local bar = (db or M.db).barLayoutBar or 1
	local OB = MelloUI.OwnBars
	if bar <= 8 and OB and OB.On("actions") and OB.Actions then
		return OB.Actions, bar
	end
	return nil
end

-- the chosen bar's values (the held ones over them), or nil and why
function Layout.Bar(db)
	local system = EnumOf("EditModeSystem", "ActionBar")
	if not (system and MelloUI.EditModeSystemSettings) then
		return nil, Layout.TEXT.noLayout
	end
	local values = MelloUI:EditModeSystemSettings(system, (db or M.db).barLayoutBar or 1)
	if not values then
		return nil, Layout.TEXT.noLayout
	end
	return values
end

-- a Bar Layout slider's value (the icon size as a share: the game keeps
-- (size - 50) / 10)
function Layout.BarGet(db, key)
	local own, bar = Layout.Own(db)
	if own then
		return own.Values(bar)[Layout.ownSuffix[key]]
	end
	local values = Layout.Bar(db)
	local setting = EnumOf("EditModeActionBarSetting", Layout.barSetting[key])
	local raw = values and setting and values[setting]
	if type(raw) ~= "number" then
		return nil
	end
	return key == "barIconSize" and raw * 10 + 50 or raw
end

-- why a Bar Layout row sleeps: the layout unread, or the bar without that
-- setting (the stance and pet bars keep their own icon count); nil: live
function Layout.BarMissing(key)
	if Layout.Own() then
		return nil
	end
	local values, why = Layout.Bar()
	if not values then
		return why
	end
	if key then
		local setting = EnumOf("EditModeActionBarSetting", Layout.barSetting[key])
		if not (setting and values[setting] ~= nil) then
			return Layout.TEXT.noSetting
		end
	end
	return nil
end

-- the preview's numbers (W.ShapeRow)
function Layout.BarShape(db)
	local own, ownBar = Layout.Own(db)
	if own then
		local v, shape = own.Values(ownBar), Layout.shape
		shape.rows, shape.icons, shape.size, shape.padding = v.Rows, v.Icons, v.IconSize, v.Padding
		shape.vertical = v.Orientation == 1
		return shape
	end
	local values = Layout.Bar(db)
	local S = Enum and Enum.EditModeActionBarSetting
	if not (values and S) then
		return nil
	end
	local bar, shape = (db or M.db).barLayoutBar or 1, Layout.shape
	shape.rows = values[S.NumRows] or 1
	shape.icons = values[S.NumIcons] or (bar >= 11 and 10 or 12)
	shape.size = values[S.IconSize] and values[S.IconSize] * 10 + 50 or 100
	shape.padding = values[S.IconPadding] or 2
	shape.vertical = values[S.Orientation] ~= nil and values[S.Orientation] == EnumOf("ActionBarOrientation", "Vertical")
	return shape
end

function Layout.BarSet(db, key, value)
	local own, ownBar = Layout.Own(db)
	if own and type(value) == "number" then
		MelloUI:NotifySettingChanged("OwnBars", own.Key(ownBar, Layout.ownSuffix[key]), value)
		return
	end
	local system = EnumOf("EditModeSystem", "ActionBar")
	local setting = EnumOf("EditModeActionBarSetting", Layout.barSetting[key])
	if not (system and setting and MelloUI.EditModeSettingsSoon) or type(value) ~= "number" then
		return
	end
	local raw = key == "barIconSize" and math.floor((value - 50) / 10 + 0.5) or math.floor(value + 0.5)
	MelloUI:EditModeSettingsSoon(system, db.barLayoutBar or 1, { [setting] = raw })
end

-- Buffs & Debuffs' settings (its own table once it ran, else the saved one)
local function AurasDB()
	local A = MelloUI.modules.Auras
	return A and (A.db or MelloUI:GetModuleDB("Auras"))
end

-- MelloUI's own buff rows show: the Buff Layout rows are theirs
function Layout.Mine()
	local A, db = MelloUI.modules.Auras, AurasDB()
	return (A and A.isEnabled and db and db.player) and true or false
end

-- the game's buff bar's values (BuffFrame's: the debuff bar is written the
-- same), or nil
local function GameBuffs()
	local system = EnumOf("EditModeSystem", "AuraFrame")
	local index = EnumOf("EditModeAuraFrameSystemIndices", "BuffFrame")
	if not (system and index and MelloUI.EditModeSystemSettings) then
		return nil
	end
	return (MelloUI:EditModeSystemSettings(system, index))
end

function Layout.BuffGet(key)
	if Layout.Mine() then
		return AurasDB()[Layout.buffOwn[key]]
	end
	local values = GameBuffs()
	local S = Enum and Enum.EditModeAuraFrameSetting
	if not (values and S) then
		return nil
	end
	if key == "buffSize" then
		local raw = values[S.IconSize]
		return raw and math.floor(Layout.BUFF_PX * (raw * 10 + 50) / 100 + 0.5)
	elseif key == "buffSpacing" then
		return values[S.IconPadding]
	elseif key == "buffPerRow" then
		return values[S.IconLimitBuffFrame]
	elseif key == "buffGrow" then
		local v = values[S.IconDirection]
		return v ~= nil and (v == EnumOf("AuraFrameIconDirection", "Right") and "right" or "left") or nil
	elseif key == "buffNewRows" then
		local v = values[S.IconWrap]
		return v ~= nil and (v == EnumOf("AuraFrameIconDirection", "Up") and "up" or "down") or nil
	end
	return nil
end

function Layout.BuffMissing(key)
	if Layout.Mine() then
		local A = MelloUI.modules.Auras
		if key == "buffGrow" and A.Attached and A.Attached() then
			return Layout.TEXT.column
		end
		return nil
	end
	if not GameBuffs() then
		return Layout.TEXT.noLayout
	end
	return nil
end

-- a Buff Layout row set: into Buffs & Debuffs' own settings while its rows
-- show, else into the game's buff and debuff bars
function Layout.BuffSet(key, value)
	if Layout.Mine() then
		MelloUI:NotifySettingChanged("Auras", Layout.buffOwn[key], value)
		return
	end
	local system = EnumOf("EditModeSystem", "AuraFrame")
	local S = Enum and Enum.EditModeAuraFrameSetting
	if not (system and S and MelloUI.EditModeSettingsSoon) then
		return
	end
	for _, bar in ipairs({ "BuffFrame", "DebuffFrame" }) do
		local index = EnumOf("EditModeAuraFrameSystemIndices", bar)
		local t = {}
		if key == "buffSize" and type(value) == "number" then
			t[S.IconSize] = Clamp(math.floor((value * 100 / Layout.BUFF_PX - 50) / 10 + 0.5), 0, 15)
		elseif key == "buffSpacing" and type(value) == "number" then
			t[S.IconPadding] = Clamp(math.floor(value + 0.5), 5, 15)
		elseif key == "buffPerRow" and type(value) == "number" then
			if bar == "DebuffFrame" then
				t[S.IconLimitDebuffFrame] = Clamp(math.floor(value + 0.5), 1, 16)
			else
				t[S.IconLimitBuffFrame] = Clamp(math.floor(value + 0.5), 2, 32)
			end
		elseif key == "buffGrow" then
			t[S.IconDirection] = EnumOf("AuraFrameIconDirection", value == "right" and "Right" or "Left")
		elseif key == "buffNewRows" then
			t[S.IconWrap] = EnumOf("AuraFrameIconDirection", value == "up" and "Up" or "Down")
		end
		if index and next(t) then
			MelloUI:EditModeSettingsSoon(system, index, t)
		end
	end
end
M.Layout = Layout   -- (the tests')

--------------------------------------------------------------------------------
-- Level Up (0.21.3; the user, 2026-10-13: "Yes to all" to BuildData/output/
-- animation_previews, 5. Level up; one look C13b: Tweaks', no switch over it --
-- until then the Unit Frames module's, under Unit Frame Tweaks): a light runs along the game's XP bar (its
-- rect only: nothing of the bar's written), and NOTICE_AT seconds in the
-- notice says the level and, with the Quest List, the quests it opened in the
-- player's zone (its NewQuestsAt; their givers pop on the map there). While
-- the painted skin dresses the frames, the player frame's level badge also
-- turns over to the new level with a ring of light (MelloUI.FrameFX:
-- FX.LevelRoll on the badge's copy, its "level" landings: it needs the kit's
-- orb disc). The motion not under Reduce Motion; the notice always while the
-- option is on. Its event (PLAYER_LEVEL_UP) only while the option is on.
-- (1.2.0, animations round 3; the user 2026-10-22, "yes to all" to BuildData/output/animation_previews/more_anims.html:
-- the modern look showed only the notice) The XP bar runs full from the share the level ended at, bursts and drains
-- to the new level's (FX.LevelBar, a copy over the game's bar; the old light where its fill cannot be read); the
-- level circle turns over in every look (FX.LevelRoll on the painted disc, else MelloUI Frames' badge or the game's
-- circle); the notice a moment's line: the level in gold over a gold rule, the quests it opened under it
-- (MelloUI:AnnounceMoment). The share the level ended at: read at each PLAYER_XP_UPDATE while the option is on (one
-- with the new level's numbers may come first: the one before it kept, `before`)
--------------------------------------------------------------------------------

local Level = { NOTICE_AT = 0.95, ORB_SPILL = { 70, 70 }, BAR_SPILL = { 8, 12 }, BEFORE = 2, new = nil }

-- the quests the level opened in the player's zone, as the notice's second line (nil: none, or no Quest List)
function Level.Sub(new)
	local ql = MelloUI:GetModule("QuestList")
	if ql and ql.isEnabled and type(ql.NewQuestsAt) == "function" then
		local ok, n = pcall(ql.NewQuestsAt, ql, new)
		n = ok and Num(n) or nil
		if n and n > 0 then
			if n == 1 then
				return { key = "1 new quest nearby" }
			end
			return { key = "%d new quests nearby", args = { n } }
		end
	end
	return nil
end

-- (1.2.4) the Level Up Card (Core/LevelCard.lua) wanted: its option and the card's file
function Level.CardOn()
	return M.isEnabled and M.db ~= nil and M.db.levelCard ~= false and type(rawget(MelloUI, "LevelCard")) == "table"
end

function Level.Notice()
	local new = Level.new
	if not new then
		return
	end
	local sub = Level.Sub(new)
	-- (the card shows the level: the line steps aside, its quests line goes to the card)
	local card = rawget(MelloUI, "LevelCard")
	if card and card.Shown() then
		card.Sub(sub)
		return
	end
	if M.db and M.db.levelUp ~= false then
		MelloUI:AnnounceMomentOf("level", new, "Level %d", sub, new)   -- (2.1.117: says it is the level's, for a look's dress)
	end
end

-- the bar's share now (nil: secret, none)
function Level.Share()
	local okX, x = pcall(UnitXP, "player")
	local okM, m = pcall(UnitXPMax, "player")
	x, m = okX and Num(x) or nil, okM and Num(m) or nil
	if x and m and m > 0 then
		return x / m, m
	end
	return nil
end

-- (PLAYER_XP_UPDATE) the share kept; a new level's numbers: the share before them kept as `before`
function Level.Track()
	local share, max = Level.Share()
	if not share then
		return
	end
	if Level.max and max ~= Level.max and Level.share then
		Level.before, Level.beforeAt = Level.share, GetTime()
	end
	Level.share, Level.max = share, max
end

-- the share the level ended at: the one kept before the new level's numbers came, else the last one read (they have
-- not come yet), else none (0)
function Level.From()
	local before, at = Level.before, Level.beforeAt
	Level.before, Level.beforeAt = nil, nil
	if before and at and GetTime() - at < Level.BEFORE then
		return before
	end
	return Level.share or 0
end

-- (1.2.4) PLAYER_LEVEL_UP's own gains: level, healthDelta, powerDelta, numNewTalents, numNewPvpTalentSlots,
-- strengthDelta, agilityDelta, staminaDelta, intellectDelta (the client's API docs) and, on Forever, the spirit's
-- after them (the game's own level-up lines read it: Blizzard_ChatFrameBase/Camelot/ChatFrameUtilOverrides.lua),
-- plain numbers or nil, in the Level Up Card's keys; one table, filled again
Level.gains = {}
function Level.Gains(health, power, talents, _, str, agi, sta, int, spi)
	local g = Level.gains
	g.health, g.power, g.talents = Num(health), Num(power), Num(talents)
	g.str, g.agi, g.sta, g.int, g.spi = Num(str), Num(agi), Num(sta), Num(int), Num(spi)
	return g
end

function Level.Up(new, ...)
	new = Num(new)
	if not (new and M.isEnabled and M.db) then
		return
	end
	-- (the preview, /mello player level, shows its own card first)
	if Level.CardOn() and not Level.preview then
		MelloUI.LevelCard.Level(new, Level.Gains(...), nil)
	end
	if M.db.levelUp == false then
		-- (the card alone: its quests line in its moment)
		if Level.CardOn() then
			Level.new = new
			Perf.C_Timer.After(Level.NOTICE_AT, Level.Notice)
		end
		return
	end
	Level.new = new
	local FX, anim = MelloUI.FrameFX, MelloUI.Anim
	local motion = FX and anim and not anim.reduceMotion
	local from = Level.From()
	if motion then
		-- (the badge's roll: the painted skin's disc, else the circle's stand-in -- 1.2.0, the modern look too)
		-- (2.1.6: on the player frame only while the Unit Frames area is MelloUI's; the bar's while Action Bars')
		local sp = Area.On("unitframes") and FX.Split and FX.Split(MelloUI.Units and MelloUI.Units.Player() or PlayerFrame)
		if sp and FX.LevelRoll(sp, new - 1, new) then
			local badge = sp.orb or sp.disc
			if badge then
				FX.ShowOn(badge, "level", "orb", Level.ORB_SPILL)
			end
		end
		-- (1.2.0) the bar run full and drained to the new level's share; else its light
		local sb = M.XP and M.XP.Bar()
		-- (the new level's numbers not read yet: drained to empty; the preview's, /mello player level: to where it was)
		local to = Level.Share() or 0
		if to >= from and not Level.preview then
			to = 0
		end
		if Area.On("actionbars") and not (sb and FX.LevelBar and FX.LevelBar(sb, from, to)) then
			local bar = OwnRaw("MainStatusTrackingBarContainer")
			if bar and bar:IsVisible() then
				FX.ShowOn(bar, "level", "bar", Level.BAR_SPILL)
			end
		end
	end
	Perf.C_Timer.After(motion and Level.NOTICE_AT or 0, Level.Notice)
end

Level.OnEvent = Perf.Shared("OnEvent of Level Up", function(_, event, ...)
	if event == "PLAYER_XP_UPDATE" then
		Level.Track()
		-- (the card's Spirit: its base value now, its change at the level the gain)
		if Level.CardOn() then
			MelloUI.LevelCard.Note()
		end
	else
		Level.Up(...)
	end
end, "event")

-- its event while the option is on (and the module): Level Up's or the Level Up Card's
function Level.Listen()
	local on = M.isEnabled and M.db ~= nil and (M.db.levelUp ~= false or M.db.levelCard ~= false)
	if not (on or Level.frame) then
		return
	end
	if not Level.frame then
		Level.frame = CreateFrame("Frame")
		Perf.SetScript(Level.frame, "OnEvent", Level.OnEvent)
	end
	if on then
		Level.frame:RegisterEvent("PLAYER_LEVEL_UP")
		Level.frame:RegisterUnitEvent("PLAYER_XP_UPDATE", "player")
		Level.Track()
		if Level.CardOn() then
			MelloUI.LevelCard.Note()
		end
	else
		Level.frame:UnregisterAllEvents()
	end
end
M.Level = Level   -- (the tests)

--------------------------------------------------------------------------------
-- XP Gain (0.22.1; the user, 2026-10-14: "build all 5" to BuildData/output/animation_previews_2, 1. XP bar): the
-- stretch of the game's XP bar just gained lights up while a light runs along it to the new end (MelloUI.FrameFX, its
-- "xp" landing, on that stretch's rect: FX.ShowAt). Nothing of the game's bar is written or held back -- its fill
-- moves as it always has. Not a level gained (Level Up's), a bar not shown, XP that reads secret; not under Reduce
-- Motion. (One look C13b: Tweaks', no switch over it; until then Unit Frames', under Unit Frame Tweaks.)
--------------------------------------------------------------------------------

local XP = { SPILL = { 16, 8 }, MIN_W = 4, ROWS = { "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" },
	EXPERIENCE = 4, PREVIEW = 0.08, at = nil, max = nil }

-- the game's XP bar shown now (the main or the second status bar row's Experience bar): its StatusBar. (1.2.0)
-- `kind`: another of the game's bars there ("Reputation", Reputation Gain's), its index `fallback`
function XP.Bar(kind, fallback)
	local info = rawget(_G, "StatusTrackingBarInfo")
	local index = info and info.BarsEnum and info.BarsEnum[kind or "Experience"] or fallback or XP.EXPERIENCE
	for _, name in ipairs(XP.ROWS) do
		local row = OwnRaw(name)
		local bar = type(row) == "table" and type(row.bars) == "table" and row.bars[index]
		local sb = type(bar) == "table" and bar.StatusBar
		if sb and sb:IsVisible() then
			return sb
		end
	end
	return nil
end

-- the player's XP and the level's (nil: secret, none)
function XP.Read()
	local okX, x = pcall(UnitXP, "player")
	local okM, m = pcall(UnitXPMax, "player")
	x, m = okX and Num(x) or nil, okM and Num(m) or nil
	if x and m and m > 0 then
		return x, m
	end
	return nil
end

-- the light from `old` to `now` (of `max`) on the bar
function XP.Play(old, now, max)
	local FX = MelloUI.FrameFX
	local sb = XP.Bar()
	if not (FX and FX.ShowAt and sb) or MelloUI.Anim.reduceMotion then
		return
	end
	local l, b, r, t = FX.Rect(sb)
	if not l then
		return
	end
	local w = r - l
	local x1 = l + w * math.min(1, now / max)
	local x0 = math.min(l + w * math.max(0, old / max), x1 - XP.MIN_W)
	FX.ShowAt(math.max(l, x0), b, x1, t, "xp", "gain", XP.SPILL)
end

function XP.Update()
	local old, oldMax = XP.at, XP.max
	local now, max = XP.Read()
	XP.at, XP.max = now, max
	if now and old and max == oldMax and now > old and M.isEnabled and M.db and M.db.xpGain ~= false
		and Area.On("actionbars") then
		XP.Play(old, now, max)
	end
end

XP.OnEvent = Perf.Shared("OnEvent of XP Gain", function(_, event, unit)
	if event == "PLAYER_ENTERING_WORLD" then
		XP.at, XP.max = XP.Read()
	elseif unit == "player" then
		XP.Update()
	end
end, "event")

-- its events while the option is on (and the module)
function XP.Listen()
	-- (2.1.6: and the experience bar MelloUI's -- the Action Bars area, MelloUI.Area)
	local on = M.isEnabled and M.db ~= nil and M.db.xpGain ~= false and Area.On("actionbars")
	if not (on or XP.frame) then
		return
	end
	if not XP.frame then
		XP.frame = CreateFrame("Frame")
		Perf.SetScript(XP.frame, "OnEvent", XP.OnEvent)
	end
	if on then
		XP.frame:RegisterEvent("PLAYER_XP_UPDATE")
		XP.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		XP.at, XP.max = XP.Read()
	else
		XP.frame:UnregisterAllEvents()
		XP.at, XP.max = nil, nil
	end
end
M.XP = XP   -- (the tests)

--------------------------------------------------------------------------------
-- Quest XP (2.1.116; the user, 2026-12-05: "highlights in yellow the amount of xp on the xp bar that you would gain
-- from turning in quests, to a maximum of the current xp bar (dont wrap to the next level)", then "Completed only",
-- "On by default", "Fixed yellow"): past the fill of each Experience bar (the main row's and the second row's, ours or
-- the game's) a yellow stretch of ours as long as the XP of the quests in the log that are ready to turn in
-- (GetQuestLogRewardXP: at your level), never past the bar's end. A texture of ours on the bar's StatusBar, anchored
-- to its fill's right edge (it rides with the fill); shown and hidden with the bar itself. The game's bar is never
-- written. Its events, and a size hook on each bar it lays on, only while the option is on.
-- (2.1.117, the user's pick "A" of ChatGPT's two takes, 2026-12-09) On a bar wearing Oldschool's Book fill the stretch is
-- the amber glass painted for it (Tools/make_book_questxp.py: laid out as the fill's strip), the part of it it covers
-- as the bar shows its fill, so the two meet as one glass and its rounded end only at the bar's end; on any other fill
-- the fixed yellow, in the Bar Texture the Experience bars wear. Looked at again when the look or the bars' settings change.
--------------------------------------------------------------------------------

local QuestXP = { COLOUR = { 1, 0.82, 0, 0.55 }, OVER_RESTED = { 1, 0.82, 0, 0.85 },
	KEY = "Tweaks: Quest XP", tex = setmetatable({}, { __mode = "k" }),
	GLASS = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\QuestXP\\glass",
	worn = setmetatable({}, { __mode = "k" }),   -- [stretch] = the glass, or the Bar Texture and yellow it wears
	over = setmetatable({}, { __mode = "k" }),   -- [bar] = the rested look laid over the yellow (#74)
	hooked = setmetatable({}, { __mode = "k" }), tipHooked = setmetatable({}, { __mode = "k" }), queued = false,
	TIP_MAX = 10,   -- (the quests the tooltip names; the rest "and N more")
	-- (the user, 2026-12-05, a screenshot: "Finished quests: 1 / Turn them in for +90 XP (1%) / The Magical City of
	-- Dalaran   90" -- lines on the bar's tooltip)
	TEXT = { head = "Finished quests: %d", sum = "Turn them in for +%s XP (%d%%)", more = "and %d more" } }

function QuestXP.On()
	return M.isEnabled and M.db ~= nil and M.db.questXP ~= false and Area.On("actionbars") and true or false
end

-- the XP of the quests in the log ready to turn in (0: none, or nothing readable); with `list`, each such quest added
-- to it as { title, xp } in the log's order (the tooltip sorts them by XP)
function QuestXP.Sum(list)
	local log, get = C_QuestLog, rawget(_G, "GetQuestLogRewardXP")
	if not (log and log.GetNumQuestLogEntries and log.GetInfo and log.IsComplete and type(get) == "function") then
		return 0
	end
	local okN, n = pcall(log.GetNumQuestLogEntries)
	n = okN and Num(n) or 0
	local sum = 0
	for i = 1, n do
		local okI, info = pcall(log.GetInfo, i)
		local id = okI and type(info) == "table" and not info.isHeader and Num(info.questID)
		if id then
			local okC, done = pcall(log.IsComplete, id)
			if okC and done == true then
				local okX, xp = pcall(get, id)
				xp = okX and Num(xp)
				if xp and xp > 0 then
					sum = sum + xp
					if list then
						local title = info.title
						list[#list + 1] = { title = type(title) == "string" and title or "?", xp = xp }
					end
				end
			end
		end
	end
	return sum
end

-- each Experience bar's StatusBar (shown or not: our stretch hides with its bar)
function QuestXP.Bars()
	local info = rawget(_G, "StatusTrackingBarInfo")
	local index = info and info.BarsEnum and info.BarsEnum.Experience or XP.EXPERIENCE
	local out = {}
	for _, name in ipairs(XP.ROWS) do
		local row = OwnRaw(name)
		local bar = type(row) == "table" and type(row.bars) == "table" and row.bars[index]
		local sb = type(bar) == "table" and bar.StatusBar
		if type(sb) == "table" and sb.GetStatusBarTexture then
			out[#out + 1] = sb
		end
	end
	return out
end

-- the glass painted for the fill the Experience bars wear (Oldschool's Book fill), or nil: asked of Bar Textures,
-- which lays the look's fill (its own state), never read back from a bar's texture -- the user's game, 2026-12-09:
-- "It still has its old texture" (the client answers an addon file's GetTexture other than the path set)
function QuestXP.GlassFor()
	local BB = MelloUI.Kit and MelloUI.Kit.BookBar
	local book = BB and BB.Fill and BB.Fill()
	local textures = MelloUI:GetModule("BarTextures")
	local worn = textures and textures.LookFillOf and textures.LookFillOf("statusbars")
	return type(book) == "string" and worn == book and QuestXP.GLASS or nil
end

-- the Bar Texture the Experience bars wear, for the yellow; nil: the game's art, or a look's own painting (a plain
-- yellow then)
function QuestXP.FillFor()
	local textures = MelloUI:GetModule("BarTextures")
	if not (textures and textures.PreviewTexture) or (textures.LookFillOf and textures.LookFillOf("statusbars")) then
		return nil
	end
	return (textures.PreviewTexture("statusbars"))
end

-- the game's rested fill on a bar (its texture), or nil
function QuestXP.Rested(sb)
	local bar = sb:GetParent()
	local t = rawget(sb, "ExhaustionLevelFillBar") or (type(bar) == "table" and rawget(bar, "ExhaustionLevelFillBar"))
	return type(t) == "table" and t.GetVertexColor and t or nil
end

-- (the user, 2026-12-06: "the rested xp bar is showing BEHIND the yellow quest bar right now, lets put it in front";
-- drawing the yellow under the game's rested fill hid it whole -- under the bar's track too)
-- The yellow stays over the bar, and the shorter of it and the rested stretch (both start at the fill) shows in front,
-- so both ends can be seen. Rested the shorter: a second texture of ours over the yellow wears the rested fill's own
-- look -- its texture or atlas, colour, alpha and blend, read each lay. Rested as long or longer: the yellow alone, a
-- stronger one (OVER_RESTED), the game's rested fill going on past it. The game's fill is never written.
QuestXP.RESTED_FALLBACK = { 0.0, 0.39, 0.88, 0.6 }   -- (Bar Textures' rested blue: the fill unreadable)

local function Dress(o, rested)
	local ok = rested and pcall(function()
		local atlas = rested.GetAtlas and rested:GetAtlas()
		if type(atlas) == "string" and atlas ~= "" then
			o:SetAtlas(atlas)
		else
			local file = rested:GetTexture()
			if file == nil then
				error("none")
			end
			o:SetTexture(file)
			o:SetTexCoord(rested:GetTexCoord())
		end
		o:SetVertexColor(rested:GetVertexColor())
		o:SetAlpha(rested:GetAlpha())
		o:SetBlendMode(rested:GetBlendMode())
	end)
	if not ok then
		local c = QuestXP.RESTED_FALLBACK
		o:SetColorTexture(c[1], c[2], c[3], c[4])
		o:SetAlpha(1)
		o:SetBlendMode("BLEND")
	end
end

-- the stretch on one bar: `share` of its width (0: hidden), from `from` of it (the fill's end); the rested XP is
-- `rest` of the width
function QuestXP.LayOn(sb, from, share, rest)
	local t = QuestXP.tex[sb]
	local o = QuestXP.over[sb]
	local fill = sb:GetStatusBarTexture()
	local w = Num(sb:GetWidth())
	if not (share > 0 and fill and w and w > 0) then
		if t then
			t:Hide()
		end
		if o then
			o:Hide()
		end
		return
	end
	if not t then
		t = sb:CreateTexture(nil, "ARTWORK", nil, 3)
		QuestXP.tex[sb] = t
	end
	local rested = QuestXP.Rested(sb)
	local shown = rest > 0 and rested ~= nil and rested:IsShown()
	local glass = QuestXP.GlassFor()
	local file = not glass and QuestXP.FillFor() or nil
	local colour = shown and rest >= share and QuestXP.OVER_RESTED or QuestXP.COLOUR
	local wear = glass or (file or "") .. colour[4]
	if QuestXP.worn[t] ~= wear then
		QuestXP.worn[t] = wear
		if glass then
			t:SetTexture(glass)
			t:SetVertexColor(1, 1, 1, 1)
		elseif file then
			t:SetTexture(file)
			t:SetVertexColor(unpack(colour))
		else
			t:SetVertexColor(1, 1, 1, 1)
			t:SetColorTexture(unpack(colour))
			t:SetTexCoord(0, 1, 0, 1)
		end
	end
	if glass or file then
		-- (the strip's part the stretch covers, as the bar shows its fill: from the fill's end on)
		t:SetTexCoord(from, math.min(1, from + share), 0, 1)
	end
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", fill, "TOPRIGHT", 0, 0)
	t:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT", 0, 0)
	t:SetWidth(math.max(1, w * share))
	t:Show()
	if shown and rest < share then
		if not o then
			o = sb:CreateTexture(nil, "ARTWORK", nil, 4)
			QuestXP.over[sb] = o
		end
		Dress(o, rested)
		o:ClearAllPoints()
		o:SetPoint("TOPLEFT", fill, "TOPRIGHT", 0, 0)
		o:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT", 0, 0)
		o:SetWidth(math.max(1, w * rest))
		o:Show()
	elseif o then
		o:Hide()
	end
end

function QuestXP.Lay()
	QuestXP.queued = false
	local on = QuestXP.On()
	local from, share, rest = 0, 0, 0
	if on then
		local cur, max = XP.Read()
		if cur and max and cur < max then
			local quest = math.min(QuestXP.Sum(), max - cur)
			from, share = cur / max, quest / max
			local get = rawget(_G, "GetXPExhaustion")
			local ok, rested = false, nil
			if type(get) == "function" then
				ok, rested = pcall(get)
			end
			rested = ok and Num(rested) or 0
			rest = rested / max
		end
	end
	local now = {}
	for _, sb in ipairs(QuestXP.Bars()) do
		now[sb] = true
		if on and not QuestXP.hooked[sb] then
			QuestXP.hooked[sb] = true
			Perf.HookScript(sb, "OnSizeChanged", QuestXP.Soon)
			QuestXP.HookTip(sb)
		end
		QuestXP.LayOn(sb, from, share, rest)
	end
	-- (a bar laid on before, no longer one of the rows': ours given back to the game's, or the other way)
	for sb, t in pairs(QuestXP.tex) do
		if not now[sb] then
			t:Hide()
			if QuestXP.over[sb] then
				QuestXP.over[sb]:Hide()
			end
		end
	end
end

-- the bar's tooltip: the finished quests' lines added under what the game wrote (its rested text), or a tooltip of
-- ours on the bar when the game wrote none. A fresh tooltip each time the game's rebuilds it (never a line twice).
local function Fmt(n)
	local breakUp = rawget(_G, "BreakUpLargeNumbers")
	return type(breakUp) == "function" and breakUp(n) or tostring(n)
end

function QuestXP.AddLines(tip)
	local list = {}
	local sum = QuestXP.Sum(list)
	local _, max = XP.Read()
	if sum <= 0 or not max then
		return false
	end
	-- (the user, 2026-12-05: "order the quests in the tooltip from high to low"; a tie in the log's order)
	for i, q in ipairs(list) do
		q.at = i
	end
	table.sort(list, function(a, b)
		if a.xp ~= b.xp then
			return a.xp > b.xp
		end
		return a.at < b.at
	end)
	local T = QuestXP.TEXT
	tip:AddLine(" ")
	tip:AddLine(W.Tr(T.head):format(#list), 1, 0.82, 0)
	tip:AddLine(W.Tr(T.sum):format(Fmt(sum), math.floor(sum / max * 100)), 1, 1, 1)
	for i, q in ipairs(list) do
		if i > QuestXP.TIP_MAX then
			tip:AddLine("  " .. W.Tr(T.more):format(#list - QuestXP.TIP_MAX), 0.7, 0.7, 0.7)
			break
		end
		tip:AddDoubleLine("  " .. q.title, Fmt(q.xp), 1, 0.82, 0, 1, 1, 1)
	end
	tip:Show()
	QuestXP.tipLines = tip:NumLines()
	return true
end

-- (the game's rested tooltip just built: ours under it)
function QuestXP.AfterGameTip()
	if QuestXP.On() and GameTooltip:IsShown() then
		QuestXP.AddLines(GameTooltip)
	end
end

-- (the mouse on the bar, the game's OnEnter done: ours, unless the game's tooltip already carries them)
function QuestXP.Enter(bar)
	if not QuestXP.On() then
		return
	end
	local tip = GameTooltip
	if tip:IsShown() then
		if tip:NumLines() ~= QuestXP.tipLines then
			QuestXP.AddLines(tip)
		end
		return
	end
	tip:SetOwner(bar, "ANCHOR_TOP")
	if not QuestXP.AddLines(tip) then
		tip:Hide()
	end
end

function QuestXP.Leave(bar)
	if GameTooltip:GetOwner() == bar then
		GameTooltip:Hide()
	end
	QuestXP.tipLines = nil
end

-- (once per bar, while the option is on: its mouse and its rested tick's tooltip builder)
function QuestXP.HookTip(sb)
	local bar = sb:GetParent()
	if not bar or QuestXP.tipHooked[bar] then
		return
	end
	QuestXP.tipHooked[bar] = true
	local mouse = bar.IsMouseEnabled and bar:IsMouseEnabled() and bar or sb
	Perf.HookScript(mouse, "OnEnter", function()
		QuestXP.Enter(mouse)
	end)
	Perf.HookScript(mouse, "OnLeave", function()
		QuestXP.Leave(mouse)
	end)
	local tick = rawget(bar, "ExhaustionTick")
	if type(tick) == "table" and type(tick.ExhaustionToolTipText) == "function" then
		hooksecurefunc(tick, "ExhaustionToolTipText", QuestXP.AfterGameTip)
	end
end

-- (laid once on the next frame, however many events came)
QuestXP.Soon = Perf.Shared("Quest XP: the bar laid again", function()
	if not QuestXP.queued and (QuestXP.On() or next(QuestXP.tex)) then
		QuestXP.queued = true
		C_Timer.After(0, QuestXP.Lay)
	end
end)

QuestXP.EVENTS = { "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP",
	"PLAYER_ENTERING_WORLD", "UPDATE_EXHAUSTION" }

-- its events while the option is on (and the module, and the Action Bars area)
function QuestXP.Listen()
	local on = QuestXP.On()
	if on and not QuestXP.frame then
		QuestXP.frame = CreateFrame("Frame")
		Perf.SetScript(QuestXP.frame, "OnEvent", QuestXP.Soon)
	end
	if QuestXP.frame then
		if on then
			for _, e in ipairs(QuestXP.EVENTS) do
				QuestXP.frame:RegisterEvent(e)
			end
		else
			QuestXP.frame:UnregisterAllEvents()
		end
	end
	-- (a look hands its fill in, or takes it back: the glass or the yellow again -- a post-hook on Bar Textures' own)
	local textures = on and not QuestXP.fillHooked and MelloUI:GetModule("BarTextures")
	if textures and textures.SetLookFill then
		QuestXP.fillHooked = true
		hooksecurefunc(textures, "SetLookFill", QuestXP.Soon)
	end
	QuestXP.Soon()
end
-- (ours stand in for the game's bars, or go: the stretch on the bars that stand now)
MelloUI:On("ownbars", function()
	QuestXP.Soon()
end, QuestXP.KEY)
-- (the bars' fill another: the look switched, or a setting that picks it -- the glass or the yellow again)
MelloUI:On("look:actionbars", function()
	QuestXP.Soon()
end, QuestXP.KEY)
MelloUI:On("setting", function(name)
	if name == "ActionBarPanel" or name == "BarTextures" then
		QuestXP.Soon()
	end
end, QuestXP.KEY)
MelloUI:On("module", function(name)
	if name == "BarTextures" then
		QuestXP.Soon()
	end
end, QuestXP.KEY)
M.QuestXP = QuestXP   -- (the tests, /run MelloUI.Modules...QuestXP.Sum())

--------------------------------------------------------------------------------
-- Duels, Faster Auto Loot, Screen Effects, Game Popups (2.1.117; the user, 2026-12-06: "a handful of things I'm getting
-- from Leatrix Plus. Being able to block duals (with options to allow from guild and communities) ... Configuring Weather
-- density, and Disabling the drunken haze effect, as well as a faster auto loot", then "an option to change the ones
-- there that can be changed and normally cant", then "toggle off things like the unspent talent point message, or
-- unopened items in your inventory"; "Split by kind", "Some on": Faster Auto Loot on, the rest off)
--------------------------------------------------------------------------------

-- a name as compared: no realm, lower case (nil: none, or secret)
local function BareName(name)
	if type(name) ~= "string" or (issecretvalue and issecretvalue(name)) or name == "" then
		return nil
	end
	return (name:match("^([^%-]+)") or name):lower()
end

-- Block Duels: a challenge declined at once (the game's own popup closed), unless the challenger is in your guild or
-- one of your communities and that is allowed; each one declined said in chat (Chat Notices). Its event only while on.
local Duel = {}

function Duel.On()
	return M.isEnabled and M.db ~= nil and M.db.blockDuels == true
end

function Duel.InGuild(bare)
	if not (IsInGuild and IsInGuild()) then
		return false
	end
	local GI = rawget(_G, "C_GuildInfo")
	if GI and type(GI.MemberExistsByName) == "function" then
		local ok, yes = pcall(GI.MemberExistsByName, bare)
		if ok and yes == true then
			return true
		end
	end
	local count, info = rawget(_G, "GetNumGuildMembers"), rawget(_G, "GetGuildRosterInfo")
	if type(count) ~= "function" or type(info) ~= "function" then
		return false
	end
	local okN, n = pcall(count)
	n = okN and Num(n) or 0
	for i = 1, n do
		local ok, name = pcall(info, i)
		if ok and BareName(name) == bare then
			return true
		end
	end
	return false
end

function Duel.InCommunity(bare)
	local club = rawget(_G, "C_Club")
	if not (club and club.GetSubscribedClubs and club.GetClubMembers and club.GetMemberInfo) then
		return false
	end
	local guildType = Enum and Enum.ClubType and Enum.ClubType.Guild
	local ok, clubs = pcall(club.GetSubscribedClubs)
	for _, c in ipairs(ok and type(clubs) == "table" and clubs or {}) do
		if type(c) == "table" and c.clubId and c.clubType ~= guildType then
			local okM, members = pcall(club.GetClubMembers, c.clubId)
			for _, id in ipairs(okM and type(members) == "table" and members or {}) do
				local okI, m = pcall(club.GetMemberInfo, c.clubId, id)
				if okI and type(m) == "table" and BareName(m.name) == bare then
					return true
				end
			end
		end
	end
	return false
end

function Duel.Allowed(name)
	local bare = BareName(name)
	if not bare then
		return false
	end
	local db = M.db
	return (db.duelGuild ~= false and Duel.InGuild(bare)) or (db.duelCommunities ~= false and Duel.InCommunity(bare))
end

Duel.OnEvent = Perf.Shared("Block Duels: a challenge", function(_, _, name)
	if not Duel.On() or Duel.Allowed(name) then
		return
	end
	local cancel = rawget(_G, "CancelDuel")
	if type(cancel) == "function" then
		pcall(cancel)
	end
	MelloUI:Notice("Declined a duel from %s.", name)
end, "event")

function Duel.Listen()
	if Duel.On() and not Duel.frame then
		Duel.frame = CreateFrame("Frame")
		Perf.SetScript(Duel.frame, "OnEvent", Duel.OnEvent)
	end
	if Duel.frame then
		if Duel.On() then
			Duel.frame:RegisterEvent("DUEL_REQUESTED")
		else
			Duel.frame:UnregisterAllEvents()
		end
	end
end
M.Duel = Duel

-- Faster Auto Loot: as the loot window is ready and the game says it is an auto loot (its setting and its modifier
-- key read already: LOOT_READY's own flag), every slot taken at once, last first -- at most once each 0.3 s, never
-- with an item on the cursor. What cannot be looted (a master loot's item, a full bag) stays in the window as ever.
local Loot = { GAP = 0.3, last = 0 }

function Loot.On()
	return M.isEnabled and M.db ~= nil and M.db.fastLoot == true
end

Loot.OnEvent = Perf.Shared("Faster Auto Loot: the loot ready", function(_, _, autoLoot)
	if not (Loot.On() and autoLoot == true) then
		return
	end
	local now = GetTime()
	if now - Loot.last < Loot.GAP then
		return
	end
	Loot.last = now
	local cursor = rawget(_G, "GetCursorInfo")
	if type(cursor) == "function" and cursor() then
		return
	end
	local count, take = rawget(_G, "GetNumLootItems"), rawget(_G, "LootSlot")
	if type(count) ~= "function" or type(take) ~= "function" then
		return
	end
	local ok, n = pcall(count)
	n = ok and Num(n) or 0
	for i = n, 1, -1 do
		pcall(take, i)
	end
end, "event")

function Loot.Listen()
	if Loot.On() and not Loot.frame then
		Loot.frame = CreateFrame("Frame")
		Perf.SetScript(Loot.frame, "OnEvent", Loot.OnEvent)
	end
	if Loot.frame then
		if Loot.On() then
			Loot.frame:RegisterEvent("LOOT_READY")
		else
			Loot.frame:UnregisterAllEvents()
		end
	end
end
M.Loot = Loot

-- Screen Effects: the game's own settings (cvars), several past what its menus reach. Each one's switch writes its
-- slider's value (No Drunken Haze: ffxGlow 0); the player's own value is kept once, before the first write (db's
-- keptCVars: a personal key, never in a profile), and written back as the switch goes off or the module does. A
-- setting this client does not have is left alone (its rows not laid: Core/ConfigLayout.lua asks Screen.Has).
-- The ranges are the user's to try in the game: the client keeps what it accepts.
-- Never written in a session: on Forever CVAR_UPDATE is a synchronous event, so the game's own handlers run inside
-- MelloUI's SetCVar and keep its taint (blocked actions, as Combined Bags did in 2.1.115: Modules/BagWindow.lua's
-- SetCombined). They are written only at MelloUI's own ADDON_LOADED and at the logout or /reload (PLAYER_LOGOUT); a
-- change in a session asks for a /reload.
local Screen = {
	LIST = {
		{ key = "weather", cvar = "weatherDensity", fmt = "%d" },
		{ key = "cameraZoom", cvar = "cameraDistanceMaxZoomFactor", fmt = "%.1f" },
		{ key = "viewDistance", cvar = "farclip", fmt = "%d" },
		{ key = "terrainDistance", cvar = "horizonStart", fmt = "%d" },
		{ key = "grassDistance", cvar = "groundEffectDist", fmt = "%d" },
		{ key = "grassDensity", cvar = "groundEffectDensity", fmt = "%d" },
		{ key = "particles", cvar = "particleDensity", percent = true },
		{ key = "noDrunkHaze", cvar = "ffxGlow", fixed = "0", switch = "noDrunkHaze" },
	},
}

function Screen.Read(cvar)
	local get = C_CVar and C_CVar.GetCVar
	if type(get) ~= "function" then
		return nil
	end
	local ok, v = pcall(get, cvar)
	if not ok or type(v) ~= "string" or (issecretvalue and issecretvalue(v)) then
		return nil
	end
	return v
end

-- (the configurator: a setting's rows only where the client has its cvar)
function Screen.Has(cvar)
	return Screen.Read(cvar) ~= nil
end
MelloUI.ScreenEffects = Screen

function Screen.Switch(e)
	return e.switch or (e.key .. "On")
end

-- `on`: the module is (or will be, at the load) on
function Screen.Wanted(e, on)
	return on and M.db ~= nil and M.db[Screen.Switch(e)] == true
end

function Screen.Kept()
	local db = M.db
	if type(db.keptCVars) ~= "table" then
		db.keptCVars = {}
	end
	return db.keptCVars
end

-- the value to write for a setting now (a string)
function Screen.Value(e, current)
	if e.fixed then
		return e.fixed
	end
	local v = Num(M.db[e.key])
	if not v then
		return nil
	end
	if e.percent then
		-- (particleDensity is 0 to 1 on some clients, 10 to 100 on others: the player's own value says which)
		local own = tonumber(Screen.Kept()[e.cvar] or current)
		if own and own <= 1 then
			return string.format("%.2f", v / 100)
		end
		return string.format("%d", v)
	end
	return string.format(e.fmt or "%s", v)
end

-- the value a setting should have, when it differs from what it has now (else nil)
function Screen.Change(e, on)
	local current = Screen.Read(e.cvar)
	if current == nil then
		return nil
	end
	if Screen.Wanted(e, on) then
		local v = Screen.Value(e, current)
		return v ~= current and v or nil
	end
	local kept = Screen.Kept()[e.cvar]
	return kept ~= nil and kept ~= current and kept or nil
end

-- (only from Screen.ApplyAll: at the load and the logout)
function Screen.Apply(e, on)
	local current = Screen.Read(e.cvar)
	if current == nil or not (C_CVar and C_CVar.SetCVar) then
		return
	end
	local kept = Screen.Kept()
	if Screen.Wanted(e, on) then
		if kept[e.cvar] == nil then
			kept[e.cvar] = current   -- the player's own, before the first write
		end
		local v = Screen.Value(e, current)
		if v and v ~= current then
			pcall(C_CVar.SetCVar, e.cvar, v)
		end
	elseif kept[e.cvar] ~= nil then
		pcall(C_CVar.SetCVar, e.cvar, kept[e.cvar])
		kept[e.cvar] = nil
	end
end

function Screen.ApplyAll(on)
	if not M.db then
		return
	end
	for _, e in ipairs(Screen.LIST) do
		Screen.Apply(e, on)
	end
end

-- a change in the session: the game's settings follow at the next /reload
function Screen.AskReload(on)
	if not M.db then
		return
	end
	for _, e in ipairs(Screen.LIST) do
		if Screen.Change(e, on) then
			MelloUI:AskReload("Screen Effects change at the next /reload: type /reload to see them.")
			return
		end
	end
end

-- the logout or /reload: the game's settings as the next load wants them
Screen.frame = CreateFrame("Frame")
Screen.frame:RegisterEvent("PLAYER_LOGOUT")
Screen.frame:SetScript("OnEvent", function()
	Screen.ApplyAll(M.isEnabled)
end)

-- a setting's entry by one of its option keys
function Screen.ByKey(key)
	for _, e in ipairs(Screen.LIST) do
		if key == e.key or key == Screen.Switch(e) then
			return e
		end
	end
	return nil
end
M.Screen = Screen

-- Game Popups: the game's yellow help popups (HelpTip, the micro menu's alerts) for unspent talent points and for
-- unopened items in your bags made invisible as they show -- told by what they point at, in any language: the talent
-- button, or a bag button or a bag window and what is in it. Only their look is changed (SetAlpha): the game's own
-- HelpTip and alert functions are never called from these hooks, since the game's windows and tutorials run the same
-- code and a call from here leaves MelloUI's taint in it (blocked actions). The option off, they show again. Hooked the first time either option is on. The last few seen, for /run
-- MelloUI:GetModule("Tweaks").Popups.Dump(print).
local Popups = { seen = {}, SEEN = 10,
	TALENT = { "TalentMicroButton", "PlayerSpellsMicroButton" },
	BAGS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
		"CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton", "BagsBar", "MicroButtonAndBagsBar",
		"ContainerFrameCombinedBags", "MelloUIBagWindow", "MelloUIBagBar" },
	PREFIX = { "ContainerFrame" }, faded = setmetatable({}, { __mode = "k" }) }

function Popups.Any()
	local db = M.db
	return M.isEnabled and db ~= nil and (db.hideTalentAlert == true or db.hideBagAlert == true)
end

-- `frame` is, or is in, one of `names` (one of ours standing in for it counts: MelloUI.OwnBars)
local function Within(frame, names, prefixes)
	local OB = MelloUI.OwnBars
	local want = {}
	for _, n in ipairs(names) do
		local g = rawget(_G, n)
		if g then
			want[g] = true
		end
		local own = OB and OB.Frame and OB.Frame(n)
		if own then
			want[own] = true
		end
	end
	local f, depth = frame, 0
	while type(f) == "table" and depth < 12 do
		if want[f] then
			return true
		end
		local okN, name = pcall(f.GetName, f)
		if okN and type(name) == "string" then
			for _, p in ipairs(prefixes or {}) do
				if name:sub(1, #p) == p then
					return true
				end
			end
		end
		local okP, parent = pcall(f.GetParent, f)
		f = okP and parent or nil
		depth = depth + 1
	end
	return false
end

-- what a popup pointing at `target` is: "talent", "bags" or nil
function Popups.Kind(target)
	if Within(target, Popups.TALENT) then
		return "talent"
	end
	if Within(target, Popups.BAGS, Popups.PREFIX) then
		return "bags"
	end
	return nil
end

function Popups.Blocked(kind)
	local db = M.db
	return Popups.Any() and ((kind == "talent" and db.hideTalentAlert == true) or (kind == "bags" and db.hideBagAlert == true))
end

function Popups.Note(text, target, kind, closed)
	local okN, name = pcall(function()
		return target and target:GetName()
	end)
	table.insert(Popups.seen, 1, { text = type(text) == "string" and text or "?", target = okN and name or "?",
		kind = kind or "-", closed = closed })
	Popups.seen[Popups.SEEN + 1] = nil
end

-- a popup's frame made invisible, or shown again when one we faded is used for a popup that is let through (the
-- game reuses its HelpTip frames)
function Popups.Fade(frame, closed)
	if type(frame) ~= "table" or type(frame.SetAlpha) ~= "function" then
		return
	end
	if closed then
		Popups.faded[frame] = true
		frame:SetAlpha(0)
	elseif Popups.faded[frame] then
		Popups.faded[frame] = nil
		frame:SetAlpha(1)
	end
end

function Popups.Dump(out)
	out = out or print
	for _, s in ipairs(Popups.seen) do
		out(("%s -> %s [%s]%s"):format(s.text, tostring(s.target), s.kind, s.closed and " closed" or ""))
	end
	if #Popups.seen == 0 then
		out("Game Popups: none seen this session.")
	end
end

-- the frame HelpTip:Show just made for `info`: a child of `parent` holding that info (read only: no HelpTip function
-- is called)
function Popups.TipFrame(parent, info)
	if type(parent) ~= "table" or type(parent.GetChildren) ~= "function" or type(info) ~= "table" then
		return nil
	end
	local function Find(...)
		for i = 1, select("#", ...) do
			local child = select(i, ...)
			if type(child) == "table" and rawget(child, "info") == info then
				return child
			end
		end
		return nil
	end
	local ok, found = pcall(function()
		return Find(parent:GetChildren())
	end)
	return ok and found or nil
end

-- HelpTip:Show(parent, info, relativeRegion)
function Popups.AfterHelpTip(_, parent, info, region)
	if not Popups.Any() then
		return
	end
	local target = region or parent
	local text = type(info) == "table" and info.text or nil
	local kind = Popups.Kind(target)
	local closed = Popups.Blocked(kind)
	Popups.Note(text, target, kind, closed)
	Popups.Fade(Popups.TipFrame(parent, info), closed)
end

-- MainMenuMicroButton_ShowAlert(alert or button, text, ...): an alert frame of its own (an older client) closed
-- here; a HelpTip (a newer one) is closed by the hook above
function Popups.AfterMicroAlert(alert, text)
	if not Popups.Any() or type(alert) ~= "table" then
		return
	end
	local target = alert
	local okP, _, rel = pcall(alert.GetPoint, alert, 1)
	if okP and type(rel) == "table" then
		target = rel
	end
	local kind = Popups.Kind(target) or Popups.Kind(alert)
	local closed = Popups.Blocked(kind)
	Popups.Note(text, target, kind, closed)
	-- (only an alert frame: never the button an alert is shown for)
	local okN, name = pcall(alert.GetName, alert)
	local isAlert = rawget(alert, "CloseButton") ~= nil or (okN and type(name) == "string" and name:find("Alert", 1, true))
	if isAlert then
		Popups.Fade(alert, closed)
	end
end

function Popups.Listen()
	if not Popups.Any() then
		-- (switched off: the hooks do nothing from here on, and the game uses its frames again for other tips)
		for frame in pairs(Popups.faded) do
			Popups.Fade(frame, false)
		end
		return
	end
	if Popups.hooked then
		return
	end
	Popups.hooked = true
	local HT = rawget(_G, "HelpTip")
	if type(HT) == "table" and type(HT.Show) == "function" then
		hooksecurefunc(HT, "Show", Popups.AfterHelpTip)
	end
	if type(rawget(_G, "MainMenuMicroButton_ShowAlert")) == "function" then
		hooksecurefunc("MainMenuMicroButton_ShowAlert", Popups.AfterMicroAlert)
	end
end
M.Popups = Popups

--------------------------------------------------------------------------------
-- Reputation Gain (1.2.0, animations round 4; the user 2026-10-22, "all of them" to BuildData/output/
-- animation_previews/round4_anims.html): the watched faction's bar answers as the XP bar does. A gain lights the
-- stretch just gained (XP Gain's light: FrameFX's "xp" landing on its rect); a new standing runs the bar full with a
-- burst and drains it to the new standing's share (FX.LevelBar, Level Up's) and says it: the standing in gold over its
-- rule, the faction under it (MelloUI:AnnounceMoment). The game's bar is never written. The numbers are
-- C_Reputation.GetWatchedFactionData's, the share as the game's bar draws it (the standing past this standing's
-- threshold, of the way to the next); a read that is secret or missing keeps what was known; another faction watched
-- is read again and plays nothing. Not under Reduce Motion (the notice still says a new standing). Its events only
-- while the option is on.
--------------------------------------------------------------------------------

local Rep = { REPUTATION = 1, id = nil, reaction = nil, share = nil }

-- the watched faction now: its id, standing (reaction), share of the way to the next, name; nil when none or secret
function Rep.Read()
	local api = _G.C_Reputation
	if not (api and api.GetWatchedFactionData) then
		return nil
	end
	local ok, d = pcall(api.GetWatchedFactionData)
	if not ok or type(d) ~= "table" then
		return nil
	end
	local id, reaction = Num(d.factionID), Num(d.reaction)
	local lo, hi, standing = Num(d.currentReactionThreshold), Num(d.nextReactionThreshold), Num(d.currentStanding)
	if not (id and id ~= 0 and reaction and lo and hi and standing) or hi <= lo then
		return nil
	end
	local share = (standing - lo) / (hi - lo)
	return id, reaction, share < 0 and 0 or (share > 1 and 1 or share), MelloUI.Safe.Text(d.name)
end

-- the standing's own name (the game's FACTION_STANDING_LABELn), else nil
function Rep.Standing(reaction)
	local s = _G["FACTION_STANDING_LABEL" .. reaction]
	return (type(s) == "string" and not MelloUI.Safe.IsSecret(s) and s ~= "") and s or nil
end

-- the light on the stretch from `old` to `now`
function Rep.Gain(old, now)
	local FX = MelloUI.FrameFX
	local sb = XP.Bar("Reputation", Rep.REPUTATION)
	if not (FX and FX.ShowAt and sb) or MelloUI.Anim.reduceMotion then
		return
	end
	local l, b, r, t = FX.Rect(sb)
	if not l then
		return
	end
	local w = r - l
	local x1 = l + w * now
	local x0 = math.min(l + w * old, x1 - XP.MIN_W)
	FX.ShowAt(math.max(l, x0), b, x1, t, "xp", "gain", XP.SPILL)
end

-- a new standing: the bar's run, the notice
function Rep.Up(from, to, reaction, name)
	local FX = MelloUI.FrameFX
	local sb = XP.Bar("Reputation", Rep.REPUTATION)
	if sb and FX and FX.LevelBar and not MelloUI.Anim.reduceMotion then
		FX.LevelBar(sb, from, to)
	end
	local standing = Rep.Standing(reaction)
	if standing then
		MelloUI:AnnounceMomentOf("standing", name, MelloUI.Widgets.Tr(standing), name)   -- (2.1.117: for a look's dress)
	end
end

function Rep.Update()
	local id, reaction, share, name = Rep.Read()
	if not id then
		return
	end
	local was, wasReaction, wasShare = Rep.id, Rep.reaction, Rep.share
	Rep.id, Rep.reaction, Rep.share = id, reaction, share
	if was ~= id or not (M.isEnabled and M.db and M.db.repGain ~= false and Area.On("actionbars")) then
		return
	end
	if reaction > wasReaction then
		Rep.Up(wasShare, share, reaction, name)
	elseif reaction == wasReaction and share > wasShare then
		Rep.Gain(wasShare, share)
	end
end

Rep.OnEvent = Perf.Shared("OnEvent of Reputation Gain", function(_, event)
	if event == "PLAYER_ENTERING_WORLD" then
		Rep.id = nil
	end
	Rep.Update()
end, "event")

-- its events while the option is on (and the module)
function Rep.Listen()
	local on = M.isEnabled and M.db ~= nil and M.db.repGain ~= false and Area.On("actionbars")   -- (2.1.6, as XP's)
	if not (on or Rep.frame) then
		return
	end
	if not Rep.frame then
		Rep.frame = CreateFrame("Frame")
		Perf.SetScript(Rep.frame, "OnEvent", Rep.OnEvent)
	end
	if on then
		Rep.frame:RegisterEvent("UPDATE_FACTION")
		Rep.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		Rep.id = nil
		Rep.Update()
	else
		Rep.frame:UnregisterAllEvents()
		Rep.id, Rep.reaction, Rep.share = nil, nil, nil
	end
end
M.Rep = Rep   -- (the tests)

-- (/mello player level) the level-up played on the level you have, to see it
-- (the badge turning from the one before; the notice and the quests as at a
-- level gained): Unit Frames' word, its doorway (one look C13b)
function M.SlashLevel()
	local lv = Num(UnitLevel("player"))
	local up = lv and M.isEnabled and M.db and M.db.levelUp ~= false
	local card = lv and Level.CardOn()
	if not (up or card) then
		MelloUI:Print("Level Up (Animations > Bars & Windows) and the Level Up Card (Bars > XP & Rep) are off.")
		return
	end
	if card then
		-- (1.2.4) the card for the level you have, with a small level's gains
		MelloUI.LevelCard.Preview(lv)
	end
	if up then
		Level.preview = true
		Level.Up(lv)
		Level.preview = nil
	end
end

-- (/mello player xp, 0.22.1) XP Gain's light on the bar as for a gain of
-- PREVIEW of the level
function M.SlashXP()
	local now, max = XP.Read()
	if not (now and M.isEnabled and M.db and M.db.xpGain ~= false and Area.On("actionbars") and XP.Bar()) then
		MelloUI:Print("XP Gain is off (Bars > XP & Rep), or no experience bar shows.")
		return
	end
	XP.Play(math.max(0, now - max * XP.PREVIEW), math.max(now, max * XP.PREVIEW), max)
end

--------------------------------------------------------------------------------
-- Quality Gems and Grey Out Junk (one look, stage D3: moved here from
-- Modules/Kit.lua, where they showed only on a slot the painted kit had
-- dressed; the user, 2026-10-15: look A of MelloUI-BuildData/output/
-- onelook_gems_sketch, the corner gem, on EVERY item -- the game's bags, bank
-- and guild bank and MelloUI's bag window -- and both on for everyone, while
-- Everything Off keeps them off). MelloUI.ItemGems.
--
-- Quality Gems (user, 2026-09-26: "can we also add those tooltip gems onto
-- the items in the backpack themselves, to easy as a glance separate normal
-- items from Junk Items etc"; option A of the bag gems mockup). Every item in
-- a slot of the bag windows, the bank, the guild bank and the bag window by
-- kind shows a small gem in its quality's TRUE colour, the game's own
-- (ITEM_QUALITY_COLORS: junk grey, common white, uncommon green, rare blue,
-- epic purple, legendary orange, artifact and heirloom in theirs): the
-- tooltip's gem, MelloUI.QuestInk's QI.Gem (one gem for the interface). An
-- empty slot, and a quality the game hands over secret, not at all or one
-- ITEM_QUALITY_COLORS has no colour for, shows none.
--   where       the slot's top-left corner, 2 px in from the icon's corner
--               (the icon in the rim's opening on a dressed slot), about 37 %
--               of the button's size (14 px on the 37 px slot; the mockup's
--               15 on 40); a child of the button, so it scales with it
--   layering    over the button's own art (the icon, the quality border, the
--               stack count's layer) and over its cooldown child, two levels
--               up: a level of its own (WINDOW-RULES: never tie with the
--               game's frame; between the button and its cooldown, one level
--               apart, there is none) -- and so over a dressed slot's kit
--               frames (its rim and border are regions of the button, its
--               stone's opening one level up). The diamond keeps to its
--               corner: the count stays in the bottom-right one, the
--               cooldown's time in the middle
--   the corner  the game's own marks there: the merchant's junk coin
--               (JunkIcon), the upgrade arrow (UpgradeIcon), a quest
--               starter's "!" (IconQuestTexture set to TEXTURE_ITEM_QUEST_BANG,
--               its "!" down the icon's left side) and a crafting reagent's
--               quality badge (ProfessionQualityOverlay: the game makes it
--               the first time the slot holds one, TOPLEFT -3, 2, its atlas
--               33 x 28; crafted gear wears it only while the Professions
--               window is open). While one shows, the gem steps over to the
--               top-right corner, and back when it goes: both stay readable
--               (the badge's box reaches past the middle of a 37 px slot, so
--               no corner is clear of the box itself; the top-right one is
--               the furthest from its picture, which hangs off the top-left)
--   dimmed      a slot the game dims (the search box, or an item that does
--               not fit what an open window wants: its ItemContextOverlay
--               in the game's dim mode, ItemButtonConstants.ContextMatch
--               .Standard; an older client's searchOverlay) dims its gem as
--               well. The same overlay as the runeforge glow round an item
--               the game highlights is not a dim: the gem stays bright
--   finding     a slot is found at the game's own first update of it: one
--               post-hook on the game's global SetItemButtonQuality (the
--               bags, the bank grid, the guild bank and the bag window by
--               kind all call it with the quality, poor and common too),
--               put in at Tweaks' enable, takes a slot whose parent is a
--               host -- the game's bag windows by name (ContainerFrame1..N,
--               the combined one only while it IS visible: the bag window by
--               kind holds it under a hidden holder), the bank's BankPanel,
--               a guild bank column, or a holder of the bag window by kind
--               (Gems.AddHost). Any other caller (a merchant, the loot, a
--               quest reward, a tooltip's item, the bank's bag slots) costs
--               a cached look-up and is never written on
--   when        then from the game's own updates of the slot, post-hooked on
--               the button when it is found: SetItemButtonQuality,
--               UpdateItemContextOverlay (the search's shade; each window's
--               update of a slot ends with it, the junk coin, the quest mark
--               and the reagent's badge set by then), the quest texture's
--               SetTexture (the "!" or the plain border; the bank sets it
--               before the quality: its first "!" read from the game's
--               record of the slot, questItemInfo), and the reagent badge's
--               SetShown (hooked when the gem first meets it: the
--               Professions window shows and hides crafted gear's badge on
--               its own). A gem is made the first time its slot has an item
--               to show with the switch on (nothing at login, none for an
--               empty slot), kept with the pooled button and recoloured on
--               those updates; no OnUpdate, no timer
--   the switch  one for the three windows: Tweaks' Quality Gems (on; its rows
--               on Windows > Bags / Bank / Guild Bank > Look), and Tweaks on
--               (it is while UI Modifications is: Everything Off shows none).
--               Off: every gem hidden at once, none made; a slot is found
--               only while one of the two switches is on
-- Grey Out Junk (0.16.0, user 2026-09-30: "the junk items should be
-- desaturated in the inventory"; one look D3, the user: a cover, never a
-- write on the game's picture -- the game sets its own grey on every update
-- of a slot, a picked-up item's): a slot holding a poor item (quality 0)
-- shows a grey copy of its picture just over the game's own -- a texture of
-- the button's own, in the icon's draw layer one sublevel up (under the
-- count, the borders and the overlays), on the icon's rect, desaturated --
-- made the first time the slot holds junk, following the icon: its picture,
-- its crop, its tint and its alpha copied at each update of the slot, and
-- again from post-hooks on the icon's SetTexture / SetVertexColor / SetShown
-- (a cooldown's tint comes after the quality). Shown while Grey Out Junk
-- (Tweaks' greyJunk, on) and Tweaks are on, hidden as the item goes or the
-- switch does; the game's own picture and its grey are left alone.
--   Gems.Install()  the global post-hook, once (Tweaks' enable)
--   Gems.Sync()     every slot found again (the switches, Tweaks on or off)
--   Gems.AddHost(frame)  a parent whose item buttons are slots (BagWindow)
--   Gems.Adopt(button, quality, kind)  a slot taken now (the tests')
--   Gems.Counts() -> slots found, gems made, gems shown, covers made, covers shown
--------------------------------------------------------------------------------

local Gems = {}
MelloUI.ItemGems = Gems

do
	local SIZE, INSET, DIM = 0.37, 2, 0.25   -- (look A) of the button's width; px in from the icon's corner; a dimmed slot's gem
	local GEMS_KEY, JUNK_KEY = "qualityGems", "greyJunk"
	local Secret, Finite, Text, SafeCall = MelloUI.Safe.IsSecret, MelloUI.Safe.Finite, MelloUI.Safe.Text, MelloUI.Safe.Call
	local Shared = Perf.Shared
	local slots = {}                                      -- every slot found, in the order found
	local gemOf = setmetatable({}, { __mode = "k" })      -- [button] = its slot's state
	local gemOfArt = setmetatable({}, { __mode = "k" })   -- [quest texture] = its slot's state
	local gemOfBadge = setmetatable({}, { __mode = "k" }) -- [reagent quality badge] = its slot's state
	local coverOf = setmetatable({}, { __mode = "k" })    -- [the game's icon] = its slot's state (its cover made)
	local hostOf = setmetatable({}, { __mode = "k" })     -- [a slot's parent] = "bags" | "bank" | "guild" | "own" | false
	local installed = false
	local made, covers = 0, 0

	-- a switch of Tweaks' as it is now (Tweaks off: none); read on each use,
	-- no copy kept (a profile load hands Tweaks a new table)
	local function Setting(key)
		if M.isEnabled ~= true then
			return false
		end
		local db = M.db
		return type(db) == "table" and db[key] ~= false
	end

	local function Wanted()
		return Setting(GEMS_KEY)
	end

	local function JunkWanted()
		return Setting(JUNK_KEY)
	end

	-- the game's own colour of an item quality (`q` a plain number); nil when
	-- it has none plainly. ITEM_QUALITY_COLORS is the game's (its colour
	-- manager fills it for every quality there is, 0 .. NumValues - 1): a
	-- quality it lacks is unknown, no gem. Only a client without that table
	-- asks C_Item, for a quality in range (it answers a colour for any number)
	local function Colour(q)
		local list = ITEM_QUALITY_COLORS
		local r, g, b
		if type(list) == "table" then
			local c = list[q]
			if type(c) ~= "table" then
				return nil
			end
			r, g, b = c.r, c.g, c.b
		else
			local meta = Enum and Enum.ItemQualityMeta
			local count = meta and Num(meta.NumValues) or 9
			if not (C_Item and C_Item.GetItemQualityColor) or q < 0 or q >= count or q ~= math.floor(q) then
				return nil
			end
			local ok
			ok, r, g, b = pcall(C_Item.GetItemQualityColor, q)
			if not ok then
				return nil
			end
		end
		r, g, b = Num(r), Num(g), Num(b)
		if r and g and b then
			return r, g, b
		end
		return nil
	end

	-- a region of the game's shown (a secret reads as not shown)
	local function Shown(region)
		if not region then
			return false
		end
		local ok, shown = pcall(region.IsShown, region)
		return ok and not Secret(shown) and shown == true
	end

	-- one of the game's own marks in the top-left corner (the reagent's
	-- badge read from the button each time: the game makes it late)
	local function CornerTaken(st)
		local b = st.button
		return Shown(b.JunkIcon) or Shown(b.UpgradeIcon) or (st.bang and Shown(b.IconQuestTexture))
			or Shown(b.ProfessionQualityOverlay) or false
	end

	-- a slot the game dims: its context overlay shown in the dim mode (the
	-- search box, an item that does not fit the open window), not as the
	-- glow round an item it highlights (runeforging); the game's own reader
	-- of the mode, where there is one. An older client's searchOverlay
	local function Dimmed(button)
		if Shown(button.ItemContextOverlay) then
			local read = button.GetItemContextOverlayMode
			local match = _G.ItemButtonConstants and _G.ItemButtonConstants.ContextMatch
			local standard = match and match.Standard
			if type(read) ~= "function" or standard == nil then
				return true   -- (no mode on this client: the overlay is the dim)
			end
			local ok, mode = pcall(read, button)
			return ok and not Secret(mode) and mode == standard
		end
		return Shown(button.searchOverlay)
	end

	-- its size (of the button's) and level (over the button's children):
	-- when made and when the switch comes on (the button keeps both for the
	-- session: not read again on every update)
	local function Fit(st, gem)
		local b = st.button
		local okW, w = pcall(b.GetWidth, b)
		w = okW and Finite(w) or nil
		gem:SetGemSize(w and w > 0 and math.floor(w * SIZE + 0.5) or 14)
		local okL, level = pcall(b.GetFrameLevel, b)
		level = okL and Num(level) or nil
		if level and level + 2 ~= st.level then
			st.level = level + 2
			gem:SetFrameLevel(level + 2)
		end
	end

	-- the reagent badge's own shows and hides (the Professions window's, for
	-- crafted gear): a gem shown moved (below, with the other hooks)
	local Gem_OnBadge

	-- its corner (the top-right one while the game's own mark takes the
	-- top-left) and its alpha (a slot the game dims)
	local function Marks(st, gem)
		local button = st.button
		-- the reagent's badge, heard from the first time the gem meets it
		local badge = button.ProfessionQualityOverlay
		if badge and not gemOfBadge[badge] and badge.SetShown then
			gemOfBadge[badge] = st
			hooksecurefunc(badge, "SetShown", Gem_OnBadge)
		end
		local aside = CornerTaken(st)
		if aside ~= st.aside then
			st.aside = aside
			local icon = st.icon or button
			gem:ClearAllPoints()
			if aside then
				gem:SetPoint("TOPRIGHT", icon, "TOPRIGHT", -INSET, -INSET)
			else
				gem:SetPoint("TOPLEFT", icon, "TOPLEFT", INSET, -INSET)
			end
		end
		local dim = Dimmed(button)
		if dim ~= st.dim then
			st.dim = dim
			gem:SetAlpha(dim and DIM or 1)
		end
	end

	-- the slot's gem as the game's slot now is: shown in its quality's colour
	-- (made the first time), or hidden; `refit`: its size and level again
	local function Sync(st, refit)
		local q = st.q
		local r, g, b = nil, nil, nil
		if q and Wanted() then
			r, g, b = Colour(q)
		end
		local gem = st.gem
		if not r then
			if gem then
				gem:Hide()
			end
			return
		end
		if not gem then
			local QI = MelloUI.QuestInk
			if not (QI and QI.Gem) then
				return
			end
			gem = QI.Gem(st.button)
			st.gem = gem
			made = made + 1
			refit = true
		end
		if refit then
			Fit(st, gem)
		end
		Marks(st, gem)
		gem:SetColour(r, g, b)
	end

	-- Grey Out Junk's cover: the icon's look copied onto it (its picture,
	-- its crop, its tint, its alpha), each written only when it changed;
	-- false when the picture cannot be read or set (no cover shown then)
	local function Copy(st, cover)
		local icon = st.icon
		local ok, art = pcall(icon.GetTexture, icon)
		if not ok then
			return false
		end
		if Secret(art) then
			-- (handed on as it is, never compared; a client that refuses it: no cover)
			if not pcall(cover.SetTexture, cover, art) then
				return false
			end
			st.art = nil
		elseif art == nil then
			return false
		elseif art ~= st.art then
			st.art = art
			cover:SetTexture(art)
		end
		local okC, ulx, uly, llx, lly, urx, ury, lrx, lry = pcall(icon.GetTexCoord, icon)
		if okC and Num(ulx) and Num(uly) and Num(llx) and Num(lly) and Num(urx) and Num(ury) and Num(lrx) and Num(lry) then
			local tc = st.tc
			if tc[1] ~= ulx or tc[2] ~= uly or tc[3] ~= llx or tc[4] ~= lly or tc[5] ~= urx or tc[6] ~= ury
				or tc[7] ~= lrx or tc[8] ~= lry then
				tc[1], tc[2], tc[3], tc[4], tc[5], tc[6], tc[7], tc[8] = ulx, uly, llx, lly, urx, ury, lrx, lry
				cover:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
			end
		end
		local okV, r, g, b = pcall(icon.GetVertexColor, icon)
		r, g, b = okV and Num(r), okV and Num(g), okV and Num(b)
		if r and g and b and (r ~= st.r or g ~= st.g or b ~= st.b) then
			st.r, st.g, st.b = r, g, b
			cover:SetVertexColor(r, g, b)
		end
		local okA, alpha = pcall(icon.GetAlpha, icon)
		alpha = okA and Finite(alpha) or 1
		if alpha ~= st.alpha then
			st.alpha = alpha
			cover:SetAlpha(alpha)
		end
		return true
	end

	-- the slot's junk grey as the game's slot now is: its cover shown over a
	-- poor item's picture (made the first time) and following it, or hidden
	local Cover_OnIcon
	local function Junk(st)
		local icon = st.icon
		if not icon then
			return
		end
		local cover = st.cover
		if st.q == 0 and JunkWanted() and Shown(icon) then
			if not cover then
				local layer, sub = "BORDER", 0
				local ok, l, s = pcall(icon.GetDrawLayer, icon)
				if ok and Text(l) then
					layer, sub = l, Num(s) or 0
				end
				cover = st.button:CreateTexture(nil, layer, nil, math.min(sub + 1, 7))
				cover:SetAllPoints(icon)
				cover:SetDesaturated(true)
				cover:Hide()
				st.cover, st.tc = cover, {}
				covers = covers + 1
				coverOf[icon] = st
				hooksecurefunc(icon, "SetTexture", Cover_OnIcon)
				hooksecurefunc(icon, "SetVertexColor", Cover_OnIcon)
				hooksecurefunc(icon, "SetShown", Cover_OnIcon)
			end
			if Copy(st, cover) then
				if not st.grey then
					st.grey = true
					cover:Show()
				end
				return
			end
		end
		if st.grey then
			st.grey = false
			cover:Hide()
		end
	end

	-- the game's own updates of a slot (one handler each for every slot, no
	-- closure of their own)
	local Gem_OnQuality = Shared("SetItemButtonQuality on a bag, bank or guild bank slot (Quality Gems)", function(button, quality)
		local st = gemOf[button]
		if st then
			st.q = Num(quality)
			Sync(st)
			Junk(st)
		end
	end)
	-- the picture of a slot that held junk changed (its art, its tint, its
	-- show): the cover follows
	Cover_OnIcon = Shared("SetTexture / SetVertexColor / SetShown on a bag, bank or guild bank slot's picture (Grey Out Junk's cover)", function(icon)
		local st = coverOf[icon]
		if st then
			Junk(st)
		end
	end)
	-- the corner's marks and the search's shade: a gem shown moved or dimmed
	-- (none shown: nothing to do; the next quality update places it)
	local Gem_OnMarks = Shared("the corner and search marks on a bag, bank or guild bank slot (Quality Gems)", function(button)
		local st = gemOf[button]
		local gem = st and st.gem
		if gem and gem:IsShown() then
			Marks(st, gem)
		end
	end)
	Gem_OnBadge = Shared("SetShown on a bag, bank or guild bank slot's reagent quality badge (Quality Gems)", function(region)
		local st = gemOfBadge[region]
		local gem = st and st.gem
		if gem and gem:IsShown() then
			Marks(st, gem)
		end
	end)
	local Gem_OnQuestArt = Shared("SetTexture on a bag, bank or guild bank slot's quest mark (Quality Gems)", function(region, art)
		local st = gemOfArt[region]
		if st then
			local bang = _G.TEXTURE_ITEM_QUEST_BANG
			st.bang = bang ~= nil and Text(art) == bang
		end
	end)

	-- a bank slot's quest starter: the game's own record of the slot
	-- (questItemInfo, read only), whose "!" it set before the quality
	local function BankBang(button)
		local quest = button.questItemInfo
		if type(quest) ~= "table" then
			return false
		end
		local id = Num(quest.questID)
		local going = quest.isActive
		if Secret(going) then
			going = true   -- (unknown: not taken for a quest starter)
		end
		return id ~= nil and not going
	end

	-- what a slot's parent is: one of the game's bag windows (by name: the
	-- bag window by kind takes ContainerFrame frames elsewhere), the bank's
	-- grid, a guild bank column, a holder of the bag window by kind, or none
	-- (cached: a frame stays what it is). Reads only
	local function HostKind(parent)
		local kind = hostOf[parent]
		if kind ~= nil then
			return kind
		end
		kind = false
		if parent == rawget(_G, "ContainerFrameCombinedBags") then
			kind = "bags"
		else
			for i = 1, Num(rawget(_G, "NUM_CONTAINER_FRAMES")) or 13 do
				if parent == rawget(_G, "ContainerFrame" .. i) then
					kind = "bags"
					break
				end
			end
		end
		if not kind then
			local frame = rawget(_G, "BankFrame")
			local bank = (type(frame) == "table" and frame.BankPanel) or rawget(_G, "BankPanel")
			if bank ~= nil and parent == bank then
				kind = "bank"
			end
		end
		if not kind then
			local guild = rawget(_G, "GuildBankFrame")
			local columns = type(guild) == "table" and guild.Columns
			if type(columns) == "table" then
				for i = 1, #columns do
					if columns[i] == parent then
						kind = "guild"
						break
					end
				end
			end
		end
		hostOf[parent] = kind
		return kind
	end

	function Gems.AddHost(frame)
		if type(frame) == "table" then
			hostOf[frame] = "own"
		end
	end

	-- a slot taken: the game's updates of it heard from now on, and its gem
	-- and junk grey as the game just gave it (`kind`: its host's, "bank" to
	-- read the bank's "!")
	function Gems.Adopt(button, quality, kind)
		if type(button) ~= "table" or gemOf[button] or type(button.SetItemButtonQuality) ~= "function" then
			return
		end
		local st = { button = button, icon = button.icon }
		gemOf[button] = st
		slots[#slots + 1] = st
		hooksecurefunc(button, "SetItemButtonQuality", Gem_OnQuality)
		-- (the search's shade, called last in each window's update of a slot:
		-- the corner's marks are set by then)
		local dim = (button.UpdateItemContextOverlay and "UpdateItemContextOverlay") or (button.SetMatchesSearch and "SetMatchesSearch")
		if dim then
			hooksecurefunc(button, dim, Gem_OnMarks)
		end
		local quest = button.IconQuestTexture
		if quest and quest.SetTexture then
			gemOfArt[quest] = st
			hooksecurefunc(quest, "SetTexture", Gem_OnQuestArt)
		end
		st.q = Num(quality)
		if kind == "bank" then
			st.bang = BankBang(button)
		end
		Sync(st, true)
		Junk(st)
	end

	-- the game's first update of a slot: taken when its parent is a host and
	-- one of the switches is on. Anything else passes with a cached look-up,
	-- nothing written (every item button of the game calls this)
	local OnAnyQuality = Shared("SetItemButtonQuality: a bag, bank or guild bank slot's first update (Quality Gems)", function(button, quality)
		if type(button) ~= "table" or gemOf[button] or not (Wanted() or JunkWanted()) then
			return
		end
		local parent = SafeCall(button, "GetParent")
		local kind = parent and HostKind(parent)
		if not kind then
			return
		end
		if kind == "bags" and SafeCall(parent, "IsVisible") ~= true then
			return   -- (the combined bags under the bag window's hidden holder: not cached, taken once shown again)
		end
		Gems.Adopt(button, quality, kind)
	end)

	function Gems.Install()
		if installed or type(rawget(_G, "SetItemButtonQuality")) ~= "function" then
			return
		end
		installed = true
		hooksecurefunc("SetItemButtonQuality", OnAnyQuality)
	end

	-- the switches read again (Quality Gems or Grey Out Junk changed, Tweaks
	-- on or off, a profile load): every slot found, nothing made while off
	function Gems.Sync()
		for i = 1, #slots do
			local st = slots[i]
			Sync(st, true)
			Junk(st)
		end
	end

	function Gems.Counts()
		local shown, grey = 0, 0
		for i = 1, #slots do
			local st = slots[i]
			if st.gem and st.gem:IsShown() then
				shown = shown + 1
			end
			if st.cover and st.cover:IsShown() then
				grey = grey + 1
			end
		end
		return #slots, made, shown, covers, grey
	end
end

--------------------------------------------------------------------------------
-- Module lifecycle
--------------------------------------------------------------------------------

-- (2.1.20, the Animations page) Level Up's Play (Core/Config.lua's CONFIG.Play, Preview:Once): the level-up played on
-- the level you have, as /mello player level plays it (the Level Up Card left out: it is a window, not the animation)
M.Plays = {
	level = function()
		local lv = Num(UnitLevel("player"))
		if not (lv and M.isEnabled and M.db) then
			return false
		end
		Level.preview = true
		Level.Up(lv)
		Level.preview = nil
		return true, Level.NOTICE_AT + 2
	end,
}

function M:OnInit(db)
	self.db = db
end

-- (Screen Effects: the game's settings written at MelloUI's own load, never later in the session)
function M:OnAddonLoaded(db)
	self.db = db
	Screen.ApplyAll(true)
end

function M:OnEnable(db)
	self.db = db
	-- (first: an error further down never leaves the item slots behind)
	Gems.Install()
	Gems.Sync()
	RegisterEditModeCallbacks()
	MelloUI:On("ownbars", Fold.OwnBars, "Tweaks: the bag bar of ours")
	if EditModeManagerFrame and EditModeManagerFrame.IsEditModeActive then
		editModeActive = EditModeManagerFrame:IsEditModeActive()
	end
	UpdateHiddenFrames()
	MelloUI.Coords.Minimap(db.minimapCoords)
	if WorldTextScaleWanted(db) then
		ApplyWorldTextScale(db.worldTextScale)
	end
	Level.Listen()
	XP.Listen()
	QuestXP.Listen()
	Rep.Listen()
	Duel.Listen()
	Loot.Listen()
	Screen.AskReload(true)
	Popups.Listen()
	M.Craft.Listen()   -- (2.1.108: Create Several, when the professions window is there)
	Split.Hook()
end

function M:OnDisable()
	-- (a profile load's restart runs this with Tweaks still on: its enable
	-- follows and syncs again)
	Gems.Sync()
	UpdateHiddenFrames()
	MelloUI.Coords.Minimap(false)
	RestoreWorldTextScale()
	Level.Listen()
	XP.Listen()
	QuestXP.Listen()
	Rep.Listen()
	Duel.Listen()
	Loot.Listen()
	Screen.AskReload(false)
	Popups.Listen()
end

-- switched on after the login's PLAYER_ENTERING_WORLD (Core's start-up pass
-- over the login's first frames): that event as it came, to XP Gain's frame
function M:OnLoginWorld(...)
	MelloUI:ReplayWorld(XP.frame, ...)
	QuestXP.Soon()
end

-- (2.1.6) the Action Bars switch moved (MelloUI.Area): the experience and reputation bars' lights listen, or not
MelloUI.Area.Listen("actionbars", function()
	if M.isEnabled then
		XP.Listen()
		QuestXP.Listen()
		Rep.Listen()
	end
end, "Tweaks: the Action Bars area")

function M:OnSettingChanged(key, value, db)
	self.db = db
	if HIDE_TARGETS[key] or key == "bagSlotsOnBags" or key == "bagBarFold" then
		UpdateHiddenFrames()
	elseif key == "minimapCoords" then
		MelloUI.Coords.Minimap(value)
	elseif key == "worldTextScale" then
		ApplyWorldTextScale(value)
	elseif key == "splitWheel" or key == "splitHalf" then
		Split.Lay()
	elseif key == "craftSeveral" then
		M.Craft.Lay()
	elseif key == "levelUp" or key == "levelCard" then
		Level.Listen()
		local card = rawget(MelloUI, "LevelCard")
		if key == "levelCard" and value == false and card then
			card.Hide()
		end
	elseif key == "xpGain" then
		XP.Listen()
	elseif key == "questXP" then
		QuestXP.Listen()
	elseif key == "blockDuels" then
		Duel.Listen()
	elseif key == "fastLoot" then
		Loot.Listen()
	elseif key == "hideTalentAlert" or key == "hideBagAlert" then
		Popups.Listen()
	elseif Screen.ByKey(key) then
		Screen.AskReload(true)
	elseif key == "repGain" then
		Rep.Listen()
	elseif key == "qualityGems" or key == "greyJunk" then
		Gems.Install()   -- (once: a retry, should the game's function not have been there at the enable)
		Gems.Sync()
	elseif Layout.barSetting[key] then
		-- (0.19.9) the game's value: read back from the layout, never kept here
		db[key] = nil
		Layout.BarSet(db, key, value)
	elseif Layout.buffOwn[key] then
		db[key] = nil
		Layout.BuffSet(key, value)
	end
end
