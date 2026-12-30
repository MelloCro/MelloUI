--------------------------------------------------------------------------------
-- MelloUI - Route
--
-- Draws the way to the map waypoint on the world map and on the minimap.
-- The client has no road or terrain data for addons, so the module learns
-- the roads from you: every half second it drops a breadcrumb where you
-- stand, links it to the previous one, and keeps the result as a graph of
-- paths you have walked, plus flights you have taken and the boats and
-- zeppelins the Quest List knows. A route is the cheapest way through that
-- graph from you to the waypoint (A*), with straight legs to reach the graph;
-- where nothing has been learned yet, it is a straight line.
--
-- Persistence: what is learned is kept as MelloUIRoutes, which the game
-- writes at logout and on /reload and brings back at login (it can arrive a
-- few seconds late: AdoptSaved polls for it). Since 0.19.9 Route is an addon
-- of its own (MelloUI_Route) and saves it in its own saved variable,
-- MelloUIRouteSaved, with the road recorder's records ("Saved with Route",
-- below). Tools\bake_routes.py also bakes it into RouteData.lua, which the
-- addon loads like any other file, so the roads can ship to every player.
--
-- The traced roads and the quest objective places are the MelloUI_Companion
-- addon's (loaded on demand, Core\Companions.lua), and the graph is built the
-- first time a route is wanted, a couple of milliseconds a frame, not at
-- login (user, 2026-09-24): see "Building the graph" below.
--------------------------------------------------------------------------------

-- (0.19.9: an addon of its own, MelloUI_Route, loaded right after MelloUI:
-- MelloUI from its namespace when the addon hands it one, else the global)
local ADDON, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
-- frames made in a game window: Core's maker, so the game's gamepad
-- navigation never walks an open window for each one (MelloUI.Safe.CreateFrame)
local CreateFrame = MelloUI.Safe.CreateFrame
local Perf = MelloUI.Perf:Scope("MelloUI_Route (Route)")
local hooksecurefunc, C_Timer = Perf.hooksecurefunc, Perf.C_Timer

local M = MelloUI:RegisterModule("Route", {
	title = "Route",
	desc = "Draws the way to your waypoint on the world map and the minimap, along real roads.",
	icon = "Interface\\Icons\\Ability_Tracking",
	flavour = "A trail of gems from here to there, along the roads you have walked before.",
	group = "Quests and travel", navOrder = 2,
	-- each character's own flight points (CharFlightsKey): never in a profile, never wiped by one; (2.1.63) the player's
	-- own in-game navigation setting while the World Marker holds it on (Beacon.HoldNavigation)
	keep = { "^flights_", "^speed_", "^savedInGameNav$" },
	enabledByDefault = true,
	defaults = {
		worldMap = true,
		minimap = true,
		distanceText = true,
		travelTime = true,
		learn = true,
		trackQuests = true,
		trackFirstWatched = false,
		followGuide = true,
		worldMarker = true,
		routeBeam = true,
		markerWisp = "firefly",
		arriveLight = true,
		drawIn = true,
		markerSound = true,
		lineWidth = 3,
		trailLook = "beads",
		trailOwnColour = false,
		trailColour = "palette:selectedTrim",   -- (the user: "default to the normal yellow": the trail's own gold)
		arrive = 25,
		flightHint = true,
		flightWindow = false,
		chatCoords = true,
		pathfinding2 = false,
		preload = false,
		boatTimes = true, boatMargin = 20, avoidMobs = "little", avoidLevels = 2, speedReminder = true, remindEvery = 5, usePorts = true, mageTeleports = true, avoidTowns = true, shareRoute = true, shareFriends = false,
		repairStop = true, repairBelow = 0.25, flightStops = true, partyView = true,
	},
	options = {
		{ type = "header", name = "Drawing" },
		{ type = "toggle", key = "worldMap", name = "Route On The World Map",
		  desc = "Draws the route and its destination flag on the world map." },
		{ type = "toggle", key = "minimap", name = "Route On The Minimap",
		  desc = "Draws the nearby part of the route on the minimap." },
		{ type = "dropdown", key = "trailLook", name = "Trail Look", values = {
			{ value = "beads", label = "Red Beads" },
			{ value = "line", label = "Gilded Line" },
			{ value = "dashes", label = "Waymarks" },
		  }, desc = "How the route is drawn: red beads, a gold line, or gold dashes." },
		{ type = "slider", key = "lineWidth", name = "Trail Size", min = 1, max = 8, step = 1,
		  desc = "How big the route's trail is." },
		-- (2.1.123; a player via the user: "is there a way to change the route line to a different color? I'm colorblind
		-- and its really hard to see") M.TrailTint: the beads' middle, the line and the dashes in a colour of your own
		{ type = "toggle", key = "trailOwnColour", name = "Own Trail Colour",
		  desc = "Draws the route's trail in a colour you pick instead of the look's red or gold. Helps when the trail is hard to see, with colour blindness too." },
		{ type = "colour", key = "trailColour", parent = "trailOwnColour", name = "Trail Colour",
		  desc = "The trail's colour with Own Trail Colour: the middle of the beads, the line and the dashes." },
		{ type = "toggle", key = "trackQuests", name = "Route To The Tracked Quest",
		  desc = "Without a map pin, routes to the quest you track: its next objective, then its turn-in." },
		{ type = "toggle", key = "trackFirstWatched", parent = "trackQuests", name = "Fall Back To The First Tracked Quest",
		  desc = "When no quest is followed, routes to the first quest on the game's watch list." },
		-- (2.1.17; the user, 2026-11-07: "how can people disable the compatibility with restedxp on the objective
		-- tracker?" -- only /route guide did it) Guides.lua's Following(); the change refreshes as the slash word does
		{ type = "toggle", key = "followGuide", name = "Follow Guide Addons",
		  desc = "Shows the current steps of RestedXP and other guide addons in the Quest Tracker and routes to them, "
			.. "hiding the guide's own arrow and window. Off, the guide keeps its own." },
		{ type = "toggle", key = "distanceText", name = "Distance Under The Minimap",
		  desc = "The distance left and the destination under the minimap." },
		{ type = "toggle", key = "travelTime", name = "Travel Time",
		  desc = "About how long the rest of the way takes, beside the distance." },
		{ type = "toggle", key = "worldMarker", name = "World Marker",
		  desc = "A mark over the destination in the world with its distance; an arrow points the way when it is off screen." },
		{ type = "toggle", key = "routeBeam", parent = "worldMarker", name = "Light Beam",
		  desc = "A slim beam of light over the destination, seen from far away." },
		{ type = "dropdown", key = "markerWisp", parent = "worldMarker", play = "wisp", name = "Wisp", values = {
			{ value = "firefly", label = "Firefly" },
			{ value = "embers", label = "Embers" },
			{ value = "off", label = "Off" },
		  }, desc = "A small light flies from you to a new destination and lights it." },
		{ type = "toggle", key = "drawIn", play = "draw", name = "Route Draws In",
		  desc = "A new route grows from you to the destination instead of appearing all at once." },
		{ type = "toggle", key = "arriveLight", play = "arrive", name = "Arrival Light",
		  desc = "The mark sinks into a ring of light when you arrive." },
		{ type = "toggle", key = "markerSound", parent = "worldMarker", name = "Marker Sounds",
		  desc = "A soft sound when the World Marker appears or changes." },
		{ type = "header", name = "Arrival" },
		{ type = "slider", key = "arrive", name = "Arrived Within (yards)", min = 10, max = 100, step = 5,
		  desc = "How close you must get for the route to end." },
		-- (2.1.97; the user, of a click on coordinates people post in chat: "Yes, add it") M.Way.Chat
		{ type = "toggle", key = "chatCoords", name = "Clickable Coordinates In Chat",
		  search = "coordinates coords chat link way waypoint click",
		  desc = "Coordinates in chat, such as 45.2 63.8 or 45, 63, become a link: a click shows the way there. You can also type /way 45.2 63.8." },
		{ type = "header", name = "Flights" },
		{ type = "toggle", key = "flightHint", name = "Flight Map Help",
		  desc = "At a flight master, shows where your route flies to and how long the flight takes." },
		{ type = "toggle", key = "flightWindow", name = "Flight Window", new = "2.1.128",
		  search = "flight time timer gryphon wyvern land early stop taxi countdown",
		  desc = "While you fly, a small window shows where you are going, the time left and your gryphon on its way. Its button lands you at the next stop. Drag it anywhere; switch it off to use another addon's." },
		-- (2.1.119; the user, 2026-12-09: "the hud marker doesn't direct you to the actual spot you need to go next --
		-- the flypoint ... add a x/n fraction") StandIn.Update's hops (NextHop)
		{ type = "toggle", key = "pathfinding2", name = "Pathfinding 2.0 Beta", new = "2.1.129",
		  search = "beta pathfinding hop flight master boat step",
		  desc = "Test: the World Marker leads you to each flight master and boat on the way, and shows which step you are on (1/3). Routes count on your mount or speed form, so a flight is only taken when it saves time, with a reminder when you walk far without it; a place nothing reaches gives up sooner. Searches are faster, and the paths you learn are kept lean." },
		-- (2.1.119; the user, 2026-12-09: "If a boat takes 4 minutes to arrive ... should we route including the
		-- 'waiting for boat' boat times with a window for 'do we think you can make the boat'", "What about attempting to
		-- avoid monsters at or above your level", "The Monster avoidance, boat timing, and the 'Mount Up/etc' warning
		-- should be toggles/adjustable")
		{ type = "toggle", key = "boatTimes", parent = "pathfinding2", name = "Time The Boats", new = "2.1.129",
		  search = "boat zeppelin wait timetable schedule",
		  desc = "Where the boat's times are known (the map's boat timetable), a route counts the wait for the next one you can catch, so a boat about to arrive beats a flight and one just gone may not." },
		{ type = "slider", key = "boatMargin", parent = "boatTimes", name = "Boat Margin (seconds)", min = 5, max = 60, step = 5,
		  new = "2.1.129", desc = "How long before a boat leaves you must reach the dock for the route to count on that boat; later, it plans for the next one." },
		{ type = "dropdown", key = "avoidMobs", parent = "pathfinding2", name = "Avoid Monsters", new = "2.1.129", values = {
			{ value = "off", label = "Off" },
			{ value = "little", label = "A little" },
			{ value = "lot", label = "A lot" },
		  }, search = "monster mob aggro avoid danger elite",
		  desc = "Routes keep clear of hostile monsters' camps (from Questie's data; Questie needed). A little: a detour only when it costs little. A lot: well around them." },
		{ type = "slider", key = "avoidLevels", parent = "pathfinding2", name = "Count Monsters From Levels Below You", min = 0, max = 10, step = 1,
		  new = "2.1.129", desc = "Monsters this many levels under yours and above are avoided; elites count double." },
		{ type = "toggle", key = "shareRoute", parent = "pathfinding2", name = "Share My Route With My Group", new = "2.1.129",
		  search = "party group raid leader destination share follow meet halfway",
		  desc = "Group members who use MelloUI see where you are heading, and you see theirs: the group leader's new destination is offered in chat, and a member's menu (their portrait, their name) gets Navigate, Meet Halfway and Go Where They Are Going." },
		{ type = "toggle", key = "shareFriends", parent = "pathfinding2", name = "Share My Position With Friends", new = "2.1.129",
		  search = "friends position share navigate find",
		  desc = "Friends from your friend list who use MelloUI can ask where you are and be led to you. Only friends, only while they ask, never from inside a dungeon. Off: nobody can." },
		{ type = "toggle", key = "avoidTowns", parent = "pathfinding2", name = "Avoid Enemy Towns", new = "2.1.129",
		  search = "enemy town guards horde alliance pvp contested avoid",
		  desc = "Routes go round the other faction's towns and their guards (Tarren Mill, Southshore, Astranaar...), unless the town is where you are going or the way round is far longer." },
		{ type = "toggle", key = "usePorts", parent = "pathfinding2", name = "Hearthstone", new = "2.1.129",
		  search = "hearthstone hearth astral recall teleport moonglade inn",
		  desc = "A route may begin with your Hearthstone, a shaman's Astral Recall or a druid's Teleport: Moonglade when that is quicker, ready or nearly ready. Where you are bound is learned at the innkeeper, or the first time you use your Hearthstone." },
		{ type = "toggle", key = "mageTeleports", parent = "pathfinding2", name = "Mage Teleports", new = "2.1.129",
		  search = "mage teleport portal rune capital stormwind ironforge darnassus orgrimmar undercity thunder bluff",
		  missing = function()
			return not MelloUI:GetModule("Route").Ports.HasMage() and "Shown once your mage has learned a Teleport." or nil
		  end,
		  desc = "A route may begin with one of your Teleports to a capital when that is quicker. Only the ones you have learned are used, and only while you carry a Rune of Teleportation." },
		-- (2.1.128; the user, 2026-12-21: "automatically injecting 'repair' into your route if it detects gear is heavily
		-- damaged", "7 is a good option too" -- the flight masters not found yet) M.Detour
		{ type = "toggle", key = "repairStop", parent = "pathfinding2", name = "Repair On The Way", new = "2.1.129",
		  search = "repair durability gear broken detour stop vendor",
		  desc = "When your gear is worn down, the way goes past the nearest repair first, if that adds little to it (more with broken gear). Once repaired, that stop is passed." },
		{ type = "slider", key = "repairBelow", parent = "repairStop", name = "When Gear Is Below", min = 0.05, max = 0.6,
		  step = 0.05, percent = true, new = "2.1.129", desc = "Repair On The Way steps in when a piece of your gear is at or below this." },
		{ type = "toggle", key = "flightStops", parent = "pathfinding2", name = "Find New Flight Masters On The Way", new = "2.1.129",
		  search = "flight master path discover new taxi detour",
		  desc = "When a flight master you have not found yet is close to your way, the way goes past it, if that adds little. Known once a flight master's map has shown which ones you have." },
		{ type = "toggle", key = "partyView", parent = "pathfinding2", name = "Show Your Party After Joining", new = "2.1.129",
		  search = "party group members find locate arrows hud where",
		  desc = "For a minute after you join a group, an arrow round your character points to each party member, with their name and how far off they are. Face them and it becomes a circle where they stand. Again any time with /route party." },
		{ type = "toggle", key = "speedReminder", parent = "pathfinding2", name = "Mount Up Reminder", new = "2.1.129",
		  search = "mount reminder travel form cheetah ghost wolf speed",
		  desc = "A quiet line in chat when you walk a long way on your route without your mount or speed form, out of a fight." },
		{ type = "slider", key = "remindEvery", parent = "speedReminder", name = "Remind At Most Every (minutes)", min = 1, max = 30, step = 1,
		  new = "2.1.129", desc = "The least time between two reminders." },
		{ type = "header", name = "Learning" },
		{ type = "toggle", key = "learn", name = "Learn Paths While Playing",
		  desc = "Remembers where you walk and fly, so routes follow real roads." },
		{ type = "toggle", key = "preload", name = "Pre-load Routing", new = "2.1.129",
		  search = "preload pre-load memory loading navigation first route faster",
		  desc = "Gets the roads ready in the background a few seconds after you log in or /reload, for 30 MB more memory up front, but 6-10 seconds faster loading on the first route you try. The memory is used even if you never set a route." },
	},
})

MelloUI.Route = M

function M.Tr(text)
	local W = MelloUI.Widgets
	return W and W.Tr and W.Tr(text) or text
end

function M.F(fmt, ...)
	-- Load the selected catalogue before formatting one of Route's text keys.
	M.Tr(fmt)
	local Lang = MelloUI.Lang
	return Lang and Lang.F and Lang.F(fmt, ...) or string.format(fmt, ...)
end

function M.Language()
	M.Tr("Route")	-- load the selected catalogue before reading its code
	local Lang = MelloUI.Lang
	return Lang and Lang.code or "enUS"
end

local function DestinationLabel(d)
	if not d then
		return nil
	end
	if d.labelKey then
		return (d.labelPrefix or "") .. M.Tr(d.labelKey)
	end
	return d.label
end

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua); Plain(v)
-- is v, or nil when v is secret -- asked first: comparing a secret, even with
-- nil, is refused on this client
local Plain = MelloUI.Safe.Value

local function VectorXY(pos)
	if type(pos) ~= "table" then
		return nil, nil
	end
	local x, y = Plain(pos.x), Plain(pos.y)
	if (x == nil or y == nil) and type(pos.GetXY) == "function" then
		local ok, gx, gy = pcall(pos.GetXY, pos)
		if ok then
			x, y = Plain(gx), Plain(gy)
		end
	end
	return x, y
end
M.VectorXY = VectorXY   -- (Guides.lua's pin check reads the map pin with it)

local WALK = 7           -- yards per second on foot; costs are seconds
local FLIGHT = 30        -- yards per second on a flight path
local BOAT_COST = 90     -- seconds for a boat or zeppelin, wait included
local CELL = 10          -- yards; one graph node per cell
local LINK = 50          -- link consecutive breadcrumbs closer than this
local NEAR = 15          -- link a new node to existing nodes this close
local OFFROAD = 250      -- how far a route may leave the graph at either end
local JUMP = 300         -- yards; from the end of a path the route may cross open ground to another path
local JUMP_COST = 1.5    -- relative to walking a road
local FAR_HUB_COST = 4   -- relative to walking: a straight leg to a dock or flight point past OFFROAD
                         -- (user, 2026-09-23: a beeline to the boat across the hills beat the road
                         -- at the old 1.3; the docks and flight points are on the roads themselves)
local STRAIGHT_COST = 2.2 -- the direct line from start to goal, so roads win unless they are a real detour
local MAP_CONTINENT = (Enum and Enum.UIMapType and Enum.UIMapType.Continent) or 2

-- Continent map sizes in yards, when C_Map.GetMapWorldSize is missing. A
-- newMap's size is taken from the map's corners first (WorldSize), this one
-- only when they cannot be read: 2521, Zephras Isle, which is its own
-- continent (ContinentOf), from the client's map tables.
local WORLD_SIZE = { [1414] = { 36799.8, 24533.2 }, [1415] = { 40741.2, 27149.7 }, [12] = { 36799.8, 24533.2 }, [13] = { 40741.2, 27149.7 },
	[2521] = { 5562.5, 3708.3, newMap = true } }

local contCache, rectCache, sizeCache = {}, {}, {}

-- The map a map's places are measured on, walking up the parents: the
-- Continent map above it. (0.14.0, the Zephras Isle fix: the isle's zone
-- map sits straight under the World map, with no Continent above it, so the
-- player had no position there and every route and service failed.) With
-- no Continent on the way, the highest map below a World or Cosmic map, or
-- below the top (parent 0), counts as its own continent; a World or Cosmic
-- map itself has none. Both answers are kept: "none" as false, until the
-- next loading screen (M.ForgetNoContinent). Also M.ContinentOf, for the
-- Services bar (one way to find a continent).
local function ContinentOf(mapID)
	if not mapID then
		return nil
	end
	local cached = contCache[mapID]
	if cached ~= nil then
		return cached or nil
	end
	local id, below, found = mapID, nil, false
	for _ = 1, 8 do
		local ok, info = pcall(C_Map.GetMapInfo, id)
		if not ok or type(info) ~= "table" then
			-- a parent the game does not describe: the map below it is the top
			found = below or false
			break
		end
		-- a secret kind or parent tells nothing: no continent now, nothing
		-- kept (asked again next time), never a zone taken for its own
		if MelloUI.Safe.IsSecret(info.mapType) or MelloUI.Safe.IsSecret(info.parentMapID) then
			return nil
		end
		local kind = Plain(info.mapType)
		if kind == MAP_CONTINENT then
			found = id
			break
		elseif type(kind) == "number" and kind < MAP_CONTINENT then
			found = below or false   -- the World (1) or Cosmic (0) map: the one below it
			break
		end
		local parent = Plain(info.parentMapID)
		if not parent or parent == 0 then
			found = id
			break
		end
		below, id = id, parent
	end
	contCache[mapID] = found
	return found or nil
end

-- one way to find a map's continent, for the other modules (Services);
-- asked as M.ContinentOf(mapID) or M:ContinentOf(mapID)
function M.ContinentOf(a, b)
	if a == M then
		a = b
	end
	return ContinentOf(Plain(a))
end

-- A loading screen: the maps without a continent are asked again (the
-- game may not have known them yet)
function M.ForgetNoContinent()
	for id, v in pairs(contCache) do
		if v == false then
			contCache[id] = nil
		end
	end
end

local function RectOn(mapID, cont)
	local key = mapID .. ":" .. cont
	local r = rectCache[key]
	if r == nil then
		local ok, minX, maxX, minY, maxY = pcall(C_Map.GetMapRectOnMap, mapID, cont)
		minX, maxX, minY, maxY = Plain(minX), Plain(maxX), Plain(minY), Plain(maxY)
		if ok and minX and maxX and minY and maxY and maxX > minX and maxY > minY then
			r = { minX, maxX, minY, maxY }
			rectCache[key] = r
		else
			r = nil   -- not cached: the client may answer later
		end
	end
	return r
end

-- a continent's size in yards that can be used: finite and at least 100
-- (NaN fails every test; a tiny one made every map place huge)
local function Sized(w, h)
	return type(w) == "number" and type(h) == "number" and w >= 100 and h >= 100 and w < math.huge and h < math.huge
end

local function WorldSize(cont)
	local s = sizeCache[cont]
	if not s then
		local w, h
		if C_Map.GetMapWorldSize then
			local ok, a, b = pcall(C_Map.GetMapWorldSize, cont)
			if ok then
				w, h = Plain(a), Plain(b)
			end
		end
		local f = WORLD_SIZE[cont]
		if not Sized(w, h) and f and not f.newMap then
			w, h = f[1], f[2]   -- the two continents, as always
		end
		if not Sized(w, h) and C_Map.GetWorldPosFromMapPos and CreateVector2D then
			-- (0.14.0, new maps such as Zephras Isle) the map's corners in the
			-- world: across the map is the world's y, down it the world's x
			local ok1, _, p1 = pcall(C_Map.GetWorldPosFromMapPos, cont, CreateVector2D(0, 0))
			local ok2, _, p2 = pcall(C_Map.GetWorldPosFromMapPos, cont, CreateVector2D(1, 1))
			local x1, y1 = VectorXY(ok1 and p1)
			local x2, y2 = VectorXY(ok2 and p2)
			if x1 and y1 and x2 and y2 then
				w, h = math.abs(y1 - y2), math.abs(x1 - x2)
			end
		end
		if not Sized(w, h) then
			w, h = f and f[1] or 40000, f and f[2] or 27000
		end
		s = { w, h }
		sizeCache[cont] = s
	end
	return s[1], s[2]
end

-- Map position (0..1) -> continent, yards east, yards south.
local function ToYards(mapID, x, y)
	local cont = ContinentOf(mapID)
	if not cont then
		return nil
	end
	local cx, cy = x, y
	if mapID ~= cont then
		local r = RectOn(mapID, cont)
		if not r then
			return nil
		end
		cx, cy = r[1] + x * (r[2] - r[1]), r[3] + y * (r[4] - r[3])
	end
	local w, h = WorldSize(cont)
	return cont, cx * w, cy * h
end

-- Continent yards -> position on a map (0..1); may lie outside 0..1.
local function OnMap(mapID, cont, yx, yy)
	if ContinentOf(mapID) ~= cont then
		return nil
	end
	local w, h = WorldSize(cont)
	local cx, cy = yx / w, yy / h
	if mapID == cont then
		return cx, cy
	end
	local r = RectOn(mapID, cont)
	if not r then
		return nil
	end
	return (cx - r[1]) / (r[2] - r[1]), (cy - r[3]) / (r[4] - r[3])
end

-- The player's place: continent, yards east, yards south (nil when unknown).
-- The game makes a new position table at every ask, and the arrow and the
-- minimap each asked every frame they drew (user, 2026-09-24: no per-frame
-- garbage). With `sameFrame`, the answer already asked this frame is given
-- again (GetTime is the frame's own time, and the player does not move
-- within a frame); the timers and the planner always ask afresh.
local PlayerYards
do
	local askedAt, askedCont, askedX, askedY, askedMap
	-- (2.1.116) asked of the one reader of your place (MelloUI.Coords.Player, Core/Coords.lua): the game's own call
	-- made a 1.8 KB table at every ask, 480 KB a second from the minimap layer's every-frame ask (measured in game)
	-- (a core without that reader -- an older MelloUI beside this Route, the suite's Route worlds: the game's own call)
	local Where = MelloUI.Coords and MelloUI.Coords.Player or function()
		local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
		mapID = ok and Plain(mapID) or nil
		local okP, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
		local mx, my = VectorXY(mapID and okP and pos or nil)
		if mx and my then
			return mapID, mx, my
		end
		return nil
	end
	-- (route-ground) and the map the game names for the player: Search.UnderMap's
	PlayerYards = function(sameFrame)
		local now = GetTime()
		if sameFrame and now == askedAt then
			return askedCont, askedX, askedY, askedMap
		end
		local cont, x, y
		local mapID, mx, my = Where()
		if mapID then
			cont, x, y = ToYards(mapID, mx, my)
		end
		askedAt, askedCont, askedX, askedY, askedMap = now, cont, x, y, cont and mapID
		return cont, x, y, askedMap
	end
end

local function Dist(ax, ay, bx, by)
	local dx, dy = ax - bx, ay - by
	return math.sqrt(dx * dx + dy * dy)
end

-- (2.1.54) the languages that read a distance in metres: their catalogue writes "%d m" for "%d yd", the yards turned
-- into metres first (Services' errand distances read it too)
M.METRIC = { frFR = true, deDE = true }

local function Yards(d)
	if M.METRIC[M.Language()] then
		local metres = d * 0.9144
		if metres >= 1000 then
			local tenths = math.floor(metres / 100 + 0.5)
			return M.F("%d,%d km", math.floor(tenths / 10), tenths % 10)
		end
		return M.F("%d yd", math.floor(metres + 0.5))
	end
	if d >= 1000 then
		return M.F("%.1f km", d / 1000)
	end
	return M.F("%d yd", d)
end

--------------------------------------------------------------------------------
-- Fonts (user, 2026-09-24: "The Tracking Notice and the Arrow Text should
-- respect the Changes in Font Changing")
--
-- The notice set its font once, by hand, from whatever face its font object
-- had at that moment, so it never followed the Fonts module; the arrow's, the
-- marker's and the minimap's texts rode on the game's font objects and so
-- all took the interface face, the distances included. Each text now names
-- its role and the game font object it starts from, and MelloUI:StyleFont
-- (Fonts.lua, the one font path for MelloUI's own strings) gives it the
-- role's face, its size slider and the Outline, on top of the text's own
-- base size and flags, and again whenever any of them changes. Off, or a
-- role on "Keep the game's", a text keeps its own face exactly as before.
-- Asked at call time (the texts are made on first use); without the Fonts
-- file a text keeps the font object it was made with.
-- A table, not more locals: this file's main chunk is near Lua's limit.
--------------------------------------------------------------------------------

local RouteFont = {}
function RouteFont.Style(fs, role, object, size, flags, outline)
	if MelloUI.StyleFont then
		MelloUI:StyleFont(fs, role, object, size, flags, outline)
	end
end

--------------------------------------------------------------------------------
-- Tracking notice
--
-- Route's lines (the place now tracked, the arrival) go to MelloUI's one
-- on-screen notice (Core/Notice.lua, MelloUI:Announce), which holds, fades,
-- colours and sounds them, keeps its place and follows the notice options
-- (On-screen Notices and the rest, beside Chat Notices). (0.16.0: Route's
-- own Route Announces and Announce Sound are gone: its lines follow
-- On-screen Notices, Send To Chat Instead and Notice Sounds.)
--------------------------------------------------------------------------------

-- kind: "track" (new destination, the default), "arrive", "learn", "fail",
-- "info", "silent" (no chime). mute: the line without its chime (0.19.4:
-- the World Marker's sound stands for a new destination's, M.TrackMute)
function M:Notify(text, kind, mute)
	MelloUI:Announce(text, kind or "track", mute)
end

-- Whether a destination set now is announced with a sound (Route on and
-- the notice's own switches, Notice Sounds among them, or, 0.19.4, the
-- World Marker's sound standing for it: M.MarkerSounds): a caller
-- that routes for the player (the Quest List's pins) plays its own click
-- sound only when not, so one sound plays, not two
function M:AnnounceSounds()
	return (M.isEnabled and ((MelloUI.AnnounceSounds and MelloUI:AnnounceSounds("track")) or (M.MarkerSounds and M.MarkerSounds()))) and true or false
end

-- Said once per map per session, instead of failing quietly (0.14.0, the
-- Zephras Isle fix: on the isle nothing was drawn and nothing was said):
-- a destination is wanted but Route cannot place `what` on `mapID` --
-- "you" (the player's own map: no position there) or "point" (the
-- destination's map). Not inside an instance, where Route has never drawn,
-- nor on a flight; a dungeon's map is not the open world either. With
-- On-screen Notices off nothing is shown (M:Notify). "you" on a map Route can
-- place in principle (it has a continent) is said only when the next plan
-- misses there too: the game may give no position, or not yet say where a
-- zone lies, for a moment. (M.placeMissed: the map the last plan missed on;
-- a plan that places the player clears it.)
M.placeMissed = nil
do
	local told = {}   -- [mapID] = true once said
	local DUNGEON = (Enum and Enum.UIMapType and Enum.UIMapType.Dungeon) or 4

	function M.CannotPlace(mapID, what)
		if what == "you" then
			local okM, mine = pcall(C_Map.GetBestMapForUnit, "player")
			mapID = okM and mine or nil
		end
		mapID = Plain(mapID)
		if type(mapID) ~= "number" or told[mapID] or not M.isEnabled then
			return
		end
		local okI, inside = pcall(IsInInstance)
		if not okI or Plain(inside) then
			return
		end
		local okT, onTaxi = pcall(UnitOnTaxi, "player")
		if okT and Plain(onTaxi) then
			return
		end
		local ok, info = pcall(C_Map.GetMapInfo, mapID)
		info = ok and type(info) == "table" and info or nil
		if what ~= "you" and info and Plain(info.mapType) == DUNGEON then
			return
		end
		if what == "you" and ContinentOf(mapID) and M.placeMissed ~= mapID then
			M.placeMissed = mapID   -- the first miss here: said if the next plan misses too
			return
		end
		told[mapID] = true
		local name = info and MelloUI.Safe.Text(info.name) or ("map " .. mapID)
		if what == "you" then
			M:Notify(M.Tr("Route can't place you on this map (%s), so there is no route from here."):format(name), "info")
		else
			M:Notify(M.Tr("Route can't place that point on its map (%s), so there is no route to it."):format(name), "info")
		end
	end
end

-- Distance to the current destination for the notices: the route's length
-- when there is one, else the straight line.
local DestinationDistance -- defined with the route state below

--------------------------------------------------------------------------------
-- The graph
--
-- live.graphs[continent][key] = a node, key = cell: { x, y, road, otherKey, cost, otherKey, cost, ... } (Links)
--------------------------------------------------------------------------------

-- (flights: the flight times learned by timing, ["<from node>><to node>"] =
-- seconds, kept with the learned paths: see "Flight-master help")
local live = { graphs = {}, pins = { entrances = {}, transports = {} }, flights = {} }
local mergedSaved = false
-- What a search can use, counted as it changes, so a search that found no
-- way is not run again until something has changed (memory audit,
-- 2026-09-24): nodes and links per continent, and the hubs (docks, flight
-- points, the flight points this character may use).
local edits = { all = 0, hubs = 0, conts = {} }
local NodeAdded   -- (cont, key, node): keeps the search's indexes up to date; set under "Search"

local function Edited(cont)
	edits.all = edits.all + 1
	edits.conts[cont] = (edits.conts[cont] or 0) + 1
end

-- The graph is built the first time a route is wanted (see "Building the
-- graph" below). Until it is, what changes it -- a breadcrumb, a flight, the
-- saved variable arriving, /route reset -- waits in `pending`, in order, and
-- is made once the roads and the baked paths are in, as it always came after
-- them: a breadcrumb on a road's cell still lands on the road.
-- (done: the build's slices so far, expected: all of them, for the loading
-- line's bar: Build.Expect)
local Build = { ready = false, pending = {}, deadline = 0, count = 0, MAX_PENDING = 5000, done = 0, expected = 0,
	kinds = {}, fns = {}, touched = {}, cells = {} }

-- A breadcrumb or a flight: may land on a road's cell, so the roads must be
-- in first
function Build.Learn(fn, ...)
	-- (2.1.102) the continent learned on (every learn's first argument): the logout works out only those again
	local cont = ...
	if cont ~= nil then
		Build.touched[cont] = true
	end
	if Build.ready then
		return fn(...)
	end
	local pending = Build.pending
	pending[#pending + 1] = { fn = fn, n = select("#", ...), ... }
	if #pending > Build.MAX_PENDING then
		-- a long walk with nothing to route to: the waiting changes would
		-- soon cost more than the graph itself
		Build.Want()
	end
end

-- (2.1.102; sh4dd0w on Discord: "Could you also try to optimize log out time?") a learn's own name, so a change still
-- waiting at logout is saved as it is (MelloUIRoutes.walked) and made at the next build: the logout no longer builds
-- the whole graph for it
function Build.Name(name, fn)
	Build.kinds[fn], Build.fns[name] = name, fn
end

-- Any other change to the graph (the saved variable, /route reset)
function Build.Queue(fn, ...)
	if Build.ready then
		return fn(...)
	end
	local pending = Build.pending
	pending[#pending + 1] = { fn = fn, n = select("#", ...), ... }
end

-- Inside the build's loops: every few nodes, the frame's share used up
-- hands over to the next frame (only the build's own coroutine yields)
function Build.Slice()
	local n = Build.count + 1
	if n < 16 then
		Build.count = n
		return
	end
	Build.count = 0
	Build.done = Build.done + 16
	if debugprofilestop() >= Build.deadline and Build.job and coroutine.running() == Build.job then
		coroutine.yield()
	end
end

-- Pins the Quest List records by hand travel with the learned paths: the
-- baker keeps both across sessions.
local function PinStore()
	live.pins = live.pins or {}
	live.pins.entrances = live.pins.entrances or {}
	live.pins.transports = live.pins.transports or {}
	live.pins.services = live.pins.services or {}
	return live.pins
end

function M:Pins()
	return PinStore()
end

local function Graph(cont)
	local g = live.graphs[cont]
	if not g then
		g = {}
		live.graphs[cont] = g
	end
	return g
end

local function KeyOf(x, y)
	return math.floor(x / CELL) .. ":" .. math.floor(y / CELL)
end

-- A node's links (route memory, 2026-10-21: docs/plans/route-memory.md; the user, 2026-10-20: "Keep accuracy" --
-- the same nodes, links and seconds, held in less). A node is held one of two ways:
--   as built   { x, y, { [other key] = seconds }, road }   (the build's merges look a link up by its key at once)
--   compact    { x, y, road, other key, seconds, other key, seconds, ... }   (one table, its array as long as it needs)
-- The build makes every node compact once its merges are done (Links.Compact), its links in the order its table as
-- built gave them; a node made later is compact from the start and a link learned later goes on its end. (1.2.3) The
-- companion's own nodes are made compact at once, their links in the companion's order (MergeRoads). A table and a hash a node was some 580 bytes, one array some 340: about a third
-- of the graph. `road`: as built a node of the companion's roads true (nil: learned); compact 1 a road's node, 0 a
-- learned one, 2 more on a side piece of the graph (Build.FindIslands: Links.IsSide).
local Links = { compact = false, scratch = {}, fill = {}, grown = {} }

-- (1.2.3) a list of at least `n` placeholders (false) for a node made with that many slots (AddNode's `slots`)
function Links.Fill(n)
	local f = Links.fill
	for i = #f + 1, n do
		f[i] = false
	end
	return f
end

function Links.IsRoad(node)
	local l = node[3]
	if type(l) == "table" then
		return node[4]
	end
	return l % 2 == 1
end

-- (compact) whether the node lies on a side piece of the graph, as the build found them (Build.FindIslands)
function Links.IsSide(node)
	local l = node[3]
	return type(l) == "number" and l >= 2
end

-- Build.islands[cont]: the side pieces' nodes, each compact one marked in itself (a set of 19,000 nodes was 1.3 MB);
-- one as built in the set itself
Links.SIDE = { __index = function(_, node)
	if node ~= nil and Links.IsSide(node) then
		return true
	end
	return nil
end }

-- the seconds of the link from `node` to the node keyed `key`, nil: none
function Links.Get(node, key)
	local l = node[3]
	if type(l) == "table" then
		return l[key]
	end
	for i = 4, #node - 1, 2 do
		if node[i] == key then
			return node[i + 1]
		end
	end
	return nil
end

-- the link to `key` at `cost` seconds; nil: the link goes (the ones after it move up, in their order)
function Links.Set(node, key, cost)
	local l = node[3]
	if type(l) == "table" then
		l[key] = cost
		return
	end
	local n = #node
	for i = 4, n - 1, 2 do
		if node[i] == key then
			if cost ~= nil then
				node[i + 1] = cost
			else
				for j = i, n - 2 do
					node[j] = node[j + 2]
				end
				node[n - 1], node[n] = nil, nil
			end
			return
		end
	end
	if cost ~= nil then
		node[n + 1], node[n + 2] = key, cost
		if not Links.compact then
			Links.grown[node] = true   -- (its array may have grown past its links: made exact by Links.Compact)
		end
	end
end

function Links.Count(node)
	local l = node[3]
	if type(l) == "table" then
		local n = 0
		for _ in pairs(l) do
			n = n + 1
		end
		return n
	end
	return (#node - 3) / 2
end

-- fn(key, seconds) for each link, in order (not on the search's paths: a closure a call)
function Links.Each(node, fn)
	local l = node[3]
	if type(l) == "table" then
		for k, cost in pairs(l) do
			fn(k, cost)
		end
		return
	end
	for i = 4, #node - 1, 2 do
		fn(node[i], node[i + 1])
	end
end

-- the links to keys `g` holds no node at
function Links.Prune(node, g)
	local l = node[3]
	if type(l) == "table" then
		for other in pairs(l) do
			if not g[other] then
				l[other] = nil
			end
		end
		return
	end
	local n, j = #node, 4
	for i = 4, n - 1, 2 do
		if g[node[i]] then
			node[j], node[j + 1] = node[i], node[i + 1]
			j = j + 2
		end
	end
	for i = n, j, -1 do
		node[i] = nil
	end
end

-- A learned change to the link between two traced road nodes, with the
-- road's own cost (false: none), so /route reset can put the roads back as
-- traced without the road data, which is let go once merged (memory audit,
-- 2026-09-24). A few entries: most learned links end on a learned node,
-- and those go with it.
local roadEdits = {}   -- [road node] = { [other key] = cost before }

local function RoadEdit(node, key)
	local e = roadEdits[node]
	if not e then
		e = {}
		roadEdits[node] = e
	end
	if e[key] == nil then
		e[key] = Links.Get(node, key) or false
	end
end

local function Link(cont, a, akey, b, bkey, cost)
	local roads = Links.IsRoad(a) and Links.IsRoad(b)
	local old = Links.Get(a, bkey)
	if old == nil or old > cost then
		if roads then
			RoadEdit(a, bkey)
		end
		Links.Set(a, bkey, cost)
	end
	old = Links.Get(b, akey)
	if old == nil or old > cost then
		if roads then
			RoadEdit(b, akey)
		end
		Links.Set(b, akey, cost)
	end
	Edited(cont)
end

-- Every node made compact once the build's merges are done: a new table, exactly as long as its links need (a table
-- constructor's last call: its array sized to fit), in the old one's place; its links in the order the old one's
-- pairs gave them. What holds a node itself follows it (roadEdits; the side pieces are found after). In the build's
-- slices; a node already compact is left as it is (1.2.3: the companion's are made so: MergeRoads), but for one a
-- merge added a link to (Links.grown), which is made again as long as its links need.
function Links.Compact()
	local list, grown = Links.scratch, Links.grown
	for _, g in pairs(live.graphs) do
		for key, node in pairs(g) do
			local l = node[3]
			local new
			if type(l) == "table" then
				local n = 0
				for k, cost in pairs(l) do
					list[n + 1], list[n + 2] = k, cost
					n = n + 2
				end
				new = { node[1], node[2], node[4] and 1 or 0, unpack(list, 1, n) }
			elseif grown[node] then
				new = { node[1], node[2], l, unpack(node, 4, #node) }
			end
			if new then
				g[key] = new   -- (an existing key: the walk goes on)
				local e = roadEdits[node]
				if e then
					roadEdits[node], roadEdits[new] = nil, e
				end
			end
			Build.Slice()
		end
	end
	Links.scratch, Links.fill, Links.grown = {}, {}, {}
	Links.compact = true
end

-- cells (0.21.3, the build's roads: MergeRoads): cells[cx][cy] = the key of
-- the graph's node in that cell, the new node put in it too -- the nodes near
-- it found there instead of by 25 keys made as strings a node, three
-- quarters of the build (the user's /reload, 2026-10-13: "Loading
-- navigation..." for 5 s and more). The same nodes and links either way.
-- (route-ground) `alone`: a node of the companion's navmesh graph, whose links are the ground's own (Tools/
-- nav_bake.py): joined to no node by distance alone -- 15 yd across a cliff or a fence is no way. Any other node is
-- joined to one within NEAR only where an edge grid (M.Ground's g.edges) shows the straight walk.
-- (route-ground) `under`: a node of an underground capital's streets (Ironforge, the Undercity), keyed apart ("u"
-- before its cell: the ground over them lies in the same cells), joined by distance only to its own kind and with no
-- walk grid asked (the grid is the ground above); M.Ground.under[cont] set
-- Build.cells[cont]: the roads' cells, kept until the build's merges are done
-- (1.2.3) `slots`: a node made compact at once with that many slots for its links, `false` each until filled
-- (MergeRoads)
local function AddNode(cont, x, y, cells, alone, under, slots)
	local g = Graph(cont)
	local key = under and "u" .. KeyOf(x, y) or KeyOf(x, y)
	local node = g[key]
	if not node then
		if slots then
			node = { x, y, 0, unpack(Links.Fill(slots), 1, slots) }   -- (its array exactly that long: Links.Compact)
		else
			node = Links.compact and { x, y, 0 } or { x, y, {} }
		end
		g[key] = node
		Edited(cont)
		NodeAdded(cont, key, node)
		local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
		local grid = M.Ground.grids[cont]
		local checked = grid and grid.edges and not under
		if under then
			M.Ground.under[cont] = true
			cells = nil   -- (the cells' index is the ground's above)
		else
			cells = cells or Build.cells[cont]
		end
		for i = -2, 2 do
			local row = cells and cells[cx + i]
			if not alone and (row or not cells) then
				for j = -2, 2 do
					local k
					if row then
						k = row[cy + j]
					elseif under then
						k = "u" .. (cx + i) .. ":" .. (cy + j)
					else
						k = (cx + i) .. ":" .. (cy + j)
					end
					local o = k and g[k]
					if o and k ~= key then
						local d = Dist(x, y, o[1], o[2])
						if d <= NEAR and not (checked and M.Ground.Clear(cont, x, y, o[1], o[2]) == false) then
							Link(cont, node, key, o, k, d / WALK)
						end
					end
				end
			end
		end
		if cells then
			local row = cells[cx]
			if not row then
				row = {}
				cells[cx] = row
			end
			row[cy] = key
		end
	end
	return key, node
end

local function CountNodes()
	local nodes, edges = 0, 0
	for _, g in pairs(live.graphs) do
		for _, node in pairs(g) do
			nodes = nodes + 1
			edges = edges + Links.Count(node)
		end
	end
	return nodes, edges / 2
end

-- The pins another table recorded (baked data or the saved variable), folded
-- into live at once: the Quest List and the services read them whether the
-- graph is built or not.
local function MergePins(other)
	if type(other) ~= "table" or type(other.pins) ~= "table" then
		return
	end
	local mine = PinStore()
	for kind, list in pairs(other.pins) do
		if (kind == "entrances" or kind == "transports" or kind == "services") and type(list) == "table" then
			for name, v in pairs(list) do
				if mine[kind][name] == nil and type(v) == "table" then
					mine[kind][name] = v
				end
			end
		end
	end
end

-- A graph's nodes by place, not in the table's order: AddNode then finds the walk grid's pieces already decoded
local function Merging(g, Slice)
	local STRIP, BAND = 2000, 60
	local strips, order = {}, {}
	for key, node in pairs(g) do
		local x, y = type(node) == "table" and node[1], type(node) == "table" and node[2]
		if type(x) == "number" and type(y) == "number" and x - x == 0 and y - y == 0 then   -- (no NaN, none endless)
			local a, b = math.floor(x / STRIP), math.floor(y / BAND)
			local strip = strips[a]
			if not strip then
				strip = { keys = {}, bands = {} }
				strips[a] = strip
				order[#order + 1] = strip
			end
			local band = strip.keys[b]
			if not band then
				band = {}
				strip.keys[b] = band
				strip.bands[#strip.bands + 1] = b
			end
			band[#band + 1] = key
		end
		Slice()
	end
	for _, strip in ipairs(order) do
		table.sort(strip.bands)
	end
	local s, b, i = 1, 1, 0
	return function()
		while order[s] do
			local strip = order[s]
			local band = strip.keys[strip.bands[b]]
			i = i + 1
			if band and band[i] then
				return band[i], g[band[i]]
			end
			b, i = b + 1, 0
			if not strip.bands[b] then
				s, b = s + 1, 1
			end
		end
	end
end

-- Fold another graph table (baked data or the saved variable) into live; its
-- pins go in through MergePins.
local function Merge(other)
	if type(other) ~= "table" or type(other.graphs) ~= "table" then
		return 0
	end
	local added = 0
	local Slice = Build.Slice
	for contKey, g in pairs(other.graphs) do
		local cont = tonumber(contKey)
		if cont and type(g) == "table" then
			local mine = Graph(cont)
			-- the baker rounds coordinates, which can move a node into the
			-- next cell: it goes under the key its coordinates give now, and
			-- the links follow (audit, 2026-09-22)
			local keyMap = {}
			local streets = M.Ground.under[cont]
			for key, node in Merging(g, Slice) do
				-- (route-ground: a node learned on an underground capital's streets kept on them)
				local under = type(key) == "string" and key:byte(1) == 117
				local k = under and "u" .. KeyOf(node[1], node[2]) or KeyOf(node[1], node[2])
				-- (2.1.128) one learned in Ironforge but keyed as the mountain's over it is left out, its links with it:
				-- they led the way through the city's walls, and the companion has the streets
				-- (and one learned where a dig lies under other ground: which floor it was on is not known, M.Ground.DIGS)
				local off = streets and not under and M.Ground.OnStreets(cont, node[1], node[2])
					or M.Ground.Dig(cont, node[1], node[2]) ~= nil
				keyMap[key] = not off and k
				if not off and not mine[k] then
					AddNode(cont, node[1], node[2], nil, nil, under)   -- links to the nodes near it
					added = added + 1
				end
				Slice()
			end
			for key, node in pairs(g) do
				Slice()
				local k = keyMap[key]
				local target = k and mine[k]
				if target then
					for linked, cost in pairs(node[3] or {}) do
						local ko = keyMap[linked]
						if ko == nil then
							ko = linked
						end
						local old = ko and Links.Get(target, ko)
						if ko and ko ~= k and type(cost) == "number" and (old == nil or old > cost) then
							local back = mine[ko]
							local roads = Links.IsRoad(target) and back and Links.IsRoad(back)
							if roads then
								RoadEdit(target, ko)
							end
							Links.Set(target, ko, cost)
							old = back and Links.Get(back, k)
							if back and (old == nil or old > cost) then
								if roads then
									RoadEdit(back, k)
								end
								Links.Set(back, k, cost)
							end
						end
					end
				end
			end
			Edited(cont)
		end
	end
	return added
end

-- Roads traced from the map art (MelloUI_Companion/RoadData.lua,
-- Tools/trace_roads.py): folded in like baked data but scaled to the
-- continent sizes this client reports, marked as traced so they are never
-- written back into the saved variable, and linked to whatever was learned
-- near them. (route memory: the build's first part, its nodes as built -- Links -- and looked up so)
local tracedNodes = 0

local function MergeRoads(data)
	if type(data) ~= "table" or type(data.graphs) ~= "table" then
		return 0
	end
	local added = 0
	local Slice = Build.Slice
	for contKey, g in pairs(data.graphs) do
		local cont = tonumber(contKey)
		if cont and type(g) == "table" then
			local w, h = WorldSize(cont)
			local size = type(data.sizes) == "table" and data.sizes[cont]
			local sx = (size and size[1] and size[1] > 0) and w / size[1] or 1
			local sy = (size and size[2] and size[2] > 0) and h / size[2] or 1
			local mine = Graph(cont)
			local keyMap = {}
			-- (route-ground: this continent's graph made from the navmesh, Tools/nav_bake.py)
			local navmesh = type(data.navmesh) == "table" and data.navmesh[cont] and true or false
			-- (the cells of the nodes already there, from their keys: AddNode's)
			local cells = {}
			for key in pairs(mine) do
				local a, b = key:match("^(.-):(.*)$")
				a, b = tonumber(a), tonumber(b)
				if a and b then
					cells[a] = cells[a] or {}
					cells[a][b] = key
				end
			end
			Build.cells[cont] = cells
			if navmesh and type(g.nodes) == "table" and type(g.links) == "table" and g.packed then
				-- (route-ground) packed (Tools/nav_bake.py): strings of fixed-width numbers in base 92 ("!" to "~"
				-- without '"' and '\'), which the client reads at once -- a node's east and south in tenths of a yard
				-- (3 + 3 characters), a link's two nodes (3 + 3) and its tenths of a second (2); each string holds
				-- whole entries. Unpacked here into the arrays below, in the build's slices.
				local function Unpack(list, width, fields)
					local out, n = {}, 0
					for _, s in ipairs(list) do
						local at = 1
						while at + width - 1 <= #s do
							for f = 1, #fields do
								local v = 0
								for k = at, at + fields[f] - 1 do
									local b = s:byte(k)
									v = v * 92 + b - 33 - (b > 34 and 1 or 0) - (b > 92 and 1 or 0)
								end
								n = n + 1
								out[n] = v
								at = at + fields[f]
							end
							Slice()
						end
					end
					return out
				end
				local nodes = Unpack(g.nodes, 6, { 3, 3 })
				local offset = tonumber(g.offset) or 0   -- (yards added to every east and south, none negative)
				for i = 1, #nodes do
					nodes[i] = nodes[i] / 10 - offset
				end
				-- (the links read straight from their strings below, not unpacked into an array first: three numbers a
				-- link, some 870,000 on the two continents -- garbage the moment the graph is built)
				g = { nodes = nodes, packedLinks = g.links, under = g.under }
			end
			if navmesh and type(g.nodes) == "table" and (type(g.links) == "table" or g.packedLinks) then
				-- (route-ground) the navmesh's graph as two arrays (Tools/nav_bake.py: { east, south, ... } and
				-- { i, j, seconds, ... }), which the client reads far quicker than a table a node: each node made here,
				-- in the build's slices; one whose cell another holds already is that one. The nodes from `under` on
				-- are an underground capital's streets (Tools/nav_graph.py's layer: AddNode's `under`)
				local nodes, links, at = g.nodes, g.links, {}
				local first = tonumber(g.under) or math.huge
				for i = 1, math.floor(#nodes / 2) do
					local k = KeyOf(nodes[i * 2 - 1] * sx, nodes[i * 2] * sy)
					at[i] = i >= first and "u" .. k or k
					Slice()
				end
				-- each link (i, j, seconds): from the arrays, or decoded from the packed strings (3 + 3 + 2 characters)
				local function Each(fn)
					if links then
						for l = 1, #links - 2, 3 do
							fn(links[l], links[l + 1], links[l + 2])
							Slice()
						end
						return
					end
					-- (1.2.3: a link's eight characters read in one call and worked out here -- the build reads every link
					-- twice now, and one call a character and a function a number was most of that time)
					local byte = string.byte
					local d0, d1, d2 = {}, {}, {}
					for c = 33, 126 do
						local v = c - 33 - (c > 34 and 1 or 0) - (c > 92 and 1 or 0)
						d0[c], d1[c], d2[c] = v, v * 92, v * 8464
					end
					for _, str in ipairs(g.packedLinks) do
						for p = 1, #str - 7, 8 do
							local c1, c2, c3, c4, c5, c6, c7, c8 = byte(str, p, p + 7)
							fn(d2[c1] + d1[c2] + d0[c3], d2[c4] + d1[c5] + d0[c6], (d1[c7] + d0[c8]) / 10)
							Slice()
						end
					end
				end
				-- (1.2.3, the build's garbage: each node was made as built -- a table and a hash of its links -- and copied
				-- compact once the merges were done, ~48 MB let go at once) Each new node is made once, compact and as
				-- long as its links need: its links counted first, it made with that many slots (AddNode's `slots`),
				-- filled in the order the links come, and the slots a link given twice left over let go. A node there
				-- before is linked as Link does. The same nodes, links and seconds; a node's links in the companion's
				-- order, where they were in its hash's.
				local count = {}   -- key -> its links counted; for a node made here, then its last slot filled
				Each(function(a, b, cost)
					local ka, kb = at[a], at[b]
					if ka and kb and ka ~= kb and type(cost) == "number" then
						count[ka] = (count[ka] or 0) + 1
						count[kb] = (count[kb] or 0) + 1
					end
				end)
				for k in pairs(count) do
					if mine[k] then
						count[k] = nil   -- (a node there before)
					end
				end
				for i = 1, math.floor(#nodes / 2) do
					local k = at[i]
					if not mine[k] then
						local _, created = AddNode(cont, nodes[i * 2 - 1] * sx, nodes[i * 2] * sy, cells, true, i >= first,
							2 * (count[k] or 0))
						created[3] = 1   -- (a road's node: Links)
						count[k] = 3
						added = added + 1
					end
					Slice()
				end
				local function Fill(node, key, other, cost)
					local top = count[key]
					if not top then
						local old = Links.Get(node, other)
						if old == nil or old > cost then
							Links.Set(node, other, cost)
						end
						return
					end
					for i = 4, top - 1, 2 do
						if node[i] == other then
							if node[i + 1] > cost then
								node[i + 1] = cost
							end
							return
						end
					end
					node[top + 1], node[top + 2] = other, cost
					count[key] = top + 2
				end
				Each(function(a, b, cost)
					local ka, kb = at[a], at[b]
					local na, nb = ka and mine[ka], kb and mine[kb]
					if na and nb and ka ~= kb and type(cost) == "number" then
						-- (its real seconds, in this client's map yards as Route prices them)
						local ax, ay, bx, by = nodes[a * 2 - 1], nodes[a * 2], nodes[b * 2 - 1], nodes[b * 2]
						local dd = Dist(ax, ay, bx, by)
						if dd >= 1 then
							cost = cost * Dist(ax * sx, ay * sy, bx * sx, by * sy) / dd
						end
						Fill(na, ka, kb, cost)
						Fill(nb, kb, ka, cost)
					end
				end)
				for k, top in pairs(count) do
					local node = mine[k]
					for i = #node, top + 1, -1 do
						node[i] = nil   -- (a slot a link given twice left over)
					end
					Slice()
				end
				g = {}   -- (nothing more below)
			end
			for key, node in pairs(g) do
				if type(node) == "table" and type(node[1]) == "number" and type(node[2]) == "number" then
					local x, y = node[1] * sx, node[2] * sy
					local k = KeyOf(x, y)
					keyMap[key] = k
					if not mine[k] then
						local _, created = AddNode(cont, x, y, cells, navmesh)
						created[4] = true
						added = added + 1
					end
				end
				Slice()
			end
			for key, node in pairs(g) do
				Slice()
				local k = keyMap[key]
				local target = k and mine[k]
				if target then
					for other, cost in pairs(node[3] or {}) do
						local ko = keyMap[other]
						if ko and mine[ko] and type(cost) == "number" and ko ~= k then
							if navmesh then
								-- (route-ground: a link's real seconds, in this client's map yards as Route prices them)
								local o = g[other]
								local dd = Dist(node[1], node[2], o[1], o[2])
								cost = dd >= 1 and cost * Dist(node[1] * sx, node[2] * sy, o[1] * sx, o[2] * sy) / dd or cost
							else
								cost = M.Ground.Reprice(cost, node, g[other], sx, sy)
							end
							if target[3][ko] == nil or target[3][ko] > cost then
								target[3][ko] = cost
								mine[ko][3][k] = cost
							end
						end
					end
				end
			end
			Edited(cont)
		end
	end
	tracedNodes = tracedNodes + added
	return added
end

-- The ground (0.17.0; the user, 2026-10-01, in Northshire: the dots led
-- over a ridge no one can climb; docs/plans/route-terrain.md, option A). The
-- companion's walk grid -- the walkable ground measured offline from the
-- client's own terrain (Tools/trace_terrain.py, Tools/ground_graph.py; its
-- ground links are in the graph beside the roads, priced over them) -- says
-- whether a straight leg stays on walkable ground: the start's and the
-- goal's legs to the graph, the direct line and the jumps between paths
-- take only those. A continent with no grid (an instance, a map not
-- measured) answers nil: as before, and a straight line there is a guess.
--   M.Ground.Set(data)     the companion's walk grids (data.walk, scaled
--                          by data.sizes as the roads), at the build
--   M.Ground.Has(cont)     a grid for that continent
--   M.Ground.Clear(cont, x0, y0, x1, y1) -> true (no wall on the segment),
--                          false (a wall), nil (no grid there)
-- A row is decoded the first time a leg crosses it (its runs kept).
-- (0.17.1, the walking freezes: docs/plans/hotfix-0.17.1-route-freeze.md)
-- The line is sampled once a cell, not twice, and the decoded rows are kept
-- ROWS at most per grid, the oldest let go first: they grew as you walked
-- (60 MB against 48). Clear itself makes nothing.
-- (0.25.0, the navigation smoothed; the user, 2026-10-20: "does not take shortcuts into consideration even tho we
-- have the data for walkable terrain") Off the roads you walk as fast as on them: ground the grid shows walkable is
-- priced PACE times walking (a hair over a road's 1, so a road wins a like way), a swum stretch SWIM times. The
-- companion bakes its ground links at BAKED times a road (Tools/ground_graph.py's GROUND_COST): they lost every way
-- across open ground to the road round it, and are priced again as they are merged (M.Ground.Reprice).
--   M.Ground.Walk(cont, x0, y0, x1, y1) -> nil (no grid), false (a wall or no ground), else the share swum
--   M.Ground.Price(d, swum)               seconds for d yards over walkable ground, `swum` of it swum
M.Ground = { grids = {}, ROWS = 256, PACE = 1.05, SWIM = 2.5, BAKED = 1.25, SWIM_REAL = 7 / 4.7,
	under = {},    -- (route-ground) under[cont]: its graph keeps an underground capital's streets apart (AddNode)
	unders = {} }  -- (route-ground) unders[cont]: those streets' own grids ({ grid, ... }: M.Ground.ClearUnder)

function M.Ground.Set(data)
	local walk = type(data) == "table" and data.walk
	if type(walk) ~= "table" then
		return
	end
	local function Grid(cont, g)
		local w, h = WorldSize(cont)
		local size = type(data.sizes) == "table" and data.sizes[cont]
		g.sx = (w and size and size[1] and size[1] > 0) and w / size[1] or 1
		g.sy = (h and size and size[2] and size[2] > 0) and h / size[2] or 1
		if g.edges then
			g.pieces, g.pieceKeys, g.pieceAt = {}, {}, 0   -- the pieces of rows spelled out, and which, in their order
		else
			g.decoded, g.kept, g.keptAt = {}, {}, 0   -- the rows decoded, and which, in the order they came
		end
		return g
	end
	for contKey, g in pairs(walk) do
		local cont = tonumber(contKey)
		if cont and type(g) == "table" and type(g.rows) == "table" and type(g.cell) == "number" then
			M.Ground.grids[cont] = Grid(cont, g)
			if g.edges then
				-- (route-ground) the navmesh's grid knows real water (swum where at least 1.5 yd deep): a swum yard
				-- costs what it does, the running speed over the swimming one (7 / 4.7), as its graph's links are priced
				M.Ground.SWIM = M.Ground.SWIM_REAL
			end
		end
	end
	-- (route-ground) the underground capitals' streets as grids of their own (Tools/nav_grid.py --under): the grid
	-- above is the ground over them
	local under = type(data) == "table" and data.walk_under
	for contKey, list in pairs(type(under) == "table" and under or {}) do
		local cont = tonumber(contKey)
		if cont and type(list) == "table" then
			local mine = {}
			for _, g in ipairs(list) do
				if type(g) == "table" and type(g.rows) == "table" and type(g.cell) == "number" then
					mine[#mine + 1] = Grid(cont, g)
				end
			end
			M.Ground.unders[cont] = mine
		end
	end
end

-- (route-ground) the grid of an underground capital's streets that (x, y) is in, or nil
function M.Ground.UnderGrid(cont, x, y)
	local list = M.Ground.unders[cont]
	for i = 1, list and #list or 0 do
		local g = list[i]
		local e, s = x / g.sx - g.e0, y / g.sy - g.s0
		if e >= 0 and s >= 0 and e < g.w * g.cell and s < g.h * g.cell then
			return g
		end
	end
	return nil
end

-- (2.1.128) Ironforge's rect in the companion's yards (east from, to; south from, to), the one capital nobody walks
-- over: a place in it with a floor of its streets is on them, whatever map names it (the zone's, the continent's, none)
-- or its key says. The Undercity has the Ruins of Lordaeron over it, so there the map decides.
M.Ground.SEALED = { [1415] = { 16713.6, 17504.2, 12035.8, 12563.4 } }

-- (2.1.128) Two floors in one place: Uldaman's dig runs 150 yd under Stonesplinter Valley's trogg cave. A learned point
-- has no height, so paths learned in both joined into a way from the valley to the Maker's Terrace, and the way to
-- Uldaman's door went by the cave over it. In `rect` (yards east from, to; south from, to) nothing is learned, and the
-- dig's own ways (`ways`: east, south, ... in the companion's yards) are a floor apart, as a capital's streets are.
-- `map`: the zone the game names down there, any other zone's being the floor above; `door`: a place always on it.
-- `mouth`: from the dig's first point out to the ground, over open floor. `over`: the cave's ways, on the graph's own
-- floor; an end in the cave is led by them alone (the walk grid there is the mountain over both)
M.Ground.DIGS = { [1415] = {
	rect = { 18870, 19115, 13490, 13765 }, map = 1418, door = { 18954.6, 13532.9 },
	mouth = { 19101, 13545, 19115, 13552, 19127, 13552, 19131, 13548, 19144, 13535, 19156, 13541, 19173, 13560,
		19202, 13560, 19210, 13569, 19216.5, 13567.4 },
	ways = {
		-- the gallery, the ramp, the rooms round to the door
		{ 19101, 13545, 19085, 13535, 19077, 13535, 19056, 13556, 19056, 13565, 19060, 13569, 19073, 13565, 19081, 13556,
			19077, 13552, 19052, 13552.5, 19027, 13553, 19013, 13544, 18997, 13551, 18987, 13564, 18990, 13573,
			18996, 13580, 18999, 13597, 18997, 13606, 18995, 13614, 18986, 13620, 18978, 13607, 18970, 13600,
			18966, 13592, 18961, 13585, 18959, 13574, 18963, 13560, 18957, 13550, 18957, 13534 },
		-- east to Magregan Deepshadow
		{ 18996, 13580, 19003, 13586, 19013, 13589, 19021, 13593, 19023, 13601, 19025, 13610, 19038, 13612, 19045, 13618,
			19045, 13633, 19043, 13643, 19042, 13652, 19044, 13669, 19058, 13678 },
		{ 19045, 13618, 19056, 13623, 19072, 13617, 19087, 13609, 19100, 13613 },
		-- south to Digmaster Shovelphlange
		{ 19025, 13610, 19021, 13622, 19019, 13634, 19021, 13643, 19003, 13655, 18978, 13665, 18960, 13685, 18960, 13695,
			18970, 13711, 18973, 13720, 18974, 13738, 18945, 13737 },
		-- west, the troggs' hall
		{ 18961, 13585, 18956, 13595, 18949, 13597, 18932, 13599, 18918, 13608, 18905, 13596, 18890, 13620, 18905, 13634,
			18922, 13638, 18938, 13645 },
	},
	over = {
		-- in from the valley, west and down to the trunk the road data has (18950, 13568 and on)
		{ 18987.5, 13415, 18979, 13431, 18975, 13455, 18977, 13472, 18985, 13493, 18970, 13502, 18947, 13517, 18937, 13519,
			18935, 13528, 18938, 13538, 18945, 13550, 18950.4, 13567.8, 18960.4, 13610.4 },
		{ 18950.4, 13567.8, 18925, 13592, 18902.1, 13610.4, 18904, 13633, 18939, 13639, 18947, 13636, 18951, 13622 },
		{ 18985, 13493, 19000, 13504, 19011, 13512, 19018, 13522, 19026, 13539, 19032, 13543, 19041, 13558, 19047, 13565 },
		-- the gallery to the western cave
		{ 19000, 13504, 18990, 13513, 18987, 13527, 18998, 13541, 18988, 13552, 18978, 13562, 18957, 13559, 18936, 13561,
			18914, 13571, 18904, 13571, 18886, 13561, 18875, 13547, 18867, 13531, 18858, 13524, 18844, 13515, 18841.8, 13494.1 },
		-- the southern halls
		{ 18960.4, 13610.4, 18977, 13601, 18996, 13579, 19015, 13595, 19029, 13611, 18994, 13628, 18983, 13648, 18989, 13656,
			19023, 13654, 19022, 13669, 19008, 13681, 18991, 13686, 18972, 13685, 18950, 13694, 18926, 13681 },
	},
} }

-- the dig (x, y) is in or over, or nil
function M.Ground.Dig(cont, x, y)
	local dig, grid = M.Ground.DIGS[cont], M.Ground.grids[cont]
	if not (dig and grid) then
		return nil
	end
	local e, s, rect = x / grid.sx, y / grid.sy, dig.rect
	if e >= rect[1] and e <= rect[2] and s >= rect[3] and s <= rect[4] then
		return dig
	end
	return nil
end

-- the dig's ways put into the graph (the build, once the roads are in): roads, never saved with the learned paths
function M.Ground.LayDig(cont)
	local dig, grid = M.Ground.DIGS[cont], M.Ground.grids[cont]
	if not (dig and grid) then
		return
	end
	dig.keys = {}
	local function Way(list, mouth, over)
		local pkey, pnode
		for i = 1, #list, 2 do
			local x, y = list[i] * grid.sx, list[i + 1] * grid.sy
			local under = not over and (not mouth or i == 1)
			local own = live.graphs[cont] and live.graphs[cont][under and "u" .. KeyOf(x, y) or KeyOf(x, y)]
			local key, node = AddNode(cont, x, y, nil, under or over, under)
			dig.keys[key] = not mouth or nil
			if not own then
				if type(node[3]) == "table" then
					node[4] = true
				else
					node[3] = 1
				end
			end
			if pnode and key ~= pkey then
				Link(cont, pnode, pkey, node, key, Dist(pnode[1], pnode[2], node[1], node[2]) / WALK)
			end
			pkey, pnode = key, node
		end
	end
	for _, list in ipairs(dig.ways) do
		Way(list)
	end
	for _, list in ipairs(dig.over) do
		Way(list, nil, true)
	end
	Way(dig.mouth, true)
end

-- whether (x, y) is on such a capital's streets; `near`: a floor in a cell beside it counts too (an NPC at a wall)
function M.Ground.OnStreets(cont, x, y, near)
	local dig = near and M.Ground.Dig(cont, x, y)
	if dig then
		local grid = M.Ground.grids[cont]
		return Dist(x / grid.sx, y / grid.sy, dig.door[1], dig.door[2]) <= 10
	end
	local rect = M.Ground.SEALED[cont]
	local g = rect and M.Ground.UnderGrid(cont, x, y)
	if not g then
		return false
	end
	local e, s = x / g.sx, y / g.sy
	if e < rect[1] or e > rect[2] or s < rect[3] or s > rect[4] then
		return false
	end
	local q, r = math.floor((e - g.e0) / g.cell), math.floor((s - g.s0) / g.cell)
	local reach = near and 1 or 0
	for i = -reach, reach do
		for j = -reach, reach do
			local letter = M.Ground.At(g, r + i, q + j)
			if letter and M.Ground.OPEN[letter] then
				return true
			end
		end
	end
	return false
end

-- (route-ground) whether a straight walk from (x0, y0) to (x1, y1) holds on an underground capital's streets: as
-- M.Ground.Clear, over the grid of the streets the start is in (nil: none there)
function M.Ground.ClearUnder(cont, x0, y0, x1, y1)
	local g = M.Ground.UnderGrid(cont, x0, y0)
	if not g then
		return nil
	end
	return M.Ground.Line(g, x0 / g.sx, y0 / g.sy, x1 / g.sx, y1 / g.sy) ~= false
end

function M.Ground.Has(cont)
	return M.Ground.grids[cont] ~= nil
end

-- a row's runs: { last column of run 1, its letter, last column of run 2, ... } (an edge grid's cells are read by
-- pieces instead: M.Ground.Byte)
function M.Ground.Row(g, r)
	local runs = g.decoded[r]
	if runs then
		return runs
	end
	local text = g.rows[r + 1]
	runs = {}
	if type(text) == "string" then
		local col = 0
		for letter, count in text:gmatch("(%a)(%d*)") do
			col = col + (tonumber(count) or 1)
			runs[#runs + 1] = col - 1
			runs[#runs + 1] = letter
		end
	end
	-- (the oldest row let go once ROWS are kept: a ring of their numbers)
	local slot = g.keptAt % M.Ground.ROWS + 1
	local old = g.kept[slot]
	if old then
		g.decoded[old] = nil
	end
	g.kept[slot], g.keptAt = r, slot
	g.decoded[r] = runs
	return runs
end

-- the letter of a cell (w walk, s swim, x wall, n none), nil off the grid
function M.Ground.At(g, r, q)
	if r < 0 or q < 0 or r >= g.h or q >= g.w then
		return nil
	end
	if g.edges then
		local b = M.Ground.Byte(g, r, q)
		return b and M.Ground.LETTER[b]
	end
	local runs = M.Ground.Row(g, r)
	local lo, hi = 1, #runs / 2
	if hi < 1 then
		return nil
	end
	while lo < hi do
		local mid = math.floor((lo + hi) / 2)
		if runs[mid * 2 - 1] < q then
			lo = mid + 1
		else
			hi = mid
		end
	end
	return runs[lo * 2]
end

-- (route-ground, after 1.0.0: docs/plans/route-ground.md) The companion's walk grid made from wowsim's navmesh of the
-- client's own ground (Tools/nav_bake.py: g.edges): 4.17 yd cells, each with its kind and the sides the character
-- walks across -- "A".."P" walkable ground and "Q".."f" water (swum), each plus its open sides (1 east, 2 south,
-- 4 south-east, 8 south-west); "z" no floor. A cliff, a fence or a wall between two walkable cells is a shut side,
-- which the terrain's grid (a cell's letter alone) never saw. A line is followed cell to cell (M.Ground.Line), each
-- side it crosses asked. OPEN[letter] = the sides' number (nil: no floor), SWUM[letter] = true for water.
-- OPENB, SWUMB the same by the letter's byte (M.Ground.Byte), LETTER[byte] the letter.
do
	local open, swum, openB, swumB, letter = {}, {}, {}, {}, {}
	local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdef"
	for i = 1, 32 do
		local c = letters:sub(i, i)
		open[c] = (i - 1) % 16
		swum[c] = i > 16
		openB[c:byte()], swumB[c:byte()] = open[c], swum[c]
	end
	for b = 33, 126 do
		letter[b] = string.char(b)
	end
	M.Ground.OPEN, M.Ground.SWUM, M.Ground.OPENB, M.Ground.SWUMB, M.Ground.LETTER = open, swum, openB, swumB, letter
end

-- (1.2.3; the route garbage, 2026-10-23: decoding whole rows was 56 % of what a search allocated -- each row 3-6 KB
-- spelled out, and as much again in its pieces, for the cell or two a leg reads of it) An edge grid's cells are read
-- SEG at a time: the piece of a row holding the cell, spelled out a letter a cell straight from the row's runs (no
-- pieces in between), PIECES of them kept a grid, the oldest let go first. A cell is one byte read, where the search
-- over the 4-yard cells asks millions (2.7 M on the bench's 60 slowest routes: most of their time).
do
	local SEG, PIECES = 512, 2048   -- (the bench: 0.95 x 1.2.2's CPU, the cache 2.3 MB against 4.6; 128 / 4096 was 1.08 x)
	local buf = {}   -- (one scratch list of bytes for every piece)
	M.Ground.SEG, M.Ground.PIECES = SEG, PIECES

	-- the piece of row r from column c0 (a multiple of SEG): its string, kept
	-- (2.1.119; a player's hitches) where each piece's run begins in its row's text, kept as the row is read
	-- (g.resume[r][c0 / SEG] = the run's place * 65536 + its column): a piece at a row's far end was read from the
	-- row's first run every time, 7-11 ms for one cell on the route bench
	function M.Ground.Piece(g, r, c0)
		local text = g.rows[r + 1]
		local n, c1 = 0, c0 + SEG
		if type(text) == "string" then
			local resume = g.resume
			if not resume then
				resume = {}
				g.resume = resume
			end
			local res = resume[r]
			if not res then
				res = {}
				resume[r] = res
			end
			local byte, at, len, col = string.byte, 1, #text, 0
			local from = res[c0 / SEG]
			if from then
				at, col = math.floor(from / 65536), from % 65536
			end
			local nextB = col - col % SEG + (col % SEG == 0 and 0 or SEG)   -- (the next piece's first column)
			local skipped = 0
			while at <= len and col < c1 do
				local runAt = at
				local b = byte(text, at)   -- a run: its letter, then its length (none: 1)
				at = at + 1
				local count, d, digits = 0, byte(text, at), false
				while d and d >= 48 and d <= 57 do
					count, digits = count * 10 + d - 48, true
					at = at + 1
					d = byte(text, at)
				end
				local stop = col + (digits and count or 1)
				-- (2.1.119) a search's frame handed back now and then while the row is only read up to the piece: no
				-- byte of it written yet (buf), and the places kept so far stay right
				if stop <= c0 then
					skipped = skipped + 1
					if skipped % 256 == 0 then
						M.Ground.Yield()
					end
				end
				while nextB < stop do
					if not res[nextB / SEG] then
						res[nextB / SEG] = runAt * 65536 + col
					end
					nextB = nextB + SEG
				end
				if stop > c0 then
					for _ = col > c0 and col or c0, (stop < c1 and stop or c1) - 1 do
						n = n + 1
						buf[n] = b
					end
				end
				col = stop
			end
		end
		local piece = string.char(unpack(buf, 1, n))
		local key = r * 65536 + c0
		local slot = g.pieceAt % PIECES + 1
		local old = g.pieceKeys[slot]
		if old then
			g.pieces[old] = nil
		end
		g.pieceKeys[slot], g.pieceAt = key, slot
		g.pieces[key] = piece
		return piece
	end

	-- an edge grid's cell as its letter's byte (nil off the grid)
	function M.Ground.Byte(g, r, q)
		if r < 0 or q < 0 or r >= g.h or q >= g.w then
			return nil
		end
		local o = q % SEG
		local c0 = q - o
		local piece = g.pieces[r * 65536 + c0] or M.Ground.Piece(g, r, c0)
		return piece:byte(o + 1)
	end
end

-- whether side `bit` (1 east, 2 south, 4 south-east, 8 south-west) of the cell with this letter is open
function M.Ground.Side(letter, bit)
	local v = M.Ground.OPEN[letter]
	return v ~= nil and math.floor(v / bit) % 2 == 1
end

-- A line over an edge grid (g.edges), in the grid's own yards: false where it crosses a shut side or leaves the
-- grid, else the cells it passes and how many of them are water. The start's and the end's own cells may have no
-- floor (someone stands there: a tree's foot, a doorway, a quest's spot in a rock): a side out of or into one is not
-- asked.
-- (2.1.119) M.Ground.Yield: a search's frame handed back (Search.Yield, set with it: nothing outside a search)
M.Ground.Yield = function() end
function M.Ground.Line(g, x0, y0, x1, y1)
	local G = M.Ground
	local cell, e0, s0 = g.cell, g.e0, g.s0
	local ac, ar = (x0 - e0) / cell, (y0 - s0) / cell
	local bc, br = (x1 - e0) / cell, (y1 - s0) / cell
	local q, r = math.floor(ac), math.floor(ar)
	local qt, rt = math.floor(bc), math.floor(br)
	local dq, dr = bc - ac, br - ar
	local sq, sr = dq > 0 and 1 or -1, dr > 0 and 1 or -1
	local tdq = dq ~= 0 and math.abs(1 / dq) or math.huge
	local tdr = dr ~= 0 and math.abs(1 / dr) or math.huge
	local tmq = dq ~= 0 and (dq > 0 and (q + 1 - ac) or (ac - q)) * tdq or math.huge
	local tmr = dr ~= 0 and (dr > 0 and (r + 1 - ar) or (ar - r)) * tdr or math.huge
	local here = G.Byte(g, r, q)
	if here == nil then
		return false
	end
	local open, swumOf = G.OPENB, G.SWUMB
	local startOpen = open[here] ~= nil
	local cells, swum = 1, swumOf[here] and 1 or 0
	local steps = math.abs(qt - q) + math.abs(rt - r)
	for k = 1, steps do
		local nq, nr, bit, owner
		local there
		if tmq < tmr then
			nq, nr, bit = q + sq, r, 1
			tmq = tmq + tdq
		else
			nq, nr, bit = q, r + sr, 2
			tmr = tmr + tdr
		end
		if bit == 2 then
			G.Yield()   -- (2.1.119: each new row's first look can read its text: a search's frame handed back)
		end
		there = G.Byte(g, nr, nq)
		if there == nil then
			return false
		end
		-- (the side belongs to the west or north cell of the two)
		owner = ((bit == 1 and sq > 0) or (bit == 2 and sr > 0)) and here or there
		local free = (k == 1 and not startOpen) or (k == steps and open[there] == nil)
		if not free then
			local v = open[owner]
			if v == nil or math.floor(v / bit) % 2 ~= 1 then
				return false
			end
		end
		cells = cells + 1
		if swumOf[there] then
			swum = swum + 1
		end
		q, r, here = nq, nr, there
	end
	return cells, swum
end

function M.Ground.Clear(cont, x0, y0, x1, y1)
	local g = M.Ground.grids[cont]
	if not g then
		return nil
	end
	if g.edges then
		return M.Ground.Line(g, x0 / g.sx, y0 / g.sy, x1 / g.sx, y1 / g.sy) ~= false
	end
	x0, y0, x1, y1 = x0 / g.sx, y0 / g.sy, x1 / g.sx, y1 / g.sy
	local cell, e0, s0 = g.cell, g.e0, g.s0
	local steps = math.max(1, math.ceil(Dist(x0, y0, x1, y1) / cell))
	-- (0.17.1) the cells of the two ends are not asked: someone stands there
	-- (the player, a quest's place, a node), and a wall cell under one -- the
	-- edge of a slope, a house -- cut every leg from it, so the search went
	-- the long way round the continent and over the sea (a fifth of the ends
	-- the hotfix's timing pairs picked)
	local qa, ra = math.floor((x0 - e0) / cell), math.floor((y0 - s0) / cell)
	local qb, rb = math.floor((x1 - e0) / cell), math.floor((y1 - s0) / cell)
	for i = 0, steps do
		local t = i / steps
		local q = math.floor((x0 + (x1 - x0) * t - e0) / cell)
		local r = math.floor((y0 + (y1 - y0) * t - s0) / cell)
		if not ((q == qa and r == ra) or (q == qb and r == rb)) and M.Ground.At(g, r, q) == "x" then
			return false
		end
	end
	return true
end

function M.Ground.Walk(cont, x0, y0, x1, y1)
	local g = M.Ground.grids[cont]
	if not g then
		return nil
	end
	if g.edges then
		local cells, swum = M.Ground.Line(g, x0 / g.sx, y0 / g.sy, x1 / g.sx, y1 / g.sy)
		if not cells then
			return false
		end
		return swum / cells
	end
	x0, y0, x1, y1 = x0 / g.sx, y0 / g.sy, x1 / g.sx, y1 / g.sy
	local cell, e0, s0 = g.cell, g.e0, g.s0
	local steps = math.max(1, math.ceil(Dist(x0, y0, x1, y1) / cell))
	local qa, ra = math.floor((x0 - e0) / cell), math.floor((y0 - s0) / cell)
	local qb, rb = math.floor((x1 - e0) / cell), math.floor((y1 - s0) / cell)
	local asked, swum = 0, 0
	for i = 0, steps do
		local t = i / steps
		local q = math.floor((x0 + (x1 - x0) * t - e0) / cell)
		local r = math.floor((y0 + (y1 - y0) * t - s0) / cell)
		if not ((q == qa and r == ra) or (q == qb and r == rb)) then
			local at = M.Ground.At(g, r, q)
			if at == "x" or at == "n" then   -- (no ground: off the shore's map, as the grid's search has it)
				return false
			end
			asked = asked + 1
			if at == "s" then
				swum = swum + 1
			end
		end
	end
	return asked > 0 and swum / asked or 0
end

function M.Ground.Price(d, swum)
	local G = M.Ground
	return d / WALK * (G.PACE * (1 - swum) + G.SWIM * (G.swimK or 1) * swum)   -- (swimK: Search.Scale)
end

-- A companion link's price as merged (MergeRoads): `a`, `b` its two nodes in the companion's yards, `sx`, `sy` the
-- continent's scale to this client's (a road priced in the companion's yards was a seventh cheaper than the same
-- yards learned by walking). A link priced as the ground's walk is priced at PACE; a road, a bridge between two roads
-- and a ground link partly swum keep their price, in this client's yards. (The link's own two points measured, not the
-- nodes it joins: a cell keeps the first node merged into it, which can lie yards from this link's end.)
function M.Ground.Reprice(cost, a, b, sx, sy)
	if type(a) ~= "table" or type(b) ~= "table" or type(a[1]) ~= "number" or type(b[1]) ~= "number" then
		return cost
	end
	local dd = Dist(a[1], a[2], b[1], b[2])
	if dd < 1 then
		return cost
	end
	local d = Dist(a[1] * sx, a[2] * sy, b[1] * sx, b[2] * sy)
	local ratio = cost / (dd / WALK)
	local baked = M.Ground.BAKED
	if ratio >= baked - 0.03 and ratio <= baked + 0.05 then   -- (BAKED rounded to 0.1 s: a hair off on short links)
		return M.Ground.Price(d, 0)
	end
	return cost * d / dd
end

--------------------------------------------------------------------------------
-- (2.1.119, Pathfinding 2.0 Beta; the user, 2026-12-09: "Is there anything we can do to optimize the graph as it
-- grows?") Thinning the learned paths as they are saved (LearnedOnly), where the baked ground is known (M.Ground.Has): one node is learned
-- for every 10-yard cell walked, and nothing ever went. Measured on a player's saved paths: half of them within 15
-- yards of a baked node, a third the middle of a straight run.
--   a node within NEAR_ROAD yards of a baked one is dropped when the baked graph carries each of its links: the
--   link's other end is at the same baked node, or the two baked nodes are linked at no more than COVER times the
--   link's price (seen on the bench: in a capital's streets and through doors the bake has no link, and dropping
--   those learned ones made a route a tenth dearer);
--   the middle of a straight run (two links, BEND yards or less off the line between its neighbours, far from any
--   baked node) is dropped, its neighbours linked at the two links' price, up to RUN yards apart.
-- Underground nodes ("u" keys) are kept as they are.
--------------------------------------------------------------------------------
M.Thin = { VERSION = 1, NEAR_ROAD = 10, COVER = 1.25, BEND = 1.5, RUN = 50, CLEAR = 20 }

-- the nearest baked node within r yards: its key and the node, or nil
function M.Thin.RoadNear(g, x, y, r)
	local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
	local span = math.ceil(r / CELL)
	local bestKey, best, bestD = nil, nil, r
	for i = -span, span do
		for j = -span, span do
			local k = (cx + i) .. ":" .. (cy + j)
			local n = g[k]
			if n and Links.IsRoad(n) then
				local d = Dist(n[1], n[2], x, y)
				if d <= bestD then
					bestKey, best, bestD = k, n, d
				end
			end
		end
	end
	return bestKey, best
end

function M.Thin.Graph(og, g, cont)
	local T = M.Thin
	if not M.Ground.Has(cont) then
		return og
	end
	local keys = {}
	for key in pairs(og) do
		if key:sub(1, 1) ~= "u" then
			keys[#keys + 1] = key
		end
	end
	table.sort(keys)   -- (the same order every time: the same paths kept)
	local function Drop(key)
		local node = og[key]
		og[key] = nil
		for other in pairs(node[3]) do
			local o = og[other]
			if o then
				o[3][key] = nil
			end
		end
	end
	-- beside the baked ground, where the baked graph carries every link
	for _, key in ipairs(keys) do
		local node = og[key]
		local r = nil
		if node then
			_, r = T.RoadNear(g, node[1], node[2], T.NEAR_ROAD)
		end
		if r then
			local carried = true
			for other, cost in pairs(node[3]) do
				local o = og[other] or g[other]
				local ok_, ro = nil, nil
				if o then
					ok_, ro = T.RoadNear(g, o[1], o[2], T.NEAR_ROAD)
				end
				if not ro then
					carried = false
				elseif ro ~= r then
					local c = Links.Get(r, ok_)
					if not c or c > cost * T.COVER + 0.5 then
						carried = false
					end
				end
				if not carried then
					break
				end
			end
			if carried then
				Drop(key)
			end
		end
	end
	-- the straight runs
	for _, key in ipairs(keys) do
		local node = og[key]
		if node then
			local a, ca, b, cb, n = nil, nil, nil, nil, 0
			for other, cost in pairs(node[3]) do
				n = n + 1
				if n == 1 then a, ca = other, cost else b, cb = other, cost end
			end
			local A, B = n == 2 and og[a], n == 2 and og[b]
			if A and B and Dist(A[1], A[2], B[1], B[2]) <= T.RUN
				and not T.RoadNear(g, node[1], node[2], T.CLEAR) then
				-- the node's distance off the line A-B
				local dx, dy = B[1] - A[1], B[2] - A[2]
				local len2 = dx * dx + dy * dy
				local t = len2 > 0 and math.max(0, math.min(1, ((node[1] - A[1]) * dx + (node[2] - A[2]) * dy) / len2)) or 0
				if Dist(node[1], node[2], A[1] + t * dx, A[2] + t * dy) <= T.BEND then
					local c = ca + cb
					if not A[3][b] or A[3][b] > c then
						A[3][b] = c
					end
					if not B[3][a] or B[3][a] > c then
						B[3][a] = c
					end
					Drop(key)
				end
			end
		end
	end
	return og
end

-- (2.1.119, Pathfinding 2.0 Beta) Not learned at all: a step where the baked ground is known, no node in its cell yet, beside a baked
-- node whose own links carry the step from the last one (the same baked node, or two linked at no more than COVER
-- times the step's walk) -- what thinning would drop at the save. The last crumb's place is its cell's middle (the
-- recorder keeps only its key; it may not have become a node). Its first step off the baked ground links to it as
-- every new node does (AddNode's NEAR).
function M.Thin.Skip(cont, x, y, lastKey, d)
	local T = M.Thin
	local g = live.graphs[cont]
	if not (M.db and M.db.pathfinding2 and g and M.Ground.Has(cont)) or g[KeyOf(x, y)] then
		return false
	end
	local _, r = T.RoadNear(g, x, y, T.NEAR_ROAD)
	if not r then
		return false
	end
	if not (lastKey and d) then
		return true
	end
	local cx, cy = lastKey:match("^(-?%d+):(-?%d+)$")
	if not cx then
		return false
	end
	local pk, p = T.RoadNear(g, (tonumber(cx) + 0.5) * CELL, (tonumber(cy) + 0.5) * CELL, T.NEAR_ROAD + CELL)
	if not p then
		return false
	end
	if p == r then
		return true
	end
	local c = Links.Get(r, pk)
	return c ~= nil and c <= d / WALK * T.COVER + 0.5
end

-- The learned part of the graph: what the saved variable and the baker keep
-- (the flight times learned by timing with it).
-- (2.1.102; sh4dd0w on Discord: "Could you also try to optimize log out time?") `only`: the continents learned on
-- this session (Build.touched), worked out again; every other one's saved paths (`kept`) go back as they came -- what
-- working it out again would give, the 0.19.8 shortcut's per continent; one with none saved has nothing of the player's
-- (the baked paths come again with every build). `only` nil: every continent worked out (a reset this session)
-- (2.1.119; the user, 2026-12-09: "Is there anything we can do to optimize the graph as it grows?") Thinned as it
-- is saved (M.Thin), with Pathfinding 2.0 Beta on: every continent once (a save before Thin.VERSION), then those
-- learned on
local function LearnedOnly(kept, only)
	local thin = M.db and M.db.pathfinding2 and true or false
	local out = { graphs = {}, pins = live.pins, flights = live.flights,
		thinned = thin and M.Thin.VERSION or (type(kept) == "table" and kept.thinned or nil) }
	local was = type(kept) == "table" and type(kept.graphs) == "table" and kept.graphs or {}
	if thin and type(kept) == "table" and kept.thinned ~= M.Thin.VERSION and only then
		-- (every continent with paths saved, once: one with none has nothing of the player's)
		only = setmetatable({}, { __index = only })
		for cont in pairs(was) do
			only[tonumber(cont) or cont] = true
		end
	end
	for cont, g in pairs(live.graphs) do
		if only and not only[cont] then
			out.graphs[cont] = was[cont] or was[tostring(cont)]
		else
			local og = {}
			for key, node in pairs(g) do
				if not Links.IsRoad(node) then
					local links = {}
					Links.Each(node, function(other, cost)
						local o = g[other]
						if o and not Links.IsRoad(o) then
							links[other] = cost
						end
					end)
					og[key] = { node[1], node[2], links }
				end
			end
			out.graphs[cont] = thin and M.Thin.Graph(og, g, cont) or og
		end
	end
	return out
end

--------------------------------------------------------------------------------
-- Docks and zeppelin towers, from the Quest List data
--------------------------------------------------------------------------------

local docks = nil   -- { { cont, x, y, label, pair = index, faction } }

-- World coordinates (continent id, x, y) -> continent map, yards east, yards south.
local worldYards = {}

-- Through the same ContinentOf as the player's own place (0.14.0, the
-- Zephras Isle fix), so the docks, quest places and services on a map share
-- the player's map number: an answer on a map that is not its own continent
-- (a zone, the isle's flight map) is asked again on the one that is, and
-- the isle's world map (2991) is always measured on its zone map (2521).
-- `fresh`: worked out and not kept (the objective places, which
-- Route:ObjectivePlaces keeps per quest itself), the kept ones not looked up.
local YardsOfWorld
do
	local ROOTS = { [2991] = 2521 }
	local vec   -- one vector for every ask (the game reads it and keeps nothing)

	local function Ask(wcont, wx, wy, root)
		if not vec then
			vec = CreateVector2D(0, 0)
		end
		vec.x, vec.y = wx, wy
		local ok, mapID, pos
		if root then
			ok, mapID, pos = pcall(C_Map.GetMapPosFromWorldPos, wcont, vec, root)
		else
			ok, mapID, pos = pcall(C_Map.GetMapPosFromWorldPos, wcont, vec)
		end
		if not ok then
			return nil
		end
		local x, y = VectorXY(pos)
		return Plain(mapID), x, y
	end

	-- (kept by number, [wcont][wx][wy] = { cont, x, y }: a key made of text
	-- made a string per candidate, found or not -- the reach checks' walks)
	YardsOfWorld = function(wcont, wx, wy, fresh)
		local keep = not fresh and wcont ~= nil and wx == wx and wy == wy   -- (nil and NaN are no key)
		if keep then
			local byX = worldYards[wcont]
			local byY = byX and byX[wx]
			local c = byY and byY[wy]
			if c then
				return c[1], c[2], c[3]
			end
		end
		if not (C_Map.GetMapPosFromWorldPos and CreateVector2D) then
			return nil
		end
		local mapID, cx, cy = Ask(wcont, wx, wy)
		local root = ROOTS[wcont] or (mapID and ContinentOf(mapID))
		if root and (root ~= mapID or not (cx and cy)) then
			-- (taken when the game answers on that map; for the isle also when it
			-- answers on its other map, which has the same bounds)
			local m2, rx, ry = Ask(wcont, wx, wy, root)
			if rx and ry and (m2 == root or ROOTS[wcont]) then
				mapID, cx, cy = root, rx, ry
			end
		end
		if not (mapID and cx and cy) then
			return nil   -- not cached: the client may answer later (as RectOn does)
		end
		local cont, x, y = ToYards(mapID, cx, cy)
		if not cont then
			return nil
		end
		if keep then
			local byX = worldYards[wcont]
			if not byX then
				byX = {}
				worldYards[wcont] = byX
			end
			local byY = byX[wx]
			if not byY then
				byY = {}
				byX[wx] = byY
			end
			byY[wy] = { cont, x, y }
		end
		return cont, x, y
	end
end

-- The side a character's rows are for (0.14.0, one side helper for the
-- addon's data rows, whose side is 0 both, 1 Alliance, 2 Horde): 1 or 2,
-- and 0 for a character of neither faction yet (a Neutral one: the rows
-- open to both factions only). M.SideOpen(side[, mine]): whether a row of
-- that side is this character's (`mine`: PlayerSide asked once per scan).
function M.PlayerSide()
	local ok, faction = pcall(UnitFactionGroup, "player")
	faction = ok and MelloUI.Safe.Text(faction) or nil
	if faction == "Alliance" then
		return 1
	elseif faction == "Horde" then
		return 2
	end
	return 0
end

function M.SideOpen(side, mine)
	side = tonumber(side) or 0
	return side == 0 or side == (mine or M.PlayerSide())
end

-- (the docks and the flight points are built for the side they were built
-- with, M.builtSide: a faction chosen later builds them again, M.SideChanged)
local function BuildDocks()
	docks = {}
	edits.hubs = edits.hubs + 1
	local mine = M.PlayerSide()
	M.builtSide = mine
	local data = MelloUI_QuestListData
	if type(data) ~= "table" or type(data.transports) ~= "table" then
		return
	end
	for _, t in ipairs(data.transports) do
		local faction = t[2]
		if faction == 0 or faction == mine then
			local cont, x, y = YardsOfWorld(t[5], t[6], t[7])
			local dcont, dx, dy = YardsOfWorld(t[11], t[12], t[13])
			if cont and dcont then
				docks[#docks + 1] = { cont = cont, x = x, y = y, label = t[3], dest = { dcont, dx, dy }, kind = t[1],
					secs = tonumber(t[14]), row = t }   -- (2.1.119: its row, the map's boat timetable's key)
			end
		end
	end
	-- Pair each dock with the one at its destination.
	for i, d in ipairs(docks) do
		local near = 60
		for j, o in ipairs(docks) do
			local far = i ~= j and o.cont == d.dest[1] and Dist(o.x, o.y, d.dest[2], d.dest[3])
			if far and far < near then
				d.pair, near = j, far
			end
		end
	end
	-- A boat with more than two harbours: d.through, the harbour after the next, reached by staying aboard. A dock's
	-- seconds are half the loop (the wait) and its ride, so the loop's harbours together tell the loop's length.
	for i, d in ipairs(docks) do
		local n, sum, at = 0, 0, i
		repeat
			local o = docks[at]
			n, sum, at = n + 1, sum + (o.secs or 0), o.pair
		until not at or at == i or n > 8 or not (o.secs and o.secs > 0)
		if at == i and n > 2 then
			local loop = (sum + n * M.DOCK_STOP) / (n / 2 + 1)
			local p = docks[d.pair]
			d.through = { to = p.pair, secs = d.secs + M.DOCK_STOP + math.max(0, p.secs - loop / 2) }
		end
	end
end

-- a dock leg's seconds, the wait included: a boat's or a zeppelin's own (route-ground, 2026-10-20: the data's
-- expected seconds from walking up at any moment to stepping off at the next dock -- a cycle of 5 to 6 minutes, a
-- minute in each dock: 170 to 380 s; Tools/build_quest_list.py's transport_seconds), BOAT_COST where the data has
-- none; the portal between Darnassus and Rut'theran Village a few seconds, the Deeprun Tram about three minutes
-- (the user, 2026-10-03: "2-4 minutes depending on the wait time for the train"); `d` a dock, or a route point's
-- id ("D3": its dock)
-- `to`: the id of the dock the way gets off at, where it stays aboard past the next one
M.DOCK_SECONDS = { [3] = 10, [4] = 180 }
M.DOCK_STOP = 60   -- a boat's stop in each harbour

function M.DockSeconds(d, to)
	if type(d) == "string" then
		local index = tonumber(d:match("^D(%d+)$"))
		d = index and docks and docks[index]
	end
	if not d then
		return BOAT_COST
	end
	if d.through and to == "D" .. d.through.to then
		return d.through.secs
	end
	if d.secs and d.secs > 0 then
		return d.secs
	end
	return M.DOCK_SECONDS[d.kind] or BOAT_COST
end

--------------------------------------------------------------------------------
-- Flight points
--
-- The vanilla network comes from the Quest List data (flight time from the
-- path geometry); only flight points the character has discovered count. On
-- top of that, every flight master's map you open teaches the links from
-- there to everything reachable, which also covers Forever's new points.
--------------------------------------------------------------------------------

local taxis = nil            -- [id] = { cont, x, y, name, links = { [id] = seconds } }
local discovered = nil       -- { names = { [lower name] = true }, ids = { [nodeID] = true } } or nil when the client cannot tell
local discoveredAt = 0
local FLIGHT_UNREACHABLE = (Enum and Enum.FlightPathState and Enum.FlightPathState.Unreachable) or 2
local FLIGHT_CURRENT = (Enum and Enum.FlightPathState and Enum.FlightPathState.Current) or 0
local FLIGHT_REACHABLE = (Enum and Enum.FlightPathState and Enum.FlightPathState.Reachable) or 1
local MAP_ZONE = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3

local function BuildTaxis()
	taxis = {}
	edits.hubs = edits.hubs + 1
	local data = MelloUI_QuestListData
	if type(data) ~= "table" or type(data.taxiNodes) ~= "table" then
		return
	end
	local mine = M.PlayerSide()
	for id, n in pairs(data.taxiNodes) do
		if n[5] == 0 or n[5] == mine then
			local cont, x, y = YardsOfWorld(n[2], n[3], n[4])
			if cont then
				taxis[id] = { cont = cont, x = x, y = y, name = n[1], links = {} }
			end
		end
	end
	for _, p in ipairs(data.taxiPaths or {}) do
		if taxis[p[1]] and taxis[p[2]] then
			taxis[p[1]].links[p[2]] = p[3]
		end
	end
end

-- The same keys in both sets
local function SameKeys(a, b)
	for k in pairs(a) do
		if not b[k] then
			return false
		end
	end
	for k in pairs(b) do
		if not a[k] then
			return false
		end
	end
	return true
end

-- Flight points the character can use, from the world map's own flight point
-- list of every zone. Cached for two minutes, an empty list too (memory
-- audit, 2026-09-24: this client's world map lists none, so every search --
-- every three seconds while there is no route -- asked every zone again);
-- a flight master's map resets it (RememberFlights, LearnFlights).
-- Read only while it decides: once this character knows its own flight
-- points (CharFlights), TaxiUsable goes by those alone, so the search and
-- IsTaxiUsable leave the walk out (user, 2026-09-24, the /melloperf
-- recording: see IsTaxiUsable).
local function RefreshDiscovered()
	if not (C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap and C_Map.GetMapChildrenInfo) then
		discovered = nil
		return
	end
	if discoveredAt > 0 and GetTime() - discoveredAt < 120 then
		return
	end
	local names, ids, conts = {}, {}, {}
	for _, t in pairs(taxis or {}) do
		conts[t.cont] = true
	end
	-- no flight points loaded yet: nothing asked, so nothing kept
	discoveredAt = next(conts) and GetTime() or 0
	for cont in pairs(conts) do
		local ok, children = pcall(C_Map.GetMapChildrenInfo, cont, MAP_ZONE, true)
		if ok and type(children) == "table" then
			for _, child in ipairs(children) do
				local okN, list = pcall(C_TaxiMap.GetTaxiNodesForMap, child.mapID)
				if okN and type(list) == "table" then
					for _, info in ipairs(list) do
						local name, state = Plain(info.name), Plain(info.state)
						if state ~= FLIGHT_UNREACHABLE then
							if name then names[name:lower()] = true end
							if Plain(info.nodeID) then ids[info.nodeID] = true end
						end
					end
				end
			end
		end
	end
	local before = discovered
	if next(names) or next(ids) then
		discovered = { names = names, ids = ids }
	else
		discovered = nil
	end
	-- other flight points than before: a search that found no way may find one now
	if (before == nil) ~= (discovered == nil)
		or (before and not (SameKeys(before.names, names) and SameKeys(before.ids, ids))) then
		edits.hubs = edits.hubs + 1
	end
end

-- The flight points THIS character knows (user, 2026-09-23: the route sent
-- a character to Booty Bay by air, a flight point it had never found --
-- this client's world map lists no flight points, and "nothing known" was
-- read as "everything usable"). A flight master's own map is the one place
-- the client says which points are known: each time one opens, the known
-- points (the current one and the reachable ones) are kept, per character,
-- as a Route setting: saved with the settings, and in the macro backup too,
-- which brings them back should the saved variables ever be missing.
local charFlights = nil   -- { [nodeID] = true }, read once from the setting

local function CharFlightsKey()
	local ok, guid = pcall(UnitGUID, "player")
	guid = ok and Plain(guid) or nil
	if type(guid) ~= "string" then
		return nil
	end
	return "flights_" .. guid:gsub("[^%w]", "")
end

local function CharFlights()
	if charFlights then
		return charFlights
	end
	local key = CharFlightsKey()
	if not key then
		return {}   -- not yet: asked again later
	end
	charFlights = {}
	edits.hubs = edits.hubs + 1
	local stored = M.db and M.db[key]
	if type(stored) == "string" then
		for id in stored:gmatch("%d+") do
			charFlights[tonumber(id)] = true
		end
	end
	return charFlights
end

local function RememberFlights(ids)
	local key = CharFlightsKey()
	if not (key and M.db) then
		return
	end
	local set, changed = CharFlights(), false
	for id in pairs(ids) do
		if not set[id] then
			set[id], changed = true, true
		end
	end
	if changed then
		edits.hubs = edits.hubs + 1
		local list = {}
		for id in pairs(set) do
			list[#list + 1] = id
		end
		table.sort(list)
		M.db[key] = table.concat(list, ",")
		discoveredAt = 0
	end
end

-- Usable: known to this character from a flight master's map; before any flight master was opened, every one of its
-- side's. (2.1.119; the user, on a fresh character: "maybe we assume characters have flightmasters for zones around
-- their level ... but even that is iffy. we might just be better off assuming they have flypoints until we can prove
-- otherwise") the first flight master's map proves which (CharFlights); until then the world map's list stood in, and
-- this client lists points there the character has not found (some, not all: neither the proof nor the assumption)
local function TaxiUsable(id)
	local mine = CharFlights()
	if next(mine) then
		return mine[id] or false
	end
	return true
end

-- A flight point this character may use within `reach` yards of a place
-- (a learned flight link's ends lie on the flight master)
local function UsableTaxiNear(cont, x, y, reach)
	for id, t in pairs(taxis or {}) do
		if t.cont == cont and Dist(t.x, t.y, x, y) <= reach and TaxiUsable(id, t) then
			return true
		end
	end
	return false
end

-- At a flight master: one graph link from here to every reachable point,
-- costed by the real flight route.
-- At a flight master: which flight points this character knows
local function KnownFlightsHere()
	if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and GetTaxiMapID) then
		return
	end
	local okM, mapID = pcall(GetTaxiMapID)
	mapID = okM and Plain(mapID) or nil
	local okN, list = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
	if not (mapID and okN and type(list) == "table") then
		return
	end
	local ids = {}
	for _, info in ipairs(list) do
		local state, id = Plain(info.state), Plain(info.nodeID)
		if id and (state == FLIGHT_CURRENT or state == FLIGHT_REACHABLE) then
			ids[id] = true
		end
	end
	RememberFlights(ids)
end

local LearnFlights
do
	-- What one flight master's map taught, made in the graph: its node, and a
	-- link to every reachable point of the continent at its flight time
	local function FlightLinks(cont, x, y, legs)
		local akey, a = AddNode(cont, x, y)
		for _, leg in ipairs(legs) do
			local bkey, b = AddNode(cont, leg[1], leg[2])
			if bkey ~= akey then
				Link(cont, a, akey, b, bkey, leg[3])
			end
		end
	end
	Build.Name("flight", FlightLinks)

	LearnFlights = function()
		if not (M.isEnabled and M.db.learn and C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and GetTaxiMapID) then
			return
		end
		local okM, mapID = pcall(GetTaxiMapID)
		mapID = okM and Plain(mapID) or nil
		if not mapID then
			return
		end
		local okN, list = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
		if not okN or type(list) ~= "table" then
			return
		end
		local current
		for _, info in ipairs(list) do
			if Plain(info.state) == FLIGHT_CURRENT then
				current = info
			end
		end
		if not current then
			return
		end
		local cx, cy = VectorXY(current.position)
		if not cx then
			return
		end
		local ccont, cyx, cyy = ToYards(mapID, cx, cy)
		if not ccont then
			return
		end
		-- read now, while the map is open; made in the graph now, or once it
		-- is built
		local akey, legs, learned = KeyOf(cyx, cyy), {}, 0
		for _, info in ipairs(list) do
			if Plain(info.state) == FLIGHT_REACHABLE then
				local slot = Plain(info.slotIndex)
				local px, py = VectorXY(info.position)
				local dcont, dx, dy
				if px then
					dcont, dx, dy = ToYards(mapID, px, py)
				end
				if dcont == ccont then
					local length, lx, ly = 0, cyx, cyy
					if slot and GetNumRoutes and TaxiGetDestX and TaxiGetDestY then
						local okR, hops = pcall(GetNumRoutes, slot)
						hops = okR and Plain(hops) or 0
						for h = 1, hops do
							local okX, hx = pcall(TaxiGetDestX, slot, h)
							local okY, hy = pcall(TaxiGetDestY, slot, h)
							hx, hy = okX and Plain(hx) or nil, okY and Plain(hy) or nil
							if hx and hy then
								local hc, hyx, hyy = ToYards(mapID, hx, hy)
								if hc == ccont then
									length = length + Dist(lx, ly, hyx, hyy)
									lx, ly = hyx, hyy
								end
							end
						end
					end
					if length <= 0 then
						length = Dist(cyx, cyy, dx, dy)
					end
					legs[#legs + 1] = { dx, dy, length / FLIGHT + 5 }
					if KeyOf(dx, dy) ~= akey then
						learned = learned + 1
					end
				end
			end
		end
		Build.Learn(FlightLinks, ccont, cyx, cyy, legs)
		if learned > 0 then
			discoveredAt = 0
		end
	end
end

--------------------------------------------------------------------------------
-- Search
--
-- (memory audit, 2026-09-24) A search made about 650 bytes of garbage for
-- every node it looked at -- a "continent|cell" string per step, a new Relax
-- function per node, a table per heap entry, new score tables every time --
-- 8 to 11 MB for one that found no way, run again every three seconds while
-- there was no route. Graph nodes now go by their own table, the working
-- tables are kept from one search to the next, and the heap is three
-- parallel arrays. Links are tried in the order they always were, so the
-- routes come out the same (a node learned since is tried after the older
-- ones near it, which can only choose between two routes of equal cost).
--------------------------------------------------------------------------------

local NodesNear, FindRoute, ForgetLearned   -- in a block: its helpers stay out of the main chunk's 200 locals
local IsFlight   -- the block's rule for a learned flight link, which the travel time prices too

-- (0.17.1, the walking freezes: the user, 2026-10-01, "im having random
-- freezes while walking" / "it happens only when im tracking a quest";
-- docs/plans/hotfix-0.17.1-route-freeze.md) The walk grid's checks ran
-- INSIDE the search: from the start and the goal to every node within
-- OFFROAD (the ground lattice puts hundreds there), from every dock and
-- flight point in every search, and across open ground from every path's
-- end it reached -- up to 300 ms a search, and the tracked quest's pick ran
-- four. Now:
--   legs     with a grid, the LEG_MAX nearest nodes within LEG_NEAR are
--            checked, the ones within OFFROAD (LEG_WIDE checks at most,
--            spread over it) only when none of those is clear; a dock's or
--            a flight point's legs are worked out once and kept (as its
--            nodes near were), the start's once for a pick and the route
--            after it; the cells under a leg's two ends are not asked
--            (M.Ground.Clear)
--   jumps    across open ground only where the ground is not known: the
--            ground's own links are that
--   pricing  one search for every candidate (Search.Price)
--   frames   a search runs in a job of its own that hands over to the next
--            frame when it has used BUDGET ms of this one (Search.Run); its
--            answer is used when it comes -- at once, inside the frame,
--            nearly always
-- The job's state and tunables, one table (the main chunk is near its 200
-- locals): the queue, the job running, when its slice began, what waits
-- for the queue to empty (M:WhenReady), the plan and the pricing pending,
-- the pricings kept (M:Cheapest); counted, for /route and the tests: the
-- searches run, the path ends crossed from (jumps); the seeker frame.
-- BUDGET 2 ms (2.1.119, was 3; EVERY 8, was 16; a player's hitches: "Can the time allowed for each cycle, at least
-- for routes, be reduced to around 20% of what it currently is"): a slice ends past it after at most EVERY more
-- nodes, well inside the 5 ms a slow call starts at (/melloperf). SAME_PIN: yards within which a pin set again is
-- the same destination (ReadWaypoint).
-- (0.25.0, the navigation smoothed) LEG: a leg the walk grid allows, times walking (1.3 where no grid); SMOOTH_*:
-- the way found pulled straight over walkable ground (Search.Smooth): a straight cut at most SMOOTH_MAX yards and
-- SMOOTH_SPAN points ahead, the first looked for among the next SMOOTH_FIRST points, the farthest then found by
-- steps doubled and halved; a cut kept if quicker, or within HUG yards of every point it leaves out (the road's own
-- wiggle); KEEP, KEEP_SECONDS: a route being
-- followed is changed at its refresh only for one this much quicker (Search.Planned)
--------------------------------------------------------------------------------
-- (2.1.119, Pathfinding 2.0 Beta; the user, 2026-12-09: "What about attempting to avoid monsters at or above your
-- level because they're more likely to aggro in-route?") Hostile creatures' spawns from Questie's database
-- (QuestSource.Lib: none without Questie), those at the player's level less avoidLevels and above, stamped on a
-- grid of CELL yards per continent: a spawn's weight on its cell, half on the four beside it; an elite's twice, one
-- above the player a little more. The search prices a ground link up by its share of danger (Danger.Of, 0..1, the
-- mean of its two ends and its middle) times ALPHA: a price only raised, so the estimate stays under it. Built over
-- frames (2 ms a frame) once wanted and again at a level gained or a setting changed; the route planned again once it
-- is. Questie cannot tell a neutral beast from a hostile one: both are avoided.
--------------------------------------------------------------------------------
local Danger = { CELL = 20, ALPHA = { little = 0.75, lot = 3 }, version = 0, state = "idle", gen = 0, BUDGET = 2,
	KEYS = { "name", "minLevel", "maxLevel", "spawns", "friendlyToFaction", "rank", "npcFlags" },
	HIDDEN = { "Trigger", "Bunny", "DND", "DNT", "Invisible", "Dummy", "Credit" } }
M.Danger = Danger

function Danger.Key(x, y)
	local C = Danger.CELL
	return (math.floor(x / C) + 4096) * 16384 + math.floor(y / C) + 4096
end

-- the danger at a spot: 0 (none) .. 1 (two creatures' weight or more)
local function DangerOf(cc, x, y)
	local C = Danger.CELL
	local v = cc[(math.floor(x / C) + 4096) * 16384 + math.floor(y / C) + 4096]   -- (Danger.Key, inline: the search's)
	if not v then
		return 0
	end
	v = v / 2
	return v < 1 and v or 1
end
Danger.Of = DangerOf

function Danger.Alpha()
	local db = M.db
	return db and db.pathfinding2 and Danger.ALPHA[db.avoidMobs or "little"] or nil
end

-- a setting changed or a level gained: built again when next wanted
function Danger.Reset()
	Danger.cells, Danger.built, Danger.state = nil, nil, "idle"
	Danger.gen = Danger.gen + 1
	Danger.version = Danger.version + 1
	if Danger.runner then
		Danger.runner:SetScript("OnUpdate", nil)
	end
end

function Danger.Take(job, id)
	local ok, v = pcall(job.L.Npc.GetAll, id, Danger.KEYS)
	if not ok or type(v) ~= "table" then
		return
	end
	local name, lo, hi, spawns, friendly, rank, flags = v[1], v[2], v[3], v[4], v[5], v[6], v[7]
	if type(name) ~= "string" or type(spawns) ~= "table" or type(lo) ~= "number" or type(hi) ~= "number"
		or lo < 1 or hi < lo or hi <= 1 or (flags and flags ~= 0) or hi < job.floor
		or (type(friendly) == "string" and friendly:find(job.side, 1, true)) then
		return
	end
	for _, w in ipairs(Danger.HIDDEN) do
		if name:find(w, 1, true) then
			return
		end
	end
	rank = type(rank) == "number" and rank or 0
	local w = ((rank == 1 or rank == 2 or rank == 3) and 2 or 1) * (1 + math.min(1, math.max(0, hi - job.lvl) * 0.1))
	local maps = job.maps
	for zone, pts in pairs(spawns) do
		local map = type(zone) == "number" and maps[zone]
		if map and type(pts) == "table" then
			for _, pt in ipairs(pts) do
				local px, py = type(pt) == "table" and pt[1], type(pt) == "table" and pt[2]
				if type(px) == "number" and type(py) == "number" and px >= 0 and py >= 0 then
					local cont, x, y = ToYards(map, px / 100, py / 100)
					if cont then
						local cc = job.cells[cont]
						if not cc then
							cc = {}
							job.cells[cont] = cc
						end
						local C = Danger.CELL
						for i = 0, 4 do
							local dx = i == 1 and C or (i == 2 and -C or 0)
							local dy = i == 3 and C or (i == 4 and -C or 0)
							local k = Danger.Key(x + dx, y + dy)
							cc[k] = (cc[k] or 0) + (i == 0 and w or w * 0.5)
						end
					end
				end
			end
		end
	end
end

function Danger.Step(job)
	if job.gen ~= Danger.gen then
		return
	end
	local stop = (debugprofilestop and debugprofilestop() or 0) + Danger.BUDGET
	local ids, n = job.ids, #job.ids
	while job.i < n do
		job.i = job.i + 1
		Danger.Take(job, ids[job.i])
		if job.i % 16 == 0 and debugprofilestop and debugprofilestop() > stop then
			return
		end
	end
	Danger.cells, Danger.built, Danger.state = job.cells, job.want, "done"
	Danger.version = Danger.version + 1
	Danger.runner:SetScript("OnUpdate", nil)
	if M.Replan then
		M.Replan()
	end
end

function Danger.Start(want, lvl, L)
	local ok, ids = pcall(L.Npc.GetAllIds)
	local maps = rawget(_G, "MelloUI_AreaMaps")
	if not ok or type(ids) ~= "table" or type(maps) ~= "table" then
		Danger.state = "none"
		return
	end
	local f = Plain(UnitFactionGroup("player"))
	Danger.gen = Danger.gen + 1
	local job = { gen = Danger.gen, ids = ids, i = 0, L = L, want = want, lvl = lvl, maps = maps, cells = {},
		floor = lvl - (tonumber(M.db.avoidLevels) or 2), side = f == "Horde" and "H" or (f == "Alliance" and "A" or "-") }
	Danger.state, Danger.building = "building", want
	Danger.runner = Danger.runner or CreateFrame("Frame")
	Danger.runner:SetScript("OnUpdate", function()
		Danger.Step(job)
	end)
	if not Danger.events then
		Danger.events = true
		pcall(Danger.runner.RegisterEvent, Danger.runner, "PLAYER_LEVEL_UP")
		Danger.runner:SetScript("OnEvent", function()
			Danger.Reset()
		end)
	end
end

-- the search's: the cells per continent once built for this level and setting, else nil (a pass started)
function Danger.Live()
	if not Danger.Alpha() then
		return nil
	end
	local ok, lvl = pcall(UnitLevel, "player")
	lvl = ok and tonumber(Plain(lvl)) or nil
	if not lvl then
		return nil
	end
	local want = lvl .. ":" .. tostring(M.db.avoidLevels or 2)
	if Danger.built == want then
		return Danger.cells
	end
	if not (Danger.state == "building" and Danger.building == want) and Danger.state ~= "none" then
		local QS = MelloUI.QuestSource
		local L = QS and QS.Lib and QS.Lib()
		if L and type(L.Npc) == "table" and L.Npc.GetAllIds and L.Npc.GetAll then
			Danger.Start(want, lvl, L)
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- (2.1.128, Pathfinding 2.0 Beta: Avoid Enemy Towns, avoidTowns) The other faction's towns and their guards: every
-- flight master of the other side (MelloUI_QuestListData's taxi nodes: none of a neutral town's) stands for a town,
-- R yards round it, a capital's CITY_R; stamped on Danger's grid once per side, each cell at full weight. A ground
-- link through one costs up to ALPHA times more (M.Towns.Risk: the worst of its two ends and its middle), so a
-- route goes round unless the way round is far dearer -- or the town is where you are going. Questie not needed.
--------------------------------------------------------------------------------
M.Towns = { R = 220, CITY_R = 520, ALPHA = 4 }

function M.Towns.Live()
	local T = M.Towns
	if not (M.db and M.db.pathfinding2 and M.db.avoidTowns ~= false) then
		return nil
	end
	local mine = M.PlayerSide()
	if mine == 0 then
		return nil
	end
	if T.side == mine then
		return T.cells
	end
	local data = rawget(_G, "MelloUI_QuestListData")
	local nodes = type(data) == "table" and data.taxiNodes
	if type(nodes) ~= "table" then
		return nil
	end
	local cells, C = {}, Danger.CELL
	for _, n in pairs(nodes) do
		if type(n) == "table" and n[5] ~= 0 and n[5] ~= mine then
			local cont, x, y = YardsOfWorld(n[2], n[3], n[4])
			if cont then
				local city = M.Towns.InCity and M.Towns.InCity(cont, x, y)
				local r = city and T.CITY_R or T.R
				local cc = cells[cont]
				if not cc then
					cc = {}
					cells[cont] = cc
				end
				local steps = math.ceil(r / C)
				for i = -steps, steps do
					for j = -steps, steps do
						local dx, dy = i * C, j * C
						if dx * dx + dy * dy <= r * r then
							cc[Danger.Key(x + dx, y + dy)] = 2
						end
					end
				end
			end
		end
	end
	T.side, T.cells = mine, cells
	return cells
end

-- a ground link's share of the price added for an enemy town: ALPHA times the worst of its ends and its middle
function M.Towns.Risk(tc, a, b)
	local r = DangerOf(tc, a[1], a[2])
	if r < 1 then
		local rb = DangerOf(tc, b[1], b[2])
		r = rb > r and rb or r
		if r < 1 then
			local rm = DangerOf(tc, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2)
			r = rm > r and rm or r
		end
	end
	return r * M.Towns.ALPHA
end

local Search = { legNearK = {}, legNearD = {}, LEG_NEAR = 80, LEG_MAX = 8, HUB_SHUT = 150, LEG_WIDE = 64, ISLAND_LEGS = 3, BUDGET = 2, EVERY = 8, SAME_PIN = 5, PRICE_KEEP = 5, PRICE_NEAR = 30,
	PRICE_CAP = 2, PRICE_EXTRA = 120, REPICK_MOVED = 40, queue = {}, running = nil, slice = 0, after = {}, plan = nil,
	pricing = {}, priced = {}, runs = 0, jumps = 0, frame = nil, ports = {},   -- (ports: this search's jumps, M.Ports)
	-- (1.2.3) the estimate off the goals' continents (Search.Away): away[cont] = { n, x = {}, y = {}, k = {}, v }, its
	-- departures and their least price on to a goal, and the continent's speed; nodes opened again (Relax)
	away = {}, awaySpeed = {}, awayLegs = {}, reopened = 0,
	-- (1.2.3) a goal shut in on a side piece of the graph (Search.ShutIn): PROBE_MAX nodes walked at most, its tables
	-- kept, how often a search was spared, and whether the last one was (shut); its last resort's nodes round the goal
	-- (Search.ReachNear): within the first of REACH_YD that has some, REACH_TRIES of them searched for at most, their
	-- lists kept
	PROBE_MAX = 6000, probeSeen = {}, probeQueue = {}, probeCont = {}, shutIn = 0, shut = false,
	REACH_YD = { 500, 1500, 4000 }, REACH_CROSS = { 500 }, REACH_TRIES = 8, reachNode = {}, reachD = {}, reachSkip = {},
	LEG = 1.1, SMOOTH_MAX = 500, SMOOTH_SPAN = 60, SMOOTH_FIRST = 4, HUG = 6, KEEP = 0.85, KEEP_SECONDS = 10,
	cities = {}, smoothed = 0,
	-- (0.25.0) an end with no straight leg finds its way out over the walk grid (Search.GridLegs): to the GRID_LEGS
	-- nearest graph nodes within GRID_REACH cells, GRID_MAX cells looked at most; its ways kept for Path
	GRID_REACH = 36, GRID_LEGS = 4, GRID_MAX = 6000, gridPaths = {}, gridRuns = 0,
	-- (route-ground) the same in yards on an edge grid (4.17 yd cells), and the cells looked at most there
	GRID_REACH_YD = 300, GRID_BOX_YD = 160, GRID_SLACK_YD = 6, GRID_MAX_EDGES = 20000, GRID_ROUTE_MAX_EDGES = 60000,
	-- the most nodes one search opens; to another continent it walks most of both, and a player's learned paths come on
	-- top (Nijel's Point to the Scarlet Monastery with 20,000 of them: 97,000)
	MOST = 60000, MOST_CROSS = 250000, OPENED_MEMO = 1000,
	SHUT_LEGS = 3, LAST_WAYS = { "guess", "hubs" },
	-- (0.25.0) the grid's way when the graph has none (Search.GridRoute): in the box round the two ends and GRID_BOX
	-- cells beyond it, GRID_ROUTE_MAX cells looked at most; an end's own GRID_SLACK cells round it may be walls
	-- (someone stands there: the foot of a slope the coarse grid calls a wall), entered at GRID_WALL times walking
	GRID_BOX = 24, GRID_ROUTE_MAX = 40000, GRID_SLACK = 2, GRID_WALL = 3, gridRoutes = 0,
	-- (the grid's way: its estimate GRID_GREED times the straight walk -- a way within a few per cent of the best,
	-- found in a fraction of the cells; the smoothing pulls it straight after)
	GRID_GREED = 1, nearNode = {}, nearD = {},
	-- (a goal the known ground does not reach: the way to the graph's node nearest it, the rest a guess; false: none)
	APPROACH = true,
	-- (0.25.0) the grid's way also tried when the graph's costs more than HYBRID_OVER times the straight walk (ends
	-- within HYBRID_MAX yards), and taken when it is HYBRID_WIN times the graph's price or less
	HYBRID_MAX = 2500, HYBRID_OVER = 1.08, HYBRID_WIN = 0.95, hybridWins = 0,
	-- (route-ground) on an edge grid (4.17 yd cells) the grid's own way only for ends this near: the navmesh's graph
	-- carries the longer ones, and the grid's search over a 2 km box took the best part of a second
	HYBRID_MAX_EDGES = 400 }

--------------------------------------------------------------------------------
-- (2.1.119, Pathfinding 2.0 Beta; the user, 2026-12-09: "Include the landmarks as well") Landmarks: for a few far
-- apart spots on each continent, the least price from each to every part of it, worked out ahead
-- (Tools/route_landmarks.py, local) over the whole baked graph with every flight master and dock of both sides:
-- MelloUI_RouteLandmarks (RouteLandmarks.lua) = { [cont] = { cell, x0, y0, w, h, k, lo = { k strings }, hi = { k
-- strings } }, a cell's least and most price from landmark L as two characters each (AltValue; none: no node).
-- Since a way from n to the goal g is never cheaper than |d(L, g) - d(L, n)| (the triangle), the greatest of these
-- over the landmarks, from the cells' bounds, is an estimate under the price: on the goal's continent, beside the
-- straight line's (Heuristic). It knows the walls, the long way round a mountain and where the flight masters are,
-- where the straight line at a flight's speed knows none of it. A learned shortcut can beat the baked graph a little,
-- so it is taken at ALT_SAFE. Each cell's once a search (memo).
--------------------------------------------------------------------------------
Search.ALT_SAFE = 0.9

-- a cell's value: two characters, base 93 (the printable ones less '"' and '\'), 8648 none
local ALT_DIGIT = {}
do
	local d = 0
	for c = 32, 126 do
		if c ~= 34 and c ~= 92 then
			ALT_DIGIT[c] = d
			d = d + 1
		end
	end
end
local function AltValue(str, i)
	local a, b = str:byte(i * 2 - 1, i * 2)
	if not b then
		return nil
	end
	local v = ALT_DIGIT[a] * 93 + ALT_DIGIT[b]
	return v ~= 8648 and v or nil
end

-- the cell's number in a continent's table, or nil off its box
function Search.AltCell(t, x, y)
	local q, r = math.floor((x - t.x0) / t.cell), math.floor((y - t.y0) / t.cell)
	if q < 0 or r < 0 or q >= t.w or r >= t.h then
		return nil
	end
	return r * t.w + q + 1
end

-- a search's goal: its cell's bounds from every landmark (or the nearest cell around it that has some), else none
function Search.AltBegin(cont, gx, gy)
	Search.alt = nil
	local all = rawget(_G, "MelloUI_RouteLandmarks")
	local t = type(all) == "table" and all[cont]
	if not (t and M.db and M.db.pathfinding2 and Search.ALT_SAFE > 0) then
		return
	end
	for ring = 0, 1 do
		for dq = -ring, ring do
			for dr = -ring, ring do
				local i = Search.AltCell(t, gx + dq * t.cell, gy + dr * t.cell)
				local lo1 = i and AltValue(t.lo[1], i)
				if lo1 then
					local glo, ghi = {}, {}
					for L = 1, t.k do
						glo[L], ghi[L] = AltValue(t.lo[L], i), AltValue(t.hi[L], i)
					end
					-- (a neighbour's cell: its bounds widened by the cell's own breadth at a flight's speed)
					local slack = ring > 0 and t.cell * 1.5 / FLIGHT or 0
					for L = 1, t.k do
						glo[L], ghi[L] = glo[L] - slack, ghi[L] + slack
					end
					Search.alt = { t = t, cont = cont, glo = glo, ghi = ghi, memo = {} }
					return
				end
			end
		end
	end
end

-- the landmarks' estimate at (x, y) on the goal's continent (0 where the data has nothing)
function Search.AltAt(x, y)
	local A = Search.alt
	local t = A.t
	local i = Search.AltCell(t, x, y)
	if not i then
		return 0
	end
	local h = A.memo[i]
	if h then
		return h
	end
	h = 0
	local glo, ghi, LO, HI = A.glo, A.ghi, t.lo, t.hi
	for L = 1, t.k do
		local lo, hi = AltValue(LO[L], i), AltValue(HI[L], i)
		if not lo then
			h = 0
			break
		end
		local a, b = glo[L] - hi, lo - ghi[L]
		if a > h then h = a end
		if b > h then h = b end
	end
	h = h * Search.ALT_SAFE
	A.memo[i] = h
	return h
end

do
	-- Nodes grouped in 250-yard buckets per continent, built on first use and
	-- then kept up to date as nodes are added (memory audit, 2026-09-24: it
	-- was built anew after every new node, 617 KB each time on new ground).
	local BUCKET = 250
	local buckets = nil   -- [cont][bucket number] = { key, ... }

	local function BucketOf(x, y)
		return math.floor(x / BUCKET) * 100000 + math.floor(y / BUCKET)
	end

	-- (2.1.119; a player, of hitches while a book finder sent Route a new waypoint: "MelloUI Route taking up over
	-- 1/10th of a second for recalcs") Built whole the first time a search asked for it -- every node of every
	-- continent in one frame, 70 % of the first search's first slice on the route bench. Now the graph's build's last
	-- step (Search.BuildBuckets: its frames, `slice` each node); here only when that has not run (a logout's build).
	local function Buckets(cont, slice)
		if not buckets then
			local made = {}
			for c, g in pairs(live.graphs) do
				local index = {}
				for key, node in pairs(g) do
					if slice then
						slice()
					end
					local bk = BucketOf(node[1], node[2])
					local list = index[bk]
					if not list then
						list = {}
						index[bk] = list
					end
					list[#list + 1] = key
				end
				-- (route memory) each list exactly as long as it is, in its order: one grown by appending holds up to
				-- twice its room (0.5 MB over both continents)
				for bk, list in pairs(index) do
					index[bk] = { unpack(list) }
				end
				made[c] = index
			end
			buckets = buckets or made   -- (one made meanwhile by a caller outside the build: as good)
		end
		return buckets[cont]
	end

	function Search.BuildBuckets(slice)
		Buckets(nil, slice)
	end

	-- Graph nodes within `radius` yards of a point, as { key = distance }.
	NodesNear = function(cont, x, y, radius)
		local g = live.graphs[cont]
		local found = {}
		if not g then
			return found, 0
		end
		local index = Buckets(cont)
		if not index then
			return found, 0
		end
		local count = 0
		local span = math.ceil(radius / BUCKET)
		local bx, by = math.floor(x / BUCKET), math.floor(y / BUCKET)
		for i = -span, span do
			for j = -span, span do
				local list = index[(bx + i) * 100000 + by + j]
				if list then
					for _, key in ipairs(list) do
						local node = g[key]
						if node then
							local d = Dist(x, y, node[1], node[2])
							if d <= radius then
								found[key] = d
								count = count + 1
							end
						end
					end
				end
			end
		end
		return found, count
	end

	-- (0.17.1) NodesNear into two lists kept from one call to the next (the
	-- keys in nearKey, their yards in nearD, `n` of them), for the legs below
	-- (route-ground) only the nodes of the point's own layer while Search.want says which (LinkPoint): true an
	-- underground capital's streets ("u" keys), false the rest, nil any
	local nearKey, nearD = {}, {}
	local function NearList(cont, x, y, radius)
		local g = live.graphs[cont]
		local index = g and Buckets(cont)
		local want = Search.want
		local n = 0
		if index then
			local span = math.ceil(radius / BUCKET)
			local bx, by = math.floor(x / BUCKET), math.floor(y / BUCKET)
			for i = -span, span do
				for j = -span, span do
					local list = index[(bx + i) * 100000 + by + j]
					if list then
						for _, key in ipairs(list) do
							local node = g[key]
							if node and (want == nil or (key:byte(1) == 117) == want) then
								local d = Dist(x, y, node[1], node[2])
								if d <= radius then
									n = n + 1
									nearKey[n], nearD[n] = key, d
								end
							end
						end
					end
				end
			end
		end
		return n
	end

	-- the `k` nearest of NearList's `n` moved to its front, nearest first (a
	-- selection: k is small)
	local function NearestFirst(n, k)
		for i = 1, math.min(k, n) do
			local m = i
			for j = i + 1, n do
				if nearD[j] < nearD[m] then
					m = j
				end
			end
			nearKey[i], nearKey[m] = nearKey[m], nearKey[i]
			nearD[i], nearD[m] = nearD[m], nearD[i]
		end
	end

	-- (0.17.1) The legs from a point to the graph on a continent whose ground
	-- is known: the nearest LEG_MAX nodes within LEG_NEAR whose straight line
	-- the walk grid allows (the ground lattice is about 40 yd apart). When
	-- none is: the nodes within OFFROAD past those, nearest first, LEG_WIDE of
	-- them checked at most, spread over the whole reach (a wall round the
	-- player hides the nearest ones, however many a town has), until LEG_MAX
	-- are. Into legKey / legD (kept), their count returned.
	local legKey, legD = {}, {}
	local order = {}   -- the second pass's nodes (their places in nearKey / nearD), nearest first
	local function ByNear(i, j)
		return nearD[i] < nearD[j]
	end

	-- (0.21.3, the islands: docs/plans/route-islands.md) The road graph is
	-- not one piece: on Eastern Kingdoms 19,563 nodes in 1,072 pieces, one of
	-- 16,248 and the rest roads never joined to it and single points. An end
	-- whose legs all landed on such a piece had no way into the rest (0.17.0's
	-- jumps between path ends bridged them; 0.17.1 dropped those where the
	-- ground is known), and its route was the straight line. Such an end also
	-- gets legs into the rest: the nearest nodes off the side pieces within
	-- OFFROAD that the walk grid allows, ISLAND_LEGS of them, LEG_WIDE checked
	-- at most. The side pieces are found once, at the end of the graph's build
	-- (Build.FindIslands): a node made later counts as the big piece's (no
	-- extra legs, as before), and a side piece joined later only gets legs it
	-- no longer needs.
	local function Ashore(cont, x, y, g, count)
		local side = count > 0 and Build.islands and Build.islands[cont]
		if not side then
			return count
		end
		for i = 1, count do
			if not side[g[legKey[i]]] then
				return count
			end
		end
		local n = NearList(cont, x, y, OFFROAD)
		local m = 0
		for i = 1, n do
			local node = g[nearKey[i]]
			if node and not side[node] then
				m = m + 1
				order[m] = i
			end
		end
		for i = #order, m + 1, -1 do
			order[i] = nil
		end
		table.sort(order, ByNear)
		local added = 0
		-- (under the ground: the streets' own grid, the one above being the ground over them)
		local Clear = Search.want == true and M.Ground.ClearUnder or M.Ground.Clear
		for s = 1, m, math.max(1, math.ceil(m / Search.LEG_WIDE)) do
			local i = order[s]
			local node = g[nearKey[i]]
			if Clear(cont, x, y, node[1], node[2]) ~= false then
				count, added = count + 1, added + 1
				legKey[count], legD[count] = nearKey[i], nearD[i]
				if added >= Search.ISLAND_LEGS then
					break
				end
			end
			Search.Yield()
		end
		return count
	end

	-- The side pieces of each continent whose ground is known: every node
	-- outside its biggest piece, Build.islands[cont] = { [node] = true }.
	-- Inside the build's job (its slices); the build's changes wait meanwhile.
	function Build.FindIslands()
		local found = {}
		for cont, g in pairs(live.graphs) do
			if M.Ground.Has(cont) then
				local piece, sizes, n, stack = {}, {}, 0, {}
				for _, node in pairs(g) do
					if not piece[node] then
						n = n + 1
						piece[node] = n
						local top, size = 1, 0
						stack[1] = node
						while top > 0 do
							local a = stack[top]
							stack[top] = nil
							top, size = top - 1, size + 1
							local l = a[3]
							if type(l) == "table" then   -- (as built: Links)
								for k in pairs(l) do
									local b = g[k]
									if b and not piece[b] then
										piece[b] = n
										top = top + 1
										stack[top] = b
									end
								end
							else
								for i = 4, #a - 1, 2 do
									local b = g[a[i]]
									if b and not piece[b] then
										piece[b] = n
										top = top + 1
										stack[top] = b
									end
								end
							end
							Build.Slice()
						end
						sizes[n] = size
					end
				end
				local big = 1
				for i = 2, n do
					if sizes[i] > sizes[big] then
						big = i
					end
				end
				-- (route memory) a compact node marked in itself (Links.SIDE), one as built in the set
				local side = setmetatable({}, Links.SIDE)
				for node, i in pairs(piece) do
					local l = node[3]
					if type(l) == "number" then
						node[3] = l % 2 + (i ~= big and 2 or 0)
					elseif i ~= big then
						side[node] = true
					end
				end
				found[cont] = side
			end
		end
		Build.islands = found
	end

	local function Legs(cont, x, y)
		local g = live.graphs[cont]
		if not g then
			return 0
		end
		local count = 0
		-- (route-ground) a point on an underground capital's streets: its legs over the streets' own grid (the walk
		-- grid is the ground above them), straight where there is none
		local Clear = Search.want == true and M.Ground.ClearUnder or M.Ground.Clear
		local n = NearList(cont, x, y, Search.LEG_NEAR)
		local dig = Search.want ~= nil and M.Ground.Dig(cont, x, y)
		if dig and dig.keys then
			-- (no grid of either floor to show a wall or a drop: the nearest of the floor's own ways only)
			for i = 1, n do
				if dig.keys[nearKey[i]] and (count == 0 or nearD[i] < legD[1]) then
					count, legKey[1], legD[1] = 1, nearKey[i], nearD[i]
				end
			end
			if count > 0 then
				return count
			end
		end
		local k = math.min(Search.LEG_MAX, n)
		NearestFirst(n, k)
		-- (2.1.119: the hitches -- each walk grid check can decode the grid's rows; a frame handed back after each,
		-- the nearest taken first so a search's own NearList meanwhile does not change them)
		local nk, nd = Search.legNearK, Search.legNearD
		for i = 1, k do
			nk[i], nd[i] = nearKey[i], nearD[i]
		end
		for i = 1, k do
			local node = g[nk[i]]
			if node and Clear(cont, x, y, node[1], node[2]) ~= false then
				count = count + 1
				legKey[count], legD[count] = nk[i], nd[i]
			end
			Search.Yield()
		end
		if count > 0 then
			return Ashore(cont, x, y, g, count)
		end
		local checked = k > 0 and nearD[k] or -1
		n = NearList(cont, x, y, OFFROAD)
		local m = 0
		for i = 1, n do
			if nearD[i] > checked then
				m = m + 1
				order[m] = i
			end
		end
		for i = #order, m + 1, -1 do
			order[i] = nil
		end
		table.sort(order, ByNear)
		for s = 1, m, math.max(1, math.ceil(m / Search.LEG_WIDE)) do
			local i = order[s]
			local node = g[nearKey[i]]
			if node and Clear(cont, x, y, node[1], node[2]) ~= false then
				count = count + 1
				legKey[count], legD[count] = nearKey[i], nearD[i]
				if count >= Search.LEG_MAX then
					break
				end
			end
			Search.Yield()
		end
		return Ashore(cont, x, y, g, count)
	end

	-- Neighbourhood links of a fixed hub (dock, flight point), kept until a
	-- node is added near it (memory audit, 2026-09-24: every new node threw
	-- all of them away). Where the ground is known its legs themselves are
	-- kept (0.17.1, hubLegs: { node key, yards, node key, yards, ... }): the
	-- walk grid's checks of every hub ran in every search.
	local hubNear, hubAt, hubLegs = {}, {}, {}   -- [id] = its NodesNear, [id] = { cont, x, y } it was taken at, [id] = its legs
	-- A dead end's NodesNear at JUMP, kept only while big searches follow one
	-- another (a player off a long route is routed again every two seconds)
	-- and let go with the working tables below: [cont][node] = near
	local jumpNear = {}

	local function HubNear(id, cont, x, y)
		local near, at = hubNear[id], hubAt[id]
		if not (near and at[1] == cont and at[2] == x and at[3] == y) then
			near = NodesNear(cont, x, y, OFFROAD)
			hubNear[id], hubAt[id] = near, { cont, x, y }
		end
		return near
	end

	NodeAdded = function(cont, key, node)
		if buckets then
			local index = buckets[cont]
			if not index then
				index = {}
				buckets[cont] = index
			end
			local bk = BucketOf(node[1], node[2])
			local list = index[bk]
			if not list then
				list = {}
				index[bk] = list
			end
			list[#list + 1] = key
		end
		-- the hubs and dead ends that may see it (a yard to spare) look again
		for id, at in pairs(hubAt) do
			if at[1] == cont and Dist(at[2], at[3], node[1], node[2]) <= OFFROAD + 1 then
				hubNear[id], hubAt[id], hubLegs[id] = nil, nil, nil
			end
		end
		local ends = jumpNear[cont]
		if ends then
			for n in pairs(ends) do
				if Dist(n[1], n[2], node[1], node[2]) <= JUMP + 1 then
					ends[n] = nil
				end
			end
		end
	end

	-- A start link that points back the way the player is walking is priced
	-- BEHIND_COST times its length (user, 2026-09-22: the arrow sent the player
	-- back to the road behind them, "the checkpoint", after a shortcut): the
	-- planner then joins the road ahead unless going back is a real saving.
	local BEHIND_COST = 2.5

	local FLIGHT_LINK_MIN = 200   -- yards: a shorter link is never taken for a flight
	local FLIGHT_END_REACH = 90   -- yards: a flight link's end lies this near its flight master

	-- A link of d yards far quicker than walking (cost seconds) is a flight
	-- (learned at a flight master, maybe by another character). The one rule
	-- for it: the travel time prices such a link by it too (Travel.LinkFlight).
	IsFlight = function(d, cost)
		return d > FLIGHT_LINK_MIN and cost < d / WALK * 0.5
	end

	-- The working tables, kept from one search to the next and wiped. They
	-- keep the size of the biggest search since, so they are let go once no
	-- search has run for SCRATCH_IDLE seconds, or SCRATCH_IDLE_BIG after one
	-- that expanded more than SCRATCH_KEEP nodes (2-4 MB for a road across a
	-- continent): the memory is only held while it is saving garbage. Graph
	-- nodes go by their own table; the start ("S"), the goal ("G"; a
	-- pricing's goals "G1", "G2" ...), docks ("D<i>"), flight points
	-- ("T<id>") and a link to a cell with no node ("c|key") by string.
	local SCRATCH_KEEP, SCRATCH_IDLE, SCRATCH_IDLE_BIG = 500, 20, 4
	local gScore, from, closed = {}, {}, {}   -- per node: cost so far, the node before, expanded
	local heapId, heapF, heapCont, heapN = {}, {}, {}, 0   -- binary heap keyed by f
	local extra, nodeExtra, pos = {}, {}, {}   -- id -> { otherId = cost }, graph node -> its extra, id -> { cont, x, y }
	local flightEnds = {}   -- [node] = a flight point this character may use is at it
	local sBase, sFrom          -- the node being expanded: its cost so far, itself
	local sSpeed, sHx, sHy      -- the estimate's speed, the heading
	-- (2.1.119, Pathfinding 2.0 Beta) how much faster than WALK this character travels on the ground at its best (a
	-- mount, a speed form: Search.Scale): a ride's own seconds -- a flight, a boat -- priced up by it, which ranks the
	-- ways as the ground's seconds priced down would; 1 with the Beta off
	local sK = 1
	-- (2.1.119, Pathfinding 2.0 Beta) the monsters' danger (Danger: its ALPHA and its cells per continent, nil when
	-- not avoided), each node's own once a search; the boats whose times are known, by their dock's id (Search.Boat)
	local dAlpha, dCells, dNode, boatOf = nil, nil, {}, {}
	-- the goals: `n` of them, each its id, continent and place; of[id] = its
	-- number (0.17.1: a pricing has several, a route one, "G")
	local goals = { n = 0, id = {}, cont = {}, x = {}, y = {}, of = {}, ids = {} }
	-- the start's legs as last worked out (0.17.1: a pick's search and the
	-- route's after it start from the same place): where, at which graph
	-- edit, the legs' node keys and yards
	local startLegs = { cont = nil, x = 0, y = 0, edits = -1, n = 0, keys = {}, ds = {} }
	local hubIds = {}   -- the flight points' ids, gathered before their legs are made (a search may yield there)
	local lastSearch, releaseQueued, scratchBig = 0, false, false
	-- [scont][gcont] = { hub edits, other continents' edits } of a search that found no way
	local failed = {}

	local function ReleaseIfIdle()
		if Search.running or #Search.queue > 0 then
			C_Timer.After(SCRATCH_IDLE_BIG, ReleaseIfIdle)   -- (never under a search that waits for its next frame)
			return
		end
		if GetTime() - lastSearch < (scratchBig and SCRATCH_IDLE_BIG or SCRATCH_IDLE) then
			C_Timer.After(SCRATCH_IDLE_BIG, ReleaseIfIdle)
			return
		end
		releaseQueued, scratchBig = false, false
		gScore, from, closed, extra, nodeExtra, pos, flightEnds = {}, {}, {}, {}, {}, {}, {}
		heapId, heapF, heapCont, heapN = {}, {}, {}, 0
		jumpNear = {}
		Search.gridT = nil   -- (the walk grid's search's own: Search.Grid)
	end

	-- Small binary heap keyed by f.
	local function Push(id, f, cont)
		local n = heapN + 1
		heapN = n
		heapId[n], heapF[n], heapCont[n] = id, f, cont
		while n > 1 do
			local p = math.floor(n / 2)
			if heapF[p] <= heapF[n] then
				break
			end
			heapId[p], heapId[n] = heapId[n], heapId[p]
			heapF[p], heapF[n] = heapF[n], heapF[p]
			heapCont[p], heapCont[n] = heapCont[n], heapCont[p]
			n = p
		end
	end

	local function Pop()
		local n = heapN
		if n == 0 then
			return nil
		end
		local id, cont, f = heapId[1], heapCont[1], heapF[1]
		heapId[1], heapF[1], heapCont[1] = heapId[n], heapF[n], heapCont[n]
		heapId[n], heapF[n], heapCont[n] = nil, nil, nil
		n = n - 1
		heapN = n
		local i = 1
		while true do
			local l, r, s = i * 2, i * 2 + 1, i
			if l <= n and heapF[l] < heapF[s] then s = l end
			if r <= n and heapF[r] < heapF[s] then s = r end
			if s == i then
				break
			end
			heapId[s], heapId[i] = heapId[i], heapId[s]
			heapF[s], heapF[i] = heapF[i], heapF[s]
			heapCont[s], heapCont[i] = heapCont[i], heapCont[s]
			i = s
		end
		return id, cont, f
	end

	local function SetPos(id, cont, x, y)
		local p = pos[id]
		if not p then
			p = {}
			pos[id] = p
		end
		p[1], p[2], p[3] = cont, x, y
	end

	local function Position(id)
		local p = pos[id]
		if p then
			return p[1], p[2], p[3]
		end
		local cont, key = id:match("^(%d+)|(.+)$")
		cont = tonumber(cont)
		local node = cont and live.graphs[cont] and live.graphs[cont][key]
		if node then
			return cont, node[1], node[2]
		end
		return nil
	end

	-- the estimate to the goal at the fastest way this character can travel
	-- (several goals: to the nearest, and none while one is on another
	-- continent -- the least of the goals' own estimates, never more than
	-- any of them)
	local function Heuristic(id, cont)
		local x, y
		if type(id) == "table" then
			x, y = id[1], id[2]
		else
			local p = pos[id]
			if not p then
				return 0   -- a link to a cell with no node
			end
			cont, x, y = p[1], p[2], p[3]
		end
		local gc, gx, gy = goals.cont, goals.x, goals.y
		if goals.n == 1 then
			local out = Search.AwayFrom(cont, x, y)
			if cont ~= gc[1] then
				return out or 0
			end
			local h = Dist(x, y, gx[1], gy[1]) / sSpeed
			if Search.alt and cont == Search.alt.cont then
				local a = Search.AltAt(x, y)   -- (2.1.119: the landmarks')
				if a > h then
					h = a
				end
			end
			return out and out < h and out or h
		end
		local best = Search.AwayFrom(cont, x, y)
		for i = 1, goals.n do
			if cont == gc[i] then
				local d = Dist(x, y, gx[i], gy[i]) / sSpeed
				if not best or d < best then
					best = d
				end
			end
		end
		return best or 0
	end

	-- (1.2.3; the user, 2026-10-23: "there is a long wait time when im navigating to the other continent") A place on a
	-- continent where no goal is was estimated at 0, so a route to the other continent walked most of the start's
	-- continent (15,000-37,000 nodes on the route bench) before it crossed. It is estimated at the least it can cost to
	-- leave it toward a goal: to a departure at the continent's own fastest speed, and the departure's least price on
	-- from there (Search.Away). Never more than a way can cost; where the estimate meets a goal's (a dock's crossing
	-- back) it may jump, so Walk opens a node again that a cheaper way reaches (Relax).
	function Search.AwayFrom(cont, x, y)
		local a = Search.away[cont]
		if not a or a.n == 0 then
			return nil
		end
		local ax, ay, ak, v, best = a.x, a.y, a.k, a.v, nil
		for j = 1, a.n do
			local c = Dist(x, y, ax[j], ay[j]) / v + ak[j]
			if not best or c < best then
				best = c
			end
		end
		return best and best < math.huge and best or nil
	end

	-- The departures of each continent for this search's goals (its tables kept, refilled): docks, and usable flight
	-- points with a flight to another continent, at the crossing's price and the least from where it lands, by further
	-- departures too (a goal's own continent has them: Auberdine to Theramore is quickest by way of Menethil). A
	-- continent's speed: flying with a usable flight point on it, else walking. all: the flight points, n: in hubIds.
	function Search.Away(all, n)
		local away, speed, list = Search.away, Search.awaySpeed, docks or {}
		for _, a in pairs(away) do
			a.n = 0
		end
		wipe(speed)
		for i = 1, n do
			local tid = hubIds[i]
			local t = all[tid]
			if t and TaxiUsable(tid, t) then
				speed[t.cont] = FLIGHT
			end
		end
		local function Rest(cont, x, y)
			local best
			for k = 1, goals.n do
				if goals.cont[k] == cont then
					local d = Dist(x, y, goals.x[k], goals.y[k]) / sSpeed
					if not best or d < best then
						best = d
					end
				end
			end
			return best or math.huge
		end
		local legs, m = Search.awayLegs, 0
		local function Add(o, p, secs)
			local a = away[o.cont]
			if not a then
				a = { n = 0, x = {}, y = {}, k = {} }
				away[o.cont] = a
			end
			local at
			for j = 1, a.n do
				if a.x[j] == o.x and a.y[j] == o.y then
					at = j
					break
				end
			end
			if not at then
				at = a.n + 1
				a.n, a.x[at], a.y[at], a.k[at], a.v = at, o.x, o.y, math.huge, speed[o.cont] or WALK
			end
			a.k[at] = math.min(a.k[at], secs + Rest(p.cont, p.x, p.y))
			m = m + 1
			local leg = legs[m] or {}
			legs[m] = leg
			leg.a, leg.at, leg.secs, leg.cont, leg.x, leg.y = a, at, secs, p.cont, p.x, p.y
		end
		for i = 1, #list do
			local d = list[i]
			local p = d.pair and list[d.pair]
			if p then
				Add(d, p, Search.DockLow(d))
				if d.through then
					Add(d, list[d.through.to], Search.DockLow(d, true))
				end
			end
		end
		for i = 1, n do
			local tid = hubIds[i]
			local t = all[tid]
			if t and TaxiUsable(tid, t) then
				for other, secs in pairs(t.links) do
					local o = all[other]
					if o and o.cont ~= t.cont and TaxiUsable(other, o) then
						Add(t, o, secs)
					end
				end
			end
		end
		local changed = true
		while changed do
			changed = false
			for i = 1, m do
				local leg = legs[i]
				local on = Search.AwayFrom(leg.cont, leg.x, leg.y)
				if on and leg.secs + on < leg.a.k[leg.at] - 0.001 then
					leg.a.k[leg.at] = leg.secs + on
					changed = true
				end
			end
		end
	end

	-- (1.2.3; the route bench, 2026-10-23: 20 of the 23 searches that ran to the 60,000-node cap had no way on the
	-- graph at all -- every leg of the goal on a side piece of it that nothing leaves -- and walked both continents,
	-- seconds of the game's frames, before the walk grid's way or the last resort was taken) Whether the goal `gid` is
	-- shut in: every leg it has lands on a side piece (Build.FindIslands), and that piece, walked out from them by its
	-- links (PROBE_MAX nodes at most), holds no leg of anything else -- the start, a dock, a flight point, another
	-- goal -- nor a link to a cell with one. Every link counts, a flight's too, so a goal a search could reach is never
	-- called shut in. The piece is left in Search.probeSeen.
	function Search.ShutIn(gid)
		local ex, islands = extra[gid], Build.islands
		if not (ex and islands) then
			return false
		end
		local seen, queue, conts = Search.probeSeen, Search.probeQueue, Search.probeCont
		wipe(seen)
		local n, shut = 0, true
		for other in pairs(ex) do
			local c, key = other:match("^(%d+)|(.+)$")
			c = tonumber(c)
			local node = c and live.graphs[c] and live.graphs[c][key]
			local side = node and islands[c]
			if not (side and side[node]) then
				shut = false   -- (a hub, another end, a cell with no node, or the big piece)
				break
			end
			if not seen[node] then
				seen[node] = true
				n = n + 1
				queue[n], conts[n] = node, c
			end
		end
		local head = 1
		while shut and head <= n do
			local node, c = queue[head], conts[head]
			head = head + 1
			local nx = nodeExtra[node]
			if nx then
				for other in pairs(nx) do
					if other ~= gid then
						shut = false
						break
					end
				end
			end
			local g, l = live.graphs[c], node[3]
			local first, last = 4, #node - 1
			if type(l) == "table" then   -- (as built: Links)
				first, last = 1, 0
				for k in pairs(l) do
					if shut then
						local o = g[k]
						if not o then
							shut = extra[c .. "|" .. k] == nil
						elseif not seen[o] then
							seen[o] = true
							n = n + 1
							queue[n], conts[n] = o, c
						end
					end
				end
			end
			for i = first, last, 2 do
				if shut then
					local k = node[i]
					local o = g[k]
					if not o then
						shut = extra[c .. "|" .. k] == nil
					elseif not seen[o] then
						seen[o] = true
						n = n + 1
						queue[n], conts[n] = o, c
					end
				end
			end
			if n > Search.PROBE_MAX then
				shut = false   -- (too big a piece to tell)
			end
		end
		if shut then
			Search.shutIn = Search.shutIn + 1
		end
		return shut
	end

	-- One link out of the node being expanded
	local function Relax(other, cont, cost)
		local tentative = sBase + cost
		local old = gScore[other]
		if old == nil or tentative < old then
			gScore[other] = tentative
			from[other] = sFrom
			if closed[other] and not goals.of[other] then
				closed[other] = nil   -- (1.2.3: a cheaper way to a node already expanded: expanded again, Search.AwayFrom)
				Search.reopened = Search.reopened + 1
			end
			Push(other, tentative + Heuristic(other, cont), cont)
		end
	end

	-- One link of the extra table, where graph nodes are "c|key"
	local function RelaxId(other, cost)
		local c, key = other:match("^(%d+)|(.+)$")
		c = tonumber(c)
		local g = c and live.graphs[c]
		local node = g and g[key]
		if node then
			Relax(node, c, cost)
		else
			Relax(other, nil, cost)
		end
	end

	-- (2.1.119) a ground link's danger, 0..1: its two ends' (kept a search) and its middle's
	local function Risk(dc, a, b)
		local ra, rb = dNode[a], dNode[b]
		if not ra then
			ra = DangerOf(dc, a[1], a[2])
			dNode[a] = ra
		end
		if not rb then
			rb = DangerOf(dc, b[1], b[2])
			dNode[b] = rb
		end
		return (ra + rb + DangerOf(dc, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2)) / 3
	end

	-- Both ends of a flight link at a flight point this character may use
	local function FlightEnd(cont, node)
		local v = flightEnds[node]
		if v == nil then
			v = UsableTaxiNear(cont, node[1], node[2], FLIGHT_END_REACH)
			flightEnds[node] = v
		end
		return v
	end

	local function AddExtra(a, b, cost)
		extra[a] = extra[a] or {}
		extra[b] = extra[b] or {}
		if extra[a][b] == nil or extra[a][b] > cost then extra[a][b] = cost end
		if extra[b][a] == nil or extra[b][a] > cost then extra[b][a] = cost end
	end

	-- One leg from a point to the graph node `key`, `d` yards away
	local function Leg(id, cont, x, y, key, d, node)
		-- (0.25.0) over ground the grid knows (Legs checked it) as walked; else 1.3, as ever
		local cost = d / WALK * (M.Ground.Has(cont) and Search.LEG or 1.3)
		if id == "S" and sHx and d > 5 and node then
			-- the node's direction from the player against the heading
			local dot = ((node[1] - x) * sHx + (node[2] - y) * sHy) / d
			if dot < -0.3 then
				cost = cost * BEHIND_COST
			elseif dot < 0.3 then
				cost = cost * (1 + (0.3 - dot) * (BEHIND_COST - 1) / 0.6)   -- sideways: in between
			end
		end
		local nid = cont .. "|" .. key
		AddExtra(id, nid, cost)
		if node then
			nodeExtra[node] = extra[nid]
		end
	end

	-- (0.25.0) A search over the walk grid's cells (numbered row * 65536 + column) from (q0, r0): 8 neighbours, a
	-- wall or no ground never entered (but a wall within GRID_SLACK cells of an end in o.slack = { q, r, ... }, at
	-- GRID_WALL times walking), nor a wall's corner cut by a diagonal; a swum cell at SWIM. Toward o.goal (a cell: A*,
	-- its estimate the walk straight there) or o.targets ([cell] = anything: until o.k of them are reached), inside
	-- the box o.q1..q2, o.r1..r2, at most o.max cells looked at. -> each cell's price (seconds), the cell it was
	-- reached from, and the cells reached among the targets or the goal, in order.
	function Search.Grid(grid, q0, r0, o)
		local G = M.Ground
		-- (1.2.3, the route garbage: a fresh set of these tables a call, up to 60,000 cells each, was a third of what a
		-- search allocated) One set for every call, emptied as it begins, let go with the graph search's own once Route
		-- is idle (ReleaseIfIdle). Only a search job calls this, one at a time, and every caller is done with dist,
		-- prev and found before the next call.
		local T = Search.gridT
		if T then
			for _, t in pairs(T) do
				wipe(t)
				Search.Yield()   -- (2.1.119: the last call's tens of thousands of cells, a frame each table)
			end
		else
			T = { costOf = {}, letterOf = {}, hc = {}, hf = {}, dist = {}, prev = {}, done = {}, found = {} }
			Search.gridT = T
		end
		local walkS = grid.cell * (grid.sx + grid.sy) / 2 / WALK
		local paceS, swimS, wallS, diag = walkS * G.PACE, walkS * G.SWIM * (G.swimK or 1), walkS * Search.GRID_WALL, math.sqrt(2)
		local dA = Search.dAlpha   -- (2.1.119: the monsters' danger, Danger)
		local dc = dA and o.cont and Search.dCells and Search.dCells[o.cont]
		local targets, goal, slack, SL = o.targets, o.goal, o.slack, Search.GRID_SLACK
		if grid.edges then
			SL = math.max(1, math.floor(Search.GRID_SLACK_YD / grid.cell + 0.5))
		end
		local cities = o.cont and Search.cities[o.cont]
		cities = cities and #cities > 0 and o.cont or nil   -- (0.25.0: a capital's cells closed: its streets are the way)
		local cell, gsx, gsy, ge0, gs0 = grid.cell, grid.sx, grid.sy, grid.e0, grid.s0
		local gq, gr = goal and goal % 65536, goal and math.floor(goal / 65536)
		local q1, q2 = math.max(0, o.q1), math.min(grid.w - 1, o.q2)
		local r1, r2 = math.max(0, o.r1), math.min(grid.h - 1, o.r2)
		local costOf = T.costOf   -- (each cell asked of the grid once: false where it cannot be entered)
		-- (route-ground) an edge grid (g.edges): a step only over a side the character walks across -- near an end
		-- (o.slack) a shut one at GRID_WALL times walking; each cell's letter asked once (false: off the grid)
		local edges, letterOf = grid.edges, T.letterOf
		local function Letter(r, q)
			local c = r * 65536 + q
			local v = letterOf[c]
			if v == nil then
				v = G.Byte(grid, r, q) or false
				letterOf[c] = v
			end
			return v
		end
		local OPENB, SWUMB = G.OPENB, G.SWUMB
		local function Near(r, q)
			for i = 1, slack and #slack or 0, 2 do
				if math.abs(q - slack[i]) <= SL and math.abs(r - slack[i + 1]) <= SL then
					return true
				end
			end
			return false
		end
		local SIDE = { { 0, 0, 1 }, { 0, -1, 1 }, { 0, 0, 2 }, { -1, 0, 2 }, { 0, 0, 4 }, { -1, 1, 8 }, { 0, 0, 8 }, { -1, -1, 4 } }
		-- the step k from (r, q) (the loop's order below): its extra price, 0 over an open side, nil when it cannot be
		-- taken
		local function Step(r, q, k)
			local s = SIDE[k]
			local b = Letter(r + s[1], q + s[2])
			local v = b and OPENB[b]
			if v and math.floor(v / s[3]) % 2 == 1 then
				return 0
			end
			if Near(r, q) then
				return wallS
			end
			return nil
		end
		local function Cost(r, q)
			local c = r * 65536 + q
			local v = costOf[c]
			if v == nil then
				v = false
				if (targets and targets[c]) or c == goal then
					v = paceS
				elseif cities and Search.InCity(cities, (ge0 + (q + 0.5) * cell) * gsx, (gs0 + (r + 0.5) * cell) * gsy) then
					v = false
				elseif edges then
					local b = Letter(r, q)
					if b and OPENB[b] then
						v = SWUMB[b] and swimS or paceS
					elseif b and Near(r, q) then
						v = wallS
					end
				else
					local letter = G.At(grid, r, q)
					if letter == "w" then
						v = paceS
					elseif letter == "s" then
						v = swimS
					elseif letter == "x" and slack then
						for i = 1, #slack, 2 do
							if math.abs(q - slack[i]) <= SL and math.abs(r - slack[i + 1]) <= SL then
								v = wallS
								break
							end
						end
					end
				end
				if v and dc and not ((targets and targets[c]) or c == goal) then
					v = v * (1 + dA * DangerOf(dc, (ge0 + (q + 0.5) * cell) * gsx, (gs0 + (r + 0.5) * cell) * gsy))
				end
				costOf[c] = v
			end
			return v
		end
		local hc, hf, hn = T.hc, T.hf, 0
		local function HPush(c, f)
			hn = hn + 1
			local i = hn
			hc[i], hf[i] = c, f
			while i > 1 do
				local up = math.floor(i / 2)
				if hf[up] <= hf[i] then
					break
				end
				hc[up], hc[i], hf[up], hf[i] = hc[i], hc[up], hf[i], hf[up]
				i = up
			end
		end
		local function HPop()
			local c = hc[1]
			hc[1], hf[1] = hc[hn], hf[hn]
			hc[hn], hf[hn] = nil, nil
			hn = hn - 1
			local i = 1
			while true do
				local l, r, m = i * 2, i * 2 + 1, i
				if l <= hn and hf[l] < hf[m] then m = l end
				if r <= hn and hf[r] < hf[m] then m = r end
				if m == i then
					break
				end
				hc[m], hc[i], hf[m], hf[i] = hc[i], hc[m], hf[i], hf[m]
				i = m
			end
			return c
		end
		local greed = o.greed or 1
		local function Guess(r, q)
			if not goal then
				return 0
			end
			local dq, dr = math.abs(q - gq), math.abs(r - gr)
			return (math.max(dq, dr) + (diag - 1) * math.min(dq, dr)) * paceS * greed
		end
		local start = r0 * 65536 + q0
		local dist, prev, done, found = T.dist, T.prev, T.done, T.found
		dist[start] = 0
		HPush(start, Guess(r0, q0))
		local looked, most, want = 0, o.max or (grid.edges and Search.GRID_MAX_EDGES or Search.GRID_MAX), o.k or 1
		local pops = 0
		while hn > 0 and looked < most do
			local c = HPop()
			-- (2.1.119; a player's hitches) the frame handed back by pops, the stale ones (a cell done already) counted
			-- too: a heap of them took 6 ms in one slice on the route bench, counted by cells looked at alone
			pops = pops + 1
			if pops % 4 == 0 then   -- (a cell's first look can decode its grid row: a few at a time)
				Search.Yield()
			end
			if not done[c] then
				done[c] = true
				looked = looked + 1
				if c ~= start and (c == goal or (targets and targets[c])) then
					found[#found + 1] = c
					if c == goal or #found >= want then
						break
					end
				end
				local r, q = math.floor(c / 65536), c % 65536
				for k = 1, 8 do
					local dq = (k == 1 or k == 5 or k == 6) and 1 or ((k == 2 or k == 7 or k == 8) and -1 or 0)
					local dr = (k == 3 or k == 5 or k == 7) and 1 or ((k == 4 or k == 6 or k == 8) and -1 or 0)
					local nq, nr = q + dq, r + dr
					if nq >= q1 and nq <= q2 and nr >= r1 and nr <= r2 then
						local nc = nr * 65536 + nq
						if not done[nc] then
							local cost = Cost(nr, nq)
							local over = 0
							if cost and edges then
								over = Step(r, q, k)
								if not over then
									cost = nil
								end
							end
							if cost and (edges or k <= 4 or (Cost(r, nq) and Cost(nr, q))) then
								local nd = dist[c] + (cost + over) * (k > 4 and diag or 1)
								if not dist[nc] or nd < dist[nc] then
									dist[nc], prev[nc] = nd, c
									HPush(nc, nd + Guess(nr, nq))
								end
							end
						end
					end
				end
			end
		end
		if looked > SCRATCH_KEEP then
			scratchBig = true   -- (held a few seconds only, as a big graph search's)
		end
		return dist, prev, found
	end

	-- the bends of the grid's way from `start` to cell c, in continent yards ({ x, y, ... }, from the start outward,
	-- neither end's own cell)
	function Search.GridBends(grid, prev, start, c)
		local cells, k = {}, c
		while k and k ~= start do
			cells[#cells + 1] = k
			k = prev[k]
		end
		local cell, sx, sy, e0, s0 = grid.cell, grid.sx, grid.sy, grid.e0, grid.s0
		local q0, r0 = start % 65536, math.floor(start / 65536)
		local pts, dq0, dr0, pq, pr = {}, nil, nil, q0, r0
		for i = #cells, 1, -1 do
			local cr, cq = math.floor(cells[i] / 65536), cells[i] % 65536
			local dq, dr = cq - pq, cr - pr
			if dq ~= dq0 or dr ~= dr0 then
				if pq ~= q0 or pr ~= r0 then
					pts[#pts + 1] = (e0 + (pq + 0.5) * cell) * sx
					pts[#pts + 1] = (s0 + (pr + 0.5) * cell) * sy
				end
				dq0, dr0 = dq, dr
			end
			pq, pr = cq, cr
		end
		return pts
	end

	-- a place's cell on the grid, nil off it
	function Search.CellOf(grid, x, y)
		local q = math.floor((x / grid.sx - grid.e0) / grid.cell)
		local r = math.floor((y / grid.sy - grid.s0) / grid.cell)
		if q < 0 or r < 0 or q >= grid.w or r >= grid.h then
			return nil
		end
		return q, r
	end

	-- (0.25.0, the route bench: 34 of the 50 routes over twice the best way had an end in rough ground -- the coarse
	-- grid's walls round it, no straight leg to a node within OFFROAD -- sent by a straight line to a far dock or
	-- flight point and back, up to 55 times the best way) Such an end's way out over the walk grid (Search.Grid) to
	-- the GRID_LEGS nearest graph nodes within GRID_REACH cells, each one a leg priced as walked; its bends kept
	-- (Search.gridPaths[id][node id], from the end outward) and laid into the way found (Path), which Search.Smooth
	-- then pulls straight. Their count returned.
	function Search.GridLegs(id, cont, x, y)
		local grid, g = M.Ground.grids[cont], live.graphs[cont]
		local q0, r0
		if grid then
			q0, r0 = Search.CellOf(grid, x, y)
		end
		if not (q0 and g) or Search.InCity(cont, x, y) then
			return 0   -- (0.25.0: an end in a capital takes the streets' legs only)
		end
		Search.gridRuns = Search.gridRuns + 1
		local reach = grid.edges and math.ceil(Search.GRID_REACH_YD / grid.cell) or Search.GRID_REACH
		local cell, sx, sy, e0, s0 = grid.cell, grid.sx, grid.sy, grid.e0, grid.s0
		-- the targets: the nearest graph node in each cell within reach
		local targets, any = {}, false
		local n = NearList(cont, x, y, reach * cell * (sx + sy) / 2)
		local skip = Search.gridSkip   -- (route-ground: the side pieces, when the end's own legs all land on them)
		for i = 1, n do
			local node = g[nearKey[i]]
			if node and not (skip and skip[node]) then
				local c = math.floor((node[2] / sy - s0) / cell) * 65536 + math.floor((node[1] / sx - e0) / cell)
				local t = targets[c]
				if not t or nearD[i] < t[2] then
					targets[c] = { nearKey[i], nearD[i] }
					any = true
				end
			end
		end
		if not any then
			return 0
		end
		local dist, prev, found = Search.Grid(grid, q0, r0, { targets = targets, k = Search.GRID_LEGS, cont = cont,
			q1 = q0 - reach, q2 = q0 + reach, r1 = r0 - reach, r2 = r0 + reach, slack = { q0, r0 } })
		local paths = Search.gridPaths[id] or {}
		Search.gridPaths[id] = paths
		local start = r0 * 65536 + q0
		for _, c in ipairs(found) do
			local key = targets[c][1]
			local node = g[key]
			local nid = cont .. "|" .. key
			local q, r = c % 65536, math.floor(c / 65536)
			local cost = dist[c] + Dist((e0 + (q + 0.5) * cell) * sx, (s0 + (r + 0.5) * cell) * sy, node[1], node[2])
				/ WALK * M.Ground.PACE
			AddExtra(id, nid, cost)
			nodeExtra[node] = extra[nid]
			paths[nid] = Search.GridBends(grid, prev, start, c)
		end
		return #found
	end

	-- (0.25.0, the route bench: 33 of 600 pairs had no way though the grid joined them -- the graph there is in
	-- pieces, which the far docks' straight lines used to bridge) The way over the walk grid itself when the graph
	-- has none: A* from the start's cell to the goal's (Search.Grid) in the box round them; the points (start, bends,
	-- goal, each with its price so far by its yards along) and the price, as Path's; or nil.
	-- (route-ground) `under`: an underground capital's own grid (M.Ground.UnderGrid), both ends on its streets
	-- (2.1.119, Pathfinding 2.0 Beta; the route bench, 2026-12-09: a goal out at sea, its cell and every one round it
	-- shut, walked the grid's whole box -- 40,000 cells, 400 ms -- to find no way) Whether the goal's cell is sealed:
	-- Search.Grid enters the cells beside an end (within its slack) whatever they are, and any other cell only where
	-- the grid has it open, so with no open cell in the two rings just outside the slack nothing reaches it
	function Search.Sealed(grid, q, r)
		local G = M.Ground
		local SL = grid.edges and math.max(1, math.floor(Search.GRID_SLACK_YD / grid.cell + 0.5)) or Search.GRID_SLACK
		for ring = SL + 1, SL + 2 do
			for dq = -ring, ring do
				for dr = -ring, ring do
					if math.max(math.abs(dq), math.abs(dr)) == ring then
						local qq, rr = q + dq, r + dr
						if qq >= 0 and rr >= 0 and qq < grid.w and rr < grid.h then
							if grid.edges then
								local b = G.Byte(grid, rr, qq)
								if b and G.OPENB[b] then
									return false
								end
							else
								local letter = G.At(grid, rr, qq)
								if letter == "w" or letter == "s" then
									return false
								end
							end
						end
					end
				end
			end
		end
		return true
	end

	function Search.GridRoute(cont, sx, sy, gx, gy, under)
		local grid = under or M.Ground.grids[cont]
		local q0, r0, q1, r1
		if grid then
			q0, r0 = Search.CellOf(grid, sx, sy)
			q1, r1 = Search.CellOf(grid, gx, gy)
		end
		if not (q0 and q1) or (q0 == q1 and r0 == r1)
			or not under and (Search.InCity(cont, sx, sy) or Search.InCity(cont, gx, gy)) then
			return nil   -- (0.25.0: to or from a capital the streets are the way)
		end
		if M.db and M.db.pathfinding2 and (Search.Sealed(grid, q1, r1) or Search.Sealed(grid, q0, r0)) then
			return nil   -- (2.1.119: an end the grid cannot enter)
		end
		Search.gridRoutes = Search.gridRoutes + 1
		local m, goal = grid.edges and math.ceil(Search.GRID_BOX_YD / grid.cell) or Search.GRID_BOX, r1 * 65536 + q1
		local dist, prev, found = Search.Grid(grid, q0, r0, { goal = goal, greed = Search.GRID_GREED,
			max = grid.edges and Search.GRID_ROUTE_MAX_EDGES or Search.GRID_ROUTE_MAX,
			cont = not under and cont or nil,
			q1 = math.min(q0, q1) - m, q2 = math.max(q0, q1) + m, r1 = math.min(r0, r1) - m, r2 = math.max(r0, r1) + m,
			slack = { q0, r0, q1, r1 } })
		if not found[1] then
			return nil
		end
		local bends = Search.GridBends(grid, prev, r0 * 65536 + q0, goal)
		local price = dist[goal]
		local total, px, py = 0, sx, sy
		for k = 1, #bends, 2 do
			total, px, py = total + Dist(px, py, bends[k], bends[k + 1]), bends[k], bends[k + 1]
		end
		total = total + Dist(px, py, gx, gy)
		local points, run = { { cont, sx, sy, "ground", "S", 0 } }, 0
		px, py = sx, sy
		for k = 1, #bends, 2 do
			run, px, py = run + Dist(px, py, bends[k], bends[k + 1]), bends[k], bends[k + 1]
			points[#points + 1] = { cont, px, py, "ground", nil, price * (total > 0 and run / total or 0) }
		end
		points[#points + 1] = { cont, gx, gy, "ground", "G", price }
		return points, price
	end

	-- A point's legs to the graph. Where the ground is not known: every node
	-- within OFFROAD, as ever. Where it is (0.17.0: a leg over a wall is no
	-- leg): the nearest clear ones (Legs, 0.17.1), a hub's kept, the start's
	-- kept while the player and the graph stay as they were.
	local function LinkPointOn(id, cont, x, y, cached)
		local g = live.graphs[cont]
		if not M.Ground.Has(cont) then
			local near = cached and HubNear(id, cont, x, y) or NodesNear(cont, x, y, OFFROAD)
			for key, d in pairs(near) do
				Leg(id, cont, x, y, key, d, g and g[key])
			end
			return
		end
		local n, keys, ds
		if cached then
			local list, at = hubLegs[id], hubAt[id]
			if not (list and at and at[1] == cont and at[2] == x and at[3] == y) then
				local count = Legs(cont, x, y)
				list = {}
				for i = 1, count do
					list[i * 2 - 1], list[i * 2] = legKey[i], legD[i]
				end
				local side, apart = Build.islands and Build.islands[cont], count > 0
				for i = 1, count do
					if not (side and side[g[legKey[i]]]) then
						apart = false
						break
					end
				end
				if count == 0 or apart then
					-- (1.0, the route tests: a hub shut in by walls -- the Deeprun Tram's dock in Stormwind, its
					-- nearest node 96 yd off and no straight line clear -- had no leg at all since 5ea2e91, and the
					-- grid takes no capital's end: Trade District to the Great Forge walked 1,732 s, not 740 by tram.
					-- Its LEG_MAX nearest nodes within HUB_SHUT, straight, as before the ground was known: players
					-- walk in through a door the grid does not see). Also where every leg lands on a side piece: ISLAND_LEGS
					-- more, onto the rest
					local m = NearList(cont, x, y, Search.HUB_SHUT)
					local taken = {}
					for _ = 1, math.min(m, apart and Search.ISLAND_LEGS or Search.LEG_MAX) do
						local best
						for i = 1, m do
							if not taken[i] and (not best or nearD[i] < nearD[best])
								and not (apart and side[g[nearKey[i]]]) then
								best = i
							end
						end
						if not best then
							break
						end
						taken[best] = true
						list[#list + 1] = nearKey[best]
						list[#list + 1] = nearD[best]
					end
				end
				hubLegs[id], hubAt[id], hubNear[id] = list, { cont, x, y }, nil
			end
			for i = 1, #list, 2 do
				local key = list[i]
				Leg(id, cont, x, y, key, list[i + 1], g and g[key])
			end
			return
		elseif id == "S" then
			local s = startLegs
			if not (s.cont == cont and s.edits == edits.all and Dist(s.x, s.y, x, y) < 1 and s.want == Search.want) then
				local at = edits.all   -- (as it was when the legs were begun: an edit while they are made counts)
				local count = Legs(cont, x, y)
				for i = 1, count do
					s.keys[i], s.ds[i] = legKey[i], legD[i]
				end
				s.cont, s.x, s.y, s.edits, s.n, s.want = cont, x, y, at, count, Search.want
			end
			n, keys, ds = s.n, s.keys, s.ds
		else
			n, keys, ds = Legs(cont, x, y), legKey, legD
		end
		for i = 1, n do
			local key = keys[i]
			Leg(id, cont, x, y, key, ds[i], g and g[key])
		end
		-- (route-ground, the route bench: the Hinterlands' shore, a Deadwind ravine, a Dun Morogh slope -- an end whose
		-- legs all land on a side piece of the graph, a rock's or a ledge's, and none of the rest's the grid's straight
		-- line allows (Ashore): its way to the rest over the grid too; asked only of a search that found no way, its
		-- grid search the dearest part of the ones that did, Search.islandLegs)
		local side = n > 0 and Search.islandLegs and Search.want ~= true and Build.islands and Build.islands[cont]
		if side then
			local all = true
			for i = 1, n do
				if not side[g[keys[i]]] then
					all = false
					break
				end
			end
			if all then
				Search.gridSkip = side
				Search.GridLegs(id, cont, x, y)
				Search.gridSkip = nil
			end
		end
		-- (0.25.0: shut in by the ground: its way out over the grid; not under the ground -- the streets' own grid
		-- has one floor a cell, and where they lie over each other (Ironforge's Great Forge) its ways were the other
		-- floor's: the route bench's Ironforge 78 % within 15 % of the best way's time, 56 % with them)
		if n == 0 and (Search.want == true or Search.GridLegs(id, cont, x, y) == 0) then
			-- (route-ground) shut in on an edge grid too (a ledge or a ramp narrower than its cells): the nearest nodes,
			-- each a guess at STRAIGHT_COST -- the way the player finds there beats no route at all
			local grid = M.Ground.grids[cont]
			if grid and grid.edges then
				local m = NearList(cont, x, y, Search.LEG_NEAR)
				NearestFirst(m, Search.LEG_MAX)
				for i = 1, math.min(m, Search.SHUT_LEGS) do
					local nid = cont .. "|" .. nearKey[i]
					AddExtra(id, nid, nearD[i] / WALK * STRAIGHT_COST)
					local node = g and g[nearKey[i]]
					if node then
						nodeExtra[node] = extra[nid]
					end
				end
			end
		end
	end

	-- (2.1.128) The start's or a goal's guessed legs, where no leg of its own lands on the graph's main piece: the
	-- SHUT_LEGS nearest nodes of that piece within OFFROAD, at STRAIGHT_COST. Only Search.CutOff asks for them.
	function Search.GuessLegs(id, cont, x, y)
		local g, side = live.graphs[cont], Build.islands and Build.islands[cont]
		if not (g and side) or Search.want == true then
			return
		end
		for other in pairs(extra[id] or {}) do
			local c, key = other:match("^(%d+)|(.+)$")
			local node = tonumber(c) == cont and g[key]
			if node and not side[node] then
				return
			end
		end
		local n, taken = NearList(cont, x, y, OFFROAD), {}
		for _ = 1, Search.SHUT_LEGS do
			local best
			for i = 1, n do
				local node = g[nearKey[i]]
				if node and not taken[i] and not side[node] and (not best or nearD[i] < nearD[best]) then
					best = i
				end
			end
			if not best then
				break
			end
			taken[best] = true
			local nid = cont .. "|" .. nearKey[best]
			AddExtra(id, nid, nearD[best] / WALK * STRAIGHT_COST)
			nodeExtra[g[nearKey[best]]] = extra[nid]
		end
	end

	-- (route-ground) A point's legs on its own floor where its continent keeps an underground capital's streets apart
	-- (M.Ground.under): the start's and each goal's as the search was asked (Search.layer[id]: true on those
	-- streets, false above or away from them, nil either -- a place whose map is not known), a hub's by its place
	-- (Search.UnderAt: a flight master or the tram's station in Ironforge stands on its streets)
	-- A point that gets no leg on its own floor gets them on either (its map said one thing, its place another: a
	-- start at the edge of the Undercity's map, off its streets)
	local function LinkPoint(id, cont, x, y, cached)
		if M.Ground.under[cont] then
			if cached then
				Search.want = Search.UnderAt(cont, x, y)
			else
				Search.want = Search.layer[id]
			end
		end
		LinkPointOn(id, cont, x, y, cached)
		if Search.want ~= nil and not cached and not next(extra[id] or {}) then
			Search.want = nil
			LinkPointOn(id, cont, x, y, cached)
		end
		if Search.lastWay and not cached then
			Search.GuessLegs(id, cont, x, y)
		end
		Search.want = nil
	end

	-- a straight leg from the start or to the goal to a dock / flight point:
	-- a short hop as walking, a long one only as a last resort
	local function HubLeg(d)
		if d <= OFFROAD then
			return d / WALK * 1.3
		end
		return d / WALK * FAR_HUB_COST
	end

	-- The goals of the next search: `n` of them; GoalId(i) the i-th of a
	-- pricing's ids ("G1" ...), made once
	local function GoalId(i)
		local id = goals.ids[i]
		if not id then
			id = "G" .. i
			goals.ids[i] = id
		end
		return id
	end

	local function SetGoal(i, id, cont, x, y)
		goals.id[i], goals.cont[i], goals.x[i], goals.y[i] = id, cont, x, y
		goals.of[id] = i
	end

	local function ClearGoals()
		for i = 1, goals.n do
			goals.of[goals.id[i]] = nil
		end
		goals.n = 0
	end

	-- a hub's straight leg from the start and to each goal on its continent. (0.25.0, the route bench: where the
	-- ground is known only a hop the grid allows -- a long straight line crossed hills and walls, a 175 yd walk sent
	-- 7,800 yd to a dock and back; the hubs join the graph by their own legs, an end shut in by the ground by its
	-- grid legs)
	-- (1.0) its price, or nil: a leg of NEAR yards or less always (the player beside the flight master, whose cells
	-- are often its building's); one the grid finds no straight way along at STRAIGHT_COST, a last resort -- a hub
	-- stands where players walk, and the grid's steep cells round a hilltop's took every way to it (Sentinel Hill's:
	-- its flights were never taken); never into a capital
	-- (2.1.128; a player's report: Stormwind's Park led by the harbour, a cliff between them; the same at 72 of 96 hubs)
	-- that last resort only for a hub with no leg of its own to the roads (hubLegs), or when all else failed
	-- (Search.CutOff): the search took it for a way through the wall, and the real one was never asked for
	local function HubLegPrice(id, cont, x, y, ex, ey)
		local d = Dist(x, y, ex, ey)
		if not M.Ground.Has(cont) or d <= Search.NEAR then
			return HubLeg(d)
		end
		if d > OFFROAD or Search.CrossesCity(cont, x, y, ex, ey) then
			return nil
		end
		if M.Ground.Walk(cont, x, y, ex, ey) ~= false then
			return HubLeg(d)
		end
		if hubLegs[id] and hubLegs[id][1] and Search.lastWay ~= "hubs" then
			Search.walled = true
			return nil
		end
		return d / WALK * STRAIGHT_COST
	end

	local function HubEnds(id, cont, x, y, scont, sx, sy)
		local p = cont == scont and HubLegPrice(id, cont, x, y, sx, sy)
		if p then
			AddExtra("S", id, p)
		end
		for i = 1, goals.n do
			p = cont == goals.cont[i] and HubLegPrice(id, cont, x, y, goals.x[i], goals.y[i])
			if p then
				AddExtra(goals.id[i], id, p)
			end
		end
	end

	-- The start, the goals (set before: SetGoal), the docks and the flight
	-- points, linked to the graph and to each other. The hubs are walked by
	-- number (0.17.1: a search may hand over to the next frame inside, and a
	-- table walked by pairs must not grow meanwhile)
	local function Begin(scont, sx, sy, hx, hy)
		wipe(gScore)
		wipe(from)
		wipe(closed)
		wipe(extra)
		wipe(nodeExtra)
		wipe(flightEnds)
		wipe(Search.gridPaths)
		for i = heapN, 1, -1 do
			heapId[i], heapF[i], heapCont[i] = nil, nil, nil
		end
		heapN = 0
		Search.Yield()   -- (route-ground: a retry's wipe of the whole piece its first search walked: a slice of its own)
		sHx, sHy = hx, hy
		sK = Search.Scale and Search.Scale() or 1
		Search.k = sK
		if goals.n == 1 then
			Search.AltBegin(goals.cont[1], goals.x[1], goals.y[1])
		else
			Search.alt = nil
		end
		dAlpha, dCells = Search.dAlpha, Search.dCells
		wipe(dNode)
		wipe(boatOf)
		SetPos("S", scont, sx, sy)
		for i = 1, goals.n do
			SetPos(goals.id[i], goals.cont[i], goals.x[i], goals.y[i])
		end
		LinkPoint("S", scont, sx, sy)
		for i = 1, goals.n do
			LinkPoint(goals.id[i], goals.cont[i], goals.x[i], goals.y[i])
		end
		local list = docks or {}
		for i = 1, #list do
			local d = list[i]
			local id = "D" .. i
			SetPos(id, d.cont, d.x, d.y)
			LinkPoint(id, d.cont, d.x, d.y, true)
			if d.pair then
				-- (one way: a boat may come back by another harbour, at another price)
				local ways = extra[id] or {}
				extra[id] = ways
				local to, thru = "D" .. d.pair, d.through and "D" .. d.through.to
				ways[to] = math.min(ways[to] or math.huge, M.DockSeconds(d) * sK)
				if thru then
					ways[thru] = math.min(ways[thru] or math.huge, M.DockSeconds(d, thru) * sK)
				end
				local bt = Search.Boat(d)
				if bt then
					bt.to, bt.thru = to, thru
					boatOf[id] = bt
				end
			end
			HubEnds(id, d.cont, d.x, d.y, scont, sx, sy)
			Search.Yield()
		end
		local all = taxis or {}
		local n = 0
		for tid in pairs(all) do
			n = n + 1
			hubIds[n] = tid
		end
		for i = #hubIds, n + 1, -1 do
			hubIds[i] = nil
		end
		for i = 1, n do
			local tid = hubIds[i]
			local t = all[tid]
			if t and TaxiUsable(tid, t) then
				local nid = "T" .. tid
				SetPos(nid, t.cont, t.x, t.y)
				LinkPoint(nid, t.cont, t.x, t.y, true)
				for other, secs in pairs(t.links) do
					if all[other] and TaxiUsable(other, all[other]) then
						AddExtra(nid, "T" .. other, secs * sK)
					end
				end
				HubEnds(nid, t.cont, t.x, t.y, scont, sx, sy)
			end
			Search.Yield()
		end
		-- (2.1.128, Pathfinding 2.0 Beta) the Hearthstone and the teleports: one way out of the start (M.Ports)
		wipe(Search.ports)
		local others = Search.running and Search.running.noPorts   -- (2.1.128: priced from another player's place)
		for _, j in ipairs(others and {} or M.Ports.List()) do
			SetPos(j.id, j.cont, j.x, j.y)
			LinkPoint(j.id, j.cont, j.x, j.y, true)
			if next(extra[j.id] or {}) then
				extra.S = extra.S or {}
				local cost = (j.secs + M.Ports.SAVE) * sK   -- (taken only where it saves SAVE seconds or more)
				if extra.S[j.id] == nil or extra.S[j.id] > cost then
					extra.S[j.id] = cost
				end
				Search.ports[j.id] = { secs = j.secs, label = j.label }
			end
		end
		-- (0.17.0: the direct line only where the ground allows it, or is not known; 0.25.0: where the ground
		-- shows it walkable it is priced as walked -- it is the shortcut -- and only where the ground is not known
		-- at STRAIGHT_COST, so that roads win there unless they are a real detour)
		for i = 1, goals.n do
			local gx, gy = goals.x[i], goals.y[i]
			local d = Dist(sx, sy, gx, gy)
			if scont == goals.cont[i] and Search.layer.S == true and Search.layer[goals.id[i]] == true then
				-- (route-ground) both on an underground capital's streets: the straight walk their own grid shows
				if M.Ground.ClearUnder(scont, sx, sy, gx, gy) == true or d <= Search.NEAR then
					AddExtra("S", goals.id[i], M.Ground.Price(d, 0))
				end
			elseif scont == goals.cont[i] and (Search.InDig(Search.layer.S, scont, sx, sy)
				or Search.InDig(Search.layer[goals.id[i]], scont, gx, gy)) then
				if d <= Search.NEAR and Search.layer.S == Search.layer[goals.id[i]] then
					AddExtra("S", goals.id[i], M.Ground.Price(d, 0))
				end
			elseif scont == goals.cont[i] and (d <= Search.NEAR or not Search.CrossesCity(scont, sx, sy, gx, gy)) then
				local swum = M.Ground.Walk(scont, sx, sy, gx, gy)
				if swum then
					AddExtra("S", goals.id[i], M.Ground.Price(d, swum))
				elseif swum == nil then
					AddExtra("S", goals.id[i], d / WALK * STRAIGHT_COST)
				elseif d <= Search.NEAR then
					AddExtra("S", goals.id[i], M.Ground.Price(d, 0))   -- (1.0: beside the goal, its building's cells)
				end
			end
		end
		-- the estimate at the fastest way this character can travel: flying
		-- only with a usable flight point on a goal's continent, else walking
		-- (a far tighter estimate: the long road searches finish)
		local speed = WALK
		for i = 1, n do
			local tid = hubIds[i]
			local t = all[tid]
			if t and TaxiUsable(tid, t) then
				for k = 1, goals.n do
					if t.cont == goals.cont[k] then
						speed = FLIGHT
					end
				end
			end
		end
		sSpeed = speed
		Search.Away(all, n)
	end

	-- The links out of one node
	local function Expand(id, cont)
		sBase, sFrom = gScore[id], id
		local ex
		if type(id) == "table" then
			local g, links = live.graphs[cont], id[3]
			local dc = dAlpha and dCells and dCells[cont]
			local tc = Search.tCells and Search.tCells[cont]   -- (2.1.128: enemy towns, M.Towns)
			local degree = 0
			if type(links) == "table" then
				-- (a node as built, which the build's compaction did not reach: Links)
				for k, cost in pairs(links) do
					-- a flight only between two flight points this character may use
					local o = g[k]
					local flown = o and IsFlight(Dist(id[1], id[2], o[1], o[2]), cost)
					if not flown or (FlightEnd(cont, id) and FlightEnd(cont, o)) then
						Relax(o or (cont .. "|" .. k), cont,
							flown and cost * sK or ((dc or tc) and o and cost * (1 + (dc and dAlpha * Risk(dc, id, o) or 0)
								+ (tc and M.Towns.Risk(tc, id, o) or 0))) or cost)
					end
					degree = degree + 1
				end
			else
				-- (compact: { x, y, road, key, seconds, ... }, the links in the order they always were tried in)
				for i = 4, #id - 1, 2 do
					local k, cost = id[i], id[i + 1]
					local o = g[k]
					local flown = o and IsFlight(Dist(id[1], id[2], o[1], o[2]), cost)
					if not flown or (FlightEnd(cont, id) and FlightEnd(cont, o)) then
						Relax(o or (cont .. "|" .. k), cont,
							flown and cost * sK or ((dc or tc) and o and cost * (1 + (dc and dAlpha * Risk(dc, id, o) or 0)
								+ (tc and M.Towns.Risk(tc, id, o) or 0))) or cost)
					end
					degree = degree + 1
				end
			end
			-- the end of a path: cross open ground to any path nearby -- only
			-- where the ground is not known (0.17.1: the ground's own links are
			-- that, and the walk grid's check of every jump cost the most)
			if degree <= 1 and not M.Ground.Has(cont) then
				Search.jumps = Search.jumps + 1
				local ends = scratchBig and jumpNear[cont]
				local near = ends and ends[id]
				if not near then
					near = NodesNear(cont, id[1], id[2], JUMP)
					if scratchBig then
						ends = ends or {}
						jumpNear[cont] = ends
						ends[id] = near
					end
				end
				for k, d in pairs(near) do
					local o = g[k]
					if o ~= id and Links.Get(id, k) == nil then
						Relax(o, cont, d / WALK * JUMP_COST)
					end
				end
			end
			ex = nodeExtra[id]
		else
			ex = extra[id]
		end
		if ex then
			local bt = boatOf[id]
			for other, cost in pairs(ex) do
				if bt and other == bt.to then
					cost = Search.BoatPrice(bt, sBase, sK) or cost   -- (2.1.119: the wait for the boat you can catch)
				elseif bt and bt.on and other == bt.thru then
					cost = Search.BoatPrice(bt, sBase, sK, bt.on)
				end
				RelaxId(other, cost)
			end
		end
	end

	-- Walk back from the goal; graph nodes are "c|key" in the points, as ever.
	local function Path()
		local ids, gs = {}, {}
		local id = "G"
		while id do
			gs[#ids + 1] = gScore[id]
			if type(id) == "table" then
				local key = KeyOf(id[1], id[2])
				local name
				for c, g in pairs(live.graphs) do
					if g[key] == id then
						name = c .. "|" .. key
						break
					elseif g["u" .. key] == id then
						name = c .. "|u" .. key   -- (route-ground: an underground capital's street node, AddNode's `under`)
						break
					end
				end
				ids[#ids + 1] = name or "?"
			else
				ids[#ids + 1] = id
			end
			id = from[id]
		end
		for i = 1, math.floor(#ids / 2) do
			ids[i], ids[#ids + 1 - i] = ids[#ids + 1 - i], ids[i]
			gs[i], gs[#ids + 1 - i] = gs[#ids + 1 - i], gs[i]
		end
		local points = {}
		local laidPaths = Search.gridPaths
		for i, nid in ipairs(ids) do
			local cont, x, y = Position(nid)
			if cont then
				local prev = ids[i - 1]
				-- (0.25.0) a grid leg's bends laid in (Search.GridLegs): out of the start, or into a goal, their
				-- prices so far by their yards along the leg
				local laid = prev and (prev == "S" and laidPaths.S and laidPaths.S[nid]
					or goals.of[nid] and laidPaths[nid] and laidPaths[nid][prev]) or nil
				local p0 = points[#points]
				if laid and p0 and #laid > 0 then
					local m, seq = #laid / 2, {}
					for k = 1, m do
						local j = prev == "S" and k or (m + 1 - k)
						seq[#seq + 1], seq[#seq + 2] = laid[j * 2 - 1], laid[j * 2]
					end
					local total, px, py = 0, p0[2], p0[3]
					for k = 1, #seq, 2 do
						total, px, py = total + Dist(px, py, seq[k], seq[k + 1]), seq[k], seq[k + 1]
					end
					total = total + Dist(px, py, x, y)
					local g0, g1, run = gs[i - 1] or 0, gs[i] or 0, 0
					px, py = p0[2], p0[3]
					for k = 1, #seq, 2 do
						run, px, py = run + Dist(px, py, seq[k], seq[k + 1]), seq[k], seq[k + 1]
						points[#points + 1] = { cont, px, py, "ground", nil, g0 + (g1 - g0) * (total > 0 and run / total or 0) }
					end
				end
				local kind = "road"
				local hubNow, hubPrev = nid:sub(1, 1), prev and prev:sub(1, 1)
				local isHubNow = hubNow == "D" or hubNow == "T" or hubNow == "J"
				local isHubPrev = hubPrev == "D" or hubPrev == "T" or hubPrev == "J"
				if not prev or nid == "G" or prev == "S" or isHubNow or isHubPrev then
					kind = "guess"
				elseif prev then
					local pc, pk = prev:match("^(%d+)|(.+)$")
					local _, nk = nid:match("^(%d+)|(.+)$")
					local pnode = pc and live.graphs[tonumber(pc)] and live.graphs[tonumber(pc)][pk]
					local cost = pnode and nk and Links.Get(pnode, nk)
					if pnode and nk and cost == nil then
						kind = "guess"
					elseif type(cost) == "number" and IsFlight(Dist(pnode[1], pnode[2], x, y), cost) then
						-- (2.1.119; the user: "its showing a normal navigation line for a fly point" -- Auberdine to
						-- Astranaar, once flown) a flight the graph learned (a landing, a flight master's map) is
						-- flown, drawn and followed as one, not walked
						kind = "flight"
					end
				end
				if isHubPrev and isHubNow then
					kind = hubPrev == "T" and "flight" or "boat"
				end
				if laid then
					kind = "ground"   -- (the grid's own way: walkable)
				end
				local port = prev == "S" and hubNow == "J" and Search.ports[nid] or nil
				if port then
					kind = "port"   -- (2.1.128: a Hearthstone or a teleport, M.Ports)
				end
				points[#points + 1] = { cont, x, y, kind, nid, gs[i], port }   -- (0.25.0: [6] the price so far: Search.Smooth)
			end
		end
		return points, gScore.G
	end

	-- The search from the start to Begin's goals: until the one goal ("G")
	-- is reached, or every goal of a pricing is (`single` false: each one's
	-- cost then in gScore, the goals never expanded -- a way through one to
	-- another is not the way the player walks to that one), or none can be
	-- any more. Every EVERY nodes it may hand over to the next frame
	-- (Search.Yield: only inside a job). How it ended: "found", "none" (no
	-- way), "big" (past MOST nodes, or MOST_CROSS to another continent), "cap" (a pricing's other goals cost
	-- more than PRICE_CAP times the cheapest's and PRICE_EXTRA seconds: no
	-- choice, whatever they cost)
	-- (2.1.119) the searches' work, for /route stats and the bench: nodes opened, walks run
	function Search.Count(expanded)
		Search.expanded = (Search.expanded or 0) + expanded
		Search.walks = (Search.walks or 0) + 1
		Search.opened = expanded
	end

	local function Walk(scont, single)
		gScore.S = 0
		Push("S", Heuristic("S"), scont)
		-- (0.25.0) the graph node nearest each goal it reached, and its yards: Search.nearNode[i], Search.nearD[i]
		local nearNodes, nearYards = Search.nearNode, Search.nearD
		for i = #nearYards, 1, -1 do
			nearNodes[i], nearYards[i] = nil, nil
		end
		for i = 1, goals.n do
			nearYards[i] = math.huge
		end
		local expanded, settled, cap = 0, 0, nil
		local ended
		local most = Search.MOST
		for i = 1, goals.n do
			if goals.cont[i] ~= scont then
				most = Search.MOST_CROSS
			end
		end
		while true do
			local id, cont, f = Pop()
			if not id then
				ended = "none"
				break
			end
			if single then
				if id == "G" then
					ended = "found"
					break
				end
			elseif cap and f > cap then
				ended = "cap"
				break
			end
			if not closed[id] then
				closed[id] = true
				if not single and goals.of[id] then
					settled = settled + 1
					-- (2.1.128: a meeting place's pricing wants every place's price, M.Meet: no cap)
					if not cap and not (Search.running and Search.running.noCap) then
						cap = gScore[id] * Search.PRICE_CAP + Search.PRICE_EXTRA
					end
					if settled >= goals.n then
						ended = "found"
						break
					end
				else
					expanded = expanded + 1
					if expanded > most then
						scratchBig = true
						Search.Count(expanded)
						return "big"
					end
					if type(id) == "table" then
						for i = 1, goals.n do
							if cont == goals.cont[i] then
								local d = Dist(id[1], id[2], goals.x[i], goals.y[i])
								if d < nearYards[i] then
									nearNodes[i], nearYards[i] = id, d
								end
							end
						end
					end
					Expand(id, cont)
					if expanded % Search.EVERY == 0 then
						Search.Yield()
					end
				end
			end
		end
		scratchBig = scratchBig or expanded > SCRATCH_KEEP
		Search.Count(expanded)
		return ended
	end

	-- (1.2.3) The search to the one goal ("G"), or "none" at once when the goal is shut in (Search.ShutIn): what the
	-- search would have ended in, without walking the rest of the graph first (Search.shut says so; nothing near the
	-- goal was reached: the last resort finds its node itself, Search.ReachNear). FindRoute keeps no "no way between
	-- the two continents" for it (the goal's place is shut in, not its continent).
	-- (2.1.119, Pathfinding 2.0 Beta; the route bench, 2026-12-09: a goal out at sea walked 60,000 nodes, the most of
	-- a second, before its last resort) Whether the goal has no leg onto the graph nor a hub -- no link at all (no node
	-- within its legs' reach), or only the start's straight guess over unknown ground (STRAIGHT_COST): nothing could
	-- reach it but the guess, and every node cheaper than that was walked first. Shut in as Search.ShutIn's: the last
	-- resort's way to the node nearest it at once.
	function Search.Unlinked(gid, scont, sx, sy, gcont, gx, gy)
		if not (M.db and M.db.pathfinding2) or scont ~= gcont then
			return false
		end
		local ex = extra[gid]
		if not ex then
			return true   -- (the grid's own way is still tried after: a swim off the coast, the bench's Westfall)
		end
		for other, cost in pairs(ex) do
			if other ~= "S" or cost < Dist(sx, sy, gx, gy) / WALK * STRAIGHT_COST * 0.99 then
				return false   -- (a leg, a hub, or the start's straight walk over known ground: a real way)
			end
		end
		return true
	end

	function Search.WalkOne(scont)
		Search.shut = Search.ShutIn("G") or Search.Unlinked("G", scont, pos.S and pos.S[2], pos.S and pos.S[3],
			pos.G and pos.G[1], pos.G and pos.G[2], pos.G and pos.G[3])
		if Search.shut then
			local nearNodes, nearYards = Search.nearNode, Search.nearD
			for i = #nearYards, 1, -1 do
				nearNodes[i], nearYards[i] = nil, nil
			end
			return "none"
		end
		return Walk(scont, true)
	end

	-- (2.1.128) The last ways for an end cut off from the roads beside a hub (a ledge, a nook between roots), asked only
	-- when a search found no way and a hub's leg through a wall was left out of it (HubLegPrice: Search.walled):
	-- Search.GuessLegs first, then that leg too. Without them a place that had a way loses it, and FindRoute keeps the
	-- whole continent as one with no way to it. True when one was found.
	function Search.CutOff(scont, sx, sy, hx, hy)
		if not Search.walled then
			return false
		end
		for _, way in ipairs(Search.LAST_WAYS) do
			Search.Yield(true)
			Search.islandLegs, Search.lastWay = true, way
			Begin(scont, sx, sy, hx, hy)
			Search.islandLegs, Search.lastWay = nil, nil
			if Search.WalkOne(scont) == "found" then
				return true
			end
		end
		return false
	end

	-- (1.2.3) A shut-in goal's last resort, as a failed search's (FindRoute: the way to the graph's node nearest the
	-- goal, the rest a guess): the node nearest the goal that the start reaches. Called after FindRoute's search with
	-- the island legs (Search.islandLegs), so its searches have them too.
	-- * A start shut in itself: walked out as ever (a small piece: quick), its nearest node to the goal taken.
	-- * Else the nodes round the goal outside its own piece, within the first of REACH_YD that has any, nearest first,
	--   each searched for in turn (REACH_TRIES in all): the first found is it. One shut in itself rules its whole piece
	--   out at once; none found within REACH_TRIES: walked out as ever.
	-- A goal on another continent (a dungeon's door): within REACH_CROSS only, never walked out.
	-- Its way in left in from / gScore, Search.nearNode / nearD set as Walk sets them, "G" back at the goal. nil: none.
	function Search.ReachNear(scont, sx, sy, gcont, gx, gy, hx, hy)
		local g = live.graphs[gcont]
		local list, yards, skip = Search.reachNode, Search.reachD, Search.reachSkip
		wipe(skip)
		for node in pairs(Search.probeSeen) do
			skip[node] = true   -- (the goal's own piece: Search.ShutIn's, the goal's the last asked)
		end
		local island = Build.islands and (Build.islands[scont] or Build.islands[gcont]) and true or nil
		local near, tries = nil, 0
		if not Search.ShutIn("S") then
			-- (wider until one is found: a goal amid side pieces)
			for _, reach in ipairs(scont == gcont and Search.REACH_YD or Search.REACH_CROSS) do
				local n, m = NearList(gcont, gx, gy, reach), 0
				for i = 1, n do
					local node = g and g[nearKey[i]]
					if node and not skip[node] then
						m = m + 1
						list[m], yards[m] = node, nearD[i]
					end
				end
				for i = #list, m + 1, -1 do
					list[i], yards[i] = nil, nil
				end
				for t = 1, m do
					if near or tries >= Search.REACH_TRIES then
						break
					end
					local k   -- (the nearest of the rest not ruled out: a selection)
					for j = t, m do
						if not skip[list[j]] and (not k or yards[j] < yards[k]) then
							k = j
						end
					end
					if not k then
						break
					end
					list[t], list[k], yards[t], yards[k] = list[k], list[t], yards[k], yards[t]
					local c = list[t]
					tries = tries + 1
					ClearGoals()
					SetGoal(1, "G", gcont, c[1], c[2])
					goals.n = 1
					Search.islandLegs = island
					Begin(scont, sx, sy, hx, hy)
					Search.islandLegs = nil
					local ended = Search.WalkOne(scont)
					if ended == "found" then
						local via = from.G
						near = (closed[c] and c) or (type(via) == "table" and closed[via] and via) or nil
					elseif Search.shut then
						for node in pairs(Search.probeSeen) do
							skip[node] = true   -- (that piece shut in: none of it)
						end
					end
					skip[c] = true
				end
				if near or tries >= Search.REACH_TRIES then
					break
				end
			end
		end
		ClearGoals()
		SetGoal(1, "G", gcont, gx, gy)
		goals.n = 1
		local nearNodes, nearYards = Search.nearNode, Search.nearD
		if not near and scont ~= gcont then
			return nil
		end
		if not near then
			-- (walked out toward the goal as a failed search ever was, its nearest node reached)
			Search.islandLegs = island
			Begin(scont, sx, sy, hx, hy)
			Search.islandLegs = nil
			Walk(scont, true)
			Search.shut = true
			return nearNodes[1]
		end
		SetPos("G", gcont, gx, gy)
		Search.gridPaths.G = nil   -- (the bends of the node's own legs, not the goal's)
		Search.shut = true
		for i = #nearYards, 1, -1 do
			nearNodes[i], nearYards[i] = nil, nil
		end
		nearNodes[1], nearYards[1] = near, Dist(near[1], near[2], gx, gy)
		return near
	end

	local function Searched()
		Search.runs = Search.runs + 1
		lastSearch = GetTime()
		if not releaseQueued then
			releaseQueued = true
			C_Timer.After(SCRATCH_IDLE_BIG, ReleaseIfIdle)
		end
	end

	-- (0.25.0, the navigation smoothed; the user, 2026-10-20: "sometimes it just spins me around, and does not take
	-- shortcuts into consideration even tho we have the data for walkable terrain") The way found runs node to node:
	-- back to a road node behind the player, along every bend of a road, zigzag over the ground's lattice. It is
	-- pulled straight: from each point kept, to the farthest point ahead the walk grid shows a straight walk to
	-- (Ground.Walk), when that cut is quicker (Ground.Price against the way's own price between them) or keeps within
	-- HUG yards of the points it leaves out (the road's own wiggle). Never past a dock or a flight point, a boat or a
	-- flight, another continent or SMOOTH_MAX yards, never where no grid is, and never in a capital: the grid sees no
	-- building or city wall (Tools/trace_roads.py leaves its ground out for the same reason). A stretch over ground
	-- the grid shows walkable is "ground", drawn as a road.
	-- The capitals' rects in continent yards ([cont] = { x0, x1, y0, y1, ... }), kept; while one of the maps could
	-- not be measured (its map not known yet, or not on this client) asked again every CITY_RETRY seconds at most
	function Search.InCity(cont, x, y)
		local list = Search.cities[cont]
		if not list or (list.retryAt and GetTime() >= list.retryAt) then
			list = {}
			-- (route-ground) an edge grid sees the open cities' streets, walls and canals as they are: only the cities
			-- under the ground (their streets are not its highest floor) stay shut to its ways
			local grid0 = M.Ground.grids[cont]
			local under = grid0 and grid0.edges
			for _, mapID in ipairs(Search.CITY_MAPS) do
				if not under or Search.UNDER[mapID] then
					local c0, x0, y0 = ToYards(mapID, 0, 0)
					local c1, x1, y1 = ToYards(mapID, 1, 1)
					if c0 and c1 then
						if c0 == cont and c1 == cont then
							list[#list + 1], list[#list + 2] = math.min(x0, x1), math.max(x0, x1)
							list[#list + 1], list[#list + 2] = math.min(y0, y1), math.max(y0, y1)
						end
					else
						list.retryAt = GetTime() + Search.CITY_RETRY
					end
				end
			end
			-- (and the capitals' own rects as the client's map table has them, in the companion's yards, scaled as its
			-- walk grid: a map not measured here still keeps its city out of the grid's ways)
			local grid, rects = M.Ground.grids[cont], (under and Search.CAPITALS_UNDER or Search.CAPITALS)[cont]
			for i = 1, grid and rects and #rects or 0, 4 do
				list[#list + 1], list[#list + 2] = rects[i] * grid.sx, rects[i + 1] * grid.sx
				list[#list + 1], list[#list + 2] = rects[i + 2] * grid.sy, rects[i + 3] * grid.sy
			end
			Search.cities[cont] = list
		end
		for i = 1, #list, 4 do
			if x >= list[i] and x <= list[i + 1] and y >= list[i + 2] and y <= list[i + 3] then
				return true
			end
		end
		return false
	end
	M.Towns.InCity = Search.InCity   -- (a capital's wider ring: M.Towns)
	Search.CITY_MAPS = { 1453, 1455, 1457, 1454, 1456, 1458 }   -- (RouteRecorder's: the cities whose streets were walked)
	Search.UNDER = { [1455] = true, [1458] = true }   -- (route-ground) Ironforge, the Undercity: under the ground
	-- (route-ground) the layer of each end of the search running (LinkPoint): [id] = true, false or nil; and the one
	-- NearList keeps to while a point's legs are found
	Search.layer = {}
	Search.want = nil
	-- a map's layer: true for an underground capital's own map (the game names it while the player walks its
	-- streets; over them -- the Ruins of Lordaeron, Dun Morogh's mountain -- the zone's), false for any other, nil
	-- without one
	function Search.UnderMap(mapID)
		if not mapID then
			return nil
		end
		return Search.UNDER[mapID] or false
	end
	-- (2.1.128) the layer of a place its map names: a dig's by the zone (M.Ground.DIGS; the continent's map says
	-- nothing of it), any other by its map
	function Search.LayerAt(mapID, cont, x, y)
		local dig = cont and M.Ground.Dig(cont, x, y)
		if dig then
			if not mapID or mapID == cont then
				return nil
			end
			return mapID == dig.map
		end
		return Search.UnderMap(mapID)
	end
	-- whether an end of a search is on one of a dig's two floors: the walk grid there is the mountain over them
	function Search.InDig(layer, cont, x, y)
		return layer ~= nil and M.Ground.Dig(cont, x, y) ~= nil
	end
	-- (2.1.128) a destination's layer: its map's, but the continent's map says nothing of the floor over the Undercity
	-- or Ironforge (nil), and one first named on such a capital's own map stays on its streets (`streets`: the game
	-- names a pin again on the zone's or the continent's map, ReadWaypoint)
	function Search.GoalLayer(d)
		if d.streets then
			return true
		end
		if M.Ground.Dig(d.cont, d.x, d.y) then
			local floor = Search.LayerAt(d.mapID, d.cont, d.x, d.y)
			if floor == nil then
				floor = d.floor   -- (named again on the continent's map: ReadWaypoint)
			end
			return floor
		end
		if d.mapID == d.cont and Search.UnderAt(d.cont, d.x, d.y) then
			return nil
		end
		return Search.UnderMap(d.mapID)
	end
	-- whether a hub at (x, y) is on an underground capital's streets: inside one's rect (true), else nil
	function Search.UnderAt(cont, x, y)
		local grid, rects = M.Ground.grids[cont], Search.CAPITALS_UNDER[cont]
		if not (grid and rects) then
			return nil
		end
		for i = 1, #rects, 4 do
			if x >= rects[i] * grid.sx and x <= rects[i + 1] * grid.sx and y >= rects[i + 2] * grid.sy
				and y <= rects[i + 3] * grid.sy then
				return true
			end
		end
		return nil
	end
	-- their rects (yards east from, to; south from, to) in the companion's yards, from the client's UiMapAssignment
	-- (build 1.60.1.70338, each map's first region): Stormwind, Ironforge, the Undercity; Orgrimmar, Thunder Bluff,
	-- Darnassus
	Search.CAPITALS = {
		[1415] = { 14277.1, 16014.6, 15462.4, 16620.8, 16713.6, 17504.2, 12035.8, 12563.4,
			15126.8, 16086.2, 5588.7, 6228.8 },
		[1414] = { 20747.2, 22149.8, 10526.0, 11461.4, 16549.9, 17593.7, 13649.9, 14345.7,
			14128.2, 15186.6, 2561.6, 3267.3 },
	}
	-- (route-ground) the same for an edge grid: Ironforge and the Undercity
	Search.CAPITALS_UNDER = { [1415] = { 16713.6, 17504.2, 12035.8, 12563.4, 15126.8, 16086.2, 5588.7, 6228.8 } }

	-- (0.25.0, the user's Thunder Bluff: the way went straight up a rise's cliff, past the elevator) whether a straight
	-- line from (x0, y0) to (x1, y1) touches a capital (asked every CITY_STEP yards, both ends too): the grid knows
	-- no elevator, building or city wall, so no straight line of its making goes in, out or through one
	function Search.CrossesCity(cont, x0, y0, x1, y1)
		local list = Search.cities[cont]
		if list and #list == 0 and not list.retryAt then
			return false   -- (none on this continent)
		end
		local n = math.max(1, math.ceil(Dist(x0, y0, x1, y1) / Search.CITY_STEP))
		for i = 0, n do
			local t = i / n
			if Search.InCity(cont, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t) then
				return true
			end
		end
		return false
	end
	Search.CITY_STEP = 40
	Search.CITY_RETRY = 30
	-- (1.0) a straight leg of NEAR yards or less, from the start to a hub or a goal, is taken whatever the walk grid
	-- or the capitals say: the player beside the flight master or the quest giver, whose cells are often its
	-- building's (the Thunder Bluff way that climbed a rise was a long one). The smoothing's cuts stay as they are.
	Search.NEAR = 25

	-- the points between i and j all within HUG yards of the straight line from i to j
	function Search.Hugs(points, i, j)
		local a, b = points[i], points[j]
		local ax, ay, dx, dy = a[2], a[3], b[2] - a[2], b[3] - a[3]
		local len2 = dx * dx + dy * dy
		local hug = Search.HUG
		for k = i + 1, j - 1 do
			local p = points[k]
			local t = len2 > 0 and ((p[2] - ax) * dx + (p[3] - ay) * dy) / len2 or 0
			t = t < 0 and 0 or (t > 1 and 1 or t)
			if Dist(p[2], p[3], ax + dx * t, ay + dy * t) > hug then
				return false
			end
		end
		return true
	end

	-- a dock's or a flight point's place on the way: never cut past
	local function Hub(p)
		local c = type(p[5]) == "string" and p[5]:sub(1, 1)
		return c == "D" or c == "T" or c == "J"
	end

	-- the cut from point i straight to point j: its price and, for a shortcut off the way, "ground"; or nil (a
	-- capital at its end, a wall on it, or dearer than the way between them). `was`: the points' prices so far on
	-- the way as found. A cut within HUG yards of the points it leaves out follows the way itself (the road's
	-- wiggle): it is not asked of the grid -- the grid's rows, decoded as they are crossed, were most of the time
	-- (route-ground) whether a point of a way is on an underground capital's streets: a node of theirs (AddNode's
	-- `under`: "u" before its cell), or the start or a goal asked as on them (Search.layer)
	function Search.OnUnder(p)
		local nid = p[5]
		if type(nid) ~= "string" then
			return false
		end
		if nid == "S" or goals.of[nid] then
			return Search.layer[nid] == true
		end
		return nid:find("|u", 1, true) ~= nil
	end

	function Search.Cut(points, was, i, j)
		local a, b = points[i], points[j]
		local cont = a[1]
		local along = was[j] - was[i]
		if Search.OnUnder(a) then
			-- (route-ground) along an underground capital's streets: over their own grid, both ends on them
			if not Search.OnUnder(b) then
				return nil
			end
			local d = Dist(a[2], a[3], b[2], b[3])
			local hugs = Search.Hugs(points, i, j)
			if not hugs and M.Ground.Price(d, 0) >= along - 0.5 then
				return nil
			end
			if M.Ground.ClearUnder(cont, a[2], a[3], b[2], b[3]) ~= true then
				return nil
			end
			if hugs then
				return along
			end
			return M.Ground.Price(d, 0), "ground"
		end
		if Search.OnUnder(b) or M.Ground.Dig(cont, a[2], a[3]) or M.Ground.Dig(cont, b[2], b[3])
			or Search.CrossesCity(cont, a[2], a[3], b[2], b[3]) then
			return nil
		end
		if Search.Hugs(points, i, j) then
			-- (route-ground) on an edge grid a hug is asked too: the navmesh graph's corners stand at a cliff's or a
			-- wall's very corner, and a cut a few yards inside one goes through it
			local grid = M.Ground.grids[cont]
			if grid and grid.edges and M.Ground.Clear(cont, a[2], a[3], b[2], b[3]) == false then
				return nil
			end
			return along
		end
		-- (none swum is the least it can cost: a cut no quicker even so is not asked of the grid)
		local d = Dist(a[2], a[3], b[2], b[3])
		if M.Ground.Price(d, 0) >= along - 0.5 then
			return nil
		end
		local swum = M.Ground.Walk(cont, a[2], a[3], b[2], b[3])
		Search.Yield()
		if not swum then
			return nil
		end
		local straight = M.Ground.Price(d, swum)
		if straight < along - 0.5 then
			return straight, "ground"
		end
		return nil
	end

	function Search.Smooth(points, cost)
		Search.Yield()   -- (2.1.119: the way's own building done in that slice: its smoothing in the next)
		local n = points and #points or 0
		if n < 3 or not cost then
			return points, cost
		end
		local G = M.Ground
		local was = {}   -- each point's price so far on the way as found
		for k = 1, n do
			was[k] = points[k][6]
			if not was[k] then
				return points, cost   -- (a point with no price: the way as found)
			end
		end
		local out, total = { points[1] }, 0
		points[1][6] = 0
		local i = 1
		while i < n do
			local a = points[i]
			local cont = a[1]
			local best, price, kind = i + 1, was[i + 1] - was[i], nil
			if G.Has(cont) and (not Search.InCity(cont, a[2], a[3]) or Search.OnUnder(a)) then
				-- how far a cut may reach: the last point before another continent, a boat or a flight, a dock or a
				-- flight point passed, or SMOOTH_MAX yards
				local last = i + 1
				for j = i + 2, math.min(n, i + Search.SMOOTH_SPAN) do
					local b = points[j]
					if b[1] ~= cont or b[4] == "boat" or b[4] == "flight" or b[4] == "port" or Hub(points[j - 1])
						or Dist(a[2], a[3], b[2], b[3]) > Search.SMOOTH_MAX then
						break
					end
					last = j
				end
				-- the farthest cut in a few checks (a straight walk mostly holds up to some point and fails past it):
				-- the first that works among the next few points, steps doubled while they work, then halved back
				-- between the last that worked and the first that did not
				local lo, hi = nil, last + 1
				for j = i + 2, math.min(last, i + Search.SMOOTH_FIRST) do
					local c, k = Search.Cut(points, was, i, j)
					if c then
						lo, price, kind = j, c, k
						break
					end
				end
				if lo then
					local step = 1
					while lo < last do
						local j = math.min(lo + step, last)
						local c, k = Search.Cut(points, was, i, j)
						if not c then
							hi = j
							break
						end
						lo, price, kind = j, c, k
						step = step * 2
					end
					while hi - lo > 1 do
						local mid = math.floor((lo + hi) / 2)
						local c, k = Search.Cut(points, was, i, mid)
						if c then
							lo, price, kind = mid, c, k
						else
							hi = mid
						end
					end
					best = lo
				end
			end
			local b = points[best]
			if best > i + 1 then
				b[4] = kind or b[4]
				Search.smoothed = Search.smoothed + best - i - 1
			elseif b[4] == "guess" and b[1] == cont and G.Walk(cont, a[2], a[3], b[2], b[3]) then
				b[4] = "ground"   -- (a leg or a jump the grid shows walkable: no guess)
			end
			total = total + price
			b[6] = total
			out[#out + 1] = b
			i = best
		end
		return out, total
	end

	-- Route from (scont, sx, sy) to (gcont, gx, gy): a list of { cont, x, y, kind }
	-- points and the total cost in seconds, or nil. (0.25.0: a third, the search's own
	-- price before the way was pulled straight: what a pricing gives for the place)
	-- (route-ground) sUnder, gUnder: whether the start and the goal are on an underground capital's streets (true),
	-- above or away from them (false) or not known (nil): Search.UnderMap of their maps
	FindRoute = function(scont, sx, sy, gcont, gx, gy, hx, hy, sUnder, gUnder)
		-- (2.1.128) an end in Ironforge is on its streets whatever its map says
		sUnder = M.Ground.OnStreets(scont, sx, sy, true) or sUnder
		gUnder = M.Ground.OnStreets(gcont, gx, gy, true) or gUnder
		Search.layer.S, Search.layer.G = sUnder, gUnder
		Search.Scale()   -- (2.1.119: the speeds and the danger, for the grid searches too)
		-- the character's own flight points, read before the memo below (the
		-- first read counts as a hub change); the world map's list only while
		-- there are none, as in IsTaxiUsable
		if not next(CharFlights()) then
			RefreshDiscovered()
		end
		-- (memory audit, 2026-09-24) The start is linked to every dock and
		-- flight point of its continent and the goal to every one of its own,
		-- so whether another continent can be reached at all does not hang on
		-- where the two ends are on them: a search that found no way is not
		-- run again until the hubs or a third continent's paths change.
		local others
		if scont ~= gcont then
			others = edits.all - (edits.conts[scont] or 0) - (edits.conts[gcont] or 0)
			local memo = failed[scont] and failed[scont][gcont]
			if memo and memo[1] == edits.hubs and memo[2] == others then
				return nil
			end
		end
		Searched()
		ClearGoals()
		SetGoal(1, "G", gcont, gx, gy)
		goals.n = 1
		Search.walled, Search.lastWay = nil, nil   -- (a search dropped half way may have left it set)
		Begin(scont, sx, sy, hx, hy)
		local ended = Search.WalkOne(scont)
		if ended == "none" and M.Ground.under[scont] and (sUnder ~= nil or gUnder ~= nil) then
			-- (route-ground) no way from the ends' own floors (a start off the streets its map names, its only leg
			-- the crumb just learned under it): from either floor
			Search.layer.S, Search.layer.G = nil, nil
			Search.Yield(true)
			Begin(scont, sx, sy, hx, hy)
			ended = Search.WalkOne(scont)
		end
		-- (route-ground) both ends on an underground capital's streets: their own grid for the grid's ways below
		local under = sUnder == true and gUnder == true and scont == gcont and M.Ground.UnderGrid(scont, sx, sy)
		under = under and under == M.Ground.UnderGrid(gcont, gx, gy) and under or nil
		if ended ~= "found" then
			-- (0.25.0) no way on the graph: the grid's own, where the ground is known
			if scont == gcont and M.Ground.Has(scont) and not Search.InDig(sUnder, scont, sx, sy)
				and not Search.InDig(gUnder, gcont, gx, gy) then
				local points, cost = Search.GridRoute(scont, sx, sy, gx, gy, under)
				if points then
					local smooth, price = Search.Smooth(points, cost)
					return smooth, price, cost
				end
			end
			-- (route-ground) no way on the graph nor over the grid: an end's legs may all land on a side piece --
			-- its way to the rest over the grid too (LinkPointOn)
			if ended == "none" and M.Ground.Has(scont) and Build.islands and Build.islands[scont] then
				Search.Yield(true)
				Search.islandLegs = true
				Begin(scont, sx, sy, hx, hy)
				Search.islandLegs = nil
				ended = Search.WalkOne(scont)
			end
			if scont ~= gcont and ended == "none" then
				if Search.CutOff(scont, sx, sy, hx, hy) then
					ended = "found"
				elseif Search.APPROACH and Search.shut then
					local near = Search.ReachNear(scont, sx, sy, gcont, gx, gy, hx, hy)
					if near then
						from.G = near
						gScore.G = (gScore[near] or 0) + Search.nearD[1] / WALK * STRAIGHT_COST
						ended = "found"
					end
				end
			end
		end
		if ended ~= "found" then
			if scont == gcont and M.Ground.Has(scont) then
				-- (0.25.0, the route bench) a goal the known ground does not reach (a ledge, a plateau, a place only
				-- a building's stairs lead to): the way to the graph's node nearest it, the rest a guess -- it was the
				-- straight line from the player, or a dock's far detour
				-- (2.1.128) a guess longer than a leg may be, past a hub's leg left out: Search.CutOff's ways first, then
				-- this one with that leg too
				local walled = Search.walled
				for try = 1, walled and 2 or 1 do
					Search.lastWay = try == 2 and "hubs" or nil
					local near = Search.APPROACH and Search.nearNode[1]
					if Search.APPROACH and Search.shut then
						-- (1.2.3) the goal shut in: no search walked toward it, so the node nearest it that the start reaches
						-- is found by searches of its own
						near = Search.ReachNear(scont, sx, sy, gcont, gx, gy, hx, hy)
					end
					Search.lastWay = nil
					if near and Search.nearD[1] < Dist(sx, sy, gx, gy) - 20
						and (try == 2 or not walled or Search.nearD[1] <= OFFROAD) then
						from.G = near
						gScore.G = (gScore[near] or 0) + Search.nearD[1] / WALK * STRAIGHT_COST
						local way, wcost = Path()
						local smooth, price = Search.Smooth(way, wcost)
						return smooth, price, wcost
					end
					if try == 1 and Search.CutOff(scont, sx, sy, hx, hy) then
						ended = "found"
						break
					end
				end
			end
		end
		if ended ~= "found" then
			-- (1.2.3, the route bench: one start on a shut-in piece of the graph kept every later route to that continent
			-- from being looked for, from anywhere) kept only when neither end is shut in: then the continents are
			-- (2.1.128) nor for a start with next to nothing linked to it (out at sea), nor once the goal's continent was
			-- reached: the way there exists
			if ended == "none" and others and not Search.shut and not Search.ShutIn("S")
				and Search.opened >= Search.OPENED_MEMO and Search.nearD[1] == math.huge then
				failed[scont] = failed[scont] or {}
				failed[scont][gcont] = { edits.hubs, others }
			end
			return nil
		end
		-- (0.25.0) the way pulled straight and its price; the search's own price third (a pricing's, Search.Price)
		local points, cost = Path()
		local smooth, price = Search.Smooth(points, cost)
		-- (0.25.0, the route bench) the graph's way much dearer than a straight walk: the grid's own way is tried
		-- too, and taken when clearly quicker (the roads and the ground's lattice miss a pass the grid knows)
		if scont == gcont and M.Ground.Has(scont) and price then
			local d = Dist(sx, sy, gx, gy)
			local grid = M.Ground.grids[scont]
			if d <= (grid.edges and Search.HYBRID_MAX_EDGES or Search.HYBRID_MAX)
				and not Search.InDig(sUnder, scont, sx, sy) and not Search.InDig(gUnder, gcont, gx, gy)
				and price > M.Ground.Price(d, 0) * Search.HYBRID_OVER then
				local gp, gc = Search.GridRoute(scont, sx, sy, gx, gy, under)
				if gp then
					local gsmooth, gprice = Search.Smooth(gp, gc)
					if gprice and gprice <= price * Search.HYBRID_WIN then
						Search.hybridWins = Search.hybridWins + 1
						return gsmooth, gprice, cost
					end
				end
			end
		end
		return smooth, price, cost
	end

	-- (0.17.1) What each of `places` ({ cont, x, y } each) costs from
	-- (scont, sx, sy), in seconds, in ONE search (it was one search a place:
	-- the tracked quest's pick ran three, Services' nearest six): out[i] its
	-- cost, nil where the search did not reach it. True when the ones not
	-- reached have no way it could find (it ran out of graph, or past MOST
	-- nodes, where FindRoute gave none either), false when it stopped at the
	-- cap (Walk's "cap").
	-- (route-ground) sUnder: the start's layer, as FindRoute's; a place's own its fourth ({ cont, x, y, under })
	-- (1.2.3) pick: only the cheapest is wanted (M:Cheapest), so a place past the cap by its straight walk is not
	-- walked over the grid
	function Search.Price(scont, sx, sy, places, out, sUnder, pick)
		if not next(CharFlights()) then
			RefreshDiscovered()
		end
		local n = #places
		sUnder = M.Ground.OnStreets(scont, sx, sy, true) or sUnder   -- (as FindRoute)
		Search.layer.S = sUnder
		for i = 1, n do
			out[i] = nil
			local p = places[i]
			Search.layer[GoalId(i)] = M.Ground.OnStreets(p[1], p[2], p[3], true) or p[4]
		end
		if n == 0 then
			return true
		end
		Searched()
		ClearGoals()
		for i = 1, n do
			local p = places[i]
			SetGoal(i, GoalId(i), p[1], p[2], p[3])
		end
		goals.n = n
		Search.walled, Search.lastWay = nil, nil   -- (a search dropped half way may have left it set)
		Begin(scont, sx, sy)
		local ended = Walk(scont, false)
		for i = 1, n do
			local id = goals.id[i]
			out[i] = closed[id] and gScore[id] or nil
		end
		-- (route-ground) a place not reached asked again as FindRoute asks again (the same price either way): from
		-- either floor where the ends' own gave none; below, after the grid's own way, with an end's way off a side
		-- piece over the grid -- past the cap too (several places' search ends at it where one place's ends with
		-- none: v171/routefreeze's P3)
		local function Again(island, way)
			Search.Yield(true)
			Search.islandLegs, Search.lastWay = island, way
			Begin(scont, sx, sy)
			Search.islandLegs, Search.lastWay = nil, nil
			ended = Walk(scont, false)
			for i = 1, n do
				local id = goals.id[i]
				if out[i] == nil and closed[id] then
					out[i] = gScore[id]
				end
			end
		end
		local missed = false
		for i = 1, n do
			missed = missed or out[i] == nil
		end
		if missed and M.Ground.under[scont] then
			local layered = sUnder ~= nil
			for i = 1, n do
				layered = layered or Search.layer[GoalId(i)] ~= nil
				Search.layer[GoalId(i)] = nil
			end
			Search.layer.S = nil
			if layered then
				Again()
			end
		end
		-- (0.25.0) a place the graph did not reach, priced over the grid (as FindRoute routes it: Search.GridRoute;
		-- past the cap too -- a place the graph reaches only the long way round can be the nearest over the ground);
		-- and once the graph is walked out, as FindRoute does past that: to its node nearest the place, the rest a guess
		-- (route-ground) and between the two, as FindRoute: a place neither reached asked again with an end's way off
		-- a side piece over the grid
		if M.Ground.Has(scont) then
			-- (1.2.3, the user: "when i click on repair, it takes around good 5 seconds") for a pick, a place whose
			-- straight walk alone is past the cap (the cheapest so far x PRICE_CAP + PRICE_EXTRA) is not walked over
			-- the grid: no walk there is shorter than the straight line, so it is far dearer than the cheapest and has
			-- none, as one the search stopped short of. That walk ran to GRID_ROUTE_MAX cells for nothing: ~400 ms
			-- each of Auberdine's two far repairers, nine tenths of the pick
			local cheapest, far = nil, nil
			if pick then
				for i = 1, n do
					if out[i] and (not cheapest or out[i] < cheapest) then
						cheapest = out[i]
					end
				end
			end
			local left = false
			for i = 1, n do
				local p = places[i]
				if out[i] == nil and p[1] == scont then
					if cheapest and Dist(sx, sy, p[2], p[3]) / WALK > cheapest * Search.PRICE_CAP + Search.PRICE_EXTRA then
						far = far or {}
						far[i] = true
					else
						local _, price = Search.GridRoute(scont, sx, sy, p[2], p[3])
						out[i] = price
						left = left or price == nil
						if pick and price and (not cheapest or price < cheapest) then
							cheapest = price
						end
					end
				end
			end
			if left and Build.islands and Build.islands[scont] then
				Again(true)
			end
			for i = 1, n do
				local p = places[i]
				local near, nd = Search.nearNode[i], Search.nearD[i]
				if out[i] == nil and p[1] == scont and not (far and far[i]) and ended ~= "cap" and Search.APPROACH and near
					and nd < Dist(sx, sy, p[2], p[3]) - 20 then
					out[i] = (gScore[near] or 0) + nd / WALK * STRAIGHT_COST
				end
			end
		end
		-- (2.1.128) a place still without one, a hub's leg through a wall left out: Search.CutOff's last ways
		for _, way in ipairs(Search.walled and Search.LAST_WAYS or {}) do
			local left = false
			for i = 1, n do
				left = left or out[i] == nil
			end
			if left then
				Again(true, way)
			end
		end
		return ended ~= "cap"
	end

	-- (0.17.1) The jobs. A search runs in a coroutine of its own, one at a
	-- time (they share the working tables above), in a queue: the first is
	-- begun as it is asked for, in the asker's frame, and nearly always ends
	-- there; one that has used BUDGET ms of the frame hands over to the next
	-- (Search.Yield, between nodes and between hubs) and goes on there, from
	-- the seeker frame's OnUpdate, shown only while a job waits. A job is a
	-- table: kind "route" (scont, sx, sy, gcont, gx, gy, hx, hy -> points,
	-- cost) or "price" (scont, sx, sy, places, costs -> costs filled,
	-- exhausted), and done(job), called when it ends in a later frame. A
	-- stale job (asked for again since) is dropped unanswered; one whose graph
	-- was reset under it begins again (ForgetLearned).
	local OnSeek   -- the seeker frame's OnUpdate (Search.frame: made with the first job that waits for a frame)

	local function Clock()
		local f = debugprofilestop
		return f and f() or 0
	end

	-- (route-ground) `now`: hand over whatever the slice has used -- before a search asked again, whose wipe of the
	-- whole piece the first one walked is a slice's own
	M.Ground.Yield = function()
		Search.Yield()
	end
	function Search.Yield(now)
		local job = Search.running
		if job and coroutine.running() == job.co and (now or Clock() - Search.slice > Search.BUDGET) then
			coroutine.yield()
		end
	end

	local function Work(job)
		if job.kind == "price" then
			job.exhausted = Search.Price(job.scont, job.sx, job.sy, job.places, job.costs, job.sUnder, job.pick)
		else
			job.points, job.cost = FindRoute(job.scont, job.sx, job.sy, job.gcont, job.gx, job.gy, job.hx, job.hy,
				job.sUnder, job.gUnder)
		end
	end

	-- (2.1.119) the last searches' work, for /route stats: each one's kind, time spent in its slices, frames, nodes
	-- opened, grid searches, its answer and the Beta's state then
	Search.stats = { n = 0, at = 0, list = {} }
	local STATS_KEEP = 20
	local function Note(job)
		local st = Search.stats
		st.at = st.at % STATS_KEEP + 1
		st.n = math.min(STATS_KEEP, st.n + 1)
		st.list[st.at] = { kind = job.kind, ms = job.ms or 0, slices = job.slices or 0,
			opened = (Search.expanded or 0) - (job.e0 or 0), grids = (Search.gridRuns or 0) - (job.g0 or 0),
			found = job.kind == "price" or job.points ~= nil, cost = job.cost, k = Search.k or 1,
			beta = M.db and M.db.pathfinding2 and true or false }
	end

	-- one slice of a job: true when it has ended
	local function Slice(job)
		if not job.co then
			job.co = coroutine.create(Work)
			job.e0, job.g0, job.ms = Search.expanded or 0, Search.gridRuns or 0, 0
		end
		job.slices = (job.slices or 0) + 1   -- (1.2.3: the loading bar's measure, Search.CrossShare)
		local t0 = Clock()
		Search.running, Search.slice = job, t0
		local ok, err = coroutine.resume(job.co, job)
		Search.running = nil
		job.ms = job.ms + (Clock() - t0)
		if not ok then
			job.failed, job.ended = true, true   -- (never waited for again)
			MelloUI:Print("|cffff4040Error|r in module 'Route' (finding a way): %s", tostring(err))
			return true
		end
		local dead = coroutine.status(job.co) == "dead"
		if dead then
			Note(job)
		end
		return dead
	end

	-- /route stats: the last searches, newest first, and their sums
	function Search.Report()
		local st = Search.stats
		MelloUI:Print("Route: the last %d searches (Pathfinding 2.0 Beta now %s):", st.n,
			M.db and M.db.pathfinding2 and "on" or "off")
		local ms, opened = 0, 0
		for i = 0, st.n - 1 do
			local e = st.list[(st.at - 1 - i) % STATS_KEEP + 1]
			if e then
				ms, opened = ms + e.ms, opened + e.opened
				MelloUI:Print("  %s: %.1f ms over %d frames, %d nodes, %d grid searches, %s%s%s", e.kind or "route", e.ms,
					e.slices, e.opened, e.grids, e.found and "found" or "no way",
					e.cost and string.format(", price %.0f", e.cost) or "",
					(e.beta and string.format(", Beta on, speed x%.2f", e.k) or ", Beta off"))
			end
		end
		MelloUI:Print("  in all: %.1f ms, %d nodes. /route stats reset clears them.", ms, opened)
	end

	-- Search.Run(job) -> true when it has ended already (its answers in it);
	-- else its done(job) is called in the frame it ends
	function Search.Run(job)
		local q = Search.queue
		while q[1] and q[1].stale do
			table.remove(q, 1)   -- (asked for again since: the new one may begin now)
		end
		q[#q + 1] = job
		if #q == 1 and Slice(job) then
			table.remove(q, 1)
			return true
		end
		local seeker = Search.frame
		if not seeker then
			seeker = CreateFrame("Frame")
			Perf.SetScript(seeker, "OnUpdate", OnSeek)
			Search.frame = seeker
		end
		seeker:Show()
		return false
	end

	-- whether a search is under way (asked for, not ended)
	function Search.Busy()
		return #Search.queue > 0
	end

	-- fn run once no search is under way (M:WhenReady)
	function Search.After(fn)
		local list = Search.after
		list[#list + 1] = fn
	end

	local function Told(ok, err)
		if not ok then
			MelloUI:Print("|cffff4040Error|r in module 'Route' (after finding a way): %s", tostring(err))
		end
	end

	OnSeek = function()
		local q = Search.queue
		if not M.isEnabled then
			-- switched off meanwhile: nothing more found, nothing waits
			for i = 1, #q do
				q[i].stale, q[i].ended = true, true
			end
			wipe(q)
			wipe(Search.after)
			Search.repickDue = false
			Search.frame:Hide()
			Build.Loaded()   -- (the loading line, if it waited for this search: never held)
			Search.CrossTick()   -- (a route to another continent's: gone)
			Search.MapTick()
			return
		end
		local job = q[1]
		if job then
			if job.stale then
				table.remove(q, 1)   -- (begun or not: its working tables are wiped by the next one's Begin)
			elseif Slice(job) then
				table.remove(q, 1)
				if not job.failed and not job.stale and job.done then
					Told(pcall(job.done, job))
				end
			end
		end
		if #q == 0 then
			Search.frame:Hide()
			local after = Search.after
			if #after > 0 then
				Search.after = {}
				for i = 1, #after do
					Told(pcall(after[i]))
				end
			end
		end
		Search.CrossTick()   -- (1.2.3: a route to another continent's loading line: its bar moved, or full and gone)
		Search.MapTick()   -- (2.1.119: the map's "Calculating route..." line)
	end

	-- /route reset: the learned nodes go, with every link to them, and the
	-- links learned between two roads get the road's own cost back; the
	-- traced roads stay as they were merged (memory audit, 2026-09-24: the
	-- road data is let go once merged, so it is no longer merged in afresh)
	ForgetLearned = function()
		Build.reset = true   -- (2.1.102: the logout works every continent out again, LearnedOnly)
		for node, e in pairs(roadEdits) do
			for key, cost in pairs(e) do
				Links.Set(node, key, cost or nil)
			end
		end
		roadEdits = {}
		local roads = 0
		for _, g in pairs(live.graphs) do
			for key, node in pairs(g) do
				if not Links.IsRoad(node) then
					g[key] = nil
				end
			end
			for _, node in pairs(g) do
				roads = roads + 1
				Links.Prune(node, g)
			end
		end
		tracedNodes = roads
		buckets = nil
		wipe(hubNear)
		wipe(hubAt)
		wipe(hubLegs)
		wipe(failed)
		jumpNear = {}
		startLegs.edits = -1
		-- (0.17.1) a search waiting for its next frame begins again on the graph as it is now
		for _, job in ipairs(Search.queue) do
			job.co = nil
		end
	end
end

--------------------------------------------------------------------------------
-- Current route
--------------------------------------------------------------------------------

local route = nil        -- { points = {...}, cost = seconds, length = yards, dest = { cont, x, y } }
local destination = nil  -- { cont, x, y, mapID, mx, my, label }
-- The stand-in (see "Another continent"): the map pin on the dock where the
-- route leaves the player's continent while the destination is on another.
-- { cont, x, y, label, pin = { mapID, mx, my } given back, questID given back }
local standIn = nil
local crossContinent = false   -- the destination on another continent than the player
local StandIn = {}             -- its functions (Update, IsPin, GiveBackSaved, Drop), below
local lastPlan = 0
local offRoute = false   -- the player is farther than OFF_ROUTE from the path (see FollowRoute)
local offRouteSince = nil   -- when the player left the path (GetTime), nil while on it
local OFF_ROUTE_SECONDS = 2    -- off the path this long before a new route is planned (FollowRoute's OFF_ROUTE yards)
local REPLAN_SECONDS = 30      -- a followed route is refreshed this often at most

-- The player's heading: the direction of the last few yards walked, nil
-- while standing (noted as the route is followed: FollowRoute). Read by the
-- planner (a start link that points back the way the player came costs
-- more).
local headTrail = {}   -- the last positions { t, cont, x, y }
local headSpare = {}   -- (2.1.119: the ones let go, used again -- a new table each few ticks while moving was garbage)
local HEAD_YARDS = 4

local function NoteHeading(cont, x, y)
	local now = GetTime()
	local n = #headTrail
	if n == 0 or headTrail[n][2] ~= cont or Dist(headTrail[n][3], headTrail[n][4], x, y) >= 1 then
		local e = headSpare[#headSpare]
		if e then
			headSpare[#headSpare] = nil
		else
			e = {}
		end
		e[1], e[2], e[3], e[4] = now, cont, x, y
		headTrail[n + 1] = e
	end
	-- the last 3 seconds only
	while #headTrail > 1 and now - headTrail[1][1] > 3 do
		headSpare[#headSpare + 1] = table.remove(headTrail, 1)
	end
end

local function Heading(cont)
	local n = #headTrail
	if n < 2 then
		return nil
	end
	local a, b = headTrail[1], headTrail[n]
	if a[2] ~= cont or b[2] ~= cont or GetTime() - b[1] > 2 then
		return nil   -- another continent, or standing for two seconds
	end
	local dx, dy = b[3] - a[3], b[4] - a[4]
	local len = math.sqrt(dx * dx + dy * dy)
	if len < HEAD_YARDS then
		return nil
	end
	return dx / len, dy / len
end

local function RouteLength(points)
	local total = 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if a[1] == b[1] and b[4] ~= "boat" and b[4] ~= "flight" and b[4] ~= "port" then
			total = total + Dist(a[2], a[3], b[2], b[3])
		end
	end
	return total
end

local Redraw -- forward
local OBJECTIVE_ARRIVE = 60   -- yards; objective areas are wide, stop drawing this close

DestinationDistance = function()
	if not destination then
		return nil
	end
	if route and route.length then
		return route.length
	end
	local cont, x, y = PlayerYards()
	if cont and cont == destination.cont then
		return Dist(x, y, destination.x, destination.y)
	end
	return nil
end

--------------------------------------------------------------------------------
-- Travel time (user, 2026-09-25, for 0.13.7): about how long the rest of the
-- way takes, beside the distance on the World Marker's gem ("1.2 km ·
-- about 2 min"), in the tracking notice, and how long the way
-- took on arriving ("Arrived: Stormwind (2:48)"). Travel Time off: every
-- text exactly as before.
--
-- The search prices a route in seconds: a walked or traced road at WALK
-- yards a second (the run speed on foot), a flight at its flight time, a boat
-- or zeppelin at BOAT_COST with the wait. The legs that join the graph carry
-- factors on top (1.3 to 4) so that the roads win, which a time must not, so
-- route.cost is a price, not a time. The estimate prices the route ahead the
-- search's way without them: its flights and boats at their seconds, its
-- ground yards at the player's own speed instead of WALK. That speed is
-- measured once a second from the yards moved, over seconds of moving all
-- through (a stop or a start within one spoils it), and smoothed (an
-- exponential moving average); a new pace that holds for two measures in a
-- row (mounting, dismounting, a faster mount) is taken at once. Before a
-- measure, and after standing still a while, it is the game's run speed for
-- the player (mounted or not), else WALK. Not shown while it cannot be trusted: no route, off the
-- path, on a flight, or over three hours.
-- Estimated at most once a second, from the minimap's tick (FollowRoute; it runs
-- only while something is routed); a text is made again only when what it shows
-- changes. (One table: this file's main chunk is near Lua's 200 locals.)
--------------------------------------------------------------------------------

local Travel = {
	EVERY = 1,              -- seconds between estimates
	ALPHA = 0.35,           -- the smoothing: a new measure's share
	STEP = 0.4,             -- a measure this far (a share) from the smoothed speed is a new pace
	MOVING = 1,             -- yards a second: slower is standing
	FASTEST = 60,           -- yards a second: faster is a jump (a portal, a loading screen)
	FRESH = 10,             -- seconds: an older measure gives way to the run speed
	LONGEST = 3 * 3600,     -- seconds: a longer estimate is not shown
	HOUR = 3600,            -- a way that took this long gets no time on arrival
	LOGIN_GRACE = 20,       -- seconds after the login's loading screen: a destination first seen then was there before
	SEP = " \194\183 ",     -- " · " between the distance and the time
	speed = nil, measuredAt = 0, steps = 0,   -- the smoothed speed, when it was last set, new-pace measures in a row
	at = nil, cont = nil, x = 0, y = 0,       -- the last measure's time and place
	still = false,          -- a tick since the last measure found the player where the one before did
	tickX = nil, tickY = nil,                 -- the place at the last tick (the minimap's, 20 a second)
	nextAt = 0,             -- when the next estimate is due
	dest = nil,             -- the destination the minutes shown are for
	minutes = nil,          -- shown: nil none, 0 under a minute, else whole minutes
	pending = nil,          -- a change by one minute, taken when the next estimate agrees
	suffix = "",            -- what follows the distance: "" or " · about 2 min"
	loginAt = nil,          -- when Route came on in the login's pass (EnsureMarker), then when that loading screen ended
	entered = false,        -- the login's loading screen has ended (its PLAYER_ENTERING_WORLD)
}

-- The flight-master help's state (see "Flight-master help" below, where its
-- functions are): a field of M, not a local (this file's main chunk is near
-- Lua's 200 locals). slots: the open flight map's points by slot; openGen /
-- readGen: flight maps opened / read; pending: a flight asked for (the
-- game's TakeTaxiNode), not yet taken off; active: the flight under way (the
-- route is not followed meanwhile: FollowRoute); wanted: the slot the route flies to.
M.flight = { slots = {}, openGen = 0, readGen = -1,
	SPEED = 32,        -- yards a second in the air: the Quest List data's flight times (plus 5 s a flight)
	TIMEOUT = 5,       -- seconds: no take-off by then (no money for it), nothing happens
	PASSED = 15,       -- seconds past an early landing's stop, still in the air: it is the stop after
	SHORTEST = 10, LONGEST = 3600,   -- seconds: a flight timed outside these is not learned
	GEM = 10,          -- the bead on the wanted flight point, this wide (its button is 16; the kit's gem before 0.25.0)
	-- the bead's style for the trail's painter (painter:Dot): with the line
	-- looks, which draw no beads, the line's colours (its casing as the ring)
	BEAD = { alpha = 1, lined = true, ring = "innerPanel", ringAlpha = 0.92 },
	BAND = 20,         -- the flight map's title band, its height (TaxiFrame's title bar)
	INSET = 12,        -- the line's gap from the window's left edge, beside the game's title
	NEAR = 150,        -- yards: a route's flight end this near a flight point is that point
}

function Travel.Words(m)
	if m < 1 then
		return M.Tr("under a minute")
	elseif m < 60 then
		return M.F("about %d min", m)
	end
	local h, rest = math.floor(m / 60), m % 60
	if rest == 0 then
		return M.F("about %d h", h)
	end
	return M.F("about %d h %d min", h, rest)
end

function Travel.Suffix()
	if Travel.guess then
		return M.Tr(" straight") .. Travel.SEP .. M.Tr("no known way")
	end
	return Travel.minutes and (Travel.SEP .. Travel.Words(Travel.minutes)) or ""
end

function Travel.OnTaxi()
	local ok, on = pcall(UnitOnTaxi, "player")
	return ok and Plain(on) and true or false
end

-- yards a second over the ground: the smoothed measure while fresh, else the
-- game's run speed for the player (a mount's included), else WALK
function Travel.Speed()
	if Travel.speed and GetTime() - Travel.measuredAt < Travel.FRESH then
		return Travel.speed
	end
	local unitSpeed = _G.GetUnitSpeed
	if unitSpeed then
		local ok, _, run = pcall(unitSpeed, "player")
		run = ok and MelloUI.Safe.Number(run) or nil
		if run and run > 0 then
			return run
		end
	end
	return WALK
end

--------------------------------------------------------------------------------
-- (2.1.119, Pathfinding 2.0 Beta; the user, 2026-12-09: "Druid Cat form has a talent with a speed increase, hunters
-- have a stance that increases their speed (cheetah I think?) etc. that should be assumed if a player has these
-- abilities available. Perhaps with a gentle reminder if the player does not have them active while pathing and not
-- in combat") The best this character can travel on the ground: the fastest it has been seen at on a mount or in a
-- form (kept for it: each talent and mount counts once it is used), or a speed spell it knows (Travel Form, Ghost
-- Wolf, the Cheetah's and the Pack's aspects). The search prices a flight's and a boat's seconds up by it
-- (Search.Scale): on a mount a flight master must save real time. A gentle reminder while the way ahead is long and
-- the player walks without it (Travel.Remind).
--------------------------------------------------------------------------------
Travel.FAST_SPELLS = { { 783, 1.4 }, { 2645, 1.4 }, { 5118, 1.3 }, { 13159, 1.3 } }   -- (id, the run speed's factor)
Travel.SCALE_MOST = 2.2       -- (an epic mount's 2; never past it)
Travel.REMIND_YARDS = 300     -- the ground ahead past which walking slow is worth a word

function Travel.SpeedKey()
	local ok, guid = pcall(UnitGUID, "player")
	guid = ok and Plain(guid) or nil
	return type(guid) == "string" and ("speed_" .. guid:gsub("[^%w]", "")) or nil
end

-- the run speed now, as the game says (a mount's, a form's, an aspect's included)
function Travel.RunSpeed()
	local unitSpeed = _G.GetUnitSpeed
	if not unitSpeed then
		return nil
	end
	local ok, _, run = pcall(unitSpeed, "player")
	run = ok and MelloUI.Safe.Number(run) or nil
	return run and run > 0 and run or nil
end

-- a mount's or a form's own speed noted (Tick): only those, not a potion's or a sprint's for a moment
function Travel.NoteBest()
	local key = Travel.SpeedKey()
	if not (key and M.db) then
		return
	end
	local mounted = _G.IsMounted and Plain(_G.IsMounted())
	local form = _G.GetShapeshiftForm and Plain(_G.GetShapeshiftForm()) or 0
	if not (mounted or (type(form) == "number" and form > 0)) then
		return
	end
	local run = Travel.RunSpeed()
	if run and run > (tonumber(M.db[key]) or WALK) + 0.05 and run <= WALK * Travel.SCALE_MOST + 0.1 then
		M.db[key] = math.floor(run * 100 + 0.5) / 100
	end
end

-- the best ground speed and what gives it: "mount" (seen), a spell's id (known), or nil (on foot)
function Travel.Best()
	local best, how = WALK, nil
	local key = Travel.SpeedKey()
	local seen = key and M.db and tonumber(M.db[key])
	if seen and seen > best then
		best, how = seen, "seen"
	end
	local known = _G.IsPlayerSpell or _G.IsSpellKnown
	if known then
		for _, s in ipairs(Travel.FAST_SPELLS) do
			local ok, has = pcall(known, s[1])
			if ok and Plain(has) and WALK * s[2] > best then
				best, how = WALK * s[2], s[1]
			end
		end
	end
	return best, how
end

-- the search's factor (Begin, FindRoute): 1 with the Beta off. Also what goes with it: the swim's price
-- (M.Ground.swimK: a mount does not swim, so in water the ground's own speed is lost, and a druid's Aquatic Form
-- swims half as fast again -- the user: "druid has a swimming form that allows it to move in water faster"), the
-- monsters' danger (Danger.Live) and the measure a route was priced at (Search.dv)
Travel.AQUATIC = { 1066, 1.5 }
function Search.Scale()
	if not (M.db and M.db.pathfinding2) then
		M.Ground.swimK, Search.dAlpha, Search.dCells, Search.dv, Search.tCells = 1, nil, nil, nil, nil
		return 1
	end
	local k = math.max(1, math.min(Travel.SCALE_MOST, Travel.Best() / WALK))
	local known = _G.IsPlayerSpell or _G.IsSpellKnown
	local ok, aq = false, nil
	if known then
		ok, aq = pcall(known, Travel.AQUATIC[1])
	end
	M.Ground.swimK = k / (ok and Plain(aq) and Travel.AQUATIC[2] or 1)
	local cells = M.Danger.Live()
	Search.dAlpha = cells and M.Danger.Alpha() or nil
	Search.dCells = cells
	Search.tCells = M.Towns.Live()
	Search.dv = (Search.dAlpha or 0) .. ":" .. M.Danger.version .. ":" .. tostring(M.db.boatTimes ~= false)
		.. ":" .. tostring(Search.tCells ~= nil)
	return k
end

--------------------------------------------------------------------------------
-- (2.1.119, Pathfinding 2.0 Beta; the user, 2026-12-09: "If a boat takes 4 minutes to arrive (and we have that
-- number) is it still the fastest? should we route including the 'waiting for boat' boat times with a window for 'do
-- we think you can make the boat when its here in this window?'") A dock whose boat the map's timetable knows
-- (MelloUI_Map's MapBoats, MelloUI.MapBoats: its loop's times and when it was last seen) is priced as the wait from
-- when the search reaches the dock (its price so far at the best speed: Search.Scale) for the first boat that leaves
-- boatMargin seconds or more after, the timetable's doubt added, and the ride; else as ever (M.DockSeconds). The
-- refresh plans again as boats come and go.
--------------------------------------------------------------------------------
function Search.Boat(d)
	local B = rawget(MelloUI, "MapBoats")
	if not (B and d.row and M.db and M.db.pathfinding2 and M.db.boatTimes ~= false) then
		return nil
	end
	local ok, index = pcall(B.Index)
	local hit = ok and type(index) == "table" and index.byRow and index.byRow[d.row]
	if not hit then
		return nil
	end
	local e, i = hit[1], hit[2]
	local ok2, k, _, err = pcall(B.Entry, e)
	if not (ok2 and k) then
		return nil
	end
	local ok3, tm = pcall(B.Times, e)
	local ok4, at = pcall(B.At, e, k)
	local ok5, now = pcall(B.Now)
	if not (ok3 and ok4 and ok5 and type(tm) == "table" and tm.c and tm.c > 0 and tm.dep[i] and tm.ride[i]
		and tm.ride[i] > 0 and at and now) then
		return nil
	end
	d.ride = tm.ride[i]   -- (the least a crossing takes: the estimate's, Search.DockLow)
	local j = i % #tm.dep + 1
	local on = d.through and tm.ride[j] and tm.ride[j] > 0 and (tm.dep[j] - tm.dep[i]) % tm.c + tm.ride[j] or nil
	d.rideOn = on
	return { c = tm.c, dep = tm.dep[i], ride = tm.ride[i], on = on, at = at, now = now,
		margin = (tonumber(M.db.boatMargin) or 20) + (err or 0) }
end

-- the price of the crossing for a search at `g` (its price at the dock) and speed factor `k`; `ride`: its seconds
-- aboard, where it stays on past the next harbour
function Search.BoatPrice(bt, g, k, ride)
	local reach = bt.now + g / k + bt.margin
	local wait = (bt.dep - (reach - bt.at)) % bt.c + bt.margin
	return (wait + (ride or bt.ride)) * k
end

-- the least a dock's crossing can cost (the estimate): its timed ride where it is known, else its seconds; `through`:
-- staying aboard past the next harbour
function Search.DockLow(d, through)
	local s = through and d.through.secs or M.DockSeconds(d)
	local ride = d.ride
	if through then
		ride = d.rideOn
	end
	return ride and ride < s and ride or s
end

-- the reminder: once a while, out of a fight, with a long walk ahead and the player well under their best
function Travel.Remind()
	if not (M.db and M.db.pathfinding2 and M.db.speedReminder ~= false and route and destination and not M.flight.active) then
		return
	end
	local now = GetTime()
	if Travel.remindedAt and now - Travel.remindedAt < (tonumber(M.db.remindEvery) or 5) * 60 then
		return
	end
	if (_G.InCombatLockdown and InCombatLockdown()) or (_G.UnitAffectingCombat and Plain(UnitAffectingCombat("player")))
		or (_G.IsIndoors and Plain(_G.IsIndoors())) or Travel.OnTaxi() then
		return
	end
	local left = route.left
	if not (left and left > Travel.REMIND_YARDS) then
		return
	end
	local best, how = Travel.Best()
	local run = Travel.RunSpeed() or WALK
	if not how or run >= best * 0.95 then
		return
	end
	Travel.remindedAt = now
	local text
	if type(how) == "number" then
		local name = _G.GetSpellInfo and _G.GetSpellInfo(how)
		name = type(name) == "string" and name or nil
		text = name and M.F("Route: %s would get you there faster.", name) or M.Tr("Route: you could get there faster.")
	else
		text = M.Tr("Route: mount up to get there faster.")
	end
	M:Notify(text, "track", true)
end

-- One measure: the yards moved since the last one over the time between,
-- taken only when the player moved all the while: a tick that found them
-- where they were (standing, or starting or stopping within the second)
-- spoils it, since its part-second pace is no pace (Travel.still). A measure
-- not taken breaks a run of new-pace measures, and only a speed set counts
-- as fresh. `measure` false (on a flight) starts the measures over.
function Travel.Sample(now, cont, px, py, measure)
	local at, v = Travel.at, nil
	if measure and at and not Travel.still and Travel.cont == cont then
		local dt = now - at
		if dt >= 0.5 and dt <= 3 then
			v = Dist(px, py, Travel.x, Travel.y) / dt
			if v < Travel.MOVING or v > Travel.FASTEST then
				v = nil   -- standing, or a jump (a portal, a loading screen)
			end
		end
	end
	Travel.still = false
	if measure then
		Travel.at, Travel.cont, Travel.x, Travel.y = now, cont, px, py
	else
		Travel.at = nil
	end
	if not v then
		Travel.steps = 0
		return
	end
	local s = Travel.speed
	if not s or now - Travel.measuredAt >= Travel.FRESH then
		s = v   -- the first measure, or the first for a long while: as it is
	elseif math.abs(v - s) > s * Travel.STEP then
		-- once is a stumble (a corner, a slope); twice running, a new pace
		-- (mounting, dismounting)
		local steps = Travel.steps + 1
		if steps < 2 then
			Travel.steps = steps
			return
		end
		s = v
	else
		s = s + Travel.ALPHA * (v - s)
	end
	Travel.speed, Travel.measuredAt, Travel.steps = s, now, 0
end

-- A flight leg between two flight points ("T<id>"): its time as timed on an
-- earlier flight (the flight-master help's, M.flight), else from the flight
-- network, else as a flight master's map prices one
function Travel.FlightSeconds(a, b, d)
	local ia, ib = a[5], b[5]
	if type(ia) == "string" and type(ib) == "string" and taxis then
		local ka, kb = ia:sub(2), ib:sub(2)
		local timed = live.flights[ka .. ">" .. kb]
		if type(timed) == "number" then
			return timed
		end
		local t = taxis[tonumber(ka)] or taxis[ka]
		local secs = t and (t.links[tonumber(kb)] or t.links[kb])
		if type(secs) == "number" then
			return secs
		end
	end
	return d / FLIGHT + 5
end

-- A link of d yards between two graph nodes ("<cont>|<cell>") that is a
-- flight learned at a flight master, by the search's own rule (IsFlight): its
-- seconds; nil for a walked one. (A link too short to be a flight at any
-- price is not looked up.)
function Travel.LinkFlight(a, b, d)
	local ia, ib = a[5], b[5]
	if not IsFlight(d, 0) or type(ia) ~= "string" or type(ib) ~= "string" then
		return nil
	end
	local c, ka = ia:match("^(%d+)|(.+)$")
	local kb = ib:match("^%d+|(.+)$")
	local g = c and kb and live.graphs[tonumber(c)]
	local node = g and g[ka]
	local cost = node and Links.Get(node, kb)
	if type(cost) == "number" and IsFlight(d, cost) then
		return cost
	end
	return nil
end

-- The route ahead of each of its points, summed from its end: G[j] the yards
-- to cover on the ground from point j, F[j] the seconds of its flights and
-- boats. Made once per route, at its first estimate (a new plan is a new
-- route table).
function Travel.Ahead(r)
	local G, F = r.etaGround, r.etaFixed
	if G then
		return G, F
	end
	G, F = {}, {}
	local points = r.points
	local n = #points
	G[n], F[n] = 0, 0
	for j = n - 1, 1, -1 do
		local a, b = points[j], points[j + 1]
		local ground, fixed = 0, 0
		if a[1] == b[1] then
			local d = Dist(a[2], a[3], b[2], b[3])
			if b[4] == "port" then
				fixed = b[7] and b[7].secs or 0
			elseif b[4] == "boat" then
				fixed = M.DockSeconds(a[5], b[5])   -- (route-ground: the dock it leaves from: its seconds are to the next one)
			elseif b[4] == "flight" then
				fixed = Travel.LinkFlight(a, b, d) or Travel.FlightSeconds(a, b, d)   -- (a learned flight: its link's seconds)
			else
				fixed = Travel.LinkFlight(a, b, d) or 0
				if fixed == 0 then
					ground = d
				end
			end
		elseif b[4] == "port" then
			fixed = b[7] and b[7].secs or 0
		elseif b[4] == "boat" then
			fixed = M.DockSeconds(a[5], b[5])   -- the crossing to another continent (its dock's own seconds)
		elseif b[4] == "flight" then
			fixed = BOAT_COST
		end
		G[j], F[j] = G[j + 1] + ground, F[j + 1] + fixed
	end
	r.etaGround, r.etaFixed = G, F
	return G, F
end

-- Seconds from the player's place on the route (between points i and i + 1,
-- at qx, qy) to its end, or nil
function Travel.Seconds(i, qx, qy)
	local r = route
	if not (r and i and qx) then
		return nil
	end
	local G, F = Travel.Ahead(r)
	local points = r.points
	local secs = 0
	if i < #points then
		local ground = G[i + 1]
		if G[i] > ground then
			local b = points[i + 1]
			ground = ground + Dist(qx, qy, b[2], b[3])
		end
		secs = ground / Travel.Speed() + F[i]
	end
	if secs ~= secs or secs > Travel.LONGEST then
		return nil
	end
	return secs
end

function Travel.MinutesOf(secs)
	return secs < 60 and 0 or math.floor(secs / 60 + 0.5)
end

-- The minutes shown (nil: none), and the words after the distance made only
-- when they change. A change by one minute waits for the next estimate to
-- agree, so a time on the edge between two does not flicker (`now`: at once).
function Travel.Show(secs, now)
	-- (0.17.0, docs/plans/route-terrain.md section 4: the straight line no
	-- known way proves, "444 yd straight · no known way", not a time)
	local guess = route and route.guess or false
	if guess ~= (Travel.guess or false) then
		Travel.guess = guess
		Travel.minutes, Travel.pending = nil, nil
		Travel.suffix = Travel.Suffix()
	end
	if guess then
		return
	end
	local target = secs and Travel.MinutesOf(secs)
	local shown = Travel.minutes
	if target == shown then
		Travel.pending = nil
		return
	end
	if not now and target and shown and math.abs(target - shown) == 1 and Travel.pending ~= target then
		Travel.pending = target
		return
	end
	Travel.pending = nil
	Travel.minutes = target
	Travel.suffix = Travel.Suffix()
end

-- The whole way from here, for the tracking notice ("about 2 min", nil for
-- none); the marker starts from the same
function Travel.Planned()
	local r = route
	local p = r and r.points[1]
	if not (M.db.travelTime and p) or Travel.OnTaxi() then
		return nil
	end
	local secs = Travel.Seconds(1, p[2], p[3])
	if not secs then
		return nil
	end
	Travel.dest = destination
	Travel.Show(secs, true)
	Travel.nextAt = GetTime() + Travel.EVERY
	if not Travel.minutes then
		return nil   -- (0.17.0: a straight guess has no time to tell)
	end
	return Travel.Words(Travel.minutes)
end

-- A destination's start: the first time the route's drawing sees it (Plan's
-- Redraw, at once when it is set). One seen after Route came on at login and
-- before that loading screen ended, or within LOGIN_GRACE after (the game
-- tells a pin a moment late, and a cold login's loading screen can be long),
-- was there before the /reload (or the logout): its start is not known, so
-- its arrival says no time.
function Travel.See(d)
	if d.seenAt then
		return
	end
	local now = GetTime()
	d.seenAt = now
	local login = Travel.loginAt
	if login and (not Travel.entered or now - login < Travel.LOGIN_GRACE) then
		d.untimed = true
	end
end

-- The login's loading screen has ended (the first PLAYER_ENTERING_WORLD after
-- Route came on in the login's pass): the grace runs from here
function Travel.Entered()
	if Travel.loginAt and not Travel.entered then
		Travel.loginAt, Travel.entered = GetTime(), true
	end
end

-- "1:16": seconds as minutes and seconds, to the nearest second (Route's
-- one m:ss formatter: the time taken, the flight times, the countdown)
function Travel.Clock(secs)
	secs = math.max(0, math.floor(secs + 0.5))
	return string.format("%d:%02d", math.floor(secs / 60), secs % 60)
end

-- "2:48", the time since the destination was set; nil with Travel Time off,
-- from an hour on, or when tracking was paused (Route switched off
-- meanwhile) or began before a /reload
function Travel.Took(d)
	local at = d.seenAt
	if not (M.db.travelTime and at) or d.untimed then
		return nil
	end
	local secs = GetTime() - at
	if secs < 0 or secs >= Travel.HOUR then
		return nil
	end
	return Travel.Clock(math.floor(secs))   -- (the whole seconds gone, as always)
end

-- The marker's distance line (f.distance): d yards as
-- Yards(d) writes them, then the time. Made again only when what it shows
-- can have changed (the ticks run 20 and 60 times a second): the whole yards
-- under 1000; from 1000, once d leaves the band whose tenth of a km is sure
-- (its edges, where the rounding decides, are written each time d moves).
function Travel.Line(f, d)
	local suffix = Travel.suffix
	local language = M.Language()
	local metric = M.METRIC[language] == true
	local distance = metric and d * 0.9144 or d
	if suffix == f.lineSuffix and language == f.lineLanguage then
		if distance < 1000 then
			local rounded = math.floor(distance + (metric and 0.5 or 0))
			if f.lineYards == rounded then
				return
			end
		elseif f.lineLo and distance > f.lineLo and distance < f.lineHi then
			return
		end
	end
	f.lineSuffix, f.lineD, f.lineLanguage = suffix, d, language
	if distance < 1000 then
		f.lineYards, f.lineLo, f.lineHi = math.floor(distance + (metric and 0.5 or 0)), nil, nil
	else
		local t = distance / 100 + 0.5
		local tenths = math.floor(t)
		f.lineYards, f.lineLo, f.lineHi = nil, math.max(tenths * 100 - 50, 1000), tenths * 100 + 50
		if t - tenths < 1e-6 or t - tenths > 1 - 1e-6 then
			f.lineLo = nil
		end
	end
	f.distance:SetText(Yards(d) .. suffix)
end

-- Say what is tracked now; `text` overrides the standard sentence. With
-- Travel Time, the time the whole way takes follows the distance ("Tracking
-- Stormwind: 1.2 km, about 2 min"; a caller's "{dist} away" is followed by
-- ", about 2 min"); without, the sentences are as they were.
local function Announce(text)
	if not destination then
		return
	end
	local d = DestinationDistance()
	local time = d and Travel.Planned()
	if text then
		local distance = d and Yards(d) or "?"
		if M.Language() == "enUS" then
			if time then
				text = text:gsub("{dist} away", "{dist} away, " .. time)
			end
			text = text:gsub("{dist}", distance)
		else
			local eta = time and M.F(", %s", time) or ""
			local before = text
			text = text:gsub("{dist} away", "{dist}" .. eta)
			if text == before and eta ~= "" then
				text = text:gsub("{dist}", "{dist}" .. eta)
			end
			text = text:gsub("{dist}", distance)
		end
	elseif time then
		text = M.F("Tracking %s: %s, %s", DestinationLabel(destination) or M.Tr("map pin"), Yards(d), time)
	elseif d then
		text = M.F("Tracking %s, %s away", DestinationLabel(destination) or M.Tr("map pin"), Yards(d))
	else
		text = M.F("Tracking %s", DestinationLabel(destination) or M.Tr("map pin"))
	end
	-- (0.19.4) one sound for a new destination: no chime while the World
	-- Marker's own sound stands for it (M.TrackMute, by the marker below)
	local mute = M.TrackMute ~= nil and M.TrackMute(destination) or nil
	M:Notify(text, "track", mute)
end

local function Plan(force, announce, announceText)
	if not destination then
		route = nil
		Redraw()
		return
	end
	-- (2.1.119; the user: "we should not recalculate navigation while on a flight path (unless we're changing our
	-- destination)") in the air the route stands as it is, forced replans too, till the landing; a destination of
	-- another place is planned at once
	if route and Travel.OnTaxi() and route.dest and route.dest[1] == destination.cont and route.dest[2] == destination.x
		and route.dest[3] == destination.y then
		return
	end
	local now = GetTime()
	if not force then
		-- (0.17.1) a plan for it under way: its answer comes (a long search
		-- asked again every few seconds would never end)
		local pending = Search.plan
		if pending and not pending.ended and not pending.stale and pending.d == destination then
			return
		end
		-- (user, 2026-09-22: the arrow was too strict) a route being
		-- followed is kept and only re-projected (FollowRoute); a new one is
		-- planned when the player has been off it for OFF_ROUTE_SECONDS, or
		-- every REPLAN_SECONDS as a refresh (a road learned meanwhile)
		if route and not offRoute and now - lastPlan < REPLAN_SECONDS then
			return
		end
		if route and offRoute and (not offRouteSince or now - offRouteSince < OFF_ROUTE_SECONDS) then
			return
		end
		if not route and now - lastPlan < 3 then
			return
		end
		-- no way found to it a moment ago (Search.Planned): looked for again only every NO_WAY_AGAIN seconds, or at
		-- once on another continent -- every 3 seconds the loading bar filled and began again without end
		local none = not route and destination.noWay
		if none and now - none.at < Search.NO_WAY_AGAIN and PlayerYards() == none.cont then
			return
		end
	end
	-- (0.25.0) a timed refresh of the route being followed (not forced, the player on it, the same destination):
	-- the new one replaces it only if clearly quicker (Search.Planned)
	local r, dd = route, destination
	local refresh = not force and r and not offRoute and not r.guess and r.dest and r.dest[1] == dd.cont
		and r.dest[2] == dd.x and r.dest[3] == dd.y and r or nil
	-- (2.1.119) the route on the screen is stale: another destination. (the user: "recalculation of the same route is
	-- causing the route to disappear occasionally during automatic recalculation ... we should not clear the route
	-- first until the new route is ready") a plan again to the same place -- the player off the route, a refresh, a
	-- forced one -- keeps the old lines until the new route takes their place; so does an automatic move of the place
	-- (a tracked quest's objective point shifting: Plan without `announce`). Only a destination announced as new clears
	local stale = announce and r and not (r.dest and r.dest[1] == dd.cont and r.dest[2] == dd.x and r.dest[3] == dd.y)
	lastPlan = now
	offRoute = false
	offRouteSince = nil
	local cont, x, y, here = PlayerYards()
	if not cont then
		route = nil
		Redraw()
		M.CannotPlace(nil, "you")
		return
	end
	-- (2.1.119; the user: "is it possible to plan from the end of the current flight route if you change route
	-- mid-flight?") in the air on a flight seen taken (M.flight.active: its landing's place), the route starts where it
	-- lands, the flight master there; a flight not seen taken (a macro, a reload in the air) from where you are
	local landing = Travel.OnTaxi() and M.flight.active
	if landing and landing.cont and landing.x and landing.y then
		cont, x, y, here = landing.cont, landing.x, landing.y, nil
	else
		landing = nil
	end
	M.placeMissed = nil   -- placed: a miss before was a moment's
	local d = destination
	if d.fromQuest and cont == d.cont and Dist(x, y, d.x, d.y) <= OBJECTIVE_ARRIVE then
		route = nil
		Redraw()
		return
	end
	if not Build.Ready() then
		-- the roads are still going in (the first route of the session, a
		-- few frames): planned, and announced, the moment they are all in;
		-- the marker points straight at the place meanwhile
		Build.Wait(announce, announceText)
		Redraw()
		return
	end
	local waited = Build.waiting
	if waited then
		-- a route asked for while the graph was being built: its notice now
		Build.waiting = nil
		if waited.announce and not announce then
			announce, announceText = true, waited.text
		end
	end
	-- (0.17.1) the search as a job (Search.Run): its answer put in place
	-- below at once, or in the frame it ends. A plan asked for again while
	-- one waits for its frame takes its place (its notice with it, for the
	-- same destination)
	local before = Search.plan
	if before and not before.stale and not before.ended then
		before.stale = true
		if before.d == d and before.announce and not announce then
			announce, announceText = true, before.text
		end
	end
	local hx, hy = Heading(cont)
	if landing then
		hx, hy = nil, nil   -- (no heading at a place you are not yet)
	end
	local job = { kind = "route", scont = cont, sx = x, sy = y, gcont = d.cont, gx = d.x, gy = d.y, hx = hx, hy = hy,
		d = d, announce = announce, text = announceText, done = Search.Planned, refresh = refresh,
		sUnder = Search.LayerAt(here, cont, x, y), gUnder = Search.GoalLayer(d) }
	-- (1.2.3) to another continent, with no route to this place on the screen yet: the loading line while it searches
	-- (Search.CrossShow)
	-- (a player followed, M.Chase: planned again as they move, the loading line only for the first)
	job.cross = d.cont ~= cont and not d.noWay and not (r and r.dest and r.dest[1] == d.cont
		and (d.chase or (r.dest[2] == d.x and r.dest[3] == d.y)))
	job.at = now   -- (2.1.119: the map's "Calculating route..." line from LOADING_AFTER on, Search.MapTick)
	Search.plan = job
	if Search.Run(job) then
		Search.Planned(job)
		return
	end
	-- (2.1.119; the user: "We should clear the existing route lines BEFORE we start a new calculation ... the old
	-- lines can persist for a while when the route is recalculating") a search that goes on in the next frames: the
	-- old route's lines go now when they lead elsewhere (a plan again to the same place keeps them meanwhile) -- one
	-- found within this frame just takes its place
	if stale and route == r then
		route = nil
		Redraw()
	end
	if job.cross then
		C_Timer.After(Build.LOADING_AFTER, function()
			Search.CrossShow(job)
		end)
	end
end

-- (1.2.3; the user, 2026-10-23: "every time when you load a route thats on a different continent, it should show the
-- loading screen like it does on the first load") A route to another continent searches for a second or more in the
-- game (its job in the frames' slices): the first load's line, icon and bar (Build.LOADING, Build.HELD) held while it
-- runs, from LOADING_AFTER on as there (a quick one never flashes it). The bar: the search's slices so far (job.slices,
-- a frame each: its legs to the docks and flight points take as many as its walk) against the last such searches'
-- (Search.crossSlices), to BUILT; full and gone once the route is in, gone when the plan was asked again or Route
-- switched off (Search.CrossTick, each frame of the search's).
Search.crossSlices = 100
Search.NO_WAY_AGAIN = 30   -- seconds (Plan)

function Search.CrossShare(job)
	local s = (job.slices or 0) / Search.crossSlices * Build.BUILT
	return s < Build.BUILT and s or Build.BUILT
end

function Search.CrossShow(job)
	if job.ended or job.stale or job.failed or Search.plan ~= job or Search.crossShown or Build.loading
		or not M.isEnabled or not MelloUI.AnnounceWait then
		return
	end
	Search.crossShown = job
	Build.HELD.share = Search.CrossShare(job)
	MelloUI:AnnounceWait(Build.LOADING, "info", Build.HELD)
end

function Search.CrossTick()
	local job = Search.crossShown
	if not job then
		return
	end
	if job.ended or job.stale or job.failed or Search.plan ~= job or not M.isEnabled then
		Search.crossShown = nil
		if job.ended and not job.failed and MelloUI.AnnounceProgress then
			MelloUI:AnnounceProgress(Build.LOADING, 1)   -- (fading full)
		end
		if MelloUI.AnnounceDone then
			MelloUI:AnnounceDone(Build.LOADING)
		end
	elseif MelloUI.AnnounceProgress then
		MelloUI:AnnounceProgress(Build.LOADING, Search.CrossShare(job))
	end
end

-- (2.1.119; the user: "we need to display some sort of calculating route message when the player is on the world map,
-- otherwise the map covers up the normal routing notification") while a plan's search runs past LOADING_AFTER, a
-- "Calculating route..." line at the top of the open map -- the game's (its scroll frame) and MelloUI's (the frames
-- Route draws on, M.drawOn) -- above the map's own layers; gone the frame the search ends. Each frame of a search's
-- (OnSeek) and once at its end.
Search.mapBadges = {}

function Search.MapBadge(host)
	local b = Search.mapBadges[host]
	if b then
		return b
	end
	b = CreateFrame("Frame", nil, host)
	b:SetFrameStrata("FULLSCREEN_DIALOG")   -- (over the map's pins and its own strata, maximised or not)
	b:SetPoint("TOP", host, "TOP", 0, -14)
	local back = b:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	local W = MelloUI.Widgets
	if W and W.Paint then
		W.Paint(back, "innerPanel", "fill", 0.85)   -- (the palette's dark panel, repainted with it)
	end
	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(Build.HELD.icon)
	icon:SetSize(20, 20)
	icon:SetPoint("LEFT", 10, 0)
	local text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	text:SetPoint("LEFT", icon, "RIGHT", 8, 0)
	b.text = text
	b:Hide()
	Search.mapBadges[host] = b
	return b
end

function Search.MapTick()
	local job = Search.plan
	local want = job and not job.ended and not job.stale and not job.failed and M.isEnabled and job.at
		and GetTime() - job.at >= Build.LOADING_AFTER
	local hosts = {}
	if want then
		local scroll = WorldMapFrame and WorldMapFrame:IsShown() and WorldMapFrame.ScrollContainer
		if scroll then
			hosts[scroll] = true
		end
		for frame in pairs(M.drawOn or {}) do
			if frame:IsVisible() then
				hosts[frame] = true
			end
		end
	end
	for host in pairs(hosts) do
		local b = Search.MapBadge(host)
		if not b:IsShown() then
			b.text:SetText(M.Tr("Calculating route..."))
			b:SetSize(b.text:GetStringWidth() + 48, 32)
			b:Show()
		end
	end
	for host, b in pairs(Search.mapBadges) do
		if not hosts[host] and b:IsShown() then
			b:Hide()
		end
	end
end

-- (0.25.0) What the rest of route `r` costs as priced when found, from the player at (px, py): from their place on
-- it (r.progress, r.atX / atY: FollowRoute) and the step back onto it; nil without the prices (a straight guess)
function Search.LeftPrice(r, px, py)
	local pts, i = r.points, r.progress
	local a, b, last = i and pts[i], i and pts[i + 1], pts[#pts]
	if not (a and b and a[6] and b[6] and last and last[6] and r.atX) then
		return nil
	end
	local seg = Dist(a[2], a[3], b[2], b[3])
	local t = seg > 0 and math.min(1, Dist(a[2], a[3], r.atX, r.atY) / seg) or 0
	return last[6] - (a[6] + (b[6] - a[6]) * t) + Dist(px, py, r.atX, r.atY) / WALK
end

-- The route a plan's search found, put in place (Plan; Search.Run's done)
function Search.Planned(job)
	job.ended = true
	if job.cross and job.slices then
		Search.crossSlices = (Search.crossSlices + job.slices) / 2   -- (the loading bar's measure: Search.CrossShare)
	end
	if Search.plan == job then
		Search.plan = nil
	end
	local d = job.d
	if destination ~= d then
		return   -- (another destination since: its own plan follows)
	end
	local cont, x, y = job.scont, job.sx, job.sy
	local points, cost = job.points, job.cost
	local announce, announceText = job.announce, job.text
	-- (0.25.0, the user, 2026-10-20: "sometimes it just spins me around") The route being followed stays at its
	-- refresh unless the new one is clearly quicker: two ways of nearly one price swapped at every refresh, and the
	-- player was turned round
	if job.refresh and job.refresh == route and points and cost and (route.k or 1) == (Search.k or 1)
		and route.dv == Search.dv then
		local left = Search.LeftPrice(route, x, y)
		if left and not (cost < left * Search.KEEP and left - cost >= Search.KEEP_SECONDS) then
			return
		end
	end
	if points and #points == 2 and cont == d.cont then
		-- the direct line won: its real walking time, not the price that made roads compete
		cost = Dist(x, y, d.x, d.y) / WALK
	end
	if points and cont == d.cont and not M.Ground.Has(cont) then
		-- A silly detour is worse than a straight guess -- only where the
		-- ground is not known (0.17.0): with it, the long way round is the way
		local beeline = Dist(x, y, d.x, d.y)
		if cost > beeline / WALK * 3 + 60 then
			points, cost = nil, nil
		end
	end
	local guess = false
	if not points and cont == d.cont then
		points = { { cont, x, y, "guess" }, { d.cont, d.x, d.y, "guess" } }
		cost = Dist(x, y, d.x, d.y) / WALK
		guess = true
	elseif points and #points == 2 and cont == d.cont then
		-- (the direct line: a guess unless the ground shows it walkable)
		guess = M.Ground.Clear(cont, x, y, d.x, d.y) ~= true
	end
	if points then
		route = { points = points, cost = cost, length = RouteLength(points), dest = { d.cont, d.x, d.y }, guess = guess,
			k = Search.k, dv = Search.dv }   -- (2.1.119: the ground's speed it was priced at, Search.Scale)
		M.DrawIn.Start(d)   -- (0.21.3: a new destination's route grows in)
		d.noWay = nil
	else
		route = nil
		d.noWay = { cont = cont, at = GetTime() }
	end
	StandIn.Update()
	Redraw()
	if announce then
		Announce(announceText)
	end
end

--------------------------------------------------------------------------------
-- Tracked quest objectives
--
-- The client places a marker for every quest in the log on the map its
-- objectives are on (the turn-in once the quest is complete). Those markers
-- are read for the super-tracked quest, first on the player's map, then on
-- every zone of both continents.
--------------------------------------------------------------------------------

local poiCache = {}   -- [questID] = { mapID, x, y, at }

local function ScanQuestOnMap(mapID, questID)
	if not (C_QuestLog and C_QuestLog.GetQuestsOnMap) then
		return nil
	end
	local ok, list = pcall(C_QuestLog.GetQuestsOnMap, mapID)
	if ok and type(list) == "table" then
		for _, info in ipairs(list) do
			if Plain(info.questID) == questID then
				local x, y = Plain(info.x), Plain(info.y)
				if x and y then
					return x, y
				end
			end
		end
	end
	return nil
end

local function QuestObjectivePoint(questID)
	local c = poiCache[questID]
	if c and GetTime() - c.at < 20 then
		return c.mapID, c.x, c.y
	end
	local candidates = {}
	local okM, playerMap = pcall(C_Map.GetBestMapForUnit, "player")
	playerMap = okM and Plain(playerMap) or nil
	if playerMap then
		candidates[#candidates + 1] = playerMap
	end
	local playerCont = playerMap and ContinentOf(playerMap)
	local conts = {}
	if playerCont then
		conts[#conts + 1] = playerCont
	end
	local seen = { [playerCont or 0] = true }
	for _, t in pairs(taxis or {}) do
		if not seen[t.cont] then
			seen[t.cont] = true
			conts[#conts + 1] = t.cont
		end
	end
	for _, cont in ipairs(conts) do
		local okC, children = pcall(C_Map.GetMapChildrenInfo, cont, MAP_ZONE, true)
		if okC and type(children) == "table" then
			for _, child in ipairs(children) do
				if Plain(child.mapID) and child.mapID ~= playerMap then
					candidates[#candidates + 1] = child.mapID
				end
			end
		end
	end
	for _, mapID in ipairs(candidates) do
		local x, y = ScanQuestOnMap(mapID, questID)
		if x then
			poiCache[questID] = { mapID = mapID, x = x, y = y, at = GetTime() }
			return mapID, x, y
		end
	end
	-- The client's own "next stop" for the quest, if it has one.
	if C_QuestLog and C_QuestLog.GetNextWaypoint then
		local ok, mapID, x, y = pcall(C_QuestLog.GetNextWaypoint, questID)
		mapID, x, y = ok and Plain(mapID) or nil, ok and Plain(x) or nil, ok and Plain(y) or nil
		if mapID and x and y then
			poiCache[questID] = { mapID = mapID, x = x, y = y, at = GetTime() }
			return mapID, x, y
		end
	end
	poiCache[questID] = { at = GetTime() }
	return nil
end

-- What the game super-tracks: the quest ID (nil for none) and whether it is
-- the map pin (nil when this client cannot say). The game tracks one at a
-- time; its navigation frame (the world marker) follows only that one.
local function SuperTrackState()
	local quest, pin
	if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
		local ok, id = pcall(C_SuperTrack.GetSuperTrackedQuestID)
		quest = ok and Plain(id) or nil
		if quest == 0 then
			quest = nil
		end
	end
	if C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint then
		local ok, on = pcall(C_SuperTrack.IsSuperTrackingUserWaypoint)
		pin = ok and Plain(on)
		if pin ~= nil then
			pin = pin and true or false
		end
	end
	return quest, pin
end

-- Choosing a quest to track while a map pin is set replaces the pin (user,
-- 2026-09-23: the pin stayed, the route kept going to it, and once the quest
-- was untracked again the arrow round the character froze on it).
local function DropPinForTrackedQuest()
	if not (C_Map.HasUserWaypoint and C_Map.ClearUserWaypoint) then
		return
	end
	-- (2.1.117) a pin still waiting to go up (MelloUI.Safe.SetPin) goes like one that is up
	if MelloUI.Safe.HeldPin() then
		local quest, pin = SuperTrackState()
		if quest and pin == false then
			MelloUI.Safe.DropPin()
		end
	end
	local okH, has = pcall(C_Map.HasUserWaypoint)
	if not (okH and Plain(has)) then
		return
	end
	local quest, pin = SuperTrackState()
	if quest and pin == false then
		pcall(C_Map.ClearUserWaypoint)
	end
end

local function TrackedQuestID()
	local questID
	if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
		local ok, id = pcall(C_SuperTrack.GetSuperTrackedQuestID)
		questID = ok and Plain(id) or nil
	elseif GetSuperTrackedQuestID then
		local ok, id = pcall(GetSuperTrackedQuestID)
		questID = ok and Plain(id) or nil
	end
	-- the stand-in pin on the dock took the game's tracking from the quest
	if (not questID or questID == 0) and standIn and standIn.questID then
		local okL, index = true, true
		if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
			okL, index = pcall(C_QuestLog.GetLogIndexForQuestID, standIn.questID)
		end
		if okL and index then
			questID = standIn.questID
		end
	end
	-- The first quest in the tracker only when asked for (or when this client
	-- has no super-tracking at all); otherwise nothing tracked means no route.
	local canSuperTrack = (C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID) or GetSuperTrackedQuestID
	if (not questID or questID == 0) and (M.db.trackFirstWatched or not canSuperTrack)
		and C_QuestLog and C_QuestLog.GetQuestIDForQuestWatchIndex then
		local ok, id = pcall(C_QuestLog.GetQuestIDForQuestWatchIndex, 1)
		questID = ok and Plain(id) or nil
	end
	if questID == 0 then
		questID = nil
	end
	return questID
end

--------------------------------------------------------------------------------
-- The objectives themselves (user, 2026-09-23: "now start on the route to
-- quest objectives"): MelloUI_Companion/QuestObjectiveData.lua (Tools/build_
-- quest_objectives.py, cmangos classic-db) knows where each objective of a
-- Classic quest is done -- the creature to kill, the object to use, what
-- drops the item or sells it, the place to explore. The tracked quest's
-- unfinished objectives are matched to it by name; of their places the
-- nearest few are priced by route and the cheapest is the destination.
-- Re-chosen as the objectives change and every few seconds, so the route
-- moves on to the next spawn as the player works through them. A complete
-- quest, or one without data, keeps the game's own marker (the turn-in, the
-- quest area). The data is the companion's: loaded with the roads when a
-- quest is first tracked, and read from its global when asked for (nil until
-- then, or when the companion is missing: the game's marker then).
--
-- (2.1.52: the needed items -- an item to loot before an objective, its
-- sources in the objective's stead, the tracker's "First: ..." line -- went
-- with MelloUI's own quest data; the user, 2026-11-14: "Remove the First:
-- loot code". Questie's data names such an item, not the objective it is for.)
--------------------------------------------------------------------------------

local OBJECTIVE_RECHECK = 8     -- seconds between choosing again
local OBJECTIVE_PRICED = 3      -- the nearest this many places are priced by route
local OBJECTIVE_SPOT = 40       -- yards: an objective whose places all lie this close together is one spot
local objectiveChoice = {}      -- [questID] = { sig, at, cont, x, y, name }

-- A quest's entries, { { kind, name, alt, map, x1, y1, x2, y2, ... }, ... },
-- or nil: the one reader of
-- the companion's objective places, shared with the Quest List's objective
-- marks since 0.19.5 (MelloUI.QuestObjectives, Core/QuestObjectives.lua:
-- the decoding and its few kept quests moved there unchanged).
-- (looked up when asked, not bound at load: the file loads before the
-- modules in the game; a world that leaves it out has no objective places)
local function ObjectivesOf(questID)
	local QO = MelloUI.QuestObjectives
	return QO and QO.Of(questID) or nil
end

-- The data's entries still to do: each { kind, name, alt, map, points }, and
-- a signature of the open objectives (a new choice when it changes).
local function OpenObjectives(questID)
	local data = ObjectivesOf(questID)
	if not data then
		return nil
	end
	if C_QuestLog and C_QuestLog.IsComplete then
		local ok, done = pcall(C_QuestLog.IsComplete, questID)
		if ok and Plain(done) then
			return nil   -- the turn-in: the game's marker has it
		end
	end
	-- (each line: its text, finished and its index; an entry's line found by
	-- name, an item by the quest's one item line: MelloUI.QuestObjectives'
	-- Lines / ItemLine / Match, shared since 0.19.5)
	local QO = MelloUI.QuestObjectives
	local open = {}
	local texts = QO.Lines(questID)
	local itemLine = QO.ItemLine(data, texts)
	local anyMatched, sig = false, {}
	local function Open(i, entry)
		open[#open + 1] = entry
		sig[#sig + 1] = i
	end
	for i, entry in ipairs(data) do
		local kind = entry[1]
		local t = QO.Match(entry, texts, itemLine)
		if t then
			anyMatched = true
			if not t[2] then
				Open(i, entry)
			end
		elseif kind == 4 then
			-- an exploration objective has no line of its own: open until
			-- the quest is complete
			Open(i, entry)
		end
	end
	-- no line matched a name at all (another language, a renamed creature):
	-- every place of the quest rather than none
	if not anyMatched and #open == 0 and #texts > 0 then
		for i, entry in ipairs(data) do
			Open(i, entry)
		end
	end
	if #open == 0 then
		return nil
	end
	return open, table.concat(sig, ",")
end

-- The place to go for the quest's open objectives: continent yards and the
-- objective's name, or nil; nil and then true while the places cannot be
-- priced yet (the graph not built). Sixth: the objective is an area, not one
-- spot (0.15.0, the World Marker hides inside a quest's area: Beacon.InArea)
-- -- a place to explore, or places spread wider than OBJECTIVE_SPOT (creatures
-- to kill about a camp); one NPC or one object is a spot.
local function ObjectiveSpot(questID)
	local open, sig = OpenObjectives(questID)
	if not open then
		objectiveChoice[questID] = nil
		return nil
	end
	local c = objectiveChoice[questID]
	if c and c.sig == sig and GetTime() - c.at < OBJECTIVE_RECHECK then
		return c.cont, c.x, c.y, c.name, nil, c.area
	end
	local pcont, px, py = PlayerYards()
	if not pcont then
		return c and c.cont, c and c.x, c and c.y, c and c.name, nil, c and c.area
	end
	-- (0.17.1) the same objectives, and the player still within REPICK_MOVED
	-- yards of where they were chosen: kept (a walk chose again, and searched,
	-- every OBJECTIVE_RECHECK seconds)
	if c and c.sig == sig and c.pcont == pcont and Dist(px, py, c.px, c.py) < Search.REPICK_MOVED then
		return c.cont, c.x, c.y, c.name, nil, c.area
	end
	-- every place on the player's continent, nearest first
	local near = {}
	for _, entry in ipairs(open) do
		local wmap = entry[4]
		local name = (entry[2] ~= "" and entry[2]) or (entry[3] ~= "" and entry[3]) or nil
		local first, x0, y0, x1, y1 = #near + 1, nil, nil, nil, nil
		for i = 5, #entry - 1, 2 do
			local cont, x, y = YardsOfWorld(wmap, entry[i], entry[i + 1])
			if cont == pcont then
				near[#near + 1] = { d = Dist(px, py, x, y), cont = cont, x = x, y = y, wmap = wmap, wx = entry[i], wy = entry[i + 1],
					name = name }
				x0, y0 = math.min(x0 or x, x), math.min(y0 or y, y)
				x1, y1 = math.max(x1 or x, x), math.max(y1 or y, y)
			end
		end
		local area = entry[1] == 4 or (x0 ~= nil and (x1 - x0 > OBJECTIVE_SPOT or y1 - y0 > OBJECTIVE_SPOT))
		for k = first, #near do
			near[k].area = area
		end
	end
	if #near == 0 then
		objectiveChoice[questID] = nil
		return nil   -- all of it elsewhere: the game's marker leads the way
	end
	table.sort(near, function(a, b) return a.d < b.d end)
	local pick = near[1]
	-- the nearest few priced by route: the one past a river or a cliff loses
	if #near > 1 then
		local candidates = {}
		for i = 1, math.min(OBJECTIVE_PRICED, #near) do
			candidates[i] = { cont = near[i].wmap, wx = near[i].wx, wy = near[i].wy }
		end
		local ok, best, _, later = pcall(M.Cheapest, M, candidates)
		if ok and later then
			-- not priced yet (the roads are still going in): nothing chosen,
			-- so the first choice is the cheapest one, as ever
			return nil, nil, nil, nil, true
		end
		if ok and best and near[best] then
			pick = near[best]
		end
	end
	objectiveChoice[questID] = { sig = sig, at = GetTime(), cont = pick.cont, x = pick.x, y = pick.y, name = pick.name,
		area = pick.area, pcont = pcont, px = px, py = py }
	return pick.cont, pick.x, pick.y, pick.name, nil, pick.area
end

local QuestPointDestination   -- (below: the quest's destination at the game's own point for it)
local function ReadTrackedQuest()
	if destination and not destination.fromQuest and not destination.fromWaypoint then
		return
	end
	local questID
	if M.db.trackQuests then
		questID = TrackedQuestID()
	end
	-- stopped (M.StopRoute): no quest followed, nor the first tracked one,
	-- until the player focuses a quest again
	local stop = M.stopped
	if stop then
		local quest = SuperTrackState()
		if quest and (stop.cleared or quest ~= stop.quest) then
			M.stopped = nil
		else
			questID = nil
		end
	end
	if not questID then
		if destination and destination.fromQuest then
			destination = nil
			route = nil
			Redraw()
		end
		return
	end
	-- the objective itself, when the data knows where it is done (the
	-- companion's data, loaded now if it is not yet, the roads with it)
	Build.Want()
	local ocont, ox, oy, oname, later, area = ObjectiveSpot(questID)
	if later then
		-- chosen by route once the roads are in (Build.Replan), or once its
		-- search has ended (0.17.1: one that went on in the next frames);
		-- nothing changes until then
		if Build.ready then
			Search.RepickSoon()
		end
		-- (2.1.63; the user, 2026-11-21: a guide's step handed to its quest while the roads loaded, "the look of the
		-- arrow and the world marker changed to default", back "after about 15 seconds") a quest not followed yet: the
		-- game's own point stands for it meanwhile, so the World Marker hangs on it at once; the route waits for the roads
		if not (destination and destination.fromQuest and destination.questID == questID) then
			QuestPointDestination(questID)
		end
		return
	end
	if ocont then
		local same = destination and destination.fromQuest and destination.questID == questID
		if same and destination.cont == ocont and Dist(destination.x, destination.y, ox, oy) < 1 then
			return
		end
		local title
		if C_QuestLog and C_QuestLog.GetTitleForQuestID then
			local ok, t = pcall(C_QuestLog.GetTitleForQuestID, questID)
			title = ok and Plain(t) or nil
		end
		-- (`area`: an objective area, not one spot: the World Marker hides
		-- inside it, Beacon.InArea)
		destination = { cont = ocont, x = ox, y = oy, fromQuest = true, questID = questID, objective = oname,
			area = area and true or false, label = M.IconMark("quest_mark", 16) .. " " .. (oname or title or "quest") }
		-- announced once per quest, not at every next spawn
		local notice
		if oname then
			notice = M.F("Tracking quest %s: %s, {dist} away", title or "", oname)
		else
			notice = M.F("Tracking quest %s, {dist} away", title or "")
		end
		Plan(true, not same, M.IconMark("quest_mark", 22) .. "  " .. notice)
		return
	end
	QuestPointDestination(questID)
end

-- (the quest's destination at the game's own point for it, when the data knows no place of its own -- and, 2.1.63,
-- while the data's places wait for the roads to choose one: ReadTrackedQuest)
QuestPointDestination = function(questID)
	local mapID, px, py = QuestObjectivePoint(questID)
	if not mapID then
		if destination and destination.fromQuest and destination.questID == questID then
			destination = nil
			route = nil
			Redraw()
		end
		return
	end
	if destination and destination.fromQuest and destination.questID == questID and destination.mapID == mapID
		and math.abs(destination.mx - px) < 0.0005 and math.abs(destination.my - py) < 0.0005 then
		return
	end
	local cont, x, y = ToYards(mapID, px, py)
	if not cont then
		M.CannotPlace(mapID, "point")
		return
	end
	local title
	if C_QuestLog and C_QuestLog.GetTitleForQuestID then
		local ok, t = pcall(C_QuestLog.GetTitleForQuestID, questID)
		title = ok and Plain(t) or nil
	end
	-- (`area` false: the game's own point says nothing of an area or one
	-- spot, and its quest blob is drawn round one NPC or object too, so the
	-- World Marker stays on it as on any spot; review, 2026-09-28. Hidden
	-- where the data says area (ObjectiveSpot), and once a spot is reached:
	-- M.QuestSpotArrive, the user's word of 2026-10-13)
	destination = { cont = cont, x = x, y = y, mapID = mapID, mx = px, my = py, fromQuest = true, questID = questID,
		area = false, label = M.IconMark("quest_mark", 16) .. " " .. (title or "quest") }
	Plan(true, true, M.IconMark("quest_mark", 22) .. "  " .. M.F("Tracking quest %s, {dist} away", title or ""))
end

-- The waypoint the client shows is the destination; Blizzard's own map clicks
-- count too, not only the Quest List's. Without one, the tracked quest is.
local function ReadWaypoint()
	if not (C_Map.HasUserWaypoint and C_Map.GetUserWaypoint) then
		ReadTrackedQuest()
		return
	end
	-- (2.1.117) a pin of MelloUI's waits to go up (MelloUI.Safe.SetPin: the pad, the game's map open): the pin the
	-- game still has is the one before it, not a new pick -- read again when the waiting one is set
	if MelloUI.Safe.HeldPin() then
		return
	end
	if M.PartyView.Leftover() then
		return
	end
	if StandIn.GiveBackSaved() then
		return   -- the pin given back is read on its USER_WAYPOINT_UPDATED
	end
	local okH, has = pcall(C_Map.HasUserWaypoint)
	if not okH or not has then
		if destination and destination.fromWaypoint then
			destination = nil
			route = nil
			Redraw()
		end
		ReadTrackedQuest()
		return
	end
	local ok, point = pcall(C_Map.GetUserWaypoint)
	if not ok or type(point) ~= "table" then
		return
	end
	local mapID = Plain(point.uiMapID)
	local px, py = VectorXY(point.position)
	if not (mapID and px and py) then
		return
	end
	-- the party view's own pin: no destination
	if M.PartyView.mine and M.PartyView.IsPlace(ToYards(mapID, px, py)) then
		ReadTrackedQuest()
		return
	end
	-- the stand-in on the dock: the destination stays the one beyond it
	if StandIn.IsPin(mapID, px, py) then
		if not (destination and destination.fromQuest) then
			return
		end
		ReadTrackedQuest()
		return
	end
	if destination and destination.mapID == mapID and destination.mx and destination.my
		and math.abs(destination.mx - px) < 0.003 and math.abs(destination.my - py) < 0.003 then
		return
	end
	local cont, x, y = ToYards(mapID, px, py)
	if not cont then
		M.CannotPlace(mapID, "point")
		return
	end
	-- (2.1.119; a player's hitches: a book finder setting its pin again and again) the same spot named on another map
	-- (the zone's, then the continent's) is the same destination: no search again
	if destination and destination.fromWaypoint and destination.cont == cont
		and Dist(destination.x, destination.y, x, y) < Search.SAME_PIN then
		destination.streets = destination.streets or Search.UnderMap(destination.mapID) or nil
		if M.Ground.Dig(cont, destination.x, destination.y) then
			destination.floor = Search.GoalLayer(destination)
		end
		destination.mapID, destination.mx, destination.my = mapID, px, py
		return
	end
	M.stopped = nil   -- (a new pin: the player's pick, M.StopRoute)
	destination = { cont = cont, x = x, y = y, mapID = mapID, mx = px, my = py, fromWaypoint = true,
		label = M.IconMark("goal_pin", 16) .. " " .. M.Tr("map pin") }
	Plan(true, true)
end

-- (0.17.1) The tracked quest's pick waited for its search (one that went on
-- in the next frames): read again once it has ended, once however often it
-- was asked (the search's answer is kept a moment: M:Cheapest)
function Search.Repick()
	Search.repickDue = false
	if M.isEnabled then
		ReadWaypoint()
	end
end

function Search.RepickSoon()
	if not Search.repickDue then
		Search.repickDue = true
		M:WhenReady(Search.Repick)
	end
end

-- A candidate is { mapID, x, y } (map fraction) or { cont, wx, wy } (world
-- coordinates as the client tables give them). Returns continent-map yards.
local function CandidateYards(c)
	if c.mapID then
		return ToYards(c.mapID, c.x, c.y)
	end
	if c.cont then
		return YardsOfWorld(c.cont, c.wx, c.wy)
	end
	return nil
end

-- Continent yards -> the zone (or city) map holding the point and the
-- position on it, for placing a pin.
local function MapPointOfYards(cont, yx, yy)
	local w, h = WorldSize(cont)
	local cx, cy = yx / w, yy / h
	if C_Map.GetMapInfoAtPosition then
		local ok, info = pcall(C_Map.GetMapInfoAtPosition, cont, cx, cy)
		local zone = ok and type(info) == "table" and Plain(info.mapID) or nil
		if zone and zone ~= cont then
			local r = RectOn(zone, cont)
			if r then
				local x, y = (cx - r[1]) / (r[2] - r[1]), (cy - r[3]) / (r[4] - r[3])
				if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
					-- One level deeper for a city inside the zone.
					local okC, cinfo = pcall(C_Map.GetMapInfoAtPosition, zone, x, y)
					local child = okC and type(cinfo) == "table" and Plain(cinfo.mapID) or nil
					if child and child ~= zone then
						local r2 = RectOn(child, cont)
						if r2 then
							local x2, y2 = (cx - r2[1]) / (r2[2] - r2[1]), (cy - r2[3]) / (r2[4] - r2[3])
							if x2 >= 0 and x2 <= 1 and y2 >= 0 and y2 <= 1 then
								return child, x2, y2
							end
						end
					end
					return zone, x, y
				end
			end
		end
	end
	return cont, cx, cy
end

--------------------------------------------------------------------------------
-- Another continent (user, 2026-09-23: the beam and the World Marker "get
-- stuck in the middle of the screen" while the tracked place is on another
-- continent; "it should mark me the location to the boat in Booty Bay"). The
-- game's navigation frame, which the marker hangs on, has no place on screen
-- for a point on another continent. While the destination lies there, the
-- map pin goes on the dock where the route leaves the player's continent (a
-- stand-in, super-tracked, so the game's frame and the marker show the boat);
-- what was there before -- the player's own pin, or the tracked quest -- is
-- given back on reaching the destination's continent, or when the World
-- Marker is switched off. Removing the stand-in pin ends it like any pin;
-- a quest it held is the game's to track again (the player chose the quest,
-- not Route's pin), and no stand-in goes up again for the same thing until
-- that changes (0.15.0: it came straight back). Only a quest the game
-- tracked is held and given back: one followed as the first tracked quest
-- (Fall Back To The First Tracked Quest) was never the game's.
-- Kept in the saved settings, so a reload on the way still gives it back.
-- (Until 2.1.52 the same pin stood on a needed item's source too; that went
-- with MelloUI's own quest data.)
-- (2.1.63: only on Route's own pin, /route gamepoint -- by default the game's own point stands, its height right on
-- the client of 2026-11 and a hill above it no longer read as the point off the ground: QuestPointOffGround)
-- The same pin stands on a followed quest's own place once the game's point for quests is
-- seen off the ground (2026-10-04, the user's video and /route pin: this
-- client puts a quest's point at height 0 -- 166 yd under Thunder Bluff's
-- mesa, 40-60 under Mulgore's plain -- so the marker, hung on the game's
-- frame, sank into the ground; the game sets a map pin on the ground, the
-- vendors' stand-ins stood on them). Seen once -- the game's distance to its
-- point more than OFF_GROUND above the flat one on the map allows -- it holds
-- for the session (StandIn.offGround): the pin on Route's own spot, so the
-- marker stands on the ground and on the place the route goes to. Inside a
-- quest's area the marker still hides (Beacon.InArea: s.spot).
-- The game takes a map pin down itself when the player reaches it (its
-- SuperTrackedFrame on NAVIGATION_DESTINATION_REACHED clears every super-
-- track; 2026-10-31, the user's Marla's Last Wish: passing Samuel Fipps'
-- place read as the player removing Route's pin, so it never came back and
-- the marker sat on the grave under Samuel's name). A quest's own stand-in
-- -- its spot (s.step) -- reached so is not
-- dismissed: held down while the player is near (the marker waits, as on
-- arriving) and put up again once they are twice that far, or the step moves
-- on (StandIn.Reached, held).
--------------------------------------------------------------------------------

-- in a block: its helpers stay out of the main chunk's 200 locals
do
	local STAND_IN_MOVE = 30   -- yards: a new exit dock this far from the pin moves it
	local SPOT_MOVE = 8        -- yards: a quest's place this far from its stand-in moves it
	local OFF_GROUND = 15      -- yards: the game's point this far above or below the ground is off it
	local REACHED_FOR = 3      -- seconds: the game's "reached" this recent took a quest's stand-in down (StandIn.Reached)
	local REACHED_NEAR = 60    -- yards: ... only while the player is this near it (the game's word was for this pin)
	-- the stand-in the player took away ("<questID>:<item>" for a needed
	-- item's source, "<questID>:dock"): none put up for it again meanwhile
	local dismissed = nil
	-- a quest's stand-in the game took down as the player reached it: { key,
	-- cont, x, y, far }, put up again once the player is `far` yards off it
	local held = nil

	-- Beside the settings, not in them: a journey's state has no place in the
	-- settings backup
	local function SaveStandIn(value)
		if type(MelloUI.db) == "table" then
			MelloUI.db.routeStandIn = value
		end
	end

	-- The map pin, as continent yards and as the map point it was set on
	StandIn.PinYards = function()
		if not (C_Map.HasUserWaypoint and C_Map.GetUserWaypoint) then
			return nil
		end
		local okH, has = pcall(C_Map.HasUserWaypoint)
		if not (okH and Plain(has)) then
			return nil
		end
		local ok, point = pcall(C_Map.GetUserWaypoint)
		if not ok or type(point) ~= "table" then
			return nil
		end
		local mapID = Plain(point.uiMapID)
		local px, py = VectorXY(point.position)
		if not (mapID and px and py) then
			return nil
		end
		local cont, x, y = ToYards(mapID, px, py)
		return cont, x, y, mapID, px, py
	end

	-- (the party view's own pin is none: M.PartyView.Put)
	local function WaypointYards()
		local cont, x, y, mapID, px, py = StandIn.PinYards()
		if M.PartyView.IsPlace(cont, x, y) then
			return nil
		end
		return cont, x, y, mapID, px, py
	end

	local function IsPlace(s, cont, x, y)
		return s ~= nil and cont ~= nil and s.cont == cont and Dist(s.x, s.y, x, y) < 5
	end

	StandIn.IsPin = function(mapID, px, py)
		if not standIn then
			return false
		end
		local cont, x, y = ToYards(mapID, px, py)
		return IsPlace(standIn, cont, x, y)
	end

	-- The map pin on a map point, super-tracked (2.1.117: through the one setter, MelloUI.Safe.SetPin -- a pin the
	-- game's map would have to make a frame for in the Gamepad UI waits there and counts as set)
	local function SetPin(mapID, mx, my)
		return (MelloUI.Safe.SetPin(mapID, mx, my))
	end

	-- The dock where the route leaves the player's continent, and its label
	local function ExitDock(cont)
		local points = route and route.points
		if not points then
			return nil
		end
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			if a[1] == cont and b[1] ~= cont then
				local index = type(a[5]) == "string" and tonumber(a[5]:match("^D(%d+)$"))
				local dock = index and docks and docks[index]
				return a, dock and dock.label
			end
		end
		return nil
	end

	-- (2.1.119, Pathfinding 2.0 Beta; the user, 2026-12-09: "the hud marker doesn't direct you to the actual spot you
	-- need to go next -- the flypoint") the way's hops: each flight master or dock the route leaves from (a point "T..."
	-- or "D..." whose next is flown or sailed, or on another continent). Flights flown on from a landing are the same
	-- hop (the game flies them in one go); a landing is no hop of its own.
	local function IsHop(points, i)
		local a, b = points[i], points[i + 1]
		if not (a and b and type(a[5]) == "string") then
			return false
		end
		if b[4] == "port" then
			return true   -- (2.1.128: the Hearthstone or a teleport, cast where you stand)
		end
		if b[4] == "flight" then
			return a[4] ~= "flight"   -- (a flight the graph learned leaves from a graph node at the flight master)
		end
		return a[5]:match("^[TD]%d+$") ~= nil and (b[4] == "boat" or a[1] ~= b[1])
	end

	-- the flight point a learned flight leaves from: the nearest on its continent, within 120 yards
	local function TaxiAt(a)
		local best, bestD = nil, 120
		for id, t in pairs(taxis or {}) do
			local d = t.cont == a[1] and Dist(t.x, t.y, a[2], a[3])
			if d and d < bestD then
				best, bestD = id, d
			end
		end
		return best
	end

	-- a hop's names: the flight master's whole label (its place's name), or the dock's label as ExitDock gives it
	local function HopLabel(a, b)
		if b and b[4] == "port" then
			return nil, M.IconMark("svc_inn", 16) .. " " .. (b[7] and b[7].label or M.Tr("Hearthstone"))
		end
		local kind, id = a[5]:match("^([TD])(%d+)$")
		id = tonumber(id) or TaxiAt(a)
		if kind == "D" then
			local dock = docks and docks[id]
			return dock and dock.label, nil
		end
		local node = taxis and taxis[id]
		local short = M.flight.Short
		local name = node and ((short and short(node.name)) or node.name)
		return nil, M.IconMark("goal_pin", 16) .. " " .. M.F("Flight master: %s", name or M.Tr("the flight point"))
	end

	-- The next hop on the player's continent, from where they are on the route (its progress), its label (the dock's,
	-- translated when drawn) or its whole label (a flight master's), and how many places are still ahead (the hops and
	-- the destination). In the air: the way after the landing (the flight's end on the route); a flight to a place
	-- the route does not land at: nil and `keep` (the stand-in left as it is until the landing)
	local function NextHop(cont)
		local points = route and route.points
		if not points then
			return nil
		end
		local from = route.progress or 1
		local F = M.flight
		local air = F.active or (Travel.OnTaxi() and F.pending) or nil
		if air or Travel.OnTaxi() then
			local at = nil
			for i = 1, #points do
				if air and air.to and points[i][5] == "T" .. air.to then
					at = i
					break
				end
			end
			if not at then
				return nil, nil, nil, nil, true
			end
			from = at
		end
		local first, ahead = nil, 1
		for i = math.max(1, from), #points - 1 do
			if IsHop(points, i) then
				ahead = ahead + 1
				first = first or i
			end
		end
		local hop = first and points[first]
		if not (hop and hop[1] == cont) then
			return nil, nil, nil, ahead
		end
		local label, whole = HopLabel(hop, points[first + 1])
		return hop, label, whole, ahead
	end

	-- Which hop of how many (StandIn.count = { x, n }, while n > 1): the count fixed at the first plan for a
	-- destination (the same quest or table, at the same place), so a plan anew from midway (its hubs behind left
	-- out) keeps counting; a hop more found later raises it
	local function CountHops(d, ahead)
		if not (d and ahead) then
			StandIn.count = nil
			return
		end
		local m = StandIn.hopMemo
		local same = m and m.cont == d.cont and Dist(m.x, m.y, d.x, d.y) < 50
			and ((d.questID and m.questID == d.questID) or m.d == d)
		if not same then
			m = { d = d, questID = d.questID, cont = d.cont, x = d.x, y = d.y, hops = ahead }
			StandIn.hopMemo = m
		end
		local done = math.max(0, m.hops - ahead)
		m.hops = math.max(m.hops, done + ahead)
		StandIn.count = m.hops > 1 and { done + 1, m.hops } or nil
	end
	StandIn.Hops = function(cont)   -- (for the dump: the next hop, its label and the count)
		local hop, label, whole, ahead, keep = NextHop(cont)
		return hop, whole or label, ahead, keep
	end

	-- The game's tracking back on the quest a stand-in held: only while the
	-- quest is still in the log (review, 2026-09-28: one abandoned meanwhile
	-- was tracked again, and nothing was followed)
	local function TrackQuest(questID)
		if not (questID and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID) then
			return
		end
		if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
			local ok, index = pcall(C_QuestLog.GetLogIndexForQuestID, questID)
			if not (ok and index) then
				return
			end
		end
		if securecallfunction then
			securecallfunction(C_SuperTrack.SetSuperTrackedQuestID, questID)
		else
			pcall(C_SuperTrack.SetSuperTrackedQuestID, questID)
		end
	end
	-- (2.1.63) for a guide's step whose quest is in the log (Guides.lua's Guide.Step: the game's own point, not a pin)
	M.TrackQuest = TrackQuest
	-- (2.1.63) the game's tracking of that quest let go again (the step's right-click, Guide.Unpin): only while it
	-- still tracks that one
	M.UntrackQuest = function(questID)
		local quest = SuperTrackState()
		if not (quest and quest == questID and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID) then
			return
		end
		if securecallfunction then
			securecallfunction(C_SuperTrack.SetSuperTrackedQuestID, 0)
		else
			pcall(C_SuperTrack.SetSuperTrackedQuestID, 0)
		end
	end

	-- The stand-in off; with `giveBack`, the pin or the quest that was tracked
	-- before is tracked again (only while the pin is still the stand-in)
	local function EndStandIn(giveBack)
		local s = standIn
		standIn = nil
		SaveStandIn(nil)
		if not (s and giveBack) then
			return
		end
		if not IsPlace(s, WaypointYards()) then
			return
		end
		-- (2.1.117) a newer pin of the player's waits to go up (MelloUI.Safe.SetPin): it takes the dock's place
		-- itself -- the pin before it given back now would be read as a newer pick than it
		if MelloUI.Safe.HeldPin() then
			return
		end
		if s.pin then
			SetPin(s.pin[1], s.pin[2], s.pin[3])
			return
		end
		-- the quest first: with the pin cleared before, nothing would be tracked for a moment
		TrackQuest(s.questID)
		if C_Map.ClearUserWaypoint then
			pcall(C_Map.ClearUserWaypoint)
		end
	end

	-- Whether the game's point for the followed quest is off the ground (see
	-- the top): measured while the game tracks the quest, kept once seen
	local function QuestPointOffGround(d)
		-- (2.1.63; the user, 2026-11-21, two pictures from a hill in Tirisfal: "its place at our character height",
		-- the game's own marker on the turn-in; the test: "works like a charm", then "Can we make it ... automatically
		-- enable this for all users") the game's own point for a quest kept by default, its height too -- the check below
		-- also measures how far the player stands above or below the point (a hill trips it; the client gives the player
		-- no height to tell them apart), and the pin put up then is drawn at the player's height. /route gamepoint
		-- switches back to Route's own pin (questOwnPin), for a place where the game's point lies under the ground
		if not (M.db and M.db.questOwnPin) then
			return false
		end
		if StandIn.offGround then
			return true
		end
		local quest = SuperTrackState()
		if not (quest and quest == d.questID and C_Navigation and C_Navigation.GetDistance) then
			return false
		end
		local okD, dist = pcall(C_Navigation.GetDistance)
		dist = okD and Plain(dist) or nil
		local mapID, mx, my = QuestObjectivePoint(quest)
		if not (dist and mapID) then
			return false
		end
		local cont, x, y = ToYards(mapID, mx, my)
		local pcont, px, py = PlayerYards(true)
		if not (cont and cont == pcont) then
			return false
		end
		local flat = Dist(px, py, x, y)
		if dist * dist - flat * flat > OFF_GROUND * OFF_GROUND then
			StandIn.offGround = true
		end
		return StandIn.offGround == true
	end

	-- (`whole`: the marker's whole label, a quest's own place's; `spot`:
	-- the quest's own place; `step`: either, the quest's step's own place, not
	-- a dock; `key`: what it stands for, Update's -- dismissed as that)
	local function PlaceStandIn(dock, label, whole, spot, step, key, labelKey, labelPrefix)
		-- (2.1.117) not while a pin waits to go up, or this one would have to (MelloUI.Safe.SetPin): the pin there is
		-- would be kept as the player's own, and the stand-in's own place is read from the game's pin -- Update asks
		-- again
		if MelloUI.Safe.HeldPin() or MelloUI.Safe.PinNeedsFrame() then
			return
		end
		local mapID, mx, my = MapPointOfYards(dock[1], dock[2], dock[3])
		local before = standIn
		local s = { cont = dock[1], x = dock[2], y = dock[3], spot = spot, step = step, key = key,
			-- (a dock the data has no label for: "the boat", as before the labels were translated when drawn)
			label = whole, labelKey = labelKey or (not whole and (label or "the boat")),
			labelPrefix = labelPrefix or (not whole and (M.IconMark("goal_pin", 16) .. " ")) }
		if before then
			s.pin, s.questID = before.pin, before.questID
			-- (2026-10-04) another quest meanwhile: the one to give back is that one,
			-- if the game tracks it -- the pin before stays the player's own
			if destination.fromQuest and before.questID ~= destination.questID then
				local quest = SuperTrackState()
				s.questID = quest == destination.questID and quest or nil
			end
		else
			-- what to give back: the pin there was (the player's own), the quest
			-- the game tracks (not one Route follows as the first tracked quest:
			-- the game never tracked it, and holding it kept Route on it when the
			-- tracker's order changed)
			local cont, _, _, pm, px, py = WaypointYards()
			if cont then
				s.pin = { pm, px, py }
			end
			local quest = SuperTrackState()
			s.questID = destination.fromQuest and quest == destination.questID and quest or nil
		end
		-- known before the pin is set: its USER_WAYPOINT_UPDATED reads it
		standIn = s
		if not SetPin(mapID, mx, my) then
			standIn = before
			return
		end
		SaveStandIn({ cont = s.cont, x = s.x, y = s.y, pin = s.pin, questID = s.questID })
		-- (0.18.4) the marker, standing for the same destination, glides there
		if StandIn.Moved then
			StandIn.Moved()
		end
	end

	-- Whether Route's own pin should stand for the destination but is not up
	-- there yet (2026-10-04, the user's video: on a quest picked in the tracker
	-- the marker showed on the game's point, sunk, then hopped to Route's pin):
	-- the marker waits for it (NavIsOurs). Not for a quest whose pin the player
	-- took away
	StandIn.Pending = function(d)
		if not (StandIn.offGround and d and d.fromQuest and not crossContinent and M.isEnabled and M.db.worldMarker) then
			return false
		end
		if dismissed and dismissed:find("^" .. tostring(d.questID) .. ":") then
			return false
		end
		return not (standIn and standIn.cont == d.cont and Dist(standIn.x, standIn.y, d.x, d.y) < STAND_IN_MOVE)
	end

	-- A stand-in left from before a reload: given back once the pins are known
	StandIn.GiveBackSaved = function()
		local saved = MelloUI.db and MelloUI.db.routeStandIn
		if standIn or type(saved) ~= "table" then
			return false
		end
		local cont, x, y = WaypointYards()
		if not cont then
			return false
		end
		if not IsPlace(saved, cont, x, y) then
			SaveStandIn(nil)
			return false
		end
		standIn = saved
		EndStandIn(true)
		return true
	end

	-- The game said the player reached the place it navigates to
	-- (NAVIGATION_DESTINATION_REACHED; `isWaypoint`, a step on the game's own
	-- way there, it never clears for): heard as it comes, read by Update
	StandIn.Reached = function(isWaypoint)
		if standIn and Plain(isWaypoint) ~= true then
			StandIn.reachedAt = GetTime()
		end
	end

	-- A quest's stand-in the game just took down on reaching it (see the
	-- top): ended without dismissing it, the quest it held tracked again so it
	-- stays followed, and held down until the player is twice as far off it
	-- (twice Arrived Within at least); a pin the game left there untracked
	-- goes too, so the one put up again is tracked
	local function TakenDownByGame(cont, px, py)
		local at, s = StandIn.reachedAt, standIn
		StandIn.reachedAt = nil
		if not (at and s and (s.step or s.hop) and GetTime() - at < REACHED_FOR and s.cont == cont and px) then
			return
		end
		local away = Dist(px, py, s.x, s.y)
		if away > REACHED_NEAR then
			return
		end
		held = { key = s.key, cont = s.cont, x = s.x, y = s.y, far = 2 * math.max(tonumber(M.db.arrive) or 25, away) }
		-- (2.1.119) a hop reached (Pathfinding 2.0 Beta): the player's own pin or quest given back, so the way on
		-- stays theirs (a pin cleared would end the route at the flight master)
		if s.hop then
			EndStandIn(true)
			return
		end
		EndStandIn(false)
		if IsPlace(s, WaypointYards()) and C_Map.ClearUserWaypoint then
			pcall(C_Map.ClearUserWaypoint)
		end
		if not WaypointYards() and not SuperTrackState() then
			TrackQuest(s.questID)
		end
	end

	StandIn.Update = function()
		local cont, px, py = PlayerYards()
		if not cont then
			return
		end
		local d = destination
		crossContinent = d ~= nil and d.cont ~= cont
		-- (2026-10-04) a followed quest's own place, the game's point for it off the ground
		local atSpot = not crossContinent and d ~= nil and d.fromQuest and M.isEnabled
			and M.db.worldMarker and QuestPointOffGround(d)
		-- (2.1.128) a player followed: no pin of the game's on them (M:NavigateToPlayer), so a stand-in on them that
		-- moves with them -- the World Marker's place and its distance are the game's navigation to a pin
		local chasing = not crossContinent and d ~= nil and d.chase ~= nil and M.isEnabled and M.db.worldMarker
		if chasing then
			atSpot = true
		end
		-- (2.1.119, Pathfinding 2.0 Beta) the next flight master or dock on the way, before a quest's own spot
		local hop, hopLabel, hopWhole, ahead, keep
		-- (a player followed: their route ours while it is planned again to where they went, M.Chase)
		local ours = d ~= nil and route and route.dest and route.dest[1] == d.cont
			and (d.chase or Dist(route.dest[2], route.dest[3], d.x, d.y) < 1)
		if M.isEnabled and M.db.worldMarker and M.db.pathfinding2 and ours then
			hop, hopLabel, hopWhole, ahead, keep = NextHop(cont)
			if keep then
				return   -- in the air to a place the route does not land at: as it is until the landing
			end
			if hop then
				atSpot = false
			end
		end
		CountHops(ours and M.isEnabled and M.db.pathfinding2 and d or nil, ahead)
		local want = (crossContinent or atSpot or hop ~= nil) and M.isEnabled and M.db.worldMarker
		-- what a stand-in would stand for, for a quest (`dismissed`); a hop's, for any destination
		local key = hop and ("hop:" .. hop[5]) or (want and d.fromQuest and (d.questID .. ":" .. (atSpot and "spot" or "dock")))
			or (want and chasing and ("chase:" .. d.chase.want)) or nil
		-- (2026-10-31) taken down by the game on reaching it: not the player's doing
		TakenDownByGame(cont, px, py)
		-- the stand-in pin removed or replaced (by the player): no longer ours;
		-- removed, with nothing else tracked, the quest it held is tracked again.
		-- Dismissed as what it stood for, not as what is wanted now (2026-10-31:
		-- another quest picked in the tracker takes the last one's pin away,
		-- DropPinForTrackedQuest, and the new quest's own was dismissed before it
		-- ever went up -- the marker on the game's point for it, under its
		-- needed item's source's name)
		if standIn and not IsPlace(standIn, WaypointYards()) then
			local s = standIn
			EndStandIn(false)
			dismissed = s.key
			if not WaypointYards() and not SuperTrackState() then
				TrackQuest(s.questID)
			end
		elseif dismissed ~= key then
			dismissed = nil
		end
		if key and key == dismissed then
			return
		end
		-- held down after the game's arrival: until the player walks off, or
		-- the step is another (the item looted, another quest, the marker off)
		if held then
			if held.key ~= key or held.cont ~= cont or Dist(px, py, held.x, held.y) > held.far then
				held = nil
			else
				return
			end
		end
		if want and atSpot then
			local near = chasing and (d.chase.how == "group" and M.Chase.PIN_GROUP or M.Chase.PIN_MOVE) or SPOT_MOVE
			if standIn and standIn.cont == d.cont and Dist(standIn.x, standIn.y, d.x, d.y) < near and standIn.spot then
				standIn.label, standIn.labelKey, standIn.labelPrefix, standIn.key = d.label, d.labelKey, d.labelPrefix, key
				return
			end
			PlaceStandIn({ d.cont, d.x, d.y }, nil, d.label, true, true, key, d.labelKey, d.labelPrefix)
			return
		end
		local dock, label, whole
		if hop then
			dock, label, whole = hop, hopLabel, hopWhole
		elseif want and route and route.dest and route.dest[1] == d.cont
			and (d.chase or Dist(route.dest[2], route.dest[3], d.x, d.y) < 1) then
			dock, label = ExitDock(cont)
		end
		if not dock then
			-- on the destination's continent, or the marker off: the old pin back
			-- (with no route yet the stand-in waits for one)
			if standIn and not want then
				EndStandIn(true)
			end
			return
		end
		if standIn and standIn.cont == dock[1] and Dist(standIn.x, standIn.y, dock[2], dock[3]) < STAND_IN_MOVE then
			return
		end
		PlaceStandIn(dock, label, whole, nil, nil, key)
		if hop and standIn and standIn.key == key then
			standIn.hop = true   -- (reached, given back and held: TakenDownByGame)
		end
	end

	-- (2.1.63) the game's own point for a quest (the default) or Route's own pin where it seems off the ground
	-- (/route gamepoint, saved as questOwnPin): a stand-in up on a quest's own place given back at once (the game tracks
	-- the quest again, the marker on its point); measured anew on Route's own pin
	StandIn.SetGamePoint = function(on)
		M.db.questOwnPin = not on or nil
		M.db.questGamePoint = nil   -- (the test's key before it was the default)
		StandIn.offGround = nil
		StandIn.Update()
	end

	-- The route cleared: the stand-in on the dock goes with it. A quest it
	-- held is tracked by the game again first, as it was before the pin went
	-- up (review, 2026-09-28: the Services bar's Stop Route left nothing
	-- tracked, only while the pin was up); the tracker's click, letting go of
	-- the quest, takes the game's tracking off it right after.
	StandIn.Drop = function()
		local s = standIn
		held = nil
		if s then
			EndStandIn(false)
			if IsPlace(s, WaypointYards()) then
				if not s.pin then
					TrackQuest(s.questID)
				end
				if C_Map.ClearUserWaypoint then
					pcall(C_Map.ClearUserWaypoint)
				end
			end
		end
	end
end

-- Route to a candidate; with `pin`, also place the map waypoint there so the
-- map and the waypoint arrow show it (removing the pin ends the route).
function M:SetDestinationTo(candidate, label, pin, noticeText, labelKey, labelPrefix)
	local cont, x, y = CandidateYards(candidate)
	if not cont then
		-- (a point on a map with no place: said once; its caller falls back)
		if candidate.mapID then
			M.CannotPlace(candidate.mapID, "point")
		end
		return false
	end
	local mapID, mx, my = candidate.mapID, candidate.x, candidate.y
	if not mapID then
		mapID, mx, my = MapPointOfYards(cont, x, y)
	end
	M.stopped = nil   -- (a destination chosen: the player's pick, M.StopRoute)
	destination = { cont = cont, x = x, y = y, mapID = mapID, mx = mx, my = my, label = label,
		labelKey = labelKey, labelPrefix = labelPrefix }
	if pin and mapID then
		-- (2.1.117) through the one setter (MelloUI.Safe.SetPin): with the pad and the game's map open, a pin the map
		-- would have to make a frame for waits until it need not -- the way is planned now either way, and the pin is
		-- the destination's own from the moment it is up (not for a destination picked meanwhile)
		local mine = destination
		MelloUI.Safe.SetPin(mapID, mx, my, function(okSet)
			if destination ~= mine then
				return
			end
			-- only a waypoint that is really there makes the destination its
			-- own: otherwise the next tick saw no waypoint and dropped it
			local okHas, has = pcall(C_Map.HasUserWaypoint)
			mine.fromWaypoint = (okSet and (not C_Map.HasUserWaypoint or (okHas and has))) and true or nil
		end, function()
			return destination == mine
		end)
	end
	Plan(true, true, noticeText)
	return true
end

-- Straight-line yards from the player, or nil when on another continent.
-- `sameFrame`: the player's place already asked this frame is used again
-- (a scan over many candidates asks the game once, not once each).
function M:DistanceTo(candidate, sameFrame)
	local pcont, px, py = PlayerYards(sameFrame)
	local cont, x, y = CandidateYards(candidate)
	if not (pcont and cont) then
		return nil
	end
	if cont ~= pcont then
		return nil, true
	end
	return Dist(px, py, x, y)
end

-- Index and cost (seconds) of the candidate cheapest to reach by route. While
-- the graph is still being built (the first route of the session): nil, nil,
-- true -- not priced yet; M:WhenReady makes the choice once it can be.
-- costs (optional, 0.17.0): a table filled with every candidate's cost
-- ([i] = seconds, nil where none), for a caller's own rule (Services' zone)
-- (0.17.1) Every candidate is priced in ONE search (Search.Price), as a job:
-- one that goes on in the next frames answers nil, nil, true as well, and
-- M:WhenReady runs once it has ended. Its answer is kept PRICE_KEEP seconds
-- for the same places while the player is within PRICE_NEAR yards of where
-- it was asked, so that next ask has it at once. A candidate with no way at
-- all costs its straight line on foot, as before; one the search stopped
-- short of (far dearer than the cheapest) none.
function M:Cheapest(candidates, costs)
	local pcont, px, py, pmap = PlayerYards()
	if not pcont then
		return nil
	end
	local sUnder = Search.LayerAt(pmap, pcont, px, py)
	if not Build.Ready() then
		Build.Loading()   -- (the notice while it lasts)
		return nil, nil, true
	end
	local places, index, parts = {}, {}, {}
	for i, c in ipairs(candidates) do
		local cont, x, y = CandidateYards(c)
		if cont then
			local n = #places + 1
			places[n], index[n] = { cont, x, y, Search.LayerAt(c.mapID, cont, x, y) }, i
			parts[n] = string.format("%d:%.0f:%.0f", cont, x, y)
		end
	end
	local sig = table.concat(parts, " ")
	local kept = Search.priced[sig]
	if not (kept and kept.scont == pcont and GetTime() - kept.at < Search.PRICE_KEEP
		and Dist(px, py, kept.sx, kept.sy) <= Search.PRICE_NEAR and kept.sUnder == sUnder) then
		local pending = Search.pricing[sig]
		if pending and not pending.ended then
			return nil, nil, true   -- (asked for already: its answer comes)
		end
		local job = { kind = "price", scont = pcont, sx = px, sy = py, places = places, costs = {}, sig = sig,
			done = Search.Priced, sUnder = sUnder, pick = true }
		Search.pricing[sig] = job
		if not Search.Run(job) then
			return nil, nil, true
		end
		Search.Priced(job)
		kept = job
	end
	if costs then
		for i = 1, #candidates do
			costs[i] = nil
		end
	end
	local best, bestCost
	for n = 1, #places do
		local i, p = index[n], places[n]
		local cost = kept.costs[n]
		if cost == nil and kept.exhausted and p[1] == pcont then
			cost = Dist(px, py, p[2], p[3]) / WALK * 1.3
		end
		if costs then
			costs[i] = cost
		end
		if cost and (not bestCost or cost < bestCost) then
			best, bestCost = i, cost
		end
	end
	return best, bestCost
end

-- A pricing's answer kept (M:Cheapest; Search.Run's done), by its places;
-- the ones kept past PRICE_KEEP let go
function Search.Priced(job)
	local now = GetTime()
	job.ended, job.at = true, now
	local kept = Search.priced
	for sig, old in pairs(kept) do
		if now - old.at >= Search.PRICE_KEEP then
			kept[sig] = nil
		end
	end
	kept[job.sig] = job
	if Search.pricing[job.sig] == job then
		Search.pricing[job.sig] = nil
	end
end

-- (0.17.0, Services' nearest: your own zone wins a near tie) The zone map a
-- point lies in -- the zone, never a city inside it -- from continent yards
-- (as Where gives them) or a candidate (as DistanceTo takes it); nil where
-- the client places it in no zone. Asks the client once per call: a caller
-- keeps the answer.
function M:ZoneAt(cont, yx, yy)
	if not (cont and yx and yy and C_Map.GetMapInfoAtPosition) then
		return nil
	end
	local w, h = WorldSize(cont)
	if not (w and h) or w <= 0 or h <= 0 then
		return nil
	end
	local ok, info = pcall(C_Map.GetMapInfoAtPosition, cont, yx / w, yy / h)
	local zone = ok and type(info) == "table" and Plain(info.mapID) or nil
	return zone ~= cont and zone or nil
end

function M:ZoneOf(c)
	return M:ZoneAt(CandidateYards(c))
end

-- the walking speed the costs are in (yards a second)
M.WALK = WALK

-- fn run once routes can be priced: at once when the graph is built, else in
-- the frame after it is (the build started now if it is not yet). For a
-- choice Cheapest could not make yet (its third answer): made then, by route
-- as ever, not by straight line. Dropped when Route is switched off meanwhile.
-- (0.17.1) A search going on in the next frames (Search.Run): fn run once no
-- search is under way any more, so the choice it waited for is there.
function M:WhenReady(fn)
	if Build.ready then
		if Search.Busy() then
			Search.After(fn)
		else
			fn()
		end
		return
	end
	local list = Build.later or {}
	Build.later = list
	list[#list + 1] = fn
	Build.Want()
	Build.Loading()
end

-- The world map's list is walked only while it decides the answer (user,
-- 2026-09-24, the /melloperf recording). A flight master's map starts that
-- list over, and the next answer asked (the Services bar's flight icon, a
-- few seconds after every visit) walked every zone of both continents for
-- it: 18 ms and 3.6 MB in one call, for a list TaxiUsable does not read once
-- the character knows its own points. Those are kept as the map opens
-- (KnownFlightsHere), so a point learned there is usable at once; they are
-- only ever added to, so once there is one the walk is not needed again.
-- (2.1.50) the flight points (your side's and the neutral ones): [id] = { cont, x, y (Route's yards), name, links },
-- read only -- MelloUI's map's flight masters on the minimap (MelloUI_Map/MapLayers.lua)
function M.Taxis()
	return taxis
end

function M:IsTaxiUsable(id)
	local t = taxis and taxis[id]
	if not t then
		return false
	end
	if not next(CharFlights()) then
		RefreshDiscovered()
	end
	return TaxiUsable(id, t)
end

--------------------------------------------------------------------------------
-- (2.1.128, Pathfinding 2.0 Beta) Moving targets: the way to another player. A group member's place is the game's
-- own (C_Map.GetPlayerMapPosition, any zone outside an instance); a guild member's is the one MelloUI's map has from
-- GuildMap, OneForAll or MelloUI's own sharing (MelloUI.Map:GuildMember). The destination follows them: read every
-- second, planned again once they have moved far enough for the way to change (a share of how far off they are, at
-- least MOVE yards) and GAP seconds have passed, the old lines kept until the new route is in (Plan without
-- `announce`, as a quest's moving objective). Not in the air (the flight lands first). A player whose place goes
-- (out of the group and not heard from the guild, into a dungeon) leaves the way going to where they were last seen,
-- picked up again when they are back. The route ends as any other: within Arrived Within of them.
-- A group member's place is the game's at any moment: the marker and the arrival read it FAST times a second
-- (Chase.Step), and closer than NEAR the route is planned again once they have moved NEAR_MOVE. A guild member's or a
-- friend's comes every few seconds: between two, they are taken on along the way they were going (Chase.Guess). One
-- coming your way needs TOWARDS_X times the move before the route is planned again: the way planned still meets them.
--   M:CanChase() -> bool             Route on and the beta on: the menus offer it
--   M:NavigateToPlayer(name) -> bool the way to them, or false (no place known)
--------------------------------------------------------------------------------
do
	local Chase = { MOVE = 25, SHARE = 0.08, GAP = 3, LOST_AFTER = 10, FAR = 5000, PIN_MOVE = 12,   -- (FAR: another continent's)
		FAST = 0.25, PIN_GROUP = 6, NEAR = 150, NEAR_MOVE = 15, TOWARDS = 0.7, TOWARDS_X = 2.5,
		GUESS_MAX = 10, GUESS_FASTEST = 40, GUESS_SLOWEST = 1, since = 0 }
	M.Chase = Chase

	function M:CanChase()
		return M.isEnabled and M.db and M.db.pathfinding2 and true or false
	end

	-- a name as typed or given ("First Last", "Name-Realm", any case), lowered for comparing
	function Chase.Key(name)
		name = Plain(name)
		if type(name) ~= "string" then
			return nil
		end
		name = name:gsub("^%s+", ""):gsub("%s+$", "")
		return name ~= "" and name:lower() or nil
	end

	-- a group unit's names to compare: first alone, "First Last" (Forever's surname, UnitName's second answer) and
	-- "Name-Realm" elsewhere; the whole one to show
	function Chase.UnitIs(unit, want)
		local ok, first, second = pcall(UnitName, unit, true)
		first, second = ok and Plain(first) or nil, ok and Plain(second) or nil
		if type(first) ~= "string" or first == "" then
			return nil
		end
		local whole = (type(second) == "string" and second ~= "") and (first .. " " .. second) or first
		local f = first:lower()
		if f == want or whole:lower() == want or (second and (f .. "-" .. second:lower()) == want) then
			return whole
		end
		local short = Ambiguate and Plain(Ambiguate(first, "short"))
		if type(short) == "string" and short:lower() == want then
			return whole
		end
		return nil
	end

	-- the group member called `want`: their unit and whole name
	function Chase.Unit(want)
		if not (IsInGroup and IsInGroup()) then
			return nil
		end
		local raid = IsInRaid and IsInRaid()
		local prefix, n = raid and "raid" or "party", raid and 40 or 4
		for i = 1, n do
			local unit = prefix .. i
			if UnitExists(unit) and not UnitIsUnit(unit, "player") then
				local whole = Chase.UnitIs(unit, want)
				if whole then
					return unit, whole
				end
			end
		end
		return nil
	end

	-- a group unit's place: cont, x, y, mapID, mx, my; nil in an instance or out of reach
	function Chase.UnitPlace(unit)
		local okM, map = pcall(C_Map.GetBestMapForUnit, unit)
		map = okM and Plain(map) or nil
		if map then
			local okP, pos = pcall(C_Map.GetPlayerMapPosition, map, unit)
			local mx, my = VectorXY(okP and pos or nil)
			if mx and (mx ~= 0 or my ~= 0) then
				local cont, x, y = ToYards(map, mx, my)
				if cont then
					return cont, x, y, map, mx, my
				end
			end
		end
		return nil
	end

	-- where `want` is now: cont, x, y (Route's yards), mapID, mx, my, their whole name, how it is known ("group",
	-- "guild", "friend", "offline": a guild member's last place) and a group member's unit; nil when nowhere known
	function Chase.Find(want)
		local unit, whole = Chase.Unit(want)
		if unit then
			local cont, x, y, map, mx, my = Chase.UnitPlace(unit)
			if cont then
				return cont, x, y, map, mx, my, whole, "group", unit
			end
			return nil, nil, nil, nil, nil, nil, whole
		end
		local MapAPI = rawget(MelloUI, "Map")
		if MapAPI and type(MapAPI.GuildMember) == "function" then
			local ok, map, mx, my, name, offline = pcall(MapAPI.GuildMember, MapAPI, want)
			if ok and map and mx and my then
				local cont, x, y = ToYards(map, mx, my)
				if cont then
					return cont, x, y, map, mx, my, name, offline and "offline" or "guild"
				end
			end
		end
		-- (2.1.128) a friend who told us where they are (M.Group: they share it with friends)
		local fmap, fx, fy, fname = M.Group.FriendPlace(want)
		if fmap then
			local cont, x, y = ToYards(fmap, fx, fy)
			if cont then
				return cont, x, y, fmap, fx, fy, fname, "friend"
			end
		end
		return nil
	end

	function Chase.Label(name, how, lost)
		local icon = M.IconMark(how == "group" and "chan_party" or (how == "friend" and "chat_friends" or "chan_guild"), 16)
		local text = (lost or how == "offline") and M.F("%s (last seen)", name) or name
		return icon .. " " .. text
	end

	function M:NavigateToPlayer(name)
		local want = Chase.Key(name)
		if not want then
			return false
		end
		local cont, x, y, mapID, mx, my, whole, how = Chase.Find(want)
		if not cont then
			return false
		end
		M.stopped = nil
		-- (a map pin left up would be read as the newer destination at the next tick: ReadWaypoint)
		if C_Map.HasUserWaypoint and C_Map.ClearUserWaypoint and not MelloUI.Safe.HeldPin() then
			local okH, has = pcall(C_Map.HasUserWaypoint)
			if okH and has then
				pcall(C_Map.ClearUserWaypoint)
			end
		end
		destination = { cont = cont, x = x, y = y, mapID = mapID, mx = mx, my = my, label = Chase.Label(whole, how),
			chase = { want = want, name = whole, how = how, at = GetTime(), seen = GetTime(), cont = cont, x = x, y = y } }
		Plan(true, true)
		return true
	end

	-- A guild member's or a friend's place, heard every few seconds: between two, where they would be along the way
	-- they were going (from the last two heard), for as long as the next is due and GUESS_MAX at most; as heard when
	-- they stood still, turned up too fast or slow to be walking or riding, or the next is overdue (they stopped)
	function Chase.Guess(c, now, cont, x, y, mapID, mx, my)
		local h = c.heard
		if not h or h.cont ~= cont then
			c.heard = { cont = cont, x = x, y = y, at = now }
			return cont, x, y, mapID, mx, my
		end
		if x ~= h.x or y ~= h.y then
			local dt = now - h.at
			local vx, vy = 0, 0
			if dt > 0 and dt <= Chase.GUESS_MAX * 3 then
				vx, vy = (x - h.x) / dt, (y - h.y) / dt
				local speed = math.sqrt(vx * vx + vy * vy)
				if speed < Chase.GUESS_SLOWEST or speed > Chase.GUESS_FASTEST then
					vx, vy = 0, 0
				end
			end
			h.x, h.y, h.vx, h.vy, h.every, h.at = x, y, vx, vy, dt, now
			return cont, x, y, mapID, mx, my
		end
		local since = now - h.at
		if not h.vx or (h.vx == 0 and h.vy == 0) or since > math.min(Chase.GUESS_MAX, (h.every or 0) * 1.5) then
			return cont, x, y, mapID, mx, my
		end
		local gx, gy = x + h.vx * since, y + h.vy * since
		local gm, gmx, gmy = MapPointOfYards(cont, gx, gy)
		if not gm then
			return cont, x, y, mapID, mx, my
		end
		return cont, gx, gy, gm, gmx, gmy
	end

	-- A group member followed: their place read FAST times a second for the marker and the arrival (the route itself
	-- planned again by Update alone); stops itself when the target is no longer one (lost, left the group, in the air)
	function Chase.Step(frame, elapsed)
		Chase.since = Chase.since + elapsed
		if Chase.since < Chase.FAST then
			return
		end
		Chase.since = 0
		local d = destination
		local c = d and d.chase
		if not (c and c.how == "group" and c.unit and not c.lost and M.isEnabled) or Travel.OnTaxi()
			or UnitGUID(c.unit) ~= c.guid then
			frame:Hide()
			return
		end
		local cont, x, y, mapID, mx, my = Chase.UnitPlace(c.unit)
		if not cont then
			return
		end
		d.cont, d.x, d.y, d.mapID, d.mx, d.my = cont, x, y, mapID, mx, my
		StandIn.Update()
		if Chase.Arrive then
			Chase.Arrive()
		end
	end

	function Chase.Fast(on)
		local f = Chase.fast
		if on and not f then
			f = CreateFrame("Frame")
			f:Hide()
			Perf.SetScript(f, "OnUpdate", Chase.Step)
			Chase.fast = f
		end
		if f and on ~= f:IsShown() then
			Chase.since = 0
			f:SetShown(on)
		end
	end

	-- the target looked for again (Tick, every second while one is followed)
	function Chase.Update()
		local d = destination
		local c = d and d.chase
		if not c then
			Chase.Fast(false)
			return
		end
		local now = GetTime()
		local cont, x, y, mapID, mx, my, whole, how, unit = Chase.Find(c.want)
		c.unit = unit
		c.guid = unit and UnitGUID(unit) or nil
		Chase.Fast(unit ~= nil and not Travel.OnTaxi())
		if not cont then
			if not c.lost and now - c.seen >= Chase.LOST_AFTER then
				c.lost = true
				d.label = Chase.Label(c.name, c.how, true)
				M:Notify(M.F("Lost track of %s: heading for where they were last seen.", c.name), "track", true)
				Redraw()
			end
			return
		end
		c.seen = now
		if whole then
			c.name = whole
		end
		if c.lost or how ~= c.how then
			c.lost, c.how = nil, how
			d.label = Chase.Label(c.name, how)
			Redraw()
		end
		-- (in the air the destination stands as it is: a new one would be planned from the landing at once, Plan)
		if Travel.OnTaxi() then
			return
		end
		if how == "guild" or how == "friend" then
			cont, x, y, mapID, mx, my = Chase.Guess(c, now, cont, x, y, mapID, mx, my)
		else
			c.heard = nil
		end
		-- the marker and the arrival on where they are now; the route planned again only once they are far enough
		-- from where it was planned to
		d.cont, d.x, d.y, d.mapID, d.mx, d.my = cont, x, y, mapID, mx, my
		if now - c.at < Chase.GAP then
			return
		end
		local moved = cont ~= c.cont and math.huge or Dist(x, y, c.x, c.y)
		local pcont, px, py = PlayerYards(true)
		local far = (pcont == cont and px) and Dist(px, py, x, y) or Chase.FAR
		local need = far <= Chase.NEAR and Chase.NEAR_MOVE or math.max(Chase.MOVE, far * Chase.SHARE)
		-- coming your way: the way planned to where they were still meets them
		if moved < math.huge and moved > 0 and pcont == cont and px then
			local tx, ty = px - c.x, py - c.y
			local tl = math.sqrt(tx * tx + ty * ty)
			if tl > 0 and ((x - c.x) * tx + (y - c.y) * ty) / (moved * tl) >= Chase.TOWARDS then
				need = need * Chase.TOWARDS_X
			end
		end
		if moved < need then
			return
		end
		c.at, c.cont, c.x, c.y = now, cont, x, y
		Plan(true, false)
	end
end

--------------------------------------------------------------------------------
-- (2.1.128, Pathfinding 2.0 Beta: Hearthstone, usePorts; Mage Teleports, mageTeleports)
-- A route may begin with a jump: the Hearthstone
-- or a shaman's Astral Recall to where the character is bound, a mage's Teleport to a capital, a druid's Teleport:
-- Moonglade. Each is a one-way link from the start (Search's "J" points, Begin) at the cast and the loading screen
-- (CAST + LOAD seconds), and the cooldown still to wait when it is under WAIT; a mage's Teleport only with a Rune of
-- Teleportation in the bags. The leg is kind "port": not walked, not drawn, its own hop on the World Marker ("1/2 ·
-- Hearthstone: Goldshire"). Where the character is bound is learned, as the game names it alone (GetBindLocation): at
-- the innkeeper (HEARTHSTONE_BOUND) and where a Hearthstone or Astral Recall lands; a bind in a capital is its middle
-- until then. Kept per character (M.db["hearth_<guid>"] = "cont:x:y:name").
--   M.Ports.List() -> { { id, cont, x, y, secs, label }, ... }  the jumps this character can take now
--------------------------------------------------------------------------------
do
	-- (SAVE: a jump is taken only where it saves this much -- not a Hearthstone spent on a walk round the corner)
	local Ports = { CAST = 10, LOAD = 12, WAIT = 45, SAVE = 90, HEARTH = 6948, RUNE = 17031, LAND_WITHIN = 60, LANDED = 300,
		RECALL = 556, HEARTH_SPELL = 8690, list = {}, info = {} }
	M.Ports = Ports
	-- the capitals' maps by side (M.PlayerSide's 1 Alliance, 2 Horde), and
	-- where a Teleport lands on each (the map's own share; the route is planned
	-- again from where you stand once you are there)
	Ports.MAGE = {
		{ { 3561, 1453, 0.5, 0.5 }, { 3562, 1455, 0.5, 0.5 }, { 3565, 1457, 0.5, 0.5 } },
		{ { 3567, 1454, 0.5, 0.5 }, { 3563, 1458, 0.5, 0.5 }, { 3566, 1456, 0.5, 0.5 } },
	}
	Ports.MOONGLADE = { 18960, 1450, 0.45, 0.45 }
	Ports.CITIES = { 1453, 1454, 1455, 1456, 1457, 1458 }

	local function Known(id)
		local fn = _G.IsPlayerSpell or _G.IsSpellKnown
		local ok, v = pcall(fn, id)
		return ok and Plain(v) and true or false
	end

	local function Left(start, duration)
		start, duration = Plain(start), Plain(duration)
		if type(start) ~= "number" or type(duration) ~= "number" or start <= 0 or duration <= 1.5 then
			return 0
		end
		return math.max(0, start + duration - GetTime())
	end

	local function SpellLeft(id)
		local C = rawget(_G, "C_Spell")
		if C and C.GetSpellCooldown then
			local ok, info = pcall(C.GetSpellCooldown, id)
			if ok and type(info) == "table" then
				return Left(info.startTime, info.duration)
			end
		end
		local fn = rawget(_G, "GetSpellCooldown")
		if fn then
			local ok, s, d = pcall(fn, id)
			if ok then
				return Left(s, d)
			end
		end
		return 0
	end

	local function ItemLeft(id)
		local fn = (C_Container and C_Container.GetItemCooldown) or rawget(_G, "GetItemCooldown")
		if not fn then
			return 0
		end
		local ok, s, d = pcall(fn, id)
		return ok and Left(s, d) or 0
	end

	local function Count(id)
		local fn = (C_Item and C_Item.GetItemCount) or rawget(_G, "GetItemCount")
		local ok, n = pcall(fn, id)
		return ok and tonumber(Plain(n)) or 0
	end

	local function SpellName(id)
		local C = rawget(_G, "C_Spell")
		if C and C.GetSpellName then
			local ok, n = pcall(C.GetSpellName, id)
			if ok and Plain(n) then
				return Plain(n)
			end
		end
		local ok, n = pcall(rawget(_G, "GetSpellInfo"), id)
		return ok and Plain(n) or nil
	end

	local function ItemName(id)
		local fn = (C_Item and C_Item.GetItemNameByID) or rawget(_G, "GetItemInfo")
		local ok, n = pcall(fn, id)
		return ok and Plain(n) or nil
	end

	local function MapName(mapID)
		local ok, info = pcall(C_Map.GetMapInfo, mapID)
		return ok and type(info) == "table" and Plain(info.name) or nil
	end

	local function Key()
		local ok, guid = pcall(UnitGUID, "player")
		guid = ok and Plain(guid) or nil
		return type(guid) == "string" and ("hearth_" .. guid:gsub("[^%w]", "")) or nil
	end

	local function BindName()
		local ok, n = pcall(rawget(_G, "GetBindLocation"))
		n = ok and Plain(n) or nil
		return type(n) == "string" and n ~= "" and n or nil
	end

	-- where the character is bound: cont, x, y and its name, or nil
	function Ports.Bind()
		local name = BindName()
		if not name then
			return nil
		end
		local key = Key()
		local kept = key and M.db and M.db[key]
		if type(kept) == "string" then
			local c, x, y, n = kept:match("^(%d+):([%d%.%-]+):([%d%.%-]+):(.*)$")
			if c and n == name then
				return tonumber(c), tonumber(x), tonumber(y), name
			end
		end
		for _, mapID in ipairs(Ports.CITIES) do
			if MapName(mapID) == name then
				local cont, x, y = ToYards(mapID, 0.5, 0.5)
				if cont then
					return cont, x, y, name
				end
			end
		end
		return nil
	end

	-- here is where the character is bound (the innkeeper's, or a Hearthstone's landing)
	function Ports.Learn()
		local key, name = Key(), BindName()
		local cont, x, y = PlayerYards()
		if key and name and cont and M.db then
			M.db[key] = string.format("%d:%.0f:%.0f:%s", cont, x, y, name)
		end
	end

	local function Add(n, cont, x, y, secs, label)
		local p = Ports.list[n]
		if not p then
			p = {}
			Ports.list[n] = p
		end
		p.id, p.cont, p.x, p.y, p.secs, p.label = "J" .. n, cont, x, y, secs, label
		return n
	end

	-- a mage who has learned a Teleport to one of their side's capitals
	function Ports.HasMage()
		for _, t in ipairs(Ports.MAGE[M.PlayerSide()] or {}) do
			if Known(t[1]) then
				return true
			end
		end
		return false
	end

	function Ports.List()
		local list, n = Ports.list, 0
		local base = Ports.CAST + Ports.LOAD
		if M.db and M.db.pathfinding2 and M.db.usePorts ~= false then
			local bc, bx, by, bname = Ports.Bind()
			if bc then
				local place = bname
				local left = Count(Ports.HEARTH) > 0 and ItemLeft(Ports.HEARTH) or nil
				if left and left <= Ports.WAIT then
					n = Add(n + 1, bc, bx, by, base + left,
						M.F("%s: %s", ItemName(Ports.HEARTH) or M.Tr("Hearthstone"), place))
				end
				left = Known(Ports.RECALL) and SpellLeft(Ports.RECALL) or nil
				if left and left <= Ports.WAIT then
					n = Add(n + 1, bc, bx, by, base + left, M.F("%s: %s", SpellName(Ports.RECALL) or "", place))
				end
			end
			local mg = Ports.MOONGLADE
			if Known(mg[1]) and SpellLeft(mg[1]) <= Ports.WAIT then
				local cont, x, y = ToYards(mg[2], mg[3], mg[4])
				if cont then
					n = Add(n + 1, cont, x, y, base + SpellLeft(mg[1]), SpellName(mg[1]) or MapName(mg[2]) or "")
				end
			end
		end
		if M.db and M.db.pathfinding2 and M.db.mageTeleports ~= false and Count(Ports.RUNE) > 0 then
			for _, t in ipairs(Ports.MAGE[M.PlayerSide()] or {}) do
				local left = Known(t[1]) and SpellLeft(t[1]) or nil
				if left and left <= Ports.WAIT then
					local cont, x, y = ToYards(t[2], t[3], t[4])
					if cont then
						n = Add(n + 1, cont, x, y, base + left, SpellName(t[1]) or MapName(t[2]) or "")
					end
				end
			end
		end
		for i = #list, n + 1, -1 do
			list[i] = nil
		end
		return list
	end

	-- a Hearthstone or Astral Recall cast: where it lands is where the character is bound (the next tick that finds
	-- the player far from where they cast, within LAND_WITHIN seconds)
	function Ports.Tick()
		local w = Ports.watch
		if not w then
			return
		end
		if GetTime() - w.at > Ports.LAND_WITHIN then
			Ports.watch = nil
			return
		end
		local cont, x, y = PlayerYards()
		if cont and (cont ~= w.cont or Dist(x, y, w.x, w.y) > Ports.LANDED) then
			Ports.watch = nil
			Ports.Learn()
		end
	end

	local f = CreateFrame("Frame")
	pcall(f.RegisterEvent, f, "HEARTHSTONE_BOUND")
	if f.RegisterUnitEvent then
		pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SUCCEEDED", "player")
	else
		pcall(f.RegisterEvent, f, "UNIT_SPELLCAST_SUCCEEDED")
	end
	Perf.SetScript(f, "OnEvent", function(_, event, unit, _, spell)
		if event == "HEARTHSTONE_BOUND" then
			Ports.Learn()
		elseif unit == "player" then
			spell = Plain(spell)
			if spell == Ports.HEARTH_SPELL or spell == Ports.RECALL then
				local cont, x, y = PlayerYards()
				Ports.watch = cont and { at = GetTime(), cont = cont, x = x, y = y } or nil
			end
		end
	end)
end

--------------------------------------------------------------------------------
-- (2.1.128, Pathfinding 2.0 Beta) Going places together. On the group's addon messages (prefix MelloUIRoute, fields
-- by ","; the label last, so it may hold commas):
--   D,1,map,x,y,label     where I am heading now (x, y in ten-thousandths of the map), sent as it changes
--   X,1                   I am heading nowhere now
--   M,1,map,x,y,label     let us meet here (M:MeetHalfway)
--   Q,1                   (a whisper, to a friend) where are you? -- answered while Share My Position With Friends is on
--   P,1,map,x,y           (a whisper) here I am, sent every BEAT seconds for ANSWER_FOR seconds after the last Q
-- Share My Route With My Group (shareRoute): mine sent; everyone's heard (M.Group.shared). A new destination of the
-- group leader's is offered to the others in chat (a link: "Go there too"). The game's own menu on a group member,
-- their portrait or their name in chat (Menu.ModifyMenu: entries added, nothing of the game's changed): Navigate,
-- Meet Halfway, Go Where They Are Going. Meet halfway: every flight master on the two players' continents (and the
-- spot between them, on one continent) priced from each player's place; the one where the later of the two arrives
-- soonest wins (their price from their place: this character's flight masters and mount, the best guess there is).
--------------------------------------------------------------------------------
do
	local G = { PREFIX = "MelloUIRoute", V = "1", GAP = 2, shared = {}, offers = {}, offerN = 0, sent = nil,
		PART = 200, PARTS = 10, PART_GAP = 0.4, incoming = {}, routes = {}, routeN = 0,
		sentAt = -100, BEAT = 3, ANSWER_FOR = 20, ASK_EVERY = 8, FRESH = 20, WAIT = 5, askers = {}, friends = {},
		beatAt = 0, askedAt = 0 }
	M.Group = G

	local function Channel()
		return MelloUI.Channel
	end

	local function Me()
		local ok, first, last = pcall(UnitName, "player", true)
		first, last = ok and Plain(first) or nil, ok and Plain(last) or nil
		return first and ((last and last ~= "") and (first .. " " .. last) or first) or nil
	end

	local function Short(name)
		name = Plain(name)
		if type(name) ~= "string" or name == "" then
			return nil
		end
		if not Ambiguate then
			return name
		end
		local ok, n = pcall(Ambiguate, name, "none")
		return (ok and type(n) == "string" and n ~= "") and n or name
	end

	local function IsMe(name)
		local me, s = Me(), Short(name)
		return me ~= nil and s ~= nil and (s:lower() == me:lower() or s:lower() == (me:match("^(%S+)") or ""):lower())
	end

	-- a label as it can go in a message: no escape codes, no pictures, no line breaks, not too long
	local function Bare(text)
		text = type(text) == "string" and text or ""
		text = text:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		text = text:gsub("|", ""):gsub("[\r\n\t]", " "):gsub("^%s+", ""):gsub("%s+$", "")
		return text:sub(1, 60)
	end

	local function Point(cont, x, y, mapID, mx, my)
		if not (mapID and mx and my) then
			mapID, mx, my = MapPointOfYards(cont, x, y)
		end
		return mapID, mx, my
	end

	-- a chat link that leads to an offer (M.Way.OnLink's "go:")
	local function Offer(mapID, mx, my, label)
		G.offerN = G.offerN + 1
		G.offers[G.offerN] = { mapID = mapID, mx = mx, my = my, label = label }
		G.offers[G.offerN - 20] = nil
		local gold = MelloUI:PaletteCode("selectedTrim")
		return string.format("%s|Haddon:MelloUI:go:%d|h[%%s]|h|r", gold, G.offerN)
	end

	function G.Go(id)
		local o = G.offers[tonumber(id)]
		if o and M.isEnabled then
			M:SetDestinationTo({ mapID = o.mapID, x = o.mx, y = o.my }, o.label, true)
		end
	end

	function G.Sharing()
		return M.isEnabled and M.db and M.db.pathfinding2 and M.db.shareRoute ~= false
	end

	-- mine sent when it changed (at most every GAP seconds; again to a group just joined)
	function G.Tick()
		local kind = Channel() and Channel().Group()
		if not (G.Sharing() and kind) then
			if not kind then
				G.sent = nil
			end
			return
		end
		local d = destination
		local msg
		if d and not d.chase then
			local mapID, mx, my = Point(d.cont, d.x, d.y, d.mapID, d.mx, d.my)
			if mapID then
				msg = string.format("D,%s,%d,%d,%d,%s", G.V, mapID, math.floor(mx * 10000 + 0.5),
					math.floor(my * 10000 + 0.5), Bare(DestinationLabel(d)))
			end
		end
		msg = msg or ("X," .. G.V)
		if msg ~= G.sent and GetTime() - G.sentAt >= G.GAP then
			if msg:sub(1, 1) == "X" and not G.sent then
				G.sent = msg   -- (nothing was told: nothing to take back)
				return
			end
			G.sent, G.sentAt = msg, GetTime()
			Channel().Send(G.PREFIX, msg, kind)
		end
	end

	local function Leader(name)
		local ok, v = pcall(UnitIsGroupLeader, Short(name) or "")
		return ok and Plain(v) and true or false
	end

	local function Place(map, xs, ys)
		local mapID, x, y = tonumber(map), tonumber(xs), tonumber(ys)
		if not (mapID and x and y) or x < 0 or x > 10000 or y < 0 or y > 10000 then
			return nil
		end
		return mapID, x / 10000, y / 10000
	end

	-- a friend by name, online: their whole name as the friend list has it
	function G.Friend(want)
		local CF = rawget(_G, "C_FriendList")
		if not (CF and CF.GetNumFriends and CF.GetFriendInfoByIndex) then
			return nil
		end
		local okN, n = pcall(CF.GetNumFriends)
		for i = 1, (okN and tonumber(Plain(n)) or 0) do
			local ok, info = pcall(CF.GetFriendInfoByIndex, i)
			local name = ok and type(info) == "table" and Plain(info.name)
			if type(name) == "string" and Plain(info.connected) then
				local low = name:lower()
				if low == want or (Short(name) or ""):lower() == want or (low:match("^(%S+)") == want) then
					return name
				end
			end
		end
		return nil
	end

	local function Heard(_, msg, kind, sender)
		msg, sender = Plain(msg), Plain(sender)
		if type(msg) ~= "string" or type(sender) ~= "string" or IsMe(sender) or not M.isEnabled then
			return
		end
		local who = Short(sender)
		local key = who:lower()
		local op = msg:match("^(%u),")
		if op == "D" or op == "M" then
			local map, xs, ys, label = msg:match("^%u,%d+,(%d+),(%d+),(%d+),(.*)$")
			local mapID, mx, my = Place(map, xs, ys)
			if not mapID then
				return
			end
			label = Bare(label)
			if label == "" then
				label = M.Tr("destination")
			end
			if op == "D" then
				local old = G.shared[key]
				G.shared[key] = { name = who, mapID = mapID, mx = mx, my = my, label = label, at = GetTime() }
				if not old or old.label ~= label then
					MelloUI:Fire("route:routing")
				end
				-- (offered when it is a new place: not a quest's next spawn a few steps on)
				if G.Sharing() and Leader(who) and not (old and old.label == label and old.mapID == mapID
					and math.abs(old.mx - mx) < 0.05 and math.abs(old.my - my) < 0.05) then
					local link = Offer(mapID, mx, my, label)
					MelloUI:Print(M.F("%s (group leader) is heading to %s.", who, label) .. " "
						.. link:format(M.Tr("Go there too")))
				end
			elseif M:CanChase() then
				local link = Offer(mapID, mx, my, M.F("Meet %s: %s", who, label))
				MelloUI:Print(M.F("%s suggests meeting at %s.", who, label) .. " " .. link:format(M.Tr("Go there")))
			end
		elseif op == "R" then
			G.RoutePart(who, msg)
		elseif op == "X" then
			G.shared[key] = nil
			MelloUI:Fire("route:routing")
		elseif op == "Q" and kind == "WHISPER" then
			-- a friend asks where I am: told while they come, if I share it with friends
			if M.db and M.db.shareFriends and G.Friend(key) then
				G.askers[sender] = GetTime() + G.ANSWER_FOR
				G.Answer(sender)
			end
		elseif op == "P" and kind == "WHISPER" then
			local map, xs, ys = msg:match("^P,%d+,(%d+),(%d+),(%d+)")
			local mapID, mx, my = Place(map, xs, ys)
			if mapID then
				G.friends[key] = { name = who, mapID = mapID, mx = mx, my = my, at = GetTime() }
				local w = G.waiting
				if w and (w.want == key or (key:match("^(%S+)") == w.want)) then
					G.waiting = nil
					M:NavigateToPlayer(w.name)
				end
			end
		end
	end

	-- my place to a friend who asked (never from an instance)
	function G.Answer(target)
		local okI, inside = pcall(IsInInstance)
		if okI and Plain(inside) then
			return
		end
		local okM, map = pcall(C_Map.GetBestMapForUnit, "player")
		map = okM and Plain(map) or nil
		local okP, pos = pcall(C_Map.GetPlayerMapPosition, map or 0, "player")
		local mx, my = VectorXY(map and okP and pos or nil)
		if map and mx and (mx ~= 0 or my ~= 0) then
			Channel().Send(G.PREFIX, string.format("P,%s,%d,%d,%d", G.V, map, math.floor(mx * 10000 + 0.5),
				math.floor(my * 10000 + 0.5)), "WHISPER", target)
		end
	end

	-- (every second) the friends who asked told again; the friend followed asked again
	function G.Beat()
		local now = GetTime()
		if now - G.beatAt >= G.BEAT then
			G.beatAt = now
			for who, untilAt in pairs(G.askers) do
				if now > untilAt or not (M.db and M.db.shareFriends) then
					G.askers[who] = nil
				else
					G.Answer(who)
				end
			end
		end
		local c = destination and destination.chase
		if c and c.how == "friend" and now - G.askedAt >= G.ASK_EVERY then
			G.askedAt = now
			Channel().Send(G.PREFIX, "Q," .. G.V, "WHISPER", c.name)
		end
		local w = G.waiting
		if w and now > w.till then
			G.waiting = nil
			MelloUI:Print(M.F("Route: %s did not answer. They need MelloUI, with Share My Position With Friends on.", w.name))
		end
	end

	-- a friend's place heard lately: map, x, y, their name
	function G.FriendPlace(want)
		local f = G.friends[want]
		if not f then
			for key, v in pairs(G.friends) do
				if key:match("^(%S+)") == want then
					f = v
				end
			end
		end
		if f and GetTime() - f.at <= G.FRESH then
			return f.mapID, f.mx, f.my, f.name
		end
		return nil
	end

	-- a friend asked where they are; the way to them once they answer
	function G.AskFriend(name)
		local want = M.Chase.Key(name)
		local whole = want and G.Friend(want)
		if not whole then
			return false
		end
		G.waiting = { want = want, name = whole, till = GetTime() + G.WAIT }
		G.askedAt = GetTime()
		Channel().Send(G.PREFIX, "Q," .. G.V, "WHISPER", whole)
		MelloUI:Print(M.F("Route: asking %s where they are...", whole))
		return true
	end

	-- where a group member is heading (their shared destination), or nil
	function G.Heading(name)
		local want = M.Chase.Key(name)
		local h = want and G.shared[want]
		if not h and want then
			for key, v in pairs(G.shared) do
				if key:match("^(%S+)") == want then
					h = v
				end
			end
		end
		return h
	end

	function G.GoWith(name)
		local h = G.Heading(name)
		if h then
			M:SetDestinationTo({ mapID = h.mapID, x = h.mx, y = h.my }, h.label, true)
		end
	end

	-- meeting halfway: the flight masters on both continents, and the spot between, priced from both places
	function M:MeetHalfway(name)
		local want = M.Chase.Key(name)
		if not (want and M:CanChase()) then
			return false
		end
		local tc, tx, ty, _, _, _, whole = M.Chase.Find(want)
		local pc, px, py = PlayerYards()
		if not (tc and pc) then
			return false
		end
		whole = whole or name
		if not Build.Ready() then
			M:WhenReady(function()
				M:MeetHalfway(name)
			end)
			return true
		end
		local places, labels = {}, {}
		for id, t in pairs(taxis or {}) do
			if (t.cont == pc or t.cont == tc) and TaxiUsable(id) then
				places[#places + 1] = { t.cont, t.x, t.y }
				local short = M.flight.Short
				labels[#places] = (short and short(t.name)) or t.name
			end
		end
		if pc == tc then
			places[#places + 1] = { pc, (px + tx) / 2, (py + ty) / 2 }
			labels[#places] = M.Tr("halfway")
		end
		if #places == 0 then
			return false
		end
		MelloUI:Print(M.F("Route: working out where to meet %s...", whole))
		local mine, theirs
		local function Both()
			if not (mine and theirs) then
				return
			end
			local best, bestScore
			for i = 1, #places do
				local a, b = mine[i], theirs[i]
				if a and b then
					local score = math.max(a, b) + (a + b) * 0.1
					if not bestScore or score < bestScore then
						best, bestScore = i, score
					end
				end
			end
			if not best then
				MelloUI:Print(M.Tr("Route: no meeting place found."))
				return
			end
			local p = places[best]
			local mapID, mx, my = MapPointOfYards(p[1], p[2], p[3])
			local label = M.F("Meet %s: %s", whole, labels[best] or "?")
			if M:SetDestinationTo({ mapID = mapID, x = mx, y = my }, label, true) then
				local kind = Channel() and Channel().Group()
				local msg = string.format("M,%s,%d,%d,%d,%s", G.V, mapID, math.floor(mx * 10000 + 0.5),
					math.floor(my * 10000 + 0.5), Bare(labels[best] or ""))
				if kind and M.Chase.Unit(want) then
					Channel().Send(G.PREFIX, msg, kind)
				else
					Channel().Send(G.PREFIX, msg, "WHISPER", whole)
				end
			end
		end
		local function Price(sc, sx, sy, others, keep)
			local job = { kind = "price", scont = sc, sx = sx, sy = sy, places = places, costs = {}, noCap = true,
				noPorts = others }
			job.done = function(j)
				j.ended = true
				keep(j.costs)
				Both()
			end
			if Search.Run(job) then
				job.done(job)
			end
		end
		Price(pc, px, py, false, function(c) mine = c end)
		Price(tc, tx, ty, true, function(c) theirs = c end)
		return true
	end

	-- the game's own menu on a player (a group member's portrait, a name in chat, your target): Route's entries
	function G.Menu(_, root, data)
		if not (M:CanChase() and type(data) == "table") then
			return
		end
		local name = Plain(data.name)
		if data.unit then
			local ok, first, second = pcall(UnitName, data.unit, true)
			first, second = ok and Plain(first) or nil, ok and Plain(second) or nil
			if first then
				name = (second and second ~= "") and (first .. " " .. second) or first
			end
		end
		if type(name) ~= "string" or name == "" or IsMe(name) then
			return
		end
		root:CreateDivider()
		root:CreateTitle(M.Tr("Route"))
		root:CreateButton(M.Tr("Navigate"), function()
			if not M:NavigateToPlayer(name) and not G.AskFriend(name) then
				MelloUI:Print(M.F("Route: no place known for %s. Only members of your group, and guild members who share their place, can be found.", name))
			end
		end)
		root:CreateButton(M.Tr("Meet Halfway"), function()
			if not M:MeetHalfway(name) then
				MelloUI:Print(M.F("Route: no place known for %s. Only members of your group, and guild members who share their place, can be found.", name))
			end
		end)
		if G.Heading(name) then
			root:CreateButton(M.Tr("Go Where They Are Going"), function()
				G.GoWith(name)
			end)
		end
	end

	-- (2.1.128) a saved route sent to the group: "R,1,id,part,parts,text", the text cut in PART pieces sent PART_GAP
	-- seconds apart; whole, it is "loop~name" then ";map~x~y~name" for each stop (x, y: 0..10000)
	function G.ShareRoute(r)
		local kind = Channel() and Channel().Group()
		if not kind then
			MelloUI:Print(M.Tr("Route: you are not in a group."))
			return
		end
		local function Clean(t)
			return (Bare(t):gsub("[;~]", " "))
		end
		local parts = { (r.loop and "1" or "0") .. "~" .. Clean(r.name) }
		for _, st in ipairs(r.stops) do
			parts[#parts + 1] = string.format("%d~%d~%d~%s", st.mapID, math.floor(st.mx * 10000 + 0.5),
				math.floor(st.my * 10000 + 0.5), Clean(st.name):sub(1, 30))
		end
		local text = table.concat(parts, ";")
		local n = math.ceil(#text / G.PART)
		if n > G.PARTS then
			MelloUI:Print(M.Tr("Route: that route is too long to share."))
			return
		end
		local id = math.random(1, 99999)
		for k = 1, n do
			local piece = string.format("R,%s,%d,%d,%d,%s", G.V, id, k, n, text:sub((k - 1) * G.PART + 1, k * G.PART))
			C_Timer.After((k - 1) * G.PART_GAP, function()
				Channel().Send(G.PREFIX, piece, kind)
			end)
		end
		MelloUI:Print(M.F("Route: %s shared with your group.", r.name))
	end

	-- a piece of a shared route heard; once whole, offered in chat (a link: Save It)
	function G.RoutePart(who, msg)
		local id, k, n, piece = msg:match("^R,%d+,(%d+),(%d+),(%d+),(.*)$")
		k, n = tonumber(k), tonumber(n)
		if not (id and k and n) or n < 1 or n > G.PARTS or k < 1 or k > n then
			return
		end
		local key = who:lower() .. ":" .. id
		local got = G.incoming[key]
		if not got or got.n ~= n then
			got = { n = n, have = 0, at = GetTime() }
			G.incoming[key] = got
		end
		if not got[k] then
			got[k], got.have = piece, got.have + 1
		end
		if got.have < n then
			return
		end
		G.incoming[key] = nil
		local text = table.concat(got, "", 1, n)
		local head, rest = text:match("^([^;]*)(.*)$")
		local loop, name = (head or ""):match("^([01])~(.*)$")
		name = Bare(name or "")
		if name == "" then
			return
		end
		local r = { name = name, loop = loop == "1" or nil, stops = {} }
		for map, xs, ys, label in rest:gmatch(";(%d+)~(%d+)~(%d+)~([^;]*)") do
			local mapID, mx, my = Place(map, xs, ys)
			if mapID and #r.stops < M.Stops.MAX then
				r.stops[#r.stops + 1] = { mapID = mapID, mx = mx, my = my, name = Bare(label) }
			end
		end
		if #r.stops == 0 then
			return
		end
		G.routeN = G.routeN + 1
		G.routes[G.routeN] = r
		G.routes[G.routeN - 10] = nil
		local gold = MelloUI:PaletteCode("selectedTrim")
		local link = string.format("%s|Haddon:MelloUI:rt:%d|h[%s]|h|r", gold, G.routeN, M.Tr("Save it"))
		MelloUI:Print(M.F("%s shares the route %s (%d stops).", who, name, #r.stops) .. " " .. link)
	end

	function G.KeepRoute(id)
		local r = G.routes[tonumber(id)]
		if r and M.isEnabled then
			G.routes[tonumber(id)] = nil
			M.Stops.Keep(r)
		end
	end

	function G.Start()
		if G.on then
			return
		end
		G.on = true
		if Channel() then
			Channel().Listen(G.PREFIX, Heard)
		end
		local Menu = rawget(_G, "Menu")
		if not G.menus and Menu and Menu.ModifyMenu then
			G.menus = true
			for _, tag in ipairs({ "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER", "MENU_UNIT_RAID", "MENU_UNIT_PLAYER",
				"MENU_UNIT_FRIEND", "MENU_UNIT_GUILD", "MENU_UNIT_TARGET" }) do
				pcall(Menu.ModifyMenu, tag, G.Menu)
			end
		end
	end

	function G.Stop()
		G.on = false
		if Channel() then
			Channel().Listen(G.PREFIX, nil)
		end
		wipe(G.shared)
		wipe(G.askers)
		G.sent, G.waiting = nil, nil
	end

	function G.Second()
		if not G.on then
			return
		end
		G.Tick()
		G.Beat()
	end
end

--------------------------------------------------------------------------------
-- (2.1.128, Pathfinding 2.0 Beta) Several stops in one trip, through the trip (M:Trip): each stop moves on by itself
-- once reached (`auto`).
--   Quest run (/route quests): every tracked quest not yet complete, at its objective's place (the companion's
--   data, else the game's own point), in the order quickest to walk through (each place priced from the start and
--   from every other: exactly for up to EXACT stops, the nearest next and swaps of two beyond). A stop whose quest is
--   done meanwhile is passed (M.Stops.Tick).
--   Your own stops (Ctrl-Shift-click on MelloUI's map, /route add [zone] x y): kept in the order added, led by
--   /route go, or quickest-first by /route go best; /route stops lists them, /route stops clear forgets them.
--------------------------------------------------------------------------------
do
	local St = { EXACT = 9, MAX = 25, RECENT = 10, list = {}, OWNER = "MelloUI:RouteStops", SAME = 10, PICKUP_NEAR = 300,
		PICKUPS = 6, PICKUP_ABOVE = 2, SAVED = 20 }
	M.Stops = St

	local function Here()
		local cont, x, y = PlayerYards()
		return cont and { cont, x, y } or nil
	end

	-- the order quickest to walk through `stops` ({ cont, x, y } each) from `from`: a list of their indexes
	local function Best(from, cost)
		local n = #cost - 1   -- (cost[1] is from the start: row and column 1)
		local idx = {}
		if n <= St.EXACT then
			-- Held-Karp over the subsets: the open path from the start through every stop
			local full = 2 ^ n - 1
			local dp, par = {}, {}
			for j = 1, n do
				local m = 2 ^ (j - 1)
				dp[m * 16 + j] = cost[1][j + 1]
			end
			for mask = 1, full do
				for j = 1, n do
					local bit = 2 ^ (j - 1)
					local v = dp[mask * 16 + j]
					if v and mask % (bit * 2) >= bit then
						for k = 1, n do
							local kb = 2 ^ (k - 1)
							if mask % (kb * 2) < kb then
								local c = cost[j + 1][k + 1]
								if c then
									local key, nv = (mask + kb) * 16 + k, v + c
									if not dp[key] or nv < dp[key] then
										dp[key], par[key] = nv, j
									end
								end
							end
						end
					end
				end
			end
			local best, bj
			for j = 1, n do
				local v = dp[full * 16 + j]
				if v and (not best or v < best) then
					best, bj = v, j
				end
			end
			if not bj then
				for j = 1, n do
					idx[j] = j
				end
				return idx
			end
			local mask, j = full, bj
			while j do
				table.insert(idx, 1, j)
				local pj = par[mask * 16 + j]
				mask = mask - 2 ^ (j - 1)
				j = pj
			end
			return idx
		end
		-- the nearest next, then swaps of two while the walk gets shorter
		local left, at = {}, 1
		for j = 1, n do
			left[j] = true
		end
		for _ = 1, n do
			local pick, pc
			for j in pairs(left) do
				local c = cost[at][j + 1] or math.huge
				if not pc or c < pc then
					pick, pc = j, c
				end
			end
			idx[#idx + 1] = pick
			left[pick] = nil
			at = pick + 1
		end
		local function Len(o)
			local sum, prev = 0, 1
			for _, j in ipairs(o) do
				sum = sum + (cost[prev][j + 1] or 1e6)
				prev = j + 1
			end
			return sum
		end
		local better = true
		while better do
			better = false
			for i = 1, n - 1 do
				for k = i + 1, n do
					local o = {}
					for m = 1, n do
						o[m] = idx[m]
					end
					for m = 0, math.floor((k - i) / 2) do
						o[i + m], o[k - m] = idx[k - m], idx[i + m]
					end
					if Len(o) < Len(idx) - 0.5 then
						idx, better = o, true
					end
				end
			end
		end
		return idx
	end

	-- stops ({ cont, x, y, label, mapID, mx, my, quest } each) priced from the start and each other, then led in the
	-- quickest order
	function St.Lead(stops, kind, done, loop)
		local from = Here()
		if not from or #stops == 0 then
			return false
		end
		if not Build.Ready() then
			M:WhenReady(function()
				St.Lead(stops, kind, done, loop)
			end)
			return true
		end
		local places = {}
		for i, s in ipairs(stops) do
			places[i] = { s.cont, s.x, s.y }
		end
		local cost, pending = {}, #stops + 1
		local function Row(i, p)
			cost[i] = {}
			local job = { kind = "price", scont = p[1], sx = p[2], sy = p[3], places = places, costs = {}, noCap = true,
				noPorts = i > 1 }
			job.done = function(j)
				j.ended = true
				for k = 1, #places do
					cost[i][k + 1] = (i == k + 1) and 0 or j.costs[k]
				end
				pending = pending - 1
				if pending == 0 then
					local order = Best(from, cost)
					local list = { kind = kind, loop = loop }
					for _, k in ipairs(order) do
						local s = stops[k]
						list[#list + 1] = { mapID = s.mapID, mx = s.mx, my = s.my, label = s.label, auto = true,
							quest = s.quest, why = s.why, ids = s.ids }
					end
					local ok = M:Trip(list)
					if done then
						done(ok, #list)
					end
				end
			end
			if Search.Run(job) then
				job.done(job)
			end
		end
		Row(1, from)
		for i, s in ipairs(stops) do
			Row(i + 1, { s.cont, s.x, s.y })
		end
		return true
	end

	local function Done(questID)
		if C_QuestLog and C_QuestLog.IsComplete then
			local ok, v = pcall(C_QuestLog.IsComplete, questID)
			if ok and Plain(v) then
				return true
			end
		end
		if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
			local ok, index = pcall(C_QuestLog.GetLogIndexForQuestID, questID)
			return ok and not index
		end
		return false
	end

	local function InLog(questID)
		if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
			local ok, index = pcall(C_QuestLog.GetLogIndexForQuestID, questID)
			return ok and Plain(index) and true or false
		end
		return true
	end

	local function Complete(questID)
		if C_QuestLog and C_QuestLog.IsComplete then
			local ok, v = pcall(C_QuestLog.IsComplete, questID)
			return ok and Plain(v) and true or false
		end
		return false
	end

	-- (2.1.128) the Quest List's rows by quest id (its data, Questie's: Core/QuestSource.lua), made again when its rows are
	local rowOf, rowsSeen = {}, nil
	local function QuestRows()
		local QL = rawget(MelloUI, "QuestList")
		local all = type(QL) == "table" and QL.allRows
		if type(all) ~= "table" then
			return nil
		end
		if rowsSeen ~= all then
			rowsSeen = all
			wipe(rowOf)
			for _, row in ipairs(all) do
				local id = row[QL.F_ID]
				if id and not rowOf[id] then
					rowOf[id] = row
				end
			end
		end
		return QL
	end

	-- a stop of these, or one already there within SAME yards (one NPC's quests: one stop)
	local function Join(out, cont, x, y, why, id, label)
		for _, o in ipairs(out) do
			if o.why == why and o.cont == cont and Dist(o.x, o.y, x, y) <= St.SAME then
				o.ids[#o.ids + 1] = id
				return
			end
		end
		local mapID, mx, my = MapPointOfYards(cont, x, y)
		if mapID then
			out[#out + 1] = { cont = cont, x = x, y = y, mapID = mapID, mx = mx, my = my, why = why, ids = { id },
				label = label }
		end
	end

	local function Title(id)
		if C_QuestLog and C_QuestLog.GetTitleForQuestID then
			local ok, t = pcall(C_QuestLog.GetTitleForQuestID, id)
			return ok and Plain(t) or nil
		end
		return nil
	end

	-- (2.1.128) every quest in the log ready to hand in, at its turn-in (the Quest List's row; else the game's own point)
	local function TurnIns(out, QL)
		local ids = {}
		if not (QL and QL.LogQuestIDs) then
			return
		end
		pcall(QL.LogQuestIDs, ids)
		for _, id in ipairs(ids) do
			if Complete(id) then
				local row = rowOf[id]
				local cont, x, y
				if row and (row[QL.F_ENDERWX] or 0) ~= 0 then
					cont, x, y = YardsOfWorld(row[QL.F_ENDERCONT], row[QL.F_ENDERWX], row[QL.F_ENDERWY])
				end
				if not cont then
					local mapID, mx, my = QuestObjectivePoint(id)
					if mapID then
						cont, x, y = ToYards(mapID, mx, my)
					end
				end
				if cont then
					local who = row and row[QL.F_ENDER] ~= "" and row[QL.F_ENDER] or nil
					Join(out, cont, x, y, "turnin", id, M.IconMark("turnin_mark", 16) .. " "
						.. M.F("Hand in: %s", who or Title(id) or M.Tr("quest")))
				end
			end
		end
	end

	-- the game would give it now: for you, not taken nor done, nothing missing first, not from an item, not a season's,
	-- at most PICKUP_ABOVE levels over yours
	local function Offered(QL, row, level)
		local id = row[QL.F_ID]
		if (row[QL.F_EVENT] or 0) ~= 0 or (row[QL.F_WX] or 0) == 0 or (row[QL.F_REQ] or 0) > level
			or (row[QL.F_LEVEL] or 0) > level + St.PICKUP_ABOVE then
			return false
		end
		if QL.IsItemStart and QL.IsItemStart(row) then
			return false
		end
		return QL.Eligible(row) and not QL.IsCompleted(id) and not QL.IsOnQuest(id) and not QL.Unmet(row)
	end

	-- (2.1.128) quests to pick up within PICKUP_NEAR yards of you or of another stop, on your continent: at most PICKUPS
	-- givers, the nearest first
	local function PickUps(out, QL)
		local pcont, px, py = PlayerYards()
		if not (pcont and QL and QL.Eligible and QL.Unmet) then
			return
		end
		local level = Plain(UnitLevel("player")) or 1
		local near = {}
		for id, row in pairs(rowOf) do
			if Offered(QL, row, level) then
				local cont, x, y = YardsOfWorld(row[QL.F_CONT], row[QL.F_WX], row[QL.F_WY])
				if cont == pcont then
					local d = Dist(px, py, x, y)
					for _, o in ipairs(out) do
						if o.cont == cont then
							d = math.min(d, Dist(o.x, o.y, x, y))
						end
					end
					if d <= St.PICKUP_NEAR then
						near[#near + 1] = { d = d, id = id, cont = cont, x = x, y = y, who = row[QL.F_GIVER] }
					end
				end
			end
		end
		table.sort(near, function(a, b) return a.d < b.d end)
		local givers = 0
		for _, n in ipairs(near) do
			local before = #out
			Join(out, n.cont, n.x, n.y, "pickup", n.id, M.IconMark("quest_mark", 16) .. " "
				.. M.F("Pick up: %s", (n.who ~= "" and n.who) or M.Tr("quest")))
			if #out > before then
				givers = givers + 1
				if givers >= St.PICKUPS then
					return
				end
			end
		end
	end

	-- the tracked quests: those not yet complete at their objectives' places; (2.1.128) every quest ready to hand in at
	-- its turn-in; with `pickups`, the quests to pick up near you and the others
	function St.QuestStops(pickups)
		local out = {}
		local CQ = C_QuestLog
		local QL = QuestRows()
		if CQ and CQ.GetNumQuestWatches and CQ.GetQuestIDForQuestWatchIndex then
			local okN, n = pcall(CQ.GetNumQuestWatches)
			for i = 1, (okN and tonumber(Plain(n)) or 0) do
				local ok, id = pcall(CQ.GetQuestIDForQuestWatchIndex, i)
				id = ok and Plain(id) or nil
				if id and id ~= 0 and not Done(id) then
					local cont, x, y, oname = ObjectiveSpot(id)
					local mapID, mx, my
					if cont then
						mapID, mx, my = MapPointOfYards(cont, x, y)
					else
						mapID, mx, my = QuestObjectivePoint(id)
						if mapID then
							cont, x, y = ToYards(mapID, mx, my)
						end
					end
					if cont then
						out[#out + 1] = { cont = cont, x = x, y = y, mapID = mapID, mx = mx, my = my, quest = id,
							label = M.IconMark("quest_mark", 16) .. " " .. (oname or Title(id) or M.Tr("quest")) }
					end
				end
			end
		end
		TurnIns(out, QL)
		if pickups and QL then
			PickUps(out, QL)
		end
		while #out > St.MAX do
			table.remove(out)
		end
		return out
	end

	-- a quest stop's reason gone: its quest done (an objective), handed in (a turn-in), taken (a pick-up)
	function St.Passed(s)
		if s.why == "turnin" or s.why == "pickup" then
			for _, id in ipairs(s.ids or {}) do
				if s.why == "turnin" and InLog(id) then
					return false
				end
				if s.why == "pickup" and not InLog(id) and not Complete(id) then
					local QL = rawget(MelloUI, "QuestList")
					if not (type(QL) == "table" and QL.IsCompleted and QL.IsCompleted(id)) then
						return false
					end
				end
			end
			return true
		end
		return s.quest ~= nil and Done(s.quest)
	end

	function St.Quests()
		local stops = St.QuestStops(M.db and M.db.questPickups)
		if #stops == 0 then
			MelloUI:Print(M.Tr("Route: no tracked quest with a place to go to. Track the quests you want to do first."))
			return
		end
		MelloUI:Print(M.F("Route: working out the quickest order for %d quests...", #stops))
		St.Lead(stops, "quests", function(ok, n)
			if ok then
				MelloUI:Print(M.F("Route: %d stops, quickest first. Each moves on to the next once you get there.", n))
			end
		end)
	end

	-- (every second or two) on a quest run: the stop led passed once its quest is done
	function St.Tick()
		St.Remember()
		M.Detour.Tick()
		local trip = M.trip
		if #St.list > 0 and St.leading ~= (trip and trip.kind == "stops" or false) then
			St.Pins()   -- (a trip through them begun or ended: the pins back, or left to the trip)
		end
		if not (trip and trip.kind == "quests") then
			return
		end
		local s = trip.stops[trip.at]
		if s and (s.quest or s.why) and St.Passed(s) then
			if trip.at < #trip.stops then
				M:TripNext()
			else
				M:TripEnd()
			end
		end
	end

	function St.Add(mapID, mx, my, label)
		local cont, x, y = ToYards(mapID, mx, my)
		if not cont then
			return false
		end
		local list = St.list
		if #list >= St.MAX then
			MelloUI:Print(M.F("Route: at most %d stops.", St.MAX))
			return false
		end
		local zone = MelloUI.Safe.Value((C_Map.GetMapInfo(mapID) or {}).name)
		label = label or string.format("%s%.1f, %.1f", type(zone) == "string" and (zone .. " ") or "", mx * 100, my * 100)
		list[#list + 1] = { cont = cont, x = x, y = y, mapID = mapID, mx = mx, my = my, name = label }
		St.Number()
		MelloUI:Print(M.F("Route: stop %d added: %s. /route go to set off, /route go best for the quickest order.",
			#list, label))
		return true
	end

	-- each stop's label by its place in the list (again after one is taken out), and the map's pins
	function St.Number()
		for i, s in ipairs(St.list) do
			s.label = M.IconMark("goal_pin", 16) .. " " .. M.F("Stop %d: %s", i, s.name)
		end
		St.Pins()
		Redraw()   -- (the game's world map's marks, M.StopsDraw)
		MelloUI:Fire("route:routing")   -- (MelloUI's map: its Routing page)
	end

	function St.Remove(i)
		local s = table.remove(St.list, i)
		if s then
			MelloUI:Print(M.F("Route: stop %d taken out: %s.", i, s.name))
			St.Number()
		end
	end

	-- (MelloUI's map) a numbered pin on each stop, from the continent's zoom on; none while a trip through them is led
	-- (the trip numbers the stops ahead itself, M.TripDraw)
	function St.Pins()
		local MapAPI = rawget(MelloUI, "Map")
		if not (MapAPI and MapAPI.AddPin and MapAPI.ClearPins) then
			return
		end
		local trip = M.trip
		St.leading = trip and trip.kind == "stops" or false
		MapAPI:ClearPins(St.OWNER)
		if St.leading or not M:CanChase() then
			return
		end
		local Look = MelloUI.Look
		local pal = type(Look) == "table" and type(Look.Palette) == "function" and Look.Palette(nil, true) or MelloUI.Palette
		local c = type(pal) == "table" and pal.selectedTrim
		local gold = type(c) == "table" and c[1] and { c[1], c[2], c[3] } or nil
		for i, s in ipairs(St.list) do
			MapAPI:AddPin(St.OWNER, i, s.mapID, s.mx, s.my, {
				icon = "pad_pill_disc", size = 20, rgb = gold, core = "innerPanel", coreIcon = "pad_pill_disc", rim = 2,
				number = i, numberKey = "text", show = "continent", right = true,
				tip = function(key)
					local st = St.list[key]
					return st and st.label or "", M.Tr("Right-click: take this stop out")
				end,
				click = function(key, button)
					if button == "RightButton" then
						St.Remove(key)
					end
				end,
			})
		end
	end

	-- (loop, 2.1.128: round and round, the first stop again after the last)
	function St.Go(best, loop)
		local list = St.list
		if #list == 0 then
			MelloUI:Print(M.Tr("Route: no stops yet. Ctrl-Shift-click on MelloUI's map, or type /route add 45.2 63.8."))
			return
		end
		if best then
			St.Lead(list, "stops", nil, loop)
			return
		end
		local stops = { kind = "stops", loop = loop }
		for i, s in ipairs(list) do
			stops[i] = { mapID = s.mapID, mx = s.mx, my = s.my, label = s.label, auto = true }
		end
		M:Trip(stops)
	end

	function St.Show()
		if #St.list == 0 then
			MelloUI:Print(M.Tr("Route: no stops yet. Ctrl-Shift-click on MelloUI's map, or type /route add 45.2 63.8."))
			return
		end
		for _, s in ipairs(St.list) do
			MelloUI:Print("  " .. s.label)
		end
	end

	function St.Clear()
		wipe(St.list)
		St.Pins()
		Redraw()
		MelloUI:Fire("route:routing")
		MelloUI:Print(M.Tr("Route: your stops are cleared."))
	end

	-- (MelloUI's map: Ctrl-Shift-click) a stop at a map's point
	function M:AddStop(mapID, mx, my)
		return M:CanChase() and St.Add(mapID, mx, my) or false
	end

	-- a stop moved one place up (-1) or down (+1)
	function St.Move(i, by)
		local list, j = St.list, i + by
		if list[i] and list[j] then
			list[i], list[j] = list[j], list[i]
			St.Number()
		end
	end

	-- (2.1.128) Saved routes (db.saved, at most SAVED): your stops kept under a name, loaded again, led (round and round
	-- while Going Round is on), or shared with your group (M.Group.ShareRoute)
	local function Saved()
		local list = M.db and type(M.db.saved) == "table" and M.db.saved or {}
		if M.db then
			M.db.saved = list
		end
		return list
	end
	St.Saved = Saved

	local function Copy(s)
		return { mapID = s.mapID, mx = s.mx, my = s.my, name = s.name }
	end

	function St.Save(name)
		if #St.list == 0 then
			MelloUI:Print(M.Tr("Route: no stops to save. Add some stops first."))
			return
		end
		local list = Saved()
		name = MelloUI.Safe.Text(name)
		name = name and name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("[|;~]", ""):sub(1, 40) or ""
		if name == "" then
			name = M.F("Route %d", #list + 1)
		end
		local keep = { name = name, stops = {} }
		for i, st in ipairs(St.list) do
			keep.stops[i] = Copy(st)
		end
		for i = #list, 1, -1 do
			if list[i].name == name then
				keep.loop = list[i].loop
				table.remove(list, i)
			end
		end
		table.insert(list, 1, keep)
		while #list > St.SAVED do
			table.remove(list)
		end
		MelloUI:Fire("route:routing")
		MelloUI:Print(M.F("Route: saved %s (%d stops).", name, #keep.stops))
	end

	-- a saved route's stops made your stops (the ones there replaced): true when any could be placed
	function St.Load(i)
		local r = Saved()[i]
		if not (r and type(r.stops) == "table") then
			return false
		end
		wipe(St.list)
		for _, st in ipairs(r.stops) do
			local cont, x, y = ToYards(st.mapID, st.mx, st.my)
			if cont and #St.list < St.MAX then
				St.list[#St.list + 1] = { cont = cont, x = x, y = y, mapID = st.mapID, mx = st.mx, my = st.my,
					name = st.name or M.Tr("stop") }
			end
		end
		St.Number()
		return #St.list > 0
	end

	function St.GoSaved(i)
		local r = Saved()[i]
		if r and St.Load(i) then
			St.Go(false, r.loop)
		end
	end

	-- (a route shared by someone in your group, M.Group) kept among the saved ones
	function St.Keep(r)
		local list = Saved()
		table.insert(list, 1, r)
		while #list > St.SAVED do
			table.remove(list)
		end
		MelloUI:Fire("route:routing")
		MelloUI:Print(M.F("Route: saved %s (%d stops). Find it in the Route Planner beside MelloUI's map.", r.name,
			#r.stops))
	end

	-- (every second) a new destination of the player's own kept among the recent places (db.recent, the newest first)
	function St.Remember()
		local d = destination
		if d == St.lastDest then
			return
		end
		St.lastDest = d
		MelloUI:Fire("route:routing")
		local trip = M.trip
		if not d or d.chase or (trip and trip.lead == d) or not M.db then
			return
		end
		local mapID, mx, my = d.mapID, d.mx, d.my
		if not (mapID and mx and my) then
			mapID, mx, my = MapPointOfYards(d.cont, d.x, d.y)
		end
		if not mapID then
			return
		end
		local label = DestinationLabel(d) or M.Tr("destination")
		local list = type(M.db.recent) == "table" and M.db.recent or {}
		M.db.recent = list
		for i = #list, 1, -1 do
			local r = list[i]
			if type(r) ~= "table" or (r.mapID == mapID and math.abs(r.mx - mx) < 0.003 and math.abs(r.my - my) < 0.003) then
				table.remove(list, i)
			end
		end
		table.insert(list, 1, { label = label, mapID = mapID, mx = mx, my = my })
		while #list > St.RECENT do
			table.remove(list)
		end
	end

	-- (MelloUI's map, its Routing page) what there is to show, read only; version changes with any of it
	function M:RoutingState()
		local out = { stops = {}, recent = {}, group = {}, on = M:CanChase() and true or false }
		local d = destination
		out.dest = d and (DestinationLabel(d) or M.Tr("destination")) or nil
		local trip = M.trip
		if trip and trip.lead == d then
			out.trip = { kind = trip.kind, at = trip.at, n = #trip.stops, loop = trip.loop }
		end
		for i, s in ipairs(St.list) do
			out.stops[i] = { name = s.name, mapID = s.mapID, mx = s.mx, my = s.my }
		end
		for i, r in ipairs(type(M.db and M.db.recent) == "table" and M.db.recent or {}) do
			out.recent[i] = r
		end
		for _, h in pairs(M.Group.shared) do
			out.group[#out.group + 1] = { name = h.name, label = h.label, mapID = h.mapID, mx = h.mx, my = h.my }
		end
		table.sort(out.group, function(a, b) return a.name < b.name end)
		-- (2.1.128) the quest run's stops (hand-ins counted apart), saved routes, flight masters not found, the Services
		out.quests, out.turnIns = 0, 0
		for _, q in ipairs(St.QuestStops()) do
			if q.why == "turnin" then
				out.turnIns = out.turnIns + #q.ids
			else
				out.quests = out.quests + 1
			end
		end
		out.pickups = M.db.questPickups and true or false
		out.saved = {}
		for i, r in ipairs(Saved()) do
			out.saved[i] = { name = r.name, n = type(r.stops) == "table" and #r.stops or 0, loop = r.loop and true or false }
		end
		out.flights = {}
		for i, u in ipairs(M.Detour.Unknown(M.Detour.UNKNOWN) or {}) do
			local mapID, mx, my = MapPointOfYards(u.t.cont, u.t.x, u.t.y)
			out.flights[i] = { name = u.t.name, yards = u.d, mapID = mapID, mx = mx, my = my }
		end
		local svc = MelloUI:GetModule("Services", true)
		out.services = (svc and type(svc.Find) == "function" and type(svc.GoTo) == "function") and true or false
		local sig = { tostring(out.on), tostring(out.dest), trip and (trip.kind or "") .. trip.at .. "/" .. #trip.stops
			.. (trip.loop and "o" or "") or "-", out.quests .. "+" .. out.turnIns .. tostring(out.pickups),
			tostring(out.services) }
		for _, r in ipairs(out.saved) do
			sig[#sig + 1] = r.name .. r.n .. tostring(r.loop)
		end
		for _, f in ipairs(out.flights) do
			sig[#sig + 1] = tostring(f.name)
		end
		for _, s in ipairs(out.stops) do
			sig[#sig + 1] = s.name
		end
		for _, r in ipairs(out.recent) do
			sig[#sig + 1] = tostring(r.label)
		end
		for _, h in ipairs(out.group) do
			sig[#sig + 1] = h.name .. ">" .. tostring(h.label)
		end
		out.version = table.concat(sig, "|")
		return out
	end

	-- (the Routing page) a button or a row: what it does
	function M:RoutingAct(what, arg)
		if not M:CanChase() then
			return
		end
		local recent = type(M.db.recent) == "table" and M.db.recent or {}
		if what == "clear" then
			if M.trip then
				M:TripEnd()
			else
				if destination and destination.fromWaypoint and C_Map.ClearUserWaypoint then
					pcall(C_Map.ClearUserWaypoint)
				end
				M:Clear()
			end
		elseif what == "next" then
			M:TripNext()
		elseif what == "queue" then
			local d = destination
			if d then
				local mapID, mx, my = d.mapID, d.mx, d.my
				if not (mapID and mx and my) then
					mapID, mx, my = MapPointOfYards(d.cont, d.x, d.y)
				end
				if mapID then
					St.Add(mapID, mx, my, MelloUI.Safe.Text(DestinationLabel(d)))
				end
			end
		elseif what == "go" then
			St.Go(false)
		elseif what == "best" then
			St.Go(true)
		elseif what == "stopsClear" then
			St.Clear()
		elseif what == "remove" then
			St.Remove(arg)
		elseif what == "up" then
			St.Move(arg, -1)
		elseif what == "down" then
			St.Move(arg, 1)
		elseif what == "stop" then
			local s = St.list[arg]
			if s then
				local rest = { kind = "stops" }
				for i = arg, #St.list do
					local t = St.list[i]
					rest[#rest + 1] = { mapID = t.mapID, mx = t.mx, my = t.my, label = t.label, auto = true }
				end
				M:Trip(rest)
			end
		elseif what == "quests" then
			St.Quests()
		elseif what == "recent" or what == "recentStop" then
			local r = recent[arg]
			if r and what == "recent" then
				M:SetDestinationTo({ mapID = r.mapID, x = r.mx, y = r.my }, r.label, true)
			elseif r then
				St.Add(r.mapID, r.mx, r.my, MelloUI.Safe.Text(r.label))
			end
		elseif what == "recentClear" then
			M.db.recent = {}
			MelloUI:Fire("route:routing")
		elseif what == "goLoop" then
			St.Go(false, true)
		elseif what == "pickups" then
			M.db.questPickups = not M.db.questPickups or nil
			MelloUI:Fire("route:routing")
		elseif what == "save" then
			St.Save(arg)
		elseif what == "savedGo" then
			St.GoSaved(arg)
		elseif what == "savedLoad" then
			St.Load(arg)
		elseif what == "savedLoop" or what == "savedForget" or what == "savedShare" then
			local list = Saved()
			local r = list[arg]
			if r and what == "savedLoop" then
				r.loop = not r.loop or nil
			elseif r and what == "savedForget" then
				table.remove(list, arg)
			elseif r then
				M.Group.ShareRoute(r)
			end
			MelloUI:Fire("route:routing")
		elseif what == "service" or what == "serviceStop" then
			local svc = MelloUI:GetModule("Services", true)
			local opts = arg == "vendor" and { letters = "df", fallback = "innkeeper", label = "Restock" } or nil
			if not (svc and svc.GoTo and svc.Find) then
				return
			end
			if what == "service" then
				svc:GoTo(arg, opts)
				return
			end
			svc:Find(arg, opts, function(c, label)
				local cont, x, y
				if c then
					cont, x, y = CandidateYards(c)
				end
				local mapID, mx, my
				if cont then
					mapID, mx, my = MapPointOfYards(cont, x, y)
				end
				if mapID then
					St.Add(mapID, mx, my, MelloUI.Safe.Text(((label or ""):gsub("|T.-|t%s*", ""))))
				else
					MelloUI:Print(M.Tr("Route: none of those is known on this continent yet."))
				end
			end)
		elseif what == "flight" or what == "flightStop" then
			local f = (M.Detour.Unknown(M.Detour.UNKNOWN) or {})[arg]
			local mapID, mx, my
			if f then
				mapID, mx, my = MapPointOfYards(f.t.cont, f.t.x, f.t.y)
			end
			if mapID and what == "flight" then
				M:SetDestinationTo({ mapID = mapID, x = mx, y = my }, M.Detour.FlightLabel(f.t), true)
			elseif mapID then
				St.Add(mapID, mx, my, M.F("New flight master: %s", f.t.name or "?"))
			end
		elseif what == "group" then
			M.Group.GoWith(arg)
		elseif what == "meet" then
			if not M:MeetHalfway(arg) then
				MelloUI:Print(M.F("Route: no place known for %s. Only members of your group, and guild members who share their place, can be found.", arg))
			end
		end
	end
end

--------------------------------------------------------------------------------
-- (2.1.128, Pathfinding 2.0 Beta) Detours: a stop put in before the place you are heading to, when it costs little.
--   Repair On The Way (repairStop): your gear below When Gear Is Below (repairBelow), or a piece broken -- the
--   nearest repair (MelloUI's Services, Services:Find) when it adds at most a quarter of the way (MIN to MOST seconds;
--   up to BROKEN with broken gear). Passed once the gear is repaired; offered once until it is.
--   Find New Flight Masters (flightStops): a flight master on your side you have not found yet (once a flight
--   master's map has shown which you have), within CORRIDOR yards of the straight way, when it adds at most FLIGHT
--   seconds or a fifth of the way. Passed once its flight master's map has been opened.
-- Asked once for each new destination on your continent (and again when the gear goes low); never on a route that
-- goes round, nor while following a player. In a trip: before its stop led; else before the destination (a tracked
-- quest's leads again after it).
--------------------------------------------------------------------------------
do
	local Det = { MIN = 60, SHARE = 0.25, MOST = 240, BROKEN = 600, FLIGHT = 90, FLIGHT_SHARE = 0.2, FLIGHT_MOST = 180,
		CORRIDOR = 700, SLOTS = 19, UNKNOWN = 5, passed = {},
		OWN = { stops = true, quests = true, detour = true } }   -- (the trips a detour may go into: Route's own)   -- (passed: [flight node] = true, led once this session)
	M.Detour = Det

	-- the worn gear's lowest durability (0..1) and whether a piece is broken
	function Det.Gear()
		local lowest, broken = 1, false
		local get = _G.GetInventoryItemDurability
		if type(get) ~= "function" then
			return lowest, broken
		end
		for slot = 1, Det.SLOTS do
			local ok, cur, most = pcall(get, slot)
			cur, most = ok and Plain(cur) or nil, ok and Plain(most) or nil
			if type(cur) == "number" and type(most) == "number" and most > 0 then
				lowest = math.min(lowest, cur / most)
				if cur <= 0 then
					broken = true
				end
			end
		end
		return lowest, broken
	end

	function Det.Low()
		local lowest, broken = Det.Gear()
		local below = tonumber(M.db and M.db.repairBelow) or 0.25
		return broken or lowest <= below, lowest, broken
	end

	local function Clock(sec)
		sec = math.max(0, math.floor(sec + 0.5))
		return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
	end

	-- the stop led now, when it is one of these
	local function Led()
		local trip = M.trip
		local s = trip and trip.lead == destination and trip.stops[trip.at]
		return (s and s.detour) and s or nil, trip
	end

	-- the stop put in before the one led now
	function Det.Insert(stop)
		local d = destination
		if not d then
			return false
		end
		stop.auto = true
		local trip = M.trip
		local list
		if trip and trip.lead == d then
			list = { kind = trip.kind, stop }
			for i = trip.at, #trip.stops do
				list[#list + 1] = trip.stops[i]
			end
		elseif d.fromQuest then
			list = { kind = "detour", stop }   -- (then the tracked quest leads again: its route as ever)
		else
			local mapID, mx, my = d.mapID, d.mx, d.my
			if not (mapID and mx and my) then
				mapID, mx, my = MapPointOfYards(d.cont, d.x, d.y)
			end
			if not mapID then
				return false
			end
			list = { kind = "detour", stop, { mapID = mapID, mx = mx, my = my, label = d.label } }
		end
		return M:Trip(list)
	end

	-- the seconds a stop at (cont, x, y) adds on the way to the destination: done(extra, direct), or done(nil)
	function Det.Price(cont, x, y, done)
		local pcont, px, py = PlayerYards()
		local d = destination
		if not (pcont and d and d.cont) then
			return false
		end
		local goal = { d.cont, d.x, d.y }
		return M:PriceFrom({ pcont, px, py }, { { cont, x, y }, goal }, function(costs)
			local there, direct = costs[1], costs[2]
			if not (there and direct) then
				done(nil)
				return
			end
			if not M:PriceFrom({ cont, x, y }, { goal }, function(onward)
				if onward[1] then
					done(there + onward[1] - direct, direct)
				else
					done(nil)
				end
			end, true) then
				done(nil)
			end
		end, true)
	end

	-- a candidate (yards, map point or the world's) as a trip's stop
	local function StopOf(c, label)
		if c.mapID then
			return { mapID = c.mapID, mx = c.x, my = c.y, label = label }
		end
		return { wcont = c.cont, wx = c.wx, wy = c.wy, label = label }
	end

	function Det.Repair(lowest, broken)
		local svc = MelloUI:GetModule("Services", true)
		if not (svc and type(svc.Find) == "function") then
			return
		end
		local mine = destination
		Det.busy = true
		svc:Find("repair", nil, function(c, label)
			local cont, x, y
			if c then
				cont, x, y = CandidateYards(c)
			end
			if not (cont and destination == mine) or not Det.Price(cont, x, y, function(extra, direct)
				Det.busy = false
				if destination ~= mine or not extra then
					return
				end
				local most = broken and Det.BROKEN or math.min(Det.MOST, math.max(Det.MIN, Det.SHARE * direct))
				if extra > most then
					return
				end
				local stop = StopOf(c, label)
				stop.detour = "repair"
				if Det.Insert(stop) then
					Det.repairLed = true
					MelloUI:Print(M.F("Route: your gear is at %d%%, so the way now goes past %s (%s longer).",
						math.floor(lowest * 100 + 0.5), c.name or M.Tr("a repair"), Clock(extra)))
				end
			end) then
				Det.busy = false
			end
		end)
	end

	-- the flight masters on your side you have not found, on your continent, nearest first (at most n); nil while it is
	-- not known which you have (no flight master's map opened yet)
	function Det.Unknown(n)
		local known = CharFlights()
		local pcont, px, py = PlayerYards()
		if not (pcont and taxis and next(known)) then
			return nil
		end
		local out = {}
		for id, t in pairs(taxis) do
			if t.cont == pcont and not known[id] then
				out[#out + 1] = { id = id, t = t, d = Dist(px, py, t.x, t.y) }
			end
		end
		table.sort(out, function(a, b) return a.d < b.d end)
		for i = #out, (n or #out) + 1, -1 do
			out[i] = nil
		end
		return out
	end

	function Det.FlightLabel(t)
		return M.IconMark("svc_flight", 16) .. " " .. M.F("New flight master: %s", t.name or "?")
	end

	function Det.Flights()
		local known = CharFlights()
		local pcont, px, py = PlayerYards()
		local d = destination
		if not (pcont and d and taxis and next(known)) then
			return
		end
		local direct = Dist(px, py, d.x, d.y)
		local best, bestExtra
		for id, t in pairs(taxis) do
			if t.cont == pcont and not known[id] and not Det.passed[id] then
				local extra = Dist(px, py, t.x, t.y) + Dist(t.x, t.y, d.x, d.y) - direct
				if extra <= Det.CORRIDOR and (not bestExtra or extra < bestExtra) then
					best, bestExtra = id, extra
				end
			end
		end
		local t = best and taxis[best]
		if not t then
			return
		end
		local mine = destination
		Det.busy = true
		if not Det.Price(t.cont, t.x, t.y, function(extra, secs)
			Det.busy = false
			if destination ~= mine or not extra then
				return
			end
			if extra > math.min(Det.FLIGHT_MOST, math.max(Det.FLIGHT, Det.FLIGHT_SHARE * secs)) then
				return
			end
			local mapID, mx, my = MapPointOfYards(t.cont, t.x, t.y)
			if not mapID then
				return
			end
			local stop = { mapID = mapID, mx = mx, my = my, label = Det.FlightLabel(t), detour = "flight", taxi = best }
			if Det.Insert(stop) then
				Det.passed[best] = true
				MelloUI:Print(M.F("Route: the way now goes past %s, a flight master you have not found yet (%s longer).",
					t.name or "?", Clock(extra)))
			end
		end) then
			Det.busy = false
		end
	end

	-- (every second or two, M.Stops.Tick)
	function Det.Tick()
		if not (M.db and M:CanChase()) then
			return
		end
		local s, trip = Led()
		if s then
			local gone = (s.detour == "repair" and not Det.Low()) or (s.detour == "flight" and CharFlights()[s.taxi])
			if gone then
				if trip.at < #trip.stops then
					M:TripNext()
				else
					M:TripEnd()
				end
			end
			return
		end
		local low, lowest, broken = Det.Low()
		if not low then
			Det.repairLed = nil
		elseif not Det.wasLow then
			Det.asked = nil   -- (gone low on the way: asked again)
		end
		Det.wasLow = low
		local d = destination
		if not d or d.chase or Det.busy or Det.asked == d
			or (trip and trip.lead == d and (trip.loop or not Det.OWN[trip.kind or ""])) then
			return
		end
		local pcont = PlayerYards()
		if pcont ~= d.cont or not Build.Ready() then
			return
		end
		Det.asked = d
		if low and M.db.repairStop ~= false and not Det.repairLed then
			Det.Repair(lowest, broken)
		elseif M.db.flightStops ~= false then
			Det.Flights()
		end
	end
end

function M:HasDestination()
	return destination ~= nil, destination and destination.label
end

-- (the seamless map, MelloUI_Map) the route followed now and its destination, to read only: a new route table each
-- plan, so a reader knows a new route by the table; nil, nil while there is none
function M:CurrentRoute()
	return route, destination
end

function M:Clear()
	StandIn.Drop()
	destination = nil
	route = nil
	M.TripCleared()   -- (1.2.0: a quest trip ends with its route)
	Redraw()
end

local function CheckArrival()
	if destination and destination.fromQuest then
		M.QuestSpotArrive(destination)   -- (0.21.3: a quest's one spot; its area's: Beacon.InArea)
		return
	end
	if not (destination and route) then
		return
	end
	local cont, x, y = PlayerYards()
	if not cont then
		return
	end
	-- (2.1.0; the user, 2026-11-03: "the world marker sometimes does not appear when quickly skipping trough the stepps
	-- in a leveling guide, the small spark animation appears, and then disappears") a place set while the player
	-- already stands within Arrived Within of it -- a guide's next step at the same quest giver -- is shown, not
	-- arrived at the moment it is set: it arrives once the player has been farther off (destination.away)
	local near = cont == destination.cont and Dist(x, y, destination.x, destination.y) <= (tonumber(M.db.arrive) or 25)
	if not near then
		destination.away = true
	end
	if near and destination.away then
		-- (1.2.0) a quest trip's stop that holds: kept until its quests are taken (Dungeon Info moves the trip on)
		if M.trip and M.TripArrived() then
			return
		end
		-- with Travel Time, how long the way took: "Arrived: Stormwind (2:48)"
		local took = Travel.Took(destination)
		local label = destination.label or M.Tr("destination")
		local notice = took and M.Tr("Arrived: %s (%s)"):format(label, took) or M.Tr("Arrived: %s"):format(label)
		M:Notify(notice, "arrive")
		if destination.fromWaypoint and C_Map.ClearUserWaypoint then
			pcall(C_Map.ClearUserWaypoint)
		end
		-- (0.21.3, Arrival Light) the place put out as the way ends (M.ArriveLight:
		-- with the marker, below)
		M.ArriveLight()
		M:Clear()
	end
end
M.Chase.Arrive = CheckArrival

--------------------------------------------------------------------------------
-- Recording
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- (2.1.128, Pathfinding 2.0 Beta) Cliff drops. A learned way goes both ways, so one that was a jump off a cliff sent
-- the next route up it. The recorder's beat (Record, twice a second) counts the beats the player is falling
-- (IsFalling; a hop of a jump is one at most): FALL of them in a row, out of the water, and the next crumb's link is
-- a drop -- the way from it back up taken out (Crumb). The game gives no height, so a fall is all that tells. The
-- drops are kept (M.db.drops: "cont|from|to", the newest MAX) and laid again on every build, where the saved ways
-- come back both ways (M.Drops.Apply: a way back that costs the same as the way down is that copy).
--------------------------------------------------------------------------------
M.Drops = { FALL = 2, MAX = 1000, beats = 0, pending = false }

function M.Drops.Sample()
	local D = M.Drops
	local okF, falling = pcall(_G.IsFalling)
	local okS, swimming = pcall(_G.IsSwimming)
	if okF and Plain(falling) and not (okS and Plain(swimming)) then
		D.beats = D.beats + 1
		if D.beats >= D.FALL and M.db and M.db.pathfinding2 then
			D.pending = true
		end
	else
		D.beats = 0
	end
end

-- a fall seen since the last crumb, for the next one: kept for each crumb until the player lands
function M.Drops.Take()
	local D = M.Drops
	local was = D.pending or nil
	if D.beats == 0 then
		D.pending = false
	end
	return was
end

-- the way from `node` (below) back to `top` taken out, and the drop kept
function M.Drops.Cut(cont, node, key, top, topKey)
	if Links.IsRoad(node) and Links.IsRoad(top) then
		RoadEdit(node, topKey)
	end
	Links.Set(node, topKey, nil)
	Edited(cont)
	local db = M.db
	if not db then
		return
	end
	local list = type(db.drops) == "table" and db.drops or {}
	db.drops = list
	list[#list + 1] = cont .. "|" .. topKey .. "|" .. key
	while #list > M.Drops.MAX do
		table.remove(list, 1)
	end
end

function M.Drops.Apply()
	local list = M.db and M.db.drops
	if type(list) ~= "table" then
		return
	end
	for _, rec in ipairs(list) do
		local c, from, to = tostring(rec):match("^(%d+)|([^|]+)|([^|]+)$")
		local g = c and live.graphs[tonumber(c)]
		local a, b = g and g[from], g and g[to]
		if a and b then
			local down, up = Links.Get(a, to), Links.Get(b, from)
			if up ~= nil and down ~= nil and math.abs(up - down) < 0.01 then
				if Links.IsRoad(a) and Links.IsRoad(b) then
					RoadEdit(b, from)
				end
				Links.Set(b, from, nil)
			end
		end
	end
end

local last = nil         -- last breadcrumb { cont, key, x, y }
local taxiStart = nil    -- where the current flight began
local recorded = 0       -- breadcrumbs this session, for /route
local recordSkip = ""    -- why the last Record call recorded nothing, for /route

local Record
do
	-- A flight landed: one edge from take-off to landing
	-- (2.1.119) priced by the seconds it was flown (`secs`) when known: the straight line at FLIGHT undercut the
	-- game's winding flight, so a flight once flown won over the flight master's own, and over riding
	local function Landing(cont, ax, ay, bx, by, secs)
		local akey, a = AddNode(cont, ax, ay, nil, nil, M.Ground.under[cont] and M.Ground.OnStreets(cont, ax, ay))
		local bkey, b = AddNode(cont, bx, by, nil, nil, M.Ground.under[cont] and M.Ground.OnStreets(cont, bx, by))
		if akey ~= bkey then
			local straight = Dist(ax, ay, bx, by) / FLIGHT
			local flown = type(secs) == "number" and secs > straight and secs or straight
			Link(cont, a, akey, b, bkey, flown + 20)
		end
	end

	-- A breadcrumb: its node, linked to the last one (`lastKey`, `d` yards
	-- back) when that is near; (route-ground) on an underground capital's
	-- streets (`under`) a node of theirs
	-- (2.1.128, Pathfinding 2.0 Beta) `drop`: the player fell from the last crumb to this one (M.Drops): the way
	-- learned goes down only, never back up the cliff
	local function Crumb(cont, x, y, lastKey, d, under, drop)
		if M.Ground.Dig(cont, x, y) then
			return
		end
		-- (2.1.128: a crumb left before the roads were in, or while the game named another map, is the streets' too)
		if M.Ground.under[cont] and not under and M.Ground.OnStreets(cont, x, y) then
			under = true
		end
		if lastKey and not (live.graphs[cont] and live.graphs[cont][lastKey]) and live.graphs[cont]
			and live.graphs[cont]["u" .. lastKey] then
			lastKey = "u" .. lastKey
		end
		if not drop and not under and M.Thin.Skip(cont, x, y, lastKey, d) then
			return   -- (2.1.119: the baked graph already goes this way)
		end
		local g = live.graphs[cont]
		local cell = under and "u" .. KeyOf(x, y) or KeyOf(x, y)
		local was = g and g[cell]
		local had = drop and was and lastKey and Links.Get(was, lastKey) ~= nil
		local key, node = AddNode(cont, x, y, nil, nil, under)
		if lastKey and key ~= lastKey and d <= LINK then
			local prev = live.graphs[cont][lastKey]
			if prev then
				Link(cont, node, key, prev, lastKey, d / WALK)
				if drop and not had then
					M.Drops.Cut(cont, node, key, prev, lastKey)
				end
			end
		end
	end

	Build.Name("landing", Landing)
	Build.Name("crumb", Crumb)

	-- The graph changes go through Build.Learn: made now, or once the graph
	-- is built; the recorder's own state (the last breadcrumb, the flight)
	-- is kept here as ever, and a cell's key needs no graph
	Record = function()
		if not (M.isEnabled and M.db.learn) then
			recordSkip = "learning is off"
			return
		end
		local okI, inInstance = pcall(IsInInstance)
		if not okI or inInstance then
			recordSkip = okI and "in an instance" or "the game did not say whether you are in an instance"
			last = nil
			return
		end
		local okT, onTaxi = pcall(UnitOnTaxi, "player")
		if okT and onTaxi then
			recordSkip = "on a taxi"
			if not taxiStart then
				local cont, x, y = PlayerYards()
				if cont then
					taxiStart = { cont, x, y, GetTime() }
				end
			end
			last = nil
			return
		end
		if taxiStart then
			local cont, x, y = PlayerYards()
			if cont and cont == taxiStart[1] then
				Build.Learn(Landing, cont, taxiStart[2], taxiStart[3], x, y, GetTime() - taxiStart[4])
			end
			taxiStart = nil
		end
		local cont, x, y, here = PlayerYards()
		if not cont then
			recordSkip = "no player position"
			last = nil
			return
		end
		if M.Ground.Dig(cont, x, y) then
			recordSkip = "two floors lie over each other here"
			last = nil
			return
		end
		recordSkip = ""
		-- (route-ground) where the companion keeps an underground capital's streets apart, a crumb on them is theirs
		local under = M.Ground.under[cont] and (Search.UnderMap(here) or M.Ground.OnStreets(cont, x, y)) or nil
		local key = under and "u" .. KeyOf(x, y) or KeyOf(x, y)
		M.Drops.Sample()
		if last and last.cont == cont then
			local d = Dist(x, y, last.x, last.y)
			if d < CELL * 0.7 then
				return
			end
			recorded = recorded + 1
			Build.Learn(Crumb, cont, x, y, last.key, d, under, M.Drops.Take())
			last = { cont = cont, key = key, x = x, y = y }
		else
			Build.Learn(Crumb, cont, x, y, nil, nil, under)
			last = { cont = cont, key = key, x = x, y = y }
		end
	end
end

--------------------------------------------------------------------------------
-- World map drawing
--------------------------------------------------------------------------------

-- The trail: how the way is drawn, on the map and the minimap alike, in the
-- look the player picks (Trail Look, 0.19.5: the user's A, C and E of
-- BuildData/output/route_look_sketch, "to fit our style more"; before it,
-- pick A of route_marks_sketch, the red dots, 2026-09-30):
--   beads   (E, the default) Media/Textures/Route/trail_dot (Tools/
--           make_route_beam.py), a white disc with a darker rim, tinted with
--           Route's red (MelloUI.Meaning.routeTrail, the World Marker beam's
--           red, a meaning colour read when drawing), each in a ring of the
--           palette's gold (selectedTrim)
--   line    (A) one pale gold line (the palette's text) in a dark casing
--           (innerPanel), round at its bends; a guessed stretch, a flight's
--           and a boat's dashed
--   dashes  (C) short pale gold dashes in the same casing
-- A guessed stretch (a straight line where no road is known) is paler and
-- sparser; a flight's and a boat's marks are smaller and sparser.
local STYLE = {
	road = { size = 1.0, gap = 1.6, alpha = 1 },
	guess = { size = 1.0, gap = 2.2, alpha = 0.55 },
	flight = { size = 0.9, gap = 3.0, alpha = 0.8 },
	boat = { size = 0.7, gap = 3.0, alpha = 0.6 },
}
local MAX_DOTS = 700

-- the trail's looks and their measures (fields of M: this file's main chunk
-- is near Lua's limit of locals)
M.TRAIL = { beads = true, line = true, dashes = true,
	RING = 0.74,               -- a bead's red disc, of its gold ring's size (the sketch's 1.4 px ring at 10.5)
	CORE = 0.27, CASE = 0.57,  -- the line's gold core and dark casing, of the dot size (2.8 and 6 px at 10.5)
	DASH = 0.86, GAP = 0.57,   -- a dash and the space after it, of the dot size (9 and 6 px at 10.5)
	ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
}
-- (0.21.3) the route drawing in: its fields and functions with the marker's
-- (M.DrawIn.Start, below the Arriving section)
M.DrawIn = { on = false, popMini = false }
-- the trail's look now: the setting's, beads for anything else
function M.TrailLook()
	local look = M.db and M.db.trailLook
	return (look ~= nil and M.TRAIL[look] == true) and look or "beads"
end

-- (2.1.123) every trail painter made (NewPainter), weakly: a new trail colour paints them all again at once
M.painters = setmetatable({}, { __mode = "k" })

-- (2.1.123; the user: "redraw the line when it changes so that it updates right away (it only updated after picking a
-- new route)") a new trail colour: every painter's pieces forget the colour they wear, so the redraw that follows the
-- setting paints each one again, the open maps and the minimap at once
function M.TrailRepaint()
	for painter in pairs(M.painters) do
		painter:Forget()
	end
	-- (the seamless map, MelloUI_Map, draws the trail again on a new route, goal or trip only: this beat too)
	M.paintBeat = (M.paintBeat or 0) + 1
end

-- (2.1.123) the trail's own colour: r, g, b with Own Trail Colour on, nil for the look's own red and gold
function M.TrailTint()
	if not (M.db and M.db.trailOwnColour and MelloUI.Widgets and MelloUI.Widgets.ColourValue) then
		return nil
	end
	return MelloUI.Widgets.ColourValue(M.db.trailColour)
end

-- A pool of small textures and lines on one frame, laid out along route
-- segments with an even spacing that carries over from one segment to the
-- next. A pooled region is painted by its palette key only when the key or
-- the alpha changes (the minimap redraws twenty times a second); a new
-- palette repaints them through the kit's list (W.Paint). A piece is placed,
-- sized and shown again only when its place, size or alpha changed (0.19.5:
-- standing still, a tick of the minimap writes nothing; the beads' gold
-- rings had doubled the writes a tick).
local function NewPainter(frame)
	-- (the dot's path here: the file's main chunk is at Lua 5.1's 200 locals)
	local TRAIL_DOT = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Route\\trail_dot"   -- look-ok: the trail's dots in Route's red, a meaning colour (the user's pick 2026-10-06 keeps them, ringed in the palette's gold)
	-- (0.21.3) the light at a trail's head while it draws in (M.DrawIn)
	local HEAD_GLOW = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Route\\beam_halo"   -- look-ok: a moment's light at the trail's head, the painted look's beam art
	local T = M.TRAIL
	local painter = { frame = frame, dots = {}, rims = {}, used = 0, cases = {}, cores = {}, lused = 0,
		jcases = {}, jcores = {}, jused = 0, carry = 0, dashOn = true, look = "beads" }
	local function Paint(region, key, alpha, how)
		local W = MelloUI.Widgets
		if (region.mpKey ~= key or region.mpAlpha ~= alpha) and W and W.Paint then
			region.mpKey, region.mpAlpha = key, alpha
			W.Paint(region, key, how, alpha)
		end
	end
	-- (2.1.123) the line's core and bends: the palette's gold, or the trail's own colour (M.TrailTint), set here and
	-- taken off the palette's list so a new palette does not paint it gold again
	local function Core(region, alpha, how)
		local r, g, b = M.TrailTint()
		if not r then
			Paint(region, "selectedTrim", alpha, how)
			return
		end
		local key = ("own%.3f,%.3f,%.3f"):format(r, g, b)
		if region.mpKey ~= key or region.mpAlpha ~= alpha then
			region.mpKey, region.mpAlpha = key, alpha
			local Kit = MelloUI.Kit
			if Kit and Kit.Unpaint then
				Kit:Unpaint(region, how)
			end
			if how == "fill" then
				region:SetColorTexture(r, g, b, alpha)
			else
				region:SetVertexColor(r, g, b, alpha)
			end
		end
	end
	local function Finite(a, b, c)
		return a > -math.huge and a < math.huge and b > -math.huge and b < math.huge
			and (c == nil or (c > -math.huge and c < math.huge))
	end
	-- (2.1.123) the colours worn forgotten (M.TrailRepaint): the next pass paints every piece again
	function painter:Forget()
		for _, list in ipairs({ self.dots, self.rims, self.cases, self.cores, self.jcases, self.jcores }) do
			for _, region in pairs(list) do
				region.mpKey, region.mpAlpha, region.tint = nil, nil, nil
				if region.kind then
					region.kind, region.atSize = nil, nil
				end
			end
		end
	end
	function painter:Begin()
		self.used, self.lused, self.jused = 0, 0, 0
		self.carry, self.dashOn, self.lastX = 0, true, nil
		self.look = M.TrailLook()
	end
	-- a bead: Route's red dot in its gold ring. A `lined` style (the flight
	-- map's bead, M.flight.BEAD) wears the line's colours with the line looks:
	-- its ring in style.ring at style.ringAlpha (the line's casing), its dot by
	-- the goal flag's rule (M.GoalFlag: Route's red with the beads, the
	-- palette's text with the line and the dashes; that dot keeps M.GoalFlag's
	-- own cache, never the trail's red one below)
	function painter:Dot(x, y, size, style, anchor)
		if self.used >= MAX_DOTS then
			return
		end
		if not (x > -math.huge and x < math.huge and y > -math.huge and y < math.huge and size > 0 and size < math.huge) then
			return   -- (a NaN or endless place or size: nothing to draw)
		end
		self.used = self.used + 1
		local dot, rim = self.dots[self.used], self.rims[self.used]
		if not dot then
			rim = self.frame:CreateTexture(nil, "OVERLAY", nil, 1)
			rim:SetTexture(T.ROUND)
			dot = self.frame:CreateTexture(nil, "OVERLAY", nil, 2)
			dot:SetTexture(TRAIL_DOT)
			rim:SetPoint("CENTER", dot, "CENTER")   -- (the ring round its dot: placed with it, once)
			self.dots[self.used], self.rims[self.used] = dot, rim
		end
		-- (0.25.0, the user's pick: MelloUI's icon set) a trail's bead is one picture, the set's red bead in its gold
		-- ring (Route's red dot, tinted, in a gold disc until then); a `lined` one keeps its dot and ring
		-- (2.1.123) with the trail's own colour (M.TrailTint) a trail's bead is a disc in that colour in its gold ring
		local tr, tg, tb
		if not style.lined then
			tr, tg, tb = M.TrailTint()
		end
		local kind = style.lined and "lined" or (tr and "tinted") or "bead"
		local bead = kind == "bead"
		if dot.kind ~= kind then
			dot.kind, dot.atSize, dot.tint = kind, nil, nil
			if bead then
				MelloUI.Icons.Set(dot, T.BEAD, size)   -- (the copy for its size: MelloUI.Icons)
				dot:SetVertexColor(1, 1, 1)
			elseif kind == "tinted" then
				dot:SetTexture(T.ROUND)
				dot:SetTexCoord(0, 1, 0, 1)
			else
				dot:SetTexture(TRAIL_DOT)
				dot:SetTexCoord(0, 1, 0, 1)
				dot.look = nil
			end
		end
		if kind == "tinted" then
			local tint = ("%.3f,%.3f,%.3f"):format(tr, tg, tb)
			if dot.tint ~= tint then
				dot.tint = tint
				dot:SetVertexColor(tr, tg, tb, 1)
			end
			if rim.mpAlpha ~= style.alpha or rim.mpKey ~= "selectedTrim" then
				Paint(rim, "selectedTrim", style.alpha, "vertex")
			end
		end
		if style.lined then
			local ringKey, ringAlpha = "selectedTrim", style.alpha
			M.GoalTint(dot)
			if self.look ~= "beads" then
				ringKey, ringAlpha = style.ring, style.ringAlpha * style.alpha
			end
			if rim.mpAlpha ~= ringAlpha or rim.mpKey ~= ringKey then
				Paint(rim, ringKey, ringAlpha, "vertex")
			end
		end
		if dot.atAlpha ~= style.alpha then
			dot.atAlpha = style.alpha
			dot:SetAlpha(style.alpha)
		end
		if dot.atSize ~= size then
			dot.atSize = size
			local d = bead and size or size * T.RING
			dot:SetSize(d, d)
			if bead then
				MelloUI.Icons.Fit(dot, d)
			end
			rim:SetSize(size, size)
		end
		if dot.atX ~= x or dot.atY ~= y or dot.atAnchor ~= anchor then
			dot.atX, dot.atY, dot.atAnchor = x, y, anchor
			dot:ClearAllPoints()
			dot:SetPoint("CENTER", self.frame, anchor, x, y)
		end
		if not dot.on or rim.bead ~= bead then
			dot.on, rim.bead = true, bead
			dot:Show()
			if bead then
				rim:Hide()
			else
				rim:Show()
			end
		end
	end
	-- a stroke of the line: its dark casing under, its gold core over (every
	-- casing under every core: the sublevels, so the bends join)
	function painter:Stroke(ax, ay, bx, by, size, alpha, anchor)
		if self.lused >= MAX_DOTS then
			return
		end
		self.lused = self.lused + 1
		local case, core = self.cases[self.lused], self.cores[self.lused]
		if not case then
			case = self.frame:CreateLine(nil, "OVERLAY", nil, 1)
			core = self.frame:CreateLine(nil, "OVERLAY", nil, 3)
			self.cases[self.lused], self.cores[self.lused] = case, core
		end
		Paint(case, "innerPanel", 0.92 * alpha, "fill")
		Core(core, alpha, "fill")   -- (0.25.0: the gold line; the palette's text until then; 2.1.123: or your own)
		if case.atSize ~= size then
			case.atSize = size
			case:SetThickness(size * T.CASE)
			core:SetThickness(size * T.CORE)
		end
		if case.atAX ~= ax or case.atAY ~= ay or case.atBX ~= bx or case.atBY ~= by or case.atAnchor ~= anchor then
			case.atAX, case.atAY, case.atBX, case.atBY, case.atAnchor = ax, ay, bx, by, anchor
			case:SetStartPoint(anchor, self.frame, ax, ay)
			case:SetEndPoint(anchor, self.frame, bx, by)
			core:SetStartPoint(anchor, self.frame, ax, ay)
			core:SetEndPoint(anchor, self.frame, bx, by)
		end
		if not case.on then
			case.on = true
			case:Show()
			core:Show()
		end
	end
	-- the line's round bend: a disc of the casing and one of the core
	function painter:Joint(x, y, size, alpha, anchor)
		if self.jused >= MAX_DOTS then
			return
		end
		self.jused = self.jused + 1
		local case, core = self.jcases[self.jused], self.jcores[self.jused]
		if not case then
			case = self.frame:CreateTexture(nil, "OVERLAY", nil, 1)
			case:SetTexture(T.ROUND)
			core = self.frame:CreateTexture(nil, "OVERLAY", nil, 3)
			core:SetTexture(T.ROUND)
			self.jcases[self.jused], self.jcores[self.jused] = case, core
		end
		Paint(case, "innerPanel", 0.92 * alpha, "vertex")
		Core(core, alpha, "vertex")
		if case.atX ~= x or case.atY ~= y or case.atSize ~= size or case.atAnchor ~= anchor then
			case.atX, case.atY, case.atSize, case.atAnchor = x, y, size, anchor
			case:SetSize(size * T.CASE, size * T.CASE)
			core:SetSize(size * T.CORE, size * T.CORE)
			case:ClearAllPoints()
			case:SetPoint("CENTER", self.frame, anchor, x, y)
			core:ClearAllPoints()
			core:SetPoint("CENTER", self.frame, anchor, x, y)
		end
		if not case.on then
			case.on = true
			case:Show()
			core:Show()
		end
	end
	-- (2.1.119; the user: "while zoomed in the lines between dots disappear and only dots show") the part of a
	-- segment inside the painter's clip box (self.clip = { x0, y0, x1, y1 } in the segment's units, set by the caller
	-- for its view; nil: the whole segment), as distances t0 .. t1 along it; nil: none of it inside. Zoomed in, a
	-- segment's far end lies thousands of pixels out of the view, and the map's window clips its children: a Line
	-- drawn whole to such an end is not drawn at all there (the Gilded Line's and the Waymarks' strokes went, their
	-- round joints stayed), and the beads and dashes out of the view used up MAX_DOTS
	local function ClipSpan(c, ax, ay, dx, dy, len)
		if not c then
			return 0, len
		end
		local u0, u1 = 0, 1
		local function Edge(p, q)
			if p == 0 then
				return q >= 0
			end
			local r = q / p
			if p < 0 then
				if r > u1 then
					return false
				end
				if r > u0 then
					u0 = r
				end
			else
				if r < u0 then
					return false
				end
				if r < u1 then
					u1 = r
				end
			end
			return true
		end
		if Edge(-dx, ax - c[1]) and Edge(dx, c[3] - ax) and Edge(-dy, ay - c[2]) and Edge(dy, c[4] - ay) then
			return u0 * len, u1 * len
		end
		return nil
	end
	-- the dashes' state (drawing, the length left of the piece now) moved on from t to `target` along a segment
	local function DashAhead(t, drawing, left, target, on, off)
		local need = target - t
		if need < left then
			return target, drawing, left - need
		end
		need = need - left
		drawing = not drawing
		left = drawing and on or off
		need = need - math.floor(need / (on + off)) * (on + off)   -- (whole dash-and-space rounds skipped at once)
		while need >= left do
			need = need - left
			drawing = not drawing
			left = drawing and on or off
		end
		return target, drawing, left - need
	end
	-- a segment in dashes: the dash and the space carry over to the next (only the part in the clip box drawn, the
	-- rest walked over at once: the dashes in the view stand where they stood drawn whole)
	function painter:Dashes(ax, ay, bx, by, style, size, len, anchor)
		local on, off = size * T.DASH, size * T.GAP * style.gap / STYLE.road.gap
		if not (Finite(on, off) and on > 0 and off > 0) then
			return
		end
		local ux, uy = (bx - ax) / len, (by - ay) / len
		local drawing, left = self.dashOn, self.carry
		if not (left > 0 and left < math.huge) then
			drawing, left = true, on
		end
		local t0, t1 = ClipSpan(self.clip, ax, ay, bx - ax, by - ay, len)
		if not t0 then
			local _
			_, self.dashOn, self.carry = DashAhead(0, drawing, left, len, on, off)
			return
		end
		local t = 0
		if t0 > 0 then
			t, drawing, left = DashAhead(0, drawing, left, t0, on, off)
		end
		while t < t1 do
			if self.lused >= MAX_DOTS then
				self.carry = 0
				return
			end
			local d = math.min(left, t1 - t)
			if drawing then
				self:Stroke(ax + ux * t, ay + uy * t, ax + ux * (t + d), ay + uy * (t + d), size, style.alpha, anchor)
			end
			t, left = t + d, left - d
			if left <= 1e-6 then
				drawing = not drawing
				left = drawing and on or off
			end
		end
		if t < len then
			local _
			_, drawing, left = DashAhead(t, drawing, left, len, on, off)
		end
		self.dashOn, self.carry = drawing, left
	end
	-- One route segment; `unit` is the dot size for width 3 in frame units.
	function painter:Segment(ax, ay, bx, by, style, unit, anchor)
		self.endX, self.endY, self.endAnchor = bx, by, anchor   -- (where the trail ends: the drawing-in's light)
		local dx, dy = bx - ax, by - ay
		local len = math.sqrt(dx * dx + dy * dy)
		-- finite, positive numbers only (NaN fails every test below): a step of
		-- 0 or a map zoomed very far in never ended this loop -- the game froze
		-- opening the map (a player in gamepad mode, 2026-09-26)
		if not (len > 0 and len < math.huge and ax > -math.huge and ax < math.huge and ay > -math.huge and ay < math.huge) then
			return
		end
		local size = unit * style.size
		local step = size * style.gap
		if not (size > 0 and size < math.huge and step > 0 and step < math.huge) then
			return
		end
		local look = self.look
		if look == "line" and style == STYLE.road then
			-- (2.1.119) the part in the clip box; a joint only on a bend in it (a cut end lies in the box's margin)
			local t0, t1 = ClipSpan(self.clip, ax, ay, dx, dy, len)
			self.dashOn, self.carry = true, 0
			if not t0 then
				return
			end
			local sx, sy, ex, ey = ax + dx * t0 / len, ay + dy * t0 / len, ax + dx * t1 / len, ay + dy * t1 / len
			self:Joint(sx, sy, size, style.alpha, anchor)
			self:Stroke(sx, sy, ex, ey, size, style.alpha, anchor)
			self.lastX, self.lastY, self.lastSize, self.lastAnchor = ex, ey, size, anchor
			return
		elseif look ~= "beads" then
			if self.lastX then
				-- (a solid run ends: its last bend rounded)
				self:Joint(self.lastX, self.lastY, self.lastSize, STYLE.road.alpha, self.lastAnchor)
				self.lastX = nil
			end
			self:Dashes(ax, ay, bx, by, style, size, len, anchor)
			return
		end
		local ux, uy = dx / len, dy / len
		local at = self.carry
		if not (at >= 0 and at < math.huge) then
			at = 0
		end
		-- (2.1.119) only the beads in the clip box, at the places they had drawn whole; the next segment's spacing
		-- carried on from the segment's end as before
		local t0, t1 = ClipSpan(self.clip, ax, ay, dx, dy, len)
		if not t0 then
			t0, t1 = len, -1
		end
		if t0 > at then
			at = at + math.ceil((t0 - at) / step) * step
		end
		local pop = self.popY0   -- (0.21.3: the route drawing in, M.DrawIn: each bead pops in as the way reaches it)
		while at <= t1 do
			if self.used >= MAX_DOTS then
				-- (every dot drawn: nothing more to walk this pass)
				self.carry = 0
				return
			end
			self:Dot(ax + ux * at, ay + uy * at, pop and size * M.DrawIn.Pop(pop + self.popYLen * at / len) or size, style,
				anchor)
			at = at + step
		end
		if at <= len then
			at = at + (math.floor((len - at) / step) + 1) * step
		end
		self.carry = at - len
	end
	-- (2.1.119) the clip box for the segments that follow (one table kept: the map redraws on every move); nil: none
	function painter:ClipTo(x0, y0, x1, y1)
		if not x0 then
			self.clip = nil
			return
		end
		local c = self.clipBox or {}
		self.clipBox, self.clip = c, c
		c[1], c[2], c[3], c[4] = x0, y0, x1, y1
	end
	function painter:End()
		if self.lastX then
			self:Joint(self.lastX, self.lastY, self.lastSize, STYLE.road.alpha, self.lastAnchor)
			self.lastX = nil
		end
		for i = self.used + 1, #self.dots do
			local dot = self.dots[i]
			if dot.on then
				dot.on = false
				dot:Hide()
				self.rims[i]:Hide()
			end
		end
		for i = self.lused + 1, #self.cases do
			local case = self.cases[i]
			if case.on then
				case.on = false
				case:Hide()
				self.cores[i]:Hide()
			end
		end
		for i = self.jused + 1, #self.jcases do
			local case = self.jcases[i]
			if case.on then
				case.on = false
				case:Hide()
				self.jcores[i]:Hide()
			end
		end
		-- (2.1.119; a player's report) the head's light out with the rest: a pass that still draws in lights it again
		-- after this (M.DrawIn.HeadOn); one that stops early -- the route gone while it drew in (a quest abandoned) --
		-- left it on the map, where it stayed until a later route drew in
		if self.headOn then
			self:Head(nil)
		end
	end
	-- (0.21.3) the small light at the head of a trail drawing in (the line and
	-- the dashes), at its end this pass; nil x: gone
	function painter:Head(x, y, size, anchor)
		local h = self.head
		self.headOn = x ~= nil
		if not x then
			if h then
				h:Hide()
			end
			return
		end
		if not h then
			h = self.frame:CreateTexture(nil, "OVERLAY", nil, 5)
			h:SetTexture(HEAD_GLOW)
			h:SetBlendMode("ADD")
			if MelloUI.Widgets then
				MelloUI.Widgets.Paint(h, "selectedTrim", "vertex", 1)
			end
			self.head = h
		end
		h:SetSize(size, size)
		h:ClearAllPoints()
		h:SetPoint("CENTER", self.frame, anchor, x, y)
		h:Show()
	end
	function painter:Clear()
		self.used, self.lused, self.jused, self.lastX = 0, 0, 0, nil
		self:End()
	end
	M.painters[painter] = true
	return painter
end

-- The goal's mark (0.19.5, with the trail's looks; the user's pick of
-- route_look_sketch): the flag (the widget glyph) on the palette's dark disc
-- in its gold ring, the objective marks' family; the flag in Route's red
-- with the beads, in the palette's text colour with the line and the dashes.
-- On the world map it lies over the game's own red waypoint pin, a little
-- larger (a cover: the game's pin under it still takes its clicks, this mark
-- takes no mouse); on the minimap at its place, or on the edge toward it
-- with a gold chevron when it lies beyond. Made the first time a goal is
-- drawn on that map, never at login.
--   M.GoalMark(parent) -> the mark (a frame, hidden)
--   M.MarkPlace(mark, size, anchorFrame, anchor, x, y)   sized, placed (both
--                                         written only on a change), shown:
--                                         the objective marks' on the
--                                         minimap too, with their own glyph
--   M.GoalLay(mark, ...)                  M.MarkPlace, the flag coloured for
--                                         the trail's look now (M.GoalFlag)
-- (0.25.0, MelloUI's icon set) the minimap goal's edge chevron: the set's gold arrow, its own colour (the white
-- chevron tinted in the palette's gold until then); the trail's bead
M.TRAIL.ICONS = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\"   -- (MelloUI's icon set: W.IconPath's folder)
M.TRAIL.CHEVRON = M.TRAIL.ICONS .. "edge_arrow"
M.TRAIL.BEAD = M.TRAIL.ICONS .. "route_bead"
-- an icon of the set as inline text markup, size x size (W.IconMarkup's, without needing the widget set)
function M.IconMark(name, size)
	return MelloUI.Icons.Markup(name, size)   -- (the copy for its size: MelloUI.Icons)
end
M.TRAIL.GOAL_MAP = 26     -- the mark on the world map, screen px (the game's pin is 30, its diamond about 22)
M.TRAIL.GOAL_MINI = 16    -- on the minimap
M.GOAL_LEVEL = 2900       -- the world map mark's level when the map cannot say its waypoint pin's (its pins: 2000 up)
-- (0.25.0, the user's pick: "as today", in MelloUI's icon set) the mark is one picture, M.GoalFlag's (the flag
-- glyph on a dark disc in a gold ring until then)
function M.GoalMark(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:EnableMouse(false)
	f.flag = f:CreateTexture(nil, "ARTWORK", nil, 3)
	f.flag:SetAllPoints()
	f:Hide()
	return f
end
-- the goal's picture for the trail's look now: the red flag with the beads, the cream one with the line and the
-- dashes; written only on a change (the maps' marks and the World Marker alike). `size`: its width in its units, told
-- (2026-10-21: the World Marker's regions are never measured, their sizes secret on this client)
function M.GoalFlag(tex, size)
	local name = M.TrailLook() == "beads" and "goal_red" or "goal_cream"
	if tex.goalPic == name then
		return
	end
	tex.goalPic = name
	if MelloUI.Kit and MelloUI.Kit.Unpaint then
		MelloUI.Kit:Unpaint(tex, "vertex")
	end
	MelloUI.Icons.Set(tex, name, size)   -- (the copy for its size: MelloUI.Icons, fitted again as it grows or shrinks)
	tex:SetVertexColor(1, 1, 1, 1)
end
-- a `lined` bead's dot (the flight map's) by the goal's colour rule: Route's red with the beads (a meaning colour,
-- out of the palette's list), the palette's text with the line and the dashes; written only on a change
function M.GoalTint(flag)
	local look = M.TrailLook()
	local c = MelloUI.Meaning.routeTrail
	if flag.look == look and (look ~= "beads" or flag.red == c) then
		return
	end
	flag.look = look
	if look == "beads" then
		flag.red = c
		if MelloUI.Kit and MelloUI.Kit.Unpaint then
			MelloUI.Kit:Unpaint(flag, "vertex")
		end
		flag:SetVertexColor(c[1], c[2], c[3], 1)
	elseif MelloUI.Widgets then
		flag.red = nil
		MelloUI.Widgets.Paint(flag, "text", "vertex", 1)
	end
end
function M.MarkPlace(f, size, anchorFrame, anchor, x, y)
	if f.size ~= size then
		f.size = size
		f:SetSize(size, size)
	end
	-- (moved half a pixel or more, or onto another frame: the minimap's
	-- marks follow the player a tick at a time, mostly by less)
	local ax, ay = f.atX, f.atY
	if f.atFrame ~= anchorFrame or not ax or (x - ax) * (x - ax) + (y - ay) * (y - ay) >= 0.25 then
		f.atX, f.atY, f.atFrame = x, y, anchorFrame
		f:ClearAllPoints()
		f:SetPoint("CENTER", anchorFrame, anchor, x, y)
	end
	if not f:IsShown() then
		f:Show()
	end
end
function M.GoalLay(f, size, anchorFrame, anchor, x, y)
	M.MarkPlace(f, size, anchorFrame, anchor, x, y)
	M.GoalFlag(f.flag, size)
	-- (0.25.0) the disc's gold glow under it on the maps (MelloUI.Shade:Lift; the World Marker's gem has its own
	-- light), laid again only when the picture or the size changed
	local pic = f.flag.goalPic
	if f.liftPic ~= pic or f.liftSize ~= size then
		f.liftPic, f.liftSize = pic, size
		MelloUI.Icons.Fit(f.flag, size)
		MelloUI.Shade:Lift(f.flag, pic, size)
	end
end
local Provider = nil
local mapPainter = nil
local mapFrame = nil

-- The route layer sits just above the map's own art layers (the tiles come
-- from a pool and land on frame levels that differ from zone to zone) and
-- below the lowest pin, so the dots show through and the pins stay clickable.
-- Pins that are part of the map art rather than markers on it: the explored
-- areas (drawn as a pin above the greyed base tiles), zone highlights, debug.
-- The fog of war is art too (user, 2026-09-23: the route showed only where
-- the map was explored): taken for a pin, it set the route's ceiling and the
-- route was drawn under the fog. Any layer named for fog or exploration
-- counts, whatever this client calls it.
local ART_PINS = {
	PIN_FRAME_LEVEL_MAP_EXPLORATION = true, PIN_FRAME_LEVEL_MAP_HIGHLIGHT = true,
	PIN_FRAME_LEVEL_DEBUG = true, PIN_FRAME_LEVEL_MAP_LINK = true,
	PIN_FRAME_LEVEL_FOG_OF_WAR = true,
}
local function IsArtLayer(kind)
	if ART_PINS[kind] then
		return true
	end
	return type(kind) == "string" and (kind:find("FOG", 1, true) or kind:find("EXPLOR", 1, true)) and true or false
end

-- What sits on the world map's canvas, by frame level (for /route layers)
local function CanvasLayers(canvas)
	local out = {}
	for _, child in ipairs({ canvas:GetChildren() }) do
		local kind = "tiles"
		if child.GetFrameLevelType then
			local ok, k = pcall(child.GetFrameLevelType, child)
			kind = ok and tostring(k) or "pin"
		elseif child.pinTemplate then
			kind = "pin"
		end
		out[#out + 1] = { child:GetFrameLevel(), kind, child == mapFrame }
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end

-- (0.19.5: the one rule for MelloUI's drawings on the map's canvas -- Route's
-- trail and the Quest List's objective areas: M.LayerAboveArt(frame,
-- canvas); the layers it has placed are passed by, so two never climb over
-- each other)
M.artLayers = setmetatable({}, { __mode = "k" })
function M.LayerAboveArt(frame, canvas)
	M.artLayers[frame] = true
	local tiles, pins = canvas:GetFrameLevel(), nil
	for _, child in ipairs({ canvas:GetChildren() }) do
		if not M.artLayers[child] then
			local lv = child:GetFrameLevel()
			local kind = nil
			if child.GetFrameLevelType then
				local ok, k = pcall(child.GetFrameLevelType, child)
				kind = ok and k or "pin"
			elseif child.pinTemplate then
				kind = "pin"
			end
			if kind and not IsArtLayer(kind) then
				if not pins or lv < pins then
					pins = lv
				end
			elseif lv > tiles then
				tiles = lv
			end
		end
	end
	local level = tiles + 1
	if pins and pins > level then
		level = math.min(level + 5, pins - 1)
	end
	if frame:GetFrameLevel() ~= level then
		frame:SetFrameLevel(level)
	end
end

-- The part of the route still ahead: the segments from the player's place
-- on the path (route.progress / atX / atY, set by FollowRoute) onward, the
-- first one starting at that place. A route is kept while it is followed
-- (user, 2026-09-22), so the part behind the player is not drawn.
-- (2.1.119) one list and one head point, filled again each time (a new list of the whole way and a new point were
-- made at each of the minimap's 20 ticks a second): read at once by its callers, kept by none
local aheadList, aheadHead = {}, {}
local function RouteAhead()
	local points = route.points
	local from = route.progress or 1
	if from < 1 or from >= #points then
		return points, 2
	end
	local list = aheadList
	if route.atX then
		local p = points[from]
		aheadHead[1], aheadHead[2], aheadHead[3], aheadHead[4] = p[1], route.atX, route.atY, p[4]
		list[1] = aheadHead
	else
		list[1] = points[from]
	end
	local n = 1
	for i = from + 1, #points do
		n = n + 1
		list[n] = points[i]
	end
	for i = #list, n + 1, -1 do
		list[i] = nil
	end
	return list, 2
end

-- (2.1.119) the part of the game's map canvas its window shows (the canvas's part under its scroll frame), in
-- `frame`'s units from the canvas's top left (y down: negative): x0, y0, x1, y1; nil when it does not read
function M.WorldMapView(frame)
	local sc = WorldMapFrame and WorldMapFrame.ScrollContainer
	if not (sc and frame) then
		return nil
	end
	local cs, ss = Plain(frame:GetEffectiveScale()), Plain(sc:GetEffectiveScale())
	local cl, ct = Plain(frame:GetLeft()), Plain(frame:GetTop())
	local sl, st, sr, sb = Plain(sc:GetLeft()), Plain(sc:GetTop()), Plain(sc:GetRight()), Plain(sc:GetBottom())
	if not (cs and ss and cl and ct and sl and st and sr and sb and cs > 0) then
		return nil
	end
	local x0, x1 = (sl * ss - cl * cs) / cs, (sr * ss - cl * cs) / cs
	local y0, y1 = (sb * ss - ct * cs) / cs, (st * ss - ct * cs) / cs
	if x1 > x0 and y1 > y0 and x0 > -math.huge and x1 < math.huge and y0 > -math.huge and y1 < math.huge then
		return x0, y0, x1, y1
	end
	return nil
end

local function DrawWorldMap()
	if not (Provider and WorldMapFrame and WorldMapFrame:IsShown()) then
		return
	end
	local map = WorldMapFrame
	if not mapFrame then
		local canvas = map:GetCanvas()
		mapFrame = CreateFrame("Frame", nil, canvas)
		mapFrame:SetAllPoints(canvas)
		mapFrame:SetFrameLevel(canvas:GetFrameLevel() + 5)
		mapPainter = NewPainter(mapFrame)
		Perf.SetScript(mapFrame, "OnSizeChanged", function() C_Timer.After(0, DrawWorldMap) end)
	end
	M.LayerAboveArt(mapFrame, map:GetCanvas())
	mapPainter:Begin()
	if M.goalMap then
		M.goalMap:Hide()
	end
	local mapID = Plain(map:GetMapID())
	if not mapID then
		mapPainter:End()
		return
	end
	-- finite sizes and scale only (NaN fails every test): an endless canvas
	-- scale made the dots' spacing 0 (the map froze in gamepad mode, 2026-09-26)
	local W, H = Plain(mapFrame:GetWidth()), Plain(mapFrame:GetHeight())
	if not (W and H and W >= 10 and H >= 10 and W < math.huge and H < math.huge) then
		mapPainter:End()
		return
	end
	local scale = map.GetCanvasScale and Plain(map:GetCanvasScale())
	if not (scale and scale > 0 and scale < math.huge) then
		scale = 1
	end
	-- (2.1.128) a trip's later legs and stops, or your saved stops, as on MelloUI's map (M.StopsDraw)
	M.wmStops = M.wmStops or { stops = {} }
	if M.isEnabled and M.db.worldMap then
		M.StopsDraw(M.wmStops, mapFrame, function(cont, x, y)
			local gx, gy = OnMap(mapID, cont, x, y)
			if gx then
				return gx * W, gy * H
			end
			return nil
		end, W, H, 1 / scale)
	else
		M.StopsDraw(M.wmStops, mapFrame, function() return nil end, W, H, 1 / scale)
	end
	if not (route and M.isEnabled and M.db.worldMap) then
		mapPainter:End()
		return
	end
	local unit = 3.5 * (tonumber(M.db.lineWidth) or 3) / scale
	-- (2.1.119) only what the map's window shows, and a fifth of it round it (painter:ClipTo; drawn again as it pans
	-- past half of that, Provider:OnCanvasPanChanged)
	local x0, y0, x1, y1 = M.WorldMapView(mapFrame)
	if x0 then
		local mx, my = (x1 - x0) * 0.2, (y1 - y0) * 0.2
		mapPainter:ClipTo(x0 - mx, y0 - my, x1 + mx, y1 + my)
		mapPainter.viewX, mapPainter.viewY = x0, y0
	else
		mapPainter:ClipTo(nil)
		mapPainter.viewX = nil
	end
	local points = RouteAhead()
	-- (0.21.3, drawing in: the way up to its budget, the last part cut; no
	-- call of it while nothing draws in)
	local DI = M.DrawIn
	local budget = DI.on and DI.Budget(points) or nil
	mapPainter.popY0 = nil
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local bx2, by2, f = b[2], b[3], 1
		if budget then
			bx2, by2, f = DI.Cut(a, b, budget)
			if not bx2 then
				break
			end
		end
		if a[1] == b[1] and b[4] ~= "boat" and b[4] ~= "port" then
			local ax, ay = OnMap(mapID, a[1], a[2], a[3])
			local bx, by = OnMap(mapID, b[1], bx2, by2)
			if ax and bx and not (ax < -0.2 and bx < -0.2) and not (ax > 1.2 and bx > 1.2)
				and not (ay < -0.2 and by < -0.2) and not (ay > 1.2 and by > 1.2) then
				if budget then
					DI.Lay(mapPainter, f)
				end
				mapPainter:Segment(ax * W, -ay * H, bx * W, -by * H, STYLE[b[4]] or STYLE.road, unit, "TOPLEFT")
			end
		end
		if budget then
			DI.Walked(a, b, f)
		end
	end
	mapPainter:End()
	if budget or mapPainter.headOn then
		DI.HeadOn(mapPainter, unit)
	end
	-- the goal's mark, over the game's waypoint pin, the same size on screen
	-- at every zoom. The map's pins stand at fixed levels of their own (its
	-- pin levels manager, from 2000 up: not the canvas's plus some), so the
	-- mark goes one above the waypoint pin's, asked of the map (read only);
	-- the canvas's plus 1000 lay under it (the user, 2026-10-06: the red
	-- diamond still showed)
	local d = destination
	local gx, gy
	if d then
		gx, gy = OnMap(mapID, d.cont, d.x, d.y)
	end
	if gx and gx >= 0 and gx <= 1 and gy >= 0 and gy <= 1 and not DI.on then
		local canvas = map:GetCanvas()
		if not M.goalMap then
			M.goalMap = M.GoalMark(canvas)
		end
		local want = M.GOAL_LEVEL
		local okM, mgr = pcall(map.GetPinFrameLevelsManager, map)
		if okM and mgr and mgr.GetValidFrameLevel then
			local okL, lv = pcall(mgr.GetValidFrameLevel, mgr, "PIN_FRAME_LEVEL_WAYPOINT_LOCATION")
			lv = okL and Plain(lv)
			if type(lv) == "number" and lv >= 0 and lv < 9000 then
				want = lv + 1
			end
		end
		if M.goalMap:GetFrameLevel() ~= want then
			M.goalMap:SetFrameLevel(want)
		end
		M.GoalLay(M.goalMap, M.TRAIL.GOAL_MAP / scale, mapFrame, "TOPLEFT", gx * W, -gy * H)
	end
end

-- (the seamless map, MelloUI_Map) the trail and its goal on another addon's own canvas, by the one painter and goal
-- mark the game's maps are drawn with: project(cont, x, y, key) gives a point's place on `frame` from its top left
-- (x right, y down; nil: not on it; `key`, a route point or the destination, a table the caller may cache by; nil for
-- the player's spot on the leg, which moves). Every leg of the way ahead, the boats' and the other continents' too:
-- that canvas holds the whole world. A leg wholly off the frame is passed by (the dots are counted, MAX_DOTS). The
-- frame's painter and goal mark are made the first time; their table is M's (this chunk is at its locals' limit).
-- A new route draws in there as on the game's map (M.DrawIn: the way up to its budget, the beads popping in, the
-- light at its head, the goal popping in once it is whole); the caller draws it again each frame while M.DrawIn.on.
-- Returns true when some of the route was drawn.
function M:DrawOn(frame, project)
	local drawers = M.drawOn
	if not drawers then
		drawers = setmetatable({}, { __mode = "k" })
		M.drawOn = drawers
	end
	local d = drawers[frame]
	if not d then
		d = { painter = NewPainter(frame), goal = M.GoalMark(frame) }
		d.goal:SetFrameLevel(frame:GetFrameLevel() + 2)
		drawers[frame] = d
	end
	local painter = d.painter
	painter:Begin()
	painter.popY0 = nil
	local drawn = false
	local DI = M.DrawIn
	local budget
	local W, H = Plain(frame:GetWidth()), Plain(frame:GetHeight())
	local unit = 3.5 * (tonumber(M.db.lineWidth) or 3)
	if W and H and W > 0 and H > 0 and route and route.points and #route.points >= 2 then
		-- the way ahead (the player's spot on the leg first: no key, it moves); the drawing in's budget of it
		local points = RouteAhead()
		local first = points[1]
		budget = DI.on and DI.Budget(points) or nil
		local mx, my = W * 0.2, H * 0.2
		painter:ClipTo(-mx, -(H + my), W + mx, my)   -- (2.1.119: the view and its margin, in the Segment's units)
		local ax, ay = project(first[1], first[2], first[3], (points == route.points or not route.atX) and first or nil)
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			local bx2, by2, f = b[2], b[3], 1
			if budget then
				bx2, by2, f = DI.Cut(a, b, budget)
				if not bx2 then
					break
				end
			end
			local bx, by = project(b[1], bx2, by2, f == 1 and b or nil)   -- (a cut end is no route point: no key)
			if ax and bx and b[4] ~= "port" and not (ax < -mx and bx < -mx) and not (ax > W + mx and bx > W + mx)
				and not (ay < -my and by < -my) and not (ay > H + my and by > H + my) then
				if budget then
					DI.Lay(painter, f)
				end
				painter:Segment(ax, -ay, bx, -by, STYLE[b[4]] or STYLE.road, unit, "TOPLEFT")
				drawn = true
			end
			if budget then
				DI.Walked(a, b, f)
			end
			ax, ay = bx, by
		end
	end
	painter:End()
	if budget or painter.headOn then
		DI.HeadOn(painter, unit)
	end
	-- the goal: hidden while the way draws in, popping in once it is whole (DI.PopMark, as the game's map's)
	local g = destination
	local gx, gy
	if g and not DI.on then
		gx, gy = project(g.cont, g.x, g.y, g)
	end
	if gx then
		M.GoalLay(d.goal, M.TRAIL.GOAL_MAP, frame, "TOPLEFT", gx, -gy)
		if d.popGoal then
			d.popGoal = nil
			DI.PopMark(d.goal)
		end
	else
		d.goal:Hide()
		d.popGoal = DI.on and g ~= nil or nil
	end
	-- (1.2.0) a quest trip's later legs and its stops (M.TripDraw, below)
	M.TripDraw(d, frame, project, W, H)
	return drawn
end

--------------------------------------------------------------------------------
-- (1.2.0, Dungeon Info's "Pick Up Its Quests") A trip: stops in the order the caller chose (Dungeon Info prices
-- them with M:PriceFrom and orders them), led one at a time. The stop led is the destination as any other
-- (SetDestinationTo, with its pin); the legs after it are found as jobs and drawn on the seamless map thinner and
-- fainter, every stop ahead numbered, one out of the view a chip at its edge with an arrow toward it (the user's pick A
-- of journal_loot_trip). A stop with `hold` is kept on arrival (said once) until the caller moves the trip on
-- (M:TripNext: its quests taken); the last one ends the trip as any destination ends. Another destination chosen,
-- or the route cleared, ends it. Bus "route:trip" at every change; M.tripBeat counts them (the seamless map draws
-- again). Nothing of it is made before a trip is asked for.
--   M:PriceFrom(from, places, done) -> false while the roads are not in (M:WhenReady first); from and places in
--                                      Route's yards ({ cont, x, y }); done(costs, exhausted), costs[i] seconds or nil
--   M:Trip(stops) -> true when led      stops { { wcont, wx, wy, label =, notice =, hold = }, ... }: given their
--                                      yards (cont, x, y) here
--   M:TripNext()                       the next stop led (past the last: the trip ends)
--   M:TripEnd()                        the trip and its route ended
--   M:TripState() -> the trip or nil   to read only: stops, at (the stop led), arrived, version
--------------------------------------------------------------------------------
do
	local TR = {
		LATER = { size = 0.62, gap = 2.0, alpha = 0.5 },      -- a later leg: thinner and fainter than the way now
		LATER_FAR = { size = 0.55, gap = 3.2, alpha = 0.4 },  -- its flights and boats
		MARK = 18, RING = 22,                                 -- a stop's disc and its gold ring (px)
		EDGE = 16,                                            -- a chip's middle from the view's edge (px)
	}
	M.tripBeat = 0

	function TR.Changed(trip)
		M.tripBeat = M.tripBeat + 1
		if trip then
			trip.version = trip.version + 1
		end
		MelloUI:Fire("route:trip")
	end

	-- its legs' searches dropped (not answered)
	function TR.Drop(trip)
		for _, job in pairs(trip.jobs) do
			job.stale = true
		end
	end

	-- the trip, while its stop is still the destination (another chosen, or none: it has ended)
	function TR.Alive()
		local trip = M.trip
		if trip and not trip.leading and trip.lead ~= destination then
			TR.Drop(trip)
			M.trip = nil
			TR.Changed(nil)
			return nil
		end
		return trip
	end

	function TR.Lead(trip)
		local s = trip.stops[trip.at]
		trip.leading, trip.arrived = true, false
		-- (2.1.128: a stop given as a map's point, M.Stops)
		local c = s.mapID and { mapID = s.mapID, x = s.mx, y = s.my } or { cont = s.wcont, wx = s.wx, wy = s.wy }
		local ok = M:SetDestinationTo(c, s.label, true, s.notice)
		trip.leading = false
		trip.lead = ok and destination or nil
		return ok
	end

	-- the way from stop i-1 to stop i, found as a job
	function TR.Leg(trip, i)
		local a, b = trip.stops[i - 1], trip.stops[i]
		local job = { kind = "route", scont = a.cont, sx = a.x, sy = a.y, gcont = b.cont, gx = b.x, gy = b.y }
		job.done = function(j)
			j.ended = true
			if M.trip == trip and j.points and #j.points >= 2 then
				trip.legs[i] = j.points
				TR.Changed(trip)
			end
		end
		trip.jobs[i] = job
		if Search.Run(job) then
			job.done(job)
		end
	end

	-- (noCap, 2.1.128: every place priced, none left out for being far dearer than the cheapest -- M.Detour)
	function M:PriceFrom(from, places, done, noCap)
		if not Build.Ready() then
			return false
		end
		local list = {}
		for i, p in ipairs(places) do
			list[i] = { p[1], p[2], p[3] }
		end
		local job = { kind = "price", scont = from[1], sx = from[2], sy = from[3], places = list, costs = {},
			noCap = noCap or nil }
		job.done = function(j)
			j.ended = true
			done(j.costs, j.exhausted)
		end
		if Search.Run(job) then
			job.done(job)
		end
		return true
	end

	function M:Trip(stops)
		if M.trip then
			TR.Drop(M.trip)
			M.trip = nil
		end
		local list = {}
		for _, s in ipairs(stops) do
			local cont, x, y
			if s.mapID then
				cont, x, y = ToYards(s.mapID, s.mx, s.my)
			else
				cont, x, y = YardsOfWorld(s.wcont, s.wx, s.wy)
			end
			if cont then
				s.cont, s.x, s.y = cont, x, y
				list[#list + 1] = s
			end
		end
		-- (2.1.128, loop: after the last stop the first again -- a saved route's Going Round, M.Stops)
		local trip = { stops = list, at = 1, legs = {}, jobs = {}, version = 0, kind = stops.kind,
			loop = (stops.loop and #list > 1) or nil }
		M.trip = trip
		if #list == 0 or not TR.Lead(trip) then
			M.trip = nil
			TR.Changed(nil)
			return false
		end
		if Build.ready then
			for i = 2, #list do
				TR.Leg(trip, i)
			end
		end
		TR.Changed(trip)
		return true
	end

	function M:TripNext()
		local trip = TR.Alive()
		if not trip then
			return false
		end
		if trip.at >= #trip.stops then
			if not trip.loop then
				M:TripEnd()
				return false
			end
			trip.at = 0
		end
		trip.at = trip.at + 1
		if not TR.Lead(trip) then
			M:TripEnd()
			return false
		end
		TR.Changed(trip)
		return true
	end

	function M:TripEnd()
		local trip = M.trip
		if not trip then
			return
		end
		TR.Drop(trip)
		M.trip = nil
		if trip.lead and trip.lead == destination then
			if destination.fromWaypoint and C_Map.ClearUserWaypoint then
				pcall(C_Map.ClearUserWaypoint)
			end
			M:Clear()
		end
		TR.Changed(nil)
	end

	function M:TripState()
		return TR.Alive()
	end

	-- (M:Clear, CheckArrival's last stop) the route ended under the trip: the trip with it
	function M.TripCleared()
		local trip = M.trip
		if trip and not trip.leading then
			TR.Drop(trip)
			M.trip = nil
			TR.Changed(nil)
		end
	end

	-- (CheckArrival) the stop led reached: true when it holds (kept, said once; the caller moves the trip on)
	function M.TripArrived()
		local trip = M.trip
		local s = trip and trip.lead == destination and trip.stops[trip.at]
		-- (2.1.128) a stop that moves on by itself (M.Stops): the next one led, the last ends as ever
		if s and s.auto and (trip.at < #trip.stops or trip.loop) then
			if not trip.arrived then
				trip.arrived = true
				M:Notify(M.Tr("Arrived: %s"):format(s.label or M.Tr("destination")), "arrive")
				C_Timer.After(0, function()
					if M.trip == trip then
						M:TripNext()
					end
				end)
			end
			return true
		end
		if not (s and s.hold) then
			return false
		end
		if not trip.arrived then
			trip.arrived = true
			M:Notify(M.Tr("Arrived: %s"):format(s.label or M.Tr("destination")), "arrive")
			TR.Changed(trip)
		end
		return true
	end

	-- a stop's mark: its number on the palette's dark disc in the gold ring; off the view, a chip just inside its edge
	-- with the gold arrow toward it (written only on a change)
	function TR.Mark(d, frame, n, num, x, y, W, H)
		local m = d.stops[n]
		if not m then
			m = CreateFrame("Frame", nil, frame)
			m:EnableMouse(false)
			m:SetFrameLevel(frame:GetFrameLevel() + 3)
			m.disc = m:CreateTexture(nil, "ARTWORK", nil, 1)
			m.disc:SetTexture(M.TRAIL.ROUND)
			m.disc:SetSize(TR.MARK, TR.MARK)
			m.disc:SetPoint("CENTER")
			m.ring = m:CreateTexture(nil, "ARTWORK", nil, 2)
			m.ring:SetAllPoints()
			-- (the copies for their sizes, and the skin's pictures: MelloUI.Icons)
			MelloUI.Icons.Set(m.ring, "ring_gold", TR.RING)
			m.num = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			m.num:SetPoint("CENTER", 0, 0)
			m.arrow = m:CreateTexture(nil, "ARTWORK", nil, 3)
			m.arrow:SetSize(14, 7)
			MelloUI.Icons.Set(m.arrow, M.TRAIL.CHEVRON, 14)
			m.arrow:Hide()
			local Wd = MelloUI.Widgets
			if Wd and Wd.Paint then
				Wd.Paint(m.disc, "mainWindow", "vertex")
				Wd.Paint(m.num, "text", "text")
			end
			d.stops[n] = m
		end
		if m.at ~= num then
			m.at = num
			m.num:SetText(num)
		end
		-- (2.1.128: the game's world map, whose canvas zooms: the same size on screen, d.k its inverse scale)
		local ks = d.k or 1
		if m.k ~= ks then
			m.k = ks
			m:SetScale(ks)
		end
		local cx, cy, ux, uy = x, y, nil, nil
		if not (x >= 0 and x <= W and y >= 0 and y <= H) then
			local hx, hy = W / 2, H / 2
			local dx, dy = x - hx, y - hy
			local len = math.sqrt(dx * dx + dy * dy)
			local k = math.min(dx ~= 0 and math.max(0, hx - TR.EDGE) / math.abs(dx) or math.huge,
				dy ~= 0 and math.max(0, hy - TR.EDGE) / math.abs(dy) or math.huge)
			if not (len > 0 and k < math.huge) then
				m:Hide()
				return
			end
			cx, cy, ux, uy = hx + dx * k, hy + dy * k, dx / len, dy / len
		end
		M.MarkPlace(m, TR.RING, frame, "TOPLEFT", cx / ks, -cy / ks)
		local arrow = m.arrow
		if ux then
			if not arrow.ux or math.abs(arrow.ux - ux) + math.abs(arrow.uy - uy) > 0.01 then
				arrow.ux, arrow.uy = ux, uy
				local off = TR.RING / 2 + 5
				arrow:ClearAllPoints()
				arrow:SetPoint("CENTER", m, "CENTER", ux * off, -uy * off)
				arrow:SetRotation(math.atan2(-uy, ux) + math.pi / 2)   -- (the art's V points down)
			end
			arrow:Show()
		elseif arrow.ux then
			arrow.ux = nil
			arrow:Hide()
		end
	end

	-- (M:DrawOn) the legs after the stop led and the stops ahead, on another addon's canvas; all put away without a trip
	function M.TripDraw(d, frame, project, W, H)
		local trip = TR.Alive()
		local painter = d.tripPainter
		if not (trip and W and H and W > 0 and H > 0) then
			if painter then
				painter:Clear()
				for _, m in ipairs(d.stops) do
					m:Hide()
				end
			end
			return
		end
		if not painter then
			painter = NewPainter(frame)
			d.tripPainter, d.stops = painter, {}
		end
		painter:Begin()
		painter.popY0 = nil
		local unit = 3.5 * (tonumber(M.db.lineWidth) or 3) * (d.k or 1)
		local mx, my = W * 0.2, H * 0.2
		painter:ClipTo(-mx, -(H + my), W + mx, my)   -- (2.1.119: only what the view shows, as M:DrawOn's)
		for i = trip.at + 1, #trip.stops do
			local points = trip.legs[i]
			if points then
				local first = points[1]
				local ax, ay = project(first[1], first[2], first[3], first)
				for k = 2, #points do
					local b = points[k]
					local bx, by = project(b[1], b[2], b[3], b)
					if ax and bx and b[4] ~= "port" and not (ax < -mx and bx < -mx) and not (ax > W + mx and bx > W + mx)
						and not (ay < -my and by < -my) and not (ay > H + my and by > H + my) then
						local far = b[4] == "flight" or b[4] == "boat"
						painter:Segment(ax, -ay, bx, -by, far and TR.LATER_FAR or TR.LATER, unit, "TOPLEFT")
					end
					ax, ay = bx, by
				end
			end
		end
		painter:End()
		-- the stops ahead, numbered; the stop led only out of the view (its goal mark stands on it in the view)
		local used = 0
		for i = trip.at, #trip.stops do
			local s = trip.stops[i]
			local x, y = project(s.cont, s.x, s.y, s)
			if x and not (i == trip.at and x >= 0 and x <= W and y >= 0 and y <= H) then
				used = used + 1
				TR.Mark(d, frame, used, i, x, y, W, H)
			end
		end
		for k = used + 1, #d.stops do
			d.stops[k]:Hide()
		end
	end

	-- a saved stop's mark on the game's map: its name, and a right click takes it out
	local function StopEnter(self)
		local s = self.stop and M.Stops.list[self.stop]
		if s and GameTooltip then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(s.label or "", 1, 1, 1)
			GameTooltip:AddLine(M.Tr("Right-click: take this stop out"), 0.7, 0.7, 0.7)
			GameTooltip:Show()
		end
	end
	local function StopLeave()
		if GameTooltip then
			GameTooltip:Hide()
		end
	end
	local function StopUp(self, button)
		if button == "RightButton" and self.stop then
			M.Stops.Remove(self.stop)
			StopLeave()
		end
	end

	-- (2.1.128, the game's world map: DrawWorldMap) a trip's later legs and stops as on MelloUI's map; with none, your
	-- saved stops numbered (M.Stops); k the canvas's inverse scale
	function M.StopsDraw(d, frame, project, W, H, k)
		d.k = k
		d.stops = d.stops or {}
		M.TripDraw(d, frame, project, W, H)
		local list = M.Stops.list
		if TR.Alive() or not M:CanChase() or #list == 0 then
			for _, m in ipairs(d.stops) do
				if m.stop then
					m.stop = nil
					m:EnableMouse(false)
				end
			end
			if not TR.Alive() then
				for _, m in ipairs(d.stops) do
					m:Hide()
				end
			end
			return
		end
		local used = 0
		for i, s in ipairs(list) do
			local x, y = project(s.cont, s.x, s.y, s)
			if x and x >= 0 and x <= W and y >= 0 and y <= H then
				used = used + 1
				TR.Mark(d, frame, used, i, x, y, W, H)
				local m = d.stops[used]
				if not m.stop then
					m:EnableMouse(true)
					m:SetScript("OnEnter", StopEnter)
					m:SetScript("OnLeave", StopLeave)
					m:SetScript("OnMouseUp", StopUp)
				end
				m.stop = i
			end
		end
		for n = used + 1, #d.stops do
			d.stops[n].stop = nil
			d.stops[n]:EnableMouse(false)
			d.stops[n]:Hide()
		end
	end
end

local function CreateProvider()
	if Provider or not (MapCanvasDataProviderMixin and WorldMapFrame and WorldMapFrame.AddDataProvider) then
		return
	end
	Provider = CreateFromMixins(MapCanvasDataProviderMixin)
	function Provider:RemoveAllData()
		if mapPainter then
			mapPainter:Clear()
		end
		local w = M.wmStops
		if w then
			if w.tripPainter then
				w.tripPainter:Clear()
			end
			for _, m in ipairs(w.stops) do
				m:Hide()
			end
		end
		if M.goalMap then
			M.goalMap:Hide()
		end
	end
	function Provider:RefreshAllData()
		DrawWorldMap()
	end
	function Provider:OnCanvasScaleChanged()
		DrawWorldMap()
	end
	-- (2.1.119) the trail is drawn only round the view (M.WorldMapView): drawn again once the map has panned past
	-- half of the margin round it, not on every step of a drag
	function Provider:OnCanvasPanChanged()
		if not (mapPainter and mapPainter.viewX and route) then
			return
		end
		local x0, y0, x1, y1 = M.WorldMapView(mapFrame)
		if not x0 or math.abs(x0 - mapPainter.viewX) > (x1 - x0) * 0.1
			or math.abs(y0 - mapPainter.viewY) > (y1 - y0) * 0.1 then
			DrawWorldMap()
		end
	end
	WorldMapFrame:AddDataProvider(Provider)
	Perf.HookScript(WorldMapFrame, "OnShow", function()
		C_Timer.After(0, DrawWorldMap)
		M:MapOpened()
	end)
end

--------------------------------------------------------------------------------
-- Minimap drawing
--------------------------------------------------------------------------------

local mm = nil
local mmPainter = nil
local OUTDOOR = { 466.67, 400, 333.33, 266.67, 200, 133.33 }
local INDOOR = { 300, 240, 180, 120, 80, 50 }
local indoors = false

-- The yards across the minimap; the zoom tables only where the game has no answer
local function MinimapDiameter()
	local CM = rawget(_G, "C_Minimap")
	if CM and CM.GetViewRadius then
		local ok, radius = pcall(CM.GetViewRadius)
		radius = ok and Plain(radius) or nil
		if type(radius) == "number" and radius > 0 then
			return radius * 2
		end
	end
	local zoom = Minimap:GetZoom()
	local a = tonumber(GetCVar("minimapZoom")) or 0
	local b = tonumber(GetCVar("minimapInsideZoom")) or 0
	if zoom ~= a or zoom ~= b then
		indoors = (zoom ~= a)
	end
	local table_ = indoors and INDOOR or OUTDOOR
	return table_[zoom + 1] or OUTDOOR[1]
end

local function IsRoundMinimap()
	if GetMinimapShape then
		local ok, shape = pcall(GetMinimapShape)
		if ok and shape and shape ~= "ROUND" then
			return false
		end
	end
	return true
end

-- The distance line's place in the column under the minimap (MinimapPanel:
-- one contract for the map, the Services bar and this line; audit,
-- 2026-09-24, rank 18): 2 px under the map as before (square and merged
-- too), and under the Services bar only where a bar offset leaves it no
-- room. Placed again whenever the column is re-laid (the bus's 'column'),
-- only when its place moved.
-- (Fields of M, not locals: this file's main chunk is near Lua's limit.)
function M.PlaceDistanceLine()
	local text = mm and mm.text
	if not text then
		return
	end
	local mp = MelloUI:GetModule("MinimapPanel")
	local rel, relPoint, x, y, justify, maxW
	if mp and mp.ColumnSlot then
		rel, relPoint, x, y, justify, maxW = mp:ColumnSlot("route")
	end
	-- (2.1.116) in ink on the minimap's chart parchment, its gold again off it
	if mp and mp.ColumnInkText then
		mp:ColumnInkText(text)
	end
	rel, relPoint, x, y = rel or Minimap, relPoint or "BOTTOM", x or 0, y or -2
	local at = mm.lineAt
	if at and at[1] == rel and at[2] == relPoint and at[3] == x and at[4] == y and at[5] == justify and at[6] == maxW then
		return
	end
	if not at then
		at = {}
		mm.lineAt = at
	end
	at[1], at[2], at[3], at[4], at[5], at[6] = rel, relPoint, x, y, justify, maxW
	text:ClearAllPoints()
	if justify == "RIGHT" then
		-- on the minimap's divider rail, at its right end beside the
		-- "Services" name: kept to the room the rail leaves, cut with "..."
		text:SetPoint("TOPRIGHT", rel, relPoint, x, y)
		text:SetJustifyH("RIGHT")
		text:SetWordWrap(false)
		text:SetWidth(maxW or 0)
	else
		text:SetPoint("TOP", rel, relPoint, x, y)
		text:SetJustifyH("CENTER")
		text:SetWidth(0)
	end
end

-- (2.1.41) the distance line's text (Core/Coords.lua's coordinates stand just left of it on its line), or nil
function M:DistanceLineText()
	return mm and mm.text or nil
end

-- whether the distance line stands under the minimap now (a route or a
-- destination, Distance Under The Minimap on)
function M:DistanceLineShown()
	return (mm and mm:IsShown() and mm.text:IsShown()) and true or false
end

-- The line shown or hidden: the minimap's divider rail moves its "Services"
-- name aside for it or back to the middle (only when the state changes)
function M.LineMaybeChanged()
	local shown = M:DistanceLineShown()
	if shown == M.lineShown then
		return
	end
	M.lineShown = shown
	local mp = MelloUI:GetModule("MinimapPanel")
	if mp and mp.RailName then
		mp.RailName()
	end
	M.PlaceDistanceLine()
end

-- its height in the column while Route keeps the line (Route on, Distance
-- Under The Minimap on, the route's dots on the minimap or not: the line's
-- own switch, M.MinimapLine): its face's size and a hair; nil otherwise
function M:ColumnLine()
	local text = mm and mm.text
	if not (M.isEnabled and M.db and M.db.distanceText and text) then
		return nil
	end
	local ok, _, size = pcall(text.GetFont, text)
	size = ok and Plain(size) or nil
	return (type(size) == "number" and size > 0) and math.ceil(size) + 2 or 12
end

local function EnsureMinimapFrame()
	if mm or not Minimap then
		return
	end
	mm = CreateFrame("Frame", nil, Minimap)
	mm:SetAllPoints(Minimap)
	mm:SetFrameLevel(Minimap:GetFrameLevel() + 6)
	mmPainter = NewPainter(mm)
	mm.text = mm:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormalSmall")
	-- the route's length (and the destination), in the numbers' face as
	-- the marker's distance line
	RouteFont.Style(mm.text, "fontChat", _G.GameFontNormalSmall)
	M.PlaceDistanceLine()
	MelloUI:On("column", M.PlaceDistanceLine, "Route distance line")
	Travel.Paint()   -- in the marker's gold, a palette colour
	mm.text:Hide()
	mm:Hide()
end

-- Clip a segment (pixels from the minimap centre) to a circle of radius R.
local function ClipToCircle(ax, ay, bx, by, R)
	local dx, dy = bx - ax, by - ay
	local a = dx * dx + dy * dy
	if a == 0 then
		return nil
	end
	local b = 2 * (ax * dx + ay * dy)
	local c = ax * ax + ay * ay - R * R
	local disc = b * b - 4 * a * c
	if disc < 0 then
		return nil
	end
	local sq = math.sqrt(disc)
	local t0, t1 = (-b - sq) / (2 * a), (-b + sq) / (2 * a)
	if t1 < 0 or t0 > 1 then
		return nil
	end
	t0, t1 = math.max(t0, 0), math.min(t1, 1)
	return ax + dx * t0, ay + dy * t0, ax + dx * t1, ay + dy * t1
end

-- Clip a segment to the square of half-size R (Liang-Barsky).
local function ClipToSquare(ax, ay, bx, by, R, RY)
	RY = RY or R   -- (a map cropped to its Width x Height: half its height)
	local dx, dy = bx - ax, by - ay
	local t0, t1 = 0, 1
	local function Edge(p, q)
		if p == 0 then
			return q >= 0
		end
		local t = q / p
		if p < 0 then
			if t > t1 then return false end
			if t > t0 then t0 = t end
		else
			if t < t0 then return false end
			if t < t1 then t1 = t end
		end
		return true
	end
	if Edge(-dx, ax + R) and Edge(dx, R - ax) and Edge(-dy, ay + RY) and Edge(dy, RY - ay) then
		return ax + dx * t0, ay + dy * t0, ax + dx * t1, ay + dy * t1
	end
	return nil
end
-- (1.2.0) the clips for the other modules' drawing on the minimap (the Quest List's quest areas, MelloUI.QuestAreas)
M.ClipToCircle, M.ClipToSquare = ClipToCircle, ClipToSquare

--------------------------------------------------------------------------------
-- Stopping the route (/route clear; user, 2026-10-03: "clicking on stop the
-- route does not actually stop it" -- a tracked quest's route came straight
-- back): the map pin cleared, the game's focus on a quest let go (the quest
-- stays in the tracker), and no quest followed until the player picks one
-- again (M.stopped: ReadTrackedQuest) -- super-tracks a quest, sets a map pin
-- or a destination (SetDestinationTo). (Its other caller, the Direction
-- Arrow's row in the widget column, went in the one-look build, 2026-10-15:
-- "the widget arrow is not needed anymore since we use the world marker".)
--------------------------------------------------------------------------------

function M.StopRoute()
	MelloUI.Safe.DropPin()   -- (2.1.117: a pin that still waits to go up, MelloUI.Safe.SetPin, never does)
	local quest = SuperTrackState()
	local d = destination
	M.stopped = { quest = (d and d.fromQuest and d.questID) or quest or TrackedQuestID(), cleared = quest == nil }
	if quest and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
		-- (once the game's focus is let go, any quest focused again is the
		-- player's pick; when it could not be, another quest)
		M.stopped.cleared = pcall(C_SuperTrack.SetSuperTrackedQuestID, 0) and SuperTrackState() == nil
	end
	if C_Map.ClearUserWaypoint then
		pcall(C_Map.ClearUserWaypoint)
	end
	M:Clear()
end

--------------------------------------------------------------------------------
-- World marker (user, 2026-09-23: "go ahead with the route arrow"). The game
-- keeps a navigation frame over the super-tracked destination's real place on
-- the screen (C_Navigation.GetFrame; it slides to the screen's edge while the
-- place is beside or behind the camera). The marker hangs on it: the kit's
-- gem with the distance over the destination itself, and at the screen's edge
-- an arrow pointing the way to turn. The trail on the maps follows the road;
-- this one shows where the road ends. The game's own destination
-- marker is only faded while ours shows -- never hidden, moved or written to.
--
-- Its states (user, 2026-09-28; the borders in Beacon, each with a buffer
-- between the way in and the way out, so it never flips on one):
--   beacon    far off: the mark with the slim beam rising from it, the
--             distance and the travel time under it (Travel.Line). Faint
--             while it stands in the middle of the screen, where the
--             character is and the player looks.
--   pin       under 100 yards: the beam gone (faded out on the way in), the
--             mark lands on the place with its pop, never faint. It stays on
--             top of an NPC, an object or an item's source until it is done.
--   edge      off screen: the arrow alone on the game's own oval round the
--             world's middle, pointing the way to turn (2.1.63, as the
--             game's focus marker; before: on a ring round the character).
--   hidden    inside a quest's objective AREA (the game's quest blob, where
--             the client can say so: Beacon.InArea) -- killing about a camp
--             needs no mark over one of its spots; back when the player
--             leaves. Never for one spot, nor on Route's own pin.
-- Its look (0.21.3, the user's pick A of BuildData/output/
-- world_marker_clean_sketch, "Cleaner and smaller"): the 18-unit flag mark,
-- a still 20 x 230 beam with a small glow at its foot, one still chevron
-- near the place. A new destination's marker is lit by the wisp (Wisp:
-- the user's picks in BuildData/output/world_marker_wisp_sketch).
-- Per frame (only while it shows): the navigation frame's place and the
-- distance read, and nothing more while neither moved (the player and the
-- camera still) except the ring's easing.
--------------------------------------------------------------------------------

local marker = nil
MelloUI:On("language", function()
	Travel.suffix = Travel.Suffix()
	if Build.loading and MelloUI.AnnounceProgress then
		MelloUI:AnnounceProgress(Build.LOADING, Build.Share())
	end
	if destination and destination.fromWaypoint then
		destination.label = M.IconMark("goal_pin", 16) .. " " .. M.Tr("map pin")
	end
	if marker then
		marker.lineText = nil
		marker.lineSuffix = nil
	end
	if mm then
		mm.lineLength = nil
		mm.lineLabel = nil
	end
end, M)

-- Its states' borders (0.15.0; see the top), each with a buffer so the
-- marker never flips back and forth on one, and what it last saw of the
-- quest's area (Beacon.InArea); its functions below
local Beacon = {
	PIN_IN = 100,         -- yards: nearer than this the beacon turns into the pin
	PIN_OUT = 115,        -- ... and a beacon again only past this
	BEAM_FADE = 40,       -- yards past PIN_OUT over which the beam fades in (gone before the pin)
	EDGE_BACK = 0.10,     -- off screen: back over the place only this far inside every edge (EDGE_MARGIN out)
	FAINT_IN = 0.10,      -- the beacon this near the screen's middle (in screen heights) goes faint
	FAINT_OUT = 0.15,     -- ... and full again only past this
	FAINT_ALPHA = 0.35,
	FAINT_TIME = 0.25,    -- seconds its fade takes
	AREA_EVERY = 0.25,    -- seconds between asks whether the player is in the quest's area
	AREA_BUFFER = 10,     -- yards from where the player was last inside it before the marker comes back
	AREA_LEAVE = 3,       -- ... or seconds out of it
	-- the light at the beam's foot (look A, 0.21.3): a small glow on the
	-- ground round the foot, and its strength (the beam's fade scales it)
	FOOT_W = 36, FOOT_H = 20, FOOT_ALPHA = 0.45,
	BEAM_ALPHA = 0.75,   -- the beam's glow at full strength
	RISE = 0.6,          -- seconds the beam takes to rise from its foot (a new destination's way in)
	FLAG = 10, FLAG_RING = 1.5,   -- the flag mark (0.19.5; look A 0.21.3): the flag glyph, the gold ring's width round the dark disc
	-- the mark and the beam smaller the farther the place (user, 2026-10-04:
	-- "the waypoint marker and the Light beam change their size dynamically
	-- depending on the distance"): full size within SIZE_NEAR yards (the pin
	-- always), then (SIZE_NEAR / d) ^ SIZE_POWER, never under SIZE_MIN (the
	-- mark never under MARK_MIN: 12 of its 18 units, nor under MARK_PX screen
	-- px, 2026-10-21); the texts keep theirs. Set when it changes by more
	-- than SIZE_STEP
	SIZE_NEAR = 150, SIZE_POWER = 0.8, SIZE_MIN = 0.35, MARK_MIN = 12 / 18, MARK_PX = 16, SIZE_STEP = 0.005,
	-- the ring round the character follows the camera's zoom (the same day:
	-- the arrow "behaves much more smoothly and dynamically when you are
	-- spinning around" in another marker): RING_X / RING_Y at RING_ZOOM yards,
	-- larger nearer, smaller farther, within RING_MIN to RING_MAX of that
	RING_ZOOM = 15, RING_MIN = 0.6, RING_MAX = 2,
	-- the near look (user, 2026-10-04: "Hover above, point down", pick A of
	-- MelloUI-BuildData/output/near_marker_sketch; look A 0.21.3: one still
	-- chevron): within PIN_IN the mark rises HOVER above the place (gliding
	-- GLIDE seconds), the distance and the name over it, a gold chevron
	-- under it (CHEV_Y below the mark's middle, CHEV_W x CHEV_H) pointing down
	-- to the place, its tip about 40 above it -- clear of the NPC; back down
	-- to the beacon's foot the same way. The texts change sides fading
	-- (WORDS_FADE)
	HOVER = 67, GLIDE = 0.8, WORDS_FADE = 0.45,
	CHEV_Y = 21, CHEV_W = 32, CHEV_H = 16,   -- (the V itself 16 x 7: Tools/make_route_beam.py)
	-- the wisp (0.21.3, the user's picks: Firefly or Embers, from the
	-- character, into the arrow off screen; the same flight every time, the
	-- user's "build it like the preview" of 2026-10-13): it takes off at the
	-- pick from the character's chest (WISP_FROM below the screen's middle, as
	-- the ring) and rises WISP_RISE (at the camera's zoom) in WISP_RISE_T
	-- seconds, hangs WISP_HANG with a pulse (WISP_PULSE brighter) -- longer, up
	-- to WISP_WAIT, while the place is not known yet -- then darts to the mark
	-- at WISP_SPEED units a second (WISP_DART_MIN to WISP_DART_MAX seconds),
	-- re-aimed every frame, its path bent up by WISP_DART_BEND of its length;
	-- it follows its path WISP_FOLLOW a second (a sudden camera turn bends it,
	-- never snaps it); its streak the last WISP_TRAIL seconds in WISP_SEGMENTS
	-- lines; it grows out of the character in WISP_GROW seconds and sinks into
	-- the arrow over its last WISP_SINK of the dart; Embers shed up to
	-- WISP_SPARKS sparks; the landing's ring of light LAND_TIME seconds, the
	-- arrow's light ARROW_LIT
	WISP_FROM = -20, WISP_RISE = 50, WISP_RISE_T = 0.3, WISP_HANG = 0.1, WISP_PULSE = 0.6, WISP_WAIT = 1.2,
	WISP_SPEED = 2500, WISP_DART_MIN = 0.25, WISP_DART_MAX = 0.65, WISP_DART_BEND = 0.15, WISP_FOLLOW = 28,
	WISP_TRAIL = 0.24, WISP_SEGMENTS = 10, WISP_GROW = 0.12, WISP_SINK = 0.2, WISP_SPARKS = 14,
	LAND_TIME = 0.4, ARROW_LIT = 0.6,
	-- arriving (0.21.3, Arrival Light; BuildData/output/animation_previews):
	-- ARRIVE seconds; the chevron drops ARRIVE_DROP below and fades in the
	-- first CHEV_TIME, the texts fade from WORDS_AT to WORDS_TO, the mark sinks
	-- onto the place from SINK_AT to TOUCH, then fades from TOUCH to GONE,
	-- growing by ARRIVE_GROW; at TOUCH a ring of light spreads on the ground
	-- (from ARRIVE_RING to ARRIVE_RING + ARRIVE_SPREAD units across in
	-- ARRIVE_SPAN seconds) and ARRIVE_SPARKS sparks rise
	ARRIVE = 1.0, ARRIVE_DROP = 20, CHEV_TIME = 0.25, WORDS_AT = 0.05, WORDS_TO = 0.35, SINK_AT = 0.1, TOUCH = 0.45,
	GONE = 0.75, ARRIVE_GROW = 0.4, ARRIVE_RING = 6, ARRIVE_SPREAD = 46, ARRIVE_SPAN = 0.55, ARRIVE_SPARKS = 12,
	-- Route's own pin set again for the same destination (a nearer spawn, the
	-- game's sunken point given up for Route's spot): the marker glides there
	-- on screen in MOVE_TIME seconds, never jumps (user, 2026-10-04: "Our
	-- navigation sometimes jumps around and skips the appearing animation")
	MOVE_TIME = 0.4,
	area = { quest = nil, inside = false, next = 0 },
}
local BEAM_ROOT = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Route\\"   -- look-ok: the beam, the painted look's only (Beacon.painted)
local BEAM_W, BEAM_H = 20, 230   -- (look A, 0.21.3: 48 x 420 with rising streaks before)
local EDGE_MARGIN = 0.07        -- the navigation frame this near a screen edge (share of the screen) = off screen
-- (2.1.63; the user, 2026-11-21: "match our own direction arrow with the same behaviour" as the game's focus marker,
-- then "Yes, match it exactly") off screen, the arrow rides the game's own oval round the world's middle -- its
-- SuperTrackedFrame:SetEllipticalRadii(500, 200), in UIParent's units -- alone (the same day, in game: the flag mark
-- beside it read as one too many). (Before: on a 230 x 170 ring round the character, at the camera's zoom --
-- 2026-09-23, "its too far off the character" of an arrow at the screen's very edge.)
local OVAL_X, OVAL_Y = 500, 200
local gameMarkerFaded = false
local gameMarkerHooked = false

--------------------------------------------------------------------------------
-- Text Shade (user, 2026-09-25, for 0.13.7: the marker's texts and gem were
-- hard to read over bright ground, "and also the arrow"): the nameplates'
-- readability shade on the World Marker (the Direction Arrow's went with it,
-- 2026-10-03, and the arrow itself in 2026-10-15).
--   Each text line (the distance with the travel time, the destination's
--   name): the shared soft band (MelloUI.Shade) anchored to the line, so it
--   hugs the text. While the shade is on, the name line is as wide as its
--   text (off: 180 wide as always, a longer name cut).
--   The marker's gem: its shadow partner (Kit:Shadow), a blurred dark copy
--   of the gem's own art made offline (Tools/make_kit_shadows.py, piece
--   deco/gem_large), anchored to the gem and grown by the blur; it follows
--   the gem's show, hide and alpha, and pops in with it.
--   The marker's edge arrow: its own dark shade (2026-10-21, the user: "fix
--   the shadowing around the arrow icon to fit the actual icon"; a round
--   band until then), a soft copy of the icon set's arrow's outline
--   (Media\Textures\Icons\Halo\arrow_player) laid and turned with it by
--   MelloUI.Shade:Lift (TextShade.Edge).
-- Anchors only: the marker hangs on the game's navigation frame and moves
-- every frame, and nothing here is measured. Made at the marker's first
-- show with the option on, never at login; the option shows
-- or hides each piece (one SetShown each). The colour is the palette's
-- innerPanel, repainted on 'palette' by the band and the partner themselves.
-- One fixed strength, the notice's and the nameplates' default: the
-- nameplates' Shade Strength is their own setting, not a shared one.
-- (One table: this file's main chunk is near Lua's limit of 200 locals.)
--------------------------------------------------------------------------------

local TextShade = {
	ALPHA = 0.7,          -- its strength
	FEATHER = 20,         -- a text line's band: its soft ends (the nameplates' length)
	PAD_X = 4,            -- ... its full part past the text's ends
	PAD_Y = 4,            -- ... and above and below it
	LABEL_W = 180,        -- the name line's width with the shade off (as EnsureMarker makes it)
	GEM = 18,             -- the marker's mark, drawn this wide (EnsureMarker; look A, 0.21.3: 26 before)
	EDGE = 40,            -- the edge arrow, drawn this wide (EnsureMarker, Beacon.Art)
	OPTS = {},            -- the options handed to Shade:Band and Kit:Shadow (read once, not kept)
}

-- the option: Tweaks' Text Shade (0.16.0: one with the zone text's and the
-- centre texts'), as saved; on unless switched off
function TextShade.On()
	local mods = MelloUI.db and MelloUI.db.modules
	local tweaks = type(mods) == "table" and mods.Tweaks
	return not (type(tweaks) == "table" and tweaks.textShade == false)
end

-- a soft band on `parent` behind `region`: `feather` long soft ends, its
-- full part `padX` past the region's ends (a negative one: inside them) and
-- `padY` above and below, at BACKGROUND `sublevel` (0; -8: under all else
-- its frame draws)
function TextShade.Band(parent, region, feather, padX, padY, sublevel)
	local o = TextShade.OPTS
	o.colour, o.alpha, o.feather, o.layer, o.sublevel = "innerPanel", TextShade.ALPHA, feather, "BACKGROUND", sublevel or 0
	o.region, o.padX, o.padY, o.scale = region, padX, padY, nil
	local band = MelloUI.Shade:Band(parent, o)   -- look-ok: TextShade.On: the painted look's only
	o.region = nil
	return band
end

-- the edge arrow's shade, shown while `show` (the option on, the place off
-- screen): the arrow's own soft dark copy, laid round it and turned with it
-- by MelloUI.Shade:Lift; called again as it turns (a call that changes
-- nothing writes nothing)
function TextShade.Edge(f, show)
	f.shade.edgeOn = show and true or false
	MelloUI.Shade:Lift(f.edge, show and "arrow_player" or false, TextShade.EDGE)
end

-- the pop the marker's gem comes up with (grown in from 1.6 times its size
-- as it fades in), and its partner with it
function TextShade.Pop(region)
	local pop = region:CreateAnimationGroup()
	local grow = pop:CreateAnimation("Scale")
	grow:SetScaleFrom(1.6, 1.6)
	grow:SetScaleTo(1, 1)
	grow:SetDuration(0.35)
	grow:SetSmoothing("OUT")
	local fade = pop:CreateAnimation("Alpha")
	fade:SetFromAlpha(0)
	fade:SetToAlpha(1)
	fade:SetDuration(0.2)
	pop:SetToFinalAlpha(true)
	return pop
end

-- The marker's (at its first show: UpdateMarker): a band behind its
-- distance line and its name line, the gem's shadow partner at the gem's
-- drawn scale (UI units per painted px), a round band behind the edge arrow.
-- With the option off nothing is made (made when it is switched on)
function TextShade.Marker()
	if marker.shade or not TextShade.On() then
		return
	end
	local Shade = MelloUI.Shade
	local front = marker.front
	if not (Shade and Shade.Band and front) then
		return
	end
	local s = {}
	-- (the lines' bands on the texts' frame: they fade with them, Beacon.Turn)
	local words = marker.words or front
	s.distance = TextShade.Band(words, marker.distance, TextShade.FEATHER, TextShade.PAD_X, TextShade.PAD_Y)
	s.label = TextShade.Band(words, marker.label, TextShade.FEATHER, TextShade.PAD_X, TextShade.PAD_Y)
	local Kit = MelloUI.Kit
	local gem = marker.gem
	local name = Kit and Kit.pieceNameOf and Kit.pieceNameOf[gem]
	local piece = Kit and Kit.Shadow and Kit.Piece and name and Kit:Piece(name)
	local w = piece and tonumber(piece.w)
	if w and w > 0 then
		local o = TextShade.OPTS
		o.colour, o.alpha, o.scale = "innerPanel", TextShade.ALPHA, TextShade.GEM / w
		s.gem = Kit:Shadow(gem, o)
		o.scale = nil
		if s.gem then
			s.pop = TextShade.Pop(s.gem)
		end
	end
	marker.shade = s
	TextShade.Sync(marker)
end

-- Each piece shown or hidden as the option and the frame say: on the
-- marker, the lines' bands and the gem's partner while it stands over the
-- destination, the edge arrow's while it is off screen (MarkerTick calls
-- this on a change only). The name line hugs its text while the shade is on.
function TextShade.Sync(f)
	local s = f and f.shade
	if not s then
		return
	end
	local on = TextShade.On()
	f.label:SetWidth(on and 0 or TextShade.LABEL_W)
	if f == marker then
		local over = on and not f.off
		s.distance:SetShown(over)
		s.label:SetShown(over)
		TextShade.Edge(f, on and f.off)
		if s.gem then
			MelloUI.Kit:ShadowSet(f.gem, on)
		end
	end
end

-- The option changed (or a profile came in: OnEnable): what is made is
-- shown or hidden; what is not made yet is made at the next show with the
-- option on -- the marker's at once while it is up. Nothing is made at
-- login (it has not been shown).
function TextShade.Apply()
	if marker then
		if marker.shade then
			TextShade.Sync(marker)
		elseif marker:IsShown() then
			TextShade.Marker()
		end
	end
end

-- Tweaks' Text Shade switched (0.16.0: the one switch lives there): the bus's
-- 'setting', taken at OnEnable (the same owner: once)
function TextShade.OnSetting(module, key)
	if module == "Tweaks" and key == "textShade" and M.isEnabled then
		TextShade.Apply()
	end
end

local function NavFrame()
	if C_Navigation and C_Navigation.GetFrame then
		local ok, f = pcall(C_Navigation.GetFrame)
		if ok and f then
			return f
		end
	end
	return nil
end

-- The game's own marker (SuperTrackedFrame) hidden while ours shows, shown
-- again after. (0.19.2: it was held at alpha 0 by a post-hook on SetAlpha,
-- which the game sets EVERY frame from its OnUpdate (UpdateAlpha): a
-- write undone on a per-frame path, against hard rule 1, and a player's
-- "attempt to call a nil value" in its UpdateAlpha, 1296 times a session.)
-- Hidden, its OnUpdate does not run at all; the game shows it only from its
-- events (InitializeNavigationFrame's SetShown), so a post-hook on Show and
-- SetShown hides it again then. The navigation frame our marker hangs on
-- (C_Navigation.GetFrame) is the engine's own and keeps its place.
local KeepGameMarkerHidden = Perf.Shared("Show / SetShown on the game's navigation marker", function(self)
	if gameMarkerFaded and self:IsShown() then
		self:Hide()
	end
end, "hook")

local function FadeGameMarker(on)
	local f = _G.SuperTrackedFrame
	if not (f and f.Hide) or gameMarkerFaded == on then
		return
	end
	gameMarkerFaded = on
	if not gameMarkerHooked then
		gameMarkerHooked = true
		hooksecurefunc(f, "Show", KeepGameMarkerHidden)
		hooksecurefunc(f, "SetShown", KeepGameMarkerHidden)
	end
	if on then
		f:Hide()
	else
		-- (back as the game had it: shown, its OnUpdate hides it again at once
		-- should it have no navigation frame -- InitializeNavigationFrame)
		f:Show()
	end
end

-- Off screen: the navigation frame (its centre x, y, read by the caller)
-- sits within EDGE_MARGIN of an edge; once off, it is back on only when
-- Beacon.EDGE_BACK inside every edge (`wasOff`: the buffer, so a place at
-- the border does not flip the gem and the edge arrow each frame). Also
-- returns its place as a share of the screen, centre 0.5 / 0.5, and how far
-- it is from the centre in screen heights, squared (a wide screen does not
-- skew it).
-- (2.1.51; Shumi: with Offhand's two screens "the route arrow ... is centered between the two screens instead of being
-- centered on my character") the screen the world is drawn on, in UIParent's units -> left, bottom, width, height:
-- Offhand's main screen while it runs (MelloUI.Integrations.PlayArea), else UIParent whole. The place's share, the
-- ring round the character and the wisp's start are all of it
function Beacon.Area()
	local I = rawget(MelloUI, "Integrations")
	if I and I.PlayArea then
		return I.PlayArea()
	end
	return 0, 0, UIParent:GetWidth(), UIParent:GetHeight()
end

local function ScreenPlace(nav, x, y, wasOff)
	if not (x and y) then
		return nil
	end
	local scale = nav:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local l, b, w, h = Beacon.Area()
	if not (w and h and w > 0 and h > 0) then
		return nil
	end
	local fx, fy = (x * scale - l) / w, (y * scale - b) / h
	if not (fx > -math.huge and fx < math.huge and fy > -math.huge and fy < math.huge) then
		return nil   -- (NaN or endless: no place; the marker waits for a real one)
	end
	local m = wasOff and Beacon.EDGE_BACK or EDGE_MARGIN
	local off = fx < m or fx > 1 - m or fy < m or fy > 1 - m
	local dx, dy = (fx - 0.5) * w / h, fy - 0.5
	return off, fx, fy, dx * dx + dy * dy
end

-- The navigation frame follows whatever the game super-tracks; the marker
-- hangs on it only while that is our destination: the map pin for a pin, the
-- same quest for a quest. With nothing super-tracked the frame is left where
-- it last was (the arrow froze there, user 2026-09-23).
local function NavIsOurs()
	if not destination then
		return false
	end
	if crossContinent and not standIn then
		return false   -- nothing on this continent for the game to show: it sat in the screen's middle
	end
	if not C_SuperTrack then
		return true
	end
	if M.PartyView.mine then
		return false
	end
	-- (0.18.4) Route's own pin due for it but not up there yet: wait for it
	if StandIn.Pending and StandIn.Pending(destination) then
		return false
	end
	local quest, pin = SuperTrackState()
	if standIn then
		return pin ~= false
	end
	if destination.fromQuest then
		return quest ~= nil and quest == destination.questID
	end
	return pin ~= false
end

local UpdateMarker   -- below: the tick hides the marker through it

-- (2.1.63; the user, 2026-11-21: "make sure that when people load the addon, install new or update it, that the console
-- command for the ingame navigation is switched on automatically") the game's in-game navigation (showInGameNavigation:
-- its focus marker over the place, a setting Forever's own options do not show) held on while the World Marker is --
-- the game's own marker shows wherever ours stands back -- through the one system for such settings
-- (MelloUI:HoldCVar): the player's own value noted (savedInGameNav, in Route's `keep`, never in a profile) and given
-- back once the World Marker or Route goes off. Out of a fight: after it
function Beacon.HoldNavigation()
	local function Hold()
		local db = M.db
		if db and MelloUI.HoldCVar then   -- (a small world without Core's helpers: nothing)
			MelloUI:HoldCVar(db, "showInGameNavigation", "savedInGameNav", M.isEnabled and db.worldMarker ~= false or false, "1")
		end
	end
	local S = MelloUI.Schedule
	if S and S.WhenOutOfCombat then
		S:WhenOutOfCombat(Hold, "Route: the game's in-game navigation")
	elseif not InCombatLockdown() then
		Hold()
	end
end

-- How far the place is, as the game measures it (C_Navigation.GetDistance),
-- or nil when it cannot say
function Beacon.Distance()
	if C_Navigation and C_Navigation.GetDistance then
		local ok, d = pcall(C_Navigation.GetDistance)
		return ok and Plain(d) or nil
	end
	return nil
end

-- /route pin (user, 2026-10-04: "Navigation pin looks like its under the
-- ground", with a video: from about 60 yards in, the pin sat on the character
-- while the distance went down to 7 yd): where the game has the marker's
-- place. While a quest is followed the marker hangs on the game's own
-- navigation to that quest (NavIsOurs), so the place and its height are the
-- game's quest marker's, not Route's spot. The game's distance against the
-- flat one on the map says how far above or below it lies, if the game
-- measures in three dimensions.
function M.PinReport()
	local quest, pin = SuperTrackState()
	MelloUI:Print("World Marker: the game tracks %s; the marker hangs on it: %s",
		quest and ("quest " .. quest) or pin and "the map pin" or "nothing", tostring(NavIsOurs()))
	-- (2.1.63) the test of the game's own point, and whether a quest's point was judged off the ground this session
	print(string.format("   a quest's marker on: %s (/route gamepoint); a quest's point judged off the ground this "
		.. "session: %s", M.db.questOwnPin and "Route's own pin" or "the game's own point", StandIn.offGround and "yes" or "no"))
	local d = Beacon.Distance()
	local pcont, px, py = PlayerYards()
	local function Flat(label, mapID, x, y, z)
		local cont, yx, yy
		if mapID and x and y then
			cont, yx, yy = ToYards(mapID, x, y)
		end
		if not cont then
			print(string.format("   %s: %s", label, mapID and "a place Route cannot measure" or "none"))
			return
		end
		local flat = cont == pcont and px and Dist(px, py, yx, yy) or nil
		local line = string.format("   %s: map %d at %.3f, %.3f%s; flat on the map: %s", label, mapID, x, y,
			z and string.format(", height %.1f", z) or "", flat and string.format("%.1f yd", flat) or "another continent")
		if flat and d and d > flat + 1 then
			line = line .. string.format("  -> the game's point about %.0f yd above or below", math.sqrt(d * d - flat * flat))
		end
		print(line)
	end
	print("   the game's distance (C_Navigation.GetDistance): " .. (d and string.format("%.1f yd", d) or "none"))
	if pin and C_Map.GetUserWaypoint then
		local ok, point = pcall(C_Map.GetUserWaypoint)
		if ok and type(point) == "table" and type(point.position) == "table" then
			Flat("the map pin", Plain(point.uiMapID), Plain(point.position.x), Plain(point.position.y), Plain(point.z))
		end
	end
	if quest then
		Flat("the game's quest marker", QuestObjectivePoint(quest))
		if C_QuestLog and C_QuestLog.GetNextWaypoint then
			local ok, mapID, x, y = pcall(C_QuestLog.GetNextWaypoint, quest)
			Flat("the quest's next waypoint", ok and Plain(mapID) or nil, ok and Plain(x) or nil, ok and Plain(y) or nil)
		end
	end
	if destination then
		local flat = pcont == destination.cont and px and Dist(px, py, destination.x, destination.y) or nil
		print(string.format("   Route's spot (%s): flat %s", tostring(destination.label),
			flat and string.format("%.1f yd", flat) or "another continent"))
	end
	if UnitPosition then
		-- (2026-10-04, the user's report: this client always answers height 0)
		local ok, wy, wx, wz, inst = pcall(UnitPosition, "player")
		wz = ok and Plain(wz) or nil
		print(string.format("   you: world %s, %s, %s (instance %s)", tostring(ok and Plain(wx)), tostring(ok and Plain(wy)),
			(wz == nil or wz == 0) and "no height (the client gives none)" or string.format("height %.1f", wz),
			tostring(ok and Plain(inst))))
	end
	local nav = NavFrame()
	if nav then
		local okC, x, y = pcall(nav.GetCenter, nav)
		local off, fx, fy = ScreenPlace(nav, okC and Plain(x) or nil, okC and Plain(y) or nil)
		local okS, state = pcall(C_Navigation.GetTargetState)
		local okW, clamped = pcall(C_Navigation.WasClampedToScreen)
		print(string.format("   the navigation frame: %s of the screen across, %s up%s; target state %s, clamped %s",
			fx and string.format("%.2f", fx) or "?", fy and string.format("%.2f", fy) or "?", off and " (off screen)" or "",
			tostring(okS and Plain(state)), tostring(okW and Plain(clamped))))
	end
	if marker then
		print(string.format("   the marker: %s%s", marker:IsShown() and "shown" or "hidden",
			marker:IsShown() and (marker.off and ", at the edge" or marker.pin and ", the pin" or ", the beacon") or ""))
	end
	-- (0.21.3) what the arrival's drop to an NPC's feet reads (Beacon.FootDrop; the user's video of 2026-10-13: the
	-- ring at the chest, about half the way down)
	local okZ, zoom = pcall(_G.GetCameraZoom)
	local okF, fov = false, nil
	if C_CVar and C_CVar.GetCVar then
		okF, fov = pcall(C_CVar.GetCVar, "cameraFov")
	end
	local drop, up, flat, d3 = Beacon.FootDrop()
	print(string.format("   the arrival's drop to the feet: camera zoom %s, cameraFov %s, the screen %.0f x %.0f; drop now %.0f"
		.. " (the point %s yd up: %s yd the game's way, %s yd flat to %s)", okZ and tostring(Plain(zoom)) or "unknown",
		okF and tostring(fov) or "unknown", UIParent:GetWidth(), UIParent:GetHeight(), drop,
		up and string.format("%.2f", up) or "?", d3 and string.format("%.2f", d3) or "?",
		flat and string.format("%.2f", flat) or "?", (quest and destination and destination.fromQuest
		and quest == destination.questID) and "the game's quest point" or "Route's spot"))
end

-- The gem's and the beam's size at `d` yards (see Beacon's SIZE_*): 1 near or
-- unknown, smaller farther
function Beacon.Size(d)
	if not d or d <= Beacon.SIZE_NEAR then
		return 1
	end
	local s = (Beacon.SIZE_NEAR / d) ^ Beacon.SIZE_POWER
	return s < Beacon.SIZE_MIN and Beacon.SIZE_MIN or s
end

-- The marker's gem (its frame: the gem, its shadow partner, the game's icon)
-- and its beam at that size; the pin always full size. Set on a change only
function Beacon.Resize(f, d, pin)
	local s = pin and 1 or Beacon.Size(d)
	if f.size and math.abs(s - f.size) <= Beacon.SIZE_STEP then
		return
	end
	f.size = s
	if f.core then
		-- (2026-10-21, the user: "keep its size big enough to not get shrunk down") never under MARK_PX screen px at
		-- the UI's scale, its picture the copy made for its size (MelloUI.Icons)
		local least = MelloUI.Icons.FloorScale(f, TextShade.GEM, Beacon.MARK_PX)
		f.core:SetScale(math.min(1, math.max(s, Beacon.MARK_MIN, least)))
		if f.gem then
			MelloUI.Icons.Fit(f.gem)
		end
	end
	if f.beam then
		f.beam:SetScale(s)
	end
end
-- (2026-10-21) the mark's floor is in screen px: a new UI scale or screen lays its size again at the next tick (its
-- size and its last distance forgotten: a still marker's tick stops before the size otherwise)
MelloUI:On("scale", function()
	if marker then
		marker.size, marker.lastD = nil, nil
	end
end, "the World Marker's floor")

-- How much larger or smaller the wisp's start round the character is at the camera's
-- zoom now (see Beacon's RING_*; 2.1.63: the off-screen arrow rides the game's oval, its size fixed)
function Beacon.RingScale()
	local zoom = GetCameraZoom and GetCameraZoom()
	zoom = Plain(zoom)
	if type(zoom) ~= "number" or zoom <= 0 then
		return 1
	end
	local k = Beacon.RING_ZOOM / zoom
	return k < Beacon.RING_MIN and Beacon.RING_MIN or k > Beacon.RING_MAX and Beacon.RING_MAX or k
end

-- The marker's texts beside the gem: under it far away (the beacon: below the
-- ring on the ground, clear of the beam's light), over it near the place (the
-- distance on top, the name under it, then the gem: the near look's pick A)
function Beacon.LayWords(f, near)
	local gem, distance, label = f.gem, f.distance, f.label
	distance:ClearAllPoints()
	label:ClearAllPoints()
	if near then
		label:SetPoint("BOTTOM", gem, "TOP", 0, 6)
		distance:SetPoint("BOTTOM", label, "TOP", 0, 1)
	else
		distance:SetPoint("TOP", gem, "BOTTOM", 0, -8)
		label:SetPoint("TOP", distance, "BOTTOM", 0, -1)
	end
	f.wordsNear = near
end

-- The chevron under the mark near the place, made the first time it is near:
-- a small frame on the mark's frame, the chevron (the palette's gold,
-- Travel.Paint) over its soft dark edge (innerPanel), still (look A, 0.21.3:
-- three rippling down before)
function Beacon.Chevrons(f)
	if f.chev then
		return f.chev
	end
	-- (a list of the one: Travel.Paint and the shows walk it)
	local c = CreateFrame("Frame", nil, f.core)
	c:SetSize(Beacon.CHEV_W, Beacon.CHEV_H)
	c:SetPoint("CENTER", f.core, "CENTER", 0, -Beacon.CHEV_Y)
	local edge = c:CreateTexture(nil, "ARTWORK", nil, 0)
	edge:SetAllPoints()
	edge:SetTexture(BEAM_ROOT .. "chevron_shade")
	local W = MelloUI.Widgets
	if W and W.Paint then
		W.Paint(edge, "innerPanel", "vertex", 0.75)
	end
	local gold = c:CreateTexture(nil, "ARTWORK", nil, 1)
	gold:SetAllPoints()
	gold:SetTexture(BEAM_ROOT .. "chevron")
	c.gold = gold
	c:Hide()
	local list = { c }
	f.chev = list
	Travel.Paint()
	return list
end

-- Route's own pin set again for the same destination (StandIn calls it): the
-- marker glides from where it stands now to the new place (MarkerTick), from
-- its own middle on the screen. Under Reduce Motion, or unseen, it jumps
StandIn.Moved = function()
	local f = marker
	local anim = MelloUI.Anim
	if not (f and f:IsShown() and not f.off and f.nav) or (anim and anim.reduceMotion) then
		return
	end
	local okC, cx, cy = pcall(f.GetCenter, f)
	cx, cy = okC and Plain(cx) or nil, okC and Plain(cy) or nil
	if not (cx and cy) then
		return
	end
	local scale = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	f.glideX, f.glideY, f.glideAt = cx * scale, cy * scale, GetTime()
end

-- The marker's sound as it changes (Marker Sounds): the user's own. True
-- when it played
function Beacon.Sound()
	if M.db.markerSound ~= false then
		MelloUI:PlayUISound("marker")
		return true
	end
	return false
end

-- One sound for a new destination (0.19.4, the options audit: the tracking
-- notice's chime and the marker's sound played together). The marker's own
-- sound plays (Marker Sounds, the user's pick for its changes), and the
-- "Tracking ..." line goes without its chime when the marker sounds for
-- that destination: it came up for it and sounded, or it is not up for it
-- yet and comes up as soon as the game's frame follows it (Route's own pin
-- going up first). Otherwise the line chimes -- the World Marker or Marker
-- Sounds off, the player inside the quest's area, no marker on this
-- continent, the login's quiet seconds, the next spot of the same quest
-- (the marker stays quiet for it) -- and a marker coming up for that
-- destination within CHIME_SPAN seconds of the chime stays quiet. What was
-- said last: Beacon.saidKey (the destination as the marker knows it: its
-- quest, else itself), saidAt, saidChime (the chime played), saidMarker
-- (the sound left to the marker); Beacon.soundFor, the destination the
-- marker last sounded for. Nothing is made: a few fields set per line
Beacon.QUIET = 10         -- seconds after the login the marker comes up without its sound (a /reload's destination)
Beacon.CHIME_SPAN = 2     -- seconds after a line's chime a marker coming up for that destination stays quiet

-- the login's quiet seconds (Travel.loginAt, EnsureMarker)
function Beacon.Quiet()
	return Travel.loginAt ~= nil and GetTime() - Travel.loginAt < Beacon.QUIET
end

-- whether the marker's sound stands for destination d's line, said now
function Beacon.Takes(d)
	if not (d and marker and M.isEnabled and M.db.worldMarker and M.db.markerSound ~= false) then
		return false
	end
	local key = d.questID or d
	if marker.soundKey == key then
		-- up for it: it sounded for it, and this is the first line since
		return Beacon.soundFor == key and Beacon.saidKey ~= key
	end
	-- not up for it yet: it comes up with its sound, unless it stays away
	return not (Beacon.Quiet() or not NavFrame() or (crossContinent and not standIn) or d.arrived
		or (d.area and Beacon.InArea()))
end

-- (Route's Announce, above the marker: through M) whether the "Tracking
-- ..." line for destination d goes without its chime; notes what was said
function M.TrackMute(d)
	local mute = Beacon.Takes(d)
	Beacon.saidKey = d and (d.questID or d) or nil
	Beacon.saidAt = GetTime()
	Beacon.saidMarker = mute
	Beacon.saidChime = not mute and MelloUI.AnnounceSounds ~= nil and MelloUI:AnnounceSounds("track") or false
	return mute
end

-- (M:AnnounceSounds) whether the marker's sound stands for the destination
-- set now: its line left the sound to the marker, or, its line still to
-- come (the roads still going in), the marker sounded for it
function M.MarkerSounds()
	local d = destination
	if not (d and M.db and M.db.markerSound ~= false) then
		return false
	end
	local key = d.questID or d
	if Beacon.saidKey == key then
		return Beacon.saidMarker == true
	end
	return Beacon.soundFor == key
end

-- Near the place, or far from it again: the gem glides up over the place (or
-- back down to the beacon's foot), the texts change sides fading out and in,
-- the chevrons ripple under the gem while near (under Reduce Motion all of it
-- at once and still). `from`: the gem's height to start from (the marker
-- coming up near: from the place)
function Beacon.Turn(f, near, from)
	local anim = MelloUI.Anim
	local core, words = f.core, f.words
	local to = near and Beacon.HOVER or 0
	if from then
		core:ClearAllPoints()
		core:SetPoint("CENTER", f, "CENTER", 0, from)
		f.coreY = from
	end
	-- (a glide only when the gem's height changes: none from 0 to 0 when it
	-- comes up far away)
	if (f.coreY or 0) ~= to then
		if anim and anim.To then
			anim:To(core, "y", to, Beacon.GLIDE, "inOutQuad")
		else
			core:ClearAllPoints()
			core:SetPoint("CENTER", f, "CENTER", 0, to)
		end
		f.coreY = to
	end
	if f.wordsNear ~= near then
		Beacon.LayWords(f, near)
		-- (off screen the texts are hidden and the edge arrow on their frame
		-- shows: they change sides at once; while the wisp flies they wait
		-- for it, Beacon.Land)
		if anim and anim.To and not f.off and not Beacon.Flying() then
			words:SetAlpha(0)
			anim:To(words, "alpha", 1, Beacon.WORDS_FADE, "outQuad")
		end
	end
	if near then
		for _, c in ipairs(Beacon.Chevrons(f)) do
			c:SetShown(not f.off)
		end
	elseif f.chev then
		for _, c in ipairs(f.chev) do
			c:Hide()
		end
	end
end

-- The beam at `d` yards: faded in over BEAM_FADE yards past PIN_OUT, so it
-- is gone before the pin and comes back softly (set on a change only)
function Beacon.BeamFade(beam, d)
	local fade = (d - Beacon.PIN_OUT) / Beacon.BEAM_FADE
	fade = fade < 0 and 0 or fade > 1 and 1 or fade
	if fade ~= beam.fade then
		beam.fade = fade
		beam.glow:SetAlpha(Beacon.BEAM_ALPHA * fade)
		if beam.foot then
			Beacon.FootFade(beam)
		end
	end
end

-- The light at the beam's foot (user, 2026-09-30: "the icon stops the beam
-- and the icon itself is not red highlighted like the beam"; look A, 0.21.3:
-- a small glow on the ground, the ring of light and the glow behind the mark
-- before), added as the beam is, in the beam's light (Beacon.Tint). The
-- beam's own: shown, faded and risen with it. Made the first time the beam
-- shows (not at login with the marker)
function Beacon.FootFade(beam)
	beam.foot:SetAlpha(Beacon.FOOT_ALPHA * (beam.fade or 1))
end

-- The player arrow: MelloUI's own (2026-10-20, the user's pick 2, Sapphire: the icon set's arrow_player, turning
-- round its gem in the picture's middle); without the widget set the game's own (its high-resolution direction
-- arrows, the oldest fallback last): the marker's edge arrow, `size` wide (told: the marker's regions are never
-- measured)
function Travel.PlayerArrow(tex, size)
	local W = MelloUI.Widgets
	if type(W) == "table" and type(W.IconPath) == "function" then
		MelloUI.Icons.Set(tex, "arrow_player", size)   -- (the copy for its size: MelloUI.Icons)
		return
	end
	for _, atlas in ipairs({ "ui-hud-minimap-arrow-player-2x", "ui-hud-minimap-arrow-player" }) do
		if pcall(tex.SetAtlas, tex, atlas) and tex:GetAtlas() then
			return
		end
	end
	tex:SetTexture("Interface/Minimap/MinimapArrow")
end

-- The marker's mark and edge arrow (one look since onelook stage E; the
-- game's navigation art of docs/plans/game-look.md wave 3 went with the
-- reskin's off half): the flag mark at TextShade.GEM, the player arrow at the
-- screen's edge
function Beacon.Art()
	if not (marker and marker.gem) then
		return
	end
	local gem, edge = marker.gem, marker.edge
	gem:SetSize(TextShade.GEM, TextShade.GEM)
	Beacon.FlagMark()
	if edge then
		edge:SetSize(40, 40)
		Travel.PlayerArrow(edge, TextShade.EDGE)
	end
end

-- The marker's mark (0.19.5, the user's pick B of BuildData/output/
-- world_marker_flag_sketch): the maps' goal mark in the kit gem's place --
-- since 0.25.0 the gem itself wears its picture (M.GoalFlag: the red flag
-- with Red Beads, the cream one else); the beam's light follows the same look
-- (Beacon.Tint).
function Beacon.FlagMark()
	local gem = marker.gem
	local Kit = MelloUI.Kit
	if Kit and Kit.pieceOf then
		Kit.pieceOf[gem], Kit.pieceNameOf[gem] = nil, nil   -- (no kit piece: no shadow partner; the disc is its own dark ground)
	end
	-- (0.25.0, MelloUI's icon set) the gem itself wears the goal's picture (a gold ring, a dark disc and the flag
	-- glyph over it until then); set anew (MelloUI.Icons: its copy and its part of the copies' sheet)
	gem.goalPic = nil
	marker.goalFlag = gem
	M.GoalFlag(gem, TextShade.GEM)
end

-- The beam's light (its glow and the glow at its foot) in the trail's look: Route's red (MelloUI.Meaning.
-- routeBeam) with Red Beads, the palette's gold (selectedTrim) with the line
-- and the dashes (0.19.5, pick B); written only on a change; again at a new
-- palette (Travel.Paint) and a new Trail Look
function Beacon.Tint()
	local beam = marker and marker.beam
	if not beam then
		return
	end
	local c = Beacon.Light()
	if beam.tint == c then
		return
	end
	beam.tint = c
	beam.glow:SetVertexColor(c[1], c[2], c[3])
	if beam.foot then
		beam.foot:SetVertexColor(c[1], c[2], c[3])
	end
	if marker.goalFlag then
		M.GoalFlag(marker.goalFlag, TextShade.GEM)
	end
end

-- the beam's light (and the wisp's): Route's red with Red Beads, the
-- palette's gold with the line and the dashes
function Beacon.Light()
	return M.TrailLook() == "beads" and MelloUI.Meaning.routeBeam or MelloUI.Look.Palette().selectedTrim
end

function Beacon.Foot(beam)
	if beam.foot then
		return
	end
	local foot = beam:CreateTexture(nil, "BACKGROUND")
	foot:SetSize(Beacon.FOOT_W, Beacon.FOOT_H)
	foot:SetPoint("CENTER", marker, "CENTER")
	foot:SetTexture(BEAM_ROOT .. "beam_halo")
	foot:SetBlendMode("ADD")
	beam.foot = foot
	beam.tint = nil   -- (Beacon.Tint again: the glow in the look's light)
	Beacon.Tint()
	Beacon.FootFade(beam)
end

-- The beacon faint, or full again: the whole marker, eased (at once under
-- Reduce Motion)
function Beacon.Fade(f, faint)
	local a = faint and Beacon.FAINT_ALPHA or 1
	local anim = MelloUI.Anim
	if anim and anim.To then
		anim:To(f, "alpha", a, Beacon.FAINT_TIME, "outQuad")
	else
		f:SetAlpha(a)
	end
end

-- One of the marker's AnimationGroups played (the pops, the flare): through
-- Anim, which ends it at once under Reduce Motion (audit, 2026-09-24)
function Beacon.Play(group)
	if not group then
		return
	end
	local anim = MelloUI.Anim
	if anim then
		anim:PlayGroup(group)
	else
		group:Play()
	end
end

-- The marker's way in: the mark pops in, the beam rises (the pops and the
-- rise end at once under Reduce Motion: Beacon.Play). As it comes up for a
-- destination, as the wisp lands on it, or the first time its place is seen
-- after the wisp went into the edge arrow (wayInOnSight)
function Beacon.WayIn(f, landed)
	if landed or not f.pin then
		Beacon.Play(f.pop)
		-- the gem's shadow partner pops in with it (TextShade)
		if MelloUI.Anim then
			Beacon.Play(f.shade and f.shade.pop)
		end
	end
	if f.beam:IsShown() then
		Beacon.Play(f.beam.flare)
	end
end

--------------------------------------------------------------------------------
-- The wisp (0.21.3; the user, 2026-10-13: "if we start the navigation and it
-- loads, that a whisp flys into its direction ... it should also dynamically
-- adjust when the person is moving its camera"; the picks in BuildData/
-- output/world_marker_wisp_sketch: from the character, Firefly or Embers, into
-- the arrow off screen, a second). A new destination's marker comes up dark
-- (its mark, its texts and the edge arrow, its beam at alpha 0); a small light
-- leaves the character's chest -- the screen's middle, WISP_FROM below it at
-- the camera's zoom, as the ring round the character -- and flies to the mark
-- where the navigation frame has it this frame (a camera turn bends its path),
-- or, the place off the screen, to the edge arrow on the ring, sinking into
-- it. It lands: the mark pops in, the beam rises, the texts fade in and the
-- marker's sound plays; or the edge arrow pops in, lit a moment, and the
-- mark's way in waits until the place is first seen. Made at its first
-- flight (nothing at login); its OnUpdate runs only while it flies or its
-- sparks and lights still show. Not under Reduce Motion, nor for a /reload's
-- destination (the login's quiet seconds), nor with the option Off. All its
-- maths in UIParent's units; Beacon.wisp is its state
--------------------------------------------------------------------------------

Beacon.wisp = { flying = false, n = 0, px = {}, py = {}, pt = {}, sparks = {} }

function Beacon.Flying()
	return Beacon.wisp.flying
end

-- where it starts: the character's chest, the screen's middle at the zoom
-- (UIParent's own size, as the edge arrow's angle reads it)
function Beacon.WispFrom()
	local l, b, w, h = Beacon.Area()   -- (2.1.51: the world's screen's middle -- Offhand's main one)
	return l + w / 2, b + h / 2 + Beacon.WISP_FROM * Beacon.RingScale()
end

-- where it flies to this frame, in UIParent's units: the mark -- the
-- navigation frame's middle as the marker's tick last read it, the mark's
-- height over it added -- or, off the screen, the edge arrow's place on the
-- ring (its angle and size as the tick laid it). Nothing of the marker's own
-- is read (hung on the game's frame, its rects may be secret); nil until the
-- tick has placed it
function Beacon.WispTo()
	local f = marker
	if not (f and f:IsShown() and f.nav and f.off ~= nil) then
		return nil
	end
	local ui = UIParent:GetEffectiveScale()
	if f.off then
		-- (2.1.63: the edge arrow on the game's oval, as the tick laid it)
		if not (f.ovalX and f.ovalY) then
			return nil
		end
		return f.ovalX, f.ovalY, true
	end
	if not (f.lastX and f.lastY) then
		return nil
	end
	local nav = f.nav:GetEffectiveScale() / ui
	return f.lastX * nav, f.lastY * nav + (f.coreY or 0) * f:GetEffectiveScale() / ui, false
end

-- its frame and pieces, made at its first flight: the glow and the white-hot
-- core, the streak (WISP_SEGMENTS lines), the sparks, the landing's ring of
-- light on the ground, the edge arrow's light
function Beacon.WispFrame()
	local w = Beacon.wisp
	if w.frame then
		return w.frame
	end
	local f = CreateFrame("Frame", nil, marker:GetParent())
	f:SetAllPoints(UIParent)
	f:SetFrameStrata("LOW")
	f:SetFrameLevel(marker:GetFrameLevel() + 6)
	f:EnableMouse(false)
	local function Light(sub)
		local t = f:CreateTexture(nil, "ARTWORK", nil, sub)
		t:SetTexture(BEAM_ROOT .. "beam_halo")
		t:SetBlendMode("ADD")
		t:Hide()
		return t
	end
	w.lit, w.glow, w.core = Light(0), Light(2), Light(3)
	-- (no lines without the client's CreateLine: the Firefly without its streak)
	w.lines = {}
	for i = 1, Beacon.WISP_SEGMENTS do
		local l = f.CreateLine and f:CreateLine(nil, "ARTWORK", nil, 1)
		if not l then
			break
		end
		l:SetColorTexture(1, 1, 1, 1)
		l:SetBlendMode("ADD")
		l:Hide()
		w.lines[i] = l
	end
	-- (the Embers' sparks: made as they are first shed, Beacon.Spark)
	w.ring = f:CreateTexture(nil, "ARTWORK", nil, 0)
	w.ring:SetTexture(BEAM_ROOT .. "beam_ring")
	w.ring:SetBlendMode("ADD")
	w.ring:Hide()
	Perf.SetScript(f, "OnUpdate", Beacon.WispTick)
	f:Hide()
	w.frame = f
	return f
end

-- a new destination (its key): the wisp sets out (true), or there is none
-- (false: the marker comes up as it always did). It sets out at the pick,
-- before the marker can show (UpdateMarker); one already up for the same
-- destination flies on, the marker shown now dark until it lands
function Beacon.Launch(key)
	local mode = M.db.markerWisp
	local anim = MelloUI.Anim
	if mode == "off" or (anim and anim.reduceMotion) or Beacon.Quiet() then
		Beacon.Ground()
		return false
	end
	local w = Beacon.wisp
	if w.flying and w.key == key then
		Beacon.Dark()
		return true
	end
	local f = Beacon.WispFrame()
	Beacon.Ground()   -- (one already flying lets go first)
	w.key, w.dartAt = key, nil
	w.embers = mode == "embers"
	w.t, w.spawn, w.n, w.lastAt, w.sound = 0, 0, 0, -1, false
	w.x, w.y = Beacon.WispFrom()
	w.vx, w.vy = 0, 0
	local c = Beacon.Light()
	w.r, w.g, w.b = c[1], c[2], c[3]
	for _, t in ipairs({ w.glow, w.lit, w.ring }) do
		t:SetVertexColor(w.r, w.g, w.b)
	end
	-- (its core white-hot: the same light most of the way to white)
	w.core:SetVertexColor(w.r + (1 - w.r) * 0.85, w.g + (1 - w.g) * 0.85, w.b + (1 - w.b) * 0.85)
	for _, s in ipairs(w.sparks) do
		s.tex:SetVertexColor(w.r, w.g, w.b)
	end
	w.glow:Show()
	w.core:Show()
	Beacon.Dark()
	w.flying = true
	f:Show()
	return true
end

-- the marker, when it shows, dark while the wisp flies to it (its mark, its
-- texts, its beam: lit as it lands, Beacon.Land)
function Beacon.Dark()
	if not (marker and marker:IsShown()) then
		return
	end
	local anim = MelloUI.Anim
	if anim and anim.Stop then
		anim:Stop(marker.words, "alpha")
	end
	marker.core:SetAlpha(0)
	marker.words:SetAlpha(0)
	marker.beam:SetAlpha(0)
	marker.wayInOnSight = nil
end

-- the wisp gone without landing (the marker hidden, the destination cleared,
-- a new one): the marker's parts back as they are
function Beacon.Ground()
	local w = Beacon.wisp
	if not w.flying then
		return
	end
	w.flying, w.sound = false, false
	w.glow:Hide()
	w.core:Hide()
	for _, l in ipairs(w.lines) do
		l:Hide()
	end
	if marker then
		marker.core:SetAlpha(1)
		marker.words:SetAlpha(1)
		marker.beam:SetAlpha(1)
	end
end

-- it has landed: on the mark (its way in, the texts fading in, the ring of
-- light on the ground) or in the edge arrow (the arrow's pop and light; the
-- mark's way in the first time the place is seen: MarkerTick); the sound
function Beacon.Land()
	local w, f = Beacon.wisp, marker
	local sound = w.sound   -- (Ground lets the flight's go)
	Beacon.Ground()
	local anim = MelloUI.Anim
	f.words:SetAlpha(0)
	if anim and anim.To then
		anim:To(f.words, "alpha", 1, Beacon.WORDS_FADE, "outQuad")
	else
		f.words:SetAlpha(1)
	end
	if f.off then
		f.edgePop = f.edgePop or TextShade.Pop(f.edge)
		Beacon.Play(f.edgePop)
		w.lit:ClearAllPoints()
		w.lit:SetPoint("CENTER", f.edge, "CENTER")
		w.litAt = 0
		f.wayInOnSight = true
	else
		Beacon.WayIn(f, true)
		w.ring:ClearAllPoints()
		w.ring:SetPoint("CENTER", f.core, "CENTER")
		w.ringAt, w.ringSpan, w.ringFrom, w.ringGrow, w.ringOut = 0, Beacon.LAND_TIME, 8, 28, false
	end
	if sound then
		Beacon.Sound()
	end
end

-- a spark shed by the Embers: flung out at random from where the wisp is,
-- falling away, each its own size (a free one of WISP_SPARKS, made the first
-- time it is needed; none when all are out)
function Beacon.Spark(w)
	local spark
	for _, s in ipairs(w.sparks) do
		if s.life <= 0 then
			spark = s
			break
		end
	end
	if not spark and #w.sparks < Beacon.WISP_SPARKS then
		local t = w.frame:CreateTexture(nil, "ARTWORK", nil, 1)
		t:SetTexture(BEAM_ROOT .. "beam_halo")
		t:SetBlendMode("ADD")
		t:SetVertexColor(w.r, w.g, w.b)
		spark = { tex = t, life = 0 }
		w.sparks[#w.sparks + 1] = spark
	end
	if not spark then
		return
	end
	spark.x, spark.y = w.x + (math.random() - 0.5) * 4, w.y + (math.random() - 0.5) * 4
	spark.vx = -w.vx * 0.12 + (math.random() - 0.5) * 132
	spark.vy = -w.vy * 0.12 + (math.random() - 0.5) * 132
	spark.life = 0.35 + math.random() * 0.3
	spark.age, spark.size = 0, 0.6 + math.random() * 0.7
	spark.tex:Show()
end

function Beacon.WispTick(frame, elapsed)
	local w = Beacon.wisp
	local dt = elapsed > 0.05 and 0.05 or elapsed
	local k = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()   -- UIParent's units into the frame's
	local busy = false
	local gone = false
	if w.flying then
		busy = true
		w.t = w.t + dt
		local sx, sy = Beacon.WispFrom()
		local x, y, placed, u = w.x, w.y, false, 0
		local sink, pulse = 1, 0
		if not w.dartAt then
			-- the take-off: straight up from the chest, eased out, swaying a
			-- little; then it hangs, bobbing, a pulse brighter, until the place
			-- is known (WispTo: the marker placed by its tick)
			local rise = Beacon.WISP_RISE * Beacon.RingScale()
			if w.t < Beacon.WISP_RISE_T then
				local e = 1 - (1 - w.t / Beacon.WISP_RISE_T) ^ 3
				x, y = sx + math.sin(w.t * 9) * 2.5 * (1 - e), sy + rise * e
			else
				local hang = w.t - Beacon.WISP_RISE_T
				x, y = sx + math.sin(hang * 7) * 2, sy + rise + math.sin(hang * 5) * 3
				pulse = 1 - math.abs(hang - Beacon.WISP_HANG / 2) / (Beacon.WISP_HANG / 2 + 0.05)
				pulse = pulse > 0 and pulse or 0
				local tx, ty = Beacon.WispTo()
				if hang >= Beacon.WISP_HANG and tx then
					local dx, dy = tx - x, ty - y
					local dur = math.sqrt(dx * dx + dy * dy) / Beacon.WISP_SPEED
					w.dartAt, w.fromX, w.fromY = w.t, x, y
					w.dartDur = dur < Beacon.WISP_DART_MIN and Beacon.WISP_DART_MIN
						or dur > Beacon.WISP_DART_MAX and Beacon.WISP_DART_MAX or dur
				elseif hang >= Beacon.WISP_HANG + Beacon.WISP_WAIT then
					-- the place never known (the marker never placed): it goes, and
					-- no other sets out for this destination (UpdateMarker)
					w.gaveUp = w.key
					gone = true
				end
			end
		end
		if w.dartAt then
			-- the dart: from where it hung to the target as it is now, bent up a
			-- little, eased in and out; followed, not jumped to
			u = (w.t - w.dartAt) / w.dartDur
			u = u > 1 and 1 or u
			local tx, ty, off = Beacon.WispTo()
			placed = tx ~= nil
			if not placed then
				tx, ty = w.fromX, w.fromY
			end
			local fx, fy = w.fromX, w.fromY
			local dx, dy = tx - fx, ty - fy
			local dist = math.sqrt(dx * dx + dy * dy)
			local nx, ny = 0, 1
			if dist > 0 then
				nx, ny = -dy / dist, dx / dist
				if ny < 0 then
					nx, ny = -nx, -ny
				end
			end
			local bend = dist * Beacon.WISP_DART_BEND
			local cx, cy = fx + dx / 2 + nx * bend, fy + dy / 2 + ny * bend
			local e = (1 - math.cos(math.pi * u)) / 2
			local a = 1 - e
			x = a * a * fx + 2 * a * e * cx + e * e * tx
			y = a * a * fy + 2 * a * e * cy + e * e * ty
			if off then
				sink = (1 - u) / Beacon.WISP_SINK
				sink = sink > 1 and 1 or sink
			end
		end
		local ox, oy = w.x, w.y
		if w.dartAt then
			local follow = 1 - math.exp(-dt * Beacon.WISP_FOLLOW)
			w.x, w.y = w.x + (x - w.x) * follow, w.y + (y - w.y) * follow
		else
			w.x, w.y = x, y
		end
		w.vx, w.vy = (w.x - ox) / math.max(dt, 0.001), (w.y - oy) / math.max(dt, 0.001)
		-- its streak: a point every WISP_TRAIL / WISP_SEGMENTS seconds, the
		-- last WISP_TRAIL seconds of them, and where it is now
		local step = Beacon.WISP_TRAIL / Beacon.WISP_SEGMENTS
		if w.t - w.lastAt >= step then
			w.lastAt = w.t
			local n = w.n
			if n >= Beacon.WISP_SEGMENTS then
				table.remove(w.px, 1)
				table.remove(w.py, 1)
				n = n - 1
			end
			n = n + 1
			w.px[n], w.py[n], w.n = w.x, w.y, n
		end
		local grow = w.t / Beacon.WISP_GROW
		grow = grow > 1 and 1 or grow
		local size = (w.embers and 18 or 24) * grow * (0.4 + 0.6 * sink) * (1 + Beacon.WISP_PULSE * pulse)
		w.glow:SetSize(size * k, size * k)
		w.glow:SetAlpha(0.95)
		w.glow:ClearAllPoints()
		w.glow:SetPoint("CENTER", frame, "BOTTOMLEFT", w.x * k, w.y * k)
		local core = (w.embers and 3.2 or 4.4) * grow * (0.4 + 0.6 * sink)
		w.core:SetSize(core * k, core * k)
		w.core:ClearAllPoints()
		w.core:SetPoint("CENTER", frame, "BOTTOMLEFT", w.x * k, w.y * k)
		if w.embers then
			w.spawn = w.spawn + dt
			while w.spawn >= 0.03 do
				w.spawn = w.spawn - 0.03
				Beacon.Spark(w)
			end
		else
			-- the streak's lines, the newest the thickest and brightest
			local n = w.n
			for i = 1, #w.lines do
				local l = w.lines[i]
				if i <= n then
					local x0, y0 = w.px[i], w.py[i]
					local x1, y1 = (i < n) and w.px[i + 1] or w.x, (i < n) and w.py[i + 1] or w.y
					local q = i / n
					l:SetStartPoint("BOTTOMLEFT", frame, x0 * k, y0 * k)
					l:SetEndPoint("BOTTOMLEFT", frame, x1 * k, y1 * k)
					l:SetThickness(math.max(0.5, 4.5 * q) * k)
					l:SetVertexColor(w.r, w.g, w.b, 0.75 * q * (sink > 0.3 and sink or 0.3))
					l:Show()
				else
					l:Hide()
				end
			end
		end
		if gone then
			Beacon.Ground()
		elseif w.dartAt and u >= 1 then
			if placed then
				Beacon.Land()
			else
				Beacon.Ground()   -- (nowhere to land: the marker gone meanwhile)
			end
		end
	end
	-- the sparks, the landing's ring of light and the edge arrow's light
	-- outlive the flight a moment
	for _, s in ipairs(w.sparks) do
		if s.life > 0 then
			s.age = s.age + dt
			if s.age >= s.life then
				s.life = 0
				s.tex:Hide()
			else
				busy = true
				s.vy = s.vy - 150 * dt
				s.vx = s.vx * (1 - 2.5 * dt)
				s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
				local q = 1 - s.age / s.life
				local r = (1 + 2.2 * q) * s.size * 4
				s.tex:SetSize(r * k, r * k)
				s.tex:SetAlpha(0.9 * q)
				s.tex:ClearAllPoints()
				s.tex:SetPoint("CENTER", frame, "BOTTOMLEFT", s.x * k, s.y * k)
			end
		end
	end
	if w.ringAt then
		w.ringAt = w.ringAt + dt
		local u = w.ringAt / w.ringSpan
		if u >= 1 then
			w.ringAt = nil
			w.ring:Hide()
		else
			busy = true
			local r = w.ringFrom + w.ringGrow * (w.ringOut and 1 - (1 - u) * (1 - u) or u)
			w.ring:SetSize(r * k, r * 0.6 * k)
			w.ring:SetAlpha(0.8 * (1 - u))
			w.ring:Show()
		end
	end
	if w.litAt then
		w.litAt = w.litAt + dt
		local u = w.litAt / Beacon.ARROW_LIT
		if u >= 1 then
			w.litAt = nil
			w.lit:Hide()
		else
			busy = true
			w.lit:SetSize(46 * k, 46 * k)
			w.lit:SetAlpha(0.7 * (1 - u))
			w.lit:Show()
		end
	end
	if not busy then
		frame:Hide()
	end
end

--------------------------------------------------------------------------------
-- Arriving (0.21.3, Arrival Light; the user's "Yes to all" to the previews in
-- BuildData/output/animation_previews): the wisp's pair -- it lit the place
-- as the way began, this puts it out as the way ends. On the screen the
-- marker stays where it stood (on UIParent: the navigation frame goes with
-- the destination) while the motion engine plays it (Anim:Drive): the
-- chevron drops and fades, the texts fade, the mark sinks onto the place,
-- then fades as it grows; as it touches, a ring of light spreads on the
-- ground and a few gold sparks rise (on the wisp's frame, made then if the
-- wisp never flew). Then it is hidden as M:Clear has it; a new destination
-- ends it at once (UpdateMarker). Off the screen or with the World Marker
-- off nothing plays. Nothing of the marker's own
-- rects is read: its place is the navigation frame's middle as the tick
-- last read it. Not under Reduce Motion, nor with Arrival Light off
--------------------------------------------------------------------------------

function M.ArriveLight()
	local anim = MelloUI.Anim
	if M.db.arriveLight == false or not (anim and anim.Drive) or anim.reduceMotion then
		return
	end
	Beacon.Arrive()
end

-- (0.21.3) a followed quest's objective area stepped into: the marker's part
-- of the arrival (the route goes on: the quest is not done). False
-- when it cannot play: Arrival Light off, Reduce Motion, the marker off the
-- screen (UpdateMarker hides it then, as before)
function Beacon.ArriveHere()
	local anim = MelloUI.Anim
	if M.db.arriveLight == false or not (anim and anim.Drive) or anim.reduceMotion then
		return false
	end
	Beacon.Arrive()
	return marker.arriving and true or false
end

-- (0.21.3, Arrival Light; the user, 2026-10-13: "yes, do it for NPCs too") a
-- followed quest's one spot -- its giver, its turn-in, an object -- reached
-- within Arrived Within: `arrived`, so UpdateMarker plays the marker's part of
-- the arrival there (Beacon.ArriveHere) and keeps it down until the player
-- walks off, twice as far, or the quest moves on (a new destination). Its
-- area's quests arrive as they step in (Beacon.InArea). From CheckArrival
function M.QuestSpotArrive(d)
	if d.area then
		return
	end
	local cont, x, y = PlayerYards()
	if not cont then
		return
	end
	local reach = tonumber(M.db.arrive) or 25
	-- (on another continent: not near -- a hearth or a boat away, the marker is the dock's again)
	local dist = cont == d.cont and Dist(x, y, d.x, d.y) or math.huge
	-- (2.1.0) as a pin's (CheckArrival): a spot set while the player stands at it is shown, it arrives once they were off
	if dist > reach then
		d.away = true
	end
	if not d.arrived and dist <= reach and d.away then
		d.arrived = true
		UpdateMarker()
	elseif d.arrived and dist > 2 * reach then
		d.arrived = nil
		UpdateMarker()
	end
end

-- (0.21.3; the user, 2026-10-13: "drop it to the feet") the game's point for a
-- quest's NPC hangs at about its head (their video: the arrival's ring spread
-- round the NPC's head): how far under the point its feet are on the screen,
-- in UIParent units. The point's height over the ground (the game's 3D
-- distance against the flat one on the map, as M.PinReport measures it), as
-- the camera sees it: its zoom behind the character (else FOOT_ZOOM yards),
-- the field of view (cameraFov, else 90) across the screen's width. 0 for a
-- point on the ground (under FOOT_MIN yards up), or when it cannot say. The
-- flat way is to the game's own quest point while the game follows the
-- quest: Route's spot can be a yard or two off it, which a few yards away
-- leaves next to no height (the user's dump of 2026-10-13: zoom 22, field of
-- view 90 -- the camera's part right, the ring at the chest). Also gives the
-- height, the flat way and the game's distance (/route pin)
Beacon.FOOT_MIN, Beacon.FOOT_MAX, Beacon.FOOT_ZOOM = 0.5, 6, 8
function Beacon.FootDrop()
	local d = destination
	local d3 = Beacon.Distance()
	local cont, x, y = PlayerYards()
	if not (d and d3 and cont) then
		return 0
	end
	local pc, px, py = d.cont, d.x, d.y
	local quest = d.fromQuest and SuperTrackState() or nil
	if quest and quest == d.questID then
		local mapID, mx, my = QuestObjectivePoint(quest)
		local qc, qx, qy
		if mapID then
			qc, qx, qy = ToYards(mapID, mx, my)
		end
		if qc then
			pc, px, py = qc, qx, qy
		end
	end
	if cont ~= pc then
		return 0
	end
	local flat = Dist(x, y, px, py)
	local up2 = d3 * d3 - flat * flat
	if up2 < Beacon.FOOT_MIN * Beacon.FOOT_MIN then
		return 0, math.sqrt(math.max(0, up2)), flat, d3
	end
	local up = math.min(math.sqrt(up2), Beacon.FOOT_MAX)
	local okZ, zoom = pcall(_G.GetCameraZoom)
	zoom = okZ and tonumber(Plain(zoom)) or Beacon.FOOT_ZOOM
	local fov
	if C_CVar and C_CVar.GetCVar then
		local okF, v = pcall(C_CVar.GetCVar, "cameraFov")
		fov = okF and tonumber(v) or nil
	end
	local w, h = UIParent:GetWidth(), UIParent:GetHeight()
	if not (w > 0 and h > 0) then
		return 0
	end
	local tanV = math.tan(math.rad(fov or 90) / 2) * h / w
	return up * (h / 2) / (tanV * (d3 + math.max(0, zoom))), up, flat, d3
end

function Beacon.Seg(t, a, b)
	local v = (t - a) / (b - a)
	return v < 0 and 0 or (v > 1 and 1 or v)
end

function Beacon.Arrive()
	local f = marker
	if not (f and f:IsShown() and f.nav and f.off == false and f.lastX and f.lastY) or f.arriving then
		return
	end
	Beacon.Ground()   -- (a wisp still on its way lets go)
	local anim = MelloUI.Anim
	local k = f.nav:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local job = { x = f.lastX * k, y = f.lastY * k, scale = math.max(f.size or 1, Beacon.MARK_MIN), touched = false,
		dest = destination }
	-- (a quest's NPC: its feet that far under the game's point, Beacon.FootDrop)
	job.drop = destination and destination.fromQuest and not destination.area and Beacon.FootDrop() or 0
	-- (a glide of the mark under way ends where it was going)
	anim:Land(f.core, "y")
	anim:Stop(f.words, "alpha")
	job.coreY = f.coreY or 0
	f.arriving = job
	f.mode, f.anchoredTo, f.glideAt = "arrive", nil, nil
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", job.x, job.y)
	f.beam:Hide()
	anim:Drive(job, Beacon.ArriveStep, Beacon.ARRIVE, "linear", Beacon.ArriveDone)
end

function Beacon.ArriveStep(job, u)
	local f = marker
	if f.arriving ~= job then
		return
	end
	local t = u * Beacon.ARRIVE
	local chev = f.chev and f.chev[1]
	if chev then
		local c = Beacon.Seg(t, 0, Beacon.CHEV_TIME)
		chev:ClearAllPoints()
		chev:SetPoint("CENTER", f.core, "CENTER", 0, -Beacon.CHEV_Y - Beacon.ARRIVE_DROP * c * c)
		chev:SetAlpha(1 - c)
	end
	f.words:SetAlpha(1 - Beacon.Seg(t, Beacon.WORDS_AT, Beacon.WORDS_TO))
	local s = Beacon.Seg(t, Beacon.SINK_AT, Beacon.TOUCH)
	f.core:ClearAllPoints()
	f.core:SetPoint("CENTER", f, "CENTER", 0, job.coreY - (job.coreY + job.drop) * s * s)
	local g = Beacon.Seg(t, Beacon.TOUCH, Beacon.GONE)
	f.core:SetAlpha(1 - g)
	f.core:SetScale(job.scale * (1 + Beacon.ARRIVE_GROW * g))
	if t >= Beacon.TOUCH and not job.touched then
		job.touched = true
		Beacon.Touch(job)
	end
end

-- the mark touches the place: the ring of light and its glow in the trail's
-- light, the sparks in the palette's gold, rising
function Beacon.Touch(job)
	local fr = Beacon.WispFrame()
	local w = Beacon.wisp
	local k = UIParent:GetEffectiveScale() / fr:GetEffectiveScale()
	local c = Beacon.Light()
	for _, t in ipairs({ w.ring, w.lit }) do
		t:SetVertexColor(c[1], c[2], c[3])
		t:ClearAllPoints()
		t:SetPoint("CENTER", fr, "BOTTOMLEFT", job.x * k, (job.y - job.drop) * k)
	end
	w.ringAt, w.ringSpan, w.ringFrom, w.ringGrow, w.ringOut = 0, Beacon.ARRIVE_SPAN, Beacon.ARRIVE_RING, Beacon.ARRIVE_SPREAD, true
	w.litAt = 0
	local gold = MelloUI.Look.Palette().selectedTrim
	w.r, w.g, w.b = gold[1], gold[2], gold[3]
	for _, sp in ipairs(w.sparks) do
		sp.tex:SetVertexColor(w.r, w.g, w.b)
	end
	-- (thrown up: a spark takes a share of the way the wisp went, backwards)
	w.x, w.y, w.vx, w.vy = job.x, job.y - job.drop, 0, -1000
	for _ = 1, Beacon.ARRIVE_SPARKS do
		Beacon.Spark(w)
	end
	fr:Show()
end

function Beacon.ArriveDone(job)
	if marker and marker.arriving == job then
		Beacon.ArriveEnd()
		UpdateMarker()
	end
end

-- the arrival over, or ended at once by a new destination: the marker's
-- parts as they were, the marker hidden (its next show lays it afresh)
function Beacon.ArriveEnd()
	local f = marker
	local job = f and f.arriving
	if not job then
		return
	end
	f.arriving = false
	MelloUI.Anim:Stop(job, "drive")
	local core = f.core
	core:SetAlpha(1)
	core:SetScale(job.scale)
	core:ClearAllPoints()
	core:SetPoint("CENTER", f, "CENTER", 0, 0)
	f.coreY = 0
	f.words:SetAlpha(1)
	if f.chev then
		for _, c in ipairs(f.chev) do
			c:ClearAllPoints()
			c:SetPoint("CENTER", core, "CENTER", 0, -Beacon.CHEV_Y)
			c:SetAlpha(1)
		end
	end
	f.mode, f.anchoredTo, f.nav = nil, nil, nil
	f:Hide()
	f:SetAlpha(1)
	f.faint, f.wayInOnSight = false, nil
end

--------------------------------------------------------------------------------
-- The route drawing in (0.21.3, Route Draws In; the user's "Yes to all" to
-- BuildData/output/animation_previews, 2. The route draws itself): a new
-- route grows from the player to the destination over TIME seconds instead
-- of showing whole, on the world map and the minimap at once -- each bead
-- popping in as the way reaches it (POP seconds), the line and the dashes
-- drawn with a small light at their head -- and the goal's mark pops in as
-- the trail reaches it (GOAL seconds; on the minimap at its next tick). The
-- maps' loops ask Budget how many yards of the way ahead to draw, Cut where
-- the last part ends, and walk on with Walked; the world map is drawn again
-- each frame while it grows (the minimap's tick draws it anyway). Only for a
-- new destination (a re-plan of the same one swaps at once); not for the
-- destination a /reload brings back (Beacon.Quiet), not under Reduce Motion,
-- not with the option off. One job (M.DrawIn.job), nothing made but the
-- painters' head lights
--------------------------------------------------------------------------------

M.DrawIn = M.DrawIn or { on = false, popMini = false }   -- (made with the trail's look above; this part alone too)
M.DrawIn.TIME, M.DrawIn.POP, M.DrawIn.GOAL, M.DrawIn.HEAD = 0.7, 0.16, 0.25, 2.6
M.DrawIn.job = { share = 1, total = 0, walked = 0 }

-- (0.21.3) the animations again, to see them, on the route set now: /mello
-- route draw (the route drawing in), arrive (the arrival, the destination
-- kept: the marker comes back after it), wisp (the wisp's flight). Nothing
-- with no route or marker: a line says why
M.PREVIEW = { need = "Route: set a map pin first -- the animation plays on its route and the World Marker.",
	off = "Route: %s is off, or Reduce Motion is on.",
	turn = "Route: turn toward your World Marker first -- the arrival plays where it stands on the screen." }
M.SlashWords = {
	draw = function()
		if not (route and destination) then
			MelloUI:Print(M.PREVIEW.need)
			return
		end
		M.DrawIn.forDest = nil
		M.DrawIn.Start(destination)
		if not M.DrawIn.on then
			MelloUI:Print(M.PREVIEW.off, M.Tr("Route Draws In"))
		end
		Redraw()
	end,
	arrive = function()
		if not (destination and marker and marker:IsShown()) then
			MelloUI:Print(M.PREVIEW.need)
			return
		end
		local anim = MelloUI.Anim
		if M.db.arriveLight == false or (anim and anim.reduceMotion) then
			MelloUI:Print(M.PREVIEW.off, M.Tr("Arrival Light"))
			return
		end
		if marker.off ~= false then
			MelloUI:Print(M.PREVIEW.turn)
			return
		end
		M.ArriveLight()
	end,
	wisp = function()
		if not (destination and marker and marker:IsShown()) then
			MelloUI:Print(M.PREVIEW.need)
			return
		end
		-- (taken for a new destination: up afresh, the wisp flying to it)
		marker.soundKey = nil
		marker:Hide()
		UpdateMarker()
	end,
}

-- (2.1.20, the Animations page) each row's Play (Core/Config.lua's CONFIG.Play, Preview:Once): the words above on the
-- route set now -- true when it played (the why on the screen, else), and how long it lasts
M.Plays = {
	draw = function()
		if not (route and destination) then
			MelloUI:Announce(M.PREVIEW.need, "info")
			return false
		end
		M.DrawIn.forDest = nil
		M.DrawIn.Start(destination)
		Redraw()
		return M.DrawIn.on, M.DrawIn.TIME + 1.2
	end,
	arrive = function()
		if not (destination and marker and marker:IsShown()) then
			MelloUI:Announce(M.PREVIEW.need, "info")
			return false
		end
		if marker.off ~= false then
			MelloUI:Announce(M.PREVIEW.turn, "info")
			return false
		end
		M.ArriveLight()
		return true, 2
	end,
	wisp = function()
		if not (destination and marker and marker:IsShown()) then
			MelloUI:Announce(M.PREVIEW.need, "info")
			return false
		end
		if M.db.markerWisp == "off" then
			MelloUI:Announce(MelloUI.Lang.F(M.PREVIEW.off, MelloUI.Widgets.Tr("Wisp")), "info")
			return false
		end
		M.SlashWords.wisp()
		return true, 2.4
	end,
}

function M.DrawIn.Start(d)
	local DI = M.DrawIn
	if d == DI.forDest then
		return
	end
	DI.forDest = d
	local anim = MelloUI.Anim
	if M.db.drawIn == false or not (anim and anim.Drive) or anim.reduceMotion or Beacon.Quiet() then
		return
	end
	DI.on = true
	DI.job.share = 0
	anim:Drive(DI.job, DI.Step, DI.TIME, "linear", DI.Done)
end

function M.DrawIn.Step(job, u)
	job.share = u
	if WorldMapFrame and WorldMapFrame:IsShown() then
		DrawWorldMap()
	end
end

function M.DrawIn.Done(job)
	local DI = M.DrawIn
	job.share = 1
	DI.on = false
	DI.popMini = true
	DrawWorldMap()
	if M.goalMap and M.goalMap:IsShown() then
		DI.PopMark(M.goalMap)
	end
end

-- the goal's mark popping in as the trail reaches it (and the minimap's edge chevron fading in)
function M.DrawIn.PopMark(mark, chev)
	local anim = MelloUI.Anim
	if not (anim and anim.Pop) then
		return
	end
	anim:Pop(mark, M.DrawIn.GOAL, 0)
	if chev then
		anim:FadeIn(chev, M.DrawIn.GOAL)
	end
end

-- how many yards of the way ahead to draw (nil: all), the walk started
function M.DrawIn.Budget(points)
	local DI, job = M.DrawIn, M.DrawIn.job
	job.walked = 0
	if not DI.on then
		return nil   -- (the maps ask only while it draws in)
	end
	local total = 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if a[1] == b[1] then
			total = total + Dist(a[2], a[3], b[2], b[3])
		end
	end
	job.total = total
	return total * job.share
end

-- segment a -> b under the budget: its end (cut when the budget ends in it)
-- and the share drawn; nil past the budget
function M.DrawIn.Cut(a, b, budget)
	if not budget then
		return b[2], b[3], 1
	end
	local job = M.DrawIn.job
	local walked = job.walked
	if walked >= budget then
		return nil
	end
	local len = a[1] == b[1] and Dist(a[2], a[3], b[2], b[3]) or 0
	job.segLen = len
	if len <= 0 or walked + len <= budget then
		return b[2], b[3], 1
	end
	local f = (budget - walked) / len
	return a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f, f
end

function M.DrawIn.Walked(a, b, f)
	if M.DrawIn.on and a[1] == b[1] then
		local job = M.DrawIn.job
		job.walked = job.walked + Dist(a[2], a[3], b[2], b[3]) * (f or 1)
	end
end

-- the painter told where on the way its next segment starts and how many
-- yards of it are drawn (its beads' pop)
function M.DrawIn.Lay(painter, f)
	if M.DrawIn.on then
		local job = M.DrawIn.job
		painter.popY0, painter.popYLen = job.walked, (job.segLen or 0) * (f or 1)
	else
		painter.popY0 = nil
	end
end

-- a bead at `s` yards along the way: its size's share now (popping in)
function M.DrawIn.Pop(s)
	local DI, job = M.DrawIn, M.DrawIn.job
	if not (job.total and job.total > 0) then
		return 1
	end
	local p = (job.share * DI.TIME - s / job.total * DI.TIME) / DI.POP
	if p >= 1 then
		return 1
	elseif p <= 0 then
		return 0.01
	end
	local c1 = 1.9
	local c3 = c1 + 1
	return 1 + c3 * (p - 1) ^ 3 + c1 * (p - 1) ^ 2
end

-- the head's light at the trail's end while it draws in (the line and the dashes)
function M.DrawIn.HeadOn(painter, unit)
	if M.DrawIn.on and M.TrailLook() ~= "beads" and painter.endX then
		painter:Head(painter.endX, painter.endY, unit * M.DrawIn.HEAD, painter.endAnchor)
	else
		painter:Head(nil)
	end
end

-- Whether the marker hides for the quest's objective area (see the top):
-- only for what the data calls an area (destination.area: ObjectiveSpot;
-- the game's own point with no data is taken for a spot, ReadTrackedQuest) it
-- hangs on the game's own tracking of the quest, or on Route's own pin on the
-- quest's place (2026-10-04, StandIn: s.spot), and only where the client can
-- say (C_Minimap.IsInsideQuestBlob); never on Route's other pins. Asked
-- every AREA_EVERY seconds at most (from UpdateMarker: the minimap's tick,
-- which runs while there is a destination). In at once; out again only
-- AREA_BUFFER yards from where the player was last seen inside, or after
-- AREA_LEAVE seconds out of it: walking along the border does not flicker
-- it. Kept while the quest is the same (the next spawn of the same area)
-- and it is asked about; not asked for a second (another destination
-- meanwhile, nothing routed), it starts afresh.
function Beacon.InArea()
	local a, d = Beacon.area, destination
	local blob = _G.C_Minimap
	local ask = blob and blob.IsInsideQuestBlob
	if not (ask and d and d.fromQuest and d.area and d.questID) or (standIn and not standIn.spot) then
		a.quest, a.inside = nil, false
		return false
	end
	local now = GetTime()
	if a.quest ~= d.questID or now > a.next + 1 then
		a.quest, a.inside, a.next = d.questID, false, 0
	end
	if now < a.next then
		return a.inside
	end
	a.next = now + Beacon.AREA_EVERY
	local ok, inside = pcall(ask, d.questID)
	inside = ok and Plain(inside) and true or false
	local cont, px, py = PlayerYards(true)
	if inside then
		a.inside, a.since = true, nil
		a.cont, a.x, a.y = cont, px, py
	elseif a.inside then
		a.since = a.since or now
		-- (a place not known now, or not when inside: the time alone)
		local moved = cont ~= nil and a.cont ~= nil and (cont ~= a.cont or Dist(a.x, a.y, px, py) >= Beacon.AREA_BUFFER)
		if moved or now - a.since >= Beacon.AREA_LEAVE then
			a.inside = false
		end
	end
	return a.inside
end

local function MarkerTick(self)
	-- every frame (2026-10-04: at most 60 a second made it judder on a faster
	-- screen -- the user's 90 fps video: every other frame or so, unevenly);
	-- a still frame stops at the check below (2.1.63: no easing off screen -- the frame's time unused)
	-- (0.21.3) arriving: the motion engine plays it where it stands (Beacon.Arrive)
	if self.arriving then
		return
	end
	-- the destination cleared (a map pin removed, a quest untracked) or its
	-- navigation frame gone: away at once, whatever else still ticks
	-- (user, 2026-09-23: the arrow stayed round the character after clearing)
	local nav = self.nav
	if not (nav and destination and M.isEnabled and M.db.worldMarker) or NavFrame() ~= nav or not NavIsOurs() then
		UpdateMarker()
		return
	end
	local beam = self.beam
	-- where the game has the place, and how far. Neither moved since the
	-- last tick (the player and the camera still), the gem on this
	-- navigation frame or the oval and the travel time as its
	-- line says: nothing more to do
	local okC, x, y = pcall(nav.GetCenter, nav)
	x, y = okC and Plain(x) or nil, okC and Plain(y) or nil
	local d = Beacon.Distance()
	if x == self.lastX and y == self.lastY and d == self.lastD and not self.glideAt
		and (self.off or self.anchoredTo == nav) and Travel.suffix == self.lineSuffix then
		return
	end
	self.lastX, self.lastY, self.lastD = x, y, d
	local off, fx, fy, centre = ScreenPlace(nav, x, y, self.off)
	if off == nil then
		return
	end
	-- the pin near the place, the beacon farther: PIN_IN on the way in,
	-- PIN_OUT on the way out (kept while the distance cannot be read)
	local pin = self.pin
	if d then
		if pin then
			pin = d < Beacon.PIN_OUT
		else
			pin = d < Beacon.PIN_IN
		end
	end
	pin = pin and true or false
	Beacon.Resize(self, d, pin)
	-- (0.18.4) its place moved under it (StandIn.Moved): from where it stood
	-- to the new place, eased, until MOVE_TIME is up; off screen it lets go
	if self.glideAt then
		local t = off and 1 or (GetTime() - self.glideAt) / Beacon.MOVE_TIME
		if t < 1 then
			local ease = MelloUI.Anim and MelloUI.Anim.easing and MelloUI.Anim.easing.inOutQuad
			local e = ease and ease(t) or t
			local scale = nav:GetEffectiveScale() / UIParent:GetEffectiveScale()
			local tx, ty = x * scale, y * scale
			self.mode, self.anchoredTo = "glide", nil
			self:ClearAllPoints()
			self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", self.glideX + (tx - self.glideX) * e, self.glideY + (ty - self.glideY) * e)
		else
			self.glideAt = nil
		end
	end
	-- on screen: over the destination (hung on the navigation frame); off
	-- screen: on the game's oval, in the destination's direction (below)
	if not off and not self.glideAt and (self.mode ~= "nav" or self.anchoredTo ~= nav) then
		self.mode, self.anchoredTo = "nav", nav
		self:ClearAllPoints()
		self:SetPoint("CENTER", nav, "CENTER")
	end
	-- the gem and the texts, or the edge arrow: set when that changes, not
	-- every tick (the gem's shadow partner follows its show and hide), with
	-- their text shade
	if off ~= self.off then
		self.off = off
		-- (2.1.63, the user's look in game: "on the direction arrow, there is also the flag icon attached to it for some
		-- reason") off screen the arrow alone, on the game's oval: the mark waits for the place to be on screen again
		self.gem:SetShown(not off)
		self.distance:SetShown(not off)
		self.label:SetShown(not off)
		self.edge:SetShown(off)
		if self.chev then
			for _, c in ipairs(self.chev) do
				c:SetShown(not off and self.pin == true)
			end
		end
		TextShade.Sync(self)
	end
	-- the beam: the beacon's, never the pin's, hidden off screen, and hidden
	-- while faded out (PIN_IN to PIN_OUT on the way in: nothing to see)
	if d then
		Beacon.BeamFade(beam, d)
	end
	local lit = not off and not pin and M.db.routeBeam and beam.fade > 0 or false
	if lit ~= beam:IsShown() then
		if lit then
			Beacon.Foot(beam)
		end
		beam:SetShown(lit)
	end
	-- (0.21.3) the wisp went into the edge arrow: the mark's way in the
	-- first time its place is seen
	if self.wayInOnSight and not off then
		self.wayInOnSight = nil
		Beacon.WayIn(self, true)
	end
	if d then
		-- the distance and the travel time, made only when either changes
		Travel.Line(self, math.floor(d + 0.5))
	end
	-- near the place or far from it again (0.18.4): the gem glides up over the
	-- place or back down to the beacon's foot, the texts change sides, the
	-- chevrons ripple near it; the marker's sound as it turns, on screen
	if pin ~= self.pin then
		self.pin = pin
		Beacon.Turn(self, pin)
		if not off then
			Beacon.Sound()
		end
	end
	-- faint: the beacon in the middle of the screen, never the pin or the
	-- edge arrow (FAINT_IN on the way in, FAINT_OUT on the way out; `centre`
	-- is squared)
	local r = self.faint and Beacon.FAINT_OUT or Beacon.FAINT_IN
	local faint = not off and not pin and centre < r * r
	if faint ~= self.faint then
		self.faint = faint
		Beacon.Fade(self, faint)
	end
	if off then
		-- (2.1.63, the game's own way: SuperTrackedFrame's ClampElliptical) the arrow where the line from the world's
		-- middle to where the game puts the place (in screen units, so a wide screen does not skew it) crosses the
		-- oval, no easing, turned the way out. A screen too narrow for the oval keeps it inside (0.45 of the world's
		-- screen each way)
		local al, ab, aw, ah = Beacon.Area()   -- (2.1.51: the world's screen -- Offhand's main one)
		local px, py = (fx - 0.5) * aw, (fy - 0.5) * ah
		local a, b = math.min(OVAL_X, aw * 0.45), math.min(OVAL_Y, ah * 0.45)
		local den = math.sqrt(a * a * py * py + b * b * px * px)
		local ratio = den > 0 and a * b / den or 0
		local angle = math.atan2(py, px)
		if angle > -math.huge and angle < math.huge then
			self.angle = angle   -- (never a NaN kept: the last direction stays)
		end
		self.mode, self.anchoredTo = "oval", nil
		self.ovalX, self.ovalY = al + aw / 2 + px * ratio, ab + ah / 2 + py * ratio
		self:ClearAllPoints()
		self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", self.ovalX, self.ovalY)
		self.edge:SetRotation(self.angle - math.pi / 2)
		if self.shade and self.shade.edgeOn then
			TextShade.Edge(self, true)   -- (its shade turned with it)
		end
	end
end

local function EnsureMarker()
	-- Route coming on in the login's pass (OnEnable): a destination seen in
	-- the moments after was there before the /reload (Travel.See)
	if MelloUI.initializingModules and not Travel.loginAt then
		Travel.loginAt = GetTime()
	end
	if marker then
		return
	end
	marker = CreateFrame("Frame", "MelloUIRouteMarker", (MelloUI.Fader and MelloUI.Fader:Host("route") or UIParent))
	marker:SetSize(44, 44)
	marker:SetFrameStrata("LOW")
	marker:SetClampedToScreen(true)
	marker:EnableMouse(false)
	-- the light beam (user, 2026-09-23: "can you build that beam, but make it
	-- red"; look A, 0.21.3: slim and still): a glow column from its foot at
	-- the destination up into the sky, added to what is behind it. Made by
	-- Tools/make_route_beam.py. In the trail's light (Beacon.Tint).
	local red = MelloUI.Meaning.routeBeam
	local beam = CreateFrame("Frame", nil, marker)
	beam:SetSize(BEAM_W, BEAM_H)
	beam:SetPoint("BOTTOM", marker, "CENTER", 0, -4)
	beam:SetFrameLevel(marker:GetFrameLevel() + 1)
	beam.glow = beam:CreateTexture(nil, "ARTWORK")
	beam.glow:SetAllPoints()
	beam.glow:SetTexture(BEAM_ROOT .. "beam_glow")
	beam.glow:SetBlendMode("ADD")
	beam.glow:SetVertexColor(red[1], red[2], red[3])
	beam.glow:SetAlpha(Beacon.BEAM_ALPHA)
	-- (the light at its foot: Beacon.Foot, at the beam's first show)
	beam.fade = 1
	-- the way in for a new destination: the beam rises from its foot to its
	-- full height (easing out) as it fades up -- as the wisp lands, else as
	-- the marker comes up
	local flare = beam:CreateAnimationGroup()
	local grow = flare:CreateAnimation("Scale")
	grow:SetScaleFrom(1, 0.05)
	grow:SetScaleTo(1, 1)
	grow:SetOrigin("BOTTOM", 0, 0)
	grow:SetDuration(Beacon.RISE)
	grow:SetSmoothing("OUT")
	local rise = flare:CreateAnimation("Alpha")
	rise:SetFromAlpha(0)
	rise:SetToAlpha(1)
	rise:SetDuration(0.3)
	flare:SetToFinalAlpha(true)
	beam.flare = flare
	beam:Hide()
	marker.beam = beam
	-- the gem, the texts and the edge arrow in front of the beam
	local front = CreateFrame("Frame", nil, marker)
	front:SetAllPoints()
	front:SetFrameLevel(marker:GetFrameLevel() + 3)
	-- the gem on a frame of its own, sized with the beam by the distance
	-- (Beacon.Resize; its shadow partner and the game's icon are made on it
	-- too), the texts and the edge arrow on `front` at their own size
	local core = CreateFrame("Frame", nil, marker)
	core:SetSize(44, 44)
	core:SetPoint("CENTER")
	core:SetFrameLevel(marker:GetFrameLevel() + 3)
	marker.core = core
	marker.gem = core:CreateTexture(nil, "ARTWORK")
	marker.gem:SetSize(26, 26)
	marker.gem:SetPoint("CENTER")
	-- (its art: Beacon.Art, below -- the flag mark)
	-- the texts (0.18.4): they change sides of the gem near the place
	-- (Beacon.LayWords), fading as one with their shade bands: `front` is
	-- their frame (`words`), the edge arrow on it too, shown only off screen,
	-- where they change sides at once (no frame more made at login)
	marker.words = front
	marker.distance = front:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
	RouteFont.Style(marker.distance, "fontChat", _G.GameFontNormal)   -- a number
	marker.label = front:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
	RouteFont.Style(marker.label, "fontText", _G.GameFontHighlightSmall)   -- the destination's name
	Beacon.LayWords(marker, false)
	marker.label:SetWidth(180)
	marker.label:SetWordWrap(false)
	marker.edge = front:CreateTexture(nil, "ARTWORK")
	marker.edge:SetSize(40, 40)
	marker.edge:SetPoint("CENTER")
	Travel.PlayerArrow(marker.edge, TextShade.EDGE)
	Beacon.Art()   -- (the flag mark and the edge arrow)
	Travel.Paint()   -- the distance and the edge arrow in the palette's gold
	Beacon.Tint()   -- the beam's light in the trail's look
	marker.edge:Hide()
	-- the texts' frame, where their shade goes at the first show (TextShade)
	marker.front = front
	-- a small pop when the marker comes up: the gem grows in and settles
	marker.pop = TextShade.Pop(marker.gem)
	marker.angle, marker.faint = math.pi / 2, false
	marker.arriving = false   -- (0.21.3: its arrival playing, Beacon.Arrive)
	Perf.SetScript(marker, "OnUpdate", MarkerTick)
	marker:Hide()
end

-- Shown while there is a destination and the game has a navigation frame
-- for it; hung on that frame, which the client moves every frame. Hidden
-- inside the quest's objective area (Beacon.InArea), the game's own marker
-- still faded: nothing over the area at all until the player leaves it.
UpdateMarker = function()
	-- (every destination passes here the moment it is set, through Plan's
	-- Redraw: when its way began, for the arrival's travel time; Route
	-- switched off on the way is a pause, and the time is left out)
	local d = destination
	if d then
		Travel.See(d)
		if not M.isEnabled then
			d.untimed = true
		end
	end
	if not marker then
		return
	end
	-- (0.21.3) arriving (Beacon.Arrive): it plays on with the destination
	-- cleared or kept (a quest's area, the preview); another one ends it at
	-- once, the marker up afresh for that
	if marker.arriving and destination and destination ~= marker.arriving.dest then
		Beacon.ArriveEnd()
	end
	local nav = M.isEnabled and M.db.worldMarker and destination and NavIsOurs() and NavFrame() or nil
	-- (a quest's one spot reached, M.QuestSpotArrive: down as inside an area)
	local inArea = nav and (destination.arrived or (destination.area and Beacon.InArea())) or false
	if inArea or not nav then
		-- (0.21.3, Arrival Light) stepping into a followed quest's objective
		-- area is its arrival (the user's video of 2026-10-13: a quest's way
		-- never ended, so it never played); it hides the marker as it ends
		if inArea and marker:IsShown() and not marker.arriving and Beacon.ArriveHere() then
			FadeGameMarker(true)
			return
		end
		if marker:IsShown() and not marker.arriving then
			marker:Hide()
			-- (full again for its next show: a faint beacon's fade let go)
			local anim = MelloUI.Anim
			if anim and anim.Stop then
				anim:Stop(marker, "alpha")
			end
			marker:SetAlpha(1)
			marker.faint = false
			marker.wayInOnSight = nil
		end
		-- (0.21.3, the user's video of 2026-10-13: the wisp set out only once the
		-- marker could show -- Route's plan, the game's switch to the quest -- a
		-- moment late or later) a new destination's wisp takes off at the pick
		-- while the marker waits; otherwise one on its way lets go
		local key = destination and (destination.questID or destination) or nil
		local w = Beacon.wisp
		if key and not inArea and key ~= marker.soundKey and key ~= w.gaveUp and M.isEnabled and M.db.worldMarker then
			if not (w.flying and w.key == key) then
				Beacon.Launch(key)
			end
		elseif not (key and not inArea and w.flying and w.key == key) then
			Beacon.Ground()
		end
		marker.nav = nil
		-- (0.21.3, the user's video of 2026-10-13: a quest followed again after it was let go flew no wisp and
		-- made no sound -- still "the last one") nothing followed: the next one is new, whichever it is
		if not destination then
			marker.soundKey = nil
		end
		-- (2026-10-31) nor the game's own on the objective while the way goes to its item's source
		FadeGameMarker(inArea or M.PartyView.mine ~= nil)
		return
	end
	-- the tick places it: over the destination or on the game's oval (off screen)
	marker.nav = nav
	local title = (standIn and (DestinationLabel(standIn) or standIn.label)) or DestinationLabel(destination) or ""
	-- (2.1.119, Pathfinding 2.0 Beta) which hop of how many: "1/3 · ..."
	local count = M.db.pathfinding2 and StandIn.count
	if count then
		title = count[1] .. "/" .. count[2] .. Travel.SEP .. title
	end
	marker.label:SetText(title)
	-- a new destination (another quest, another place: not the next spot of
	-- the same quest) while it shows (0.18.4, the user's video: it jumped
	-- there): it comes up afresh there, its way in played as on its first show.
	-- Known by the quest, else by the destination itself (a new pin is a new
	-- one): nothing made each frame
	local key = destination.questID or destination
	if marker:IsShown() and key ~= marker.soundKey then
		marker:Hide()
		local anim = MelloUI.Anim
		if anim and anim.Stop then
			anim:Stop(marker, "alpha")
		end
		marker:SetAlpha(1)
		marker.faint = false
	end
	if not marker:IsShown() then
		marker.glideAt = nil   -- (a way in, not a glide)
		marker.lineSuffix = nil   -- its distance line made afresh (Travel.Line)
		-- a beacon or the pin as the place is far or near now, its beam as
		-- that says; its parts looked at again at the next tick (MarkerTick)
		local dist = Beacon.Distance()
		marker.pin = dist ~= nil and dist < Beacon.PIN_IN
		marker.lastX, marker.easing = nil, false
		local beam = marker.beam
		if dist then
			Beacon.BeamFade(beam, dist)
		end
		Beacon.Resize(marker, dist, marker.pin)   -- (its size for that distance from the start: no shrink on show)
		TextShade.Marker()   -- its text shade, made at its first show with the option on
		marker.wayInOnSight = nil
		marker:Show()
		-- a new destination's marker (0.21.3): the wisp flies to it and lights
		-- it (Beacon.Land); else it comes up at once
		local wisp = key ~= marker.soundKey and Beacon.Launch(key)
		-- (0.18.4) the near look or the beacon's as the place is now: near, the
		-- mark rises from the place into its hover (the near look's way in)
		Beacon.Turn(marker, marker.pin, 0)
		local lit = M.db.routeBeam and not marker.pin and beam.fade > 0 or false
		if lit then
			Beacon.Foot(beam)
		end
		beam:SetShown(lit)
		if not wisp then
			Beacon.WayIn(marker)
		end
	end
	-- the marker's sound for a new destination (Marker Sounds; 0.18.4): a new
	-- quest or another place, not the next spot of the same quest, and not
	-- the destination a /reload brought back; nor (0.19.4: one sound) one
	-- whose line chimed just now (Beacon.Takes)
	if key ~= marker.soundKey then
		marker.soundKey = key
		local chimed = Beacon.saidKey == key and Beacon.saidChime and GetTime() - Beacon.saidAt < Beacon.CHIME_SPAN
		if not (Beacon.Quiet() or chimed) then
			-- (0.21.3: as the wisp lands, when it flies to it)
			if Beacon.Flying() then
				if M.db.markerSound ~= false then
					Beacon.wisp.sound, Beacon.soundFor = true, key
				end
			elseif Beacon.Sound() then
				Beacon.soundFor = key
			end
		end
	end
	FadeGameMarker(true)
end

-- How the route is followed (FollowRoute, below): the player is projected onto
-- the nearest part of the path (from the part last passed onward, so a path
-- that loops back near itself does not pull the place back); the route is
-- drawn on from there and the yards left are counted from there. Farther
-- than OFF_ROUTE yards from the path, a new route is planned within a second.
-- (The Direction Arrow aimed a stretch further along it until its row in the
-- widget column went, 2026-10-15: the World Marker shows the way.)
local OFF_ROUTE = 45           -- yards beside the path before it counts as left (was 20)
local ADVANCE_TOLERANCE = 15   -- yards: a later part of the path this much farther than the nearest still wins

local function Walkable(a, b, cont)
	return a[1] == cont and b[1] == cont and b[4] ~= "boat" and b[4] ~= "flight" and b[4] ~= "port"
end

-- Projection of P onto the segment AB: parameter in [0, 1], distance, point.
local function Project(px, py, ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	local len2 = dx * dx + dy * dy
	local t = 0
	if len2 > 0 then
		t = ((px - ax) * dx + (py - ay) * dy) / len2
		if t < 0 then
			t = 0
		elseif t > 1 then
			t = 1
		end
	end
	local qx, qy = ax + dx * t, ay + dy * t
	return t, Dist(px, py, qx, qy), qx, qy
end

-- Where on the route the player is: the segment (between points i and i + 1),
-- the parameter along it, the distance to the path and the point on it.
local function PlaceOnRoute(cont, px, py)
	local points = route.points
	local from = math.max(1, (route.progress or 1) - 2)
	local best, bestT, bestD, bestX, bestY = nil, 0, math.huge, nil, nil
	for i = from, #points - 1 do
		local a, b = points[i], points[i + 1]
		if Walkable(a, b, cont) then
			local t, d, qx, qy = Project(px, py, a[2], a[3], b[2], b[3])
			if d < bestD then
				best, bestT, bestD, bestX, bestY = i, t, d, qx, qy
			end
		elseif b[4] == "port" and a[1] == cont then
			-- (2.1.128) where the Hearthstone or a teleport is cast: on the route while you stand there (M.Ports)
			local d = Dist(px, py, a[2], a[3])
			if d < bestD then
				best, bestT, bestD, bestX, bestY = i, 0, d, a[2], a[3]
			end
		end
	end
	if best then
		-- eager: the LATEST part of the path nearly as close as the nearest
		-- one is where the player is (a corner cut, a loop passed) — the
		-- place never goes back to a part already passed
		for i = best + 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			if Walkable(a, b, cont) then
				local t, d, qx, qy = Project(px, py, a[2], a[3], b[2], b[3])
				if d <= bestD + ADVANCE_TOLERANCE then
					best, bestT, bestX, bestY = i, t, qx, qy
					bestD = math.min(bestD, d)
				end
			end
		end
	end
	if not best then
		-- a single point, or only boat and flight legs left: the nearest point
		for i = from, #points do
			local p = points[i]
			if p[1] == cont then
				local d = Dist(px, py, p[2], p[3])
				if d < bestD then
					best, bestT, bestD, bestX, bestY = i, 0, d, p[2], p[3]
				end
			end
		end
	end
	return best, bestT, bestD, bestX, bestY
end

-- The yards left to walk from the player's place on the route (on the part
-- from point i, at qx, qy) to its end, boat and flight legs not counted (as
-- the planned length does it)
-- (2.1.119) the yards walked from each point on to the end, summed once a route (route.rest; the whole rest was
-- summed again at each of the minimap's ticks)
local function RestOf(r)
	local rest = r.rest
	if rest then
		return rest
	end
	local points = r.points
	rest = {}
	local sum = 0
	rest[#points + 1] = 0
	for j = #points, 2, -1 do
		local a, b = points[j - 1], points[j]
		if a[1] == b[1] and b[4] ~= "boat" and b[4] ~= "flight" and b[4] ~= "port" then
			sum = sum + Dist(a[2], a[3], b[2], b[3])
		end
		rest[j] = sum
	end
	rest[1] = sum
	r.rest = rest
	return rest
end

local function LeftOnRoute(i, qx, qy)
	local points = route.points
	if i + 1 > #points then
		return 0
	end
	local a, b = points[i], points[i + 1]
	local remaining = RestOf(route)[i + 2] or 0
	if a[1] == b[1] and b[4] ~= "boat" and b[4] ~= "flight" and b[4] ~= "port" then
		remaining = remaining + Dist(qx, qy, b[2], b[3])
	end
	return remaining
end

-- The travel time (see "Travel time" above), once a second at most, from the
-- minimap's tick (FollowRoute; it runs only while something is routed): a speed
-- measure, then the time from the player's place on the route.
-- `asked`: FollowRoute found that place already (i, qx, qy); else it is looked
-- up here (a flight just over, before Route's tick has seen it land).
function Travel.Update(cont, px, py, asked, i, qx, qy)
	local d = Travel.Follow()
	if not M.db.travelTime then
		if Travel.minutes then
			Travel.Show(nil, true)
		end
		if Travel.guess then
			Travel.guess, Travel.suffix = false, ""   -- (the guess's words are Travel Time's too)
		end
		return
	end
	-- each tick: one that finds the player where the last did spoils this
	-- second's speed measure (Travel.Sample)
	if px == Travel.tickX and py == Travel.tickY then
		Travel.still = true
	end
	Travel.tickX, Travel.tickY = px, py
	local now = GetTime()
	if now < Travel.nextAt then
		return
	end
	Travel.nextAt = now + Travel.EVERY
	local onTaxi = Travel.OnTaxi()
	Travel.Sample(now, cont, px, py, not onTaxi)
	local secs
	if d and route and not (onTaxi or offRoute) then
		if not asked then
			local _, off
			i, _, off, qx, qy = PlaceOnRoute(cont, px, py)
			if i and off > OFF_ROUTE then
				i = nil
			end
		end
		secs = Travel.Seconds(i, qx, qy)
	end
	Travel.Show(secs)
end

-- The time kept is for the destination now: a new one starts with none (no
-- other destination's time on the marker as it comes up), estimated at once
function Travel.Follow()
	local d = destination
	if Travel.dest ~= d then
		Travel.dest, Travel.nextAt = d, 0
		Travel.Show(nil, true)
	end
	return d
end

-- The marker's distance and edge arrow and the distance under the minimap in
-- the palette's gold (the nearest to the gold they had), again whenever the
-- palette changes
function Travel.Paint()
	-- (MelloUI.Look: the palette's gold, the arrows' pictures in their own colours)
	local r, g, b = MelloUI.Look.RoleColour("gold")
	local ir, ig, ib = MelloUI.Look.RoleColour("picture")
	-- (each part only once it exists: a frame half made, by an error part way
	-- through its making, must not break every later repaint)
	if marker and marker.distance and marker.edge then
		marker.distance:SetTextColor(r, g, b)
		marker.edge:SetVertexColor(ir, ig, ib)
	end
	-- (the near look's chevrons, once made: the distance's gold)
	for _, c in ipairs(marker and marker.chev or {}) do
		c.gold:SetVertexColor(r, g, b)
	end
	if mm and mm.text then
		mm.text:SetTextColor(r, g, b)
	end
	local caption = M.flight.caption   -- the flight map's "fly to" line (M.flight)
	if caption then
		caption.text:SetTextColor(r, g, b)
	end
	Beacon.Tint()   -- (the beam's light: the palette's gold with the line and the dashes)
	if not Travel.painted then
		Travel.painted = true
		MelloUI:On("palette", Travel.Paint, "Route gold")
	end
end

-- The route followed, each minimap tick while something is routed: the
-- player's place on the path (route.progress / atX / atY: the painters draw
-- from here), whether the player left it (offRoute: a new plan), the yards
-- left (route.left and when they were counted, route.leftAt:
-- Route:FollowedRemaining) and the travel time. On a flight the travel time
-- only notes it; the way is followed again on the ground. The travel time is
-- estimated only while the World Marker is up to show it (review,
-- 2026-09-25: nothing showing it, none is estimated -- no speed measure, no
-- place on the route asked for it). Returns whether the way has an aim here
-- (on a flight, or a place on the route or the destination on this
-- continent): where the Direction Arrow's row used to show, the distance
-- under the minimap stays hidden while the World Marker is on (M.MinimapLine).
local function FollowRoute(cont, px, py)
	local timed = marker ~= nil and marker:IsShown()
	-- (2.1.119; the user: "we should not recalculate navigation while on a flight path") a flight not seen taken here
	-- (a macro, a reload in the air) too: the flight's own way is no leaving the route
	if M.flight.active or Travel.OnTaxi() then
		if timed then
			Travel.Update(cont, px, py)
		else
			Travel.Follow()
		end
		return true
	end
	local d = destination
	if not d then
		Travel.Follow()
		return false
	end
	local remaining, i, qx, qy
	NoteHeading(cont, px, py)
	if route then
		local _, off
		i, _, off, qx, qy = PlaceOnRoute(cont, px, py)
		if i then
			route.progress = i
			route.atX, route.atY = qx, qy   -- the player's place on the path: the painters draw from here
			local left = off > OFF_ROUTE
			if left and not offRoute then
				offRouteSince = GetTime()
			elseif not left then
				offRouteSince = nil
			end
			offRoute = left
			remaining = LeftOnRoute(i, qx, qy)
		end
	end
	if timed then
		Travel.Update(cont, px, py, true, i, qx, qy)
	else
		Travel.Follow()
	end
	-- the yards left: along the route from the player's place on it, else
	-- straight to a place on this continent
	if route and (i or d.cont == cont) then
		if not remaining or remaining <= 0 then
			remaining = Dist(px, py, d.x, d.y)
		end
		route.left, route.leftAt = remaining, GetTime()
	end
	return (i or d.cont == cont) and true or false
end

-- The goal's mark on the minimap (0.19.5): at its place while it lies on
-- the map, else on the edge toward it with a gold chevron outside it;
-- hidden off this continent, without a goal or with the minimap's route
-- off. In the view the tick has just set (M.mmView).
function M.GoalOnMinimap(cont, round, R, RX, RY)
	local d, g = destination, M.goalMini
	if not (d and cont and d.cont == cont and M.isEnabled and M.db.minimap) then
		if g then
			g:Hide()
			g.pointer:Hide()
			M.goalChev.on = false
			M.goalChev:Hide()
		end
		return
	end
	if not g then
		g = M.GoalMark(mm)
		g:SetFrameLevel(mm:GetFrameLevel() + 5)
		M.goalMini = g
		local chev = mm:CreateTexture(nil, "OVERLAY", nil, 4)
		chev:SetSize(20, 10)
		MelloUI.Icons.Set(chev, M.TRAIL.CHEVRON, 20)   -- (the copy for its size: MelloUI.Icons)
		chev:Hide()   -- (shown when a goal lies beyond the map: a new texture shows at once)
		chev.on = false
		M.goalChev = chev
		-- (0.25.0) the pointer under the lifted flag, its tip on the goal's spot
		g.pointer = mm:CreateTexture(nil, "OVERLAY", nil, 4)
		g.pointer:SetSize(10, 5)
		MelloUI.Icons.Set(g.pointer, M.TRAIL.CHEVRON, 10)
		g.pointer:Hide()
	end
	local gx, gy = M.MinimapOffset(d.x, d.y)
	if not (gx > -math.huge and gx < math.huge and gy > -math.huge and gy < math.huge) then
		g:Hide()
		g.pointer:Hide()
		M.goalChev.on = false
		M.goalChev:Hide()
		return
	end
	local size, chev = M.TRAIL.GOAL_MINI, M.goalChev
	local m = size / 2 + 1
	-- (0.21.3: the route drawn in, its goal popping in at this lay)
	local pop = M.DrawIn.popMini
	M.DrawIn.popMini = false
	local inside
	if round then
		inside = gx * gx + gy * gy <= (R - m) * (R - m)
	else
		inside = math.abs(gx) <= RX - m and math.abs(gy) <= RY - m
	end
	if inside then
		-- (0.25.0, the user's video: the flag hid the quest giver's "!" it stood on) the flag stands above its place,
		-- the pointer's tip on the spot: the game's own icon there stays in sight
		M.GoalLay(g, size, mm, "CENTER", gx, gy + size / 2 + 3)
		local p = g.pointer
		if p.atX ~= gx or p.atY ~= gy then
			p.atX, p.atY = gx, gy
			p:ClearAllPoints()
			p:SetPoint("BOTTOM", mm, "CENTER", gx, gy)
		end
		p:Show()
		if pop then
			M.DrawIn.PopMark(g)
		end
		if chev.on then
			chev.on = false
			chev:Hide()
		end
		return
	end
	-- beyond the map: the mark just inside its edge, the chevron outside it
	g.pointer:Hide()
	local k = M.MinimapEdge(gx, gy, round, R, RX, RY, m + 7)
	M.GoalLay(g, size, mm, "CENTER", gx * k, gy * k)
	local kc = M.MinimapEdge(gx, gy, round, R, RX, RY, 4)
	local cx, cy = gx * kc, gy * kc
	if not chev.atX or (cx - chev.atX) * (cx - chev.atX) + (cy - chev.atY) * (cy - chev.atY) >= 0.25 then
		chev.atX, chev.atY = cx, cy
		chev:ClearAllPoints()
		chev:SetPoint("CENTER", mm, "CENTER", cx, cy)
		chev:SetRotation(math.atan2(gy, gx) + math.pi / 2)   -- (the art's V points down)
	end
	if not chev.on then
		chev.on = true
		chev:Show()
	end
	if pop then
		M.DrawIn.PopMark(g, chev)
	end
end

-- A route point's offset on the minimap from the player (pixels) and its
-- distance (yards), in the view the tick sets once (M.mmView): no closure
-- made per tick. (Fields of M: this file's main chunk is near Lua's limit.)
M.mmView = { px = 0, py = 0, rotate = false, sin = 0, cos = 1, ppy = 1 }
function M.MinimapOffset(yx, yy)
	local v = M.mmView
	local dx, dy = yx - v.px, yy - v.py
	if v.rotate then
		dx, dy = dx * v.cos - dy * v.sin, dx * v.sin + dy * v.cos
	end
	return dx * v.ppy, -dy * v.ppy, math.sqrt(dx * dx + dy * dy)
end

-- The distance line under the minimap (Distance Under The Minimap: the
-- line's own switch, the route's dots there on or off; the options audit,
-- 2026-10-05): the route's length and the destination, hidden while the World
-- Marker shows them (aimed: the way has an aim here, FollowRoute; where the
-- Direction Arrow's row hid it until the row went, 2026-10-15: the marker
-- off, the line, as with the arrow off). Written only when the route's length
-- or the label changes (no string made per tick); a secret label (asked
-- first, never compared: kept as mm itself, which no label equals) every time.
function M.MinimapLine(aimed)
	local text = mm.text
	if (aimed and M.db.worldMarker) or not (route and M.isEnabled and M.db.distanceText) then
		text:Hide()
		return
	end
	local remaining = route.length or 0
	local label = DestinationLabel(destination)
	local secret = MelloUI.Safe.IsSecret(label)
	if secret or remaining ~= mm.lineLength or label ~= mm.lineLabel then
		mm.lineLength, mm.lineLabel = remaining, secret and mm or label
		text:SetText(label and (Yards(remaining) .. "  " .. label) or Yards(remaining))
	end
	text:Show()
end

--------------------------------------------------------------------------------
-- (2.1.128, Pathfinding 2.0 Beta; the user, 2026-12-22: "tracking all party members on the hud for a minute after you
-- join a party, to help you locate where the party is") Party View: for FOR seconds after joining a group (and
-- /route party), an arrow for each party member on an oval round your character, turned to where they are from the
-- way the camera looks, their name in their class's colour and how far off they are. Members in an instance, on
-- another continent or within HERE yards are left out; it fades out over its last FADE seconds, and goes when you leave
-- the group. Places read every READ seconds, laid every frame.
-- As the World Marker's: while a member's place is on the screen, the map's class circle stands over it, and the arrow
-- shows only off screen. The game gives no screen place for a unit, nor the camera's turn or tilt (the user,
-- 2026-12-29: circles "way in the sky", and "based on where you're facing, not on the camera direction"). Both are
-- worked out from the one place the game does lay on the screen, its navigation frame: where it draws the tracked
-- quest or pin, against where that is (PV.Look). With nothing tracked, a pin of our own stands in for it (PV.Put): no
-- destination (ReadWaypoint, NavIsOurs), moved until it is on the screen, taken away at the end. While that place is
-- off screen the camera is only guessed at: arrows alone, no circle.
--   M.PartyView.Show() -> bool   shown for FOR seconds (false: no party member to show, or Route off)
--------------------------------------------------------------------------------
do
	local PV = { FOR = 60, FADE = 3, READ = 0.2, HERE = 10, OVAL_X = 190, OVAL_Y = 140, ARROW = 26, rows = {},
		since = 0, until_ = 0,
		CIRCLE = 20,           -- the circle, drawn this wide
		PITCH = 16, EYE = 2,   -- the camera's look down before it is known (degrees), the height it turns about (yards)
		SETTLE = 0.15,         -- seconds the game has to lay a new pin of ours before it is read
		AGAIN = 0.5, REST = 2, TRIES = 8,   -- off screen this long: our pin moved; after TRIES moves in a row, every REST
		LEAVING = 0.38,        -- our pin this far from the middle (share of the screen): moved on before it is off it
		CLOSE = 12,            -- our pin this near (yards): moved on
		OVER = 3,              -- the circle this many yards over the member's ground
		NEAR = 2,              -- nearer to the camera than this (yards): off screen
		FOLLOW = 8, JUMP = 60 }   -- a member's place eased this much a second; a longer way (yards) at once
	M.PartyView = PV

	local function Row(i)
		local r = PV.rows[i]
		if r then
			return r
		end
		r = CreateFrame("Frame", nil, PV.frame)
		r:SetSize(PV.ARROW, PV.ARROW)
		r.arrow = r:CreateTexture(nil, "ARTWORK")
		r.arrow:SetSize(PV.ARROW, PV.ARROW)
		r.arrow:SetPoint("CENTER")
		Travel.PlayerArrow(r.arrow, PV.ARROW)
		r.circle = r:CreateTexture(nil, "ARTWORK")
		r.circle:SetSize(PV.CIRCLE, PV.CIRCLE)
		r.circle:SetPoint("CENTER")
		r.circle:Hide()
		r.off = true
		r.name = r:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
		RouteFont.Style(r.name, "fontText", _G.GameFontHighlightSmall)
		r.name:SetPoint("TOP", r, "BOTTOM", 0, -1)
		r.far = r:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormalSmall")
		RouteFont.Style(r.far, "fontChat", _G.GameFontNormalSmall)
		r.far:SetPoint("TOP", r.name, "BOTTOM", 0, -1)
		PV.rows[i] = r
		return r
	end

	-- the camera's distance behind you and its field of view (as Beacon.FootDrop's: across the screen's width)
	function PV.Camera()
		local okZ, zoom = pcall(_G.GetCameraZoom)
		zoom = okZ and tonumber(Plain(zoom)) or Beacon.FOOT_ZOOM
		local okF, fov = pcall(C_CVar.GetCVar, "cameraFov")
		fov = okF and tonumber(fov) or 90
		PV.zoom, PV.tan = math.max(0, zoom), math.tan(math.rad(fov) / 2)
	end

	local function Turned(a)
		return (a + math.pi) % (2 * math.pi) - math.pi
	end

	-- where on the screen a place `right` and `ahead` of you as the camera looks (yards) lies, from the middle of a
	-- `w` x `h` screen, and whether it is off it or behind the camera (`wasOff`: the World Marker's buffer at the edge)
	function PV.Spot(right, ahead, w, h, wasOff)
		local sin, cos = math.sin(PV.pitch), math.cos(PV.pitch)
		local up = PV.OVER - PV.EYE
		local depth = ahead * cos - up * sin + PV.zoom
		if depth < PV.NEAR then
			return true
		end
		local k = w / 2 / (PV.tan * depth)
		local x, y = right * k, (ahead * sin + up * cos) * k
		local edge = 0.5 - (wasOff and Beacon.EDGE_BACK or EDGE_MARGIN)
		if math.abs(x) > edge * w or math.abs(y) > edge * h then
			return true
		end
		return false, x, y
	end

	-- the camera's turn and tilt from where the game draws the tracked place: `flat` yards off you and `far` as the
	-- game measures it (its height), at X, Y (its screen place from the middle, as shares of its depth). The place, seen
	-- from the point the camera turns about, is as far off as it is: that gives its depth, and then its angles. Above
	-- or below you, before or behind: the one whose tilt is nearest the last known. -> right of the camera's look
	-- (radians), tilt; nil: none fits
	function PV.Solve(flat, far, X, Y)
		local rise = far and far > flat + 0.5 and math.sqrt(far * far - flat * flat) or 0
		if rise < 3 + flat * 0.02 then
			rise = 0
		end
		local best, turn, tilt
		for side = -1, rise > 0 and 1 or -1, 2 do
			local up = side * rise - PV.EYE
			local q = 1 + X * X + Y * Y
			local under = PV.zoom * PV.zoom - q * (PV.zoom * PV.zoom - flat * flat - up * up)
			local depth = under >= 0 and (PV.zoom + math.sqrt(under)) / q or 0
			local ahead2 = flat * flat - X * X * depth * depth
			if depth >= PV.NEAR and ahead2 >= 0 then
				for way = -1, 1, 2 do
					local ahead = way * math.sqrt(ahead2)
					local p = Turned(math.atan2(Y * depth, depth - PV.zoom) - math.atan2(up, ahead))
					local miss = math.abs(p - PV.pitch)
					if p > -1.2 and p < 1.56 and (not best or miss < best) then
						best, turn, tilt = miss, math.atan2(X * depth, ahead), p
					end
				end
			end
		end
		return turn, tilt
	end

	-- the way the camera looks (radians, as GetPlayerFacing's), and whether that is known: PV.pitch is its tilt then.
	-- Not known (nothing to go by, or it is off screen): your facing, turned to the side the game has the place on
	function PV.Look(px, py, facing)
		local ref = PV.ref
		local now = GetTime()
		if now < (PV.readAt or 0) and PV.sureAt and now - PV.sureAt < 2 * PV.SETTLE then
			return PV.sure + PV.rate * (now - PV.sureAt), true   -- (our pin just moved on: turning on as last seen)
		end
		local nav = ref and now >= (PV.readAt or 0) and NavFrame() or nil
		if not nav then
			return facing, false
		end
		local okC, x, y = pcall(nav.GetCenter, nav)
		local off, fx, fy = ScreenPlace(nav, okC and Plain(x) or nil, okC and Plain(y) or nil)
		if off == nil then
			return facing, false
		end
		local okW, clamped = pcall(C_Navigation.WasClampedToScreen)
		off = off or (okW and Plain(clamped) == true)
		local _, _, w, h = Beacon.Area()
		local dx, dy = ref.x - px, ref.y - py
		local bearing = math.atan2(-dx, -dy)
		if not off then
			PV.offAt, PV.tries = nil, 0
			local flat, far = math.sqrt(dx * dx + dy * dy), Beacon.Distance()
			-- (the game leads to another place than the quest's own, a door or a boat on the way: nothing to go by)
			local same = not far or (far > flat - 5 and far < flat * 1.3 + 60)
			local turn, tilt
			if same then
				turn, tilt = PV.Solve(flat, far, (fx - 0.5) * 2 * PV.tan, (fy - 0.5) * 2 * PV.tan * h / w)
			end
			if turn then
				PV.pitch = tilt
				local yaw, since = bearing + turn, now - (PV.sureAt or 0)
				if since > 0 then
					PV.rate = since < 0.1 and Turned(yaw - PV.sure) / since or 0   -- (how fast it turns)
				end
				PV.sure, PV.sureAt = yaw, now
				PV.leaving = math.abs(fx - 0.5) > PV.LEAVING or math.abs(fy - 0.5) > PV.LEAVING
				return PV.sure, true
			end
			return facing, false
		end
		PV.offAt = PV.offAt or now
		local least = math.atan(PV.tan) + 0.17
		local side = fx < 0.5 and -1 or 1
		if math.abs(fy - 0.5) > math.abs(fx - 0.5) then
			local top = fy > 0.5
			PV.edge = top and "top" or "bottom"
			if (math.abs(Turned(facing - bearing)) < least) == top then
				return facing, false
			end
			return top and bearing or bearing + side * 2.1, false
		end
		PV.edge = "side"
		if Turned(facing - bearing) * side > least then
			return facing, false
		end
		return bearing + side * least, false
	end

	-- our own pin is this map point
	function PV.IsPlace(cont, x, y)
		local m = PV.mine
		return m ~= nil and cont ~= nil and m.cont == cont and Dist(m.x, m.y, x, y) < 5
	end

	local function Mine(m)
		PV.mine = m
		if type(MelloUI.db) == "table" then
			MelloUI.db.routePartyPin = m
		end
		UpdateMarker()   -- (the game's own marker hidden over it, or back)
		if not marker then
			FadeGameMarker(m ~= nil)
		end
	end

	-- our pin put up ahead of the camera, as far as its tilt leaves the ground on the screen
	function PV.Put(cont, px, py, yaw)
		if MelloUI.Safe.HeldPin() or MelloUI.Safe.PinNeedsFrame() then
			return
		end
		local far = PV.pitch < 0.31 and 400 or PV.pitch < 0.6 and 60 or 20
		local x, y = px - math.sin(yaw) * far, py - math.cos(yaw) * far
		local mapID, mx, my = MapPointOfYards(cont, x, y)
		local before = PV.mine
		PV.offAt, PV.leaving, PV.tries = nil, false, (PV.tries or 0) + 1
		PV.putAt, PV.readAt = GetTime(), GetTime() + PV.SETTLE
		if not (mapID and mx > 0 and mx < 1 and my > 0 and my < 1) then
			return
		end
		Mine({ cont = cont, x = x, y = y })   -- (known before it is set: its USER_WAYPOINT_UPDATED reads it)
		if not MelloUI.Safe.SetPin(mapID, mx, my) then
			Mine(before)
			return
		end
		PV.ref = PV.mine
	end

	-- our pin taken away, if it is still the one up
	function PV.Unpin()
		if not PV.mine then
			return
		end
		local up = PV.IsPlace(StandIn.PinYards())
		Mine(nil)
		if up and C_Map.ClearUserWaypoint then
			pcall(C_Map.ClearUserWaypoint)
		end
	end

	-- one left from before a reload: taken away (true: it was)
	function PV.Leftover()
		local saved = not PV.mine and type(MelloUI.db) == "table" and MelloUI.db.routePartyPin
		if type(saved) ~= "table" then
			return false
		end
		local cont, x, y = StandIn.PinYards()
		if not cont then
			return false
		end
		PV.mine = saved
		local ours = PV.IsPlace(cont, x, y)
		PV.Unpin()
		return ours
	end

	-- the place to know the camera by: what the game tracks, else our own pin (never over a pin, a quest, a guide or
	-- the way to your corpse; not again this time once you take it away)
	function PV.Refer(cont, px, py)
		PV.ref = nil
		local quest, pin = SuperTrackState()
		local pc, x, y = StandIn.PinYards()
		if PV.mine and not PV.IsPlace(pc, x, y) then
			PV.taken = not (pc or quest) and Dist(PV.mine.x, PV.mine.y, px, py) > 40
			Mine(nil)
		end
		if quest then
			local mapID, mx, my = QuestObjectivePoint(quest)
			pc, x, y = nil, nil, nil
			if mapID then
				pc, x, y = ToYards(mapID, mx, my)
			end
		elseif pin == false then
			pc = nil
		end
		if pc and pc == cont and Dist(x, y, px, py) > PV.CLOSE then
			PV.ref = { x = x, y = y }
		end
		local now = GetTime()
		if now - (PV.putAt or 0) < ((PV.tries or 0) > PV.TRIES and PV.REST or PV.AGAIN) then
			return
		end
		if PV.mine then
			local lost = PV.offAt and now - PV.offAt >= PV.AGAIN - PV.SETTLE
			if lost and PV.edge ~= "side" then
				PV.pitch = math.max(0, math.min(1.2, PV.pitch + (PV.edge == "top" and 0.3 or -0.3)))
			end
			if lost or PV.leaving or not PV.ref then
				PV.Put(cont, px, py, PV.yaw or 0)
			end
			return
		end
		local any = C_SuperTrack and C_SuperTrack.IsSuperTrackingAnything
		local okA, tracking = pcall(any or tostring)
		local okD, dead = pcall(UnitIsDeadOrGhost, "player")
		if quest or StandIn.PinYards() or standIn or PV.taken or (any and okA and Plain(tracking) == true)
			or (okD and Plain(dead) == true) or (M.Guide and M.Guide.active) then
			return
		end
		PV.Put(cont, px, py, PV.yaw or 0)
	end

	-- the arrow or the circle, set on a change
	function PV.Turn(r, off)
		if r.off ~= off then
			r.off = off
			r.arrow:SetShown(off)
			r.circle:SetShown(not off)
		end
	end

	-- where each party member is: rows[i].tx, ty (yards) and their texts, or hidden
	function PV.Read()
		PV.Camera()
		local cont, px, py = PlayerYards(true)
		local shown = 0
		for i = 1, 4 do
			local unit = "party" .. i
			local r = PV.rows[i]
			local cx, x, y
			if cont and UnitExists(unit) then
				cx, x, y = M.Chase.UnitPlace(unit)
			end
			if cx == cont and cx and Dist(px, py, x, y) > PV.HERE then
				r = r or Row(i)
				if not r.on or r.cont ~= cont or Dist(r.x, r.y, x, y) > PV.JUMP then
					r.x, r.y = x, y
				end
				r.cont, r.tx, r.ty = cont, x, y
				local okN, name = pcall(UnitName, unit)
				name = okN and Plain(name) or nil
				r.name:SetText(type(name) == "string" and name or "")
				local okC, _, class = pcall(UnitClass, unit)
				class = okC and Plain(class) or nil
				local icon = class and "class_" .. class or "map_dot"
				if r.icon ~= icon then
					r.icon = icon
					MelloUI.Icons.Set(r.circle, icon, PV.CIRCLE)
				end
				local cr, cg, cb = MelloUI.Colours.Class(class)
				if cr then
					r.name:SetTextColor(cr, cg, cb)
				end
				r.far:SetText(Yards(Dist(px, py, x, y)))
				r.on = true
				shown = shown + 1
			elseif r then
				r.on = false
				r:Hide()
			end
		end
		if shown > 0 and not Travel.OnTaxi() then
			PV.Refer(cont, px, py)
		else
			PV.ref = nil
			PV.Unpin()
		end
		return shown
	end

	-- each shown member's circle over their place, or their arrow on the oval, turned from the way the camera looks
	function PV.Lay(elapsed)
		local cont, px, py = PlayerYards(true)
		if not cont then
			return
		end
		local ease = math.min(1, (elapsed or 0) * PV.FOLLOW)
		local okF, facing = pcall(GetPlayerFacing)
		facing = okF and Plain(facing) or 0
		local yaw, known = PV.Look(px, py, facing)
		PV.yaw = yaw
		local sin, cos = math.sin(yaw), math.cos(yaw)
		local al, ab, aw, ah = Beacon.Area()
		local a, b = math.min(PV.OVAL_X, aw * 0.4), math.min(PV.OVAL_Y, ah * 0.4)
		for i = 1, 4 do
			local r = PV.rows[i]
			if r and r.on and r.cont == cont then
				r.x, r.y = r.x + (r.tx - r.x) * ease, r.y + (r.ty - r.y) * ease
				local dx, dy = r.x - px, r.y - py
				local rx, ry = dx * cos - dy * sin, dx * sin + dy * cos
				local angle = math.atan2(-ry, rx)
				local off, sx, sy = true, nil, nil
				if known then
					off, sx, sy = PV.Spot(rx, -ry, aw, ah, r.off)
				end
				PV.Turn(r, off)
				if not off then
					r:ClearAllPoints()
					r:SetPoint("CENTER", UIParent, "BOTTOMLEFT", al + aw / 2 + sx, ab + ah / 2 + sy)
					r:Show()
				elseif angle > -math.huge and angle < math.huge then
					r:ClearAllPoints()
					r:SetPoint("CENTER", UIParent, "BOTTOMLEFT", al + aw / 2 + a * math.cos(angle),
						ab + ah / 2 + b * math.sin(angle))
					r.arrow:SetRotation(angle - math.pi / 2)
					r:Show()
				end
			end
		end
	end

	function PV.Step(frame, elapsed)
		local now = GetTime()
		if now >= PV.until_ or not (M.isEnabled and IsInGroup and IsInGroup()) then
			PV.Stop()
			return
		end
		PV.since = PV.since + elapsed
		if PV.since >= PV.READ then
			PV.since = 0
			PV.Read()
		end
		local left = PV.until_ - now
		frame:SetAlpha(left < PV.FADE and left / PV.FADE or 1)
		PV.Lay(elapsed)
	end

	function PV.Show()
		if not (M.isEnabled and M.db and M.db.pathfinding2) then
			return false
		end
		if not PV.frame then
			local f = CreateFrame("Frame", nil, (MelloUI.Fader and MelloUI.Fader:Host("route") or UIParent))
			f:SetAllPoints(UIParent)
			f:SetFrameStrata("LOW")
			f:EnableMouse(false)
			f:Hide()
			Perf.SetScript(f, "OnUpdate", PV.Step)
			PV.frame = f
		end
		local okF, facing = pcall(GetPlayerFacing)
		PV.yaw, PV.pitch = okF and Plain(facing) or 0, math.rad(PV.PITCH)
		PV.taken, PV.tries, PV.leaving, PV.rate = false, 0, false, 0
		PV.offAt, PV.putAt, PV.readAt, PV.sureAt = nil, nil, nil, nil
		if PV.Read() == 0 then
			PV.Stop()
			return false
		end
		PV.until_, PV.since = GetTime() + PV.FOR, 0
		PV.frame:SetAlpha(1)
		PV.Lay()
		PV.frame:Show()
		return true
	end

	function PV.Stop()
		PV.until_, PV.ref = 0, nil
		PV.Unpin()
		if PV.frame then
			PV.frame:Hide()
		end
	end

	-- GROUP_JOINED: shown once the party's places are known (a moment after joining)
	function PV.Joined()
		if M.db and M.db.partyView and M.db.pathfinding2 then
			C_Timer.After(1, PV.Show)
		end
	end
end

-- The minimap's view now (0.19.5: Route's drawing and the other modules'
-- on the minimap, one view a tick): its scale (pixels a yard), its turn, its
-- shape (round, or the square map cropped to its Width x Height:
-- MinimapPanel, 0.15.0) -- set into M.mmView for M.MinimapOffset; returns
-- round, R, RX, RY (pixels from its middle)
function M.MinimapView(px, py)
	local diameter = MinimapDiameter()
	local size = Minimap:GetWidth()
	local rotate = GetCVar("rotateMinimap") == "1"
	local sin, cos = 0, 1
	if rotate and GetPlayerFacing then
		local ok, facing = pcall(GetPlayerFacing)
		facing = ok and Plain(facing) or 0
		sin, cos = math.sin(facing), math.cos(facing)
	end
	local round = IsRoundMinimap()
	local R = size / 2 - 1
	local RX, RY = R, R
	local mp = MelloUI:GetModule("MinimapPanel")
	local shown = mp and mp.MapFrame and mp:MapFrame()
	if shown and shown ~= Minimap then
		local okS, sw, sh = pcall(shown.GetSize, shown)
		sw, sh = okS and Plain(sw) or nil, okS and Plain(sh) or nil
		if type(sw) == "number" and type(sh) == "number" then
			RX, RY = math.min(R, sw / 2 - 1), math.min(R, sh / 2 - 1)
		end
	end
	local view = M.mmView
	view.px, view.py, view.rotate, view.sin, view.cos, view.ppy = px, py, rotate, sin, cos, size / diameter
	return round, R, RX, RY
end

-- (2026-10-19, the user's video: on the move the marks stood still on the scrolling map, then jumped -- the layout
-- runs 20 times a second, the map every frame) Between two layouts the whole layer moves with the map: by the
-- player's way since the last one, in that layout's scale and turn (M.MinimapOffset), on the frames the tick skips.
-- One SetPoint pair a frame while it changes; the layout sets it back to the map (MinimapShift(0, 0)).
M.mmShift = { x = 0, y = 0 }
function M.MinimapShift(x, y)
	local s = M.mmShift
	if math.abs(x - s.x) < 0.01 and math.abs(y - s.y) < 0.01 then
		return
	end
	s.x, s.y = x, y
	mm:ClearAllPoints()
	mm:SetPoint("TOPLEFT", Minimap, "TOPLEFT", x, y)
	mm:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", x, y)
end

function M.MinimapFollow()
	local laid = M.mmView.cont
	if not laid then
		return
	end
	local cont, px, py = PlayerYards(true)
	if cont ~= laid then
		return
	end
	local ox, oy = M.MinimapOffset(px, py)
	M.MinimapShift(-ox, -oy)
end

-- How far along (gx, gy) a mark beyond the minimap stands just inside its
-- edge, `inset` pixels in: the factor of the offset (the goal's mark, the
-- objective marks' edge marks)
function M.MinimapEdge(gx, gy, round, R, RX, RY, inset)
	if round then
		return (R - inset) / math.sqrt(gx * gx + gy * gy)
	end
	local kx = gx ~= 0 and (RX - inset) / math.abs(gx) or math.huge
	local ky = gy ~= 0 and (RY - inset) / math.abs(gy) or math.huge
	return math.min(kx, ky)
end

-- The other modules' drawing on the minimap (0.19.5: the Quest List's
-- objective marks): fn(cont, round, R, RX, RY) each tick of Route's minimap
-- layer, cont nil while the player's place or the view is not known (hide
-- then); fn nil: no more (its last call, with nil, hides). The layer ticks
-- while Route has a route or a goal, or a module wants it: one minimap layer,
-- Route's (Route off: none)
M.mmClients = {}
function M.WantMinimap(owner, fn)
	local old = M.mmClients[owner]
	if old == fn then
		return
	end
	M.mmClients[owner] = fn
	if old and not fn then
		pcall(old, nil)
	end
	M.MinimapShown()
end
-- (the frame the marks hang on: shown and hidden with the layer)
function M.MinimapFrame()
	return mm
end
-- the layer shown while it has something to draw (Redraw, M.WantMinimap);
-- its tick also follows the route for the world map's drawing (FollowRoute: the
-- part ahead of the player, a new plan off the path)
function M.MinimapShown()
	if not mm then
		return
	end
	local mine = (route ~= nil or destination ~= nil)
		and (M.db.minimap or M.db.distanceText or M.db.worldMap or M.db.worldMarker)
	mm:SetShown((M.isEnabled and (mine or next(M.mmClients) ~= nil)) and true or false)
end

local mmElapsed = 0
local function MinimapTick(_, elapsed)
	mmElapsed = mmElapsed + elapsed
	if mmElapsed < 0.05 then
		M.MinimapFollow()
		return
	end
	mmElapsed = 0
	mmPainter:Begin()
	local cont, px, py = PlayerYards(true)   -- one ask a frame, shared with the marker
	local aimed = cont and FollowRoute(cont, px, py) or false
	UpdateMarker()
	-- the distance line before the dots: its own switch, with or without
	-- Route On The Minimap (where the player is not known: kept as it was)
	if cont or not (route and M.isEnabled and M.db.distanceText) then
		M.MinimapLine(aimed)
	end
	-- the view, once a tick, for Route's drawing and the other modules' (the
	-- route clipped to the part of the map that shows)
	local drawRoute = (route and M.isEnabled and M.db.minimap and cont) and true or false
	local round, R, RX, RY
	if cont and (drawRoute or next(M.mmClients) ~= nil) then
		round, R, RX, RY = M.MinimapView(px, py)
	end
	-- (the pieces laid from here at the player's place now: the layer back on the map)
	M.mmView.cont = R and cont or nil
	M.MinimapShift(0, 0)
	for _, fn in pairs(M.mmClients) do
		fn(R and cont or nil, round, R, RX, RY)
	end
	if not drawRoute then
		mmPainter:End()
		M.GoalOnMinimap(nil)
		M.LineMaybeChanged()
		return
	end
	local unit = 2.6 * (tonumber(M.db.lineWidth) or 3)
	local points = RouteAhead()
	local Offset = M.MinimapOffset
	local DI = M.DrawIn
	local budget = DI.on and DI.Budget(points) or nil
	mmPainter.popY0 = nil
	-- (2026-10-19, the user's video: the line stopped 20-40 px short of the arrow) the way from the player -- the map's
	-- middle -- to their place on the path, in the guessed style, when that lies past the player's arrow (8 px: a gap
	-- under it never shows, and the drawing stays as it was); not while the route draws in
	local first = points[1]
	if first and first[1] == cont and not budget then
		local jx, jy = Offset(first[2], first[3])
		if jx * jx + jy * jy >= 64 then
			local ax, ay, bx, by
			if round then
				ax, ay, bx, by = ClipToCircle(0, 0, jx, jy, R)
			else
				ax, ay, bx, by = ClipToSquare(0, 0, jx, jy, RX, RY)
			end
			if ax then
				mmPainter:Segment(ax, ay, bx, by, STYLE.guess, unit, "CENTER")
			end
		end
	end
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local bx2, by2, f = b[2], b[3], 1
		if budget then
			bx2, by2, f = DI.Cut(a, b, budget)
			if not bx2 then
				break
			end
		end
		if a[1] == cont and b[1] == cont and b[4] ~= "boat" and b[4] ~= "flight" and b[4] ~= "port" then
			local ax, ay = Offset(a[2], a[3])
			local bx, by = Offset(bx2, by2)
			if round then
				ax, ay, bx, by = ClipToCircle(ax, ay, bx, by, R)
			else
				ax, ay, bx, by = ClipToSquare(ax, ay, bx, by, RX, RY)
			end
			if ax then
				if budget then
					DI.Lay(mmPainter, f)
				end
				mmPainter:Segment(ax, ay, bx, by, STYLE[b[4]] or STYLE.road, unit, "CENTER")
			end
		end
		if budget then
			DI.Walked(a, b, f)
		end
	end
	mmPainter:End()
	if budget or mmPainter.headOn then
		DI.HeadOn(mmPainter, unit)
	end
	M.GoalOnMinimap(not DI.on and cont or nil, round, R, RX, RY)
	M.LineMaybeChanged()
end

Redraw = function()
	DrawWorldMap()
	-- the marker follows the destination straight away; the minimap tick
	-- that also updates it stops as soon as there is no destination
	UpdateMarker()
	if mm then
		M.MinimapShown()
		if not route then
			if mmPainter then
				mmPainter:Clear()
			end
			mm.text:Hide()
			M.GoalOnMinimap(nil)
		end
		M.LineMaybeChanged()
	end
end

--------------------------------------------------------------------------------
-- For the other modules (0.14.0, the levelling features: the Quest
-- Tracker's nearest-first order and turn-in line, the quest tooltips, the
-- Services bar): Route's one way to know where the player is and how far
-- things are. Nothing here plans a route or loads the companion.
--   Route:Where()                    the player's continent map, yards east,
--                                    yards south; nil when not known (the
--                                    game asked once a frame at most)
--   Route:WantWhere(owner, on)       the bus topic 'where' (cont, x, y; all
--                                    nil when the place is lost), fired from
--                                    Route's own half-second tick, every 4th
--                                    one, only while an owner wants it, and
--                                    only when the player moved 10 yards or
--                                    more, changed continent, or was lost or
--                                    found again (a new owner hears the next
--                                    one, as do the owners when Route comes
--                                    back on). None while Route is off.
--   Route:WorldYards(wcont, wx, wy)  world coordinates as the data gives them
--                                    (world map 0, 1 or 2991, x, y) -> cont,
--                                    x, y as Where gives them; nil if unknown
--   Route:ObjectivePlaces(questID)   the places of the quest's open
--                                    objectives, one flat list { cont, x, y,
--                                    cont, x, y, ... }, and how many; nil when
--                                    it is complete, has no data, or the
--                                    objective data is not loaded (it is
--                                    never loaded for this). Kept per quest;
--                                    after a quest log change made again only
--                                    when which objectives are open changed.
--                                    Read only: the list is Route's. nil,
--                                    nil, true ("later") when this frame's
--                                    share of new places is used up (a whole
--                                    quest log asked at once): asked again in
--                                    a later frame, it is made.
--                                    (a reused table: read it at once)
--   Route:PinnedQuest()              the quest whose game tracking Route's
--                                    own pin holds for now (the dock on the
--                                    way, a quest's own spot), else nil
--   Route:FollowedRemaining(questID) the yards left when Route follows that
--                                    quest (what FollowRoute counted this moment,
--                                    or worked out as it does: on a flight,
--                                    the minimap's tick asleep), else nil
--   Route:YardsText(d)               "240 yd" / "1.2 km", as the marker's line
--   Route:PlaceNear(wcont, wx, wy[, reach])  the named place a world point
--                                    lies at (MelloUI_PlaceData: within that
--                                    place's reach, capped by `reach`) and
--                                    how far; nil for none. Makes nothing.
--   Route:DistanceTo(c, sameFrame), M.ContinentOf, M.PlayerSide, M.SideOpen
--   (above).
-- (Fields of M, no new locals: this file's main chunk is near Lua's limit.)
--------------------------------------------------------------------------------

function M:Where()
	return PlayerYards(true)
end

M.whereWant = { owners = {}, n = 0, fired = false, cont = nil, x = 0, y = 0,
	EVERY = 4,   -- ticks (2 s)
	MOVE = 10,   -- yards
}

function M:WantWhere(owner, on)
	local w = M.whereWant
	if owner == nil then
		return
	end
	on = on and true or false
	if (w.owners[owner] or false) == on then
		return
	end
	w.owners[owner] = on or nil
	w.n = w.n + (on and 1 or -1)
	if on then
		w.fired = false
	end
end

-- (from Tick, every EVERY-th tick while someone wants it: the place the
-- breadcrumb asked for this tick, no new ask)
function M.WhereTick()
	local w = M.whereWant
	local cont, x, y = PlayerYards(true)
	if w.fired and cont == w.cont and (cont == nil or Dist(x, y, w.x, w.y) < w.MOVE) then
		return
	end
	w.fired, w.cont, w.x, w.y = true, cont, x or 0, y or 0
	MelloUI:Fire("where", cont, x, y)
end

function M:WorldYards(wcont, wx, wy)
	wcont, wx, wy = MelloUI.Safe.Number(wcont), MelloUI.Safe.Number(wx), MelloUI.Safe.Number(wy)
	if not (wcont and wx and wy) then
		return nil
	end
	return YardsOfWorld(wcont, wx, wy)
end

function M:YardsText(d)
	d = MelloUI.Safe.Number(d)
	return d and Yards(d) or nil
end

-- (for the road recorder, Modules/RouteRecorder.lua) continent yards -> a
-- map's 0..1 place, nil off that map's continent: OnMap(mapID, cont, x, y)
M.OnMap = OnMap
-- (2.1.53, the map's town marks on the minimap) a map's 0..1 place -> its continent, yards east, yards south; nil
-- for a map with no place on a continent: ToYards(mapID, x, y)
M.ToYards = ToYards
M.QuestObjectivePoint = QuestObjectivePoint   -- (2.1.63: the game's own point for a quest, for a guide's step: Guides.lua)

function M:FollowedRemaining(questID)
	local d = destination
	if not (d and d.fromQuest and questID and d.questID == questID) then
		return nil
	end
	local r = route
	-- FollowRoute's own figure, counted this moment (its tick runs 20 times a
	-- second while it follows: half a second old is a tick it skipped)
	if r and r.left and r.leftAt and not M.flight.active and GetTime() - r.leftAt < 0.5 then
		return r.left
	end
	local cont, x, y = PlayerYards(true)
	if r then
		-- else worked out as FollowRoute does, from the player's place on the
		-- route (on a flight, the tick asleep), else the planned length
		if cont then
			local i, _, _, qx, qy = PlaceOnRoute(cont, x, y)
			if i then
				local left = LeftOnRoute(i, qx, qy)
				if left and left > 0 then
					return left
				end
			end
			if cont == d.cont then
				return Dist(x, y, d.x, d.y)
			end
		end
		return r.length
	end
	if cont and cont == d.cont then
		return Dist(x, y, d.x, d.y)
	end
	return nil
end

M.logGen = 0   -- quest log changes seen (QUEST_LOG_UPDATE)

do
	local KEEP = 40      -- quests kept; past that the list starts again
	-- New places worked out in one frame (each asks the game once or twice):
	-- a quest is begun only while the frame has some left, so a whole quest
	-- log read at once (the tracker's first look) is spread over frames. A
	-- quest not begun gives nil, nil, true ("later"): asked again in a later
	-- frame it is made.
	local BUDGET = 200
	local kept = 0
	local places = {}    -- [questID] = { log, sig, n, cont, x, y, cont, x, y, ... }
	local parts = {}     -- the signature's parts, reused
	local spent, spentAt = 0, nil   -- places worked out in the frame of spentAt (GetTime)
	M.objectiveBudget = BUDGET      -- (for the tests)

	-- which objectives are open, cheaply: complete, and each one finished
	local function Signature(questID)
		local n = 1
		local okC, done = pcall(C_QuestLog.IsComplete, questID)
		parts[1] = (okC and Plain(done)) and "c" or "o"
		if C_QuestLog.GetQuestObjectives then
			local ok, list = pcall(C_QuestLog.GetQuestObjectives, questID)
			if ok and type(list) == "table" then
				for _, o in ipairs(list) do
					n = n + 1
					parts[n] = Plain(o.finished) and "1" or "0"
				end
			end
		end
		return table.concat(parts, "", 1, n)
	end

	function M:ObjectivePlaces(questID)
		questID = MelloUI.Safe.Number(questID)
		-- (2.1.39: any quest with places -- the Companion's or the player's QuestieDB's, Core/QuestSource.lua -- through
		-- the one reader; asked without decoding (QO.Has), and not at all once its places are made)
		local QO = MelloUI.QuestObjectives
		local e = questID and places[questID]
		if not (questID and (e or (QO and QO.Has(questID))) and C_QuestLog and C_QuestLog.IsComplete) then
			return nil
		end
		local sig = (not e or e.log ~= M.logGen) and Signature(questID)
		if e and sig and sig == e.sig then
			e.log = M.logGen   -- the same objectives open: the places as they were
		elseif sig then
			local now = GetTime()
			if now ~= spentAt then
				spentAt, spent = now, 0
			end
			if spent >= BUDGET then
				return nil, nil, true   -- this frame's share used: later
			end
			if not e then
				if kept >= KEEP then
					wipe(places)
					kept = 0
				end
				e = {}
				places[questID] = e
				kept = kept + 1
			end
			for i = 1, e.n or 0 do
				e[i] = nil
			end
			local n = 0
			for _, entry in ipairs(OpenObjectives(questID) or {}) do
				local wmap = entry[4]
				for i = 5, #entry - 1, 2 do
					spent = spent + 1
					local cont, x, y = YardsOfWorld(wmap, entry[i], entry[i + 1], true)
					if cont then
						e[n + 1], e[n + 2], e[n + 3] = cont, x, y
						n = n + 3
					end
				end
			end
			e.n, e.sig, e.log = n, sig, M.logGen
		end
		if e.n == 0 then
			return nil
		end
		return e, e.n / 3
	end
end

-- Route:PinnedQuest(): the quest whose game tracking Route's own map pin
-- holds for now (the dock on the way to another continent, or a quest's own
-- spot: StandIn), else nil. The game then tracks the pin; the tracker
-- still shows that quest as the one followed.
function M:PinnedQuest()
	return standIn and standIn.questID or nil
end

do
	local WIDEST = 400   -- yards: the widest reach in the data

	function M:PlaceNear(wcont, x, y, reach)
		local data = MelloUI_PlaceData
		local t = type(data) == "table" and data[wcont]
		local Num = MelloUI.Safe.Number
		x, y, reach = Num(x), Num(y), Num(reach)
		if type(t) ~= "table" or not (x and y) then
			return nil
		end
		-- the first row whose x is within the widest reach of the point, then
		-- along while x stays within it
		local lo, hi = 1, math.floor(#t / 4)
		local from = x - WIDEST
		while lo < hi do
			local mid = math.floor((lo + hi) / 2)
			if t[mid * 4 - 3] < from then
				lo = mid + 1
			else
				hi = mid
			end
		end
		local best, bestD
		local i, n = lo * 4 - 3, #t
		while i <= n do
			local px = t[i]
			if px > x + WIDEST then
				break
			end
			local r = t[i + 2]
			if reach and reach < r then
				r = reach
			end
			local dx, dy = px - x, t[i + 1] - y
			local d = dx * dx + dy * dy
			if d <= r * r and (not bestD or d < bestD) then
				best, bestD = t[i + 3], d
			end
			i = i + 4
		end
		if not best then
			return nil
		end
		return best, math.sqrt(bestD)
	end
end

-- For /route: the player's map and how Route places it (0.14.0: why a map
-- has no position, said in player words)
function M.WhereWords()
	local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
	mapID = ok and Plain(mapID) or nil
	if type(mapID) ~= "number" then
		return "your map: the game names none right now"
	end
	local okI, info = pcall(C_Map.GetMapInfo, mapID)
	info = okI and type(info) == "table" and info or nil
	local head = string.format("your map: %d %s", mapID, info and MelloUI.Safe.Text(info.name) or "(no name)")
	local okN, inside = pcall(IsInInstance)
	if okN and Plain(inside) then
		return head .. ", in an instance (Route draws in the open world only)"
	end
	local cont = ContinentOf(mapID)
	if not cont then
		return head .. ", a world map or one the game does not describe: Route can't place you on it"
	end
	local okP, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
	local px = okP and VectorXY(pos) or nil
	if not px then
		return head .. ", but the game gives no position for you on it"
	end
	if cont == mapID then
		if info and Plain(info.mapType) == MAP_CONTINENT then
			return head .. ", a continent"
		end
		return head .. ", its own continent (there is no continent above it)"
	end
	if not RectOn(mapID, cont) then
		return head .. string.format(", on continent %d, but where it lies on it is not known", cont)
	end
	return head .. string.format(", on continent %d", cont)
end

--------------------------------------------------------------------------------
-- Flight-master help (0.14.0, the levelling features; the user's picks,
-- 2026-09-26). State in M.flight (above, by the travel time).
--   The flight map (Flight Map Help): where the route flies from here,
--   "Route: fly to Sentinel Hill · about 1:16", on the map window's title
--   band (a line of ours on the window, on the soft text shade), and a small
--   mark on that flight point (one bead of the trail since 0.25.0, a gem
--   before), no bigger than the point's own button, so the
--   map's picture is never covered. Pointing at a flight point adds its
--   flight time to its tooltip, and "Your route flies here" on that one.
--   The known flight points may change at the map, so the route is planned
--   again as it opens (once routes can be priced).
--   The flight: "Flying to Sentinel Hill, about 1:16" as it takes off;
--   "Landed at Sentinel Hill (1:14)" on the ground (the Direction Arrow's
--   countdown to the landing, Landing Countdown, went with its row in the
--   widget column, 2026-10-15). The notices are
--   the on-screen notice's (its own switches). No take-off within TIMEOUT
--   seconds of the click (no money for it): nothing happens.
--   Flight times: a timed flight first (from one flight point to another,
--   timed from the click to the landing and kept with the learned paths
--   while learning is on), then the Quest List data's flight paths (their
--   path lengths at SPEED, plus 5 s), then the straight line at SPEED; a
--   flight over several legs is their sum, less 5 s at each stop.
-- Made at the first flight map (TAXIMAP_OPENED), nothing at login; driven by
-- that event, the game's own TakeTaxiNode and TaxiNodeOnButtonEnter (post-
-- hooks, set at the first flight map) and Route's half-second tick while a
-- flight is asked for or under way (the take-off and the landing). After a
-- /reload mid-flight nothing is said: its start is not known.
--------------------------------------------------------------------------------

do
	local F = M.flight
	local Safe = MelloUI.Safe
	local Clock = Travel.Clock   -- "1:16"
	F.Clock = Clock

	-- (2.1.0; the user, 2026-10-31: "Polestar takes priority") Flight Map Help on, and no other addon marking the
	-- flight on the flight map itself (MelloUI.Overlaps: Polestar's flight master highlight)
	function F.Helps()
		local O = MelloUI.Overlaps
		return M.db.flightHint and not (O and O.By("flightHelp")) or false
	end

	-- "Sentinel Hill" of "Sentinel Hill, Westfall"
	function F.Short(name)
		if type(name) ~= "string" or name == "" then
			return nil
		end
		return name:match("^%s*([^,]-)%s*,") or name
	end

	-- A flight timed before, from node a to node b (seconds), or nil
	function F.Learned(a, b)
		if not (a and b) then
			return nil
		end
		local t = live.flights[a .. ">" .. b]
		return type(t) == "number" and t or nil
	end

	-- A flight timed now: kept, half and half with an older time for the
	-- same flight (one slow take-off does not stick)
	function F.Learn(a, b, secs)
		local key = a .. ">" .. b
		local old = live.flights[key]
		if type(old) == "number" then
			secs = (old + secs) / 2
		end
		live.flights[key] = math.floor(secs * 10 + 0.5) / 10
	end

	-- Timed flights another table kept: the saved ones (`mine`: they win)
	-- or the ones that come with MelloUI
	function F.Adopt(list, mine)
		if type(list) ~= "table" then
			return
		end
		local flights = live.flights
		for key, secs in pairs(list) do
			if type(key) == "string" and type(secs) == "number" and secs > 0 and (mine or flights[key] == nil) then
				flights[key] = secs
			end
		end
	end

	-- One leg between two flight points of the open map (their records)
	function F.Leg(a, b)
		local t = F.Learned(a.id, b.id)
		if t then
			return t
		end
		local node = a.id and taxis and taxis[a.id]
		t = node and b.id and node.links[b.id]
		if type(t) == "number" then
			return t
		end
		if a.cont and a.cont == b.cont and a.x and b.x then
			return Dist(a.x, a.y, b.x, b.y) / F.SPEED + 5
		end
		return nil
	end

	-- Seconds from the flight master here to the point in `slot`, or nil
	function F.Estimate(slot)
		local from, to = F.current, F.slots[slot]
		if not (from and to) or from == to then
			return nil
		end
		local t = F.Learned(from.id, to.id)
		if t then
			return t
		end
		local numRoutes, nodeSlot = _G.GetNumRoutes, _G.TaxiGetNodeSlot
		if numRoutes and nodeSlot then
			local ok, hops = pcall(numRoutes, slot)
			hops = ok and Safe.Number(hops) or 0
			local total = hops > 0 and 0 or nil
			for h = 1, hops do
				local okA, sa = pcall(nodeSlot, slot, h, true)
				local okB, sb = pcall(nodeSlot, slot, h, false)
				sa, sb = okA and Safe.Number(sa), okB and Safe.Number(sb)
				local a, b = sa and F.slots[sa], sb and F.slots[sb]
				local secs = a and b and F.Leg(a, b)
				if not secs then
					total = nil
					break
				end
				total = total + secs
			end
			if total then
				return total - 5 * (hops - 1)
			end
		end
		return F.Leg(from, to)
	end

	-- The flight's stops in order, the last its end: { id, name, cont, x, y, at }, `at` seconds after the start (its
	-- legs' share of `secs`; none while a leg's time is not known). nil: the game does not say
	function F.Stops(slot, secs)
		local numRoutes, nodeSlot = _G.GetNumRoutes, _G.TaxiGetNodeSlot
		if not (numRoutes and nodeSlot) then
			return nil
		end
		local ok, hops = pcall(numRoutes, slot)
		hops = ok and Safe.Number(hops) or 0
		local stops, total = {}, 0
		for h = 1, hops do
			local okA, sa = pcall(nodeSlot, slot, h, true)
			local okB, sb = pcall(nodeSlot, slot, h, false)
			sa, sb = okA and Safe.Number(sa), okB and Safe.Number(sb)
			local a, b = sa and F.slots[sa], sb and F.slots[sb]
			if not (a and b) then
				return nil
			end
			local leg = total and F.Leg(a, b)
			total = leg and total + leg or nil
			local node = b.id and taxis and taxis[b.id]
			stops[h] = { id = b.id, name = F.Short(b.name) or F.Short(node and node.name) or M.Tr("a flight point"),
				cont = b.cont, x = b.x, y = b.y, at = total }
		end
		for _, s in ipairs(stops) do
			s.at = secs and total and total > 0 and s.at * secs / total or nil
		end
		return hops > 0 and stops or nil
	end

	-- the stop flight `a` reaches next, `gone` seconds after its start (default: now); nil: not known
	function F.Next(a, gone)
		local stops = a.stops
		if not stops then
			return nil
		elseif #stops == 1 then
			return 1
		end
		gone = gone or GetTime() - a.at
		for i, s in ipairs(stops) do
			if not s.at then
				return nil
			elseif s.at > gone then
				return i
			end
		end
		return #stops
	end

	-- the flight ends at stop `i` (nil: some stop on the way)
	function F.EndAt(a, i)
		local s = i and a.stops[i]
		a.cut = i or true
		a.name = s and s.name or M.Tr("the next stop")
		a.to, a.cont, a.x, a.y, a.secs = s and s.id, s and s.cont, s and s.x, s and s.y, s and s.at
	end

	-- The game's TaxiRequestEarlyLanding (its own button or the flight window's; a post-hook): down at the next stop
	function F.Early()
		local a = F.active
		if not a or a.cut then
			return
		end
		local i = F.Next(a)
		if i and i == #a.stops then
			return   -- (its end is the next stop already)
		end
		F.EndAt(a, i)
		if F.Show then
			F.Show()
		end
	end

	-- The open flight map's points by slot (node id, name, state, place in
	-- continent yards) and the one the player stands at (F.current)
	function F.ReadMap()
		F.readGen = F.openGen
		local slots = F.slots
		wipe(slots)
		F.current = nil
		local all, mapOf = C_TaxiMap and C_TaxiMap.GetAllTaxiNodes, _G.GetTaxiMapID
		if not (all and mapOf) then
			return
		end
		local okM, mapID = pcall(mapOf)
		mapID = okM and Safe.Number(mapID) or nil
		if not mapID then
			return
		end
		local ok, list = pcall(all, mapID)
		if not (ok and type(list) == "table") then
			return
		end
		for _, info in ipairs(list) do
			local slot = type(info) == "table" and Safe.Number(info.slotIndex)
			if slot then
				local px, py = VectorXY(info.position)
				local cont, x, y
				if px and py then
					cont, x, y = ToYards(mapID, px, py)
				end
				local rec = { id = Safe.Number(info.nodeID), name = Safe.Text(info.name), state = Plain(info.state), cont = cont, x = x, y = y }
				slots[slot] = rec
				if rec.state == FLIGHT_CURRENT then
					F.current = rec
				end
			end
		end
	end

	-- The flight point the route flies to from here: the end of the route's
	-- first run of flights, when this map reaches it; its slot and record
	function F.Wanted()
		local r = route
		if not (r and F.current) then
			return nil
		end
		local points, stop = r.points, nil
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			local flying = b[4] == "flight"
			if not flying and a[1] == b[1] and b[4] ~= "boat" then
				flying = Travel.LinkFlight(a, b, Dist(a[2], a[3], b[2], b[3])) ~= nil
			end
			if flying then
				stop = b
			elseif stop then
				break
			end
		end
		if not stop then
			return nil
		end
		local id = type(stop[5]) == "string" and tonumber(stop[5]:match("^T(%d+)$")) or nil
		local best, bestD
		for slot, rec in pairs(F.slots) do
			if rec.state == FLIGHT_REACHABLE then
				if id and rec.id == id then
					return slot, rec
				end
				if rec.cont == stop[1] and rec.x then
					local d = Dist(rec.x, rec.y, stop[2], stop[3])
					if d <= F.NEAR and (not bestD or d < bestD) then
						best, bestD = slot, d
					end
				end
			end
		end
		return best, best and F.slots[best]
	end

	-- The "fly to" line on the title band, made at its first use. One level
	-- over the window: above its stone, under the Flight Map Kit's band and
	-- plate (the window + 2 and + 3), so where the plate reaches into the
	-- band it covers our text shade, never the other way round
	function F.Caption(tf)
		local cap = F.caption
		if cap then
			return cap
		end
		cap = CreateFrame("Frame", nil, tf)
		cap:SetPoint("TOPLEFT", tf, "TOPLEFT", 0, 0)
		cap:SetPoint("TOPRIGHT", tf, "TOPRIGHT", 0, 0)
		cap:SetHeight(F.BAND)
		cap:SetFrameLevel((Safe.Number(tf:GetFrameLevel()) or 1) + 1)
		cap:EnableMouse(false)
		local text = cap:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlight")
		RouteFont.Style(text, "fontText", _G.GameFontHighlight)
		text:SetWordWrap(false)
		cap.text = text
		-- the text shade under it (the eye-strain rule: no text straight on
		-- the stone), kept inside the band
		if MelloUI.Shade and MelloUI.Shade.Band then
			cap.shade = TextShade.Band(cap, text, TextShade.FEATHER, TextShade.PAD_X, 2)
		end
		F.caption = cap
		Travel.Paint()   -- the marker's gold, repainted with it
		cap:Hide()
		return cap
	end

	-- Left of the game's title while that title sits on the band (the Flight
	-- Map Kit off), and no wider than the room it leaves; else (the title on
	-- the kit's plate, riding the top rail) centred under that title: the
	-- plate reaches a few units into the band, below the title's letters, so
	-- the line starts CLEAR units under them (at most LOWEST down, which
	-- keeps it on the band)
	F.CLEAR, F.LOWEST = 4, 7
	function F.PlaceCaption(tf, cap)
		local text = cap.text
		text:ClearAllPoints()
		local tl, tb, _, tt = Safe.ScreenRect(tf.TitleText or _G.TaxiFrameTitleText)
		local fl, _, _, ft = Safe.ScreenRect(tf)
		local okS, s = pcall(tf.GetEffectiveScale, tf)
		s = okS and Safe.Number(s) or nil
		if tl and fl and s and s > 0 and (tb + tt) / 2 < ft - 2 * s then
			local room = (tl - fl) / s - F.INSET - 8
			text:SetPoint("LEFT", cap, "LEFT", F.INSET, 0)
			text:SetJustifyH("LEFT")
			local okW, w = pcall(text.GetStringWidth, text)
			w = okW and Safe.Number(w) or nil
			text:SetWidth((w and room > 0 and w > room) and room or 0)
		else
			-- how far the title's letters reach below the window's top
			local reach = (tb and ft and s and s > 0) and (ft - tb) / s or 0
			local down = math.min(F.LOWEST, math.max(2, reach + F.CLEAR))
			text:SetPoint("TOP", cap, "TOP", 0, -down)
			text:SetJustifyH("CENTER")
			text:SetWidth(0)
		end
	end

	-- The mark's picture (the one look, the user's pick B of the route sheet,
	-- 0.25.0; the kit's small gem or the game's map pin before): one bead of
	-- the trail, drawn by the trail's own painter -- Route's red dot in the
	-- palette's gold ring, with the line looks (Gilded Line, Waymarks: no
	-- beads) the line's colours, a gold dot in a dark ring (M.flight.BEAD).
	-- Its ring follows a new palette (W.Paint); a new Trail Look draws it
	-- again (F.Setting)
	function F.Bead(g)
		local beads = g.beads
		beads:Begin()
		beads:Dot(0, 0, F.GEM, F.BEAD, "CENTER")
		beads:End()
	end

	-- The small bead on the wanted flight point's button, made at its first use,
	-- as a child of that button: it shows only while the map shows the button
	-- (a far point's comes and goes as paths through it are pointed at: a bead
	-- without it would lie on the picture)
	function F.Gem(slot)
		local button = _G["TaxiButton" .. slot]
		if type(button) ~= "table" or not (button.GetFrameLevel and button.IsShown) then
			if F.gem then
				F.gem:Hide()
			end
			return
		end
		local g = F.gem
		if not g then
			g = CreateFrame("Frame", nil, button)
			g:SetSize(F.GEM, F.GEM)
			g:EnableMouse(false)
			g.beads = NewPainter(g)   -- (the trail's painter on our frame: one bead)
			F.gem = g
		end
		if g:GetParent() ~= button then
			g:SetParent(button)
		end
		g:SetFrameLevel((Safe.Number(button:GetFrameLevel()) or 1) + 2)
		g:ClearAllPoints()
		g:SetPoint("CENTER", button, "CENTER", 0, 0)
		g:Show()
		F.Bead(g)   -- (each map: the Trail Look and Route's red as they are now)
		-- a gentle pulse of the whole bead, engine-driven (still under Reduce Motion)
		local anim = MelloUI.Anim
		if anim and anim.Pulse then
			F.gemPulse = anim:Pulse(g, 0.55, 1, 1.2)
		end
	end

	function F.HideHint()
		F.wanted = nil
		if F.caption then
			F.caption:Hide()
		end
		if F.gem then
			F.gem:Hide()
			if F.gemPulse and MelloUI.Anim then
				MelloUI.Anim:StopGroup(F.gemPulse)
			end
		end
	end

	-- The line and the bead (F.gem) as the route and the open map say
	function F.Hint()
		local tf = _G.TaxiFrame
		local slot, rec
		if M.isEnabled and F.Helps() and type(tf) == "table" and Safe.Call(tf, "IsShown") then
			if F.readGen ~= F.openGen then
				F.ReadMap()
			end
			slot, rec = F.Wanted()
		end
		if not slot then
			F.HideHint()
			return
		end
		F.wanted = slot
		local cap = F.Caption(tf)
		local secs = F.Estimate(slot)
		local node = rec.id and taxis and taxis[rec.id]
		local name = F.Short(rec.name) or F.Short(node and node.name) or "the flight point"
		if secs then
			cap.text:SetText(M.F("Route: fly to %s · about %s", name, Clock(secs)))
		else
			cap.text:SetText(M.F("Route: fly to %s", name))
		end
		F.PlaceCaption(tf, cap)
		cap:Show()
		F.Gem(slot)
	end

	-- the route planned again (the known flight points may have changed at
	-- this map), then the line
	function F.PlanHint()
		if not (M.isEnabled and destination) then
			return
		end
		Plan(true)
		-- (0.17.1: a search that goes on in the next frames: the line once it has ended)
		if Search.Busy() then
			Search.After(F.Hint)
		else
			F.Hint()
		end
	end

	-- TAXIMAP_OPENED, a moment later (after Route learned this map)
	function F.Opened()
		if not M.isEnabled then
			return
		end
		F.ReadMap()
		F.Hook()
		F.HideHint()
		if F.Helps() and destination then
			M:WhenReady(F.PlanHint)
		end
	end

	-- The game's TakeTaxiNode (a post-hook): the flight asked for
	function F.Took(slot)
		slot = Safe.Number(slot)
		if not (M.isEnabled and slot) then
			return
		end
		if F.readGen ~= F.openGen then
			F.ReadMap()
		end
		local to, from = F.slots[slot], F.current
		if not (to and to.state == FLIGHT_REACHABLE) then
			return
		end
		local node = to.id and taxis and taxis[to.id]
		local secs = F.Estimate(slot)
		local name = F.Short(to.name) or F.Short(node and node.name) or "the flight point"
		F.pending = { from = from and from.id, to = to.id, name = name,
			cont = to.cont, x = to.x, y = to.y, secs = secs, at = GetTime(),
			goal = name, whole = secs, stops = F.Stops(slot, secs), start = from and F.Short(from.name),
			zone = type(to.name) == "string" and to.name:match(",%s*(.-)%s*$") or nil }
	end

	-- The game's TaxiNodeOnButtonEnter (a post-hook): the flight time in the
	-- point's tooltip, and whether the route flies there
	function F.OnEnter(button)
		if not (M.isEnabled and F.Helps()) then
			return
		end
		local slot = Safe.Number(Safe.Call(button, "GetID"))
		if not slot then
			return
		end
		if F.readGen ~= F.openGen then
			F.ReadMap()
		end
		local rec = F.slots[slot]
		local tip = _G.GameTooltip
		if not (rec and rec.state == FLIGHT_REACHABLE and tip) then
			return
		end
		local secs = F.Estimate(slot)
		if not (secs or slot == F.wanted) then
			return
		end
		local P = MelloUI.Look.TipPalette()
		if secs then
			local c = P.text
			tip:AddLine(M.Tr("Flight time: about %s"):format(Clock(secs)), c[1], c[2], c[3])
		end
		if slot == F.wanted then
			local c = P.selectedTrim
			tip:AddLine(M.Tr("Your route flies here"), c[1], c[2], c[3])
		end
		tip:Show()
	end

	-- the post-hooks, once, at the first flight map
	function F.Hook()
		if F.hooked then
			return
		end
		F.hooked = true
		if type(_G.TakeTaxiNode) == "function" then
			hooksecurefunc("TakeTaxiNode", F.Took)
		end
		if type(_G.TaxiRequestEarlyLanding) == "function" then
			hooksecurefunc("TaxiRequestEarlyLanding", F.Early)
		end
		if type(_G.TaxiNodeOnButtonEnter) == "function" then
			hooksecurefunc("TaxiNodeOnButtonEnter", F.OnEnter)
		end
		-- the map closed: the line and the bead down, and the bead's pulse
		-- stopped (hidden with its button it would still count as playing)
		local tf = _G.TaxiFrame
		if type(tf) == "table" and tf.HookScript then
			Perf.HookScript(tf, "OnHide", F.HideHint)
		end
	end

	function F.TakeOff(p)
		F.active = p
		if F.Listen then
			F.Listen(true)
		end
		if F.Show then
			F.Show()
			if M.db.flightWindow then
				return   -- (the window says it)
			end
		end
		local notice = p.secs and M.Tr("Flying to %s, about %s"):format(p.name, Clock(p.secs))
			or M.Tr("Flying to %s"):format(p.name)
		M:Notify(notice, "track")
	end

	function F.Land(now)
		local a = F.active
		F.active = nil
		if F.Listen then
			F.Listen(false)
		end
		if F.Show then
			F.Show()
		end
		if not a then
			return
		end
		local took = now - a.at
		if M.db.learn and not a.cut and a.from and a.to and took >= F.SHORTEST and took <= F.LONGEST then
			F.Learn(a.from, a.to, took)
		end
		M:Notify(M.Tr("Landed at %s (%s)"):format(a.name, Clock(took)), "arrive")
	end

	-- Route's tick, while a flight is asked for or under way
	function F.Tick()
		local now = GetTime()
		local p = F.pending
		if p then
			if Travel.OnTaxi() then
				F.pending = nil
				F.TakeOff(p)
			elseif now - p.at > F.TIMEOUT then
				F.pending = nil   -- no take-off: nothing said
			end
			return
		end
		local a = F.active
		if a and not Travel.OnTaxi() then
			F.Land(now)
		elseif a and type(a.cut) == "number" and a.cut < #a.stops and now - a.at > a.secs + F.PASSED then
			F.EndAt(a, a.cut + 1)   -- (asked for too late for that stop: it lands at the one after)
			if F.Show then
				F.Show()
			end
		end
	end

	-- PLAYER_CONTROL_GAINED (listened to during a flight): landed now
	function F.ControlGained()
		if F.active and not Travel.OnTaxi() then
			F.Land(GetTime())
		end
	end

	-- Route switched off: all of it away (a flight under way is not timed)
	function F.Stop()
		F.pending, F.active = nil, nil
		if F.Listen then
			F.Listen(false)
		end
		F.HideHint()
		if F.Show then
			F.Show()
		end
	end

	-- an option changed
	function F.Setting(key)
		if key == "flightHint" then
			if F.Helps() then
				F.Hint()
			else
				F.HideHint()
			end
		elseif key == "trailLook" and F.gem then
			F.Bead(F.gem)   -- (the flight map's bead in the new look, the map open or not)
		elseif key == "flightWindow" and F.Show then
			F.Show()
		end
	end

	-- (2.1.0) another addon took the flight map's help over or gave it back: as the option moving
	MelloUI:On("overlap", function(job)
		if job == "flightHelp" and M.isEnabled and M.db then
			F.Setting("flightHint")
		end
	end, "Route: flight map help")
	MelloUI:On("language", function()
		local tf = _G.TaxiFrame
		if F.Helps() and tf and tf.IsShown and tf:IsShown() then
			F.Hint()
		end
	end, F)
end

--------------------------------------------------------------------------------
-- Saved graph
--------------------------------------------------------------------------------

-- The saved variable's pins go in at once; its paths with the graph -- now,
-- or once it is built, in their turn after what was learned before the
-- client brought them
local function AdoptSaved()
	if type(MelloUIRoutes) == "table" and not mergedSaved then
		mergedSaved = true
		local saved = MelloUIRoutes
		MergePins(saved)
		M.flight.Adopt(saved.flights, true)   -- the flights this player timed
		Build.saved = saved   -- (what the logout writes back when nothing else changed: Build.Save)
		Build.Queue(function()
			if Merge(saved) > 0 then
				BuildDocks()
			end
		end)
		local pending = Build.pending
		if not Build.ready and pending[#pending] then
			pending[#pending].adopt = true
		end
		-- (2.1.102) the last session's walk, saved as it was (never built then): made now, after the saved paths
		Build.Replay(saved.walked)
		return true
	end
	return false
end

-- The data files are let go once folded in (memory audit, 2026-09-24: the
-- roads stayed in memory twice, 7.5 MB as loaded beside the 7.2 MB graph).
-- Nothing else reads them; /route reset keeps the roads in the graph itself.
-- The graph stays across switching Route off and on, so a reset now holds
-- until the next /reload (it used to bring the baked paths back with it).
-- The baked paths (Media\RouteData.lua, a few KB) are taken off their global
-- here and their pins merged, as ever; their paths wait for the build. The
-- roads come from the companion when the build starts.
local function LoadBaked()
	if type(MelloUI_RouteData) == "table" then
		Build.baked = MelloUI_RouteData
		_G.MelloUI_RouteData = nil
		MergePins(Build.baked)
		M.flight.Adopt(Build.baked.flights, false)
	end
end

--------------------------------------------------------------------------------
-- Building the graph
--
-- (user, 2026-09-24: the road graph is built on the first route request, a
-- little each frame so no frame hitches, not at login) The traced
-- roads are some 18,000 points, 7 MB as a graph, and were merged at every
-- login with Route on, a quarter of a second, whether the session routed
-- or not. Now the first thing that needs them -- a route to plan, places to
-- price, a quest tracked (its objective places come in the same companion)
-- -- loads MelloUI_Companion and starts the build: the roads, the baked
-- paths, then what was learned meanwhile, in the order they always went in
-- (so the graph comes out the same), BUDGET milliseconds a frame (more while
-- something waits for it: Build.BUDGET_WAITED). Until it is whole no route
-- is planned; the first one appears when it is, with its notice, and the
-- marker points straight at the place meanwhile.
-- Without the companion the graph is built from the learned paths alone.
--------------------------------------------------------------------------------

do
	local BUDGET = 2       -- ms of building a frame
	-- (0.21.3) ... while a route or a price waits for it (Build.told: "Loading
	-- navigation..."; the user's /reload, 2026-10-13)
	Build.BUDGET_WAITED = 4
	local RETRY = 5        -- seconds before the companion is asked again after a load the game refused just then
	local TRIES = 3        -- ... this often at most, out of combat and instances; then the graph is built without the roads
	local builder = CreateFrame("Frame")   -- its OnUpdate builds, shown while it does
	builder:Hide()
	-- Where the build is (one table: the main chunk is near its 200 locals):
	-- the part next (0 the roads, 1 the baked paths, 2 what was learned
	-- meanwhile and the side pieces) and how many of Build.pending were made; the companion asked
	-- how often, whether a new try is awaited (a timer or the end of a fight
	-- asks again, nothing else), and whether LoadAddOn runs now (its
	-- ADDON_LOADED runs other code first)
	local at = { stage = 0, applied = 0, tries = 0, waiting = false, loading = false }

	-- The try awaited: the graph is still wanted (a load is only tried when
	-- it is), so the build goes on as if asked now; with Route switched off
	-- meanwhile it waits for the next ask (Route off never loads the data)
	at.Again = function()
		builder:UnregisterAllEvents()
		at.waiting = false
		if M.isEnabled then
			Build.Want()
		end
	end
	Perf.SetScript(builder, "OnEvent", at.Again)

	-- The companion's data, loaded once; false while a load the game refused
	-- just then waits for another try
	local function LoadData()
		if Build.asked then
			return true
		elseif at.loading then
			return false
		end
		if MelloUI.LoadCompanion then
			at.loading = true
			local ok, why, later = MelloUI:LoadCompanion()
			at.loading = false
			if not ok and later then
				at.waiting = true
				-- A fight or an instance is the likely reason the game said no
				-- (review, 2026-09-24: three tries ten seconds apart ran out
				-- inside one fight, and a /reload in combat then kept the
				-- roads and the objective places away for the whole session).
				-- Not counted: asked again once the fight is over, or the
				-- zone changes (leaving the instance).
				local okI, inInstance = pcall(IsInInstance)
				inInstance = okI and Plain(inInstance) and true or false
				if inInstance or (InCombatLockdown and InCombatLockdown()) then
					builder:RegisterEvent("PLAYER_REGEN_ENABLED")
					if inInstance then
						builder:RegisterEvent("PLAYER_ENTERING_WORLD")
					end
					return false
				end
				at.tries = at.tries + 1
				if at.tries < TRIES then
					C_Timer.After(RETRY, at.Again)
					return false
				end
				at.waiting = false
				MelloUI:Notice("Route: the road data could not be loaded (%s); routes follow the paths you have walked until the next /reload.", why)
			end
			-- any other refusal the companion told in chat itself
		end
		Build.asked = true
		return true
	end

	-- The build, in a coroutine: each part is marked done before it runs, so
	-- one that fails is told in chat and the build goes on with the next
	local function Body()
		if at.stage == 0 then
			at.stage = 1
			-- the companion's table: its global let go now, the table itself
			-- once merged
			local roads = MelloUI_RoadData
			_G.MelloUI_RoadData = nil
			M.Ground.Set(roads)
			MergeRoads(roads)
			for cont in pairs(M.Ground.DIGS) do
				M.Ground.LayDig(cont)
			end
		end
		if at.stage == 1 then
			at.stage = 2
			local baked = Build.baked
			Build.baked = nil
			Merge(baked)
		end
		local pending = Build.pending
		local function Apply()
			while at.applied < #pending do
				local i = at.applied + 1
				at.applied = i
				local op = pending[i]
				pending[i] = false   -- let it go
				op.fn(unpack(op, 1, op.n))
				Build.Slice()
			end
		end
		Apply()
		-- (0.21.3) the road graph's side pieces (Search: Ashore); not at a
		-- logout's build, which plans no route. What was learned meanwhile
		-- after them, as later changes are.
		-- (route memory) first every node made compact, the merges done (Links); not at a logout's build either, which
		-- only writes the learned part (LearnedOnly reads both)
		if at.stage == 2 then
			at.stage = 3
			Build.cells = {}
			if not Build.closing then
				Links.Compact()
				Build.FindIslands()
				Search.BuildBuckets(Build.Slice)   -- (2.1.119: over frames, not in a search's first: Buckets)
			end
		end
		Apply()
		M.Drops.Apply()   -- (2.1.128: the cliffs fallen down, climbed by no way back)
		Build.pending = {}
		Build.ready = true
	end

	local function Run(budget)
		Build.deadline = debugprofilestop() + budget
		local ok, err = coroutine.resume(Build.job)
		if not ok then
			MelloUI:Print("|cffff4040Error|r in module 'Route' (building the road graph): %s", tostring(err))
			Build.job = coroutine.create(Body)   -- the rest, without the part that failed
			return
		end
		if coroutine.status(Build.job) == "dead" then
			Build.job = nil
		end
	end

	-- The route that waited for the roads: the tracked quest's places priced,
	-- the route planned and announced
	function Build.Replan()
		ReadWaypoint()
		if Build.waiting and destination then
			Plan(true)
		end
	end

	-- A frame's share of the build. The frame after it plans what waited
	-- (the first route's search gets a frame of its own): the route that
	-- waited (Build.Replan), then what was put off until routes could price it
	-- (M:WhenReady), in the order it was asked. Each through pcall, an error
	-- told in chat: the loading line goes at the end whatever happened
	-- (review, 2026-09-28: held for the session else).
	Perf.SetScript(builder, "OnUpdate", function()
		if Build.job then
			Run(Build.told and Build.BUDGET_WAITED or BUDGET)
			if Build.loading and MelloUI.AnnounceProgress then
				MelloUI:AnnounceProgress(Build.LOADING, Build.Share())
			end
			return
		end
		builder:Hide()
		if Build.loading and MelloUI.AnnounceProgress then
			MelloUI:AnnounceProgress(Build.LOADING, Build.Share())   -- (the graph whole: BUILT)
		end
		local later = Build.later
		Build.later = nil
		if Build.closing or not M.isEnabled then
			Build.waiting = nil
			Build.Loaded()
			return
		end
		local okR, errR = pcall(Build.Replan)
		if not okR then
			MelloUI:Print("|cffff4040Error|r in module 'Route' (after the road graph was built): %s", tostring(errR))
		end
		Build.waiting = nil
		for i = 1, later and #later or 0 do
			local ok, err = pcall(later[i])
			if not ok then
				MelloUI:Print("|cffff4040Error|r in module 'Route' (after the road graph was built): %s", tostring(err))
			end
		end
		-- last: the route's own notice ("Tracking ...") has taken the
		-- loading line's place by now
		-- (0.17.1: once its search has ended, when that went on in the next
		-- frames)
		if Search.Busy() then
			Search.After(Build.Loaded)
		else
			Build.Loaded()
		end
	end)

	-- The graph is wanted: the companion loaded (once) and the build started
	function Build.Want()
		if Build.ready or Build.job or at.waiting then
			return
		end
		if not LoadData() then
			return
		end
		Build.Expect(MelloUI_RoadData)
		Build.job = coroutine.create(Body)
		builder:Show()
		-- something waited while the load was put off (a fight): said now
		-- that the roads really go in (Build.Show)
		if Build.told and not Build.loading then
			C_Timer.After(Build.LOADING_AFTER, Build.Show)
		end
	end

	-- A world map opened (MelloUI's or the game's), or a loading screen ended (Build.Soon), with Pre-load Routing on:
	-- the build started ahead of the first route, at its quiet share of a frame and with no loading line. Not in an
	-- instance (the next loading screen asks again), nor without the companion (its refusal is said when a route is
	-- asked for); in a fight, asked again a little later
	function Build.Early()
		Build.soon = nil
		if Build.ready or Build.job or at.waiting or not (M.isEnabled and M.db and M.db.preload) then
			return
		end
		if InCombatLockdown and InCombatLockdown() then
			Build.Soon()
			return
		end
		local ok, inInstance = pcall(IsInInstance)
		if ok and Plain(inInstance) then
			return
		end
		local state = MelloUI.CompanionState and MelloUI:CompanionState()
		if state == "loaded" or (type(state) == "string" and state:find("^ready")) then
			Build.Want()
		end
	end

	function M:MapOpened()
		if not Build.ready and not Build.job and M.isEnabled and M.db and M.db.preload then
			C_Timer.After(0, Build.Early)   -- (the map drawn first)
		end
	end

	-- (2.1.128, the user: a route from the Services bar or an objective, before any map was opened, still waited the
	-- whole build) a few seconds after each loading screen too, once at a time
	Build.SOON = 5   -- seconds
	function Build.Soon()
		if Build.soon or Build.ready or Build.job or not (M.isEnabled and M.db and M.db.preload) then
			return
		end
		Build.soon = true
		C_Timer.After(Build.SOON, Build.Early)
	end

	-- Whether routes can be planned; the first ask starts the build
	function Build.Ready()
		if Build.ready then
			return true
		end
		Build.Want()
		return false
	end

	-- A route asked for while the graph is built: planned once it is, with
	-- the notice of the last one that wanted one
	function Build.Wait(announce, text)
		local w = Build.waiting
		if not w then
			w = {}
			Build.waiting = w
		end
		if announce then
			w.announce, w.text = true, text
		end
		Build.Loading()
	end

	-- "Loading navigation..." (user, 2026-09-28): the first route of a
	-- session waits some 5 s for the roads to go in, and nothing on the
	-- screen said so. From the first thing that waits for them (a route to
	-- plan, places to price: Build.Wait, M:Cheapest, M:WhenReady) until the
	-- build's last frame: the line in the on-screen notice, held for as long
	-- (MelloUI:AnnounceWait: as Route's other lines, with the notice's own
	-- switches, never a sound). Only a wait longer than
	-- LOADING_AFTER says so: a build done sooner (the learned paths alone,
	-- without the companion) would flash the line. Once a session: the
	-- graph, once built, stays; a load Route was switched off during may say
	-- it again. A build nothing waits for (the breadcrumbs of a long walk)
	-- says nothing. Said only while the build runs: a load the game put off
	-- (a fight, a moment's refusal: LoadData) holds no line over the whole
	-- fight; Build.Want says it when the build starts.
	-- (1.2.0, the user 2026-10-21: "a loading type ... with a loading bar",
	-- look B) With Route's icon in its ring and a bar of how far the build
	-- is, over every window (the world map covered it): MelloUI:AnnounceWait's
	-- opts, the bar moved each frame of the build (AnnounceProgress). The
	-- build fills it to BUILT; it is full once the route that waited is
	-- planned (the route's own notice takes its place then, as ever).
	-- (English: the on-screen line translates it where it shows it, Core/Notice.lua -- never while this file loads)
	Build.LOADING = "Loading navigation..."
	Build.LOADING_AFTER = 0.3   -- seconds
	Build.BUILT = 0.95
	Build.HELD = { icon = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\page_route", share = 0 }

	-- The build's work in slices (Build.Slice: one a node or a link it
	-- handles): each of the companion's nodes unpacked, keyed, made and its
	-- slots trimmed, each link counted and made (1.2.3: MergeRoads), and every
	-- node twice more, made compact (Links.Compact) and
	-- walked for the side pieces; what was baked or
	-- learned is too little to count. From the packed strings' lengths, not
	-- a pass over the roads.
	function Build.Expect(roads)
		local nodes, work = 0, 0
		local graphs = type(roads) == "table" and roads.graphs
		for _, g in pairs(type(graphs) == "table" and graphs or {}) do
			if type(g) == "table" then
				local n, l = 0, 0
				if g.packed and type(g.nodes) == "table" and type(g.links) == "table" then
					for _, s in ipairs(g.nodes) do
						n = n + #s
					end
					for _, s in ipairs(g.links) do
						l = l + #s
					end
					n, l = n / 6, l / 8   -- (3 + 3 characters a node, 3 + 3 + 2 a link: MergeRoads)
					work = work + 4 * n + 2 * l
				elseif type(g.nodes) == "table" and type(g.links) == "table" then
					n, l = #g.nodes / 2, #g.links / 3
					work = work + 3 * n + 2 * l
				else
					for _ in pairs(g) do
						n = n + 1
					end
					work = work + 2 * n
				end
				nodes = nodes + n
			end
		end
		Build.done, Build.expected = 0, work + 2 * nodes
	end

	-- how far: the build's share of BUILT, all of it once the graph is whole
	function Build.Share()
		local e = Build.expected
		if Build.ready then
			return Build.BUILT
		elseif e <= 0 then
			return 0
		end
		local s = Build.done / e * Build.BUILT
		return s < Build.BUILT and s or Build.BUILT
	end

	function Build.Loading()
		if Build.ready or Build.told or not M.isEnabled then
			return
		end
		Build.told = true
		C_Timer.After(Build.LOADING_AFTER, Build.Show)
	end

	-- still waiting a moment later, the build running: said
	function Build.Show()
		if Build.ready or Build.loading or not (Build.told and Build.job and M.isEnabled) then
			return
		end
		Build.loading = true
		if MelloUI.AnnounceWait then
			Build.HELD.share = Build.Share()
			MelloUI:AnnounceWait(Build.LOADING, "info", Build.HELD)
		end
	end

	-- The roads are in (or Route was switched off meanwhile): the line fades
	-- while it is still the one shown
	function Build.Loaded()
		if not Build.ready then
			Build.told = nil   -- (switched off first: said again the next time)
		end
		if not Build.loading then
			return
		end
		Build.loading = false
		if Build.ready and MelloUI.AnnounceProgress then
			MelloUI:AnnounceProgress(Build.LOADING, 1)   -- (fading full)
		end
		if MelloUI.AnnounceDone then
			MelloUI:AnnounceDone(Build.LOADING)
		end
	end

	-- PLAYER_LOGOUT: the saved variable is the learned part of the whole
	-- graph, so a build under way is run to its end at once, and one never
	-- started is run now, roads and all, when there is anything to keep: a
	-- learned point on a road's cell is the road's and is not kept, so the
	-- roads decide what is written. The logout is a loading screen; the
	-- quarter second the login used to take goes there, and only in a session
	-- that never routed. Without the companion: the learned paths alone.
	function Build.Finish()
		if Build.ready then
			return
		end
		Build.closing = true
		if not Build.job then
			-- anything to keep: the baked paths, or a change other than a reset
			local keeps = Build.baked ~= nil
			for _, op in ipairs(Build.pending) do
				if op and op.fn ~= ForgetLearned then
					keeps = true
				end
			end
			if not keeps then
				return   -- nothing baked or learned (Route never on): the empty graph, as ever
			end
			builder:UnregisterAllEvents()
			at.waiting = false
			LoadData()
			Build.job = coroutine.create(Body)
		end
		while Build.job do
			Run(math.huge)
		end
		builder:Hide()
	end

	-- (0.19.8) The graph never built this session and nothing walked or flown
	-- meanwhile (the only change waiting is the saved paths' own merge): the
	-- saved paths go back as they came, with the pins and flight times as they
	-- are now -- what the whole build would give. It used to load the
	-- companion's roads and build the whole graph at logout, on every /reload
	-- (counted by the game in the reload's frame with the new login's: past
	-- its per-addon budget, the user, 2026-10-06).
	local function NothingLearned()
		if Build.ready or Build.job then
			return false
		end
		for _, op in ipairs(Build.pending) do
			if op and not op.adopt then
				return false
			end
		end
		return true
	end

	-- (2.1.102) the changes waiting for a graph never built, as data: { name, n, arguments... } in their order; a reset
	-- waiting among them (/route reset) drops the saved paths and what came before it. Nil when one has no name (it
	-- cannot wait: the whole build, as before)
	function Build.Walked()
		local walked, reset = {}, false
		for _, op in ipairs(Build.pending) do
			if op.fn == ForgetLearned then
				walked, reset = {}, true
			elseif op.adopt then
				reset = false   -- (the saved paths merged after a reset: they stand)
			else
				local name = Build.kinds[op.fn]
				if not name then
					return nil
				end
				local w = { name, op.n }
				for i = 1, op.n do
					w[i + 2] = op[i]
				end
				walked[#walked + 1] = w
			end
		end
		return walked, reset
	end

	-- the saved walk made again (Build.Learn: now, or with the build), each by its name; one unknown or malformed left
	function Build.Replay(walked)
		if type(walked) ~= "table" then
			return
		end
		for _, w in ipairs(walked) do
			local fn = type(w) == "table" and Build.fns[w[1]]
			local n = type(w) == "table" and tonumber(w[2])
			if fn and n and n >= 1 and n <= 8 and w[3] ~= nil then
				Build.Learn(fn, unpack(w, 3, n + 2))
			end
		end
	end

	function Build.Save()
		-- (Route off all session: the saved roads never adopted, OnEnable's
		-- job; taken in now, or the write below kept an empty graph and the
		-- learned roads were lost -- found with the 0.19.9 split)
		if not mergedSaved then
			AdoptSaved()
		end
		local saved = Build.saved
		if NothingLearned() then
			MelloUIRoutes = { graphs = saved and saved.graphs or {}, pins = live.pins, flights = live.flights }
			return
		end
		-- (2.1.102; sh4dd0w on Discord: "Could you also try to optimize log out time?") a walk on a graph never built
		-- this session (no route asked for): the saved paths as they came and the walk saved as it is, made at the
		-- next build -- no roads loaded and no whole graph built here (it could take most of a second)
		if not Build.ready and not Build.job then
			local walked, reset = Build.Walked()
			if walked then
				MelloUIRoutes = { graphs = (not reset and saved and saved.graphs) or {}, pins = live.pins,
					flights = live.flights, walked = #walked > 0 and walked or nil }
				return
			end
		end
		Build.Finish()
		-- (a reset this session: every continent worked out again)
		MelloUIRoutes = LearnedOnly(saved, not Build.reset and Build.touched or nil)
	end
end

--------------------------------------------------------------------------------
-- Events and lifecycle
--------------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local ticker = nil
local adoptTicker = nil

-- Pins recorded by the quest list and the services (/qlmap dock, a service
-- window) land in the store whether Route is on or off: the write at logout
-- must not go with the module's events (audit, 2026-09-22).
-- (Build.Save: the learned part of the whole graph, built first if it is not)
--------------------------------------------------------------------------------
-- Saved with Route (0.19.9, docs/plans/split-addons.md): the learned roads
-- (MelloUIRoutes) and the road recorder's records (MelloUIRoadRecords) are
-- saved in this addon's own saved variable, MelloUIRouteSaved = { version,
-- routes, records }, so the game reads and writes them only while Route is
-- loaded (unticked in the AddOns list, its file is left as it is). The code
-- keeps their old names, the globals MelloUI.toc still declares for players
-- updating from 0.19.8: at the login (once this addon's saved variable is
-- there) Saved.Take puts ours under the old names; at every logout
-- Saved.Store writes them into ours and empties the old names, so MelloUI's
-- own saved file drops them. A first login after the update has none of ours
-- yet: the old names hold MelloUI's copy, and its first logout hands it over.
-- Only as MelloUI_Route (ADDON): a world that loads this file as MelloUI's
-- keeps the old names as they are.
--------------------------------------------------------------------------------
local Saved = { mine = ADDON == "MelloUI_Route" }
M.Saved = Saved   -- (the tests')

function Saved.Take()
	local s = rawget(_G, "MelloUIRouteSaved")
	if not Saved.mine or type(s) ~= "table" or Saved.took == s then
		return
	end
	Saved.took = s
	-- ours win; the old names' copy (an older MelloUI's) only fills a gap
	if type(s.routes) == "table" then
		_G.MelloUIRoutes = s.routes
	end
	if type(s.records) == "table" then
		_G.MelloUIRoadRecords = s.records
	end
end

function Saved.Store()
	if not Saved.mine then
		return
	end
	local s = rawget(_G, "MelloUIRouteSaved")
	if type(s) ~= "table" then
		s = {}
		_G.MelloUIRouteSaved = s
	end
	s.version = 1
	local routes, records = rawget(_G, "MelloUIRoutes"), rawget(_G, "MelloUIRoadRecords")
	if type(routes) == "table" then
		s.routes = routes
	end
	if type(records) == "table" then
		s.records = records
	end
	_G.MelloUIRoutes, _G.MelloUIRoadRecords = nil, nil
end

-- (this addon's saved variable comes before its ADDON_LOADED; asked again at
-- VARIABLES_LOADED and PLAYER_LOGIN should the game bring it late)
local savedFrame = CreateFrame("Frame")
savedFrame:RegisterEvent("ADDON_LOADED")
savedFrame:RegisterEvent("VARIABLES_LOADED")
savedFrame:RegisterEvent("PLAYER_LOGIN")
Perf.SetScript(savedFrame, "OnEvent", function(self, event, name)
	if event ~= "ADDON_LOADED" or name == ADDON then
		Saved.Take()
	end
	if event == "PLAYER_LOGIN" then
		self:UnregisterAllEvents()
	end
end)

local logoutFrame = CreateFrame("Frame")
logoutFrame:RegisterEvent("PLAYER_LOGOUT")
Perf.SetScript(logoutFrame, "OnEvent", function()
	local began, built, queued = debugprofilestop(), Build.ready, #Build.pending
	local ok, err = pcall(Build.Save)
	local P = MelloUI.Perf   -- (the module: this file's Perf is its measuring scope)
	if P and P.LogoutStep then
		P.LogoutStep(string.format("Route: its learned roads saved (%s; %d changes waited)%s",
			built and "the graph built this session" or "the graph not built", queued,
			ok and "" or (" -- failed: " .. tostring(err))), debugprofilestop() - began)
	end
	-- into this addon's saved variable, the road recorder's records with them
	-- (whatever the save did: what was loaded stays rather than nothing)
	Saved.Store()
	if not ok then
		geterrorhandler()(err)
	end
end)

-- A faction chosen (a Neutral character's, 0.14.0: its rows were the ones
-- open to both factions until then): the docks and the flight points built
-- again for it, and the route planned again. Also asked at every loading
-- screen (a faction the login did not know yet); nothing when it is the same.
function M.SideChanged()
	if not M.isEnabled or M.PlayerSide() == M.builtSide then
		return
	end
	BuildDocks()
	BuildTaxis()
	discoveredAt = 0
	if destination then
		Plan(true)
	end
end

-- The flight-master help listens for the landing while a flight is under
-- way (M.flight)
function M.flight.Listen(on)
	if on then
		pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_CONTROL_GAINED")
	else
		pcall(eventFrame.UnregisterEvent, eventFrame, "PLAYER_CONTROL_GAINED")
	end
end

Perf.SetScript(eventFrame, "OnEvent", function(_, event, unit)
	if event == "PLAYER_ENTERING_WORLD" then
		last = nil
		taxiStart = nil
		Travel.Entered()   -- the travel time's login grace runs from the first one
		Build.Soon()       -- (Pre-load Routing: the roads made ready in the background)
		M.ForgetNoContinent()
		M.SideChanged()
		if M.Guide then
			M.Guide.Hook()   -- (every addon is loaded by now: the guides too; Guides.lua, absent: Route runs on)
		end
		C_Timer.After(1, function() ReadWaypoint() end)
	elseif event == "USER_WAYPOINT_UPDATED" or event == "SUPER_TRACKING_CHANGED" then
		if event == "SUPER_TRACKING_CHANGED" then
			DropPinForTrackedQuest()
		else
			MelloUI.Safe.PinChanged()   -- (2.1.117: a pin set by someone else is newer than one of ours that waits)
		end
		ReadWaypoint()
	elseif event == "GROUP_JOINED" then
		M.PartyView.Joined()
	elseif event == "NAVIGATION_DESTINATION_REACHED" then
		-- (2026-10-31) the game takes a reached pin down: a quest's stand-in is held, not dismissed
		StandIn.Reached(unit)
		if StandIn.reachedAt then
			StandIn.Update()
		end
	elseif event == "QUEST_POI_UPDATE" or event == "QUEST_LOG_UPDATE" then
		if destination and destination.fromQuest then
			poiCache[destination.questID] = nil
		end
		if event == "QUEST_LOG_UPDATE" then
			M.logGen = M.logGen + 1   -- the objective places asked again (Route:ObjectivePlaces)
		end
	elseif event == "TAXIMAP_OPENED" then
		-- The routes are known a moment after the map opens; the
		-- flight-master help reads the map after Route learned it.
		C_Timer.After(0.2, LearnFlights)
		C_Timer.After(0.2, KnownFlightsHere)
		M.flight.openGen = M.flight.openGen + 1
		M.flight.HideHint()   -- (the buttons are the last map's until it is read)
		C_Timer.After(0.25, M.flight.Opened)
	elseif event == "PLAYER_CONTROL_GAINED" then
		M.flight.ControlGained()
	elseif event == "UNIT_FACTION" or event == "NEUTRAL_FACTION_SELECT_RESULT" then
		if event ~= "UNIT_FACTION" or Plain(unit) == "player" then
			M.SideChanged()
		end
	end
end)

local tickCount = 0
local function Tick()
	if not M.isEnabled then
		return
	end
	tickCount = tickCount + 1
	Record()
	-- (2.1.119, Pathfinding 2.0 Beta) a mount's or a form's speed noted; the reminder to use it
	if tickCount % 4 == 0 then
		Travel.NoteBest()
		if destination then
			Travel.Remind()
		end
	end
	-- a flight asked for or under way (the flight-master help's countdown)
	local flight = M.flight
	if flight.pending or flight.active then
		flight.Tick()
	end
	-- the 'where' topic, while someone wants it (Route:WantWhere)
	local where = M.whereWant
	if where.n > 0 and tickCount % where.EVERY == 0 then
		M.WhereTick()
	end
	if tickCount % 2 == 0 then
		ReadWaypoint()
		M.Ports.Tick()
		M.Chase.Update()
		M.Group.Second()
		M.Stops.Tick()
		if destination then
			Plan(false)
			CheckArrival()
		end
		-- (user, 2026-09-24: nothing runs while nothing is routed) with no
		-- destination and no stand-in pin its only work was to ask where the
		-- player is, a new position table a second; what it would have
		-- concluded is kept: not on another continent
		if destination or standIn then
			StandIn.Update()
		else
			crossContinent = false
		end
	end
	if route and WorldMapFrame and WorldMapFrame:IsShown() then
		DrawWorldMap()   -- the line on the open map starts at the player (the route is kept now)
	end
end

-- (2.1.30; a player, following Polestar: "It sent me from org to UC, then I got to UC It wanted to send me to org
-- again") /route guide dump: the guide following's state (Guide.Dump), the pin report, then Route's own spot and its
-- route's legs (a continent and how it is crossed: ground, road, boat, flight), in the log's copy window
function M.GuideDump()
	MelloUI:ClearLog()
	local function Say(fmt, ...)
		MelloUI:Print(fmt, ...)
	end
	if M.Guide and M.Guide.Dump then
		local ok, err = pcall(M.Guide.Dump, Say)
		if not ok then
			Say("the guide's part failed: %s", tostring(err))
		end
	end
	M.PinReport()
	if destination then
		Say("Route's spot: %s, continent %s, map %s%s", tostring(destination.label), tostring(destination.cont),
			tostring(destination.mapID), destination.fromQuest and " (a quest)" or destination.fromWaypoint and " (the map pin)" or "")
	else
		Say("Route's spot: none")
	end
	if route and type(route.points) == "table" then
		local legs, prev = {}, nil
		for _, p in ipairs(route.points) do
			local key = tostring(p[1]) .. " " .. tostring(p[4])
			if key ~= prev then
				legs[#legs + 1] = "continent " .. key
				prev = key
			end
		end
		Say("Route's way: %s, %d points: %s", Yards(route.length or 0), #route.points, table.concat(legs, " > "))
		-- (2.1.119, Pathfinding 2.0 Beta) the next hop and which of how many
		local cont = PlayerYards()
		local hop, label, ahead, keep = StandIn.Hops(cont)
		local count = StandIn.count
		Say("Hops: %s%s; %s place(s) ahead; step %s (Pathfinding 2.0 Beta %s)",
			hop and (tostring(label) .. " (" .. tostring(hop[5]) .. ")") or "none on this continent",
			keep and ", in the air" or "", tostring(ahead or "?"),
			count and (count[1] .. "/" .. count[2]) or "-", M.db.pathfinding2 and "on" or "off")
	else
		Say("Route's way: none")
	end
	MelloUI:ShowLog("route guide dump")
end

--------------------------------------------------------------------------------
-- Coordinates typed in chat (2.1.97; the user, 2026-11-28: "is there a way where MelloUI users can type the
-- coordinates in chat and get navigated to them?", then "Yes, build it"): /way 45.2 63.8 (the zone you stand in),
-- /way Elwynn Forest 45.2 63.8 (a zone or a city by its name), the same after /route. Route goes there as to any point
-- of a map: its pin on the map, the way on the map, the minimap and the marker. A comma for the decimal point is
-- fine (45,2 63,8). TomTom's own /way stays TomTom's (Route follows its arrow already): MelloUI's /way is made at the
-- login only where no addon has one.
--------------------------------------------------------------------------------
M.Way = { zones = nil }

local function WayTr(text)
	local W = MelloUI.Widgets
	return W and W.Tr and W.Tr(text) or text
end

-- the words before the two numbers at the end, and the numbers (0 to 100); nil: not coordinates
function M.Way.Parse(text)
	text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local head, xs, ys = text:match("^(.-)%s*(%d+[%.,]?%d*)[%s,]+(%d+[%.,]?%d*)$")
	local x = xs and tonumber((xs:gsub(",", ".")))
	local y = ys and tonumber((ys:gsub(",", ".")))
	if not (x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100) then
		return nil
	end
	return head, x, y
end

-- the world's zones and cities by their names (lower case), made the first time a name is typed
function M.Way.Zones()
	if M.Way.zones then
		return M.Way.zones
	end
	local zones = {}
	local kinds = Enum and Enum.UIMapType
	if C_Map and C_Map.GetMapChildrenInfo and kinds then
		for _, root in ipairs({ 947, 1414, 1415 }) do   -- (Azeroth, Kalimdor, the Eastern Kingdoms)
			local ok, list = pcall(C_Map.GetMapChildrenInfo, root, kinds.Zone, true)
			for _, info in ipairs(ok and type(list) == "table" and list or {}) do
				local name = Plain(info.name)
				local id = Plain(info.mapID)
				if type(name) == "string" and type(id) == "number" and not zones[name:lower()] then
					zones[name:lower()] = id
				end
			end
		end
	end
	M.Way.zones = zones
	return zones
end

-- the map: the zone you stand in (no name), the zone of that name, else the only one whose name starts so
function M.Way.Map(name)
	if name == nil or name == "" then
		local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
		return ok and Plain(id) or nil
	end
	name = name:lower()
	local zones = M.Way.Zones()
	if zones[name] then
		return zones[name]
	end
	local found
	for zone, id in pairs(zones) do
		if zone:sub(1, #name) == name then
			if found and found ~= id then
				return nil
			end
			found = id
		end
	end
	return found
end

-- the way to the coordinates in `text`; false: not coordinates (the caller goes on)
function M.Way.Go(text)
	local head, x, y = M.Way.Parse(text)
	if not x then
		return false
	end
	local mapID = M.Way.Map(head)
	if not mapID then
		MelloUI:Print(WayTr("Route: no zone called \"%s\". Type its name as the map shows it, or leave it out for the zone you are in."):format(head))
		return true
	end
	M.Way.To(mapID, x, y)
	return true
end

-- the way to x, y (0 to 100) of a map: its pin, its label the zone and the numbers
function M.Way.To(mapID, x, y)
	local ok, info = pcall(C_Map.GetMapInfo, mapID)
	local zone = ok and type(info) == "table" and Plain(info.name) or nil
	local label = string.format("%s%.1f, %.1f", type(zone) == "string" and (zone .. " ") or "", x, y)
	if not M:SetDestinationTo({ mapID = mapID, x = x / 100, y = y / 100 }, label, true) then
		MelloUI:Print(WayTr("Route: those coordinates are not a place Route can go to."))
	end
end

--------------------------------------------------------------------------------
-- Coordinates in chat become links (2.1.97; the user, of a click on coordinates people post: "Yes, add it"). In a
-- chat line, a pair of map coordinates -- one with a decimal point ("45.2 63.8", "45.2, 63.8") or two of two digits
-- or more with a comma between ("45, 63"), both 0 to 100, so a count ("need 1, 2 more") or two plain numbers ("lvl 25
-- 30") stay words -- becomes a link in the palette's gold. Its map: the zone named just before the numbers ("Westfall
-- 45.2 63.8"), else the one you stand in as the line comes. A click shows the way there (M.Way.To). The game's own
-- addon links (|Haddon:...|h: LinkUtil hands their click to EventRegistry's "SetItemRef"), so they work in the game's
-- chat windows and MelloUI's Chat View alike, nothing of the game's hooked. A secret line, or one holding an escape
-- code (a link, a colour, a texture), is left as it came. Route's Clickable Coordinates In Chat switches it off.
--------------------------------------------------------------------------------
M.Way.LINK = "addon:MelloUI:way:"
M.Way.EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
	"CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_WHISPER",
	"CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
	"CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM" }

-- a pair of coordinates as chat writes them (the numbers as typed, and their separator), or nil
function M.Way.Pair(xs, sep, ys)
	local x, y = tonumber(xs), tonumber(ys)
	if not (x and y and x <= 100 and y <= 100) then
		return nil
	end
	local dotted = xs:find(".", 1, true) or ys:find(".", 1, true)
	local comma = sep:find(",", 1, true) and #xs:match("^%d+") >= 2 and #ys:match("^%d+") >= 2
	if not (dotted or comma) or sep:find(",.*,") then
		return nil
	end
	return x, y
end

-- the zone named just before the numbers (its last one to four words), else nil
function M.Way.ZoneBefore(text)
	local words = {}
	for word in text:lower():gmatch("[%a']+") do
		words[#words + 1] = word
	end
	local zones = M.Way.Zones()
	for n = math.min(4, #words), 1, -1 do
		local name = table.concat(words, " ", #words - n + 1, #words)
		if zones[name] then
			return zones[name]
		end
	end
	return nil
end

-- a chat line with its coordinates as links; nil: nothing changed
function M.Way.Linked(msg)
	if type(msg) ~= "string" or MelloUI.Safe.IsSecret(msg) or msg:find("|", 1, true) or not msg:find("%d") then
		return nil
	end
	local here
	local changed = false
	local gold = MelloUI:PaletteCode("selectedTrim")
	local out = msg:gsub("()(%d+%.?%d*)([%s,]+)(%d+%.?%d*)%f[^%d%.]", function(at, xs, sep, ys)
		if at > 1 and msg:sub(at - 1, at - 1):find("[%d%.]") then
			return nil
		end
		local x = M.Way.Pair(xs, sep, ys)
		if not x then
			return nil
		end
		local mapID = M.Way.ZoneBefore(msg:sub(1, at - 1))
		if not mapID then
			if here == nil then
				local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
				here = ok and Plain(id) or false
			end
			mapID = here or nil
		end
		if not mapID then
			return nil
		end
		changed = true
		return string.format("%s|H%s%d:%s:%s|h[%s]|h|r", gold, M.Way.LINK, mapID, xs, ys, xs .. sep .. ys)
	end)
	return changed and out or nil
end

function M.Way.Filter(_, _, msg, ...)
	local linked = M.Way.Linked(msg)
	if linked then
		return false, linked, ...
	end
	return false
end

-- a click on one (EventRegistry's "SetItemRef": the game's handler of addon links)
function M.Way.OnLink(_, link)
	if type(link) ~= "string" then
		return
	end
	local offer = link:match("^addon:MelloUI:go:(%d+)$")
	if offer then
		M.Group.Go(offer)   -- (2.1.128: a group member's destination or meeting place taken)
		return
	end
	local shared = link:match("^addon:MelloUI:rt:(%d+)$")
	if shared then
		M.Group.KeepRoute(shared)   -- (2.1.128: a route shared by a group member, saved)
		return
	end
	if link:sub(1, #M.Way.LINK) ~= M.Way.LINK then
		return
	end
	local map, xs, ys = link:sub(#M.Way.LINK + 1):match("^(%d+):([%d%.]+):([%d%.]+)$")
	local mapID, x, y = tonumber(map), tonumber(xs), tonumber(ys)
	if mapID and x and y then
		M.Way.To(mapID, x, y)
	end
end

-- the links made while Route is on and its switch is (the filters added once, taken out when off)
function M.Way.Chat(on)
	local CU = rawget(_G, "ChatFrameUtil")
	local add = CU and CU.AddMessageEventFilter or rawget(_G, "ChatFrame_AddMessageEventFilter")
	local remove = CU and CU.RemoveMessageEventFilter or rawget(_G, "ChatFrame_RemoveMessageEventFilter")
	on = on and true or false
	if on == (M.Way.chat or false) or type(add) ~= "function" or type(remove) ~= "function" then
		return
	end
	M.Way.chat = on
	for _, event in ipairs(M.Way.EVENTS) do
		pcall(on and add or remove, event, M.Way.Filter)
	end
end

function M.Way.ChatWanted()
	return (M.isEnabled and M.db and M.db.chatCoords ~= false) and true or false
end

-- /way, where no addon has one (TomTom's stays TomTom's)
function M.Way.Claim()
	local taken = false
	for key, value in pairs(_G) do
		if type(key) == "string" and type(value) == "string" and key:sub(1, 6) == "SLASH_" and value:lower() == "/way" then
			taken = true
			break
		end
	end
	if taken then
		return
	end
	SLASH_MELLOWAY1 = "/way"
	SlashCmdList.MELLOWAY = function(msg)
		if not M.Way.Go(msg) then
			MelloUI:Print(WayTr("Route: type /way 45.2 63.8 for a place on your zone's map, or /way Elwynn Forest 45.2 63.8."))
		end
	end
end

do
	local login = CreateFrame("Frame")
	login:RegisterEvent("PLAYER_LOGIN")
	login:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		M.Way.Claim()
		local ER = rawget(_G, "EventRegistry")
		if ER and ER.RegisterCallback then
			ER:RegisterCallback("SetItemRef", M.Way.OnLink, M.Way)
		end
		M.Way.Chat(M.Way.ChatWanted())
	end)
end

SLASH_MELLOROUTE1 = "/route"
SlashCmdList.MELLOROUTE = function(msg)
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if M.Way.Go(msg) then   -- (2.1.97: /route 45.2 63.8, /route <zone> 45.2 63.8)
		return
	end
	-- (2.1.128, Pathfinding 2.0 Beta) several stops (M.Stops), meeting a player halfway (M:MeetHalfway)
	local add = msg:match("^add%s+(.+)$")
	local meet = msg:match("^meet%s+(.+)$")
	if add or meet or msg == "quests" or msg == "go" or msg == "go best" or msg == "stops" or msg == "stops clear"
		or msg == "party" then
		if not M:CanChase() then
			MelloUI:Print(M.Tr("Route: this is part of Pathfinding 2.0 Beta (Route > Beta)."))
		elseif msg == "party" then
			if not M.PartyView.Show() then
				MelloUI:Print(M.Tr("Route: no party member to show (outside a dungeon, on your continent)."))
			end
		elseif add then
			local head, x, y = M.Way.Parse(add)
			local mapID = x and M.Way.Map(head)
			if mapID then
				M.Stops.Add(mapID, x / 100, y / 100)
			else
				MelloUI:Print(M.Tr("Route: type /route add 45.2 63.8, or /route add Elwynn Forest 45.2 63.8."))
			end
		elseif meet then
			if not M:MeetHalfway(meet) then
				MelloUI:Print(M.F("Route: no place known for %s. Only members of your group, and guild members who share their place, can be found.", meet))
			end
		elseif msg == "quests" then
			M.Stops.Quests()
		elseif msg == "stops" then
			M.Stops.Show()
		elseif msg == "stops clear" then
			M.Stops.Clear()
		else
			M.Stops.Go(msg == "go best")
		end
		return
	end
	-- (2.1.128, Pathfinding 2.0 Beta) /route player <name>, /route target: the way to a group or guild member (M.Chase)
	local who = msg == "target" and "target" or msg:match("^player%s+(.+)$")
	if who then
		if not M:CanChase() then
			MelloUI:Print(M.Tr("Route: the way to another player is part of Pathfinding 2.0 Beta (Route > Beta)."))
			return
		end
		if who == "target" then
			local ok, first, second = pcall(UnitName, "target", true)
			first, second = ok and Plain(first) or nil, ok and Plain(second) or nil
			if not (first and UnitIsPlayer("target") and not UnitIsUnit("target", "player")) then
				MelloUI:Print(M.Tr("Route: target a member of your group or guild first."))
				return
			end
			who = (type(second) == "string" and second ~= "") and (first .. " " .. second) or first
		end
		if not M:NavigateToPlayer(who) and not M.Group.AskFriend(who) then
			MelloUI:Print(M.F("Route: no place known for %s. Only members of your group, and guild members who share their place, can be found.", who))
		end
		return
	end
	if msg == "dots" then
		-- what the painters draw (the kit gem or the game's dot), for the copy window
		MelloUI:ClearLog()
		for _, entry in ipairs({ { "map", mapPainter }, { "minimap", mmPainter } }) do
			local painter = entry[2]
			MelloUI:Print("%s painter: %s, used=%d, frame shown=%s alpha=%s", entry[1], painter and "yes" or "no", painter and painter.used or 0,
				painter and tostring(painter.frame:IsShown()) or "-", painter and tostring(painter.frame:GetAlpha()) or "-")
			for i = 1, math.min(3, painter and painter.used or 0) do
				local dot = painter.dots[i]
				local okT, tex = pcall(dot.GetTexture, dot)
				local okC, u1, _, _, _, _, _, u2, v2 = pcall(dot.GetTexCoord, dot)
				local r, g, b = dot:GetVertexColor()
				MelloUI:Print("  dot %d: tex=%s piece=%s uv=%s..%s,%s size=%.1f alpha=%.2f rgb=%.2f %.2f %.2f shown=%s layer=%s", i,
					okT and tostring(tex) or "?", tostring(MelloUI.Kit and MelloUI.Kit.pieceNameOf and MelloUI.Kit.pieceNameOf[dot]), okC and string.format("%.2f", u1) or "?", okC and string.format("%.2f", u2) or "?",
					okC and string.format("%.2f", v2) or "?", dot:GetWidth() or 0, dot:GetAlpha() or 0, r or 0, g or 0, b or 0, tostring(dot:IsShown()), tostring(dot:GetDrawLayer()))
			end
		end
		MelloUI:Print("kit: %s", MelloUI.Kit and "yes" or "no")
		MelloUI:Print("module enabled=%s worldMap=%s minimap=%s provider=%s destination=%s route=%s (%d points) map shown=%s",
			tostring(M.isEnabled), tostring(M.db and M.db.worldMap), tostring(M.db and M.db.minimap), Provider and "yes" or "no",
			destination and (destination.label or "map pin") or "none", route and "yes" or "no", route and #route.points or 0,
			tostring(WorldMapFrame and WorldMapFrame:IsShown()))
		local okH, has = pcall(C_Map.HasUserWaypoint)
		MelloUI:Print("user waypoint=%s supertracking waypoint=%s", okH and tostring(has) or "?",
			C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint and tostring(C_SuperTrack.IsSuperTrackingUserWaypoint()) or "?")
		MelloUI:ShowLog("route dots")
	elseif msg == "guide dump" then
		M.GuideDump()   -- (2.1.30: a player's goose chases following Polestar)
	elseif msg == "stats" then
		Search.Report()   -- (2.1.119: the last searches' work, Pathfinding 2.0 Beta's measure)
	elseif msg == "stats reset" then
		Search.stats.n, Search.stats.at = 0, 0
		wipe(Search.stats.list)
		MelloUI:Print("Route: search stats cleared.")
	elseif msg == "guide" or msg == "rxp" then
		-- (the guide addons, Guides.lua: following their steps on or off; "rxp" its first name, RestedXP's alone)
		M.db.followGuide = M.db.followGuide == false
	MelloUI:Print("Following guides: %s.", MelloUI.Lang.T(M.db.followGuide and "on" or "off"))
		if M.Guide then
			M.Guide.Forget()
			M.Guide.Refresh()   -- (their spot, their steps in the Quest Tracker and their items, or all gone)
		end
	elseif msg == "zygor" then
		if M.Guide and M.Guide.DumpZygor then
			M.Guide.DumpZygor()   -- (2.1.9: what the real Zygor Guides holds, in the copy window)
		end
	elseif msg == "clear" then
		M.StopRoute()   -- (a tracked quest's route stays stopped too)
		MelloUI:Print("Route cleared.")
	elseif msg == "reset confirm" then
		-- the traced roads are not learned data: they stay, counted afresh
		-- (before the graph is built: once it is, after what came before)
		Build.Queue(ForgetLearned)
		wipe(live.flights)   -- the flight times timed go too
		MelloUIRoutes = live
		M:Clear()
		-- (user, 2026-09-24: player words, no developer tools in what players read)
		MelloUI:Print("Learned paths wiped. The paths that come with MelloUI itself come back at the next /reload.")
	elseif msg == "record" and M.Recorder then
		-- (a developer tool, in no help line: the capitals' streets walked by
		-- hand, Modules/RouteRecorder.lua)
		M.Recorder.Open()
	elseif msg == "layers" then
		-- the world map's layers, low to high, and where the route sits
		local canvas = WorldMapFrame and WorldMapFrame:IsShown() and WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas()
		if not canvas then
			MelloUI:Print("Open the world map first.")
		else
			local seen = {}
			for _, row in ipairs(CanvasLayers(canvas)) do
				local key = row[1] .. " " .. row[2] .. (row[3] and "  <- the route" or "")
				if not seen[key] then
					seen[key] = true
					print("   " .. key .. ((not row[3] and row[2] ~= "tiles" and IsArtLayer(row[2])) and "  (art: the route goes above)" or ""))
				end
			end
		end
	elseif msg == "quest" then
		local questID = TrackedQuestID()
		MelloUI:Print("Tracked quest: %s   (C_SuperTrack %s, GetSuperTrackedQuestID %s, watch index %s)", tostring(questID),
			tostring(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID ~= nil), tostring(GetSuperTrackedQuestID ~= nil),
			tostring(C_QuestLog and C_QuestLog.GetQuestIDForQuestWatchIndex ~= nil))
		local okM, playerMap = pcall(C_Map.GetBestMapForUnit, "player")
		playerMap = okM and Plain(playerMap) or nil
		print("   GetQuestsOnMap: " .. tostring(C_QuestLog and C_QuestLog.GetQuestsOnMap ~= nil) .. "   GetNextWaypoint: " .. tostring(C_QuestLog and C_QuestLog.GetNextWaypoint ~= nil) .. "   player map: " .. tostring(playerMap))
		if playerMap and C_QuestLog and C_QuestLog.GetQuestsOnMap then
			local ok, list = pcall(C_QuestLog.GetQuestsOnMap, playerMap)
			if ok and type(list) == "table" then
				print("   quests with a marker on your map: " .. #list)
				for i, info in ipairs(list) do
					if i > 6 then break end
					print(string.format("      quest %s at %.3f, %.3f", tostring(Plain(info.questID)), Plain(info.x) or -1, Plain(info.y) or -1))
				end
			else
				print("   GetQuestsOnMap failed: " .. tostring(list))
			end
		end
		if questID then
			-- (2026-10-04) the quest's lines as the game reports them, and the
			-- objective data Route has for it
			local okO, list = pcall(C_QuestLog.GetQuestObjectives, questID)
			for i, o in ipairs(okO and type(list) == "table" and list or {}) do
				print(string.format("   line %d (%s)%s: %s", i, tostring(Plain(o.type)), Plain(o.finished) and ", done" or "",
					tostring(Plain(o.text))))
			end
			for i, e in ipairs(ObjectivesOf(questID) or {}) do
				print(string.format("   data %d: kind %d, %s", i, e[1], e[2] ~= "" and e[2] or e[3]))
			end
			poiCache[questID] = nil
			local mapID, x, y = QuestObjectivePoint(questID)
			print(string.format("   objective marker: %s", mapID and string.format("map %d at %.3f, %.3f", mapID, x, y) or "none found"))
			if destination and destination.fromQuest then
				print("   following it: " .. tostring(destination.label) .. (route and "" or " (no route drawn: within 60 yards, or no route found)"))
			else
				print("   not following it" .. (destination and " (a map pin has priority)" or ""))
			end
		end
	elseif msg == "pin" then
		M.PinReport()
	elseif msg == "gamepoint" then
		-- (2.1.63) the game's own point for a followed quest, or Route's own pin (StandIn.SetGamePoint)
		local on = M.db.questOwnPin == true
		StandIn.SetGamePoint(on)
		UpdateMarker()
		MelloUI:Print(on and "World Marker: a followed quest's marker stands on the game's own point for it, its height too "
			.. "(the default). /route gamepoint again: Route's own pin."
			or "World Marker: Route's own pin stands in where the game's point for a quest seems off the ground. "
			.. "/route gamepoint again: the game's own point (the default).")
	elseif msg == "reset" then
		MelloUI:Print("This wipes every learned path. Type  /route reset confirm  to do it.")
	else
		local nodes, edges = CountNodes()
		local taxiCount, usable = 0, 0
		RefreshDiscovered()
		for id, t in pairs(taxis or {}) do
			taxiCount = taxiCount + 1
			if TaxiUsable(id, t) then usable = usable + 1 end
		end
		-- No saved paths once the game has had its time to bring them (the
		-- first 90 s) means none were saved before (a first session, learning
		-- off, a reset), so say that, not "not loaded": only while the game
		-- may still bring them is it "not yet"
		MelloUI:Print("Route: %d learned points, %d traced road points, %d links, %d docks, %d flight points (%d usable)%s.",
			nodes - tracedNodes, tracedNodes, edges, docks and #docks or 0,
			taxiCount, usable, mergedSaved and ""
				or adoptTicker and M.Tr(" (paths learned in earlier sessions: the game has not brought them yet)")
				or M.Tr(" (none saved from earlier sessions)"))
		if not Build.ready then
			-- (user, 2026-09-24) built on the first route, not at login
			print("   the road graph is built the first time a route is wanted: "
				.. (Build.job and "being built now" or string.format("not yet this session (%d learned changes waiting for it)", #Build.pending)))
		end
		if MelloUI.CompanionState then
			print("   road and quest objective data (MelloUI_Companion): " .. MelloUI:CompanionState())
		end
		local mineCount = 0
		for _ in pairs(CharFlights()) do
			mineCount = mineCount + 1
		end
		if mineCount > 0 then
			print(string.format("   flight points this character knows (from the flight masters' maps): %d", mineCount))
		elseif discovered then
			local n, sample = 0, {}
			for name in pairs(discovered.names) do
				n = n + 1
				if #sample < 4 then sample[#sample + 1] = name end
			end
			print(string.format("   no flight master opened yet; discovered flight points per the world map: %d (%s)", n, table.concat(sample, ", ")))
		else
			print("   no flight master opened yet on this character and the world map lists none: routes walk and sail until one is opened.")
		end
		-- (2.1.128) the Hearthstone's place and the jumps a route may take now (M.Ports)
		local bc, _, _, bname = M.Ports.Bind()
		local jumps = {}
		for _, j in ipairs(M.Ports.List()) do
			jumps[#jumps + 1] = string.format("%s (%d s)", j.label, j.secs)
		end
		print(string.format("   bound at: %s%s; jumps a route may take now: %s", tostring(bname or "?"),
			bc and "" or " (its place not learned yet: use your Hearthstone once, or bind again)",
			#jumps > 0 and table.concat(jumps, ", ") or "none"))
		if route then
			local roads = 0
			for _, p in ipairs(route.points) do
				if p[4] == "road" then roads = roads + 1 end
			end
			print(string.format("   current route: %s, about %d s, %d points (%d along learned paths).",
				Yards(route.length or 0), route.cost or 0, #route.points, roads))
		elseif destination then
			print("   destination set, no route found yet (other continent without a known crossing?).")
		else
			print("   no destination. Place a map pin, click a quest in the Quest List, or track a quest.")
		end
		if destination and destination.fromQuest then
			print("   following the tracked quest: " .. tostring(destination.label))
		end
		-- what is learned lives in the saved variables and is kept from one
		-- session to the next: said here as in the option's text (the reason
		-- a step was skipped only with learning on: off, it is always
		-- "learning is off", which the line already says)
		print(string.format("   learning %s: %d steps recorded this session%s; what is learned is saved and kept for your next session",
			M.db.learn and "on" or "off", recorded,
			M.db.learn and recordSkip ~= "" and (", the last one skipped: " .. recordSkip) or ""))
		do
			-- (0.14.0) the player's map and how Route places it; the flights timed
			local timed = 0
			for _ in pairs(live.flights) do
				timed = timed + 1
			end
			print("   " .. M.WhereWords())
			print(string.format("   flight times learned by timing your flights: %d", timed))
		end
		do
			-- (not before the graph is whole: the search's index would be built
			-- on half of it)
			local cont, px, py = PlayerYards()
			if cont and Build.ready then
				local near, n = NodesNear(cont, px, py, OFFROAD)
				local best = nil
				for _, d in pairs(near) do
					if not best or d < best then best = d end
				end
				local w, h = WorldSize(cont)
				print(string.format("   you: continent %d at %.0f, %.0f yards (world size %.0f x %.0f); nearest path point %s, %d within %d yd",
					cont, px, py, w, h, best and string.format("%.0f yd away", best) or "none", n, OFFROAD))
			end
		end
		if route and WorldMapFrame and WorldMapFrame:IsShown() then
			local shown = Plain(WorldMapFrame:GetMapID())
			local pts = route.points
			local a, b = pts[1], pts[#pts]
			local ax, ay = OnMap(shown, a[1], a[2], a[3])
			local bx, by = OnMap(shown, b[1], b[2], b[3])
			print(string.format("   shown map %s (continent %s): route start %s, end %s",
				tostring(shown), tostring(ContinentOf(shown)),
				ax and string.format("%.2f, %.2f", ax, ay) or "off this continent",
				bx and string.format("%.2f, %.2f", bx, by) or "off this continent"))
		end
		if mapFrame and mapPainter and mapPainter.dots[1] then
			local canvas = WorldMapFrame:GetCanvas()
			local above, top = 0, 0
			for _, child in ipairs({ canvas:GetChildren() }) do
				local lv = child:GetFrameLevel()
				if child ~= mapFrame and lv >= mapFrame:GetFrameLevel() and child:IsShown() then
					above = above + 1
				end
				if lv > top then top = lv end
			end
			local dot = mapPainter.dots[1]
			local cx, cy = dot:GetCenter()
			print(string.format("   route layer level %d (canvas %d, %d shown children at or above, highest %d); dot 1 at %s, visible %s, size %.0f, alpha %.2f",
				mapFrame:GetFrameLevel(), canvas:GetFrameLevel(), above, top,
				cx and string.format("%.0f, %.0f", cx, cy) or "nowhere", tostring(dot:IsVisible()), dot:GetWidth(), dot:GetAlpha()))
		end
		print(string.format("   world map %s, route layer %s, dots drawn %d, provider %s   |   minimap route %s",
			WorldMapFrame and WorldMapFrame:IsShown() and "open" or "closed",
			mapFrame and string.format("%dx%d", mapFrame:GetWidth(), mapFrame:GetHeight()) or "not created",
			mapPainter and mapPainter.used or 0, tostring(Provider ~= nil),
			mmPainter and tostring(mmPainter.used) or "none"))
		print("   /route clear   |   /route reset   |   /route dots")
	end
end

function M:OnInit(db)
	self.db = db
	-- (the Direction Arrow became a row of the widget column, 2026-10-03: its
	-- old place and size keys go; the row went too, 2026-10-15, its switch
	-- and Landing Countdown's with it: their saved values are dropped, never
	-- read)
	db.arrowX, db.arrowY, db.arrowScale = nil, nil, nil
	db.arrow, db.flightCountdown = nil, nil
end

-- (0.19.8) switched on after the login's PLAYER_ENTERING_WORLD (Core's
-- start-up pass over the login's first frames): that event as it came
function M:OnLoginWorld(...)
	MelloUI:ReplayWorld(eventFrame, ...)
end

function M:OnEnable(db)
	self.db = db
	LoadBaked()
	AdoptSaved()
	BuildDocks()
	BuildTaxis()
	CreateProvider()
	EnsureMinimapFrame()
	EnsureMarker()
	Beacon.HoldNavigation()   -- (2.1.63: the game's in-game navigation on while the World Marker is)
	-- (a profile brought in: the Text Shade as it says; nothing at login)
	TextShade.Apply()
	MelloUI:On("setting", TextShade.OnSetting, "Route text shade")
	-- (switched on again: the marks laid for the settings and the palette as they are now -- the text shade just
	-- above -- and the marker laid again at its next tick)
	Beacon.Art()
	Travel.Paint()
	if marker then
		marker.lastX = nil
	end
	-- (user, 2026-09-24: nothing runs while nothing is routed) the minimap
	-- tick sleeps with its frame: mm is made hidden and shown by Redraw only
	-- while there is a destination, and a hidden frame's OnUpdate never runs.
	-- Every way a destination comes or goes (the map pin, the tracked quest,
	-- SetDestinationTo for the Quest List, the Services bar and /services,
	-- arrival, /route clear, switching Route off) ends in Redraw.
	if mm and not mm.ticking then
		mm.ticking = true
		Perf.SetScript(mm, "OnUpdate", MinimapTick)
	end
	-- (2.1.50) a module that wanted the minimap layer before it was made (MelloUI's map's flight masters: the Map module
	-- comes on first) drawn from now on, not only after the next destination's Redraw
	M.MinimapShown()
	eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
	pcall(eventFrame.RegisterEvent, eventFrame, "GROUP_JOINED")
	pcall(eventFrame.RegisterEvent, eventFrame, "USER_WAYPOINT_UPDATED")
	pcall(eventFrame.RegisterEvent, eventFrame, "SUPER_TRACKING_CHANGED")
	pcall(eventFrame.RegisterEvent, eventFrame, "NAVIGATION_DESTINATION_REACHED")
	pcall(eventFrame.RegisterEvent, eventFrame, "TAXIMAP_OPENED")
	pcall(eventFrame.RegisterEvent, eventFrame, "QUEST_POI_UPDATE")
	pcall(eventFrame.RegisterEvent, eventFrame, "QUEST_LOG_UPDATE")
	-- a faction chosen (M.SideChanged): only the events this client has (a
	-- RegisterEvent of an unknown one raises), the unit's for the player alone
	pcall(eventFrame.RegisterEvent, eventFrame, "NEUTRAL_FACTION_SELECT_RESULT")
	if eventFrame.RegisterUnitEvent then
		pcall(eventFrame.RegisterUnitEvent, eventFrame, "UNIT_FACTION", "player")
	else
		pcall(eventFrame.RegisterEvent, eventFrame, "UNIT_FACTION")
	end
	if not ticker then
		ticker = C_Timer.NewTicker(0.5, Tick)
	end
	-- back on: the owners of 'where' still wanting it hear the place again
	-- at the next 4th tick, standing still or not
	M.whereWant.fired = false
	if not adoptTicker and not mergedSaved then
		local polls = 0
		adoptTicker = C_Timer.NewTicker(2, function(t)
			polls = polls + 1
			if AdoptSaved() or polls >= 45 then
				t:Cancel()
				adoptTicker = nil
			end
		end)
	end
	ReadWaypoint()
	-- A destination kept while Route was off (the same pin: ReadWaypoint has
	-- nothing new to read) is drawn now; the minimap slept until the next
	-- plan, a second or more. With none there is nothing to draw: skipped,
	-- so an idle login does no extra work.
	if destination then
		Redraw()
	end
	if M.Guide then
		M.Guide.Hook()   -- (switched on after the login: the guides hooked and read now, not at the next loading screen)
	end
	if db.pathfinding2 then
		M.Group.Start()   -- (2.1.128: the group's and friends' messages heard, Route's entries in the player menus)
	end
end

function M:OnDisable()
	eventFrame:UnregisterAllEvents()
	if ticker then
		ticker:Cancel()
		ticker = nil
	end
	M.flight.Stop()
	M.Group.Stop()
	M.PartyView.Stop()
	route = nil
	StandIn.Update()
	Redraw()
	UpdateMarker()
	Build.Loaded()   -- (a load under way: its line goes)
	if M.Guide then
		M.Guide.Refresh()   -- (a followed guide's own arrow and window back, its steps out of the Quest Tracker)
	end
	Beacon.HoldNavigation()   -- (2.1.63: the player's own in-game navigation setting back)
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	if key == "worldMarker" or key == "pathfinding2" then
		StandIn.Update()
		Beacon.HoldNavigation()   -- (2.1.63: the game's in-game navigation held or given back with it)
		if key == "pathfinding2" then
			M.Danger.Reset()
			if db.pathfinding2 then
				M.Group.Start()
			else
				M.Group.Stop()
			end
			M.Group.sent = nil
		end
	elseif key == "trailOwnColour" or key == "trailColour" then
		M.TrailRepaint()   -- (2.1.123: the trail in its new colour now, not at the next route; the redraw below)
	elseif key == "trailLook" then
		Beacon.Tint()   -- (the World Marker's light and flag in the new look; the maps' at the redraw)
	elseif key == "avoidLevels" then
		M.Danger.Reset()   -- (2.1.119: the monsters' danger built again when next wanted)
	elseif key == "shareRoute" then
		M.Group.sent = nil   -- (told again, or taken back, at the next tick)
	elseif key == "usePorts" or key == "mageTeleports" or key == "avoidTowns" then
		C_Timer.After(0, M.Replan)   -- (2.1.128: the way worked out again with the jumps or the towns as now set)
	elseif key == "chatCoords" then
		M.Way.Chat(M.Way.ChatWanted())   -- (2.1.97: coordinates in chat as links)
	elseif key == "followGuide" and M.Guide then
		-- (as /route guide: their spot, their steps in the Quest Tracker and their items, or all gone)
		M.Guide.Forget()
		M.Guide.Refresh()
	end
	M.flight.Setting(key)
	Redraw()
	if marker then
		marker.lastX = nil   -- (the marker's parts looked at again at its next tick)
	end
	UpdateMarker()
end

-- (2.1.119) the route planned again now (the monsters' danger built, Danger)
function M.Replan()
	if M.isEnabled and destination then
		Plan(true)
	end
end

MelloUI:Profile("Route", "breadcrumbs + planning tick", Tick)
MelloUI:Profile("Route", "minimap drawing", MinimapTick)
MelloUI:Profile("Route", "world map drawing", DrawWorldMap)

-- (2.1.119) the offline route bench's way in (Tools/route_bench.py, local only): only while it runs, by its global
if rawget(_G, "MELLOUI_ROUTE_BENCH") then
	M.Bench = { Build = Build, Search = Search, Graphs = function() return live.graphs end,
		FindRoute = function(...) return FindRoute(...) end, Taxis = function() return taxis end,
		Docks = function() return docks end, LearnedOnly = function(...) return LearnedOnly(...) end,
		Login = function() LoadBaked() AdoptSaved() BuildDocks() BuildTaxis() end }
end
