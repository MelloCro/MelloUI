--------------------------------------------------------------------------------
-- MelloUI Book: the page turn (2.1.116; docs/plans/book-pageturn.md)
--
-- The user, 2026-12-05: "when all is finished, the page scrolling animation"; of the motion sketch
-- (Workspace/BuildData/output/book_pageturn_sketch) the picks "A, 2, I" and of the sounds "T2, R3":
--   A    the leaf curls: it lifts at its outer corner, bends as it rises and lays over the spine
--   2    a jump past other bookmarks riffles a leaf per bookmark skipped, up to three
--   I    a ribbon inside a window turns the same way (one leaf)
--   T2   a leaf's sound: a recorded page turn, its slap on the leaf's landing (Core's "book_turn")
--   R3   a far jump's: the same turn once per leaf, each slap on its leaf's landing ("book_riffle2" / "book_riffle3")
--
-- How it draws (the sketch's own, which drew with the same strips): the game cannot take a picture of a frame, so the
-- paper is the painting itself. At the click the new painting and the new page are laid at once (Book.SetPage, as
-- before); over them, on a frame of the book's own above every page's parts:
--   the cover   the old painting's far page, until the first leaf lands on it
--   the leaf    24 strips of a painting, each a texture whose corners are moved (SetVertexOffset, two triangles):
--               its front the old painting's turning page, its back the new painting's far page (it lands as the exact
--               picture), each strip shaded by its angle; a riffle's leaves after the first wear the new painting's
--               bare paper; the landed leaf fades in 0.1 s over the new page's words
--   shadows     at the leaf's tip on the page under it, and in the gutter
--   the words   the old page's own frame stays shown above it all for 0.12 s, fading (out of a fight, and a page whose
--               holder holds no secure frame); a ribbon's view inside a page has no frame of its own: its words go at
--               the click
--   the stone   the stone alcove (Character, Collections) never turns: a leaf whose face or back would be the alcove
--               wears the page's plain parchment (the painting's other page), the alcove fading into it as it lifts or
--               out of it as it lands
-- Driven by MelloUI.Anim (one short drive, nothing idle; made on the first turn). Reduce Motion, or the switch off
-- (Animations, Bars & Windows: Book.pageTurn): the page changes at once with the plain click, as before.
--
--   Book.Leaf.Wanted()            a turn would play now
--   Book.Leaf.Hold(frame)         the old page's frame kept above the leaf while its words fade (true: held)
--   Book.Leaf.Page(old, page)     a page turned: its direction by the bookmarks' order (the ribbons' in a window)
--   Book.Leaf.View(page, dir)     a ribbon's view turned inside the shown page (dir 1 forward, -1 back)
--   Book.Leaf.Direction(was, now, order)   which way a view turned: 1 or -1 (Book.TurnView's, in Book.lua)
--   Book.Leaf.Land()              a turn under way ended at once (the book closed, another turn)
--   /run MelloUI.Book.Leaf.Dump()
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Turn)")
local Book = MelloUI.Book
local Anim = MelloUI.Anim
local sin, cos, abs, min, max, pi = math.sin, math.cos, math.abs, math.min, math.max, math.pi
local type, ipairs, pcall = type, ipairs, pcall

local Leaf = {}
Book.Leaf = Leaf

-- the painting's measure (Book.lua's): picture px, its canvas, units a picture px
local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local PIC_W, PIC_H, CANVAS_W, CANVAS_H = 1469, 1002, 2048, 1024

-- the two pages in picture px (the sketch's, measured on its captures: capture px / 0.93842): e the spine's edge, o the
-- way out from it, w the width, y0 / y1 the top and foot, x0 / x1 the page's own left and right
local L = { e = 682.0, o = -1, w = 590.4, y0 = 223.8, y1 = 922.8, x0 = 91.6, x1 = 682.0 }
local R = { e = 720.4, o = 1, w = 575.4, y0 = 211.0, y1 = 925.0, x0 = 720.4, x1 = 1295.8 }
local HX, GAP, CY, FOCAL = 701.2, 19.2, 568.0, 4475.6   -- the spine's middle, its half width, the eye's height, distance
local N = 24                                            -- strips a leaf
local CURL = 1.1                                        -- pick A: the bend toward the outer edge, 1.1 sin(pi p)

local T = {
	LIFT = 0.03,    -- s from the click to the first leaf lifting
	TURN = 0.42,    -- a leaf's turn
	RIFF = 0.36,    -- a riffle's leaf
	STAG = 0.075,   -- between a riffle's leaves
	LAND = 0.1,     -- the landed leaf's fade
	INK = 0.12,     -- the old page's words fading
	MOST = 3,       -- leaves at most
	LEVEL = 200,    -- the overlay over the book's own level: above every page's parts
}
Leaf.T = T

-- the paintings whose left page is the stone alcove (the leaf wears the other page's parchment there)
local STONE = { character = true, collections = true, collections_stage = true }

-- the overlay's draw order (OVERLAY sublevels): the covers, the flat leaves, the shadows, the moving leaves, the
-- alcove fading over them
local SUB = { cover = -7, landed = -6, waiting = -5, shadow = -4, moving = -2, stone = 3 }

-- the sound by the leaves turned (pick T2: one page; R3: the riffle of two or three)
local SOUND = { "book_turn", "book_riffle2", "book_riffle3" }

local frame, cover, stone, gutter
local leaves, tips = {}, {}
local job
local inkShade, clearShade   -- the shadows' gradient ends (QuestInk's title ink: the sketch's brown shade)

local function Clamp(v, a, b)
	return v < a and a or (v > b and b or v)
end

local function Ease(p)
	if p < 0.5 then
		return 4 * p * p * p
	end
	local q = -2 * p + 2
	return 1 - q * q * q / 2
end

local function Smooth(p)
	return p * p * (3 - 2 * p)
end

local function On()
	local M = Book.M
	return not (M and M.db and M.db.pageTurn == false)
end

function Leaf.Wanted()
	if Anim.reduceMotion then
		return false
	end
	if not (Leaf.force or On()) then
		return false
	end
	local f = Book.frame
	return f ~= nil and f:IsShown() and Book.shell ~= nil
end

--------------------------------------------------------------------------------
-- the overlay, made on the first turn
--------------------------------------------------------------------------------

local function Units(px)
	return px * Book.K
end

-- a texture over the whole book whose corners are moved where they are drawn (its rect the book's, so nothing culls it)
local function Sheet(parent, sub)
	local t = parent:CreateTexture(nil, "OVERLAY", nil, sub)
	t:SetAllPoints(parent)
	if t.SetSnapToPixelGrid then
		t:SetSnapToPixelGrid(false)
		t:SetTexelSnappingBias(0)
	end
	t:Hide()
	return t
end

local function Region(parent, sub)
	local t = parent:CreateTexture(nil, "OVERLAY", nil, sub)
	if t.SetSnapToPixelGrid then
		t:SetSnapToPixelGrid(false)
		t:SetTexelSnappingBias(0)
	end
	t:Hide()
	return t
end

local function Build()
	if frame then
		return frame
	end
	local book = Book.frame
	frame = CreateFrame("Frame", nil, book)
	frame:SetAllPoints(book)
	frame:SetFrameLevel(book:GetFrameLevel() + T.LEVEL)
	frame:Hide()
	cover = Region(frame, SUB.cover)
	stone = Region(frame, SUB.stone)
	local ink = MelloUI.QuestInk and MelloUI.QuestInk.INK and MelloUI.QuestInk.INK.title
	if ink and CreateColor then
		inkShade = CreateColor(ink[1], ink[2], ink[3], 1)
		clearShade = CreateColor(ink[1], ink[2], ink[3], 0)
	end
	gutter = {}
	for i = 1, 2 do
		local g = Region(frame, SUB.shadow)
		g:SetTexture("Interface\\Buttons\\WHITE8X8")
		gutter[i] = g
	end
	for j = 1, T.MOST do
		local lf = { strips = {}, file = {}, face = {}, sub = nil }
		for i = 1, N do
			lf.strips[i] = Sheet(frame, SUB.moving)
		end
		leaves[j] = lf
		local tip = Region(frame, SUB.shadow)
		tip:SetTexture("Interface\\Buttons\\WHITE8X8")
		tips[j] = tip
	end
	-- (the book closed or moved on mid-turn: the turn landed)
	Perf.HookScript(book, "OnHide", function()
		Leaf.Land()
	end)
	return frame
end

-- a region over a part of a painting: its rect on the book and its crop of the canvas
local function Crop(t, art, P, x0, x1)
	local file = MEDIA .. art .. ".tga"
	if t.file ~= file then
		t.file = file
		t:SetTexture(file)
	end
	x0, x1 = x0 or P.x0, x1 or P.x1
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", frame, "TOPLEFT", Units(x0), -Units(P.y0))
	t:SetSize(Units(x1 - x0), Units(P.y1 - P.y0))
	t:SetTexCoord(x0 / CANVAS_W, x1 / CANVAS_W, P.y0 / CANVAS_H, P.y1 / CANVAS_H)
end

--------------------------------------------------------------------------------
-- a leaf's pose at its progress p: its points along the leaf (the sketch's walk: each strip set at its own angle from
-- the one before, seen from FOCAL with a weak perspective), its top and foot at each
--------------------------------------------------------------------------------

local PX, TOP, BOT, MID = {}, {}, {}, {}

local function Pose(p, S, E)
	local base = pi * Ease(p)
	local kap = CURL * sin(pi * p)
	local k = Smooth(Clamp(base / pi, 0, 1))
	local wt = S.w + (E.w - S.w) * k
	local sg = S == R and 1 or -1
	local a0 = Clamp(base + kap * (0 - 0.55), 0, pi)
	local x, z = cos(a0) * GAP, sin(a0) * GAP
	for i = 0, N do
		if i > 0 then
			local t = Clamp(base + kap * (((i - 0.5) / N) ^ 1.6 - 0.55), 0, pi)
			MID[i] = t
			x = x + cos(t) * wt / N
			z = z + sin(t) * wt / N
		end
		local u = i / N
		local th = Clamp(base + kap * (u ^ 1.6 - 0.55), 0, pi)
		local f = FOCAL / (FOCAL - z)
		local kk = Smooth(th / pi)
		local y0 = S.y0 + (E.y0 - S.y0) * kk
		local y1 = S.y1 + (E.y1 - S.y1) * kk
		local lift = kap / CURL * u * u
		PX[i] = HX + sg * x * f
		TOP[i] = CY + (y0 - CY) * f + 0.012 * (y1 - y0) * lift
		BOT[i] = CY + (y1 - CY) * f - 0.06 * (y1 - y0) * lift
	end
	return base
end

-- a strip's face: its painting and its crop (front: the turning page S of `art`; back: the far page E), set only when it
-- changes; a stone page's face the same painting's other page (its plain parchment, mirrored at the spine)
local function Face(lf, i, art, P, aLeft)
	local key = art
	if STONE[art] and P == L then
		P = R
		key = art .. "/other"
	end
	local face = (aLeft and "l" or "r") .. (P == L and "L" or "R") .. key
	if lf.face[i] == face then
		return
	end
	lf.face[i] = face
	local t = lf.strips[i]
	local file = MEDIA .. art .. ".tga"
	if lf.file[i] ~= file then
		lf.file[i] = file
		t:SetTexture(file)
	end
	local ua, ub = (i - 1) / N, i / N
	local sa, sb = (P.e + P.o * ua * P.w) / CANVAS_W, (P.e + P.o * ub * P.w) / CANVAS_W
	local v0, v1 = P.y0 / CANVAS_H, P.y1 / CANVAS_H
	if aLeft then
		t:SetTexCoord(sa, v0, sa, v1, sb, v0, sb, v1)
	else
		t:SetTexCoord(sb, v0, sb, v1, sa, v0, sa, v1)
	end
end

-- a point of the pose as a corner's offset (units, y up) from the book's corner it belongs to
local function Corner(t, vertex, x, y, w, h)
	local ox, oy = Units(x), -Units(y)
	if vertex == 3 or vertex == 4 then
		ox = ox - w
	end
	if vertex == 2 or vertex == 4 then
		oy = oy + h
	end
	t:SetVertexOffset(vertex, ox, oy)
end

local function SetSub(lf, sub)
	if lf.sub ~= sub then
		lf.sub = sub
		for i = 1, N do
			lf.strips[i]:SetDrawLayer("OVERLAY", sub)
		end
	end
end

-- leaf j laid at progress p: front `front` (a painting), back `back`, alpha `alpha`
local function Lay(lf, p, S, E, front, back, alpha, sub)
	Pose(p, S, E)
	SetSub(lf, sub)
	local w, h = Units(PIC_W), Units(PIC_H)
	local sg = S == R and 1 or -1
	for i = 1, N do
		local t = lf.strips[i]
		local th = MID[i]
		local isFront = th < pi / 2
		local aLeft = isFront == (sg > 0)
		if isFront then
			Face(lf, i, front, S, aLeft)
		else
			Face(lf, i, back, E, aLeft)
		end
		local a, b = i - 1, i
		if not aLeft then
			a, b = i, i - 1
		end
		Corner(t, 1, PX[a], TOP[a], w, h)
		Corner(t, 2, PX[a], BOT[a], w, h)
		Corner(t, 3, PX[b], TOP[b], w, h)
		Corner(t, 4, PX[b], BOT[b], w, h)
		local shade = 0.6 + 0.4 * abs(cos(th))
		t:SetVertexColor(shade, shade, shade)
		t:SetAlpha(alpha)
		t:Show()
	end
end

local function HideLeaf(lf)
	for i = 1, N do
		lf.strips[i]:Hide()
	end
end

-- a horizontal shade from x0 (alpha a0) to x1 (alpha a1), rows y0 .. y1, in picture px
local function Shade(t, x0, x1, a0, a1, y0, y1)
	if x1 < x0 then
		x0, x1, a0, a1 = x1, x0, a1, a0
	end
	if x1 - x0 < 1 or max(a0, a1) <= 0.005 or not inkShade then
		t:Hide()
		return
	end
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", frame, "TOPLEFT", Units(x0), -Units(y0))
	t:SetSize(Units(x1 - x0), Units(y1 - y0))
	inkShade:SetRGBA(inkShade.r, inkShade.g, inkShade.b, a0)
	clearShade:SetRGBA(clearShade.r, clearShade.g, clearShade.b, a1)
	t:SetGradient("HORIZONTAL", inkShade, clearShade)
	t:Show()
end

-- the shadow a moving leaf casts at its tip on the page under it (cut to that page)
local function Tip(t, p, S, E)
	local base = Pose(p, S, E)
	local x = PX[N]
	local th = Clamp(base + CURL * sin(pi * p) * (1 - 0.55), 0, pi)
	local s = sin(min(th, pi - th))
	local side, dir = x > HX and R or L, x > HX and 1 or -1
	local w, a = 20 + 110 * s, 0.42 * s
	local x1 = x + dir * w
	local c0, c1 = Clamp(x, side.x0, side.x1), Clamp(x1, side.x0, side.x1)
	local a0 = a * (1 - abs(c0 - x) / w)
	local a1 = a * (1 - abs(c1 - x) / w)
	Shade(t, c0, c1, a0, a1, side.y0, side.y1)
	return base
end

--------------------------------------------------------------------------------
-- a turn: its plan and its frames
--------------------------------------------------------------------------------

local PR, ORDER = {}, {}

local function Frame(t)
	local A = job
	local S, E = A.dir > 0 and R or L, A.dir > 0 and L or R
	for j = 1, A.k do
		PR[j] = Clamp((t - T.LIFT - (j - 1) * A.st) / A.dur, 0, 1)
	end
	-- the cover: the old painting's far page until the first leaf lands
	cover:SetShown(PR[1] < 1)
	-- the alcove the turning page bore, fading as the parchment leaf lifts from it
	if A.stoneFront then
		local a = 1 - Clamp(t / T.INK, 0, 1)
		stone:SetAlpha(a)
		stone:SetShown(a > 0)
	end
	local landed, waiting = 0, 0
	for j = 1, A.k do
		if PR[j] >= 1 then
			landed = j
		end
		if PR[j] <= 0 and waiting == 0 then
			waiting = j
		end
	end
	local fade = 1 - Clamp((t - A.land) / T.LAND, 0, 1)
	local n = 0
	local gut = 0
	for j = 1, A.k do
		local lf, p = leaves[j], PR[j]
		local front = j == 1 and A.from or A.to
		if j == landed then
			if fade > 0 then
				Lay(lf, 1, S, E, front, A.to, fade, SUB.landed)
			else
				HideLeaf(lf)
			end
			tips[j]:Hide()
		elseif j == waiting then
			Lay(lf, 0, S, E, front, A.to, 1, SUB.waiting)
			tips[j]:Hide()
		elseif p > 0 and p < 1 then
			local base = Tip(tips[j], p, S, E)
			gut = 1 - (1 - gut) * (1 - 0.3 * sin(base))
			n = n + 1
			ORDER[n] = j
		else
			HideLeaf(lf)
			tips[j]:Hide()
		end
	end
	-- the gutter's shade on both sides of the spine while leaves move
	local top, foot = min(L.y0, R.y0), max(L.y1, R.y1)
	Shade(gutter[1], HX, HX + 70, gut, 0, top, foot)
	Shade(gutter[2], HX, HX - 70, gut, 0, top, foot)
	-- the moving leaves: those past half first (the first-turned lowest), then the rest (the last-turned lowest)
	local sub = SUB.moving
	for pass = 1, 2 do
		local from, to, step = 1, n, 1
		if pass == 2 then
			from, to, step = n, 1, -1
		end
		for o = from, to, step do
			local j = ORDER[o]
			local past = Ease(PR[j]) >= 0.5
			if past == (pass == 1) then
				Lay(leaves[j], PR[j], S, E, j == 1 and A.from or A.to, A.to, 1, sub)
				sub = sub + 1
			end
		end
	end
	-- the old page's words over it all, fading
	local held = A.held
	if held then
		local a = 1 - Clamp(t / T.INK, 0, 1)
		if a > 0 then
			held:SetAlpha(a)
		else
			A.held = nil
			Leaf.Release(held, A.heldLevel)
		end
	end
end

local function Step(_, share)
	if job then
		Frame(share * job.total)
	end
end

local function Done()
	local A = job
	job = nil
	Leaf.force = nil
	if A and A.held then
		Leaf.Release(A.held, A.heldLevel)
	end
	if frame then
		frame:Hide()
		cover:Hide()
		stone:Hide()
		gutter[1]:Hide()
		gutter[2]:Hide()
		for j = 1, T.MOST do
			HideLeaf(leaves[j])
			tips[j]:Hide()
		end
	end
end

function Leaf.Land()
	if job and frame then
		Anim:Stop(frame, "drive")
		Done()
	end
	Leaf.pendingHold = nil
end

-- the old page's frame kept shown over the leaf while its words fade: raised above the overlay (its parts with it), out
-- of a fight and only a frame that holds nothing secure (a protected one the game would not let MelloUI hide later)
function Leaf.Hold(holder)
	Leaf.pendingHold = nil
	if not (holder and Leaf.Wanted()) or InCombatLockdown() then
		return false
	end
	local ok, protected = pcall(holder.IsProtected, holder)
	if not ok or protected then
		return false
	end
	local f = Build()
	-- (its level kept over the book's: the book raised meanwhile, it goes back to its place over the book)
	Leaf.pendingHold = { holder = holder, level = holder:GetFrameLevel() - Book.frame:GetFrameLevel() }
	holder:SetFrameLevel(f:GetFrameLevel() + 2)
	holder:SetAlpha(1)
	return true
end

-- a held frame let go: hidden (unless the book turned back onto it meanwhile), its alpha and level over the book's
-- as they were
function Leaf.Release(holder, level)
	local page = Book.page
	if not (page and page.frame == holder) then
		holder:Hide()
	end
	holder:SetAlpha(1)
	if level then
		holder:SetFrameLevel(Book.frame:GetFrameLevel() + level)   -- (a frame with nothing secure: allowed in a fight too)
	end
end

-- the painting the turn starts from: the one laid before this frame's (Book.PaintArt), else the one shown
local function OldArt()
	if Book.artAt == GetTime() and Book.artBefore then
		return Book.artBefore
	end
	return Book.art
end

local function Start(dir, k)
	local f = Build()
	Leaf.Land()
	local to = Book.art
	local from = OldArt()
	if not (from and to) then
		return false
	end
	k = Clamp(k or 1, 1, T.MOST)
	local dur = k > 1 and T.RIFF or T.TURN
	local land = T.LIFT + (k - 1) * T.STAG + dur
	job = { dir = dir >= 0 and 1 or -1, k = k, from = from, to = to, dur = dur, st = T.STAG, land = land,
		total = land + T.LAND }
	job.stoneFront = STONE[from] and job.dir < 0 or false
	local S, E = job.dir > 0 and R or L, job.dir > 0 and L or R
	Crop(cover, from, E)
	if job.stoneFront then
		Crop(stone, from, S)
	end
	Leaf.startedAt = GetTime()
	f:Show()
	MelloUI:PlayUISound(SOUND[k])
	Anim:Drive(f, Step, job.total, "linear", Done)
	return true
end

-- the place of a page in the book: its window's bookmark, then its ribbon in that window
local function Place(page)
	local win = page.window or "character"
	return Book.TAB_AT and Book.TAB_AT[win] or 0, Book.RIBBON_AT and Book.RIBBON_AT[page.key] or 0, win
end

function Leaf.Page(old, page)
	local hold = Leaf.pendingHold
	Leaf.pendingHold = nil
	if not (old and page) or not Leaf.Wanted() then
		if hold then
			Leaf.Release(hold.holder, hold.level)
		end
		return false
	end
	local ta, ra, wa = Place(old)
	local tb, rb, wb = Place(page)
	local dir, k
	if wa == wb then
		dir, k = rb >= ra and 1 or -1, 1
	else
		dir, k = tb >= ta and 1 or -1, min(T.MOST, max(1, abs(tb - ta)))
	end
	if not Start(dir, k) then
		if hold then
			Leaf.Release(hold.holder, hold.level)
		end
		return false
	end
	if hold then
		job.held, job.heldLevel = hold.holder, hold.level
	end
	return true
end

function Leaf.View(page, dir)
	if not (page and Book.page == page) or not Leaf.Wanted() then
		return false
	end
	if Leaf.startedAt == GetTime() and job then
		return true   -- (the page itself turned this frame: one turn, one sound)
	end
	return Start(dir or 1, 1)
end

-- a ribbon's view turned inside a page: which way by the views' order (a list of keys, or numbers); Book.TurnView
-- (Book.lua) turns the leaf by it, else plays the plain click as before
function Leaf.Direction(was, now, order)
	local dir = 1
	if type(order) == "table" then
		local a, b
		for i, v in ipairs(order) do
			if v == was then
				a = i
			end
			if v == now then
				b = i
			end
		end
		if a and b then
			dir = b >= a and 1 or -1
		end
	elseif type(was) == "number" and type(now) == "number" then
		dir = now >= was and 1 or -1
	end
	return dir
end

--------------------------------------------------------------------------------
-- the Animations page's Play: the book opened (if it is not) and turned to the next bookmark (the first after the last)
--------------------------------------------------------------------------------

function Leaf.Play()
	if not (Book.Active and Book.Active()) then
		return false
	end
	local f = Book.frame
	if not (f and f:IsShown()) then
		Book.Show(Book.page and Book.page.key or "character")
		f = Book.frame
	end
	if not (f and f:IsShown() and Book.TAB_LIST) then
		return false
	end
	-- (the next window whose bookmark opens: a page the book has, not one the game keeps shut)
	local win = Book.page and Book.page.window or "character"
	local list = Book.TAB_LIST
	local at = Book.TAB_AT[win] or 1
	local to
	for step = 1, #list - 1 do
		local key = list[(at - 1 + step) % #list + 1]
		local page = Book.Pages[key]
		if page and not (page.KeyDead and page.KeyDead() == true) then
			to = key
			break
		end
	end
	if not to then
		return false
	end
	C_Timer.After(0.3, function()
		if Book.frame and Book.frame:IsShown() then
			Leaf.force = true
			Book.OpenWindow(to)
			if not job then
				Leaf.force = nil
			end
		end
	end)
	return true, 1.4
end

function Leaf.Dump()
	local p = print
	p(("Book.Leaf: on %s, wanted %s, reduce motion %s, overlay %s"):format(tostring(On()), tostring(Leaf.Wanted()),
		tostring(Anim.reduceMotion), frame and (frame:IsShown() and "shown" or "made") or "not made"))
	if job then
		p(("  turning %s -> %s, way %d, leaves %d, %.2f s, held %s"):format(job.from, job.to, job.dir, job.k, job.total,
			tostring(job.held ~= nil)))
	end
	p(("  painting %s (before %s)"):format(tostring(Book.art), tostring(Book.artBefore)))
	if frame then
		p(("  overlay level %d over the book's %d, vertex offsets %s"):format(frame:GetFrameLevel(),
			Book.frame:GetFrameLevel(), tostring(leaves[1] and leaves[1].strips[1].SetVertexOffset ~= nil)))
	end
end

-- the overlay's parts by name (the suite's look at them)
function Leaf.Parts()
	return { frame = frame, cover = cover, stone = stone, gutter = gutter, leaves = leaves, tips = tips, job = job }
end
