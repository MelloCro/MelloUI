--------------------------------------------------------------------------------
-- MelloUI's Route: the flight window. While you fly: where to, the time left,
-- the next stop, a gryphon (a wyvern for the Horde) on its way from the start
-- to the landing, and a button that asks to land at the next stop. Route >
-- Flight Window. It shows what M.flight (Route.lua) knows of the flight; that
-- calls F.Show at the take-off, the landing, an early landing and an option.
-- Made at the first flight or Edit Layout's opening, moved by a plain drag.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local CreateFrame = MelloUI.Safe.CreateFrame
local Perf = MelloUI.Perf:Scope("MelloUI_Route (Flight window)")
local Shared = Perf.Shared
local W = MelloUI.Widgets
local M = MelloUI:GetModule("Route")
if not (W and W.Panel and M and M.flight) then
	return
end
local F = M.flight
local floor, max, min = math.floor, math.max, math.min

local KEY = "flightwindow"
local ICONS = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\"
local STEED = { [0] = "Interface\\Icons\\Ability_Mount_Gryphon_01", "Interface\\Icons\\Ability_Mount_Gryphon_01",
	"Interface\\Icons\\Ability_Mount_Wyvern_01" }

local L = {
	W = 270, H = 62, PAD = 8,
	ICON = 26, LAND = 24, TIME = 58,
	LINE_Y = 13, LINE_IN = 16, LINE = 3, STEED = 20, MARK = 7,
	EVERY = 0.1,
}

local TEXT = {
	label = "Flight Window",
	next = "Next: %s",
	landing = "Landing at %s",
	soon = "soon",
	flying = "in the air",
	from = "From %s",
	request = "Land early",
	requestTip = "Lands at the next flight master on the way.",
	requested = "You land at the next stop.",
	last = "No more stops before your destination.",
	drag = "Drag to move",
}

local ui
local sample   -- Edit Layout's made-up flight while it shows

local function On()
	return M.isEnabled and M.db and M.db.flightWindow ~= false or false
end

local function Home(f)
	MelloUI:PlayPoint(f, "TOP", "TOP", 0, -110)
	return true
end

local function Flight()
	return F.active or sample
end

local function CanLand(a)
	if a == sample or a.cut or type(_G.TaxiRequestEarlyLanding) ~= "function" then
		return false
	end
	local i = F.Next(a)
	return i == nil or i < #a.stops
end

local function Marks(a)
	local n = 0
	for i = 1, a.stops and #a.stops - 1 or 0 do
		local s = a.stops[i]
		if s.at then
			n = n + 1
			local t = ui.marks[n]
			if not t then
				t = ui.f:CreateTexture(nil, "ARTWORK", nil, 3)
				t:SetSize(2, L.MARK)
				W.Paint(t, "selectedTrim", "fill")
				ui.marks[n] = t
			end
			t.at = s.at
			t:ClearAllPoints()
			t:SetPoint("CENTER", ui.track, "LEFT", ui.span * s.at / a.whole, 0)
			t:Show()
		end
	end
	for i = n + 1, #ui.marks do
		ui.marks[i]:Hide()
	end
end

local function Update()
	local a = Flight()
	if not (ui and a) then
		return
	end
	local gone = a == sample and a.gone or GetTime() - a.at
	local left = a.secs and a.secs - gone
	local clock = left and (left >= 0.5 and F.Clock(left) or W.Tr(TEXT.soon)) or F.Clock(gone)
	if ui.clock ~= clock then
		ui.clock = clock
		ui.time:SetText(clock)
	end
	local i = F.Next(a, gone)
	local stop = i and a.stops[i]
	local below, under = ""
	if a.cut then
		under = W.Tr(TEXT.landing):format(a.name)
	elseif stop and i < #a.stops then
		under = W.Tr(TEXT.next):format(stop.name)
		below = F.Clock(max(0, stop.at - gone))
	else
		under = a.zone or ""
	end
	if not left then
		below = W.Tr(TEXT.flying)
	end
	if ui.underText ~= under then
		ui.underText = under
		ui.under:SetText(under)
	end
	if ui.belowText ~= below then
		ui.belowText = below
		ui.below:SetText(below)
	end
	local share = a.whole and max(0, min(1, gone / a.whole)) or 0
	if a.cut and a.secs and a.whole then
		share = min(share, a.secs / a.whole)
	end
	local x = floor(ui.span * share * 4 + 0.5) / 4
	if ui.x ~= x then
		ui.x = x
		ui.steed:SetPoint("CENTER", ui.track, "LEFT", x, 0)
		ui.fill:SetWidth(max(0.1, x))
	end
	for _, t in ipairs(ui.marks) do
		t:SetAlpha(t.at and t.at <= gone and 0.4 or 1)
	end
	local can = a == sample or CanLand(a)
	if ui.can ~= can then
		ui.can = can
		ui.land:SetOn(can)
	end
end

local OnUpdate = Shared("OnUpdate on the flight window", function(_, elapsed)
	ui.wait = ui.wait + elapsed
	if ui.wait >= L.EVERY then
		ui.wait = 0
		Update()
	end
end, "script")

local HideTip = Shared("OnLeave on the flight window", function()
	GameTooltip:Hide()
end, "script")

local LandTip = Shared("OnEnter on the flight window's landing button", function(self)
	local a, P = Flight(), MelloUI.Look.TipPalette()
	if not a then
		return
	end
	local t, c = P.text, P.selectedTrim
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	GameTooltip:AddLine(W.Tr(TEXT.request), c[1], c[2], c[3])
	W.TipLine(GameTooltip, a.cut and TEXT.requested or (CanLand(a) or a == sample) and TEXT.requestTip or TEXT.last,
		t[1], t[2], t[3], true)
	GameTooltip:Show()
end, "script")

local LandClick = Shared("OnClick on the flight window's landing button", function(self)
	local a = F.active
	if a and CanLand(a) and pcall(_G.TaxiRequestEarlyLanding) then
		F.Early()   -- (a post-hook on it says the same: only the first counts)
		MelloUI:PlayUISound("check_on")
		if GameTooltip:IsOwned(self) then
			LandTip(self)
		end
	end
end, "script")

local WindowTip = Shared("OnEnter on the flight window", function(self)
	local a, P = Flight(), MelloUI.Look.TipPalette()
	if not a then
		return
	end
	local t, c = P.text, P.selectedTrim
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	GameTooltip:AddLine(a.name, c[1], c[2], c[3])
	if a.start then
		GameTooltip:AddLine(W.Tr(TEXT.from):format(a.start), t[1], t[2], t[3])
	end
	local gone = a == sample and a.gone or GetTime() - a.at
	for _, s in ipairs(a.stops or {}) do
		if s.at then
			local dim = s.at <= gone and 0.6 or 1
			GameTooltip:AddDoubleLine(s.name, s.at > gone and F.Clock(s.at - gone) or "",
				t[1] * dim, t[2] * dim, t[3] * dim, c[1], c[2], c[3])
		else
			GameTooltip:AddLine(s.name, t[1], t[2], t[3])
		end
	end
	W.TipLine(GameTooltip, TEXT.drag, t[1], t[2], t[3])
	GameTooltip:Show()
end, "script")

local function Line(f, font, colour, justify)
	local fs = W.Text(f, font, nil, colour)
	fs:SetJustifyH(justify)
	fs:SetWordWrap(false)
	return fs
end

local function Build()
	if ui then
		return ui
	end
	local f = CreateFrame("Frame", "MelloUIFlightWindow", UIParent)
	f:SetSize(L.W, L.H)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	W.Panel(f, { on = true, alpha = 0.92 })
	ui = { f = f, marks = {}, wait = 0, span = L.W - 2 * L.LINE_IN }

	local seat = f:CreateTexture(nil, "BORDER")
	seat:SetSize(L.ICON, L.ICON)
	seat:SetPoint("TOPLEFT", L.PAD, -L.PAD)
	W.Paint(seat, "border", "fill", 0.35)
	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetSize(L.ICON - 4, L.ICON - 4)
	icon:SetPoint("CENTER", seat, "CENTER")
	W.Icon(icon, "mark_flight", L.ICON - 4)

	local land = W.RoundIcon(f, L.LAND, ICONS .. "btn_stop")
	land:SetPoint("TOPRIGHT", -L.PAD, -L.PAD - 1)
	Perf.SetScript(land, "OnClick", LandClick)
	Perf.SetScript(land, "OnEnter", LandTip)
	Perf.SetScript(land, "OnLeave", HideTip)
	ui.land = land

	ui.time = Line(f, "MelloUIFont_GameFontNormalLarge", "text", "RIGHT")
	ui.time:SetWidth(L.TIME)
	ui.below = Line(f, "MelloUIFont_GameFontNormalSmall", "selectedTrim", "RIGHT")
	ui.below:SetWidth(L.TIME)
	ui.below:SetPoint("TOPRIGHT", ui.time, "BOTTOMRIGHT", 0, -1)
	ui.dest = Line(f, "MelloUIFont_GameFontNormal", "selectedTrim", "LEFT")
	ui.dest:SetPoint("TOPLEFT", seat, "TOPRIGHT", 7, 0)
	ui.dest:SetPoint("RIGHT", ui.time, "LEFT", -4, 0)
	ui.under = Line(f, "MelloUIFont_GameFontHighlightSmall", "mutedText", "LEFT")
	ui.under:SetPoint("TOPLEFT", ui.dest, "BOTTOMLEFT", 0, -3)
	ui.under:SetPoint("RIGHT", ui.time, "LEFT", -4, 0)

	local track = f:CreateTexture(nil, "ARTWORK", nil, 1)
	track:SetSize(ui.span, L.LINE)
	track:SetPoint("LEFT", f, "BOTTOMLEFT", L.LINE_IN, L.LINE_Y)
	W.Paint(track, "border", "fill")
	ui.track = track
	ui.fill = f:CreateTexture(nil, "ARTWORK", nil, 2)
	ui.fill:SetPoint("LEFT", track, "LEFT")
	ui.fill:SetHeight(L.LINE)
	W.Paint(ui.fill, "selectedTrim", "fill")
	for _, side in ipairs({ "LEFT", "RIGHT" }) do
		local t = f:CreateTexture(nil, "ARTWORK", nil, 3)
		t:SetSize(L.MARK + 2, L.MARK + 2)
		t:SetPoint("CENTER", track, side)
		W.Icon(t, "route_bead", L.MARK + 2)
	end
	ui.steed = W.RoundIcon(f, L.STEED, STEED[M.PlayerSide()] or STEED[0])
	ui.steed:EnableMouse(false)

	Perf.SetScript(f, "OnUpdate", OnUpdate)
	Perf.SetScript(f, "OnEnter", WindowTip)
	Perf.SetScript(f, "OnLeave", HideTip)
	MelloUI:RegisterMover(f, f, { key = KEY, anchor = "TOP", default = Home, min = 0.6, max = 2, base = 1,
		plainDrag = "always", label = TEXT.label, page = "Route", category = "quests", when = On })
	if not MelloUI:RestorePosition(KEY, f) then
		Home(f)
	end
	return ui
end

local function Sample()
	return { name = "Sentinel Hill", start = "Stormwind", zone = "Westfall", at = 0, gone = 68, secs = 144, whole = 144,
		stops = { { name = "Goldshire", at = 96 }, { name = "Sentinel Hill", at = 144 } } }
end

local held

-- the window as the flight, Edit Layout and the switch say
function F.Show()
	local want = On()
	if held ~= want then
		held = want
		local OFA = rawget(MelloUI, "OneForAll")
		if OFA then
			OFA.Hold()   -- (its own flight window aside while this one is on)
		end
	end
	sample = want and not F.active and MelloUI:EditingLayout() and (sample or Sample()) or nil
	local a = want and Flight()
	if not a then
		if ui then
			ui.f:Hide()
		end
		return
	end
	Build()
	ui.clock, ui.underText, ui.belowText, ui.x, ui.can = nil, nil, nil, nil, nil
	ui.dest:SetText(a.goal or a.name)
	local hasStops = a.stops == nil or #a.stops > 1
	ui.land:SetShown(hasStops)
	ui.time:ClearAllPoints()
	ui.time:SetPoint("TOPRIGHT", hasStops and -(L.PAD + L.LAND + 6) or -L.PAD, -L.PAD)
	Marks(a)
	Update()
	ui.f:Show()
end

MelloUI:On("editlayout", F.Show, "Route: the flight window")
MelloUI:On("module", function(name)
	if name == "Route" then
		F.Show()
	end
end, "Route: the flight window (Route on or off)")
MelloUI:On("language", F.Show, "Route: the flight window's words")
