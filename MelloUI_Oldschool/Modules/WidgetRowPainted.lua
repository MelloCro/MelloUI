--------------------------------------------------------------------------------
-- MelloUI Oldschool - the widget column's rows in the Book look (2.1.117; the core's row dress, Rem.SetRowDress)
--
-- The user, 2026-12-08, asked of the concept WGT0 (docs/plans/hud-meter-threat.md) "Build both as drawn, or not
-- yet?": "1. Yey". Every row of the widget column (Core/Reminders.lua's Column) as the concept draws it, each piece
-- ChatGPT's own (Kit.BookWidget, KitBookWidget.lua):
--   the frame    the iron rail with the brass caps at its right end on the dark stone, from the face's middle (its
--                left end under the ring) to the row's right, as tall as the row (a second line's room its stone
--                again)
--   the face     the brass ring round it (Kit:BookCoin's hollow ring, lit under the pointer), the picture in its
--                opening (rim.ownOpening): a unit's portrait, a 3D face, an item's or a spell's own icon as the core
--                gives them; a row whose subject is no unit and no thing wears its kind's emblem (D.EMBLEM); the
--                core's own dark ground (a 3D face's) under every picture, so an icon the client lacks leaves the
--                opening dark and never shows the frame's end under the ring
--   the lines    laid as WGT0 lays them (the core's Metrics.KIND; the brain, 2026-12-09, by the concept the user
--                approved): the row's KIND on its dark plate ("Threat", "Summons", "Rare"; its square end under the
--                ring, its angled end past the word) in the standard's heading ink on dark stone (the concept's
--                cream); under it the subject in its own colour (a loot's quality, a rare's, a whisperer's class) or
--                the standard's primary ink; under that the line (the dress's own text: a whisper's message and
--                Voice Over's subtitles in italics); the subject and the line ONE line each, cut with an ellipsis
--                where they do not fit (the whole text in the row's tooltip: D.Cut); the value at the right ("78%",
--                "0:42": the spec's value, a running time's clock) on the title's line, a rare's distance on the
--                subject's ("120 yd"), as WGT0 places each; every text at the column's own size (D.SIZE: the
--                brain, 2026-12-09, "text stays at today's size"), a title-line value at the title's, in the player's
--                own face; the title's capitals in the middle of its plate's inner face (Tools/make_book_widget.py's
--                measure, Media/WidgetBook.lua's type); the row WGT0's length (ROW_W) and as tall as its lines,
--                its bar and its coins need (Height)
--   the bar      a timed row's time left or a share (the threat's): WGT6's trough and its glossy fill, red for the
--                threat, gold for a time, its round end at any value (the ring's own swipe stands down for it);
--                the plate the bolder WGT6 one
--   the count    on the painted red badge, the core's disc and its edge standing down
--   the star     a rare's crest (silver; a rare elite's gold) or a mark (gold) at the ring's upper left
--   the buttons  the painted coins (green for a tick, red for a cross, stone for the rest; lit under the pointer or
--                while the core lights them, pushed in while held), the painted glyph on them where the core asks a
--                glyph (the core's drawn one standing down), a game icon on the stone as it is; always out, as WGT0
--                draws them (BTN_OUT), in the frame's foot: the frame ends HANG over the row's foot for them
--   the fold     the "+N more" row (D.Fold): the Book's slim plate under it ("w_fold", else the title's plate), its
--                small faces in the portrait's ring, its words in the heading ink, the core's soft band away
-- Compact in a fight (the core's Compact In Combat): the face and its ring alone, the ring's own swipe back.
-- On while Oldschool dresses the unit frames (Kit:IsOn("unitframes"), the core's own switch for the rows' kit
-- look). Nothing made at load: a row's parts are made at its first fill under the dress, a button's coin at its
-- first picture; what the core's parts lose here (an alpha, an opening, the kit's rim) goes back in RowOff, the core
-- then dressing the face and the buttons in its own look again. Secrets: nothing read here but the core's own plain
-- numbers (row.pStart, pDur, pPaused, share, countN) and a text's width through MelloUI.Safe.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Rem = MelloUI.Reminders
local Kit = MelloUI.Kit
local BW = Kit and Kit.BookWidget
local BH = Kit and Kit.BookHud
local BM = Kit and Kit.BookMeter
if not (Rem and Rem.SetRowDress and BW and BH and BM and Kit.BookCoin) then
	return   -- (a MelloUI without the column's dress hook, or without the paintings: nothing to dress)
end
local Look = MelloUI.Look
local W = MelloUI.Widgets
local Design = MelloUI.Design
local Number = MelloUI.Safe.Number
local Secret = MelloUI.Safe.IsSecret
local Perf = MelloUI.Perf:Scope("WidgetRowPainted")
local min, max = math.min, math.max

-- Its numbers in units, measured off the concept WGT0 at 4.47 px a unit (its ring 295 px for the ring's 66)
local D = {
	RING = 66,             -- the portrait ring across, on the face's middle (the face 62)
	OPEN_OVER = 1,         -- the face's picture this much wider than the ring's opening (no gap under its brass)
	FRAME_X = 37,          -- the frame's left end from the row's left (the face's middle: its end under the ring)
	FRAME_TOP = 7,         -- the frame's top under the row's top
	FRAME_FOOT = 5,        -- its foot over the row's foot
	FRAME_R = 2,           -- its right end in from the row's right
	PLATE_X = 64,          -- the title's plate from the row's left (its square end under the ring)
	PLATE_Y = 10,          -- its top under the row's top
	PLATE_H = 20,          -- its depth
	PLATE_PAD = 12,        -- its room before the title (from PLATE_X to the title: TITLE_X)
	PLATE_TIP = 18,        -- its room after the title (the angled end; WGT0's measured, Media/WidgetBook.lua's type.tip)
	PLATE_MIN = 60,        -- the shortest plate
	PLATE_GAP = 10,        -- the room it keeps before the time
	BAR_X = 74,            -- the bar from the row's left
	BAR_R = 18,            -- its right end in from the row's right
	BAR_Y = 13.125,        -- its foot over the frame's foot (the row's, less HANG where coins hang under it)
	BAR_H = 11.75,         -- the fill's depth (WGT6's painted fill in the trough's opening, as 8.5 sat in 13)
	-- the trough's depth round it: WGT0's Threat bar against its ring (82 px to 295, 18.3 units; 2026-12-09, the
	-- brain: "deepen it to WGT0's" -- 13 was its Summons row's, read at about half by eye); WGT6's pieces drawn
	-- whole at this depth (their ends with it), never stretched
	TROUGH = 18,
	TICK = 0.04,           -- s between a running bar's steps
	BADGE = 21,            -- the count's badge across (its brass ring), on the core's disc
	STAR = 19,             -- the star across, at the face's upper left
	STAR_X = -22,
	STAR_Y = 24,
	BUTTON = 26,           -- an answer coin's brass ring across (the core's button)
	GLYPH = 15,            -- a coin's glyph across
	HANG = 14,             -- the room under the frame's foot for a row's coins (their middles 6 under the foot)
	-- the lines laid down from the row's top: the room between the subject and the line, the line and the
	-- subtitles, the last of them and the bar's trough; the trough's foot over the frame's (BAR_Y = FRAME_FOOT +
	-- BAR_FOOT + (TROUGH - BAR_H) / 2); the room under the last line to the frame's foot with no bar
	LINE_GAP = 1, SUB_GAP = 3, BAR_GAP = 3, BAR_FOOT = 5, FOOT = 9,
	LINE_R = 18,           -- the line's and the subtitles' right end in from the row's right
	VALUE_GAP = 8,         -- the room between a body-line value and the subject before it
	-- the core's places (Mo.LayLines, PlaceBtn, Fill's EXTRA): the title on the plate, the time on its line at the
	-- right, the line under them, a second line's room over the bar, the buttons on the frame's lower edge
	-- (seen in the simulator beside WGT0: the title's middle on the plate's, the coins hanging under the frame's foot as
	-- the concept's do -- the core's own hang under the row)
	-- (KIND: the rows WGT0's way, the core's words: the kind on the plate, the subject, the line by D.Line; ROW_W
	-- the concept's length, about 3.4 rings: 226 units from the ring's left to the frame's right; Height the row's
	-- own; BTN_OUT the coins always out, their middles 6 under the frame's foot: BTN_Y = 72 - 5 - HANG + 6 - 36;
	-- BTN_MID their middle from the face's, centred as WGT0's Summons coins are, ~90 units right of its ring's middle
	-- at its length, here 96 at ours)
	Metrics = { TITLE_X = 76, TITLE_Y = -10, GAP = 5, TIME_R = 20, TIME_Y = -12, TEXT_R = 18, EXTRA = 6,
		BTN_X = 73, BTN_STEP = 31, BTN_Y = 23, TITLE_INK = nil, SUBJECT_INK = nil,
		KIND = true, ROW_W = 232, BTN_OUT = true, BTN_MID = 96, Height = nil },
	-- the fold row (the core's 30 deep, its faces 22): its plate's depth, a small face's ring (as RING to the face)
	FOLD_H = 22,
	FOLD_RING = 24,
	-- the line's lean (a whisper's message, as WGT0 draws it)
	QUOTE = { whisper = true },
	-- the rows whose value stands on the subject's line at its size (WGT0's Rare: "Old Murk-Eye ... 120 yd"); every
	-- other value on the title's line at the value's size
	BODY_VALUE = { rare = true },
	-- the rows whose face shows the kind's stand-in icon (no unit, no thing of its own): their emblem
	EMBLEM = { corpse = "corpse", timed = "timed", summon = "summon", resurrect = "resurrect", ready = "ready",
		whisper = "whisper", auction = "auction", meterSummary = "fight", threat = "threat" },
	-- the coin under a glyph (the stone's for every other)
	COIN = { check = "w_yes", cross = "w_no" },
	-- the bar's ink by the row's key: the game's red (else the palette's gold, a time's)
	RED = { threat = true },
}

-- (the game, 2026-12-08: the title the palette's muted brass, dim on the plate; WGT0's is cream -- the standard's
-- heading ink on dark stone, Media/DesignStandard.lua's DS HeadingText, read once here: the core's Fill paints a title
-- that has no colour of its own with Metrics.TITLE_INK)
local function Ink(name)
	local r, g, b
	if Design and Design.Ink then
		r, g, b = Design:Ink("DS", name)
	end
	return r and { r, g, b } or nil
end
-- The texts' sizes: the column's own (Rem.TEXT_SIZE; the brain, 2026-12-09: "Do NOT shrink the body: text stays at
-- today's size (readability first)"), a title-line value at the title's (WGT0's "78%" as tall as its "Threat"), a
-- value on the subject's line at the body's; the player's own face corrected by Modules/Fonts.lua as every text is.
-- The core lays them on a row it dresses (Col.Wear: TIME_SIZE; TITLE_SIZE and TEXT_SIZE nil, its own) and back at its
-- own when the dress comes off. Their places from the paintings (Media/WidgetBook.lua's type, Tools/make_book_widget.py):
-- the title hangs by its top (Mo.LayLines' TITLE_Y), its capitals' middle on the middle of the drawn plate's inner
-- face (the brain: "Centre it on the plate's inner face, measured from the sheet"); a title-line value's top (VALUE_Y)
-- as far under the title's as WGT0's, its capitals' top by the face's numbers.
-- (D.Place: the places for the sizes the title and the value are drawn at -- a face of the dress's own is drawn at
-- Modules/Fonts.lua's size for it, MelloUI:FaceSize; Metrics.Faces places them again before the core lays the lines)
do
	local T, S = BW.data.type, Rem.TEXT_SIZE
	local size = { title = S.title, value = S.title, body = S.line }
	D.SIZE = size
	local m = D.Metrics
	m.TIME_SIZE = size.value
	function D.Place(title, value)
		m.TITLE_Y = -(D.PLATE_Y + T.face - (T.top + T.cap / 2) * title)
		D.VALUE_Y = m.TITLE_Y - T.drop - T.top * (title - value)
		m.TIME_Y = D.VALUE_Y
	end
	D.Place(size.title, size.value)
	D.PLATE_TIP = T.tip
end

D.Metrics.TITLE_INK = Ink("HeadingText")
-- (the subject in the standard's primary ink, the line in its secondary, on the dark stone: WGT0's cream)
D.Metrics.SUBJECT_INK = Ink("PrimaryText")
D.LINE_INK = Ink("SecondaryText")

-- (the brain's Q2, 2026-12-09, by the user's "i want 1-1 similatiry to the concept!") WGT0 writes every word in the
-- serif: the kind on the plate Bold; the subject, the value, the line and the subtitles SemiBold (a whisper's line and
-- the subtitles leaning on its italic cut) -- the faces of the Design Standard's serif roles of those weights, handed to
-- the core (Metrics.Faces, Col.WearTexts) and worn by the dress's own line; a face the player picked for the interface
-- text stays theirs (the Book shell's BookWindow.Face decides, as for every Book text): then nil, the text's own
D.FACE_ROLE = { title = "DialogueSpeaker", body = "DialogueOption" }
function D.Serif(kind)
	local Win = Kit.BookWindow
	local role = D.FACE_ROLE[kind]
	if not (role and Win and Win.Face and Design and Design.Ready and Design:Ready()) then
		return nil
	end
	local mine = Design:Role(role)
	local face = Win.Face(role, nil, _G.GameFontHighlight)
	return (mine and face == mine) and mine or nil
end
-- a size as Modules/Fonts.lua draws `face` in the interface text's role (the chosen face's correction taken out)
function D.Drawn(size, face)
	local fonts = face and MelloUI.FaceSize and MelloUI.GetModule and MelloUI:GetModule("Fonts")
	local chosen = fonts and fonts.isEnabled and fonts.db and fonts.db.fontText
	if not fonts then
		return size
	end
	return MelloUI:FaceSize(size, face, type(chosen) == "string" and chosen or nil)
end
function D.Metrics.Faces()
	local title, body = D.Serif("title"), D.Serif("body")
	D.Place(D.Drawn(D.SIZE.title, title), D.Drawn(D.SIZE.value, body))
	return title, body, body, body
end

local parts = setmetatable({}, { __mode = "k" })   -- [row] = its painted parts

function D.On()
	return Kit:IsOn("unitframes")
end

--------------------------------------------------------------------------------
-- A row's parts (made at its first fill under the dress)
--------------------------------------------------------------------------------

-- the count's edge (GameLook's Look.Count: a texture of the disc's frame laid on the disc), found once
local function EdgeOf(disc, ...)
	for i = 1, select("#", ...) do
		local r = select(i, ...)
		if r ~= disc and r:GetObjectType() == "Texture" then
			local ok, _, rel = pcall(r.GetPoint, r, 1)
			if ok and rel == disc then
				return r
			end
		end
	end
	return nil
end

local function Edge(row)
	return EdgeOf(row.disc, row.over:GetRegions())
end

local function Parts(row)
	local p = parts[row]
	if p then
		return p
	end
	p = { edge = Edge(row) }
	-- the frame (an empty region its rect)
	p.rect = row:CreateTexture(nil, "BACKGROUND")
	p.rect:SetPoint("TOPLEFT", row, "TOPLEFT", D.FRAME_X, -D.FRAME_TOP)
	p.rect:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -D.FRAME_R, D.FRAME_FOOT)
	p.frame = BW.Frame(row, "BACKGROUND", -6)
	-- the title's plate
	p.plateAt = row:CreateTexture(nil, "BORDER")
	p.plateAt:SetPoint("TOPLEFT", row, "TOPLEFT", D.PLATE_X, -D.PLATE_Y)
	p.plateAt:SetSize(D.PLATE_MIN, D.PLATE_H)
	p.plate = BH.NewThree(row, "BORDER", 2)
	-- the bar: the meter's fill in its trough
	local bar = CreateFrame("StatusBar", nil, row)
	bar:SetHeight(D.BAR_H)   -- (its place: D.Row, over the frame's foot)
	bar:SetStatusBarTexture(BM.FILL)
	bar:SetMinMaxValues(0, 1)
	bar:EnableMouse(false)
	bar:Hide()
	bar.row = row
	p.trough = BH.NewThree(bar, "BACKGROUND", -1)
	BH.LayThree(p.trough, BH.Piece("w_trough") and "w_trough" or "meter_trough", bar, D.TROUGH)
	-- (WGT6's glossy fills, their round ends whole: laid over the bar's own fill, which stays unseen under them and
	-- gives their length -- the end round at any value; without them the meter's fill in the game's colour)
	if BH.Piece("w_fill_red") then
		p.fill = BH.NewThree(bar, "ARTWORK", 2)
		bar:GetStatusBarTexture():SetAlpha(0)
	end
	p.bar = bar
	-- over the face: the count's badge (a layer under its number, the core's OVERLAY text), the star
	p.badge = BW.Round(row.over, "w_badge", "badge", "ARTWORK", 7)
	p.badge:SetShown(false)
	p.star = BW.Round(row.over, "w_star_silver", "star_silver", "OVERLAY", 7)
	p.star:SetShown(false)
	-- the line under the subject (the core's row.text), the subtitles' width and place as the core had them
	local line = row:CreateFontString(nil, "OVERLAY")
	Look.Text(line, "text", D.SIZE.body, { face = D.Serif("body") })
	line:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -D.LINE_GAP)
	line:SetJustifyH("LEFT")
	line:SetJustifyV("TOP")
	line:Hide()
	p.line = line
	p.subW = Number(row.sub:GetWidth())
	parts[row] = p
	return p
end

--------------------------------------------------------------------------------
-- The bar
--------------------------------------------------------------------------------

-- what is left of the row's time (0 .. 1; held where a pause stopped it), else its share, else nil
local function Left(row)
	local start, dur = row.pStart, row.pDur
	if start and dur and dur > 0 then
		local v = (start + dur - (row.pPaused or GetTime())) / dur
		return v < 0 and 0 or (v > 1 and 1 or v)
	end
	return row.ringShare
end

-- the painted fill shown while it is at least as long as its two round ends (none squeezed at the last of a time)
local function FillShown(p, v)
	local f = p.fill
	if f then
		local w = Number(p.bar:GetWidth()) or 0
		-- (a bar not laid out yet, no width: shown)
		BH.ShowThree(f, w <= 0 or v * w >= (Number(f[1]:GetWidth()) or 0) + (Number(f[3]:GetWidth()) or 0))
	end
end

local BarTick = Perf.Shared("OnUpdate on a widget row's painted bar (only while its time runs)", function(bar, elapsed)
	bar.wait = (bar.wait or 0) - elapsed
	if bar.wait > 0 then
		return
	end
	bar.wait = D.TICK
	local v = Left(bar.row)
	if v then
		bar:SetValue(v)
		FillShown(parts[bar.row], v)
	end
end, "update")

-- (the game's own red and gold, as the concept's bars are: the palette's golds are the frames' muted brass, seen dull
-- on the fill in the simulator; its selectedTrim only where the game has no gold)
local function Fill(p, red)
	if p.red == red then
		return
	end
	p.red = red
	if p.fill then
		p.fillKind = red and "w_fill_red" or "w_fill_gold"
		BH.LayThree(p.fill, p.fillKind, p.bar:GetStatusBarTexture(), D.BAR_H)
		return
	end
	local fill = p.bar:GetStatusBarTexture()
	local c = red and _G.RED_FONT_COLOR or _G.NORMAL_FONT_COLOR
	if c and c.GetRGB then
		Look.Unpaint(fill)
		fill:SetVertexColor(c:GetRGB())
	else
		Look.Paint(fill, red and "selectedTab" or "selectedTrim", "vertex")
	end
end

local function Bar(row, p, key, on)
	local bar = p.bar
	local v = on and Left(row) or nil
	if not v then
		bar:Hide()
		Perf.SetScript(bar, "OnUpdate", nil)
		return
	end
	Fill(p, D.RED[key] and true or false)
	bar:SetValue(v)
	bar:Show()
	FillShown(p, v)
	bar.wait = 0
	Perf.SetScript(bar, "OnUpdate", (row.pDur and not row.pPaused) and BarTick or nil)
end

--------------------------------------------------------------------------------
-- The face, the plate, the count, the star
--------------------------------------------------------------------------------

-- a round face (the core's W.RoundIcon) in the portrait's ring `ring` units across, its picture in the opening
local function Ringed(face, ring)
	if Kit:BookCoin(face, true, "w_ring", ring, true) then
		-- (the picture in the ring's opening: shares of the face's own rect, the kit rim's)
		local rim = face.kitRim
		local size = Number(face:GetWidth()) or face.size
		if rim and size and size > 0 then
			local s = (size - (ring * BW.RING + D.OPEN_OVER)) / 2 / size
			local own = rim.ownOpening
			if not (own and own[1] == s) then
				rim.ownOpening = { s, s, s, s }
				Kit:SlotPlaceIcon(rim)
			end
		end
	end
end

-- the face's ring off again (the core's kit rim back as it was)
local function Unringed(face)
	local rim = face.kitRim
	if rim then
		rim.ownOpening = nil
	end
	Kit:BookCoin(face, false)
end

local function Face(row, key)
	local face = row.face
	Ringed(face, D.RING)
	if row.faceKind == "icon" and BW.Emblem(face.icon, D.EMBLEM[key]) then
		Look.Unpaint(face.icon)
		face.icon:SetVertexColor(1, 1, 1, 1)
	end
end

local function Plate(row, p, w, bodyValue)
	local title = row.title
	local shown = title:IsShown()
	BH.ShowThree(p.plate, shown)
	if not shown then
		return
	end
	local tw = Number(title:GetStringWidth()) or D.PLATE_MIN
	-- (as far as the title's own room: before a title-line value, or the row's right end less the time's room)
	local most
	if bodyValue then
		most = w - D.PLATE_X - D.Metrics.TIME_R - D.PLATE_GAP
	else
		most = w - D.PLATE_X - D.Metrics.TIME_R - (Number(row.time:GetStringWidth()) or 0) - D.VALUE_GAP
	end
	local pw = max(D.PLATE_MIN, min(tw + D.PLATE_PAD + D.PLATE_TIP, most))
	p.plateAt:SetWidth(pw)
	BH.LayThree(p.plate, "w_plate", p.plateAt, D.PLATE_H)
end

local function Badge(row, p)
	local on = row.countN ~= nil
	row.disc:SetAlpha(0)
	if p.edge then
		p.edge:SetAlpha(0)
	end
	if on then
		p.badge:Lay(row.disc, D.BADGE)
	end
	p.badge:SetShown(on)
end

local function Star(row, p)
	local crest = row.crest
	local kind = crest and crest:IsShown() and crest.kind
	local piece = (row.markOn or kind == "rareelite") and "w_star_gold" or (kind == "rare" and "w_star_silver") or nil
	if crest then
		crest:SetAlpha(0)
	end
	if row.markStar then
		row.markStar:SetAlpha(0)
	end
	if piece then
		p.star:Wear(piece)
		p.star:Lay(row.face, D.STAR, D.STAR_X, D.STAR_Y)
	end
	p.star:SetShown(piece ~= nil)
end

--------------------------------------------------------------------------------
-- The lines (the core's hooks: D.Line from its Fill, Metrics.Height before it sizes the row)
--------------------------------------------------------------------------------

-- the line under the subject (a secret laid as it is; "" or nil: none), a whisper's message in italics, ONE line cut
-- with an ellipsis (WGT0: two body lines at most; the whole text in the row's tooltip); the subtitles under it, as
-- wide as the row's room
function D.Line(row, key, text)
	local p = Parts(row)
	local line = p.line
	local on = text ~= nil and (Secret(text) or text ~= "")
	local width = D.Metrics.ROW_W - D.Metrics.TITLE_X - D.LINE_R
	line:SetWidth(width)
	row.sub:SetWidth(width)
	if on then
		local lean = D.QUOTE[key] and true or false
		line:SetText(text)
		-- (its face again, upright, in its ink: Look.Colour lays the text again; then leaning on its italic cut)
		Look.Colour(line, D.LINE_INK)
		if lean then
			MelloUI.LeanFace(line)
		end
		-- (one line: the client cuts a text that does not wrap at its width with an ellipsis; the brain, 2026-12-09, by
		-- WGT0: "line 2 the words, ONE line, cut with an ellipsis where it does not fit")
		line:SetWordWrap(false)
		if line.SetMaxLines then
			line:SetMaxLines(1)
		end
	else
		line:SetText("")
	end
	line:SetShown(on)
	row.sub:ClearAllPoints()
	row.sub:SetPoint("TOPLEFT", on and line or row.text, "BOTTOMLEFT", 0, -D.SUB_GAP)
end

local function ValueSize(row, size)
	if row.wSize ~= size then
		row.wSize = size
		Look.Text(row.time, "note", size)
	end
end

local function Unbounded(fs)
	local f = fs.GetUnboundedStringWidth or fs.GetStringWidth
	local ok, w = pcall(f, fs)
	return ok and Number(w) or 0
end

-- the value where WGT0 has it (D.BODY_VALUE): on the title's line at the value's size, or on the subject's line at
-- the body's (the subject then ending before it) -- there too a title-line value whose plate's word would not fit
-- before it (no word cut, none past its plate). The title ends where its plate's room ends. -> true on the subject's
-- line
local function Value(row, key)
	local time, text, title, m = row.time, row.text, row.title, D.Metrics
	local body = D.BODY_VALUE[key] and true or false
	if not body then
		ValueSize(row, D.SIZE.value)
		local tm = Number(time:GetStringWidth()) or 0
		local room = (Number(row:GetWidth()) or m.ROW_W) - m.TIME_R - tm - D.VALUE_GAP - D.PLATE_TIP - m.TITLE_X
		body = tm > 0 and Unbounded(title) > room
	end
	ValueSize(row, body and D.SIZE.body or D.SIZE.value)
	time:ClearAllPoints()
	if body then
		local th = Number(title:GetStringHeight())
		if not (th and th > 0) then
			th = D.SIZE.title
		end
		time:SetPoint("TOPRIGHT", row, "TOPRIGHT", -m.TIME_R, m.TITLE_Y - th - m.GAP)
		text:SetPoint("RIGHT", time, "LEFT", -D.VALUE_GAP, 0)
		title:SetPoint("RIGHT", row, "RIGHT", -(m.TIME_R + D.PLATE_GAP + D.PLATE_TIP), 0)
	else
		time:SetPoint("TOPRIGHT", row, "TOPRIGHT", -m.TIME_R, m.TIME_Y)
		text:SetPoint("RIGHT", row, "RIGHT", -m.TEXT_R, 0)
		title:SetPoint("RIGHT", time, "LEFT", -(D.VALUE_GAP + D.PLATE_TIP), 0)
	end
	return body
end

-- a text the client cut with an ellipsis: its whole text (else nil)
local function Whole(fs)
	if not (fs and fs.IsTruncated and fs:IsShown()) then
		return nil
	end
	local ok, cut = pcall(fs.IsTruncated, fs)
	if ok and not Secret(cut) and cut then
		return fs:GetText()
	end
	return nil
end

-- (the core's RowTip) the subject and the line as whole texts where the row shows them cut, else nil
function D.Cut(row)
	local p = parts[row]
	return Whole(row.text), p and Whole(p.line) or nil
end

local function Height(fs, fallback)
	return Number(fs:GetStringHeight()) or fallback
end

-- the row's height: its lines from the top (the plate's word, the subject, the line, the subtitles), then the bar's
-- trough or the room under the last line, then the coins' room under the frame (nButtons: the core's count)
function D.Metrics.Height(row, _, nButtons)
	local p = Parts(row)
	local m = D.Metrics
	local y = -m.TITLE_Y + Height(row.title, 16) + m.GAP + Height(row.text, 15)
	if p.line:IsShown() then
		y = y + D.LINE_GAP + Height(p.line, 15)
	end
	if row.sub:IsShown() then
		y = y + D.SUB_GAP + (row.subH or Height(row.sub, 0))
	end
	local bar = row.pDur or row.ringShare
	y = y + (bar and (D.BAR_GAP + D.TROUGH + D.BAR_FOOT) or D.FOOT) + D.FRAME_FOOT
	if (nButtons or 0) > 0 then
		y = y + D.HANG
	end
	return y
end

--------------------------------------------------------------------------------
-- The dress (the core's hook: Col.Wear)
--------------------------------------------------------------------------------

function D.Row(row, key, h)
	local p = Parts(row)
	local compact = row.compact and true or false
	if compact then
		p.frame:Hide()
		BH.ShowThree(p.plate, false)
		Bar(row, p, key, false)
		p.line:SetShown(false)
	else
		local w = Number(row:GetWidth()) or 0
		-- (the frame ends HANG over the row's foot where coins hang under it)
		local foot = D.FRAME_FOOT + (((row.nBtns or 0) > 0) and D.HANG or 0)
		p.rect:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -D.FRAME_R, foot)
		p.frame:Lay(p.rect, 0, nil, w - D.FRAME_X - D.FRAME_R, h - D.FRAME_TOP - foot)
		local bar = p.bar
		bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", D.BAR_X, foot + D.BAR_Y - D.FRAME_FOOT)
		bar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -D.BAR_R, foot + D.BAR_Y - D.FRAME_FOOT)
		Plate(row, p, w, Value(row, key))
		Bar(row, p, key, true)
		-- (the subtitles leaning on their italic cut, as WGT5 draws them)
		if row.sub:IsShown() then
			MelloUI.LeanFace(row.sub)
		end
	end
	-- (the ring's own swipe, its track and its light stand down for the bar; back while compact)
	local veil = compact and 1 or 0
	row.ring:SetAlpha(veil)
	row.track:SetAlpha(veil)
	row.spark:SetAlpha(veil)
	-- (the core's dark ground under every picture: the frame's end never shows in the opening)
	row.ground:Show()
	Face(row, key)
	Badge(row, p)
	Star(row, p)
end

-- a button's coin in its state (lit under the pointer, or while the core lights it; pushed in while held; greyed
-- while it cannot act)
local function CoinState(b)
	local c = b.wCoin
	if not (c and b.wOn) then
		return
	end
	local ok, enabled = pcall(b.IsEnabled, b)
	local off = ok and enabled == false
	c:State(b.wOver or b.wLit, b.wDown, off)
	c.tex:SetDesaturated(off)
end

local CoinEnter = Perf.Shared("OnEnter on a widget row's painted coin", function(b)
	b.wOver = true
	CoinState(b)
end, "script")
local CoinLeave = Perf.Shared("OnLeave on a widget row's painted coin", function(b)
	b.wOver = false
	CoinState(b)
end, "script")
local CoinDown = Perf.Shared("OnMouseDown on a widget row's painted coin", function(b)
	b.wDown = true
	CoinState(b)
end, "script")
local CoinUp = Perf.Shared("OnMouseUp on a widget row's painted coin", function(b)
	b.wDown = false
	CoinState(b)
end, "script")
local CoinHide = Perf.Shared("OnHide on a widget row's painted coin", function(b)
	b.wOver, b.wDown = false, false
end, "script")

function D.Button(b, glyph, icon, lit)
	if not b.wCoin then
		b.wCoin = BW.Round(b, "w_coin", "coin", "BACKGROUND", 3)
		b.wGlyph = b:CreateTexture(nil, "ARTWORK", nil, 4)
		b.wGlyph:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.wGlyph:SetSize(D.GLYPH, D.GLYPH)
		Perf.HookScript(b, "OnEnter", CoinEnter)
		Perf.HookScript(b, "OnLeave", CoinLeave)
		Perf.HookScript(b, "OnMouseDown", CoinDown)
		Perf.HookScript(b, "OnMouseUp", CoinUp)
		Perf.HookScript(b, "OnHide", CoinHide)
	end
	b.wOn, b.wLit = true, lit and true or false
	-- (the kit's rim away, the plain one, the dark disc, the hover light and the lit glow unseen under the coin)
	if b.askedKit then
		b:SetKit(false)
	end
	b.plainRim:SetAlpha(0)
	b.disc:SetAlpha(0)
	local hl = b:GetHighlightTexture()
	if hl then
		hl:SetAlpha(0)
	end
	if b.litGlow then
		b.litGlow:SetAlpha(0)
	end
	glyph = type(glyph) == "string" and glyph or nil
	b.wCoin:Wear(glyph and D.COIN[glyph] or "w_coin")
	b.wCoin:Lay(b, D.BUTTON)
	b.wCoin:SetShown(true)
	-- the painted glyph in the core's drawn one's place; a game icon stays on the stone as the core set it
	local painted = glyph and BH.Icon(b.wGlyph, "w_" .. glyph, D.GLYPH) or false
	b.wGlyph:SetShown(painted)
	b.icon:SetAlpha(painted and 0 or 1)
	CoinState(b)
end

local function ButtonOff(b)
	if not b.wOn then
		return
	end
	b.wOn = false
	b.wCoin:SetShown(false)
	b.wGlyph:Hide()
	b.icon:SetAlpha(1)
	b.plainRim:SetAlpha(1)
	b.disc:SetAlpha(1)
	local hl = b:GetHighlightTexture()
	if hl then
		hl:SetAlpha(1)
	end
	if b.litGlow then
		b.litGlow:SetAlpha(1)
	end
end

function D.RowOff(row)
	local p = parts[row]
	if p then
		p.frame:Hide()
		BH.ShowThree(p.plate, false)
		Bar(row, p, nil, false)
		p.badge:SetShown(false)
		p.star:SetShown(false)
		if p.edge then
			p.edge:SetAlpha(1)
		end
		-- (the line away; the subtitles where, as wide and as upright as the core had them)
		p.line:SetText("")
		row.wSize = nil
		p.line:Hide()
		if p.subW then
			row.sub:SetWidth(p.subW)
		end
	end
	row.sub:ClearAllPoints()
	row.sub:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -6)
	Look.Colour(row.sub, nil)
	row.disc:SetAlpha(1)
	row.ring:SetAlpha(1)
	row.track:SetAlpha(1)
	row.spark:SetAlpha(1)
	row.ground:SetShown(row.faceKind == "model")   -- (the core's: a 3D face's alone)
	if row.crest then
		row.crest:SetAlpha(1)
	end
	if row.markStar then
		row.markStar:SetAlpha(1)
	end
	Unringed(row.face)
	for i = 1, #row.btns do
		ButtonOff(row.btns[i])
	end
end

--------------------------------------------------------------------------------
-- The fold row ("+N more", the core's FoldFill asks after each fill)
--------------------------------------------------------------------------------

local folds = setmetatable({}, { __mode = "k" })   -- [fold row] = its painted parts

function D.Fold(f, k, on)
	local fp = folds[f]
	if not on then
		if fp and fp.on then
			fp.on = false
			BH.ShowThree(fp.plate, false)
			f.band:SetShown(true)
			W.Paint(f.label, "selectedTrim", "text")
			for i = 1, #f.icons do
				Unringed(f.icons[i])
			end
		end
		return
	end
	if not fp then
		fp = {}
		fp.at = f:CreateTexture(nil, "BACKGROUND")
		fp.at:SetPoint("LEFT", f, "LEFT", 0, 0)
		fp.at:SetPoint("RIGHT", f, "RIGHT", 0, 0)
		fp.at:SetHeight(D.FOLD_H)
		fp.plate = BH.NewThree(f, "BACKGROUND", 2)
		folds[f] = fp
	end
	if not fp.on then
		fp.on = true
		f.band:SetShown(false)
		Kit:Unpaint(f.label, "text")
		local ink = D.Metrics.TITLE_INK
		if ink then
			f.label:SetTextColor(ink[1], ink[2], ink[3])
		end
	end
	BH.LayThree(fp.plate, BH.Piece("w_fold") and "w_fold" or "w_plate", fp.at, D.FOLD_H)
	BH.ShowThree(fp.plate, true)
	for i = 1, k do
		Ringed(f.icons[i], D.FOLD_RING)
	end
end
D.folds = folds

-- (its own parts by row, and the dress itself on Kit.BookWidget: the suite's part, f124/widgetbook, and a dump read
-- them)
D.parts = parts
BW.Dress = D
Rem.SetRowDress(D)

-- (the player's font pick changed: the faces again, on the core's texts and the dress's own line)
MelloUI:On("fonts", function()
	if Rem.RowTexts then
		Rem.RowTexts()
	end
	for _, p in pairs(parts) do
		if p.line then
			Look.Text(p.line, "text", D.SIZE.body, { face = D.Serif("body") })
		end
	end
end, "WidgetRowPainted faces")
