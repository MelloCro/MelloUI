--------------------------------------------------------------------------------
-- MelloUI Book (2.1.116; docs/plans/universal-book.md, the art docs/plans/book-art-oldschool.md)
--
-- The user, 2026-12-04: one window of MelloUI's own in place of the game's, bookmarks on top for its pages, ribbons
-- down the side for each page's sub pages; "the Games own windows are turned off and pressing the Corresponding
-- hotkey, opens our tab instead"; "its just important that the gear, stats, and functionality stays and functions
-- like the default one does". On by default (the module's switch on the Windows page, the Character pick).
--
-- Stage 1 (this file and BookCharacter.lua): the Character page, Oldschool's book (the one painted background the user
-- saved, 2026-12-04). The keys bound to the game's Character Info (TOGGLECHARACTER0) and the Character micro button
-- open the book while the Oldschool look dresses MelloUI's own windows (Kit area "copy"); the Modern and Default looks
-- keep the game's window until their skins are picked. The pages not built yet: their bookmarks and ribbons open the
-- game's window for them (its micro button, clicked by a secure button), out of a fight.
--
-- The book itself is a plain window (Kit:OwnWindow, painting + bare: the picture is the whole window): it opens,
-- closes and moves in a fight. What only secure code may do (use a worn item, click the game's micro buttons) lies
-- over it in secure buttons of their own, parented to UIParent and laid over their places out of a fight only
-- (Book.Secure): they leave as a fight starts and come back after it, so nothing protected ever hangs on the book.
--
--   MelloUI.Book.Toggle() / Show() / Hide()     (the binding MELLOUI_BOOK_CHARACTER, the micro button's cover)
--   Book.U(px), Book.Rect(region, x0, y0, x1, y1)  the painting's pixels (1469 x 1002) in the book's units
--   Book.Text(parent, font, role)  role "ink" (dark ink, parchment), "plate" (a dark plate), "title" (the banner)
--   Book.Ink(fs, role), Book.Tip(frame, text)
--   Book.Secure(target, setup)   a secure button over `target` while the book shows out of a fight
--   Book.Piece / Book.Over / Book.Button   the painted controls' states (ChatGPT's states picture)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Book)")
local W = MelloUI.Widgets
local Kit = MelloUI.Kit

local Book = rawget(MelloUI, "Book") or {}
MelloUI.Book = Book
Book.Pages = Book.Pages or {}

local function Tr(s)
	return W.Tr(s)
end

--------------------------------------------------------------------------------
-- the painting and its measure
--------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\"
local PIC_W, PIC_H, CANVAS_W, CANVAS_H = 1469, 1002, 2048, 1024
local BODY_PX = 1364            -- the book without its ribbons, in the picture
local K = 800 / BODY_PX         -- the book's body 800 units wide (the game's own Character window is 631)
Book.K = K
local GRAB_PX = 212             -- the drag band: the top down to the banner's foot

local SPEC = { file = MEDIA .. "Oldschool\\character.tga", coords = { 0, PIC_W / CANVAS_W, 0, PIC_H / CANVAS_H },
	grab = GRAB_PX * K }
local PAINTING = { oldschool = SPEC, modern = SPEC, default = SPEC }

function Book.U(px)
	return px * K
end

function Book.Rect(region, x0, y0, x1, y1, rel)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", rel or Book.frame, "TOPLEFT", x0 * K, -y0 * K)
	region:SetSize((x1 - x0) * K, (y1 - y0) * K)
end

function Book.Ink(fs, role)
	local QI = MelloUI.QuestInk
	if QI and QI.Ink then
		QI.Ink(fs, role or "text")
	end
end

-- a text of the book's: the font object MelloUI's font pick sets (W.Text), its colour by where it lies
function Book.Text(parent, font, role)
	local fs
	if role == "ink" then
		fs = W.Text(parent, font)
		Book.Ink(fs, "text")
	elseif role == "title" then
		fs = W.Text(parent, font, nil, "selectedTrim")
		Kit:TitleFont(fs, true)
	else
		fs = W.Text(parent, font, nil, "text")
	end
	return fs
end

-- a name on a painted plate or strip that is wider than it (Primary Attributes, another language's longer word):
-- written smaller to fit, down to 70 %; still too wide, its short form when it has one (the game's "Account
-- Collections" on a bookmark: "Collections"; its tooltip keeps the full name), else cut as before. Fitted again when
-- the fonts change.
local fitted, fitting = {}, false
local function Width(fs)
	local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
	return type(w) == "number" and w or 0
end

-- smaller until it fits, never under 70 %; measured again at each step (the game rounds the scaled font's size up,
-- so one step worked out from the width can still be a little too wide); true when it fits
local function Shrink(fs, width)
	fs:SetTextScale(1)
	local scale, w = 1, Width(fs)
	while w > width and scale > 0.7 do
		scale = math.max(0.7, math.min(scale - 0.05, scale * width / w))
		fs:SetTextScale(scale)
		w = Width(fs)
	end
	return w <= width
end

local function Refit(fs)
	local fit = fitted[fs]
	if not (fit and fs.SetTextScale and fit.width > 0) then
		return
	end
	if fit.short then
		fs:SetText(fit.text)
	end
	if not Shrink(fs, fit.width) and fit.short then
		fs:SetText(fit.short)
		Shrink(fs, fit.width)
	end
end

-- fs's text as it is now fitted into `width`; `short`: the shorter name for when even 70 % is too wide
function Book.Fit(fs, width, short)
	if not fitting then
		fitting = true
		MelloUI:On("fonts", function()
			for f in pairs(fitted) do
				Refit(f)
			end
		end, "MelloUI_Book (names fitted to their plates)")
	end
	local fit = fitted[fs] or {}
	fit.width, fit.text, fit.short = width, fs:GetText(), short
	fitted[fs] = fit
	Refit(fs)
end

-- a tooltip line in one of the game's own text colours ("NORMAL_FONT_COLOR": its gold, else its white)
function Book.TipLine(line, colour)
	local c = _G[colour or "HIGHLIGHT_FONT_COLOR"]
	if c and c.GetRGB then
		local r, g, b = c:GetRGB()
		GameTooltip:AddLine(line, r, g, b, true)
	else
		GameTooltip:AddLine(line, nil, nil, nil, true)
	end
end

local function Tip_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.tipTitle or "")
	if self.tipLine then
		Book.TipLine(self.tipLine)
	end
	GameTooltip:Show()
end

function Book.Tip(frame, title, line)
	frame.tipTitle, frame.tipLine = title, line
	Perf.SetScript(frame, "OnEnter", Tip_OnEnter)
	Perf.SetScript(frame, "OnLeave", GameTooltip_Hide)
end

--------------------------------------------------------------------------------
-- the painted controls' states (the user, 2026-12-04: "you again improvised and created the buttons yourself instead
-- of having chatgpt make them for you to fit the theme, stop doing that"): every button, field and scroll groove is
-- painted on the page's picture; their states are ChatGPT's states picture (book_states.png, its note beside it),
-- each piece scaled to the painted control it lies on, in states.tga (512 x 128): a tab plate lit (picked, and fainter
-- under the pointer), the plate pressed, the brass scroll knob, the soft gold band of a list's picked line.
--   Book.Piece(parent, name[, layer, sub]) -> texture   a piece (lit, pressed, knob, band)
--   Book.Over(texture, rect)          a plate's piece over the painted plate at rect (picture px), glow and all
--   Book.Button(parent, rect, label, onClick[, title, line]) -> b   a painted plate made a button: its label live
--                                     text, lit under the pointer, pressed while held, faded when disabled;
--                                     b:SetPicked(on) keeps it lit (a tab's page shown)
--------------------------------------------------------------------------------

local STATES = MEDIA .. "Oldschool\\states.tga"
local STATES_W, STATES_H = 512, 128
local PIECE = { lit = { 0, 0, 165, 55 }, pressed = { 169, 0, 324, 42 }, knob = { 328, 0, 340, 44 },
	band = { 0, 64, 480, 104 } }
local PLATE_W, PLATE_H = 155, 42   -- the painted plate the lit and pressed pieces were scaled to
local HOVER_A, OFF_A = 0.6, 0.4

function Book.Piece(parent, name, layer, sub)
	local p = PIECE[name]
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetTexture(STATES)
	t:SetTexCoord(p[1] / STATES_W, p[3] / STATES_W, p[2] / STATES_H, p[4] / STATES_H)
	t.melloPiece = name
	return t
end

function Book.Over(t, rect)
	local p = PIECE[t.melloPiece]
	local w = (p[3] - p[1]) * (rect[3] - rect[1]) / PLATE_W
	local h = (p[4] - p[2]) * (rect[4] - rect[2]) / PLATE_H
	local cx, cy = (rect[1] + rect[3]) / 2, (rect[2] + rect[4]) / 2
	Book.Rect(t, cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2)
end

local function ButtonLook(b)
	local on = b:IsEnabled() and true or false
	b.text:SetAlpha(on and 1 or OFF_A)
	b.down:SetShown(on and b.held or false)
	b.lit:SetShown(not (on and b.held) and (b.picked or (on and b.over)) or false)
	b.lit:SetAlpha(b.picked and 1 or HOVER_A)
end

local function Button_OnEnter(self)
	self.over = true
	ButtonLook(self)
	if self.tipTitle then
		Tip_OnEnter(self)
	end
end

local function Button_OnLeave(self)
	self.over, self.held = nil, nil
	ButtonLook(self)
	GameTooltip_Hide()
end

local function Button_OnMouseDown(self)
	if self:IsEnabled() then
		self.held = true
		ButtonLook(self)
	end
end

local function Button_OnMouseUp(self)
	self.held = nil
	ButtonLook(self)
end

local function Button_OnClick(self)
	MelloUI:PlayUISound("click")
	self.onClick(self)
end

local function Button_SetPicked(self, on)
	self.picked = on and true or nil
	ButtonLook(self)
end

function Book.Button(parent, rect, label, onClick, title, line)
	local b = CreateFrame("Button", nil, parent)
	Book.Rect(b, rect[1], rect[2], rect[3], rect[4])
	b.lit = Book.Piece(b, "lit", "ARTWORK", 1)
	Book.Over(b.lit, rect)
	b.down = Book.Piece(b, "pressed", "ARTWORK", 2)
	Book.Over(b.down, rect)
	b.text = Book.Text(b, "GameFontNormal", "plate")
	b.text:SetPoint("CENTER")
	b.text:SetWordWrap(false)
	b.text:SetText(Tr(label))
	Book.Fit(b.text, Book.U(rect[3] - rect[1] - 24))
	b.onClick, b.tipTitle, b.tipLine = onClick, title, line
	b.SetPicked = Button_SetPicked
	Perf.SetScript(b, "OnEnter", Button_OnEnter)
	Perf.SetScript(b, "OnLeave", Button_OnLeave)
	Perf.SetScript(b, "OnMouseDown", Button_OnMouseDown)
	Perf.SetScript(b, "OnMouseUp", Button_OnMouseUp)
	Perf.SetScript(b, "OnClick", Button_OnClick)
	Perf.SetScript(b, "OnEnable", ButtonLook)
	Perf.SetScript(b, "OnDisable", ButtonLook)
	ButtonLook(b)
	return b
end

--------------------------------------------------------------------------------
-- the secure buttons over the book (out of a fight only)
--------------------------------------------------------------------------------

local secure = {}
Book.secureButtons = secure

function Book.Secure(target, setup)
	local o = { target = target, setup = setup }
	secure[#secure + 1] = o
	return o
end

local function SecureShown()
	return Book.frame and Book.frame:IsShown() and not InCombatLockdown()
end

-- laid over their places (made the first time, out of a fight) the one way MelloUI lays a secure button over one of
-- its own (MelloUI.Reminders.OverlayPlace: by measure on UIParent, never anchored to the book); a secure driver hides
-- them the moment a fight starts (never left over the screen if the book closes in it); taken off when the book
-- closes, laid again after it moved or the fight ended
function Book.LaySecure()
	local on = SecureShown()
	local place = MelloUI.Reminders and MelloUI.Reminders.OverlayPlace
	for _, o in ipairs(secure) do
		local b = o.button
		if on and place and o.target:IsVisible() then
			if not b then
				b = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
				b:RegisterForClicks("AnyUp")
				b:SetAttribute("useOnKeyDown", false)
				o.setup(b, o.target)
				o.button = b
			end
			b:SetFrameStrata(Book.frame:GetFrameStrata())
			b:SetFrameLevel(o.target:GetFrameLevel() + 3)
			if place(b, o.target) then
				RegisterStateDriver(b, "visibility", "[combat] hide; show")
			else
				UnregisterStateDriver(b, "visibility")
				b:Hide()
			end
		elseif b and not InCombatLockdown() then
			UnregisterStateDriver(b, "visibility")
			b:Hide()
		end
	end
end

--------------------------------------------------------------------------------
-- the bookmarks along the top and the ribbons down the side (the painting's order: the concept's, see the plan)
--------------------------------------------------------------------------------

-- key, picture px x0, x1 (top 10, bottom 128; the picked one 2 .. 133; the name strip's middle at 95), the game's name
-- (its global, then its English), the game's micro button for the door, a short name for a strip too narrow for it
local TABS = {
	{ "character", 80, 218, "CHARACTER_BUTTON", "Character" },
	{ "spellbook", 230, 365, "SPELLBOOK", "Spellbook", "SpellbookMicroButton" },
	{ "talents", 375, 505, "TALENTS", "Talents", "TalentMicroButton" },
	{ "professions", 515, 648, "PROFESSIONS_BUTTON", "Professions", "ProfessionMicroButton" },
	{ "questlog", 657, 792, "QUESTLOG_BUTTON", "Quest Log", "QuestLogMicroButton" },
	{ "legacy", 800, 930, nil, "Legacy", "LegacyMicroButton" },
	{ "guild", 940, 1070, "GUILD", "Guild", "GuildMicroButton" },
	{ "groupfinder", 1078, 1210, nil, "Group Finder", "LFDMicroButton" },
	{ "collections", 1218, 1350, "COLLECTIONS", "Collections", "CollectionsMicroButton", "Collections" },
}
-- key, picture px top, bottom, the name strip's middle (x 1335 .. 1462), the game's name (global, English), a short name
local RIBBONS = {
	{ "character", 228, 338, 308, "CHARACTER", "Character" },
	{ "reputation", 340, 430, 414, "REPUTATION", "Reputation" },
	{ "skills", 442, 530, 517, "SKILLS", "Skills" },
	{ "pvp", 545, 632, 619, "PVP", "PvP", "PvP" },
	{ "currency", 650, 737, 722, "CURRENCY", "Currency" },
	{ "statistics", 752, 840, 824, "STATISTICS", "Statistics" },
}

local function Name(global, fallback)
	local v = global and rawget(_G, global)
	return type(v) == "string" and v ~= "" and v or Tr(fallback)
end

local NOT_YET = "Opens the game's window for this page: the book's own comes later. Not in a fight."

-- a page the book has not got yet: the game's window by its micro button (a secure click), the book closed
local function GameDoor(b, buttonName)
	b:SetAttribute("type", "click")
	b:SetAttribute("clickbutton", rawget(_G, buttonName))
	b:SetScript("PostClick", function()
		Book.Hide()
	end)
end

local function Strip(parent, text, x, y, width, picked, short)
	local fs = W.Text(parent, "GameFontNormalSmall", nil, picked and "selectedTrim" or "text")
	fs:SetPoint("CENTER", Book.frame, "TOPLEFT", x * K, -y * K)
	fs:SetWidth(width * K)
	fs:SetWordWrap(false)
	fs:SetJustifyH("CENTER")
	fs:SetText(text)
	Book.Fit(fs, width * K, short and Tr(short))
	return fs
end

local function Marker(parent, x0, y0, x1, y1, title, line)
	local b = CreateFrame("Button", nil, parent)
	Book.Rect(b, x0, y0, x1, y1)
	b:SetFrameLevel(parent:GetFrameLevel() + 20)
	Book.Tip(b, title, line)
	return b
end

local function BuildMarkers(f)
	for i, t in ipairs(TABS) do
		local name = Name(t[4], t[5])
		local picked = i == 1
		local b = Marker(f, t[2], picked and 2 or 10, t[3], picked and 133 or 128, name, not picked and Tr(NOT_YET) or nil)
		Strip(b, name, (t[2] + t[3]) / 2, 95, t[3] - t[2] - 26, picked, t[7])
		if t[6] and rawget(_G, t[6]) then
			local door = t[6]
			Book.Secure(b, function(s)
				GameDoor(s, door)
				Book.Tip(s, name, Tr(NOT_YET))
			end)
		end
	end
	for i, r in ipairs(RIBBONS) do
		local name = Name(r[5], r[6])
		local picked = i == 1
		local b = Marker(f, 1335, r[2], 1462, r[3], name, not picked and Tr(NOT_YET) or nil)
		Strip(b, name, 1398, r[4], 112, picked, r[7])
		if not picked and rawget(_G, "CharacterMicroButton") then
			Book.Secure(b, function(s)
				GameDoor(s, "CharacterMicroButton")
				Book.Tip(s, name, Tr(NOT_YET))
			end)
		end
	end
	-- the painted close button
	local close = CreateFrame("Button", nil, f)
	Book.Rect(close, 1286, 132, 1340, 186)
	close:SetFrameLevel(f:GetFrameLevel() + 20)
	close:SetScript("OnClick", function()
		Book.Hide()
	end)
	Book.Tip(close, Name("CLOSE", "Close"))
	local hl = close:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
	hl:SetBlendMode("ADD")
end

--------------------------------------------------------------------------------
-- the window: made on its first open
--------------------------------------------------------------------------------

local events
local pending = {}

local function Flush()
	local page = Book.page
	if not (page and Book.frame and Book.frame:IsShown()) then
		wipe(pending)
		return
	end
	if next(pending) then
		page.Refresh(pending)
		wipe(pending)
	end
end

local function OnEvent(_, event, ...)
	if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
		-- (REGEN_DISABLED comes just before the fight's lock: the secure buttons can still leave)
		-- (in a fight their state driver hides them; after it they are laid again where the book is now)
		if event == "PLAYER_REGEN_ENABLED" then
			Book.LaySecure()
		end
	end
	local page = Book.page
	if not page then
		return
	end
	local a, b, c = page.Wants(event, ...)
	if a then
		pending[a] = true
		if b then pending[b] = true end
		if c then pending[c] = true end
		MelloUI.Schedule:NextFrame("MelloUI_Book", Flush)
	end
end

local function Book_OnShow()
	local page = Book.page
	for _, e in ipairs(page.EVENTS) do
		pcall(events.RegisterEvent, events, e)
	end
	events:RegisterEvent("PLAYER_REGEN_DISABLED")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	page.OnShow()
	Book.LaySecure()
end

local function Book_OnHide()
	events:UnregisterAllEvents()
	wipe(pending)
	Book.LaySecure()
	local page = Book.page
	if page and page.OnHide then
		page.OnHide()
	end
end

function Book.Build()
	if Book.frame then
		return Book.frame
	end
	local f = CreateFrame("Frame", "MelloUIBookFrame", UIParent)
	f:SetSize(PIC_W * K, PIC_H * K)
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:Hide()
	Book.frame = f
	Book.shell = Kit:OwnWindow(f, { area = "copy", painting = PAINTING, bare = true, escape = true, fit = true,
		sounds = true, mover = { key = "MelloUIBook", label = Name("CHARACTER_BUTTON", "Character"), plainDrag = "always",
		default = function(frame)
			MelloUI:PlayPoint(frame, "CENTER")
		end } })
	BuildMarkers(f)
	events = CreateFrame("Frame")
	Perf.SetScript(events, "OnEvent", OnEvent)
	Book.page = Book.Pages.character
	Book.page.Build(f)
	Perf.HookScript(f, "OnShow", Book_OnShow)
	Perf.HookScript(f, "OnHide", Book_OnHide)
	-- (moved or scaled: the secure buttons laid again where it is now; they draw nothing, and while it is dragged the
	-- mouse is held, so they need no hiding meanwhile)
	Perf.HookScript(f, "OnSizeChanged", Book.LaySecure)
	hooksecurefunc(f, "StopMovingOrSizing", Book.LaySecure)
	MelloUI:On("scale", Book.LaySecure, "MelloUI_Book")
	return f
end

--------------------------------------------------------------------------------
-- when the book stands in for the game's window: the module on, the Oldschool look on MelloUI's own windows, the
-- game's Character window allowed (its game rule)
--------------------------------------------------------------------------------

local M
local keys = MelloUI.Keys.New({ { "TOGGLECHARACTER0", "MELLOUI_BOOK_CHARACTER" } })
Book.keys = keys
local cover

function Book.Active()
	if not Book.on then
		return false
	end
	if not Kit:IsOn("copy") then
		return false
	end
	local rules = rawget(_G, "C_GameRules")
	local rule = rules and rules.IsGameRuleActive and Enum and Enum.GameRule and Enum.GameRule.CharacterPanelDisabled
	if rule then
		local ok, off = pcall(rules.IsGameRuleActive, rule)
		if ok and off == true then
			return false
		end
	end
	return true
end

function Book.Show()
	if not Book.Active() then
		return
	end
	Book.Build():Show()
end

function Book.Hide()
	if Book.frame then
		Book.frame:Hide()
	end
end

function Book.Toggle()
	if Book.frame and Book.frame:IsShown() then
		Book.Hide()
	else
		Book.Show()
	end
end

local function CoverTip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local text = Name("CHARACTER_BUTTON", "Character Info")
	local fn = rawget(_G, "MicroButtonTooltipText")
	if type(fn) == "function" then
		local ok, s = pcall(fn, text, "TOGGLECHARACTER0")
		if ok and type(s) == "string" then
			text = s
		end
	end
	GameTooltip:SetText(text)
	GameTooltip:Show()
end

-- the keys and the micro button's cover follow whether the book stands in now
function Book.Follow()
	local on = Book.Active()
	keys:Take(on)
	local button = rawget(_G, "CharacterMicroButton")
	if on and button and not cover then
		cover = MelloUI.Keys.Cover(button, { onClick = Book.Toggle, onEnter = CoverTip })
	end
	if cover then
		cover:SetShown(on)
	end
	if not on then
		Book.Hide()
	end
end

M = MelloUI:RegisterModule("Book", {
	title = "Book",
	new = "2.1.116",
	desc = "MelloUI's own Character window in place of the game's: the Character key and button open it. A book with your gear, your hero and every stat on one spread, durability on each piece and your item level. With the Oldschool look for now; the Modern and Default looks keep the game's window until theirs is ready.",
	flavour = "Your gear and stats in one book.",
	enabledByDefault = true,   -- (the user, 2026-12-04: on by default, a switch gives the game's window back)
	defaults = {},
	options = {},
})
Book.M = M

function M:OnEnable(db)
	self.db = db
	Book.on = true
	if not Book.listening then
		Book.listening = true
		MelloUI:On("look:copy", Book.Follow, "MelloUI_Book")
	end
	Book.Follow()
end

function M:OnDisable()
	Book.on = false
	Book.Follow()
end

function M:OnSettingChanged(_, _, db)
	self.db = db
end

BINDING_NAME_MELLOUI_BOOK_CHARACTER = "Open or close MelloUI's Character book"
if MelloUI.Lang and MelloUI.Lang.BindingLabel then
	MelloUI.Lang:BindingLabel("BINDING_NAME_MELLOUI_BOOK_CHARACTER", BINDING_NAME_MELLOUI_BOOK_CHARACTER)
end
