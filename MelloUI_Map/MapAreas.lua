--------------------------------------------------------------------------------
-- MelloUI Map - the area names (2.1.107)
--
-- The user, 2026-12-01: "the map needs to have certain area names that are
-- required for exploration achievement, people are used to them and they are
-- currently missing" -- the painted map has no names inside a zone (the
-- game's own zone art named its places under the mouse). Their picks of
-- mapfog_sketch: "S I" -- every area named from the start, in the small size --
-- after "names might be a bit too big, you need to take in to consideration
-- that we have other icons shown on the map aswell, quest objectives, npcs,
-- mailboxes etc, i dont want it to get in the way".
--
-- An area is a piece of a zone's map as the client's tables have it
-- (MapData.pieces, and MapData.areas: its AreaTable ID and where its name
-- goes): the places the game's exploration counts. Its name is the client's
-- own (C_Map.GetAreaInfo: in the player's language), in the zone names'
-- lettering at T.SCALE of the face; one not explored yet stands dimmer.
--
-- Every zone's areas are named from one zoom on (T.FROM: the same for all, a
-- big zone's no sooner than a small one's), laid with every view
-- after the zone names and among the same boxes (MapLayers' LayName): each at
-- its own point or the first free place round it, clear of the other names and
-- of EVERY mark shown (MapPins' pinBoxes: quest objectives, flight masters,
-- other addons' icons and all) -- and left out at that zoom where there is no
-- such place. A capital the map names itself (MapData.towns) is not named
-- twice while its seal's name shows.
--
-- Made the first time a zone's names show; nothing runs while the window is
-- closed. The layers page's "Area names" switches the pins' layer "areas".
--
--   Areas.Labels(c, pins, boxes, n, k, x0, y0)   MapLayers' Labels calls it with every view
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Finite = MelloUI.Safe.Finite
local Text = MelloUI.Safe.Text
local W = MelloUI.Widgets
local ipairs, pcall, type, select = ipairs, pcall, type, select
local setmetatable = setmetatable

local Areas = {}
ns.Areas = Areas

local T = {
	SCALE = 0.44,      -- the names' size: this share of the 17-unit title face (the sketch's S, 7.5 units)
	-- (2.1.116; the user, 2026-12-06, with two pictures: "on some Maps the zone poi names are visible earlier than
	-- other zones ... that needs to be consistant and only appear at picture 2 zoom level") the areas named from this
	-- zoom on, in every zone alike. Before: from 0.75 of the zoom that fits the zone, so at the first picture's zoom
	-- (4.8) Feralas, Tanaris and the Barrens had their names and Silithus, Un'Goro and Dustwallow Marsh had none. The
	-- second picture's zoom is 11.6, eleven wheel notches in from the world (a notch 1.25); a notch farther out, 9.3,
	-- names none
	FROM = 10.5,
	DIM = 0.6,        -- an area not explored yet: its name this strong
	GAP = 2, PAD = 1,  -- px kept free beside a name, and above and below it
	EDGE = 24,         -- a name's point at most this far outside the view is still laid
	-- a name's places round its point (a share of its room's half width, of its height): the zone names' own
	-- thirteen (MapLayers' NAME_STEPS), then farther ones -- beside and past a town's marks, as the sketch laid them
	STEPS = { { 0, 0 }, { 0, -0.5 }, { 0, 0.5 }, { -0.6, 0 }, { 0.6, 0 }, { -0.5, -0.5 }, { 0.5, -0.5 }, { -0.5, 0.5 },
		{ 0.5, 0.5 }, { 0, -1.2 }, { 0, 1.2 }, { 0, -1.6 }, { 0, 1.6 }, { -1.1, 0 }, { 1.1, 0 }, { -1.1, -0.6 },
		{ 1.1, -0.6 }, { -1.1, 0.6 }, { 1.1, 0.6 }, { 0, -2.2 }, { 0, 2.2 }, { -1.6, 0 }, { 1.6, 0 } },
}
Areas.T = T

local zones = setmetatable({}, { __mode = "k" })   -- a zone's place -> its areas (made once)
local shown, prev = {}, {}                         -- the names shown this view and last
local stamp = 0
local capitals                                     -- the capitals the map names itself, by name

local function AreaName(id)
	local fn = C_Map and C_Map.GetAreaInfo
	if not fn then
		return nil
	end
	local ok, name = pcall(fn, id)
	name = ok and Text(name) or nil
	return name ~= "" and name or nil
end

-- a zone's areas: one a name (pieces of one name share it, at the first one's point), each with its world point
local function Build(z)
	local data = ns.MapData
	local pieces, list = data and data.pieces and data.pieces[z.artID], data and data.areas and data.areas[z.artID]
	local st = { list = {} }
	zones[z] = st
	if not (pieces and list) then
		return st
	end
	local layers = select(2, pcall(C_Map.GetMapArtLayers, z.id))
	local L = type(layers) == "table" and layers[1]
	local lw, lh = L and Finite(L.layerWidth), L and Finite(L.layerHeight)
	if not (lw and lh) or lw <= 0 or lh <= 0 then
		return st
	end
	local byName = {}
	for i = 1, #pieces do
		local id, ax, ay = Finite(list[3 * i - 2]), Finite(list[3 * i - 1]), Finite(list[3 * i])
		local name = id and id > 0 and ax and ay and AreaName(id)
		if name and name ~= z.name then
			local a = byName[name]
			if not a then
				a = { name = name, wx = z.left + ax / lw * z.w, wy = z.top + ay / lh * z.h, pieces = {}, on = false }
				byName[name] = a
				st.list[#st.list + 1] = a
			end
			a.pieces[#a.pieces + 1] = pieces[i]
		end
	end
	return st
end

-- which of a zone's areas are explored (one of its pieces is), read again after an exploration
local function Explored(z, st)
	local Canvas = ns.Canvas
	if st.at == Canvas.explored then
		return
	end
	local seen = Canvas.Seen(z)
	st.at = Canvas.explored
	for _, a in ipairs(st.list) do
		local on = false
		for _, q in ipairs(a.pieces) do
			if seen[Canvas.PieceKey(q)] then
				on = true
				break
			end
		end
		if a.on ~= on then
			a.on = on
			if a.fs then
				a.fs:SetAlpha(on and 1 or T.DIM)
			end
		end
	end
end

local function NameOf(a, frame)
	local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLargeOutline")
	local Kit = MelloUI.Kit
	if Kit and Kit.TitleFont then
		Kit:TitleFont(fs, true)
	end
	W.Paint(fs, "text", "text")
	ns.Layers.Halo(fs)
	fs:SetText(ns.Pins.Capitals(a.name))
	a.w, a.h = Finite(fs:GetStringWidth()) or 80, Finite(fs:GetStringHeight()) or 16
	if fs.SetTextScale then
		fs:SetTextScale(T.SCALE)
	end
	fs:SetAlpha(a.on and 1 or T.DIM)
	fs:Hide()
	a.fs, a.shown = fs, false
	return fs
end

-- the names shown now (the tests and the dump): each { name, wx, wy, w, h, on, fs }
function Areas.Shown()
	return shown
end

local function HideAll()
	for i = #shown, 1, -1 do
		local a = shown[i]
		a.fs:Hide()
		a.shown = false
		shown[i] = nil
	end
end

function Areas.Labels(c, pins, boxes, n, k, x0, y0)
	local layer = pins.layers.areas
	if not (layer and ns.Layers and ns.Canvas) then
		return
	end
	-- (farther out than T.FROM: no names, so no boxes asked of the marks either)
	local on = layer.on and not c.dungeon and c.z >= T.FROM
	if not on then
		pins.wantBoxes = false
		HideAll()
		Areas.count = 0
		return
	end
	if not pins.wantBoxes then
		-- (the marks' boxes from now on; this view's at once)
		pins.wantBoxes = true
		pins:Lay()
	end
	local data = ns.MapData
	if not capitals then
		capitals = {}
		for _, row in ipairs(data and data.towns or {}) do
			if row[1] == 1 and type(row[2]) == "string" then
				capitals[row[2]] = true
			end
		end
	end
	-- (a capital's own name shows with the pins' layer "places", to the zone names' last zoom)
	local places = pins.layers.places
	local named = places and places.on and c.z <= places.maxZ
	local LayName = ns.Layers.LayName
	local marks, nMarks = pins.pinBoxes, pins.nPins or 0
	local x1, y1 = x0 + c.cw / k, y0 + c.ch / k
	local frame = layer.frame
	stamp = stamp + 1
	prev, shown = shown, prev
	local count = 0
	for _, p in ipairs(c.places) do
		if p.kind == "zone" and p.artID and p.right > x0 and p.left < x1 and p.bottom > y0 and p.top < y1 then
			local st = zones[p] or Build(p)
			Explored(p, st)
			for _, a in ipairs(st.list) do
				local x, y = (a.wx - x0) * k, (a.wy - y0) * k
				if x > -T.EDGE and x < c.cw + T.EDGE and y > -T.EDGE and y < c.ch + T.EDGE
					and not (named and capitals[a.name]) then
					local fs = a.fs or NameOf(a, frame)
					local px, py
					n, px, py = LayName(boxes, n, x, y, a.w * T.SCALE / 2 + T.GAP, a.h * T.SCALE / 2 + T.PAD, 0, marks,
						nMarks, true, T.STEPS)
					if px then
						fs:SetPoint("CENTER", frame, "TOPLEFT", px, -py)
						if not a.shown then
							a.shown = true
							fs:Show()
						end
						a.stamp = stamp
						count = count + 1
						shown[count] = a
					end
				end
			end
		end
	end
	-- (last view's names not laid in this one)
	for i = #prev, 1, -1 do
		local a = prev[i]
		if a.stamp ~= stamp and a.shown then
			a.fs:Hide()
			a.fs:ClearAllPoints()
			a.shown = false
		end
		prev[i] = nil
	end
	Areas.count = count
end

return Areas
