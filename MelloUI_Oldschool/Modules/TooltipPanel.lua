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
--   B, the Parchment background: paper in a carved iron frame, the name on a
--   pale plate standing on the frame's top edge, brown ink;
--   C, without it: dark stone, the name on the crimson banner across the
--   frame with a gem in the name's colour, cream text.
-- Every size is sketch 6's, measured on the concepts (Media/TooltipBook.lua,
-- made with its art by Tools/make_book_tooltip.py from the sketch's pieces):
-- the frame sized to its lines, a fixed pitch between them, the gold rule in a
-- wider gap before the first Equip / Use / Chance on hit line, more room
-- before Sell Price (its coins drawn), the foot, a unit's health bar in its
-- trough. The face: Alegreya (Regular, SemiBold names) with its lining figures
-- as the plain digits, taken through MelloUI:SetFace (other alphabets in the
-- game's faces).
--
-- How (the PrettyTooltip way): the game's tooltip stays the game's. It is
-- filled, shown, faded and hidden as always, and every addon keeps hooking and
-- writing to it. Its lines are copied, each time it is filled or shown, onto
-- MelloUI's panel: a child frame of the tooltip (so it shows, fades, scales and
-- hides with it) above every part of it, opaque over its box. The tooltip is
-- given padding so its box is exactly the panel's (SetPadding: the screen's
-- clamp, the comparison tooltips beside it and other addons' frames hung on its
-- edges go by the panel's size). The game's own frame (NineSlice), its health
-- bar and its comparison label are faded while the panel shows; nothing of the
-- game's is ever hidden.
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
	desc = "Tooltips in the book's look: paper or stone in an iron frame, the name on its plate, the health bar in its trough.",
	window = { label = "Tooltips", desc = "Tooltips in the book's look: paper with the parchment, stone without.", tab = "HUD" },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local BOOK = ns.TooltipBookData   -- (Media/TooltipBook.lua)
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Tooltip\\"
local FACE_TEXT = MEDIA .. "Alegreya-Regular-LF.ttf"
local FACE_NAME = MEDIA .. "Alegreya-SemiBold-LF.ttf"
local TILED = (Enum and Enum.UITextureSliceMode and Enum.UITextureSliceMode.Tiled) or 1
local COINS = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon", "Interface\\MoneyFrame\\UI-CopperIcon" }
-- where the client sets a line in its box: the face's ascent over its ascent and descent (Alegreya: 1016 / 1361; the
-- game's FRIZQT measured so, 965 / 1215 = 97 / 122 of its line), its capitals' height as the sketch drew them
local ASCENT = 1016 / 1361
local CAP_TEXT, CAP_NAME = 0.67, 0.66
-- (measured in the user's game, 2026-12-05, 1440p: both looks' names on their plates and the rows round the rule) the
-- client draws this face's capitals about this share of the size higher than the model above puts them (2 px there):
-- every string is set that much lower so its capitals land where the layout means them (the simulator draws them lower
-- still: its line box is taller)
local GAME_LIFT = 0.12
local NAME_GAP = 12        -- units between the name and a right-hand text on its line (the sketch's)
local TAB_BODY, TAB_LIFT, TAB_IN, TAB_PAD = 14, 6, 20, 40   -- the comparison tab: body units, its lift, its place, its padding (px)
-- a unit's card: its numbers here, its functions with the reading of the game's tooltip ("A unit's card")
local CARD = {
	EMBLEM_B = 25, EMBLEM_GAP = 5,   -- units: the emblem beside the name on B's plate, its gap (the sketch's 30 / 6 px)
	EMBLEM_C = 4,                    -- px of the art round the gem the emblem covers on C (the sketch's)
	CREST = 2.1,                     -- the crest's height in the text's capitals (the sketch's)
	CREST_GAP = 3,                   -- units each side of the crest
	SPACE = 4,                       -- units between the race and the faction without a crest
	BAR_TEXT = 0.8,                  -- the health on the bar: its size, of the text's (the sketch's)
	SOFT = { 200 / 255, 196 / 255, 186 / 255 },   -- the race: a quieter white (the sketch's)
	EMBLEMS = "Interface\\TargetingFrame\\UI-Classes-Circles",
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
local sliced = nil   -- whether this client cuts a texture (known at the first piece)

local function Whole(tex, piece, s)
	tex:SetTexture(MEDIA .. piece.file)
	tex:SetTexCoord(0, piece.u, 0, piece.v)
	tex:SetSize(piece.w * s, piece.h * s)
end

local function FromAtlas(tex, atlas, name, s)
	local b = atlas.boxes[name]
	tex:SetTexture(MEDIA .. atlas.file)
	tex:SetTexCoord(b[1] / atlas.W, (b[1] + b[3]) / atlas.W, b[2] / atlas.H, (b[2] + b[4]) / atlas.H)
	tex:SetSize(b[3] * s, b[4] * s)
end

local function Cut(tex, piece, s)
	tex:SetTexture(MEDIA .. piece.file)
	tex:SetTexCoord(0, piece.u, 0, piece.v)
	if sliced == nil then
		sliced = (tex.SetTextureSliceMargins and tex.SetTextureSliceMode and tex.SetScale) and true or false
	end
	if sliced then
		local m = piece.margins
		tex:SetTextureSliceMargins(m[1], m[2], m[3], m[4])
		tex:SetTextureSliceMode(TILED)
		tex:SetScale(s)
	end
end

-- a repeating piece: its box and its art, regions of `host` in `layer` / `sub`
local function Repeat(host, layer, sub, blend)
	local box = host:CreateTexture(nil, layer, nil, sub)
	local tex = host:CreateTexture(nil, layer, nil, sub)
	tex:SetAllPoints(box)
	if blend then
		tex:SetBlendMode(blend)
	end
	return { box = box, tex = tex }
end

-- the box of a repeating piece laid from its art's top-left (x, y units, the panel's TOPLEFT) w by h units, grown
-- by its px of wrap (the margins) on each side
local function LayBox(rep, panel, x, y, w, h, s)
	local m = s
	rep.box:ClearAllPoints()
	rep.box:SetPoint("TOPLEFT", panel, "TOPLEFT", x - m, -(y - m))
	rep.box:SetSize(math.max(w, 0) + 2 * m, math.max(h, 0) + 2 * m)
end

-- A strip: a piece repeated along its length, its depth the art's own (the frame's and the shade's edges, the plate's
-- middle, the rule, the trough). Laid as crops of the art side by side, each a texture of its own at a size given here:
-- its ends (the margins) whole at the ends, its middle repeated between them. (The client's own slicing measured its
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

-- the strip laid as LayBox lays a box: (x, y) w by h units from the panel's TOPLEFT, grown by one px each side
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

-- the fill is a background: one density on the screen whatever the tooltip's scale (the background rule, as
-- Kit:BackgroundScale reckons it), so a tooltip scaled up shows more paper or stone, never a bigger grain
local function FillScale(v, P)
	local scale = P
	local ok, s = pcall(v.tip.GetEffectiveScale, v.tip)
	local us = UIParent and UIParent:GetEffectiveScale()
	s, us = ok and Number(s), Number(us)
	if s and us and s > 0 and us > 0 then
		scale = scale * us / s
	end
	if v.fillScale ~= scale and sliced then
		v.fillScale = scale
		v.fill.tex:SetScale(scale)
	end
end

--------------------------------------------------------------------------------
-- The ink: B brown ink (QuestInk's parchment rule, the concept's ink for light
-- text), names in their own colour deepened for the pale plate; C cream text,
-- the soft green, cream names (the gem carries the name's colour)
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

local function TextInk(look, r, g, b)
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
	return r, g, b
end

local function NameInk(look, r, g, b)
	if not (r and g and b) then
		r, g, b = 1, 1, 1
	end
	if look.ink then
		if r > 0.95 and g > 0.95 and b > 0.95 then
			return 42 / 255, 29 / 255, 18 / 255
		end
		return Deepen(r, g, b, 0.025)
	end
	return look.cream[1] / 255, look.cream[2] / 255, look.cream[3] / 255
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

local function MakeView(tip)
	local panel = CreateFrame("Frame", nil, tip)
	panel:Hide()
	local v = { tip = tip, panel = panel, rows = {}, coins = {}, amounts = {}, coinUsed = {}, lineAt = {}, money = {} }
	v.fill = Repeat(panel, "BACKGROUND", -8)
	v.shade, v.frame = {}, {}
	for _, n in ipairs({ "tl", "tr", "bl", "br" }) do
		v.shade[n] = panel:CreateTexture(nil, "BACKGROUND", nil, -5)
		v.shade[n]:SetBlendMode("MOD")
		v.frame[n] = panel:CreateTexture(nil, "BORDER", nil, 1)
	end
	for _, n in ipairs({ "top", "bottom", "left", "right" }) do
		local horiz = n == "top" or n == "bottom"
		v.shade[n] = Strip(panel, "BACKGROUND", -6, "MOD", horiz)
		v.frame[n] = Strip(panel, "BORDER", 0, nil, horiz)
	end
	-- the plate / banner, the rule, the trough
	v.plateMid = Strip(panel, "BORDER", 2, nil, true)
	v.capL = panel:CreateTexture(nil, "BORDER", nil, 3)
	v.capR = panel:CreateTexture(nil, "BORDER", nil, 3)
	v.gem = panel:CreateTexture(nil, "BORDER", nil, 4)
	v.gemLift = panel:CreateTexture(nil, "BORDER", nil, 5)
	v.gemLift:SetBlendMode("ADD")
	v.rule = Strip(panel, "BORDER", -2, nil, true)
	v.trough = Strip(panel, "BORDER", -2, nil, true)
	-- the comparison tab
	v.tabMid = Strip(panel, "BORDER", 2, nil, true)
	v.tabL = panel:CreateTexture(nil, "BORDER", nil, 3)
	v.tabR = panel:CreateTexture(nil, "BORDER", nil, 3)
	v.tabLabel = NewText(panel, "OVERLAY")
	-- the name
	v.name = NewText(panel, "OVERLAY")
	v.nameRight = NewText(panel, "OVERLAY")
	-- the health bar: MelloUI's own, its value the game's bar's (SetValue takes a secret)
	local bar = CreateFrame("StatusBar", nil, panel)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	v.bar = bar
	-- a unit's card (CARD): the class emblem, the faction crest, the health on the bar, the lines' places
	v.emblem = panel:CreateTexture(nil, "BORDER", nil, 6)
	v.crest = panel:CreateTexture(nil, "ARTWORK")
	v.barText = bar:CreateFontString(nil, "OVERLAY")
	if _G.GameTooltipText then
		v.barText:SetFontObject(_G.GameTooltipText)
	end
	v.barText:SetWordWrap(false)
	v.plan = { place = {}, text = {}, own = {}, rows = {}, made = 0, on = false }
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

local function Face(v, fs, face, size, look)
	if MelloUI:SetFace(fs, face, size, "") then
		faceOf[fs], sizeOf[fs] = nil, nil
		FIT.Of(fs, face, size)
	else
		faceOf[fs], sizeOf[fs] = face, size
		FIT.of[fs] = nil
	end
	if look.shadow then
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 1)
	else
		fs:SetShadowOffset(0, 0)
	end
end

-- (`plain`: the row is given a plain text -- one that stood on a game line in the game's font, FIT.Follow, wears its
-- face again)
local function Row(v, i, plain)
	local r = v.rows[i]
	if not r then
		r = { left = NewText(v.panel), right = NewText(v.panel), icon = v.panel:CreateTexture(nil, "ARTWORK") }
		r.right:SetJustifyH("RIGHT")
		v.rows[i] = r
		r.key = nil
	end
	if r.key ~= v.key or (plain and r.followed) then
		local look = BOOK[v.key]
		r.key, r.followed = v.key, nil
		Face(v, r.left, FACE_TEXT, look.layout.text, look)
		Face(v, r.right, FACE_TEXT, look.layout.text, look)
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
	if a.key ~= v.key then
		local look = BOOK[v.key]
		a.key = v.key
		Face(v, a, FACE_TEXT, look.layout.text, look)
	end
	return c, a
end

-- the look worn on one panel: every piece's art and density (once a look)
local function Wear(v, key)
	v.key = key
	v.fillScale = nil
	local look = BOOK[key]
	local P = look.P
	Cut(v.fill.tex, look.fill, P)
	for _, n in ipairs({ "tl", "tr", "bl", "br" }) do
		FromAtlas(v.frame[n], look.frame.corners, n, P)
		FromAtlas(v.shade[n], look.shade.corners, n, P)
	end
	for _, n in ipairs({ "top", "bottom", "left", "right" }) do
		StripArt(v.frame[n], look.frame[n], P)
		StripArt(v.shade[n], look.shade[n], P)
	end
	local plate = look.plate
	StripArt(v.plateMid, plate.mid, P)
	Whole(v.capL, plate.left, P)
	Whole(v.capR, plate.right, P)
	if plate.gem then
		Whole(v.gem, plate.gem, P)
		Whole(v.gemLift, plate.gemLift, P)
	end
	v.gem:SetShown(plate.gem ~= nil)
	v.gemLift:SetShown(plate.gem ~= nil)
	v.plateOff = nil   -- (FIT.Plate: the plate's parts shown or hidden again on the next lay)
	StripArt(v.rule, look.rule, P)
	StripArt(v.trough, look.trough, P)
	v.bar:SetStatusBarTexture(MEDIA .. look.red.file)
	v.barArt = "red"
	-- the comparison tab: the plate's pieces at the tab's size (C: its right cap turned for the left)
	local s = TAB_BODY / (plate.body[2] - plate.body[1])
	v.tabScale = s
	StripArt(v.tabMid, plate.mid, s)
	if look.ink then
		Whole(v.tabL, plate.left, s)
	else
		Whole(v.tabL, plate.right, s)
		v.tabL:SetTexCoord(plate.right.u, 0, 0, plate.right.v)
	end
	Whole(v.tabR, plate.right, s)
	Face(v, v.tabLabel, FACE_TEXT, look.layout.text, look)
	Face(v, v.name, FACE_NAME, look.layout.name, look)
	Face(v, v.nameRight, FACE_TEXT, look.layout.text, look)
	-- the health on the bar: the stone's cream with a dark edge on both looks (it stands on the bar's fill)
	Face(v, v.barText, FACE_NAME, look.layout.text * CARD.BAR_TEXT, look)
	v.barText:SetShadowOffset(1, -1)
	v.barText:SetShadowColor(0, 0, 0, 1)
	local cream = BOOK.c.cream
	v.barText:SetTextColor(cream[1] / 255, cream[2] / 255, cream[3] / 255)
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
	return Shown(tip.ItemTooltip) or Shown(tip.BottomFontString) or Shown(tip.widgetContainer)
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
	local look = BOOK[v.key]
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
				local k = look.layout.text / 12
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
local function AtCaps(fs, panel, point, x, capTop, size, cap)
	fs:ClearAllPoints()
	fs:SetPoint(point, panel, point == "TOPRIGHT" and "TOPRIGHT" or "TOPLEFT", x,
		-(capTop - (ASCENT - cap - GAME_LIFT) * size))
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

local FRAME_CORNERS = { { "tl", "TOPLEFT" }, { "tr", "TOPRIGHT" }, { "bl", "BOTTOMLEFT" }, { "br", "BOTTOMRIGHT" } }

--------------------------------------------------------------------------------
-- A unit's card (docs/plans/book-tooltip.md step 13; the user, 2026-12-05, over their character's tooltip: "looks
-- very bland, what can we do to improve the tooltip here?" -> "C", then drawn for creatures and on the paper before
-- it was built). The unit's own lines centred under the name: a player's as "<Guild>", "Level 52 Warrior" (the level
-- in its difficulty colour, the class in its colour) and "Race [crest] Faction", the unit frame's "<Right click for
-- Frame Settings>" left out; a creature's as the game wrote them, its level's number in the difficulty colour. The
-- class emblem in C's gem / beside the name on B's plate, the health written on the bar, a player's bar in the class
-- colour (Tooltip > Class / Reaction Health Colour). Other addons' lines and the game's quest lines stay left-aligned
-- under the rule. A player's lines are composed only while every value and every line of the game's reads plain;
-- else the game's lines as they come, centred. A picture on any line: no card (the lines laid as before).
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
		return CARD.Code(TextInk(look, c.r, c.g, c.b))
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

-- the crest's width (units) at the look's text size
function CARD.CrestW(crest, look)
	local h = CARD.CREST * CAP_TEXT * look.layout.text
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

-- a player's three lines in place of the game's guild, level, class and faction lines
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
	CARD.Add(plan, word .. " " .. CARD.Difficulty(look, info.level) .. (info.level > 0 and info.level or "??")
		.. "|r " .. class, TextInk(look, 1, 1, 1))
	local race = CARD.Add(plan, info.race, TextInk(look, CARD.SOFT[1], CARD.SOFT[2], CARD.SOFT[3]))
	local faction = Text(info.factionName)
	if faction and faction ~= "" then
		local fc = (info.faction == "Horde" and Mean.factionHorde) or (info.faction == "Alliance" and Mean.factionAlliance)
		race.right, race.crest = faction, CARD.CRESTS[info.faction]
		race.rr, race.rg, race.rb = TextInk(look, fc and fc[1] or 1, fc and fc[2] or 1, fc and fc[3] or 1)
	end
end

-- every line's place on the card (2..n): "card" (centred), "lower" (left-aligned, the rule over the first), "drop",
-- "used" (shown in a composed line); plan.on false: no card (`off`: never one -- the title laid on the body)
function CARD.Plan(v, tip, n, look, off)
	local plan = v.plan
	wipe(plan.place)
	wipe(plan.text)
	wipe(plan.own)
	plan.on, plan.made, plan.ruleAt, plan.emblem, plan.class, plan.guid = false, 0, nil, nil, nil, nil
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
		-- a creature's level line: its number in the difficulty colour, the rest in the text's ink
		for i = 2, n do
			if place[i] == "card" then
				local t, ts = TextOf(LineOf(tip, "L", i))
				local b = t and not ts and Bare(t)
				local gap, num, rest = nil, nil, nil
				if b then
					gap, num, rest = CARD.Level(b, word)
				end
				if num and (num == tostring(info.level) or num == "??") then
					plan.text[i] = word .. gap .. CARD.Difficulty(look, info.level) .. num .. "|r" .. rest
					break
				end
			end
		end
	end
	return plan
end

-- a composed line on its row; its width
function CARD.Row(r, c, look)
	r.kind, r.money, r.lines, r.cand, r.wrap, r.indent, r.hasIcon = "text", nil, 1, false, false, 0, false
	r.centred, r.ruleBefore, r.crest, r.hasText = true, false, c.crest, true
	Put(r.left, c.text, false, look)
	r.left:SetTextColor(c.r, c.g, c.b)
	local w = Width(r.left) or 0
	if c.right then
		Put(r.right, c.right, false, look)
		r.right:SetTextColor(c.rr, c.rg, c.rb)
		r.right:Show()
		w = w + (c.crest and (2 * CARD.CREST_GAP + CARD.CrestW(c.crest, look)) or CARD.SPACE) + (Width(r.right) or 0)
	else
		r.right:Hide()
	end
	r.w = w
	return w
end

-- a centred row placed (the race's row: the race, the crest, the faction, measured; any other: centred in the room)
function CARD.Place(v, r, room, x0, size, look)
	local panel = v.panel
	if r.crest or (r.centred and r.right:IsShown()) then
		CARD.Uncentre(r)
		local x = x0 + (room - r.w) / 2
		AtCaps(r.left, panel, "TOPLEFT", x, r.y, size, CAP_TEXT)
		x = x + (Width(r.left) or 0)
		if r.crest then
			local cw, ch = CARD.CrestW(r.crest, look)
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
		AtCaps(r.right, panel, "TOPLEFT", x, r.y, size, CAP_TEXT)
		return true
	end
	r.left:SetJustifyH("CENTER")
	r.left:SetWidth(room)
	r.isCentred = true
	AtCaps(r.left, panel, "TOPLEFT", x0, r.y, size, CAP_TEXT)
	return true
end

-- a row centred before laid left again (its own width: a wrapped line's, else none)
function CARD.Uncentre(r)
	if r.isCentred then
		r.isCentred = nil
		r.left:SetJustifyH("LEFT")
		r.left:SetWidth(r.wrapAt or 0)
	end
end

-- the class emblem: in C's gem (over it), beside the name on B's plate (x: its left, units)
function CARD.Emblem(v, look, plan, x, y)
	local e = v.emblem
	local c = plan.on and plan.emblem
	if not c then
		e:Hide()
		return
	end
	e:SetTexture(CARD.EMBLEMS)
	e:SetTexCoord(c[1], c[2], c[3], c[4])
	e:ClearAllPoints()
	local P, plate = look.P, look.plate
	if look.ink then
		e:SetSize(CARD.EMBLEM_B, CARD.EMBLEM_B)
		e:SetPoint("TOPLEFT", v.panel, "TOPLEFT", x, -(y - CARD.EMBLEM_B / 2))
	else
		local g = plate.gemBox
		local s = (g[3] - g[1] + CARD.EMBLEM_C) * P
		e:SetSize(s, s)
		e:SetPoint("CENTER", v.capL, "TOPLEFT", (g[1] + g[3]) / 2 * P, -(g[2] + g[4]) / 2 * P)
	end
	e:Show()
end

-- a player's bar colour: the class's, while Tooltip > Class / Reaction Health Colour is on; else nothing
function CARD.ClassBar(plan)
	local tips = MelloUI.modules and MelloUI.modules.Tooltip
	if not (plan.on and plan.class and tips and tips.isEnabled and tips.db and tips.db.classHealth) then
		return nil
	end
	return MelloUI.Colours.Class(plan.class)
end

-- the health written on the bar, its capitals in the bar's middle: the unit's own (UnitHealth in the game's short
-- form; a secret is abbreviated as it is, which the client allows: Modules/BarText.lua). Never the bar's value: the
-- game's bar is a fraction, 0 to 1 (UnitPercentHealthFromGUID; the user's game, 2026-12-05: "1" on a full bar). Read
-- while the unit is there, kept for the card's unit while it is not (the fade)
function CARD.BarText(v)
	local fs, tip, guid = v.barText, v.tip, v.plan.guid
	local token
	if tip.GetUnit then
		local okU, _, t = pcall(tip.GetUnit, tip)
		token = (okU and not Secret(t)) and t or nil
	end
	if not token and guid then
		token = CARD.Ask(rawget(_G, "UnitTokenFromGUID"), guid)
	end
	local got, s = false, nil
	if token and Yes(CARD.Ask(UnitExists, token)) then
		local short = rawget(_G, "AbbreviateNumbers")
		local okH, h = pcall(UnitHealth, token)
		if okH and (Secret(h) or type(h) == "number") and type(short) == "function" then
			local okS, text = pcall(short, h)
			got = okS and (Secret(text) or (type(text) == "string" and text ~= "")) or false
			s = text
		end
	elseif guid and v.barFor == guid and Yes(fs:IsShown()) then
		return
	end
	if not got then
		v.barFor = nil
		fs:Hide()
		return
	end
	v.barFor = guid
	local look = BOOK[v.key]
	Put(fs, s, Secret(s), look)
	local size = look.layout.text * CARD.BAR_TEXT
	local okH, h = pcall(v.bar.GetHeight, v.bar)
	h = okH and Number(h) or 0
	fs:ClearAllPoints()
	fs:SetPoint("TOP", v.bar, "TOP", 0, -((h - CAP_NAME * size) / 2 - (ASCENT - CAP_NAME - GAME_LIFT) * size))
	fs:Show()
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
-- given as the tooltip's one line, wrappable, laid on the plate as one line). A title with line breaks, or one the
-- game wraps onto several lines of its own string, is the body's first line, the plate left out; so is a wrappable
-- one far wider than any plate where the game's line count does not read (FIT.NAME_LONG units).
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

-- the plate's parts shown or left out (only as that changes)
function FIT.Plate(v, on)
	local off = not on
	if v.plateOff == off then
		return
	end
	v.plateOff = off
	if off then
		HideStrip(v.plateMid)
		v.capL:Hide()
		v.capR:Hide()
		v.gem:Hide()
		v.gemLift:Hide()
		v.emblem:Hide()
	else
		local gem = BOOK[v.key].plate.gem ~= nil
		v.capL:Show()
		v.capR:Show()
		v.gem:SetShown(gem)
		v.gemLift:SetShown(gem)
	end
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
function FIT.NameEst(look, gameW)
	return math.max(gameW - 20, 0) * look.layout.name / FIT.Size(_G.GameTooltipHeaderText, 14)
end

-- the name (and a right-hand text) on the plate. Its width read: centred as one with the right-hand text. Unknown
-- (FIT.NameEst gave the plate its room): centred in the room by the client (no right-hand text), else the name at the
-- room's left and the right-hand text ending at its right, never over each other
function FIT.Name(v, look, plan, leftEnd, rightStart, nameW, emb, hasRight, W)
	local P, L = look.P, look.layout
	local name, nameRight, panel = v.name, v.nameRight, v.panel
	local pad = L.name_pad * P
	local room = rightStart - leftEnd - 2 * pad
	local nameX = leftEnd + pad + (room - nameW - emb) / 2
	CARD.Emblem(v, look, plan, nameX, L.name_mid * P)
	nameX = nameX + emb
	local nsize, size = L.name, L.text
	local base = L.name_mid * P + CAP_NAME * nsize / 2
	local centre = v.nameFit and not hasRight
	if centre then
		name:SetJustifyH("CENTER")
		name:SetWidth(math.max(room - emb, 1))
		v.nameCentred = true
		AtCaps(name, panel, "TOPLEFT", leftEnd + pad + emb, base - CAP_NAME * nsize, nsize, CAP_NAME)
		return
	end
	if v.nameCentred then
		v.nameCentred = nil
		name:SetJustifyH("LEFT")
		name:SetWidth(0)
	end
	AtCaps(name, panel, "TOPLEFT", nameX, base - CAP_NAME * nsize, nsize, CAP_NAME)
	if hasRight and v.nameFit then
		AtCaps(nameRight, panel, "TOPRIGHT", nameX + nameW - W, base - CAP_TEXT * size, size, CAP_TEXT)
	elseif hasRight then
		-- (its width as the lay had it: read, or kept from the tooltip's last plain lay -- FIT.Seen)
		local w = v.rightW or Width(nameRight) or 0
		AtCaps(nameRight, panel, "TOPLEFT", nameX + nameW - w, base - CAP_TEXT * size, size, CAP_TEXT)
	end
end

--------------------------------------------------------------------------------
-- A tooltip seen before (the user's game, 2026-12-06, Battle Shout with and without its cooldown: "when on global
-- cooldown and normal cooldown the tooltip changes"). A spell on its cooldown in a fight is handed over with every
-- text and colour secret, the name too: its width does not read, so the plate took the whole of the game's box (the
-- panel half as wide again, the name at its left, the rank at its far right, the description white). The same tooltip
-- a moment before was plain. So what the plate needs of it -- the name's width and its right-hand text's -- is kept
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

-- the gem in the name's colour where that reads secret: passed on to both of its textures (false: not secret, or
-- the client refused it)
function FIT.Tint(gem, lift, src)
	if not src then
		return false
	end
	local ok, sr, sg, sb = pcall(src.GetTextColor, src)
	if not (ok and (Secret(sr) or Secret(sg) or Secret(sb))) then
		return false
	end
	return pcall(gem.SetVertexColor, gem, sr, sg, sb) and pcall(lift.SetVertexColor, lift, sr, sg, sb)
end

--------------------------------------------------------------------------------
-- Following the game's lines (the user's game, 2026-12-06, a spell's tooltip in a fight: the name over its rank, the
-- description one line far out of the frame). In a fight the client keeps the lines' texts secret: nothing of them
-- can be measured, so the rows cannot be laid by their widths. Then each row stands on its game line instead -- the
-- line's own font, its top-left (and its top-right where the game may wrap it: the same width, the same wrap, a pixel
-- to spare), the right-hand text on the game's -- and the game's box is padded to the panel: its lines start at the
-- text's margin, under the plate, the foot under them. The rows' faces and places come back with the next lay that can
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
-- and the panel's height: the game's box with it
function FIT.MirrorPads(v, look, line1, gameH)
	local P, L = look.P, look.layout
	local okF, f1 = pcall(line1.GetFontObject, line1)
	local hs = FIT.Size(okF and f1 or nil, 14)
	local bs = FIT.Size(v.rows[1] and v.rows[1].fontL, 12)
	-- (the game's line 2 under its line 1 and a 2-unit gap; our first row's top just over its capitals)
	v.mirL = math.max(L.text_l * P - INSET, 0)
	v.mirT = math.max(L.first * P - 1 - INSET - hs - 2, 0)
	v.mirB = math.max(L.foot * P - bs - 1 - INSET, 0)
	return gameH + v.mirT + v.mirB
end

function FIT.Shadow(fs, look)
	if look.shadow then
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 1)
	else
		fs:SetShadowOffset(0, 0)
	end
end

function FIT.Follow(v, look, count)
	for i = 1, count do
		local r = v.rows[i]
		r.followed, r.wrapAt = true, false   -- (faced and wrapped anew by the next lay of the panel's own: Row)
		CARD.Uncentre(r)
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
	FillScale(v, P)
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
	local nr, ng, nb = nil, nil, nil
	if line1 then
		lineAt[line1] = 1
		Quiet(v, line1)
		Quiet(v, LineOf(tip, "R", 1))
		nr, ng, nb = ColourOf(line1)
	end
	local unknown = nameSecret

	-- the name and a right-hand text on its line
	local name, nameRight = v.name, v.nameRight
	Put(name, nameText, nameSecret, look)
	name:SetTextColor(NameInk(look, nr, ng, nb))
	local rText, rSecret = TextOf(n >= 1 and LineOf(tip, "R", 1) or nil)
	Put(nameRight, rText, rSecret, look)
	if rText then
		FIT.Ink(nameRight, LineOf(tip, "R", 1), look)
	end
	local nameW = Width(name)
	-- a title the game wraps or breaks into lines (the configurator's: a long description as the tooltip's one line)
	-- is never laid on the plate: it is the body's first line, the plate left out ("A title on the body")
	local titleBody = false
	if nameText and not nameSecret and not rText then
		local tb, canWrap = FIT.TitleBody(line1, nameText)
		titleBody = tb or (canWrap and (nameW or 0) > FIT.NAME_LONG) or false
	end
	name:SetShown(not titleBody)
	nameRight:SetShown(rText ~= nil and not titleBody)
	-- (a width that does not read -- a secret name -- is fitted into the plate's room, the plate as wide as the game's
	-- box allows: FIT.Name)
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
	-- a unit's card: its composed lines first, then the game's lines in their places (CARD)
	local plan = CARD.Plan(v, tip, n, look, titleBody)
	for k = 1, plan.on and plan.made or 0 do
		count = count + 1
		content = math.max(content, CARD.Row(Row(v, count, true), plan.rows[k], look))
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
			-- on a card: centred (a line with a right-hand text stays left), the rule over the first lower line, a
			-- creature's level line in its colours; never a picture (a card has none)
			r.centred, r.crest = place == "card" and not rt, nil
			r.ruleBefore = plan.on and plan.ruleAt == i or false
			if plan.on then
				r.hasIcon = false
				if plan.text[i] then
					Put(r.left, plan.text[i], false, look)
					r.left:SetTextColor(TextInk(look, 1, 1, 1))
				end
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
			if lf and r.kind ~= "money" and r.kind ~= "sell" and not rt and not r.centred then
				local okW, ww = pcall(lf.CanWordWrap, lf)
				cand = okW and Yes(ww) or false
			end
			-- (the string's wrap and width stay as they are until the rows are placed: its unbounded width reads the same
			-- either way, and a string switched off and on again may be drawn as one cut line)
			r.cand, r.wrap, r.w = cand, false, nil
			r.indent = r.hasIcon and (r.iconW + ICON_GAP) or 0
			-- (a plain text with line breaks: on that many lines, as the game draws it, never one line cut with "...")
			r.breaks = (lt and not ls and not (plan.on and plan.text[i])) and FIT.Breaks(lt) or 0
			pictured = pictured or r.money ~= nil
			if r.money then
				r.left:SetText(r.prefix or "")
				r.left:SetTextColor(TextInk(look, ColourOf(lf)))
				local w = r.indent + (Width(r.left) or 0)
				local g, s, c = Split(r.money)
				local parts = 0
				w = w + 18 * P
				for k = 1, 3 do
					local amount = select(k, g, s, c)
					if amount > 0 or (parts == 0 and r.money == 0 and k == 3) then
						parts = parts + 1
						local _, a = Coin(v, (count - 1) * 3 + parts)
						a:SetText(tostring(amount))
						w = w + (Width(a) or 0) + (4 + BOOK.shared.coin) * P
					end
				end
				w = w + 22 * P * math.max(parts - 1, 0)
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
		nameW = FIT.NameEst(look, gameW)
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

	-- the width: the lines' or the name's plate / banner
	local plate = look.plate
	local Lp, Rp = plate.left.w, plate.right.w
	local head, plateW
	-- (a player's class emblem stands beside the name on B's plate: the plate wider by it)
	local emb = (look.ink and plan.on and plan.emblem) and (CARD.EMBLEM_B + CARD.EMBLEM_GAP) or 0
	if look.ink then
		plateW = (Lp + Rp + 2 * L.name_pad) * P + nameW + emb
		head = plateW + 2 * L.plate_clear * P
	else
		head = (L.inset_l + Lp + 2 * L.name_pad + Rp + L.inset_r) * P + nameW
	end
	if titleBody then
		head = 0
	end
	local Wi = math.max(tl + content + tr, head)   -- the panel's own room; the whole panel adds another's room
	local W = Wi + roomR
	local wrapW = Wi - tl - tr

	-- the rows, by their capitals' tops
	local size = L.text
	-- (the title on the body: the first row as far under the frame's top as the foot is over its bottom, no plate)
	local y, prev, seen, ruleY = titleBody and (L.foot * P - CAP_TEXT * size) or L.first * P, nil, false, nil
	for i = 1, mirror and 0 or count do
		local r = rows[i]
		if prev then
			local step = L.pitch
			if (r.kind == "trigger" or r.ruleBefore) and not seen then
				step = L.sep
				ruleY = prev + L.sep_at * P
			elseif r.kind == "sell" then
				step = L.sell
			end
			y = prev + step * P
		end
		if r.kind == "trigger" or r.ruleBefore then
			seen = true
		end
		r.y = y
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
			r.left:SetSpacing(L.wrap * P - size)
			r.lines = (r.wrap and FIT.Lines(r.left, r.left:GetText(), want)) or ((r.breaks or 0) + 1)
		end
		prev = y + (r.lines - 1) * L.wrap * P
	end

	-- the height
	local H, barTop
	local unit = tip.StatusBar and Shown(tip.StatusBar)
	local trough = look.trough
	if mirror then
		H = FIT.MirrorPads(v, look, line1, gameH)
	elseif count == 0 then
		H = L.foot_one * P
	elseif unit then
		barTop = prev + L.bar.gap * P
		H = barTop + (trough.h - 2) * P + L.bar.foot * P
	else
		H = prev + L.foot * P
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
	-- the frame, its shade, the fill
	local ins = look.inset * P
	LayBox(v.fill, panel, ins, ins, W - 2 * ins, H - 2 * ins, P)
	local fr, sh = look.frame, look.shade
	local cs, d, m, sd = fr.cs * P, fr.d * P, sh.m * P, sh.d * P
	for _, c in ipairs(FRAME_CORNERS) do
		v.frame[c[1]]:ClearAllPoints()
		v.frame[c[1]]:SetPoint(c[2], panel, c[2])
		v.shade[c[1]]:ClearAllPoints()
		v.shade[c[1]]:SetPoint(c[2], panel, c[2])
	end
	LayStrip(v.frame.top, panel, cs, 0, W - 2 * cs, d)
	LayStrip(v.frame.bottom, panel, cs, H - d, W - 2 * cs, d)
	LayStrip(v.frame.left, panel, 0, cs, d, H - 2 * cs)
	LayStrip(v.frame.right, panel, W - d, cs, d, H - 2 * cs)
	LayStrip(v.shade.top, panel, m, 0, W - 2 * m, sd)
	LayStrip(v.shade.bottom, panel, m, H - sd, W - 2 * m, sd)
	LayStrip(v.shade.left, panel, 0, m, sd, H - 2 * m)
	LayStrip(v.shade.right, panel, W - sd, m, sd, H - 2 * m)

	-- the plate (B: centred, standing on the frame's top edge) / banner (C: across the frame), the name on it
	local rowsP = plate.rows
	local plateTop = L.plate_body * P - (plate.body[1] - rowsP[1]) * P
	local plateH = (rowsP[2] - rowsP[1]) * P
	local leftEnd, rightStart
	if look.ink then
		local px0 = (Wi - plateW) / 2
		leftEnd = px0 + Lp * P
		rightStart = px0 + plateW - Rp * P
	else
		leftEnd = (L.inset_l + Lp) * P
		rightStart = Wi - (L.inset_r + Rp) * P
	end
	FIT.Plate(v, not titleBody)
	if not titleBody then
		local F = plate.feather * P
		LayStrip(v.plateMid, panel, leftEnd - F, plateTop, rightStart - leftEnd + 2 * F, plateH)
		v.capL:ClearAllPoints()
		v.capL:SetPoint("TOPRIGHT", panel, "TOPLEFT", leftEnd, -plateTop)
		v.capR:ClearAllPoints()
		v.capR:SetPoint("TOPLEFT", panel, "TOPLEFT", rightStart, -plateTop)
		if plate.gem then
			v.gem:ClearAllPoints()
			v.gem:SetAllPoints(v.capL)
			v.gemLift:SetAllPoints(v.capL)
			-- (the name's colour; one that reads secret passed on as the game set it: FIT.Tint)
			if nr or not FIT.Tint(v.gem, v.gemLift, line1) then
				local r, g, b = nr or 1, ng or 1, nb or 1
				v.gem:SetVertexColor(r, g, b)
				v.gemLift:SetVertexColor(r, g, b)
			end
		end
		FIT.Name(v, look, plan, leftEnd, rightStart, nameW, emb, rText ~= nil, W)
	end

	-- the rule
	if ruleY then
		local rule = look.rule
		local rh = (rule.h - 2) * P
		LayStrip(v.rule, panel, tl, ruleY - rh / 2, Wi - tl - tr, rh)
	else
		HideStrip(v.rule)
	end

	-- the body (a card's lines centred in the text's room: CARD.Place; following the game's lines: FIT.Follow)
	v.crest:Hide()
	if mirror then
		FIT.Follow(v, look, count)
	end
	for i = 1, mirror and 0 or count do
		local r = rows[i]
		r.left:Show()
		if r.centred then
			CARD.Place(v, r, Wi - tl - tr, tl, size, look)
		else
			CARD.Uncentre(r)
			AtCaps(r.left, panel, "TOPLEFT", tl + r.indent, r.y, size, CAP_TEXT)
			if r.right:IsShown() then
				AtCaps(r.right, panel, "TOPRIGHT", -(tr + roomR), r.y, size, CAP_TEXT)
			end
		end
		if r.hasIcon then
			r.icon:SetSize(r.iconW, r.iconH)
			r.icon:ClearAllPoints()
			r.icon:SetPoint("TOPLEFT", panel, "TOPLEFT", tl, -(r.y + CAP_TEXT * size / 2 - r.iconH / 2))
			r.icon:Show()
		else
			r.icon:Hide()
		end
		if r.money then
			local x = tl + r.indent + (Width(r.left) or 0) + 18 * P
			local g, s, c = Split(r.money)
			local parts = 0
			local cr, cg, cb = TextInk(look, 1, 1, 1)
			for k = 1, 3 do
				local amount = select(k, g, s, c)
				if amount > 0 or (parts == 0 and r.money == 0 and k == 3) then
					parts = parts + 1
					local coin, a = Coin(v, (i - 1) * 3 + parts)
					coin:SetTexture(COINS[k])
					a:SetText(tostring(amount))
					a:SetTextColor(cr, cg, cb)
					AtCaps(a, panel, "TOPLEFT", x, r.y, size, CAP_TEXT)
					a:Show()
					x = x + (Width(a) or 0) + 4 * P
					local cz = BOOK.shared.coin * P
					coin:SetSize(cz, cz)
					coin:ClearAllPoints()
					coin:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -(r.y + CAP_TEXT * size / 2 - cz / 2))
					coin:Show()
					x = x + cz + 22 * P
					v.coinUsed[(i - 1) * 3 + parts] = true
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
		local ins2 = L.bar.inset * P
		local bx0, bx1 = ins2, Wi - ins2
		local caps, chan = trough.caps, trough.chan
		LayStrip(v.trough, panel, bx0, barTop, bx1 - bx0, (trough.h - 2) * P)
		local bar = v.bar
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", panel, "TOPLEFT", bx0 + caps[1] * P, -(barTop + chan[1] * P))
		bar:SetSize(bx1 - bx0 - (caps[1] + caps[2]) * P, (chan[2] - chan[1]) * P)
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
		-- (a player's, an enemy's too, in the class colour: Tooltip > Class / Reaction Health Colour)
		local cr, cg, cb = CARD.ClassBar(plan)
		local art = (hostile and not cr) and "red" or "grey"
		if v.barArt ~= art then
			v.barArt = art
			bar:SetStatusBarTexture(MEDIA .. look[art].file)
		end
		if cr then
			bar:SetStatusBarColor(cr, cg, cb)
		elseif hostile then
			bar:SetStatusBarColor(1, 1, 1)
		else
			local okC, r, g, b = pcall(tip.StatusBar.GetStatusBarColor, tip.StatusBar)
			if okC and Number(r) and Number(g) and Number(b) then
				bar:SetStatusBarColor(r, g, b)
			else
				bar:SetStatusBarColor(0, 1, 0)
			end
		end
		local okM, lo, hi = pcall(tip.StatusBar.GetMinMaxValues, tip.StatusBar)
		if okM then
			pcall(bar.SetMinMaxValues, bar, lo, hi)
		end
		local okV, value = pcall(tip.StatusBar.GetValue, tip.StatusBar)
		if okV then
			pcall(bar.SetValue, bar, value)
			CARD.BarText(v)
		else
			v.barText:Hide()
		end
		barOf[tip.StatusBar] = v
		bar:Show()
	else
		HideStrip(v.trough)
		v.bar:Hide()
	end

	-- the comparison tab ("Equipped"), over the frame's top
	local header = tip.CompareHeader
	local label, labelSecret = nil, false
	if header and Shown(header) and header.Label then
		label, labelSecret = TextOf(header.Label)
	end
	if label then
		local lab = v.tabLabel
		Put(lab, label, labelSecret, look)
		local tw = (Width(lab) or 0) + 2 * TAB_PAD * P
		local s = v.tabScale
		local capw = plate.right.w * s
		local ttop = -(TAB_BODY + TAB_LIFT)
		local tTop = ttop - (plate.body[1] - rowsP[1]) * s
		local tH = (rowsP[2] - rowsP[1]) * s
		local le, rs = TAB_IN + capw, TAB_IN + tw - capw
		local tF = plate.feather * s
		LayStrip(v.tabMid, panel, le - tF, tTop, rs - le + 2 * tF, tH)
		v.tabL:ClearAllPoints()
		v.tabL:SetPoint("TOPRIGHT", panel, "TOPLEFT", le, -tTop)
		v.tabR:ClearAllPoints()
		v.tabR:SetPoint("TOPLEFT", panel, "TOPLEFT", rs, -tTop)
		if look.ink then
			lab:SetTextColor(42 / 255, 29 / 255, 18 / 255)
		else
			lab:SetTextColor(1, 209 / 255, 0)
		end
		local lw = Width(lab) or 0
		AtCaps(lab, panel, "TOPLEFT", TAB_IN + (tw - lw) / 2, ttop + TAB_BODY / 2 - CAP_TEXT * size / 2, size, CAP_TEXT)
		v.tabL:Show()
		v.tabR:Show()
		lab:Show()
	else
		HideStrip(v.tabMid)
		v.tabL:Hide()
		v.tabR:Hide()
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
		CARD.BarText(v)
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
		MelloUI:Print("   filled by: %s%s", getter or "?", (okS and kept) and " (its name's widths kept)"
			or ((getter and FIT.PINNED[getter]) and " (nothing kept of it yet)" or " (not a call whose name is kept)"))
		for i = 1, v.count or 0 do
			local row = v.rows[i]
			local t = row.left:GetText()
			MelloUI:Print("   %2d  y %.1f  %s%s%s%s%s  w %s  %s", i, row.y or 0, row.kind or "?",
				row.wrap and (" wrap " .. tostring(row.lines) .. " at " .. tostring(row.wrapAt)) or "",
				(row.breaks or 0) > 0 and (" breaks " .. row.breaks) or "", row.isCentred and " centred" or "",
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
