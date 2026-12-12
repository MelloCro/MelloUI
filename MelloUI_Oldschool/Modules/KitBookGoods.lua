--------------------------------------------------------------------------------
-- MelloUI Oldschool - the goods windows' own pieces (2.1.117; docs/plans/windows-sheet3.md)
--
-- What the trade, merchant, bank and auction house windows wear inside the shared window shell (Kit.BookWindow) that
-- the shell has no piece for: ChatGPT's paintings, cut by Tools/make_book_goods.py (Media/Goods; its numbers
-- Media/GoodsBook.lua, ns.GoodsBookData) -- the item card and the money plate from the shell's own pieces sheet, the
-- second medallion ring from the shell's frame, the trade's divider, glow and tick from concept sheet 3's trade
-- window. One system for the four windows; each piece is laid where a game region stands (kit skins replace, never
-- add), on a host the panel gives it:
--   G.Card(host, layer, sub) -> c      an item's card: a row's dark stone in its brass edge (the item's slot is the
--                                      shell's square on the game's button) -- c:Lay(rect, h) on rect's left and right,
--                                      h units deep; c:Lit(on) its lit face; c:SetShown(on)
--   G.Money(host, layer, sub) -> m     the parchment money plate in its brass, its box on the game's money box:
--                                      m:Lay(rect); m:SetShown(on)
--   G.Ring(host, layer, sub) -> r      a medallion ring as the frame's own (BH.Part): r:Lay(portrait, across) -- its
--                                      dark inside `across` units, on the portrait's middle
--   G.Divider(host, layer, sub) -> v   the trade's iron divider and its swap medallion: v:Lay(rect) -- the rail from
--                                      rect's top to its foot on its middle, the medallion halfway; v:SetShown(on)
--   G.Glow(host, layer, sub) -> g      the green light round a side that accepted, its bright line on rect's edges:
--                                      g:Lay(rect); g:SetShown(on)
--   G.Tick(host, layer, sub) -> t      the accepted side's tick (a texture of ours, whole, its size the piece's)
-- Every texture is ours (MelloUI.Kept.pieceOf) and shaded by Dark Mode (Kit:RegisterTexture). Nothing at load but
-- the sheet's numbers: every texture is made by the panel that first lays it.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.GoodsBookData
if not (BH and BH.On() and BH.Part and Kit.BookWindow and DATA) then
	return
end
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Goods\\"
local pieceOf = MelloUI.Kept.pieceOf
local Number = MelloUI.Safe.Number

local G = { data = DATA, share = DATA.share }
Kit.BookGoods = G

BH.AddSheet(MEDIA .. DATA.parts_file, DATA.sheet[1], DATA.sheet[2], DATA.parts)   -- (its name carries its content's
-- hash: Tools/make_book_goods.py)

local function Own(t)
	pieceOf[t] = true
	if Kit.RegisterTexture then
		Kit:RegisterTexture(t)
	end
	return t
end

local function OwnAll(list)
	for _, t in ipairs(list) do
		Own(t)
	end
	return list
end

local function Height(rect)
	local ok, h = pcall(rect.GetHeight, rect)
	h = ok and Number(h)
	return (h and h > 0) and h or nil
end

local function Show(list, on)
	on = on and true or false
	for _, t in ipairs(list) do
		t:SetShown(on)
	end
end

--------------------------------------------------------------------------------
-- The item card
--------------------------------------------------------------------------------
local Card = {}
Card.__index = Card

function G.Card(host, layer, sub)
	return setmetatable({ three = OwnAll(BH.NewThree(host, layer or "BACKGROUND", sub or 0)), lit = false }, Card)
end

function Card:Lay(rect, h)
	local name = self.lit and "goods_card_lit" or "goods_card_rest"
	if rect ~= self.rect or h ~= self.h or name ~= self.name then
		self.rect, self.h, self.name = rect, h, name
		BH.LayThree(self.three, name, rect, h)
	end
end

function Card:Lit(on)
	on = on and true or false
	if on ~= self.lit then
		self.lit = on
		if self.rect then
			self:Lay(self.rect, self.h)
		end
	end
end

function Card:SetShown(on)
	Show(self.three, on)
end

--------------------------------------------------------------------------------
-- The money plate: its brass box on the game's box (share.money of its depth), its caps a little past its sides
--------------------------------------------------------------------------------
local Money = {}
Money.__index = Money

function G.Money(host, layer, sub)
	return setmetatable({ three = OwnAll(BH.NewThree(host, layer or "BACKGROUND", sub or 0)) }, Money)
end

function Money:Lay(rect)
	local h = Height(rect)
	if h and (rect ~= self.rect or h ~= self.h) then
		self.rect, self.h = rect, h
		local depth = h / G.share.money
		BH.LayThree(self.three, "goods_money", rect, depth, (depth - h) / 2)
	end
end

function Money:SetShown(on)
	Show(self.three, on)
end

--------------------------------------------------------------------------------
-- The ring: the frame's own medallion ring, alone
--------------------------------------------------------------------------------
function G.Ring(host, layer, sub)
	local r = BH.Part(host, "goods_ring", G.share.ring, layer or "BACKGROUND", sub or 0)
	pieceOf[r.tex] = true
	return r
end

--------------------------------------------------------------------------------
-- The divider: the rail standing on rect's middle from its top to its foot (its rounded ends whole, its even middle
-- drawn out), the swap medallion on it halfway
--------------------------------------------------------------------------------
local Divider = {}
Divider.__index = Divider

function G.Divider(host, layer, sub)
	layer, sub = layer or "ARTWORK", sub or 0
	local v = setmetatable({ three = OwnAll(BH.NewThree(host, layer, sub)),
		swap = Own(host:CreateTexture(nil, layer, nil, math.min(sub + 1, 7))) }, Divider)
	BH.Whole(v.swap, "goods_swap")
	v.swap:SetSize(BH.Size("goods_swap"))
	return v
end

function Divider:Lay(rect)
	if rect ~= self.rect then
		self.rect = rect
		BH.LayThreeDown(self.three, "goods_divider", rect, (BH.Size("goods_divider")))
		self.swap:ClearAllPoints()
		self.swap:SetPoint("CENTER", rect, "CENTER")
	end
end

function Divider:SetShown(on)
	Show(self.three, on)
	self.swap:SetShown(on and true or false)
end

--------------------------------------------------------------------------------
-- The glow: a frame of light, its corners whole, its sides drawn out, its middle empty -- eight textures; its bright
-- line (share.glow_out in from its outer edge) on rect's edges
--------------------------------------------------------------------------------
local Glow = {}
Glow.__index = Glow
local GLOW = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }

function G.Glow(host, layer, sub)
	local t = {}
	for i = 1, #GLOW do
		t[i] = host:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
	end
	return setmetatable({ t = OwnAll(t) }, Glow)
end

function Glow:Lay(rect)
	if rect == self.rect then
		return
	end
	self.rect = rect
	local p, file, aw, ah = BH.Piece("goods_glow")
	local c = p[7]
	local cu = c * p[5] / (p[3] - p[1])   -- the corner's side, units
	local out = G.share.glow_out
	local u = { p[1] / aw, (p[1] + c) / aw, (p[3] - c) / aw, p[3] / aw }
	local v = { p[2] / ah, (p[2] + c) / ah, (p[4] - c) / ah, p[4] / ah }
	-- [piece] = its columns and rows of the cut (1..3 each)
	local cell = { { 1, 1 }, { 2, 1 }, { 3, 1 }, { 1, 2 }, { 3, 2 }, { 1, 3 }, { 2, 3 }, { 3, 3 } }
	local t = self.t
	for i, at in ipairs(GLOW) do
		local tex = t[i]
		local col, row = cell[i][1], cell[i][2]
		tex:SetTexture(file)
		tex:SetTexCoord(u[col], u[col + 1], v[row], v[row + 1])
		tex:ClearAllPoints()
		if col ~= 2 and row ~= 2 then
			tex:SetSize(cu, cu)
			tex:SetPoint(at, rect, at, (col == 1 and -out or out), (row == 1 and out or -out))
		end
	end
	-- the sides between the corners
	t[2]:SetPoint("TOPLEFT", t[1], "TOPRIGHT")
	t[2]:SetPoint("BOTTOMRIGHT", t[3], "BOTTOMLEFT")
	t[7]:SetPoint("TOPLEFT", t[6], "TOPRIGHT")
	t[7]:SetPoint("BOTTOMRIGHT", t[8], "BOTTOMLEFT")
	t[4]:SetPoint("TOPLEFT", t[1], "BOTTOMLEFT")
	t[4]:SetPoint("BOTTOMRIGHT", t[6], "TOPRIGHT")
	t[5]:SetPoint("TOPLEFT", t[3], "BOTTOMLEFT")
	t[5]:SetPoint("BOTTOMRIGHT", t[8], "TOPRIGHT")
end

function Glow:SetShown(on)
	Show(self.t, on)
end

--------------------------------------------------------------------------------
-- The tick
--------------------------------------------------------------------------------
function G.Tick(host, layer, sub)
	local t = Own(host:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0))
	BH.Whole(t, "goods_tick")
	t:SetSize(BH.Size("goods_tick"))
	return t
end
