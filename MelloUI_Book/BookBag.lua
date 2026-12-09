--------------------------------------------------------------------------------
-- MelloUI Book - the backpack (2.1.116; docs/plans/backpack-oldschool.md)
--
-- The user, 2026-12-05: "Remake the Backpack to follow the Theme"; the pick "A: Book's sibling"; "i want it to scale
-- seamlessly and not cause visual problems" as own kinds and full bags grow the window; "make sure that the Item Icons
-- actually fit the Borders this time". MelloUI's own bag window (Modules/BagWindow.lua) in the book's look while
-- Oldschool's look dresses the bags: the window hands its look here (its M.Look; its shell covered, so the kit's dress
-- stands down) and keeps every function of its own. The bags' window only: the bank by kind keeps the kit's.
--
-- The art: chat A's empty window and its pieces sheet (the user's OK on each), cut by Workspace/BuildData/output/
-- backpack_cuts/cut_backpack.py, packed by Tools/make_book_backpack.py into Media/Oldschool/backpack*.tga and their
-- numbers (Media/BackpackBook.lua, ns.BackpackBookData). The window grows and nothing is stretched: its top band (the
-- banner, the search field, the three buttons) and its foot band (the money strip) are fixed ends with a middle
-- repeated across, the rails repeat down, the stone inside repeats both ways at one density, the plates and grooves are
-- fixed ends with a repeated middle (ends cut at their middle, never squeezed, when a plate is shorter than both).
--
-- The slots: the book's slot frame round each item; its rim (the frame with its well cut out) lies OVER the icon, so the
-- icon's edge is always under the rim, never past it; the search's dim, the cooldown and the highlight lie on the well's
-- own rect; the item's quality is light from behind the frame (Book.Quality, BookQuality.lua: the character page's
-- too), the game's own border set aside. A special bag's slots wear the pale rim in their bag's colour.
-- The buttons (clean up, Discard, settings), Sell Junk and the close stay the window's own (their clicks, tooltips and
-- the pad's focus unchanged): their own art set aside while this look shows, the painted states in its place.
--
--   Book.Bag   the dresser BagWindow.lua's M.Look calls (its API there)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (BookBag)")
local Book = MelloUI.Book
local Kit = MelloUI.Kit
local W, Look = MelloUI.Widgets, MelloUI.Look
local Number = MelloUI.Safe.Number
local INK = MelloUI.QuestInk and MelloUI.QuestInk.INK
local DATA = ns.BackpackBookData
if not (Book and DATA and INK) then
	return
end

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local ATLAS, STRIPS = MEDIA .. "backpack.tga", MEDIA .. "backpack_strips.tga"
local RAILS, STONE = MEDIA .. "backpack_rails.tga", MEDIA .. "backpack_stone.tga"
local PAPER = MEDIA .. "backpack_paper.tga"
local P, LAY, STRIP, RAIL, SOFT = DATA.pieces, DATA.lay, DATA.strips, DATA.rails, DATA.soft or {}
local AW, AH = DATA.atlas[1], DATA.atlas[2]
local SH = DATA.strips_size[2]
local RW = DATA.rails_size[1]
local weak = { __mode = "k" }

local Bag = { G = DATA.G, GRAB = -LAY.grab }
Book.Bag = Bag

-- the slot frame (its piece's px and units) and its hole, the well the item shows through
local SLOT = P.slot
local SLOT_K = SLOT[5] / (SLOT[3] - SLOT[1])
local HOLE = DATA.hole
local HOLE_W, HOLE_H = (HOLE[3] - HOLE[1]) * SLOT_K, (HOLE[4] - HOLE[2]) * SLOT_K
-- the frame's middle from the button's, so the hole's middle is the item's
local FRAME_DX = SLOT[5] / 2 - (HOLE[1] + HOLE[3]) / 2 * SLOT_K
local FRAME_DY = -(SLOT[6] / 2 - (HOLE[2] + HOLE[4]) / 2 * SLOT_K)
-- the brass's own edge in the frame piece (px of its 87 x 85: the clear round it left, top, right, bottom) and its
-- corners' cut (px; measured 2026-12-09): where the quality glow lies (Book.Quality)
local RIM_CLEAR, RIM_CHAMFER = { 2, 1, 1, 0 }, 7

-- the side ribbons: the Spellbook's (spellbook_states.tga), turned to hang on the left, their inner end under the rail
local RIBBONS, RIB_SIZE, RIB_K = MEDIA .. "spellbook_states.tga", 256, 0.42
local RIB = { rest = { 0, 0, 139, 96, 4 }, lit = { 0, 128, 139, 250, 12 } }   -- px, and how far its top rides up
local RIB_UNDER, RIB_TOP, RIB_STEP = 14, 116, 44   -- under the rail; the first's top, the next's below it
local TAB_KEYS = { "bags", "reagent" }

local HOVER_A = 0.5   -- the brass +'s light under the pointer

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

-- a plate, groove or field: its two ends and the strip's middle repeated between them
local function Three(parent, layer, sub, name)
	local s = STRIP[name]
	local m = Tex(parent, layer, sub)
	m:SetTexture(STRIPS, "REPEAT", "CLAMP")
	m:SetHeight(s[4])
	return { left = name .. "_left", right = name .. "_right", strip = name, m = m,
		l = Tex(parent, layer, sub + 1, name .. "_left"), r = Tex(parent, layer, sub + 1, name .. "_right") }
end

-- laid `width` across from rel's relPoint + (x, y) (the plate's middle line there)
local function LayThree(p, rel, relPoint, x, y, width)
	local pl, pr = P[p.left], P[p.right]
	local lw, rw = pl[5], pr[5]
	local l, m, r = p.l, p.m, p.r
	if width >= lw + rw then
		l:SetWidth(lw)
		l:SetTexCoord(pl[1] / AW, pl[3] / AW, pl[2] / AH, pl[4] / AH)
		r:SetWidth(rw)
		r:SetTexCoord(pr[1] / AW, pr[3] / AW, pr[2] / AH, pr[4] / AH)
		local s = STRIP[p.strip]
		-- (a unit under the left end: no hairline; under the right end as far as its soft edge, as painted)
		local mw = width - lw - rw + 1 + (SOFT[p.strip] or 1)
		m:SetWidth(mw)
		m:SetTexCoord(0, mw / s[3], s[1] / SH, s[2] / SH)
		m:ClearAllPoints()
		m:SetPoint("LEFT", rel, relPoint, x + lw - 1, y)
		m:Show()
	else
		-- shorter than both ends: each end cut at the plate's middle (its own pixels, never squeezed)
		local half = width / 2
		l:SetWidth(half)
		l:SetTexCoord(pl[1] / AW, (pl[1] + (pl[3] - pl[1]) * half / lw) / AW, pl[2] / AH, pl[4] / AH)
		r:SetWidth(width - half)
		r:SetTexCoord((pr[3] - (pr[3] - pr[1]) * (width - half) / rw) / AW, pr[3] / AW, pr[2] / AH, pr[4] / AH)
		m:Hide()
	end
	l:ClearAllPoints()
	l:SetPoint("LEFT", rel, relPoint, x, y)
	r:ClearAllPoints()
	r:SetPoint("RIGHT", rel, relPoint, x + width, y)
	l:Show()
	r:Show()
end

local function HideThree(p)
	p.l:Hide()
	p.m:Hide()
	p.r:Hide()
end

--------------------------------------------------------------------------------
-- the frame: made at the first dress, on the window itself (under its content)
--------------------------------------------------------------------------------

local art   -- the frame's textures
local stash -- a hidden frame: the controls' own art set aside while this look shows

local function Band(f, layer, sub, name, top)
	local point = top and "TOP" or "BOTTOM"
	local b = { l = Tex(f, layer, sub + 1, name .. "_left"), r = Tex(f, layer, sub + 1, name .. "_right") }
	b.l:SetPoint(point .. "LEFT", f, point .. "LEFT", 0, 0)
	b.r:SetPoint(point .. "RIGHT", f, point .. "RIGHT", 0, 0)
	b.m = Tex(f, layer, sub)
	b.m:SetTexture(STRIPS, "REPEAT", "CLAMP")
	-- (its middle under the right end's soft edge, as the painting's)
	b.m:SetPoint("TOPLEFT", b.l, "TOPRIGHT", 0, 0)
	b.m:SetPoint("BOTTOMRIGHT", b.r, "BOTTOMLEFT", LAY.soft, 0)
	return b
end

local function Rail(f, name, side)
	local t = Tex(f, "BORDER", 0)
	t:SetTexture(RAILS, "CLAMP", "REPEAT")
	t:SetWidth(RAIL[name][3])
	t:SetPoint("TOP" .. side, f, "TOP" .. side, 0, -LAY.top_h)
	t:SetPoint("BOTTOM" .. side, f, "BOTTOM" .. side, 0, LAY.foot_h - LAY.rail_under)
	return t
end

local function MakeFrame(f)
	local a = { all = {} }
	a.stone = Tex(f, "BACKGROUND", -6)
	a.stone:SetTexture(STONE, "REPEAT", "REPEAT")
	local st = LAY.stone
	a.stone:SetPoint("TOPLEFT", f, "TOPLEFT", st[1], -st[2])
	a.stone:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -st[3], st[4])
	a.railL, a.railR = Rail(f, "rail_left", "LEFT"), Rail(f, "rail_right", "RIGHT")
	a.top = Band(f, "ARTWORK", 0, "top", true)
	a.foot = Band(f, "ARTWORK", 2, "foot", false)
	-- (2.1.117, the Design Standard's art request 5, ChatGPT's ruling: "keep the shipped painted border, stone band,
	-- rail and brass corners exactly as they are, replace only the paper inside the border's inner line with the tiled
	-- v2 fill") the money strip's paper: the one parchment, tiled at its one density under the foot band, whose own
	-- paper is cut out of it (Tools/make_book_backpack.py's FOOT); never stretched, the window's width only shows more
	-- of it (Lay)
	a.paper = Tex(f, "ARTWORK", 1)
	a.paper:SetTexture(PAPER, "REPEAT", "REPEAT")
	local fp = LAY.foot_paper
	a.paper:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", fp[1], fp[3])
	a.paper:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -fp[2], fp[4])
	-- the search field: its left end where the painting has it, its right end laid as far left of the settings as
	-- painted (Lay), its middle repeated between
	a.field = Three(f, "ARTWORK", 4, "field")
	a.field.l:SetPoint("TOPLEFT", f, "TOPLEFT", LAY.field[1], -LAY.field[2])
	a.field.m:SetPoint("TOPLEFT", a.field.l, "TOPRIGHT", -1, 0)
	a.field.m:SetPoint("BOTTOMRIGHT", a.field.r, "BOTTOMLEFT", SOFT.field or 1, 0)
	a.divider = Tex(f, "ARTWORK", 6, "divider")
	for _, t in ipairs({ a.stone, a.railL, a.railR, a.top.l, a.top.m, a.top.r, a.paper, a.foot.l, a.foot.m, a.foot.r,
		a.field.l, a.field.m, a.field.r }) do
		a.all[#a.all + 1] = t
	end
	return a
end

--------------------------------------------------------------------------------
-- the controls: the window's own buttons, their art set aside, the painted states in its place
--------------------------------------------------------------------------------

local controls = setmetatable({}, weak)   -- [button] = { kind, rest, lit, down / light, moved, on, over, held, w, h }

local function ControlLook(c)
	if c.kind == "sell" then
		c.rest:SetShown(c.on)
		c.rest:SetVertexColor(c.held and 0.7 or 1, c.held and 0.7 or 1, c.held and 0.7 or 1)
		c.lit:SetShown(c.on and c.over and not c.held or false)
	elseif c.rest then
		c.rest:SetShown(c.on and not c.over and not c.held or false)
		c.lit:SetShown(c.on and c.over and not c.held or false)
		c.down:SetShown(c.on and c.held or false)
	end
end

local function Control_Enter(b)
	local c = controls[b]
	if c then
		c.over = true
		ControlLook(c)
	end
end

local function Control_Leave(b)
	local c = controls[b]
	if c then
		c.over, c.held = nil, nil
		ControlLook(c)
	end
end

local function Control_Down(b)
	local c = controls[b]
	if c then
		c.held = true
		ControlLook(c)
	end
end

local function Control_Up(b)
	local c = controls[b]
	if c then
		c.held = nil
		ControlLook(c)
	end
end

local function Control(b, kind)
	local c = controls[b]
	if c then
		return c
	end
	c = { kind = kind, moved = {} }
	if kind == "sell" then
		-- the Book's tab plate (pressed: the plate at rest, as the sketch), lit under the pointer
		c.rest = Book.Piece(b, "pressed", "BACKGROUND", 5)
		c.rest:SetAllPoints(b)
		c.lit = Book.Piece(b, "lit", "BACKGROUND", 6)
		c.lit:SetPoint("CENTER")
		own[c.rest], own[c.lit] = true, true
	elseif kind then
		c.rest = Tex(b, "ARTWORK", 5, kind .. "_rest")
		c.lit = Tex(b, "ARTWORK", 5, kind .. "_lit")
		c.down = Tex(b, "ARTWORK", 5, kind .. "_pressed")
		c.rest:SetPoint("CENTER")
		c.lit:SetPoint("CENTER")
		c.down:SetPoint("CENTER")
	else
		-- the close: painted on the banner's end, the Book's light over it under the pointer
		c.light = Tex(b, "HIGHLIGHT", 0)
		c.light:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
		c.light:SetBlendMode("ADD")
		c.light:SetAllPoints(b)
	end
	Perf.HookScript(b, "OnEnter", Control_Enter)
	Perf.HookScript(b, "OnLeave", Control_Leave)
	Perf.HookScript(b, "OnMouseDown", Control_Down)
	Perf.HookScript(b, "OnMouseUp", Control_Up)
	controls[b] = c
	return c
end

-- `b` in the book's look (`on`) at w x h, or back in its own: its own art set aside under the hidden stash (each region
-- keeps its anchors; its own code may go on showing and hiding it there), then back on the button
local function DressControl(b, kind, on, w, h)
	if not b then
		return
	end
	local c = Control(b, kind)
	if on and not c.on then
		c.w, c.h = b:GetSize()
		local keep = b.GetFontString and b:GetFontString() or nil   -- (Sell Junk's label stays)
		for i = 1, select("#", b:GetRegions()) do
			local r = select(i, b:GetRegions())
			if not own[r] and r ~= keep then
				c.moved[#c.moved + 1] = r
			end
		end
		for i = 1, #c.moved do
			c.moved[i]:SetParent(stash)   -- (after the walk: a region moved away leaves the button's list)
		end
		b:SetSize(w, h or w)
		if kind == "sell" then
			local pw, ph = 155, 42   -- (the Book's plate the lit piece was drawn to: Book.Over)
			c.lit:SetSize(165 * w / pw, 55 * (h or w) / ph)
		end
	elseif not on and c.on then
		for i = #c.moved, 1, -1 do
			c.moved[i]:SetParent(b)
			c.moved[i] = nil
		end
		if c.w and c.h then
			b:SetSize(c.w, c.h)
		end
	end
	c.on = on and true or false
	if c.light then
		c.light:SetShown(c.on)
	end
	ControlLook(c)
end

--------------------------------------------------------------------------------
-- the item slots
--------------------------------------------------------------------------------

local slots = setmetatable({}, weak)   -- [item button] = { well, rim, base, on, q (its glow's frame) }
local tints = setmetatable({}, weak)   -- [item button] = its special bag's colour

local function FrameAt(t, b, base)
	local k = base / 37
	t:SetSize(SLOT[5] * k, SLOT[6] * k)
	t:ClearAllPoints()
	t:SetPoint("CENTER", b, "CENTER", FRAME_DX * k, FRAME_DY * k)
end

local function Rim(s, c)
	if c then
		Piece(s.rim, "rim_pale")
		s.rim:SetVertexColor(c[1], c[2], c[3])
	else
		Piece(s.rim, "rim")
		s.rim:SetVertexColor(1, 1, 1)
	end
end

local function InHole(region, b, x, y)
	if region then
		region:ClearAllPoints()
		region:SetPoint("TOPLEFT", b, "TOPLEFT", x, -y)
		region:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -x, y)
	end
end

local function Whole(region, b)
	if region then
		region:ClearAllPoints()
		region:SetAllPoints(b)
	end
end

-- the icon's own painted edge trimmed as the book's gear slots trim it (BookCharacter.lua's EDGE): what shows in the
-- hole is the same part of the icon as in the book's slots (the user in game, 2026-12-05: the bag's "item icon colours
-- are also too bright"; the edge the hole showed was the icon's own light bevel)
local ICON_EDGE = 0.07
local ICON_U = (0.5 - ICON_EDGE) * 37 / HOLE_W
local ICON_V = (0.5 - ICON_EDGE) * 37 / HOLE_H

-- the quality glow (Book.Quality, the user's pick C of 2026-12-09: light from behind the frame) in place of the game's
-- IconBorder: shown and hidden with it, from the game's own call (SetItemButtonQuality; the border set aside, never
-- written back)
local function QualityFrame(base)
	local k = base / 37
	local hw, hh, c = SLOT[5] * k / 2, SLOT[6] * k / 2, SLOT_K * k
	local pw, ph = SLOT[3] - SLOT[1], SLOT[4] - SLOT[2]
	return { out = { hw - FRAME_DX * k - RIM_CLEAR[1] * c - base / 2, hh + FRAME_DY * k - RIM_CLEAR[2] * c - base / 2,
		hw + FRAME_DX * k - RIM_CLEAR[3] * c - base / 2, hh - FRAME_DY * k - RIM_CLEAR[4] * c - base / 2 },
		band = { (HOLE[1] - RIM_CLEAR[1]) * c, (HOLE[2] - RIM_CLEAR[2]) * c, (pw - HOLE[3] - RIM_CLEAR[3]) * c,
			(ph - HOLE[4] - RIM_CLEAR[4]) * c },
		chamfer = RIM_CHAMFER * c }
end

-- (the glow's room: its neighbours' frames in the grid, the bag window's gap between buttons in a button's own units;
-- every side until the layout says which face a slot: QualitySides)
local function QualityRoom(q)
	local g = Bag.BW and Bag.BW.G
	local gap = g and g.GAP and g.SCALE and g.SCALE > 0 and g.GAP / g.SCALE
	if gap then
		local o = q.out
		local across, down = math.max(0, gap - o[1] - o[3]), math.max(0, gap - o[2] - o[4])
		q.room = { across, down, across, down }
		q.reach = { across, down, across, down }
	end
	return q
end

-- (the user, 2026-12-09: "Wider glow") after each layout: a side of a slot that faces another slot of its kind's grid
-- keeps the room to it, a side with none (the grid's edge: a heading, a seam, the window's edge) is free, its glow as
-- made. The places are the bag window's own for this layout (BW.Move.at: x, y of the content, a glide's end); a slot's
-- glow laid again only when its sides changed.
local here = {}   -- (reused) [x][y] = true: a slot placed there now (content px, rounded)
local function Taken(x, y)
	x, y = math.floor(x + 0.5), math.floor(y + 0.5)
	for dx = -1, 1 do
		local col = here[x + dx]
		if col and (col[y - 1] or col[y] or col[y + 1]) then
			return true
		end
	end
	return false
end

local function QualitySides()
	local BW = Bag.BW
	local at, g = BW and BW.Move and BW.Move.at, BW and BW.G
	local pitch = g and g.PITCH
	if not (at and pitch) then
		return
	end
	for _, col in pairs(here) do
		wipe(col)
	end
	for b, s in pairs(slots) do
		local p = s.on and b:IsShown() and at[b]
		if p then
			local x, y = math.floor(p[1] + 0.5), math.floor(p[2] + 0.5)
			here[x] = here[x] or {}
			here[x][y] = true
		end
	end
	for b, s in pairs(slots) do
		local p, q = s.on and b:IsShown() and at[b], s.q
		if p and q and s.scale ~= g.SCALE then   -- (Item Size another: the room in a button's units again, laid again)
			s.scale = g.SCALE
			QualityRoom(q)
			q.laidFor = nil
		end
		local room, reach = q and q.room, q and q.reach
		if p and room and reach then
			local x, y = p[1], p[2]
			local l = Taken(x - pitch, y) and room[1] or nil
			local t = Taken(x, y - pitch) and room[2] or nil
			local r = Taken(x + pitch, y) and room[3] or nil
			local d = Taken(x, y + pitch) and room[4] or nil
			if not q.laidFor or reach[1] ~= l or reach[2] ~= t or reach[3] ~= r or reach[4] ~= d then
				reach[1], reach[2], reach[3], reach[4] = l, t, r, d
				q.laidFor = true
				Book.Quality.Attach(b, b:GetParent(), q)
			end
		end
	end
end

local function Quality_On(b, quality)
	local s = slots[b]
	local border = b.IconBorder
	if s and s.on and border then
		Book.Quality.Set(b, border:IsShown() and quality or nil)
	end
end

-- (a slot dressed) what its border shows now: the item's quality while the game shows the border
local function QualityNow(b)
	local border, get = b.IconBorder, C_Container and C_Container.GetContainerItemInfo
	if not (border and border:IsShown() and get and b.GetBagID) then
		return nil
	end
	local ok, info = pcall(get, b:GetBagID(), b:GetID())
	return ok and type(info) == "table" and info.quality or nil
end

local function DressSlot(b)
	local s = slots[b]
	if not s then
		s = { well = Tex(b, "BACKGROUND", -7), rim = Tex(b, "OVERLAY", 3), base = b:GetWidth() }
		Piece(s.well, "slot")
		FrameAt(s.well, b, s.base)
		FrameAt(s.rim, b, s.base)
		slots[b] = s
		if b.SetItemButtonQuality then
			hooksecurefunc(b, "SetItemButtonQuality", Quality_On)
		end
	end
	if s.on then
		return
	end
	s.on = true
	if b.IconBorder then
		b.IconBorder:SetAlpha(0)
	end
	s.q, s.scale = QualityRoom(QualityFrame(s.base)), Bag.BW and Bag.BW.G and Bag.BW.G.SCALE
	Book.Quality.Attach(b, b:GetParent(), s.q)
	Book.Quality.Set(b, QualityNow(b))
	-- (the icon fills the button; the rim covers its edge: what shows of it, the dims, the cooldown
	-- and the light all in the hole)
	local x, y = (s.base - HOLE_W * s.base / 37) / 2, (s.base - HOLE_H * s.base / 37) / 2
	InHole(b.IconBorder, b, x, y)
	InHole(b.searchOverlay, b, x, y)
	InHole(b.ItemContextOverlay, b, x, y)
	InHole(b.Cooldown, b, x, y)
	InHole(b.GetHighlightTexture and b:GetHighlightTexture(), b, x, y)
	if b.icon then
		b.icon:SetTexCoord(0.5 - ICON_U, 0.5 + ICON_U, 0.5 - ICON_V, 0.5 + ICON_V)
	end
	local normal = b.GetNormalTexture and b:GetNormalTexture()
	if normal then
		normal:SetAlpha(0)
	end
	if b.ItemSlotBackground then
		b.ItemSlotBackground:SetAlpha(0)
	end
	Rim(s, tints[b])
	s.well:Show()
	s.rim:Show()
end

local function UndressSlot(b, s)
	s.on = false
	s.well:Hide()
	s.rim:Hide()
	Book.Quality.Detach(b)
	local border = b.IconBorder
	if border then
		-- (the template's: its size on the button's middle)
		border:ClearAllPoints()
		border:SetPoint("CENTER", b, "CENTER", 0, 0)
		border:SetSize(s.base, s.base)
		border:SetAlpha(1)
	end
	Whole(b.searchOverlay, b)
	Whole(b.ItemContextOverlay, b)
	Whole(b.Cooldown, b)
	Whole(b.GetHighlightTexture and b:GetHighlightTexture(), b)
	if b.icon then
		b.icon:SetTexCoord(0, 1, 0, 1)
	end
	local normal = b.GetNormalTexture and b:GetNormalTexture()
	if normal then
		normal:SetAlpha(1)
	end
	if b.ItemSlotBackground then
		b.ItemSlotBackground:SetAlpha(1)
	end
end

function Bag:Slots(buttons, n)
	for i = 1, n do
		DressSlot(buttons[i])
	end
end

function Bag:Tint(b, c)
	tints[b] = c or nil
	local s = slots[b]
	if s and s.on then
		Rim(s, tints[b])
	end
end

--------------------------------------------------------------------------------
-- the kinds' plates, the groups' plates, the grooves, the + slots, the ribbons
--------------------------------------------------------------------------------

local heads = setmetatable({}, weak)    -- [kind heading] = its plate and fold mark
local groups = setmetatable({}, weak)   -- [group heading] = its plate and fold mark
local pluses = setmetatable({}, weak)   -- [+ slot] = its frame and brass +
local seams = {}                        -- the seams, as many as a layout lays
local ribbons = {}                      -- [tab key] = { rest, lit }
local tabPoints = {}                    -- [tab] = its own place (back when this look goes)

local function Mark(h, name, x)
	local Tree = Book.Tree
	local t = Tree.Atlas(h, name, "ARTWORK")
	own[t] = true
	t:SetSize(12, 12)
	t:SetPoint("LEFT", h, "LEFT", x, 0)
	return t
end

-- (the user's pick of backpack round 2, 2026-12-05: "Concept's, ivory") the names in the plates' light ink
-- (QuestInk's INK.plate, fixed as the parchment's inks are: Look.Colour holds it over the palette's paint) and in the
-- middle of their plates
local function Inked(p, text, faint)
	if not p.inked then
		p.inked = true
		Look.Colour(text, INK.plate)
		if faint then
			Look.Colour(faint, INK.plateFaint)
		end
	end
end

-- a kind's plate under its heading, `w` wide; its name in the middle, clear of the fold mark and of what Junk's
-- heading shows on its right: its worth, or Sell Junk at a vendor (the worth hidden then)
function Bag:Heading(h, w, folded)
	local p = heads[h]
	if not p then
		p = Three(h, "BACKGROUND", 1, "plate_sub")
		p.mark = Mark(h, "plus", 7)
		heads[h] = p
	end
	Inked(p, h.text, h.worth)
	LayThree(p, h, "LEFT", 0, 0, w)
	p.mark:SetShown(folded and true or false)
	local G = self.G
	local left = folded and G.FOLD_W or 0
	local right = 0
	local worth = h.worth
	if worth then
		if not worth:IsShown() then
			right = G.SELL_W + G.SELL_IN
		elseif (worth:GetText() or "") ~= "" then
			right = (Number(worth:GetStringWidth()) or 0) + G.WORTH_IN + 6
		end
	end
	h.text:ClearAllPoints()
	h.text:SetPoint("CENTER", h, "LEFT", left + (w - left - right) / 2, 0)
end

-- a group's plate in the middle of the window (`w` its width), at least GROUP_MIN of it, its name and the folded
-- count in the plate's middle; the heading as wide as its plate (all of it takes the click). Its width
local GROUP_MIN, GROUP_PAD = 0.42, 90

function Bag:Group(h, folded, w)
	local p = groups[h]
	if not p then
		p = Three(h, "BACKGROUND", 1, "plate_group")
		p.mark = Mark(h, "minus", 10)
		groups[h] = p
	end
	Inked(p, h.text, h.count)
	local tw = Number(h.text:GetStringWidth()) or 0
	local cw = folded and ((Number(h.count:GetStringWidth()) or 0) + 8) or 0
	local gw = math.min(math.max(tw + cw + GROUP_PAD, w * GROUP_MIN), w)
	h:SetWidth(gw)
	LayThree(p, h, "LEFT", 0, 0, gw)
	Book.Tree.SetPiece(p.mark, folded and "plus" or "minus")
	p.mark:Show()
	h.text:ClearAllPoints()
	h.text:SetPoint("CENTER", h, "CENTER", -cw / 2, 0)
	return gw
end

-- a faint seam in the stone (the concept's, between rows and between the kinds of a row): a dark line with a light
-- one beside it, from x, y of the content on, `len` long; `down`: running down
local SEAM_DARK, SEAM_LIGHT = 0.55, 0.1

function Bag:Seam(i, x, y, len, down)
	local content = self.content
	if not content then
		return
	end
	local s = seams[i]
	if not s then
		s = { dark = W.Solid(content, "ARTWORK", "innerPanel", SEAM_DARK),
			light = W.Solid(content, "ARTWORK", "text", SEAM_LIGHT) }
		seams[i] = s
	end
	local d, l = s.dark, s.light
	d:ClearAllPoints()
	l:ClearAllPoints()
	d:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
	if down then
		d:SetSize(1, len)
		l:SetSize(1, len)
		l:SetPoint("TOPLEFT", d, "TOPRIGHT", 0, 0)
	else
		d:SetSize(len, 1)
		l:SetSize(len, 1)
		l:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, 0)
	end
	d:Show()
	l:Show()
end

function Bag:Seams(n)
	for i = n + 1, #seams do
		seams[i].dark:Hide()
		seams[i].light:Hide()
	end
end

local function Plus_Enter(b)
	local p = pluses[b]
	if p and p.on then
		p.lit:Show()
	end
end

local function Plus_Leave(b)
	local p = pluses[b]
	if p then
		p.lit:Hide()
	end
end

function Bag:Plus(b, on)
	local p = pluses[b]
	if not p then
		if not on then
			return
		end
		-- (over the window's own + slot: its frame and mark under them)
		p = { frame = Tex(b, "OVERLAY", 0, "slot"), mark = Tex(b, "OVERLAY", 1, "plus"),
			lit = Tex(b, "OVERLAY", 2, "plus") }
		p.lit:SetBlendMode("ADD")
		p.lit:SetAlpha(HOVER_A)
		Perf.HookScript(b, "OnEnter", Plus_Enter)
		Perf.HookScript(b, "OnLeave", Plus_Leave)
		pluses[b] = p
	end
	p.on = on and true or false
	if on then
		local base = b:GetWidth()
		local k = base / 37
		FrameAt(p.frame, b, base)
		local pp = P.plus
		p.mark:SetSize(pp[5] * k, pp[6] * k)
		p.lit:SetSize(pp[5] * k, pp[6] * k)
		p.mark:SetPoint("CENTER", b, "CENTER", 0, 0)
		p.lit:SetPoint("CENTER", b, "CENTER", 0, 0)
	end
	p.frame:SetShown(p.on)
	p.mark:SetShown(p.on)
	p.lit:SetShown(p.on and b:IsMouseOver() or false)
end

local function Ribbon(f, which)
	local r = RIB[which]
	local t = Tex(f, "BACKGROUND", -8)
	t:SetTexture(RIBBONS)
	-- (turned: its outer end on the left)
	t:SetTexCoord(r[3] / RIB_SIZE, r[1] / RIB_SIZE, r[2] / RIB_SIZE, r[4] / RIB_SIZE)
	t:SetSize((r[3] - r[1]) * RIB_K, (r[4] - r[2]) * RIB_K)
	return t
end

-- the side tabs (Backpack, Reagent Bag): the ribbons down the window's left under them, the open one lit; the tabs
-- themselves (their icon, their clicks and drops) laid on them
function Bag:Tabs(tabs, open)
	local f = self.frame
	if not f then
		return
	end
	local above
	for i, key in ipairs(TAB_KEYS) do
		local tab = tabs[key]
		if tab then
			local r = ribbons[key]
			if not r then
				r = { rest = Ribbon(f, "rest"), lit = Ribbon(f, "lit") }
				ribbons[key] = r
			end
			if not tabPoints[tab] then
				tabPoints[tab] = { tab:GetPoint(1) }
			end
			local k = tab:GetScale()
			k = (k and k > 0) and k or 1
			local th = (tab:GetHeight() or 0) * k
			local rh = (RIB.rest[4] - RIB.rest[2]) * RIB_K
			tab:ClearAllPoints()
			if i == 1 or not above then
				tab:SetPoint("TOPRIGHT", f, "TOPLEFT", 0, -(RIB_TOP + (rh - th) / 2) / k)
			else
				tab:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, -(RIB_STEP - th) / k)
			end
			r.rest:ClearAllPoints()
			r.rest:SetPoint("RIGHT", tab, "RIGHT", RIB_UNDER, 0)
			r.lit:ClearAllPoints()
			r.lit:SetPoint("TOPRIGHT", r.rest, "TOPRIGHT", 0, (RIB.lit[5] - RIB.rest[5]) * RIB_K)
			local shown = tab:IsShown()
			r.rest:SetShown(shown and key ~= open)
			r.lit:SetShown(shown and key == open)
			above = tab
		end
	end
end

--------------------------------------------------------------------------------
-- the window dressed, and laid on its size
--------------------------------------------------------------------------------

local function Place(f, b, fromRight)
	if b then
		b:ClearAllPoints()
		b:SetPoint("CENTER", f, "TOPRIGHT", -fromRight, -LAY.button_y)
	end
end

function Bag:Dress(win, on)
	local f = win.frame
	if not f then
		return
	end
	self.frame, self.content = f, win.content
	if on then
		if not stash then
			stash = CreateFrame("Frame")
			stash:Hide()
		end
		art = art or MakeFrame(f)
		if win.discard and not self.discardPoint then
			self.discardPoint = { win.discard:GetPoint(1) }
		end
	end
	if art then
		for _, t in ipairs(art.all) do
			t:SetShown(on)
		end
		if not on then
			art.divider:Hide()
		end
	end
	DressControl(win.sort, "broom", on, LAY.button)
	DressControl(win.discard, "bin", on, LAY.button)
	DressControl(win.settings, "cog", on, LAY.button)
	DressControl(win.shell and win.shell.close, nil, on, LAY.close[3])
	if not on and win.shell and win.shell.close then
		win.shell:LayClose()   -- (its own size and place: the shell laid it before this, at its own switch)
	end
	DressControl(win.sell, "sell", on, self.G.SELL_W, 17)
	-- the search on the painted field (its magnifier painted): the window's own field and glass set aside
	local box = win.search
	if box then
		if box.melloField then
			box.melloField:SetShown(not on)
		end
		if box.searchIcon then
			box.searchIcon:SetParent(on and stash or box)
		end
	end
	-- the title on the banner and the search's hint in the plates' light inks, or in the palette's again (the shell
	-- paints its title selectedTrim, W.FlatSearch the hint mutedText)
	local title = win.shell and win.shell.title
	local hint = box and box.Instructions
	if on then
		Book.Light(title, "title")
		Book.Light(hint, "faint")
		return
	end
	if title then
		Kit:Paint(title, "selectedTrim", "text")
	end
	if hint then
		W.Paint(hint, "mutedText", "text")
	end
	-- off: everything laid here undone (the window lays its own look again)
	local was = self.discardPoint
	if win.discard and was and was[1] then
		win.discard:ClearAllPoints()
		win.discard:SetPoint(was[1], was[2], was[3], was[4], was[5])
	end
	for b, s in pairs(slots) do
		if s.on then
			UndressSlot(b, s)
		end
	end
	for h, p in pairs(heads) do
		HideThree(p)
		p.mark:Hide()
		if p.inked then
			p.inked = nil
			Look.Colour(h.text, nil)
			if h.worth then
				Look.Colour(h.worth, nil)
			end
		end
	end
	for h, p in pairs(groups) do
		HideThree(p)
		p.mark:Hide()
		if p.inked then
			p.inked = nil
			Look.Colour(h.text, nil)
			Look.Colour(h.count, nil)
		end
	end
	self:Seams(0)
	for _, x in pairs(pluses) do
		x.on = false
		x.frame:Hide()
		x.mark:Hide()
		x.lit:Hide()
	end
	for _, r in pairs(ribbons) do
		r.rest:Hide()
		r.lit:Hide()
	end
	for tab, point in pairs(tabPoints) do
		tab:ClearAllPoints()
		tab:SetPoint(point[1], point[2], point[3], point[4], point[5])
		tabPoints[tab] = nil
	end
end

function Bag:Lay(win, G)
	local f, a = win.frame, art
	if not (f and a) then
		return
	end
	local w, h = G.WIDTH, f:GetHeight() or 0
	-- the bands' middles, the rails, the stone: repeated on the window's size
	local s = STRIP.top
	a.top.m:SetTexCoord(0, (w - P.top_left[5] - P.top_right[5] + LAY.soft) / s[3], s[1] / SH, s[2] / SH)
	s = STRIP.foot
	a.foot.m:SetTexCoord(0, (w - P.foot_left[5] - P.foot_right[5] + LAY.soft) / s[3], s[1] / SH, s[2] / SH)
	local fp = LAY.foot_paper
	a.paper:SetTexCoord(0, math.max(w - fp[1] - fp[2], 1) / DATA.paper, 0, (fp[4] - fp[3]) / DATA.paper)
	local railH = math.max(h - LAY.top_h - LAY.foot_h + LAY.rail_under, 1)
	local r = RAIL.rail_left
	a.railL:SetTexCoord(r[1] / RW, r[2] / RW, 0, railH / r[4])
	r = RAIL.rail_right
	a.railR:SetTexCoord(r[1] / RW, r[2] / RW, 0, railH / r[4])
	local st = LAY.stone
	a.stone:SetTexCoord(0, (w - st[1] - st[3]) / DATA.stone[1], 0, math.max(h - st[2] - st[4], 1) / DATA.stone[2])
	-- the buttons from the right: clean up, Discard while it shows, settings; the field up to the settings
	local discard = win.discard and win.discard:IsShown()
	local xs = LAY.buttons
	Place(f, win.sort, xs[1])
	if discard then
		Place(f, win.discard, xs[2])
	end
	local cog = discard and xs[3] or xs[2]
	Place(f, win.settings, cog)
	local fr = a.field.r
	fr:ClearAllPoints()
	fr:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(cog + LAY.field_end), -LAY.field[2])
	s = STRIP.field
	local mw = w - cog - LAY.field_end - LAY.field[1] - P.field_left[5] - P.field_right[5] + 1 + (SOFT.field or 1)
	a.field.m:SetTexCoord(0, math.max(mw, 1) / s[3], s[1] / SH, s[2] / SH)
	-- the search box on it: its text where the painted magnifier ends
	local box = win.search
	if box then
		local inset = box.GetTextInsets and box:GetTextInsets() or 0
		local y = -(LAY.field[2] + LAY.field_mid_y)
		box:ClearAllPoints()
		box:SetPoint("LEFT", f, "TOPLEFT", LAY.field[1] + LAY.text_at - (tonumber(inset) or 0), y)
		box:SetPoint("RIGHT", f, "TOPRIGHT", -(cog + LAY.field_end + 6), y)
	end
	-- the title on the banner between the emblem and the banner's end; the close on its painted cross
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
	-- the money strip's divider between the foot's left (currencies, the special bags) and the money
	local CU = self.BW and self.BW.Currencies
	local left = (CU and CU.n and CU.n > 0) or (win.specialKey and win.specialKey:IsShown())
	if left and win.money then
		a.divider:ClearAllPoints()
		a.divider:SetPoint("RIGHT", win.money, "LEFT", -6, 0)
	end
	a.divider:SetShown(left and win.money and true or false)
	QualitySides()   -- (the quality glow's free sides for this layout)
end

-- handed to the bag window (MelloUI's own module, loaded before this addon)
local BW = MelloUI.GetModule and MelloUI:GetModule("BagWindow")
if BW and BW.Look and BW.Look.Set then
	Bag.BW = BW
	BW.Look.Set(Bag)
end
