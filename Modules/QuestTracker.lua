--------------------------------------------------------------------------------
-- MelloUI - Quest Tracker
--
-- A tracker of MelloUI's own in the game's tracker's place, that SCROLLS
-- (player feedback, 2026-09-23: "Quest Tracker under minimap is static and
-- you cant scroll down or up"; user: "start building the scrollable
-- tracker"). The game's tracker on this client lays out only the quests that
-- fit its Edit Mode height and has no scrolling; changing what it lays out
-- would be running its tracker code from here (taint), so it is switched off
-- and this one stands in:
--
--   * the game's tracker is hidden with the game's own secure visibility
--     driver (and alpha 0 against a flash), only out of combat; it comes
--     back while Edit Mode is open, so it can still be moved and sized there,
--     and this tracker takes its place and height from it
--   * the watched quests with their objectives, coloured by difficulty,
--     rebuilt at most once a frame after the quest events
--   * the list scrolls with the mouse wheel inside a clipping frame (no
--     ScrollFrame): the content is re-anchored by the offset, the offset is
--     kept across rebuilds, and a thumb shows where the view is
--   * the game's tracker's clicks (0.24.0, Act): a quest's mark follows it
--     (super-track) and lets it go; a click on the quest opens it on the
--     map, Shift-click links it into the chat line being typed (else stops
--     watching it), right-click the game's menu for a quest; a quest item is
--     used with a click out of combat, through ONE secure button laid over
--     the item under the mouse -- nothing secure lives in the list, so it
--     scrolls and rebuilds in combat too
--   * the chat's look (0.24.0; the stone, its rail and the title plate
--     before), its one look whatever the reskin (onelook stage E: the game's
--     look and the Painted Skin went): the palette's panel or the parchment
--     sheet (its own Parchment switch), small-caps headings on hairlines,
--     the marks in the kit's round rim
--   * as wide on the screen as the minimap (Match The Minimap's Width) and
--     glued under it where nobody placed it: the map's size is the Minimap
--     Kit's Width and Height, the tracker follows it (FollowWidth, Glue)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("QuestTracker")
local C_Timer = Perf.C_Timer
-- (a line in the language in use: the widget set's Tr, which loads the language's table first. A world without the
-- widget set -- the suite's small ones -- the text as it is)
local function Tr(text)
	local W = MelloUI.Widgets
	return W and W.Tr and W.Tr(text) or text
end

local M = MelloUI:RegisterModule("QuestTracker", {
	title = "Quest Tracker",
	slash = "tracker",   -- (0.21.3: /mello tracker progress)
	desc = "MelloUI's quest tracker in the game's tracker's place. It scrolls, so every quest fits.",
	icon = "Interface\\Icons\\INV_Misc_Book_08",
	flavour = "Every watched quest within reach: the tracker scrolls when the list runs long.",
	group = "Quests and travel", navOrder = 4,
	-- (one look, stage E, the user 2026-10-15: its Painted Skin -- the
	-- questTrackerKit row on UI Modifications' Windows tab and on its Look
	-- page -- removed; the tracker always wears MelloUI's look)
	area = { key = "questTracker" },
	enabledByDefault = false,
	-- where the layout fit hung the game's tracker (Unplaced, below): this
	-- machine's fact, never in a profile, never set by a setup
	-- (2.1.39) questieInstancesOpen: Questie's Minimize In Instances switched off once (Core/QuestieLook.lua)
	-- (2.1.53) questieOwn: Questie's own sizes, text and sort while the Quest Tracker's are written into them
	keep = { "fitAnchor", "fitAnchorWas", "questieInstancesOpen", "questieOwn" },
	defaults = {
		-- the user's settings, 2026-09-23 ("Height 500 by default, width 300,
		-- scale 100%, font size 13 and scroll step 25"); 0 in Height / Width
		-- still means the game's tracker's size
		maxHeight = 500,
		width = 300,
		-- the width follows the minimap's (layout E, user, 2026-09-25: "yes,
		-- flip it": the map's size is Edit Mode's, the tracker follows it)
		matchMinimap = true,
		scale = 1,
		textSize = 13,
		headerSize = 16,
		-- (1.2.4, el-07) its background as the skin lays it (Art.Opacity)
		opacity = 1,
		scrollStep = 25,
		itemButtons = true,
		collapsed = false,
		-- nearest first (0.14.0; user, 2026-09-26: "Nearest-first is on by
		-- default, with the followed quest staying on top; there is a toggle
		-- on the tracker plate"): Nearest, below
		nearestFirst = true,
		nearestTurnIn = false,   -- (2.1.50) Near.TurnIn, below
		showDistance = true,
		showXP = true,   -- (2.1.39: the user asked for it)
		questKind = true,   -- (2.1.108: a quest's kind after its name; the user, shown it: "On by default")
		turnInLine = true,
		guideNext = 0,   -- (Guide: Next Steps: off, as before)
		progressMotion = true,
	},
	options = {
		{ type = "header", name = "Tracker" },
		{ type = "slider", key = "maxHeight", name = "Height", min = 0, max = 900, step = 20,
		  format = function(v) v = math.floor(v + 0.5) return v == 0 and "Edit Mode's" or tostring(v) end,
		  desc = "How tall the tracker grows before it scrolls. You can also drag its corner." },
		{ type = "toggle", key = "matchMinimap", name = "Match The Minimap's Width",
		  desc = "The tracker is as wide as the minimap and sits right under it, following it. Off: use Width below." },
		{ type = "slider", key = "width", name = "Width", min = 0, max = 600, step = 10,
		  format = function(v) v = math.floor(v + 0.5) return v == 0 and "Edit Mode's" or tostring(v) end,
		  desc = "How wide the tracker is when it doesn't match the minimap. You can also drag its corner." },
		{ type = "slider", key = "textSize", name = "Text Size", min = 10, max = 20, step = 1,
		  format = function(v) return tostring(math.floor(v + 0.5)) end,
		  desc = "The size of quest titles and section headers. Objectives are one size smaller." },
		{ type = "slider", key = "headerSize", name = "Header Text Size", min = 10, max = 24, step = 1,
		  format = function(v) return tostring(math.floor(v + 0.5)) end,
		  desc = "The size of the tracker's title." },
		-- (1.2.4, el-07; the user, 2026-10-29: "the objective tracker by either clicking on it in edit mode or edit
		-- layout does not have the opacity slider aswell") the game's tracker's Edit Mode Opacity, for this one: how
		-- much of its background shows (Art.Opacity); also in its Edit Layout box
		{ type = "slider", key = "opacity", name = "Background Opacity", min = 0, max = 1, step = 0.05, percent = true,
		  desc = "How solid the tracker's background is. At 0% its lines stand on the world, as the game's tracker's do." },
		{ type = "slider", key = "scrollStep", name = "Scroll Step", min = 10, max = 120, step = 5,
		  format = function(v) return tostring(math.floor(v + 0.5)) end,
		  desc = "How far one turn of the mouse wheel scrolls." },
		{ type = "toggle", key = "itemButtons", name = "Quest Items",
		  desc = "A quest's usable item beside it. Click to use it, in a fight too: then the list holds still, so the items stay under your mouse." },
		{ type = "toggle", key = "progressMotion", name = "Progress Motion", play = "progress",
		  desc = "Counts roll to their new number, finished objectives get a tick, and a finished quest lights up." },
		{ type = "header", name = "Nearest First" },
		{ type = "toggle", key = "nearestFirst", name = "Nearest Quest First",
		  desc = "The nearest quest on top, after the one you follow. Needs Route." },
		{ type = "toggle", key = "nearestTurnIn", name = "Nearest Turn In",
		  desc = "Follows the nearest quest that is ready to hand in, and the next nearest once it is turned in. Needs Route." },
		{ type = "toggle", key = "showDistance", name = "Distances",
		  desc = "How far each quest is, beside its name. Needs Route." },
		-- (2.1.39; the user, 2026-11-10: "Yes, show XP")
		{ type = "toggle", key = "showXP", name = "Quest XP",
		  desc = "The XP each quest gives at your level, beside its name (the game's own figure; none at the top level)." },
		-- (2.1.108; a player in feature-requests, 2026-11-30: "Could you add a 'Dungeon' label after quest names on the
		-- quest tracker, matching the native in-game quest list?" -- in the map's quest log since 2.1.107; the user,
		-- 2026-12-01, of the tracker's: "quest log kind label", then of its start: "On by default") QuestInk's Tag, in
		-- the game's own words and brackets
		{ type = "toggle", key = "questKind", name = "Quest Kind",
		  desc = "A quest's kind after its name, as the game's quest log writes it: (Dungeon), (Elite), (Raid) or (PvP)." },
		{ type = "toggle", key = "turnInLine", name = "Turn-in Line",
		  desc = "A finished quest says who takes it and where." },
		-- (2.1.53; the user, 2026-11-15: "the Questie Custom Quest Tracker does not Respond to Any setting in the Quest
		-- Tracker category") the rows Questie's tracker has nothing for ask it (Core/ConfigLayout.lua's `when`): this
		-- tracker lists the quests -- false while Questie's does in MelloUI's look (Core/QuestieLook.lua: the others are
		-- written into Questie's). Read only, never a row of its own (L.unplaced), never saved
		{ type = "toggle", key = "ownLines", name = "MelloUI Lists The Quests",
		  get = function()
			local QK = rawget(MelloUI, "QuestieLook")
			return not (type(QK) == "table" and type(QK.InUse) == "function" and QK.InUse())
		  end,
		  set = function() end,
		  desc = "Whether MelloUI's tracker lists the quests itself, not Questie's tracker in MelloUI's look." },
		-- (a player's wish: with RestedXP's own window veiled only the current step showed)
		{ type = "slider", key = "guideNext", name = "Guide: Next Steps", min = 0, max = 5, step = 1,
		  format = function(v) v = math.floor(v + 0.5) return v == 0 and "Off" or tostring(v) end,
		  desc = "How many of a leveling guide's next steps show under its current one, dimmed (RestedXP Guides). Off: only the current step." },
		{ type = "button", name = "Reset Position", text = "Reset",
		  hint = "back under the minimap (or on the game's tracker's place)",
		  desc = "Puts the tracker back in its starting place.",
		  onClick = function(_, db)
			db.pos = nil
			MelloUI:NotifySettingChanged("QuestTracker", "pos", nil)
		  end },
	},
})

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua); Plain(v)
-- is v, or nil when v is secret
local Secret = MelloUI.Safe.IsSecret
local Plain = MelloUI.Safe.Value

--------------------------------------------------------------------------------
-- Layout constants
--------------------------------------------------------------------------------

local HEADER_H = 28          -- the title plate
local INSET = 10             -- the frame's padding round the list
local THUMB_W = 8            -- the scroll thumb's width, and the room kept for it
-- the lines (user, 2026-09-23: "format the text ... as the default one"; the
-- chat's look since 0.24.0): a column for the quest's mark, the titles past
-- it, each objective's dash in a column of its own with the text past it
local BLOCK_GAP = 10         -- between two quests (the Book's frame: Art.BOOK.gap, set by Art.Book)
local LINE_GAP = 3           -- between an objective and the next
local TITLE_GAP = 4          -- between a title and its first line
local TEXT_X = 28            -- the titles' left edge, past the mark's column (the Book's frame: Art.BOOK.text)
local ITEM_SIZE = 26         -- a quest item's button
local MARK_SIZE = 20         -- a quest's mark in the kit's round rim
-- (0.24.0, the chat's look: the user's pick B / C of BuildData/output/tracker_look_sketch, 2026-10-15) a line hangs
-- from the title's own column: an objective's dash under the title's mark, its words past it, a turn-in line from
-- the mark's edge (from TEXT_X)
local COLUMNS = { bullet = 0, text = 12 }
local FALLBACK_W, FALLBACK_H = 260, 520

--------------------------------------------------------------------------------
-- The game's tracker: off while ours is on, back in Edit Mode
--------------------------------------------------------------------------------

local gameHidden = false
local savedAlpha = nil
local inEditMode = false
local pendingGame = nil      -- true / false: hide / show once the fight is over

local combatWatcher = CreateFrame("Frame")

local function SetGameTracker(hide)
	local f = ObjectiveTrackerFrame
	if not f or gameHidden == hide then
		return
	end
	if InCombatLockdown() then
		pendingGame = hide
		combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	pendingGame = nil
	if hide then
		savedAlpha = Plain(f:GetAlpha()) or 1
		f:SetAlpha(0)
		RegisterStateDriver(f, "visibility", "hide")
	else
		RegisterStateDriver(f, "visibility", "show")
		UnregisterStateDriver(f, "visibility")
		f:SetAlpha(savedAlpha or 1)
	end
	gameHidden = hide
end

--------------------------------------------------------------------------------
-- The frame
--------------------------------------------------------------------------------

local frame, header, clip, content, bar
local scrollOffset = 0
local contentHeight = 0
local blocks = {}            -- [questID] = block, kept across rebuilds
local freeBlocks = {}
local dirty = false
local sizing = false          -- the grip is being dragged: no rebuild resizes the frame meanwhile
local lastProgress = {}       -- [questID or "r<recipe>"] = { [line] = count }: what each line last showed
local lastComplete = {}       -- [questID] = true once it was ready to turn in
local Scroll                  -- below

-- the height allowed: the set Height (else the game's tracker's), but never
-- past the bottom of the screen (user, 2026-09-24: at a larger UI Scale the
-- 500 of the Height ran off the screen) -- the room from the tracker's top
-- down to the screen's edge, in its own units
local SCREEN_MARGIN = 8
-- the least set Height and Width (the options audit, 0.19.4: a Height under
-- the grip's floor left only the title plate, a Width under 60 no room for
-- the lines); 0 still means the game's tracker's
local LEAST_H, LEAST_W = HEADER_H + 60, 60

local function SetOrGameHeight()
	local h = tonumber(M.db and M.db.maxHeight) or 0
	if h > 0 then
		return math.max(LEAST_H, h)
	end
	local f = ObjectiveTrackerFrame
	local ok, gh = pcall(function() return f and f:GetHeight() end)
	gh = ok and Plain(gh) or nil
	if gh and gh > HEADER_H * 2 then
		return gh
	end
	return FALLBACK_H
end

local function MaxHeight()
	local h = SetOrGameHeight()
	local ok, top = pcall(function() return frame and frame:GetTop() end)
	top = ok and Plain(top) or nil
	if top and top > HEADER_H * 2 then
		h = math.min(h, top - SCREEN_MARGIN)
	end
	return h
end

-- the width the last Place laid while it followed the minimap (Match The
-- Minimap's Width, below Place's column drop), in its own units; nil while
-- it does not
local followW = nil

-- the set Width, at least LEAST_W; 0: none (the game's tracker's)
local function SetWidth()
	local w = tonumber(M.db and M.db.width) or 0
	return w > 0 and math.max(LEAST_W, w) or 0
end

-- the tracker's OWN width: the minimap's it follows, a set width, else what
-- its two anchors on the game's tracker give it (in its own units -- the
-- game's tracker may be scaled by the window mover, and its width is then
-- not ours: the lines ran past the list and were cut, user screenshot
-- 2026-09-23)
-- (2.1.39; the user, 2026-11-10: "the Questie Tracker now does not show the stepps of the leveling addons anymore?",
-- then "Guide step on Questie's", and of the tracked recipes "Yes, dock them too") while Questie's own tracker is on
-- (this one steps aside: Core/Overlaps.lua), a leveling guide's steps stay MelloUI's (Questie's tracker has none), and
-- the tracked recipes while Questie's cannot list them (12.6 on it does: QuestieLook.TracksRecipes; never twice): this
-- tracker lists them alone, docked on Questie's tracker as one panel --
-- its title row out, Questie's width and scale, under it, growing down (on top where the screen ends), moved and
-- hidden with it (Core/QuestieLook.lua tells when it moves or changes). Dock.base: Questie's tracker while docked; Dock.width: its
-- width, this tracker's own then (Dock.Lay, after LayFrame). (2.1.53; the user, 2026-11-15: "there is no active quest
-- currently, the Leveling Addon Guide Tracker also Disappears") Questie's hidden because it has nothing to list
-- (QuestieLook.Empty): they stand on their own, title row and all, in this tracker's own place, docked again as
-- Questie's shows
local Dock = { base = nil, width = nil, GAP = 0, open = nil }   -- (open: Questie's width while it was last unfolded)

-- Questie's tracker folded to its heading (its header's click; its own option in a dungeon): read, never written
function Dock.Folded()
	local Q = rawget(_G, "Questie")
	local qdb = type(Q) == "table" and rawget(Q, "db")
	local char = type(qdb) == "table" and qdb.char
	return type(char) == "table" and char.isTrackerExpanded == false
end

local function FrameWidth()
	if Dock.base and Dock.width then
		return Dock.width
	end
	local set = followW or SetWidth()
	if set > 0 then
		return set
	end
	local ok, w = pcall(function() return frame and frame:GetWidth() end)
	w = ok and Plain(w) or nil
	if w and w > 100 then
		return w
	end
	local f = ObjectiveTrackerFrame
	local okG, gw = pcall(function() return f and f:GetWidth() end)
	gw = okG and Plain(gw) or nil
	if gw and gw > 100 then
		return gw
	end
	return FALLBACK_W
end

local function ContentWidth()
	return FrameWidth() - INSET * 2 - THUMB_W - 4
end

-- What the last Place laid the frame by (audit, 2026-09-24: Place runs on
-- every setting of the tracker -- a header's collapse, a section switched --
-- and each time it laid every background in the UI again): asked for the
-- same scale and the same place again, it leaves the frame as it is. A drag
-- of the grip or of the mover leaves the frame's points to the game: the
-- last one is forgotten then (last.valid = false), and the next Place lays
-- the frame again. Kept only once a Place is through, and checked against
-- the frame itself -- its first point and its scale as it reads them back --
-- so a Place that stopped part way, or a frame put elsewhere or scaled by
-- anything else, is laid again by the next setting, as before (review,
-- 2026-09-24). A frame whose point cannot be read plainly is always laid.
-- scale, set, x, y, side, to, us, sw, sh, gw, drop: the inputs it was laid by; p,
-- rel, rp, ax, ay, got: its first point and its scale, read back once laid
local last = { valid = false }

-- the frame's first point as the last Place read it back (a drag hangs it
-- from the screen, by another corner)
local function SamePoint()
	local ok, p, rel, rp, ax, ay = pcall(frame.GetPoint, frame, 1)
	if not ok or Secret(p) or Secret(rel) or Secret(rp) or Secret(ax) or Secret(ay) then
		return false
	end
	return p == last.p and rel == last.rel and rp == last.rp and ax == last.ax and ay == last.ay
end

-- Under the minimap's column (audit, 2026-09-24, rank 18; user, 2026-09-25:
-- "the Quest Tracker is the one sitting under the Minimap"). Only where
-- nobody placed it: no place of its own, and the game's tracker on Edit
-- Mode's default place and not moved by the window mover (or, without the
-- game's tracker, the stand-in spot). There it is kept clear of the bottom
-- of the column under the minimap (MinimapPanel's: the map, the Services
-- bar, the Route line) when the column stands over it: hung COLUMN_GAP below
-- it, never above the game's place. Placed by the user in any way (the
-- user's own layout places the game's tracker in Edit Mode), it follows that
-- exactly as before. The game's tracker is only read, never anchored (an
-- Edit Mode system). The title plate reaches about 4.6 of its units above
-- the frame (38 on the 28 header, its caps' paint from 1 px down), inside
-- the gap, so its paint stays clear of the column's too.
local COLUMN_GAP = 8
-- (2.1.117; the brain, 2026-12-09) Oldschool's Book frame is ChatGPT's painting, standing over the tracker's top by its
-- rails and its brass caps: the gap is kept under that paint (Kit.BookMinimap.TrackerRise, its own measures), so the
-- tracker hangs that much lower. -> units of the tracker `width` units wide; 0 without the painting. Set below, with
-- the looks (Art.PaintRise)
local PaintRise = function()
	return 0
end

-- The layout fit's own place (user, 2026-09-26: the tracker must never sit
-- on the Services row): the installer's fit hangs the game's tracker right
-- under the minimap column (Edit Mode 12:-1), and Edit Mode counts that as
-- moved, so the keep-clear stopped after an install. Recorded when the
-- fitted layout goes in (the bus's 'installer', below: M.db.fitAnchor, the
-- anchor as Edit Mode saved it) and counted as nobody's place while the
-- game's tracker still hangs exactly there: a later minimap Size, Services'
-- Button Layout or Merge, or UI Scale keeps it under the column. Moved in
-- Edit Mode or by the window mover, it is the player's place again.
local ANCHOR_EPS = 0.5   -- units: Edit Mode keeps the offsets as the fit wrote them (a tenth)

local function FitPlace(f)
	local rec = M.db and M.db.fitAnchor
	if type(rec) ~= "table" or type(rec.x) ~= "number" or type(rec.y) ~= "number" then
		return false
	end
	local okN, n = pcall(f.GetNumPoints, f)
	if not okN or Secret(n) or n ~= 1 then
		return false
	end
	local ok, p, rel, rp, x, y = pcall(f.GetPoint, f, 1)
	if not ok or Secret(p) or Secret(rel) or Secret(rp) or Secret(x) or Secret(y) then
		return false
	end
	return p == rec.point and rp == rec.relativePoint and rel == _G[rec.relativeTo or "UIParent"]
		and type(x) == "number" and type(y) == "number"
		and math.abs(x - rec.x) <= ANCHOR_EPS and math.abs(y - rec.y) <= ANCHOR_EPS
end

local function Unplaced(f)
	if not f then
		return true
	end
	-- the game's tracker placed by MelloUI (UI Modifications on): its place
	-- as the store answers it, a pending one of Edit Layout's too
	local um = MelloUI:GetModule("UIModifications")
	if um and um.isEnabled and MelloUI:GetPosition("ObjectiveTrackerFrame") then
		return false
	end
	local ok, default = pcall(f.IsInDefaultPosition, f)
	if ok and not Secret(default) and default == true then
		return true
	end
	return FitPlace(f)
end

-- how far below its home (the game's tracker's top right, or the stand-in
-- spot) it hangs for the column, in its own units at `scale`: 0 or less
local function ColumnDrop(f, scale, set)
	if not Unplaced(f) then
		return 0
	end
	local mp = MelloUI:GetModule("MinimapPanel")
	if not (mp and mp.ColumnRect) then
		return 0
	end
	local cl, cb, cr, ct = mp:ColumnRect()
	local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
	us = okU and Plain(us) or nil
	if not (cl and type(us) == "number" and us > 0) then
		return 0
	end
	local s = us * scale   -- its effective scale once laid (UIParent's child)
	-- its home's right edge and top, and its width, on the screen
	local right, top, width
	if f then
		local ok, l, b, w, h = pcall(f.GetRect, f)
		if not ok then
			return 0
		end
		l, b, w, h = Plain(l), Plain(b), Plain(w), Plain(h)
		local okF, fs = pcall(f.GetEffectiveScale, f)
		fs = okF and Plain(fs) or nil
		if not (type(l) == "number" and type(b) == "number" and type(w) == "number" and type(h) == "number"
			and type(fs) == "number") then
			return 0
		end
		right, top = (l + w) * fs, (b + h) * fs
		width = set > 0 and set * s or w * fs
	else
		local ok, uw, uh = pcall(UIParent.GetSize, UIParent)
		uw, uh = ok and Plain(uw) or nil, ok and Plain(uh) or nil
		if not (type(uw) == "number" and type(uh) == "number") then
			return 0
		end
		right, top = uw * us - 80 * s, uh * us - 260 * s
		width = (set > 0 and set or FALLBACK_W) * s
	end
	-- the column stands over it: across its width, from above its top
	if cr <= right - width or cl >= right or ct <= top then
		return 0
	end
	local drop = cb - (COLUMN_GAP + PaintRise(width / s)) * s - top
	if drop >= 0 then
		return 0
	end
	return drop / s
end

-- Match The Minimap's Width (the column's layout E, user, 2026-09-25: "yes,
-- flip it"). The map's size is the Minimap Kit's Width and Height (0.15.0;
-- Edit Mode's Size before); the tracker is
-- as wide on the screen as the minimap column: MinimapPanel's
-- M:ColumnWidth() `line` -- the round map's diameter, the square map's
-- side, or the square border's (the merged) frame where it stands wider, so
-- the two frames line up edge to edge -- over its own effective scale (the
-- UI's x its Scale), within FOLLOW_LEAST .. FOLLOW_MAX. Only while the option
-- is on and the Minimap Kit is on; else its Width setting, as before. Laid
-- on the bus's 'column' (Edit Mode's Size, Edit Mode closed, the UI Scale,
-- the minimap's shape or border) through Place. A width that cannot be read
-- leaves the tracker as it is (the last one it followed).
local FOLLOW_MIN, FOLLOW_MAX = 180, 700   -- (the grip's bounds, SetResizeBounds in Build)
-- the least it follows, its own units: the round map at the Minimap Kit's
-- least Width (98) at the tracker's largest Scale (1.6), so the tracker
-- glued under the map is as wide as it at every Width (the grip's least
-- stays FOLLOW_MIN)
local FOLLOW_LEAST = 60
local followPx = nil   -- the column's width last read (screen px)

-- the width to lay at `scale` (its own units), or nil: its Width setting
local function FollowWidth(scale)
	local mp = M.db and M.db.matchMinimap ~= false and MelloUI:GetModule("MinimapPanel")
	if not (mp and mp.isEnabled and mp.ColumnWidth) then
		followPx = nil
		return nil
	end
	local ok, _, line = pcall(mp.ColumnWidth, mp)
	line = ok and Plain(line) or nil
	if type(line) == "number" and line > 0 then
		followPx = line
	end
	local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
	us = okU and Plain(us) or nil
	if not (followPx and type(us) == "number" and us > 0 and scale > 0) then
		return followW
	end
	return math.min(FOLLOW_MAX, math.max(FOLLOW_LEAST, followPx / (us * scale)))
end

-- Glued under the minimap column (0.15.0; user, 2026-09-28: the tracker
-- "stays glued to the minimap's bottom border, as wide as the map, and moves
-- and resizes with it"): where nobody placed it, while it follows the map's
-- width, its top right corner hangs COLUMN_GAP under the column's bottom, on
-- the frame the column lines up to (MinimapPanel's ColumnAnchor) -- an
-- anchor, so it moves with the map as the map is dragged. -> that frame, its
-- point and the y offset in the tracker's own units at `scale`; nil where
-- the column cannot be read plainly (Place then keeps it clear of the
-- column as before: ColumnDrop)
local function Glue(scale, width)
	local mp = MelloUI:GetModule("MinimapPanel")
	if not (mp and mp.isEnabled and mp.ColumnAnchor) then
		return nil
	end
	local ok, region, point, dy = pcall(mp.ColumnAnchor, mp)
	dy = ok and Plain(dy) or nil
	local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
	us = okU and Plain(us) or nil
	if not (region and type(point) == "string" and type(dy) == "number" and type(us) == "number" and us > 0
		and scale > 0) then
		return nil
	end
	-- (a thousandth of a unit: a column that did not move lays the same)
	return region, point, math.floor((dy / (us * scale) - COLUMN_GAP - PaintRise(width)) * 1000 + 0.5) / 1000
end

-- Only a drag takes it off the glue (D11): a size change alone in Edit
-- Layout -- the wheel or the box's Size, which turn it about its top-right
-- corner -- keeps it glued, its new Scale under the column (review,
-- 2026-09-29: the Save wrote a place of its own). Kept when it was laid
-- glued before the change (last.glue: before the session held it, or the
-- Reset's preview) and its top-right corner still sits on the glued place
-- as the column is now, at the scale it was laid at or at its new one,
-- within GLUE_EPS units (the wheel lays it on the pixel grid)
local GLUE_EPS = 2

local function OnGlue(scale)
	local okW, width = pcall(frame.GetWidth, frame)
	local region, point, gy = Glue(scale, okW and Plain(width) or nil)
	if not region then
		return false
	end
	local l, b, r, t = MelloUI.Safe.ScreenRect(region)
	local _, _, fr, ft = MelloUI.Safe.ScreenRect(frame)
	local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
	us = okU and Plain(us) or nil
	if not (l and fr and type(us) == "number" and us > 0) then
		return false
	end
	-- the column's point, then the glued corner under it (gy of the
	-- tracker's own units at `scale`), screen px
	local x = point:find("RIGHT") and r or point:find("LEFT") and l or (l + r) / 2
	local y = point:find("TOP") and t or point:find("BOTTOM") and b or (b + t) / 2
	y = y + gy * us * scale
	return math.abs(fr - x) <= GLUE_EPS * us and math.abs(ft - y) <= GLUE_EPS * us
end

local function KeepsGlue()
	if last.glue == nil or not frame then
		return false
	end
	local ok, scale = pcall(frame.GetScale, frame)
	scale = ok and Plain(scale) or nil
	return (type(last.scale) == "number" and OnGlue(last.scale))
		or (type(scale) == "number" and scale > 0 and OnGlue(scale)) or false
end

-- its entry in Core's mover registry (Build): Edit Layout moves it
local moverEntry = nil

-- (el-12) where a screen point sits: across, up (0 .. 1); its own place
-- hangs from one of them (relPoint, none: the top-right)
local SIDE = { TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
	RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 } }

-- the frame sits where the game's tracker is, as wide as it, from its top;
-- home: where it sits with no place of its own, at its standard size (its
-- own place and Scale passed by, nothing written: the mover's default,
-- Edit Layout's reset before it is saved)
local function LayFrame(home)
	if Dock.base then
		Dock.Lay()
		return
	end
	local scale = home and 1 or tonumber(M.db and M.db.scale) or 1
	local set = SetWidth()
	-- the minimap's width while it follows it, laid as a set width
	followW = FollowWidth(scale)
	if followW then
		set = followW
	end
	local f = ObjectiveTrackerFrame
	-- moved in Edit Layout: its own place, hung by its top-right corner so
	-- it still grows downward
	local pos = nil
	if not home then
		pos = M.db and M.db.pos
	end
	local px, py = pos and pos.x, pos and pos.y
	-- (el-12) the screen's point it hangs from: the side of the screen its
	-- corner stood in when it was saved (none: the top-right)
	local side = pos and type(pos.relPoint) == "string" and SIDE[pos.relPoint] and pos.relPoint or "TOPRIGHT"
	-- a place of its own is kept on the screen by the screen's size and
	-- scale, and takes the game's tracker's width when none is set
	local us, sw, sh, gw
	if px and py then
		local okU, u = pcall(UIParent.GetEffectiveScale, UIParent)
		local okP, w, h = pcall(UIParent.GetSize, UIParent)
		us, sw, sh = okU and Plain(u) or nil, okP and Plain(w) or nil, okP and Plain(h) or nil
		if set <= 0 and f then
			local okG, g = pcall(f.GetWidth, f)
			gw = okG and Plain(g) or nil
		end
	end
	-- where nobody placed it: glued under the minimap column while it
	-- follows the map's width (Glue), else clear of the column
	local glue, glueP, glueY = nil, nil, nil
	if followW and not (px and py) and Unplaced(f) then
		glue, glueP, glueY = Glue(scale, set)
	end
	local drop = 0
	if not (px and py) and not glue then
		drop = ColumnDrop(f, scale, set)
	end
	if last.valid and last.scale == scale and last.set == set and last.x == px and last.y == py and last.side == side
		and last.to == f
		and last.us == us and last.sw == sw and last.sh == sh and last.gw == gw and last.drop == drop
		and last.glue == glue and last.glueP == glueP and last.glueY == glueY
		and frame:GetScale() == last.got and SamePoint() then
		return
	end
	-- forgotten until this Place is through
	last.valid = false
	-- the scale first, while it still hangs where it was: the backgrounds in
	-- it are laid again at the UI's one resolution only when its scale on the
	-- screen really changed
	local Kit = MelloUI.Kit
	if Kit and Kit.SetFrameScale then
		Kit:SetFrameScale(frame, scale)
	else
		frame:SetScale(scale)
	end
	frame:ClearAllPoints()
	if px and py then
		-- kept on the screen (user, 2026-09-24: "UI Scaling Break the UI"):
		-- the offsets are in its own units, which grow with the UI scale
		-- while the screen shrinks in them, so a tracker dropped near the
		-- left or the bottom at a small UI scale hung off the screen at a
		-- larger one. Pulled in so its width and its title plate stay on it;
		-- the saved place itself is kept for the old scale. (The screen's
		-- size and scale and the game's tracker's width as read above.)
		-- Not MelloUI:FitOnScreen (audit, 2026-09-24, rank 6, checked
		-- 2026-09-25): that keeps the whole laid frame on the screen, this
		-- keeps the title plate on it from the saved offsets, before the
		-- frame is laid -- the list below grows and shrinks, and MaxHeight
		-- keeps it above the screen's bottom -- and a frame wider than the
		-- screen keeps its right edge on it. Moving onto it would move a
		-- tracker saved low on the screen.
		local x, y = px, py
		local okS, fs = pcall(frame.GetEffectiveScale, frame)
		fs = okS and Plain(fs)
		if fs and us and sw and sh and fs > 0 and us > 0 then
			local k = us / fs
			local w = set > 0 and set or FrameWidth()
			-- (its right edge and its top from the screen's left and bottom:
			-- the point it hangs from plus its offsets)
			local ox, oy = SIDE[side][1] * sw * k, SIDE[side][2] * sh * k
			x = math.min(sw * k, math.max(ox + x, w)) - ox
			y = math.min(sh * k, math.max(oy + y, HEADER_H)) - oy
		end
		frame:SetPoint("TOPRIGHT", UIParent, side, x, y)
		if set > 0 then
			frame:SetWidth(set)
		else
			frame:SetWidth((gw and gw > 100) and gw or FALLBACK_W)
		end
	elseif glue then
		-- under the column, its right edge on the column's frame's, as wide
		-- as the map (the width it follows)
		frame:SetPoint("TOPRIGHT", glue, glueP, 0, glueY)
		frame:SetWidth(set)
	elseif f then
		-- the right edge stays on the game's tracker's (it sits by the
		-- screen's right side); a set width grows to the left; hung lower by
		-- the column's drop where nobody placed it, else exactly on it
		if drop < 0 then
			frame:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, drop)
		else
			frame:SetPoint("TOPRIGHT", f, "TOPRIGHT")
		end
		if set > 0 then
			frame:SetWidth(set)
		elseif drop < 0 then
			frame:SetPoint("TOPLEFT", f, "TOPLEFT", 0, drop)
		else
			frame:SetPoint("TOPLEFT", f, "TOPLEFT")
		end
	else
		frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -80, -260 + drop)
		frame:SetWidth(set > 0 and set or FALLBACK_W)
	end
	-- laid: kept, with its first point and its scale as the frame reads them
	-- back (not kept when they cannot be read plainly)
	local ok, p, rel, rp, ax, ay = pcall(frame.GetPoint, frame, 1)
	if ok and not (Secret(p) or Secret(rel) or Secret(rp) or Secret(ax) or Secret(ay)) then
		last.scale, last.set, last.x, last.y, last.side, last.to = scale, set, px, py, side, f
		last.us, last.sw, last.sh, last.gw, last.drop = us, sw, sh, gw, drop
		last.glue, last.glueP, last.glueY = glue, glueP, glueY
		last.p, last.rel, last.rp, last.ax, last.ay = p, rel, rp, ax, ay
		last.got, last.valid = frame:GetScale(), true
	end
end

-- Laid as its settings say; not while Edit Layout holds a change of it (its
-- session keeps it where the player put it): laid again when the session
-- lets go of it ('mover' "released": Listen)
-- docked (Dock, above): on Questie's tracker at its scale (as LayFrame's: through the kit) and its width; under it, on
-- top of it when the screen has no room below; laid again at every rebuild and every change of Questie's
function Dock.Lay()
	local base = Dock.base
	last.valid = false
	local okB, be = pcall(base.GetEffectiveScale, base)
	local okU, ue = pcall(UIParent.GetEffectiveScale, UIParent)
	be, ue = okB and Plain(be) or nil, okU and Plain(ue) or nil
	local scale = (be and ue and ue > 0) and be / ue or 1
	local Kit = MelloUI.Kit
	if Kit and Kit.SetFrameScale then
		Kit:SetFrameScale(frame, scale)
	else
		frame:SetScale(scale)
	end
	local okW, w = pcall(base.GetWidth, base)
	w = okW and Plain(w) or nil
	-- (the user, 2026-11-10, a screenshot: "this is how the folded quest tracker looks" -- a guide's steps crammed under
	-- Questie's heading) folded, Questie's tracker is as wide as its heading: the dock keeps the width Questie's had
	-- open (else this tracker's own), standing out to the right under it
	if w and not Dock.Folded() then
		Dock.open = w
	else
		local own = followW or SetWidth()
		w = math.max(w or 0, Dock.open or (own > 0 and own or FALLBACK_W))
	end
	Dock.width = math.max(LEAST_W, w or LEAST_W)
	frame:SetWidth(Dock.width)
	frame:ClearAllPoints()
	-- (the user, 2026-11-10: "the leveling addon section on top is expanding upwards, which leads to it overlapping
	-- with the map, can we make it expand downward instead?") under Questie's tracker, growing down; on top of it
	-- only when the screen has no room left below
	local okB2, bottom = pcall(base.GetBottom, base)
	local okH, h = pcall(frame.GetHeight, frame)
	bottom, h = okB2 and Plain(bottom) or nil, okH and Plain(h) or nil
	-- (folded, wider than Questie's heading; the user's next screenshot, "now it looks like this when colapsed": lined
	-- up on the wrong edge, out past the minimap's column) its edge the one Questie's tracker is anchored by (its own
	-- corner, trackerSetpoint: the edge that stays when it folds) -- left, right, or its middle
	local okP, point = pcall(base.GetPoint, base, 1)
	point = okP and Plain(point) or nil
	local side = "LEFT"
	if type(point) == "string" then
		side = (point:find("RIGHT") and "RIGHT") or (point:find("LEFT") and "LEFT") or ""
	end
	if bottom and h and bottom * scale < h * scale then
		frame:SetPoint("BOTTOM" .. side, base, "TOP" .. side, 0, Dock.GAP)
	else
		frame:SetPoint("TOP" .. side, base, "BOTTOM" .. side, 0, -Dock.GAP)
	end
end

local function Place()
	local LS = MelloUI.LayoutSession
	if moverEntry and LS and LS.Holds(moverEntry) then
		return
	end
	LayFrame(false)
end

--------------------------------------------------------------------------------
-- Looks: the painted kit's, or a plain panel
--------------------------------------------------------------------------------

local looks = {}

-- Nearest first (0.14.0): its state and functions, filled below (the section
-- "Nearest first"); one table, not more locals
local Near = {}

-- Its own colours are the palette's, by key (the colour palette rule; 0.14.0
-- palettes): through the addon's one paint registry, Kit:Paint, which looks
-- the key up when it paints and paints it again on the bus's 'palette' (a
-- palette switch is a new table). The arguments are Kit:Paint's and
-- W.Paint's (region, key, how, alpha), the same guard as the Quest List's and
-- the chat's PaintKey. The lines' colours are read when a rebuild draws them
-- (StoneColour): a palette switch rebuilds (Listen).
local function PaintKey(region, key, how, alpha)
	MelloUI.Look.Paint(region, key, how, alpha)
end

-- The tracker's own pictures (the chat's look: the user's picks; onelook
-- stage B: the followed quest's ring and the quest item's tray took the
-- places of the kit's gem and slot). (One table: the file's locals.)
local Art = {}

-- A toggle on the title row (0.19.1, the user 2026-10-04: "only use the same
-- style as we have in the Configurator" -- it was the kit's plus / minus /
-- arrow piece): the Configurator's control (MelloUI.Widgets.FlatOver: a
-- "plus" or "minus", or an "arrow" up; 0.19.9 the kit's NewUI2 glyph, alone
-- at a toggle's size), made the first time. `lit`: under the pointer. True
-- while it shows (false where the widget set is missing: nothing drawn).
-- (0.25.0) the toggles follow the tracker's look area, MelloUI's always: the set's icons whatever the reskin
Art.FLAT_OPTS = { area = "questTracker" }
Art.ARROW_OPTS = { dir = "up", area = "questTracker" }

function Art.Flat(button, kind, lit)
	local W = MelloUI.Widgets
	if not (type(W) == "table" and W.FlatOver) then
		return false
	end
	local p = button.flat
	if not p then
		p = W.FlatOver(button, kind, kind == "arrow" and Art.ARROW_OPTS or Art.FLAT_OPTS)
		button.flat = p
	end
	W.FlatShown(p, true)
	W.FlatKind(p, kind)
	W.FlatState(p, lit)
	return true
end

-- (2.1.117; the user, 2026-12-07: "And i want those concepts to be like that in the game") In the Book's frame a
-- toggle is the drawing's round button: the Book's dark stone in its brass ring (Kit.BookHud.Round's small coin,
-- `size` units across, Art.COIN without one) under a glyph of the widget sheet in the palette's gold -- "up" / "down"
-- the fold's chevron, or "way", "check" -- its ring lit under the pointer;
-- `dim`: a switch that is off. The flat control stands down while it shows. False where the Book's frame is not
-- laid: the caller draws the flat one (Art.Flat shows it again).
Art.COIN = 18
-- the drawing's measures, units: a quest's medallion; the titles' left edge past it and its rule; the room between
-- two quests, the rule in its middle; the rule's thickness and the side rule's, its place from the block's left; a
-- section's plate; how far in from the title row's right its first button stands (clear of the frame's brass cap);
-- the room between two of its buttons; the least share of the panel a plate takes
Art.BOOK = { medal = 26, text = 40, gap = 16, rule = 2, bar = 2.5, barX = 31, section = 20, edge = 17, between = 4,
	wide = 0.5, plain = { text = TEXT_X, gap = BLOCK_GAP } }

-- The drawing's rows (a quest's medallion and rules, a section's plate, the room they take) are laid while the Book's
-- frame is (`laid`; without it as the kit look says now), its pieces are there and the Design Standard answers
function Art.Drawn(laid)
	local Kit = MelloUI.Kit
	local BH = Kit and Kit.BookHud
	local Design = MelloUI.Design
	if laid == nil then
		laid = looks.kit and looks.kit.booked
	end
	return (laid and type(BH) == "table" and BH.Round and BH.LayThree and BH.NewThree and type(Design) == "table"
		and Design.Ready and Design:Ready()) and true or false
end

function Art.Coin(button, glyph, lit, dim, size)
	local k = looks.kit
	local BH = MelloUI.Kit and MelloUI.Kit.BookHud
	local W = MelloUI.Widgets
	local c = button.coin
	if not (k and k.booked and type(BH) == "table" and BH.Round and type(W) == "table" and W.Glyph and W.Paint) then
		if c then
			c.ring:SetShown(false)
			c.glyph:Hide()
		end
		return false
	end
	if not c then
		c = { ring = BH.Round(button, "round_small", "BACKGROUND", 1),
			glyph = button:CreateTexture(nil, "ARTWORK", nil, 1) }
		c.glyph.melloArea = "questTracker"
		c.glyph:SetPoint("CENTER", button, "CENTER", 0, 0)
		button.coin = c
	end
	if button.flat and W.FlatShown then
		W.FlatShown(button.flat, false)
	end
	size = size or Art.COIN
	c.ring:Lay(button, size)
	c.ring:State(lit, false)
	c.ring:SetShown(true)
	local g = c.glyph
	local across = math.floor(size * 0.56 + 0.5)
	if c.kind ~= glyph or c.across ~= across then
		-- (the fold's chevron is one glyph, pointing up: turned round for "down")
		local fold = glyph == "up" or glyph == "down"
		local name = fold and "chevron" or glyph
		g:SetRotation((glyph == "down") and math.pi or 0)
		g:SetSize(across, across)
		-- (ChatGPT's painted glyph, as made -- the user, 2026-12-08: "dont ever use icons that are not generated by
		--  ChatGPT"; MelloUI's own drawn one only where its sheet has none of that name)
		if not (BH.Icon and BH.Icon(g, name, across)) then
			W.Glyph(g, name)
			-- (on the coin's dark stone: the standard's selected ink for it -- the area's palette is the parchment's,
			--  its gold an ink, dark on the stone: seen in the test client)
			local Design = MelloUI.Design
			local r, gg, b
			if type(Design) == "table" and Design.Ink then
				r, gg, b = Design:Ink("DS", "SelectedText")
			end
			if r then
				MelloUI.Look.Unpaint(g)
				g:SetVertexColor(r, gg, b, 1)
			else
				W.Paint(g, "selectedTrim", "vertex")
			end
		end
	end
	c.kind, c.across = glyph, across
	g:SetAlpha((dim and not lit) and 0.45 or 1)
	g:Show()
	return true
end

-- (the followed quest's thin ring round its mark -- onelook stage B, pick C
-- -- went with 0.25.0's icon set: the followed quest's mark is Route's
-- destination flag itself, Act.MarkIcon)

-- The quest item's tray (onelook stage B, the user's pick C, 2026-10-15; it
-- took the kit's square slot's place, buttons/slot_normal): W.TrayBox's
-- plain look -- the palette's inner panel in a 1 px trim edge -- laid 2 past
-- the 26 button (30: where the slot stood), one frame level under it so the
-- picture lies on it, the UI shade's soft square drawn by the tray itself
-- (under its fill: the tray is above the panel and the paper, so the shade
-- shows over both). Made at the item's first show, once per block (a pooled
-- block keeps it); never tray:SetKit (its kit box is the painted look).
-- False where the widget set is missing. Its fill's alpha: Art.TRAY_ALPHA,
-- handed to the box and kept by Art.ItemLit's repaints.
Art.TRAY_ALPHA = 0.95

function Art.ItemTray(item)
	local tray = item.tray
	if tray ~= nil then
		return tray
	end
	item.tray = false
	local W = MelloUI.Widgets
	if not (type(W) == "table" and W.TrayBox) then
		return false
	end
	local block = item:GetParent()
	tray = W.TrayBox(block, { alpha = Art.TRAY_ALPHA })
	tray:EnableMouse(false)
	tray:SetFrameLevel(block:GetFrameLevel() + 1)
	item:SetFrameLevel(block:GetFrameLevel() + 2)
	if item.cooldown then
		item.cooldown:SetFrameLevel(item:GetFrameLevel() + 1)   -- (its swipe stays over the picture)
	end
	tray:SetPoint("TOPLEFT", item, "TOPLEFT", -2, 2)
	tray:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", 2, -2)
	-- the square light (an action button's), the button's highlight: the
	-- engine's under the pointer in a fight, locked by Art.ItemLit out of one
	if W.HoverLight then
		W.HoverLight(item, "square")
	end
	local Kit = MelloUI.Kit
	if Kit and Kit.ShadeElement then
		Kit:ShadeElement(frame, "tracker"):Add(tray, { shape = "shade/square", host = tray })
	end
	item.tray = tray
	return tray
end

-- the item under the pointer: its tray's edge in the selected gold on the
-- hover fill, the square light held. Told by the secure button laid over the
-- item out of a fight (it takes the mouse there), by the item itself in one;
-- nothing set when nothing changes
function Art.ItemLit(item, lit)
	lit = lit and true or false
	local tray = item and item.tray
	if not tray or (item.trayLit or false) == lit then
		return
	end
	item.trayLit = lit
	local W = MelloUI.Widgets
	W.Paint(tray.fill, lit and "hover" or "innerPanel", "vertex", Art.TRAY_ALPHA)
	for i = 1, #tray.edges do
		W.Paint(tray.edges[i], lit and "selectedTrim" or "trim", "fill", 1)
	end
	if lit then
		item:LockHighlight()
	else
		item:UnlockHighlight()
	end
end

-- The tracker's one look (0.24.0, the chat's look; the only one since the
-- one look, whatever the reskin -- stage E took the game's tracker look and
-- the Painted Skin away): made once; false where the widget set is missing.
-- Its panel's fill: Art.PANEL_ALPHA (times Background Opacity: Art.Opacity)
Art.PANEL_ALPHA = 0.94

local function BuildKitLook()
	if looks.kit ~= nil then
		return looks.kit
	end
	looks.kit = false
	local Kit, W = MelloUI.Kit, MelloUI.Widgets
	if not (Kit and type(W) == "table" and W.Panel and W.Solid) then
		return false
	end
	-- (0.24.0, the chat's look: the user's pick B / C of BuildData/output/tracker_look_sketch, 2026-10-15: "B and c
	-- look nice, get on it") the whisper window's frame: the palette's dark panel (W.Panel), the kit's parchment sheet
	-- over it while the tracker's parchment is on (its area: Kit:SetParchment shows and hides it), no stone rails and
	-- no title plate; the title in small caps at the left on a hairline, as the whisper window's
	local holder = CreateFrame("Frame", nil, frame)
	holder:SetAllPoints(frame)
	holder:SetFrameLevel(frame:GetFrameLevel())
	holder:EnableMouse(false)
	W.Panel(holder, { on = true, alpha = Art.PANEL_ALPHA, rim = true })   -- (1.2.0: the gold rim, MelloUI.Rims)
	local sheet = Kit.ParchmentSheet and Kit:ParchmentSheet(holder, frame, { rect = frame, margin = 3, area = "questTracker" })
	local hair = W.HairSolid(holder, "ARTWORK")
	hair:SetHeight(1)
	hair:SetPoint("TOPLEFT", header, "BOTTOMLEFT", INSET - 2, 0)
	hair:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -(INSET - 2), 0)
	-- the UI shade (0.14.0; the ui-shade-plan memory: a soft dark shade that follows the element's outline; the
	-- Tracker area in Dynamic UI): the panel's rectangle (a plain frame's square shade), drawn by the tracker's shade
	-- frame one level under it, outside only, so nothing darkens the panel or the paper. Shown and hidden with this
	-- look, made at the shade's pace (Kit:ShadeElement, Modules/KitShade.lua).
	if Kit.ShadeElement then
		Kit:ShadeElement(frame, "tracker"):Add(holder, { shape = "shade/square" })
	end
	looks.kit = { holder = holder, sheet = sheet, hair = hair }
	-- (lk-12, stage 4) the Default skin's look laid now and at every Default / Modern switch (Art.GameLook); no gold
	-- rim there (the game's tracker has no box)
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.OwnEdge then
		Rims:OwnEdge(holder)
	end
	local Skin = rawget(MelloUI, "Skin")
	if type(Skin) == "table" and Skin.Follow then
		Skin.Follow(looks.kit, Art.GameLook)
	end
	return looks.kit
end

-- (lk-12, stage 4; the user's pick 4B of default_windows_sketch, 2026-10-29: "the game's headers, MelloUI's lines" with
-- "a soft dark backing so the text stays easy to read over bright ground") Under the Default skin the tracker wears the
-- game's tracker headers (Blizzard_ObjectiveTracker: the container's header bar behind the title row,
-- ObjectiveTrackerContainerHeaderTemplate's; the module header's bar behind each section's heading,
-- ObjectiveTrackerModuleHeaderTemplate's -- each at its own size, centred on its row, as the game lays them; the names
-- from MelloUI.Skin.ART), MelloUI's lines on a soft dark backing (MelloUI.Shade's band from under the title row to the
-- foot: the readability rule, not the game's) and no box: the panel's fill and edges, the title's hairline and the
-- sections' lines stand down. Modern as before. Made at the first need, laid again at a switch and at every heading's
-- lay (Art.SectionLook)
Art.BACKING = { colour = "innerPanel", alpha = 0.7, feather = 8, featherY = 8, sublevel = -7 }
M.BACKING = Art.BACKING   -- (2.1.39: Questie's tracker in this one's place wears the same, Core/QuestieLook.lua)

function Art.GameLook(k, isDefault)
	local game = isDefault and true or false
	local Skin = MelloUI.Skin
	k.game = game
	local holder = k.holder
	if holder.panelFill then
		holder.panelFill:SetShown(not game)
	end
	for _, edge in ipairs(holder.panelEdges or {}) do
		edge:SetShown(not game and not k.booked)
	end
	k.hair:SetShown(not game and not k.booked)
	if game and not k.headArt and header and Skin and Skin.ART then
		local art = header:CreateTexture(nil, "BACKGROUND")
		art:SetAtlas(Skin.ART.trackerHead, true)
		art:SetPoint("CENTER", header, "CENTER", 0, 0)
		k.headArt = art
		local rect = CreateFrame("Frame", nil, holder)
		rect:SetPoint("TOPLEFT", header, "BOTTOMLEFT", Art.BACKING.feather, 0)
		rect:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -Art.BACKING.feather, Art.BACKING.featherY)
		rect:EnableMouse(false)
		local band = MelloUI.Shade and MelloUI.Shade:Band(holder, Art.BACKING)
		if band then
			band:Anchor(rect)
		end
		k.backing = band
	end
	if k.headArt then
		k.headArt:SetShown(game)
	end
	if k.backing then
		k.backing:SetShown(game)
	end
	for _, row in ipairs(Art.sectionRows) do
		Art.SectionLook(row)
	end
	-- (2.1.117) Oldschool's Book frame follows the switch: laid in the painted look, put away in the game's (Art.Book),
	-- the title's ink with it, as ApplyLook lays them
	local plate = Art.PlateTitle(k)
	local booked = Art.Book(k)
	if header and header.text then
		Art.Heading(header.text, Art.Paper() and not booked, plate and booked)
	end
	Art.Opacity(k)
end

-- (1.2.4, el-07) Background Opacity: how much of the tracker's background shows -- the skin's own at 100% (Default:
-- the soft backing band at Art.BACKING's strength; Modern's and Oldschool's: the panel's fill at Art.PANEL_ALPHA), none
-- at 0%, where the lines stand on the world with the game font's shadow, as the game's own tracker's at its Edit Mode
-- Opacity of 0. The frame round it (the panel's hairlines, the gold rim, the game's header bars) and the parchment
-- sheet (the ink needs its paper) stay as they are. Laid with the look and at every change of the setting.
-- (el-09; the user, 2026-10-29: at 0% "there is another background there", back a second after a /reload) the UI
-- Shade's square behind the panel is background too: its shade frame fades with the rest (Element:SetAlpha,
-- Modules/KitShade.lua -- kept for the partners made after the login's frames); the UI Shade's switch still decides
-- whether it is there at all. The item trays' shade is their own (drawn by each tray)
function Art.Opacity(k)
	local o = Plain(M.db and M.db.opacity)
	o = type(o) == "number" and math.max(0, math.min(1, o)) or 1
	if k.backing then
		k.backing:SetStrength(Art.BACKING.alpha * o)
	end
	if k.holder.panelFill then
		MelloUI.Widgets.Paint(k.holder.panelFill, "innerPanel", "fill", Art.PANEL_ALPHA * o)
	end
	local Kit = MelloUI.Kit
	if Kit and Kit.ShadeElement then
		local el = Kit:ShadeElement(frame, "tracker")
		if el.SetAlpha then
			el:SetAlpha(o)
		end
	end
end

-- (the sections' heading rows, as Section makes them: laid again at a switch)
Art.sectionRows = {}

-- a section's heading in the skin's look: the game's module header bar behind it under Default (made at its first
-- need), the hairline under it otherwise
function Art.SectionLook(row)
	local k = looks.kit
	local game = k and k.game or false
	local Skin = MelloUI.Skin
	if game and not row.gameArt and Skin and Skin.ART then
		local art = row:CreateTexture(nil, "BACKGROUND")
		art:SetAtlas(Skin.ART.trackerSection, true)
		art:SetPoint("CENTER", row, "CENTER", 0, 0)
		row.gameArt = art
	end
	if row.gameArt then
		row.gameArt:SetShown(game)
	end
	-- (2.1.117: in the Book's frame the name lies on the drawing's section plate, Art.SectionPlate: no hairline)
	row.line:SetShown(not game and not (k and k.booked))
end

-- (2.1.117; the user, 2026-12-07: "And i want those concepts to be like that in the game") A section's name on the
-- drawing's plate while the Book's frame is laid: the standard's TrackerCategory face for these words at `size`,
-- blackened iron's heading ink, no shadow. True while so (Art.SectionPlate lays the plate once the row has its
-- width); false: the name as the look has it, its shadow the game font's again and its plate away.
function Art.SectionPlated(row, label, size)
	local QI = MelloUI.QuestInk
	local face
	if Art.Drawn() then
		face = MelloUI.Design:Role("TrackerCategory", label)
	end
	if not face then
		if row.plated then
			row.plated = nil
			for _, fs in ipairs({ row.text, row.count }) do
				local object = fs.GetFontObject and fs:GetFontObject() or GameFontNormal
				if object and object.GetShadowOffset then
					fs:SetShadowOffset(object:GetShadowOffset())
				end
				if QI and QI.noInk then
					QI.noInk[fs] = nil
				end
			end
			for _, tex in ipairs(row.plate or {}) do
				tex:Hide()
			end
		end
		return false
	end
	row.plated = true
	MelloUI:SetFace(row.text, face, size, "")
	for _, fs in ipairs({ row.text, row.count }) do
		fs:SetShadowOffset(0, 0)
		if QI and QI.noInk then
			QI.noInk[fs] = true   -- (on the plate's stone, not on the paper)
		end
	end
	return true
end

-- The plate behind a section's name, `width` the row's and `free` what its buttons leave from the left: the name and
-- its count together in the plate's middle, the plate half the panel and more, in the row's middle where the
-- buttons leave it that room
function Art.SectionPlate(row, width, free)
	local Kit = MelloUI.Kit
	local BH = Kit and Kit.BookHud
	if not (row.plated and type(BH) == "table" and BH.NewThree) then
		return
	end
	local B = Art.BOOK
	if not row.plate then
		row.plate = BH.NewThree(row, "BACKGROUND", 1)
		row.plateSlot = row:CreateTexture(nil, "BACKGROUND")
		row.plateSlot:Hide()   -- (the plate's place: anchored by, never drawn)
		if Kit.RegisterTexture then
			for i = 1, 3 do
				Kit:RegisterTexture(row.plate[i])   -- (Dark Mode's shade)
			end
		end
	end
	local Number = MelloUI.Safe.Number
	local tw = Number(row.text:GetWidth()) or 0
	local cw = row.count:IsShown() and (6 + (Number(row.count:GetStringWidth()) or 0)) or 0
	local e = BH.EndWidth("section", B.section) + 3
	free = math.min(width, tonumber(free) or width)
	local w = math.min(free, math.max(tw + cw + 2 * e, B.wide * width))
	local mid = math.min(width / 2, free - w / 2)
	row.text:ClearAllPoints()
	row.text:SetPoint("LEFT", row, "LEFT", mid - (tw + cw) / 2, 0)
	row.plateSlot:ClearAllPoints()
	row.plateSlot:SetPoint("CENTER", row, "LEFT", mid, 0)
	row.plateSlot:SetSize(w, B.section)
	BH.LayThree(row.plate, "section", row.plateSlot, B.section)
	BH.ShowThree(row.plate, true)
end

-- A toggle at its row's edge: `x` from the right (`left`: from the left)
local function AtEdge(toggle, rel, x, left)
	toggle:ClearAllPoints()
	if left then
		toggle:SetPoint("LEFT", rel, "LEFT", x, 0)
	else
		toggle:SetPoint("RIGHT", rel, "RIGHT", x, 0)
	end
end

-- The text at the chosen size (user, 2026-09-23: "the text is too small" --
-- the game's small fonts, 12 and 10): the game's own typeface and flags, so
-- the Fonts module's face and outline still reach it
local function StyleText(fs, size)
	local object = GameFontNormal
	if not (object and object.GetFont and fs.SetFont) then
		return
	end
	local ok, path, _, flags = pcall(object.GetFont, object)
	if ok and path then
		MelloUI:SetFace(fs, path, size, flags or "", object)
	end
end

local function TitleSize()
	return math.floor((tonumber(M.db and M.db.textSize) or 13) + 0.5)
end

-- All Objectives' size (user, 2026-09-23: it was the game font's large size,
-- fixed, and could not be changed in the configurator)
local function HeaderSize()
	return math.floor((tonumber(M.db and M.db.headerSize) or 16) + 0.5)
end

--------------------------------------------------------------------------------
-- Progress Motion (0.21.3; the user, 2026-10-13: "Yes to all" to the previews
-- in BuildData/output/animation_previews, 3. Quest Tracker progress; it took
-- the place of the gold flare behind a line that counted up, 2026-09-23)
--   * a count going up rolls -- the old number up and out, the new one in
--     from below (ROLL seconds) -- and a soft gold light runs along its line
--     (LIGHT); the count's own place in the line is kept clear meanwhile by
--     an empty glyph of its width (W.SpacerMarkup), so only the number moves
--     and the line never wraps anew; a count past the line's first line
--     keeps still, its light still runs
--   * an objective done: a tick in its dash's place, drawn in after the roll
--     (TICK); done objectives keep the tick
--   * a quest done: its turn-in look waits HOLD seconds, so its last count
--     rolls and ticks first; then a light runs over its title (SWEEP), its
--     map button, now the hand-in ?, comes up (Anim:Pop, UNFOLD seconds,
--     rising UNFOLD_RISE) and its turn-in line comes in (TURNIN)
-- One-shot through the motion engine (Anim:Drive / From / Pop); each
-- line's pieces made at its first motion. The option off or Reduce Motion:
-- the lines as they are, at once (off: a done objective keeps its dash).
-- (One table: the file's locals.)
-- (1.2.0, animations round 3; the user 2026-10-22, "yes to all" to BuildData/output/animation_previews/more_anims.html)
-- The count's light is a soft gold band under the line, clear at its tail, its head running to the line's end
-- (BAND_W long: the soft shade's left half, its fade; the oval before it was SoftGlowRound, a ring); the tick as it is
-- drawn has a small soft glint (GLINT seconds); the light over the title is a sheen crossing it (SHEEN, SWEEP
-- seconds); the turn-in line slides in from TURNIN_DX as it fades in.
-- (1.2.0, animations round 4; the user 2026-10-22, "all of them" to round4_anims.html) The list moves too (Motion.List,
-- from the rebuild): a new quest's block fades in sliding from the right (LIST_DX), a block whose place changed glides
-- there (GLIDE: an order, a block above grown or gone), and a quest no longer listed keeps its block a moment in place,
-- fading out (FOLD; one handed in -- it was ready for turn-in -- crossed by its title's sheen first) while the rest
-- glide up. Not on the first list after the login, nor when a section opens or folds; the option off or Reduce Motion:
-- none of it.
--------------------------------------------------------------------------------

local Motion = { ROLL = 0.28, LIGHT = 0.6, TICK = 0.25, HOLD = 0.9, SWEEP = 0.55, UNFOLD = 0.3, UNFOLD_RISE = 4, TURNIN = 0.35,
	TURNIN_DX = -10, LIST_DX = 14, GLIDE = 0.3, FOLD = 0.45, BAND_W = 90, BAND_A = 0.32, BAND_PAD = 4, GLINT = 0.55, GLINT_K = 1.6, SHEEN_W = 0.9, SHEEN_H = 1.8,
	hold = {}, listY = {}, listPrev = {}, listReady = false, listOpen = nil, folding = {} }
Motion.SHEEN = "Interface\\AddOns\\MelloUI\\Media\\FrameFX\\Light\\sheen"   -- onelook-allow: a moment's light, in both looks
Motion.BAND = "Interface\\AddOns\\MelloUI\\Media\\Textures\\SoftShade"   -- onelook-allow: a moment's light, in both looks
Motion.GLINT_ART = "Interface\\AddOns\\MelloUI\\Media\\FrameFX\\glow_white"   -- onelook-allow: a moment's light, in both looks

function Motion.On()
	local anim = MelloUI.Anim
	return M.db.progressMotion ~= false and type(anim) == "table" and anim.Drive ~= nil and not anim.reduceMotion
end

-- the widget set's glyphs (the tick, the count's spacer), or nil
function Motion.W()
	local W = MelloUI.Widgets
	return type(W) == "table" and W.Glyph and W.SpacerMarkup and W or nil
end

-- (1.2.0) the count's band: the soft shade's left half (clear at its tail, full at its head, soft above and below) in
-- the look's gold, added to what is under it (hidden)
function Motion.Band(parent)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetTexture(Motion.BAND)
	t:SetTexCoord(0, 0.5, 0, 1)
	t:SetBlendMode("ADD")
	PaintKey(t, "selectedTrim", "vertex")
	t:Hide()
	return t
end

-- a text's width and height in line fs's font (one unseen font string,
-- made at the first roll)
function Motion.Size(fs, text)
	local m = Motion.measure
	if not m then
		m = content:CreateFontString(nil, "OVERLAY")
		m:SetAlpha(0)
		Motion.measure = m
	end
	local path, size, flags = fs:GetFont()
	if path then
		MelloUI:SetFace(m, path, size, flags or "")
	end
	m:SetText(text)
	return m:GetStringWidth() or 0, m:GetStringHeight() or 0
end

-- the string a line's count is in: its own at the line's right in the
-- chat's look (PutLine's fs.count), else the line
function Motion.Src(fs)
	local c = fs.count
	return (c and c:IsShown()) and c or fs
end

-- line fs counted up from `before` (its line i of entry key, as Progress
-- names it across rebuilds)
function Motion.Count(fs, key, i, before)
	Motion.Stop(fs)
	if not Motion.On() then
		return
	end
	local src = Motion.Src(fs)
	local text = src:GetText()
	if type(text) ~= "string" or Secret(text) then
		return
	end
	local roll = { fs = fs, src = src, key = key, i = i, text = text, landed = false }
	local _, h = Motion.Size(src, "0/0")
	roll.h = h
	local s, e, _, need = text:find("(%d+)/(%d+)")
	if s then
		local prefix = text:sub(1, s - 1)
		local new, old = text:sub(s, e), before .. "/" .. need
		local x0 = s > 1 and Motion.Size(src, prefix) or 0
		local wNew, wOld = Motion.Size(src, new), Motion.Size(src, old)
		local w = math.max(wNew, wOld)
		local W = Motion.W()
		-- (a count of its own is as wide as its text: it always fits)
		if W and (src ~= fs or x0 + w <= (fs:GetWidth() or 0)) then
			roll.spaced = prefix .. W.SpacerMarkup(wNew) .. text:sub(e + 1)
			roll.x0, roll.w, roll.new, roll.old = x0, w, new, old
		end
	end
	fs.roll = roll
	Motion.Lay(fs, roll)
	MelloUI.Anim:Drive(roll, Motion.Step, Motion.LIGHT, "linear", Motion.Over)
end

-- the roll's pieces on the line (made at its first roll): the two numbers
-- in a clipping frame over the count's place, in the line's font and colour,
-- and the light
function Motion.Lay(fs, roll)
	local block = fs.block
	if not fs.shine then
		fs.shine = Motion.Band(block)
	end
	if roll.spaced then
		local src = roll.src or fs
		src:SetText(roll.spaced)
		local r = fs.roller
		if not r then
			r = CreateFrame("Frame", nil, block)
			r:SetClipsChildren(true)
			r.a = r:CreateFontString(nil, "OVERLAY")
			r.b = r:CreateFontString(nil, "OVERLAY")
			fs.roller = r
		end
		r:SetFrameLevel(block:GetFrameLevel() + 2)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", src, "TOPLEFT", roll.x0 - 1, 1)
		r:SetSize(roll.w + 3, roll.h + 2)
		local path, size, flags = src:GetFont()
		local cr, cg, cb = src:GetTextColor()
		local sr, sg, sb, sa = src:GetShadowColor()
		local ox, oy = src:GetShadowOffset()
		for _, t in ipairs({ r.a, r.b }) do
			if path then
				MelloUI:SetFace(t, path, size, flags or "")
			end
			t:SetJustifyH("LEFT")
			t:SetTextColor(cr, cg, cb)
			t:SetShadowColor(sr, sg, sb, sa)
			t:SetShadowOffset(ox, oy)
		end
		r.a:SetText(roll.old)
		r.b:SetText(roll.new)
		r:Show()
	end
	Motion.Step(roll, 0)
end

function Motion.Step(roll, u)
	local fs = roll.fs
	if fs.roll ~= roll then
		return
	end
	local t = u * Motion.LIGHT
	local r = fs.roller
	if roll.spaced and r and not roll.landed then
		local p = t / Motion.ROLL
		if p >= 1 then
			Motion.Land(fs, roll)
		else
			local e = 1 - (1 - p) * (1 - p)
			r.a:ClearAllPoints()
			r.a:SetPoint("TOPLEFT", r, "TOPLEFT", 1, -1 + roll.h * e)
			r.a:SetAlpha(1 - p)
			r.b:ClearAllPoints()
			r.b:SetPoint("TOPLEFT", r, "TOPLEFT", 1, -1 - roll.h * (1 - e))
			r.b:SetAlpha(p)
		end
	end
	-- (1.2.0) the band: its head from the line's start to its end (outCubic), its tail BAND_W behind, never before
	-- the line's start
	local shine = fs.shine
	if shine and u < 1 then
		local head = (fs:GetWidth() or 0) * Motion.Ease(u)
		local tail = math.max(0, head - Motion.BAND_W)
		shine:ClearAllPoints()
		shine:SetPoint("LEFT", fs, "TOPLEFT", tail, -roll.h / 2)
		shine:SetSize(math.max(1, head - tail), roll.h + Motion.BAND_PAD)
		shine:SetAlpha(Motion.BAND_A * (1 - 0.6 * u))
		shine:Show()   -- (from the roll's start: at the line's start a pixel of its clear tail)
	elseif shine then
		shine:Hide()
	end
end

function Motion.Ease(u)
	local q = 1 - u
	return 1 - q * q * q
end

-- the number landed: the line's own text back, the rolling numbers gone
function Motion.Land(fs, roll)
	roll.landed = true
	if fs.roller then
		fs.roller:Hide()
	end
	local src = roll.src or fs
	if roll.spaced and src:GetText() == roll.spaced then
		src:SetText(roll.text)
	end
end

function Motion.Over(roll)
	local fs = roll.fs
	if fs.roll == roll then
		Motion.Land(fs, roll)
		if fs.shine then
			fs.shine:Hide()
		end
		fs.roll = nil
	end
end

-- a roll under way on line fs ended where it is (a line hidden, reused)
function Motion.Stop(fs)
	local roll = fs.roll
	if not roll then
		return
	end
	MelloUI.Anim:Stop(roll, "drive")
	Motion.Over(roll)
end

-- a rebuild drew line fs again (PutLine): a roll under way for the same line
-- keeps its count's place clear; one for another line is let go
function Motion.Keep(fs, key, i)
	local roll = fs.roll
	if not roll then
		return
	end
	local src = Motion.Src(fs)
	if roll.key ~= key or roll.i ~= i or src ~= (roll.src or fs) or src:GetText() ~= roll.text then
		Motion.Stop(fs)
	elseif roll.spaced and not roll.landed then
		src:SetText(roll.spaced)
	end
end

-- a line's mark: done (Progress Motion on), a tick in its dash's place --
-- drawn in after the roll when it was done just now (fresh); else the dash
function Motion.Tick(fs, done, fresh)
	local tick = fs.tick
	if not (done and M.db.progressMotion ~= false and fs.dash:IsShown() and Motion.W()) then
		if tick then
			tick:Hide()
		end
		return
	end
	if not tick then
		tick = fs.block:CreateTexture(nil, "OVERLAY")
		fs.tick = tick
	end
	local size = TitleSize() - 2
	tick.size = size
	Motion.W().Glyph(tick, "check")
	tick:ClearAllPoints()
	tick:SetPoint("LEFT", fs.dash, "CENTER", -size / 2, 0)
	tick:SetSize(size, size)
	tick:SetVertexColor(fs:GetTextColor())
	fs.dash:Hide()
	tick:Show()
	if fresh and Motion.On() then
		-- (1.2.0) the glint as it is drawn (made at the line's first fresh tick)
		if not tick.glint then
			local glint = fs.block:CreateTexture(nil, "OVERLAY")
			-- (2.1.59) the look's own glow (MelloUI.FrameFX.Light: Oldschool's painted one, the Default skin's)
			local Lights = MelloUI.FrameFX
			if type(Lights) == "table" and Lights.Light then
				Lights.Light(glint, "glow_white.tga")
			else
				glint:SetTexture(Motion.GLINT_ART)
			end
			glint:SetBlendMode("ADD")
			PaintKey(glint, "selectedTrim", "vertex")
			tick.glint = glint
		end
		tick.glint:ClearAllPoints()
		tick.glint:SetPoint("CENTER", fs.dash, "CENTER", 0, 0)
		tick.glint:SetSize(size * Motion.GLINT_K, size * Motion.GLINT_K)
		Motion.TickStep(tick, 0)
		MelloUI.Anim:Drive(tick, Motion.TickStep, Motion.ROLL + Motion.GLINT, "linear")
	elseif tick.glint then
		tick.glint:Hide()
	end
end

function Motion.TickStep(tick, u)
	local t = u * (Motion.ROLL + Motion.GLINT)
	local p = (t - Motion.ROLL) / Motion.TICK
	p = p < 0.02 and 0.02 or (p > 1 and 1 or p)
	Motion.W().Glyph(tick, "check", p)
	tick:SetWidth(tick.size * p)
	local glint, g = tick.glint, (t - Motion.ROLL) / Motion.GLINT
	if glint then
		glint:SetAlpha(g > 0 and g < 1 and 0.5 * (1 - g) or 0)
		glint:SetShown(g > 0 and g < 1)
	end
end

-- a quest done just now (lastComplete false): its turn-in look waits HOLD
-- seconds (the tracker drawn again then), so its last count rolls and
-- ticks first. Returns whether to draw it done now
function Motion.Hold(questID, complete)
	local due = Motion.hold[questID]
	if complete and lastComplete[questID] == false and Motion.On() then
		if not due then
			due = GetTime() + Motion.HOLD
			Motion.hold[questID] = due
			C_Timer.After(Motion.HOLD + 0.05, Motion.Dirty)
		end
		if GetTime() < due then
			return false
		end
	end
	Motion.hold[questID] = nil
	return complete
end

-- the quest drawn done after it was not: the light over its title, its map
-- button (the hand-in ? now) coming up, its turn-in line (fs) coming in
function Motion.Complete(block, fs)
	if not Motion.On() then
		return
	end
	local anim = MelloUI.Anim
	anim:From(fs, "alpha", 0, Motion.TURNIN, "outQuad")
	-- (1.2.0) sliding in to its place from TURNIN_DX (its own anchor, as the layout laid it)
	local okP, p, rel, rp, x, y = pcall(fs.GetPoint, fs, 1)
	if okP and p and type(x) == "number" and type(y) == "number" then
		anim:Slide(fs, p, rel, rp, x + Motion.TURNIN_DX, y, -Motion.TURNIN_DX, 0, Motion.TURNIN, "outCubic")
	end
	local mark = block.mark
	if mark and mark:IsShown() then
		Motion.PopMark(block, mark)
	end
	Motion.Sheen(block, nil)
end

-- the light run once over a block's title, or over `fs` (a guide's goal line): one sheen a block, made at its first run
-- (1.2.0: in the body text's colour, added to the words under it)
function Motion.Sheen(block, fs)
	if not block.sweep then
		local sheen = block:CreateTexture(nil, "OVERLAY")
		sheen:SetTexture(Motion.SHEEN)
		sheen:SetBlendMode("ADD")
		PaintKey(sheen, "text", "vertex")
		sheen:Hide()
		block.sweep = sheen
		block.sweepJob = { block = block }
	end
	block.sweepJob.target = fs
	MelloUI.Anim:Drive(block.sweepJob, Motion.SweepStep, Motion.SWEEP, "linear", Motion.SweepOver)
end

-- (2.1.61, Madspike's patch) a quest focused from a guide's line (Act.FocusFromGuide): the same sheen over its title,
-- nothing else; `fs` given (a guide goal line done just now, FillGuideBlock): over that line instead
function Motion.Flash(block, fs)
	if Motion.On() then
		Motion.Sheen(block, fs)
	end
end

-- (1.2.0) the list's motion (see the top): whether this rebuild moves (the option, not the first list, the quests'
-- section as it was); the record of each block's place swapped at its end
function Motion.List(questsOpen)
	return Motion.listReady and Motion.listOpen == questsOpen and Motion.On()
end

function Motion.ListDone(questsOpen, any)
	-- (this list's places become the last ones; the table before them cleared for the next)
	local prev = Motion.listPrev
	Motion.listPrev, Motion.listY = Motion.listY, prev
	for k in pairs(prev) do
		prev[k] = nil
	end
	Motion.listOpen = questsOpen
	if any and frame and frame:IsShown() then
		Motion.listReady = true
	end
end

-- a block laid at `y`: new (a quest or recipe not in the last list) slides in, one moved glides from its last place
function Motion.Place(key, block, y)
	local was = Motion.listPrev[key]
	local anim = MelloUI.Anim
	if was == nil then
		if key ~= "guide" then
			anim:From(block, "alpha", 0, Motion.TURNIN, "outQuad")
			anim:Slide(block, "TOPLEFT", content, "TOPLEFT", Motion.LIST_DX, -y, -Motion.LIST_DX, 0, Motion.TURNIN, "outCubic")
		end
	elseif math.abs(was - y) >= 1 then
		anim:Slide(block, "TOPLEFT", content, "TOPLEFT", 0, -was, 0, was - y, Motion.GLIDE, "outCubic")
	end
end

-- a quest's block no longer listed: kept a moment where it was, fading out (handed in: its title's sheen first), then
-- let go. -> whether it folds (a recipe's or the guide's block: let go at once)
function Motion.Fold(key, block)
	if type(key) ~= "number" or not block:IsShown() then
		return false
	end
	local anim = MelloUI.Anim
	Motion.folding[block] = GetTime() + Motion.FOLD
	block.questID = nil   -- (no longer its quest's: nothing of a rebuild reaches it)
	if lastComplete[key] and block.sweepJob then
		anim:Drive(block.sweepJob, Motion.SweepStep, Motion.FOLD, "linear", Motion.SweepOver)
	end
	anim:Stop(block, "slide")
	anim:To(block, "alpha", 0, Motion.FOLD, "outQuad")   -- (let go at its end: FoldDone)
	C_Timer.After(Motion.FOLD + 0.05, Motion.FoldDone)
	return true
end

-- (C_Timer.After) the folds whose time is over let go (into the free blocks)
function Motion.FoldDone()
	local now = GetTime()
	for block, due in pairs(Motion.folding) do
		if now + 0.01 >= due then
			Motion.folding[block] = nil
			MelloUI.Anim:Stop(block, "alpha")
			block:SetAlpha(1)
			Motion.Release(block)
		end
	end
end

-- (2026-10-20, the user's pick b for the modern look) the mark, now the hand-in one, pops: squashed flat, stretched
-- tall and up a little, past its size, settled (POP seconds, POP_KEYS: { time, width, height, rise }). A stand-in of
-- its picture does it over the real mark, which waits unseen meanwhile: the tracker's layout never sees a size change.
-- A picture it cannot read: the old pop (fade in, rise)
Motion.POP = 0.56
Motion.BURST = 3.2   -- the burst's size, the mark's times this
Motion.POP_KEYS = { { 0, 1, 1, 0 }, { 0.18, 1.6, 0.65, 0 }, { 0.42, 0.78, 1.5, 4 }, { 0.68, 1.2, 1.2, 1 },
	{ 0.84, 0.95, 0.95, 0 }, { 1, 1, 1, 0 } }

function Motion.PopMark(block, mark)
	local icon = mark.icon
	local ok, tex = false, nil
	if icon then
		ok, tex = pcall(icon.GetTexture, icon)
	end
	if not (ok and tex) or Secret(tex) then
		MelloUI.Anim:Pop(mark, Motion.UNFOLD, Motion.UNFOLD_RISE)
		return
	end
	local s = block.popStand
	if not s then
		s = block:CreateTexture(nil, "OVERLAY", nil, 6)
		block.popStand = s
		block.popJob = { block = block }
		-- (the user's prompt 9, chatgpt-prompts-effects.md) the quest-done burst of light behind it: 8 frames in one
		-- strip (Media/Textures/Icons/fx_questdone, Tools/make_icons.py FLIPBOOKS), added to what is under it
		-- (0.25.0, played smooth: W.Flipbook's two textures, each frame faded into the next)
		local W = MelloUI.Widgets
		if type(W) == "table" and W.IconPath and W.Flipbook then
			local pair = {}
			for i = 1, 2 do
				local b = block:CreateTexture(nil, "OVERLAY", nil, 5)
				b:SetTexture(W.IconPath("fx_questdone"))
				b:SetBlendMode("ADD")
				b:Hide()
				pair[i] = b
			end
			block.popBurst, block.popBurstNext = pair[1], pair[2]
		end
	end
	local burst = block.popBurst
	if burst then
		local size = (mark:GetWidth() or 20) * Motion.BURST
		for _, b in ipairs({ burst, block.popBurstNext }) do
			b:ClearAllPoints()
			b:SetPoint("CENTER", mark, "CENTER", 0, 0)
			b:SetSize(size, size)
			b:Show()
		end
	end
	s:SetTexture(tex)
	s:SetTexCoord(icon:GetTexCoord())
	block.popJob.mark = mark
	Motion.PopStep(block.popJob, 0)
	s:Show()
	mark:SetAlpha(0)
	MelloUI.Anim:Drive(block.popJob, Motion.PopStep, Motion.POP, "linear", Motion.PopOver)
end

function Motion.PopStep(job, u)
	local keys = Motion.POP_KEYS
	local a, b = keys[#keys - 1], keys[#keys]
	for i = 2, #keys do
		if u <= keys[i][1] then
			a, b = keys[i - 1], keys[i]
			break
		end
	end
	local p = (u - a[1]) / math.max(0.001, b[1] - a[1])
	p = p < 0 and 0 or (p > 1 and 1 or p)
	p = p * p * (3 - 2 * p)
	local burst = job.block.popBurst
	if burst then
		MelloUI.Widgets.Flipbook(burst, job.block.popBurstNext, u, 8)
	end
	local size = job.mark:GetWidth() or 20
	local s = job.block.popStand
	s:SetSize(size * (a[2] + (b[2] - a[2]) * p), size * (a[3] + (b[3] - a[3]) * p))
	s:ClearAllPoints()
	s:SetPoint("CENTER", job.mark, "CENTER", 0, a[4] + (b[4] - a[4]) * p)
end

function Motion.PopOver(job)
	job.block.popStand:Hide()
	if job.block.popBurst then
		job.block.popBurst:Hide()
		job.block.popBurstNext:Hide()
	end
	job.mark:SetAlpha(1)
end

function Motion.SweepStep(job, u)
	local block = job.block
	local t, h = job.target or block.title, TitleSize()
	local w = math.min(t:GetStringWidth() or 0, t:GetWidth() or 0)
	local s = block.sweep
	local sw = h * Motion.SHEEN_W
	s:SetSize(sw, h * Motion.SHEEN_H)
	s:ClearAllPoints()
	s:SetPoint("CENTER", t, "TOPLEFT", -sw / 2 + (w + sw) * u, -h / 2)
	s:SetAlpha(0.8 * math.sin(u * math.pi))
	s:Show()
end

function Motion.SweepOver(job)
	job.block.sweep:Hide()
end

-- (/mello tracker progress) the motion played on the first watched quest's
-- line with a count, to see it: the count rolls up to what it shows, its
-- tick is drawn, then the finished quest's light over the title and its map
-- button's pop; the tracker drawn as it is again after (a rebuild). (2.1.20) true when it played: the Animations
-- page's Play too (Core/Config.lua's CONFIG.Play, Preview:Once), its lines on the screen
Motion.PREVIEW = { off = "Quest Tracker: Progress Motion is off, or Reduce Motion is on.",
	none = "Quest Tracker: no watched quest with a count is shown.", AFTER = 2.2 }
function Motion.Preview()
	if not Motion.On() then
		MelloUI:Announce(Motion.PREVIEW.off, "info")
		return false
	end
	local found, fi, fn
	for _, block in pairs(blocks) do
		if block:IsShown() and block.questID and not found then
			for i, fs in ipairs(block.lines) do
				local text = fs:IsShown() and fs.dash:IsShown() and Motion.Src(fs):GetText()
				local n = type(text) == "string" and not Secret(text) and tonumber(text:match("(%d+)/%d+"))
				if n and not found then
					found, fi, fn = block, i, n
				end
			end
		end
	end
	if not found then
		MelloUI:Announce(Motion.PREVIEW.none, "info")
		return false
	end
	local fs = found.lines[fi]
	Motion.preview = { block = found, fs = fs }
	Motion.Count(fs, "preview", fi, math.max(0, fn - 1))
	C_Timer.After(Motion.ROLL, Motion.PreviewTick)
	C_Timer.After(Motion.HOLD, Motion.PreviewDone)
	C_Timer.After(Motion.PREVIEW.AFTER, Motion.Dirty)
	return true
end

function Motion.PreviewTick()
	local p = Motion.preview
	if p and p.fs:IsShown() then
		Motion.Tick(p.fs, true, true)
	end
end

function Motion.PreviewDone()
	local p = Motion.preview
	if p and p.block:IsShown() then
		Motion.Complete(p.block, p.fs)
	end
	Motion.preview = nil
end

-- (0.24.0) the tracker on its parchment sheet: the kit's look with its parchment on (the text in ink). Since the one
-- look its Parchment (UI Modifications' parchment_questTracker, a row on the tracker's page) is its own switch, live
-- and read whatever the reskin and with UI Modifications off (Kit.ownParchments)
function Art.Paper()
	local Kit = MelloUI.Kit
	return MelloUI.QuestInk ~= nil and Kit and Kit.ParchmentOn and Kit:ParchmentOn("questTracker") or false
end

-- (0.24.0) a heading of the chat's look -- the title, a section's name -- on the paper in the title ink (QuestInk;
-- its colour watched, so the paint registry's gold of a palette switch is inked over at once), else the palette's
-- gold through the paint registry, as before
-- (2.1.117; the user's pick HUD A of docs/plans/hud-trade-oldschool.md: "no chrimson Cloth on chat and Quest
-- Tracker") the panel in Oldschool's Book frame while the painted look dresses the Quest Tracker and its art is there
-- (Kit:BookTracker, MelloUI_Oldschool's KitBookHud.lua): the title row in the frame's stone band on its heading plate,
-- the title out of the ink (it lies on the stone); the panel's edge and the title's hairline stand down. Laid with the
-- look -> true while the panel wears it
-- (2.1.117; ChatGPT's ruling on art request 6: "Restore the specified 24-unit plate height. Increase the containing
-- header band rather than reducing the plate or font size") the title row: where it starts under the frame's top, how
-- tall it is, and where the list's room starts (its foot). Plainly HEADER_H from the top. In Oldschool's Book frame
-- the band between the frame's rail and its lower line, as tall as the heading plate and its clear room ask
-- (Kit.BookHud's TrackerBand): the title and its buttons, centred in the header, lie on that band's middle. Docked
-- under Questie's tracker there is no title row (Rebuild). Laid when the look is and when the dock changes; a row that
-- changed asks for a rebuild (the frame's height holds the row), unless the rebuild itself lays it (quiet)
local headRow = { top = 0, height = HEADER_H, foot = HEADER_H }

-- (not in the game's look, k.game: the Default skin's switch lays this again through Art.GameLook; Kit.BookTracker is
-- there while MelloUI_Oldschool is loaded, its files read before the modules start at the login)
function Art.BookOn(k)
	local Kit = MelloUI.Kit
	return (k and header and not k.game and Kit and Kit.BookTracker) and true or false
end

-- the painting's rise over the tracker's top while the Book frame is its frame (PaintRise, above; 0 docked on Questie's)
function Art.PaintRise(width)
	local BM = MelloUI.Kit and MelloUI.Kit.BookMinimap
	if Dock.base or not (Art.BookOn(looks.kit) and type(BM) == "table" and BM.TrackerRise) then
		return 0
	end
	return BM.TrackerRise(width)
end
PaintRise = Art.PaintRise
-- (for LayoutFit's model of the hang: Inputs' tracker.rise) the same as a line, rise = a + k x width; nil without it
function M.PaintRiseLine()
	local BM = MelloUI.Kit and MelloUI.Kit.BookMinimap
	if Dock.base or not (Art.BookOn(looks.kit) and type(BM) == "table" and BM.TrackerRiseLine) then
		return nil
	end
	return BM.TrackerRiseLine()
end

function Art.HeadLay(book, quiet)
	if not (header and clip) then
		return
	end
	local Kit = MelloUI.Kit
	local BH = book and not Dock.base and Kit and Kit.BookHud
	local top, height, foot = 0, HEADER_H, HEADER_H
	if type(BH) == "table" and BH.TrackerBand then
		-- (the plate taller for a title bigger than it holds: the standard's title on it, Art.PlateTitle)
		-- (the panel's width with it: while the frame is ChatGPT's painting whole, its band is the painting's for that
		--  width -- Kit.BookHud's sheet)
		local t, f, room = BH.TrackerBand(Art.plateTitle and BH.PlateFor
			and BH.PlateFor(HeaderSize(), Art.titleFace) or nil, MelloUI.Safe.Number(frame:GetWidth()))
		top, height, foot = t, room, t + room + f
	end
	local changed = headRow.top ~= top or headRow.height ~= height or headRow.foot ~= foot
	headRow.top, headRow.height, headRow.foot = top, height, foot
	header:ClearAllPoints()
	header:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -top)
	header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -top)
	header:SetHeight(Dock.base and 1 or height)
	clip:SetPoint("TOPLEFT", header, "BOTTOMLEFT", INSET, -INSET + 4 - (foot - top - height))
	if changed and not quiet and Near.MarkDirty then
		Near.MarkDirty()
	end
end

function Art.Book(k)
	local Kit = MelloUI.Kit
	local on = Art.BookOn(k)
	if on and not k.book then
		k.book = Kit:BookTracker(k.holder)
	end
	Art.HeadLay(on)
	local laid = false
	if k and k.book then
		if on then
			k.book.drop = Art.plateTitle and Art.titleDrop or nil
			-- (the drawing's heading plate: half the panel and more, round its title in the middle)
			k.book.wide = Art.plateTitle and Art.titleCentre and Art.BOOK.wide or nil
			k.book.keep = k.book.wide and Art.titleKeep or nil
			laid = k.book:Lay(headRow.foot, header.text, header.text)
		else
			k.book:Hide()
		end
	end
	-- (the quests' text past the drawing's medallion, their room for its rule, while the frame is laid)
	local B = Art.BOOK
	local drawn = Art.Drawn(laid)
	local tx, gap = drawn and B.text or B.plain.text, drawn and B.gap or B.plain.gap
	if tx ~= TEXT_X or gap ~= BLOCK_GAP then
		TEXT_X, BLOCK_GAP = tx, gap
		if Near.MarkDirty then
			Near.MarkDirty()
		end
	end
	if k then
		k.booked = laid
		for _, edge in ipairs(k.holder.panelEdges or {}) do
			edge:SetShown(not k.game and not laid)
		end
		k.hair:SetShown(not k.game and not laid)
	end
	local QI = MelloUI.QuestInk
	if QI and QI.noInk and header then
		QI.noInk[header.text] = laid or nil
	end
	-- (the painting's rise came or went with the look or the parchment: hung under the column again -- PaintRise)
	local rise = frame and Art.PaintRise(Plain(frame:GetWidth())) or 0
	if Art.rise ~= nil and Art.rise ~= rise then
		Art.rise = rise
		Place()
	end
	Art.rise = rise
	return laid
end

-- (2.1.117, the Design Standard's "A static plate" and ChatGPT's ruling for the tracker's heading) The title on its
-- plate in the Book's frame is the standard's TrackerTitle: its face, no outline and no shadow; its ink is
-- Art.Heading's `plate`. Its size is the player's Header Text Size, whole (ChatGPT: "Honour the full 10-24 unit range,
-- with the slider displaying the actual rendered font size"; the standard's own 13 units are the option's default to
-- decide, the user's: the option is every look's), and the plate and its band grow for a size they do not hold
-- (Art.HeadLay). True while it is on. Off (the Book's frame away, or the standard not answering: Oldschool's data is
-- not here) the title is the game font's again, as ApplyLook dresses it.
function Art.PlateTitle(k)
	local fs = header and header.text
	if not fs then
		return false
	end
	local Design = MelloUI.Design
	local face, across
	if Art.BookOn(k) and type(Design) == "table" and Design.Ready and Design:Ready() then
		local _
		-- (the face for these words: its stand-in where they hold letters it lacks)
		face, _, _, _, across = Design:Role("TrackerTitle", rawget(_G, "OBJECTIVES_TRACKER_LABEL") or "Objectives")
	end
	if not face then
		if Art.plateTitle then
			Art.plateTitle = false
			Art.titleDrop, Art.titleCentre, Art.titleFace = nil, nil, nil
			StyleText(fs, HeaderSize())
			local object = GameFontNormal
			if object and object.GetShadowOffset then
				fs:SetShadowOffset(object:GetShadowOffset())
			end
			Art.PlaceTitle(fs)
		end
		return false
	end
	local QI = MelloUI.QuestInk
	if QI then
		QI.Plain(fs)   -- (first: it hands the string its own font back)
	end
	local worn = MelloUI:SetFace(fs, face, HeaderSize(), "")
	fs:SetShadowOffset(0, 0)
	-- on the plate's middle by its glyphs, not by its line box: hung by its top, the glyphs' middle
	-- Kit.BookHud.TitleDrop under it (the plate is set on that middle: the frame's `drop`); a face the title does
	-- not wear yet, or one whose line is not measured, stands by its box
	local BH = MelloUI.Kit and MelloUI.Kit.BookHud
	Art.titleDrop = worn and type(BH) == "table" and BH.TitleDrop and BH.TitleDrop(HeaderSize(), face, fs) or nil
	-- (the drawing's heading stands in the middle of its plate: the standard's TrackerTitle is centred)
	Art.titleCentre, Art.titleFace = across == "C", face
	Art.plateTitle = true
	Art.PlaceTitle(fs, Art.titleDrop)
	return true
end

-- The title's place: at the header's left, on its middle -- by its box, or (`drop`, on its plate) by its glyphs,
-- their middle that far under the string's top
Art.HEAD_BUTTONS = { "toggle", "nearest", "turnIn" }

function Art.PlaceTitle(fs, drop)
	fs:ClearAllPoints()
	if Art.plateTitle and Art.titleCentre then
		-- (the user, 2026-12-07: "make sure that the "Objectives" text and its background are centered in the middle
		--  as "Quests" is") in the row's very middle, as the drawing has it and as a section's plate stands, the
		--  plate laid evenly round it. Art.titleKeep is what the row's buttons take of it from the right: the plate
		--  ends before them (the frame's `keep`). Only a title whose plate would not hold between the middle and
		--  the buttons (a narrow tracker, a big Header Text Size) stands left of the middle, by what it lacks
		local n = 0
		for _, key in ipairs(Art.HEAD_BUTTONS) do
			local b = header[key]
			if b and b:IsShown() then
				n = n + 1
			end
		end
		local B = Art.BOOK
		local x = 0
		Art.titleKeep = B.edge + n * 16 + math.max(0, n - 1) * (B.between + 2) + 5
		local BH = MelloUI.Kit and MelloUI.Kit.BookHud
		local Num = MelloUI.Safe.Number
		local wide, text = Num(header:GetWidth()), Num(fs:GetStringWidth())
		if wide and text and wide > 0 and text > 0 and type(BH) == "table" and BH.EndWidth and BH.PlateFor then
			local ends = BH.EndWidth("head", BH.PlateFor(HeaderSize(), Art.titleFace)) + 2
			x = -math.max(0, text / 2 + ends - (wide / 2 - Art.titleKeep))
		end
		if drop then
			fs:SetPoint("TOP", header, "CENTER", x, drop)
		else
			fs:SetPoint("CENTER", header, "CENTER", x, 0)
		end
		return
	end
	if drop then
		fs:SetPoint("TOPLEFT", header, "LEFT", INSET, drop)
	else
		fs:SetPoint("LEFT", header, "LEFT", INSET, 0)
	end
end

-- `plate`: the title on its plate (Art.PlateTitle): blackened iron's heading ink, the standard's, and no palette paint
function Art.Heading(fs, paper, plate)
	local QI = MelloUI.QuestInk
	local Design = MelloUI.Design
	if plate and type(Design) == "table" and Design.Ready and Design:Ready() then
		local r, g, b = Design:Ink("BI", "HeadingText")
		if r then
			if QI then
				QI.Plain(fs)
			end
			MelloUI.Look.Unpaint(fs)
			fs:SetTextColor(r, g, b, 1)
			return
		end
	end
	if paper and QI then
		if QI.WatchColour then
			QI.WatchColour(fs)
		end
		QI.Ink(fs, "title")
		return
	end
	if QI then
		QI.Plain(fs)
	end
	PaintKey(fs, "selectedTrim", "text")
end

local function ApplyLook()
	-- (false where the widget set is missing -- W.Panel / W.Solid: nothing to show, the title as below)
	local kitOn = BuildKitLook()
	if kitOn then
		kitOn.holder:Show()
		Art.Opacity(kitOn)
	end
	-- the title at Header Text Size: the base font first, then the title face
	-- over it (the face keeps the size it was given, as the section headers)
	local Kit = MelloUI.Kit
	if header then
		if Kit and Kit.TitleFont and MelloUI.Kept.fontSavedOf and MelloUI.Kept.fontSavedOf[header.text] then
			pcall(Kit.TitleFont, Kit, header.text, false)
		end
		-- (2.1.117) on its plate in the Book's frame: the Design Standard's TrackerTitle instead (Art.PlateTitle)
		local plate = Art.PlateTitle(kitOn)
		if not plate then
			StyleText(header.text, HeaderSize())
			if kitOn and Kit and Kit.TitleFont then
				pcall(Kit.TitleFont, Kit, header.text, true, true)   -- (its size is Header Text Size's)
			end
		end
		-- (0.24.0) the chat's look: "Objectives" at the left as the whisper window's title
		-- (placed with its words on it: a title in the row's middle goes by how wide they are)
		header.text:SetText(rawget(_G, "OBJECTIVES_TRACKER_LABEL") or "Objectives")
		Art.PlaceTitle(header.text, plate and Art.titleDrop or nil)
		-- (2.1.117) in the Book's frame the title lies on its plate: the palette's gold, not the ink
		local booked = kitOn and Art.Book(kitOn)
		Art.Heading(header.text, Art.Paper() and not booked, plate and booked)
	end
	-- the fold at the right, Nearest First's arrow beside it (in the Book's frame the drawing's round buttons: clear
	-- of the frame's brass cap, a coin's width and its room apart)
	local coins = kitOn and kitOn.booked
	local between = coins and -(Art.BOOK.between + 2) or -6
	if header and header.toggle then
		AtEdge(header.toggle, header, coins and -Art.BOOK.edge or -(INSET - 4))
		header.toggle.Refresh()
	end
	if header and header.nearest then
		if header.toggle then
			header.nearest:ClearAllPoints()
			header.nearest:SetPoint("RIGHT", header.toggle, "LEFT", between, 0)
		else
			AtEdge(header.nearest, header, 4, true)
		end
		Near.RefreshToggle()
		-- (2.1.50) Nearest Turn In's check mark left of the arrow
		if header.turnIn then
			header.turnIn:ClearAllPoints()
			header.turnIn:SetPoint("RIGHT", header.nearest, "LEFT", between, 0)
			Near.RefreshTurnIn()
		end
	end
end

--------------------------------------------------------------------------------
-- Quest items: one secure button, laid over the item under the mouse
--------------------------------------------------------------------------------

local itemOverlay
-- (2.1.101) a fight's quest items held still: Hold.Begin / Order / Check / End, below the rebuild
local Hold = { on = false, buttons = {}, n = 0, order = nil, MAX = 10 }

local function DetachOverlay()
	if itemOverlay and not InCombatLockdown() then
		Art.ItemLit(itemOverlay.over, false)
		itemOverlay:ClearAllPoints()
		itemOverlay:Hide()
		itemOverlay.over = nil
	end
end

local function AttachOverlay(button)
	if InCombatLockdown() or not button.itemLink then
		return
	end
	if not itemOverlay then
		itemOverlay = CreateFrame("Button", "MelloUIQuestTrackerItem", UIParent, "SecureActionButtonTemplate")
		itemOverlay:SetAttribute("type", "item")
		itemOverlay:RegisterForClicks("AnyUp", "AnyDown")
		Perf.SetScript(itemOverlay, "OnLeave", function(self)
			GameTooltip:Hide()
			Art.ItemLit(self.over, false)
			if not self:IsMouseOver() then
				DetachOverlay()
			end
		end)
		Perf.SetScript(itemOverlay, "OnEnter", function(self)
			-- (the item's hover look: this button takes the mouse over it out of a fight)
			Art.ItemLit(self.over, true)
			if self.over and self.over.itemLink then
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				pcall(GameTooltip.SetHyperlink, GameTooltip, self.over.itemLink)
				GameTooltip:Show()
			end
		end)
		itemOverlay:EnableMouseWheel(true)
		Perf.SetScript(itemOverlay, "OnMouseWheel", function(_, delta)
			Scroll(delta)
		end)
	end
	itemOverlay:SetAttribute("item", button.itemLink)
	itemOverlay:SetFrameStrata(button:GetFrameStrata())
	itemOverlay:SetFrameLevel(button:GetFrameLevel() + 5)
	itemOverlay:ClearAllPoints()
	itemOverlay:SetAllPoints(button)
	itemOverlay.over = button
	itemOverlay:Show()
end

-- a fight is starting: the secure button leaves the list while it still can
-- (PLAYER_REGEN_DISABLED comes before the lockdown), so nothing secure hangs
-- on the list while it scrolls in combat
-- (2.1.101) and every quest item in view gets a secure button of its own for the fight (Hold), given back at its end
combatWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
Perf.SetScript(combatWatcher, "OnEvent", function(self, event)
	if event == "PLAYER_REGEN_DISABLED" then
		DetachOverlay()
		Hold.Begin()
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
	elseif event == "PLAYER_REGEN_ENABLED" then
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		Hold.End()
		if pendingGame ~= nil then
			SetGameTracker(pendingGame)
		end
	end
end)

--------------------------------------------------------------------------------
-- A quest's block: its title, its objectives, its item
--------------------------------------------------------------------------------

local function OpenRecipe(recipeID)
	-- next frame, out of this click's execution
	C_Timer.After(0, function()
		if C_TradeSkillUI and C_TradeSkillUI.OpenRecipe then
			pcall(C_TradeSkillUI.OpenRecipe, recipeID)
		end
	end)
end

-- The quest Route's own map pin follows for now (Route:PinnedQuest: a
-- needed item's source, or the dock on the way to another continent): the
-- game tracks the pin then, not the quest, and the quest is still the one
-- followed. nil for none, or Route off.
local function RoutePinned()
	local R = MelloUI:GetModule("Route")
	if not (R and R.isEnabled and type(R.PinnedQuest) == "function") then
		return nil
	end
	local ok, id = pcall(R.PinnedQuest, R)
	return ok and MelloUI.Safe.Number(id) or nil
end

-- (0.24.0) The clicks as the game's tracker has them (the user, 2026-10-15: "our custom clicks are actually making
-- us loose some of the default functionality, we should be navigating to a quest just by clicking the icon, and stop
-- navigation by deselecting it again"; Blizzard_QuestObjectiveTracker.lua's OnBlockHeaderClick, POIButton.lua's
-- OnClick): a quest's mark follows it or lets it go; its title and lines open it on the map, a Shift-click links it
-- into the chat line being typed (else stops watching it), a right-click opens the game's menu for a quest. The
-- game's own functions and words where it has them (rawget: a client without one goes without that part). One
-- table: the file's locals. (0.25.0) Shared as MelloUI.QuestActs: the map's quest log (MelloUI_Map/MapQuestLog.lua)
-- follows, shares, abandons and watches through these same ones (one system per job).
local Act = {}
MelloUI.QuestActs = Act

-- a game string, or ours where the client has none
function Act.Text(name, fallback)
	local v = rawget(_G, name)
	return type(v) == "string" and v or fallback
end

-- the game's modified click (its key bindings: Shift by default), Shift where the client has none
function Act.Modified(action)
	local fn = rawget(_G, "IsModifiedClick")
	if type(fn) == "function" then
		local ok, yes = pcall(fn, action)
		return ok and yes and true or false
	end
	return IsShiftKeyDown() and true or false
end

-- the quest linked into the chat line being typed (the game's chat-link click); true when it was
function Act.Link(id)
	local util = rawget(_G, "ChatFrameUtil")
	if not (type(util) == "table" and util.TryInsertQuestLinkForQuestID and Act.Modified("CHATLINK")) then
		return false
	end
	local ok, done = pcall(util.TryInsertQuestLinkForQuestID, id)
	return ok and done and true or false
end

-- a link put in the chat: into the line being typed, else a new line opened with it (the map's pin too: one way)
function Act.InsertLink(link)
	local util = rawget(_G, "ChatFrameUtil")
	if type(util) ~= "table" or type(link) ~= "string" then
		return false
	end
	local okI, done = pcall(util.InsertLink, link)
	if not (okI and done) and util.OpenChat then
		pcall(util.OpenChat, link)
	end
	return true
end

-- the quest's link put in the chat (the menu's)
function Act.LinkInChat(id)
	local getLink = rawget(_G, "GetQuestLink")
	if type(getLink) ~= "function" then
		return
	end
	local ok, link = pcall(getLink, id)
	link = ok and Plain(link) or nil
	if type(link) == "string" then
		Act.InsertLink(link)
	end
end

function Act.Unwatch(id)
	if C_QuestLog and C_QuestLog.RemoveQuestWatch then
		pcall(C_QuestLog.RemoveQuestWatch, id)
	end
end

-- (0.25.0, the map's quest log) the quest in the tracker (the game's watch list); watched or let go
function Act.Watched(id)
	if not (C_QuestLog and C_QuestLog.GetQuestWatchType) then
		return false
	end
	local ok, kind = pcall(C_QuestLog.GetQuestWatchType, id)
	return ok and Plain(kind) ~= nil
end

function Act.Watch(id, on)
	if not on then
		Act.Unwatch(id)
	elseif C_QuestLog and C_QuestLog.AddQuestWatch then
		pcall(C_QuestLog.AddQuestWatch, id)
	end
end

-- the quest followed now (the game's super-track, or Route's own pin for it
-- while that holds the game's tracking), and Route's pinned quest; asked at
-- the click, never the last rebuild's
function Act.Followed()
	local current = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID()
	current = Plain(current)
	local pinned = RoutePinned()
	if (current == nil or current == 0) and pinned then
		current = pinned
	end
	return current, pinned
end

-- follow the quest (the game's super-track: its way shown), or let it go when it is followed already
function Act.Follow(id)
	if not (C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID) then
		return
	end
	-- followed through Route's pin: letting go lets go of that too, or Route
	-- would go on following the quest through it
	local current, pinned = Act.Followed()
	local want = (current == id) and 0 or id
	if want == 0 and pinned == id then
		local R = MelloUI:GetModule("Route")
		pcall(R.Clear, R)
	end
	if securecallfunction then
		securecallfunction(C_SuperTrack.SetSuperTrackedQuestID, want)
	else
		pcall(C_SuperTrack.SetSuperTrackedQuestID, want)
	end
end

-- a quest that hands itself in, done (the game shows its completion instead of the map)
function Act.AutoComplete(id)
	local Q = C_QuestLog
	local index = Q and Q.GetLogIndexForQuestID and Plain(Q.GetLogIndexForQuestID(id))
	local info = index and Q.GetInfo and Q.GetInfo(index)
	return (type(info) == "table" and Plain(info.isAutoComplete) == true and Q.IsComplete
		and Plain(Q.IsComplete(id)) == true) and true or false
end

-- The quest opened (how: nil a click -- a quest that hands itself in its
-- completion, else the map; "map"; "log" its details in the quest log), the
-- next frame, out of this click's run. (0.15.0) Never in the Gamepad UI: the
-- map opened from MelloUI code runs the Gamepad UI's frame manager in
-- MelloUI's run and blocks its bindings (the Gamepad UI freeze); the player
-- opens the map there. (0.25.0) While MelloUI's map is on (MelloUI_Map: the game's map and quest log keys open
-- it), the quest's page in its quest log instead; a quest that hands itself in keeps the game's completion. (2.1.116)
-- While the Oldschool book stands in (MelloUI_Book: Book.OpenQuest), a click and "log" open its Quest Log's letter.
Act.GAMEPAD = "Quest Tracker: in the Gamepad UI, open your map to see this quest's details."
function Act.Open(id, how)
	if MelloUI.Safe.GamepadUI() then
		MelloUI:Print(Act.GAMEPAD)
		return
	end
	C_Timer.After(0, function()
		-- (the Gamepad UI asked again: turned on since the click)
		if MelloUI.Safe.GamepadUI() then
			return
		end
		-- (2.1.116, the book's Quest Log: MelloUI_Book) while the Oldschool book stands in for the quest log, a
		-- click and "Open in Quest Log" open the quest's letter in it; "Show on Map" stays the map's, and a quest that
		-- hands itself in keeps the game's completion
		local book = rawget(MelloUI, "Book")
		if type(book) == "table" and type(book.OpenQuest) == "function" and how ~= "map"
			and not (how == nil and Act.AutoComplete(id)) then
			local ok, taken = pcall(book.OpenQuest, id)
			if not ok then
				geterrorhandler()(taken)
			end
			if ok and taken then
				return
			end
		end
		local map = MelloUI:GetModule("Map")
		if map and map.isEnabled and map.OpenQuest and not (how == nil and Act.AutoComplete(id)) then
			-- (2.1.114; the user, 2026-12-03: a quest opened from the tracker "opens the MelloUI Map and Quest Log,
			-- aswell as the Normal Default Map with a Spoken Attachment to it, that should not be the case")
			-- MelloUI's map is the map while it is on: once it shows -- the quest's page, its log's list for a
			-- quest it has no page for, or what it got to before an error of its own -- the game's never opens
			-- beside it. That error is told (the game's handler), no longer swallowed. The game's own only when
			-- MelloUI's did not open.
			local ok, taken = pcall(map.OpenQuest, map, id)
			if not ok then
				geterrorhandler()(taken)
				local win = map.Window and map:Window()
				local f = type(win) == "table" and win.frame
				taken = f and f:IsShown() and true or false
			end
			if taken then
				return
			end
		end
		if how == "log" then
			local util = rawget(_G, "QuestUtil")
			if type(util) == "table" and type(util.OpenQuestDetails) == "function" and pcall(util.OpenQuestDetails, id) then
				return
			end
		elseif how == nil and Act.AutoComplete(id) then
			local show = rawget(_G, "ShowQuestComplete")
			if type(show) == "function" and pcall(show, id) then
				return
			end
		end
		if QuestMapFrame_OpenToQuestDetails then
			pcall(QuestMapFrame_OpenToQuestDetails, id)
		end
	end)
end

-- shared with the group: the game's push, for a quest it can share while in a group
function Act.Shareable(id)
	local Q = C_QuestLog
	if not (Q and Q.IsPushableQuest and IsInGroup and IsInGroup()) then
		return false
	end
	local ok, yes = pcall(Q.IsPushableQuest, id)
	return ok and Plain(yes) == true
end

function Act.Share(id)
	local push = rawget(_G, "QuestLogPushQuest")
	local index = C_QuestLog.GetLogIndexForQuestID and Plain(C_QuestLog.GetLogIndexForQuestID(id))
	if type(push) == "function" and index then
		pcall(push, index)
	end
end

function Act.CanAbandon(id)
	local Q = C_QuestLog
	if not (Q and Q.CanAbandonQuest and Q.SetSelectedQuest and Q.SetAbandonQuest and Q.AbandonQuest) then
		return false
	end
	local ok, yes = pcall(Q.CanAbandonQuest, id)
	return ok and Plain(yes) == true
end

-- the quest set to be abandoned, as the game's quest log sets it (selected,
-- then marked); returns the selection it had, to put back
function Act.Pick(id)
	local Q = C_QuestLog
	local was = Q.GetSelectedQuest and Plain(Q.GetSelectedQuest()) or nil
	pcall(Q.SetSelectedQuest, id)
	pcall(Q.SetAbandonQuest)
	return was
end

-- Abandon, asked first with MelloUI's question (no StaticPopup: the game's
-- ABANDON_QUEST question, in its words), naming the items it destroys as the
-- game's does
function Act.Abandon(id)
	local Q = C_QuestLog
	if not Act.CanAbandon(id) then
		return
	end
	local was = Act.Pick(id)
	local names = {}
	if Q.GetAbandonQuestItems then
		local ok, items = pcall(Q.GetAbandonQuestItems)
		for _, itemID in ipairs(ok and type(items) == "table" and items or {}) do
			local name = C_Item and C_Item.GetItemNameByID and Plain(C_Item.GetItemNameByID(itemID))
			if type(name) == "string" then
				names[#names + 1] = name
			end
		end
	end
	if was ~= nil then
		pcall(Q.SetSelectedQuest, was)
	end
	local title = Plain(Q.GetTitleForQuestID and Q.GetTitleForQuestID(id)) or ""
	local ok, text
	if #names > 0 then
		ok, text = pcall(string.format, Act.Text("ABANDON_QUEST_CONFIRM_WITH_ITEMS",
			"Abandon \"%s\"? These items will be destroyed: %s"), title, table.concat(names, ", "))
	else
		ok, text = pcall(string.format, Act.Text("ABANDON_QUEST_CONFIRM", "Abandon \"%s\"?"), title)
	end
	-- its yes in the game's words for the deed (ABANDON_QUEST, as the game's own quest menu), never the short
	-- ABANDON_QUEST_ABBREV: German's is "Abbrechen", the word for Cancel too, and both buttons read the same
	MelloUI:Confirm({
		text = ok and text or title,
		accept = Act.Text("ABANDON_QUEST", "Abandon Quest"),
		onAccept = function()
			local before = Act.Pick(id)
			pcall(Q.AbandonQuest)
			if before ~= nil then
				pcall(Q.SetSelectedQuest, before)
			end
		end,
	})
end

-- The game's menu for a quest (its tracker's: follow, the quest log, the
-- map, stop tracking, share, abandon), and Link in Chat (the game's
-- Gamepad UI line) for linking without Shift. Not in the Gamepad UI (as the
-- map: Act.Open).
function Act.Menu(block, id)
	if MelloUI.Safe.GamepadUI() then
		MelloUI:Print(Act.GAMEPAD)
		return
	end
	local menu = rawget(_G, "MenuUtil")
	if not (type(menu) == "table" and menu.CreateContextMenu) then
		Act.Open(id, "map")
		return
	end
	menu.CreateContextMenu(block, function(_, root)
		local title = C_QuestLog.GetTitleForQuestID and Plain(C_QuestLog.GetTitleForQuestID(id))
		if type(title) == "string" then
			root:CreateTitle(title)
		end
		root:CreateButton(Act.Followed() == id and Act.Text("STOP_SUPER_TRACK_QUEST", "Stop Following")
			or Act.Text("SUPER_TRACK_QUEST", "Follow"), function()
			Act.Follow(id)
		end)
		root:CreateButton(Act.Text("OBJECTIVES_VIEW_IN_QUESTLOG", "Open in Quest Log"), function()
			Act.Open(id, "log")
		end)
		root:CreateButton(Act.Text("OBJECTIVES_SHOW_QUEST_MAP", "Show on Map"), function()
			Act.Open(id, "map")
		end)
		root:CreateButton(Act.Text("OBJECTIVES_STOP_TRACKING", "Stop Tracking"), function()
			Act.Unwatch(id)
		end)
		if Act.Shareable(id) then
			root:CreateButton(Act.Text("SHARE_QUEST", "Share Quest"), function()
				Act.Share(id)
			end)
		end
		root:CreateButton(Act.Text("SHARE_IN_CHAT", "Link in Chat"), function()
			Act.LinkInChat(id)
		end)
		-- (2.1.96; the user: "can we add full integration with Spoken addon?") Spoken's recording of the quest, where it
		-- has one (Core/Spoken.lua): played, or stopped while it plays
		local SP = rawget(MelloUI, "Spoken")
		if SP and SP.Story("quest", id) then
			root:CreateButton(Tr(SP.Playing("quest", id) and "Stop Voice-Over" or "Play Voice-Over"), function()
				SP.Toggle("quest", id)
			end)
		end
		if Act.CanAbandon(id) then
			-- the game's own quest menu's words (ABANDON_QUEST: German "Quest abbrechen"; the short one reads Cancel)
			root:CreateButton(Act.Text("ABANDON_QUEST", "Abandon Quest"), function()
				Act.Abandon(id)
			end)
		end
	end)
end

-- the quest's mark (the kit's round rim): follow it, or let it go when it is
-- followed (as the game's map button: a click on the selected one stops it);
-- not followed, a chat-link click links it and a Shift-click stops watching
-- it, as on the game's
function Act.MarkClick(block, button)
	local id = block and block.questID
	if not id then
		return
	end
	if button == "RightButton" then
		Act.Menu(block, id)
		return
	end
	if Act.Followed() ~= id then
		if Act.Link(id) then
			return
		end
		if Act.Modified("QUESTWATCHTOGGLE") then
			Act.Unwatch(id)
			return
		end
	end
	Act.Follow(id)
end

-- a guide step's goal line under the pointer whose quest is in the log: its index and the quest (block.guideQuest,
-- FillGuideBlock); nil for a line with no quest or one not picked up yet
function Act.GuideLine(block)
	local Q = C_QuestLog
	if not (block.guideQuest and Q and Q.GetLogIndexForQuestID) then
		return nil
	end
	-- (its title under the pointer: the first goal line, top to bottom, not done and whose quest is in the log)
	local t = block.title
	if t and t:IsVisible() and t:IsMouseOver() then
		local done = block.guideDone or {}
		for i = 1, (block.lines and #block.lines or 0) do
			local id = block.guideQuest[i]
			if id and not done[i] then
				local ok, index = pcall(Q.GetLogIndexForQuestID, id)
				if ok and Plain(index) then
					return i, id, t
				end
			end
		end
		return nil
	end
	for i, id in pairs(block.guideQuest) do
		local fs = block.lines and block.lines[i]
		if fs and fs:IsVisible() and fs:IsMouseOver() then
			local ok, index = pcall(Q.GetLogIndexForQuestID, id)
			if ok and Plain(index) then
				return i, id, fs
			end
			return nil
		end
	end
	return nil
end

-- a click on a guide's goal line: its quest followed as its mark's click does, never let go from here (a click on
-- the followed one keeps it); remembered so the next step lets it go only if it is still this one (GUIDE's "guide");
-- its block shown and its title lit after the rebuild (Act.Reveal, set by the Rebuild's part)
function Act.FocusFromGuide(id)
	if Act.Followed() ~= id then
		Act.Follow(id)
	end
	Act.guideFocus = id
	if type(Act.Reveal) == "function" then
		pcall(Act.Reveal, id)
	end
end

local function OnBlockClick(block, button)
	if block.guideClick and block.overLink then
		return   -- (a click on one of its links: the link's, GuideLinkClick)
	end
	if block.guideClick then
		if button ~= "RightButton" then
			local _, id = Act.GuideLine(block)
			if id then
				Act.FocusFromGuide(id)
				return
			end
		end
		-- (the user, 2026-10-18: the World Marker missing, "click on that current step and re-check the pin";
		-- "a way to remove the waypoint, by right clicking on the step")
		pcall(button == "RightButton" and block.guideRight or block.guideClick)
		return
	end
	if block.recipeID then
		if IsShiftKeyDown() and button ~= "RightButton" then
			if C_TradeSkillUI and C_TradeSkillUI.SetRecipeTracked then
				pcall(C_TradeSkillUI.SetRecipeTracked, block.recipeID, false, block.recraft and true or false)
			end
		else
			OpenRecipe(block.recipeID)
		end
		return
	end
	local id = block.questID
	if not id then
		return
	end
	if button == "RightButton" then
		Act.Menu(block, id)
	elseif Act.Link(id) then
		return
	elseif Act.Modified("QUESTWATCHTOGGLE") then
		Act.Unwatch(id)
	else
		Act.Open(id)
	end
end

-- the hover look: the whisper window's (the person under the pointer
-- washed, the open one more: Act.Washed)
function Act.Lit(block, on)
	if (not block.isFollowed or block.medalOn) and block.fill then
		block.fill:SetAlpha(0.35)
		block.fill:SetShown(on)
	end
end

-- the followed quest washed and marked at its left, as the whisper window's
-- open person
function Act.Washed(block, followed)
	block.isFollowed = followed and true or false
	if block.fill then
		-- (in the Book's frame the followed quest is told by its medallion's lit ring: no wash on the paper)
		local wash = block.isFollowed and not block.medalOn
		block.fill:SetAlpha(0.6)
		block.fill:SetShown(wash)
		block.edge:SetShown(wash)
	end
end

Act.HINT = {
	block = "Click: show it on the map  -  Shift-click: stop watching (while typing: link it)  -  Right-click: more",
	mark = "Click: follow it, the way shown  -  Click again: stop following  -  Right-click: more",
	-- (the Gamepad UI: no map, no menu from here -- Act.Open)
	blockPad = "Shift-click: stop watching",
	markPad = "Click: follow it  -  Click again: stop following",
}

-- `onMark`: under the quest's mark (its own hint: following)
local function OnBlockEnter(block, onMark)
	if block.guideClick then
		-- (a guide's step: a click marks it on the map again -- GUIDE, below)
		-- (a goal line whose quest is in the log: lit, its quest's tooltip, and what its click does)
		local _, id, fs = Act.GuideLine(block)
		GameTooltip:SetOwner(block, "ANCHOR_LEFT")
		-- (the same quest tooltip a quest's own block shows -- below)
		if not (id and pcall(GameTooltip.SetHyperlink, GameTooltip, "quest:" .. id)) then
			GameTooltip:SetText(block.title:GetText() or "")
		end
		local c = MelloUI.Look.TipPalette().text
		block.guideHover = fs   -- (the line or the title lit: the same goal's index on both)
		local hi = block.guideHi
		local hint
		if id then
			if not hi then
				-- (the block's own hover wash, on the one line: the palette's hover through the widget set)
				hi = MelloUI.Widgets.Solid(fs:GetParent(), "BACKGROUND", "hover", 0.6)
				hi:SetAlpha(0.35)
				block.guideHi = hi
			end
			hi:ClearAllPoints()
			hi:SetPoint("TOPLEFT", fs, "TOPLEFT", -2, 1)
			hi:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 2, -1)
			hi:Show()
			-- (what this click does here, not the step's own click: one click, one line)
			local okT, title = pcall(C_QuestLog.GetTitleForQuestID, id)
			title = okT and Plain(title) or nil
			local ok, text = pcall(string.format, Tr("Click: focus %s"), type(title) == "string" and title or "")
			hint = ok and (text .. "  -  " .. Tr("Right-click: remove its mark")) or nil
		elseif hi then
			hi:Hide()
		end
		-- (2.1.117: what a click does leans -- W.TipHint)
		MelloUI.Widgets.TipHint(GameTooltip, hint or Tr("Click: mark this step on the map again  -  Right-click: remove its mark"),
			c[1], c[2], c[3], true)
		GameTooltip:Show()
		Act.Lit(block, true)
		return
	end
	if block.recipeID then
		GameTooltip:SetOwner(block, "ANCHOR_LEFT")
		local link
		if C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink then
			local ok, l = pcall(C_TradeSkillUI.GetRecipeLink, block.recipeID)
			link = ok and Plain(l) or nil
		end
		if not (link and pcall(GameTooltip.SetHyperlink, GameTooltip, link)) then
			GameTooltip:SetText(block.title:GetText() or "")
		end
		local c = MelloUI.Look.TipPalette().text   -- (a hint: small text is never mutedText)
		MelloUI.Widgets.TipHint(GameTooltip, Tr("Click: open the recipe  -  Shift-click: stop tracking"), c[1], c[2], c[3], true)
		GameTooltip:Show()
		Act.Lit(block, true)
		return
	end
	if not block.questID then
		return
	end
	GameTooltip:SetOwner(block, "ANCHOR_LEFT")
	if not pcall(GameTooltip.SetHyperlink, GameTooltip, "quest:" .. block.questID) then
		GameTooltip:SetText(block.title:GetText() or "")
	end
	local c = MelloUI.Look.TipPalette().text
	-- its difficulty in words (the gem's colour on the paper: 0.24.0, the five pips' words before)
	local QI = MelloUI.QuestInk
	local name = block.tier and QI and QI.TIER_NAME and QI.TIER_NAME[block.tier]
	if name then
		-- (the line and the tier's name in the language in use)
		GameTooltip:AddLine(Tr("Difficulty: %s"):format(Tr(name)), c[1], c[2], c[3], true)
	end
	local pad = MelloUI.Safe.GamepadUI()
	local hint = onMark and (pad and Act.HINT.markPad or Act.HINT.mark) or (pad and Act.HINT.blockPad or Act.HINT.block)
	MelloUI.Widgets.TipHint(GameTooltip, Tr(hint), c[1], c[2], c[3], true)
	GameTooltip:Show()
	Act.Lit(block, true)
end

local function OnBlockLeave(block)
	GameTooltip:Hide()
	block.guideHover = nil
	if block.guideHi then
		block.guideHi:Hide()
	end
	Act.Lit(block, false)
end

-- (0.24.0) a quest's mark in the chat's look, made at its block's first quest, its scripts shared by every mark.
-- (0.25.0, the user's pick: MelloUI's icon set) a round button of the set, whole (W.RoundIcon shows a ringed icon
-- with its own disc and ring): the hand-in once done, the to-do while under way, and the followed quest Route's
-- destination flag -- red with the beads, cream with the line or dashes, as Route draws it (it was the kit's rim
-- on a dark disc with the game's map-button glyph, and a thin ring round the followed one)
Act.MARK_ICON = { done = "track_handin", open = "track_todo", red = "goal_red", cream = "goal_cream" }

function Act.MarkIcon(complete, followed)
	local key
	if followed then
		local R = MelloUI.Route
		local look = type(R) == "table" and R.TrailLook and R.TrailLook() or nil
		key = (look == nil or look == "beads") and "red" or "cream"
	else
		key = complete and "done" or "open"
	end
	local paths = Act.markPaths
	if not paths then
		paths = {}
		for k, name in pairs(Act.MARK_ICON) do
			paths[k] = MelloUI.Widgets.IconPath(name)
		end
		Act.markPaths = paths
	end
	return paths[key]
end
-- (2.1.39; the user's pick A of questie_focus_sketch, 2026-11-10: "A, our marks") Questie's tracker's focus buttons
-- wear these same marks (Core/QuestieLook.lua): one look for a quest's mark, whichever tracker shows it
M.MarkIcon = Act.MarkIcon
Act.OnMarkClick = Perf.Shared("OnClick on a Quest Tracker mark", function(m, button)
	Act.MarkClick(m.block, button)
end, "script")
Act.OnMarkEnter = Perf.Shared("OnEnter on a Quest Tracker mark", function(m)
	OnBlockEnter(m.block, true)
end, "script")
Act.OnMarkLeave = Perf.Shared("OnLeave on a Quest Tracker mark", function(m)
	OnBlockLeave(m.block)
end, "script")
Act.OnMarkWheel = Perf.Shared("OnMouseWheel on a Quest Tracker mark", function(_, delta)
	Scroll(delta)
end, "script")

function Act.Mark(block)
	local m = block.mark
	if m then
		return m
	end
	local W = MelloUI.Widgets
	if not (type(W) == "table" and W.RoundIcon and W.IconPath) then
		return nil
	end
	m = W.RoundIcon(block, MARK_SIZE)
	m.block = block
	Perf.SetScript(m, "OnClick", Act.OnMarkClick)
	Perf.SetScript(m, "OnEnter", Act.OnMarkEnter)
	Perf.SetScript(m, "OnLeave", Act.OnMarkLeave)
	m:EnableMouseWheel(true)
	Perf.SetScript(m, "OnMouseWheel", Act.OnMarkWheel)
	block.mark = m
	-- (a new part of a block: the Fader hooks it for On Mouseover, as NewBlock's)
	local fader = MelloUI.Fader
	if type(fader) == "table" and fader.Rehook then
		fader:Rehook()
	end
	return m
end

-- (2.1.117; the user, 2026-12-07: "And i want those concepts to be like that in the game") In the Book's frame a
-- quest's mark is the drawing's medallion: the Book's dark stone in its brass ring (Kit.BookHud.Round's "medal"), the
-- quest's sign on it in the standard's inks for dark stone -- a gold "!" under way, a green "?" ready to hand in --
-- its ring lit for the quest Route follows and under the pointer; a short rule beside it down the block, and a rule
-- under the block towards the next quest (Act.Ruled). A button of its own in the mark's place, with the mark's
-- click, tooltip and wheel; the mark (the icon set's picture) hidden while it shows. Made at a block's first quest in
-- that frame. Returns the medallion, or nil where the frame is not laid: the mark as it was.
Act.SIGN = { [true] = { "?", "PositiveText" }, [false] = { "!", "WarningText" } }
Act.MEDAL_ICON = 0.6   -- (a painted glyph's share of its medallion)
Act.OnMedalEnter = Perf.Shared("OnEnter on a Quest Tracker medallion", function(m)
	m.lit = true
	m.ring:State(true, false)
	OnBlockEnter(m.block, true)
end, "script")
Act.OnMedalLeave = Perf.Shared("OnLeave on a Quest Tracker medallion", function(m)
	m.lit = nil
	m.ring:State(m.followed, false)
	OnBlockLeave(m.block)
end, "script")

function Act.MedalOff(block)
	block.medalOn = nil
	if block.medal then
		block.medal:Hide()
		block.medalBar.slot:Hide()
		block.medalRule.slot:Hide()
	end
end

-- One medallion's face, MelloUI's tracker's and Questie's dressed one's (Core/QuestieLook.lua asks M.MedalNew /
-- M.MedalSet: one look for a quest's mark, whichever tracker shows it). Its three states (the user, 2026-12-07: "what
-- we need is the active quest button, finished quest button, tracked quest button for navigation ... when i click on
-- the quest to track we used to have an icon indicating that the quest is being tracked, currently it does not
-- exist"): under way the gold "!", ready to hand in the green "?", and the quest Route follows its destination flag
-- on the lit ring -- red with the beads, cream with the line, as Route draws it and as the mark's picture was
-- (Act.MarkIcon) -- whatever its state.
function Act.MedalNew(parent)
	local BH = MelloUI.Kit.BookHud
	local m = CreateFrame("Button", nil, parent)
	m:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	m.ring = BH.Round(m, "medal", "ARTWORK", 0)
	m.sign = m:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
	m.sign:SetPoint("CENTER", m, "CENTER", 0, 0)
	m.flag = m:CreateTexture(nil, "OVERLAY")
	m.flag:SetPoint("CENTER", m, "CENTER", 0, 0)
	m.flag:Hide()
	return m
end

function Act.MedalSet(m, size, complete, followed)
	local Design, W = MelloUI.Design, MelloUI.Widgets
	m:SetSize(size, size)
	m.ring:Lay(m, size)
	m.followed = followed and true or false
	m.ring:State(m.followed or m.lit, false)
	-- (2.1.117; the user, 2026-12-08: "dont ever use icons that are not generated by ChatGPT") ChatGPT's painted glyph
	-- on the medallion, as made: the flag for the quest Route follows, the "?" ready to hand in, the "!" under way.
	-- MelloUI's own drawn flag and the face's "!" / "?" only where its sheet is not there
	local BH = MelloUI.Kit.BookHud
	local name = m.followed and "flag" or (complete and "question" or "exclaim")
	local wide = math.floor(size * Act.MEDAL_ICON + 0.5)
	if BH.Icon and ((m.iconName == name and m.iconSize == wide) or BH.Icon(m.flag, name, wide)) then
		if m.iconName ~= name or m.iconSize ~= wide then
			m.iconName, m.iconSize, m.flagSize = name, wide, nil
			m.flag:SetSize(wide, wide)
		end
		m.flag:Show()
		m.sign:Hide()
		return
	end
	m.iconName = nil
	if m.followed and type(W) == "table" and W.Glyph then
		local across = math.floor(size * 0.56 + 0.5)
		if m.flagSize ~= across then
			m.flagSize = across
			W.Glyph(m.flag, "flag")
			m.flag:SetSize(across, across)
		end
		local R = MelloUI.Route
		local look = type(R) == "table" and R.TrailLook and R.TrailLook() or nil
		local r, g, b = Design:Ink("DS", (look == nil or look == "beads") and "NegativeText" or "PrimaryText")
		if r then
			m.flag:SetVertexColor(r, g, b, 1)
		end
		m.flag:Show()
		m.sign:Hide()
		return
	end
	m.flag:Hide()
	m.sign:Show()
	local sign = Act.SIGN[complete and true or false]
	local across = math.floor(size * 0.58 + 0.5)
	if m.signSize ~= across then
		m.signSize = across
		MelloUI:SetFace(m.sign, (Design:Role("EngravedLabelLarge", sign[1])), across, "")
		m.sign:SetShadowOffset(0, 0)
	end
	local QI = MelloUI.QuestInk
	if QI then
		QI.Plain(m.sign)
		if QI.noInk then
			QI.noInk[m.sign] = true   -- (on the medallion's stone, not on the paper)
		end
	end
	m.sign:SetText(sign[1])
	local r, g, b = Design:Ink("DS", sign[2])
	if r then
		MelloUI.Look.Unpaint(m.sign)
		m.sign:SetTextColor(r, g, b, 1)
	end
end
M.MedalNew, M.MedalSet = Act.MedalNew, Act.MedalSet

function Act.Medal(block, complete, followed)
	if not Art.Drawn() then
		Act.MedalOff(block)
		return nil
	end
	local Kit = MelloUI.Kit
	local BH = Kit.BookHud
	local B = Art.BOOK
	local m = block.medal
	if not m then
		m = Act.MedalNew(block)
		m.block = block
		Perf.SetScript(m, "OnClick", Act.OnMarkClick)
		Perf.SetScript(m, "OnEnter", Act.OnMedalEnter)
		Perf.SetScript(m, "OnLeave", Act.OnMedalLeave)
		m:EnableMouseWheel(true)
		Perf.SetScript(m, "OnMouseWheel", Act.OnMarkWheel)
		block.medal = m
		-- the two rules: three textures each on the block, laid on a slot of their own (anchored by, never drawn)
		for _, key in ipairs({ "medalBar", "medalRule" }) do
			local g = BH.NewThree(block, "ARTWORK", 1)
			g.slot = CreateFrame("Frame", nil, block)
			g.slot:EnableMouse(false)
			for i = 1, 3 do
				g[i]:SetParent(g.slot)
				if Kit.RegisterTexture then
					Kit:RegisterTexture(g[i])   -- (Dark Mode's shade)
				end
			end
			block[key] = g
		end
		local fader = MelloUI.Fader
		if type(fader) == "table" and fader.Rehook then
			fader:Rehook()
		end
	end
	if block.mark then
		block.mark:Hide()
	end
	block.medalOn = true
	m:ClearAllPoints()
	m:SetPoint("TOPLEFT", block, "TOPLEFT", 0, 0)
	Act.MedalSet(m, B.medal, complete, followed)
	m:Show()
	return m
end

-- The medallion's rules for a block `h` units high: the short one beside the medallion, down the block; the long one
-- under it, in the middle of the room towards the next quest (`final`: none, the section ends here)
function Act.Ruled(block, h, final)
	local BH = MelloUI.Kit and MelloUI.Kit.BookHud
	if not (block.medalOn and block.medalBar and type(BH) == "table") then
		return
	end
	local B = Art.BOOK
	local side, rule = block.medalBar, block.medalRule
	side.slot:ClearAllPoints()
	side.slot:SetPoint("TOPLEFT", block, "TOPLEFT", B.barX, 0)
	side.slot:SetSize(B.bar, math.max(8, h))
	BH.LayThreeDown(side, "quest_bar", side.slot, B.bar)
	side.slot:Show()
	rule.slot:ClearAllPoints()
	rule.slot:SetPoint("LEFT", block, "BOTTOMLEFT", 0, -B.gap / 2)
	rule.slot:SetPoint("RIGHT", block, "BOTTOMRIGHT", 0, -B.gap / 2)
	rule.slot:SetHeight(B.rule)
	BH.LayThree(rule, "quest_rule", rule.slot, B.rule)
	rule.slot:SetShown(not final)
end

local function NewBlock()
	local block = table.remove(freeBlocks)
	if block then
		return block
	end
	block = CreateFrame("Button", nil, content)
	-- (a new block: the Fader hooks it for On Mouseover -- 0.21.0, the user: the tracker "does not reappear when im
	-- mousing over it", its quest blocks made after the Fader's hooks)
	local fader = MelloUI.Fader
	if type(fader) == "table" and fader.Rehook then
		fader:Rehook()
	end
	block:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	Perf.SetScript(block, "OnClick", OnBlockClick)
	Perf.SetScript(block, "OnEnter", OnBlockEnter)
	Perf.SetScript(block, "OnLeave", OnBlockLeave)
	block:EnableMouseWheel(true)
	Perf.SetScript(block, "OnMouseWheel", function(_, delta) Scroll(delta) end)
	-- (0.24.0) the chat's look: the whisper window's person row -- the
	-- palette's hover washed under the pointer, more on the followed quest,
	-- with the selected gold at its left (Act.Lit, Act.Washed)
	local W = MelloUI.Widgets
	if type(W) == "table" and W.Solid then
		block.fill = W.Solid(block, "BACKGROUND", "hover", 0.6)
		block.fill:SetPoint("TOPLEFT", block, "TOPLEFT", 0, 3)
		block.fill:SetPoint("BOTTOMRIGHT", block, "BOTTOMRIGHT", 0, -3)
		block.fill:Hide()
		block.edge = W.Solid(block, "ARTWORK", "selectedTrim")
		block.edge:SetWidth(2)
		block.edge:SetPoint("TOPLEFT", block.fill, "TOPLEFT", 0, 0)
		block.edge:SetPoint("BOTTOMLEFT", block.fill, "BOTTOMLEFT", 0, 0)
		block.edge:Hide()
	end
	block.title = block:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
	block.title:SetJustifyH("LEFT")
	block.title:SetWordWrap(true)
	block.lines = {}
	-- the quest's item: its whole picture on its tray (Art.ItemTray, made at
	-- its first show), the secure button laid over it out of a fight
	local item = CreateFrame("Button", nil, block)
	item:SetSize(ITEM_SIZE, ITEM_SIZE)
	item.icon = item:CreateTexture(nil, "ARTWORK")
	item.icon:SetAllPoints(item)
	item.cooldown = CreateFrame("Cooldown", nil, item, "CooldownFrameTemplate")
	item.cooldown:SetAllPoints(item)
	Perf.SetScript(item, "OnEnter", function(self)
		Art.ItemLit(self, true)
		AttachOverlay(self)
		if InCombatLockdown() then
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			pcall(GameTooltip.SetHyperlink, GameTooltip, self.itemLink)
			local c = MelloUI.Look.TipPalette().text
			MelloUI.Widgets.TipHint(GameTooltip, Tr("Out of combat, a click uses it."), c[1], c[2], c[3], true)
			GameTooltip:Show()
		end
	end)
	Perf.SetScript(item, "OnLeave", function(self)
		GameTooltip:Hide()
		-- (out of a fight the secure button laid over it takes the mouse: its own OnLeave says when the pointer goes)
		if not (itemOverlay and itemOverlay.over == self and itemOverlay:IsShown()) then
			Art.ItemLit(self, false)
		end
	end)
	item:EnableMouseWheel(true)
	Perf.SetScript(item, "OnMouseWheel", function(_, delta) Scroll(delta) end)
	block.item = item
	return block
end

local function ReleaseBlock(block)
	block:Hide()
	block:ClearAllPoints()
	Art.ItemLit(block.item, false)
	block.questID, block.recipeID, block.recraft = nil, nil, nil
	for _, b in ipairs(block.boxes or {}) do
		b:Hide()   -- (a guide's tick boxes: another block's lines next)
		b.line = nil
	end
	block.guideClick, block.guideRight = nil, nil
	-- (2.1.63) a guide step's heading and note: the next job of this block may be a quest's
	if block.guideHead then
		block.guideHead:Hide()
	end
	if block.guideNote then
		block.guideNote:Hide()
		block.guideRule:Hide()
	end
	if block.linkLayer then
		-- (a guide's link layer: mouse and links off, the block's own clicks its own again -- the next lines may be a
		-- quest's; GuideLayer turns them on for a guide)
		block.linkLayer:EnableMouse(false)
		pcall(block.linkLayer.SetHyperlinksEnabled, block.linkLayer, false)
		block.overLink = nil
	end
	if itemOverlay and itemOverlay.over == block.item then
		DetachOverlay()
	end
	freeBlocks[#freeBlocks + 1] = block
end
Motion.Release = ReleaseBlock   -- (1.2.0: a fold's end, Motion.FoldDone, above)

-- On the parchment sheet the text is dark ink and a quest's difficulty is
-- its gem before its title (QuestInk; user, 2026-09-23 -- five pips at its
-- right until 0.24.0, the chat's class gem since)
local function Inked()
	return Art.Paper()
end

-- A line's colour on parchment: done or greyed lines faded, the rest ink
local function InkLine(fs, ink, r)
	local QI = MelloUI.QuestInk
	if not QI then
		return
	end
	if ink then
		QI.Ink(fs, (r and r < 0.8) and "faded" or "text")
	else
		QI.Plain(fs)
	end
end

-- A line's colour on the stone look (user, 2026-09-24: the eye strain rule,
-- WINDOW-RULES 2e -- text on the dark panel in the palette's colours): the
-- plain white of a line to do becomes the palette's text, the gold of a
-- recipe's name its gold; a done line's grey and a quest title's difficulty
-- colour keep their meaning. On parchment the ink colours it.
local function StoneColour(block, r, g, b)
	if block.ink then
		return r, g, b
	end
	local P = MelloUI.Look.Palette(nil, true)   -- (text: never dimmed by Dark Mode)
	if r == 1 and g == 0.82 and b == 0 then
		return P.selectedTrim[1], P.selectedTrim[2], P.selectedTrim[3]
	elseif r == g and g == b and r >= 0.8 then
		return P.text[1], P.text[2], P.text[3]
	end
	return r, g, b
end

--------------------------------------------------------------------------------
-- Nearest first (0.14.0; user, 2026-09-26: "Nearest-first is on by default,
-- with the followed quest staying on top; there is a toggle on the tracker
-- plate"): the watched quests in order of how far they are, each with its
-- distance beside its name, and a quest ready to turn in says who takes it
-- and where. Every place is Route's (one system per job):
--   Route:Where() -> cont, x, y      the player's place in Route's yards
--   'where' (cont, x, y) on the bus  fired from Route's own tick, only while
--                                    someone wants it (Route:WantWhere) and
--                                    only after the player moved: this has
--                                    no ticker and no OnUpdate of its own
--   Route:WorldYards(wc, wx, wy)     a turn-in's world position in yards
--   Route:ObjectivePlaces(questID)   its open objectives' places, a flat
--                                    { cont, x, y, ... } and how many; only
--                                    while Route's objective data is loaded
--                                    (the tracker never loads it)
--   Route:DistanceTo(c, true)        a point on the player's map (the game's
--                                    quest map), yards from the player
--   Route:FollowedRemaining(questID) the followed quest's way along its
--                                    route: the tracker and the arrow agree
--   Route:YardsText(d)               the distance's words
--   Route:PlaceNear(wc, wx, wy, r)   a place's name near a world position
-- and the turn-in NPC is the Quest List's (MelloUI:QuestTurnIn).
--   * a quest's places are kept in yards and looked up again only when it
--     changes (done, an objective finished: the next rebuild), when it is
--     first listed, or -- a quest with no places of its own (a point on the
--     player's map, or none yet) -- once the player's map or the quest log
--     changed (Route's count of the log's changes, M.logGen: one quest-map
--     read then; a bag or a follow rebuilds with the places kept)
--   * the order: the followed quest on top, then the nearest, the quests
--     with no place known after them in the watch order. A quest's sort
--     distance moves only once its distance changed by 15% and 20 yd, so two
--     quests about as far never swap back and forth as the player walks; the
--     order is a stable insertion pass over the last order (never
--     table.sort: an order function with a tolerance is not one). A 'where'
--     that changes the order asks one rebuild; one that does not only sets
--     the distances whose words changed (rounded to 10 yd, and to 0.1 km from
--     1 km: no text is made otherwise)
--   * no place known (an instance, a secret position): the followed quest
--     still on top, the rest in the watch order, no distances; Route off or
--     Nearest First off: the watch order, as before
--------------------------------------------------------------------------------

Near.OWNER = "Quest Tracker nearest"   -- (Route:WantWhere's owner; the bus's)
Near.GUIDE = "guide"                   -- the guide block's key: its step's spot measured as a quest's
Near.n = 0                             -- the quests in Near.order
Near.order = {}                        -- the quest IDs as laid, top to bottom
Near.dist = {}                         -- [questID] = yards from the player now, or nil
Near.key = {}                          -- [questID] = the distance it is sorted by
Near.turnIn = {}                       -- [questID] = raw turn-in names and place, or false (formatted in the active language)
Near.filled = {}                       -- [questID] = -1 done, else its objectives finished, as last drawn
                                       -- (and 100 for each needed item's line shown: FillBlock)
Near.stamp = 0                         -- bumped when the player's map or the quest log changed
Near.DIST_ALPHA = 0.75                 -- a distance off the paper: the body text a step down

do
	local Num = MelloUI.Safe.Number
	local order, dist, key = Near.order, Near.dist, Near.key
	local work, scratch, listed = {}, {}, {}
	local pts = {}        -- [questID] = { n = 3 * count, cont, x, y, ... }: its places in Route's yards
	local cand = {}       -- [questID] = { mapID, x, y }: its point on the player's map
	local kind = {}       -- [questID] = "pts" | "cand" | false (no place)
	local sig = {}        -- [questID] = Near.filled as its places were found (true: the next fill's)
	local zone = {}       -- [questID] = the turn-in's zone name (a done quest with no distance)
	local found = {}      -- [questID] = Near.stamp as its places were found
	local poiX, poiY = {}, {}   -- the player's map's quest map (Near.poiFor), read when a quest needs it
	local sampleW = {}    -- [text size] = the width of SAMPLE
	local pcont, px, py = nil, nil, nil   -- the player's place, Route's yards
	local poiRead = false -- the quest map read for Near.poiFor / Near.poiGen
	local SHARE, GAP = 0.15, 20           -- a sort distance moves by both
	local DIST_GAP = 6                    -- between a title and its distance
	local PLACE_REACH = 300               -- a turn-in's place: a named one this near
	local SAMPLE = "000 yd"               -- the room a distance keeps
	local TURN_IN, TURN_IN_AT = "Turn in: %s", "Turn in: %s, %s"

	local function TurnInText(info)
		if type(info) ~= "table" then
			return nil
		end
		local W = MelloUI.Widgets
		return info.place and W.Tr(TURN_IN_AT):format(info.name, info.place) or W.Tr(TURN_IN):format(info.name)
	end

	local function Wipe(t)
		for k in pairs(t) do
			t[k] = nil
		end
	end

	function Near.On()
		return not (M.db and M.db.nearestFirst == false)
	end

	function Near.ShowDist()
		return not (M.db and M.db.showDistance == false)
	end

	-- Route while it is on and has what this needs, else nil
	local function Route()
		local R = MelloUI:GetModule("Route")
		if R and R.isEnabled and type(R.WantWhere) == "function" and type(R.Where) == "function" then
			return R
		end
		return nil
	end

	-- (a secret, missing or odd part: no place)
	local function SetPlace(c, x, y)
		c, x, y = Num(c), Num(x), Num(y)
		if c and x and y then
			pcont, px, py = c, x, y
		else
			pcont, px, py = nil, nil, nil
		end
	end

	local function Where(R)
		local ok, c, x, y = pcall(R.Where, R)
		if ok then
			SetPlace(c, x, y)
		else
			SetPlace()
		end
	end

	local function Add(t, c, x, y)
		c, x, y = Num(c), Num(x), Num(y)
		if c and x and y then
			local n = t.n
			t[n + 1], t[n + 2], t[n + 3] = c, x, y
			t.n = n + 3
		end
	end

	-- the open objectives' places: Route's flat { cont, x, y, ... } and how
	-- many (Route's own list, read only: copied). true when Route put the
	-- quest off to a later frame (its budget of new places spent this frame)
	local function Objectives(R, id, t)
		if type(R.ObjectivePlaces) ~= "function" then
			return
		end
		local ok, list, count, later = pcall(R.ObjectivePlaces, R, id)
		if ok and later == true then
			return true
		end
		count = ok and Num(count)
		if not (count and type(list) == "table") then
			return
		end
		for i = 1, count * 3 - 2, 3 do
			Add(t, list[i], list[i + 1], list[i + 2])
		end
	end

	-- the player's map now (nil: none, an instance with no map)
	local function PlayerMap()
		if not (C_Map and C_Map.GetBestMapForUnit) then
			return nil
		end
		local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
		return ok and Num(map) or nil
	end

	-- the game's quest map of the player's map (Near.poiFor): read when a
	-- quest needs it, once per map and quest log (Near.Order)
	local function ReadMap()
		poiRead = true
		Wipe(poiX)
		Wipe(poiY)
		Near.poiMap = nil
		local map = Near.poiFor
		if not (map and C_QuestLog.GetQuestsOnMap) then
			return
		end
		local okQ, list = pcall(C_QuestLog.GetQuestsOnMap, map)
		if not okQ or Secret(list) or type(list) ~= "table" then
			return
		end
		Near.poiMap = map
		for i = 1, #list do
			local q = list[i]
			local qid = type(q) == "table" and Num(q.questID)
			if qid then
				poiX[qid], poiY[qid] = Num(q.x), Num(q.y)
			end
		end
	end

	-- a quest's places found: the turn-in once it is done, else its open
	-- objectives, else its point on the player's map, else none
	local function Find(R, id)
		local t = pts[id]
		if not t then
			t = { n = 0 }
			pts[id] = t
		end
		t.n = 0
		-- (a quest no longer done keeps no turn-in zone)
		zone[id] = nil
		found[id] = Near.stamp
		local okC, complete = pcall(C_QuestLog.IsComplete, id)
		if okC and Plain(complete) then
			local TurnIn = MelloUI.QuestTurnIn
			if type(TurnIn) == "function" then
				local ok, _, _, wc, wx, wy, zoneName = pcall(TurnIn, MelloUI, id)
				if ok and type(R.WorldYards) == "function" and Num(wc) and Num(wx) and Num(wy) then
					local okY, c, x, y = pcall(R.WorldYards, R, wc, wx, wy)
					if okY then
						Add(t, c, x, y)
					end
				end
				zoneName = ok and Plain(zoneName)
				zone[id] = type(zoneName) == "string" and zoneName ~= "" and zoneName or nil
			end
		elseif Objectives(R, id, t) then
			-- (put off by Route: the game's map point meanwhile, found again
			-- at the next frame's rebuild)
			found[id] = nil
			Near.MarkDirty()
		end
		if t.n > 0 then
			kind[id] = "pts"
			return
		end
		if not poiRead then
			ReadMap()
		end
		local x, y = poiX[id], poiY[id]
		if x and y and Near.poiMap then
			local c = cand[id]
			if not c then
				c = {}
				cand[id] = c
			end
			c.mapID, c.x, c.y = Near.poiMap, x, y
			kind[id] = "cand"
			return
		end
		kind[id] = false
	end

	-- yards from the player (nil: none known, or on another continent)
	local function Measure(R, id)
		local k = kind[id]
		if not pcont then
			return nil
		end
		if k == "pts" then
			local t, best = pts[id], nil
			for i = 1, t.n, 3 do
				if t[i] == pcont then
					local dx, dy = t[i + 1] - px, t[i + 2] - py
					local d2 = dx * dx + dy * dy
					if best == nil or d2 < best then
						best = d2
					end
				end
			end
			return best and math.sqrt(best) or nil
		elseif k == "cand" and type(R.DistanceTo) == "function" then
			local ok, d = pcall(R.DistanceTo, R, cand[id], true)
			return ok and Num(d) or nil
		end
		return nil
	end

	-- the distance now, and the one it is sorted by: moved only by 15% and
	-- 20 yd (none known: after the known ones)
	local function Settle(id, d)
		dist[id] = d
		local k = key[id]
		if d == nil then
			key[id] = nil
		elseif k == nil or math.abs(d - k) >= math.max(GAP, k * SHARE) then
			key[id] = d
		end
	end

	-- a goes above b
	local function Before(a, b)
		local ka, kb = key[a], key[b]
		if ka == nil then
			return false
		end
		return kb == nil or ka < kb
	end

	-- the stable insertion pass, from `lo` (2: the followed quest stays on
	-- top) to n
	local function Pass(list, lo, n)
		for i = lo + 1, n do
			local j = i
			while j > lo and Before(list[j], list[j - 1]) do
				list[j], list[j - 1] = list[j - 1], list[j]
				j = j - 1
			end
		end
	end

	-- A rebuild's order: `list` (the watch order, the rebuild's own table)
	-- put in order in place, and kept as Near.order
	-- (2.1.50; Tereith, Discord: "can you make one called 'Nearest Turn in' ... would be nice to just follow the
	-- nearest and go next for next", the user's pick G2 of BuildData/output/craft_stable_turnin_sketch) Nearest Turn
	-- In: while it is on, the followed quest is kept as long as it is ready to hand in; else the nearest one that is
	-- (by its turn-in's settled distance) is followed -- on the next frame, never inside a rebuild. The game's
	-- super-track is the follow, as a click on a quest's mark
	function Near.TurnInOn()
		return M.db and M.db.nearestTurnIn == true or false
	end

	local function Ready(id)
		local ok, complete = pcall(C_QuestLog.IsComplete, id)
		return ok and Plain(complete) == true
	end

	-- (2.1.82; High Speed Dirt on Discord, 2026-11-23 and 24, following RestedXP: "if I click on the RXP step it switches
	-- the navigation for one second then switches back to a random quest", "Pins don't stick either - it appears then it
	-- disappears immediately and goes back to tracking a quest", "Even corpse tracking switches back to an active
	-- quest") Nearest Turn In followed its quest again at every rebuild in which the one followed was not ready to
	-- hand in -- also where the player had just chosen a way of their own, and its follow (the game's super-track)
	-- takes a map pin away with it (Route's DropPinForTrackedQuest) and the game's corpse run. It stands back while
	-- the player is on a way of their own: dead (the game leads to the corpse), a map pin up -- theirs or a guide's
	-- step's; not the one Route stands on a dock for the quest followed (Route:PinnedQuest) --, or the quest followed
	-- the one a guide's step tracks (Guides.lua's Guide.quest). It follows again once that way is gone
	function Near.OwnWay(followedID)
		local dead = rawget(_G, "UnitIsDeadOrGhost")
		if dead then
			local ok, is = pcall(dead, "player")
			if ok and Plain(is) == true then
				return true
			end
		end
		local R = Route()
		local guide = R and R.Guide
		if followedID and followedID ~= 0 and type(guide) == "table" and guide.active and guide.quest == followedID then
			return true
		end
		if C_Map and C_Map.HasUserWaypoint and not RoutePinned() then
			local ok, has = pcall(C_Map.HasUserWaypoint)
			if ok and Plain(has) == true then
				return true
			end
		end
		return false
	end

	local function FollowNow()
		local id = Near.turnInWant
		Near.turnInWant = nil
		if id and Near.OwnWay(Near.followed) then
			return   -- (a way of the player's own taken in the frame between)
		end
		if id and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
			if securecallfunction then
				securecallfunction(C_SuperTrack.SetSuperTrackedQuestID, id)
			else
				pcall(C_SuperTrack.SetSuperTrackedQuestID, id)
			end
		end
	end

	function Near.PickTurnIn(list, followedID)
		if followedID and followedID ~= 0 and Ready(followedID) then
			return
		end
		if Near.OwnWay(followedID) then
			return   -- (2.1.82: the player's own pin, a guide's step or the corpse run is not taken over)
		end
		-- (the nearest by its turn-in; none with a known place: the first ready one in the tracker's order)
		local best, bestD, first = nil, nil, nil
		for i = 1, #list do
			local id = list[i]
			local d = key[id]
			if (d and (bestD == nil or d < bestD)) or not first then
				if Ready(id) then
					first = first or id
					if d and (bestD == nil or d < bestD) then
						best, bestD = id, d
					end
				end
			end
		end
		best = best or first
		if best and best ~= followedID and Near.turnInWant ~= best then
			Near.turnInWant = best
			C_Timer.After(0, FollowNow)
		end
	end

	function Near.Order(list, followedID, open, spot)
		Near.followed, Near.open = followedID, open
		local R = Route()
		-- (the guide's step's spot, shown: its distance as a quest's, under Near.GUIDE)
		local gl = type(spot) == "table" and Num(spot.mapID) and Num(spot.x) and Num(spot.y) and R ~= nil
			and Near.ShowDist() and true or false
		-- (the Quests section folded: nothing laid, nothing to measure)
		local live = R ~= nil and (open and (Near.On() or Near.ShowDist() or Near.TurnInOn()) or gl) or false
		Near.live, Near.guideLive = live, gl
		if live then
			Where(R)
			-- the quest map and the places of the quests with none of their own
			-- kept until the player's map or the quest log changed (Route's count
			-- of QUEST_LOG_UPDATE; a Route without it: read each rebuild)
			local map, gen = PlayerMap(), Num(R.logGen)
			if gen == nil or map ~= Near.poiFor or gen ~= Near.poiGen then
				Near.poiFor, Near.poiGen = map, gen
				Near.stamp = Near.stamp + 1
				poiRead = false
			end
		else
			SetPlace()
		end
		local G = Near.GUIDE
		if gl then
			local c = cand[G]
			if not c then
				c = {}
				cand[G] = c
			end
			c.mapID, c.x, c.y = Num(spot.mapID), Num(spot.x), Num(spot.y)
			kind[G] = "cand"
			Settle(G, Measure(R, G))
		else
			kind[G] = false
			Settle(G, nil)
		end
		-- (only the guide's spot measured: the folded quests left out)
		local n = (open or not gl) and #list or 0
		if live then
			for i = 1, n do
				local id = list[i]
				-- found once, again when it changed (Near.AfterFill); one with no
				-- places of its own again once the map or the log changed
				if sig[id] == nil or (kind[id] ~= "pts" and found[id] ~= Near.stamp) then
					Find(R, id)
					if sig[id] == nil then
						sig[id] = true
					end
				end
				Settle(id, Measure(R, id))
			end
			if pcont and Near.TurnInOn() then
				Near.PickTurnIn(list, followedID)
			end
		end
		Near.hadPlace = pcont ~= nil
		local m = n
		if live and pcont and Near.On() then
			-- the followed quest; the ones with a distance in the last order,
			-- then the new ones; the ones with none after them in the watch
			-- order (they never move up); then the pass
			m = 0
			for i = 1, n do
				listed[list[i]] = true
			end
			if followedID and listed[followedID] then
				m = 1
				work[1] = followedID
				listed[followedID] = false
			end
			for i = 1, Near.n do
				local id = order[i]
				if listed[id] and key[id] then
					m = m + 1
					work[m] = id
					listed[id] = false
				end
			end
			for i = 1, n do
				local id = list[i]
				if listed[id] and key[id] then
					m = m + 1
					work[m] = id
					listed[id] = false
				end
			end
			for i = 1, n do
				local id = list[i]
				if listed[id] then
					m = m + 1
					work[m] = id
				end
				listed[id] = nil
			end
			Pass(work, (followedID and work[1] == followedID) and 2 or 1, m)
			for i = 1, m do
				list[i], order[i] = work[i], work[i]
			end
		else
			-- no place known (an instance, a secret or lost place) while Nearest
			-- First is on: the followed quest still on top (user, 2026-09-26),
			-- the rest in the watch order; off, or Route off: the watch order
			local at = nil
			if live and followedID and Near.On() then
				for i = 1, n do
					if list[i] == followedID then
						at = i
						break
					end
				end
			end
			if at then
				for i = at, 2, -1 do
					list[i] = list[i - 1]
				end
				list[1] = followedID
			end
			for i = 1, n do
				order[i] = list[i]
			end
		end
		for i = m + 1, Near.n do
			order[i] = nil
		end
		Near.n = m
	end

	-- the rounded distance its words are made from
	local function Rounded(d)
		if d < 1000 then
			return math.max(10, math.floor(d / 10 + 0.5) * 10)
		end
		return math.floor(d / 100 + 0.5) * 100
	end

	-- a block's distance words, set only when they changed; true when they
	-- no longer fit the room its title left (a rebuild lays it again)
	local function Label(R, block, id)
		local fs = block.dist
		local d = dist[id]
		-- the followed quest: Route's figure whenever it routes it, even to a
		-- place this does not know (off the player's map, across the sea), so
		-- the tracker and the arrow agree
		if id == Near.followed and pcont and type(R.FollowedRemaining) == "function" then
			local ok, r = pcall(R.FollowedRemaining, R, id)
			r = ok and Num(r)
			if r then
				d = r
			end
		end
		local v = d and Rounded(d) or -1
		local text
		if v >= 0 then
			if v == block.distValue then
				return false
			end
			if type(R.YardsText) == "function" then
				local ok, s = pcall(R.YardsText, R, v)
				text = ok and Plain(s) or nil
			end
		else
			text = zone[id]
			if block.distValue == -1 and text == block.distLabel then
				return false
			end
		end
		block.distValue = v
		if type(text) ~= "string" or text == "" then
			fs:Hide()
			block.distLabel = nil
			return false
		end
		if text ~= block.distLabel then
			fs:SetText(text)
			block.distLabel = text
		end
		fs:Show()
		local w = Num(fs:GetStringWidth()) or 0
		return w + DIST_GAP > (block.distRoom or 0)
	end

	-- A side text a step down from the body (a distance, a section's count):
	-- on parchment the ink's faded shade; else the body text a step down
	-- (small text is never mutedText, the palette rule; as the Quest List's
	-- done rows). Read when drawn: a palette switch rebuilds
	function Near.Faded(fs, ink)
		local QI = MelloUI.QuestInk
		if ink and QI then
			QI.Ink(fs, "faded")
			return
		end
		if QI then
			QI.Plain(fs)
		end
		local c = MelloUI.Look.Palette(nil, true).text   -- (words: the palette for text, never dimmed)
		fs:SetTextColor(c[1], c[2], c[3], Near.DIST_ALPHA)
	end

	-- A block's distance laid while it is filled: right-aligned on its
	-- title's first line ending at `right`, in the body text a step down (on
	-- parchment the ink's faded shade); returns the room it takes from the
	-- title (never less than SAMPLE's, so a distance a digit longer fits)
	function Near.Lay(block, id, right, ink)
		local fs = block.dist
		local R = Near.live and Near.ShowDist() and Route()
		if not R then
			if fs then
				fs:Hide()
			end
			block.distValue, block.distLabel, block.distRoom = nil, nil, 0
			return 0
		end
		if not fs then
			fs = block:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
			fs:SetJustifyH("RIGHT")
			fs:SetWordWrap(false)
			block.dist = fs
		end
		local size = TitleSize() - 1
		StyleText(fs, size)
		Near.Faded(fs, ink)
		fs:ClearAllPoints()
		fs:SetPoint("RIGHT", block, "TOPLEFT", right, -TitleSize() / 2 - 1)
		local sw = sampleW[size]
		if not sw then
			fs:SetText(SAMPLE)
			sw = Num(fs:GetStringWidth()) or 0
			sampleW[size] = sw
			block.distLabel = nil
		end
		block.distValue, block.distRoom = nil, 0
		Label(R, block, id)
		if not block.distLabel then
			return 0
		end
		local room = math.max(Num(fs:GetStringWidth()) or 0, sw) + DIST_GAP
		block.distRoom = room
		return room
	end

	-- the shown blocks' distances; one that no longer fits asks a rebuild
	local function Texts(R)
		if not Near.ShowDist() then
			return
		end
		for i = 1, Near.n do
			local id = order[i]
			local block = blocks[id]
			if block and block.dist and block.questID == id and block:IsShown() and Label(R, block, id) then
				Near.MarkDirty()
				return
			end
		end
		local gb = Near.guideLive and blocks[Near.GUIDE]
		if gb and gb.dist and gb:IsShown() and Label(R, gb, Near.GUIDE) then
			Near.MarkDirty()
		end
	end

	-- the distances moved: a new order asks a rebuild, else the words only
	local function Follow(R)
		if pcont and Near.On() then
			local n = Near.n
			for i = 1, n do
				scratch[i] = order[i]
			end
			local f = Near.followed
			Pass(scratch, (f and scratch[1] == f) and 2 or 1, n)
			for i = 1, n do
				if scratch[i] ~= order[i] then
					Near.MarkDirty()
					return
				end
			end
		end
		Texts(R)
	end

	-- After a rebuild drew the blocks: a quest done or with an objective
	-- finished since its places were found has them found again
	function Near.AfterFill()
		local R = Near.live and Route()
		if not R then
			return
		end
		local changed = false
		for i = 1, Near.n do
			local id = order[i]
			local s, f = sig[id], Near.filled[id]
			if s == true then
				sig[id] = f
			elseif f ~= nil and s ~= f then
				sig[id] = f
				Find(R, id)
				Settle(id, Measure(R, id))
				changed = true
			end
		end
		if changed then
			Follow(R)
		end
	end

	-- The bus's 'where' (Route's tick, while wanted and the player moved)
	function Near.OnWhere(c, x, y)
		if not (Near.live and M.isEnabled and frame and frame:IsShown()) then
			return
		end
		local R = Route()
		if not R then
			return
		end
		if c == nil and x == nil and y == nil then
			Where(R)
		else
			SetPlace(c, x, y)
		end
		local had = Near.hadPlace
		Near.hadPlace = pcont ~= nil
		if had ~= Near.hadPlace then
			-- known <-> unknown: the order and the distances laid again
			Near.MarkDirty()
			return
		end
		if not pcont then
			return
		end
		for i = 1, Near.n do
			local id = order[i]
			Settle(id, Measure(R, id))
		end
		if Near.guideLive then
			Settle(Near.GUIDE, Measure(R, Near.GUIDE))
		end
		Follow(R)
	end

	-- Route's 'where' asked for while the tracker can use it: on, shown,
	-- open, not in Edit Mode, a quest listed, the order or the distances on
	-- (told to Route only when that changes); `off`: not any more
	function Near.Want(off)
		local R = MelloUI:GetModule("Route")
		local can = R and R.isEnabled and type(R.WantWhere) == "function"
		local want = (not off and can and Near.live and M.isEnabled and frame and frame:IsShown()
			and not (M.db and M.db.collapsed) and not inEditMode
			and (Near.open and Near.n > 0 or Near.guideLive)) and true or false
		if want ~= Near.wanting and R and type(R.WantWhere) == "function" then
			Near.wanting = want
			pcall(R.WantWhere, R, Near.OWNER, want)
		end
	end

	-- A done quest's line: "Turn in: <who>, <where>" (the nearest named
	-- place, else its zone), nil when the Quest List does not know who (the
	-- game's line then) or the option is off. Made once per quest.
	function Near.TurnInLine(id)
		if M.db and M.db.turnInLine == false then
			return nil
		end
		local line = Near.turnIn[id]
		if line ~= nil then
			return TurnInText(line) or nil
		end
		line = false
		local TurnIn = MelloUI.QuestTurnIn
		if type(TurnIn) == "function" then
			local ok, name, _, wc, wx, wy, zoneName = pcall(TurnIn, MelloUI, id)
			name = ok and Plain(name)
			if type(name) == "string" and name ~= "" then
				local place
				local R = MelloUI:GetModule("Route")
				if R and type(R.PlaceNear) == "function" and Num(wc) and Num(wx) and Num(wy) then
					local okP, p = pcall(R.PlaceNear, R, wc, wx, wy, PLACE_REACH)
					place = okP and Plain(p) or nil
				end
				zoneName = Plain(zoneName)
				if not (type(place) == "string" and place ~= "") then
					place = type(zoneName) == "string" and zoneName ~= "" and zoneName or nil
				end
				line = { name = name, place = place }
			end
		end
		Near.turnIn[id] = line
		return TurnInText(line) or nil
	end

	-- the title row's arrow: lit while on (the Configurator's flat arrow,
	-- Art.Flat), dim while off
	function Near.RefreshToggle()
		local button = header and header.nearest
		if not button then
			return
		end
		-- (in the Book's frame the drawing's round button, the map pin on it: dim while off)
		if Art.Coin(button, "way", button.lit, not Near.On()) then
			return
		end
		if Art.Flat(button, "arrow", button.lit) then
			button.flat.piece:SetAlpha(Near.On() and 1 or 0.4)
		end
	end

	Near.TIP = "Nearest Quest First"
	Near.TIP_ON = "On: the nearest quest on top, the one you follow above it. Click for the watch order."
	Near.TIP_OFF = "Off: the quests in the order you watch them. Click to put the nearest on top."
	Near.TIP_ROUTE = "Needs Route, which is off."

	function Near.OnToggleEnter(button)
		-- (the flat plate lit under the pointer; the game's arrow as it is)
		button.lit = true
		Near.RefreshToggle()
		local body = Near.On() and Near.TIP_ON or Near.TIP_OFF
		local line = not Route() and Near.TIP_ROUTE or nil
		local W = MelloUI.Widgets
		if W and W.ShowTooltip then
			W.ShowTooltip(button, Near.TIP, body, line, "ANCHOR_LEFT")
			return
		end
		GameTooltip:SetOwner(button, "ANCHOR_LEFT")
		GameTooltip:SetText(Near.TIP)
		if line then
			GameTooltip:AddLine(line, nil, nil, nil, true)
		end
		GameTooltip:AddLine(body, nil, nil, nil, true)
		GameTooltip:Show()
	end

	function Near.OnToggleLeave()
		GameTooltip:Hide()
		if header and header.nearest then
			header.nearest.lit = nil
		end
		Near.RefreshToggle()
	end

	function Near.OnToggleClick()
		M.db.nearestFirst = not Near.On()
		MelloUI:NotifySettingChanged(M.name, "nearestFirst", M.db.nearestFirst)
	end

	-- (2.1.50, the pick G2) Nearest Turn In's toggle: the widget set's check mark in the palette's text colour, drawn
	-- as the arrow beside it is -- dimmed while off, whole while on or under the pointer
	Near.TURNIN_TIP = "Nearest Turn In"
	Near.TURNIN_ON = "On: follows the nearest quest that is ready to hand in, then the next nearest once it is turned in. Click to stop."
	Near.TURNIN_OFF = "Off: click to follow the nearest quest that is ready to hand in, one after another."

	function Near.RefreshTurnIn()
		local button = header and header.turnIn
		if not button then
			return
		end
		local tex = button.glyph
		-- (in the Book's frame the drawing's round button, the check mark on it: dim while off)
		if Art.Coin(button, "check", button.lit, not Near.TurnInOn()) then
			if tex then
				tex:Hide()
			end
			return
		end
		if tex then
			tex:Show()
		end
		if not tex then
			tex = button:CreateTexture(nil, "ARTWORK")
			tex:SetAllPoints(button)
			local W = MelloUI.Widgets
			if type(W) == "table" and W.Glyph then
				W.Glyph(tex, "check")
			end
			if type(W) == "table" and W.Paint then
				W.Paint(tex, "text", "vertex")
			end
			button.glyph = tex
		end
		tex:SetAlpha((Near.TurnInOn() or button.lit) and 1 or 0.4)
	end

	function Near.OnTurnInEnter(button)
		button.lit = true
		Near.RefreshTurnIn()
		local body = Near.TurnInOn() and Near.TURNIN_ON or Near.TURNIN_OFF
		local line = not Route() and Near.TIP_ROUTE or nil
		local W = MelloUI.Widgets
		if type(W) == "table" and W.ShowTooltip then
			W.ShowTooltip(button, Near.TURNIN_TIP, body, line, "ANCHOR_LEFT")
			return
		end
		GameTooltip:SetOwner(button, "ANCHOR_LEFT")
		GameTooltip:SetText(Near.TURNIN_TIP)
		if line then
			GameTooltip:AddLine(line, nil, nil, nil, true)
		end
		GameTooltip:AddLine(body, nil, nil, nil, true)
		GameTooltip:Show()
	end

	function Near.OnTurnInLeave(button)
		GameTooltip:Hide()
		button.lit = nil
		Near.RefreshTurnIn()
	end

	function Near.OnTurnInClick()
		M.db.nearestTurnIn = not Near.TurnInOn()
		MelloUI:PlayUISound(M.db.nearestTurnIn and "check_on" or "check_off")
		MelloUI:NotifySettingChanged(M.name, "nearestTurnIn", M.db.nearestTurnIn)
	end
end

local function Line(block, i)
	local fs = block.lines[i]
	if not fs then
		fs = block:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(true)
		fs.dash = block:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
		fs.dash:SetText("-")
		-- (its motion's pieces when it first moves, on its block: Progress
		-- Motion, above)
		fs.block = block
		block.lines[i] = fs
	end
	StyleText(fs, TitleSize() - 1)
	StyleText(fs.dash, TitleSize() - 1)
	return fs
end

-- (0.24.0) an objective's count ("3/8": the game's "3/8 Kobold Candle" or
-- "Kobold Candle: 3/8") apart from its words, for the chat's look's count at
-- the line's right; nil for a line without one (or a secret)
local function SplitCount(text)
	if type(text) ~= "string" or Secret(text) then
		return nil
	end
	local count, words = text:match("^(%d+%s*/%s*%d+)%s+(.+)$")
	if not count then
		words, count = text:match("^(.-):?%s+(%d+%s*/%s*%d+)$")
	end
	if count and words and words ~= "" then
		return count, words
	end
	return nil
end

-- Line i under a title at y: with `dash`, the dash in its column and the
-- text hanging past it (a wrapped line starts under the text, as on the
-- game's tracker); else the text from the dash's column, or with `under`
-- from the objective text's (a line of the objective above it: what to do
-- first). The columns: COLUMNS; an objective's count stands at the line's
-- right (fs.count). Returns the next y.
local function PutLine(block, i, text, y, width, dash, r, g, b, under)
	local fs = Line(block, i)
	local cols = COLUMNS
	local x = TEXT_X + ((dash or under) and cols.text or cols.bullet)
	local count, words
	if dash then
		count, words = SplitCount(text)
	end
	fs:SetText(words or text)
	-- the palette's colour on the stone; the ink below still judges the
	-- game's shade (`r`), done or not
	local sr, sg, sb = StoneColour(block, r, g, b)
	fs:SetTextColor(sr, sg, sb)
	InkLine(fs, block.ink, r)
	InkLine(fs.dash, block.ink, r)
	local room = 0
	local c = fs.count
	if count then
		if not c then
			c = block:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
			c:SetJustifyH("RIGHT")
			c:SetWordWrap(false)
			fs.count = c
		end
		StyleText(c, TitleSize() - 1)
		c:SetText(count)
		c:SetTextColor(sr, sg, sb)
		InkLine(c, block.ink, r)
		c:ClearAllPoints()
		c:SetPoint("TOPRIGHT", block, "TOPLEFT", width, -y)
		c:Show()
		room = (MelloUI.Safe.Number(c:GetStringWidth()) or 0) + 8
	elseif c then
		c:Hide()
	end
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", block, "TOPLEFT", x, -y)
	fs:SetWidth(width - x - room)
	fs:Show()
	if dash then
		fs.dash:ClearAllPoints()
		fs.dash:SetPoint("TOPLEFT", block, "TOPLEFT", TEXT_X + cols.bullet, -y)
		fs.dash:SetTextColor(sr, sg, sb)
		fs.dash:Show()
	else
		fs.dash:Hide()
	end
	if fs.tick then
		fs.tick:Hide()   -- (a done objective's: Motion.Tick, after)
	end
	local h = fs:GetStringHeight()
	return y + h + LINE_GAP, fs
end

-- A line counted up since the last rebuild: its number rolls, a light runs
-- along it; done since, its tick drawn in (Progress Motion). `key` / `i`
-- name the line across rebuilds (its done state under -i); the first sight
-- of it never moves (a quest just watched, a login)
local function Progress(key, i, count, fs, done)
	local seen = lastProgress[key]
	if not seen then
		seen = {}
		lastProgress[key] = seen
	end
	local before, was = seen[i], seen[-i]
	seen[i], seen[-i] = count, done and true or false
	if before and count and count > before then
		Motion.Count(fs, key, i, before)
	else
		Motion.Keep(fs, key, i)
	end
	Motion.Tick(fs, done, done and was == false)
end

local function HideLines(block, from)
	for i = from, #block.lines do
		local fs = block.lines[i]
		fs:Hide()
		fs.dash:Hide()
		if fs.count then
			fs.count:Hide()
		end
		Motion.Stop(fs)
		if fs.tick then
			fs.tick:Hide()
		end
	end
end

local function DifficultyColor(level)
	if level and GetQuestDifficultyColor then
		local ok, c = pcall(GetQuestDifficultyColor, level)
		if ok and c and c.r then
			return c.r, c.g, c.b
		end
	end
	return 1, 0.82, 0
end

-- a quest item button's cooldown, from its quest's log entry
local function ItemCooldown(item)
	if GetQuestLogSpecialItemCooldown and item.logIndex then
		local ok, start, duration, enable = pcall(GetQuestLogSpecialItemCooldown, item.logIndex)
		if ok and Plain(start) and Plain(duration) then
			pcall(item.cooldown.SetCooldown, item.cooldown, start, duration, enable)
		end
	elseif item.itemID then
		-- (a guide step's item, FillGuideBlock: from the bags)
		local CC = rawget(_G, "C_Container")
		local get = CC and CC.GetItemCooldown or rawget(_G, "GetItemCooldown")
		if type(get) == "function" then
			local ok, start, duration, enable = pcall(get, item.itemID)
			if ok and Plain(start) and Plain(duration) then
				pcall(item.cooldown.SetCooldown, item.cooldown, start, duration, enable)
			end
		end
	end
end

-- (2.1.39; the user, 2026-11-10: each quest's XP in MelloUI's tracker, "Yes, show XP") its XP at your level, right of
-- its title's first line and left of its distance, in the distance's own type (the game's own figure: the quest
-- is in the log, GetQuestLogRewardXP; none at the top level or for a quest without XP)
local Xp = { GAP = 6 }
function Xp.Lay(block, id, right, ink)
	local fs = block.xp
	local get = rawget(_G, "GetQuestLogRewardXP")
	local xp = 0
	if M.db and M.db.showXP ~= false and type(get) == "function" then
		local ok, v = pcall(get, id)
		xp = ok and MelloUI.Safe.Number(v) or 0
	end
	if xp <= 0 then
		if fs then
			fs:Hide()
		end
		return 0
	end
	if not fs then
		fs = block:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
		fs:SetJustifyH("RIGHT")
		fs:SetWordWrap(false)
		block.xp = fs
	end
	StyleText(fs, TitleSize() - 1)
	Near.Faded(fs, ink)
	fs:ClearAllPoints()
	fs:SetPoint("RIGHT", block, "TOPLEFT", right, -TitleSize() / 2 - 1)
	local breakUp = rawget(_G, "BreakUpLargeNumbers")
	fs:SetText((type(breakUp) == "function" and breakUp(xp) or tostring(xp)) .. " XP")
	fs:Show()
	return (MelloUI.Safe.Number(fs:GetStringWidth()) or 0) + Xp.GAP
end

-- Fill a block from the quest log; returns its height.
local function FillBlock(block, questID, width, followedID)
	local logIndex = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(questID)
	local info = logIndex and C_QuestLog.GetInfo and C_QuestLog.GetInfo(logIndex)
	local title = (C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)) or (info and info.title) or ("Quest " .. questID)
	local level = info and Plain(info.level)
	local complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID)
	-- (Progress Motion: done just now, its last count rolls and ticks first)
	complete = Motion.Hold(questID, complete)
	block.questID, block.recipeID, block.recraft = questID, nil, nil

	-- the item first: the text keeps clear of it
	local textWidth = width
	local item = block.item
	local link, icon
	if M.db.itemButtons and logIndex and GetQuestLogSpecialItemInfo then
		local ok, l, tex = pcall(GetQuestLogSpecialItemInfo, logIndex)
		if ok then
			link, icon = Plain(l), Plain(tex)
		end
		-- a finished quest keeps its item only when the game says so
		if complete then
			local okS, _, _, _, showWhenComplete = pcall(GetQuestLogSpecialItemInfo, logIndex)
			if not (okS and showWhenComplete) then
				link, icon = nil, nil
			end
		end
	end
	if link and icon then
		item.itemLink = link
		item.icon:SetTexture(icon)
		item.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)   -- (the picture without its baked edge: the tray is its frame)
		item:ClearAllPoints()
		-- 2 in from the block's right: its tray, 2 past it, ends on the
		-- block's edge, which is the list's clip (a tray at 0 lost its right edge)
		item:SetPoint("TOPRIGHT", block, "TOPRIGHT", -2, -2)
		item:Show()
		local tray = Art.ItemTray(item)
		if tray then
			tray:Show()
		end
		item.logIndex, item.itemID = logIndex, nil
		ItemCooldown(item)
		textWidth = width - ITEM_SIZE - 8   -- (the text and the distance 4 clear of the tray)
	else
		item.itemLink, item.logIndex, item.itemID = nil, nil, nil
		item:Hide()
		if item.tray then
			item.tray:Hide()
			Art.ItemLit(item, false)
		end
	end

	local followed = followedID == questID
	-- (0.24.0) the chat's look: the quest's mark (Act.Mark: 0.25.0 a round
	-- button of the icon set, Act.MarkIcon; none where the widget set has no
	-- RoundIcon), the followed one washed (Act.Washed)
	local medal = Act.Medal(block, complete, followed)
	local mark = not medal and Act.Mark(block)
	if mark then
		mark:SetIcon(Act.MarkIcon(complete, followed))
		-- centred on the title's first line
		mark:ClearAllPoints()
		mark:SetPoint("CENTER", block, "TOPLEFT", TEXT_X / 2 - 1, -TitleSize() / 2 - 1)
		mark:Show()
	end
	Act.Washed(block, followed)

	local t = block.title
	StyleText(t, TitleSize())
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", block, "TOPLEFT", TEXT_X, 0)
	-- on parchment: the title in ink, its difficulty the gem before it (the
	-- chat's class gem in QuestInk's tier colour: 0.24.0, five pips at its
	-- right before -- the user's pick B of the tracker sketch, the title gets
	-- its line back); else the game's difficulty colour
	local QI = MelloUI.QuestInk
	local ink = Inked()
	block.ink, block.level = ink, level
	local tier = ink and QI.TierForQuest(questID, level) or nil
	block.tier = tier
	local c = tier and QI.TIER_COLOUR[tier]
	local gem = c and QI.GemCode and QI.GemCode(c[1], c[2], c[3], TitleSize()) or ""
	-- its distance at the right of its first line (Nearest first, above; 0 when none shows)
	local distRoom = Near.Lay(block, questID, textWidth, ink)
	-- (2.1.39) its XP left of the distance (Xp, above)
	local xpRoom = Xp.Lay(block, questID, textWidth - distRoom, ink)
	t:SetWidth(textWidth - TEXT_X - distRoom - xpRoom)
	-- (2.1.108) Quest Kind: the quest's kind after its name, as the game's own log writes it ("(Dungeon)")
	local kind = (M.db and M.db.questKind ~= false and QI and QI.Tag) and QI.Tag(questID, true) or nil
	local name = kind and (title .. " " .. kind) or title
	t:SetText(gem .. (level and string.format("[%d] %s", level, name) or name))
	t:SetTextColor(DifficultyColor(level))
	if ink then
		QI.Ink(t, tier == 1 and "faded" or "title")
	elseif QI then
		QI.Plain(t)
	end
	local y = t:GetStringHeight() + TITLE_GAP

	local n = 0
	local objectives = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(questID) or {}
	if complete then
		-- what to do now, white under the title: who takes it and where (the
		-- Turn-in Line, Nearest first above), else the game's turn-in line
		n = n + 1
		local text = Near.TurnInLine(questID)
		if not text then
			text = logIndex and GetQuestLogCompletionText and GetQuestLogCompletionText(logIndex)
			text = Tr(Plain(text) or "Ready for turn-in")
		end
		local fs
		y, fs = PutLine(block, n, text, y, textWidth, false, 0.95, 0.95, 0.95)
		if lastComplete[questID] == false then
			Motion.Complete(block, fs)
		end
		lastComplete[questID] = true
		Near.filled[questID] = -1
	else
		lastComplete[questID] = false
		local finished = 0
		-- (2.1.52, Core/QuestMoments.lua's flight to a line) each objective's line by its index, laid again here
		local lines = M.objLines[questID]
		if not lines then
			lines = {}
			M.objLines[questID] = lines
		end
		for k in pairs(lines) do
			lines[k] = nil
		end
		-- (2.1.52: the "First: loot ..." line under an objective whose needed
		-- item was not in the bags went with MelloUI's own quest data)
		for i, obj in ipairs(objectives) do
			local text = Plain(obj.text)
			if text and text ~= "" then
				n = n + 1
				local shade = obj.finished and 0.55 or 0.95
				local fs
				y, fs = PutLine(block, n, text, y, textWidth, true, shade, shade, shade)
				Progress(questID, i, Plain(obj.numFulfilled), fs, Plain(obj.finished) and true or false)
				lines[i] = fs
			end
			if Plain(obj.finished) then
				finished = finished + 1
			end
		end
		-- (what its places were found for: found again when it changes); a
		-- quest done whose turn-in look waits (Motion.Hold) is done for its
		-- places already
		Near.filled[questID] = Motion.hold[questID] and -1 or finished
	end
	HideLines(block, n + 1)
	local h = math.max(y, link and ITEM_SIZE + 4 or 0, mark and 22 or 0, medal and Art.BOOK.medal or 0)
	block:SetHeight(h)
	if medal then
		Act.Ruled(block, h)
	end
	block:Show()
	return h
end

--------------------------------------------------------------------------------
-- Scrolling
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- Moving it: in Edit Layout, through Core's mover (MelloUI:RegisterMover,
-- where the frame is built)
--------------------------------------------------------------------------------

-- where it was dropped, as offsets of its top-right corner (it hangs from
-- that corner, growing downward) in its own units. (1.2.4, el-12) From the
-- side of the screen that corner stands in, as every place MelloUI saves
-- (Core's measure, MelloUI:MeasurePlace): relPoint, the screen's point --
-- none for its top-right, the one form every place saved before had; false
-- when the frame cannot be measured
local function SavePosition()
	local _, relPoint, x, y = MelloUI:MeasurePlace(frame, "TOPRIGHT")
	if not x then
		return false
	end
	M.db.pos = { x = x, y = y, relPoint = relPoint ~= "TOPRIGHT" and relPoint or nil }
	return true
end

local function ClipHeight()
	local ok, h = pcall(clip.GetHeight, clip)
	h = ok and Plain(h) or 0
	return h
end

local function MaxScroll()
	return math.max(0, contentHeight - ClipHeight())
end

-- (2.1.89: the bar is a scroll bar now -- bar, made in the build below: its range the list's own, its thumb the
-- share of the list in view; `laying`: set by us, never the player's drag)
local function UpdateThumb()
	local visible = ClipHeight()
	if contentHeight <= visible + 0.5 or visible <= 0 then
		bar:Hide()
		return
	end
	local range = MaxScroll()
	bar.laying = true
	bar:SetMinMaxValues(0, range)
	bar:SetValue(math.min(range, scrollOffset))
	bar.laying = false
	bar.thumb:SetHeight(math.max(18, visible * visible / contentHeight))
	bar:Show()
end

local function SetOffset(offset)
	if Hold.on then
		return   -- (2.1.101: held still in a fight: the view stays where it was)
	end
	scrollOffset = math.max(0, math.min(offset, MaxScroll()))
	content:ClearAllPoints()
	content:SetPoint("TOPLEFT", clip, "TOPLEFT", 0, scrollOffset)
	content:SetWidth(ContentWidth())
	UpdateThumb()
	if itemOverlay and itemOverlay.over and not InCombatLockdown() then
		-- the item the secure button lies over moved with the list
		if not itemOverlay.over:IsMouseOver() then
			DetachOverlay()
		end
	end
end

Scroll = function(delta)
	if Hold.on then
		return   -- (2.1.101: a fight's items held under their secure buttons: the list does not scroll)
	end
	M.handScrolled = GetTime()   -- (the player's own scroll: a new guide step leaves the view where it is a while)
	local step = tonumber(M.db and M.db.scrollStep) or 25
	SetOffset(scrollOffset - delta * step)
end

--------------------------------------------------------------------------------
-- Rebuild
--------------------------------------------------------------------------------

-- The recipes tracked in the professions window, the recrafts after them
-- (user, 2026-09-23: "when i track a recipe it does not show the
-- Professions category like the default one does").
local function TrackedRecipes()
	local list = {}
	local ui = C_TradeSkillUI
	if not (ui and ui.GetRecipesTracked) then
		return list
	end
	for _, recraft in ipairs({ false, true }) do
		local ok, ids = pcall(ui.GetRecipesTracked, recraft)
		if ok and type(ids) == "table" then
			for _, id in ipairs(ids) do
				id = Plain(id)
				if id then
					list[#list + 1] = { id = id, recraft = recraft }
				end
			end
		end
	end
	return list
end

local function ReagentCount(itemID)
	if C_Item and C_Item.GetItemCount then
		local ok, n = pcall(C_Item.GetItemCount, itemID, true, false, true, true)
		n = ok and Plain(n) or nil
		if n then
			return n
		end
	end
	if GetItemCount then
		local ok, n = pcall(GetItemCount, itemID, true)
		return ok and Plain(n) or 0
	end
	return 0
end

local function ItemName(itemID)
	if C_Item and C_Item.GetItemNameByID then
		local ok, name = pcall(C_Item.GetItemNameByID, itemID)
		if ok and Plain(name) then
			return name
		end
	end
	local ok, name = pcall(GetItemInfo, itemID)
	return ok and Plain(name) or ("item " .. itemID)
end

-- A tracked recipe: its name, and each basic reagent as have / need, grey
-- once there are enough (the game's tracker's Professions lines)
local function FillRecipeBlock(block, entry, width)
	block.questID, block.recipeID, block.recraft = nil, entry.id, entry.recraft
	block.item.itemLink = nil
	block.item:Hide()
	if block.item.tray then
		block.item.tray:Hide()
		Art.ItemLit(block.item, false)
	end
	block.tier = nil
	if block.mark then
		block.mark:Hide()
	end
	Act.MedalOff(block)
	Act.Washed(block, false)
	if block.dist then
		-- (a quest's block before: no distance on a recipe)
		block.dist:Hide()
		block.distValue, block.distLabel, block.distRoom = nil, nil, 0
	end
	if block.xp then
		block.xp:Hide()   -- (2.1.39: nor its XP)
	end
	local ui = C_TradeSkillUI
	local name
	if ui.GetRecipeInfo then
		local ok, info = pcall(ui.GetRecipeInfo, entry.id)
		name = ok and info and Plain(info.name) or nil
	end
	local okS, schematic = false, nil
	if ui.GetRecipeSchematic then
		okS, schematic = pcall(ui.GetRecipeSchematic, entry.id, entry.recraft and true or false)
	end
	if not name and okS and schematic then
		name = Plain(schematic.name)
	end
	local t = block.title
	StyleText(t, TitleSize())
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", block, "TOPLEFT", TEXT_X, 0)
	t:SetWidth(width - TEXT_X)
	t:SetText((name or ("Recipe " .. entry.id)) .. (entry.recraft and " (recraft)" or ""))
	-- a recipe on parchment: its name in ink, no gem (no difficulty); on
	-- the stone, the palette's gold
	block.ink = Inked()
	t:SetTextColor(StoneColour(block, 1, 0.82, 0))
	InkLine(t, block.ink, 1)
	if block.ink and MelloUI.QuestInk then
		MelloUI.QuestInk.Ink(t, "title")
	end
	local y = t:GetStringHeight() + TITLE_GAP
	local n = 0
	local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
	if okS and schematic and type(schematic.reagentSlotSchematics) == "table" then
		for _, slot in ipairs(schematic.reagentSlotSchematics) do
			local reagent = slot.reagents and slot.reagents[1]
			local itemID = reagent and Plain(reagent.itemID)
			local need = Plain(slot.quantityRequired) or 1
			if itemID and (basic == nil or slot.reagentType == basic) and slot.required ~= false then
				n = n + 1
				local have = ReagentCount(itemID)
				local shade = have >= need and 0.55 or 0.95
				local fs
				y, fs = PutLine(block, n, string.format("%d/%d %s", math.min(have, need), need, ItemName(itemID)), y, width, true, shade, shade, shade)
				Progress("r" .. entry.id .. (entry.recraft and "/1" or "/0"), n, math.min(have, need), fs, have >= need)
			end
		end
	end
	HideLines(block, n + 1)
	block:SetHeight(y)
	block:Show()
	return y
end

-- A guide's steps (2026-10-18, the user: "have its own steps shown in the
-- quest tracker since we dont have our own route", with "the manual checkbox
-- to skip certain steps"): whatever a guide publishes on the bus's "guide"
-- (Route's reader of RestedXP Guides) -- { title, lines = { { text, done,
-- box, Toggle } } }, or nil for none. A line with a box can be ticked to skip
-- it, through the guide's own skip (line.Toggle); a text-only line has none.
local GUIDE = { data = nil, items = nil }   -- items: the bus's "guideitem" (Route's Guide.PublishItems)

-- the guide step's usable item for the guide block's item button (Quest Items on): the guide's own quest item (an
-- item of "guideitem" marked quest: Polestar's PolestarQuestItemButton's, in the bags), else the first of its lines'
-- quests' log items (as FillBlock reads one); link, icon, logIndex (a log item) or itemID (a bag item); nil for none
function GUIDE.Item(data)
	if not (M.db and M.db.itemButtons) then
		return nil
	end
	for _, e in ipairs(GUIDE.items and GUIDE.items.items or {}) do
		local id = type(e) == "table" and e.kind == "item" and e.quest and tonumber(e.id)
		if id and e.icon then
			return "item:" .. id, e.icon, nil, id
		end
	end
	local getIndex = C_QuestLog and C_QuestLog.GetLogIndexForQuestID
	if not (getIndex and GetQuestLogSpecialItemInfo) then
		return nil
	end
	for _, line in ipairs(type(data) == "table" and data.lines or {}) do
		local q = type(line) == "table" and not line.done and tonumber(line.quest)
		local okI, logIndex = pcall(getIndex, q or 0)
		logIndex = q and okI and Plain(logIndex) or nil
		if logIndex then
			local ok, l, tex, _, showWhenComplete = pcall(GetQuestLogSpecialItemInfo, logIndex)
			l, tex = ok and Plain(l), ok and Plain(tex)
			local okC, complete = pcall(C_QuestLog.IsComplete, q)
			if l and tex and not (okC and complete and not showWhenComplete) then
				return l, tex, logIndex, nil
			end
		end
	end
	return nil
end

local function GuideBox(block, i)
	block.boxes = block.boxes or {}
	local b = block.boxes[i]
	if b then
		return b
	end
	b = CreateFrame("Button", nil, block)
	b:SetSize(11, 11)
	-- (0.25.0) the check box of MelloUI's icon set, empty, the ticked one over it when the step is done (a flat
	-- box and the game's 1x tick until then)
	local W = MelloUI.Widgets
	local box = b:CreateTexture(nil, "BACKGROUND")
	box:SetSize(14, 14)
	box:SetPoint("CENTER", b, "CENTER", 0, 0)
	W.Icon(box, "ctl_check_off", 14)
	b.tick = b:CreateTexture(nil, "ARTWORK")
	W.Icon(b.tick, "ctl_check_on", 14)
	b.tick:SetSize(14, 14)
	b.tick:SetPoint("CENTER", b, "CENTER", 0, 0)
	Perf.SetScript(b, "OnClick", function(self)
		local line = self.line
		if line and line.Toggle then
			-- (ticked by hand: its line not flashed as done, FillGuideBlock)
			if block.guideHand and self.n then
				block.guideHand[self.n] = true
			end
			pcall(line.Toggle, not line.done)
		end
	end)
	b:EnableMouseWheel(true)
	Perf.SetScript(b, "OnMouseWheel", function(_, delta) Scroll(delta) end)
	block.boxes[i] = b
	return b
end

-- a section's cog (a guide's: `cog` = { Left, Right, tip, hint }; the user,
-- 2026-10-18: "a cogwheel in the restedxp section", its left click RestedXP's
-- own cog menu -- the guides, the settings -- its right click the settings),
-- left of the section's fold button
local function SectionCog(row, spec)
	local cog = row.cog
	if type(spec) ~= "table" or not (spec.Left or spec.Right) then
		if cog then
			cog:Hide()
		end
		return
	end
	if not cog then
		cog = CreateFrame("Button", nil, row.toggle:GetParent())
		cog:SetSize(14, 14)
		cog:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		cog.icon = cog:CreateTexture(nil, "ARTWORK")
		cog.icon:SetAllPoints(cog)
		local W = MelloUI.Widgets
		if type(W) == "table" and W.Icon then
			W.Icon(cog.icon, "chat_settings", 14)   -- (0.25.0: the set's; the game's atlas until then)
		end
		cog.icon:SetAlpha(0.8)
		cog:SetPoint("RIGHT", row.toggle, "LEFT", -6, 0)
		Perf.SetScript(cog, "OnClick", function(self, button)
			local sp = self.spec
			local fn = sp and (button == "RightButton" and sp.Right or sp.Left or sp.Right)
			if fn then
				GameTooltip:Hide()
				pcall(fn)
			end
		end)
		Perf.SetScript(cog, "OnEnter", function(self)
			self.icon:SetAlpha(1)
			local sp = self.spec
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:SetText(sp and sp.tip or "Settings")
			if sp and sp.hint then
				local c = MelloUI.Look.TipPalette().text   -- (a hint: small text is never mutedText)
				MelloUI.Widgets.TipHint(GameTooltip, sp.hint, c[1], c[2], c[3], true)
			end
			GameTooltip:Show()
		end)
		Perf.SetScript(cog, "OnLeave", function(self)
			self.icon:SetAlpha(0.8)
			GameTooltip:Hide()
		end)
		row.cog = cog
	end
	cog.spec = spec
	cog:Show()
end

-- (2.1.54; the user, 2026-11-16: "leveling addons have buttons to go back to certain stepps and skip some", the
-- sketch's pick A) a guide's step buttons in its section's heading, left of its cog (of the fold button without one):
-- `nav` = { Back, Skip, ahead, name } (Route's Guides.lua, StepButtons: the guide's own step back and skip; ahead:
-- it looks at an earlier step, and the right arrow walks forward), the icon set's round arrow turned either way, as
-- the cog dims and lights. (On GUIDE: the file's top-level locals stand near Lua's 200.)
do
	-- (2.1.64, #40) Back greyed (nav.backOff: no step before to show): dim, its tooltip says why, a click does nothing
	local OFF = 0.3
	local function Rest(self)
		return self.off and OFF or 0.8
	end
	local function Enter(self)
		self.icon:SetAlpha(self.off and OFF or 1)
		local nav = self.spec
		local W = MelloUI.Widgets
		if self.tab then   -- (Polestar's open tabs: the next one's name, n/m)
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:SetText(nav and nav.tabTip or "")
			GameTooltip:Show()
			return
		end
		local text = self.back and "Back a step" or (nav and nav.ahead and "Forward a step" or "Skip this step")
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText(W.Tr(text))
		if nav and nav.name then
			local c = MelloUI.Look.TipPalette().text   -- (a hint: small text is never mutedText)
			GameTooltip:AddLine(nav.name, c[1], c[2], c[3], true)
		end
		-- (2.1.64, #40) the guide's own word on what the arrow does (RestedXP's Back only looks back)
		local hint = nav and (self.back and (self.off and "No earlier step to show here." or nav.backHint) or nav.skipHint)
		if hint then
			local c = MelloUI.Look.TipPalette().text
			-- (what the arrow does leans; that there is no earlier step does not)
			if self.back and self.off then
				GameTooltip:AddLine(W.Tr(hint), c[1], c[2], c[3], true)
			else
				W.TipHint(GameTooltip, W.Tr(hint), c[1], c[2], c[3], true)
			end
		end
		GameTooltip:Show()
	end
	local function Leave(self)
		self.icon:SetAlpha(Rest(self))
		GameTooltip:Hide()
	end
	local function Click(self)
		local nav = self.spec
		local fn = nav and (self.tab and nav.Tab or (self.back and nav.Back or nav.Skip))
		if fn then
			pcall(fn)
		end
	end
	local function Arrow(parent, back)
		local b = CreateFrame("Button", nil, parent)
		b:SetSize(14, 14)
		b.back = back
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints(b)
		MelloUI.Widgets.Icon(b.icon, "btn_arrow", 14)
		b.icon:SetRotation(back and math.pi / 2 or -math.pi / 2)   -- (the set's arrow points up)
		b.icon:SetAlpha(0.8)
		Perf.SetScript(b, "OnClick", Click)
		Perf.SetScript(b, "OnEnter", Enter)
		Perf.SetScript(b, "OnLeave", Leave)
		return b
	end

	function GUIDE.Nav(row, nav)
		local back, skip, tab = row.navBack, row.navSkip, row.navTab
		local has = type(nav) == "table" and (nav.Back or nav.Skip or nav.Tab)
		if not has then
			if back then
				back:Hide()
				skip:Hide()
				tab:Hide()
			end
			return
		end
		if not back then
			local parent = row.toggle:GetParent()
			back, skip = Arrow(parent, true), Arrow(parent, false)
			skip:SetPoint("RIGHT", back, "RIGHT", 16, 0)
			-- (Polestar's next open tab: left of the arrows, the set's list icon)
			tab = CreateFrame("Button", nil, parent)
			tab:SetSize(14, 14)
			tab.tab = true
			tab.icon = tab:CreateTexture(nil, "ARTWORK")
			tab.icon:SetAllPoints(tab)
			MelloUI.Widgets.Icon(tab.icon, "btn_list", 14)
			tab.icon:SetAlpha(0.8)
			Perf.SetScript(tab, "OnClick", Click)
			Perf.SetScript(tab, "OnEnter", Enter)
			Perf.SetScript(tab, "OnLeave", Leave)
			tab:SetPoint("RIGHT", back, "LEFT", -4, 0)
			row.navBack, row.navSkip, row.navTab = back, skip, tab
		end
		-- (the pair's right end left of the cog, or of the fold button when the guide has no cog)
		local cog = row.cog and row.cog:IsShown() and row.cog
		back:ClearAllPoints()
		back:SetPoint("RIGHT", cog or row.toggle, "LEFT", -6 - 16, 0)
		back.spec, skip.spec, tab.spec = nav, nav, nav
		back.off = nav.Back == nil and nav.backOff and true or nil
		back.icon:SetAlpha(Rest(back))
		back:SetShown(nav.Back ~= nil or back.off == true)
		skip:SetShown(nav.Skip ~= nil)
		tab:SetShown(nav.Tab ~= nil)
		if GameTooltip:IsOwned(back) or GameTooltip:IsOwned(skip) then
			Enter(GameTooltip:IsOwned(back) and back or skip)   -- (the words follow the guide: Skip or Forward)
		elseif GameTooltip:IsOwned(tab) then
			Enter(tab)
		end
	end
end

local function HideBoxes(block, from)
	for i = from, #(block.boxes or {}) do
		block.boxes[i]:Hide()
		block.boxes[i].line = nil
	end
end

-- (the user, 2026-11-15: on a guide step's items "the game's tooltip, as everywhere", and its links clickable) a guide
-- line's links: an item (the reader's |Hitem:id|h[Name]|h) shows the game's tooltip, a click the game's item card, a
-- modified click what the game does with it (a shift-click links it in the chat); a guide's own link (mellouiguide:n,
-- the line's Open: RestedXP's copy box for a video or a page) says so and opens it. The block's own click (the step
-- marked again) waits while the pointer is on a link.
-- (one block: the file's top-level locals stand near Lua's 200, and only these two are called from outside it)
local GuideLayer, GuideText
do
	local GUIDE_LINK = "mellouiguide"
	local GUIDE_LINK_TIP = "Click: open the link to copy it"
	local STEP_LINK = "mellouistep"   -- (the step count while another step than the guide's live one is shown)


	-- (a Frame of the block's own over it, its lines' owner while it is a guide's: the block is a Button, and a Button's
	-- lines answer no hyperlink -- the game hands a FontString's links only to a plain Frame that owns it, as the chat's
	-- own frames are). It forwards the block's own click, hover and wheel; a quest's block has it mouse-off, links off.
	local GuideLinkEnter = Perf.Shared("OnHyperlinkEnter on a guide step's link", function(layer, link)
		local block = layer.block or layer
		block.overLink = true
		if type(link) ~= "string" then
			return
		end
		GameTooltip:SetOwner(layer, "ANCHOR_CURSOR")
		-- (the palette's text colour, as the tracker's other hints: no numeric colour, v140/sweep T9b)
		local c = MelloUI.Look.TipPalette().text
		if link:match("^" .. GUIDE_LINK .. ":%d+$") then
			GameTooltip:SetText(Tr(GUIDE_LINK_TIP), c[1], c[2], c[3])
		elseif link == STEP_LINK then
			local away = block.guideAway
			GameTooltip:SetText(away and away.tip or "", c[1], c[2], c[3], 1, true)
		elseif not pcall(GameTooltip.SetHyperlink, GameTooltip, link) then
			GameTooltip:Hide()
			return
		end
		GameTooltip:Show()
	end, "script")

	local GuideLinkLeave = Perf.Shared("OnHyperlinkLeave on a guide step's link", function(layer)
		local block = layer.block or layer
		block.overLink = nil
		if GameTooltip:IsOwned(layer) then
			GameTooltip:Hide()
		end
	end, "script")

	local GuideLinkClick = Perf.Shared("OnHyperlinkClick on a guide step's link", function(layer, link, text, button)
		local block = layer.block or layer
		if type(link) ~= "string" then
			return
		end
		local n = tonumber(link:match("^" .. GUIDE_LINK .. ":(%d+)$"))
		if n then
			local open = block.guideLinks and block.guideLinks[n]
			if open then
				pcall(open)
			end
		elseif link == STEP_LINK then
			local away = block.guideAway
			if away and type(away.Back) == "function" then
				GameTooltip:Hide()
				pcall(away.Back)
			end
		elseif MelloUI.Safe.GamepadUI() then
			-- (2.1.81; the controller player's 2.1.79 report) the game's link handlers are not run from MelloUI's code
			-- in the Gamepad UI: each ends in a window or the chat line of the game's, taken by its pad UI in MelloUI's
			-- run (MelloUI_Chat's ChatView LinkClick). The hover's tooltip stays
			return
		elseif IsModifiedClick() and rawget(_G, "HandleModifiedItemClick") then
			pcall(rawget(_G, "HandleModifiedItemClick"), text)
		elseif rawget(_G, "SetItemRef") then
			pcall(rawget(_G, "SetItemRef"), link, text, button, layer)
		end
	end, "script")

	-- the layer's own mouse handed on to its block (a click off the links: the step marked again; the hover's tooltip)
	local GuideLayerUp = Perf.Shared("OnMouseUp on a guide step's link layer", function(layer, button)
		if layer:IsMouseOver() and not (layer.block and layer.block.overLink) then
			OnBlockClick(layer.block, button)
		end
	end, "script")
	-- (2.1.61, Madspike's patch) while the pointer is on the guide's block, and only then: the tooltip and the line's
	-- light drawn again when it moves to another goal line (the game tells a frame of its own enter and leave, not of
	-- the pointer moving over its lines). Nothing is read while the pointer rests; off the layer it ends itself, should
	-- a leave ever be missed (the layer hidden under the pointer).
	local GuideLayerMove = Perf.Shared("OnUpdate on a hovered guide step's link layer", function(layer)
		local x, y = GetCursorPosition()
		if x == layer.cursorX and y == layer.cursorY then
			return
		end
		layer.cursorX, layer.cursorY = x, y
		local block = layer.block
		if not layer:IsMouseOver() then
			layer.cursorX, layer.cursorY = nil, nil
			Perf.SetScript(layer, "OnUpdate", nil)
			OnBlockLeave(block)
			return
		end
		if block.overLink then
			return
		end
		local _, _, fs = Act.GuideLine(block)
		if fs ~= block.guideHover then
			OnBlockEnter(block)
		end
	end, "script")
	local GuideLayerEnter = Perf.Shared("OnEnter on a guide step's link layer", function(layer)
		OnBlockEnter(layer.block)
		-- (only a step with a quest's goal line has a line to tell apart: none, no script)
		local quests = layer.block.guideQuest
		if quests and next(quests) ~= nil then
			layer.cursorX, layer.cursorY = GetCursorPosition()
			Perf.SetScript(layer, "OnUpdate", GuideLayerMove)
		end
	end, "script")
	local GuideLayerLeave = Perf.Shared("OnLeave on a guide step's link layer", function(layer)
		layer.cursorX, layer.cursorY = nil, nil
		Perf.SetScript(layer, "OnUpdate", nil)
		OnBlockLeave(layer.block)
	end, "script")
	local GuideLayerWheel = Perf.Shared("OnMouseWheel on a guide step's link layer", function(_, delta)
		Scroll(delta)
	end, "script")

	-- the block's link layer, made at its first guide step, mouse and links on
	function GuideLayer(block)
		local l = block.linkLayer
		if not l then
			l = CreateFrame("Frame", nil, block)
			l:SetAllPoints(block)
			l.block = block
			l:EnableMouseWheel(true)
			Perf.SetScript(l, "OnHyperlinkEnter", GuideLinkEnter)
			Perf.SetScript(l, "OnHyperlinkLeave", GuideLinkLeave)
			Perf.SetScript(l, "OnHyperlinkClick", GuideLinkClick)
			Perf.SetScript(l, "OnMouseUp", GuideLayerUp)
			Perf.SetScript(l, "OnEnter", GuideLayerEnter)
			Perf.SetScript(l, "OnLeave", GuideLayerLeave)
			Perf.SetScript(l, "OnMouseWheel", GuideLayerWheel)
			block.linkLayer = l
		end
		l:SetFrameLevel(block:GetFrameLevel() + 1)
		l:EnableMouse(true)
		pcall(l.SetHyperlinksEnabled, l, true)
		l:Show()
		return l
	end

	-- a guide line as the tracker shows it: its linked text (the reader's), a guide's own link wrapped round it
	function GuideText(block, line)
		local text = line.shown or line.text or ""
		if type(line.Open) == "function" then
			local links = block.guideLinks
			links[#links + 1] = line.Open
			text = "|H" .. GUIDE_LINK .. ":" .. #links .. "|h" .. text .. "|h"
		end
		return text
	end

	-- the guide's title as the tracker shows it: while it shows another step than the live one (data.away, Route's
	-- Guides.lua) its step count tinted in the palette's muted text and a link (a click: back to the live step)
	function GUIDE.Title(block, data)
		local title = data.title or "Guide"
		local away = type(data.away) == "table" and data.away or nil
		block.guideAway = away
		local count = away and type(away.count) == "string" and away.count ~= "" and away.count
		local s, e = nil, nil
		if count then
			s, e = title:find(count, 1, true)
		end
		if not s then
			return title
		end
		return title:sub(1, s - 1) .. MelloUI:PaletteCode("mutedText") .. "|H" .. STEP_LINK .. "|h" .. count .. "|h|r"
			.. title:sub(e + 1)
	end
end

-- (2.1.63; the user's pick A of the Polestar step notes sketch, 2026-11-21: Workspace/BuildData/output/
-- polestar_notes_sketch) a guide step's heading -- the place or the NPC, the reader's `heading` -- under its title, in
-- the title's own colour (its ink on parchment) one size smaller; one font string a block, made on its first heading
function GUIDE.Heading(block, layer, text, y, width)
	local fs = block.guideHead
	if type(text) ~= "string" or text == "" then
		if fs then
			fs:Hide()
		end
		return y
	end
	if not fs then
		fs = layer:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(true)
		block.guideHead = fs
	end
	StyleText(fs, TitleSize() - 1)
	fs:SetText(text)
	fs:SetTextColor(StoneColour(block, 1, 0.82, 0))
	InkLine(fs, block.ink, 1)
	if block.ink and MelloUI.QuestInk then
		MelloUI.QuestInk.Ink(fs, "title")
	end
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", block, "TOPLEFT", TEXT_X, -y)
	fs:SetWidth(math.max(1, width - TEXT_X))
	fs:Show()
	return y + fs:GetStringHeight() + LINE_GAP
end

-- ... and its note under its goals (the reader's `note`), every word of it, in the objective text's column one size
-- smaller, the palette's text (its ink on parchment: body text is never the muted colour), a thin rule at its left
-- (the palette's border; the ink's faded on parchment)
function GUIDE.Note(block, layer, text, y, width)
	local fs, rule = block.guideNote, block.guideRule
	if type(text) ~= "string" or text == "" then
		if fs then
			fs:Hide()
			rule:Hide()
		end
		return y
	end
	if not fs then
		fs = layer:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(true)
		rule = MelloUI.Widgets.Solid(layer, "ARTWORK", "border", 0.8)
		block.guideNote, block.guideRule = fs, rule
	end
	y = y + TITLE_GAP
	local x = TEXT_X + COLUMNS.text
	StyleText(fs, TitleSize() - 2)
	fs:SetText(text)
	fs:SetTextColor(StoneColour(block, 0.9, 0.9, 0.9))
	InkLine(fs, block.ink, 0.9)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", block, "TOPLEFT", x, -y)
	fs:SetWidth(math.max(1, width - x))
	fs:Show()
	local h = fs:GetStringHeight()
	local QI = MelloUI.QuestInk
	if block.ink and QI and QI.INK then
		if MelloUI.Painter and MelloUI.Painter.Unpaint then
			MelloUI.Painter.Unpaint(rule, "vertex")   -- (the palette's next switch leaves the ink as it is)
		end
		local c = QI.INK.faded
		rule:SetVertexColor(c[1], c[2], c[3], 0.6)
	else
		PaintKey(rule, "border", "vertex", 0.8)
	end
	rule:ClearAllPoints()
	rule:SetPoint("TOPLEFT", block, "TOPLEFT", x - 7, -(y + 1))
	rule:SetSize(2, math.max(1, h - 2))
	rule:Show()
	return y + h + LINE_GAP
end

local function FillGuideBlock(block, data, width)
	-- (its links: the link layer, GuideLayer, above)
	local layer = GuideLayer(block)
	block.guideLinks = block.guideLinks or {}
	wipe(block.guideLinks)
	block.overLink = nil
	block.questID, block.recipeID, block.recraft = nil, nil, nil
	-- (the step's usable item on the quest blocks' own item button, as FillBlock lays it: GUIDE.Item)
	local item = block.item
	local link, icon, logIndex, itemID = GUIDE.Item(data)
	if item.itemLink ~= link and itemOverlay and itemOverlay.over == item then
		DetachOverlay()   -- (another item, or none: the secure button let go, out of a fight only)
	end
	local textWidth = width
	if link and icon then
		item.itemLink, item.logIndex, item.itemID = link, logIndex, itemID
		item.icon:SetTexture(icon)
		item.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		item:ClearAllPoints()
		item:SetPoint("TOPRIGHT", block, "TOPRIGHT", -2, -2)
		item:SetFrameLevel(layer:GetFrameLevel() + 1)   -- (over the link layer: its mouse its own)
		item:Show()
		local tray = Art.ItemTray(item)
		if tray then
			tray:Show()
		end
		ItemCooldown(item)
		textWidth = width - ITEM_SIZE - 8
	else
		item.itemLink, item.logIndex, item.itemID = nil, nil, nil
		item:Hide()
		if item.tray then
			item.tray:Hide()
			Art.ItemLit(item, false)
		end
	end
	block.tier = nil
	if block.mark then
		block.mark:Hide()
	end
	Act.MedalOff(block)
	Act.Washed(block, false)
	if block.xp then
		block.xp:Hide()   -- (2.1.39: nor its XP)
	end
	local t = block.title
	StyleText(t, TitleSize())
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", block, "TOPLEFT", TEXT_X, 0)
	block.guideClick, block.guideRight = data.Repin, data.Unpin   -- (a click: its step marked again; a right-click: its mark gone)
	block.ink = Inked()
	-- its step's spot's distance as a quest's (Near.Lay; none: no spot, another continent, an instance)
	local distRoom = Near.Lay(block, Near.GUIDE, textWidth, block.ink)
	t:SetWidth(textWidth - TEXT_X - distRoom)
	t:SetText(GUIDE.Title(block, data))
	t:SetTextColor(StoneColour(block, 1, 0.82, 0))
	InkLine(t, block.ink, 1)
	if block.ink and MelloUI.QuestInk then
		MelloUI.QuestInk.Ink(t, "title")
	end
	local y = t:GetStringHeight() + TITLE_GAP
	y = GUIDE.Heading(block, layer, data.heading, y, textWidth)   -- (2.1.63: the step's place or NPC)
	local n, boxes = 0, 0
	-- (the step's goal lines with a quest: a click on one follows it, Act.GuideLine)
	block.guideQuest = block.guideQuest or {}
	wipe(block.guideQuest)
	block.guideDone = block.guideDone or {}
	wipe(block.guideDone)
	-- (a goal line done since the last fill of the same step -- not the first, not after a step change, not one
	-- ticked by hand -- flashed once: Motion.Flash)
	local lines = data.lines or {}
	local stepKey = tostring(data.section) .. "|" .. tostring(data.title) .. "|" .. #lines
	local sameStep = block.guideStepKey == stepKey
	-- (the lines' state at the last fill, kept in one table: a step's key holds its line count, so a line read from
	-- it under the same key is that step's own)
	block.guideWasDone = block.guideWasDone or {}
	block.guideHand = block.guideHand or {}
	local wasDone = block.guideWasDone
	if not sameStep then
		wipe(block.guideHand)
	end
	block.guideStepKey = stepKey
	local flash = nil
	for _, line in ipairs(lines) do
		n = n + 1
		block.guideQuest[n] = tonumber(line.quest)
		block.guideDone[n] = line.done and true or nil
		local before = wasDone[n]
		wasDone[n] = line.done and true or false
		if line.done and sameStep and before == false and not line.skip and not block.guideHand[n] and not flash then
			flash = n
		end
		local shade = line.done and 0.55 or 0.95
		local top = y
		-- (a goal's words in the quest titles' column, its box in the marks' column left of it)
		y = PutLine(block, n, GuideText(block, line), y, textWidth, false, shade, shade, shade, false)
		if line.box then
			boxes = boxes + 1
			local b = GuideBox(block, boxes)
			b.line, b.n = line, n
			b.tick:SetShown(line.done and true or false)
			b:ClearAllPoints()
			b:SetPoint("TOP", block, "TOPLEFT", TEXT_X / 2 - 1, -top - 1)
			b:SetFrameLevel(layer:GetFrameLevel() + 1)   -- (over the link layer: its tick its own)
			b:Show()
		end
	end
	y = GUIDE.Note(block, layer, data.note, y, textWidth)   -- (2.1.63: the step's note under its goals)
	-- (Guide: Next Steps) the guide's next steps under the current one, dimmed, each led by its number; no box: they
	-- are not the step yet
	local want = math.floor(tonumber(M.db and M.db.guideNext) or 0)
	for s, step in ipairs(want > 0 and data.upcoming or {}) do
		if s > want then
			break
		end
		y = y + (s == 1 and TITLE_GAP or 0)
		for j, line in ipairs(step.lines or {}) do
			n = n + 1
			local text = type(line) == "table" and GuideText(block, line) or tostring(line)
			local shown = j == 1 and (tostring(step.n) .. "  " .. text) or text
			y = PutLine(block, n, shown, y, width, false, 0.55, 0.55, 0.55, false)
		end
	end
	-- (its lines the layer's, so their links answer; a quest's block later keeps them there, the layer mouse-off)
	if t:GetParent() ~= layer then
		t:SetParent(layer)   -- (the title too: its step count's link, GUIDE.Title)
	end
	for i = 1, n do
		local fs = block.lines[i]
		if fs and fs:GetParent() ~= layer then
			fs:SetParent(layer)
			fs.dash:SetParent(layer)
		end
	end
	if flash and block.lines[flash] then
		Motion.Flash(block, block.lines[flash])
	end
	HideBoxes(block, boxes + 1)
	HideLines(block, n + 1)
	y = math.max(y, item.itemLink and ITEM_SIZE + 4 or 0)
	block:SetHeight(y)
	block:Show()
	return y
end

-- A section's header in the list ("Quests", "Professions"): in the kit's
-- look the chat's heading (0.24.0: its name in small caps at the left, how
-- many it holds beside it, a hairline under it; the kit's band is gone with
-- the stone), a thin gold line under the centred name otherwise
local SECTION_H = 24
local sections = {}

-- (2.1.55, Modules/QuestTrackerPad.lua: the pad's stops on the tracker) the tracker's shown parts: its section
-- headings (a guide's with its Back and Skip arrows) and its blocks (a quest's, a recipe's, a guide's step)
function M.PadParts()
	local out = {}
	for key, row in pairs(sections) do
		if row:IsVisible() then
			out[#out + 1] = { kind = "section", key = key, top = row, bottom = row, click = row.toggle or row,
				back = row.navBack and row.navBack:IsShown() and row.navBack or nil,
				skip = row.navSkip and row.navSkip:IsShown() and row.navSkip or nil }
		end
	end
	for key, block in pairs(blocks) do
		if block:IsVisible() then
			out[#out + 1] = { kind = "block", key = key, top = block, bottom = block, click = block, questID = block.questID }
		end
	end
	return out
end

-- A collapse toggle: the Configurator's flat plus / minus (Art.Flat):
-- `IsCollapsed()` picks the glyph, `OnClick` flips the state
local ToggleLit = Perf.Shared("OnEnter / OnLeave on the Quest Tracker's toggles", function(toggle)
	toggle.lit = toggle:IsMouseOver() and true or nil
	toggle.Refresh()
end, "script")

local function MakeToggle(parent, size, IsCollapsed, OnClick)
	local toggle = CreateFrame("Button", nil, parent)
	toggle:SetSize(size, size)
	function toggle.Refresh()
		local collapsed = IsCollapsed()
		-- (in the Book's frame the drawing's round button, a chevron on it: up while open)
		if not Art.Coin(toggle, collapsed and "down" or "up", toggle.lit, false, size + 2) then
			Art.Flat(toggle, collapsed and "plus" or "minus", toggle.lit)
		end
	end
	Perf.SetScript(toggle, "OnClick", OnClick)
	Perf.SetScript(toggle, "OnEnter", ToggleLit)   -- (our own button: its scripts, not hooks)
	Perf.SetScript(toggle, "OnLeave", ToggleLit)
	toggle.Refresh()
	return toggle
end

-- A section folded away (user, 2026-09-23: Quests and Professions each with
-- a minus like All Objectives'), kept per section key
local function SectionCollapsed(key)
	local c = M.db and M.db.collapsedSections
	return type(c) == "table" and c[key] == true
end

local function Section(key, label, count)
	local row = sections[key]
	if not row then
		row = CreateFrame("Frame", nil, content)
		row:SetHeight(SECTION_H)
		row:EnableMouse(false)
		row.line = row:CreateTexture(nil, "ARTWORK")
		row.line:SetHeight(1)
		row.line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 1)
		row.line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
		-- the name over the row (a child frame draws over its parent's regions)
		local layer = CreateFrame("Frame", nil, row)
		layer:SetAllPoints(row)
		layer:SetFrameLevel(row:GetFrameLevel() + 6)
		row.text = layer:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
		-- how many it holds, beside its name (the chat's look)
		row.count = layer:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
		row.count:SetPoint("LEFT", row.text, "RIGHT", 6, 0)
		row.toggle = MakeToggle(layer, 14, function() return SectionCollapsed(key) end, function()
			local c = type(M.db.collapsedSections) == "table" and M.db.collapsedSections or {}
			M.db.collapsedSections = c
			c[key] = not c[key] or nil
			MelloUI:NotifySettingChanged(M.name, "collapsedSections", c)
		end)
		sections[key] = row
		Art.sectionRows[#Art.sectionRows + 1] = row
	end
	Art.SectionLook(row)   -- (lk-12: the skin's heading look)
	local paper = Art.Paper()
	-- the line: the whisper window's hairline (the palette's border)
	PaintKey(row.line, "border", "fill", 1)
	-- the header font (Fonts' title face), as on the title: the base font
	-- first (the face keeps the size it was given, so a Text Size change must
	-- reach it)
	local Kit = MelloUI.Kit
	if Kit and Kit.TitleFont and MelloUI.Kept.fontSavedOf and MelloUI.Kept.fontSavedOf[row.text] then
		pcall(Kit.TitleFont, Kit, row.text, false)
	end
	StyleText(row.text, TitleSize())
	-- (2.1.117) in the Book's frame on the drawing's section plate: the standard's face and the plate's ink
	local plated = Art.SectionPlated(row, label, TitleSize())
	if not plated and Kit and Kit.TitleFont then
		pcall(Kit.TitleFont, Kit, row.text, true, true)   -- (its size is Text Size's)
	end
	-- (a heading: the palette's gold, on the paper the title ink)
	Art.Heading(row.text, paper and not plated, plated)
	row.text:ClearAllPoints()
	row.text:SetPoint("LEFT", row, "LEFT", 0, 0)
	local n = tonumber(count)
	if n then
		StyleText(row.count, TitleSize() - 1)
		row.count:SetText(n)
		if plated then
			Art.Heading(row.count, false, true)
		else
			Near.Faded(row.count, paper)
		end
		row.count:Show()
	else
		row.count:Hide()
	end
	row.toggle.Refresh()
	AtEdge(row.toggle, row, 0)
	row.text:SetText(label)
	return row
end

local function WatchedQuests()
	local list = {}
	if not (C_QuestLog and C_QuestLog.GetNumQuestWatches and C_QuestLog.GetQuestIDForQuestWatchIndex) then
		return list
	end
	local ok, n = pcall(C_QuestLog.GetNumQuestWatches)
	n = ok and Plain(n) or 0
	for i = 1, n do
		local okI, id = pcall(C_QuestLog.GetQuestIDForQuestWatchIndex, i)
		id = okI and Plain(id) or nil
		if id and id > 0 then
			list[#list + 1] = id
		end
	end
	return list
end

local function Rebuild()
	if sizing then
		return   -- stays dirty: the rebuild follows the release
	end
	dirty = false
	if not (frame and M.isEnabled) then
		return
	end
	-- (2.1.39) while Questie's own tracker is on, this one steps aside (Core/Overlaps.lua's questTracker; Questie's is
	-- dressed in MelloUI's look: Core/QuestieLook.lua) -- all but a leveling guide's steps and the tracked recipes
	-- (the user: "Yes, dock them too"; the recipes only where Questie's tracker cannot list them: before 12.6), docked
	-- on Questie's (Dock)
	local OV = rawget(MelloUI, "Overlaps")
	local by = type(OV) == "table" and type(OV.By) == "function" and OV.By("questTracker") or nil
	local aside = by ~= nil
	local recipes = TrackedRecipes()
	local QK = aside and rawget(MelloUI, "QuestieLook")
	if type(QK) == "table" and type(QK.TracksRecipes) == "function" and QK.TracksRecipes() then
		recipes = {}   -- (Questie 12.6 on lists them itself, in MelloUI's look: never twice)
	end
	local docks = aside and (GUIDE.data or #recipes > 0) and true or false
	local base = docks and rawget(_G, "Questie_BaseFrame") or nil
	base = base and base:IsShown() and base or nil
	-- (2.1.53) Questie's out of sight with nothing to list: the docked ones on their own (Dock)
	-- (another addon's tracker, OneMoreQuest's: nothing docks on it, so they stand on their own)
	local alone = docks and not base and (by ~= "Questie"
		or type(QK) == "table" and type(QK.Empty) == "function" and QK.Empty()) or false
	if base ~= Dock.base then
		Dock.base = base
		header:SetShown(not base)
		Art.HeadLay(Art.BookOn(looks.kit), true)   -- (its height: 1 while docked)
		if frame.grip then
			frame.grip:SetShown(not base)   -- (docked: Questie's size)
		end
		if looks.kit and looks.kit.hair then
			looks.kit.hair:SetShown(not base)
		end
		if not base then
			Dock.width = nil
			last.valid = false
			Place()
		end
	end
	if base then
		Dock.Lay()
	end
	-- scrolled to the end: the view follows the list's end when it grows
	local wasMax = MaxScroll()
	local atEnd = wasMax > 0 and scrollOffset >= wasMax - 1
	local width = ContentWidth()
	local followedID
	if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
		local ok, id = pcall(C_SuperTrack.GetSuperTrackedQuestID)
		followedID = ok and Plain(id) or nil
	end
	-- (the game tracking Route's own pin for the quest: still followed)
	if followedID == nil or followedID == 0 then
		followedID = RoutePinned() or followedID
	end
	-- (a quest focused from a guide's line, followed no longer or another since: the player's now, never let go by us)
	if Act.guideFocus and followedID ~= Act.guideFocus then
		Act.guideFocus = nil
	end
	local quests = aside and {} or WatchedQuests()
	-- a block per quest (keyed by its ID) and per recipe ("r<id>/<recraft>"),
	-- the same block for the same entry across rebuilds
	local function RecipeKey(entry)
		return "r" .. entry.id .. (entry.recraft and "/1" or "/0")
	end
	-- a folded section keeps its header only: its blocks are let go
	local questsOpen = not SectionCollapsed("quests")
	local recipesOpen = not SectionCollapsed("professions")
	-- the followed quest on top, then the nearest (Nearest first, above; the
	-- watch order while it is off or no place is known)
	local guide = GUIDE.data
	local guideOpen = guide and not SectionCollapsed("guide")
	Near.Order(quests, followedID, questsOpen, guideOpen and guide or nil)
	if Hold.on then
		Hold.Order(quests)   -- (2.1.101: in a fight held still, the order the fight began with)
	end
	local keep = { guide = guideOpen or nil }
	for _, id in ipairs(quests) do
		keep[id] = questsOpen or nil
	end
	for _, entry in ipairs(recipes) do
		keep[RecipeKey(entry)] = recipesOpen or nil
	end
	local listMotion = Motion.List(questsOpen)
	for key, block in pairs(blocks) do
		if not keep[key] then
			blocks[key] = nil
			if not (listMotion and Motion.Fold(key, block)) then
				ReleaseBlock(block)
			end
		end
	end
	for _, row in pairs(sections) do
		row:Hide()
	end
	local y = 0
	local function Head(key, label, count, cog, nav)
		local row = Section(key, label, count)
		SectionCog(row, cog)
		GUIDE.Nav(row, nav)
		-- (the heading's name stops before its buttons, cut short on one line: the fold button, the cog, the step
		-- arrows each keep their own room)
		local room = width - 14 - 6
		if row.cog and row.cog:IsShown() then
			room = room - 20
		end
		if row.navBack and (row.navBack:IsShown() or row.navSkip:IsShown()) then
			room = room - 36
		end
		local free = room
		if row.plated then
			room = room - 2 * 14   -- (the plate's two ends round the name)
		end
		if row.count:IsShown() then
			room = room - 6 - (MelloUI.Safe.Number(row.count:GetStringWidth()) or 0)
		end
		row.text:SetWordWrap(false)
		row.text:SetJustifyH("LEFT")
		row.text:SetWidth(0)
		local natural = MelloUI.Safe.Number(row.text:GetStringWidth()) or 0
		row.text:SetWidth(math.max(1, math.min(natural + 1, room)))
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
		row:SetWidth(width)
		row:Show()
		Art.SectionPlate(row, width, free)
		y = y + SECTION_H + 4
	end
	local function Put(key, fill, ...)
		local block = blocks[key] or NewBlock()
		blocks[key] = block
		block:ClearAllPoints()
		block:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
		block:SetWidth(width)
		local ok, h = pcall(fill, block, ...)
		if not ok then
			h = 0
			block:Hide()
		end
		if listMotion then
			Motion.Place(key, block, y)
		end
		Motion.listY[key] = y
		y = y + h + BLOCK_GAP
	end
	-- a guide's steps on top (GUIDE, above)
	if guide then
		Head("guide", guide.section or "Guide", #(guide.lines or {}), guide.cog, guide.nav)
		if guideOpen then
			Put("guide", FillGuideBlock, guide, width)
		end
		y = y + 2
	end
	if #quests > 0 then
		Head("quests", QUESTS_LABEL or "Quests", #quests)
		for _, id in ipairs(questsOpen and quests or {}) do
			Put(id, FillBlock, id, width, followedID)
		end
		local final = questsOpen and blocks[quests[#quests]]
		if final and final.medalOn then
			final.medalRule.slot:Hide()   -- (the drawing: a rule between two quests, none under the last)
		end
	end
	if #recipes > 0 then
		if #quests > 0 then
			y = y + 2
		end
		Head("professions", TRADE_SKILLS or "Professions", #recipes)
		for _, entry in ipairs(recipesOpen and recipes or {}) do
			Put(RecipeKey(entry), FillRecipeBlock, entry, width)
		end
	end
	contentHeight = math.max(0, y - BLOCK_GAP)
	content:SetHeight(math.max(1, contentHeight))
	local entries = #quests + #recipes + (guide and 1 or 0)

	-- the frame's height: the header and the list, up to the height allowed
	local collapsed = M.db.collapsed and not base   -- (docked: no title row, nothing to fold it by)
	local headH = base and 0 or headRow.foot
	clip:SetShown(not collapsed)
	local listH = collapsed and 0 or math.min(contentHeight, MaxHeight() - headH - INSET * 2)
	local total = headH + (collapsed and 6 or (INSET + listH + INSET))
	frame:SetHeight(math.max(headH + 6, total))
	if base then
		Dock.Lay()   -- (its height known: under Questie's, or on top of it)
	end
	-- nothing watched: nothing shown, as the game's tracker; in Edit Mode the
	-- game's own is out to be moved, and this one waits; (2.1.39; the user, 2026-11-10: "Questie Function but our
	-- Look ... if questie has a quest tracker, i want its functions and layout, but our Look and feel") while Questie's
	-- own tracker is on, only docked (above), or (2.1.53) on its own while Questie's has nothing to list
	frame:SetShown(entries > 0 and not inEditMode and (not aside or base ~= nil or alone))
	Motion.ListDone(questsOpen, entries > 0)   -- (1.2.0: after the show: the first list shown makes it ready)
	-- the view stays where it was (clamped to the new length), or at the
	-- end when it was there
	SetOffset(atEnd and math.huge or scrollOffset)
	-- (2026-11-17: the guide section scrolled off the top and left there) a guide's new step, or the guide section
	-- newly shown: back to the top, unless the player scrolled by hand in the last few seconds
	if GUIDE.toTop then
		GUIDE.toTop = nil
		if guide and not (M.handScrolled and GetTime() - M.handScrolled < 5) then
			SetOffset(0)
		end
	end
	-- (Act.Reveal) a quest focused from a guide's line: scrolled to when out of view, its title lit; the guide section
	-- kept in view (the top) whenever the quest fits below it
	local reveal = GUIDE.reveal
	GUIDE.reveal = nil
	local shown = reveal and blocks[reveal]
	local at = shown and Motion.listPrev[reveal]
	if at and not collapsed then
		local visible = clip:GetHeight() or 0
		local h = shown:GetHeight() or 0
		if at + h <= visible then
			SetOffset(0)
		elseif at < scrollOffset or at + h > scrollOffset + visible then
			SetOffset(at - SECTION_H - 4)
		end
		Motion.Flash(shown)
	end
	-- a quest done or further on since its places were found: found again;
	-- Route's 'where' asked for while the tracker shows quests (Nearest first)
	Near.AfterFill()
	Near.Want()
	if Hold.on then
		Hold.Check()   -- (2.1.101: each held item still under its secure button, or that button's own picture)
	end
end

-- One rebuild a frame at most, whatever number of events came. Driven from
-- the event frame (always shown), not the tracker: a tracker hidden because
-- nothing is watched must still wake up when a quest is watched.
local eventFrame = CreateFrame("Frame")

local function Tick(self)
	Perf.SetScript(self, "OnUpdate", nil)
	if dirty then
		Rebuild()
	end
end

local function MarkDirty()
	dirty = true
	Perf.SetScript(eventFrame, "OnUpdate", Tick)
end
Near.MarkDirty = MarkDirty
Motion.Dirty = MarkDirty

--------------------------------------------------------------------------------
-- (2.1.101; players: quest items "not usable from the Quest Tracker, mostly while in combat", the user's pick "Items
-- hold still") A fight held still. As it starts (PLAYER_REGEN_DISABLED: still out of the lockdown) every quest item
-- in the list's view gets a secure button of its own over it -- on UIParent, the item's place and size copied, never
-- anchored to the list (a frame a protected one hangs on could not move in the fight) -- and the list keeps the order
-- the fight began with and does not scroll, so each item stays under its button. One whose item moved or went (a line
-- grew, the list folded) shows the item's own picture where it stood: what you see is what a click uses. At the
-- fight's end the buttons go and the list is itself again; the pointer already on an item takes the usual one at once
--------------------------------------------------------------------------------

-- a list put in order by `before` (an insertion, stable): no table.sort in this file -- an order function with a
-- tolerance is not one (Nearest First's rule, v140/tracker S1)
function Hold.Sort(list, before)
	for i = 2, #list do
		local v, j = list[i], i - 1
		while j >= 1 and before(v, list[j]) do
			list[j + 1] = list[j]
			j = j - 1
		end
		list[j + 1] = v
	end
end

function Hold.Enter(self)
	if self.inline and not self.icon:IsShown() then
		Art.ItemLit(self.inline, true)
	end
	if self.link then
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
		GameTooltip:Show()
	end
end

function Hold.Leave(self)
	GameTooltip:Hide()
	if self.inline then
		Art.ItemLit(self.inline, false)
	end
end

function Hold.Button(i)
	local b = Hold.buttons[i]
	if b then
		return b
	end
	b = CreateFrame("Button", "MelloUIQuestTrackerHeld" .. i, UIParent, "SecureActionButtonTemplate")
	b:SetAttribute("type", "item")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints(b)
	b.icon:Hide()
	Perf.SetScript(b, "OnEnter", Hold.Enter)
	Perf.SetScript(b, "OnLeave", Hold.Leave)
	b:Hide()
	Hold.buttons[i] = b
	return b
end

function Hold.Begin()
	if Hold.on or InCombatLockdown() then
		return
	end
	if not (frame and clip and frame:IsVisible() and M.db and M.db.itemButtons) then
		return
	end
	-- (the list's view: an item whose middle is in it; the clip and the items one scale, the tracker's)
	local cl, cb, cw, ch = clip:GetRect()
	if not (cl and cb and cw and ch) then
		return
	end
	local ui = UIParent:GetEffectiveScale()
	local n = 0
	for _, block in pairs(blocks) do
		local item = block.item
		if n < Hold.MAX and item and item.itemLink and item:IsVisible() then
			local l, bt, w, h = item:GetRect()
			local cx, cy = l and (l + w / 2), bt and (bt + h / 2)
			if cx and cx >= cl and cx <= cl + cw and cy >= cb and cy <= cb + ch then
				n = n + 1
				local b = Hold.Button(n)
				b:SetScale(item:GetEffectiveScale() / ui)
				b:ClearAllPoints()
				b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, bt)
				b:SetSize(w, h)
				b:SetFrameStrata(item:GetFrameStrata())
				b:SetFrameLevel(item:GetFrameLevel() + 5)
				b:SetAttribute("item", item.itemLink)
				b.icon:SetTexture(item.icon:GetTexture())
				b.icon:Hide()
				b.inline, b.link, b.l, b.b, b.dimmed = item, item.itemLink, l, bt, nil
				b:Show()
			end
		end
	end
	if n == 0 then
		return
	end
	-- the order the fight began with: each quest's place in the list now
	local at, rank = {}, {}
	for key in pairs(blocks) do
		if type(key) == "number" and Motion.listY[key] then
			rank[#rank + 1] = key
		end
	end
	Hold.Sort(rank, function(a, b) return Motion.listY[a] < Motion.listY[b] end)
	for i, id in ipairs(rank) do
		at[id] = i
	end
	Hold.n, Hold.order, Hold.on = n, at, true
end

-- the quests in the order the fight began with (one watched since: after them, as Nearest First put it)
function Hold.Order(quests)
	local at = Hold.order
	if not at then
		return
	end
	local pos = {}
	for i, id in ipairs(quests) do
		pos[id] = i
	end
	Hold.Sort(quests, function(a, b)
		local ia, ib = at[a], at[b]
		if ia and ib then
			return ia < ib
		elseif ia or ib then
			return ia ~= nil
		end
		return pos[a] < pos[b]
	end)
end

-- after a rebuild in the fight: each held item still under its button (its own look), else the button's picture
function Hold.Check()
	for i = 1, Hold.n do
		local b = Hold.buttons[i]
		local it = b.inline
		if it and it.itemLink ~= b.link then
			-- (its row another quest's now: given back as it was)
			if b.dimmed then
				it:SetAlpha(1)
			end
			b.inline, b.dimmed, it = nil, nil, nil
		end
		local here = false
		if it and it:IsVisible() then
			local l, bt = it:GetLeft(), it:GetBottom()
			here = l ~= nil and bt ~= nil and math.abs(l - b.l) < 1 and math.abs(bt - b.b) < 1
		end
		b.icon:SetShown(not here)
		if it then
			it:SetAlpha(here and 1 or 0)   -- (moved: its picture is the held button's now -- never two of it)
			b.dimmed = not here or nil
		end
	end
end

function Hold.End()
	if not Hold.on then
		return
	end
	if InCombatLockdown() then
		C_Timer.After(0.5, Hold.End)   -- (the lockdown not lifted yet)
		return
	end
	for i = 1, Hold.n do
		local b = Hold.buttons[i]
		b:Hide()
		b:ClearAllPoints()
		b.icon:Hide()
		if b.inline then
			b.inline:SetAlpha(1)
			Art.ItemLit(b.inline, false)
		end
		b.inline, b.link, b.dimmed = nil, nil, nil
	end
	Hold.n, Hold.on, Hold.order = 0, false, nil
	MarkDirty()
	-- (the pointer already on an item as the fight ends: the usual secure button over it at once, no move off and back)
	for _, block in pairs(blocks) do
		local item = block.item
		if item and item.itemLink and item:IsVisible() and item:IsMouseOver() then
			AttachOverlay(item)
			break
		end
	end
end
M.Hold = Hold   -- (the tests)
-- (2.1.52) an objective's line in this tracker while it shows (Core/QuestMoments.lua flies an item picked up to it)
M.objLines = M.objLines or {}
function M:ObjectiveLine(questID, index)
	local lines = self.objLines[questID]
	local fs = lines and lines[index]
	if fs and fs:IsVisible() then
		return fs
	end
	return nil
end

M.SlashWords = { progress = Motion.Preview }   -- (0.21.3: /mello tracker progress)
M.Plays = { progress = function() return Motion.Preview(), Motion.PREVIEW.AFTER end }   -- (2.1.20, the Animations page)
M.Motion = Motion   -- (the tests')

-- a guide's step items published, or none (nil): the guide block's item button laid again (GUIDE.Item)
MelloUI:On("guideitem", function(data)
	GUIDE.items = type(data) == "table" and data or nil
	MarkDirty()
end)

-- a guide's steps published, or taken away (nil): the list rebuilt (GUIDE)
MelloUI:On("guide", function(data)
	local was = GUIDE.data
	GUIDE.data = type(data) == "table" and data or nil
	if GUIDE.data and not (was and was.title == GUIDE.data.title) then
		GUIDE.toTop = true   -- (the guide section shown, or its step changed: Rebuild scrolls to the top)
	end
	-- (a quest focused from a guide's line: let go once the guide moves on to another step, only while it is still
	-- the one followed -- the step's pin leads again; a quest the player followed since is theirs)
	local id = Act.guideFocus
	if id and not (was and GUIDE.data and was.title == GUIDE.data.title) then
		Act.guideFocus = nil
		-- (only while the game itself still follows it: let go as a click on its mark lets go, Act.Follow, and the
		-- step's pin followed again. A quest Route holds through its own pin is left alone: letting go of that would
		-- take the pin the guide just laid for its new step with it)
		local ST = C_SuperTrack
		local okC, current = pcall(ST and ST.GetSuperTrackedQuestID)
		if okC and Plain(current) == id then
			Act.Follow(id)
			local okH, has = pcall(C_Map.HasUserWaypoint)
			if okH and Plain(has) and ST.SetSuperTrackedUserWaypoint then
				pcall(ST.SetSuperTrackedUserWaypoint, true)
			end
		end
	end
	MarkDirty()
end, "Quest Tracker guide")

-- (/route guide dump) the guide section as the tracker holds it: its lines published (nil: none), shown, the offset
function M.GuideState()
	local data = GUIDE.data
	local row = sections and sections.guide
	return data and #(data.lines or {}) or nil, (row and row:IsVisible()) and true or false, scrollOffset
end

-- (Act.FocusFromGuide) the quest's block brought into view: the Quests section and the tracker unfolded, the list
-- scrolled to it and its title lit at the next rebuild
function Act.Reveal(id)
	local c = M.db and M.db.collapsedSections
	if type(c) == "table" and c.quests then
		c.quests = nil
		MelloUI:NotifySettingChanged(M.name, "collapsedSections", c)
	end
	if M.db and M.db.collapsed then
		M.db.collapsed = false
		MelloUI:NotifySettingChanged(M.name, "collapsed", false)
	end
	GUIDE.reveal = id
	MarkDirty()
end

--------------------------------------------------------------------------------
-- Building the frame
--------------------------------------------------------------------------------

local function Build()
	if frame then
		return
	end
	frame = CreateFrame("Frame", "MelloUIQuestTracker", UIParent)
	-- MEDIUM, over the minimap's column (user, 2026-09-26: "Quest Tracker
	-- should have the Priority there"): the cluster and every part of the
	-- column are LOW, and the cluster is toplevel -- a click in it lifted the
	-- whole column over a LOW tracker until /reload. Strata beats level, so
	-- no click or re-skin puts a column part over it; its children, the kit's
	-- look and the item button (which copies it) are MEDIUM with it, and the
	-- Services tray (DIALOG) still opens above it.
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	frame:EnableMouseWheel(true)
	Perf.SetScript(frame, "OnMouseWheel", function(_, delta) Scroll(delta) end)
	Place()

	header = CreateFrame("Button", nil, frame)
	header:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	header:SetHeight(HEADER_H)
	header:SetFrameLevel(frame:GetFrameLevel() + 4)
	-- the title and the toggle on a layer ABOVE the title plate: the plate is
	-- a child frame of the header, which would draw over the header's own
	-- regions (the title was hidden behind it)
	local textLayer = CreateFrame("Frame", nil, header)
	textLayer:SetAllPoints(header)
	textLayer:SetFrameLevel(header:GetFrameLevel() + 8)
	header.text = textLayer:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormalLarge")
	header.text:SetPoint("CENTER", header, "CENTER", 0, 0)
	header.text:SetText(TRACKER_ALL_OBJECTIVES or "All Objectives")
	-- (the title: the palette's gold, as the section names under it and every
	-- kit window's title, kept by the paint registry; on the paper the title
	-- ink -- both ApplyLook's, Art.Heading)
	-- the collapse toggle, the kit's minus / plus, on the title plate's
	-- right gem (placed by ApplyLook)
	local toggle = MakeToggle(textLayer, 16, function() return M.db.collapsed end, function()
		M.db.collapsed = not M.db.collapsed
		MelloUI:NotifySettingChanged(M.name, "collapsed", M.db.collapsed)
	end)
	toggle:SetPoint("RIGHT", header, "RIGHT", -4, 0)
	header.toggle, header.ToggleIcon = toggle, toggle.Refresh
	-- Nearest First (user, 2026-09-26: "there is a toggle on the tracker
	-- plate"): the flat arrow, lit while on (placed by ApplyLook, drawn by
	-- Near.RefreshToggle)
	local nearest = CreateFrame("Button", nil, textLayer)
	nearest:SetSize(16, 16)
	nearest:SetPoint("LEFT", header, "LEFT", 4, 0)
	Perf.SetScript(nearest, "OnClick", Near.OnToggleClick)
	Perf.SetScript(nearest, "OnEnter", Near.OnToggleEnter)
	Perf.SetScript(nearest, "OnLeave", Near.OnToggleLeave)
	header.nearest = nearest
	-- (2.1.50) Nearest Turn In: left of the arrow (placed by ApplyLook, drawn by Near.RefreshTurnIn)
	local turnIn = CreateFrame("Button", nil, textLayer)
	turnIn:SetSize(16, 16)
	turnIn:SetPoint("RIGHT", nearest, "LEFT", -6, 0)
	Perf.SetScript(turnIn, "OnClick", Near.OnTurnInClick)
	Perf.SetScript(turnIn, "OnEnter", Near.OnTurnInEnter)
	Perf.SetScript(turnIn, "OnLeave", Near.OnTurnInLeave)
	header.turnIn = turnIn

	-- moved like every other window in Edit Layout (its plate: dragged,
	-- snapped, the wheel scales it -- user, 2026-09-23: "the mousewheel does
	-- not increase its scale"); it keeps its own place, hung by its top-right
	-- corner (the mover's anchor: a pending place is measured the same way,
	-- and it grows downward from there), and the wheel's scale is its Scale
	-- setting. Glued under the minimap column it stays movable: a place of
	-- its own takes it off the glue, its Reset glues it again (the default:
	-- its unplaced place, nothing written until Save; a size change alone
	-- keeps the glue: KeepsGlue). Hidden with nothing watched, it keeps a
	-- "(hidden)" plate where it would show; switched off, none (`when`).
	if MelloUI.RegisterMover then
		moverEntry = MelloUI:RegisterMover(frame, header, {
			label = "Quest Tracker", page = "QuestTracker", anchor = "TOPRIGHT", placeholder = true, category = "quests",
			min = 0.6, max = 1.6,   -- (its size: this wheel's, kept in M.db.scale; 0.16.0: the Scale slider is gone)
			when = function()
				-- (2.1.39: docked on Questie's tracker, it goes where Questie's goes: Dock)
				return M.isEnabled and not Dock.base and true or false
			end,
			-- (pos: Edit Layout's pending place, its TOPRIGHT from the side of
			-- the screen it stands in, in Core's form -- relPoint none: the
			-- screen's CENTER -- taken when the frame cannot be measured)
			save = function(_, pos)
				if KeepsGlue() then
					M.db.pos = nil
				elseif not SavePosition() and type(pos) == "table" and tonumber(pos.x) and tonumber(pos.y) then
					local rp = SIDE[pos.relPoint] and pos.relPoint or "CENTER"
					M.db.pos = { x = tonumber(pos.x), y = tonumber(pos.y), relPoint = rp ~= "TOPRIGHT" and rp or nil }
				end
				M.db.scale = math.floor(frame:GetScale() * 100 + 0.5) / 100
				last.valid = false   -- (dragged and scaled by the mover: laid again)
				Place()
				MelloUI:NotifySettingChanged(M.name, "pos", M.db.pos)
				MelloUI:NotifySettingChanged(M.name, "scale", M.db.scale)
			end,
			reset = function()
				M.db.pos, M.db.scale = nil, 1
				last.valid = false
				Place()
				MelloUI:NotifySettingChanged(M.name, "pos", nil)
				MelloUI:NotifySettingChanged(M.name, "scale", 1)
			end,
			default = function()
				LayFrame(true)
			end,
			note = function(entry)
				local LS = MelloUI.LayoutSession
				if last.glue ~= nil and not (LS and LS.Pos(entry) and not KeepsGlue()) then
					return "Glued under the minimap. Drag it to give it a place of its own; Reset glues it again."
				end
				return nil
			end,
		})
	end
	-- (1.2.4, el-07) its box in Edit Layout: its own counterparts of the game's tracker's Edit Mode settings, in that
	-- dialog's order (Height, Opacity, Text Size)
	if MelloUI.EditLayoutOptions then
		MelloUI:EditLayoutOptions(frame, { module = M.name, keys = { "maxHeight", "opacity", "textSize" } })
	end
	-- (the header is no handle: its mouse off, clicks go through as over
	-- the rest of the frame -- its buttons keep theirs)
	header:EnableMouse(false)

	clip = CreateFrame("Frame", nil, frame)
	clip:SetPoint("TOPLEFT", header, "BOTTOMLEFT", INSET, -INSET + 4)
	clip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(INSET + THUMB_W + 4), INSET)
	clip:SetClipsChildren(true)
	clip:EnableMouseWheel(true)
	Perf.SetScript(clip, "OnMouseWheel", function(_, delta) Scroll(delta) end)
	Perf.SetScript(clip, "OnSizeChanged", function() SetOffset(scrollOffset) end)

	-- the resize grip, bottom-left (the tracker hangs from its top-right
	-- corner): dragging sets its width and the height it may grow to
	-- (user, 2026-09-23: "the quest window should have the option to be
	-- rescaled"); while it follows the minimap's width, the height only (the
	-- width held by the bounds for the drag, its own Width setting kept)
	frame:SetResizable(true)
	if frame.SetResizeBounds then
		frame:SetResizeBounds(FOLLOW_MIN, HEADER_H + 60, FOLLOW_MAX, 1200)
	end
	local widthHeld = false
	-- (0.25.0) six dots in the palette's trim, a triangle in the bottom-left corner, the selected gold under the
	-- pointer (the game's 1x size grabber, mirrored, until then); 2.1.36: W.SizeGrip, the one grip (the map's too)
	-- (a world without the widgets, as before: the grip all the same, unpainted)
	local Wd = MelloUI.Widgets
	local grip = (type(Wd) == "table" and Wd.SizeGrip)
		and Wd.SizeGrip(frame, { corner = "BOTTOMLEFT", tip = "Drag to size the tracker" }) or CreateFrame("Button", nil, frame)
	Perf.SetScript(grip, "OnMouseDown", function(_, button)
		if button ~= "LeftButton" then
			return
		end
		sizing = true
		last.valid = false   -- (the game sizes it by its points now: laid again after)
		widthHeld = followW ~= nil and frame.SetResizeBounds ~= nil
		if widthHeld then
			frame:SetResizeBounds(followW, HEADER_H + 60, followW, 1200)
		end
		frame:StartSizing("BOTTOMLEFT")
	end)
	Perf.SetScript(grip, "OnMouseUp", function()
		if not sizing then
			return
		end
		sizing = false
		frame:StopMovingOrSizing()
		local w, h = frame:GetWidth(), frame:GetHeight()
		if widthHeld then
			widthHeld = false
			frame:SetResizeBounds(FOLLOW_MIN, HEADER_H + 60, FOLLOW_MAX, 1200)
			M.db.maxHeight = math.floor(h + 0.5)
			MelloUI:NotifySettingChanged(M.name, "maxHeight", M.db.maxHeight)
			return
		end
		M.db.width = math.floor(w + 0.5)
		M.db.maxHeight = math.floor(h + 0.5)
		MelloUI:NotifySettingChanged(M.name, "width", M.db.width)
		MelloUI:NotifySettingChanged(M.name, "maxHeight", M.db.maxHeight)
	end)
	frame.grip = grip
	content = CreateFrame("Frame", nil, clip)
	content:SetPoint("TOPLEFT", clip, "TOPLEFT", 0, 0)
	content:SetSize(ContentWidth(), 1)

	-- the scroll bar beside the list: the Configurator's list scroll bar (0.19.1,
	-- the user 2026-10-04: "only use the same style as we have in the
	-- Configurator" -- it was the kit's thumb slab): a thin `border` track and
	-- a `trim` thumb, 4 px
	-- (2.1.89; a player on Discord, 2026-11-25: "could you make scroll bar in the quest list window clickable? So far
	-- it's decorative") it was two pictures; now MelloUI's thin scroll bar (W.ThinScrollBar: the same track and
	-- thumb), which takes the mouse -- its thumb dragged or its track clicked, the list follows -- over a strip as
	-- wide as the room kept for it (THUMB_W + 4), so a 4 px bar can be hit
	if type(Wd) == "table" and Wd.ThinScrollBar then
		bar = Wd.ThinScrollBar(frame, 4, THUMB_W + 4)
	else
		-- (a world without the widgets, as the grip above: the bar all the same, its track and thumb painted here)
		bar = CreateFrame("Slider", nil, frame)
		bar:SetOrientation("VERTICAL")
		bar:SetWidth(4)
		local track = bar:CreateTexture(nil, "BACKGROUND")
		track:SetAllPoints(bar)
		PaintKey(track, "border", "fill", 1)
		bar.thumb = bar:CreateTexture(nil, "ARTWORK")
		bar.thumb:SetWidth(4)
		PaintKey(bar.thumb, "trim", "fill", 1)
		bar:SetThumbTexture(bar.thumb)
	end
	bar:SetPoint("TOP", clip, "TOPRIGHT", THUMB_W / 2 + 3, 0)
	bar:SetPoint("BOTTOM", clip, "BOTTOMRIGHT", THUMB_W / 2 + 3, 0)
	bar:SetFrameLevel(frame:GetFrameLevel() + 6)
	bar:Hide()
	Perf.SetScript(bar, "OnValueChanged", function(self, value)
		if self.laying then
			return
		end
		M.handScrolled = GetTime()   -- (the player's own scroll, as the wheel's: Scroll)
		SetOffset(Plain(value) or 0)
	end)

	ApplyLook()
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local EVENTS = {
	"QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_WATCH_UPDATE", "QUEST_ACCEPTED",
	"QUEST_REMOVED", "QUEST_TURNED_IN", "SUPER_TRACKING_CHANGED", "PLAYER_ENTERING_WORLD",
	"ZONE_CHANGED_NEW_AREA", "BAG_UPDATE_COOLDOWN",
	-- the professions section: a recipe tracked or untracked, reagents gained
	"TRACKED_RECIPE_UPDATE", "BAG_UPDATE_DELAYED",
}

Perf.SetScript(eventFrame, "OnEvent", function(_, event, unit)
	if event == "UNIT_QUEST_LOG_CHANGED" and unit ~= "player" then
		return
	end
	-- (2026-10-24, the user's /melloperf on retail: the tracker rebuilt 7.4 times a second, 2.1 ms and 80 KB each --
	-- retail sends BAG_UPDATE_COOLDOWN at nearly every cooldown, every cast's own: only the shown quest items'
	-- cooldowns are drawn again, the list stays)
	if event == "BAG_UPDATE_COOLDOWN" then
		for _, block in pairs(blocks) do
			local item = block.item
			if item and (item.logIndex or item.itemID) and item:IsShown() then
				ItemCooldown(item)
			end
		end
		return
	end
	MarkDirty()
end)

-- (1.2.4, el-07; the user, 2026-10-29: "the objective tracker by either clicking on it in edit mode or edit layout
-- does not have the opacity slider aswell") While Edit Mode is open the game's tracker stands in this one's place, and
-- a click on it opens the game's own dialog: Height, Opacity, Text Size. Its Height reaches this tracker already (a
-- Height of "Edit Mode's"); an Opacity or a Text Size the player changed there and saved is taken over when Edit Mode
-- has closed, into this tracker's own Background Opacity and Text Size (the one store). The active layout's values are
-- read as Edit Mode opens and again a frame after it closed (its saved layouts, MelloUI:EditModeSystemSettings: never
-- written, none of Edit Mode's code run), in the dialog's own terms (the game's display table); a value that changed
-- is set when the layout is the same or one saved there (a preset's changes are saved as a new layout: wowsim,
-- 2026-10-29); a switch to a layout that was there already gives nothing.
Art.EDIT_MODE = { Opacity = "opacity", TextSize = "textSize" }

-- the saved layouts' names as a set (the presets are not among them); nil when they cannot be read plainly
function Art.LayoutNames()
	local get = C_EditMode and C_EditMode.GetLayouts
	local ok, info = false, nil
	if get then
		ok, info = pcall(get)
	end
	if not (ok and type(info) == "table" and type(info.layouts) == "table") then
		return nil
	end
	local names = {}
	for _, layout in ipairs(info.layouts) do
		local name = type(layout) == "table" and Plain(layout.layoutName)
		if type(name) == "string" then
			names[name] = true
		end
	end
	return names
end

-- the game's tracker's Opacity (0..100) and Text Size (12..20) in the active layout, as Edit Mode's dialog shows them,
-- and that layout's name; nil when they cannot be read plainly
function Art.EditModeValues()
	local S, T = Enum and Enum.EditModeSystem, Enum and Enum.EditModeObjectiveTrackerSetting
	local system = S and S.ObjectiveTracker
	if Secret(system) or type(system) ~= "number" or type(T) ~= "table" or not MelloUI.EditModeSystemSettings then
		return nil
	end
	local ok, values, _, name = pcall(MelloUI.EditModeSystemSettings, MelloUI, system)
	if not (ok and type(values) == "table") then
		return nil
	end
	local DI = rawget(_G, "EditModeSettingDisplayInfoManager")
	local infos = type(DI) == "table" and type(DI.systemSettingDisplayInfo) == "table" and DI.systemSettingDisplayInfo[system]
	local out = { name = Plain(name) }
	for setting, key in pairs(Art.EDIT_MODE) do
		local id = T[setting]
		local raw = id ~= nil and Plain(values[id]) or nil
		if type(raw) == "number" then
			local shown = raw
			for _, info in ipairs(type(infos) == "table" and infos or {}) do
				if type(info) == "table" and info.setting == id and info.ConvertValueForDisplay then
					local okD, d = pcall(info.ConvertValueForDisplay, info, raw)
					shown = okD and type(Plain(d)) == "number" and d or raw
				end
			end
			out[key] = shown
		end
	end
	return out
end

-- Edit Mode closed: what changed there since `was` (its values and saved layouts as it opened), taken over
function Art.TakeEditMode(was)
	local now = Art.EditModeValues()
	if not (was and now) then
		return
	end
	local saved = type(now.name) == "string" and type(was.layouts) == "table" and not was.layouts[now.name]
	if was.name ~= now.name and not saved then
		return   -- (another layout picked there)
	end
	if type(now.opacity) == "number" and now.opacity ~= was.opacity then
		MelloUI:NotifySettingChanged(M.name, "opacity", math.max(0, math.min(1, now.opacity / 100)))
	end
	if type(now.textSize) == "number" and now.textSize ~= was.textSize then
		MelloUI:NotifySettingChanged(M.name, "textSize", math.max(10, math.min(20, math.floor(now.textSize + 0.5))))
	end
end

function Art.AfterEditMode()
	if inEditMode then
		return   -- (open again already: its next close takes over)
	end
	local was = Art.editWas
	Art.editWas = nil
	if M.isEnabled then
		Art.TakeEditMode(was)
	end
end

-- Edit Mode: the game's tracker comes back to be moved and sized; ours
-- steps aside, then takes the new place and height (told through the kit's
-- one Edit Mode registration, the bus's 'editmode'; audit, 2026-09-24)
local editHooked = false
local function HookEditMode()
	if editHooked then
		return
	end
	editHooked = true
	-- the UI Scale changed (user, 2026-09-24: "UI Scaling Break the UI"):
	-- placed again (a saved place kept on the new screen, the width and the
	-- height taken from the game's tracker, which Edit Mode fits to the new
	-- screen) and rebuilt at that height
	local Kit = MelloUI.Kit
	if Kit and Kit.OnUIScaleChanged then
		Kit:OnUIScaleChanged(function(reason)
			if reason == "uiscale" and M.isEnabled and frame then
				-- out of combat: its quest item button is a secure frame on it
				Kit:WhenOutOfCombat(function()
					if M.isEnabled and not inEditMode and not sizing then
						Place()
						MarkDirty()
					end
				end)
			end
		end)
	end
	MelloUI:On("editmode", function(entering)
		inEditMode = entering
		if M.isEnabled then
			-- (the step-aside first: the game's tracker in, ours out, and back; 2026-10-30, the bus test found el-07's
			-- reads ahead of it, where a failing read would have stopped it)
			SetGameTracker(not entering)
			if frame then
				if entering then
					frame:Hide()
					Near.Want()
				else
					Place()
					MarkDirty()
				end
			end
			-- (el-07) the game's dialog's Opacity and Text Size, taken over a frame after Edit Mode closed
			if entering then
				Art.editWas = Art.EditModeValues()
				if Art.editWas then
					Art.editWas.layouts = Art.LayoutNames()
				end
			elseif Art.editWas then
				C_Timer.After(0, Art.AfterEditMode)
			end
		end
	end, M)
end

-- its parchment sheet switched on or off: ink or colour again (the bus's
-- 'parchment', fired at the end of Kit:SetParchment, where this hooked that
-- function; audit, 2026-09-24, rank 5)
local function OnParchment(area)
	if area == "questTracker" and M.isEnabled then
		-- (0.24.0) the title in ink on the paper, in gold off it (ApplyLook);
		-- the sheet itself is shown and hidden by Kit:SetParchment
		if frame then
			ApplyLook()
		end
		MarkDirty()
	end
end

-- the column under the minimap re-laid (the bus's 'column', MinimapPanel):
-- where nobody placed it, it follows the column's bottom, and the map's
-- width while it matches it (FollowWidth); otherwise Place has the same
-- inputs and leaves the frame as it is. Its list laid again only when it
-- moved or its width changed. Out of combat: its quest item button is a
-- secure frame on it.
local function PlaceForColumn()
	if M.isEnabled and frame and not inEditMode and not sizing then
		local was, wasW, wasG, wasY = last.drop, followW, last.glue, last.glueY
		Place()
		if last.drop ~= was or followW ~= wasW or last.glue ~= wasG or last.glueY ~= wasY then
			MarkDirty()
		end
	end
end

local function OnColumn()
	local Kit = MelloUI.Kit
	if Kit and Kit.WhenOutOfCombat then
		Kit:WhenOutOfCombat(PlaceForColumn, "Quest Tracker column")
	else
		PlaceForColumn()
	end
end

-- The fitted layout's tracker anchor as Edit Mode saved it (the layout of
-- that name, the game's tracker's system): { point, relativeTo,
-- relativePoint, x, y }; nil on its default place or when it cannot be read
-- plainly. Read once an install put the layout in.
local function SavedAnchor(name)
	if type(name) ~= "string" or not (C_EditMode and C_EditMode.GetLayouts) then
		return nil
	end
	local ok, info = pcall(C_EditMode.GetLayouts)
	if not (ok and type(info) == "table" and type(info.layouts) == "table") then
		return nil
	end
	local system = Enum and Enum.EditModeSystem and Enum.EditModeSystem.ObjectiveTracker
	if Secret(system) or type(system) ~= "number" then
		system = 12
	end
	for _, layout in ipairs(info.layouts) do
		local lname = type(layout) == "table" and layout.layoutName
		if not Secret(lname) and lname == name and type(layout.systems) == "table" then
			for _, s in ipairs(layout.systems) do
				local a = type(s) == "table" and not Secret(s.system) and s.system == system and s.anchorInfo
				if type(a) == "table" then
					local p, to, rp, x, y = a.point, a.relativeTo, a.relativePoint, a.offsetX, a.offsetY
					if Secret(s.isInDefaultPosition) or s.isInDefaultPosition ~= false or Secret(p) or Secret(to)
						or Secret(rp) or Secret(x) or Secret(y) or type(p) ~= "string" or type(rp) ~= "string"
						or type(x) ~= "number" or type(y) ~= "number" then
						return nil
					end
					return { point = p, relativeTo = type(to) == "string" and to or "UIParent", relativePoint = rp, x = x, y = y }
				end
			end
			return nil
		end
	end
	return nil
end

-- The installer's answers (the bus's 'installer', heard whether this module
-- is on or not): an install that put the fitted layout in records where it
-- hung the game's tracker (FitPlace), read on the next frame (the install's
-- frame is long already; Edit Mode's saved layouts are a big read). The
-- record it replaced stays as long as the installer's restore point does
-- (Revert stays possible after Keep, until the next install): a revert puts
-- it back; an install that did not put the layout in has nothing to put back.
-- Every other layout MelloUI puts in or makes active records the same way
-- (the bus's 'editmodelayout', Core/EditModeLayout.lua; backlog B1, 0.14.0):
-- /mello layout apply and the reskin switch's one-time layout (fitted, then
-- put in frames later), an alt's answer (made active), and an install's
-- layout that waited for the fight or Edit Mode. The installer's own put
-- comes in the same frame as its 'installed', before it: one read on the
-- next frame under the one key, and 'installed' still keeps the record from
-- before (fitAnchorWas) -- the read has not run yet.
do
	local pendingName = nil   -- the fitted layout's name, its tracker read on the next frame

	local function Record()
		local name = pendingName
		pendingName = nil
		local db = MelloUI:GetModuleDB(M.name)
		if name == nil or type(db) ~= "table" then
			return
		end
		db.fitAnchor = SavedAnchor(name)
		-- (the column laid again on the next frame: the tracker takes it)
		local mp = MelloUI:GetModule("MinimapPanel")
		if mp and mp.LayColumn then
			mp:LayColumn()
		end
	end

	-- that layout's tracker read on the next frame (a put and an install in
	-- one frame: one read; without the kit's NextFrame a one-frame timer, the
	-- read after the first a no-op, pendingName gone)
	local function RecordLater(name)
		pendingName = name
		local Kit = MelloUI.Kit
		if Kit and Kit.NextFrame then
			Kit:NextFrame("Quest Tracker fit place", Record)
		else
			C_Timer.After(0, Record)
		end
	end

	MelloUI:On("editmodelayout", function(_, name)
		if type(name) == "string" then
			RecordLater(name)
		end
	end, "Quest Tracker fit place")

	MelloUI:On("installer", function(what)
		local db = MelloUI:GetModuleDB(M.name)
		if type(db) ~= "table" then
			return
		end
		if what == "installed" then
			local rp = MelloUI.db and MelloUI.db.installer
			local named = type(rp) == "table" and type(rp.layout) == "table" and type(rp.layout.name) == "string"
			if named and rp.layoutPut then
				db.fitAnchorWas = db.fitAnchor or false
				RecordLater(rp.layout.name)
			elseif named and rp.layoutWritten then
				-- handed to Edit Mode but waiting (the fight, Edit Mode open):
				-- its 'put' records it when it goes in; a revert puts back
				-- the record from before
				db.fitAnchorWas = db.fitAnchor or false
			else
				pendingName = nil
				db.fitAnchorWas = nil
			end
		elseif what == "reverted" then
			pendingName = nil
			if db.fitAnchorWas ~= nil then
				db.fitAnchor = db.fitAnchorWas or nil
				db.fitAnchorWas = nil
			end
		end
	end, "Quest Tracker fit place")
end

local listening = false
local function Listen()
	if listening then
		return
	end
	listening = true
	local drawnFrom   -- (the palette table the lines were drawn in: the 'palette' listener below)
	MelloUI:On("parchment", OnParchment, M)
	MelloUI:On("column", OnColumn, M)
	-- a face, a size or the Outline of the Fonts changed (the bus's 'fonts';
	-- the options audit, 0.19.4: it showed only at the next rebuild): the
	-- title at once, the lines and the section headers on the rebuild
	MelloUI:On("fonts", function()
		if M.isEnabled and frame then
			ApplyLook()
			MarkDirty()
		end
	end, M)
	MelloUI:On("language", function()
		if M.isEnabled and frame then
			MarkDirty()
		end
	end, M)
	-- Edit Layout's session let go of it (Save, Discard, a profile): laid
	-- from its settings again (Place waited while it was held)
	MelloUI:On("mover", function(what, entry)
		if what == "released" and entry ~= nil and entry == moverEntry and M.isEnabled and frame
			and not inEditMode and not sizing then
			last.valid = false
			Place()
			MarkDirty()
		end
	end, M)
	-- a palette switch: what PaintKey painted follows by itself; the lines'
	-- colours are read when drawn (StoneColour), so one rebuild. Only for a
	-- new table: the same one (the Kit Colours' Fire) changed no line, as the
	-- paint registry skips it too. Switched off, the switch-on's rebuild
	-- draws the palette in use.
	drawnFrom = MelloUI.Look.Palette()   -- onelook-allow: the palette as the look shows it (its own table per look)
	MelloUI:On("palette", function()
		local P = MelloUI.Look.Palette()   -- onelook-allow: as above
		if P == drawnFrom then
			return
		end
		drawnFrom = P
		if M.isEnabled and frame then
			MarkDirty()
		end
	end, M)
	-- Nearest first: the player moved (Route's 'where', only while asked
	-- for); Route switched on or off (its 'where' asked again, the order and
	-- the distances laid again)
	MelloUI:On("where", Near.OnWhere, Near.OWNER)
	-- (2.1.39; the user, 2026-11-10: "Do not even consider having both Questie Tracker and our own tracker active at the
	-- same time") Questie's tracker switched on or off (told after its own Update: Core/QuestieLook.lua): this one steps
	-- aside or comes back at once
	MelloUI:On("overlap", function(job)
		if job == "questTracker" and M.isEnabled and frame then
			MarkDirty()
		end
	end, M)
	MelloUI:On("module", function(name)
		if name == "Route" then
			Near.wanting = nil
			-- (the quests with no places of their own looked at again)
			Near.poiFor, Near.poiGen = nil, nil
			if M.isEnabled and frame then
				MarkDirty()
			end
		end
	end, Near.OWNER)
end

--------------------------------------------------------------------------------
-- Module lifecycle
--------------------------------------------------------------------------------

function M:OnInit(db)
	self.db = db
end

-- (0.19.8) switched on after the login's PLAYER_ENTERING_WORLD (Core's
-- start-up pass over the login's first frames): that event as it came
function M:OnLoginWorld(...)
	MelloUI:ReplayWorld(eventFrame, ...)
end

function M:OnEnable(db)
	self.db = db
	local again = frame ~= nil   -- (switched on again: Build keeps its frame)
	Build()
	HookEditMode()
	for _, event in ipairs(EVENTS) do
		pcall(eventFrame.RegisterEvent, eventFrame, event)
	end
	pcall(eventFrame.RegisterUnitEvent, eventFrame, "UNIT_QUEST_LOG_CHANGED", "player")
	if not inEditMode then
		SetGameTracker(true)
	end
	ApplyLook()
	frame:Show()
	-- switched on again: placed again for what changed while it was off
	-- (the 'column' it missed: the minimap's width it follows, the column's
	-- drop; review, 2026-09-25), as a 'column' is, after a fight. Place
	-- leaves it as it is when nothing changed.
	if again then
		OnColumn()
	end
	-- the look and the parchment sheet switched: followed live
	Listen()
	MarkDirty()
end

function M:OnDisable()
	eventFrame:UnregisterAllEvents()
	DetachOverlay()
	if frame then
		frame:Hide()
	end
	Near.Want(true)
	SetGameTracker(false)
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	-- (1.2.4, el-07) Background Opacity: the look's alpha alone (dragged in Edit Layout's box: no rebuild a step)
	if key == "opacity" then
		if looks.kit then
			Art.Opacity(looks.kit)
		end
		return
	end
	-- its place or Scale set from outside Edit Layout (its page's Scale or
	-- Reset Position while the mode waits for the Configurator): that wins,
	-- Edit Layout's pending change of it is dropped (Core's rule for a place
	-- written outside it; Save's own writes come after its session is off)
	if (key == "pos" or key == "scale") and moverEntry then
		local LS = MelloUI.LayoutSession
		if LS and LS.Holds(moverEntry) then
			LS.Release(moverEntry)
		end
	end
	if frame and not sizing then
		Place()   -- width, scale; and back on the game's tracker after a drag
	end
	if header and header.ToggleIcon then
		header.ToggleIcon()
	end
	ApplyLook()
	MarkDirty()
end

MelloUI:Profile("QuestTracker", "tracker rebuild", Rebuild)
