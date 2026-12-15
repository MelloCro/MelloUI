--------------------------------------------------------------------------------
-- MelloUI - Minimap (the module keeps its old name, MinimapPanel: its settings)
--
-- (onelook D7) MelloUI's minimap, for everyone: its Width and Height, the
-- square mask, the Chat panel round it, the Services merge, the column under
-- it and its lifecycle. The painted kit's half (the R1 ring, the Z2 zone
-- plate, the tracking rim and zoom glyphs, the rail families and heavy frames
-- round the square map, the zone band on the frame's top rail) is the module
-- MinimapKit (MelloUI_Oldschool/Modules/MinimapKit.lua, Oldschool's), which dresses this map
-- through the one dresser it registers here (M:SetDresser; Dress, below):
-- while it is on, the map is handed to it. Without it the map is square
-- (one look, the user, 2026-10-16: Square), the game's own ring faded
-- (Size.RingFit), and a painted Square Border falls back to the Chat panel
-- (Border).
-- Shape (user, 2026-09-23: "Square Minimap with a Square Border of my
-- choosing"): Round or Square: the map's mask a plain square, the ring
-- hidden and a square border round the map, its inner edge on the map's edge
-- (Square Border: the Chat panel, none, and with the painted skin the window
-- frame with its gem corners, the single rail, the heavy backdrop frame with
-- red or iron gems or the border library's rims). GetMinimapShape answers
-- "SQUARE" meanwhile, for other addons' minimap buttons.
-- Merge With Services (user, 2026-09-23: "merge the Header, Minimap and the
-- Services window into 1 thing, but there needs to be a border separating the
-- Minimap from the Services Window", example D): with the square shape and
-- the Chat panel or a rail border, one frame runs round the map and
-- MelloUI's Services bar under it; a heading named "Services" lies between
-- the two (on the painted frames: a header plate on the frame's stone, with
-- Services' one row of groups the same rail, gem caps and name; the zone band
-- on the frame's top rail, MinimapKit's). The game's anchors come back when
-- it is off. The merge follows this module and its border, never the kit's
-- cover (Column.Merged; Services' Merged).
-- The column under the minimap (the map, the Services bar, Route's distance
-- line; the Quest Tracker glued under it where nobody placed it) is one
-- contract kept here, on or off: M:ColumnSlot, M:ColumnRect, M:ColumnPart,
-- M:LayColumn and the bus's 'column' (below M:Relayout).
-- The map's size (0.15.0; user, 2026-09-28: the 150 % of the first load was
-- "far too big", and free Width and Height sliders instead of the scale):
-- this module's Width and Height, 198 x 198 by default (the game's map at
-- 100 %). The game's map stays SQUARE underneath, max(W, H) on a side (its
-- projection and the player's arrow want a square canvas), cropped to W x H
-- by a mask (Media/Textures/Masks/Minimap, the short side in 256ths of the
-- long one) with its hit rect inset to match; a plain frame of that size on
-- the map's middle, M:MapFrame(), is what the border, the zone band, the
-- clock, the Services row, Route's line and the Quest Tracker hang from.
-- Edit Mode's Size (the map's container's scale) is held at 100 % while
-- this module is on, so the border art and the buttons keep their size; a
-- Size a player had set became their Width and Height once. The container
-- takes the game's margins round the shown map and the cluster is laid
-- round it as the game lays it (Size, below), so Edit Mode's selection box
-- stays on the map. The Quest Tracker (Match The Minimap's Width) and
-- Services' row follow the map's width (M:ColumnWidth). MinimapKit covers
-- the Dark Mode group "minimap". /mmdump [frames|reps|buttons].
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("MinimapPanel")
local hooksecurefunc, C_Timer = Perf.hooksecurefunc, Perf.C_Timer
local Kit = MelloUI.Kit
-- (Core's maker: a frame made inside a window the Gamepad UI has open is not walked by its navigation)
local CreateFrame = MelloUI.Safe.CreateFrame
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local pieceNameOf = MelloUI.Kept.pieceNameOf
local pieceOf = MelloUI.Kept.pieceOf

-- Square Border: `prefix` a kit rail family laid as a nine-slice at `scale`
-- (x Kit.scale), `piece` one frame picture cut into nine (the action bars'
-- backdrop frame: MinimapKit cuts it at its corner); `style` (0.19.8) a style of
-- the border library's (Modules/KitBorders.lua): its master cut at its own
-- corner, at the heavy weight (the minimap's size class); `preview` for the
-- picker
local BORDERS = {
	-- (2.1.117; the user, 2026-12-08: "It looks good now, start on the minimap") the Book frame: the minimap as ChatGPT
	-- drew it for the Design Standard (docs/plans/design-overhaul.md) -- the chart's machinery in a third look
	-- (`sheet`: MinimapKit's Gild), the frame ChatGPT's painting whole round the map, the zone name on its parchment
	-- label, the clock on its time plate, the tracking button and the calendar on rings over its top corners, zoom on
	-- rings down the map's side, Services on its rail plate as its foot. The first value and the default. (Reworked to
	-- the concept, docs/plans/minimap-rework.md: ChatGPT's painting for the game's map laid whole under it, the map's
	-- height following its width while it is worn -- Size.Wanted --, Services' rows in its channel)
	{ value = "book", label = "Book frame", chart = true, sheet = true, file = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Minimap\\preview" },
	-- (2.1.116; the user's pick D of docs/plans/minimap-oldschool.md, 2026-12-05: "Yes, build it") the chart: MinimapKit's
	-- one frame round the map with its parchment margin or without (UI Modifications' parchment_minimap), the zone name
	-- on its label, the clock in its time box, the buttons on its brass caps, Services on its rail under it (LaySquare);
	-- `file` the picker's picture
	{ value = "chart", label = "Chart frame", chart = true, file = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Minimap\\chart_preview" },
	{ value = "window", label = "Window frame", prefix = "window/frame", scale = 1, gem = true, piece = "window/frame_gem_tl" },
	{ value = "single", label = "Single rail", prefix = "window/single", scale = 1.6, piece = "window/single_tl" },
	-- (0.24.0, the chat's look: the user's pick 1C of BuildData/output/column_questlist_sketch, 2026-10-15: "the 1c
	-- is good ... minimap does not need one" -- no parchment) the palette's dark panel round the map, its zone row
	-- and Services, a thin line round the map, the zone name and Services as the chat's headings (LaySquare)
	{ value = "panel", label = "Chat panel", panel = true, piece = "borders/rimhair" },
	{ value = "red", label = "Heavy, red gems", piece = "deco/barframe_red" },
	{ value = "iron", label = "Heavy, iron gems", piece = "deco/barframe_iron" },
	{ value = "thin", label = "Thin iron", style = "thin", piece = "borders/rim" },
	{ value = "hairline", label = "Hairline", style = "hairline", piece = "borders/rimhair" },
	{ value = "rounded", label = "Rounded corners", style = "rounded", piece = "borders/rimround" },
	{ value = "gold", label = "Iron with gold line", style = "gold", piece = "borders/rimgold" },
	{ value = "sunk", label = "Sunk", style = "sunk", piece = "borders/rimsunk" },
	-- (the NewUI2 rims the user picked; the hairline's nubs at medium, its range)
	{ value = "n4", label = "Medium iron, corner studs", style = "n4", piece = "borders/n4" },
	{ value = "n4g", label = "Thin gold, corner studs", style = "n4g", piece = "borders/n4g" },
	{ value = "n5", label = "Hairline, corner nubs", style = "n5", piece = "borders/n5" },
	{ value = "n1", label = "Heavy bevel, corner studs", style = "n1", piece = "borders/n1" },
	{ value = "rpg", label = "Stone rail", style = "rpg", piece = "borders/rpg" },   -- (0.20.1: Tools/make_rpg_frames.py)
	{ value = "none", label = "None" },
}
local BORDER = {}
for _, b in ipairs(BORDERS) do
	BORDER[b.value] = b
end
local SHAPES = {
	{ value = "round", label = "Round", piece = "window/portrait_ring" },
	{ value = "square", label = "Square", piece = "deco/barframe_iron" },
}
local ROUND_MASK = "ui-hud-minimap-frame-generic-mask"   -- the game's (Blizzard_Minimap/Camelot/Skin.lua)
local SQUARE_MASK = "Interface\\Buttons\\WHITE8X8"
local HYBRID_ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local Num = MelloUI.Safe.Number

-- the map's Width and Height (0.15.0): the sliders' range and step, in UI
-- units; the game's map is 198 at 100 % (the range Edit Mode's Size had,
-- 50 - 200 %: every old Size is kept when taken over, Size.Migrate)
local MAP_BASE, MAP_MIN, MAP_MAX, MAP_STEP = 198, 98, 400, 2
-- (2.1.117) the Book frame's own Width: the map its painting is made for (Core/LayoutFit.lua's DESIGN, the width
-- every layout fit gave it), its height following from the painting -- the Book frame's alone: every other border,
-- the round map among them, keeps the saved Width and Height (the default the game's 198 x 198), and a size of the
-- player's own wins under the Book frame too (Size.Book)
local MAP_WIDE = 268
local function MapSizeText(v)
	return tostring(math.floor(v + 0.5))
end
-- the Width / Height the sliders show: the map's as it is laid (Size.Shown, below; the Book frame's 268 while the
-- saved size is not the player's own)
local SizeShown

-- (onelook D7) no `window`: no longer a panel UI Modifications switches with the reskin (its painted half is
-- MinimapKit's, which is), but MelloUI's minimap with a switch of its own (the Minimap page's header); `role` look:
-- the installer's Full and Reskin only take it, as they took the panel
local M = MelloUI:RegisterModule("MinimapPanel", {
	title = "Minimap",
	desc = "MelloUI's minimap: its size, square shape and the Services bar under it. Off: the game's own minimap.",
	enabledByDefault = true,
	-- (2.1.116, the user, 2026-12-05: "Yes, make it default": the Chart frame the default Square Border; without
	-- Oldschool's painted minimap it falls back to the Chat panel as the window frame did: Border. Then "Make Shape
	-- default to Square too": Square the default Shape, was round -- without the painted skin the map was square
	-- already: Square; 2.1.117: the Book frame the default Square Border, the Chart frame still a value)
	defaults = { shape = "square", squareBorder = "book", servicesMerge = true, width = MAP_BASE, height = MAP_BASE },
	-- the old Size taken over once (Size.Migrate): this machine's step, never
	-- in a profile
	keep = { "sizeMigrated", "bookBorder" },
	options = {
		{ type = "dropdown", key = "shape", name = "Shape", values = SHAPES,
		  desc = "The painted minimap's shape: round in its ring, or square in the Square Border." },
		{ type = "dropdown", key = "squareBorder", name = "Square Border", values = BORDERS,
		  desc = "The border around the square minimap. Painted borders need Oldschool's painted Minimap." },
		{ type = "toggle", key = "servicesMerge", name = "Merge With Services",
		  desc = "The square minimap, its zone name and the Services bar share one frame." },
		{ type = "slider", key = "width", name = "Width", min = MAP_MIN, max = MAP_MAX, step = MAP_STEP,
		  format = MapSizeText, get = function(db) return SizeShown(db, 1) end,
		  desc = "How wide the minimap is. The Quest Tracker under it follows its width." },
		{ type = "slider", key = "height", name = "Height", min = MAP_MIN, max = MAP_MAX, step = MAP_STEP,
		  format = MapSizeText, get = function(db) return SizeShown(db, 2) end,
		  desc = "How tall the square minimap is." },
	},
})

local skin = nil   -- this module's own frames and state, made at its first switch-on (Activate)
local active = false

-- (onelook D7) The painted skin (MinimapKit's dresser, M:SetDresser) and whether it dresses the map now (Dress.on:
-- it is on and so is this module, Dress.Sync below). Every painted step of the lay asks it; without it the map is
-- MelloUI's plain one (the game's ring, the Chat panel).
local dresser = nil
local Dress = { on = false }

-- The zone band: the game's header over the map. Client 70338: MinimapCluster.BorderTop (a nine-slice, the zone
-- button inside it); 70425 removed it -- the header is the zone button itself (ZoneTextButton, 152 x 23: its own
-- art, StateTexture and AddTexture, the zone name and the clock in it; the tracking button left of it, the calendar
-- right: Blizzard_Minimap's Camelot files). The painted skin borrows it (M.Lay.Band)
local function Band()
	local cluster = MinimapCluster
	return cluster and (cluster.BorderTop or cluster.ZoneTextButton) or nil
end

-- the painted skin about to dress the map in Core's start-up pass (MinimapKit's OnEnable comes right after this
-- module's): the look waits for it, one lay at login (the Lua budget), MelloUI:WhenModulesOn settling it else
function Dress.Pending()
	return dresser ~= nil and not dresser.on and MelloUI.ModulesStarting ~= nil and MelloUI:ModulesStarting()
		and MelloUI:IsModuleEnabled(dresser.module) and true or false
end

-- The Square Border laid: the saved one while the core draws it (the Chat panel, None) or the painted skin dresses
-- the map, else the Chat panel (the user's pick 1C: a painted border needs the painted skin)
local function Border()
	local b = BORDER[M.db and M.db.squareBorder or "book"] or BORDER.book
	if b.panel or b.value == "none" then
		return b
	end
	if dresser and (Dress.on or Dress.Pending()) and dresser:Owns(b) then
		return b
	end
	return BORDER.panel
end

-- The Shape laid (one look, the user, 2026-10-16: "the oldschool has its own look with the header, the minimap on
-- the default modern look only needs square"): the saved one while the painted skin dresses the map (its round
-- ring), else square
local function Square()
	if dresser and (Dress.on or Dress.Pending()) then
		return M.db ~= nil and M.db.shape == "square"
	end
	return true
end

-- (2.1.116) the chart laid round the map now (MinimapKit's: Border's "chart", LaySquare)
local function ChartOn()
	return Dress.on and dresser.ChartLaid ~= nil and dresser:ChartLaid() and true or false
end

-- The column's shade (0.14.0, the UI shade's minimap area: Kit:ShadeElement,
-- Modules/KitShade.lua; user, 2026-09-26: outline pieces only). ONE element
-- for the whole column, rooted on the map: its shade frame, a child of the
-- map one level under it, draws every partner under the map, the ring, the
-- square frame, the band, the tracking button and the Services bar, and over
-- the world -- so a piece's inward shadow lies under the map or its rails
-- and only the outline's shade shows. The pieces: the ring (drawn at its own
-- size, not its kitScale), or the square border of each look (its rails'
-- nine with the gem corners; the heavy frames' eight cut parts, each the
-- same cut of the frame's shadow; None: the map's own square edge), the zone
-- band's plate and the tracking button's rim; never the divider rail or the
-- stones inside the frame.
-- Services adds its bar's box to the same element (Kit:ShadeElement(Minimap,
-- "minimap")). Made as the pieces are dressed; the switches, the strength
-- and the palette are KitShade's and Kit's. Partners drawn by another frame
-- are fitted again where the scales part (the merged band's SetScale, Edit
-- Mode's Size on the map's container): Kit:ShadowRefit, once a frame.
local Shade = { DRAWN = { drawn = true } }

function Shade.Element()
	if Shade.el == nil then
		local ok, el = false, nil
		if Kit.ShadeElement and Minimap then
			ok, el = pcall(Kit.ShadeElement, Kit, Minimap, "minimap")
		end
		Shade.el = (ok and type(el) == "table" and type(el.Add) == "function") and el or false
	end
	return Shade.el or nil
end

function Shade.Add(obj, opts)
	local el = obj and Shade.Element()
	if el then
		el:Add(obj, opts)
	end
end

-- (a heavy frame's eight parts, each with its cut of the frame's shadow: MinimapKit's, with the heavy frames)

-- the square map with no border ("None"): the map's own edge shaded, KitShade's
-- synthetic square on a plain frame over the map (in the map's container, as
-- the border frame; on the map's shown part, M:MapFrame), its partners shown
-- and hidden with it; made the first time that look shows
function Shade.Bare(show)
	local bare = skin and skin.bare
	if not show then
		if bare then
			bare:Hide()
		end
		return
	end
	if not bare then
		if not (skin and Shade.Element()) then
			return
		end
		bare = CreateFrame("Frame", nil, Minimap:GetParent() or MinimapCluster)
		bare:EnableMouse(false)
		skin.bare = bare
		Shade.Add(bare, { shape = "shade/square" })
	end
	local shown = M:MapFrame()
	if bare.on ~= shown then
		bare.on = shown
		bare:ClearAllPoints()
		bare:SetAllPoints(shown)
	end
	bare:Show()
end

-- the partners drawn by the shade frame fitted again next frame, where their
-- frames' scales parted
function Shade.Refit()
	if Shade.el and Kit.ShadowRefit then
		Kit:ShadowRefit(true)
	end
end

--------------------------------------------------------------------------------
-- The map's size (0.15.0): Width x Height, a square map cropped
--------------------------------------------------------------------------------
-- The game draws the map on a square canvas (sized to anything else, its
-- terrain slides away from the player's arrow as it zooms). So the map stays
-- square, max(W, H) on a side (the round map: W), and a mask shows W x H of
-- it: a band across its middle, the short side in whole 256ths of the long
-- one (a file per step, Tools/make_minimap_masks.py; never under half: a
-- step under the sliders' 2 even at 400, so every step of Height shows), the
-- map's hit rect inset to the band, so a click on the hidden part goes
-- through to the world. The proxy (M:MapFrame) is the shown part: what
-- stands round the map hangs from it. The canvas sized, the picture is drawn
-- again by a zoom there and back (the game keeps drawing it at the old size
-- until the zoom changes: the map small in a corner).
-- Held while this module is on:
--   the container's scale at 1 (Edit Mode's Size; its SetScale hook, Hook
--   below), Size.editScale keeping Edit Mode's own, given back when off;
--   the container the game's margins round the shown map (its size less the
--   map's as the game laid them: 215 x 253 round 198), and the cluster laid
--   round its children as the game's layout frame lays it (LayCluster), so
--   Edit Mode's selection box is round the map and the game's own layout,
--   whenever it runs, finds the cluster as it is;
--   the zoom buttons and the day / night dial where they stood on the game's
--   map, in proportion to the shown part, the ring sized from it, and the
--   player's coordinates under its bottom.
-- The group finder's eye stays where Edit Mode puts it (an Edit Mode system:
-- Edit Mode owns its place; on the map's edge at 198, a player drags it in
-- Edit Mode for another size).
-- A size is set only when it differs from the frame's own (by more than
-- SLACK: the client keeps sizes as 32-bit floats); nothing runs a frame by
-- itself. Out of combat (Kit:WhenOutOfCombat): a frame anchored to the map
-- may be a protected one of another addon's.
local Size = {
	STEPS = 256,
	SLACK = 0.01,
	MASK = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Masks\\Minimap\\",
	-- the dial's centre from the map's at 100 % (Blizzard_Minimap/Camelot/
	-- Diel.lua: 63, 72 from the cluster's centre; the container hangs 10
	-- right of the cluster's top middle, 30 down, and the cluster laid round
	-- its children is 27 taller than it -- its bottom 3 under the cluster's,
	-- measured in game (Core/LayoutFit.lua's model): 53, 88.5 whatever the
	-- container's height); its place on the cluster, the game's (Diel.lua's
	-- AnchorX, AnchorY)
	DIAL_X = 53, DIAL_Y = 88.5, DIAL_HOME_X = 63, DIAL_HOME_Y = 72,
	DIAL_INSET = 3,      -- (0.22.0) the square map's dial: this far inside its top right corner (under the zone header)
	masks = {},          -- [key] = a mask's path, made once
	bounds = {},         -- LayCluster's extents, reused
	file = nil,          -- the crop's mask, nil: the whole square
	home = nil,          -- the game's own, read before anything is changed (Size.Home)
	editScale = nil,     -- Edit Mode's Size (the container's scale) as the game last set it
	holding = false,     -- the container's scale is being set from here: its hook stands aside
	held = false,        -- this module's size is laid (Release puts the game's back)
	dialDirty = true,    -- the game placed the dial again (Edit Mode's Size): placed once more
	dialHeld = false,    -- the dial is placed from here (Size.Place)
	dialAt = {},         -- (0.22.0) where it was last placed from here: point, rel, x, y (Size.Dial)
	zoomHeld = false,    -- the zoom buttons too
	NO_ZOOM = {},        -- (2.1.116) none of them placed here: the chart holds them (Size.Place)
	coordsHeld = false,  -- the player's coordinates too
}

-- two sizes the same to the client (it keeps them as 32-bit floats: 217.8
-- set reads back 217.8000030517578)
local function Same(a, b)
	return a ~= nil and b ~= nil and math.abs(a - b) <= Size.SLACK
end

-- the Width and Height asked for, each in the sliders' range (the round
-- map: W x W)
function Size.Wanted()
	local db = M.db
	local w = Num(db and db.width) or MAP_BASE
	local h = Num(db and db.height) or MAP_BASE
	if not Square() then
		w = math.min(MAP_MAX, math.max(MAP_MIN, w))
		return w, w
	elseif Border().sheet then
		local bw, bh = Size.Book(w, h, db and db.sizeOwn)
		if bw then
			return bw, bh
		end
	end
	return math.min(MAP_MAX, math.max(MAP_MIN, w)), math.min(MAP_MAX, math.max(MAP_MIN, h))
end

-- (2.1.117) the Book frame's map for the saved Width and Height and the player's own flag: ChatGPT's painting is made
-- for a map MAP_WIDE wide, its height following its width (the painting's opening, MinimapKit's ChartRatio). Its
-- Width the saved one when it is the player's own -- `sizeOwn`, set by the sliders and the old Size's takeover; a size
-- that is not the old default 198 x 198 was the player's before the flag was kept --, else MAP_WIDE. nil without the
-- painting (Oldschool's minimap not loaded)
function Size.Book(w, h, own)
	local k = dresser and dresser.ChartRatio and dresser:ChartRatio()
	if not k then
		return nil
	end
	if not (own or math.abs(w - MAP_BASE) > 0.5 or math.abs(h - MAP_BASE) > 0.5) then
		w = MAP_WIDE
	end
	w = math.min(MAP_MAX, math.max(MAP_MIN, w))
	return w, math.min(MAP_MAX, math.max(MAP_MIN, w * k))
end

-- the sliders' Width (i 1) or Height (i 2): the map's as it is laid while this module is on, else the saved one
function SizeShown(db, i)
	local v = db and db[i == 1 and "width" or "height"]
	if M.isEnabled and db == M.db then
		local w, h = Size.Wanted()
		v = i == 1 and w or h
		v = MAP_MIN + math.floor((v - MAP_MIN) / MAP_STEP + 0.5) * MAP_STEP
	end
	return v
end

-- (2.1.117) the map's Width and Height for a reader of settings (read(module, key) -> value, read(module) -> whether
-- it is on: Core/LayoutFit.lua's Inputs, the live settings or the installer's target), by Size.Wanted's rule: the
-- round map W x W, the Book frame's (Size.Book) while the painted Minimap dresses a square map in it
function M.MapSizeFor(read)
	local w = tonumber(read("MinimapPanel", "width")) or MAP_BASE
	local h = tonumber(read("MinimapPanel", "height")) or MAP_BASE
	local kit = read("MinimapKit") and true or false
	if kit and read("MinimapPanel", "shape") == "round" then
		return w, w
	end
	if kit and (read("MinimapPanel", "squareBorder") or "book") == "book" then
		local bw, bh = Size.Book(w, h, read("MinimapPanel", "sizeOwn"))
		if bw then
			return bw, bh
		end
	end
	return w, h
end

-- the canvas's side, the shown part's width and height, and the mask that
-- crops the canvas to it (nil: the whole square)
function Size.Crop(w, h)
	local s = math.max(w, h)
	local steps = Size.STEPS
	local n = math.floor(math.min(w, h) / s * steps + 0.5)
	n = math.max(steps / 2, math.min(steps, n))
	if n >= steps then
		return s, s, s, nil
	end
	local cut = s * n / steps
	local key = (w > h and "h" or "v") .. n
	local file = Size.masks[key]
	if not file then
		file = Size.MASK .. key
		Size.masks[key] = file
	end
	if w > h then
		return s, s, cut, file
	end
	return s, cut, s, file
end

-- a frame's size when it reads plainly
local function PlainSize(f)
	local ok, w, h = pcall(f.GetSize, f)
	return ok and Num(w) or nil, ok and Num(h) or nil
end

-- a frame's one point, `point` on the same point of the map, as the game
-- lays it: its offsets, else nil
local function OnPoint(b, map, point)
	local okN, n = false, nil
	if b and b.GetNumPoints then
		okN, n = pcall(b.GetNumPoints, b)
	end
	if not (okN and n == 1) then
		return nil
	end
	local p, rel, rp, x, y = b:GetPoint(1)
	x, y = Num(x), Num(y)
	if p == point and rp == point and rel == map and x and y then
		return x, y
	end
	return nil
end

-- The game's own, read once before anything here changes them: the map's
-- and the container's sizes (the container's margins round the map), the
-- zoom buttons' places on the map's middle, the player's coordinates under
-- its bottom (Minimap.xml: the container's PlayerCoords), the dial
function Size.Home(map, c)
	if Size.home then
		return Size.home
	end
	local home = { zoom = {} }
	local mw, mh = PlainSize(map)
	local cw, ch = PlainSize(c)
	home.mapW, home.mapH = (mw and mw > 0) and mw or MAP_BASE, (mh and mh > 0) and mh or MAP_BASE
	home.cw, home.ch = (cw and cw > 0) and cw or 215, (ch and ch > 0) and ch or 253
	home.padW, home.padH = math.max(0, home.cw - home.mapW), math.max(0, home.ch - home.mapH)
	for _, key in ipairs({ "ZoomIn", "ZoomOut", "ZoomHitArea" }) do
		local b = map[key]
		local x, y = OnPoint(b, map, "CENTER")
		if x then
			home.zoom[#home.zoom + 1] = { frame = b, x = x, y = y }
		end
	end
	local coords = c.PlayerCoords or map.PlayerCoords
	local x, y = OnPoint(coords, map, "BOTTOM")
	if x then
		home.coords = { frame = coords, x = x, y = y }
	end
	local dial = MinimapCluster and MinimapCluster.DielFrame
	if dial and dial.SetScale then
		home.dial = { frame = dial }
	end
	Size.home = home
	return home
end

-- The shown part: a plain frame on the map's middle, in the map's container
function Size.Proxy()
	local p = Size.proxy
	if not p then
		p = CreateFrame("Frame", nil, Minimap:GetParent() or MinimapCluster)
		p:EnableMouse(false)
		p.ignoreInLayout = true   -- (never part of a layout frame's size, as the kit's holders)
		p:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
		p:SetSize(MAP_BASE, MAP_BASE)
		Size.proxy = p
	end
	return p
end

-- What stands round the map hangs from this: the map's shown part while this
-- module holds its size, else the game's map itself
function M:MapFrame()
	local p = Size.proxy
	if active and Size.held and p then
		return p
	end
	return Minimap
end

-- (2.1.117) The other addons' minimap buttons on the map's edge (Services' AddOns section, M:AddonButtonsOnMap: an
-- addon lays its button for the map it reads then, the game's 198 wide round one at the login, and nothing laid it
-- again once the map took its Width, Height and shape -- 26 inside a 250 wide map). Told before the map's size or
-- crop changes ("see": each button's place kept with the map it was laid for) and once its size, crop or shape
-- answer is new ("lay"); a relayout that changes none of them tells nothing. Services on or off.
local Edge = { key = nil }

function Edge.Tell(step)
	local services = MelloUI:GetModule("Services")
	if services and services.AddonButtonsOnMap then
		services:AddonButtonsOnMap(step)
	end
end

function Edge.Laid()
	local mw, mh = PlainSize(Minimap)
	local sw, sh = PlainSize(M:MapFrame())
	local shapeFn = rawget(_G, "GetMinimapShape")
	local ok, shape = false, nil
	if type(shapeFn) == "function" then
		ok, shape = pcall(shapeFn)   -- (another addon's answer, perhaps)
	end
	shape = ok and MelloUI.Safe.Text(shape) or "ROUND"
	local key = string.format("%.1f %.1f %.1f %.1f %s", mw or 0, mh or 0, sw or 0, sh or 0, shape)
	if key ~= Edge.key then
		Edge.key = key
		Edge.Tell("lay")
	end
end

-- The container's scale set to `to` from here; `keep`: its place on the
-- screen kept (the game anchors it by offsets over its scale: its
-- SetHeaderUnderneath)
function Size.Rescale(c, to, keep)
	local okS, from = pcall(c.GetScale, c)
	from = okS and Num(from) or nil
	if not (from and from > 0) or math.abs(from - to) < 1e-6 then
		return false
	end
	local p, rel, rp, x, y
	if keep then
		local okN, n = pcall(c.GetNumPoints, c)
		if okN and n == 1 then
			p, rel, rp, x, y = c:GetPoint(1)
			x, y = Num(x), Num(y)
		end
	end
	Size.holding = true
	c:SetScale(to)
	Size.holding = false
	if p and x and y then
		c:ClearAllPoints()
		c:SetPoint(p, rel, rp, x * from / to, y * from / to)
	end
	return true
end

-- a map's picture drawn again at its new size: a zoom there and back, now
-- and once more on the next frame (should the game take the new size only
-- when it draws)
function Size.Blink(map)
	local okZ, z = pcall(map.GetZoom, map)
	z = okZ and Num(z) or nil
	if not z then
		return
	end
	pcall(map.SetZoom, map, z > 0 and 0 or 1)
	pcall(map.SetZoom, map, z)
end

function Size.BlinkLater()
	if Minimap then
		Size.Blink(Minimap)
	end
end

function Size.Redraw(map)
	Size.Blink(map)
	if Kit.NextFrame then
		Kit:NextFrame("Minimap redraw", Size.BlinkLater)
	end
end

-- the extents of the cluster's layout children among `...` (LayCluster), in
-- the cluster's units at `es` (its effective scale)
function Size.Extents(c, es, ...)
	local b = Size.bounds
	local Secret = MelloUI.Safe.IsSecret
	for i = 1, select("#", ...) do
		local r = select(i, ...)
		local okV, shown = pcall(r.IsShown, r)
		shown = okV and not Secret(shown) and shown
		if (shown or r.includeAsLayoutChildWhenHidden) and not r.ignoreInLayout
			and (not c.ignoreAllChildren or r.includeInLayout) then
			-- (on the screen over the cluster's scale; the game's
			-- GetUnscaledFrameRect: an unreadable rect is 1, 1, 1, 1)
			local l, bo, r2, t = MelloUI.Safe.ScreenRect(r)
			if l then
				l, bo, r2, t = l / es, bo / es, r2 / es, t / es
			else
				l, bo, r2, t = 1, 1, 2, 2
			end
			b.L, b.R = b.L and math.min(b.L, l) or l, b.R and math.max(b.R, r2) or r2
			b.B, b.T = b.B and math.min(b.B, bo) or bo, b.T and math.max(b.T, t) or t
		end
	end
end

-- one side as the game's layout frame sizes it (LayoutFrame.lua GetSize)
local function LaidSide(desired, fixed, lo, hi)
	lo = Num(lo) or desired
	hi = math.max(Num(hi) or desired, lo)
	return Num(fixed) or math.min(math.max(desired, lo), hi)
end

-- The cluster laid round its shown children as the game's layout frame lays
-- it (Blizzard_SharedXML/LayoutFrame.lua ResizeLayoutMixin:Layout: from a 1
-- x 1 start, the extents of its children and regions not ignored in the
-- layout, plus its widthPadding / heightPadding), once the container took
-- its size here. Only its size is set: no field of the game's frames is
-- written and none of its layout code runs from here (run from an addon, it
-- would run tainted).
function Size.LayCluster()
	local c = MinimapCluster
	if not (c and c.SetSize and c.GetChildren) then
		return
	end
	local okE, es = pcall(c.GetEffectiveScale, c)
	es = okE and Num(es) or nil
	if not (es and es > 0) then
		return
	end
	local fw, fh = c.fixedWidth, c.fixedHeight
	if Num(fw) and Num(fh) then
		c:SetSize(fw, fh)
		return
	end
	c:SetSize(1, 1)
	local b = Size.bounds
	b.L, b.R, b.B, b.T = nil, nil, nil, nil
	Size.Extents(c, es, c:GetChildren())
	Size.Extents(c, es, c:GetRegions())
	local w, h = 1, 1
	if b.L then
		w = (b.R - b.L) + (Num(c.widthPadding) or 0)
		h = (b.T - b.B) + (Num(c.heightPadding) or 0)
	end
	c:SetSize(LaidSide(w, fw, c.minimumWidth, c.maximumWidth), LaidSide(h, fh, c.minimumHeight, c.maximumHeight))
end

-- the zoom buttons, the dial and the ring where they stood on the game's map,
-- in proportion to the shown part (cw x ch), the player's coordinates under
-- its bottom (the canvas's is lower on a wide map, s tall)
function Size.Place(home, cw, ch, s, force)
	local map = Minimap
	local kx, ky = cw / home.mapW, ch / home.mapH
	if force then
		-- (the game's own places untouched at the game's size)
		local moved = not (Same(cw, home.mapW) and Same(ch, home.mapH))
		if moved or Size.zoomHeld then
			Size.zoomHeld = moved
			-- (2.1.116: not while the chart holds the zoom buttons on its brass caps; it puts them back as it lets go)
			for _, z in ipairs(ChartOn() and Size.NO_ZOOM or home.zoom) do
				z.frame:ClearAllPoints()
				z.frame:SetPoint("CENTER", map, "CENTER", z.x * kx, z.y * ky)
			end
		end
		local coords = home.coords
		local cut = not Same(ch, s)
		if coords and (cut or Size.coordsHeld) then
			Size.coordsHeld = cut
			coords.frame:ClearAllPoints()
			coords.frame:SetPoint("BOTTOM", cut and Size.Proxy() or map, "BOTTOM", coords.x, coords.y)
		end
		-- (the painted ring: MinimapKit's, sized from the shown part)
		if Dress.on then
			dresser:RingSize(cw, ch)
		end
	end
	-- (onelook D7) the game's own ring without the painted skin, on every lay
	if not (Dress.on or Dress.Pending()) then
		Size.RingFit()
	end
	Size.Dial(home, cw, ch)
end

-- (onelook D7; one look, the user, 2026-10-16: the modern map is square) the game's own ring, MinimapCompassTexture
-- and its underlay (the rotated mode's), faded while the painted skin is off (Kit:Fade: the kit's one registry of
-- faded game art); never sized, never Show()n (the game hides the underlay in the fixed mode)
function Size.RingFit()
	Kit:Fade(MinimapCompassTexture)
	Kit:Fade(MinimapCompassTextureUnderlay)
end

-- the game's ring as the game had it (this module off, or the painted skin taking the map)
function Size.RingRelease()
	Kit:Unfade(MinimapCompassTexture)
	Kit:Unfade(MinimapCompassTextureUnderlay)
end

-- The dial (the game's day / night cycle, MinimapCluster.DielFrame): the game's own while the round map is at its own
-- size and Edit Mode's Size at 100 % (nothing to follow), else taken over at 100 %: on the round map where the game's
-- stood, in proportion to the shown part; (0.22.0; the user, 2026-10-14, the moon on the zone header's foot: "fix this
-- moon icon ... and place it in the top right corner to not overlapp with the other borders and headers") on the
-- square map in the shown part's top right corner, under the zone header where it hangs over the map (Size.Drop),
-- DIAL_INSET clear of both. Looked at again with the column's next-frame pass (Column.Fire), the frame then laid.
function Size.Dial(home, cw, ch)
	local dial = home and home.dial
	if not (dial and cw and ch) then
		return
	end
	local square = Square()
	local ek = Size.editScale
	if not (square or not (Same(cw, home.mapW) and Same(ch, home.mapH)) or (ek and math.abs(ek - 1) > 1e-6)) then
		return
	end
	local f = dial.frame
	local point, rel, x, y
	if square then
		rel = Size.Proxy()
		point, x = "TOPRIGHT", -Size.DIAL_INSET
		y = -(Size.DIAL_INSET + Size.Drop(rel, f))
	else
		rel, point = Minimap, "CENTER"
		x, y = Size.DIAL_X * cw / home.mapW, Size.DIAL_Y * ch / home.mapH
	end
	-- (written only when its place is new or the game placed it again: a relayout that changes nothing writes
	-- nothing -- the cover-not-overwrite rule)
	local at = Size.dialAt
	if not Size.dialDirty and Size.dialHeld and at.point == point and at.rel == rel and Same(at.x, x)
		and Same(at.y, y) then
		return
	end
	Size.dialDirty, Size.dialHeld = false, true
	at.point, at.rel, at.x, at.y = point, rel, x, y
	f:SetScale(1)
	f:ClearAllPoints()
	f:SetPoint(point, rel, point, x, y)
end

-- how far the zone header hangs below the top of `p`, in `f`'s units: the lower of the game's band and the kit's plate
-- on it (1.4 x its height while the kit dresses it), each that shows and can be read plainly (0: clear of both)
function Size.Drop(p, f)
	local _, _, _, top = MelloUI.Safe.ScreenRect(p)
	local ok, s = pcall(f.GetEffectiveScale, f)
	s = ok and Num(s) or nil
	if not (top and s and s > 0) then
		return 0
	end
	local low = top
	local band = Band()
	local plate = Dress.on and dresser:BandPlate() or nil
	for _, over in ipairs({ band or false, plate or false }) do
		if over and over.IsShown and over:IsShown() then
			local _, bottom = MelloUI.Safe.ScreenRect(over)
			if bottom and bottom < low then
				low = bottom
			end
		end
	end
	return (top - low) / s
end

-- This module's size laid (Width x Height)
function Size.Apply()
	local map = Minimap
	local c = map and map:GetParent()
	if not (c and c ~= MinimapCluster and c.SetScale) then
		return
	end
	local home = Size.Home(map, c)
	-- Edit Mode's Size held at 100 % (a scale found here is the game's)
	local okS, k = pcall(c.GetScale, c)
	k = okS and Num(k) or nil
	if k and (Size.editScale == nil or math.abs(k - 1) > 1e-6) then
		Size.editScale = k
	end
	local moved = Size.Rescale(c, 1, true)
	local w, h = Size.Wanted()
	local s, cw, ch, file = Size.Crop(w, h)
	local mw, mh = PlainSize(map)
	local force = not Size.held or cw ~= Size.cw or ch ~= Size.ch
	if force or not (Same(mw, s) and Same(mh, s)) then
		Edge.Tell("see")   -- (2.1.117: the addons' buttons, before the map changes under them)
	end
	if not (Same(mw, s) and Same(mh, s)) then
		map:SetSize(s, s)
		Size.Redraw(map)
	end
	Size.file = file
	local p = Size.Proxy()
	if force then
		Size.cw, Size.ch = cw, ch
		local ix, iy = (s - cw) / 2, (s - ch) / 2
		pcall(map.SetHitRectInsets, map, ix, ix, iy, iy)
		p:SetSize(cw, ch)
	end
	Size.held = true
	local pw, ph = PlainSize(c)
	if not (Same(pw, cw + home.padW) and Same(ph, ch + home.padH)) then
		c:SetSize(cw + home.padW, ch + home.padH)
		moved = true
	end
	Size.Place(home, cw, ch, s, force)
	if moved then
		Size.LayCluster()
	end
end

-- The game's own back (this module switched off)
function Size.Release()
	Size.RingRelease()
	local map = Minimap
	local c = map and map:GetParent()
	local home = Size.home
	if not (Size.held and home and c) then
		return
	end
	Edge.Tell("see")   -- (2.1.117: the addons' buttons, before the map changes under them)
	Size.held, Size.cw, Size.ch, Size.file = false, nil, nil, nil
	local mw, mh = PlainSize(map)
	if not (Same(mw, home.mapW) and Same(mh, home.mapH)) then
		map:SetSize(home.mapW, home.mapH)
		Size.Redraw(map)
	end
	pcall(map.SetHitRectInsets, map, 0, 0, 0, 0)
	if Size.zoomHeld then
		Size.zoomHeld = false
		for _, z in ipairs(home.zoom) do
			z.frame:ClearAllPoints()
			z.frame:SetPoint("CENTER", map, "CENTER", z.x, z.y)
		end
	end
	local coords = home.coords
	if coords and Size.coordsHeld then
		Size.coordsHeld = false
		coords.frame:ClearAllPoints()
		coords.frame:SetPoint("BOTTOM", map, "BOTTOM", coords.x, coords.y)
	end
	-- the dial as the game places it for Edit Mode's Size (Camelot/Diel.lua's
	-- SetEditModeScale: its scale never under 1, its offsets from the
	-- cluster's centre shrunk below 100 %), that Size perhaps set while the
	-- dial was held here
	local dial = home.dial
	if dial and Size.dialHeld then
		local k = Size.editScale or 1
		local kk = math.min(1, k)
		dial.frame:SetScale(math.max(1, k))
		dial.frame:ClearAllPoints()
		dial.frame:SetPoint("CENTER", MinimapCluster, "CENTER", Size.DIAL_HOME_X * kk, Size.DIAL_HOME_Y * kk)
	end
	Size.dialDirty, Size.dialHeld = true, false
	c:SetSize(home.cw, home.ch)
	Size.Rescale(c, Size.editScale or 1, true)
	Size.LayCluster()
end

-- The size laid or put back, out of combat (a fight's: Size.Later, below,
-- when it is over)
function Size.Lay()
	if not (active or Size.held) then
		return
	end
	if InCombatLockdown() then
		Kit:WhenOutOfCombat(Size.Later, "Minimap size")
		return
	end
	if active then
		Size.Apply()
	else
		Size.Release()
	end
end

-- The Size MelloUI's own layout wrote, not the player: until 0.14.0 the
-- layout fit (Core/LayoutFit.lua F5m) set 150 %, or a 10 % step down to the
-- approved layout's 90 % on a smaller screen -- the map "far too big" (user,
-- 2026-09-28). So a whole 10 % step from 90 to 150 % while the Edit Mode
-- layout in use is MelloUI's own ("MelloUI", or "MelloUI 1920x1080" on
-- another screen; unreadable: while the installer or the reskin put it in,
-- UIModifications' layoutApplied). A player's own Size in MelloUI's layout
-- reads the same and is not kept: the map at its normal size then.
function Size.Fitted(k)
	local step = k * 10
	if k < 0.895 or k > 1.505 or math.abs(step - math.floor(step + 0.5)) > 0.01 then
		return false
	end
	local ok, state = pcall(MelloUI.EditModeState, MelloUI)
	local name = ok and type(state) == "table" and state.activeName or nil
	if type(name) == "string" then
		return name == "MelloUI" or name:find("^MelloUI %d+x%d+$") ~= nil
	end
	local umdb = MelloUI:GetModuleDB("UIModifications")
	return type(umdb) == "table" and umdb.layoutApplied == true
end

-- The old Size taken over once (0.15.0): until 0.14.0 the map's size was
-- Edit Mode's Size (the container's scale). A player who set a Size that is
-- not 100 % keeps the map's size on the screen: Width and Height 198 x Size,
-- on the sliders' steps (within a unit; whole units the client keeps exactly
-- in its 32-bit sizes, and the slider shows as they are). The Size
-- MelloUI's own layout wrote is not taken over (Size.Fitted). Once
-- (`sizeMigrated`, this machine's, never in a profile), and never after a
-- size of the player's own.
function Size.Migrate(k)
	local db = M.db
	if type(db) ~= "table" or db.sizeMigrated then
		return false
	end
	db.sizeMigrated = true
	k = Num(k)
	if not (k and k > 0) or math.abs(k - 1) < 0.005 or Size.Fitted(k) then
		return false
	end
	local v = MAP_MIN + math.floor((MAP_BASE * k - MAP_MIN) / MAP_STEP + 0.5) * MAP_STEP
	v = math.min(MAP_MAX, math.max(MAP_MIN, v))
	db.width, db.height = v, v
	db.sizeOwn = true   -- (2.1.117: a Size the player had set: theirs under the Book frame too, Size.Book)
	return true
end

-- the container's scale as it reads now (the game's while this module has
-- not held it)
function Size.ContainerScale()
	local c = Minimap and Minimap:GetParent()
	if not (c and c ~= MinimapCluster and c.GetScale) then
		return nil
	end
	local ok, k = pcall(c.GetScale, c)
	return ok and Num(k) or nil
end

-- the login settled with nothing taken over yet: Edit Mode's layout is in,
-- its Size is the one the game last set (or found before it was held)
function Size.MigrateLate()
	if active and Size.Migrate(Size.editScale or Size.ContainerScale()) then
		-- a new size: laid as one set on the sliders -- the Services row as
		-- wide as the map, the frame round both (Size.Changed)
		Size.Changed()
	end
end

-- at the switch-on, before the size is held: a scale that is not 1 is Edit
-- Mode's (the game's own is 1 until Edit Mode's layout is in); after the
-- login, whatever it is; during it, 1 waits for Edit Mode (its SetScale
-- hook) or for the login to settle
function Size.Start()
	local db = M.db
	if type(db) ~= "table" or db.sizeMigrated then
		return
	end
	local k = Size.ContainerScale()
	if k and (math.abs(k - 1) > 1e-6 or not MelloUI:LoggingIn()) then
		Size.Migrate(k)
	else
		MelloUI:AfterLogin(Size.MigrateLate, "Minimap: the size's late migration")
	end
end

--------------------------------------------------------------------------------
-- The square minimap
--------------------------------------------------------------------------------

local savedShapeFn = nil   -- another addon's GetMinimapShape, put back when round

local function SetMask(square)
	local map = Minimap
	if not map then
		return
	end
	-- (square: cropped to the Width x Height, Size.Crop)
	local file = square and (Size.file or SQUARE_MASK) or ROUND_MASK
	pcall(map.SetMaskTexture, map, file)
	-- a dungeon's own map (Blizzard_HybridMinimap) masks with a circle of its own
	local hybrid = _G.HybridMinimap
	if hybrid and hybrid.CircleMask then
		pcall(hybrid.CircleMask.SetTexture, hybrid.CircleMask, square and (Size.file or SQUARE_MASK) or HYBRID_ROUND_MASK)
	end
	if square then
		if not M.shapeFn then
			M.shapeFn = function() return "SQUARE" end
		end
		if _G.GetMinimapShape ~= M.shapeFn then
			savedShapeFn = _G.GetMinimapShape
			_G.GetMinimapShape = M.shapeFn
		end
	elseif M.shapeFn and _G.GetMinimapShape == M.shapeFn then
		_G.GetMinimapShape = savedShapeFn
		savedShapeFn = nil
	end
end

-- The square border's frame on the map, one level above it (the ring's place)
local function BorderFrame()
	if skin.square then
		return skin.square
	end
	-- in the map's own container (Edit Mode's Size scaled that, not the
	-- cluster: a frame on the cluster kept its size while the map grew --
	-- user, 2026-09-23: "using the Editmode scaling break the map size";
	-- held at 100 % since 0.15.0, the map sized by Width and Height)
	local f = CreateFrame("Frame", nil, Minimap:GetParent() or MinimapCluster)
	f:SetFrameLevel(Minimap:GetFrameLevel() + 1)
	f:EnableMouse(false)
	f.parts = {}
	for _, key in ipairs({ "tl", "t", "tr", "l", "r", "bl", "b", "br" }) do
		f.parts[key] = f:CreateTexture(nil, "ARTWORK")
	end
	f.nine = {}   -- [prefix] = a Kit:NineSlice skin, made on first use
	f:Hide()
	skin.square = f
	return f
end

-- (a rail family's depths and gem reach, and a frame picture cut into nine on the square frame -- the kit's one
-- cutter, Kit:CutNine: MinimapKit's, with the painted borders)

-- the merge's measures: the divider band's height (UI px: the header rail
-- stands in it, its opaque part 4 less, its gem caps a hair over the map's
-- edge; the bar under it, with either Button Layout)
local DIVIDER_H = 26
-- the rail's ends kept clear of its gem caps: where the clock stood on the
-- Services plate, and where the name and Route's line stand on the rail
local RAIL_PAD = DIVIDER_H * 1.6

-- Whether the Services bar joins the square map's frame (Services asks too): this module on, the square map, Merge
-- With Services, and a border it merges with (the Chat panel; with the painted skin a rail family or, 0.20.1, a
-- style of the border library's, laid as one -- LaySquare). (onelook D7: never the kit's cover)
function M:WantsServices()
	if not (active and M.db and Square() and M.db.servicesMerge ~= false) then
		return false
	end
	local b = Border()
	-- (2.1.116: the chart's rail under it -- Services asks M:ServicesChart for its look)
	return b.panel or b.chart or b.prefix ~= nil or (b.style ~= nil and Kit.BorderStyles ~= nil and Kit.BorderStyles[b.style] ~= nil)
		or false
end

-- (2.1.116) Services' row on the chart's rail under the frame: nil unless the chart is laid; else the dresser's numbers
-- for it (the frame's width, the slots' size, how many a row: MinimapKit's ChartServices) -- merged, or (2.1.117; the
-- brain's decision 6, 2026-12-09) not merged on the Book frame's own bar under its closed frame (nil in the chart's
-- other looks: Services' own row)
function M:ServicesChart()
	if not (ChartOn() and skin and skin.square) then
		return nil
	end
	return dresser:ChartServices(skin.square, not self:WantsServices())
end

-- (2.1.116) the chart's rail and slots off Services' bar and buttons (its row laid another way)
function M:ServicesUnchart()
	if dresser and dresser.ChartUnservice then
		dresser:ChartUnservice()
	end
end

-- (2.1.116) the line under the map (Route's distance, the coordinates) on the chart's parchment: its text in ink
function M:ColumnInk()
	return ChartOn() and dresser:ChartInk() or false
end

-- (2.1.116) a string of that line (Route's distance, Core/Coords.lua's coordinates) in ink while it lies on the
-- chart's parchment, in its own colour again after (QuestInk: the colour its owner gives it followed meanwhile). Asked
-- where its owner places it (the bus's 'column'); -> whether it is inked
local columnInked = setmetatable({}, { __mode = "k" })
function M:ColumnInkText(fs)
	local QI = MelloUI.QuestInk
	local on = self:ColumnInk()
	if not (fs and QI) or (columnInked[fs] or false) == on then
		return on
	end
	columnInked[fs] = on or nil
	QI.WatchColour(fs)
	if on then
		QI.Ink(fs, "auto")
	else
		QI.Plain(fs)
		fs:SetTextColor(QI.GameColour(fs))
	end
	return on
end

-- What Services says of its row under the map (the contract Services fills,
-- read at call time): `groups`, true while its buttons stand as ONE row of
-- groups (the merged frame's divider rail then shares its rail with Route's
-- distance line, its "Services" name kept, and the clock goes to the zone
-- band's right end), and the row's `height` in the
-- bar's own units (nil: the bar's own height). Services:ColumnRow() -> groups,
-- height; until Services has it: not groups, the bar's height.
local function ServicesRow()
	local services = MelloUI:GetModule("Services")
	if services and services.isEnabled and services.ColumnRow then
		local ok, groups, height = pcall(services.ColumnRow, services)
		if ok then
			height = MelloUI.Safe.Number(height)
			return groups == true, (height and height > 0) and height or nil
		end
	end
	return false, nil
end

-- the stone between the map and the merged bar: the band the divider's rail
-- stands in, the bar right under it (the "Services" name on the rail with
-- either Button Layout; over the row of groups it shares the rail with
-- Route's distance line: the same height)
function M:DividerHeight()
	return DIVIDER_H
end

-- the stone of the frame's family, under the divider and the bar (0.20.1: a library style's -- its rails alone, no
-- tiling stone of its own -- the window frame's)
local function BodyOf(b)
	return (b and b.prefix or "window/frame") .. "_body"
end
function M:BodyPiece()
	local b = Border()
	if b.panel then
		return false   -- (0.24.0: the Chat panel shows through, no stone; onelook D7: so does a painted border's fallback)
	end
	return BodyOf(b)
end

local function ServicesBar()
	local bar = _G.MelloUIServicesBar
	if bar and bar:IsShown() then
		return bar
	end
	return nil
end

-- The divider: the frame's stone across the map's width under it, the header
-- rail on it (its gem caps at the ends) with "Services" in the title face
-- (with either Button Layout: LayoutDivider)
local function Divider(f)
	if skin.divider then
		return skin.divider
	end
	local d = CreateFrame("Frame", nil, f)
	d:SetFrameLevel(f:GetFrameLevel() + 1)
	d:EnableMouse(false)
	d.stone = d:CreateTexture(nil, "BACKGROUND")
	d.stone:SetAllPoints(d)
	local ok, plate = pcall(Kit.Strip, Kit, d, "lists/header", { scale = Kit.scale })
	d.plate = ok and plate or nil
	-- the name on a layer above the plate (the plate is a child frame of the
	-- divider and drew over the divider's own text)
	d.textLayer = CreateFrame("Frame", nil, d)
	d.textLayer:SetAllPoints(d)
	d.textLayer:SetFrameLevel(d:GetFrameLevel() + 4)
	d.text = d.textLayer:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
	d.text:SetText(MelloUI.Widgets.Tr("Services"))
	d:Hide()
	skin.divider = d
	return d
end

-- a region's width when it reads plainly, else `fallback`
local function PlainWidth(region, fallback)
	if not region then
		return fallback
	end
	local ok, w = pcall(region.GetWidth, region)
	w = ok and MelloUI.Safe.Number(w) or nil
	return (w and w > 0) and w or fallback
end

-- `groups`: Services' one row of groups (layout E; user, 2026-09-25: "it
-- does not have the separation line between the minimap and the services
-- tab"): the same rail with its two gem caps and its "Services" name
-- between the map and the row, the name sharing the rail with Route's
-- distance line (M.RailName; the clock is on the zone band then)
local function LayoutDivider(f, b, groups)
	local d = Divider(f)
	local map = M:MapFrame()
	d:ClearAllPoints()
	d:SetPoint("TOPLEFT", map, "BOTTOMLEFT", 0, 0)
	d:SetPoint("TOPRIGHT", map, "BOTTOMRIGHT", 0, 0)
	d:SetHeight(DIVIDER_H)
	-- (0.24.0) on the Chat panel the chat's heading: no stone, no plate, the
	-- name at the left on a hairline (the panel shows through)
	local panel = b and b.panel and true or false
	d.panel = panel
	d.stone:SetShown(not panel)
	if not panel then
		local piece = BodyOf(b)
		if pieceNameOf[d.stone] ~= piece then
			Kit:Apply(d.stone, piece)
		end
		Kit:Retile(d.stone)
	end
	if panel and not d.hair and MelloUI.Widgets then
		local W = MelloUI.Widgets
		d.hair = W.HairSolid(d, "ARTWORK")
		d.hair:SetHeight(1)
		d.hair:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", 0, 3)
		d.hair:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", 0, 3)
	end
	if d.hair then
		d.hair:SetShown(panel)
	end
	local plate = d.plate
	if plate then
		plate:SetAlpha(panel and 0 or 1)
		local h = DIVIDER_H - 4
		local yoff = plate.FitBox and plate:FitBox(h) or 0
		plate:ClearAllPoints()
		plate:SetPoint("LEFT", d, "LEFT", 0, yoff)
		plate:SetPoint("RIGHT", d, "RIGHT", 0, yoff)
		plate:SetHeight(plate.height)
		-- its caps where it is wider than the two (a width that reads
		-- secret leaves them as they are)
		local w = plate.FitCaps and PlainWidth(d, nil)
		if w then
			plate:FitCaps(w)
		end
	end
	-- the name always stands on the rail (user, 2026-09-26: "there should be
	-- text on top of it called Services"); over Services' row of groups it
	-- shares the rail with Route's distance line (M.RailName)
	d.shares = groups and true or false
	d.nameLeft = nil   -- (laid again: M.RailName)
	d.text:Show()
	Kit:TitleFont(d.text, true)
	M.RailName()
	d:Show()
end

-- The rail's name: centred while nothing is tracked (user, 2026-09-26: "if
-- nothing is tracked, it should only say Services, text anchored to the
-- middle"); at the rail's left end while Route's distance line stands at its
-- right end. Route calls this when its line shows or hides.
function M.RailName()
	local d = skin and skin.divider
	if not (d and d.text) then
		return
	end
	local route = MelloUI:GetModule("Route")
	-- (2.1.41: the coordinates at the rail's right end too, Minimap Coordinates; Core/Coords.lua)
	local coords = rawget(MelloUI, "Coords")
	local left = (d.shares and ((route and route.DistanceLineShown and route:DistanceLineShown())
		or (coords and coords.MinimapLineHeight and coords.MinimapLineHeight()))) and true or false
	-- (0.24.0) on the Chat panel always at the left, as the chat's headings, in
	-- line with the map's edge (Route's line at the right end still)
	local where = d.panel and "panel" or left
	if d.nameLeft == where then
		return
	end
	d.nameLeft = where
	d.text:ClearAllPoints()
	if d.panel then
		d.text:SetPoint("LEFT", d, "LEFT", 0, 0)
	elseif left then
		d.text:SetPoint("LEFT", d, "LEFT", RAIL_PAD, 0)
	else
		d.text:SetPoint("CENTER", d, "CENTER", 0, 0)
	end
end

-- (0.24.0) the Chat panel: the map's margin in the panel, the zone row's
-- height over the map and the gap under it (UI units)
local PANEL = { pad = 6, title = 22, gap = 4 }

-- its parts, made at its first lay: the palette's panel on a frame of its own
-- one level UNDER the map (the border frame is a level over it: the ring's
-- place), the panel's square shade; a thin line round the map and the zone
-- row's hairline as the border frame's own regions
local function PanelParts(f)
	local p = f.panelParts
	if p then
		return p
	end
	local W = MelloUI.Widgets
	p = { lines = {} }
	local bg = CreateFrame("Frame", nil, Minimap:GetParent() or MinimapCluster)
	bg:SetFrameLevel(math.max(0, Minimap:GetFrameLevel() - 1))
	bg:EnableMouse(false)
	bg:SetAllPoints(f)
	W.Panel(bg, { on = true, alpha = 0.94, rim = "minimap" })   -- (1.2.0: the gold rim, MelloUI.Rims)
	Shade.Add(bg, { shape = "shade/square" })
	p.bg = bg
	-- (1.2.0) the column's inner lines the windows' gold hairline
	for i = 1, 4 do
		p.lines[i] = W.HairSolid(f, "ARTWORK")
	end
	p.hair = W.HairSolid(f, "ARTWORK")
	p.hair:SetHeight(1)
	-- (lk-12, stage 3; the user's pick 5A of default_windows_sketch, 2026-10-29: "keep the square map and Services,
	-- framed in the game's window border") under the Default skin the game's window frame round the panel, without a
	-- portrait (MelloUI.Skin.Window): its title bar behind the zone row, its metal at the panel's edges, one level over
	-- the fill and under the map's zone row (lifted over the map: ZoneRow); the gold rim stands down there. Laid again
	-- at a Default / Modern switch (MelloUI.Skin's follower); the sizes and places as they were
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.OwnEdge then
		Rims:OwnEdge(bg)
	end
	local Skin = rawget(MelloUI, "Skin")
	if type(Skin) == "table" and Skin.Follow and Skin.Window then
		Skin.Follow(p, function(parts, isDefault)
			if isDefault and not parts.game then
				parts.game = Skin.Window(parts.bg, { portrait = false, level = 1 })
			end
			if parts.game then
				parts.game:SetShown(isDefault and true or false)
			end
			-- (the zone row's hairline: the title bar's own foot under Default)
			parts.hair:SetShown(parts.bg:IsShown() and not isDefault)
		end)
	end
	f.panelParts = p
	return p
end

local function PanelShown(f, on)
	local p = f.panelParts
	if not p then
		return
	end
	p.bg:SetShown(on)
	-- (lk-12: under the Default skin the game's title bar's foot is the zone row's line)
	local Skin = rawget(MelloUI, "Skin")
	p.hair:SetShown(on and not (Skin and Skin.IsDefault()))
	for _, t in ipairs(p.lines) do
		t:SetShown(on)
	end
end

-- (onelook D7) the game's art of the zone band (Band's textures among `...`, its GetRegions) hidden under the
-- Chat panel's zone row, or shown again: Kit:Fade / Kit:Unfade, the kit's one registry of faded game art (the game
-- never writes their alpha per frame). Never the kit's own regions on the band (the painted plate's).
local function BandArt(hide, ...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if region and region.GetObjectType and region:GetObjectType() == "Texture" and not pieceOf[region] then
			if hide then
				Kit:Fade(region)
			else
				Kit:Unfade(region)
			end
		end
	end
end

-- (onelook D7) The zone row over the Chat panel's fill without the painted skin. The game keeps the row's frames
-- (MinimapCluster's children: the band, the zone name's button, the tracking button, the indicators, the calendar)
-- one level under the map, which stands in its container: the fill's own level, where two frames are drawn in no
-- order the client promises (the zone name went under the fill: the user, 2026-10-15). 0.24.0's painted ring lifted
-- them over the map whatever the border (MinimapKit's Build, `raised`); without it they are lifted here by the same
-- rule, the map's level + max(2, the game's offset), and put back by BandUnpanel before the painted skin takes them.
-- The game's offsets from the map's level (a click in the toplevel cluster lifts the whole tree) kept in
-- skin.zoneLevels, nothing on the game's frames; their levels only.
local ZONE_ROW = { "BorderTop", "ZoneTextButton", "Tracking", "IndicatorFrame", "GameTimeFrame" }
local function ZoneRow(lift)
	local cluster, map, kept = MinimapCluster, Minimap, skin.zoneLevels
	if not (cluster and map and (lift or kept)) then
		return
	end
	if not kept then
		kept = {}
		skin.zoneLevels = kept
	end
	local base = map:GetFrameLevel()
	for i, key in ipairs(ZONE_ROW) do
		local row
		if key == "GameTimeFrame" then
			row = _G.GameTimeFrame   -- (the calendar: the cluster's child, no key of its)
		else
			row = cluster[key]
		end
		if row then
			if lift then
				if kept[i] == nil then
					kept[i] = row:GetFrameLevel() - base
				end
				row:SetFrameLevel(base + math.max(2, kept[i]))
			elseif kept[i] then
				row:SetFrameLevel(math.max(0, base + kept[i]))
			end
		end
	end
	if not lift then
		skin.zoneLevels = nil
	end
end

-- The Chat panel's zone row: the band across the panel's top, its plate
-- hidden (the game's art faded under it as ever), the tracking button at its
-- left, the zone name after it in the title face and the game's colour, the
-- calendar at its right and the clock beside it -- on the Services rail's
-- right end while that rail shows with Services' two rows, as the frames'.
-- (onelook D7) Without the painted skin the game's band art is hidden here
-- (BandArt), the row lifted over the panel's fill (ZoneRow) and the zone
-- name's place as the game had it kept once (skin.zoneHome; both put back by
-- BandUnpanel), the name in the title face.
local function PanelBand(f, band, groups)
	local text = MinimapZoneText
	if Dress.on then
		dresser:PlateShown(false)
	else
		BandArt(true, band:GetRegions())
		ZoneRow(true)
		if text and not skin.zoneHome then
			local home = { justify = text:GetJustifyH(), width = PlainWidth(text, nil) }
			for i = 1, text:GetNumPoints() do
				home[i] = { text:GetPoint(i) }
			end
			skin.zoneHome = home
		end
		if text then
			Kit:TitleFont(text, true)
		end
	end
	skin.bandPanel = true
	local okW, fw = pcall(f.GetWidth, f)
	if not (okW and fw and not (issecretvalue and issecretvalue(fw)) and fw > 0) then
		return
	end
	local w = fw - 2 * PANEL.pad
	band:ClearAllPoints()
	band:SetPoint("CENTER", f, "TOP", 0, -PANEL.title / 2)
	band:SetWidth(w)
	local cluster = MinimapCluster
	local tracking, clock, timeButton = cluster.Tracking, _G.GameTimeFrame, _G.TimeManagerClockButton
	if tracking then
		tracking:ClearAllPoints()
		tracking:SetPoint("LEFT", band, "LEFT", 0, 0)
	end
	if clock then
		clock:ClearAllPoints()
		clock:SetPoint("RIGHT", band, "RIGHT", 0, 0)
	end
	local d = skin.divider
	local onRail = not groups and d and d:IsShown()
	if timeButton then
		timeButton:ClearAllPoints()
		if onRail then
			timeButton:SetPoint("RIGHT", d, "RIGHT", 0, 0)
			timeButton:SetFrameLevel(d:GetFrameLevel() + 6)
		else
			if clock then
				timeButton:SetPoint("RIGHT", clock, "LEFT", -2, 0)
			else
				timeButton:SetPoint("RIGHT", band, "RIGHT", 0, 0)
			end
			timeButton:SetFrameLevel(band:GetFrameLevel() + 2)
		end
	end
	if text then
		text:ClearAllPoints()
		if tracking then
			text:SetPoint("LEFT", tracking, "RIGHT", 4, 0)
		else
			text:SetPoint("LEFT", band, "LEFT", 0, 0)
		end
		text:SetJustifyH("LEFT")
		local used = (tracking and PlainWidth(tracking, 20) + 4 or 0) + (clock and PlainWidth(clock, 19) + 4 or 0)
			+ ((timeButton and not onRail) and PlainWidth(timeButton, 40) + 2 or 0)
		text:SetWidth(math.max(40, w - used))
	end
end

-- another style after the Chat panel: with the painted skin its plate shown
-- again, the zone name centred on it as the band's dressing laid it (its
-- onEnable); without it the game's band art, the row's levels and the zone
-- name's place back
local function BandUnpanel()
	if not (skin and skin.bandPanel) then
		return
	end
	skin.bandPanel = nil
	if Dress.on then
		dresser:BandUnpanel()
		return
	end
	local band = Band()
	if band then
		BandArt(false, band:GetRegions())
	end
	ZoneRow(false)
	local text, home = MinimapZoneText, skin.zoneHome
	skin.zoneHome = nil
	if text then
		Kit:TitleFont(text, false)
	end
	if text and home then
		text:ClearAllPoints()
		for _, pt in ipairs(home) do
			text:SetPoint(unpack(pt))
		end
		text:SetJustifyH(home.justify or "LEFT")
		if home.width then
			text:SetWidth(home.width)
		end
	end
end

-- The zone band on the frame's top rail (merged) or back where the game put
-- it, with the tracking button, the calendar and the zone text's width;
-- `groups`: Services' one row of groups (ServicesRow), the clock on the
-- band
-- `onFrame`: the zone band on the square map's frame (its top rail), else
-- back on the game's place. On the frame whether Services is merged into it
-- or not (the user's test, 2026-10-01: with Services off or not merged the
-- band floated over the frame, off its rail). `groups`: Services' one row of
-- groups (layout E) under the map
local function PlaceBand(onFrame, f, b, groups)
	local cluster = MinimapCluster
	local band = Band()
	if not band then
		return
	end
	-- Preserve the saved slots if an optional control is absent.
	local movers = { band, cluster.Tracking or false, _G.GameTimeFrame or false, _G.TimeManagerClockButton }
	if onFrame then
		if not skin.bandSaved then
			-- (a level as an offset from the map's: put back over a map a click
			-- in the toplevel cluster lifted meanwhile)
			local saved = {}
			local base = Minimap:GetFrameLevel()
			for i, frame in ipairs(movers) do
				if frame then
					local pts = {}
					for j = 1, frame:GetNumPoints() do
						pts[j] = { frame:GetPoint(j) }
					end
					saved[i] = { points = pts, w = frame:GetWidth(), scale = frame:GetScale(), offset = frame:GetFrameLevel() - base }
				end
			end
			saved.textWidth = MinimapZoneText and MinimapZoneText:GetWidth()
			skin.bandSaved = saved
		end
		-- each at the frame's (the map's) scale, one after the other (a
		-- button inside the band follows it; its own ratio is then 1)
		for i, frame in ipairs(movers) do
			if frame and skin.bandSaved[i] then
				local okE, fe = pcall(f.GetEffectiveScale, f)
				local okM, me = pcall(frame.GetEffectiveScale, frame)
				if okE and okM and fe and me and me > 0 and math.abs(fe / me - 1) > 1e-6 then
					frame:SetScale(frame:GetScale() * fe / me)
				end
			end
		end
		-- (0.24.0) the Chat panel's zone row
		if b.panel then
			PanelBand(f, band, groups)
		else
			BandUnpanel()
			-- The painted skin positions the band and its controls on the top rail.
			if not (Dress.on and dresser:BandOnRail(f, b, groups)) then
				return
			end
		end
		-- When the zone button doubles as the band, it spans the tracking and calendar buttons.
		if band == cluster.ZoneTextButton then
			local level = band:GetFrameLevel()
			for _, button in pairs({ cluster.Tracking, _G.GameTimeFrame }) do
				if button:GetFrameLevel() <= level then
					button:SetFrameLevel(level + 1)
				end
			end
		end
		skin.bandMerged = true
	elseif skin.bandMerged then
		BandUnpanel()
		local saved = skin.bandSaved or {}
		local base = Minimap:GetFrameLevel()
		for i, frame in ipairs(movers) do
			local entry = saved[i]
			if frame and entry then
				frame:ClearAllPoints()
				for _, pt in ipairs(entry.points) do
					frame:SetPoint(unpack(pt))
				end
				if i == 1 and entry.w then
					frame:SetWidth(entry.w)
				end
				if entry.scale then
					frame:SetScale(entry.scale)
				end
				if entry.offset then
					frame:SetFrameLevel(math.max(0, base + entry.offset))
				end
			end
		end
		if MinimapZoneText and saved.textWidth then
			MinimapZoneText:SetWidth(saved.textWidth)
		end
		-- (the painted plate a title again)
		if Dress.on then
			dresser:BandHome()
		end
		skin.bandMerged = nil
		skin.bandSaved = nil
		-- the cluster laid round the band on its own place again, as the
		-- game's layout has it (Edit Mode lays the cluster only after it put
		-- the band there itself: SetHeaderUnderneath, then Layout); the size
		-- may have been laid while the band stood on the frame
		Size.LayCluster()
	end
end

-- the Services bar laid out again, without calling back
local function ServicesLayout()
	local services = MelloUI:GetModule("Services")
	if services and services.isEnabled and services.LayoutForMinimap then
		services:LayoutForMinimap()
	end
end

local function LaySquare()
	local square = active and Square()
	-- (2.1.116) the chart lets go of what it took (the zoom buttons, the mail, the corner buttons' pictures) before
	-- anything is laid again, unless it stays: the size's pass then places the zoom buttons as before
	if ChartOn() and not (square and Border().chart) then
		dresser:ChartOff()
	end
	-- the map's Width and Height first (its crop is the square mask), or the
	-- game's size back
	Size.Lay()
	SetMask(square)
	Edge.Laid()   -- (2.1.117) the addons' buttons on the edge of the map as it is now
	-- (onelook D7: not while the painted skin is about to dress the map in the start-up pass -- its lay follows)
	if not skin or Dress.Pending() then
		return
	end
	if Dress.on then
		dresser:RingShown(active and not square)
	end
	local f = BorderFrame()
	local b = Border()
	local merged = square and M:WantsServices() and ServicesBar() ~= nil
	if not merged and skin.divider then
		skin.divider:Hide()
	end
	-- (no border: the map's own edge takes the shade, Shade.Bare)
	Shade.Bare(square and b.value == "none")
	PanelShown(f, false)   -- (the Chat panel's parts: shown again by its own branch, below)
	if not square or b.value == "none" then
		PlaceBand(false)   -- (no frame: the band on the game's place)
		f:Hide()
		return
	end
	local map = M:MapFrame()
	for _, tex in pairs(f.parts) do
		tex:Hide()
	end
	for _, nine in pairs(f.nine) do
		nine:Hide()
	end
	if f.library then
		f.library:SetShown(false)   -- (a border of the library's, laid by another style before)
	end
	local over = 1   -- UI px: the rail's inner edge just over the map's, no line of world between
	f:ClearAllPoints()
	-- (2.1.117) what a look draws past the frame's sides and its top, in the frame's units (the Book frame's corner
	-- buttons: the dresser's LayChart): M:DrawnRect counts them
	f.reachX, f.reachY = 0, 0
	-- (0.24.0, the chat's look: the user's pick 1C) the Chat panel: the
	-- palette's dark panel PANEL.pad round the map, its zone row PANEL.title
	-- over it (the band laid there: PlaceBand), a thin line round the map; with
	-- Services merged, the divider as the chat's heading and the bar under it,
	-- inside the panel. No parchment (the user: "minimap does not need one").
	if b.panel then
		local p = PanelParts(f)
		f:SetPoint("TOPLEFT", map, "TOPLEFT", -PANEL.pad, PANEL.title + PANEL.gap)
		if merged then
			f:SetPoint("BOTTOMRIGHT", ServicesBar(), "BOTTOMRIGHT", PANEL.pad, -PANEL.pad)
		else
			f:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", PANEL.pad, -PANEL.pad)
		end
		f.gemReach = 0
		local top, bottom, left, right = p.lines[1], p.lines[2], p.lines[3], p.lines[4]
		top:ClearAllPoints()
		top:SetPoint("BOTTOMLEFT", map, "TOPLEFT", -1, 0)
		top:SetPoint("BOTTOMRIGHT", map, "TOPRIGHT", 1, 0)
		top:SetHeight(1)
		bottom:ClearAllPoints()
		bottom:SetPoint("TOPLEFT", map, "BOTTOMLEFT", -1, 0)
		bottom:SetPoint("TOPRIGHT", map, "BOTTOMRIGHT", 1, 0)
		bottom:SetHeight(1)
		left:ClearAllPoints()
		left:SetPoint("TOPRIGHT", map, "TOPLEFT", 0, 0)
		left:SetPoint("BOTTOMRIGHT", map, "BOTTOMLEFT", 0, 0)
		left:SetWidth(1)
		right:ClearAllPoints()
		right:SetPoint("TOPLEFT", map, "TOPRIGHT", 0, 0)
		right:SetPoint("BOTTOMLEFT", map, "BOTTOMRIGHT", 0, 0)
		right:SetWidth(1)
		p.hair:ClearAllPoints()
		p.hair:SetPoint("TOPLEFT", f, "TOPLEFT", PANEL.pad, -PANEL.title)
		p.hair:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PANEL.pad, -PANEL.title)
		PanelShown(f, true)
		local groups = merged and ServicesRow() or nil
		if merged then
			LayoutDivider(f, b, groups)
		end
		f:Show()
		PlaceBand(true, f, b, groups)
		return
	end
	-- (2.1.116) the chart: MinimapKit's frame round the map (LayChart: its opening on the map, the mail and zoom
	-- buttons on its foot's caps, the dial faded), the zone band on its label and the tracking button, the calendar and
	-- the clock on its top (PlaceBand: the band's movers saved and put back as for every frame, the dresser's
	-- BandOnRail), Services' row on its rail under it (Services lays it there: ColumnSlot, M:ServicesChart)
	if b.chart then
		if skin.divider then
			skin.divider:Hide()
		end
		-- (2.1.117: `merged` -- on the Book frame Services' plate is the frame's foot)
		if not dresser:LayChart(f, b, map, over, merged) then
			PlaceBand(false)
			f:Hide()
			return
		end
		f:Show()
		PlaceBand(true, f, b, nil)
		-- (Services lays its row on the rail as wide as the frame: laid again when it was laid before the chart, or
		-- for another width -- the frame's look, the map's size; ServicesLayout calls nothing back)
		local bar = merged and ServicesBar()
		if bar and not Same(PlainWidth(bar, nil), PlainWidth(f, nil)) then
			ServicesLayout()
		end
		return
	end
	-- (0.19.8) a style of the border library's (the thin rims, the NewUI2 rims, 0.20.1's Stone rail) at the heavy
	-- weight (the style's range kept, its studs on), as regions of this frame, its own shade; (0.20.1, the user: "the
	-- header up there should be normally on top of the map and fit its width, the services cant connect to it") laid
	-- as a rail family is: ON the frame, its rails inside it with their inner edge just over the map's, the zone band
	-- on its top rail, Services merged down inside it. (onelook D7) These, the rail families and the heavy frames are
	-- the painted skin's borders: Border() hands them out only while it dresses the map (MinimapKit: LayRails,
	-- LayPicture, the band on the top rail), the library's border itself stays here (Kit:NewBorder, core)
	local st = not b.prefix and b.style and Kit.BorderStyles and Kit.BorderStyles[b.style]
	if b.prefix or st then
		if b.prefix then
			-- a rail family (the window frame with its gem corners, the single rail): its nine round the map, down
			-- round the Services bar merged
			dresser:LayRails(f, b, map, merged and ServicesBar() or nil, over)
		else
			if not f.library then
				f.library = Kit:NewBorder({ rect = f, owner = f, place = "on", layer = "ARTWORK", sub = 0, noBg = true,
					shade = { root = f, area = "minimap" } })
			end
			f.library:Lay(b.style, "heavy")
			local ix, iy = f.library:Inset()
			f:SetPoint("TOPLEFT", map, "TOPLEFT", -(ix - over), iy - over)
			if merged then
				f:SetPoint("BOTTOMRIGHT", ServicesBar(), "BOTTOMRIGHT", ix - over, -(iy - over))
			else
				f:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", ix - over, -(iy - over))
			end
			f.library:SetShown(true)
			f.gemReach = 0
		end
		if merged then
			-- Services' one row of groups: the rail with its name, which
			-- shares it with Route's line, the clock on the band
			local groups = ServicesRow()
			LayoutDivider(f, b, groups)
			f:Show()
			PlaceBand(true, f, b, groups)
			return
		end
		f:Show()
		PlaceBand(true, f, b, nil)
		return
	else
		PlaceBand(false)   -- (a picture frame has no rail for it: the game's place)
		-- a heavy frame picture (red or iron gems), cut into the frame's eight parts: the painted skin's
		if not dresser:LayPicture(f, b, map, over) then
			f:Hide()
			return
		end
	end
	f:Show()
end

-- the map's frame laid, then the column under it (below): what hangs from
-- it follows on the next frame
local function LayoutSquare()
	LaySquare()
	Shade.Refit()
	M:LayColumn()
end

local function Activate()
	if active then
		return
	end
	active = true
	skin = skin or {}
	-- (the old Size taken over, once, before the size is held)
	Size.Start()
	-- the painted skin's pieces on (MinimapKit, while it is on), then the lay and its cover
	Dress.Sync()
	LayoutSquare()
	if Dress.on then
		dresser:Covered(true)
	end
	-- the map's size and shape set: Services' row as wide as the map, its
	-- minimap button onto the map's edge (Services loads first and laid them
	-- on the game's round map at login). (onelook D7) While the painted skin is
	-- about to dress the map at login, its own lay does it (M:DresserChanged);
	-- should it never come, the look is laid once the start-up pass is done
	if Dress.Pending() then
		MelloUI:WhenModulesOn(Dress.Settle)
	else
		ServicesLayout()
	end
end


local function Deactivate()
	if not active then
		return
	end
	active = false
	Dress.Sync()   -- (the painted skin's pieces off: the game's art back)
	LayoutSquare()   -- the round mask, the game's size and shape answer back
	if dresser then
		dresser:Covered(false)
	end
	ServicesLayout()   -- (the row and the minimap button back on the game's map)
end

-- the map's container scaled: laid out again on the next frame, once however
-- often it was scaled in this one (Edit Mode's Size slider dragged), with no
-- closure made per call
local function RelayoutNow()
	if active then
		M:Relayout()
	end
end
local function RelayoutSoon()
	if Kit.NextFrame then
		Kit:NextFrame("Minimap relayout", RelayoutNow)
	else
		C_Timer.After(0, RelayoutNow)
	end
end

-- Edit Mode set the container's scale (its Size: a layout put in, or its
-- slider): kept as Edit Mode's own, taken over once as the map's size
-- (Size.Migrate), and held at 1 while this module is on -- at once, before
-- the game anchors the container for the scale it finds (its
-- SetHeaderUnderneath, right after) and lays the cluster round it; the map
-- laid out again on the next frame (the dial, which the game placed for its
-- Size, placed again)
function Size.OnEditScale(c, scale)
	if Size.holding then
		return
	end
	scale = Num(scale)
	if scale and scale > 0 then
		Size.editScale = scale
	end
	if not active then
		return
	end
	Size.dialDirty = true
	local taken = Size.Migrate(scale)
	if scale and math.abs(scale - 1) > 1e-6 then
		Size.holding = true
		c:SetScale(1)
		Size.holding = false
	end
	if taken then
		-- the old Size taken over: a new size, laid as one set on the sliders
		-- (the Services row as wide as the map, the frame round both)
		if Kit.NextFrame then
			Kit:NextFrame("Minimap size", Size.Changed)
		else
			Size.Changed()
		end
	end
	RelayoutSoon()
end

local hooked = false
local function Hook()
	if hooked then
		return
	end
	hooked = true
	-- Edit Mode's Size scales the map's container: held at 1 while this
	-- module is on (the map's size is its Width and Height), the map laid
	-- out again (Size.OnEditScale)
	local container = Minimap and Minimap:GetParent()
	if container and container ~= MinimapCluster and container.SetScale then
		hooksecurefunc(container, "SetScale", Size.OnEditScale)
	end
	-- the UI Scale changed (user, 2026-09-24: "UI Scaling Break the UI"): the
	-- merged band and its buttons were scaled to the frame's EFFECTIVE scale
	-- (PlaceBand), measured at the old UI scale; laid out again with the rest
	if Kit.OnUIScaleChanged then
		Kit:OnUIScaleChanged(function(reason)
			if reason == "uiscale" and active then
				Kit:WhenOutOfCombat(function()
					if active then
						M:Relayout()
					end
				end)
			end
		end)
	end
	-- the game sets the round mask again when the minimap's rotation is
	-- switched (UpdateMinimapConfig); the square one after it
	if CVarCallbackRegistry and CVarCallbackRegistry.RegisterCallback then
		CVarCallbackRegistry:RegisterCallback("rotateMinimap", function()
			C_Timer.After(0, function()
				if active then
					LayoutSquare()
				end
			end)
		end, M)
	end
	-- a dungeon's own map, loaded on demand
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("ADDON_LOADED")
	Perf.SetScript(ev, "OnEvent", function(_, _, name)
		if name == "Blizzard_HybridMinimap" and active then
			LayoutSquare()
		end
	end)
end

--------------------------------------------------------------------------------
-- The map hidden by another addon (2.1.34; the user, 2026-11-09: wAAs on Discord, "the map is glitching, going to my
-- cursor and going back to the top right again in a loop", as soon as Find Herbs is on; dying stopped it). The herb
-- and ore addons scan the map since Forever's last update -- NodeSight 2.0.0's page: it "moves your real minimap under
-- your mouse cursor, hidden, and slides it around" so each dot's tooltip can be read. The map stays shown for that (it
-- must answer the mouse), so it is hidden by its own alpha; but what MelloUI lays round it -- the frame, the zone band
-- and the game's tracking, clock and calendar buttons laid on it, all hung from the map -- went with it and stayed
-- seen. While the map's own alpha is (near) 0 they are out of sight too: every other child of the map's container and
-- of MinimapCluster at 0, each one's alpha kept and given back as the map comes back. A post-hook on the map's
-- SetAlpha (that addon's write, never a path the game runs each frame), taken the first time the module is on; the
-- map's own children (the shade, the pins) follow it by themselves. Writes alpha only: never a place or a show.
--------------------------------------------------------------------------------
local MapHidden = { on = false, kept = setmetatable({}, { __mode = "k" }), hooked = false, NEAR = 0.05 }
local Secret = MelloUI.Safe.IsSecret

-- a frame placed from the map: one of its points on the map, or on a frame that is (a few steps up the anchors;
-- UIParent and the cluster end a walk). Another addon's frame that only lives in the cluster stays as it is
function MapHidden.Hangs(f, depth)
	depth = depth or 0
	if depth > 6 or type(f) ~= "table" or not f.GetNumPoints then
		return false
	end
	local okN, n = pcall(f.GetNumPoints, f)
	n = okN and Num(n) or 0
	for i = 1, n do
		local okP, _, rel = pcall(f.GetPoint, f, i)
		if okP and type(rel) == "table" and not Secret(rel) then
			if rel == Minimap then
				return true
			end
			if rel ~= UIParent and rel ~= MinimapCluster and MapHidden.Hangs(rel, depth + 1) then
				return true
			end
		end
	end
	return false
end

-- every frame round the map that is placed from it: the other children of its container and of the cluster (a frame
-- has one parent: none comes twice; read with select, no table made per walk)
function MapHidden.Walk(fn, map, box, ...)
	for i = 1, select("#", ...) do
		local child = select(i, ...)
		if child ~= map and child ~= box and MapHidden.Hangs(child) then
			fn(child)
		end
	end
end

function MapHidden.Each(fn)
	local map = Minimap
	local box = map and map:GetParent()
	if box and box.GetChildren then
		MapHidden.Walk(fn, map, box, box:GetChildren())
	end
	local cluster = MinimapCluster
	if cluster and cluster ~= box and cluster.GetChildren then
		MapHidden.Walk(fn, map, box, cluster:GetChildren())
	end
end

-- (2.1.35; the user, 2026-11-09, of wAAs after 2.1.34: "its minimap is gone aswell") while the map is away its alpha is
-- looked at every frame: a scanner may give it back through a SetAlpha it kept from before the hook, which the hook never
-- hears -- the frame round the map then stayed at 0. A frame of ours, made the first time and shown only while the map
-- is away (no poller at rest)
function MapHidden.Watch(on)
	local w = MapHidden.watch
	if on then
		if not w then
			w = CreateFrame("Frame")
			w:Hide()
			Perf.SetScript(w, "OnUpdate", function()
				MapHidden.Sync()
			end)
			MapHidden.watch = w
		end
		w:Show()
	elseif w then
		w:Hide()
	end
end

function MapHidden.Sync()
	local map = Minimap
	local okA, a = false, nil
	if map and map.GetAlpha then
		okA, a = pcall(map.GetAlpha, map)
	end
	a = okA and Num(a) or nil
	local hide = (M.isEnabled and a ~= nil and a < MapHidden.NEAR) and true or false
	if hide == MapHidden.on then
		return
	end
	MapHidden.on = hide
	MapHidden.Watch(hide)
	if hide then
		MapHidden.Each(function(f)
			local okW, was = pcall(f.GetAlpha, f)
			was = okW and Num(was) or nil
			if was and was > 0 then
				MapHidden.kept[f] = was
				pcall(f.SetAlpha, f, 0)
			end
		end)
	else
		for f, was in pairs(MapHidden.kept) do
			pcall(f.SetAlpha, f, was)
			MapHidden.kept[f] = nil
		end
		-- (2.1.35; wAAs's screenshot: his buffs' timers at the screen's top edge after a scan -- the rows by the map
		-- were placed while it was away) the column laid again now that the map is back: every follower in its place
		if M.isEnabled and M.LayColumn then
			M:LayColumn()
		end
	end
end
M.MapHidden = MapHidden   -- (read only: the tests)

-- (2.1.117) The Book frame takes over from the Chart frame, once. A default is written into every install's settings
-- the first time it is read, so 2.1.116's "Chart frame" stands in them as if picked, and the new default alone would
-- reach no one who has played. A player on the Chart frame gets the Book frame at this version's first login; the
-- Chart frame picked again after it stays (`bookBorder`: this machine's step, never in a profile). Any other border
-- is the player's own pick and is left as it is.
local function BookBorderOnce(db)
	if type(db) ~= "table" or db.bookBorder then
		return
	end
	db.bookBorder = true
	if db.squareBorder == "chart" then
		db.squareBorder = "book"
	end
end

function M:OnEnable(db)
	self.db = db
	BookBorderOnce(db)
	Hook()
	if MinimapCluster then
		Activate()
	end
	if not MapHidden.hooked and Minimap then
		MapHidden.hooked = true
		hooksecurefunc(Minimap, "SetAlpha", MapHidden.Sync)
	end
	MapHidden.Sync()
end

-- the Services bar joins or leaves the frame: it lays itself out first
local function LayoutWithServices()
	ServicesLayout()
	LayoutSquare()
end

-- the size laid once a fight is over (Size.Lay), then what follows it: the
-- Services row as wide as the map, the map's frame round both; and the same
-- for a new Width or Height, once a frame however often a slider moved in it
function Size.Later()
	Size.Lay()
	LayoutWithServices()
end
Size.Changed = Size.Later

-- Services calls this after laying its bar out (Edit Mode, its settings)
function M:Relayout()
	LayoutSquare()
end

--------------------------------------------------------------------------------
-- (onelook D7) The painted skin's dresser (MinimapKit.lua: Oldschool's). It registers here at its file's load, before
-- any module comes up (M:SetDresser), and tells its switch (M:DresserChanged). The map is dressed while this module
-- and the skin are both on (Dress.Sync). What one look laid on the game's regions is handed back before the other
-- takes them (the zone band home and its art and name, the game's ring as the game had it), so each starts from the
-- game's own: never two fades of one region. Only this table, the module's fields and the dresser's methods: nothing
-- on a game frame.
--   dresser.module, dresser.on      its module's name, its switch
--   dresser:Dress(on)               its pieces built (once) and put on, or taken off
--   dresser:Covered(on)             Kit:Cover / Uncover("minimap") (Services' kit rims, Dark Mode's gate)
--   dresser:Owns(b)                 the Square Borders it draws (every painted one)
--   dresser:RingSize(cw, ch), :RingShown(show), :RingRect()      its ring (Size.Place, LaySquare, Column.Frame)
--   dresser:BandPlate(), :PlateShown(on), :BandUnpanel(), :BandOnRail(f, b, groups), :BandHome()   the zone plate
--   dresser:LayRails(f, b, map, bar, over), :LayPicture(f, b, map, over)    its square borders (LaySquare)
--   (2.1.116) dresser:LayChart(f, b, map, over), :ChartLaid(), :ChartOff()   the chart frame (LaySquare, ChartOn)
--   dresser:ChartLine(), :ChartInk()   the line on its foot (ColumnSlot, ColumnInk)
--   dresser:ChartServices(f), :ChartUnservice()   Services' row on its rail (ServicesChart, ServicesUnchart)
--   dresser:Dump(msg)               /mmdump's painted part
-- M.Lay: what the dresser borrows (the column's shade, the divider, the measures)
--------------------------------------------------------------------------------
function Dress.Sync()
	local want = (active and dresser and dresser.on) and true or false
	if want == Dress.on then
		return
	end
	-- what the look leaving laid handed back first: the band home (its movers, the plate a title again), the
	-- Chat panel's zone row undone; then the game's ring as the game had it before the painted one takes it
	if skin and skin.bandMerged then
		PlaceBand(false)
	end
	BandUnpanel()
	if want then
		Size.RingRelease()
		Dress.on = true
		dresser:Dress(true)
	else
		dresser:Dress(false)
		Dress.on = false
	end
	Size.cw = nil   -- (the next lay places the ring for the new look: Size.Place's force)
end

-- the skin switched (or the start-up pass done without it): dressed or not, laid again, its cover with it
function Dress.Changed()
	Dress.Sync()
	if active then
		-- (the shape with it: square without the painted skin -- Square)
		Size.Lay()
		LayoutWithServices()
		ServicesLayout()
	end
	if dresser then
		dresser:Covered(Dress.on)
	end
end

-- (the start-up pass is done: the look laid if the painted skin never came up)
function Dress.Settle()
	if active and not Dress.on then
		Dress.Changed()
	end
end

function M:SetDresser(d)
	dresser = d
	Size.cw = nil
end

-- MinimapKit switched on or off. A profile load's restart switches it off and on again (UI Modifications' and its
-- own OnDisable / OnEnable, Core's RestartEach): one lay on the next frame for all of it
function M:DresserChanged()
	if MelloUI.restartingModules and active and Kit.NextFrame then
		Kit:NextFrame("Minimap dresser", Dress.Changed)
		return
	end
	Dress.Changed()
end

M.Lay = {
	Band = Band,
	Shade = Shade,
	PlainWidth = PlainWidth,
	DIVIDER_H = DIVIDER_H,
	Divider = function()
		return skin and skin.divider or nil
	end,
}

--------------------------------------------------------------------------------
-- The column under the minimap (audit, 2026-09-24, rank 18; user, 2026-09-25:
-- "everything should be lined up and working flawlessly with one another").
-- One contract for what stands under the map, top to bottom: the map's block
-- (the map with its zone band; the square border round it, or the merged
-- frame that runs round the Services bar too), the Services bar while it
-- shows and is not merged into that frame, and Route's distance line. Kept
-- here whether this module is on or not (the minimap's column either way):
--   M:ColumnSlot(part)  where a part hangs its TOP from: region, its point,
--                       x, y ("services": the bar, "route": the distance line,
--                       "coords": the coordinates, 2.1.41, Core/Coords.lua:
--                       the distance line's slot, just left of Route's text
--                       while it shows; that text keeps room for them)
--   M:ColumnRect()      the stack on the screen, the distance line's slot
--                       included while Route keeps the line, and what is
--                       painted past the frames (the square frame's bottom
--                       gems, the ring, the game's own frame art while the
--                       kit is off, a band under the map): left, bottom,
--                       right, top in screen pixels; nil when a rect cannot
--                       be read plainly
--   M:LayColumn()       something in it changed: the bus's 'column' goes out
--                       on the next frame, once for everything of that frame
--   M:ColumnPart(part)  one part of the column of layout E (M.COLUMN_PARTS:
--                       "band", "map", "services", "route", "coords", "tracker": the
--                       parts, NOT their order) or "frame" (the painted
--                       frame round the map: the kit ring's opaque part, the
--                       square border): left, bottom, right, top on the
--                       screen; nil while it is not in the column or cannot
--                       be read plainly
--   M:ColumnOrder()     the parts shown, top to bottom as they stand now
--                       (sorted by their tops): the band over the map, or
--                       under it with Edit Mode's Header Underneath; Route's
--                       line 2 under the map, so over the Services row while
--                       the bar's distance leaves it room, else under the
--                       bar; the tracker last where nobody placed it
--   M:ColumnWidth()     map, line: the column's width on the screen (pixels)
--                       while this module is on; `map` the map's own (round:
--                       its diameter, square: its width; its Width and
--                       Height are this module's), `line` the width the
--                       frames line up to: the square border's frame
--                       (merged: the frame round the map and the Services
--                       bar) where it stands wider than the map, else the
--                       map's. The Quest Tracker takes `line` (Match The
--                       Minimap's Width). nil, nil while this module is off
--                       or the map cannot be read plainly
--   M:ColumnAnchor()    the Quest Tracker's glue (0.15.0): region, point,
--                       dy -- the frame it lines up with (`line` above), its
--                       BOTTOMRIGHT, and how far the column's bottom
--                       (M:ColumnRect) lies under that point, in screen
--                       pixels (0 or less). The tracker hangs its top right
--                       corner that far under it, so it moves with the map
--                       and takes its width. nil while this module is off or
--                       the column cannot be read plainly
--   M:MapFrame()        the map's shown part (its Width x Height) while this
--                       module holds its size, else the game's map: what
--                       hangs from the map hangs from this
--   M:ColumnSide([l, r]) "left" while the column (its painted frame, or the
--                       edges l, r already read from it) stands in the
--                       screen's left half, else "right"; nil when it cannot
--                       be read. What opens beside the column opens toward
--                       the screen's centre: Services' tray, the Auras rows
-- (A region's edges on the screen: MelloUI.Safe.ScreenRect, Core.lua, the
-- addon's one reader; the old M:ScreenRect alias went in 0.15.0.)
-- Services hangs its bar and Route its line from it; the Quest Tracker is
-- glued under its bottom where nobody placed it, and takes its width
-- (QuestTracker.lua). The map is never sized for it. The places
-- are the ones they had -- the bar under the map by its offset (by the
-- divider's height merged), the line 2 px under the map (inside the square
-- border and the merged frame too, as before) -- except that the line goes
-- under the bar where a bar offset leaves it no room, and merged over
-- Services' row of groups it stands at the divider rail's right end (the
-- rail's "Services" name at its left end meanwhile). The pairwise calls
-- above (WantsServices, DividerHeight, BodyPiece, Relayout) stay as they were.
--------------------------------------------------------------------------------

local LINE_GAP = 2        -- the distance line under what it hangs from
local LINE_H = 12         -- its height when Route cannot say
local BAR_HOME = -26      -- (2.1.116) Services' Bar Distance From The Minimap as shipped: under the chart, right under it

-- a region's edges on the screen (pixels); nil when one cannot be read
-- plainly: the addon's one reader (MelloUI.Safe.ScreenRect, Core.lua)
local ScreenRect = MelloUI.Safe.ScreenRect

-- a region's effective scale when it reads plainly and is above 0
local function EffScale(region)
	local ok, s = pcall(region.GetEffectiveScale, region)
	s = ok and Num(s) or nil
	return (s and s > 0) and s or nil
end

local Column = {}

-- the Services bar merged into the square map's frame (Services asks the
-- very same: this module on, and its WantsServices; onelook D7: never the
-- painted minimap's cover -- the Chat panel merges without it)
function Column.Merged()
	return M.isEnabled and M:WantsServices() and true or false
end

-- the map's block: the square border's frame while it shows round the map
-- (merged, it runs round the Services bar too), else the map (its shown
-- part: M:MapFrame)
function Column.Block()
	local f = skin and skin.square
	if active and f and f:IsShown() then
		return f
	end
	return M:MapFrame()
end

-- the Services bar while it shows beside the block, not merged into it
function Column.LooseBar()
	local bar = ServicesBar()
	-- (2.1.116: on the chart's rail it hangs under the frame, merged or not)
	if bar and (not Column.Merged() or ChartOn()) then
		return bar
	end
	return nil
end

-- the distance line's height while Route keeps it, else nil
function Column.LineHeight()
	local route = MelloUI:GetModule("Route")
	return route and route.ColumnLine and route:ColumnLine() or nil
end

-- (2.1.41) the coordinates' line's height while it is on (Tweaks' Minimap Coordinates, Core/Coords.lua), else nil;
-- the room it takes beside Route's distance on their one line
function Column.CoordsHeight()
	local C = rawget(MelloUI, "Coords")
	return C and C.MinimapLineHeight and C.MinimapLineHeight() or nil
end

function Column.CoordsWidth()
	local C = rawget(MelloUI, "Coords")
	return C and C.MinimapLineWidth and C.MinimapLineWidth() or nil
end

-- the distance line's slot's height: Route's line or the coordinates (they share it), the taller; nil: neither
function Column.SlotHeight()
	local a, b = Column.LineHeight(), Column.CoordsHeight()
	if a and b then
		return math.max(a, b)
	end
	return a or b
end

-- the Services bar's edges on the screen, its height the row's as Services
-- gives it (ServicesRow; the bar's own until Services says)
function Column.BarRect(bar)
	local l, b, r, t = ScreenRect(bar)
	if not l then
		return nil
	end
	local _, height = ServicesRow()
	local s = EffScale(bar)
	if height and s then
		b = t - height * s
	end
	-- (2.1.117; the brain's decision 8, 2026-12-09: the Quest Tracker touched the merged foot) what the minimap's look
	-- paints under the bar: the Book frame's brackets (MinimapKit's ChartBarReach)
	local reach = (s and Dress.on and dresser.ChartBarReach) and dresser:ChartBarReach(bar) or 0
	if reach > 0 then
		b = b - reach * s
	end
	return l, b, r, t
end

function M:ColumnSlot(part)
	local map = M:MapFrame()
	-- (2.1.41; the user's pick, 2026-11-11: "Right under the map picture") the coordinates share the distance line's
	-- slot (Core/Coords.lua stands them just left of Route's text while it shows); Route's text keeps room for them
	local coords = part == "coords"
	-- (2.1.116) the chart: Services' rail under its frame; the line on its foot (MinimapKit's ChartLine: its middle up
	-- from the foot, its room in from the sides past the foot's buttons), centred, or Route's text at its right end
	-- while the coordinates stand left of it
	local f = ChartOn() and skin and skin.square
	if f then
		local y, inL, inR, drop, alone = dresser:ChartLine()
		if part == "services" then
			if Column.Merged() then
				return f, "BOTTOM", 0, -drop
			end
			-- (not merged: its own box, Bar Distance From The Minimap from the frame's foot -- its default right under it;
			-- 2.1.117: the Book frame's own bar under its closed frame's brackets, `alone`)
			local services = MelloUI:GetModule("Services")
			local db = services and services.db
			return f, "BOTTOM", 0, (tonumber(db and db.barOffset) or BAR_HOME) - BAR_HOME - (alone or drop)
		else
			local top = y + (Column.SlotHeight() or LINE_H) / 2
			if part == "route" and Column.CoordsHeight() then
				local w = PlainWidth(f, nil)
				local maxW = w and math.max(40, w - inL - inR - (Column.CoordsWidth() or 0)) or nil
				return f, "BOTTOMRIGHT", -inR, top, "RIGHT", maxW
			end
			return f, "BOTTOM", 0, top
		end
	end
	if part == "services" then
		if Column.Merged() then
			return map, "BOTTOM", 0, -M:DividerHeight()
		end
		local services = MelloUI:GetModule("Services")
		local db = services and services.db
		return map, "BOTTOM", 0, tonumber(db and db.barOffset) or -26
	end
	-- merged over Services' row of groups (layout E): the distance line at
	-- the divider rail's right end, the "Services" name at its left end
	-- (M.RailName). Fifth and sixth values: the line's justify and the width
	-- it may take (the rail less its two ends and the name), or nil
	if Column.Merged() and ServicesBar() and ServicesRow() then
		local h = Column.SlotHeight() or LINE_H
		local d = skin and skin.divider
		local w = PlainWidth(d, nil)
		local nameW = 0
		if d and d.text then
			local ok, sw = pcall(d.text.GetStringWidth, d.text)
			nameW = ok and MelloUI.Safe.Number(sw) or 0
		end
		-- (2.1.41) with the coordinates on, the panel's rail (its name at its very start, M.RailName) ends the line at
		-- its very end too, and Route's text keeps room for the coordinates beside it
		local panel = d and d.panel
		local leftPad = panel and 0 or RAIL_PAD
		local rightPad = (panel and Column.CoordsHeight()) and 0 or RAIL_PAD
		local beside = (not coords and Column.CoordsWidth()) or 0
		local maxW = w and math.max(40, w - leftPad - rightPad - nameW - 8 - beside) or nil
		return map, "BOTTOMRIGHT", -rightPad, -math.max(LINE_GAP, (DIVIDER_H - h) / 2), "RIGHT", maxW
	end
	-- the distance line: 2 px under the map as it always lay (square and
	-- merged too: nothing moves for a user who changes nothing, user,
	-- 2026-09-25), or under the bar where a bar offset leaves it no room there
	-- (measured on the screen; under the map when that cannot be read)
	local bar = Column.LooseBar()
	if bar then
		local _, bottom = ScreenRect(map)
		local _, barBottom, _, barTop = Column.BarRect(bar)
		local okS, s = pcall(map.GetEffectiveScale, map)
		s = okS and Num(s) or nil
		if bottom and barBottom and s then
			local top = bottom - LINE_GAP * s
			local h = Column.SlotHeight() or LINE_H
			if top - h * s < barTop and top > barBottom then
				return bar, "BOTTOM", 0, -LINE_GAP
			end
		end
	end
	return map, "BOTTOM", 0, -LINE_GAP
end

-- What is painted past the block's rect (user, 2026-09-26: the Quest Tracker
-- must never sit on the Services row): the square frame's bottom gem corners
-- (f.gemReach, LaySquare), the kit ring's opaque part round the map
-- (Column.Frame), the game's own frame art while the kit is off (215 x 226
-- round the 198 map: LayoutFit's Column.GAME), the zone band under the map
-- (Edit Mode's Header Underneath). -> the rect grown by them
function Column.Painted(block, l, b, r, t)
	if block ~= M:MapFrame() then
		local reach = block.gemReach
		local s = reach and reach > 0 and EffScale(block)
		if s then
			b = b - reach * s
		end
	else
		local fl, fb, fr, ft = Column.Frame()
		-- (the game's ring wherever it shows: this module off, or the round map without the painted ring; onelook D7)
		if not Dress.on and not (active and Square()) and MinimapCompassTexture then
			local ok, shown = pcall(MinimapCompassTexture.IsVisible, MinimapCompassTexture)
			if ok and not MelloUI.Safe.IsSecret(shown) and shown then
				fl, fb, fr, ft = ScreenRect(MinimapCompassTexture)
			end
		end
		if fl then
			l, b, r, t = math.min(l, fl), math.min(b, fb), math.max(r, fr), math.max(t, ft)
		end
	end
	local band = Band()
	if band and band:IsShown() then
		local _, bb = ScreenRect(band)
		if bb and bb < b then
			b = bb
		end
	end
	return l, b, r, t
end

-- (2.1.117; the brain, 2026-12-09: the fitter's column from the one source) the Book frame's measures per unit of the
-- map's width for LayoutFit's model -- its painting's (the dresser's BookModel: MinimapKit's Gild.Model) -- and Bar
-- Distance From The Minimap's home under its foot (BAR_HOME, ColumnSlot's); nil without the painting. One table,
-- filled again each ask (made on the first)
function M.BookModel()
	if not (dresser and dresser.BookModel) then
		return nil
	end
	Size.model = Size.model or {}
	local m = dresser:BookModel(Size.model)
	if m then
		m.barHome = BAR_HOME
	end
	return m
end

function M:ColumnRect()
	-- (2.1.35) the map away under a scanner's cursor (MapHidden): unread, so every follower keeps its place (the
	-- buffs by the map, the Quest Tracker, the rims, Route's line); the column laid again as the map comes back
	if MapHidden.on then
		return nil
	end
	local block = Column.Block()
	local l, b, r, t = ScreenRect(block)
	if not l then
		return nil
	end
	l, b, r, t = Column.Painted(block, l, b, r, t)
	local bar = Column.LooseBar()
	if bar then
		local bl, bb, br, bt = Column.BarRect(bar)
		if not bl then
			return nil
		end
		l, b, r, t = math.min(l, bl), math.min(b, bb), math.max(r, br), math.max(t, bt)
	end
	-- (2.1.41: the slot kept for Route's line or the coordinates, which share it)
	local h = Column.SlotHeight()
	if h then
		local rel, _, _, y = self:ColumnSlot("route")
		local _, relBottom = ScreenRect(rel)
		local okS, s = pcall(Minimap.GetEffectiveScale, Minimap)
		s = okS and Num(s) or nil
		if not (relBottom and s) then
			return nil
		end
		b = math.min(b, relBottom + (y - h) * s)
	end
	return l, b, r, t
end

-- What this module draws round the map, the zone band over it with the column (0.20.3; the user, 2026-10-11, the
-- Minimap's Edit Layout plate up and left of the map: "the Drag layout clearely does not match the size of the
-- minimap"): the cluster's own rect is laid round the game's parts too. Edit Layout's plate of the cluster takes it
-- (UI Modifications' `box`). Screen px; nil while the kit is off (the cluster's rect is then the game's art)
function M:DrawnRect()
	if not active then
		return nil
	end
	local l, b, r, t = self:ColumnRect()
	if not l then
		return nil
	end
	local bl, bb, br, bt = self:ColumnPart("band")
	if bl then
		l, b, r, t = math.min(l, bl), math.min(b, bb), math.max(r, br), math.max(t, bt)
	end
	-- (2.1.117; the Book frame's corner buttons cut by the screen's edge in the test game) what the frame's look draws
	-- past its sides and its top (LaySquare's reachX, reachY): the plate, the snapping and the screen's clamp go by it
	local block = Column.Block()
	if block ~= M:MapFrame() then
		local rx, ry = block.reachX or 0, block.reachY or 0
		local s = (rx > 0 or ry > 0) and EffScale(block)
		local fl, _, fr, ft = ScreenRect(block)
		if s and fl then
			l, r, t = math.min(l, fl - rx * s), math.max(r, fr + rx * s), math.max(t, ft + ry * s)
		end
	end
	return l, b, r, t
end

-- The parts of the column (layout E): the zone band, the map, the Services
-- row, Route's distance line, the Quest Tracker (MelloUI's while it is on,
-- else the game's). A list of the parts, NOT their order on the screen: the
-- distance line stands between the map and the Services row while the bar's
-- distance leaves it room, and Header Underneath puts the band under the
-- map. The order as it stands: M:ColumnOrder().
M.COLUMN_PARTS = { "band", "map", "services", "route", "coords", "tracker" }

-- the painted frame round the map: the kit ring's opaque part (its piece's
-- box on its canvas: MinimapKit's RingRect) while it shows, else the map's block
function Column.Frame()
	if active and Dress.on then
		local l, b, r, t = dresser:RingRect()
		if l then
			return l, b, r, t
		end
	end
	return ScreenRect(Column.Block())
end

function M:ColumnSide(l, r)
	if not (l and r) then
		local _
		l, _, r = Column.Frame()
	end
	local okW, sw = pcall(UIParent.GetWidth, UIParent)
	local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
	sw, us = okW and Num(sw) or nil, okU and Num(us) or nil
	if not (l and r and sw and us) then
		return nil
	end
	return (l + r < sw * us) and "left" or "right"
end

function M:ColumnPart(part)
	if MapHidden.on then
		return nil   -- (2.1.35: the map away under a scanner's cursor, as M:ColumnRect)
	end
	if part == "frame" then
		return Column.Frame()
	elseif part == "band" then
		local band = Band()
		if band and band:IsShown() then
			return ScreenRect(band)
		end
	elseif part == "map" then
		if Minimap and Minimap:IsShown() then
			return ScreenRect(M:MapFrame())
		end
	elseif part == "services" then
		local bar = ServicesBar()
		if bar then
			return Column.BarRect(bar)
		end
	elseif part == "route" then
		-- the line's slot: from where it hangs, its height, the map's width
		local h = Minimap and Column.LineHeight()
		if h then
			local rel, _, _, y = self:ColumnSlot("route")
			local _, relBottom = ScreenRect(rel)
			local l, _, r = ScreenRect(M:MapFrame())
			local s = EffScale(Minimap)
			if relBottom and l and s then
				local top = relBottom + y * s
				return l, top - h * s, r, top
			end
		end
	elseif part == "coords" then
		-- (2.1.41) the coordinates' line's slot, as the distance line's
		local h = Minimap and Column.CoordsHeight()
		if h then
			local rel, _, _, y = self:ColumnSlot("coords")
			local _, relBottom = ScreenRect(rel)
			local l, _, r = ScreenRect(M:MapFrame())
			local s = EffScale(Minimap)
			if relBottom and l and s then
				local top = relBottom + y * s
				return l, top - h * s, r, top
			end
		end
	elseif part == "tracker" then
		local qt = MelloUI:GetModule("QuestTracker")
		local f = (qt and qt.isEnabled and _G.MelloUIQuestTracker) or _G.ObjectiveTrackerFrame
		if f and f:IsShown() then
			return ScreenRect(f)
		end
	end
	return nil
end

-- M:ColumnOrder's list and the tops it is sorted by, reused (no garbage);
-- parts at one height keep M.COLUMN_PARTS's order
Column.order, Column.tops, Column.rank = {}, {}, {}
for i, part in ipairs(M.COLUMN_PARTS) do
	Column.rank[part] = i
end
function Column.ByTop(a, b)
	local ta, tb = Column.tops[a], Column.tops[b]
	if ta ~= tb then
		return ta > tb
	end
	return Column.rank[a] < Column.rank[b]
end

-- The parts shown, top to bottom as they stand on the screen now (a part
-- that cannot be read plainly is left out). One table, reused on every call:
-- read it, don't keep or change it.
function M:ColumnOrder()
	local order, tops = Column.order, Column.tops
	for i = #order, 1, -1 do
		order[i] = nil
	end
	for _, part in ipairs(M.COLUMN_PARTS) do
		local _, _, _, t = self:ColumnPart(part)
		if t then
			tops[part] = t
			order[#order + 1] = part
		end
	end
	table.sort(order, Column.ByTop)
	return order
end

-- the frame the column lines up to (M:ColumnWidth's `line`) and its width
-- and the map's on the screen; nil while it cannot be read plainly
function Column.Line()
	local shown = M:MapFrame()
	local l, _, r = ScreenRect(shown)
	if not (l and r > l) then
		return nil
	end
	local map = r - l
	local f = skin and skin.square
	if f and f:IsShown() then
		local fl, _, fr = ScreenRect(f)
		if fl and fr - fl > map then
			return f, fr - fl, map
		end
	end
	return shown, map, map
end

function M:ColumnWidth()
	if not (active and Minimap) then
		return nil, nil
	end
	local _, line, map = Column.Line()
	if not line then
		return nil, nil
	end
	return map, line
end

function M:ColumnAnchor()
	if not (active and Minimap) then
		return nil
	end
	local region = Column.Line()
	local _, lb = ScreenRect(region)
	local _, cb = self:ColumnRect()
	if not (lb and cb) then
		return nil
	end
	return region, "BOTTOMRIGHT", math.min(0, cb - lb)
end

function Column.Fire()
	-- (0.22.0) the square map's dial under the zone header as the frame stands once laid (written only if that moved
	-- it: Size.Dial)
	if Size.held and Size.home then
		Size.Dial(Size.home, Size.cw, Size.ch)
	end
	MelloUI:Fire("column")
end

function M:LayColumn()
	if Kit.NextFrame then
		Kit:NextFrame("Minimap column", Column.Fire)
	else
		C_Timer.After(0, Column.Fire)
	end
end

-- What moves the column without the map's frame being laid again: Route's
-- line (or Route) switched, the minimap cluster dragged by the window mover
-- (its place is a setting) or UI Modifications switched, Edit Mode closed
-- (the map moved or sized there), the UI Scale, a Font Style (the line's
-- height), a profile; and the world entered and Edit Mode's layout applied
-- (at login the map and the game's tracker take their places then). Heard
-- whether this module is on or not; each only asks for the next frame's
-- 'column'. (Edit Mode's Size: the container's SetScale hook, M:Relayout.)
function Column.Lay()
	M:LayColumn()
end

MelloUI:On("setting", function(module, key)
	if (module == "Route" and key == "distanceText") or (module == "UIModifications" and key == "positions") then
		M:LayColumn()
	end
end, "Minimap column")
MelloUI:On("module", function(name)
	if name == "Route" or name == "UIModifications" then
		M:LayColumn()
	end
end, "Minimap column")
MelloUI:On("editmode", function(entering)
	if not entering then
		M:LayColumn()
	end
end, "Minimap column")
function Column.Restart()
	M:LayColumn()
end

MelloUI:On("scale", Column.Lay, "Minimap column")
MelloUI:On("fonts", Column.Lay, "Minimap column")
MelloUI:On("restart", Column.Restart, "Minimap column")
do
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	pcall(ev.RegisterEvent, ev, "EDIT_MODE_LAYOUTS_UPDATED")
	Perf.SetScript(ev, "OnEvent", Column.Lay)
end

function M:OnSettingChanged(key, _, db)
	self.db = db
	if key == "width" or key == "height" then
		-- a size of the player's own: the old Size is never taken over after it; the Book frame keeps it (Size.Book)
		db.sizeMigrated = true
		db.sizeOwn = true
		-- the map's size first: the Services row takes its width (Size.Changed)
		if Kit.NextFrame then
			Kit:NextFrame("Minimap size", Size.Changed)
		else
			Size.Changed()
		end
		return
	end
	if key == "shape" or key == "squareBorder" or key == "servicesMerge" then
		if key == "shape" then
			Size.Lay()   -- (the round map is as tall as it is wide)
		end
		LayoutWithServices()
		-- the shape switched: Services' minimap button onto the new shape's
		-- edge (it read the game's shape answer before the new mask set it;
		-- review, 2026-09-25)
		if key == "shape" then
			ServicesLayout()
		end
	end
end

-- The minimap's picture choices, for the Configurator's picture rows and the
-- installer's minimap step (PickerGroups: each section's key, title, kind
-- and choices)
function M:PickerGroups()
	return { { id = "minimap", title = "Minimap", hint = "Click to choose the minimap's shape and its square border.", sections = {
		{ key = "shape", title = "Shape", kind = "frame", choices = SHAPES },
		{ key = "squareBorder", title = "Square Border", kind = "frame", choices = BORDERS },
	} } }
end

function M:OnDisable()
	Deactivate()
	MapHidden.Sync()   -- (off: everything given back)
end

--------------------------------------------------------------------------------
-- /mmdump [frames|reps|buttons]: the cluster's art (buttons: the other addons' minimap buttons). Opens the copy window.
--------------------------------------------------------------------------------
SLASH_MELLOMMDUMP1 = "/mmdump"
SlashCmdList.MELLOMMDUMP = function(msg)
	msg = (msg or ""):lower()
	MelloUI:ClearLog()
	if not MinimapCluster then
		MelloUI:Print("No minimap cluster.")
	else
		MelloUI:Print("== MinimapCluster  %s L%d; Minimap L%d; backdrop L%d", MinimapCluster:GetFrameStrata(), MinimapCluster:GetFrameLevel(),
			Minimap and Minimap:GetFrameLevel() or -1, MinimapBackdrop and MinimapBackdrop:GetFrameLevel() or -1)
		-- the size (0.15.0): the square map, the part it shows and its mask,
		-- Edit Mode's Size held
		local w, h = Size.Wanted()
		local sw, sh = PlainSize(M:MapFrame())
		local mw = PlainSize(Minimap)
		MelloUI:Print("== size  asked %s x %s; map %s square, shows %s x %s (%s); Edit Mode's Size %s, container %s",
			tostring(w), tostring(h), tostring(mw), tostring(sw), tostring(sh), tostring(Size.file or "no crop"),
			tostring(Size.editScale), tostring(Size.ContainerScale()))
		-- (onelook D7) the border laid, the merge, the painted skin
		local f = skin and skin.square
		MelloUI:Print("== look  border %s (saved %s); merged %s; painted skin %s; square frame %s",
			tostring(Border().value), tostring(M.db and M.db.squareBorder), tostring(Column.Merged()), tostring(Dress.on),
			tostring(f and f:IsShown() or false))
		local services = MelloUI:GetModule("Services")
		if msg == "buttons" then
			-- (2.1.117) the other addons' minimap buttons: where each stands, and the map it is laid for
			if services and services.DumpAddonButtons then
				services:DumpAddonButtons(function(...) MelloUI:Print(...) end)
			end
		elseif Dress.on then
			dresser:Dump(msg ~= "" and msg or nil)
		elseif Kit.DumpWindow then   -- (the painted engine's)
			Kit:DumpWindow(MinimapCluster, nil, msg ~= "" and msg or nil)
		end
	end
	MelloUI:ShowLog("mmdump " .. msg)
end
