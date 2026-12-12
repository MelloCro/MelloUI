--------------------------------------------------------------------------------
-- MelloUI Oldschool - the talking head in the Book's style (2.1.117; the user's pick "1. Talking head: A" of
-- Workspace/BuildData/masters/gilded_chronicle/production/concept_talkinghead_TH0, the plan
-- docs/plans/window-shell.md 16.20)
--
-- The game's TalkingHeadFrame (a scripted speaker's line: their face, name and words; rare -- this client's Edit Mode
-- hides its switch, Camelot's EditModeManagerOverrides) on ChatGPT's painted pieces (ORDER TH1, cut by
-- Tools/make_book_talkinghead.py into Media/TalkingHead: ns.TalkingHeadBookData), while Oldschool's effects are on
-- (Kit:IsOn("effects")) and the Design Standard is here:
--   * the panel: the dark stone in its iron rail with the brass corner brackets, worn by the game's own text
--     background (its region, its rect, its fades: the game sets its atlas again at every line, ours goes on after);
--   * the face in the round brass ring: the game's square portrait frame stands down, the ring lies over the game's
--     3D face, its opening as wide as the face, the panel's own stone laid over the face's square corners round it
--     (a mask of the ring's disc), both on a frame of the face's, so they fade in and out with it;
--   * the name on its own plate at the panel's top, as take A has it (the plate's middle at take A's place across,
--     its pointed ends round the name, as tall and as wide round it as take A's): the game's name in the standard's
--     speaker face, the plate fading with it (a new name is laid while it is faded out);
--   * the words beside the ring under the plate, in the standard's quotation face (Alegreya Italic), light ink on
--     the dark stone; the game's own sizing to fit kept;
--   * the close button on the shell's brass coin (Kit.BookWindow's close), in the game's place, fading with it.
-- Off (another look, the effects off): the game's own art, places, faces and colours again.
--
-- Nothing at login: one OnShow hook on the frame; the dress is made the first time it shows.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local DATA = ns.TalkingHeadBookData
local head = _G.TalkingHeadFrame
if not (Kit and DATA and Kit.BookHud and Kit.BookWindow and type(head) == "table" and type(head.HookScript) == "function"
	and head.BackgroundFrame and head.PortraitFrame and head.NameFrame and head.TextFrame and head.MainFrame
	and head.MainFrame.Model and head.BackgroundFrame.TextBackground and head.NameFrame.Name
	and head.TextFrame.Text) then
	return
end

local Perf = MelloUI.Perf:Scope("Oldschool TalkingHead")
local Num = MelloUI.Safe.Number
local Secret = MelloUI.Safe.IsSecret
local BH, BW = Kit.BookHud, Kit.BookWindow
local OWNER = "Oldschool: the talking head"
local DIR = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\TalkingHead\\"
local NAME_ROLE, TEXT_ROLE, MATERIAL, INK = "DialogueSpeaker", "NarrativeQuotation", "DS", "PrimaryText"
-- take A measured (the concept's panel 327 px for the game's 155 units): the plate 1.7 of the name's size tall, 0.94
-- of it in from each pointed end, its top 1 unit under the panel's, its middle 0.528 of the panel across; the words
-- 18 units right of the ring, 8 under the plate
local PLATE_EM, PLATE_PAD_EM, PLATE_TOP, PLATE_X = 1.7, 0.94, 1, 0.528
local TEXT_GAP, TEXT_UNDER = 18, 8
-- the game's own (TalkingHeadUI.xml): the words' lower right corner, the face's place
local TEXT_RIGHT, TEXT_FOOT = -42, 12
local MODEL_X, MODEL_Y = 21, 21   -- (MainFrame.Model at TOPLEFT 21, -21: the face's square in the panel)

local TH = { data = DATA, rec = nil }
Kit.BookTalkingHead = TH

function TH.On()
	local Design = MelloUI.Design
	return Kit:IsOn("effects") and Design ~= nil and Design:Ready() and true or false
end

local function Points(region)
	local list = {}
	for i = 1, region:GetNumPoints() do
		list[i] = { region:GetPoint(i) }
	end
	return list
end

local function Place(region, list)
	region:ClearAllPoints()
	for _, p in ipairs(list) do
		region:SetPoint(p[1], p[2], p[3], p[4], p[5])
	end
end

local function Colour(fs)
	local r, g, b, a = fs:GetTextColor()
	local sr, sg, sb, sa = fs:GetShadowColor()
	if Secret(r) or Secret(sr) then
		return nil
	end
	return { r, g, b, a, sr, sg, sb, sa }
end

-- the panel on the game's text background (after the game set its atlas)
local function Panel(rec)
	local tb = head.BackgroundFrame.TextBackground
	local p = DATA.panel
	tb:SetTexture(DIR .. p.file)
	tb:SetTexCoord(p.box[1] / p.sheet[1], p.box[3] / p.sheet[1], p.box[2] / p.sheet[2], p.box[4] / p.sheet[2])
	rec.panelled = true
	MelloUI.Perf.WriteBack("Talking head: the Book's panel after the game's atlas")
end

-- the ring and the stone round it, on a frame of the face's (made once)
local function MakeRing(rec)
	local model = head.MainFrame.Model
	local f = CreateFrame("Frame", nil, model)
	f:SetAllPoints(model)
	f:EnableMouse(false)
	local fw, fh = DATA.frame[1], DATA.frame[2]
	local p = DATA.panel
	local ox, oy = MODEL_X, MODEL_Y
	local face = DATA.face
	-- the panel's own stone over the face's square, where the panel lies under it
	local patch = f:CreateTexture(nil, "BACKGROUND", nil, 0)
	patch:SetTexture(DIR .. p.file)
	local su, sv = p.box[3] / p.sheet[1] / fw, p.box[4] / p.sheet[2] / fh
	patch:SetTexCoord(ox * su, (ox + face) * su, oy * sv, (oy + face) * sv)
	patch:SetAllPoints(model)
	local r = DATA.ring
	local mask = f:CreateMaskTexture()
	mask:SetTexture(DIR .. DATA.hole.file, "CLAMPTOWHITE", "CLAMPTOWHITE")
	mask:SetSize(r.w, r.h)
	mask:SetPoint("CENTER", model, "CENTER", -r.dx, r.dy)
	patch:AddMaskTexture(mask)
	local ring = f:CreateTexture(nil, "ARTWORK", nil, 0)
	local s = DATA.parts.sheet
	ring:SetTexture(DIR .. DATA.parts.file)
	ring:SetTexCoord(r.box[1] / s[1], r.box[3] / s[1], r.box[2] / s[2], r.box[4] / s[2])
	ring:SetSize(r.w, r.h)
	ring:SetPoint("CENTER", model, "CENTER", -r.dx, r.dy)
	rec.ringFrame, rec.ring, rec.patch, rec.mask = f, ring, patch, mask
	rec.ringRight = ox + face / 2 + r.out   -- (units from the frame's left: the ring's right edge)
end

-- the plate's textures: its left end, its right end, its middle again and again (made on need, on the name's frame,
-- between the panel and the name)
local function PlateTex(rec, i)
	local t = rec.plate[i]
	if not t then
		t = head.NameFrame:CreateTexture(nil, "BORDER", nil, 0)
		t:SetTexture(DIR .. DATA.parts.file)
		rec.plate[i] = t
	end
	return t
end

-- the name's fades (the game fades the name itself, not its frame)
local NAME_FADES = { head.NameFrame.Fadein, head.NameFrame.Fadeout, head.NameFrame.Close }

-- the name's alpha now: from a fade that plays, by its own progress (an animation's alpha is not one the region is
-- asked for on every client), else the alpha it was left at
local function NameAlpha()
	for _, g in ipairs(NAME_FADES) do
		if g and g:IsPlaying() then
			for _, a in ipairs({ g:GetAnimations() }) do
				if a:GetObjectType() == "Alpha" and (a:IsPlaying() or a:IsDelaying()) then
					local from, to = Num(a:GetFromAlpha()), Num(a:GetToAlpha())
					local p = a:IsDelaying() and 0 or Num(a:GetSmoothProgress())
					if from and to and p then
						return from + (to - from) * p
					end
				end
			end
		end
	end
	local ok, a = pcall(head.NameFrame.Name.GetAlpha, head.NameFrame.Name)
	return ok and Num(a) or 1
end

local function PlateAlpha(rec)
	local a = NameAlpha()
	for _, t in ipairs(rec.plate) do
		t:SetAlpha(a)
	end
end

-- the plate round the name: as tall as take A's for the name's size, its ends round the name's width
local function Plate(rec)
	local name = head.NameFrame.Name
	local q, s = DATA.plate, DATA.parts.sheet
	local x0, y0, x1, y1, endL, endR = q.box[1], q.box[2], q.box[3], q.box[4], q.ends[1], q.ends[2]
	local size = rec.nameSize or 18
	local h = size * PLATE_EM
	local k = h / (y1 - y0)   -- units a px of the file
	local okW, sw = pcall(name.GetUnboundedStringWidth, name)
	sw = okW and Num(sw) or 0
	local w = math.max(sw + 2 * PLATE_PAD_EM * size, (endL + endR) * k + 1)
	local cx = DATA.frame[1] * PLATE_X
	local left, top = cx - w / 2, -PLATE_TOP
	local i = 1
	local function Put(px0, px1, len, x)
		local t = PlateTex(rec, i)
		t:SetTexCoord(px0 / s[1], px1 / s[1], y0 / s[2], y1 / s[2])
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", head, "TOPLEFT", x, top)
		t:SetSize(math.max(len, 0.01), h)
		t:Show()
		i = i + 1
	end
	Put(x0, x0 + endL, endL * k, left)
	Put(x1 - endR, x1, endR * k, left + w - endR * k)
	local span = (x1 - x0) - endL - endR
	local x, to = left + endL * k, left + w - endR * k
	while x < to - 0.01 do
		local len = math.min(span * k, to - x)
		Put(x0 + endL, x0 + endL + len / k, len, x)
		x = x + len
	end
	for j = i, #rec.plate do
		rec.plate[j]:Hide()
	end
	rec.plateFoot = PLATE_TOP + h
	PlateAlpha(rec)
end

-- the name and the words in the standard's faces and ink, in take A's places
local function Words(rec)
	local Design = MelloUI.Design
	local name, text = head.NameFrame.Name, head.TextFrame.Text
	local nface, nsize = BW.Face(NAME_ROLE, MelloUI.Safe.Text(name:GetText()), name)
	local tface, tsize = BW.Face(TEXT_ROLE, MelloUI.Safe.Text(text:GetText()), text)
	local flags = Design:Flag(MATERIAL)
	if nface then
		BW.Wear(name, nface, nsize, flags)
		rec.nameSize = nsize
	end
	if tface then
		local _, _, _, gap = Design:Role(TEXT_ROLE)
		BW.Wear(text, tface, tsize, flags, gap)
	end
	Design:Paint(name, MATERIAL, INK)
	Design:Paint(text, MATERIAL, INK)
	rec.painted = Colour(name)
	local h = (rec.nameSize or 18) * PLATE_EM
	name:ClearAllPoints()
	name:SetPoint("CENTER", head, "TOPLEFT", DATA.frame[1] * PLATE_X, -(PLATE_TOP + h / 2))
	text:ClearAllPoints()
	text:SetPoint("TOPLEFT", head, "TOPLEFT", rec.ringRight + TEXT_GAP, -(PLATE_TOP + h + TEXT_UNDER))
	text:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", TEXT_RIGHT, TEXT_FOOT)
end

-- the close button on the shell's coin, its own art faded
local function CloseArt(rec, on)
	local close = head.MainFrame.CloseButton
	if not close then
		return
	end
	if on and not rec.coin then
		rec.coin = BH.Part(close, "window_close", BW.data.share.close, "ARTWORK", 2)
		local function State(key, value)
			return function()
				rec[key] = value
				if rec.on then
					rec.coin:State(rec.over, rec.down, false)
				end
			end
		end
		Perf.HookScript(close, "OnEnter", State("over", true))
		Perf.HookScript(close, "OnLeave", State("over", false))
		Perf.HookScript(close, "OnMouseDown", State("down", true))
		Perf.HookScript(close, "OnMouseUp", State("down", false))
		Perf.HookScript(close, "OnHide", function()
			rec.over, rec.down = false, false
		end)
		rec.closeArt = { close:GetNormalTexture(), close:GetPushedTexture(), close:GetHighlightTexture(),
			close:GetDisabledTexture() }
	end
	if not rec.coin then
		return
	end
	for _, t in pairs(rec.closeArt) do
		if on then
			Kit:Fade(t)
		else
			Kit:Unfade(t)
		end
	end
	rec.coin:SetShown(on)
	if on then
		local okW, cw = pcall(close.GetWidth, close)
		cw = okW and Num(cw) or 24
		rec.coin:Lay(close, cw * BW.CLOSE)
		rec.coin:State(rec.over, rec.down, false)
	end
end

local Dress

-- the game's line laid (its atlases, colours and words set): ours after it
local function AfterLine()
	local rec = TH.rec
	if not (rec and rec.on) then
		Dress()
		return
	end
	-- (the game's colours for the line, kept for the look's off: a line the game did not lay -- no speaker -- leaves
	-- ours, which are not kept)
	local name, text = head.NameFrame.Name, head.TextFrame.Text
	for key, fs in pairs({ nameColour = name, textColour = text }) do
		local c, ours = Colour(fs), rec.painted
		if c and not (ours and math.abs(c[1] - ours[1]) < 0.002 and math.abs(c[2] - ours[2]) < 0.002
			and math.abs(c[3] - ours[3]) < 0.002) then
			rec[key] = c
		end
	end
	Words(rec)
	Plate(rec)
end

-- the plate's alpha follows the name's while one of its fades plays (the game fades the name itself, not its frame)
local function FadeWithName(rec)
	local nf = head.NameFrame
	local groups = NAME_FADES
	local driver = CreateFrame("Frame", nil, head)
	local function Tick()
		PlateAlpha(rec)
		for _, g in ipairs(groups) do
			if g and g:IsPlaying() then
				return
			end
		end
		driver:SetScript("OnUpdate", nil)
	end
	local function Start()
		if rec.on then
			PlateAlpha(rec)
			Perf.SetScript(driver, "OnUpdate", Tick)
		end
	end
	for _, g in ipairs(groups) do
		if g then
			Perf.hooksecurefunc(g, "Play", Start)
		end
	end
	Perf.hooksecurefunc(nf.Name, "SetAlpha", function()
		if rec.on then
			PlateAlpha(rec)
		end
	end)
	-- a new name (set a little after the line's start, while faded out): the plate round it
	Perf.hooksecurefunc(nf.Name, "SetText", function()
		if rec.on then
			Plate(rec)
		end
	end)
	rec.driver = driver
end

-- the frame in the Book's look as it should be now (made at its first showing)
function Dress()
	local rec = TH.rec
	local on = TH.On()
	if not rec then
		if not on then
			return
		end
		local name, text = head.NameFrame.Name, head.TextFrame.Text
		local tb = head.BackgroundFrame.TextBackground
		local okA, atlas = pcall(tb.GetAtlas, tb)
		rec = { plate = {}, namePoints = Points(name), textPoints = Points(text),
			atlas = (okA and type(atlas) == "string" and not Secret(atlas) and atlas ~= "") and atlas
				or "TalkingHeads-TextBackground",
			nameColour = Colour(name), textColour = Colour(text) }
		TH.rec = rec
		MakeRing(rec)
		FadeWithName(rec)
		-- the game sets its text background's atlas at every line: the Book's panel after it
		Perf.hooksecurefunc(tb, "SetAtlas", function(_, a)
			if rec.on then
				if type(a) == "string" and not Secret(a) then
					rec.atlas = a
				end
				Panel(rec)
			end
		end)
	end
	if rec.on == on then
		return rec
	end
	rec.on = on
	local name, text = head.NameFrame.Name, head.TextFrame.Text
	local tb, portrait = head.BackgroundFrame.TextBackground, head.PortraitFrame.Portrait
	rec.ringFrame:SetShown(on)
	CloseArt(rec, on)
	if on then
		Panel(rec)
		portrait:Hide()
		Words(rec)
		Plate(rec)
	else
		rec.panelled = false
		tb:SetAtlas(rec.atlas, true)
		portrait:Show()
		for _, t in ipairs(rec.plate) do
			t:Hide()
		end
		BW.Unwear(name)
		BW.Unwear(text)
		Place(name, rec.namePoints)
		Place(text, rec.textPoints)
		for fs, c in pairs({ [name] = rec.nameColour, [text] = rec.textColour }) do
			fs:SetTextColor(c[1], c[2], c[3], c[4])
			fs:SetShadowColor(c[5], c[6], c[7], c[8])
		end
	end
	return rec
end

Perf.HookScript(head, "OnShow", function()
	Dress()
end)
if type(head.PlayCurrent) == "function" then
	Perf.hooksecurefunc(head, "PlayCurrent", AfterLine)
end

-- the look switched, the standard arrived or the player's fonts changed: as it should be now
local function Again()
	local rec = TH.rec
	if rec and rec.on and TH.On() then
		Words(rec)
		Plate(rec)
		return
	end
	if rec or head:IsShown() then
		Dress()
	end
end
TH.Again, TH.Dress = Again, Dress
MelloUI:On("look:effects", Again, OWNER)
MelloUI:On("design", Again, OWNER)
MelloUI:On("fonts", Again, OWNER)
