--------------------------------------------------------------------------------
-- MelloUI Oldschool - the battleground parts in the Book look (2.1.117; the user's pick "3. Battleground parts: A" of
-- the concept concept_battleground_BG0: dark stone, iron rails, brass caps). Plan: docs/plans/window-shell.md (16.21).
--
-- ChatGPT's BG1 pieces (Tools/make_book_battle.py: Media/Battle, ns.BattleBookData) on four parts of the game, while
-- Oldschool's effects are on (Kit:IsOn("effects")), through this one dress:
--   the capture bar    (the event widgets' CaptureBar, under the minimap or at the top): the frame whole round the
--                      game's fill span; the blue, grey and red fills on the game's own LeftBar, NeutralBar and
--                      RightBar (anchored to them: they follow every value the game sets); the gold marker on the
--                      game's spark
--   the encounter bar  (the event widgets' StatusBar): the frame round the game's bar, its rail's end on the left and
--                      its brass cap on the right; the fill on the bar's own fill texture, in the colour the game
--                      gives the bar (its red, its blue, grey for its black, else the concept's green -- an untinted
--                      bar's white among them)
--   the scores         (the widgets at the top of the screen: a battleground's bases, flags and resources): the panel
--                      round them, under them
--   the queue eye      (QueueStatusButton): the brass ring round the game's own eye (its search animation kept: it
--                      tells the player the queue runs); the painted green eye only where the game shows a still
--                      one (its static mode), in place of the game's still eye
-- The game's own art of those parts is faded (Kit:Fade: its alpha held at 0; no size, place or layout touched); its
-- texts, arrows, glows, tooltips and clicks stay the game's. Nothing is made on a game frame (the containers and
-- most widgets size themselves from their children): every piece is on a frame of ours, a child of UIParent at the
-- part's strata and under it, only anchored to the game's regions; the containers and widgets get post-hooks
-- (UpdateWidgetLayout, Setup) and HookScript (OnShow, OnHide, their two fades), as WidgetPanel.lua's shade does.
-- Nothing at load but the container hooks: a part is dressed the first time the game lays it out while the look is
-- on. For tests and dumps: Kit.BookBattle = { data, dressed, panels, eye, On, Sync }.
--------------------------------------------------------------------------------
local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
if not Kit then
	return
end
local DATA = ns.BattleBookData
local WEAK = { __mode = "k" }
local BB = { data = DATA, dressed = setmetatable({}, WEAK), panels = {} }
Kit.BookBattle = BB

function BB.On()
	return DATA ~= nil and Kit:IsOn("effects") and true or false
end
if not DATA then
	return
end

local CreateFrame = MelloUI.Safe.CreateFrame
local Perf = MelloUI.Perf:Scope("BattleBook")
local Shared = Perf.Shared
local hooksecurefunc = Perf.hooksecurefunc
local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number
local Anim = MelloUI.Anim

local FILE = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Battle\\parts"
local SW, SH = DATA.sheet[1], DATA.sheet[2]
local STORE = DATA.store
local OWNER = "Battleground parts (Book)"
local ADDON = "Blizzard_UIWidgets"
local FADE = 0.25                     -- the widgets' own fade in and out (UIWidgetBaseTemplate)
local CONTAINERS = { "UIWidgetTopCenterContainerFrame", "UIWidgetBelowMinimapContainerFrame" }
local SCORES = "UIWidgetTopCenterContainerFrame"
local CAPTURE, STATUS = 1, 2          -- the client's visualization types (UIWidgetManager's documentation)
local PANEL_PAD = { 14, 9 }           -- units the score panel stands past its widgets (across, down): clear of the brass
local MARKER_UP = 1                   -- units the marker's middle stands over the trough's top edge
-- a fill's height in its trough (the painting's: the capture bar's fills in its trough)
local FILL_SHARE = DATA.blue.h / DATA.capture.trough
-- the game's art faded while a part is dressed (its texts, arrows, glows and tooltips stay)
local CAPTURE_ART = { "BarBackground", "Bar", "LeftBar", "RightBar", "LeftBarShadow", "RightBarShadow", "NeutralBar",
	"LeftLine", "RightLine", "Divider", "Spark", "SparkNeutral" }
local STATUS_ART = { "BGLeft", "BGRight", "BGCenter", "BorderLeft", "BorderRight", "BorderCenter", "Spark",
	"BackgroundGlow" }

local dressed, panels = BB.dressed, BB.panels
local byGroup = setmetatable({}, WEAK)   -- [a widget's fade] = its record
local hooked = {}                        -- [container] = true

--------------------------------------------------------------------------------
-- Reading the game's frames (secret-safe; nothing is written onto them)
--------------------------------------------------------------------------------

local function Shown(region)
	if type(region) ~= "table" then
		return false
	end
	local ok, v = pcall(region.IsShown, region)
	if not ok or Secret(v) then
		return true
	end
	return v and true or false
end

local function Visible(frame)
	local ok, v = pcall(frame.IsVisible, frame)
	if not ok or Secret(v) then
		return true
	end
	return v and true or false
end

local function Size(region, default)
	local okW, w = pcall(region.GetWidth, region)
	local okH, h = pcall(region.GetHeight, region)
	w, h = okW and Num(w), okH and Num(h)
	return w or default, h or default
end

local function Level(frame)
	local ok, v = pcall(frame.GetFrameLevel, frame)
	return ok and Num(v) or 0
end

-- our frame at the game frame's strata and level (`below` under it), at its scale (or `scaleOf`'s: a widget's own)
local function Place(f, game, below, scaleOf)
	local ok, strata = pcall(game.GetFrameStrata, game)
	if ok and type(strata) == "string" and not Secret(strata) then
		f:SetFrameStrata(strata)
	end
	f:SetFrameLevel(math.max(0, Level(game) - (below or 0)))
	scaleOf = scaleOf or game
	local okA, a = pcall(scaleOf.GetEffectiveScale, scaleOf)
	local okU, u = pcall(UIParent.GetEffectiveScale, UIParent)
	a, u = okA and Num(a), okU and Num(u)
	if a and u and u > 0 and a > 0 then
		f:SetScale(a / u)
	end
end

local function Holder()
	local f = CreateFrame("Frame", nil, UIParent)
	f:EnableMouse(false)
	f:Hide()
	return f
end

--------------------------------------------------------------------------------
-- The pieces: a part of the sheet; a fill laid along a game region
--------------------------------------------------------------------------------

-- px of the piece from its top left: a .. b across, c .. d down (nil: the whole piece)
local function Rect(tex, p, a, b, c, d)
	local x0, y0, x1, y1 = p.box[1], p.box[2], p.box[3], p.box[4]
	tex:SetTexture(FILE)
	tex:SetTexCoord((x0 + (a or 0)) / SW, (b and x0 + b or x1) / SW, (y0 + (c or 0)) / SH, (d and y0 + d or y1) / SH)
end

local function Px(p)
	return p.box[3] - p.box[1], p.box[4] - p.box[2]
end

local function Whole(f, p, layer, sub)
	local t = f:CreateTexture(nil, layer, nil, sub)
	Rect(t, p)
	t:SetSize(p.w, p.h)
	return t
end

local function NewFill(f)
	return { f:CreateTexture(nil, "ARTWORK", nil, 1), f:CreateTexture(nil, "ARTWORK", nil, 1),
		f:CreateTexture(nil, "ARTWORK", nil, 1) }
end

-- a fill on `rel` (a game region: it follows its width), h units tall: its rounded end where `left` / `right`, the
-- even middle between (stretched along its length only)
local function LayFill(g, piece, rel, h, left, right)
	local pw, ph = Px(piece)
	local k = h / ph
	local a, b = piece.ends[1], piece.ends[2]
	local l, m, r = g[1], g[2], g[3]
	Rect(l, piece, 0, a)
	Rect(m, piece, a, pw - b)
	Rect(r, piece, pw - b, pw)
	l:SetSize(a * k, h)
	r:SetSize(b * k, h)
	m:SetHeight(h)
	l:ClearAllPoints()
	r:ClearAllPoints()
	m:ClearAllPoints()
	l:SetPoint("LEFT", rel, "LEFT")
	r:SetPoint("RIGHT", rel, "RIGHT")
	if left then
		m:SetPoint("LEFT", l, "RIGHT")
	else
		m:SetPoint("LEFT", rel, "LEFT")
	end
	if right then
		m:SetPoint("RIGHT", r, "LEFT")
	else
		m:SetPoint("RIGHT", rel, "RIGHT")
	end
	g.rel, g.ends = rel, (left and a * k or 0) + (right and b * k or 0)
	g.left, g.right = left, right
end

-- shown while its region is shown and wide enough for its ends (a sliver: none)
local function ShowFill(g, on)
	local w = on and g.rel and Shown(g.rel) and Size(g.rel, 0) or 0
	on = w >= 1 and w > g.ends
	g[1]:SetShown(on and g.left or false)
	g[2]:SetShown(on)
	g[3]:SetShown(on and g.right or false)
end

local function Fade(rec, host, keys)
	for _, key in ipairs(keys) do
		local r = rawget(host, key)
		if type(r) == "table" and type(r.SetAlpha) == "function" then
			Kit:Fade(r)
			rec.faded[#rec.faded + 1] = r
		end
	end
end

local function Unfade(rec)
	for i = #rec.faded, 1, -1 do
		Kit:Unfade(rec.faded[i])
		rec.faded[i] = nil
	end
end

--------------------------------------------------------------------------------
-- The capture bar and the encounter bar
--------------------------------------------------------------------------------

local function MakeCapture(rec)
	local f, w, d = rec.f, rec.widget, DATA.capture
	rec.frame = Whole(f, d, "ARTWORK", 0)
	-- (the game's fill span is the widget's middle: defaultBarInfo's 36 + 124 of its 196)
	rec.frame:SetPoint("CENTER", w, "CENTER", -d.dx, d.dy)
	local h = DATA.blue.h
	rec.fills = {}
	for i, spec in ipairs({ { "LeftBar", DATA.blue, true, false }, { "NeutralBar", DATA.grey, false, false },
		{ "RightBar", DATA.red, false, true } }) do
		local region = rawget(w, spec[1])
		if type(region) == "table" then
			local g = NewFill(f)
			LayFill(g, spec[2], region, h, spec[3], spec[4])
			rec.fills[i] = g
		end
	end
	rec.marker = Whole(f, DATA.marker, "ARTWORK", 3)
end

local function FitCapture(rec)
	for _, g in pairs(rec.fills) do
		ShowFill(g, true)
	end
	local w = rec.widget
	local neutral, spark = rawget(w, "SparkNeutral"), rawget(w, "Spark")
	local at = (Shown(neutral) and neutral) or (Shown(spark) and spark) or nil
	if at ~= rec.markerAt then
		rec.markerAt = at
		rec.marker:ClearAllPoints()
		if at then
			rec.marker:SetPoint("CENTER", at, "CENTER", 0, DATA.capture.trough / 2 + MARKER_UP)
		end
	end
	rec.marker:SetShown(at ~= nil)
end

local function MakeStatus(rec)
	local f = rec.f
	rec.bar = rawget(rec.widget, "Bar")
	rec.frame3 = { f:CreateTexture(nil, "ARTWORK", nil, 0), f:CreateTexture(nil, "ARTWORK", nil, 0),
		f:CreateTexture(nil, "ARTWORK", nil, 0) }
	rec.fill = NewFill(f)
	local d = DATA.status
	Rect(rec.frame3[1], d, 0, d.ends[1])
	local pw = Px(d)
	Rect(rec.frame3[3], d, pw - d.ends[2], pw)
end

-- the frame round the game's bar (its trough the bar's rect), its middle cropped from the painting's own middle where
-- the bar is shorter than it, stretched along its length where longer; the fill on the bar's fill texture
-- the fill for the colour the game gave the bar (its Setup's SetStatusBarColor: RED_FONT_COLOR, RARE_BLUE_COLOR,
-- BLACK_FONT_COLOR, else green), read as the game shows it
local function Tint(bar)
	local ok, r, g, b = pcall(bar.GetStatusBarColor, bar)
	r, g, b = ok and Num(r), ok and Num(g), ok and Num(b)
	if not (r and g and b) then
		return nil
	end
	if r < 0.2 and g < 0.2 and b < 0.2 then
		return "grey"
	elseif r > 0.7 and g < 0.45 and b < 0.45 then
		return "red"
	elseif b > 0.6 and r < 0.3 then
		return "blue"
	end
	return "green"
end

local function FitStatus(rec)
	local bar, d = rec.bar, DATA.status
	if type(bar) ~= "table" then
		return
	end
	local bw, bh = Size(bar, 15)
	local th = d.h - d.inset[2] - d.inset[4]
	local s = bh / th
	local pw, ph = Px(d)
	local k = d.h * s / ph                      -- units a px of the file
	local a, b = d.ends[1], d.ends[2]
	local l, m, r = rec.frame3[1], rec.frame3[2], rec.frame3[3]
	local h = d.h * s
	local dy = (d.inset[2] - d.inset[4]) / 2 * s
	l:SetSize(a * k, h)
	r:SetSize(b * k, h)
	m:SetHeight(h)
	l:ClearAllPoints()
	r:ClearAllPoints()
	m:ClearAllPoints()
	l:SetPoint("LEFT", bar, "LEFT", -d.inset[1] * s, dy)
	r:SetPoint("RIGHT", bar, "RIGHT", d.inset[3] * s, dy)
	m:SetPoint("LEFT", l, "RIGHT")
	m:SetPoint("RIGHT", r, "LEFT")
	local span = (bw + (d.inset[1] + d.inset[3]) * s) / k - a - b   -- px of the file the middle covers
	local natural = pw - a - b
	if span > 0 and span < natural then
		local from = a + (natural - span) / 2
		Rect(m, d, from, from + span)
	else
		Rect(m, d, a, pw - b)
	end
	local okT, fillTex = pcall(bar.GetStatusBarTexture, bar)
	if okT and type(fillTex) == "table" then
		rec.fillTex = fillTex
		local name = Tint(bar) or rec.tint or "green"
		rec.tint = name
		LayFill(rec.fill, DATA[name], fillTex, th * s * FILL_SHARE, true, true)
	end
	ShowFill(rec.fill, true)
end

local function Fit(rec)
	if rec.kind == CAPTURE then
		FitCapture(rec)
	else
		FitStatus(rec)
	end
end

--------------------------------------------------------------------------------
-- A widget's own show, hide, update and fades (shared handlers, hooked once when it is dressed)
--------------------------------------------------------------------------------

local function Rest(rec, shown)
	Anim:Stop(rec.f, "alpha")
	rec.f:SetAlpha(1)
	rec.f:SetShown(shown and BB.On())
end

local Widget_OnShow = Shared("OnShow on an event widget: its Book dress", function(widget)
	local rec = dressed[widget]
	if rec then
		Rest(rec, true)
	end
end, "script")

local Widget_OnHide = Shared("OnHide on an event widget: its Book dress", function(widget)
	local rec = dressed[widget]
	if rec then
		Rest(rec, false)
	end
end, "script")

-- set up again (a new value, a timer's second, a pooled frame taken for another widget of its kind)
local Widget_OnSetup = Shared("Setup on an event widget: its Book dress", function(widget)
	local rec = dressed[widget]
	if rec and BB.On() then
		Place(rec.f, rec.container, 1, rec.widget)
		Fit(rec)
	end
end)

local FadeIn_OnPlay = Shared("OnPlay on an event widget's fade in: its Book dress", function(group)
	local rec = byGroup[group]
	if rec and BB.On() and Visible(rec.widget) then
		Anim:FadeIn(rec.f, FADE)
	end
end, "script")

local FadeOut_OnPlay = Shared("OnPlay on an event widget's fade out: its Book dress", function(group)
	local rec = byGroup[group]
	if rec and BB.On() then
		Anim:FadeOut(rec.f, FADE)
	end
end, "script")

local Fade_OnStop = Shared("OnStop on an event widget's fade: its Book dress", function(group)
	local rec = byGroup[group]
	if rec then
		Rest(rec, Visible(rec.widget))
	end
end, "script")

local function HookFade(rec, group, onPlay)
	if type(group) == "table" and type(group.HookScript) == "function" then
		byGroup[group] = rec
		Perf.HookScript(group, "OnPlay", onPlay)
		Perf.HookScript(group, "OnStop", Fade_OnStop)
	end
end

local function Dress(widget, container, kind)
	local f = Holder()
	f:SetAllPoints(widget)
	local rec = { widget = widget, container = container, kind = kind, f = f, faded = {} }
	dressed[widget] = rec
	if kind == CAPTURE then
		MakeCapture(rec)
	else
		MakeStatus(rec)
	end
	hooksecurefunc(widget, "Setup", Widget_OnSetup)
	Perf.HookScript(widget, "OnShow", Widget_OnShow)
	Perf.HookScript(widget, "OnHide", Widget_OnHide)
	HookFade(rec, rawget(widget, "FadeInAnim"), FadeIn_OnPlay)
	HookFade(rec, rawget(widget, "FadeOutAnim"), FadeOut_OnPlay)
	return rec
end

-- dressed (the game's art faded, ours shown with the widget) or not (the game's art back, ours hidden)
local function Wear(rec, on)
	if on then
		if #rec.faded == 0 then
			if rec.kind == CAPTURE then
				Fade(rec, rec.widget, CAPTURE_ART)
			else
				Fade(rec, rec.bar, STATUS_ART)
				local okT, fillTex = pcall(rec.bar.GetStatusBarTexture, rec.bar)
				if okT and type(fillTex) == "table" then
					Kit:Fade(fillTex)
					rec.faded[#rec.faded + 1] = fillTex
				end
			end
		end
		Place(rec.f, rec.container, 1, rec.widget)
		Fit(rec)
		Rest(rec, Visible(rec.widget))
	else
		Unfade(rec)
		Anim:Stop(rec.f, "alpha")
		rec.f:Hide()
	end
end

--------------------------------------------------------------------------------
-- The score panel: round the top container's widgets, under them -- its corners whole, its rails and its stone the
-- painting's own, cropped from its middle to the panel's size (stretched along a side only where the panel is longer
-- than the painting)
--------------------------------------------------------------------------------

local function LayPanel(p)
	local w, h = Size(p.f, 0)
	local d = DATA.panel
	local pw, ph = Px(d)
	local c = d.corner
	local C = c / STORE
	local function Span(units, natural)
		local want = units * STORE
		if want <= 0 or want >= natural then
			return c, c + natural
		end
		local from = c + (natural - want) / 2
		return from, from + want
	end
	local xa, xb = Span(w - 2 * C, pw - 2 * c)
	local ya, yb = Span(h - 2 * C, ph - 2 * c)
	local cols = { { 0, c }, { xa, xb }, { pw - c, pw } }
	local rows = { { 0, c }, { ya, yb }, { ph - c, ph } }
	local t = p.t
	for row = 1, 3 do
		for col = 1, 3 do
			local x, y = cols[col], rows[row]
			Rect(t[(row - 1) * 3 + col], d, x[1], x[2], y[1], y[2])
		end
	end
end

local Panel_OnSizeChanged = Shared("OnSizeChanged on the score panel: its pieces", function(f)
	local p = panels[f.container]
	if p then
		LayPanel(p)
	end
end, "script")

local function Panel(container)
	local p = panels[container]
	if p then
		return p
	end
	local f = Holder()
	f.container = container
	p = { f = f, t = {} }
	for i = 1, 9 do
		p.t[i] = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	end
	local C = DATA.panel.corner / STORE
	local t = p.t
	for _, i in ipairs({ 1, 3, 7, 9 }) do
		t[i]:SetSize(C, C)
	end
	t[1]:SetPoint("TOPLEFT")
	t[3]:SetPoint("TOPRIGHT")
	t[7]:SetPoint("BOTTOMLEFT")
	t[9]:SetPoint("BOTTOMRIGHT")
	t[2]:SetPoint("TOPLEFT", t[1], "TOPRIGHT")
	t[2]:SetPoint("BOTTOMRIGHT", t[3], "BOTTOMLEFT")
	t[8]:SetPoint("TOPLEFT", t[7], "TOPRIGHT")
	t[8]:SetPoint("BOTTOMRIGHT", t[9], "BOTTOMLEFT")
	t[4]:SetPoint("TOPLEFT", t[1], "BOTTOMLEFT")
	t[4]:SetPoint("BOTTOMRIGHT", t[7], "TOPRIGHT")
	t[6]:SetPoint("TOPLEFT", t[3], "BOTTOMLEFT")
	t[6]:SetPoint("BOTTOMRIGHT", t[9], "TOPRIGHT")
	t[5]:SetPoint("TOPLEFT", t[1], "BOTTOMRIGHT")
	t[5]:SetPoint("BOTTOMRIGHT", t[9], "TOPLEFT")
	f:SetPoint("TOPLEFT", container, "TOPLEFT", -PANEL_PAD[1], PANEL_PAD[2])
	f:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", PANEL_PAD[1], -PANEL_PAD[2])
	Perf.SetScript(f, "OnSizeChanged", Panel_OnSizeChanged)
	panels[container] = p
	return p
end

-- shown while the look is on and one of the container's widgets is up
local function FitPanel(container)
	local any = false
	if BB.On() and Visible(container) then
		local frames = rawget(container, "widgetFrames")
		if type(frames) == "table" then
			for _, widget in pairs(frames) do
				if type(widget) == "table" and Shown(widget) then
					any = true
					break
				end
			end
		end
	end
	local p = panels[container]
	if not any then
		if p then
			p.f:Hide()
		end
		return
	end
	p = Panel(container)
	Place(p.f, container, 1)
	p.f:Show()
	LayPanel(p)
end

--------------------------------------------------------------------------------
-- The queue eye: the ring over the game's eye (its moving eye shows through the opening); the painted eye in place of
-- the game's still one (Eye.texture, shown by the eye's OnUpdate in static mode) while the eye is static
--------------------------------------------------------------------------------

local function MakeEye(b)
	local f = Holder()
	f:SetPoint("CENTER", b, "CENTER")
	f:SetSize(DATA.ring.w, DATA.ring.h)
	local e = { f = f, button = b }
	e.ring = Whole(f, DATA.ring, "ARTWORK", 0)
	e.ring:SetPoint("CENTER", f, "CENTER", -DATA.ring.dx, DATA.ring.dy)
	e.eye = Whole(f, DATA.eye, "ARTWORK", -1)
	e.eye:SetPoint("CENTER", f, "CENTER")
	BB.eye = e
	return e
end

-- the game's eye still (static mode: a queue waiting on you or paused) -- read off its own state
local function EyeStill(eye)
	local ok, still = pcall(eye.IsStaticMode, eye)
	return ok and still == true
end

-- the ring shown with the button while the look is on (made at its first show then)
local function FitEye()
	local b = _G.QueueStatusButton
	if type(b) ~= "table" then
		return
	end
	local e = BB.eye
	if BB.On() then
		if not e then
			if not Visible(b) then
				return
			end
			e = MakeEye(b)
		end
		local eye = rawget(b, "Eye")
		local still = type(eye) == "table" and rawget(eye, "texture")
		if not e.faded and type(still) == "table" then
			Kit:Fade(still)
			e.faded = still
		end
		-- over the eye's moving parts (their own frames, a level over the eye): the ring's band hides their edge
		local moving = type(eye) == "table" and rawget(eye, "EyeInitial")
		Place(e.f, type(moving) == "table" and moving or b, -2, b)
		e.eye:SetShown(type(eye) == "table" and EyeStill(eye) or false)
		e.f:SetShown(Visible(b))
	elseif e then
		if e.faded then
			Kit:Unfade(e.faded)
			e.faded = nil
		end
		e.f:Hide()
	end
end

local Eye_OnShowHide = Shared("OnShow / OnHide on the queue button: its Book ring", FitEye, "script")
local Eye_OnScale = Shared("SetScale on the queue button: its Book ring", function()
	if BB.eye then
		FitEye()
	end
end)

-- (hooks only at load: the button is the game's from the start)
do
	local b = _G.QueueStatusButton
	if type(b) == "table" and type(b.HookScript) == "function" then
		Perf.HookScript(b, "OnShow", Eye_OnShowHide)
		Perf.HookScript(b, "OnHide", Eye_OnShowHide)
		-- (Edit Mode's scale on the button: the ring follows)
		hooksecurefunc(b, "SetScale", Eye_OnScale)
		-- (the eye still or moving: the queue's update sets it, not every frame)
		local eye = rawget(b, "Eye")
		if type(eye) == "table" and type(eye.SetStaticMode) == "function" then
			hooksecurefunc(eye, "SetStaticMode", Eye_OnScale)
		end
	end
end

--------------------------------------------------------------------------------
-- The passes: a container laid out by the game (its bars dressed and fitted, the score panel round its widgets), and
-- the switch (every part dressed or undressed at once)
--------------------------------------------------------------------------------

local function Pass(container)
	if BB.On() then
		local frames = rawget(container, "widgetFrames")
		if type(frames) == "table" then
			for _, widget in pairs(frames) do
				if type(widget) == "table" then
					local rec = dressed[widget]
					if rec == nil then
						local kind = Num(rawget(widget, "widgetType"))
						if kind == CAPTURE or kind == STATUS then
							Wear(Dress(widget, container, kind), true)
						else
							dressed[widget] = false
						end
					elseif rec then
						if #rec.faded == 0 then
							Wear(rec, true)
						else
							Place(rec.f, container, 1, rec.widget)
							Fit(rec)
						end
					end
				end
			end
		end
	end
	if container == _G[SCORES] then
		FitPanel(container)
	end
end

local OnLayout = Shared("UpdateWidgetLayout on an event widget container: its Book dress", Pass)

function BB.Sync()
	local on = BB.On()
	for _, rec in pairs(dressed) do
		if rec then
			Wear(rec, on)
		end
	end
	for container in pairs(hooked) do
		Pass(container)
	end
	FitEye()
end

MelloUI:On("look:effects", Shared("'look:effects' on the bus: the battleground parts' Book dress", function()
	BB.Sync()
end), OWNER)

-- the containers hooked once Blizzard_UIWidgets is in (it loads before the addons: at once)
local function HookContainers()
	for _, name in ipairs(CONTAINERS) do
		local container = _G[name]
		if type(container) == "table" and type(container.UpdateWidgetLayout) == "function" and not hooked[container] then
			hooked[container] = true
			hooksecurefunc(container, "UpdateWidgetLayout", OnLayout)
		end
	end
end

HookContainers()
local EventUtil = _G.EventUtil
if not next(hooked) and type(EventUtil) == "table" and type(EventUtil.ContinueOnAddOnLoaded) == "function" then
	EventUtil.ContinueOnAddOnLoaded(ADDON, HookContainers)
end
