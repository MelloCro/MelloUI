--------------------------------------------------------------------------------
-- MelloUI - Damage Meter Panel
--
-- The game's damage meter (Blizzard_DamageMeter: `DamageMeter`, an Edit
-- Mode system, with its session windows `DamageMeterSessionWindowN` and
-- their source / spell breakdown windows) on ChatGPT's painting (2.1.117,
-- the Book look: the Book section below, Modules/KitBookMeter.lua), dark
-- only: the meter's Parchment is the Fight History's (Modules/MeterHistory.lua).
-- (The kit dress of 2026-09-21, the user's pick D1 = P1, was removed
-- 2026-12-09: unreachable since the Book look, which every Oldschool with its
-- own Media draws.)
-- Covers the Dark Mode group "damagemeter". /dmdump [n] [frames|reps].
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("DamageMeterPanel")
local hooksecurefunc = Perf.hooksecurefunc
local Kit = MelloUI.Kit
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local repOf = MelloUI.Kept.repOf

local M = MelloUI:RegisterModule("DamageMeterPanel", {
	title = "Damage Meter Kit",
	desc = "The game's damage meter (window, header, entry bars, breakdown windows) dressed in the painted kit on its own layout.",
	window = { label = "Damage meter", desc = "The damage meter and its breakdown window in the painted art.", tab = "HUD", addon = "Blizzard_DamageMeter" },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local skin = nil
local active = false

local function IsActive()
	return active
end

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret

local function Replace(region, opts)
	if not region then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Damage meter: no kit piece mapped for %s", tostring(key))
		end
		return nil
	end
	skin.reps[#skin.reps + 1] = rep
	if active then
		rep:Enable()
	end
	return rep
end

-- GetPoint can briefly return no usable anchors while the game's meter rows
-- are being rebuilt. Keep each anchor as named fields: an omitted relative
-- frame leaves a hole in an array, so unpack() can pass the wrong arguments
-- back to SetPoint().
local function CapturePoints(region)
	local okN, count = pcall(region.GetNumPoints, region)
	if not okN or Secret(count) or type(count) ~= "number" or count < 1 then
		return nil
	end
	local points = {}
	for i = 1, count do
		local okP, point, relative, relativePoint, x, y = pcall(region.GetPoint, region, i)
		if not okP or Secret(point) or Secret(relative) or Secret(relativePoint) or Secret(x) or Secret(y)
			or type(point) ~= "string" or (relativePoint ~= nil and type(relativePoint) ~= "string")
			or (x ~= nil and type(x) ~= "number") or (y ~= nil and type(y) ~= "number") then
			return nil
		end
		points[#points + 1] = {
			point = point, relative = relative or region:GetParent(), relativePoint = relativePoint or point,
			x = x or 0, y = y or 0,
		}
	end
	return points
end

local function ApplyPoints(region, points)
	if not points or #points == 0 then
		return false
	end
	region:ClearAllPoints()
	for _, p in ipairs(points) do
		local ok = pcall(region.SetPoint, region, p.point, p.relative, p.relativePoint, p.x, p.y)
		if not ok then
			-- If a game rebuild invalidated the old relative frame, keep the bar
			-- anchored to its row rather than letting a transient bad point abort
			-- the module's disable path.
			local parent = region:GetParent()
			if parent then
				pcall(region.SetPoint, region, p.point, parent, p.point, p.x, p.y)
			end
		end
	end
	return true
end

local hoverHooked = setmetatable({}, { __mode = "k" })   -- [row] = true: its hover hooked
-- Both windows start their hover effect (the resize grip and the scroll
-- bar fading in) from their own OnEnter, which a cursor landing on a row
-- never fires (the rows take the mouse; the main window's poll only runs
-- while a session timer is live). A row's OnEnter hands it on (user,
-- 2026-09-21: no mouseover effect over the bars).
local function HandOnHover(row, window)
	if not row or hoverHooked[row] then
		return
	end
	hoverHooked[row] = true
	Perf.HookScript(row, "OnEnter", function()
		if active and window.OnEnter and window:IsShown() then
			window:OnEnter()
		end
	end)
end

local skinned = setmetatable({}, { __mode = "k" })   -- [window] = true: dressed
--------------------------------------------------------------------------------
-- (2.1.117) The meter on ChatGPT's painting (Kit.BookMeter; docs/plans/hud-meter-threat.md): a session window in the
-- concept sheet 5's "Damage" panel -- its iron rails and brass caps, the stone band over the rows with the type's
-- icon and name at its left, the timer, the session switch on its coin and the minimize button at its right end, the
-- settings button in the band's seat, each row in its trough with the painted fill in the game's colour. Built at the
-- window's first dressing while the look is on (nothing at login), on a frame of our own under the window; of the
-- game's own parts its art is faded, the header's controls placed on the band (as the kit's dress places them) -- no
-- control is re-scripted, every state the game's: the type, the session, the fold, the size, the transparencies.
-- The body's stone is the game's Background Transparency, the window's Transparency the whole painting's (the window
-- is its parent). The breakdown window (the game's SourceWindow) on the same painting from under its band, its rows
-- in their troughs. The session switch (a one-letter button, 18 wide) on the Book's coin (Kit.BookHud.Round's
-- "round_plain"), lit and pressed with it, the game's letter on it. Both scroll bars on the Book's track: its shared
-- controls (Kit.BookWindow.Host(win), Kit:BookControl "scroll"; the window shell's), on and off with this dress; the
-- type keeps its painted icon (the concept's, no box); the breakdown's close button keeps the kit's dress, the open
-- dropdown menus the game's look.
--------------------------------------------------------------------------------
local Book = {
	of = setmetatable({}, { __mode = "k" }),     -- [session window] = its parts
	src = setmetatable({}, { __mode = "k" }),    -- [breakdown window] = its parts
	rows = setmetatable({}, { __mode = "k" }),   -- [entry] = its trough (false: nothing to dress)
	faded = {},                                  -- the game's regions the look fades, in order
}
local fadedBook = setmetatable({}, { __mode = "k" })   -- [region] = true: in Book.faded
local HEADER_H = 32       -- the game's header (its XML height: a header that answers no height yet)
local GEAR_OVER = 1.04    -- the settings button's ring across, of the seat's brass: the seat's own ring under it
local MINI = 18           -- the minimize button's ring across (the game's button: 18 by 19)
local ICON = 24           -- the type's icon across (the biggest of them)
-- the session switch on the Book's coin, its letter on it as the minimize button's sign is on its own: the ring the
-- minimize button's across, or the switch's width less this where a language's short names take two letters (the
-- game's longShortNameWidth, 32 to the one letter's 18)
local SESSION_IN = 6
local DEFAULT_BAR = "UI-HUD-CoolDownManager-Bar"   -- the rows' fill in the game's XML
-- the breakdown window's list: its top under the window's top, its end over the window's foot (the game's Lua: the
-- scroll box 15 under the background's top, 17 over its foot)
local SOURCE_ROWS, SOURCE_FOOT = 15, 17

function Book.On()
	return Kit.BookMeter ~= nil
end

local function BookFade(region)
	if not region then
		return
	end
	if not fadedBook[region] then
		fadedBook[region] = true
		Book.faded[#Book.faded + 1] = region
	end
	if active then
		Kit:Fade(region)
	end
end

local function Size(region)
	local Number = MelloUI.Safe.Number
	local ok, w, h = pcall(region.GetSize, region)
	return ok and Number(w) or 0, ok and Number(h) or 0
end

local function Folded(win)
	local ok, folded = pcall(win.IsMinimized, win)
	return ok and not Secret(folded) and folded and true or false
end

local function BodyAlpha(win)
	local ok, alpha = pcall(win.GetBackgroundAlpha, win)
	return (ok and type(alpha) == "number" and not Secret(alpha)) and alpha or 1
end

-- a row: its trough on the game's shadow band (that band's rect: the bar and 2 units round it), the painted fill as
-- the bar's texture (the game's colour kept on it)
function Book.Row(entry, win)
	local bar = entry and entry.StatusBar
	if not bar then
		return
	end
	local e = Book.rows[entry]
	if e == nil then
		local bg = bar.Background
		if not bg then
			Book.rows[entry] = false
			return
		end
		e = { bar = bar, bg = bg, trough = Kit.BookHud.NewThree(bar, "BACKGROUND", -1) }
		Book.rows[entry] = e
		BookFade(bg)
		BookFade(bar.BackgroundEdge)
		local tex = bar:GetStatusBarTexture()
		local ok, atlas = pcall(function() return tex and tex:GetAtlas() end)
		e.atlas = (ok and type(atlas) == "string" and not Secret(atlas) and atlas ~= "") and atlas or DEFAULT_BAR
		Perf.HookScript(bar, "OnSizeChanged", function()
			if active and e.on then
				Book.LayRow(entry)
			end
		end)
		if win then
			HandOnHover(entry, win)
		end
	end
	if e then
		Book.RowLook(entry, active)
	end
end

function Book.LayRow(entry)
	local e = Book.rows[entry]
	local _, h = Size(e.bg)
	if h <= 0 then
		local _, eh = Size(entry)
		h = eh + 2
	end
	if h > 0 then
		Kit.BookHud.LayThree(e.trough, "meter_trough", e.bg, h)
	end
end

function Book.RowLook(entry, on)
	local e = Book.rows[entry]
	if not e or e.on == on then
		return
	end
	e.on = on
	Kit.BookHud.ShowThree(e.trough, on)
	local bar = e.bar
	bar:SetStatusBarTexture(on and Kit.BookMeter.FILL or e.atlas)
	-- (the game colours the fill only when its colour changes: given back to the texture just set)
	local okC, colour = pcall(function() return entry.statusBarColor end)
	local tex = bar:GetStatusBarTexture()
	if okC and type(colour) == "table" and colour.GetRGB and tex then
		pcall(function()
			tex:SetVertexColor(colour:GetRGB())
		end)
	end
	if on then
		Book.LayRow(entry)
	end
end

-- the type's icon in the band
function Book.Icon(win)
	local b = Book.of[win]
	local ok, kind = pcall(win.GetDamageMeterType, win)
	local shown = ok and not Secret(kind) and Kit.BookMeter.Icon(b.icon, kind, ICON)
	b.icon:SetShown(shown and true or false)
end

-- a header control's anchors, kept once (the game never re-anchors them), to hand back
local function Keep(b, region)
	if region and not b.points[region] then
		b.points[region] = CapturePoints(region) or false
	end
end

function Book.Lay(win)
	local b = Book.of[win]
	if not (b and active) then
		return
	end
	local w, h = Size(win)
	if w <= 0 or h <= 0 then
		return
	end
	local BM = Kit.BookMeter
	local header = win.Header
	local _, hh = Size(header)
	local side, top, foot = BM.Out(hh > 0 and hh or HEADER_H)
	local folded = Folded(win)
	local back = b.back
	back:ClearAllPoints()
	back:SetPoint("TOPLEFT", win, "TOPLEFT", -side, top)
	if folded then
		local band = BM.Band()
		back:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", side, top - band)
		b.frame:Lay(back, w + 2 * side, band, true)
	else
		back:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", side, -foot)
		b.frame:Lay(back, w + 2 * side, h + top + foot)
	end
	b.frame:SetBody(BodyAlpha(win))
	-- the header's controls on the band: the settings button in its seat, the minimize button at the band's end
	-- (before its bracket), the session switch (on the Book's coin) and the timer before it, the type's icon and name at
	-- the band's left
	local settings, minimize, sessionDD, typeDD, timer = win.SettingsDropdown, win.MinimizeButton, win.SessionDropdown,
		win.DamageMeterTypeDropdown, win.SessionTimer
	local seatIn, seatDown, brass = BM.Seat()
	settings:ClearAllPoints()
	settings:SetPoint("CENTER", win, "TOPRIGHT", side - seatIn, top - seatDown)
	b.gear:Lay(settings, brass * 2 * GEAR_OVER)
	minimize:ClearAllPoints()
	minimize:SetPoint("RIGHT", header, "RIGHT", side - BM.Bracket() - 4, 0)
	b.mini:Wear(folded and "meter_plus" or "meter_minus")
	b.mini:Lay(minimize, MINI)
	sessionDD:ClearAllPoints()
	sessionDD:SetPoint("RIGHT", minimize, "LEFT", -4, 0)
	local sessionW = Size(sessionDD)
	b.session:Lay(sessionDD, math.max(MINI, sessionW - SESSION_IN))
	timer:ClearAllPoints()
	timer:SetPoint("RIGHT", sessionDD, "LEFT", -6, 0)
	typeDD:ClearAllPoints()
	typeDD:SetPoint("LEFT", header, "LEFT", 5, 0)
	if typeDD.TypeName then
		typeDD.TypeName:SetPoint("RIGHT", timer, "LEFT", -6, 0)
	end
	b.icon:ClearAllPoints()
	b.icon:SetPoint("CENTER", typeDD, "CENTER")
	Book.Icon(win)
end

-- a frame of ours one level under the window it backs (the window's own parts and children over the painting)
local function Under(back, f)
	local ok, fl = pcall(f.GetFrameLevel, f)
	if ok and not Secret(fl) then
		back:SetFrameLevel(math.max(0, fl - 1))
	end
end

-- the breakdown window: the painting from under its band in from its edges (its sides where the meter window's
-- painting ends: the window stands beside it), the body's stone at the meter window's Background Transparency
function Book.LaySource(sw)
	local s = Book.src[sw]
	if not (s and active) then
		return
	end
	local w, h = Size(sw)
	local side, top, foot = Kit.BookMeter.UnderIn(SOURCE_ROWS, SOURCE_FOOT)
	if w <= 2 * side or h <= top + foot then
		s.frame:Hide()
		return
	end
	local back = s.back
	back:ClearAllPoints()
	back:SetPoint("TOPLEFT", sw, "TOPLEFT", side, -top)
	back:SetPoint("BOTTOMRIGHT", sw, "BOTTOMRIGHT", -side, foot)
	s.frame:Lay(back, w - 2 * side, h - top - foot)
	s.frame:SetBody(BodyAlpha(s.win))
end

function Book.Source(sw, win)
	if not sw or Book.src[sw] then
		return
	end
	local s = { sw = sw, win = win }
	Book.src[sw] = s
	local back = MelloUI.Safe.CreateFrame("Frame", nil, sw)
	back:EnableMouse(false)
	s.back = back
	s.frame = Kit.BookMeter.Frame(back, "BACKGROUND", 0, true)
	BookFade(sw.Background)
	if sw.ScrollBox then
		Kit:HookScrollBoxRows(sw.ScrollBox, function(row)
			Book.Row(row, sw)
		end, IsActive, true)
	end
	Perf.HookScript(sw, "OnSizeChanged", function()
		if active then
			Book.LaySource(sw)
		end
	end)
	Perf.HookScript(sw, "OnShow", function()
		if active then
			Book.LaySource(sw)
		end
	end)
	Kit:SweepControls(sw, Replace, skin)
end

function Book.ShowSource(sw)
	local s = sw and Book.src[sw]
	if not s then
		return
	end
	Under(s.back, sw)
	s.back:Show()
	Book.LaySource(sw)
	local box = sw.ScrollBox
	if box and box.ForEachFrame then
		box:ForEachFrame(function(row)
			Book.Row(row, sw)
		end)
	end
end

-- a button's painted piece lit and pushed with it
local function PressLight(b, button, key)
	local function State(field, value)
		return function()
			b[key .. field] = value
			if active then
				b.Refresh(key)
			end
		end
	end
	Perf.HookScript(button, "OnEnter", State("Over", true))
	Perf.HookScript(button, "OnLeave", State("Over", false))
	Perf.HookScript(button, "OnMouseDown", State("Down", true))
	Perf.HookScript(button, "OnMouseUp", State("Down", false))
	Perf.HookScript(button, "OnHide", function()
		b[key .. "Over"], b[key .. "Down"] = false, false
	end)
end

function Book.Session(win)
	if Book.of[win] then
		return
	end
	local header, settings, minimize, sessionDD, typeDD, timer = win.Header, win.SettingsDropdown, win.MinimizeButton,
		win.SessionDropdown, win.DamageMeterTypeDropdown, win.SessionTimer
	if not (header and settings and minimize and sessionDD and typeDD and timer) then
		return
	end
	local BM = Kit.BookMeter
	local b = { win = win, points = {} }
	Book.of[win] = b
	local back = MelloUI.Safe.CreateFrame("Frame", nil, win)
	back:EnableMouse(false)
	b.back = back
	b.frame = BM.Frame(back, "BACKGROUND", 0)
	b.gear = BM.Round(back, "meter_gear", "gear", "ARTWORK", 1)
	b.mini = BM.Round(back, "meter_minus", "minimize", "ARTWORK", 1)
	-- (the session switch: the Book's coin, the game's letter on it -- the shared dropdown plate is wider than this
	-- one-letter button)
	b.session = Kit.BookHud.Round(back, "round_plain", "ARTWORK", 1)
	b.icon = back:CreateTexture(nil, "ARTWORK", nil, 2)
	function b.Refresh(key)
		if key == "gear" then
			b.gear:State(b.gearOver, b.gearDown)
		elseif key == "mini" then
			b.mini:State(b.miniOver, b.miniDown)
		elseif key == "session" then
			b.session:State(b.sessionOver, b.sessionDown)
		end
	end
	PressLight(b, settings, "gear")
	PressLight(b, minimize, "mini")
	PressLight(b, sessionDD, "session")
	-- the game's art under the painting
	BookFade(header)
	local container = win.MinimizeContainer
	BookFade(container and container.Background)
	BookFade(settings.Icon)
	for _, tex in ipairs({ minimize:GetNormalTexture(), minimize:GetPushedTexture(), minimize:GetHighlightTexture() }) do
		BookFade(tex)
	end
	BookFade(typeDD.Arrow)
	BookFade(sessionDD.Background)
	BookFade(sessionDD.Arrow)
	-- the Book's shared controls (the window shell's host on this window; the breakdown window is its child): the two
	-- scroll bars on the track -- made before the claim below and the kit's sweep, which leave a control with a dress
	-- alone
	local BWin = Kit.BookWindow
	b.host = BWin and BWin.Host and BWin.Host(win) or nil
	if b.host then
		Kit:BookControl("scroll", container and container.ScrollBar)
		local sw = container and container.SourceWindow
		Kit:BookControl("scroll", sw and sw.ScrollBar)
	end
	-- claimed: the kit's sweep leaves the header's controls to the painting
	for _, f in ipairs({ settings, minimize, sessionDD, typeDD }) do
		if repOf[f] == nil then
			repOf[f] = false
		end
		Keep(b, f)
	end
	Keep(b, timer)
	b.typeRight = typeDD.TypeName and CapturePoints(typeDD.TypeName)
	hooksecurefunc(win, "SetMinimized", function()
		if active then
			Book.Lay(win)
		end
	end)
	hooksecurefunc(win, "SetBackgroundAlpha", function()
		if active then
			b.frame:SetBody(BodyAlpha(win))
			local s = b.source and Book.src[b.source]
			if s then
				s.frame:SetBody(BodyAlpha(win))
			end
		end
	end)
	hooksecurefunc(win, "SetDamageMeterType", function()
		if active then
			Book.Icon(win)
		end
	end)
	Perf.HookScript(win, "OnSizeChanged", function()
		if active then
			Book.Lay(win)
		end
	end)
	Perf.HookScript(win, "OnShow", function()
		if active then
			Book.Lay(win)
		end
	end)
	if container then
		if container.ScrollBox then
			Kit:HookScrollBoxRows(container.ScrollBox, function(row)
				Book.Row(row, win)
			end, IsActive, true)
		end
		Book.Row(container.LocalPlayerEntry, win)
		b.source = container.SourceWindow
		Book.Source(b.source, win)
	end
	Kit:SweepControls(win, Replace, skin)
	Book.Show(win)
end

-- (the brain's Q2, 2026-12-09, by the user's "i want 1-1 similatiry to the concept!") the concept's band writes the
-- meter's name and its timer in the serif (MTR's "Damage" and "01:42"; its rows stay sans): the Design Standard's
-- serif roles of their weights at the concept's sizes, worn through the Book shell (BookWindow.Face decides -- a face
-- the player picked stays theirs; BookWindow.Wear, and Unwear puts the game's own font object back by name); with no
-- standard the kit's title face as before. The session switch's letter keeps the kit's title face on its coin.
Book.SERIF = { TypeName = { "DialogueSpeaker", 18 }, SessionTimer = { "DialogueOption", 16 } }
local function SerifText(win, key)
	if key == "TypeName" then
		return win.DamageMeterTypeDropdown and win.DamageMeterTypeDropdown.TypeName
	end
	return win[key]
end

-- a band's text in the serif (on) or back on its own font object (off) -> true: the serif worn
function Book.Serif(win, key, on)
	local fs, Win = SerifText(win, key), Kit.BookWindow
	if not (fs and Win and Win.Face and Win.Wear and Win.Unwear) then
		return false
	end
	if not on then
		Win.Unwear(fs)
		return false
	end
	local role = Book.SERIF[key]
	local text = fs:GetText()
	local face, size = Win.Face(role[1], (not Secret(text)) and text or nil, fs, nil, role[2])
	if not face then
		return false
	end
	Kit:TitleFont(fs, false)
	if Win.Wear(fs, face, size, MelloUI.Design:Flag("DS")) then
		return true
	end
	Win.Unwear(fs)
	return false
end

-- the band's texts' faces (the look on, or the player's font pick changed)
function Book.BandFaces(win)
	Kit:TitleFont(win.SessionDropdown.SessionName, true)
	for key in pairs(Book.SERIF) do
		if not Book.Serif(win, key, true) then
			Kit:TitleFont(SerifText(win, key), true)
		end
	end
end

MelloUI:On("fonts", function()
	for win, b in pairs(Book.of) do
		if b and b.back and b.back:IsShown() then
			Book.BandFaces(win)
		end
	end
end, "DamageMeterPanel band faces")

-- the look on a window (built, and at each switch-on)
function Book.Show(win)
	local b = Book.of[win]
	if not b then
		return
	end
	Under(b.back, win)
	b.back:Show()
	if b.host then
		b.host:Enable()
	end
	for _, region in ipairs(Book.faded) do
		Kit:Fade(region)
	end
	Book.BandFaces(win)
	Book.Lay(win)
	local container = win.MinimizeContainer
	local box = container and container.ScrollBox
	if box and box.ForEachFrame then
		box:ForEachFrame(function(row)
			Book.Row(row, win)
		end)
	end
	Book.Row(container and container.LocalPlayerEntry, win)
	Book.ShowSource(b.source)
end

-- the look off: the window the game's again (its anchors, its art, its rows' fill)
function Book.Off(win)
	local b = Book.of[win]
	if not b then
		return
	end
	b.back:Hide()
	if b.host then
		b.host:Disable()
	end
	local s = b.source and Book.src[b.source]
	if s then
		s.back:Hide()
	end
	for region, points in pairs(b.points) do
		if points then
			ApplyPoints(region, points)
		end
	end
	if b.typeRight then
		ApplyPoints(win.DamageMeterTypeDropdown.TypeName, b.typeRight)
	end
	for key in pairs(Book.SERIF) do
		Book.Serif(win, key, false)
	end
	for _, fs in ipairs({ win.SessionTimer, win.DamageMeterTypeDropdown.TypeName, win.SessionDropdown.SessionName }) do
		Kit:TitleFont(fs, false)
	end
	for entry, e in pairs(Book.rows) do
		if e then
			Book.RowLook(entry, false)
		end
	end
	for _, region in ipairs(Book.faded) do
		Kit:Unfade(region)
	end
	-- (the body's ground was the game's Background Transparency, not 1)
	local bg = win.MinimizeContainer and win.MinimizeContainer.Background
	if bg then
		bg:SetAlpha(BodyAlpha(win))
	end
end

local function SkinSession(win)
	-- (no Book paintings -- an Oldschool without its Media -- the game's own look)
	if not win or skinned[win] or not Book.On() then
		return
	end
	skinned[win] = true
	-- (built at the window's first show: the game's meter is hidden while MelloUI's own meter stands)
	if win:IsShown() then
		Book.Session(win)
	else
		Perf.HookScript(win, "OnShow", function()
			if active and not Book.of[win] then
				Book.Session(win)
			end
		end)
	end
end

local function SkinAll()
	local meter = DamageMeter
	if not meter then
		return
	end
	if meter.ForEachSessionWindow then
		meter:ForEachSessionWindow(SkinSession)
	end
end

local function Build()
	if skin then
		return
	end
	skin = { reps = {}, followers = {} }
	SkinAll()
	local meter = DamageMeter
	if meter and meter.SetupSessionWindow then
		-- secondary session windows are made on demand
		hooksecurefunc(meter, "SetupSessionWindow", function(self, index)
			if active and self.GetSessionWindow then
				SkinSession(self:GetSessionWindow(index))
			end
		end)
	end
end

local function Activate()
	if active then
		return
	end
	active = true
	Build()
	for _, rep in ipairs(skin.reps) do
		rep:Enable()
	end
	SkinAll()
	for win in pairs(Book.of) do
		Book.Show(win)
	end
	Kit:Cover("damagemeter")
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	for _, rep in ipairs(skin.reps) do
		rep:Disable()
	end
	for win in pairs(Book.of) do
		Book.Off(win)
	end
	Kit:Uncover("damagemeter")
end

local eventFrame = CreateFrame("Frame")
Perf.SetScript(eventFrame, "OnEvent", function(_, _, addon)
	if addon == "Blizzard_DamageMeter" and DamageMeter then
		eventFrame:UnregisterAllEvents()
		if M.db then
			Activate()
		end
	end
end)

function M:OnEnable(db)
	self.db = db
	if DamageMeter then
		Activate()
	else
		eventFrame:RegisterEvent("ADDON_LOADED")
	end
end

function M:OnDisable()
	eventFrame:UnregisterAllEvents()
	Deactivate()
end

--------------------------------------------------------------------------------
-- /dmdump [n] [frames|reps]: a session window's art (n = 1 by default).
-- Opens the copy window.
--------------------------------------------------------------------------------
SLASH_MELLODMDUMP1 = "/dmdump"
SlashCmdList.MELLODMDUMP = function(msg)
	msg = (msg or ""):lower()
	local n = tonumber(msg:match("^(%d+)")) or 1
	local what = msg:match("%a+")
	MelloUI:ClearLog()
	local win = DamageMeter and DamageMeter.GetSessionWindow and DamageMeter:GetSessionWindow(n)
	if not win then
		MelloUI:Print("No damage meter window %d.", n)
	else
		Kit:DumpWindow(win, skin, what)
	end
	MelloUI:ShowLog("dmdump " .. msg)
end

-- What this module keeps beside the game's frames (hard rule 1: weak-keyed
-- tables, never keys on the frames), for the dumps and the tests: read only
M.kept = { hoverHooked = hoverHooked, skinned = skinned, book = Book }
