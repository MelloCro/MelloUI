--------------------------------------------------------------------------------
-- MelloUI Oldschool - the mirror timers in the Book's style (2.1.117; the user's pick "3. Mirror timers: 1" of
-- Workspace/BuildData/masters/gilded_chronicle/production/timers_zone_concept_take1, the plan
-- docs/plans/buffs-book.md)
--
-- The game's breath, fatigue and feign death bars (MirrorTimerContainer's three MirrorTimerTemplate frames) on
-- ChatGPT's painted plate (ORDER ZT1, cut by Tools/make_book_timers.py into Media/Timers: ns.TimersBookData), while
-- Oldschool's effects are on (Kit:IsOn("effects")) and the Design Standard is here:
--   * the plate as made (its iron frame, the dark channel, the rail, the stone strip) stands where the game's frame
--     art stood: as tall as the timer frame (32), its own proportions, centred; the game's text box, background and
--     frame faded under it (Kit:Fade);
--   * the game's own bar runs in the painted channel (its anchors laid on the channel: no size of ours, the engine's
--     value and fading untouched), its fill the painted grey swirl tinted in take 1's colour for the timer (breath
--     blue, fatigue yellow, feign death green: the colours the game's own fills have). The game sets its fill at
--     each timer's start (MirrorTimerMixin:Setup), so ours goes on after that -- at a start, never per frame;
--   * the game's word under it, in the stone strip, in the concept's serif (Alegreya SemiBold, the standard's
--     dialogue face) at take 1's size, light ink on the dark stone (the standard's DS) -- the player's own Titles
--     face keeps the game's font (theirs wins, as on the zone text).
-- Off (another look, the effects off): the game's own art, places, fill and font again.
--
-- Nothing at login: three OnShow hooks on the timer frames and one OnEvent hook on their container; a frame is
-- dressed the first time it shows (one texture made).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local DATA = ns.TimersBookData
local box = _G.MirrorTimerContainer
if not (Kit and DATA and type(box) == "table" and type(box.HookScript) == "function"
	and type(box.mirrorTimers) == "table") then
	return
end

local Perf = MelloUI.Perf:Scope("Oldschool MirrorTimers")
local Call = MelloUI.Safe.Call
local OWNER = "Oldschool: the mirror timers"
local DIR = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Timers\\"
-- the game's own (MirrorTimerTemplate, 1.60.1): the frame's height, the bar's place and the fill's atlas a timer
local FRAME_H = 32
local BAR_Y = -2
local BAR_ATLAS = "ui-castingbar-filling-standard"
local WORD_ROLE, WORD_MATERIAL = "DialogueOption", "DS"

local MT = { data = DATA, recs = setmetatable({}, { __mode = "k" }) }   -- [a timer frame] = its record
Kit.BookTimers = MT

function MT.On()
	local Design = MelloUI.Design
	return Kit:IsOn("effects") and Design ~= nil and Design:Ready() and true or false
end

-- the player's Titles face is their own pick (the game's font stays on the word)
local function Theirs()
	local fonts = MelloUI.GetModule and MelloUI:GetModule("Fonts")
	return fonts ~= nil and fonts.TitleStandardOn ~= nil and not fonts:TitleStandardOn()
end

-- the frame's own art under the plate: its text box, its frame and the unnamed background texture
local function GameArt(frame)
	local art = { frame.TextBorder, frame.Border }
	for i = 1, select("#", frame:GetRegions()) do
		local region = select(i, frame:GetRegions())
		if region:IsObjectType("Texture") and region ~= frame.TextBorder and region ~= frame.Border
			and region:GetDrawLayer() == "BACKGROUND" then
			art[#art + 1] = region
		end
	end
	return art
end

-- the fill: ours at the timer's colour while dressed, else the game's own for its timer
local function Fill(frame, rec)
	local bar = frame.StatusBar
	if rec.on then
		local t = DATA.tint[frame.timer] or DATA.tint.EXHAUSTION
		bar:SetStatusBarTexture(DIR .. DATA.fill)
		bar:SetStatusBarColor(t[1], t[2], t[3])
		MelloUI.Perf.WriteBack("Mirror timers: the Book's fill after the game's Setup")
	else
		local atlas = frame.timer and _G.MirrorTimerAtlas and _G.MirrorTimerAtlas[frame.timer]
		bar:SetStatusBarTexture(atlas or BAR_ATLAS)
		bar:SetStatusBarColor(1, 1, 1)
	end
end

local function Lay(frame, rec)
	local W, H = FRAME_H * DATA.aspect, FRAME_H
	local plate, bar, text = rec.plate, frame.StatusBar, frame.Text
	plate:ClearAllPoints()
	plate:SetPoint("TOP", frame, "TOP", 0, 0)
	plate:SetSize(W, H)
	local c, s = DATA.channel, DATA.strip
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", plate, "TOPLEFT", c[1] * W, -c[2] * H)
	bar:SetPoint("BOTTOMRIGHT", plate, "TOPLEFT", c[3] * W, -c[4] * H)
	text:ClearAllPoints()
	text:SetPoint("TOPLEFT", plate, "TOPLEFT", s[1] * W, -s[2] * H)
	text:SetPoint("BOTTOMRIGHT", plate, "TOPLEFT", s[3] * W, -s[4] * H)
end

-- the game's own places again (MirrorTimerTemplate's anchors)
local function Unlay(frame)
	local bar, text = frame.StatusBar, frame.Text
	bar:ClearAllPoints()
	bar:SetPoint("TOP", frame, "TOP", 0, BAR_Y)
	text:ClearAllPoints()
	text:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
	text:SetPoint("BOTTOMRIGHT", frame.TextBorder, "BOTTOMRIGHT", 0, 2)
end

local function Word(frame, rec)
	local text = frame.Text
	local Design = MelloUI.Design
	local face = rec.on and not Theirs() and Design:Role(WORD_ROLE) or nil
	if face then
		MelloUI:SetFace(text, face, DATA.word * FRAME_H, Design:Flag(WORD_MATERIAL), rec.object or nil)
		Design:Paint(text, WORD_MATERIAL, "PrimaryText")
		rec.faced = true
	elseif rec.faced then
		rec.faced = false
		if rec.object then
			text:SetFontObject(rec.object)
		end
	end
end

-- the frame in the Book's look as it should be now (made at its first dressing)
local function Dress(frame)
	local rec = MT.recs[frame]
	local on = MT.On()
	if not rec then
		if not on then
			return
		end
		local object = Call(frame.Text, "GetFontObject")
		rec = { art = GameArt(frame), object = type(object) == "table" and object or _G.GameFontHighlightSmall }
		rec.plate = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
		rec.plate:SetTexture(DIR .. DATA.plate)
		local b, S = DATA.box, DATA.sheet
		rec.plate:SetTexCoord(b[1] / S[1], b[3] / S[1], b[2] / S[2], b[4] / S[2])
		MT.recs[frame] = rec
	end
	if rec.on == on and rec.laid then
		return rec
	end
	rec.on, rec.laid = on, true
	rec.plate:SetShown(on)
	for _, region in ipairs(rec.art) do
		if on then
			Kit:Fade(region)
		else
			Kit:Unfade(region)
		end
	end
	if on then
		Lay(frame, rec)
	else
		Unlay(frame)
	end
	Word(frame, rec)
	Fill(frame, rec)
	return rec
end

-- a timer frame shown (a timer started, or Edit Mode's preview): dressed, its fill after the game's
local function OnTimerShow(frame)
	local rec = Dress(frame)
	if rec and rec.on then
		Fill(frame, rec)
	end
end

-- the container's events: a timer started again while its frame shows (no OnShow) takes the game's fill -- ours on
local function OnBoxEvent(_, event)
	if event ~= "MIRROR_TIMER_START" and event ~= "PLAYER_ENTERING_WORLD" then
		return
	end
	for _, frame in ipairs(box.mirrorTimers) do
		local rec = MT.recs[frame]
		if rec and rec.on and frame:IsShown() then
			Fill(frame, rec)
		end
	end
end

for _, frame in ipairs(box.mirrorTimers) do
	if type(frame) == "table" and frame.StatusBar and frame.Text and frame.TextBorder then
		Perf.HookScript(frame, "OnShow", OnTimerShow)
	end
end
Perf.HookScript(box, "OnEvent", OnBoxEvent)

-- the look switched, the standard arrived or the player's fonts changed: every dressed frame as it should be now
local function Again()
	for frame, rec in pairs(MT.recs) do
		rec.laid = false   -- (Dress lays it all again: the word's face too)
		Dress(frame)
	end
end
MT.Again = Again
MelloUI:On("look:effects", Again, OWNER)
MelloUI:On("design", Again, OWNER)
MelloUI:On("fonts", Again, OWNER)
