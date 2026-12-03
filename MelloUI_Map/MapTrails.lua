--------------------------------------------------------------------------------
-- MelloUI Map - the trails (2.1.0, qu-01; the user, 2026-10-30: "the boats and
-- zepelins have their connections shown with high quality curved trails"; the
-- user's picks of BuildData/output/qu01_map_sketch: look A, a soft gold line,
-- and W1, the trails at full strength)
--
-- Every boat's and zeppelin's way from dock to dock, one trail a pair of
-- docks (the Quest List's transports: Forever's own paths, your side's and
-- the neutral ones):
--   a course   where the ship sails it on one map with no jump (the data's
--              course points, its path's nodes), smoothed (Chaikin's corner
--              cutting)
--   an arc     elsewhere (it changes map or is carried at sea): a smooth curve
--              from dock to dock, its middle BULGE of its length aside, to the
--              side the data names (the side with less land under it:
--              Tools/build_quest_list.py)
--   a stub     a way to a map the world does not show: the ship's way out of
--              the harbour, fading (qu-03: Zephras Isle's airships were the
--              stubs until the map laid the isle, MapData.isles; their ways
--              are arcs now, their side the data's)
-- The look (2.1.98; the user, 2026-11-28: "we are still suffering ... especially the connecting lines on the
-- transport", then the pick "A and 3" of worldmap_sketch/marks: short stubs): out of each dock a short stub of its
-- way, STUB_PX on the screen, fading (alpha STUB_ALPHA * (1 - share) ^ FADE), STUB_W wide; the whole way, in
-- dashes (DASH_PX on, GAP_PX off) at full strength, only for the dock under the pointer (Trails.Hot, from the map's
-- hover) -- the docks' own zoom on (FROM: no line where no dock shows). Each piece a Line in the quest areas' edge
-- picture (QuestAreaEdge: a dark casing, the gold core, the casing; the same both ways), tinted the palette's
-- selectedTrim (MelloUI.Painter), never snapped to the pixel grid. On the canvas's root in world units: it pans and
-- zooms with the maps, nothing of ours runs for a move; its width on the screen the same at every zoom (written again
-- when the zoom moved by a tenth). Only the trails in the canvas's cull box are drawn, the rest hidden and unanchored
-- (the canvas's rule), taken again at each new cull box, zoom step or pointed dock.
-- Nothing at login: the trails are worked out at the map's first open, their
-- Lines made as they first come into view.
--
--   Trails.Init(canvas)    (the window's build) the holder on the root
--   Trails.Open()          the window shown: the trails worked out once, laid
--   Trails.View()          the view moved (canvas.onView)
--   Trails.Show(on)        the transports' switch ("Boats, zeppelins and portals")
--   Trails.S               the state (the tests)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local ipairs, type, sqrt, floor, abs = ipairs, type, math.sqrt, math.floor, math.abs

local Trails = {}
ns.Trails = Trails

local T = {
	KINDS = { [1] = true, [2] = true, [5] = true },   -- the boats, the zeppelins and the airships (not the portal, the tram)
	BULGE = 0.12,        -- an arc's middle this share of its length aside (Tools/build_quest_list.py ARC_BULGE)
	ARC_POINTS = 64,     -- an arc's points
	SMOOTH = 4,          -- a course's rounds of corner cutting
	DOCK = 100,          -- yards: a course's end this near the next dock reaches it
	EDGE = "Interface\\AddOns\\MelloUI\\Media\\Textures\\QuestAreaEdge",
	COLOUR = "selectedTrim",
	EDGE_PX = 7,         -- the pointed dock's ways on the screen: the casing, the gold core (2 px), the casing
	DASH_PX = 10,        -- ... in dashes this long, ...
	GAP_PX = 6,          -- ... this far apart
	STUB_PX = 70,        -- (2.1.98, pick 3) a stub's length out of its dock on the screen, ...
	STUB_W = 5,          -- ... its width, ...
	STUB_STEP = 7,       -- ... a piece this long (its fade in steps), ...
	STUB_ALPHA = 0.8,    -- ... its strength at the dock
	FROM = 1.15,         -- (2.1.98) the docks' own zoom (MapLayers' PLACES_FROM): no line where no dock shows
	HOT_NEAR = 1.5,      -- world units: a way's end this near a pointed dock is that dock's
	SAME = 0.05,         -- (2.1.98) world units: a trail's end this near a dock's point is that dock (Trails.Between)
	ZOOM_STEP = 1.1,     -- the width and the stretches again when the zoom moved by this factor
	FADE = 1.3,          -- a stub's fade along its way (alpha (1 - share) ^ FADE)
	MAX_LINES = 2400,    -- the Lines at most
	LEVEL = 2,           -- the holder this far under the pins' level (the quest areas' holder: 1)
	DATA_SIDE = { Alliance = 1, Horde = 2 },
}
Trails.T = T

local S = { canvas = nil, holder = nil, trails = nil, lines = {}, used = 0, k = nil, cuts = nil, on = true,
	shown = false }
Trails.S = S

--------------------------------------------------------------------------------
-- The shapes: worked out once (the first open), in world units
--------------------------------------------------------------------------------

local function Side()
	return UnitFactionGroup and MelloUI.Safe.Text((UnitFactionGroup("player"))) or nil
end

-- Chaikin's corner cutting of a flat list x1, y1, x2, y2 ..., the ends kept
local function Smooth(pts, rounds)
	for _ = 1, rounds do
		local n = #pts / 2
		if n < 3 then
			return pts
		end
		local out = { pts[1], pts[2] }
		for i = 1, n - 1 do
			local ax, ay, bx, by = pts[2 * i - 1], pts[2 * i], pts[2 * i + 1], pts[2 * i + 2]
			out[#out + 1], out[#out + 2] = 0.75 * ax + 0.25 * bx, 0.75 * ay + 0.25 * by
			out[#out + 1], out[#out + 2] = 0.25 * ax + 0.75 * bx, 0.25 * ay + 0.75 * by
		end
		out[#out + 1], out[#out + 2] = pts[2 * n - 1], pts[2 * n]
		pts = out
	end
	return pts
end

-- an arc from (ax, ay) to (bx, by), its middle BULGE of its length to `side` of the left normal (y down)
local function Arc(ax, ay, bx, by, side)
	local dx, dy = bx - ax, by - ay
	local d = sqrt(dx * dx + dy * dy)
	if d <= 0 or d ~= d then
		return nil
	end
	local s = (side == -1) and -1 or 1
	local cx, cy = (ax + bx) / 2 - s * dy / d * d * T.BULGE, (ay + by) / 2 + s * dx / d * d * T.BULGE
	local out, n = {}, T.ARC_POINTS
	for i = 0, n do
		local t = i / n
		local u = 1 - t
		out[#out + 1] = u * u * ax + 2 * u * t * cx + t * t * bx
		out[#out + 1] = u * u * ay + 2 * u * t * cy + t * t * by
	end
	return out
end

-- a row's course on the canvas (world units), from its dock; nil without one
local function Course(point, cont, list)
	if type(list) ~= "table" or #list < 4 then
		return nil
	end
	local out = {}
	for i = 1, #list - 1, 2 do
		local x, y = point(cont, list[i], list[i + 1])
		if x then
			out[#out + 1], out[#out + 2] = x, y
		end
	end
	return #out >= 4 and out or nil
end

local function Box(t)
	local p = t.pts
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for i = 1, #p - 1, 2 do
		local x, y = p[i], p[i + 1]
		if x < x0 then x0 = x end
		if x > x1 then x1 = x end
		if y < y0 then y0 = y end
		if y > y1 then y1 = y end
	end
	t.x0, t.y0, t.x1, t.y1 = x0, y0, x1, y1
end

-- the trails of the data: one a pair of docks (the first of its two rows), your side's and the neutral ones
local function Build()
	local trails = {}
	S.trails = trails
	local data = rawget(_G, "MelloUI_QuestListData")
	local point = ns.Layers and ns.Layers.WorldPoint
	if not (type(data) == "table" and type(data.transports) == "table" and point) then
		return
	end
	local mine = T.DATA_SIDE[Side()]
	local seen = {}
	for _, row in ipairs(data.transports) do
		local kind, f = row[1], row[2]
		if T.KINDS[kind] and (f == 0 or f == mine) then
			local cont, x, y, dcont, dx, dy = row[5], row[6], row[7], row[11], row[12], row[13]
			local key = cont .. ":" .. floor(x) .. ":" .. floor(y) .. ">" .. dcont .. ":" .. floor(dx) .. ":" .. floor(dy)
			local back = dcont .. ":" .. floor(dx) .. ":" .. floor(dy) .. ">" .. cont .. ":" .. floor(x) .. ":" .. floor(y)
			local ax, ay = point(cont, x, y)
			if ax and not seen[key] and not seen[back] then
				seen[key] = true
				local bx, by = point(dcont, dx, dy)
				local list = row[15]
				local n = type(list) == "table" and #list or 0
				local whole = n >= 4 and dcont == cont
					and sqrt((list[n - 1] - dx) ^ 2 + (list[n] - dy) ^ 2) < T.DOCK
				local pts, fade
				if whole and bx then
					-- (the ship's own course, dock to dock)
					pts = Course(point, cont, list)
					if pts then
						pts[1], pts[2], pts[#pts - 1], pts[#pts] = ax, ay, bx, by
						pts = Smooth(pts, T.SMOOTH)
					end
				elseif bx then
					pts = Arc(ax, ay, bx, by, row[16])
				else
					-- (a map the world does not show: the way out of the harbour, fading)
					pts = Course(point, cont, list)
					if pts then
						pts = Smooth(pts, T.SMOOTH)
						fade = true
					end
				end
				if pts then
					local t = { pts = pts, kind = kind, fade = fade }
					Box(t)
					trails[#trails + 1] = t
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The drawing: stretches in the cull box, one width on the screen
--------------------------------------------------------------------------------

local function Paint(l, alpha)
	local P = rawget(MelloUI, "Painter")
	if l.atAlpha ~= alpha and P and P.Paint then
		l.atAlpha = alpha
		P.Paint(l, T.COLOUR, "vertex", alpha)
	end
end

local function NewLine()
	local l = S.holder:CreateLine(nil, "ARTWORK")
	l:SetTexture(T.EDGE)
	if l.SetSnapToPixelGrid then
		l:SetSnapToPixelGrid(false)
		l:SetTexelSnappingBias(0)
	end
	return l
end

-- one piece: a pooled Line placed (written only when it changed), `px` wide on the screen at the zoom now
local function Stretch(ax, ay, bx, by, alpha, px)
	if S.used >= T.MAX_LINES then
		return
	end
	S.used = S.used + 1
	local l = S.lines[S.used]
	if not l then
		l = NewLine()
		S.lines[S.used] = l
	end
	if l.atK ~= S.k or l.atW ~= px then
		l.atK, l.atW = S.k, px
		l:SetThickness(px / S.k)
	end
	if l.ax ~= ax or l.ay ~= ay or l.bx ~= bx or l.by ~= by then
		l.ax, l.ay, l.bx, l.by = ax, ay, bx, by
		l:SetStartPoint("TOPLEFT", S.holder, ax, -ay)
		l:SetEndPoint("TOPLEFT", S.holder, bx, -by)
	end
	Paint(l, alpha)
	if not l.on then
		l.on = true
		l:Show()
	end
end

-- along a trail's points (from its end when `back`) at zoom k: pieces `steps` screen px long, the steps taken in
-- turn (a dash, a gap ...), up to `limit` px (nil: the whole way); emit(ax, ay, bx, by, at, n) each piece (world
-- units), `at` the screen px walked to its start, `n` its step's number (1, 2 ...)
local function Walk(p, k, back, limit, steps, emit)
	local n = #p / 2
	if n < 2 then
		return
	end
	local i0, i1, di = 1, n, 1
	if back then
		i0, i1, di = n, 1, -1
	end
	local m, si = #steps, 1
	local px, py = p[2 * i0 - 1], p[2 * i0]
	local sx, sy, carry, walked = px, py, 0, 0
	for i = i0 + di, i1, di do
		local x, y = p[2 * i - 1], p[2 * i]
		local seg = sqrt((x - px) * (x - px) + (y - py) * (y - py)) * k
		local pos = 0
		while seg - pos > 0 do
			local need = steps[si] - carry
			if seg - pos >= need then
				pos = pos + need
				local f = pos / seg
				local ex, ey = px + (x - px) * f, py + (y - py) * f
				emit(sx, sy, ex, ey, walked, si)
				walked = walked + steps[si]
				if limit and walked >= limit then
					return
				end
				sx, sy, carry = ex, ey, 0
				si = si % m + 1
			else
				carry = carry + (seg - pos)
				pos = seg
			end
		end
		px, py = x, y
	end
	if carry > 0 then
		emit(sx, sy, px, py, walked, si)
	end
end

local STUB, DASHES = { T.STUB_STEP }, { T.DASH_PX, T.GAP_PX }

local function StubPiece(ax, ay, bx, by, at)
	local share = at / T.STUB_PX
	if share < 1 then
		Stretch(ax, ay, bx, by, T.STUB_ALPHA * (1 - share) ^ T.FADE, T.STUB_W)
	end
end

local function DashPiece(ax, ay, bx, by, _, n)
	if n == 1 then
		Stretch(ax, ay, bx, by, 1, T.EDGE_PX)
	end
end

-- a trail of the pointed dock: one of its ends near a dock pointed at now
local function Hot(t)
	local hot = S.hot
	if not hot then
		return false
	end
	local p = t.pts
	local ax, ay, bx, by = p[1], p[2], p[#p - 1], p[#p]
	local r2 = T.HOT_NEAR * T.HOT_NEAR
	for i = 1, #hot - 1, 2 do
		local x, y = hot[i], hot[i + 1]
		if (ax - x) ^ 2 + (ay - y) ^ 2 < r2 or (not t.fade and (bx - x) ^ 2 + (by - y) ^ 2 < r2) then
			return true
		end
	end
	return false
end

local function Lay()
	local c = S.canvas
	local box = c.box
	S.used = 0
	if S.on and S.trails and box and box[1] and S.zOn then
		local k = S.k
		local bx0, by0, bx1, by1 = box[1], box[2], box[3], box[4]
		for _, t in ipairs(S.trails) do
			if t.x1 >= bx0 and t.x0 <= bx1 and t.y1 >= by0 and t.y0 <= by1 then
				if Hot(t) then
					Walk(t.pts, k, false, nil, DASHES, DashPiece)
				else
					Walk(t.pts, k, false, T.STUB_PX, STUB, StubPiece)
					if not t.fade then   -- (a way to a map not shown: its harbour's end alone)
						Walk(t.pts, k, true, T.STUB_PX, STUB, StubPiece)
					end
				end
			end
		end
	end
	-- (the rest hidden and unanchored)
	for i = S.used + 1, #S.lines do
		local l = S.lines[i]
		if l.on then
			l.on = false
			l:Hide()
			l:ClearAllPoints()
			l.ax = nil
		end
	end
	S.cuts = c.cuts
end

--------------------------------------------------------------------------------
-- The window's beat
--------------------------------------------------------------------------------

function Trails.Init(canvas)
	S.canvas = canvas
end

-- the holder: on the canvas's root, in world units (it pans and zooms with the maps), over the maps and under the
-- quest areas and the pins; made at the first open
local function Holder()
	local h = S.holder
	if not h then
		local root = S.canvas.root
		h = CreateFrame("Frame", nil, root)
		h:SetAllPoints(root)
		h:SetFrameLevel(root:GetFrameLevel() + ns.Pins.T.LEVEL - T.LEVEL)
		h:EnableMouse(false)
		h:SetShown(S.on)
		S.holder = h
	end
	return h
end

function Trails.View()
	local c = S.canvas
	if not (S.shown and S.holder and c and c.k1 and c.z) then
		return
	end
	local k = c.k1 * c.z
	if k <= 0 or k ~= k or k == math.huge then
		return
	end
	local zOn = c.z >= T.FROM
	if zOn ~= S.zOn then
		S.zOn, S.k = zOn, k
		Lay()
	elseif S.k == nil or k > S.k * T.ZOOM_STEP or k < S.k / T.ZOOM_STEP then
		S.k = k
		Lay()
	elseif S.cuts ~= c.cuts then
		Lay()
	end
end

function Trails.Open()
	if not S.canvas then
		return
	end
	S.shown = true
	Holder()
	if not S.trails then
		Build()
	end
	S.k = nil
	Trails.View()
end

function Trails.Close()
	S.shown = false
end

function Trails.Show(on)
	on = on and true or false
	if S.on == on then
		return
	end
	S.on = on
	if S.holder then
		S.holder:SetShown(on)
		if S.shown then
			S.k = nil
			Trails.View()
		end
	end
end

-- (2.1.98, pick 3) the dock under the pointer (a pin of the docks' layer: its point and its merged ones), or nil: its
-- ways drawn whole, the others as their stubs
function Trails.Hot(pin)
	local hot = nil
	if pin then
		hot = { pin.wx, pin.wy }
		for _, m in ipairs(pin.members or {}) do
			hot[#hot + 1], hot[#hot + 2] = m.wx, m.wy
		end
	end
	local was = S.hot
	if (was == nil) == (hot == nil) and (not hot or (was[1] == hot[1] and was[2] == hot[2] and #was == #hot)) then
		return
	end
	S.hot = hot
	if S.shown and S.holder and S.k then
		Lay()
	end
end

-- (2.1.98; MapBoats: the estimated boats sail the trails) the trail between two docks' canvas points: its points
-- (x, y, ... world units, from a to b as it was built) and whether it runs from b to a; nil without one (worked out at
-- the map's first open), and for a fading stub (its far end on a map the world does not show)
function Trails.Between(ax, ay, bx, by)
	for _, t in ipairs(S.trails or {}) do
		local p = t.pts
		if not t.fade then
			local n = #p
			if abs(p[1] - ax) < T.SAME and abs(p[2] - ay) < T.SAME and abs(p[n - 1] - bx) < T.SAME
				and abs(p[n] - by) < T.SAME then
				return p, false
			elseif abs(p[1] - bx) < T.SAME and abs(p[2] - by) < T.SAME and abs(p[n - 1] - ax) < T.SAME
				and abs(p[n] - ay) < T.SAME then
				return p, true
			end
		end
	end
	return nil
end

-- (the tests, the dump) the trails worked out and the Lines laid now
function Trails.Count()
	return S.trails and #S.trails or 0, S.used
end

return Trails
