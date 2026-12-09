--------------------------------------------------------------------------------
-- MelloUI Book - the item quality glow on the Book's slots (2.1.117; docs/plans/quality-glow.md)
--
-- The user, 2026-12-09: "and what also needs work is the Item type glow in the backpack and on the Character
-- Equipment Panel" / "current one looks very cheap"; their pick of ChatGPT's QG0 sheet: "C" -- light from behind the
-- frame, a halo outside the brass, the frame's corners lit like gems. ONE system for the Backpack's slots (BookBag.lua)
-- and the character page's (BookCharacter.lua), drawn from ChatGPT's QG1 halos and QG2 lit corners as made
-- (Media/Oldschool/quality.tga, Media/QualityBook.lua by Tools/make_book_quality.py), in place of each window's own
-- quality edge (the Backpack: the game's IconBorder; the character page: its four flat strips and the tinted glow):
--   the halo    on `under`, a frame drawn beneath the window's slot buttons (the Backpack's bag holder, the buttons'
--               parent; the character page's holder under its slots), in its BORDER layer (over a painting's
--               BACKGROUND, under every icon's ARTWORK, in a flattened window too), its bright line on the slot
--               frame's outer edge: it lights the stone round the frame, never a neighbour's icon; cut in eight
--               round that line's square (the middle left out), so its glow can be laid shorter than made where a
--               neighbour stands close (`reach`: the room to the neighbour's frame; the glow takes APART of it, the
--               neighbour the same, dark between: the concept's slots each glow on their own), at HALO strength
--   the corners the frame's four corners lit (QG2's top-left piece, mirrored for the other three), on the slot's own
--               button over its frame, its point where the frame's two outer edges meet, its facet on the frame's
--               chamfer; each cut to the brass of the corner's stud alone (two strips of the piece: along the frame's
--               top or foot, and down its side, STUD chamfers from the corner), so its light never lies on the icon in
--               the hole, outside the frame nor along the brass between the studs (the concept's brass stays brass)
-- Common and poor items and empty slots: none (the plain brass). The icon is never tinted. A slot's sixteen textures
-- are made the first time it shows an uncommon or better item; after that showing, hiding and coordinates, written
-- only when the quality or the frame's numbers changed.
--
--   Book.Quality.Attach(b, under, frame)  a slot taken (again at each dress): frame = { out = { l, t, r, b } (units:
--                                         the frame's outer edge outside the button's edges), band = { l, t, r, b }
--                                         (units: the brass's width, from that edge in to the hole), chamfer = units
--                                         (its corners' cut), reach = { l, t, r, b } or nil (units from the outer
--                                         edge to a neighbour's frame on that side; nil: none there) }
--   Book.Quality.Set(b, quality)          the glow for `quality` (nil, 0, 1: none)
--   Book.Quality.Detach(b)                the glow off (the look gone)
--   Book.Quality.Of(b)                    (the tests) its piece's name or nil, and its parts
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Book = MelloUI.Book
local DATA = ns.QualityBookData
local Number = MelloUI.Safe.Number
if not (Book and DATA) then
	return
end

local max, min = math.max, math.min

local Q = {
	-- the game's qualities -> QG1/QG2's pieces (heirloom and the token: the rare's blue, the nearest painted)
	NAME = { [2] = "uncommon", [3] = "rare", [4] = "epic", [5] = "legendary", [6] = "artifact", [7] = "rare",
		[8] = "rare" },
	TEX = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\quality.tga",
	BLEND = "ADD",      -- (light: the pieces added to what is under them, as C's halo lights the stone)
	FACET = 0.12,       -- the lit facet's run along a side, of a corner piece's width (13 to 14 px of 112 on QG2's
	                    -- pieces, measured 2026-12-09): a corner is drawn chamfer / FACET wide
	-- (toned to QG0's row C after the first look, the brain 2026-12-09: there the brass stays brass between the lit
	-- studs, the colour a soft halo outside, each slot glowing on its own)
	STUD = 1.8,         -- a corner's light runs this many chamfers along each side from the corner: the stud alone
	HALO = 0.7,         -- the halo's strength (its pieces' alpha)
	TAIL = 0.45,        -- the share of the glow as made that reads lit (the rest a faint tail): fitted to the room
	APART = 0.45,       -- of the room to a neighbour's frame, the share a halo's lit glow takes (two lit: dark between)
}
Book.Quality = Q

local SW, SH = DATA.sheet[1], DATA.sheet[2]
local of = setmetatable({}, { __mode = "k" })   -- [slot button] = { under, frame, halos, hparts, corners, parts, name,
                                                --   laid, on }
local HUGE = 1e4
-- the halo's eight pieces round its line's square: { column, row } (1 before the square, 2 along it, 3 after)
local SLICE = { { 1, 1 }, { 2, 1 }, { 3, 1 }, { 1, 2 }, { 3, 2 }, { 1, 3 }, { 2, 3 }, { 3, 3 } }
local cols, rows = { {}, {}, {} }, { {}, {}, {} }   -- (reused) a column's / row's sheet px and units: { p0, p1, u0, u1 }
local lim = {}                                      -- (reused) how far past the frame's edge the glow may go, a side
local depth = {}                                    -- (reused) the glow's depth past the frame's edge, a side

-- a texture laid over the rect x0..x1, y0..y1 (units from the button's top left, y down) with the sheet's u at its
-- left and right edges and v at its top and bottom (a mirrored piece: uL > uR), cut to the clip rect c; false when
-- nothing of it is left. k: the button's units in the texture's own (a halo on `under`, which the Backpack's Item Size
-- does not scale)
local function Clip(t, b, x0, y0, x1, y1, uL, uR, vT, vB, c, k)
	local cx0, cy0, cx1, cy1 = max(x0, c[1]), max(y0, c[2]), min(x1, c[3]), min(y1, c[4])
	if cx1 <= cx0 or cy1 <= cy0 then
		return false
	end
	local du, dv = (uR - uL) / (x1 - x0), (vB - vT) / (y1 - y0)
	t:SetTexCoord(uL + (cx0 - x0) * du, uL + (cx1 - x0) * du, vT + (cy0 - y0) * dv, vT + (cy1 - y0) * dv)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", b, "TOPLEFT", cx0 * k, -cy0 * k)
	t:SetSize((cx1 - cx0) * k, (cy1 - cy0) * k)
	return true
end

-- the four corners: (left?, top?)
local CORNERS = { { true, true }, { false, true }, { true, false }, { false, false } }
local strips = {}   -- (reused) a corner's two strips of brass: along the top or foot, down the side

-- the pieces of s.name laid round the button's frame (its size read now); false while it has no size
local function Lay(b, s)
	local w, h = Number(b:GetWidth()), Number(b:GetHeight())
	local hp, cp = DATA.halo[s.name], DATA.corner[s.name]
	if not (w and h and w > 0 and h > 0 and hp and cp) then
		return false
	end
	local f = s.frame
	local out, reach = f.out, f.reach
	-- the frame's outer edge (units from the button's top left, y down)
	local fx0, fy0, fx1, fy1 = -out[1], -out[2], w + out[3], h + out[4]
	-- the halo: its bright line's square on the frame's outer edge (the sheet px of the square's sides, the units a
	-- px is along it), its glow as made each side; where a neighbour stands, the glow takes APART of the room and is
	-- laid smaller as a whole (one scale for the eight pieces: the painting's shape kept), cut there
	local X0, Y0, X1, Y1 = hp[1], hp[2], hp[3], hp[4]
	local XL, XR = X0 + hp[5] * (X1 - X0), X0 + hp[7] * (X1 - X0)
	local YT, YB = Y0 + hp[6] * (Y1 - Y0), Y0 + hp[8] * (Y1 - Y0)
	local sx, sy = (fx1 - fx0) / (XR - XL), (fy1 - fy0) / (YB - YT)
	local made = s.made or {}
	s.made = made
	made[1], made[2], made[3], made[4] = (XL - X0) * sx, (YT - Y0) * sy, (X1 - XR) * sx, (Y1 - YB) * sy
	local m = 1
	for i = 1, 4 do
		local room = reach and reach[i]
		lim[i] = room and max(0, room * Q.APART) or HUGE
		if room then
			m = min(m, lim[i] / (made[i] * Q.TAIL))
		end
	end
	-- (the user, 2026-12-09: "Wider glow") a side with no neighbour: its glow as made; a side facing one: fitted (m). A
	-- corner takes its two sides' depths: by a free side and a crowded one, scaled one way and not the other -- the
	-- one place this halo is (allowed for it alone, the brain by the user's pick): a corner whole, cut at the
	-- neighbour, joined the lit glows above and below a row into one band; this way it fades toward the neighbour
	for i = 1, 4 do
		depth[i] = (reach and reach[i]) and m * made[i] or made[i]
	end
	cols[1][1], cols[1][2], cols[1][3], cols[1][4] = X0, XL, fx0 - depth[1], fx0
	cols[2][1], cols[2][2], cols[2][3], cols[2][4] = XL, XR, fx0, fx1
	cols[3][1], cols[3][2], cols[3][3], cols[3][4] = XR, X1, fx1, fx1 + depth[3]
	rows[1][1], rows[1][2], rows[1][3], rows[1][4] = Y0, YT, fy0 - depth[2], fy0
	rows[2][1], rows[2][2], rows[2][3], rows[2][4] = YT, YB, fy0, fy1
	rows[3][1], rows[3][2], rows[3][3], rows[3][4] = YB, Y1, fy1, fy1 + depth[4]
	local clip = { fx0 - lim[1], fy0 - lim[2], fx1 + lim[3], fy1 + lim[4] }
	local bs, us = Number(b:GetEffectiveScale()), Number(s.under:GetEffectiveScale())
	local ku = bs and us and us > 0 and bs / us or 1
	for i, p in ipairs(SLICE) do
		local c, r = cols[p[1]], rows[p[2]]
		s.hparts[i] = Clip(s.halos[i], b, c[3], r[3], c[4], r[4], c[1] / SW, c[2] / SW, r[1] / SH, r[2] / SH, clip, ku)
	end
	-- the corners: each piece's point on the frame's outer corner, its lit edges along the frame's, on the brass alone
	local band = f.band
	local run = f.chamfer * Q.STUD
	local cw = f.chamfer / Q.FACET
	local ch = cw * (cp[4] - cp[2]) / (cp[3] - cp[1])
	local u0, u1, v0, v1 = cp[1] / SW, cp[3] / SW, cp[2] / SH, cp[4] / SH
	local px, py = cp[5] * cw, cp[6] * ch
	for i, c in ipairs(CORNERS) do
		local left, top = c[1], c[2]
		local x0 = left and fx0 - px or fx1 + px - cw
		local y0 = top and fy0 - py or fy1 + py - ch
		local across = strips[1] or {}
		local down = strips[2] or {}
		strips[1], strips[2] = across, down
		across[1], across[3] = left and fx0 or fx1 - run, left and fx0 + run or fx1
		if top then
			across[2], across[4] = fy0, fy0 + band[2]
			down[2], down[4] = fy0 + band[2], fy0 + run
		else
			across[2], across[4] = fy1 - band[4], fy1
			down[2], down[4] = fy1 - run, fy1 - band[4]
		end
		if left then
			down[1], down[3] = fx0, fx0 + band[1]
		else
			down[1], down[3] = fx1 - band[3], fx1
		end
		for k, cut in ipairs(strips) do
			s.parts[2 * i - 2 + k] = Clip(s.corners[2 * i - 2 + k], b, x0, y0, x0 + cw, y0 + ch, left and u0 or u1,
				left and u1 or u0, top and v0 or v1, top and v1 or v0, cut, 1)
		end
	end
	return true
end

local function Shown(s, on)
	if s.on == on or not s.halos then
		return
	end
	s.on = on
	for i = 1, 8 do
		s.halos[i]:SetShown(on and s.hparts[i])
		s.corners[i]:SetShown(on and s.parts[i])
	end
end

-- (its button's OnShow and OnHide) the halo lies on another frame: shown with the button
local function WithButton(b)
	local s = of[b]
	if s then
		Shown(s, (s.name and s.laid and b:IsShown()) and true or false)
	end
end

local function Make(b, s)
	s.halos, s.hparts, s.corners, s.parts = {}, {}, {}, {}
	for i = 1, 8 do
		local halo = s.under:CreateTexture(nil, "BORDER", nil, 7)
		halo:SetTexture(Q.TEX)
		halo:SetBlendMode(Q.BLEND)
		halo:SetAlpha(Q.HALO)
		halo:Hide()
		s.halos[i] = halo
	end
	for i = 1, 8 do
		local t = b:CreateTexture(nil, "OVERLAY", nil, 6)
		t:SetTexture(Q.TEX)
		t:SetBlendMode(Q.BLEND)
		t:Hide()
		s.corners[i] = t
	end
	s.on = false
	b:HookScript("OnShow", WithButton)
	b:HookScript("OnHide", WithButton)
end

function Q.Set(b, quality)
	local s = of[b]
	if not s then
		return
	end
	local name = Q.NAME[Number(quality) or 0]
	if not name then
		s.name = nil
		Shown(s, false)
		return
	end
	if not s.halos then
		Make(b, s)
	end
	if s.name ~= name or not s.laid then
		s.name = name
		s.laid = Lay(b, s)
		s.on = nil   -- (laid again: shown or hidden again by what Lay left of each part)
	end
	Shown(s, (s.laid and b:IsShown()) and true or false)
end

local QUALITY_OF = { uncommon = 2, rare = 3, epic = 4, legendary = 5, artifact = 6 }

function Q.Attach(b, under, frame)
	local s = of[b]
	if not s then
		s = { on = false }
		of[b] = s
	end
	if s.halos and s.under ~= under then
		for i = 1, 8 do
			s.halos[i]:SetParent(under)
		end
	end
	s.under, s.frame, s.laid = under, frame, false
	if s.name then
		Q.Set(b, QUALITY_OF[s.name])
	end
end

function Q.Detach(b)
	local s = of[b]
	if s then
		s.name = nil
		Shown(s, false)
	end
end

function Q.Of(b)
	local s = of[b]
	return s and s.name, s
end
