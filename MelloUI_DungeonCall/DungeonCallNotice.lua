--------------------------------------------------------------------------------
-- MelloUI Dungeon Call - the notice and its reminder (2.1.116; the reminder 2.1.117)
--
-- A call that fits you arrives as a small notice (the user's pick B, 2026-12-03), in each look's own drawing (M1 /
-- O1 / D1, DungeonCallLook.lua). Its arrival, the user's pick A: the left end with the picture shut comes first, the
-- picture opens in a flash, the rest unrolls from it; under Reduce Motion or with Dungeon Call Motion off it fades in.
-- Its sound plays as it comes (each look's own, Call Sound). Oldschool's is D's (the Gatehouse, the user's pick of
-- 2026-12-06): the gate in the bar's niche, the words in the books' inks on its parchment, the head line in the title
-- ink.
--
-- The reminder (2.1.117; the user, 2026-12-09: "I think that people might even miss the Dungeon Call, and fail to
-- click on it in time, maybe if the Group is open, that notification can stay up somewhere and last until the group
-- closes or is full?", "maybe above the Chat?"; the picks of dungeon_call_reminder_sketch: "Stack order: Oldest
-- nearest the chat", "Reminder and chat fade: Stays visible", "Reminder behaviour: Fine", the size full): the notice
-- stays while its call lives, above the chat. It arrives at the top of the game's screen as before (the arrival A,
-- picked by the user, 2026-12-09: "2. A"), and after T.HOLD it fades out there and fades in above the chat, N.FADE
-- each (the mouse over it holds it at the top). Then it stands still: no motion, no sound, nothing per frame, in a fight too,
-- never faded with the chat (its parent is UIParent, never the chat's).
--   * The stack: N.MAX at most, the oldest nearest the chat, each newer one above it; a newer one past N.MAX takes the
--     oldest's place (the oldest goes, the rest step down). One going: the ones above it step down. Its place: the
--     stack's holder, BOTTOMLEFT on the chat's top left N.GAP over it (MelloUI's Chat View with the frame a look paints
--     round it, else the game's tab row, or the line you type in where that is laid over the tabs), so it follows the
--     chat; no chat shown: the game screen's lower left. The holder is Edit Layout's "Dungeon Call reminder" (the one
--     mover and store, so it is in the profiles): a place given there is kept and wins over the chat's.
--   * It goes on the caller's End (the group full, the listing closed, End Call), at T.LIFE, when you are in a group,
--     on Join or Not Now on its card, on a right click on it, and when Dungeon Call is switched off. A left click opens
--     its card; while the card shows that call, its reminder is hidden; the card closed without an answer, it is back.
--   * Kept per character (MelloUIDungeonCalls, GetServerTime: GetTime starts again with the client): after a /reload
--     or a relog within a call's life it is back above the chat, with no arrival and no sound. A made-up call (the
--     test's) is never kept.
-- Made at the first call (the holder also when Edit Layout opens: its plate), laid again in the look in use at a
-- switch.
--
--   D.ShowNotice(call)   D.HideCall()   D.CallEnded(call)   D.RestoreCalls()   D.Reminders (the stack's parts)
--------------------------------------------------------------------------------

local _, ns = ...
local D = ns.DungeonCall
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_DungeonCall (notice)")
local Shared = Perf.Shared
local C_Timer = Perf.C_Timer
local W = MelloUI.Widgets
local Anim = MelloUI.Anim
local Num = MelloUI.Safe.Number
local Look = D.Look
local T, S, Tr = D.T, D.S, D.Tr
local min, max = math.min, math.max
local concat, tremove = table.concat, table.remove
local ipairs, type, pcall, rawget = ipairs, type, pcall, rawget

local TEXT = {
	head = "Dungeon call:",
	open = "%s open",
	answer = "click to answer",
	both = "%s and %s",
	mover = "Dungeon Call reminder",
	none = "No Dungeon Call to answer.",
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
	FADE = 0.4,         -- the plain fade (Reduce Motion, motion off), and A's move from the top to the chat
	GATE_LINES = { 8.5, 9 },   -- D's: the head line's middle above the bar's middle, the second's under it (units)
	GLOW = "Interface\\AddOns\\MelloUI\\Media\\Textures\\SoftGlowRound.tga",
	-- the reminder
	MAX = 3,            -- reminders standing at most
	GAP = 8,            -- units between the chat's top and the lowest reminder
	STACK = 4,          -- units between two reminders
	HOME = { 35, 350 }, -- no chat shown: the stack's lower left, units from the game screen's
	PLACE = { 300, 56 },   -- the holder's size before its first reminder (Edit Layout's plate)
	KEY = "dungeonCallReminder",
	KEEP = 1,           -- the kept calls' form
}

local pool = {}   -- the notices: { frame, cap, shut, pic, left, flash, clip, rest, mids, right, tail, words, head, name,
                  -- sub, restW, call, settling }
local R = { stack = {}, top = nil, card = nil, holder = nil, timer = nil, hold = nil }
D.Reminders = R

--------------------------------------------------------------------------------
-- A notice (made at the first call; one per call standing, N.MAX + 1 at most)
--------------------------------------------------------------------------------

local function Ease(t)
	return 1 - (1 - t) * (1 - t)
end

local function Share(t, span)
	return max(0, min(1, (t - span[1]) / (span[2] - span[1])))
end

-- the arrival's every moment (Anim:Drive's step: a share of N.LENGTH)
local Step = Shared("the Dungeon Call notice's arrival", function(f, share)
	local P = f.parts
	local t = share * N.LENGTH
	local cap = min(1, t / N.CAP_IN)
	P.cap:SetAlpha(cap)
	P.cap:SetPoint("TOPLEFT", f, "TOPLEFT", 0, N.DROP * (1 - Ease(cap)))
	local fl = Share(t, N.FLASH)
	P.flash:SetAlpha(fl > 0 and fl < 1 and math.sin(fl * math.pi) or 0)
	local open = t >= N.OPENS
	P.pic:SetShown(open)
	P.shut:SetShown(not open)
	P.clip:SetWidth(math.max(0.01, P.restW * Ease(Share(t, N.UNROLL))))
	P.words:SetAlpha(Share(t, N.WORDS))
end, "update")

local Leave = Shared("the Dungeon Call notice's hold at the top", function()
	R.hold = nil
	local P = R.top
	if P and P.frame:IsShown() and not P.frame:IsMouseOver() then
		R.Settle(P)
	end
end, "timer")

local function Hold(secs)
	if R.hold then
		R.hold:Cancel()
	end
	R.hold = C_Timer.NewTimer(secs, Leave)
end

local function StopHold()
	if R.hold then
		R.hold:Cancel()
		R.hold = nil
	end
end

-- a notice's call answered: its card opens (a left click; the controller's key, D.Answer)
local function Answer(P)
	local c = P.call
	if R.top == P then
		R.Settle(P, true)   -- (into the stack at once: hidden there while its card shows)
	end
	if D.OpenCard then
		R.card = c
		D.OpenCard(c)
		R.HookCard()
	end
	R.Lay()
end

local OnClick = Shared("OnClick on a Dungeon Call notice", function(self, mouse)
	local P = self.parts
	local c = P and P.call
	if not c then
		return
	end
	if mouse == "RightButton" then
		c.dismissed = true
		R.Lay()
		return
	end
	Answer(P)
end, "script")

local OnEnter = Shared("OnEnter on a Dungeon Call notice", function(self)
	if R.top == self.parts then
		StopHold()
	end
end, "script")

local OnLeave = Shared("OnLeave on a Dungeon Call notice", function(self)
	if R.top == self.parts then
		Hold(3)
	end
end, "script")

local function Build()
	local i = #pool + 1
	local f = CreateFrame("Button", i == 1 and "MelloUIDungeonCallNotice" or ("MelloUIDungeonCallNotice" .. i), UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f:Hide()
	Perf.SetScript(f, "OnClick", OnClick)
	Perf.SetScript(f, "OnEnter", OnEnter)
	Perf.SetScript(f, "OnLeave", OnLeave)
	local P = { frame = f, mids = {} }
	f.parts = P
	-- the left end with its socket: the picture under the drawing (shut, then open), the flash over it
	local cap = CreateFrame("Frame", nil, f)
	P.cap = cap
	P.shut = cap:CreateTexture(nil, "BORDER")
	P.pic = cap:CreateTexture(nil, "BORDER")
	P.left = cap:CreateTexture(nil, "ARTWORK")
	P.left:SetPoint("TOPLEFT")
	P.flash = cap:CreateTexture(nil, "OVERLAY")
	P.flash:SetTexture(N.GLOW)
	P.flash:SetBlendMode("ADD")
	W.Paint(P.flash, "selectedTrim", "vertex")
	-- the rest, unrolled from the left end: the plain middle laid side by side as the words need, the right end
	local clip = CreateFrame("Frame", nil, f)
	clip:SetClipsChildren(true)
	P.clip = clip
	local rest = CreateFrame("Frame", nil, clip)
	rest:SetPoint("TOPLEFT")
	P.rest = rest
	P.right = rest:CreateTexture(nil, "ARTWORK")
	-- the words: "Dungeon call: <dungeon>", then the open roles and "click to answer"
	local words = CreateFrame("Frame", nil, f)
	words:SetAllPoints(f)
	words:SetFrameLevel(clip:GetFrameLevel() + 5)
	P.words = words
	P.head = W.Text(words, "MelloUIFont_GameFontNormal", TEXT.head, "text")
	P.name = W.Text(words, "MelloUIFont_GameFontNormal", nil, "selectedTrim")
	P.name:SetPoint("LEFT", P.head, "RIGHT", 4, 0)
	P.sub = W.Text(words, "MelloUIFont_GameFontHighlightSmall", nil, "text")
	pool[i] = P
	return P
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

-- a notice laid in the look in use for its call's words (its place is the caller's)
local function Lay(P, c)
	local theme = Look.Theme()
	local A = Look.Art(theme)
	local n = A.notice
	local f = P.frame
	P.call = c
	P.theme = theme
	P.head:SetText(Tr(TEXT.head))
	P.name:SetText(c.name or "")
	P.sub:SetText(OpenWords(c) .. "  -  " .. Tr(TEXT.answer))
	P.head:ClearAllPoints()
	P.sub:ClearAllPoints()
	if Look.Gatehouse(theme) then
		-- (D's: both lines round the parchment's middle, as the sketch set them; dark ink, the head in the title's)
		P.head:SetPoint("LEFT", f, "TOPLEFT", n.text, -(n.mid - N.GATE_LINES[1]))
		P.sub:SetPoint("LEFT", f, "TOPLEFT", n.text, -(n.mid + N.GATE_LINES[2]))
		Look.Ink(P.head, theme, "title")
		Look.Ink(P.name, theme, "title")
		Look.Ink(P.sub, theme, "text")
	else
		P.head:SetPoint("TOPLEFT", f, "TOPLEFT", n.text, -(n.mid - 17))
		P.sub:SetPoint("TOPLEFT", P.head, "BOTTOMLEFT", 0, -N.LINE_GAP)
		Look.Ink(P.head, theme, nil, "text")
		Look.Ink(P.name, theme, nil, "selectedTrim")
		Look.Ink(P.sub, theme, nil, "text")
	end
	local textW = max(P.head:GetStringWidth() + 4 + P.name:GetStringWidth(), P.sub:GetStringWidth())
	-- the pieces: the left end's socket comes first (to n.capAt: D's left piece runs on to the bar's middle, its
	-- parchment after the gate's curtain unrolled with the rest -- the user, 2026-12-06: "it starts from the middle")
	local leftW, h = Look.Size(theme, "left")
	local capW = min(n.capAt or leftW, leftW)
	Look.Lay(P.left, theme, "left", 0, capW / leftW)
	local tail = leftW - capW
	if tail > 0 then
		P.tail = P.tail or P.rest:CreateTexture(nil, "ARTWORK")
		Look.Lay(P.tail, theme, "left", capW / leftW, 1)
		P.tail:ClearAllPoints()
		P.tail:SetPoint("TOPLEFT", P.rest, "TOPLEFT", 0, 0)
		P.tail:Show()
	elseif P.tail then
		P.tail:Hide()
	end
	local midW = Look.Size(theme, "mid")
	local rightW = Look.Size(theme, "right")
	local need = max(1, n.text + textW + N.AIR - leftW)
	local x, i = 0, 0
	while x < need do
		i = i + 1
		local m = P.mids[i]
		if not m then
			m = P.rest:CreateTexture(nil, "ARTWORK")
			P.mids[i] = m
		end
		local take = min(midW, need - x)
		-- (a part of the middle: its end next to the right end, as the sketch cut it)
		Look.Lay(m, theme, "mid", 1 - take / midW, 1)
		m:ClearAllPoints()
		m:SetPoint("TOPLEFT", P.rest, "TOPLEFT", tail + x, 0)
		m:Show()
		x = x + take
	end
	for j = i + 1, #P.mids do
		P.mids[j]:Hide()
	end
	Look.Lay(P.right, theme, "right")
	P.right:ClearAllPoints()
	P.right:SetPoint("TOPLEFT", P.rest, "TOPLEFT", tail + need, 0)
	P.restW = tail + need + rightW
	P.rest:SetSize(P.restW, h)
	P.cap:SetSize(capW, h)
	P.clip:ClearAllPoints()
	P.clip:SetPoint("TOPLEFT", f, "TOPLEFT", capW, 0)
	P.clip:SetHeight(h)
	f:SetSize(capW + P.restW, h)
	-- the picture in the socket, the flash over it
	local px, py, side = n.pic[1], n.pic[2], n.pic[3]
	for _, tex in ipairs({ P.pic, P.shut }) do
		Look.Lay(tex, theme, tex == P.pic and "open" or "shut")
		tex:SetSize(side, side)
		tex:ClearAllPoints()
		tex:SetPoint("CENTER", P.cap, "TOPLEFT", px, -py)
	end
	P.flash:SetSize(side * 1.9, side * 1.9)
	P.flash:ClearAllPoints()
	P.flash:SetPoint("CENTER", P.cap, "TOPLEFT", px, -py)
end

local function Moving()
	return D.M.db and D.M.db.motion ~= false and not Anim.reduceMotion
end

-- the arrival on a notice laid and placed: its motion (or its fade) and its sound
local function Arrive(P)
	local f = P.frame
	Anim:Stop(f)
	f:SetAlpha(1)
	P.flash:SetAlpha(0)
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
end

-- a notice standing still, whole (no arrival under way)
local function Still(P)
	local f = P.frame
	Anim:Stop(f)
	Step(f, 1)
	f:SetAlpha(1)
end

local function Free(P)
	Anim:Stop(P.frame)
	P.frame:Hide()
	P.call, P.settling = nil, nil
	if R.top == P then
		R.top = nil
		StopHold()
	end
end

-- the notice of a call (laid for it), or a free one laid for it
local function FrameFor(c)
	for _, P in ipairs(pool) do
		if P.call == c then
			return P, false
		end
	end
	local P
	for _, p in ipairs(pool) do
		if not p.call then
			P = p
			break
		end
	end
	P = P or Build()
	Lay(P, c)
	Still(P)
	return P, true
end

--------------------------------------------------------------------------------
-- The stack above the chat
--------------------------------------------------------------------------------

-- a call still to remind of: not ended, answered, put away or past its life
local function Alive(c)
	return type(c) == "table" and not c.ended and not c.answered and not c.dismissed
		and (D.Now() - (c.at or 0)) <= T.LIFE
end
R.Alive = Alive

local function Live()
	return D.M.isEnabled and true or false
end

local function Shown(f)
	if type(f) ~= "table" or type(f.IsShown) ~= "function" then
		return false
	end
	local ok, on = pcall(f.IsShown, f)
	return ok and on == true
end

local function Edge(f, how)
	local ok, v = pcall(f[how], f)
	return ok and Num(v) or nil
end

-- the chat on the screen -> the frame the stack hangs over, x, y from its top left (nil: no chat shown)
function R.ChatBox()
	-- MelloUI's Chat View: over the frame a look paints round it (its reach past the view's top and left)
	local View = rawget(MelloUI, "ChatView")
	if type(View) == "table" and View.on and Shown(View.frame) then
		local pad = type(View.framePad) == "table" and View.framePad or {}
		return View.frame, -(Num(pad.outL) or 0), Num(pad.outT) or 0
	end
	-- the game's chat: over its row of tabs, or over the line you type in where that is laid over the tabs
	local chat = rawget(_G, "DEFAULT_CHAT_FRAME")
	if not Shown(chat) then
		return nil
	end
	local dock = rawget(_G, "GeneralDockManager")
	local base = Shown(dock) and dock or chat
	local box = rawget(chat, "editBox")
	if type(box) == "table" and box.GetTop then
		local boxT, baseT = Edge(box, "GetTop"), Edge(base, "GetTop")
		local boxL, baseL = Edge(box, "GetLeft"), Edge(base, "GetLeft")
		if boxT and baseT and boxL and baseL and boxT > baseT then
			return box, baseL - boxL, 0
		end
	end
	return base, 0, 0
end

-- the stack's own place: over the chat, else the game screen's lower left (the mover's default)
function R.Home(h)
	h = h or R.holder
	if not h then
		return false
	end
	local box, x, y = R.ChatBox()
	h:ClearAllPoints()
	if box then
		h:SetPoint("BOTTOMLEFT", box, "TOPLEFT", x, y + N.GAP)
	else
		MelloUI:PlayPoint(h, "BOTTOMLEFT", "BOTTOMLEFT", N.HOME[1], N.HOME[2])
	end
	return true
end

-- a place given in Edit Layout (kept, or being given now): the store's, never the chat's
local function Given()
	if MelloUI.EditingLayout and MelloUI:EditingLayout() then
		return true
	end
	return MelloUI.GetPosition ~= nil and MelloUI:GetPosition(N.KEY) ~= nil
end

function R.Holder()
	local h = R.holder
	if h then
		return h
	end
	h = CreateFrame("Frame", "MelloUIDungeonCallReminder", UIParent)
	h:SetSize(N.PLACE[1], N.PLACE[2])
	h:SetFrameStrata("MEDIUM")
	h:SetClampedToScreen(true)
	h:EnableMouse(false)
	h:Hide()
	R.holder = h
	R.Home(h)
	R.entry = MelloUI:RegisterMover(h, h, { key = N.KEY, anchor = "BOTTOMLEFT", default = R.Home, min = 0.5, max = 2,
		base = 1, label = TEXT.mover, page = "DungeonCall", category = "chat", placeholder = true, when = Live })
	return h
end

-- (Edit Layout's plate: the holder made as it opens, while Dungeon Call is on)
if MelloUI.AddMoverSource then
	MelloUI:AddMoverSource(function()
		if Live() then
			R.Holder()
		end
	end)
end

-- a call onto the stack's top; past N.MAX the oldest goes
local function Push(c)
	local stack = R.stack
	for i = #stack, 1, -1 do
		if stack[i] == c then
			tremove(stack, i)
		end
	end
	stack[#stack + 1] = c
	while #stack > N.MAX do
		tremove(stack, 1)
	end
end

local function Standing(c)
	for _, s in ipairs(R.stack) do
		if s == c then
			return true
		end
	end
	return false
end

local function CardOn(c)
	local B = D.CardParts
	return R.card == c and type(B) == "table" and Shown(B.frame)
end

local Expire = Shared("the Dungeon Call reminder's life", function()
	R.timer = nil
	R.Lay()
end, "timer")

-- one timer, at the soonest end of a call's life (nothing per frame)
local function Arm()
	if R.timer then
		R.timer:Cancel()
		R.timer = nil
	end
	local now, soon = D.Now(), nil
	local function Take(c)
		local left = (c.at or now) + T.LIFE - now
		soon = soon and min(soon, left) or left
	end
	for _, c in ipairs(R.stack) do
		Take(c)
	end
	if R.top and R.top.call then
		Take(R.top.call)
	end
	if soon then
		R.timer = C_Timer.NewTimer(max(0.1, soon + 0.05), Expire)
	end
end

local function ServerNow()
	local fn = rawget(_G, "GetServerTime")
	if type(fn) == "function" then
		local ok, v = pcall(fn)
		v = ok and Num(v)
		if v then
			return v
		end
	end
	return time and time() or nil
end
R.ServerNow = ServerNow

-- when a call came, on the server's clock (GetTime starts again with the client)
local function Stamp(c)
	if not c.server then
		local now = ServerNow()
		c.server = now and (now - (D.Now() - (c.at or D.Now()))) or nil
	end
end

local KEEP = { "id", "sender", "who", "act", "name", "lo", "hi", "role", "open", "size", "class", "faction", "level",
	"server" }

-- the calls still to remind of, kept per character (a made-up one never): the stack, oldest first, then the one at
-- the top; nothing written for a character that never had one
function R.Keep()
	local list = {}
	local function Add(c)
		if Alive(c) and not c.test and c.server then
			local k = { acts = {} }
			for _, key in ipairs(KEEP) do
				k[key] = c[key]
			end
			for i, a in ipairs(type(c.acts) == "table" and c.acts or {}) do
				k.acts[i] = a
			end
			list[#list + 1] = k
		end
	end
	for _, c in ipairs(R.stack) do
		Add(c)
	end
	if R.top then
		Add(R.top.call)
	end
	if #list == 0 and rawget(_G, "MelloUIDungeonCalls") == nil then
		return
	end
	_G.MelloUIDungeonCalls = { v = N.KEEP, calls = list }
end

-- every reminder laid: the gone ones out, the rest standing on the holder, the oldest lowest; the one whose card
-- shows hidden (the ones above it step down); the holder over the chat unless a place was given in Edit Layout
function R.Lay()
	local stack = R.stack
	for i = #stack, 1, -1 do
		if not Alive(stack[i]) then
			tremove(stack, i)
		end
	end
	if R.top and not Alive(R.top.call) then
		Free(R.top)
	end
	for _, P in ipairs(pool) do
		if P.call and P ~= R.top and not Standing(P.call) then
			Free(P)
		end
	end
	local h = R.holder
	if #stack > 0 then
		h = R.Holder()
	end
	if h then
		if not Given() then
			R.Home(h)
		end
		local prev, wide, tall = nil, 0, 0
		for _, c in ipairs(stack) do
			local P = FrameFor(c)
			local f = P.frame
			-- (A: one still fading out at the top comes when it has)
			if CardOn(c) and not P.settling then
				f:Hide()
			elseif not P.settling then
				f:SetParent(h)
				f:SetFrameStrata("MEDIUM")
				f:SetClampedToScreen(false)
				f:ClearAllPoints()
				if prev then
					f:SetPoint("BOTTOMLEFT", prev, "TOPLEFT", 0, N.STACK)
				else
					f:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
				end
				f:Show()
				wide = max(wide, f:GetWidth())
				tall = tall + (prev and N.STACK or 0) + f:GetHeight()
				prev = f
			end
		end
		if prev then
			h:SetSize(wide, tall)
			h:Show()
		else
			h:Hide()
		end
	end
	R.Keep()
	Arm()
end

-- A: the notice at the top goes above the chat (`now`: at once, no fade -- a click on it, a newer call)
function R.Settle(P, now)
	if R.top ~= P then
		return
	end
	R.top = nil
	StopHold()
	local c = P.call
	if not Alive(c) then
		Free(P)
		R.Lay()
		return
	end
	Push(c)
	if now then
		Still(P)
		R.Lay()
		return
	end
	P.settling = true
	Anim:Stop(P.frame)
	Anim:To(P.frame, "alpha", 0, N.FADE, "inQuad", R.Settled)
	R.Lay()
end

R.Settled = Shared("the Dungeon Call notice comes above the chat", function(f)
	local P = f.parts
	if not (P and P.settling) then
		return
	end
	P.settling = nil
	Still(P)
	R.Lay()
	if f:IsShown() then
		f:SetAlpha(0)
		Anim:FadeIn(f, N.FADE)
	end
end, "handler")

-- its card closed (its X, Escape, Join, Not Now, another call's notice): the reminders laid again
local CardHidden = Shared("the Dungeon Call card hidden: its call's reminder back", function()
	R.card = nil
	R.Lay()
end, "script")

function R.HookCard()
	local B = D.CardParts
	local f = type(B) == "table" and B.frame or nil
	if f and not R.cardHooked then
		R.cardHooked = true
		Perf.HookScript(f, "OnHide", CardHidden)
	end
end

-- the look switched: every notice standing laid again in it (the skin's switch, Oldschool's on its area's)
local function Relay()
	local any = false
	for _, P in ipairs(pool) do
		if P.call and P.theme ~= Look.Theme() then
			Lay(P, P.call)
			if not P.settling and R.top ~= P then
				Still(P)
			end
			any = true
		end
	end
	if R.top then
		MelloUI:PlayPoint(R.top.frame, "TOP", "TOP", 0, N.TOP)
	end
	if any then
		R.Lay()
	end
end
MelloUI:On("skin", Relay, "Dungeon Call's reminders")
MelloUI:On("look:copy", Relay, "Dungeon Call's reminders")

-- the chat changed (its view, its frame's reach, the line you type in moved, the Chat module on or off): the stack
-- over it again, after the chat has laid itself (never while a place given in Edit Layout holds it)
local Rehome = Shared("Dungeon Call's reminders: over the chat again", function()
	local h = R.holder
	if h and h:IsShown() and not Given() then
		R.Home(h)
	end
end, "timer")
MelloUI:On("setting", function(module)
	if module == "Chat" and R.holder then
		C_Timer.After(0, Rehome)
	end
end, "Dungeon Call's reminders")
MelloUI:On("drawn", function(what)
	if what == "chat" and R.holder then
		C_Timer.After(0, Rehome)
	end
end, "Dungeon Call's reminders")

--------------------------------------------------------------------------------
-- Coming and going
--------------------------------------------------------------------------------

-- a call arrives (D.Receive, D.Test)
function D.ShowNotice(c)
	S.shown = c
	-- (a call of the same id stands for the one before it: the test's again)
	for i = #R.stack, 1, -1 do
		if R.stack[i] ~= c and R.stack[i].id == c.id then
			tremove(R.stack, i)
		end
	end
	if R.top and R.top.call ~= c and R.top.call and R.top.call.id == c.id then
		Free(R.top)
	end
	Stamp(c)
	-- at the top of the game's screen; one already there goes above the chat at once
	if R.top then
		R.Settle(R.top, true)
	end
	local P = FrameFor(c)
	local f = P.frame
	f:SetParent(UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	MelloUI:PlayPoint(f, "TOP", "TOP", 0, N.TOP)
	R.top = P
	Arrive(P)
	Hold(T.HOLD)
	R.Lay()
end

-- every call's reminder and card gone (you are in a group, Dungeon Call off)
function D.HideCall()
	for _, c in ipairs(R.stack) do
		c.dismissed = true
	end
	if R.top and R.top.call then
		R.top.call.dismissed = true
	end
	R.Lay()
	if D.CloseCard then
		D.CloseCard()
	end
end

-- the caller ended the call: its reminder goes; its card says so
function D.CallEnded(c)
	R.Lay()
	if D.CardEnded then
		D.CardEnded(c)
	end
end

-- the calls kept for this character, back above the chat (a /reload, a relog): no arrival, no sound; those past
-- their life dropped. -> how many came back
function D.RestoreCalls()
	local kept = rawget(_G, "MelloUIDungeonCalls")
	if type(kept) ~= "table" or kept.v ~= N.KEEP or type(kept.calls) ~= "table" then
		return 0
	end
	local now, server, n = D.Now(), ServerNow(), 0
	-- (never one already standing or arriving: a call that came in the moments before)
	local there = {}
	for _, c in ipairs(R.stack) do
		there[c.id or false] = true
	end
	if R.top and R.top.call then
		there[R.top.call.id or false] = true
	end
	for _, k in ipairs(kept.calls) do
		local at = type(k) == "table" and Num(k.server)
		local age = at and server and server - at
		if age and age >= 0 and age <= T.LIFE and type(k.id) == "string" and not S.calls[k.id] and not there[k.id] then
			local c = { acts = {}, at = now - age, shown = true, kept = true }
			for _, key in ipairs(KEEP) do
				c[key] = k[key]
			end
			for i, a in ipairs(type(k.acts) == "table" and k.acts or {}) do
				c.acts[i] = a
			end
			S.calls[c.id] = c
			Push(c)
			n = n + 1
		end
	end
	R.Lay()
	return n
end

-- (2.1.124; a player: "There is no button to interact with the gamepad for the dungeon notification") the newest
-- call's card opened, as a left click on its notice does; the card is the pad's (its D-pad, A, B) while it shows. A key
-- binding (Bindings.xml: the game's Key Bindings, or a controller addon's own) and /mellocall. -> true when one opened
function D.Answer()
	local P = R.top and R.top.call and Alive(R.top.call) and R.top or nil
	if not P then
		for i = #R.stack, 1, -1 do
			local c = R.stack[i]
			if Alive(c) and not CardOn(c) then
				P = FrameFor(c)
				break
			end
		end
	end
	if not P then
		-- (a card already open is the answer: nothing said then)
		local B = D.CardParts
		if not (type(B) == "table" and Shown(B.frame)) then
			MelloUI:Announce(Tr(TEXT.none), "info")
		end
		return false
	end
	Answer(P)
	return true
end
MelloUI.DungeonCallAnswer = D.Answer   -- (Bindings.xml's)

BINDING_NAME_MELLOUI_DUNGEONCALL_ANSWER = "Dungeon Call: answer the newest call"
if MelloUI.Lang and MelloUI.Lang.BindingLabel then
	MelloUI.Lang:BindingLabel("BINDING_NAME_MELLOUI_DUNGEONCALL_ANSWER", BINDING_NAME_MELLOUI_DUNGEONCALL_ANSWER)
end
SLASH_MELLODUNGEONCALL1 = "/mellocall"
SlashCmdList.MELLODUNGEONCALL = function()
	D.Answer()
end

-- (the tests')
R.pool, R.N, R.Step, R.Push = pool, N, Step, Push
