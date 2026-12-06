--------------------------------------------------------------------------------
-- MelloUI Book - the fold list (Book.Tree)
--
-- (2.1.116) One list for every page of the book that shows one of the game's folding lists: Reputation, Skills and
-- Currency and Statistics (CLAUDE.md rule 5: one system per job). Taken out of BookReputation.lua when the Skills
-- page came (the user, 2026-12-04: "Onto Skills now"; docs/plans/book-skills.md).
--
-- The rows lie on the left page's parchment panel of the Reputation spread (every such page is that spread, its
-- painting shared but for the lit ribbon and the right page): 19 rows of 32 px from y 252, the groove at the panel's
-- right. Their pieces (reputation_states.tga): the group's plate, the sub-group's and the bar frame, the Character
-- painting's own header plate cut along its outline with a soft shadow of its own (book_cuts/cut_pieces.py); the
-- brass fold button (plus, minus, each pressed), the bar's fill and the at-war band, ChatGPT's; the book's own gold
-- band (states.tga) under the picked row, faint under the pointer; its knob in the groove.
--
--   local L = Book.Tree.New(spec)   spec = {
--     data          the rows, the page's table (L.data): { index, name, kind = "group" | "sub" | another (a line),
--                   depth = 1 .. 3, collapsed, bar = { frac, colour, text, hoverText } or nil, pick (a click picks
--                   it), folds (a click on the row folds it), lit (lit under the pointer though never picked), war
--                   (the at-war band), inkEnd (where its name ends, picture px from the row's left), inkX
--                   (where it starts, px from its indent: 6 by default; the Professions page's mark before it),
--                   h (2.1.116, the Quest Log: its height in px, 32 by default; a quest with its objective lines under
--                   its name), bandH (its own line's height: the band, the name, the fold; the row's by default) }
--     Selected()    -> the game's picked line's index
--     Pick(d, row)  a row that picks was clicked (the page picks it in the game; row: its button, for a tooltip)
--     Fold(d)       a fold asked by the row or its button (the page calls the game's expand / collapse, then updates)
--     Extras(r), DrawExtras(r, d, sel, over)   (optional) a page's own parts on a row (on r.content), drawn with it
--     OnDraw()      (optional) after the rows: the page's details
--     Leave(row)    (optional) the pointer left a row (the Currency page's tooltip)
--     Tip(row)      (optional) the pointer (or the pad's focus) on a row with an entry: its own tooltip (the
--                   Professions page's recipes), in place of tips' cut name
--     nudge         (optional) a pressed row's name and bar 1 px right and down (the game's Skills rows)
--     box           (optional) where it lies when not on the left page: { x, y, w, rows, groove = { x0, y0, x1, y1 } }
--                   in picture px (the Statistics page's right page); its plates then laid by their two ends to fit
--     goldPick      (optional) a picked plate's name in the picked colour, no band under it (the Statistics page's
--                   top categories)
--     tips          (optional) every row takes the pointer, a name cut short shows its whole text in a tooltip (the
--                   game's Statistics rows)
--   }
--   a row's own: noFold (a plate without its fold button), headX (its name's place on the plate, px from its left)
--     wheel         (optional) entries a turn of the mouse wheel moves (3 by default; tall entries fewer)
--   L.Build(holder)  the list and its scroll knob; L.Draw()  the rows from L.data at the kept scroll place (as many
--   entries as fit the list's height, each as tall as its h);
--   L.Reset()  back to its top (another category's lines)
--   L.Enter(row), L.Leave(row)   (a page's own part under the pointer counts as its row); L.hovered
--   the pad (2.1.116; docs/plans/book-gamepad.md stage 3): the list is MelloUI.Gamepad's G.Rows (L.Step(n), L.More():
--   the D-pad past its edge and the right stick move it entry by entry, the RS coin on its knob); L.PadFirst() the
--   page's first stop (the picked row, else the top one), L.PadKeys(c) A's words on a row that does nothing (false);
--   the rows that pick or fold are the stops, a fold button only where the row picks
--   Book.Tree.Atlas(parent, piece, layer, sub), .SetPiece(t, piece), .Fill(t, x0, y0, x1, y1, frac, colour, rel),
--   .RGB(colour), .BAR_X, .ROW_W, .INDENT, .DIM_A
--   Book.Tree.Bar(parent, layer, sub), .LayBar(g, fill, x0, y, w, frac, colour, rel)   the bar at any width
--
-- The right page's parts those pages share (the same painting under them):
--   Tree.Check(holder, i, label, tip, onClick)   the i-th painted checkbox (Reputation's three, Currency's two):
--                 onClick(on) -> false when nothing was done (no sound); b.off, b.tick, b.label, b.checked
--   Tree.SetCheck(b, enabled, checked, ink)       as the game sets one (greyed face and dim label when off)
--   Tree.Ink(text)  the game's colour codes in a text turned to the parchment's ink, its highlighted numbers (white
--                 on the game's dark pane) in the darker title ink
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Tree)")
local Book = MelloUI.Book

local Tree = {}
Book.Tree = Tree

local max, min = math.max, math.min

--------------------------------------------------------------------------------
-- where the rows are on the painting (picture px of the trimmed 1469 x 1002 background, measured 2026-12-04 on the
-- Reputation spread: docs/plans/book-reputation.md) and the pieces' atlas
--------------------------------------------------------------------------------

local ATLAS = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\reputation_states.tga"
local ATLAS_W, ATLAS_H = 512, 256
local PIECE = {
	group = { 0, 0, 510, 34 }, sub = { 0, 36, 486, 70 }, war = { 0, 72, 510, 112 }, bar = { 0, 114, 230, 140 },
	fill = { 232, 114, 441, 126 }, plus = { 0, 142, 22, 164 }, minus = { 24, 142, 46, 164 },
	plusDown = { 48, 142, 70, 164 }, minusDown = { 72, 142, 94, 164 }, boxOff = { 96, 142, 142, 188 },
	tick = { 144, 142, 172, 167 },
}
-- rows of 32 px from y 252 across the panel, as many as the groove runs; inside a row (px from its top left): the
-- indent of each depth, the bar at the right end, its dark well
local LIST_X0, LIST_X1, LIST_Y0, ROW_H, ROWS = 116, 626, 252, 32, 19
local ROW_W = LIST_X1 - LIST_X0
local INDENT = { 0, 26, 50 }            -- a group; a sub-group or a group's line; a sub-group's line
local BAR_X, BAR_Y, BAR_W, BAR_H = 280, 3, 230, 26
local WELL = { 11, 6, 220, 18 }         -- the bar's well inside it
local GROOVE = { 635, 255, 647, 873 }
local WAR_A, HOVER_A = 0.85, 0.45
-- the right page's painted checkboxes (their middles; their labels from LABEL_X to BOX_RIGHT) and the dim of a part
-- that is off
local BOX_X, BOX_Y, LABEL_X, BOX_RIGHT = 795, { 729.5, 786.5, 843.5 }, 832, 1232
local DIM_A = 0.47
Tree.BAR_X, Tree.ROW_W, Tree.ROW_H, Tree.INDENT, Tree.DIM_A = BAR_X, ROW_W, ROW_H, INDENT, DIM_A
Tree.MIDDLE = { (LIST_X0 + LIST_X1) / 2, LIST_Y0 + ROWS * ROW_H / 2 }   -- the list panel's middle (a page's spinner)

local function U(px)
	return Book.U(px)
end

function Tree.SetPiece(t, name)
	local p = PIECE[name]
	t:SetTexCoord(p[1] / ATLAS_W, p[3] / ATLAS_W, p[2] / ATLAS_H, p[4] / ATLAS_H)
end

function Tree.Atlas(parent, name, layer, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetTexture(ATLAS)
	Tree.SetPiece(t, name)
	return t
end

-- a piece laid `width` px wide by its two ends, its middle left out (its caps never squeezed), at its own height from
-- y0: the group plate under another page's heading (the PvP page's "Next Rewards at Rank N"); rect from rel's top left
function Tree.Ends(left, right, name, x0, y0, width, rel)
	local p = PIECE[name]
	local half = math.floor(width / 2 + 0.5)
	local h = p[4] - p[2]
	Book.Rect(left, x0, y0, x0 + half, y0 + h, rel)
	left:SetTexCoord(p[1] / ATLAS_W, (p[1] + half) / ATLAS_W, p[2] / ATLAS_H, p[4] / ATLAS_H)
	Book.Rect(right, x0 + half, y0, x0 + width, y0 + h, rel)
	right:SetTexCoord((p[3] - (width - half)) / ATLAS_W, p[3] / ATLAS_W, p[2] / ATLAS_H, p[4] / ATLAS_H)
end

-- a game colour (a ColorMixin, or an old { r, g, b }), white when the game has none
function Tree.RGB(c)
	if type(c) == "table" then
		if c.GetRGB then
			return c:GetRGB()
		end
		if c.r then
			return c.r, c.g, c.b
		end
	end
	return 1, 1, 1
end

-- a bar's fill in its well (x0 .. x1): as far as frac, its piece cut to match (never squeezed), in the game's colour;
-- hidden when empty
function Tree.Fill(t, x0, y0, x1, y1, frac, colour, rel)
	t:SetShown(frac > 0)
	if frac > 0 then
		local p = PIECE.fill
		Book.Rect(t, x0, y0, x0 + (x1 - x0) * frac, y1, rel)
		t:SetTexCoord(p[1] / ATLAS_W, (p[1] + (p[3] - p[1]) * frac) / ATLAS_W, p[2] / ATLAS_H, p[4] / ATLAS_H)
		t:SetVertexColor(Tree.RGB(colour))
	end
end

-- (2.1.116, the Legacy page) the bar frame at any width (its ends kept, its middle stretched: Book.Slices), its fill
-- laid in its well with Tree.LayBar
local BAR_CAP = 14
function Tree.Bar(parent, layer, sub)
	return Book.Slices(parent, layer or "ARTWORK", sub, ATLAS, ATLAS_W, ATLAS_H, PIECE.bar, BAR_CAP)
end

-- a Tree.Bar laid at (x0, y) `w` px wide (its own height), its fill as far as frac in its well
function Tree.LayBar(g, fill, x0, y, w, frac, colour, rel)
	local h = PIECE.bar[4] - PIECE.bar[2]
	Book.LaySlices(g, x0, y, x0 + w, y + h, rel)
	Tree.Fill(fill, x0 + WELL[1], y + WELL[2], x0 + w - (BAR_W - WELL[3]), y + WELL[4], math.min(1, math.max(0, frac)),
		colour, rel)
end

--------------------------------------------------------------------------------
-- the right page's shared parts: the ink of a game text, the painted checkboxes
--------------------------------------------------------------------------------

local HI
function Tree.Ink(s)
	local QI = MelloUI.QuestInk
	if not (QI and QI.InkCodes) or type(s) ~= "string" then
		return s
	end
	if HI == nil then
		local c = QI.INK and QI.INK.title
		HI = c and string.format("|cff%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
			math.floor(c[3] * 255 + 0.5)) or false
	end
	if HI then
		s = s:gsub("|cnHIGHLIGHT_FONT_COLOR:", "\001")
	end
	s = QI.InkCodes(s)
	if HI then
		s = s:gsub("\001", HI)
	end
	return s
end

local function Check_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	Book.TipLine(self.tip, "NORMAL_FONT_COLOR")
	GameTooltip:Show()
end

local function Check_OnClick(self)
	if not self:IsEnabled() then
		return
	end
	local on = not self.checked
	if self.onClick(on) ~= false then
		MelloUI:PlayUISound(on and "check_on" or "check_off")
	end
end

function Tree.Check(holder, i, label, tip, onClick)
	local y = BOX_Y[i]
	local b = CreateFrame("Button", nil, holder)
	Book.Rect(b, BOX_X - 24, y - 24, BOX_RIGHT, y + 24)
	b.off = Tree.Atlas(b, "boxOff", "ARTWORK", 1)
	Book.Rect(b.off, BOX_X - 23, y - 23, BOX_X + 23, y + 23)
	b.tick = Tree.Atlas(b, "tick", "ARTWORK", 2)
	Book.Rect(b.tick, BOX_X - 14, y - 13.5, BOX_X + 14, y + 11.5)
	b.label = Book.Text(b, "GameFontHighlight", "ink")
	Book.Rect(b.label, LABEL_X, y - 20, BOX_RIGHT, y + 20)
	b.label:SetJustifyH("LEFT")
	b.label:SetJustifyV("MIDDLE")
	b.label:SetText(label)
	b.tip = tip
	b.onClick = onClick
	Perf.SetScript(b, "OnClick", Check_OnClick)
	Perf.SetScript(b, "OnEnter", Check_OnEnter)
	Perf.SetScript(b, "OnLeave", GameTooltip_Hide)
	return b
end

-- a checkbox as the game sets it: enabled or not (its face greyed, its label dim), ticked or not, its label's ink
-- (Reputation's At War: red while it can be set)
function Tree.SetCheck(b, enabled, checked, ink)
	b:SetEnabled(enabled)
	b.checked = checked and true or false
	b.off:SetShown(not enabled)
	b.tick:SetShown(b.checked)
	b.tick:SetAlpha(enabled and 1 or DIM_A)
	if ink and enabled then
		b.label:SetTextColor(ink[1], ink[2], ink[3])
	else
		Book.Ink(b.label, "text")
	end
	b.label:SetAlpha(enabled and 1 or DIM_A)
end

--------------------------------------------------------------------------------
-- a list (one a page, made as the page is built; its rows made once and filled again)
--------------------------------------------------------------------------------

function Tree.New(spec)
	local L = { data = spec.data }
	local list, knob
	local rows = {}
	local offset = 0
	-- where it lies: the left page's panel, or its own box (whose plates are laid to its width)
	local box = spec.box or {}
	local X0, Y0, RW, RN = box.x or LIST_X0, box.y or LIST_Y0, box.w or ROW_W, box.rows or ROWS
	local GR, fit = box.groove or GROOVE, spec.box ~= nil
	local BOX_H = RN * ROW_H

	-- (2.1.116) an entry's height, and how far the list scrolls: the first entry from which the rest fit the list
	local function H(d)
		return d.h or ROW_H
	end

	local function Top()
		local data, y = L.data, 0
		for i = #data, 1, -1 do
			y = y + H(data[i])
			if y > BOX_H then
				return i
			end
		end
		return 0
	end

	local function FoldLook(r, down)
		local d = r.data
		if d then
			Tree.SetPiece(r.fold.face, (d.collapsed and "plus" or "minus") .. (down and "Down" or ""))
		end
	end

	-- (the game's Skills rows: the pressed row's content 1 px right and down until the button lets go)
	local function Nudge(r, down)
		if not spec.nudge then
			return
		end
		local c = r.content
		local x, y = down and U(1) or 0, down and -U(1) or 0
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", r, "TOPLEFT", x, y)
		c:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", x, y)
	end

	local function Fold(d)
		spec.Fold(d)
	end

	local function Row_OnClick(self)
		local d = self.data
		if not d then
			return
		end
		if d.folds then
			Fold(d)
			return
		end
		if d.pick then
			spec.Pick(d, self)
		end
		L.Draw()
	end

	local function Row_OnMouseDown(self)
		local d = self.data
		if d and d.folds then
			FoldLook(self, true)
		end
		Nudge(self, true)
	end

	local function Row_OnMouseUp(self)
		FoldLook(self, false)
		Nudge(self, false)
	end

	-- (the game's Statistics rows: ShowTooltipIfTextIsTruncated; a whole name with the pad's focus on the row: the cut
	-- one's tooltip gone, its entry scrolled away under the focus)
	local function CutTip(r)
		local fs = r.head:IsShown() and r.head or r.ink
		local ok, cut = pcall(fs.IsTruncated, fs)
		local text = fs:GetText()
		if ok and cut == true and type(text) == "string" and text ~= "" then
			GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
			GameTooltip:SetText(text)
			GameTooltip:Show()
		elseif GameTooltip:IsOwned(r) then
			GameTooltip_Hide()
		end
	end

	-- (the row lit under the pointer, or under the pad's focus: another entry may come onto the focused row as its
	-- list scrolls, MelloUI.Gamepad's G.Rows, with no leave between)
	local function Row_OnEnter(self)
		local d = self.data
		local lit = d and (d.bar or d.pick or d.lit) and d or nil
		if lit ~= L.hovered then
			L.hovered = lit
			L.Draw()
		end
		if d and spec.Tip then
			spec.Tip(self)
		elseif d and spec.tips then
			CutTip(self)
		end
	end

	local function Row_OnLeave(self)
		FoldLook(self, false)
		Nudge(self, false)
		if spec.Leave then
			spec.Leave(self)
		end
		if spec.tips and GameTooltip:IsOwned(self) then
			GameTooltip_Hide()
		end
		if L.hovered and L.hovered == self.data then
			L.hovered = nil
			L.Draw()
		end
	end
	L.Enter, L.Leave = Row_OnEnter, Row_OnLeave

	local function Fold_OnClick(self)
		local d = self:GetParent().data
		if d then
			Fold(d)
		end
	end

	local function Fold_OnMouseDown(self)
		FoldLook(self:GetParent(), true)
	end

	local function Fold_OnMouseUp(self)
		FoldLook(self:GetParent(), false)
	end

	local function MakeRow(i)
		local r = CreateFrame("Button", nil, list)
		r.war = Tree.Atlas(r, "war", "BACKGROUND", 0)
		r.war:SetAlpha(WAR_A)
		r.band = Book.Piece(r, "band", "BACKGROUND", 1)
		r.plate = Tree.Atlas(r, "group", "BACKGROUND", 2)
		r.plateEnd = Tree.Atlas(r, "group", "BACKGROUND", 2)   -- (its right end, when laid to the list's width)
		r.plateEnd:Hide()
		-- (its name and bar on a frame of their own that a press nudges; a page's own parts on it too)
		local c = CreateFrame("Frame", nil, r)
		c:SetAllPoints()
		r.content = c
		r.head = Book.Text(c, "GameFontNormal", "plate")
		r.head:SetJustifyH("LEFT")
		r.head:SetJustifyV("MIDDLE")
		r.head:SetWordWrap(false)
		r.ink = Book.Text(c, "GameFontHighlight", "ink")
		r.ink:SetJustifyH("LEFT")
		r.ink:SetJustifyV("MIDDLE")
		r.ink:SetWordWrap(false)
		r.bar = Tree.Atlas(c, "bar", "ARTWORK", 0)
		Book.Rect(r.bar, BAR_X, BAR_Y, BAR_X + BAR_W, BAR_Y + BAR_H, c)
		r.fill = Tree.Atlas(c, "fill", "ARTWORK", 1)
		r.barText = Book.Text(c, "GameFontHighlightSmall", "plate")
		Book.Rect(r.barText, BAR_X + WELL[1], BAR_Y, BAR_X + WELL[3], BAR_Y + BAR_H, c)
		r.barText:SetJustifyH("CENTER")
		r.barText:SetJustifyV("MIDDLE")
		r.barText:SetWordWrap(false)
		-- the fold button (a sub-group's own; a row that folds folds by its whole width too, as the game's header)
		r.fold = CreateFrame("Button", nil, r)
		r.fold.face = Tree.Atlas(r.fold, "minus", "ARTWORK")
		r.fold.face:SetAllPoints()
		Perf.SetScript(r.fold, "OnClick", Fold_OnClick)
		Perf.SetScript(r.fold, "OnMouseDown", Fold_OnMouseDown)
		Perf.SetScript(r.fold, "OnMouseUp", Fold_OnMouseUp)
		if spec.Extras then
			spec.Extras(r)
		end
		Perf.SetScript(r, "OnClick", Row_OnClick)
		Perf.SetScript(r, "OnMouseDown", Row_OnMouseDown)
		Perf.SetScript(r, "OnMouseUp", Row_OnMouseUp)
		Perf.SetScript(r, "OnEnter", Row_OnEnter)
		Perf.SetScript(r, "OnLeave", Row_OnLeave)
		rows[i] = r
		return r
	end

	local function DrawBar(r, d)
		local b = d.bar
		r.bar:SetShown(b ~= nil)
		r.barText:SetShown(b ~= nil)
		if not b then
			r.fill:Hide()
			return
		end
		Tree.Fill(r.fill, BAR_X + WELL[1], BAR_Y + WELL[2], BAR_X + WELL[3], BAR_Y + WELL[4], b.frac, b.colour, r.content)
		r.barText:SetText(L.hovered == d and b.hoverText or b.text)
	end

	local function DrawRow(r, d, sel)
		local x = INDENT[d.depth]
		local header = d.kind == "group" or d.kind == "sub"
		local over = L.hovered == d
		local lh = d.bandH or H(d)   -- (its own line: a tall entry's band and name on its first line)
		r.data = d
		r:EnableMouse(d.pick or d.folds or d.lit or spec.tips or false)
		local p = header and PIECE[d.kind]
		local ends = header and fit and x + p[3] - p[1] > RW or false
		r.plate:SetShown(header)
		r.plateEnd:SetShown(ends)
		r.fold:SetShown(header and not d.noFold)
		-- (on a row that folds by itself the button takes no pointer, the row has the click and its press look there
		-- as before: no stop of the pad's beside the row; a row that picks keeps it, its one way to fold)
		r.fold:EnableMouse(not d.folds)
		r.head:SetShown(header)
		r.ink:SetShown(not header)
		if header then
			if ends then
				Tree.Ends(r.plate, r.plateEnd, d.kind, x, -1, RW - x, r)
			else
				Tree.SetPiece(r.plate, d.kind)
				Book.Rect(r.plate, x, -1, x + p[3] - p[1], p[4] - p[2] - 1, r)
			end
			Book.Rect(r.fold, x + 3, 5, x + 25, 27, r)
			FoldLook(r, false)
			Book.Rect(r.head, x + (d.headX or 32), 0, d.bar and BAR_X - 8 or RW - 10, lh, r.content)
			r.head:SetText(d.name)
		else
			Book.Rect(r.ink, x + (d.inkX or 6), 0, d.inkEnd or (BAR_X - 8), lh, r.content)
			r.ink:SetText(d.name)
		end
		if r.lh ~= lh then   -- (the band's and the at-war band's height: laid when it changes)
			r.lh = lh
			Book.Rect(r.war, 0, -2, RW, lh + 2, r)
			Book.Rect(r.band, 0, -2, RW, lh + 2, r)
		end
		-- (the game's highlight: an at-war row always lit in its red, brighter under the pointer and brightest picked;
		-- another row picked or under the pointer on the book's gold band)
		local pickable = d.pick or d.lit
		local picked = d.pick and d.index == sel
		local gold = spec.goldPick and header
		if gold and r.gold ~= (picked and true or false) then   -- (painted only when it changes)
			r.gold = picked and true or false
			Book.Light(r.head, picked and "lit" or "plate")
		end
		r.war:SetShown(pickable and d.war or false)
		r.war:SetAlpha(picked and 1 or over and WAR_A or WAR_A * 0.75)
		r.band:SetShown(pickable and not d.war and not gold and (picked or over) or false)
		r.band:SetAlpha(picked and 1 or HOVER_A)
		DrawBar(r, d)
		if spec.DrawExtras then
			spec.DrawExtras(r, d, sel, over)
		end
	end

	function L.Draw()
		if not list then
			return
		end
		local data = L.data
		local top = Top()
		offset = max(0, min(offset, top))
		local sel = spec.Selected()
		-- (as many entries as fit the list's height, each laid where the one before it ends; at least one)
		local y, n = 0, 0
		while true do
			local d = data[offset + n + 1]
			if not d then
				break
			end
			local h = H(d)
			if n > 0 and y + h > BOX_H then
				break
			end
			n = n + 1
			local r = rows[n] or MakeRow(n)
			if r.y ~= y or r.h ~= h then
				r.y, r.h = y, h
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -U(y))
				r:SetSize(U(RW), U(h))
			end
			DrawRow(r, d, sel)
			r:Show()
			y = y + h
		end
		for i = n + 1, #rows do
			rows[i].data = nil
			rows[i]:Hide()
		end
		knob:SetMinMaxValues(0, top)
		knob:SetValue(offset)
		knob:SetShown(top > 0)
		if spec.OnDraw then
			spec.OnDraw()
		end
	end

	local function OnWheel(_, delta)
		offset = offset - delta * (spec.wheel or 3)
		L.Draw()
	end

	function L.Reset()
		offset = 0
	end

	-- (2.1.116, the Quest Log: a quest opened from the Quest Tracker) entry i brought into view: the list scrolled so
	-- that it shows, as little as it takes
	function L.ShowEntry(i)
		local data = L.data
		if not data[i] then
			return
		end
		if i <= offset then
			offset = i - 1
		else
			local y, first = 0, i
			for k = i, offset + 1, -1 do
				y = y + H(data[k])
				if y > BOX_H then
					break
				end
				first = k
			end
			if first > offset + 1 then
				offset = first - 1
			end
		end
		offset = max(0, min(offset, Top()))
	end

	-- (2.1.116; the pad, docs/plans/book-gamepad.md stage 3) the list moved `n` entries (MelloUI.Gamepad's G.Rows: the
	-- D-pad past its first or last row, the right stick) -> true when it moved; More: it holds more than shows
	function L.Step(n)
		local to = max(0, min(Top(), offset + n))
		if to == offset then
			return false
		end
		offset = to
		L.Draw()
		return true
	end

	function L.More()
		return Top() > 0
	end

	-- the pad's first stop on the page (the game's SelectScrollBoxCurrentOrTop): the picked row if it shows, else the
	-- top row that is a stop
	function L.PadFirst()
		local sel = spec.Selected()
		local top
		for i = 1, #rows do
			local r = rows[i]
			local d = r and r:IsShown() and r:IsMouseEnabled() and r.data
			if d then
				if d.pick and d.index == sel then
					return r
				end
				top = top or r
			end
		end
		return top
	end

	-- the pad's buttons on control `c` (BookPad: page.PadKeys) when it is one of this list's rows: A's words false on a
	-- row that neither picks nor folds (the Statistics page's lines: their cut names' tooltips on the focus alone)
	function L.PadKeys(c)
		for i = 1, #rows do
			local r = rows[i]
			if r == c then
				local d = r.data
				if d and not (d.pick or d.folds) then
					return { A = false }
				end
				return nil
			end
		end
		return nil
	end

	function L.Build(holder)
		list = CreateFrame("Frame", nil, holder)
		list:SetPoint("TOPLEFT", Book.frame, "TOPLEFT", U(X0), -U(Y0))
		L.frame = list   -- (a page with two views hides it: the Professions page's Overview)
		list:SetSize(U(RW), U(RN * ROW_H))
		list:EnableMouseWheel(true)
		Perf.SetScript(list, "OnMouseWheel", OnWheel)
		knob = Book.ScrollBar(holder, function(v)
			if v ~= offset then
				offset = v
				L.Draw()
			end
		end)
		Book.Rect(knob, GR[1], GR[2], GR[3], GR[4])
		local Pad = rawget(MelloUI, "Gamepad")
		if Pad and Pad.Rows then
			Pad.Rows(list, L.Step, L.More, knob)
		end
	end

	return L
end
