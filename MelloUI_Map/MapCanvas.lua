--------------------------------------------------------------------------------
-- MelloUI Map - the canvas (docs/plans/seamless-map.md, stage M0)
--
-- One world-space canvas for the whole world map. Every map the client places
-- on Azeroth (947) -- the world, the continents, the zones and the cities -- is
-- laid once in world units (the pixels of 947's art layer) by the client's own
-- C_Map.GetMapRectOnMap, read at runtime: a new client build needs no table of
-- ours. (2.1.0, qu-03) A zone the client places on no continent -- Forever's
-- Zephras Isle, on a world map of its own -- lies where MapData.isles puts it
-- (MelloUI's choice, at the world's scale): its land at every zoom, found by
-- its pieces, the maps of its world carried through it. Its art is the
-- client's own tiles by file ID
-- (C_Map.GetMapArtLayerTextures) with the explored pieces over them
-- (C_MapExplorationInfo), laid as Blizzard's map canvas lays them, cut at the
-- art's edge.
--
-- A zoom or a pan is one transform: the root's scale and its anchor. What is
-- out of view is hidden AND unanchored (the engine lays out every anchored
-- region on every frame of a move, seen or not); what comes into view is made
-- then -- nothing at login, at the first open only one frame per map -- and
-- its file loaded a few a frame, faded in. The detail follows the zoom: the
-- world's art, then the continents', then the zones' and the cities'; the
-- alphas quantized, so SetAlpha and SetShown fire on a change only.
--
--   Canvas.New(parent) -> canvas   the clipping frame (canvas.frame) and its root
--   canvas:Layout()                the places read (the first open; idempotent)
--   canvas:SetView(cx, cy, z)      the centre (world units) and the zoom (1: the
--                                  world fits the canvas); clamped
--   canvas:Glide(cx, cy, z, s, e)  there in s seconds: a zoom about the one point
--                                  both views share (MelloUI.Anim:Drive; Reduce
--                                  Motion: at once)
--   canvas:ZoomAt(x, y, notches)   the wheel: the world point under the canvas
--                                  point (x, y) stays under it (a chase in log
--                                  zoom: each notch moves its goal)
--   canvas:Hold(wx, wy, x, y)      a drag during the wheel's chase: the world
--                                  point (wx, wy) held under (x, y) as it goes on
--   canvas:Fling(vx, vy)           a drag let go at speed (canvas px a second):
--                                  the view runs on and eases out
--   canvas:Fit(mapID, s)           glide to show a whole map
--   canvas:FitBox(x0, y0, x1, y1)  the centre and zoom that show a box of world
--                                  units
--   canvas:Path(x, y) -> list      the maps under a canvas point, the world first,
--                                  by the client's own shapes (GetMapInfoAtPosition)
--   canvas:Deeper(x, y) / :Out()   the next map in, under the point / the one out
--   canvas:Point(x, y) -> wx, wy   a canvas point in world units
--   canvas:Explored()              the explored pieces read again (the event)
--   canvas:Stats() -> table        the numbers /melloperf map shows
--
-- The look (stage M2, the user's picks of 2026-10-20: C, H; then B of the
-- zoom sketch, "parchment all the way"): the world's painting is the ground at
-- every zoom; each continent's painting over it cut to its land (our mask: its
-- zones' outlines joined), its frame, painted sea and ships gone; each zone's
-- picture inside its own soft outline (our mask, made by Tools/build_map_data.py
-- from the client's tables: its pieces' hit rectangles, widened and blurred),
-- its land pieces over it; the places not explored yet drawn faint (every piece
-- from MapData, the explored ones full). The continents' art goes as the zones
-- come in; the world's stays under them. A view stays on the world's painting.
--
-- The close zoom (stage M3, the user's pick A, 2026-10-20: "does the map on
-- zoom in at a certain point change into the minimap style map?"; moved
-- 2026-10-21, the user: "do the OpenMap zoom changes, start at 20", its
-- study docs/plans/openmap-zoom-study.md): the game's own minimap ground (its
-- files, 512 px a 533-yard terrain tile, listed in MapData from each
-- continent's WDT) laid OVER the painting, which stays -- in from zoom 20
-- (where the zones' art runs out of pixels) to 0.45 by 34, rising to 0.85 by
-- 48 (where the minimap is about 1:1); every fade a smoothstep. The sea under
-- it in the minimap's own open water (the user: "i dont want to have such low
-- resolution water texture"), on the world's painting under every zone, at
-- the ground's alpha. A minimap tile out of view lets its file go.
--
-- The painted map (2.1.98; docs/plans/painted-map.md; the user, 2026-11-28: "recreate the whole map in higher
-- resolution and a newer artstyle but still be accurate", look A, then "now bring it into the MelloUI map"): each
-- continent painted from the client's own data (MapPainted, Tools/painted_map/build.py), laid on the minimap's
-- terrain-tile grid in levels (the coarsest always, the one that fits the zoom over it); the open sea's one colour
-- under the whole world; the towns the client's own minimap pictures by file ID under our masks. While it is on
-- (the layers page's "Painted map") the client's art of the painted continents (the world's, the continents', the
-- zones', the fills', the minimap ground) is out; an isle keeps its own.
--
-- Secret values: every number the client hands over is read through
-- MelloUI.Safe (Finite); a map whose place does not read plainly is not laid.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Map (MapCanvas)")
local Anim = MelloUI.Anim
local W = MelloUI.Widgets
local Finite = MelloUI.Safe.Finite
local Text = MelloUI.Safe.Text
local ScreenRect = MelloUI.Safe.ScreenRect
local ipairs, type, pcall, tostring = ipairs, type, pcall, tostring
local floor, ceil, min, max, abs = math.floor, math.ceil, math.min, math.max, math.abs
local log, exp = math.log, math.exp
local wipe = wipe

local Canvas = {}
Canvas.__index = Canvas
ns.Canvas = Canvas
local EMPTY = {}

local T = {
	WORLD = 947,
	STEP = 1.25,            -- one wheel notch
	ZOOM_RATE = 14,         -- the wheel's chase in log zoom (1/s: a notch 95 % there in about 0.2 s)
	GLIDE_SECONDS = 0.4,    -- a click's glide
	FLING_SECONDS = 0.6,    -- a let-go drag's run (outCubic: it starts at the drag's speed)
	MAX_ZOOM = 48,          -- the deepest zoom, times the whole world (where the minimap ground is about 1:1) ...
	MAX_PX = 64,            -- ... or deeper on a small canvas: canvas units per world unit (a city's art about 2.5 x its pixels)
	FIT_ROOM = 1.08,        -- a fitted map's margin
	CULL_MARGIN = 0.35,     -- the cull box: the view and this share of it round it
	CULL_EDGE = 0.1,        -- cut again when the view comes this near its edge
	CULL_ZOOM = 1.6,        -- or the zoom has changed this many times since
	LOAD_PER_FRAME = 24,    -- files set a frame
	FADE = 0.25,            -- a tile's fade in once its file is set
	QUANT = 20,             -- the alphas' steps
	-- the detail by zoom (1: the world fits): from, to. The world's painting at every zoom, the ground (the user's
	-- pick B); the continents' cut to their land in over it before their own zoom (a click into one fits its land:
	-- Kalimdor at about 1.27, the Eastern Kingdoms 1.47)
	CONT_IN = { 1.02, 1.2 },
	-- (M2) the zones in as the continents' art goes
	ZONE_IN = { 1.8, 2.8 },
	-- (M3; 2026-10-21, the user's "start at 20") the minimap's ground over the painting, which stays: to MINI_MIX
	-- over MINI_IN, then on to MINI_DEEP_MIX over MINI_DEEP
	MINI_IN = { 20, 34 },
	MINI_MIX = 0.45,
	MINI_DEEP = { 30, 48 },
	MINI_DEEP_MIX = 0.85,
	MINI_GREY = 0.35,         -- (2026-10-21, the user's pick B of the tint sketch) the ground and its water this much greyer
	-- a fill's tile this share bigger each way: no hairline between neighbours. (2026-10-21) The minimap's tiles lie
	-- edge to edge, exactly: at part strength an overlap is drawn twice, a line along every tile's edge
	FILL_SEAM = 0.004,
	-- (after M4; the user, 2026-10-20: "Caves at close zoom") the caves' rooms in over the minimap's ground
	CAVE_IN = { 28, 40 },
	CAVE_YARDS = 1600 / 3,    -- yards a terrain tile (the caves' origins are in tiles, their rooms in yards)
	CAVE_WRAP = "CLAMPTOBLACKADDITIVE",   -- a turned picture's corners past its file: clear, not its edge drawn out
	CONT_OUT = { 2.2, 3.0 },
	OUTLINES = "Interface\\AddOns\\MelloUI_Map\\Media\\Outlines\\",   -- <uiMapID>, city, <continent>
	FILLS = "Interface\\AddOns\\MelloUI_Map\\Media\\Fills\\",         -- the gaps' fills (MapFills)
	UNEXPLORED = 0.3,         -- a place not explored yet: its piece this faint (the user's pick H)
	CITY_IN = { 0.2, 0.4 },        -- a city as it fills this share of the view's width
	-- (Enum.UIMapType; 2.1.17: an orphan has no place in the world's maps -- this client's battlegrounds, each on its own
	-- instance map: MapDungeon.lua shows one as its own plan)
	MAP_TYPE = { continent = 2, zone = 3, orphan = 6 },
	-- (2.1.0; the user, 2026-11-02, the dungeon map: look B "slate") a dungeon's plan (LayoutDungeon)
	DUNGEONS = "Interface\\AddOns\\MelloUI_Map\\Media\\Dungeons\\",   -- its edge and cove art (MapDungeons)
	DUNGEON_PX = 4,           -- the closest zoom: canvas units a yard (the floor pictures' own 2 px a yard, twice)
	DUNGEON_GROUND = 0.3,     -- the instance's minimap ground, grey, this strong over the window's dark ground
	DUNGEON_EDGE = "selectedTrim",   -- the rooms' outline in the palette's gold
	DRAWN_ZOOM = 2,           -- a drawn floor's closest zoom: its art's own pixels a yard, twice (as DUNGEON_PX)
	-- (2.1.98) the painted map: its towns (the client's minimap pictures under our masks) in over this zoom; a level-0
	-- tile's pixels a terrain tile (1024 px a block of 4 x 4)
	-- (2.1.119; the user: "on the map stormwind disappears when zoomed out", "keeping it for a few more zoom levels
	-- would probably fix it", then "one more notch") three wheel notches sooner (5 / 1.25 ^ 3), whole a notch before the
	-- zoom they began at before (was 5, 8)
	TOWN_IN = { 2.56, 4 },
	PAINT_TILE_PX = 256,
	-- (2.1.104; the user: "i notice zephras isle flickering when zooming in and out, can we improve the overal map
	-- loading so that its smooth?") zooming out, a painted map keeps its sharper level until the zoom is this share of
	-- a level past the step: a zoom rocking on the step never swaps the levels back and forth
	PAINT_HOLD = 0.35,
	-- (2.1.98; the user: "can you make the wave ripplets on the map animated?") the swell's rings over the sharpest
	-- painting: three phases (Tools/painted_map/build.py's WAVE_PHASES, each ring a third of its spacing nearer the
	-- shore than the last), faded one into the next over WAVE_PERIOD seconds, each at most WAVE_ALPHA (the painting's
	-- own rings' mix); still (the first phase alone) under Reduce Motion or with Map's Animated Waves off
	WAVE_PERIOD = 4.5,
	WAVE_ALPHA = 0.45,
	-- (2.1.107; the user: "the current map fog of war does not work anymore since the map has changed, can you
	-- animate me a fog effect over unexplored areas and animate the effect once the area has been discovered"; the
	-- picks of mapfog_sketch, "C and 1": C Night, 1 Blows away) the fog over the painted map: its pictures
	-- (Tools/map_fog_art.py: night, cloud, hole), its ground's strength, its cloud layers -- each { the picture's
	-- period in world units, the periods it drifts each way a loop, the loop's seconds, its strength } (the sketch's
	-- two layers at their paces) -- and the discovery: FOG_BLOW seconds a piece, FOG_BLOW_WAIT after it shows,
	-- FOG_BLOW_NEXT between two found together; a found piece not in view within FOG_PENDING seconds goes without it;
	-- FOG_FADE the plain fade with Animated Fog off; FOG_CLEAR the hole picture's clear share (map_fog_art's HOLE_CLEAR)
	FOG = "Interface\\AddOns\\MelloUI_Map\\Media\\Fog\\",
	FOG_ALPHA = 0.88,
	FOG_CLOUDS = { { 78, 2, 1, 140, 0.34 }, { 123, -1, 1, 190, 0.24 } },
	FOG_DRIFT = "MelloUIMapFogDrift",   -- (MapFog.xml's groups, <this><layer>: their offsets and seconds the layers')
	-- (the clouds from this zoom on: farther out a continent's worth of pieces is in view, each a speck -- the dark
	-- ground alone there, a third of the textures and no loops)
	FOG_CLOUDS_FROM = 3,
	FOG_BLOW = 1.1,
	FOG_BLOW_WAIT = 0.35,
	FOG_BLOW_NEXT = 0.25,
	FOG_PENDING = 10,
	FOG_FADE = 0.5,
	FOG_CLEAR = 0.3,
}
Canvas.T = T

-- the canvases by their frame (the glide's shared step finds its canvas here)
local byFrame = setmetatable({}, { __mode = "k" })

--------------------------------------------------------------------------------
-- The places: each map's rectangle on the world, its art
--------------------------------------------------------------------------------

local C_Map = C_Map

-- a map's rectangle on `top` (0..1 there), or nil: not placed, secret, or empty
local function Rect(id, top)
	local ok, x0, x1, y0, y1 = pcall(C_Map.GetMapRectOnMap, id, top)
	if not ok then
		return nil
	end
	x0, x1, y0, y1 = Finite(x0), Finite(x1), Finite(y0), Finite(y1)
	if not (x0 and x1 and y0 and y1) or x1 - x0 <= 0 or y1 - y0 <= 0 then
		return nil
	end
	return x0, x1, y0, y1
end

local function Children(id, mapType, all)
	local ok, list = pcall(C_Map.GetMapChildrenInfo, id, mapType, all)
	return ok and type(list) == "table" and list or nil
end

-- a continent's rectangle when the client gives none for it on the world: carried
-- through one of its zones, placed both on it and on the world (the two are one
-- linear map)
local function ViaChild(id)
	for _, kid in ipairs(Children(id, T.MAP_TYPE.zone) or {}) do
		local k = Finite(kid.mapID)
		local a0, a1, b0, b1 = Rect(k, id)
		local c0, c1, d0, d1 = Rect(k, T.WORLD)
		if a0 and c0 then
			local sx, sy = (c1 - c0) / (a1 - a0), (d1 - d0) / (b1 - b0)
			local x0, y0 = c0 - a0 * sx, d0 - b0 * sy
			return x0, x0 + sx, y0, y0 + sy
		end
	end
	return nil
end

-- (2.1.0, qu-03; the user, 2026-10-31: "currently zephras isle is missing from the map") a map the client places on
-- no continent of the world: where MelloUI lays it (MapData.isles, Tools/build_map_data.py: Forever's Zephras Isle,
-- whose one placing is on its own world map), or nil. Only where the client gives no place: its own wins
local function Isle(id)
	local data = ns.MapData
	local r = data and data.isles and data.isles[id]
	if type(r) ~= "table" then
		return nil
	end
	local x0, x1, y0, y1 = Finite(r[1]), Finite(r[2]), Finite(r[3]), Finite(r[4])
	if not (x0 and x1 and y0 and y1) or x1 <= x0 or y1 <= y0 then
		return nil
	end
	return x0, x1, y0, y1
end

-- (2.1.17) the world lays this map: the client places it on Azeroth, or MelloUI lays it as an isle (MapDungeon.lua: an
-- instance's own map the world does not lay is shown as its plan)
function Canvas.OnWorld(id)
	id = Finite(id)
	return id ~= nil and (Rect(id, T.WORLD) ~= nil or Isle(id) ~= nil)
end

-- an isle's land in world units: MapData.isles' land (its pieces' hit rectangles widened as its outline is: the
-- shape its outline is made from) -- what a click or the cursor finds it by (the client has no shape for it on the
-- world) -- and the box round them all, what a glide into it frames (p.land, as a continent's)
local function IsleLand(p)
	local data = ns.MapData
	local row = data and data.isles and data.isles[p.id]
	local list = type(row) == "table" and row.land
	if type(list) ~= "table" then
		return
	end
	local hit, land = {}, nil
	for i = 1, #list - 3, 4 do
		local l, t, r, b = Finite(list[i]), Finite(list[i + 1]), Finite(list[i + 2]), Finite(list[i + 3])
		if l and t and r and b then
			local box = { p.left + l * p.w, p.top + t * p.h, p.left + r * p.w, p.top + b * p.h }
			hit[#hit + 1] = box
			if not land then
				land = { box[1], box[2], box[3], box[4] }
			else
				land[1], land[2] = min(land[1], box[1]), min(land[2], box[2])
				land[3], land[4] = max(land[3], box[3]), max(land[4], box[4])
			end
		end
	end
	p.hit, p.land = hit, land
end

-- a city: the client's own flag, or a zone map the client gives no exploration pieces (UiMap's ShowOverlays flag, 2:
-- every zone of this client has it, the six capitals alone have not)
local function IsCity(id, flags)
	local fn = C_Map.IsCityMap
	if fn then
		local ok, city = pcall(fn, id)
		if ok and city == true then
			return true
		end
	end
	return flags ~= nil and floor(flags / 2) % 2 == 0
end

-- a place: the map's world rectangle (world units), its kind and its art, made the first time it is near the view
local function NewPlace(self, id, kind, x0, x1, y0, y1)
	local info = select(2, pcall(C_Map.GetMapInfo, id))
	local p = {
		id = id, kind = kind, name = type(info) == "table" and Text(info.name) or tostring(id),
		parent = type(info) == "table" and Finite(info.parentMapID) or nil,
		flags = type(info) == "table" and Finite(info.flags) or nil,
		left = x0 * self.W, top = y0 * self.H, w = (x1 - x0) * self.W, h = (y1 - y0) * self.H,
		tiles = nil, alpha = 0, live = false,
	}
	local data = ns.MapData
	p.label = data and data.outline and data.outline[id] or nil   -- (a zone with an outline: where its name goes)
	local okA, art = pcall(C_Map.GetMapArtID, id)
	-- (2.1.107: the data's own where the client does not say -- the pieces, the fog and the area names go by it)
	p.artID = okA and Finite(art) or (data and data.artOf and data.artOf[id]) or nil
	p.right, p.bottom = p.left + p.w, p.top + p.h
	p.area = p.w * p.h
	return p
end

function Canvas:Layout()
	if self.places then
		return
	end
	local t0 = debugprofilestop()
	local layers = select(2, pcall(C_Map.GetMapArtLayers, T.WORLD))
	local L = type(layers) == "table" and layers[1]
	self.W = L and Finite(L.layerWidth) or 1002
	self.H = L and Finite(L.layerHeight) or 668
	self.root:SetSize(self.W, self.H)
	local places, byID, isles = {}, {}, {}
	local world = NewPlace(self, T.WORLD, "world", 0, 1, 0, 1)
	places[1], byID[T.WORLD] = world, world
	for _, m in ipairs(Children(T.WORLD, nil, true) or {}) do
		local id, mt = Finite(m.mapID), Finite(m.mapType)
		if id and not byID[id] and (mt == T.MAP_TYPE.continent or mt == T.MAP_TYPE.zone) then
			local x0, x1, y0, y1 = Rect(id, T.WORLD)
			if not x0 and mt == T.MAP_TYPE.continent then
				x0, x1, y0, y1 = ViaChild(id)
			end
			local isle = false
			if not x0 then
				x0, x1, y0, y1 = Isle(id)
				isle = x0 ~= nil
			end
			if x0 then
				local p = NewPlace(self, id, mt == T.MAP_TYPE.continent and "continent" or "zone", x0, x1, y0, y1)
				if isle then
					-- (qu-03) a zone with no continent: its own land at every zoom, its name from the world's
					p.isle = true
					IsleLand(p)
					isles[#isles + 1] = p
				elseif p.kind == "zone" and IsCity(id, p.flags) then
					p.kind = "city"
				end
				places[#places + 1], byID[id] = p, p
			end
		end
	end
	-- the order: the biggest first (a city over its zone, a zone over its continent)
	table.sort(places, function(a, b)
		if a.area ~= b.area then
			return a.area > b.area
		end
		return a.id < b.id
	end)
	-- Stable drawing order: the maps biggest first, with cities above the zones. Panning must not swap border art.
	local base = self.root:GetFrameLevel() + 1
	local n = #places
	for i, p in ipairs(places) do
		local f = CreateFrame("Frame", nil, self.root)
		local under = p.kind == "world" or p.kind == "continent"
		p.level = p.kind == "city" and base + n + 3 + i or (under and base + i or base + i + 1)
		f:SetFrameLevel(p.level)
		f:SetSize(p.w, p.h)
		f:Hide()
		p.frame = f
	end
	-- (the gaps between zones painted for MelloUI) each fill just over its continent's painting, under its zones
	self:FillLayout(places, byID)
	-- (2.1.98) the painted map over every map's art (its sea, its levels, its towns)
	local above = self:PaintLayout(places, base + 2 * n + 6)
	-- (2.1.98; the user: "zephras isle is missing from the map") an isle and the maps of its world over the painted
	-- map: the painting's coarse tiles reach far out over the open sea, where the isle lies
	if self.hasPaint then
		for _, p in ipairs(places) do
			local q, hops = p, 0
			while q and not q.isle and hops < 6 do
				q, hops = q.parent and byID[q.parent], hops + 1
			end
			if q and q.isle and p.frame then
				p.level = above + (p == q and 0 or 1)
				p.frame:SetFrameLevel(p.level)
			end
		end
		above = above + 2
	end
	-- (M3) the minimap's ground over every map's art, the open water on the world's painting
	self:MiniLayout(places, above)
	-- (after M4) the caves over the minimap's ground
	self:CaveLayout(places, above + 1)
	-- (2.1.107) the fog over all of the ground: the painting, the minimap's ground and the caves
	self:FogLayout(places, above + 2)
	-- a continent's land: the box round its zones (its art reaches far out to sea: the Eastern Kingdoms' spans 0.37
	-- to 1.16 of the world's width), what a glide into it frames
	for _, p in ipairs(places) do
		local c = p.parent and byID[p.parent]
		if c and c.kind == "continent" and p.kind ~= "continent" then
			local land = c.land
			if not land then
				land = { p.left, p.top, p.right, p.bottom }
				c.land = land
			else
				land[1], land[2] = min(land[1], p.left), min(land[2], p.top)
				land[3], land[4] = max(land[3], p.right), max(land[4], p.bottom)
			end
		end
	end
	-- (2.1.98) the client's art the painted map stands in for: the world's, and every map of a painted continent (its
	-- own, its zones', its cities', its fills') -- out while the painted map is on
	local painted, paintedMaps = self.paintedUI or EMPTY, self.paintedMaps or EMPTY
	for _, p in ipairs(places) do
		if p.kind == "world" then
			p.painted = true
		elseif p.kind == "minimap" then
			p.painted = paintedMaps[-1 - p.id] or false
		elseif p.kind == "fill" then
			p.painted = painted[p.cont] or false
		elseif p.kind == "continent" or p.kind == "zone" or p.kind == "city" then
			-- (the map itself or the first painted one above it: a continent, or an isle painted on its own -- Zephras
			-- Isle, on no continent: the user's "Yes, paint it")
			local c, hops = p, 0
			while c and not painted[c.id] and c.kind ~= "continent" and hops < 6 do
				c, hops = c.parent and byID[c.parent], hops + 1
			end
			p.painted = (c and painted[c.id]) or false
		end
	end
	-- how far a view may go: the world's painting, the ground (the continents' art reaches past it, but only its land
	-- is drawn, and that lies on the world)
	self.bounds = { 0, 0, self.W, self.H }
	self.places, self.byID, self.isles = places, byID, isles
	self.stats.layoutMs = debugprofilestop() - t0
end

-- (2.1.107) the fog's places: one a zone that has pieces (MapData.pieces), on the zone's own rectangle, its tiles the
-- pieces not explored (Canvas.MakeFog); appended to the places (never in byID), its frame made the first time it
-- comes into view (CaveFrame)
function Canvas:FogLayout(places, level)
	local data = ns.MapData
	local all = data and data.pieces
	if type(all) ~= "table" then
		return
	end
	for i = 1, #places do
		local z = places[i]
		if z.kind == "zone" and z.artID and all[z.artID] then
			places[#places + 1] = { id = -300000 - z.id, kind = "fog", name = "fog " .. z.id, zone = z, left = z.left,
				top = z.top, w = z.w, h = z.h, right = z.right, bottom = z.bottom, area = z.area, alpha = 0, live = false,
				level = level }
		end
	end
end

-- (2026-10-21, the user: "extend the zones to the coast, chatgpt for the inland ones") the land between zones no
-- zone's map covers, painted for MelloUI (MapFills, Tools/map_fills.py): a place a fill, on its continent's
-- painting just over it and under its zones, whose soft outlines fade onto it; its alpha the zones' (it shows where
-- they do); appended to the places as the minimap's ground (not a map of the client's, never in byID)
function Canvas:FillLayout(places, byID)
	local fills = ns.MapFills
	if type(fills) ~= "table" then
		return
	end
	local conts = {}
	for cont in pairs(fills) do
		conts[#conts + 1] = cont
	end
	table.sort(conts)
	local n = 0
	for _, cont in ipairs(conts) do
		local c, list = byID[cont], fills[cont]
		for i, f in ipairs(c and c.kind == "continent" and type(list) == "table" and list or EMPTY) do
			n = n + 1
			local p = {
				id = -1000 - n, kind = "fill", name = "fill " .. cont .. "/" .. i, fill = f, cont = cont,
				left = c.left + f.x * c.w, top = c.top + f.y * c.h, w = f.w * c.w, h = f.h * c.h,
				tiles = nil, alpha = 0, live = false, level = c.level + 1,
			}
			p.right, p.bottom = p.left + p.w, p.top + p.h
			p.area = p.w * p.h
			local fr = CreateFrame("Frame", nil, self.root)
			fr:SetFrameLevel(p.level)
			fr:SetSize(p.w, p.h)
			fr:Hide()
			p.frame = fr
			places[#places + 1] = p
		end
	end
end

-- (2.1.0; the user, 2026-11-02: "once inside of the dungeon, to open the dungeon map, with boss positions"; look B of
-- Workspace/BuildData/output/dungeonmap_sketch, docs/plans/dungeon-map.md) a dungeon's own plan in place of the world
-- (a canvas of its own: MapDungeon.lua): its world units yards (d: MapDungeons, Tools/build_dungeon_maps.py), its
-- places the instance's minimap tiles (the ground, every wing's) and per wing (the user, 2026-11-02: "Several floors,
-- we need to spread them into Wings") MelloUI's cove (the parts open to the sky), the rooms (the client's floor
-- pictures, laid as the caves are) and MelloUI's edge round them; the ground and the wing shown at every zoom, the
-- other wings out (Detail, SetWing). An old dungeon's wings are Blizzard's drawn floors instead (DrawnPlace): no
-- ground, cove, rooms or edge
local function ArtPlace(self, d, prefix, list, id, level, wing, paint)
	local tiles = {}
	for i = 1, #list - 1, 2 do
		tiles[#tiles + 1] = list[i]
		tiles[#tiles + 1] = list[i + 1]
		tiles[#tiles + 1] = prefix .. list[i] .. "_" .. list[i + 1]   -- (<map>_<wing>e|o<column>_<row>)
	end
	local p = {
		id = id, kind = "fill", name = "dungeon " .. prefix, paint = paint, level = level, wing = wing,
		fill = { cols = d.cols, rows = d.rows, tiles = tiles, dir = T.DUNGEONS, seam = 0 },
		left = 0, top = 0, w = self.W, h = self.H, tiles = nil, alpha = 0, live = false,
	}
	p.right, p.bottom, p.area = p.w, p.h, p.w * p.h
	local f = CreateFrame("Frame", nil, self.root)
	f:SetFrameLevel(level)
	f:SetSize(p.w, p.h)
	f:Hide()
	p.frame = f
	return p
end

-- (2.1.0; the user, 2026-11-03: "use the Blizzard own dungeon maps for the existing ones") a drawn floor: Blizzard's own
-- drawing of an old dungeon's floor (the client holds its art, no map of it: MapDungeons' drawn, rect, art), laid by
-- its place in the plan as a zone's art is on the world
local function DrawnPlace(self, wing, id, level, w)
	local r = wing.rect
	local p = {
		id = id, kind = "drawn", name = "dungeon drawing", level = level, wing = w, drawn = wing.drawn, art = wing.art,
		left = r[1], top = r[2], w = r[3] - r[1], h = r[4] - r[2], tiles = nil, alpha = 0, live = false,
	}
	p.right, p.bottom, p.area = p.left + p.w, p.top + p.h, p.w * p.h
	local f = CreateFrame("Frame", nil, self.root)
	f:SetFrameLevel(level)
	f:SetSize(p.w, p.h)
	f:Hide()
	p.frame = f
	return p
end

function Canvas:LayoutDungeon(d, mapID)
	if self.places then
		return
	end
	local t0 = debugprofilestop()
	self.dungeon = d
	self.W, self.H = d.w, d.h
	self.root:SetSize(self.W, self.H)
	local places = {}
	local base = self.root:GetFrameLevel() + 1
	-- (the grid the minimap's and the caves' layouts take: a terrain tile CAVE_YARDS yards, the plan's top left 0, 0)
	local g = { x = -d.e0 / d.w, y = -d.s0 / d.h, w = T.CAVE_YARDS / d.w, h = T.CAVE_YARDS / d.h, tiles = d.ground }
	self:MiniLayout(places, base, { minimap = { [0] = g } })
	local wings = type(d.wings) == "table" and d.wings or EMPTY
	local byID = {}
	for w, wing in ipairs(wings) do
		local prefix = mapID .. "_" .. w
		if type(wing.drawn) == "table" and type(wing.rect) == "table" and type(wing.art) == "table" then
			local p = DrawnPlace(self, wing, -10 * w - 3, base + 1, w)
			places[#places + 1] = p
			if d.uiMap then
				byID[d.uiMap] = p   -- (2.1.17: the client's own map the plan is made from: pins at their places on it)
			end
		end
		if type(wing.cove) == "table" and #wing.cove > 0 then
			places[#places + 1] = ArtPlace(self, d, prefix .. "o", wing.cove, -10 * w - 1, base + 1, w)
		end
		local first = #places + 1
		self:CaveLayout(places, base + 2, { minimap = { [0] = g }, caves = { [0] = wing.rooms } })
		for i = first, #places do
			places[i].wing = w
		end
		if type(wing.edge) == "table" and #wing.edge > 0 then
			places[#places + 1] = ArtPlace(self, d, prefix .. "e", wing.edge, -10 * w - 2, base + 3, w, T.DUNGEON_EDGE)
		end
	end
	self.wing, self.wings = 1, #wings
	self.bounds = { 0, 0, self.W, self.H }
	self.places, self.byID, self.isles = places, byID, {}
	self.stats.layoutMs = debugprofilestop() - t0
end

-- (M3) the minimap's ground: a place for each continent's world map (MapData.minimap: its tile grid on Azeroth),
-- at `level`, appended to the places (after their sort: not a map of the client's, never in byID); and the open
-- water (MapData.minimapWater) on the world's painting, over its tiles and under every other map (2026-10-21: the
-- ground over the painting at part strength, the water may lie only where the zones' art does not: the sea)
function Canvas:MiniLayout(places, level, data)
	data = data or ns.MapData
	local grids = data and data.minimap
	if type(grids) ~= "table" then
		return
	end
	local ids = {}
	for mapID in pairs(grids) do
		ids[#ids + 1] = mapID
	end
	table.sort(ids)
	for _, mapID in ipairs(ids) do
		local g = grids[mapID]
		local list = type(g) == "table" and g.tiles
		if type(list) == "table" and #list >= 3 then
			local minX, minY, maxX, maxY = 64, 64, -1, -1
			for i = 1, #list - 2, 3 do
				minX, minY = min(minX, list[i]), min(minY, list[i + 1])
				maxX, maxY = max(maxX, list[i]), max(maxY, list[i + 1])
			end
			local tw, th = g.w * self.W, g.h * self.H
			local p = {
				id = -1 - mapID, kind = "minimap", name = "minimap " .. mapID, grid = g, minX = minX, minY = minY,
				tw = tw, th = th, left = (g.x + minX * g.w) * self.W, top = (g.y + minY * g.h) * self.H,
				w = (maxX - minX + 1) * tw, h = (maxY - minY + 1) * th, tiles = nil, alpha = 0, live = false,
				level = level,
			}
			p.right, p.bottom = p.left + p.w, p.top + p.h
			p.area = p.w * p.h
			local f = CreateFrame("Frame", nil, self.root)
			f:SetFrameLevel(level)
			f:SetSize(p.w, p.h)
			f:Hide()
			p.frame = f
			places[#places + 1] = p
			self.hasMini = true
		end
	end
	local file = data.minimapWater
	local world = places[1]
	if file and world and world.kind == "world" then
		local tex = world.frame:CreateTexture(nil, "BORDER")   -- (over the world's tiles, BACKGROUND)
		tex:SetAllPoints(world.frame)
		tex:SetTexCoord(0.25, 0.75, 0.25, 0.75)   -- (its middle: one colour, no edge to stretch)
		tex:SetDesaturation(T.MINI_GREY)
		tex:SetAlpha(0)
		tex:Hide()
		self.water = { tex = tex, file = file, set = false, alpha = 0 }
	end
end

-- (2.1.98) the painted map (MapPainted): the open sea's one colour over the whole world at `level`; per painted
-- continent a place a level on its world map's terrain-tile grid (MapData.minimap), the coarsest lowest; over them
-- per continent its structures (the place kind "towns"): the client's minimap pictures (by file ID) of the terrain
-- tiles with buildings, bridges or docks, each under its own tile's structure mask. Appended to the places (never in
-- byID); returns the next free frame level
function Canvas:PaintLayout(places, level, data)
	data = data or ns.MapData
	local paint, grids = ns.MapPainted, data and data.minimap
	if type(paint) ~= "table" or type(grids) ~= "table" or type(paint.dir) ~= "string" then
		return level
	end
	local block = Finite(paint.block) or 4
	local function Place(p, lv)
		p.right, p.bottom = p.left + p.w, p.top + p.h
		p.area, p.alpha, p.live, p.level = p.w * p.h, 0, false, lv
		local f = CreateFrame("Frame", nil, self.root)
		f:SetFrameLevel(lv)
		f:SetSize(p.w, p.h)
		f:Hide()
		p.frame = f
		places[#places + 1] = p
	end
	Place({ id = -200000, kind = "paintsea", name = "painted sea", left = 0, top = 0, w = self.W, h = self.H,
		file = paint.dir .. tostring(paint.sea) }, level)
	local ids = {}
	for mapID, c in pairs(paint) do
		if type(mapID) == "number" and type(c) == "table" then
			ids[#ids + 1] = mapID
		end
	end
	-- (2.1.108) the maps on the ground first, a map in the sky after them: the open ocean's picture lies between
	table.sort(ids, function(a, b)
		local sa, sb = paint[a].sky == true, paint[b].sky == true
		if sa ~= sb then
			return sb
		end
		return a < b
	end)
	local top, towns, waves = level, {}, {}
	local ocean = type(paint.ocean) == "string"
	self.paintedUI, self.paintedMaps = {}, {}
	for _, mapID in ipairs(ids) do
		local c, g = paint[mapID], grids[mapID]
		if ocean and c.sky == true then
			-- (2.1.108; the user: "can we add more detail to the open ocean area ... the cutoff where open sea is"; the
			-- pick B of ocean_sketch, Depths) one picture of the whole world's sea over the ground's paintings
			-- (Tools/painted_map/ocean.py): clear at the shores, where each painting's own land and shore water show; a
			-- lighter shelf, then deeper and darker the farther from every coast. It hides the paintings' far sea,
			-- whose faint noise ended in a box round each continent. Under a map in the sky: its sea runs on below
			ocean, top = false, top + 1
			Place({ id = -200050, kind = "paintocean", name = "painted ocean", left = 0, top = 0, w = self.W, h = self.H,
				file = paint.dir .. paint.ocean }, top)
		end
		local x0, y0 = Finite(c.x), Finite(c.y)
		if type(g) == "table" and type(c.levels) == "table" and #c.levels > 0 and x0 and y0 then
			local tw, th = g.w * self.W, g.h * self.H
			local left, topY = (g.x + x0 * g.w) * self.W, (g.y + y0 * g.h) * self.H
			local maxL = #c.levels - 1
			local dir = paint.dir .. tostring(c.folder) .. "\\"
			-- (2.1.98; the user, of the world's zoom: "half of the continent disappears") the painting's own extent,
			-- level 0's blocks: a coarser level's tiles reach past it in open sea of their own (Kalimdor's one tile at
			-- the world's zoom spans 64 terrain tiles, over half of the Eastern Kingdoms), so each level is cut to it
			local fullW, fullH = c.levels[1].cols * block * tw, c.levels[1].rows * block * th
			for l = maxL, 0, -1 do
				local L = c.levels[l + 1]
				local span = block * 2 ^ l
				Place({ id = -200001 - mapID * 100 - l, kind = "paint", name = "painted " .. mapID .. "/" .. l, lod = l,
					maxL = maxL, unit = tw / T.PAINT_TILE_PX, left = left, top = topY, w = min(L.cols * span * tw, fullW),
					h = min(L.rows * span * th, fullH), list = L.tiles, sw = span * tw, sh = span * th, dir = dir,
					fullW = fullW, fullH = fullH, sky = c.sky == true, map = mapID }, top + 1 + maxL - l)
			end
			-- (each painted map a band of levels of its own, in the order of their IDs: Zephras Isle's (2991) over
			-- Kalimdor's, whose painting reaches out over the sea past the isle's coast -- its open sea drew over the
			-- isle's shallows, a straight seam, before)
			top = top + 1 + maxL
			self.paintedMaps[mapID] = true
			if Finite(c.ui) then
				self.paintedUI[c.ui] = true
			end
			-- the structures (2.1.98; the user: "the dock in booty bay ... stormwind is looking a bit mushy ... i want
			-- to have a more detailed map", "bridges aswell"; Tools/painted_map/structures.py): every terrain tile with
			-- buildings, bridges or docks shows the client's own minimap picture of it (by file ID) under its own mask,
			-- each structure's real footprint at the picture's own sharpness
			local files = {}
			local list = g.tiles or EMPTY
			for i = 1, #list - 2, 3 do
				files[list[i] * 64 + list[i + 1]] = list[i + 2]
			end
			-- (2.1.98) the swell's rings, a place a phase: their tiles (w_<col>_<row>_<phase>) a terrain tile each
			local wl = c.waves or EMPTY
			if #wl > 1 then
				for k = 0, 2 do
					waves[#waves + 1] = { id = -220000 - mapID * 10 - k, kind = "waves", name = "waves " .. mapID .. "/" .. k,
						phase = k, map = mapID, left = left, top = topY, w = fullW, h = fullH, list = wl, tw = tw, th = th,
						dir = dir, unit = tw / T.PAINT_TILE_PX }
				end
			end
			local sl = c.structures or EMPTY
			local town = { id = -210000 - mapID, kind = "towns", name = "towns " .. mapID, left = left, top = topY,
				w = fullW, h = fullH, made = {}, masks = {}, tw = tw, th = th }
			for i = 1, #sl - 1, 2 do
				local col, row = Finite(sl[i]), Finite(sl[i + 1])
				local file = col and row and files[(x0 + col) * 64 + (y0 + row)]
				if file then
					town.made[#town.made + 1] = { file, col, row, { key = col .. "_" .. row,
						file = dir .. "s_" .. col .. "_" .. row, x = col * tw, y = row * th, w = tw, h = th } }
				end
			end
			towns[#towns + 1] = town
		end
	end
	if ocean and #ids > 0 then   -- (no map in the sky: over every painting)
		top = top + 1
		Place({ id = -200050, kind = "paintocean", name = "painted ocean", left = 0, top = 0, w = self.W, h = self.H,
			file = paint.dir .. paint.ocean }, top)
	end
	for _, wave in ipairs(waves) do
		Place(wave, top + 1)
	end
	for _, town in ipairs(towns) do
		Place(town, top + 2)
	end
	self.hasPaint = #ids > 0
	return top + 3
end

-- (after M4) the caves of the data (MapData.caves: the client's own pictures of each underground model's rooms,
-- placed and turned as its terrain places it; Tools/build_map_data.py) over the minimap's ground from CAVE_IN: one
-- place a cave, a picture a tile -- the box round the turned picture, its corners' coordinates in the file
-- (SetTexCoord's eight), past the file clear (CAVE_WRAP); each lets its file go out of view, as the minimap's tiles
local function CavePlace(self, g, cave, n, level)
	local ox, oy = (g.x + cave[1] * g.w) * self.W, (g.y + cave[2] * g.h) * self.H
	local kx, ky = g.w * self.W / T.CAVE_YARDS, g.h * self.H / T.CAVE_YARDS
	local th = math.rad(90 - cave[3])
	local c, s, size = math.cos(th), math.sin(th), cave[4] or 1
	local pics = cave[5]
	if type(pics) ~= "table" or #pics < 5 then
		return nil
	end
	-- the model's units -> the canvas, and back
	local function Out(lx, ly)
		local u, v = (lx * c + ly * s) * size, (lx * s - ly * c) * size
		return ox + u * kx, oy + v * ky
	end
	local function In(x, y)
		local u, v = (x - ox) / kx, (y - oy) / ky
		return (c * u + s * v) / size, (s * u - c * v) / size
	end
	local tiles = {}
	local l, t0, r, b = math.huge, math.huge, -math.huge, -math.huge
	for i = 1, #pics - 4, 5 do
		local file, ax, ay, fw, fh = pics[i], pics[i + 1], pics[i + 2], pics[i + 3], pics[i + 4]
		-- (the picture in the model's units: 2 px a unit from its anchor, its rows from the bottom)
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for _, corner in ipairs({ { ax, ay }, { ax + fw / 2, ay }, { ax, ay + fh / 2 }, { ax + fw / 2, ay + fh / 2 } }) do
			local x, y = Out(corner[1], corner[2])
			x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
		end
		-- (2.1.0, a dungeon's plan, where the pictures lie edge to edge in view: each sampled half a texel in from its
		-- edge, so its last texels are not faded into the clear past it -- the ground showed through as a dark line
		-- along every seam)
		local iu, iv = self.dungeon and 0.5 / fw or 0, self.dungeon and 0.5 / fh or 0
		local su, sv = 1 - 2 * iu, 1 - 2 * iv
		local function Coord(x, y)
			local lx, ly = In(x, y)
			return iu + (lx - ax) * 2 / fw * su, iv + (1 - (ly - ay) * 2 / fh) * sv
		end
		local ulx, uly = Coord(x0, y0)
		local llx, lly = Coord(x0, y1)
		local urx, ury = Coord(x1, y0)
		local lrx, lry = Coord(x1, y1)
		tiles[#tiles + 1] = {
			file = file, wx0 = x0, wy0 = y0, wx1 = x1, wy1 = y1, w = x1 - x0, h = y1 - y0,
			tc = { ulx, uly, llx, lly, urx, ury, lrx, lry }, wrap = T.CAVE_WRAP,
			layer = "ARTWORK", sub = 0, tex = nil, set = false, shown = false, unload = true,
		}
		l, t0, r, b = min(l, x0), min(t0, y0), max(r, x1), max(b, y1)
	end
	local p = {
		id = -100000 - n, kind = "cave", name = "cave", left = l, top = t0, right = r, bottom = b, w = r - l, h = b - t0,
		tiles = tiles, alpha = 0, live = false, level = level,
	}
	p.area = p.w * p.h
	for _, t in ipairs(tiles) do
		t.x, t.y = t.wx0 - l, t.wy0 - t0
	end
	return p   -- (its frame made the first time it comes into view: CaveFrame)
end

-- a cave's frame, the first time it comes into view (358 caves: none made until one is near)
local function CaveFrame(self, p)
	local f = CreateFrame("Frame", nil, self.root)
	f:SetFrameLevel(p.level)
	f:SetSize(p.w, p.h)
	f:SetAlpha(p.alpha)
	f:Hide()
	p.frame = f
	return f
end

function Canvas:CaveLayout(places, level, data)
	data = data or ns.MapData
	local all, grids = data and data.caves, data and data.minimap
	if type(all) ~= "table" or type(grids) ~= "table" then
		return
	end
	local ids = {}
	for mapID in pairs(all) do
		ids[#ids + 1] = mapID
	end
	table.sort(ids)
	local n = 0
	for _, mapID in ipairs(ids) do
		local g = grids[mapID]
		if type(g) == "table" then
			for _, cave in ipairs(all[mapID]) do
				local p = CavePlace(self, g, cave, n + 1, level)
				if p then
					n = n + 1
					places[#places + 1] = p
				end
			end
		end
	end
	self.hasCaves = n > 0
end

-- the caves shown or not (the layers' switch "Caves"): the view laid again at once
function Canvas:SetCaves(on)
	on = on and true or false
	if self.cavesOn ~= on then
		self.cavesOn = on
		if self.cx then
			self.box[5] = nil   -- (a cut: their places in or out)
			self:SetView(self.cx, self.cy, self.z)
		end
	end
end

-- (2.1.98) the painted map on or off (the layers' switch "Painted map"): the view laid again at once
-- (2.1.98) a wave phase's loop: its alpha rising over a third of WAVE_PERIOD, falling over the next, none over the last
-- -- each phase a third later than the one before, so two always cross-fade and their sum stays the same. Engine-run (an
-- AnimationGroup through MelloUI.Anim: no Lua each frame); played again as it comes into view, the three of a map
-- started together (one clock). Still -- the first phase alone at WAVE_ALPHA -- under Reduce Motion or with the
-- setting off (Canvas.waves false)
local WAVE_STEPS = { { 0, 1 }, { 1, 0 }, { 0, 0 } }   -- (rise, fall, rest: a phase's thirds from its own start)
local function WaveStill(group)
	local p = group.place
	p.frame:SetAlpha(p.phase == 0 and T.WAVE_ALPHA or 0)
end

function Canvas:WaveLoop(p)
	local f = p.frame
	if not f then
		return
	end
	local group = p.loop
	if not group then
		group = Anim:Group(f, "REPEAT")
		group.place = p
		local third = T.WAVE_PERIOD / 3
		for i = 1, 3 do
			local step = WAVE_STEPS[(i - 1 - p.phase) % 3 + 1]
			local a = group:CreateAnimation("Alpha")
			a:SetFromAlpha(step[1] * T.WAVE_ALPHA)
			a:SetToAlpha(step[2] * T.WAVE_ALPHA)
			a:SetDuration(third)
			a:SetOrder(i)
			if a.SetSmoothing then
				a:SetSmoothing("IN_OUT")
			end
		end
		p.loop = group
	end
	if Canvas.waves == false then
		-- (the map's three phases held still together)
		for _, q in ipairs(self.places or EMPTY) do
			if q.kind == "waves" and q.map == p.map and q.loop then
				Anim:StopGroup(q.loop)
				WaveStill(q.loop)
			end
		end
		Anim:StopGroup(group)
		WaveStill(group)
		return
	end
	-- (the map's three phases restarted together: one clock)
	for _, q in ipairs(self.places or EMPTY) do
		if q.kind == "waves" and q.map == p.map and q.loop and q ~= p then
			q.loop:Stop()
		end
	end
	group:Stop()
	for _, q in ipairs(self.places or EMPTY) do
		if q.kind == "waves" and q.map == p.map and q.loop then
			if not Anim:PlayGroup(q.loop, WaveStill) then
				WaveStill(q.loop)
			end
		end
	end
	if not Anim:PlayGroup(group, WaveStill) then
		WaveStill(group)
	end
end

-- the setting (Map's Animated Waves) or Reduce Motion changed: each map's loop played or held still
function Canvas:Waves()
	for _, p in ipairs(self.places or EMPTY) do
		if p.kind == "waves" and p.phase == 0 then
			self:WaveLoop(p)
		end
	end
end

function Canvas:SetPainted(on)
	on = on and true or false
	if self.painted ~= on then
		self.painted = on
		if self.cx then
			self.box[5] = nil
			self:SetView(self.cx, self.cy, self.z)
		end
	end
end

-- one tile's record: its art pixels cut at the art's edge, its place in its map and on the world
local function Tile(p, file, x, y, pw, ph, fw, fh, layer, sub, sx, sy)
	local t = {
		file = file, x = x * sx, y = y * sy, w = pw * sx, h = ph * sy, u = pw / fw, v = ph / fh,
		layer = layer, sub = sub, tex = nil, set = false, shown = false,
	}
	t.wx0, t.wy0 = p.left + t.x, p.top + t.y
	t.wx1, t.wy1 = t.wx0 + t.w, t.wy0 + t.h
	return t
end

-- the next power of two from 16 (an explored piece's last file, as the client's map canvas reads it)
local function FileSize(px)
	local s = 16
	while s < px do
		s = s * 2
	end
	return s
end

-- (M3) the minimap's tiles of a continent: one a terrain tile, its whole file on its square; each lets its file go
-- when it leaves the view (512 px each: a long pan at a close zoom would keep hundreds)
local function MakeMiniTiles(p)
	local tiles, list = {}, p.grid.tiles
	p.tiles = tiles
	for i = 1, #list - 2, 3 do
		local file = Finite(list[i + 2])
		if file then
			local t = Tile(p, file, list[i] - p.minX, list[i + 1] - p.minY, 1, 1, 1, 1, "BACKGROUND", 0, p.tw, p.th)
			t.unload = true
			tiles[#tiles + 1] = t
		end
	end
end

-- a fill's tiles: squares of its picture (MapFills: column, row, file), each a whole file a hair bigger than its
-- square (no hairline between neighbours); each lets its file go out of view, as the minimap's tiles
local function MakeFillTiles(p)
	local f, tiles = p.fill, {}
	p.tiles = tiles
	local list = type(f.tiles) == "table" and f.tiles or EMPTY
	local tw, th = p.w / f.cols, p.h / f.rows
	local seam = f.seam or T.FILL_SEAM   -- (a dungeon's art: none -- its alpha would show twice on the overlap)
	local gw, gh = tw * seam, th * seam
	for i = 1, #list - 2, 3 do
		local c, r, name = Finite(list[i]), Finite(list[i + 1]), list[i + 2]
		if c and r and type(name) == "string" then
			local t = Tile(p, (f.dir or T.FILLS) .. name, c, r, 1, 1, 1, 1, "BACKGROUND", 0, tw, th)
			t.x, t.y, t.w, t.h = t.x - gw, t.y - gh, t.w + 2 * gw, t.h + 2 * gh
			t.unload = true
			tiles[#tiles + 1] = t
		end
	end
end

-- (2.1.0) a drawn floor's tiles: its art's tiles row by row over the art's width and height (the last column and row
-- run past it: cut, as a zone's art)
local function MakeDrawnTiles(p)
	local tiles, a = {}, p.art
	p.tiles = tiles
	local lw, lh, tw, th = Finite(a[1]), Finite(a[2]), Finite(a[3]), Finite(a[4])
	if not (lw and lh and tw and th) or lw <= 0 or lh <= 0 or tw <= 0 or th <= 0 then
		return
	end
	local sx, sy, cols = p.w / lw, p.h / lh, ceil(lw / tw)
	for i, file in ipairs(p.drawn) do
		local c, r = (i - 1) % cols, floor((i - 1) / cols)
		local pw, ph = min(tw, lw - c * tw), min(th, lh - r * th)
		-- (the client's file by ID; an artist's sheet's tile by name in our Dungeons folder)
		file = type(file) == "string" and T.DUNGEONS .. file or Finite(file)
		if file and pw > 0 and ph > 0 then
			tiles[#tiles + 1] = Tile(p, file, c * tw, r * th, pw, ph, tw, th, "BACKGROUND", 0, sx, sy)
		end
	end
end

-- (2.1.98) the painted map's tiles: a level's (its files <level>_<col>_<row>, each a square of `span` terrain tiles;
-- a square left out is open sea), the sea's one file over the world, a continent's structures (each under its terrain
-- tile's own mask); each lets its file go out of view, as the minimap's tiles
local function MakePaintTiles(p)
	local tiles = {}
	p.tiles = tiles
	if p.kind == "paintsea" or p.kind == "paintocean" then
		tiles[1] = Tile(p, p.file, 0, 0, 1, 1, 1, 1, "BACKGROUND", 0, p.w, p.h)
		return
	elseif p.kind == "waves" then
		local list = p.list
		for i = 1, #list - 1, 2 do
			local c, r = Finite(list[i]), Finite(list[i + 1])
			if c and r then
				local t = Tile(p, p.dir .. "w_" .. c .. "_" .. r .. "_" .. p.phase, c, r, 1, 1, 1, 1, "BACKGROUND", 0, p.tw,
					p.th)
				t.unload = true
				tiles[#tiles + 1] = t
			end
		end
		return
	elseif p.kind == "towns" then
		for _, m in ipairs(p.made) do
			local t = Tile(p, m[1], m[2], m[3], 1, 1, 1, 1, "BACKGROUND", 0, p.tw, p.th)
			t.unload, t.mask = true, m[4]
			tiles[#tiles + 1] = t
		end
		return
	end
	local list = p.list or EMPTY
	for i = 1, #list - 1, 2 do
		local c, r = Finite(list[i]), Finite(list[i + 1])
		if c and r then
			-- (a tile at the painting's edge: only its share inside the painting, the rest its own padding of open sea)
			local pw = min(1, (p.fullW - c * p.sw) / p.sw)
			local ph = min(1, (p.fullH - r * p.sh) / p.sh)
			local t = Tile(p, p.dir .. p.lod .. "_" .. c .. "_" .. r, c, r, pw, ph, 1, 1, "BACKGROUND", 0, p.sw, p.sh)
			t.unload = true
			tiles[#tiles + 1] = t
		end
	end
end

-- a map's tiles: its base art, then its explored pieces (C_MapExplorationInfo), in art pixels of its own layer
local function MakeTiles(p)
	if p.kind == "paint" or p.kind == "paintsea" or p.kind == "paintocean" or p.kind == "towns" or p.kind == "waves" then
		MakePaintTiles(p)
		return
	elseif p.kind == "minimap" then
		MakeMiniTiles(p)
		return
	elseif p.kind == "fill" then
		MakeFillTiles(p)
		return
	elseif p.kind == "drawn" then
		MakeDrawnTiles(p)
		return
	elseif p.kind == "fog" then
		Canvas.MakeFog(p)
		return
	end
	local tiles = {}
	p.tiles = tiles
	local layers = select(2, pcall(C_Map.GetMapArtLayers, p.id))
	local L = type(layers) == "table" and layers[1]
	local lw, lh = L and Finite(L.layerWidth), L and Finite(L.layerHeight)
	local tw, th = L and Finite(L.tileWidth), L and Finite(L.tileHeight)
	if not (lw and lh and tw and th) or lw <= 0 or lh <= 0 or tw <= 0 or th <= 0 then
		return
	end
	local sx, sy = p.w / lw, p.h / lh
	p.tileW, p.tileH, p.sx, p.sy = tw, th, sx, sy
	local ok, files = pcall(C_Map.GetMapArtLayerTextures, p.id, 1)
	if ok and type(files) == "table" then
		local cols, rows = ceil(lw / tw), ceil(lh / th)
		for r = 0, rows - 1 do
			for c = 0, cols - 1 do
				local file = Finite(files[r * cols + c + 1])
				if file then
					local pw, ph = min(tw, lw - c * tw), min(th, lh - r * th)
					tiles[#tiles + 1] = Tile(p, file, c * tw, r * th, pw, ph, tw, th, "BACKGROUND", 0, sx, sy)
				end
			end
		end
	end
	p.baseCount = #tiles
	-- (M2) the zone's picture inside its soft outline; a city's, or a zone's the client gives no pieces (Forever's own
	-- Riverglades), inside a soft-edged rectangle; (B) a continent's inside its land
	local data = ns.MapData
	local outline = p.label and T.OUTLINES .. p.id or ((p.kind == "city" or p.kind == "zone") and T.OUTLINES .. "city")
		or (p.kind == "continent" and data and data.land and data.land[p.id] and T.OUTLINES .. p.id) or nil
	if outline then
		local mask = p.frame:CreateMaskTexture()
		mask:SetTexture(outline, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(p.frame)
		p.mask = mask
	end
	Canvas.AddExplored(p)
end

-- one piece of a map: its tiles (the last column / row in a file the next power of two, as the client's map canvas
-- reads it); `files` the client's list from `first` + 1 on; `alpha` its strength (a place not explored yet: faint)
local function AddPiece(p, ew, eh, ox, oy, files, first, sub, alpha)
	local tiles, tw, th = p.tiles, p.tileW, p.tileH
	local wide, tall = ceil(ew / tw), ceil(eh / th)
	for j = 1, tall do
		local ph, fh = th, th
		if j == tall then
			ph = eh % th
			if ph == 0 then
				ph = th
			end
			fh = FileSize(ph)
		end
		for k = 1, wide do
			local pw, fw = tw, tw
			if k == wide then
				pw = ew % tw
				if pw == 0 then
					pw = tw
				end
				fw = FileSize(pw)
			end
			local file = Finite(files[first + (j - 1) * wide + k])
			if file then
				local t = Tile(p, file, ox + tw * (k - 1), oy + th * (j - 1), pw, ph, fw, fh, "ARTWORK", sub, p.sx, p.sy)
				t.alpha = alpha
				tiles[#tiles + 1] = t
			end
		end
	end
end

-- a map's pieces (its tiles past the base's: made again when the client tells of new ones): the ones the client
-- calls explored (C_MapExplorationInfo) full; then (M2, the user's pick H) every other piece the map has (MapData,
-- the client's tables) faint: a place not explored yet, still readable -- (2.1.42; CurseForge: "We need fog of war!";
-- the user's pick C of fog_sketch) unless Fog Of War is on (Canvas.fog, Map.lua sets it): then none, as on the game's
-- own map (only the zone's plain ground until you walk there)
Canvas.fog = false
function Canvas.AddExplored(p)
	local tiles, tw = p.tiles, p.tileW
	if not (tiles and tw) then
		return
	end
	local seen = p.seenPieces
	if not seen then
		seen = {}
		p.seenPieces = seen
	end
	wipe(seen)
	local api = rawget(_G, "C_MapExplorationInfo")
	local ok, pieces = false, nil
	if api and api.GetExploredMapTextures then
		ok, pieces = pcall(api.GetExploredMapTextures, p.id)
	end
	for _, e in ipairs(ok and type(pieces) == "table" and pieces or EMPTY) do
		local ew, eh = Finite(e.textureWidth), Finite(e.textureHeight)
		local ox, oy = Finite(e.offsetX), Finite(e.offsetY)
		local files = type(e.fileDataIDs) == "table" and e.fileDataIDs
		-- (the pieces shown only under the mouse on the game's map: not drawn)
		if ew and eh and ox and oy and files and e.isShownByMouseOver ~= true then
			seen[ew .. ":" .. eh .. ":" .. ox .. ":" .. oy] = true
			AddPiece(p, ew, eh, ox, oy, files, 0, e.isDrawOnTopLayer == true and 1 or 0, 1)
		end
	end
	local data = ns.MapData
	local all = not Canvas.fog and p.artID and data and data.pieces and data.pieces[p.artID]
	for _, q in ipairs(all or EMPTY) do
		if not seen[q[1] .. ":" .. q[2] .. ":" .. q[3] .. ":" .. q[4]] then
			AddPiece(p, q[1], q[2], q[3], q[4], q, 4, 0, T.UNEXPLORED)
		end
	end
end

--------------------------------------------------------------------------------
-- Showing and hiding: anchored only while in view
--------------------------------------------------------------------------------

local function Load(self, t)
	if not t.queued then
		t.queued = true
		local q = self.queue
		q[#q + 1] = t
		self.loader:Show()
	end
end

local function ShowTile(self, p, t)
	if t.fog then
		Canvas.ShowFog(self, p, t)   -- (2.1.107: a fog tile is its ground and its clouds under the piece's shape)
		return
	end
	local tex = t.tex
	if not tex then
		tex = p.frame:CreateTexture(nil, t.layer, nil, t.sub)
		if tex.SetSnapToPixelGrid then
			tex:SetSnapToPixelGrid(false)
			tex:SetTexelSnappingBias(0)
		end
		local tc = t.tc
		if tc then
			tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4], tc[5], tc[6], tc[7], tc[8])   -- (a cave's turned picture)
		else
			tex:SetTexCoord(0, t.u, 0, t.v)
		end
		tex:SetSize(t.w, t.h)
		tex:SetAlpha(0)
		if p.kind == "minimap" then
			tex:SetDesaturation(self.dungeon and 1 or T.MINI_GREY)
		elseif self.dungeon and p.kind == "cave" then
			tex:SetDesaturation(T.MINI_GREY)   -- (the slate look: the rooms greyed as the map's minimap ground)
		end
		if p.paint then
			W.Paint(tex, p.paint, "vertex")   -- (a dungeon's edge: white art in the palette's gold)
		end
		if p.mask then
			-- The exploration overlays share the base art's outline; otherwise their rectangular edges cover neighbours.
			tex:AddMaskTexture(p.mask)
		end
		local mk = t.mask
		if mk then
			-- (2.1.98) a painted map's structures: the client's minimap picture only where its tile's mask says a
			-- building, a bridge or a dock stands
			local m = p.masks[mk.key]
			if not m then
				m = p.frame:CreateMaskTexture()
				-- (clamped to its own edge: a mask covers its terrain tile exactly, and one clamped to black would
				-- fade its outermost half texel -- a hairline seam at every tile line inside a city)
				m:SetTexture(mk.file, "CLAMP", "CLAMP")
				m:SetSize(mk.w, mk.h)
				m:SetPoint("TOPLEFT", p.frame, "TOPLEFT", mk.x, -mk.y)
				p.masks[mk.key] = m
				mk.obj = m
			end
			tex:AddMaskTexture(m)
		end
		t.tex = tex
		self.stats.made = self.stats.made + 1
	elseif t.mask and t.mask.gone then
		-- (its mask let go with its picture out of view: set again)
		t.mask.obj:SetTexture(t.mask.file, "CLAMP", "CLAMP")
		t.mask.gone = nil
	end
	tex:SetPoint("TOPLEFT", p.frame, "TOPLEFT", t.x, -t.y)
	tex:Show()
	t.shown = true
	if not t.set then
		Load(self, t)
	end
end

local function HideTile(t)
	if t.fog then
		Canvas.HideFog(t)
		return
	end
	local tex = t.tex
	if tex then
		tex:Hide()
		tex:ClearAllPoints()
		if t.unload and t.set then
			-- (M3: its file let go; set again, and faded in, when it comes back into view)
			Anim:Stop(tex, "alpha")
			tex:SetTexture(nil)
			tex:SetAlpha(0)
			t.set = false
		end
		-- (2.1.98: a structure tile's own mask let go with it -- one a terrain tile, hundreds a continent; set when the
		-- tile was made, so let go whether its picture came in yet or not)
		local mk = t.unload and t.mask
		if mk and mk.obj and not mk.gone then
			mk.obj:SetTexture(nil)
			mk.gone = true
		end
	end
	t.shown = false
end

--------------------------------------------------------------------------------
-- The fog (2.1.107; the user: "the current map fog of war does not work anymore since the map has changed, can you
-- animate me a fog effect over unexplored areas and animate the effect once the area has been discovered"; their
-- picks of mapfog_sketch: "C and 1"). With Fog Of War on and the painted map in place of a zone's art, every piece
-- of the zone not explored yet (MapData.pieces less the client's explored ones) lies under the Night fog: a dark
-- ground and two cloud layers, each cut to the piece's own shape -- the client's picture of the piece is their mask,
-- never drawn itself. The clouds are laid by the world's coordinates (one cloud across tiles, pieces and zones) and
-- drift by a texture-coordinate loop the engine runs (MapFog.xml), every tile's started at the one clock's time;
-- still under Reduce Motion or with Map's Animated Fog off (Canvas.fogMotion false). They come in from
-- T.FOG_CLOUDS_FROM on, made after the tile's file is set (a few tiles a frame). A piece found (Canvas:Explored) blows away
-- where it shows: a clearing grows from where you stand (the hole picture, a second mask, its edge full so it stays
-- full past it) while what is left thins, FOG_BLOW seconds; with Animated Fog off it fades; under Reduce Motion it
-- is gone at once (Anim's rule). A fog place is a place like any other: culled, its files a few a frame.
--------------------------------------------------------------------------------

-- the pieces of a zone's map the client calls explored, by their place ("w:h:x:y"): read once an exploration
-- (Canvas.explored counts them), for the zone's fog and its area names (MapAreas)
Canvas.explored = 0
function Canvas.Seen(z)
	local seen = z.seen
	if seen and z.seenAt == Canvas.explored then
		return seen
	end
	seen = seen or {}
	z.seen, z.seenAt = seen, Canvas.explored
	wipe(seen)
	local api = rawget(_G, "C_MapExplorationInfo")
	local ok, pieces = false, nil
	if api and api.GetExploredMapTextures then
		ok, pieces = pcall(api.GetExploredMapTextures, z.id)
	end
	for _, e in ipairs(ok and type(pieces) == "table" and pieces or EMPTY) do
		local ew, eh = Finite(e.textureWidth), Finite(e.textureHeight)
		local ox, oy = Finite(e.offsetX), Finite(e.offsetY)
		if ew and eh and ox and oy then
			seen[ew .. ":" .. eh .. ":" .. ox .. ":" .. oy] = true
		end
	end
	return seen
end

-- a piece's key in Canvas.Seen's set (MapData.pieces' row)
function Canvas.PieceKey(q)
	return q[1] .. ":" .. q[2] .. ":" .. q[3] .. ":" .. q[4]
end

-- a fog place's tiles: the zone's pieces not explored, each tile knowing its piece (p.fogged: the pieces under fog)
function Canvas.MakeFog(p)
	local tiles, z = {}, p.zone
	p.tiles, p.fogged = tiles, {}
	local layers = select(2, pcall(C_Map.GetMapArtLayers, z.id))
	local L = type(layers) == "table" and layers[1]
	local lw, lh = L and Finite(L.layerWidth), L and Finite(L.layerHeight)
	local tw, th = L and Finite(L.tileWidth), L and Finite(L.tileHeight)
	if not (lw and lh and tw and th) or lw <= 0 or lh <= 0 or tw <= 0 or th <= 0 then
		return
	end
	p.tileW, p.tileH, p.sx, p.sy = tw, th, p.w / lw, p.h / lh
	local data = ns.MapData
	local seen = Canvas.Seen(z)
	for i, q in ipairs(data and data.pieces and data.pieces[z.artID] or EMPTY) do
		if not seen[Canvas.PieceKey(q)] then
			local first = #tiles + 1
			AddPiece(p, q[1], q[2], q[3], q[4], q, 4, 0, T.FOG_ALPHA)
			for j = first, #tiles do
				tiles[j].fog, tiles[j].piece = true, i
			end
			p.fogged[i] = true
		end
	end
end

-- a tile's clouds drifting, from the one clock's time (every tile's loop the same phase: one cloud across them);
-- stopped with Animated Fog off
local function FogDrift(t)
	local drifts = t.drifts
	for i, ct in ipairs(t.clouds) do
		local c = T.FOG_CLOUDS[i]
		local g = drifts[i]
		if g == nil then
			-- (the layer's own group of MapFog.xml: the kind is made only from XML; a client not restarted since the
			-- file came hands a plain group, none of its parts -- the clouds lie still then, never an error)
			local group = Anim:Group(ct, "REPEAT", T.FOG_DRIFT .. i)
			g = group.run and group or false
			drifts[i] = g
		end
		if g then
			if Canvas.fogMotion == false then
				Anim:StopGroup(g)
			else
				Anim:PlayGroup(g, nil, GetTime() % c[4])
			end
		end
	end
end

function Canvas.ShowFog(self, p, t)
	local tex = t.tex
	local f = p.frame
	if not tex then
		-- (the zone's soft outline over every tile, as over the zone's own art: a piece's picture is cut square where
		-- it meets the next zone, and would lie over it)
		local outline = p.mask
		if not outline then
			outline = f:CreateMaskTexture()
			outline:SetTexture(T.OUTLINES .. (p.zone.label and p.zone.id or "city"), "CLAMPTOBLACKADDITIVE",
				"CLAMPTOBLACKADDITIVE")
			outline:SetAllPoints(f)
			p.mask = outline
		end
		-- its shape: the piece's own picture as a mask, the size of the whole file (the tile shows its part of it)
		local mask = f:CreateMaskTexture()
		mask:SetSize(t.w / t.u, t.h / t.v)
		mask:SetPoint("TOPLEFT", f, "TOPLEFT", t.x, -t.y)
		t.fogMask = mask
		tex = f:CreateTexture(nil, "ARTWORK", nil, 0)
		tex:SetTexture(T.FOG .. "night")
		tex:SetSize(t.w, t.h)
		tex:SetAlpha(0)
		tex:AddMaskTexture(mask)
		pcall(tex.AddMaskTexture, tex, outline)   -- (a second mask refused: the piece's own shape alone, no error)
		t.tex = tex
		t.clouds, t.drifts, t.place = {}, {}, p
		self.stats.made = self.stats.made + 1
	end
	tex:SetPoint("TOPLEFT", f, "TOPLEFT", t.x, -t.y)
	tex:Show()
	t.shown = true
	if not t.set then
		Load(self, t)
	else
		Canvas.FogClouds(self, t)
	end
end

-- a shown tile's clouds as the zoom has them (self.fogClouds: from T.FOG_CLOUDS_FROM on): made the first time
-- (after the tile's file is set: a few tiles a frame, the loader's pace), faded in, drifting; out below that zoom
function Canvas.FogClouds(self, t)
	local on = self.fogClouds and t.shown
	local clouds, f = t.clouds, t.place.frame
	if on and #clouds == 0 then
		for i, c in ipairs(T.FOG_CLOUDS) do
			local ct = f:CreateTexture(nil, "ARTWORK", nil, i)
			ct:SetTexture(T.FOG .. "cloud", "REPEAT", "REPEAT")
			ct:SetTexCoord(t.wx0 / c[1], t.wx1 / c[1], t.wy0 / c[1], t.wy1 / c[1])
			ct:SetSize(t.w, t.h)
			ct:SetAlpha(0)
			ct:AddMaskTexture(t.fogMask)
			pcall(ct.AddMaskTexture, ct, t.place.mask)
			clouds[i] = ct
			Anim:To(ct, "alpha", c[5], T.FADE)
		end
	end
	for i, ct in ipairs(clouds) do
		if on then
			ct:SetPoint("TOPLEFT", f, "TOPLEFT", t.x, -t.y)
			ct:Show()
		else
			ct:Hide()
			ct:ClearAllPoints()
			if t.drifts[i] then
				Anim:StopGroup(t.drifts[i])
			end
		end
	end
	t.cloudsOn = self.fogClouds
	if on then
		FogDrift(t)
	end
end

function Canvas.HideFog(t)
	local tex = t.tex
	if tex then
		tex:Hide()
		tex:ClearAllPoints()
		for i, ct in ipairs(t.clouds) do
			ct:Hide()
			ct:ClearAllPoints()
			if t.drifts[i] then
				Anim:StopGroup(t.drifts[i])
			end
		end
	end
	t.shown = false
end

-- a fog tile's file set (the loader): the piece's picture into its mask; then its ground faded in, its clouds made
function Canvas.SetFog(self, t)
	t.fogMask:SetTexture(t.file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "TRILINEAR")
	t.set = true
	Anim:To(t.tex, "alpha", t.alpha or 1, T.FADE)
	Canvas.FogClouds(self, t)
end

-- Animated Fog switched (Map.lua): the shown tiles' clouds drifting or still
function Canvas:FogMotion()
	for _, p in ipairs(self.places or EMPTY) do
		if p.kind == "fog" and p.tiles then
			for _, t in ipairs(p.tiles) do
				if t.shown and t.set then
					FogDrift(t)
				end
			end
		end
	end
end

-- a tile out of its place's list and off the screen for good (its piece found)
local function FogDrop(p, t)
	if t.tex then
		Anim:Stop(t.tex, "alpha")
		for _, ct in ipairs(t.clouds) do
			Anim:Stop(ct, "alpha")
		end
		Canvas.HideFog(t)
	end
	t.shown, t.gone = false, true
	local tiles = p.tiles
	for i = #tiles, 1, -1 do
		if tiles[i] == t then
			table.remove(tiles, i)
			break
		end
	end
end

local fogOf = setmetatable({}, { __mode = "k" })   -- a fog place by its frame (the blow's steps find it here)

-- one blow done: its tiles gone, its clearing kept for the next
local function FogBlown(self, p, b)
	for _, t in ipairs(b.tiles) do
		if b.hole and t.tex then
			t.tex:RemoveMaskTexture(b.hole)
			for _, ct in ipairs(t.clouds) do
				ct:RemoveMaskTexture(b.hole)
			end
		end
		FogDrop(p, t)
	end
	if b.hole then
		b.hole:ClearAllPoints()
		local spare = self.fogHoles
		spare[#spare + 1] = b.hole
	end
end

-- the blows of a place, each by its own time: the clearing grown, what is left thinned (plain: thinned alone)
local function FogBlowStep(frame)
	local p = fogOf[frame]
	local list = p and p.blows
	if not list then
		return
	end
	local now = GetTime()
	for _, b in ipairs(list) do
		local e = (now - b.at) / b.secs
		if e > 0 and not b.done then
			e = min(e, 1)
			local left = b.hole and (1 - e * e) or (1 - e)
			if b.hole then
				local s = (1 - (1 - e) ^ 3) * b.size
				b.hole:SetSize(max(s, 0.001), max(s, 0.001))
			end
			for _, t in ipairs(b.tiles) do
				t.tex:SetAlpha(T.FOG_ALPHA * left)
				for i, ct in ipairs(t.clouds) do
					ct:SetAlpha(T.FOG_CLOUDS[i][5] * left)
				end
			end
		end
	end
end

local function FogBlowDone(frame)
	local p = fogOf[frame]
	local list = p and p.blows
	if not list then
		return
	end
	p.blows = nil
	for _, b in ipairs(list) do
		FogBlown(p.canvas, p, b)
	end
end

-- the pieces found (p.pending[piece] = when) that show now: each blown away in its turn; the ones long found and
-- never in view since, gone without it. Asked after a cull of the place
function Canvas.FogKick(self, p)
	local now = GetTime()
	local list, last = p.blows, 0
	for _, b in ipairs(list or EMPTY) do
		last = max(last, b.at + b.secs)
	end
	local plain = Canvas.fogMotion == false
	local started = false
	for piece, at in pairs(p.pending) do
		local late = now - at > T.FOG_PENDING
		local shown, tiles = false, nil
		for _, t in ipairs(late and EMPTY or p.tiles) do
			if t.piece == piece and t.shown and t.set then
				shown = true
				break
			end
		end
		if shown or late then
			p.pending[piece] = nil
			-- (the tiles not on the screen yet go at once: nothing of them to blow away)
			for i = #p.tiles, 1, -1 do
				local t = p.tiles[i]
				if t.piece == piece then
					if shown and t.shown and t.set then
						tiles = tiles or {}
						tiles[#tiles + 1] = t
					else
						FogDrop(p, t)
					end
				end
			end
		end
		if tiles then
			local b = { tiles = tiles, secs = plain and T.FOG_FADE or T.FOG_BLOW }
			b.at = max(now + T.FOG_BLOW_WAIT, last - b.secs + T.FOG_BLOW_NEXT)
			last = b.at + b.secs
			-- the clearing's middle: where you stand, kept inside the piece's tiles; no place of yours: their middle
			local x0, y0, x1, y1 = tiles[1].x, tiles[1].y, tiles[1].x + tiles[1].w, tiles[1].y + tiles[1].h
			for _, t in ipairs(tiles) do
				t.blown = true
				Anim:Stop(t.tex, "alpha")
				for _, ct in ipairs(t.clouds) do
					Anim:Stop(ct, "alpha")
				end
				x0, y0, x1, y1 = min(x0, t.x), min(y0, t.y), max(x1, t.x + t.w), max(y1, t.y + t.h)
			end
			local you = self.you
			local ox = you and you[1] and min(max(you[1] - p.left, x0), x1) or (x0 + x1) / 2
			local oy = you and you[2] and min(max(you[2] - p.top, y0), y1) or (y0 + y1) / 2
			if not plain then
				local spare = self.fogHoles
				local hole = spare[#spare]
				if hole then
					spare[#spare] = nil
				else
					hole = self.root:CreateMaskTexture()
					hole:SetTexture(T.FOG .. "hole", "CLAMP", "CLAMP")
				end
				hole:ClearAllPoints()
				hole:SetPoint("CENTER", p.frame, "TOPLEFT", ox, -oy)
				hole:SetSize(0.001, 0.001)
				local ok = true
				for _, t in ipairs(tiles) do
					ok = ok and pcall(t.tex.AddMaskTexture, t.tex, hole)
					for _, ct in ipairs(t.clouds) do
						ok = ok and pcall(ct.AddMaskTexture, ct, hole)
					end
				end
				-- (the clearing's full size: its clear middle past the piece's farthest corner)
				local far = max(ox - x0, x1 - ox, 0) ^ 2 + max(oy - y0, y1 - oy, 0) ^ 2
				b.hole, b.size = hole, 2 * (far ^ 0.5) / T.FOG_CLEAR
				b.masked = ok
			end
			list = list or {}
			list[#list + 1] = b
			started = true
		end
	end
	if not next(p.pending) then
		p.pending = nil
	end
	if started then
		p.blows, p.canvas = list, self
		fogOf[p.frame] = p
		Anim:Drive(p.frame, FogBlowStep, max(last - now, 0.01), "linear", FogBlowDone)
	end
end

-- the fog after an exploration: a place whose tiles are made marks the pieces found since (p.pending) -- blown away
-- when they next show (FogKick)
function Canvas.FogExplored(self, p)
	local data = ns.MapData
	local pieces = data and data.pieces and data.pieces[p.zone.artID]
	if not (pieces and p.fogged) then
		return
	end
	local seen = Canvas.Seen(p.zone)
	local now = GetTime()
	for i in pairs(p.fogged) do
		local q = pieces[i]
		if q and seen[Canvas.PieceKey(q)] then
			p.fogged[i] = nil
			p.pending = p.pending or {}
			p.pending[i] = now
		end
	end
end

local function Overlaps(ax0, ay0, ax1, ay1, b)
	return ax1 > b[1] and ax0 < b[3] and ay1 > b[2] and ay0 < b[4]
end

local function HidePlace(p)
	if not p.live then
		return
	end
	p.live = false
	for _, t in ipairs(p.tiles or {}) do
		if t.shown then
			HideTile(t)
		end
	end
	p.frame:Hide()
	p.frame:ClearAllPoints()
end

-- the maps and their tiles against the cull box: in, made and anchored; out, hidden and unanchored
local function Cull(self)
	local box = self.box
	local live, shown = 0, 0
	for _, p in ipairs(self.places) do
		if (p.alpha > 0 or p.warm) and Overlaps(p.left, p.top, p.right, p.bottom, box) then
			if not p.tiles then
				MakeTiles(p)
			end
			if not p.live then
				p.live = true
				if not p.frame then
					CaveFrame(self, p)
				end
				p.frame:SetPoint("TOPLEFT", self.root, "TOPLEFT", p.left, -p.top)
				p.frame:Show()
				if p.kind == "waves" then
					self:WaveLoop(p)   -- (2.1.98: its loop, as it comes into view)
				end
			end
			live = live + 1
			-- (a ground level kept warm only keeps the files it has: none fetched for it)
			local keepOnly = p.warm and p.alpha == 0 and not p.sky
			for _, t in ipairs(p.tiles) do
				if Overlaps(t.wx0, t.wy0, t.wx1, t.wy1, box) then
					if not t.shown and not keepOnly then
						ShowTile(self, p, t)
					elseif t.fog and t.set and not t.blown and t.cloudsOn ~= self.fogClouds then
						Canvas.FogClouds(self, t)   -- (2.1.107: its clouds in or out as the zoom crossed their line)
					end
					shown = shown + 1
				elseif t.shown then
					HideTile(t)
				end
			end
			if p.pending then
				Canvas.FogKick(self, p)   -- (2.1.107: its pieces found since, blown away now that they show)
			end
		else
			HidePlace(p)
		end
	end
	self.stats.live, self.stats.shown = live, shown
	self.stats.culls = self.stats.culls + 1
end

-- the cull box: the view and a margin round it, cut again near its edge or after a big zoom step
local function NeedCut(self, x0, y0, x1, y1)
	local box = self.box
	if not box[5] then
		return true
	end
	local vw, vh = x1 - x0, y1 - y0
	local ex, ey = vw * T.CULL_EDGE, vh * T.CULL_EDGE
	if x0 - ex < box[1] or y0 - ey < box[2] or x1 + ex > box[3] or y1 + ey > box[4] then
		return true
	end
	local ratio = self.z / box[5]
	return ratio > T.CULL_ZOOM or ratio < 1 / T.CULL_ZOOM
end

-- Track the zone under the view's centre for ViewMap, without changing the artwork's drawing order.
-- Raising the focused zone used to replace overlapping borders whenever a pan crossed into another zone.
local function Focus(self)
	local path = self:Path(self.cw / 2, self.ch / 2, self.focusPath)
	local f
	for i = #path, 1, -1 do
		if path[i].kind == "zone" then
			f = path[i]
			break
		end
	end
	self.focus = f
end

-- 0 below a, 1 past b, a smoothstep between (2026-10-21: each fade eases in and out, no kink at its ends)
local function Ramp(v, a, b)
	if v <= a then
		return 0
	elseif v >= b then
		return 1
	end
	local t = (v - a) / (b - a)
	return t * t * (3 - 2 * t)
end

local function Quant(a)
	return floor(a * T.QUANT + 0.5) / T.QUANT
end

-- (2.1.98) a painted place's alpha: the sea always; a level when it is the coarsest (always under), the one whose pixel
-- comes nearest a canvas pixel without growing past it, or the next coarser (shown while the finer one's files come
-- in); the towns by their zoom
local LOG2 = log(2)

-- (2.1.104) the level a painted map wants at this zoom: the one whose pixel comes nearest a canvas pixel without
-- growing past it; zooming out, the sharper one it held until PAINT_HOLD of a level past the step
local function PaintWant(self, p, pxPerUnit)
	local ppx = pxPerUnit * p.unit   -- (canvas px a level-0 pixel)
	local lv = ppx >= 1 and 0 or log(1 / ppx) / LOG2
	local want = min(p.maxL, floor(lv))
	local held = self.paintHeld and self.paintHeld[p.map]
	if held and held < want and lv < held + 1 + T.PAINT_HOLD then
		want = held
	end
	return want
end

local function PaintAlpha(p, pxPerUnit, town, want)
	if p.kind == "paintsea" or p.kind == "paintocean" then
		return 1
	elseif p.kind == "towns" then
		return town
	end
	if p.kind == "waves" then
		return pxPerUnit * p.unit >= 1 and 1 or 0   -- (over the sharpest level only: the coarser ones wear the first
	end                                           -- phase painted in)
	if p.sky then
		-- (2.1.104) a map in the sky (Zephras Isle): its painting is see-through round its land, its clouds and
		-- shadows half so -- one level at a time, or two would lay them twice (its others kept loaded: PaintWarm)
		return p.lod == want and 1 or 0
	end
	return (p.lod == p.maxL or p.lod == want or p.lod == want + 1) and 1 or 0
end

-- (2.1.104; the user: "zephras isle flickering when zooming in and out") a painted level not shown but kept loaded
-- in view (its frame at alpha 0, its files set), so it comes back in the frame it is wanted, never a blank or a
-- fade: every level of a map in the sky (a handful of files: one shown alone has nothing under it while the next
-- comes in), and on the ground the sharper level just left (zooming back in is instant). Only files already set stay
-- for the ground's; a map in the sky's are fetched too
local function PaintWarm(p, want)
	if p.kind ~= "paint" then
		return false
	end
	if p.sky then
		return true
	end
	return p.lod == want - 1 and p.live == true
end

-- the detail by zoom: each map's alpha, set on a change; true when one came in or went out
local function Detail(self, viewW)
	if self.dungeon then
		-- (a dungeon's plan: the same at every zoom, the ground faint; of its wings the one shown)
		local flipped = false
		for _, p in ipairs(self.places) do
			local a = p.kind == "minimap" and T.DUNGEON_GROUND or ((not p.wing or p.wing == self.wing) and 1 or 0)
			if a ~= p.alpha then
				flipped = flipped or (a > 0) ~= (p.alpha > 0)
				p.alpha = a
				if p.frame then
					p.frame:SetAlpha(a)
				end
			end
		end
		return flipped
	end
	local z = self.z
	local world = 1   -- (B: the ground at every zoom)
	local cont = Quant(Ramp(z, T.CONT_IN[1], T.CONT_IN[2]) * (1 - Ramp(z, T.CONT_OUT[1], T.CONT_OUT[2])))
	-- (M3: only where the data has the minimap's ground; over the zones' art, which stays under it)
	local mini = self.hasMini and Quant(T.MINI_MIX * Ramp(z, T.MINI_IN[1], T.MINI_IN[2])
		+ (T.MINI_DEEP_MIX - T.MINI_MIX) * Ramp(z, T.MINI_DEEP[1], T.MINI_DEEP[2])) or 0
	local zone = Quant(Ramp(z, T.ZONE_IN[1], T.ZONE_IN[2]))
	local cave = (self.hasCaves and self.cavesOn ~= false and mini > 0) and Quant(Ramp(z, T.CAVE_IN[1], T.CAVE_IN[2])) or 0
	-- (2.1.98) the painted map: on unless switched off (Map.lua's layers page), where its data is
	local paintOn = self.hasPaint and self.painted ~= false
	local town = paintOn and Quant(Ramp(z, T.TOWN_IN[1], T.TOWN_IN[2])) or 0
	local pxPerUnit = self.cw / max(viewW, 1e-6)
	local flipped = false
	-- (2.1.107) the fog's clouds from their zoom on: the tiles in view take them on or off at the cut
	local clouds = z >= T.FOG_CLOUDS_FROM
	if clouds ~= self.fogClouds then
		self.fogClouds = clouds
		flipped = Canvas.fog and paintOn or flipped
	end
	local wants = self.paintWants
	if not wants then
		wants = {}
		self.paintWants, self.paintHeld = wants, {}
	end
	wipe(wants)
	for _, p in ipairs(self.places) do
		local a
		if p.kind == "paint" or p.kind == "paintsea" or p.kind == "paintocean" or p.kind == "towns" or p.kind == "waves" then
			local want
			if p.kind == "paint" then
				want = wants[p.map]
				if not want then
					want = PaintWant(self, p, pxPerUnit)
					wants[p.map] = want
				end
			end
			a = paintOn and PaintAlpha(p, pxPerUnit, town, want) or 0
			local warm = paintOn and a == 0 and PaintWarm(p, want) or false
			if warm ~= (p.warm or false) then
				p.warm = warm
				flipped = true
			end
		elseif p.kind == "fog" then
			-- (2.1.107) the fog where the painting stands in for the zone's art, in as the zones' own art came in
			a = (Canvas.fog and paintOn and p.zone.painted) and (p.zone.isle and world or zone) or 0
		elseif paintOn and p.painted then
			a = 0   -- (the client's art the painting stands in for)
		elseif p.kind == "world" then
			a = world
		elseif p.kind == "continent" then
			a = cont
		elseif p.kind == "minimap" then
			a = mini
		elseif p.kind == "cave" then
			a = cave
		elseif p.kind == "city" then
			a = Quant(min(zone, Ramp(p.w / viewW, T.CITY_IN[1], T.CITY_IN[2])))
		elseif p.isle then
			a = world   -- (qu-03: its own land at every zoom; no continent's painting stands in for it)
		else
			a = zone
		end
		if a ~= p.alpha then
			if (a > 0) ~= (p.alpha > 0) then
				flipped = true
			end
			p.alpha = a
			if p.frame and p.kind ~= "waves" then   -- (a cave's frame waits until it comes into view; the waves'
				p.frame:SetAlpha(a)                  -- alpha their loop's)
			end
		end
	end
	for map, want in pairs(wants) do
		self.paintHeld[map] = want
	end
	local water, wa = self.water, paintOn and 0 or mini
	if water and water.alpha ~= wa then
		water.alpha = wa
		if wa > 0 and not water.set then
			water.tex:SetTexture(water.file)
			water.set = true
		end
		water.tex:SetAlpha(wa)
		water.tex:SetShown(wa > 0)
	end
	return flipped
end

--------------------------------------------------------------------------------
-- The view: one transform
--------------------------------------------------------------------------------

function Canvas:Size()
	local w, h = Finite(self.frame:GetWidth()), Finite(self.frame:GetHeight())
	if not (w and h) or w <= 1 or h <= 1 then
		return nil
	end
	self.cw, self.ch = w, h
	self.k1 = min(w / self.W, h / self.H)
	local px = T.DUNGEON_PX
	local wing = self.dungeon and type(self.dungeon.wings) == "table" and self.dungeon.wings[self.wing or 1]
	if type(wing) == "table" and type(wing.art) == "table" and type(wing.rect) == "table" then
		px = T.DRAWN_ZOOM * (Finite(wing.art[1]) or 0) / max(1, wing.rect[3] - wing.rect[1])   -- (a drawing: its own)
	end
	self.zMax = self.dungeon and max(1, px / self.k1) or max(T.MAX_ZOOM, T.MAX_PX / self.k1)
	return w, h
end

function Canvas:Clamp(cx, cy, z)
	z = min(max(z or 1, 1), self.zMax or 1)
	local k = self.k1 * z
	local vw, vh = self.cw / k, self.ch / k
	-- (the whole world in view: it stays centred; closer, the view stays within what is drawn)
	local b = self.bounds
	if vw >= self.W or not b then
		cx = self.W / 2
	else
		cx = min(max(cx, b[1] + vw / 2), b[3] - vw / 2)
	end
	if vh >= self.H or not b then
		cy = self.H / 2
	else
		cy = min(max(cy, b[2] + vh / 2), b[4] - vh / 2)
	end
	return cx, cy, z
end

function Canvas:SetView(cx, cy, z)
	if not (self.places and self.cw) then
		return
	end
	local t0 = debugprofilestop()
	cx, cy, z = self:Clamp(cx, cy, z)
	self.cx, self.cy, self.z = cx, cy, z
	local k = self.k1 * z
	local root = self.root
	root:SetScale(k)
	root:ClearAllPoints()
	root:SetPoint("TOPLEFT", self.frame, "TOPLEFT", self.cw / (2 * k) - cx, cy - self.ch / (2 * k))
	local vw, vh = self.cw / k, self.ch / k
	local x0, y0 = cx - vw / 2, cy - vh / 2
	local x1, y1 = x0 + vw, y0 + vh
	local flipped = Detail(self, vw)
	if flipped or NeedCut(self, x0, y0, x1, y1) then
		local box, mx, my = self.box, vw * T.CULL_MARGIN, vh * T.CULL_MARGIN
		box[1], box[2], box[3], box[4], box[5] = x0 - mx, y0 - my, x1 + mx, y1 + my, z
		Cull(self)
		Focus(self)
		self.cuts = self.cuts + 1   -- (the pins gather again)
	end
	local s = self.stats
	local ms = debugprofilestop() - t0
	s.views = s.views + 1
	s.lastMs = ms
	if ms > s.maxMs then
		s.maxMs = ms
	end
	-- (a frame's time while the view moves: from the last view set to this one, within a move)
	if self.moving then
		if s.lastAt then
			local frame = t0 - s.lastAt
			if frame < 250 then
				s.moveFrames = s.moveFrames + 1
				s.moveSum = s.moveSum + frame
				if frame > s.moveMax then
					s.moveMax = frame
				end
			end
		end
		s.lastAt = t0
	end
	if self.onView then
		self.onView(self)
	end
end

-- a map's position (0..1 on uiMapID) in world units: a laid map's place, else the map's rect on the world (a city's
-- or a cave's map the client places there), read once; nil where the client places it nowhere (an instance's own).
-- (2.1.17) A plan's canvas places only the client's map it is made from (byID): never the world's maps
function Canvas:ToWorld(id, x, y)
	id, x, y = Finite(id), Finite(x), Finite(y)
	if not (id and x and y and self.places) then
		return nil
	end
	local r = self.byID[id] or self.rects[id]
	if r == nil and self.dungeon then
		r = false
		self.rects[id] = r
	end
	if r == nil then
		local x0, x1, y0, y1 = Rect(id, T.WORLD)
		r = x0 and { left = x0 * self.W, top = y0 * self.H, w = (x1 - x0) * self.W, h = (y1 - y0) * self.H } or false
		-- (qu-03) a map the client places on an isle (another map of Zephras Isle's world): carried through the isle
		for _, q in ipairs(not r and self.isles or EMPTY) do
			local a0, a1, b0, b1 = Rect(id, q.id)
			if a0 then
				r = { left = q.left + a0 * q.w, top = q.top + b0 * q.h, w = (a1 - a0) * q.w, h = (b1 - b0) * q.h }
				break
			end
		end
		self.rects[id] = r
	end
	if not r then
		return nil
	end
	return r.left + x * r.w, r.top + y * r.h
end

-- a canvas point (from its top left) in world units
function Canvas:Point(x, y)
	local k = self.k1 * self.z
	return self.cx + (x - self.cw / 2) / k, self.cy + (y - self.ch / 2) / k
end

-- where the cursor is on the canvas (from its top left, canvas units), or nil off it or unread (the one screen-rect
-- reader, MelloUI.Safe.ScreenRect: screen pixels, as the cursor's)
function Canvas:Cursor()
	local l, b, r, t = ScreenRect(self.frame)
	if not (l and self.cw) or r <= l or t <= b then
		return nil
	end
	local cx, cy = GetCursorPosition()
	cx, cy = Finite(cx), Finite(cy)
	if not (cx and cy) or cx < l or cx > r or cy < b or cy > t then
		return nil
	end
	return (cx - l) * self.cw / (r - l), (t - cy) * self.ch / (t - b)
end

--------------------------------------------------------------------------------
-- The glide: a zoom about the one point both views share, eased in log zoom
--------------------------------------------------------------------------------

local function GlideStep(frame, share)
	local self = byFrame[frame]
	local g = self and self.g
	if not g then
		return
	end
	local z = exp(g.lz0 + (g.lz1 - g.lz0) * share)
	local cx, cy
	if g.pan then
		cx, cy = g.cx0 + (g.cx1 - g.cx0) * share, g.cy0 + (g.cy1 - g.cy0) * share
	else
		local q = g.z0 / z
		cx, cy = g.px + (g.cx0 - g.px) * q, g.py + (g.cy0 - g.py) * q
	end
	self:SetView(cx, cy, z)
end

-- A move came to rest: update the zone in view, keeping the artwork's drawing order.
local function Rest(self)
	self.moving = false
	self.stats.lastAt = nil
	self:Refocus()
	if self.onRest then
		self.onRest(self)
	end
end

local function GlideDone(frame)
	local self = byFrame[frame]
	if self then
		self.gliding = false
		Rest(self)
	end
end

local function StopGlide(self)
	if self.gliding then
		Anim:Stop(self.frame, "drive")
		self.gliding = false
	end
end

local function StopChase(self)
	if self.chasing then
		self.chase:Stop()
		self.chasing = false
	end
end

function Canvas:Glide(cx, cy, z, seconds, easing)
	if not self.cx then
		return
	end
	StopChase(self)   -- (the wheel's chase gives way where it is)
	cx, cy, z = self:Clamp(cx, cy, z)
	local g = self.g
	g.cx0, g.cy0, g.z0 = self.cx, self.cy, self.z
	g.cx1, g.cy1, g.z1 = cx, cy, z
	g.lz0, g.lz1 = log(g.z0), log(z)
	-- (the fixed point: P = (c1 k1 - c0 k0) / (k1 - k0); a pure pan when the zoom stays)
	g.pan = abs(z / g.z0 - 1) < 1e-3
	if not g.pan then
		g.px = (cx * z - g.cx0 * g.z0) / (z - g.z0)
		g.py = (cy * z - g.cy0 * g.z0) / (z - g.z0)
	end
	self.gliding, self.moving = true, true
	self.stats.lastAt = nil
	Anim:Drive(self.frame, GlideStep, seconds or T.GLIDE_SECONDS, easing or "inOutQuad", GlideDone)
end

-- Update the zone in view after a glide or drag comes to rest.
function Canvas:Refocus()
	if self.places and self.cx then
		Focus(self)
	end
end

-- a glide or the wheel's chase stopped where it is
function Canvas:Stop()
	if self.gliding or self.chasing then
		StopGlide(self)
		StopChase(self)
		self.moving = false
		self.stats.lastAt = nil
	end
end

-- (a drag let go at speed, canvas px a second) the view runs on and eases out: outCubic starts at three times its
-- mean speed, so a run of a third of its time at the drag's speed starts at that speed. Not under Reduce Motion, nor
-- while the wheel's chase runs (it carries the view on itself); true when it runs
function Canvas:Fling(vx, vy)
	if Anim.reduceMotion or self.chasing or not self.cx then
		return false
	end
	local run = T.FLING_SECONDS / 3 / (self.k1 * self.z)
	self:Glide(self.cx - vx * run, self.cy - vy * run, self.z, T.FLING_SECONDS, "outCubic")
	return true
end

--------------------------------------------------------------------------------
-- The wheel (2026-10-21, the user: "do the OpenMap zoom changes"): a chase in log zoom by MelloUI.Anim's glide --
-- each notch moves its goal and the zoom closes the same share of the gap at any frame rate (ZOOM_RATE), so a fast
-- spin is one motion -- about an anchor: a world point held under a canvas point (the cursor at the notch; a drag
-- carries it on, Hold)
--------------------------------------------------------------------------------

local LOG_UNITS = 1000   -- the chase's offsets: log zoom times this (the glide settles within half of one)

local function ChaseGet(frame)
	local self = byFrame[frame]
	return self and log(self.z) * LOG_UNITS or 0
end

local function ChaseRange(frame)
	local self = byFrame[frame]
	return self and log(self.zMax or 1) * LOG_UNITS or 0
end

local function ChaseSet(frame, v)
	local self = byFrame[frame]
	if not self then
		return
	end
	local a, z = self.anchor, exp(v / LOG_UNITS)
	local k = self.k1 * z
	self:SetView(a.wx - (a.x - self.cw / 2) / k, a.wy - (a.y - self.ch / 2) / k, z)
	if self.chasing and v == self.chase.target then   -- (there: its last step, a jump, Reduce Motion)
		self.chasing = false
		Rest(self)
	end
end

function Canvas:ZoomAt(x, y, notches)
	if not self.cx then
		return
	end
	local chase = self.chase
	if not chase then   -- (made at the first notch)
		chase = Anim:Glide(self.frame, { get = ChaseGet, set = ChaseSet, range = ChaseRange, rate = T.ZOOM_RATE })
		self.chase = chase
	end
	StopGlide(self)   -- (a click's glide gives way where it is)
	local a = self.anchor
	a.wx, a.wy = self:Point(x, y)
	a.x, a.y = x, y
	local from = self.chasing and chase.target or log(self.z) * LOG_UNITS
	self.chasing, self.moving = true, true
	self.stats.lastAt = nil
	chase:To(from + notches * log(T.STEP) * LOG_UNITS)
end

-- (a drag) the world point (wx, wy) held under the canvas point (x, y): the view moved there at once, and the
-- wheel's chase, while it runs, goes on about it
function Canvas:Hold(wx, wy, x, y)
	local a = self.anchor
	a.wx, a.wy, a.x, a.y = wx, wy, x, y
	local k = self.k1 * self.z
	self:SetView(wx - (x - self.cw / 2) / k, wy - (y - self.ch / 2) / k, self.z)
end

-- the zoom that shows a box of world units, and its centre (2.1.0: the quest log's column beside the map, never over
-- it: the whole canvas shows)
function Canvas:FitBox(x0, y0, x1, y1)
	local z = min(self.cw / ((x1 - x0) * T.FIT_ROOM), self.ch / ((y1 - y0) * T.FIT_ROOM)) / self.k1
	return (x0 + x1) / 2, (y0 + y1) / 2, z
end

-- the zoom that shows a whole map (a continent: its land), and its centre
function Canvas:FitOf(p)
	local x0, y0, x1, y1 = p.left, p.top, p.right, p.bottom
	local land = p.land
	if land then
		x0, y0, x1, y1 = land[1], land[2], land[3], land[4]
	end
	return self:FitBox(x0, y0, x1, y1)
end

function Canvas:Fit(id, seconds)
	local p = self.byID and self.byID[id]
	if p then
		local cx, cy, z = self:FitOf(p)
		self:Glide(cx, cy, z, seconds)
	end
end

-- (M4) the map under the view's middle: the zone there once the zones' art shows (ZONE_IN), else the continent there;
-- nil over the sea. Read from the path kept for the focus (made again at each cut: no lookups per frame). The Quest
-- List's Current zone in the map's column, and other addons' OnViewChanged (MapAddonPins.lua)
function Canvas:ViewMap()
	local focus = self.focus
	if focus and focus.id and self.z >= T.ZONE_IN[1] then
		return focus.id
	end
	local path = self.focusPath
	for i = #path, 1, -1 do
		if path[i].kind == "continent" or path[i].isle then   -- (qu-03: an isle is its own continent)
			return path[i].id
		end
	end
	return nil
end

-- (qu-03) the isle MelloUI lays on `top` (the world) under a world point: on its land (its pieces), or nil -- the
-- client's shapes know no place for it
local function IsleAt(self, top, wx, wy)
	for _, p in ipairs(self.isles or EMPTY) do
		if p.parent == top.id and p.hit and wx >= p.left and wx <= p.right and wy >= p.top and wy <= p.bottom then
			for _, b in ipairs(p.hit) do
				if wx >= b[1] and wx <= b[3] and wy >= b[2] and wy <= b[4] then
					return p
				end
			end
		end
	end
	return nil
end

-- the maps under a canvas point, the world first, each one in by the client's own shapes
function Canvas:Path(x, y, out)
	local wx, wy = self:Point(x, y)
	return self:PathWorld(wx, wy, out)
end

-- the same at a world point (world units)
function Canvas:PathWorld(wx, wy, out)
	out = out or {}
	wipe(out)
	local p = self.byID and self.byID[T.WORLD]
	while p do
		out[#out + 1] = p
		local u, v = (wx - p.left) / p.w, (wy - p.top) / p.h
		local ok, info = pcall(C_Map.GetMapInfoAtPosition, p.id, u, v)
		local id = ok and type(info) == "table" and Finite(info.mapID)
		local nextP = id and id ~= p.id and self.byID[id] or IsleAt(self, p, wx, wy)
		-- (only a map that lies within the one before it: a step in, never sideways)
		if nextP and nextP.area < p.area then
			p = nextP
		else
			p = nil
		end
	end
	return out
end

-- (after M4) the deepest map at a world point other than the world (a zone, a city, a continent), or nil: an
-- objective mark's map for its waypoint
local placePath = {}
function Canvas:PlaceAt(wx, wy)
	local path = self:PathWorld(wx, wy, placePath)
	local p = path[#path]
	return (p and p.kind ~= "world") and p or nil
end

-- the next map in under the point: the first on its path that the view does not show whole yet
function Canvas:Deeper(x, y)
	local path = self:Path(x, y, self.path)
	for _, p in ipairs(path) do
		local cx, cy, z = self:FitOf(p)
		if z > self.z * 1.05 then
			self:Glide(cx, cy, z)
			return p
		end
	end
	return nil
end

-- one map out: the deepest on the path under the view's centre that shows more than the view does now
function Canvas:Out()
	local path = self:Path(self.cw / 2, self.ch / 2, self.path)
	for i = #path, 1, -1 do
		local p = path[i]
		local cx, cy, z = self:FitOf(p)
		if z < self.z * 0.95 then
			self:Glide(cx, cy, z)
			return p
		end
	end
	local cx, cy = self:Clamp(self.W / 2, self.H / 2, 1)
	self:Glide(cx, cy, 1)
	return nil
end

-- (2.1.0) a dungeon's plan: the wing shown (its places in, the others' out at once)
function Canvas:SetWing(w)
	if self.dungeon and w ~= self.wing then
		self.wing = w
		self:Size()   -- (its closest zoom: a drawn floor's own)
		if self.cx then
			self.box[5] = nil
			self:SetView(self.cx, self.cy, self.z)
		end
	end
end

-- (2.1.0) every place out of view and the files that may go let go: a dungeon's plan left for the world; laid again
-- when it shows
function Canvas:Release()
	for _, p in ipairs(self.places or EMPTY) do
		HidePlace(p)
	end
	self.box[5] = nil
end

-- the explored pieces read again (MAP_EXPLORATION_UPDATED): the maps whose tiles are made drop their pieces;
-- (2.1.107) a fog place marks the pieces found since, blown away from (wx, wy), where you stand (a world point, or nil)
function Canvas:Explored(wx, wy)
	Canvas.explored = Canvas.explored + 1
	local you = self.you
	you[1], you[2] = Finite(wx), Finite(wy)
	for _, p in ipairs(self.places or {}) do
		local tiles = p.tiles
		if p.kind == "fog" then
			if tiles then
				Canvas.FogExplored(self, p)
			end
		elseif tiles and p.baseCount then
			for i = #tiles, p.baseCount + 1, -1 do
				local t = tiles[i]
				if t.tex then
					HideTile(t)
					t.tex:SetTexture(nil)
				end
				tiles[i] = nil
			end
			Canvas.AddExplored(p)
		end
	end
	if self.cx then
		self.box[5] = nil
		self:SetView(self.cx, self.cy, self.z)
	end
end

--------------------------------------------------------------------------------
-- The file queue: a few files a frame, each faded in; runs only while files wait
--------------------------------------------------------------------------------

local function Loader_OnUpdate(loader)
	local self = loader.canvas
	local q = self.queue
	local n, done = #q, 0
	local i = 1
	while i <= n and done < T.LOAD_PER_FRAME do
		local t = q[i]
		t.queued = false
		if t.shown and not t.set then
			if t.fog then
				Canvas.SetFog(self, t)   -- (2.1.107: its file is its mask's)
			else
				t.tex:SetTexture(t.file, t.wrap, t.wrap, "TRILINEAR")
				t.set = true
				Anim:To(t.tex, "alpha", t.alpha or 1, T.FADE)
			end
			done = done + 1
			self.stats.files = self.stats.files + 1
		end
		i = i + 1
	end
	-- (the rest moved down: no new table)
	local k = 0
	for j = i, n do
		k = k + 1
		q[k] = q[j]
	end
	for j = k + 1, n do
		q[j] = nil
	end
	if k == 0 then
		loader:Hide()
	end
end

--------------------------------------------------------------------------------
-- The canvas
--------------------------------------------------------------------------------

function Canvas.New(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetClipsChildren(true)
	local sea = W.Solid(frame, "BACKGROUND", "innerPanel", 1)
	sea:SetAllPoints(frame)
	local root = CreateFrame("Frame", nil, frame)
	root:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	local loader = CreateFrame("Frame", nil, frame)
	loader:Hide()
	local self = setmetatable({
		frame = frame, root = root, sea = sea, loader = loader, queue = {}, box = {}, g = {}, path = {}, rects = {}, cuts = 0, focusPath = {},
		anchor = { wx = 0, wy = 0, x = 0, y = 0 }, chase = nil, chasing = false,
		cx = nil, cy = nil, z = 1, W = 1002, H = 668, you = {}, fogHoles = {},
		stats = { made = 0, files = 0, views = 0, culls = 0, live = 0, shown = 0, lastMs = 0, maxMs = 0,
			moveFrames = 0, moveSum = 0, moveMax = 0, layoutMs = 0 },
	}, Canvas)
	loader.canvas = self
	Perf.SetScript(loader, "OnUpdate", Loader_OnUpdate)
	byFrame[frame] = self
	return self
end

-- the move's frame numbers start again (/melloperf map shows them since the last reset)
function Canvas:ResetStats()
	local s = self.stats
	s.views, s.culls, s.maxMs, s.moveFrames, s.moveSum, s.moveMax, s.lastAt = 0, 0, 0, 0, 0, 0, nil
end

function Canvas:Stats()
	local s = self.stats
	local placed, tiles = 0, 0
	for _, p in ipairs(self.places or {}) do
		placed = placed + 1
		tiles = tiles + (p.tiles and #p.tiles or 0)
	end
	s.placed, s.tiles, s.queued = placed, tiles, #self.queue
	return s
end

-- every place with its rectangle (the tests and the dump)
function Canvas:EachPlace(fn)
	for _, p in ipairs(self.places or {}) do
		fn(p)
	end
end

return Canvas
