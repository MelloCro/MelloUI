--------------------------------------------------------------------------------
-- MelloUI - Tooltip Panel
--
-- MelloUI's OWN tooltip in the book's look (MelloUI_Book's Oldschool style),
-- shown in place of every game tooltip (GameTooltip, ItemRefTooltip, the
-- comparison tooltips, other addons' GameTooltipTemplate tooltips), built from
-- scratch as ChatGPT's concepts are (2026-12-05, docs/plans/book-tooltip.md
-- step 12: the user on the reskins, "are you trying to reskin the default
-- tooltip or did you create it from scratch?" -> "Yes, from scratch" ->
-- "Build sketch 6"):
-- 2.1.117, the redo (the user, 2026-12-07, on the plate and banner of sketch 6:
-- players found them too busy -> "move away from it having the header and the
-- borders ... a stone version and a parchment version" -> "Yes, build it"):
--   B, the Parchment background: the Character Book's paper, dark brown ink;
--   C, without it: dark stone, cream text;
--   both a plain panel with the concepts' thin worn edge. The header: an
--   item's or spell's icon in its thin gold frame at the top left (a player's
--   class in its place, nothing for a creature), the name beside it as the
--   game wrote it, in the colour of what it means (a rarity, a reaction, a
--   class) on the material, a right-hand text (a spell's rank) quiet at the
--   right, a unit's level line quiet under the name, and one thin straight
--   rule under the title (from the text's column beside an icon).
-- 2.1.117, the Design Standard (docs/DESIGN-STANDARD.md; the user's overhaul
-- task of 2026-12-07, ChatGPT the design authority): the type, the inks, the
-- rule's and the health bar's colours are the standard's, asked of
-- MelloUI.Design by what a line is ("What a body line is": its role), what it
-- stands on (the look's material: light parchment, dark stone) and what it
-- means; the paddings and gaps are the standard's too (Media/TooltipBook.lua's
-- layout, written by Tools/make_book_tooltip.py from the standard's numbers):
-- the panel sized to its lines, each line's box as tall as its size with its
-- role's gap under it, a plain rule in a group's gap before the first Equip /
-- Use / Chance on hit line, a group's gap before Sell Price (its coins at the
-- right), a unit's health bar in its trough under the lines. Faces are taken
-- through MelloUI:SetFace (other alphabets in the game's faces).
-- 2.1.117, ChatGPT's painted panel (2026-12-08, docs/plans/design-overhaul.md,
-- "Tooltip built"; the user on the concepts against the rebuilt art: "using the
-- thing that he made for you ... depth, style, perfect positioning"): the panel
-- is ChatGPT's own painting -- the parchment (B) or the dark stone (C) inside
-- its twisted gilded rope with a knot a corner, shaded towards the rope -- laid
-- by Kit.BookChat's painted frame (Frame:Panel: the painting's sheet whole, its
-- even middle alone growing, the rope over it at its painted density); the
-- icon's frame, the rule, the health bar's trough and its neutral fill and the
-- "Equipped" tab are ChatGPT's too (Media/Tooltip, cut by
-- Tools/make_book_tooltip.py; numbers Media/TooltipBook.lua). The layout is the
-- whole-screen concept's tooltip, measured: the icon top left, the name and the
-- lines that end by the icon's foot beside it, the rest under it; NO rule under
-- the header -- one painted rule a tooltip, before the flavour text (without
-- one before the first Equip / Use line, never over the first line under the
-- icon; a unit's before the lines after its own). The thin worn edge, the plain
-- fill and the title's rule of the redo above went.
--
-- How (the PrettyTooltip way): the game's tooltip stays the game's. It is
-- filled, shown, faded and hidden as always, and every addon keeps hooking and
-- writing to it. Its lines are copied, each time it is filled or shown, onto
-- MelloUI's panel: a child frame of the tooltip (so it shows, fades, scales and
-- hides with it) above every part of it, opaque over its box. The tooltip is
-- given padding so its box is exactly the panel's (SetPadding: the screen's
-- clamp, the comparison tooltips beside it and other addons' frames hung on its
-- edges go by the panel's size). The game's own frame (NineSlice), its health
-- bar and its comparison label are faded while the panel shows (the panel's
-- own label on a small tab of the panel's paper or stone over it); nothing of
-- the game's is ever hidden.
-- Falls back to the game's own tooltip (the panel put away) while the tooltip
-- shows a part laid among its lines that the panel does not copy: an embedded
-- item, a widget set, a progress or quest bar, the bottom text. Frames other
-- addons hang on the tooltip are lifted over the panel.
-- Covers the group "tooltip": the Tooltip tweak module's backdrop colouring
-- acts only while this module is off. /ttdump.
--
-- Taint: nothing is ever written onto a game tooltip or its parts (no field, no
-- SetScript, no method replaced); what this file keeps lives in side tables
-- keyed by the frame. It follows them through HookScript, the tooltip data
-- post-calls and secure post-hooks (hooksecurefunc) of Show / SetShown on the
-- tooltips it dresses: the game's calls stay secure. Calls made on them: their
-- padding (SetPadding: a tooltip's own, as the game's quest list icon does),
-- and the alpha of their NineSlice, health bar and comparison label. Every read
-- is guarded: a text or colour the client hands over secret is passed on as it
-- is (SetText takes it) and never compared.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("TooltipPanel")
local hooksecurefunc, C_Timer = Perf.hooksecurefunc, Perf.C_Timer
-- one handler for every object it is hooked on, wrapped once
local Shared = Perf.Shared or function(_, fn) return fn end
local Kit = MelloUI.Kit

-- (one look) the core Tooltip's Background offers the painted skin's choices while this addon is loaded
do
	local tooltip = MelloUI.modules and MelloUI.modules.Tooltip
	if tooltip and tooltip.PaintedBackgrounds then
		tooltip.PaintedBackgrounds("The tooltips' background: Dark, the game's own, or (with Oldschool) Painted or Parchment.")
	end
end

local M = MelloUI:RegisterModule("TooltipPanel", {
	title = "Tooltip Kit",
	desc = "Tooltips in the book's look: paper or stone with a worn edge, the item's or spell's icon beside its name, the health bar in its trough.",
	window = { label = "Tooltips", desc = "Tooltips in the book's look: paper with the parchment, stone without.", tab = "HUD" },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local BOOK = ns.TooltipBookData   -- (Media/TooltipBook.lua)
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Tooltip\\"
-- (2.1.117, the Design Standard: docs/DESIGN-STANDARD.md, its corrections F1.6) the type, the inks and the rule's
-- colour are asked of MelloUI.Design by what a line is (its role), what it stands on (the look's material) and what
-- it means; this file keeps no face, size or colour of its own. The paper is the standard's light parchment, the
-- stone its dark stone
local Design = MelloUI.Design
BOOK.b.material, BOOK.c.material = "LP", "DS"
-- (without the standard's data nothing answers: one plain face then, so a text is never without one)
local FACE_TEXT = "Interface\\AddOns\\MelloUI\\Media\\Fonts\\NotoSans\\NotoSans-Regular.ttf"
local COINS = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon", "Interface\\MoneyFrame\\UI-CopperIcon" }
-- where the client sets a line in its box: the face's ascent over its ascent and descent (Noto Sans: 1069 / 1362; the
-- game's FRIZQT measured so, 965 / 1215 = 97 / 122 of its line), its capitals' share of the size (714 / 1000);
-- Alegreya's (a flavour text's face): 1016 / 1361 and 636 / 1000
local ASCENT = 1069 / 1362
local CAP_TEXT = 0.714
-- (measured in the user's game, 2026-12-05, 1440p, on the book's Alegreya: the client draws that face's capitals about
-- this share of the size higher than the model above puts them) a string in Alegreya is set that much lower so its
-- capitals land where the layout means them. Noto Sans takes none: measured in the test client's game, 2026-12-07
-- (the capture before_tooltip_item_01.png: the name, Noto Sans Bold at 15.36 units, laid with this lift, stood 2.4 px
-- under its place beside the icon -- its baseline 13 px under its string's top, the model's 12.06 rounded up to the
-- pixel). A role's record carries its face's (FIT.Role's `lift`). (The simulator draws every line lower still: its
-- line box is the face's whole line.)
local GAME_LIFT = 0.11
local NAME_GAP = 12        -- units at least between the name and a right-hand text on its line
local TAB_PAD, TAB_LIFT, TAB_IN = 14, 2, 20   -- the comparison tab: its label's room each side, its lift, its place (units)
-- a unit's lines: their numbers here, their functions with the reading of the game's tooltip ("A unit's lines")
local CARD = {
	CREST = 2.1,                     -- the crest's height in the text's capitals (the sketch's)
	CREST_GAP = 3,                   -- units each side of the crest
	SPACE = 4,                       -- units between the race and the faction without a crest
	SOFT = { 200 / 255, 196 / 255, 186 / 255 },   -- the race: a quieter white (the sketch's)
	-- a player's class in the icon's place: its square picture (the game's own CLASS_ICON_TCOORDS)
	EMBLEMS = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes",
	-- the faction crests: the file and its drawn part (the rest of the 64 px file is clear)
	CRESTS = {
		Horde = { "Interface\\TargetingFrame\\UI-PVP-Horde", 2 / 64, 38 / 64, 2 / 64, 38 / 64 },
		Alliance = { "Interface\\TargetingFrame\\UI-PVP-Alliance", 8 / 64, 32 / 64, 3 / 64, 39 / 64 },
	},
	UNIT = (Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit) or 2,
	QUEST = {},                      -- [a quest line's type in the tooltip data] = true: laid under the rule
}
do
	local LT = Enum and Enum.TooltipDataLineType
	CARD.QUEST[(LT and LT.QuestTitle) or 17] = true
	CARD.QUEST[(LT and LT.QuestObjective) or 8] = true
	CARD.QUEST[(LT and LT.QuestPlayer) or 18] = true
end

local active = false
local Secret = MelloUI.Safe.IsSecret
local Number = MelloUI.Safe.Finite
local Text = MelloUI.Safe.Text
local QI = MelloUI.QuestInk

-- The side tables (weak keys: a tooltip made by someone else and dropped takes its entries with it)
local views = setmetatable({}, { __mode = "k" })     -- [tooltip] = its panel and parts (MakeView)
local refused = setmetatable({}, { __mode = "k" })   -- [tooltip] = true: never dressed (forbidden, not a GameTooltip)
local hooked = setmetatable({}, { __mode = "k" })    -- [tooltip] = true: its Show / SetShown / scripts followed
local barOf = setmetatable({}, { __mode = "k" })     -- [the game's health bar] = the view showing it
local lifted = setmetatable({}, { __mode = "k" })    -- [another addon's frame on a tooltip] = true once seen (/ttdump)
-- the measuring and the laying past what a string reads of itself ("Measuring", "A title on the body", "Following the
-- game's lines"): one table, its functions declared further down (Lay is near Lua's 60 upvalues)
local FIT = { spec = {}, of = setmetatable({}, { __mode = "k" }), NAME_LONG = 420 }
-- the type: [role] = its record (FIT.Role), [our string] = the record it wears (FIT.Dress)
FIT.roles, FIT.typed = {}, setmetatable({}, { __mode = "k" })
FIT.plainRoles = {}                              -- a role's record while the standard has not answered (FIT.Role)
FIT.worn = setmetatable({}, { __mode = "k" })    -- [our string] = the look it was faced in (its shadow is the look's)
FIT.ALEGREYA = { 1016 / 1361, 0.636 }
FIT.BC = Kit and Kit.BookChat   -- (the painted frame: the panel's parchment / stone in its rope, the tab)

-- a yes / no the client may hand over secret: a plain yes only
local function Yes(v)
	return not Secret(v) and v == true
end

-- the look worn: B on the parchment, C without
local function LookKey()
	return (Kit.ParchmentOn and Kit:ParchmentOn("tooltip")) and "b" or "c"
end

--------------------------------------------------------------------------------
-- The pieces. A whole one is drawn at its size (px times P); a repeating one
-- is cut by the client (its slice margins, Tiled) inside a box of its own (an
-- empty texture: the anchors), its own scale the art's density, the box grown
-- by its one px of wrap each side.
--------------------------------------------------------------------------------
-- a part of parts.tga on a texture: its box (px of the file)
function FIT.Part(tex, box)
	local sheet = BOOK.shared.sheet
	tex:SetTexture(MEDIA .. "parts")
	tex:SetTexCoord(box[1] / sheet[1], box[3] / sheet[1], box[2] / sheet[2], box[4] / sheet[2])
end

-- A strip: a piece repeated along its length, its depth the art's own (the rules, the trough). Laid as crops of the
-- art side by side, each a texture of its own at a size given here: its ends (the margins) whole at the ends, its
-- middle repeated between them. (The client's own slicing measured its
-- tiles otherwise than their box in the user's game, 2026-12-05: the banner's cloth repeated in its depth, a band of
-- stone across it; a crop at a size is what the caps and corners are, and they draw true.) The parts are made as a strip
-- first needs them and kept.
local function Strip(host, layer, sub, blend, horiz)
	return { host = host, layer = layer, sub = sub, blend = blend, horiz = horiz, segs = {}, used = 0 }
end

local function StripArt(st, piece, s)
	st.piece, st.s, st.file = piece, s, MEDIA .. piece.file
	for i = 1, #st.segs do
		st.segs[i]:SetTexture(st.file)
	end
end

local function StripPart(st, i, panel, x, y, w, h, u0, u1, v0, v1)
	local t = st.segs[i]
	if not t then
		t = st.host:CreateTexture(nil, st.layer, nil, st.sub)
		if st.blend then
			t:SetBlendMode(st.blend)
		end
		t:SetTexture(st.file)
		st.segs[i] = t
	end
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
	t:SetSize(w, h)
	t:SetTexCoord(u0, u1, v0, v1)
	t:Show()
end

-- part n of a strip: `size` units long, `at` units along it from (x, y), the art's a0 .. a1 along it (its whole depth)
local function StripAt(st, n, panel, x, y, w, h, at, size, a0, a1)
	if st.horiz then
		StripPart(st, n, panel, x + at, y, size, h, a0, a1, 0, st.piece.v)
	else
		StripPart(st, n, panel, x, y + at, w, size, 0, st.piece.u, a0, a1)
	end
end

-- the strip laid on (x, y) w by h units from the panel's TOPLEFT, grown by one px each side
local function LayStrip(st, panel, x, y, w, h)
	local p, s = st.piece, st.s
	x, y, w, h = x - s, y - s, math.max(w, 0) + 2 * s, math.max(h, 0) + 2 * s
	local mg = p.margins
	local horiz = st.horiz
	local px, pu = horiz and p.w or p.h, horiz and p.u or p.v   -- along the strip: its px, its share of the file
	local lo, hi = horiz and mg[1] or mg[2], horiz and mg[3] or mg[4]
	local len = horiz and w or h
	local k = pu / px   -- the file's share of one px
	StripAt(st, 1, panel, x, y, w, h, 0, lo * s, 0, lo * k)
	local n = 1
	local tile = (px - lo - hi) * s
	local at, left = lo * s, len - (lo + hi) * s
	while tile > 0 and left > 0.01 do
		local part = math.min(tile, left)
		n = n + 1
		StripAt(st, n, panel, x, y, w, h, at, part, lo * k, (lo + part / s) * k)
		at, left = at + part, left - part
	end
	n = n + 1
	StripAt(st, n, panel, x, y, w, h, len - hi * s, hi * s, (px - hi) * k, pu)
	for i = n + 1, st.used do
		st.segs[i]:Hide()
	end
	st.used = n
end

local function HideStrip(st)
	for i = 1, st.used do
		st.segs[i]:Hide()
	end
	st.used = 0
end

--------------------------------------------------------------------------------
-- The ink: B brown ink (QuestInk's parchment rule, the concept's ink for light
-- text), names in their own colour deepened for the paper; C cream text, the
-- concept's green and gold, names in their own colour (a white one cream); both
-- a quiet ink for a unit's level line and a spell's rank
--------------------------------------------------------------------------------
local function Lin(c)
	return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end
local function Srgb(c)
	return c <= 0.0031308 and c * 12.92 or 1.055 * c ^ (1 / 2.4) - 0.055
end

-- a colour's hue at linear luminance `to` (QuestInk's way)
local function Deepen(r, g, b, to)
	local R, G, B = Lin(r), Lin(g), Lin(b)
	local L = 0.2126 * R + 0.7152 * G + 0.0722 * B
	if L <= to then
		return r, g, b
	end
	local k = to / L
	return Srgb(R * k), Srgb(G * k), Srgb(B * k)
end

-- (2.1.117, the Design Standard) A colour the game or an addon gave a line, as the standard's on the look's material:
-- what the colour means is told from the game's own colours -- its white and its ordinary gold are the text ink (a
-- spell's description is no longer yellow), a grey the quiet inks, its green a Use / Equip effect's, its red an unmet
-- requirement's, an item quality's and a class's their own rows. Any other colour keeps its hue: deepened for the
-- paper (QuestInk's way), as it is on the stone. A name's colour (`name`) is a rarity's or a class's before it is a
-- line's: the game's uncommon green is all but its effect green, a poor item's grey a grey. nil without the
-- standard's data (the concepts' inks then).
do
	local QUALITY, CLASS = {}, {}   -- the game's colour tables, read once: { r, g, b, the standard's name of it }
	local function Near(a, b)
		return math.abs(a - b) < 0.02
	end
	local function Known(list, r, g, b)
		for i = 1, #list do
			local c = list[i]
			if Near(c[1], r) and Near(c[2], g) and Near(c[3], b) then
				return c[4]
			end
		end
		return nil
	end
	local function Fill()
		FIT.knownRead = true
		local q = rawget(_G, "ITEM_QUALITY_COLORS")
		for i = 0, 6 do
			local c = i ~= 1 and type(q) == "table" and q[i]   -- (common is white: the text ink)
			if type(c) == "table" and Number(c.r) and Number(c.g) and Number(c.b) then
				QUALITY[#QUALITY + 1] = { c.r, c.g, c.b, i }
			end
		end
		local cc = rawget(_G, "RAID_CLASS_COLORS")
		for file, c in pairs(type(cc) == "table" and cc or {}) do
			if type(c) == "table" and Number(c.r) and Number(c.g) and Number(c.b) and file ~= "PRIEST" then
				CLASS[#CLASS + 1] = { c.r, c.g, c.b, file }
			end
		end
	end

	-- a rarity's or a class's own row (nil: the colour is neither's). `poor`: the poor grey too (a line's grey is a
	-- quiet ink, told by its lightness)
	local function Meaning(mat, r, g, b, poor)
		if not FIT.knownRead then
			Fill()
		end
		local q = Known(QUALITY, r, g, b)
		if q and (q >= 2 or poor) then
			return Design:Game("quality", q, mat)
		end
		local class = Known(CLASS, r, g, b)
		if class then
			return Design:Game("class", class, mat)
		end
		return nil
	end

	function FIT.Tone(look, r, g, b, name)
		local mat = look.material
		if not (Design and Design:Ready()) then
			return nil
		end
		if not (r and g and b) then
			return Design:Ink(mat, "PrimaryText")
		end
		if name then
			local nr, ng, nb = Meaning(mat, r, g, b, true)
			if nr then
				return nr, ng, nb
			end
		end
		local mx, mn = math.max(r, g, b), math.min(r, g, b)
		if (mx > 0 and (mx - mn) / mx or 0) < 0.25 then
			return Design:Ink(mat, (mx >= 0.8 and "PrimaryText") or (mx >= 0.7 and "SecondaryText") or "MutedText")
		end
		if r < 0.3 and g > 0.9 and b < 0.3 then
			return Design:Game("line", "Use effect", mat)
		end
		if r > 0.95 and g > 0.75 and g < 0.9 and b < 0.15 then
			return Design:Ink(mat, "PrimaryText")
		end
		if r > 0.9 and g < 0.2 and b < 0.2 then
			return Design:Game("line", "Requirement unmet", mat)
		end
		local kr, kg, kb = Meaning(mat, r, g, b, false)
		if kr then
			return kr, kg, kb
		end
		if look.ink then
			if QI and QI.InkOf then
				return QI.InkOf(r, g, b)
			end
			return Deepen(r, g, b, 0.055)
		end
		return r, g, b
	end
end

local function TextInk(look, r, g, b)
	local sr, sg, sb = FIT.Tone(look, r, g, b)
	if sr then
		return sr, sg, sb
	end
	if not (r and g and b) then
		r, g, b = 1, 1, 1
	end
	if look.ink then
		-- the paper is the Character Book's page, so its inks are the book's (QuestInk: the text ink, the faded ink
		-- for a grey, a colour's own hue deep enough to read); the concept's ink without QuestInk
		if QI and QI.InkOf then
			return QI.InkOf(r, g, b)
		end
		local mx, mn = math.max(r, g, b), math.min(r, g, b)
		local sat = mx > 0 and (mx - mn) / mx or 0
		if sat < 0.25 and mx >= 0.8 then
			return look.ink[1] / 255, look.ink[2] / 255, look.ink[3] / 255
		end
		return Deepen(r, g, b, 0.055)
	end
	if r > 0.95 and g > 0.95 and b > 0.95 then
		return look.cream[1] / 255, look.cream[2] / 255, look.cream[3] / 255
	end
	-- the game's green (an Equip / Use line, a set bonus)
	if r < 0.3 and g > 0.9 and b < 0.3 then
		return look.green[1] / 255, look.green[2] / 255, look.green[3] / 255
	end
	-- the game's gold (a spell's description, a quest's text): the concept's warmer gold
	if r > 0.95 and g > 0.75 and g < 0.9 and b < 0.1 then
		return look.gold[1] / 255, look.gold[2] / 255, look.gold[3] / 255
	end
	return r, g, b
end

local function NameInk(look, r, g, b)
	-- (the standard: a name's colour is its meaning's -- an item's rarity, a creature's reaction, a class -- on the
	-- material; a white one the text ink)
	-- (a gold title -- the game's ordinary colour of a window's or a button's tooltip -- is a heading)
	if r and g and b and r > 0.95 and g > 0.75 and g < 0.9 and b < 0.15 and Design and Design:Ready() then
		local hr, hg, hb = Design:Ink(look.material, "HeadingText")
		if hr then
			return hr, hg, hb
		end
	end
	local sr, sg, sb = FIT.Tone(look, r, g, b, true)
	if sr then
		return sr, sg, sb
	end
	if not (r and g and b) then
		r, g, b = 1, 1, 1
	end
	if look.ink then
		if r > 0.95 and g > 0.95 and b > 0.95 then
			return 42 / 255, 29 / 255, 18 / 255
		end
		-- (the rarity's hue kept: no gem carries it since the 2.1.117 redo -- the book's ink of the colour, as the body's)
		if QI and QI.InkOf then
			return QI.InkOf(r, g, b)
		end
		return Deepen(r, g, b, 0.055)
	end
	if r > 0.95 and g > 0.95 and b > 0.95 then
		return look.cream[1] / 255, look.cream[2] / 255, look.cream[3] / 255
	end
	return r, g, b
end

-- a line's colour as the game set it: nil while it reads secret
local function ColourOf(fs)
	local ok, r, g, b = pcall(fs.GetTextColor, fs)
	if not ok or Secret(r) or Secret(g) or Secret(b) or type(r) ~= "number" then
		return nil
	end
	return r, g, b
end

--------------------------------------------------------------------------------
-- The panel of one tooltip: made the first time it shows
--------------------------------------------------------------------------------
-- (every string starts on the game's tooltip font, so a text never meets a string with no font: the book's face is
-- set over it once the client reads the file -- a new font file needs a full restart, a /reload is not enough)
local function NewText(panel, layer)
	local fs = panel:CreateFontString(nil, layer or "ARTWORK")
	if _G.GameTooltipText then
		fs:SetFontObject(_G.GameTooltipText)
	end
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(false)
	return fs
end

-- the parchment / stone in its gilded rope, ChatGPT's painting as made: Kit.BookChat's painted frame lays it (the
-- panel's: Frame:Panel; the comparison tab's, one painting cut in nine: Frame:Sheet), from this folder's files
function FIT.FrameSet(panel, base)
	return FIT.BC.Frame(panel, "BACKGROUND", base or -8, MEDIA)
end

local function MakeView(tip)
	local panel = CreateFrame("Frame", nil, tip)
	panel:Hide()
	local v = { tip = tip, panel = panel, rows = {}, coins = {}, amounts = {}, coinUsed = {}, lineAt = {}, money = {} }
	v.frame = FIT.FrameSet(panel)
	-- the header: the icon in its frame; the rule between two groups of lines (FIT.Line); the health bar's trough
	v.icon = panel:CreateTexture(nil, "ARTWORK", nil, 1)
	v.ring = panel:CreateTexture(nil, "ARTWORK", nil, 2)
	v.sep = panel:CreateTexture(nil, "BORDER", nil, 2)
	v.trough = Strip(panel, "BORDER", 2, nil, true)
	-- the comparison tab: ChatGPT's small tab over the panel's top, the label on it
	v.tab = FIT.FrameSet(panel, -4)
	v.tabLabel = NewText(panel, "OVERLAY")
	-- the name, a right-hand text on its line, a unit's level line under it
	v.name = NewText(panel, "OVERLAY")
	v.nameRight = NewText(panel, "OVERLAY")
	v.sub = NewText(panel, "OVERLAY")
	-- the health bar: MelloUI's own, its value the game's bar's (SetValue takes a secret)
	local bar = CreateFrame("StatusBar", nil, panel)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	v.bar = bar
	-- a unit's lines (CARD): the faction crest, the lines' places
	v.crest = panel:CreateTexture(nil, "ARTWORK")
	v.plan = { place = {}, own = {}, rows = {}, made = 0, on = false }
	v.info = {}
	views[tip] = v
	return v
end

-- the strings whose face the client could not read yet (weak keys): tried again as the panel is laid
local faceOf = setmetatable({}, { __mode = "k" })
local sizeOf = setmetatable({}, { __mode = "k" })
local FACE_TRIES = 20   -- a tenth of a second apart while the GameTooltip shows, then on its next show

-- the face and size a string wears, kept for its unseen twin ("Measuring"): one key a face and size, made once
function FIT.Of(fs, face, size)
	local bySize = FIT.spec[face]
	if not bySize then
		bySize = {}
		FIT.spec[face] = bySize
	end
	local k = bySize[size]
	if not k then
		k = { face = face, size = size }
		bySize[size] = k
	end
	FIT.of[fs] = k
end

-- the material's shadow on a text (the standard: none on the paper, one hard pixel on the stone)
function FIT.Shadow(fs, look)
	if Design and Design:Ready() then
		Design:Shadow(fs, look.material)
	elseif look.shadow then
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 1)
	else
		fs:SetShadowOffset(0, 0)
	end
end

local function Face(v, fs, face, size, look)
	if MelloUI:SetFace(fs, face, size, "") then
		faceOf[fs], sizeOf[fs] = nil, nil
		FIT.Of(fs, face, size)
	else
		faceOf[fs], sizeOf[fs] = face, size
		FIT.of[fs] = nil
	end
	FIT.Shadow(fs, look)
end

-- A role's type (the standard's): its face's file, its size and line spacing in UI units, where the face sets its
-- capitals (asc, cap: Noto Sans', or Alegreya's for a flavour text). One record a role, made on its first ask
function FIT.Role(role)
	local t = FIT.roles[role]
	if t then
		return t
	end
	local face, size, gap
	if Design and Design:Ready() then
		local f, s, _, g = Design:Role(role)
		face, size, gap = f, s, g
	end
	if not face then
		-- (the standard has not answered: one plain record a role, kept apart, so a string is faced once and a lay
		--  makes nothing; the standard's record takes its place the lay after it answers)
		t = FIT.plainRoles[role]
		if not t then
			t = { role = role, face = FACE_TEXT, size = 13, gap = 2, asc = ASCENT, cap = CAP_TEXT, lift = 0 }
			FIT.plainRoles[role] = t
		end
		return t
	end
	t = { role = role, face = face, size = size or 13, gap = gap or 2, asc = ASCENT, cap = CAP_TEXT, lift = 0 }
	if t.face:find("Alegreya", 1, true) then
		t.asc, t.cap, t.lift = FIT.ALEGREYA[1], FIT.ALEGREYA[2], GAME_LIFT
	end
	FIT.roles[role] = t
	return t
end

-- a text of ours in a role's type: faced only where its role or the look changed (a string stays faced); its record
function FIT.Dress(v, fs, role, look)
	local t = FIT.Role(role)
	if FIT.typed[fs] ~= t or FIT.worn[fs] ~= v.key then
		FIT.typed[fs], FIT.worn[fs] = t, v.key
		Face(v, fs, t.face, t.size, look)
	end
	return t
end

-- (`plain`: the row is given a plain text -- one that stood on a game line in the game's font, FIT.Follow, wears its
-- role's face again)
local function Row(v, i, plain)
	local r = v.rows[i]
	if not r then
		r = { left = NewText(v.panel), right = NewText(v.panel), icon = v.panel:CreateTexture(nil, "ARTWORK") }
		r.right:SetJustifyH("RIGHT")
		v.rows[i] = r
	end
	if plain and r.followed then
		r.followed = nil
		FIT.typed[r.left], FIT.typed[r.right] = nil, nil
	end
	return r
end

local function Coin(v, i)
	local c = v.coins[i]
	if not c then
		c = v.panel:CreateTexture(nil, "ARTWORK")
		c:SetTexture(COINS[(i - 1) % 3 + 1])
		v.coins[i] = c
		v.amounts[i] = NewText(v.panel)
	end
	local a = v.amounts[i]
	FIT.Dress(v, a, "TooltipStatValue", BOOK[v.key])
	return c, a
end

-- the look worn on one panel: every piece's art and density (once a look)
local function Wear(v, key)
	v.key = key
	local look = BOOK[key]
	local shared = BOOK.shared
	-- (the panel and the tab are laid from the look's own paintings at each lay: FIT.LayFrame)
	FIT.Part(v.ring, shared.ring.box)
	StripArt(v.trough, shared.trough, shared.trough.px)
	FIT.Part(v.sep, look.rule)
	-- (the bar's fill: ChatGPT's neutral strip, in the standard's colour of what the unit is to the player, set at
	-- each lay: FIT.BarColour)
	v.bar:SetStatusBarTexture(MEDIA .. shared.fill.file)
	-- the header's type (the rows' is theirs by what each line is: FIT.RowRoles)
	FIT.Dress(v, v.tabLabel, "TooltipComparison", look)
	FIT.Dress(v, v.name, "ItemName", look)
	FIT.Dress(v, v.nameRight, "SpellRank", look)
	FIT.Dress(v, v.sub, "SpellRank", look)   -- (a unit's level line: the standard's N400 12, as a rank's)
end

--------------------------------------------------------------------------------
-- Reading the game's tooltip
--------------------------------------------------------------------------------
-- a tooltip's line (left or right), by the tooltip's own call or its global name
local function LineOf(tip, side, i)
	local fn = side == "L" and tip.GetLeftLine or tip.GetRightLine
	if fn then
		local ok, fs = pcall(fn, tip, i)
		if ok and fs then
			return fs
		end
	end
	local ok, name = pcall(tip.GetName, tip)
	name = ok and Text(name)
	return name and _G[name .. (side == "L" and "TextLeft" or "TextRight") .. i] or nil
end

-- a line's text: plain, secret (passed on as is) or nil (empty)
local function TextOf(fs)
	if not (fs and Yes(fs:IsShown())) then
		return nil
	end
	local ok, t = pcall(fs.GetText, fs)
	if not ok then
		return nil
	end
	if Secret(t) then
		return t, true
	end
	if type(t) ~= "string" or t == "" then
		return nil
	end
	return t, false
end

-- the text with its leading colour codes taken off (to read what a line says)
local function Bare(t)
	return (t:gsub("^|c%x%x%x%x%x%x%x%x", ""):gsub("^|cn[%w_]+:", ""))
end

local function StartsWith(t, p)
	return type(p) == "string" and p ~= "" and t:sub(1, #p) == p
end

local function IsTrigger(t)
	t = Bare(t)
	return StartsWith(t, _G.ITEM_SPELL_TRIGGER_ONEQUIP) or StartsWith(t, _G.ITEM_SPELL_TRIGGER_ONUSE)
		or StartsWith(t, _G.ITEM_SPELL_TRIGGER_ONPROC)
end

--------------------------------------------------------------------------------
-- What a body line is (the standard's roles, F1.6): told from the game's own words (its global strings, so every
-- language), never from one language's text. A hint of MelloUI's (W.TipHint) leans; a line with a right-hand text is
-- a label and its value; a Use / Equip / Chance on hit effect; a quoted flavour text; a set's bonus; a requirement; a
-- restriction (bound, unique, classes); any other line the game may wrap is prose (the body), one it may not a fact
-- (a stat's size).
--------------------------------------------------------------------------------
do
	-- [role] = the game's formats a line of it is written with
	local KINDS = {
		{ "TooltipSetBonus", { "ITEM_SET_BONUS", "ITEM_SET_BONUS_GRAY", "ITEM_SET_BONUS_NO_VALID_SPEC" } },
		{ "TooltipSetHeading", { "ITEM_SET_NAME" } },
		{ "TooltipRequirement", { "ITEM_MIN_LEVEL", "ITEM_MIN_SKILL", "ITEM_REQ_SKILL", "ITEM_REQ_REPUTATION",
			"ITEM_REQ_SPECIALIZATION", "ITEM_LEVEL_AND_MIN_LEVEL", "SPELL_REQUIRED_FORM", "SPELL_EQUIPPED_ITEM",
			"SPELL_EQUIPPED_ITEM_NOSPACE", "ITEM_REQ_ALLIANCE", "ITEM_REQ_HORDE" } },
		{ "TooltipRestriction", { "ITEM_BIND_ON_PICKUP", "ITEM_BIND_ON_EQUIP", "ITEM_BIND_ON_USE", "ITEM_BIND_QUEST",
			"ITEM_SOULBOUND", "ITEM_BIND_TO_ACCOUNT", "ITEM_ACCOUNTBOUND", "ITEM_BNETACCOUNTBOUND", "ITEM_UNIQUE",
			"ITEM_UNIQUE_MULTIPLE", "ITEM_UNIQUE_EQUIPPABLE", "ITEM_CONJURED", "ITEM_CLASSES_ALLOWED",
			"ITEM_RACES_ALLOWED", "ITEM_STARTS_QUEST", "ITEM_CANT_BE_DESTROYED" } },
	}
	local patterns = nil   -- { { role, pattern }, ... }: made at the first line read

	-- a game format as a pattern of the whole line (its arguments any text or number; nothing kept of them)
	local function Pattern(fmt)
		local p = fmt:gsub("%%%d+%$", "%%")   -- ("%1$s": the argument's number taken off)
		p = p:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0")
		p = p:gsub("%%s", ".+"):gsub("%%d", "%%d+")
		return "^" .. p .. "$"
	end

	local function Make()
		patterns = {}
		for _, kind in ipairs(KINDS) do
			for _, name in ipairs(kind[2]) do
				local fmt = rawget(_G, name)
				if type(fmt) == "string" and fmt ~= "" then
					local ok, p = pcall(Pattern, fmt)
					if ok then
						patterns[#patterns + 1] = { kind[1], p }
					end
				end
			end
		end
	end

	-- a plain line's role by the game's formats (nil: none of them)
	function FIT.KindOf(bare)
		if not patterns then
			Make()
		end
		for i = 1, #patterns do
			local ok, at = pcall(string.find, bare, patterns[i][2])
			if ok and at then
				return patterns[i][1]
			end
		end
		return nil
	end
end

-- a line added as a hint (W.TipHint and its kin: how to use a thing, never what it is)
function FIT.IsHint(tip, i)
	local W = MelloUI.Widgets
	return W and W.IsTipHint and W.IsTipHint(tip, i) and true or false
end

-- a body row's roles: its left text's, its right-hand text's (nil: none). `plain`: its left text where it reads;
-- kept on the row while that text stays (a refresh reads nothing again)
function FIT.RowRoles(r, plain, hint, hasRight, cand)
	if hint then
		return "TooltipHint"
	end
	if hasRight or r.money then
		return "TooltipStatLabel", "TooltipStatValue"
	end
	if not plain then
		return cand and "TooltipBody" or "TooltipStatLabel"
	end
	if r.said ~= plain or r.saidCand ~= cand then
		r.said, r.saidCand = plain, cand
		local bare = Bare(plain)
		local role
		if r.kind == "trigger" then
			role = StartsWith(bare, _G.ITEM_SPELL_TRIGGER_ONUSE) and "TooltipUseEffect" or "TooltipEquipEffect"
		elseif cand and #bare > 2 and bare:sub(1, 1) == "\"" and bare:sub(-1) == "\"" then
			role = "FlavourText"
		else
			role = FIT.KindOf(bare) or (cand and "TooltipBody" or "TooltipStatLabel")
		end
		r.saidRole = role
	end
	return r.saidRole
end

-- the item's sell price from the tooltip's data (the game writes it as text with coin pictures in it)
local function SellPrice(tip)
	local fn = tip.GetPrimaryTooltipData or tip.GetTooltipData
	if not fn then
		return nil
	end
	local ok, data = pcall(fn, tip)
	if not ok or type(data) ~= "table" or Secret(data) or type(data.lines) ~= "table" then
		return nil
	end
	local want = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
	for _, line in ipairs(data.lines) do
		if type(line) == "table" and line.type == want then
			return Number(line.price), Number(line.maxPrice)
		end
	end
	return nil
end

-- a part of the game's laid among its lines that the panel does not copy: the game's own tooltip shows instead
local function PoolActive(pool)
	if type(pool) ~= "table" or not pool.GetNumActive then
		return false
	end
	local ok, n = pcall(pool.GetNumActive, pool)
	n = ok and Number(n)
	return n ~= nil and n > 0
end

local function Shown(f)
	if type(f) ~= "table" or not f.IsShown then
		return false
	end
	local ok, s = pcall(f.IsShown, f)
	return ok and Yes(s)
end

local function FallsBack(tip)
	return not FIT.BC or Shown(tip.ItemTooltip) or Shown(tip.BottomFontString) or Shown(tip.widgetContainer)
		or PoolActive(tip.statusBarPool) or PoolActive(tip.progressBarPool)
end

-- frames other addons hang on the tooltip: lifted over the panel, so they show on it (a frame hung on the tooltip's
-- edges lands where it meant to: the tooltip's box is the panel's)
local KNOWN_KEYS = { "NineSlice", "StatusBar", "ItemTooltip", "CompareHeader", "CloseButton", "widgetContainer" }

local function LiftOthers(v, ...)
	local tip, panel = v.tip, v.panel
	local level = panel:GetFrameLevel()
	for i = 1, select("#", ...) do
		local f = select(i, ...)
		if f ~= panel then
			local known = false
			for _, k in ipairs(KNOWN_KEYS) do
				if tip[k] == f then
					known = true
					break
				end
			end
			if not known then
				local okN, name = pcall(f.GetName, f)
				name = okN and Text(name)
				if name and name:find("MoneyFrame%d+$") then
					known = true
				end
			end
			if not known and Shown(f) then
				lifted[f] = true
				local ok, l = pcall(f.GetFrameLevel, f)
				l = ok and Number(l)
				if l and l <= level then
					pcall(f.SetFrameLevel, f, level + 5)
				end
			end
		end
	end
end

-- the game's own texts and pictures of a tooltip faded (they show past the panel where its box is wider), and back
local quiet = setmetatable({}, { __mode = "k" })   -- [a game line, picture or money frame] = the view that faded it

-- (faded again at every lay where its alpha reads anything but 0: the client may show a line again as it fills the
-- tooltip anew, and nothing of the game's tooltip is ever seen with the panel on, the user's game 2026-12-05)
local function Gone(region)
	local ok, a = pcall(region.GetAlpha, region)
	if not ok or Number(a) ~= 0 then
		pcall(region.SetAlpha, region, 0)
	end
end

local function Quiet(v, region)
	if region then
		quiet[region] = v
		Gone(region)
	end
end

local function Unquiet(v)
	for region, owner in pairs(quiet) do
		if owner == v then
			quiet[region] = nil
			pcall(region.SetAlpha, region, 1)
		end
	end
end

-- a line's picture (the game's AddTexture: a reagent, a quest objective's mark, an addon's icon) copied onto its row,
-- at the size it has against the game's 12-unit text, as ours is 13.2; a picture far wider than tall (a separator
-- line) is left out
local ICON_GAP = 2

-- the line a picture of the tooltip stands on: the line it is anchored to, else the line its middle is level with
-- (the client places AddTexture's pictures itself); nil where neither reads
local function PictureLine(v, tip, n, reg)
	local okP, _, rel = pcall(reg.GetPoint, reg, 1)
	local li = okP and rel and v.lineAt[rel]
	if li then
		return li
	end
	local okT, top = pcall(reg.GetTop, reg)
	local okB, bottom = pcall(reg.GetBottom, reg)
	top, bottom = okT and Number(top), okB and Number(bottom)
	if not (top and bottom) then
		return nil
	end
	local mid = (top + bottom) / 2
	for i = 1, n do
		local lf = LineOf(tip, "L", i)
		if lf then
			local okT2, lt = pcall(lf.GetTop, lf)
			local okB2, lb = pcall(lf.GetBottom, lf)
			lt, lb = okT2 and Number(lt), okB2 and Number(lb)
			if lt and lb and mid <= lt + 1 and mid >= lb - 1 then
				return i
			end
		end
	end
	return nil
end

-- every shown picture of the tooltip copied onto its row (the game's faded); false where one stands on no body line
-- or its size does not read: the panel cannot show it, so the game's own tooltip shows instead (nothing lost). `shift`:
-- 1 while the title is the body's first line (its rows a line later: "A title on the body"), else 0
local function CopyIcons(v, tip, n, shift, ...)
	for i = 1, select("#", ...) do
		local reg = select(i, ...)
		local okT, kind = pcall(reg.GetObjectType, reg)
		if okT and kind == "Texture" and Shown(reg) then
			local li = PictureLine(v, tip, n, reg)
			local okS, w, h = pcall(reg.GetSize, reg)
			w, h = okS and Number(w), okS and Number(h)
			if not (li and li >= 2 and w and h) then
				return false
			end
			Quiet(v, reg)
			if w > 0 and h > 0 and w <= 3 * h then
				local r = Row(v, li - 1 + shift)
				local okA, atlas = pcall(reg.GetAtlas, reg)
				atlas = okA and Text(atlas)
				if atlas and atlas ~= "" then
					r.icon:SetAtlas(atlas)
				else
					local okF, file = pcall(reg.GetTexture, reg)
					r.icon:SetTexture((okF and not Secret(file)) and file or nil)
					local okC, a1, a2, a3, a4, a5, a6, a7, a8 = pcall(reg.GetTexCoord, reg)
					if okC and Number(a1) and Number(a8) then
						r.icon:SetTexCoord(a1, a2, a3, a4, a5, a6, a7, a8)
					else
						r.icon:SetTexCoord(0, 1, 0, 1)
					end
				end
				local k = FIT.Role("TooltipStatLabel").size / 12
				r.iconW, r.iconH, r.hasIcon = w * k, h * k, true
			end
		end
	end
	return true
end

--------------------------------------------------------------------------------
-- Laying the panel: the sketch's Layout and draw, in UI units
--------------------------------------------------------------------------------
-- a text put on one of our own strings: one that held a secret is cleared first (ClearText takes its Text aspect
-- off; the client keeps a secret aspect through a plain SetText, and the string's width would read secret from then).
-- On the paper (B) a secret text's own colour codes cannot be inked: the string's ink is shown over them (a fixed
-- colour); a plain text's codes are inked (QI.InkCodes) and show
local heldSecret = setmetatable({}, { __mode = "k" })   -- [our font string] = true while it holds a secret
local fixedOn = setmetatable({}, { __mode = "k" })      -- [our font string] = true while its colour is fixed

local function Put(fs, t, secret, look)
	if heldSecret[fs] and not secret and fs.ClearText then
		fs:ClearText()
	end
	heldSecret[fs] = secret and true or nil
	local fixed = (secret and look.ink) and true or false
	if (fixedOn[fs] or false) ~= fixed and fs.SetFixedColor then
		fs:SetFixedColor(fixed)
		fixedOn[fs] = fixed or nil
	end
	fs:SetText(t or "")
end

--------------------------------------------------------------------------------
-- Measuring (the user's game, 2026-12-06: a minimap icon's name out of its plate, another addon's lines cut short
-- with "..."). A string reads its own width where it can; where that reads secret (it stands on a tooltip placed on
-- something the client keeps secret) its plain text is measured on an unseen twin of the same face and size (one a
-- face and size, on a frame of our own, made the first time one is needed), which stands on nothing secret. A text
-- the client keeps secret is never put on a twin: unknown (nil). A text with line breaks (an addon's "Requires level
-- 58\n\n": the game draws it on that many lines) is measured line by line.
--------------------------------------------------------------------------------
-- the twin of a string's face and size (nil: the string wears no face of ours yet, or the client cannot read it)
function FIT.Twin(fs)
	local k = FIT.of[fs]
	if not k then
		return nil
	end
	if not k.fs then
		if not FIT.frame then
			FIT.frame = CreateFrame("Frame", nil, UIParent)
			FIT.frame:SetSize(1, 1)
			FIT.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
			FIT.frame:SetAlpha(0)
		end
		k.fs = FIT.frame:CreateFontString(nil, "ARTWORK")
		if _G.GameTooltipText then
			k.fs:SetFontObject(_G.GameTooltipText)
		end
		k.fs:SetPoint("TOPLEFT", FIT.frame, "TOPLEFT", 0, 0)
		k.fs:SetWordWrap(false)
	end
	if not k.set then
		k.set = MelloUI:SetFace(k.fs, k.face, k.size, "") and true or false
	end
	return k.set and k.fs or nil
end

-- the line breaks in a plain text (0: one line)
function FIT.Breaks(t)
	local n, at = 0, 1
	while true do
		local s = string.find(t, "\n", at, true)
		if not s then
			return n
		end
		n, at = n + 1, s + 1
	end
end

-- a plain text's width on the string's twin: its widest line (nil: unknown)
function FIT.TextWidth(fs, t)
	local g = FIT.Twin(fs)
	if not g or Secret(t) or type(t) ~= "string" then
		return nil
	end
	local w, at = 0, 1
	while at <= #t + 1 do
		local s = string.find(t, "\n", at, true)
		g:SetText(s and t:sub(at, s - 1) or (at == 1 and t or t:sub(at)))
		local ok, pw = pcall(g.GetUnboundedStringWidth or g.GetStringWidth, g)
		pw = ok and Number(pw)
		if not pw then
			g:SetText("")
			return nil
		end
		w = math.max(w, pw)
		if not s then
			break
		end
		at = s + 1
	end
	g:SetText("")
	return w
end

-- how many lines a plain text takes at a width (its line breaks and its wrap): the string's own count, else its
-- twin's (nil: unknown)
function FIT.Lines(fs, t, width)
	local ok, n = pcall(fs.GetNumLines, fs)
	n = ok and Number(n)
	if n then
		return n
	end
	local g = FIT.Twin(fs)
	if not g or Secret(t) or type(t) ~= "string" then
		return nil
	end
	g:SetWidth(width or 0)
	g:SetWordWrap(true)
	g:SetText(t)
	local okL, gl = pcall(g.GetNumLines, g)
	g:SetText("")
	g:SetWordWrap(false)
	g:SetWidth(0)
	return okL and Number(gl) or nil
end

local function Width(fs)
	local fn = fs.GetUnboundedStringWidth or fs.GetStringWidth
	local ok, w = pcall(fn, fs)
	w = ok and Number(w) or nil
	if w then
		return w
	end
	local okT, t = pcall(fs.GetText, fs)
	if okT and not Secret(t) and type(t) == "string" and t ~= "" then
		return FIT.TextWidth(fs, t)
	end
	return nil
end

-- a font string placed by its capitals' top (y units under the panel's top)
local function AtCaps(fs, panel, point, x, capTop, size, cap, asc, lift)
	fs:ClearAllPoints()
	fs:SetPoint(point, panel, point == "TOPRIGHT" and "TOPRIGHT" or "TOPLEFT", x,
		-(capTop - ((asc or ASCENT) - cap - (lift or 0)) * size))
end

-- a text in its role's type (FIT.Dress) placed by its capitals' top
function FIT.At(fs, panel, point, x, capTop)
	local t = FIT.typed[fs] or FIT.Role("TooltipBody")
	AtCaps(fs, panel, point, x, capTop, t.size, t.cap, t.asc, t.lift)
end

-- a line's capitals' top under its box's top (its box: as tall as its size, the client's line), by its type
function FIT.CapOff(t)
	return (t.asc - t.cap) * t.size
end

-- the money row's parts: gold, silver, copper (the ones that are not 0; copper alone for 0)
local function Split(copper)
	local g = math.floor(copper / 10000)
	local s = math.floor(copper / 100) % 100
	local c = copper % 100
	return g, s, c
end

-- a point and the panel's corner kept on it (a tooltip placed by its middle or a side keeps its top-left)
local CORNERS = { TOPLEFT = "TOPLEFT", TOPRIGHT = "TOPRIGHT", BOTTOMLEFT = "BOTTOMLEFT", BOTTOMRIGHT = "BOTTOMRIGHT",
	TOP = "TOPLEFT", BOTTOM = "BOTTOMLEFT", LEFT = "TOPLEFT", RIGHT = "TOPRIGHT", CENTER = "TOPLEFT" }

--------------------------------------------------------------------------------
-- The panel's parchment / stone in its rope, and the header: the icon in its
-- frame, the name, the rule (the whole-screen concept's tooltip; Lay places
-- them, these lay them)
--------------------------------------------------------------------------------
-- the panel's painting on (x, y) W by H units from the panel's TOPLEFT (its rope's outer edge on that box)
function FIT.LayFrame(set, panel, look, x, y, W, H)
	set:Panel(panel, look.panel, x, y, W, H)
end

-- the header's picture by the tooltip data's kind: how its id names one
FIT.ICON_OF = {}
do
	local T = Enum and Enum.TooltipDataType
	local function ItemIcon(id)
		local C = _G.C_Item
		return C and C.GetItemIconByID and C.GetItemIconByID(id)
	end
	local function SpellIcon(id)
		local C = _G.C_Spell
		return C and C.GetSpellTexture and C.GetSpellTexture(id)
	end
	FIT.ICON_OF[(T and T.Item) or 0] = ItemIcon
	FIT.ICON_OF[(T and T.Toy) or 19] = ItemIcon
	FIT.ICON_OF[(T and T.Spell) or 1] = SpellIcon
	FIT.ICON_OF[(T and T.UnitAura) or 7] = SpellIcon
	FIT.ICON_OF[(T and T.Currency) or 5] = function(id)
		local C = _G.C_CurrencyInfo
		local info = C and C.GetCurrencyInfo and C.GetCurrencyInfo(id)
		return type(info) == "table" and info.iconFileID or nil
	end
	FIT.ICON_OF[(T and T.Mount) or 10] = function(id)
		local C = _G.C_MountJournal
		if C and C.GetMountInfoByID then
			local _, _, icon = C.GetMountInfoByID(id)
			return icon
		end
	end
end

-- the header's picture: a player's class (its square and its part of it), else an item's or a spell's icon from the
-- tooltip's data. One that does not read (a fight's secret data) is the one kept at the tooltip's last plain lay ("A
-- tooltip seen before"), so the header does not change under a cooldown. nil: none (a creature, an object, a text)
function FIT.Icon(tip, plan)
	if plan.on then
		return plan.emblem and CARD.EMBLEMS or nil, plan.emblem
	end
	local fn = tip.GetPrimaryTooltipData or tip.GetTooltipData
	local file, read = nil, false
	if fn then
		local ok, data = pcall(fn, tip)
		if ok and not Secret(data) and type(data) == "table" and not Secret(data.type) and not Secret(data.id) then
			read = true
			local of, id = FIT.ICON_OF[data.type], Number(data.id)
			if of and id then
				local okI, f = pcall(of, id)
				if okI and Secret(f) then
					read = false   -- (a picture handed over secret: the one seen before)
				elseif okI and (type(f) == "number" or type(f) == "string") and f ~= 0 and f ~= "" then
					file = f
				end
			end
		end
	end
	if read and FIT.seenN >= FIT.SEEN_MAX then
		wipe(FIT.seen)
		FIT.seenN = 0
	end
	local okS, s = pcall(FIT.NodeOf, tip, read)
	if okS and s then
		if read then
			s.icon = file or false
		elseif s.icon ~= nil then
			file = s.icon or nil
		end
	end
	return file, nil
end

-- the icon in its frame at the header's top left (nil: none)
function FIT.HeadIcon(v, look, file, coords)
	local icon, ring = v.icon, v.ring
	if not file then
		icon:Hide()
		ring:Hide()
		return
	end
	-- (ChatGPT's frame, its outer edge on the layout's box; the icon in its opening, a unit under its inner edge)
	local L, R = look.layout, BOOK.shared.ring
	local x, y, o, b = L.icon_x, L.icon_y, R.open, R.box
	icon:SetTexture(file)
	if coords then
		icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
	else
		icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)   -- (the game's icons' own border left out: the frame is ours)
	end
	icon:ClearAllPoints()
	icon:SetPoint("TOPLEFT", v.panel, "TOPLEFT", x + o[1] - 1, -(y + o[2] - 1))
	icon:SetSize(o[3] + 2, o[4] + 2)
	icon:Show()
	ring:ClearAllPoints()
	ring:SetPoint("TOPLEFT", v.panel, "TOPLEFT", x - R.off[1], -(y - R.off[2]))
	ring:SetSize((b[3] - b[1]) * R.px, (b[4] - b[2]) * R.px)
	ring:Show()
end

-- The rule between two groups of lines: ChatGPT's painted line for the material (the look's `rule`, worn at Wear),
-- its faded ends with it, across x0 .. x1 with its middle at y (units; nil: none)
function FIT.Line(tex, panel, look, x0, x1, y)
	if not y or x1 <= x0 then
		tex:Hide()
		return
	end
	local deep = look.layout.rule_h
	tex:ClearAllPoints()
	tex:SetPoint("TOPLEFT", panel, "TOPLEFT", x0, -(y - deep / 2))
	tex:SetSize(x1 - x0, deep)
	tex:Show()
end

-- the health bar's colour on ChatGPT's neutral fill: the colour times one over the strip's mean grey, no channel past 1
function FIT.BarColour(bar, r, g, b)
	local gain = BOOK.shared.fill.gain
	local top = math.max(r, g, b)
	if top > 0 then
		gain = math.min(gain, 1 / top)
	end
	bar:SetStatusBarColor(r * gain, g * gain, b * gain)
end

-- The lines that stand beside the icon (the whole-screen concept's tooltip: the name and the lines that fit beside
-- the icon, the rest under it): from the first on, each of one line -- never one the game wraps here, one with line
-- breaks, a picture's, a price's -- while it ends by the icon's foot (`foot`: a little past it) and before the first
-- group's rule; a line the game may wrap only where it does not widen the tooltip (`room`: its width without).
-- top: the first line's box; sides: the text's column beside the icon and the right margin. -> how many, the widest
function FIT.Beside(rows, count, top, foot, sides, room)
	local n, wide = 0, 0
	for i = 1, count do
		local r = rows[i]
		local t = r.t
		if not (t and r.w) or r.wrap or (r.breaks or 0) > 0 or r.money or r.hasIcon or r.kind ~= "text"
			or r.ruleBefore or r.flavour or top + t.size > foot then
			break
		end
		if r.cand and r.w + sides > math.max(room, wide + sides) then
			break
		end
		n, wide = i, math.max(wide, r.w)
		top = top + t.size + t.gap
	end
	return n, wide
end

--------------------------------------------------------------------------------
-- A unit's lines (docs/plans/book-tooltip.md step 13; the user, 2026-12-05, over their character's tooltip: "looks
-- very bland" -> "C"; laid left since the 2.1.117 redo, the concepts' creature). The level line under the name, in
-- the quiet ink: a player's as "Level 52 Warrior" (the level in its difficulty colour, the class in its colour), a
-- creature's as the game wrote it, its level's number in the difficulty colour. Under the rule, left-aligned: a
-- player's "<Guild>" and "Race [crest] Faction", the unit frame's "<Right click for Frame Settings>" left out; a
-- creature's other lines as the game wrote them. A player's class in the icon's place, a player's bar in the class
-- colour (Tooltip > Class / Reaction Health Colour). Other addons' lines and the game's quest lines under a plain rule.
-- A player's lines are composed only while every value and every line of the game's reads plain; else the game's
-- lines as they come. A picture on any line: none of this (the lines laid as any tooltip's).
-- (One table, CARD, declared with the constants at the top: Lay is near Lua's 60 upvalues.)
--------------------------------------------------------------------------------

-- the plain answers of a game call, or nothing (it failed, or an answer reads secret)
function CARD.Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c = pcall(fn, ...)
	if not ok or Secret(a) or Secret(b) or Secret(c) then
		return nil
	end
	return a, b, c
end

function CARD.Code(r, g, b)
	return string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5),
		math.floor(b * 255 + 0.5))
end

-- a level's colour code: the game's difficulty colour (a level it hides, ??, as the highest), in the look's ink
function CARD.Difficulty(look, level)
	local c = CARD.Ask(rawget(_G, "GetCreatureDifficultyColor"), (level and level > 0) and level or 999)
	if type(c) == "table" and Number(c.r) and Number(c.g) and Number(c.b) then
		-- (the standard's difficulty colour on the material, told from the game's own: red, orange, yellow, green, grey)
		local name = (c.r > 0.9 and c.g < 0.3 and "Impossible") or (c.r > 0.9 and c.g < 0.7 and "Very hard")
			or (c.r > 0.9 and "Normal") or (c.g > 0.6 and "Easy") or "Trivial"
		local r, g, b
		if Design and Design:Ready() then
			r, g, b = Design:Game("difficulty", name, look.material)
		end
		if not r then
			r, g, b = TextInk(look, c.r, c.g, c.b)
		end
		return CARD.Code(r, g, b)
	end
	return "|cffffffff"
end

-- a level line's parts after the level's word ("Level 46 Elite Beast": " ", "46", " Elite Beast"), or nil
function CARD.Level(text, word)
	if not (word and StartsWith(text, word)) then
		return nil
	end
	return text:sub(#word + 1):match("^(%s+)(%S+)(.*)$")
end

-- the crest's width (units) at its line's text size (a composed line's: a fact's type)
function CARD.CrestW(crest)
	local h = CARD.CREST * CAP_TEXT * FIT.Role("TooltipStatLabel").size
	return h * (crest[3] - crest[2]) / (crest[5] - crest[4]), h
end

-- what the card shows of the unit: read while its unit is there, kept for its GUID while it is not (the mouse off the
-- unit: the game fades its tooltip, "mouseover" gone, the lines still its)
function CARD.Info(v, tip, data)
	local guid = Text(data.guid)
	guid = guid ~= "" and guid or nil
	local token
	if tip.GetUnit then
		local okU, _, t = pcall(tip.GetUnit, tip)
		token = (okU and not Secret(t)) and t or nil
	end
	if not token and guid then
		token = CARD.Ask(rawget(_G, "UnitTokenFromGUID"), guid)
	end
	local info = v.info
	if not (token and Yes(CARD.Ask(UnitExists, token))) then
		return (guid and info.guid == guid) and info or nil
	end
	wipe(info)
	info.guid = guid
	info.player = Yes(CARD.Ask(UnitIsPlayer, token))
	info.level = Number(CARD.Ask(UnitLevel, token))
	-- (the standard: a creature's name in its reaction's colour, by the game's own answer and not by the line's colour)
	if not info.player then
		local react = Number(CARD.Ask(UnitReaction, token, "player"))
		if Yes(CARD.Ask(rawget(_G, "UnitIsTapDenied"), token)) then
			info.react = "Tapped"
		elseif react then
			info.react = (react >= 5 and "Friendly") or (react == 4 and "Neutral") or "Hostile"
		end
	end
	if info.player then
		info.className, info.class = CARD.Ask(UnitClass, token)
		info.race = CARD.Ask(UnitRace, token)
		info.faction, info.factionName = CARD.Ask(UnitFactionGroup, token)
		info.guild = CARD.Ask(rawget(_G, "GetGuildInfo"), token)
	end
	return info
end

-- one composed line (reused tables: nothing made a lay)
function CARD.Add(plan, text, r, g, b)
	plan.made = plan.made + 1
	local c = plan.rows[plan.made] or {}
	plan.rows[plan.made] = c
	c.text, c.r, c.g, c.b, c.right, c.crest = text, r, g, b, nil, nil
	return c
end

-- a player's level line (plan.sub) and two lines in place of the game's guild, level, class and faction lines
function CARD.Player(tip, n, plan, look, info, word)
	local guild = Text(info.guild)
	guild = guild ~= "" and guild or nil
	local place, levelAt = plan.place, nil
	for pass = 1, 2 do
		for i = 2, n do
			if place[i] == "card" or place[i] == "used" then
				local t, ts = TextOf(LineOf(tip, "L", i))
				if ts then
					return
				end
				local b = t and Bare(t)
				local level = b and CARD.Level(b, word)
				if b and (b == guild or b == "<" .. (guild or "") .. ">" or b == info.className
						or b == Text(info.factionName) or level) then
					levelAt = levelAt or (level and i)
					if pass == 2 then
						place[i] = "used"
					end
				end
			end
		end
		if not levelAt then
			return
		end
	end
	local Mean = MelloUI.Meaning
	if guild then
		local c = Mean.tipGuild
		CARD.Add(plan, "<" .. guild .. ">", TextInk(look, c[1], c[2], c[3]))
	end
	local cr, cg, cb = MelloUI.Colours.Class(info.class)
	local class = cr and (CARD.Code(TextInk(look, cr, cg, cb)) .. info.className .. "|r") or info.className
	plan.sub = word .. " " .. CARD.Difficulty(look, info.level) .. (info.level > 0 and info.level or "??") .. "|r " .. class
	local race = CARD.Add(plan, info.race, TextInk(look, CARD.SOFT[1], CARD.SOFT[2], CARD.SOFT[3]))
	local faction = Text(info.factionName)
	if faction and faction ~= "" then
		local fc = (info.faction == "Horde" and Mean.factionHorde) or (info.faction == "Alliance" and Mean.factionAlliance)
		race.right, race.crest = faction, CARD.CRESTS[info.faction]
		race.rr, race.rg, race.rb = TextInk(look, fc and fc[1] or 1, fc and fc[2] or 1, fc and fc[3] or 1)
	end
end

-- every line's place (2..n): "card" (the unit's own), "lower" (the plain rule over the first), "drop", "used" (shown
-- in a composed line or as the level line, plan.sub); plan.on false: not a unit's (`off`: never -- the title laid on
-- the body)
function CARD.Plan(v, tip, n, look, off)
	local plan = v.plan
	wipe(plan.place)
	wipe(plan.own)
	plan.on, plan.made, plan.ruleAt, plan.emblem, plan.class, plan.guid = false, 0, nil, nil, nil, nil
	plan.sub, plan.react = nil, nil
	if off then
		return plan
	end
	local fn = tip.GetPrimaryTooltipData or tip.GetTooltipData
	local ok, data = false, nil
	if fn then
		ok, data = pcall(fn, tip)
	end
	-- the mouse off a unit in the world: the game clears its tooltip's data as the fade starts (GetWorldCursor's
	-- ClearHandlerInfo), the lines still the unit's. The card stays on the data it had until the lines are cleared
	-- (OnTooltipCleared; the user's game, 2026-12-05: the card fell back to the game's lines as the tooltip faded)
	if ok and not Secret(data) and type(data) ~= "table" and v.cardData then
		data = v.cardData
	end
	if not ok or type(data) ~= "table" or Secret(data) or Secret(data.type) or data.type ~= CARD.UNIT
		or type(data.lines) ~= "table" then
		return plan
	end
	v.cardData = data
	for i = 2, n do
		local r = v.rows[i - 1]
		if r and r.hasIcon then
			return plan
		end
	end
	-- the game's own lines: the tooltip data's, each where the game laid it (its lineIndex); the rest came after it
	local own = plan.own
	for _, line in ipairs(data.lines) do
		if type(line) == "table" then
			local at, kind = Number(line.lineIndex), line.type
			if at then
				own[at] = (not Secret(kind) and kind) or true
			end
		end
	end
	plan.on = true
	local place = plan.place
	local hint = Text(rawget(_G, "UNIT_POPUP_RIGHT_CLICK"))
	local lower = false
	for i = 2, n do
		local t, ts = TextOf(LineOf(tip, "L", i))
		local kind = own[i]
		if hint and t and not ts and Bare(t) == hint then
			place[i] = "drop"
			-- (and the blank line the unit frame adds before it)
			if i > 2 and not TextOf(LineOf(tip, "L", i - 1)) and not TextOf(LineOf(tip, "R", i - 1)) then
				place[i - 1] = "drop"
			end
		elseif lower or not kind or CARD.QUEST[kind] then
			lower = true
			place[i] = "lower"
		else
			place[i] = "card"
		end
	end
	-- the rule over the first lower line with something on it (empty ones before it left out: the rule's gap is theirs)
	for i = 2, n do
		if place[i] == "lower" then
			if TextOf(LineOf(tip, "L", i)) or TextOf(LineOf(tip, "R", i)) then
				plan.ruleAt = i
				break
			end
			place[i] = "drop"
		end
	end
	local info = CARD.Info(v, tip, data)
	plan.guid = info and info.guid
	plan.react = info and info.react or nil
	local word = Text(rawget(_G, "LEVEL"))
	if not (info and word and word ~= "") then
		return plan
	end
	if info.player then
		if info.className and info.class and info.race and info.level then
			CARD.Player(tip, n, plan, look, info, word)
		end
		local coords = rawget(_G, "CLASS_ICON_TCOORDS")
		plan.emblem = type(coords) == "table" and info.class and coords[info.class] or nil
		plan.class = info.class
	elseif info.level then
		-- a creature's level line under its name: its number in the difficulty colour, the rest in the quiet ink
		for i = 2, n do
			if place[i] == "card" then
				local t, ts = TextOf(LineOf(tip, "L", i))
				local b = t and not ts and Bare(t)
				local gap, num, rest = nil, nil, nil
				if b then
					gap, num, rest = CARD.Level(b, word)
				end
				if num and (num == tostring(info.level) or num == "??") then
					plan.sub = word .. gap .. CARD.Difficulty(look, info.level) .. num .. "|r" .. rest
					place[i] = "used"
					break
				end
			end
		end
	end
	return plan
end

-- a composed line on its row (left-aligned; one with a right-hand part laid by CARD.Place); its width
function CARD.Row(r, c, look)
	r.kind, r.money, r.lines, r.cand, r.wrap, r.indent, r.hasIcon = "text", nil, 1, false, false, 0, false
	r.flavour, r.breaks = false, 0
	r.ruleBefore, r.crest, r.hasText, r.joined = false, c.crest, true, c.right ~= nil
	Put(r.left, c.text, false, look)
	r.left:SetTextColor(c.r, c.g, c.b)
	local w = Width(r.left) or 0
	if c.right then
		Put(r.right, c.right, false, look)
		r.right:SetTextColor(c.rr, c.rg, c.rb)
		r.right:Show()
		w = w + (c.crest and (2 * CARD.CREST_GAP + CARD.CrestW(c.crest)) or CARD.SPACE) + (Width(r.right) or 0)
	else
		r.right:Hide()
	end
	r.w = w
	return w
end

-- a composed row with a right-hand part laid left to right from x0: the race, the crest, the faction, measured
function CARD.Place(v, r, x0)
	local panel = v.panel
	local x = x0
	local size = r.t.size
	FIT.At(r.left, panel, "TOPLEFT", x, r.y)
	x = x + (Width(r.left) or 0)
	if r.crest then
		local cw, ch = CARD.CrestW(r.crest)
		local crest = v.crest
		crest:SetTexture(r.crest[1])
		crest:SetTexCoord(r.crest[2], r.crest[3], r.crest[4], r.crest[5])
		crest:SetSize(cw, ch)
		crest:ClearAllPoints()
		crest:SetPoint("TOPLEFT", panel, "TOPLEFT", x + CARD.CREST_GAP, -(r.y + CAP_TEXT * size / 2 - ch / 2))
		crest:Show()
		x = x + 2 * CARD.CREST_GAP + cw
	else
		x = x + CARD.SPACE
	end
	FIT.At(r.right, panel, "TOPLEFT", x, r.y)
end

-- a player's bar colour: the class's, while Tooltip > Class / Reaction Health Colour is on; else nothing
function CARD.ClassBar(plan)
	local tips = MelloUI.modules and MelloUI.modules.Tooltip
	if not (plan.on and plan.class and tips and tips.isEnabled and tips.db and tips.db.classHealth) then
		return nil
	end
	return MelloUI.Colours.Class(plan.class)
end

local function Off(v)
	if v.panel:IsShown() then
		v.panel:Hide()
	end
	local tip = v.tip
	if v.faded then
		v.faded = false
		pcall(tip.NineSlice.SetAlpha, tip.NineSlice, 1)
		if tip.StatusBar then
			pcall(tip.StatusBar.SetAlpha, tip.StatusBar, 1)
		end
		if tip.CompareHeader then
			pcall(tip.CompareHeader.SetAlpha, tip.CompareHeader, 1)
		end
	end
	if v.padded then
		v.padded = false
		pcall(tip.SetPadding, tip, v.roomR or 0, v.roomB or 0, 0, 0)   -- (another addon's room given back)
	end
	v.padSetR, v.padSetL, v.addL, v.addT = nil, nil, 0, 0
	Unquiet(v)
end

local function Fade(v)
	v.faded = true
	local tip = v.tip
	Gone(tip.NineSlice)
	if tip.StatusBar then
		Gone(tip.StatusBar)
	end
	if tip.CompareHeader then
		Gone(tip.CompareHeader)
	end
end

--------------------------------------------------------------------------------
-- A title on the body (the user's game, 2026-12-06: the configurator's tooltips "insanely huge" -- a long description
-- given as the tooltip's one line, wrappable, laid on the old plate as one line). A title with line breaks, or one the
-- game wraps onto several lines of its own string, is the body's first line, no header; so is a wrappable one far
-- wider than any name where the game's line count does not read (FIT.NAME_LONG units).
--------------------------------------------------------------------------------
-- (true where it is; the second answer: whether the game may wrap it at all)
function FIT.TitleBody(lf, t)
	if FIT.Breaks(t) > 0 then
		return true, true
	end
	local okW, can = pcall(lf.CanWordWrap, lf)
	if not (okW and Yes(can)) then
		return false, false
	end
	local lines = nil
	if lf.GetNumLines then
		local okN, got = pcall(lf.GetNumLines, lf)
		lines = okN and Number(got) or nil
	end
	return (lines ~= nil and lines >= 2), true
end

-- a font object's size (the game's header and text faces), else `default`
function FIT.Size(obj, default)
	if type(obj) == "table" and obj.GetFont then
		local ok, _, s = pcall(obj.GetFont, obj)
		s = ok and Number(s)
		if s and s > 0 then
			return s
		end
	end
	return default
end

-- the room a name of unknown width is given (a secret, in a fight or on a minimap icon's tooltip; the user's game,
-- 2026-12-06: the name began in the plate's middle and ran out of the frame): the game's line 1 and its right-hand
-- text fit in the game's box in its header face, so the box's room at our name face's size holds them too
function FIT.NameEst(gameW)
	return math.max(gameW - 20, 0) * FIT.Role("ItemName").size / FIT.Size(_G.GameTooltipHeaderText, 14)
end

-- the name at the header's left (beside the icon, or at the text's margin), its capitals' top at nameTop; a right-hand
-- text ending at the text's right margin (another addon's room past it), its capitals centred on the name's. A name
-- of unknown width (FIT.NameEst gave the panel its room) is laid the same: the room holds it
function FIT.Name(v, look, headX, nameTop, roomR)
	local P, L = look.P, look.layout
	FIT.At(v.name, v.panel, "TOPLEFT", headX, nameTop)
	if v.nameRight:IsShown() then
		local n, s = FIT.typed[v.name], FIT.typed[v.nameRight]
		FIT.At(v.nameRight, v.panel, "TOPRIGHT", -(L.text_r * P + roomR),
			nameTop + (n.cap * n.size - s.cap * s.size) / 2)
	end
end

--------------------------------------------------------------------------------
-- A tooltip seen before (the user's game, 2026-12-06, Battle Shout with and without its cooldown: "when on global
-- cooldown and normal cooldown the tooltip changes"). A spell on its cooldown in a fight is handed over with every
-- text and colour secret, the name too: its width does not read, so the plate (2.1.116's) took the whole of the
-- game's box (the panel half as wide again, the name at its left, the rank at its far right, the description white).
-- The same tooltip a moment before was plain. So what the header needs of it -- the name's width and its right-hand
-- text's, and the icon (FIT.Icon) -- is kept
-- at each plain lay, by where the tooltip's lines came from: the game's own record of the call that filled it (its
-- getter and arguments: an action slot, a spell, a bag's item), only of the calls that name what they show
-- (FIT.PINNED: with the slot's picture and action, or the item in the slot, where the call names a slot), and worn
-- again while the widths do not read. A colour that reads secret is passed on as the game set it (FIT.Ink).
--------------------------------------------------------------------------------
FIT.seen, FIT.seenN, FIT.SEEN_MAX = {}, 0, 200
FIT.NIL, FIT.LEAF = {}, {}   -- keys of the tree: an argument that is nil, the record at a path's end
-- [a C_TooltipInfo call] = what else names its content: true (its arguments do), or a slot's kind
FIT.PINNED = {
	GetAction = "action", GetBagItem = "bag", GetInventoryItem = "worn",
	GetSpellByID = true, GetSpellBookItem = true, GetHyperlink = true, GetItemByID = true, GetItemKey = true,
	GetToyByItemID = true, GetMountBySpellID = true, GetCompanionPet = true,
}

-- one step along the kept tooltips' tree by a plain value (nil: `a` is no plain value, or no such step and none
-- made). A tree, not a word put together: a refresh makes nothing
function FIT.Step(node, a, make)
	if Secret(a) then
		return nil
	end
	local t = type(a)
	if t == "nil" then
		a = FIT.NIL
	elseif t ~= "number" and t ~= "string" and t ~= "boolean" then
		return nil
	end
	local nxt = node[a]
	if not nxt and make then
		nxt = {}
		node[a] = nxt
	end
	return nxt
end

-- the record of where the tooltip's lines came from (nil: not known, a call that does not name what it shows, or
-- never seen and not `make`). Called through pcall: the game's own table is walked
function FIT.NodeOf(tip, make)
	local list = tip.infoList
	local info = type(list) == "table" and list[1] or nil
	local getter = type(info) == "table" and info.getterName or nil
	if Secret(getter) or type(getter) ~= "string" then
		return nil
	end
	local pin = FIT.PINNED[getter]
	if not pin then
		return nil
	end
	local node = FIT.Step(FIT.seen, getter, make)
	local args, a1, a2 = info.getterArgs, nil, nil
	if type(args) == "table" then
		a1, a2 = args[1], args[2]
		for i = 1, Number(args.n) or #args do
			node = node and FIT.Step(node, args[i], make)
		end
	end
	-- (a slot shows whatever stands in it: a macro's spell changes under one slot, a bag's slot takes another item --
	-- the slot's picture, the item in it)
	if pin == "action" then
		node = node and _G.GetActionTexture and FIT.Step(node, _G.GetActionTexture(a1), make)
	elseif pin == "bag" then
		local C = _G.C_Container
		node = node and C and C.GetContainerItemID and FIT.Step(node, C.GetContainerItemID(a1, a2), make)
	elseif pin == "worn" then
		node = node and _G.GetInventoryItemID and FIT.Step(node, _G.GetInventoryItemID(a1, a2), make)
	end
	if not node then
		return nil
	end
	local leaf = node[FIT.LEAF]
	if not leaf and make then
		leaf = {}
		node[FIT.LEAF] = leaf
		FIT.seenN = FIT.seenN + 1
	end
	return leaf
end

-- the name's widths kept at a plain lay (with the name's face and size, FIT.of's record: another face, other widths)
function FIT.Keep(tip, v, nameW, rightW)
	if FIT.seenN >= FIT.SEEN_MAX then
		wipe(FIT.seen)
		FIT.seenN = 0
	end
	local ok, s = pcall(FIT.NodeOf, tip, true)
	if ok and s then
		s.look, s.face, s.faceR, s.nameW, s.rightW = v.key, FIT.of[v.name], FIT.of[v.nameRight], nameW, rightW or false
	end
end

-- ... and asked for while they do not read: the name's width and its right-hand text's (nil: this tooltip not seen
-- plain in this look and face, or with / without a right-hand text then)
function FIT.Seen(tip, v, hasRight)
	local ok, s = pcall(FIT.NodeOf, tip, false)
	if not (ok and s) or s.look ~= v.key or s.face ~= FIT.of[v.name] or s.faceR ~= FIT.of[v.nameRight]
		or (s.rightW ~= false) ~= hasRight then
		return nil
	end
	return s.nameW, s.rightW or nil
end

-- (/ttdump) the call that filled the tooltip, by name
function FIT.Getter(tip)
	local list = tip.infoList
	local info = type(list) == "table" and list[1] or nil
	local getter = type(info) == "table" and info.getterName or nil
	return (not Secret(getter) and type(getter) == "string") and getter or nil
end

-- a line's ink on its row: the game's colour through the look's ink. A colour that reads secret is passed on as the
-- game set it where the look keeps the game's colours (C: the description's gold stays gold); on the paper (B) the
-- row's own ink, as before (a colour cannot be deepened unread)
function FIT.Ink(fs, src, look)
	local r, g, b = ColourOf(src)
	if not r and not look.ink then
		local ok, sr, sg, sb = pcall(src.GetTextColor, src)
		if ok and (Secret(sr) or Secret(sg) or Secret(sb)) and pcall(fs.SetTextColor, fs, sr, sg, sb) then
			return
		end
	end
	fs:SetTextColor(TextInk(look, r, g, b))
end

-- the name's ink: its game colour through the look's name ink (FIT.Ink's way: one that reads secret passed on as the
-- game set it on the stone, which keeps the names' colours; on the paper the ink of a white name)
function FIT.NameInk(fs, src, look)
	local r, g, b = nil, nil, nil
	if src then
		r, g, b = ColourOf(src)
		if not r and not look.ink then
			local ok, sr, sg, sb = pcall(src.GetTextColor, src)
			if ok and (Secret(sr) or Secret(sg) or Secret(sb)) and pcall(fs.SetTextColor, fs, sr, sg, sb) then
				return
			end
		end
	end
	fs:SetTextColor(NameInk(look, r, g, b))
end

-- the quiet ink (a unit's level line, a spell's rank beside its name): the look's muted colour; a text the game
-- coloured (saturated: an addon's green "Collected") keeps its ink, a secret colour passed on as FIT.Ink passes it
function FIT.QuietInk(fs, src, look)
	if src then
		local r, g, b = ColourOf(src)
		if r then
			local mx, mn = math.max(r, g, b), math.min(r, g, b)
			if mx > 0 and (mx - mn) / mx >= 0.25 then
				fs:SetTextColor(TextInk(look, r, g, b))
				return
			end
		elseif not look.ink then
			local ok, sr, sg, sb = pcall(src.GetTextColor, src)
			if ok and (Secret(sr) or Secret(sg) or Secret(sb)) and pcall(fs.SetTextColor, fs, sr, sg, sb) then
				return
			end
		end
	end
	local r, g, b
	if Design and Design:Ready() then
		r, g, b = Design:Ink(look.material, "SecondaryText")
	end
	if not r then
		local m = look.muted
		r, g, b = m[1] / 255, m[2] / 255, m[3] / 255
	end
	fs:SetTextColor(r, g, b)
end

--------------------------------------------------------------------------------
-- Following the game's lines (the user's game, 2026-12-06, a spell's tooltip in a fight: the name over its rank, the
-- description one line far out of the frame). In a fight the client keeps the lines' texts secret: nothing of them
-- can be measured, so the rows cannot be laid by their widths. Then each row stands on its game line instead -- the
-- line's own font, its top-left (and its top-right where the game may wrap it: the same width, the same wrap, a pixel
-- to spare), the right-hand text on the game's -- and the game's box is padded to the panel: its lines start at the
-- text's margin, under the header, the foot under them. The rows' faces and places come back with the next lay that can
-- measure (Row faces them again, the wrap is set anew).
--------------------------------------------------------------------------------
local INSET = 10   -- the game's box round its lines

-- every row's game fonts (false where one is not a font object: the game's own tooltip shows then)
function FIT.Fonts(v, count)
	for i = 1, count do
		local r = v.rows[i]
		if not r.lf then
			return false
		end
		local ok, fo = pcall(r.lf.GetFontObject, r.lf)
		r.fontL = ok and type(fo) == "table" and fo or nil
		if not r.fontL then
			return false
		end
		r.fontR = nil
		if r.right:IsShown() and r.rf then
			local okR, foR = pcall(r.rf.GetFontObject, r.rf)
			r.fontR = okR and type(foR) == "table" and foR or nil
			if not r.fontR then
				return false
			end
		end
	end
	return true
end

-- the room before and under the game's lines that sets them where the rows go (kept on the view for the padding),
-- and the panel's height: the game's box with it. bodyTop: the first row's box's top under the header (units)
function FIT.MirrorPads(v, look, line1, gameH, bodyTop)
	local P, L = look.P, look.layout
	local okF, f1 = pcall(line1.GetFontObject, line1)
	local hs = FIT.Size(okF and f1 or nil, 14)
	-- (the game's line 2 under its line 1 and a 2-unit gap; the foot under the game's last line the panel's own)
	v.mirL = math.max(L.text_l * P - INSET, 0)
	v.mirT = math.max(bodyTop - INSET - hs - 2, 0)
	v.mirB = math.max(L.pad_b * P - INSET, 0)
	return gameH + v.mirT + v.mirB
end

function FIT.Follow(v, look, count)
	for i = 1, count do
		local r = v.rows[i]
		r.followed, r.wrapAt = true, false   -- (faced and wrapped anew by the next lay of the panel's own: Row)
		local left = r.left
		left:SetFontObject(r.fontL)
		-- (its ink again: a font object brings its own colour)
		FIT.Ink(left, r.lf, look)
		FIT.Shadow(left, look)
		left:SetWidth(0)
		left:SetWordWrap(true)
		left:ClearAllPoints()
		left:SetPoint("TOPLEFT", r.lf, "TOPLEFT", 0, 0)
		if r.cand then
			left:SetPoint("TOPRIGHT", r.lf, "TOPRIGHT", 1, 0)
		end
		left:Show()
		if r.right:IsShown() then
			r.right:SetFontObject(r.fontR)
			FIT.Ink(r.right, r.rf, look)
			FIT.Shadow(r.right, look)
			r.right:ClearAllPoints()
			r.right:SetPoint("TOPRIGHT", r.rf, "TOPRIGHT", 0, 0)
		end
		r.icon:Hide()
	end
end

local laying = false

local function Lay(tip)
	local v = views[tip]
	if not v then
		v = MakeView(tip)
	end
	if not active or not Yes(tip:IsShown()) then
		return
	end
	if FallsBack(tip) then
		v.fallback = true
		Off(v)
		return
	end
	v.fallback = false
	local key = LookKey()
	if v.key ~= key then
		Wear(v, key)
	end
	local look = BOOK[key]
	local P, L = look.P, look.layout
	local panel = v.panel
	panel:SetFrameLevel(tip:GetFrameLevel() + 20)
	for fs, face in pairs(faceOf) do
		if MelloUI:SetFace(fs, face, sizeOf[fs], "") then
			FIT.Of(fs, face, sizeOf[fs])
			faceOf[fs], sizeOf[fs] = nil, nil
		end
	end

	-- the lines
	local okN, n = pcall(tip.NumLines, tip)
	n = okN and Number(n) or 0
	local lineAt = v.lineAt
	wipe(lineAt)
	local line1 = n >= 1 and LineOf(tip, "L", 1) or nil
	local nameText, nameSecret = TextOf(line1)
	if line1 then
		lineAt[line1] = 1
		Quiet(v, line1)
		Quiet(v, LineOf(tip, "R", 1))
	end
	local unknown = nameSecret

	-- the name (as the game wrote it: the standard keeps a name's own capitals) and a right-hand text on its line
	local name, nameRight = v.name, v.nameRight
	Put(name, nameText, nameSecret, look)
	FIT.NameInk(name, line1, look)
	local rText, rSecret = TextOf(n >= 1 and LineOf(tip, "R", 1) or nil)
	Put(nameRight, rText, rSecret, look)
	if rText then
		FIT.QuietInk(nameRight, LineOf(tip, "R", 1), look)
	end
	local nameW = Width(name)
	-- a title the game wraps or breaks into lines (the configurator's: a long description as the tooltip's one line)
	-- is never laid as the header: it is the body's first line, no header ("A title on the body")
	local titleBody = false
	if nameText and not nameSecret and not rText then
		local tb, canWrap = FIT.TitleBody(line1, nameText)
		titleBody = tb or (canWrap and (nameW or 0) > FIT.NAME_LONG) or false
	end
	name:SetShown(not titleBody)
	nameRight:SetShown(rText ~= nil and not titleBody)
	-- (a width that does not read -- a secret name -- is given the room the game's box allows: FIT.NameEst)
	local nameFit = false
	local rightW = rText and Width(nameRight) or nil
	v.seenName = false
	if titleBody then
		nameW = 0
	else
		if nameW and not nameSecret and not (rText and (rSecret or not rightW)) then
			-- (both read: kept for the lay that cannot read them -- "A tooltip seen before")
			FIT.Keep(tip, v, nameW, rightW)
		elseif not nameW or (rText and not rightW) then
			local keptW, keptR = FIT.Seen(tip, v, rText ~= nil)
			if keptW then
				nameW, rightW = keptW, keptR
				unknown, rSecret = false, false
				v.seenName = true
			end
		end
		if not nameW then
			unknown, nameFit = true, true
			nameW = 0
		end
	end
	v.rightW = rightW
	if rText then
		unknown = unknown or rSecret or not rightW
		nameFit = nameFit or not rightW
		nameW = nameW + NAME_GAP + (rightW or 0)
	end

	-- the body: one row a line, its kind for the gaps
	local money = v.money
	wipe(money)
	local shownMoney = Number(tip.shownMoneyFrames)
	if shownMoney and shownMoney > 0 then
		local okName, tname = pcall(tip.GetName, tip)
		tname = okName and Text(tname)
		for i = 1, (tname and shownMoney or 0) do
			local mf = _G[tname .. "MoneyFrame" .. i]
			if mf and Shown(mf) then
				Quiet(v, mf)
				local ok, _, rel = pcall(mf.GetPoint, mf, 1)
				if ok and rel then
					money[rel] = mf
				end
			end
		end
	end
	local rows, count = v.rows, 0
	local content = 0
	local anyWrap = false
	-- (the title on the body: its rows from line 1, each a line later than otherwise)
	local first, shift = titleBody and 1 or 2, titleBody and 1 or 0
	for i = first, n do
		local lf = LineOf(tip, "L", i)
		if lf then
			lineAt[lf] = i
		end
		Row(v, i - 1 + shift).hasIcon = false
	end
	if not CopyIcons(v, tip, n, shift, tip:GetRegions()) then
		v.fallback = true
		Off(v)
		return
	end
	-- a unit's lines: its composed lines first, then the game's lines in their places (CARD)
	local plan = CARD.Plan(v, tip, n, look, titleBody)
	-- (the standard: a creature's name in its reaction's colour on the material)
	if plan.on and plan.react and not nameSecret and Design and Design:Ready() then
		local cr, cg, cb = Design:Game("reaction", plan.react, look.material)
		if cr then
			name:SetTextColor(cr, cg, cb)
		end
	end
	for k = 1, plan.on and plan.made or 0 do
		count = count + 1
		local r = Row(v, count, true)
		r.t = FIT.Dress(v, r.left, "TooltipStatLabel", look)
		FIT.Dress(v, r.right, "TooltipStatLabel", look)
		content = math.max(content, CARD.Row(r, plan.rows[k], look))
	end
	-- what decides how the body is laid ("Following the game's lines"): a text the client keeps secret, a picture, money
	local secretBody, pictured = false, false
	for i = first, n do
		local lf, rf = LineOf(tip, "L", i), LineOf(tip, "R", i)
		Quiet(v, lf)
		Quiet(v, rf)
		local place = plan.on and plan.place[i] or nil
		if place ~= "drop" and place ~= "used" then
			count = count + 1
			local lt, ls = TextOf(lf)
			local rt, rs = TextOf(rf)
			local r = Row(v, count, not (ls or rs))
			r.kind, r.money, r.lines = "text", nil, 1
			r.lf, r.rf = lf, rf
			secretBody = secretBody or ls or rs or false
			pictured = pictured or r.hasIcon
			Put(r.left, lt, ls, look)
			Put(r.right, rt, rs, look)
			r.hasText = lt ~= nil or rt ~= nil
			r.right:SetShown(rt ~= nil)
			if lt then
				FIT.Ink(r.left, lf, look)
				if look.ink and not ls and QI and QI.InkCodes then
					r.left:SetText(QI.InkCodes(lt))
				end
			end
			if rt then
				FIT.Ink(r.right, rf, look)
			end
			-- a unit's: the plain rule over the first lower line; never a picture (a unit's lines have none)
			r.crest, r.joined = nil, nil
			r.ruleBefore = plan.on and plan.ruleAt == i or false
			if plan.on then
				r.hasIcon = false
			end
			local plain = lt and not ls and lt or nil
			if plain and IsTrigger(plain) then
				r.kind = "trigger"
			end
			-- the sell price: its coins drawn (the price from the tooltip's data)
			local mf = lf and money[lf]
			if plain and StartsWith(Bare(plain), _G.SELL_PRICE) then
				local price, max = SellPrice(tip)
				if price and not max then
					r.kind, r.money, r.prefix = "sell", price, _G.SELL_PRICE .. ":"
				end
			elseif mf then
				local copper = Number(mf.staticMoney)
				if copper then
					local pt = mf.PrefixText
					local prefix = pt and MelloUI.Safe.Call(pt, "GetText")
					r.kind, r.money, r.prefix = "money", copper, Text(prefix)
				end
			end
			-- a line the game may wrap (AddLine's wrap): wrapped here only where it would widen the tooltip past the
			-- other lines (the sketch's: those wrap at the lines' width, never under minWrap)
			local cand = false
			if lf and r.kind ~= "money" and r.kind ~= "sell" and not rt then
				local okW, ww = pcall(lf.CanWordWrap, lf)
				cand = okW and Yes(ww) or false
			end
			-- (the string's wrap and width stay as they are until the rows are placed: its unbounded width reads the same
			-- either way, and a string switched off and on again may be drawn as one cut line)
			r.cand, r.wrap, r.w = cand, false, nil
			-- the row's type by what its line is ("What a body line is"), before its width is read; a hint and a flavour
			-- text in the standard's own ink (a hint the link's, never the game's colour of the line)
			local hint = FIT.IsHint(tip, i)
			local roleL, roleR = FIT.RowRoles(r, plain, hint, rt ~= nil, cand)
			r.t = FIT.Dress(v, r.left, roleL, look)
			r.flavour = roleL == "FlavourText"
			FIT.Dress(v, r.right, roleR or roleL, look)
			if lt and not ls and Design and Design:Ready() then
				local ir, ig, ib
				if hint then
					ir, ig, ib = Design:Ink(look.material, "LinkText")
				elseif roleL == "FlavourText" then
					ir, ig, ib = Design:Game("line", "Flavour text", look.material)
				end
				if ir then
					r.left:SetTextColor(ir, ig, ib)
				end
			end
			r.indent = r.hasIcon and (r.iconW + ICON_GAP) or 0
			-- (a plain text with line breaks: on that many lines, as the game draws it, never one line cut with "...")
			r.breaks = (lt and not ls) and FIT.Breaks(lt) or 0
			pictured = pictured or r.money ~= nil
			if r.money then
				-- (the prefix at the left, the coins at the right: their room the gap of a right-hand text)
				r.left:SetText(r.prefix or "")
				r.left:SetTextColor(TextInk(look, ColourOf(lf)))
				local w = r.indent + (Width(r.left) or 0) + BOOK.shared.rightGap
				local g, s, c = Split(r.money)
				local parts = 0
				for k = 1, 3 do
					local amount = select(k, g, s, c)
					if amount > 0 or (parts == 0 and r.money == 0 and k == 3) then
						parts = parts + 1
						local _, a = Coin(v, (count - 1) * 3 + k)
						a:SetText(tostring(amount))
						w = w + (Width(a) or 0) + (L.coin_gap + L.coin) * P
					end
				end
				w = w + L.coin_next * P * math.max(parts - 1, 0)
				r.parts = parts
				content = math.max(content, w)
			else
				local w = 0
				if lt then
					w = (r.breaks > 0 and FIT.TextWidth(r.left, lt)) or Width(r.left)
				end
				if not w or ls then
					unknown = true
					w = w or 0
				end
				w = w + r.indent
				if rt then
					local wr = Width(r.right)
					if not wr or rs then
						unknown = true
					end
					w = w + BOOK.shared.rightGap + (wr or 0)
				end
				r.w = w
				if not cand or ls then
					content = math.max(content, w)
				end
			end
		end
	end
	-- empty lines at the foot left out (the sketch's foot is the frame's own)
	while count > 0 do
		local r = rows[count]
		if r.money or r.hasIcon or r.hasText then
			break
		end
		count = count - 1
	end
	-- the game's own box (its lines' room, less the padding it has from here): a text whose width cannot be read
	-- is given the game's room
	local okW, gw = pcall(tip.GetWidth, tip)
	local okH, gh = pcall(tip.GetHeight, tip)
	gw, gh = okW and Number(gw), okH and Number(gh)
	local okP, padR, padB, padL, padT = pcall(tip.GetPadding, tip)
	padR, padB = okP and Number(padR) or 0, okP and Number(padB) or 0
	padL, padT = okP and Number(padL) or 0, okP and Number(padT) or 0
	-- padding another addon set (the room it keeps on the tooltip for a frame of its own: the Quest List's quest-giver
	-- picture in the top-right corner) stays free on the panel's right / bottom; ours is told apart by what we last set.
	-- The left / top we add only while following the game's lines (addL / addT), gone when the game cleared them
	if v.padSetR == nil or math.abs(padR - v.padSetR) > 0.5 or math.abs(padB - v.padSetB) > 0.5 then
		v.roomR, v.roomB = padR, padB
	end
	if v.padSetL == nil or math.abs(padL - v.padSetL) > 0.5 or math.abs(padT - v.padSetT) > 0.5 then
		v.addL, v.addT = 0, 0
	end
	local addL, addT = v.addL or 0, v.addT or 0
	local gameW = gw and (gw - padR - addL) or nil
	local gameH = gh and (gh - padB - addT) or nil
	-- (a box that reads smaller than its own padding is not laid out yet: left as it is, never padded from)
	if gameW and gameW < 0 then
		gameW = nil
	end
	if gameH and gameH < 0 then
		gameH = nil
	end
	local roomR, roomB = v.roomR or 0, v.roomB or 0
	-- a secret text on the body (in a fight): the rows follow the game's own lines, which the client wraps and places,
	-- in the game's own fonts ("Following the game's lines"); a name of unknown width given the game's box. Neither
	-- without the game's box, nor with what the panel lays itself (a unit's bar and card, pictures, money): the game's
	-- own tooltip shows where the panel cannot
	local mirror = secretBody and not pictured and not plan.on and not (tip.StatusBar and Shown(tip.StatusBar))
	if (mirror and not (gameW and gameH and FIT.Fonts(v, count))) or (nameFit and not gameW) then
		v.fallback = true
		Off(v)
		return
	end
	if nameFit then
		nameW = FIT.NameEst(gameW)
	end
	v.nameFit = nameFit
	local tl, tr = L.text_l * P, L.text_r * P
	if unknown and gameW then
		content = math.max(content, gameW - 20)
	end
	-- nothing of the game's tooltip seen around the panel: its room at least the game's box (the box's own room,
	-- another's padding past it as before; the user's game, 2026-12-05: the bag's tooltip, placed by its
	-- bottom-right corner, its lines wrapped wider than the panel's and seen on its left)
	if gameW then
		content = math.max(content, gameW - tl - tr)
	end

	-- the lines that may wrap: within the others' width (at least minWrap) they stay one line, else they wrap there
	local limit = math.max(content, BOOK.shared.minWrap)
	for i = 1, mirror and 0 or count do
		local r = rows[i]
		if r.cand and r.w then
			if r.w <= limit then
				content = math.max(content, r.w)
			else
				r.wrap = true
				anyWrap = true
			end
		end
	end
	if anyWrap then
		content = math.max(content, BOOK.shared.minWrap)
	end

	-- the header (the whole-screen concept's tooltip): the icon (an item's, a spell's, a player's class) in its frame
	-- at the top left, the name beside it with its capitals' top a little under the frame's, a unit's level line
	-- under the name; no rule under them. The lines that fit beside the icon follow under the title there, the rest
	-- under the icon (FIT.Beside)
	local iconFile, iconCoords = nil, nil
	if not titleBody then
		iconFile, iconCoords = FIT.Icon(tip, plan)
	end
	local subText = (not titleBody and plan.on) and plan.sub or nil
	local headX = iconFile and (L.icon_x + L.icon + L.icon_gap) * P or tl
	local nameTop = (iconFile and L.name_top or L.name_top_plain) * P
	local subTop = subText and (nameTop + L.sub * P) or nil
	-- (the title block's foot: the name's box, or its level line's)
	local titleB
	do
		local last = FIT.typed[subTop and v.sub or name] or FIT.Role(subTop and "SpellRank" or "ItemName")
		titleB = (subTop or nameTop) - FIT.CapOff(last) + last.size
	end
	local iconB = iconFile and (L.icon_y + L.icon_h) * P or nil
	local sub = v.sub
	local subW = 0
	if subText then
		Put(sub, subText, false, look)
		FIT.QuietInk(sub, nil, look)
		subW = Width(sub) or 0
	end
	sub:SetShown(subText ~= nil)

	-- the first line's box: under the title block, or at the top's padding where the title is on the body
	local group = L.group * P
	local bodyTop = titleBody and (L.pad_t * P) or (titleB + L.title_gap * P)
	-- the width: the lines', the header's, or the lines' beside the icon
	local head = titleBody and 0 or math.max(headX + nameW + tr, headX + subW + tr)
	local beside, besideW = 0, 0
	if iconB and not mirror then
		beside, besideW = FIT.Beside(rows, count, bodyTop, iconB + L.past * P, headX + tr,
			math.max(tl + content + tr, head))
	end
	local Wi = math.max(tl + content + tr, head, beside > 0 and (headX + besideW + tr) or 0)   -- the panel's own room
	local W = Wi + roomR   -- (the whole panel adds another's room)
	local wrapW = Wi - tl - tr

	-- the rows, by their boxes (a line's box is as tall as its size; under it its role's gap): the first under the
	-- title, beside the icon while they fit, then under the icon's foot. One group's gap and the rule in its middle
	-- before the flavour text (a tooltip without one: before the first Use / Equip line; a unit's: before the first
	-- of the game's lower lines), a smaller gap before the sell price. r.y: the row's capitals' top, r.x0: its left
	local flavourAt = nil
	for i = 1, mirror and 0 or count do
		if rows[i].flavour then
			flavourAt = i
			break
		end
	end
	local top, bottom, gap, seen, sepY = bodyTop, nil, 0, false, nil
	for i = 1, mirror and 0 or count do
		local r = rows[i]
		local t = r.t
		local ruled = r.ruleBefore or (flavourAt == i) or (not flavourAt and r.kind == "trigger") or false
		local rule = false
		if bottom then
			-- (never over the first line under the icon: the icon's foot parts them, as in the concept)
			if ruled and not seen and not (iconB and i == beside + 1) then
				rule = true
				gap = 2 * group
			elseif r.kind == "sell" then
				gap = group * 2 / 3
			end
			top = bottom + gap
		end
		if ruled then
			seen = true
		end
		-- (the first line under the icon: clear of its foot)
		if iconB and i == beside + 1 then
			top = math.max(top, iconB + L.below * P)
		end
		if rule then
			sepY = top - group
		end
		r.x0 = (i <= beside) and headX or tl
		r.y = top + FIT.CapOff(t)
		-- the string's wrap and width changed only where they change, its text set again then (laid anew by the
		-- client at the new width: never a wrapped line drawn as one cut line)
		-- (a text with line breaks wraps too, at no width: at its breaks alone -- 0 marks it)
		local want = (r.wrap and (wrapW - r.indent)) or ((r.breaks or 0) > 0 and 0) or nil
		if want ~= r.wrapAt then
			r.wrapAt = want
			r.left:SetWordWrap(want ~= nil)
			r.left:SetWidth(want or 0)
			r.left:SetText(r.left:GetText())
		end
		if want then
			r.left:SetSpacing(t.gap)
			r.lines = (r.wrap and FIT.Lines(r.left, r.left:GetText(), want)) or ((r.breaks or 0) + 1)
		end
		bottom = top + r.lines * t.size + (r.lines - 1) * t.gap
		gap = t.gap
	end
	-- (the lines end under the icon's foot at the least: the icon whole in the panel, the bar under it)
	local low = bottom or titleB
	if iconB and low < iconB then
		low = iconB
	end

	-- the height: the last line's box (the health bar's trough, a group under the lines), then the bottom's padding
	local H, barTop
	local unit = tip.StatusBar and Shown(tip.StatusBar)
	local trough = BOOK.shared.trough
	if mirror then
		H = FIT.MirrorPads(v, look, line1, gameH, bodyTop)
	elseif unit then
		barTop = low + group
		H = barTop + (trough.h - 2) * trough.px + L.pad_b * P
	else
		-- (the name alone: its box, or its level line's, over the padding)
		H = low + L.pad_b * P
	end
	-- (an icon's frame whole in the panel, as far from its foot as from its top)
	if iconB then
		H = math.max(H, iconB + L.icon_y * P)
	end
	if gameH and gameH > H then
		H = gameH   -- (the game's box covered as its width is: the foot taller)
	end
	H = H + roomB

	-- place it all
	-- on the tooltip's own anchor point: the corner its box grows from as the padding comes (on the next frame), so
	-- the panel covers the box from the first frame on
	local okA, point = pcall(tip.GetPoint, tip, 1)
	point = okA and Text(point)
	if not (point and CORNERS[point]) then
		point = "TOPLEFT"
	end
	panel:ClearAllPoints()
	panel:SetPoint(CORNERS[point], tip, CORNERS[point], 0, 0)
	panel:SetSize(W, H)
	v.W, v.H, v.count, v.unknown, v.mirror, v.titleBody = W, H, count, unknown, mirror, titleBody
	v.iconFile, v.nameTop, v.titleB, v.beside = iconFile, nameTop, titleB, beside
	-- the parchment / stone in its rope
	FIT.LayFrame(v.frame, panel, look, 0, 0, W, H)

	-- the header: the icon in its frame, the name beside it, the level line under it
	if not titleBody then
		FIT.Name(v, look, headX, nameTop, roomR)
		if subText then
			FIT.At(sub, panel, "TOPLEFT", headX, subTop)
		end
	end
	FIT.HeadIcon(v, look, iconFile, iconCoords)

	-- the rule before the flavour text (without one: before the first Equip / Use line; a unit's: before the first
	-- of the game's lower lines)
	FIT.Line(v.sep, panel, look, L.rule_l * P, Wi - L.rule_r * P, sepY)

	-- the body, left-aligned (a unit's race and faction with the crest between: CARD.Place; following the game's
	-- lines: FIT.Follow)
	v.crest:Hide()
	if mirror then
		FIT.Follow(v, look, count)
	end
	for i = 1, mirror and 0 or count do
		local r = rows[i]
		r.left:Show()
		-- (the middle of the row's capitals: a picture, a crest or a coin on the line stands centred on it)
		local mid = r.y + r.t.cap * r.t.size / 2
		local x0 = r.x0 or tl
		if r.joined then
			CARD.Place(v, r, x0)
		else
			FIT.At(r.left, panel, "TOPLEFT", x0 + r.indent, r.y)
			if r.right:IsShown() then
				FIT.At(r.right, panel, "TOPRIGHT", -(tr + roomR), r.y)
			end
		end
		if r.hasIcon then
			r.icon:SetSize(r.iconW, r.iconH)
			r.icon:ClearAllPoints()
			r.icon:SetPoint("TOPLEFT", panel, "TOPLEFT", x0, -(mid - r.iconH / 2))
			r.icon:Show()
		else
			r.icon:Hide()
		end
		if r.money then
			-- the coins at the right, copper outermost: each amount, then its coin
			local x = Wi - tr
			local g, s, c = Split(r.money)
			local cr, cg, cb = TextInk(look, 1, 1, 1)
			local cz = L.coin * P
			local placed = 0
			for k = 3, 1, -1 do
				local amount = select(k, g, s, c)
				if amount > 0 or (r.money == 0 and k == 3) then
					local slot = (i - 1) * 3 + k
					local coin, a = Coin(v, slot)
					if placed > 0 then
						x = x - L.coin_next * P
					end
					placed = placed + 1
					coin:SetTexture(COINS[k])
					coin:SetSize(cz, cz)
					coin:ClearAllPoints()
					coin:SetPoint("TOPLEFT", panel, "TOPLEFT", x - cz, -(mid - cz / 2))
					coin:Show()
					x = x - cz - L.coin_gap * P
					a:SetText(tostring(amount))
					a:SetTextColor(cr, cg, cb)
					FIT.At(a, panel, "TOPRIGHT", x - W, r.y)
					a:Show()
					x = x - (Width(a) or 0)
					v.coinUsed[slot] = true
				end
			end
		end
	end
	for i = count + 1, #rows do
		rows[i].left:Hide()
		rows[i].right:Hide()
		rows[i].icon:Hide()
	end
	for i, c in pairs(v.coins) do
		if not v.coinUsed[i] then
			c:Hide()
			v.amounts[i]:Hide()
		end
	end
	wipe(v.coinUsed)

	-- the health bar in its trough
	if unit then
		local bx0, bx1 = L.bar_l * P, Wi - L.bar_r * P
		local tp = trough.px
		local ins2, chan = trough.inset * tp, trough.chan
		LayStrip(v.trough, panel, bx0, barTop, bx1 - bx0, (trough.h - 2) * tp)
		local bar = v.bar
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", panel, "TOPLEFT", bx0 + ins2, -(barTop + chan[1] * tp))
		bar:SetSize(bx1 - bx0 - 2 * ins2, (chan[2] - chan[1]) * tp)
		bar:SetFrameLevel(panel:GetFrameLevel() + 1)
		-- an enemy's in the concept's red, anyone else's in the game's bar colour; read while its unit is there, kept
		-- while it is not (the mouse off a unit: the game fades its tooltip, "mouseover" gone, the lines still its)
		local okU, _, token = pcall(tip.GetUnit, tip)
		if okU and token and not Secret(token) then
			local okE, there = pcall(UnitExists, token)
			if okE and Yes(there) then
				local okC2, can = pcall(UnitCanAttack, "player", token)
				if okC2 and not Secret(can) then
					v.hostile = can and true or false
				end
			end
		end
		local hostile = v.hostile or false
		-- (a player's, an enemy's too, in the class colour: Tooltip > Class / Reaction Health Colour); else the
		-- standard's fill for what the unit is to the player: hostile, neutral, friendly (a creature's by its
		-- reaction, CARD.Info; anyone else's by whether the player can attack them)
		local cr, cg, cb = CARD.ClassBar(plan)
		if not cr and Design and Design:Ready() then
			local react = plan.on and plan.react or nil
			local fill = ((react == "Hostile" or (not react and hostile)) and "Health, hostile")
				or (react == "Neutral" and "Health, neutral") or (react ~= "Tapped" and "Health, friendly") or nil
			if fill then
				cr, cg, cb = Design:Fill("bars", fill)
			end
		elseif not cr and hostile then
			-- (without the standard's data an enemy's is still red: the game's own hostile bar colour)
			local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[2]
			if c then
				cr, cg, cb = c.r, c.g, c.b
			end
		end
		if cr then
			FIT.BarColour(bar, cr, cg, cb)
		else
			local okC, r, g, b = pcall(tip.StatusBar.GetStatusBarColor, tip.StatusBar)
			if okC and Number(r) and Number(g) and Number(b) then
				FIT.BarColour(bar, r, g, b)
			else
				FIT.BarColour(bar, 0, 1, 0)
			end
		end
		local okM, lo, hi = pcall(tip.StatusBar.GetMinMaxValues, tip.StatusBar)
		if okM then
			pcall(bar.SetMinMaxValues, bar, lo, hi)
		end
		local okV, value = pcall(tip.StatusBar.GetValue, tip.StatusBar)
		if okV then
			pcall(bar.SetValue, bar, value)
		end
		barOf[tip.StatusBar] = v
		bar:Show()
	else
		HideStrip(v.trough)
		v.bar:Hide()
	end

	-- the comparison tab ("Equipped"): ChatGPT's small tab over the panel's top, the label on it
	local header = tip.CompareHeader
	local label, labelSecret = nil, false
	if header and Shown(header) and header.Label then
		label, labelSecret = TextOf(header.Label)
	end
	if label then
		local lab = v.tabLabel
		Put(lab, label, labelSecret, look)
		local lw = Width(lab) or 0
		local tH = look.tab.h
		local tW = math.max(lw + 2 * TAB_PAD, 2 * tH)
		local tTop = -(tH + TAB_LIFT)
		v.tab:Sheet(panel, look.tab, TAB_IN, tTop, tW, tH)
		local lr, lg, lb
		if Design and Design:Ready() then
			lr, lg, lb = Design:Ink(look.material, "HeadingText")
		end
		if lr then
			lab:SetTextColor(lr, lg, lb)
		else
			lab:SetTextColor(NameInk(look, nil, nil, nil))
		end
		local lt = FIT.typed[lab] or FIT.Role("TooltipComparison")
		FIT.At(lab, panel, "TOPLEFT", TAB_IN + (tW - lw) / 2, tTop + tH / 2 - lt.cap * lt.size / 2)
		lab:Show()
	else
		v.tab:Hide()
		v.tabLabel:Hide()
	end

	-- the close button of a linked item's tooltip, over the panel
	local close = tip.CloseButton
	if close and close.SetFrameLevel then
		pcall(close.SetFrameLevel, close, panel:GetFrameLevel() + 5)
	end
	LiftOthers(v, tip:GetChildren())
	Fade(v)
	panel:Show()

	-- the tooltip's box made the panel's (its padding: the room past its own lines; following the game's lines, the
	-- room before them too, so they stand where the rows go: FIT.MirrorPads)
	if gameW and gameH then
		local newL, newT = mirror and v.mirL or 0, mirror and v.mirT or 0
		local wantR, wantB = math.max(W - gameW - newL, 0), math.max(H - gameH - newT, 0)
		local wantL, wantT = padL - addL + newL, padT - addT + newT
		if math.abs(wantR - padR) > 0.5 or math.abs(wantB - padB) > 0.5 or math.abs(wantL - padL) > 0.5
			or math.abs(wantT - padT) > 0.5 then
			laying = true
			pcall(tip.SetPadding, tip, wantR, wantB, wantL, wantT)
			laying = false
			v.padded = true
			padR, padB, padL, padT = wantR, wantB, wantL, wantT
		end
		v.padSetR, v.padSetB, v.padSetL, v.padSetT = padR, padB, padL, padT
		v.addL, v.addT = newL, newT
	end
	return v
end

--------------------------------------------------------------------------------
-- Following the tooltips: laid in the call that filled or showed them, and once
-- more on the next frame (a line coloured after Show, the box laid out by the
-- client after its padding)
--------------------------------------------------------------------------------
local pending = {}
local flushing = false

local function SafeLay(tip)
	local ok, err = pcall(Lay, tip)
	if not ok then
		laying = false
		MelloUI:Notice("Tooltip: %s", tostring(err))
	end
end

local function Flush()
	flushing = false
	for tip in pairs(pending) do
		pending[tip] = nil
		if active and Yes(tip:IsVisible()) then
			SafeLay(tip)
		end
	end
	local v = views[GameTooltip]
	if v and next(faceOf) ~= nil and (v.faceTries or 0) < FACE_TRIES and active and Yes(GameTooltip:IsVisible()) then
		v.faceTries = (v.faceTries or 0) + 1
		pending[GameTooltip] = true
		flushing = true
		C_Timer.After(0.1, Flush)
	end
end

local function Later(tip)
	pending[tip] = true
	if not flushing then
		flushing = true
		C_Timer.After(0, Flush)
	end
end

local function Touch(tip)
	if not active or laying or refused[tip] or not views[tip] and not hooked[tip] then
		return
	end
	if Yes(tip:IsShown()) then
		SafeLay(tip)
	end
	Later(tip)
end

local OnShow = Shared("Show on the dressed tooltips", function(tip)
	Touch(tip)
end)
local OnShown = Shared("SetShown on the dressed tooltips", function(tip, shown)
	if shown then
		Touch(tip)
	end
end)
local OnSized = Shared("OnSizeChanged on the dressed tooltips", function(tip)
	if active and not laying and views[tip] then
		Later(tip)
	end
end)
local OnHidden = Shared("OnHide on the dressed tooltips", function(tip)
	local v = views[tip]
	if v then
		v.padded = false   -- (the game clears the padding itself as it hides)
		v.padSetR, v.padSetL, v.addL, v.addT = nil, nil, 0, 0
		v.faceTries = 0
		v.hostile = nil
		v.cardData = nil
		pending[tip] = nil
	end
end)
-- the game's health bar: its value on ours (a secret passes as it is)
local OnBarValue = Shared("OnValueChanged on the tooltips' health bars", function(bar, value)
	local v = barOf[bar]
	if v and v.bar:IsShown() then
		pcall(v.bar.SetValue, v.bar, value)
	end
end)
-- a tooltip's lines cleared (a new tooltip on it): the card's data let go
local OnCleared = Shared("OnTooltipCleared on the dressed tooltips", function(tip)
	local v = views[tip]
	if v then
		v.cardData = nil
	end
end)
local OnBarShown = Shared("OnShow / OnHide on the tooltips' health bars", function(bar)
	local v = barOf[bar] or views[bar:GetParent()]
	if v and active then
		Later(v.tip)
	end
end)

-- a tooltip dressed: a GameTooltip that is not forbidden
local function Dressable(tip)
	if refused[tip] then
		return false
	end
	if hooked[tip] then
		return true
	end
	local okF, forbidden = pcall(tip.IsForbidden, tip)
	local okT, kind = pcall(tip.GetObjectType, tip)
	if not okF or forbidden or not okT or kind ~= "GameTooltip" or not tip.NineSlice or tip.IsEmbedded then
		refused[tip] = true
		return false
	end
	hooked[tip] = true
	hooksecurefunc(tip, "Show", OnShow)
	if tip.SetShown then
		hooksecurefunc(tip, "SetShown", OnShown)
	end
	Perf.HookScript(tip, "OnShow", OnShow)
	Perf.HookScript(tip, "OnHide", OnHidden)
	Perf.HookScript(tip, "OnSizeChanged", OnSized)
	Perf.HookScript(tip, "OnTooltipCleared", OnCleared)
	local bar = tip.StatusBar
	if bar and bar.HookScript then
		Perf.HookScript(bar, "OnValueChanged", OnBarValue)
		Perf.HookScript(bar, "OnShow", OnBarShown)
		Perf.HookScript(bar, "OnHide", OnBarShown)
	end
	return true
end

local KNOWN = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
	"ItemRefShoppingTooltip2", "GameSmallHeaderTooltip", "GameNoHeaderTooltip" }

local built = false
local function Build()
	if built then
		return
	end
	built = true
	for _, name in ipairs(KNOWN) do
		local tip = _G[name]
		if tip then
			Dressable(tip)
		end
	end
	-- every other tooltip on the shared template as the game styles it (on each show)
	if SharedTooltip_SetBackdropStyle then
		hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tip)
			if active and tip and not hooked[tip] and not refused[tip] and Dressable(tip) then
				Touch(tip)
			end
		end)
	end
	-- every tooltip the game fills from its data (items, units, spells ...)
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and TooltipDataProcessor.AllTypes then
		TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes, function(tip)
			if active and tip and hooked[tip] then
				Later(tip)
			end
		end)
	end
	-- a unit frame's tooltip refilled in place each 0.2 s while hovered
	if type(_G.UnitFrame_UpdateTooltip) == "function" then
		hooksecurefunc("UnitFrame_UpdateTooltip", function()
			if active and views[GameTooltip] then
				Later(GameTooltip)
			end
		end)
	end
	-- the look follows the parchment: B on it, C off it
	MelloUI:On("parchment", Shared("'parchment' on the bus", function(area)
		if area == "tooltip" and active then
			for tip in pairs(views) do
				if Yes(tip:IsVisible()) then
					Later(tip)
				end
			end
		end
	end), M)
end

local function Activate()
	if active then
		return
	end
	active = true
	Build()
	Kit:Cover("tooltip")
	for tip in pairs(views) do
		if Yes(tip:IsVisible()) then
			Later(tip)
		end
	end
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	for _, v in pairs(views) do
		Off(v)
	end
	Kit:Uncover("tooltip")
end

function M:OnEnable(db)
	self.db = db
	Activate()
end

function M:OnDisable()
	Deactivate()
end

--------------------------------------------------------------------------------
-- /ttdump: the GameTooltip's panel as last laid (hover something, then type it).
-- Opens the copy window.
--------------------------------------------------------------------------------
SLASH_MELLOTTDUMP1 = "/ttdump"
SlashCmdList.MELLOTTDUMP = function(msg)
	msg = (msg or ""):lower()
	MelloUI:ClearLog()
	if msg == "fade" then
		local tm = MelloUI:GetModule("Tooltip")
		MelloUI:Print("%s", tm and tm.FadeReport and tm.FadeReport() or "the Tooltip module has no fade report")
		MelloUI:ShowLog("ttdump fade")
		return
	end
	local n = 0
	for _ in pairs(hooked) do
		n = n + 1
	end
	MelloUI:Print("Tooltip Kit %s, look %s, %d tooltips followed", active and "on" or "off", LookKey(), n)
	for tip, v in pairs(views) do
		local okN, name = pcall(tip.GetName, tip)
		local okP, r, b = pcall(tip.GetPadding, tip)
		MelloUI:Print("%s: %s, panel %s x %s, %s rows%s, padding %s / %s%s", okN and tostring(name) or "?",
			v.fallback and "the game's own (a part the panel cannot copy)" or (v.panel:IsShown() and "shown" or "hidden"),
			v.W and string.format("%.1f", v.W) or "-", v.H and string.format("%.1f", v.H) or "-", tostring(v.count or 0),
			v.unknown and " (a width unread: the game's room)" or "", okP and tostring(r) or "?", okP and tostring(b) or "?",
			next(faceOf) ~= nil and ", a face not read yet (a new font file: a full restart)" or "")
		MelloUI:Print("   laid: %s%s%s", v.mirror and "on the game's lines (a secret text)" or "by the rows' widths",
			v.titleBody and ", the title on the body" or "", (v.nameFit and ", the name's width unknown (fitted)")
				or (v.seenName and ", the name's width as last read plain") or "")
		local okG, getter = pcall(FIT.Getter, tip)
		local okS, kept = pcall(FIT.NodeOf, tip, false)
		getter = okG and getter or nil
		MelloUI:Print("   header: %s, name at %s, the title's foot at %s, %d lines beside the icon",
			v.iconFile and ("icon " .. tostring(v.iconFile)) or "no icon",
			v.nameTop and string.format("%.1f", v.nameTop) or "-", v.titleB and string.format("%.1f", v.titleB) or "-",
			v.beside or 0)
		MelloUI:Print("   filled by: %s%s", getter or "?", (okS and kept) and " (its name's widths kept)"
			or ((getter and FIT.PINNED[getter]) and " (nothing kept of it yet)" or " (not a call whose name is kept)"))
		for i = 1, v.count or 0 do
			local row = v.rows[i]
			local t = row.left:GetText()
			MelloUI:Print("   %2d  y %.1f  %s%s%s%s%s  w %s  %s", i, row.y or 0, row.kind or "?",
				row.wrap and (" wrap " .. tostring(row.lines) .. " at " .. tostring(row.wrapAt)) or "",
				(row.breaks or 0) > 0 and (" breaks " .. row.breaks) or "", row.joined and " joined" or "",
				row.followed and " on its game line" or "", row.w and string.format("%.1f", row.w) or "-",
				Secret(t) and "[secret]" or tostring(t):gsub("\n", "\\n"):sub(1, 60))
		end
	end
	local others = 0
	for f in pairs(lifted) do
		others = others + 1
		local ok, name = pcall(f.GetName, f)
		MelloUI:Print("lifted over the panel: %s", ok and tostring(name) or "?")
	end
	if others == 0 then
		MelloUI:Print("no other addon's frame on a tooltip so far")
	end
	MelloUI:ShowLog("ttdump " .. msg)
end
