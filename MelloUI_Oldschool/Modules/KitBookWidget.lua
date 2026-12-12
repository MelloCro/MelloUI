--------------------------------------------------------------------------------
-- MelloUI Oldschool - the widget column's painted art (2.1.117; the user, 2026-12-08, of the concept WGT0: "1. Yey";
-- docs/plans/hud-meter-threat.md, docs/plans/design-overhaul.md)
--
-- ChatGPT's paintings of the concept's rows, used as made (Media/Widget, cut by Tools/make_book_widget.py; their
-- numbers Media/WidgetBook.lua, ns.WidgetBookData), for the one part that wears them: the widget column's rows in
-- the Book look (WidgetRowPainted.lua, the core's row dress).
--   Kit.BookWidget.Frame(host[, layer, sub]) -> s   a row's frame WHOLE -- its iron rail, the brass caps at its right
--                                     end, the dark stone -- laid by Kit.BookHud's sheet at ONE density whatever the
--                                     row's size (BH.Sheet with `cols`: its even middle cut short or turned over and
--                                     back across, its stone again down a tall row, its own foot over the end);
--                                     s:Lay(rect, 0, nil, w, h), s:Hide()
--   Kit.BookWidget.Round(host, kind, share[, layer, sub]) -> r   a round piece of parts.tga in its states (BH.Part):
--                                     "w_yes" / "w_no" / "w_coin" (share "coin": an answer coin, at rest, lit and
--                                     pressed), "w_badge" (share "badge"), "w_star_silver" / "w_star_gold" (shares
--                                     "star_silver" / "star_gold"); r:Lay(rel, across[, x, y, at]), r:State(hover,
--                                     pressed, off), r:Wear(kind)
--   Kit.BookWidget.Emblem(tex, kind) -> true   a row kind's emblem on `tex` (its round stone whole: the face's own
--                                     mask cuts it round), false for a kind it has none of
--   Kit.BookWidget.RING               the portrait ring's opening, of its width (the ring itself: Kit:BookCoin's
--                                     `whole` "w_ring" laid over the face)
-- The answer coins' glyphs are BH.Icon's ("w_" .. the core's glyph: "w_check", "w_pause" ...); the title plate is
-- Kit.BookHud's three-slice "w_plate" (BH.NewThree, BH.LayThree).
-- Nothing at load but the tables: every texture is made by the row that first wears them.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.WidgetBookData
if not (BH and BH.On() and BH.Sheet and BH.Part and DATA) then
	return
end
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Widget\\"
local BW = { data = DATA, media = MEDIA, RING = DATA.ring }
Kit.BookWidget = BW

BH.AddSheet(MEDIA .. "parts", DATA.sheet[1], DATA.sheet[2], DATA.parts)

function BW.Frame(host, layer, sub)
	return BH.Sheet(host, layer or "BACKGROUND", sub or 0, DATA.frame, MEDIA .. DATA.frame.file)
end

function BW.Round(host, kind, share, layer, sub)
	return BH.Part(host, kind, DATA.share[share] or 1, layer, sub)
end

function BW.Emblem(tex, kind)
	local name = type(kind) == "string" and "w_emb_" .. kind
	if not (name and BH.Piece(name)) then
		return false
	end
	BH.Whole(tex, name)
	return true
end

--------------------------------------------------------------------------------
-- (2.1.117) A role in the Book look: one painted medallion per role wherever a painted piece shows one (the brain,
-- 2026-12-09: the Dungeon Call card's take B and the role poll wear the same three) -- ChatGPT's DCC1 medallions,
-- Oldschool's own art (Media/Roles, cut by Tools/make_book_roles.py; their numbers Media/RolesBook.lua,
-- ns.RolesBookData), each whole in its gold ring.
--   Kit:BookRole(tex, role[, size]) -> true | false   `tex` wears the role's medallion (its file and coords; size:
--                                     units across, set when given -- the painting is round, one side); role
--                                     "TANK", "HEALER" or "DAMAGER", as the game names them. False (and `tex` as it
--                                     was) for any other role or without the art: the caller keeps its own. Its
--                                     state is the caller's (a role not yours: desaturated or faint, as it likes).
--------------------------------------------------------------------------------
local ROLES = ns.RolesBookData
local ROLE_PIECE = { TANK = "role_tank", HEALER = "role_healer", DAMAGER = "role_damager" }
local Secret = MelloUI.Safe.IsSecret
if ROLES then
	BH.AddSheet("Interface\\AddOns\\MelloUI_Oldschool\\Media\\Roles\\roles", ROLES.sheet[1], ROLES.sheet[2], ROLES.parts)
end

function Kit:BookRole(tex, role, size)
	if not (ROLES and tex) or Secret(role) or type(role) ~= "string" then
		return false
	end
	local piece = ROLE_PIECE[role]
	if not (piece and BH.Piece(piece)) then
		return false
	end
	BH.Whole(tex, piece)
	if type(size) == "number" and not Secret(size) then
		tex:SetSize(size, size)
	end
	return true
end
