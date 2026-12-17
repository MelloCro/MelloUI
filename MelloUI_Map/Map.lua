--------------------------------------------------------------------------------
-- MelloUI Map (docs/plans/seamless-map.md; the user, 2026-10-20: "i want our
-- map to function like that, just improved version of it")
--
-- One seamless map of the whole world in a window of MelloUI's own
-- (Kit:OwnWindow): the mouse wheel zooms toward the cursor from Azeroth down
-- to a zone, a drag pans, a left click glides into the map under the cursor
-- and a right click goes out one. The view is kept between sessions. It never
-- touches the game's world map: no hook, no key on a Blizzard frame, no
-- method replaced (hard rule 1); the game's map stays as it is, for the quest
-- log, the Gamepad UI and other addons.
--
-- Stage M0 (this file and MapCanvas.lua): the window, the world's places from
-- the client's own data, the art by file ID, zoom, pan and glide, culling,
-- the view saved, /melloperf map. Layers (the player, Route, quests ...), the
-- look of the edges and the close zoom come in the stages after.
--
-- Nothing at login: the module's switch and its slash command only; the
-- window and its canvas are made the first time the map opens.
--
--   Ctrl-click              your pin (Route's way there); Shift-click on it: its
--                           link in the chat (the game's own map pin link: anyone
--                           can click it; in MelloUI's chat it opens on this map)
--   /mellomap share         your pin's link in the chat
--   your quests' objectives every open objective of your log's quests, on the whole map
--                           (MapObjectives.lua)
--   the layers button       (the gear beside the quest column's opener) a check per layer:
--                           what the map shows, kept in the module's settings (db.layers)
--   other addons' pins      Questie's (HereBeDragons), HandyNotes', GatherMate2's, and
--                           MelloUI.Map:AddPin for any addon (MapAddonPins.lua)
--   the search (title row)  places, your quests, dungeons, flight masters, docks
--                           and quest givers: Enter or a click goes there (MapSearch.lua)
--   M (the game's map key)  opens it instead of the game's map (the keys bound
--                           to the game's world map, while the map is on)
--   L (the quest log's key) opens it with your quests beside it (MapQuestLog.lua:
--                           the quest log's column on the map's right)
--   /mellomap, /mmap        open or close it (also a key binding of its own)
--   /mellomap dump          the places and the view, to copy
--   /melloperf map          the canvas's numbers: open, a view's Lua time, the
--                           frames while it moves, tiles made and shown
--------------------------------------------------------------------------------

local ADDON, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Map (Map)")
local Finite = MelloUI.Safe.Finite
local Text = MelloUI.Safe.Text
local W = MelloUI.Widgets
local Kit = MelloUI.Kit
local Canvas, Pins, Layers, Log, Search = ns.Canvas, ns.Pins, ns.Layers, ns.QuestLog, ns.Search
local AddonPins, Objectives = ns.AddonPins, ns.Objectives
local Town = ns.TownMarks   -- (2.1.53: the town marks, MapTownMarks.lua)
local Boats = ns.Boats   -- (2.1.98: the boats and zeppelins, estimated: MapBoats.lua)
local Levels = ns.Levels    -- (2.1.55: the level labels, MapLevels.lua)
local Trails = ns.Trails  -- (2.1.0: the boats' and the zeppelins' trails, MapTrails.lua)
local Dungeon = ns.Dungeon -- (2.1.0: a dungeon's own plan inside one, MapDungeon.lua)
local floor, max, min = math.floor, math.max, math.min

local ICON = "Interface\\Icons\\INV_Misc_Map_01"

local T = {
	VENDORS = "vendors",   -- (2.1.117: the HandyNotes vendors' one switch, its kinds its children)
	SHARE = 0.72,      -- the map's width: this share of the screen's (its height from the world's 3 : 2) ...
	WIDE = 0.95,       -- ... (2.1.0) the window with the column out at most this share (the map narrower to fit)
	MIN_W = 480,       -- (2.1.0: 640 before the column stood beside it; a 4 : 3 screen at UI scale 1 takes the two)
	PAD = 14, TOP = 34, FOOT = 24, IN = 1,
	ICONS_W = 120, ICONS_RIGHT = -44, ICONS_TOP = -7,   -- (2.1.39) the icons' slider in the title row, left of the close
	HOVER = 0.1,       -- the name under the cursor read at most this often (2.1.41: the coordinates too)
	COORDS_RIGHT = 24, COORDS_GAP = 12,   -- (2.1.41) the footer's coordinates: this far from its right (the grip's
	                                      -- 16 in the corner), the name this far left of them
	CLICK = 4,         -- a press that moved less than this is a click
	PIN_ZOOM = 6,      -- a shared pin opened: the map at least this close
	PIN_REACH = 24, PIN_MARGIN = 6,   -- (2.1.58) the pad's Marker on your pin: its size where its spec has none, the room round it
	FLING_SMOOTH = 0.05,   -- (2026-10-21) the drag's speed smoothed over about this many seconds ...
	FLING_MIN = 150,       -- ... and a let-go at least this fast (canvas px a second) runs on
}

local TEXT = {
	title = "Map",
	hint = "Wheel: zoom   Drag: look around   Click: in   Right-click: out   Middle-click: find me   Ctrl-click: your pin",
	pinLabel = "Your pin",
	grip = "Drag to size the map",
	gripBody = "The quest log beside it keeps its size. Right-click: the standard size and place.",
	icons = "Icons",
	iconsTip = "Icon Size",
	iconsBody = "The size of every icon on the map: quest givers, objectives, flight masters and the icons other addons "
		.. "put on it, such as Questie's.",
	pinNotice = "Route: to your pin",
	pinNone = "The map cannot set a pin there: click on land.",
	pinOff = "Turn on Route or the Quest List to set a pin on the map.",
	pinShared = "Shared pin",
	pinNoShare = "You have no pin to share: Ctrl-click on the map to set one.",
	open = "Open The Map",
	usage = "/mellomap: open or close the map | /mellomap share: your pin's link in the chat | /mellomap dump: its places and the view, to copy | /mellomap vehicles: the boats and zeppelins the game reports near you | /mellomap boats: what the boat estimates learned",
	off = "The map is off: switch it on in /mello (Quests and travel > Map).",
	you = "You",       -- (2.1.41: the footer's coordinates)
	mouse = "Mouse",
	coordsGap = "    ",
}

-- (after M4; the user, 2026-10-20: "Layer switches", a button on the map, "Objectives on, rares off") what the map
-- shows: a switch per layer, kept in the module's settings (db.layers[key] = false: off; every one on until switched).
-- (2.1.0, the user's pick B: the gear's page beside the map, MapQuestLog's Log.Layers) each in its group, with its
-- icon (the map's own picture of it, as the look draws it: MelloUI.Icons)
-- (2.1.53; the user, 2026-11-15: "the best way where we can place those settings is on the Map Layers in the Map
-- Directly, under the HandyNotes Category") the fourth group: a row a kind of town place (MapTownMarks' KINDS, added
-- below), `town`: its marks are the plugin's places -- not a pins' layer shown or hidden but which kinds a zone's
-- marks are built of; some start off (Town.Starts), kept in db.layers as true once switched on
-- (2.1.55; the user's answer, 2026-11-16: "New group after Travel") the level labels' group, Levels (MapLevels.lua):
-- its three rows start off (`off`: the user's "off" of the sketch's picks), the zones' and the creatures' are Questie's
-- (2.1.117) the sixth: OneForAll's places (MapOneForAll.lua), `ofa`: dimmed with Get OneForAll while it is not there
-- (2.1.117; the user: a "Map" display group) the names, the caves and the painted map one group of how the map is
-- drawn, after the people; the levels their own group as before (the user: "not liking the levels being grouped with
-- map")
local GROUPS = { "Quests", "Travel", "Levels", "People and more", "Map", "HandyNotes", "OneForAll" }
-- (2.1.117) a child switch's parent, a parent's children: filled after the list
local PARENT, CHILDREN = {}, {}
local SWITCHES = {
	-- (2.1.51) Questie's givers too while they are the givers (MapAddonPins' LAYER.questGivers)
	-- (2.1.52, stage 2) `questie`: a row whose marks are Questie's quest data -- without Questie it stands dimmed and
	-- off on the layers' page, the line saying so under the group (MapQuestLog's LayersPage)
	-- `orOfa`: OneForAll's stand in without Questie (MapOneForAll.lua)
	{ key = "quests", label = "Quest givers", layers = { "quests_questie", "ofa_quests" }, group = 1,
	  icon = "quest_mark", questie = true, orOfa = true, needs = "needsGivers" },
	-- (2.1.52) Questie's objective icons too while Questie wears its own look (MapAddonPins' LAYER.questObjectives)
	{ key = "objectives", label = "Your quests' objectives",
	  layers = { "objectives", "objective_dots", "objectives_questie" }, group = 1, icon = "track_todo",
	  questie = true, orGame = true },
	{ key = "flights", label = "Flight masters", layers = { "flights" }, group = 2, icon = "svc_flight" },
	-- (2.1.92; the user: "Spirit Healer Locations are not shown on the MelloUI Map") the client's own graveyards, as the
	-- game's map shows them (MapLayers' Spirits): on as there
	{ key = "spirits", label = "Spirit healers", layers = { "spirits" }, group = 2, icon = "svc_spirit" },
	-- (2.1.117; the user: "we can move the boat times to a menu the same way we did with the offline members") the
	-- estimated boats a tick of this row's gear, with the boats' times shared
	{ key = "transports", label = "Boats, zeppelins and portals", layers = { "transports" }, trails = true, group = 2,
	  icon = "pin_boat", options = { { setting = "boatsShare", label = "Share Boat Times" },
		{ setting = "boatsChannel", label = "Boat Times From Every MelloUI Player" } } },
	-- (2.1.98; the user's pick "C" of worldmap_sketch/boats) where the boats and zeppelins are now, worked out from their
	-- loops (MapBoats.lua), and the times at their docks: on as the docks
	{ key = "boats", label = "Estimated boats and zeppelins", layers = { "boats" }, group = 2, icon = "pin_boat",
	  parent = "transports" },
	{ key = "entrances", label = "Dungeons and raids", layers = { "entrances" }, group = 2, icon = "pin_dungeon" },
	-- (2.1.0, qu-01) the capitals and the towns the world map names
	{ key = "places", label = "Cities and towns", layers = { "places", "towns" }, group = 2, icon = "svc_inn" },
	{ key = "group", label = "Your party and raid", layers = { "group" }, group = 4, icon = "chan_party" },
	-- (2.1.117; the user, 2026-12-07: "a single toggle for both addons", on the layers page) GuildMap's and OneForAll's
	-- guild members (MapAddonPins' LAYER.guild): their own switch, apart from the other addons' pins
	{ key = "guild", label = "Guild members", layers = { "addons_guild" }, group = 4, icon = "svc_guild", guild = true,
	  -- (2.1.117; the user: "add a Gear icon to the left of the "Guild Members" checkbox with an additional options
	  -- dropdown to allow toggling offline users") the row's gear: these settings of the module, ticked in its dropdown
	  options = { { setting = "guildOffline", label = "Show Offline Members" },
		{ setting = "guildShare", label = "Share My Position With My Guild" },
		{ setting = "guildZoomScale", label = "Bigger When Zoomed Out" } } },
	-- (2.1.117; the user: "break out "Other Addon's Pins" to per-addon toggles") each addon's pins a tick of its gear,
	-- the addons that have pins now (MapAddonPins' Owners)
	{ key = "addons", label = "Other addons' pins", layers = { "addons", "addons_continent", "addons_world" }, group = 4,
	  icon = "svc_addons", owners = true },
	{ key = "names", label = "Zone names", layers = { "names" }, group = 5, icon = "page_screentext" },
	-- (2.1.107; the user: "the map needs to have certain area names that are required for exploration achievement,
	-- people are used to them and they are currently missing") each area's name inside a zone (MapAreas.lua): on
	{ key = "areas", label = "Area names", layers = { "areas" }, group = 5, icon = "obj_explore" },
	-- (2.1.55) the zones' level line goes with their names (MapLayers' names ask Levels.Line): no pins' layer of its own
	{ key = "zonelevels", label = "Zone levels", layers = {}, group = 3, icon = "page_map", questie = true, off = true,
	  orOfa = true, needs = "needsLevels" },
	{ key = "creatures", label = "Creature levels", layers = { "creatures" }, group = 3, icon = "kill", questie = true,
	  off = true, needs = "needsLevels" },
	{ key = "fishing", label = "Fishing levels", layers = { "fishing" }, group = 3, icon = Levels.T.HOOK_ART, off = true },
	-- (2.1.92; the user, 2026-11-27: "while using HandyNotes, we dont have a checkbox to enable or disable Rares on the
	-- Map in the Map Layers") the rares on the map and the minimap; on as before until switched. (2.1.119; the user:
	-- "Rare mobs can come from multiple sources and show on the map as separate filters. We should merge these") every
	-- source's: the HandyNotes plugins' (MapAddonPins' RareNpc), RareScanner's on this map (Sources[3]) and OneForAll's
	-- on the dungeons' plans (MapOneForAll's LayPlan), one mark a mob (MapAddonPins' rsRares); `rares`: dimmed while
	-- none of them is there (MapQuestLog's Missing). Was the HandyNotes group's
	{ key = "rares", label = "Rares", layers = {}, group = 4, icon = "kill_rare", rares = true },
	{ key = "caves", label = "Caves (zoomed in close)", layers = { "cavemouths" }, canvas = true, group = 5,
	  icon = "obj_explore" },   -- (2.1.98: their mouths' marks too)
	-- (2.1.98; docs/plans/painted-map.md; the user, 2026-11-28: "now bring it into the MelloUI map") the continents
	-- painted from the game's own data in place of the game's map art: on until switched
	{ key = "painted", label = "Painted map", layers = {}, canvas = true, group = 5, icon = "page_map" },
}
for _, k in ipairs(Town.KINDS) do
	-- (2.1.117; the user: "add a global on/off toggle for the handynotes vendors and group the subcategories under
	-- that toggle") the vendors' kinds under one row, Vendors, before the first of them: each a tick of its gear
	local vendor = k.key:find("^v_") ~= nil
	if vendor and PARENT[T.VENDORS] == nil then
		PARENT[T.VENDORS] = false   -- (the row laid once; PARENT below holds only children)
		SWITCHES[#SWITCHES + 1] = { key = T.VENDORS, label = "Vendors", layers = {}, group = 6, icon = "svc_vendor",
			townGroup = true }
	end
	SWITCHES[#SWITCHES + 1] = { key = k.layer, label = k.label, layers = {}, group = 6, town = k,
		parent = vendor and T.VENDORS or nil }
end
-- (2.1.119; the user, 2026-12-08: "map landmarks. library books") OneForAll's places MelloUI has no mark of its own for
-- (MapOneForAll.lua): the books on, the Skyborne spots off until switched
SWITCHES[#SWITCHES + 1] = { key = "ofaBooks", label = "Library Books", layers = { "ofa_books" }, group = 7,
	icon = "page_questlist", ofa = true }
SWITCHES[#SWITCHES + 1] = { key = "ofaSkyborne", label = "Skyborne spots", layers = { "ofa_skyborne" }, group = 7,
	icon = "obj_explore", ofa = true, off = true }
-- (inside a dungeon, on its plan: MapOneForAll's OM.Plan; no layer of the world's map) its quest givers and quest
-- objects; (2.1.119) its rares go by the Rares row above (was one row, ofaDungeonNpcs: M:OnEnable)
SWITCHES[#SWITCHES + 1] = { key = "ofaDungeonQuests", label = "Quest givers in dungeons", layers = {}, group = 7,
	icon = "quest_mark", ofa = true }
-- (2.1.55) the switches that start off: the town kinds that do (Town.Starts) and the rows marked `off`
local START_OFF = {}
for _, s in ipairs(SWITCHES) do
	if s.off then
		START_OFF[s.key] = true
	end
end
-- (2.1.117) a child's parent, a parent's children (LayerOn, SetLayer; the layers page's gear)
PARENT[T.VENDORS] = nil
for _, s in ipairs(SWITCHES) do
	if s.parent then
		PARENT[s.key] = s.parent
		CHILDREN[s.parent] = CHILDREN[s.parent] or {}
		table.insert(CHILDREN[s.parent], s.key)
	end
end
local function Starts(key)
	if START_OFF[key] then
		return false
	end
	return Town.Starts(key) ~= false
end

local M   -- (the module: its button opens it)
M = MelloUI:RegisterModule("Map", {
	title = "Map",
	desc = "One seamless map of the whole world. Zoom with the mouse wheel, drag to look around.",
	icon = ICON,
	flavour = "The whole world on one sheet, from the continents down to a village.",
	group = "Quests and travel", navOrder = 4,
	enabledByDefault = true,
	-- (2.1.39: iconScale, the title row's slider; 2.1.41: coords, the footer's coordinates; 2.1.42: fog, Fog Of War)
	-- (2.1.98: waves, the painted map's moving swell)
	-- (2.1.98: boatsShare, boatsChannel -- the boats' times swapped with your party and guild, with every MelloUI player)
	-- (2.1.107: fogMotion, the fog's drift and its blowing away)
	-- (2.1.108: clouds, the clouds near the world's zoom; cloudMotion, their drift)
	defaults = { dungeonMaps = true, mapShare = false, iconScale = 1, coords = false, fog = false, waves = true,
		boatsShare = true, boatsChannel = true, fogMotion = true, clouds = true, cloudMotion = true,
		-- (2.1.117: the guild members -- MapGuild.lua)
		guildDotScale = 1, guildZoomScale = true, guildShare = false, guildOffline = true, guildOfflineDays = 7 },
	-- (1.0) the window's own state, the player's: where it looked, its quest log open and on which tab -- never in a
	-- profile or the installer's Full (its layers and Tracked Only travel)
	-- (2.1.80) savedQuestPOI: the game's quest places switch as the player had it (HoldPlaces)
	-- (2.1.98) boatTimes: the boats' times learned (MapBoats), the player's
	-- (2.1.117) guildSeen: the guild members' last known places
	keep = { "view", "log", "logTab", "logMode", "mapShare", "savedQuestPOI", "boatTimes", "boatLoops", "guildSeen" },
	options = {
		{ type = "button", name = TEXT.open, text = "Open",
		  desc = "Opens MelloUI's map. Your map key (M) and /mellomap open it too.",
		  opens = "MelloUIMapFrame",   -- (closed again: back in the configurator, Core/Config.lua's CONFIG.Away)
		  onClick = function() M:Toggle(true) end },
		-- (2.1.0; the user, 2026-11-02: "once inside of the dungeon, to open the dungeon map, with boss positions and
		-- loot seen on the right side of the map") MapDungeon.lua
		{ type = "toggle", key = "dungeonMaps", name = "Dungeon Maps",
		  desc = "Inside a dungeon or raid the map opens on its own map (Blizzard's drawings for the classic ones), Dungeon Info's bosses and loot beside it. From outside, a click on its door or on its row in Dungeon Info shows it." },
		-- (2.1.41; players: "Enable Map and minimap Coordinates"; the user, 2026-11-11: "your Current Character
		-- Coordinates, and the Coordinates where your mouse is"; the pick A of coords_sketch: words in the footer)
		{ type = "toggle", key = "coords", name = "Map Coordinates",
		  desc = "Your coordinates in the line under the map, and the mouse's while it is over the map." },
		-- (2.1.42; CurseForge: "Any way to enable the 'Fog of War' on the Map", "We need fog of war!"; the user's picks
		-- of fog_sketch: on C, hidden as on the game's map; off A, as before; off by default) MapCanvas.lua's Canvas.fog
		-- (2.1.107; the user: "the current map fog of war does not work anymore since the map has changed"; the picks of
		-- mapfog_sketch, "C and 1") on the painted map the places not explored lie under the Night fog (MapCanvas' fog)
		{ type = "toggle", key = "fog", name = "Fog Of War",
		  desc = "Places you haven't explored lie under dark fog on the map until you walk there. Off: the whole map shows." },
		-- (2.1.107; the user: "animate me a fog effect over unexplored areas and animate the effect once the area has
		-- been discovered") its one place the Animations page (Core/ConfigLayout.lua)
		{ type = "toggle", key = "fogMotion", name = "Animated Fog",
		  desc = "With Fog Of War on, the fog on the map drifts, and it blows away from a place when you discover it. Off: it stays still and fades out." },
		-- (2.1.108; the user, 2026-12-01: "when zoomed all the way out, make animated clauds just for the sake of detail,
		-- and add cloud effect on the map edges, which disappear after a certain zoom level"; the picks of ocean_sketch:
		-- "Few + Thin") MapClouds.lua; the drift's one place the Animations page (Core/ConfigLayout.lua)
		{ type = "toggle", key = "clouds", name = "Map Clouds",
		  desc = "With the map zoomed all the way out, a few clouds drift over it and lie along its edges. They leave as you zoom in." },
		{ type = "toggle", key = "cloudMotion", name = "Animated Clouds",
		  desc = "The clouds on the map drift slowly. Off: they stay still." },
		-- (2.1.98; the user, 2026-11-28: "can you make the wave ripplets on the map animated?") MapCanvas' waves; its
		-- one place the Animations page (Core/ConfigLayout.lua)
		{ type = "toggle", key = "waves", name = "Animated Waves",
		  desc = "On the painted map, close in, the waves along the coasts roll in toward the shore. Off: they stay still." },
		-- (2.1.98; the user's pick of worldmap_sketch/boats: "your rides, party and guild, every MelloUI player, zeppelin
		-- shouts") MapBoats' sharing: the times you learn go out, others' come in
		{ type = "toggle", key = "boatsShare", name = "Share Boat Times",
		  desc = "The boat and zeppelin times you learn by riding go to your party and guild, and theirs come to you, so the map can show boats you haven't ridden yet." },
		{ type = "toggle", key = "boatsChannel", name = "Boat Times From Every MelloUI Player",
		  desc = "MelloUI joins a chat channel named MelloUI in the background to swap boat and zeppelin times with every MelloUI player. It shows in your channel list. Off: MelloUI leaves it." },
		-- (2.1.119; the user, 2026-12-07: "can we have an option to show class icons? also is it possible to show offline
		-- players last known location, and share that between a private addon channel for each guild as well?", "the
		-- option to turn off your own tracking information being shared with others") MapGuild.lua
		-- (the user: "the class icons dont look great on the map, lets remove them, lets also add an option for dot scale,
		-- as well as a checkbox to scale larger when zoomed out")
		{ type = "slider", key = "guildDotScale", name = "Dot Size", min = 0.5, max = 2.5, step = 0.05, new = "2.1.126",
		  format = function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end,
		  desc = "The size of your guild members' dots on the map." },
		{ type = "toggle", key = "guildZoomScale", name = "Bigger When Zoomed Out", new = "2.1.126",
		  desc = "Your guild members' dots grow as you zoom the map out, so they are easy to spot on a continent or the whole world. Off: the same size at every zoom." },
		{ type = "toggle", key = "guildShare", name = "Share My Position With My Guild", new = "2.1.126",
		  desc = "Off until you switch it on. Your place on the map goes to your guild's MelloUI players, never from a dungeon or raid, and you help pass on where offline members were last seen. Off: nothing of yours goes out and your dot leaves their maps. GuildMap and OneForAll send your position by their own settings." },
		{ type = "toggle", key = "guildOffline", name = "Show Offline Members", new = "2.1.126",
		  desc = "Guild members who are offline stay on the map, faded, where they were last seen. Your guild's MelloUI players share these places with each other." },
		{ type = "slider", key = "guildOfflineDays", name = "Keep Offline Places", min = 1, max = 30, step = 1, new = "2.1.126",
		  format = function(v) return MelloUI.Lang.F("%d days", v) end,
		  desc = "How long an offline member's last known place is kept." },
	},
})

local win = {}

--------------------------------------------------------------------------------
-- (2.1.116; the user, 2026-12-06: "redesing the map now in the sam way we did the backpack, only the map Layers
-- settings stays on the map"; docs/plans/map-oldschool.md) the window's look handed to another dressing -- MelloUI_Book's
-- BookMap.lua, the Oldschool book's scroll -- while it wants it (d:Want(): the book stands in for the quest log) and the
-- kit's look is on: the shell covered (the kit's dress stands down), the chrome round the map the dresser's (d.G), the
-- column its Layers page only (MapQuestLog's Log.SetLook); the window keeps every function of its own. The dresser:
-- d.G, d.LG, d.GRAB, d.pad ({ rail, first }: the pad's stop for the Layers), d:Want(), d:Dress(win, on), d:Lay(win)
--   M.Look.Set(d)   the dresser handed over (BookMap.lua at its load; the build reads MelloUI.Book.Map too)
--   M.Look.Sync()   on or off as it should be now, the window laid on it (the shell's switch)
--   M.Look.on       true while it dresses the window
--------------------------------------------------------------------------------
M.Look = {}
local Lay   -- (below the grip: the window's parts laid on its look)

-- on or off as it should be now (the book's state and the kit's): true when it switched
local function Relook()
	local L, shell = M.Look, win.shell
	if not shell or L.busy then
		return false
	end
	L.busy = true
	local d = L.d
	local cover = (d ~= nil and d:Want()) and true or false
	if (shell.covered or false) ~= cover then
		shell:Cover(cover, d and d.GRAB)   -- (the kit's look on: switched again now, its listeners with it)
	end
	local want = (cover and shell.kit) and true or false
	local switched = want ~= (L.on or false)
	if switched then
		L.on = want
		d:Dress(win, want)
		Log.SetLook(want, d.LG, d.G, d.pad)
	end
	L.busy = false
	return switched
end

function M.Look.Sync()
	if M.Look.busy or not win.shell then
		return   -- (its own cover's switch: laid as it ends)
	end
	Relook()
	Lay(win.shell)
end

function M.Look.Set(d)
	M.Look.d = d
	if win.shell then
		M.Look.Sync()
	end
end

--------------------------------------------------------------------------------
-- The view kept: the centre on the world (0..1) and the zoom
--------------------------------------------------------------------------------

local function SaveView()
	local c = win.canvas
	if not (c and c.cx and M.db) or c.dungeon then   -- (a dungeon's plan: not the world's view)
		return
	end
	M.db.view = { x = c.cx / c.W, y = c.cy / c.H, z = c.z }
end

-- the view of the first open after a login: the player's zone framed (2.1.40; Nixxen on Discord: "When opening the
-- world map after logging in, could it show the current zone instead of the full map? E.g., if you are in Ironforge,
-- it shows the local ironforge map. If you are in Dun Morogh, it shows the Dun Morogh Map" -- before, the view kept
-- from the last session, often the whole map) -- a city its own map, a place this map has not (a cave, a building's
-- floor) its nearest parent it has; else the view kept, else the world. Every open then centres on the player at the
-- zoom it has (Refit)
local function StartView(c)
	-- (2.1.54; the test VM, Santiago Reyes' new sheets: a plan's first open showed a corner of its sheet, deep in) a
	-- dungeon's plan (MapDungeon's canvas) sized only after its show: its own whole wing, never the world's saved
	-- view laid on it (a plan has none of the world's zones, so it fell through to M.db.view, your last zoom)
	if type(c.startView) == "function" then
		return c.startView(c)
	end
	local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
	id = ok and Finite(id) or nil
	for _ = 1, 4 do
		local p = id and c.byID[id]
		if p then
			return c:FitOf(p)
		end
		local okI, info = pcall(C_Map.GetMapInfo, id or 0)
		id = okI and type(info) == "table" and Finite(info.parentMapID) or nil
	end
	local v = M.db and M.db.view
	if type(v) == "table" then
		local x, y, z = Finite(v.x), Finite(v.y), Finite(v.z)
		if x and y and z then
			return x * c.W, y * c.H, z
		end
	end
	return c.W / 2, c.H / 2, 1
end

--------------------------------------------------------------------------------
-- Input: the wheel, a drag, a click; the name under the cursor
--------------------------------------------------------------------------------

local function ShowName(name)
	local text = name or (Dungeon.Shown() and Dungeon.Hint()) or W.Tr(TEXT.hint)   -- (2.1.60: in German too)
	if text ~= win.shownName then
		win.shownName = text
		win.name:SetText(text)
	end
end

-- (M4) a frame on a pin whose tooltip and clicks are another addon's own (HandyNotes' plugins anchor theirs to the
-- pin's frame): one, laid on the pin it serves
local function PinAnchor(pin)
	local a = win.pinAnchor
	if not a then
		a = CreateFrame("Frame", nil, win.pins.frame)
		a:EnableMouse(false)
		win.pinAnchor = a
	end
	local s = pin.spec.size or 16
	a:SetSize(s, s)
	a:ClearAllPoints()
	a:SetPoint("CENTER", win.pins.frame, "TOPLEFT", pin.x or 0, -(pin.y or 0))
	a:Show()
	return a
end

-- a pin's tooltip (its spec's tip: a text, or fn(pin) -> title, body; enter / leave: another addon's own), or none
local function PinTip(pin)
	if pin == win.tipPin then
		return
	end
	local old = win.tipPin
	win.tipPin = pin
	-- (1.2.0) the pin under the cursor lifts, the one left sets down; an objective's mark lights its area
	if old then
		win.pins:Raise(old, false)
	end
	if pin then
		win.pins:Raise(pin, true)
	end
	Objectives.Hover(pin)
	-- (2.1.98, pick 3) a dock under the pointer: its boats' and zeppelins' ways drawn whole, the others' stubs
	if Trails and Trails.Hot then
		Trails.Hot(pin and pin.layer and pin.layer.name == "transports" and pin or nil)
	end
	if old and old.spec.leave then
		old.spec.leave(old, PinAnchor(old))
	elseif old and old.spec.padLeave then
		old.spec.padLeave(old)   -- (2.1.115: a lent frame under the pad's crosshair -- Pins:At's `pad`)
	end
	if not pin then
		GameTooltip:Hide()
		return
	end
	if pin.spec.enter then
		pin.spec.enter(pin, PinAnchor(pin))
		return
	elseif pin.spec.padEnter then
		pin.spec.padEnter(pin)
		return
	end
	local fill = pin.spec.fillTip
	if fill then
		-- (a whole tooltip of its own: the Quest List's marks' lines)
		GameTooltip:SetOwner(win.canvas.frame, "ANCHOR_CURSOR")
		fill(GameTooltip, pin)
		GameTooltip:Show()
		return
	end
	local tip = pin.spec.tip
	local title, body, hint = tip, nil, nil
	if type(tip) == "function" then
		-- (2.1.117: `hint`, what its click does, on a line of its own under the body, leaning)
		title, body, hint = tip(pin)
	end
	if title then
		W.ShowTooltip(win.canvas.frame, title, body, nil, "ANCHOR_CURSOR", hint)
	else
		GameTooltip:Hide()
	end
end

-- (2.1.104; the user: "if i mouseover a objective on the map and press shift for details, it does not do that") the
-- tooltip of the pin under the pointer drawn again as Shift goes down or up (MODIFIER_STATE_CHANGED, only while the map
-- shows): the objectives' details with Shift held (the Quest List's O.Tip), as Questie's own icons do
local function PinTipAgain()
	local pin = win.tipPin
	local fill = pin and pin.spec.fillTip
	if fill and GameTooltip:IsOwned(win.canvas.frame) then
		GameTooltip:SetOwner(win.canvas.frame, "ANCHOR_CURSOR")
		fill(GameTooltip, pin)
		GameTooltip:Show()
	end
end

-- (2.1.41) the footer's right: your coordinates, and the mouse's while it is over the map (on the map under it, the
-- one the footer names), in MelloUI.Coords' words; nothing while Map Coordinates is off. Set only when it changed
local function ShowCoords()
	local fs = win.coords
	if not fs then
		return
	end
	local text = ""
	if M.db and M.db.coords then
		local C = MelloUI.Coords
		-- (2.1.116: the labels in ink on the Oldschool scroll's hint strip, its dresser's code: BookMap.lua)
		local gold = win.coordsCode or MelloUI:PaletteCode("selectedTrim")
		local _, px, py = C.Player()
		local you = px and C.Text(px, py)
		local mouse = win.mouseX and C.Text(win.mouseX, win.mouseY)
		if you then
			text = gold .. W.Tr(TEXT.you) .. "|r " .. you
		end
		if mouse then
			text = (text ~= "" and (text .. TEXT.coordsGap) or "") .. gold .. W.Tr(TEXT.mouse) .. "|r " .. mouse
		end
	end
	if text ~= win.shownCoords then
		win.shownCoords = text
		fs:SetText(text)
	end
end

-- the deepest map under the cursor (names the footer; 2.1.41: the mouse's place on it), the pin under it (its tooltip)
local function Hover()
	local c = win.canvas
	local x, y = c:Cursor()
	-- (2.1.111) while the pad's crosshair is the map's pointer the pin lit is the one under IT (MapGamepad's
	-- Pad.Leads: the mouse pointer lies unseen wherever it was left, and its look here undid the crosshair's)
	local Pad = ns.Pad
	local led = Pad and Pad.Leads and Pad.Leads(x, y) or false
	win.mouseX, win.mouseY = nil, nil
	if not x then
		ShowName(nil)
		if not led then
			Dungeon.UnitTip(c.frame, false)
			PinTip(nil)
		end
		ShowCoords()
		return
	end
	if not led then
		-- (2.1.89) a battleground's map: the group members under the pointer by name (Dungeon.UnitTip) where no pin's
		-- own tooltip stands -- a pin's comes first, theirs put away before it shows
		local pin = not win.drag.on and win.pins:At(x, y) or nil
		if pin then
			Dungeon.UnitTip(c.frame, false)
		end
		PinTip(pin)
		if not pin then
			Dungeon.UnitTip(c.frame, not win.drag.on)
		end
	end
	local path = c:Path(x, y, win.path)
	local p = path[#path]
	local named = p and p.kind ~= "world" and p
	ShowName(named and p.name or nil)
	if named and not Dungeon.Shown() and p.w and p.h and p.w > 0 and p.h > 0 then
		local wx, wy = c:Point(x, y)
		win.mouseX, win.mouseY = (wx - p.left) / p.w, (wy - p.top) / p.h
	end
	ShowCoords()
end

-- one handler while the cursor is over the canvas or a drag runs: the drag's pan (the point grabbed held under the
-- cursor, the wheel's chase going on about it; its speed smoothed for a let-go), the name (throttled)
local function Watch_OnUpdate(frame, elapsed)
	local c = win.canvas
	local d = win.drag.on and win.drag
	if d then
		local x, y = c:Cursor()
		if x then
			local dx, dy = x - d.x, y - d.y
			if not d.moved and (dx * dx + dy * dy) >= T.CLICK * T.CLICK then
				d.moved = true
				c.moving = true
				c.stats.lastAt = nil
			end
			if d.moved then
				c:Hold(d.wx, d.wy, x, y)
				if elapsed > 0 then
					local s = min(1, elapsed / T.FLING_SMOOTH)
					d.vx = d.vx + ((x - d.lx) / elapsed - d.vx) * s
					d.vy = d.vy + ((y - d.ly) / elapsed - d.vy) * s
				end
			end
			d.lx, d.ly = x, y
		end
	end
	win.hoverIn = (win.hoverIn or 0) - elapsed
	if win.hoverIn <= 0 then
		win.hoverIn = T.HOVER
		Hover()
	end
	if not (d or win.over) then
		Perf.SetScript(frame, "OnUpdate", nil)
	end
end

local function Watch(on)
	local f = win.canvas.frame
	if on then
		Perf.SetScript(f, "OnUpdate", Watch_OnUpdate)
	end
end

local function Canvas_OnMouseWheel(_, delta)
	local c = win.canvas
	local x, y = c:Cursor()
	if not x then
		x, y = c.cw / 2, c.ch / 2
	end
	c:ZoomAt(x, y, delta > 0 and 1 or -1)
end

local function Canvas_OnMouseDown(_, button)
	local c = win.canvas
	if button ~= "LeftButton" then
		return
	end
	local x, y = c:Cursor()
	if not x then
		return
	end
	-- (a press during the wheel's chase: the zoom goes on, the drag carries it; a click's glide or a fling stops)
	if not c.chasing then
		c:Stop()
	end
	local d = win.drag
	d.on, d.x, d.y, d.moved = true, x, y, false
	d.wx, d.wy = c:Point(x, y)
	d.lx, d.ly, d.vx, d.vy = x, y, 0, 0
	Watch(true)
end

--------------------------------------------------------------------------------
-- Your pin (the user, 2026-10-20: "the set pin function so that i can use the
-- navigation"): Ctrl-click sets it where you click -- the game's own map's
-- click -- on the deepest map there; Route navigates to it (its trail, the
-- World Marker; its goal drawn on this map), through the Quest List's own
-- "route to a point" (QL.RouteToPoint: Route's destination, else the game's
-- own waypoint and its arrow). Ctrl-right-click takes it away (Route's stop).
--------------------------------------------------------------------------------

local function QuestList()
	local QL = rawget(MelloUI, "QuestList")
	return type(QL) == "table" and QL.RouteToPoint and QL or nil
end

-- your pin at a map's position (0..1): Route's way there through the Quest List's route-to-a-point, else Route's
-- own; with neither, the game's own map pin alone
local function PinTo(mapID, mx, my, label)
	local QL, R = QuestList(), rawget(MelloUI, "Route")
	label = W.Tr(label or TEXT.pinLabel)
	local notice = W.Tr(TEXT.pinNotice)
	local ok, chimed
	if QL then
		ok, chimed = QL.RouteToPoint(mapID, mx, my, label, notice)
	elseif R and R.isEnabled and R.SetDestinationTo then
		ok = R:SetDestinationTo({ mapID = mapID, x = mx, y = my }, label, true, notice)
		chimed = ok and R.AnnounceSounds ~= nil and R:AnnounceSounds()
	elseif C_Map.SetUserWaypoint and UiMapPoint then
		ok = MelloUI.Safe.SetPin(mapID, mx, my)   -- (2.1.117: the one setter; a pin that waits counts as set)
	else
		MelloUI:Print(W.Tr(TEXT.pinOff))
		return false
	end
	if ok then
		-- (through Route its notice chimes instead: one sound, not two)
		if not chimed then
			MelloUI:PlayUISound("waypoint_set")
		end
	else
		MelloUI:Print(W.Tr(TEXT.pinNone))
	end
	return ok and true or false
end

local function SetPin(x, y)
	local c = win.canvas
	local path = c:Path(x, y, win.path)
	local p = path[#path]
	if not p or p.kind == "world" then
		MelloUI:Print(W.Tr(TEXT.pinNone))
		return false
	end
	local wx, wy = c:Point(x, y)
	return PinTo(p.id, (wx - p.left) / p.w, (wy - p.top) / p.h, TEXT.pinLabel)
end

-- (after M4) a waypoint at a laid pin (the objectives' marks without the Quest List): the map under it, as your pin
function M:PinOn(pin, label)
	local c = win.canvas
	local p = c and pin and pin.wx and c:PlaceAt(pin.wx, pin.wy)
	if not p then
		MelloUI:Print(W.Tr(TEXT.pinNone))
		return false
	end
	return PinTo(p.id, (pin.wx - p.left) / p.w, (pin.wy - p.top) / p.h, label or TEXT.pinLabel)
end

--------------------------------------------------------------------------------
-- The layers' switches (the layers' page beside the map)
--------------------------------------------------------------------------------

-- (2.1.53) a layer never switched is as it starts: on, but for the town kinds that start off (Town.Starts) and
-- (2.1.55) the level labels' (Starts)
local function OwnOn(key)
	local l = M.db and M.db.layers
	if type(l) == "table" and (l[key] == true or l[key] == false) then
		return l[key]
	end
	return Starts(key)
end
-- (2.1.117; the user: "add a global on/off toggle for the handynotes vendors and group the subcategories under that
-- toggle", "move the boat times to a menu") a switch with a `parent` is on only while its parent is too: no row of its
-- own, a tick in its parent's gear (MapQuestLog's LayersPage); its own state kept as it was
local function LayerOn(key)
	local parent = PARENT[key]
	if parent ~= nil and not OwnOn(parent) then
		return false
	end
	return OwnOn(key)
end
Levels.on = function(key)
	return LayerOn(key)
end

-- (2.1.80) the game's quest places switch held on while this map's objectives layer reads the game's places (the
-- reader's own holder, MelloUI.QuestObjectives.Hold: with the switch off the client hands out fewer places and no
-- area). Asked at the module's start and end and at the layer's switch; written out of combat
local function HoldPlacesNow()
	local QO = MelloUI.QuestObjectives
	if QO and QO.Hold and M.db then
		QO.Hold(M.db, (M.isEnabled and LayerOn("objectives") and Objectives.Data()) and true or false)
	end
end

local function HoldPlaces()
	local kit = MelloUI.Kit
	if kit and kit.WhenOutOfCombat then
		kit:WhenOutOfCombat(HoldPlacesNow, "Map: the game's quest places")
	end
end

local function ApplyLayers()
	local pins = win.pins
	win.canvas:SetCaves(LayerOn("caves"))   -- (the caves are the canvas's own places, not pins)
	win.canvas:SetPainted(LayerOn("painted"))   -- (2.1.98: the painted map, the canvas's own places too)
	for _, s in ipairs(SWITCHES) do
		local on = LayerOn(s.key)
		for _, name in ipairs(s.layers) do
			if pins.layers[name] then
				pins:Show(name, on)
			end
		end
		if s.trails and Trails then
			Trails.Show(on)   -- (2.1.0: the docks' trails with the docks)
		end
	end
end

-- a layer on or off: shown or hidden at once; the objectives laid (or let go), other addons' icons borrowed (or
-- handed back to the game's map)
local Applied   -- (2.1.117: below)
local function SetLayer(key, on)
	local db = M.db
	db.layers = type(db.layers) == "table" and db.layers or {}
	-- (kept only where it differs from how the layer starts: on -- off for the town kinds that start off)
	on = on and true or false
	if on == Starts(key) then
		db.layers[key] = nil
	else
		db.layers[key] = on
	end
	-- (2.1.53; seen in the test client: M:SetLayer before the map's first open of a session raised "attempt to index
	-- field 'canvas'") the window not made yet: the setting alone, and what the minimap wears of it below -- the
	-- window applies every layer as it is made
	local built = win.canvas ~= nil
	if built then
		ApplyLayers()
	end
	local shown = built and win.frame and win.frame:IsShown()
	-- (2.1.117) the switch's own effects, then its children's (a parent switched: each child on or off with it)
	Applied(key, LayerOn(key), shown)
	for _, child in ipairs(CHILDREN[key] or {}) do
		Applied(child, LayerOn(child), shown)
	end
	if built then
		win.pins:Lay()
	end
	Log.LayersChanged()
end

-- (2.1.117: SetLayer's, a switch's effects -- its own, or a child's as its parent turns)
function Applied(key, on, shown)
	if key == "objectives" then
		HoldPlaces()   -- (2.1.80: the game's quest places switch, on while this layer reads them)
	end
	if key == "objectives" and shown then
		Objectives.Lay()
	end
	local town = Town.Starts(key) ~= nil or key == T.VENDORS
	if (key == "addons" or key == "guild" or key == "quests" or key == "objectives") and shown then
		-- (2.1.51) borrowing while any is wanted: other addons' icons, or Questie's givers, the givers then, (2.1.52) or
		-- its objectives in its own look (MapAddonPins' Wanted); each on its own layer, which its switch shows or hides
		if AddonPins.Wanted() then
			AddonPins.Open()
		else
			AddonPins.Close()
		end
	end
	-- (2.1.53) a town kind's switch: the zones' marks built again of the kinds on now, the minimap's too; the other
	-- addons' pins' switch: their nodes built or let go (MapAddonPins' BuildZone builds them only while it is on)
	if town then
		Town.Changed()
	elseif (key == "addons" or key == "rares") and shown then
		AddonPins.Stale()
	end
	-- (2.1.119) OneForAll's people on the dungeons' plans
	if key == "ofaDungeonQuests" or key == "rares" then
		ns.OneForAllMap.PlansChanged()
	end
	if (key == "quests" or key == "objectives") and shown then
		ns.OneForAllMap.QuestsSoon()
	end
	-- (2.1.92) the plugins' rares on the minimap follow their switch
	if key == "rares" and AddonPins.MiniRaresChanged then
		AddonPins.MiniRaresChanged()
	end
	-- (2.1.39) the quest givers' or objectives' layer on or off: Questie's icons of that kind looked at again (shown
	-- here, in MelloUI's pictures, only while MelloUI's own layer of them is off: MapAddonPins' Cover); (2.1.43) the
	-- flight masters' too: Questie's own then shown or not (MapTownMarks' Held: one owner a kind)
	if (key == "quests" or key == "objectives" or key == "flights") and shown and AddonPins.Recheck then
		AddonPins.Recheck()
	end
	-- (2.1.50) the flight masters on the minimap follow this switch (Layers.MiniFlights; Questie's there are always out
	-- of sight, 2.1.51: Core/QuestieLook.lua's QL.MiniOwn)
	if key == "flights" then
		Layers.MiniFlights(on and M.isEnabled)
	end
	if key == "spirits" then
		Layers.MiniSpirits(on and M.isEnabled)   -- (2.1.92: the spirit healers on the minimap, by the same switch)
	end
	if key == "boats" then
		Boats.Mini(on and M.isEnabled)   -- (2.1.98: the estimated boats on the minimap, by the same switch)
		Boats.Changed()
	end
	-- (2.1.55) the level labels' switches: their pills, badges and lines laid again, the minimap's too
	Levels.Changed(key)
end
M.SetLayer, M.LayerOn = function(_, key, on) SetLayer(key, on) end, function(_, key) return LayerOn(key) end

-- your pin's link in the chat: the game's own map pin link (C_Map.GetUserWaypointHyperlink), which anyone can click
function M:SharePin()
	local ok, link = false, nil
	if C_Map.GetUserWaypointHyperlink then
		ok, link = pcall(C_Map.GetUserWaypointHyperlink)
	end
	link = ok and Text(link) or nil
	local A = rawget(MelloUI, "QuestActs")
	if not (link and A and A.InsertLink and A.InsertLink(link)) then
		MelloUI:Print(W.Tr(TEXT.pinNoShare))
		return false
	end
	return true
end

-- a map pin's link (anyone's shared pin) opened here: your pin set there (Route's way), the map shown on it; false
-- when the link is not a map pin's
function M:OpenPinLink(link)
	if not (self.isEnabled and C_Map.GetUserWaypointFromHyperlink) then
		return false
	end
	local ok, point = pcall(C_Map.GetUserWaypointFromHyperlink, link)
	local mapID = ok and type(point) == "table" and Finite(point.uiMapID) or nil
	local pos = mapID and point.position
	local x, y
	if type(pos) == "table" then
		x, y = Finite(pos.x), Finite(pos.y)
	end
	if not (mapID and x and y) then
		return false
	end
	PinTo(mapID, x, y, TEXT.pinShared)
	self:Toggle(true)
	local c = win.canvas
	local wx, wy
	if c then
		wx, wy = c:ToWorld(mapID, x, y)
	end
	if wx then
		c:Glide(wx, wy, max(c.z or 1, T.PIN_ZOOM))
	end
	return true
end

local function ClearPin()
	local R, QL = rawget(MelloUI, "Route"), QuestList()
	MelloUI.Safe.DropPin()   -- (2.1.117: a pin that still waits to go up never does)
	if R and R.StopRoute then
		R.StopRoute()
	elseif QL and QL.ClearWaypoint then
		QL.ClearWaypoint()
	end
	MelloUI:PlayUISound("waypoint_clear")
end

-- (2.1.0, qu-01) a click on a pin that holds others (MapPins' merge): a glide to their middle, in until the nearest
-- one stands apart (half as far again as the merge's reach), at least a notch and a half
local SPREAD = { APART = 1.5, AT_LEAST = 1.6, HUB = 1.05 }   -- (2.1.98: a town's hub in past its HUB_TO, where it parts)
local function Spread(pin)
	local c = win.canvas
	local members, reach = pin.members, pin.layer.merge or 16
	local sx, sy, near = 0, 0, nil
	for _, m in ipairs(members) do
		sx, sy = sx + m.wx, sy + m.wy
		if m ~= pin then
			local d = math.sqrt((m.wx - pin.wx) ^ 2 + (m.wy - pin.wy) ^ 2)
			if d > 0 and (not near or d < near) then
				near = d
			end
		end
	end
	local z = c.z * SPREAD.AT_LEAST
	if near then
		z = max(z, reach * SPREAD.APART / (near * c.k1))
	end
	if pin.hub then
		z = max(z, Pins.T.HUB_TO * SPREAD.HUB)
	end
	MelloUI:PlayUISound("click")
	c:Glide(sx / #members, sy / #members, min(z, c.zMax or z))
end

local function Canvas_OnMouseUp(_, button)
	local c = win.canvas
	if button == "RightButton" then
		if IsControlKeyDown() then
			ClearPin()
			return
		end
		-- (a pin that takes a right click: another addon's menu on its node)
		local x, y = c:Cursor()
		local pin = x and win.pins:At(x, y)
		if pin and pin.spec.right and pin.spec.click then
			pin.spec.click(pin, button, PinAnchor(pin))
			return
		end
		if Dungeon.Shown() then
			Dungeon.Out()   -- (2.1.0: a dungeon's plan, then the world)
			return
		end
		c:Out()
		return
	elseif button == "MiddleButton" then
		if Dungeon.Shown() then
			Dungeon.FindMe()
			return
		end
		Layers.FindMe()
		return
	end
	local d = win.drag
	if not d.on then
		return
	end
	d.on = false
	if d.moved then
		-- (let go at speed: the view runs on and is kept where it comes to rest; else here)
		local fast = d.vx * d.vx + d.vy * d.vy >= T.FLING_MIN * T.FLING_MIN
		if not (fast and c:Fling(d.vx, d.vy)) and not c.chasing then
			c.moving = false
			c.stats.lastAt = nil
			c:Refocus()
			SaveView()
		end
	else
		-- (Ctrl: your pin; a click on a pin is the pin's; elsewhere a glide in)
		local pin = win.pins:At(d.x, d.y)
		if IsControlKeyDown() and not Dungeon.Shown() then
			SetPin(d.x, d.y)
		elseif pin and pin.members then
			Spread(pin)   -- (2.1.0: a pin that holds others: in until they part)
		elseif pin and pin.spec.click then
			pin.spec.click(pin, button, pin.spec.enter and PinAnchor(pin) or nil)
		elseif Dungeon.Shown() then
			c:ZoomAt(d.x, d.y, 3)   -- (a dungeon's plan has no maps in it: a step in)
		else
			c:Deeper(d.x, d.y)
		end
	end
end

local function Canvas_OnEnter()
	win.over = true
	win.hoverIn = 0
	Watch(true)
end

local function Canvas_OnLeave()
	win.over = false
	ShowName(nil)
	Dungeon.UnitTip(win.canvas.frame, false)   -- (2.1.89: the members' names under the pointer, away with it)
	PinTip(nil)
	win.mouseX, win.mouseY = nil, nil
	ShowCoords()
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------

-- (2.1.116) the chrome round the map: the kit's window's (T, the shell's inset), or the dresser's while it dresses the
-- window (M.Look: d.G, the Oldschool book's scroll -- the map's live inside from the window's edges, the Layers' column
-- from the map's right edge)
local function Chrome()
	local L = M.Look
	return L.on and L.d and L.d.G or nil
end

-- the window's height besides the canvas's, and the canvas's inset in the body (the scroll's: none, its line on the
-- scroll's hint strip)
local function Rest()
	local G = Chrome()
	if G then
		return G.TOP + G.BOTTOM, 0
	end
	return T.TOP + T.FOOT + T.PAD + 2 * T.IN, T.IN
end

-- the room left and right of the map with the column all out: the window that much wider than the map
local function Sides()
	local G, LT = Chrome(), Log.T
	if G then
		return G.LEFT + G.COL_X + LT.W + G.COL_RIGHT
	end
	return 2 * T.PAD + LT.GAP + LT.RAIL + LT.GAP + LT.W
end

-- the window's height for a map `w` wide (the world's 3 : 2 in its canvas), and the map's width for a window `h` high
local function HeightFor(w)
	local rest, inset = Rest()
	return floor((w - 2 * inset) * 668 / 1002) + rest
end

local function WidthFor(h)
	local rest, inset = Rest()
	return floor((h - rest) * 1002 / 668) + 2 * inset
end

-- the map's width (its body: the canvas and the line under it) and the window's height: the map SHARE of the screen's
-- width, the world's 3 : 2 under it, the window at most 90 % of the screen's height; (2.1.0) and with the rail and the
-- column out beside the map at most WIDE of its width (a narrow screen: the map narrower, never under the column)
local function Size()
	local sw = Finite(UIParent:GetWidth()) or 1280
	local sh = Finite(UIParent:GetHeight()) or 720
	-- (2.1.36) the share the player sized it to with its grip, else SHARE
	local own = M.db and Finite(M.db.mapShare)
	local share = (own and own >= 0.15 and own <= T.WIDE) and own or T.SHARE
	local w = max(T.MIN_W, min(floor(sw * share), floor(sw * T.WIDE) - Sides()))
	local h = HeightFor(w)
	if h > sh * 0.9 then
		h = floor(sh * 0.9)
		w = WidthFor(h)
	end
	return w, h
end

-- (2.1.0) the window as wide as the map, the rail and the column's share `e` out (MapQuestLog's Reveal, every step of
-- its move): the map stays where it stands -- the window's place moved by the share of the change its anchor takes
-- (none for a left one, half for a centred one, all of it for a right one); `still` (a new look's lay): the place
-- kept as it is
local function Unfold(e, still)
	win.e = e
	local f, edge = win.frame, win.edge
	if not edge then
		return
	end
	local LT, G = Log.T, Chrome()
	local w
	if G then
		-- (2.1.116: the scroll's -- the Layers' column beside the map, no rail)
		local open = G.COL_X + LT.W + G.COL_RIGHT
		w = floor(G.LEFT + win.mapW + G.RIGHT0 + (open - G.RIGHT0) * e + 0.5)
	else
		w = floor(2 * edge + win.mapW + LT.GAP + LT.RAIL + (LT.GAP + LT.W) * e + 0.5)
	end
	local old = Finite(f:GetWidth())
	if old and math.abs(old - w) < 0.5 then
		return
	end
	f:SetWidth(w)
	if old and not still and f:GetNumPoints() == 1 then
		local point, rel, rp, x, y = f:GetPoint(1)
		local share = point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5
		if share > 0 and Finite(x) and Finite(y) then
			f:SetPoint(point, rel, rp, x + (w - old) * share, y)
		end
	end
	if G then
		-- (the scroll's frame painted on the window's size: laid again on every width -- the Layers out, the grip)
		M.Look.d:Lay(win)
	end
end

-- (2.1.0) the window's own place until it is moved (the mover's default, and its reset): held by its left edge, the
-- window with the column out centred on the screen -- the map then stands still as the column comes and goes, never
-- pushed aside by the screen's edge
local function Home(frame)
	local sw = Finite(UIParent:GetWidth()) or 1280
	local wide = (win.mapW or 0) + Sides()
	frame:ClearAllPoints()
	frame:SetPoint("LEFT", UIParent, "LEFT", floor(max(0, (sw - wide) / 2)), 0)
end

--------------------------------------------------------------------------------
-- The map sized by its grip (2.1.36; the user, 2026-11-10, of a player on CurseForge: "is it possible to allow the
-- map to be resized without having to open edit mode like adding a window resizer in the corner where you can drag it
-- to make it bigger or smaller", "Resizing the map to be a smaller window also resizes the quest log to where it is
-- difficult to read on an ultra wide display"): W.SizeGrip at the map's bottom-right corner. A drag sizes the MAP --
-- its 3 : 2 kept, the window round it -- never the quest log's column beside it (Edit Layout's Size scales the whole
-- window, the column with it); the size kept as a share of the screen's width (Size, mapShare), the window's top-left
-- corner kept where it stands while the grip is held. Right-click: the standard size and place back. Bounds: MIN_W,
-- the window with the column at most WIDE of the screen, 90 % of its height
--------------------------------------------------------------------------------
local Grip = {}

-- the least and the most map width
function Grip.Bounds()
	local sw = Finite(UIParent:GetWidth()) or 1280
	local sh = Finite(UIParent:GetHeight()) or 720
	local most = floor(sw * T.WIDE) - Sides()
	return T.MIN_W, max(T.MIN_W, min(most, WidthFor(sh * 0.9)))
end

-- the map at width `w` (in bounds): the window's height from its 3 : 2, its width through Unfold (the column as it is)
function Grip.Apply(w)
	local lo, hi = Grip.Bounds()
	w = floor(max(lo, min(hi, w)) + 0.5)
	if w == win.mapW then
		return
	end
	win.mapW = w
	win.frame:SetHeight(HeightFor(w))
	win.body:SetWidth(w)
	Unfold(win.e or 0, true)
end

-- the grip's drag (W.SizeGrip's size, the one drag every own window is sized by: the window held by its top-left
-- corner, the grip under the pointer, the place kept after): right and down make it bigger, whichever moved further,
-- the map's 3 : 2 -- as far as the screen has room
function Grip.Start()
	return win.mapW
end

function Grip.Drag(from, gx, gy, roomX, roomY)
	local dy = gy * 1002 / 668
	local room = min(roomX, roomY * 1002 / 668)
	Grip.Apply((from or 0) + min(room, math.abs(gx) >= math.abs(dy) and gx or dy))
end

function Grip.Stop()
	local sw = Finite(UIParent:GetWidth())
	if M.db and sw and sw > 0 and win.mapW then
		M.db.mapShare = math.floor(win.mapW / sw * 10000 + 0.5) / 10000
	end
end

-- a right-click: the standard size, and its standard place (the standard size seldom fits from where a smaller map
-- was put): placed here
function Grip.Reset()
	if M.db then
		M.db.mapShare = false
	end
	local entry = MelloUI:MoverEntry(win.frame)
	if entry and entry.key ~= nil then
		MelloUI:ForgetPosition(entry.key)
	end
	Grip.Apply((Size()))
	Home(win.frame)
	return true
end

M.Grip = Grip   -- (read only: the tests)

-- the window's parts where the look puts them, at the build and at every switch (shell:OnKit, M.Look.Sync): the map at
-- the left, as wide as Size made it (2.1.116: in the bounds of this look's chrome, the window as high as it makes it);
-- the window round it, the rail and the column; (2.1.116) in the Oldschool book's scroll the map in the scroll's
-- parchment, its canvas the whole body, the dresser's parts laid after
Lay = function(sh)
	local body, f = win.body, win.frame
	local G = Chrome()
	local lo, hi = Grip.Bounds()
	win.mapW = floor(max(lo, min(hi, win.mapW or lo)) + 0.5)
	f:SetHeight(HeightFor(win.mapW))
	local edge, top, foot
	if G then
		edge, top, foot = G.LEFT, -G.TOP, G.BOTTOM
	else
		edge, top = sh:Inset(T.PAD, -T.TOP)
		foot = edge
	end
	body:ClearAllPoints()
	body:SetPoint("TOPLEFT", f, "TOPLEFT", edge, top)
	body:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", edge, foot)
	body:SetWidth(win.mapW)
	win.edge = edge
	local _, inset = Rest()
	local cf = win.canvas.frame
	cf:ClearAllPoints()
	cf:SetPoint("TOPLEFT", body, "TOPLEFT", inset, -inset)
	cf:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -inset, G and 0 or T.FOOT)
	Unfold(win.e or 0, true)
	if G then
		M.Look.d:Lay(win)
	end
end

-- the view laid again on the canvas's size: the first one (the one kept, else your zone) the first time it has a
-- size -- at the show, or at a later size change when the show came before the layout
-- the view laid again (a new size); at an open (onPlayer) centred on the player at the zoom kept (the user, 2026-10-20:
-- "it does not reopen on top of my character location as it should"), where the player's place can be read
local function Refit(onPlayer)
	local c = win.canvas
	if not (c.places and c:Size()) then
		return
	end
	c.box[5] = nil
	-- (2.1.40) the first open after a login: the player's zone framed whole (StartView), not the player at its zoom --
	-- a canvas never laid has no centre yet (it is made with zoom 1, the whole world: what every first open showed)
	if not c.cx then
		c:SetView(StartView(c))
		return
	end
	local x, y
	if onPlayer then
		x, y = Layers.PlayerPoint()
	end
	if x and y then
		c:SetView(x, y, c.z)
	elseif c.cx then
		c:SetView(c.cx, c.cy, c.z)
	else
		c:SetView(StartView(c))
	end
end

local function Canvas_OnSizeChanged()
	if win.frame:IsShown() then
		Refit()
	end
end

-- (2.1.0) inside a dungeon: Dungeon Info's page of it beside its plan (MelloUI_DungeonInfo, when it is there and on)
local function OpenInside(mapID)
	local J = rawget(MelloUI, "DungeonInfo")
	if type(J) == "table" and J.ByMap and J.Open and J.M and J.M.isEnabled then
		local ok, inst = pcall(J.ByMap, mapID)
		if ok and type(inst) == "table" and inst.key then
			pcall(J.Open, inst.key)
		end
	end
end

local function Shown()
	-- (2.1.116) the book's look as it should be now (the book switched on or off while the map was closed)
	if Relook() then
		Lay(win.shell)
	end
	-- (2.1.0) the world's canvas first (its view, its layers), the plan after; the plan kept when it shows again now
	local inside = Dungeon.Current()
	Dungeon.Hide(inside ~= nil and inside == Dungeon.Shown())
	local c = win.canvas
	local t0 = debugprofilestop()
	c:Layout()
	if win.explorationDirty then
		c:Explored(Layers.PlayerPoint())   -- (2.1.107: the fog found since blows away from where you stand)
		win.explorationDirty = nil
	end
	Refit(true)   -- (on the player)
	Layers.Open()
	ns.OneForAllMap.Open()   -- (2.1.119: the books not found yet, at each open)
	if Trails then
		Trails.Open()   -- (2.1.0: the trails worked out at the first open, laid at the view)
	end
	AddonPins.Open()   -- (nothing while its switch is off: other addons' icons left to the game's map)
	Levels.Open()      -- (2.1.55: the level labels; Questie's pass started if a layer of it is on)
	Objectives.Open()
	Log.Shown()
	c.stats.openMs = debugprofilestop() - t0
	local f = win.frame
	f:RegisterEvent("TAXIMAP_OPENED")
	f:RegisterEvent("TAXI_NODE_STATUS_CHANGED")
	f:RegisterEvent("QUEST_LOG_UPDATE")
	f:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
	f:RegisterEvent("SUPER_TRACKING_CHANGED")   -- (2.1.68: the quest followed, Focused Quest Only)
	f:RegisterEvent("DYNAMIC_GOSSIP_POI_UPDATED")
	f:RegisterEvent("MODIFIER_STATE_CHANGED")   -- (2.1.104: Shift's details in a pin's tooltip, PinTipAgain)
	if inside then
		win.opening = true   -- (Dungeon Info's column out at once: the window opens as wide as it)
		OpenInside(inside)   -- (first: Dungeon Info's column out, so the plan's first view fits beside it)
		win.opening = false
		Dungeon.Show(inside)
		ShowName(nil)
	end
end

local function Hidden()
	Layers.Close()
	if Trails then
		Trails.Close()
	end
	AddonPins.Close()
	Levels.Close()
	Objectives.Close()
	Log.Hidden()
	Search.Hidden()
	win.drag.on = false
	Dungeon.UnitTip(win.canvas.frame, false)
	PinTip(nil)
	if win.pinAnchor then
		win.pinAnchor:Hide()
	end
	win.over = false
	if win.canvas then
		win.canvas:Stop()
		win.canvas.moving = false
	end
	SaveView()
	local f = win.frame
	f:UnregisterEvent("TAXIMAP_OPENED")
	f:UnregisterEvent("TAXI_NODE_STATUS_CHANGED")
	f:UnregisterEvent("QUEST_LOG_UPDATE")
	f:UnregisterEvent("QUEST_WATCH_LIST_CHANGED")
	f:UnregisterEvent("SUPER_TRACKING_CHANGED")
	f:UnregisterEvent("DYNAMIC_GOSSIP_POI_UPDATED")
	f:UnregisterEvent("MODIFIER_STATE_CHANGED")
end

-- the window's beat while it shows (the layers' positions; nothing runs while it is closed)
local function Frame_OnUpdate(_, elapsed)
	Layers.Tick(elapsed)
	Dungeon.Tick(elapsed)
	AddonPins.Tick()
	Levels.Tick()
	Objectives.Tick(elapsed)
	ns.OneForAllMap.Tick(elapsed)
	Log.Tick()
	-- (2.1.41) your coordinates as you walk (T.HOVER apart; the mouse's with the name, Hover)
	win.coordsIn = (win.coordsIn or 0) - elapsed
	if win.coordsIn <= 0 then
		win.coordsIn = T.HOVER
		ShowCoords()
	end
end

local function Frame_OnEvent(_, event, key)
	if event == "MODIFIER_STATE_CHANGED" then
		if key == "LSHIFT" or key == "RSHIFT" then
			PinTipAgain()
		end
	elseif event == "MAP_EXPLORATION_UPDATED" and win.canvas then
		if win.frame:IsShown() then
			win.canvas:Explored(Layers.PlayerPoint())
		else
			-- Keep the cached pieces while closed; any number of discoveries needs just one refresh on opening.
			win.explorationDirty = true
		end
	elseif event == "TAXIMAP_OPENED" or event == "TAXI_NODE_STATUS_CHANGED" then
		Layers.Event()   -- (a flight point learned, or a flight master's map: the flights again)
	elseif event == "QUEST_LOG_UPDATE" or event == "QUEST_WATCH_LIST_CHANGED" then
		Objectives.Soon()   -- (the objectives again after the burst)
		ns.OneForAllMap.QuestsSoon()
	elseif event == "SUPER_TRACKING_CHANGED" then
		Objectives.FocusChanged()   -- (2.1.68: Focused Quest Only's quest again; nothing while it is off)
	elseif event == "DYNAMIC_GOSSIP_POI_UPDATED" then
		Layers.GossipChanged()   -- (a guard's directions: the game's marker)
	end
end

-- a canvas's mouse (the world's; 2.1.0: each dungeon's plan's the same)
local function HookCanvas(cf)
	Perf.SetScript(cf, "OnMouseWheel", Canvas_OnMouseWheel)
	Perf.SetScript(cf, "OnMouseDown", Canvas_OnMouseDown)
	Perf.SetScript(cf, "OnMouseUp", Canvas_OnMouseUp)
	Perf.SetScript(cf, "OnEnter", Canvas_OnEnter)
	Perf.SetScript(cf, "OnLeave", Canvas_OnLeave)
	Perf.SetScript(cf, "OnSizeChanged", Canvas_OnSizeChanged)
end

local function Build()
	local f = CreateFrame("Frame", "MelloUIMapFrame", UIParent)
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	local mw, h = Size()
	win.mapW = mw
	f:SetSize(mw + 2 * T.PAD + Log.T.GAP + Log.T.RAIL, h)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:Hide()
	win.frame = f
	win.path = {}
	win.drag = { on = false }
	win.shell = Kit:OwnWindow(f, {
		area = "config", ring = { at = "tl", texture = ICON }, plate = "rail",
		title = W.Tr(TEXT.title), close = true, escape = true, fit = true, sounds = true,   -- (2.1.60: "Karte" in German, as the bags' title)
		-- (2.1.36: dragged by its title bar at any time, Edit Layout not needed -- the player's "moveable on screen like
		-- a window you can drag")
		mover = { key = "MelloUIMap", label = TEXT.title, page = "Map", default = Home, plainDrag = "always" },
	})
	local body = W.Panel(f)
	win.body = body
	-- the canvas over the body, the name under the cursor on the line below it (on the panel: dark ground)
	Canvas.fog = M.db.fog and true or false   -- (2.1.42: Fog Of War, before the first places are laid)
	Canvas.waves = M.db.waves ~= false   -- (2.1.98: the painted map's waves, before its places are laid)
	Canvas.fogMotion = M.db.fogMotion ~= false   -- (2.1.107: the fog's drift and its blowing away)
	local canvas = Canvas.New(body)
	local cf = canvas.frame
	cf:SetPoint("TOPLEFT", body, "TOPLEFT", T.IN, -T.IN)
	cf:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -T.IN, T.FOOT)
	cf:EnableMouse(true)
	cf:EnableMouseWheel(true)
	-- (2.1.29) the view is the map's ground: what is drawn on it (the trails, the quest areas, the pins) keeps its
	-- colours under Dark Mode (its area "map", Modules/DarkMode.lua)
	local dark = type(MelloUI.modules) == "table" and MelloUI.modules.DarkMode
	if type(dark) == "table" and dark.Area then
		dark:Area(cf, "map")
	end
	win.canvas = canvas
	canvas.onRest = SaveView
	-- the pins over it (never scaled), laid with every view; the layers that feed them
	local pins = Pins.New(canvas)
	win.pins = pins
	canvas.onView = function()
		pins:Lay()
		Objectives.View()   -- (1.2.0: the quest areas' edge width and the ones in view)
		Layers.Route()
		Layers.Labels()
		if Trails then
			Trails.View()   -- (2.1.0: the trails' width and the stretches in view)
		end
		Log.ViewChanged()   -- (the Quest List's tab: its Current zone the zone under the view)
		AddonPins.View()    -- (other addons' OnViewChanged)
		ns.Clouds.View()    -- (2.1.108: the clouds near the world's zoom, MapClouds.lua)
	end
	ns.Clouds.Init(canvas)
	ns.Clouds.Set(M.db.clouds ~= false)
	ns.Clouds.Motion(M.db.cloudMotion ~= false)
	Layers.Init(canvas, pins)
	if Trails then
		Trails.Init(canvas)
	end
	AddonPins.Init(canvas, pins)
	Boats.Init(canvas, pins)   -- (2.1.98: the estimated boats' layer and its beat)
	ns.OneForAllMap.Init(canvas, pins)   -- (2.1.119: OneForAll's books and Skyborne spots)
	Levels.Init(canvas, pins)
	Levels.relabel = Layers.Labels   -- (2.1.55: the zones' level lines laid again once Questie's pass is done)
	Objectives.Init(canvas, pins)
	pins:Layer("names", Layers.T.ORDER.names)   -- (made here: its switch applies before the first names are laid)
	pins:Layer("areas", Layers.T.ORDER.areas)   -- (2.1.107: the area names', MapAreas.lua; as the zone names')
	-- the quest log's column beside the map, the rail between them (2.1.0): out or folded as it was left
	win.module = M
	win.Unfold = Unfold
	Log.Init(win)
	-- (2.1.39; the user, 2026-11-10: "we need a scale slider on the map itself to scale its icons"; the pick: the
	-- title row, right of the search) the icons' size, every pin's (MapPins.lua's Pins.SetScale)
	Pins.SetScale(M.db.iconScale)
	local scale = W.Slider(f, T.ICONS_W, function()
		return Pins.scale
	end, function(v)
		M.db.iconScale = v
		Pins.SetScale(v)
	end, { min = Pins.SCALE_MIN, max = Pins.SCALE_MAX, step = 0.05, percent = true })
	scale:SetPoint("TOPRIGHT", f, "TOPRIGHT", T.ICONS_RIGHT, T.ICONS_TOP)
	scale:SetFrameLevel(f:GetFrameLevel() + 20)
	local label = W.Text(f, "GameFontHighlight", TEXT.icons, "text")
	label:SetPoint("RIGHT", scale, "LEFT", -6, 0)
	Perf.HookScript(scale.Slider, "OnEnter", function()
		W.ShowTooltip(scale, TEXT.iconsTip, TEXT.iconsBody, nil, "ANCHOR_BOTTOM")
	end)
	Perf.HookScript(scale.Slider, "OnLeave", W.TipLeave)
	win.iconScale, win.iconLabel = scale, label
	-- (M4) the search in the title row (2.1.39: left of the icons' slider)
	Search.Init(win)
	-- (2.1.0) the layers' page, the rail's gear; the layers as they were left
	Log.Layers({ switches = SWITCHES, groups = GROUPS, on = LayerOn, set = SetLayer, own = OwnOn, children = CHILDREN,
		-- (2.1.117) a row's gear's settings: read from the module's db, written through the setting path (the
		-- configurator's toggle follows, OnSettingChanged lays the change)
		opt = function(key)
			return M.db ~= nil and M.db[key] ~= false
		end,
		setOpt = function(key, on)
			MelloUI:NotifySettingChanged("Map", key, on and true or false)
		end,
		-- (2.1.117) the other addons' pins, an addon at a time: those with pins now, and each one's tick
		owners = AddonPins.Owners, ownerOn = AddonPins.OwnerOn, setOwner = AddonPins.SetOwner })
	ApplyLayers()
	-- (2.1.41) the coordinates at the line's right, clear of the size grip; the name (or the hint) up to them
	local coords = W.Text(body, "GameFontHighlight", nil, "text")
	coords:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -T.COORDS_RIGHT, 5)
	coords:SetJustifyH("RIGHT")
	coords:SetJustifyV("BOTTOM")
	coords:SetWordWrap(false)
	win.coords = coords
	local name = W.Text(body, "GameFontHighlight", nil, "text")
	name:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 8, 5)
	name:SetPoint("BOTTOMRIGHT", coords, "BOTTOMLEFT", -T.COORDS_GAP, 0)
	name:SetJustifyV("BOTTOM")
	name:SetWordWrap(false)
	win.name = name
	ShowName(false)
	HookCanvas(cf)
	-- (2.1.36) the map's own size grip, in the bottom-right corner of the map (above the canvas and its pins)
	win.grip = W.SizeGrip(body, { corner = "BOTTOMRIGHT", level = 30, tip = TEXT.grip, body = TEXT.gripBody,
		size = { window = f, start = Grip.Start, drag = Grip.Drag, stop = Grip.Stop, reset = Grip.Reset } })
	Dungeon.Init(win, HookCanvas)
	Perf.HookScript(f, "OnShow", Shown)
	Perf.HookScript(f, "OnHide", Hidden)
	Perf.SetScript(f, "OnEvent", Frame_OnEvent)
	f:RegisterEvent("MAP_EXPLORATION_UPDATED")   -- (also while closed: invalidate cached exploration)
	Perf.SetScript(f, "OnUpdate", Frame_OnUpdate)
	-- (2.1.116) the look another dressing may stand in for (M.Look): the one handed over, else the book's if it loaded
	-- before this addon; laid on it now and at every switch of the shell's
	local Book = rawget(MelloUI, "Book")
	M.Look.d = M.Look.d or (type(Book) == "table" and Book.Map) or nil
	win.shell:OnKit(M.Look.Sync)
	M.Look.Sync()
end

-- the canvas and its pins (nil until the map first opens): the layers' and the tests' way in
function M:Canvas()
	return win.canvas, win.pins
end

-- the quest log's column (MapQuestLog.lua): the tests' and the dump's way in
function M:QuestLog()
	return Log
end

-- the search (MapSearch.lua): the tests' way in
function M:Search()
	return Search
end

-- (2.1.116) whose dungeon and raid doors the map shows: "plugin" (a HandyNotes plugin's), "data" (MelloUI's own), nil
-- until the map first opens (the Addons page's Who does what)
function M:DoorsFrom()
	return Layers.DoorsFrom()
end

-- (2.1.49) the Gamepad UI's cover of the game's map (MapGamepad.lua): the window's table, the map's width for a window
-- of height h (its 3 : 2 kept, as the grip sizes it), the standard width (the player's grip size or the default), the
-- pin under a canvas point -- its press (the pin's click, a pin of several spread) and its tooltip
function M:Window()
	return win
end

function M.MapWidthFor(h)
	return WidthFor(h)
end

-- (2.1.115; a controller player's report, TheLastAlliance, 2026-12-03: "When hovering over completed quest icons or
-- available quest icons on the map using the crosshair, I'm unable to select them and manually create a route to
-- their locations ... It works for mouse users") with Questie those icons are Questie's own frames, lent to this map:
-- the mouse reaches them by itself, the crosshair asked only for the map's own pins. The pad's look takes them too
-- (Pins:At's `pad`; their spec's padEnter / padLeave / padClick, MapAddonPins.lua)
function M.PadPress(x, y)
	local pin = x and win.pins and win.pins:At(x, y, true)
	if pin and pin.members then
		Spread(pin)
		return true
	elseif pin and pin.spec.click then
		pin.spec.click(pin, "LeftButton", pin.spec.enter and PinAnchor(pin) or nil)
		return true
	elseif pin and pin.spec.padClick then
		pin.spec.padClick(pin)
		return true
	end
	return false
end

function M.PadHover(x, y)
	PinTip(x and win.pins and win.pins:At(x, y, true) or nil)
end

-- (the pad's own buttons on the map, MapGamepad.lua) the player's place in the middle at the zoom kept (as each open
-- does); your pin at a canvas point (Ctrl-click's: Route's way there); the quest column out on its quests' page for
-- the D-pad (its frame)
function M.PadMe()
	local c = win.canvas
	local x, y = Layers.PlayerPoint()
	if not (x and y and c and c.cx) then
		return false
	end
	c:Glide(x, y, c.z)
	return true
end

-- (2.1.58; a player's feedback, TheLastAlliance, 2026-11-17: "You can place a waypoint pin using the gamepad (L
-- Marker), but there is no way to remove it afterward") the Marker button on your pin takes it away, as the game's
-- own map does with the pad (its waypoint near the cursor is cleared, else set there): your pin within a pin's reach
-- of the crosshair, by the game's waypoint itself laid on the canvas (seen in the test client, 2026-11-17: a second
-- press set the pin again -- the waypoint's position was read by a method this client's does not have; MapLayers' XY)
function M.PadPin(x, y)
	local c = win.canvas
	local mapID, nx, ny = Layers.YourPin()   -- (2.1.117: the game's, or the one that still waits to go up)
	if nx and ny and c and c.k1 and x and y then
		local wx, wy = c:ToWorld(mapID, nx, ny)
		local cx, cy = c:Point(x, y)
		if wx and wy and cx and cy then
			local k = c.k1 * c.z
			local dx, dy = (wx - cx) * k, (wy - cy) * k
			local r = T.PIN_REACH / 2 + T.PIN_MARGIN
			if dx * dx + dy * dy <= r * r then
				ClearPin()
				return false
			end
		end
	end
	-- (2.1.115; the same player, 2026-12-02 and again 2026-12-03: "Pressing the analog stick while hovering over a
	-- quest icon should behave the same way as pressing A, recognizing and routing directly to the quest. Generic map
	-- pins ... should only be placed when not hovering over a quest icon") a quest's icon under the crosshair (its
	-- spec's `quest`: an objective's mark, a guide's goal, a giver or a turn-in): its own click, the way to the quest;
	-- your pin only where none is
	local pin = x and win.pins and win.pins:At(x, y, true)
	if pin and pin.spec.quest and not pin.members then
		if pin.spec.click then
			pin.spec.click(pin, "LeftButton", pin.spec.enter and PinAnchor(pin) or nil)
			return true
		elseif pin.spec.padClick then
			pin.spec.padClick(pin)
			return true
		end
	end
	return SetPin(x, y)
end

-- (2.1.58) the rail beside the quest column, for the pad (MapGamepad's spec.also)
function M.PadRail()
	return Log.Rail and Log.Rail() or nil
end

-- (2.1.115) the rail's button the D-pad's right from the map lands on (`from`: the one its left went from)
function M.PadRailFirst(from)
	return Log.PadRailFirst and Log.PadRailFirst(from) or nil
end

function M.PadQuests(page)
	if not win.frame then
		return nil
	end
	page = page or "log"
	if not Log.IsOn(page) then
		Log.Mode(page)
		Log.SetOut(true)
	end
	return Log.Column()
end

-- (the column's B and Y, as the game's quest view) a page over the list showing; B back from it ("map": the layers'
-- page closed, back on the map; "list": a quest's page back to the list); Y on a control: the button to focus
function M.PadOnPage()
	return Log.PadOnPage()
end

function M.PadBack()
	return Log.PadBack()
end

-- the control the column's page starts on
function M.PadFirst()
	return Log.PadFirst()
end

function M.PadMore(control)
	return Log.PadMore(control)
end

-- the window back at its own place (its saved one, else its home) and its own size, after the cover
function M.PlaceBack()
	local f = win.frame
	if not f then
		return
	end
	Grip.Apply((Size()))
	if not MelloUI:RestorePosition("MelloUIMap", f) then
		Home(f)
	end
end

function M:Toggle(show)
	if not self.isEnabled then
		MelloUI:Print(W.Tr(TEXT.off))
		return
	end
	if not win.frame then
		Build()
	end
	if show == nil then
		show = not win.frame:IsShown()
	end
	win.frame:SetShown(show and true or false)
end

-- (the quest log's key, L) the map with your quests beside it; again while they show: the map closed
function M:ToggleLog()
	if not self.isEnabled then
		MelloUI:Print(W.Tr(TEXT.off))
		return
	end
	if not win.frame then
		Build()
	end
	local f = win.frame
	if f:IsShown() and Log.IsOn("log") then
		f:Hide()
		return
	end
	local opening = not f:IsShown()   -- (2.1.0: the window opens with the column out, no move to watch)
	f:Show()
	Log.Mode("log", opening)
	Log.SetOut(true, opening)
end

-- (1.2.0) the map with Dungeon Info beside it (MelloUI_DungeonInfo's J.Open; the page is its own to show)
function M:OpenDungeonInfo()
	if not self.isEnabled then
		MelloUI:Print(W.Tr(TEXT.off))
		return false
	end
	if not win.frame then
		Build()
	end
	local opening = win.opening or not win.frame:IsShown()   -- (as the log's: out at once as the window opens)
	win.frame:Show()
	Log.Mode("dungeonInfo", opening)
	Log.SetOut(true, opening)
	return Log.IsDungeonInfo()
end

-- (2.1.44, the configurator's Addons page: an addon's "Map layers") the map with its layers' page out (the gear's)
function M:OpenLayers()
	if not self.isEnabled then
		MelloUI:Print(W.Tr(TEXT.off))
		return false
	end
	if not win.frame then
		Build()
	end
	local opening = win.opening or not win.frame:IsShown()
	win.frame:Show()
	Log.Mode("layers", opening)
	Log.SetOut(true, opening)
	return true
end

-- (2.1.116) the Oldschool book's scroll's cog (BookMap.lua): the Layers out beside the map, or folded while they show
function M:ToggleLayers()
	if not win.frame then
		return false
	end
	if Log.IsOn("layers") then
		Log.SetOut(false)
	else
		Log.Mode("layers")
		Log.SetOut(true)
	end
	return true
end

-- the map shown with Dungeon Info out (Dungeon Info's key toggles it)
function M:DungeonInfoShown()
	return win.frame ~= nil and win.frame:IsShown() and Log.IsDungeonInfo()
end

-- (2.1.0; the user, 2026-11-03) an instance's plan in place of the world while the window shows (Dungeon Info's page
-- of it: a click on its door or its row), when it has one and Dungeon Maps is on; the plan shown already kept as it is
-- (its wing and view: a boss's page opened from it)
function M:ShowDungeon(mapID)
	if not (self.isEnabled and win.frame and win.frame:IsShown() and Dungeon.Has(mapID)) then
		return false
	end
	if Dungeon.Shown() == mapID then
		return true
	end
	if not Dungeon.Show(mapID) then
		return false
	end
	ShowName(nil)
	return true
end

-- (2.1.0) an instance has a plan to show (Dungeon Info's row tooltip)
function M:HasDungeonMap(mapID)
	return self.isEnabled and Dungeon.Has(mapID)
end

-- (1.2.0) the map glides to a place given in the game's world coordinates (Dungeon Info's Show: a dungeon's door), a
-- box `box` world units across round it (the quest log's Show's least box, 3 times: the door and what is round it)
function M:ShowWorld(wcont, wx, wy, box)
	if not (self.isEnabled and win.canvas and Layers and Layers.WorldPoint) then
		return false
	end
	Dungeon.Hide()   -- (2.1.0: a place on the world, not in a dungeon's plan)
	local x, y = Layers.WorldPoint(wcont, wx, wy)
	if not x then
		return false
	end
	local h = (box or 36) / 2
	win.canvas:Glide(win.canvas:FitBox(x - h, y - h, x + h, y + h))
	return true
end

-- (2.1.116, the book's Quest List: its notice's Show) the map shown and glided to a point of a map (where a quest
-- begins: the pin the Quest List set there); false while the map is off or the point is not on it
function M:ShowPoint(mapID, x, y)
	mapID, x, y = Finite(mapID), Finite(x), Finite(y)
	if not (self.isEnabled and mapID and x and y) then
		return false
	end
	self:Toggle(true)
	local c = win.canvas
	local wx, wy
	if c then
		wx, wy = c:ToWorld(mapID, x, y)
	end
	if not wx then
		return false
	end
	Dungeon.Hide()   -- (a place on the world, not in a dungeon's plan)
	c:Glide(wx, wy, max(c.z or 1, T.PIN_ZOOM))
	return true
end

-- ShowPoint with your pin set there; false, the map as it was, when the point is not on it
function M:ShowPlace(mapID, x, y, label)
	local was = win.frame and win.frame:IsShown()
	if self:ShowPoint(mapID, x, y) then
		PinTo(mapID, x, y, label)
		return true
	end
	if win.frame and not was then
		win.frame:Hide()
	end
	return false
end

-- the map shown and framed on a zone; false, the map as it was, when the zone is not on it
function M:ShowZone(mapID)
	if not self.isEnabled then
		return false
	end
	local was = win.frame and win.frame:IsShown()
	self:Toggle(true)
	if win.canvas and win.canvas.byID[mapID] then
		Dungeon.Hide()
		win.canvas:Fit(mapID)
		return true
	end
	if win.frame and not was then
		win.frame:Hide()
	end
	return false
end

-- a quest's page in the map's quest log (the Quest Tracker's click: the game's map and quest log are this map
-- while it is on). Two answers: this map shown (false: off, or no quest ID -- nothing opened), and the quest's page
-- out (false: not in the log as this map lists it -- the quest log's list stands beside the map instead).
-- (2.1.114; the user, 2026-12-03: a quest opened from the tracker "opens the MelloUI Map and Quest Log, aswell as the
-- Normal Default Map with a Spoken Attachment to it, that should not be the case") The first answer is what the
-- tracker goes by (QuestActs.Open): once this map shows, the game's never opens beside it, as MelloUI.Map:Show
-- answers. Before, one answer: a quest without a page here said false with this map open already, and the tracker
-- opened the game's quest log on top.
function M:OpenQuest(questID)
	questID = Finite(questID)
	if not (self.isEnabled and questID) then
		return false, false
	end
	if not win.frame then
		Build()
	end
	local opening = not win.frame:IsShown()
	win.frame:Show()
	if Log.Select(questID) then
		return true, true
	end
	Log.Mode("log", opening)   -- (no page for it: the quest log's list, as its key shows it)
	Log.SetOut(true, opening)
	return true, false
end

-- (2.1.116, the book's Quest Log: its Show) the map with the quest's page out, glided to where the quest is done (its
-- open objectives, its turn-in once it is ready: Log.ShowQuest); false while the map is off or the quest has no place
function M:ShowQuest(questID)
	questID = Finite(questID)
	if not self:OpenQuest(questID) then
		return false
	end
	return Log.ShowQuest(questID) and true or false
end

--------------------------------------------------------------------------------
-- /mellomap dump and /melloperf map
--------------------------------------------------------------------------------

local function F(v)
	return v and string.format("%.4f", v) or "-"
end

-- (2.1.52; the user, 2026-11-13, of quest marks on this map: "I still cant mouseover them to have the tooltip") /mmap
-- here: what lies under the mouse -- the frames the game says the mouse is over (GetMouseFoci), then every pin within
-- HERE px of it on each layer: MelloUI's own (its layer, its quest or giver) or another addon's frame (Questie's: its
-- kind, quest, Questie's own hidden mark, its picture shown, its vertex alpha -- Questie's tooltip shows nothing at 0 --
-- its mouse, its OnEnter). A dump only: its tables made on the command
-- (2.1.98; the user, 2026-11-28: "We are still missing the realtime tracking of boats and zepelins on the map") a probe:
-- what the client's C_PvP.GetBattlefieldVehicles (the game's own map's moving vehicles) answers for your zone, the
-- maps above it and the zones beside it -- each vehicle's place, facing, picture, name, player or not -- to learn
-- whether the boats and zeppelins come through it on this client. A dump only: its tables made on the command
local function Vehicles()
	local out = {}
	local function Add(...)
		out[#out + 1] = string.format(...)
	end
	local api = rawget(_G, "C_PvP")
	if not (api and api.GetBattlefieldVehicles) then
		return "This client has no C_PvP.GetBattlefieldVehicles."
	end
	local here = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	here = Finite(here)
	if not here then
		return "No map for you right now."
	end
	local maps, seen = {}, {}
	local function Take(id)
		id = Finite(id)
		if id and not seen[id] then
			seen[id] = true
			maps[#maps + 1] = id
		end
	end
	Take(here)
	local info = C_Map.GetMapInfo(here)
	local parent = info and Finite(info.parentMapID)
	Take(parent)
	if parent then
		local okC, kids = pcall(C_Map.GetMapChildrenInfo, parent, Enum.UIMapType.Zone)
		for _, k in ipairs(okC and type(kids) == "table" and kids or {}) do
			Take(k.mapID)
		end
	end
	local any = 0
	for _, id in ipairs(maps) do
		local okV, list = pcall(api.GetBattlefieldVehicles, id)
		local n = okV and type(list) == "table" and #list or 0
		local mi = C_Map.GetMapInfo(id)
		if n > 0 or id == here then
			Add("%d %s: %s", id, tostring(mi and Text(mi.name) or "?"), okV and (n .. " vehicles") or ("error " .. tostring(list)))
		end
		for i = 1, n do
			local v = list[i]
			Add("  %d. %s at %s, %s facing %s, %s, player %s, alive %s", i, tostring(Text(v.name) or "-"),
				tostring(Finite(v.x) and string.format("%.4f", v.x) or "?"), tostring(Finite(v.y) and string.format("%.4f", v.y) or "?"),
				tostring(Finite(v.facing) and string.format("%.2f", v.facing) or "?"), tostring(Text(v.atlas) or "-"),
				tostring(v.isPlayer), tostring(v.isAlive))
			any = any + 1
		end
	end
	Add("%d vehicles on %d maps looked at (yours %d)", any, #maps, here)
	return table.concat(out, "\n")
end

local HERE = 14
local function Here()
	local out = {}
	local function Add(...)
		out[#out + 1] = string.format(...)
	end
	local okF, foci = pcall(rawget(_G, "GetMouseFoci") or error)
	Add("The game: the mouse is over")
	for i, f in ipairs(okF and type(foci) == "table" and foci or {}) do
		local okN, name = pcall(f.GetDebugName, f)
		Add("  %d. %s", i, tostring(okN and name or "?"))
	end
	local pins = win.pins
	if not (pins and win.frame and win.frame:IsShown()) then
		Add("The map is not open.")
		return table.concat(out, "\n")
	end
	local cx, cy = GetCursorPosition()
	Add("Pins within %d px of the mouse:", HERE)
	for name, layer in pairs(pins.layers) do
		local lf = layer.frame
		local s, left, top = lf:GetEffectiveScale(), lf:GetLeft(), lf:GetTop()
		if s and left and top then
			local mx, my = cx / s - left, top - cy / s
			for key, pin in pairs(layer.pins) do
				if pin.shown and pin.x and pin.y and math.abs(pin.x - mx) <= HERE and math.abs(pin.y - my) <= HERE then
					local f = pin.spec and pin.spec.frame
					if f then
						local d = rawget(f, "data")
						local tex = rawget(f, "texture")
						local okV, _, _, _, va = pcall(tex and tex.GetVertexColor, tex)
						local okL, fname = pcall(f.GetDebugName, f)
						Add("  [%s, layer %s] another addon's frame %s: kind %s, quest %s %s, its hidden %s, shown %s, "
							.. "visible %s, its picture shown %s, vertex alpha %s, mouse %s, OnEnter %s, alpha %s, %s %s",
							name, tostring(layer.on), tostring(okL and fname or "?"),
							tostring(type(d) == "table" and d.Type), tostring(type(d) == "table" and d.Id),
							tostring(type(d) == "table" and d.Name), tostring(rawget(f, "hidden")), tostring(f:IsShown()),
							tostring(f:IsVisible()), tostring(tex and tex:IsShown()), tostring(okV and va),
							tostring(f:IsMouseEnabled()), tostring(f:GetScript("OnEnter") ~= nil), tostring(f:GetAlpha()),
							f:GetFrameStrata(), tostring(f:GetFrameLevel()))
					else
						local d = pin.data
						Add("  [%s, layer %s] MelloUI's pin %s: quest %s %s, giver %s", name, tostring(layer.on),
							tostring(key), tostring(type(d) == "table" and d.questID), tostring(type(d) == "table" and d.title),
							tostring(type(d) == "table" and d.giver))
					end
				end
			end
		end
	end
	local look = rawget(MelloUI, "QuestieLook")
	Add("Questie's givers are the givers: %s", tostring(look and look.Givers and look.Givers()))
	return table.concat(out, "\n")
end

local function Dump()
	local c = win.canvas
	if not (c and c.places) then
		return "The map has not been opened yet."
	end
	local out = {}
	out[#out + 1] = string.format("world %s x %s, view %s %s zoom %s (max %s), canvas %s x %s", F(c.W), F(c.H),
		F(c.cx), F(c.cy), F(c.z), F(c.zMax), F(c.cw), F(c.ch))
	local caves, cavesLive = 0, 0
	c:EachPlace(function(p)
		if p.kind == "cave" then
			-- (the caves counted in one line: 358 of them)
			caves = caves + 1
			cavesLive = cavesLive + (p.live and 1 or 0)
			return
		end
		out[#out + 1] = string.format("%5d %-9s %-24s %s %s %s %s alpha %s %s tiles %s", p.id, p.kind, p.name or "?",
			F(p.left / c.W), F(p.right / c.W), F(p.top / c.H), F(p.bottom / c.H), F(p.alpha), p.live and "live" or "-",
			p.tiles and #p.tiles or "-")
	end)
	out[#out + 1] = string.format("caves %d, %d in view now", caves, cavesLive)
	-- (2.1.98; the painting looked pale in the real client, about twice as bright as its files) each live painted
	-- place's first shown tile, as the game draws it: its blend, colour, alpha, layer and file
	c:EachPlace(function(p)
		if not (p.live and (p.kind == "paint" or p.kind == "paintsea" or p.kind == "paintocean" or p.kind == "towns")) then
			return
		end
		local shown = 0
		local first
		for _, t in ipairs(p.tiles or {}) do
			if t.shown and t.tex then
				shown = shown + 1
				first = first or t
			end
		end
		local line = string.format("  paint %d: level %s, frame alpha %s, %d tiles shown", p.id,
			tostring(p.frame and p.frame:GetFrameLevel()), F(p.frame and p.frame:GetEffectiveAlpha()), shown)
		if first then
			local tex = first.tex
			local okB, blend = pcall(tex.GetBlendMode, tex)
			local okV, r, g, b, a = pcall(tex.GetVertexColor, tex)
			local okL, layer, sub = pcall(tex.GetDrawLayer, tex)
			local okD, desat = pcall(tex.GetDesaturation, tex)
			local okF, file = pcall(tex.GetTexture, tex)
			line = line .. string.format("; tile blend %s, colour %s %s %s %s, alpha %s, layer %s %s, desat %s, file %s",
				tostring(okB and blend), F(okV and r), F(okV and g), F(okV and b), F(okV and a), F(tex:GetAlpha()),
				tostring(okL and layer), tostring(okL and sub), F(okD and desat), tostring(okF and file))
		end
		out[#out + 1] = line
	end)
	-- (2.1.49) the Gamepad UI's cover of the game's map (MapGamepad.lua)
	if ns.Pad and ns.Pad.Dump then
		ns.Pad.Dump(function(line)
			out[#out + 1] = line
		end)
	end
	return table.concat(out, "\n")
end

local function PerfReport()
	local c = win.canvas
	if not (c and c.places) then
		return "The map has not been opened yet: open it (/mellomap), move it about, then /melloperf map again."
	end
	local s = c:Stats()
	local avg = s.moveFrames > 0 and s.moveSum / s.moveFrames or 0
	local lines = {
		string.format("Places laid: %d (in %.2f ms, at the first open)", s.placed, s.layoutMs or 0),
		string.format("Last open: %.2f ms", s.openMs or 0),
		string.format("View set %d times: the last %.3f ms, the most %.3f ms of Lua", s.views, s.lastMs, s.maxMs),
		string.format("While it moved: %d frames, %.1f ms on average, %.1f ms the longest", s.moveFrames, avg, s.moveMax),
		string.format("Culled %d times; maps in view %d; tiles shown %d of %d known, %d made, %d files set, %d waiting",
			s.culls, s.live, s.shown, s.tiles, s.made, s.files, s.queued),
		"The numbers since the last /melloperf map reset.",
	}
	return table.concat(lines, "\n")
end

--------------------------------------------------------------------------------
-- The game's map key (the user, 2026-10-20: "this map is going to be a
-- replacement for the Default "M" "L" keybinds map, and users will only see
-- and interract with this one"): while the map is on, every key bound to the
-- game's world map opens this one, every key bound to the game's quest
-- log opens it with the quest log out (MapQuestLog.lua) -- override bindings
-- on a frame of ours, never the player's own bindings changed; set out of a
-- fight (the bindings are locked in one: done as it ends); set again when the
-- player binds other keys; given back when the map goes off.
--------------------------------------------------------------------------------

-- the game's action, and the map's command (Bindings.xml) its keys run instead (MelloUI.Keys, Core/Keys.lua: the one
-- key takeover, the book's too)
local KEYS = { { "TOGGLEWORLDMAP", "MELLOUI_MAP_TOGGLE" }, { "TOGGLEQUESTLOG", "MELLOUI_MAP_QUESTLOG" } }
local Keys = MelloUI.Keys.New(KEYS)

local function TakeKeys(on)
	Keys:Take(on)
end

-- the keys this map holds now (the tests and the dump), and each one's command
function M:Keys()
	return Keys.bound, Keys.boundCmd
end

-- The minimap's zone header (1.0; the user, 2026-10-20: "clicking on the top part of the minimap, opens the default
-- wow Map"): the game's zone button (MinimapCluster.ZoneTextButton) calls ToggleWorldMap, which these keys never
-- reach. While this map is on, an own click catcher lies over the button -- a cover: nothing of the game's button is
-- changed -- from its left edge to the clock's (TimeManagerClockButton keeps its own click), one level over it; its
-- tooltip the game's own (the zone, its PvP state, the World Map key). Off: hidden, the game's click again.
local Header = {}

local function HeaderTip(self)
	local button = Header.button
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	local ok = false
	local pvp, setTip = rawget(_G, "C_PvP"), rawget(_G, "Minimap_SetTooltip")
	if pvp and pvp.GetZonePVPInfo and type(setTip) == "function" then
		local pvpType, _, factionName = pvp.GetZonePVPInfo()
		ok = pcall(setTip, pvpType, factionName)
	end
	if not ok then
		local zone = rawget(_G, "GetZoneText")
		GameTooltip:SetText(zone and zone() or "")
	end
	local line = button and button.tooltipText
	if type(line) == "string" then
		GameTooltip:AddLine(line, 1, 1, 1)
	end
	GameTooltip:Show()
end

-- from the button's left edge to the clock's (the clock keeps its own click)
local function HeaderLay(cover, button)
	local clock = rawget(_G, "TimeManagerClockButton")
	cover:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT")
	if clock and clock:IsShown() then
		cover:SetPoint("TOPRIGHT", clock, "TOPLEFT", -1, 0)
	else
		cover:SetPoint("TOPRIGHT", button, "TOPRIGHT")
	end
end

local function TakeHeader(on)
	local button = MinimapCluster and MinimapCluster.ZoneTextButton
	if not button then
		return
	end
	local cover = Header.cover
	if not on then
		if cover then
			cover:Hide()
		end
		return
	end
	if not cover then
		Header.button = button
		-- (MelloUI.Keys.Cover: one level over the button, again after each time MinimapPanel lifts the zone row)
		cover = MelloUI.Keys.Cover(button, { onClick = function()
			M:Toggle()
		end, onEnter = HeaderTip, lay = HeaderLay })
		Header.cover = cover
	end
	cover:Lay()
	cover:Show()
end

--------------------------------------------------------------------------------
-- Module lifecycle
--------------------------------------------------------------------------------

function M:OnInit(db)
	self.db = db
end

-- (2.1.98) the painted map's waves as the setting has them: rolling in, or still
local function Waves()
	local on = not (M.db and M.db.waves == false)
	if Canvas.waves == on then
		return
	end
	Canvas.waves = on
	if win.canvas then
		win.canvas:Waves()
	end
end

-- (2.1.42) Fog Of War as the setting has it: the places laid again with their unexplored pieces, or without
local function Fog()
	local on = M.db and M.db.fog and true or false
	if Canvas.fog == on then
		return
	end
	Canvas.fog = on
	if win.canvas then
		win.canvas:Explored()
	end
end

-- (2.1.107) the fog's motion as the setting has it: its clouds drifting or still, a found place blown away or faded
local function FogMotion()
	local on = not (M.db and M.db.fogMotion == false)
	if Canvas.fogMotion == on then
		return
	end
	Canvas.fogMotion = on
	if win.canvas then
		win.canvas:FogMotion()
	end
end

function M:OnEnable(db)
	self.db = db or self.db
	-- (2.1.119) OneForAll's dungeon row split: its rares by the Rares row, its quest givers' row the old one's state
	local l = type(self.db.layers) == "table" and self.db.layers
	if l and l.ofaDungeonNpcs ~= nil then
		if l.ofaDungeonNpcs == false and l.ofaDungeonQuests == nil then
			l.ofaDungeonQuests = false
		end
		l.ofaDungeonNpcs = nil
	end
	if win.frame then
		win.frame:RegisterEvent("MAP_EXPLORATION_UPDATED")
	end
	TakeKeys(true)
	TakeHeader(true)
	Dungeon.Listen(true)   -- (2.1.0: the bosses down this run, for a dungeon's plan)
	Fog()   -- (a profile's)
	FogMotion()   -- (2.1.107)
	Waves()   -- (2.1.98)
	ns.Clouds.Set(self.db.clouds ~= false)   -- (2.1.108: the clouds near the world's zoom, and their drift)
	ns.Clouds.Motion(self.db.cloudMotion ~= false)
	Layers.MiniFlights(LayerOn("flights"))   -- (2.1.50: the flight masters on the minimap)
	Layers.MiniSpirits(LayerOn("spirits"))   -- (2.1.92: the spirit healers there, by the same switch)
	Boats.Start(self.db)   -- (2.1.98: the boats' times learned: your rides, the shouts, the others')
	ns.Guild.Start(self.db)   -- (2.1.119: the guild members' places, yours to them)
	Boats.Mini(LayerOn("boats"))   -- (2.1.98: the estimated boats there, by the same switch)
	Town.Mini(true)   -- (2.1.53: the town marks there, by the same switches)
	AddonPins.MiniRares(true)   -- (2.1.57: another addon's rares off the minimap while RareScanner's stand there)
	Levels.Mini(true)   -- (2.1.55: the pills and fishing badges there, by the same switches)
	Layers.Corpse(true)   -- (2.1.65: your corpse on this map and the minimap, as the game's own map has it)
	HoldPlaces()   -- (2.1.80: the game's quest places switch held on while the objectives layer reads them)
	MelloUI.OneForAll.Hold()   -- (2.1.119: OneForAll's dungeon map key held off, this map's own opens)
end

function M:OnSettingChanged(key, _, db)
	self.db = db or self.db
	ns.Guild.Db(self.db)   -- (2.1.119: a profile's table, the guild members' too)
	if key == "fog" then
		Fog()
	elseif key == "fogMotion" then
		FogMotion()
	elseif key == "waves" then
		Waves()
	elseif key == "clouds" then
		ns.Clouds.Set(self.db.clouds ~= false)   -- (2.1.108)
	elseif key == "cloudMotion" then
		ns.Clouds.Motion(self.db.cloudMotion ~= false)
	elseif key == "boatsChannel" then
		Boats.Channel(self.db.boatsChannel ~= false)   -- (2.1.98: the channel joined or left)
	elseif key == "guildShare" then
		ns.Guild.ShareChanged()   -- (2.1.119)
	elseif key == "guildDotScale" or key == "guildZoomScale" or key == "guildOffline" or key == "guildOfflineDays" then
		ns.Guild.Lay()
	end
end

-- (MelloUI.Map:Show(uiMapID), the API's) the map opened, framed on that map
AddonPins.Shown(function(uiMapID)
	if not M.isEnabled then
		return false
	end
	M:Toggle(true)
	if uiMapID and win.canvas then
		Dungeon.Hide()
		if win.canvas.byID[uiMapID] then
			win.canvas:Fit(uiMapID)
		end
	end
	return true
end)

function M:OnDisable()
	TakeKeys(false)
	TakeHeader(false)
	Dungeon.Listen(false)
	Layers.MiniFlights(false)   -- (2.1.50)
	Layers.MiniSpirits(false)   -- (2.1.92)
	Boats.Stop()   -- (2.1.98)
	ns.Guild.Stop()   -- (2.1.119)
	Boats.Mini(false)
	Town.Mini(false)   -- (2.1.53)
	AddonPins.MiniRares(false)   -- (2.1.57)
	Levels.Mini(false)   -- (2.1.55)
	Layers.Corpse(false)   -- (2.1.65)
	HoldPlaces()   -- (2.1.80: the switch given back)
	MelloUI.OneForAll.Hold()   -- (2.1.119: OneForAll's dungeon map key given back)
	if win.frame then
		Dungeon.Hide()
	end
	Log.Unmount()   -- (the Quest List's page back to the game's column, whose map is the player's again)
	if win.frame then
		win.frame:Hide()
		win.frame:UnregisterEvent("MAP_EXPLORATION_UPDATED")
		win.explorationDirty = true   -- (discoveries while disabled are not watched)
	end
end

SLASH_MELLOMAP1 = "/mellomap"
SLASH_MELLOMAP2 = "/mmap"
SlashCmdList.MELLOMAP = function(msg)
	local cmd = strtrim(msg or ""):lower()
	if cmd == "dump" then
		MelloUI:ShowText("Map", Dump())
	elseif cmd == "vehicles" then   -- (2.1.98: what the client says of the boats and zeppelins near you; Vehicles)
		MelloUI:ShowText("Map: vehicles", Vehicles())
	elseif cmd == "boats" then   -- (2.1.98: what the boat estimates learned and see; MapBoats' Dump)
		MelloUI:ShowText("Map: boats", Boats.Dump())
	elseif cmd == "here" then   -- (2.1.52: what lies under the mouse; Here)
		MelloUI:ShowText("Map: under the mouse", Here())
	elseif cmd == "share" then
		M:SharePin()
	elseif cmd == "" then
		M:Toggle()
	else
		MelloUI:Print(W.Tr(TEXT.usage))
	end
end

if MelloUI.Perf.AddReport then
	MelloUI.Perf:AddReport("map", "Performance: the map", function(arg)
		if arg == "reset" and win.canvas then
			win.canvas:ResetStats()
			return "The map's numbers start again."
		end
		return PerfReport()
	end)
end

-- the key binding's names (Bindings.xml)
BINDING_HEADER_MELLOUI = "MelloUI"
BINDING_NAME_MELLOUI_MAP_TOGGLE = "Open or close MelloUI's map"
BINDING_NAME_MELLOUI_MAP_QUESTLOG = "Open MelloUI's map with your quests"
-- (pull request #64) in the language in use, again when it changes: Core's Lang; a world without it, the English
if MelloUI.Lang and MelloUI.Lang.BindingLabel then
	MelloUI.Lang:BindingLabel("BINDING_NAME_MELLOUI_MAP_TOGGLE", BINDING_NAME_MELLOUI_MAP_TOGGLE)
	MelloUI.Lang:BindingLabel("BINDING_NAME_MELLOUI_MAP_QUESTLOG", BINDING_NAME_MELLOUI_MAP_QUESTLOG)
end

ns.Map = M
ns.addon = ADDON
