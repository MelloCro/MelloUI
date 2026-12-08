--------------------------------------------------------------------------------
-- MelloUI Oldschool - the loot windows' painted art (2.1.117; the user, 2026-12-07: "And i want those concepts to be
-- like that in the game", 2026-12-08: "Yes sync, whats next?"; docs/plans/loot-book.md, docs/plans/design-overhaul.md)
--
-- ChatGPT's paintings of the loot window and of the Loot Rolls window, used as made (Media/Loot, cut by
-- Tools/make_book_loot.py; their numbers Media/LootBook.lua, ns.LootBookData), for the two parts that wear them: the
-- game's loot window (LootPanel.lua) and MelloUI's Loot Rolls window (LootRollWindowPainted.lua).
--   Kit.BookLoot.Frame(host, which[, layer, sub]) -> f   a window's frame WHOLE ("window": the loot window's,
--                                     "rolls": the Loot Rolls window's) -- its iron rail, brass corners, the crimson
--                                     banner with the medallion ring and the close button's seat, the parchment page --
--                                     one painting laid by Kit.BookHud's sheet (BH.Sheet): from its top down as far as
--                                     the window goes, its own foot over the end, its even page again (turned over
--                                     and back) under a window taller than the painting
--     f:Lay(rect, w, h) -> true       the rails' outer edges on `rect`'s, w by h units (its caller's to tell: a rect
--                                     whose points were just set answers no size yet)
--     f:Ring() -> x, y, inside, brass   the medallion ring's middle from rect's left and under its top, the radius of
--                                     its dark inside and of its brass, units (as last laid)
--     f:Seat() -> x, y, inside, brass   the close button's seat the same way
--     f:Banner() -> top, foot         the cloth's upper and lower row under rect's top
--     f:Page() -> l, t, r, b          the parchment's edges inside rect's
--     f:Hide(), f:SetAlpha(a)
--   Kit.BookLoot.Round(host, kind, share[, layer, sub]) -> r   a round or square piece of parts.tga in its states
--                                     (kind .. "_rest" / "_lit" / "_pressed" / "_off"; a state the sheet has none of
--                                     is the one at rest): "loot_close", "loot_need", "loot_greed", "loot_pass",
--                                     "loot_medal", "loot_slot". `share`: DATA.share's key -- what of the piece's
--                                     square its measured part takes (a button's ring, the ring's dark inside ...)
--     r:Lay(rel, across[, x, y, at])  that part `across` units wide, its middle on rel's middle (moved by x, y) or on
--                                     rel's point `at` ("TOPLEFT": x from its left, -y under its top)
--     r:State(hover, pressed, off)    lit under the pointer, pushed in while held, greyed where it cannot be used
--     r:SetShown(on), r.tex
--   Kit.BookLoot.CLOSE                the close button's ring across, of the seat's brass: a little over it, so the
--                                     seat's own ring lies wholly under the button's -- one ring, as the concept's
--                                     (the user, 2026-12-08: "Fix the double close button")
--   Kit.BookLoot.Piece(tex, name, across, share) -> size   a piece whole on `tex` (the bag, the chest, a mark, the
--                                     star), its measured part `across` units wide: the texture's size set, returned
--   Kit.BookLoot.Inline(name, size) -> string   a piece in a line of text, `size` units (a list mark, the star)
-- The long pieces ("loot_you", the band under your own line; "loot_rule", the rule between two rows; "loot_light",
-- the light under a row) are Kit.BookHud's three-slices (BH.NewThree, BH.LayThree).
-- Nothing at load but the tables: every texture is made by the part that first lays it.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.LootBookData
if not (BH and BH.On() and BH.Sheet and DATA) then
	return
end
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Loot\\"
local BL = { data = DATA, media = MEDIA, CLOSE = 1.07 }
Kit.BookLoot = BL

BH.AddSheet(MEDIA .. "parts", DATA.sheet[1], DATA.sheet[2], DATA.parts)

--------------------------------------------------------------------------------
-- A window's frame
--------------------------------------------------------------------------------
local Frame = {}
Frame.__index = Frame

function BL.Frame(host, which, layer, sub)
	local d = DATA.frames[which]
	if not d then
		return nil
	end
	return setmetatable({ d = d, k = 1, sheet = BH.Sheet(host, layer, sub, d, MEDIA .. d.file) }, Frame)
end

function Frame:Lay(rect, w, h)
	self.k = w / self.d.wide
	return self.sheet:Lay(rect, 0, nil, w, h)
end

function Frame:Ring()
	local r, k = self.d.ring, self.k
	return r[1] * k, r[2] * k, r[3] * k, r[4] * k
end

function Frame:Seat()
	local s, k = self.d.seat, self.k
	return s[1] * k, s[2] * k, s[3] * k, s[4] * k
end

function Frame:Banner()
	local b, k = self.d.banner, self.k
	return b[1] * k, b[2] * k
end

function Frame:Page()
	local p, k = self.d.page, self.k
	return p[1] * k, p[2] * k, p[3] * k, p[4] * k
end

function Frame:Hide()
	self.sheet:Hide()
end

function Frame:SetAlpha(a)
	self.sheet:SetAlpha(a)
end

--------------------------------------------------------------------------------
-- A round or square piece in its states
--------------------------------------------------------------------------------
local Round = {}
Round.__index = Round

function Round:Lay(rel, across, x, y, at)
	local side = across / self.share
	x, y, at = x or 0, y or 0, at or "CENTER"
	if rel ~= self.rel or side ~= self.side or x ~= self.x or y ~= self.y or at ~= self.at then
		self.rel, self.side, self.x, self.y, self.at = rel, side, x, y, at
		self.tex:ClearAllPoints()
		self.tex:SetPoint("CENTER", rel, at, x, y)
		self.tex:SetSize(side, side)
	end
end

function Round:State(hover, pressed, off)
	local state = off and "off" or pressed and "pressed" or hover and "lit" or "rest"
	if not BH.Piece(self.kind .. "_" .. state) then
		state = "rest"
	end
	if state ~= self.state then
		self.state = state
		BH.Whole(self.tex, self.kind .. "_" .. state)
	end
end

function Round:SetShown(on)
	self.tex:SetShown(on and true or false)
end

function BL.Round(host, kind, share, layer, sub)
	local r = setmetatable({ kind = kind, share = DATA.share[share] or 1,
		tex = host:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0) }, Round)
	r:State(false, false, false)
	if Kit.RegisterTexture then
		Kit:RegisterTexture(r.tex)   -- (Dark Mode's shade)
	end
	return r
end

--------------------------------------------------------------------------------
-- A piece whole, and a piece in a line of text
--------------------------------------------------------------------------------
function BL.Piece(tex, name, across, share)
	BH.Whole(tex, name)
	local side = across / (share and DATA.share[share] or 1)
	tex:SetSize(side, side)
	return side
end

function BL.Inline(name, size)
	local p, file, aw, ah = BH.Piece(name)
	if not p then
		return ""
	end
	return ("|T%s:%d:%d:0:0:%d:%d:%d:%d:%d:%d|t"):format(file, size, size, aw, ah, p[1], p[3], p[2], p[4])
end
