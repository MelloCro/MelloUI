--------------------------------------------------------------------------------
-- MelloUI Oldschool - the damage meter's painted art (2.1.117; the brain's go for hud1, 2026-12-08: "build the
-- concept on the game's meter window"; docs/plans/hud-meter-threat.md, docs/plans/design-overhaul.md)
--
-- ChatGPT's paintings of the concept sheet 5's "Damage" panel, used as made (Media/Meter, cut by
-- Tools/make_book_meter.py; their numbers Media/MeterBook.lua, ns.MeterBookData), for the one part that wears them:
-- the game's damage meter windows in the Book look (DamageMeterPanel.lua's Book section).
--   Kit.BookMeter.Frame(host[, layer, sub]) -> f   a meter window's frame WHOLE -- its iron rails, the brass caps,
--                                     the stone band with its bracket and the settings seat, the stone body -- laid by
--                                     Kit.BookHud's sheet at ONE density whatever the window's size (BH.Sheet with
--                                     `cols`: its even middle cut short or turned over and back across, its body again
--                                     down a tall window, its own foot over the end). Two files of one layout: the
--                                     frame, and under it the body's stone alone (its alpha the game's Background
--                                     Transparency).
--     f:Lay(rect, w, h[, folded]) -> true   the rails' outer edges on `rect`'s, w by h units (its caller's to tell);
--                                     `folded`: the window folded to its header -- the band alone, down to its line,
--                                     rect as tall as BM.Band() says
--   Kit.BookMeter.Frame(host, layer, sub, true) -> f   the same painting from under its band (the breakdown window's:
--                                     no header; the band's line its top edge, the settings seat's ring above it left
--                                     out), laid as above with rect's top on that line
--     f:SetBody(alpha)                the body's stone this opaque
--     f:Hide()
--   Kit.BookMeter.Out(header) -> side, top, foot   how far the painting's rails stand past a meter window a side,
--                                     over its top and under its foot (units): its band's stone on the window's
--                                     `header` (the game's 32 units), the band's line under it, the rails clear of
--                                     the rows' troughs
--   Kit.BookMeter.Band() -> units     the painting's height folded (from the rails' top down to the band's line)
--   Kit.BookMeter.UnderIn(rows, foot) -> side, top, foot   the painting from under its band in from a window's edges
--                                     (units): a side as far as the meter window's painting stands past it (the two
--                                     meet edge to edge, the window beside it), the line over its list's top (`rows`
--                                     units under the window's top), the foot's rail clear of the list's end (`foot`
--                                     units over the window's foot)
--   Kit.BookMeter.Seat() -> in, down, brass   the settings seat's middle in from the rails' right and under their top,
--                                     the radius of its brass (units)
--   Kit.BookMeter.Bracket() -> units  the band's bracket in from the rails' right: the band's stone ends there
--   Kit.BookMeter.Round(host, kind, share[, layer, sub]) -> r   a round piece of parts.tga in its states (Kit.BookHud's
--                                     BH.Part): "meter_gear" (share "gear"), "meter_minus" / "meter_plus" (share
--                                     "minimize"); r:Lay(rel, across[, x, y, at]), r:State(hover, pressed), r:Wear(kind)
--   Kit.BookMeter.Icon(tex, kind, across) -> true   a type's icon whole on `tex` (the game's Enum.DamageMeterType;
--                                     the biggest icon `across` units wide), false for a type it has none of
--   Kit.BookMeter.FILL                the rows' fill (a status bar's texture: the game's colour over its grey)
-- The long pieces ("meter_trough", a row's trough; "meter_plate_rest" / "_lit" / "_pressed", the session switch's
-- plate) are Kit.BookHud's three-slices (BH.NewThree, BH.LayThree).
-- Nothing at load but the tables: every texture is made by the part that first lays it.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.MeterBookData
if not (BH and BH.On() and BH.Sheet and DATA) then
	return
end
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Meter\\"
local D = DATA.frame
local U = D.unit   -- units a px of the frame's file
local BM = { data = DATA, media = MEDIA, FILL = MEDIA .. DATA.fill.file }
Kit.BookMeter = BM

BH.AddSheet(MEDIA .. "parts", DATA.sheet[1], DATA.sheet[2], DATA.parts)

-- the room the rows' troughs keep from the rails' inside a side (units: their ends lie 3 in from the window's edges)
BM.ROW_ROOM = 2
-- the room under the rows' list (the game's: 6 units over the window's foot) the foot's rail keeps clear
BM.FOOT_ROOM = 1

--------------------------------------------------------------------------------
-- The frame
--------------------------------------------------------------------------------
local Frame = {}
Frame.__index = Frame

-- (the painting from under its band: its first row the line's, the box's top there; the rest the painting's)
local UNDER = setmetatable({ row0 = D.under, box = { D.box[1], D.under, D.box[3], D.box[4] } }, { __index = D })

function BM.Frame(host, layer, sub, under)
	layer, sub = layer or "BACKGROUND", sub or 0
	local data = under and UNDER or D
	return setmetatable({
		body = BH.Sheet(host, layer, sub, data, MEDIA .. D.body),
		frame = BH.Sheet(host, layer, sub + 2, data, MEDIA .. D.file),
	}, Frame)
end

function Frame:Lay(rect, w, h, folded)
	if folded then
		self.body:Hide()
	else
		self.body:Lay(rect, 0, nil, w, h)
	end
	return self.frame:Lay(rect, 0, nil, w, h)
end

function Frame:SetBody(alpha)
	self.body:SetAlpha(alpha)
end

function Frame:Hide()
	self.body:Hide()
	self.frame:Hide()
end

--------------------------------------------------------------------------------
-- Its numbers, units
--------------------------------------------------------------------------------
function BM.Out(header)
	local top = (D.band[1] + D.band[2]) / 2 - header / 2
	-- a side: the rail's inside (page[1] from the rails' outer edge) ROW_ROOM past the troughs' ends, 3 units in from
	-- the window's edge; the foot: its rail's inside clear of the list's end, 6 units over the window's foot
	local side = D.page[1] - 3 + BM.ROW_ROOM
	local foot = D.page[4] - 6 + BM.FOOT_ROOM
	return side, top, foot
end

function BM.Band()
	return (D.line - D.box[2]) * U
end

-- (a row's trough stands 1 unit over the row: the game's shadow band, 2 over its bar, 1 under the row's top)
function BM.UnderIn(rows, foot)
	local side = BM.Out(0)
	return side, rows - 1 - BM.ROW_ROOM - (D.line - D.under) * U, foot - BM.FOOT_ROOM - D.page[4]
end

function BM.Seat()
	return D.seat[1], D.seat[2], D.seat[4]
end

function BM.Bracket()
	return D.bracket
end

--------------------------------------------------------------------------------
-- The pieces
--------------------------------------------------------------------------------
function BM.Round(host, kind, share, layer, sub)
	return BH.Part(host, kind, DATA.share[share] or 1, layer, sub)
end

-- the game's types (Enum.DamageMeterType: 0 damage done, 1 its per second, 2 healing done, 3 its per second, 4
-- absorbs, 5 interrupts, 6 dispels, 7 damage taken, 8 avoidable damage taken, 9 deaths, 10 enemy damage taken)
BM.ICONS = { [0] = "damage", "damage", "healing", "healing", "absorbs", "interrupts", "dispels", "taken", "avoidable",
	"deaths", "enemy" }

function BM.Icon(tex, kind, across)
	local name = type(kind) == "number" and BM.ICONS[kind]
	if not name then
		return false
	end
	BH.Whole(tex, "meter_icon_" .. name)
	local side = across / DATA.share.icon
	tex:SetSize(side, side)
	return true
end
