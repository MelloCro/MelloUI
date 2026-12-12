--------------------------------------------------------------------------------
-- MelloUI Oldschool - the minimap's "Book frame" as ChatGPT painted it (2.1.117; the user, 2026-12-08: "can we rework
-- the Minimap, the ingame one deviates from the Concept too much ... it loses the depth, detail and slight 3d effect
-- that it has on the concept"; docs/plans/minimap-rework.md)
--
-- ChatGPT's painting of the minimap's frame, used as made (Media/Minimap/frame.tga, cut by Tools/make_book_minimap.py;
-- its numbers Media/MinimapBook.lua, ns.MinimapBookData), and the round buttons ChatGPT painted for it
-- (Media/Minimap/parts.tga: Kit.BookHud's further sheet, drawn by BH.Icon / BH.Button as "b_<name>" and "disc_<name>").
-- The painting is ONE picture: the iron rails, the brass caps and brackets, the crimson cloth with the parchment label
-- and the time plate, the two corner buttons, the map's opening with its black line and its rounded corners, and the
-- services channel under it. It is laid UNDER the map (the client draws a frame one level under the map wherever the
-- map's mask lets it through, and the map's own children -- Services' bar and its buttons -- over it), and the ring
-- round the opening (its line, its rounded corners and the shade the frame throws on the map) is laid again OVER the
-- map, the same pixels of the same file in the same place. MinimapKit.lua's Book look (Gild) measures and lays it.
--   Kit.BookMinimap.data              ns.MinimapBookData (frames.frame: with the channel; frames.closed: closing under
--                                     the map; px of frame.tga -- box, open, label, time, channel, discs)
--   Kit.BookMinimap.Frame(under, over) -> f   the painting on `under` (a frame under the map), its opening's ring on
--                                     `over` (a frame over it); textures made on its first lay
--     f:Lay(rect, which, w, h) -> u   the painting `which` ("frame", "closed") with its rails' outer edges on rect's
--                                     top left, w units wide (the units a px of the file stand for follow) and h tall:
--                                     from its top down, its even channel again (turned over and back) under a taller
--                                     one, its own foot over the end (Kit.BookHud's sheet); -> the units a file px,
--                                     nil while w or h is not above 0 (nothing shown)
--     f:Hide()
--   Kit.BookMinimap.OVER              file px round the opening laid again over the map
--   Kit.BookMinimap.Bar(host) -> b    (2.1.117) Services' bar standing alone under the closed frame (Services not
--                                     merged): ChatGPT's painting of the frame's channel as its own piece
--                                     (Media/Minimap/bar.tga, DATA.bar), on `host` (Services' bar) under its buttons
--     b:Lay(rect, w, h) -> u          its rails' outer edges on rect's edges (w x h units), from its top down, the
--                                     channel's even band again under a taller one, its own foot over the end; -> the
--                                     units a file px, nil while w or h is not above 0 (nothing shown)
--     b:Hide()
--   Kit.BookMinimap.TrackerRise(width) -> units   (2.1.117) how far the Quest Tracker's painting (Kit.BookHud's sheet)
--                                     stands over the top of a tracker panel `width` units wide: its rails `out`
--                                     past the panel, its top caps' paint the sheet's `rise` over them -- what a
--                                     tracker hung under the minimap column adds to the column's gap; 0 while the
--                                     tracker's frame is not that painting (its parchment off)
--   Kit.BookMinimap.TrackerRiseLine() -> a, k   the same as rise = a + k x width (LayoutFit's model); nil without it
-- Nothing at load but the tables and the parts' sheet handed to Kit.BookHud.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.MinimapBookData
if not (BH and BH.On() and BH.Sheet and BH.AddSheet and DATA) then
	return
end
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Minimap\\"
local FILE = MEDIA .. "frame"
local BM = { data = DATA, media = MEDIA, OVER = 3 }
Kit.BookMinimap = BM

BH.AddSheet(MEDIA .. "parts", DATA.sheet[1], DATA.sheet[2], DATA.parts)

local Frame = {}
Frame.__index = Frame

function BM.Frame(under, over)
	return setmetatable({ under = under, over = over, sheets = {}, rings = {} }, Frame)
end

-- the painting's sheet (Kit.BookHud's), one a painting
local function Sheet(self, which)
	local s = self.sheets[which]
	if not s then
		s = BH.Sheet(self.under, "ARTWORK", 1, DATA.frames[which], FILE)
		self.sheets[which] = s
	end
	return s
end

local function Ring(self, i)
	local t = self.rings[i]
	if not t then
		t = self.over:CreateTexture(nil, "ARTWORK", nil, i)
		t:SetTexture(FILE)
		self.rings[i] = t
	end
	return t
end

-- the file's columns x0 .. x1 and rows v0 .. v1 where the painting's rows y0 .. y1 lie (px of the file; the
-- painting's box on rect's top left, u units a px)
local function Place(t, rect, S, u, x0, y0, x1, y1, v0, v1)
	local W, H = S.size[1], S.size[2]
	t:SetTexCoord(x0 / W, x1 / W, v0 / H, v1 / H)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", rect, "TOPLEFT", (x0 - S.box[1]) * u, -(y0 - S.box[2]) * u)
	t:SetSize(math.max((x1 - x0) * u, 0.01), math.max((y1 - y0) * u, 0.01))
	t:Show()
end

function Frame:Lay(rect, which, w, h)
	local S = DATA.frames[which]
	if not (S and w and h and w > 0 and h > 0) then
		self:Hide()
		return nil
	end
	local s = Sheet(self, which)
	for _, other in pairs(self.sheets) do
		if other ~= s then
			other:Hide()
		end
	end
	if not s:Lay(rect, 0, false, w, h) then
		self:Hide()
		return nil
	end
	local u = w / (S.box[3] - S.box[1])
	-- the opening's ring over the map: the painting's own rows round it ...
	local o, g = S.open, BM.OVER
	local x0, y0, x1, y1 = o[1] - g, o[2] - g, o[3] + g, o[4] + g
	Place(Ring(self, 1), rect, S, u, x0, y0, x1, y1, y0, y1)
	-- ... and where the painting's foot lies over the opening's lower end (the closed frame's: its line and its lower
	-- corners), that foot's rows over them, as the sheet lays it under the map (at its last row less its fade)
	local last = S.box[2] + h / u - (S.box[4] - S.foot)
	local at = last - S.fade
	local a, b = math.max(y0, at), math.min(y1, at + S.foot_rows)
	if b > a then
		Place(Ring(self, 2), rect, S, u, x0, a, x1, b, S.foot_at + (a - at), S.foot_at + (b - at))
	elseif self.rings[2] then
		self.rings[2]:Hide()
	end
	return u
end

function Frame:Hide()
	for _, s in pairs(self.sheets) do
		s:Hide()
	end
	for _, t in pairs(self.rings) do
		t:Hide()
	end
end

-- (2.1.117; the brain's decision 6, 2026-12-09) Services' bar under the closed frame: the bar's painting, Kit.BookHud's
-- sheet on the bar itself (under its buttons, its children)
local Bar = {}
Bar.__index = Bar

function BM.Bar(host)
	if not DATA.bar then
		return nil
	end
	return setmetatable({ sheet = BH.Sheet(host, "BACKGROUND", -2, DATA.bar, MEDIA .. DATA.bar.file) }, Bar)
end

function Bar:Lay(rect, w, h)
	local S = DATA.bar
	if not (w and h and w > 0 and h > 0 and self.sheet:Lay(rect, 0, false, w, h)) then
		self:Hide()
		return nil
	end
	return w / (S.box[3] - S.box[1])
end

function Bar:Hide()
	self.sheet:Hide()
end

-- (2.1.117; the brain, 2026-12-09: the tracker keeps the column's standard gap under its painting, not under its
-- frame) the painting's top over a tracker panel's: the rails as Kit.BookHud's tracker lays them (TrackerMixin:Lay's
-- out, the rim's band less its tuck), the caps' paint over the rails (HudBook's sheet.rise, measured by
-- Tools/make_book_hud.py), at the units a file px stands for at this width (BH.SheetBand's fourth value).
-- QuestTracker.lua's Glue / ColumnDrop and QuestieLook.lua's HangUnder add it to COLUMN_GAP.
-- (the same as a line for LayoutFit's model, which picks the tracker's width itself: rise = a + k x width; nil
--  without the painting)
function BM.TrackerRiseLine()
	local S = BH.data and BH.data.sheet
	if not (S and S.rise and S.box and BH.TrackerSheet and BH.TrackerSheet()) then
		return nil
	end
	local Rims = rawget(MelloUI, "Rims")
	local T = type(Rims) == "table" and Rims.T or nil
	local out = T and (T.band - T.tuck) or 3.5
	local k = S.rise / (S.box[3] - S.box[1])   -- (BH.SheetBand's units a file px: (width + 2 out) / the box's width)
	return out + 2 * out * k, k
end

function BM.TrackerRise(width)
	width = tonumber(width)
	local a, k = BM.TrackerRiseLine()
	if not (a and width and width > 0) then
		return 0
	end
	return a + k * width
end
