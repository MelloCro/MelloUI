--------------------------------------------------------------------------------
-- MelloUI - Config
--
-- The configuration window, opened from its own MelloUI button at the game
-- menu (Escape; not while the game's Gamepad UI is on) or with /mello.
-- Nothing is registered with the Blizzard Settings panel, so there is no
-- entry under Options > AddOns.
--
-- Layout (the rebuild of 0.15.0, the user's decisions of 2026-09-27/28; the
-- shell of 1.2.4, the user's sketch of 2026-10-27 -- docs/plans/
-- configurator-shell.md):
--   the shell           Kit:OwnWindow (Modules/KitWindow.lua, opts.painting):
--                       ONE painting a look (Modern, Default, Oldschool) as
--                       the window's whole ground -- the side column, the
--                       header, the content and the footer on its painted
--                       areas and lines -- the emblem in its painted ring and
--                       "MelloUI" beside it, the drag band, the fit, Escape,
--                       the sounds, the look switch (CONFIG)
--   side column         the fixed entries (Edit Layout while it is there,
--                       Look, Home, Profiles), the search box, then the pages
--                       in groups that fold (W.NavRail twice), from
--                       Core/ConfigLayout.lua's `groups`; MelloUI's version,
--                       its share of the frame and its memory at the foot
--   header              the page's title and flavour, its switch, its tabs
--                       on the header's line; the close
--   footer              Reset this page (a page that has one), Language,
--                       Preview, Install... (while it is there), Close
--   page                (the content) a picker page's picker and Copy from,
--                       its live preview (Reset and Copy ask first), then on
--                       each tab the
--                       sections in their fixed order (General, Look, Text,
--                       Layout, Behaviour, Sound, Advanced) as a striped
--                       ledger: label left, control right
--   Home                What's new and Your setup side by side, Help under them
--
-- Where every option lives is Core/ConfigLayout.lua's data (MelloUI.
-- ConfigLayout): one R line places a module's setting on a page, a tab and a
-- section, once; a Link line names it on another page (its value and a
-- button to its one place). The modules keep their option schemas as the
-- definitions, e.g.
--     { type = "toggle", key = "unitframes", name = "Unit Frames", desc = "..." },
--     { type = "slider", key = "shade", name = "Brightness", min = 0, max = 1, step = 0.05, percent = true },
--     { type = "dropdown", key = "style", name = "Style", values = { {value="a", label="A"}, ... } },
--     { type = "button", name = "Click, light", hint = "checkboxes, tabs", text = "Play", onClick = function(module, db) ... end },
--     { type = "shape", key = "barShape", name = "The Bar's Shape", get = function(db) return { rows, icons, size, padding } end }
--       (0.19.9: a preview, W.ShapeRow; nothing is set from it)
--     { type = "canvas", key = "designer", name = "Designer", height = 640, build = function(canvas, width) ... end }
--       (0.20.0: a frame the module builds, W.CanvasRow: the Group Frames' Designer; nothing set by the row;
--       `heightAt = function(width)` its height at the width it gets, before `height`: layout C's narrow column)
--     { type = "colour", key = "healthCustom", name = "My Health Colour" }
--       (0.20.0: "#rrggbb", "palette:<key>" or a game colour's name; W.ColourRow, the colour wheel in a flyout)
-- with `parent` / `requires` (a switch of the same module the row hangs on),
-- `new` (the update it came with: its New tag), `free` (applied with UI
-- Modifications off), `get` (a value read another way), `missing` (0.17.0:
-- function() -> a line while this client lacks the setting, its row dimmed
-- with it), `search` (0.17.0: words the search finds the row by but no text
-- shows, e.g. its name before a rename) and `relist` (a bus topic its choices
-- are made again on). A page's side-list entry and header
-- show the `icon` and `flavour` of its layout entry, or of the module it
-- names ("module:<Name>", the registry's), else a question mark.
--------------------------------------------------------------------------------

local ADDON_NAME, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Config")
local hooksecurefunc = Perf.hooksecurefunc

local TEXTURE_PATH = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Textures\\"   -- look-ok: MelloUI's logo (its emblem on the window, never an empty ring)
local LOGO = TEXTURE_PATH .. "LogoIcon.tga"   -- the round emblem of the logo (user, 2026-09-24: new logo, "round_inner")
local LOGO_FULL = TEXTURE_PATH .. "LogoFull.tga"   -- the whole logo, for the home page's header
local ICON = "Interface\\Icons\\"
-- The widgets (switches, dropdowns, sliders, icon boxes, rows and their
-- hover, the colours by palette key): MelloUI.Widgets, Core/Widgets.lua, one
-- set for every own window (audit item 11). It loads right before this file.
-- The sounds ("page", "tab", the switches' clicks, the window's open and
-- close) go through MelloUI:PlayUISound, in Core.lua.
local W = MelloUI.Widgets
local Num = MelloUI.Safe.Number   -- (Core.lua's secret-safe reads, one set for the addon)

-- Core/Widgets.lua is a file an update added, and this client loads the
-- files an update adds only after a full restart (a /reload runs the new
-- code without them): until then the configurator stands down with one
-- line, /mello says it again, and its callers find stand-ins.
if not W then
	local LINE = "MelloUI was updated: restart the game once to finish (/reload does not load the new files)."
	MelloUI:Print(LINE)
	function MelloUI:RefreshConfig() end
	function MelloUI:OpenConfig()
		MelloUI:Print(LINE)
	end
	SLASH_MELLOUI1, SLASH_MELLOUI2 = "/mello", "/melloui"
	SlashCmdList.MELLOUI = function()
		MelloUI:Print(LINE)
	end
	return
end

-- (1.2.4, the shell: the paintings' 3:2 -- docs/plans/configurator-shell.md)
local WINDOW_WIDTH, WINDOW_HEIGHT = 1140, 760
-- The shell (1.2.4; the user's sketch of 2026-10-27, docs/plans/configurator-shell.md: EllesmereUI's closed shell,
-- in MelloUI's own art): ONE painting a look as the whole ground -- the side column, the header, the content and the
-- footer on its painted areas and lines, the emblem in its painted ring (Kit:OwnWindow's opts.painting) -- where
-- only the content changes. Each look's areas as measured on its painting, in UI units from the window's top left:
-- side (the side column's width, to its line), head and foot (the header's and the footer's height, to theirs),
-- footMid (the footer's buttons' middle over the bottom, under its line), brand (the side column's brand: the fixed
-- entries under it), ring and title (the brand's emblem and title: KitWindow lays them), grab (the drag band's foot),
-- headTitle (a page title's size). The functions are filled in where the shell is made (the Window section).
local CONFIG = {
	PAINTING = {
		modern = { file = TEXTURE_PATH .. "Configurator\\Painting_Modern.tga", side = 263, head = 152, foot = 66, footMid = 30,
			brand = 120, ring = { x = 55, y = 55, size = 58 }, title = { x = 104, y = 56, size = 27 }, grab = 112,
			headTitle = 30 },
		default = { file = TEXTURE_PATH .. "Configurator\\Painting_Default.tga", side = 266, head = 142, foot = 86,
			footMid = 39, brand = 118, ring = { x = 55, y = 55, size = 58 }, title = { x = 104, y = 57, size = 24 },
			grab = 108, headTitle = 26 },
		-- (sideWash, 1.2.4 -- the user, 2026-10-27: the side column "hard to read"; their pick B of
		-- oldschool_readable_sketch, "Quiet stone": the stone under the list darkened by the inner panel's colour at
		-- that alpha, its cracks faint, no edge of its own)
		oldschool = { file = TEXTURE_PATH .. "Configurator\\Painting_Oldschool.tga", side = 266, head = 147, foot = 114,
			footMid = 51, brand = 120, ring = { x = 55, y = 55, size = 58 }, title = { x = 104, y = 55, size = 36 },
			grab = 110, headTitle = 40, sideWash = 0.6 },
	},
	COORDS = { 0, 0.75, 0, 1 },   -- (each painting in the left three quarters of its 2048 x 1024 file)
	-- the content inside its area: the page scroll's left past the side line, its right short of the window's edge
	-- (the classic scroll bar in that gutter), its top and bottom off the lines
	SCROLL_IN = 4, SCROLL_RIGHT = 28, SCROLL_GAP = 4,
	-- the header's texts and tabs: their left past the side line, the right kept for the close, the tabs' baseline
	-- over the header's line
	HEAD_IN = 26, HEAD_TOP = 14, HEAD_RIGHT = 24, HEAD_CLOSE = 58, TABS_UP = 10, TAB_GAP = 4,
	-- the side column: its rows' inset, the fixed entries' rows, the list's rows and headers, the foot line
	SIDE_IN = 8, FIXED_ROW = 32, LIST_ROW = 23, LIST_HEAD = 21, TILE_GAP = 5, SIDE_FOOT = 30, CONTENT_LEFT = 270,
	-- (the quiet stone's, spec.sideWash: over the painting's ground, -7 in KitWindow's FLAT.GROUND; its top this far
	-- over the fixed entries, under the brand's line)
	SIDE_WASH_LEVEL = -6, SIDE_WASH_UP = 12,
	FOOT_IN = 26, FOOT_GAP = 12,
}
for _, spec in pairs(CONFIG.PAINTING) do
	spec.coords = CONFIG.COORDS
end
local PAD = 22
local ROW_HEIGHT = W.ROW_HEIGHT                 -- the widgets' typed rows (34)
local SLIDER_ROW_HEIGHT = W.SLIDER_ROW_HEIGHT   -- (40)

-- Palette
-- The configurator's colours, all from the palette (Core.lua, the user's
-- rule of 2026-09-23), by role: each role names a MelloUI.Palette KEY, looked
-- up when it is painted (W.Paint; "Palette-ready", user 2026-09-25: a
-- palette switch puts a new table there, so no colour is held
-- from load). Small reading text (hints, tooltips, flavour) is in `text`,
-- told apart from the labels by its size; muted text only marks what is
-- switched off (the palette's muted is 3.2:1, too faint for small text).
local C = {
	line    = "border",
	accent  = "selectedTrim",
	accent2 = "trim",
	text    = "text",
	sub     = "text",
}

local HOME_FLAVOUR = "Module based interface tweaks for World of Warcraft: Forever."
local PROFILES_META = { icon = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\page_profiles", title = "Profiles",
	flavour = "Your whole setup under one name. Each character keeps its own, and your changes are saved into it as you play." }
-- (2.1.0) the Supporters page under Profiles (CONFIG.BuildSupportersPage)
CONFIG.SUPPORTERS_META = { icon = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\page_supporters",
	title = "Supporters", flavour = "The people who help keep MelloUI going." }
-- (2.1.44) the Addons page after Profiles (CONFIG.BuildAddonsPage; Core/AddonsPage.lua, Core/Integrations.lua)
CONFIG.ADDONS_META = { icon = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\svc_addons", title = "Addons",
	flavour = "The addons MelloUI works with: what it does with each one, and where their settings are." }
local DEFAULT_ICON = ICON .. "INV_Misc_QuestionMark"

-- Shown on the Home page under "What's new". A short list in a player's
-- words; CHANGELOG.md has the whole release. Kept to about eleven short
-- lines: Home shows the newest version in a card one column wide, beside
-- Your setup and above Help. Kept in step with CHANGELOG.md (the user,
-- 2026-10-11: "keep it updated" -- "keep only the last 5"): its newest
-- version on top, the four before it under it (Earlier versions), no more: a
-- new version in, the oldest out. Tools/lint/check_whats_new.py checks it (the
-- suite and release.py).
local CHANGELOG = {
	{ version = "2.1.129", lines = {
		"New: Pathfinding 2.0 Beta. The World Marker leads you to each flight master and boat on the way, with which step you are on (1/3).",
		"Fixed: Route could hitch for a moment when a route was worked out, most of all while another addon kept setting map pins.",
		"Fixed: a route could lead through a wall by a dock or flight master (Stormwind's Park by the harbour), and a new route's light could stay stuck on the map.",
		"Pathfinding 2.0 Beta: routes count on your mount or speed form, so a flight is only taken when it saves time; a place nothing reaches gives up sooner.",
		"Pathfinding 2.0 Beta: boats timed (the wait for the next one you can catch), and routes that keep clear of monster camps (with Questie).",
		"Pathfinding 2.0 Beta: faster searches, and the paths you learn kept lean where the built-in paths already go.",
		"Pathfinding 2.0 Beta: the way to a group or guild member, following them as they move. Right-click their dot on the map, or type /route player Name.",
		"Pathfinding 2.0 Beta: routes can start with your Hearthstone or a Teleport, go round the other faction's towns, and use the ledges you have jumped down.",
		"Pathfinding 2.0 Beta: in a group, see where the others are heading, meet halfway (right-click a portrait), and get arrows to each for a minute after joining. Friends can find you if allowed.",
		"Pathfinding 2.0 Beta: /route quests takes your tracked quests in the quickest order; Ctrl-Shift-click the map (or /route add) for stops of your own.",
		"Pathfinding 2.0 Beta: a Route Planner beside MelloUI's map for your stops, quests in order, your group and recent places; stops show on the game's map too.",
		"Pathfinding 2.0 Beta: the way goes past a repair when your gear is worn, and new flight masters; quests to hand in and pick up; saved routes that go round.",
	} },
	{ version = "2.1.128", lines = {
		"New: Route > Flight Window (off). While you fly you see where you are going, the time left and your gryphon on its way, with a button to land early.",
		"New: the Repair button is a Services group now: the nearest repair, and the anvil, forge, cooking fire or moonwell your professions need.",
		"New: the Trainers group finds your pet trainer, demon trainer or portal trainer too.",
		"New: Block Duels declines duel challenges, with your guild and communities let through if you like.",
		"New: Faster Auto Loot (off) takes everything the moment the loot opens.",
		"New: Screen Effects (Quality of Life > Graphics) sets weather, camera, view distance, grass and spell particles past the game's menus, and can turn off the drunken haze.",
		"New: Game Popups hides the game's yellow popups about unspent talents and items you can open.",
		"Chat: Chat History brings back up to 1000 lines of each tab after a /reload (Minimal Chat View).",
		"Fixed: Quest XP's yellow no longer disappears when your rested XP reaches past it, and it wears the bar's own texture.",
		"Fixed: the route and the marks on the map and minimap stay in place as you zoom.",
		"Fixed: health bars could stay grey after someone came back, or empty when their Bar Texture's addon was gone.",
		"Fixed: the Personal Display's bars stay where you put them, on every character.",
	} },
	{ version = "2.1.127", lines = {
		"Fixed: with the Summons widget on, a summon could come up with no Accept button. The game's own box stays whenever MelloUI's row can't be seen.",
		"French: the Book's quest log, Oldschool's NPC, quest, vendor and loot roll texts and Combat Text's preview are translated.",
	} },
	{ version = "2.1.126", lines = {
		"New: GuildMap and OneForAll work with MelloUI. Your guild members show on MelloUI's map, even when only they have the addon.",
		"New: Map > Guild Members. Guild members using MelloUI can share their places (off until you switch it on), and offline members stay where they were last seen.",
		"New: a Guild button beside the map lists your guild by who was on last; click a name to find them. Members close together gather into one dot with a count.",
		"Map Layers: a gear next to Guild members shows or hides offline members, shares your position and grows the dots.",
		"Map Layers tidied: one Vendors switch, the estimated boats in the boats' gear, a Map group, and a tick for each addon's pins.",
		"Fixed: with Questie 12.21, its quest givers, turn-ins and other icons were missing from MelloUI's map.",
		"Fixed: the resting \"zzz\" on your player frame could show as a grid of tiny dots.",
		"Fixed: on non-English game clients, Services could not find your class trainer.",
	} },
	{ version = "2.1.125", lines = {
		"French: the bank's Deposit and Take Out buttons read better, and Discard's and the /sfx sound messages are translated.",
	} },
}

-- (2.1.84; the user, 2026-11-24, of "What's new that opens the setting": "continue with 3, 4, 5, 6, 7") where a What's
-- new line leads, by its version and its place among that version's lines (false: nowhere): a setting's id
-- ("Module.key": its row, its tab's bar or its part's Show lit -- JumpTo) or a page or tab by its /mello word
-- ("=nameplates"). A line with one is a link on Home: its dot an arrow, a wash under the pointer, its tooltip saying
-- where it goes, a click opening the place -- the way back beside that page's tabs (CONFIG.JumpFrom). A target this
-- setup does not have (a feature addon not loaded) leaves the line plain. Kept in step with CHANGELOG above, line by
-- line (Tools/lint/check_whats_new.py: no version and no line here that is not there)
local NEWS_GO = {
	["2.1.129"] = { "Route.pathfinding2", false, false, "Route.pathfinding2", "Route.boatTimes", "Route.pathfinding2",
		"Route.pathfinding2", "Route.usePorts", "Route.shareRoute", "Route.pathfinding2",
		"Route.pathfinding2", "Route.repairStop" },
	["2.1.128"] = { "Route.flightWindow", false, false, "Tweaks.blockDuels", "Tweaks.fastLoot", "=screeneffects",
		"Tweaks.hideTalentAlert", "Chat.historyLines", "Tweaks.questXP", false, false, false },
	["2.1.127"] = { "Widgets.summon", false },
	["2.1.126"] = { "=compatibility", "Map.guildShare", false, "Map.guildOffline", false },
}
local LINKS = {
	{ "GitHub", "https://github.com/MelloCro/MelloUI" },
	{ "Report a problem", "https://github.com/MelloCro/MelloUI/issues" },
	{ "CurseForge", "https://www.curseforge.com/wow/addons/melloui" },
	{ "Voice pack", "https://github.com/MelloCro/MelloUI/releases" },
}
-- The commands a player uses. The dump and diagnostic commands for tuning
-- the addon stay out of this list (/mello help prints a few of them below it).
local COMMANDS = {
	{ "/mello", "open or close this window" },
	{ "/mello <page>", "open a page by its name (a module's name works too)" },
	{ "/mello list", "modules and their state" },
	{ "/mello enable <module>", "turn a module on" },
	{ "/mello disable <module>", "turn a module off" },
	{ "/mello profile ...", "save, load, share or delete profiles, set the default" },
	{ "/mello status", "where your settings came from" },
	{ "/mello install", "set MelloUI up: a setup, your screen, keep or go back" },
	{ "/mello edit", "Edit Layout: move and resize the interface" },
	{ "/mello keybind", "Keybind Mode: point at an action button, press a key" },
	{ "/mello alts", "your characters in quest tooltips; forget <name>" },
	{ "/mello preview solo", "a fight, alone or (party) in a group, played to see" },
	{ "/mello preview <part>", "one part alone: fader, widgets, meter, gains ..." },
	{ "/mello swing log", "20 s of your swings and shots, to copy (/mellolog)" },
	{ "/mello route draw", "a new route's drawing in again, on your route" },
	{ "/mello route arrive", "the arrival again, on your World Marker" },
	{ "/mello route wisp", "the wisp's flight again, to your World Marker" },
	{ "/mello tracker progress", "the tracker's count roll, tick and quest-done light" },
	{ "/mello bags loot <kind>", "a Loot Flight: poor .. legendary, or all" },
	{ "/mello bags coins", "a quest's money flying into the bag window" },
	{ "/mello player level", "the level-up: XP bar light, notice and Level Up Card" },
	{ "/mello player xp", "XP Gain's light on your experience bar" },
	{ "/mello bags money", "the bag window's money rolling up (bags open)" },
	{ "/mello bags full", "the Bags Full Warning on the Empty slot or bag button" },
	{ "/mello layout apply", "Mello's Edit Mode layout, fitted to your screen" },
	{ "/mello layout check", "your Edit Mode layout as the game holds it, to send" },
	{ "/mello shield", "the shield column and its last events, to send" },
	{ "/mello tutorial", "the guided tour of this window" },
	{ "/melloperf", "what MelloUI costs: its time per frame, its slowest frames" },
	{ "/melloperf record", "measure while you play (30 s, or /melloperf record 60)" },
	{ "/melloperf report", "the last recording's report again, to copy" },
	{ "/melloperf load", "how long each part took to load, and its memory" },
	{ "/mellolog", "MelloUI's recent messages in a window to copy" },
	{ "/sfx", "Custom Sounds: its state and the slowest sounds" },
	{ "/sfx play <name>", "hear one custom sound (/sfx list names them)" },
	{ "/vo stop | pause | skip", "stop, pause or skip the voice that is reading" },
	{ "/vo read", "read the quest selected in the quest log aloud" },
	{ "/vo test", "a test line in the targeted NPC's voice" },
	{ "/vo packs", "which voice packs are installed" },
	{ "/vo reset", "the Voice Over window back to its place" },
	{ "/route status", "the route, its road data and your flight points" },
	{ "/route clear", "stop the route" },
	-- (2.1.97; the user: "type the coordinates in chat and get navigated to them") Route.lua's M.Way; TomTom's /way wins
	{ "/way 45.2 63.8", "the way to that point of your zone's map" },
	{ "/way <zone> 45.2 63.8", "the same in another zone (with TomTom: /route)" },
	{ "/services", "the list of the nearest services" },
	{ "/services <service>", "route to the nearest one, e.g. /services repair" },
	{ "/restock", "your Restock List: what to keep in your bags" },
}

local function Meta(module)
	return module.icon or DEFAULT_ICON, module.flavour or module.desc or ""
end

local window
local shell   -- the window's shell (Kit:OwnWindow): its look, crest, plate, mover, fit, Escape, sounds
-- The built pages of each look ([true] the kit's, [false] the plain one):
-- a look switch shows the other set, made on its first show in that look and
-- kept after (at most two sets a session; switching back reuses the first)
local pagesBy = { [true] = {}, [false] = {} }
local pages = pagesBy[false]   -- the set of the look in use
local currentPage = nil

--------------------------------------------------------------------------------
-- Drawing helpers
--------------------------------------------------------------------------------

-- Text(parent, font, text, key), Solid(parent, layer, key, alpha): the
-- widgets' (colours by key)
-- (the languages, Core.lua's Languages section: every text Config makes this way is looked up in the language in use; a
-- number, a name or a line the table lacks shows as it is)
local Text, Solid = function(parent, font, text, key)
	return W.Text(parent, font, MelloUI.Lang.T(text), key)
end, W.Solid

local function WrappedHeight(fs, fallback)
	local ok, h = pcall(fs.GetStringHeight, fs)
	if ok and type(h) == "number" and h > 0 then
		return h
	end
	return fallback or 14
end

local function ModuleByName(name)
	if not name then
		return nil
	end
	local module = MelloUI.modules[name]
	if module then
		return module
	end
	local wanted = name:lower()
	for key, m in MelloUI:IterateModules() do
		if key:lower() == wanted or m.title:lower() == wanted or (type(m.slash) == "string" and m.slash == wanted) then
			return m
		end
	end
	return nil
end

-- The handlers the pages share (user, 2026-09-24: a page of two hundred rows
-- made a dozen functions per row, each wrapped and named by the profiler as
-- it was set): one function each, wrapped once (Perf.Shared), reading what
-- it shows from the frame it runs on. The rows' and controls' own are the
-- widgets'.
local Shared = Perf.Shared or function(_, fn) return fn end

--------------------------------------------------------------------------------
-- The painted kit on the configurator itself (user, 2026-09-21; picks CT2 SI1
-- from kit_raw/config_catalog.png): its look switch is Kit:IsOn('config')
-- (the UI Modifications reskin). The window is one own window on
-- Kit:OwnWindow (Modules/KitWindow.lua, audit item 8): the shell reads the
-- look at every show and switches it live on 'look:config' (a change showed
-- only after /reload before the audit, 2026-09-24, rank 1). The shell, the
-- top bar and the side list switch with it; the pages are made for one look
-- (a plain page never queues kit dressing), so each look keeps its own set
-- of pages (pagesBy), made on its first show in that look. Every piece goes
-- through Kit:Replace with the fixed looks' keys: the crest and its short
-- plate, the outer double rail, the page stone, R1 rims on the icons, TB6
-- tabs, L1 boxes around the sections and the side list, plate rows with a
-- hover, the kit's check boxes, red buttons, D1 dropdowns, the kit slider,
-- the kit's title face on the titles.
--------------------------------------------------------------------------------

-- The pages' look: the Kit (KIT) and the shell (SKIN, what the widgets ask
-- of a shell: skin:Replace, skin:Anchor, skin:Kit, skin.replace, skin.skin)
-- while the shell's look is the kit's, nil in the plain look. Set when the
-- window is made and at every look switch (Config_OnKit). The shell's own
-- parts, the top bar and the side list are made with the shell itself, so
-- they switch with it.
local KIT = nil
local SKIN = nil


--------------------------------------------------------------------------------
-- Widgets: the switches, dropdowns and sliders, the rows and their hover are
-- MelloUI.Widgets' (lifted from here, taking get / set). What the
-- configurator hands them:
--------------------------------------------------------------------------------

-- a switch's options: the window's look (one table, filled per switch)
local SWITCH = {}
local function SwitchOpts()
	SWITCH.skin = SKIN
	return SWITCH
end

-- the hover of the rows the configurator lays itself (the Profiles page's
-- rows): the palette's wash at half strength with its gold edge, in both
-- looks
local ROW_HOVER = { look = "palette", strength = 0.5 }

--------------------------------------------------------------------------------
-- Sections and rows
--
-- A page owns sections; a section is a frame holding rows, one per tab when
-- there is more than one. On an element page a tab's section lays its rows
-- under headings (W.Header), one per section of the fixed order (the
-- layout's SECTIONS: General, Look, Text, ...), 8 px apart.
--------------------------------------------------------------------------------

local SelectPage, NavFollow  -- forward declarations

local SEC_INSET = 10   -- the rows' margin inside a section's panel
local INDENT = 22      -- a sub-option's label, per level, right of its parent's
local PANEL_ON = { on = true }   -- (W.Panel's options: the section is its own panel)

-- The section's panel (0.15.0, the cleaner look the user picked: W.Panel, a
-- flat inner panel in a 1 px edge on the calm ground, in both looks; the
-- kit's L1 list box before). Made with the section's first rows (a tab not
-- open yet costs nothing until its rows are made: user, 2026-09-24), or at
-- once for a section made whole
-- (1.2.4, the shell's stage 5: a page of the kit's look lies on the painting's parchment -- no panel there,
-- CONFIG.Paper)
local function SectionPanel(sec)
	if sec.needsPanel then
		sec.needsPanel = nil
		if not KIT then
			W.Panel(sec, PANEL_ON)
		end
	end
end

local function NewSection(page, name)
	local sec = CreateFrame("Frame", nil, page)
	sec.name = name
	sec.page = page
	sec.y = SEC_INSET
	sec.rows = 0
	sec.refreshers = {}
	sec:SetWidth(page.width - PAD * 2)
	sec:SetHeight(10)
	sec:Hide()
	sec.needsPanel = true   -- (SectionPanel)
	function sec:Refresh()
		for _, fn in ipairs(self.refreshers) do
			fn()
		end
	end
	-- (as tall as its rows will be while some are still to be made, when
	-- their heights are known: the scroll bar does not jump as they come)
	function sec:Finish()
		local y = (self.jobs and self.plannedY) or self.y
		self:SetHeight(math.max(y + SEC_INSET, 10))
	end
	page.sections[#page.sections + 1] = sec
	return sec
end

--------------------------------------------------------------------------------
-- A page made a little at a time (user, 2026-09-24: "clean up the spikes";
-- the first click on a module tile built its page in 170 ms in one frame):
-- a section's rows are jobs, made in order. The rows in view come first:
-- a page or a tab opened, or a scroll that reaches rows not made yet, makes
-- the open tab's rows in view there and then (only those in view when the
-- rows above them are not made either); the rest follow a few milliseconds
-- a frame, the open tab first, then the other tabs in their order. All of
-- it keeps to one budget of rows a frame, whoever makes them: what the
-- budget leaves of a view is the first work of the frames after it, before
-- any row out of view. A section is as tall as its rows will be from the
-- start. Built pages are kept, as before. The frames that make them belong
-- to the window, so nothing is made while it is closed.
--------------------------------------------------------------------------------

local BUILD_BUDGET = 2.5   -- ms of rows a frame after the first (and the one row under way past it)
-- ms of rows in the frame that opens a page or a tab, or scrolls to rows
-- not made yet (the row under way finished, as above): the rest from the
-- worker while the page fades in, so that frame keeps within 5 ms with the
-- page's own parts (configurator build, 2026-09-25: it made every row in
-- view at once)
local FIRST_BUDGET = 3
-- One budget of rows a frame, whoever makes them: the widget set's
-- (W.RowBudget), which the installer's pages share. None begin inside rows
-- under way (a scroll set while a row is made has its view made after them,
-- MakeRowsInView, or first thing in the worker's next frame, OwedView).
-- The deadline for up to `ms` of rows now, less those this frame has made;
-- nil when none are left or rows are under way. EndRows counts them.
local BeginRows, EndRows = W.RowBudget.Begin, W.RowBudget.End

-- pages with rows still to make, in the order they were opened: a list per
-- look, as the pages (pagesBy), so the set not on show is not worked on
local buildingBy = { [true] = {}, [false] = {} }
local building = buildingBy[false]
local worker          -- the window's frame whose OnUpdate makes them

-- A page's height from its open tab, set through the pager (its canvas, the
-- scroll child, follows only the page on show): the one way the three
-- places that lay a page's height set it (a tab made whole, a tab opened,
-- the Profiles list)
local function PageHeight(page, sec)
	local h = page.headerHeight + sec:GetHeight() + PAD
	-- (layout C: a tab beside its stage at least as tall as the left column -- the stage, its caption, the Parts)
	if sec.beside and page.leftBottom then
		h = math.max(h, page.leftBottom + PAD)
	end
	page.pager:SetPageHeight(page, h)
end

-- A job for the section: `run(sec, job)` makes it; `height`, when given,
-- is the row's height (one row; 0: none), added to the section's planned
-- height, and where the row goes is kept with the job: a section whose jobs
-- all have one can make the rows in view before those above them
local function Queue(sec, job, run, height)
	local jobs = sec.jobs
	if not jobs then
		jobs = {}
		sec.jobs, sec.nextJob = jobs, 1
		sec.jobY, sec.jobRow, sec.plannedRows, sec.unsized = {}, {}, sec.rows, nil
		sec.jobCol, sec.jobH = {}, {}
	end
	local n = #jobs + 1
	jobs[n] = job
	sec.runJob = run
	if height then
		local y = sec.plannedY or sec.y
		-- (1.2.4, the two columns: a half row beside the one before it while that one stands alone on its line --
		-- CONFIG.Half; its column kept with it, every half row CONFIG.COL_H tall)
		local col
		if sec.columns and CONFIG.Half(job, sec) then
			height = CONFIG.COL_H
			if sec.planOpen then
				y, col, sec.planOpen = sec.planOpen, 1, nil
			else
				col, sec.planOpen = 0, y
			end
		else
			sec.planOpen = nil
		end
		sec.jobY[n], sec.jobRow[n], sec.jobCol[n], sec.jobH[n] = y, sec.plannedRows, col, height
		sec.plannedY = math.max(sec.plannedY or sec.y, y + height)
		if height > 0 then
			sec.plannedRows = sec.plannedRows + 1
		end
	else
		sec.unsized = true
	end
end

-- The rows in view made out of turn (user, 2026-09-24: a tab opened, or the
-- scroll bar dragged, far down the page before the worker came to it made
-- every row above the view as well -- 24 ms in one click): the jobs whose
-- rows reach into [minY, maxY), each at its own place and zebra band, until
-- `deadline` (the row under way finished; the rest of the view is the
-- worker's first work, OwedView); those above are left to the worker, which
-- steps over the rows made here
local function RunInView(sec, minY, maxY, deadline)
	local jobs, ys, rowsAt = sec.jobs, sec.jobY, sec.jobRow
	for n = sec.nextJob, #jobs do
		local top = ys[n]
		if top >= maxY then
			break
		end
		local job = jobs[n]
		if job and CONFIG.JobEnd(sec, n) > minY then
			jobs[n] = false
			sec.y, sec.rows = top, rowsAt[n]
			sec.curN = n
			sec.runJob(sec, job)
			if deadline and debugprofilestop() >= deadline then
				break
			end
		end
	end
end
local function MakeRowsInView(sec, minY, maxY, deadline)
	-- (the section's cursor put back whatever happens: the worker goes on
	-- from it; a scroll set while these rows are made leaves its view in
	-- `viewMin` / `viewMax`, made after them while the deadline allows)
	local cursorY, cursorRows = sec.y, sec.rows
	sec.outOfTurn = true
	local ok, err
	repeat
		sec.viewMin, sec.viewMax = nil, nil
		ok, err = pcall(RunInView, sec, minY, maxY, deadline)
		minY, maxY = sec.viewMin, sec.viewMax
	until not (ok and minY) or (deadline and debugprofilestop() >= deadline)
	sec.y, sec.rows = cursorY, cursorRows
	sec.outOfTurn, sec.viewMin, sec.viewMax = nil, nil, nil
	if not ok then
		error(err, 0)
	end
end

-- Make the section's rows, in order: all of them, those above `maxY` (in
-- the section's own units), or as many as fit before `deadline` (a
-- debugprofilestop time; the row under way is finished). With `minY` (the
-- top of the view) and the rows above it not made yet, only the rows in
-- view are made (MakeRowsInView, within the same deadline). True once the
-- section is complete.
local function MakeRows(sec, maxY, deadline, minY)
	local jobs = sec.jobs
	if not jobs then
		return true
	end
	if sec.outOfTurn then
		-- (a scroll set while the rows in view are made: its view is made
		-- after them, MakeRowsInView)
		if minY and maxY then
			sec.viewMin, sec.viewMax = minY, maxY
		end
		return false
	end
	SectionPanel(sec)
	local page = sec.page
	local refreshers = sec.refreshers
	local first = #refreshers + 1
	local count = #jobs
	if minY and maxY and not sec.unsized and sec.y < minY then
		MakeRowsInView(sec, minY, maxY, deadline)
		maxY = sec.y   -- (only the made rows at the cursor stepped over below)
	end
	-- (the cursor is the section's own, read again for every row: a scroll
	-- set while a row is made -- the game's scroll bar answering a new
	-- range -- may make rows itself, or even finish the section)
	while sec.jobs == jobs and sec.nextJob <= count do
		local n = sec.nextJob
		local job = jobs[n]
		if not job then
			-- made out of turn: the cursor steps over its place
			sec.nextJob = n + 1
			sec.y = sec.jobY[n + 1] or sec.plannedY or sec.y
			sec.rows = sec.jobRow[n + 1] or sec.plannedRows or sec.rows
		elseif maxY and sec.y >= maxY then
			break
		else
			jobs[n] = false
			sec.nextJob = n + 1
			sec.curN = n
			if not sec.unsized and sec.jobY[n] then
				sec.y = sec.jobY[n]   -- (1.2.4: its place, a half row's line's top)
			end
			sec.runJob(sec, job)
			if deadline and debugprofilestop() >= deadline then
				break
			end
		end
	end
	-- rows made on the open tab take their values before they are drawn
	-- (a tab's own refresh does the rest when it opens)
	if page.current == sec then
		for i = first, #refreshers do
			refreshers[i]()
		end
	end
	if sec.jobs ~= jobs then
		return true
	end
	if sec.nextJob <= count then
		CONFIG.Reflow(sec)
		return false
	end
	sec.jobs, sec.nextJob, sec.runJob, sec.jobY, sec.jobRow = nil, nil, nil, nil, nil
	CONFIG.Reflow(sec)
	sec:Finish()
	if page.current == sec then
		PageHeight(page, sec)
	end
	if page.onSectionDone then
		page.onSectionDone(sec)
	end
	return true
end

-- The top and the bottom of the view in a tab's section units: the rows it
-- needs before it is drawn (plus one above and one below), at the scroll it
-- will show at (the game's scroll bar brings the offset down to the end of
-- a tab shorter than the one before). A page not on show yet (one being
-- made) shows from its top; the page on show sits at the canvas's top, so
-- the scroll's offset is its own.
local function ViewRange(page, sec)
	local pager = page.pager
	local scroll = pager.scroll
	local height = scroll:GetHeight()
	if not (type(height) == "number" and height > 0) then
		height = WINDOW_HEIGHT
	end
	local offset = 0
	if pager:Current() == page then
		offset = scroll:GetVerticalScroll() or 0
		local most = page.headerHeight + sec:GetHeight() + PAD - height
		if offset > most then
			offset = math.max(0, most)
		end
	end
	local top = offset - page.headerHeight
	return top - ROW_HEIGHT, top + height + ROW_HEIGHT
end

-- Rows scrolled into view before the worker came to them (the wheel, the
-- scroll bar dragged, a jump), made now, before they are drawn, within the
-- frame's one budget of rows: those in view only when the rows above them
-- are not made either (MakeRowsInView). What the budget leaves (the worker
-- or a click had it this frame) is the worker's first work in the next
-- (OwedView). One function for every window's page scroll, hooked on our
-- own scroll frame.
local RowsInView = Shared("SetVerticalScroll on the configurator's pages", function(scroll)
	if not (window and scroll == window.scroll) then
		return
	end
	local page = currentPage and pages[currentPage]
	-- (one look C10: a designer's pinned head -- its chips and stage -- under
	-- the view's top)
	if page and page.dui and (page.stage or page.slot) then
		page.dui.Pin(page, scroll)
	end
	local sec = page and page.current
	if not (sec and sec.jobs and page.pager:Current() == page) then
		return
	end
	local top, bottom = ViewRange(page, sec)
	if sec.outOfTurn then
		-- (a scroll set while the rows in view are made out of turn: MakeRows
		-- keeps its view, made after them within their deadline)
		MakeRows(sec, bottom, nil, top)
	elseif sec.y < bottom then   -- (the cursor below the view: every row in it made)
		local deadline = BeginRows(FIRST_BUDGET)
		if deadline then
			MakeRows(sec, bottom, deadline, top)
			EndRows()
		end
	end
end, "hook")

-- The next section to make rows for: the open page's open tab, its other
-- tabs in their order, then the pages opened before it
local function NextSection()
	local page = currentPage and pages[currentPage]
	if page then
		if page.current and page.current.jobs then
			return page.current
		end
		for _, sec in ipairs(page.sections) do
			if sec.jobs then
				return sec
			end
		end
	end
	for _, p in ipairs(building) do
		for _, sec in ipairs(p.sections) do
			if sec.jobs then
				return sec
			end
		end
	end
	return nil
end

-- The view the worker owes rows first: that of the open tab of the page on
-- show, when rows in it are still to make below rows not made either (a
-- view reached out of turn and left at its budget). Its top and bottom;
-- nil when the worker's next row is the view's own, or none is owed.
local function OwedView(sec)
	local page = sec.page
	if sec.unsized or page.current ~= sec or page.pager:Current() ~= page then
		return nil
	end
	local top, bottom = ViewRange(page, sec)
	if sec.y >= top then
		return nil
	end
	local jobs, ys = sec.jobs, sec.jobY
	for n = sec.nextJob, #jobs do
		if ys[n] >= bottom then
			return nil
		end
		if jobs[n] and CONFIG.JobEnd(sec, n) > top then
			return top, bottom
		end
	end
	return nil
end

local function Work(self)
	local deadline = BeginRows(BUILD_BUDGET)
	if not deadline then
		return   -- (this frame's rows are made: a click's or a scroll's)
	end
	repeat
		local sec = NextSection()
		if not sec then
			EndRows()
			for i = #building, 1, -1 do
				building[i] = nil
			end
			self:Hide()
			return
		end
		local top, bottom = OwedView(sec)
		MakeRows(sec, bottom, deadline, top)
	until debugprofilestop() >= deadline
	EndRows()
end

-- rows still to make: the worker on (it stops by itself when all are made)
local function Kick()
	if worker and not worker:IsShown() and NextSection() then
		worker:Show()
	end
end

-- A ledger row (W.Row and the typed rows): stripe, label, optional hint,
-- tooltip with the description; with the kit a faint band on every other row
-- (CR4, user 2026-09-21) and the plate's hover look on the row under the
-- mouse only, plain the palette's hover wash and a line under it. The label
-- and the hint end 10 px left of the row's control, cut there, the full text
-- in the tooltip (no text under a control). A row that sleeps until a switch
-- is on (`sec.gate` while it is made, W.Gate) is dimmed, and its hint slot
-- says which switch wakes it, so it keeps its height. The section keeps
-- where the next row goes (`y`) and how many it holds (`rows`).
local ROW = {}   -- the rows' options (one table, filled per row)
-- `new`: the update the row's option came with (its New tag, W.Row's
-- opts.new): the schema's `opt.new`, or a hand-built row's
local function RowOpts(sec, new)
	-- (1.2.4, stage 5: a kit-look row on the parchment wears no band and the palette's light hover, not the dark
	-- plate -- CONFIG.Paper; a cog's panel stays the kit's dark one)
	local plate = KIT and sec.cogFor
	ROW.skin = SKIN
	ROW.new = new
	ROW.inset = SEC_INSET
	ROW.indent = (sec.indent or 0) * INDENT
	ROW.zebra = (plate and sec.rows % 2 == 0) and true or false
	ROW.line = not KIT
	ROW.look = plate and "plate" or "palette"
	-- (1.2.4, the two columns: the job made now a half row -- its column's place and width, CONFIG.COL_H tall)
	local col = sec.columns and sec.curN and sec.jobCol and sec.jobCol[sec.curN]
	if col then
		ROW.colW, ROW.colX, ROW.colH = CONFIG.ColW(sec), CONFIG.ColX(sec, col), CONFIG.COL_H
	else
		ROW.colW, ROW.colX, ROW.colH = nil, nil, nil
	end
	-- (layout C's column beside a stage is a column's width too: its sliders a half row's -- the in-game test,
	-- 2026-11-04: a full slider ran under "Vertical Spacing"; its dropdowns keep their width, a half row's cut "Party
	-- Frames (Portraits)")
	ROW.narrow = (col or sec.beside) and true or nil
	ROW.gate, ROW.onCover = sec.gate, nil
	ROW.labelKey, ROW.hintKey = nil, nil
	ROW.shared = nil
	return ROW
end

-- (1.2.4, the shell's stage 5 -- docs/plans/configurator-shell.md; rule 8: text on parchment is dark ink) a row or a
-- heading of a kit-look page, on the painting's parchment: its own strings in QuestInk's inks (the label, a heading
-- and a link's value its title ink, the hint its faded one; kept through a repaint, QI.WatchColour), a heading's title
-- in the kit's title face, a row a faint ink line along its foot. The controls keep the kit's art and their texts; a
-- cog's panel (sec.cogFor) is not parchment
CONFIG.PAPER_INK = { label = "title", value = "title", hint = "faded" }
CONFIG.PAPER_LINE = 0.3   -- (the line's alpha: QuestInk's faded ink)
-- one string of a kit-look page in a role's ink, the colour codes in its text inked too (QI.InkText; nothing without
-- QuestInk) -> QuestInk, or nil
function CONFIG.InkOn(fs, role)
	local QI = rawget(MelloUI, "QuestInk")
	if not (QI and QI.Ink and QI.InkText) then
		return nil
	end
	if type(fs) == "table" and fs.GetObjectType and fs:GetObjectType() == "FontString" then
		QI.InkText(fs)
		QI.Ink(fs, role)
	end
	return QI
end
function CONFIG.Paper(row)
	-- (2.1.84: a quiet heading -- W.Header's opts.quiet -- is a heading too: its small label in ink, no title face)
	local heading = row.lineParts ~= nil or row.quiet == true
	if heading and not row.quiet and row.label and KIT and KIT.TitleFont then
		KIT:TitleFont(row.label, true)
	end
	local QI
	for field, role in pairs(CONFIG.PAPER_INK) do
		QI = CONFIG.InkOn(rawget(row, field), role)
	end
	if QI and not heading then
		local c = QI.INK.faded
		local line = row:CreateTexture(nil, "BORDER")
		line:SetColorTexture(c[1], c[2], c[3], CONFIG.PAPER_LINE)
		line:SetHeight(1)
		line:SetPoint("BOTTOMLEFT", SEC_INSET, 0)
		line:SetPoint("BOTTOMRIGHT", -SEC_INSET, 0)
	end
end

-- a Home card of a kit-look page (no panel there, HomeCard), or a frame of the Profiles page: its heading as a
-- section's, its own strings in ink as they come (the bright ones the title ink, the dim ones -- muted text -- the
-- faded one); its buttons and tags keep the kit's art. Run again after the card gains strings (an older version in
-- What's new)
CONFIG.PAPER_BRIGHT = 0.8   -- (a string's brightest channel from which it is body text, not muted)
CONFIG.PAPER_NONE = {}
-- the strings among a card's regions (handed as they come: no table made per walk)
function CONFIG.PaperRegions(QI, ...)
	for i = 1, select("#", ...) do
		local fs = select(i, ...)
		if fs:GetObjectType() == "FontString" and not QI.inkOn[fs] then
			local r, g, b = fs:GetTextColor()   -- (the palette's: MelloUI's own strings, never a secret)
			CONFIG.InkOn(fs, math.max(r, g, b) >= CONFIG.PAPER_BRIGHT and "title" or "faded")
		end
	end
end
function CONFIG.PaperCard(card)
	local QI = KIT and rawget(MelloUI, "QuestInk")
	if not (QI and QI.inkOn) then
		return
	end
	if card.heading and not QI.inkOn[card.heading.label] then
		CONFIG.Paper(card.heading)
	end
	CONFIG.PaperRegions(QI, card:GetRegions())
	-- (Your setup's rows: frames of their own, their label and value as a row's)
	for _, row in ipairs(card.order or CONFIG.PAPER_NONE) do
		for field, role in pairs(CONFIG.PAPER_INK) do
			local fs = rawget(row, field)
			if fs and not QI.inkOn[fs] then
				CONFIG.InkOn(fs, role)
			end
		end
	end
end

-- (1.2.4, the shell -- the user, 2026-10-27: "build the two-column rows next"; docs/plans/configurator-shell.md) an
-- element page's rows two to a line, as the sketch has them: a half row -- a toggle, a slider, a dropdown, a picture,
-- a colour or a link -- beside the one before it while that one stands alone on its line (Queue); a heading, the
-- designers' own parts, a note, a module's own switch and a list of long choices across the whole width. Every half
-- row CONFIG.COL_H tall, its hint and Shared mark under its label (W.Row's opts.colW); its control narrower
-- (HALF_DROPDOWN, HALF_SLIDER). CONFIG.Reflow pairs the shown ones again as rows show and hide
CONFIG.COL_H, CONFIG.COL_GAP = 44, 0
CONFIG.HALF = { toggle = true, slider = true, dropdown = true, picture = true, colour = true }
CONFIG.HALF_DROPDOWN, CONFIG.HALF_SLIDER = 170, 196
CONFIG.HALF_SPAN = { dropdown = 14 + 170, picture = 14 + 170, slider = 14 + 196 }
function CONFIG.Half(job, sec)
	if job.rows or job.dhead or job.dspec or job.note or not CONFIG.HALF[job.type] then
		return false
	end
	local b = job.b or (job.distinct and job.distinct[1])
	if not b or b.kind == "module" or tostring(b.id):find("^UIModifications%.qol_") then
		return false   -- (a module's own switch: the whole width, the sketch's)
	end
	local width = b.opt and b.opt.width
	if type(width) == "number" and width > CONFIG.HALF_DROPDOWN then
		return false
	end
	-- (2.1.52: and one whose texts or choices a half row would cut -- CONFIG.HalfFits, below the rows' own measures)
	return not (sec and CONFIG.HalfFits) or CONFIG.HalfFits(job, sec, b)
end
function CONFIG.ColW(sec)
	return math.floor((sec:GetWidth() - SEC_INSET * 2 - CONFIG.COL_GAP) / 2)
end
function CONFIG.ColX(sec, col)
	return SEC_INSET + col * (CONFIG.ColW(sec) + CONFIG.COL_GAP)
end
-- a job's bottom: its own height under its top (the two of a line share it); a job Reflow hides none
function CONFIG.JobEnd(sec, n)
	local h = sec.jobH and sec.jobH[n]
	if h then
		return sec.jobY[n] + ((sec.liveOf and sec.liveOf[n] == false) and 0 or h)
	end
	return sec.jobY[n + 1] or sec.plannedY
end
-- a half row put in its column at y (Reflow: a row before it shown or hidden moves it across)
function CONFIG.PlaceHalf(sec, frame, col, y)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", sec, "TOPLEFT", CONFIG.ColX(sec, col), -y)
	CONFIG.Divider(sec, frame, col)
end
-- the sketch's thin rule between the columns: 1 px down a left half row's right edge, its whole height (the lines'
-- rules meet), in the rows' own line colour -- the palette's border, the faded ink on the kit look's parchment
-- (CONFIG.Paper's lines); shown while its row stands in the left column
CONFIG.DIVIDER_ALPHA = 0.6   -- (the plain rows' lines', W.Row's opts.line)
function CONFIG.Divider(sec, row, col)
	local d = rawget(row, "colDivider")
	if not d then
		local QI = KIT and not sec.cogFor and rawget(MelloUI, "QuestInk")
		if QI and QI.INK then
			local c = QI.INK.faded
			d = row:CreateTexture(nil, "BORDER")
			d:SetColorTexture(c[1], c[2], c[3], CONFIG.PAPER_LINE)
		else
			d = Solid(row, "BORDER", C.line, CONFIG.DIVIDER_ALPHA)
		end
		d:SetWidth(1)
		d:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
		d:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
		row.colDivider = d
	end
	d:SetShown(col == 0)
end

-- after a row: the section's place for the next one
local function Placed(sec, row, height)
	if KIT and not sec.cogFor then
		CONFIG.Paper(row)
	end
	-- (1.2.4, no grey rows: an element page's parts recorded for CONFIG.Reflow -- the job made, where it stands)
	local placed = sec.placed
	local col = sec.columns and sec.curN and sec.jobCol and sec.jobCol[sec.curN]
	if placed and sec.curN then
		placed[#placed + 1] = { frame = row, n = sec.curN, at = sec.y, col = col }
	end
	if col then
		CONFIG.Divider(sec, row, col)   -- (1.2.4: a half row's rule between the columns)
	end
	sec.y = sec.y + height
	sec.rows = sec.rows + 1
	return row
end

-- A row with a button on the right (user, 2026-09-22: "a preview button on
-- each sound effect"): the label, a grey hint, and a flat button with
-- `opt.text`; `opt.onClick(module, db)` on the click.
-- (the configurator walk's round 2, 2026-11-04: Map's and Dungeon Info's Open and the installer, opened from the
-- configurator, left you in the world, where Edit Layout and Keybind Mode brought you back) a window opened from the
-- configurator brings it back on its page as it closes: CONFIG.Away(frame, was) -- `was`, the configurator shown as the
-- window was asked for. Its hide opens the configurator again when it is not on screen; opening the configurator
-- meanwhile (OpenConfig) lets go. A button option names its window in `opens` (a global name, or a function giving one)
CONFIG.awayHooked = setmetatable({}, { __mode = "k" })
CONFIG.AwayHidden = Shared("OnHide on a window opened from the configurator", function(f)
	if CONFIG.away ~= f then
		return
	end
	CONFIG.away = nil
	if window and not window:IsShown() then
		MelloUI:OpenConfig()
	end
end, "script")
function CONFIG.Away(frame, was)
	if not (was and type(frame) == "table" and frame.HookScript and frame:IsShown()) then
		return
	end
	CONFIG.away = frame
	if not CONFIG.awayHooked[frame] then
		CONFIG.awayHooked[frame] = true
		Perf.HookScript(frame, "OnHide", CONFIG.AwayHidden)
	end
end

local RowButtonClick = Shared("OnClick on the configurator's row buttons", function(self)
	local opt = self.melloOpt
	local was = window ~= nil and window:IsShown()
	if opt.onClick then
		opt.onClick(self.melloModule, MelloUI:GetModuleDB(self.melloModule.name))
	end
	if opt.opens then
		-- (a window's global name, or a function that says it: Dungeon Info's, the book's or the map's)
		local name = opt.opens
		if type(name) == "function" then
			name = name()
		end
		CONFIG.Away(type(name) == "string" and rawget(_G, name) or nil, was)
	end
end, "script")

--------------------------------------------------------------------------------
-- Pages
--
-- The page area is MelloUI.Widgets' Pager (configurator build, 2026-09-25):
-- one scroll frame whose child is a canvas holding every built page. A
-- switch puts the new page at the top and fades it in, sliding 12 px in
-- from the side of the list it lies on, while a shield over the page area
-- takes the mouse until it is in; instant under Reduce Motion, when the
-- window has just been opened, and for the tour. Two safe fallbacks are on
-- until an in-game check of the clipping and of the slide's cost says
-- otherwise, one switch each:
--   PAGER.outInstant   true: the page going hides at once and only the new
--                      one fades and slides; false: it fades out where it
--                      is on screen, pinned at its scroll
--   ALPHA_ONLY_ROWS    a page whose largest tab holds more rows only fades,
--                      it never slides; nil: every page slides
-- (at run time: MelloUI:ConfigTour().pager.cf.outInstant, and
-- pager:AlphaOnly(page, on) for one page)
--------------------------------------------------------------------------------

local PAGER = { step = 80, slide = 12, outTime = 0.10, inTime = 0.15, outInstant = true,
	template = "UIPanelScrollFrameTemplate" }   -- (`name` per window: CreateWindow)
local ALPHA_ONLY_ROWS = 40

-- (1.2.4, the shell) a page's own head in the content: its title, flavour and tabs stand in the window's painted
-- header (page.head, CONFIG.LayHead), so the page starts with what an element page keeps at its top -- the picker
-- line on the left, the live preview on the right -- then its sections; the place of the picker line: page.pickerY
local CONTENT_TOP = 14
local function HeaderHeight(page)
	local y = CONTENT_TOP
	local h = math.max(page.pickerLineH or 0, page.previewH or 0)
	if page.pickerLineH then
		page.pickerY = y
	end
	if h > 0 then
		y = y + h + 14
	end
	return y
end

-- a page's tab: its section's page opens it
local TabClick = Shared("OnClick on the configurator's tabs", function(self)
	MelloUI:PlayUISound("tab")
	local page = self.section.page
	local changed = page.current ~= self.section
	page:Select(self.section, true)
	-- (an open picture flyout closes with the tab it belongs to)
	if changed then
		W.ClosePictureMenu(window)
	end
end, "script")

-- a page's tab, on its row's strip (CONFIG.TabRow): the game's top tab as text (W.FlatTab), its section's page opening
-- it, its select bringing it into view on a row that scrolls; `new`: a tab holding an option new in the running
-- update, its New tag on the tab's top edge (W.Badge). Sized and laid by CONFIG.LayTabs. -> the tab (in page.tabs)
function CONFIG.NewTab(page, label, sec, new)
	local tab = CreateFrame("Button", nil, CONFIG.TabRow(page).strip, "PanelTopTabButtonTemplate")
	tab:SetText(label)
	tab.section = sec
	W.FlatTab(tab, SKIN)
	tab.melloOnSelect = CONFIG.TabShown
	Perf.SetScript(tab, "OnClick", TabClick)
	tab.newTag = new and W.Badge(tab, true) or nil
	page.tabs[#page.tabs + 1] = tab
	return tab
end

-- A tab switch (configurator build, 2026-09-25): the tab going fades out
-- as the one coming fades in, alpha only (instant under Reduce Motion). One
-- table for every switch; `instant` and `outInstant` are set per call.
local TAB_CF = { slide = 0, outTime = 0.10, inTime = 0.12, instant = false, outInstant = false }

-- Whether the page's scroll comes down when the tab `sec` lays its height:
-- a tab too short for the scroll (the game's scroll bar brings the offset
-- down to its end, and the tab going would jump under its fade)
local function ScrollDrops(page, sec)
	local pager = page.pager
	if pager:Current() ~= page then
		return false
	end
	local scroll = pager.scroll
	local offset = scroll:GetVerticalScroll() or 0
	local height = scroll:GetHeight()
	if not (type(height) == "number" and height > 0) then
		height = WINDOW_HEIGHT
	end
	return offset > 0 and offset > page.headerHeight + sec:GetHeight() + PAD - height
end

-- A page: a frame of the pager's canvas (MelloUI.Widgets' Pager, held by
-- one TOPLEFT point), put on show by SelectPage. It is shown while it is
-- made, as it was when it hung from the scroll frame itself (its parts come
-- in without an OnShow each); the pager shows it in the same frame.
local function NewPage(name, width)
	local pager = window.pager
	local page = pager:NewPage()
	page:Show()
	page.pager = pager
	page.name = name
	page.width = width
	page.sections = {}
	page.refreshers = {}
	-- (1.2.4, the shell) its title, flavour, tabs and switch in the window's painted header: shown with the page
	page.head = CreateFrame("Frame", nil, window.head)
	page.head:SetAllPoints(window.head)
	page.head:Hide()
	page.headerHeight = 0
	page.current = nil
	page:SetSize(width, 10)
	building[#building + 1] = page   -- its rows still to make, if any (the worker drops it when none are)

	function page:Refresh()
		self.stale = nil
		for _, fn in ipairs(self.refreshers) do
			fn()
		end
		if self.current then
			self.current:Refresh()
			CONFIG.Reflow(self.current)
		end
	end

	-- A tab opened: its rows down to the bottom of the view made before it
	-- shows, within the frame's FIRST_BUDGET ms of rows (the rest follow
	-- a few a frame, the rows in view first); then the tabs cross-fade
	-- (`animate`: a tab clicked) or change at once (a page's first tab, as
	-- the page is made). The tab going hides at once when the scroll comes
	-- down to the end of a shorter one.
	function page:Select(sec, animate)
		local prev = self.current
		if self.tabsStale then
			self:LayTabs()   -- (a font change since the tabs were laid)
		end
		if sec.jobs then
			local deadline = BeginRows(FIRST_BUDGET)
			if deadline then
				local top, bottom = ViewRange(self, sec)
				MakeRows(sec, bottom, deadline, top)
				EndRows()
			end
		end
		self.current = sec
		-- (2.1.84: the feature bar of the tab on show)
		if self.bar then
			CONFIG.LayBar(self, sec)
		end
		local Anim = MelloUI.Anim
		for _, other in ipairs(self.sections) do
			-- (a tab still fading out from the switch before ends its fade)
			if other ~= sec and other ~= prev and other:IsShown() and not Anim:IsRunning(other, "alpha") then
				other:Hide()
			end
		end
		TAB_CF.instant = not animate
		TAB_CF.outInstant = prev ~= nil and prev ~= sec and ScrollDrops(self, sec)
		Anim:CrossFade(prev, sec, TAB_CF)
		-- (the configurator walk, 2026-11-04: Textures opened at Fonts' scroll, its first title above the top) another
		-- tab of the page on show opens at its top (a jump's RevealAt and Back scroll after this)
		if prev ~= nil and prev ~= sec and self.pager:Current() == self and self.pager.glide then
			self.pager.glide:Jump(0)
		end
		if self.tabs then
			for _, tab in ipairs(self.tabs) do
				tab:SetSelected(tab.section == sec)
			end
		end
		if self.dui then
			self.dui.Follow(self, sec)
		end
		sec:Refresh()
		CONFIG.Reflow(sec)   -- (a switch flipped while another tab was open)
		PageHeight(self, sec)
		Kick()
	end

	-- A deep link (a search result, a link row, a sleeping row's switch): the
	-- tab `sec` opened, then the page scrolled so the row at `y` (the tab's
	-- own units) sits just under the top of the view -- a glide, or at once
	-- (`instant`). The rows in view there come through the scroll hook within
	-- the frame's one budget (RowsInView; what it leaves, the worker's first
	-- work). `animate`: the tab cross-fades (the page was on show already).
	function page:RevealAt(sec, y, instant, animate)
		if self.current ~= sec then
			self:Select(sec, animate)
		end
		-- (2.1.84: a designer's stage across the page, pinned over the scroll's top, covers the rows under it -- the
		-- row brought to under it)
		local covered = self.dui and self.dui.Covered(self) or 0
		self.pager:ScrollTo(math.max(0, self.headerHeight + y - 8 - covered), instant)
	end

	-- A picker page's picker line under the header's texts, the tab row
	-- (one row, CONFIG.LayTabs) and the sections under it, each by one
	-- TOPLEFT point.
	-- At Finish (`measured`: the tabs were just sized), and again after a
	-- font change: the 'fonts' topic marks the built pages (tabsStale), laid
	-- again on their next show or tab click, the page on show at once. The
	-- header's height is taken again from its flavour (it wraps deeper at a
	-- larger Font Style).
	function page:LayTabs(measured)
		self.tabsStale = nil
		if not measured and self.flavour then
			CONFIG.LayHead(self)
			self.baseHeight = HeaderHeight(self)
		end
		local y = self.baseHeight
		-- (2.1.84: the feature bar on top of the tab, CONFIG.Bar -- the content starts under it)
		local bar = self.bar
		if bar then
			bar:ClearAllPoints()
			bar:SetPoint("TOPLEFT", self, "TOPLEFT", PAD, -y)
			bar:SetPoint("RIGHT", self, "RIGHT", -PAD, 0)
			if bar:IsShown() then
				y = y + CONFIG.FitBar(bar) + CONFIG.BAR_GAP
			end
		end
		local line = self.pickerLine
		if line and self.pickerY then
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", self, "TOPLEFT", PAD, -self.pickerY)
			line:SetPoint("RIGHT", self, "RIGHT", -PAD, 0)
		end
		if self.dui then
			y = self.dui.Lay(self, y)
		end
		-- (the tabs: one row on the painted header's line, CONFIG.LayTabs)
		if self.tabs then
			CONFIG.LayTabs(self)
		end
		self.headerHeight = y
		-- (layout C: a tab beside its stage in the column right of it, from the top -- DUI.Lay's besideY while the
		-- stage beside it shows; y is that then too)
		local bx = self.besideY and self.dui and self.dui.RightX()
		for _, sec in ipairs(self.sections) do
			sec:ClearAllPoints()
			sec:SetPoint("TOPLEFT", (sec.beside and bx) or PAD, -y)
		end
		-- (a page whose own texts wrap: Home's What's new and Help)
		if not measured and self.relay then
			self:relay()
		end
	end

	-- Make the tab row (if more than one section), lay it and the sections
	-- out, and open the first tab.
	function page:Finish()
		self.baseHeight = self.headerHeight
		if self.dui then
			-- (one look, a designer: its frames the page's tabs -- 1.2.4, the user's pick A of the chips sketch -- the
			-- stage and the Parts line under the header)
			self.tabs = {}
			self.dui.Chips(self)
		elseif #self.sections > 1 then
			-- (1.2.4, text tabs: the label alone, the selected one gold over a gold line -- CONFIG.NewTab)
			self.tabs = {}
			for _, sec in ipairs(self.sections) do
				CONFIG.NewTab(self, MelloUI.Lang.T(sec.name), sec, sec.hasNew)
			end
		end
		self:LayTabs(true)
		local most = 0   -- (the rows of its largest tab)
		for _, sec in ipairs(self.sections) do
			sec:SetWidth(sec.beside and self.dui.RightW(self) or self.width - PAD * 2)
			sec:Finish()
			if not sec.jobs then
				SectionPanel(sec)   -- (a tab with no rows to make)
			end
			local rows = sec.jobs and sec.plannedRows or sec.rows
			if rows > most then
				most = rows
			end
		end
		-- a page of many rows only fades in: a slide lays every one of them
		-- out again each frame (ALPHA_ONLY_ROWS, the safe fallback above)
		self.pager:AlphaOnly(self, ALPHA_ONLY_ROWS ~= nil and most > ALPHA_ONLY_ROWS)
		self:Select(self.sections[1])
	end
	return page
end

-- Page header (1.2.4, the shell): the title in the title face and the flavour under it, on the page's own holder in
-- the window's painted header (page.head: shown with the page); its tabs ride the header's line (CONFIG.LayTabs).
-- `new`: the update a brand-new page came with (its New tag after the title); `right`: the width kept free on the
-- header's right (an element page's switch; Home's Tutorial button)
local function BuildPageHeader(page, title, flavour, new, right)
	local head = page.head
	local titleFS = Text(head, "GameFontNormalHuge", title, C.accent)
	titleFS:SetPoint("TOPLEFT", head, "TOPLEFT", CONFIG.HEAD_IN, -CONFIG.HEAD_TOP)
	page.titleText = titleFS
	-- a brand-new page's module (its registry `new`): its New tag after the title
	if new then
		W.NewTag(head, titleFS, new)
	end

	-- (Suggestion 1, point 7, 2026-11-04: at body size, as the rows' helper lines)
	local flavourFS = Text(head, "GameFontHighlight", nil, C.sub)
	flavourFS:SetPoint("TOPLEFT", titleFS, "BOTTOMLEFT", 2, -4)
	flavourFS:SetWordWrap(true)
	flavourFS:SetText(MelloUI.Lang.T(flavour))
	page.flavour = flavourFS
	page.headRight = right or 0
	CONFIG.LayHead(page)
	page.headerHeight = HeaderHeight(page)
end

-- an option by its key, in a module's options
local function OptionOf(owner, key)
	for _, o in ipairs(owner.options) do
		if o.key == key then
			return o
		end
	end
	return nil
end

local EMPTY = {}

--------------------------------------------------------------------------------
-- The layout (0.15.0, the configurator rebuild; the user, 2026-09-27/28:
-- every option in exactly ONE place): Core/ConfigLayout.lua's data
-- (MelloUI.ConfigLayout, loaded after this file) resolved against the
-- modules' option schemas once, when first needed -- the window's first
-- open, a /mello word -- never at load or login. L.Define runs with R and
-- Link recorders; each id is matched to what it names ("Module.key" the
-- module's schema option, "Module.#Name" its button of that name,
-- "Module.!enabled" the module's own switch; headers, subheaders and
-- includes are the old pages' structure, never options), and each page is
-- laid out as its tabs, each of the fixed sections (L.SECTIONS) holding its
-- rows in their order, then its link rows. A line naming an unknown page,
-- tab, section, pick or option, a per-pick row whose keys differ in type, and
-- a link whose target is not placed are reported once through the error
-- handler and left out (the page still builds). A schema option no line
-- places (and not in L.unplaced) is laid at the end of its module's home
-- page, in Advanced, so a new option is never lost.
--   Lay.Get() -> the layout:
--     pages[key]   { key, def (L.pages'), tabs = { { name, index, new,
--                  sections = { { name, rows, links } } } }, picks = { { key,
--                  label, desc } } and pickLabel[key] on a picker page, new }
--     order        the page keys in the side list's order
--     place[id]    where a setting's row is: { r, picks (the picks it is
--                  live on, per-pick and `only` rows), pickSet }
--     switchOf[module name]   its switch: { r = its switch row, id = the
--                  switch's setting id (the row may hold a key per pick) } or
--                  { header = the page whose header has it }
--   A row r: page (key), tab, section, name, type ("toggle", "slider",
--   "dropdown", "button", "picture"), and b (its one binding) or keys
--   ([pick] = binding) with distinct (the bindings in pick order) and
--   picksOf ([binding] = its picks); wide,
--   picture, swatch, free, gate (a binding), when ({ b, value, line }),
--   also, new (the update its newest setting came with, while it runs).
--   A link lk: page, tab, section, name, and target (a binding) or targets
--   ([pick] = binding).
--   A binding: { id, mod (the module whose setting it is), opt (its schema
--   option; none for a module switch), key, kind = "option" | "button" |
--   "module" }
--   Lay.Word(text) -> page key, tab name, pick   (/mello words, below)
--------------------------------------------------------------------------------

local Lay = {}
do
	local resolved = nil   -- Lay.Get's answer, made once
	local bindings = {}    -- [id] = its binding, or false: nothing by that id
	local words = nil      -- the /mello words (Lay.Word), made at the first

	local function IsOption(o)
		return type(o) == "table" and o.type ~= nil and o.type ~= "header" and o.type ~= "subheader"
			and o.type ~= "include" and not o.slot
	end

	-- (0.19.9) the feature of its own addon an id names, when that addon is
	-- not loaded (turned off in the game's AddOns list: Core.lua's
	-- MelloUI.Features): its rows are left out without a problem told
	local function FeatureOf(id)
		local name = type(id) == "string" and id:match("^([^.]+)%.") or nil
		return name and MelloUI:FeatureNotLoaded(name) and MelloUI.Features[name] or nil
	end

	-- what an id names (made once per id, the same table after)
	local function Bind(id)
		local b = bindings[id]
		if b ~= nil then
			return b or nil
		end
		b = false
		local name, rest = tostring(id):match("^([^.]+)%.(.+)$")
		local m = name and MelloUI.modules[name]
		local mover = rest and rest:match("^@scale:(.+)$")
		if m and rest == "!enabled" then
			b = { id = id, mod = m, kind = "module" }
		elseif m and mover then
			-- (one look Q4) "<Module>.@scale:<mover key>": the element's Edit
			-- Layout Size as a Scale row, one stored value (Core.lua's
			-- EntryFraction / SetEntryFraction); asleep with its module, and
			-- while Edit Layout is open (Gate)
			b = { id = id, mod = m, kind = "option", scaleKey = mover, opt = { type = "slider", name = "Scale",
				min = 0.5, max = 2, step = 0.01, percent = true,
				desc = "How big it is: Edit Layout's Size, the same value.",
				get = function() return MelloUI:EntryFraction(mover) end,
				set = function(v) MelloUI:SetEntryFraction(mover, v) end } }
		elseif m and type(m.options) == "table" then
			local button = rest:sub(1, 1) == "#" and rest:sub(2) or nil
			for _, o in ipairs(m.options) do
				if IsOption(o) and ((button and o.type == "button" and o.key == nil and o.name == button)
					or (not button and o.key == rest)) then
					b = { id = id, mod = (o.module and MelloUI.modules[o.module]) or m, opt = o, key = o.key,
						kind = o.type == "button" and "button" or "option" }
					break
				end
			end
		end
		bindings[id] = b
		return b or nil
	end
	Lay.Bind = Bind

	local function KindOf(b, picture)
		if picture then
			return "picture"
		end
		return b.kind == "module" and "toggle" or b.opt.type
	end

	local function ByLabel(a, b)
		return a.label:lower() < b.label:lower()
	end

	-- the module a page stands for: its header switch's, else the one its
	-- icon names ("module:<Name>"); nil for none
	function Lay.ModuleOf(def)
		local name = def.module or (type(def.icon) == "string" and def.icon:match("^module:(.+)$"))
		return name and MelloUI.modules[name] or nil
	end

	-- the Windows page's picks: the registry's kit panels on its Windows tab,
	-- by label; a pick's key is the panel module's name
	-- (1.0) and the picker's `own` windows, there without the registry's (MelloUI_Oldschool not loaded): the
	-- windows MelloUI's own settings belong to (ConfigLayout's Windows page)
	local function WindowPicks(own)
		local out, have = {}, {}
		for _, m in ipairs(MelloUI:ModulesInOrder()) do
			local w = m.window
			if type(w) == "table" and type(w.label) == "string" and w.tab == "Windows" then
				out[#out + 1] = { key = m.name, label = w.label, desc = w.desc }
				have[m.name] = true
			end
		end
		for _, pk in ipairs(own or EMPTY) do
			if not have[pk[1]] then
				out[#out + 1] = { key = pk[1], label = pk[2], desc = pk[3] }
			end
		end
		table.sort(out, ByLabel)
		return out
	end

	-- the update a setting came with while it runs (its New tag), else nil
	local function NewOf(b)
		local new = b.opt and b.opt.new
		if new ~= nil and MelloUI:IsNew(new) then
			return new
		end
		return nil
	end

	-- (one look, the designers: docs/plans/onelook-designer/c7-lite.md) a
	-- designer page's tabs: per element "<el>:element", then "<el>:<part>"
	-- per part; the family's key last. Each tab's info: its element, its part
	-- (nil on the element's own) and its label ("Raid > Name"). An element of
	-- a feature not loaded keeps its tabs (its rows are left out as any row
	-- of a feature not loaded)
	function Lay.Designer(def)
		local out = { names = {}, tabs = {} }
		local function Add(name, info)
			out.names[#out.names + 1] = name
			out.tabs[name] = info
		end
		for _, el in ipairs(type(def.elements) == "table" and def.elements or EMPTY) do
			Add(el.key .. ":element", { el = el, label = el.label })
			for _, part in ipairs(type(el.parts) == "table" and el.parts or EMPTY) do
				Add(el.key .. ":" .. part.key, { el = el, part = part, label = el.label .. " > " .. part.label })
			end
		end
		if type(def.family) == "table" then
			Add(def.family.key, { family = def.family, label = def.family.label })
		end
		return out
	end

	-- a designer tab's sections: a part's tab its part's sections (headings
	-- "<Part> · <Section>"), then its element's ("<Element> · <Section>");
	-- an element's or the family's tab its own only. secOf names the sections
	-- an R on this tab fills; elSecOf the element's, which an R on the
	-- element's own tab fills too (Lay.Get's R)
	function Lay.DesignerSections(t, info, SECTIONS)
		t.label, t.el, t.part, t.family = info.label, info.el, info.part, info.family
		t.elSecOf = {}
		local own = info.part or info.family
		if own then
			for _, sname in ipairs(SECTIONS) do
				local s = { name = sname, rows = {}, links = {}, heading = own.label .. " · " .. sname,
					headParts = { own.label, sname } }
				t.sections[#t.sections + 1] = s
				t.secOf[sname] = s
			end
		end
		if info.el then
			-- (2.1.9; Tereith, Discord 2026-11-06: "can i remove the shadow?"; the user: "people have trouble finding this
			-- option") an element's own word in a section's heading (`heads`): the section keeps its name and its place
			local heads = info.el.heads
			for _, sname in ipairs(SECTIONS) do
				local word = heads and heads[sname] and heads[sname].heading or sname
				local s = { name = sname, rows = {}, links = {}, heading = info.el.label .. " · " .. word, element = true,
					headParts = { info.el.label, word } }
				t.sections[#t.sections + 1] = s
				t.elSecOf[sname] = s
				if not info.part then
					t.secOf[sname] = s
				end
			end
		end
	end

	-- (1.2.4, Look's homes -- docs/plans/configurator-shell.md: "the Fonts tab is the one home of every font face and
	-- size ... in cards per module") a card: a section of its own on a tab, after the tab's sections, headed by the
	-- card's name (a module's or a part of the interface's); an R line's `card` puts its row there. Made once per tab
	-- and name, in the order the page's `cards` names them (else as the rows come)
	function Lay.Card(t, card)
		local key = "card:" .. card
		local s = t.secOf[key]
		if not s then
			s = { name = card, rows = {}, links = {}, heading = card, card = true }
			t.sections[#t.sections + 1] = s
			t.secOf[key] = s
		end
		return s
	end

	-- every element's own tab told its parts' tabs (the rows it mirrors)
	function Lay.DesignerLink(p)
		for _, t in ipairs(p.tabs) do
			if t.part then
				local home = p.tabOf[t.el.key .. ":element"]
				home.elementRows = home.elementRows or {}
				home.elementRows[#home.elementRows + 1] = t
			end
		end
	end

	-- (the languages: a switch lets the resolved layout go -- its rows keep tooltips and lines made in a language)
	function Lay.Relang()
		resolved = nil
	end

	-- (the configurator walk's round 2, 2026-11-04: Route > Flights, Quest Tracker > Objective Tracker, Chat's Messages
	-- and Whispers were tabs of one or two rows) a tab of Lay.SMALL_TAB rows or fewer (its links not counted; a designer's
	-- tabs, a feature's note and a tab whose sections the first tab lacks left as they are) is part of its page's first
	-- tab: its rows and links at the end of that tab's sections of the same names, its name leading there (a /mello
	-- word, a jump: an unknown tab name opens the first)
	Lay.SMALL_TAB = 2
	function Lay.SmallTabs(out)
		for _, p in pairs(out.pages) do
			local first = p.tabs[1]
			if not p.designer and #p.tabs > 1 and first and first.secOf then
				local keep = { first }
				for i = 2, #p.tabs do
					local t = p.tabs[i]
					local n, fits = 0, t.secOf ~= nil
					for _, sec in ipairs(t.sections) do
						for _, r in ipairs(sec.rows) do
							n = n + 1
							fits = fits and r.note == nil
						end
						if (#sec.rows > 0 or #sec.links > 0) and not first.secOf[sec.name] then
							fits = false
						end
					end
					if fits and n <= Lay.SMALL_TAB then
						for _, sec in ipairs(t.sections) do
							local to = first.secOf[sec.name]
							for _, r in ipairs(sec.rows) do
								r.tab, r.section = first, to
								to.rows[#to.rows + 1] = r
							end
							for _, lk in ipairs(sec.links) do
								lk.tab, lk.section = first, to
								to.links[#to.links + 1] = lk
							end
						end
						p.tabOf[t.name] = first
					else
						keep[#keep + 1] = t
						t.index = #keep
					end
				end
				p.tabs = keep
			end
		end
	end

	function Lay.Get()
		if resolved then
			return resolved
		end
		local out = { pages = {}, order = {}, place = {}, switchOf = {} }
		resolved = out
		local L = MelloUI.ConfigLayout
		if type(L) ~= "table" or type(L.pages) ~= "table" then
			-- (a file an update added, which this client loads only after a
			-- full restart: Home and Profiles until then, and the line once)
			MelloUI:Print("MelloUI was updated: restart the game once to finish (/reload does not load the new files).")
			return out
		end
		local problems = {}
		local function Problem(...)
			problems[#problems + 1] = string.format(...)
		end
		-- the pages, their tabs and each tab's sections
		-- (one look stage I, step 4) a page that is the painted reskin's whole (ConfigLayout's `oldschool`: Windows,
		-- Oldschool) is not made while MelloUI_Oldschool is not loaded: the rows and links aimed at it are passed
		-- by and the side list leaves it out, no problem told
		local gone = {}
		out.gone = gone
		-- (and what the layout names of MelloUI_Oldschool's -- the reskin's switch, a painted skin's, the painted part's
		-- options, links to its rows -- is passed by quietly while it is not loaded, a `when` on such a switch reading
		-- it as off; with it loaded every problem is told)
		local quiet = type(rawget(MelloUI, "Oldschool")) ~= "table"
		-- (2026-10-20, the user: "Make sure that OldSchool reskin functions that only affect the oldschool reskin are
		-- not shown without the addon MelloUI_Oldschool enabled") the ids of the rows left out for that (AddRow): never
		-- placed again as a fallback row either
		local hidden = {}
		out.hidden = hidden
		for key, def in pairs(L.pages) do
			if def.oldschool and type(rawget(MelloUI, "Oldschool")) ~= "table" then
				gone[key] = true
			else
				local p = { key = key, def = def, tabs = {}, tabOf = {} }
				-- (0.19.9) a page whose header switch is a feature's that is not
				-- loaded: the note first on each of its tabs (MakeNote)
				local feature = def.module and FeatureOf(def.module .. ".!enabled")
				local designer = def.designer and Lay.Designer(def) or nil
				for i, name in ipairs(designer and designer.names or def.tabs or EMPTY) do
					local t = { name = name, index = i, sections = {}, secOf = {} }
					if designer then
						-- (one look, the designer: a part's tab holds its rows, then
						-- its element's; an element's tab its element's only)
						Lay.DesignerSections(t, designer.tabs[name], L.SECTIONS)
					else
						for j, sname in ipairs(L.SECTIONS) do
							local s = { name = sname, rows = {}, links = {} }
							t.sections[j], t.secOf[sname] = s, s
						end
						-- (1.2.4, Look's homes: a tab's cards -- the page's `cards` -- after its sections, in their order)
						for _, card in ipairs(type(def.cards) == "table" and def.cards[name] or EMPTY) do
							Lay.Card(t, card)
						end
					end
					if feature and t.sections[1] then
						local s = t.sections[1]
						s.rows[1] = { page = key, tab = t, section = s, note = feature, name = feature.title }
					end
					p.tabs[i], p.tabOf[name] = t, t
					-- (2.1.84, Quality of Life's groups: a part with a tab name of its own -- `tab`, what its R lines,
					-- the layout's bars and the /mello words call it -- answers to that name too)
					local part = designer and designer.tabs[name].part
					if part and part.tab then
						t.alias = part.tab
						p.tabOf[part.tab] = t
					end
				end
				if designer then
					Lay.DesignerLink(p)
					p.designer = true
				end
				local picker = def.picker
				if type(picker) == "table" then
					p.picks, p.pickLabel = {}, {}
					if picker.from == "windows" then
						p.picks = WindowPicks(picker.own)
					else
						for i, pk in ipairs(picker.picks or EMPTY) do
							p.picks[i] = { key = pk[1], label = pk[2] }
						end
					end
					for _, pk in ipairs(p.picks) do
						p.pickLabel[pk.key] = pk.label
					end
				end
				if def.module then
					out.switchOf[def.module] = { header = key }
				end
				out.pages[key] = p
			end
		end
		for _, g in ipairs(L.groups or EMPTY) do
			for _, key in ipairs(g.entries) do
				if not gone[key] then
					out.order[#out.order + 1] = key
				end
			end
		end
		local place, switchOf = out.place, out.switchOf
		local function Place(id, r, picks)
			if not place[id] then
				local set = nil
				if picks then
					set = {}
					for _, k in ipairs(picks) do
						set[k] = true
					end
				end
				place[id] = { r = r, picks = picks, pickSet = set }
			end
		end
		-- a row's or a link's `when` (ConfigLayout's header), bound once: one
		-- setting { key, value | notValue }, or (0.19.4, the options audit)
		-- { any = { parts } } / { all = { parts } }, each part one of the
		-- three; nil (and a Problem) for a key with no setting
		local function BindWhen(w, pageKey, tabName)
			if type(w) ~= "table" then
				return nil
			end
			local list = w.any or w.all
			if list then
				local parts = {}
				for i, part in ipairs(list) do
					local bound = BindWhen(part, pageKey, tabName)
					if not bound then
						return nil
					end
					parts[i] = bound
				end
				if #parts == 0 then
					Problem("%s > %s: a `when` with no parts", pageKey, tabName)
					return nil
				end
				if w.any then
					return { any = parts, line = w.line }
				end
				return { all = parts, line = w.line }
			end
			local b = Bind(w.key)
			if not b then
				if quiet then
					return { const = false, value = w.value, notValue = w.notValue, line = w.line }
				end
				if not FeatureOf(w.key) then
					Problem("%s > %s: no setting '%s'", pageKey, tabName, tostring(w.key))
				end
				return nil
			end
			return { b = b, value = w.value, notValue = w.notValue, line = w.line }
		end
		-- a bound `when` that cannot hold while MelloUI_Oldschool is not loaded: it rests only on its switches (read
		-- as off, BindWhen's const) where it must hold, and they do not hold
		local function Never(w)
			local parts = w.any or w.all
			if parts then
				for i = 1, #parts do
					local never = Never(parts[i])
					if w.any and not never then
						return false
					elseif w.all and never then
						return true
					end
				end
				return w.any ~= nil
			end
			if w.b then
				return false
			end
			if w.notValue ~= nil then
				return w.const == w.notValue
			end
			return w.const ~= w.value
		end
		local function AddRow(p, t, s, what, extra)
			local r = { page = p.key, tab = t, section = s }
			local first
			if type(what) == "string" then
				-- (0.19.9) a folded feature's switch (UI Modifications'
				-- qol_<Name>, Chat's) for a feature of its own addon that
				-- is not loaded: the note where it stands, as for a
				-- module's own switch below
				local foldName = what:match("^UIModifications%.qol_(.+)$")
				local folded = foldName and FeatureOf(foldName .. ".!enabled")
				if folded then
					r.note, r.name = folded, folded.title
					s.rows[#s.rows + 1] = r
					return r
				end
				first = Bind(what)
				if not first then
					local feature = FeatureOf(what)
					if not feature then
						if not quiet then
							Problem("%s > %s: no option '%s'", p.key, t.name, what)
						end
					elseif what:sub(-9) == ".!enabled" then
						-- (0.19.9) where its switch stands: one line saying it
						-- is not loaded (MakeNote); its other rows left out
						r.note, r.name = feature, feature.title
						s.rows[#s.rows + 1] = r
						return r
					end
					return
				end
				r.b = first
			elseif not p.picks then
				Problem("%s > %s: a row per pick on a page with no picker", p.key, t.name)
				return
			else
				local map = what
				if what.from == "windows" then
					map = {}
					for _, pk in ipairs(p.picks) do
						map[pk.key] = "UIModifications." .. pk.key
					end
				end
				for k in pairs(map) do
					-- (1.0: without MelloUI_Oldschool the painted windows' picks are not there -- their rows' keys for
					-- them passed by quietly, as the rest of Oldschool's)
					if k ~= "*" and not p.pickLabel[k] and not quiet then
						Problem("%s > %s: no pick '%s'", p.key, t.name, tostring(k))
					end
				end
				r.keys, r.distinct, r.picksOf = {}, {}, {}
				for _, pk in ipairs(p.picks) do
					local id = map[pk.key] or map["*"]
					local b = id and Bind(id)
					if id and not b then
						if not FeatureOf(id) and not quiet then
							Problem("%s > %s: no option '%s'", p.key, t.name, id)
						end
					elseif b then
						r.keys[pk.key] = b
						local list = r.picksOf[b]
						if not list then
							list = {}
							r.picksOf[b] = list
							r.distinct[#r.distinct + 1] = b
						end
						list[#list + 1] = pk.key
					end
				end
				first = r.distinct[1]
				if not first then
					return
				end
			end
			r.type = KindOf(first, extra.picture)
			for _, b in ipairs(r.distinct or EMPTY) do
				if KindOf(b, extra.picture) ~= r.type then
					Problem("%s > %s: '%s' is a %s, '%s' a %s", p.key, t.name, first.id, r.type, b.id, KindOf(b))
					return nil
				end
			end
			r.name = extra.name or (first.kind == "module" and first.mod.title) or first.opt.name or first.id
			r.wide, r.picture, r.swatch, r.also = extra.wide, extra.picture, extra.swatch, extra.also
			r.shared = extra.shared   -- (one look, the designers: the Shared mark, W.Row's opts.shared)
			-- (2.1.84, the designers' Parts list: a toggle that hides its part -- the part's Show there, mirrored,
			-- and no row of its own beside a stage: DUI.ShowKeys, DUI.Made)
			r.asShow = extra.asShow
			-- (2.1.84, the feature bar: the layout's `bars`) the tab's own switch: the bar on top of the tab is its
			-- place, CONFIG.Bar -- no row
			local bars = L.bars and L.bars[p.key]
			if bars and (bars[t.name] or (t.alias and bars[t.alias])) == first.id then
				r.bar = true
				t.barRow = r
			end
			r.sharedWith = extra.sharedWith
			r.free = (extra.free or (first.opt and first.opt.free)) and true or nil
			r.always = extra.always   -- (2.1.120: its own module's switch never puts it to sleep: Gate)
			-- (one-look D6) the module whose switches the row sleeps with while
			-- its key's own module is off (any-of: Gate)
			if extra.owner then
				r.owner = MelloUI:GetModule(extra.owner)
				-- (one look C12: a feature addon the player turned off -- Group
				-- Frames -- owns nothing: the row sleeps with its own module's)
				if not r.owner and not MelloUI:FeatureNotLoaded(extra.owner) then
					Problem("%s > %s: no module %s", p.key, t.name, tostring(extra.owner))
				end
			end
			if extra.gate then
				r.gate = Bind(extra.gate)
				if not r.gate and not quiet then
					Problem("%s > %s: no switch '%s'", p.key, t.name, extra.gate)
				end
			end
			if extra.when then
				r.when = BindWhen(extra.when, p.key, t.name)
			end
			-- (2.1.76; the user, of the group moment: "This is a easter egg, i dont want people to know what it is until
			-- they join a group with another melloui user") a row kept out until its module's saved value is true
			-- (extra.reveal = "Module.key"), read as the pages are laid: once revealed it shows from the next layout
			if extra.reveal then
				local name, key = tostring(extra.reveal):match("^([^.]+)%.(.+)$")
				local db = name and MelloUI.modules[name] and MelloUI:GetModuleDB(name)
				if not (type(db) == "table" and db[key] == true) then
					for _, b in ipairs(r.distinct or { first }) do
						hidden[b.id] = true
					end
					return nil
				end
			end
			-- a row that only lives while a switch of MelloUI_Oldschool's is on (its gate, its `when`): left out
			-- while that addon is not loaded
			if quiet and ((extra.gate and not r.gate) or (r.when and Never(r.when))) then
				for _, b in ipairs(r.distinct or { first }) do
					hidden[b.id] = true
				end
				return nil
			end
			-- (0.19.4) a row with a key per pick: a `when` per key, by id
			if extra.whenFor then
				r.whenFor = {}
				for id, w in pairs(extra.whenFor) do
					r.whenFor[id] = BindWhen(w, p.key, t.name)
				end
			end
			for _, b in ipairs(r.distinct or { first }) do
				r.new = r.new or NewOf(b)
				Place(b.id, r, r.picksOf and r.picksOf[b] or nil)
				if b.kind == "module" then
					-- (its id kept: a row with a key per pick has no r.b --
					-- the Windows page's switch row, Bags by Kind off, 0.19.4)
					switchOf[b.mod.name] = { r = r, id = b.id }
				end
			end
			s.rows[#s.rows + 1] = r
			return r
		end
		local function Section(pageKey, tab, section, card)
			local p = out.pages[pageKey]
			local t = p and p.tabOf[tab]
			local s = t and t.secOf[section]
			if s and card then
				s = Lay.Card(t, card)
			end
			if not s and not gone[pageKey] then
				Problem("no page / tab / section %s > %s > %s", tostring(pageKey), tostring(tab), tostring(section))
			end
			return p, t, s
		end
		local links = {}
		local function R(pageKey, tab, section, what, extra)
			-- (a row on a page of MelloUI_Oldschool's while it is not loaded -- the borders, the parchment sheets --
			-- is the reskin's: hidden, never placed again as a fallback row in its module's Advanced)
			if gone[pageKey] then
				local ids = type(what) == "string" and { what } or (type(what) == "table" and not what.prefix and what) or EMPTY
				for _, id in pairs(ids) do
					if type(id) == "string" then
						hidden[id] = true
					end
				end
				return
			end
			local p, t, s = Section(pageKey, tab, section, extra and extra.card)
			if not s then
				return
			end
			extra = extra or EMPTY
			if type(what) == "table" and what.prefix then
				-- every button of that module, in its order
				local name = tostring(what.prefix):match("^([^.]+)%.#$")
				local m = name and MelloUI.modules[name]
				for _, o in ipairs(m and m.options or EMPTY) do
					if IsOption(o) and o.type == "button" and o.key == nil and type(o.name) == "string" then
						AddRow(p, t, s, name .. ".#" .. o.name, extra)
					end
				end
				return
			end
			local r = AddRow(p, t, s, what, extra)
			-- (one look, the designer) an element's row is on every tab of its
			-- element, under that tab's part rows: the same row, one place
			if r and t.elementRows then
				for _, other in ipairs(t.elementRows) do
					local os = other.elSecOf[section]
					os.rows[#os.rows + 1] = r
				end
			end
		end
		local function Link(pageKey, tab, section, target, label, extra)
			local p, t, s = Section(pageKey, tab, section)
			if s then
				links[#links + 1] = { page = pageKey, p = p, tab = t, section = s, target = target, name = label,
					when = extra and extra.when and BindWhen(extra.when, pageKey, t.name) or nil }
			end
		end
		local ok, err = pcall(L.Define, R, Link)
		if not ok then
			Problem("its rows stopped: %s", tostring(err))
		end
		-- the links, now that every setting has its place
		for _, lk in ipairs(links) do
			local target = lk.target
			local good = true
			if type(target) == "table" then
				lk.targets = {}
				local map = target
				for _, pk in ipairs(lk.p.picks or EMPTY) do
					local id = map[pk.key] or map["*"]
					local b = id and Bind(id)
					if b and place[b.id] then
						lk.targets[pk.key] = b
					elseif id then
						good = false
						if not FeatureOf(id) and not quiet then
							Problem("%s > %s: the link '%s' names '%s', which has no place", lk.page, lk.tab.name, lk.name, id)
						end
					end
				end
				lk.target = nil
			else
				local b = Bind(target)
				if b and place[b.id] then
					lk.target = b
				else
					good = false
					if not FeatureOf(target) and not quiet then
						Problem("%s > %s: the link '%s' names '%s', which has no place", lk.page, lk.tab.name, lk.name, tostring(target))
					end
				end
			end
			lk.p = nil
			-- (a link that only means something while a switch of MelloUI_Oldschool's is on: left out without it)
			if good and quiet and lk.when and Never(lk.when) then
				good = false
			end
			if good then
				local list = lk.section.links
				list[#list + 1] = lk
			end
		end
		-- a schema option no line places (and not left out on purpose): at the
		-- end of its module's home page, in Advanced
		local unplaced = L.unplaced or EMPTY
		for _, name in ipairs(MelloUI.moduleOrder) do
			local m = MelloUI.modules[name]
			for _, o in ipairs(type(m.options) == "table" and m.options or EMPTY) do
				if IsOption(o) then
					local id = o.key ~= nil and (name .. "." .. tostring(o.key)) or (name .. ".#" .. tostring(o.name))
					if not place[id] and not unplaced[id] and not hidden[id] then
						local key, tab = Lay.HomeOf(out, name)
						local p = key and out.pages[key]
						local t = p and (p.tabOf[tab] or p.tabs[1])
						local r = t and AddRow(p, t, t.secOf.Advanced, id, EMPTY)
						if r then
							r.fallback = true   -- (the checks look for these: every option has its R line)
						end
					end
				end
			end
		end
		Lay.SmallTabs(out)
		-- the New tags: a tab holding a row new in the running update, a page
		-- with one or whose module is new itself (its header's, else the one
		-- its icon names: Reminders); (2.1.20) a page new itself, its def's `new` (the Animations page)
		for _, p in pairs(out.pages) do
			local m = Lay.ModuleOf(p.def)
			p.new = (m ~= nil and MelloUI:IsNew(m.new)) or (p.def.new ~= nil and MelloUI:IsNew(p.def.new)) or nil
			for _, t in ipairs(p.tabs) do
				for _, s in ipairs(t.sections) do
					for _, r in ipairs(s.rows) do
						if r.new then
							t.new, p.new = true, true
						end
					end
					if not t.firstSection and (#s.rows > 0 or #s.links > 0) then
						t.firstSection = s
					end
				end
			end
		end
		if #problems > 0 then
			geterrorhandler()("MelloUI: the Configurator's layout (Core/ConfigLayout.lua): " .. table.concat(problems, "; "))
		end
		return out
	end

	-- A module's home page: the page holding most of its rows (a panel's
	-- Painted Skin and a feature's switch count as its own), and the tab of its
	-- first row there; a window panel's is the Windows page on its pick
	local counts = nil   -- [module name] = { [page key] = rows }, first[name][page] = its first row
	local function Count(lay)
		if counts then
			return counts
		end
		counts = { n = {}, first = {} }
		local function Add(name, r)
			local n = counts.n[name]
			if not n then
				n = {}
				counts.n[name], counts.first[name] = n, {}
			end
			n[r.page] = (n[r.page] or 0) + 1
			counts.first[name][r.page] = counts.first[name][r.page] or r
		end
		for _, key in ipairs(lay.order) do
			local p = lay.pages[key]
			for _, t in ipairs(p and p.tabs or EMPTY) do
				for _, s in ipairs(t.sections) do
					for _, r in ipairs(s.rows) do
						for _, b in ipairs(r.distinct or { r.b }) do
							Add(b.mod.name, r)
							local key2 = b.mod.name == "UIModifications" and type(b.key) == "string" and b.key
							local driven = key2 and (key2:match("^qol_(.+)$") or key2)
							if driven and MelloUI.modules[driven] then
								Add(driven, r)
							end
						end
					end
				end
			end
		end
		return counts
	end

	function Lay.HomeOf(lay, name)
		local m = MelloUI.modules[name]
		local w = m and m.window
		if type(w) == "table" and w.tab == "Windows" and lay.pages.Windows then
			return "Windows", nil, name
		end
		local c = Count(lay)
		local n = c.n[name]
		if not n then
			return nil
		end
		local best, most = nil, 0
		for _, key in ipairs(lay.order) do
			if (n[key] or 0) > most then
				best, most = key, n[key]
			end
		end
		if not best then
			return nil
		end
		local r = c.first[name][best]
		return best, r.tab.name, nil
	end

	-- a page word: lower case, spaces out ("screen text" -> "screentext");
	-- and with only its letters and digits ("bars & meters" -> "barsmeters")
	local function Norm(s)
		return (tostring(s or ""):lower():gsub("%s+", ""))
	end
	local function Alnum(s)
		return (tostring(s or ""):lower():gsub("[^%w]", ""))
	end

	local function Words()
		if words then
			return words
		end
		local lay = Lay.Get()
		words = { pages = {}, extra = {}, modules = {} }
		for key, p in pairs(lay.pages) do
			words.pages[Norm(key)] = key
			words.pages[Norm(p.def.title)] = key
			words.pages[Alnum(p.def.title)] = key
		end
		local L = MelloUI.ConfigLayout
		for w, t in pairs(L and L.words or EMPTY) do
			words.extra[Norm(w)] = t
		end
		for _, name in ipairs(MelloUI.moduleOrder) do
			local key, tab, pick = Lay.HomeOf(lay, name)
			if key then
				local t = { key, tab, pick = pick }
				words.modules[Norm(name)] = t
				local title = Norm(MelloUI.modules[name].title)
				words.modules[title] = words.modules[title] or t
			end
		end
		-- (1.0) a picker page's own picks by their key and label -- the Windows page's Bags, Bank, ...: the bag
		-- window's cog asks for "BackpackPanel", a module only Oldschool brings
		for key, p in pairs(lay.pages) do
			for _, pk in ipairs(p.def.picker and p.def.picker.own or EMPTY) do
				local t = { key, nil, pick = pk[1] }
				words.modules[Norm(pk[1])] = words.modules[Norm(pk[1])] or t
				words.modules[Norm(pk[2])] = words.modules[Norm(pk[2])] or t
			end
		end
		return words
	end

	-- /mello <words> (7.2): the whole text, lower case, spaces out -- a page's
	-- key or title, home, then the layout's own words, then a module's name or
	-- title through its home page (a window panel's pick). Nil: no page.
	function Lay.Word(text)
		local w = Norm(text)
		if w == "" then
			return nil
		end
		local all = Words()
		local key = all.pages[w] or all.pages[Alnum(text)]
		if key then
			return key
		end
		if w == "home" then
			return "Home"
		end
		-- (2.1.44) the Addons page, its Compatibility tab by its own name
		if w == "addons" then
			return "Addons"
		elseif w == "compatibility" then
			return "Addons", "Compatibility"
		elseif w == "installedaddons" then
			return "Addons", "Installed"   -- (2.1.52: Get Questie's place, MelloUI.Integrations.Open)
		end
		local t = all.extra[w] or all.modules[w]
		if t and t[1] and resolved.pages[t[1]] then
			return t[1], t[2], t.pick
		end
		return nil
	end
end

-- A page's title, icon and flavour: its layout entry's, else those of the
-- module it names (its registry `icon` and `flavour`: "module:<Name>", or
-- the page's own module)
local function PageTitle(key)
	local L = MelloUI.ConfigLayout
	local def = L and L.pages and L.pages[key]
	return def and def.title or key
end
local function PageMeta(key)
	if key == "Home" then
		return LOGO, HOME_FLAVOUR
	elseif key == "Profiles" then
		return PROFILES_META.icon, PROFILES_META.flavour
	elseif key == "Supporters" then
		return CONFIG.SUPPORTERS_META.icon, CONFIG.SUPPORTERS_META.flavour
	elseif key == "Addons" then
		return CONFIG.ADDONS_META.icon, CONFIG.ADDONS_META.flavour
	end
	local L = MelloUI.ConfigLayout
	local def = L and L.pages and L.pages[key]
	if not def then
		return DEFAULT_ICON, ""
	end
	local icon, flavour = def.icon, def.flavour
	local named = type(icon) == "string" and icon:match("^module:(.+)$")
	local m = (named and MelloUI.modules[named]) or nil
	local own = def.module and MelloUI.modules[def.module]
	if def.set then
		-- (2026-10-20) the page's picture in MelloUI's icon set, shown bare (W.IconBox)
		icon = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\" .. def.set
	elseif named or not icon then
		icon = m and (Meta(m)) or DEFAULT_ICON
	end
	if not flavour then
		local from = own or m
		flavour = from and select(2, Meta(from)) or ""
	end
	return icon, flavour
end

--------------------------------------------------------------------------------
-- Element pages (0.15.0, the rebuild; SPEC sections 1.2, 5): a page of the
-- layout -- its header (the page's switch on a page one module owns, Reset
-- this page; on a picker page the picker, Copy from and, on Unit Frames, the
-- live preview), its tabs, and on each tab the sections in their fixed
-- order, each a heading (W.Header) over its rows and then its link rows.
-- Every row is made from a job, a few a frame (MakeRows), in both looks.
--   A row's setting on a picker page is the CURRENT pick's (`page.pick`,
--   kept for the session per page): a row per pick reads and writes the
--   pick's key, takes that key's range, values and pictures, and is dimmed
--   ("Not for Pet") on a pick that has none; a row one key serves on several
--   picks says "shared" (its tooltip names them); a row that is one key for
--   every pick shows its `wide` hint. Apply to all ("All", left of a row per
--   pick with several keys) shows while those keys differ.
--   A row sleeps (W.Gate: dimmed, its hint slot saying what wakes it, a
--   click on it jumping there) on the first of: 1 the pick, 2 UI
--   Modifications off (a row it drives, unless `free`), 3 its module's own
--   switch off (a feature with a switch of its own), 4 its area off (a folded
--   feature's qol_ switch; a kit panel's Painted Skin -- on the Windows page
--   the CURRENT pick's, so a window wearing another panel's keys stays live
--   on its own switch -- and the reskin), 5 its schema's parent / requires,
--   6 the layout's extra gate / when.
--   Every bulk write (Copy from, All, Reset this page) is one MelloUI:Batch;
--   the painted skins' and features' switches in it go through UI
--   Modifications' SetAreas, which refuses a painted skin in combat: then
--   nothing is written and one line says why. Copy from and Reset this page
--   ask first (the user, 2026-09-29: MelloUI:Confirm, Modules/KitWindow.lua),
--   naming the picks and how many settings change; nothing is asked when
--   nothing would change (the line says so at once), and the answer writes
--   the picks the question named, whatever is picked by then.
--   The page on show is refreshed once a frame however many settings change
--   (the bus's 'setting' and 'module' mark it stale and ask the kit's next
--   frame; a hidden page is refreshed on its next show).
--------------------------------------------------------------------------------

-- (what the rest of the file uses of the block)
local BuildElementPage, JumpTo, ShowPage, RevealRow, AskPageRefresh, RelistPages, EntryLive
local pickOf = {}   -- [page key] = its pick, kept for the session (both looks' pages share it)
do
local ROW_H = { toggle = ROW_HEIGHT, slider = SLIDER_ROW_HEIGHT, dropdown = ROW_HEIGHT, button = ROW_HEIGHT,
	picture = ROW_HEIGHT, shape = W.SHAPE_ROW_HEIGHT, colour = ROW_HEIGHT }
-- a row's height: its type's, or a canvas's own (its option's `height`, or `heightAt(width)` of the width the canvas
-- gets in `sec` -- the Group Frames' designer stacks in the narrow column beside the stage, Suggestion 1 point 1)
local function RowH(r, sec)
	if r.type == "canvas" then
		local b = r.b or (r.distinct and r.distinct[1])
		local opt = b and b.opt
		local h = opt and opt.height
		if opt and type(opt.heightAt) == "function" then
			h = opt.heightAt(math.max(0, (sec and Num(sec:GetWidth()) or 0) - 2 * SEC_INSET))
		end
		return Num(h) or ROW_HEIGHT
	end
	return ROW_H[r.type] or ROW_HEIGHT
end
-- where a typed row's control starts, from the row's right edge (W.ClipRow's
-- span: the texts end 10 px left of it)
local SPAN = { toggle = 12 + 26, slider = 14 + 256, dropdown = 14 + 200, picture = 14 + 200, shape = 14 + 220,
	colour = 14 + 50 }
local SECTION_GAP = 8       -- between a tab's sections
local ALL_W, ALL_GAP = 44, 8   -- Apply to all's button, and its room left of the control
local SWATCH_SPEC = { width = 50, height = 14 }
local SWATCH_GAP = 8
local PICKER_W, COPY_W, PICKER_LINE = 180, 150, 26
-- (0.19.9) a page's own action beside its picker, as the page names it (Core/ConfigLayout.lua `action`): the Action
-- Bars page's Keybind Mode (Modules/KeybindMode.lua: MelloUI's own, the game's never opened). It leaves the
-- configurator while you bind and opens it again after
local KEYBIND_MODE = { name = "Keybind Mode", width = 140 }
local KeybindModeClick = Shared("OnClick on the configurator's Keybind Mode", function()
	local K = MelloUI.KeybindMode
	if K then
		K:Start("config")
	end
end, "script")
local RESET_W = 120
local PREVIEW_H = 96        -- the live preview (Core/ConfigPreview.lua), at the content's top right

-- the texts (in-game words: no tool or other addon named)
local TEXT = {
	enabled = "Enabled",
	reset = "Reset this page",
	resetTip = "Every setting on this page back to its default: every tab, and on a page with a picker the one picked "
		.. "(and what every pick shares). Switches of whole modules and what belongs to your character stay as they are. "
		.. "It asks first.",
	resetDone = "%s: %s reset to default.",
	resetNone = "%s: every setting on this page is at its default already.",
	resetAsk = "Reset every setting on the %s page to its default? It changes %s.",
	resetAskPick = "Reset every setting on the %s page for %s to its default? It changes %s.",
	resetShared = "%s (%d shared with other %ss)",
	resetAccept = "Reset",
	copy = "Copy from…",
	copyTip = "Every setting this page keeps per %s, copied from the %s you choose to the one shown. What they share is one setting already. It asks first.",
	copied = "%s: %s copied from %s to %s.",
	-- (0.19.9: a feature of its own addon, turned off in the game's AddOns list)
	notLoaded = "%s is not loaded",
	notLoadedHint = "Tick %s in the game's AddOns list, then reload.",
	copiedNone = "%s: %s has the settings of %s already.",
	copyAsk = "Copy the %s settings to %s? It changes %s.",
	copyAccept = "Copy",
	cancel = "Cancel",
	all = "All",
	allTip = "Set this for every %s that has it: %s.",
	allDone = "%s: %s set for every %s.",
	shared = "shared",
	sharedTip = "One setting for %s%s.",
	also = " (%s too)",
	notFor = "Not for %s",
	switchOn = "Switch on \"%s\" first.",
	switchOnAt = "Switch on \"%s\" first (%s).",
	pickIn = "Pick \"%s\" in \"%s\" first.",
	pickAt = "Pick \"%s\" in \"%s\" first (%s).",
	goTo = "Go to \"%s\"",   -- (Suggestion 1, point 8: a tab's gate line, its button: CONFIG.EmptyLine)
	-- (point 5: a section's links, CONFIG.MakeLinks -- the page they live on; the jump's way back, CONFIG.ShowBack)
	linksLead = "On %s", backTo = "Back to %s",
	slotPart = "Click to open its settings.",
	tabWhere = "%s tab",
	uim = "UI Modifications",
	pickTip = "The %s this page's settings are for. Rows it has no setting for are dimmed.",
	nothing = "Nothing to set here yet.",
	scaleBusy = "Edit Layout is open: size it there.",
	parts = "Parts:",   -- (the designers' Parts line)
	listShow = "Show",   -- (2.1.84: the Parts list's switches, their heading)
	pickPart = "Nothing to pick on it: its options are below.",
	-- (the designers' block heads: shell-plan 4.6 / 4.8)
	resetPart = "Reset part",
	resetPartTip = "This part's settings back to their defaults, and its place on the frame. Switches of whole "
		.. "modules and what belongs to your character stay as they are. It asks first.",
	resetBlock = "Reset %s",
	-- (2.1.84, the feature bar: a tab whose feature is off, with nothing else to show)
	barOff = "%s: off", barWake = "Switch it on above: the settings on this tab wake with it.",
	resetBlockTip = "Every setting of %s back to its default%s. Switches of whole modules and what belongs to your "
		.. "character stay as they are. It asks first.",
	resetElWhat = ": its own and its parts' (not All frames', not the places on the frame)",
	blockAsk = "Put every setting of %s back to its default? It changes %s.",
	blockPlace = "its place on the frame",
	blockNone = "%s: %s is at its default already.",
	copyElTip = "Every setting %s keeps for itself, copied from the one you choose; what they share is one setting "
		.. "already. It asks first.",
}
local AREAS_REFUSED = "Not in combat: this would switch painted skins."   -- (UI Modifications' own line, areasRefused)

local function Settings(n)
	return n == 1 and MelloUI.Lang.T("1 setting") or MelloUI.Lang.F("%d settings", n)
end

-- "A", "A and B", "A, B and C" (each label in the language in use, the "and" too)
local function Join(list)
	local n = #list
	local T = MelloUI.Lang.T
	if n <= 1 then
		return T(list[1] or "")
	end
	local head = {}
	for i = 1, n - 1 do
		head[i] = T(list[i])
	end
	return MelloUI.Lang.F("%s and %s", table.concat(head, ", "), T(list[n]))
end

local function LabelsOf(p, picks)
	local out = {}
	for i, k in ipairs(picks) do
		out[i] = p.pickLabel[k] or k
	end
	return out
end

-- a module driven by UI Modifications: UI Modifications itself, a kit
-- panel (its registry `window`) or a folded feature (its `tweak`)
local drivenOf = {}
local function Driven(m)
	local d = drivenOf[m]
	if d == nil then
		d = m.name == "UIModifications" or type(m.window) == "table" or type(m.tweak) == "table"
		drivenOf[m] = d
	end
	return d
end

-- a setting as it is now: read as stored (the module's defaults not laid on
-- again for every read: GetModuleDB walks them all), its default when unset
local function Setting(m, key)
	local all = MelloUI.db and MelloUI.db.modules
	local db = all and all[m.name]
	local v = db and db[key]
	if v == nil then
		v = m.defaults[key]
	end
	return v
end

-- a binding's value: a module's switch, a setting read another way
-- (`opt.get`: the Kit Colours the kit draws), or the setting
local function ValueOf(b)
	if not b then
		return nil
	end
	if b.kind == "module" then
		return MelloUI:IsModuleEnabled(b.mod.name)
	end
	local opt = b.opt
	if opt.get then
		return opt.get(MelloUI:GetModuleDB(b.mod.name))
	end
	return Setting(b.mod, b.key)
end

local function Write(b, value)
	if b.kind == "module" then
		MelloUI:SetModuleEnabled(b.mod.name, value)
		MelloUI:RefreshConfig()
		return
	end
	if b.opt.set then
		b.opt.set(value)   -- (a Scale row: the mover's store, its own setting path)
		return
	end
	MelloUI:NotifySettingChanged(b.mod.name, b.key, value)
end

-- the setting a row reaches on the page's pick (or on `pick`: a question's,
-- asked on another): the pick's key (nil: none for it), its one key (nil
-- while the pick is not one of `only`)
local function Current(page, r, pick)
	pick = pick or page.pick
	local keys = r.keys
	if keys then
		return keys[pick]
	end
	return r.b
end
-- the setting whose schema a row's controls are made from: the pick's, else
-- its first
local function Shape(page, r)
	return Current(page, r) or r.b or r.distinct[1]
end

-- a row that has a setting on this pick
function EntryLive(page, r, pick)
	if r.keys then
		return r.keys[pick] ~= nil
	end
	return true
end

-- The choices of a picture row's setting: a border kind's (Kit.borderKinds,
-- by key) or the section of its module's PickerGroups with that key (a panel
-- that is off still answers: its groups are static tables); kept on the
-- binding
local function Choices(b)
	if b.choices == nil then
		b.choices = false
		local K = MelloUI.Kit
		if b.mod.name == "UIModifications" and K and type(K.borderKinds) == "table" then
			for _, k in ipairs(K.borderKinds) do
				if k.key == b.key then
					b.choices, b.pictureKind = k.values, k.preview or "rim"
				end
			end
		end
		if not b.choices and type(b.mod.PickerGroups) == "function" then
			local ok, groups = pcall(b.mod.PickerGroups, b.mod)
			for _, g in ipairs(ok and type(groups) == "table" and groups or EMPTY) do
				for _, s in ipairs(g.sections or EMPTY) do
					if s.key == b.key then
						b.choices, b.pictureKind = s.choices, s.kind
					end
				end
			end
		end
	end
	return b.choices or EMPTY, b.pictureKind
end

-- a value as another key of the same row takes it: a switch's as it is, a
-- slider's kept in its range and on its step, a dropdown's or a picture's
-- only when that key offers it (nil: not taken)
local function Fit(b, v)
	if v == nil or b.kind ~= "option" then
		return nil
	end
	local opt = b.opt
	local t = opt.type
	if t == "toggle" then
		return v and true or false
	elseif t == "slider" then
		if type(v) ~= "number" then
			return nil
		end
		v = W.Round(v, opt.step)
		return math.max(opt.min or v, math.min(opt.max or v, v))
	end
	local values = t == "dropdown" and opt.values or (Choices(b))
	for _, entry in ipairs(type(values) == "table" and values or EMPTY) do
		if entry.value == v then
			return v
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- The gates (5.3): the first that fails, as W.Gate wants it -- live, why,
-- line -- and where a click on the sleeping row jumps (an id, or
-- "!page:<key>" for a page's header switch, with the pick it needs)
--------------------------------------------------------------------------------

local lines = {}   -- [why][where or ""] = the line (made once each)
local function SwitchLine(why, where)
	local byWhere = lines[why]
	if not byWhere then
		byWhere = {}
		lines[why] = byWhere
	end
	local w = where or ""
	local line = byWhere[w]
	if not line then
		line = where and MelloUI.Lang.F(TEXT.switchOnAt, why, where) or MelloUI.Lang.F(TEXT.switchOn, why)
		byWhere[w] = line
	end
	return line
end
-- (el-13) a setting with no row of its own whose value another row picks: its schema's `setBy` ({ key, value,
-- label }: the painted reskin, picked as Oldschool in Look > General's Skin). One table (Config.lua is near Lua's
-- 200 locals): SetBy.lines[setBy][where or ""] = the line, SetBy.of[id] = the setBy, the picking row's id kept on it
-- (false for any other: found once per id)
local SetBy = { lines = {}, of = {} }
function SetBy.Line(by, why, where)
	local byWhere = SetBy.lines[by]
	if not byWhere then
		byWhere = {}
		SetBy.lines[by] = byWhere
	end
	local w = where or ""
	local line = byWhere[w]
	if not line then
		local T = MelloUI.Lang.T
		line = where and MelloUI.Lang.F(TEXT.pickAt, T(by.label), why, where) or MelloUI.Lang.F(TEXT.pickIn, T(by.label), why)
		byWhere[w] = line
	end
	return line
end
local notFor = {}   -- [pick label] = "Not for <pick>"
local function NotFor(label)
	local line = notFor[label]
	if not line then
		line = MelloUI.Lang.F(TEXT.notFor, label)
		notFor[label] = line
	end
	return line
end

-- where a place is seen from this page: nil here (its tab), else the other
-- page's title with the pick it is on when it is not on every pick there
-- ("Windows > Bags": a row per pick is named by its shared label; a
-- designer's by its element and part, "Bars > Menu & Bags > Bag bar"),
-- the pick it needs here (its label, and its key for the jump), or the
-- other tab it is on ("Minimap tab")
local farWhere, tabWhere = {}, {}   -- [place] / [tab name] = the text (made once each)
-- (the languages: these lines are made in the language in use, so a switch lets them go)
function Lay.WipeLines()
	wipe(lines)
	wipe(SetBy.lines)
	wipe(notFor)
	wipe(farWhere)
	wipe(tabWhere)
end
local function WhereOf(page, place, row)
	local r = place.r
	local pick = place.pickSet and place.picks[1]
	if r.page ~= page.name then
		local where = farWhere[place]
		if not where then
			local other = pick and Lay.Get().pages[r.page]
			local label = other and other.picks and #place.picks < #other.picks and other.pickLabel[pick]
			-- (a designer's row: its element and part, "Bars > Menu & Bags > Bag bar" -- the tab's own label)
			local t = r.tab
			local T = MelloUI.Lang.T
			where = (label and (T(PageTitle(r.page)) .. " > " .. T(label)))
				or (t and t.el and (T(PageTitle(r.page)) .. " > " .. T(t.label))) or T(PageTitle(r.page))
			farWhere[place] = where
		end
		return where, nil
	end
	if pick and page.pick and not place.pickSet[page.pick] then
		return page.lay.pickLabel[pick] or pick, pick
	end
	if r.tab ~= row.tab then
		local name = r.tab.label or r.tab.name
		local where = tabWhere[name]
		if not where then
			where = MelloUI.Lang.F(TEXT.tabWhere, name)
			tabWhere[name] = where
		end
		return where, nil
	end
	return nil, nil
end

function SetBy.Of(id)
	local by = SetBy.of[id]
	if by == nil then
		local name, key = id:match("^([^.]+)%.(.+)$")
		local m = name and MelloUI.modules[name]
		local o = m and OptionOf(m, key)
		by = (o and type(o.setBy) == "table") and o.setBy or false
		if by then
			by.id = name .. "." .. by.key
		end
		SetBy.of[id] = by
	end
	return by
end

-- a switch that is off, by its id: its row's label where it is placed (one with no row of its own: the row that
-- picks it, and its choice)
local function Off(page, row, id, fallback)
	local place = Lay.Get().place[id]
	if not place then
		local by = SetBy.Of(id)
		local at = by and Lay.Get().place[by.id]
		if at then
			local why = at.r.name
			local where, pick = WhereOf(page, at, row)
			return false, why, SetBy.Line(by, why, where), by.id, pick
		end
		return false, fallback, SwitchLine(fallback), nil
	end
	local why = place.r.name
	local where, pick = WhereOf(page, place, row)
	return false, why, SwitchLine(why, where), id, pick
end

-- a bound `when` (BindWhen): one setting has (or has not) its value, any
-- part holds, every part holds
local function WhenHolds(w)
	local parts = w.any or w.all
	if parts then
		local any = w.any ~= nil
		for i = 1, #parts do
			if WhenHolds(parts[i]) == any then
				return any
			end
		end
		return not any
	end
	local v = w.const   -- (a switch of MelloUI_Oldschool's while it is not loaded: off, BindWhen)
	if w.b then
		v = ValueOf(w.b)
	end
	if w.notValue ~= nil then
		return v ~= w.notValue
	end
	return v == w.value
end

-- a compound `when` that does not hold: the first switch among its parts
-- that does not hold either, by its id (a click on the sleeping row goes
-- there, as a `gate`'s does: the text-to-speech rows to Read Unvoiced
-- Lines); nil where no part is a switch
local function WakingSwitch(w)
	local parts = w.any or w.all
	if parts then
		for i = 1, #parts do
			local id = not WhenHolds(parts[i]) and WakingSwitch(parts[i])
			if id then
				return id
			end
		end
		return nil
	end
	local b = w.b
	if b and (b.kind == "module" or (b.opt and b.opt.type == "toggle")) then
		return b.id
	end
	return nil
end

-- (the configurator walk, 2026-11-04: a tab waiting on another setting's value had no Go to button) the setting that
-- wakes a `when`: its switch (WakingSwitch), else the first part that does not hold, a value's setting
function CONFIG.WakingSetting(w)
	local id = WakingSwitch(w)
	if id then
		return id
	end
	local parts = w.any or w.all
	if parts then
		for i = 1, #parts do
			id = not WhenHolds(parts[i]) and CONFIG.WakingSetting(parts[i])
			if id then
				return id
			end
		end
		return nil
	end
	return w.b and w.b.id or nil
end

local function Gate(page, r)
	-- 1: the pick
	local b = Current(page, r)
	if not b then
		local label = page.lay.pickLabel[page.pick] or tostring(page.pick)
		return false, nil, NotFor(label)
	end
	-- (one look Q4) a Scale row sleeps while Edit Layout is open: it holds
	-- the element's size then (one value, one place to set it at a time)
	if b.scaleKey and MelloUI.LayoutSession and MelloUI.LayoutSession.Active() then
		return false, nil, TEXT.scaleBusy
	end
	local m = b.mod
	-- (one-look D6) a row whose key a core module reads from another module's
	-- table sleeps with that module's switches while its own module is off
	-- (any-of: the layout's `owner`; Bar Textures' Health Bar Colour, which
	-- Group Frames reads -- one look C12)
	local gm = m
	if r.owner and not MelloUI:IsModuleEnabled(m.name) then
		gm = r.owner
	end
	local driven = Driven(gm)
	-- 2: UI Modifications (its switch is the Look page's header's)
	if driven and not r.free and not MelloUI:IsModuleEnabled("UIModifications") then
		return false, TEXT.uim, SwitchLine(TEXT.uim, PageTitle("Look")), "!page:Look"
	end
	-- 3: the module's own switch (a feature with one)
	local own = not driven and b.kind ~= "module" and not r.always and gm or nil
	if own and not MelloUI:IsModuleEnabled(own.name) then
		local sw = Lay.Get().switchOf[own.name]
		if sw and sw.id then
			return Off(page, r, sw.id, own.title)
		end
		local at = sw and sw.header
		return false, own.title, SwitchLine(own.title, at and at ~= page.name and PageTitle(at) or nil), at and ("!page:" .. at)
	end
	-- 4: its area: a kit panel's Painted Skin (the Windows page: the pick's)
	-- and the reskin; a folded feature's switch
	local w, tweak = gm.window, gm.tweak
	if type(w) == "table" then
		local um = MelloUI.modules.UIModifications
		local panel = page.fromWindows and page.pick or gm.name
		if um and Setting(um, "reskin") == false then
			return Off(page, r, "UIModifications.reskin", "Painted Kit Reskin")
		elseif um and Setting(um, panel) == false then
			return Off(page, r, "UIModifications." .. panel, panel)
		end
	elseif type(tweak) == "table" and not tweak.always then
		local um = MelloUI.modules.UIModifications
		local v = um and Setting(um, "qol_" .. gm.name)
		if (tweak.off and v ~= true) or (not tweak.off and v == false) then
			return Off(page, r, "UIModifications.qol_" .. gm.name, tweak.label or gm.title)
		end
	end
	-- 5: the schema's own parent / requires (the same module's switches)
	local opt = b.opt
	if opt then
		local key = opt.parent
		for i = 1, 2 do
			if key and not Setting(m, key) then
				local o = OptionOf(m, key)
				return Off(page, r, m.name .. "." .. key, o and o.name or key)
			end
			key = i == 1 and opt.requires or nil
		end
	end
	-- 6: the layout's own: a switch elsewhere, another setting's value
	if r.gate and not ValueOf(r.gate) then
		return Off(page, r, r.gate.id, r.gate.opt and r.gate.opt.name or r.gate.id)
	end
	local when = (r.whenFor and r.whenFor[b.id]) or r.when
	if when and not WhenHolds(when) then
		-- (0.19.4) a compound one's cover jumps to a switch that wakes it
		local id = (when.any or when.all) and WakingSwitch(when) or nil
		local place = id and Lay.Get().place[id]
		if place then
			local _, pick = WhereOf(page, place, r)
			return false, nil, when.line, id, pick
		end
		return false, nil, when.line
	end
	-- 7: (0.17.0) a setting this client may lack (Combat Text's over-enemy
	-- switches, the engine's own CVars): its schema's `missing` says why
	if opt and type(opt.missing) == "function" then
		local ok, line = pcall(opt.missing)
		if ok and type(line) == "string" then
			return false, nil, line
		end
	end
	return true
end

-- a click on a sleeping row: to the switch that wakes it (W.Gate's onCover)
local function CoverJump(row)
	local e = row.melloEntry
	if not e then
		return
	end
	local _, _, _, id, pick = Gate(e.page, e.r)
	if id then
		MelloUI:PlayUISound("page")
		JumpTo(id, pick)
	end
end

--------------------------------------------------------------------------------
-- A row's hint and tooltip for its pick
--------------------------------------------------------------------------------

-- the hint: a row one key for every pick its `wide` text, a row one key serves
-- on several picks "shared", else the schema's (the important switch's
-- IMPORTANT)
local function Hint(page, r, b)
	if r.wide then
		return r.wide
	end
	local picks = r.keys and b and r.picksOf[b]
	if picks and #picks >= 2 then
		return TEXT.shared
	end
	local opt = (b or Shape(page, r)).opt
	if opt then
		return opt.important and MelloUI.Lang.T("IMPORTANT") or opt.hint
	end
	return nil
end

-- the tooltip's body: the setting's description, and for a shared one the
-- picks it is one setting for (made once per row and setting)
local function Tip(page, r, b)
	local tips = r.tips
	if not tips then
		tips = {}
		r.tips = tips
	end
	local tip = tips[b]
	if tip then
		return tip
	end
	tip = MelloUI.Lang.T((b.kind == "module" and b.mod.desc) or (b.opt and b.opt.desc) or "")
	local picks = r.keys and r.picksOf[b]
	if picks and #picks >= 2 then
		local also = r.also and r.also[b.id]
		local line = MelloUI.Lang.F(TEXT.sharedTip, Join(LabelsOf(page.lay, picks)), also and MelloUI.Lang.F(TEXT.also, also) or "")
		tip = tip ~= "" and (tip .. "\n\n" .. line) or line
	end
	tips[b] = tip
	return tip
end

-- a sub-option's depth under its parents (the schema's `parent`, a switch of
-- the same module): one indent per level
local function Depth(m, opt)
	local depth, seen = 0, {}
	local p = opt and opt.parent and OptionOf(m, opt.parent)
	while p and not seen[p] and depth < 4 do
		seen[p] = true
		depth = depth + 1
		p = p.parent and OptionOf(m, p.parent)
	end
	return depth
end

-- (2.1.52; the configurator pass in the test VM, 2026-11-14 -- the user: "Texts cut short though there is room":
-- "Never Throw Away Items Worth", "Bar Distance From The Minimap", Font Style's "preset: changes every font at once",
-- "Yours And Your Group's" in its box) a row is a half row only while a half row shows it whole: its label with its
-- New tag, its second line (its Shared / "also ..." mark and its hint) and, a list's, the longest of its choices in a
-- half row's box. One that would be cut stands across the whole width instead, as a module's own switch does.
-- Measured once as the page is laid (Queue), in the fonts and the language of then
function CONFIG.HalfFits(job, sec, b)
	local colW = CONFIG.ColW(sec)
	if not (colW and colW > 0) then
		return true
	end
	local t, opt = job.type, b.opt
	if t == "dropdown" and opt and (CONFIG.ListNeeds(opt.values) or 0) > CONFIG.HALF_DROPDOWN then
		return false
	end
	local span = CONFIG.HALF_SPAN[t] or SPAN[t] or 0
	if job.cogRows and t == "toggle" then
		span = span + CONFIG.COG.SIZE + CONFIG.COG.GAP
	end
	if job.keys and job.distinct and #job.distinct >= 2 then
		span = span + ALL_W + ALL_GAP
	end
	if job.swatch == "palette" then
		span = span + SWATCH_SPEC.width + SWATCH_GAP
	end
	local room = colW - 14 - Depth(b.mod, opt) * INDENT - span - 10
	local tagSides = 2 * W.TAG_PAD + 6   -- (a tag's plate round its word, and the gap before it: W.Tag)
	local label = W.Measure(W.Tr(job.name))
	if job.new and MelloUI:IsNew(job.new) then
		label = label + W.Measure(W.Tr(W.NEW), "GameFontHighlightSmall") + tagSides
	end
	if label > room then
		return false
	end
	local second = 0
	local hint = opt and not opt.important and opt.hint
	if type(hint) == "string" and hint ~= "" then
		second = W.Measure(W.Tr(hint))
	end
	local mark = CONFIG.MarkWidth(job)
	if mark > 0 then
		second = second + mark + (second > 0 and 10 or 0)
	end
	return second <= room
end

-- (2.1.52) the lists on rows across their section: their boxes as wide as the longest of their choices needs -- from
-- the 200 they always had up to CONFIG.LIST_MOST -- and ONE width for a tab's (their left edges in line; a box a list
-- wide would stand out among its neighbours). Never into a row's label or its Shared / "also ..." mark: the row with
-- the least room sets the most (the column beside a preview is narrow: its lists keep their 200). Found once a tab,
-- at its first list's row (sec.listW; false: the 200)
-- (a list of a few fixed choices only -- CONFIG.LIST_FIT: one of many, the faces, the sounds, the voices, keeps its
-- box, a long name among them cut as before; a whole tab of them would move for one rare name)
CONFIG.LIST_MOST, CONFIG.LIST_FIT = 320, 12
function CONFIG.ListNeeds(values)
	if type(values) ~= "table" or #values > CONFIG.LIST_FIT then
		return nil
	end
	return W.DropdownNeeds(values)
end
-- a row's Shared / "also ..." mark as wide as it stands: its word, its plate's sides and the gap before it; 0: none
function CONFIG.MarkWidth(job)
	local mark = job.shared
	if job.sharedWith then
		local names = {}
		for k, name in ipairs(job.sharedWith) do
			names[k] = MelloUI.Lang.T(name)
		end
		mark = MelloUI.Lang.F("also %s", table.concat(names, ", "))
	end
	if not mark then
		return 0
	end
	return W.Measure(type(mark) == "string" and W.Tr(mark) or W.Tr(W.SHARED), "GameFontHighlightSmall") + 2 * W.TAG_PAD + 6
end
function CONFIG.ListWidth(sec, opt)
	local width = sec.listW
	if width == nil then
		width = false
		local rowW = Num(sec:GetWidth())
		local needs, most = 0, CONFIG.LIST_MOST
		for _, job in ipairs(sec.allJobs or sec.jobs or EMPTY) do
			local b = job.type == "dropdown" and (job.b or (job.distinct and job.distinct[1])) or nil
			local jo = b and b.opt
			local n = jo and not jo.width and CONFIG.ListNeeds(jo.values)
			if n and not (sec.columns and CONFIG.Half(job, sec)) then
				needs = math.max(needs, n)
				if rowW and rowW > 0 then
					most = math.min(most, rowW - 2 * SEC_INSET - 14 - Depth(b.mod, jo) * INDENT - W.Measure(W.Tr(job.name))
						- CONFIG.MarkWidth(job) - 10 - 14)
				end
			end
		end
		if needs > 200 and most > 200 then
			width = math.floor(math.min(needs, most))
		end
		sec.listW = width
	end
	-- (a schema's own width is its least: Health Bar Colour's 240 for "Class (players) / reaction (NPCs)")
	local own = opt and opt.width
	if own then
		return math.max(own, math.min(CONFIG.ListNeeds(opt.values) or 0, CONFIG.LIST_MOST))
	end
	return width or nil
end

-- the gate's cover of a row (W.Gate's, found once: its hint follows the pick)
local function CoverAmong(row, ...)
	for i = 1, select("#", ...) do
		local kid = select(i, ...)
		if kid.gateRow == row then
			return kid
		end
	end
	return nil
end
local function CoverOf(row)
	return CoverAmong(row, row:GetChildren())
end

-- the keys of a row per pick hold different values (Apply to all is offered)
local function Differ(r)
	local d = r.distinct
	local first = ValueOf(d[1])
	for i = 2, #d do
		if ValueOf(d[i]) ~= first then
			return true
		end
	end
	return false
end

local function RefreshEntry(e)
	e.row:Refresh()
	local all = e.all
	if all then
		-- (none on a pick with no setting: the row sleeps "Not for <pick>";
		-- its room is kept all the same)
		all:SetShown(Current(e.page, e.r) ~= nil and Differ(e.r))
	end
end

-- A row per pick takes the pick's setting: its range, values or pictures,
-- its tooltip and hint (nothing made again)
local function Rebind(e)
	local page, r = e.page, e.r
	if e.link then
		return   -- (point 5: a link's chip follows the pick at its line's refresh, CONFIG.LinksRefresh)
	end
	if not r.keys then
		return
	end
	local b = Current(page, r)
	local shape = b or r.distinct[1]
	local control = e.control
	if shape ~= e.shape then
		e.shape = shape
		local opt = shape.opt
		if r.type == "slider" and opt then
			control:SetRange(opt.min, opt.max, opt.step, opt.percent and true or false, opt.format or false)
		elseif r.type == "dropdown" and opt then
			control:SetValues(opt.values)
		elseif r.type == "picture" then
			control:SetChoices(Choices(shape))
		end
		local tip = Tip(page, r, shape)
		e.row.tipBody, control.tipBody = tip, tip
	end
	if e.cover then
		e.cover.hintText = Hint(page, r, b)
	end
end

--------------------------------------------------------------------------------
-- The bulk writes (5.2): ONE MelloUI:Batch (the bus's 'setting' held to its
-- end, one backup); the painted skins' and features' switches of UI
-- Modifications through its SetAreas (a few a frame; refused in combat when a
-- painted skin would switch: then nothing at all is written and one line
-- says why). `writes`: a list of { binding, value }, in order.
--------------------------------------------------------------------------------

-- [UI Modifications key] = "skin" (a painted skin's switch: a panel's) or
-- "feature" (a folded feature's qol_ switch); IsArea(key) -> that, or nil
local areaKeys = nil
local function IsArea(key)
	if not areaKeys then
		areaKeys = {}
		for _, m in ipairs(MelloUI:ModulesInOrder()) do
			local w, t = m.window, m.tweak
			if type(w) == "table" and w.label then
				areaKeys[m.name] = "skin"
			end
			if type(t) == "table" and not t.always then
				areaKeys["qol_" .. m.name] = "feature"
			end
		end
	end
	return areaKeys[key]
end

-- the one line a refused bulk write prints (UI Modifications' own)
local function SayRefused()
	local um = MelloUI.modules.UIModifications
	MelloUI:Print((um and um.areasRefused) or AREAS_REFUSED)
end

local writeList, areaValues = {}, {}
local function WriteAll()
	for i = 1, #writeList, 2 do
		local b = writeList[i]
		if not (b.mod.name == "UIModifications" and IsArea(b.key)) then
			Write(b, writeList[i + 1])
		end
	end
end
local function Bulk()
	for k in pairs(areaValues) do
		areaValues[k] = nil
	end
	local areas, reskin = false, false
	for i = 1, #writeList, 2 do
		local b = writeList[i]
		if b.mod.name == "UIModifications" and IsArea(b.key) then
			areaValues[b.key] = writeList[i + 1] and true or false
			areas = true
		elseif b.mod.name == "UIModifications" and b.key == "reskin" then
			reskin = (Setting(b.mod, "reskin") ~= false) ~= (writeList[i + 1] and true or false)
		end
	end
	local um = MelloUI.modules.UIModifications
	-- (the painted reskin itself switched: every painted skin at once, in
	-- one frame -- refused in combat as SetAreas refuses one skin: D16)
	if reskin and InCombatLockdown() then
		SayRefused()
		return false
	end
	local refused = false
	MelloUI:Batch(function()
		if areas and um and um.SetAreas then
			if not um:SetAreas(areaValues) then
				refused = true
				return
			end
		end
		WriteAll()
	end)
	if refused then
		SayRefused()
		return false
	end
	return true
end
-- Bulk's refusal known before a question is asked: in a fight, a painted
-- skin's switch or the painted reskin itself among the writes (the pending
-- writes change each, so SetAreas would refuse them): the line at once, and
-- no question the answer could only refuse. The answer still goes through
-- Bulk (a fight that starts while it asks)
local function FightRefuses()
	if not InCombatLockdown() then
		return false
	end
	for i = 1, #writeList, 2 do
		local b = writeList[i]
		if b.mod.name == "UIModifications" and (IsArea(b.key) == "skin" or b.key == "reskin") then
			SayRefused()
			return true
		end
	end
	return false
end
-- a write wanted, once a binding (a row on several tabs -- a designer's
-- element rows on its parts' tabs, its Shared rows -- is one setting): true
-- when it was added
local function Want(b, v)
	if writeList[b] then
		return false
	end
	writeList[b] = true
	writeList[#writeList + 1] = b
	writeList[#writeList + 1] = v
	return true
end
local function Clear()
	for k in pairs(writeList) do
		writeList[k] = nil
	end
end

-- every row of a page (every tab), with the setting it reaches on the pick
local function EachRow(page, fn, arg)
	for _, t in ipairs(page.lay.tabs) do
		for _, s in ipairs(t.sections) do
			for _, r in ipairs(s.rows) do
				if not r.note then
					fn(page, r, arg)
				end
			end
		end
	end
end

local function DefaultOf(b)
	local v = b.mod.defaults[b.key]
	if type(v) == "table" then
		-- a copy: the live table must not BE the defaults table
		local copy = {}
		for k, x in pairs(v) do
			copy[k] = x
		end
		v = copy
	end
	return v
end

-- Reset this page: every setting of the page's rows on the pick (a row one
-- key for every pick too) back to its default. Left alone: a module's own
-- switch (its `!enabled` row, and a folded feature's `qol_` switch, which
-- is that feature's module switch: D7), and what belongs to the player
-- (MelloUI:IsPersonalKey), Dark Mode's settings too on every page its rows
-- sit on (the player's own preference: no profile carries them either).
-- `pick`: the pick the question named (nil: the page's own)
local resetShared = 0   -- of a reset's writes, the ones other picks share (ResetWants)
local function ResetRow(page, r, pick)
	local b = Current(page, r, pick)
	if b and b.scaleKey then
		-- (a Scale row: back to 100 %)
		if math.abs(MelloUI:EntryFraction(b.scaleKey) - 1) > 0.001 then
			Want(b, 1)
		end
		return
	end
	if not (b and b.kind == "option" and b.opt.type ~= "button" and b.mod.defaults[b.key] ~= nil) then
		return
	end
	if MelloUI:IsPersonalKey(b.mod.name, b.key) or (b.mod.name == "UIModifications" and IsArea(b.key) == "feature") then
		return
	end
	local v = DefaultOf(b)
	if (type(v) == "table" or Setting(b.mod, b.key) ~= v) and Want(b, v) then
		-- (one setting for other picks too, as the row's "shared" hint says,
		-- or for the whole page: the question counts it)
		local picks = r.keys and r.picksOf[b]
		if pick and not (picks and #picks < 2) then
			resetShared = resetShared + 1
		end
	end
end
-- the writes a reset of the page on `pick` would make (writeList), counted;
-- and how many of them other picks share
local function ResetWants(page, pick)
	Clear()
	resetShared = 0
	EachRow(page, ResetRow, pick)
	return #writeList / 2, resetShared
end
local function ResetPage(page, pick)
	local n = ResetWants(page, pick)
	local title = page.lay.def.title
	if n == 0 then
		MelloUI:Print(TEXT.resetNone, title)
	elseif Bulk() then
		MelloUI:Print(TEXT.resetDone, title, Settings(n))
	end
	Clear()
	MelloUI:RefreshConfig()
end
-- Reset this page asks first (MelloUI's one dialog), naming the page (the
-- dialog stays while the side list moves on) and on a picker page the pick
-- shown now, reset on the answer, and how many of the writes other picks
-- share; nothing to reset, or a fight that would refuse it: the line at
-- once, no question
local function AskResetPage(page)
	local pick = page.pick
	local n, shared = ResetWants(page, pick)
	local refused = n > 0 and FightRefuses()
	Clear()
	local lay = page.lay
	if n == 0 then
		MelloUI:Print(TEXT.resetNone, lay.def.title)
		return
	elseif refused then
		return
	end
	local label = pick and lay.pickLabel and lay.pickLabel[pick]
	local count = Settings(n)
	if label and shared > 0 then
		count = MelloUI.Lang.F(TEXT.resetShared, count, shared, lay.def.picker.noun or "pick")
	end
	local text = label and MelloUI.Lang.F(TEXT.resetAskPick, lay.def.title, label, count)
		or MelloUI.Lang.F(TEXT.resetAsk, lay.def.title, count)
	MelloUI:Confirm({
		text = text,
		accept = TEXT.resetAccept,
		cancel = TEXT.cancel,
		onAccept = function()
			ResetPage(page, pick)
		end,
	})
end

-- Copy from: every row per pick whose keys differ between the two picks
-- takes the source pick's value (fitted to the key); shared and page-wide
-- rows are one setting already. `pair`: { source, target }
local function CopyRow(_, r, pair)
	local keys = r.keys
	local from, to = keys and keys[pair[1]], keys and keys[pair[2]]
	if from and to and from ~= to then
		local v = Fit(to, ValueOf(from))
		if v ~= nil and v ~= ValueOf(to) then
			Want(to, v)
		end
	end
end
-- the writes a copy from `source` to `target` would make (writeList),
-- counted; nil when the two are not two picks of the page
local function CopyWants(page, source, target)
	local lay = page.lay
	if not (lay.pickLabel[source] and lay.pickLabel[target] and source ~= target) then
		return nil
	end
	Clear()
	EachRow(page, CopyRow, { source, target })
	return #writeList / 2
end
local function CopyFrom(page, source, target)
	local n = CopyWants(page, source, target)
	if not n then
		return
	end
	local lay = page.lay
	local title, from, to = lay.def.title, lay.pickLabel[source], lay.pickLabel[target]
	if n == 0 then
		MelloUI:Print(TEXT.copiedNone, title, to, from)
	elseif Bulk() then
		MelloUI:Print(TEXT.copied, title, Settings(n), from, to)
	end
	Clear()
	MelloUI:RefreshConfig()
end
-- a pick as the owner of the settings in Copy from's question: the
-- picker's noun after its name unless the name ends in a picker's noun
-- already ("the Target frame's", "the Social window's", "the Bag Bar's"),
-- and a plural's possessive "'" ("the Raid Frames'", "the Loot windows'")
local nouns = nil   -- [noun] = true: every picker's (made at the first question)
local function Owner(label, noun)
	if not nouns then
		nouns = {}
		local L = MelloUI.ConfigLayout
		for _, def in pairs(type(L) == "table" and L.pages or EMPTY) do
			if type(def.picker) == "table" and def.picker.noun then
				nouns[def.picker.noun] = true
			end
		end
	end
	local last = (label:match("(%a+)$") or ""):lower()
	if noun and not (nouns[last] or nouns[last:match("^(.-)s$") or ""]) then
		label = label .. " " .. noun
	end
	return label:find("s$") and (label .. "'") or (label .. "'s")
end

-- Copy from asks first (MelloUI's one dialog), naming both picks: the pick
-- shown now takes the source's settings on the answer, even if another is
-- picked by then; nothing to copy, or a fight that would refuse it: the
-- line at once, no question
local function AskCopyFrom(page, source)
	local target = page.pick
	local n = CopyWants(page, source, target)
	local refused = n and n > 0 and FightRefuses()
	Clear()
	if not n then
		return
	end
	local lay = page.lay
	local from, to = lay.pickLabel[source], lay.pickLabel[target]
	if n == 0 then
		MelloUI:Print(TEXT.copiedNone, lay.def.title, to, from)
		return
	elseif refused then
		return
	end
	MelloUI:Confirm({
		text = MelloUI.Lang.F(TEXT.copyAsk, Owner(from, lay.def.picker.noun), to, Settings(n)),
		accept = TEXT.copyAccept,
		cancel = TEXT.cancel,
		onAccept = function()
			CopyFrom(page, source, target)
		end,
	})
end

-- Apply to all: the pick's value into every other key of the row
local function ApplyToAll(page, r)
	local cur = Current(page, r)
	if not cur then
		return
	end
	local v = ValueOf(cur)
	Clear()
	for _, b in ipairs(r.distinct) do
		if b ~= cur then
			local fit = Fit(b, v)
			if fit ~= nil and fit ~= ValueOf(b) then
				Want(b, fit)
			end
		end
	end
	if #writeList > 0 and Bulk() then
		MelloUI:Print(TEXT.allDone, page.lay.def.title, r.name, page.lay.def.picker.noun or "one")
	end
	Clear()
	page:Refresh()
end

-- The shared handlers of the page's own controls (reading what they need
-- from the control they run on)
local ResetPageClick = Shared("OnClick on the configurator's Reset this page", function(self)
	MelloUI:PlayUISound("tab")
	AskResetPage(self.melloPage)
end, "script")
-- (1.2.4, the shell) the footer's one Reset this page, for the page on show (CONFIG.Build)
CONFIG.RESET = { click = ResetPageClick, text = TEXT.reset, tip = TEXT.resetTip, width = RESET_W }
local AllClick = Shared("OnClick on the configurator's Apply to all", function(self)
	local e = self.melloEntry
	MelloUI:PlayUISound("tab")
	ApplyToAll(e.page, e.r)
end, "script")
local TipEnter = Shared("OnEnter on the configurator's page controls", function(self)
	W.ShowTooltip(self, self.melloTipTitle or "", self.melloTipBody)
end, "script")
local function PageTip(control, title, body)
	control.melloTipTitle, control.melloTipBody = title, body
	Perf.HookScript(control, "OnEnter", TipEnter)
	Perf.HookScript(control, "OnLeave", W.TipLeave)
end
local function NoValue()
	return nil
end

--------------------------------------------------------------------------------
-- The rows (a job each)
--------------------------------------------------------------------------------

-- the picks a row per pick has a key for, in their order
local function PicksWithKeys(lay, r)
	local out = {}
	for _, pk in ipairs(lay.picks) do
		if r.keys[pk.key] then
			out[#out + 1] = pk.key
		end
	end
	return out
end

local SLIDER_KEYS = { "min", "max", "step", "percent", "format" }

-- (2.1.20, the Animations page; the user, 2026-11-08, the sketch's pick 3A: "press it to see the animation") a Play
-- beside a row whose option (or module, on its switch row) names one of its module's plays: the row's `play` word,
-- the module's `Plays[word]` (Core.lua's registry header), played by Preview:Once (Core/Preview.lua). Left of the
-- control, or of its cog; fields of CONFIG (Config.lua is near Lua's 200 locals)
CONFIG.PLAY = { SIZE = 22, GAP = 10, TIP = "Play", TIP_BODY = "Plays this animation once, so you can see it.",
	OFF = "%s is off: switch it on to see it.", SOUND_BODY = "Plays the sound you picked." }
-- (2.1.45, Custom Sounds' Your Sounds) an option with `sound`: its play is a sound, heard at once -- no aside of the
-- configurator, no click before it, not held back by Reduce Motion or combat (Preview:Once's are an animation's)
function CONFIG.PlayOf(shape)
	local mod = shape and shape.mod
	local word = mod and (shape.kind == "module" and mod.play or (shape.opt and shape.opt.play)) or nil
	local fn = type(word) == "string" and type(mod.Plays) == "table" and mod.Plays[word] or nil
	return type(fn) == "function" and fn or nil
end
CONFIG.PlayClick = Shared("OnClick on a row's Play", function(b)
	local e = b.melloEntry
	local now = e and (Current(e.page, e.r) or e.shape)
	local fn = now and CONFIG.PlayOf(now)
	if not fn then
		return
	end
	if now.opt and now.opt.sound then
		pcall(fn)
		return
	end
	MelloUI:PlayUISound("menu_button")
	-- (a switch that is off plays nothing of its own: it says so)
	if e.r.type == "toggle" and ValueOf(now) ~= true then
		MelloUI:Announce(MelloUI.Lang.F(CONFIG.PLAY.OFF, MelloUI.Lang.T(e.r.name or "")), "info")
		return
	end
	MelloUI.Preview:Once(fn)
end, "script")
function CONFIG.Play(e, control, span, t)
	if t == "button" or not CONFIG.PlayOf(e.shape) then
		return
	end
	local row, P = e.row, CONFIG.PLAY
	local b = W.GlyphButton(row, P.SIZE, "play")
	Perf.SetScript(b, "OnClick", CONFIG.PlayClick)
	b:SetPoint("RIGHT", e.cog or control, "LEFT", -P.GAP, 0)
	b.melloEntry = e
	PageTip(b, P.TIP, (e.shape.opt and e.shape.opt.sound) and P.SOUND_BODY or P.TIP_BODY)
	W.RowPlateChild(row, b)
	W.ClipRow(row, b, span + (e.cog and CONFIG.COG.SIZE + CONFIG.COG.GAP or 0) + P.SIZE + P.GAP)
	e.play = b
end

local function MakeRow(sec, r)
	local page = sec.page
	local b = Current(page, r)
	local shape = b or r.b or r.distinct[1]
	local opt = shape.opt
	local e = { page = page, r = r, shape = shape }
	local o = RowOpts(sec, r.new)
	o.shared = r.shared
	if r.sharedWith then
		-- (the languages: "also Player, Target" in the language in use, each frame's name too)
		local names = {}
		for i, name in ipairs(r.sharedWith) do
			names[i] = MelloUI.Lang.T(name)
		end
		o.shared = MelloUI.Lang.F("also %s", table.concat(names, ", "))
	end
	if opt and opt.important then
		o.labelKey, o.hintKey = C.accent, C.accent
	end
	o.indent = Depth(shape.mod, opt) * INDENT
	if sec.cogFor then
		-- (a cog's panel: its switch's sub-settings from its own edge, theirs one step in)
		o.indent = math.max(0, Depth(shape.mod, opt) - 1) * INDENT
	end
	o.gate = function()
		return Gate(page, r)
	end
	o.onCover = CoverJump
	local get = function()
		return ValueOf(Current(page, r))
	end
	local set = function(value)
		local now = Current(page, r)
		if now then
			Write(now, value)
		end
	end
	local hint, desc = Hint(page, r, b), Tip(page, r, shape)
	local t = r.type
	local row, control, listW
	if t == "toggle" then
		row, control = W.ToggleRow(sec, sec.y, r.name, hint, desc, get, set, o)
	elseif t == "slider" then
		for _, k in ipairs(SLIDER_KEYS) do
			o[k] = opt[k]
		end
		o.width = o.narrow and CONFIG.HALF_SLIDER or nil   -- (1.2.4: a half row's)
		row, control = W.SliderRow(sec, sec.y, r.name, hint, desc, get, set, o)
		o.width = nil
		for _, k in ipairs(SLIDER_KEYS) do
			o[k] = nil
		end
	elseif t == "dropdown" then
		-- (2026-10-20, the visual sweep: an option's `width` for a list whose choices are long -- Show Names As)
		-- (2.1.52: across the whole width, its box as wide as its longest choice needs -- CONFIG.ListWidth)
		o.width = (o.colW and not opt.width and CONFIG.HALF_DROPDOWN) or CONFIG.ListWidth(sec, opt)
		listW = not o.colW and o.width or nil
		row, control = W.DropdownRow(sec, sec.y, r.name, hint, desc, get, set, opt.values, o)
		o.width = nil
		if opt.relist then
			page.relist[#page.relist + 1] = control
		end
	elseif t == "picture" then
		local choices, kind = Choices(shape)
		o.host = window
		o.width = o.colW and CONFIG.HALF_DROPDOWN or nil
		row, control = W.PictureRow(sec, sec.y, r.name, hint, desc, get, set, choices, kind, o)
		o.host, o.width = nil, nil
	elseif t == "shape" then
		-- (0.19.9) a preview drawn from its `get` (a bar's shape): no value set
		row, control = W.ShapeRow(sec, sec.y, r.name, hint, desc, get, o)
	elseif t == "canvas" then
		-- (0.20.0) a frame the module builds (the Group Frames' Designer); (2.1.104) on the parchment, the rows it
		-- builds there in ink as this page's own (W.Row: CONFIG.Paper)
		o.paper = KIT and not sec.cogFor and CONFIG.Paper or nil
		row, control = W.CanvasRow(sec, sec.y, RowH(r, sec), opt.build, o)
		o.paper = nil
		row.melloSec, row.melloJob, row.melloOnHeight = sec, sec.curN, CONFIG.CanvasHeight
	elseif t == "colour" then
		-- (0.20.0) a colour of the player's: a swatch, the wheel in a flyout
		o.host, o.default = window, shape.mod and shape.mod.defaults and shape.mod.defaults[shape.key]
		row, control = W.ColourRow(sec, sec.y, r.name, hint, desc, get, set, o)
		o.host, o.default = nil, nil
	else
		o.width = opt.width
		row, control = W.ButtonRow(sec, sec.y, r.name, hint, desc, opt.text or "Run", RowButtonClick, o)
		o.width = nil
		control.melloOpt, control.melloModule = opt, shape.mod
	end
	o.gate, o.onCover, o.indent = nil, nil, 0
	e.row, e.control = row, control
	row.melloEntry = e
	local half = o.colW or (o.narrow and t == "slider")
	local span = (half and not (opt and opt.width) and CONFIG.HALF_SPAN[t]) or (listW and 14 + listW) or SPAN[t]
		or (12 + (opt and opt.width or 70))
	if r.keys then
		e.cover = CoverOf(row)
		-- Apply to all (a row with several keys): its room always kept, so the
		-- label never moves when it shows
		if #r.distinct >= 2 then
			local all = W.Button(row, TEXT.all, ALL_W, SKIN, { onClick = AllClick })
			all:SetPoint("RIGHT", control, "LEFT", -ALL_GAP, 0)
			all.melloEntry = e
			if not r.allTip then
				local noun = page.lay.def.picker.noun or "one"
				r.allTip = MelloUI.Lang.F(TEXT.allTip, noun, Join(LabelsOf(page.lay, PicksWithKeys(page.lay, r))))
			end
			PageTip(all, TEXT.all, r.allTip)
			W.RowPlateChild(row, all)
			W.ClipRow(row, all, span + ALL_W + ALL_GAP)
			all:Hide()
			e.all = all
		end
	end
	if r.cogRows and t == "toggle" then
		CONFIG.Cog(e, sec, control, span)
	end
	if r.swatch == "palette" then
		local swatch = W.PaletteSwatch(row, SWATCH_SPEC)
		swatch:SetPoint("RIGHT", control, "LEFT", -SWATCH_GAP, 0)
		W.ClipRow(row, swatch, span + SWATCH_SPEC.width + SWATCH_GAP)
	end
	CONFIG.Play(e, control, span, t)
	sec.refreshers[#sec.refreshers + 1] = function()
		RefreshEntry(e)
	end
	page.entries[#page.entries + 1] = e
	-- (by section: a designer's element row stands on every tab of its element, one copy each)
	sec.built = sec.built or {}
	sec.built[r] = e
	Placed(sec, row, RowH(r, sec))
end

-- a link's value as text: a switch's true / false (CONFIG.LinkText: On / Off), a choice by its
-- label, a slider's number as its box shows it
local function Shown(b, v)
	local opt = b.opt
	if not opt or v == nil or type(v) == "boolean" then
		return v
	end
	-- (2.1.42: a colour shown as a chip of it, not its raw "#rrggbb" or "palette:key" -- a link to Swing Ring Colour)
	if opt.type == "colour" then
		local r, g, bl = W.ColourValue(v)
		return string.format("|TInterface\\Buttons\\WHITE8X8:12:24:0:0:8:8:0:8:0:8:%d:%d:%d|t",
			math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(bl * 255 + 0.5))
	end
	if opt.type == "slider" then
		if opt.format then
			local ok, text = pcall(opt.format, v)
			return ok and text or v
		elseif opt.percent then
			return string.format("%d%%", math.floor(v * 100 + 0.5))
		end
		return v
	end
	local values = opt.type == "dropdown" and opt.values or (Choices(b))
	for _, entry in ipairs(type(values) == "table" and values or EMPTY) do
		if entry.value == v then
			return entry.label or tostring(v)
		end
	end
	return v
end
local function LinkTarget(page, lk)
	if lk.targets then
		return lk.targets[page.pick]
	end
	return lk.target
end
local function LinkValue(e)
	local b = LinkTarget(e.page, e.link)
	if not b then
		return ""
	end
	local v = ValueOf(b)
	if v ~= e.lastValue or b ~= e.lastTarget then
		e.lastValue, e.lastTarget, e.lastText = v, b, Shown(b, v)
	end
	return e.lastText
end
-- (Suggestion 1, point 8, 2026-11-04) a link to a row that sleeps sleeps with it: the row's own gates, asked as on its
-- page -- the other skin's rows (Windows' Window Border and Title while the skin is not Oldschool, Chat's parchment
-- size while the parchment is off) no longer shown as if they applied. A stand-in page per page name (what Gate reads
-- of a page: its name, layout, pick, picker), its pick the target's (fields of CONFIG: Config.lua is near Lua's 200)
CONFIG.standIn = {}
function CONFIG.TargetGate(b)
	local place = b and Lay.Get().place[b.id]
	local r = place and place.r
	local pl = r and Lay.Get().pages[r.page]
	if not pl then
		return true
	end
	local sp = CONFIG.standIn[r.page]
	if not sp then
		local picker = pl.def and pl.def.picker
		sp = { name = r.page, lay = pl, fromWindows = picker and picker.from == "windows" or nil }
		CONFIG.standIn[r.page] = sp
	end
	sp.pick = nil
	for k, kb in pairs(r.keys or EMPTY) do
		if kb == b then
			sp.pick = k
		end
	end
	return Gate(sp, r)
end
-- a link that can sleep at all (a row cover is made only for those): one per pick, one with a `when`, one to a row
-- that is not Look's `free` kind or has a gate of its own (Text Shade's links: never)
function CONFIG.LinkMaySleep(page, lk)
	if lk.targets or lk.when then
		return true
	end
	local b = LinkTarget(page, lk)
	local place = b and Lay.Get().place[b.id]
	local r = place and place.r
	return r ~= nil and (not r.free or r.gate ~= nil or r.when ~= nil or r.whenFor ~= nil)
end

local function LinkGate(page, lk)
	if lk.targets and not lk.targets[page.pick] then
		return false, nil, NotFor(page.lay.pickLabel[page.pick] or tostring(page.pick))
	end
	if lk.when and not WhenHolds(lk.when) then
		return false, nil, lk.when.line
	end
	return CONFIG.TargetGate(LinkTarget(page, lk))
end
-- (Suggestion 1, point 5 -- the user's pick B of Workspace/BuildData/output/config_links_bar_sketch, 2026-11-04: "B and
-- C") a section's links no longer a row each, looking like its own settings: ONE line at the section's end holds them
-- as chips (W.Chips, the designers' quiet chips), led by the page they live on -- "On Look  [Border Opacity: 100%]
-- [Background: Dark]" -- a line of its own for each page when they live on more than one. A chip is the link: its click
-- jumps to the setting (its row ringed) and that page shows the way back (CONFIG.JumpFrom). A link that sleeps
-- (LinkGate: the other skin's, a switch off) has no chip; a line with none is hidden (CONFIG.JobLive). The line is one
-- row tall (ROW_HEIGHT, as planned) while its chips fit; wrapping, its job grows and the rows under it move (Reflow)
CONFIG.LINKS = { CHIP = "%s: %s", GAP = 12, MIN_W = 60, CHIP_H = 22 }
CONFIG.linkGroupOf = {}   -- (a refresh's scratch: its lines by the page they lead with)
CONFIG.linkSeen = {}      -- (the same refresh's: the settings that have their chip on the line)
-- a link's value as a chip says it: a switch On / Off, a choice or a number as its row shows it
function CONFIG.LinkText(v)
	if v == true then
		return W.Tr("On")
	elseif v == false then
		return W.Tr("Off")
	elseif v == nil then
		return ""
	end
	return type(v) == "string" and W.Tr(v) or tostring(v)
end
-- a link shown: its target there for the pick, awake (a link that cannot sleep always)
function CONFIG.LinkLive(page, lk)
	if not LinkTarget(page, lk) then
		return false
	end
	return not CONFIG.LinkMaySleep(page, lk) or (LinkGate(page, lk)) and true or false
end
function CONFIG.LinksLive(page, job)
	for _, lk in ipairs(job.links) do
		if CONFIG.LinkLive(page, lk) then
			return true
		end
	end
	return false
end
CONFIG.LinkChipPick = function(chips, _, item)
	local line, b = chips.melloLine, item and item.b
	if b and line then
		CONFIG.JumpFrom(line.page, b.id)
	end
end
-- one page's line of the links (its lead, its chips): made at its first need, kept
function CONFIG.LinkGroup(line, i)
	local g = line.groups[i]
	if g then
		return g
	end
	local sec = line.sec
	local paper = KIT and not sec.cogFor
	local o = RowOpts(sec)
	o.colW, o.colX, o.colH, o.gate = nil, nil, nil, nil   -- (across the whole width, never asleep itself)
	g = W.Row(line, 0, ROW_HEIGHT, "", nil, nil, o)
	g.label:ClearAllPoints()
	if paper then
		CONFIG.InkOn(g.label, "title")
	end
	-- (2.1.116: on parchment a link, ink words over a gilt rule -- W.Chips' ink "link"; a boxed chip before)
	g.chips = W.Chips(g, { select = false, height = CONFIG.LINKS.CHIP_H, onPick = CONFIG.LinkChipPick,
		ink = paper and "link" or nil })
	g.chips.melloLine = line
	g.items = {}
	line.groups[i] = g
	return g
end
-- the line read again (every refresh of its tab): its live links' chips with their values, grouped by the page they
-- live on, laid down the line; its job's height kept for Reflow
-- (the in-game test, 2026-11-04: "Chat: Tabs Only On Mouseover: Off" under "On Chat") a link's name less its page's
-- name where the line's lead says it already: "<page>: <name>" or "<name>: <page>" ("Parchment: Quest Tracker" under
-- "On Quest Tracker" is "Parchment")
function CONFIG.LinkName(name, title)
	local n, t = #name, #title
	if t > 0 and n > t + 2 then
		if name:sub(1, t + 2) == title .. ": " then
			return name:sub(t + 3)
		elseif name:sub(n - t - 1) == ": " .. title then
			return name:sub(1, n - t - 2)
		end
	end
	return name
end

function CONFIG.LinksRefresh(line)
	local page, sec = line.page, line.sec
	local groupOf, n = CONFIG.linkGroupOf, 0
	wipe(groupOf)
	-- (2.1.52; the configurator pass in the test VM, 2026-11-14: "UI Shade: On" twice on Quest Tracker > Look -- the
	-- Quest Tracker's link and the Objective Tracker's, to the one setting, on one line) a setting has one chip a line:
	-- a second link to it is not laid
	local seen = CONFIG.linkSeen
	wipe(seen)
	for _, e in ipairs(line.entries) do
		local lk = e.link
		e.chip = nil
		local b = CONFIG.LinkLive(page, lk) and LinkTarget(page, lk)
		if b and not seen[b] then
			seen[b] = true
			local title = PageTitle(Lay.Get().place[b.id].r.page)
			local g = groupOf[title]
			if not g then
				n = n + 1
				g = CONFIG.LinkGroup(line, n)
				g.count = 0
				g.label:SetText(MelloUI.Lang.F(TEXT.linksLead, title))
				groupOf[title] = g
			end
			g.count = g.count + 1
			local item = e.item
			item.label = string.format(CONFIG.LINKS.CHIP, CONFIG.LinkName(W.Tr(lk.name), title),
				CONFIG.LinkText(LinkValue(e)))
			item.tip, item.b = (b.opt and b.opt.desc) or b.mod.desc, b
			g.items[g.count] = item
		end
	end
	local L = CONFIG.LINKS
	local width = Num(sec:GetWidth()) or 0
	local y = 0
	for i, g in ipairs(line.groups) do
		if i <= n then
			for k = #g.items, g.count + 1, -1 do
				g.items[k] = nil
			end
			local lead = g.labelX + math.ceil(Num(g.label:GetStringWidth()) or 0) + L.GAP
			g.chips.spec.width = math.max(L.MIN_W, width - SEC_INSET * 2 - lead - SEC_INSET)
			g.chips:SetItems(g.items)
			-- (each link's chip kept with its entry: page.entries, the tests' and the tour's reading)
			for k = 1, g.count do
				g.items[k].entry.chip = g.chips.buttons[k]
			end
			local ch = g.chips:Height()
			local h = math.max(ROW_HEIGHT, ch + (ROW_HEIGHT - L.CHIP_H))
			local top = math.floor((ROW_HEIGHT - L.CHIP_H) / 2)
			g:ClearAllPoints()
			g:SetPoint("TOPLEFT", line, "TOPLEFT", SEC_INSET, -y)
			g:SetPoint("RIGHT", line, "RIGHT", -SEC_INSET, 0)
			g:SetHeight(h)
			g.label:SetPoint("LEFT", g, "TOPLEFT", g.labelX, -(top + L.CHIP_H / 2))
			g.chips:ClearAllPoints()
			g.chips:SetPoint("TOPLEFT", g, "TOPLEFT", lead, -top)
			g:Show()
			y = y + h
		else
			g:Hide()
		end
	end
	line:SetHeight(math.max(y, 1))
	-- (wrapped to more lines, or back to fewer: the job's height, so the rows under it move -- CONFIG.Reflow)
	local job = line.n
	if n > 0 and job and sec.jobH0 and sec.jobH0[job] and sec.jobH0[job] ~= y then
		sec.jobH0[job] = y
		if sec.jobH and sec.jobH[job] then
			sec.jobH[job] = y
		end
	end
end
function CONFIG.MakeLinks(sec, job)
	local page = sec.page
	local line = CreateFrame("Frame", nil, sec)
	line:SetPoint("TOPLEFT", sec, "TOPLEFT", 0, -sec.y)
	line:SetPoint("RIGHT", sec, "RIGHT", 0, 0)
	line:SetHeight(ROW_HEIGHT)
	line.page, line.sec, line.n, line.groups, line.entries = page, sec, sec.curN, {}, {}
	for i, lk in ipairs(job.links) do
		local e = { page = page, link = lk, item = { key = i } }
		e.item.entry = e
		line.entries[i] = e
		page.entries[#page.entries + 1] = e
	end
	sec.refreshers[#sec.refreshers + 1] = function()
		CONFIG.LinksRefresh(line)
	end
	local made = page.linkLines or {}
	page.linkLines = made
	made[#made + 1] = line
	CONFIG.LinksRefresh(line)
	Placed(sec, line, ROW_HEIGHT)
end

-- (point 5) the way back from a jump -- a link's chip, an empty tab's Go to: the page, tab and scroll it was made from
-- and the page it went to, whose header shows "< Back to <page>" beside its tabs (CONFIG.LayTabs leaves it the room:
-- CONFIG.BackRoom) until another page is opened; a click goes back there. One button, the window's, made at the first
-- jump
CONFIG.back = nil
CONFIG.BACK_GAP = 10
function CONFIG.JumpFrom(page, id, pick)
	local from = CONFIG.Leaving(page)
	JumpTo(id, pick)
	CONFIG.Came(from)
end
-- where a jump leaves from (the page, its tab and scroll), and the way back once it has come somewhere else (a link's
-- chip, an empty tab's Go to, a search result: one way back for every jump)
function CONFIG.Leaving(page)
	return page and page.pager and { page = page.name, sec = page.current, y = page.pager:Offset() } or nil
end
function CONFIG.Came(from)
	local now = pages[currentPage]
	if not (from and window and now) or (currentPage == from.page and now.current == from.sec) then
		return   -- (no move: nothing to go back to)
	end
	from.to = currentPage
	CONFIG.back = from
	CONFIG.ShowBack()
end
CONFIG.BackClick = Shared("OnClick on the configurator's Back to", function()
	local b = CONFIG.back
	CONFIG.back = nil
	CONFIG.ShowBack()
	if not (b and window) then
		return
	end
	MelloUI:PlayUISound("page")
	local page = ShowPage(b.page)
	if page then
		if b.sec and page.current ~= b.sec then
			page:Select(b.sec, true)
		end
		page.pager:ScrollTo(b.y or 0, false)
	end
	NavFollow(true)
end, "script")
-- the button shown on the page the jump went to, its text that page's way back; the tabs laid again round it
function CONFIG.ShowBack()
	local b = CONFIG.back
	local button = window and window.backButton
	if b and window and not button then
		button = W.Button(window.head, TEXT.backTo, 100, SKIN, { onClick = CONFIG.BackClick })
		button:Hide()
		window.backButton = button
	end
	if not button then
		return
	end
	local on = b ~= nil and b.to == currentPage
	if on then
		-- (back to another tab of the same page: the tab's name)
		-- (a designer's tab is named by its key, "castbar:timer": its label, "Cast Bar > Timer", is the name shown)
		local p = pages[b.page]
		local tab = b.sec and p and p.lay and p.lay.tabOf and p.lay.tabOf[b.sec.name]
		local secName = b.sec and (tab and tab.label or b.sec.name)
		local name = (b.page == b.to and secName) and MelloUI.Lang.T(secName) or PageTitle(b.page)
		button:SetText("< " .. MelloUI.Lang.F(TEXT.backTo, name))
		W.FitButton(button)
	end
	if on ~= (button:IsShown() and true or false) or on then
		button:SetShown(on)
		local page = pages[currentPage]
		if page and page.tabs then
			CONFIG.LayTabs(page)
		end
	end
end
-- another page opened (SelectPage): the way back let go, unless that page is where the jump went
function CONFIG.BackFollow(name)
	local b = CONFIG.back
	if b and b.to ~= name then
		CONFIG.back = nil
		local was = pages[b.to]
		if was then
			was.tabsStale = true   -- (its tabs laid again at their full room when it shows next)
		end
		CONFIG.ShowBack()
	end
end
-- the room the button takes from the tabs on `page` (0 while it is not there), the button laid on the tabs' line
function CONFIG.BackRoom(page, up)
	local button = window and window.backButton
	if not (button and button:IsShown() and CONFIG.back and CONFIG.back.to == page.name) then
		return 0
	end
	button:ClearAllPoints()
	button:SetPoint("BOTTOMRIGHT", window.head, "BOTTOMRIGHT", -CONFIG.HEAD_RIGHT, up + 2)
	return (Num(button:GetWidth()) or 0) + CONFIG.BACK_GAP
end

-- a heading's height: a designer's section stands inside a frame's or a part's block (its head the strong line):
-- a quiet label; any other section is its tab's top level
function CONFIG.HeadingH(s)
	return s.headParts and W.QUIET_HEIGHT or W.HEADER_HEIGHT
end
CONFIG.QUIET = { inset = SEC_INSET, quiet = true }
CONFIG.LOUD = { inset = SEC_INSET }

-- a section's heading (8 px under the section before it)
-- (2.1.84, the look cleanup -- the user's pick A, 2026-11-24: "Your recomendation") a designer's section -- "<Part> ·
-- <Section>" in the layout (`headParts`) -- shows its own name alone, small and with no rule: the part's or the
-- frame's head over it says whose it is and carries the block's one rule (DUI.Head). Before: every section a gold
-- title with its own rule, the head over them a plain white line
local function MakeHeading(sec, s)
	local gap = s.gap
	-- (the languages: the section's word looked up in the language in use)
	local parts = s.headParts
	local T = MelloUI.Lang.T
	local h = W.Header(sec, sec.y + gap, parts and T(parts[2]) or s.heading or s.name, parts and CONFIG.QUIET or CONFIG.LOUD)
	Placed(sec, h, gap + CONFIG.HeadingH(s))
end

-- a job of a tab's section: a heading, a row or a link
-- (0.19.9) a feature of its own addon that is not loaded: one line where its
-- switch stands (Core.lua's MelloUI.Features), nothing to set
local function MakeNote(sec, r)
	local f = r.note
	local row = W.Row(sec, sec.y, W.ROW_HEIGHT, MelloUI.Lang.F(TEXT.notLoaded, f.title),
		MelloUI.Lang.F(TEXT.notLoadedHint, f.addon), nil, RowOpts(sec))
	Placed(sec, row, ROW_HEIGHT)
end

local function ElementJob(sec, job)
	if job.dhead then
		Lay.DesignerUI.Head(sec, job)
	elseif job.dspec then
		Lay.DesignerUI.Spec(sec, job)
	elseif job.isLinks then
		CONFIG.MakeLinks(sec, job)
	elseif job.rows then
		MakeHeading(sec, job)
	elseif job.note then
		MakeNote(sec, job)
	else
		MakeRow(sec, job)
	end
end

--------------------------------------------------------------------------------
-- No grey rows (1.2.4, the shell -- the user's pick B of 2026-10-27, docs/plans/configurator-shell.md): a row whose
-- switch is off (its module's, UI Modifications', a Painted Skin's, a choice it needs, a pick it is not for) is not
-- shown, and the rows under it close up; a heading with no row shown under it goes with them, and a tab with nothing
-- shown says what wakes it. A switch's own sub-settings -- the rows its schema's `parent` names, on its tab -- stand
-- behind a cog beside it, shown while it is on (CONFIG.Cog). Every part an element page's section makes records its
-- natural place (Placed); CONFIG.Reflow lays them again after each batch of rows and at each refresh: a part moved
-- only where its place changed, the rows still to make put at their new places too.
--------------------------------------------------------------------------------

-- why a row is not shown (its gate's answers: live, the switch's name, the line, the id that wakes it); the tour's
-- table hands it on (window.tour.why: the tutorial's and the tests' reading)
function CONFIG.Why(page, r)
	return Gate(page, r)
end

-- a job shown: a row's gate, a link's; a heading's from the rows under it (Reflow); the designers' own parts always
function CONFIG.JobLive(page, job)
	if job.isLinks then
		return CONFIG.LinksLive(page, job)
	elseif job.rows or job.dhead or job.dspec or job.note then
		return true
	end
	return (Gate(page, job)) and true or false
end

-- a part moved down (or up) by dy: its TOP points' offsets (a row's RIGHT point, on its section's edge, has none)
function CONFIG.MoveY(frame, dy)
	local pts = CONFIG.points or {}
	CONFIG.points = pts
	local n = frame:GetNumPoints()
	for i = 1, n do
		local p, rel, rp, x, y = frame:GetPoint(i)
		pts[i * 5 - 4], pts[i * 5 - 3], pts[i * 5 - 2], pts[i * 5 - 1], pts[i * 5] = p, rel, rp, x, y
	end
	frame:ClearAllPoints()
	for i = 1, n do
		local p, y = pts[i * 5 - 4], pts[i * 5]
		if type(p) == "string" and p:find("^TOP") then
			y = y - dy
		end
		frame:SetPoint(p, pts[i * 5 - 3], pts[i * 5 - 2], pts[i * 5 - 1], y)
	end
end

-- a tab with nothing shown: one line, what wakes it (the first hidden row's), and under it (Suggestion 1, point 8,
-- 2026-11-04: the gate lines were plain text) a button to the switch that wakes it -- JumpTo: its page, its row lit;
-- the button only where the gate names one. -> the height they take (0 hidden)
CONFIG.GO_W = 120
CONFIG.EmptyGoClick = Shared("OnClick on an empty tab's Go to", function(b)
	if b.melloId then
		MelloUI:PlayUISound("page")
		CONFIG.JumpFrom(b.melloSec and b.melloSec.page, b.melloId, b.melloPick)
	end
end, "script")
function CONFIG.EmptyLine(sec, show)
	local note, go = sec.emptyNote, sec.emptyGo
	if not show then
		if note then
			note:Hide()
		end
		if go then
			go:Hide()
		end
		return 0
	end
	local line, why, id, pick
	-- (2.1.84, the feature bar: the tab's feature off -- said once, with what off means and how to wake it)
	local jobs = sec.allJobs
	local off = CONFIG.BarOffText(sec.page, sec)
	if off then
		line, jobs = off, EMPTY
	end
	for _, job in ipairs(jobs) do
		if not (job.rows or job.dhead or job.dspec or job.note or job.isLinks) then
			local _, w, l, i, p = Gate(sec.page, job)
			if l then
				line, why, id, pick = l, w, i, p
				if not why then
					-- (a `when`'s line names no switch: the setting that wakes it, by its row's label)
					local b = Current(sec.page, job) or job.b
					local wh = (b and job.whenFor and job.whenFor[b.id]) or job.when
					id = id or (wh and CONFIG.WakingSetting(wh)) or nil
					local place = id and Lay.Get().place[id]
					if place then
						local _, at = WhereOf(sec.page, place, job)
						why, pick = place.r.name, pick or at
					end
				end
				break
			end
		end
	end
	if not note then
		note = Text(sec, "GameFontHighlight", nil, C.sub)
		note:SetPoint("TOPLEFT", 14, -(SEC_INSET + 8))
		note:SetPoint("RIGHT", sec, "RIGHT", -14, 0)
		note:SetJustifyH("LEFT")
		note:SetWordWrap(true)
		sec.emptyNote = note
	end
	note:SetText(W.Tr(line or TEXT.nothing))
	note:Show()
	local jump = id ~= nil and why ~= nil
	if jump then
		if not go then
			go = W.Button(sec, TEXT.goTo, CONFIG.GO_W, SKIN, { onClick = CONFIG.EmptyGoClick })
			go:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -8)
			go.melloSec = sec
			sec.emptyGo = go
		end
		go.melloId, go.melloPick = id, pick
		go:SetWidth(CONFIG.GO_W)
		go:SetText(MelloUI.Lang.F(TEXT.goTo, why))
		W.FitButton(go)
		go:Show()
	elseif go then
		go:Hide()
	end
	return 8 + (Num(note:GetStringHeight()) or 14) + (jump and 30 or 0) + 8
end

function CONFIG.Reflow(sec)
	local jobs, Y = sec.allJobs, sec.jobY0
	if not (jobs and Y) or sec.unsized then
		return
	end
	local page, n = sec.page, #jobs
	local live, at = sec.liveOf, sec.newY
	-- (2.1.84, the designers' one scroll: a part's block that shows in one state of the stage only is off in the
	-- others -- its head and its rows, so its headings too)
	local blockAt = sec.blocks and page.dui and sec.blockAt or nil
	if blockAt then
		page.dui.BlockStates(page, sec)
	end
	local barOff = CONFIG.BarState(page, sec) == false
	-- each job's state; a heading's: any row under it to the next heading
	local head, headLive, any = nil, false, false
	for i = 1, n do
		local job = jobs[i]
		if job.rows then
			if head then
				live[head] = headLive
			end
			head, headLive = i, false
		else
			local on = CONFIG.JobLive(page, job)
			if on and blockAt and blockAt[i] and blockAt[i].off then
				on = false
			end
			-- (2.1.84, the feature bar: its switch off -- the heads, the stage's own controls, the links and a
			-- designer's part blocks sleep with it; a row follows its own gate)
			if on and barOff and (job.dhead or job.dspec or job.isLinks or (blockAt and blockAt[i])) then
				on = false
			end
			live[i] = on
			-- (2.1.84, one scroll: a locked part has no block, so no head of its own to count -- the clause the
			-- configurator walk of 2026-11-04 added for Bars > Cast Bar's parts went with their tabs)
			if on and not job.dhead then
				headLive, any = true, true
			elseif on and job.barHead then
				-- (2.1.84, Quality of Life's groups: a helper's own head -- its switch -- is what the tab has to show;
				-- it is no row under the section before it, whose heading goes with its own rows)
				any = true
			end
		end
	end
	if head then
		live[head] = headLive
	end
	-- the new places: each job where the ones before it shown end; a half row (1.2.4, the two columns) beside the
	-- shown one before it while that one stands alone on its line
	local H, half, col = sec.jobH0 or EMPTY, sec.jobHalf or EMPTY, sec.newCol
	local y, open = Y[1] or SEC_INSET, nil
	for i = 1, n do
		local h = H[i] or ((Y[i + 1] or sec.plannedY0) - Y[i])
		if half[i] then
			if open then
				at[i], col[i] = open, 1
				if live[i] then
					y, open = math.max(y, open + h), nil
				end
			else
				at[i], col[i] = y, 0
				if live[i] then
					open, y = y, y + h
				end
			end
		else
			at[i], col[i] = y, nil
			if live[i] then
				open, y = nil, y + h
			end
		end
	end
	local changed = sec.reflowEnd ~= y
	for _, p in ipairs(sec.placed) do
		local frame, i = p.frame, p.n
		if frame then
			-- (a hidden part at its slot too: the parts stay in their order, shown or not)
			if p.col ~= nil and col[i] ~= nil and (p.at ~= at[i] or p.col ~= col[i]) then
				CONFIG.PlaceHalf(sec, frame, col[i], at[i])
				p.at, p.col, changed = at[i], col[i], true
			elseif p.at ~= at[i] then
				CONFIG.MoveY(frame, at[i] - p.at)
				p.at, changed = at[i], true
			end
			if live[i] then
				if not frame:IsShown() then
					frame:Show()
				end
			elseif frame:IsShown() then
				frame:Hide()
			end
		end
	end
	-- the rows still to make at their new places (out of turn: jobY; in turn: the cursor); the search's places
	if sec.jobs then
		for i = 1, n do
			if sec.jobs[i] then
				sec.jobY[i] = at[i]
				if sec.jobCol[i] ~= nil then
					sec.jobCol[i] = col[i]
				end
			end
		end
		if sec.nextJob and sec.nextJob <= n then
			sec.y = at[sec.nextJob]
		end
		sec.plannedY = y
	else
		sec.y = y
	end
	local rowSec, rowY = page.rowSec, page.rowY
	for i = 1, n do
		local job = jobs[i]
		if rowSec[job] == sec then
			rowY[job] = at[i]
		end
	end
	sec.reflowEnd = y
	local need = CONFIG.EmptyLine(sec, not any)
	if any then
		sec:Finish()
	else
		sec:SetHeight(SEC_INSET * 2 + math.max(30, need))
	end
	if changed and page.current == sec then
		PageHeight(page, sec)
	end
	-- (2.1.84: the picked part's outline round its block where it stands now)
	if blockAt and page.current == sec then
		page.dui.Outline(page, sec)
	end
end

-- (2.1.13; Nixxen, Discord, 2026-11-07) a canvas row grew or shrank (W.CanvasHeight; the Kinds list with a kind's
-- settings open): the job's height, so the rows under it move and the page's scroll range follows
function CONFIG.CanvasHeight(row, height)
	local sec, job = row.melloSec, row.melloJob
	if job and sec.jobH0 and sec.jobH0[job] and sec.jobH0[job] ~= height then
		sec.jobH0[job] = height
		if sec.jobH and sec.jobH[job] then
			sec.jobH[job] = height
		end
		CONFIG.Reflow(sec)
	end
end

-- (BuildElementPage) a section's jobs and their natural places kept for Reflow, once they are all queued
function CONFIG.KeepPlaces(sec)
	if not sec.jobs or sec.unsized then
		return
	end
	sec.allJobs, sec.jobY0, sec.plannedY0 = {}, {}, sec.plannedY
	sec.jobH0, sec.jobHalf = {}, {}
	for i, job in ipairs(sec.jobs) do
		sec.allJobs[i], sec.jobY0[i] = job, sec.jobY[i]
		sec.jobH0[i], sec.jobHalf[i] = sec.jobH[i], sec.jobCol[i] ~= nil
	end
	sec.placed, sec.liveOf, sec.newY, sec.newCol = {}, {}, {}, {}
end

--------------------------------------------------------------------------------
-- The cog (pick B): a switch's own sub-settings behind it -- the rows of its tab whose schema `parent` is that switch
-- (their own sub-settings with them), made in a small panel under the switch's row at the cog's first click
--------------------------------------------------------------------------------

-- the switch a row's settings hang from on the same tab section (its schema's parent, up to the first that is not a
-- sub-setting itself): the cog's owner; once per layout section
function CONFIG.Cogs(s)
	if s.cogsDone then
		return
	end
	s.cogsDone = true
	local byKey = {}
	for _, r in ipairs(s.rows) do
		local b = r.b
		if b and b.opt and b.opt.key and r.type == "toggle" and not r.keys then
			byKey[b.mod.name .. "." .. b.opt.key] = r
		end
	end
	for _, r in ipairs(s.rows) do
		local b = r.b
		local parent = b and b.opt and b.opt.parent and not r.keys and byKey[b.mod.name .. "." .. b.opt.parent]
		if parent and parent ~= r then
			local owner, guard = parent, 0
			while owner.cogParent and guard < 8 do
				owner, guard = owner.cogParent, guard + 1
			end
			r.cogParent = owner
		end
	end
	for _, r in ipairs(s.rows) do
		local owner = r.cogParent
		if owner then
			-- (a sub-setting's own sub-settings follow it to its top switch)
			while owner.cogParent do
				owner = owner.cogParent
			end
			r.cogParent = owner
			owner.cogRows = owner.cogRows or {}
			owner.cogRows[#owner.cogRows + 1] = r
			-- (2.1.60: a new sub-setting sits behind its switch's cog, out of sight on the page -- Restock's Shopping
			-- List Below: its tab wore the New tag and no row did) its switch's row wears the tag too, so the tab's tag
			-- leads somewhere; the sub-setting's own row wears it in the cog's panel
			if r.new and not owner.new then
				owner.new = r.new
			end
		end
	end
end

CONFIG.COG = { SIZE = 18, GAP = 10, WIDTH = 500, PAD = 8, TIP = "Settings", TIP_BODY = "This switch's own settings." }

-- (the configurator walk, 2026-11-04: on the Oldschool parchment the pale cog all but vanished) a cog at rest: the
-- title ink on the parchment, as its row's label (CONFIG.Paper), else the palette's text
function CONFIG.CogRest(cog)
	local c = cog.melloInk
	if c then
		local Kit = MelloUI.Kit
		if Kit and Kit.Unpaint then
			Kit:Unpaint(cog.glyph, "vertex")
		end
		cog.glyph:SetVertexColor(c[1], c[2], c[3], 1)
	else
		W.Paint(cog.glyph, "text", "vertex", 1)
	end
end

-- the open panel closed (a click outside it, the cog again, a page switch, the window closed)
function CONFIG.CloseCog()
	local fly = window and window.cogFly
	if fly and fly:IsShown() then
		fly:Hide()
		fly.catcher:Hide()
		if fly.cog then
			CONFIG.CogRest(fly.cog)
		end
		fly.cog, fly.entry = nil, nil
	end
end

local CogCatch = Shared("OnClick outside the configurator's cog panel", function()
	CONFIG.CloseCog()
end, "script")

-- the panel, made once: a raised panel over the page, a catcher under it over the window (a click outside closes)
function CONFIG.CogFly()
	local fly = window.cogFly
	if fly then
		return fly
	end
	local catcher = CreateFrame("Button", nil, window)
	catcher:SetAllPoints(window)
	catcher:SetFrameLevel(window:GetFrameLevel() + 80)
	catcher:RegisterForClicks("AnyUp")
	Perf.SetScript(catcher, "OnClick", CogCatch)
	catcher:Hide()
	fly = CreateFrame("Frame", nil, window)
	fly:SetFrameLevel(window:GetFrameLevel() + 90)
	fly:SetWidth(CONFIG.COG.WIDTH)
	fly:EnableMouse(true)
	fly:SetClampedToScreen(true)
	W.Panel(fly, PANEL_ON)
	fly:Hide()
	fly.catcher, fly.secs = catcher, {}
	window.cogFly = fly
	return fly
end

-- the panel's rows for one switch: a section of its own, made at the first open (MakeRow's rows; gated as in the
-- page: a sub-setting of a sub-setting sleeps while that is off)
function CONFIG.CogSection(e, fly)
	local sec = e.cogSec
	if sec then
		return sec
	end
	local page = e.page
	sec = CreateFrame("Frame", nil, fly)
	sec.page, sec.y, sec.rows, sec.refreshers, sec.built, sec.cogFor = page, SEC_INSET, 0, {}, {}, e
	sec:SetPoint("TOPLEFT", fly, "TOPLEFT", CONFIG.COG.PAD, -CONFIG.COG.PAD)
	sec:SetWidth(CONFIG.COG.WIDTH - CONFIG.COG.PAD * 2)
	for _, r in ipairs(e.r.cogRows) do
		MakeRow(sec, r)
	end
	sec:SetHeight(sec.y + SEC_INSET)
	W.Dress(sec, SKIN)
	e.cogSec = sec
	fly.secs[#fly.secs + 1] = sec
	return sec
end

local CogClick = Shared("OnClick on a configurator row's cog", function(cog)
	local e = cog.melloEntry
	local fly = CONFIG.CogFly()
	if fly:IsShown() and fly.entry == e then
		MelloUI:PlayUISound("menu_button")
		CONFIG.CloseCog()
		return
	end
	CONFIG.CloseCog()
	MelloUI:PlayUISound("menu_button")
	local sec = CONFIG.CogSection(e, fly)
	for _, other in ipairs(fly.secs) do
		if other ~= sec then
			other:Hide()
		end
	end
	sec:Show()
	for _, fn in ipairs(sec.refreshers) do
		fn()
	end
	fly:SetHeight(sec:GetHeight() + CONFIG.COG.PAD * 2)
	fly:ClearAllPoints()
	-- (the configurator walk, 2026-11-04: a left column's cog opened its panel leftward over the side list) under the
	-- cog, from the row's right edge, unless that would cross the section's left: then from the row's left
	local right, edge = Num(e.row:GetRight()), Num(e.row:GetParent():GetLeft())
	if right and edge and right - CONFIG.COG.WIDTH < edge then
		fly:SetPoint("TOPLEFT", e.row, "BOTTOMLEFT", 0, -2)
	else
		fly:SetPoint("TOPRIGHT", e.row, "BOTTOMRIGHT", 0, -2)
	end
	fly.cog, fly.entry = cog, e
	fly.catcher:Show()
	fly:Show()
	W.Paint(cog.glyph, "selectedTrim", "vertex", 1)
end, "script")
local CogEnter = Shared("OnEnter on a configurator row's cog", function(cog)
	W.Paint(cog.glyph, "selectedTrim", "vertex", 1)
	W.ShowTooltip(cog, MelloUI.Lang.T(CONFIG.COG.TIP), MelloUI.Lang.T(CONFIG.COG.TIP_BODY))
end, "script")
local CogLeave = Shared("OnLeave on a configurator row's cog", function(cog)
	local fly = window.cogFly
	if not (fly and fly:IsShown() and fly.cog == cog) then
		CONFIG.CogRest(cog)
	end
	W.TipLeave(cog)
end, "script")

-- (MakeRow) a switch with sub-settings: its cog left of its box, shown while the switch is on
function CONFIG.Cog(e, sec, control, span)
	local row = e.row
	local cog = CreateFrame("Button", nil, row)
	cog:SetSize(CONFIG.COG.SIZE, CONFIG.COG.SIZE)
	cog:SetPoint("RIGHT", control, "LEFT", -CONFIG.COG.GAP, 0)
	cog.glyph = cog:CreateTexture(nil, "ARTWORK")
	cog.glyph:SetAllPoints(cog)
	W.Glyph(cog.glyph, "cog")
	local QI = KIT and not sec.cogFor and rawget(MelloUI, "QuestInk")
	cog.melloInk = QI and QI.INK and QI.INK.title or nil
	CONFIG.CogRest(cog)
	cog.melloEntry = e
	Perf.SetScript(cog, "OnClick", CogClick)
	Perf.SetScript(cog, "OnEnter", CogEnter)
	Perf.SetScript(cog, "OnLeave", CogLeave)
	W.RowPlateChild(row, cog)
	W.ClipRow(row, cog, span + CONFIG.COG.SIZE + CONFIG.COG.GAP)
	e.cog = cog
	local page, r = e.page, e.r
	sec.refreshers[#sec.refreshers + 1] = function()
		local on = ValueOf(Current(page, r)) == true and (Gate(page, r))
		cog:SetShown(on and true or false)
		local fly = window.cogFly
		if fly and fly:IsShown() and fly.entry == e then
			if on then
				for _, fn in ipairs(e.cogSec.refreshers) do
					fn()
				end
			else
				CONFIG.CloseCog()
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The header's own controls
--------------------------------------------------------------------------------

-- the picks as a dropdown's values, and the other picks as Copy from's (made
-- once per page and pick, kept on the layout: both looks share them)
local function PickValues(lay)
	if not lay.pickValues then
		lay.pickValues = {}
		for i, pk in ipairs(lay.picks) do
			lay.pickValues[i] = { value = pk.key, label = pk.label }
		end
	end
	return lay.pickValues
end
local function CopyValues(lay, pick)
	lay.copyValues = lay.copyValues or {}
	local list = lay.copyValues[pick]
	if not list then
		list = {}
		for _, pk in ipairs(lay.picks) do
			if pk.key ~= pick then
				list[#list + 1] = { value = pk.key, label = pk.label }
			end
		end
		lay.copyValues[pick] = list
	end
	return list
end

-- A pick chosen: every row made takes its setting (no row is made again),
-- the page and the preview follow; an open picture flyout closes
local function SetPick(page, pick)
	local lay = page.lay
	if not (lay.pickLabel and lay.pickLabel[pick]) or pick == page.pick then
		return
	end
	page.pick = pick
	pickOf[page.name] = pick
	if window then
		W.ClosePictureMenu(window)
	end
	for _, e in ipairs(page.entries) do
		Rebind(e)
	end
	if page.copyBox then
		page.copyBox:SetValues(CopyValues(lay, pick))
	end
	if page.preview and page.preview.SetPick then
		pcall(page.preview.SetPick, page.preview, pick)
	end
	page:Refresh()
end

-- (the configurator walk's round 2, 2026-11-04: of ~41 windows, 36 showed only an empty Look section in Modern) the
-- Windows page's picker lists a window while one of its rows is live in this setup (a link, a heading, a note never
-- counts); the window on show always. One list a page, filled again at each refresh; a page on a window with nothing
-- live moves to the first window that has
function CONFIG.LivePicks(page)
	if CONFIG.livePicking then
		return page.pickShown
	end
	local shown = page.pickShown
	if not shown then
		shown = {}
		page.pickShown = shown
	end
	for i = #shown, 1, -1 do
		shown[i] = nil
	end
	local was, first, wasLive = page.pick, nil, false
	for _, v in ipairs(PickValues(page.lay)) do
		page.pick = v.value
		local live = false
		for _, sec in ipairs(page.sections or EMPTY) do
			for _, job in ipairs(sec.allJobs or EMPTY) do
				if not (job.rows or job.dhead or job.dspec or job.note or job.isLinks) and (Gate(page, job)) then
					live = true
					break
				end
			end
			if live then
				break
			end
		end
		if live then
			first = first or v.value
			wasLive = wasLive or v.value == was
		end
		if live or v.value == was then
			shown[#shown + 1] = v
		end
	end
	page.pick = was
	if not wasLive and first then
		CONFIG.livePicking = true
		SetPick(page, first)
		CONFIG.livePicking = nil
		return CONFIG.LivePicks(page)
	end
	return shown
end

--------------------------------------------------------------------------------
-- The feature bar (2.1.84; the user's pick A of the switches sketch, 2026-11-24 -- docs/plans/
-- config-switches-sidelist.md): one place to turn a feature on. A tab that is a feature opens with a bar over its
-- whole width -- the switch, the feature's name, the other tabs it also switches ("also Target, Focus") and one line
-- saying what it is (the whole text in the switch's tooltip). The switch is the tab's own (the layout's `bars`: the
-- row marked r.bar, not made as a row), else its page's (the page def's `module`: page.barModule); a tab with neither
-- has no bar. One frame a page, made with the page, filled for the tab on show (CONFIG.LayBar: page:Select, and
-- each refresh); the page's content starts under it (page:LayTabs).
-- Off: the rows follow their own gates as before -- what still works stays -- and what only the feature gives sleeps
-- with it: a designer's part blocks and heads, the stage's own controls, the links (CONFIG.Reflow) and the Parts
-- list (DUI.Follow); a tab left with nothing says so once (CONFIG.EmptyLine: CONFIG.BarOffText).
--------------------------------------------------------------------------------
CONFIG.BAR_H, CONFIG.BAR_GAP = 46, 10

-- the switch of layout tab `t` on `page`: -> its setting (a binding), its row (nil: the page's own switch)
function CONFIG.BarOf(page, t)
	local r = t and t.barRow
	if r then
		local b = Current(page, r) or r.b
		if b then
			return b, r
		end
	end
	return page.barModule, nil
end

-- the bar's switch of the tab `sec`: true on, false off (its own gate asleep too), nil: the tab has no bar
function CONFIG.BarState(page, sec)
	if not (page.bar and sec and page.lay) then
		return nil
	end
	local b, r = CONFIG.BarOf(page, page.lay.tabOf[sec.name])
	if not b then
		return nil
	end
	if r and not Gate(page, r) then
		return false
	end
	return ValueOf(b) and true or false
end

-- a text's first sentence
function CONFIG.FirstLine(text)
	text = tostring(text or "")
	local at = text:find("%.%s")
	return at and text:sub(1, at) or text
end

-- the bar's name, what it says of itself (the switch's tooltip) and its one line -- the layout's own short one
-- (`barLines`), else the first sentence of what it says -- in the language in use
function CONFIG.BarTexts(page, b, r)
	local T = MelloUI.Lang.T
	local name, desc
	if r then
		name = r.name
		desc = (b.kind == "module" and b.mod.desc) or (b.opt and b.opt.desc)
	else
		local def = page.lay.def
		name = def.switchLabel or b.mod.title or b.mod.name
		desc = def.switchDesc or b.mod.desc
	end
	desc = type(desc) == "string" and T(desc) or ""
	local short = MelloUI.ConfigLayout.barLines
	local line = short and short[b.id or (b.mod.name .. ".!enabled")]
	return T(name), desc, line and T(line) or CONFIG.FirstLine(desc)
end

-- what a tab says once while its feature is off and nothing else shows (nil: it has none, or it is on): "<Name>:
-- off", what the feature's own words say of off ("Off: the game's own plates, untouched."), and how to wake it
function CONFIG.BarOffText(page, sec)
	if CONFIG.BarState(page, sec) ~= false then
		return nil
	end
	local b, r = CONFIG.BarOf(page, page.lay.tabOf[sec.name])
	local name, desc = CONFIG.BarTexts(page, b, r)
	if r then
		local live, _, line = Gate(page, r)
		if not live and line then
			return MelloUI.Lang.F(TEXT.barOff, name) .. "\n" .. W.Tr(line)
		end
	end
	local off = desc:match("Off: ([^%.]+%.)")
	return MelloUI.Lang.F(TEXT.barOff, name) .. "\n" .. (off and (off:sub(1, 1):upper() .. off:sub(2) .. " ") or "")
		.. MelloUI.Lang.T(TEXT.barWake)
end

-- a bar's parts on `bar` (the page's bar, a block's head): the switch (none without `get`), the name, the tabs it
-- also switches, one line
function CONFIG.BarParts(bar, get, set)
	local switch, title
	if get then
		switch = W.Switch(bar, get, set, SwitchOpts())
		switch:SetPoint("LEFT", bar, "LEFT", 14, 0)
		PageTip(switch, "", "")
	end
	title = Text(bar, "GameFontNormalLarge", "", C.accent)
	if switch then
		title:SetPoint("TOPLEFT", switch, "TOPRIGHT", 12, 5)
	else
		title:SetPoint("TOPLEFT", bar, "TOPLEFT", 14, -5)
	end
	local also = Text(bar, "GameFontHighlightSmall", "", C.sub)
	also:SetPoint("LEFT", title, "RIGHT", 12, -1)
	local line = Text(bar, "GameFontHighlight", "", C.text)
	line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
	line:SetPoint("RIGHT", bar, "RIGHT", -14, 0)
	line:SetWordWrap(false)
	if KIT then
		CONFIG.InkOn(title, "title")
		CONFIG.InkOn(also, "title")
		CONFIG.InkOn(line, "title")
	end
	bar.switch, bar.title, bar.also, bar.line = switch, title, also, line
end

-- what a beta's bar says (the layout's `betas`), nil for any other switch
function CONFIG.BetaText(id)
	local list = id and MelloUI.ConfigLayout.betas[id]
	if not list then
		return nil
	end
	local out = {}
	for i, text in ipairs(list) do
		out[i] = MelloUI.Lang.T(text)
	end
	return table.concat(out, "\n")
end

-- a page's bar as tall as its text -> its height
function CONFIG.FitBar(bar)
	local h = CONFIG.BAR_H
	if bar.long then
		local _, size = bar.line:GetFont()
		local text = Num(bar.line:GetStringHeight()) or 0
		h = h + math.max(0, math.ceil(text - (Num(size) or 12)))
	end
	bar:SetHeight(h)
	return h
end

-- a bar's texts and its switch's state from the setting `b` (its row `r`; nil: a page's own switch) or, with no
-- setting, from a part's own label and line -> true on, false off (asleep behind its own gate too), nil: no switch
function CONFIG.FillBar(bar, page, b, r, part)
	local T = MelloUI.Lang.T
	local name, desc, short
	if b then
		name, desc, short = CONFIG.BarTexts(page, b, r)
	else
		name, desc, short = T(part and part.label or ""), "", part and part.line and T(part.line) or ""
	end
	local live, gateLine = true, nil
	if b and r then
		local l, _, line = Gate(page, r)
		live, gateLine = l and true or false, line
	end
	bar.title:SetText(name)
	local beta = bar.pageBar and live and b and CONFIG.BetaText(b.id)
	bar.long = beta and true or nil
	bar.line:SetWordWrap(bar.long == true)
	bar.line:SetText(beta or (live and short) or W.Tr(gateLine or ""))
	local also = ""
	if r and r.sharedWith then
		local names = {}
		for i, other in ipairs(r.sharedWith) do
			names[i] = T(other)
		end
		also = MelloUI.Lang.F("also %s", table.concat(names, ", "))
	end
	bar.also:SetText(also)
	if not (b and bar.switch) then
		return nil
	end
	bar.switch:SetEnabled(live)
	bar.switch:SetAlpha(live and 1 or 0.5)
	bar.switch.melloTipTitle, bar.switch.melloTipBody = name, desc
	bar.switch:Refresh()
	return live and ValueOf(b) and true or false
end

function CONFIG.MakeBar(page)
	local bar = CreateFrame("Frame", nil, page)
	bar:SetHeight(CONFIG.BAR_H)
	bar:SetFrameLevel(page:GetFrameLevel() + 2)
	if not KIT then
		W.Panel(bar, PANEL_ON)
	end
	bar.pageBar = true
	CONFIG.BarParts(bar, function()
		local b = page.barB
		return b and ValueOf(b) and true or false
	end, function(value)
		local b = page.barB
		if b then
			Write(b, value and true or false)
		end
	end)
	bar.switch:ClearAllPoints()
	bar.switch:SetPoint("LEFT", bar, "TOPLEFT", 14, -CONFIG.BAR_H / 2)
	bar:Hide()
	page.bar = bar
	page.switch = bar.switch   -- (a jump to the page's own switch lights it: JumpTo's "!page:<key>")
	page.refreshers[#page.refreshers + 1] = function()
		CONFIG.LayBar(page, page.current)
	end
end

-- the bar filled for the tab on show; shown or hidden with it, the page laid again when that changed; a designer's
-- Parts list told when the feature went on or off
function CONFIG.LayBar(page, sec)
	local bar = page.bar
	if not (bar and sec and page.lay) then
		return
	end
	local b, r = CONFIG.BarOf(page, page.lay.tabOf[sec.name])
	page.barB = b
	local shown = b ~= nil
	local state
	if shown then
		state = CONFIG.FillBar(bar, page, b, r)
	end
	local was = page.barState
	page.barState = state
	local height = bar:GetHeight()
	if shown ~= (bar:IsShown() and true or false) then
		bar:SetShown(shown)
		page:LayTabs(true)
	elseif shown and CONFIG.FitBar(bar) ~= height then
		page:LayTabs(true)
	end
	if page.dui and was ~= state and page.current == sec and page.barTab == sec then
		page.dKeep = true
		page.dui.Follow(page, sec)
		page.dKeep = nil
	end
	page.barTab = sec
end

-- a page's tab opened by its name (a designer's own way, its picked part let go)
function CONFIG.OpenTab(page, name, animate)
	if page.dui then
		page.dui.OpenTab(page, name, animate)
		return
	end
	for _, sec in ipairs(page.sections) do
		if sec.name == name and page.current ~= sec then
			page:Select(sec, animate)
		end
	end
end

-- a jump to a tab's own switch (RevealRow: it has no row): its tab at its top, the bar's switch lit. A switch several
-- tabs share (Unit Frames: Player, Target, Focus, Pet) is lit where it stands when the tab on show has it
function CONFIG.RevealBar(page, r, onShow)
	local t = r.tab
	local cur = page.current and page.lay.tabOf[page.current.name]
	local here = cur and cur.barRow
	if t and not (here and here.b and r.b and here.b.id == r.b.id) then
		CONFIG.OpenTab(page, t.name, onShow)
	end
	-- (2.1.84, Quality of Life's groups: the switch of a block's own head -- the tab's opening brought the block up,
	-- DUI.PickPart -- made if the page has not come to it, and lit)
	local sec = page.current
	local blk = t and t.part and sec and sec.blockOf and sec.blockOf[t.part.key]
	if blk then
		local head = sec.allJobs and sec.allJobs[blk.first]
		local y = sec.jobY0 and sec.jobY0[blk.first]
		if head and not head.barSwitch and sec.jobs and y then
			MakeRows(sec, y + 1, nil, y)
			CONFIG.Reflow(sec)
		end
		W.Flash(head and head.barSwitch)
		return
	end
	page.pager:ScrollTo(0, not onShow)
	if page.bar then
		W.Flash(page.bar.switch)
	end
end

-- a jump to the page's own switch (JumpTo's "!page:<key>"): a tab whose bar holds it -- the first one without a
-- switch of its own, when the tab on show has one -- at its top, the switch lit
function CONFIG.RevealPageBar(page, onShow)
	local lay, cur = page.lay, page.current
	local t = lay and cur and lay.tabOf[cur.name]
	if t and t.barRow then
		for _, sec in ipairs(page.sections) do
			local other = lay.tabOf[sec.name]
			if other and not other.barRow then
				CONFIG.OpenTab(page, sec.name, onShow)
				break
			end
		end
	end
	page.pager:ScrollTo(0, not onShow)
	W.Flash(page.switch)
end

-- whether row `r` of layout tab `t` is made as a row of the page: not a tab's own switch (the bar), not a designer
-- part's Show that the Parts list holds (DUI.Made)
function CONFIG.RowMade(page, t, r)
	return not r.bar and not (page.dui and not page.dui.Made(t, r))
end

-- (2.1.84, the side list's marks) what a page's switches say together -- its own (the page def's `module`) and each
-- of its tabs' (the feature bar's: the layout's `bars`): "on" all of them, "off" none, "some"; nil: nothing to switch
-- there. Read from the layout: a page not made yet has its mark. A tab's switch asleep behind another (Unit Frames
-- while UI Modifications is off) counts as off
function CONFIG.MarkOf(key)
	local pl = Lay.Get().pages[key]
	if not pl then
		return nil
	end
	local on, total, seen = 0, 0, nil
	local m = pl.def.module
	if m then
		total = 1
		on = MelloUI:IsModuleEnabled(m) and 1 or 0
	end
	local as   -- (a page to ask the gates as: its name and layout are all they read of it for a plain row)
	for _, t in ipairs(pl.tabs) do
		local r = t.barRow
		local b = r and r.b
		if b and not (seen and seen[b.id]) and not MelloUI.ConfigLayout.betas[b.id] then
			seen = seen or {}
			seen[b.id] = true
			as = as or { name = key, lay = pl }
			total = total + 1
			if Gate(as, r) and ValueOf(b) then
				on = on + 1
			end
		end
	end
	if total == 0 then
		return nil
	end
	return (on == total and "on") or (on == 0 and "off") or "some"
end

local function Header(page, pl)
	local def = pl.def
	local module = def.module and MelloUI.modules[def.module]
	local P = def.preview and pl.picks and MelloUI.ConfigPreview
	local preview = type(P) == "table" and type(P.Make) == "function"
	local _, flavour = PageMeta(page.name)
	local right = 0
	-- (a page with no picker line -- the Bars designer -- has its action in the header, left of its switch)
	local headAction = def.action == "keybind" and not pl.picks
	if headAction then
		right = right + KEYBIND_MODE.width + 10
	end
	page.previewH = preview and PREVIEW_H or nil
	page.pickerLineH = pl.picks and PICKER_LINE or nil
	local own = Lay.ModuleOf(def)
	BuildPageHeader(page, def.title, flavour, own and own.new, right)
	-- (Reset this page: the footer's one button, for the page on show -- CONFIG.Footer)
	page.canReset = true
	local head = page.head
	if module then
		-- (2.1.84, the feature bar: the page's switch -- its module's; Look's is UI Modifications' -- stood on the
		-- header's title line; it is the bar's on every tab without a switch of its own, CONFIG.Bar)
		page.barModule = { kind = "module", mod = module }
	end
	if headAction then
		local b = W.Button(head, KEYBIND_MODE.name, KEYBIND_MODE.width, nil, { gold = true, onClick = KeybindModeClick })
		b:SetPoint("TOPRIGHT", head, "TOPRIGHT", -CONFIG.HEAD_CLOSE, -CONFIG.HEAD_TOP)
		page.action = b
		W.ButtonTag(b, KEYBIND_MODE.new)
	end
	if pl.picks then
		-- the picker line: the pick, Copy from (placed by LayTabs, under the
		-- header's texts)
		local noun = def.picker.noun or "one"
		local line = CreateFrame("Frame", nil, page)
		line:SetHeight(PICKER_LINE)
		local lbl = Text(line, "GameFontNormal", (def.picker.label or "") .. ":", C.text)
		lbl:SetPoint("LEFT", line, "LEFT", 0, 0)
		local dd = W.Dropdown(line, PICKER_W, function()
			return page.pick
		end, function(value)
			MelloUI:PlayUISound("tab")
			SetPick(page, value)
		end, PickValues(pl), { default = def.picker.label, tooltip = MelloUI.Lang.F(TEXT.pickTip, noun) })
		dd:SetPoint("LEFT", lbl, "RIGHT", 8, 0)
		local copy = W.Dropdown(line, COPY_W, NoValue, function(value)
			AskCopyFrom(page, value)
			page.copyBox:Refresh()
		end, CopyValues(pl, page.pick), { default = TEXT.copy, tooltip = MelloUI.Lang.F(TEXT.copyTip, noun, noun) })
		copy:SetPoint("LEFT", dd, "RIGHT", 12, 0)
		page.pickerLine, page.picker, page.copyBox = line, dd, copy
		-- (0.19.9) the page's own action beside them (Action Bars: Keybind Mode)
		if def.action == "keybind" then
			local b = W.Button(line, KEYBIND_MODE.name, KEYBIND_MODE.width, nil, { gold = true, onClick = KeybindModeClick })
			b:SetPoint("LEFT", copy, "RIGHT", 12, 0)
			page.action = b
			W.ButtonTag(b, KEYBIND_MODE.new)
		end
		page.refreshers[#page.refreshers + 1] = function()
			if page.fromWindows then
				dd:SetValues(CONFIG.LivePicks(page))
			end
			dd:Refresh()
		end
	end
	if preview then
		-- the live preview (Core/ConfigPreview.lua): made with the page, never
		-- at login; it follows the settings itself (at the content's top right)
		local ok, made = pcall(P.Make, page, def.preview, SKIN)
		if ok and type(made) == "table" then
			made:SetPoint("TOPRIGHT", page, "TOPRIGHT", -PAD, -CONTENT_TOP)
			if made.SetPick then
				pcall(made.SetPick, made, page.pick)
			end
			page.preview = made
		elseif not ok then
			geterrorhandler()(made)
		end
	end
	page.headerHeight = HeaderHeight(page)
end

--------------------------------------------------------------------------------
-- The page
--------------------------------------------------------------------------------

-- (one look, the designers: docs/plans/onelook-designer/c7-lite.md) the
-- frames as the page's tabs and the Parts line under them: made at the
-- page's Finish, laid by its LayTabs, following its Select (page.dui).
-- (1.2.4, the user's pick A of the chips sketch, 2026-10-28: "A: frames as
-- tabs") each frame a text tab on the header's line, as every page's tabs
-- (CONFIG.NewTab, CONFIG.LayTabs); the Parts the quiet chips in one row.
-- (One look C10) an element with a `stage` shows the designer stage under
-- the header (Core/ConfigPreview.lua's wide stage, its kind registered by
-- its module): it stays under the view's top as the page scrolls (Pin,
-- from the page scroll's hook: one SetPoint when the place changes); the
-- element picks its pick; a part picked on the stage opens its part's tab
-- and a part's tab picks it there (a part's `stage`)
Lay.DesignerUI = {}
do
	local DUI = Lay.DesignerUI
	local PARTS_W = 54   -- the "Parts:" label's room
	DUI.HEAD_GAP = 6   -- the stage to the Parts line (fields: the main chunk's locals)
	DUI.OFF_ALPHA = 0.5   -- a frame whose module is off: its tab dimmed, still clickable
	-- (Suggestion 1 point 1, the user's pick 2026-11-03: "C, but i would widen the preview a bit since people also want
	-- to put things beside the frames" -- docs/plans/settings-room-c.md) a tab whose frame has a stage or a slot shows it
	-- in a LEFT column about half the page wide, its caption and Parts under it, pinned while the page scrolls; its rows
	-- one to a line in the column right of it, as wide as one of the two columns elsewhere. A stage kind that is wider
	-- than tall (`across`: a bar's twelve buttons) keeps the stage across the page's top.
	DUI.LEFT_W, DUI.GAP = 400, 12

	-- whether tab `t` stands beside its frame's stage (or slot)
	function DUI.Beside(t)
		local el = t and t.el
		local st = el and ((type(el.stage) == "table" and el.stage.kind and el.stage)
			or (type(el.sample) == "table" and el.sample.kind and el.sample))
		local CP = MelloUI.ConfigPreview
		local def = st and CP and CP.Kind and CP.Kind(st.kind)
		return def and not def.across and true or false
	end

	-- the rows' column right of the stage: its x on the page and its width
	function DUI.RightX()
		return PAD + DUI.LEFT_W + DUI.GAP
	end
	function DUI.RightW(page)
		return page.width - PAD * 2 - DUI.LEFT_W - DUI.GAP
	end

	-- the stage's picks and parts against the page's elements and parts
	-- (2026-10-20, the user: drag the name and the values on the frames too) a page's stage kinds, one stage each:
	-- the unit frames' and the group frames' on Unit & Group Frames; `page.stageKind[el]` the element's
	function DUI.StageMaps(page, pl)
		local kinds, seen = {}, {}
		page.stageEl, page.elOfPick, page.partOfStage, page.stageOfPart, page.stageKind = {}, {}, {}, {}, {}
		for _, el in ipairs(pl.def.elements or EMPTY) do
			local st = el.stage
			if type(st) == "table" and st.kind and st.pick then
				if not seen[st.kind] then
					seen[st.kind] = true
					kinds[#kinds + 1] = st.kind
				end
				page.stageKind[el.key] = st.kind
				page.stageEl[el.key] = st.pick
				page.elOfPick[st.pick] = el.key
				for _, other in ipairs(st.also or EMPTY) do
					page.elOfPick[other] = el.key
				end
				local map, back = {}, {}
				for _, part in ipairs(el.parts or EMPTY) do
					if part.stage then
						back[part.key] = part.stage
						if map[part.stage] == nil then
							map[part.stage] = part.key
						end
					end
				end
				page.partOfStage[el.key], page.stageOfPart[el.key] = map, back
			end
		end
		return kinds
	end

	-- a part picked on the stage: its part's tab (an indicator: the
	-- Indicators part's; a part with none: the frame's own tab)
	function DUI.StageSelected(page)
		return function(_, key)
			local el = page.dEl
			if page.dStaging or not el then
				return
			end
			-- (2.1.52; the configurator pass in the test VM, 2026-11-14: a card dropped on the frame, or Remove from the
			-- preview's list, and the page left Indicators for the frame's own rows -- the preview lets go of what it
			-- held as its list changes) nothing picked on the tab of a family of parts (the Indicators: "ind:") is
			-- still that tab: its list is the tab's own, the tray with no block open
			-- (2.1.84, one scroll: the part picked is the page's dPart, its block on its frame's tab)
			if key == nil and page.dPart then
				local held = page.stageOfPart[el] and page.stageOfPart[el][page.dPart]
				if type(held) == "string" and held:sub(-1) == ":" then
					return
				end
			end
			local map = page.partOfStage[el]
			local part = key and map and (map[key] or (key:match("^ind:") and map["ind:"])) or nil
			if part ~= page.dPart or page.current ~= page.secByName[el .. ":element"] then
				DUI.PickPart(page, el, part, "stage")
			end
		end
	end

	-- the stage's own pick (the party's style chips): its frame's tab
	function DUI.StagePicked(page)
		return function(_, pick)
			local el = page.elOfPick[pick]
			local sec = el and el ~= page.dEl and page.secByName[el .. ":element"]
			if sec then
				page:Select(sec, true)
			end
		end
	end

	-- the stage's state chip changed (Normal | Dead / Offline): the Parts line laid again -- a part with a `state`
	-- shows only in it (the Status text)
	function DUI.StageState(page)
		return function()
			page.dEl = nil
			if page.current then
				-- (2.1.84, one scroll: the part picked kept while its block stays; the blocks of a state come and go)
				local keep = page.dKeep
				page.dChipState, page.dKeep = true, true
				DUI.Follow(page, page.current)
				page.dChipState, page.dKeep = nil, keep
				CONFIG.Reflow(page.current)
			end
		end
	end

	function DUI.MakeStage(page, pl)
		local kinds = DUI.StageMaps(page, pl)
		local CP = MelloUI.ConfigPreview
		if not (CP and CP.Kind) then
			return
		end
		page.stages = {}
		for _, kind in ipairs(kinds) do
			-- (beside its rows: the left column, its caption under it; across: the page's width)
			local beside = page.beside and not CP.Kind(kind).across
			local stage = CP.Kind(kind) and CP.Make(page, kind, SKIN, { width = beside and DUI.LEFT_W or page.width - PAD * 2,
				x = PAD, captionBelow = beside or nil,
				anchor = page, scroll = window and window.scroll, onSelect = DUI.StageSelected(page),
				onPick = DUI.StagePicked(page), onState = DUI.StageState(page) })
			if stage then
				stage:Hide()
				page.stages[kind] = stage
				page.stage = page.stage or stage
				-- (2.1.84, the look cleanup: a caption under its stage lies on the page -- Oldschool's parchment -- so
				-- in ink there, as every text on it; it was the stage's light text, nearly unreadable on the paper)
				if KIT and beside and stage.caption then
					CONFIG.InkOn(stage.caption, "title")
				end
			end
		end
	end

	-- (shell-plan 1 item 2) the corner sample's slot: a frame with no stage
	-- but a `sample` (Player, Target, Focus, Pet) shows the corner preview's
	-- pick there at 1.5x, the stage's ground and edge round it; pinned as
	-- the stage is. Made with the page (its first open)
	DUI.SLOT_SCALE, DUI.SLOT_PAD = 1.5, 8
	function DUI.MakeSlot(page, pl)
		page.sampleEl = {}
		local kind
		for _, el in ipairs(pl.def.elements or EMPTY) do
			local s = el.sample
			if type(s) == "table" and s.kind and s.pick then
				kind = kind or s.kind
				page.sampleEl[el.key] = s.pick
			end
		end
		local CP = MelloUI.ConfigPreview
		if not (kind and CP and CP.Kind and CP.Kind(kind)) then
			return
		end
		local slot = CreateFrame("Frame", nil, page)
		slot:SetFrameLevel(page:GetFrameLevel() + 40)
		-- (the stages' one ground over the whole slot, ConfigPreview's Ground; the sample bare on it, no box of its own)
		local ground, edge = CP.Ground(SKIN)
		W.Solid(slot, "BACKGROUND", ground, 1):SetAllPoints(slot)
		W.Edges(slot, edge, "BORDER")
		slot:EnableMouse(true)
		local p = CP.Make(slot, kind, SKIN, { bare = true })
		if not p then
			slot:Hide()
			return
		end
		p:SetScale(DUI.SLOT_SCALE)
		p:SetPoint("CENTER", slot, "CENTER", 0, 0)
		slot:SetSize(page.beside and DUI.LEFT_W or page.width - PAD * 2, p:GetHeight() * DUI.SLOT_SCALE + DUI.SLOT_PAD * 2)
		slot.preview, slot.x0, slot.anchor, slot.Stick = p, PAD, page, DUI.SlotStick
		slot.def, slot.hits = CP.Kind(kind), {}
		slot:Hide()
		page.slot = slot
	end

	-- pinned at the page's top as it scrolls: one SetPoint when the place
	-- changes (the stage's Stick)
	function DUI.SlotStick(slot, offset)
		local y = math.max(slot.y0, Num(offset) or 0)
		if y ~= slot.stuckY then
			slot.stuckY = y
			slot:ClearAllPoints()
			slot:SetPoint("TOPLEFT", slot.anchor, "TOPLEFT", slot.x0, -y)
		end
	end

	-- what is pinned under the header: the stage or the slot on show (nil: none)
	function DUI.Top(page)
		local stage, slot = page.stage, page.slot
		if stage and stage:IsShown() then
			return stage
		elseif slot and slot:IsShown() then
			return slot
		end
		return nil
	end

	-- the slot follows the frame picked: shown on its pick for a frame with
	-- a sample
	function DUI.FollowSlot(page, el, t)
		local slot = page.slot
		if not slot then
			return
		end
		local pick = el and page.sampleEl[el]
		if pick and slot.preview.pick ~= pick then
			slot.preview:SetPick(pick)
		end
		local want = pick ~= nil
		if want ~= (slot:IsShown() and true or false) then
			slot:SetShown(want)
			page:LayTabs(true)
		end
		DUI.SlotHits(page, el, t)
	end

	-- (the user, 2026-10-16: "i cant click on anything to modify") the
	-- sample's parts take clicks: its kind names which of its regions is
	-- which part (def.PartRegions(preview) -> { { key, region }, ... }, the
	-- larger first); a box over each the frame has as a part, shown, opens
	-- that part's tab; the hovered one outlined, the open part's in gold
	function DUI.SlotHits(page, el, t)
		local slot = page.slot
		local def = slot and slot.def
		local hits, n = slot and slot.hits, 0
		if not (hits and def and def.PartRegions) then
			return
		end
		local labels = {}
		for _, e in ipairs(page.lay.def.elements or EMPTY) do
			if e.key == el then
				for _, part in ipairs(e.parts or EMPTY) do
					labels[part.key] = part.label
				end
			end
		end
		local open = t and t.part and t.part.key
		if el and slot:IsShown() then
			for _, pr in ipairs(def.PartRegions(slot.preview) or EMPTY) do
				local r = pr.region
				if labels[pr.key] and r and r:IsShown() then
					n = n + 1
					local hit = hits[n] or DUI.SlotHit(slot, n)
					hit:ClearAllPoints()
					hit:SetAllPoints(r)
					-- (a round part -- the portrait in its ring -- gets no square outline: its tooltip says what it is)
					hit.part, hit.el, hit.page, hit.round = pr.key, el, page, pr.round
					hit.melloTipTitle, hit.melloTipBody = labels[pr.key], TEXT.slotPart
					hit.sel:SetShown(open == pr.key and not pr.round)
					hit:Show()
				end
			end
		end
		for i = n + 1, #hits do
			hits[i]:Hide()
		end
	end
	DUI.SlotClick = Shared("OnClick on a designer sample's part", function(hit)
		local page = hit.page
		if page and page.secByName then
			if hit.part ~= page.dPart then
				MelloUI:PlayUISound("tab")
			end
			DUI.PickPart(page, hit.el, hit.part, "slot")
		end
	end, "script")
	DUI.SlotEnter = Shared("OnEnter on a designer sample's part", function(hit)
		hit.edge:SetShown(not hit.round)
	end, "script")
	DUI.SlotLeave = Shared("OnLeave on a designer sample's part", function(hit)
		hit.edge:Hide()
	end, "script")
	function DUI.SlotHit(slot, n)
		local hit = CreateFrame("Button", nil, slot)
		hit:SetFrameLevel(slot:GetFrameLevel() + 20 + n)
		hit.edge = CreateFrame("Frame", nil, hit)
		hit.edge:SetAllPoints(hit)
		W.Edges(hit.edge, "hover", "OVERLAY")
		hit.edge:Hide()
		hit.sel = CreateFrame("Frame", nil, hit)
		hit.sel:SetAllPoints(hit)
		W.Edges(hit.sel, "selectedTrim", "OVERLAY")
		hit.sel:Hide()
		hit:SetScript("OnClick", DUI.SlotClick)
		hit:SetScript("OnEnter", DUI.SlotEnter)
		hit:SetScript("OnLeave", DUI.SlotLeave)
		PageTip(hit, "", TEXT.slotPart)
		slot.hits[n] = hit
		return hit
	end

	----------------------------------------------------------------------
	-- The block heads (shell-plan 4.6 / 4.8): a part's tab opens with its
	-- part's head ("<Part> · <Element>", Reset part), its element's block
	-- with the element's ("<Element>", its line, Copy from…, Reset
	-- <Element> (N)); the family's tab with the family's (Reset All frames
	-- (N)). Every reset asks first (MelloUI:Confirm); nothing to change, or
	-- a fight that would refuse it: the line at once.
	----------------------------------------------------------------------

	-- a head before `s` on tab `t`: the part's before the tab's first
	-- section, the element's before its first element section with rows,
	-- the family's before its first
	function DUI.QueueHead(sec, t, s)
		local kind
		if s == t.sections[1] and (t.part or t.family) then
			kind = t.part and "part" or "family"
		elseif s.element and s == DUI.FirstOwn(t) then
			kind = "element"
		end
		if kind then
			-- (2.1.84, one scroll: a part's block under its frame's, or under the part's before it -- a wider gap)
			local gap = sec.jobs and ((kind == "part" and sec.blocks and DUI.BLOCK_GAP) or SECTION_GAP) or 0
			-- (2.1.84, Quality of Life's groups -- the page def's `blockBars`: a part's head is its feature's bar)
			local bars = kind == "part" and sec.page.lay.def.blockBars and true or nil
			local job = { dhead = kind, t = t, gap = gap, barHead = bars }
			Queue(sec, job, ElementJob, job.gap + (bars and DUI.BAR_HEAD_H or ROW_HEIGHT))
		end
	end

	----------------------------------------------------------------------
	-- One scroll (2.1.84; the user's pick A of the designer layout sketch, 2026-11-24 -- docs/plans/
	-- designer-one-scroll.md; before it a part's rows had a tab of their own, one part on show at a time: "you
	-- can't see what a frame offers"): a frame's tab holds the frame's own block, then a block for each of its
	-- parts -- the part's head ("<Part> · <Frame>", Reset part), its own controls on the stage and its rows --
	-- under one another. A part's tab in the layout (Lay.Designer: "<el>:<part>", where its R lines put its rows)
	-- is no tab of the page: its block's place on its frame's (sec.blockOf[part]). A part picked (page.dPart: its
	-- line in the Parts list, the part on the stage or the slot, a jump to one of its rows) is lit in the list and
	-- on the stage, its block outlined and brought under the view's top; the frame's own tab clicked lets it go.
	-- A part that shows in one state of the stage only (Raid's Status text) has its block while the stage is in
	-- it, as its line in the list; a locked part, or one with nothing of its own, has a line and no block.
	----------------------------------------------------------------------
	DUI.BLOCK_GAP = 18
	DUI.BOX_LEVEL = 34   -- (the Parts list's panel over its page: over the rows and the outline, under the stage)

	-- the tab of the page a layout tab's rows stand on: a part's, its frame's own
	function DUI.HomeOf(pl, t)
		return t.part and t.el and pl.tabOf[t.el.key .. ":element"] or nil
	end

	-- (2.1.84; the user, 2026-11-24, of the built page's two questions: "1. Yes show them, 2. List only") a part's
	-- Show is its line's switch in the Parts list, the one place for it, wherever the list stands beside a stage:
	--   * a part the stage can hide: the stage's own Show (stage:PartShown / ShowPart) -- no Show row in its block
	--     (DUI.Specs)
	--   * a part a setting of its module hides -- the R line's `asShow`: Unit Frames' Hide PvP Badge, Hide Status
	--     Glow, Hide Combat Flash -- that setting, mirrored. Its row stays in the layout (a search finds it, a reset
	--     and Copy from reach it) and is not made in the block (DUI.Made); a jump to it lights its switch
	--     (DUI.RevealShow)
	-- Under a stage across the page, or with none, there is no list of switches: the rows stand as before.

	-- whether row `r` of a part's layout tab `t` is made as a row of its block
	function DUI.Made(t, r)
		return not (r.asShow and t.part and DUI.Beside(t))
	end
	-- the rows of section `s` of layout tab `t` the page makes
	function DUI.RowsOf(t, s)
		local n = 0
		for _, r in ipairs(s.rows) do
			if DUI.Made(t, r) then
				n = n + 1
			end
		end
		return n
	end

	-- whether a part's tab has anything of its own to show: a row, a link, a control of its part on the stage
	function DUI.OwnAny(pt)
		local specs = DUI.Specs(pt)
		for _, s in ipairs(pt.sections) do
			if not s.element and (DUI.RowsOf(pt, s) > 0 or #s.links > 0 or (specs and specs[s.name])) then
				return true
			end
		end
		return false
	end

	-- the setting of a part's layout tab that hides the part (its R line's `asShow`), nil: none
	function DUI.ShowRow(pt)
		for _, s in ipairs(pt.sections) do
			if not s.element then
				for _, r in ipairs(s.rows) do
					if r.asShow then
						return r
					end
				end
			end
		end
		return nil
	end

	-- a jump to such a setting (RevealRow: it has no row): its frame's tab, its line's switch lit
	function DUI.RevealShow(page, r)
		local t = r.tab
		if not (t and t.el and t.part) then
			return
		end
		DUI.PickPart(page, t.el.key, t.part.key)
		for i = 1, page.partChips.count do
			if page.dShowKey[i] == r and page.partSwitches[i] then
				W.Flash(page.partSwitches[i])
			end
		end
	end

	-- a frame's parts queued after its own block (BuildElementPage's QueueTab, a part's own sections only), each
	-- block's jobs kept: { key, t (its layout tab), first, last (its jobs in the section), state }
	function DUI.QueueBlocks(page, sec, t, QueueTab)
		local el = t.el
		if not el or t.part or type(el.parts) ~= "table" then
			return
		end
		for _, part in ipairs(el.parts) do
			local pt = page.lay.tabOf[el.key .. ":" .. part.key]
			if pt and not part.locked and DUI.OwnAny(pt) then
				sec.blocks, sec.blockOf, sec.blockAt = sec.blocks or {}, sec.blockOf or {}, sec.blockAt or {}
				local first = (sec.jobs and #sec.jobs or 0) + 1
				QueueTab(sec, pt, true)
				local last = sec.jobs and #sec.jobs or 0
				if last >= first then
					local blk = { key = part.key, t = pt, first = first, last = last, state = part.state }
					sec.blocks[#sec.blocks + 1] = blk
					sec.blockOf[part.key] = blk
					for i = first, last do
						sec.blockAt[i] = blk
					end
				end
			end
		end
	end

	-- the stage of the frame a tab is for (nil: none), and the state it is in
	function DUI.StageOf(page, el)
		local stage = el and page.stageKind and page.stages and page.stages[page.stageKind[el] or ""] or nil
		return stage, stage and stage.ctx and stage.ctx.state or nil
	end

	-- each block on or off by the stage's state (CONFIG.Reflow asks before it lays the section)
	function DUI.BlockStates(page, sec)
		local t = page.lay.tabOf[sec.name]
		local _, state = DUI.StageOf(page, t and t.el and t.el.key)
		for _, blk in ipairs(sec.blocks) do
			blk.off = blk.state ~= nil and blk.state ~= state
		end
	end

	-- a block's top (its head's, under the gap before it) and its bottom, in its section's units, as laid now
	function DUI.BlockSpan(sec, blk)
		local at = (sec.newY and sec.newY[blk.first] ~= nil) and sec.newY or sec.jobY0
		local H, live = sec.jobH0, sec.liveOf
		local head = sec.allJobs[blk.first]
		local top = (at[blk.first] or 0) + (head and head.gap or 0)
		local bottom = top + ROW_HEIGHT
		for i = blk.first, blk.last do
			if live[i] ~= false and at[i] and H[i] then
				bottom = math.max(bottom, at[i] + H[i])
			end
		end
		return top, bottom
	end

	-- the picked part's block outlined on its frame's tab: two hairlines of the pick's gold (the stage's own mark
	-- of a picked part), laid again whenever the section is (CONFIG.Reflow)
	function DUI.Outline(page, sec)
		local box = page.dOutline
		local blk = page.dPart and sec.blockOf and sec.blockOf[page.dPart]
		if not blk or blk.off or not sec.jobY0 then
			if box then
				box:Hide()
			end
			return
		end
		if not box then
			box = CreateFrame("Frame", nil, sec)
			W.Edges(box, "selectedTrim", "OVERLAY")
			box.inner = CreateFrame("Frame", nil, box)
			box.inner:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
			box.inner:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
			W.Edges(box.inner, "selectedTrim", "OVERLAY")
			page.dOutline = box
		end
		local top, bottom = DUI.BlockSpan(sec, blk)
		if box:GetParent() ~= sec then
			box:SetParent(sec)
		end
		box:SetFrameLevel(sec:GetFrameLevel() + 30)
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", sec, "TOPLEFT", 3, -(top - 3))
		box:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -3, -(top - 3))
		box:SetHeight(math.max(10, bottom - top + 6))
		box:Show()
	end

	-- a block brought under the view's top (a glide; `instant`: at once)
	function DUI.ShowBlock(page, sec, blk, instant)
		if not (blk and sec.jobY0) or page.pager:Current() ~= page then
			return
		end
		local top = DUI.BlockSpan(sec, blk)
		page.pager:ScrollTo(math.max(0, page.headerHeight + top - 8 - DUI.Covered(page)), instant)
	end

	-- a part picked (nil: none, the frame's own): its frame's tab on show, the part lit in the list and on the
	-- stage, its block outlined and -- unless a row of it was jumped to (`how` "row": RevealRow scrolls) -- brought
	-- under the view's top. `how` "stage": picked there (the stage is not told again)
	function DUI.PickPart(page, el, key, how)
		local home = el and page.secByName[el .. ":element"]
		if not home then
			return
		end
		-- (a part of one state of the stage -- Raid's Status text -- picked from another: DUI.FollowStage puts the
		-- stage in its state, whose listener lays the Parts and the blocks again)
		local blk = key and home.blockOf and home.blockOf[key] or nil
		page.dPart = blk and key or nil
		page.dKeep, page.dFromStage = true, how == "stage" or nil
		if page.current ~= home then
			page:Select(home, true)
		else
			DUI.Follow(page, home)
		end
		page.dKeep, page.dFromStage = nil, nil
		if how ~= "row" and page.dPart then
			DUI.ShowBlock(page, home, blk)
		end
	end

	-- a layout tab by its name opened (/mello <words>, a jump): a frame's own tab at its top, a part's block
	-- (true: the name is one of the page's)
	function DUI.OpenTab(page, name, animate)
		local t = page.lay.tabOf[name]
		if not t then
			return false
		end
		if t.part then
			DUI.PickPart(page, t.el.key, t.part.key)
			return true
		end
		local sec = page.secByName[name]
		if sec and page.current ~= sec then
			page:Select(sec, animate)
			page.pager:ScrollTo(0, not animate)
		end
		return sec ~= nil
	end

	-- a row brought into view (RevealRow): the part whose block holds it is the picked one
	function DUI.RowPicked(page, sec, r)
		local at
		for i, job in ipairs(sec.allJobs or EMPTY) do
			if job == r then
				at = i
				break
			end
		end
		local blk = at and sec.blockAt and sec.blockAt[at]
		local t = page.lay.tabOf[sec.name]
		local key = blk and blk.key or nil
		if t and t.el and key ~= page.dPart then
			DUI.PickPart(page, t.el.key, key, "row")
		end
	end

	-- the tab's first element section with rows (the element's block has a
	-- head only then)
	function DUI.FirstOwn(t)
		for _, s in ipairs(t.sections) do
			if s.element and (#s.rows > 0 or #s.links > 0) then
				return s
			end
		end
		return nil
	end

	-- the rows a head's reset reaches, each with its tab and section: a
	-- part's own (not its element's); an element's own and its parts' (not
	-- the family's); the family's. fn(page, r, arg, t, s)
	function DUI.EachIn(page, job, fn, arg)
		local t = job.t
		if job.dhead == "element" then
			local el = t.el
			DUI.TabRows(page, page.lay.tabOf[el.key .. ":element"], false, fn, arg)
			for _, part in ipairs(el.parts or EMPTY) do
				DUI.TabRows(page, page.lay.tabOf[el.key .. ":" .. part.key], true, fn, arg)
			end
		else
			DUI.TabRows(page, t, job.dhead == "part", fn, arg)
		end
	end
	function DUI.TabRows(page, t, own, fn, arg)
		for _, s in ipairs(t and t.sections or EMPTY) do
			if not (own and s.element) then
				for _, r in ipairs(s.rows) do
					if not r.note then
						fn(page, r, arg, t, s)
					end
				end
			end
		end
	end

	-- a part head's place on the stage when it is moved there (the stage
	-- showing its element; never an indicator's: Q10): the stage's key
	function DUI.MovedPart(page, job)
		local t, stage = job.t, page.stage
		if job.dhead ~= "part" or not (stage and stage:IsShown() and page.elOfPick[stage.pick] == t.el.key) then
			return nil
		end
		local key = page.stageOfPart[t.el.key] and page.stageOfPart[t.el.key][t.part.key]
		return key and stage:PartMoved(key) and key or nil
	end

	-- the head's name in the lines: "Player's Name", "Player", "All frames"
	function DUI.Name(job)
		local t = job.t
		if job.dhead == "part" then
			return Owner(t.el.label) .. " " .. t.part.label
		end
		return (job.dhead == "family" and t.family or t.el).label
	end

	-- the writes a head's reset would make (writeList), counted; and its
	-- stage part when moved
	function DUI.Wants(page, job)
		Clear()
		DUI.EachIn(page, job, ResetRow)
		return #writeList / 2, DUI.MovedPart(page, job)
	end

	function DUI.Reset(page, job)
		local n, moved = DUI.Wants(page, job)
		local title, name = page.lay.def.title, DUI.Name(job)
		if n == 0 and not moved then
			MelloUI:Print(TEXT.blockNone, title, name)
		elseif n == 0 or Bulk() then
			if moved then
				page.stage:ResetPart(moved)
			end
			MelloUI:Print(TEXT.resetDone, title, name)
		end
		Clear()
		MelloUI:RefreshConfig()
	end

	function DUI.AskReset(page, job)
		local n, moved = DUI.Wants(page, job)
		local refused = n > 0 and FightRefuses()
		Clear()
		local name = DUI.Name(job)
		if n == 0 and not moved then
			MelloUI:Print(TEXT.blockNone, page.lay.def.title, name)
			return
		elseif refused then
			return
		end
		local changes = n > 0 and Settings(n) or nil
		if moved then
			changes = changes and (changes .. " and " .. TEXT.blockPlace) or TEXT.blockPlace
		end
		MelloUI:Confirm({
			text = MelloUI.Lang.F(TEXT.blockAsk, name, changes),
			accept = TEXT.resetAccept,
			cancel = TEXT.cancel,
			onAccept = function()
				DUI.Reset(page, job)
			end,
		})
	end

	DUI.ResetClick = Shared("OnClick on the designers' block resets", function(self)
		MelloUI:PlayUISound("tab")
		DUI.AskReset(self.melloPage, self.melloHead)
	end, "script")

	-- an element's own settings, by where they stand (its part, section and
	-- name): the binding; one the page's other elements share is not its own
	-- (made on the first need, kept on the page)
	function DUI.Own(page, el)
		page.dOwn = page.dOwn or {}
		local own = page.dOwn[el.key]
		if not own then
			own = {}
			page.dOwn[el.key] = own
			DUI.EachIn(page, { dhead = "element", t = { el = el } }, DUI.OwnRow, own)
		end
		return own
	end
	-- (a frame's Fade -- the Fader's Show, each element's own row since Q5 -- is
	-- when it fades, not how it looks: Copy from leaves it, so a Fade alone
	-- never makes two elements copy sources)
	function DUI.OwnRow(_, r, own, t, s)
		local b = r.b
		if b and b.kind == "option" and not r.shared and not (b.mod and b.mod.name == "Fader") then
			own[(t.part and t.part.key or "") .. "|" .. s.name .. "|" .. tostring(r.name)] = b
		end
	end

	-- Copy from…'s values on an element's head: the other elements that keep
	-- a setting where it keeps one of its own (none: no box)
	function DUI.CopyValues(page, el)
		local list = {}
		local own = DUI.Own(page, el)
		for _, other in ipairs(page.lay.def.elements or EMPTY) do
			if other ~= el then
				local theirs = DUI.Own(page, other)
				for where, b in pairs(own) do
					if theirs[where] and theirs[where] ~= b then
						list[#list + 1] = { value = other.key, label = other.label }
						break
					end
				end
			end
		end
		return list
	end

	-- the writes a copy from element `source` to `el` would make (writeList),
	-- counted
	function DUI.CopyWants(page, source, el)
		Clear()
		local theirs = DUI.Own(page, source)
		for where, to in pairs(DUI.Own(page, el)) do
			local from = theirs[where]
			if from and from ~= to then
				local v = Fit(to, ValueOf(from))
				if v ~= nil and v ~= ValueOf(to) then
					Want(to, v)
				end
			end
		end
		return #writeList / 2
	end

	function DUI.ElementOf(page, key)
		for _, el in ipairs(page.lay.def.elements or EMPTY) do
			if el.key == key then
				return el
			end
		end
		return nil
	end

	-- Copy from… asks first, naming both; nothing to copy, or a fight that
	-- would refuse it: the line at once
	function DUI.AskCopy(page, el, key)
		local source = DUI.ElementOf(page, key)
		if not source or source == el then
			return
		end
		local n = DUI.CopyWants(page, source, el)
		local refused = n > 0 and FightRefuses()
		Clear()
		local title = page.lay.def.title
		if n == 0 then
			MelloUI:Print(TEXT.copiedNone, title, el.label, source.label)
			return
		elseif refused then
			return
		end
		MelloUI:Confirm({
			text = MelloUI.Lang.F(TEXT.copyAsk, Owner(source.label), el.label, Settings(n)),
			accept = TEXT.copyAccept,
			cancel = TEXT.cancel,
			onAccept = function()
				local m = DUI.CopyWants(page, source, el)
				if m == 0 then
					MelloUI:Print(TEXT.copiedNone, title, el.label, source.label)
				elseif Bulk() then
					MelloUI:Print(TEXT.copied, title, Settings(m), source.label, el.label)
				end
				Clear()
				MelloUI:RefreshConfig()
			end,
		})
	end

	-- a head's Reset label: the count of what it would change, when any (not
	-- while writes are under way: a reset's or a question's)
	function DUI.Count(head)
		if #writeList > 0 then
			return
		end
		local n, moved = DUI.Wants(head.melloPage, head.melloHead)
		Clear()
		n = n + (moved and 1 or 0)
		local text = MelloUI.Lang.F(TEXT.resetBlock, head.melloName)
		if n > 0 then
			text = text .. " (" .. n .. ")"
		end
		if head:GetText() ~= text then
			head:SetText(text)
			DUI.FitReset(head)
		end
	end

	-- (the in-game test, 2026-11-04: in layout C's column a head's Reset, 160 wide, and Copy from, 150, cut its title
	-- to "Play") a head's Reset as wide as its words; beside a stage its Copy from narrower
	DUI.RESET_PAD, DUI.RESET_MIN, DUI.COPY_NARROW = 28, 90, 124
	function DUI.FitReset(b)
		local fs = b:GetFontString()
		local w = fs and Num(fs:GetStringWidth()) or 0
		b:SetWidth(math.max(DUI.RESET_MIN, math.ceil(w) + DUI.RESET_PAD))
	end

	-- (2.1.84, the look cleanup -- the user's pick A, 2026-11-24) a head is the strong line of its block: its title in
	-- gold at the large size, the block's one rule along its foot (the ink's on Oldschool's parchment, where the
	-- title is inked as every label: CONFIG.Paper); the sections under it are quiet labels (MakeHeading)
	DUI.RULE_ALPHA, DUI.RULE_INK = 0.8, 0.7
	function DUI.Strong(sec, row)
		local label = row.label
		if label then
			label:SetFontObject(W.FontObject("GameFontNormalLarge"))
			W.Paint(label, C.accent, "text")
		end
		DUI.Rule(sec, row)
	end
	function DUI.Rule(sec, row)
		local QI = KIT and not sec.cogFor and rawget(MelloUI, "QuestInk")
		local rule
		if QI and QI.INK then
			local ink = QI.INK.title
			rule = row:CreateTexture(nil, "ARTWORK")
			rule:SetColorTexture(ink[1], ink[2], ink[3], DUI.RULE_INK)
		else
			rule = Solid(row, "ARTWORK", C.accent, DUI.RULE_ALPHA)
		end
		rule:SetHeight(1)
		rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", SEC_INSET, 1)
		rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -SEC_INSET, 1)
		row.headRule = rule
	end

	-- (2.1.84; the user's pick A of the Quality of Life sketch, 2026-11-24) a block's head on a page of helpers (the
	-- page def's `blockBars`): the feature bar's own parts -- the helper's switch (its layout tab's `barRow`; none for
	-- a helper without one), its name and one line -- on the tab's panel, the block's rule along its foot. Off, the
	-- helper's rows follow their own gates and the head stays; asleep behind another switch, its line says which
	DUI.BAR_HEAD_H = 50
	function DUI.BarHead(sec, job)
		local page, t = sec.page, job.t
		local r = t.barRow
		local bar = CreateFrame("Frame", nil, sec)
		bar:SetHeight(DUI.BAR_HEAD_H)
		bar:SetPoint("TOPLEFT", sec, "TOPLEFT", SEC_INSET, -(sec.y + job.gap))
		bar:SetPoint("RIGHT", sec, "RIGHT", -SEC_INSET, 0)
		local function Bound()
			return r and (Current(page, r) or r.b) or nil
		end
		if r then
			CONFIG.BarParts(bar, function()
				local b = Bound()
				return b and ValueOf(b) and true or false
			end, function(value)
				local b = Bound()
				if b then
					Write(b, value and true or false)
				end
			end)
		else
			CONFIG.BarParts(bar)
		end
		local function Fill()
			CONFIG.FillBar(bar, page, Bound(), r, t.part)
		end
		Fill()
		sec.refreshers[#sec.refreshers + 1] = Fill
		DUI.Rule(sec, bar)
		job.row, job.barSwitch = bar, bar.switch
		Placed(sec, bar, job.gap + DUI.BAR_HEAD_H)
	end

	-- the head: a row's height, its title (and its line), the reset on the
	-- right and, on an element, Copy from… left of it
	function DUI.Head(sec, job)
		if job.barHead then
			DUI.BarHead(sec, job)
			return
		end
		local page, t, kind = sec.page, job.t, job.dhead
		local own = (kind == "family" and t.family) or t.el
		local T = MelloUI.Lang.T
		-- (2.1.84, the look cleanup: a part's head names the part alone -- its frame is the tab it stands on)
		local title = kind == "part" and T(t.part.label) or own.label
		-- (Q11: a locked part -- nothing to set yet -- says why under its name, and has no Reset part)
		local locked = kind == "part" and t.part.locked
		local line = (kind ~= "part" and own.line) or (type(locked) == "string" and locked) or nil
		-- (its line in the tooltip too: cut where the Copy from... and Reset begin -- the user's screenshot,
		-- 2026-10-16: the cast bar's line ran under them. Suggestion 1 point 7's sweep, 2026-11-04: in the column
		-- beside the stage an element's head has no room for it -- "Player  Yo..." -- so there only the tooltip has it)
		local shown = not (sec.beside and kind == "element") and line or nil
		local row = W.Row(sec, sec.y + job.gap, ROW_HEIGHT, title, shown, line, RowOpts(sec))
		DUI.Strong(sec, row)
		local reset
		if locked then
			job.row = row
			Placed(sec, row, job.gap + ROW_HEIGHT)
			return
		elseif kind == "part" then
			reset = W.Button(row, TEXT.resetPart, 110, SKIN, { onClick = DUI.ResetClick })
			PageTip(reset, TEXT.resetPart, TEXT.resetPartTip)
		else
			reset = W.Button(row, MelloUI.Lang.F(TEXT.resetBlock, own.label), 160, SKIN, { onClick = DUI.ResetClick })
			reset.melloName = own.label
			PageTip(reset, MelloUI.Lang.F(TEXT.resetBlock, own.label), MelloUI.Lang.F(TEXT.resetBlockTip, own.label,
				kind == "element" and TEXT.resetElWhat or ""))
			sec.refreshers[#sec.refreshers + 1] = function()
				DUI.Count(reset)
			end
		end
		DUI.FitReset(reset)
		reset:SetPoint("RIGHT", row, "RIGHT", -10, 0)
		reset.melloPage, reset.melloHead = page, job
		row.reset = reset
		local values = kind == "element" and DUI.CopyValues(page, own)
		if values and #values > 0 then
			local el = own
			local copy
			copy = W.Dropdown(row, sec.beside and DUI.COPY_NARROW or COPY_W, NoValue, function(value)
				DUI.AskCopy(page, el, value)
				copy:Refresh()
			end, values, { default = TEXT.copy, tooltip = MelloUI.Lang.F(TEXT.copyElTip, own.label) })
			copy:SetPoint("RIGHT", reset, "LEFT", -10, 0)
			row.copy = copy
		end
		W.ClipRow(row, row.copy or reset)
		job.row = row
		Placed(sec, row, job.gap + ROW_HEIGHT)
	end

	----------------------------------------------------------------------
	-- A part's own controls on the stage (shell-plan 4.4): a part's tab
	-- holds its part's Show (General, first), Size (Text for a text part,
	-- Layout for an icon; first) and Place (Layout, last) as rows -- the
	-- stage engine's specs (stage:PartSpec) in configurator rows. They set
	-- the part picked on the stage, which is the tab's own while it shows.
	----------------------------------------------------------------------

	-- the specs of tab `t` by section ({ [section] = { before, after },
	-- part = the stage's part }), nil for none: a part of a frame with a
	-- stage; a family's ("ind:", the indicators: their own list) only what its
	-- template gives -- its texts' sizes (1.2.4; the user, 2026-10-24: the
	-- indicators' time and stacks sized "on the stage itself")
	function DUI.Specs(t)
		local key, st = t.part and t.part.stage, t.el and t.el.stage
		local CP = MelloUI.ConfigPreview
		if not (key and type(st) == "table" and CP and CP.PartOf) then
			return nil
		end
		local part = CP.PartOf(st.kind, t.part.pick or st.pick, key)
		if not part then
			return nil
		end
		-- (2.1.84, one scroll: every part's block on show at once) `bound`: the stage's part these controls are for,
		-- whatever is picked there; a family's ("ind:") stay the picked one's
		local specs = { part = part, kind = st.kind, bound = key:sub(-1) ~= ":" and key or nil }
		-- (2.1.84, "List only": beside a stage the part's Show is its line's switch in the Parts list)
		if part.hide and not DUI.Beside(t) then
			DUI.AddSpec(specs, "General", "before", "show")
		end
		-- (2.1.52: `sizeRow` -- its size is a setting with a row of its own on this tab: no second slider for it)
		if part.size and not part.sizeRow then
			DUI.AddSpec(specs, part.text and "Text" or "Layout", "before", "size")
		end
		if part.drag ~= false and not part.locked then
			DUI.AddSpec(specs, "Layout", "after", "place")
		end
		-- (a part's texts in Text; a template's where it says -- the Indicators tab's first, right under the stage)
		for _, d in ipairs(type(part.texts) == "table" and part.texts or EMPTY) do
			DUI.AddSpec(specs, part.textsSection or "Text", "before", "text:" .. d.key)
		end
		return specs
	end
	function DUI.AddSpec(specs, section, where, which)
		local s = specs[section] or { before = {}, after = {} }
		specs[section] = s
		s[where][#s[where] + 1] = which
	end

	function DUI.SpecHeight(which)
		return (which == "size" or which:sub(1, 5) == "text:") and W.SLIDER_ROW_HEIGHT or ROW_HEIGHT
	end

	function DUI.QueueSpecs(sec, list, part, kind, bound)
		for _, which in ipairs(list) do
			Queue(sec, { dspec = which, part = part, kind = kind, key = bound }, ElementJob, DUI.SpecHeight(which))
		end
	end

	-- the engine's rows made as the configurator's (its plate, zebra and
	-- inset; the control at the right)
	DUI.SPEC_OPTS = { row = function(parent, y, label, which)
		return W.Row(parent, y, DUI.SpecHeight(which), label, nil, nil, RowOpts(parent))
	end }

	function DUI.Spec(sec, job)
		local page = sec.page
		local stage = (page.stages and job.kind and page.stages[job.kind]) or page.stage
		local opts = job.key and { row = DUI.SPEC_OPTS.row, key = job.key } or DUI.SPEC_OPTS
		local build = stage and stage:PartSpec(job.part, job.dspec, opts)
		local h = DUI.SpecHeight(job.dspec)
		if not build then
			Placed(sec, nil, h)
			return
		end
		local row = build(sec, sec.y)
		-- (its controls follow the part picked and its writes: the
		-- section's refresh, once a frame while it is on show)
		local controls = DUI.Controls({}, row:GetChildren())
		sec.refreshers[#sec.refreshers + 1] = function()
			for _, c in ipairs(controls) do
				c:Refresh()
			end
		end
		job.row = row
		Placed(sec, row, h)
	end
	-- a spec row's controls: its children with a Refresh
	function DUI.Controls(list, ...)
		for i = 1, select("#", ...) do
			local c = select(i, ...)
			if type(c.Refresh) == "function" then
				list[#list + 1] = c
			end
		end
		return list
	end

	-- the stage or the slot pinned under the view's top
	function DUI.Pin(page, scroll)
		local top = DUI.Top(page)
		if top then
			top:Stick(Num(scroll:GetVerticalScroll()) or 0)
		end
	end

	local function ElementItems(pl)
		local items = {}
		for _, el in ipairs(pl.def.elements or EMPTY) do
			local m = el.module and MelloUI.modules[el.module]
			items[#items + 1] = { key = el.key, label = el.label, tip = el.line,
				state = (m and not MelloUI:IsModuleEnabled(m.name)) and "off" or nil }
		end
		local fam = pl.def.family
		if type(fam) == "table" then
			items[#items + 1] = { key = fam.key, label = fam.label, tip = fam.line }
		end
		return items
	end

	-- the frames: the page's tabs (CONFIG.NewTab), each opening its frame's own tab (a family's: its tab), its line
	-- (el.line) its tooltip, dimmed while its module is off; the Parts line's quiet chips in one row (W.Chips' `row`;
	-- Oldschool: in ink on the parchment -- the user's pick 1 of oldschool_readable_sketch); then the stage and the slot
	function DUI.Chips(page)
		local pl = page.lay
		page.secByName = {}
		for _, sec in ipairs(page.sections) do
			page.secByName[sec.name] = sec
		end
		for _, item in ipairs(ElementItems(pl)) do
			local sec = page.secByName[item.key .. ":element"] or page.secByName[item.key]
			if sec then
				local label = W.Tr(item.label)
				local tab = CONFIG.NewTab(page, label, sec)
				tab.melloElement = item.key
				if item.tip then
					PageTip(tab, label, item.tip)
				end
				if item.state == "off" then
					tab:SetAlpha(DUI.OFF_ALPHA)
				end
			end
		end
		page.elChips = page.tabRow and page.tabRow.clip   -- (the Tutorial's pointer: the frames' row)
		-- (2.1.84, one scroll: beside a stage the Parts are a list in a panel under it, DUI.Lay -- the panel a frame
		-- under the list's texts, chips and switches, which stand on a holder over it)
		-- (over the page's rows -- under a stage across the page the strip is pinned and the rows scroll under it --
		-- and under the stage and the slot, DUI.MakeSlot's + 40; it takes the mouse so no row is clicked through it)
		page.partsBox = CreateFrame("Frame", nil, page)
		page.partsBox:SetFrameLevel(page:GetFrameLevel() + DUI.BOX_LEVEL)
		page.partsBox:EnableMouse(true)
		if not KIT then
			W.Panel(page.partsBox, PANEL_ON)
		else
			-- (Oldschool: a page lies on the painting's parchment, no panel -- the strip pinned under a stage across
			-- the page covers the rows that scroll under it with that parchment itself, where it lies: the picture's
			-- file and crop on the picture's own points, cut to the strip -- W.ScrollRow's paper band's way)
			local paper = shell.ground
			local file = paper and paper.GetTexture and paper:GetTexture()
			if file then
				local band = page.partsBox:CreateTexture(nil, "BACKGROUND")
				band:SetTexture(file)
				band:SetTexCoord(paper:GetTexCoord())
				band:SetVertexColor(paper:GetVertexColor())
				band:SetAllPoints(paper)
				page.partsBox:SetClipsChildren(true)
			end
		end
		page.partsBox:Hide()
		page.partsOver = CreateFrame("Frame", nil, page)
		page.partsOver:SetAllPoints(page)
		page.partsOver:SetFrameLevel(page:GetFrameLevel() + DUI.BOX_LEVEL + 2)
		-- (2.1.84: a page's own word for the line -- Quality of Life's "Jump to:" -- and the room it takes)
		page.partsLabel = Text(page.partsOver, "GameFontHighlight", pl.def.partsLabel or TEXT.parts)
		page.partsW = pl.def.partsLabel and math.max(PARTS_W, math.ceil(Num(page.partsLabel:GetStringWidth()) or 0) + 12)
			or PARTS_W
		page.showLabel = Text(page.partsOver, "GameFontHighlight", TEXT.listShow)
		page.showLabel:Hide()
		page.partSwitches, page.dShowKey = {}, {}
		-- (laid again at each refresh, not only read: a setting's switch comes and goes with its gate)
		page.refreshers[#page.refreshers + 1] = function()
			DUI.LaySwitches(page)
		end
		if KIT then
			CONFIG.InkOn(page.partsLabel, "title")   -- (1.2.4, stage 5: on the parchment, CONFIG.Paper)
			CONFIG.InkOn(page.showLabel, "title")
		end
		-- (1.2.4, Oldschool: the row's cut edges banded with the painting's own parchment -- the user's "b: parchment
		-- band", "The parchment itself")
		-- (one row over the page's width; a tab beside its stage wraps them in the left column, DUI.Lay's SetFlow)
		page.partChips = W.Chips(page, { width = page.width - PAD * 2 - page.partsW,
			ink = KIT and "box" or nil, row = true,
			paper = KIT and shell.ground or nil, onPick = function(_, key)
			-- (2.1.84, one scroll: its block on the frame's tab, brought under the view's top -- the one picked
			-- already too: back to its block from wherever the scroll went)
			if page.dEl then
				DUI.PickPart(page, page.dEl, key, "list")
			end
		end })
		page.partChips:SetFrameLevel(page:GetFrameLevel() + DUI.BOX_LEVEL + 2)
		page.partsHint = Text(page, "GameFontDisable", TEXT.pickPart)
		DUI.MakeStage(page, pl)
		DUI.MakeSlot(page, pl)
	end

	-- under the header (the frames: its tabs, CONFIG.LayTabs): the stage or the slot while one shows, then the Parts
	-- line -- its chips measured again, as the tabs are at every lay (a text size or a skin since); the y the sections
	-- start at
	-- (layout C: the stage or slot beside its rows -- its caption, then the Parts line, under it in the left column,
	-- anchored to it so they stay with it while it is pinned; the rows start at the top, page.besideY, and the left
	-- column's foot is page.leftBottom: the page is at least that tall)
	function DUI.Lay(page, y)
		local top = DUI.Top(page)
		local beside = top and page.beside and not (top.def and top.def.across)
		page.besideY, page.leftBottom = beside and y or nil, nil
		if top then
			top.y0, top.stuckY = y, nil
			top:Stick(window and window.scroll and Num(window.scroll:GetVerticalScroll()) or 0)
			if not beside then
				y = y + top:GetHeight() + DUI.HEAD_GAP
			end
		end
		-- (2.1.84, one scroll -- the user's pick A: "the chips become a list in the empty space, each part with its
		-- Show switch") beside a stage the Parts are a list: a line each (two columns past DUI.LIST_ROWS lines -- the
		-- nameplate's twelve -- so the pinned column never runs out of the view), a part's Show at its line's end
		page.dLaid, page.dStrip = true, nil
		local cols = beside and (page.partChips.count > DUI.LIST_ROWS and 2 or 1) or nil
		page.partChips:SetFlow(beside and (DUI.LEFT_W - DUI.LIST_PAD * 2)
			or (page.width - PAD * 2 - page.partsW - (top and DUI.LIST_PAD * 2 or 0)), beside, cols)
		page.partsLabel:ClearAllPoints()
		page.partChips:ClearAllPoints()
		page.partsHint:ClearAllPoints()
		page.partsBox:ClearAllPoints()
		page.showLabel:ClearAllPoints()
		page.dList = beside and true or nil
		if beside then
			-- (under the stage's caption, which wraps under the stage there; a slot has none)
			local cap = top.caption and top.opts and top.opts.captionBelow and top.caption
			local under, below = cap or top, cap and (Num(cap:GetStringHeight()) or 0) + 4 or 0
			local box = page.partsBox
			local boxH = DUI.LIST_HEAD + math.max(page.partChips:Height(), 22) + DUI.LIST_PAD
			box:SetPoint("TOPLEFT", under, "BOTTOMLEFT", 0, -(DUI.HEAD_GAP + 2))
			box:SetSize(DUI.LEFT_W, boxH)
			page.partsLabel:SetPoint("TOPLEFT", box, "TOPLEFT", DUI.LIST_PAD, -7)
			page.showLabel:SetPoint("TOPRIGHT", box, "TOPRIGHT", -DUI.LIST_PAD, -7)
			page.partChips:SetPoint("TOPLEFT", box, "TOPLEFT", DUI.LIST_PAD, -DUI.LIST_HEAD)
			page.partsHint:SetPoint("TOPLEFT", under, "BOTTOMLEFT", 2, -(DUI.HEAD_GAP + 4))
			page.leftBottom = y + top:GetHeight() + below + DUI.HEAD_GAP + 2 + boxH + 12
			DUI.LaySwitches(page)
			return y
		end
		if top then
			-- (2.1.84, one scroll under a stage across the page -- the bars': the Parts line a strip under the stage,
			-- pinned with it, so the part picked and the way to another stay in view while the blocks scroll under)
			local box = page.partsBox
			local h = math.max(page.partChips:Height(), 22) + DUI.STRIP_PAD * 2
			box:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
			box:SetSize(page.width - PAD * 2, h)
			page.partsLabel:SetPoint("TOPLEFT", box, "TOPLEFT", DUI.LIST_PAD, -(DUI.STRIP_PAD + 4))
			page.partChips:SetPoint("TOPLEFT", box, "TOPLEFT", DUI.LIST_PAD + page.partsW, -DUI.STRIP_PAD)
			page.partsHint:SetPoint("TOPLEFT", box, "TOPLEFT", DUI.LIST_PAD + page.partsW + 2, -(DUI.STRIP_PAD + 4))
			page.dStrip = h
			DUI.LaySwitches(page)
			return y - DUI.HEAD_GAP + page.dStrip + 8
		end
		page.partsLabel:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + 2, -(y + 4))
		page.partChips:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + page.partsW, -y)
		page.partsHint:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + page.partsW + 2, -(y + 4))
		DUI.LaySwitches(page)
		-- (2.1.84: a group of one helper has no "Jump to" line -- DUI.Follow's page.dNoParts -- and no room for one)
		if page.dNoParts then
			return y
		end
		return y + math.max(page.partChips:Height(), 22) + 12
	end

	-- what stays over the scroll's top while the page scrolls under it: a stage across the page and the Parts strip
	-- under it (beside its rows a stage covers none of them)
	DUI.STRIP_PAD = 7
	function DUI.Covered(page)
		local top = DUI.Top(page)
		if not top or page.besideY then
			return 0
		end
		return (Num(top:GetHeight()) or 0) + (page.dStrip or 0)
	end

	-- the list: its head's room (the Parts: and Show words), its margin, the lines one column holds
	DUI.LIST_HEAD, DUI.LIST_PAD, DUI.LIST_ROWS = 28, 10, 8

	-- the stage's part a list line's Show is for (page.dShowKey[i]), told as the lines are set: a part of the frame
	-- with a part on the stage that can be hidden there (the stage engine's own Show: stage:PartShown / ShowPart)
	-- (a line's entry: the stage's key -- a string -- or the row of the setting that hides the part, DUI.ShowRow)
	function DUI.ShowKeys(page, t, items)
		local keys = page.dShowKey
		for i = 1, math.max(page.dShowMost or 0, #items) do
			keys[i] = nil
		end
		page.dShowMost = #items
		if not DUI.Beside(t) then
			return
		end
		local st = t.el and t.el.stage
		local CP = MelloUI.ConfigPreview
		local staged = type(st) == "table" and st.kind and CP and CP.PartOf
		for i, item in ipairs(items) do
			local part = item.part
			local key = part and part.stage
			if staged and type(key) == "string" and key:sub(-1) ~= ":" and not part.locked then
				local def = CP.PartOf(st.kind, part.pick or st.pick, key)
				if def and def.hide then
					keys[i] = key
				end
			end
			if not keys[i] and part and not part.locked then
				local pt = page.lay.tabOf[t.el.key .. ":" .. part.key]
				keys[i] = pt and DUI.ShowRow(pt) or nil
			end
		end
	end

	-- a line's switch, made on its first need
	function DUI.ListSwitch(page, i)
		local sw = page.partSwitches[i]
		if not sw then
			sw = W.Switch(page.partsOver, function()
				local stage, key = DUI.StageOf(page, page.dEl), page.dShowKey[i]
				if type(key) == "table" then
					-- (the setting hides the part: shown while it is off)
					return not ValueOf(Current(page, key))
				end
				return not (stage and key and stage:PartShown(key) == false)
			end, function(v)
				local stage, key = DUI.StageOf(page, page.dEl), page.dShowKey[i]
				if type(key) == "table" then
					local b = Current(page, key)
					if b then
						Write(b, not v)
					end
				elseif stage and key then
					stage:ShowPart(key, v)
				end
			end)
			PageTip(sw, "", "")
			page.partSwitches[i] = sw
			page.dSwitchMost = math.max(page.dSwitchMost or 0, i)
		end
		return sw
	end

	-- the switches at their lines' ends (the list on show: beside a stage), the Show word over them while any is
	function DUI.LaySwitches(page)
		local chips, any = page.partChips, false
		local on = page.dList and chips:IsShown()
		for i = 1, math.max(page.dSwitchMost or 0, chips.count) do
			local b = chips.buttons[i]
			local key = page.dShowKey[i]
			-- (a setting's switch only while the setting is awake: its row's gate -- Unit Frames off, no switch)
			-- (a line whose one setting is asleep -- Hide PvP Badge under the painted unit frames -- is dimmed and
			-- its tooltip says what wakes it, as the part's tab said before the one scroll)
			local item = b and i <= chips.count and b.melloItem
			if on and item and item.bare and type(key) == "table" then
				local live, _, line = Gate(page, key)
				local asleep = not live or nil
				if item.asleep ~= asleep then
					item.asleep = asleep
					item.tip = asleep and line or nil
					chips:SetState(item.key, asleep and "locked" or nil)
				end
			end
			if on and i <= chips.count and key and b and (type(key) ~= "table" or CONFIG.JobLive(page, key)) then
				local sw = DUI.ListSwitch(page, i)
				sw:ClearAllPoints()
				sw:SetPoint("RIGHT", b, "LEFT", (b.melloColW or DUI.LEFT_W) - 4, 0)
				DUI.SwitchTip(page, sw, b.melloItem, key)
				sw:Show()
				sw:Refresh()
				any = true
			elseif page.partSwitches[i] then
				page.partSwitches[i]:Hide()
			end
		end
		page.showLabel:SetShown(any)
	end

	-- a line's switch says what it shows: the part; a setting's also what the setting says of itself and the other
	-- frames it is for ("also Target, Focus": the row's Shared mark)
	function DUI.SwitchTip(page, sw, item, key)
		local T = MelloUI.Lang.T
		local title = item and T(item.label) or ""
		local body = ""
		if type(key) == "table" then
			local shape = Current(page, key) or key.b
			body = Tip(page, key, shape) or ""
			if key.sharedWith then
				local names = {}
				for n, name in ipairs(key.sharedWith) do
					names[n] = T(name)
				end
				body = body .. (body ~= "" and "\n" or "") .. MelloUI.Lang.F("also %s", table.concat(names, ", "))
			end
		end
		sw.melloTipTitle, sw.melloTipBody = title, body
	end

	function DUI.RefreshSwitches(page)
		for i = 1, page.dSwitchMost or 0 do
			local sw = page.partSwitches[i]
			if sw and sw:IsShown() then
				sw:Refresh()
			end
		end
	end

	-- a section selected: the frames' tabs follow it -- its frame's the picked one while one of its parts is open too,
	-- a click on it then back to the frame's own (page:Select picked only the section's own tab); the Parts line is
	-- its element's
	function DUI.Follow(page, sec)
		local t = page.lay.tabOf[sec.name]
		if not t then
			return
		end
		local el = t.el and t.el.key or nil
		local pick = el or (t.family and t.family.key)
		-- (2.1.84, one scroll) the part picked on this frame's tab: kept by who picked it (DUI.PickPart, the stage's
		-- state: page.dKeep), let go by any other select -- the frame's own tab clicked, another frame's, a jump
		local had = page.dPart
		if not page.dKeep then
			page.dPart = nil
		end
		local own = el and page.stageKind and page.stages and page.stages[page.stageKind[el] or ""]
		local stage = own or page.stage
		local state = stage and stage.ctx and stage.ctx.state
		-- (a part of a state the stage has left -- its state chip clicked -- is let go; one picked from another
		-- state is kept: DUI.FollowStage puts the stage in its state)
		local blk = page.dPart and sec.blockOf and sec.blockOf[page.dPart]
		if page.dPart and (not blk or (page.dChipState and blk.state ~= nil and blk.state ~= state)) then
			page.dPart = nil
		end
		-- (the tab whose part the list, the slot and the stage follow: the picked part's layout tab, else the frame's)
		local tt = (el and page.dPart and page.lay.tabOf[el .. ":" .. page.dPart]) or t
		for _, tab in ipairs(page.tabs) do
			local on = tab.melloElement == pick
			tab:SetSelected(on)
			-- (a part picked: a click on its frame's tab lets it go, back at the tab's top)
			if on and (tab.section ~= sec or page.dPart) then
				tab:SetEnabled(true)
			end
		end
		page.dLaid = nil
		local relay = false
		if el ~= page.dEl then
			page.dEl = el
			local items = {}
			-- (2.1.84; the user, 2026-11-24, of the list's dimmed "Nothing to set yet" lines -- the cast bar's Icon, Spell
			-- text and Timer, the bars' Keybind text: "continue with 3, 4, 5, 6, 7") a part with nothing to set -- the
			-- layout's `locked` -- is left out of the list until it has settings; one whose line says where its
			-- settings are (`listed`: the minimap's Route trail and Objective marks) keeps its dimmed line. On the
			-- preview such a part still says its line when pointed at
			for _, part in ipairs(t.el and t.el.parts or EMPTY) do
				if (not part.state or part.state == state) and (not part.locked or part.listed) then
					items[#items + 1] = { key = part.key, label = part.label, tip = part.locked, part = part }
				end
			end
			DUI.ShowKeys(page, t, items)
			-- (a part with no block -- locked, or nothing of its own -- is a dimmed line, unless its Show is there:
			-- a part whose one setting is whether it shows)
			for i, item in ipairs(items) do
				local none = item.part.locked or not (sec.blockOf and sec.blockOf[item.key])
				item.state = (item.part.locked or (none and not page.dShowKey[i])) and "locked" or nil
				item.bare = none and not item.part.locked or nil   -- (DUI.LaySwitches: its Show its one setting)
			end
			page.partChips:SetItems(items)
			relay = true
			-- (2.1.84, a page with its own word for the line -- Quality of Life's "Jump to:": no line for a group of
			-- one helper, nothing to jump between)
			page.dNoParts = page.lay.def.partsLabel ~= nil and #items < 2 or nil
		end
		page.partChips:Select(tt.part and tt.part.key or nil)
		-- (2.1.84, the feature bar: the frame's feature off -- its parts sleep, no list of them)
		local parts = el ~= nil and page.partChips.count > 0 and CONFIG.BarState(page, sec) ~= false and not page.dNoParts
		page.partsLabel:SetShown(parts)
		page.partChips:SetShown(parts)
		page.partsHint:SetShown(el ~= nil and page.partChips.count == 0)
		DUI.FollowSlot(page, el, tt)
		DUI.FollowStage(page, el, tt)
		-- (the list's lines changed: its panel's height, its columns and its switches -- unless the stage or the slot
		-- coming or going laid the page already)
		if relay and not page.dLaid then
			page:LayTabs(true)
		end
		page.partsBox:SetShown(parts and (page.dList == true or page.dStrip ~= nil))
		DUI.LaySwitches(page)
		DUI.Outline(page, sec)
		if had and not page.dPart and not page.dKeep and page.pager:Current() == page then
			page.pager:ScrollTo(0)
		end
	end

	-- the stage follows the tab: shown for a frame with one (its pick, unless
	-- the stage shows one of this frame's already -- the party's style), the
	-- tab's part picked on it (not when the stage picked it)
	function DUI.FollowStage(page, el, t)
		local kind = el and page.stageKind and page.stageKind[el]
		local laid = false
		for k, other in pairs(page.stages or EMPTY) do
			if k ~= kind and other:IsShown() then
				other:Hide()
				laid = true
			end
		end
		if kind and page.stages[kind] then
			page.stage = page.stages[kind]
		end
		local stage = page.stage
		if not stage then
			if laid then
				page:LayTabs(true)
			end
			return
		end
		local pick = kind and page.stageEl[el]
		if pick then
			if page.elOfPick[stage.pick] ~= el then
				stage:SetPick(pick)
			end
			-- (a part shown only in a state -- the Status text -- opened: the stage in that state; its listener lays
			-- the Parts line and comes back here)
			-- (a part with `showIn` -- the nameplate's combo points, your target's -- is listed in every state and
			-- puts the stage in its own when opened; a chip picked while it is open is left as picked)
			local only = t.part and (t.part.state or (not page.dChipState and t.part.showIn))
			if only and stage.ctx.state ~= only then
				stage:SetState(only)
				if laid then
					page:LayTabs(true)
				end
				return
			end
			local key = t.part and page.stageOfPart[el][t.part.key]
			if key and not page.dFromStage and not key:match(":$") then
				page.dStaging = true
				stage:Select(key)
				page.dStaging = nil
			elseif not key and not page.dFromStage and stage.selected then
				-- (2026-10-20, the visual sweep: a part with nothing on the stage -- the Health bar -- lets its pick go)
				-- (2.1.84, one scroll: no part picked -- the frame's own tab clicked -- lets the stage's go too)
				page.dStaging = true
				stage:Select(nil)
				page.dStaging = nil
			end
		end
		local want = pick ~= nil
		if want ~= (stage:IsShown() and true or false) then
			stage:SetShown(want)
			laid = true
		end
		if laid then
			page:LayTabs(true)
		end
	end
end

function BuildElementPage(key, width)
	local pl = Lay.Get().pages[key]
	if not pl or pl.def.own then
		return nil
	end
	local page = NewPage(key, width)
	page.lay = pl
	page.dui = pl.designer and Lay.DesignerUI or nil
	page.entries, page.rowSec, page.rowY, page.relist = {}, {}, {}, {}
	page.fromWindows = pl.def.picker and pl.def.picker.from == "windows" or nil
	if pl.picks then
		local pick = pickOf[key]
		page.pick = (pick and pl.pickLabel[pick]) and pick or (pl.picks[1] and pl.picks[1].key)
		pickOf[key] = page.pick
		page.SetPick = SetPick
	end
	Header(page, pl)
	-- (2.1.84) the feature bar: made with a page that has a switch -- its own module's, or a tab's (the layout's bars)
	local anyBar = page.barModule ~= nil
	for _, t in ipairs(pl.tabs) do
		anyBar = anyBar or t.barRow ~= nil
	end
	if anyBar then
		CONFIG.MakeBar(page)
	end
	-- the header's controls dressed now (the dropdowns); the tabs dress
	-- themselves and every row is dressed as it is made
	W.Dress(page, SKIN)
	-- (layout C, Suggestion 1 point 1: a page with a tab beside its frame's stage -- DUI.Beside)
	if page.dui then
		for _, t in ipairs(pl.tabs) do
			if page.dui.Beside(t) then
				page.beside = true
				break
			end
		end
	end
	-- a layout tab's sections queued on `sec`; `own`: a part's own sections only (2.1.84, one scroll: its block on
	-- its frame's tab -- the frame's sections stand there once, in the frame's own block)
	local function QueueTab(sec, t, own)
		-- (a designer's part: its part's own controls on the stage --
		-- Show, Size, Place -- in its sections, around its rows)
		local specs = page.dui and page.dui.Specs(t)
		for _, s in ipairs(t.sections) do
			if not (own and s.element) then
				if page.dui then
					page.dui.QueueHead(sec, t, s)
				end
				local spec = specs and not s.element and specs[s.name]
				CONFIG.Cogs(s)
				local made = 0
				for _, r in ipairs(s.rows) do
					if CONFIG.RowMade(page, t, r) then
						made = made + 1
					end
				end
				if made > 0 or #s.links > 0 or spec then
					s.gap = (s == t.firstSection or (own and s == t.sections[1])) and 0 or SECTION_GAP
					Queue(sec, s, ElementJob, s.gap + CONFIG.HeadingH(s))
					if spec then
						page.dui.QueueSpecs(sec, spec.before, specs.part, specs.kind, specs.bound)
					end
					for _, r in ipairs(s.rows) do
						-- (1.2.4: a sub-setting stands behind its switch's cog, CONFIG.Cog)
						-- (2.1.84: a setting that is its part's Show in the Parts list is no row, DUI.Made)
						-- (2.1.84: the tab's own switch stands in its bar, CONFIG.RowMade; the sub-settings that
						-- hung behind its cog are rows of the tab)
						if (not r.cogParent or r.cogParent.bar) and CONFIG.RowMade(page, t, r) then
							Queue(sec, r, ElementJob, RowH(r, sec))
							-- (the tab a jump to it opens, and its place there: the first it stands on)
							if not page.rowSec[r] then
								page.rowSec[r], page.rowY[r] = sec, sec.jobY[#sec.jobs]
							end
						end
					end
					-- (point 5: its links one line of chips at its end, CONFIG.MakeLinks)
					if #s.links > 0 then
						s.linkLine = s.linkLine or { isLinks = true, links = s.links }
						Queue(sec, s.linkLine, ElementJob, ROW_HEIGHT)
					end
					if spec then
						page.dui.QueueSpecs(sec, spec.after, specs.part, specs.kind, specs.bound)
					end
				end
			end
		end
	end
	for _, t in ipairs(pl.tabs) do
		-- (2.1.84, one scroll: a part's tab is no tab of the page -- its block is queued with its frame's, below)
		if not (page.dui and page.dui.HomeOf(pl, t)) then
			local sec = NewSection(page, t.name)
			sec.hasNew = t.new
			-- (2.1.84: a part's block stands on its frame's tab -- a New row in one of them tags that tab, as its own would)
			if page.dui and not sec.hasNew then
				for _, pt in ipairs(pl.tabs) do
					if pt.new and page.dui.HomeOf(pl, pt) == t then
						sec.hasNew = true
						break
					end
				end
			end
			-- (1.2.4: its rows two to a line, CONFIG.Half; layout C: a tab beside its stage one to a line in the
			-- column right of it, made at that width)
			sec.beside = page.beside and page.dui.Beside(t) or nil
			sec.columns = not sec.beside
			if sec.beside then
				sec:SetWidth(page.dui.RightW(page))
			end
			QueueTab(sec, t)
			if page.dui then
				page.dui.QueueBlocks(page, sec, t, QueueTab)
			end
			CONFIG.KeepPlaces(sec)
			if not sec.jobs then
				-- (a tab with nothing on it: its line, as a module with no options had)
				local fs = Text(sec, "GameFontDisable", TEXT.nothing)
				fs:SetPoint("TOPLEFT", 14, -(SEC_INSET + 8))
				sec.y = SEC_INSET + 30
			end
		end
	end
	if #page.sections == 0 then
		local sec = NewSection(page, pl.def.title)
		local fs = Text(sec, "GameFontDisable", TEXT.nothing)
		fs:SetPoint("TOPLEFT", 14, -(SEC_INSET + 8))
		sec.y = SEC_INSET + 30
	end
	page:Finish()
	return page
end

-- The page named, on show: the page on show already (true), or put on show
-- (made on its first open) as its side-list entry does
function ShowPage(name)
	local page = pages[name]
	if page and window.pager:Current() == page then
		return page, true
	end
	SelectPage(name)
	return pages[name], false
end

-- A row brought into view: its tab opened, the page scrolled so the row sits
-- under the top of the view (a glide on a page already on show, else at
-- once: the page's own fade is the motion), the row made when the page has
-- not made it yet (that one row, out of the pages' turn), and lit
function RevealRow(page, r, onShow)
	-- (1.2.4, pick B: a sub-setting behind its switch's cog -- the switch brought into view, its panel opened while
	-- the switch is on)
	-- (2.1.84: a tab's own switch has no row -- its tab, the bar's switch lit)
	if r.bar then
		CONFIG.RevealBar(page, r, onShow)
		return
	end
	local owner = r.cogParent
	if owner and not owner.bar then
		RevealRow(page, owner, onShow)
		local sec = page.rowSec and page.rowSec[owner]
		local e = sec and sec.built and sec.built[owner]
		if e and e.cog and e.cog:IsShown() then
			local fly = window.cogFly
			if not (fly and fly:IsShown() and fly.entry == e) then
				e.cog:Click()
			end
			local made = e.cogSec and e.cogSec.built[r]
			W.Flash(made and made.row)
		end
		return
	end
	local sec, y = page.rowSec and page.rowSec[r], page.rowY and page.rowY[r]
	if not sec then
		-- (2.1.84: a setting that is its part's Show in a designer's Parts list has no row -- its switch lit)
		if page.dui and r.asShow then
			page.dui.RevealShow(page, r)
		end
		return
	end
	-- (1.2.4: the row made and its tab laid first -- the rows over it close up round the hidden ones, CONFIG.Reflow --
	-- so the page glides to where the row stands, and nothing moves under the glide)
	if sec.jobs and not (sec.built and sec.built[r]) then
		MakeRows(sec, y + 1, nil, y)
	end
	CONFIG.Reflow(sec)
	y = page.rowY[r] or y
	page:RevealAt(sec, y, not onShow, onShow)
	-- (2.1.84, a designer's one scroll: the part whose block holds the row is the picked one)
	if page.dui and sec.blocks then
		page.dui.RowPicked(page, sec, r)
	end
	-- (the copy on the section shown: a designer's element row is made on each of its tabs)
	local e = sec.built and sec.built[r]
	-- (1.2.4, pick B: a row whose switch is off is not shown -- the switch that wakes it is brought up instead, as a
	-- click on a sleeping row did; once, never round a loop)
	if e and not CONFIG.JobLive(page, r) and not CONFIG.revealing then
		local _, _, _, id, pick = Gate(page, r)
		if not id then
			-- (a row that needs another setting's choice, not a switch: that setting brought up)
			local b = Current(page, r) or r.b
			local w = (b and r.whenFor and r.whenFor[b.id]) or r.when
			id = w and w.b and w.b.id or nil
		end
		if id then
			CONFIG.revealing = true
			local ok, err = pcall(JumpTo, id, pick)
			CONFIG.revealing = nil
			if not ok then
				geterrorhandler()(err)
			end
			return
		end
	end
	W.Flash(e and e.row)
end

-- A jump to a setting's one place (a link row's button, a sleeping row's
-- cover, Home's Change…, a search result): its page, the pick it needs
-- (`pick`, else the one shown when it has it there, else its first), its tab,
-- the row lit. "!page:<key>": that page's header switch.
function JumpTo(id, pick)
	if type(id) ~= "string" or not window then
		return
	end
	local header = id:match("^!page:(.+)$")
	if header then
		local page, onShow = ShowPage(header)
		if page then
			CONFIG.RevealPageBar(page, onShow)
		end
		NavFollow(true)
		return
	end
	local place = Lay.Get().place[id]
	if not place then
		return
	end
	local page, onShow = ShowPage(place.r.page)
	if not page then
		return
	end
	if page.SetPick then
		local want = pick or (place.pickSet and not place.pickSet[page.pick] and place.picks[1]) or nil
		if want then
			page:SetPick(want)
		end
	end
	RevealRow(page, place.r, onShow)
	NavFollow(true)
end

-- The page on show brought in line once a frame however many settings
-- changed in it (a slider dragged through 30 steps, a Batch of 40 keys);
-- every built page is stale until its next refresh (a hidden one: its next
-- show's). Nothing runs while nothing changes.
local asked = false
local PageRefresh = Shared("the configurator's page refresh (once a frame)", function()
	asked = false
	local page = window and currentPage and pages[currentPage]
	if page and page.stale and window:IsShown() and window.pager:Current() == page then
		page:Refresh()
	end
	-- (2.1.84: the side list's marks follow a switch flipped on a page)
	if window and window.marksStale and window:IsShown() then
		CONFIG.RailMarks()
	end
end)
function AskPageRefresh()
	for _, set in pairs(pagesBy) do
		for _, page in pairs(set) do
			page.stale = true
		end
	end
	if asked or not (window and window:IsShown()) then
		return
	end
	local K = MelloUI.Kit
	if K and K.NextFrame then
		asked = true
		K:NextFrame("Config page refresh", PageRefresh)
	else
		PageRefresh()
	end
end

-- 'palette': the lists made again that a palette renames in place (the Kit
-- Colours: the row's `relist`), on every built page
function RelistPages()
	for _, set in pairs(pagesBy) do
		for _, page in pairs(set) do
			for _, dd in ipairs(page.relist or EMPTY) do
				dd:Refresh(true)
			end
		end
	end
end
end   -- (the element pages block)

--------------------------------------------------------------------------------
-- Home page (the approved sketch of 2026-09-24): the header with the whole
-- logo and the Tutorial button; one section in two columns -- What's new on
-- the left (this version's changes, the older ones behind Earlier versions),
-- Your setup on the right (the profile, the palette, Kit Colours, the
-- screen, MelloUI's state, the installer) -- and Help under both, full
-- width. The palette and the Kit Colours show as values with Change…, a jump
-- to their one place on the Look page (0.15.0: every option in one place).
-- The header and both cards are made in the click frame; Help is one job
-- for the worker from the next frame on, its height planned so the page does
-- not jump.
--------------------------------------------------------------------------------

-- (what the rest of the file uses of it; the block keeps its helpers to
-- itself: the file is near Lua's limit of 200 locals in one function)
local BuildHomePage, ConfirmLoadProfile, FillProfileNames, InstallClick, HomeNew, HomeSearch, HomePart
do
local HOME_GAP = 10       -- between the two cards, and above Help
local CARD_PAD = 12       -- a card's texts inside its box
local CARD_ROW = 30       -- a Your setup row
local SETUP_VALUE = 100   -- where a Your setup row's value starts
local CHANGE_W = 70       -- Your setup's Change… (its text and the plate's sides)
local CARD_HEAD = SEC_INSET + ROW_HEIGHT - 6 + 8   -- a card's texts start under its heading
local TUTORIAL_W = 110
local HELP_NOTE_H = 50    -- Help's note and thanks, planned (two lines, one line 8 under them) until made
-- Earlier versions: true (the safe path) makes the older versions through
-- the worker, a version a job within its 2.5 ms a frame, the button saying
-- "Loading…" until the page's height is laid once after the last; false
-- makes them all in the click frame (the first choice once an in-game
-- measure shows that frame keeps within 5 ms)
local EARLIER_BY_WORKER = true

-- the texts Home's controls say (in-game words: no tool or other addon named)
local HOME_TIPS = {
	tutorial = "A short tour of this window: where every feature lives, step by step, on the game's help tips. Also /mello tutorial.",
	profile = "Choose a profile to load it: every setting of every module. It asks first. The Profiles page saves, shares and deletes them.",
	palette = "The colours of MelloUI's own windows and, with the painted kit reskin, of all its art. Chosen on the Look page: Change… takes you there.",
	change = "The colours of the painted art: frames, headers, rows, buttons, slots and bars. Chosen on the Look page: Change… takes you there.",
	frameset = "The painted frames of the unit frames, cast bars, Personal Display, nameplates and chat: Gilded Stone, Forged Iron or Carved Wood. Chosen on the Oldschool page: Change… takes you there.",
	fit = "Mello's Edit Mode layout was fitted to another screen size or UI scale, or by an older MelloUI. The installer fits it to this one, and you can go back right after.",
	install = "The installer: a setup for the whole interface in a few steps, fitted to this screen. Closes this window while it runs.",
	revert = "Back to how MelloUI was before the installer ran (the 'Before install' profile): your settings, and Edit Mode's layouts if the installer changed them. Asks first.",
}
local HELP_NOTE = "The game keeps your settings; /mello status shows where they came from. The voice pack, MelloUI_VoicePack, replaces the old pack: a separate download in two parts from the 0.15.0 release (the Voice pack link above). Unzip both into the AddOns folder, where they make one MelloUI_VoicePack folder."
-- (1.2.4) the thanks under it: EllesmereUI's author let MelloUI use some of its design (the configurator's shell)
local HELP_CREDIT = "Parts of this window's design come from EllesmereUI, used with its author's kind permission. "
	.. "The maps of Forever's own dungeons are by Santiago Reyes (Atlas de Azeroth: Forever), used with his kind "
	.. "permission. Thank you both!"

-- This frame's rows counted as spent: a page's first open whose own parts
-- are this frame's work (Home's header and cards), so the worker starts on
-- its jobs the next frame, never in the click frame
local function RowsDoneThisFrame()
	W.RowBudget.Spent(BUILD_BUDGET)
end

-- Your setup's voice pack row: MelloUI_VoicePack, else an old pack it
-- replaces (still played while it is the only one), else none
local function VoicePackText()
	if C_AddOns and C_AddOns.IsAddOnLoaded then
		for i, name in ipairs({ "MelloUI_VoicePack", "MelloUI_VoiceOverData", "AI_VoiceOverData_Forever", "AI_VoiceOverData_Vanilla" }) do
			local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
			if ok and loaded then
				return MelloUI.Lang.T(i == 1 and "installed" or "old pack: the new one is under Help")
			end
		end
	end
	return MelloUI.Lang.T("not installed (the link is under Help)")
end

-- how many of the modules with a page of their own are on
local function ModulesOn()
	local on, total = 0, 0
	for name, module in MelloUI:IterateModules() do
		if not module.hidden then
			total = total + 1
			if MelloUI:IsModuleEnabled(name) then
				on = on + 1
			end
		end
	end
	return on, total
end

-- the Kit Colours look in use, by its label (the Look page's choice)
local function KitColoursLabel()
	local K = MelloUI.Kit
	if not (K and K.BorderValue and type(K.colourLooks) == "table") then
		return "-"
	end
	local value = K:BorderValue("colours")
	-- (the choice the kit draws: a Bronze kept from Ember is, under another
	-- palette, that palette's own kit)
	local look = K.ColourLookShown and K:ColourLookShown()
	if not look then
		for _, l in ipairs(K.colourLooks) do
			if l.value == value then
				look = l
				break
			end
		end
	end
	return look and (look.label or tostring(look.value)) or tostring(value)
end

-- (2.1.58) the Oldschool frame set in use, by its label (Gilded Stone ...); nil without MelloUI_Oldschool's sets
function CONFIG.FrameSetName()
	local K = MelloUI.Kit
	local Sets = K and rawget(K, "Sets")
	if not (type(Sets) == "table" and type(Sets.LOOKS) == "table" and K.BorderValue) then
		return nil
	end
	local value = K:BorderValue("frameset")
	for _, l in ipairs(Sets.LOOKS) do
		if l.value == value then
			return W.Tr(l.label)
		end
	end
	return nil
end

-- "3440 × 1440 (21:9)": Core's one formatter (MelloUI:ScreenText, shared
-- with the installer; made again only when the size changes), "-" while the
-- client does not say
local function ScreenText()
	return (MelloUI:ScreenText()) or "-"
end

-- Fit to this screen is offered when Mello's layout went in fitted to a size
-- (UI units, UIModifications.layoutFitFor, written by the installer) the
-- screen no longer has: another resolution or UI scale; or fitted by an
-- older model (layoutFitRev short of LayoutFit.FIT_REV: 0.14.0's shorter
-- Services row)
local function FitDue()
	local db = MelloUI:GetModuleDB("UIModifications")
	local fitFor = db and db.layoutFitFor
	if type(fitFor) ~= "string" then
		return false
	end
	local rev = MelloUI.LayoutFit and MelloUI.LayoutFit.FIT_REV
	if rev and db.layoutFitRev ~= rev then
		return true
	end
	local ok, w, h = pcall(UIParent.GetSize, UIParent)
	w, h = ok and Num(w) or nil, ok and Num(h) or nil
	if not (w and h) then
		return false
	end
	return string.format("%.1fx%.1f", w, h) ~= fitFor
end

-- the installer's restore point ('Before install') and the answer it is
-- still owed, if any
local function InstallerState()
	local db = MelloUI.db
	local rp = db and db.installer
	if type(rp) ~= "table" or type(rp.before) ~= "table" then
		return nil, nil
	end
	return rp, type(rp.pending) == "table" and rp.pending or nil
end

-- Loading a profile by a click asks first (user, 2026-09-25): ONE confirmation
-- for Home's Profile dropdown and the Profiles page's Load button, in
-- MelloUI's own dialog (MelloUI:Confirm, Modules/KitWindow.lua; the game's
-- popups run the game's popup and gamepad code in MelloUI's execution, the
-- Gamepad UI freeze of 0.15.0). Accepted, it does what Load always did. The
-- typed /mello profile load stays without a question.
-- (2.1.0, pr-03; the user picked "Profile fit on load") A profile loaded whose
-- places were made for another screen size or shape, or that does not say
-- (MelloUI:ProfileFitDue), then offers the installer's own Fit to this screen
-- (MelloUI:OpenInstaller("fit"): its Screen step, Review, Keep or go back),
-- once, right after that load, whichever way it was loaded (the typed one
-- too); a load made for this screen asks nothing, and nothing is asked
-- while the installer is busy (its window open, a countdown running). (A
-- CONFIG function: the slash command's load reads it, no local of the file's.)
-- (2.1.0, el-15; the user: "Loading Profiles ... does not work, the action bars arent placed where they should be, same
-- thing with the exp bar, bag bar and micro bar") The action bars, the experience bar, the bags and the micro menu are
-- the game's Edit Mode systems: a profile places them only through MelloUI's Edit Mode layout, which the same Fit puts
-- in, fitted to this screen, and makes active (the installer's Install; Keep reloads). So the load offers it also when
-- the profile was made for this screen but Mello's layout for this screen is not the active Edit Mode layout (a
-- profile made here never asked: nothing moved). Never for "Everything Off" (MelloUI.FRESH_PROFILE).
local function FitAccepted()
	local was = window ~= nil and window:IsShown()
	MelloUI:OpenInstaller("fit")
	CONFIG.Away(rawget(_G, "MelloUIInstallerFrame"), was)
end
function CONFIG.OfferProfileFit(name)
	local I = MelloUI.Installer
	if type(MelloUI.OpenInstaller) ~= "function" or (type(I) == "table" and I.Busy and I:Busy()) then
		return
	end
	local due, made = MelloUI:ProfileFitDue()
	-- (2.1.46: a profile that carries its Edit Mode layout put it in with the load -- no question about Mello's)
	local um = MelloUI:GetModuleDB("UIModifications")
	local layoutDue = not due and name ~= MelloUI.FRESH_PROFILE and not (type(um) == "table" and um.emKind)
		and MelloUI.MelloLayoutActive and MelloUI:MelloLayoutActive() == false
	if not (due or layoutDue) then
		return
	end
	-- (2.1.46; the user's report of 2026-11-12, a profile loaded on an alt: its bars on the alt's own Edit Mode
	-- layout, which the game keeps per character) the account holds MelloUI's layout for this screen already (another
	-- character put it in): made active on this one, nothing fitted or saved -- the installer's alt answer
	local have
	if layoutDue and MelloUI.EditModeState then
		local ok, state = pcall(MelloUI.EditModeState, MelloUI)
		have = ok and type(state) == "table" and state.hadMello and state.name or nil
	end
	MelloUI:Confirm({
		text = have and "This profile's action bars, experience bar, bags and micro menu follow MelloUI's Edit Mode layout, which this character does not use yet. Use it on this character too?"
			or layoutDue and "This profile places the action bars, the experience bar, the bags and the micro menu through MelloUI's Edit Mode layout, which is not the active one. Put it in, fitted to this screen? The installer does it, and you can go back right after."
			or made and "This profile was made on a screen of another size or shape. Fit its layout to this screen? The installer fits it, and you can go back right after."
			or "This profile does not say which screen it was made on. Fit its layout to this screen? The installer fits it, and you can go back right after.",
		accept = have and "Use it" or "Fit to this screen",
		cancel = "Not now",
		onAccept = have and function()
			MelloUI:ActivateEditModeLayout(have)
		end or FitAccepted,
	})
end
local function LoadAccepted(name)
	if MelloUI:LoadProfile(name) then
		local use = MelloUI.CharacterProfile and MelloUI:CharacterProfile()
		if use and use ~= name then
			-- (2.1.46: another character's profile -- this one's own copy of it)
			MelloUI:Print("Profile '%s' loaded as this character's own copy, '%s'.", name, use)
		else
			MelloUI:Print("Profile '%s' loaded.", name)
		end
		CONFIG.OfferProfileFit(name)
	end
	MelloUI:RefreshConfig()
end
function ConfirmLoadProfile(name)
	if type(name) ~= "string" or name == "" then
		return
	end
	-- (2.1.46: the settings in use are this character's profile, saved as it goes; its own profile again goes back
	-- to how it was last saved)
	local mine = MelloUI.CharacterProfile and MelloUI:CharacterProfile()
	MelloUI:Confirm({
		text = name == mine and MelloUI.Lang.F("Go back to '%s' as it was last saved? The changes since are dropped.", name)
			or mine and MelloUI.Lang.F("Load the profile '%s' on this character? Your current setup stays saved in '%s'.", name, mine)
			or MelloUI.Lang.F("Load the profile '%s'? Your current settings are replaced; save them as a profile first to keep them.", name),
		accept = "Load",
		cancel = "Cancel",
		onAccept = function()
			LoadAccepted(name)
		end,
	})
end

-- Your setup's Revert: back to the installer's restore point. An answer the
-- installer is still owed (its countdown, or an install it could not finish)
-- is the installer's own: its window opens on the Keep page. Otherwise the
-- revert runs AS an owed answer, so the installer's own guard covers it:
-- should nothing put the settings back, the answer stays owed and failed
-- (Keep and a new Install refused, Revert only), and a half state never
-- becomes the next install's restore point. A refusal before anything was
-- touched (combat, Edit Mode open) leaves no answer owed.
local function OpenInstallerFor(from)
	if MelloUI.OpenInstaller then
		local was = window ~= nil and window:IsShown()
		MelloUI:OpenInstaller(from)
		CONFIG.Away(rawget(_G, "MelloUIInstallerFrame"), was)   -- (closed: back on the page it was opened from)
	end
end
local function RevertAccepted()
	local I = MelloUI.Installer
	local rp, pending = InstallerState()
	if not (rp and type(I) == "table" and type(I.Revert) == "function") then
		return
	end
	if pending then
		OpenInstallerFor("revert")
		return
	end
	-- (whether the game has read the installed start-up values since, as the
	-- engine keeps it: a /reload or a restart after the install, so a revert
	-- that changes them owes a reload; an install and revert in one session
	-- owe none)
	local reloadedSince = (rp.reloadedSince or not I.BeforeSession or I:BeforeSession(rp)) and true or false
	local owed = { option = rp.option, needsReload = false, reloadedSince = reloadedSince }
	rp.pending = owed
	local ok, reverted, why, reloadOwed = pcall(I.Revert, I, "button")
	if ok and reverted then
		if reloadOwed then
			-- (the installer window's own line; its Reload button is not on
			-- this path, so the line says it)
			local IW = MelloUI.InstallerWindow
			local line = IW and IW.TEXT and IW.TEXT.revertedReload
			MelloUI:Print((type(line) == "string" and line or "Reload to finish: the names above characters still use the installed font.") .. " (/reload)")
		end
		MelloUI:RefreshConfig()
		return
	end
	local failed = I.TEXT and I.TEXT.revertFailed
	if ok and why ~= failed and not owed.failed then
		-- refused before anything was put back (in a fight: this button's
		-- own line, not the countdown's pause)
		if rp.pending == owed then
			rp.pending = nil
		end
		if I.TEXT and why == I.TEXT.pausedCombat then
			why = I.TEXT.revertCombat or why
		end
		if type(why) == "string" then
			MelloUI:Print(why)
		end
		MelloUI:RefreshConfig()
		return
	end
	if not ok then
		geterrorhandler()(reverted)
	end
	owed.failed, owed.revertFailed = true, true
	MelloUI:RefreshConfig()
	OpenInstallerFor("revert")
end
local function ConfirmRevert()
	local rp, pending = InstallerState()
	if not rp then
		return
	end
	if pending then
		OpenInstallerFor("revert")
		return
	end
	MelloUI:Confirm({
		text = "Go back to how MelloUI was before the installer ran ('Before install')? Your settings return to what they were then, and Edit Mode's layouts too if the installer changed them.",
		accept = "Go back",
		cancel = "Cancel",
		onAccept = RevertAccepted,
	})
end

-- the profiles' names, sorted, into `out` (emptied first)
function FillProfileNames(out)
	for i = #out, 1, -1 do
		out[i] = nil
	end
	for name in pairs(MelloUI:Profiles()) do
		out[#out + 1] = name
	end
	table.sort(out)
	return out
end

-- The handlers Home shares: one function each, reading what they need from
-- the control they run on (`melloTipTitle`, `melloTipBody`, `melloPage`)
local HomeTipEnter = Shared("OnEnter on the configurator's Home controls", function(self)
	W.ShowTooltip(self, self.melloTipTitle or "", self.melloTipBody)
end, "script")
local function HomeTip(control, title, body)
	control.melloTipTitle, control.melloTipBody = title, body
	Perf.HookScript(control, "OnEnter", HomeTipEnter)
	Perf.HookScript(control, "OnLeave", W.TipLeave)
end
local TutorialClick = Shared("OnClick on the configurator's Tutorial", function()
	MelloUI:PlayUISound("page")
	if MelloUI.Tutorial then
		MelloUI.Tutorial:Start()
	end
end, "script")
-- Your setup's Change… by the palette and the Kit Colours: to their one
-- place, Look > General (the row lit; 0.15.0, the button's `melloJump`)
local ChangeClick = Shared("OnClick on the configurator's Change…", function(self)
	MelloUI:PlayUISound("page")
	JumpTo(self.melloJump)
end, "script")
-- Install... and Install again: the installer (Core/InstallerWindow.lua),
-- which closes this window
InstallClick = Shared("OnClick on the configurator's Install", function()
	OpenInstallerFor("configurator")
end, "script")
-- Fit to this screen: the installer, whose Screen step fits Mello's layout
-- to this screen through its engine (the store's places too), with its keep
-- or go back
local FitClick = Shared("OnClick on the configurator's Fit to this screen", function()
	OpenInstallerFor("fit")
end, "script")
local RevertClick = Shared("OnClick on the configurator's Revert", function()
	ConfirmRevert()
end, "script")
local function ProfileGet()
	return MelloUI.db and MelloUI.db.activeProfile or nil
end
local function ProfileSet(name)
	ConfirmLoadProfile(name)
end
local PROFILE_DD = { default = "None loaded", tooltip = HOME_TIPS.profile }
-- Home's own options (Your setup's controls), each with the update it came
-- with in `new`: the side list's Home entry is tagged New while one of them
-- is new (HomeNew; a new control of Home's goes in this list)
local HOME_OPTIONS = { PROFILE_DD }
function HomeNew()
	for _, o in ipairs(HOME_OPTIONS) do
		if o.new ~= nil and MelloUI:IsNew(o.new) then
			return true
		end
	end
	return false
end
-- What's new's first line while New tags show: the tag itself, and where to
-- look for it (in-game words)
local NEW_LINE = "Look for this tag on the side list, the tabs and the options: it marks everything this update added."

-- a Home card: the widgets' content panel (W.Panel, 0.15.0: a flat inner
-- panel in a 1 px edge on the calm ground, in both looks)
local function HomeCard(sec, width)
	-- (1.2.4, stage 5: on the kit-look parchment a card is no panel, its texts ink -- CONFIG.PaperCard)
	local card = KIT and CreateFrame("Frame", nil, sec) or W.Panel(sec)
	card:SetWidth(width)
	card.w = width
	return card
end

-- a card's heading: the section heading of the own windows (W.Header: the
-- title in gold and a hairline, in both looks)
local CARD_HEADER = { inset = SEC_INSET, x = 2 }
local function CardHeading(card, text)
	local head = W.Header(card, SEC_INSET, text, CARD_HEADER)
	card.heading = head
	return head
end
-- (2.1.84: the Profiles page is cards too -- Home's own, handed on: its block is another)
CONFIG.CARD = { PAD = CARD_PAD, HEAD = CARD_HEAD, GAP = HOME_GAP, Make = HomeCard, Heading = CardHeading }

-- (2.1.84) a What's new line's target as words: where it leads ("Nameplates > Friendly NPCs > Health bar"); nil: no
-- such place in this setup
function CONFIG.NewsWhere(go)
	if type(go) ~= "string" then
		return nil
	end
	local T = MelloUI.Lang.T
	local key, t
	if go:sub(1, 1) == "=" then
		local tab
		key, tab = Lay.Word(go:sub(2))
		local p = key and Lay.Get().pages[key]
		t = p and tab and p.tabOf[tab] or nil
	else
		local place = Lay.Get().place[go]
		key, t = place and place.r.page, place and place.r.tab
	end
	if not key then
		return nil
	end
	local p = Lay.Get().pages[key]
	local title = T(PageTitle(key))
	if t and p and #p.tabs > 1 then
		return title .. " > " .. T(t.label or t.name)
	end
	return title
end
CONFIG.NewsClick = Shared("OnClick on a What's new line", function(b)
	local go = b.melloGo
	if not go then
		return
	end
	MelloUI:PlayUISound("page")
	if go:sub(1, 1) == "=" then
		local from = CONFIG.Leaving(b.melloPage)
		MelloUI:OpenConfig(go:sub(2))
		CONFIG.Came(from)
	else
		CONFIG.JumpFrom(b.melloPage, go)
	end
end, "script")
CONFIG.NEWS_ARROW = 10   -- a linked line's arrow, in the dot's place
CONFIG.NEWS_TIP = "Click to open it."
-- the link over a line: a button as large as its text (the rows' hover wash), its tooltip where it leads
function CONFIG.NewsLink(card, fs, go, where)
	local link = CreateFrame("Button", nil, card)
	link:SetPoint("TOPLEFT", fs, "TOPLEFT", -4, 2)
	link:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 4, -2)
	W.RowPlate(link, { look = "palette", strength = 0.5, edge = false })
	link.melloGo, link.melloPage = go, card.melloPage
	HomeTip(link, where, CONFIG.NEWS_TIP)
	Perf.SetScript(link, "OnClick", CONFIG.NewsClick)
	return link
end

-- one version's changes in the What's new card from `y` down, at the card's
-- own width: its number, then a line per change; the y under it. Each text
-- is kept in order in `card.items` (a line with its dot, `melloDot`; the
-- New tags' line with its tag, `melloTag`), so a font change can place them
-- again (NewsLay). `card.lead`: a first line after the tag (W.Tag), the
-- running update's while its options show New tags (taken once).
-- (2.1.84) a line that leads somewhere (NEWS_GO): an arrow for its dot (`melloArrow`), a link over its text.
local function AddVersion(card, entry, y)
	local lead = card.lead
	card.lead = nil
	local items = card.items
	local head = Text(card, "GameFontNormal", MelloUI.Lang.F("Version %s", entry.version), C.accent)
	head:SetPoint("TOPLEFT", CARD_PAD, -y)
	items[#items + 1] = head
	y = y + 22
	if lead then
		local tag = W.Tag(card, W.NEW)
		tag:SetPoint("TOPLEFT", CARD_PAD + W.TAG_PAD, -(y + 1))
		local indent = (Num(tag:GetStringWidth()) or 24) + W.TAG_PAD * 2 + 8
		local fs = Text(card, "GameFontHighlight", lead, C.text)
		fs:SetPoint("TOPLEFT", CARD_PAD + indent, -y)
		fs:SetWidth(card.w - CARD_PAD * 2 - indent)
		fs:SetWordWrap(true)
		fs.melloTag, fs.melloIndent = tag, indent
		items[#items + 1] = fs
		y = y + WrappedHeight(fs, 14) + 6
	end
	local textWidth = card.w - CARD_PAD * 2 - 16
	local goes = NEWS_GO[entry.version]
	for i, line in ipairs(entry.lines) do
		local go = goes and goes[i] or nil
		local where = go and CONFIG.NewsWhere(go)
		local dot
		if where then
			-- (the icon set's triangle, turned to point at the text, in the palette's gold)
			local A = CONFIG.NEWS_ARROW
			dot = card:CreateTexture(nil, "ARTWORK")
			dot:SetSize(A, A)
			MelloUI.Icons.Set(dot, "pad_arrow", A)
			dot:SetRotation(-math.pi / 2)
			-- (on Oldschool's parchment the dots' own darker gold: the bright one is lost on the paper)
			W.Paint(dot, KIT and C.accent2 or C.accent, "vertex", 1)
			dot.melloArrow = true
			dot:SetPoint("TOPLEFT", CARD_PAD + 2, -(y + 2))
		else
			dot = Solid(card, "ARTWORK", C.accent2, 1)
			dot:SetSize(5, 5)
			dot:SetPoint("TOPLEFT", CARD_PAD + 4, -(y + 5))
		end
		local fs = Text(card, "GameFontHighlight", line, C.text)
		fs:SetPoint("TOPLEFT", CARD_PAD + 16, -y)
		fs:SetWidth(textWidth)
		fs:SetWordWrap(true)
		fs.melloDot = dot
		if where then
			fs.melloLink = CONFIG.NewsLink(card, fs, go, where)
		end
		items[#items + 1] = fs
		y = y + WrappedHeight(fs, 14) + 6
	end
	return y + 6
end

-- What's new's height from where its texts end: Earlier versions under them
-- while older versions are still to show
local function NewsHeight(card)
	local more = card.more
	if more and card.shownVersions < #CHANGELOG then
		more:SetPoint("TOPLEFT", CARD_PAD, -card.textY)
		card.h = card.textY + 26 + CARD_PAD
	else
		if more then
			more:Hide()
		end
		card.h = card.textY + CARD_PAD
	end
	card:SetHeight(card.h)
end

-- What's new's texts placed again from their wrapped heights now (after a
-- font change: the lines wrap deeper or shallower), as AddVersion laid them
local function NewsLay(card)
	local y, items = CARD_HEAD, card.items
	for i = 1, #items do
		local fs = items[i]
		local dot = fs.melloDot
		if dot then
			if dot.melloArrow then
				dot:SetPoint("TOPLEFT", CARD_PAD + 2, -(y + 2))
			else
				dot:SetPoint("TOPLEFT", CARD_PAD + 4, -(y + 5))
			end
			fs:SetPoint("TOPLEFT", CARD_PAD + 16, -y)
			y = y + WrappedHeight(fs, 14) + 6
		elseif fs.melloTag then
			fs.melloTag:SetPoint("TOPLEFT", CARD_PAD + W.TAG_PAD, -(y + 1))
			fs:SetPoint("TOPLEFT", CARD_PAD + fs.melloIndent, -y)
			y = y + WrappedHeight(fs, 14) + 6
		else
			if i > 1 then
				y = y + 6   -- (under the version before)
			end
			fs:SetPoint("TOPLEFT", CARD_PAD, -y)
			y = y + 22
		end
	end
	card.textY = y + 6
	NewsHeight(card)
end

-- Help's height as RunHelp lays it, its note and thanks `note` tall
local function HelpHeight(note)
	return CARD_HEAD + 22 + #COMMANDS * 20 + 8 + 22 + #LINKS * 28 + 8 + note + CARD_PAD
end

-- Home's section from its cards: Help under the taller one (its planned
-- height until it is made, so the page does not jump when it comes); with
-- `height`, the section's and the page's height laid too
local function LayHome(page, height)
	local sec, help = page.homeSection, page.helpSection
	local top = math.max(page.news.h, page.setup.h) + HOME_GAP
	if help then
		help:SetPoint("TOPLEFT", sec, "TOPLEFT", 0, -top)
		sec.y = top + help.h
	else
		sec.y = top + HelpHeight(HELP_NOTE_H)
	end
	if height then
		sec:Finish()
		if page.current == sec then
			PageHeight(page, sec)
		end
	end
end

-- Home's jobs (the worker's, on its one section): { fn, arg }
local function HomeJob(sec, job)
	job[1](sec, job[2])
end

-- the links: their text stays as it is (select it and copy it)
local LinkChanged = Shared("OnTextChanged on the configurator's links", function(self, user)
	if user then
		self:SetText(self.melloLink)
	end
end, "script")
local LinkEscape = Shared("OnEscapePressed on the configurator's links", function(self)
	self:ClearFocus()
end, "script")
local LinkFocus = Shared("OnEditFocusGained on the configurator's links", function(self)
	self:HighlightText()
end, "script")

-- Help (a job): the commands a player uses, the links, and where the
-- settings are kept, full width under the two cards
local function RunHelp(sec)
	local page = sec.page
	local width = page.width - PAD * 2
	local card = HomeCard(sec, width)
	CardHeading(card, "Help")
	local y = CARD_HEAD
	local head = Text(card, "GameFontNormal", "Slash commands", C.accent)
	head:SetPoint("TOPLEFT", CARD_PAD, -y)
	y = y + 22
	for _, cmd in ipairs(COMMANDS) do
		local c = Text(card, "GameFontHighlight", cmd[1], C.text)
		c:SetPoint("TOPLEFT", CARD_PAD + 6, -y)
		local what = Text(card, "GameFontHighlight", cmd[2], C.text)
		what:SetPoint("TOPLEFT", 230, -y)
		y = y + 20
	end
	y = y + 8
	local head2 = Text(card, "GameFontNormal", "Links (select the text and copy it)", C.accent)
	head2:SetPoint("TOPLEFT", CARD_PAD, -y)
	y = y + 22
	for _, link in ipairs(LINKS) do
		local lbl = Text(card, "GameFontHighlight", link[1], C.text)
		lbl:SetPoint("TOPLEFT", CARD_PAD + 6, -(y + 5))
		local box = CreateFrame("EditBox", nil, card, "InputBoxTemplate")
		box:SetSize(420, 22)
		box:SetPoint("TOPLEFT", 136, -y)
		box:SetAutoFocus(false)
		box.melloLink = link[2]
		box:SetText(link[2])
		box:SetCursorPosition(0)
		Perf.SetScript(box, "OnTextChanged", LinkChanged)
		Perf.SetScript(box, "OnEscapePressed", LinkEscape)
		Perf.SetScript(box, "OnEditFocusGained", LinkFocus)
		-- (flat in both looks, 0.15.0, as the search box: after its scripts,
		-- its focus look hooked on them)
		W.Paint(box, C.text, "text")
		W.FlatField(box)
		y = y + 28
	end
	y = y + 8
	local note = Text(card, "GameFontHighlight", HELP_NOTE, C.text)
	note:SetPoint("TOPLEFT", CARD_PAD, -y)
	note:SetWidth(width - CARD_PAD * 2)
	note:SetWordWrap(true)
	local credit = Text(card, "GameFontHighlight", HELP_CREDIT, C.text)
	credit:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -8)
	credit:SetWidth(width - CARD_PAD * 2)
	credit:SetWordWrap(true)
	card.note, card.credit = note, credit
	card.h = HelpHeight(WrappedHeight(note, 14) + 8 + WrappedHeight(credit, 14))
	card:SetHeight(card.h)
	page.helpSection = card
	CONFIG.PaperCard(card)
	LayHome(page)
end

-- After a font change (page:LayTabs, from the 'fonts' topic: the page on
-- show at once, another on its next show): What's new's lines placed again
-- from their wrapped heights, Help's height from its note's and thanks', and the page
-- laid with them (Help under the taller card, the page's height)
local function RelayHome(page)
	local help = page.helpSection
	if page.news then
		NewsLay(page.news)
	end
	if help and help.note then
		help.h = HelpHeight(WrappedHeight(help.note, 14) + 8 + WrappedHeight(help.credit, 14))
		help:SetHeight(help.h)
	end
	LayHome(page, true)
end

-- an older version (a job, or in the click frame): made under the ones
-- before it, the button moved under it; after the last the button goes
local function RunVersion(sec, entry)
	local page = sec.page
	local card = page.news
	card.textY = AddVersion(card, entry, card.textY)
	CONFIG.PaperCard(card)
	card.shownVersions = card.shownVersions + 1
	NewsHeight(card)
	LayHome(page)
end

-- Earlier versions: the older versions under this one's (see
-- EARLIER_BY_WORKER); the page's height laid once, after the last
local EarlierClick = Shared("OnClick on the configurator's Earlier versions", function(self)
	local page = self.melloPage
	local card = page and page.news
	if not card or card.loading then
		return
	end
	card.loading = true
	MelloUI:PlayUISound("tab")
	local sec = page.homeSection
	if EARLIER_BY_WORKER then
		self:SetText(W.Tr("Loading…"))
		self:SetEnabled(false)
		for i = card.shownVersions + 1, #CHANGELOG do
			Queue(sec, { RunVersion, CHANGELOG[i] }, HomeJob)
		end
		Kick()
	else
		for i = card.shownVersions + 1, #CHANGELOG do
			RunVersion(sec, CHANGELOG[i])
		end
		LayHome(page, true)
	end
end, "script")

-- What's new (left): this version's changes, made at the card's width in
-- the click frame; Earlier versions under them
local function BuildNews(page, sec, width)
	local card = HomeCard(sec, width)
	card:SetPoint("TOPLEFT", sec, "TOPLEFT", 0, 0)
	CardHeading(card, "What's new")
	card.items = {}
	card.melloPage = page   -- (a line's link leaves from it: CONFIG.NewsClick)
	-- (the line about the New tags: while this version's options show them)
	local latest = CHANGELOG[1]
	card.lead = window.anyNew and MelloUI:IsNew(latest.version) and NEW_LINE or nil
	card.textY = AddVersion(card, latest, CARD_HEAD)
	card.shownVersions = 1
	if #CHANGELOG > 1 then
		local more = W.Button(card, "Earlier versions", 150, SKIN, { onClick = EarlierClick })
		more.melloPage = page
		card.more = more
	end
	NewsHeight(card)
	page.news = card   -- (the tour points at it)
end

-- Your setup (right): a row each, shown in this order (a row not wanted
-- now -- Fit to this screen while the layout fits, the installer's row
-- without the installer -- leaves no gap)
-- (2.1.58; the user, 2026-11-17, a shortcut to the new frames "where it would be obvious", then "Build all four") Frame
-- Set: the Oldschool frame set by name, with Change… to its row; only while the reskin dresses and MelloUI_Oldschool
-- has its sets (CONFIG.FrameSetName)
local SETUP_ROWS = { "profile", "palette", "colours", "frameset", "screen", "fit", "mello", "voice", "installer" }
local SETUP_LABELS = { profile = "Profile", palette = "Palette", colours = "Kit Colours", frameset = "Frame Set",
	screen = "Screen", mello = "MelloUI", voice = "Voice pack", installer = "Installer" }
local SETUP_VALUES = { "palette", "colours", "frameset", "screen", "mello", "voice" }

-- the rows laid top down, those wanted only; the card's height (true when
-- it changed)
local function LaySetup(card)
	local y = CARD_HEAD
	for _, row in ipairs(card.order) do
		if row.wanted then
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -y)
			row:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, -y)
			row:Show()
			y = y + CARD_ROW
		else
			row:Hide()
		end
	end
	local h = y + CARD_PAD - 4
	if h == card.h then
		return false
	end
	card.h = h
	card:SetHeight(h)
	return true
end

local function BuildSetup(page, sec, width, x)
	local card = HomeCard(sec, width)
	card:SetPoint("TOPLEFT", sec, "TOPLEFT", x, 0)
	CardHeading(card, "Your setup")
	card.rows, card.order, card.profileValues = {}, {}, {}
	local rows = card.rows
	for i, key in ipairs(SETUP_ROWS) do
		local row = CreateFrame("Frame", nil, card)
		row:SetHeight(CARD_ROW)
		row.wanted = key ~= "fit"
		local label = SETUP_LABELS[key]
		if label then
			row.label = Text(row, "GameFontHighlight", label, C.text)
			row.label:SetPoint("LEFT", CARD_PAD, 0)
		end
		rows[key], card.order[i] = row, row
	end
	for _, key in ipairs(SETUP_VALUES) do
		local value = Text(rows[key], "GameFontHighlight", nil, C.accent)
		value:SetPoint("LEFT", SETUP_VALUE, 0)
		value:SetPoint("RIGHT", -CARD_PAD, 0)
		value:SetWordWrap(false)
		rows[key].value = value
	end
	-- the profile in use; choosing one asks first (ConfirmLoadProfile)
	local dd = W.Dropdown(rows.profile, 180, ProfileGet, ProfileSet, card.profileValues, PROFILE_DD)
	dd:SetPoint("RIGHT", -CARD_PAD, 0)
	dd.melloTipTitle = "Profile"
	card.profile = dd
	-- the palette in use and the Kit Colours by name, each with Change… to
	-- its one place (0.15.0: Look > General, the row lit). The name has the
	-- room from the value's start to Change…: 151 of a 341 card, the longest
	-- ("Royal Azure Vibrant") needs about 116 (no swatch beside it: with
	-- one it was cut); Change…'s tooltip names it too
	local changePalette = W.Button(rows.palette, "Change…", CHANGE_W, SKIN, { onClick = ChangeClick })
	changePalette:SetPoint("RIGHT", -CARD_PAD, 0)
	changePalette.melloJump = "UIModifications.palette"
	rows.palette.value:SetPoint("RIGHT", changePalette, "LEFT", -8, 0)
	HomeTip(changePalette, "Palette", HOME_TIPS.palette)
	card.changePalette = changePalette
	local change = W.Button(rows.colours, "Change…", CHANGE_W, SKIN, { onClick = ChangeClick })
	change:SetPoint("RIGHT", -CARD_PAD, 0)
	change.melloJump = "UIModifications.kitColours"
	rows.colours.value:SetPoint("RIGHT", change, "LEFT", -8, 0)
	HomeTip(change, "Kit Colours", HOME_TIPS.change)
	card.change = change
	-- the screen, and Fit to this screen when the layout was fitted to another
	-- (or by an older model: FitDue)
	local fit = W.Button(rows.fit, "Fit to this screen", 150, SKIN, { onClick = FitClick })
	fit:SetPoint("LEFT", SETUP_VALUE, 0)
	HomeTip(fit, "Fit to this screen", HOME_TIPS.fit)
	card.fit = fit
	-- the installer again, and Revert while its restore point is kept
	local install = W.Button(rows.installer, "Install again", 120, SKIN, { gold = true, onClick = InstallClick })
	install:SetPoint("RIGHT", -CARD_PAD, 0)
	HomeTip(install, "Install again", HOME_TIPS.install)
	local revert = W.Button(rows.installer, "Revert…", 90, SKIN, { onClick = RevertClick })
	revert:SetPoint("RIGHT", install, "LEFT", -8, 0)
	HomeTip(revert, "Revert", HOME_TIPS.revert)
	card.install, card.revert = install, revert
	-- (2.1.58) the Oldschool frame set with Change… to its row, New-tagged (built last here: a tag counts for the
	-- control built after it too, Tools/lint/check_new_tags.py)
	local changeSet = W.Button(rows.frameset, "Change…", CHANGE_W, SKIN, { onClick = ChangeClick })
	changeSet:SetPoint("RIGHT", -CARD_PAD, 0)
	changeSet.melloJump = "UIModifications.frameSet"
	rows.frameset.value:SetPoint("RIGHT", changeSet, "LEFT", -8, 0)
	HomeTip(changeSet, "Frame Set", HOME_TIPS.frameset)
	W.ButtonTag(changeSet)
	W.Dress(card, SKIN)   -- (the dropdown in the kit's look)
	LaySetup(card)
	page.setup = card   -- (the tour points at it)
end

-- Your setup as things are now: the profiles' list refilled in place (new
-- entries only when the names changed: the dropdown makes its menu again
-- only then), the palette's name, the Kit Colours' label, the screen, the
-- modules on, the voice pack, the installer's buttons. True when the card's
-- height changed (a row came or went).
local profileNames = {}
local function RefreshSetup(page)
	local card = page.setup
	local rows = card.rows
	local names, values = FillProfileNames(profileNames), card.profileValues
	local same = #values == #names
	for i = 1, same and #names or 0 do
		if values[i].value ~= names[i] then
			same = false
			break
		end
	end
	if not same then
		for i = #values, 1, -1 do
			values[i] = nil
		end
		for i, name in ipairs(names) do
			values[i] = { value = name, label = name }
		end
	end
	card.profile:Refresh()
	local palette = W.PaletteName(MelloUI:PaletteId())
	rows.palette.value:SetText(palette)
	if card.paletteShown ~= palette then
		-- (the tooltip's title names it: made again only when it changed)
		card.paletteShown = palette
		card.changePalette.melloTipTitle = MelloUI.Lang.F("Palette: %s", palette)
	end
	-- (0.25.0) the reskin's palettes and its Kit Colours are choices only while it dresses (MelloUI:PaintedPalettes):
	-- else the modern look's palette is named, with no Change…, and the Kit Colours row goes
	local painted = MelloUI:PaintedPalettes()
	card.changePalette:SetShown(painted)
	rows.colours.value:SetText(KitColoursLabel())
	local frameSet = painted and CONFIG.FrameSetName() or nil
	rows.frameset.value:SetText(frameSet or "")
	rows.screen.value:SetText(ScreenText())
	local on, total = ModulesOn()
	rows.mello.value:SetText(MelloUI.Lang.F("%s, %d of %d modules on", tostring(MelloUI.version), on, total))
	rows.voice.value:SetText(VoicePackText())
	local installer = type(MelloUI.OpenInstaller) == "function"
	local I = MelloUI.Installer
	local canRevert = InstallerState() ~= nil and type(I) == "table" and type(I.Revert) == "function"
	card.install:SetShown(installer)
	card.revert:SetShown(canRevert)
	local fit, row = installer and FitDue() or false, installer or canRevert
	local setRow = frameSet ~= nil
	if rows.fit.wanted == fit and rows.installer.wanted == row and rows.colours.wanted == painted
		and rows.frameset.wanted == setRow then
		return false
	end
	rows.fit.wanted, rows.installer.wanted, rows.colours.wanted = fit, row, painted
	rows.frameset.wanted = setRow
	return LaySetup(card)
end

function BuildHomePage(width)
	local page = NewPage("Home", width)
	BuildPageHeader(page, "MelloUI", HOME_FLAVOUR, nil, TUTORIAL_W + 10)
	-- the guided tour (Core/Tutorial.lua), where a module page has its switch
	local tour = W.Button(page.head, "Tutorial", TUTORIAL_W, SKIN, { onClick = TutorialClick })
	tour:SetPoint("TOPRIGHT", page.head, "TOPRIGHT", -CONFIG.HEAD_CLOSE, -CONFIG.HEAD_TOP)
	HomeTip(tour, "Tutorial", HOME_TIPS.tutorial)
	page.tutorialButton = tour
	-- one section, no tabs: What's new and Your setup side by side (two
	-- columns of 341 at the 736 page), Help under them
	local sec = NewSection(page, "Home")
	sec.needsPanel = nil   -- (each card is a panel of its own)
	page.homeSection = sec
	local column = (width - PAD * 2 - HOME_GAP) / 2
	BuildNews(page, sec, column)
	BuildSetup(page, sec, column, column + HOME_GAP)
	RefreshSetup(page)
	CONFIG.PaperCard(page.news)
	CONFIG.PaperCard(page.setup)
	LayHome(page)
	page.refreshers[#page.refreshers + 1] = function()
		if RefreshSetup(page) then
			LayHome(page, true)
		end
	end
	page.relay = RelayHome   -- (page:LayTabs after a font change)
	page:Finish()
	-- Help: one job for the worker, from the next frame on (this frame's
	-- work is the header and the two cards)
	Queue(sec, { RunHelp }, HomeJob)
	RowsDoneThisFrame()
	return page
end

-- Home for the configurator's search (below): Your setup's rows by their
-- labels (the installer's by its two buttons; the palette is found on the
-- Look page, its one place) and the two cards, each with
-- what its tooltip says; `add(part, name, tip, new, when)`. A row Your setup
-- shows only at times (Fit to this screen; the installer's buttons) is found
-- only then (`when(turn)`, asked of a match once a search, not per
-- keystroke: the search keeps its answer until the box is emptied).
local SEARCH_TIPS = {
	news = "This update's changes, and the ones before it under Earlier versions.",
	help = "The slash commands, the links, and where your settings are kept.",
	-- (search words, never shown)
	helpWords = "credits thanks github curseforge bug report problem issue links voice pack slash commands",
	screen = "Your screen's size and shape, as the installer fits MelloUI's layout to it.",
	mello = "The version running and how many of its modules are on.",
	voice = "Whether the voice pack for Voice Over, MelloUI_VoicePack, is installed.",
}
local function FitWanted()
	return type(MelloUI.OpenInstaller) == "function" and FitDue() and true or false
end
local function InstallWanted()
	return type(MelloUI.OpenInstaller) == "function"
end
local function RevertWanted()
	local I = MelloUI.Installer
	return InstallerState() ~= nil and type(I) == "table" and type(I.Revert) == "function"
end
function HomeSearch(add)
	add("news", "What's new", SEARCH_TIPS.news)
	add("profile", SETUP_LABELS.profile, HOME_TIPS.profile, PROFILE_DD.new)
	add("screen", SETUP_LABELS.screen, SEARCH_TIPS.screen)
	add("fit", "Fit to this screen", HOME_TIPS.fit, nil, FitWanted)
	add("mello", SETUP_LABELS.mello, SEARCH_TIPS.mello)
	add("voice", SETUP_LABELS.voice, SEARCH_TIPS.voice)
	add("installer", "Install again", HOME_TIPS.install, nil, InstallWanted)
	add("installer", "Revert", HOME_TIPS.revert, nil, RevertWanted)
	-- (Suggestion 1, point 12: Help is the foot of Home -- found by what it holds too)
	add("help", "Help", SEARCH_TIPS.help, nil, nil, SEARCH_TIPS.helpWords)
end
-- the frame a search's jump lights on Home: a Your setup row on show, or a
-- card (Help made now when the worker has not come to it)
function HomePart(page, key)
	if key == "news" then
		return page.news
	end
	if key == "help" then
		local sec = page.homeSection
		if not page.helpSection and sec and sec.jobs then
			MakeRows(sec)
		end
		return page.helpSection
	end
	local row = page.setup and page.setup.rows[key]
	return row and row.wanted and row or nil
end
end   -- (the Home block)

--------------------------------------------------------------------------------
-- Profiles page
--------------------------------------------------------------------------------

-- the profiles' names, sorted, in a list of their own (the slash command's)
local function ProfileNames()
	return FillProfileNames({})
end

-- (what the rest of the file uses of the Profiles block)
local RefreshProfilesPage, BuildProfilesPage
do
-- The four buttons of a profile's row: one shared handler each, reading the
-- row's `profileName` (set as the list is filled), so a refresh makes no
-- function. Load asks first (ConfirmLoadProfile, the same question as Home's
-- Profile dropdown).
local function RowProfile(button)
	local row = button:GetParent()
	return row and row.profileName or nil
end
local ProfileLoadClick = Shared("OnClick on the configurator's profile Load", function(self)
	ConfirmLoadProfile(RowProfile(self))
end, "script")
local ProfileDefaultClick = Shared("OnClick on the configurator's profile Set default", function(self)
	local name = RowProfile(self)
	if not name then
		return
	end
	MelloUI:SetDefaultProfile(MelloUI.db.defaultProfile ~= name and name or nil)
	RefreshProfilesPage()
end, "script")
-- (the configurator walk, 2026-11-04: Delete took a profile at once) it asks first, as Load does
local ProfileDeleteClick = Shared("OnClick on the configurator's profile Delete", function(self)
	local name = RowProfile(self)
	if not name then
		return
	end
	MelloUI:Confirm({
		text = ("Delete the profile '%s'? It cannot be brought back."):format(name),
		accept = "Delete",
		cancel = "Cancel",
		onAccept = function()
			MelloUI:DeleteProfile(name)
			RefreshProfilesPage()
		end,
	})
end, "script")
local function ShareProfile(name)
	local str, err = MelloUI:ExportProfile(name)
	if str then
		MelloUI:ShowText(MelloUI.Lang.F("share string of '%s' (%d characters)", name, #str), str)
	else
		MelloUI:Print("Could not share '%s': %s.", name, err)
	end
end
local ProfileShareClick = Shared("OnClick on the configurator's profile Share", function(self)
	local name = RowProfile(self)
	if name then
		ShareProfile(name)
	end
end, "script")

--------------------------------------------------------------------------------
-- The page as cards (2.1.84; the user's pick A of the Profiles sketch, 2026-11-24: "Your recomendation" -- docs/plans/
-- configurator-points-3-7.md; before: six lines of text over one panel): four of Home's cards (HomeCard, CardHeading)
--   This character   the profile it uses and the default on a fresh install (sec.status), one line on how it is kept,
--                    a name and Save current as
--   Profiles         the list: a profile's name, what it is (built in, MelloUI's, yours; "made for another screen"
--                    when its places are another screen's), Load, Set default, Share, Delete
--   Share            this character's profile as a string (its settings as they are now: saved into it first)
--   Import           a pasted string read before it is taken: what it holds (the pages its settings are on, its
--                    places on screen) and the screen those were made for; a name, Import as. It becomes a profile
--                    of its own: nothing changes until it is loaded (the load offers Fit to this screen,
--                    CONFIG.OfferProfileFit)
-- Share by part is a step of its own (the same plan).
--------------------------------------------------------------------------------
local PROF = { ROW = 32, NAME_W = 190, BTN = 76, WIDE = 104, GAP = 4, HOLDS = 6 }
local CARD_PAD, CARD_HEAD, HOME_GAP = CONFIG.CARD.PAD, CONFIG.CARD.HEAD, CONFIG.CARD.GAP
local HomeCard, CardHeading = CONFIG.CARD.Make, CONFIG.CARD.Heading

-- the screen a profile's places were made for: nil when its text does not say (or this screen cannot be read), false
-- when it is this screen, else its width and height and this screen's (UI units, as the stamp is written: said to
-- the player by their shape, CONFIG.ShapeWords -- a UI unit is no pixel of theirs)
function CONFIG.ProfileScreen(text)
	if type(text) ~= "string" then
		return nil
	end
	local at = text:find("UIModifications.placesFor=s", 1, true)
	if not at then
		return nil
	end
	local mw, mh = text:match("^UIModifications%.placesFor=s(%d+%.?%d*)x(%d+%.?%d*)", at)
	mw, mh = tonumber(mw), tonumber(mh)
	local LF = rawget(MelloUI, "LayoutFit")
	local w, h
	if type(LF) == "table" and LF.ScreenSize then
		w, h = LF:ScreenSize()
	end
	if not (mw and mh and w and h) then
		return nil
	end
	if math.abs(mw - w) < 0.1 and math.abs(mh - h) < 0.1 then
		return false
	end
	return mw, mh, w, h
end

-- a size's shape as words: its name ("21:9"), else its ratio ("2.39:1")
function CONFIG.ShapeWords(w, h)
	return MelloUI:ShapeName(w, h) or string.format("%.2f:1", w / h)
end

-- what a profile's text holds, as words: the pages its settings stand on, in the side list's order (PROF.HOLDS of
-- them, then how many more), and whether it carries places on screen
function CONFIG.ProfileHolds(text)
	local lay = Lay.Get()
	local seen, places = {}, false
	for entry in text:gmatch("[^;]+") do
		local key = entry:match("^([^=]+)=")
		if key == "UIModifications.positions" or key == "QuestTracker.pos" then
			places = true
		elseif key then
			-- (a module's own switch is written "!<Module>")
			local id = key:sub(1, 1) == "!" and (key:sub(2) .. ".!enabled") or key
			local place = lay.place[id]
			if place then
				seen[place.r.page] = true
			end
		end
	end
	local names, more = {}, 0
	for _, key in ipairs(lay.order) do
		if seen[key] then
			if #names < PROF.HOLDS then
				names[#names + 1] = MelloUI.Lang.T(PageTitle(key))
			else
				more = more + 1
			end
		end
	end
	return names, more, places
end

-- a profile's row: a frame, its name, what it is, four game buttons in the flat look at its right (W.FlatButton,
-- 0.15.0) -- made once, kept
local function ProfileRowFrame(sec, i)
	local row = CreateFrame("Frame", nil, sec.list)
	row:SetHeight(PROF.ROW - 2)
	row:SetPoint("TOPLEFT", sec.list, "TOPLEFT", 0, -(i - 1) * PROF.ROW)
	row:SetPoint("RIGHT", sec.list, "RIGHT")
	local line = Solid(row, "BORDER", C.line, 0.6)
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT")
	line:SetPoint("BOTTOMRIGHT")
	row:EnableMouse(true)
	row.hoverGlow = W.RowPlate(row, ROW_HOVER)
	row.name = Text(row, "GameFontHighlight", nil, C.text)
	row.name:SetPoint("LEFT", CARD_PAD, 0)
	row.name:SetWidth(PROF.NAME_W)
	row.name:SetWordWrap(false)
	row.delete = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	row.delete:SetSize(PROF.BTN, 22)
	row.delete:SetPoint("RIGHT", row, "RIGHT", -CARD_PAD, 0)
	row.delete:SetText(W.Tr("Delete"))
	W.FlatButton(row.delete)
	row.share = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	row.share:SetSize(PROF.BTN, 22)
	row.share:SetPoint("RIGHT", row.delete, "LEFT", -PROF.GAP, 0)
	row.share:SetText(W.Tr("Share"))
	W.FlatButton(row.share)
	row.default = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	row.default:SetSize(PROF.WIDE, 22)
	row.default:SetPoint("RIGHT", row.share, "LEFT", -PROF.GAP, 0)
	W.FlatButton(row.default)
	row.load = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	row.load:SetSize(PROF.BTN, 22)
	row.load:SetPoint("RIGHT", row.default, "LEFT", -PROF.GAP, 0)
	row.load:SetText(W.Tr("Load"))
	W.FlatButton(row.load)
	-- (the wash stays lit while the pointer is on the row's buttons)
	W.RowPlateChild(row, row.load)
	W.RowPlateChild(row, row.default)
	W.RowPlateChild(row, row.delete)
	W.RowPlateChild(row, row.share)
	row.baked = Text(row, "GameFontHighlightSmall", nil, C.sub)
	row.baked:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
	row.baked:SetPoint("RIGHT", row.load, "LEFT", -10, 0)
	row.baked:SetWordWrap(false)
	Perf.SetScript(row.load, "OnClick", ProfileLoadClick)
	Perf.SetScript(row.default, "OnClick", ProfileDefaultClick)
	Perf.SetScript(row.delete, "OnClick", ProfileDeleteClick)
	Perf.SetScript(row.share, "OnClick", ProfileShareClick)
	CONFIG.PaperCard(row)   -- (1.2.4, stage 5: its name and note in ink on the kit look's parchment)
	sec.rowFrames[i] = row
	return row
end

-- the rows the budget left, on the next frame while the page shows (a page
-- hidden meanwhile gets them from its next refresh)
local function MoreProfileRows()
	local page = pages.Profiles
	local sec = page and page.section
	if sec and window and window:IsShown() and sec:IsVisible() then
		RefreshProfilesPage()
	end
end

-- (the Profiles page of the look in use: each look has its own, pagesBy)
local pageNames = {}   -- (the list's names, filled again in place)
function RefreshProfilesPage()
	local page = pages.Profiles
	local sec = page and page.section
	if not sec then
		return
	end
	local db = MelloUI.db
	-- (the names first: MelloUI:Profiles() gives a default never set its
	-- built-in one, and the status must name the default the rows mark)
	local names = FillProfileNames(pageNames)
	local gold, muted = MelloUI:PaletteCode("selectedTrim"), MelloUI:PaletteCode("mutedText")
	-- (2.1.46) the profile this character uses (each keeps its own: MelloUI:CharacterProfile)
	local mine = MelloUI.CharacterProfile and MelloUI:CharacterProfile() or db.activeProfile
	local active = mine and (gold .. mine .. "|r") or (muted .. "none|r")
	local default = db.defaultProfile and (gold .. db.defaultProfile .. "|r") or (muted .. "none|r")
	sec.status:SetText(MelloUI.Lang.F("Uses the profile %s.      Default on a fresh install: %s.", active, default))
	-- new row frames within the frame's one budget of rows (the one row
	-- under way finished), the rest on the next frame: a long list's first
	-- show never makes them all in one frame. Their room is kept (the card's height).
	local Kit = MelloUI.Kit
	local later = Kit and Kit.NextFrame and true or false
	local deadline, begun, laid = nil, false, 0
	local stored = MelloUI:Profiles()
	for i, name in ipairs(names) do
		local row = sec.rowFrames[i]
		if not row then
			if not begun then
				begun = true
				if later then
					deadline = BeginRows(FIRST_BUDGET)   -- (nil: this frame's rows are made)
				else
					deadline = math.huge   -- (no next frame to wait for: all of them now)
				end
			end
			if not (deadline and debugprofilestop() < deadline) then
				break
			end
			row = ProfileRowFrame(sec, i)
		end
		laid = i
		row.profileName = name
		row.name:SetText(name)
		local isDefault = db.defaultProfile == name
		row.default:SetText(isDefault and (W.Tr("Default") .. "  " .. MelloUI:PaletteCode("selectedTrim") .. "*|r") or W.Tr("Set default"))
		local builtIn = name == MelloUI.FRESH_PROFILE
		-- one shipped in the addon's files, or one of the player's own; this character's; made for another screen
		local what = W.Tr(builtIn and "built in" or (MelloUI:IsProfileBaked(name) and "comes with MelloUI" or "yours"))
		if name == mine then
			what = what .. ", " .. W.Tr("this character's")
		end
		-- (one of the player's own: a profile that comes with MelloUI is laid out for this screen by the installer)
		if not builtIn and not MelloUI:IsProfileBaked(name) and CONFIG.ProfileScreen(stored[name]) then
			what = what .. ", " .. W.Tr("made for another screen")
		end
		row.baked:SetText(what)
		row.delete:SetEnabled(not builtIn)
		row:Show()
	end
	if later and deadline then
		EndRows()
	end
	if laid < #names then
		Kit:NextFrame(sec, MoreProfileRows)
	end
	for i = laid + 1, #sec.rowFrames do
		sec.rowFrames[i].profileName = nil
		sec.rowFrames[i]:Hide()
	end
	sec.empty:SetShown(#names == 0)
	-- the list's card as tall as its rows, the cards under it following (anchored to its foot)
	local h = CARD_HEAD + math.max(#names, 1) * PROF.ROW + CARD_PAD
	sec.listCard:SetHeight(h)
	sec.y = sec.listTop + h + HOME_GAP + sec.lowHeight
	sec:Finish()
	if page.current == sec then
		PageHeight(page, sec)
	end
end

function BuildProfilesPage(width)
	local page = NewPage("Profiles", width)
	BuildPageHeader(page, PROFILES_META.title, PROFILES_META.flavour, nil)
	local sec = NewSection(page, "Profiles")
	sec.needsPanel = nil   -- (each card is a panel of its own)
	page.section = sec
	sec.rowFrames = {}
	local full = width - PAD * 2
	local half = (full - HOME_GAP) / 2
	local function Line(card, y, text, wide)
		local fs = Text(card, "GameFontHighlight", text, C.text)
		fs:SetPoint("TOPLEFT", CARD_PAD, -y)
		fs:SetWidth((wide or card.w) - CARD_PAD * 2)
		fs:SetWordWrap(true)
		return fs, y + WrappedHeight(fs, 16) + 8
	end
	-- a name's field dressed (flat in both looks, 0.15.0, as the search box)
	local function Field(box, x, y, wide)
		box:SetSize(wide, 22)
		box:SetPoint("TOPLEFT", x, -y)
		box:SetAutoFocus(false)
		box:SetMaxLetters(40)
		W.Paint(box, C.text, "text")
		W.FlatField(box)
		Perf.SetScript(box, "OnEscapePressed", function(self) self:ClearFocus() end)
	end

	-- This character
	local me = HomeCard(sec, full)
	me:SetPoint("TOPLEFT", sec, "TOPLEFT", 0, 0)
	CardHeading(me, "This character")
	local y = CARD_HEAD
	sec.status = Text(me, "GameFontHighlight", nil, C.text)
	sec.status:SetPoint("TOPLEFT", CARD_PAD, -y)
	y = y + 16 + 8
	local _
	_, y = Line(me, y, "Your changes are saved into it as you play, at every logout and /reload. Each character keeps its own; a new character starts with a copy of the one last used.")
	sec.nameBox = CreateFrame("EditBox", nil, me, "InputBoxTemplate")
	Field(sec.nameBox, CARD_PAD + 4, y + 2, 220)
	sec.save = CreateFrame("Button", nil, me, "UIPanelButtonTemplate")
	sec.save:SetSize(150, 22)
	sec.save:SetPoint("LEFT", sec.nameBox, "RIGHT", 8, 0)
	sec.save:SetText(W.Tr("Save current as"))
	W.FlatButton(sec.save)
	local function Save()
		local name = sec.nameBox:GetText()
		local ok, err = MelloUI:SaveProfile(name)
		if ok then
			MelloUI:Print("Profile '%s' saved.", (name:gsub("^%s+", ""):gsub("%s+$", "")))
			sec.nameBox:SetText("")
			sec.nameBox:ClearFocus()
		else
			MelloUI:Print(err)
		end
		RefreshProfilesPage()
	end
	Perf.SetScript(sec.save, "OnClick", Save)
	Perf.SetScript(sec.nameBox, "OnEnterPressed", Save)
	page.saveButton = sec.save
	y = y + 26 + CARD_PAD
	me:SetHeight(y)
	me.h = y

	-- Profiles: the list (its card's height follows its rows, RefreshProfilesPage)
	local listTop = y + HOME_GAP
	local list = HomeCard(sec, full)
	list:SetPoint("TOPLEFT", sec, "TOPLEFT", 0, -listTop)
	CardHeading(list, "Profiles")
	sec.listCard, sec.listTop = list, listTop
	sec.list = CreateFrame("Frame", nil, list)
	sec.list:SetPoint("TOPLEFT", 0, -CARD_HEAD)
	sec.list:SetPoint("RIGHT", list, "RIGHT", 0, 0)
	sec.list:SetHeight(1)
	sec.empty = Text(list, "GameFontDisable", "No profiles yet. Type a name above and save the current settings.")
	sec.empty:SetPoint("TOPLEFT", sec.list, "TOPLEFT", CARD_PAD, -8)

	-- Share: this character's profile, as it is now
	local share = HomeCard(sec, half)
	share:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -HOME_GAP)
	CardHeading(share, "Share")
	local sy
	_, sy = Line(share, CARD_HEAD, "A string of this character's profile, to paste for someone else. Your Dark Mode and what belongs to your characters stay out of it. Share in the list gives any other profile's.")
	sec.shareMine = CreateFrame("Button", nil, share, "UIPanelButtonTemplate")
	sec.shareMine:SetSize(170, 22)
	sec.shareMine:SetPoint("TOPLEFT", CARD_PAD, -(sy + 2))
	sec.shareMine:SetText(W.Tr("Copy the string"))
	W.FlatButton(sec.shareMine)
	W.ButtonTag(sec.shareMine)
	Perf.SetScript(sec.shareMine, "OnClick", function()
		-- (its settings as they are now: saved into it first, as a logout does)
		if MelloUI.SaveCharacterProfile then
			MelloUI:SaveCharacterProfile(true)
		end
		local mine = MelloUI.CharacterProfile and MelloUI:CharacterProfile() or MelloUI.db.activeProfile
		if not mine then
			MelloUI:Print("Save your settings as a profile first, then share it.")
			return
		end
		RefreshProfilesPage()
		ShareProfile(mine)
	end)
	sy = sy + 26 + CARD_PAD

	-- Import: a pasted string read first, then stored under a name
	local import = HomeCard(sec, half)
	import:SetPoint("TOPLEFT", share, "TOPRIGHT", HOME_GAP, 0)
	CardHeading(import, "Import")
	local iy
	_, iy = Line(import, CARD_HEAD, "Paste a string someone shared. It becomes a profile of its own: nothing changes until you load it.")
	sec.paste = CreateFrame("Button", nil, import, "UIPanelButtonTemplate")
	sec.paste:SetSize(150, 22)
	sec.paste:SetPoint("TOPLEFT", CARD_PAD, -(iy + 2))
	sec.paste:SetText(W.Tr("Paste a string…"))
	W.FlatButton(sec.paste)
	W.ButtonTag(sec.paste)
	iy = iy + 26 + 6
	sec.holds = Text(import, "GameFontHighlight", nil, C.accent)
	sec.holds:SetPoint("TOPLEFT", CARD_PAD, -iy)
	sec.holds:SetWidth(half - CARD_PAD * 2)
	sec.holds:SetWordWrap(true)
	sec.madeFor = Text(import, "GameFontHighlight", nil, C.text)
	sec.madeFor:SetPoint("TOPLEFT", sec.holds, "BOTTOMLEFT", 0, -4)
	sec.madeFor:SetWidth(half - CARD_PAD * 2)
	sec.madeFor:SetWordWrap(true)
	iy = iy + 16 * 4 + 8   -- (room for the two texts, two lines each)
	sec.importName = CreateFrame("EditBox", nil, import, "InputBoxTemplate")
	Field(sec.importName, CARD_PAD + 4, iy + 2, 170)
	sec.import = CreateFrame("Button", nil, import, "UIPanelButtonTemplate")
	sec.import:SetSize(110, 22)
	sec.import:SetPoint("LEFT", sec.importName, "RIGHT", 8, 0)
	sec.import:SetText(W.Tr("Import as"))
	W.FlatButton(sec.import)
	iy = iy + 26 + CARD_PAD
	-- what the string in hand holds, said before it is taken (nil: none in hand)
	local function Pending(str, text, total)
		sec.pending = str
		if not str then
			sec.holds:SetText("")
			sec.madeFor:SetText("")
			sec.import:SetEnabled(false)
			return
		end
		local names, more, places = CONFIG.ProfileHolds(text)
		local T, F = MelloUI.Lang.T, MelloUI.Lang.F
		local what = table.concat(names, ", ")
		if more > 0 then
			what = what .. " " .. F("and %d more", more)
		end
		if places then
			what = what .. (what ~= "" and ", " or "") .. T("places on screen")
		end
		sec.holds:SetText(F("It holds %d settings: %s.", total, what))
		local mw, mh, w, h = CONFIG.ProfileScreen(text)
		if mw then
			-- (by shape where the two differ in it; the same shape at another size or UI scale: said so)
			local theirs, ours = CONFIG.ShapeWords(mw, mh), CONFIG.ShapeWords(w, h)
			if theirs ~= ours then
				sec.madeFor:SetText(F("Made for a %s screen, yours is %s: loading it offers Fit to this screen.", theirs, ours))
			else
				sec.madeFor:SetText(T("Made for a screen of your shape at another size: loading it offers Fit to this screen."))
			end
		elseif mw == false then
			sec.madeFor:SetText(T("Made for a screen like yours."))
		else
			sec.madeFor:SetText("")
		end
		sec.import:SetEnabled(true)
	end
	sec.SetPending = Pending
	Perf.SetScript(sec.paste, "OnClick", function()
		MelloUI:ShowPaste("paste a MelloUI profile string", function(str)
			local text, known, total = MelloUI:DecodeProfileString(str)
			if not text then
				MelloUI:Print("Not a profile: %s.", known)
				return false
			end
			Pending(str, text, total)
			sec.importName:SetFocus()
			return true
		end)
	end)
	local function Import()
		local name = sec.importName:GetText():gsub("^%s+", ""):gsub("%s+$", "")
		if not sec.pending then
			MelloUI:Print("Paste a string first.")
			return
		end
		if name == "" then
			MelloUI:Print("Type a name for the imported profile, then click Import as.")
			sec.importName:SetFocus()
			return
		end
		local ok, known, total = MelloUI:ImportProfile(name, sec.pending)
		if not ok then
			MelloUI:Print("Not imported: %s.", known)
			return
		end
		MelloUI:Print("Profile '%s' imported (%d settings). Load it from the list to use it.", name, total)
		sec.importName:SetText("")
		sec.importName:ClearFocus()
		Pending(nil)
		RefreshProfilesPage()
	end
	Perf.SetScript(sec.import, "OnClick", Import)
	Perf.SetScript(sec.importName, "OnEnterPressed", Import)
	Pending(nil)

	-- the two cards as tall as the taller one
	sec.lowHeight = math.max(sy, iy)
	share:SetHeight(sec.lowHeight)
	import:SetHeight(sec.lowHeight)
	-- (1.2.4, stage 5: the cards' texts in ink on the kit look's parchment)
	CONFIG.PaperCard(me)
	CONFIG.PaperCard(list)
	CONFIG.PaperCard(share)
	CONFIG.PaperCard(import)

	sec.refreshers[#sec.refreshers + 1] = RefreshProfilesPage
	sec.y = listTop + CARD_HEAD + PROF.ROW + CARD_PAD + HOME_GAP + sec.lowHeight
	page:Finish()
	return page
end

end   -- (the Profiles block)

--------------------------------------------------------------------------------
-- Supporters page (2.1.0; the user, 2026-10-31: "a Supporters page that lists them all in the Configurator"): the
-- people who support MelloUI, by tier, from Media/SupportersData.lua (MelloUI_Supporters, written before each
-- release by MBot's `npm run supporters` from the supporter roles on MelloUI's Discord). 2.1.37 (the user,
-- 2026-11-10: "reworking the supporters page, with the 3 banners", built from the sketch they picked): the names on
-- three tier banners, with an invite line and Patreon and Discord in a copy box (the user's decision of 2026-11-03,
-- docs/plans/patreon.md: no price, nothing behind a tier) -- MelloUI.SupportersHall, Core/SupportersHall.lua. Made on
-- its first open, like every page.
--------------------------------------------------------------------------------

function CONFIG.BuildSupportersPage(width)
	local meta = CONFIG.SUPPORTERS_META
	local page = NewPage("Supporters", width)
	BuildPageHeader(page, meta.title, meta.flavour, nil)
	local sec = NewSection(page, "Supporters")
	page.section = sec
	local data = rawget(_G, "MelloUI_Supporters")
	-- (2.1.65) and under it the Contributors: the people whose pull requests were merged (Media/ContributorsData.lua)
	sec.y = MelloUI.SupportersHall.Build(sec, width - PAD * 2, type(data) == "table" and data or {}, SKIN,
		rawget(_G, "MelloUI_Contributors"))
	CONFIG.PaperCard(sec)   -- (the kit look's parchment: the thanks in ink; the banners' names stay on their cloth)
	sec.needsPanel = nil   -- (no panel: the banners hang on the window's own dark ground, as sketched)
	page:Finish()
	return page
end

--------------------------------------------------------------------------------
-- Addons page (2.1.44; the user, 2026-11-11: "focus on other addon integration from now on", "a compatibility tab
-- with all compatible addons and a link for them"; the sketch BuildData/output/addons_page_sketch, "Looks good"):
-- three tabs -- Installed (a card per installed addon), Compatibility (every addon MelloUI works with and its link),
-- Who does what -- their content MelloUI.AddonsPage's (Core/AddonsPage.lua), from MelloUI.Integrations. Each tab's
-- cards and boxes are their own panels (no section panel); their live parts laid again at each show (the refreshers)
--------------------------------------------------------------------------------

function CONFIG.BuildAddonsPage(width)
	local meta = CONFIG.ADDONS_META
	local page = NewPage("Addons", width)
	BuildPageHeader(page, meta.title, meta.flavour, nil)
	local AP = MelloUI.AddonsPage
	local inner = width - PAD * 2
	local ctx = {
		Jump = function(id)
			CONFIG.JumpFrom(page, id)
		end,
		OpenMapLayers = function()
			local was = window ~= nil and window:IsShown()
			local map = MelloUI.modules and MelloUI.modules.Map
			if map and map.OpenLayers and map:OpenLayers() then
				CONFIG.Away(rawget(_G, "MelloUIMapFrame"), was)
			end
		end,
	}
	for _, tab in ipairs({ { "Installed", AP.Installed }, { "Compatibility", AP.Compatibility },
		{ "Who does what", AP.Jobs } }) do
		local sec = NewSection(page, tab[1])
		sec.y = tab[2](sec, inner, SKIN, ctx)
		sec.needsPanel = nil
	end
	page:Finish()
	return page
end

--------------------------------------------------------------------------------
-- Window (1.2.4, the shell; the user's sketch of 2026-10-27, docs/plans/configurator-shell.md): the painting, the
-- side column (the brand, the fixed entries, the search box, the grouped list, the version line), the header (the
-- page's title, flavour, switch and tabs; the close), the content (the page area) and the footer (Reset this page,
-- Reload UI, Language, Preview, Install…, Close)
--------------------------------------------------------------------------------

-- The shell (Kit:OwnWindow, Modules/KitWindow.lua, opts.painting): the look's painting as the window's whole ground,
-- the emblem in its painted ring and "MelloUI" beside it, the edge as the look has it, the drag band down to the
-- brand's line, one mover whose place is kept (user, 2026-09-25: it opens where it was dropped), scaled down to fit
-- the screen, Escape, the open and close sounds, the look switch (its mover is a "tool" of Edit Layout's: never a
-- plate there, never in its Reset all; dragged by its band at any time, its place kept at once)
CONFIG.SHELL = { area = "config", painting = CONFIG.PAINTING, title = "MelloUI", emblem = LOGO, escape = true, fit = true,
	sounds = true, mover = { key = "MelloUIConfigFrame", plainDrag = "always", group = "tool" } }
-- the side column's fixed entries, over the search box (the sketch's: Edit Layout an action, the others pages; Home
-- first since Suggestion 1 point 6, 2026-11-04 -- the window opens on it)
-- (2.1.84; the user's pick A of the switches sketch, 2026-11-24 -- docs/plans/config-switches-sidelist.md: "every
-- page in view") a row of icon tiles (W.NavRail's `tiles`: their names in their tooltips), Look the first entry of its
-- group in the list (the layout's groups), the list's rows and heads tighter (CONFIG.LIST_ROW, LIST_HEAD): nothing
-- of the list below the fold; each page's mark at its right (CONFIG.RailMarks)
CONFIG.FIXED = { "Home", "EditLayout", "Profiles", "Addons", "Supporters" }
CONFIG.FIXED_KEY = { EditLayout = true, Home = true, Profiles = true, Addons = true, Supporters = true }

-- The side list's groups (0.15.0: Core/ConfigLayout.lua's `groups`, the
-- grouped rail the user picked; made once, at the first open): a header per
-- group that has a title (they fold), an entry per page. An entry is tagged
-- New while its page holds a row new in the running update or its module is
-- new itself (the user's rule, 2026-09-26: "for people to easily navigate to
-- that option"); Home by its own rows (HomeNew).
-- A page one module owns shows that module off on its icon.
local function RailGroups()
	local L = MelloUI.ConfigLayout
	local lay = Lay.Get()
	local homeNew = HomeNew()
	local groups, anyNew = {}, homeNew
	for gi, g in ipairs(L and L.groups or { { entries = { "Home" } }, { entries = { "Profiles" } } }) do
		local entries = {}
		for _, key in ipairs(g.entries) do
			local p = lay.pages[key]
			-- (the fixed entries stand over the search box: CONFIG.FixedGroups)
			if (p or key == "Home" or key == "Profiles") and not CONFIG.FIXED_KEY[key] then
				local icon, tip = PageMeta(key)
				local new
				if key == "Home" then
					new = homeNew
				elseif key ~= "Profiles" then
					new = p.new
				end
				anyNew = anyNew or new
				entries[#entries + 1] = { key = key, text = PageTitle(key), icon = icon, tip = tip, new = new or nil,
					module = p and p.def.module or nil }
			end
		end
		-- (Suggestion 1 point 6, 2026-11-04: a group holding one page -- Chat, Quality of Life -- is that page's plain
		-- entry, no header named like it over it) (2.1.52; the user, 2026-11-14, of Buffs & Debuffs and Chat standing
		-- 10 apart from their neighbours: "not alligned like the rest is", then the pick "B: as categories" of
		-- configurator-sidelist-sketch) that entry is drawn as the categories are -- W.NavRail's `category`: its
		-- picture and name where a group's emblem and title stand, in gold -- at the list's one pitch
		local title = #entries > 1 and g.title or nil
		if #entries > 0 then
			groups[#groups + 1] = { key = title or entries[1].key or gi, title = title,
				category = (g.title ~= nil and title == nil) or nil,
				collapsible = title ~= nil or nil, entries = entries,
				icon = title and g.icon and ("Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\" .. g.icon) or nil }
		end
	end
	return groups, anyNew and true or false
end

-- the side list's icon: the widgets' framed icon, with the kit the rim every
-- window's buttons wear (the Button Border, as the old icon strip's)
local function NavIcon(row, size, skin)
	return W.IconBox(row, size, nil, skin)
end

-- the list an entry stands in: the fixed entries' (over the search box) or the grouped one
function CONFIG.RailOf(key)
	return CONFIG.FIXED_KEY[key] and window.fixed or window.rail
end

function CONFIG.RailMarks()
	if not (window and window.rail and window.navEntries) then
		return
	end
	local rail = window.rail
	for key in pairs(window.navEntries) do
		if not CONFIG.FIXED_KEY[key] then
			rail:SetMark(key, CONFIG.MarkOf(key))
		end
	end
	window.marksStale = nil
end

-- The side list's states: a page whose module is off shows it on its icon; each page's mark
local function RefreshNav()
	for key, entry in pairs(window.navEntries) do
		if entry.module then
			CONFIG.RailOf(key):SetState(key, not MelloUI:IsModuleEnabled(entry.module) and "off" or nil)
		end
	end
	CONFIG.RailMarks()
	window.navStale = nil
end

-- The side list's marker on the page on show (`instant`: at once): in the list that holds it, the other one's taken
-- away
function NavFollow(_, instant)
	if not window then
		return
	end
	local key = currentPage
	for _, rail in ipairs({ window.fixed, window.rail }) do
		rail:Select(key and rail.rows[key] and key or nil, instant)
	end
end

-- a side-list entry clicked (the rails' onSelect): a page, or Edit Layout
local function NavClick(_, key)
	if key == "EditLayout" then
		CONFIG.EditLayout()
		return
	end
	if currentPage ~= key then
		MelloUI:PlayUISound("page")
	end
	SelectPage(key)
end
--------------------------------------------------------------------------------
-- Search (0.14.0; user, 2026-09-26: "search box in the next build"): the box
-- at the top of the side list, flat (0.15.0: W.FlatSearch, the own windows'
-- field look). From two letters on, the
-- side list gives its place to what matches (W.NavRail's results): one a
-- row, its breadcrumb over its name (0.15.0: "Unit Frames > Buffs & Debuffs >
-- Layout"; a page of one tab: "Tooltip > Look"), found by its name, its
-- description and hint, where it lies (any case, colour codes left out),
-- the best first -- a name that is the word, then a name that starts with
-- it, then a name with a word that starts with it, then a name holding it,
-- then where it lies, then its description; within each, pages before tabs
-- and picks, those before rows (the likeliest place first) -- the New ones
-- with their tag. A click, or Enter on the one selected (the first; Up and
-- Down move), opens its page, its tab and the pick it needs (the one shown
-- when the row has a setting there, else the pick whose own setting matched
-- the words, else its first), makes its row when the page has not made it
-- yet (a page makes its rows a few a frame), scrolls it under the top of the
-- view and lights it a moment (W.Flash). Escape or an empty box gives the
-- side list back. A fight that starts while the box has the keyboard gives
-- the keyboard back to the game (the text and the results stay).
--
-- What it finds, its index: the layout (0.15.0) -- each page of the side
-- list in its order, its tabs (two or more), its picks ("Windows > Bank",
-- found by the window's own description too), and every row (a row per
-- pick is ONE result, found by each of its settings' names and
-- descriptions: "Target Frame" finds "Buffs & Debuffs On This Frame"; link
-- rows are not results: their target is) -- then Home's Your setup rows and
-- cards (its block names them: HomeSearch), and the top bar's controls. Made on the
-- first search (nothing at login, nothing at the window's first open but
-- the box), kept, and made again at the next search after a module was
-- switched on or off, a profile load's switches too (the 'module' topic,
-- Config_OnModule; results on show stay as they are, the one selected and
-- the list's scroll too; the index's time is counted in the frame's one
-- budget of rows, W.RowBudget, which the new result rows keep to). A row
-- found only at times (`when`) is asked once a search (`turn`), not per
-- keystroke. Once the rail's result rows are made (at most 30, reused by
-- every search after) a keystroke makes no frame and no table (the matches go
-- in one list, sorted in place); nothing runs while nobody types.
--------------------------------------------------------------------------------

local Search = {}
do
-- the box's update (its New tag, W.Badge on its top edge)
local SEARCH_TAG = { }
local HEAD, TOP, HEIGHT = 32, 4, 22   -- the box's strip over the side list (the rail's head), the box in it
-- (its New tag's plate kept clear of the template's clear button: 17 wide,
-- 3 in from the box's right, and a gap)
local CLEAR_ROOM = 24
local PROMPT = "Search options"
local MIN_LETTERS = 2    -- the side list turns into results from this many letters
local MAX_SHOWN = 30     -- results shown (the rest counted in the quiet line)
local JUMP_MARGIN = 8    -- a jump's row under the top of the view (page:RevealAt's)
local TEXT = {
	none = "Nothing found. Try another word.",
	more = "%d more. Type more letters to narrow it down.",
	bar = "Top bar",
	-- Edit Layout found by the words of the mode it replaced in 0.15.0 too
	-- (search words, never shown: no text names the old mode)
	editWords = "unlock windows snap snapping auto position positions reset",
	previewWords = "preview simulate simulation test demo try fight combat behave behaviour",
}
-- (Suggestion 1, point 10, 2026-11-04) what players type for what the options call it: a query word found by every
-- word of its group too, a tier below the word itself -- one table for every page, never a row's own list (English;
-- the index keeps each row's English name with its description). Picked from what found nothing in the walk
-- (absorb found one wrong row; color, alpha, hotkey, hp, castbar none).
local KIN = {
	{ "absorb", "absorbs", "absorption", "shield", "shields", "overshield", "overshields" },
	{ "colour", "colours", "color", "colors" },
	{ "opacity", "alpha", "transparent", "transparency" },
	{ "keybind", "keybinds", "hotkey", "hotkeys", "binding", "bindings" },
	{ "health", "hp" },
	{ "castbar", "castbars", "cast bar" },
	{ "size", "scale", "bigger", "smaller", "larger" },
	{ "move", "moving", "position", "drag", "anchor" },
	{ "hide", "hidden", "invisible", "fade", "fader" },
	{ "debuff", "debuffs", "aura", "auras" },
	{ "buff", "buffs", "aura", "auras" },
}
-- within a tier: what a result opens, the likeliest target first (a page;
-- then a tab or a pick; then a row)
local RANK = { page = 0, tab = 1, pick = 1 }
local ROW_RANK = 2
local Secret = MelloUI.Safe.IsSecret
local find, lower, byte = string.find, string.lower, string.byte

local index          -- the entries (Build), nil until the first search and after a change
local found = {}     -- a search's matches, best first (filled in place)
local nFound = 0
local words = {}     -- the query's words, when it has more than one
local moreLines = {} -- [n] = the quiet line for n more, made once per n
local turn = 0       -- a search's own count: a `when` is asked once in it
local query = nil    -- the last search's text, lower case (a jump's pick: the one whose setting it names)

-- a text as a player reads it: colour codes, textures and line breaks out
-- (most texts have none: returned as they are)
local function Bare(s)
	if type(s) ~= "string" or Secret(s) then
		return nil
	end
	if not find(s, "|", 1, true) then
		return s
	end
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|n", " ")
	return s
end

-- One entry of the index: what the result row shows (`name`, `path`: the
-- rail keeps its end when the row is too narrow for it), its tooltip
-- (`full`, `section`, `tip`), what a search looks in (`lname`; `lplace`: its
-- path and section; `ldesc`: its description and hint), what it opens
-- (`rank`, RANK), its place in the index (`order`, ties keep the side list's
-- order), and a search's `tier` and `score`; `when` (a row found only at
-- times) with the answer of its search (`gateTurn`, `gateOk`)
local function Entry(e, name, path, tip, place, hint)
	local T = MelloUI.Lang.T
	local english = Bare(name) or ""
	name = Bare(T(name)) or ""
	tip = Bare(T(tip))
	place = Bare(T(place))
	e.name, e.path, e.tip, e.section = name, path, tip, place
	e.full = path and (path .. " > " .. name) or name
	e.lname = lower(name)
	e.lplace = lower((path or "") .. " " .. (place or ""))
	e.ldesc = lower((tip or "") .. " " .. (Bare(hint) or "") .. (english ~= name and (" " .. english) or ""))
	e.rank = RANK[e.kind] or ROW_RANK
	e.tier, e.score = 0, 0
	local n = #index + 1
	e.order = n
	index[n] = e
end

-- the words a row is found by beyond its name and description: its hint, and
-- for a row per pick every setting's own name and description
local parts = {}
local function RowWords(r)
	local n = 0
	for _, b in ipairs(r.distinct or EMPTY) do
		local opt = b.opt
		if opt then
			parts[n + 1], parts[n + 2] = opt.name or "", opt.desc or ""
			n = n + 2
		end
	end
	local b = r.b or r.distinct[1]
	if b.opt and type(b.opt.hint) == "string" then
		n = n + 1
		parts[n] = b.opt.hint
	end
	if b.opt and type(b.opt.search) == "string" then
		n = n + 1
		parts[n] = b.opt.search
	end
	local text = table.concat(parts, " ", 1, n)
	for i = 1, n do
		parts[i] = nil
	end
	return text
end

-- a page of the layout: the page, its tabs (two or more), its picks, then
-- every row under its breadcrumb
local function AddLayoutPage(key, nav, group)
	local p = Lay.Get().pages[key]
	if not p then
		return
	end
	local T = MelloUI.Lang.T
	local title = T(p.def.title)
	Entry({ kind = "page", key = key, new = nav.new and true or nil }, p.def.title, T(group), nav.tip)
	local many = #p.tabs > 1
	if many then
		for i, t in ipairs(p.tabs) do
			Entry({ kind = "tab", key = key, tab = i, new = t.new or nil }, t.label or t.name, title)
		end
	end
	for _, pk in ipairs(p.picks or EMPTY) do
		Entry({ kind = "pick", key = key, pick = pk.key }, pk.label, title, pk.desc)
	end
	for _, t in ipairs(p.tabs) do
		local path = many and (title .. " > " .. T(t.label or t.name)) or title
		for _, s in ipairs(t.sections) do
			local crumb = path .. " > " .. T(s.name)
			-- (one look, a designer: a part's tab shows its element's rows too;
			-- they are found once, on the element's own tab)
			for _, r in ipairs((s.element and t.part) and EMPTY or s.rows) do
				-- (a feature's note reaches no setting: nothing to find)
				local b = r.b or (r.distinct and r.distinct[1])
				if b then
					local tip = (b.kind == "module" and b.mod.desc) or (b.opt and b.opt.desc) or nil
					-- (a renamed row's old name: found as well as by its own, `search`)
					local old = b.opt and type(b.opt.search) == "string" and lower(b.opt.search) or nil
					Entry({ kind = "option", key = key, row = r, new = r.new and true or nil, lsearch = old }, r.name, crumb,
						tip, nil, RowWords(r))
				end
			end
		end
	end
end

-- Home's own rows (its block's HomeSearch hands them over)
local function AddHome(part, name, tip, new, when, also)
	Entry({ kind = "part", key = "Home", part = part, when = when, new = new ~= nil and MelloUI:IsNew(new) or nil },
		name, "Home", tip, nil, also)
end

-- (the top bar's Edit Layout: a result while its button is there)
local function EditLayoutThere()
	return type(MelloUI.StartEditLayout) == "function"
end

local function Build()
	index = {}
	for _, g in ipairs(window.navGroups) do
		for _, nav in ipairs(g.entries) do
			local new = nav.new and true or nil
			if nav.key == "Home" then
				Entry({ kind = "page", key = "Home", new = new }, nav.text, nil, nav.tip)
				HomeSearch(AddHome)
			elseif nav.key == "Profiles" or nav.key == "Supporters" or nav.key == "Addons" then
				Entry({ kind = "page", key = nav.key, new = new }, nav.text, nil, nav.tip)
			elseif nav.key ~= "EditLayout" then   -- (Edit Layout: the entry below)
				AddLayoutPage(nav.key, nav, g.title)
			end
		end
	end
	-- the side column's Edit Layout (its tooltip's texts, and the old mode's words; found while it is there: `when`)
	local edit = window.parts.edit or CONFIG.EditTexts()
	Entry({ kind = "bar", part = "edit", when = EditLayoutThere, new = window.editNew or nil }, edit.melloTipTitle,
		MelloUI.Lang.T(TEXT.bar), edit.melloTipBody, nil, TEXT.editWords)
	-- the footer's Preview (0.17.0)
	local preview = window.parts.preview
	Entry({ kind = "bar", part = "preview", new = MelloUI:IsNew(preview.melloNew) or nil }, preview.melloTipTitle,
		MelloUI.Lang.T(TEXT.bar), preview.melloTipBody, nil, TEXT.previewWords)
end

-- 1: `s` starts with `q`; 2: a word in it does; 3: it holds `q` (lower case)
local function NameTier(s, q)
	local at = find(s, q, 1, true)
	if not at then
		return nil
	end
	if at == 1 then
		return 1
	end
	repeat
		local b = byte(s, at - 1)
		if not ((b >= 48 and b <= 57) or (b >= 97 and b <= 122)) then
			return 2
		end
		at = find(s, q, at + 1, true)
	until not at
	return 3
end

-- An entry's tier for the query (lower is better), nil when it does not
-- match: its name is the query (0), else its name (NameTier), where it lies
-- (4), its description (5). A query of more words: the whole of it in the
-- name first, else every word somewhere (the worst place any of them is
-- found)
local function Tier(e, q, nWords)
	if e.lname == q then
		return 0
	end
	local t = NameTier(e.lname, q)
	if t then
		return t
	end
	if e.lsearch and find(e.lsearch, q, 1, true) then
		return 3   -- (its old name holds the whole query: as a name of many words)
	end
	if nWords <= 1 then
		if find(e.lplace, q, 1, true) then
			return 4
		end
		return find(e.ldesc, q, 1, true) and 5 or nil
	end
	t = 3
	for i = 1, nWords do
		local w = words[i]
		if not find(e.lname, w, 1, true) then
			if find(e.lplace, w, 1, true) then
				if t < 4 then
					t = 4
				end
			elseif find(e.ldesc, w, 1, true) then
				t = 5
			else
				return nil
			end
		end
	end
	return t
end

-- a word's kin (KIN), the table made at the first search that asks
local kinOf = nil
local function KinOf(w)
	if not kinOf then
		kinOf = {}
		local have = {}   -- [word] = { [kin] = true }: a word in two groups (aura) keeps each kin once
		for _, group in ipairs(KIN) do
			for _, word in ipairs(group) do
				local list = kinOf[word] or {}
				kinOf[word] = list
				have[word] = have[word] or {}
				for _, other in ipairs(group) do
					if other ~= word and not have[word][other] then
						have[word][other] = true
						list[#list + 1] = other
					end
				end
			end
		end
	end
	return kinOf[w]
end

-- where one word lies in an entry: its name (3), its place (4), its description (5)
local function Place(e, w)
	if find(e.lname, w, 1, true) then
		return 3
	end
	if find(e.lplace, w, 1, true) then
		return 4
	end
	return find(e.ldesc, w, 1, true) and 5 or nil
end

-- An entry Tier did not match, found by kin (a tier below): the query's kin (one word), or each word as itself or by
-- its kin (more words; the worst place counted)
local function KinTier(e, q, nWords)
	if nWords <= 1 then
		local kin, best = KinOf(q), nil
		for i = 1, kin and #kin or 0 do
			local t = Tier(e, kin[i], 0)
			if t and (not best or t < best) then
				best = t
			end
		end
		return best and best + 1
	end
	local worst = 3
	for i = 1, nWords do
		local w = words[i]
		local t = Place(e, w)
		if not t then
			local kin = KinOf(w)
			for j = 1, kin and #kin or 0 do
				local k = Place(e, kin[j])
				if k and (not t or k + 1 < t) then
					t = k + 1
				end
			end
		end
		if not t then
			return nil
		end
		if t > worst then
			worst = t
		end
	end
	return worst
end

-- the query has kin to look for (asked once a search, not per entry)
local function HasKin(q, nWords)
	if nWords <= 1 then
		return KinOf(q) ~= nil
	end
	for i = 1, nWords do
		if KinOf(words[i]) then
			return true
		end
	end
	return false
end

local function ByScore(a, b)
	return a.score < b.score
end

-- a row found only at times: asked once a search (`turn`), its answer kept
-- for the search's other keystrokes
local function Gate(e)
	local when = e.when
	if when == nil then
		return true
	end
	if e.gateTurn ~= turn then
		e.gateTurn, e.gateOk = turn, when(turn) and true or false
	end
	return e.gateOk
end

-- The matches, best first, into `found` (in place); how many. The score: the
-- tier, then what it opens (RANK), then the index's order (fewer than 10000
-- entries)
local function Match(q, nWords)
	local n = 0
	local kin = HasKin(q, nWords)
	for i = 1, #index do
		local e = index[i]
		local t = Tier(e, q, nWords)
		if not t and kin then
			t = KinTier(e, q, nWords)
		end
		if t and Gate(e) then
			e.tier = t
			e.score = (t * 4 + e.rank) * 10000 + e.order
			n = n + 1
			found[n] = e
		end
	end
	for i = n + 1, nFound do
		found[i] = nil
	end
	nFound = n
	if n > 1 then
		table.sort(found, ByScore)
	end
	return n
end

-- the query: the box's text in lower case, trimmed, and its words when it
-- has more than one; nil under MIN_LETTERS
local function Query(text)
	if Secret(text) or type(text) ~= "string" then
		return nil, 0
	end
	local q = lower(text):match("^%s*(.-)%s*$")
	if #q < MIN_LETTERS then
		return nil, 0
	end
	local n = 0
	if find(q, " ", 1, true) then
		for w in q:gmatch("%S+") do
			n = n + 1
			words[n] = w
		end
	end
	for i = n + 1, #words do
		words[i] = nil
	end
	return q, n
end

-- the result rows the frame's budget left, on the next frames
local function MoreRows(rail)
	if rail:MoreResults() then
		MelloUI.Kit:NextFrame(rail, MoreRows)
	end
end

-- the quiet line under the results: nothing found, or how many more
local function NoteFor(n)
	if n == 0 then
		return TEXT.none
	end
	if n <= MAX_SHOWN then
		return nil
	end
	local more = n - MAX_SHOWN
	local line = moreLines[more]
	if not line then
		line = MelloUI.Lang.F(TEXT.more, more)
		moreLines[more] = line
	end
	return line
end

function Search.Run(text)
	local rail = window and window.rail
	if not rail then
		return
	end
	local q, nWords = Query(text)
	if not q then
		if rail.resultsShown then
			rail:HideResults()
		end
		return
	end
	query = q
	if not rail.resultsShown then
		turn = turn + 1   -- (a new search: its gates asked again)
	end
	if not index then
		-- (the index is this frame's work too: the new result rows get what
		-- it leaves of the frame's one budget of rows)
		local t = debugprofilestop()
		Build()
		W.RowBudget.Spent(debugprofilestop() - t)
	end
	local n = Match(q, nWords)
	if rail:ShowResults(found, math.min(n, MAX_SHOWN), NoteFor(n)) then
		MelloUI.Kit:NextFrame(rail, MoreRows)
	end
end

-- the index made again at the next search (a module switched on or off, by
-- hand or by a profile load); results on show stay as they are, the one
-- selected and the list's scroll too (review of the search box, 2026-09-26:
-- searched again, a switch flipped from a result sent the marker back to the
-- first), their entries still good for a click
function Search.Stale()
	index = nil
	turn = turn + 1
end
-- (the languages: the quiet lines made in the language in use, let go at a switch)
function Search.Relang()
	wipe(moreLines)
end
-- the gates asked again at the next keystroke ('backup': the copy written,
-- removed or brought back)
function Search.Recheck()
	turn = turn + 1
end

-- the box emptied and the side list back at once (the window shown again,
-- the tour)
function Search.Clear()
	local box = window and window.search
	if not box then
		return
	end
	box:ClearFocus()
	-- (true when there was something to clear: the window's Escape steps)
	local cleared = false
	if window.rail.resultsShown then
		window.rail:HideResults(true)
		cleared = true
	end
	local text = box:GetText()
	if Secret(text) or (text ~= nil and text ~= "") then
		box:SetText("")
		cleared = true
	end
	return cleared
end

-- where a frame of the page lies under the page's top, from its anchors (each
-- a top point on its parent's top: Home's cards and rows, the Profiles
-- page's parts), nil when they do not say
local function TopIn(page, f)
	local y = 0
	for _ = 1, 12 do
		if f == page then
			return y
		end
		local point, rel, relPoint, _, oy = f:GetPoint(1)
		oy = Num(oy)
		if not (oy and rel and rel == f:GetParent() and type(point) == "string" and type(relPoint) == "string"
			and point:find("^TOP") and relPoint:find("^TOP")) then
			return nil
		end
		y = y - oy
		f = rel
	end
	return nil
end

-- the pick a row's result opens: the one shown when the row has a setting
-- there, else the pick whose own setting the words name, else the first
-- that has one
local function PickFor(page, r)
	if EntryLive(page, r, page.pick) then
		return page.pick
	end
	local first = nil
	for _, pk in ipairs(page.lay.picks) do
		if EntryLive(page, r, pk.key) then
			first = first or pk.key
			local b = r.keys and r.keys[pk.key]
			local opt = b and b.opt
			if query and opt and (find(lower(opt.name or ""), query, 1, true) or find(lower(opt.desc or ""), query, 1, true)) then
				return pk.key
			end
		end
	end
	return first
end

-- a result chosen: the page (or tab, pick or row) opened and brought into view
local function Jump(e)
	local kind = e.kind
	MelloUI:PlayUISound("page")
	if kind == "bar" then
		local part = window.parts[e.part]
		if part then
			W.Flash(part)
		end
		return
	end
	-- (Suggestion 1: a search's jump shows the way back too, as a link's does -- CONFIG.Came)
	local from = CONFIG.Leaving(pages[currentPage])
	local page, onShow = ShowPage(e.key)
	if not page then
		return
	end
	if kind == "tab" then
		-- (2.1.84, a designer's one scroll: its layout tabs by their names -- a frame's own tab, a part's block on
		-- it, DUI.OpenTab; elsewhere a layout tab is the page's tab of the same number)
		local t = page.dui and page.lay and page.lay.tabs[e.tab]
		if t then
			page.dui.OpenTab(page, t.name, onShow)
		else
			local sec = page.sections[e.tab]
			if sec and page.current ~= sec then
				page:Select(sec, onShow)
			end
			page.pager:ScrollTo(0, not onShow)
		end
	elseif kind == "pick" then
		page:SetPick(e.pick)
		page.pager:ScrollTo(0, not onShow)
	elseif kind == "option" then
		if page.SetPick then
			page:SetPick(PickFor(page, e.row))
		end
		RevealRow(page, e.row, onShow)
	elseif kind == "part" then
		local part = HomePart(page, e.part)
		if part then
			local y = TopIn(page, part)
			if y then
				page.pager:ScrollTo(math.max(0, y - JUMP_MARGIN), not onShow)
			end
			W.Flash(part)
		end
	elseif onShow then
		page.pager:ScrollTo(0, false)
	end
	NavFollow(true)
	CONFIG.Came(from)
end

-- the box's and the results' handlers (one function each)
Search.Changed = Shared("OnTextChanged on the configurator's search box", function(self)
	Search.Run(self:GetText())
end, "script")
Search.Enter = Shared("OnEnterPressed on the configurator's search box", function(self)
	self:ClearFocus()
	local e = window.rail:Result()
	if e then
		Jump(e)
	end
end, "script")
Search.Escape = Shared("OnEscapePressed on the configurator's search box", function(self)
	self:ClearFocus()
	local text = self:GetText()
	if Secret(text) or (text ~= nil and text ~= "") then
		self:SetText("")   -- (its OnTextChanged gives the side list back)
	end
end, "script")
Search.Arrow = Shared("OnArrowPressed on the configurator's search box", function(_, key)
	if key == "UP" then
		window.rail:MoveResult(-1)
	elseif key == "DOWN" then
		window.rail:MoveResult(1)
	end
end, "script")
-- A fight that starts while the box has the keyboard: the keyboard given back
-- to the game at once (moving, casting), the text and the results left as
-- they are. The box takes the event only while it has the keyboard (its
-- focus scripts): nothing waits on it otherwise (review of the search box,
-- 2026-09-26)
Search.Focus = Shared("OnEditFocusGained on the configurator's search box", function(self)
	self:RegisterEvent("PLAYER_REGEN_DISABLED")
end, "script")
Search.Unfocus = Shared("OnEditFocusLost on the configurator's search box", function(self)
	self:UnregisterEvent("PLAYER_REGEN_DISABLED")
end, "script")
Search.Fight = Shared("OnEvent on the configurator's search box (a fight starts)", function(self)
	self:ClearFocus()
end, "script")
-- a result clicked (the rail's onResult)
function Search.Pick(_, e)
	if window.search then
		window.search:ClearFocus()
	end
	Jump(e)
end
-- (tests: the index as it stands, nil before the first search)
function Search.Index()
	return index
end

-- The box, made with the side list (CreateWindow: the rail's head strip,
-- Search.HEAD tall): the game's search box, flat in both looks (W.FlatSearch,
-- 0.15.0), its New tag on its top edge, clear of its clear button. Nothing
-- else of the search is made then: the index at the first search, the result
-- rows with the first results.
Search.HEAD = HEAD
function Search.MakeBox(rail, skin)
	local search = CreateFrame("EditBox", nil, rail.head, "SearchBoxTemplate")
	search:SetPoint("TOPLEFT", rail.head, "TOPLEFT", 6, -TOP)
	search:SetPoint("TOPRIGHT", rail.head, "TOPRIGHT", -2, -TOP)
	search:SetHeight(HEIGHT)
	search:SetAutoFocus(false)
	search:SetMaxLetters(40)
	W.Paint(search, C.text, "text")   -- (what is typed, in the palette's text colour)
	if search.Instructions then
		search.Instructions:SetText(MelloUI.Lang.T(PROMPT))
	end
	Perf.HookScript(search, "OnTextChanged", Search.Changed)
	Perf.SetScript(search, "OnEnterPressed", Search.Enter)
	Perf.SetScript(search, "OnEscapePressed", Search.Escape)
	Perf.SetScript(search, "OnArrowPressed", Search.Arrow)
	-- (the template's own focus scripts kept: hooked)
	Perf.HookScript(search, "OnEditFocusGained", Search.Focus)
	Perf.HookScript(search, "OnEditFocusLost", Search.Unfocus)
	Perf.SetScript(search, "OnEvent", Search.Fight)
	search.newTag = W.Badge(search, SEARCH_TAG.new, CLEAR_ROOM)
	W.FlatSearch(search)
	window.search = search
	return search
end
end   -- (the Search block)

-- the top bar's tooltips (one handler; its texts read from the control:
-- `melloTipTitle`, `melloTipBody`), painted by the widgets' one tooltip
-- (W.ShowTooltip)
local BarEnter = Shared("OnEnter on the configurator's top bar", function(self)
	-- (Suggestion 1, point 12: none while the control's own list is open -- the Preview's -- it lay over the list)
	if self.melloNoTip and self.melloNoTip() then
		return
	end
	-- (under the control, over the page: the bar runs along the window's top)
	W.ShowTooltip(self, self.melloTipTitle or "", self.melloTipBody, nil, "ANCHOR_BOTTOM")
end, "script")
local function BarTip(control, title, body)
	control.melloTipTitle, control.melloTipBody = title, body
	Perf.HookScript(control, "OnEnter", BarEnter)
	Perf.HookScript(control, "OnLeave", W.TipLeave)
end

-- Edit Layout (0.15.0, the top bar's button where the look's old window
-- opened): the interface moved and sized on the screen itself
-- (Core/EditLayout.lua; the one place to move things, it replaced the old
-- Layout group of Unlock the Windows, Auto Snapping and Reset positions).
-- The button shows only while MelloUI.StartEditLayout is there (a file an
-- update adds: loaded after a full restart); Install… closes up to the
-- close button otherwise. Its tooltip is Edit Layout's own text
-- (MelloUI.EditLayout.TEXT.desc) when it gives one. /mello edit is its
-- slash command (below).
local EDIT_LAYOUT = { name = "Edit Layout",
	desc = "Move and size MelloUI's windows and bars on the screen itself. Closes the configurator while you edit." }
local EditLayoutClick = Shared("OnClick on the configurator's Edit Layout", function()
	if type(MelloUI.StartEditLayout) == "function" then
		MelloUI:StartEditLayout("configurator")
	end
end, "script")
-- Preview (0.17.0; the user, 2026-10-01: "preview opens the preview menu
-- and i can click different stuff to check it out individually"): its list
-- (Core/Preview.lua) -- a fight alone or in a group, or one part at a time,
-- played as a short scene. The configurator steps aside while it plays and
-- comes back after.
local PREVIEW = { name = "Preview",
	desc = "See how your interface behaves in a fight, with made-up numbers: resting, the fight, after it. "
		.. "A fight alone or in a group, or one part at a time (the fades, the reminders, the widget column, "
		.. "party frames, the meter, Combat Text, Gains). Out of combat only; Stop ends it." }
-- (its list open: its tooltip away, and none while the list stays open -- BarEnter's melloNoTip)
function CONFIG.PreviewListShown()
	local P = MelloUI.Preview
	return P and P.MenuShown and P:MenuShown() or false
end
local PreviewClick = Shared("OnClick on the configurator's Preview", function(button)
	if MelloUI.Preview then
		MelloUI.Preview:ToggleMenu(button, shell)
		if CONFIG.PreviewListShown() and GameTooltip:GetOwner() == button then
			GameTooltip:Hide()
		end
	end
end, "script")

local CloseClick = Shared("OnClick on the configurator's close button", function()
	window:Hide()
end, "script")

-- On every show: the side list's states (marked stale while it was closed),
-- the shell laid as the look has it and its foot line read; the page on show
-- is brought in line by SelectPage, which every open calls. (Its own script,
-- set before the shell's hooks: the shell's look check, fit and sound come
-- after it.)
local Window_OnShow = Shared("OnShow on the configurator", function()
	-- (a search left in the box when it closed: the side list back, at once)
	Search.Clear()
	-- (Edit Layout's entry while MelloUI.StartEditLayout is there: a file an update adds, loaded after a full restart)
	if (window.fixed.rows.EditLayout ~= nil) ~= (type(MelloUI.StartEditLayout) == "function") then
		window.layNav()
		Search.Stale()
	end
	if window.navStale then
		RefreshNav()
	end
	CONFIG.Lay()
	if window.fontsStale then
		window.fontsStale = nil
		CONFIG.Relabel()   -- (the fonts changed while it was closed: the foot fitted again; its last line reads the foot)
	else
		CONFIG.SideFootRefresh()
	end
	-- (the look's motion over the painting: Core/ConfigMotion.lua)
	MelloUI.ConfigMotion:Show(window, shell:Look())
	MelloUI:Fire("configurator", true)
end, "script")

local Window_OnHide = Shared("OnHide on the configurator", function()
	MelloUI.ConfigMotion:Hide()
	CONFIG.CloseCog()
	MelloUI:Fire("configurator", false)
end, "script")

-- set while OpenConfig shows the window: a look switch at that show leaves
-- the page to OpenConfig's own SelectPage (one page made, not two)
local opening = false

-- The page on show when the look switches with the window open and the other
-- look's set has no such page yet: made on the frame after the switch, never
-- in it (review of the configurator build, 2026-09-25: the switch's frame
-- already holds the shell's reps, its dressing made at the kit's first switch
-- on and the other windows' look switches; the page, the largest one when the
-- reskin is switched on its own page, is then a first open in a frame of its
-- own). Meanwhile the old look's page is hidden (nothing drawn in the wrong
-- look); the new one fades in. false: made in the switch's frame, at once.
local LOOK_PAGE_LATER = true
local function LookPage()
	if window:IsShown() and currentPage and window.pager:Current() ~= pages[currentPage] then
		SelectPage(currentPage)
	end
end

-- The look switched (the shell's OnKit, after its own parts; a Default /
-- Modern switch too, `on` unchanged): the pages' look, the shell laid as the
-- look has it (CONFIG.Lay), and the other look's set of pages, the page on
-- show taken up in it (at once when that set has it, else LookPage)
local function Config_OnKit(s, on)
	KIT = on and MelloUI.Kit or nil
	SKIN = on and s or nil
	pages, building = pagesBy[on], buildingBy[on]
	CONFIG.Lay()
	if window:IsShown() then
		MelloUI.ConfigMotion:Show(window, s:Look())
	end
	W.ClosePictureMenu(window)
	if not currentPage or opening then
		return
	end
	local K = MelloUI.Kit
	if pages[currentPage] or not (LOOK_PAGE_LATER and K and K.NextFrame) then
		SelectPage(currentPage, true)
		return
	end
	local old = window.pager:Current()
	if old then
		old:Hide()   -- (the pager shows it again when it is chosen again)
	end
	K:NextFrame("Config look page", LookPage)
end

-- the bus, taken at the first open (owner "Config"): each returns at once
-- while the window is closed, after marking what its next show brings in
-- line. A setting changed anywhere (a row, a slider dragged, a profile, the
-- game's own chat Background slider, a bulk write) marks the pages stale and
-- refreshes the page on show once, on the next frame (AskPageRefresh)
local function Config_OnSetting()
	window.marksStale = true
	AskPageRefresh()
	MelloUI.ConfigMotion:Refresh()   -- (Reduce Motion switched while it is open)
end
local function Config_OnModule(name, enabled)
	Search.Stale()   -- (the search's index made again at its next search)
	if not window:IsShown() then
		window.navStale = true
		AskPageRefresh()
		return
	end
	for key, entry in pairs(window.navEntries) do
		if entry.module == name then
			CONFIG.RailOf(key):SetState(key, not enabled and "off" or nil)
		end
	end
	window.marksStale = true
	-- (rows wake or sleep with a module: the page on show on the next frame)
	AskPageRefresh()
end
-- 'palette' (the palette or the Kit Colours changed; unlike the painted
-- regions' own listener, a same-table Fire counts too: a Kit Colours change
-- writes Your setup's label again, and the Profiles page's colour codes are
-- text, not painted regions): the lists a palette renames in place made again
-- (the Kit Colours), the page on show refreshed while the window is shown; a
-- closed window's next show refreshes its page anyway
local function Config_OnPalette()
	RelistPages()
	if window:IsShown() then
		MelloUI:RefreshConfig()
	end
end
-- 'fonts' (a Font Style or a font size changed): every built page's header
-- and tab row are laid again (Home's What's new and Help too: page.relay),
-- on its next show or tab click; the page on show at once
-- (2.1.116, room for large text) the foot too: its buttons, its Language box and its version line are fitted
-- again (CONFIG.Relabel), and the page's controls read again (a dropdown fits its value: W.MeasureStamp) -- a
-- size slider moved with the window up made the texts larger and laid nothing (seen in the client at 150 %: the
-- version under the numbers, "Engl...", "Reset this page" out of its button). Once a frame however many steps the
-- slider took; a closed window: at its next show (Window_OnShow)
local function Config_FontsFit()
	window.fontsAsked = nil
	if window:IsShown() then
		CONFIG.Relabel()
	else
		window.fontsStale = true
	end
end
local function Config_OnFonts()
	for _, set in pairs(pagesBy) do
		for _, page in pairs(set) do
			page.tabsStale = true
		end
	end
	local page = currentPage and pages[currentPage]
	if page and window:IsShown() and window.pager:Current() == page then
		page:LayTabs()
		if page.current then
			PageHeight(page, page.current)
		end
	end
	if not window.fontsAsked then
		window.fontsAsked = true
		C_Timer.After(0, Config_FontsFit)
	end
	AskPageRefresh()
end

-- 'language' (the Language dropdown, Core.lua's Languages section): every text made again in the language now in use -- the
-- pages of both looks (each made again at its next show, as a look switch's other set is; the old pages' frames stay
-- hidden until a /reload), the layout's lines, the side list, the top line and the search; the page on show at once
local function Config_OnLanguage()
	W.ClosePictureMenu(window)
	for _, set in pairs(pagesBy) do
		-- Hide every old page before clearing its set; removing keys during pairs can skip pages.
		for _, page in pairs(set) do
			page:Hide()
			-- The page title and flavour live in window.head, outside the page frame.
			if page.head then
				page.head:Hide()
			end
		end
		wipe(set)
	end
	for _, set in pairs(buildingBy) do
		wipe(set)
	end
	Lay.Relang()
	Lay.WipeLines()
	Search.Relang()
	Search.Clear()
	Search.Stale()
	window.layNav()
	RefreshNav()
	CONFIG.Relabel()
	CONFIG.Lay()
	if currentPage then
		SelectPage(currentPage, true)
	end
end

-- The window's parts for the guided tour (Core/Tutorial.lua): one table,
-- made with the window (MelloUI:ConfigTour). A name that is not a page is
-- taken as a /mello word (a module's name: the page it lives on)
local function TourKey(name)
	if pages[name] or name == "Home" or name == "Profiles" or name == "Supporters" or name == "Addons"
		or Lay.Get().pages[name] then
		return name
	end
	return Lay.Word(name) or name
end
local function TourSelect(name)
	SelectPage(TourKey(name), true)
	-- (the tour shows the side list, never a search's results: every step
	-- comes through here, the side list's own step too)
	Search.Clear()
end
local function TourPage(name)
	return pages[TourKey(name)]
end
local function TourPart(name)
	return window.parts[name]
end
local function TourNav(key)
	Search.Clear()   -- (the side list, not a search's results)
	return CONFIG.RailOf(TourKey(key)):Reveal(TourKey(key))
end
-- a part of the page on show brought into view: the page JUMPS so the part
-- sits 60 below its top (a tip never anchors to a moving part); a part
-- outside the page on show moves nothing
local function TourScrollTo(target)
	local pager = window.pager
	local page = pager:Current()
	if not (page and type(target) == "table" and target.GetTop and pager:Contains(target)) then
		return
	end
	local pageTop, top = Num(page:GetTop()), Num(target:GetTop())
	if not (pageTop and top) then
		return
	end
	pager:ScrollTo(math.max(0, pageTop - top - 60), true)
end

--------------------------------------------------------------------------------
-- The shell's parts (1.2.4; CONFIG): made with the window (CreateWindow), laid by the look on show (CONFIG.Lay: at
-- the build, every show and every look switch -- each painting's areas a little different)
--------------------------------------------------------------------------------
do
	local ICONS = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\"
	local FooterResetClick = Shared("OnClick on the configurator's footer Reset this page", function(self)
		local page = currentPage and pages[currentPage]
		if page and page.canReset then
			self.melloPage = page
			CONFIG.RESET.click(self)
		end
	end, "script")
	-- (no Reload UI, the sketch's: the game blocks a reload MelloUI's code asks for -- Core/EditModeLayout.lua's
	-- AskReload; the player's own /reload is allowed)
	local FOOT_TEXT = { install = "Install…", close = "Close", cpu = "CPU %s ms", memory = "%.1f MB", version = "MelloUI %s",
		footTip = "MelloUI's share of each frame (its average this session) and the memory it holds, read when the "
			.. "configurator opens." }
	CONFIG.TEXT = FOOT_TEXT

	-- Edit Layout from the side column (its fixed entry)
	function CONFIG.EditLayout()
		EditLayoutClick()
	end
	-- its texts for the search while its entry is not there (the entry carries them: LayNav)
	function CONFIG.EditTexts()
		return { melloTipTitle = MelloUI.Lang.T(EDIT_LAYOUT.name), melloTipBody = EDIT_LAYOUT.desc }
	end

	-- the fixed entries over the search box (CONFIG.FIXED): Edit Layout while it is there, then the pages
	function CONFIG.FixedGroup()
		local lay = Lay.Get()
		local entries = {}
		for _, key in ipairs(CONFIG.FIXED) do
			if key == "EditLayout" then
				if type(MelloUI.StartEditLayout) == "function" then
					entries[#entries + 1] = { key = key, text = MelloUI.Lang.T(EDIT_LAYOUT.name), icon = ICONS .. "btn_unlocked",
						tip = EDIT_LAYOUT.desc, new = window.editNew or nil }
				end
			else
				local p = lay.pages[key]
				local icon, tip = PageMeta(key)
				local new = (key == "Home" and HomeNew()) or (p and p.new)
					or (key == "Addons" and MelloUI:IsNew(CONFIG.ADDONS_META.new)) or nil
				entries[#entries + 1] = { key = key, text = PageTitle(key), icon = icon, tip = tip, new = new or nil,
					module = p and p.def.module or nil }
			end
		end
		return { key = "fixed", entries = entries }
	end

	-- the header: the page's own holder (page.head) over it, the close at its top right
	local function Header()
		local head = CreateFrame("Frame", nil, window)
		head:SetFrameLevel(window:GetFrameLevel() + 6)   -- (over the shell's drag band)
		window.head = head
		local close = W.CloseButton(head, shell)
		close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -14, -12)
		Perf.SetScript(close, "OnClick", CloseClick)
		return close
	end

	-- the footer: Reset this page on the left, Language, Preview, Install… and Close on the right
	local function Footer()
		local foot = CreateFrame("Frame", nil, window)
		foot:SetFrameLevel(window:GetFrameLevel() + 6)
		window.foot = foot
		local R = CONFIG.RESET
		local reset = W.Button(foot, R.text, R.width, shell, { onClick = FooterResetClick })
		BarTip(reset, R.text, R.tip)
		local close = W.Button(foot, FOOT_TEXT.close, 120, shell, { gold = true, onClick = CloseClick })
		local install = W.Button(foot, "Install…", 110, shell, { onClick = InstallClick })
		BarTip(install, "Install…", "The installer: a setup for the whole interface in a few steps, fitted to this screen. "
			.. "Closes the configurator while it runs.")
		local preview = W.Button(foot, PREVIEW.name, 110, shell, { onClick = PreviewClick })
		preview.newTag, preview.melloNew = W.ButtonTag(preview, PREVIEW.new), PREVIEW.new
		BarTip(preview, PREVIEW.name, PREVIEW.desc)
		preview.melloNoTip = CONFIG.PreviewListShown
		-- Language (2026-10-20, the user's pick A): its label, its New tag and the box; each language in its own
		-- words (`own`: never looked up); the choice is the player's own, at the DB's root (Core.lua's Languages),
		-- never a profile's
		local Lang = MelloUI.Lang
		local values = {}
		for i, l in ipairs(Lang.LIST) do
			values[i] = { value = l.code, label = l.name, own = true }
		end
		local LANG = { skin = shell, default = Lang.TEXT.label, tooltip = Lang.TEXT.tip }
		local language
		language = W.Dropdown(foot, 118, function()
			return Lang:Want()
		end, function(code)
			if Lang:Choose(code) == "reload" then
				MelloUI:Announce(Lang.T(Lang.TEXT.reload))
				MelloUI:Print(Lang.T(Lang.TEXT.reload))
			end
			language:Refresh()
		end, values, LANG)
		local languageLabel = Text(foot, "GameFontNormal", Lang.TEXT.label, C.text)
		languageLabel.newTag = W.NewTag(foot, languageLabel, LANG.new)
		return { resetPage = reset, footClose = close, install = install, preview = preview,
			language = language, languageLabel = languageLabel }
	end

	-- the side column's foot line: the version on the left, MelloUI's share of the frame and its memory on the right
	-- (read on each show: the profiler's session average, the memory at most once a minute -- reading it walks every
	-- addon's heap)
	local MEMORY_GAP = 60
	CONFIG.SIDE_FOOT_GAP = 8   -- (the version's end to the numbers' start, at least)
	local function SideFoot()
		local foot = CreateFrame("Frame", nil, window)
		foot:SetFrameLevel(window:GetFrameLevel() + 6)
		foot:SetHeight(CONFIG.SIDE_FOOT)
		local version = Text(foot, "GameFontHighlightSmall", nil, C.sub)
		version:SetPoint("LEFT", foot, "LEFT", 0, 0)
		local stats = Text(foot, "GameFontHighlightSmall", nil, C.sub)
		stats:SetPoint("RIGHT", foot, "RIGHT", 0, 0)
		stats:SetJustifyH("RIGHT")
		foot:EnableMouse(true)
		BarTip(foot, "MelloUI", FOOT_TEXT.footTip)
		window.sideFoot, foot.version, foot.stats = foot, version, stats
	end

	-- the loaded MelloUI addons (the core, its feature addons, the Companion)
	local function Own(name)
		return name == "MelloUI" or (type(name) == "string" and name:find("^MelloUI_") ~= nil)
	end
	local function EachLoaded(fn)
		local A = rawget(_G, "C_AddOns")
		if not (A and A.GetNumAddOns and A.GetAddOnInfo and A.IsAddOnLoaded) then
			return
		end
		for i = 1, A.GetNumAddOns() do
			local ok, name = pcall(A.GetAddOnInfo, i)
			if ok and Own(name) and A.IsAddOnLoaded(name) then
				fn(name)
			end
		end
	end

	function CONFIG.SideFootRefresh()
		local foot = window.sideFoot
		if not foot then
			return
		end
		foot.version:SetText(MelloUI.Lang.F(FOOT_TEXT.version, tostring(MelloUI.version or "")))
		local P, E = rawget(_G, "C_AddOnProfiler"), rawget(_G, "Enum")
		local metric = E and E.AddOnProfilerMetric and E.AddOnProfilerMetric.SessionAverageTime
		local ms
		if P and P.GetAddOnMetric and metric then
			ms = 0
			EachLoaded(function(name)
				local ok, v = pcall(P.GetAddOnMetric, name, metric)
				v = ok and Num(v)
				if v then
					ms = ms + v
				end
			end)
		end
		local now = GetTime()
		if not (foot.memoryAt and now - foot.memoryAt < MEMORY_GAP) and UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
			foot.memoryAt = now
			pcall(UpdateAddOnMemoryUsage)
			local kb = 0
			EachLoaded(function(name)
				local ok, v = pcall(GetAddOnMemoryUsage, name)
				v = ok and Num(v)
				if v then
					kb = kb + v
				end
			end)
			foot.kb = kb
		end
		local parts = {}
		if ms then
			parts[#parts + 1] = MelloUI.Lang.F(FOOT_TEXT.cpu, string.format("%.2f", ms))
		end
		if foot.kb then
			parts[#parts + 1] = string.format(FOOT_TEXT.memory, foot.kb / 1024)
		end
		foot.stats:SetText(table.concat(parts, "  ·  "))
		-- (2.1.116, room for large text: at 130 % text the version lay under the numbers) the two side by side in the
		-- foot's width (CONFIG.Lay: the side column's less 18 and 14), both drawn smaller before they would meet; still
		-- too long at the smallest: the numbers give way from their left (the CPU's, then the memory's), the version
		-- stays (the foot's tooltip names the numbers)
		local spec = shell and shell:PaintingSpec()
		if spec then
			local room = spec.side - 18 - 14
			for drop = 1, #parts + 1 do
				local _, fits = W.FitTexts(room, CONFIG.SIDE_FOOT_GAP, nil, foot.version, foot.stats)
				if fits then
					break
				end
				foot.stats:SetText(table.concat(parts, "  ·  ", drop + 1))
			end
		end
	end

	-- the parts made with the window (CreateWindow)
	function CONFIG.Build()
		local close = Header()
		local parts = Footer()
		parts.close = close
		SideFoot()
		return parts
	end

	-- the footer's buttons laid on its middle line: Reset this page at the left, Close then Install…, Preview and
	-- Language from the right (Install… only while the installer is there); Reset this page only on a page that has one
	local function LayFooter(spec)
		local foot, parts = window.foot, window.parts
		foot:ClearAllPoints()
		foot:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", spec.side, 0)
		foot:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", 0, 0)
		foot:SetHeight(spec.footMid * 2)
		local installer = type(MelloUI.OpenInstaller) == "function"
		parts.install:SetShown(installer)
		for _, b in ipairs({ parts.resetPage, parts.footClose, parts.install, parts.preview, parts.language,
			parts.languageLabel }) do
			b:ClearAllPoints()
		end
		local IN, GAP = CONFIG.FOOT_IN, CONFIG.FOOT_GAP
		parts.resetPage:SetPoint("LEFT", foot, "LEFT", IN, 0)
		parts.footClose:SetPoint("RIGHT", foot, "RIGHT", -CONFIG.HEAD_RIGHT, 0)
		local right = parts.footClose
		if installer then
			parts.install:SetPoint("RIGHT", right, "LEFT", -GAP, 0)
			right = parts.install
		end
		parts.preview:SetPoint("RIGHT", right, "LEFT", -GAP, 0)
		parts.language:SetPoint("RIGHT", parts.preview, "LEFT", -GAP * 2, 0)
		local tag = parts.languageLabel.newTag
		parts.languageLabel:SetPoint("RIGHT", parts.language, "LEFT", tag and -(8 + W.TAG_PAD) or -8, 0)
		CONFIG.FollowPage()
	end

	-- the footer and the header after the page on show: Reset this page there only for a page that has one
	function CONFIG.FollowPage()
		local parts = window and window.parts
		if not parts then
			return
		end
		local page = currentPage and pages[currentPage]
		parts.resetPage:SetShown(page ~= nil and page.canReset == true)
	end

	-- a page's header as the look has it: the title's face (the look's title face) and size, the flavour's width
	-- (clear of the header's right: the switch, the close)
	function CONFIG.LayHead(page)
		local spec = shell and shell:PaintingSpec() or CONFIG.PAINTING.modern
		local fs = page.titleText
		if fs then
			if KIT and KIT.TitleFont then
				KIT:TitleFont(fs, false)
			end
			fs:SetFontObject(W.FontObject("GameFontNormalHuge"))
			if KIT and KIT.TitleFont then
				KIT:TitleFont(fs, true)
			end
			local ok, face, _, flags = pcall(fs.GetFont, fs)
			if ok and type(face) == "string" then
				MelloUI:SetFace(fs, face, spec.headTitle, type(flags) == "string" and flags or "")
			end
		end
		local flavour = page.flavour
		if flavour then
			local width = WINDOW_WIDTH - spec.side - CONFIG.HEAD_IN - CONFIG.HEAD_CLOSE - (page.headRight or 0)
			flavour:SetWidth(math.max(200, width))
			CONFIG.FitFlavour(page, spec)
		end
	end

	-- (2.1.116, room for large text: at 130 % text the Look page's line was three lines and its last ran into the
	-- tabs) the header's line keeps to its room -- from under the title to over the tabs' row (their foot on the
	-- painting's line, CONFIG.TAB_LINE, a tab's height over it) -- drawn smaller before it loses a line (W.FitHeight).
	-- A page without tabs has the header's foot for its line
	CONFIG.FLAVOUR_GAP = 2   -- (the line's foot to the tabs' top)
	function CONFIG.FitFlavour(page, spec)
		local flavour, title = page.flavour, page.titleText
		local titleH = title and Num(title:GetStringHeight())
		if not (flavour and titleH) then
			return
		end
		local tabs = page.tabs
		local tab = tabs and tabs[1]
		local tabsTop = 0
		if tab then
			local up = CONFIG.TAB_LINE[shell and shell:Look() or "modern"] or CONFIG.TABS_UP
			tabsTop = up + (Num(tab:GetHeight()) or 24)
		end
		-- (the title's top at HEAD_TOP, the line 4 under the title: BuildPageHeader)
		W.FitHeight(flavour, spec.head - CONFIG.HEAD_TOP - titleH - 4 - tabsTop - CONFIG.FLAVOUR_GAP)
	end

	-- a page's tabs (1.2.4, text tabs: the user's pick A of the tabs sketch, 2026-10-28; the user: "keep them in 1
	-- row"): ONE row from the title's left along the painted header's line, each tab as wide as its label and its
	-- padding (W.TabFit), side by side, its foot -- the selected one's gold line -- on the painting's own line
	-- (CONFIG.TAB_LINE: over the header's foot, each look's painting's, measured on it). A row too long for the header
	-- tightens its tabs' padding (CONFIG.TAB_PADS); one still too long at the last scrolls (the user's pick: "Tighten,
	-- then scroll"): the row is a W.ScrollRow (CONFIG.TabRow, made with the page's tabs), its selected tab always in
	-- view (its select -- tab.melloOnSelect, W.FlatTab's -- and every lay: a page built, a language or Font Style
	-- change, a /reload). Never a second row. A designer page's tabs are its frames (DUI.Chips)
	CONFIG.TAB_PADS = { 8, 6, 5 }
	CONFIG.TAB_LINE = { modern = 4, default = 5, oldschool = 11 }
	local function TabsWidth(tabs, pad)
		local width = 0
		for _, tab in ipairs(tabs) do
			width = width + W.TabFit(tab, pad)
		end
		return width
	end
	-- the page's row of tabs (its arrows on the labels' middle: W.FlatTab's, 3 over the tab's)
	function CONFIG.TabRow(page)
		local row = page.tabRow
		if not row then
			row = W.ScrollRow(page.head, { arrowY = (6 - 14) / 2 + 3 })
			page.tabRow = row
		end
		return row
	end
	-- the selected tab in view on a row that scrolls
	function CONFIG.TabShown(tab)
		local page = tab and tab.section and tab.section.page
		local row = page and page.tabRow
		if row then
			row:Show(tab)
		end
	end
	function CONFIG.LayTabs(page)
		local tabs = page.tabs
		local spec = shell and shell:PaintingSpec() or CONFIG.PAINTING.modern
		local up = CONFIG.TAB_LINE[shell and shell:Look() or "modern"] or CONFIG.TABS_UP
		-- (point 5: a jump's way back beside them, CONFIG.BackRoom)
		local room = WINDOW_WIDTH - spec.side - CONFIG.HEAD_IN - CONFIG.HEAD_RIGHT - CONFIG.BackRoom(page, up)
		for _, pad in ipairs(CONFIG.TAB_PADS) do
			if TabsWidth(tabs, pad) <= room then
				break
			end
		end
		local row = CONFIG.TabRow(page)
		row.clip:ClearAllPoints()
		row.clip:SetPoint("BOTTOMLEFT", page.head, "BOTTOMLEFT", CONFIG.HEAD_IN - row.pad, up - row.below)
		row:Lay(tabs, room, tabs[1] and tabs[1]:GetHeight() or 24)
		CONFIG.FitFlavour(page, spec)   -- (2.1.116: the header's line over the tabs as they stand now)
	end

	-- The shell laid as the look on show has it (the build, every show, every look switch): the side column's fixed
	-- entries under the brand, the search box and the list under them, its foot line at its bottom; the header over
	-- the content, its tabs on its line; the content between the header's line and the footer's; the footer under its
	-- line; the side list's states
	function CONFIG.Lay()
		if not (window and window.parts and window.rail) then
			return
		end
		local spec = shell:PaintingSpec()
		local side, IN = spec.side, CONFIG.SIDE_IN
		local fixed, rail = window.fixed, window.rail
		fixed.box:ClearAllPoints()
		fixed.box:SetPoint("TOPLEFT", window, "TOPLEFT", IN, -spec.brand)
		rail.box:ClearAllPoints()
		rail.box:SetPoint("TOPLEFT", fixed.box, "BOTTOMLEFT", 0, -4)
		rail.box:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", IN, CONFIG.SIDE_FOOT + 6)
		rail:BarRange()   -- (Suggestion 1 point 6: its thin bar for the list's view now)
		-- (the look's quiet stone under the list: spec.sideWash, over the painting and under the rows; from under the
		-- brand's line to over the side foot line, the side column's width)
		local wash = window.sideWash
		if spec.sideWash and not wash then
			wash = W.Solid(window, "BACKGROUND", "innerPanel", spec.sideWash)
			wash:SetDrawLayer("BACKGROUND", CONFIG.SIDE_WASH_LEVEL)
			window.sideWash = wash
		end
		if wash then
			wash:SetShown(spec.sideWash ~= nil)
			wash:ClearAllPoints()
			wash:SetPoint("TOPLEFT", fixed.box, "TOPLEFT", -IN, CONFIG.SIDE_WASH_UP)
			wash:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", side - 10, CONFIG.SIDE_FOOT - 4)
			if spec.sideWash then
				W.Paint(wash, "innerPanel", "vertex", spec.sideWash)
			end
		end
		local sideFoot = window.sideFoot
		sideFoot:ClearAllPoints()
		sideFoot:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 18, 6)
		sideFoot:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", side - 14, 6)
		local head = window.head
		head:ClearAllPoints()
		head:SetPoint("TOPLEFT", window, "TOPLEFT", side, 0)
		head:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
		head:SetHeight(spec.head)
		local scroll = window.scroll
		scroll:ClearAllPoints()
		scroll:SetPoint("TOPLEFT", window, "TOPLEFT", CONFIG.CONTENT_LEFT, -(spec.head + CONFIG.SCROLL_GAP))
		scroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -CONFIG.SCROLL_RIGHT, spec.foot + CONFIG.SCROLL_GAP)
		LayFooter(spec)
		-- (the page on show: its header's face and widths, its tabs; the others at their next show: tabsStale)
		for _, set in pairs(pagesBy) do
			for _, page in pairs(set) do
				page.tabsStale = true
			end
		end
		local page = currentPage and pages[currentPage]
		if page and window.pager:Current() == page then
			page:LayTabs()
		end
	end

	-- the texts made again in the language now in use ('language')
	function CONFIG.Relabel()
		local parts, T = window.parts, MelloUI.Lang.T
		parts.preview:SetText(T(PREVIEW.name))
		parts.install:SetText(T(FOOT_TEXT.install))
		parts.resetPage:SetText(T(CONFIG.RESET.text))
		parts.footClose:SetText(T(FOOT_TEXT.close))
		for _, b in ipairs({ parts.preview, parts.install, parts.resetPage, parts.footClose }) do
			W.FitButton(b)
		end
		parts.languageLabel:SetText(T(MelloUI.Lang.TEXT.label))
		parts.language:Refresh()
		CONFIG.SideFootRefresh()
	end
end

-- Escape in steps (Suggestion 1, point 4, 2026-11-04; the shell's stand-in asks it: KitWindow.lua EscapeSteps), one a
-- press: an open list (its own hold makes it first), the Preview list, a cog's panel, a picked part, the search's
-- text; the window only when none is left. The menus alone come first on a stage too while its part has the keys
-- (ConfigPreview.lua E.KeyHandler, Preview.EscapeFirst).
function CONFIG.EscapeMenus()
	local P = MelloUI.Preview
	if P and P.CloseMenu and P:CloseMenu() then
		return true
	end
	local fly = window and window.cogFly
	if fly and fly:IsShown() then
		CONFIG.CloseCog()
		return true
	end
	return false
end

function CONFIG.EscapeStep()
	if W.CloseFlyouts() or CONFIG.EscapeMenus() then
		return true
	end
	local page = currentPage and pages[currentPage]
	local stage = page and page.stage
	if stage and stage.Selected and stage:IsVisible() and stage:Selected() then
		stage:Select(nil)
		return true
	end
	return Search.Clear() == true
end

local function CreateWindow()
	if window then
		return
	end
	local Kit = MelloUI.Kit   -- (looked up now: this file loads before Kit.lua and KitWindow.lua)
	window = CreateFrame("Frame", "MelloUIConfigFrame", UIParent)
	window:Hide()
	window:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
	window:SetPoint("CENTER")
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	window:EnableMouse(true)
	window.navStale = true
	-- (its own show before the shell's hooks: SetScript drops hooks)
	Perf.SetScript(window, "OnShow", Window_OnShow)
	Perf.HookScript(window, "OnHide", Window_OnHide)
	shell = Kit:OwnWindow(window, CONFIG.SHELL)
	window.shell = shell
	shell:EscapeSteps(CONFIG.EscapeStep)
	if MelloUI.ConfigPreview then
		MelloUI.ConfigPreview.EscapeFirst = CONFIG.EscapeMenus
	end
	KIT, SKIN = shell.kit and Kit or nil, shell.kit and shell or nil
	pages, building = pagesBy[shell.kit], buildingBy[shell.kit]

	-- the layout, resolved once (its time counted in this frame's rows); the language's table first (the languages:
	-- MelloUI_Languages, loaded once, at the first open of a window that speaks it -- never at login)
	local t0 = debugprofilestop()
	MelloUI.Lang:Load()
	Lay.Get()
	W.RowBudget.Spent(debugprofilestop() - t0)

	-- the header, the footer, the side column's foot line (CONFIG.Build)
	window.parts = CONFIG.Build()
	window.parts.title = shell.title

	-- The side column (W.NavRail twice, on the painting -- no box): the fixed
	-- entries under the brand (Edit Layout, Look, Home, Profiles), then the
	-- pages in their groups with the search box over them (the rail's head
	-- strip; its results take the list's place), the page on show marked in
	-- whichever holds it. Their rows count against the frame's one budget of
	-- rows: the page's rows in view made in the same frame get what they
	-- leave (BeginRows / EndRows)
	local width = CONFIG.PAINTING.modern.side - 2 * CONFIG.SIDE_IN
	-- (Suggestion 1 point 6: the tooltips to the left, off the page; the list's thin scroll bar)
	-- (2.1.84: the fixed entries a row of icon tiles; the list's rows keep room for their marks)
	local fixed = W.NavRail(window, { width = width, rowHeight = CONFIG.FIXED_ROW, iconMaker = NavIcon, box = false,
		scroll = false, inset = 4, onSelect = NavClick, skin = shell, tipAnchor = "ANCHOR_TOPLEFT",
		tiles = CONFIG.TILE_GAP })   -- (a tile's name is its tooltip: over the tile, on the brand, not off the window)
	window.fixed = fixed
	local rail = W.NavRail(window, { width = width, rowHeight = CONFIG.LIST_ROW, headerHeight = CONFIG.LIST_HEAD,
		iconSize = 20, iconMaker = NavIcon, box = false, inset = 4, onSelect = NavClick, skin = shell,
		head = Search.HEAD, onResult = Search.Pick, tipAnchor = "ANCHOR_LEFT", bar = 3, marks = true })
	window.rail = rail
	window.parts.nav = rail.box
	-- the search box on its strip (nothing else of the search now)
	Search.MakeBox(rail, shell)
	-- (the side column's entries, laid again at a language switch: window.layNav)
	local function LayNav()
		local groups, anyNew = RailGroups()
		-- (What's new's line about the New tags: while any shows; Edit Layout's
		-- entry counts while it is there)
		window.editNew = type(MelloUI.StartEditLayout) == "function" and MelloUI:IsNew(EDIT_LAYOUT.new) or nil
		local top = CONFIG.FixedGroup()
		for _, e in ipairs(top.entries) do
			anyNew = anyNew or (e.new and true)
		end
		window.anyNew = anyNew or window.editNew or MelloUI:IsNew(PREVIEW.new) or false
		-- (the search's index walks the entries as they stand, the fixed ones first)
		window.navGroups = { top }
		for _, g in ipairs(groups) do
			window.navGroups[#window.navGroups + 1] = g
		end
		-- (each page's place in the side column: the side a page slides in from)
		window.navEntries, window.pageOrder = {}, {}
		local n = 0
		for _, g in ipairs(window.navGroups) do
			for _, e in ipairs(g.entries) do
				n = n + 1
				window.navEntries[e.key] = e
				window.pageOrder[e.key] = n
			end
		end
		BeginRows(FIRST_BUDGET)
		fixed:SetGroups({ top })
		rail:SetGroups(groups)
		EndRows()
		CONFIG.RailMarks()
		-- (Edit Layout's entry: the search's result for it lights it, its tooltip texts read from it)
		local edit = fixed.rows.EditLayout
		if edit then
			edit.melloTipTitle, edit.melloTipBody = MelloUI.Lang.T(EDIT_LAYOUT.name), EDIT_LAYOUT.desc
			local E = MelloUI.EditLayout
			local text = type(E) == "table" and type(E.TEXT) == "table" and E.TEXT.desc
			if type(text) == "string" then
				edit.melloTipBody = text
			end
		end
		window.parts.edit = edit
	end
	window.layNav = LayNav
	LayNav()

	-- The page area: the pager (see Pages above), its scroll frame with the
	-- classic scroll bar in the gutter on its right
	PAGER.name = "MelloUIConfigScroll"
	local pager = W.Pager(window, PAGER)
	window.pager = pager
	window.scroll = pager.scroll
	if window.scroll.ScrollBar then
		window.scroll.ScrollBar:ClearAllPoints()
		window.scroll.ScrollBar:SetPoint("TOPLEFT", window.scroll, "TOPRIGHT", 2, -16)
		window.scroll.ScrollBar:SetPoint("BOTTOMLEFT", window.scroll, "BOTTOMRIGHT", 2, 16)
	end
	-- (one width in every look: the content's left past the widest side column)
	window.pageWidth = WINDOW_WIDTH - CONFIG.CONTENT_LEFT - CONFIG.SCROLL_RIGHT
	-- (the shell as the look puts it, before the first show too)
	CONFIG.Lay()

	-- the pages' rows still to make, a few a frame while the window is open
	worker = CreateFrame("Frame", nil, window)
	worker:Hide()
	Perf.SetScript(worker, "OnUpdate", Work)

	-- Smooth scrolling (user, 2026-09-23): the wheel moves a target and the
	-- page glides to it, quick at first and easing in (each notch adds to
	-- the target, so a fast spin runs on smoothly); a scroll set any other
	-- way (the scroll bar dragged, a page opened, a jump) stops the glide
	-- where it is. Reduce Motion (UI Modifications) jumps as before. The
	-- one glide of the addon runs it (Anim:Glide, audit rank 9, made by the
	-- pager at 80 UI px a notch): no frame or OnUpdate of the window's own,
	-- nothing made per notch.
	window.pageGlide = pager.glide
	hooksecurefunc(window.scroll, "SetVerticalScroll", RowsInView)

	-- the tour's one table
	window.tour = { window = window, pager = pager, select = TourSelect, page = TourPage, part = TourPart, navEntry = TourNav,
		scrollTo = TourScrollTo, search = Search, why = CONFIG.Why, jump = JumpTo }   -- (jump: a jump to a setting's place)

	-- the look switched with the window open (the shell's 'look:config')
	shell:OnKit(Config_OnKit)
	-- the bus: the pages follow every setting and module switch (once a frame,
	-- AskPageRefresh); the side list's states and the search's index follow
	-- the modules; the palette's colour codes and the Kit Colours' label
	-- follow the palette; the tab rows follow the fonts
	MelloUI:On("setting", Config_OnSetting, "Config")
	MelloUI:On("module", Config_OnModule, "Config")
	MelloUI:On("palette", Config_OnPalette, "Config")
	MelloUI:On("fonts", Config_OnFonts, "Config")
	MelloUI:On("language", Config_OnLanguage, "Config")
end

local function GetPage(name)
	local page = pages[name]
	if page then
		return page
	end
	if name == "Home" then
		page = BuildHomePage(window.pageWidth)
	elseif name == "Profiles" then
		page = BuildProfilesPage(window.pageWidth)
	elseif name == "Supporters" then
		page = CONFIG.BuildSupportersPage(window.pageWidth)
	elseif name == "Addons" then
		page = CONFIG.BuildAddonsPage(window.pageWidth)
	else
		page = BuildElementPage(name, window.pageWidth)
		if not page then
			return nil
		end
	end
	pages[name] = page
	return page
end

-- the side a page comes in from: +1 (from the right) for a page further
-- along the list, -1 for one before it, 0 for a page with no place in it
local function PageDir(from, to)
	local order = window.pageOrder
	local a, b = from and order[from], order[to]
	if not (a and b) or a == b then
		return 0
	end
	return a < b and 1 or -1
end

-- (1.2.4, the shell) the page's header holder in the painted header follows the page: the one going fades out as the
-- one coming fades in (alpha only, the tabs' timing; at once under Reduce Motion, or `instant`)
local HEAD_CF = { slide = 0, outTime = 0.10, inTime = 0.15, instant = false, outInstant = false }
local function FollowHead(from, page, instant)
	local old = from and pages[from]
	if old == page and page.head:IsShown() then
		return
	end
	local was = old and old ~= page and old.head or nil
	if was == page.head then
		was = nil
	end
	for _, set in pairs(pagesBy) do
		for _, other in pairs(set) do
			if other ~= page and other.head ~= was and other.head:IsShown() then
				other.head:Hide()
			end
		end
	end
	HEAD_CF.instant = instant and true or false
	MelloUI.Anim:CrossFade(was, page.head, HEAD_CF)
end

-- A page put on show (configurator build, 2026-09-25): made on its first
-- open (its rows in view within the frame's FIRST_BUDGET ms, the rest from
-- the worker while it fades in), then switched to by the pager. `instant`:
-- no fade or slide (the window just opened, the tour); the pager is instant
-- under Reduce Motion too. The page on show again (its side-list entry,
-- /mello) goes back to its top at once, as it always did. (The pager's jump
-- to the top reaches the scroll hook: it makes no row a click has had the
-- budget for.) An open picture flyout closes with the page it belongs to.
function SelectPage(name, instant)
	if not window then
		return
	end
	local fresh = not pages[name]
	local page = GetPage(name)
	if not page then
		name = "Home"
		fresh = not pages.Home
		page = GetPage("Home")
	end
	if currentPage ~= name then
		W.ClosePictureMenu(window)
		CONFIG.CloseCog()
	end
	local pager = page.pager
	local from = currentPage
	currentPage = name
	CONFIG.BackFollow(name)
	-- (1.2.4, the shell's motion: a page switch swings the painted roses -- Core/ConfigMotion.lua)
	local motion = rawget(MelloUI, "ConfigMotion")
	if from and from ~= name and motion then
		motion:Swing()
	end
	page:SetWidth(window.pageWidth)
	pager:Show(page, PageDir(from, name), instant)
	if page.tabsStale then
		-- (a font change since its tabs were laid: laid again, its height too)
		page:LayTabs()
		if page.current then
			PageHeight(page, page.current)
		end
	end
	if from == name then
		pager:ScrollTo(0, true)
	end
	-- a page opened before whose rows in view the worker has not come to
	-- (it was busy with another page): made now, within the same budget
	-- (a page made just now had its own in page:Select)
	local sec = page.current
	if not fresh and sec and sec.jobs then
		local deadline = BeginRows(FIRST_BUDGET)
		if deadline then
			local top, bottom = ViewRange(page, sec)
			MakeRows(sec, bottom, deadline, top)
			EndRows()
		end
	end
	-- (the other look's page may have changed the pick since this one was on
	-- show: both looks' pages share it, pickOf; SetPick refreshes the page)
	local pick = page.SetPick and pickOf[name]
	if pick and pick ~= page.pick and page.lay.pickLabel[pick] then
		page:SetPick(pick)
	else
		page:Refresh()
	end
	FollowHead(from, page, instant)
	CONFIG.FollowPage()
	NavFollow(false, instant)
	Kick()
end

-- Bring every visible value in line with the settings (after a profile load,
-- a slash command, or a switch flipped elsewhere). While the window is
-- closed it only notes it: its next show and SelectPage bring it in line.
function MelloUI:RefreshConfig()
	if not window then
		return
	end
	if not window:IsShown() then
		window.navStale = true
		return
	end
	RefreshNav()
	local page = currentPage and pages[currentPage]
	if page then
		page:Refresh()
	end
end

function MelloUI:BuildConfig()
	-- Nothing to register up front; the window is built on first use.
end

-- A page by a word (0.15.0, /mello <words>, SPEC 7.2): page, tab, pick. The
-- whole text, lower case, spaces out: a page's key or title ("look",
-- "screen text", "bars & meters"), "home", then the layout's own words
-- ("fonts" is Look > Fonts, "services" the Minimap's Services), then a
-- module's name or title, which opens the page holding most of its rows (a
-- window panel's: Windows on its pick). Nil for none. Made on its first ask
-- (the layout's tables only; never at login).
function MelloUI:ConfigWord(word)
	if type(word) ~= "string" then
		return nil
	end
	return Lay.Word(word)
end

-- /mello [words]: the page the words name (MelloUI:ConfigWord: its tab and
-- pick too), else the page shown last (Home the first time); with the
-- window open and no page named it closes. A module's name works too (Edit
-- Layout's "All options >" hands one).
function MelloUI:OpenConfig(word)
	CONFIG.away = nil   -- (opened again: a window opened from it no longer brings it back)
	CreateWindow()
	local target, tab, pick
	if word ~= nil then
		target, tab, pick = self:ConfigWord(word)
	end
	local wasShown = window:IsShown()
	if wasShown and not target then
		window:Hide()
		return
	end
	if target and pick then
		pickOf[target] = pick   -- (a page made now is made on it)
	end
	opening = true
	window:Show()
	opening = false
	-- (a window just opened shows its page at once: no switch to see)
	SelectPage(target or currentPage or "Home", not wasShown)
	local page = target and pages[target]
	if not page then
		return
	end
	if pick and page.SetPick then
		page:SetPick(pick)
	end
	if tab then
		-- (2.1.84: a designer's tabs by their layout names -- a frame's own, a part's block on it, DUI.OpenTab)
		if page.dui and page.lay then
			page.dui.OpenTab(page, tab, wasShown)
			return
		end
		-- (a page of no layout -- Addons, 2.1.44 -- its tabs are its sections, by their names)
		for i, t in ipairs(page.lay and page.lay.tabs or page.sections or EMPTY) do
			local sec = page.sections[i]
			if t.name == tab and sec and page.current ~= sec then
				page:Select(sec, wasShown)
				page.pager:ScrollTo(0, not wasShown)
			end
		end
	end
end

-- The window's parts for the guided tour (Core/Tutorial.lua), one table made
-- with the window:
--   c.window, c.pager (its `cf` the switch's timings)
--   c.select(name)    SelectPage at once (a tip never anchors to a page still
--                     sliding in); a name that is no page is taken as a
--                     /mello word (a module's name: its page)
--   c.page(name)      the built page of the look in use, or nil
--   c.part(name)      "title" (the plate's FontString), "plate", "crest",
--                     "topBar", "install", "edit" (Edit Layout, shown while
--                     it is there), "close", "nav" (0.15.0: "layout",
--                     "unlock", "snap" and "reset" went with the Layout group)
--   c.navEntry(key)   the side-list row of a page: its group unfolded, the
--                     list jumped to it
--   c.scrollTo(part)  the page on show jumped so the part sits 60 below its
--                     top; a part outside it moves nothing
--   c.search          the search box's side: Run(text) (what typing does),
--                     Clear() (the box emptied, the side list back), Index()
--                     (its entries, nil before the first search)
function MelloUI:ConfigTour()
	CreateWindow()
	return window.tour
end

--------------------------------------------------------------------------------
-- Game menu button (Escape > MelloUI): MelloUI's own button, under the menu.
--------------------------------------------------------------------------------

-- The Gamepad UI freeze (0.15.0; the taint log of 2026-09-28): the entry the
-- menu's own AddButton made here, and the layout fields written on the
-- menu's buttons to put it above Log Out, left MelloUI's taint in the menu's
-- button list and layout, which the game reads again as the menu opens and
-- closes. With the Gamepad UI on, the close then ran the game's gamepad
-- bindings in MelloUI's execution: blocked ("MelloUI has been blocked from an
-- action only available to the Blizzard UI"), its popup looping until the
-- game froze. So the entry is MelloUI's own button:
--   * a child of UIParent at the menu's strata, a few levels over it; nothing
--     is written on the menu, its button pool or its buttons (the menu's
--     OnShow / OnHide and SetAlpha are post-hooks)
--   * made at the menu's first show, never at login; never put among the
--     menu's own buttons while the game's Gamepad UI is on: there (2.1.49)
--     the pill under the menu's prompts, Triangle on it (pad.Show, below)
--   * centred under the menu
--   * at the menu's alpha, which Windows Fade In eases in as it opens
-- Its look (2026-10-20, the user's pick B of the game menu sheet: "i would
-- like the MelloUI button to stand out more"): the gold pill (W.Pill, lit
-- under the pointer) with the logo badge over its left end (its click too)
-- and the label in MelloUI's font, `text` on the gold. The first time the
-- menu opens in a session the badge pops in with one soft glow round it
-- (MelloUI.Shade's, kept still, faded in and out once); none under Reduce
-- Motion. One menu for every skin (1.2.4, the user, 2026-10-27: "all 3 Skins
-- should have only 1 shared game menu"): MelloUI Oldschool's painted menu,
-- its Game Menu Panel, is gone.
do
	local menuButton
	local entry            -- (1.2.4) the entry inside the menu (PlaceEntry), made at the menu's first mouse-UI layout
	-- badge, glow (the pill's frames), greeted (the first open's glow played); open (the menu shows, MenuShown ran),
	-- placed (the entry stands in the menu's layout now), broken (its making failed once: the pill from then on)
	local menuParts = {}
	local MENU = {
		W = 212, H = 38,     -- the pill
		X = 12, Y = -10,     -- under the menu: the badge's overhang centred, its top at the menu's edge
		BADGE = 58,          -- the logo badge, its centre this far right of the pill's left end:
		BADGE_X = 4,
		TEXT_X = 14,         -- the label, clear of the badge
		LIGHT = 0.35,        -- the pill's light under the pointer
		GLOW_IN = 0.35, GLOW_HOLD = 0.9, GLOW_OUT = 0.8,   -- the first open's glow, seconds
	}
	-- (1.2.4) the entry INSIDE the menu (PlaceEntry, below) unless MelloUI.GameMenuInside is false; the pill under the
	-- menu is the fallback (the switch off, or no place found in the menu's layout)
	local function Inside()
		return MelloUI.GameMenuInside ~= false
	end

	-- the click: the menu closed through the game's panel manager (its gamepad
	-- side would run in MelloUI's execution, so with the mouse UI only), then
	-- the configurator
	local function MenuButtonClick()
		MelloUI:PlayUISound("menu_button")
		if not MelloUI.Safe.GamepadUI() then
			HideUIPanel(GameMenuFrame)
		end
		MelloUI:OpenConfig()
	end

	-- the menu's alpha, on the button (a secret one is left)
	local function FollowAlpha(_, alpha)
		alpha = MelloUI.Safe.Number(alpha)
		if alpha and menuButton then
			menuButton:SetAlpha(alpha)
		end
	end

	-- the first open's glow: in, held, out (shared ends, no closure per open)
	local function GlowOut()
		MelloUI.Anim:FadeOut(menuParts.glow, MENU.GLOW_OUT)
	end

	local function GlowHold()
		C_Timer.After(MENU.GLOW_HOLD, GlowOut)
	end

	local function MakeMenuButton(menu)
		menuButton = CreateFrame("Button", "MelloUIGameMenuButton", UIParent)
		menuButton:SetSize(MENU.W, MENU.H)
		menuButton:SetFrameStrata(menu:GetFrameStrata())
		menuButton:SetPoint("TOP", menu, "BOTTOM", MENU.X, MENU.Y)
		W.Pill(menuButton, "on", MENU.LIGHT)
		local fs = menuButton:CreateFontString(nil, "OVERLAY", W.FontObject("GameFontNormalLarge"))
		menuButton:SetFontString(fs)
		menuButton:SetText("MelloUI")
		local badge = CreateFrame("Frame", nil, menuButton)
		badge:SetSize(MENU.BADGE, MENU.BADGE)
		badge:SetPoint("CENTER", menuButton, "LEFT", MENU.BADGE_X, 0)
		local logo = badge:CreateTexture(nil, "ARTWORK")
		logo:SetTexture(LOGO_FULL)
		logo:SetAllPoints()
		local glow = CreateFrame("Frame", nil, menuButton)
		glow:SetAllPoints(badge)
		glow:Hide()
		local light = MelloUI.Shade:Glow(glow, { region = glow, size = MENU.BADGE, strength = "reach" })
		if light then
			light:Still()
			light:SetShown(true)
		end
		menuParts.badge, menuParts.glow = badge, glow
		Perf.SetScript(menuButton, "OnClick", MenuButtonClick)
		hooksecurefunc(menu, "SetAlpha", FollowAlpha)
	end

	-- the pill's look, each show (the badge's click reach too)
	local function MenuLook()
		local fs = menuButton:GetFontString()
		menuParts.badge:Show()
		W.Paint(fs, "text", "text")
		menuButton:SetHitRectInsets(MENU.BADGE_X - MENU.BADGE / 2, 0, 0, 0)
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", MENU.TEXT_X, 0)
		-- (the template's own light: the pill lights itself)
		local hl = menuButton:GetHighlightTexture()
		if hl then
			hl:SetAlpha(0)
		end
	end

	-- (2.1.49; the user, 2026-11-12: "can we now add MelloUI Game Menu Button to the Controller Game Menu?", then the
	-- pick "Triangle shortcut") In the Gamepad UI: the pill under the menu's prompts, a Triangle coin on it; Triangle
	-- (MelloUI.Gamepad's G.Own on the pill: that one key, `over` the game's menu) clicks a secure button of ours whose
	-- click is the game's own close of the menu -- the button the game's navigation binds Circle to
	-- (InputFunctionBindingButton_PAD2, its AttemptClose: the menu's own SmartNavigationCloseHandler) -- and after it
	-- opens the configurator. Nothing of the menu's is written or called by us: the menu closes in the game's own secure
	-- run (a MelloUI frame among the menu's buttons froze the game in 0.15.0: the game's CreateFrame hook and its
	-- navigation walk the menu's frames, so the pill stays under UIParent). Out of a fight only.
	local pad = {}
	function pad.Click(_, _, down)
		if down then
			MelloUI:PlayUISound("menu_button")
			MelloUI:OpenConfig()
		end
	end
	-- the secure button (made once, out of a fight), its target the game's Circle button: true when Triangle can
	-- close the menu now
	function pad.Arm()
		local close = rawget(_G, "InputFunctionBindingButton_PAD2")
		if InCombatLockdown() or type(close) ~= "table" then
			return false
		end
		local b = pad.secure
		if not b then
			b = CreateFrame("Button", "MelloUIGameMenuPad", UIParent, "SecureActionButtonTemplate")
			b:RegisterForClicks("AnyDown")
			b:SetAttribute("useOnKeyDown", true)
			b:SetAttribute("type", "click")
			b:Hide()
			Perf.SetScript(b, "PostClick", pad.Click)
			pad.secure = b
		end
		b:SetAttribute("clickbutton", close)
		return true
	end
	-- under the game's prompts while they show (they come after the menu, as the game's pad UI takes it), else under
	-- the menu
	function pad.Place(menu)
		local footer = rawget(menu, "gamepadFooter")
		local legend = type(footer) == "table" and rawget(footer, "inputLegend") or nil
		menuButton:ClearAllPoints()
		if type(legend) == "table" and legend.IsVisible and legend:IsVisible() then
			menuButton:SetPoint("TOP", legend, "BOTTOM", MENU.X, -8)
		else
			menuButton:SetPoint("TOP", menu, "BOTTOM", MENU.X, MENU.Y)
		end
	end
	-- the pill in the Gamepad UI, Triangle on it (hidden in a fight, or with no close of the game's to click)
	function pad.Show(menu)
		if not pad.Arm() then
			if menuButton then
				menuButton:Hide()
			end
			return
		end
		if not menuButton then
			MakeMenuButton(menu)
		end
		local G = MelloUI.Gamepad
		if not pad.coin then
			pad.coin = G.Coin()
			pad.coin:SetParent(menuButton)
			pad.coin:SetPoint("RIGHT", menuButton, "RIGHT", -12, 0)
			G.Own(menuButton, { keys = { PAD4 = "click:MelloUIGameMenuPad" }, over = true })
		end
		local level = MelloUI.Safe.Number(menu:GetFrameLevel())
		if level then
			level = math.min(level + 5, 10000)
			menuButton:SetFrameLevel(level)
			menuParts.glow:SetFrameLevel(level + 1)
			menuParts.badge:SetFrameLevel(level + 2)
			pad.coin:SetFrameLevel(level + 3)
		end
		MenuLook()
		G.SetCoin(pad.coin, "PAD4")
		pad.coin:Show()
		FollowAlpha(menu, menu:GetAlpha())
		pad.Place(menu)
		menuButton:Show()
		pad.Through()
		C_Timer.After(0.1, function()
			if menuButton:IsShown() and menu:IsShown() then
				pad.Place(menu)
				pad.Through()
			end
		end)
	end
	-- (2.1.58; a player's feedback, TheLastAlliance, 2026-11-17: "Clicking the yellow MelloUI button at the bottom of the
	-- Game Menu opens the MelloUI settings panel in the background, but the Game Menu remains open on top of it") the
	-- MOUSE on the pill the same way as Triangle: the game's own close of the menu (its Circle button's click, through
	-- MelloUI.Gamepad's click-through button over the pill), then the configurator
	function pad.Mouse()
		MelloUI:PlayUISound("menu_button")
		MelloUI:OpenConfig()
	end
	function pad.Through(off)
		local G = MelloUI.Gamepad
		if G and G.ClickThrough and menuButton then
			G.ClickThrough(menuButton, (not off) and rawget(_G, "InputFunctionBindingButton_PAD2") or nil, pad.Mouse)
		end
	end

	local function MenuShown(menu)
		-- (1.2.4: the entry inside the menu -- PlaceEntry, from the menu's layout, which runs before this -- with the
		-- mouse UI; the pill only as the fallback. 2.1.49: the Gamepad UI's pill, pad.Show)
		menuParts.open = true
		if MelloUI.Safe.GamepadUI() then
			pad.Show(menu)
			return
		end
		if Inside() and menuParts.placed then
			if menuButton then
				menuButton:Hide()
			end
			return
		end
		if not menuButton then
			MakeMenuButton(menu)
		end
		if pad.coin then
			pad.coin:Hide()
		end
		menuButton:ClearAllPoints()
		menuButton:SetPoint("TOP", menu, "BOTTOM", MENU.X, MENU.Y)
		-- (over the menu: a level read again each show, the menu is toplevel and
		-- rises as it shows; a raise while it shows can pass it, which under
		-- the menu's edge covers nothing; the glow, then the badge over the pill)
		local level = MelloUI.Safe.Number(menu:GetFrameLevel())
		if level then
			level = math.min(level + 5, 10000)
			menuButton:SetFrameLevel(level)
			menuParts.glow:SetFrameLevel(level + 1)
			menuParts.badge:SetFrameLevel(level + 2)
		end
		MenuLook()
		FollowAlpha(menu, menu:GetAlpha())
		menuButton:Show()
		if not menuParts.greeted then
			menuParts.greeted = true
			local Anim = MelloUI.Anim
			if not Anim.reduceMotion then
				Anim:Pop(menuParts.badge)
				Anim:FadeIn(menuParts.glow, MENU.GLOW_IN, nil, GlowHold)
			end
		end
	end

	-- the entry out of the menu as it hides: hidden, and back under UIParent, so the Gamepad UI's walk of the menu's
	-- frames never meets a frame of MelloUI's (its next show places it again)
	local function EntryAway()
		menuParts.placed = false
		if entry then
			entry:Hide()
			if entry:GetParent() ~= UIParent then
				entry:SetParent(UIParent)
			end
		end
	end

	local function MenuHidden()
		menuParts.open = false
		if menuButton and pad.coin and pad.coin:IsShown() then
			-- (the Gamepad UI's pill: let go on the next frame, out of the game's own close of the menu, which runs this
			-- hook -- its Triangle given back there, not in the game's run)
			C_Timer.After(0, function()
				if not menuParts.open then
					menuButton:Hide()
					pad.Through(true)
				end
			end)
		elseif menuButton then
			menuButton:Hide()
			pad.Through(true)
		end
		EntryAway()
	end

	-- (1.2.4; the user's decision of 2026-10-27, docs/plans/configurator-shell.md -- hard rule 1's one exception,
	-- CLAUDE.md) MelloUI's entry INSIDE the menu, as EllesmereUI's: a button of the menu's own template, "Mello" in the
	-- palette's gold and "UI" in its text colour, in a section of its own under Options and the Shop.
	-- Taint-free (gm-01, 2026-11-01). The first build asked the menu's own AddButton from a post-hook of InitButtons,
	-- which ran MainMenuFrameMixin.AddButton in MelloUI's execution: every slot of the menu's it writes -- nextLayoutIndex,
	-- sectionSpacing, buttonCount, buttons[n], the pooled button's layoutIndex / topPadding, MarkDirty's dirty and its
	-- OnUpdate script -- carried MelloUI's taint; the Layout right after it read that layoutIndex and ran tainted (the
	-- rest of the menu's OnShow with it), the OnUpdate started the next Layout tainted, and with the Gamepad UI the
	-- menu's close walks buttons[n] (0.15.0's freeze). The freeze tests' eight slots (M5). Now nothing of the menu's is
	-- written or called -- no key, no Blizzard function:
	--   * the entry is MelloUI's own button, made at the menu's first mouse-UI layout under UIParent (the game's
	--     CreateFrame hook walks a new frame's parent for the gamepad navigation), put under the menu while it shows
	--     (it rises, fades and scales with it), back under UIParent as it hides (EntryAway)
	--   * it carries no layout field, so the menu's Layout never takes it in: a post-hook of that Layout (MenuLaidOut)
	--     places it under Options / the Shop, moves the menu's later buttons down by its height and the section's room
	--     -- their anchors and the menu's height, C calls on the frames, as Oldschool's painted menu placed every button
	--     from the same hook until 1.2.4 -- and the game's next Layout lays them back as it does every time
	--   * never with the Gamepad UI (there: /mello); the pill under the menu when no place is found
	-- In game: /console taintLog 2; the menu by mouse and by Escape; Edit Mode, Log Out, Exit; Logs/taint.log.
	MENU.SECTION = 20   -- (the menu's own room between sections, MainMenuFrameMixin:AddSection's)
	-- the menu's buttons shown now: Forever's menu keeps them in a list (GameMenuFrame.buttons); retail's keeps only its
	-- pool (the user's retail test, 2026-10-27: "there is no game menu button" -- no list, so no place was found); one
	-- table, filled again at each open (nothing made per open)
	local shownButtons = {}
	local function ShownButtons(menu)
		for i = #shownButtons, 1, -1 do
			shownButtons[i] = nil
		end
		local list = menu.buttons
		if type(list) == "table" then
			for _, b in ipairs(list) do
				shownButtons[#shownButtons + 1] = b
			end
		else
			local pool = menu.buttonPool
			if type(pool) == "table" and type(pool.EnumerateActive) == "function" then
				for b in pool:EnumerateActive() do
					shownButtons[#shownButtons + 1] = b
				end
			end
		end
		-- Polestar's own indexed button joins the menu's layout, but is in neither Blizzard's list nor its pool.
		-- Include it when making room for our entry; never add it to Blizzard's tables or change its layout fields.
		local polestar = rawget(_G, "PolestarGameMenuButton")
		if polestar and polestar:GetParent() == menu then
			for _, b in ipairs(shownButtons) do
				if b == polestar then
					return shownButtons
				end
			end
			shownButtons[#shownButtons + 1] = polestar
		end
		return shownButtons
	end
	local SafeNumber = MelloUI.Safe.Number   -- (the section stands alone in the freeze tests: no file-level alias)
	-- a button's one anchor, its offsets plain numbers (point, relative frame, relative point, x, y); nil for anything
	-- else (no anchor, two, a secret)
	local function OneAnchor(b)
		if SafeNumber(b:GetNumPoints()) ~= 1 then
			return nil
		end
		local point, rel, relPoint, x, y = b:GetPoint(1)
		x, y = SafeNumber(x), SafeNumber(y)
		point, relPoint = MelloUI.Safe.Text(point), MelloUI.Safe.Text(relPoint)
		if not (x and y and point and relPoint) then
			return nil
		end
		return point, rel, relPoint, x, y
	end

	-- the entry: a button of the menu's own template (its look in every skin: the menu is the game's in each), made
	-- once, under UIParent; its label each placing (a palette switch shows at the next open)
	local function MakeEntry(menu)
		local template = MelloUI.Safe.Text(menu.buttonTemplate) or "MainMenuFrameButtonTemplate"
		entry = CreateFrame("Button", "MelloUIGameMenuEntry", UIParent, template)
		entry:Hide()
		Perf.SetScript(entry, "OnClick", MenuButtonClick)
	end

	local later = {}   -- the menu's buttons after the entry, filled again at each placing (nothing made per layout)
	-- the entry placed after the menu's own layout: true when it stands in the menu now
	local function PlaceEntry(menu)
		if not Inside() or menuParts.broken or MelloUI.Safe.GamepadUI() or not menu:IsShown() then
			return false
		end
		local buttons = ShownButtons(menu)
		-- under the last of Options and the Shop (the menu's first section)
		local anchor, after
		for _, b in ipairs(buttons) do
			local text = b ~= entry and b:IsShown() and b:GetText()
			if not MelloUI.Safe.IsSecret(text) and (text == GAMEMENU_OPTIONS or text == rawget(_G, "BLIZZARD_STORE")) then
				local at = SafeNumber(b.layoutIndex)
				if at and (not after or at > after) then
					anchor, after = b, at
				end
			end
		end
		if not anchor then
			return false
		end
		local w, h, menuH = SafeNumber(anchor:GetWidth()), SafeNumber(anchor:GetHeight()), SafeNumber(menu:GetHeight())
		local level, strata = SafeNumber(anchor:GetFrameLevel()), MelloUI.Safe.Text(menu:GetFrameStrata())
		if not (w and h and menuH and level and strata) or h <= 0 then
			return false
		end
		-- the buttons after it, each on its one plain anchor (all checked before any moves: all or nothing)
		for i = #later, 1, -1 do
			later[i] = nil
		end
		for _, b in ipairs(buttons) do
			local at = b ~= entry and b:IsShown() and SafeNumber(b.layoutIndex)
			if at and at > after then
				if not OneAnchor(b) then
					return false
				end
				later[#later + 1] = b
			end
		end
		if not entry then
			MakeEntry(menu)
		end
		if entry:GetParent() ~= menu then
			entry:SetParent(menu)
		end
		entry:SetFrameStrata(strata)
		entry:SetFrameLevel(level)
		entry:SetSize(w, h)
		entry:ClearAllPoints()
		entry:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -MENU.SECTION)
		entry:SetText(MelloUI:PaletteCode("selectedTrim") .. "Mello|r" .. MelloUI:PaletteCode("text") .. "UI|r")
		local shift = h + MENU.SECTION
		for _, b in ipairs(later) do
			local point, rel, relPoint, x, y = OneAnchor(b)
			b:ClearAllPoints()
			b:SetPoint(point, rel, relPoint, x, y - shift)
		end
		menu:SetHeight(menuH + shift)
		entry:Show()
		return true
	end

	-- the menu's layout ran (at each show, from its OnShow before MenuShown; again when it was marked dirty)
	local function MenuLaidOut(menu)
		local ok, placed = pcall(PlaceEntry, menu)
		if not ok then
			menuParts.broken = true   -- (once: the pill from then on, the error said)
			geterrorhandler()(placed)
			placed = false
		end
		if placed then
			menuParts.placed = true
			if menuButton then
				menuButton:Hide()
			end
			return
		end
		local was = menuParts.placed
		EntryAway()
		if was and menuParts.open then
			MenuShown(menu)   -- (no place now: the pill)
		end
	end

	-- the menu's buttons made anew (at each show, and on its events while open): the entry hidden until the layout
	-- after it places it again (its anchor was one of the buttons just released)
	local function MenuButtonsMade()
		if entry and menuParts.placed then
			entry:Hide()
		end
	end

	if GameMenuFrame then
		Perf.HookScript(GameMenuFrame, "OnShow", MenuShown)
		Perf.HookScript(GameMenuFrame, "OnHide", MenuHidden)
		if type(GameMenuFrame.InitButtons) == "function" then
			hooksecurefunc(GameMenuFrame, "InitButtons", MenuButtonsMade)
		end
		if type(GameMenuFrame.Layout) == "function" then
			hooksecurefunc(GameMenuFrame, "Layout", MenuLaidOut)
		end
	end
end

--------------------------------------------------------------------------------
-- Slash commands
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- /mello secrets: what this client offers for SECRET values (user, 2026-09-23:
-- "test the secret value tools on the client first"). Part 1, at once: which
-- of the secret-value APIs and widget methods exist. Part 2, armed until a
-- secret shows up (fight something with a target): what the client allows
-- with one -- concatenation, format, compare, arithmetic, SetText, SetAlpha,
-- a status bar. Every test runs in pcall on MelloUI's own throwaway widgets;
-- a secret is never printed, only "ok" / the error / whether the result is
-- itself secret.
--------------------------------------------------------------------------------

local probe

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local IsSecret = MelloUI.Safe.IsSecret

local function Lookup(path)
	local v = _G
	for part in path:gmatch("[^%.]+") do
		if type(v) ~= "table" then
			return nil
		end
		v = v[part]
	end
	return v
end

-- "ok" (and whether the result is secret), or the error, first line only
local function Try(fn, ...)
	local ok, result = pcall(fn, ...)
	if not ok then
		local text = tostring(result):gsub("^[^:]*:%d+: ", ""):match("^[^\n]*") or "?"
		return "|cffff6060error|r " .. text:sub(1, 110)
	end
	if IsSecret(result) then
		return "|cff60ff60ok|r, result SECRET"
	end
	if result == nil then
		return "|cff60ff60ok|r (nil)"
	end
	return "|cff60ff60ok|r, result plain"
end

local API = {
	"issecretvalue", "canaccessvalue", "hasanysecretvalues", "issecrettable",
	"C_Secrets.HasSecretRestrictions", "C_Secrets.ShouldAurasBeSecret", "C_Secrets.ShouldUnitIdentityBeSecret",
	"C_Secrets.ShouldCooldownsBeSecret", "C_Secrets.GetSpellAuraSecrecy", "C_Secrets.CanCompareUnitTokens",
	"C_RestrictedActions.IsAddOnRestrictionActive", "C_RestrictedActions.GetAddOnRestrictionState",
	"C_CurveUtil.CreateCurve", "C_CurveUtil.CreateColorCurve", "C_CurveUtil.EvaluateColorValueFromBoolean",
	"CurveConstants.ScaleTo100", "Enum.LuaCurveType",
	"UnitHealthPercent", "UnitHealthMissing", "UnitGetDetailedHealPrediction", "CreateUnitHealPredictionCalculator",
	"UnitCastingDuration", "UnitChannelDuration", "C_UnitAuras.GetAuraDuration", "C_UnitAuras.GetAuraDispelTypeColor",
	"AbbreviateNumbers", "CreateAbbreviateConfig",
	"C_StringUtil.TruncateWhenZero", "C_StringUtil.RoundToNearestString", "C_StringUtil.CreateNumericRuleFormatter",
	"C_DurationUtil.CreateDurationTextBinding", "Enum.StatusBarInterpolation",
	"C_EncodingUtil.SerializeCBOR", "C_EncodingUtil.CompressString", "C_EncodingUtil.EncodeBase64",
	"C_Navigation.GetFrame", "C_Navigation.GetDistance", "C_SuperTrack.SetSuperTrackedUserWaypoint",
}

local function ProbeAPIs()
	MelloUI:Print("Secret-value tools on this client (part 1 of 2):")
	local have, missing = {}, {}
	for _, path in ipairs(API) do
		if Lookup(path) ~= nil then
			have[#have + 1] = path
		else
			missing[#missing + 1] = path
		end
	end
	MelloUI:Print("  present (%d): %s", #have, table.concat(have, ", "))
	MelloUI:Print("  MISSING (%d): %s", #missing, #missing > 0 and table.concat(missing, ", ") or "none")

	-- widget methods, on throwaway widgets of our own
	local f = CreateFrame("Frame")
	local sb = CreateFrame("StatusBar", nil, f)
	local tex = f:CreateTexture()
	local methods = {
		{ "StatusBar:SetTimerDuration", sb.SetTimerDuration },
		{ "Region:SetAlphaFromBoolean", tex.SetAlphaFromBoolean },
		{ "Texture:SetVertexColorFromBoolean", tex.SetVertexColorFromBoolean },
		{ "Region:SetShownFromBoolean", tex.SetShownFromBoolean },
	}
	for _, m in ipairs(methods) do
		MelloUI:Print("  %s: %s", m[1], m[2] and "present" or "MISSING")
	end
	MelloUI:Print("  StatusBar:SetValue with smoothing: %s", Try(function()
		sb:SetMinMaxValues(0, 10)
		sb:SetValue(5, Enum.StatusBarInterpolation.ExponentialEaseOut)
		return true
	end))
	MelloUI:Print("  AuraContainer frame type: %s",
		Try(function() return CreateFrame("AuraContainer", nil, f, "CustomAuraContainerTemplate") end))
	if C_EventUtils and C_EventUtils.IsEventValid then
		MelloUI:Print("  event ADDON_RESTRICTION_STATE_CHANGED: %s",
			C_EventUtils.IsEventValid("ADDON_RESTRICTION_STATE_CHANGED") and "present" or "MISSING")
	end
	if C_Secrets and C_Secrets.HasSecretRestrictions then
		local ok, on = pcall(C_Secrets.HasSecretRestrictions)
		MelloUI:Print("  secret restrictions active on this client: %s", ok and not IsSecret(on) and tostring(on) or "?")
	end
	-- a colour curve on the player's own health (the player's is never secret)
	if C_CurveUtil and C_CurveUtil.CreateColorCurve and UnitHealthPercent then
		MelloUI:Print("  colour curve through UnitHealthPercent: %s", Try(function()
			local curve = C_CurveUtil.CreateColorCurve()
			if Enum.LuaCurveType then
				curve:SetType(Enum.LuaCurveType.Step)
			end
			-- (two palette colours, one each side of half health: any two
			-- tell whether the curve answers)
			local low, high = MelloUI.Palette.selectedTab, MelloUI.Palette.text   -- look-ok: a dump's probe, two colours
			curve:AddPoint(0, CreateColor(low[1], low[2], low[3], 1))
			curve:AddPoint(0.5, CreateColor(high[1], high[2], high[3], 1))
			local color = UnitHealthPercent("player", true, curve)
			return color and color.GetRGB and select(2, color:GetRGB())
		end))
	end
	f:Hide()
end

-- the first secret the game hands us: a health / power number of a unit in
-- reach, or a name
local UNITS = { "target", "focus", "mouseover", "nameplate1", "nameplate2", "nameplate3", "boss1", "party1" }
local function FindSecret()
	for _, unit in ipairs(UNITS) do
		for _, fn in ipairs({ UnitHealth, UnitHealthMax, UnitPower }) do
			local ok, v = pcall(fn, unit)
			if ok and IsSecret(v) then
				return v, unit, "number"
			end
		end
	end
	for _, unit in ipairs(UNITS) do
		local ok, v = pcall(UnitName, unit)
		if ok and IsSecret(v) then
			return v, unit, "name"
		end
	end
end

local function ProbeSecret(v, unit, kind)
	MelloUI:Print("Secret found (part 2 of 2): a %s of %s. What this client allows with it:", kind, unit)
	local f = CreateFrame("Frame")
	local fs = f:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
	local tex = f:CreateTexture()
	local sb = CreateFrame("StatusBar", nil, f)
	local tests = {
		{ "concatenate  \"x\" .. v", function() return "x" .. v end },
		{ "string.format(\"%s\", v)", function() return string.format("%s", v) end },
		{ "tostring(v)", function() return tostring(v) end },
		{ "compare  v == v", function() return v == v end },
		{ "boolean test  if v then", function() if v then return true end return false end },
		{ "table key  t[v]", function() return rawset({}, v, 1) ~= nil end },
		{ "fs:SetText(v)", function() fs:SetText(v); return fs:GetText() end },
		{ "fs:SetText(\"x\" .. v)", function() fs:SetText("x" .. v); return fs:GetText() end },
		{ "fs:SetFormattedText(\"%s\", v)", function() fs:SetFormattedText("%s", v); return fs:GetText() end },
	}
	if kind == "number" then
		local numeric = {
			{ "compare  v > 0", function() return v > 0 end },
			{ "arithmetic  v + 1", function() return v + 1 end },
			{ "string.format(\"%d\", v)", function() return string.format("%d", v) end },
			{ "AbbreviateNumbers(v)", function() return AbbreviateNumbers(v) end },
			{ "C_StringUtil.TruncateWhenZero(v)", function() return C_StringUtil.TruncateWhenZero(v) end },
			{ "tex:SetAlpha(v)", function() tex:SetAlpha(v); return tex:GetAlpha() end },
			{ "StatusBar SetMinMaxValues / SetValue", function() sb:SetMinMaxValues(0, UnitHealthMax(unit)); sb:SetValue(v); return true end },
			{ "UnitHealthPercent(unit, true, ScaleTo100)", function() return UnitHealthPercent(unit, true, CurveConstants.ScaleTo100) end },
		}
		for _, t in ipairs(numeric) do
			tests[#tests + 1] = t
		end
	end
	for _, t in ipairs(tests) do
		MelloUI:Print("  %-42s %s", t[1], Try(t[2]))
	end
	f:Hide()
	MelloUI:ShowLog("mello secrets")
end

local function ArmProbe()
	if not probe then
		probe = CreateFrame("Frame")
		Perf.SetScript(probe, "OnEvent", function(self)
			local v, unit, kind = FindSecret()
			if IsSecret(v) then
				self:UnregisterAllEvents()
				ProbeSecret(v, unit, kind)
			end
		end)
	end
	probe:RegisterEvent("PLAYER_TARGET_CHANGED")
	probe:RegisterEvent("PLAYER_REGEN_DISABLED")
	probe:RegisterEvent("UNIT_HEALTH")
	probe:RegisterEvent("NAME_PLATE_UNIT_ADDED")
end

function MelloUI:SecretProbe()
	self:ClearLog()
	ProbeAPIs()
	local v, unit, kind = FindSecret()
	if IsSecret(v) then
		ProbeSecret(v, unit, kind)
		return
	end
	ArmProbe()
	self:Print("No secret value in reach right now. Part 2 runs by itself as soon as the game hands one out: target an enemy and fight it. /mello secrets again re-runs part 1.")
	self:ShowLog("mello secrets")
end

--------------------------------------------------------------------------------
-- /mello auras: what this client's aura container offers (user, 2026-09-23:
-- MelloUI's own buff / debuff rows on the target frame, enemy nameplates and
-- the player's buffs, drawn by the game's AuraContainer so no aura data is
-- ever read). The retail 12.1 API is the guide; this lists what Forever
-- really has, and what the game's own aura frames are made of, before any
-- of it is used.
--------------------------------------------------------------------------------

local AURA_CONTAINER_METHODS = {
	"SetUnit", "GetUnit", "SetEnabled", "IsEnabled", "UpdateAllAuras",
	"AddAuraGroup", "AddAuraSlot", "GetAuraGroupFrame", "GetAuraGroupFrameCount", "HasAuraGroup",
	"SetAuraGroupFilterString", "SetAuraGroupLayout", "SetAuraGroupMaxFrameCount", "SetAuraGroupSortMethod",
	"SetAuraGroupCandidateFilters", "SetAuraGroupEnabled", "AddItemEnchantment",
	"SetFlowLayoutAnchorPoint", "SetFlowLayoutAxis", "SetFlowLayoutGrowthDirection",
	"SetFlowLayoutMaximumLineSize", "SetFlowLayoutPadding", "ResetFlowLayoutOptions",
	"SetAuraProcessingPolicy", "SetEditModePreviewEnabled",
}
local AURA_BUTTON_METHODS = {
	"SetIcon", "SetDurationCooldown", "SetDurationText", "SetApplicationCount", "SetApplicationBar",
	"AddDispelTypeTexture", "SetAuraBorder", "SetAuraSymbol", "SetCancelAuraButtons",
	"SetTooltipAnchorPoint", "SetHideTooltipInCombat", "SetRadialPandemicIndicator",
}
local AURA_GLOBALS = {
	"AuraContainerSortMethod", "AuraContainerSortDirection", "CustomAuraContainerAuraProcessingPolicy",
	"Enum.CustomAuraButtonDispelTypeTextureStyle", "Enum.CustomAuraButtonDispelTypeStealableFilter",
	"AnchorUtil.FlowLayoutAxis", "C_AuraContainerUtil", "GenerateClosure",
}

local function Keys(t, match)
	local out = {}
	if type(t) == "table" then
		for k in pairs(t) do
			if type(k) == "string" and (not match or k:lower():find(match, 1, true)) then
				out[#out + 1] = k
			end
		end
	end
	table.sort(out)
	return table.concat(out, ", ")
end

-- (0.20.1: players report weapon buffs -- a shaman's imbues -- missing from the buff rows) each weapon slot's
-- temporary enchant as the aura container reads it (C_PaperDollInfo.GetTemporaryEnchantmentInfo), as the game's own
-- buff bar reads it (C_Item.GetWeaponEnchantInfo: both of a weapon's, type 2 Temporary and 3 Imbue) and as the old
-- global answers, and MelloUI's weapon buttons on your rows (Buffs & Debuffs' own, read from the game bar's call)
local ENCHANT_SLOTS = { "MainHand", "OffHand", "Ranged" }
function MelloUI:AuraEnchantProbe(P)
	local function V(v)
		if IsSecret(v) then
			return "<secret>"
		end
		return tostring(v)
	end
	local slots, toInv = rawget(_G, "AuraContainerItemEnchantmentSlot"), rawget(_G, "AuraContainerItemEnchantmentToInventorySlot")
	local PD, CI, E = rawget(_G, "C_PaperDollInfo"), rawget(_G, "C_Item"), rawget(_G, "Enum")
	local ws = type(E) == "table" and E.WeaponSlot
	local auras = self:GetModule("Auras")
	P("Weapon enchants (put a weapon buff on first: an imbue, a poison, a sharpening stone or an oil; type 2 is"
		.. " Temporary, 3 Imbue):")
	for _, name in ipairs(ENCHANT_SLOTS) do
		local slot = type(slots) == "table" and slots[name] or nil
		local inv = type(toInv) == "table" and slot ~= nil and toInv[slot] or nil
		local a = "absent"
		if PD and PD.GetTemporaryEnchantmentInfo and inv then
			local ok, info = pcall(PD.GetTemporaryEnchantmentInfo, inv)
			if not ok then
				a = "error " .. tostring(info)
			elseif type(info) == "table" then
				a = string.format("enchant %s, %s ms, charges %s, expires %s", V(info.enchantID), V(info.remainingTimeMs),
					V(info.chargesRemaining), V(info.hasExpirationTime))
			else
				a = "nothing"
			end
		end
		local b = "absent"
		local id = type(ws) == "table" and ws[name] or nil
		if CI and CI.GetWeaponEnchantInfo and id ~= nil then
			local ok, out = pcall(function()
				local list, parts = CI.GetWeaponEnchantInfo(id), {}
				for _, e in pairs(list or {}) do
					parts[#parts + 1] = string.format("has %s type %s id %s %s ms x%s", V(e.hasEnchant), V(e.enchantType),
						V(e.enchantID), V(e.timeLeft), V(e.charges))
				end
				return #parts > 0 and table.concat(parts, "; ") or "none"
			end)
			b = ok and out or ("error " .. tostring(out))
		end
		P("  %s: container API: %s | game bar API: %s", name, a, b)
	end
	local count = auras and auras.isEnabled and auras.WeaponCount and auras.WeaponCount()
	P("  MelloUI's weapon buttons on your rows: %s", count and tostring(count) or "none (Buffs & Debuffs or Your Buffs And Debuffs off)")
	local legacy = rawget(_G, "GetWeaponEnchantInfo")
	if type(legacy) == "function" then
		local ok, out = pcall(function()
			local function Join(n, ...)
				local t = { ... }
				for i = 1, n do
					t[i] = V(t[i])
				end
				return table.concat(t, ", ", 1, n)
			end
			return Join(select("#", legacy()), legacy())
		end)
		P("  GetWeaponEnchantInfo(): %s", ok and out or ("error " .. tostring(out)))
	end
end

-- (0.20.1: AuraContainerProbe -- Modules/AuraProbe.lua, /melloaura, keeps MelloUI.AuraProbe as its own table, which
-- loaded after this file and took the name: /mello auras called a table)
function MelloUI:AuraContainerProbe()
	self:ClearLog()
	local P = function(...) self:Print(...) end
	local okC, c = pcall(CreateFrame, "AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
	if not (okC and c) then
		P("AuraContainer: cannot be created here (%s). Nothing else to probe.", tostring(c))
		self:ShowLog("mello auras")
		return
	end
	c:Hide()
	local have, miss = {}, {}
	for _, m in ipairs(AURA_CONTAINER_METHODS) do
		if type(c[m]) == "function" then have[#have + 1] = m else miss[#miss + 1] = m end
	end
	P("Container methods present (%d): %s", #have, table.concat(have, ", "))
	P("Container methods MISSING (%d): %s", #miss, #miss > 0 and table.concat(miss, ", ") or "none")
	for _, g in ipairs(AURA_GLOBALS) do
		local v = Lookup(g)
		P("  %s: %s%s", g, type(v), type(v) == "table" and (" { " .. Keys(v) .. " }") or "")
	end
	-- a group on the player's auras: every button it makes is looked at
	local buttons, initErr = {}, nil
	local okG, errG = pcall(function()
		c:SetSize(200, 40)
		c:SetPoint("CENTER")
		c:SetUnit("player")
		c:AddAuraGroup("melloProbe", "HELPFUL", {
			maxFrameCount = 4,
			initializeFrame = function(button)
				buttons[#buttons + 1] = button
				local ok, e = pcall(function()
					button:SetSize(24, 24)
					local icon = button:CreateTexture(nil, "BORDER")
					icon:SetAllPoints()
					button:SetIcon(icon)
				end)
				if not ok then initErr = e end
			end,
		})
		c:Show()
		c:UpdateAllAuras()
	end)
	P("AddAuraGroup on your buffs: %s%s", okG and "ok" or "FAILED", okG and "" or (": " .. tostring(errG)))
	local okN, n = pcall(c.GetAuraGroupFrameCount, c, "melloProbe")
	P("  buttons in the group: %s (you have to have a buff for any)", tostring(okN and n or n))
	if initErr then
		P("  a button's set-up failed: %s", tostring(initErr))
	end
	local b = buttons[1]
	if b then
		P("  a button is a %s", tostring(b.GetObjectType and b:GetObjectType()))
		local bh, bm = {}, {}
		for _, m in ipairs(AURA_BUTTON_METHODS) do
			if type(b[m]) == "function" then bh[#bh + 1] = m else bm[#bm + 1] = m end
		end
		P("Button methods present (%d): %s", #bh, table.concat(bh, ", "))
		P("Button methods MISSING (%d): %s", #bm, #bm > 0 and table.concat(bm, ", ") or "none")
	else
		P("  no button was made: buff yourself (or have any buff) and run /mello auras again for the button methods.")
	end
	pcall(c.SetEnabled, c, false)
	c:Hide()
	self:AuraEnchantProbe(P)
	-- the game's own aura frames: what they are made of on this client
	local function Kind(f)
		return f and f.GetObjectType and f:GetObjectType() or type(f)
	end
	P("Game's buff frame: BuffFrame %s, DebuffFrame %s; aura keys: %s", Kind(BuffFrame), Kind(DebuffFrame), Keys(BuffFrame, "aura"))
	P("  BuffFrame.AuraContainer: %s", Kind(BuffFrame and BuffFrame.AuraContainer))
	P("Game's target frame: aura keys %s", Keys(TargetFrame, "aura"))
	P("  TargetFrame.auraPools: %s, TargetFrame.AurasContainer: %s", Kind(TargetFrame and TargetFrame.auraPools), Kind(TargetFrame and TargetFrame.AurasContainer))
	local okP, plates = pcall(C_NamePlate.GetNamePlates)
	local uf = okP and type(plates) == "table" and plates[1] and plates[1].UnitFrame
	if uf then
		P("A nameplate's unit frame: aura keys %s", Keys(uf, "aura"))
		P("  UnitFrame.AurasFrame: %s; its keys: %s", Kind(uf.AurasFrame), Keys(uf.AurasFrame))
	else
		P("No nameplate on screen: stand near an enemy for the nameplate part.")
	end
	self:ShowLog("mello auras")
end

-- /mello's own command words (0.15.0, SPEC 7.2): these first words keep their
-- commands; anything else is a page word, the WHOLE text (/mello screen text
-- opens Screen Text), resolved by MelloUI:ConfigWord. `auras` stays the aura
-- probe: the Buffs & Debuffs page is /mello buffs. One list, which the
-- handler and its test read.
local RESERVED = {}
for _, word in ipairs({ "list", "enable", "disable", "profile", "profiles", "install", "layout", "edit", "perf", "cpu",
	"secrets", "auras", "preload", "dump", "status", "tutorial", "tour", "help", "preview", "keybind", "alts", "shield" }) do
	RESERVED[word] = true
end

-- /mello edit [dump] (0.15.0): Edit Layout's slash command, through its one
-- entry point MelloUI:StartEditLayout("slash") (a second /mello edit while
-- it shows is a leave, as Escape), and its dump (every element, plate and
-- layer into the log to copy). Core/EditLayout.lua is a file the update
-- added, loaded only after a full restart: until then one line says so.
-- Other words after it are a page's words as before ("/mello edit mode kit").
local EDIT_RESTART = "Edit Layout needs a full restart of the game after this update."
local EDIT_USAGE = "/mello edit (move and resize the interface) | /mello edit dump (every element it knows, to copy)"
local function EditCommand(rest, msg)
	if rest ~= "" and rest ~= "dump" then
		if MelloUI:ConfigWord(msg) then
			MelloUI:OpenConfig(msg)
		else
			MelloUI:Print(EDIT_USAGE)
		end
		return
	end
	local E = MelloUI.EditLayout
	if type(MelloUI.StartEditLayout) ~= "function" or type(E) ~= "table" then
		MelloUI:Print(EDIT_RESTART)
	elseif rest == "dump" then
		if type(E.Dump) == "function" then
			E:Dump()
		else
			MelloUI:Print(EDIT_RESTART)
		end
	else
		MelloUI:StartEditLayout("slash")
	end
end

SLASH_MELLOUI1 = "/mello"
SLASH_MELLOUI2 = "/melloui"
SlashCmdList.MELLOUI = function(msg)
	local raw = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	msg = raw:lower()
	local cmd, rest = msg:match("^(%S+)%s*(.-)$")
	-- a bare /mello matches nothing: no command opens the Configurator
	cmd, rest = cmd or "", rest or ""
	-- profile names keep their case (a name saved from the window is
	-- stored as typed; lowercasing here found none of them)
	local rawRest = raw:match("^%S+%s*(.-)$") or ""

	if cmd ~= "" and not RESERVED[cmd] then
		-- (0.17.0) "<module> test": a module's own sample, its SlashTest
		-- (/mello combattext test: Combat Text's burst)
		if rest == "test" then
			local module = ModuleByName(cmd)
			if module and type(module.SlashTest) == "function" then
				module:SlashTest()
				return
			end
		end
		-- "<module> <word>": a module's own word (module.SlashWords[word]:
		-- /mello combattext order, Combat Text's event order log)
		if rest ~= "" then
			local module = ModuleByName(cmd)
			local words = module and module.SlashWords
			local fn = type(words) == "table" and words[rest]
			if type(fn) == "function" then
				fn()
				return
			end
		end
		-- a page word: the whole text
		if MelloUI:ConfigWord(msg) then
			MelloUI:OpenConfig(msg)
		else
			MelloUI:Print("Unknown command or page '%s'. /mello help lists the commands, /mello list the modules.", raw)
		end
		return
	end
	if cmd == "list" then
		MelloUI:Print("Modules:")
		for name, module in MelloUI:IterateModules() do
			local state = MelloUI:IsModuleEnabled(name) and "|cff40ff40on|r" or "|cffff4040off|r"
			print(string.format("   %s  -  %s (%s)", state, module.title, name))
		end
	elseif cmd == "enable" or cmd == "disable" then
		local module = ModuleByName(rest)
		if module then
			MelloUI:SetModuleEnabled(module.name, cmd == "enable")
			MelloUI:RefreshConfig()
			MelloUI:Print("%s %s", module.title, cmd == "enable" and "enabled" or "disabled")
		else
			MelloUI:Print("Unknown module '%s'. Use /mello list.", rest)
		end
	elseif cmd == "profile" or cmd == "profiles" then
		local sub, name = rest:match("^(%S+)%s*(.-)$")
		if sub then
			name = rawRest:match("^%S+%s*(.-)$") or name
		end
		if sub == "save" and name ~= "" then
			local ok, err = MelloUI:SaveProfile(name)
			MelloUI:Print(ok and ("Profile '" .. name .. "' saved.") or err)
		elseif sub == "load" and name ~= "" then
			local loaded = MelloUI:LoadProfile(name)
			MelloUI:Print(loaded and ("Profile '" .. name .. "' loaded.") or ("No profile '" .. name .. "'."))
			if loaded then
				CONFIG.OfferProfileFit(name)
			end
		elseif sub == "delete" and name ~= "" then
			MelloUI:Print(MelloUI:DeleteProfile(name) and ("Profile '" .. name .. "' deleted.") or ("No profile '" .. name .. "'."))
		elseif sub == "default" then
			if name == "" or name == "none" then
				MelloUI:SetDefaultProfile(nil)
				MelloUI:Print("No default profile.")
			else
				MelloUI:Print(MelloUI:SetDefaultProfile(name) and ("'" .. name .. "' is applied on a fresh install.") or ("No profile '" .. name .. "'."))
			end
		elseif sub == "export" and name ~= "" then
			local str, err = MelloUI:ExportProfile(name)
			if str then
				MelloUI:ShowText(MelloUI.Lang.F("share string of '%s' (%d characters)", name, #str), str)
			else
				MelloUI:Print("Could not share '%s': %s.", name, err)
			end
		elseif sub == "import" and name ~= "" then
			MelloUI:ShowPaste(MelloUI.Lang.F("paste a MelloUI profile string for '%s'", name), function(text)
				local ok, known, total = MelloUI:ImportProfile(name, text)
				if not ok then
					MelloUI:Print("Not imported: %s.", known)
					return false
				end
				MelloUI:Print("Profile '%s' imported (%d settings). /mello profile load %s to use it.", name, total, name)
				MelloUI:RefreshConfig()
				return true
			end)
		elseif sub == "list" or sub == nil then
			local names = ProfileNames()
			MelloUI:Print("Profiles (%d). Active: %s, default: %s.", #names, tostring(MelloUI.db.activeProfile or "none"), tostring(MelloUI.db.defaultProfile or "none"))
			for _, n in ipairs(names) do
				print("   " .. n .. (MelloUI:IsProfileBaked(n) and "  (comes with MelloUI)" or ""))
			end
		else
			MelloUI:Print("/mello profile save <name> | load <name> | delete <name> | default <name|none> | export <name> | import <name> | list")
		end
		MelloUI:RefreshConfig()
	elseif cmd == "install" then
		-- the installer (Core/InstallerWindow.lua; its own refusals: the
		-- settings still loading, combat, Edit Mode open)
		if MelloUI.OpenInstaller then
			MelloUI:OpenInstaller("command")
		else
			MelloUI:Print("The installer is not available.")
		end
	elseif cmd == "layout" then
		-- (1.0) the Edit Mode places Edit Layout keeps and what the login did with them (EditLayoutBridge's B.Dump)
		local bridge = MelloUI.EditLayout and MelloUI.EditLayout.Bridge
		if rest == "places" and bridge and bridge.Dump then
			bridge.Dump()
			return
		end
		-- (2.1.0, el-15) what the game and MelloUI hold for the Edit Mode layout, read only, in the copy window
		if rest == "check" and MelloUI.EditModeLayoutCheck then
			MelloUI:ClearLog()
			MelloUI:EditModeLayoutCheck(function(fmt, ...)
				MelloUI:Print(fmt, ...)
			end)
			MelloUI:ShowLog("Edit Mode layout check")
			return
		end
		if rest == "export" then
			local text, name = MelloUI:ExportEditModeLayout()
			if text then
				MelloUI:ClearLog()
				MelloUI:Print("Edit Mode layout '%s' (%d chars), the game's share string, ready to copy:", tostring(name), #text)
				MelloUI:Print("%s", text)
				MelloUI:ShowLog("Edit Mode layout")
			else
				MelloUI:Print("Edit Mode layout: %s", tostring(name))
			end
		elseif rest == "apply" then
			local ok, why = MelloUI:ApplyEditModeLayout()
			if not ok then
				MelloUI:Print("Edit Mode layout: %s", tostring(why))
			end
		else
			MelloUI:Print("Edit Mode layout: %s", MelloUI:EditModeLayoutStatus())
			MelloUI:Print("/mello layout export (the active layout's share string, to copy) | apply (Mello's layout, fitted to your screen, into Edit Mode and made active) | check (what the game holds for the layout, to copy and send)")
		end
	elseif cmd == "edit" then
		EditCommand(rest, msg)
	elseif cmd == "keybind" then
		-- (0.19.9) MelloUI's own Keybind Mode (Modules/KeybindMode.lua)
		if MelloUI.KeybindMode then
			MelloUI.KeybindMode:Start("slash")
		end
	elseif cmd == "alts" then
		-- (0.19.9) the Quest List's account record: your characters, or one let go
		if MelloUI.QuestList and MelloUI.QuestList.Record then
			MelloUI.QuestList.Record.Slash(rest)
		end
	elseif cmd == "preview" then
		if MelloUI.Preview then
			MelloUI.Preview.Slash(rest)
		end
	elseif cmd == "perf" then
		SlashCmdList.MELLOPERF(rest or "")
	elseif cmd == "cpu" then
		if not (GetCVar and GetCVar("scriptProfile") == "1") then
			MelloUI:Print("CPU profiling is off. Run  /console scriptProfile 1  then /reload, and /mello cpu again. Turn it off afterwards with  /console scriptProfile 0  (profiling itself costs a little performance).")
			return
		end
		if rest == "reset" then
			ResetCPUUsage()
			MelloUI:Print("CPU counters reset. Play a while, then /mello cpu.")
			return
		end
		UpdateAddOnCPUUsage()
		local total = GetAddOnCPUUsage(ADDON_NAME) or 0
		local rows = {}
		for _, entry in ipairs(MelloUI.profiled) do
			local ms, calls
			if type(entry.target) == "function" then
				ms, calls = GetFunctionCPUUsage(entry.target, true)
			elseif type(entry.target) == "table" then
				ms, calls = GetFrameCPUUsage(entry.target, true)
			end
			if ms and ms > 0 then
				rows[#rows + 1] = { module = entry.module, label = entry.label, ms = ms, calls = calls or 0 }
			end
		end
		table.sort(rows, function(a, b) return a.ms > b.ms end)
		MelloUI:Print("CPU since login or the last reset: %.0f ms in MelloUI in total.", total)
		for i, row in ipairs(rows) do
			if i > 25 or row.ms < 0.5 then
				break
			end
			print(string.format("   %8.1f ms  %6d calls  %s: %s", row.ms, row.calls, row.module, row.label))
		end
		print("   Hooks and handlers not listed used less than half a millisecond. /mello cpu reset clears the counters.")
	elseif cmd == "shield" then
		-- (2.1.0, fr-19) the Personal Display's shield column as it stands and how it came to it, in the copy window
		-- (its own word: /mello personal shield)
		local module = ModuleByName("PersonalDisplay")
		local fn = module and type(module.SlashWords) == "table" and module.SlashWords.shield
		if type(fn) == "function" then
			fn()
		else
			MelloUI:Print("The Personal Display is not loaded.")
		end
	elseif cmd == "secrets" then
		MelloUI:SecretProbe()
	elseif cmd == "auras" then
		MelloUI:AuraContainerProbe()
	elseif cmd == "preload" then
		-- Preload Artwork (UI Modifications): how many files are held, and how
		-- many the client says are in memory already
		local Kit = MelloUI.Kit
		local held, loaded = 0, nil
		if Kit and Kit.PreloadStatus then
			held, loaded = Kit:PreloadStatus()
		end
		if held == 0 then
			MelloUI:Print("Preload Artwork: nothing held (the option, the reskin or UI Modifications is off).")
		elseif loaded then
			MelloUI:Print("Preload Artwork: %d files held, %d of them loaded.", held, loaded)
		else
			MelloUI:Print("Preload Artwork: %d files held (this client does not report which are loaded).", held)
		end
	elseif cmd == "dump" then
		-- printed through MelloUI:Print (kept for the copy window), nested
		-- tables written out one level deep (the window positions), and the
		-- copy window opened at the end (user, 2026-09-21)
		MelloUI:ClearLog()
		local function Value(v)
			if type(v) == "table" then
				local parts, keys = {}, {}
				for k in pairs(v) do keys[#keys + 1] = tostring(k) end
				table.sort(keys)
				for _, k in ipairs(keys) do
					local inner = v[k]
					if type(inner) == "table" then
						local fields = {}
						for ik, iv in pairs(inner) do fields[#fields + 1] = tostring(ik) .. "=" .. tostring(iv) end
						table.sort(fields)
						inner = "{ " .. table.concat(fields, ", ") .. " }"
					end
					parts[#parts + 1] = k .. " = " .. tostring(inner)
				end
				return #parts > 0 and ("{ " .. table.concat(parts, "; ") .. " }") or "{}"
			end
			return tostring(v)
		end
		local function DumpModule(name, module)
			local db = MelloUI:GetModuleDB(name)
			local state = MelloUI:IsModuleEnabled(name) and "on" or "off"
			MelloUI:Print("%s (%s)", module.title, state)
			local keys = {}
			for k in pairs(db) do keys[#keys + 1] = tostring(k) end
			table.sort(keys)
			for _, k in ipairs(keys) do
				MelloUI:Print("   %s = %s", k, Value(db[k]))
			end
		end
		local target = ModuleByName(rest)
		if target then
			DumpModule(target.name, target)
		else
			for name, module in MelloUI:IterateModules() do
				DumpModule(name, module)
			end
		end
		MelloUI:ShowLog("dump " .. tostring(rest or ""))
	elseif cmd == "status" then
		-- (the palette's colours: gold for what is in place, muted for what
		-- is not)
		local gold, muted = MelloUI:PaletteCode("selectedTrim"), MelloUI:PaletteCode("mutedText")
		MelloUI:Print("Status (v%s):", tostring(MelloUI.version))
		-- (the client's late load is looked for a minute after login: a
		-- fresh start only once that look is over)
		local none = MelloUI.savedVariablesNone or (MelloUI.initialized and not MelloUI.adoptTicker)
		if not MelloUI.dbIsTemporary then
			print(string.format("   Saved variables: %sloaded by the client|r (at %s)", gold, tostring(MelloUI.savedVariablesStage or "?")))
		elseif none then
			print(string.format("   Saved variables: %snone found|r (a fresh start)", muted))
		else
			print(string.format("   Saved variables: %snot loaded yet|r (still looking)", muted))
		end
		local source
		if not MelloUI.dbIsTemporary then
			source = gold .. "saved variables|r"
		elseif none then
			source = muted .. "defaults|r (a fresh start)"
		else
			source = muted .. "defaults|r (for now, while the saved settings are looked for)"
		end
		print("   Settings in use come from: " .. source)
	elseif cmd == "tutorial" or cmd == "tour" then
		if MelloUI.Tutorial then
			MelloUI.Tutorial:Start()
		end
	elseif cmd == "help" then
		MelloUI:Print("Commands:")
		for _, c in ipairs(COMMANDS) do
			print(string.format("   %-26s %s", c[1], c[2]))
		end
		-- /melloperf is in COMMANDS now; these are the tuning ones
		print("   /mello dump [m]            print the stored settings of all modules or one module")
		print("   /mello edit dump           every element Edit Layout knows, and why one has no plate")
		print("   /mello cpu                 CPU time per handler (old; needs scriptProfile)")
		print("   /mello preload             how much of the artwork is preloaded")
		print("   /mello secrets             which secret-value tools this client has, and what a secret allows")
		print("   /mello auras               what this client's aura container offers (for MelloUI's own aura rows)")
		print("   /mello widgets column      the widget column as it stands: each widget, what shows, the rows")
	else
		-- (a bare /mello: the page shown last, or the window closed)
		MelloUI:OpenConfig(nil)
	end
end
