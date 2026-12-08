--------------------------------------------------------------------------------
-- MelloUI - Minimap Kit (the painted minimap)
--
-- (onelook D7) The painted half of the minimap, split out of MinimapPanel.lua: MelloUI's minimap itself (its Width
-- and Height, the square mask, the Chat panel, the Services merge, the column under it, its lifecycle) is the core
-- module MinimapPanel. This file dresses it in the painted kit (Modules/Kit.lua) through the one dresser it registers
-- there at load (Core:SetDresser, below): while this module is on (UI Modifications' reskin and its Painted Skin,
-- UIModifications.MinimapKit) and the core minimap is, the core hands the map to it and lays its frame through it.
-- Oldschool's (MelloUI_Oldschool takes this file at the split, unchanged).
-- User's picks (kit_raw/minimap_catalog.png, 2026-09-21): R1 Z2.
--   R1  the frame → the portrait ring sized from the map's opening x 0.75
--       (user: a quarter smaller, the map untouched), its rim over the map's
--       edge, on a holder one level above the map; the band, its text, the
--       tracking button and the indicators raised above the ring
--   Z2  the zone band → the title plate, as the band's own regions (under
--       its text), standing on the ring's top rim as a title on a rail
--   the tracking button's round plate → the round rim; zoom in / out → the
--   kit's plus / minus. The calendar, mail, crafting-order, landing-page and
--   day / night dial pictures, the compass letters and MelloUI's Services bar
--   stay the game's.
-- The square map's painted borders (Square Border, the core's values): the window frame with its gem corners and the
-- single rail (a kit rail family laid as a nine-slice, LayRails), the heavy backdrop frames with red or iron gems (a
-- picture cut into eight, LayPicture), and the border library's rims (Kit:NewBorder, laid by the core): each only
-- while this skin dresses the map -- without it the core falls back to its Chat panel (the user's pick 1C). The zone
-- band rides the frame's top rail as every window's title plate does (BandOnRail: the red plate, its caps' gems on
-- the frame's top corners, the tracking button and the calendar on its two caps). (2.1.116) The Cartographer's chart
-- (Square Border "Chart frame", the user's pick D): one picture cut by the client round the map, with its parchment or
-- without, the game's buttons under brass ones on its caps and Services' row on its rail (the chart's section below).
-- Covers the Dark Mode group "minimap" (Kit:Cover): Services' kit rims and box follow it.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI.Kit
local ScreenRect = MelloUI.Safe.ScreenRect
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local pieceOf = MelloUI.Kept.pieceOf

-- the core minimap, and what it lends its dresser (MinimapPanel's M.Lay); an older MinimapPanel.lua has neither
local Core = MelloUI:GetModule("MinimapPanel")
if not (Core and Core.SetDresser and Core.Lay) then
	return
end
local L = Core.Lay
local Shade = L.Shade

local CORNER = 40            -- piece px: a backdrop frame's corner square (as ActionBarPanel's)
-- the cap gem, as Kit:TitleOnRail's (tabs/top caps: the gem's centre from the outer end)
local CAP_GEM_X = 48

local M = MelloUI:RegisterModule("MinimapKit", {
	title = "Minimap Kit",
	desc = "The minimap dressed in the painted kit: the ring round the map (or the square map's painted border), the zone plate, the tracking button's rim and the zoom buttons.",
	window = { label = "Minimap", desc = "The minimap's ring, zone band and buttons in the painted art.", tab = "HUD" },
	enabledByDefault = true,
})

local skin = nil
local dressed = false

-- a heavy frame's eight parts (Kit:CutNine's), each with the same cut of the
-- frame's shadow (piece px; its reach past the picture's outer sides only),
-- once: CutNine cuts them again at every lay. `corner`: the piece's cut (a
-- border library style's own, 0.19.8; the backdrop frames' CORNER else)
local cutDone = false
local function ShadeCut(parts, piece, corner)
	local p = Kit:Piece(piece)
	if cutDone or not (p and p.w and p.h) then
		return
	end
	cutDone = true
	local c, w, h = corner or CORNER, p.w, p.h
	local cuts = { tl = { 0, c, 0, c }, tr = { w - c, w, 0, c }, bl = { 0, c, h - c, h }, br = { w - c, w, h - c, h },
		t = { c, w - c, 0, c }, b = { c, w - c, h - c, h }, l = { 0, c, c, h - c }, r = { w - c, w, c, h - c } }
	for key, cut in pairs(cuts) do
		Shade.Add(parts[key], { cut = cut })
	end
end

local function Replace(region, opts)
	if not region then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Minimap: no kit piece mapped for %s", tostring(key))
		end
		return nil
	end
	skin.reps[#skin.reps + 1] = rep
	if dressed then
		rep:Enable()
	end
	return rep
end

local function Build()
	if skin then
		return
	end
	skin = { reps = {} }
	local cluster = MinimapCluster
	local map = Minimap
	if not (cluster and map) then
		return
	end
	-- the ring (R1): the frame and its rotated-mode pointer / underlay faded,
	-- the ring on a holder at the cluster's level with its opening on the map
	-- the ring one level above the map (its rim lies over the map's edge at
	-- 0.75); the band, its text, the tracking button and the indicators are
	-- raised one level above the ring (they overlap its top), their game
	-- levels put back on disable. Every level here is kept as an OFFSET from
	-- the map's (user, 2026-09-26: the column and the Quest Tracker took
	-- turns on top): the cluster is toplevel, a click in it lifts the whole
	-- tree, and a level saved as a number put the band and its buttons back
	-- under the lifted map on the next re-skin.
	local ringLevel = map:GetFrameLevel() + 1
	if MinimapCompassTexture then
		local rep = Replace(MinimapCompassTexture, { as = "UI-HUD-Minimap-Frame", parent = cluster, rect = map, level = ringLevel - cluster:GetFrameLevel(),
			alsoFade = { MinimapCompassTextureUnderlay } })
		skin.ring = rep
		Shade.Add(rep, Shade.DRAWN)   -- (hidden with its holder: the square shape)
		if rep then
			local raised = {}
			for _, key in ipairs({ "BorderTop", "ZoneTextButton", "Tracking", "IndicatorFrame" }) do
				local f = cluster[key]
				if f then
					raised[#raised + 1] = { frame = f, offset = f:GetFrameLevel() - map:GetFrameLevel() }
				end
			end
			if GameTimeFrame then
				raised[#raised + 1] = { frame = GameTimeFrame, offset = GameTimeFrame:GetFrameLevel() - map:GetFrameLevel() }
			end
			rep.onEnable = function()
				local base = map:GetFrameLevel()
				for _, entry in ipairs(raised) do
					entry.frame:SetFrameLevel(base + math.max(2, entry.offset))
				end
			end
			rep.onDisable = function()
				local base = map:GetFrameLevel()
				for _, entry in ipairs(raised) do
					entry.frame:SetFrameLevel(math.max(0, base + entry.offset))
				end
			end
			if dressed then
				rep.onEnable()
			end
		end
	end
	-- the zone band (Z2): the nine-slice's textures faded, the plate as regions (client 70425: the zone button's
	-- own art -- the core's Band)
	local band = Core.Lay.Band()
	if band then
		local first, extra = nil, {}
		for _, region in ipairs({ band:GetRegions() }) do
			if region:GetObjectType() == "Texture" and not pieceOf[region] then
				if first then
					extra[#extra + 1] = region
				else
					first = region
				end
			end
		end
		if first then
			local rep = Replace(first, { as = "MinimapZoneBand", rect = band, alsoFade = extra })
			skin.band = rep
			Shade.Add(rep)
			-- (no drag handle of its own: the minimap cluster is moved on its
			-- plate in Edit Layout, which covers the whole cluster)
			-- the zone text centred on the plate (user, 2026-09-21); the game's
			-- anchor (LEFT-justified in its button) put back on disable
			local text = MinimapZoneText
			if rep and text then
				local saved = { justify = text:GetJustifyH() }
				for i = 1, text:GetNumPoints() do
					saved[i] = { text:GetPoint(i) }
				end
				local enable = rep.onEnable
				rep.onEnable = function(...)
					if enable then
						enable(...)
					end
					text:ClearAllPoints()
					text:SetPoint("CENTER", band, "CENTER", 0, 0)
					text:SetJustifyH("CENTER")
					Kit:TitleFont(text, true)
				end
				rep.onDisable = function()
					Kit:TitleFont(text, false)
					text:ClearAllPoints()
					for _, pt in ipairs(saved) do
						if type(pt) == "table" then
							text:SetPoint(unpack(pt))
						end
					end
					text:SetJustifyH(saved.justify or "LEFT")
				end
				if dressed then
					rep.onEnable()
				end
			end
		end
	end
	-- the tracking button's plate, the zoom buttons (kept: the chart hides them under its brass buttons)
	local tracking = cluster.Tracking
	if tracking and tracking.Background then
		-- (its rim drawn square to the button's plate, not at its kitScale)
		skin.trackRim = Replace(tracking.Background, { as = "ui-hud-minimap-button" })
		Shade.Add(skin.trackRim, Shade.DRAWN)
	end
	for _, entry in ipairs({ { map.ZoomIn, "ui-hud-minimap-zoom-in", "zoomIn" }, { map.ZoomOut, "ui-hud-minimap-zoom-out", "zoomOut" } }) do
		local button, key = entry[1], entry[2]
		if button and button.GetNormalTexture and button:GetNormalTexture() then
			skin[entry[3]] = Replace(button:GetNormalTexture(), { as = key, button = button,
				alsoFade = { button:GetPushedTexture(), button:GetHighlightTexture(), button:GetDisabledTexture() } })
		end
	end
end

-- How far a rail family's rails reach inward from their outer edge (the
-- opaque part's inner edge), per side (l, r, t, b), at `sc`
local function RailDepths(prefix, sc)
	local function Depth(name, inner)
		local p = Kit:Piece(name)
		if not (p and p.box) then
			return 0
		end
		local d = inner == "r" and p.box[3] or inner == "l" and (p.w - p.box[1]) or inner == "b" and p.box[4] or (p.h - p.box[2])
		return d * sc
	end
	return Depth(prefix .. "_l", "r"), Depth(prefix .. "_r", "l"), Depth(prefix .. "_t", "b"), Depth(prefix .. "_b", "t")
end

-- How far a rail family's bottom gem corners paint below the frame, in the
-- frame's units at `sc` (Kit:NineSlice sets each gem's canvas its overhang
-- past the frame's corner; the clear rows under its box give some of it
-- back): 0 without gem corners
local function GemReach(prefix, sc)
	local reach = 0
	for i = 1, 2 do
		local p = Kit:Piece(prefix .. (i == 1 and "_gem_bl" or "_gem_br"))
		if p and p.overhang and p.box and p.h then
			reach = math.max(reach, p.overhang - (p.h - p.box[4]))
		end
	end
	return reach * sc
end

--------------------------------------------------------------------------------
-- The dresser: what the core asks of the painted skin (MinimapPanel.lua's Dress and LaySquare). `on`: this module's
-- switch; the core dresses while it and itself are on (Dress.Sync) and hands back what it holds on the game's
-- regions first (the zone band's art and name, the game's ring), so the fades here record the game's own.
--------------------------------------------------------------------------------
local Dresser = { module = "MinimapKit", on = false }

--------------------------------------------------------------------------------
-- (2.1.116) The Cartographer's chart: the square map's Square Border "Chart frame" (the user's pick D, 2026-12-05: "I
-- like D, however, there has to be a option for With Parchment and Without it, and make sure that all current and
-- Future Services fit into it"; docs/plans/minimap-oldschool.md). ONE texture round the map, cut and repeated by the
-- client at whatever size Edit Mode gives the map (Media/Minimap/chart_p / chart_s, their numbers in
-- Media/MinimapChart.lua: Tools/make_minimap_chart.py): with its parchment margin (Oldschool > Parchment > Minimap, on
-- by default) or the plain stone with the crimson banner. The game's own buttons stand on its brass caps, each under
-- its brass button (a texture of the button's own over its faded art, its rest / lit / pressed states followed): the
-- tracking button top left, the calendar's sundial top right, the mail on the foot's left cap, zoom out on its right
-- cap and zoom in above it; their places, scales, levels and hit areas kept to give back (ChartOff). The zone name on
-- the label, the clock in the time box, the line under the map (the coordinates, Route's distance) on the foot, in
-- dark ink on the parchment. The game's day / night dial is faded: the sundial takes its place (the sketch the user
-- OK'd). Services' row lies on the chart's rail under it, a slot per button, nine to a row and as many rows as it
-- needs (Services lays it from ChartServices; the rail and slots are drawn here).
--------------------------------------------------------------------------------
local CHART = ns.MinimapChartData   -- (Media/MinimapChart.lua; nil in an install without it: no chart)
local Num = MelloUI.Safe.Number
local Perf = MelloUI.Perf:Scope("MinimapKit")
local Chart = {
	DIR = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Minimap\\",
	TILED = (Enum and Enum.UITextureSliceMode and Enum.UITextureSliceMode.Tiled) or 1,
	PER_ROW = 9,   -- Services' slots a row on the rail: more services, more rows
	-- the zoom buttons: the game's key, the brass button's kind, the cap's spot
	ZOOMS = { { "ZoomOut", "zoomOut", "br" }, { "ZoomIn", "zoomIn", "zin" } },
	STATES = { "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" },
	laid = false,    -- the frame laid round the map now
	look = nil,      -- the look laid: "p" with the parchment, "s" without
	cut = nil,       -- the look the frame's texture is cut for
	sliced = nil,    -- whether this client cuts a texture (known at the first piece)
	taken = {},      -- [game frame] = its points, scale, level (from the map's) as the chart found them
	insets = {},     -- [game button] = its hit insets as the chart found them
	faded = {},      -- [game region] = true: faded by the chart (what the kit's pieces faded stays theirs)
	inked = {},      -- [font string] = true: in ink on the parchment
	covers = {},     -- [game button] = its brass button { tex, col, atlas, on }
	slots = setmetatable({}, { __mode = "k" }),   -- [Services button] = its slot { tex, atlas, on }
	hooked = setmetatable({}, { __mode = "k" }),  -- [button] = true: its states followed
	services = {},   -- what Services lays its row by (ChartServices): one table
}

-- (2.1.117) the Book frame: the chart's third look, "g" (its part is below, after the chart's own pieces)
local Gild = {
	EDGE = 1,                       -- px of the file: the map reaches this far under the opening's line
	-- a ring across, of the frame's width: the corners'; zoom's and the mail's. The concept's own are 0.123 and 0.055
	-- of ITS frame (a corner ring 1.05 of its top band, which is lower than this painting's: 0.135 here); the user,
	-- 2026-12-08, of the buttons at those shares round a 268 wide map: "The buttons are too small on the edges of the
	-- map" -- so a size up from the concept's.
	BIG = 0.145, SMALL = 0.068,
	CORNER_X = 0.0314,              -- a corner ring's middle in from the frame's outer edge (the concept's)
	SERVICE = 0.68,                 -- Services' own picture across, of its ring (a kind ChatGPT painted no button for)
	COIN = 0.94,                    -- a Services ring across, of the plate's inside
	-- the concept's rail: its first ring's middle in from the frame's edge, and from one ring's middle to the next
	RAIL_FIRST = 0.1174, RAIL_STEP = 0.1093,
	-- zoom, as the concept places it by the map: a ring's edge in from the map's right edge, the two rings' middles
	-- down from the map's upper edge
	ZOOM_GAP = 0.012, ZOOM_IN = 0.0765, ZOOM_OUT = 0.171,
	MAIL_UP = 0.053,                -- the mail: up from the map's lower edge
	LINE_UP = 8,                    -- the line over the map's lower edge (coordinates, Route's distance): units up
	LABEL_PAD = 4,                  -- the zone name in from the label's ends, units
	OFF = 0.5,                      -- a glyph's alpha while its service is switched off
	-- a button: ChatGPT's button WHOLE (ring, stone and glyph one picture: Kit.BookHud's Button) and the size it
	-- takes -- the concept's own, and the mail's of its second sheet
	KINDS = { track = { button = "b_magnifier", size = "big" }, clock = { button = "b_compass", size = "big" },
		zoomIn = { button = "b_plus", size = "small" }, zoomOut = { button = "b_minus", size = "small" },
		mail = { button = "b_envelope", size = "small" } },
	-- Services' groups and kinds: the concept's own button for each one its rail shows, the second sheet's for the
	-- rest (horn, envelope, bed, gavel, chest, tongs, helmet); a kind with neither keeps Services' picture in a ring
	BUTTONS = { travel = "b_wing", trade = "b_pouch", repair = "b_anvil", trainers = "b_book", stable = "b_horseshoe",
		looks = "b_mirror", errands = "b_scroll", addons = "b_gear", call = "b_horn",
		flight = "b_wing", classtrainer = "b_book", barber = "b_mirror", mailbox = "b_envelope", innkeeper = "b_bed",
		auction = "b_gavel", banker = "b_chest", proftrainer = "b_tongs", transmog = "b_helmet" },
	-- the frame's measures round the map laid last (Gild.Measure), in the frame's units
	d = { ink = true, open = {}, label = {}, time = {}, line = {},
		spots = { { "tl", "TOPLEFT" }, { "tr", "TOPRIGHT" }, { "zin", "TOPRIGHT" }, { "br", "TOPRIGHT" },
			{ "bl", "BOTTOMRIGHT" } } },
	plates = {},   -- Services' plate, a texture a row
}

-- the look the parchment switch asks for
local function ChartLook()
	return (Kit.ParchmentOn and Kit:ParchmentOn("minimap")) and "p" or "s"
end

-- a region's effective scale when it reads plainly and is above 0
function Chart.Scale(r)
	local ok, s = pcall(r.GetEffectiveScale, r)
	s = ok and Num(s) or nil
	return (s and s > 0) and s or nil
end

-- `f`'s units in `r`'s (1 when either cannot be read)
function Chart.Units(f, r)
	local fs, rs = Chart.Scale(f), Chart.Scale(r)
	return (fs and rs) and fs / rs or 1
end

-- a region's size when it reads plainly (`w`, `h` else)
function Chart.Size(r, w, h)
	local ok, rw, rh = pcall(r.GetSize, r)
	rw, rh = ok and Num(rw) or nil, ok and Num(rh) or nil
	return (rw and rw > 0) and rw or w, (rh and rh > 0) and rh or h
end

-- one chart piece on `tex`: its file, cut and repeated by the client at the piece's own scale (a client without the
-- calls shows it whole)
function Chart.Cut(tex, piece)
	tex:SetTexture(Chart.DIR .. piece.file)
	tex:SetTexCoord(0, piece.u, 0, piece.v)
	if Chart.sliced == nil then
		Chart.sliced = (tex.SetTextureSliceMargins and tex.SetTextureSliceMode and tex.SetScale) and true or false
	end
	if Chart.sliced then
		local m = piece.margins
		tex:SetTextureSliceMargins(m[1], m[2], m[3], m[4])
		tex:SetTextureSliceMode(Chart.TILED)
		tex:SetScale(piece.scale)
	end
end

-- a game region faded under the chart's art, unless the kit's pieces faded it already (theirs to give back)
function Chart.Fade(region)
	if region and not Kit.faded[region] then
		Kit:Fade(region)
		Chart.faded[region] = true
	end
end

-- a game frame the chart places (the mail's row, the zoom buttons, their hit area), as the chart found it: once
function Chart.Take(frame)
	if Chart.taken[frame] then
		return
	end
	local t = { scale = frame:GetScale(), offset = frame:GetFrameLevel() - Minimap:GetFrameLevel(), points = {} }
	for i = 1, frame:GetNumPoints() do
		t.points[i] = { frame:GetPoint(i) }
	end
	Chart.taken[frame] = t
end

function Chart.Give(frame)
	local t = Chart.taken[frame]
	if not t then
		return
	end
	Chart.taken[frame] = nil
	if #t.points > 0 then
		frame:ClearAllPoints()
		for _, pt in ipairs(t.points) do
			frame:SetPoint(unpack(pt))
		end
	end
	frame:SetScale(t.scale)
	frame:SetFrameLevel(math.max(0, Minimap:GetFrameLevel() + t.offset))
end

-- `frame` scaled so `w` of its own units (its button's width) shows the brass button's body in `f`'s units (the
-- same scale again at the next lay: the factor is read from what it shows now)
function Chart.ToBody(frame, w, f, body)
	local fs, rs = Chart.Scale(f), Chart.Scale(frame)
	if fs and rs and w and w > 0 then
		frame:SetScale(frame:GetScale() * (body or CHART.buttons.body) * fs / (w * rs))
	end
end

-- a button's body in the look laid: the chart's brass button, or the Book frame's ring (`big`: a corner's)
function Chart.Body(big)
	if Chart.look == "g" then
		return big and Gild.d.big or Gild.d.small
	end
	return CHART.buttons.body
end

-- the numbers of the look laid
function Chart.D()
	if Chart.look == "g" then
		return Gild.d
	end
	return CHART[Chart.look or "p"]
end

-- a cover's or a slot's pictures shown or hidden: the chart's brass, or the Book frame's button (c.g)
function Chart.Show(c, on)
	on = on and true or false
	if c.tex then
		c.tex:SetShown(on and not c.g)
	end
	if c.ring then
		c.ring:SetShown(on and c.g or false)
		if c.round and c.round ~= c.ring then
			c.round:SetShown(false)   -- (a Services slot under a whole button: its plain ring stays away)
		end
	end
end

-- over the chart frame's art
function Chart.Raise(frame, f)
	if frame:GetFrameLevel() <= f:GetFrameLevel() + 1 then
		frame:SetFrameLevel(f:GetFrameLevel() + 2)
	end
end

-- `host`'s hit area grown to a square `side` of its own units round its middle: the whole brass button takes the click
function Chart.Reach(host, side)
	if not (host.SetHitRectInsets and host.GetHitRectInsets) then
		return
	end
	if not Chart.insets[host] then
		Chart.insets[host] = { host:GetHitRectInsets() }
	end
	local w, h = Chart.Size(host, side, side)
	local x, y = math.min(0, -(side - w) / 2), math.min(0, -(side - h) / 2)
	host:SetHitRectInsets(x, x, y, y)
end

-- a brass button's or a slot's picture: the state's cell (rest, lit, pressed), dimmed while its button is off
function Chart.State(c, state)
	if c.g then
		c.ring:State(state == "lit", state == "pressed")
		return
	end
	local a = c.atlas
	local i = (state == "lit" and 1) or (state == "pressed" and 2) or 0
	local col, row = c.col, i
	if not col then
		col, row = i, 0   -- (a slot: its states side by side)
	end
	c.tex:SetTexCoord(col * a.cell / a.w, (col + 1) * a.cell / a.w, row * a.cell / a.h, (row + 1) * a.cell / a.h)
end

local function CoverOf(b)
	local c = Chart.covers[b] or Chart.slots[b]
	return (c and c.on) and c or nil
end

local Cover_OnEnter = Perf.Shared("OnEnter on the chart's buttons", function(self)
	local c = CoverOf(self)
	if c then
		Chart.State(c, "lit")
	end
end)
local Cover_OnLeave = Perf.Shared("OnLeave on the chart's buttons", function(self)
	local c = CoverOf(self)
	if c then
		Chart.State(c, "rest")
	end
end)
local Cover_OnDown = Perf.Shared("OnMouseDown on the chart's buttons", function(self)
	local c = CoverOf(self)
	if c and not (self.IsEnabled and not self:IsEnabled()) then
		Chart.State(c, "pressed")
	end
end)
local Cover_OnUp = Perf.Shared("OnMouseUp on the chart's buttons", function(self)
	local c = CoverOf(self)
	if c then
		Chart.State(c, self:IsMouseOver() and "lit" or "rest")
	end
end)
-- (the zoom buttons at their ends: dimmed as the game's own disabled art is)
local Cover_Enabled = Perf.Shared("the chart's buttons switched", function(self)
	local c = CoverOf(self)
	if c and self.IsEnabled then
		local off = not self:IsEnabled()
		if c.tex then
			c.tex:SetDesaturated(off)
		end
		if c.ring then
			if c.ring.Desaturate then
				c.ring:Desaturate(off)   -- (a whole button: its light too)
			else
				c.ring.tex:SetDesaturated(off)
			end
		end
	end
end)

-- (a cover on the chart's layer: shown while its button is, as one on the button itself is)
local Cover_Shown = Perf.Shared("the chart's zoom buttons shown", function(self)
	local c = Chart.covers[self]
	if c and c.layer then
		Chart.Show(c, c.on and self:IsVisible())
	end
end)

-- a button's states followed (once): lit under the mouse, pressed while held, rest when it hides
function Chart.Follow(b)
	if Chart.hooked[b] then
		return
	end
	Chart.hooked[b] = true
	Perf.HookScript(b, "OnEnter", Cover_OnEnter)
	Perf.HookScript(b, "OnLeave", Cover_OnLeave)
	Perf.HookScript(b, "OnHide", Cover_OnLeave)
	if b.IsEnabled then
		Perf.HookScript(b, "OnMouseDown", Cover_OnDown)
		Perf.HookScript(b, "OnMouseUp", Cover_OnUp)
		for _, method in ipairs({ "Enable", "Disable", "SetEnabled" }) do
			if b[method] then
				Perf.hooksecurefunc(b, method, Cover_Enabled)
			end
		end
	end
end

-- `host`'s brass button `kind` (CHART.buttons.kinds), a texture of its own under its art (faded), over its middle at
-- the chart's size (in `f`'s units); on `layer` (the chart's, over its art) for a host whose level follows the map's
-- (Chart.Layer), shown while the host is
function Chart.Cover(host, kind, f, layer)
	local c = Chart.covers[host]
	local B = CHART.buttons
	if not c then
		c = { kind = kind, layer = layer }
		Chart.covers[host] = c
		Chart.Follow(host)
		if layer then
			Perf.HookScript(host, "OnShow", Cover_Shown)
			Perf.HookScript(host, "OnHide", Cover_Shown)
		end
	end
	c.g = Chart.look == "g"
	if c.g then
		Gild.Cover(c, host, f)   -- (2.1.117: the Book frame's ring under its glyph)
	else
		if not c.tex then
			local col = 0
			for i, k in ipairs(B.kinds) do
				if k == kind then
					col = i - 1
				end
			end
			local tex = (layer or host):CreateTexture(nil, layer and "ARTWORK" or "BORDER", nil, 0)
			tex:SetTexture(Chart.DIR .. B.file)
			tex:SetPoint("CENTER", host, "CENTER", 0, 0)
			Kit:RegisterTexture(tex)   -- (the kit's shade, as the art round it)
			c.tex, c.col, c.atlas = tex, col, B
		end
		local size = B.size * Chart.Units(f, c.layer or host)
		c.tex:SetSize(size, size)
	end
	c.on = true
	Chart.Show(c, not c.layer or host:IsVisible())
	Chart.State(c, host:IsMouseOver() and "lit" or "rest")
	Cover_Enabled(host)
end

-- the cap spots: where the brass buttons' middles stand on the frame (regions of it that draw nothing)
function Chart.Spots(f, d)
	local s = Chart.spots
	if not s then
		s = {}
		for _, key in ipairs({ "tl", "tr", "bl", "br", "zin" }) do
			s[key] = f:CreateTexture(nil, "BACKGROUND")
			s[key]:SetSize(1, 1)
		end
		Chart.spots = s
	end
	local over = d.spots   -- (the Book frame's: measured with it, Gild.Measure)
	if not over then
		local top, foot = d.caps.top, d.caps.foot
		over = { { "tl", "TOPLEFT", top[1], -top[2] }, { "tr", "TOPRIGHT", -top[1], -top[2] },
			{ "bl", "BOTTOMLEFT", foot[1], foot[2] }, { "br", "BOTTOMRIGHT", -foot[1], foot[2] },
			{ "zin", "BOTTOMRIGHT", -foot[1], foot[2] + CHART.buttons.body + 2 } }
	end
	for _, e in ipairs(over) do
		s[e[1]]:ClearAllPoints()
		s[e[1]]:SetPoint("CENTER", f, e[2], e[3], e[4])
	end
end

-- a text in ink on the parchment (its own colour, the game's or its owner's, followed and inked: QuestInk), or as
-- it was again
function Chart.Ink(fs, on)
	local QI = MelloUI.QuestInk
	if not (fs and QI) then
		return
	end
	if on then
		QI.WatchColour(fs)
		QI.Ink(fs, "auto")
		Chart.inked[fs] = true
	elseif Chart.inked[fs] then
		Chart.inked[fs] = nil
		QI.Plain(fs)
		fs:SetTextColor(QI.GameColour(fs))
	end
end

-- a game button's own pictures faded under its brass cover: the state textures (Normal / Pushed / Highlight) and, in
-- this client, Camelot's StateTexture and its ADD light AddTexture (MiniMapTrackingButtonMixin / GameTimeFrameMixin
-- OnButtonStateChanged: the game's state art the user saw over the covers, 2026-12-05: "remove the default ones and make
-- the concept buttons the actual buttons"); the cover's own states stand for them. The calendar's invite marks stay
function Chart.FadeArt(button)
	for i = 1, 3 do
		local get = button[Chart.STATES[i]]
		Chart.Fade(get and get(button))
	end
	Chart.Fade(button.StateTexture)
	Chart.Fade(button.AddTexture)
end

-- the calendar's own pictures faded under its sundial (again for the day's new ones: GameTimeFrame_SetDate)
function Chart.FadeClock()
	local clock = _G.GameTimeFrame
	if Chart.laid and clock then
		Chart.FadeArt(clock)
	end
end

-- the mail on the foot's left cap: its row (the game's IndicatorFrame, the mail first in it) placed so the mail's
-- middle is the cap's (again when the game places the row: MiniMapIndicatorFrame_UpdatePosition)
function Chart.PlaceMail()
	local ind = MinimapCluster and MinimapCluster.IndicatorFrame
	local spot = Chart.spots and Chart.spots.bl
	if not (Chart.laid and ind and spot and Chart.taken[ind]) then
		return
	end
	local mw, mh = Chart.Size(ind.MailFrame or ind, 20, 15)
	local iw = L.PlainWidth(ind, mw)
	ind:ClearAllPoints()
	ind:SetPoint("TOPRIGHT", spot, "CENTER", iw - mw / 2, mh / 2)
end

-- the game's calls that place what the chart holds (once)
function Chart.Hooks()
	if Chart.hooksDone then
		return
	end
	Chart.hooksDone = true
	if type(_G.MiniMapIndicatorFrame_UpdatePosition) == "function" then
		Perf.hooksecurefunc("MiniMapIndicatorFrame_UpdatePosition", Chart.PlaceMail)
	end
	if type(_G.GameTimeFrame_SetDate) == "function" then
		Perf.hooksecurefunc("GameTimeFrame_SetDate", Chart.FadeClock)
	end
	Perf.HookScript(Minimap, "OnLeave", Chart.KeepZoom)
end

function Chart.Mail(f)
	local ind = MinimapCluster.IndicatorFrame
	local mail = ind and ind.MailFrame
	if not mail then
		return
	end
	local mw = L.PlainWidth(mail, 20)
	Chart.Take(ind)
	Chart.Raise(ind, f)
	Chart.ToBody(ind, mw, f, Chart.Body(false))
	Chart.PlaceMail()
	Chart.Fade(mail.MailIcon)
	Chart.Reach(mail, mw)
	Chart.Cover(mail, "mail", f)
end

-- the chart's layer over its art: the zoom buttons' brass stands on it. The game's zoom buttons are the map's children,
-- their level moving with the map's while the chart's frame keeps its own: in the user's game they drew under the
-- frame's rail (2026-12-05: "they are currently behind the minimap"). They still take the click (the frame and the
-- layer take no mouse)
function Chart.Layer(f)
	local layer = Chart.layer
	if not layer then
		layer = CreateFrame("Frame", nil, f)
		layer:EnableMouse(false)
		layer:SetAllPoints(f)
		Chart.layer = layer
	end
	layer:SetFrameLevel(f:GetFrameLevel() + 3)
	layer:Show()
	return layer
end

-- the zoom buttons shown while the chart is laid: the game hides them as the mouse leaves the map
-- (MinimapMixin:OnLeave; the user, 2026-12-05: "Make the minimap zoom buttons always visible")
function Chart.KeepZoom()
	if not Chart.laid then
		return
	end
	for _, z in ipairs(Chart.ZOOMS) do
		local button = Minimap[z[1]]
		if button and not button:IsShown() then
			button:Show()
		end
	end
end

-- zoom out on the foot's right cap, zoom in above it, always shown (Chart.KeepZoom), their brass on the chart's layer;
-- their hit area over both and the map's corner
function Chart.Zoom(f)
	local layer = Chart.Layer(f)
	for _, z in ipairs(Chart.ZOOMS) do
		local button = Minimap[z[1]]
		if button then
			local w = L.PlainWidth(button, 17)
			Chart.Take(button)
			button:ClearAllPoints()
			button:SetPoint("CENTER", Chart.spots[z[3]], "CENTER", 0, 0)
			Chart.Raise(button, f)
			Chart.ToBody(button, w, f, Chart.Body(false))
			for _, get in ipairs(Chart.STATES) do
				Chart.Fade(button[get] and button[get](button))
			end
			Chart.Reach(button, w)
			button:Show()
			Chart.Cover(button, z[2], f, layer)
		end
	end
	local hit = Minimap.ZoomHitArea
	if hit then
		Chart.Take(hit)
		local r = (Chart.Body(false) / 2 + 2) * Chart.Units(f, hit)
		hit:ClearAllPoints()
		hit:SetPoint("TOPLEFT", Chart.spots.zin, "CENTER", -r, r)
		hit:SetPoint("BOTTOMRIGHT", Chart.spots.br, "CENTER", r, -r)
	end
end

-- the zone band on the chart's label, the tracking button and the calendar on the top caps, the clock in the time box
-- (BandOnRail while the chart is laid: the core's PlaceBand saved and scaled these to the frame) -> false when the
-- frame's width cannot be read plainly
function Chart.Band(f)
	local d = Chart.D()
	local band = Core.Lay.Band()
	local fw = L.PlainWidth(f, nil)
	if not (d and band and fw) then
		return false
	end
	Dresser:PlateShown(false)
	local lw = math.max(20, fw - d.label.l - d.label.r)
	band:ClearAllPoints()
	band:SetPoint("CENTER", f, "TOPLEFT", d.label.l + lw / 2, -d.label.y)
	band:SetWidth(lw)
	local text = MinimapZoneText
	if text then
		text:ClearAllPoints()
		text:SetPoint("CENTER", band, "CENTER", 0, 0)
		text:SetJustifyH("CENTER")
		text:SetWidth(lw)
		Chart.Ink(text, d.ink)
	end
	local tracking = MinimapCluster.Tracking
	if tracking then
		local w = L.PlainWidth(tracking, 17)
		tracking:ClearAllPoints()
		tracking:SetPoint("CENTER", Chart.spots.tl, "CENTER", 0, 0)
		Chart.Raise(tracking, f)
		Chart.ToBody(tracking, w, f, Chart.Body(true))
		local button = tracking.Button
		if button then
			Chart.FadeArt(button)
			Chart.Reach(button, w)
			Chart.Cover(button, "track", f)
		end
	end
	local clock = _G.GameTimeFrame
	if clock then
		local w = L.PlainWidth(clock, 19)
		clock:ClearAllPoints()
		clock:SetPoint("CENTER", Chart.spots.tr, "CENTER", 0, 0)
		Chart.Raise(clock, f)
		Chart.ToBody(clock, w, f, Chart.Body(true))
		Chart.FadeClock()
		Chart.Reach(clock, w)
		Chart.Cover(clock, "clock", f)
	end
	-- (the ticker stands 3 right and 1 up of its button's middle: TimeManagerClockButton)
	local timeButton = _G.TimeManagerClockButton
	if timeButton then
		timeButton:ClearAllPoints()
		timeButton:SetPoint("CENTER", f, "TOPRIGHT", -d.time.x - 3, -d.time.y - 1)
		Chart.Raise(timeButton, f)
		Chart.Ink(_G.TimeManagerClockTicker, d.ink)
	end
	return true
end

-- Services' rail under the frame (a texture of the bar's own, under its buttons; the Book frame's plate: Gild.Rail)
function Chart.Rail(bar, on)
	local g = Chart.look == "g"
	Gild.Rail(bar, on and g)
	local t = Chart.rail
	if on and not g and not t then
		t = bar:CreateTexture(nil, "BACKGROUND", nil, -2)
		t:SetAllPoints(bar)
		Chart.Cut(t, CHART.rail)
		Kit:RegisterTexture(t)
		Chart.rail = t
	end
	if t then
		t:SetShown(on and not g and true or false)
	end
end

-- a Services button's slot (a texture of the button's own, under its icon; its states followed: the slot's lit rim is
-- its mouseover light, the button's own light off meanwhile); on the Book frame its ring (Gild.Slot)
function Chart.Slot(b, on)
	local c = Chart.slots[b]
	if on and not c then
		c = {}
		Chart.slots[b] = c
		Chart.Follow(b)
	end
	if not c then
		return
	end
	local light = b.GetHighlightTexture and b:GetHighlightTexture()
	if on then
		c.g = Chart.look == "g"
		if c.g then
			Gild.Slot(c, b)
		elseif not c.tex then
			-- (the cell round the button's body: its rim's shadow past it, at whatever size the button is laid)
			local S = CHART.slot
			local out = (S.size - S.body) / 2
			local tex = b:CreateTexture(nil, "BACKGROUND", nil, 1)
			tex:SetTexture(Chart.DIR .. S.file)
			tex:SetPoint("TOPLEFT", b, "TOPLEFT", -out, out)
			tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", out, -out)
			Kit:RegisterTexture(tex)
			c.tex, c.atlas = tex, S
		end
		c.on = true
		Chart.Show(c, true)
		Chart.State(c, b:IsMouseOver() and "lit" or "rest")
		if light then
			light:SetAlpha(0)
		end
	elseif c.on then
		c.on = false
		Chart.Show(c, false)
		if light then
			light:SetAlpha(1)
		end
	end
end

--------------------------------------------------------------------------------
-- (2.1.117) The Book frame: the square map's Square Border "Book frame", the minimap as ChatGPT drew it for the Design
-- Standard (docs/DESIGN-STANDARD.md, docs/plans/design-overhaul.md; the user, 2026-12-08, of the tracker built this
-- way: "It looks good now, start on the minimap") -- the chart's third look, "g", on the chart's own machinery (what it
-- takes, fades, inks and gives back). The frame is ChatGPT's painting WHOLE (Kit.BookHud's Sheet:
-- Media/Hud/minimap_sheet.tga, its numbers HudBookData.minimap), as wide as the map asks: its opening on the map, so
-- its rail, cloth, label and time plate are as heavy as painted for that width; a taller map takes the even side
-- rails again. Every measure is a share of the frame's width, as the concept has it: the tracking button and the
-- calendar on the large rings over the top corners, zoom in and out on small rings down the map's right side, the mail
-- on one in its lower right corner (the concept's fourth coin there) -- each ring ChatGPT's, at rest, lit and pressed,
-- under ChatGPT's glyph (Kit.BookHud's Round and Icon). With Services merged its rail plate is the frame's foot, whole,
-- a plate a row (the frame laid without its own foot), each button on a middle ring under ChatGPT's glyph for its
-- group; a kind without one keeps Services' own picture in the ring.
--------------------------------------------------------------------------------
-- the painting's numbers and the Book HUD's drawer; nil in an install without them (the chart's own look then)
function Gild.Data()
	local BH = Kit.BookHud
	local D = type(BH) == "table" and BH.data and BH.data.minimap
	if D and BH.Sheet and BH.Round and BH.Icon then
		return D, BH
	end
	return nil
end

-- every measure of the frame round a map `mapW` wide (the frame's units) into Gild.d; `merged`: Services' plate is
-- its foot
function Gild.Measure(mapW, merged)
	local D = Gild.Data()
	local F, o, e, d = D.frame, D.open, Gild.EDGE, Gild.d
	local u = mapW / (o[3] - o[1] - 2 * e)
	local W = (F.box[3] - F.box[1]) * u
	d.u, d.width, d.merged = u, W, merged and true or false
	d.open[1], d.open[2], d.open[3] = (o[1] + e - F.box[1]) * u, (o[2] + e - F.box[2]) * u, (F.box[3] - o[3] + e) * u
	d.open[4] = merged and -e * u or (F.box[4] - o[4] + e) * u
	d.big, d.small = W * Gild.BIG, W * Gild.SMALL
	-- the corner rings over the frame's upper corners, level with the label; the zone name on the label
	local label, time = D.label, D.time
	local capX, capY = W * Gild.CORNER_X, ((label[2] + label[4]) / 2 - F.box[2]) * u
	d.label.l, d.label.r = (label[1] - F.box[1]) * u + Gild.LABEL_PAD, (F.box[3] - label[3]) * u + Gild.LABEL_PAD
	d.label.y = capY
	-- (how far the corner buttons stand past the frame's sides and its top: the core keeps them on the screen)
	d.reachX, d.reachY = math.max(d.big / 2 - capX, 0), math.max(d.big / 2 - capY, 0)
	-- (the time plate shows left of the corner's ring: the clock in the middle of what shows)
	local right = math.max((F.box[3] - time[3]) * u, capX + d.big / 2)
	d.time.x, d.time.y = ((F.box[3] - time[1]) * u + right) / 2, ((time[2] + time[4]) / 2 - F.box[2]) * u
	local foot = math.max(d.open[4], 0)
	local s = d.spots
	s[1][3], s[1][4] = capX, -capY
	s[2][3], s[2][4] = -capX, -capY
	local zoomX = d.open[3] + W * Gild.ZOOM_GAP + d.small / 2
	s[3][3], s[3][4] = -zoomX, -(d.open[2] + W * Gild.ZOOM_IN)
	s[4][3], s[4][4] = -zoomX, -(d.open[2] + W * Gild.ZOOM_OUT)
	s[5][3], s[5][4] = -zoomX, foot + W * Gild.MAIL_UP
	-- Services' plate: a row as tall as its rim, a ring in its inside
	local P = D.plate
	local inside = (P.inside[2] - P.inside[1]) * u
	d.row = (P.rim[4] - P.rim[2]) * u
	d.coin = inside * Gild.COIN
	d.railTop = (P.inside[1] - P.rim[2]) * u + (inside - d.coin) / 2
	d.railFoot = d.row - d.railTop - d.coin
	d.railPad = math.max(W * Gild.RAIL_FIRST - d.coin / 2, 0)
	d.railStep = W * Gild.RAIL_STEP
	d.line.y, d.line.l, d.line.r = foot + Gild.LINE_UP, d.open[1] + Gild.LABEL_PAD, d.open[3] + Gild.LABEL_PAD
	return d
end

-- the painting on `f` (w x h, as its points make it): with its own foot, or cut at its end over Services' plate
function Gild.Frame(f, w, h, merged)
	local D, BH = Gild.Data()
	if not Gild.sheet then
		Gild.sheet = BH.Sheet(f, "ARTWORK", 1, D.frame, BH.media .. "minimap_sheet")
	end
	Gild.sheet:Lay(f, 0, merged, w, h)
end

-- the painting and the plate off (the chart's own look, or the chart gone)
function Gild.Off()
	if Gild.sheet then
		Gild.sheet:Hide()
	end
	Gild.Rail(nil, false)
end

-- a button's picture (c: its record of Chart.covers), on the chart's layer or the button itself: ChatGPT's button
-- whole
function Gild.Cover(c, host, f)
	local _, BH = Gild.Data()
	local G = Gild.KINDS[c.kind]
	if not c.ring then
		c.ring = BH.Button(c.layer or host, c.layer and "ARTWORK" or "BORDER", 0)
		c.ring:Set(G.button)
	end
	c.ring:Lay(host, Gild.d[G.size] * Chart.Units(f, c.layer or host))
end

-- a Services button's plain ring (c: its record of Chart.slots): what stands under Services' own picture; a button
-- ChatGPT painted whole wears that instead (Gild.Glyph, asked right after)
function Gild.Slot(c, b)
	local _, BH = Gild.Data()
	if not c.round then
		c.round = BH.Round(b, "mm_mid", "BACKGROUND", 1)
	end
	c.round:Lay(b, Gild.d.coin)
	c.ring = c.ring or c.round
end

-- a Services button's picture on the Book frame (asked by Services once it set the button's own: `of` its group or
-- kind, `off` a switch that is off -- Dungeon Call): ChatGPT's button WHOLE where it painted one for it (the button's
-- own icon wears it, the plain ring away, its light the slot's); the button's own alpha, Services' "none known
-- here", is kept
-- -> the picture's width as a share of the button's body; false: none for it, the button keeps its picture in the ring
function Gild.Glyph(b, of, off)
	local c = Chart.slots[b]
	local icon = b.icon
	if not (c and c.round and icon and Chart.laid and Chart.look == "g") then
		return false
	end
	local _, BH = Gild.Data()
	local coin = Gild.d.coin
	local whole = of and of.key and Gild.BUTTONS[of.key]
	local alpha = icon:GetAlpha()
	local side = false
	if whole then
		c.button = c.button or BH.Button(b, nil, nil, icon)
		if c.button:Set(whole, BH.ButtonSide(coin)) then
			side = BH.ButtonSide(coin)
		end
	end
	c.whole = side and true or false
	-- the slot's picture under the states: the whole button's light, or the plain ring's
	if c.button and not c.whole then
		c.button:SetShown(false)
	end
	c.ring = c.whole and c.button or c.round
	Chart.Show(c, c.on)
	Chart.State(c, (c.on and b:IsMouseOver()) and "lit" or "rest")
	if not side then
		return false
	end
	if b.mask then
		icon:RemoveMaskTexture(b.mask)
	end
	icon:SetSize(side, side)
	icon:SetAlpha(alpha)
	if of.call then
		icon:SetDesaturated(off and true or false)
		icon:SetAlpha(off and Gild.OFF or 1)
	end
	return side / coin
end

-- Services' plate under the map: the painting whole, once a row of the bar. The game draws the map's children (the bar,
-- its buttons) UNDER the frame whatever strata and level they are given (the test client, 2026-12-08: a button at
-- TOOLTIP still under the frame's art, and whole once the frame was hidden), so a plate is the bar's own texture, under
-- its buttons; what of the first plate stands over the frame's own art (its upper brackets over the side rails' ends,
-- its upper rim) is laid a second time on the frame, the same picture in the same place (Gild.plateTop).
function Gild.Rail(bar, on)
	local n = 0
	local f = Chart.frame
	local D, BH = Gild.Data()
	local top = Gild.plateTop
	if on and bar and f and D then
		local P, d = D.plate, Gild.d
		local k = Chart.Units(f, bar)   -- (the frame's units in the bar's)
		local u = d.u
		local _, h = Chart.Size(bar, nil, nil)
		n = h and math.max(1, math.floor(h / (d.row * k) + 0.5)) or 1
		local sw, sh = D.frame.size[1], D.frame.size[2]
		local file = BH.media .. "minimap_sheet"
		local x, y, w = -(P.rim[1] - P.pic[1]) * u, (P.rim[2] - P.pic[2]) * u, (P.pic[3] - P.pic[1]) * u
		for i = 1, n do
			local t = Gild.plates[i]
			if not t then
				-- (a later row's brackets over the row above's rim)
				t = bar:CreateTexture(nil, "BACKGROUND", nil, math.min(i - 9, 0))
				t:SetTexture(file)
				t:SetTexCoord(P.pic[1] / sw, P.pic[3] / sw, P.pic[2] / sh, P.pic[4] / sh)
				Gild.plates[i] = t
			end
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", bar, "TOPLEFT", x * k, (y - (i - 1) * d.row) * k)
			t:SetSize(w * k, (P.pic[4] - P.pic[2]) * u * k)
			t:Show()
		end
		if not top then
			top = f:CreateTexture(nil, "ARTWORK", nil, 3)
			top:SetTexture(file)
			top:SetTexCoord(P.pic[1] / sw, P.pic[3] / sw, P.pic[2] / sh, P.inside[1] / sh)
			Gild.plateTop = top
		end
		top:ClearAllPoints()
		top:SetPoint("TOPLEFT", bar, "TOPLEFT", x, y)
		top:SetSize(w, (P.inside[1] - P.pic[2]) * u)
	end
	if top then
		top:SetShown(n > 0)
	end
	for i = n + 1, #Gild.plates do
		Gild.plates[i]:Hide()
	end
end

-- the skin built (once) and put on, or taken off: the game's art back. (Built while already dressed, as the old
-- Activate built it: each piece put on as it is made, so the band's plate is made over the band raised above the ring;
-- then every piece put on, as ever.)
function Dresser:Dress(on)
	if on then
		dressed = true
		Build()
		for _, rep in ipairs(skin.reps) do
			rep:Enable()
		end
	elseif skin and dressed then
		self:ChartOff()   -- (what the chart took handed back first, its pieces off)
		dressed = false
		for _, rep in ipairs(skin.reps) do
			rep:Disable()
		end
	end
end

-- the minimap's look area: covered while the painted minimap is on (Services' kit rims and box, Dark Mode's gate)
function Dresser:Covered(on)
	if on then
		Kit:Cover("minimap")
	else
		Kit:Uncover("minimap")
	end
end

-- the Square Borders this skin draws: every one but the Chat panel and None (the core's own)
function Dresser:Owns(b)
	return b ~= nil and not b.panel and b.value ~= "none"
end

-- the ring sized from the shown part (cw x ch): its opening on the map's (Size.Place)
function Dresser:RingSize(cw, ch)
	local ring = skin and skin.ring
	local p = ring and ring.tex and ring.rule and Kit:Piece(ring.rule.piece)
	if p and p.w and p.open and p.open[3] > p.open[1] then
		local size = math.min(cw, ch) * p.w / (p.open[3] - p.open[1]) * (ring.rule.openingScale or 1)
		ring.tex:SetSize(size, size)
	end
end

-- the ring shown round the round map, hidden on the square one
function Dresser:RingShown(show)
	local ring = skin and skin.ring
	if ring and ring.object then
		ring.object:SetShown(show and true or false)
	end
end

-- the ring's opaque part on the screen (its piece's box on its canvas) while it shows: left, bottom, right, top;
-- nil while it is hidden or cannot be read (the core's Column.Frame then takes the map's block)
function Dresser:RingRect()
	local ring = skin and skin.ring
	local tex = ring and ring.tex
	if tex and ring.object and ring.object:IsShown() then
		local l, b, r, t = ScreenRect(tex)
		local p = l and ring.rule and Kit:Piece(ring.rule.piece)
		if p and p.box and p.w and p.h and p.w > 0 and p.h > 0 then
			local w, h = r - l, t - b
			return l + p.box[1] / p.w * w, t - p.box[4] / p.h * h, l + p.box[3] / p.w * w, t - p.box[2] / p.h * h
		end
		if l then
			return l, b, r, t
		end
	end
	return nil
end

-- the zone band's plate (Z2), 1.4 x the band (the core's Size.Drop reads how low it hangs)
function Dresser:BandPlate()
	return skin and skin.band and skin.band.strip or nil
end

-- the plate shown or hidden under the Chat panel's zone row (the game's art stays faded under it)
-- (2.1.116: the plate's pieces are the band's own regions -- Kit:Strip's `owner` -- so the strip frame's alpha never
-- reached them, and the chart's label showed the plate's red under the name; each piece's alpha now)
function Dresser:PlateShown(on)
	local plate = self:BandPlate()
	if plate then
		local alpha = on and 1 or 0
		plate:SetAlpha(alpha)
		for _, piece in ipairs({ plate.capL, plate.mid, plate.capR }) do
			piece:SetAlpha(alpha)
		end
		for _, part in ipairs(rawget(plate, "flatParts") or {}) do
			part:SetAlpha(alpha)
		end
	end
end

-- another border after the Chat panel: the plate shown again, the zone name
-- centred on it as the band's dressing laid it (its onEnable)
function Dresser:BandUnpanel()
	self:PlateShown(true)
	local text = MinimapZoneText
	local band = Core.Lay.Band()
	if text and band then
		text:ClearAllPoints()
		text:SetPoint("CENTER", band, "CENTER", 0, 0)
		text:SetJustifyH("CENTER")
	end
end

-- The zone band on the frame's top rail (the core's PlaceBand, its movers saved and scaled to the frame already),
-- with the tracking button, the calendar and the zone text's width; `groups`: Services' one row of groups (the
-- core's ServicesRow), the clock on the band. -> false when the frame's width cannot be read plainly (nothing laid)
function Dresser:BandOnRail(f, b, groups)
	local cluster = MinimapCluster
	local band = Core.Lay.Band()
	local rep = skin and skin.band
	if not band then
		return false
	end
	-- (2.1.116) on the chart: its label, caps and time box
	if b.chart then
		return Chart.laid and Chart.Band(f) or false
	end
	local sc = Kit.scale * (b.scale or 1)
	local rail = b.prefix and Kit:Piece(b.prefix .. "_t")
	local middle = rail and rail.box and (rail.box[2] + rail.box[4]) / 2 * sc or 9
	local side = 20 * sc   -- (the side rail's depth the plate's caps reach past)
	-- (0.20.1) a library style's rails inside the frame: the top rail's middle and the side rail's depth its own
	local lib = not b.prefix and f.library
	if lib then
		local ix, iy = lib:Inset()
		middle, side = iy / 2, ix
	end
	-- the plate is 1.4 x the band (MinimapZoneBand): the band sized so the
	-- plate spans the frame, its caps' gems on the frame's top corners
	local strip = rep and rep.strip
	local ss = strip and strip.scale or Kit.scale
	local okW, fw = pcall(f.GetWidth, f)
	if not (okW and fw and not (issecretvalue and issecretvalue(fw)) and fw > 0) then
		return false
	end
	local reach = CAP_GEM_X * ss - side
	local plateW = fw + 2 * reach
	local bandW = plateW / 1.4
	band:ClearAllPoints()
	band:SetPoint("CENTER", f, "TOP", 0, -middle)
	band:SetWidth(bandW)
	if strip and strip.SetState then
		strip:SetState("open")
	end
	if rep and rep.Refit then
		rep:Refit()
	end
	-- the tracking button and the calendar on the caps' gems
	local over = bandW * 0.2
	local tracking, clock = cluster.Tracking, _G.GameTimeFrame
	if tracking then
		tracking:ClearAllPoints()
		tracking:SetPoint("CENTER", band, "LEFT", -over + CAP_GEM_X * ss, 0)
	end
	if clock then
		clock:ClearAllPoints()
		clock:SetPoint("CENTER", band, "RIGHT", over - CAP_GEM_X * ss, 0)
	end
	-- the clock on the Services plate's right end, clear of the header;
	-- with Services' one row of groups (layout E) on the zone band's
	-- right end, just inside the calendar, the zone name kept
	-- as far clear of it at both ends
	local timeButton = _G.TimeManagerClockButton
	local d = L.Divider()
	-- (the clock on the Services rail only while that rail shows: merged
	-- with Services' two rows; else on the band, beside the calendar)
	local onRail = not groups and d and d:IsShown()
	if MinimapZoneText then
		if timeButton and not onRail then
			local margin = CAP_GEM_X * ss + L.PlainWidth(clock, 19) / 2 + 2 + L.PlainWidth(timeButton, 40) + 4
			MinimapZoneText:SetWidth(math.max(40, plateW - 2 * math.max(70 * ss, margin)))
		else
			MinimapZoneText:SetWidth(math.max(40, plateW - 2 * 70 * ss))
		end
	end
	if timeButton and not onRail then
		timeButton:ClearAllPoints()
		if clock then
			timeButton:SetPoint("RIGHT", clock, "LEFT", -2, 0)
		else
			timeButton:SetPoint("RIGHT", band, "RIGHT", over - CAP_GEM_X * ss, 0)
		end
		timeButton:SetFrameLevel(band:GetFrameLevel() + 2)
	elseif timeButton then
		timeButton:ClearAllPoints()
		timeButton:SetPoint("RIGHT", d, "RIGHT", -L.DIVIDER_H * 1.6, 0)
		timeButton:SetFrameLevel(d:GetFrameLevel() + 6)
	end
	return true
end

-- the band back on the game's place (the core's PlaceBand put its movers back): the plate a title again
function Dresser:BandHome()
	local rep = skin and skin.band
	local strip = rep and rep.strip
	if strip and strip.SetState then
		strip:SetState("title")
	end
	if rep and rep.Refit then
		rep:Refit()
	end
end

-- A rail family round the square map (the window frame with its gem corners, the single rail): the frame's points
-- (its rails inside it, their inner edge `over` just over the map's; merged: down round the Services bar `bar`), its
-- nine-slice (made on first use, its rails' shade with it), how far its bottom gems paint under it (f.gemReach)
function Dresser:LayRails(f, b, map, bar, over)
	local sc = Kit.scale * b.scale
	local l, r, t, bo = RailDepths(b.prefix, sc)
	f:SetPoint("TOPLEFT", map, "TOPLEFT", -(l - over), t - over)
	if bar then
		-- down round the Services bar (as wide as the map, under it)
		f:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", r - over, -(bo - over))
	else
		f:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", r - over, -(bo - over))
	end
	local nine = f.nine[b.prefix]
	if not nine then
		nine = Kit:NineSlice(f, { prefix = b.prefix, scale = sc, gems = false, body = false, corners = b.gem and "gem" or nil })
		f.nine[b.prefix] = nine
		Shade.Add(nine)   -- (its rails' nine and gem corners; hidden with it)
	end
	nine:Show()
	f.gemReach = b.gem and GemReach(b.prefix, sc) or 0
	-- the zone band on the top rail: its caps take the top corners
	if nine.SetTopGems then
		nine:SetTopGems(false)
	end
end

-- A heavy frame picture round the square map (the action bars' backdrop frame, red or iron gems), cut into the
-- frame's eight parts (Kit:CutNine). -> false when it cannot be laid (the core hides the frame)
function Dresser:LayPicture(f, b, map, over)
	local p = Kit:Piece(b.piece)
	local k = Kit.scale
	local open = (p and p.open) or { 29, 34, 106, 97 }
	local w, h = p and p.w or 135, p and p.h or 130
	f:SetPoint("TOPLEFT", map, "TOPLEFT", -(open[1] * k - over), open[2] * k - over)
	f:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", (w - open[3]) * k - over, -((h - open[4]) * k - over))
	f.gemReach = 0   -- (the picture fills the frame)
	if not p or Kit:CutNine(f, f.parts, b.piece, k, CORNER, true) == false then
		return false
	end
	ShadeCut(f.parts, b.piece)
	return true
end

-- (2.1.116) The chart round the square map (Square Border "Chart frame"): the frame's points (its opening on the map,
-- `over` under its iron line), its texture in the look the parchment switch asks for, the brass buttons on its caps
-- (the mail and the zoom buttons here, the top ones with the zone band: BandOnRail), the dial faded. -> false when it
-- cannot be laid (an install without its numbers: the core hides the frame)
function Dresser:LayChart(f, b, map, over, merged)
	if not (CHART and skin and MinimapCluster and Minimap) then
		return false
	end
	-- (2.1.117) the Book frame: ChatGPT's painting round the map (`merged`: Services' plate is its foot)
	local look = (b and b.sheet and Gild.Data()) and "g" or ChartLook()
	local d
	if look == "g" then
		local mw, mh = Chart.Size(map, nil, nil)
		if not (mw and mh) then
			return false
		end
		local k = Chart.Units(map, f)
		d = Gild.Measure(mw * k, merged)
		local o = d.open
		f:SetPoint("TOPLEFT", map, "TOPLEFT", -o[1], o[2])
		f:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", o[3], -o[4])
		f.gemReach = 0
		f.reachX, f.reachY = d.reachX, d.reachY
		if Chart.tex then
			Chart.tex:Hide()
		end
		Gild.Frame(f, mw * k + o[1] + o[3], mh * k + o[2] + o[4], merged)
	else
		d = CHART[look]
		local o = d.open
		f:SetPoint("TOPLEFT", map, "TOPLEFT", -(o[1] - over), o[2] - over)
		f:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", o[3] - over, -(o[4] - over))
		f.gemReach = 0
		if Gild.sheet then
			Gild.sheet:Hide()
		end
		if not Chart.tex then
			Chart.tex = f:CreateTexture(nil, "ARTWORK", nil, 1)
			Chart.tex:SetAllPoints(f)
			Kit:RegisterTexture(Chart.tex)
		end
		if Chart.cut ~= look then
			Chart.cut = look
			Chart.Cut(Chart.tex, d)
		end
		Chart.tex:Show()
	end
	Chart.look, Chart.laid, Chart.frame = look, true, f
	Chart.Spots(f, d)
	Chart.Hooks()
	-- (the kit's rim and plus / minus under the brass buttons hidden; the game's art they cover stays faded)
	for _, key in ipairs({ "trackRim", "zoomIn", "zoomOut" }) do
		if skin[key] then
			skin[key]:SetShown(false)
		end
	end
	Chart.Fade(MinimapCluster.DielFrame)
	-- (the game's addon list button stands at the map's upper right, under the frame: whole under the chart's wide
	-- margin, its edge showed past the Book frame's slim rail in the test client)
	Chart.Fade(AddonCompartmentFrame)
	Chart.Mail(f)
	Chart.Zoom(f)
	return true
end

-- whether the chart is laid round the map now (the core's ChartOn)
function Dresser:ChartLaid()
	return Chart.laid
end

-- the chart taken off (another border, the round map, the skin off): what it took handed back as it found it, what it
-- faded and inked as it was, its pieces hidden, the kit's own pieces back on while the skin dresses the map
function Dresser:ChartOff()
	if not Chart.laid then
		return
	end
	Chart.laid = false
	if Chart.tex then
		Chart.tex:Hide()
	end
	Gild.Off()
	for _, c in pairs(Chart.covers) do
		c.on = false
		Chart.Show(c, false)
	end
	if Chart.layer then
		Chart.layer:Hide()
	end
	for frame in pairs(Chart.taken) do
		Chart.Give(frame)
	end
	-- (the zoom buttons as the game keeps them: shown while the mouse is over the map)
	local hover = Minimap:IsMouseOver()
	for _, z in ipairs(Chart.ZOOMS) do
		local button = Minimap[z[1]]
		if button then
			button:SetShown(hover)
		end
	end
	for frame, i in pairs(Chart.insets) do
		Chart.insets[frame] = nil
		frame:SetHitRectInsets(i[1], i[2], i[3], i[4])
	end
	for region in pairs(Chart.faded) do
		Chart.faded[region] = nil
		Kit:Unfade(region)
	end
	for fs in pairs(Chart.inked) do
		Chart.Ink(fs, false)
	end
	if dressed and skin then
		for _, key in ipairs({ "trackRim", "zoomIn", "zoomOut" }) do
			if skin[key] then
				skin[key]:SetShown(true)
			end
		end
	end
	self:ChartUnservice()
end

-- the line under the map on the chart's foot: its middle up from the foot, its room in from the sides (clear of the
-- foot's brass buttons), and how far the rail hangs under the frame
function Dresser:ChartLine()
	local d = Chart.D()
	if d.spots then
		-- (the Book frame: its foot is its rail alone -- the line over the map's lower edge, the plate right under it)
		return d.line.y, d.line.l, d.line.r, 0
	end
	local clear = d.caps.foot[1] + CHART.buttons.body / 2 + 2
	return d.line.y, math.max(d.line.l, clear), math.max(d.line.r, clear), CHART.rail.drop
end

-- what Services lays its row on the rail by (the frame `f`'s width, a slot's body and its icon's share of it, the
-- rail's padding, the gap between two rows, how many a row) and the rail and slot it draws them with; nil while the
-- frame's width cannot be read plainly
function Dresser:ChartServices(f)
	local width = Chart.laid and L.PlainWidth(f, nil)
	if not width then
		return nil
	end
	local s = Chart.services
	s.width, s.perRow = width, Chart.PER_ROW
	s.Rail, s.Slot = Chart.Rail, Chart.Slot
	if Chart.look == "g" then
		-- (2.1.117: a ring in the plate's inside, a row a plate; Glyph: ChatGPT's glyph as the button's picture)
		local d = Gild.d
		s.body, s.icon, s.pad, s.rowGap = d.coin, Gild.SERVICE, d.railPad, d.row - d.coin
		s.padTop, s.padFoot, s.Glyph = d.railTop, d.railFoot, Gild.Glyph
		s.step = d.railStep   -- (the concept's step from one button to the next; a short row in the middle)
	else
		s.body, s.icon, s.pad, s.rowGap = CHART.slot.body, CHART.slot.icon, CHART.rail.pad, CHART.rail.rowGap
		s.padTop, s.padFoot, s.Glyph, s.step = nil, nil, nil, nil
	end
	return s
end

-- the rail and every slot off (Services laid its row another way, or the chart went)
function Dresser:ChartUnservice()
	if Chart.rail then
		Chart.rail:Hide()
	end
	Gild.Rail(nil, false)
	for b in pairs(Chart.slots) do
		Chart.Slot(b, false)
	end
end

-- whether what lies on the chart's foot (the coordinates, Route's distance) takes the ink: on the parchment
function Dresser:ChartInk()
	-- (the Book frame's line lies over the map, not on parchment: `spots` marks its numbers)
	local d = Chart.laid and Chart.D()
	return d and d.ink and not d.spots and true or false
end

-- /mmdump's painted part: the cluster's art and this skin's pieces
function Dresser:Dump(msg)
	Kit:DumpWindow(MinimapCluster, skin, msg)
	if not Chart.laid then
		return
	end
	local n = 0
	for _ in pairs(Chart.taken) do
		n = n + 1
	end
	local fw, fh = Chart.Size(Chart.frame, nil, nil)
	MelloUI:Print("== chart  look %s; sliced %s; frame %s x %s; taken %d", tostring(Chart.look), tostring(Chart.sliced),
		tostring(fw), tostring(fh), n)
	for host, c in pairs(Chart.covers) do
		local l, b, r, t = ScreenRect(host)
		MelloUI:Print("   %-8s on %s shown %s  screen %s %s %s %s", tostring(c.kind),
			tostring(c.on), tostring(host:IsVisible()), tostring(l), tostring(b), tostring(r), tostring(t))
	end
end

-- (2.1.116) the parchment switch (Oldschool > Parchment > Minimap): the chart in the other look, Services' rail at its
-- new width
MelloUI:On("parchment", Perf.Shared("'parchment' on the bus: the minimap's chart", function(area)
	if area == "minimap" and Chart.laid and Core.Relayout then
		Core:Relayout()
	end
end), M)

function M:OnEnable()
	Dresser.on = true
	Core:DresserChanged()
end

function M:OnDisable()
	Dresser.on = false
	Core:DresserChanged()
end

-- (at load: known to the core before any module comes up)
Core:SetDresser(Dresser)
