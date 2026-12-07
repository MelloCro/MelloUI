--------------------------------------------------------------------------------
-- MelloUI Oldschool - the Book's HUD art (2.1.117; the user, 2026-12-06: "there are few more things i want to have
-- reskined to fit the new Character Book theme, its the Quest Tracker, the Chat, Action Bar Backdrop look, Trade
-- Window"; picked 2026-12-07, docs/plans/hud-trade-oldschool.md)
--
-- The pieces of Media/Hud (Tools/make_book_hud.py; their numbers Media/HudBook.lua, ns.HudBookData) as one system
-- for every part that wears them: the chat's and the quest tracker's frame (Kit:BookFrame), the action bars'
-- backdrop (KitBackdrop.lua's "book" look) and the trade window (TradePanel.lua).
--   Kit.BookHud.On() -> bool                      the art is there
--   BH.Whole(tex, name[, flipU, flipV])           a piece of hud.tga, whole (turned by its coordinates)
--   BH.Size(name) -> w, h                         its drawn size in UI units (0: drawn at its use's size)
--   BH.Px(name) -> w, h                           its px in the file
--   BH.Across(tex, name, a, b, period)            a strip of strips.tga from a to b along it, one copy `period` long
--                                                 (any unit: a and b in the same; a past b turns it round)
--   BH.Down(tex, name, a, b, period)              a column of rails.tga the same way down
--   BH.Stone(tex, x0, y0, x1, y1, size)           the stone over x0 .. x1, y0 .. y1 (y down), one copy `size`
--   BH.Paper(tex, x0, y0, x1, y1)                 the paper the same way (one copy DATA.paper units)
--   BH.EndWidth(name, h) -> units                 a three-slice piece's end drawn h units tall
--   BH.NewThree(host, layer, sub) -> g            three regions for a piece cut in three (its ends whole)
--   BH.LayThree(g, name, rel, h[, gx, dy])        laid across rel: h units tall, grown gx a side, dy up
--   BH.ShowThree(g, on)
--   BH.LayThreeDown(g, name, rel, w)              a piece cut in three down its length, w units wide down rel
--   BH.NewNine(host, layer, sub) -> n             a trade nine (frame, panel, glow): n.box placed by the caller,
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
--   Kit:BookTracker(holder) -> t   the Quest Tracker's panel in it: t:Lay(head, titleH[, from, to]), t:Hide() (below)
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

function BH.Whole(tex, name, fu, fv)
	local p = P[name]
	tex:SetTexture(ATLAS)
	local u0, u1, v0, v1 = p[1] / AW, p[3] / AW, p[2] / AH, p[4] / AH
	if fu then
		u0, u1 = u1, u0
	end
	if fv then
		v0, v1 = v1, v0
	end
	tex:SetTexCoord(u0, u1, v0, v1)
end

function BH.Size(name)
	local p = P[name]
	return p[5], p[6]
end

function BH.Px(name)
	local p = P[name]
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
	local p = P[name]
	return p[7] * h / (p[4] - p[2])
end

function BH.NewThree(host, layer, sub)
	return { host:CreateTexture(nil, layer, nil, sub), host:CreateTexture(nil, layer, nil, sub),
		host:CreateTexture(nil, layer, nil, sub) }
end

function BH.LayThree(g, name, rel, h, gx, dy)
	local p = P[name]
	local ph = p[4] - p[2]
	local k = h / ph
	local a, b = p[7], p[8]
	gx, dy = gx or 0, dy or 0
	local l, m, r = g[1], g[2], g[3]
	local u0, u1, v0, v1 = p[1] / AW, p[3] / AW, p[2] / AH, p[4] / AH
	local ua, ub = (p[1] + a) / AW, (p[3] - b) / AW
	l:SetTexture(ATLAS)
	m:SetTexture(ATLAS)
	r:SetTexture(ATLAS)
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

function BH.ShowThree(g, on)
	for i = 1, 3 do
		g[i]:SetShown(on)
	end
end

-- (2.1.117) a piece cut in three down its length (the trade window's divider: its ends whole), laid down rel, w units
-- wide
function BH.LayThreeDown(g, name, rel, w)
	local p = P[name]
	local pw = p[3] - p[1]
	local k = w / pw
	local a, b = p[7], p[8]
	local t, m, bt = g[1], g[2], g[3]
	local u0, u1, v0, v1 = p[1] / AW, p[3] / AW, p[2] / AH, p[4] / AH
	local va, vb = (p[2] + a) / AH, (p[4] - b) / AH
	for i = 1, 3 do
		g[i]:SetTexture(ATLAS)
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

-- (2.1.117) the trade window's nine-slice pieces (DATA.trade: "frame", "panel", "glow"; each from its file's top left,
-- its corners `margin` px): BH.NewNine(host, layer, sub) -> n; BH.LayNine(n, which, s) cuts it by the client at `s`
-- units a px of its file (KitSets' Cut9: the texture laid on an empty box, so its own scale stays out of its anchors);
-- n.box is what the caller places
local NINE_FILE = { frame = MEDIA .. "trade", panel = MEDIA .. "panel", glow = MEDIA .. "glow" }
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
	-- the caps, whole, on the outer corners
	local cap = self.cap
	local cw, ch = BH.Size("cap_tl")
	Put(cap.tl, 0, 0, cw * k, ch * k)
	cw, ch = BH.Size("cap_tr")
	Put(cap.tr, W - cw * k, 0, W, ch * k)
	cw, ch = BH.Size("cap_bl")
	Put(cap.bl, 0, H - ch * k, cw * k, H)
	cw, ch = BH.Size("cap_br")
	Put(cap.br, W - cw * k, H - ch * k, W, H)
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
--   Kit:BookCoin(b, on) -> bool   a W.RoundIcon / W.GlyphButton with its kit rim (b.kitRim; false: none yet)
--------------------------------------------------------------------------------
do
	local Perf = MelloUI.Perf:Scope("KitBookHud")
	local coins = setmetatable({}, { __mode = "k" })   -- [rim] = its coin
	local Coin = {}
	Coin.__index = Coin

	function Coin:SetShown(on)
		self.shown = on and true or false
		self.tex:SetShown(self.shown)
	end

	function Coin:SetLit(hover, pressed, disabled)
		local state = pressed and "pressed" or hover and "lit" or "rest"
		if state ~= self.state then
			self.state = state
			BH.Whole(self.tex, "round_plain_" .. state)
		end
		self.tex:SetDesaturated(disabled and true or false)
	end

	local Follow = Perf.Shared("Show / Hide on a round rim the Book's coin stands in for", function(rim)
		local c = coins[rim]
		if c and rim.libraryBorder == c then
			c:SetShown(rim:IsShown())
		end
	end)

	local function Take(rim, c)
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
	function Kit:BookCoin(b, on)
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
			if rim.libraryBorder ~= c then
				Take(rim, c)
			end
		elseif c and c.on then
			c.on = false
			c:SetShown(false)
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
-- The Quest Tracker in the Book's frame (the pick's tracker A without the crimson cloth: the title on the Book's dark
-- heading plate in the frame's stone band, slim round the rest, the paper under it). MelloUI's own tracker and Questie's
-- in MelloUI's look (Modules/QuestTracker.lua, Core/QuestieLook.lua) ask it for their panel while Oldschool dresses the
-- Quest Tracker; the panel's gold rim yields to it (Rims:Yield), its own edge and the title's hairline are the
-- tracker's to put down.
--   Kit:BookTracker(holder) -> t   the panel `holder`'s (made once; its textures on holder)
--   t:Lay(head, titleH[, from, to]) -> true   (wanted: laid now, or by its watcher once the panel has a size)
--                                  round holder, its outer edge as far out as the gold rim's (Rims.T: Questie's tracker
--                                  is seated in from the screen's edge by that room); the stone over the title row
--                                  (`head`: the row's foot under holder's top, units), the heading plate on it,
--                                  `titleH` + its room tall (as the band holds): round the title -- from `from`'s left
--                                  (its icon, or the title itself) to the end of `to`'s text, on that text's middle --
--                                  or, without them, across the row inside the caps
--                                  The paper inside while the tracker's parchment is on (the frame's area)
--   t:Hide()
--------------------------------------------------------------------------------
local TrackerMixin = {}
local TrackerMeta = { __index = TrackerMixin }
local trackers = setmetatable({}, { __mode = "k" })
BH.PLATE_ROOM = 9   -- (units: the plate's height over the title's)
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
			t:Lay(t.head, t.titleH)
		end
	end)
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.Yield then
		Rims:Yield(holder, function()
			return t.laid
		end)
	end
	return t
end

function TrackerMixin:Lay(head, titleH, from, to)
	local Rims = rawget(MelloUI, "Rims")
	local T = type(Rims) == "table" and Rims.T or nil
	local out = T and (T.band - T.tuck) or 3.5
	local F = BH.FRAME
	local s = self.sides
	head = math.max(0, tonumber(head) or 0)
	self.head, self.titleH = head, titleH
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
	local h = math.max(12, (tonumber(titleH) or 14) + BH.PLATE_ROOM)
	local x0, x1, c = self:TitleBox()
	local e, step = 0, 0
	if x0 then
		local room = 2 * math.min(c - (F.O * k - out), (head - F.L * k) - c)
		h = math.max(10, math.min(h, room))
		e = BH.EndWidth("head", h) * 0.75 + 2
		-- a title close to the panel's left edge (MelloUI's own and Questie's both start a few units in): the frame
		-- steps out on that side by what the plate's left point lacks, so the plate is whole round its title (seen in
		-- the simulator: the point under the title's first letter); never more than a plate's end
		step = math.min(2 * e, math.max(0, (cw - out) - (x0 - e)))
	end
	local outs = self.outs or {}
	self.outs = outs
	outs.left, outs.top, outs.right, outs.bottom = out + step, out, out, out
	local was = self.laid
	self.wanted = true
	self.laid = self.frame:Lay(holder, s, outs, k) ~= nil
	if not self.laid then
		-- (the panel without a size yet: laid by the watcher when it has one -- still the tracker's look)
		BH.ShowThree(self.plate, false)
		if was and Rims then
			Rims:Lay()
		end
		return true
	end
	local lo = cw - out
	local slot = self.slot
	slot:ClearAllPoints()
	if x0 then
		local hw = Number(holder:GetWidth()) or 0
		x0, x1 = math.max(lo - step, x0 - e), math.min(hw - lo, x1 + e)
		slot:SetPoint("LEFT", holder, "TOPLEFT", x0, -c)
		slot:SetPoint("RIGHT", holder, "TOPLEFT", math.max(x1, x0 + 2 * e), -c)
	else
		slot:SetPoint("LEFT", holder, "TOPLEFT", lo, -head / 2)
		slot:SetPoint("RIGHT", holder, "TOPRIGHT", -lo, -head / 2)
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
	return math.min(fl, tl) - hl, tl + tw - hl, ht - ty
end

function TrackerMixin:Hide()
	local was = self.laid
	self.laid, self.wanted = false, false
	self.frame:Hide()
	BH.ShowThree(self.plate, false)
	local Rims = rawget(MelloUI, "Rims")
	if was and type(Rims) == "table" then
		Rims:Lay()
	end
end
