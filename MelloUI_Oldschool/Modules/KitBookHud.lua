--------------------------------------------------------------------------------
-- MelloUI Oldschool - the Book's HUD art (2.1.117; the user, 2026-12-06: "there are few more things i want to have
-- reskined to fit the new Character Book theme, its the Quest Tracker, the Chat, Action Bar Backdrop look, Trade
-- Window"; picked 2026-12-07, docs/plans/hud-trade-oldschool.md)
--
-- The pieces of Media/Hud (Tools/make_book_hud.py; their numbers Media/HudBook.lua, ns.HudBookData) as one system
-- for every part that wears them: the chat's and the quest tracker's frame (Kit:BookFrame), the action bars'
-- backdrop (KitBackdrop.lua's "book" look) and the trade window (TradePanel.lua).
--   Kit.BookHud.On() -> bool                      the art is there
--   BH.Whole(tex, name[, flipU, flipV, turn])     a piece of hud.tga, whole (turned by its coordinates; turn: a
--                                                  quarter, 1 clockwise, -1 the other way)
--   BH.AddSheet(file, w, h, pieces)               a further sheet's pieces, drawn the same ways (the chat's parts)
--   BH.Size(name) -> w, h                         its drawn size in UI units (0: drawn at its use's size)
--   BH.Px(name) -> w, h                           its px in the file
--   BH.Across(tex, name, a, b, period)            a strip of strips.tga from a to b along it, one copy `period` long
--                                                 (any unit: a and b in the same; a past b turns it round)
--   BH.Down(tex, name, a, b, period)              a column of rails.tga the same way down
--   BH.Stone(tex, x0, y0, x1, y1, size)           the stone over x0 .. x1, y0 .. y1 (y down), one copy `size`
--   BH.Paper(tex, x0, y0, x1, y1)                 the paper the same way (one copy DATA.paper units)
--   BH.EndWidth(name, h) -> units                 a three-slice piece's end drawn h units tall
--   BH.NewThree(host, layer, sub) -> g            three regions for a piece cut in three (its ends whole)
--   BH.LayThree(g, name, rel, h[, gx, dy, flip])  laid across rel: h units tall, grown gx a side, dy up (flip:
--                                                  upside down -- a tab's joint turned to the window over it)
--   BH.LayBanner(g, make, rel, h) -> count       the crimson banner at one height: ends whole, whole middles
--   BH.ShowThree(g, on)
--   BH.LayThreeDown(g, name, rel, w)              a piece cut in three down its length, w units wide down rel
--   BH.NewInset(host, layer, sub) -> n            a paper inset (a trade side's panel): n.box placed by the caller
--   BH.LayInset(n, w, h)                          laid at its box's size: the paper tiled, the inset's outline round it
--   BH.NewNine(host, layer, sub) -> n             a trade nine (frame, glow): n.box placed by the caller,
--   BH.LayNine(n, which, s)                       cut at s units a px of its file; BH.NineScale(which, units) the s
--                                                 that draws its corner `units` big
--   Kit:BookFrame(host[, layer, base, area]) -> frame   the chat's and the tracker's frame (made empty: nothing
--                                   laid); `area` the parchment's (Kit:ParchmentOn): the Book's paper inside while on
--     frame:Lay(rect, sides, out[, k])   round `rect` (a region of host's): its outer edge `out` units past rect's
--                                   edges (a number, or per side: { left, top, right, bottom }), each side's stone
--                                   `sides.left` ... units deep (0: slim, one rail: the inner line under the outer
--                                   rail, its shadow on the paper), at weight k (1: the chat's). Returns the paper's
--                                   insets from rect's edges (l, t, r, b)
--     frame:Hide(), frame:SetAlpha(a), frame:Insets(sides, out[, k]) -> l, t, r, b
--   Kit:BookTracker(holder) -> t   the Quest Tracker's panel in it: t:Lay(head[, from, to]), t:Hide() (below)
--   Kit:BookCoin(b, on)            a round button of MelloUI's on the pick's coin, in its kit rim's place (below)
-- Nothing at load but the tables: every texture is made by the part that first lays it.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
if not Kit then
	return
end
local DATA = ns.HudBookData
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Hud\\"
local BH = { data = DATA, media = MEDIA }
Kit.BookHud = BH

function BH.On()
	return DATA ~= nil
end
if not DATA then
	return
end

local P, STRIP, RAIL = DATA.pieces, DATA.strips, DATA.rails
local AW, AH = DATA.atlas[1], DATA.atlas[2]
local SW, SH = DATA.strips_size[1], DATA.strips_size[2]
local RW, RH = DATA.rails_size[1], DATA.rails_size[2]
local ATLAS, STRIPS, RAILS, STONE = MEDIA .. "hud", MEDIA .. "strips", MEDIA .. "rails", MEDIA .. "stone"
local PAPER = MEDIA .. "paper"
local Number = MelloUI.Safe.Number
BH.SW, BH.RH = SW, RH

-- (2.1.117) a further sheet of pieces, drawn by the same ways (BH.Whole, BH.Size, BH.Px, BH.Icon, BH.Button): the
-- chat's and the whisper window's parts (Media/Chat/parts.tga, KitBookChat.lua). A name hud.tga has is hud.tga's.
local MORE = {}
function BH.AddSheet(file, w, h, pieces)
	for name, p in pairs(pieces) do
		MORE[name] = { p = p, file = file, w = w, h = h }
	end
end

-- a piece's numbers by its name (nil: no sheet has it)
function BH.Piece(name)
	local p = P[name]
	if p then
		return p, ATLAS, AW, AH
	end
	local m = MORE[name]
	if m then
		return m.p, m.file, m.w, m.h
	end
	return nil
end

function BH.Whole(tex, name, fu, fv, turn)
	local p, file, aw, ah = BH.Piece(name)
	tex:SetTexture(file)
	local u0, u1, v0, v1 = p[1] / aw, p[3] / aw, p[2] / ah, p[4] / ah
	if fu then
		u0, u1 = u1, u0
	end
	if fv then
		v0, v1 = v1, v0
	end
	-- (a square piece turned a quarter: 1 clockwise -- its top to the right --, -1 the other way)
	if turn == 1 then
		tex:SetTexCoord(u0, v1, u1, v1, u0, v0, u1, v0)
	elseif turn == -1 then
		tex:SetTexCoord(u1, v0, u0, v0, u1, v1, u0, v1)
	else
		tex:SetTexCoord(u0, u1, v0, v1)
	end
end

function BH.Size(name)
	local p = BH.Piece(name)
	return p[5], p[6]
end

function BH.Px(name)
	local p = BH.Piece(name)
	return p[3] - p[1], p[4] - p[2]
end

function BH.Across(tex, name, a, b, period)
	local s = STRIP[name]
	tex:SetTexture(STRIPS, "REPEAT", "CLAMP")
	tex:SetTexCoord(a / period, b / period, s[1] / SH, s[2] / SH)
end

function BH.Down(tex, name, a, b, period)
	local r = RAIL[name]
	tex:SetTexture(RAILS, "CLAMP", "REPEAT")
	tex:SetTexCoord(r[1] / RW, r[2] / RW, a / period, b / period)
end

-- a strip's own px depth (its rows, or its columns)
function BH.Depth(name)
	local s = STRIP[name] or RAIL[name]
	return s[2] - s[1]
end

function BH.Stone(tex, x0, y0, x1, y1, size)
	tex:SetTexture(STONE, "REPEAT", "REPEAT")
	tex:SetTexCoord(x0 / size, x1 / size, y0 / size, y1 / size)
end

-- (the user in the game, 2026-12-07: "The quest tracker have this darkening on the edges of the parchment") the paper
-- inside the chat's and the tracker's frame: one even surface, as the pick's
function BH.Paper(tex, x0, y0, x1, y1)
	local size = DATA.paper
	tex:SetTexture(PAPER, "REPEAT", "REPEAT")
	tex:SetTexCoord(x0 / size, x1 / size, y0 / size, y1 / size)
end

function BH.EndWidth(name, h)
	local p = BH.Piece(name)
	return p[7] * h / (p[4] - p[2])
end

function BH.NewThree(host, layer, sub)
	return { host:CreateTexture(nil, layer, nil, sub), host:CreateTexture(nil, layer, nil, sub),
		host:CreateTexture(nil, layer, nil, sub) }
end

function BH.LayThree(g, name, rel, h, gx, dy, flip)
	local p, file, aw, ah = BH.Piece(name)
	local ph = p[4] - p[2]
	local k = h / ph
	local a, b = p[7], p[8]
	gx, dy = gx or 0, dy or 0
	local l, m, r = g[1], g[2], g[3]
	local u0, u1, v0, v1 = p[1] / aw, p[3] / aw, p[2] / ah, p[4] / ah
	if flip then
		v0, v1 = v1, v0
	end
	local ua, ub = (p[1] + a) / aw, (p[3] - b) / aw
	l:SetTexture(file)
	m:SetTexture(file)
	r:SetTexture(file)
	l:SetTexCoord(u0, ua, v0, v1)
	m:SetTexCoord(ua, ub, v0, v1)
	r:SetTexCoord(ub, u1, v0, v1)
	l:SetSize(a * k, h)
	r:SetSize(b * k, h)
	l:ClearAllPoints()
	l:SetPoint("LEFT", rel, "LEFT", -gx, dy)
	r:ClearAllPoints()
	r:SetPoint("RIGHT", rel, "RIGHT", gx, dy)
	m:ClearAllPoints()
	m:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
	m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
end

-- (2.1.117) a three-part piece on a rel narrower than its two ends together (a list row's light on a short row):
-- after BH.LayThree, with the width w the caller knows (and LayThree's gx, flip), each end is cut on its inner side
-- so the two meet, at the piece's own density (never squeezed; the painted outer ends kept) and the middle none;
-- on a rel as wide as its ends or wider it leaves LayThree's lay. Lay both again when w changes.
function BH.FitThree(g, name, rel, h, w, gx, flip)
	local p, _, aw, ah = BH.Piece(name)
	local k = h / (p[4] - p[2])
	local a, b = p[7], p[8]
	local span = w + 2 * (gx or 0)
	if span <= 0 or span >= (a + b) * k then
		return false
	end
	local la = span * a / (a + b)
	local rb = span - la
	local v0, v1 = p[2] / ah, p[4] / ah
	if flip then
		v0, v1 = v1, v0
	end
	g[1]:SetTexCoord(p[1] / aw, (p[1] + la / k) / aw, v0, v1)
	g[3]:SetTexCoord((p[3] - rb / k) / aw, p[3] / aw, v0, v1)
	g[1]:SetWidth(la)
	g[3]:SetWidth(rb)
	return true
end

function BH.ShowThree(g, on)
	for i = 1, 3 do
		g[i]:SetShown(on)
	end
end

-- (2.1.117, the Design Standard's 4.8: a crimson banner that resizes keeps its height) the banner on rel, h units
-- high at every width: its two ends whole, between them an odd count of whole copies of its middle, every second one
-- turned over (so each meets the next, and the last one the end), stretched by the least that fills the width --
-- its folds are never drawn far out. g: the caller's list of textures, filled from make() as the count needs them.
function BH.LayBanner(g, make, rel, h)
	local p = P.banner
	local k = h / (p[4] - p[2])
	local a, b = p[7], p[8]
	local own = (p[3] - p[1] - a - b) * k
	local mid = math.max(rel:GetWidth() - (a + b) * k, 0)
	local n = 1
	if mid > own then
		-- (a copy drawn out a little reads better than one more turned-over copy: pressing counts for more)
		local f, best = mid / own, nil
		for c = 1, math.ceil(f) + 2, 2 do
			local cost = f >= c and f / c or 1.15 * c / f
			if f / c > 1.75 or f / c < 0.5 then
				cost = cost + 10   -- (the standard's limits: a copy drawn out 1.75 at the most, pressed to 0.50)
			end
			if not best or cost < best then
				best, n = cost, c
			end
		end
	end
	local v0, v1 = p[2] / AH, p[4] / AH
	local uA, uB = (p[1] + a) / AW, (p[3] - b) / AW
	local function Part(i)
		local t = g[i]
		if not t then
			t = make()
			g[i] = t
		end
		t:SetTexture(ATLAS)
		t:ClearAllPoints()
		t:Show()
		return t
	end
	local l, r = Part(1), Part(2)
	l:SetTexCoord(p[1] / AW, uA, v0, v1)
	l:SetSize(a * k, h)
	l:SetPoint("LEFT", rel, "LEFT")
	r:SetTexCoord(uB, p[3] / AW, v0, v1)
	r:SetSize(b * k, h)
	r:SetPoint("RIGHT", rel, "RIGHT")
	local last = l
	for i = 1, n do
		local t = Part(2 + i)
		if i % 2 == 1 then
			t:SetTexCoord(uA, uB, v0, v1)
		else
			t:SetTexCoord(uB, uA, v0, v1)
		end
		t:SetPoint("TOPLEFT", last, "TOPRIGHT")
		if i == n then
			t:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
		else
			t:SetSize(mid / n, h)
		end
		last = t
	end
	for i = n + 3, #g do
		g[i]:Hide()
	end
	return n
end

-- (2.1.117) a piece cut in three down its length (the trade window's divider, the window shell's scroll track and
-- thumb: its ends whole), laid down rel, w units wide (a piece of any sheet: BH.AddSheet's too)
function BH.LayThreeDown(g, name, rel, w)
	local p, file, aw, ah = BH.Piece(name)
	local pw = p[3] - p[1]
	local k = w / pw
	local a, b = p[7], p[8]
	local t, m, bt = g[1], g[2], g[3]
	local u0, u1, v0, v1 = p[1] / aw, p[3] / aw, p[2] / ah, p[4] / ah
	local va, vb = (p[2] + a) / ah, (p[4] - b) / ah
	for i = 1, 3 do
		g[i]:SetTexture(file)
	end
	t:SetTexCoord(u0, u1, v0, va)
	m:SetTexCoord(u0, u1, va, vb)
	bt:SetTexCoord(u0, u1, vb, v1)
	t:SetSize(w, a * k)
	bt:SetSize(w, b * k)
	t:ClearAllPoints()
	t:SetPoint("TOP", rel, "TOP")
	bt:ClearAllPoints()
	bt:SetPoint("BOTTOM", rel, "BOTTOM")
	m:ClearAllPoints()
	m:SetPoint("TOPLEFT", t, "BOTTOMLEFT")
	m:SetPoint("BOTTOMRIGHT", bt, "TOPRIGHT")
end

-- (2.1.117) the trade window's nine-slice pieces (DATA.trade: "frame", "glow"; each from its file's top left,
-- its corners `margin` px): BH.NewNine(host, layer, sub) -> n; BH.LayNine(n, which, s) cuts it by the client at `s`
-- units a px of its file (KitSets' Cut9: the texture laid on an empty box, so its own scale stays out of its anchors);
-- n.box is what the caller places
local NINE_FILE = { frame = MEDIA .. "trade", glow = MEDIA .. "glow" }
local STRETCHED = (Enum and Enum.UITextureSliceMode and Enum.UITextureSliceMode.Stretched) or 0

function BH.NewNine(host, layer, sub)
	local n = { box = host:CreateTexture(nil, "BACKGROUND", nil, -8) }   -- (no file: draws nothing, holds the place)
	n.t = host:CreateTexture(nil, layer, nil, sub)
	n.t:SetAllPoints(n.box)
	if Kit.RegisterTexture then
		Kit:RegisterTexture(n.t)   -- (Dark Mode's shade)
	end
	return n
end

function BH.LayNine(n, which, s)
	local d = DATA.trade[which]
	local t = n.t
	t:SetTexture(NINE_FILE[which])
	t:SetTexCoord(0, d.u, 0, d.v)
	if t.SetTextureSliceMargins and t.SetTextureSliceMode and t.SetScale then
		t:SetTextureSliceMargins(d.margin, d.margin, d.margin, d.margin)
		t:SetTextureSliceMode(STRETCHED)
		t:SetScale(s)
	end
end

-- the scale that draws a nine's corner `units` big
function BH.NineScale(which, units)
	return units / DATA.trade[which].margin
end

--------------------------------------------------------------------------------
-- A paper inset (a trade side's panel; the Design Standard's art request 3, ChatGPT's ruling: "Fixed corners,
-- repeatable edges, tiled centre", "Do not stretch the parchment centre. Only the dedicated perimeter pieces may
-- accommodate the panel's changing dimensions"): the paper tiled at its one density (the tooltip's parchment), and
-- round it the inset's painted outline -- a corner whole in each corner, each edge whole repeats between them,
-- fitted to the run. The paper starts DATA.inset.paper units in: under the outline on every side and round the
-- clipped corners. n.box is placed by the caller; laid at its size (w by h units).
--------------------------------------------------------------------------------
do
	local INSET = DATA.inset
	local PARTS = { "tl", "tr", "bl", "br", "top", "bottom", "left", "right" }

	function BH.NewInset(host, layer, sub)
		local n = { box = host:CreateTexture(nil, "BACKGROUND", nil, -8) }   -- (no file: draws nothing, holds the place)
		n.paper = host:CreateTexture(nil, layer, nil, sub)                    -- (not Dark Mode's to shade, as no paper is)
		for _, part in ipairs(PARTS) do
			local t = host:CreateTexture(nil, layer, nil, sub + 1)
			if Kit.RegisterTexture then
				Kit:RegisterTexture(t)   -- (Dark Mode's shade)
			end
			n[part] = t
		end
		return n
	end

	-- whole repeats along a run: the art's length that is laid over it
	local function Repeats(run, one)
		return math.max(1, math.floor(run / one + 0.5)) * one
	end

	function BH.LayInset(n, w, h)
		local box, i = n.box, INSET.paper
		local c = BH.Size("inset_tl")
		local d = STRIP.inset_top[3]
		n.paper:ClearAllPoints()
		n.paper:SetPoint("TOPLEFT", box, "TOPLEFT", i, -i)
		n.paper:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -i, i)
		BH.Paper(n.paper, 0, 0, w - 2 * i, h - 2 * i)
		for _, part in ipairs(PARTS) do
			n[part]:ClearAllPoints()
		end
		BH.Whole(n.tl, "inset_tl")
		n.tl:SetPoint("TOPLEFT", box, "TOPLEFT")
		n.tl:SetSize(c, c)
		BH.Whole(n.tr, "inset_tr")
		n.tr:SetPoint("TOPRIGHT", box, "TOPRIGHT")
		n.tr:SetSize(c, c)
		BH.Whole(n.bl, "inset_bl")
		n.bl:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT")
		n.bl:SetSize(c, c)
		BH.Whole(n.br, "inset_br")
		n.br:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT")
		n.br:SetSize(c, c)
		local across, down = Repeats(w - 2 * c, INSET.across), Repeats(h - 2 * c, INSET.down)
		n.top:SetPoint("TOPLEFT", box, "TOPLEFT", c, 0)
		n.top:SetPoint("TOPRIGHT", box, "TOPRIGHT", -c, 0)
		n.top:SetHeight(d)
		BH.Across(n.top, "inset_top", 0, across, INSET.strip)
		n.bottom:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", c, 0)
		n.bottom:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -c, 0)
		n.bottom:SetHeight(d)
		BH.Across(n.bottom, "inset_bottom", 0, across, INSET.strip)
		n.left:SetPoint("TOPLEFT", box, "TOPLEFT", 0, -c)
		n.left:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, c)
		n.left:SetWidth(d)
		BH.Down(n.left, "inset_left", 0, down, INSET.rail)
		n.right:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, -c)
		n.right:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, c)
		n.right:SetWidth(d)
		BH.Down(n.right, "inset_right", 0, down, INSET.rail)
	end
end

--------------------------------------------------------------------------------
-- The chat's and the tracker's frame (the picks' frame A: worn dark stone in blackened iron, a brass cap on each
-- outer corner, the inner line round the paper): every side the outer rail at the edge, its stone `sides[side]`
-- deep (0: none, the slim side), the inner line on the paper's edge and its shadow on the paper. The stone under
-- every band, the inner line's corners turned round the paper's corners, the caps over the outer ones. The parts in
-- UI units of the pieces' px (DATA.frame.U); the stone from the frame's top left, one copy DATA.stone units.
--------------------------------------------------------------------------------
local FR = DATA.frame
local U = FR.U
local O = BH.Depth("fr_outer_top") * U            -- the outer rail
local L = FR.line * U                              -- the inner line
local D = BH.Depth("fr_inner_top") * U             -- the inner strip with its shadow (its shadow D - L on the paper)
local SIDES = { "left", "right", "top", "bottom" }
local CORNERS = { "tl", "tr", "bl", "br" }
BH.FRAME = { O = O, L = L, D = D }

local FrameMixin = {}
local FrameMeta = { __index = FrameMixin }
local papered = setmetatable({}, { __mode = "k" })   -- [a frame with an area] = true

-- (the parchment's switch, Kit:SetParchment on the bus: each laid frame of its area shows or hides its paper; heard
-- from the first frame with an area on)
local function OnParchment(area)
	for f in pairs(papered) do
		if f.area == area and f.laid then
			f.paper:SetShown(Kit:ParchmentOn(area) and true or false)
		end
	end
end

function Kit:BookFrame(host, layer, base, area)
	layer, base = layer or "BORDER", base or 0
	local f = setmetatable({ host = host, all = {}, area = area }, FrameMeta)
	-- the paper under the frame's parts (and over the area's own parchment sheet, which lies under the host's BORDER):
	-- not Dark Mode's to shade, as no paper is
	f.paper = host:CreateTexture(nil, layer, nil, base - 1)
	f.paper:Hide()
	if area then
		if not next(papered) then
			MelloUI:On("parchment", OnParchment, "the Book frames' paper")
		end
		papered[f] = true
	end
	local function T(sub)
		local t = host:CreateTexture(nil, layer, nil, base + sub)
		t:Hide()
		f.all[#f.all + 1] = t
		if Kit.RegisterTexture then
			Kit:RegisterTexture(t)   -- (Dark Mode's shade)
		end
		return t
	end
	f.stone, f.outer, f.inner, f.corner, f.cap = {}, {}, {}, {}, {}
	for _, side in ipairs(SIDES) do
		f.stone[side] = T(0)
	end
	for _, side in ipairs(SIDES) do
		f.inner[side] = T(1)
	end
	for _, c in ipairs(CORNERS) do
		f.corner[c] = T(2)
	end
	for _, side in ipairs(SIDES) do
		f.outer[side] = T(3)
	end
	for _, c in ipairs(CORNERS) do
		f.cap[c] = T(4)
		BH.Whole(f.cap[c], "cap_" .. c)
	end
	return f
end

-- (2.1.117) `out`: a number (every side) or { left =, top =, right =, bottom = }; `k`: the frame's weight (1: the
-- chat's; the Quest Tracker's lighter, as its sketch drew it) -- its rail, line, caps and their repeats times k
local function Outs(out)
	if type(out) == "table" then
		return out.left or 0, out.top or 0, out.right or 0, out.bottom or 0
	end
	out = tonumber(out) or 0
	return out, out, out, out
end

-- each side's depth from the outer edge to the paper's edge: a band's outer rail, its stone and the inner line; a slim
-- side's one rail (the pick's frame: the inner line under the outer rail, only its shadow on the paper past it)
local function Edge(sides, side, k)
	local depth = math.max(0, tonumber(sides[side]) or 0)
	if depth <= 0 then
		return O * k
	end
	return (O + L) * k + depth
end

-- the paper's insets from rect's edges (left, top, right, bottom)
function FrameMixin:Insets(sides, out, k)
	k = k or 1
	local oL, oT, oR, oB = Outs(out)
	return Edge(sides, "left", k) - oL, Edge(sides, "top", k) - oT, Edge(sides, "right", k) - oR,
		Edge(sides, "bottom", k) - oB
end

function FrameMixin:Lay(rect, sides, out, k)
	k = k or 1
	local oL, oT, oR, oB = Outs(out)
	local ok, w, h = pcall(rect.GetSize, rect)
	w, h = ok and tonumber(w) or 0, ok and tonumber(h) or 0
	if w <= 0 or h <= 0 then
		self:Hide()
		return nil
	end
	local Ok, Lk, Dk = O * k, L * k, D * k
	local Sk = Dk - Lk
	local W, H = w + oL + oR, h + oT + oB
	local eL, eT, eR, eB = Edge(sides, "left", k), Edge(sides, "top", k), Edge(sides, "right", k), Edge(sides, "bottom", k)
	-- (x0, y0 - x1, y1 in the frame's box: from its outer top left, y down)
	local function Put(t, x0, y0, x1, y1)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", rect, "TOPLEFT", x0 - oL, -(y0 - oT))
		t:SetSize(math.max(x1 - x0, 0.01), math.max(y1 - y0, 0.01))
		t:Show()
	end
	local S, st = DATA.stone, self.stone
	local bands = {
		left = { 0, 0, eL, H }, right = { W - eR, 0, W, H }, top = { eL, 0, W - eR, eT }, bottom = { eL, H - eB, W - eR, H },
	}
	for side, b in pairs(bands) do
		BH.Stone(st[side], b[1], b[2], b[3], b[4], S)
		Put(st[side], b[1], b[2], b[3], b[4])
	end
	-- the outer rail along each whole side (the caps over their crossings)
	local o, period = self.outer, SW * U * k
	BH.Across(o.top, "fr_outer_top", 0, W, period)
	Put(o.top, 0, 0, W, Ok)
	BH.Across(o.bottom, "fr_outer_bottom", 0, W, period)
	Put(o.bottom, 0, H - Ok, W, H)
	period = RH * U * k
	BH.Down(o.left, "fr_outer_left", 0, H, period)
	Put(o.left, 0, 0, Ok, H)
	BH.Down(o.right, "fr_outer_right", 0, H, period)
	Put(o.right, W - Ok, 0, W, H)
	-- the inner line between its corners (each the strip's depth square from the paper's corner, out by the line)
	local i, c = self.inner, self.corner
	local x0, x1 = eL + Sk, W - eR - Sk
	local y0, y1 = eT + Sk, H - eB - Sk
	period = SW * U * k
	BH.Across(i.top, "fr_inner_top", x0, x1, period)
	Put(i.top, x0, eT - Lk, x1, eT - Lk + Dk)
	BH.Across(i.bottom, "fr_inner_bottom", x0, x1, period)
	Put(i.bottom, x0, H - eB + Lk - Dk, x1, H - eB + Lk)
	period = RH * U * k
	BH.Down(i.left, "fr_inner_left", y0, y1, period)
	Put(i.left, eL - Lk, y0, eL - Lk + Dk, y1)
	BH.Down(i.right, "fr_inner_right", y0, y1, period)
	Put(i.right, W - eR + Lk - Dk, y0, W - eR + Lk, y1)
	BH.Whole(c.tl, "in_corner")
	Put(c.tl, eL - Lk, eT - Lk, eL - Lk + Dk, eT - Lk + Dk)
	BH.Whole(c.tr, "in_corner", true)
	Put(c.tr, W - eR + Lk - Dk, eT - Lk, W - eR + Lk, eT - Lk + Dk)
	BH.Whole(c.bl, "in_corner", false, true)
	Put(c.bl, eL - Lk, H - eB + Lk - Dk, eL - Lk + Dk, H - eB + Lk)
	BH.Whole(c.br, "in_corner", true, true)
	Put(c.br, W - eR + Lk - Dk, H - eB + Lk - Dk, W - eR + Lk, H - eB + Lk)
	-- the paper between the bands (the inner line's shadow over its edges), while the area's parchment is on
	local paper = self.paper
	if self.area and Kit:ParchmentOn(self.area) then
		BH.Paper(paper, eL, eT, W - eR, H - eB)
		Put(paper, eL, eT, W - eR, H - eB)
	else
		paper:Hide()
	end
	-- the caps, whole, on the outer corners: each standing out past the frame's corner as its painting has it
	-- (FR.cap_out, px across and down; the user, 2026-12-07: "i want those concepts to be like that in the game")
	local cap = self.cap
	local co = FR.cap_out or {}
	local function Out(corner)
		local past = co[corner]
		return (past and past[1] or 0) * U * k, (past and past[2] or 0) * U * k
	end
	local cw, ch = BH.Size("cap_tl")
	local dx, dy = Out("tl")
	Put(cap.tl, -dx, -dy, cw * k - dx, ch * k - dy)
	cw, ch = BH.Size("cap_tr")
	dx, dy = Out("tr")
	Put(cap.tr, W - cw * k + dx, -dy, W + dx, ch * k - dy)
	cw, ch = BH.Size("cap_bl")
	dx, dy = Out("bl")
	Put(cap.bl, -dx, H - ch * k + dy, cw * k - dx, H + dy)
	cw, ch = BH.Size("cap_br")
	dx, dy = Out("br")
	Put(cap.br, W - cw * k + dx, H - ch * k + dy, W + dx, H + dy)
	self.laid = true
	return eL - oL, eT - oT, eR - oR, eB - oB
end

function FrameMixin:Hide()
	for _, t in ipairs(self.all) do
		t:Hide()
	end
	self.paper:Hide()
	self.laid = false
end

function FrameMixin:SetAlpha(a)
	for _, t in ipairs(self.all) do
		t:SetAlpha(a)
	end
end

--------------------------------------------------------------------------------
-- (the user in the game, 2026-12-07: "And the buttons on the chat need a new look") The pick's coin: the Book's dark
-- stone in its brass ring (hud.tga's round_plain_rest / _lit / _pressed, cut from the pick HUD A), standing in for a
-- round button's kit rim as a Round Border ring does (KitBordersPainted.lua, Kit:RoundLibraryRing): on the rim's
-- rect, under the button's glyph and letter (BACKGROUND 3: over its dark disc), shown and hidden with the rim, its
-- states the rim's (Kit.lua's Slot_Update hands them to rim.libraryBorder), the rim at alpha 0. Off: the rim as
-- itself again, or the ring Round Border picks. A ring of Round Border's laid while the coin is on gives way to it.
--   Kit:BookCoin(b, on[, whole, across]) -> bool   a W.RoundIcon / W.GlyphButton with its kit rim (b.kitRim; false:
--                                  none yet). `whole`: a button painted WHOLE stands for it (BH.Icon's name, "b_chat_
--                                  row_s": ring, face and glyph one picture, its light itself added over it; the
--                                  button's own glyph, disc and letter stand down: b:SetWhole), its ring `across`
--                                  units wide (the rim's width without it); a name no sheet has: the coin.
--                                  A fifth argument true: the picture is a hollow ring (a portrait's), drawn OVER
--                                  the button's own picture, which stays
--------------------------------------------------------------------------------
do
	local Perf = MelloUI.Perf:Scope("KitBookHud")
	local coins = setmetatable({}, { __mode = "k" })   -- [rim] = its coin
	local Coin = {}
	Coin.__index = Coin

	function Coin:SetShown(on)
		self.shown = on and true or false
		self.tex:SetShown(self.shown)
		if self.light and not (self.shown and self.lit) then
			self.light:Hide()
		end
	end

	function Coin:SetLit(hover, pressed, disabled)
		if self.whole then
			-- (a whole painted button: its light is the picture once more, added over itself -- BH.Button's)
			self.lit = (hover and not pressed and not disabled) and true or false
			self.light:SetShown(self.shown and self.lit)
			self.light:SetDesaturated(disabled and true or false)
		else
			local state = pressed and "pressed" or hover and "lit" or "rest"
			if state ~= self.state then
				self.state = state
				BH.Whole(self.tex, "round_plain_" .. state)
			end
		end
		self.tex:SetDesaturated(disabled and true or false)
	end

	local Follow = Perf.Shared("Show / Hide on a round rim the Book's coin stands in for", function(rim)
		local c = coins[rim]
		if c and rim.libraryBorder == c then
			c:SetShown(rim:IsShown())
		end
	end)

	-- (a round piece's square holds its ring and FR.ring_out of the ring more a side -- the lit one's light: laid
	-- that far out past the rim, so the ring stands on the rim's own rect)
	local function Place(rim, c)
		local w = Number(rim:GetWidth()) or 0
		local m = w * (DATA.frame.ring_out or 0)
		if c.whole then
			-- (a whole button's square: its ring c.across units across -- the rim's width without one -- and
			-- DATA.frame.button_out of the ring more a side, on the rim's middle)
			local side = (c.across or w) * (1 + 2 * (DATA.frame.button_out or 0))
			m = (side - w) / 2
			if c.wears ~= c.whole or side ~= c.side then
				c.wears, c.side, c.state = c.whole, side, nil
				BH.Icon(c.tex, c.whole, side)
				BH.Icon(c.light, c.whole, side)
				c.light:SetAlpha(0.5)   -- (BH.Icon leaves a texture whole)
			end
		elseif c.wears then
			c.wears, c.state = nil, nil
		end
		if c.whole and c.across then
			-- (a size of its own, on the rim's middle: a rim laid by its anchors answers no width while its window
			-- has no place yet -- the whisper window's buttons before its first open came out far too big)
			if c.sized ~= c.side then
				c.sized, c.out = c.side, nil
				c.tex:ClearAllPoints()
				c.tex:SetPoint("CENTER", rim, "CENTER", 0, 0)
				c.tex:SetSize(c.side, c.side)
			end
		elseif m ~= c.out or c.sized then
			c.out, c.sized = m, nil
			c.tex:ClearAllPoints()
			c.tex:SetPoint("TOPLEFT", rim, "TOPLEFT", -m, m)
			c.tex:SetPoint("BOTTOMRIGHT", rim, "BOTTOMRIGHT", m, -m)
		end
	end

	local function Take(rim, c)
		Place(rim, c)
		local was = rim.libraryBorder
		if was and was ~= c and was.SetShown then
			was:SetShown(false)
		end
		rim.libraryBorder = c
		rim:SetAlpha(0)
		c:SetShown(rim:IsShown())
		c:SetLit(rim.hover, rim.pressed, rim.lastDisabled)
	end

	local heard = false
	function Kit:BookCoin(b, on, whole, across, over)
		local rim = type(b) == "table" and b.kitRim
		if not rim then
			return false
		end
		local c = coins[rim]
		if on then
			if not c then
				c = setmetatable({ rim = rim, tex = b:CreateTexture(nil, "BACKGROUND", nil, 3) }, Coin)
				c.tex:SetAllPoints(rim)
				c.tex:Hide()
				c.light = b:CreateTexture(nil, "BACKGROUND", nil, 4)
				c.light:SetAllPoints(c.tex)
				c.light:SetBlendMode("ADD")
				c.light:Hide()
				coins[rim] = c
				Perf.hooksecurefunc(rim, "Show", Follow)
				Perf.hooksecurefunc(rim, "Hide", Follow)
				Perf.hooksecurefunc(rim, "SetShown", Follow)
				if Kit.RegisterTexture then
					Kit:RegisterTexture(c.tex)   -- (Dark Mode's shade)
				end
				-- (Round Border switched while the coin is on: its rings laid -- the bus's 'border' after them -- then
				-- put away again for the coins)
				if not heard and Kit.OnBorderChanged then
					heard = true
					Kit:OnBorderChanged("round", function()
						for r, own in pairs(coins) do
							if own.on and r.libraryBorder ~= own then
								Take(r, own)
							end
						end
					end)
				end
			end
			c.on = true
			-- (a whole painted button of that name, if a sheet has it: the button's own glyph, disc and letter stand down)
			whole = (whole and BH.Piece("icon_" .. whole)) and whole or nil
			local changed = c.whole ~= whole or c.across ~= across
			c.whole, c.across = whole, across
			-- (`over`: a hollow ring -- a portrait's -- drawn over the button's own picture, which stays)
			local layer = (whole and over) and "OVERLAY" or "BACKGROUND"
			if c.layer ~= layer then
				c.layer = layer
				c.tex:SetDrawLayer(layer, layer == "OVERLAY" and 2 or 3)
				c.light:SetDrawLayer(layer, layer == "OVERLAY" and 3 or 4)
			end
			if b.SetWhole then
				b:SetWhole(whole ~= nil and not over)
			end
			if rim.libraryBorder ~= c or changed then
				Take(rim, c)
			end
		elseif c and c.on then
			c.on = false
			c:SetShown(false)
			if b.SetWhole then
				b:SetWhole(false)
			end
			if rim.libraryBorder == c then
				rim.libraryBorder = nil
				rim:SetAlpha(1)
				if Kit.RoundLibraryRing and Kit.BorderValue then
					Kit:RoundLibraryRing(rim, Kit:BorderValue("round"))   -- (the ring Round Border picks, if any)
				end
			end
		end
		return true
	end
end

--------------------------------------------------------------------------------
-- (the user, 2026-12-07 late evening: "And i want those concepts to be like that in the game") A round piece of the
-- Quest Tracker's as ChatGPT drew it for the build (the master tracker_pieces_take1, cut by Tools/make_book_hud.py):
-- the round button and a quest's medallion, the Book's dark stone in a brass ring, at rest, lit and pressed. The
-- tracker's other pieces of that sheet are plain three-slices of the atlas: "head" (the heading plate), "section" (a
-- section's plate), "quest_rule" (the rule between two quests: BH.LayThree) and "quest_bar" (the short rule beside a
-- medallion: BH.LayThreeDown). Each is laid by the tracker that wears the Book's frame (Modules/QuestTracker.lua),
-- made at its first need.
--   BH.Round(host, kind[, layer, sub]) -> r   one texture on `host`: "round_small" (the coin at a small button's
--                                  size), "round_plain" (the coin), "medal" (a quest's medallion)
--     r:Lay(rel, size)             its ring `size` units across, on `rel`'s middle (the piece's square holds
--                                  DATA.frame.ring_out of the ring more a side: the lit one's light)
--     r:State(hover, pressed)      at rest, lit, pressed
--     r:SetShown(on), r.tex
--------------------------------------------------------------------------------
do
	local Round = {}
	Round.__index = Round

	function Round:Lay(rel, size)
		local side = size * (1 + 2 * (DATA.frame.ring_out or 0))
		if rel ~= self.rel or side ~= self.side then
			self.rel, self.side = rel, side
			self.tex:ClearAllPoints()
			self.tex:SetPoint("CENTER", rel, "CENTER", 0, 0)
			self.tex:SetSize(side, side)
		end
	end

	function Round:State(hover, pressed)
		local state = pressed and "pressed" or hover and "lit" or "rest"
		if state ~= self.state then
			self.state = state
			BH.Whole(self.tex, self.kind .. "_" .. state)
		end
	end

	function Round:SetShown(on)
		self.tex:SetShown(on and true or false)
	end

	function BH.Round(host, kind, layer, sub)
		local r = setmetatable({ kind = kind, tex = host:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0) },
			Round)
		r:State(false, false)
		if Kit.RegisterTexture then
			Kit:RegisterTexture(r.tex)   -- (Dark Mode's shade)
		end
		return r
	end
end
-- (2.1.117) what of a round piece's square its ring takes (the square holds DATA.frame.ring_out of the ring more a
-- side): BH.Part's share for "round_plain", "round_fold" ... (the window shell's coin, KitBookWindow's K.coin)
BH.ROUND_SHARE = 1 / (1 + 2 * (DATA.frame.ring_out or 0))

--------------------------------------------------------------------------------
-- (2.1.117) A round or square piece of a further sheet (BH.AddSheet) in its states, laid by the part of it that is
-- measured: the loot windows' and the window shell's close button, a roll button, an item slot, an emblem
-- (KitBookLoot.lua, KitBookWindow.lua).
--   BH.Part(host, kind, share[, layer, sub]) -> r   kind .. "_rest" / "_lit" / "_pressed" / "_off" (a state the
--                                  sheets have none of is the one at rest; a kind with one picture: its own name);
--                                  `share`: what of the piece's square its measured part takes
--     r:Lay(rel, across[, x, y, at])  that part `across` units wide, its middle on rel's middle (moved by x, y) or on
--                                  rel's point `at` ("TOPLEFT": x from its left, -y under its top)
--     r:State(hover, pressed, off)    lit under the pointer, pushed in while held, greyed where it cannot be used
--     r:Wear(kind[, flip, turn])      another kind in the same place, or the piece upside down, or turned a quarter
--                                  (turn 1: its top to the right; -1: to the left), its states kept
--     r:SetShown(on), r.tex
--------------------------------------------------------------------------------
do
	local Part = {}
	Part.__index = Part

	function Part:Lay(rel, across, x, y, at)
		local side = across / self.share
		x, y, at = x or 0, y or 0, at or "CENTER"
		if rel ~= self.rel or side ~= self.side or x ~= self.x or y ~= self.y or at ~= self.at then
			self.rel, self.side, self.x, self.y, self.at = rel, side, x, y, at
			self.tex:ClearAllPoints()
			self.tex:SetPoint("CENTER", rel, at, x, y)
			self.tex:SetSize(side, side)
		end
	end

	function Part:State(hover, pressed, off)
		self.hover, self.pressed, self.off = hover, pressed, off
		local state = off and "off" or pressed and "pressed" or hover and "lit" or "rest"
		local name = self.kind .. "_" .. state
		if not BH.Piece(name) then
			name = BH.Piece(self.kind .. "_rest") and self.kind .. "_rest" or self.kind
		end
		if name ~= self.state then
			self.state = name
			BH.Whole(self.tex, name, nil, self.flip, self.turn)
		end
	end

	-- (the window shell's controls) the piece turned upside down (r.flip; a scroll bar's arrow pointing down), or a
	-- piece of another kind (r.kind) in the same place: worn again at once
	function Part:Wear(kind, flip, turn)
		if kind ~= self.kind or (flip or false) ~= (self.flip or false) or turn ~= self.turn then
			self.kind, self.flip, self.turn, self.state = kind, flip or false, turn, nil
			self:State(self.hover, self.pressed, self.off)
		end
	end

	function Part:SetShown(on)
		self.tex:SetShown(on and true or false)
	end

	function BH.Part(host, kind, share, layer, sub)
		local r = setmetatable({ kind = kind, share = share or 1,
			tex = host:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0) }, Part)
		r:State(false, false, false)
		if Kit.RegisterTexture then
			Kit:RegisterTexture(r.tex)   -- (Dark Mode's shade)
		end
		return r
	end
end

--------------------------------------------------------------------------------
-- (2.1.117; the user, 2026-12-08, of MelloUI's own drawn glyphs on the tracker's coins: "dont ever use icons that are
-- not generated by ChatGPT, these ones clearly dont fit") ChatGPT's painted glyphs for the round buttons and the
-- medallions (the master tracker_icons_take1, cut by Tools/make_book_hud.py): "chevron" (pointing up), "exclaim",
-- "question", "flag", "play", "stop", "check", "pin", "plus", "minus", "gear", "cross" -- each stored twice, for a
-- medallion and for a small coin (the atlas has no smaller copies of its own: a piece drawn far under its stored size
-- glitters). The painting as made: no ink over it, a palette's paint taken off.
--   BH.Icon(tex, name, across) -> true   `tex` wears it, drawn `across` units wide (false: the sheet has none of that
--                                        name, and tex is as it was)
--------------------------------------------------------------------------------
BH.ICON_SMALL = 30   -- (px of the screen: an icon drawn no wider takes its small copy)
function BH.Icon(tex, name, across)
	local key = "icon_" .. name
	if not BH.Piece(key) then
		return false
	end
	local Icons = MelloUI.Icons
	local ppu = Icons and Icons.PixelsPerUnit and Icons.PixelsPerUnit(tex) or 1
	if (across or 0) * ppu <= BH.ICON_SMALL and BH.Piece(key .. "_s") then
		key = key .. "_s"
	end
	BH.Whole(tex, key)
	local Look = MelloUI.Look
	if Look and Look.Unpaint then
		Look.Unpaint(tex)
	end
	tex:SetVertexColor(1, 1, 1, 1)
	return true
end

--------------------------------------------------------------------------------
-- (2.1.117; the user, 2026-12-08, of the minimap's buttons built from a ring of one sheet under a glyph of another:
-- "The buttons are too small on the edges of the map and the service bar buttons are not 1-1 the same") a round
-- button WHOLE as ChatGPT painted it in a concept -- ring, stone and glyph one picture, cut out of the concept itself
-- by Tools/make_book_hud.py (hud.tga's icon_b_<name>, drawn by BH.Icon as "b_<name>": the minimap concept's
-- "b_magnifier", "b_compass", "b_plus", "b_minus", and its rail's "b_wing", "b_pouch", "b_anvil", "b_book",
-- "b_horseshoe", "b_mirror", "b_scroll", "b_gear"). Its light is the picture once more, added over itself.
--   BH.ButtonSide(size) -> units   the picture's square for a ring `size` units across (the square holds
--                                  DATA.frame.button_out of the ring more a side)
--   BH.Button(host[, layer, sub, tex]) -> b   the picture and its light, textures of `host`; `tex`: a texture that is
--                                  the picture already (Services' own icon -- sized and shown by its owner: the light
--                                  follows it)
--     b:Set(name[, across]) -> true   it wears that button, drawn `across` units wide (false: the atlas has none)
--     b:Lay(rel, size)             its ring `size` units across, on `rel`'s middle (a picture of its own only)
--     b:State(hover, pressed)      lit under the pointer, at rest while held
--     b:SetShown(on), b:Desaturate(on), b.tex, b.light
--------------------------------------------------------------------------------
do
	local Button = {}
	Button.__index = Button
	local LIGHT = 0.5   -- the light's strength (the picture added over itself)

	function BH.ButtonSide(size)
		return size * (1 + 2 * (DATA.frame.button_out or 0))
	end

	function Button:Set(name, across)
		across = across or self.side or 0
		if not BH.Icon(self.tex, name, across) then
			return false
		end
		BH.Icon(self.light, name, across)
		self.light:SetAlpha(LIGHT)   -- (BH.Icon leaves a texture whole)
		self.name = name
		return true
	end

	function Button:Lay(rel, size)
		local side = BH.ButtonSide(size)
		if rel ~= self.rel or side ~= self.side then
			self.rel, self.side = rel, side
			self.tex:ClearAllPoints()
			self.tex:SetPoint("CENTER", rel, "CENTER", 0, 0)
			self.tex:SetSize(side, side)
			if self.name then
				self:Set(self.name, side)   -- (the copy for the size it has now)
			end
		end
	end

	local function Light(self)
		self.light:SetShown(self.on and self.lit or false)
	end

	function Button:State(hover, pressed)
		self.lit = (hover and not pressed) and true or false
		Light(self)
	end

	function Button:SetShown(on)
		self.on = on and true or false
		if self.own then
			self.tex:SetShown(self.on)
		end
		Light(self)
	end

	function Button:Desaturate(on)
		self.tex:SetDesaturated(on and true or false)
		self.light:SetDesaturated(on and true or false)
	end

	function BH.Button(host, layer, sub, tex)
		local b = setmetatable({ own = not tex, on = true, lit = false }, Button)
		if tex then
			layer, sub = tex:GetDrawLayer()
		end
		layer, sub = layer or "BACKGROUND", sub or 0
		b.tex = tex or host:CreateTexture(nil, layer, nil, sub)
		b.light = host:CreateTexture(nil, layer, nil, math.min(sub + 1, 7))
		b.light:SetAllPoints(b.tex)
		b.light:SetBlendMode("ADD")
		b.light:SetAlpha(LIGHT)
		b.light:Hide()
		if b.own and Kit.RegisterTexture then
			Kit:RegisterTexture(b.tex)   -- (Dark Mode's shade)
		end
		return b
	end
end

--------------------------------------------------------------------------------
-- (2.1.117; the user, 2026-12-07, of the first build -- caps, thin rails and a flat paper tile cut out of the
-- painting and laid at 0.6 of its weight: "you keep insisting on Recreating the Artwork Chat GPT Creates instead of
-- just using the thing that he made for you ... super detailed parchment, depth, shadowing, almost 3D-Like, thats what
-- i want for everything else") The Quest Tracker's frame WHOLE: ChatGPT's painting itself (Media/Hud/tracker_sheet.tga,
-- DATA.sheet; Tools/make_book_hud.py's sheet()) -- its iron rail, its brass caps, the stone band and the parchment
-- with its shaded edges as ONE picture, at its own proportions: as wide as the panel (so its rail, caps and band are
-- as heavy as painted for that width), from its top down as far as the panel goes, and its own foot (the page's lower
-- end, the rail and the lower caps, its upper edge fading in) over the end. Nothing of it is rebuilt from pieces.
-- A panel longer than the painting takes its even page again, turned over and back (each join a mirror: no seam); a
-- panel that holds the band alone (the tracker folded) takes the painting down to the band's lower line.
--   BH.SheetOn() -> bool
--   BH.SheetBand(width, out) -> top, room, line, unit, cap   under a panel `width` wide, the frame `out` past it a
--                                  side: where the stone band starts under the panel's top, how tall it is, what its
--                                  lower line takes under it, the units a px of the file stands for, and how far in
--                                  from the panel's side a corner's cap reaches
--   BH.SheetPast(width, out) -> units   how far a corner's cap stands out past the frame's outer edge
--   BH.Sheet(host, layer, sub[, data, file]) -> s   (`data`, `file`: another painting's numbers and file -- the
--                                  minimap's frame, DATA.minimap.frame; `data.row0` its first row in its file; a
--                                  `data.cols`: laid at one density, data.unit, its middle cut or repeated across --
--                                  the shared window shell's, Sheet:LayCols)
--     s:Lay(rect, out[, bare, w, h]) -> true   (nil while rect has no size); `bare`: without its foot, cut at
--                                  rect's end (what stands under it is the foot: the minimap's rail plate); `w`, `h`:
--                                  rect's size where its caller knows it (a rect whose points were just set)
--     s:Hide(); s:SetAlpha(a); s.laid
--------------------------------------------------------------------------------
do
	local SD = DATA.sheet
	local FILE = MEDIA .. "tracker_sheet"
	local Sheet = {}
	Sheet.__index = Sheet
	BH.SHEET_MORE = 8   -- (the page's repeats a very long panel takes, at most)

	local function Unit(width, out, data)
		data = data or SD
		return (width + 2 * out) / (data.box[3] - data.box[1])
	end

	function BH.SheetOn()
		return SD ~= nil
	end

	function BH.SheetBand(width, out)
		local u = Unit(width, out)
		return (SD.band[1] - SD.box[2]) * u - out, (SD.band[2] - SD.band[1]) * u, (SD.line - SD.band[2]) * u, u,
			SD.cap * u - out
	end

	function BH.SheetPast(width, out)
		return SD.past * Unit(width, out)
	end

	-- the page's edge in from the panel's side (the rail, its inner line and its shade)
	function BH.SheetPage(width, out)
		return SD.page * Unit(width, out) - out
	end

	local function Quad(self, i)
		local t = self.quads[i]
		if not t then
			t = self.host:CreateTexture(nil, self.layer, nil, self.sub)
			t:SetTexture(self.file)
			self.quads[i] = t
		end
		return t
	end

	-- the file's rows v0 .. v1 (v0 over v1: turned over), `y` units under rect's top, `len` units long
	local function Rows(self, i, rect, x, w, y, len, v0, v1)
		local t = Quad(self, i)
		t:SetTexCoord(0, 1, v0 / self.data.size[2], v1 / self.data.size[2])
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", rect, "TOPLEFT", x, -y)
		t:SetSize(w, math.max(len, 0.01))
		t:SetAlpha(self.alpha or 1)
		t:Show()
	end

	function Sheet:Lay(rect, out, bare, w, h)
		local S = self.data
		if not (w and h) then
			local ok
			ok, w, h = pcall(rect.GetSize, rect)
			w, h = ok and Number(w) or 0, ok and Number(h) or 0
		end
		if w <= 0 or h <= 0 then
			self:Hide()
			return nil
		end
		if S.cols then
			return self:LayCols(rect, out, bare, w, h)
		end
		local u = Unit(w, out, S)
		local row0 = S.row0 or 0
		local x, fw = -out - S.box[1] * u, S.size[1] * u
		local top = -out - (S.box[2] - row0) * u    -- (the painting's first row under rect's top: over it)
		local rows = (h + 2 * out) / u                -- the painting's rows from its upper rail to its lower rail's end
		-- the body's last row, its foot under it (bare: rect's end)
		local last = S.box[2] + rows - (bare and 0 or (S.box[4] - S.foot))
		local n = 1
		local foot = self.foot
		if not bare and last < S.line + S.fade then
			-- (the band alone: down to its lower line, as tall as the panel)
			Rows(self, 1, rect, x, fw, top, h + out - top, row0, S.line)
			foot:Hide()
		else
			local body = math.min(last, S.foot)
			Rows(self, 1, rect, x, fw, top, (body - row0) * u, row0, body)
			local at, left, down = body, last - body, false
			local span = S.foot - S.mid
			while left > 0.01 and n <= BH.SHEET_MORE do
				local len = math.min(left, span)
				n = n + 1
				if down then
					Rows(self, n, rect, x, fw, top + (at - row0) * u, len * u, S.mid, S.mid + len)
				else
					Rows(self, n, rect, x, fw, top + (at - row0) * u, len * u, S.foot, S.foot - len)
				end
				at, left, down = at + len, left - len, not down
			end
			if bare then
				foot:Hide()
			else
				foot:SetTexCoord(0, 1, S.foot_at / S.size[2], (S.foot_at + S.foot_rows) / S.size[2])
				foot:ClearAllPoints()
				foot:SetPoint("TOPLEFT", rect, "TOPLEFT", x, -(top + (last - S.fade - row0) * u))
				foot:SetSize(fw, S.foot_rows * u)
				foot:SetAlpha(self.alpha or 1)
				foot:Show()
			end
		end
		for i = n + 1, #self.quads do
			self.quads[i]:Hide()
		end
		self.laid = true
		return true
	end

	-- (2.1.117, `data.cols`: the shared window shell's painting, KitBookWindow.lua) a painting laid at ONE density
	-- (data.unit, units a file px) whatever the window's width: across it, the left column whole, the even middle as
	-- long as the window needs (cut short, or turned over and back), the right column whole over the middle's end --
	-- its copy beside the painting (data.cols: c0, c1, the painting's width, the copy's first px, its fading px),
	-- whose first px fade in, so a middle cut short meets it with no seam. Down it as above. `across`: the pieces
	-- of the last lay, { x (units from the painting's left), len (units), u0, u1 (file px; u0 over u1: turned over) },
	-- each sheet's own (s.across: one sheet laid while another is laying -- the client lays a frame again from inside a
	-- lay when a size is read -- never takes the other's pieces; seen in the VM's game, 2026-12-09: the dialog's left
	-- half drew its last piece with the card's numbers, the medallion's left half gone)
	local function Piece(across, n, x, len, u0, u1)
		local a = across[n]
		if not a then
			a = {}
			across[n] = a
		end
		a[1], a[2], a[3], a[4] = x, len, u0, u1
	end

	-- (data.pairs, the window shell's paintings: the middle past the painting's width turned over and back in pairs,
	-- each pair ending where the middle ends, so every join is continuous and the last meets the right column where the
	-- painting does -- a turn that stopped inside the middle met the right column's darker edge with its lighter
	-- inside: seen on a 472-unit popup's card. Without it, as before: forth, back, forth from the start ...)
	local function Across(across, S, u, drawn)
		local c0, c1, cw, x0, cf = S.cols[1], S.cols[2], S.cols[3], S.cols[4], S.cols[5]
		Piece(across, 1, 0, c0 * u, 0, c0)
		local n, more = 1, 0
		local left, span = drawn / u - c0 - (cw - c1), c1 - c0
		local at, forth = c0, true
		if S.pairs then
			if left > 0.01 then
				local len = math.min(left, span)
				n, more = n + 1, more + 1
				Piece(across, n, at * u, len * u, c0, c0 + len)
				at, left = at + len, left - len
			end
			while left > 0.01 and more <= BH.SHEET_MORE do
				local half = math.min(left / 2, span)
				n, more = n + 2, more + 2
				Piece(across, n - 1, at * u, half * u, c1, c1 - half)
				Piece(across, n, (at + half) * u, half * u, c1 - half, c1)
				at, left = at + 2 * half, left - 2 * half
			end
		end
		while left > 0.01 and more <= BH.SHEET_MORE do
			local len = math.min(left, span)
			n, more = n + 1, more + 1
			if forth then
				Piece(across, n, at * u, len * u, c0, c0 + len)
			else
				Piece(across, n, at * u, len * u, c1, c1 - len)
			end
			at, left, forth = at + len, left - len, not forth
		end
		n = n + 1
		Piece(across, n, (at - cf) * u, (cw - c1 + cf) * u, x0, x0 + cw - c1 + cf)
		return n
	end

	local function FootQuad(self, i)
		local t = self.feet[i]
		if not t then
			t = self.host:CreateTexture(nil, self.layer, nil, self.sub + 1)
			t:SetTexture(self.file)
			self.feet[i] = t
		end
		return t
	end

	-- the file's rows v0 .. v1 across every piece, `y` units under rect's top, `len` units long; -> the last quad used
	local function Strip(self, get, q, rect, x, y, len, v0, v1, pieces)
		local W, H = self.data.size[1], self.data.size[2]
		local across = self.across
		for i = 1, pieces do
			local a = across[i]
			q = q + 1
			local t = get(self, q)
			t:SetTexCoord(a[3] / W, a[4] / W, v0 / H, v1 / H)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", rect, "TOPLEFT", x + a[1], -y)
			t:SetSize(math.max(a[2], 0.01), math.max(len, 0.01))
			t:SetAlpha(self.alpha or 1)
			t:Show()
		end
		return q
	end

	function Sheet:LayCols(rect, out, bare, w, h)
		local S = self.data
		local u = S.unit
		local row0 = S.row0 or 0
		local x = -out - S.box[1] * u
		local pieces = Across(self.across, S, u, w + 2 * out + (S.box[1] + S.cols[3] - S.box[3]) * u)
		local top = -out - (S.box[2] - row0) * u
		local last = S.box[2] + (h + 2 * out) / u - (bare and 0 or (S.box[4] - S.foot))
		local q, f = 0, 0
		if not bare and last < S.line + S.fade then
			q = Strip(self, Quad, q, rect, x, top, h + out - top, row0, S.line, pieces)
		else
			local body = math.min(last, S.foot)
			q = Strip(self, Quad, q, rect, x, top, (body - row0) * u, row0, body, pieces)
			local at, left, down, n = body, last - body, false, 1
			local span = S.foot - S.mid
			while left > 0.01 and n <= BH.SHEET_MORE do
				local len = math.min(left, span)
				n = n + 1
				local y = top + (at - row0) * u
				if down then
					q = Strip(self, Quad, q, rect, x, y, len * u, S.mid, S.mid + len, pieces)
				else
					q = Strip(self, Quad, q, rect, x, y, len * u, S.foot, S.foot - len, pieces)
				end
				at, left, down = at + len, left - len, not down
			end
			if not bare then
				f = Strip(self, FootQuad, f, rect, x, top + (last - S.fade - row0) * u, S.foot_rows * u, S.foot_at,
					S.foot_at + S.foot_rows, pieces)
			end
		end
		for i = q + 1, #self.quads do
			self.quads[i]:Hide()
		end
		for i = f + 1, #self.feet do
			self.feet[i]:Hide()
		end
		self.foot:Hide()
		self.laid = true
		return true
	end

	function Sheet:Hide()
		for _, t in ipairs(self.quads) do
			t:Hide()
		end
		for _, t in ipairs(self.feet) do
			t:Hide()
		end
		self.foot:Hide()
		self.laid = false
	end

	function Sheet:SetAlpha(a)
		self.alpha = a
		for _, t in ipairs(self.quads) do
			t:SetAlpha(a)
		end
		for _, t in ipairs(self.feet) do
			t:SetAlpha(a)
		end
		self.foot:SetAlpha(a)
	end

	function BH.Sheet(host, layer, sub, data, file)
		local s = setmetatable({ host = host, layer = layer or "BORDER", sub = sub or 0, quads = {}, feet = {},
			across = {}, laid = false, data = data or SD, file = file or FILE }, Sheet)
		-- (the foot over the body's end: one sublevel up)
		s.foot = host:CreateTexture(nil, s.layer, nil, s.sub + 1)
		s.foot:SetTexture(s.file)
		s.foot:Hide()
		return s
	end
end

--------------------------------------------------------------------------------
-- The Quest Tracker in the Book's frame (the pick's tracker A without the crimson cloth: the title on the Book's dark
-- heading plate in the frame's stone band, slim round the rest, the paper under it). MelloUI's own tracker and Questie's
-- in MelloUI's look (Modules/QuestTracker.lua, Core/QuestieLook.lua) ask it for their panel while Oldschool dresses the
-- Quest Tracker; the panel's gold rim yields to it (Rims:Yield), its own edge and the title's hairline are the
-- tracker's to put down.
--   Kit:BookTracker(holder) -> t   the panel `holder`'s (made once; its textures on holder)
--   t.wide                         (set before Lay) the heading plate's least width, a share of the panel's: the
--                                  drawing's plate round a title in its middle (nil: as wide as its title asks)
--   t.keep                         (set before Lay) what the title row's buttons take from the panel's right, units:
--                                  the plate ends before them
--   t:Lay(head[, from, to]) -> true   (wanted: laid now, or by its watcher once the panel has a size)
--                                  round holder, its outer edge as far out as the gold rim's (Rims.T: Questie's tracker
--                                  is seated in from the screen's edge by that room); the stone over the title row
--                                  (`head`: the row's foot under holder's top, units), the heading plate on it,
--                                  BH.PLATE_H tall (less where the band holds less): round the title -- from `from`'s
--                                  left (its icon, or the title itself) to the end of `to`'s text, on that text's
--                                  middle -- or, without them, across the row inside the caps
--                                  The paper inside while the tracker's parchment is on (the frame's area)
--   t:Hide()
--   BH.TrackerBand([plate, width]) -> top, foot, room   what the frame's rail and its lower line take of the title
--                                  row (units, from the row's top and from its foot), and the room between them a
--                                  title row of the tracker's own leaves: the plate and BH.PLATE_CLEAR above and under
--                                  it. A tracker whose row is its own to size lays it by these, its title on the
--                                  band's middle. `width`: the panel's -- while the tracker's parchment is on its
--                                  frame is the painting whole (BH.Sheet), and the band is the painting's for that
--                                  width
--   BH.TrackerSheet()              true while that painting is the tracker's frame (the parchment on)
--------------------------------------------------------------------------------
local TrackerMixin = {}
local TrackerMeta = { __index = TrackerMixin }
local trackers = setmetatable({}, { __mode = "k" })
-- (the Design Standard's 4.8, ChatGPT's ruling on art request 6: "Restore the specified 24-unit plate height.
-- Increase the containing header band rather than reducing the plate or font size") the heading plate's height and the
-- clear room above and under it inside the band, units
BH.PLATE_H = 24
BH.PLATE_CLEAR = 2
-- (the frame's weight: the sketch's tracker drew its rail and line lighter than the chat's -- at the chat's the slim
-- sides took the room of the tracker's lines, seen in the simulator)
BH.TRACKER_K = 0.6

function Kit:BookTracker(holder)
	local t = trackers[holder]
	if t then
		return t
	end
	t = setmetatable({ holder = holder, frame = Kit:BookFrame(holder, "BORDER", 1, "questTracker"), sides = {},
		laid = false }, TrackerMeta)
	-- (the painting whole, while the tracker's parchment is on: under the plate, in the paper's place)
	t.sheet = BH.Sheet(holder, "BORDER", 0)
	t.plate = BH.NewThree(holder, "ARTWORK", 1)
	t.slot = holder:CreateTexture(nil, "ARTWORK", nil, 0)   -- (the plate's place: anchored by, never drawn)
	t.slot:Hide()
	BH.ShowThree(t.plate, false)
	trackers[holder] = t
	-- the panel's size followed while laid (a watcher of our own, as the rims': never its scripts)
	local watch = CreateFrame("Frame", nil, holder)
	watch:SetAllPoints(holder)
	watch:EnableMouse(false)
	watch:SetScript("OnSizeChanged", function()
		if t.wanted then   -- (asked for while the panel had no size yet, or laid)
			t:Lay(t.head)
		end
	end)
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.Yield then
		Rims:Yield(holder, function()
			return t.laid
		end)
	end
	-- (the parchment's switch: the painting holds the paper, so the frame is laid again -- heard from the first tracker on)
	if not BH.trackersHear then
		BH.trackersHear = true
		MelloUI:On("parchment", function(area)
			if area == "questTracker" then
				for _, other in pairs(trackers) do
					if other.wanted then
						other:Lay(other.head)
					end
				end
			end
		end, "the Book trackers' painting")
	end
	return t
end

function BH.TrackerSheet()
	return (BH.SheetOn() and Kit:ParchmentOn("questTracker")) and true or false
end

-- `plate`: a plate taller than its 24 units (a title bigger than the plate holds: BH.PlateFor), the band with it
function BH.TrackerBand(plate, width)
	local Rims = rawget(MelloUI, "Rims")
	local T = type(Rims) == "table" and Rims.T or nil
	local out = T and (T.band - T.tuck) or 3.5
	width = tonumber(width)
	if width and width > 0 and BH.TrackerSheet() then
		local top, room, line = BH.SheetBand(width, out)
		return math.max(0, top), line, room
	end
	local F, k = BH.FRAME, BH.TRACKER_K
	return math.max(0, F.O * k - out), F.L * k, math.max(BH.PLATE_H, tonumber(plate) or 0) + 2 * BH.PLATE_CLEAR
end

-- The heading plate's height for a title `size` units (the Design Standard, ChatGPT's ruling on the player's Header
-- Text Size: "Adapt the container to the player's typography, not the typography to the container"): its 24 units,
-- more where the title's glyphs would come nearer than 2 units to the rim's inner edge. The rim is 1.8 units a side
-- of the 24 and grows with the plate (its ends and middle are scaled by its height): BH.PLATE_RIM, its share a side.
-- The glyphs by the face's own measures, read from the font file (Noto Sans, of its size: 'b' and 'l' 0.76 over the
-- baseline, 'j' and 'g' 0.24 under it -- together the size), not by the string's line box (ChatGPT, of a title
-- centred by its box in a simulator picture: "the 24-unit title's descender visibly touches the lower rim, use
-- actual glyph bounds").
-- Where those glyphs are: the title is hung by its TOP, and the client sets a Noto Sans line's baseline
-- BH.TITLE_BASE of the size under a string's top, on a whole screen pixel, rounded down the screen: the face's
-- ascent over its ascent and descent (the book tooltip's model, TooltipPanel.lua's ASCENT) and no lift. Measured in
-- the test client's game, 1 px a unit (the capture before_tooltip_item_01.png, 2026-12-07: the tooltip's name, Noto
-- Sans Bold at 15.36 units, hung by its top -- its baseline 13 px under that top, 0.785 x 15.36 = 12.06 rounded up;
-- the lift the tooltip takes from the Book's Alegreya would have had it at 10.4). How tall the client makes the
-- string's box is not measured, so nothing here goes by the box's middle. (The simulator sets a line 1.069 of the
-- size under the top, its box being the face's whole line: there the title hangs low on its plate, and a picture of
-- it there says nothing of the game.)
BH.TITLE_OVER, BH.TITLE_UNDER = 0.76, 0.24
BH.TITLE_BASE, BH.PLATE_RIM = 1069 / 1362, 1.8 / 24
-- (the drawing's heading is Cinzel, a face of capitals: its small letters are small capitals. Read from its file:
-- its line 976 over and 372 under the baseline of 1000, a capital 700 high, nothing under the baseline. Where the
-- client sets its baseline is taken by Noto Sans' model, not yet measured in the game)
--   { a part of the file's name, the baseline under the string's top, the glyphs over it, under it } of the size
BH.TITLE_FACES = {
	{ "NotoSans", BH.TITLE_BASE, BH.TITLE_OVER, BH.TITLE_UNDER },
	{ "Cinzel", 976 / 1348, 0.70, 0 },
}
local function TitleFace(face)
	if type(face) == "string" then
		for _, f in ipairs(BH.TITLE_FACES) do
			if face:find(f[1], 1, true) then
				return f
			end
		end
	end
	return nil
end

-- `face`: the title's (a measured one's glyphs; without one Noto Sans')
function BH.PlateFor(size, face)
	local f = TitleFace(face) or BH.TITLE_FACES[1]
	local glyphs = (f[3] + f[4]) * (tonumber(size) or 0)
	return math.max(BH.PLATE_H, math.ceil((glyphs + 2 * 2) / (1 - 2 * BH.PLATE_RIM) - 0.001))
end

-- How far under its string's top a title `size` units in `face` has its glyphs' middle: what the title is hung by,
-- and where the tracker's frame sets the plate's middle (TrackerMixin's `drop`). `region`: the title's text, for the
-- screen pixels a unit there. nil for a face whose line is not measured (a player's own, another alphabet's): that
-- title stands by its box, as any text does.
function BH.TitleDrop(size, face, region)
	size = tonumber(size) or 0
	local f = TitleFace(face)
	if size <= 0 or not f then
		return nil
	end
	local per = 1
	local Icons = rawget(MelloUI, "Icons")
	if region and type(Icons) == "table" and Icons.PixelsPerUnit then
		per = tonumber(Icons.PixelsPerUnit(region)) or 1
	end
	if per <= 0 or per ~= per then
		per = 1
	end
	return math.ceil(f[2] * size * per - 0.001) / per - (f[3] - f[4]) / 2 * size
end

function TrackerMixin:Lay(head, from, to)
	local Rims = rawget(MelloUI, "Rims")
	local T = type(Rims) == "table" and Rims.T or nil
	local out = T and (T.band - T.tuck) or 3.5
	local F = BH.FRAME
	local s = self.sides
	head = math.max(0, tonumber(head) or 0)
	self.head = head
	if from ~= nil or to ~= nil then
		self.from, self.to = from, to
	end
	local k = BH.TRACKER_K
	s.top = math.max(0, head + out - (F.O + F.L) * k)
	s.left, s.right, s.bottom = 0, 0, 0
	-- (the user in the game, 2026-12-07: "the text "Questie Tracker" and its icon are not positioned inside its
	-- background") the plate round the title, as the pick's "Objectives" plate: its icon and its text inside the
	-- plate's ends, on the text's middle; as tall as the band holds between its two rails
	local holder = self.holder
	local cw = BH.Size("cap_tl") * k
	-- (the plate at its height where the band holds it: a row that is another addon's to size holds less; a band
	--  grown for a bigger title, BH.TrackerBand's `plate`, holds a taller one with its clear room above and under)
	local band = head - F.L * k - (F.O * k - out)
	local h = math.max(10, math.min(math.max(BH.PLATE_H, band - 2 * BH.PLATE_CLEAR), band))
	local x0, x1, c, top = self:TitleBox()
	local e, step = 0, 0
	if x0 then
		-- (a title hung by its glyphs, their middle `self.drop` units under its top: the plate on that middle, not
		--  on the box's)
		if self.drop and top then
			c = top + self.drop
		end
		local room = 2 * math.min(c - (F.O * k - out), (head - F.L * k) - c)
		h = math.max(10, math.min(h, room))
		-- (the title clear of the plate's end, its cap and its cut corner: 8 units and more from the cap's metal)
		e = BH.EndWidth("head", h) + 2
		-- a title close to the panel's left edge (MelloUI's own and Questie's both start a few units in): the frame
		-- steps out on that side by what the plate's left point lacks, so the plate is whole round its title (seen in
		-- the simulator: the point under the title's first letter); never more than a plate's end
		step = math.min(2 * e, math.max(0, (cw - out) - (x0 - e)))
	end
	local outs = self.outs or {}
	self.outs = outs
	local was = self.laid
	self.wanted = true
	-- (the user, 2026-12-07) while the tracker's parchment is on the frame is ChatGPT's painting whole: its band the
	-- painting's for this width, the plate in that band's middle
	local sheet = BH.TrackerSheet() and self.sheet or nil
	local sTop, sRoom, sCap
	if sheet then
		step = 0
		self.frame:Hide()
		self.laid = sheet:Lay(holder, out) ~= nil
		if self.laid then
			local _
			sTop, sRoom, _, _, sCap = BH.SheetBand(Number(holder:GetWidth()) or 0, out)
			h = math.max(10, math.min(sRoom - 2 * BH.PLATE_CLEAR, sRoom))
			if x0 then
				-- (on the band's middle, the title's own where it stands within a unit of it)
				local mid = sTop + sRoom / 2
				if math.abs(c - mid) > 1 then
					c = mid
				end
				e = BH.EndWidth("head", h) + 2
			end
		end
	else
		self.sheet:Hide()
		outs.left, outs.top, outs.right, outs.bottom = out + step, out, out, out
		self.laid = self.frame:Lay(holder, s, outs, k) ~= nil
	end
	if not self.laid then
		-- (the panel without a size yet: laid by the watcher when it has one -- still the tracker's look)
		BH.ShowThree(self.plate, false)
		if was and Rims then
			Rims:Lay()
		end
		return true
	end
	local lo = sCap or (cw - out)
	local slot = self.slot
	slot:ClearAllPoints()
	if x0 then
		local hw = Number(holder:GetWidth()) or 0
		x0, x1 = x0 - e, x1 + e
		local wide = tonumber(self.wide)
		local right = hw - math.max(lo, tonumber(self.keep) or 0)
		if wide then
			-- (`self.wide`: the drawing's plate, this share of the panel and more, with its title in its middle -- the
			--  user, 2026-12-07: "the "Objectives" text and its background are centered in the middle". As far each way
			--  as the nearer of the panel's cap and the row's buttons, `self.keep`, leaves it)
			local mid = (x0 + x1) / 2
			local half = math.max((x1 - x0) / 2, wide * hw / 2)
			half = math.max(e, math.min(half, mid - (lo - step), right - mid))
			x0, x1 = mid - half, mid + half
		else
			x0, x1 = math.max(lo - step, x0), math.min(right, x1)
		end
		slot:SetPoint("LEFT", holder, "TOPLEFT", x0, -c)
		slot:SetPoint("RIGHT", holder, "TOPLEFT", math.max(x1, x0 + 2 * e), -c)
	else
		local mid = sTop and (sTop + sRoom / 2) or head / 2
		slot:SetPoint("LEFT", holder, "TOPLEFT", lo, -mid)
		slot:SetPoint("RIGHT", holder, "TOPRIGHT", -lo, -mid)
	end
	slot:SetHeight(h)
	BH.LayThree(self.plate, "head", slot, h)
	BH.ShowThree(self.plate, true)
	if not was and Rims then
		Rims:Lay()   -- (the gold rim yields)
	end
	return true
end

-- the title's box in the holder (from its left and down from its top, units): the left of `from`, the end of `to`'s
-- text, its middle; nil while any of them is not plain (no place yet, or secret)
function TrackerMixin:TitleBox()
	local from, to, holder = self.from, self.to or self.from, self.holder
	if not (from and to and from.GetLeft and to.GetLeft) then
		return nil
	end
	local hl, ht = Number(holder:GetLeft()), Number(holder:GetTop())
	local fl, tl = Number(from:GetLeft()), Number(to:GetLeft())
	local tw = Number(to.GetStringWidth and to:GetStringWidth() or to:GetWidth())
	local _, ty = to:GetCenter()
	ty = Number(ty)
	if not (hl and ht and fl and tl and tw and ty) then
		return nil
	end
	local tt = Number(to:GetTop())
	return math.min(fl, tl) - hl, tl + tw - hl, ht - ty, tt and (ht - tt) or nil
end

function TrackerMixin:Hide()
	local was = self.laid
	self.laid, self.wanted = false, false
	self.frame:Hide()
	self.sheet:Hide()
	BH.ShowThree(self.plate, false)
	local Rims = rawget(MelloUI, "Rims")
	if was and type(Rims) == "table" then
		Rims:Lay()
	end
end
