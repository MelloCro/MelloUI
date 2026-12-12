--------------------------------------------------------------------------------
-- MelloUI - Loot Roll Window, Oldschool's dress (2.1.61; on ChatGPT's painting since 2.1.117)
--
-- The user, 2026-12-07: "And i want those concepts to be like that in the game, do whatever you need to do to make
-- that happen"; "you keep insisting on Recreating the Artwork Chat GPT Creates instead of just using the thing that
-- he made for you". The core's window (Modules/LootRollWindow.lua: the rows, the table, the buttons, the win) as the
-- concept sheet draws it (docs/plans/loot-book.md), every piece ChatGPT's own (Kit.BookLoot, KitBookLoot.lua):
--   the window   the painting whole (the iron rail, the brass corners, the crimson banner, the parchment page) laid
--                round the window; the chest in the banner's ring, the title on the cloth, the count before the close
--                button's seat; the close button in the seat (the core's R.Dismiss: every row with nothing left for
--                you to do folds away, a roll still waiting for your answer stays)
--   a row        the item in the painted ring (lit: one on your list), the name in the ink of its quality, the three
--                painted buttons (lit under the pointer, pushed in, greyed where you cannot roll that way), your
--                choice and the winner as plain ink on the page, the painted rule under it, the time a red line
--   the table    painted marks (the die, the coin, the no-entry sign, the grey die of one still deciding), names in
--                their class's ink, the red band under your own line, the gold light under the winner's
-- The texts are inked by MelloUI.QuestInk (QI.InkText: the colour the core gives each, darkened for the paper).
-- (2026-12-08, the user after the first capture beside the concept: "Fix the double close button on loot window, loot
-- rolls, keep to the concept") The concept's own sizes: its rows closer and its text larger than the core's (D.Metrics,
-- the core's numbers by R.BASE's keys; D.UP, a text's units over its font object's size -- the face stays the
-- player's pick), measured off the concept sheet at 1.63 px a unit; and the close button's ring a little over the
-- seat's (Kit.BookLoot.CLOSE), so the seat's own brass lies wholly under it: one ring, as the concept's.
-- On while the painted reskin is (Kit:IsOn("effects")). Nothing made here at load: the core asks for the pieces when
-- it builds its window, a row or a line; what the core's own parts lose here (an alpha, a paint, a texture) goes back
-- in Off / RowOff / LineOff / CandOff when another look dresses the window.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local R = MelloUI.LootRollWindow
local Kit = MelloUI.Kit
local BL = Kit and Kit.BookLoot
local BH = Kit and Kit.BookHud
local W = MelloUI.Widgets
if not (R and R.SetDress and BL and BH) then
	return   -- (a MelloUI without the window, or without the loot paintings: nothing to dress)
end

local D = {
	TITLE_GAP = 12,       -- the title past the ring's brass
	COUNT_GAP = 9,        -- the count before the seat's brass
	MEDAL_PAST = 1,       -- the ring's dark inside past the icon's round, units across
	BUTTON = 26,          -- a roll button's brass ring, units across (the concept's)
	RULE = 5,             -- the rule under a row, units deep
	BAND_OUT = 8,         -- the band under a table line past its texts, a side
	PASSED = 0.7,         -- the name of one who passed, of the ink's strength
	BAND_DEEP = 1.26,     -- the band under a table line, of the line's depth (its soft edges past the line)
	MARK = 13,            -- a table line's mark, units
	-- the concept's numbers for the core's (R.BASE's keys): the first row under the banner's fold, a row 39 deep with
	-- the name and the second line close, a table line 15.5, the table run on under the second line, the medal and
	-- the texts further in, the lines set in under the name
	Metrics = { HEAD = 45, ROW = 39, LINE = 15.5, STEP = 31.5, NAME_X = 82, MEDAL_X = 50, NAME_Y = 11.5, SUB_Y = 27,
		MID_Y = 19.5, BTN_Y = 19.5, BTN_IN = 34.5, TBL_UP = 9, TBL_CUT = 5, LINE_IN = 14, LINE_R = 26, WORD_IN = 24 },
	FONT = "GameFontHighlight",   -- the font object the core's texts are made on
	-- units over that object's size: the item's name, the second line, a table line, the count, the foot, your choice
	UP = { name = 3, sub = 2, line = 2, count = 3, foot = 2, chip = 2 },
	sized = setmetatable({}, { __mode = "k" }),   -- [text] = { units over, the fonts' stamp it was set at }
	stamp = 0,
	rings = setmetatable({}, { __mode = "k" }),   -- [the core's ring texture] = the painted ring under its medal
}

local function QI()
	return MelloUI.QuestInk
end

local function On()
	return R.worn == D
end

function D.On()
	return Kit:IsOn("effects")
end

-- a text `up` units over its font object's size, on that object's face (the player's font pick; MelloUI:SetFace, the
-- other alphabets kept); 0: the object's own size again. Set only when the size asked or the fonts changed
function D.Sized(fs, up)
	local s = D.sized[fs]
	if s and s[1] == up and s[2] == D.stamp then
		return
	elseif not s and up == 0 then
		return   -- (never sized: it wears its font object as made)
	end
	local base = _G[W.FontObject(D.FONT)]
	local ok, face, size, flags = false, nil, nil, nil
	if type(base) == "table" and base.GetFont then
		ok, face, size, flags = pcall(base.GetFont, base)
	end
	size = ok and MelloUI.Safe.Number(size)
	face = ok and MelloUI.Safe.Text(face)
	if not (face and size and size > 0) then
		return
	end
	if MelloUI:SetFace(fs, face, size + up, type(flags) == "string" and flags or "", base) then
		D.sized[fs] = { up, D.stamp }
	end
end

-- the fonts changed (a face picked, a size): every text sized here follows -- the worn ones at the window's next
-- layout, the ones handed back (another look dresses the window) at once
MelloUI:On("fonts", function()
	D.stamp = D.stamp + 1
	if On() then
		if R.frame and R.frame:IsShown() then
			R.Layout()
		end
		return
	end
	for fs, s in pairs(D.sized) do
		if s[1] == 0 then
			D.Sized(fs, 0)
		end
	end
end, "Loot Rolls: the painted dress's text sizes")

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------

-- the close button in the painting's seat (made once)
local function Close(frame)
	local b = CreateFrame("Button", nil, frame)
	b:SetFrameLevel(R.body:GetFrameLevel() + 8)
	b.art = BL.Round(b, "loot_close", "close", "ARTWORK")
	b:SetScript("OnClick", function()
		R.Dismiss()
	end)
	b:SetScript("OnEnter", function(self)
		self.over = true
		self.art:State(true, self.down)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(_G.CLOSE or "Close")
		GameTooltip:AddLine(W.Tr("Clears every roll that is over or that you have answered. A roll still waiting for you stays."),
			1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function(self)
		self.over = false
		self.art:State(false, self.down)
		GameTooltip:Hide()
	end)
	b:SetScript("OnMouseDown", function(self)
		self.down = true
		self.art:State(self.over, true)
	end)
	b:SetScript("OnMouseUp", function(self)
		self.down = false
		self.art:State(self.over, false)
	end)
	return b
end

-- the painting round the window (made at the first call, laid at each), the header on its banner
function D.Shell(frame, mark)
	local f = R.frame
	if not D.frame then
		D.frame = BL.Frame(frame, "rolls", "BACKGROUND", 0)
		D.chest = frame:CreateTexture(nil, "ARTWORK", nil, 1)
		D.close = Close(f)
	end
	D.Size(R.W, f:GetHeight())
	local rx, ry, inside, brass = D.frame:Ring()
	BL.Piece(D.chest, "loot_chest", inside * 2, "bag")
	D.chest:ClearAllPoints()
	D.chest:SetPoint("CENTER", f, "TOPLEFT", rx, -ry)
	D.chest:Show()
	-- (its ring over the seat's own brass, which lies wholly under it: one ring)
	local sx, sy, _, seat = D.frame:Seat()
	seat = seat * BL.CLOSE
	D.close:SetSize(seat * 2, seat * 2)
	D.close:ClearAllPoints()
	D.close:SetPoint("CENTER", f, "TOPLEFT", sx, -sy)
	D.close.art:Lay(D.close, seat * 2)
	D.close:Show()
	-- the header: the title on the cloth past the ring, the count before the seat, neither mark nor rule
	local top, foot = D.frame:Banner()
	local mid = (top + foot) / 2
	if mark then
		mark:Hide()
	end
	R.rule:Hide()
	R.title:ClearAllPoints()
	R.title:SetPoint("LEFT", f, "TOPLEFT", rx + brass + D.TITLE_GAP, -mid)
	Kit:TitleFont(R.title, true)
	R.count:ClearAllPoints()
	R.count:SetPoint("RIGHT", f, "TOPLEFT", sx - seat - D.COUNT_GAP, -mid)
	-- (on the cloth: the Book's light inks, as its own banner's -- the palette's paint off them)
	local ink = QI()
	Kit:Unpaint(R.title, "text")
	Kit:Unpaint(R.count, "text")
	R.title:SetTextColor(ink.INK.plateTitle[1], ink.INK.plateTitle[2], ink.INK.plateTitle[3])
	R.count:SetTextColor(ink.INK.plate[1], ink.INK.plate[2], ink.INK.plate[3])
	ink.InkText(R.foot)
	D.Sized(R.count, D.UP.count)
	D.Sized(R.foot, D.UP.foot)
	R.pinBack:SetAlpha(0)
end

-- the window's size at each layout: the painting down to it
function D.Size(w, h)
	if D.frame then
		D.frame:Lay(R.shell, w, h)
	end
end

-- taken off again (another look dresses the window; the core's R.Header puts the header back)
function D.Off()
	if not D.frame then
		return
	end
	D.frame:Hide()
	D.chest:Hide()
	D.close:Hide()
	Kit:TitleFont(R.title, false)
	W.Paint(R.title, "selectedTrim", "text")
	W.Paint(R.count, "text", "text")
	QI().PlainText(R.foot)
	D.Sized(R.count, 0)
	D.Sized(R.foot, 0)
	R.pinBack:SetAlpha(1)
	for _, r in pairs(D.rings) do
		r:SetShown(false)
	end
end

-- the painted ring under a medal of radius hr (the texture's parent: the medal, or the item beside a winner's
-- frame); the core's own ring texture stands down (the painting's inside is closed: it lies under the icon)
function D.Ring(tex, hr)
	tex:Hide()
	local host = tex:GetParent()
	local r = D.rings[tex]
	if not r then
		r = BL.Round(host, "loot_medal", "medal", "BACKGROUND", 3)
		D.rings[tex] = r
	end
	r:Lay(host, hr * 2 + D.MEDAL_PAST)
	r:SetShown(true)
end

-- a kind's mark or the star in a line of text
function D.Mark(kind, size)
	local name = kind == "star" and "loot_star" or ("loot_mark_" .. tostring(kind))
	if not BH.Piece(name) then
		return nil
	end
	return BL.Inline(name, size)
end

--------------------------------------------------------------------------------
-- A row
--------------------------------------------------------------------------------

local function ButtonState(b)
	b.book:State(b.bookOver or b.bookLit, b.bookDown, b.bookOff)
end

-- a roll button's painted face over the core's round icon (made once a button; its states by the pointer)
local function ButtonArt(b)
	b.book = BL.Round(b, "loot_" .. b.kind, "button", "OVERLAY", 7)
	b.book:Lay(b, D.BUTTON)
	local hi = b.GetHighlightTexture and b:GetHighlightTexture()
	b.bookHi, b.bookHiAlpha = hi, hi and hi:GetAlpha() or 1
	b:HookScript("OnEnter", function(self)
		self.bookOver = true
		if On() then
			ButtonState(self)
		end
	end)
	b:HookScript("OnLeave", function(self)
		self.bookOver = false
		if On() then
			ButtonState(self)
		end
	end)
	b:HookScript("OnMouseDown", function(self)
		self.bookDown = true
		if On() then
			ButtonState(self)
		end
	end)
	b:HookScript("OnMouseUp", function(self)
		self.bookDown = false
		if On() then
			ButtonState(self)
		end
	end)
	b:HookScript("OnHide", function(self)
		self.bookOver, self.bookDown = false, false
	end)
end

-- the core's own star (the item on your list, the winner's line) as the painted one, or back
local function Star(tex, on, size)
	if on then
		BH.Whole(tex, "loot_star")
		tex:SetSize(BH.Size("loot_star"))
	else
		tex:SetTexture(MelloUI.FrameFX.Art("star_gold.tga"))
		tex:SetTexCoord(0, 1, 0, 1)
		tex:SetSize(size, size)
	end
end

function D.Row(f, row)
	local ink = QI()
	if not f.bookOn then
		f.bookOn = true
		ink.InkText(f.name)
		ink.InkText(f.sub)
		ink.InkText(f.chip.text)
		W.Paint(f.chip, "raisedPanel", "backdrop", 0)
		W.Paint(f.chip, "border", "border", 0)
		if not f.bookRule then
			f.bookRule = BH.NewThree(f, "ARTWORK", 1)
		end
		BH.LayThree(f.bookRule, "loot_rule", f.line, D.RULE)
		BH.ShowThree(f.bookRule, true)
		f.line:SetAlpha(0)
		Star(f.star, true)
		for _, b in ipairs(f.btns) do
			if not b.book then
				ButtonArt(b)
			end
			b.book:SetShown(true)
			b.plainRim:SetAlpha(0)
			if b.bookHi then
				b.bookHi:SetAlpha(0)
			end
			b.lit:SetAlpha(0)
		end
	end
	-- (the concept's text sizes; your choice's chip as wide as its words at that size)
	D.Sized(f.name, D.UP.name)
	D.Sized(f.sub, D.UP.sub)
	D.Sized(f.chip.text, D.UP.chip)
	if f.chip:IsShown() then
		f.chip:SetWidth(f.chip.text:GetStringWidth() + 22)
	end
	local fav = row.fav and true or false
	f.ground:SetAlpha(0)
	f.lit:SetAlpha(0)
	local ring = D.rings[f.medal.ring]
	if ring then
		ring:State(fav)
	end
	for _, b in ipairs(f.btns) do
		b.icon:SetAlpha(0)
		b.bookOff = not ((b.kind == "need" and row.canNeed) or (b.kind == "greed" and row.canGreed) or b.kind == "pass")
		b.bookLit = fav and b.kind == "need" and row.canNeed and true or false
		ButtonState(b)
	end
	-- (the time's line: the red ink over the painted rule; the palette's gold would come back with a new palette,
	-- until the row is laid again)
	local fill = f.time.GetStatusBarTexture and f.time:GetStatusBarTexture()
	if fill then
		local c = ink.INK.mark
		fill:SetVertexColor(c[1], c[2], c[3], 1)
	end
end

function D.RowOff(f)
	if not f.bookOn then
		return
	end
	f.bookOn = nil
	local ink = QI()
	ink.PlainText(f.name)
	ink.PlainText(f.sub)
	ink.PlainText(f.chip.text)
	D.Sized(f.name, 0)
	D.Sized(f.sub, 0)
	D.Sized(f.chip.text, 0)
	W.Paint(f.chip, "raisedPanel", "backdrop", 1)
	W.Paint(f.chip, "border", "border", 1)
	BH.ShowThree(f.bookRule, false)
	f.line:SetAlpha(1)
	Star(f.star, false, 14)
	for _, b in ipairs(f.btns) do
		b.book:SetShown(false)
		b.plainRim:SetAlpha(1)
		if b.bookHi then
			b.bookHi:SetAlpha(b.bookHiAlpha)
		end
		b.lit:SetAlpha(1)
	end
	local fill = f.time.GetStatusBarTexture and f.time:GetStatusBarTexture()
	if fill then
		W.Paint(fill, "selectedTrim", "vertex")
	end
end

--------------------------------------------------------------------------------
-- A table line, the loot master's candidates
--------------------------------------------------------------------------------

function D.Line(l, e, row)
	local ink = QI()
	if not l.bookOn then
		l.bookOn = true
		if not l.bookYou then
			l.bookYou = BH.NewThree(l, "BACKGROUND", 1)
			l.bookWin = BH.NewThree(l, "BACKGROUND", 2)
		end
		BH.LayThree(l.bookYou, "loot_you", l, l:GetHeight() * D.BAND_DEEP, D.BAND_OUT, 0)
		BH.LayThree(l.bookWin, "loot_light", l, l:GetHeight() + 6, D.BAND_OUT, 0)
		l.edge:SetAlpha(0)
		Star(l.star, true)
	end
	l.ground:SetAlpha(0)
	D.Sized(l.name, D.UP.line)
	D.Sized(l.num, D.UP.line)
	D.Sized(l.word, D.UP.line)
	local p = e.pick
	local kind = p and p.kind or (e.passed and "pass") or nil
	if kind and BH.Piece("loot_mark_" .. kind) then
		BH.Whole(l.mark, "loot_mark_" .. kind)
		l.mark:SetSize(D.MARK, D.MARK)
		l.mark:SetDesaturated(false)
		l.mark:SetAlpha(1)
	end
	local won = p and row.winner and row.wonAt and row.winner.name == p.name and true or false
	local own = p and p.self and not won or false
	BH.ShowThree(l.bookWin, won)
	BH.ShowThree(l.bookYou, own)
	-- (on the red band the core's own light colours, as the concept's line; on the page ink, at full strength: the
	-- grey die tells who is still deciding)
	local inked = not own
	if l.bookInked ~= inked then
		l.bookInked = inked
		local fn = inked and ink.InkText or ink.PlainText
		fn(l.name)
		fn(l.num)
		fn(l.word)
	end
	if p then
		l.name:SetAlpha(inked and p.kind == "pass" and D.PASSED or 1)
	end
end

function D.LineOff(l)
	if not l.bookOn then
		return
	end
	l.bookOn, l.bookInked = nil, nil
	local ink = QI()
	ink.PlainText(l.name)
	ink.PlainText(l.num)
	ink.PlainText(l.word)
	D.Sized(l.name, 0)
	D.Sized(l.num, 0)
	D.Sized(l.word, 0)
	BH.ShowThree(l.bookYou, false)
	BH.ShowThree(l.bookWin, false)
	l.edge:SetAlpha(1)
	l.ground:SetAlpha(1)
	l.mark:SetTexCoord(0, 1, 0, 1)
	l.mark:SetSize(14, 14)
	Star(l.star, false, 11)
end

-- the loot master's candidates: the group labels and the names in ink (the search field and the chips are dark
-- fields of their own)
function D.Cand(c)
	if c.bookOn then
		return
	end
	c.bookOn = true
	local ink = QI()
	for _, l in ipairs(c.labels) do
		ink.InkText(l)
	end
	for _, b in ipairs(c.cells) do
		ink.InkText(b.text)
	end
end

function D.CandOff(c)
	if not c.bookOn then
		return
	end
	c.bookOn = nil
	local ink = QI()
	for _, l in ipairs(c.labels) do
		ink.PlainText(l)
	end
	for _, b in ipairs(c.cells) do
		ink.PlainText(b.text)
	end
end

R.SetDress(D)
