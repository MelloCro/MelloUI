--------------------------------------------------------------------------------
-- MelloUI Dungeon Call - the notice (2.1.116)
--
-- A call that fits you arrives as a small notice near the top of the game's screen (the user's pick B, 2026-12-03),
-- in each look's own drawing (M1 / O1 / D1, DungeonCallLook.lua), and goes by itself after T.HOLD (the mouse over it
-- holds it). A click opens the call card; a right click puts it away. Its arrival, the user's pick A: the left end
-- with the picture shut comes first, the picture opens in a flash, the rest unrolls from it; under Reduce Motion or
-- with Dungeon Call Motion off it fades in. Its sound plays as it comes (each look's own, Call Sound). Made at the
-- first call, laid again in the look in use at each one. Oldschool's is D's (the Gatehouse, the user's pick of
-- 2026-12-06): the gate in the bar's niche, the words in the books' inks on its parchment, the head line in the title
-- ink.
--
--   D.ShowNotice(call)   D.HideNotice()   D.HideCall()   D.CallEnded(call)
--------------------------------------------------------------------------------

local _, ns = ...
local D = ns.DungeonCall
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_DungeonCall (notice)")
local Shared = Perf.Shared
local C_Timer = Perf.C_Timer
local W = MelloUI.Widgets
local Anim = MelloUI.Anim
local Look = D.Look
local T, S, Tr = D.T, D.S, D.Tr
local min, max = math.min, math.max
local concat = table.concat

local TEXT = {
	head = "Dungeon call:",
	open = "%s open",
	answer = "click to answer",
	both = "%s and %s",
}

local N = {
	TOP = -96,          -- units from the game screen's top
	AIR = 10,           -- units after the longer line
	LINE_GAP = 3,
	LENGTH = 1.3,       -- seconds of the arrival
	CAP_IN = 0.25,      -- the left end fades in (and drops DROP units)
	DROP = 8,
	FLASH = { 0.28, 0.48 },   -- the flash over the picture; it opens at its height
	OPENS = 0.36,
	UNROLL = { 0.42, 1.05 },  -- the rest unrolls
	WORDS = { 0.85, 1.2 },    -- the words fade in
	FADE = 0.4,         -- the plain fade (Reduce Motion, motion off), and the leaving
	GATE_LINES = { 8.5, 9 },   -- D's: the head line's middle above the bar's middle, the second's under it (units)
	GLOW = "Interface\\AddOns\\MelloUI\\Media\\Textures\\SoftGlowRound.tga",
}

local B = {}   -- the parts: frame, cap, pic, flash, left, clip, tail (the left piece past its socket), mids, right, head, name, sub
local shownCall, holdTimer

--------------------------------------------------------------------------------
-- The frame (made at the first call)
--------------------------------------------------------------------------------

local function Ease(t)
	return 1 - (1 - t) * (1 - t)
end

local function Share(t, span)
	return max(0, min(1, (t - span[1]) / (span[2] - span[1])))
end

-- the arrival's every moment (Anim:Drive's step: a share of N.LENGTH)
local Step = Shared("the Dungeon Call notice's arrival", function(f, share)
	local t = share * N.LENGTH
	local cap = min(1, t / N.CAP_IN)
	B.cap:SetAlpha(cap)
	B.cap:SetPoint("TOPLEFT", f, "TOPLEFT", 0, N.DROP * (1 - Ease(cap)))
	local fl = Share(t, N.FLASH)
	B.flash:SetAlpha(fl > 0 and fl < 1 and math.sin(fl * math.pi) or 0)
	local open = t >= N.OPENS
	B.pic:SetShown(open)
	B.shut:SetShown(not open)
	B.clip:SetWidth(math.max(0.01, B.restW * Ease(Share(t, N.UNROLL))))
	B.words:SetAlpha(Share(t, N.WORDS))
end, "update")

local Leave = Shared("the Dungeon Call notice's hold", function()
	holdTimer = nil
	if B.frame and B.frame:IsShown() and not B.frame:IsMouseOver() then
		Anim:FadeOut(B.frame, N.FADE)
	end
end, "timer")

local function Hold(secs)
	if holdTimer then
		holdTimer:Cancel()
	end
	holdTimer = C_Timer.NewTimer(secs, Leave)
end

local OnClick = Shared("OnClick on the Dungeon Call notice", function(_, mouse)
	local c = shownCall
	D.HideNotice(true)
	if mouse == "RightButton" or not c then
		return
	end
	if D.OpenCard then
		D.OpenCard(c)
	end
end, "script")

local OnEnter = Shared("OnEnter on the Dungeon Call notice", function()
	if holdTimer then
		holdTimer:Cancel()
		holdTimer = nil
	end
end, "script")

local OnLeave = Shared("OnLeave on the Dungeon Call notice", function()
	Hold(3)
end, "script")

local function Build()
	if B.frame then
		return B.frame
	end
	local f = CreateFrame("Button", "MelloUIDungeonCallNotice", UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f:Hide()
	Perf.SetScript(f, "OnClick", OnClick)
	Perf.SetScript(f, "OnEnter", OnEnter)
	Perf.SetScript(f, "OnLeave", OnLeave)
	B.frame = f
	-- the left end with its socket: the picture under the drawing (shut, then open), the flash over it
	local cap = CreateFrame("Frame", nil, f)
	B.cap = cap
	B.shut = cap:CreateTexture(nil, "BORDER")
	B.pic = cap:CreateTexture(nil, "BORDER")
	B.left = cap:CreateTexture(nil, "ARTWORK")
	B.left:SetPoint("TOPLEFT")
	B.flash = cap:CreateTexture(nil, "OVERLAY")
	B.flash:SetTexture(N.GLOW)
	B.flash:SetBlendMode("ADD")
	W.Paint(B.flash, "selectedTrim", "vertex")
	-- the rest, unrolled from the left end: the plain middle laid side by side as the words need, the right end
	local clip = CreateFrame("Frame", nil, f)
	clip:SetClipsChildren(true)
	B.clip = clip
	local rest = CreateFrame("Frame", nil, clip)
	rest:SetPoint("TOPLEFT")
	B.rest = rest
	B.mids = {}
	B.right = rest:CreateTexture(nil, "ARTWORK")
	-- the words: "Dungeon call: <dungeon>", then the open roles and "click to answer"
	local words = CreateFrame("Frame", nil, f)
	words:SetAllPoints(f)
	words:SetFrameLevel(clip:GetFrameLevel() + 5)
	B.words = words
	B.head = W.Text(words, "MelloUIFont_GameFontNormal", TEXT.head, "text")
	B.name = W.Text(words, "MelloUIFont_GameFontNormal", nil, "selectedTrim")
	B.name:SetPoint("LEFT", B.head, "RIGHT", 4, 0)
	B.sub = W.Text(words, "MelloUIFont_GameFontHighlightSmall", nil, "text")
	return f
end

-- the open roles in words ("Healer and Damage open")
local function OpenWords(c)
	local names = {}
	for _, letter in ipairs(T.ORDER) do
		if D.Wants(c, letter) > 0 then
			names[#names + 1] = D.RoleName(letter)
		end
	end
	local said
	if #names >= 2 then
		said = Tr(TEXT.both):format(concat(names, ", ", 1, #names - 1), names[#names])
	else
		said = names[1] or ""
	end
	return Tr(TEXT.open):format(said)
end

-- the notice laid in the look in use for this call's words
local function Lay(c)
	local theme = Look.Theme()
	local A = Look.Art(theme)
	local n = A.notice
	local f = B.frame
	B.head:SetText(Tr(TEXT.head))
	B.name:SetText(c.name or "")
	B.sub:SetText(OpenWords(c) .. "  -  " .. Tr(TEXT.answer))
	B.head:ClearAllPoints()
	B.sub:ClearAllPoints()
	if Look.Gatehouse(theme) then
		-- (D's: both lines round the parchment's middle, as the sketch set them; dark ink, the head in the title's)
		B.head:SetPoint("LEFT", f, "TOPLEFT", n.text, -(n.mid - N.GATE_LINES[1]))
		B.sub:SetPoint("LEFT", f, "TOPLEFT", n.text, -(n.mid + N.GATE_LINES[2]))
		Look.Ink(B.head, theme, "title")
		Look.Ink(B.name, theme, "title")
		Look.Ink(B.sub, theme, "text")
	else
		B.head:SetPoint("TOPLEFT", f, "TOPLEFT", n.text, -(n.mid - 17))
		B.sub:SetPoint("TOPLEFT", B.head, "BOTTOMLEFT", 0, -N.LINE_GAP)
		Look.Ink(B.head, theme, nil, "text")
		Look.Ink(B.name, theme, nil, "selectedTrim")
		Look.Ink(B.sub, theme, nil, "text")
	end
	local textW = max(B.head:GetStringWidth() + 4 + B.name:GetStringWidth(), B.sub:GetStringWidth())
	-- the pieces: the left end's socket comes first (to n.capAt: D's left piece runs on to the bar's middle, its
	-- parchment after the gate's curtain unrolled with the rest -- the user, 2026-12-06: "it starts from the middle")
	local leftW, h = Look.Size(theme, "left")
	local capW = min(n.capAt or leftW, leftW)
	Look.Lay(B.left, theme, "left", 0, capW / leftW)
	local tail = leftW - capW
	if tail > 0 then
		B.tail = B.tail or B.rest:CreateTexture(nil, "ARTWORK")
		Look.Lay(B.tail, theme, "left", capW / leftW, 1)
		B.tail:ClearAllPoints()
		B.tail:SetPoint("TOPLEFT", B.rest, "TOPLEFT", 0, 0)
		B.tail:Show()
	elseif B.tail then
		B.tail:Hide()
	end
	local midW = Look.Size(theme, "mid")
	local rightW = Look.Size(theme, "right")
	local need = max(1, n.text + textW + N.AIR - leftW)
	local x, i = 0, 0
	while x < need do
		i = i + 1
		local m = B.mids[i]
		if not m then
			m = B.rest:CreateTexture(nil, "ARTWORK")
			B.mids[i] = m
		end
		local take = min(midW, need - x)
		-- (a part of the middle: its end next to the right end, as the sketch cut it)
		Look.Lay(m, theme, "mid", 1 - take / midW, 1)
		m:ClearAllPoints()
		m:SetPoint("TOPLEFT", B.rest, "TOPLEFT", tail + x, 0)
		m:Show()
		x = x + take
	end
	for j = i + 1, #B.mids do
		B.mids[j]:Hide()
	end
	Look.Lay(B.right, theme, "right")
	B.right:ClearAllPoints()
	B.right:SetPoint("TOPLEFT", B.rest, "TOPLEFT", tail + need, 0)
	B.restW = tail + need + rightW
	B.rest:SetSize(B.restW, h)
	B.cap:SetSize(capW, h)
	B.clip:ClearAllPoints()
	B.clip:SetPoint("TOPLEFT", f, "TOPLEFT", capW, 0)
	B.clip:SetHeight(h)
	f:SetSize(capW + B.restW, h)
	-- the picture in the socket, the flash over it
	local px, py, side = n.pic[1], n.pic[2], n.pic[3]
	for _, tex in ipairs({ B.pic, B.shut }) do
		Look.Lay(tex, theme, tex == B.pic and "open" or "shut")
		tex:SetSize(side, side)
		tex:ClearAllPoints()
		tex:SetPoint("CENTER", B.cap, "TOPLEFT", px, -py)
	end
	B.flash:SetSize(side * 1.9, side * 1.9)
	B.flash:ClearAllPoints()
	B.flash:SetPoint("CENTER", B.cap, "TOPLEFT", px, -py)
	MelloUI:PlayPoint(f, "TOP", "TOP", 0, N.TOP)
end

--------------------------------------------------------------------------------
-- Showing and hiding
--------------------------------------------------------------------------------

local function Moving()
	return D.M.db and D.M.db.motion ~= false and not Anim.reduceMotion
end

function D.ShowNotice(c)
	local f = Build()
	shownCall = c
	S.shown = c
	Anim:Stop(f)
	Lay(c)
	f:SetAlpha(1)
	B.flash:SetAlpha(0)
	f:Show()
	D.Sound()
	if Moving() then
		Step(f, 0)
		Anim:Drive(f, Step, N.LENGTH, "linear")
	else
		Step(f, 1)
		f:SetAlpha(0)
		Anim:FadeIn(f, N.FADE)
	end
	Hold(T.HOLD)
end

function D.HideNotice(now)
	if holdTimer then
		holdTimer:Cancel()
		holdTimer = nil
	end
	local f = B.frame
	if not (f and f:IsShown()) then
		return
	end
	Anim:Stop(f)
	if now then
		f:Hide()
	else
		Anim:FadeOut(f, N.FADE)
	end
end

-- a call's notice and card gone (you joined a group, Dungeon Call off)
function D.HideCall()
	D.HideNotice(true)
	if D.CloseCard then
		D.CloseCard()
	end
end

-- the caller ended the call: its notice goes; its card says so
function D.CallEnded(c)
	if shownCall == c then
		D.HideNotice()
	end
	if D.CardEnded then
		D.CardEnded(c)
	end
end

-- (the tests')
D.NoticeParts, D.NoticeStep = B, Step
