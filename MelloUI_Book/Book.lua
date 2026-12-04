--------------------------------------------------------------------------------
-- MelloUI Book (2.1.116; docs/plans/universal-book.md, the art docs/plans/book-art-oldschool.md)
--
-- The user, 2026-12-04: one window of MelloUI's own in place of the game's, bookmarks on top for its pages, ribbons
-- down the side for each page's sub pages; "the Games own windows are turned off and pressing the Corresponding
-- hotkey, opens our tab instead"; "its just important that the gear, stats, and functionality stays and functions
-- like the default one does". On by default (the module's switch on the Windows page, the Character pick).
--
-- Stage 1 (this file, BookCharacter.lua, BookReputation.lua): the Character and Reputation pages, Oldschool's book
-- (the one painted background the user saved, 2026-12-04). The keys bound to the game's Character Info
-- (TOGGLECHARACTER0), its Reputation (TOGGLECHARACTER2) and the Character micro button open the book while the
-- Oldschool look dresses MelloUI's own windows (Kit area "copy"); the Modern and Default looks keep the game's window
-- until their skins are picked. The pages not built yet: their bookmarks and ribbons open the
-- game's window for them (its micro button, clicked by a secure button), out of a fight.
--
-- The book itself is a plain window (Kit:OwnWindow, painting + bare: the picture is the whole window). What only
-- secure code may do (use a worn item, click the game's micro buttons) lies over it in secure buttons of their own,
-- laid over their places out of a fight (Book.Secure, BookFight.lua): nothing protected ever hangs on the book. The
-- slots' covers stay up in a fight (a trinket is used from the book in one), so in a fight the book opens and closes
-- by one secure toggle (MelloUIBookToggle: its keys, its close, Escape, the micro button) and is not dragged.
--
-- Its pages (2.1.116: Character, Reputation, Skills, PvP, Currency, Statistics): each one painting of the same frame
-- (only its two pages and its lit ribbon differ, the frame, the close and the tabs pixel for pixel the same: the user,
-- 2026-12-04, "i dont want windows resizing all the time when im switching categories and tabs"), its parts on a
-- holder of its own, built on its first show. A built page's ribbon turns to it; the game's keys open the book on
-- theirs (TOGGLECHARACTER0 the Character page, TOGGLECHARACTER2 the Reputation page, TOGGLECHARACTER4 the PvP page,
-- TOGGLECURRENCY the Currency page, dead while its list is empty as the game's; Skills has no key on this client, nor
-- Statistics: the game's Statistics key opens Legacy Challenges on Forever), as does the game's own code opening its
-- window on that tab (the game's backpack currencies open the Currency tab so).
--
--   MelloUI.Book.Toggle([key]) / Show([key]) / Hide()   (key: a page, "character" by default)
--   Book.SetPage(key)   the book turned to that page (built on its first show; its secure parts follow: BookFight.lua)
--   Book.Pages[key] = { key, art, Build(holder), EVENTS, Wants(event, ...), Refresh(what), OnShow(), OnHide(), frame }
--   Book.U(px), Book.Rect(region, x0, y0, x1, y1)  the painting's pixels (1469 x 1002) in the book's units
--   Book.Text(parent, font, role)  role "ink" (dark ink, parchment), "plate" (a dark plate), "title" (the banner)
--   Book.Ink(fs, role), Book.Tip(frame, text)
--   Book.Secure(target, setup[, opts])   a secure button over `target` while the book shows (BookFight.lua)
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
-- the secure toggles the book's keys click, one for each page a key of the game's opens (BookFight.lua makes them)
Book.TOGGLE_NAME = "MelloUIBookToggle"
Book.TOGGLE = "CLICK " .. Book.TOGGLE_NAME .. ":LeftButton"
Book.TOGGLES = { character = Book.TOGGLE_NAME, reputation = "MelloUIBookReputation", pvp = "MelloUIBookPvP" }
Book.TOGGLES.currency = "MelloUIBookCurrency"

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

-- a page's painting (its page.art: Media/Oldschool/<art>.tga, the same canvas and trim for every page)
local paintings = {}
local function Painting(art)
	local p = paintings[art]
	if not p then
		local spec = { file = MEDIA .. "Oldschool\\" .. art .. ".tga", coords = { 0, PIC_W / CANVAS_W, 0, PIC_H / CANVAS_H },
			grab = GRAB_PX * K }
		p = { oldschool = spec, modern = spec, default = spec }
		paintings[art] = p
	end
	return p
end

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
--   Book.Over(texture, rect[, rel])   a plate's piece over the painted plate at rect (picture px from rel's top
--                                     left, the book's by default), glow and all
--   Book.Button(parent, rect, label, onClick[, title, line, rel]) -> b   a painted plate made a button: its label
--                                     live text, lit under the pointer, pressed while held, faded when disabled;
--                                     b:SetPicked(on) keeps it lit (a tab's page shown); rect from rel's top left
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

function Book.Over(t, rect, rel)
	local p = PIECE[t.melloPiece]
	local w = (p[3] - p[1]) * (rect[3] - rect[1]) / PLATE_W
	local h = (p[4] - p[2]) * (rect[4] - rect[2]) / PLATE_H
	local cx, cy = (rect[1] + rect[3]) / 2, (rect[2] + rect[4]) / 2
	Book.Rect(t, cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2, rel)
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

function Book.Button(parent, rect, label, onClick, title, line, rel)
	local b = CreateFrame("Button", nil, parent)
	Book.Rect(b, rect[1], rect[2], rect[3], rect[4], rel)
	b.lit = Book.Piece(b, "lit", "ARTWORK", 1)
	Book.Over(b.lit, rect, rel)
	b.down = Book.Piece(b, "pressed", "ARTWORK", 2)
	Book.Over(b.down, rect, rel)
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

-- a list's scroll knob in its painted groove (the brass knob as a slider's thumb), every list of the book's: the
-- caller lays it over the groove (Book.Rect), gives it its range (SetMinMaxValues, SetValue) and shows it only when the
-- list runs past its room; onValue(step) as the player drags it
function Book.ScrollBar(parent, onValue)
	local bar = CreateFrame("Slider", nil, parent)
	bar:SetOrientation("VERTICAL")
	bar:SetValueStep(1)
	bar:SetObeyStepOnDrag(true)
	local p = PIECE.knob
	local knob = Book.Piece(bar, "knob", "OVERLAY")
	knob:SetSize(Book.U(p[3] - p[1]), Book.U(p[4] - p[2]))
	bar:SetThumbTexture(knob)
	Perf.SetScript(bar, "OnValueChanged", function(_, v)
		onValue(math.floor(v + 0.5))
	end)
	return bar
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

-- a page the book has not got yet: the game's window by its micro button (a secure click), the book closed. The
-- game's Character window it opens stays the game's (Book.dooring: GameOpened leaves it be while the click runs)
local function Door_PreClick()
	Book.dooring = true
end

local function Door_PostClick()
	Book.dooring = nil
	Book.Hide()
end

local function GameDoor(b, buttonName)
	b:SetAttribute("type", "click")
	b:SetAttribute("clickbutton", rawget(_G, buttonName))
	b:SetScript("PreClick", Door_PreClick)
	b:SetScript("PostClick", Door_PostClick)
end

-- the ribbons' names: the picked page's in the picked colour (the lit ribbon is painted on each page's picture)
local ribbons = {}
local function PickRibbons()
	local picked = Book.page and Book.page.key
	for key, strip in pairs(ribbons) do
		W.Paint(strip, key == picked and "selectedTrim" or "text", "text")
	end
end

-- a built page's ribbon clicked by plain code (no secure cover over it: the fight's first open): the page turned
function Book.Turn(key)
	if Book.frame and Book.frame:IsShown() and not (Book.page and Book.page.key == key) then
		MelloUI:PlayUISound("page")
		Book.SetPage(key)
	end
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
	for _, r in ipairs(RIBBONS) do
		local key = r[1]
		local name = Name(r[5], r[6])
		local built = Book.Pages[key] ~= nil
		local b = Marker(f, 1335, r[2], 1462, r[3], name, not built and Tr(NOT_YET) or nil)
		ribbons[key] = Strip(b, name, 1398, r[4], 112, false, r[7])
		if built then
			-- (a page of the book's: its secure cover turns to it, in a fight too, the page's own covers with it --
			-- BookFight.lua; the plain button only while no cover is laid)
			b:SetScript("OnClick", function()
				Book.Turn(key)
			end)
			Book.Secure(b, function(s)
				s:RegisterForClicks("LeftButtonUp")
				Book.Fight.Clicker(s, key, true)
				Book.Tip(s, name)
			end, { fight = true, template = "SecureHandlerClickTemplate" })
		elseif rawget(_G, "CharacterMicroButton") then
			Book.Secure(b, function(s)
				GameDoor(s, "CharacterMicroButton")
				Book.Tip(s, name, Tr(NOT_YET))
			end)
		end
	end
	PickRibbons()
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
	-- (its secure cover: the toggle, in a fight too, with the slots' covers)
	Book.Secure(close, function(s)
		s:RegisterForClicks("LeftButtonUp")
		Book.Fight.Clicker(s)
		Book.Tip(s, Name("CLOSE", "Close"))
		s:HookScript("OnEnter", function()
			close:LockHighlight()
		end)
		s:HookScript("OnLeave", function()
			close:UnlockHighlight()
		end)
	end, { fight = true, template = "SecureHandlerClickTemplate" })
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
	if event == "GLOBAL_MOUSE_DOWN" then
		Book.Pressed()
		return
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

-- the character's name on the crimson banner, on every page (the game's window has it as its title on each tab:
-- UnitPVPName, its PvP rank or title with it); each page asks for it as it shows and on the name's events
local NAME = { 400, 150, 970, 206 }
local nameText

function Book.UpdateName()
	if not nameText then
		return
	end
	local ok, name = pcall(UnitPVPName, "player")
	if not ok or name == nil then
		name = UnitName("player")
	end
	nameText:SetText(name)   -- (SetText takes a secret as it is)
end

local function BuildName(f)
	nameText = Book.Text(f, "GameFontNormalLarge", "title")
	Book.Rect(nameText, NAME[1], NAME[2], NAME[3], NAME[4])
	nameText:SetJustifyH("CENTER")
	nameText:SetJustifyV("MIDDLE")
end

-- a page's events heard (while it shows) or not
local function Listen(page, on)
	wipe(pending)
	for _, e in ipairs(page.EVENTS) do
		if on then
			pcall(events.RegisterEvent, events, e)
		else
			pcall(events.UnregisterEvent, events, e)
		end
	end
end

local function Book_OnShow()
	local page = Book.page
	Listen(page, true)
	pcall(events.RegisterEvent, events, "GLOBAL_MOUSE_DOWN")   -- (a click on it brings it in front: Book.Pressed)
	page.OnShow()
	Book.Fight.Shown(true)
	Book.Raise()
	Book.LaySecure()
end

-- (closed: the secure holder hides its covers with it; they stay laid for its next open, a fight's too)
local function Book_OnHide()
	events:UnregisterAllEvents()
	wipe(pending)
	Book.Fight.Shown(false)
	local page = Book.page
	if page and page.OnHide then
		page.OnHide()
	end
end

-- a page's own holder on the book (its parts hidden with it while another page shows), the page built on it the
-- first time it shows
local function PageFrame(page)
	if not page.frame then
		local holder = CreateFrame("Frame", nil, Book.frame)
		holder:SetAllPoints(Book.frame)
		holder:SetFrameLevel(Book.frame:GetFrameLevel() + 1)
		page.frame = holder
		page.Build(holder)
	end
	return page.frame
end

-- the book turned to a page: the one shown put away (its events, its OnHide), the new one built if need be, its
-- painting, the ribbons' names, its events and OnShow while the book is open; its secure parts follow (out of a
-- fight; in one the secure cover or key that turned it already did: BookFight.lua)
function Book.SetPage(key)
	local page, f = Book.Pages[key], Book.frame
	if not (page and f) or (Book.page == page and page.frame) then
		return
	end
	local old, open = Book.page, f:IsShown()
	if old and old ~= page then
		if open then
			Listen(old, false)
		end
		if old.frame then
			old.frame:Hide()
		end
		if open and old.OnHide then
			old.OnHide()
		end
	end
	Book.page = page
	PageFrame(page):Show()
	Book.shell:SetPainting(Painting(page.art))
	PickRibbons()
	if open then
		Listen(page, true)
		page.OnShow()
	end
	Book.Fight.Page(key)
	if open then
		Book.LaySecure()
	end
end

function Book.Build(key)
	if Book.frame then
		return Book.frame
	end
	Book.page = Book.Pages[key or "character"] or Book.Pages.character
	local f = CreateFrame("Frame", "MelloUIBookFrame", UIParent)
	f:SetSize(PIC_W * K, PIC_H * K)
	-- (the game's Character window's strata, so a window the game opens over it -- the trade window, the bags, a
	-- vendor -- comes in front as over the game's; not toplevel, which the game would raise in a fight too, over the
	-- covers a fight keeps where they were laid: raised by Book.Raise instead, out of a fight, as it opens and when
	-- clicked; its layers flattened as a toplevel window's are)
	f:SetFrameStrata("MEDIUM")
	f:SetFlattensRenderLayers(true)
	f:EnableMouse(true)
	f:Hide()
	Book.frame = f
	Book.shell = Kit:OwnWindow(f, { area = "copy", painting = Painting(Book.page.art), bare = true, escape = true, fit = true,
		sounds = true, mover = { key = "MelloUIBook", label = Name("CHARACTER_BUTTON", "Character"), plainDrag = "always",
		locked = function()
			return Book.Fight.Locked()   -- (not dragged in a fight while its covers are up)
		end,
		default = function(frame)
			MelloUI:PlayPoint(frame, "CENTER")
		end } })
	BuildMarkers(f)
	BuildName(f)
	events = CreateFrame("Frame")
	Perf.SetScript(events, "OnEvent", OnEvent)
	PageFrame(Book.page)
	Book.Fight.Page(Book.page.key)
	Perf.HookScript(f, "OnShow", Book_OnShow)
	Perf.HookScript(f, "OnHide", Book_OnHide)
	-- (moved or scaled: the secure buttons laid again where it is now, put away while it is closed; they draw nothing,
	-- and while it is dragged the mouse is held, so they need no hiding meanwhile)
	Perf.HookScript(f, "OnSizeChanged", Book.LaySecure)
	hooksecurefunc(f, "StopMovingOrSizing", Book.LaySecure)
	MelloUI:On("scale", Book.LaySecure, "MelloUI_Book")
	return f
end

-- (BookFight.lua, as a fight starts: the last moment before its lock) the book made if it never opened this session,
-- closed, with every page whose covers stay up in a fight (Page.fightCovers: the Character page's slots), so a book
-- first opened in that fight, or turned there from another page, has them: what acts in a fight is made before it
-- (EllesmereUI's own spellbook; memory ellesmereui-secure-buttons). Only while it stands in for the game's window.
function Book.Prepare()
	if InCombatLockdown() or not Book.standing then
		return false
	end
	Book.Build()
	for _, page in pairs(Book.Pages) do
		if page.fightCovers and not page.frame then
			PageFrame(page):SetShown(page == Book.page)
		end
	end
	return true
end

--------------------------------------------------------------------------------
-- when the book stands in for the game's window: the module on, the Oldschool look on MelloUI's own windows, the
-- game's Character window allowed (its game rule)
--------------------------------------------------------------------------------

local M
-- (the game's Character keys and any the player gave the book's own binding: the secure toggle, so the book opens and
-- closes in a fight with its covers)
local keys = MelloUI.Keys.New({ { "TOGGLECHARACTER0", Book.TOGGLE },
	{ "TOGGLECHARACTER2", "CLICK " .. Book.TOGGLES.reputation .. ":LeftButton" },
	{ "TOGGLECHARACTER4", "CLICK " .. Book.TOGGLES.pvp .. ":LeftButton" },
	{ "TOGGLECURRENCY", "CLICK " .. Book.TOGGLES.currency .. ":LeftButton" }, { "MELLOUI_BOOK_CHARACTER", Book.TOGGLE } })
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

-- key: the page to open on (nil: the one it shows)
function Book.Show(key)
	if not Book.Active() then
		return
	end
	local f = Book.frame or Book.Build(key)
	if key then
		Book.SetPage(key)
	end
	f:Show()
end

function Book.Hide()
	if Book.frame then
		if Book.Fight and Book.Fight.Hold() then
			return   -- (in a fight with its covers up: as it ends; the toggle closes it now)
		end
		Book.frame:Hide()
	end
end

-- as the game's ToggleCharacter(tab): open on that page; open on it already, closed; open on another, turned to it
function Book.Toggle(key)
	key = type(key) == "string" and key or "character"
	local f = Book.frame
	if not (f and f:IsShown()) then
		Book.Show(key)
	elseif Book.page and Book.page.key == key then
		Book.Hide()
	else
		Book.SetPage(key)
	end
end

local function MicroClick()
	Book.Toggle("character")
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
	-- (the toggle the keys click: made out of a fight, else as it ends; one that could not be made leaves the keys and
	-- the button to the game's own window)
	if on and not Book.Fight.Ready() and Book.Fight.broken then
		on = false
	end
	Book.standing = on
	keys:Take(on)
	local button = rawget(_G, "CharacterMicroButton")
	if on and button and not cover then
		cover = MelloUI.Keys.Cover(button, { onClick = MicroClick, onEnter = CoverTip })
		Book.Fight.Micro(cover, CoverTip)   -- (in a fight a secure cover over it: BookFight.lua)
	end
	if cover then
		cover:SetShown(on)
	end
	if not on then
		Book.Hide()
	end
end

-- the game's own code opening its Character window on a tab the book has a page for (whatever tab it was asked for:
-- the game's window shown with that tab is what counts): an enchant, a stone or a kit waiting for its item (the game's
-- ENCHANT_SPELL_SELECTED: ShowCharacterFrameIfMatchesContext, Camelot/CharacterFrame.lua), a reputation link, another
-- addon's ToggleCharacter. The book in its place, out of a fight: the game's window closed through the game's own
-- HideUIPanel (its secure panel delegate), the book opened on that page or turned to it and brought in front. In a
-- fight the game's window stays (an addon may not close it then); while the book does not stand in (Book.standing),
-- the game's window is the one; a ribbon's door opening the game's window for a page the book has not got leaves it.
local GAME_TABS = { { "PaperDollFrame", "character" }, { "ReputationFrame", "reputation" }, { "SkillsFrame", "skills" },
	{ "PVPRankFrame", "pvp" }, { "TokenFrame", "currency" }, { "StatisticsFrame", "statistics" } }

local function GameOpened()
	-- (the Gamepad UI: the game's window left to the player, as every game panel MelloUI would close there)
	if Book.dooring or not Book.standing or InCombatLockdown() or MelloUI.Safe.GamepadUI() then
		return
	end
	local game = rawget(_G, "CharacterFrame")
	if not (game and game:IsShown()) then
		return
	end
	for _, tab in ipairs(GAME_TABS) do
		local sub, key = rawget(_G, tab[1]), tab[2]
		if Book.Pages[key] and sub and sub:IsShown() then
			HideUIPanel(game)
			if Book.frame and Book.frame:IsShown() then
				Book.SetPage(key)
				Book.Raise()
				Book.LaySecure()
			else
				Book.Show(key)
			end
			return
		end
	end
end

M = MelloUI:RegisterModule("Book", {
	title = "Book",
	new = "2.1.116",
	desc = "MelloUI's own Character window in place of the game's: the Character key and button open it. A book with your gear, your hero and every stat on one spread, durability on each piece and your item level, and your reputations on a page of their own (the Reputation key opens it). With the Oldschool look for now; the Modern and Default looks keep the game's window until theirs is ready.",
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
		if type(rawget(_G, "ToggleCharacter")) == "function" then
			hooksecurefunc("ToggleCharacter", GameOpened)
		end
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
