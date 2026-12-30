--------------------------------------------------------------------------------
-- MelloUI - Questie in MelloUI's look (2.1.39; the user, 2026-11-10: "i want the questie Quest Tracker, with its
-- format inside of our Quest Tracker when Questie is enabled, i want our to step aside, so basically Questie Function
-- but our Look ... if questie has a quest tracker, i want its functions and layout, but our Look and feel").
--
-- Questie's tracker, while its tracker is on (Overlaps' questTracker: MelloUI's own steps aside, Modules/
-- QuestTracker.lua), keeps all it does -- its lines and their order, its clicks and menus, its sizes, its place -- and
-- wears MelloUI's tracker's look:
--   * the panel behind it: the palette's dark inner panel, the gold rim and the UI shade (W.Panel; the tracker's own
--     Art.PANEL_ALPHA), at the Quest Tracker's Background Opacity
--   * its title and its zones' names in the title face and the palette's gold, a hairline under each, as the
--     tracker's title and headings: texts of MelloUI's own laid over Questie's (Questie's rows are as tall as its
--     own size, too small for the title face's), Questie's out of sight
--   * its quests and objectives in the interface text's face at Questie's own sizes, put on the moment Questie sets
--     its font (a hook on each line's text), so Questie measures and wraps them in that face. One font file there,
--     as Questie's own: a face only where it has the client's letters (Fonts' FaceFits), else Questie's stays
--   * its quests' + / - in the Configurator's glyphs (W.FlatOver), its zones' beside their names, its title's icon
--     the game's quest mark (as its icons on MelloUI's map), its quest items on the tracker's tray (W.TrayBox), its
--     quests' focus buttons (Questie 12.6) MelloUI's tracker's own quest marks (the !, the ?, Route's flag)
--   * its scroll bar in the Book's groove and knob while Oldschool's controls are on (QL.Bar: Widgets' BookScrollBar)
--   * a leveling guide's steps stay MelloUI's tracker's, docked on top of Questie's (Modules/QuestTracker.lua's Dock;
--     told here when Questie's shows, hides or changes size), on their own while Questie's has nothing to list (Empty)
-- Its quest icons never take the place of MelloUI's (the user, 2026-11-10: "didnt i say that we provide the look? this
-- way we have lost our own function which i like very much"): where MelloUI draws a kind itself -- the minimap's
-- objective marks, the game's map's givers and objective marks (Drawn) -- Questie's of that kind are out of sight, its
-- mouse off; on MelloUI's own map MapAddonPins lends it only what its layers leave out. The others on the minimap (and
-- on the game's map while MelloUI's map is off) wear MelloUI's pictures (QL.ICONS): the quest givers' marks, the icon
-- set's objectives -- put on Questie's own picture when Questie sets it (a hook on its icons' UpdateTexture), so its
-- fading, sizes, glow, clicks and tooltips stay Questie's; all given back when Questie lets the icon go (its Unload).
-- The Quest Tracker's settings on it (2.1.53, the user's word): its width (or the minimap's), height, text sizes, sort
-- and place written into Questie's own while the look is on, its own given back after (Apply, Give). No other setting
-- of Questie's written but two once (KeepOpenInDungeons; the nameplates'); a hook on its tracker's Update (that never
-- yields: never its Initialize, nor its line pool's, which do -- the no-hooks-on-coroutine-addons rule). Questie's own
-- look back whenever MelloUI's
-- Quest Tracker is switched off or Questie's tracker is. Made at its first dressing, never at login.
--   MelloUI.QuestieLook.Dress()   lay it again (after Questie's Update, a palette, a setting)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("QuestieLook")
local Number = MelloUI.Safe.Number
local hooksecurefunc = Perf.hooksecurefunc   -- (their time under this file's name in /melloperf)

local QL = {}
MelloUI.QuestieLook = QL

QL.PANEL_ALPHA = 0.94           -- (the tracker's own panel: Art.PANEL_ALPHA)
QL.TRAY_ALPHA = 0.95            -- (its quest items' tray: Art.TRAY_ALPHA)
QL.FLAT_OPTS = { area = "questTracker" }
QL.EDGE = 8                     -- the title's hairline in from the panel's sides
QL.MARK_ATLAS = "QuestTurnin"   -- the title's icon: the game's quest mark (MapAddonPins' QUESTIE_LOOK.complete)
QL.REDO = 0.2                   -- Questie's Update again once its lines took their faces (its own throttle: 0.1)

local S = { on = false, hooked = false, panel = nil, busy = false, redo = false }
-- (2.1.117, QL.ItemsRight) [Questie's quest item] = the quest's line it stands at the right of; [a quest's line] =
-- its buttons and where its text ends
S.righted, S.itemRows = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local owners = setmetatable({}, { __mode = "k" })   -- [Questie's line text] = its line (the hook laid)
local heads = setmetatable({}, { __mode = "k" })    -- [Questie's text: title, zone] = our text over it
local glyphs = setmetatable({}, { __mode = "k" })   -- [Questie's + / -, a zone line] = our glyph's holder
local rules = setmetatable({}, { __mode = "k" })    -- [a zone line] = its hairline
local layers = setmetatable({}, { __mode = "k" })   -- [a zone line] = our frame on it (Questie's lines are buttons:
                                                    -- a button colours texts of its own; this one draws ours)
local trays = setmetatable({}, { __mode = "k" })    -- [Questie's quest item] = its tray (false: none)
local marks = setmetatable({}, { __mode = "k" })    -- [Questie's title icon] = our picture on it

-- a module of Questie's (its loader's; nil when it is not there)
local function Questie(name)
	local L = rawget(_G, "QuestieLoader")
	if type(L) ~= "table" or type(L.ImportModule) ~= "function" then
		return nil
	end
	local ok, mod = pcall(L.ImportModule, L, name)
	return ok and type(mod) == "table" and mod or nil
end

local function Tracker()
	local m = MelloUI.modules and MelloUI.modules.QuestTracker
	return type(m) == "table" and m or nil
end

-- (2.1.44) Questie's switch on the Addons page, Use with MelloUI (Core/Integrations.lua): off, Questie in its own look
local function Used()
	local I = rawget(MelloUI, "Integrations")
	return not (I and not I.Use("Questie"))
end
QL.Used = Used

-- (2.1.51; the user, 2026-11-13, Questie's Quest Level Options at a set level below the player and MelloUI's map still
-- full of low quests: "i dont want melloUI Quests to show if Questie is active") Questie decides which quest givers and
-- turn-ins show while it is loaded and used with MelloUI (the Addons page): MelloUI's own step aside on every map (the
-- Quest List's QL.GiverGroups and its dungeon starters) and Questie's are drawn by its own rules -- its level options
-- too -- in MelloUI's pictures; a map's Quest givers switch shows or hides them. MelloUI's objective marks and quest
-- areas stay MelloUI's (the user, 2026-11-10: "our own function which i like very much")
-- (2.1.52, stage 2: MelloUI has no quest data of its own) so whenever Questie is there -- in MelloUI's look or, its
-- switch off, in its own (Core/QuestSource.lua's states) -- and never MelloUI's own
function QL.Givers()
	local QS = rawget(MelloUI, "QuestSource")
	return QS ~= nil and QS.Lib() ~= nil and type(rawget(_G, "Questie")) == "table"
end

-- dressed: MelloUI's Quest Tracker on, stepped aside for Questie's
local function On()
	local m = Tracker()
	local OV = rawget(MelloUI, "Overlaps")
	return (Used() and m and m.isEnabled and type(OV) == "table" and type(OV.By) == "function"
		and OV.By("questTracker") == "Questie") and true or false
end
QL.InUse = On   -- (2.1.53: the Quest Tracker's rows Questie's tracker has nothing for sleep by it: ownLines)

--------------------------------------------------------------------------------
-- Faces
--------------------------------------------------------------------------------

-- the interface text's face for a one-file text (nil: Questie's stays)
local function BodyFace()
	local face = type(MelloUI.FontFace) == "function" and MelloUI.FontFace("fontText") or nil
	if type(face) ~= "string" or face == "" then
		return nil
	end
	if type(MelloUI.FaceFits) == "function" and not MelloUI.FaceFits(face) then
		return nil
	end
	return face
end

-- Questie set a line's font (its SetMode: every Update, before it measures): the interface face on it at once, at
-- Questie's size and flags; its title lines' (zones) are ours to draw (Heads)
local function OnFont(fs, _, size, flags)
	if S.busy or not S.on then
		return
	end
	local line = owners[fs]
	if not line or rawget(line, "mode") == "zone" then
		return
	end
	local face = BodyFace()
	size = Number(size)
	if not (face and size and size > 0) then
		return
	end
	local k = type(MelloUI.FontFaceFactor) == "function" and MelloUI.FontFaceFactor("fontText", face) or 1
	S.busy = true
	pcall(fs.SetFont, fs, face, math.max(6, math.floor(size * k + 0.5)), type(flags) == "string" and flags or "")
	S.busy = false
end

-- a line's text hooked once (the lines Questie uses: the next Update measures them in the face)
local function Own(line)
	local fs = rawget(line, "label")
	if not fs or owners[fs] then
		return
	end
	owners[fs] = line
	hooksecurefunc(fs, "SetFont", OnFont)
	S.redo = true
end

-- our heading over Questie's text: the title face at Questie's size (the tracker's StyleText + Kit:TitleFont), the
-- palette's gold; its colour codes left out
local function Head(over, parent, width)
	local fs = heads[over]
	if not fs then
		fs = parent:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(false)
		heads[over] = fs
	end
	local _, size = over:GetFont()
	size = Number(size) or 12
	if fs.questieSize ~= size then
		fs.questieSize = size
		local Kit, base = MelloUI.Kit, GameFontNormal
		if Kit and Kit.TitleFont and Kit.fontSavedOf and Kit.fontSavedOf[fs] then
			pcall(Kit.TitleFont, Kit, fs, false)
		end
		local ok, path, _, flags = pcall(base.GetFont, base)
		if ok and path then
			MelloUI:SetFace(fs, path, size, flags or "", base)
		end
		if Kit and Kit.TitleFont then
			pcall(Kit.TitleFont, Kit, fs, true, true)
		end
		MelloUI.Look.Paint(fs, "selectedTrim", "text")
	end
	local text = MelloUI.Safe.Text(over:GetText()) or ""
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s*%+$", "")
	fs:SetText(text)
	fs:ClearAllPoints()
	fs:SetPoint("LEFT", over, "LEFT", 0, 0)
	-- (to the panel's right edge, given by the caller: Questie's text is as wide as its own face makes it, and the
	-- title face is wider -- the game, 2026-11-10: "Questie Tracker: 2..." cut short)
	fs:SetWidth(width or Number(over:GetWidth()) or 200)
	over:SetAlpha(0)
	fs:Show()
	return fs
end

local function Unhead(over)
	local fs = heads[over]
	if fs then
		fs:Hide()
		over:SetAlpha(1)
	end
end

--------------------------------------------------------------------------------
-- The pieces
--------------------------------------------------------------------------------

-- the panel behind the whole of it (the tracker's BuildKitLook: the chat's look)
local function Panel(base)
	if S.panel ~= nil then
		return S.panel
	end
	S.panel = false
	local Kit, W = MelloUI.Kit, MelloUI.Widgets
	if not (type(W) == "table" and W.Panel and W.HairSolid) then
		return false
	end
	local holder = CreateFrame("Frame", nil, base)
	holder:SetAllPoints(base)
	holder:SetFrameLevel(base:GetFrameLevel())
	holder:EnableMouse(false)
	W.Panel(holder, { on = true, alpha = QL.PANEL_ALPHA, rim = true })
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.OwnEdge then
		Rims:OwnEdge(holder)
	end
	if Kit and Kit.ShadeElement then
		Kit:ShadeElement(holder, "tracker"):Add(holder, { shape = "shade/square" })
	end
	local hair = W.HairSolid(holder, "ARTWORK")
	hair:SetHeight(1)
	holder.hair = hair
	S.panel = holder
	-- (2.1.39; the user, 2026-11-10: "did you make sure that other themes got their looks?") the looks MelloUI's own
	-- tracker wears (Modules/QuestTracker.lua's BuildKitLook): the tracker's parchment sheet while its Parchment is on
	-- (Kit:SetParchment shows and hides it), Questie's text in ink on it (QuestInk's surface of the questTracker area:
	-- the parchment's switch refreshes it by that name), and the Default skin's game headers (GameLook, below)
	holder.sheet = Kit and Kit.ParchmentSheet
		and Kit:ParchmentSheet(holder, base, { rect = base, margin = 3, area = "questTracker" }) or nil
	local QI = rawget(MelloUI, "QuestInk")
	if type(QI) == "table" and type(QI.Surface) == "function" then
		QI.Surface("questTracker", { sheet = true,
			on = function() return S.on and Kit and Kit.ParchmentOn and Kit:ParchmentOn("questTracker") or false end,
			roots = function() return rawget(_G, "Questie_BaseFrame") end })
	end
	local Skin = rawget(MelloUI, "Skin")
	if type(Skin) == "table" and Skin.Follow then
		Skin.Follow(holder, QL.GameLook)
	end
	return holder
end

-- (2.1.52; the test VM, 2026-11-14, the user: "Yes, keep it on") the panel's rim on the screen. Questie's default
-- place is the game's quest watch frame's (QuestieCompat.GetWatchFramePoint): its frame's right edge the screen's, and
-- the gold rim stands outward of the panel's edge (MelloUI.Rims.T: its band less its tuck) -- off the screen there.
-- A side of Questie's frame nearer the screen's edge than the rim's room: the panel's side in by what is missing, never
-- by more than that room (a tracker dragged past the screen's edge takes its panel with it). Clear of the edges, and
-- under the Default skin (no rim there: Rims:OwnEdge): the panel on Questie's frame as before. Laid at every dressing
-- (Questie's Update: its tracker moved or sized, the skin switched); Questie's frame and its place untouched
local function Inward(room, out, scale)
	return math.max(0, math.min(out, out - room)) / scale
end

-- (2.1.117; the user, 2026-12-07: "you keep insisting on Recreating the Artwork Chat GPT Creates instead of just using
-- the thing that he made for you") While Oldschool's Book frame is ChatGPT's painting whole (Kit.BookHud's sheet), its
-- stone band is the painting's for the panel's width -- taller than Questie's title row. The panel stands UP past
-- Questie's frame by what the band lacks: its lower line QL.BAND_AIR over Questie's first line (its header's foot).
-- 0 without that painting, in the game's look, and with Questie's title at the foot.
QL.BAND_AIR = 5
QL.RimOut = function()
	local Rims = rawget(MelloUI, "Rims")
	local T = type(Rims) == "table" and Rims.T or nil
	return T and (Number(T.band) or 0) - (Number(T.tuck) or 0) or 3.5
end

function QL.BandUp(base, panel)
	local Kit = MelloUI.Kit
	local BH = Kit and Kit.BookHud
	local header = rawget(_G, "Questie_HeaderFrame")
	if not (type(BH) == "table" and BH.TrackerSheet and BH.TrackerSheet() and not panel.game and header
		and header:IsShown()) then
		return 0
	end
	local top, bottom = Number(base:GetTop()), Number(base:GetBottom())
	local hTop, hBottom = Number(header:GetTop()), Number(header:GetBottom())
	local width = Number(base:GetWidth())
	if not (top and bottom and hTop and hBottom and width and width > 0)
		or (hTop + hBottom) / 2 < (top + bottom) / 2 then
		return 0
	end
	local bTop, room, line = BH.SheetBand(width, QL.RimOut())
	return math.max(0, math.floor((bTop + room + line + QL.BAND_AIR - (top - hBottom)) * 100 + 0.5) / 100)
end

local function Seat(base, panel)
	local inL, inB, inR, inT = 0, 0, 0, 0
	local Rims = rawget(MelloUI, "Rims")
	local T = type(Rims) == "table" and Rims.T or nil
	local out = T and (Number(T.band) or 0) - (Number(T.tuck) or 0) or 0
	-- (2.1.117: the painting whole stands out by its corners' caps too -- Kit.BookHud's sheet)
	local BH = MelloUI.Kit and MelloUI.Kit.BookHud
	local bw = Number(base:GetWidth())
	if out > 0 and bw and bw > 0 and type(BH) == "table" and BH.TrackerSheet and BH.TrackerSheet() then
		out = out + BH.SheetPast(bw, out)
	end
	if out > 0 and not panel.game then
		local Rect = MelloUI.Safe.ScreenRect
		local l, b, r, t = Rect(base)
		local sl, sb, sr, st = Rect(UIParent)
		local scale = Number(base:GetEffectiveScale())
		if l and sl and scale and scale > 0 then
			local px = out * scale
			inL, inB = Inward(l - sl, px, scale), Inward(b - sb, px, scale)
			inR, inT = Inward(sr - r, px, scale), Inward(st - t, px, scale)
		end
	end
	local up = S.up or 0   -- (the painting's band over Questie's title row: QL.BandUp)
	if panel.inL ~= inL or panel.inB ~= inB or panel.inR ~= inR or panel.inT ~= inT or panel.up ~= up then
		panel.inL, panel.inB, panel.inR, panel.inT, panel.up = inL, inB, inR, inT, up
		panel:ClearAllPoints()
		panel:SetPoint("TOPLEFT", base, "TOPLEFT", inL, up - inT)
		panel:SetPoint("BOTTOMRIGHT", base, "BOTTOMRIGHT", -inR, inB)
	end
end

-- (2.1.52; the configurator pass in the test VM, 2026-11-14: a taller minimap, or a second row of Services, lay under
-- Questie's tracker -- the user: "Yes, go ahead") where nobody placed it, Questie's tracker hangs under MelloUI's
-- minimap column as MelloUI's own tracker does (Modules/QuestTracker.lua's Glue): its top right corner QL.COLUMN_GAP
-- under the column's bottom, on the frame the column lines up to (MinimapPanel's ColumnAnchor) -- an anchor, so it
-- moves with the map; laid again at each dressing and at the bus's 'column' (the column's foot moved). "Nobody
-- placed it": Questie keeps no place of the player's (its TrackerLocation: nil in a profile until the first drag;
-- Questie's own Reset Tracker writes one too, the screen's middle -- seen in the test VM on 12.9) -- a tracker dragged
-- or reset is the player's, never moved. No setting of Questie's is written: its frame's one
-- anchor only, written when it stands elsewhere, never in a fight (the dressing's own rule). Without MelloUI's
-- minimap, or once the look goes off: back on Questie's own default (QuestieCompat.GetWatchFramePoint, as Questie
-- lays it at its start)
QL.COLUMN_GAP = 8   -- (MelloUI's own tracker's: Modules/QuestTracker.lua's COLUMN_GAP)

-- Questie's profile (its settings; nil before it made them)
local function Profile()
	local Q = rawget(_G, "Questie")
	local qdb = type(Q) == "table" and rawget(Q, "db")
	local profile = type(qdb) == "table" and qdb.profile
	return type(profile) == "table" and profile or nil
end

local function Unplaced()
	local profile = Profile()
	return profile ~= nil and profile.TrackerLocation == nil
end

local function Unfollow(base)
	if not S.followed then
		return
	end
	S.followed = nil
	if not (base and Unplaced()) or InCombatLockdown() then
		return   -- (a place of the player's since: Questie laid it there itself)
	end
	local QC = Questie("QuestieCompat")
	local own = QC and rawget(QC, "GetWatchFramePoint")
	if type(own) == "function" then
		local point = { pcall(own) }
		if point[1] and type(point[2]) == "string" then
			base:ClearAllPoints()
			pcall(base.SetPoint, base, unpack(point, 2))
		end
	end
end

-- (2.1.117; the brain, 2026-12-09) the Book frame's painting over the panel's top: its rails and its brass caps
-- (Kit.BookMinimap.TrackerRise, as MelloUI's own tracker's Art.PaintRise) -- the column's gap is kept under that paint;
-- 0 without the painting (the game's look, the parchment off, Questie's title row hidden: QL.BandUp's case)
function QL.PaintRise(base, panel)
	local Kit = MelloUI.Kit
	local BM = Kit and Kit.BookMinimap
	local header = rawget(_G, "Questie_HeaderFrame")
	if not (panel and not panel.game and type(BM) == "table" and BM.TrackerRise and header and header:IsShown()) then
		return 0
	end
	return BM.TrackerRise(Number(base:GetWidth()))
end

local function HangUnder(base, panel)
	local mp = Unplaced() and MelloUI:GetModule("MinimapPanel")
	if not (mp and mp.isEnabled and type(mp.ColumnAnchor) == "function") then
		Unfollow(base)
		return
	end
	local ok, region, point, dy = pcall(mp.ColumnAnchor, mp)
	dy = ok and Number(dy) or nil
	local scale = Number(base:GetEffectiveScale())
	if not (region and type(point) == "string" and dy and scale and scale > 0) then
		Unfollow(base)
		return
	end
	-- (a thousandth of a unit: a column that did not move lays the same)
	-- (under the column by the gap, by what its panel stands up past its frame -- QL.BandUp -- and by what the painting
	--  stands over its panel: QL.PaintRise)
	local y = math.floor((dy / scale - QL.COLUMN_GAP - (S.up or 0) - QL.PaintRise(base, panel)) * 1000 + 0.5) / 1000
	local at, rel, relPoint, x0, y0 = base:GetPoint(1)
	if not (base:GetNumPoints() == 1 and at == "TOPRIGHT" and rel == region and relPoint == point
		and Number(x0) == 0 and Number(y0) and math.abs(y0 - y) < 0.005) then
		base:ClearAllPoints()
		base:SetPoint("TOPRIGHT", region, point, 0, y)
	end
	S.followed = true
end

-- the Quest Tracker's Background Opacity on the panel's fill and its shade (Default: the backing band's strength)
local function Opacity(panel)
	local m = Tracker()
	local o = Number(m and m.db and m.db.opacity)
	o = o and math.max(0, math.min(1, o)) or 1
	if panel.panelFill then
		MelloUI.Widgets.Paint(panel.panelFill, "innerPanel", "fill", QL.PANEL_ALPHA * o)
	end
	local spec = m and m.BACKING
	if panel.backing and spec then
		panel.backing:SetStrength(spec.alpha * o)
	end
	local Kit = MelloUI.Kit
	local el = Kit and Kit.ShadeElement and Kit:ShadeElement(panel, "tracker")
	if el and el.SetAlpha then
		el:SetAlpha(o)
	end
end

-- (2.1.53; the user, 2026-11-15: "the Questie Custom Quest Tracker does not Respond to Any setting in the Quest Tracker
-- category in the Configurator", asked whether MelloUI may write them into Questie's own: "Yes, write them") Questie
-- lays its tracker from its own profile only, so while it wears MelloUI's look the Quest Tracker's settings are
-- written there, each only where it differs, and Questie's Update asked for once to lay them:
--   Width, or Match The Minimap's Width -> TrackerWidth (the minimap column's width on the screen, in Questie's units)
--   Height -> TrackerHeight
--   Text Size -> its quests' and zones' text, one size smaller its objectives' (as MelloUI's tracker draws them)
--   Header Text Size -> its title's
--   Nearest Quest First -> its sort By Proximity (off: its own sort, By Zone where its own was a nearness)
--   Reset Position -> its place forgotten (TrackerLocation): back under the minimap column (HangUnder)
-- Questie's own values kept the first time one is written (the Quest Tracker's keep, questieOwn: never in a profile,
-- a reload in between keeps them) and given back as the look goes off (Give). A size dragged on Questie's own corner
-- (Questie writes TrackerWidth / TrackerHeight as it sizes) comes back as MelloUI's Width (Match The Minimap's Width
-- off) and Height; Questie's own text and sort options are MelloUI's while the look is on. The settings Questie's
-- tracker has nothing for sleep in the Configurator (ownLines, Modules/QuestTracker.lua). (After nameplateEnabled and
-- minimizeTrackerInInstances, the third of Questie's settings MelloUI writes at the user's word; these while the look is
-- on only)
QL.SET_KEYS = { "TrackerWidth", "TrackerHeight", "trackerFontSizeQuest", "trackerFontSizeZone",
	"trackerFontSizeObjective", "trackerFontSizeHeader", "trackerSortObjectives",
	"trackerZoneSort", "trackerQuestSort", "trackerQuestSortReversed", "trackerQuestPadding" }
QL.SET_BY = { width = true, matchMinimap = true, maxHeight = true, textSize = true, headerSize = true, nearestFirst = true }
QL.SORT_NEAR = "byProximity"
QL.SORT_OWN = "byZone"   -- (Questie's default sort)
-- Questie 12.18 on: its one sort became a zone sort and a quest sort (its Migration 58), and the one key is read by
-- nothing any more -- seen in the test client's new Questie, 2026-12-08: Nearest Quest First wrote the old key, so
-- its quests stayed under a heading a zone. The nearest first is no zone sort (one group, "Quests") and its quests By
-- Proximity; Questie's own is its defaults
QL.SPLIT_NEAR = { trackerZoneSort = "none", trackerQuestSort = "proximity", trackerQuestSortReversed = false }
QL.SPLIT_OWN = { trackerZoneSort = "alphabetical", trackerQuestSort = "level", trackerQuestSortReversed = false }
S.want, S.wrote = {}, {}   -- [Questie's key] = MelloUI's value; the value it had after the last write (or look)

local function Round(v)
	return math.floor(v + 0.5)
end

-- (2.1.117) The drawing's measures of a quest's row, each of the painting's width (ChatGPT's concept, its frame 572 px
-- wide) -- the user, 2026-12-08, of the first build in their game: "you have moved the icons from the concept
-- placement, you have squished the quests together instead of spreading them out a bit and giving them room to
-- breathe ... i want 1-1 similatiry to the concept!"
QL.ROW = {
	medal = 0.094,      -- a quest's medallion (54 px), never past `most`
	most = 40,
	toRule = 0.026,     -- the medallion to the short rule beside it (15 px)
	toText = 0.023,     -- that rule to the quest's text (13 px)
	apart = 0.047,      -- one quest's medallion to the next one's (27 px)
	ruleEnd = 0.06,     -- the rule between two quests ends this far in from the frame's right edge (35 px)
	plate = 0.066,      -- the section plate's height (38 px), 16 to 26
	plateGap = 0.03,    -- the plate to the first medallion under it (17 px)
	bandGap = 0.012,    -- the band's lower line to the plate (5 px), never under 3
	pageIn = 3,         -- a medallion's least room from the page's left edge
	padLeast = 4, padMost = 30,
}

-- those measures for a tracker `width` wide -> S.row
function QL.RowPlan(width)
	local R, row = QL.ROW, S.row
	if not row then
		row = {}
		S.row = row
	end
	local W = math.max(1, width) + 2 * QL.RimOut()
	row.W = W
	row.medal = math.max(QL.MEDAL.least, math.min(R.most, W * R.medal))
	row.toRule, row.toText, row.apart, row.ruleEnd = W * R.toRule, W * R.toText, W * R.apart, W * R.ruleEnd
	row.plate = math.max(16, math.min(26, W * R.plate))
	row.plateGap, row.bandGap = W * R.plateGap, math.max(3, W * R.bandGap)
	return row
end

-- Questie's room under a quest (its trackerQuestPadding) for the drawing's air between two medallions: a medallion
-- stands past a quest of a name and one objective by what it is taller
function QL.RowPad(width, fontQuest, fontObjective)
	local row = QL.RowPlan(width)
	local two = fontQuest + fontObjective + 3
	return math.max(QL.ROW.padLeast, math.min(QL.ROW.padMost, Round(row.apart + math.max(0, row.medal - two)) - 2))
end

-- Questie's heading size (its trackerFontSizeZone) that makes a section's line hold the plate and the plate's gap to
-- the first medallion under it: Questie's heading line is its text's height and 4, and its list clips what stands
-- past it (seen in the test client: a plate lifted over the line was cut away)
function QL.HeadSize(width, fontQuest, fontObjective)
	local row = QL.RowPlan(width)
	local over = math.max(0, (row.medal - (fontQuest + fontObjective + 3)) / 2)
	return math.max(fontQuest, Round(row.plate + row.plateGap + over - 4))
end

-- the minimap column's width in Questie's units, while the tracker matches it (nil: Width's own)
local function ColumnWidth(base, db)
	if db.matchMinimap == false then
		return nil
	end
	local mp = MelloUI:GetModule("MinimapPanel")
	if not (mp and mp.isEnabled and type(mp.ColumnWidth) == "function") then
		return nil
	end
	local ok, _, line = pcall(mp.ColumnWidth, mp)
	line = ok and Number(line) or nil
	local scale = Number(base:GetEffectiveScale())
	if not (line and line > 0 and scale and scale > 0) then
		return nil
	end
	return Round(line / scale)
end

-- Questie dragging its tracker's corner (its own sizer: it writes the size itself meanwhile)
local function Sizing()
	local TB = Questie("TrackerBaseFrame")
	return TB ~= nil and rawget(TB, "isSizing") == true
end

-- Nearest Quest First into Questie's sort -> true while Questie lists its quests under sections, not zones
local function SortWants(profile, db, want, own)
	if profile.trackerQuestSort ~= nil then
		-- (the two sorts: SPLIT_NEAR. Off: Questie's own back, its defaults where its own was a nearness)
		want.trackerSortObjectives = nil
		local near = db.nearestFirst ~= false
		local was = own and own.trackerQuestSort
		if type(was) ~= "string" then
			was = profile.trackerQuestSort
		end
		local keep = not near and was ~= QL.SPLIT_NEAR.trackerQuestSort
		for k, v in pairs(QL.SPLIT_NEAR) do
			if near then
				want[k] = v
			elseif keep then
				local o = own and own[k]
				if o == nil then
					o = profile[k]
				end
				want[k] = o
			else
				want[k] = QL.SPLIT_OWN[k]
			end
		end
		return want.trackerZoneSort == "none"
	end
	for k in pairs(QL.SPLIT_NEAR) do
		want[k] = nil
	end
	if db.nearestFirst ~= false then
		want.trackerSortObjectives = QL.SORT_NEAR
	else
		local kept = own and own.trackerSortObjectives
		local was = type(kept) == "string" and kept or profile.trackerSortObjectives
		want.trackerSortObjectives = (type(was) == "string" and not was:find("^byProximity")) and was or QL.SORT_OWN
	end
	return not want.trackerSortObjectives:find("^byZone")
end

-- what MelloUI's settings make of Questie's (S.want)
local function Wants(base, profile, db)
	local want = S.want
	local text = Round(tonumber(db.textSize) or 13)
	want.TrackerWidth = ColumnWidth(base, db) or math.max(0, Round(tonumber(db.width) or 0))
	want.TrackerHeight = math.max(0, Round(tonumber(db.maxHeight) or 0))
	want.trackerFontSizeQuest = text
	want.trackerFontSizeZone = text
	want.trackerFontSizeObjective = math.max(6, text - 1)
	want.trackerFontSizeHeader = Round(tonumber(db.headerSize) or 16)
	local own = type(db.questieOwn) == "table" and db.questieOwn or nil
	local sections = SortWants(profile, db, want, own)
	-- (2.1.117) the painting's look: room under each quest for the drawing's air (QL.RowPad), and a section's heading
	-- line as tall as its plate and the plate's gap to the first medallion -- Questie's heading text, out of sight
	-- under ours, at the size that makes the line so (QL.HeadSize). Questie's own again without the painting
	local BH = MelloUI.Kit and MelloUI.Kit.BookHud
	local wide = want.TrackerWidth > 0 and want.TrackerWidth or (Number(base.GetWidth and base:GetWidth()) or 0)
	if type(BH) == "table" and BH.TrackerSheet and BH.TrackerSheet() and wide > 0 then
		want.trackerQuestPadding = QL.RowPad(wide, want.trackerFontSizeQuest, want.trackerFontSizeObjective)
		if sections then
			want.trackerFontSizeZone = QL.HeadSize(wide, want.trackerFontSizeQuest, want.trackerFontSizeObjective)
		end
	else
		want.trackerQuestPadding = own and own.trackerQuestPadding
	end
end

-- a size dragged on Questie's corner since the last write: MelloUI's Width / Height. A 0 is Questie's reset (its
-- Reset Tracker, a right-click on its corner: QuestieTracker:ResetLocation), never a size: MelloUI's written again
local function TakeBack(profile, db)
	local w, h = Number(profile.TrackerWidth), Number(profile.TrackerHeight)
	local ww, wh = S.wrote.TrackerWidth, S.wrote.TrackerHeight
	local newW = w and ww and w >= 1 and math.abs(w - ww) >= 1 and Round(w) or nil
	local newH = h and wh and h >= 1 and math.abs(h - wh) >= 1 and Round(h) or nil
	if not (newW or newH) then
		return
	end
	S.taking = true
	if newW then
		db.width, db.matchMinimap = newW, false
		MelloUI:NotifySettingChanged("QuestTracker", "width", newW)
		MelloUI:NotifySettingChanged("QuestTracker", "matchMinimap", false)
	end
	if newH then
		db.maxHeight = newH
		MelloUI:NotifySettingChanged("QuestTracker", "maxHeight", newH)
	end
	S.taking = false
end

-- MelloUI's settings into Questie's profile -> true when one was written (Questie's Update then lays it)
local function Apply(base)
	local profile, m = Profile(), Tracker()
	local db = m and m.db
	if not (profile and type(db) == "table") or Sizing() then
		return false
	end
	TakeBack(profile, db)
	Wants(base, profile, db)
	local changed = false
	for i = 1, #QL.SET_KEYS do
		local k = QL.SET_KEYS[i]
		local v = S.want[k]
		if v ~= nil and profile[k] ~= v then
			if type(db.questieOwn) ~= "table" then
				db.questieOwn = {}
			end
			if db.questieOwn[k] == nil then
				db.questieOwn[k] = profile[k]
			end
			profile[k] = v
			changed = true
		end
		S.wrote[k] = profile[k]
	end
	return changed
end

-- Questie's own values back (the look gone off)
local function Give()
	local profile, m = Profile(), Tracker()
	local db = m and m.db
	local own = type(db) == "table" and db.questieOwn
	if type(own) == "table" then
		if profile then
			for k, v in pairs(own) do
				profile[k] = v
			end
		end
		db.questieOwn = nil
	end
	for k in pairs(S.wrote) do
		S.wrote[k] = nil
	end
end

-- a setting changed (or the minimap column's width): written, and laid by Questie's Update at once
local function Settle()
	local base = rawget(_G, "Questie_BaseFrame")
	if not (S.on and base) or S.taking or InCombatLockdown() then
		return
	end
	if Apply(base) then
		local QT = Questie("QuestieTracker")
		if QT and type(QT.Update) == "function" then
			pcall(QT.Update, QT)
		end
	end
end

-- Reset Position: Questie's place forgotten, its tracker back under the minimap column (or on its own default place
-- without MelloUI's minimap: Unfollow)
local function Reset()
	local base, profile = rawget(_G, "Questie_BaseFrame"), Profile()
	if not (S.on and base and profile) or InCombatLockdown() then
		return
	end
	profile.TrackerLocation = nil
	S.followed = true
	QL.Dress()
end

-- a + or - of the Configurator's over a button of Questie's (its picture out of sight), or beside a zone's name
local function Glyph(key, parent, kind)
	local holder = glyphs[key]
	if holder == nil then
		local W = MelloUI.Widgets
		if not (type(W) == "table" and W.FlatOver) then
			glyphs[key] = false
			return nil
		end
		holder = CreateFrame("Frame", nil, parent)
		holder:EnableMouse(false)
		holder.flat = W.FlatOver(holder, kind, QL.FLAT_OPTS)
		glyphs[key] = holder
	end
	if not holder then
		return nil
	end
	local W = MelloUI.Widgets
	W.FlatShown(holder.flat, true)
	W.FlatKind(holder.flat, kind)
	W.FlatState(holder.flat, false)
	holder:Show()
	return holder
end

local function Unglyph(key)
	local holder = glyphs[key]
	if holder then
		holder:Hide()
	end
end

-- our frame on a zone line: its heading, hairline and glyph (shown and hidden with the line; the mouse Questie's)
local function Layer(line)
	local layer = layers[line]
	if not layer then
		layer = CreateFrame("Frame", nil, line)
		layer:SetAllPoints(line)
		layer:EnableMouse(false)
		layers[line] = layer
	end
	layer:Show()
	return layer
end

local sections = setmetatable({}, { __mode = "k" })   -- [a zone line] = the game's section bar behind it (Default)

-- the hairline under a zone's name, out to the panel's right edge (the tracker's section rows': the palette's border);
-- under the Default skin the game's module header bar behind the name instead (the tracker's Art.SectionLook)
local function Rule(line, layer, label, width)
	local game = S.panel and S.panel.game or false
	local t = rules[line]
	if not t then
		t = layer:CreateTexture(nil, "ARTWORK")
		t:SetHeight(1)
		MelloUI.Look.Paint(t, "border", "fill", 1)
		rules[line] = t
	end
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -1)
	t:SetWidth(width)
	t:SetShown(not game)
	-- (the user's game, 2026-11-10: "default one looks displaced", then "its still misplaced ingame") the bar on a frame
	-- of ours inside Questie's line -- so its list's scroll frame clips it with the line (on the panel, the bars of
	-- zones scrolled out of view showed over the docked guide) -- one level under the lines, and sized to Questie's
	-- zone line as the game sizes it to its header row (Blizzard_ObjectiveTrackerModule.xml: the 300 x 30 bar on a
	-- 26-high row, its text 7 in and centred in height): Questie's zone line is shorter (its zone font and padding),
	-- and at the bar's own size its lower edge ran across the next line and its ends past the panel. Its middle on the
	-- zone's name, from 7 before the name to the panel's right edge; hidden with the line by DressLine
	local art = sections[line]
	local Skin = rawget(MelloUI, "Skin")
	if game and not art and Skin and Skin.ART then
		local under = CreateFrame("Frame", nil, line)
		under:SetAllPoints(line)
		under:EnableMouse(false)
		under:SetFrameLevel(math.max(0, line:GetFrameLevel() - 1))
		art = under:CreateTexture(nil, "BACKGROUND")
		art:SetAtlas(Skin.ART.trackerSection, false)
		sections[line] = art
	end
	if art then
		local h = Number(line:GetHeight()) or 16
		art:ClearAllPoints()
		art:SetPoint("LEFT", label, "LEFT", -QL.SECTION_IN, 0)
		art:SetSize(width + QL.SECTION_IN, math.max(1, math.floor(h * QL.SECTION_H + 0.5)))
		art:SetShown(game)
	end
end
QL.SECTION_IN = 7          -- (the game's module header: its text 7 in from the bar's start)
QL.SECTION_H = 30 / 26     -- (its bar 30 high on a 26-high row: as much taller than Questie's zone line)

-- (2.1.39) the Default skin's look on Questie's tracker, as on MelloUI's own (its Art.GameLook: the user's pick 4B of
-- default_windows_sketch, "the game's headers, MelloUI's lines" on "a soft dark backing"): the game's tracker header
-- bar behind its title row, the module header bar behind each zone's name (Rule), the soft backing band under the
-- lines (the tracker's own BACKING) and no box -- the panel's fill, edges and hairline stand down; Modern as before.
-- Followed through MelloUI.Skin (laid now and at every switch); the zones' bars at the next dressing
function QL.GameLook(holder, isDefault)
	local game = isDefault and true or false
	holder.game = game
	if holder.panelFill then
		holder.panelFill:SetShown(not game)
	end
	for _, edge in ipairs(holder.panelEdges or {}) do
		edge:SetShown(not game)
	end
	local Skin = rawget(MelloUI, "Skin")
	local header = rawget(_G, "Questie_HeaderFrame")
	if game and not holder.headArt and header and Skin and Skin.ART then
		local art = holder:CreateTexture(nil, "BACKGROUND", nil, 1)
		art:SetAtlas(Skin.ART.trackerHead, true)
		art:SetPoint("CENTER", header, "CENTER", 0, 0)
		holder.headArt = art
		local m = Tracker()
		local spec = m and m.BACKING
		local band = spec and MelloUI.Shade and MelloUI.Shade:Band(holder, spec)
		if band then
			local rect = CreateFrame("Frame", nil, holder)
			rect:EnableMouse(false)
			rect:SetPoint("TOPLEFT", header, "BOTTOMLEFT", spec.feather, 0)
			rect:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -spec.feather, spec.featherY)
			band:Anchor(rect)
		end
		holder.backing = band
	end
	if holder.headArt then
		holder.headArt:SetShown(game)
	end
	if holder.backing then
		holder.backing:SetShown(game)
	end
	if game and holder.hair then
		holder.hair:Hide()
	end
	for _, t in pairs(rules) do
		t:SetShown(not game)
	end
	if not game then
		for _, art in pairs(sections) do
			art:Hide()   -- (shown again only on a zone's line, by the dressing below)
		end
	end
	-- (the zones dressed under the other look: laid again, out of this call -- the first one runs inside the dressing)
	if S.on then
		C_Timer.After(0, function()
			QL.Dress()
		end)
	end
end

-- a quest item on the tracker's tray (made out of a fight: Questie's buttons are secure ones)
local function Tray(btn)
	local tray = trays[btn]
	if tray == nil then
		trays[btn] = false
		local W = MelloUI.Widgets
		if not (type(W) == "table" and W.TrayBox) or InCombatLockdown() then
			trays[btn] = nil
			return
		end
		tray = W.TrayBox(btn, { alpha = QL.TRAY_ALPHA })
		tray:EnableMouse(false)
		tray:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
		tray:SetPoint("TOPLEFT", btn, "TOPLEFT", -2, 2)
		tray:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 2, -2)
		trays[btn] = tray
	end
	if tray then
		tray:Show()
	end
end

-- the title's icon: the game's quest mark over Questie's
local function Mark(icon)
	local tex = marks[icon]
	if not tex then
		tex = icon:CreateTexture(nil, "ARTWORK")
		tex:SetAllPoints(icon)
		tex:SetAtlas(QL.MARK_ATLAS)
		marks[icon] = tex
	end
	local own = rawget(icon, "texture")
	if own and own.SetAlpha then
		own:SetAlpha(0)
	end
	tex:Show()
end

local function Unmark(icon)
	local tex = marks[icon]
	if tex then
		tex:Hide()
		local own = rawget(icon, "texture")
		if own and own.SetAlpha then
			own:SetAlpha(1)
		end
	end
end

-- (the user's pick A of questie_focus_sketch, 2026-11-10: "A, our marks"; then "i still dont see our buttons to set the
-- route for the quest in the Questie quest tracker"; then, on Questie 12.0.4 in the game, "i dont see the navigation
-- buttons here") a quest line's mark is MelloUI's tracker's own, doing what it does there, whatever Questie's version:
-- the quest's mark (the tracker's Act.MarkIcon: under way the gold !, done the green ?, followed Route's flag -- red
-- with the beads, cream with the line). Its place: Questie 12.6 on, the slot it keeps for its focus button (while its
-- trackerShowQuestFocusButtons, on by default, keeps one; Questie's picture under ours out of sight); before, the
-- line's own left edge -- its - button stands 15 px in at any size (12.0.4's margins) -- or past the quest item that
-- takes that edge (none with two items: no room). A click follows the quest -- the game's super-track, the way Route
-- shows (QuestActs.Follow) -- and again lets it go; a right-click is Questie's own quest menu (its line's right click:
-- its focus there too). The hover's glow the mark added on itself (a HIGHLIGHT layer)
QL.MARK_HINT = "Click: follow it, the way shown  -  Click again: stop following  -  Right-click: Questie's menu"
QL.MARK_MAX = 14   -- (before 12.6: the mark in the 15 px left of the - button)
local routeMarks = setmetatable({}, { __mode = "k" })   -- [a quest line of Questie's] = our mark (a button of ours)
local covered = setmetatable({}, { __mode = "k" })      -- [Questie's focus button] = true while ours lies over it

local MarkClick = Perf.Shared("OnClick on a Questie quest line's MelloUI mark", function(self, button)
	local id = self.questID
	if not id then
		return
	end
	if button == "RightButton" then
		local line = self:GetParent()
		if line and line.Click then
			line:Click("RightButton")   -- (Questie's own quest menu: its line's right click)
		end
		return
	end
	local Act = rawget(MelloUI, "QuestActs")
	if type(Act) == "table" and type(Act.Follow) == "function" then
		Act.Follow(id)
	end
end, "script")

QL.MarkClick = MarkClick
function QL.MarkTip(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	if not (self.questID and pcall(GameTooltip.SetHyperlink, GameTooltip, "quest:" .. self.questID)) then
		GameTooltip:SetText(" ")
	end
	local c = MelloUI.Look.TipPalette().text   -- (a hint: small text is never mutedText)
	local W = MelloUI.Widgets
	if W and W.TipHint then
		W.TipHint(GameTooltip, W.Tr(QL.MARK_HINT), c[1], c[2], c[3], true)   -- (a hint leans)
	else
		GameTooltip:AddLine(QL.MARK_HINT, c[1], c[2], c[3], true)
	end
	GameTooltip:Show()
end
local MarkEnter = Perf.Shared("OnEnter on a Questie quest line's MelloUI mark", QL.MarkTip, "script")

-- Questie's focus picture back (no mark of ours over it)
local function Uncover(focus)
	if not covered[focus] then
		return
	end
	covered[focus] = nil
	local nt, hl = focus:GetNormalTexture(), focus:GetHighlightTexture()
	if nt then
		nt:SetAlpha(1)
	end
	if hl then
		hl:SetAlpha(1)
	end
end

local function Unroute(line)
	local m = routeMarks[line]
	if m then
		m:Hide()
	end
	QL.Unmedal(line)
	local focus = rawget(line, "questFocus")
	if focus then
		Uncover(focus)
	end
end

-- Questie's quest items on a line (before 12.6 they take its left edge): how many, the first one's width
local function ItemsOn(line)
	local n, w = 0, nil
	for i = 1, 50 do
		local btn = rawget(_G, "Questie_ItemButton" .. i)
		if not btn then
			break
		end
		if btn:IsShown() and btn:GetParent() == line and S.righted[btn] ~= line then   -- (one at the row's right: aside)
			n = n + 1
			w = w or Number(btn:GetWidth())
		end
	end
	return n, w
end
QL.ItemsOn = ItemsOn

-- the mark laid again on a quest's title line (its follow and done state as they are now)
local function RouteMark(line)
	local focus = rawget(line, "questFocus")
	local quest = rawget(line, "Quest")
	local id = type(quest) == "table" and Number(rawget(quest, "Id")) or nil
	local tracker, Act = Tracker(), rawget(MelloUI, "QuestActs")
	local Q = rawget(_G, "Questie")
	local profile = type(Q) == "table" and type(Q.db) == "table" and Q.db.profile
	if not (id and type(profile) == "table" and rawget(line, "mode") == "quest" and line:IsShown() and tracker
		and type(tracker.MarkIcon) == "function" and type(Act) == "table" and type(Act.Followed) == "function") then
		Unroute(line)
		return
	end
	-- (its place: Questie's focus slot from 12.6 on; before, the line's left edge or past its quest item)
	local items, itemW = 0, nil
	if focus then
		if profile.trackerShowQuestFocusButtons == false then
			Unroute(line)
			return
		end
	else
		items, itemW = ItemsOn(line)
		if items > 1 then
			Unroute(line)
			return
		end
	end
	-- (2.1.117) the drawing's look: MelloUI's tracker's medallion in the mark's stead
	if focus and QL.Medal(line, focus, id, tracker, Act) then
		if routeMarks[line] then
			routeMarks[line]:Hide()
		end
		covered[focus] = true
		local nt, hl = focus:GetNormalTexture(), focus:GetHighlightTexture()
		if nt then
			nt:SetAlpha(0)
		end
		if hl then
			hl:SetAlpha(0)
		end
		return
	end
	QL.Unmedal(line)
	local m = routeMarks[line]
	if not m then
		m = CreateFrame("Button", nil, line)
		m:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		m.icon = m:CreateTexture(nil, "ARTWORK")
		m.icon:SetAllPoints(m)
		m.lit = m:CreateTexture(nil, "HIGHLIGHT")
		m.lit:SetAllPoints(m)
		m.lit:SetBlendMode("ADD")
		Perf.SetScript(m, "OnClick", MarkClick)
		Perf.SetScript(m, "OnEnter", MarkEnter)
		Perf.SetScript(m, "OnLeave", MelloUI.Widgets.TipLeave)
		routeMarks[line] = m
	end
	m.questID = id
	-- (its size Questie's buttons': its quest font's size + 3; over its focus button, a level up)
	local size = (Number(profile.trackerFontSizeQuest) or 10) + 3
	m:ClearAllPoints()
	if focus then
		m:SetSize(size, size)
		m:SetPoint("TOPRIGHT", focus, "TOPRIGHT", 0, 0)
		m:SetFrameLevel(focus:GetFrameLevel() + 1)
	else
		size = math.min(size, QL.MARK_MAX)
		m:SetSize(size, size)
		m:SetPoint("TOPLEFT", line, "TOPLEFT", items == 1 and (itemW or 0) + 3 or 0, 1)
		m:SetFrameLevel(line:GetFrameLevel() + 2)
	end
	local okC, done = pcall(C_QuestLog.IsComplete, id)
	local path = tracker.MarkIcon(okC and MelloUI.Safe.Value(done) == true, Act.Followed() == id)
	if m.path ~= path then
		m.path = path
		MelloUI.Icons.Set(m.icon, path)
		MelloUI.Icons.Set(m.lit, path)
	end
	m:Show()
	if not focus then
		return
	end
	covered[focus] = true
	local nt, hl = focus:GetNormalTexture(), focus:GetHighlightTexture()
	if nt then
		nt:SetAlpha(0)
	end
	if hl then
		hl:SetAlpha(0)
	end
end

-- the game's followed quest changed (a click here, on MelloUI's tracker, Route's own): the marks laid again
function QL.RefreshMarks()
	for line, m in pairs(routeMarks) do
		if m:IsShown() then
			RouteMark(line)
		end
	end
	QL.RefreshMedals()
end

--------------------------------------------------------------------------------
-- Dressing
--------------------------------------------------------------------------------

-- the title row: our heading, the icon, the hairline under it (over it with the title at the foot)
local function DressHeader(base, panel)
	local header = rawget(_G, "Questie_HeaderFrame")
	local tracked = header and rawget(header, "trackedQuests")
	local label = tracked and rawget(tracked, "label")
	local icon = header and rawget(header, "questieIcon")
	if icon then
		Mark(icon)
	end
	local hair = panel.hair
	if not (label and header:IsShown()) then
		hair:Hide()
		return
	end
	local right, left = Number(base:GetRight()), Number(label:GetLeft())
	-- (the panel's right edge: Questie's frame's, less what the panel stands in from the screen's edge -- Seat)
	Head(label, panel, right and left and math.max(1, right - (panel.inR or 0) - QL.EDGE - left) or nil)
	local top, bottom = Number(base:GetTop()), Number(base:GetBottom())
	local hTop, hBottom = Number(header:GetTop()), Number(header:GetBottom())
	if not (top and bottom and hTop and hBottom) then
		hair:Hide()
		return
	end
	local atFoot = (hTop + hBottom) / 2 < (top + bottom) / 2
	-- (2.1.52; the game, 2026-11-14, the user: "Yes, move it") under the title the hairline stands inside Questie's
	-- header, in the air under its text (the header is its font's size + 5 high): Questie's first line starts at the
	-- header's bottom with its text at the line's top, and 2 under the header the hairline ran through the top of the
	-- first zone's name. At the foot as before, 2 over the header: the line above ends in its own padding
	local y = (atFoot and (hTop + 2 - top) or (hBottom + 2 - top)) + (panel.inT or 0)   -- (from the panel's top: Seat)
	hair:ClearAllPoints()
	hair:SetPoint("TOPLEFT", panel, "TOPLEFT", QL.EDGE, y)
	hair:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -QL.EDGE, y)
	hair:SetShown(not panel.game)   -- (the Default skin: the game's header bar instead, GameLook)
	-- (the user's game: "its still misplaced ingame") the Default skin's header bar across the panel, on the title
	-- row's middle -- Questie's header frame is not the panel's width, and centred on it the bar hung out to one side
	local art = panel.headArt
	if art then
		art:ClearAllPoints()
		art:SetPoint("CENTER", panel, "TOP", 0, (hTop + hBottom) / 2 - top)
		art:SetWidth(Number(base:GetWidth()) or 300)
	end
end

-- (2.1.117; the user's pick HUD A of docs/plans/hud-trade-oldschool.md: "no chrimson Cloth on chat and Quest
-- Tracker") Questie's tracker in Oldschool's Book frame, as MelloUI's own (Modules/QuestTracker.lua's Art.Book): the
-- title row in the frame's stone band on its heading plate (the row's foot: Questie's header's, under the panel's top),
-- our heading out of the ink (it lies on the stone); the panel's edge and the title's hairline stand down. The title at
-- the foot (Questie's header under its lines) keeps the panel's own look. Laid at every dressing (after DressHeader)
--
-- (2.1.117; the user, 2026-12-07: "make sure that the "Objectives" text and its background are centered in the middle
-- as "Quests" is, both in this quest Tracker and Reskined Questie Tracker, i want them both to share the same Look")
-- With the painting whole, the title row is MelloUI's tracker's: Questie's title in the standard's TrackerTitle face in
-- the very middle of the band on its plate (QL.Heading; smaller where the row does not hold it), and two round coins of
-- the drawing -- the fold at the right (a click is Questie's title's own: its tracker folded and opened), Questie's own
-- mark at the left (its icon's clicks and tooltip: its options, its journey). Questie's two buttons stay where it laid
-- them, out of sight and off the mouse while the coins stand for them (QL.Unheading gives both back); a drag on a coin
-- is Questie's own drag.
QL.COIN = 0.8          -- a coin's size, of the band's height (the drawing's)
QL.COIN_AT = 0.092     -- its middle in from the painting's outer edge, of the painting's width (the drawing's)
QL.TITLE_MIN = 9
local coinOf = {}      -- [a coin] = Questie's button it stands for

local CoinClick = Perf.Shared("OnClick on a coin of Questie's tracker title", function(self, button)
	local own = coinOf[self]
	if own and own.Click and not InCombatLockdown() then
		own:Click(button)
	end
end, "script")
local CoinEnter = Perf.Shared("OnEnter on a coin of Questie's tracker title", function(self)
	self.ring:State(true, false)
	local own = coinOf[self]
	local fn = self.tip and own and own:GetScript("OnEnter")
	if fn then
		pcall(fn, self)
	end
end, "script")
local CoinLeave = Perf.Shared("OnLeave on a coin of Questie's tracker title", function(self)
	self.ring:State(false, false)
	GameTooltip:Hide()
end, "script")
local CoinDrag = Perf.Shared("OnDragStart on a coin of Questie's tracker title", function(self)
	local own = coinOf[self]
	local fn = own and own:GetScript("OnDragStart")
	if fn then
		pcall(fn, own, "LeftButton")
	end
end, "script")
local CoinDrop = Perf.Shared("OnDragStop on a coin of Questie's tracker title", function(self)
	local own = coinOf[self]
	local fn = own and own:GetScript("OnDragStop")
	if fn then
		pcall(fn, own, "LeftButton")
	end
end, "script")

-- a text of ours on stone (a plate, a coin): out of the parchment's ink before it is dressed -- QuestInk's Plain hands
-- the string its own font back, so it comes first
function QL.OffInk(fs)
	local QI = rawget(MelloUI, "QuestInk")
	if type(QI) == "table" and QI.noInk then
		QI.noInk[fs] = true
		if QI.Plain then
			QI.Plain(fs)
		end
	end
end

-- a glyph of the widget sheet on a coin's dark stone: the standard's selected ink for it (the area's palette is the
-- parchment's: its gold is an ink, dark on the stone -- seen in the test client)
function QL.CoinInk(tex)
	local Design = rawget(MelloUI, "Design")
	local r, g, b
	if type(Design) == "table" and Design.Ink then
		r, g, b = Design:Ink("DS", "SelectedText")
	end
	if r then
		MelloUI.Look.Unpaint(tex)
		tex:SetVertexColor(r, g, b, 1)
	else
		MelloUI.Widgets.Paint(tex, "selectedTrim", "vertex")
	end
end

-- a coin's glyph, `across` wide: ChatGPT's painted one, as made (the user, 2026-12-08: "dont ever use icons that are
-- not generated by ChatGPT, these ones clearly dont fit" -- of MelloUI's own drawn glyphs on these coins); MelloUI's
-- drawn one in the coin's ink only where the sheet has none of that name
function QL.CoinGlyph(tex, name, across)
	local BH = MelloUI.Kit and MelloUI.Kit.BookHud
	tex:SetSize(across, across)
	if type(BH) == "table" and BH.Icon and BH.Icon(tex, name, across) then
		return
	end
	MelloUI.Widgets.Glyph(tex, name)
	QL.CoinInk(tex)
end

local function Coin(panel, key, base)
	local c = panel[key]
	if c then
		return c
	end
	local BH = MelloUI.Kit.BookHud
	c = CreateFrame("Button", nil, panel)
	c:SetFrameLevel(base:GetFrameLevel() + 20)
	c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	c:RegisterForDrag("LeftButton")
	c.ring = BH.Round(c, "round_small", "BACKGROUND", 1)
	c.glyph = c:CreateTexture(nil, "ARTWORK", nil, 1)
	c.glyph:SetPoint("CENTER", c, "CENTER", 0, 0)
	Perf.SetScript(c, "OnClick", CoinClick)
	Perf.SetScript(c, "OnEnter", CoinEnter)
	Perf.SetScript(c, "OnLeave", CoinLeave)
	Perf.SetScript(c, "OnDragStart", CoinDrag)
	Perf.SetScript(c, "OnDragStop", CoinDrop)
	panel[key] = c
	return c
end

local function CoinLay(c, panel, size, x, mid, glyph, turned)
	c:SetSize(size, size)
	c:ClearAllPoints()
	c:SetPoint("CENTER", panel, x < 0 and "TOPRIGHT" or "TOPLEFT", x, -mid)
	c.ring:Lay(c, size)
	local across = math.floor(size * 0.56 + 0.5)
	if c.kind ~= glyph or c.across ~= across then
		c.kind, c.across = glyph, across
		QL.CoinGlyph(c.glyph, glyph, across)
	end
	c.glyph:SetRotation(turned and math.pi or 0)
	c:Show()
end

function QL.Unheading(panel)
	if not (panel and panel.headed) then
		return
	end
	panel.headed = nil
	for _, key in ipairs({ "foldCoin", "menuCoin" }) do
		local c = panel[key]
		if c then
			c:Hide()
			local own = coinOf[c]
			if own and own.EnableMouse then
				own:EnableMouse(true)
			end
		end
	end
	if panel.book then
		panel.book.wide, panel.book.keep, panel.book.drop = nil, nil, nil
	end
end

-- -> true where the heading is laid (the frame then lays its plate round `fs`)
function QL.Heading(base, panel, tracked, label, fs, icon)
	local Kit, Design, W = MelloUI.Kit, rawget(MelloUI, "Design"), MelloUI.Widgets
	local BH = Kit.BookHud
	local width = Number(panel:GetWidth())
	if not (width and width > 0 and type(Design) == "table" and Design.Ready and Design:Ready() and BH.Round
		and type(W) == "table" and W.Glyph and W.Paint) then
		return false
	end
	local out = QL.RimOut()
	local top, room = BH.SheetBand(width, out)
	local mid = top + room / 2
	local size = math.max(12, math.floor(room * QL.COIN + 0.5))
	local at = QL.COIN_AT * (width + 2 * out) - out
	local keep = at + size / 2 + 5
	-- the two coins
	local fold = Coin(panel, "foldCoin", base)
	coinOf[fold] = tracked
	CoinLay(fold, panel, size, -at, mid, "chevron", rawget(tracked, "mode") == 0)
	tracked:EnableMouse(false)
	local menu = panel.menuCoin
	if icon then
		menu = Coin(panel, "menuCoin", base)
		menu.tip = true
		coinOf[menu] = icon
		CoinLay(menu, panel, size, at, mid, "question", false)
		icon:EnableMouse(false)
		local tex = marks[icon]
		if tex then
			tex:Hide()   -- (the coin is its mark now; Questie's own picture stays out of sight: Mark)
		end
	elseif menu then
		menu:Hide()
	end
	-- the title: the standard's face, in the band's very middle; smaller where the row does not hold it
	QL.OffInk(fs)
	local text = MelloUI.Safe.Text(fs:GetText()) or ""
	local face = Design:Role("TrackerTitle", text)
	local _, want = label:GetFont()
	want = Number(want) or 12
	if Kit.TitleFont and Kit.fontSavedOf and Kit.fontSavedOf[fs] then
		pcall(Kit.TitleFont, Kit, fs, false)
	end
	fs.questieSize = nil   -- (Head's own face again at the next dressing without this heading)
	fs:SetWidth(0)
	local h = math.max(10, math.min(room - 4, room))
	local ends = 2 * (BH.EndWidth("head", h) + 2)
	local free = math.max(20, width - 2 * keep - ends)
	local worn = MelloUI:SetFace(fs, face, want, "")
	local wide = Number((fs.GetUnboundedStringWidth or fs.GetStringWidth)(fs))
	if wide and wide > free then
		want = math.max(QL.TITLE_MIN, math.floor(want * free / wide * 2) / 2)
		worn = MelloUI:SetFace(fs, face, want, "")
		wide = Number((fs.GetUnboundedStringWidth or fs.GetStringWidth)(fs))
	end
	fs:SetShadowOffset(0, 0)
	fs:SetJustifyH("LEFT")
	if wide then
		fs:SetWidth(wide + 2)
	end
	local r, g, b = Design:Ink("BI", "HeadingText")
	if r then
		MelloUI.Look.Unpaint(fs)
		fs:SetTextColor(r, g, b, 1)
	end
	local drop = worn and BH.TitleDrop and BH.TitleDrop(want, face, fs) or nil
	fs:ClearAllPoints()
	if drop then
		fs:SetPoint("TOP", panel, "TOP", 0, -(mid - drop))
	else
		fs:SetPoint("CENTER", panel, "TOP", 0, -mid)
	end
	panel.book.wide, panel.book.keep, panel.book.drop = 0.5, keep, drop
	panel.headed = true
	return true
end

-- (2.1.121; a player's report, 2026-12-11, "Questie Tracker Width looking funky") with the parchment off Questie's own
-- title row stands on the plate, and it starts too near the frame's left side for the plate's point. The frame stepped
-- out by that, the panel under it did not: a strip of the game's world inside its left rail, and the tracker wider
-- than the minimap it matches. So Questie's mark -- its title hangs on it -- stands in by it instead, and a title the
-- row does not hold then is drawn smaller, as QL.Heading's. Questie's Update lays the mark at its own place each time,
-- and this follows it. -> true: the title changed, the plate to lay again
function QL.TitleIn(base, panel, icon, fs)
	local inset = Number(panel.book.inset)
	local left, right, at = Number(panel:GetLeft()), Number(panel:GetRight()), icon and Number(icon:GetLeft())
	if not (inset and left and right and at) then
		return false
	end
	local changed = false
	local by = inset - (at - left)
	if by > 0.05 then
		local point, rel, relPoint, x, y = icon:GetPoint(1)
		x, y = Number(x), Number(y)
		if not (point == "TOPLEFT" and rel and x and y) then
			return false
		end
		icon:SetPoint(point, rel, relPoint, x + by, y)
		S.titleIn = true
		DressHeader(base, panel)   -- (the title's width from its new place)
		changed = true
	end
	local from = Number(fs:GetLeft())
	local wide = Number((fs.GetUnboundedStringWidth or fs.GetStringWidth)(fs))
	local free = from and right - inset - from - 2   -- (the glyphs' outline, and a size rounded)
	if free and wide and wide > free then
		local path, size, flags = fs:GetFont()
		size = Number(size)
		if path and size and size > QL.TITLE_MIN then
			MelloUI:SetFace(fs, path, math.max(QL.TITLE_MIN, math.floor(size * free / wide * 2) / 2), flags or "")
			fs.questieSize = nil   -- (Head's own size again at the next dressing)
			changed = true
		end
	end
	return changed
end

function QL.Book(base, panel)
	local Kit = MelloUI.Kit
	local header = rawget(_G, "Questie_HeaderFrame")
	local tracked = header and rawget(header, "trackedQuests")
	local label = tracked and rawget(tracked, "label")
	local fs = label and heads[label]
	local head
	if fs and fs:IsShown() and not panel.game and Kit and Kit.BookTracker then
		local top, bottom = Number(base:GetTop()), Number(base:GetBottom())
		local pTop, hTop, hBottom = Number(panel:GetTop()), Number(header:GetTop()), Number(header:GetBottom())
		if top and bottom and pTop and hTop and hBottom and (hTop + hBottom) / 2 >= (top + bottom) / 2 then
			head = pTop - hBottom
		end
	end
	local laid, plain = false, false
	if head then
		-- (the plate round Questie's icon and the title: the user in the game, 2026-12-07)
		local icon = rawget(header, "questieIcon")
		panel.book = panel.book or Kit:BookTracker(panel)
		local BH = Kit.BookHud
		-- (the painting whole: MelloUI's tracker's title row -- QL.Heading; else the plate round Questie's own)
		local headed = type(BH) == "table" and BH.TrackerSheet and BH.TrackerSheet()
			and QL.Heading(base, panel, tracked, label, fs, (icon and icon:IsShown()) and icon or nil)
		if headed then
			laid = panel.book:Lay(head, fs, fs)
		else
			QL.Unheading(panel)
			local from = (icon and icon:IsShown()) and icon or fs
			laid = panel.book:Lay(head, from, fs)
			plain = laid
			if laid and QL.TitleIn(base, panel, icon, fs) then
				laid = panel.book:Lay(head, from, fs)
			end
		end
	else
		QL.Unheading(panel)
		if panel.book then
			panel.book:Hide()
		end
	end
	if not laid then
		QL.Unheading(panel)
	end
	if S.titleIn and not plain then
		S.titleIn = nil
		S.redo = true   -- (Questie's mark at its own place again: its next Update)
	end
	panel.booked = laid
	for _, edge in ipairs(panel.panelEdges or {}) do
		edge:SetShown(not panel.game and not laid)
	end
	if laid then
		panel.hair:Hide()
	end
	local QI = rawget(MelloUI, "QuestInk")
	if fs and type(QI) == "table" and QI.noInk then
		QI.noInk[fs] = laid or nil
		if laid and QI.Plain and not panel.headed then   -- (QL.Heading's title is out of the ink already)
			QI.Plain(fs)
			MelloUI.Look.Paint(fs, "selectedTrim", "text")
		end
	end
end

--------------------------------------------------------------------------------
-- (2.1.117; the user, 2026-12-07: "i want them both to share the same Look, Modify the Questie Tracker to look the
-- same"; and of the buttons: "what we need is the active quest button, finished quest button, tracked quest button for
-- navigation and a separate quest item button ... i dont want 10 different icons to be shown at any moment ... mousing
-- over that icon should give other addon buttons expanded so that people can click it without cluttering the screen,
-- same effect like we do with the reminders") Questie's rows in the drawing's look while its title row is (the
-- panel's `headed`): Questie's lines, their order and their clicks stay Questie's.
--   a quest: ONE mark, MelloUI's tracker's medallion (its M.MedalNew / M.MedalSet: "!" under way, "?" to hand in, the
--            flag while Route follows it), hung from Questie's focus slot out into the margin, as big as the quest's
--            lines leave it; the short rule beside it and the rule under the quest, as there. Questie's own + / - is
--            out of sight: it comes out of the medallion under the pointer as a coin (the Reminders' way, Anim:Expand)
--            and goes back in when the pointer leaves both. Questie's quest item buttons stand at the row's right
--            (QL.ItemsRight), the text clear of them.
--   a zone:  its name in the standard's TrackerCategory face in the row's middle on the section plate, a small
--            chevron coin at the right for its fold (a picture: the click is the line's own, Questie's)
--------------------------------------------------------------------------------
local function BH_ShowThree(three, on)
	local BH = MelloUI.Kit and MelloUI.Kit.BookHud
	if type(BH) == "table" and BH.ShowThree then
		BH.ShowThree(three, on)
	end
end

-- (the drawing's fine lines, of its frame's 572 px: the short rule beside a medallion 1 px wide and 48 of the
-- medallion's 54 tall, its middle 4.5 px over the medallion's; the line between two quests 1.5 px. The user,
-- 2026-12-08: "the vertical and horizontal separation lines should match their concept art at all times" -- the same
-- in every row, whatever the quest holds)
QL.MEDAL = { least = 13, bar = 1 / 572, rule = 1.5 / 572, barTall = 48 / 54, barUp = 4.5 / 54, coin = 16, coinGap = 3,
	wide = 0.5 }
local medals = setmetatable({}, { __mode = "k" })    -- [a quest line of Questie's] = { m, bar, rule }
local blockH = setmetatable({}, { __mode = "k" })    -- [a quest line] = its quest's height down to the next one
local blockEnd = setmetatable({}, { __mode = "k" })  -- [a quest line] = true: its zone ends with it
local textH = setmetatable({}, { __mode = "k" })     -- [a quest line] = its text's height: its name to its last line
local plates = setmetatable({}, { __mode = "k" })    -- [a zone line] = { the plate's three, slot, hit }
-- (hid: [a button of Questie's under a medallion's look] = true while it is out of sight and off the mouse)
local fan = { coins = {}, opts = { count = 0 }, owner = nil, hid = setmetatable({}, { __mode = "k" }) }
local extent = {}

-- each shown quest's height (its name's line down to the next quest's or zone's; the last one's to the last line)
local function Extent(line)
	if not line:IsShown() then
		return
	end
	local mode = rawget(line, "mode")
	local top, bottom = Number(line:GetTop()), Number(line:GetBottom())
	local label = rawget(line, "label")
	local low = type(label) == "table" and label.GetBottom and Number(label:GetBottom()) or bottom
	if mode == "quest" or mode == "zone" then
		if extent.line and extent.top and top then
			blockH[extent.line] = extent.top - top
			blockEnd[extent.line] = (mode ~= "quest") or nil
			textH[extent.line] = extent.low and (extent.top - extent.low) or nil
		end
		extent.line, extent.top, extent.low = (mode == "quest") and line or nil, top, nil
	end
	extent.low = low or extent.low
	extent.bottom = bottom or extent.bottom
end

function QL.Extents()
	extent.line, extent.top, extent.bottom, extent.low = nil, nil, nil, nil
	QL.EachLine(Extent)
	if extent.line and extent.top and extent.bottom then
		blockH[extent.line] = extent.top - extent.bottom
		blockEnd[extent.line] = true
		textH[extent.line] = extent.low and (extent.top - extent.low) or nil
	end
end

-- a quest's medallion -> its size, the quest's text's height (its name down to its last line, read from the lines'
-- own texts) and the quest's whole height (Questie's room under it with it). The medallion's middle is its text's.
-- Every quest's medallion is the same size (the user, 2026-12-08: "i dont know why the last quest in the Quest Tracker
-- has its icon smaller than the rest" -- its size went by the quest's height, and the list's last quest has no room
-- under it)
function QL.MedalFit(line)
	local row = S.row
	local h = blockH[line] or (Number(line:GetHeight()) or 14)
	local text = textH[line]
	if not (text and text > 0) then
		text = math.max(8, h - (S.rowPad or 6))
	end
	return row and row.medal or 24, text, h
end

-- (2.1.117) The drawing's look: the quests' text starts where the drawing's does (QL.ROW.text of the width in from the
-- frame's edge), so the medallion has its room left of it. Questie's rows start 10 in and its slots (its focus, voice
-- and quest item buttons) put the text elsewhere: its rows stand right or left by the difference (its first line's
-- anchor: every other line hangs from it; never left of its frame), and its lines end as much earlier (its
-- TrackerLayout.MARGIN_RIGHT), short of the quest items' column at the right too while one shows (QL.ItemsRight).
-- -> true when it changed (Questie's Update then measures its lines again). Both Questie's own again as the look goes
-- (QL.Unshift)
QL.ROW.text, QL.ROW.shiftMost = 0.21, 32
local function FirstLine()
	local pool = Questie("TrackerLinePool")
	local first = pool and pool.GetLine and pool.GetLine(1) or rawget(_G, "linePool1")
	local TL = Questie("TrackerLayout")
	if type(first) == "table" and first.GetPoint and TL and type(TL.GetMargins) == "function" then
		return first, TL
	end
	return nil
end

function QL.Shift()
	local first, TL = FirstLine()
	local row = S.row
	if not (first and row) then
		return false
	end
	local ok, mg = pcall(TL.GetMargins)
	local quest = ok and type(mg) == "table" and Number(mg.quest) or nil
	local point, rel, relPoint, x, y = first:GetPoint(1)
	x, y = Number(x), Number(y)
	if not (quest and point == "TOPLEFT" and rel and x and y) then
		return false
	end
	if S.lineX == nil then
		S.lineX, S.marginR = x, Number(TL.MARGIN_RIGHT)   -- (Questie's own)
	end
	-- (the row's content: the quest's text, the same place whether a quest item shows in the list or not -- the item
	-- stands at the row's right in this look, QL.ItemsRight; Questie's empty item column left of the text is the
	-- medallion's room. Its rows may stand left of Questie's own start, never left of its frame)
	local by = math.max(-S.lineX, math.min(QL.ROW.shiftMost,
		Round(row.W * QL.ROW.text - QL.RimOut() - (S.lineX + quest))))
	-- (2.1.117; the user, 2026-12-08: "quest items on the quest tracker dislocate the text, put the quest icon on the
	-- opposite side") while one shows, Questie measures its lines short of the item's column at the right: they end
	-- before the button (the column from the rules' end, QL.ItemRight, to Questie's own end of its lines)
	local col = 0
	local edge = S.itemLeft and S.marginR and QL.ItemRight()
	local baseR = edge and Number(TL.GetBaseFrame and TL.GetBaseFrame() and TL.GetBaseFrame():GetRight())
	local size = Number(mg.itemButtonSize)
	if baseR and size then
		col = math.max(0, Round(baseR + S.lineX - S.marginR - (edge - size - QL.ITEM.gap)))
	end
	if S.shift == by and S.col == col then
		return false
	end
	S.shift, S.col = by, col
	first:ClearAllPoints()
	first:SetPoint("TOPLEFT", rel, relPoint, S.lineX + by, y)
	if S.marginR then
		TL.MARGIN_RIGHT = S.marginR + by + col
	end
	return true
end

-- the item column's right edge on the screen: the rules' end between the quests (QL.Medal's), inside the paper; nil
-- without the panel or its rows' plan
QL.ITEM = { gap = 4, pair = 2 }   -- the text to the button; one button to the next (Questie's own slot gap)
function QL.ItemRight()
	local panel, row = S.panel, S.row
	local panelR = panel and Number(panel:GetRight())
	if not (panelR and row and row.ruleEnd) then
		return nil
	end
	return panelR + QL.RimOut() - row.ruleEnd
end

-- (2.1.117) Questie's quest items at the row's right in the drawing's look: a quest's button (and its second one, left
-- of it) right-aligned on the rules' end, centred on the quest's name; the quest's name and objectives start where
-- every row's do (Questie's indent behind a second button undone) and end before the buttons. Laid once after each of
-- Questie's Updates (it anchors its buttons there, at their left column), out of a fight: Questie's are secure
-- buttons, and neither its Update nor this lays a thing in one. Their anchor stays Questie's line
function QL.ItemsRight()
	local righted = S.righted
	wipe(righted)
	local right = QL.ItemRight()
	local TL = Questie("TrackerLayout")
	local ok, mg = false, nil
	if TL and type(TL.GetMargins) == "function" then
		ok, mg = pcall(TL.GetMargins)
	end
	local quest, objective = ok and type(mg) == "table" and Number(mg.quest), ok and type(mg) == "table" and Number(mg.objective)
	if not (right and quest and objective) or InCombatLockdown() then
		return
	end
	local rows = S.itemRows
	wipe(rows)
	for i = 1, 50 do
		local btn = rawget(_G, "Questie_ItemButton" .. i)
		if not btn then
			break
		end
		local line = btn:IsShown() and btn:GetParent()
		if line and rawget(line, "mode") == "quest" and line:IsShown() then
			local r = rows[line] or {}
			rows[line] = r
			if rawget(line, "altButton") == btn then
				r.second = btn
			else
				r.first = btn
			end
		end
	end
	for line, r in pairs(rows) do
		local first = r.first or r.second
		local label = rawget(line, "label")
		local lineL = Number(line:GetLeft())
		if label and lineL then
			-- (centred on the quest's name: its first line where it runs to more)
			local fontH = Number(select(2, label:GetFont())) or 12
			local nameH = Number(label:GetHeight()) or fontH
			local mid = (nameH < 2 * fontH and nameH or fontH) / 2
			first:ClearAllPoints()
			first:SetPoint("RIGHT", line, "TOPLEFT", right - lineL, -mid)
			righted[first] = line
			local w = Number(first:GetWidth()) or 0
			if r.second and r.first then
				r.second:ClearAllPoints()
				r.second:SetPoint("RIGHT", r.first, "LEFT", -QL.ITEM.pair, 0)
				righted[r.second] = line
				w = w + QL.ITEM.pair + (Number(r.second:GetWidth()) or 0)
				-- (Questie moved the name right behind its second button: back to the row's start)
				label:ClearAllPoints()
				label:SetPoint("TOPLEFT", line, "TOPLEFT", quest, 0)
			end
			r.edge = right - w - QL.ITEM.gap
		end
	end
	-- each quest's name and objectives end before its buttons
	local at
	QL.EachLine(function(line)
		local mode = rawget(line, "mode")
		if mode == "quest" then
			at = rows[line]
		elseif mode ~= "objective" then
			at = nil
		end
		local label = at and at.edge and rawget(line, "label")
		if not (label and line:IsShown()) then
			return
		end
		if mode == "objective" and at.second and at.first then
			label:ClearAllPoints()
			label:SetPoint("TOPLEFT", line, "TOPLEFT", objective, 0)
		end
		local left = Number(label:GetLeft())
		if left then
			label:SetWidth(math.max(1, at.edge - left))
		end
	end)
end

function QL.Unshift()
	if S.lineX == nil then
		return
	end
	local first, TL = FirstLine()
	if first then
		local point, rel, relPoint, _, y = first:GetPoint(1)
		if point == "TOPLEFT" and rel then
			first:ClearAllPoints()
			first:SetPoint("TOPLEFT", rel, relPoint, S.lineX, Number(y) or 0)
		end
		if S.marginR then
			TL.MARGIN_RIGHT = S.marginR
		end
	end
	S.lineX, S.marginR, S.shift, S.col = nil, nil, nil, nil
end

local function FanOver()
	local m = fan.owner
	if m and m:IsMouseOver() then
		return true
	end
	for i = 1, fan.opts.count do
		if fan.coins[i]:IsMouseOver() then
			return true
		end
	end
	return false
end

function QL.FanShut(now)
	local m = fan.owner
	if not m then
		return
	end
	if now then
		for _, c in ipairs(fan.coins) do
			c:Hide()
		end
	elseif FanOver() then
		return
	else
		MelloUI.Anim:Collapse(fan.coins, m, fan.opts)
	end
	fan.owner = nil
end
local function FanLater()
	QL.FanShut(false)
end

local FanClick = Perf.Shared("OnClick on a coin of a Questie quest's medallion", function(self)
	local own = coinOf[self]
	QL.FanShut(true)
	if own and own.Click and not InCombatLockdown() then
		own:Click("LeftButton")
	end
end, "script")
local FanEnter = Perf.Shared("OnEnter on a coin of a Questie quest's medallion", function(self)
	self.ring:State(true, false)
	-- (the pointer crossed the frame's edge from the medallion: the coins stay, a way back in called off)
	if self.medal and self.medal:IsShown() then
		QL.FanOpen(self.medal)
	end
end, "script")
local FanLeave = Perf.Shared("OnLeave on a coin of a Questie quest's medallion", function(self)
	self.ring:State(false, false)
	C_Timer.After(0.2, FanLater)
end, "script")

-- one of Questie's buttons of a quest's line, shown by the medallion's look in its stead (its focus under the
-- medallion's follow, its + / - and its voice button out of the medallion under the pointer): out of sight and off
-- the mouse, its click still its own (the coin's: FanClick) -- and back (QL.Unmedal)
local function Quiet(btn)
	if btn then
		btn:SetAlpha(0)
		btn:EnableMouse(false)
		fan.hid[btn] = true
	end
end
local function Unquiet(btn)
	if btn and fan.hid[btn] then
		fan.hid[btn] = nil
		btn:SetAlpha(1)
		btn:EnableMouse(true)
	end
end

-- the i-th coin out of the medallion `m`, standing for Questie's button `own`
local function FanCoin(i, m, own, glyph, turned, moved)
	local c = fan.coins[i]
	local size = QL.MEDAL.coin
	if not c then
		c = CreateFrame("Button", nil, m)
		c:RegisterForClicks("LeftButtonUp")
		c.ring = MelloUI.Kit.BookHud.Round(c, "round_small", "BACKGROUND", 1)
		c.glyph = c:CreateTexture(nil, "ARTWORK", nil, 1)
		c.glyph:SetPoint("CENTER", c, "CENTER", 0, 0)
		Perf.SetScript(c, "OnClick", FanClick)
		Perf.SetScript(c, "OnEnter", FanEnter)
		Perf.SetScript(c, "OnLeave", FanLeave)
		c:Hide()
		fan.coins[i] = c
	end
	coinOf[c] = own
	c.medal = m
	-- (the panel's child, not the medallion's: Questie's list cuts away what stands past it, and the coins go out
	-- past the frame's left edge. In the strata of Questie's lines and over them -- a coin on the panel at the panel's
	-- own level lay under the line, which took its click; seen in the test client, 2026-12-08)
	local host = S.panel or m
	if c:GetParent() ~= host then
		c:SetParent(host)
	end
	c:SetFrameStrata(m:GetFrameStrata())
	c:SetFrameLevel(m:GetFrameLevel() + 5)
	c:SetSize(size, size)
	c.ring:Lay(c, size)
	local across = math.floor(size * 0.56 + 0.5)
	if c.glyphName ~= glyph then
		c.glyphName = glyph
		QL.CoinGlyph(c.glyph, glyph, across)
	end
	c.glyph:SetRotation(turned and math.pi or 0)
	if moved then
		-- (to the left, out past the frame's edge: the user, 2026-12-08, "the expanding buttons should be expanding
		-- towards the left since there is more room there"; to the right, over the quest, only where the screen ends
		-- left of the tracker)
		local step = (i - 1) * (size + QL.MEDAL.coinGap)
		local x
		if fan.left then
			x = -(fan.left + size / 2 + step)
		else
			x = (Number(m:GetWidth()) or size) / 2 + QL.MEDAL.coinGap + size / 2 + step
		end
		c:ClearAllPoints()
		c:SetPoint("CENTER", m, "CENTER", x, 0)
	end
end

-- how far left of a medallion's middle its coins start: past the frame's left edge (nil: the screen ends there, the
-- coins go right)
local function FanLeft(m)
	local M = QL.MEDAL
	local mx, pl = Number((m:GetCenter())), S.panel and Number(S.panel:GetLeft())
	if not (mx and pl) then
		return nil
	end
	local out = mx - (pl - QL.RimOut()) + M.coinGap
	if mx - out - 2 * (M.coin + M.coinGap) < 0 then
		return nil
	end
	return out
end

-- Questie's voice button of a line (Spoken's or VoiceOver's) -> "stop" while its quest's line is read out, else "play"
-- (its own picture tells: its file's name)
local function VoiceGlyph(pb)
	local nt = pb.GetNormalTexture and pb:GetNormalTexture()
	local file
	if nt then
		local ok, got = pcall(nt.GetTexture, nt)
		file = ok and type(got) == "string" and MelloUI.Safe.Text(got) or nil
	end
	return (file and file:lower():find("stop", 1, true)) and "stop" or "play"
end

-- the pointer on a quest's medallion: Questie's own buttons of that quest come out of it (the user, 2026-12-07: "i
-- dont want 10 different icons to be shown at any moment ... mousing over that icon should give other addon buttons
-- expanded"; 2026-12-08, of Spoken's voice button standing in the row: "instead of adding it to the mouseover
-- expendable main button")
function QL.FanOpen(m)
	local line = m:GetParent()
	local eq = line and rawget(line, "expandQuest")
	local pb = line and rawget(line, "playButton")
	if fan.owner and fan.owner ~= m then
		QL.FanShut(true)
	end
	if InCombatLockdown() then
		return
	end
	local moved, n = fan.owner ~= m, 0
	if moved then
		fan.left = FanLeft(m)
	end
	if eq and eq:IsShown() then
		n = n + 1
		FanCoin(n, m, eq, "chevron", rawget(eq, "mode") == 0, moved)
	end
	if pb and pb:IsShown() then
		n = n + 1
		FanCoin(n, m, pb, VoiceGlyph(pb), false, moved)
	end
	for i = n + 1, #fan.coins do
		fan.coins[i]:Hide()
	end
	if n == 0 then
		return
	end
	fan.owner, fan.opts.count = m, n
	MelloUI.Anim:Expand(fan.coins, m, fan.opts)
end

local MedalEnter = Perf.Shared("OnEnter on a Questie quest line's medallion", function(self)
	self.lit = true
	self.ring:State(true, false)
	QL.MarkTip(self)
	QL.FanOpen(self)
end, "script")
local MedalLeave = Perf.Shared("OnLeave on a Questie quest line's medallion", function(self)
	self.lit = nil
	self.ring:State(self.followed, false)
	GameTooltip:Hide()
	C_Timer.After(0.2, FanLater)
end, "script")

function QL.Unmedal(line)
	local t = medals[line]
	if t then
		if fan.owner == t.m then
			QL.FanShut(true)
		end
		t.m:Hide()
		t.bar.slot:Hide()
		t.rule.slot:Hide()
	end
	Unquiet(rawget(line, "questFocus"))
	Unquiet(rawget(line, "expandQuest"))
	Unquiet(rawget(line, "playButton"))
end

-- Questie's slots left of a quest's name, read from its own layout (TrackerLayout.GetMargins) -> where its quest
-- item's column starts, from the line's left, while one shows in the list (nil: none shows, or an older Questie)
function QL.ItemColumn()
	local TL = Questie("TrackerLayout")
	if not (TL and type(TL.GetMargins) == "function") then
		return nil
	end
	local ok, mg = pcall(TL.GetMargins)
	if not (ok and type(mg) == "table") then
		return nil
	end
	local quest, left, button = Number(mg.quest), Number(mg.itemButtonLeft), Number(mg.buttonSize)
	if quest and left and button and quest - left > button + 4 then
		return left
	end
	return nil
end

-- -> true where the quest's medallion is laid (its place Questie's focus slot: `focus`)
function QL.Medal(line, focus, id, tracker, Act)
	local Kit = MelloUI.Kit
	local BH = Kit and Kit.BookHud
	local panel = S.panel
	if not (panel and panel.headed and type(BH) == "table" and BH.LayThreeDown and type(tracker.MedalNew) == "function"
		and type(tracker.MedalSet) == "function") then
		QL.Unmedal(line)
		return false
	end
	local M = QL.MEDAL
	local t = medals[line]
	if not t then
		t = { m = tracker.MedalNew(line) }
		t.m:SetFrameLevel(line:GetFrameLevel() + 3)
		Perf.SetScript(t.m, "OnClick", QL.MarkClick)
		Perf.SetScript(t.m, "OnEnter", MedalEnter)
		Perf.SetScript(t.m, "OnLeave", MedalLeave)
		for _, key in ipairs({ "bar", "rule" }) do
			local g = BH.NewThree(line, "ARTWORK", 1)
			g.slot = CreateFrame("Frame", nil, line)
			g.slot:EnableMouse(false)
			if MelloUI.Shade and MelloUI.Shade.RoundToPixel then
				MelloUI.Shade:RoundToPixel(g.slot)   -- (a line a pixel thin stands on the screen's pixels)
			end
			for i = 1, 3 do
				g[i]:SetParent(g.slot)
			end
			t[key] = g
		end
		medals[line] = t
	end
	local m = t.m
	m.questID = id
	-- the drawing's row, from the line's left edge: the medallion, the short rule, the quest's text (Questie's, where
	-- its slots put it) -- the medallion's middle the text's, the rule under the quest in the middle of its room
	local row, label = S.row, rawget(line, "label")
	local lineL, panelL, panelR = Number(line:GetLeft()), Number(panel:GetLeft()), Number(panel:GetRight())
	local textX = label and lineL and Number(label:GetLeft())
	if not (row and textX and panelL and panelR) then
		QL.Unmedal(line)
		return false
	end
	textX = textX - lineL
	local size, text, h = QL.MedalFit(line)
	-- (the row's content starts at the quest's text, in every row alike -- its quest item stands at the row's right,
	-- QL.ItemsRight: the short rule and the medallion stand left of the text)
	local barW, ruleH = row.bar or 1, row.rule or 1
	local ruleX = textX - row.toText - barW
	local right = ruleX - row.toRule
	local pw = panelR - panelL
	local page = (BH.SheetPage and BH.SheetPage(pw, QL.RimOut()) or 4) + QL.ROW.pageIn
	size = math.max(M.least, math.min(size, right - (panelL + page - lineL)))
	m:ClearAllPoints()
	m:SetPoint("CENTER", line, "TOPLEFT", right - size / 2, -text / 2)
	local okC, done = pcall(C_QuestLog.IsComplete, id)
	tracker.MedalSet(m, size, okC and MelloUI.Safe.Value(done) == true, Act.Followed() == id)
	m:Show()
	Quiet(focus)
	Quiet(rawget(line, "expandQuest"))
	Quiet(rawget(line, "playButton"))
	-- the short rule beside it: the drawing's, the same in every row (its height the medallion's share, not the quest's)
	local bar, rule = t.bar, t.rule
	local tall = size * M.barTall
	bar.slot:ClearAllPoints()
	bar.slot:SetPoint("TOPLEFT", line, "TOPLEFT", ruleX, -text / 2 + size * M.barUp + tall / 2)
	bar.slot:SetSize(barW, tall)
	BH.LayThreeDown(bar, "quest_bar", bar.slot, barW)
	bar.slot:Show()
	-- the line under the quest towards the next one of its section, midway between the two quests' texts
	if not blockEnd[line] then
		rule.slot:ClearAllPoints()
		rule.slot:SetPoint("TOPLEFT", line, "TOPLEFT", ruleX, -(text + h) / 2 + ruleH / 2)
		rule.slot:SetSize(math.max(10, (panelR + QL.RimOut() - row.ruleEnd - lineL) - ruleX), ruleH)
		BH.LayThree(rule, "quest_rule", rule.slot, ruleH)
		rule.slot:Show()
	else
		rule.slot:Hide()
	end
	return true
end

-- a zone's fold while the quests are sorted by zone, in the drawing's look: ChatGPT's small coin at the right end of
-- the zone's name with its chevron, turned round for a folded zone (a picture: the click is the line's own,
-- Questie's). -> true where it stands; false in every other look (the Configurator's + / - there)
function QL.ZoneCoin(layer, label, width, folded)
	local BH = MelloUI.Kit and MelloUI.Kit.BookHud
	local c = layer.coin
	if not (S.panel and S.panel.headed and type(BH) == "table" and BH.Icon and BH.Round) then
		if c then
			c.slot:Hide()
		end
		return false
	end
	if not c then
		c = { slot = CreateFrame("Frame", nil, layer) }
		c.slot:EnableMouse(false)
		c.ring = BH.Round(c.slot, "round_small", "ARTWORK", 1)
		c.glyph = c.slot:CreateTexture(nil, "ARTWORK", nil, 2)
		c.glyph:SetPoint("CENTER", c.slot, "CENTER", 0, 0)
		layer.coin = c
	end
	local size = math.max(12, (Number(select(2, label:GetFont())) or 12) + 2)
	local across = math.floor(size * 0.56 + 0.5)
	if not BH.Icon(c.glyph, "chevron", across) then
		c.slot:Hide()
		return false
	end
	c.slot:SetSize(size, size)
	c.slot:ClearAllPoints()
	c.slot:SetPoint("RIGHT", label, "LEFT", width, 0)
	c.ring:Lay(c.slot, size)
	c.glyph:SetSize(across, across)
	c.glyph:SetRotation(folded and math.pi or 0)
	c.slot:Show()
	return true
end

function QL.RefreshMedals()
	for line, t in pairs(medals) do
		if t.m:IsShown() then
			RouteMark(line)
		end
	end
end

function QL.Unplate(line)
	local p = plates[line]
	if p then
		BH_ShowThree(p.three, false)
		p.hit:Hide()
	end
	Unquiet(rawget(line, "expandZone"))
end

-- the rows planned for the tracker's width before its lines are dressed: the drawing's measures (S.row), the room
-- Questie keeps under a quest, its quest item's column, where its rows start (QL.Shift), each quest's height
-- -> true when Questie has to measure its lines again
function QL.PlanRows(width)
	local row = QL.RowPlan(width)
	local profile = Profile()
	S.rowPad = (profile and Number(profile.trackerQuestPadding) or 4) + 2
	S.itemLeft = QL.ItemColumn()
	-- the drawing's fine lines in whole pixels of the screen, never under one (a line between two pixels is a smear)
	local Icons = MelloUI.Icons
	local ppu = Icons and Icons.PixelsPerUnit and Icons.PixelsPerUnit(S.panel) or 1
	row.bar = math.max(1, Round(row.W * QL.MEDAL.bar * ppu)) / ppu
	row.rule = math.max(1, Round(row.W * QL.MEDAL.rule * ppu)) / ppu
	local moved = QL.Shift()
	QL.ItemsRight()   -- (its quest items at the rows' right, before the lines' heights are read)
	QL.Extents()
	return moved
end

-- Questie's headings are sections ("Quests", "Recipes": the drawing's plate, one a kind) while it sorts by no zone, and
-- zones' names while it sorts by one: those keep the quiet line (a name, a hairline), never a plate each -- the user,
-- 2026-12-08, of a plate over every zone: "it looks awfull"
function QL.Sections()
	local profile = Profile()
	if not profile then
		return false
	end
	local zone = profile.trackerZoneSort
	if zone ~= nil then
		return zone == "none"
	end
	local sort = profile.trackerSortObjectives   -- (before Questie 12.18: its one sort)
	return type(sort) == "string" and not sort:find("^byZone")
end

QL.plated = setmetatable({}, { __mode = "k" })   -- [our heading] = true while it is dressed for a plate's stone

-- a heading off its plate (Questie sorting by zone again, the plate's look gone) -> true where its text was dressed
-- for the stone: the parchment's ink takes it again, and Head faces it anew
function QL.Unzone(line, fs)
	QL.Unplate(line)
	if not QL.plated[fs] then
		return false
	end
	QL.plated[fs] = nil
	local QI = rawget(MelloUI, "QuestInk")
	if type(QI) == "table" and QI.noInk then
		QI.noInk[fs] = nil
	end
	fs.questieSize = nil
	return true
end

-- -> true where the section's name is laid on its plate (`fs`: our heading over Questie's, Head)
function QL.ZonePlate(line, layer, label, fs)
	local Kit, Design = MelloUI.Kit, rawget(MelloUI, "Design")
	local BH = Kit and Kit.BookHud
	local panel = S.panel
	if not (panel and panel.headed and type(BH) == "table" and BH.NewThree and type(Design) == "table"
		and Design.Ready and Design:Ready()) then
		QL.Unplate(line)
		return false
	end
	local M = QL.MEDAL
	local p = plates[line]
	if not p then
		p = { three = BH.NewThree(layer, "BACKGROUND", 1), slot = layer:CreateTexture(nil, "BACKGROUND") }
		p.slot:Hide()   -- (the plate's place: anchored by, never drawn)
		-- (the fold: the plate's own click, handed to Questie's heading -- which lies under ours, off the mouse. The
		-- drawing has no button beside the plate)
		p.hit = CreateFrame("Button", nil, layer)
		p.hit:RegisterForClicks("LeftButtonUp")
		Perf.SetScript(p.hit, "OnClick", CoinClick)
		plates[line] = p
	end
	local pl, pr, ll = Number(panel:GetLeft()), Number(panel:GetRight()), Number(line:GetLeft())
	if not (pl and pr and ll) then
		QL.Unplate(line)
		return false
	end
	local ph = S.row and S.row.plate or 20
	QL.OffInk(fs)
	QL.plated[fs] = true
	local text = MelloUI.Safe.Text(fs:GetText()) or ""
	local _, size = label:GetFont()
	-- (Questie's heading size, never past what the plate holds)
	size = math.max(10, math.min(Number(size) or 12, Round(ph * 0.62)))
	if Kit.TitleFont and Kit.fontSavedOf and Kit.fontSavedOf[fs] then
		pcall(Kit.TitleFont, Kit, fs, false)
	end
	fs.questieSize = nil
	fs:SetWidth(0)
	MelloUI:SetFace(fs, (Design:Role("TrackerCategory", text)), size, "")
	fs:SetShadowOffset(0, 0)
	local wide = Number((fs.GetUnboundedStringWidth or fs.GetStringWidth)(fs)) or 40
	fs:SetWidth(wide + 2)
	local r, g, b = Design:Ink("BI", "HeadingText")
	if r then
		MelloUI.Look.Unpaint(fs)
		fs:SetTextColor(r, g, b, 1)
	end
	local e = BH.EndWidth("section", ph) + 3
	local pw = pr - pl
	-- (the plate in the panel's middle, half the panel wide as the drawing's, at the head of its line: the line is as
	-- tall as the plate and its gap to the first medallion -- QL.HeadSize)
	local w = math.min(pw - 48, math.max(wide + 2 * e, M.wide * pw))
	local mid = (pl + pr) / 2 - ll
	p.slot:ClearAllPoints()
	p.slot:SetPoint("TOP", line, "TOPLEFT", mid, 0)
	p.slot:SetSize(math.max(w, 2 * e), ph)
	fs:ClearAllPoints()
	fs:SetPoint("CENTER", p.slot, "CENTER", 0, 0)
	BH.LayThree(p.three, "section", p.slot, ph)
	BH_ShowThree(p.three, true)
	local ez = rawget(line, "expandZone")
	coinOf[p.hit] = ez
	p.hit:ClearAllPoints()
	p.hit:SetAllPoints(p.slot)
	p.hit:SetShown(ez ~= nil)
	Quiet(ez)
	return true
end

local function DressLine(line)
	local label = rawget(line, "label")
	if not label then
		return
	end
	Own(line)
	local mode = rawget(line, "mode")
	local zone = mode == "zone"
	if zone and line:IsShown() then
		local layer = Layer(line)
		-- (out to the panel's right edge, as the tracker's headings: Questie's label is as wide as its text)
		local base = rawget(_G, "Questie_BaseFrame")
		local right, left = Number(base and base:GetRight()), Number(label:GetLeft())
		local inR = S.panel and S.panel.inR or 0   -- (the panel in from the screen's edge: Seat)
		local width = right and left and math.max(1, right - inR - QL.EDGE - left) or (Number(label:GetWidth()) or 100)
		-- (its name up to the +/- at the right end)
		local headWide = math.max(1, width - (Number(select(2, label:GetFont())) or 12) - 4)
		local fs = Head(label, layer, headWide)
		local ez = rawget(line, "expandZone")
		local folded = ez and rawget(ez, "mode") == 0
		if QL.Sections() and QL.ZonePlate(line, layer, label, fs) then
			-- (the drawing's section plate: no hairline, the fold a coin)
			if rules[line] then
				rules[line]:Hide()
			end
			Unglyph(line)
			if layer.coin then
				layer.coin.slot:Hide()
			end
		else
			if QL.Unzone(line, fs) then
				Head(label, layer, headWide)   -- (it stood on a plate: its own face and ink again)
			end
			Rule(line, layer, label, width)
			if QL.ZoneCoin(layer, label, width, folded) then
				Unglyph(line)   -- (the drawing's look: ChatGPT's coin and chevron, no drawn + / -)
			else
				local g = Glyph(line, layer, folded and "plus" or "minus")
				if g then
					local s = Number(select(2, label:GetFont())) or 12
					g:SetSize(s, s)
					g:ClearAllPoints()
					g:SetPoint("RIGHT", label, "LEFT", width, 0)
				end
			end
		end
	else
		Unhead(label)
		Unglyph(line)
		QL.Unplate(line)
		if layers[line] then
			layers[line]:Hide()
		end
		if sections[line] then
			sections[line]:Hide()
		end
	end
	local eq = rawget(line, "expandQuest")
	if eq and eq:IsShown() then
		if S.panel and S.panel.headed then
			Unglyph(eq)   -- (the drawing's look: it comes out of the quest's medallion under the pointer, QL.FanOpen)
		else
			local g = Glyph(eq, eq, rawget(eq, "mode") == 0 and "plus" or "minus")
			if g then
				g:SetAllPoints(eq)
			end
		end
		local own = rawget(eq, "texture")
		if own and own.SetAlpha then
			own:SetAlpha(0)
		end
	end
	RouteMark(line)   -- (Questie 12.6 on: the focus slot)
end

local function Undress()
	QL.FanShut(true)
	for line in pairs(plates) do
		QL.Unplate(line)
	end
	if S.panel then
		QL.Unheading(S.panel)
		S.panel:Hide()
	end
	for over in pairs(heads) do
		Unhead(over)
	end
	for key in pairs(glyphs) do
		Unglyph(key)
		local own = type(key) == "table" and rawget(key, "texture")
		if own and own.SetAlpha then
			own:SetAlpha(1)
		end
	end
	for _, layer in pairs(layers) do
		layer:Hide()
	end
	for _, tray in pairs(trays) do
		if tray then
			tray:Hide()
		end
	end
	for icon in pairs(marks) do
		Unmark(icon)
	end
	for line in pairs(routeMarks) do
		Unroute(line)
	end
	for line in pairs(medals) do
		Unroute(line)   -- (a line that only ever wore the medallion)
	end
	QL.Unshift()
	wipe(S.righted)   -- (its quest items: in its own column again at the Update that follows, QL.Dress)
end

-- Questie's lines as many as its pool used (its accessors; the line globals named by index as a fallback)
local function Lines(fn)
	local pool = Questie("TrackerLinePool")
	local n = pool and type(pool.GetHighestIndex) == "function" and Number(pool.GetHighestIndex()) or 0
	for i = 1, n do
		local line = pool.GetLine and pool.GetLine(i) or rawget(_G, "linePool" .. i)
		if type(line) == "table" then
			fn(line)
		end
	end
end
QL.EachLine = Lines

-- (2.1.52, Core/QuestMoments.lua: an item picked up flies to its line) Questie's tracker line of a quest's objective,
-- shown: its text (or the line), else nil. Read only: the line's own fields as Questie sets them (TrackerLinePool:
-- mode "objective", Quest.Id, Objective.Index)
local lineFound, lineQuest, lineIndex
local function LineOf(line)
	if lineFound or rawget(line, "mode") ~= "objective" then
		return
	end
	local quest, objective = rawget(line, "Quest"), rawget(line, "Objective")
	if type(quest) == "table" and type(objective) == "table" and rawget(quest, "Id") == lineQuest
		and rawget(objective, "Index") == lineIndex and line:IsVisible() then
		lineFound = rawget(line, "label") or line
	end
end
function QL.ObjectiveLine(questID, index)
	lineFound, lineQuest, lineIndex = nil, questID, index
	Lines(LineOf)
	local found = lineFound
	lineFound = nil
	return found
end

-- (2.1.55, Modules/QuestTrackerPad.lua: the pad's stops on the tracker) Questie's shown quests, top to bottom:
-- { line (its name's line), bottom (its lowest shown line: the last objective), questID, item (its item button, shown) }.
-- Read only: the lines' own fields as Questie sets them (mode "quest" / "objective", Quest.Id)
function QL.TrackerQuests()
	local out, at = {}, nil
	Lines(function(line)
		if not line:IsVisible() then
			return
		end
		local mode, quest = rawget(line, "mode"), rawget(line, "Quest")
		local id = type(quest) == "table" and rawget(quest, "Id") or nil
		if mode == "quest" and id then
			at = { line = line, bottom = line, questID = id }
			out[#out + 1] = at
		elseif mode == "objective" and at and id == at.questID then
			at.bottom = line
		else
			at = nil
		end
	end)
	for i = 1, 50 do
		local btn = rawget(_G, "Questie_ItemButton" .. i)
		if not btn then
			break
		end
		if btn:IsShown() then
			local parent = btn:GetParent()
			for _, q in ipairs(out) do
				if q.line == parent then
					q.item = btn
				end
			end
		end
	end
	return out
end

-- (2.1.39; the user, 2026-11-10: "questie quest tracker does not load inside the dungeon" -- Questie folds its tracker
-- to its heading there, its Minimize In Instances, on by default -- then "Yes, switch it off once") while Questie's
-- tracker stands in MelloUI's place, its quests show in a dungeon as MelloUI's own tracker's did: that setting of
-- Questie's switched off once, as its own option does (the setting, then OnMinimizeInInstancesChanged: a tracker it
-- folded opened again). Remembered in the Quest Tracker's keep (questieInstancesOpen, never in a profile), so a player
-- who switches it on again in Questie keeps it. The second setting of another addon's MelloUI writes, at the user's
-- word, after the nameplates' (Modules/Nameplates.lua's QuestieIconsOff)
function QL.KeepOpenInDungeons()
	local m = Tracker()
	local db = m and m.db
	if type(db) ~= "table" or db.questieInstancesOpen then
		return false
	end
	local Q = rawget(_G, "Questie")
	local qdb = type(Q) == "table" and rawget(Q, "db")
	local profile = type(qdb) == "table" and qdb.profile
	if type(profile) ~= "table" then
		return false
	end
	db.questieInstancesOpen = true
	if profile.minimizeTrackerInInstances ~= false then
		profile.minimizeTrackerInInstances = false
		local QT = Questie("QuestieTracker")
		local changed = QT and rawget(QT, "OnMinimizeInInstancesChanged")
		if type(changed) == "function" then
			pcall(changed, false)
		end
	end
	return true
end

-- (2.1.39) the ink on Questie's lines told again when the dressing starts or ends (the parchment's own switch tells it
-- by itself: QuestInk's 'parchment' on the bus)
local function Inked()
	local QI = rawget(MelloUI, "QuestInk")
	if type(QI) == "table" and type(QI.RefreshSurface) == "function" then
		QI.RefreshSurface("questTracker")
	end
end

-- (2.1.116; the user, 2026-12-06: "the scroll bar ... on the quest tracker both with and without questie") Questie's
-- tracker's scroll bar (its ScrollFrameTemplate's, the game's MinimalScrollBar) in the Book's groove and knob while the
-- look is on and Oldschool's controls are: Widgets' BookScrollBar, which follows the look's switch by itself and leaves
-- a bar of another shape as it is; given back with the rest of the look. Nothing is written on Questie's frames
-- (2.1.117; the user, 2026-12-09, from their game: "the Questie Tracker and MelloUI Quest Tracker do not have a scroll
-- bar anymore ... people in the past asked for a fully clickable and functionable scroll bar") Questie hides that bar
-- once, at its making (TrackerQuestFrame: its own tracker grows with its list), and the template stands it outside the
-- tracker's right edge (ScrollFrame_OnLoad: TOPLEFT on the frame's TOPRIGHT). MelloUI holds the tracker to its own
-- height (Apply), so the list can be longer than the panel (seen in the test client's game: a range of 13 units, the
-- last quest cut off, no bar): while the look dresses the tracker the bar stands inside the panel's right edge, between
-- the rules' end and the frame (QL.BAR_IN), shown whenever the list is longer than the panel (its scroll range: read at
-- each dress and told by the scroll frame's OnScrollRangeChanged, a script hook, once) and hidden when it fits; given
-- back with the look (its own places, hidden, as Questie keeps it). It is the game's own bar, which the template wired:
-- the wheel, a stepper at each end, a click on its track and its knob dragged all scroll the list
-- (ScrollUtil.InitScrollFrameWithScrollBar)
QL.BAR_IN = 5   -- the bar's right edge this far in from the list's (the bar 8 wide: its middle 9 in)

local function BarFit()
	local bar = S.ownBar
	local scroll = bar and S.barScroll
	if not scroll then
		return
	end
	local ok, range = pcall(scroll.GetVerticalScrollRange, scroll)
	range = ok and Number(range) or 0
	bar:SetShown(range > 0.5)
end

local function BarOwn(scroll, bar)
	if S.ownBar ~= bar then
		local points = {}
		for i = 1, bar:GetNumPoints() do
			points[i] = { bar:GetPoint(i) }
		end
		S.ownBar, S.barScroll, S.barPoints = bar, scroll, points
	end
	bar:ClearAllPoints()
	bar:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", -QL.BAR_IN, 0)
	bar:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", -QL.BAR_IN, 0)
	if S.barHooked ~= scroll then
		S.barHooked = scroll
		scroll:HookScript("OnScrollRangeChanged", function(self)
			if S.ownBar and S.barScroll == self then
				BarFit()
			end
		end)
	end
	BarFit()
end

local function BarGiveBack()
	local bar, points = S.ownBar, S.barPoints
	S.ownBar, S.barScroll, S.barPoints = nil, nil, nil
	if not bar then
		return
	end
	bar:ClearAllPoints()
	for _, p in ipairs(points or {}) do
		bar:SetPoint(unpack(p))
	end
	bar:Hide()
end

function QL.Bar(on)
	local W = MelloUI.Widgets
	if not on then
		BarGiveBack()
		local bar = S.bar
		if bar then
			S.bar = nil
			if type(W.BookScrollBar) == "function" then
				W.BookScrollBar(bar, false)
			end
		end
		return
	end
	local scroll = rawget(_G, "TrackedQuestsScrollFrame")
	local bar = type(scroll) == "table" and scroll.ScrollBar or nil
	if not (bar and bar.GetNumPoints) then
		return
	end
	if bar ~= S.bar and type(W.BookScrollBar) == "function" then
		S.bar = bar
		W.BookScrollBar(bar)
	end
	BarOwn(scroll, bar)
end

function QL.Dress()
	-- (the user, 2026-11-10: "Do not even consider having both Questie Tracker and our own tracker active at the same
	-- time") Questie's tracker switched on or off (its Toggle: then its Update): MelloUI's steps aside or back at once
	-- (asked first: its frame is made only once its tracker runs)
	local OV = rawget(MelloUI, "Overlaps")
	local aside = (type(OV) == "table" and type(OV.By) == "function" and OV.By("questTracker") == "Questie") and true or false
	if aside ~= S.aside then
		S.aside = aside
		MelloUI:Fire("overlap", "questTracker")
	end
	local base = rawget(_G, "Questie_BaseFrame")
	-- (the user, 2026-11-10: "Guide step on Questie's") a leveling guide's steps stay on MelloUI's tracker, docked on
	-- Questie's (Modules/QuestTracker.lua's Dock): told when Questie's shows, hides or changes its size (a script hook
	-- on its frame, once; in a fight too: Questie hides its tracker in one when it is set to)
	if base and not S.watched then
		S.watched = true
		local function Tell()
			MelloUI:Fire("overlap", "questTracker")
		end
		Perf.HookScript(base, "OnShow", Tell)
		Perf.HookScript(base, "OnHide", Tell)
		Perf.HookScript(base, "OnSizeChanged", Tell)
	end
	-- (Questie's Update lays nothing in a fight: nor does this)
	if not base or InCombatLockdown() then
		return
	end
	local on = On()
	if not on then
		if S.on then
			S.on = false
			Undress()
			Unfollow(base)   -- (2.1.52: its own default place again)
			Give()   -- (2.1.53: its own sizes, text and sort again)
			QL.Bar(false)
			Inked()
			-- (its own fonts back: Questie sets them at its next Update)
			local QT = Questie("QuestieTracker")
			if QT and type(QT.Update) == "function" and not InCombatLockdown() then
				pcall(QT.Update, QT)
			end
		end
		return
	end
	if not S.on then
		S.on = true
		Inked()
	end
	QL.KeepOpenInDungeons()
	local panel = Panel(base)
	if not panel then
		return
	end
	panel:Show()
	S.up = QL.BandUp(base, panel)   -- (2.1.117: the painting's band over Questie's title row)
	HangUnder(base, panel)   -- (2.1.52: under MelloUI's minimap column where nobody placed it; then its rim, there)
	Seat(base, panel)
	Opacity(panel)
	-- (2.1.53) the Quest Tracker's sizes, text and sort written into Questie's: laid by its next Update (S.redo)
	if Apply(base) then
		S.redo = true
	end
	DressHeader(base, panel)
	QL.Bar(true)
	QL.Book(base, panel)   -- (2.1.117: Oldschool's Book frame)
	if panel.headed then
		-- (the drawing's look: the rows planned for the width, each quest's height for its medallion and rules)
		if QL.PlanRows(Number(base:GetWidth()) or 258) then
			S.redo = true
		end
	else
		QL.Unshift()
		if next(S.righted) then
			-- (its quest items stood at the rows' right: Questie's next Update lays them in its own column again)
			wipe(S.righted)
			S.redo = true
		end
	end
	Lines(DressLine)
	for i = 1, 25 do
		local btn = rawget(_G, "Questie_ItemButton" .. i)
		if not btn then
			break
		end
		if btn:IsShown() then
			Tray(btn)
		end
	end
	-- lines hooked just now: Questie measures them in the face at its next Update
	if S.redo then
		S.redo = false
		C_Timer.After(QL.REDO, function()
			local QT = Questie("QuestieTracker")
			if S.on and QT and type(QT.Update) == "function" and not InCombatLockdown() then
				pcall(QT.Update, QT)
			end
		end)
	end
end

--------------------------------------------------------------------------------
-- Questie's icons in MelloUI's pictures (the user, 2026-11-10: "if Questie is Drawing Icons on the Map and Minimap,
-- replace its icons with ours"; 2.1.4 for MelloUI's map: "Those polestar and questie icons need to be replaced by our
-- own, we have the library for it, and match the themes"). An icon of Questie's is known by its kind (QL.Look: its
-- data.Icon type, 2.1.43), else its picture's file name (Questie.icons); `cover` says what MelloUI's map shows of the
-- quest already (MapAddonPins: nothing twice)
--------------------------------------------------------------------------------

local GIVER_ATLAS, ENDER_ATLAS = "QuestNormal", "QuestTurnin"
QL.ICONS = {
	available = { atlas = GIVER_ATLAS, cover = "giver" },
	available_gray = { atlas = GIVER_ATLAS, grey = true, cover = "giver" },
	repeatable = { atlas = GIVER_ATLAS, cover = "giver" },
	eventquest = { atlas = GIVER_ATLAS, cover = "giver" },
	pvpquest = { atlas = GIVER_ATLAS, cover = "giver" },
	complete = { atlas = ENDER_ATLAS, cover = "ender" },
	incomplete = { atlas = ENDER_ATLAS, grey = true, cover = "ender" },
	repeatable_complete = { atlas = ENDER_ATLAS, cover = "ender" },
	eventquest_complete = { atlas = ENDER_ATLAS, cover = "ender" },
	pvpquest_complete = { atlas = ENDER_ATLAS, cover = "ender" },
	slay = { icon = "kill", cover = "objective" },
	slay_mono = { icon = "kill", cover = "objective" },
	loot = { icon = "pin_collect", cover = "objective" },
	loot_mono = { icon = "pin_collect", cover = "objective" },
	object = { icon = "obj_use", cover = "objective" },
	object_mono = { icon = "obj_use", cover = "objective" },
	interact = { icon = "obj_use", cover = "objective" },
	talk = { icon = "chat_general", cover = "objective" },
	chatbubblegossipicon = { icon = "chat_general", cover = "objective" },
	event = { icon = "obj_explore", cover = "objective" },
	chest = { icon = "ql_chest" },
}
QL.ICON_DIR = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\"
QL.GREY_ALPHA = 0.75   -- (a greyed mark's: MapAddonPins')

-- (2.1.43, MapAddonPins; 2.1.50 here) Questie's townsfolk (its "manual" icons: the game's tracking pictures): one's
-- picture, nil for an icon that is no townsfolk. (2.1.53) Which kind of place that picture stands for, and whether
-- an owner before Questie has that kind, is the map's town marks' to say (MelloUI_Map/MapTownMarks.lua: one owner a
-- kind across every addon) -- the flight masters, MelloUI's own, among them as before
function QL.TownPicture(icon)
	local data = rawget(icon, "data")
	if type(data) ~= "table" or data.Type ~= "manual" then
		return nil
	end
	return MelloUI.Safe.Text(data.Icon)
end

-- a picture's look by its file's name, nil for one of no look of ours
function QL.IconLook(path)
	path = MelloUI.Safe.Text(path)
	local name = type(path) == "string" and path:match("([^\\/]+)%.%w+$")
	return name and QL.ICONS[name:lower()] or nil
end

-- (2.1.43; the user, 2026-11-11, a screenshot of MelloUI's map: Questie's swords and sacks over MelloUI's quest areas,
-- "the Questie icons are just too much") an icon's look by its kind as Questie keeps it: data.Icon, the number of its
-- Questie.ICON_TYPE_* (SLAY 1, LOOT 2 ...: Questie.lua), set before its picture and whatever picture the player picked
-- for that kind in Questie's options; else by its picture's file name (data.Icon a path, then the picture's own)
local typeNames   -- [Questie's ICON_TYPE number] = its name, lower case ("slay", "available" ...)
local function TypeNames()
	if typeNames then
		return typeNames
	end
	local Q = rawget(_G, "Questie")
	if type(Q) ~= "table" then
		return nil
	end
	local names, n = {}, 0
	for k, v in pairs(Q) do
		local name = type(k) == "string" and k:match("^ICON_TYPE_(.+)$")
		if name and Number(v) then
			names[v] = name:lower()
			n = n + 1
		end
	end
	if n > 0 then
		typeNames = names
	end
	return names
end
QL.TypeNames = TypeNames

function QL.Look(icon, path)
	local data = rawget(icon, "data")
	if type(data) == "table" then
		local kind = Number(data.Icon)
		local names = kind and TypeNames()
		local look = names and names[kind] and QL.ICONS[names[kind]]
		if look then
			return look
		end
		look = QL.IconLook(data.Icon)
		if look then
			return look
		end
	end
	return QL.IconLook(path)
end

local swapped = setmetatable({}, { __mode = "k" })   -- [Questie's icon picture] = its overlay, while ours is on it

-- Questie's own picture back (its next SetTexture sets its file; the place in the file and the colour ours had: reset)
local function Unswap(tex)
	local overlay = swapped[tex]
	if overlay == nil then
		return
	end
	swapped[tex] = nil
	MelloUI.Icons.Release(tex)
	tex:SetTexCoord(0, 1, 0, 1)
	tex:SetDesaturated(false)
	tex:SetAlpha(1)
	if overlay then
		overlay:SetAlpha(1)
	end
end

-- MelloUI's map on: its world-map icons are laid there in these pictures already (MapAddonPins)
local function MapOurs()
	local m = MelloUI.modules and MelloUI.modules.Map
	return type(m) == "table" and m.isEnabled and true or false
end

-- (2.1.39; the user, 2026-11-10: "we have lost our quest areas, our icons on the minimap and map because questie
-- replaced them, didnt i say that we provide the look? this way we have lost our own function which i like very much")
-- MelloUI draws this kind of quest mark here itself now -- the Quest List's objective marks on the minimap (its
-- MiniWanted), its givers and objective marks on the game's map (mapPins, objectiveMarks; MelloUI's own map: its
-- MapAddonPins lends it only what its layers leave out) -- so Questie's of that kind stay out of sight there, its
-- mouse off (no tooltip from an icon not seen). The minimap's givers, enders and townsfolk: QL.MiniOwn (2.1.51)
local function Drawn(look, mini)
	local Q = rawget(MelloUI, "QuestList")
	local M = type(Q) == "table" and rawget(Q, "M")
	if not (look.cover and type(M) == "table" and M.isEnabled and type(M.db) == "table") then
		return false
	end
	if mini then
		local O = rawget(Q, "Objectives")
		return look.cover == "objective" and type(O) == "table" and type(O.MiniWanted) == "function"
			and O.MiniWanted() and true or false
	end
	if MapOurs() then
		return false
	end
	if look.cover == "objective" then
		return M.db.objectiveMarks and true or false
	end
	-- (2.1.51) Questie's givers are the givers: the Quest List's Quest Givers On Zone Maps shows or hides them.
	-- (2.1.52: whatever QL.Givers answers -- MelloUI draws no givers of its own any more, so a Questie whose database
	-- MelloUI cannot read keeps its givers too; they were hidden here behind marks MelloUI no longer draws)
	return not M.db.mapPins
end

local iconPaths = setmetatable({}, { __mode = "k" })   -- [Questie's icon] = the picture Questie gave it
local hidden = setmetatable({}, { __mode = "k" })      -- [Questie's icon] = true while MelloUI draws its kind there
local unlisted = setmetatable({}, { __mode = "k" })    -- [Questie's icon] = true while MelloUI's map leaves it out
local ownAlpha = setmetatable({}, { __mode = "k" })    -- [Questie's icon] = its frame's own alpha while out of sight

-- (2.1.51; the user, 2026-11-13, a minimap in Hillsbrad full of Questie's swords beside MelloUI's own marks: "why are we
-- going back and fourth on the Quest Icons on the minimap"; /qlmap questie: every one "out of sight", its picture and
-- glow at 1 or at Questie's fade, 0.71) out of sight by the icon frame's own alpha, never its pictures': on this client
-- a picture's alpha and its vertex colour's are one value, and Questie fades its minimap icons by distance with
-- SetVertexColor (its SetFade, on each change as you move), which wrote MelloUI's 0 back to its fade. The frame's alpha
-- Questie writes only in UpdateTexture and when it lets the frame go (FramePool's UnloadFrame), and MelloUI's hooks on
-- both run right after; its own value (1, or 0.5 for a party member's objective) is kept and given back
local function Unhide(icon)
	if hidden[icon] then
		hidden[icon] = nil
		icon:SetAlpha(ownAlpha[icon] or 1)
		ownAlpha[icon] = nil
		icon:EnableMouse(true)
	end
end

local function Hide(icon, tex)
	Unswap(tex)
	hidden[icon] = true
	local okA, a = pcall(icon.GetAlpha, icon)
	a = okA and Number(a)
	if a and a > 0 then   -- (Questie's own, written since: kept; our 0 never taken for it)
		ownAlpha[icon] = a
	end
	icon:SetAlpha(0)
	icon:EnableMouse(false)
end

-- (2.1.51; the user, 2026-11-13, at Camp Taurajo: "there are double quest icons on the minimap when i use Questie, fix
-- that", then at the Crossroads, two pictures: "Picture1 without questie, picture 2 with questie") the minimap as it is
-- without Questie: this client's minimap marks an NPC's quests itself (the game's ! and ?, the very pictures MelloUI
-- laid on Questie's), its tracking menu the townsfolk, MelloUI's map its flight masters (MapLayers' MiniFlights) -- so
-- every quest giver and ender of Questie's (an NPC's, an object's, an item's, a grey one) and its townsfolk (its
-- "manual" icons: mailboxes, inns, flight masters ...) out of sight there. Its objectives follow MelloUI's own marks
-- (Drawn). On the maps: unchanged
function QL.MiniOwn(icon, look)
	if look and (look.cover == "giver" or look.cover == "ender") then
		return true
	end
	local data = rawget(icon, "data")
	return type(data) == "table" and data.Type == "manual"
end

-- (2.1.51) told when Questie sets the picture of an icon MelloUI's own map dresses (MapAddonPins: its own pictures kept
-- hidden under MelloUI's; Questie's UpdateTexture shows its glow again)
local mapPictures = {}
function QL.OnMapPicture(fn)
	mapPictures[#mapPictures + 1] = fn
end

-- an icon of Questie's laid again: out of sight where MelloUI draws its kind, else MelloUI's picture on it
local function Restyle(icon)
	local tex = rawget(icon, "texture")
	if not tex then
		return
	end
	local look = Used() and QL.Look(icon, iconPaths[icon]) or nil
	local mini = rawget(icon, "miniMapIcon") and true or false
	if look and Drawn(look, mini) then
		Hide(icon, tex)
		return
	end
	-- (2.1.51) its quest marks and townsfolk on the minimap: the game's own and MelloUI's there
	if mini and Used() and QL.MiniOwn(icon, look) then
		Hide(icon, tex)
		return
	end
	Unhide(icon)
	if not look or (not mini and MapOurs()) then
		Unswap(tex)
		if not mini and MapOurs() then
			for _, fn in ipairs(mapPictures) do
				fn(icon)
			end
		end
		return
	end
	if look.atlas then
		MelloUI.Icons.Release(tex)
		tex:SetTexCoord(0, 1, 0, 1)
		tex:SetAtlas(look.atlas)
	else
		MelloUI.Icons.Set(tex, QL.ICON_DIR .. look.icon)
	end
	tex:SetDesaturated(look.grey == true)
	tex:SetAlpha(look.grey and QL.GREY_ALPHA or 1)
	-- (its loot / object overlay: Questie's own picture's part)
	local overlay = rawget(icon, "overlayTexture")
	if overlay and overlay.SetAlpha then
		overlay:SetAlpha(0)
	end
	swapped[tex] = overlay or false
end

-- Questie set an icon's picture (its UpdateTexture: after its SetTexture, its colour and fade on the picture)
local function OnIconTexture(icon, path)
	iconPaths[icon] = path
	Restyle(icon)
end

-- (2.1.50) the others that dress Questie's icons (MelloUI's map: MapAddonPins) told when Questie lets one go, so their
-- dressing goes with it and never follows the pooled frame into its next use (the minimap's)
local releases = {}
function QL.OnRelease(fn)
	releases[#releases + 1] = fn
end
function QL.Released(icon)
	for _, fn in ipairs(releases) do
		fn(icon)
	end
end

local function OnIconUnload(icon)
	iconPaths[icon] = nil
	unlisted[icon] = nil
	Unhide(icon)
	local tex = rawget(icon, "texture")
	if tex then
		Unswap(tex)
	end
	QL.Released(icon)
end

-- (2.1.50; the user, 2026-11-13, a screenshot: "im still seeing Questie Icons on the minimap", Questie's loot sacks
-- beside MelloUI's own marks) an icon laid by these rules whatever way it came: every icon Questie places on the
-- minimap is laid there and then (a post-hook on its pins library's own table, QL.PINS: never a yielding function),
-- not only when Questie sets its picture; a frame whose UpdateTexture is not the hooked one (made before the hook, or
-- given another since) gets the hook on its own copy, once; a picture never seen through the hook read off the frame
local adopted = setmetatable({}, { __mode = "k" })   -- [Questie's icon] = true: the hooks on its own functions
local hookedFn, hookedUnload   -- QuestieFrame.private's UpdateTexture and Unload with MelloUI's hooks (a new frame's)
-- a pins library's world map icons, [icon] = its registration (read only), or nil: its worldmapPins; from Questie 12.21
-- on, through EnumerateRegisteredWorldMapIcons
function QL.Registry(pins)
	local reg = rawget(pins, "worldmapPins")
	if type(reg) == "table" then
		return reg
	end
	local each = rawget(pins, "EnumerateRegisteredWorldMapIcons")
	if type(each) == "function" then
		local ok, _, state = pcall(each)
		return ok and type(state) == "table" and state or nil
	end
	return nil
end
QL.PINS = "HereBeDragonsQuestie-Pins-2.0"
QL.HBD = "HereBeDragonsQuestie-2.0"
-- (2.1.52; the user, 2026-11-14, on Questie 12.9: "now i dont see a single quest giver on the map") Questie's own copy
-- of HereBeDragons, its pins and its coordinates: a LibStub library under those names until Questie 12.9, a module of
-- Questie's loader since ("HBDPins", "HBD": "a Questie module instead of a LibStub library"). The one lookup, for this
-- file and for MelloUI's map (MapAddonPins' FindLibs); nil while Questie has made neither. The loader is asked only
-- when the library is not there: it makes a module that is asked for
function QL.PinsLib()
	local LS = rawget(_G, "LibStub")
	if type(LS) == "table" or type(LS) == "function" then
		local okP, pins = pcall(LS, QL.PINS, true)
		if okP and type(pins) == "table" then
			local okH, hbd = pcall(LS, QL.HBD, true)
			return pins, okH and type(hbd) == "table" and hbd or nil
		end
	end
	local pins = Questie("HBDPins")
	if pins and QL.Registry(pins) then
		return pins, Questie("HBD")
	end
	return nil
end
-- (the hooks on an adopted frame's own functions: one handler each for every frame, one row in /melloperf)
local FrameTexture = Perf.Shared("UpdateTexture on Questie's adopted icons", OnIconTexture)
local FrameUnload = Perf.Shared("Unload on Questie's adopted icons", OnIconUnload)

local function Adopt(icon)
	local tex = type(icon) == "table" and rawget(icon, "texture")
	if not tex then
		return
	end
	local fn, un = rawget(icon, "UpdateTexture"), rawget(icon, "Unload")
	if type(fn) == "function" and fn ~= hookedFn and not adopted[icon] then
		adopted[icon] = true
		hooksecurefunc(icon, "UpdateTexture", FrameTexture)
		if type(un) == "function" and un ~= hookedUnload then
			hooksecurefunc(icon, "Unload", FrameUnload)
		end
	end
	if iconPaths[icon] == nil then
		local ok, p = pcall(tex.GetTexture, tex)
		iconPaths[icon] = ok and MelloUI.Safe.Text(p) or false
	end
	Restyle(icon)
end
QL.Adopt = Adopt

-- (Questie's pins library placed an icon on the minimap: its own)
local function OnMinimapPin(_, ref, icon)
	if ref ~= nil and ref == rawget(_G, "Questie") then
		Adopt(icon)
	end
end

-- (2.1.50) /qlmap questie (QL.Dump; a mode of the Quest List's dump, MelloUI_QuestList/QuestList.lua): Questie's icons
-- as MelloUI lays them, in the copy window: what decides (Use with MelloUI, MelloUI's minimap marks, MelloUI's map, the
-- hooks), every icon by place, kind and what shows (out of sight, MelloUI's picture, Questie's own), and a few minimap
-- icons that still show Questie's own picture
-- (2.1.51) an icon frame at alpha 0: out of sight whatever its pictures say (MelloUI hides the frame, Hide above)
local function FrameOut(frame)
	local ok, a = pcall(frame.GetEffectiveAlpha, frame)
	return ok and a == 0
end

local function DumpState(tex, icon)
	local okT, path = pcall(tex.GetTexture, tex)
	path = okT and MelloUI.Safe.Text(path) or ""
	local okA, a = pcall(tex.GetAlpha, tex)
	if (okA and a == 0) or (icon and FrameOut(icon)) then
		return "out of sight", a
	end
	if swapped[tex] ~= nil then
		return "MelloUI's picture", a
	end
	return path:find("Questie") and "Questie's own" or "other", a
end

-- the file a region draws, as the client gives it (a path, or a file's number), "?" if it gives none or a secret
local function DumpFile(region)
	local ok, file = pcall(region.GetTextureFilePath or region.GetTexture, region)
	file = ok and (MelloUI.Safe.Text(file) or Number(file)) or nil
	return tostring(file or "?")
end

-- the first picture of a frame still in sight (shown, not out of sight): its file
local function SeenIn(...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		local okV, vis = pcall(region.IsVisible, region)
		local okA, a = pcall(region.GetAlpha, region)
		if region.GetTexture and okV and vis == true and okA and Number(a) and a > 0 then
			return DumpFile(region)
		end
	end
end
local function SeenPicture(frame)
	if FrameOut(frame) then
		return nil
	end
	return SeenIn(frame:GetRegions())
end

-- (2.1.50; the user, 2026-11-13: a cog on the minimap while the icons above were all out of sight) every other
-- icon-sized picture still in sight on the minimap, whoever drew it: a Questie icon frame with no quest's data, another
-- addon's pin, a button (its name in the frame tree, its size, the file it draws). Left out: Questie's icons counted
-- above, RareScanner's pins (their POI: MelloUI's look, Core/RareScannerLook.lua), MelloUI's own frames
-- (one child: in sight and counted, a line for the first ten)
local function DumpChild(n, child)
	local name = MelloUI.Safe.Text(child:GetName())
	local questie = rawget(child, "texture") and rawget(child, "glowTexture") and true or false
	local counted = questie and type(rawget(child, "data")) == "table"
	local w = MelloUI.Safe.Finite(child:GetWidth())
	local okV, vis = pcall(child.IsVisible, child)
	if not (okV and vis == true and not counted and rawget(child, "POI") == nil and w and w > 0 and w <= 40
		and not (name and name:find("^MelloUI"))) then
		return n
	end
	local file = SeenPicture(child)
	if not file then
		return n
	end
	n = n + 1
	if n <= 10 then
		local okD, debug = pcall(child.GetDebugName, child)
		MelloUI:Print("  also on the minimap: %s, %d px, draws %s%s", tostring(okD and debug or name),
			math.floor(w + 0.5), file, questie and " (a Questie icon without a quest)" or "")
	end
	return n
end
local function DumpChildren(...)
	local n = 0
	for i = 1, select("#", ...) do
		n = DumpChild(n, (select(i, ...)))
	end
	MelloUI:Print("  other pictures in sight on the minimap: %d", n)
end
-- (2.1.51; the user, 2026-11-13, at the Tidus Stair: "Questie is still showing its Quest Icon on the Minimap aswell as
-- we show our own", while every Questie icon above was out of sight) every picture in sight near you on the minimap,
-- whoever drew it, MelloUI's own too (Route's layer: the Quest List's marks, the goal): within NEAR screen px of the
-- minimap's middle, your place. A mark you see there that the list leaves out is the game's own (its blips are no
-- frames). A dump only: its tables made on the command
local NEAR, NEAR_MAX = 30, 20
local NearIn
local function NearRegions(frame, scale, cx, cy, found, ...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		local okV, vis = pcall(region.IsVisible, region)
		local okA, a = pcall(region.GetAlpha, region)
		local okC, x, y = pcall(region.GetCenter, region)
		local okW, w = pcall(region.GetWidth, region)
		x, y, w = okC and MelloUI.Safe.Finite(x), okC and MelloUI.Safe.Finite(y), okW and MelloUI.Safe.Finite(w)
		if region.GetTexture and okV and vis == true and okA and Number(a) and a > 0 and x and y and w and w * scale <= 60 then
			local d = math.sqrt((x * scale - cx) ^ 2 + (y * scale - cy) ^ 2)
			if d <= NEAR then
				local okAt, atlas = pcall(region.GetAtlas or function() end, region)
				atlas = okAt and MelloUI.Safe.Text(atlas) or nil
				local okD, debug = pcall(frame.GetDebugName, frame)
				found[#found + 1] = { d = d, text = string.format("%s, %s, %d px, %d px from you, alpha %.2f",
					tostring(okD and debug or "?"), atlas and ("atlas " .. atlas) or DumpFile(region), math.floor(w * scale + 0.5),
					math.floor(d + 0.5), a) }
			end
		end
	end
end
local function NearChildren(cx, cy, depth, found, ...)
	for i = 1, select("#", ...) do
		local child = select(i, ...)
		local okV, vis = pcall(child.IsVisible, child)
		if okV and vis == true then
			NearIn(child, cx, cy, depth + 1, found)
		end
	end
end
function NearIn(frame, cx, cy, depth, found)
	if FrameOut(frame) then   -- (a frame at alpha 0, its children too: nothing of it in sight)
		return
	end
	local okS, scale = pcall(frame.GetEffectiveScale, frame)
	scale = okS and MelloUI.Safe.Finite(scale) or 1
	NearRegions(frame, scale, cx, cy, found, frame:GetRegions())
	if depth < 5 then
		NearChildren(cx, cy, depth, found, frame:GetChildren())
	end
end
local function DumpNear(mm)
	local okC, x, y = pcall(mm.GetCenter, mm)
	local okS, scale = pcall(mm.GetEffectiveScale, mm)
	x, y, scale = okC and MelloUI.Safe.Finite(x), okC and MelloUI.Safe.Finite(y), okS and MelloUI.Safe.Finite(scale)
	if not (x and y and scale) then
		MelloUI:Print("  near you on the minimap: its place unreadable")
		return
	end
	local found = {}
	NearIn(mm, x * scale, y * scale, 1, found)
	table.sort(found, function(p, q) return p.d < q.d end)
	MelloUI:Print("== Pictures near you on the minimap (within %d px; a mark not listed is the game's own): %d", NEAR, #found)
	for i = 1, math.min(#found, NEAR_MAX) do
		MelloUI:Print("  %s", found[i].text)
	end
end

local function DumpMinimap()
	local mm = rawget(_G, "Minimap")
	if mm then
		DumpChildren(mm:GetChildren())
		DumpNear(mm)
	end
end

function QL.Dump()
	MelloUI:ClearLog()
	local Q = rawget(MelloUI, "QuestList")
	local O = type(Q) == "table" and rawget(Q, "Objectives")
	local okW, wanted = pcall(function()
		return O and O.MiniWanted()
	end)
	MelloUI:Print("== Questie's icons: Use with MelloUI %s, MelloUI's minimap marks %s, MelloUI's map %s; hooks: picture %s, "
		.. "minimap pins %s", tostring(Used()), tostring(okW and wanted), tostring(MapOurs()), tostring(hookedFn ~= nil),
		tostring(S.pinsHooked == true))
	local counts, order, samples = {}, {}, 0
	local names = TypeNames() or {}
	for i = 1, 100000 do
		local icon = rawget(_G, "QuestieFrame" .. i)
		if not icon then
			break
		end
		local data, tex = rawget(icon, "data"), rawget(icon, "texture")
		if type(data) == "table" and tex then
			local kind = Number(data.Icon)
			kind = kind and names[kind] or tostring(data.Type)
			local state, a = DumpState(tex, icon)
			local mini = rawget(icon, "miniMapIcon") and true or false
			local key = (mini and "minimap " or "map ") .. kind .. ": " .. state
			if not counts[key] then
				counts[key] = 0
				order[#order + 1] = key
			end
			counts[key] = counts[key] + 1
			-- (2.1.50; the user, 2026-11-13: "the cogwheel icon is still questies" -- its glow ring too) every part
			-- of a shown minimap icon still in sight: what MelloUI made of it
			local glow = rawget(icon, "glowTexture")
			local okG, ga = pcall(glow and glow.GetAlpha, glow)
			local glowSeen = okG and ga ~= 0 and glow:IsShown() and not FrameOut(icon)
			-- (and every cog: Questie's object and interact icons, whatever MelloUI made of them)
			local cog = kind == "object" or kind == "object_mono" or kind == "interact"
			-- (2.1.51: and one in no state of MelloUI's -- "other": its picture neither Questie's file nor MelloUI's)
			if mini and (state == "Questie's own" or state == "other" or glowSeen or cog) and samples < 6
				and icon:IsShown() then
				samples = samples + 1
				local parent = icon:GetParent()
				local look = QL.Look(icon, iconPaths[icon])
				MelloUI:Print("  QuestieFrame%d: %s, Icon %s, quest %s, alpha %s, glow %s; seen %s, out of sight %s, own "
					.. "hook %s, its UpdateTexture the hooked one %s, on %s; look %s, cover %s, drawn here %s; in sight: %s",
					i, tostring(data.Type), tostring(data.Icon), tostring(data.Id), tostring(a),
					tostring(glowSeen and ga or "off"), tostring(iconPaths[icon] ~= nil), tostring(hidden[icon] == true),
					tostring(adopted[icon] == true), tostring(rawget(icon, "UpdateTexture") == hookedFn),
					tostring(parent and parent:GetName()), tostring(look and (look.icon or look.atlas)),
					tostring(look and look.cover), tostring(look and Drawn(look, true)), SeenPicture(icon) or "nothing")
			end
		end
	end
	table.sort(order)
	for _, key in ipairs(order) do
		MelloUI:Print("  %s  x%d", key, counts[key])
	end
	DumpMinimap()
	MelloUI:ShowLog("qlmap questie")
end

-- (2.1.50) another dresser gave an icon's pictures back (MapAddonPins): laid again by these rules, if Questie shows it
function QL.Relay(icon)
	if iconPaths[icon] ~= nil then
		Restyle(icon)
	end
end

-- a switch of MelloUI's moved (the Quest List's marks, its module, Route's, the map's): every icon Questie shows
-- laid again (its frame pool's frames, by their names; (2.1.50) every one with a quest's data or a picture, Adopt)
function QL.RestyleIcons()
	for i = 1, 100000 do
		local icon = rawget(_G, "QuestieFrame" .. i)
		if not icon then
			break
		end
		if iconPaths[icon] or rawget(icon, "data") then
			Adopt(icon)
		end
	end
end
local ICON_SWITCHES = { QuestList = true, Route = true, Map = true }   -- (the modules)
local ICON_KEYS = { mapPins = true, objectiveMarks = true, objectiveMinimap = true }   -- (the Quest List's settings)

--------------------------------------------------------------------------------
-- Questie's "open it" in MelloUI's map (the user, 2026-11-10: "Clicking on the Quest in the Quest Tracker opens it in
-- the Blizzard Default Map and Quest Log, it should open our Custom map if its enabled"). While MelloUI's map is on
-- (the game's map and quest log keys are its own then: MelloUI_Map/Map.lua), Questie's quest log opener
-- (TrackerUtils:ShowQuestLog: a quest line's click, its menu's) opens the quest's page in MelloUI's map's quest log,
-- as MelloUI's own tracker's click does (QuestActs.Open; 2.1.117: the quest's letter in the Oldschool book's Quest Log
-- first, while the book stands in -- LogOurs, the line's own click kept by TrackerQuestLogButton.Attach), and its map
-- opener (QuestieCompat.OpenWorldMap: Show on Map,
-- its icons' clicks, its focus button) opens MelloUI's map on that zone (MelloUI.Map:Show). Lua wrappers put in
-- Questie's own module tables once at login: Questie calls both through those tables, and neither ever yields (not
-- hooksecurefunc: no C function in its call). Its own function runs while MelloUI's map is off, in the Gamepad UI
-- (MelloUI's map is not opened from code there), and when MelloUI's map cannot show it.
--------------------------------------------------------------------------------

-- (the user, 2026-11-10, of the tracked recipes: "Yes, dock them too") Questie's tracker lists the tracked recipes
-- itself (12.6 on: its TrackerRecipes and RecipeSection, always, in MelloUI's look here): then MelloUI's tracker docks
-- none of its own on it (Modules/QuestTracker.lua's Dock) -- never twice; an older Questie: MelloUI's docked
function QL.TracksRecipes()
	local R = Questie("TrackerRecipes")
	if not (R and type(R.IsSupported) == "function") then
		return false
	end
	local ok, yes = pcall(R.IsSupported)
	return ok and yes == true
end

-- (2.1.53; the user, 2026-11-15: "when users use them, and there is no active quest currently, the Leveling Addon
-- Guide Tracker also Disappears") Questie's tracker out of sight because it has nothing to list -- its own rule: no
-- quest tracked and its Always Show Tracker off (TrackerUtils.HasQuest) -- not folded away by it in a fight or in a
-- dungeon with quests in it. Then the steps docked on it (Modules/QuestTracker.lua's Dock) stand on their own, in
-- MelloUI's tracker's own place, until Questie's shows again. Read, never written
function QL.Empty()
	local base = rawget(_G, "Questie_BaseFrame")
	if base and base:IsShown() then
		return false
	end
	local TU = Questie("TrackerUtils")
	local has = TU and rawget(TU, "HasQuest")
	if type(has) ~= "function" then
		return false
	end
	local ok, any = pcall(has)
	return ok and not any
end

local function OursOpen()
	return MapOurs() and not MelloUI.Safe.GamepadUI()
end

-- (2.1.117) MelloUI opens a quest's log: the Oldschool book stands in for the quest log (MelloUI_Book: Book.OpenQuest)
-- or MelloUI's map is on; never in the Gamepad UI
local function LogOurs()
	if MelloUI.Safe.GamepadUI() then
		return false
	end
	local book = rawget(MelloUI, "Book")
	if type(book) == "table" and book.standing and type(book.Active) == "function" then
		local ok, on = pcall(book.Active)
		if ok and on then
			return true
		end
	end
	return MapOurs()
end

-- (2.1.117; the user, 2026-12-09: a click on a quest in the tracker "opens my MelloUI and the Normal map, and spoken
-- "Place Story" at the same time ... clicking on the quest should open that quest in our own Book Quest Log") Questie
-- 12.18 on Forever opens a quest line's log through a secure button of its own laid over the hovered line
-- (TrackerQuestLogButton: its PreClick opens the quest's map through QuestieCompat.OpenWorldMap -- MelloUI's map here,
-- the wrapper below -- and has the button click the quest's title in the game's map's quest log, or the header of its
-- block in the game's hidden tracker: the game's map opened beside MelloUI's, MelloUI's map's place story with it),
-- never through TrackerUtils:ShowQuestLog. While MelloUI opens quests (LogOurs) that button is not laid over a line
-- (Attach answered by Questie's own Detach): the click falls on the line itself, Questie's own OnClick, which runs
-- every shortcut as Questie binds it (link, share, untrack, TomTom, the menu) and its "open quest log" through
-- ShowQuestLog, wrapped here: the quest's letter in the book's Quest Log (QuestActs.Open: the book, else MelloUI's
-- map's quest page, else the game's).
local function WrapOpeners()
	local TU = Questie("TrackerUtils")
	local own = TU and rawget(TU, "ShowQuestLog")
	if type(own) == "function" then
		TU.ShowQuestLog = function(self, quest, ...)
			local id = type(quest) == "table" and Number(rawget(quest, "Id")) or nil
			local Act = rawget(MelloUI, "QuestActs")
			if id and LogOurs() and type(Act) == "table" and type(Act.Open) == "function" then
				Act.Open(id, "log")
				return
			end
			return own(self, quest, ...)
		end
	end
	local QB = Questie("TrackerQuestLogButton")
	local attach, detach = QB and rawget(QB, "Attach"), QB and rawget(QB, "Detach")
	if type(attach) == "function" and type(detach) == "function" then
		QB.Attach = function(line, ...)
			if LogOurs() then
				return detach()
			end
			return attach(line, ...)
		end
	end
	local QC = Questie("QuestieCompat")
	local openMap = QC and rawget(QC, "OpenWorldMap")
	if type(openMap) == "function" then
		QC.OpenWorldMap = function(uiMapId, ...)
			local API = rawget(MelloUI, "Map")
			if OursOpen() and type(API) == "table" and type(API.Show) == "function" then
				local ok, shown = pcall(API.Show, API, uiMapId)
				if ok and shown then
					return true   -- (Questie flashes its quest's icons after: on MelloUI's map its borrowed ones)
				end
			end
			return openMap(uiMapId, ...)
		end
	end
end

--------------------------------------------------------------------------------
-- Questie's map icon tooltip without the icons MelloUI keeps out of sight (2.1.39; the user, 2026-11-10: "why is it
-- showing me all the active quests on the tooltip when i mouseover the Quest Icon on the Map", then "Questie's,
-- trimmed"). Questie's tooltip lists the quests of every icon of its own near the one hovered (a dungeon's quests all
-- on its entrance), counting the ones MelloUI hid there because it draws that kind itself (Restyle's hidden; MelloUI's
-- map's covered ones, Unlist). Questie skips an icon it hid itself (its FakeHide's `hidden`): while its tooltip is
-- made, MelloUI's hidden ones carry that mark too, and get back what they had right after. A Lua wrapper put in its
-- module table once at login, as the openers above: MapIconTooltip.ShowOnTooltip (Questie 12.0.4 on; its icons'
-- OnEnter and its paths' hover call it through that table); it never yields.
--------------------------------------------------------------------------------

-- (MelloUI_Map/MapAddonPins.lua) an icon of Questie's MelloUI's map leaves out (on: its kind drawn there already)
function QL.Unlist(icon, on)
	unlisted[icon] = on and true or nil
end

-- (2.1.52; the user, 2026-11-14, of Questie's givers on MelloUI's map: "it only shows the tooltips of the quests from my
-- Current Zone") Questie gathers a world-map icon's tooltip from the icons pinned on the game's own world map (its
-- pins library's worldmapProvider:GetMap():EnumeratePinsByTemplate), which stays on your zone while MelloUI's map is
-- open: a giver of another zone found nothing there and showed no tooltip. While the hovered icon is one MelloUI's map
-- holds (MapAddonPins tells them: QL.MapIcons), the library's provider -- a field of Questie's own library table, never
-- Blizzard's -- is for that call a stand-in whose map lists the icons MelloUI's map holds; put back right after.
-- Questie 12.21 on asks its library's EnumerateWorldMapIcons instead: that one is the stand-in there
local mapIcons   -- fn() -> [Questie's icon] = true: the ones MelloUI's map holds now
function QL.MapIcons(fn)
	mapIcons = fn
end

local function WrapTooltip()
	local T = Questie("MapIconTooltip")
	local show = T and rawget(T, "ShowOnTooltip")
	if type(show) ~= "function" then
		return
	end
	local icons, before = {}, {}   -- (the icons marked for one tooltip, and what each had: emptied after it)
	local function Hold(icon, n)
		local was = rawget(icon, "hidden")
		if was ~= true then
			n = n + 1
			icons[n], before[n] = icon, was
			icon.hidden = true
		end
		return n
	end
	-- (2.1.52) the stand-in: one pin record per icon, kept; the set filled for one tooltip, emptied after it
	local pinOf = setmetatable({}, { __mode = "k" })
	local set = {}
	local standMap = { EnumeratePinsByTemplate = function()
		return next, set
	end }
	local standProvider = { GetMap = function()
		return standMap
	end }
	-- (2.1.65; a player on Discord, 2026-11-21: "Holding shift doesnt expand the quest when you are already hovering the
	-- quest ... it only works when you move your cursor of the icon and back on") Questie draws its tooltip again as
	-- Shift goes down or up only over the game's own world map or minimap (its EventHandler's ModifierStateChanged:
	-- MouseIsOver(WorldMapFrame), MouseIsOver(Minimap)), never over MelloUI's map. Over an icon MelloUI's map holds,
	-- MelloUI's key watch (MelloUI:WatchKeys, Core.lua) does what Questie's handler does there: the tooltip shown again
	-- from the lines it gathered (its _Rebuild, which reads Shift). Questie's keys on the tooltip are only read
	local function Redraw(icon, key)
		if key ~= "LSHIFT" and key ~= "RSHIFT" then
			return
		end
		local tip = GameTooltip
		local rebuild = rawget(tip, "_Rebuild")
		if type(rebuild) ~= "function" or rawget(tip, "_owner") ~= icon or not tip:IsShown()
			or tip:GetOwner() ~= icon then
			return
		end
		tip:Hide()
		tip:ClearLines()
		tip:SetOwner(icon, "ANCHOR_CURSOR")
		if pcall(rebuild, tip) then
			tip:SetFrameStrata("TOOLTIP")
			tip:Show()
		end
	end
	-- the icons MelloUI's map holds now, when the hovered one is one of them; else nil
	local function Held(self)
		if not (mapIcons and MapOurs() and type(self) == "table" and not rawget(self, "miniMapIcon")) then
			return nil
		end
		local held = mapIcons()
		return (type(held) == "table" and held[self]) and held or nil
	end
	local function Lend(held)
		if not held then
			return nil
		end
		local lib = QL.PinsLib()
		if not lib then
			return nil
		end
		local each = rawget(lib, "EnumerateWorldMapIcons")
		if type(each) == "function" then
			lib.EnumerateWorldMapIcons = function()
				return pairs(held)
			end
			return lib, "EnumerateWorldMapIcons", each
		end
		if not rawget(lib, "worldmapProvider") then
			return nil
		end
		for icon in pairs(held) do
			local pin = pinOf[icon]
			if not pin then
				pin = { icon = icon }
				pinOf[icon] = pin
			end
			set[pin] = true
		end
		local real = lib.worldmapProvider
		lib.worldmapProvider = standProvider
		return lib, "worldmapProvider", real
	end
	T.ShowOnTooltip = function(...)
		local n = 0
		for icon in pairs(hidden) do
			n = Hold(icon, n)
		end
		if MapOurs() then
			for icon in pairs(unlisted) do
				n = Hold(icon, n)
			end
		end
		local hovered, tip, owner = ...
		local held = Held(hovered)
		local lib, field, real = Lend(held)
		local ok, err = pcall(show, ...)
		if lib then
			lib[field] = real
			for pin in pairs(set) do
				set[pin] = nil
			end
		end
		for i = n, 1, -1 do
			local icon = icons[i]
			icon.hidden = before[i]
			icons[i], before[i] = nil, nil
		end
		-- (2.1.65) an icon MelloUI's map holds, hovered: Shift down or up drawn at once (Redraw)
		if ok and held and tip == GameTooltip and owner == nil then
			MelloUI:WatchKeys(hovered, Redraw)
		end
		if not ok then
			error(err, 0)
		end
	end
end

--------------------------------------------------------------------------------
-- At login: the hooks, when Questie is loaded
--------------------------------------------------------------------------------

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
Perf.SetScript(login, "OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	if S.hooked then
		return
	end
	-- its icons' own functions (its frame pool's; each icon takes them when it is made, after this); (2.1.50) first,
	-- before the tracker's openers and tooltip
	local QF = Questie("QuestieFrame")
	local private = QF and rawget(QF, "private")
	if type(private) == "table" and type(private.UpdateTexture) == "function" and type(private.Unload) == "function" then
		hooksecurefunc(private, "UpdateTexture", OnIconTexture)
		hooksecurefunc(private, "Unload", OnIconUnload)
		hookedFn, hookedUnload = private.UpdateTexture, private.Unload
		-- (2.1.50) each icon placed on the minimap by its pins library (Adopt)
		local pins = QL.PinsLib()
		if pins and type(pins.AddMinimapIconMap) == "function" then
			hooksecurefunc(pins, "AddMinimapIconMap", OnMinimapPin)
			S.pinsHooked = true
		end
		MelloUI:On("module", function(name)
			if ICON_SWITCHES[name] then
				QL.RestyleIcons()
			end
		end, OnIconTexture)
		MelloUI:On("setting", function(name, key)
			if name == "QuestList" and ICON_KEYS[key] then
				QL.RestyleIcons()
			end
		end, OnIconTexture)
		-- (2.1.50: another addon took the minimap's objective marks over or gave them back, Overlaps)
		MelloUI:On("overlap", function(job)
			if job == "minimapObjectives" then
				QL.RestyleIcons()
			end
		end, OnIconTexture)
	end
	WrapOpeners()
	WrapTooltip()
	local QT = Questie("QuestieTracker")
	if not (QT and type(QT.Update) == "function") then
		return
	end
	S.hooked = true
	hooksecurefunc(QT, "Update", function()
		QL.Dress()
	end)
	-- (2.1.52) the minimap column's foot moved (the map sized, a row of Services more): Questie's tracker under it
	-- again, where it follows the column (HangUnder)
	MelloUI:On("column", function()
		if S.on and S.followed then
			QL.Dress()
		elseif S.on then
			Settle()   -- (2.1.53: placed by the player, still as wide as the minimap where it matches it)
		end
	end, QL)
	-- (its quest lines' marks: the followed quest changed -- the game's event MelloUI's own tracker lays its marks by)
	local follow = CreateFrame("Frame")
	follow:RegisterEvent("SUPER_TRACKING_CHANGED")
	Perf.SetScript(follow, "OnEvent", function()
		QL.RefreshMarks()
	end)
	local function Again()
		if rawget(_G, "Questie_BaseFrame") then
			QL.Dress()
		end
	end
	MelloUI:On("module", function(name)
		if name == "QuestTracker" then
			Again()
		end
	end, QL)
	MelloUI:On("setting", function(name, key, value)
		if name ~= "QuestTracker" then
			return
		end
		if key == "opacity" and S.panel then
			Opacity(S.panel)
		elseif QL.SET_BY[key] then
			Settle()   -- (2.1.53: written into Questie's)
		elseif key == "pos" and value == nil then
			Reset()   -- (2.1.53: Reset Position)
		end
	end, QL)
end)
