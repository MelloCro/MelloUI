--------------------------------------------------------------------------------
-- MelloUI - Chat Bubble Panel
--
-- MelloUI's OWN chat bubbles in the book's look (MelloUI_Book's Oldschool
-- style), shown in place of the game's (2.1.116; the user, 2026-12-06: "Now you
-- will remake the chat bubbles to fit the theme", "Chat bubles are going to be
-- custom made, disabling the default ones", of four ChatGPT concepts D, then
-- "D with name line"; docs/plans/chat-bubbles.md):
--   a thin gold edge with rivets at the corners, the books' crimson bookmark
--   ribbon hanging from the bottom in place of a tail; paper while the bubbles'
--   Parchment is on (b, dark ink), dark stone while it is off (c, cream text);
--   the speaker's name on its own top line in the class colour (party talk
--   too), a thin gold rule under it, the text centred below.
-- The art is ChatGPT's piece sheet of concept D, cut by Tools/make_book_bubble.py
-- into Media/Bubble/ and its numbers into Media/BubbleBook.lua (every size of
-- the layout measured on the concept); the face is the book tooltip's Alegreya.
--
-- How: the game keeps making its bubbles (its Chat Bubbles settings decide who
-- gets one) and keeps placing them over the speakers' heads. Each bubble the
-- game hands to addons (C_ChatBubbles.GetAllChatBubbles without the forbidden
-- ones) gets a frame of MelloUI's as its child: it shows, hides and follows the
-- head with the game's bubble (no OnUpdate), its ribbon's tip where the game's
-- tail points. The game's own bubble (its NineSlice frame, text and tail) is
-- made invisible (its alpha 0) while MelloUI's shows. Its text is copied onto
-- MelloUI's own string; the speaker comes from the chat line that made the
-- bubble (its sender and GUID), matched by the text. A bubble the game keeps
-- to itself (forbidden: dungeons and raids, as far as known) and a bubble whose
-- text reads secret stay the game's own, untouched.
-- There is no event for a bubble: the bubbles are looked at a frame after each
-- chat event that makes one (say, yell, party, raid, an NPC's), and once more a
-- little later, one pending look at a time; nothing polls. /chdump bubbles.
--
-- Taint: nothing is written onto a game bubble or its parts (no field, no
-- script, no method replaced); what this file keeps lives in side tables keyed
-- by the frame. Calls made on them: the alpha of the bubble's own frame (the
-- template's), and a frame of MelloUI's made its child. Every read is guarded:
-- a secret text, colour, name or GUID dresses nothing.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("ChatBubblePanel")
local C_Timer = Perf.C_Timer
local Shared = Perf.Shared
local Kit = MelloUI.Kit

local M = MelloUI:RegisterModule("ChatBubblePanel", {
	title = "Chat Bubble Kit",
	desc = "Chat bubbles in the book's look: a gold edge with rivets and a crimson ribbon, paper or stone, the speaker's name on top.",
	window = { label = "Chat Bubbles", desc = "Chat bubbles in the book's look: paper with the parchment, stone without, the speaker's name on top.", tab = "HUD",
		new = "2.1.116" },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local BOOK = ns.BubbleBookData   -- (Media/BubbleBook.lua)
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Bubble\\"
local FACE = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Tooltip\\Alegreya-SemiBold-LF.ttf"
-- where the client sets a line in its box (the book tooltip's model, TooltipPanel.lua, measured in the user's game):
-- the face's ascent over its ascent and descent, its capitals' height, the lift the client draws them with
local ASCENT, CAP, GAME_LIFT = 1016 / 1361, 0.66, 0.12
local EVEN_STEPS = 8         -- the narrowest width that keeps the line count: steps of the search
local HEARD = 24             -- the chat lines remembered (a ring: nothing made per line)
local HEARD_FOR = 30         -- s a line can still name a bubble
-- the chat lines that make bubbles
local EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
	"CHAT_MSG_RAID_LEADER", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_PARTY" }

local active = false
local Secret = MelloUI.Safe.IsSecret
local Number = MelloUI.Safe.Finite
local Plain = MelloUI.Safe.Text   -- a plain string or nil (a secret, a nil, anything else)
local QI = MelloUI.QuestInk

-- The side tables (weak keys: the game's bubble frames are pooled and kept, but nothing here holds one alive)
local views = setmetatable({}, { __mode = "k" })     -- [the game's bubble] = its view (MakeView)
local refused = setmetatable({}, { __mode = "k" })   -- [the game's bubble] = true: never dressed (no template child)

-- a yes / no the client may hand over secret: a plain yes only
local function Yes(v)
	return not Secret(v) and v == true
end

-- the look worn: b on the bubbles' parchment, c without
local function LookKey()
	return (Kit.ParchmentOn and Kit:ParchmentOn("bubble")) and "b" or "c"
end

--------------------------------------------------------------------------------
-- The chat lines heard: who said what, matched to a bubble by its text
--------------------------------------------------------------------------------
local heard = {}
for i = 1, HEARD do
	heard[i] = { text = nil, name = nil, guid = nil, at = 0 }
end
local heardAt = 0

local function Short(name)
	if type(Ambiguate) == "function" then
		local ok, s = pcall(Ambiguate, name, "short")
		s = ok and Plain(s)
		if s then
			return s
		end
	end
	return (name:match("^([^%-]+)")) or name
end

local function Hear(text, name, guid)
	text, name = Plain(text), Plain(name)
	if not text or text == "" then
		return
	end
	heardAt = heardAt % HEARD + 1
	local h = heard[heardAt]
	h.text, h.name, h.guid, h.at = text, name and name ~= "" and Short(name) or nil, Plain(guid), GetTime()
end

-- the newest line with this text, if it is recent: its speaker's name and GUID
local function Heard(text)
	local now = GetTime()
	for k = 0, HEARD - 1 do
		local h = heard[(heardAt - 1 - k) % HEARD + 1]
		if h.text == text and now - h.at <= HEARD_FOR then
			return h.name, h.guid
		end
	end
	return nil, nil
end

--------------------------------------------------------------------------------
-- The inks
--------------------------------------------------------------------------------
-- the game's colour of a bubble's text: nil while it reads secret
local function ColourOf(fs)
	local ok, r, g, b = pcall(fs.GetTextColor, fs)
	if not ok or Secret(r) or Secret(g) or Secret(b) or type(r) ~= "number" then
		return nil
	end
	return r, g, b
end

local CREAM = { 244 / 255, 232 / 255, 208 / 255 }   -- the book tooltip's text on stone

local function TextInk(key, r, g, b)
	if not r then
		r, g, b = 1, 1, 1
	end
	if key == "b" then
		return QI.InkOf(r, g, b)
	end
	if r > 0.95 and g > 0.95 and b > 0.95 then
		return CREAM[1], CREAM[2], CREAM[3]
	end
	return r, g, b
end

-- a speaker's colour: a player's class colour (vivid ink on the paper), an NPC's the title ink / light gold
local function NameInk(key, guid)
	local class = nil
	if guid and type(GetPlayerInfoByGUID) == "function" then
		local ok, _, file = pcall(GetPlayerInfoByGUID, guid)
		class = ok and Plain(file) or nil
	end
	local r, g, b
	if class and MelloUI.Colours and MelloUI.Colours.Class then
		r, g, b = MelloUI.Colours.Class(class)
	end
	if key == "b" then
		if r then
			return QI.NameInkOf(r, g, b)
		end
		local c = QI.INK.title
		return c[1], c[2], c[3]
	end
	if r then
		return r, g, b
	end
	local c = QI.INK.plateLit
	return c[1], c[2], c[3]
end

--------------------------------------------------------------------------------
-- One bubble's view: made the first time the bubble is dressed
--------------------------------------------------------------------------------
-- a texture of the view's frame showing a piece of the book (its file, its share of it)
local function Piece(tex, piece, wrapH, wrapV)
	tex:SetTexture(MEDIA .. piece.file, wrapH or "CLAMP", wrapV or "CLAMP")
	tex:SetTexCoord(0, piece.u, 0, piece.v)
end

local function FromAtlas(tex, atlas, name)
	local b = atlas.boxes[name]
	tex:SetTexture(MEDIA .. atlas.file)
	tex:SetTexCoord(b[1] / atlas.W, (b[1] + b[3]) / atlas.W, b[2] / atlas.H, (b[2] + b[4]) / atlas.H)
end

local function NewText(f, justify)
	local fs = f:CreateFontString(nil, "OVERLAY")
	if _G.ChatBubbleFont then
		fs:SetFontObject(_G.ChatBubbleFont)
	end
	fs:SetJustifyH(justify)
	fs:SetJustifyV("TOP")
	fs:SetShadowOffset(0, 0)
	return fs
end

-- the game's bubble's own frame: its child made from ChatBubbleTemplate (the one holding the String)
local function HolderOf(bubble)
	local ok, child = pcall(bubble.GetChildren, bubble)
	if not ok or not child then
		return nil
	end
	local okF, forbidden = pcall(child.IsForbidden, child)
	if not okF or forbidden ~= false then
		return nil
	end
	local str = child.String
	if type(str) ~= "table" or type(str.GetText) ~= "function" then
		return nil
	end
	return child, str, child.Tail
end

local function MakeView(bubble, holder, str, tail)
	local f = CreateFrame("Frame", nil, bubble)
	f:Hide()
	local v = { frame = f, holder = holder, str = str, tail = tail, bubble = bubble }
	v.ribbon = f:CreateTexture(nil, "BACKGROUND", nil, -8)
	v.fill = f:CreateTexture(nil, "BACKGROUND", nil, -7)
	v.edge = {}
	for _, n in ipairs({ "top", "bottom", "left", "right" }) do
		v.edge[n] = f:CreateTexture(nil, "BORDER", nil, 0)
	end
	v.corner = {}
	for _, n in ipairs({ "tl", "tr", "bl", "br" }) do
		v.corner[n] = f:CreateTexture(nil, "BORDER", nil, 1)
	end
	v.ruleL = f:CreateTexture(nil, "ARTWORK")
	v.ruleM = f:CreateTexture(nil, "ARTWORK")
	v.ruleR = f:CreateTexture(nil, "ARTWORK")
	v.name = NewText(f, "LEFT")
	v.name:SetWordWrap(false)
	v.body = NewText(f, "CENTER")
	v.body:SetWordWrap(true)
	if v.body.SetNonSpaceWrap then
		v.body:SetNonSpaceWrap(true)
	end
	views[bubble] = v
	return v
end

-- the strings' face for a look (once per look: a face the client cannot read yet is tried again next time)
local function Faces(v, lay)
	if v.faced then
		return
	end
	local a = MelloUI:SetFace(v.name, FACE, lay.name, "")
	local b = MelloUI:SetFace(v.body, FACE, lay.text, "")
	v.faced = (a and b) and true or nil
	v.body:SetSpacing(lay.pitch - lay.text)
end

local function Width(fs)
	local fn = fs.GetUnboundedStringWidth or fs.GetStringWidth
	local ok, w = pcall(fn, fs)
	return ok and Number(w) or nil
end

local function Lines(fs)
	local ok, n = pcall(fs.GetNumLines, fs)
	return ok and Number(n) or nil
end

-- the text's height as drawn at its width (nil when it cannot be read)
local function Tall(fs)
	local ok, h = pcall(fs.GetStringHeight, fs)
	h = ok and Number(h)
	return h and h > 0 and h or nil
end

-- the text's width: one line if it fits the wrap, else as narrow as its number of lines allows (no word left alone
-- on a line); nil when a measure reads secret
local function TextWidth(fs, wrap)
	fs:SetWidth(0)
	local one = Width(fs)
	if not one then
		return nil
	end
	if one <= wrap then
		return one
	end
	fs:SetWidth(wrap)
	local n = Lines(fs)
	if not n then
		return nil
	end
	local lo, hi = one / n, wrap
	for _ = 1, EVEN_STEPS do
		local mid = (lo + hi) / 2
		fs:SetWidth(mid)
		local m = Lines(fs)
		if m and m <= n then
			hi = mid
		else
			lo = mid
		end
	end
	return hi
end

-- a font string placed by its capitals' top (y units under the frame's top)
local function AtCaps(fs, f, point, x, capTop, size)
	fs:ClearAllPoints()
	fs:SetPoint(point, f, point, x, -(capTop - (ASCENT - CAP - GAME_LIFT) * size))
end

--------------------------------------------------------------------------------
-- Laying a bubble: the sketch's layout (Tools/make_book_bubble.py), in UI units
--------------------------------------------------------------------------------
local function Undress(v)
	if v.on then
		v.on = false
		v.frame:Hide()
		v.holder:SetAlpha(1)
	end
	v.text = nil
end

-- an edge of a region (its own units), nil when it cannot be read
local function Edge(r, method)
	local fn = r and r[method]
	if not fn then
		return nil
	end
	local ok, y = pcall(fn, r)
	return ok and Number(y) or nil
end

-- the frame over the middle of the game's box (the speaker: the game's tail is a hook standing left of it, the
-- user's game, 2026-12-06, "not centered on the X axis"), its ribbon's tip where the game's box meets its tail
-- (the tail's top: the whole bubble, ribbon and all, above the head; at the tail's tip it stood "on its shoulder");
-- in the UI's units however the world's bubbles are scaled
local function Place(v, lay)
	local f = v.frame
	local okU, ui = pcall(UIParent.GetEffectiveScale, UIParent)
	local okB, own = pcall(v.bubble.GetEffectiveScale, v.bubble)
	ui, own = okU and Number(ui), okB and Number(own)
	f:SetScale((ui and own and own > 0) and ui / own or 1)
	f:ClearAllPoints()
	-- (the tail's top over the box's bottom, in the frame's units; none when the tail is unplaced or unreadable)
	local lift = 0
	local tail = v.tail
	local okP, n = false, nil
	if tail and tail.GetNumPoints then
		okP, n = pcall(tail.GetNumPoints, tail)
	end
	if ui and okP and Number(n) and n > 0 then
		local top, bottom = Edge(tail, "GetTop"), Edge(v.holder, "GetBottom")
		local okH, scale = pcall(v.holder.GetEffectiveScale, v.holder)
		scale = okH and Number(scale)
		if top and bottom and scale then
			lift = math.min(math.max((top - bottom) * scale / ui, -16), 32)
		end
	end
	f:SetPoint("BOTTOM", v.holder, "BOTTOM", 0, lay.ribbonShow + lift)
end

local function Lay(v, text, r, g, b, name, guid)
	local key = LookKey()
	local look, lay = BOOK[key], BOOK.layout
	Faces(v, lay)
	local body = v.body
	body:SetText(text)
	local tw = TextWidth(body, lay.wrap)
	local nw = 0
	if name then
		v.name:SetText(name)
		nw = Width(v.name)
		if not nw then
			name = nil
		end
	end
	if not tw then
		Undress(v)
		return
	end
	body:SetWidth(tw + 1)
	local n = Lines(body) or 1
	local W = math.max(lay.minWidth, tw + 2 * lay.padSide, name and nw + 2 * lay.nameLeft or 0)
	local first, ruleY
	if name then
		ruleY = lay.padTopName + CAP * lay.name + lay.nameRule
		first = ruleY + lay.ruleText
	else
		first = lay.padTop
	end
	local content = first + CAP * lay.text + (n - 1) * lay.pitch + lay.padBottom
	-- the box holds the text as drawn: its first capitals at `first`, its foot as far over the box's bottom as the
	-- layout's one line has it (a long run of letters without a space drew past the box in the user's game,
	-- 2026-12-06: the line count times the pitch fell short of the drawn height)
	local drawn = Tall(body)
	v.drawn = drawn
	if drawn then
		content = math.max(content, first + drawn - (1 - CAP) * lay.text + lay.padBottom)
	end
	local P = look.P
	local H = math.max(content, 2 * look.cs * P)
	if not name and H > content then
		first = first + (H - content) / 2
	end
	local f = v.frame
	f:SetSize(W, H)
	-- the art (once per look; the repeating pieces' coordinates per size)
	if v.key ~= key then
		v.key = key
		Piece(v.fill, look.fill, "REPEAT", "REPEAT")
		Piece(v.edge.top, look.top, "REPEAT", "CLAMP")
		Piece(v.edge.bottom, look.bottom, "REPEAT", "CLAMP")
		Piece(v.edge.left, look.left, "CLAMP", "REPEAT")
		Piece(v.edge.right, look.right, "CLAMP", "REPEAT")
		for c, tex in pairs(v.corner) do
			FromAtlas(tex, look.corners, c)
		end
		FromAtlas(v.ruleL, BOOK.rule.ends, "left")
		FromAtlas(v.ruleR, BOOK.rule.ends, "right")
		Piece(v.ruleM, BOOK.rule.mid, "REPEAT", "CLAMP")
		local rib = BOOK.ribbon
		Piece(v.ribbon, rib)
		v.ribbon:SetSize(rib.w * rib.P, rib.h * rib.P)
		v.ribbon:ClearAllPoints()
		v.ribbon:SetPoint("BOTTOM", f, "BOTTOM", 0, -lay.ribbonShow)
	end
	local cs, inset = look.cs * P, look.inset * P
	-- the fill: one tile a repeat, from the box's top-left
	local fill = look.fill
	v.fill:ClearAllPoints()
	v.fill:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
	v.fill:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
	v.fill:SetTexCoord(0, (W - 2 * inset) / (fill.w * fill.P), 0, (H - 2 * inset) / (fill.h * fill.P))
	-- the edges between the corners, each its repeat along its length
	local e = v.edge
	local across, down = W - 2 * cs, H - 2 * cs
	e.top:ClearAllPoints()
	e.top:SetPoint("TOPLEFT", f, "TOPLEFT", cs, 0)
	e.top:SetSize(across, cs)
	e.top:SetTexCoord(0, across / (look.top.w * P), 0, look.top.v)
	e.bottom:ClearAllPoints()
	e.bottom:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", cs, 0)
	e.bottom:SetSize(across, cs)
	e.bottom:SetTexCoord(0, across / (look.bottom.w * P), 0, look.bottom.v)
	e.left:ClearAllPoints()
	e.left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -cs)
	e.left:SetSize(cs, down)
	e.left:SetTexCoord(0, look.left.u, 0, down / (look.left.h * P))
	e.right:ClearAllPoints()
	e.right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -cs)
	e.right:SetSize(cs, down)
	e.right:SetTexCoord(0, look.right.u, 0, down / (look.right.h * P))
	for c, tex in pairs(v.corner) do
		tex:ClearAllPoints()
		tex:SetPoint(c == "tl" and "TOPLEFT" or c == "tr" and "TOPRIGHT" or c == "bl" and "BOTTOMLEFT" or "BOTTOMRIGHT")
		tex:SetSize(cs, cs)
	end
	-- the name and the rule under it
	local rule = BOOK.rule
	if name then
		v.name:SetTextColor(NameInk(key, guid))
		AtCaps(v.name, f, "TOPLEFT", lay.nameLeft, lay.padTopName, lay.name)
		v.name:Show()
		local ends, rp = rule.ends.boxes.left, rule.P
		local ew, eh = ends[3] * rp, ends[4] * rp
		local x0, x1 = lay.ruleSide, W - lay.ruleSide
		v.ruleL:ClearAllPoints()
		v.ruleL:SetPoint("LEFT", f, "TOPLEFT", x0, -ruleY)
		v.ruleL:SetSize(ew, eh)
		v.ruleR:ClearAllPoints()
		v.ruleR:SetPoint("RIGHT", f, "TOPLEFT", x1, -ruleY)
		v.ruleR:SetSize(ew, eh)
		local mid = x1 - x0 - 2 * ew
		v.ruleM:ClearAllPoints()
		v.ruleM:SetPoint("LEFT", f, "TOPLEFT", x0 + ew, -ruleY)
		v.ruleM:SetSize(mid, rule.mid.h * rp)
		v.ruleM:SetTexCoord(0, mid / (rule.mid.w * rp), 0, rule.mid.v)
		v.ruleL:Show()
		v.ruleM:Show()
		v.ruleR:Show()
	else
		v.name:Hide()
		v.ruleL:Hide()
		v.ruleM:Hide()
		v.ruleR:Hide()
	end
	-- the text, centred under them
	body:SetTextColor(TextInk(key, r, g, b))
	AtCaps(body, f, "TOP", 0, first, lay.text)
	Place(v, lay)
	v.text, v.who = text, name
	if not v.on then
		v.on = true
		v.holder:SetAlpha(0)
		f:Show()
	end
end

-- one of the game's bubbles: dressed, kept as it is, or left to the game
local function Dress(bubble)
	if refused[bubble] then
		return
	end
	local v = views[bubble]
	if not v then
		local holder, str, tail = HolderOf(bubble)
		if not holder then
			refused[bubble] = true
			return
		end
		v = MakeView(bubble, holder, str, tail)
	end
	local ok, text = pcall(v.str.GetText, v.str)
	text = ok and Plain(text)
	if not text or text == "" then
		-- a secret (or nothing to show): the game's own bubble
		Undress(v)
		return
	end
	local key = LookKey()
	if v.on and v.text == text and v.key == key then
		-- (laid again when the text now draws another height: a face read before its letters were ready)
		local drawn = v.drawn and Tall(v.body)
		if not drawn or math.abs(drawn - v.drawn) < 0.5 then
			return
		end
	end
	local name, guid = Heard(text)
	local r, g, b = ColourOf(v.str)
	Lay(v, text, r, g, b, name, guid)
end

local function Scan()
	local okL, list = false, nil
	if C_ChatBubbles and C_ChatBubbles.GetAllChatBubbles then
		okL, list = pcall(C_ChatBubbles.GetAllChatBubbles, false)
	end
	if not okL or type(list) ~= "table" then
		return
	end
	for _, bubble in pairs(list) do
		local ok, err = pcall(Dress, bubble)
		if not ok then
			MelloUI:Notice("Chat bubbles: %s", tostring(err))
		end
	end
end

-- a look a frame after a chat line and a little later (a bubble may come a frame after its line), one pending each
local soon, later = false, false
local function SoonScan()
	soon = false
	if active then
		Scan()
	end
end
local function LaterScan()
	later = false
	if active then
		Scan()
	end
end

local function Look()
	if not soon then
		soon = true
		C_Timer.After(0, SoonScan)
	end
	if not later then
		later = true
		C_Timer.After(0.2, LaterScan)
	end
end

local watcher = CreateFrame("Frame")
Perf.SetScript(watcher, "OnEvent", function(_, _, text, sender, _, _, _, _, _, _, _, _, _, guid)
	if active then
		Hear(text, sender, guid)
		Look()
	end
end)

--------------------------------------------------------------------------------
-- On and off
--------------------------------------------------------------------------------
local built = false
local function Build()
	if built then
		return
	end
	built = true
	-- the look follows the bubbles' parchment: b on it, c off it
	MelloUI:On("parchment", Shared("'parchment' on the bus (bubbles)", function(area)
		if area == "bubble" and active then
			for _, v in pairs(views) do
				if v.on then
					v.text = nil
				end
			end
			Scan()
		end
	end), M)
end

local function Activate()
	if active then
		return
	end
	active = true
	Build()
	for _, event in ipairs(EVENTS) do
		pcall(watcher.RegisterEvent, watcher, event)
	end
	Scan()
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	watcher:UnregisterAllEvents()
	for _, v in pairs(views) do
		Undress(v)
	end
end

function M:OnEnable(db)
	self.db = db
	Activate()
end

function M:OnDisable()
	Deactivate()
end

--------------------------------------------------------------------------------
-- /chdump bubbles (the painted chat's dump, ChatPanel.lua): every bubble the
-- game has now (the locked ones too), dressed or not, with where its parts
-- stand. Opens the copy window.
--------------------------------------------------------------------------------
local function Rect(r)
	if not r then
		return "-"
	end
	local ok, x, y, w, h = pcall(r.GetRect, r)
	if not ok or Secret(x) or not Number(x) then
		return "?"
	end
	return string.format("%.0f,%.0f %.0fx%.0f", x, y, w, h)
end

function M.Dump()
	local okA, all = false, nil
	if C_ChatBubbles and C_ChatBubbles.GetAllChatBubbles then
		okA, all = pcall(C_ChatBubbles.GetAllChatBubbles, true)
	end
	local okO, open = false, nil
	if C_ChatBubbles and C_ChatBubbles.GetAllChatBubbles then
		okO, open = pcall(C_ChatBubbles.GetAllChatBubbles, false)
	end
	local nAll, nOpen = 0, 0
	local isOpen = {}
	for _, b in pairs(okO and type(open) == "table" and open or {}) do
		nOpen = nOpen + 1
		isOpen[b] = true
	end
	for _ in pairs(okA and type(all) == "table" and all or {}) do
		nAll = nAll + 1
	end
	local inside, kind = false, "?"
	if type(IsInInstance) == "function" then
		local ok, i, k = pcall(IsInInstance)
		inside, kind = ok and Yes(i), ok and Plain(k) or "?"
	end
	MelloUI:Print("Chat Bubble Kit %s, look %s; bubbles %d, %d open to addons (in an instance: %s, %s)",
		active and "on" or "off", LookKey(), nAll, nOpen, inside and "yes" or "no", tostring(kind))
	for _, b in pairs(okA and type(all) == "table" and all or {}) do
		local v = views[b]
		if not isOpen[b] then
			MelloUI:Print("  a locked bubble (the game's own look)")
		elseif v then
			MelloUI:Print("  %s \"%s\" by %s: bubble %s, frame %s, text %s, tail %s; ours %s", v.on and "dressed" or "the game's",
				tostring(v.text), tostring(v.who), Rect(b), Rect(v.holder), Rect(v.str), Rect(v.tail), Rect(v.frame))
		else
			MelloUI:Print("  not dressed yet: bubble %s", Rect(b))
		end
	end
	local n = 0
	for i = 1, HEARD do
		if heard[i].text then
			n = n + 1
		end
	end
	MelloUI:Print("Lines heard: %d (the last %d kept)", n, HEARD)
end
