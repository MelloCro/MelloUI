--------------------------------------------------------------------------------
-- MelloUI Oldschool - the chat's and the whisper window's painted frame (2.1.117; the user, 2026-12-07: "And i want
-- those concepts to be like that in the game", and of the first builds: "you keep insisting on Recreating the Artwork
-- Chat GPT Creates instead of just using the thing that he made for you"; docs/plans/design-overhaul.md)
--
-- ChatGPT's paintings of the chat's frame (its parchment page, its dark page) and of the whisper window's, used as
-- made (Media/Chat, cut by Tools/make_book_chat.py; their numbers Media/ChatBook.lua, ns.ChatBookData): a painting is
-- sized ONCE, to the units its concept gives it, and laid at any window size from its own parts --
--   * its corners and junctions whole (the brass caps, the inner rim's corner, the T under the top rail), their
--     edges toward the page and the stone faded (alpha only), never sized;
--   * each side between them a strip of the painting along its length only: a run near its painted length is the
--     strip once; a longer one the strip, then its end back and forth turned over (every join a mirror, both ends as
--     painted); a much shorter one its first part out and back;
--   * the chat's parchment page ONE painting of ChatGPT's own, made for the chat (chat_page_take1; the user,
--     2026-12-08, of a page built from a sample of the paper and the shaded edge in strips: "customizing the
--     parchment yourself instead of just using ChatGPT to make you one for the Chat"): laid whole under the frame,
--     which ENDS at the page (Whole) -- its corners and edges as painted, its even middle alone wider or taller with
--     the chat;
--   * the stone and the foot band (and the dark page, the whisper window's body) under them as the painting's own
--     surface, one copy after the other turned over (the engine's MIRROR wrap: no seam), at the painted density.
-- A strip runs on under a block's faded edge by the fade's depth, so no line shows where two parts meet.
--   Kit.BookChat.Frame(host[, layer, base, media]) -> f   the painting's textures on `host`, made as they are first
--                                     laid (media: the art's folder)
--     f:Chat(rect, which, o) -> m     round the Chat View's rect: `which` "page" (its parchment on) or "dark"; o.tabX /
--                                     o.rowY: a rail tab's middle from rect's left and a row button's from its foot
--                                     (the stone bands' middles stand on them), o.gap: what the rail of tabs is wider
--                                     than its icons (the left band grows by it), o.inset: the page's top and right
--                                     edge inside rect. m (one table, written again): where the painting's lines
--                                     stand in rect -- paperL, paperT (from rect's left / top), paperR, paperB (from
--                                     its right / foot), rimX (the inner rim's middle from the left), rimY (from the
--                                     foot), outL / outT / outR / outB (the frame past rect)
--     f:Whisper(rect, o) -> m         round the whisper window: o.titleY the title row's middle under rect's top,
--                                     o.inset the rails' inner edges inside rect (o.outL / o.outR: the frame that far
--                                     past rect's sides instead -- the chat's frame under it as wide); m.line = the
--                                     brass line under the header band, m.body = the body's first row, from rect's top;
--                                     m.railL, m.railR = the side rails' inner edges inside rect's sides
--     f:Panel(rect, d, x, y, w, h)    a plain painted panel (the tooltip's: Media/TooltipBook.lua's `panel`), its box
--                                     at (x, y) from rect's top left, w by h units: d.sheet whole under the rope
--                                     (its shaded edge as painted, its even middle growing), the rope at the painted
--                                     density -- a corner block whole, a strip a side laid as painted and, where the
--                                     side is longer, back and forth turned over (d.exact: never sized); the blocks
--                                     lie over each other on a box under two of them, the rope smaller only under
--                                     two knots
--     f:Sheet(rect, s, x, y, w, h)    ONE painting cut in nine over that box (the Equipped tab)
--     f:Hide(), f:SetAlpha(a)
--   A frame's file, px and feather are its data's (d.px, d.feather: the chat's own without), its folder the one
--   Kit.BookChat.Frame was given (the chat's without).
--   Kit.BookChat.Nine(host[, layer, sub]) -> n   a part of parts.tga cut in nine (the picked row's plate, a bubble)
--     n:Lay(rel, name[, l, t, r, b])  round `rel`, each side that far past it; n:SetShown(on), n:SetAlpha(a)
--   Kit.BookChat.Upright(tex, name)   a part stored lying (the scroll thumb, the divider), drawn standing
--   Kit.BookChat.Three(host[, layer, sub]) -> g ; Kit.BookChat.LayUp(g, name, rel, w)   a lying part cut in three,
--                                     standing down `rel`, w units wide (its ends whole)
-- The round buttons, plates and boxes of Media/Chat/parts.tga are Kit.BookHud's (BH.AddSheet below): BH.Icon,
-- BH.Button, BH.Whole, BH.LayThree, Kit:BookCoin.
-- Nothing at load but the tables.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.ChatBookData
if not (BH and BH.On() and DATA) then
	return
end
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Chat\\"
local BC = { data = DATA, media = MEDIA }
Kit.BookChat = BC
local Number = MelloUI.Safe.Number
local PX = DATA.px
local E = DATA.feather * PX   -- (units: what a strip runs on under a block's faded edge)
-- a strip is laid once, sized, while its run is within these shares of its painted length
local SQUEEZE, STRETCH = 0.8, 1.25

BH.AddSheet(MEDIA .. "parts", DATA.sheet[1], DATA.sheet[2], DATA.parts)

--------------------------------------------------------------------------------
-- The painted frame
--------------------------------------------------------------------------------
local Frame = {}
Frame.__index = Frame

-- a strip's further copies: their keys, made once
local SUB = {}
local function Sub(key, i)
	local t = SUB[key]
	if not t then
		t = {}
		SUB[key] = t
	end
	local k = t[i]
	if not k then
		k = key .. "#" .. i
		t[i] = k
	end
	return k
end

-- the texture of that key, made at its first need (step: 0 the surfaces, 1 the strips, 2 the blocks)
local function Tex(self, key, step, file, wrapH, wrapV)
	local t = self.tex[key]
	if not t then
		t = self.host:CreateTexture(nil, self.layer, nil, self.base + step)
		t:SetAlpha(self.alpha)
		self.tex[key] = t
	end
	if t.file ~= file then
		t.file = file
		if wrapH then
			t:SetTexture(file, wrapH, wrapV)
		else
			t:SetTexture(file)
		end
	end
	self.used[key] = true
	t:Show()
	return t
end

-- a box of the frame (units from its top left corner, y down) on a texture
local function Put(self, t, x0, y0, x1, y1)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", self.rect, "TOPLEFT", x0 - self.outL, self.outT - y0)
	t:SetPoint("BOTTOMRIGHT", self.rect, "TOPLEFT", x1 - self.outL, self.outT - y1)
end

local function Begin(self, rect, d, outL, outT)
	self.rect, self.d, self.outL, self.outT = rect, d, outL, outT
	self.file = self.media .. d.file
	self.px = d.px or PX
	for key in pairs(self.used) do
		self.used[key] = nil
	end
end

local function End(self)
	for key, t in pairs(self.tex) do
		if not self.used[key] then
			t:Hide()
		end
	end
	self.laid = true
end

-- a corner or a junction whole, its corner at (x, y)
local function Block(self, name, x, y)
	local d = self.d
	local p = d.parts[name]
	local t = Tex(self, name, 2, self.file)
	t:SetTexCoord(p[1] / d.atlas[1], p[3] / d.atlas[1], p[2] / d.atlas[2], p[4] / d.atlas[2])
	Put(self, t, x, y, x + (p[3] - p[1]) * self.px, y + (p[4] - p[2]) * self.px)
end

-- one copy of a strip: its part from `a` to `b` along it (shares of its length; a past b: turned over), over
-- s0 .. s1 along the frame, its other way from c0 to c1 (down: a column, x = c)
local function Copy(self, key, p, a, b, s0, s1, c0, c1, down, rows)
	local d = self.d
	local aw, ah = d.atlas[1], d.atlas[2]
	local t = Tex(self, key, 1, self.file)
	if down then
		local v0, v1 = p[2] + (p[4] - p[2]) * a, p[2] + (p[4] - p[2]) * b
		t:SetTexCoord(p[1] / aw, p[3] / aw, v0 / ah, v1 / ah)
		Put(self, t, c0, s0, c1, s1)
	else
		local u0, u1 = p[1] + (p[3] - p[1]) * a, p[1] + (p[3] - p[1]) * b
		t:SetTexCoord(u0 / aw, u1 / aw, p[2] / ah, (rows and (p[2] + rows) or p[4]) / ah)
		Put(self, t, s0, c0, s1, c1)
	end
end

-- a side between two blocks: the strip `name` over s0 .. s1 along the frame (x across, y down), its other edge at
-- `c` (its painted depth from there). Near its painted length the strip once; longer, the strip and its end back and
-- forth; much shorter, its first part out and back
local function Run(self, name, s0, s1, c, down)
	local p = self.d.parts[name]
	local px = self.px
	local len = (down and (p[4] - p[2]) or (p[3] - p[1])) * px
	local c1 = c + (down and (p[3] - p[1]) or (p[4] - p[2])) * px
	local run = s1 - s0
	if run <= 0 then
		return
	end
	if self.d.exact then
		-- (a rope: at the painted density only -- the strip as far as the side runs, then back and forth turned over)
		local at, i, forth = s0, 0, true
		while at < s1 - 0.01 do
			local leg = math.min(len, s1 - at)
			local share = leg / len
			local key = i == 0 and name or Sub(name, i)
			if forth then
				Copy(self, key, p, 0, share, at, at + leg, c, c1, down)
			else
				Copy(self, key, p, 1, 1 - share, at, at + leg, c, c1, down)
			end
			at, i, forth = at + leg, i + 1, not forth
		end
		return
	end
	if run < len * SQUEEZE then
		local half = run / 2
		local share = half / len
		Copy(self, name, p, 0, share, s0, s0 + half, c, c1, down)
		Copy(self, Sub(name, 1), p, share, 0, s0 + half, s1, c, c1, down)
	elseif run <= len * STRETCH then
		Copy(self, name, p, 0, 1, s0, s1, c, c1, down)
	else
		local trips = math.ceil((run - len) / (2 * len))
		local way = (run - len) / (2 * trips)
		local share = 1 - way / len
		Copy(self, name, p, 0, 1, s0, s0 + len, c, c1, down)
		local at = s0 + len
		for i = 1, trips do
			Copy(self, Sub(name, 2 * i - 1), p, 1, share, at, at + way, c, c1, down)
			Copy(self, Sub(name, 2 * i), p, share, 1, at + way, at + 2 * way, c, c1, down)
			at = at + 2 * way
		end
	end
end

-- a surface: its file one copy after the other turned over, a copy uw x uh units, over the box (wrapV "CLAMP":
-- one copy down, its file's whole height)
local function Tile(self, tile, key, x0, y0, x1, y1, uw, uh, wrapV)
	if x1 <= x0 or y1 <= y0 then
		return
	end
	local t = Tex(self, key, 0, self.media .. tile.file, "MIRROR", wrapV or "MIRROR")
	t:SetTexCoord(0, (x1 - x0) / uw, 0, wrapV and 1 or (y1 - y0) / uh)
	Put(self, t, x0, y0, x1, y1)
end

-- A surface that is ONE painting (ChatGPT's own page for the chat; the user, 2026-12-08, of the page built from a
-- sample of the paper tiled with the shaded edge in strips, its join a rectangle on the page in the game:
-- "customizing the parchment yourself instead of just using ChatGPT to make you one for the Chat"): laid whole over
-- the box -- its corners and its edges as painted, at the painting's own density, and its even middle alone running
-- wider or taller with the box. Nine regions of the one file, cut where they touch: no join, and the painting itself
-- on a chat of the usual size.
local WHOLE = { keys = { "sheet1", "sheet2", "sheet3", "sheet4", "sheet5", "sheet6", "sheet7", "sheet8", "sheet9" },
	cell = { { 1, 1 }, { 2, 1 }, { 3, 1 }, { 1, 2 }, { 2, 2 }, { 3, 2 }, { 1, 3 }, { 2, 3 }, { 3, 3 } },
	xs = {}, ys = {}, us = {}, vs = {} }
local function Whole(self, s, x0, y0, x1, y1, px)
	if x1 <= x0 or y1 <= y0 then
		return
	end
	local b, aw, ah, m = s.box, s.atlas[1], s.atlas[2], s.margin
	px = px or s.px or self.px
	-- (a box under two corners a side: the corners as much smaller, the painting still whole; s.share: a corner at
	-- most that share of the box -- the even middle squeezed into a few px shows as a line)
	local share = s.share or 0.5
	local mx, my = math.min(m * px, (x1 - x0) * share), math.min(m * px, (y1 - y0) * share)
	local xs, ys, us, vs = WHOLE.xs, WHOLE.ys, WHOLE.us, WHOLE.vs
	xs[1], xs[2], xs[3], xs[4] = x0, x0 + mx, x1 - mx, x1
	ys[1], ys[2], ys[3], ys[4] = y0, y0 + my, y1 - my, y1
	us[1], us[2], us[3], us[4] = b[1] / aw, (b[1] + m) / aw, (b[3] - m) / aw, b[3] / aw
	vs[1], vs[2], vs[3], vs[4] = b[2] / ah, (b[2] + m) / ah, (b[4] - m) / ah, b[4] / ah
	local file = self.media .. s.file
	for i = 1, 9 do
		local c = WHOLE.cell[i]
		local t = Tex(self, WHOLE.keys[i], 0, file)
		t:SetTexCoord(us[c[1]], us[c[1] + 1], vs[c[2]], vs[c[2] + 1])
		Put(self, t, xs[c[1]], ys[c[2]], xs[c[1] + 1], ys[c[2] + 1])
	end
end

local function Size(rect)
	local w, h = Number(rect:GetWidth()) or 0, Number(rect:GetHeight()) or 0
	if w < 1 or h < 1 then
		return nil
	end
	return w, h
end

function Frame:Chat(rect, which, o)
	local d = DATA.frames[which] or DATA.frames.page
	local w, h = Size(rect)
	if not w then
		return nil
	end
	local L, S, T = d.lines, d.size, d.tiles
	local inset = o.inset or 0
	local g = math.max(0, o.gap or 0)
	local outL = L.band_x * PX - (o.tabX or 0)
	local outT = L.paper_t * PX - inset
	local outR = (S[1] - L.paper_r) * PX - inset
	local outB = (S[2] - L.band_y) * PX - (o.rowY or 0)
	Begin(self, rect, d, outL, outT)
	local FW, FH = w + outL + outR, h + outT + outB
	-- (a line of the painting's right or lower part: its px from the painting's corner, where the frame has it)
	local rx, by = FW - S[1] * PX, FH - S[2] * PX
	local split, block, top = L.split * PX, L.block * PX + g, L.top * PX
	local right, low, foot = rx + L.right * PX, by + L.low * PX, by + L.foot * PX
	local rimX, railR = L.rim_x * PX + g, rx + L.rail_r * PX
	local P = d.parts
	-- the surfaces: the stone down the left band, the foot band under the page, the page
	Tile(self, T.stone, "stone", L.rail_l * PX, L.rail_t * PX, rimX, by + L.rail_b * PX, T.stone.w, T.stone.h)
	Tile(self, T.foot, "foot", rimX, by + L.foot_t * PX, railR, by + L.foot_t * PX + T.foot.h, T.foot.w, T.foot.h,
		"CLAMP")
	if T.sheet then
		-- (the page ChatGPT's own painting, whole: from a little under the frame's edge at the page, all round)
		Whole(self, T.sheet, L.page_l * PX + g, L.page_t * PX, rx + L.page_r * PX, by + L.page_b * PX)
	else
		Tile(self, T.page, T.page.file, rimX, L.rail_t * PX, railR, by + L.rim_y * PX, T.page.units, T.page.units)
	end
	-- the sides
	Run(self, "top", block - E, right + E, 0)
	Run(self, "inner_h", block - E, right + E, by + P.inner_h[6] * PX)
	Run(self, "bottom", split - E, right + E, by + P.bottom[6] * PX)
	Run(self, "left", top - E, foot + E, 0, true)
	Run(self, "inner_v", top - E, low + E, P.inner_v[5] * PX + g, true)
	Run(self, "right", top - E, low + E, rx + P.right[5] * PX, true)
	-- (the top rail where the band is cut for a wider rail of tabs: its own rows, at the painted density, under the
	-- two blocks' faded edges and across what lies between them)
	do
		local p = P.top
		local rows = L.rail_t + 1
		local a, b = split - E, split + g + E
		local share = math.min(1, (b - a) / ((p[3] - p[1]) * PX))
		Copy(self, "gap", p, 0, share, a, b, 0, rows * PX, false, rows)
	end
	-- the corners and the junctions
	Block(self, "tl", 0, 0)
	Block(self, "t", split + g, 0)
	Block(self, "tr", right, 0)
	Block(self, "bl", 0, foot)
	Block(self, "ic", split + g, low)
	Block(self, "br", right, low)
	End(self)
	local m = self.m
	m.outL, m.outT, m.outR, m.outB = outL, outT, outR, outB
	m.paperL, m.paperT = L.paper_l * PX + g - outL, inset
	m.paperR, m.paperB = inset, (S[2] - L.paper_b) * PX - outB
	m.rimX, m.rimY = rimX - outL, (S[2] - L.rim_y) * PX - outB
	return m
end

function Frame:Whisper(rect, o)
	local d = DATA.frames.whisper
	local w, h = Size(rect)
	if not w then
		return nil
	end
	local L, S, T = d.lines, d.size, d.tiles
	local inset = o.inset or 0
	local outL = o.outL or (L.rail_l * PX - inset)
	local outT = L.band_y * PX - (o.titleY or 0)
	local outR = o.outR or ((S[1] - L.rail_r) * PX - inset)
	local outB = (S[2] - L.rail_b) * PX - inset
	Begin(self, rect, d, outL, outT)
	local FW, FH = w + outL + outR, h + outT + outB
	local rx, by = FW - S[1] * PX, FH - S[2] * PX
	local block, top = L.block * PX, L.top * PX
	local right, low = rx + L.right * PX, by + L.low * PX
	local P = d.parts
	Tile(self, T.page, T.page.file, L.rail_l * PX, L.line_y * PX, rx + L.rail_r * PX, by + L.rail_b * PX,
		T.page.units, T.page.units)
	Run(self, "top", block - E, right + E, 0)
	Run(self, "bottom", block - E, right + E, by + P.bottom[6] * PX)
	Run(self, "left", top - E, low + E, 0, true)
	Run(self, "right", top - E, low + E, rx + P.right[5] * PX, true)
	Block(self, "tl", 0, 0)
	Block(self, "tr", right, 0)
	Block(self, "bl", 0, low)
	Block(self, "br", right, low)
	End(self)
	local m = self.m
	m.outL, m.outT, m.outR, m.outB = outL, outT, outR, outB
	m.line = L.line_y * PX - outT
	m.body = L.body_t * PX - outT
	m.railL, m.railR = L.rail_l * PX - outL, (S[1] - L.rail_r) * PX - outR
	return m
end

-- a side of a plain panel between its two blocks: the strip from under one block's faded end to under the other's;
-- where the blocks lie over each other, across their middle (the rope whole under the two faded ends)
local function Side(self, name, far, c, down)
	local d = self.d
	local b, e = d.block * self.px, d.feather * self.px
	local s0, s1 = b - e, far - b + e
	if s1 - s0 < 2 * e then
		local mid = far / 2
		s0, s1 = mid - e, mid + e
	end
	Run(self, name, s0, s1, c, down)
end

function Frame:Panel(rect, d, x, y, w, h)
	w, h = Number(w), Number(h)
	if not (w and h) or w < 1 or h < 1 then
		return nil
	end
	-- (a box under two knots a side: the rope as much smaller)
	local keep = (d.knot - d.out) * d.px
	local k = math.min(1, w / (2 * keep), h / (2 * keep))
	local px = d.px * k
	local out = d.out * px
	Begin(self, rect, d, out - x, out - y)
	self.px = px
	local FW, FH = w + 2 * out, h + 2 * out
	local s = d.sheet
	if s then
		local ins = s.inset * k
		Whole(self, s, out + ins, out + ins, FW - out - ins, FH - out - ins, s.px * k)
	end
	local P = d.parts
	local block = d.block * px
	Side(self, "top", FW, 0)
	Side(self, "bottom", FW, FH - (P.bottom[4] - P.bottom[2]) * px)
	Side(self, "left", FH, 0, true)
	Side(self, "right", FH, FW - (P.right[3] - P.right[1]) * px, true)
	Block(self, "tl", 0, 0)
	Block(self, "tr", FW - block, 0)
	Block(self, "bl", 0, FH - block)
	Block(self, "br", FW - block, FH - block)
	End(self)
	return self.m
end

function Frame:Sheet(rect, s, x, y, w, h)
	w, h = Number(w), Number(h)
	if not (w and h) or w < 1 or h < 1 then
		return nil
	end
	Begin(self, rect, s, -x, -y)
	Whole(self, s, 0, 0, w, h)
	End(self)
	return self.m
end

function Frame:Hide()
	if self.laid then
		self.laid = false
		for _, t in pairs(self.tex) do
			t:Hide()
		end
	end
end

function Frame:SetAlpha(a)
	if a ~= self.alpha then
		self.alpha = a
		for _, t in pairs(self.tex) do
			t:SetAlpha(a)
		end
	end
end

function BC.Frame(host, layer, base, media)
	return setmetatable({ host = host, layer = layer or "BORDER", base = base or 0, tex = {}, used = {}, m = {},
		alpha = 1, laid = false, media = media or MEDIA, px = PX }, Frame)
end

--------------------------------------------------------------------------------
-- A part cut in nine: its corners whole at their painted size, its sides and middle between them
--------------------------------------------------------------------------------
local Nine = {}
Nine.__index = Nine
-- (each region's column and row of the part: 1 the first margin, 2 the middle, 3 the last)
local CELL = { { 1, 1 }, { 2, 1 }, { 3, 1 }, { 1, 2 }, { 2, 2 }, { 3, 2 }, { 1, 3 }, { 2, 3 }, { 3, 3 } }

function Nine:Lay(rel, name, l, t, r, b)
	local p, file, aw, ah = BH.Piece(name)
	if not p then
		return false
	end
	l, t, r, b = l or 0, t or 0, r or 0, b or 0
	if self.name ~= name then
		self.name = name
		local mg = p[7]
		local xs, ys = self.xs, self.ys
		xs[1], xs[2], xs[3], xs[4] = p[1], p[1] + mg, p[3] - mg, p[3]
		ys[1], ys[2], ys[3], ys[4] = p[2], p[2] + mg, p[4] - mg, p[4]
		for i = 1, 9 do
			local c = CELL[i]
			self[i]:SetTexture(file)
			self[i]:SetTexCoord(xs[c[1]] / aw, xs[c[1] + 1] / aw, ys[c[2]] / ah, ys[c[2] + 1] / ah)
		end
		self.m = mg * p[5] / (p[3] - p[1])   -- (a margin in units: the part's own units a px)
	end
	if self.rel ~= rel or self.l ~= l or self.t ~= t or self.r ~= r or self.b ~= b then
		self.rel, self.l, self.t, self.r, self.b = rel, l, t, r, b
		local m = self.m
		local q = self
		for i = 1, 9 do
			q[i]:ClearAllPoints()
		end
		q[1]:SetPoint("TOPLEFT", rel, "TOPLEFT", -l, t)
		q[3]:SetPoint("TOPRIGHT", rel, "TOPRIGHT", r, t)
		q[7]:SetPoint("BOTTOMLEFT", rel, "BOTTOMLEFT", -l, -b)
		q[9]:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", r, -b)
		q[1]:SetSize(m, m)
		q[3]:SetSize(m, m)
		q[7]:SetSize(m, m)
		q[9]:SetSize(m, m)
		q[2]:SetPoint("TOPLEFT", q[1], "TOPRIGHT", 0, 0)
		q[2]:SetPoint("BOTTOMRIGHT", q[3], "BOTTOMLEFT", 0, 0)
		q[8]:SetPoint("TOPLEFT", q[7], "TOPRIGHT", 0, 0)
		q[8]:SetPoint("BOTTOMRIGHT", q[9], "BOTTOMLEFT", 0, 0)
		q[4]:SetPoint("TOPLEFT", q[1], "BOTTOMLEFT", 0, 0)
		q[4]:SetPoint("BOTTOMRIGHT", q[7], "TOPRIGHT", 0, 0)
		q[6]:SetPoint("TOPLEFT", q[3], "BOTTOMLEFT", 0, 0)
		q[6]:SetPoint("BOTTOMRIGHT", q[9], "TOPRIGHT", 0, 0)
		q[5]:SetPoint("TOPLEFT", q[1], "BOTTOMRIGHT", 0, 0)
		q[5]:SetPoint("BOTTOMRIGHT", q[9], "TOPLEFT", 0, 0)
	end
	return true
end

function Nine:SetShown(on)
	on = on and true or false
	if self.shown ~= on then
		self.shown = on
		for i = 1, 9 do
			self[i]:SetShown(on)
		end
	end
end

function Nine:SetAlpha(a)
	for i = 1, 9 do
		self[i]:SetAlpha(a)
	end
end

function BC.Nine(host, layer, sub)
	local n = setmetatable({ xs = {}, ys = {}, shown = true }, Nine)
	for i = 1, 9 do
		n[i] = host:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
	end
	return n
end

--------------------------------------------------------------------------------
-- A part stored lying (its length across the file): drawn standing, its file's left end on top
--------------------------------------------------------------------------------
local function Stand(tex, file, x0, x1, y0, y1)
	tex:SetTexture(file)
	-- (the corners: upper left, lower left, upper right, lower right)
	tex:SetTexCoord(x0, y0, x1, y0, x0, y1, x1, y1)
end

function BC.Upright(tex, name)
	local p, file, aw, ah = BH.Piece(name)
	if not p then
		return false
	end
	Stand(tex, file, p[1] / aw, p[3] / aw, p[2] / ah, p[4] / ah)
	return true
end

function BC.Three(host, layer, sub)
	return BH.NewThree(host, layer or "ARTWORK", sub or 0)
end

-- a lying part cut in three, standing down rel: w units wide, its two ends whole at that width
function BC.LayUp(g, name, rel, w)
	local p, file, aw, ah = BH.Piece(name)
	if not p then
		return false
	end
	local k = w / (p[4] - p[2])        -- (units a px: the part's depth is its width, standing)
	local a, b = p[7], p[8]
	local y0, y1 = p[2] / ah, p[4] / ah
	local top, mid, foot = g[1], g[2], g[3]
	Stand(top, file, p[1] / aw, (p[1] + a) / aw, y0, y1)
	Stand(mid, file, (p[1] + a) / aw, (p[3] - b) / aw, y0, y1)
	Stand(foot, file, (p[3] - b) / aw, p[3] / aw, y0, y1)
	top:ClearAllPoints()
	top:SetPoint("TOP", rel, "TOP", 0, 0)
	top:SetSize(w, a * k)
	foot:ClearAllPoints()
	foot:SetPoint("BOTTOM", rel, "BOTTOM", 0, 0)
	foot:SetSize(w, b * k)
	mid:ClearAllPoints()
	mid:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
	mid:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", 0, 0)
	return true
end
