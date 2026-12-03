--------------------------------------------------------------------------------
-- MelloUI Map - the clouds (2.1.108)
--
-- The user, 2026-12-01, of ocean_sketch (the open ocean drawn by its depths):
-- "B, but when zoomed all the way out, make animated clauds just for the sake
-- of detail, and add cloud effect on the map edges, which disappear after a
-- certain zoom level"; their picks of its second version: "Few + Thin".
--
-- Two things, both only near the world's zoom and only over the painted map:
--   the sky    a few soft clouds with their shadows drifting over the whole
--              world: ONE texture over the world's rect, its picture a tile
--              that wraps (Media/Clouds/cloud), T.SKY_TILE of the world's width
--              a tile, slid through itself by its own coordinates (MapFog.xml's
--              group). It lies on the map's ground, so it grows as the map does
--              and thins out over T.SKY_OUT of the zoom.
--   the edge   a bank of cloud along the map window's edges: a haze
--              (Media/Clouds/edge: its colour, its alpha the bank's reach) and
--              over it a cloud tile (Media/Clouds/bank) under that same picture
--              as its mask, so its inner line is cloud-shaped, never a frame.
--              It stays on the window; over T.EDGE_OUT of the zoom it parts
--              (grows out of the window by T.EDGE_PART) and is gone.
-- Both sit under the trails, the quest areas, every pin and every name: detail,
-- never over what the player reads. The pictures: Tools/map_cloud_art.py.
--
-- Nothing is made until the map first shows them (a view near the world's
-- zoom), nothing runs by the frame (the drift is the engine's own animation),
-- and both loops stop while the clouds are out. Map's Clouds switches them,
-- Animated Clouds (the Animations page) their drift; Reduce Motion stills it.
--
--   Clouds.Init(canvas)    the world's canvas (Map.lua, once)
--   Clouds.View()          the view moved (canvas.onView)
--   Clouds.Set(on)         Map's Clouds
--   Clouds.Motion(on)      Map's Animated Clouds
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Anim = MelloUI.Anim
local Finite = MelloUI.Safe.Finite
local CreateFrame, GetTime, pcall = CreateFrame, GetTime, pcall
local max, min, abs = math.max, math.min, math.abs

local Clouds = {}
ns.Clouds = Clouds

local T = {
	DIR = "Interface\\AddOns\\MelloUI_Map\\Media\\Clouds\\",
	-- the sky: a tile's side (a share of the world's width), its group in MapFog.xml and that group's seconds (the two
	-- must agree: the loop is taken up at the one clock's time), the zooms it is all there to and gone from
	SKY_TILE = 0.70,
	SKY_DRIFT = "MelloUIMapCloudDrift1",
	SKY_LOOP = 180,
	SKY_OUT = { 1.15, 1.9 },
	-- the edge: the bank's tile (a share of the window's width), its group and seconds, the haze's strength, the zooms
	-- it is all there to and gone from, how far it grows out of the window as it goes
	BANK_TILE = 0.80,
	BANK_DRIFT = "MelloUIMapCloudDrift2",
	BANK_LOOP = 200,
	HAZE = 0.42,
	EDGE_OUT = { 1.04, 1.5 },
	EDGE_PART = 0.3,
	LEVEL = 4,   -- the sky's holder this far under the pins' level, the edge's one over it (the trails' holder: 2)
	STEP = 0.02, -- an alpha's change under this is not written
}
Clouds.T = T

local S = { on = true, motion = true }

-- 1 up to `from`, 0 from `to` on, eased between
local function Out(z, from, to)
	local t = max(0, min(1, (z - from) / (to - from)))
	return 1 - t * t * (3 - 2 * t)
end

-- a layer's loop as the switches have it: taken up at the clock's time (the same place after a zoom out and back),
-- still with Animated Clouds off or under Reduce Motion (Anim's), stopped while the layer is out
local function Drift(layer, shown)
	local g = layer.group
	if g == nil then
		-- (the group of MapFog.xml: the kind is made only from XML; a client not restarted since the file changed
		-- hands a plain group, none of its parts -- the clouds lie still then, never an error)
		local group = Anim:Group(layer.tex, "REPEAT", layer.drift)
		g = group.run and group or false
		layer.group = g
	end
	if not g then
		return
	end
	local run = shown and S.motion
	if run == layer.running then
		return
	end
	layer.running = run
	if run then
		Anim:PlayGroup(g, nil, GetTime() % layer.loop)
	else
		Anim:StopGroup(g)
	end
end

local function Level(c, under)
	return c.root:GetFrameLevel() + ns.Pins.T.LEVEL - under
end

local function MakeSky(c)
	local f = CreateFrame("Frame", nil, c.root)
	f:SetPoint("TOPLEFT", c.root, "TOPLEFT", 0, 0)
	f:SetSize(c.W, c.H)
	f:SetFrameLevel(Level(c, T.LEVEL))
	f:Hide()
	local tex = f:CreateTexture(nil, "ARTWORK")
	tex:SetAllPoints(f)
	tex:SetTexture(T.DIR .. "cloud", "REPEAT", "REPEAT")
	tex:SetTexCoord(0, 1 / T.SKY_TILE, 0, (c.H / c.W) / T.SKY_TILE)
	return { frame = f, tex = tex, drift = T.SKY_DRIFT, loop = T.SKY_LOOP, alpha = 0 }
end

local function MakeEdge(c)
	local f = CreateFrame("Frame", nil, c.frame)
	f:SetPoint("CENTER", c.frame, "CENTER", 0, 0)
	f:SetFrameLevel(Level(c, T.LEVEL - 1))
	f:Hide()
	local haze = f:CreateTexture(nil, "ARTWORK", nil, 0)
	haze:SetAllPoints(f)
	haze:SetTexture(T.DIR .. "edge")
	haze:SetAlpha(T.HAZE)
	local tex = f:CreateTexture(nil, "ARTWORK", nil, 1)
	tex:SetAllPoints(f)
	tex:SetTexture(T.DIR .. "bank", "REPEAT", "REPEAT")
	local mask = f:CreateMaskTexture()
	mask:SetAllPoints(f)
	mask:SetTexture(T.DIR .. "edge", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	pcall(tex.AddMaskTexture, tex, mask)
	return { frame = f, tex = tex, haze = haze, mask = mask, drift = T.BANK_DRIFT, loop = T.BANK_LOOP, alpha = 0 }
end

-- a layer in at `a` or out: shown and its alpha written on a change, its loop with it
local function Show(layer, a)
	if a <= 0 then
		if layer.alpha > 0 then
			layer.alpha = 0
			layer.frame:Hide()
			Drift(layer, false)
		end
		return
	end
	if layer.alpha <= 0 or abs(a - layer.alpha) >= T.STEP or (a >= 1) ~= (layer.alpha >= 1) then
		if layer.alpha <= 0 then
			layer.frame:Show()
		end
		layer.alpha = a
		layer.frame:SetAlpha(a)
	end
	Drift(layer, true)
end

function Clouds.View()
	local c = S.canvas
	if not c then
		return
	end
	local z = Finite(c.z)
	local on = S.on and z and not c.dungeon and c.hasPaint and c.painted ~= false
	local sky = on and Out(z, T.SKY_OUT[1], T.SKY_OUT[2]) or 0
	local edge = on and Out(z, T.EDGE_OUT[1], T.EDGE_OUT[2]) or 0
	if sky > 0 or S.sky then
		S.sky = S.sky or MakeSky(c)
		Show(S.sky, sky)
	end
	if edge > 0 or S.edge then
		local e = S.edge
		if not e then
			e = MakeEdge(c)
			S.edge = e
		end
		if edge > 0 then
			-- the window's size, grown as the bank parts; the bank's tile by the window's shape
			local cw, ch = Finite(c.cw), Finite(c.ch)
			if cw and ch and cw > 1 and ch > 1 then
				local grow = 1 + (1 - edge) * T.EDGE_PART
				if cw ~= e.cw or ch ~= e.ch then
					e.cw, e.ch = cw, ch
					e.tex:SetTexCoord(0, 1 / T.BANK_TILE, 0, (ch / cw) / T.BANK_TILE)
					e.grow = nil
				end
				if e.grow == nil or abs(grow - e.grow) >= T.STEP / 4 then
					e.grow = grow
					e.frame:SetSize(cw * grow, ch * grow)
				end
			else
				edge = 0
			end
		end
		Show(e, edge)
	end
end

-- Map's Clouds: there or not
function Clouds.Set(on)
	on = on and true or false
	if S.on == on then
		return
	end
	S.on = on
	Clouds.View()
end

-- Map's Animated Clouds: drifting or still
function Clouds.Motion(on)
	on = on and true or false
	if S.motion == on then
		return
	end
	S.motion = on
	if S.sky and S.sky.alpha > 0 then
		Drift(S.sky, true)
	end
	if S.edge and S.edge.alpha > 0 then
		Drift(S.edge, true)
	end
end

function Clouds.Init(canvas)
	S.canvas = canvas
end

-- (the tests', /melloperf's) what is made and shown now
function Clouds.State()
	return S
end
