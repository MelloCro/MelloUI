--------------------------------------------------------------------------------
-- MelloUI Book - the map (2.1.116; docs/plans/map-oldschool.md)
--
-- The user, 2026-12-06: "Since the quest log and quest list are going to be moved in oldschool to the new book
-- feature, we need to redesing the map now in the sam way we did the backpack, only the map Layers settings stays on
-- the map"; the pick C, the unrolled scroll ("concept is the map, dont recreate the concept yourself"); "Yes, build
-- it". MelloUI's own map (MelloUI_Map) in the book's look while the book stands in for the quest log: the window
-- hands its look here (Map.lua's M.Look; its shell covered, so the kit's dress stands down) and keeps every function
-- of its own. Its column holds only the Layers (MapQuestLog.lua's Log.SetLook): the quest log, the Quest List and
-- Dungeon Info are the book's then.
--
-- The art: chat C's empty window and its pieces sheet (the user's OK on each), cut by Workspace/BuildData/output/
-- map_cuts/cut_map.py, packed by Tools/make_book_map.py into Media/Oldschool/map*.tga and their numbers
-- (Media/MapBook.lua, ns.MapBookData). Laid as the approved sketch (map_sketch.py). The window grows and nothing is
-- stretched: the banner and the hint strip are fixed ends with a middle repeated across, the rails repeat down, the
-- stone and the parchments repeat both ways at one density, the rollers and the parchments' torn edges are fixed
-- ends or corners with a middle repeated between. The map lies inside its parchment's torn edge (the ring over it);
-- the Layers on their own small scroll beside it, out and folded by the cog on the map's top roller.
-- The search field, the icon size slider (its - and + step it), the close and the grip stay the window's own (their
-- clicks, tooltips and the pad unchanged): their own art set aside while this look shows, the painted pieces in its
-- place. Text on the parchment in ink (QuestInk's INK); on the dark field and the stone in the plates' light inks.
--
--   Book.Map   the dresser Map.lua's M.Look calls (its API there)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (BookMap)")
local Book = MelloUI.Book
local Kit = MelloUI.Kit
local W = MelloUI.Widgets
local INK = MelloUI.QuestInk and MelloUI.QuestInk.INK
local DATA = ns.MapBookData
if not (Book and DATA and INK) then
	return
end

local floor, max, min = math.floor, math.max, math.min
local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local ATLAS, RAILS = MEDIA .. "map.tga", MEDIA .. "map_rails.tga"
local STRIPS, SMALL = MEDIA .. "map_strips.tga", MEDIA .. "map_strips_small.tga"
local TILES = { stone = MEDIA .. "map_stone.tga", paper = MEDIA .. "map_paper.tga", scroll = MEDIA .. "map_scroll.tga" }
local P, LAY, RAIL, SOFT, G, LG = DATA.pieces, DATA.lay, DATA.rails, DATA.soft, DATA.G, DATA.LG
local AW, AH = DATA.atlas[1], DATA.atlas[2]
local RW = DATA.rails_size[1]
local weak = { __mode = "k" }

local TEXT = { layers = "Map layers", layersTip = "Choose what the map shows." }

local Map = { G = G, LG = LG, GRAB = -LAY.grab }
Book.Map = Map

--------------------------------------------------------------------------------
-- pieces
--------------------------------------------------------------------------------

local own = setmetatable({}, weak)   -- [region] = true: made here (never set aside with a control's own art)

local function Piece(t, name)
	local p = P[name]
	t:SetTexture(ATLAS)
	t:SetTexCoord(p[1] / AW, p[3] / AW, p[2] / AH, p[4] / AH)
	return p
end

local function Tex(parent, layer, sub, name)
	local t = parent:CreateTexture(nil, layer, nil, sub)
	own[t] = true
	if name then
		local p = Piece(t, name)
		t:SetSize(p[5], p[6])
	end
	return t
end

-- a repeating middle across: its file, its rows { v0, v1, period, h } and the file's height
local function StripOf(name)
	local s = DATA.strips[name]
	if s then
		return STRIPS, s, DATA.strips_size[2]
	end
	return SMALL, DATA.small[name], DATA.small_size[2]
end

-- a run across: its left end, its middle repeated, its right end (nil: the middle to the run's end); laid by LayRun
local function Run(parent, layer, sub, strip, left, right)
	local r = { strip = strip, lname = left, rname = right, m = Tex(parent, layer, sub) }
	r.m:SetTexture((StripOf(strip)), "REPEAT", "CLAMP")
	r.l = left and Tex(parent, layer, sub + 1, left) or nil
	r.r = right and Tex(parent, layer, sub + 1, right) or nil
	r.all = { r.m, r.l, r.r }
	return r
end

-- `width` across, its top left at rel's relPoint + (x, y); its middle from the left end on, under the right end as far
-- as its soft edge (as painted), u past 1 its next copy
local function LayRun(r, rel, relPoint, x, y, width)
	local _, s, fh = StripOf(r.strip)
	local pl, pr = r.lname and P[r.lname], r.rname and P[r.rname]
	local lw, rw = pl and pl[5] or 0, pr and pr[5] or 0
	width = max(width, lw + rw)
	local mw = max(width - lw - rw + (pr and SOFT[r.strip] or 0), 1)
	if r.l then
		r.l:ClearAllPoints()
		r.l:SetPoint("TOPLEFT", rel, relPoint, x, y)
	end
	if r.r then
		r.r:ClearAllPoints()
		r.r:SetPoint("TOPLEFT", rel, relPoint, x + width - rw, y)
	end
	r.m:ClearAllPoints()
	r.m:SetPoint("TOPLEFT", rel, relPoint, x + lw, y)
	r.m:SetSize(mw, s[4])
	r.m:SetTexCoord(0, mw / s[3], s[1] / fh, s[2] / fh)
end

local function ShowRun(r, on)
	for _, t in pairs(r.all) do
		t:SetShown(on)
	end
end

-- a run down (the scrollbar's track and thumb): its top end, its middle repeated, its bottom end, on `rel` (laid by
-- LayDown as it grows)
local function Down(parent, layer, sub, name)
	local d = { name = name, t = Tex(parent, layer, sub + 1, name .. "_top"), b = Tex(parent, layer, sub + 1,
		name .. "_bottom"), m = Tex(parent, layer, sub) }
	d.m:SetTexture(RAILS, "CLAMP", "REPEAT")
	local c = RAIL[name]
	d.m:SetWidth(c[3])
	return d
end

local function LayDown(d, rel)
	d.t:ClearAllPoints()
	d.t:SetPoint("TOP", rel, "TOP", 0, 0)
	d.b:ClearAllPoints()
	d.b:SetPoint("BOTTOM", rel, "BOTTOM", 0, 0)
	d.m:ClearAllPoints()
	d.m:SetPoint("TOP", d.t, "BOTTOM", 0, 1)
	d.m:SetPoint("BOTTOM", d.b, "TOP", 0, -1)
	local c = RAIL[d.name]
	local h = max((rel:GetHeight() or 0) - P[d.name .. "_top"][6] - P[d.name .. "_bottom"][6] + 2, 1)
	d.m:SetTexCoord(c[1] / RW, c[2] / RW, 0, h / c[4])
end

-- a parchment's ring: its corners, its torn edges repeated between them (top and bottom across, the sides down)
local function Ring(parent, layer, sub, key)
	local g = { key = key, all = {} }
	for _, c in ipairs({ "tl", "tr", "bl", "br" }) do
		g[c] = Tex(parent, layer, sub + 1, key .. "_" .. c)
	end
	for _, e in ipairs({ "t", "b" }) do
		g[e] = Tex(parent, layer, sub)
		g[e]:SetTexture((StripOf(key .. "_" .. e)), "REPEAT", "CLAMP")
	end
	for _, e in ipairs({ "l", "r" }) do
		g[e] = Tex(parent, layer, sub)
		g[e]:SetTexture(RAILS, "CLAMP", "REPEAT")
	end
	for _, k in ipairs({ "tl", "tr", "bl", "br", "t", "b", "l", "r" }) do
		g.all[#g.all + 1] = g[k]
	end
	return g
end

-- round `inner` (w x h: the map's canvas, the Layers' column), out from it by its depth `ring` (left, top, right,
-- bottom): its corners on the ring's corners, the edges between them as far as the corners' size
local function LayRing(g, inner, w, h, ring, corner)
	g.tl:ClearAllPoints()
	g.tl:SetPoint("TOPLEFT", inner, "TOPLEFT", -ring[1], ring[2])
	g.tr:ClearAllPoints()
	g.tr:SetPoint("TOPRIGHT", inner, "TOPRIGHT", ring[3], ring[2])
	g.bl:ClearAllPoints()
	g.bl:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", -ring[1], -ring[4])
	g.br:ClearAllPoints()
	g.br:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", ring[3], -ring[4])
	local across = max(w + ring[1] + ring[3] - 2 * corner, 1)
	local down = max(h + ring[2] + ring[4] - 2 * corner, 1)
	for _, e in ipairs({ "t", "b" }) do
		local t = g[e]
		local _, s, fh = StripOf(g.key .. "_" .. e)
		t:ClearAllPoints()
		if e == "t" then
			t:SetPoint("TOPLEFT", g.tl, "TOPRIGHT", 0, 0)
		else
			t:SetPoint("BOTTOMLEFT", g.bl, "BOTTOMRIGHT", 0, 0)
		end
		t:SetSize(across, s[4])
		t:SetTexCoord(0, across / s[3], s[1] / fh, s[2] / fh)
	end
	for _, e in ipairs({ "l", "r" }) do
		local t = g[e]
		local c = RAIL[g.key .. "_" .. e]
		t:ClearAllPoints()
		if e == "l" then
			t:SetPoint("TOPLEFT", g.tl, "BOTTOMLEFT", 0, 0)
		else
			t:SetPoint("TOPRIGHT", g.tr, "BOTTOMRIGHT", 0, 0)
		end
		t:SetSize(c[3], down)
		t:SetTexCoord(c[1] / RW, c[2] / RW, 0, down / c[4])
	end
end

-- a stone or parchment repeated both ways at one density over rel's rect (inset l, t, r, b), laid by LayTile
local function Tile(parent, layer, sub, name)
	local t = Tex(parent, layer, sub)
	t:SetTexture(TILES[name], "REPEAT", "REPEAT")
	t.tile = DATA.tiles[name]
	return t
end

local function LayTile(t, rel, w, h, l, top, r, b)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", rel, "TOPLEFT", l, -top)
	t:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", -r, b)
	t:SetTexCoord(0, max(w - l - r, 1) / t.tile[1], 0, max(h - top - b, 1) / t.tile[2])
end

--------------------------------------------------------------------------------
-- what the window laid itself, set aside and put back
--------------------------------------------------------------------------------

local stash   -- a hidden frame: the controls' own art set aside while this look shows
local saved = setmetatable({}, weak)   -- [region] = its points as its window laid them
local shownWas = setmetatable({}, weak)   -- [region] = shown before this look hid it
local inked = setmetatable({}, weak)   -- [font string] = { key, shadow }: its palette key and shadow before

local function Save(r)
	if r and not saved[r] then
		local pts = {}
		for i = 1, r:GetNumPoints() do
			pts[i] = { r:GetPoint(i) }
		end
		saved[r] = pts
	end
end

local function Restore(r)
	local pts = r and saved[r]
	if not pts then
		return
	end
	saved[r] = nil
	r:ClearAllPoints()
	for _, p in ipairs(pts) do
		r:SetPoint(p[1], p[2], p[3], p[4], p[5])
	end
end

local function Hide(r)
	if r and shownWas[r] == nil then
		shownWas[r] = r:IsShown() and true or false
		r:Hide()
	end
end

local function Unhide(r)
	if r and shownWas[r] ~= nil then
		r:SetShown(shownWas[r])
		shownWas[r] = nil
	end
end

-- a panel's own fill and edges (W.Panel) hidden or back
local function Panel(p, on)
	if not p then
		return
	end
	local fn = on and Hide or Unhide
	fn(p.panelFill)
	for _, e in ipairs(p.panelEdges or {}) do
		fn(e)
	end
end

-- a text in ink, or in its palette colour again (the Painter's: Kit:Unpaint takes it off the palette's repaint)
local function Ink(fs, ink, key)
	if not fs then
		return
	end
	if not inked[fs] then
		inked[fs] = { key = key, shadow = { fs:GetShadowColor() } }
	end
	Kit:Unpaint(fs, "text")
	fs:SetShadowColor(0, 0, 0, 0)
	fs:SetTextColor(ink[1], ink[2], ink[3])
end

local function Uninked(fs)
	local e = fs and inked[fs]
	if not e then
		return
	end
	inked[fs] = nil
	local s = e.shadow
	fs:SetShadowColor(s[1] or 0, s[2] or 0, s[3] or 0, s[4] or 0)
	if e.key then
		W.Paint(fs, e.key, "text")
	end
end

-- a frame's own regions set aside under the stash (each keeps its anchors; its own code may go on showing and hiding
-- it there), or back on it; `keep`: a region that stays (a label)
local aside = setmetatable({}, weak)   -- [frame] = its regions set aside
local function Aside(f, on, keep)
	if not f then
		return
	end
	if on and not aside[f] then
		local moved = {}
		for i = 1, select("#", f:GetRegions()) do
			local r = select(i, f:GetRegions())
			if not own[r] and r ~= keep then
				moved[#moved + 1] = r
			end
		end
		for i = 1, #moved do
			moved[i]:SetParent(stash)   -- (after the walk: a region moved away leaves the frame's list)
		end
		aside[f] = moved
	elseif not on and aside[f] then
		local moved = aside[f]
		for i = #moved, 1, -1 do
			moved[i]:SetParent(f)
		end
		aside[f] = nil
	end
end

local sizes = setmetatable({}, weak)   -- [frame] = { w, h } as its window made it
local function Resize(f, on, w, h)
	if not f then
		return
	end
	if on then
		if not sizes[f] then
			sizes[f] = { f:GetSize() }
		end
		f:SetSize(w, h or w)
	elseif sizes[f] then
		f:SetSize(sizes[f][1], sizes[f][2])
		sizes[f] = nil
	end
end

--------------------------------------------------------------------------------
-- the painted states of a button: rest, lit under the pointer, pressed while held
--------------------------------------------------------------------------------

local states = setmetatable({}, weak)   -- [button] = { rest, lit, down, on, over, held }

local function StateLook(c)
	c.rest:SetShown(c.on and not c.over and not c.held or false)
	c.lit:SetShown(c.on and c.over and not c.held or false)
	c.down:SetShown(c.on and c.held or false)
end

local function State_Enter(b)
	local c = states[b]
	if c then
		c.over = true
		StateLook(c)
	end
end

local function State_Leave(b)
	local c = states[b]
	if c then
		c.over, c.held = nil, nil
		StateLook(c)
	end
end

local function State_Down(b)
	local c = states[b]
	if c then
		c.held = true
		StateLook(c)
	end
end

local function State_Up(b)
	local c = states[b]
	if c then
		c.held = nil
		StateLook(c)
	end
end

-- `rest`, `lit`, `down`: the three regions (the cog's pieces, a button's runs: anything with SetShown)
local function States(b, rest, lit, down)
	local c = { rest = rest, lit = lit, down = down or lit, on = true }
	states[b] = c
	Perf.HookScript(b, "OnEnter", State_Enter)
	Perf.HookScript(b, "OnLeave", State_Leave)
	Perf.HookScript(b, "OnMouseDown", State_Down)
	Perf.HookScript(b, "OnMouseUp", State_Up)
	StateLook(c)
	return c
end

local function StatesOn(b, on)
	local c = states[b]
	if c then
		c.on = on and true or false
		c.over = c.on and b:IsMouseOver() or nil
		StateLook(c)
	end
end

-- a run's three textures shown and hidden as one (a button's rest or lit)
local function RunRegion(r)
	return { SetShown = function(_, on)
		ShowRun(r, on)
	end }
end

--------------------------------------------------------------------------------
-- the frame: made at the first dress (the map's first open), on the window, the column and the map
--------------------------------------------------------------------------------

local art   -- the frame's pieces

local CogClick = Perf.Shared("OnClick on the map scroll's cog", function(self)
	MelloUI:PlayUISound("click")
	local M = Map.win and Map.win.module
	if M and M.ToggleLayers then
		M:ToggleLayers()
	end
	State_Leave(self)
	if self:IsMouseOver() then
		State_Enter(self)
	end
end, "script")

local CogEnter = Perf.Shared("OnEnter on the map scroll's cog", function(self)
	W.ShowTooltip(self, W.Tr(TEXT.layers), W.Tr(TEXT.layersTip))
end, "script")

-- the slider's painted - and +: a step down or up
local StepClick = Perf.Shared("OnClick on the map scroll's icon size steps", function(self)
	local s = Map.win and Map.win.iconScale
	local tr = s and s.Slider
	if not tr then
		return
	end
	MelloUI:PlayUISound("click")
	local lo, hi = tr:GetMinMaxValues()
	local v = (tr:GetValue() or 1) + self.step * (s.melloStep or 0.05)
	tr:SetValue(max(lo or v, min(hi or v, v)))
end, "script")

local function MakeFrame(win)
	local f, col = win.frame, win.module:QuestLog().Column()
	local a = { all = {}, col = {} }
	local function Keep(list, ...)
		for i = 1, select("#", ...) do
			local t = select(i, ...)
			if t then
				list[#list + 1] = t
			end
		end
	end
	-- the window: the stone, the rails, the banner and the hint strip; the map's parchment under the map
	a.stone = Tile(f, "BACKGROUND", -6, "stone")
	a.railL, a.railR = Tex(f, "BORDER", 0), Tex(f, "BORDER", 0)
	for _, t in ipairs({ a.railL, a.railR }) do
		t:SetTexture(RAILS, "CLAMP", "REPEAT")
	end
	a.railL:SetWidth(RAIL.rail_left[3])
	a.railR:SetWidth(RAIL.rail_right[3])
	a.railL:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -LAY.top_h)
	a.railL:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, LAY.foot_h - LAY.rail_under)
	a.railR:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -LAY.top_h)
	a.railR:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, LAY.foot_h - LAY.rail_under)
	a.top = Run(f, "ARTWORK", 0, "top", "top_left", "top_right")
	a.foot = Run(f, "ARTWORK", 2, "foot", "foot_left", "foot_right")
	a.paper = Tile(f, "BACKGROUND", -4, "paper")
	-- the search row: the field, the slider (its - and + its steps)
	a.field = Run(f, "ARTWORK", 4, "field", "field_left", "field_right")
	a.zoom = Run(f, "ARTWORK", 4, "zoom", "zoom_left", "zoom_right")
	a.steps = {}
	for i, step in ipairs({ -1, 1 }) do
		local b = CreateFrame("Button", nil, f)
		b:SetFrameLevel(f:GetFrameLevel() + 21)
		local p = P[step < 0 and "zoom_left" or "zoom_right"]
		b:SetSize(p[5], p[6])
		b.step = step
		local light = b:CreateTexture(nil, "HIGHLIGHT")
		own[light] = true
		Piece(light, step < 0 and "zoom_left" or "zoom_right")
		light:SetAllPoints(b)
		light:SetBlendMode("ADD")
		light:SetAlpha(0.35)
		Perf.SetScript(b, "OnClick", StepClick)
		a.steps[i] = b
	end
	-- over the map: its parchment's torn edge, its rollers, the cog
	local over = CreateFrame("Frame", nil, f)
	over:SetFrameLevel(f:GetFrameLevel() + 18)
	over:SetAllPoints(f)
	a.over = over
	a.mapRing = Ring(over, "ARTWORK", 0, "msheet")
	a.mrollTop = Run(over, "ARTWORK", 3, "mroll_top", "mroll_top_left", nil)
	a.mrollBot = Run(over, "ARTWORK", 3, "mroll_bot", "mroll_bot_left", "mroll_bot_right")
	local holder = CreateFrame("Frame", nil, over)
	holder:SetFrameLevel(over:GetFrameLevel() + 2)
	local cs = LAY.cog[3]
	holder:SetSize(cs, cs)
	local cog = CreateFrame("Button", nil, holder)
	cog:SetAllPoints(holder)
	cog:RegisterForClicks("LeftButtonUp")
	local function Cog(name)
		local t = Tex(cog, "ARTWORK", 0, name)
		t:SetPoint("CENTER")
		return t
	end
	States(cog, Cog("cog_rest"), Cog("cog_lit"), Cog("cog_pressed"))
	Perf.SetScript(cog, "OnClick", CogClick)
	Perf.HookScript(cog, "OnEnter", CogEnter)
	Perf.HookScript(cog, "OnLeave", W.TipLeave)
	a.cogHolder, a.cog = holder, cog
	Map.pad = { rail = holder, first = cog }
	-- the Layers' small scroll round the column: its parchment, its torn edge, its rollers, its heading
	a.scroll = Tile(col, "BACKGROUND", -6, "scroll")
	a.colRing = Ring(col, "BORDER", 0, "lsheet")
	a.lrollTop = Run(col, "ARTWORK", 3, "lroll_top", "lroll_top_left", "lroll_top_right")
	a.lrollBot = Run(col, "ARTWORK", 3, "lroll_bot", "lroll_bot_left", "lroll_bot_right")
	a.heading = W.Text(col, "GameFontNormalLarge", W.Tr(TEXT.layers))
	own[a.heading] = true
	a.heading:SetPoint("CENTER", col, "TOP", 0, -LAY.heading)
	Ink(a.heading, INK.title)
	Keep(a.all, a.stone, a.railL, a.railR, a.paper)
	for _, r in ipairs({ a.top, a.foot, a.field, a.zoom, a.mrollTop, a.mrollBot }) do
		Keep(a.all, r.m, r.l, r.r)
	end
	Keep(a.all, over, unpack(a.steps))
	Keep(a.col, a.scroll, a.heading, unpack(a.colRing.all))
	for _, r in ipairs({ a.lrollTop, a.lrollBot }) do
		Keep(a.col, r.m, r.l, r.r)
	end
	Keep(a.all, unpack(a.mapRing.all))
	return a
end

--------------------------------------------------------------------------------
-- the Layers page: the group headings on the section band, the rows' row light and tick boxes, the hint lines in ink
-- and their buttons painted, the scrollbar painted
--------------------------------------------------------------------------------

local heads = setmetatable({}, weak)   -- [heading] = its band
local rows = setmetatable({}, weak)    -- [row] = { glow, off, on }
local hints = setmetatable({}, weak)   -- [button] = { rest, lit }
local bars = setmetatable({}, weak)    -- [bar] = { track, thumb }

local function TickLook(cb)
	local t = rows[cb.melloRow]
	if t and t.dressed then
		local on = cb:GetChecked() and true or false
		t.on:SetShown(on)
		t.off:SetShown(not on)
	end
end

local Tick_Checked = Perf.Shared("SetChecked on the map scroll's tick boxes", function(cb)
	TickLook(cb)
end, "hook")

local Tick_Click = Perf.Shared("OnClick on the map scroll's tick boxes", function(cb)
	TickLook(cb)
end, "script")

local function GlowLook(r)
	local t = rows[r]
	if t and t.dressed then
		ShowRun(t.glow, (r:IsMouseOver() or (r.switch and r.switch:IsMouseOver())) and true or false)
	end
end

local Row_Over = Perf.Shared("OnEnter / OnLeave on the map scroll's layer rows", function(self)
	GlowLook(self.melloRow or self)
end, "script")

-- `h`'s band (the section band, as wide as the page), its name on it in ink, or the heading as the column laid it
local function DressHead(h, on, width)
	local b = heads[h]
	if on and not b then
		b = Run(h, "BACKGROUND", 0, "band", "band_left", "band_right")
		heads[h] = b
	end
	if b then
		ShowRun(b, on)
	end
	if on then
		LayRun(b, h, "TOPLEFT", 0, 0, width)
		Save(h.label)
		h.label:ClearAllPoints()
		h.label:SetPoint("LEFT", h, "LEFT", LG.BAND_X, 0)
		Ink(h.label, INK.title, "selectedTrim")
		Hide(h.line)
	else
		Restore(h.label)
		Uninked(h.label)
		Unhide(h.line)
	end
end

local function DressRow(r, on, width)
	local t = rows[r]
	local cb = r.switch
	if on and not t then
		t = { glow = Run(r, "BACKGROUND", 0, "glow", "glow_left", "glow_right"), off = Tex(cb, "ARTWORK", 1, "tick_off"),
			on = Tex(cb, "ARTWORK", 1, "tick_on") }
		t.off:SetPoint("CENTER")
		t.on:SetPoint("CENTER")
		rows[r] = t
		cb.melloRow = r
		Perf.hooksecurefunc(cb, "SetChecked", Tick_Checked)
		Perf.HookScript(cb, "OnClick", Tick_Click)
		if r.plate then
			r.melloRow = r
			Perf.HookScript(r, "OnEnter", Row_Over)
			Perf.HookScript(r, "OnLeave", Row_Over)
			Perf.HookScript(cb, "OnEnter", Row_Over)
			Perf.HookScript(cb, "OnLeave", Row_Over)
		end
	end
	if not t then
		return
	end
	t.dressed = on
	Aside(cb, on)
	Resize(cb, on, LG.TICK)
	if on then
		LayRun(t.glow, r, "TOPLEFT", -LG.GLOW_X, LG.GLOW_Y, width + 2 * LG.GLOW_X)
		if r.plate and r.plate.SetParent then
			r.plate:SetParent(stash)
		end
		Ink(r.label, INK.title, "text")
		TickLook(cb)
		GlowLook(r)
	else
		ShowRun(t.glow, false)
		t.on:Hide()
		t.off:Hide()
		if r.plate and r.plate.SetParent then
			r.plate:SetParent(r)
		end
		Uninked(r.label)
	end
end

local function DressHint(e, on)
	local b = e.button
	local h = hints[b]
	if on and not h then
		h = { rest = Run(b, "BACKGROUND", 0, "button_rest", "button_rest_left", "button_rest_right"),
			lit = Run(b, "BACKGROUND", 1, "button_lit", "button_lit_left", "button_lit_right") }
		hints[b] = h
		States(b, RunRegion(h.rest), RunRegion(h.lit))
	end
	if on then
		Ink(e.line, INK.title, "text")
		Aside(b, true, b.GetFontString and b:GetFontString() or nil)
		local w = b:GetWidth() or 60
		LayRun(h.rest, b, "TOPLEFT", 0, 0, w)
		LayRun(h.lit, b, "TOPLEFT", 0, 0, w)
	else
		Uninked(e.line)
		Aside(b, false)
	end
	if h then
		StatesOn(b, on)
	end
end

local function ThumbLay(thumb)
	local d = thumb and bars[thumb]
	if d and d.dressed then
		LayDown(d.thumb, thumb)
	end
end

local Thumb_Height = Perf.Shared("SetHeight on the map scroll's scrollbar thumb", function(thumb)
	ThumbLay(thumb)
end, "hook")

local function DressBar(bar, on)
	if not bar then
		return
	end
	local d = bars[bar]
	if on and not d then
		d = { track = Down(bar, "BACKGROUND", 0, "track"), thumb = Down(bar, "ARTWORK", 2, "thumb") }
		bars[bar] = d
		bars[bar.thumb] = d
		Perf.hooksecurefunc(bar.thumb, "SetHeight", Thumb_Height)
	end
	if not d then
		return
	end
	d.dressed = on
	for _, x in ipairs({ d.track, d.thumb }) do
		x.t:SetShown(on)
		x.m:SetShown(on)
		x.b:SetShown(on)
	end
	if on then
		-- (the track's own fill set aside; the thumb stays the slider's, its painting see-through)
		local keep = bar.thumb
		Aside(bar, true, keep)
		keep:SetAlpha(0)
		LayDown(d.track, bar)
		LayDown(d.thumb, bar.thumb)
	else
		Aside(bar, false)
		bar.thumb:SetAlpha(1)
	end
end

local function DressLayers(Log, on)
	local S = Log.S
	local width = Log.T.W - 2 * Log.T.PAD - LG.SCROLL_RIGHT
	for _, h in ipairs(S.layerHeads or {}) do
		DressHead(h, on, width)
	end
	for _, r in ipairs(S.layerRows or {}) do
		DressRow(r, on, width)
	end
	for _, e in ipairs(S.layerHints or {}) do
		DressHint(e, on)
	end
	DressBar(S.layersBar, on)
end

--------------------------------------------------------------------------------
-- the window dressed, and laid on its size
--------------------------------------------------------------------------------

-- the book stands in for the quest log (its module on, the Oldschool look on MelloUI's own windows)
function Map:Want()
	return Book.Active() and true or false
end

local function InkCode(c)
	return ("|cff%02x%02x%02x"):format(floor(c[1] * 255 + 0.5), floor(c[2] * 255 + 0.5), floor(c[3] * 255 + 0.5))
end

-- the window's parts this look lays elsewhere (their own places saved first, put back after)
local function Moved(win, box, list)
	local slider = win.iconScale
	return { box or false, list or false, slider and slider.Slider or false, slider and slider.box or false,
		win.name or false, win.coords or false, win.grip or false }
end

function Map:Dress(win, on)
	local f = win.frame
	if not f then
		return
	end
	self.win = win
	local Log = win.module:QuestLog()
	local Search = win.module:Search()
	local box, list = Search.S.box, Search.S.list
	local shell = win.shell
	if on then
		if not stash then
			stash = CreateFrame("Frame")
			stash:Hide()
		end
		art = art or MakeFrame(win)
		for _, r in ipairs(Moved(win, box, list)) do
			if r then
				Save(r)
			end
		end
	end
	if art then
		for _, t in ipairs(art.all) do
			t:SetShown(on)
		end
		for _, t in ipairs(art.col) do
			t:SetShown(on)
		end
	end
	StatesOn(art and art.cog, on)
	Panel(win.body, on)
	Panel(Log.Column(), on)
	-- the search on the painted field (its magnifier painted): the window's own field and glass set aside
	if box then
		if box.melloField then
			box.melloField:SetShown(not on)
		end
		if box.searchIcon then
			box.searchIcon:SetParent(on and stash or box)
		end
	end
	-- the icon size slider on the painted one: its own track set aside, its knob the painted knob, its value on the stone
	local slider = win.iconScale
	local tr = slider and slider.Slider
	if tr then
		local knob = tr.ring
		if on then
			Aside(tr, true, knob)
			Resize(knob, true, LAY.knob)
			Piece(knob, "knob")
		else
			Aside(tr, false)
			Resize(knob, false)
			MelloUI.Icons.Set(knob, "ctl_knob", knob:GetWidth())
		end
		if slider.box and slider.box.field then
			slider.box.field:SetShown(not on)
		end
	end
	if on then
		Hide(win.iconLabel)
	else
		Unhide(win.iconLabel)
	end
	-- the close painted on the banner's end (the Book's light over it), the grip painted on the hint strip
	local close = shell and shell.close
	if close then
		if not close.melloMapLight then
			local light = close:CreateTexture(nil, "HIGHLIGHT")
			own[light] = true
			light:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
			light:SetBlendMode("ADD")
			light:SetAllPoints(close)
			close.melloMapLight = light
		end
		close.melloMapLight:SetShown(on)
		Aside(close, on)
		Resize(close, on, LAY.close[3])
		if not on then
			shell:LayClose()   -- (its own size and place: the shell laid it before this, at its own switch)
		end
	end
	Aside(win.grip, on)
	Resize(win.grip, on, LAY.grip[3])
	-- the texts: the title on the banner and the search's hint in the plates' light inks, the value on the stone too;
	-- the hint line and the coordinates on the hint strip in ink, the coordinates' labels in ink too (Map.lua's
	-- coordsCode; the palette's gold off)
	local title = shell and shell.title
	local hint = box and box.Instructions
	local value = slider and slider.box
	win.coordsCode = on and InkCode(INK.title) or nil
	win.shownCoords = nil
	if on then
		Book.Light(title, "title")
		Book.Light(hint, "faint")
		Book.Light(value, "plate")
		Ink(win.name, INK.title, "text")
		Ink(win.coords, INK.faded, "text")
	else
		if title then
			Kit:Paint(title, "selectedTrim", "text")
		end
		if hint then
			W.Paint(hint, "mutedText", "text")
		end
		if value then
			W.Paint(value, "text", "text")
		end
		Uninked(win.name)
		Uninked(win.coords)
	end
	DressLayers(Log, on)
	if not on then
		for _, r in ipairs(Moved(win, box, list)) do
			if r then
				Restore(r)
			end
		end
	end
	-- (2.1.116; the user: "We have 2 icon size sliders on the map, the big one with % stays, the small one goes away")
	-- Widgets' own lay of an Oldschool slider (the Book's frame with its - and +) kept off the painted one while the
	-- scroll dresses it; laid whole again once its track and knob are back (so its lay has the last word)
	if slider and W.SliderPainted then
		W.SliderPainted(slider, on)
	end
end

function Map:Lay(win)
	local f, a, body = win.frame, art, win.body
	if not (f and a) then
		return
	end
	local Log = win.module:QuestLog()
	local col = Log.Column()
	local mapW = win.mapW or 0
	local h = f:GetHeight() or 0
	local w = f:GetWidth() or 0
	local mapH = h - G.TOP - G.BOTTOM
	-- the window: its bands' middles, the rails, the stone, all repeated on its size
	LayRun(a.top, f, "TOPLEFT", 0, 0, w)
	LayRun(a.foot, f, "BOTTOMLEFT", 0, LAY.foot_h, w)
	local railH = max(h - LAY.top_h - LAY.foot_h + LAY.rail_under, 1)
	local r = RAIL.rail_left
	a.railL:SetTexCoord(r[1] / RW, r[2] / RW, 0, railH / r[4])
	r = RAIL.rail_right
	a.railR:SetTexCoord(r[1] / RW, r[2] / RW, 0, railH / r[4])
	local st = LAY.stone
	LayTile(a.stone, f, w, h, st[1], st[2], st[3], st[4])
	-- the map in its parchment: the paper under it (seen where the map is see-through), its torn edge over it, the
	-- rollers over that, the cog on the top roller's end
	LayTile(a.paper, body, mapW, mapH, 0, 0, 0, 0)
	LayRing(a.mapRing, body, mapW, mapH, LAY.map_ring, LAY.map_corner)
	local m = LAY.mroll_top
	LayRun(a.mrollTop, body, "TOPLEFT", -m[1], m[3], mapW + m[1] - m[2])
	m = LAY.mroll_bot
	LayRun(a.mrollBot, body, "BOTTOMLEFT", -m[1], m[3], mapW + m[1] + m[2])
	a.cogHolder:ClearAllPoints()
	a.cogHolder:SetPoint("CENTER", body, "TOPRIGHT", LAY.cog[1], LAY.cog[2])
	-- the Layers' scroll round the column (as tall as the map's parchment and a little more, as painted)
	local cw, ch = Log.T.W, mapH + G.COL_TOP - G.COL_BOTTOM
	LayTile(a.scroll, col, cw, ch, 0, 0, 0, 0)
	LayRing(a.colRing, col, cw, ch, LAY.col_ring, LAY.col_corner)
	m = LAY.lroll_top
	LayRun(a.lrollTop, col, "TOPLEFT", -m[1], m[3], cw + m[1] + m[2])
	m = LAY.lroll_bot
	LayRun(a.lrollBot, col, "BOTTOMLEFT", -m[1], m[3], cw + m[1] + m[2])
	a.heading:SetText(W.Tr(TEXT.layers))
	-- the search row: the field half the map's width (as much as leaves room for the slider), the slider after it,
	-- its value after that
	local fl = LAY.field
	local sl = LAY.slider
	local fieldW = max(P.field_left[5] + P.field_right[5],
		min(mapW * LAY.field_share, mapW - sl[1] - sl[4] - LAY.percent - 40))
	local fx = G.LEFT + fl[1]
	LayRun(a.field, f, "TOPLEFT", fx, -fl[2], fieldW)
	local Search = win.module:Search()
	local box, list = Search.S.box, Search.S.list
	local y = -LAY.row_y
	if box then
		local inset = box.GetTextInsets and box:GetTextInsets() or 0
		box:ClearAllPoints()
		box:SetPoint("LEFT", f, "TOPLEFT", fx + LAY.text_at - (tonumber(inset) or 0), y)
		box:SetPoint("RIGHT", f, "TOPLEFT", fx + fieldW - 10, y)
		if list then
			list:ClearAllPoints()
			list:SetPoint("TOPLEFT", f, "TOPLEFT", fx, -(fl[2] + fl[3] + 2))
		end
	end
	local zx = fx + fieldW + sl[1]
	LayRun(a.zoom, f, "TOPLEFT", zx, -sl[2], sl[4])
	local zl, zr = P.zoom_left[5], P.zoom_right[5]
	a.steps[1]:ClearAllPoints()
	a.steps[1]:SetPoint("TOPLEFT", f, "TOPLEFT", zx, -sl[2])
	a.steps[2]:ClearAllPoints()
	a.steps[2]:SetPoint("TOPLEFT", f, "TOPLEFT", zx + sl[4] - zr, -sl[2])
	local slider = win.iconScale
	if slider then
		local tr = slider.Slider
		tr:ClearAllPoints()
		tr:SetPoint("LEFT", f, "TOPLEFT", zx + zl - 2, y)
		tr:SetPoint("RIGHT", f, "TOPLEFT", zx + sl[4] - zr + 2, y)
		if slider.box then
			slider.box:ClearAllPoints()
			slider.box:SetPoint("LEFT", f, "TOPLEFT", zx + sl[4] + LAY.percent, y)
		end
	end
	-- the title on the banner between the compass and the banner's end; the close on its painted cross
	local shell = win.shell
	local title = shell and shell.title
	if title then
		-- (in the title face as the book's banner name, at the banner's size: the shell's painted titles' way)
		Kit:TitleFont(title, true)
		local ok, face, _, flags = pcall(title.GetFont, title)
		if ok and type(face) == "string" then
			MelloUI:SetFace(title, face, LAY.title[4], type(flags) == "string" and flags or "")
		end
		title:ClearAllPoints()
		title:SetPoint("CENTER", f, "TOP", (LAY.title[1] - LAY.title[2]) / 2, -LAY.title[3])
	end
	local close = shell and shell.close
	if close then
		close:ClearAllPoints()
		close:SetPoint("CENTER", f, "TOPRIGHT", -LAY.close[1], -LAY.close[2])
	end
	-- the hint strip: the hint line from its left, the coordinates before the painted grip, the grip on it
	local hy = LAY.hint[2]
	if win.coords then
		win.coords:ClearAllPoints()
		win.coords:SetPoint("RIGHT", f, "BOTTOMRIGHT", -LAY.coords, hy)
	end
	if win.name then
		win.name:ClearAllPoints()
		win.name:SetPoint("LEFT", f, "BOTTOMLEFT", LAY.hint[1], hy)
		win.name:SetPoint("RIGHT", win.coords or f, win.coords and "LEFT" or "BOTTOMRIGHT", -12, 0)
	end
	if win.grip then
		win.grip:ClearAllPoints()
		win.grip:SetPoint("CENTER", f, "BOTTOMRIGHT", -LAY.grip[1], LAY.grip[2])
	end
	-- the Layers page's parts (made with the page: the first time the look dresses it, or later)
	local width = Log.T.W - 2 * Log.T.PAD - LG.SCROLL_RIGHT
	local S = Log.S
	for _, hd in ipairs(S.layerHeads or {}) do
		if not heads[hd] or not heads[hd].m:IsShown() then
			DressHead(hd, true, width)
		end
	end
	for _, row in ipairs(S.layerRows or {}) do
		if not (rows[row] and rows[row].dressed) then
			DressRow(row, true, width)
		end
	end
	for _, e in ipairs(S.layerHints or {}) do
		local hb = hints[e.button]
		if not (hb and states[e.button].on) then
			DressHint(e, true)
		end
	end
	local bar = S.layersBar
	if bar and not (bars[bar] and bars[bar].dressed) then
		DressBar(bar, true)
	elseif bar then
		LayDown(bars[bar].track, bar)
	end
end

-- handed to the map (MelloUI_Map's module) when it loaded first; else its build reads Book.Map
local MapModule = MelloUI.GetModule and MelloUI:GetModule("Map")
if MapModule and MapModule.Look and MapModule.Look.Set then
	MapModule.Look.Set(Map)
end
