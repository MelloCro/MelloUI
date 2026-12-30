--------------------------------------------------------------------------------
-- MelloUI - ConfigLayout
--
-- Where every option of the Configurator lives (0.15.0, the rebuild; the
-- user, 2026-09-27/28: a grouped side list, one page per element with its
-- tabs on top and the same sections in the same order on every tab, a picker
-- where an element has parts with the same rows, and every option in exactly
-- ONE place). This file is data only: the modules keep their option schemas
-- (type, key, name, desc, values, range, parent / requires, new) as the
-- DEFINITIONS, and Core/Config.lua builds the side list, the pages, the
-- search and the /mello words from what is here. Moving an option is moving
-- its one R line (and, for a global setting, its Link lines).
--
--   L.SECTIONS  the sections of a tab, in their fixed order; one with no
--               rows is left out
--   L.groups    the side list: { title = header or nil, entries = { page
--               keys } }, in order
--   L.pages     [page key] = { title, icon, flavour, tabs, module,
--               switchLabel, switchDesc, picker, preview, own }
--       icon        "module:<Name>" (that module's registry icon) or a path
--       flavour     the header's line; nil: the page module's own (registry)
--       tabs        the tab names, in order (one tab: no tab row)
--       module      the module whose switch sits in the page header (a page
--                   several modules share has none: each such module's
--                   switch is the first row of its tab)
--       switchLabel / switchDesc  that switch's label and tooltip when not
--                   the plain "Enabled" (Look's: it is UI Modifications')
--       picker      { label, noun, picks = { { key, label }, ... } } or
--                   { label, noun, from = "windows" }: the registry's kit
--                   panels whose `window.tab` is "Windows" and that have no
--                   `switch` (not the Quest Tracker's), by label; a pick's
--                   key is the panel module's name
--       preview     the live preview the header shows ("unitframe")
--       own         Home and Profiles: the Configurator's own pages
--   L.words     /mello words the page list does not give by itself (lower
--               case, spaces removed): word = { page[, tab][, pick = key] };
--               never one of /mello's own command words
--   L.unplaced  ["Module.key"] = why: a schema option that has no R line on
--               purpose (the checks fail on any other without one)
--   L.Define(R, Link)  lays every row, in order; run once when first needed
--               (the Configurator's first open, a /mello word), never at load
--
-- R(page, tab, section, what[, extra]): one row, at the end of its section.
--   what   "Module.key"          a setting of that module (its schema option)
--          "Module.#Name"        the module's button option of that name
--          "Module.!enabled"     the module's own switch (IsModuleEnabled)
--          { [pick] = id, ["*"] = id }  a row whose setting is another key
--                                per pick ("*": every pick not named); a
--                                pick with none shows the row dimmed
--          { from = "windows" }  UIModifications.<Panel>, one per window pick
--          { prefix = "Module.#" }  every such button, in the module's order
--   extra  name        the row's label (else the schema's name)
--          wide        the hint of a row that is one key for every pick
--          picture     true: a picture row (its choices from Kit.borderKinds
--                      by key, else the key owner's PickerGroups section)
--          swatch      "palette": the palette's swatch left of the control
--          free        true: works with UI Modifications off, so the row is
--                      never dimmed for it being off. UI Modifications'
--                      own such keys say so in their definitions too (the
--                      definition's `free`); Tweaks' notice keys are read
--                      by Core itself with Tweaks off (Core/Notice.lua,
--                      Core/CentreText.lua, MelloUI:Notice)
--          gate        "Module.key": live only while that switch is on
--          always      true (2.1.120): works with its key's own module off too,
--                      so that switch never puts the row to sleep
--          owner       "Module": while the key's own module is off, the row
--                      sleeps with THAT module's switches instead (any-of:
--                      a setting a core module reads from a kit panel's key
--                      until the key moves; one-look D6)
--          when        { key, value, line }: live only while that setting
--                      has that value; `line` is the hint while it has not.
--                      { key, notValue, line } (0.17.0): live while it has
--                      any other value.
--                      { any = { parts }, line } (0.19.4): live while ANY
--                      part holds; { all = { parts }, line }: while every
--                      part does. A part is { key, value } or { key,
--                      notValue }, or itself an any / all (its own line
--                      unused)
--          whenFor     { [id] = when } (0.19.4): on a row with a key per
--                      pick, a `when` for that key alone (it wins over
--                      `when`)
--          also        { [id] = text }: frames with no pick that key reaches
--                      too (the shared hint's tail)
--          reveal      "Module.key" (2.1.76): the row is laid only while that
--                      module's saved value is true (read as the pages are
--                      laid) -- an easter egg's switch, shown once it played
-- Link(page, tab, section, target, label[, extra]): a row naming a setting
-- whose one place is another page (its value and a button to it), at the end
-- of its section; target an id, or { [pick] = id } on a picker page. The
-- button's page, tab and pick are those of the target's own R line. extra
-- (0.19.4): { when = ... }, as a row's: the link sleeps with that line while
-- it does not hold.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI

local L = {}
MelloUI.ConfigLayout = L

-- (Text-to-Speech: Voice Over's text-to-speech voices, speed and volume, the
-- user 2026-09-29; the other pages have no row there, so they never show it)
L.SECTIONS = { "General", "Look", "Text", "Layout", "Behaviour", "Sound", "Text-to-Speech", "Advanced" }

-- (2026-10-20, the user: "go all the way with the new icons") a group's `icon` and a page's `set`: their pictures
-- in MelloUI's icon set (Media/Textures/Icons), shown bare (pick A); a page's `icon` still names its module for
-- its flavour line
L.groups = {
	{ entries = { "Home" } },
	{ title = "The look", icon = "cat_look", entries = { "Look", "Windows", "Fader", "Animations", "Oldschool" } },
	-- (2.1.30; the user, 2026-11-09: "navigating those settings to switch them from Default to Custom ones is a
	-- nightmare, i want 1 dedicated category, on the Left side of the Configurator, Buffs & Debuffs" -- a page of its
	-- own in the side list)
	-- (2.1.84; the user, 2026-11-24, of Buffs & Debuffs, Chat and Quality of Life each standing as a category of one
	-- page -- 2.1.52's pick "B: as categories": "Make them plain rows inside") plain entries of their neighbouring
	-- groups: Buffs & Debuffs and Chat of Frames and bars, Quality of Life of Quests and travel. (A group of one page
	-- would still be drawn as a category: RailGroups, W.NavRail's `category` -- none stands here now)
	{ title = "Frames and bars", icon = "cat_frames", entries = { "UnitGroupFrames", "Nameplates", "ActionBars", "Minimap",
		"BarsMeters", "Buffs", "Chat" } },
	-- (1.2.4, the configurator shell -- the user, 2026-10-27: "11 tabs is fine, build the Quality of Life page")
	{ title = "Quests and travel", icon = "cat_quests", entries = { "QuestTracker", "QuestList", "Route", "Map",
		"QualityOfLife" } },
	{ title = "Sound", icon = "cat_sound", entries = { "VoiceOver", "CustomSounds" } },
	{ entries = { "Profiles" } },
}

-- (2.1.84, the feature bar -- the user's pick A of the switches sketch, 2026-11-24, docs/plans/
-- config-switches-sidelist.md: "one bar on top of every tab that is a feature", in place of the three places a
-- feature's switch stood in: the page's header, a tab's first row, a row inside a frame's own settings) a tab's own
-- switch: [page][tab] = the setting -- its R line stays (a search finds it, a reset reaches it), its row is not made:
-- the bar on top of the tab is its place (Core/Config.lua's CONFIG.Bar). A tab not named here shows its page's own
-- switch there (the page's `module`), or no bar at all.
do
	local UF, NP, AB = "UIModifications.qol_UnitFrames", "UIModifications.qol_Nameplates", "ActionBars.!enabled"
	local GF = "GroupFrames.!enabled"
	L.bars = {
		UnitGroupFrames = { ["player:element"] = UF, ["target:element"] = UF, ["focus:element"] = UF,
			["pet:element"] = UF, ["party:element"] = GF, ["raid:element"] = GF,
			["personal:element"] = "PersonalDisplay.!enabled" },
		Nameplates = { ["enemies:element"] = NP, ["npcs:element"] = NP, ["friendly:element"] = NP,
			["objects:element"] = "Sparkles.!enabled" },
		ActionBars = { ["actionbars:element"] = AB, ["menubags:element"] = AB, ["xprep:element"] = AB,
			["swing:element"] = "SwingTimers.!enabled" },
		Minimap = { ["services:element"] = "Services.!enabled" },
		BarsMeters = { ["Damage Meter"] = "Meter.!enabled" },
		Buffs = { ["Your Buffs"] = "Auras.player" },
		Chat = { ["Chat Frame"] = "UIModifications.qol_Chat" },
		Route = { Beta = "Route.pathfinding2" },
		Map = { ["Dungeon Info"] = "DungeonInfo.!enabled" },
		QualityOfLife = { Vendor = "UIModifications.qol_Vendor", Restock = "Restock.!enabled",
			["Combat Text"] = "CombatText.!enabled", Gains = "Gains.!enabled",
			["Error Messages"] = "UIModifications.qol_ErrorFilter", Reminders = "Reminders.!enabled",
			Widgets = "Widgets.!enabled", Mail = "MailRecipients.!enabled", ["Role Picker"] = "RolePicker.!enabled",
			["Dungeon Call"] = "DungeonCall.!enabled",   -- (2.1.116)
			["FPS / Latency"] = "UIModifications.qol_Stats", Tooltip = "UIModifications.qol_Tooltip" },
	}
	-- a beta's switch: [the setting] = its bar's paragraphs, shown in full; off, its page is not marked as partly on
	L.betas = {
		["Route.pathfinding2"] = {
			"A new way of working out your routes. It leads you to each flight master and boat in turn, counts on your mount's speed, and can use your Hearthstone, stop for repairs and steer clear of danger.",
			"Why it is a beta: it changes how every route is found and is still being tested by players, so a route may sometimes look odd. It stays off until you switch it on, and switching it off brings the normal routes back.",
		},
	}
	-- the bar's one line where the setting's own first sentence is too long for it (the whole text stays the
	-- switch's tooltip): [the setting] = the line; a page's own switch by "<Module>.!enabled"
	L.barLines = {
		["UIModifications.!enabled"] = "MelloUI's interface features: Unit Frames, Nameplates, Chat, Tooltip, Fonts, "
			.. "Dark Mode, Bar Textures and more.",
		[UF] = "MelloUI on the unit frames: yours, your target's, focus's and pet's, with everything on them.",
		[NP] = "Everything MelloUI puts on the game's nameplates: sizes, texts, your debuffs, the cast bar.",
		[AB] = "MelloUI on the bars: its own action, stance and pet bars, micro menu, bag bar and experience bars.",
		["MailRecipients.!enabled"] = "A button beside the mailbox's To field lists your characters and your friends' "
			.. "to pick from.",
	}
end

L.pages = {
	Home = { title = "Home", own = true },
	-- the global look: every element's page links here (its header switch
	-- is UI Modifications', which takes the reskin and every folded feature
	-- with it)
	Look = { title = "Look", icon = "module:UIModifications", set = "page_look", module = "UIModifications",
		flavour = "The look of the whole interface: its skin, the soft shade, every font and texture, the colours, icons and Dark Mode. The painted reskin and its palettes are on the Oldschool page.",
		switchLabel = "UI Modifications",
		switchDesc = "The painted reskin and MelloUI's interface features: Vendor, Error Messages, Nameplates, Unit Frames, Chat, Tooltip, Fonts, Dark Mode, Bar Textures and FPS / Latency, and hiding the micro menu, bag bar and minimap coordinates. Off: all of them stop, and Edit Layout lets go of the game's windows; the palette, the UI Shade, Reduce Motion and the notices keep working.",
		tabs = { "General", "Fonts", "Textures", "Colours", "Icons", "Dark Mode" },
		-- (1.2.4, Look's homes: every font and every bar texture, background and border here, a card per part of the
		-- interface after the tab's own sections -- Core/Config.lua's Lay.Card; the frames' pages link here)
		cards = { Fonts = { "Unit Frames", "Party & Raid", "Buffs & Debuffs", "Personal Display", "Quest Tracker",
			"FPS / Latency" }, Textures = { "Bars", "Backgrounds", "Borders" },   -- (2.1.85: Combat Text's size in its own tab)
			-- (2.1.117: 2.1.54's type border wheels named here too -- their card was made at its first row, last)
			Colours = { "Class Colours", "Power Colours", "NPC Colours", "Debuff Type Colours" } } },
	-- (1.0, the user, 2026-10-20: "once you disable MelloUI_OldSchool, the "Window" category disappears from the
	-- Configurator, but that means that people cant configure their Bag anymore") made with or without
	-- MelloUI_Oldschool: its picker's `own` windows are the ones MelloUI's own settings belong to (the bag window and
	-- the bank by kind, Discard, the split box), always there; the painted skins of the game's windows join them with
	-- Oldschool loaded (the registry's windows, these four among them, the same keys and labels)
	Windows = { title = "Windows", icon = "module:CharacterPanel", set = "page_windows",
		flavour = "The bag window and the game's windows, one at a time: pick a window.",
		tabs = { "Windows" },
		picker = { label = "Window", noun = "window", from = "windows", own = {
			{ "BackpackPanel", "Bags", "MelloUI's bag window: your items by kind, its layout and behaviour." },
			{ "BankPanel", "Bank", "The bank by kind, inside the game's bank window." },
			{ "LootPanel", "Loot windows", "The loot window's Discard button and Loot All Key." },
			{ "StackSplitPanel", "Split stack", "The split box's mouse wheel and half button." } } } },
	-- (0.17.0) which parts fade away, and when they come back (one look: no
	-- header switch -- the Fader runs while any element fades)
	-- (1.2.4, the configurator audit -- the user, 2026-10-28: "we have a Fader Category, and even tho most of our
	-- windows can be faded only a few show up there") every fading part here, on the tab of its kind (Fader.lua's
	-- LIST), and how they fade (General: Look's Fading tab until then); each element's page links to its Fade
	Fader = { title = "Fader", icon = "module:Fader", set = "page_fader",
		flavour = "Fade parts of the interface while you don't need them: pick when each one shows.",
		tabs = { "General", "Frames", "Bars", "Chat, Map & More" } },
	-- (2.1.20; the user, 2026-11-08: "People are confused on where to find and turn off animations they dont want, why
	-- dont we move the animations to its separate category", then the sketch's picks 1A 2A 3A 4A,
	-- docs/plans/animations-page.md) every animation MelloUI plays, one place: Reduce Motion on top, a tab for each
	-- place they play, a Play beside each row (CONFIG.Play); nothing left behind on the pages they came from. The glows
	-- that tell you something (threat, resting, Debuff Glow, Low Health, Loss Of Control, Loot Sparkles) stay there
	-- (2.1.30; the user, 2026-11-09: the newer pages' own pictures in every look -- Animations', Buffs & Debuffs', the
	-- Map's: page_animations, page_buffs, page_map; Default's the game's, Core/Skin.lua)
	Animations = { title = "Animations", icon = "Interface\\Icons\\Spell_Holy_Renew", set = "page_animations",
		flavour = "Every animation MelloUI plays, in one place. Press Play beside one to see it before you choose.",
		tabs = { "General", "Frames", "Nameplates", "Bars & Windows", "Travel" },
		cards = { Frames = { "Heal Effects", "Cooldown Effects", "MelloUI Players", "Personal Display" },
			["Bars & Windows"] = { "Action Bars", "XP Bar", "Bag Window", "Quest Tracker", "Quest Moments", "Role Picker",
				"Dungeon Call", "Book", "NPC Talk Scroll", "Services Bar" } } },
	-- (one look C8, the user 2026-10-15: one designer per family) the player, target, focus, pet, your buffs, the
	-- party and raid frames (MelloUI's own) and the Personal Display: pick a frame, then a part of it; its own
	-- options under the part's (docs/plans/onelook-designer/c7-lite.md, ugf-audit.md)
	UnitGroupFrames = { title = "Unit & Group Frames", icon = "module:UnitFrames", set = "page_frames", designer = true,
		flavour = "You, your target and your group: pick a frame, click a part of it, change it.",
		-- (2026-10-20, the user: "i also want user to be able to click and move stuff around, for example draging
		-- the name, the hp text etc") the frames' stage: Config Preview's 'unitframes' kind, the real frame's copy
		-- with its name and values dragged, sized and hidden there (their places Unit Frames' `parts`, the real
		-- frames' too); the `sample` slot (the corner sample, 1.5x) until then
		elements = {
			{ key = "player", label = "Player", line = "Your own frame", stage = { kind = "unitframes", pick = "player" },
				parts = { { key = "name", label = "Name", stage = "name" },
				{ key = "health", label = "Health bar" }, { key = "values", label = "Values", stage = "health" },
				{ key = "powervalue", label = "Power value", stage = "power" }, { key = "pvp", label = "PvP badge" },
				{ key = "status", label = "Status glow" }, { key = "combat", label = "Combat glow" },
				{ key = "portrait", label = "Portrait" } } },
			{ key = "target", label = "Target", line = "Your target's frame (and its target's)",
				stage = { kind = "unitframes", pick = "target" }, parts = {
				{ key = "name", label = "Name", stage = "name" }, { key = "health", label = "Health bar" },
				{ key = "values", label = "Values", stage = "health" }, { key = "powervalue", label = "Power value", stage = "power" },
				{ key = "auras", label = "Buffs & Debuffs" }, { key = "pvp", label = "PvP badge" },
				{ key = "combat", label = "Combat glow" }, { key = "portrait", label = "Portrait" } } },
			{ key = "focus", label = "Focus", line = "Your focus's frame", stage = { kind = "unitframes", pick = "focus" },
				parts = { { key = "name", label = "Name", stage = "name" },
				{ key = "health", label = "Health bar" }, { key = "values", label = "Values", stage = "health" },
				{ key = "powervalue", label = "Power value", stage = "power" }, { key = "pvp", label = "PvP badge" },
				{ key = "combat", label = "Combat glow" }, { key = "portrait", label = "Portrait" } } },
			{ key = "pet", label = "Pet", line = "Your pet's frame", stage = { kind = "unitframes", pick = "pet" },
				parts = { { key = "name", label = "Name", stage = "name" }, { key = "status", label = "Status glow" },
				{ key = "combat", label = "Combat glow" } } },
			-- (one look C10) `stage`: the designer stage over the chips (MelloUI_GroupFrames' 'raidframe' kind, its
			-- pick; `also`: its other picks of this frame); a part's `stage`: its part's key there ("ind:" any
			-- indicator) -- picked on the stage, its tab opens; its tab opened, picked on the stage
			-- (1.2.4; the user, 2026-10-28: "Party section should only show the Picture 3, and Raid Should only use Raid
			-- Frames") Party: the party frames with portraits and their own parts -- asleep, its stage dimmed, while the
			-- party wears the raid frames, whose look is Raid's alone
			{ key = "party", label = "Party", module = "GroupFrames", line = "Your party: the raid frames, or party frames with portraits",
				stage = { kind = "raidframe", pick = "portrait" },
				parts = { { key = "name", label = "Name", stage = "party.name" },
				{ key = "level", label = "Level", stage = "party.level" },
				{ key = "role", label = "Role icon", stage = "party.role" },
				{ key = "leader", label = "Leader icon", stage = "party.leader" },
				{ key = "ready", label = "Ready check", stage = "party.ready" },
				{ key = "auras", label = "Buffs & Debuffs", stage = "party.buffs" },
				{ key = "indicators", label = "Indicators", stage = "ind:" } } },
			{ key = "raid", label = "Raid", module = "GroupFrames", line = "MelloUI's raid frames: your raid, and your party when it uses them",
				stage = { kind = "raidframe", pick = "raid" }, parts = {
				{ key = "name", label = "Name", stage = "name" },
				{ key = "healthtext", label = "Health text", stage = "health" },
				{ key = "status", label = "Status text", stage = "health", state = "down" },
				{ key = "health", label = "Health bar", stage = "bar.health" },
				{ key = "power", label = "Power bar", stage = "bar.power" },
				{ key = "background", label = "Background", stage = "bar.background" },
				{ key = "indicators", label = "Indicators", stage = "ind:" } } },
			-- (2.1.73, the Personal Display Designer: docs/plans/personal-designer.md) its stage: MelloUI_PersonalDisplay's
			-- 'personal' kind, everything at once, the cast bar, the text, the badge and the cooldowns dragged
			{ key = "personal", label = "Personal", module = "PersonalDisplay", line = "The bars under your character",
				stage = { kind = "personal", pick = "personal" },
				parts = { { key = "shield", label = "Shield column", stage = "shield" },
				{ key = "cast", label = "Cast", stage = "cast" },
				{ key = "swing", label = "Swing badge", stage = "swing" }, { key = "text", label = "Text", stage = "text" },
				{ key = "cooldowns", label = "Big cooldowns", stage = "cooldowns" } } },
		},
		family = { key = "all", label = "All frames", line = "Every frame: the debuff glow" } },
	-- (one look C8) the painted reskin's own rows, kept working here until the painted look becomes its own addon
	Oldschool = { title = "Oldschool", icon = "module:UIModifications", set = "page_oldschool", oldschool = true,
		flavour = "The painted reskin's own settings, kept here until the painted look becomes its own addon.",
		tabs = { "General", "Painted Skins", "Borders", "Parchment", "Frame Art" } },
	-- (0.20.0) MelloUI_GroupFrames: MelloUI's own party and raid frames (their
	-- frames, bars, texts; the Designer is one canvas row, W.CanvasRow)
	-- (0.20.0) the effects on the frames, one page (the user, 2026-10-09: "why are
	-- these 2 not 1 category"; one addon, MelloUI_FrameEffects): Heals, Heal
	-- Flight's (your heals' light from the cast bar to the frame), and Cooldowns,
	-- Frame Effects' (your group's big moments); each tab's first row its
	-- module's switch
	-- (one look stage G, the user's yes of 2026-10-16 to docs/plans/onelook-designer/np-audit.md) the designer: the
	-- enemies' plates (every part MelloUI puts on the game's plate), the friendly players' (Party Markers' class
	-- medallion), the objects' (Loot Sparkles); no family block. The painted Nameplate Kit's rows are Oldschool's
	Nameplates = { title = "Nameplates", icon = "module:Nameplates", set = "page_nameplates", designer = true,
		flavour = "The game's nameplates: pick a kind, click a part of it, change it.",
		elements = {
			-- (`stage`: the enemy plate's sample, Modules/Nameplates.lua's 'nameplate' kind; 2.1.24, the Nameplate
			-- Designer, the user's picks C A A B: everything shown at once -- your target's parts too, no states --
			-- the name, the CC icon, the quest icon and the swing badge dragged to a place, the rest picked)
			-- (2.1.83; a player on Discord: "under enemy tab should only effect enemies ... i dont see a setting for
			-- general npc nameplates or only friendly nameplates"; the user: "we need a preview window for friendly npc
			-- and friendly player nameplates") three kinds of plate, each its own preview, places and sizes
			{ key = "enemies", label = "Enemies", line = "The plates of everything you can attack",
				stage = { kind = "nameplate", pick = "enemy" }, parts = {
				{ key = "name", label = "Name", stage = "name" }, { key = "health", label = "Health bar", stage = "health" },
				{ key = "healthtext", label = "Health number", stage = "healthtext" },   -- (2.1.70: the game's numbers)
				{ key = "healthpct", label = "Health percent", stage = "healthpct" },   -- (2.1.72: its own part)
				{ key = "threat", label = "Threat line", stage = "threat" },
				{ key = "combo", label = "Combo points", stage = "combo" },
				{ key = "cc", label = "CC icon", stage = "cc" }, { key = "quest", label = "Quest icon", stage = "quest" },
				{ key = "debuffs", label = "Your debuffs", stage = "debuffs" }, { key = "auras", label = "The game's auras" },
				{ key = "swing", label = "Swing badge", stage = "swing" },   -- (2.1.19)
				-- (2.1.53; the user: "i have no options to resize the height of the Cast bar") its own tab: its height,
				-- its Show and its Place
				{ key = "cast", label = "Cast bar", stage = "cast" } } },
			-- (2.1.83) a friendly NPC's plate: the parts the game's friendly plate has, each this kind's own
			{ key = "npcs", label = "Friendly NPCs", line = "Friendly NPCs' plates",
				stage = { kind = "nameplate", pick = "npc" }, parts = {
				{ key = "name", label = "Name", stage = "name" }, { key = "health", label = "Health bar", stage = "health" },
				{ key = "healthtext", label = "Health number", stage = "healthtext" },
				{ key = "healthpct", label = "Health percent", stage = "healthpct" },
				{ key = "cast", label = "Cast bar", stage = "cast" } } },
			-- (2.1.83: a friendly player's plate on the stage, Party Markers' medallion over its name -- before, the
			-- medallion alone in the slot, Modules/PartyMarkers.lua's corner kind)
			{ key = "friendly", label = "Friendly players", line = "Friendly players' plates, and the class medallion over their names in the open world",
				stage = { kind = "nameplate", pick = "ally" }, parts = {
				{ key = "name", label = "Name", stage = "name" }, { key = "health", label = "Health bar", stage = "health" },
				{ key = "healthtext", label = "Health number", stage = "healthtext" },
				{ key = "healthpct", label = "Health percent", stage = "healthpct" },
				{ key = "cast", label = "Cast bar", stage = "cast" },
				{ key = "medallion", label = "Medallion", stage = "medallion" }, { key = "role", label = "Role ring", stage = "role" } } },
			{ key = "objects", label = "Objects", line = "The sparkle on quest items and the glints over veins, herbs and quest objects" },
		} },
	-- (one look stage G, the user's yes of 2026-10-16 to docs/plans/onelook-designer/bars-audit.md: one designer
	-- for the bars -- RECOMMENDED.md section 3) the action bars, the micro menu and the bag bar, your cast bar, the
	-- swing timers, the XP and reputation bars and the game's Cooldown Manager; the painted action bar skin's rows
	-- are Oldschool's. `locked`: a part with nothing to set yet (2.1.84: left out of the Parts list; with `listed`
	-- kept there, dimmed -- its line says where its settings are)
	ActionBars = { title = "Bars", icon = "module:ActionBarPanel", set = "page_bars", designer = true,
		flavour = "Your bars: pick one, click a part of it, change it.",
		-- (0.19.9) MelloUI's own Keybind Mode in the header (its button: Core/Config.lua KEYBIND_MODE)
		action = "keybind",
		elements = {
			-- (`stage`: the bars' strips and the picked bar large, Modules/ActionButtons.lua's 'actionbar' kind --
			-- the user's A; a strip is Which Bar, the bar the Layout rows set)
			{ key = "actionbars", label = "Action Bars", line = "Bars 1-8, stance, pet, possess, totem",
				-- (2.1.9: its Look holds the bars' backdrops alone: headed in the words players look for them by)
				heads = { Look = { heading = "Backdrops And Shadows" } },
				stage = { kind = "actionbar", pick = "bars" },
				parts = { { key = "button", label = "Button", stage = "button" },
				{ key = "cooldown", label = "Cooldown timer", stage = "cooldown", showIn = "cooldown" },
				{ key = "caps", label = "End caps", stage = "caps" }, { key = "arrows", label = "Page arrows", stage = "arrows" },
				{ key = "keybind", label = "Keybind text", stage = "keybind", locked = "Nothing to set yet: the game's text" } } },
			{ key = "menubags", label = "Menu & Bags", line = "The micro menu and the bag bar",
				parts = { { key = "micro", label = "Micro menu" }, { key = "bags", label = "Bag bar" } } },
			{ key = "castbar", label = "Cast Bar", line = "Your cast bar (size and place: Edit Mode)",
				parts = { { key = "bar", label = "Bar" },   -- (Cast Marks: latency and channel ticks)
				{ key = "icon", label = "Icon", locked = "Nothing to set yet" },
				{ key = "spell", label = "Spell text", locked = "Nothing to set yet (its size: Interface Text, Look > Fonts)" },
				{ key = "timer", label = "Timer", locked = "Nothing to set yet" } } },
			-- (1.2.0: the swing badge -- the bars, their Seconds, Width, Height and Show retired)
			{ key = "swing", label = "Swing Timers", module = "SwingTimers", line = "Your swings and shots on the swing badge",
				parts = { { key = "shot", label = "Shots" }, { key = "melee", label = "Melee swings" },
				{ key = "offhand", label = "Off hand" } } },
			{ key = "xprep", label = "XP & Rep", line = "The experience and reputation bars",
				parts = { { key = "xp", label = "XP bar" }, { key = "rep", label = "Reputation bar" } } },
			{ key = "cooldowns", label = "Cooldowns", line = "The game's Cooldown Manager",
				parts = { { key = "icon", label = "Icon" }, { key = "keybind", label = "Keybind" },
				{ key = "count", label = "Count" } } },
		} },
	-- (onelook D7) its header switch: MelloUI's minimap (MinimapPanel, for everyone since the one-look build; its
	-- painted half, MinimapKit, is the Painted Skin row); `new`: the switch's New tag (Core/Config.lua's Header)
	-- (one look stage G, the user's answers to docs/plans/onelook-designer/minimap-audit.md: a designer, chips Minimap
	-- and Services; no sample; the modern map square only -- Round with its header is the painted skin's, Oldschool's;
	-- Route trail and Objective marks locked parts that say where their settings are)
	Minimap = { title = "Minimap", icon = "module:MinimapPanel", set = "page_minimap", module = "MinimapPanel", designer = true,
		flavour = "The minimap and the Services bar under it: pick one, click a part, change it.",
		switchLabel = "MelloUI Minimap",
		switchDesc = "MelloUI's minimap: its size, square shape and the Services bar under it. Off: the game's own minimap.",
		elements = {
			{ key = "minimap", label = "Minimap", line = "The map, its size and its border",
				parts = { { key = "coords", label = "Coordinates" }, { key = "border", label = "Border" },
				{ key = "route", label = "Route trail", locked = "Its settings: Route (Quests and travel)", listed = true },
				{ key = "marks", label = "Objective marks", locked = "Its settings: Quest List, its Map tab", listed = true } } },
			{ key = "services", label = "Services", module = "Services", line = "The Services bar under the map",
				parts = { { key = "button", label = "Services button" }, { key = "tray", label = "Tray" } } },
		} },
	-- (0.21.0) health, power and the cast bar under the character, the shield column beside it (its header switch:
	-- the Personal Display module's, off by default; MelloUI_PersonalDisplay)
	-- (the Bars audit's point 5: the damage meter and the FPS / latency readout until stage H gives them homes;
	-- the bars went to Bars, the Event Widgets tab with its one painted link)
	-- (2.1.30) your buff and debuff rows, one page (its key Buffs: "auras" is /mello's aura probe): switched on, then where they stand (Anchor: the minimap, the
	-- player frame or free), then moved in Edit Layout (Move Them); their size and rows, the debuffs apart. The
	-- target's rows and the nameplates' stay on their frames' pages (the Unit & Group Frames' Target, Nameplates)
	Buffs = { title = "Buffs & Debuffs", icon = "module:Auras", set = "page_buffs",
		flavour = "Your buffs and debuffs: switch on MelloUI's own, pick where they stand, then move them in Edit Layout.",
		tabs = { "Your Buffs" },
		-- (2.1.30; the user: "the sizing, spacing, per row, grow, New rows should be a thing that people can adjust
		-- separatelly") a card for each block, the buffs' and the debuffs'
		cards = { ["Your Buffs"] = { "Buffs", "Debuffs" } } },
	BarsMeters = { title = "Damage Meter", icon = "module:Meter", set = "page_meter",
		flavour = "The damage meter.",
		tabs = { "Damage Meter" } },
	Chat = { title = "Chat", icon = "module:Chat", set = "page_chat",
		flavour = "The chat windows, the lines in them and the whisper popup.",
		tabs = { "Chat Frame", "Messages", "Whispers" } },
	QuestTracker = { title = "Quest Tracker", icon = "module:QuestTracker", set = "page_tracker", module = "QuestTracker",
		tabs = { "Quest Tracker", "Objective Tracker" } },
	QuestList = { title = "Quest List", icon = "module:QuestList", set = "page_questlist", module = "QuestList",
		tabs = { "List", "Map" } },
	Route = { title = "Route", icon = "module:Route", set = "page_route", module = "Route",
		tabs = { "Route", "Arrow & Marker", "Flights", "Beta" },
		cards = { Beta = { "Travel", "Stops On The Way", "Things To Avoid", "Party & Friends", "Reminders" } } },
	-- (the seamless map, MelloUI_Map: docs/plans/seamless-map.md, stage M0)
	-- (1.2.3, the user's retail screenshot: with its addon not loaded a "module:" icon has no module to read, and the
	-- row showed a bare slot) the modules' own icons named here
	-- (Suggestion 1, point 9, 2026-11-04: Map and Dungeon Info had two settings a page) one page: Dungeon Info
	-- (MelloUI_DungeonInfo, docs/plans/dungeon-info.md) a tab of it, its own switch that tab's first row
	Map = { title = "Map", icon = "Interface\\Icons\\INV_Misc_Map_01", set = "page_map", module = "Map",
		tabs = { "Map", "Guild Members", "Dungeon Info" } },   -- (Guild Members: 2.1.117, MapGuild.lua)
	-- (1.2.4, the configurator shell; the user, 2026-10-27: "11 tabs is fine, build the Quality of Life page") the
	-- small helpers one page: Automation's (one look stage H: the vendor's repairs and sales, the restock list, the
	-- quests' automatic accept and hand-in), Screen Text's (the notices, the floating combat numbers, Gains, the red
	-- error messages), Reminders & Widgets' and the tooltip's.
	-- (2.1.84; the user's pick A of the Quality of Life sketch, 2026-11-24: "Your recomendation" -- docs/plans/
	-- configurator-points-3-7.md) four tabs for the twelve it had: a group each, one scroll with a block per helper
	-- under the helper's own head -- its switch (the layout's `bars`), its name and one line (`blockBars`) -- the way
	-- a frame's tab holds its parts: a designer of groups. "Jump to" lists a group's helpers (`partsLabel`; none for
	-- a group of one). A helper's `tab` is the name its R lines, the bars and the /mello words know it by; `line`
	-- what a helper without a switch of its own says of itself
	QualityOfLife = { title = "Quality of Life", icon = "module:Vendor", set = "page_automation", designer = true,
		partsLabel = "Jump to:", blockBars = true,
		flavour = "The small helpers, in five groups: what MelloUI does for you, what it puts on screen, your reminders and widgets, the tooltip, and the game's graphics.",
		elements = {
			{ key = "automation", label = "Automation", parts = {
				{ key = "vendor", label = "Vendor", tab = "Vendor" }, { key = "restock", label = "Restock", tab = "Restock" },
				{ key = "quests", label = "Quests", tab = "Quests", line = "Accepts and hands in quests for you." },
				{ key = "rolepicker", label = "Role Picker", tab = "Role Picker" },
				{ key = "mail", label = "Mail", tab = "Mail" },
				-- (2.1.117; the user's Leatrix Plus list, "Split by kind")
				{ key = "duels", label = "Duels", tab = "Duels", line = "Declines duel challenges, with your guild and communities let through." },
				{ key = "loot", label = "Loot", tab = "Loot", line = "Auto loot without waiting for the loot window." } } },
			{ key = "screen", label = "On screen", parts = {
				{ key = "notices", label = "Notices", tab = "Notices",
					line = "MelloUI's own notices: on screen, in chat, and their sound." },
				{ key = "combattext", label = "Combat Text", tab = "Combat Text" },
				{ key = "gains", label = "Gains", tab = "Gains" },
				{ key = "errors", label = "Error Messages", tab = "Error Messages" },
				{ key = "dungeoncall", label = "Dungeon Call", tab = "Dungeon Call" },   -- (2.1.116, MelloUI_DungeonCall)
				-- (2.1.117; the user: the game's yellow popups)
				{ key = "popups", label = "Game Popups", tab = "Game Popups", line = "Hides some of the game's yellow help popups." } } },
			{ key = "reminders", label = "Reminders and widgets", parts = {
				{ key = "reminders", label = "Reminders", tab = "Reminders" },
				{ key = "widgets", label = "Widgets", tab = "Widgets" },
				{ key = "stats", label = "FPS / Latency", tab = "FPS / Latency" } } },
			{ key = "tooltip", label = "Tooltip", parts = { { key = "tooltip", label = "Tooltip", tab = "Tooltip" } } },
			-- (2.1.117; the user, 2026-12-07: weather, the drunken haze and the settings past the game's menus "to their
			-- own Graphics or similar tab ... they effect in-world rendering", not the On screen group of windows)
			{ key = "graphics", label = "Graphics", parts = {
				-- (the user: "Graphics is the tab, World is the header inside the tab")
				{ key = "screenfx", label = "World", tab = "Screen Effects",
					line = "The game's own graphics settings, some past what its menus allow. A change shows after a /reload." } } } } },
	VoiceOver = { title = "Voice Over", icon = "module:VoiceOver", set = "page_voice", module = "VoiceOver",
		tabs = { "Reading", "Voices", "Sound Packs", "Widget" } },
	CustomSounds = { title = "Custom Sounds", icon = "module:CustomSounds", set = "page_sounds", module = "CustomSounds",
		tabs = { "Sounds", "Your Sounds", "Preview" },
		cards = { ["Your Sounds"] = { "Your Sounds", "Clicks and windows", "Windows and bags", "Items", "Groups and quests",
			"Character and world", "MelloUI's own", "MelloUI's alerts" } } },
	Profiles = { title = "Profiles", own = true },
}

-- The page words beyond a page's key or title and the words each module
-- gives by itself (the page holding most of its rows, the tab of its first
-- row, a window panel's pick): the Look's tabs, the modules whose rows are
-- spread over several pages, and the panels with no row of their own. The
-- Auras module's name is /mello's aura probe: its page is buffs / debuffs.
L.words = {
	-- (1.2.4: the old pages' names, now tabs of Quality of Life)
	qualityoflife = { "QualityOfLife" },
	qol = { "QualityOfLife" },
	dungeoninfo = { "Map", "Dungeon Info" },   -- (Suggestion 1 point 9: a tab of Map)
	guild = { "Map", "Guild Members" },   -- (2.1.117)
	guildmembers = { "Map", "Guild Members" },
	offline = { "Map", "Guild Members" },
	automation = { "QualityOfLife", "automation:element" },   -- (2.1.84: Quality of Life's four group tabs)
	-- (2.1.117: the Leatrix Plus helpers)
	duel = { "QualityOfLife", "Duels" },
	duels = { "QualityOfLife", "Duels" },
	loot = { "QualityOfLife", "Loot" },
	weather = { "QualityOfLife", "Screen Effects" },
	drunk = { "QualityOfLife", "Screen Effects" },
	screeneffects = { "QualityOfLife", "Screen Effects" },
	graphics = { "QualityOfLife", "graphics:element" },
	world = { "QualityOfLife", "Screen Effects" },
	popups = { "QualityOfLife", "Game Popups" },
	screentext = { "QualityOfLife", "screen:element" },
	reminders = { "QualityOfLife", "Reminders" },
	remindersandwidgets = { "QualityOfLife", "reminders:element" },
	tooltip = { "QualityOfLife", "Tooltip" },
	fade = { "Fader", "General" },
	animation = { "Animations" },   -- (2.1.20)
	motion = { "Animations" },
	reducemotion = { "Animations", "General" },
	groupframes = { "UnitGroupFrames", "raid:element" },
	partyframes = { "UnitGroupFrames", "party:element" },
	raidframes = { "UnitGroupFrames", "raid:element" },
	indicators = { "UnitGroupFrames", "raid:indicators" },
	mouseover = { "Fader", "General" },
	uimodifications = { "Look" },
	palette = { "Oldschool", "General" },   -- (0.25.0: the reskin's palettes; the modern look has Gilded Slate alone)
	uishade = { "Look", "General" },
	borders = { "Oldschool", "Borders" },
	frameset = { "Oldschool", "Borders" },   -- (2.1.58: Frame Set, the tab's first row)
	framesets = { "Oldschool", "Borders" },
	fonts = { "Look", "Fonts" },
	darkmode = { "Look", "Dark Mode" },
	bartextures = { "Look", "Textures" },
	textures = { "Look", "Textures" },
	colours = { "Look", "Colours" },
	colors = { "Look", "Colours" },
	parchment = { "Oldschool", "Parchment" },
	fading = { "Fader", "General" },
	characterpanel = { "Windows", pick = "CharacterPanel" },
	buffs = { "Buffs", "Your Buffs" },   -- (2.1.30: their own page)
	debuffs = { "Buffs", "Your Buffs" },
	classicons = { "UnitGroupFrames", "player:portrait" },
	unitframepanel = { "Oldschool", "Frame Art" },
	bartext = { "UnitGroupFrames", "player:values" },
	castbarpanel = { "Oldschool", "Painted Skins" },
	raidframepanel = { "Oldschool", "Painted Skins" },
	nameplatepanel = { "Oldschool", "Painted Skins" },   -- (one look stage G: the painted Nameplate Kit is Oldschool's)
	partymarkers = { "Nameplates", "friendly:element" },
	sparkles = { "Nameplates", "objects:element" },
	lootsparkles = { "Nameplates", "objects:element" },
	actionbarpanel = { "Oldschool", "Painted Skins" },   -- (the Bars audit: the painted action bar skin)
	cooldowntext = { "ActionBars", "actionbars:cooldown" },
	backdrops = { "ActionBars", "actionbars:element" },
	minimappanel = { "Minimap", "minimap:element" },
	minimapkit = { "Oldschool", "Painted Skins" },   -- (onelook D7: the painted minimap; one look stage G: Oldschool's)
	chatbubblepanel = { "Oldschool", "Painted Skins" },   -- (2.1.116: the book's chat bubbles)
	services = { "Minimap", "services:element" },
	stats = { "QualityOfLife", "FPS / Latency" },
	fps = { "QualityOfLife", "FPS / Latency" },
	gains = { "QualityOfLife", "Gains" },
	damagemeterpanel = { "BarsMeters", "Damage Meter" },
	chatpanel = { "Chat", "Chat Frame" },
	tooltippanel = { "QualityOfLife", "Tooltip" },
	tweaks = { "QualityOfLife", "Notices" },
	errorfilter = { "QualityOfLife", "Error Messages" },
	trackerpanel = { "QuestTracker", "Objective Tracker" },
	restock = { "QualityOfLife", "Restock" },
	vendor = { "QualityOfLife", "Vendor" },
	questauto = { "QualityOfLife", "Quests" },
	widgets = { "QualityOfLife", "Widgets" },
	wand = { "ActionBars", "swing:element" },
	autoshot = { "ActionBars", "swing:element" },
}

-- (0.16.0: the chat windows' and the tooltips' painted skins and the chat's
-- Dark Mode are set through each page's one Background dropdown, which reads
-- and writes them: no row of their own. Their parchment has its switch on
-- Oldschool > Parchment since 0.19.1, the dropdown showing it all the same. One
-- look, 2026-10-15: the chat's painted skin is a Painted Skin row on the Chat
-- page and its parchment a Parchment row there -- the Background no longer
-- sets either)
L.unplaced = {
	["UIModifications.TooltipPanel"] = "Tooltip > Background",
	-- (one look stage G, the Bars designer: Which Bar is the Action Bars stage's strips)
	["Tweaks.barLayoutBar"] = "Bars > Action Bars: the strips pick the bar",
	-- (el-13, the user 2026-10-30: "One row for all skins") the painted reskin is picked as Oldschool in Look >
	-- General's Skin (its schema's setBy: the rows that need it point there)
	["UIModifications.reskin"] = "Look > General: the Skin row's Oldschool",
}
-- (fr-18b) MelloUI's own action bars' settings, one set a bar: each bar's Edit Layout box (right-click), the picked
-- bar's rows, icons, size and padding also Bars > Action Bars' Layout rows (Tweaks' Bar Layout)
for n = 1, 8 do
	for _, s in ipairs({ "Orientation", "Rows", "Icons", "IconSize", "Padding", "Visible", "ShowButtons" }) do
		L.unplaced["OwnBars.bar" .. n .. s] = "Edit Layout: Action Bar " .. n .. "'s box"
	end
end

function L.Define(R, Link)
	-- (2.1.6) the areas' switches (MelloUI.Area, Core.lua's Areas): a row that sets what MelloUI draws in an area sleeps
	-- while its area is the game's (its `gate`: the line points at the switch)
	local UF_AREA, NP_AREA, AB_AREA = "UIModifications.qol_UnitFrames", "UIModifications.qol_Nameplates", "ActionBars.!enabled"
	-- (0.19.4, the options audit) a kit panel covers its area while the
	-- reskin and its Painted Skin are both on (Kit:IsCovered): what the skin
	-- steps over (Dark Mode, the chat's and the tooltip's tweaks, the unit
	-- frame tweaks) is live while either is off
	local function Uncovered(panel, what)
		return { any = { { key = "UIModifications.reskin", value = false },
			{ key = "UIModifications." .. panel, value = false } },
			line = "Only without the painted " .. what }
	end
	-- the game's own buff and debuff icons: shown unless MelloUI's rows
	-- (Buffs & Debuffs with Your Buffs And Debuffs) stand in their place
	-- (one look Q9: no Buffs & Debuffs master -- Your Buffs And Debuffs alone)
	local GAME_AURAS = { any = { { key = "Auras.player", value = false } } }
	-- (2026-10-20, the configurator pass: a folded feature's rows sleep while none of its switches is on -- they
	-- set nothing then; one look Q9 made the frames' switches the features' only switches, off for a new player)
	local BAR_VALUES = { any = { { key = "BarText.player", value = true }, { key = "BarText.target", value = true },
		{ key = "BarText.focus", value = true } }, line = "Only with values shown" }
	local OWN_PLAYER = { key = "Auras.player", value = true, line = "Only with MelloUI's icons here" }
	local OWN_TARGET = { key = "Auras.target", value = true, line = "Only with MelloUI's icons here" }
	local OWN_ATTACHED = { all = { OWN_PLAYER, { key = "Auras.playerAnchor", value = "frame" } },
		line = "Only with Anchor: Unit Frame" }
	local OWN_ANY = { any = { OWN_PLAYER, OWN_TARGET, { key = "Auras.nameplates", value = true } },
		line = "Only with MelloUI's icons on" }
	local TIMERS = { any = { { key = "CooldownText.actionBars", value = true }, { key = "CooldownText.nameplates", value = true } },
		line = "Only with Cooldown Timers on" }
	-- the game's objective tracker: hidden while MelloUI's Quest Tracker is on
	local GAME_TRACKER = { key = "QuestTracker.!enabled", value = false,
		line = "Only for the game's tracker (MelloUI's Quest Tracker off)" }
	-- (one look, 2026-10-15) the painted chat covers the game's chat windows: the reskin and its Painted Skin both on
	local CHAT_PAINTED = { all = { { key = "UIModifications.reskin", value = true },
		{ key = "UIModifications.ChatPanel", value = true } } }
	-- the chat's paper: the Minimal Chat View's and its whisper window's sheet, (2.1.21) the Game Windows view's on the
	-- game's windows, the reskin on or off, every skin (the Chat module's: asleep with it off, as the page's other
	-- rows), or the painted chat's on the game's windows (its own sheet, the Chat module on or off: a paper on there
	-- can always be switched off)
	local CHAT_PAPER = { any = { { key = "Chat.!enabled", value = true }, CHAT_PAINTED },
		line = "Only with Chat Tweaks on or the painted chat (its Painted Skin, the reskin on)" }
	-- Look: the global look, only here (every element's page links to it)
	R("Oldschool", "General", "General", "UIModifications.preloadArt")
	R("Oldschool", "General", "General", "UIModifications.#Switch every area on")
	-- (free: applied with UI Modifications on or off, its OnSettingChanged; 0.25.0: the painted reskin's palettes, so its
	-- page -- the modern look's one palette, Gilded Slate, is no choice)
	R("Oldschool", "General", "Look", "UIModifications.palette", { swatch = "palette", free = true })
	R("Oldschool", "General", "Look", "UIModifications.kitColours")
	R("Look", "General", "Look", "UIModifications.skin", { free = true })
	R("Look", "General", "Look", "UIModifications.uiShade", { free = true })
	R("Look", "General", "Look", "UIModifications.uiShadeStrength", { free = true })
	R("Look", "General", "Look", "UIModifications.shade_windows", { free = true })
	-- (the configurator walk's round 2, 2026-11-04: in Modern and Default these changed nothing) the shade of
	-- Oldschool's painted pieces (KitShadePainted.lua's areas): only with its skin; their links sleep with them
	local PAINTED_SHADE = { key = "UIModifications.reskin", value = true,
		line = "Only with the Oldschool skin: it shades the painted pieces" }
	R("Look", "General", "Look", "UIModifications.shade_chat", { free = true, when = PAINTED_SHADE })
	R("Look", "General", "Look", "UIModifications.shade_bags", { free = true, when = PAINTED_SHADE })
	R("Look", "General", "Look", "UIModifications.shade_minimap", { free = true })
	R("Look", "General", "Look", "UIModifications.shade_personal", { free = true })
	R("Look", "General", "Look", "UIModifications.shade_tracker", { free = true })
	R("Look", "General", "Look", "UIModifications.shade_widgets", { free = true, when = PAINTED_SHADE })
	R("Look", "General", "Text", "UIModifications.nameFormat")
	R("Look", "General", "Text", "UIModifications.classNames", { free = true })
	R("Look", "General", "Text", "Tweaks.textShade", { free = true })
	R("Look", "General", "Layout", "UIModifications.configScale", { free = true })   -- (Suggestion 1, point 7: this window's size)
	-- (2.1.58; the user, 2026-11-17: "Why not just Make all 3, so that we have 3 Variations of the Unitframes,
	-- Nameplate, Personal Resource and Chat looks") the frame sets, one painting each for the unit frames, the cast
	-- bars, the Personal Display, the nameplates and the chat (MelloUI_Oldschool/Modules/KitSets.lua), in place of
	-- Unit Frame Border, Cast Bar Border, Personal Display Border and Portrait Ring. First on the tab (the user: "i
	-- want the Unitframes, Nameplates and Personal Nameplate new look shortcut placed where it would be obvious for
	-- people to look for those options", then "Build all four"): the biggest look on it, and a link on each frame it
	-- dresses -- the whole frame's Look on Unit & Group Frames (player, target, focus, pet, the party's portraits,
	-- Personal) and on Nameplates' Enemies -- asleep with this row outside the Oldschool look, passed by without
	-- MelloUI_Oldschool; also Home's Your setup (Core/Config.lua) and /mello frameset (L.words)
	R("Oldschool", "Borders", "Look", "UIModifications.frameSet", { picture = true })
	for _, tab in ipairs({ "player:element", "target:element", "focus:element", "pet:element", "personal:element" }) do
		Link("UnitGroupFrames", tab, "Look", "UIModifications.frameSet", "Frame Set")
	end
	-- (the party wears it on its portraits only: a party in raid frames does not)
	Link("UnitGroupFrames", "party:element", "Look", "UIModifications.frameSet", "Frame Set",
		{ when = { key = "GroupFrames.partyStyle", value = "party", line = "Only with Party Frames (Portraits)" } })
	Link("Nameplates", "enemies:element", "Look", "UIModifications.frameSet", "Frame Set")
	-- (0.20.1: the windows' frame and title, the user's examples 3 and 4 in our own art)
	R("Oldschool", "Borders", "Look", "UIModifications.windowBorder")
	R("Oldschool", "Borders", "Look", "UIModifications.windowTitle")
	R("Oldschool", "Borders", "Look", "UIModifications.buttonBorder", { picture = true })
	R("Oldschool", "Borders", "Look", "UIModifications.sideTabBorder", { picture = true })
	R("Oldschool", "Borders", "Look", "UIModifications.barBorder", { picture = true })
	-- (0.19.1, the user 2026-10-04: "all border customization into Borders tab": the borders each element's page
	-- had, here with the kit's; each of those pages links its own)
	-- (2.1.85; the user, 2026-11-24, of this tab: "what is safe to remove?") Nameplate Border and Level Orb have no
	-- row any more: a Frame Set's painting covers both (the kinds `fixed`, MelloUI_Oldschool's KitPainted.lua and
	-- KitBordersPainted.lua); the link to the Minimap's Square Border is gone too (its row is on the Minimap page)
	R("Oldschool", "Borders", "Look", "UIModifications.roundBorder", { picture = true })
	R("Oldschool", "Borders", "Look", "UIModifications.auraBorder", { picture = true })
	-- (0.19.8, the border library's first own row: Modules/KitBorders.lua; worn under the raid frames' skin)
	R("Oldschool", "Borders", "Look", "UIModifications.raidFrameBorder", { picture = true,
		when = { key = "UIModifications.RaidFramePanel", value = true, line = "Only with the raid frames' Painted Skin" } })
	-- (0.19.8, stage 3: where it goes -- on each frame, round the group, both)
	R("Oldschool", "Borders", "Look", "UIModifications.raidBorderPlace",
		{ when = { key = "UIModifications.RaidFramePanel", value = true, line = "Only with the raid frames' Painted Skin" } })
	-- (0.19.8: the game's Cooldown Manager's icons, Cooldown Tweaks)
	R("Oldschool", "Borders", "Look", "UIModifications.cooldownBorder", { picture = true })
	R("Look", "Textures", "Look", "Tooltip.classBorder", { name = "Tooltip Class Border", card = "Borders",
		when = Uncovered("TooltipPanel", "tooltip") })
	Link("QualityOfLife", "Tooltip", "Look", "Tooltip.classBorder", "Class Border")
	-- (the configurator walk, 2026-11-04: shown in Modern, where it changed nothing) the painted chat's rails' own
	local PAINTED_RAILS = { all = { CHAT_PAINTED }, line = "Only with the painted chat (its Painted Skin, the reskin on)" }
	R("Look", "Textures", "Look", "Chat.borderAlpha", { name = "Chat Border Opacity", card = "Borders", when = PAINTED_RAILS })
	Link("Chat", "Chat Frame", "Look", "Chat.borderAlpha", "Border Opacity", { when = PAINTED_RAILS })
	R("Look", "Fonts", "General", "UIModifications.qol_Fonts")
	R("Look", "Fonts", "Text", "Fonts.style")
	R("Look", "Fonts", "Text", "Fonts.sizeText")
	R("Look", "Fonts", "Text", "Fonts.scaleChat")
	R("Look", "Fonts", "Text", "Fonts.sizeTitle")
	R("Look", "Fonts", "Text", "Fonts.outline")
	-- (0.19.1, the user 2026-10-04: "all font sizes, font types and anything thats changing the font somewhere into
	-- this tab": each element's text size and font, named by its element; each of those pages links its own)
	R("Oldschool", "Parchment", "Text", "Fonts.scaleChatParchment", { gate = "UIModifications.parchment_chat" })
	-- (the Bars audit's point 2: the cooldown timers' style, shared by the action bars and the nameplates)
	R("Look", "Icons", "Text", "CooldownText.fontRatio", { name = "Timer Text Size", when = TIMERS })
	R("Look", "Icons", "Text", "CooldownText.tenths", { when = TIMERS })
	R("Look", "Icons", "Text", "CooldownText.colorByTime", { when = TIMERS })
	R("Look", "Icons", "Behaviour", "CooldownText.minDuration", { when = TIMERS })
	R("Look", "Fonts", "Text", "QuestTracker.textSize", { name = "Text Size", card = "Quest Tracker" })
	R("Look", "Fonts", "Text", "QuestTracker.headerSize", { name = "Header Text Size", card = "Quest Tracker" })
	-- (the configurator audit, 2026-10-01: one size per thing on screen --
	-- MelloUI's combat text around you and the numbers over the enemies, the
	-- game's or Your Damage's; the game sizes its own text around you itself:
	-- Scale Damage gone in 0.19.4)
	-- (0.20.1) Numbers Over Enemies only where the client has the cvar it writes (the user, 2026-10-10: this
	-- client has none, the slider moved nothing and Combat Text reads the same cvar): else left out on purpose
	-- (2026-10-30: Forever's is WorldTextScale_v2; Tweaks' MelloUI.WorldTextCVar finds the client's own name)
	-- (2.1.85: its row with Combat Text's own, below -- after the two sizes of MelloUI's texts)
	R("Look", "Fonts", "Advanced", "Fonts.fontText")
	R("Look", "Fonts", "Advanced", "Fonts.fontChat")
	R("Look", "Fonts", "Advanced", "Fonts.fontTitle")
	R("Look", "Fonts", "Advanced", "Fonts.fontChatText")
	R("Oldschool", "Parchment", "Advanced", "Fonts.fontChatParchment", { gate = "UIModifications.parchment_chat" })
	R("Look", "Fonts", "Advanced", "Fonts.fontDamage")
	R("Look", "Dark Mode", "General", "UIModifications.qol_DarkMode")
	R("Look", "Dark Mode", "Look", "DarkMode.shade")
	R("Look", "Dark Mode", "Look", "DarkMode.desaturate")
	-- (1.2.4, the configurator audit) where Dark Mode dims: every area here, and only here (lk-11; the user,
	-- 2026-10-28: "Keep the Dark Mode settings in the Dark Mode Tab, dont spread settings around anymore"). Each row
	-- reaches MelloUI's own frames in its area too, the painted skin's pieces included (Modules/DarkMode.lua); the end
	-- caps are the game's art alone (none while the painted bars stand there), the buffs the game's own icons
	local DARK = {
		{ "DarkMode.unitframes", "Unit Frames" },
		{ "DarkMode.personal", "Personal Display" },
		{ "DarkMode.castbar", "Cast Bars" },
		{ "DarkMode.actionbars", "Action Bars" },
		{ "DarkMode.gryphons", "Action Bar End Caps", Uncovered("ActionBarPanel", "action bars") },
		{ "DarkMode.micromenu", "Micro Menu & Bag Bar" },
		{ "DarkMode.statusbars", "Experience & Reputation Bars" },
		{ "DarkMode.auras", "Buffs & Debuffs", { any = GAME_AURAS.any, line = "Only on the game's own icons (Your Buffs And Debuffs off)" } },
		{ "DarkMode.cooldowns", "Cooldown Manager" },
		{ "DarkMode.nameplates", "Nameplates" },
		{ "DarkMode.minimap", "Minimap" },
		{ "DarkMode.chat", "Chat Frame" },
		{ "DarkMode.windows", "Windows" },
	}
	for _, d in ipairs(DARK) do
		R("Look", "Dark Mode", "General", d[1], { name = d[2], when = d[3] })
	end
	R("Look", "Dark Mode", "Look", "DarkMode.keepDispelColor",
		{ when = { any = { GAME_AURAS, { key = "DarkMode.cooldowns", value = true } },
			line = "Only on the game's own icons (Your Buffs And Debuffs off) or the Cooldown Manager's" } })
	R("Look", "Textures", "General", "UIModifications.qol_BarTextures")
	R("Look", "Textures", "Look", "BarTextures.texture", { name = "Every Bar", card = "Bars" })
	-- the health bars' colour reaches the unit frames AND the nameplates
	-- (their descs; RecolorHealthBar): global
	-- (one look Q7: ONE Health Colour, every frame's -- the party and raid
	-- frames' too, so live while Bar Textures or Group Frames is on; its
	-- colours with it, Group Frames' until then; a link on each frame's
	-- Health bar in Unit & Group Frames)
	R("Look", "Colours", "Look", "BarTextures.healthColor", { owner = "GroupFrames" })
	R("Look", "Colours", "Look", "BarTextures.healthCustom", { owner = "GroupFrames",
		when = { key = "BarTextures.healthColor", value = "custom", line = "Only with My Colour" } })
	for _, key in ipairs({ "healthHigh", "healthMid", "healthLow" }) do
		R("Look", "Colours", "Look", "BarTextures." .. key, { owner = "GroupFrames",
			when = { key = "BarTextures.healthColor", value = "health", line = "Only with By health" } })
	end
	R("Look", "Colours", "Look", "BarTextures.overrideThreat",
		{ when = { key = "BarTextures.healthColor", notValue = "green", line = "Not with the Green (Blizzard) colour" } })
	R("Look", "Colours", "Look", "BarTextures.executeRange")
	R("Look", "Colours", "Look", "BarTextures.executeBelow")
	-- (2.1.9; the user, 2026-11-06: a colour wheel for the classes, the powers and so on: MelloUI.Colours, Core.lua)
	for _, class in ipairs({ "WARRIOR", "PALADIN", "PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK", "HUNTER" }) do
		R("Look", "Colours", "Look", "Colours.class" .. class, { card = "Class Colours" })
	end
	for _, power in ipairs({ "MANA", "RAGE", "ENERGY", "FOCUS" }) do
		R("Look", "Colours", "Look", "Colours.power" .. power, { card = "Power Colours" })
	end
	for _, reaction in ipairs({ 2, 3, 4, 5 }) do
		R("Look", "Colours", "Look", "Colours.reaction" .. reaction, { card = "NPC Colours",
			when = { key = "BarTextures.healthColor", value = "reaction", line = "Only with Class / reaction" } })
	end
	-- (2.1.54; the user's pick "D, colour wheels": the type borders' tint, Modules/Auras.lua)
	for _, kind in ipairs({ "Magic", "Curse", "Disease", "Poison", "Bleed", "None" }) do
		R("Look", "Colours", "Look", "Colours.dispel" .. kind, { card = "Debuff Type Colours" })
	end
	R("Oldschool", "Parchment", "Look", "UIModifications.parchmentStyle")   -- (0.20.3: the look of every sheet and page)
	R("Oldschool", "Parchment", "Look", "UIModifications.parchment_tracker", { when = GAME_TRACKER })
	-- (the Quest Tracker's paper and the chat's: their rows on their own pages since the one look, links here -- the
	-- Link rows below)
	-- (0.19.1, the user 2026-10-04: "any Parchment Enable/Disable into the Parchment tab": the whisper popups' and the
	-- tooltips', live while their painted skin is on -- the tooltips' Background dropdown shows it too)
	R("Oldschool", "Parchment", "Look", "UIModifications.parchment_whisper", { gate = "UIModifications.ChatPanel" })
	R("Oldschool", "Parchment", "Look", "UIModifications.parchment_character")
	R("Oldschool", "Parchment", "Look", "UIModifications.parchment_tooltip", { gate = "UIModifications.TooltipPanel" })
	R("Oldschool", "Parchment", "Look", "UIModifications.parchment_dialog")
	-- (2.1.116) the minimap's Chart frame, with its parchment margin or without
	R("Oldschool", "Parchment", "Look", "UIModifications.parchment_minimap", { gate = "UIModifications.MinimapKit" })
	-- (2.1.116) the book's chat bubbles: paper or stone
	R("Oldschool", "Parchment", "Look", "UIModifications.parchment_bubble", { gate = "UIModifications.ChatBubblePanel" })

	-- Windows (the picker: the registry's windows). A kit panel's row here is
	-- live on the CURRENT pick's Painted Skin, not on the panel owning the
	-- key: the Bank wears the Bags' keys. Quality Gems and Grey Out Junk are
	-- Tweaks' (one look, D3): live on every pick, the painted skin on or off
	-- (asleep only with UI Modifications off, as Tweaks and the gems are)
	-- (0.19.0) the bag window by kind, MelloUI's own (either look; works with UI Modifications off)
	-- (2.1.49; pmyszczynski, GitHub issue #8: the switch read as a sorting option; it is the whole window)
	R("Windows", "Windows", "General", { BackpackPanel = "BagWindow.!enabled" }, { name = "MelloUI Bag Window", free = true })
	-- (2.1.116, MelloUI_Book; the user, 2026-12-04: on by default, a switch gives the game's window back) the book on
	-- the Character pick: its module's switch
	R("Windows", "Windows", "General", { CharacterPanel = "Book.!enabled" }, { name = "MelloUI Character Book", free = true })
	-- (its kinds, the user's picks of 2026-10-04 -- since 0.20.4 one list, Kinds, their order, lines and groups; since
	-- 0.21.1 own kinds and each kind's settings in it, Split Trade Goods Trade Goods' own Split By Type there; its
	-- layout's below, after Bag Slots On Bag Window)
	for _, key in ipairs({ "kinds", "#Items You Placed", "recentFor" }) do
		R("Windows", "Windows", "General", { BackpackPanel = "BagWindow." .. key }, { free = true })
	end
	-- (0.21.1, the user: "modification to bank aswell" -- the bank by kind, inside the game's bank window: its switch on
	-- the Bank pick, beside the bank's look; the kinds are the bags' Kinds list)
	R("Windows", "Windows", "General", { BankPanel = "BagWindow.bank" }, { free = true })
	-- (2.1.109: Deposit By Kind; 2.1.120: in the game's bank window, the bag window on or off)
	R("Windows", "Windows", "Behaviour", { BankPanel = "BagWindow.bulkMove" }, { free = true, always = true })
	R("Windows", "Windows", "Look", { from = "windows" }, { name = "Painted Skin" })
	-- (0.19.4, the options audit: under the whole window's parchment the character window's body is its own stone)
	R("Windows", "Windows", "Look", { CharacterPanel = "CharacterPanel.windowBackground", BackpackPanel = "BackpackPanel.windowBackground", BankPanel = "BackpackPanel.windowBackground" }, { name = "Window Background", picture = true,
		whenFor = { ["CharacterPanel.windowBackground"] = { key = "UIModifications.parchment_character", notValue = "window", line = "Not with the whole window on parchment" } } })
	R("Windows", "Windows", "Look", { BackpackPanel = "BackpackPanel.itemBackground", BankPanel = "BackpackPanel.itemBackground", GuildBankPanel = "BackpackPanel.itemBackground" }, { name = "Item Slot Background", picture = true })
	R("Windows", "Windows", "Look", { ProfessionsPanel = "ProfessionsPanel.bookBackground" }, { name = "Book Page Background", picture = true })
	R("Windows", "Windows", "Look", { ProfessionsPanel = "ProfessionsPanel.pageBackground" }, { name = "Crafting Page Background", picture = true })
	R("Windows", "Windows", "Look", { ProfessionsPanel = "ProfessionsPanel.listBackground" }, { name = "Recipe List Background", picture = true })
	R("Windows", "Windows", "Look", { BackpackPanel = "Tweaks.qualityGems", BankPanel = "Tweaks.qualityGems", GuildBankPanel = "Tweaks.qualityGems" }, { name = "Quality Gems" })
	R("Windows", "Windows", "Look", { BackpackPanel = "Tweaks.greyJunk", BankPanel = "Tweaks.greyJunk", GuildBankPanel = "Tweaks.greyJunk" }, { name = "Grey Out Junk" })
	-- (2.1.26, the user's pick 1B of bag_special_kinds_sketch) the bag window by kind's: a special bag's slots in its colour
	R("Windows", "Windows", "Look", { BackpackPanel = "BagWindow.specialBags", BankPanel = "BagWindow.specialBags" }, { free = true })
	R("Windows", "Windows", "Look", { BackpackPanel = "BagWindow.currencies" }, { free = true })   -- (2.1.100: Nixxen)
	R("Windows", "Windows", "Layout", { BackpackPanel = "Tweaks.bagSlotsOnBags" }, { name = "Bag Slots On Bag Window" })
	-- (2.1.40, reagentWithBags: the Reagent Bag in the bags' one view, after Fold Empty Slots, whose Empty it joins)
	for _, key in ipairs({ "columns", "itemSize", "foldEmpty", "reagentWithBags", "sortBy" }) do
		R("Windows", "Windows", "Layout", { BackpackPanel = "BagWindow." .. key }, { free = true })
	end
	R("Windows", "Windows", "Behaviour", { BackpackPanel = "Discard.bagButton", LootPanel = "Discard.lootButton" }, { name = "Discard Button" })
	-- (2.1.50, Nixxen's request) beside it: consumables may go too
	R("Windows", "Windows", "Behaviour", { BackpackPanel = "Discard.consumables", LootPanel = "Discard.consumables" }, { name = "Consumables Too" })
	R("Windows", "Windows", "Behaviour", { BackpackPanel = "Discard.tradeGoods", LootPanel = "Discard.tradeGoods" }, { name = "Trade Goods Too" })   -- (2.1.51, Nixxen)
	R("Windows", "Windows", "Behaviour", { BackpackPanel = "Discard.keepWorth", LootPanel = "Discard.keepWorth" }, { name = "Never Throw Away Items Worth" })
	-- (2.1.68, a player's request on Discord: one key loots everything while the loot window is open)
	R("Windows", "Windows", "Behaviour", { LootPanel = "LootAllKey.!enabled" }, { name = "Loot All Key", free = true })
	R("Windows", "Windows", "Behaviour", { LootPanel = "LootAllKey.key" }, { free = true })
	-- (0.22.0, a player's request: the split box's mouse wheel and ½, Tweaks' -- either look)
	R("Windows", "Windows", "Behaviour", { StackSplitPanel = "Tweaks.splitWheel" })
	R("Windows", "Windows", "Behaviour", { StackSplitPanel = "Tweaks.splitHalf" })
	-- (2.1.108: Create Several, the count beside Create for a recipe that needs no reagents)
	R("Windows", "Windows", "Behaviour", { ProfessionsPanel = "Tweaks.craftSeveral" })
	-- (0.19.4, the options audit: UI Modifications' own, working without the
	-- Fader, so here, not under the Fader's switch; the Fader links it)

	-- Unit Frames (the picker: Player ... Personal Display)
	-- (one look C8) a row on several frames' tabs: one row each, the first its home, the others marked
	-- Shared ("also ..."); `plus`, a frame with no tab here yet, named on that line only (the game's party
	-- frames: the Party chip's Portraits style comes with C9 / C10)
	local UGF_LABEL = { player = "Player", target = "Target", focus = "Focus", pet = "Pet", party = "Party",
		raid = "Raid", personal = "Personal" }
	local function UGF(tabs, section, id, extra)
		for i, tab in ipairs(tabs) do
			local e = {}
			for k, v in pairs(extra or {}) do
				e[k] = v
			end
			e.plus = nil
			if #tabs > 1 or (extra and extra.plus) then
				local others = {}
				for j, other in ipairs(tabs) do
					if j ~= i then
						others[#others + 1] = UGF_LABEL[other:match("^(%w+)")]
					end
				end
				others[#others + 1] = extra and extra.plus
				e.shared = "also " .. table.concat(others, ", ")
				e.sharedWith = others   -- (the languages: Config writes "also ..." in the language in use)
			end
			R("UnitGroupFrames", tab, section, id, e)
		end
	end
	local GAME4 = { "player:element", "target:element", "focus:element", "pet:element" }
	UGF(GAME4, "General", "UIModifications.qol_UnitFrames", { plus = "Party portraits" })
	-- (2.1.13; the user, 2026-11-07: "we are missing the unitframe of target of target in every single theme")
	R("UnitGroupFrames", "target:element", "General", "UnitFrames.targetOfTarget")
	-- (2.1.95; the user, 2026-11-28: "an option to detach the target cast bar and move it freely")
	R("UnitGroupFrames", "target:element", "Layout", "UnitFrames.detachTargetCast")
	-- (one look Q9: Class Icons' master folded -- Player Portraits is its switch, first in General)
	UGF({ "player:portrait", "target:portrait", "focus:portrait" }, "General", "ClassIcons.portraits", { plus = "Party portraits" })
	R("Oldschool", "Painted Skins", "Look", "UIModifications.UnitFramePanel", { name = "Unit Frames" })
	R("Oldschool", "Painted Skins", "Look", "UIModifications.RaidFramePanel", { name = "Raid Frames" })
	R("Oldschool", "Painted Skins", "Look", "UIModifications.CastBarPanel", { name = "Cast Bars" })
	-- (1.2.4, the configurator audit) Dark Mode's areas: their one place is Look > Dark Mode (DARK, below), no link
	-- elsewhere (lk-11, the user: "Keep the Dark Mode settings in the Dark Mode Tab")
	-- (0.19.4, the options audit: the unit frame skin fades or replaces the
	-- same art and puts the writes back)
	local UF = Uncovered("UnitFramePanel", "unit frames")
	-- (2026-10-20, the user's sheet: the frames as laid out, in the set's style; the party's too: "you always forget
	-- the Party Frames")
	UGF({ "player:element", "target:element", "focus:element", "party:element" }, "Look", "UnitFrames.frames", { when = UF })
	-- (1.2.4; the user, 2026-10-26: "flip the party frames horizontally ... on the right side of the screen")
	-- (1.2.4: the portraits' alone -- asleep while the party wears the raid frames)
	R("UnitGroupFrames", "party:element", "Layout", "UnitFrames.partyFlip", { when = { all = { UF,
		{ key = "GroupFrames.partyStyle", value = "party" } }, line = "Only with Party Frames (Portraits), not the painted unit frames" } })
	-- (2.1.84; the user, 2026-11-24, of the designers' Parts list: "Yes show them") `asShow`: the toggle hides its
	-- part -- beside a stage the part's Show in the Parts list is this setting, mirrored, and it has no row there
	UGF({ "player:combat", "target:combat", "focus:combat", "pet:combat" }, "Look", "UnitFrames.hideCombatGlow", { when = UF, plus = "Party portraits", asShow = true })
	UGF({ "player:status", "pet:status" }, "Look", "UnitFrames.hideStatusGlow", { when = UF, asShow = true })
	UGF({ "player:pvp", "target:pvp", "focus:pvp" }, "Look", "UnitFrames.hidePvPBadge", { when = UF, asShow = true })
	-- (1.2.4, fr-05; the user, 2026-10-28: "the option to hide the incoming heals numbers on my own Player Unitframe")
	UGF({ "player:portrait" }, "Look", "UnitFrames.hideHealNumbers", { when = UF })
	-- (2.1.61: Druid Forms on the player frame -- in every look, the painted unit frames too. In General, not beside
	-- the Personal Display's row of the same name in Look: the designer offers Copy from between two elements that
	-- keep a setting of one name in one section, and one switch is no reason to list the Personal Display there)
	R("UnitGroupFrames", "player:element", "General", "UnitFrames.druidForms")
	-- (the configurator walk, 2026-11-04: two rows named "Elite and Rare Marks", one "UI Shade" beside "UI Shade: Action
	-- Bars": each says whose it is)
	R("Oldschool", "Frame Art", "Look", "UnitFramePanel.marks", { name = "Elite and Rare Marks: Unit Frames" })
	-- (one look C13e, the user's yes to the audit's correction: UI Shade's Unit Frames area is the painted unit
	-- frames' -- KitShade.lua's OLDSCHOOL block, UnitFramePanel's SHADE_AREA -- so its switch is Oldschool's)
	R("Oldschool", "Frame Art", "Look", "UIModifications.shade_unitframes", { free = true, name = "UI Shade: Unit Frames" })
	-- (0.21.3, the animations: the level badge turning over, the XP bar's light, the notice;
	-- one-look D5: the Unit Frames module's, Unit Frame Tweaks')
	-- (one look C11, Q2: each text part its own face -- MelloUI.FontFaces, "Shared" today's)
	R("Look", "Fonts", "Text", "UnitFrames.nameFont", { name = "Names Font", card = "Unit Frames" })
	-- (1.2.4: the party's portraits too -- their names wear the unit frames' face, GroupParts.lua's Parts.PARTY)
	for _, tab in ipairs({ "player:name", "target:name", "focus:name", "party:name" }) do
		Link("UnitGroupFrames", tab, "Text", "UnitFrames.nameFont", "Font")
	end
	-- (0.19.0) incoming heals and the debuff glow: one setting each for every frame (HealerFrames)
	-- (0.19.4: incoming heals on MelloUI's three frames only, the bar
	-- background on the unit frames the skin draws -- not the raid frames,
	-- cast bars or personal resource)
	UGF({ "player:health", "target:health", "focus:health" }, "General", "HealerFrames.incomingHeals",
		{ also = { ["HealerFrames.incomingHeals"] = "their targets" } })
	R("Look", "Textures", "Look", "BarTextures.unitframesTexture", { name = "Unit Frames", card = "Bars",
		also = { ["BarTextures.unitframesTexture"] = "boss and target of target, party portraits" }, gate = UF_AREA })
	for _, tab in ipairs(GAME4) do
		Link("UnitGroupFrames", tab, "Look", "BarTextures.unitframesTexture", "Bar Texture")
	end
	R("Look", "Textures", "Look", "BarTextures.raidframesTexture", { name = "Party & Raid Frames", card = "Bars" })
	Link("UnitGroupFrames", "raid:element", "Look", "BarTextures.raidframesTexture", "Bar Texture")
	-- (1.2.4: Party's are the portraits, whose bars are the unit frames')
	Link("UnitGroupFrames", "party:element", "Look", "BarTextures.unitframesTexture", "Bar Texture")
	R("Look", "Textures", "Look", "BarTextures.personalTexture", { name = "Personal Display", card = "Bars" })
	Link("UnitGroupFrames", "personal:element", "Look", "BarTextures.personalTexture", "Bar Texture")
	R("Oldschool", "Frame Art", "Look", "UnitFramePanel.barBackground",
		{ also = { ["UnitFramePanel.barBackground"] = "target of target" } })
	R("Oldschool", "Frame Art", "Look", "UnitFramePanel.barBackgroundAlpha",
		{ also = { ["UnitFramePanel.barBackgroundAlpha"] = "target of target" },
		when = { key = "UnitFramePanel.barBackground", notValue = "none", line = "Not with the None background" } })
	R("UnitGroupFrames", "player:values", "Text", "BarText.player", { name = "Values On This Frame", gate = UF_AREA })
	R("UnitGroupFrames", "target:values", "Text", "BarText.target", { name = "Values On This Frame", gate = UF_AREA })
	R("UnitGroupFrames", "focus:values", "Text", "BarText.focus", { name = "Values On This Frame", gate = UF_AREA })
	UGF({ "player:values", "target:values", "focus:values" }, "Text", "BarText.health", { when = BAR_VALUES })
	UGF({ "player:values", "target:values", "focus:values" }, "Text", "BarText.power", { when = BAR_VALUES })
	UGF({ "player:values", "target:values", "focus:values" }, "Text", "BarText.format", { when = BAR_VALUES })
	R("Look", "Fonts", "Text", "BarText.valueFont", { name = "Bar Values Font", card = "Unit Frames", when = BAR_VALUES })
	R("Look", "Fonts", "Text", "BarText.fontSize", { name = "Bar Values Size", card = "Unit Frames", when = BAR_VALUES })
	for _, tab in ipairs({ "player:values", "target:values", "focus:values" }) do
		Link("UnitGroupFrames", tab, "Text", "BarText.valueFont", "Font")
		Link("UnitGroupFrames", tab, "Text", "BarText.fontSize", "Font Size")
	end
	UGF({ "player:values", "target:values", "focus:values" }, "Layout", "BarText.position", { when = BAR_VALUES })
	UGF({ "player:values", "target:values", "focus:values" }, "Layout", "BarText.offsetX", { when = BAR_VALUES })
	UGF({ "player:values", "target:values", "focus:values" }, "Layout", "BarText.offsetY", { when = BAR_VALUES })
	-- (2.1.30; the user, 2026-11-09: "First you enable them, then you can choose where to anchor them, Anchor to
	-- Minimap, Anchor to UnitFrame or Free, then the players opens the Layout Editor and Moves them") your rows' own
	-- page, Buffs & Debuffs (they were the Unit & Group Frames' Buffs chip)
	local BUFFS = "Your Buffs"
	local OWN_FREE = { all = { OWN_PLAYER, { key = "Auras.playerAnchor", value = "free" } }, line = "Only with Anchor: Free" }
	R("Buffs", BUFFS, "General", "Auras.player")
	R("Buffs", BUFFS, "General", "Auras.playerAnchor", { when = OWN_PLAYER })
	R("Buffs", BUFFS, "General", "Auras.#Move Them", { when = OWN_FREE })
	R("UnitGroupFrames", "target:auras", "General", "Auras.target", { name = "Buffs & Debuffs On This Frame", gate = UF_AREA })
	R("Look", "Fonts", "Text", "Auras.textFont", { name = "Numbers Font", card = "Buffs & Debuffs", when = OWN_ANY })
	Link("Buffs", BUFFS, "Text", "Auras.textFont", "Numbers Font")
	Link("UnitGroupFrames", "target:auras", "Text", "Auras.textFont", "Numbers Font")
	R("UnitGroupFrames", "all", "General", "HealerFrames.debuffGlow")
	-- (0.19.4: Dark Mode reaches the game's own icons of yours, never the
	-- target's; with MelloUI's rows in their place it has nothing to darken.
	-- Keep Dispel Colours also serves the Cooldown Manager's icons)
	-- (0.19.9: one set of rows for your buffs -- MelloUI's own rows while
	-- they show, else the game's buff and debuff bars in the Edit Mode
	-- layout: Tweaks' Buff Layout; the size in pixels on both picks)
	-- (2.1.30) the buffs' card: their size and rows (on the player frame, its own two)
	-- (0.20.1) the rows' own layout sleeps while they hang under the player frame (the target rows' look there)
	local NOT_FRAMED = { any = { GAME_AURAS.any[1], { key = "Auras.playerAnchor", notValue = "frame" } },
		line = "Not with Anchor: Unit Frame" }
	-- (2.1.52; the configurator pass in the test VM, 2026-11-14: with Anchor: Unit Frame, the default, Icon Size stood
	-- awake and moved nothing -- the icons there are Icon Size On The Frame's) their size too
	R("Buffs", BUFFS, "Layout", "Tweaks.buffSize", { name = "Icon Size", card = "Buffs", when = NOT_FRAMED })
	R("UnitGroupFrames", "target:auras", "Layout", "Auras.targetSize", { name = "Icon Size", when = OWN_TARGET })
	R("Buffs", BUFFS, "Layout", "Tweaks.buffSpacing", { when = NOT_FRAMED, card = "Buffs" })
	R("Buffs", BUFFS, "Layout", "Tweaks.buffPerRow", { when = NOT_FRAMED, card = "Buffs" })
	R("Buffs", BUFFS, "Layout", "Tweaks.buffGrow", { when = NOT_FRAMED, card = "Buffs" })
	R("Buffs", BUFFS, "Layout", "Tweaks.buffNewRows", { when = NOT_FRAMED, card = "Buffs" })
	-- (0.20.1, the user: "an option under UnitFrames -> Player to attach their own buffs and debuffs to their unitframe";
	-- 2.1.30: Anchor's Unit Frame)
	R("Buffs", BUFFS, "Layout", "Auras.playerFrameGrow", { when = OWN_ATTACHED, card = "Buffs" })
	R("Buffs", BUFFS, "Layout", "Auras.playerFrameSize", { when = OWN_ATTACHED, card = "Buffs" })
	-- (2.1.10; BaQstein, 2026-11-06: the debuffs' own place and rows -- 2.1.30: always their own block, their card's
	-- rows named as the buffs'; on the player frame those rows hold both)
	local OWN_APART = { all = { OWN_PLAYER, { key = "Auras.playerAnchor", notValue = "frame" } },
		line = "Not with Anchor: Unit Frame" }
	for _, kn in ipairs({ { "debuffSize", "Icon Size" }, { "debuffSpacing", "Spacing" }, { "debuffPerRow", "Per Row" },
		{ "debuffGrow", "Grow" }, { "debuffNewRows", "New Rows" } }) do
		R("Buffs", BUFFS, "Layout", "Auras." .. kn[1], { name = kn[2], when = OWN_APART, card = "Debuffs" })
	end
	-- (2.1.54; BaQstein: "put them above the icon") the time on your rows and your debuffs' block (under the player frame
	-- the rows keep it on the icon)
	R("Buffs", BUFFS, "Text", "Auras.timePlace", { when = OWN_APART })
	-- (2.1.54; the user: "colour the Borders depending on the Debuff / Buff Type") the type borders, on each page whose
	-- icons they colour
	R("Buffs", BUFFS, "Look", "Auras.dispelPlayer", { when = OWN_PLAYER })
	R("Buffs", BUFFS, "Look", "Auras.untypedPlayer", { when = OWN_PLAYER })
	R("Buffs", BUFFS, "Look", "Auras.buffTypePlayer", { when = OWN_PLAYER })
	for _, key in ipairs({ "dispelTarget", "untypedTarget", "buffTypeTarget", "stealableTarget" }) do
		R("UnitGroupFrames", "target:auras", "Look", "Auras." .. key, { when = OWN_TARGET })
	end
	R("UnitGroupFrames", "target:auras", "Behaviour", "Auras.targetOnlyMine", { when = OWN_TARGET })
	R("UnitGroupFrames", "all", "Behaviour", "HealerFrames.debuffGlowShows")

	-- Nameplates (one look stage G: the designer; np-audit.md's table)
	-- Enemies: Nameplate Tweaks (the Nameplates module's switch) first, Dark Mode; each part's own rows
	-- (2.1.6: the Nameplates area's switch -- MelloUI.Area: everything MelloUI puts on a plate, friends' too)
	R("Nameplates", "enemies:element", "General", "UIModifications.qol_Nameplates",
		{ shared = "also Friendly NPCs and Friendly players", sharedWith = { "Friendly NPCs", "Friendly players" } })
	R("Nameplates", "npcs:element", "General", "UIModifications.qol_Nameplates",   -- (2.1.83)
		{ shared = "also Enemies and Friendly players", sharedWith = { "Enemies", "Friendly players" } })
	R("Nameplates", "friendly:element", "General", "UIModifications.qol_Nameplates",
		{ shared = "also Enemies and Friendly NPCs", sharedWith = { "Enemies", "Friendly NPCs" } })
	R("Look", "Textures", "Look", "BarTextures.nameplatesTexture", { name = "Nameplates", card = "Bars", gate = NP_AREA })
	Link("Nameplates", "enemies:health", "Look", "BarTextures.nameplatesTexture", "Bar Texture")
	R("Nameplates", "enemies:element", "Behaviour", "Nameplates.hover")   -- (1.2.4: every plate's, the user)
	-- (2.1.24, the Nameplate Designer's stage 2: the plate's width and height, on its health bar's part)
	-- (2.1.53; the user: "a checkbox to enable Custom Threat Nameplate Healthbar colours depending on the Role")
	R("Nameplates", "enemies:health", "Look", "Nameplates.threatColours")
	-- (the user's pick A, one colour a state for every role, then "Yes, add wheels")
	local THREAT_ON = { key = "Nameplates.threatColours", value = true, line = "Only with Threat Colours By Role on" }
	for _, key in ipairs({ "threatSafeColour", "threatCloseColour", "threatAggroColour" }) do
		R("Nameplates", "enemies:health", "Look", "Nameplates." .. key, { when = THREAT_ON })
	end
	-- (2.1.70; Wolvegrimm: smaller numbers on small plates, the number in the bar and the percent beside it -- on the
	-- health numbers' own tab, the Designer's part the user asked for the same day)
	R("Nameplates", "enemies:healthtext", "Text", "Nameplates.healthTextSize", { name = "Size" })
	-- (2.1.72; Wolvegrimm: the percent moved on its own and smaller, the names' size) the percent's own tab: its size and
	-- its place beside the bar; the name's tab: its size
	R("Nameplates", "enemies:healthpct", "Text", "Nameplates.healthPctSize", { name = "Size" })
	R("Nameplates", "enemies:healthpct", "Layout", "Nameplates.healthPercentBeside")
	R("Nameplates", "enemies:name", "Text", "Nameplates.nameSize", { name = "Size" })
	-- (2.1.88; the user: "the names on nameplates in class colour ... Yes add it") enemy players'; the friendly
	-- players' own switch on their tab, below
	R("Nameplates", "enemies:name", "Look", "Nameplates.classNames")
	R("Nameplates", "enemies:health", "Layout", "Nameplates.plateSize")
	R("Nameplates", "enemies:health", "Layout", "Nameplates.plateWidth")
	R("Nameplates", "enemies:health", "Layout", "Nameplates.plateHeight")
	R("Nameplates", "enemies:threat", "General", "Nameplates.threatLine")
	-- (2.1.102; Wolvegrimm: the threat line and colours for pet classes, solo) both the line's and the colours'
	R("Nameplates", "enemies:threat", "General", "Nameplates.threatPet")
	R("Nameplates", "enemies:combo", "General", "Nameplates.comboPoints")
	R("Nameplates", "enemies:combo", "Layout", "Nameplates.comboSize")   -- (under its switch: the user, 2026-10-04)
	-- (2.1.52: their offsets move them only at the code's own place -- asleep once the preview gave them a place of
	-- their own, its Place row the one that moves them then; back with its Default place)
	local COMBO_OWN = { key = "Nameplates.comboAtOffsets", value = true,
		line = "Moved on the preview: use Place, or its Default place" }
	L.unplaced["Nameplates.comboAtOffsets"] = "asked by the Offset rows' `when` only: no setting to offer"
	R("Nameplates", "enemies:combo", "Layout", "Nameplates.comboX", { when = COMBO_OWN })   -- (2.1.19: the user, "moveable")
	R("Nameplates", "enemies:combo", "Layout", "Nameplates.comboY", { when = COMBO_OWN })
	R("Nameplates", "enemies:cc", "General", "Nameplates.bigCC", { name = "Above The Name" })
	R("Nameplates", "enemies:cc", "Layout", "Nameplates.ccSize", { name = "Size" })
	R("Nameplates", "enemies:cc", "Layout", "Nameplates.ccGap")
	R("Nameplates", "enemies:quest", "General", "Nameplates.questIcon")
	R("Nameplates", "enemies:quest", "Layout", "Nameplates.questIconSize", { name = "Size" })
	R("Nameplates", "enemies:debuffs", "General", "Auras.nameplates", { gate = NP_AREA })
	R("Nameplates", "enemies:debuffs", "Layout", "Auras.nameplateSize",
		{ when = { key = "Auras.nameplates", value = true, line = "Only with Your Debuffs on" } })
	R("Nameplates", "enemies:debuffs", "Behaviour", "Auras.nameplateOnlyMine",   -- (2.1.19: the user)
		{ when = { key = "Auras.nameplates", value = true, line = "Only with Your Debuffs on" } })
	R("Nameplates", "enemies:debuffs", "Text", "Auras.plateTimePlace",   -- (2.1.54: the user, "the same option")
		{ when = { key = "Auras.nameplates", value = true, line = "Only with Your Debuffs on" } })
	for _, key in ipairs({ "dispelPlates", "untypedPlates" }) do   -- (2.1.54: the type borders)
		R("Nameplates", "enemies:debuffs", "Look", "Auras." .. key,
			{ when = { key = "Auras.nameplates", value = true, line = "Only with Your Debuffs on" } })
	end
	R("Nameplates", "enemies:swing", "Layout", "Nameplates.swingSize")   -- (2.1.19: the user, 50 - 200 %)
	-- (2.1.107; Wolvegrimm: "cast timer on target nameplate") Cast Timer, each kind's own on its Cast bar tab
	R("Nameplates", "enemies:cast", "Text", "Nameplates.castTimer")
	R("Nameplates", "enemies:cast", "Layout", "Nameplates.castHeight", { name = "Height" })   -- (2.1.53: the user)
	R("Nameplates", "enemies:auras", "General", "CooldownText.nameplates", { gate = NP_AREA })   -- (the Bars audit: Cooldown Timers' switch here)
	-- (2.1.83) Friendly NPCs and Friendly players: each kind's own sizes (Modules/Nameplates.lua's M.KIND_OPTS under
	-- the kind's name), on the tabs the enemy's stand on
	for _, k in ipairs({ { "npcs", "npc" }, { "friendly", "ally" } }) do
		local el, p = k[1], "Nameplates." .. k[2]
		R("Nameplates", el .. ":name", "Text", p .. "NameSize", { name = "Size" })
		R("Nameplates", el .. ":health", "Layout", p .. "PlateSize", { name = "Own Plate Size" })
		R("Nameplates", el .. ":health", "Layout", p .. "PlateWidth", { name = "Plate Width" })
		R("Nameplates", el .. ":health", "Layout", p .. "PlateHeight", { name = "Plate Height" })
		-- (2.1.83; the user: "some option for the health bar 'Hide when full HP'")
		R("Nameplates", el .. ":health", "Behaviour", p .. "HideFull", { name = "Hide At Full Health" })
		R("Nameplates", el .. ":healthtext", "Text", p .. "HealthTextSize", { name = "Size" })
		R("Nameplates", el .. ":healthpct", "Text", p .. "HealthPctSize", { name = "Size" })
		R("Nameplates", el .. ":healthpct", "Layout", p .. "HealthPercentBeside", { name = "Percent Beside The Bar" })
		R("Nameplates", el .. ":cast", "Text", p .. "CastTimer", { name = "Cast Timer" })   -- (2.1.107)
		R("Nameplates", el .. ":cast", "Layout", p .. "CastHeight", { name = "Height" })
	end
	R("Nameplates", "friendly:name", "Look", "Nameplates.allyClassNames", { name = "Class Coloured Player Names" })   -- (2.1.88)
	-- Friendly players: Party Markers' switch first
	R("Nameplates", "friendly:element", "General", "PartyMarkers.!enabled", { name = "Party Markers", gate = NP_AREA })
	R("Nameplates", "friendly:element", "General", "PartyMarkers.who")
	R("Nameplates", "friendly:medallion", "Layout", "PartyMarkers.size", { name = "Size" })
	R("Nameplates", "friendly:medallion", "Layout", "PartyMarkers.offset")
	R("Nameplates", "friendly:role", "General", "PartyMarkers.roleRing")
	-- Objects (0.20.1, the user: a quality of life addition) the quest items' sparkle and the gathering glints: the
	-- glints hang on the game's nameplate of the object you walk up to (Modules/Sparkles.lua)
	R("Nameplates", "objects:element", "General", "Sparkles.!enabled", { name = "Loot Sparkles" })
	R("Nameplates", "objects:element", "General", "Sparkles.questItems")
	R("Nameplates", "objects:element", "General", "Sparkles.ore")
	R("Nameplates", "objects:element", "General", "Sparkles.herbs")
	R("Nameplates", "objects:element", "General", "Sparkles.questObjects")
	-- (one look stage G: the painted Nameplate Kit's own rows, Oldschool's)
	R("Oldschool", "Painted Skins", "Look", "UIModifications.NameplatePanel", { name = "Nameplates" })
	-- (2.1.116) MelloUI's own chat bubbles in the book's look, over the game's (Oldschool's ChatBubblePanel)
	R("Oldschool", "Painted Skins", "Look", "UIModifications.ChatBubblePanel", { name = "Chat Bubbles" })
	-- (2.1.117) talking to an NPC on a scroll beside them, in place of the game's talk and quest windows (Oldschool's
	-- TalkScroll), a vendor's goods too; on with the look's other panels
	R("Oldschool", "Painted Skins", "Look", "UIModifications.TalkScroll", { name = "NPC Talk Scroll" })
	R("Oldschool", "Painted Skins", "Behaviour", "TalkScroll.tag", { gate = "UIModifications.TalkScroll" })
	R("Oldschool", "Painted Skins", "Behaviour", "TalkScroll.keys", { gate = "UIModifications.TalkScroll" })
	R("Oldschool", "Painted Skins", "Behaviour", "TalkScroll.shop", { gate = "UIModifications.TalkScroll" })
	R("Oldschool", "Frame Art", "Look", "NameplatePanel.marks", { name = "Elite and Rare Marks: Nameplates" })
	-- (stage G, Q12: Name Shade's Whole plate, the kit's own switch; it needs the UI Shade)
	R("Oldschool", "Frame Art", "Look", "NameplatePanel.plateShade", { when = { key = "UIModifications.uiShade", value = true,
		line = "Only with the UI Shade on (Look)" } })

	-- Bars (one look stage G, bars-audit.md, the user's yes): each element's rows, its parts' rows
	-- Action Bars: every bar's (Dark Mode, the backdrops, the layout of the bar picked on the stage's strips --
	-- Which Bar), the parts shared by every bar
	-- (2.1.6) the Action Bars area's switch (MelloUI.Area, Core.lua's Areas): MelloUI on every bar, first on the bars'
	-- three elements (works with UI Modifications off: its backdrops do)
	for i, tab in ipairs({ "actionbars:element", "menubags:element", "xprep:element" }) do
		local others = { "Action Bars", "Menu & Bags", "XP & Rep" }
		table.remove(others, i)
		R("ActionBars", tab, "General", "ActionBars.!enabled", { name = "Action Bars", free = true,
			shared = "also " .. table.concat(others, ", "), sharedWith = others })
	end
	-- (0.18.5) each bar's backdrop (onelook stage D4: the core's, Modules/ActionBars.lua, whatever the look)
	for _, key in ipairs({ "Bar1", "Bar2", "Bar3", "Bar4", "Bar5", "Bar6", "Bar7", "Bar8", "Stance", "Pet", "Possess", "Totem" }) do
		R("ActionBars", "actionbars:element", "Look", "ActionBars.backdrop" .. key)
	end
	-- (0.19.9, L1: one bar's layout, written into the Edit Mode layout: Tweaks' Bar Layout; its shape drawn under
	-- the sliders)
	R("ActionBars", "actionbars:element", "Layout", "Tweaks.barRows")
	R("ActionBars", "actionbars:element", "Layout", "Tweaks.barIcons")
	R("ActionBars", "actionbars:element", "Layout", "Tweaks.barIconSize")
	R("ActionBars", "actionbars:element", "Layout", "Tweaks.barPadding")
	R("ActionBars", "actionbars:element", "Layout", "Tweaks.barShape")
	-- (2026-10-20, the user's sheet: MelloUI's frame on every button, the painted skin's bars aside)
	R("ActionBars", "actionbars:button", "Look", "ActionButtons.frames", { gate = AB_AREA })
	-- (0.19.8, the user's picks of button_press_sketch: the key held, range and resources; skin on or off)
	R("ActionBars", "actionbars:button", "Look", "ActionButtons.pressLight", { gate = AB_AREA })
	R("ActionBars", "actionbars:button", "Look", "ActionButtons.rangeColours", { gate = AB_AREA })
	-- (the Bars audit's point 1: On Action Bars is Cooldown Timers' switch here)
	R("ActionBars", "actionbars:cooldown", "General", "CooldownText.actionBars", { name = "Cooldown Timers", gate = AB_AREA })
	R("ActionBars", "actionbars:cooldown", "General", "CooldownText.fightNumbers", { gate = AB_AREA })
	R("ActionBars", "actionbars:cooldown", "General", "CooldownText.sweep", { gate = AB_AREA })
	R("ActionBars", "actionbars:caps", "General", "ActionBars.hideBarArt")
	R("ActionBars", "castbar:bar", "General", "CastMarks.!enabled", { name = "Cast Marks" })
	R("ActionBars", "castbar:bar", "General", "CastMarks.latency")
	R("ActionBars", "castbar:bar", "General", "CastMarks.ticks")
	R("ActionBars", "actionbars:arrows", "General", "ActionBars.hidePageArrows")
	-- Menu & Bags: each bar a part (Hide This Bar, its backdrop; the bag bar's fold), Dark Mode for both
	R("ActionBars", "menubags:micro", "General", "Tweaks.hideMicroMenu", { name = "Hide This Bar" })
	R("ActionBars", "menubags:micro", "Look", "ActionBars.backdropMicro", { name = "Backdrop" })
	R("ActionBars", "menubags:bags", "General", "Tweaks.hideBagBar", { name = "Hide This Bar" })
	R("ActionBars", "menubags:bags", "Look", "ActionBars.backdropBags", { name = "Backdrop" })
	R("ActionBars", "menubags:bags", "Layout", "OwnBars.bagVertical", { gate = AB_AREA })
	R("ActionBars", "menubags:bags", "Layout", "OwnBars.bagReverse", { gate = AB_AREA })
	R("ActionBars", "menubags:bags", "Behaviour", "Tweaks.bagBarFold",
		{ when = { key = "Tweaks.hideBagBar", value = false, line = "Only while the bag bar shows" } })
	-- Cast Bar: its look (its parts the game's: nothing to set yet)
	R("Look", "Textures", "Look", "BarTextures.castbarsTexture", { name = "Cast Bars", card = "Bars" })
	Link("ActionBars", "castbar:element", "Look", "BarTextures.castbarsTexture", "Bar Texture")
	-- (0.17.1) Swing Timers: its switch (the module's, off by default), each bar's, the seconds, the size, when
	R("ActionBars", "swing:element", "General", "SwingTimers.!enabled", { name = "Swing Timers" })
	R("ActionBars", "swing:shot", "General", "SwingTimers.shot")
	R("ActionBars", "swing:melee", "General", "SwingTimers.melee")
	R("ActionBars", "swing:offhand", "General", "SwingTimers.offhand")
	-- (2.1.42: the badge's ring; with Swing Timers off they follow the Personal Display, whose badge wears it too)
	R("ActionBars", "swing:element", "Look", "SwingTimers.ringWidth", { owner = "PersonalDisplay" })
	R("ActionBars", "swing:element", "Look", "SwingTimers.ringColour", { owner = "PersonalDisplay" })
	-- XP & Rep: the bars' look; the XP bar's light and Level Up (one look C13b: Tweaks'), each bar's backdrop
	-- (2026-10-20, the user's sheet: MelloUI's frame, track, notches and light on the bars, first)
	R("ActionBars", "xprep:element", "Look", "ActionBars.statusFrame")
	R("Look", "Textures", "Look", "BarTextures.statusbarsTexture", { name = "Experience & Reputation", card = "Bars",
		gate = AB_AREA })
	Link("ActionBars", "xprep:element", "Look", "BarTextures.statusbarsTexture", "Bar Texture")
	-- (0.22.1, the animations: the stretch of the XP bar just gained lit)
	R("ActionBars", "xprep:xp", "Look", "Tweaks.xpGain", { gate = AB_AREA })
	-- (2.1.116, the user 2026-12-05: the XP of quests ready to turn in, yellow on the XP bar)
	R("ActionBars", "xprep:xp", "Look", "Tweaks.questXP", { gate = AB_AREA })
	-- (an-06, the user, 2026-10-30: "study it and i would want us to implement something similar", then the picks)
	R("ActionBars", "xprep:xp", "Look", "Tweaks.levelCard")
	R("ActionBars", "xprep:xp", "Look", "ActionBars.backdropXP", { name = "Backdrop" })
	-- (fr-18b; the user, 2026-11-01: the width in px, 20 up to the whole screen -- MelloUI's own status bars)
	R("ActionBars", "xprep:xp", "Layout", "OwnBars.statusWidth1", { name = "Width" })
	R("ActionBars", "xprep:rep", "Look", "Tweaks.repGain", { gate = AB_AREA })
	R("ActionBars", "xprep:rep", "Look", "ActionBars.backdropXP2", { name = "Backdrop" })
	R("ActionBars", "xprep:rep", "Layout", "OwnBars.statusWidth2", { name = "Width" })
	-- Cooldowns (0.19.8, Cooldown Tweaks: Modules/CooldownTweaks.lua -- the addon study's item 7)
	R("Look", "Textures", "Look", "BarTextures.cooldownsTexture", { name = "Cooldown Bars", card = "Bars" })
	Link("ActionBars", "cooldowns:element", "Look", "BarTextures.cooldownsTexture", "Bar Texture")
	R("ActionBars", "cooldowns:element", "Layout", "CooldownTweaks.centreRows")
	R("ActionBars", "cooldowns:icon", "Look", "CooldownTweaks.pressLight")
	R("ActionBars", "cooldowns:keybind", "General", "CooldownTweaks.keybinds")
	R("ActionBars", "cooldowns:count", "Text", "CooldownTweaks.countSize")
	-- the painted action bar skin (Oldschool: the switch, each bar's pictures)
	R("Oldschool", "Painted Skins", "Look", "UIModifications.ActionBarPanel", { name = "Action Bars" })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.barBackdrop", { name = "Action Bars: Backdrop", picture = true })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.barBackground", { name = "Action Bars: Backdrop Background", picture = true })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.buttonBackground", { name = "Action Bars: Button Background", picture = true })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.microBackdrop", { name = "Micro Menu: Backdrop", picture = true })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.microBackground", { name = "Micro Menu: Backdrop Background", picture = true })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.microButtonBackground", { name = "Micro Menu: Button Background", picture = true })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.bagBackdrop", { name = "Bag Bar: Backdrop", picture = true })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.bagBackground", { name = "Bag Bar: Backdrop Background", picture = true })
	R("Oldschool", "Frame Art", "Look", "ActionBarPanel.bagButtonBackground", { name = "Bag Bar: Button Background", picture = true })
	-- (the painted skins' rim shades: ActionBarPanel's and CastBarPanel's UI Shade areas)
	R("Oldschool", "Frame Art", "Look", "UIModifications.shade_actionbars", { free = true, name = "UI Shade: Action Bars" })
	R("Oldschool", "Frame Art", "Look", "UIModifications.shade_castbars", { free = true, name = "UI Shade: Cast Bars" })

	-- Minimap (its header switch: MelloUI's minimap, MinimapPanel; its Services bar an element: Services has no
	-- header switch here). (onelook D7) Painted Skin: the painted half's own switch (MinimapKit), with MelloUI's
	-- minimap on. (one look stage G: the modern map is square; the round one -- the painted skin's ring and header --
	-- is Oldschool's, so are the Shape and the Painted Skin. A square map: its shape Square, or the painted skin off;
	-- the cover jumps to the first switch, the painted Minimap's beside its Shape, never the whole reskin)
	local SQUARE = { any = { { key = "MinimapPanel.shape", value = "square" }, { key = "UIModifications.MinimapKit", value = false },
		{ key = "UIModifications.reskin", value = false } }, line = "Only for the square map (Oldschool's painted Minimap is set to Round)" }
	-- (2.1.41: MelloUI's own line, in the place of Hide Minimap Coordinates)
	R("Minimap", "minimap:coords", "General", "Tweaks.minimapCoords")
	R("Minimap", "minimap:element", "Layout", "MinimapPanel.width")
	-- (2.1.117: the Book frame is ChatGPT's painting for its map -- its height follows the width while it is worn)
	R("Minimap", "minimap:element", "Layout", "MinimapPanel.height", { when = { all = { SQUARE, { any = {
		{ key = "MinimapPanel.squareBorder", notValue = "book" }, { key = "UIModifications.MinimapKit", value = false },
		{ key = "UIModifications.reskin", value = false } } } },
		line = "Only for a square map without the Book frame (the Book frame keeps the height to the width)" } })
	-- (the frame round the square map: only the minimap wears it -- a link on Oldschool > Borders)
	R("Minimap", "minimap:border", "Look", "MinimapPanel.squareBorder", { picture = true, when = SQUARE })
	-- (2.1.116: the Chart frame's parchment, its one place on Oldschool > Parchment)
	Link("Minimap", "minimap:border", "Look", "UIModifications.parchment_minimap", "Parchment",
		{ when = { key = "MinimapPanel.squareBorder", value = "chart", line = "Only with the Chart frame" } })
	R("Minimap", "services:element", "General", "Services.!enabled", { name = "Services Bar" })
	R("Minimap", "services:element", "General", "Services.showBar")
	R("Minimap", "services:element", "Layout", "Services.buttonLayout")
	-- (2.1.116: the distance only moves a bar standing on its own -- MinimapPanel's WantsServices takes it into the
	-- square frame or onto the Chart frame's rail otherwise: Merge With Services off, the painted round ring, or a frame
	-- that doesn't take it, the heavy red / iron ones or None)
	local PAINTED = { all = { { key = "UIModifications.MinimapKit", notValue = false },
		{ key = "UIModifications.reskin", notValue = false } } }
	R("Minimap", "services:element", "Layout", "Services.barOffset", { when = { any = {
		{ key = "MinimapPanel.servicesMerge", value = false },
		{ all = { PAINTED, { key = "MinimapPanel.shape", notValue = "square" } } },
		{ key = "MinimapPanel.squareBorder", value = "none" },
		{ all = { PAINTED, { any = { { key = "MinimapPanel.squareBorder", value = "red" },
			{ key = "MinimapPanel.squareBorder", value = "iron" } } } } } },
		line = "Only while the Services bar stands on its own, not joined to the minimap's frame" } })
	R("Minimap", "services:element", "Layout", "MinimapPanel.servicesMerge", { when = SQUARE })
	R("Minimap", "services:button", "General", "Services.showButton")
	R("Minimap", "services:button", "Look", "Services.roundIcons")
	-- (0.22.0, a player's request: the addons' minimap buttons gathered into the row's AddOns group)
	R("Minimap", "services:tray", "General", "Services.addonButtons")
	-- the painted minimap (Oldschool: its switch -- with MelloUI's minimap on -- and its Shape, Round or Square)
	R("Oldschool", "Painted Skins", "Look", "UIModifications.MinimapKit", { name = "Minimap",
		when = { key = "MinimapPanel.!enabled", value = true, line = "Only with MelloUI's minimap on" } })
	R("Oldschool", "Frame Art", "Look", "MinimapPanel.shape", { name = "Minimap Shape", picture = true,
		when = { key = "UIModifications.MinimapKit", value = true, line = "Only with the painted Minimap skin" } })

	-- Bars & Meters
	-- (0.17.0: MelloUI's meter replaces the game's; its switch heads the tab)
	R("BarsMeters", "Damage Meter", "General", "Meter.!enabled", { name = "Use MelloUI's Damage Meter (replaces the game's)" })
	R("BarsMeters", "Damage Meter", "General", "Meter.values")
	R("BarsMeters", "Damage Meter", "General", "Meter.party")
	R("BarsMeters", "Damage Meter", "General", "Meter.raid")
	R("BarsMeters", "Damage Meter", "General", "Meter.bar")
	R("BarsMeters", "Damage Meter", "General", "Meter.summary")
	R("BarsMeters", "Damage Meter", "General", "Meter.history")
	-- (the game's meter windows: never shown while MelloUI's meter is on)
	R("BarsMeters", "Damage Meter", "Look", "UIModifications.DamageMeterPanel", { name = "Painted Skin",
		when = { key = "Meter.!enabled", value = false, line = "Only for the game's meter (MelloUI's meter off)" } })
	-- (1.2.4, the user, 2026-10-27: "fix the parchment option") the meter's paper is MelloUI's own part's (the Fight
	-- History's; Kit.ownParchments): its own row here, live whatever the reskin; Oldschool > Parchment links to it
	-- (2.1.117) the game's meter wears the Book look in Oldschool, dark only (DamageMeterPanel.lua) and no paper in the
	-- other looks: the switch lays the Fight History's paper alone, asleep while it has none
	R("BarsMeters", "Damage Meter", "Look", "UIModifications.parchment_meter", { name = "Parchment", free = true,
		when = { all = { { key = "Meter.!enabled", value = true }, { key = "Meter.history", value = true } },
			line = "Only with MelloUI's meter and its Fight History on" } })
	R("BarsMeters", "Damage Meter", "Layout", "Meter.pins")
	R("BarsMeters", "Damage Meter", "Layout", "Meter.barWidth")
	R("BarsMeters", "Damage Meter", "Layout", "Meter.railHeight")   -- (onelook B: Race Bar Thickness, Height's place)
	R("BarsMeters", "Damage Meter", "Behaviour", "Meter.raceShows")   -- (2.1.62: Auto or Your Pick; #26)
	R("BarsMeters", "Damage Meter", "Behaviour", "Meter.raceDps", { when = { key = "Meter.raceShows", value = "pick", line = "Only with Race Bar Shows: Your Pick" } })
	R("BarsMeters", "Damage Meter", "Behaviour", "Meter.raceHps", { when = { key = "Meter.raceShows", value = "pick", line = "Only with Race Bar Shows: Your Pick" } })
	R("BarsMeters", "Damage Meter", "Behaviour", "Meter.raceThreat", { when = { key = "Meter.raceShows", value = "pick", line = "Only with Race Bar Shows: Your Pick" } })
	R("BarsMeters", "Damage Meter", "Behaviour", "Meter.historySize")
	R("QualityOfLife", "FPS / Latency", "General", "UIModifications.qol_Stats")
	R("QualityOfLife", "FPS / Latency", "General", "Stats.showFps")
	R("QualityOfLife", "FPS / Latency", "General", "Stats.showLatency")
	R("QualityOfLife", "FPS / Latency", "General", "Stats.worldLatency")
	R("Look", "Fonts", "Text", "Stats.fontSize", { card = "FPS / Latency" })
	Link("QualityOfLife", "FPS / Latency", "Text", "Stats.fontSize", "Font Size")
	R("QualityOfLife", "FPS / Latency", "Layout", "Stats.offsetX")
	R("QualityOfLife", "FPS / Latency", "Layout", "Stats.offsetY")
	R("QualityOfLife", "FPS / Latency", "Behaviour", "Stats.interval")

	-- Chat
	R("Chat", "Chat Frame", "General", "UIModifications.qol_Chat")
	R("Chat", "Chat Frame", "Look", "Chat.view")
	-- (one look, 2026-10-15: the painted chat -- Oldschool's -- a switch of its own, as every painted skin's; the
	-- Background set it until then)
	R("Chat", "Chat Frame", "Look", "UIModifications.ChatPanel", { name = "Painted Skin" })
	-- (one look; the user, 2026-10-15: "for those 2, chat and objective tracker, i want them to have the option for
	-- either normal look, and parchment even with the reskin off": the chat's paper its own switch, as the Quest
	-- Tracker's (Kit.ownParchments); the Background's Parchment until then; Oldschool > Parchment links to it)
	R("Chat", "Chat Frame", "Look", "UIModifications.parchment_chat", { name = "Parchment", free = true, when = CHAT_PAPER })
	-- (2.1.37) the Minimal view's channel list folded to its icons (its handle on the list's edge does the same)
	R("Chat", "Chat Frame", "Look", "Chat.railIcons", { when = { key = "Chat.view", value = "minimal",
		line = "Only with the Minimal Chat View" } })
	-- (the game's windows' ground, asleep under the painted chat, which lays its own; the Minimal Chat View's panel)
	Link("Chat", "Chat Frame", "Look", "Chat.background", "Background")
	R("Look", "Textures", "Look", "Chat.background", { name = "Chat Background", card = "Backgrounds", when = { any = { { key = "UIModifications.reskin", value = false },
		{ key = "UIModifications.ChatPanel", value = false }, { key = "Chat.view", value = "minimal" } },
		line = "Only without the painted chat, or with the Minimal Chat View" } })
	-- (the opacity is the painted chat's stone's too: live under it whatever the Background reads)
	local NOT_NONE = { any = { { key = "Chat.background", notValue = "none" }, CHAT_PAINTED },
		line = "Not with the None background" }
	R("Chat", "Chat Frame", "Look", "Chat.windowAlphaOn", { when = NOT_NONE })
	R("Chat", "Chat Frame", "Look", "Chat.windowAlpha", { when = NOT_NONE })
	-- (0.19.4: the painted chat holds the input box and the tabs itself)
	-- (0.23.0: the Minimal Chat View has its own row of buttons and places the line you type in itself)
	local NOT_MINIMAL = { key = "Chat.view", notValue = "minimal", line = "Not with the Minimal Chat View" }
	-- (the configurator walk, 2026-11-04: the game's tabs' rows changed nothing with the Minimal Chat View, which
	-- hides them for its round tabs)
	local GAME_TABS = { all = { Uncovered("ChatPanel", "chat"), NOT_MINIMAL },
		line = "Only with the game's chat windows (not the painted chat or the Minimal Chat View)" }
	R("Chat", "Chat Frame", "Look", "Chat.hideEditBox", { when = Uncovered("ChatPanel", "chat") })
	R("Chat", "Chat Frame", "Look", "Chat.hideTabs", { when = GAME_TABS })
	R("Chat", "Chat Frame", "Look", "Chat.chatButtons", { when = NOT_MINIMAL })
	R("Chat", "Chat Frame", "Layout", "Chat.editBoxTop", { when = NOT_MINIMAL })
	R("Chat", "Chat Frame", "Behaviour", "Chat.editBoxWhileTyping")   -- (0.20.4: the game's Classic chat style)
	R("Chat", "Chat Frame", "Behaviour", "Chat.smoothScroll")
	R("Chat", "Chat Frame", "Behaviour", "Chat.copyButton")   -- (2.1.24: Copy Chat, shown on hover)
	R("Chat", "Messages", "Text", "Chat.shortChannels")
	R("Chat", "Messages", "Text", "Chat.hideBrackets")
	R("Chat", "Messages", "Text", "Chat.timestamps")   -- (2.1.40: the game's own Chat Timestamps, both views')
	-- (2.1.75: the Minimal view's messages on one line, the user's pick A of chat_oneline_sketch)
	R("Chat", "Messages", "Text", "Chat.oneLine", { when = { key = "Chat.view", value = "minimal",
		line = "Only with the Minimal Chat View" } })
	R("Chat", "Messages", "Behaviour", "Chat.fakeLinks")   -- (2.1.50: Fake Link Warning)
	R("Chat", "Messages", "Behaviour", "Chat.tabSwitch")   -- (2.1.75: Tab Switches Channel, both views)
	R("Chat", "Messages", "Behaviour", "Chat.historyLines", { when = { key = "Chat.view", value = "minimal",   -- (2.1.117)
		line = "Only with the Minimal Chat View" } })
	-- (free: read by MelloUI:Notice with Tweaks, and UI Modifications, off)
	-- (0.23.0: the Minimal Chat View's whisper window takes the whispers while it is on)
	R("Chat", "Whispers", "General", "Chat.whisperPopup", { when = { key = "Chat.view", notValue = "minimal",
		line = "Not with the Minimal Chat View: its whisper window takes the whispers" } })

	-- Tooltip
	R("QualityOfLife", "Tooltip", "General", "UIModifications.qol_Tooltip")
	R("Look", "Textures", "Look", "Tooltip.background", { name = "Tooltip Background", card = "Backgrounds" })
	-- (2.1.32) the Dark look, or a SharedMedia background in its place (the Background reads that file's path): not
	-- the game's, nor the painted skin's
	local TIP_DARK = { all = { { key = "Tooltip.background", notValue = "game" },
		{ key = "Tooltip.background", notValue = "painted" }, { key = "Tooltip.background", notValue = "parchment" } },
		line = "Only for the Dark background or a SharedMedia one" }
	R("Look", "Textures", "Look", "Tooltip.backdropAlpha", { name = "Tooltip Background Opacity", card = "Backgrounds",
		when = TIP_DARK })
	Link("QualityOfLife", "Tooltip", "Look", "Tooltip.background", "Background")
	-- (2.1.32; the user, 2026-11-09, of SharedMedia) the Dark look's border, with the tooltips' other border row
	R("Look", "Textures", "Look", "Tooltip.border", { name = "Tooltip Border", card = "Borders", when = TIP_DARK })
	Link("QualityOfLife", "Tooltip", "Look", "Tooltip.border", "Border", { when = TIP_DARK })
	-- (0.19.4: Hide Health Bar, on by default, leaves nothing to dress)
	local HEALTH_BAR = { key = "Tooltip.hideHealthBar", value = false, line = "Only while the health bar shows (Hide Health Bar off)" }
	R("Look", "Textures", "Look", "BarTextures.tooltipTexture", { name = "Tooltip Health Bar", card = "Bars", when = HEALTH_BAR })
	Link("QualityOfLife", "Tooltip", "Look", "BarTextures.tooltipTexture", "Bar Texture", { when = HEALTH_BAR })
	R("QualityOfLife", "Tooltip", "Look", "Tooltip.classHealth", { when = HEALTH_BAR })
	R("QualityOfLife", "Tooltip", "Look", "Tooltip.hideHealthBar")
	R("QualityOfLife", "Tooltip", "Look", "Tooltip.hideIssueLine")
	R("QualityOfLife", "Tooltip", "Look", "Tooltip.colourLines")
	R("QualityOfLife", "Tooltip", "Layout", "Tooltip.anchor")
	R("QualityOfLife", "Tooltip", "Layout", "Tooltip.scale")
	R("QualityOfLife", "Tooltip", "Behaviour", "Tooltip.hideInCombat")
	R("QualityOfLife", "Tooltip", "Behaviour", "Tooltip.fadeDelay")
	R("QualityOfLife", "Tooltip", "Behaviour", "QuestList.tipQuestItems")
	R("QualityOfLife", "Tooltip", "Behaviour", "QuestList.tipTurnIn")
	R("QualityOfLife", "Tooltip", "Behaviour", "QuestList.tipCharacters")

	-- Screen Text (the notices' rows free: Core reads them, Core/Notice.lua
	-- and Core/CentreText.lua, with Tweaks and UI Modifications off)
	R("QualityOfLife", "Notices", "General", "Tweaks.noticeOnScreen", { free = true })
	R("QualityOfLife", "Notices", "General", "Tweaks.noticeToChat", { free = true })
	R("QualityOfLife", "Notices", "Text", "Tweaks.noticeOutline", { free = true })
	R("QualityOfLife", "Notices", "Behaviour", "Tweaks.chatNotices", { free = true })
	R("QualityOfLife", "Notices", "Sound", "Tweaks.noticeSounds", { free = true })
	R("QualityOfLife", "Error Messages", "General", "UIModifications.qol_ErrorFilter")
	R("QualityOfLife", "Error Messages", "Behaviour", "ErrorFilter.resources")
	R("QualityOfLife", "Error Messages", "Behaviour", "ErrorFilter.cooldowns")
	R("QualityOfLife", "Error Messages", "Behaviour", "ErrorFilter.range")
	R("QualityOfLife", "Error Messages", "Behaviour", "ErrorFilter.targeting")
	R("QualityOfLife", "Error Messages", "Behaviour", "ErrorFilter.busy")
	-- (0.17.0) Combat Text: MelloUI's text over your character (its module's
	-- switch the tab's first row), then the engine's numbers over the enemies
	-- (their font and size, and the game's own switches for them)
	R("QualityOfLife", "Combat Text", "General", "CombatText.!enabled", { name = "MelloUI Combat Text" })
	R("QualityOfLife", "Combat Text", "General", "CombatText.style")
	R("QualityOfLife", "Combat Text", "General", "CombatText.dealt")
	-- (2.1.85; the user, 2026-11-24: "first one should scale the Personal Combat Text Style, second one Combat Damage
	-- Style") the Text section's two sizes: the text around you, then MelloUI's damage numbers; the game's own
	-- numbers' size after them, live only while the game draws them. (The first was a card's row on Look > Fonts
	-- with a link here since 1.2.4: its own tab's row now, the card gone)
	-- (2.1.85: Pop, Slam and Stamp are MelloUI's styles too -- the rows that serve every one of them say so; Most
	-- Lines and Lane Spread are the earlier styles' alone, Edit Position the three new looks')
	local OUR_STYLE = { key = "CombatText.style", notValue = "game", line = "Only for MelloUI's styles" }
	local NEW_LOOKS = { any = { { key = "CombatText.style", value = "pop" }, { key = "CombatText.style", value = "slam" },
		{ key = "CombatText.style", value = "stamp" } }, line = "Only for Pop, Slam and Stamp" }
	local OLD_STYLES = { any = { { key = "CombatText.style", value = "lanes" }, { key = "CombatText.style", value = "feed" },
		{ key = "CombatText.style", value = "classic" } }, line = "Only for the Lanes, Feed and Classic styles" }
	R("QualityOfLife", "Combat Text", "Text", "CombatText.size", { when = OUR_STYLE })
	R("QualityOfLife", "Combat Text", "Text", "CombatText.dealtScale",
		{ when = { key = "CombatText.dealt", notValue = "game", line = "Only while MelloUI draws Combat Damage" } })
	-- (the three new looks' numbers around you wear it too)
	R("QualityOfLife", "Combat Text", "Text", "CombatText.dealtOutline",
		{ when = { any = { { key = "CombatText.dealt", notValue = "game" }, NEW_LOOKS.any[1], NEW_LOOKS.any[2], NEW_LOOKS.any[3] },
			line = "Only for Combat Damage Style, or Pop, Slam and Stamp" } })
	R("QualityOfLife", "Combat Text", "Behaviour", "CombatText.dealtGroups",
		{ when = { key = "CombatText.dealt", notValue = "game", line = "Only while MelloUI draws Combat Damage" } })
	-- (2.1.85; the user: "You forgot the Healing Numbers in the Damage Numbers") your heals at the friend's nameplate
	R("QualityOfLife", "Combat Text", "Behaviour", "CombatText.dealtHeals",
		{ when = { key = "CombatText.dealt", notValue = "game", line = "Only while MelloUI draws Combat Damage" } })
	R("QualityOfLife", "Combat Text", "General", "CombatText.#Preview")
	-- (2.1.85; the user: "that setting should only be accessible in Quality of Life -> On Screen -> Combat Text and a
	-- setting called Edit Position") Combat Text's own Edit Layout session: its four areas alone
	R("QualityOfLife", "Combat Text", "Layout", "CombatText.#Edit Position", { when = NEW_LOOKS })
	R("QualityOfLife", "Combat Text", "Look", "CombatText.shadeSize")
	-- (its text sizes and fonts: Look > Fonts since 0.19.1, linked below)
	if MelloUI.WorldTextCVar and MelloUI.WorldTextCVar() ~= nil then
		R("QualityOfLife", "Combat Text", "Text", "Tweaks.worldTextScale",
			{ when = { key = "CombatText.dealt", value = "game", line = "Only while the game draws Combat Damage" } })
	else
		L.unplaced["Tweaks.worldTextScale"] = "this client has no WorldTextScale cvar: the slider would move nothing"
	end
	R("QualityOfLife", "Combat Text", "Text", "CombatText.titleNotices", { when = OUR_STYLE })
	R("QualityOfLife", "Combat Text", "Layout", "CombatText.spread",
		{ when = { key = "CombatText.style", value = "lanes", line = "Only for the Lanes style" } })
	R("QualityOfLife", "Combat Text", "Layout", "CombatText.lines", { when = OLD_STYLES })
	-- (MelloUI's kinds sleep on Game, as Most Lines; the game's four switches
	-- for the numbers over the enemies never)
	local MELLO_STYLES = OUR_STYLE
	for _, key in ipairs({ "taken", "heals", "notices", "avoid", "resource", "combat", "reputation",
		"enemyDamage", "enemyPeriodic", "enemyPet", "enemyHealing" }) do
		R("QualityOfLife", "Combat Text", "Behaviour", "CombatText." .. key,
			key:sub(1, 5) ~= "enemy" and { when = MELLO_STYLES } or nil)
	end

	-- (0.17.0) The Fader: how it fades, then the elements, each one Show choice (Unit Frames' Fade Out Of Combat
	-- carried over: Core.lua's MergeSettings). (1.2.4, the configurator audit) every element on the Fader page, on
	-- its kind's tab; how it fades on its General tab (Look's Fading tab until then)
	R("Fader", "General", "General", "Fader.#Fade Everything")
	R("Fader", "General", "General", "Fader.#Fade Nothing")
	R("Fader", "General", "Look", "Fader.alpha")
	R("Fader", "General", "Behaviour", "Fader.after")
	R("Fader", "General", "Behaviour", "Fader.speed")
	R("Fader", "General", "Behaviour", "Fader.target")
	R("Fader", "General", "Behaviour", "Fader.mouse")
	-- (0.21.0, the settings audit: a row for a module's own part dimmed while that module is off, as the Objective
	-- Tracker's is while MelloUI's Quest Tracker stands in for it)
	local OWNED = {
		petToo = { when = { key = "Fader.show_player", notValue = "always", line = "Only while the Player Frame fades" } },
		personal = { when = { key = "PersonalDisplay.!enabled", value = true, line = "Only with the Personal Display on" } },
		tracker = { when = { key = "QuestTracker.!enabled", value = true, line = "Only with MelloUI's Quest Tracker on" } },
		objectives = { when = GAME_TRACKER },
		widgets = { when = { key = "Widgets.!enabled", value = true, line = "Only with the Widgets on" } },
		route = { when = { key = "Route.!enabled", value = true, line = "Only with Route on" } },
		-- (0.19.4: a bar Hide This Bar parks has nothing to fade)
		micro = { when = { key = "Tweaks.hideMicroMenu", value = false, line = "Hidden (Hide This Bar)" } },
		bags = { when = { key = "Tweaks.hideBagBar", value = false, line = "Hidden (Hide This Bar)" } },
		stats = { when = { key = "UIModifications.qol_Stats", value = true, line = "Only with FPS / Latency on" } },
	}
	local FADES = {
		Frames = { "player", "petToo", "target", "focus", "party", "raid", "buffs", "personal", "reminders" },
		Bars = { "bar1", "bar2", "bar3", "bar4", "bar5", "bar6", "bar7", "bar8", "stance", "micro", "bags", "xp" },
		["Chat, Map & More"] = { "chat", "minimap", "tracker", "objectives", "widgets", "route", "stats" },
	}
	for _, tab in ipairs({ "Frames", "Bars", "Chat, Map & More" }) do
		for _, key in ipairs(FADES[tab]) do
			R("Fader", tab, "General", key == "petToo" and "Fader.petToo" or "Fader.show_" .. key, OWNED[key])
		end
	end

	-- (0.20.0) the Group Frames (header: its module's switch): the
	-- Designer is one canvas; the indicators' and your solo frame's switches
	do
		local function When(key, value, line)
			return { when = { key = "GroupFrames." .. key, value = value, line = line } }
		end
		local MINE = "Only with My Colour"
		-- (1.2.4; the user, 2026-10-28: "we are modifying the Party "Group Frames" and Raid Frames separatelly even tho
		-- they are the same") the raid frames' look is Raid's alone -- a party in raid frames wears it; Party keeps
		-- what is the party's own (the choice, you in it, its size, spacing, growth and order) and the portraits'
		local function RaidStyle()
			return When("partyStyle", "group", "Only with Raid Frames")
		end
		-- the frames: what shows, their size and layout, the range
		UGF({ "raid:element", "party:element" }, "General", "GroupFrames.!enabled", { name = "Group Frames" })
		R("UnitGroupFrames", "party:element", "General", "GroupFrames.partyStyle")
		R("UnitGroupFrames", "party:element", "General", "GroupFrames.showPlayer")
		R("UnitGroupFrames", "party:element", "General", "GroupFrames.solo")
		R("UnitGroupFrames", "party:element", "Look", "GroupFrames.#Raid Frames' Look", RaidStyle())
		R("UnitGroupFrames", "raid:element", "Layout", "GroupFrames.width")
		R("UnitGroupFrames", "raid:element", "Layout", "GroupFrames.height")
		-- (one look Q4: Edit Layout's Size of the party and the raid, the same value)
		R("UnitGroupFrames", "party:element", "Layout", "GroupFrames.@scale:GroupFramesParty", { name = "Scale" })
		R("UnitGroupFrames", "raid:element", "Layout", "GroupFrames.@scale:GroupFramesRaid", { name = "Scale" })
		R("UnitGroupFrames", "party:element", "Layout", "GroupFrames.spacing", RaidStyle())
		R("UnitGroupFrames", "party:element", "Layout", "GroupFrames.portraitSpacing",
			When("partyStyle", "party", "Only with Party Frames (Portraits)"))
		R("UnitGroupFrames", "party:element", "Layout", "GroupFrames.partyGrowth", RaidStyle())
		R("UnitGroupFrames", "party:element", "Layout", "GroupFrames.partySort", RaidStyle())
		R("UnitGroupFrames", "raid:element", "Layout", "GroupFrames.raidGroupBy")
		R("UnitGroupFrames", "raid:element", "Layout", "GroupFrames.raidFlow")
		R("UnitGroupFrames", "raid:element", "Layout", "GroupFrames.raidPerLine")
		R("UnitGroupFrames", "raid:element", "Layout", "GroupFrames.raidSpacing")
		R("UnitGroupFrames", "raid:element", "Layout", "GroupFrames.raidGap")
		UGF({ "raid:element", "party:element" }, "Behaviour", "GroupFrames.rangeAlpha")
		-- the bars: health, background, missing health, power
		-- (one look Q7: the health bar's colour is the one Health Colour, Look > Colours: a link below)
		R("UnitGroupFrames", "raid:health", "Look", "GroupFrames.healthAlpha")
		R("UnitGroupFrames", "raid:background", "Look", "GroupFrames.backgroundTexture")
		R("UnitGroupFrames", "raid:background", "Look", "GroupFrames.background", When("backgroundTexture", "flat", "Only with Flat colour"))
		R("UnitGroupFrames", "raid:background", "Look", "GroupFrames.backgroundCustom", When("background", "custom", MINE))
		R("UnitGroupFrames", "raid:background", "Look", "GroupFrames.backgroundAlpha")
		R("UnitGroupFrames", "raid:health", "Look", "GroupFrames.missing")
		R("UnitGroupFrames", "raid:health", "Look", "GroupFrames.missingCustom", When("missing", "custom", MINE))
		R("UnitGroupFrames", "raid:health", "Look", "GroupFrames.missingAlpha", { when = { key = "GroupFrames.missing", notValue = "off", line = "Only with Missing Health on" } })
		R("UnitGroupFrames", "raid:health", "Layout", "GroupFrames.fillDirection")
		R("UnitGroupFrames", "raid:power", "Layout", "GroupFrames.power")
		R("UnitGroupFrames", "raid:power", "Layout", "GroupFrames.powerSolo")
		R("UnitGroupFrames", "raid:power", "Layout", "GroupFrames.powerHeight")
		R("UnitGroupFrames", "raid:power", "Layout", "GroupFrames.powerColour")
		R("UnitGroupFrames", "raid:power", "Layout", "GroupFrames.powerCustom", When("powerColour", "custom", MINE))
		R("UnitGroupFrames", "raid:health", "Behaviour", "GroupFrames.smooth")
		UGF({ "raid:element", "party:element" }, "Behaviour", "GroupFrames.hover")   -- (1.2.4: the mouseover highlight)
		-- the texts (their places and sizes: the Designer's frame parts)
		R("UnitGroupFrames", "raid:name", "Text", "GroupFrames.nameColour")
		R("UnitGroupFrames", "raid:name", "Text", "GroupFrames.nameCustom", When("nameColour", "custom", MINE))
		R("UnitGroupFrames", "raid:name", "Text", "GroupFrames.nameLength")
		R("UnitGroupFrames", "raid:healthtext", "Text", "GroupFrames.healthText")
		R("UnitGroupFrames", "raid:status", "Text", "GroupFrames.statusText")
		R("Look", "Fonts", "Text", "GroupFrames.nameFont", { name = "Names Font", card = "Party & Raid" })
		R("Look", "Fonts", "Text", "GroupFrames.healthFont", { name = "Health Text Font", card = "Party & Raid" })
		R("Look", "Fonts", "Text", "GroupFrames.indicatorFont", { name = "Indicator Numbers Font", card = "Party & Raid" })
		Link("UnitGroupFrames", "raid:name", "Text", "GroupFrames.nameFont", "Font")
		Link("UnitGroupFrames", "raid:healthtext", "Text", "GroupFrames.healthFont", "Font")
		for _, f in ipairs({ "raid", "party" }) do
			Link("UnitGroupFrames", f .. ":indicators", "Text", "GroupFrames.indicatorFont", "Numbers Font")
		end
		-- the Designer: the indicators and the frame's parts on one canvas
		-- (one look C10: one switch, the canvas on both -- Raid's the raid frames' list, Party's the portraits')
		UGF({ "raid:indicators", "party:indicators" }, "General", "GroupFrames.indicators")
		UGF({ "raid:indicators", "party:indicators" }, "General", "GroupFrames.designer")
	end



	-- (0.21.0) Personal Display (header: its module's switch): the shield column, the texts, the width, the hop, the preview
	R("UnitGroupFrames", "personal:element", "General", "PersonalDisplay.!enabled", { name = "Personal Display" })
	R("UnitGroupFrames", "personal:shield", "General", "PersonalDisplay.shield")
	R("UnitGroupFrames", "personal:element", "General", "PersonalDisplay.#Preview")
	R("UnitGroupFrames", "personal:cast", "General", "PersonalDisplay.hideCastBar")
	R("UnitGroupFrames", "personal:swing", "General", "PersonalDisplay.swing")
	R("UnitGroupFrames", "personal:swing", "General", "PersonalDisplay.swingOver")   -- (2.1.19: the user)
	R("UnitGroupFrames", "personal:cooldowns", "General", "PersonalDisplay.cooldowns")
	R("UnitGroupFrames", "personal:cooldowns", "General", "PersonalDisplay.tracked")   -- (2.1.24: Tracked Spells)
	R("UnitGroupFrames", "personal:cooldowns", "General", "PersonalDisplay.trackNames")   -- (2.1.26: Track By Name)
	R("UnitGroupFrames", "personal:element", "Look", "PersonalDisplay.druidForms")   -- (2.1.60: Druid Forms, #12)
	R("UnitGroupFrames", "personal:element", "Look", "PersonalDisplay.classColour")
	R("UnitGroupFrames", "personal:text", "Text", "PersonalDisplay.text")
	R("UnitGroupFrames", "personal:text", "Text", "PersonalDisplay.textPlace", { when = { key = "PersonalDisplay.text", notValue = false, line = "Only with Percent And Spell Text on" } })   -- (2.1.65: Percent Position, Wolvegrimm)
	R("Look", "Fonts", "Text", "PersonalDisplay.textFont", { name = "Font", card = "Personal Display" })
	Link("UnitGroupFrames", "personal:text", "Text", "PersonalDisplay.textFont", "Font")
	-- (2.1.70; the user: a size slider and a colour picker for the Personal Display's text)
	R("UnitGroupFrames", "personal:text", "Text", "PersonalDisplay.textSize")
	R("UnitGroupFrames", "personal:text", "Text", "PersonalDisplay.textColour")
	R("UnitGroupFrames", "personal:element", "Layout", "PersonalDisplay.width")
	R("UnitGroupFrames", "personal:element", "Layout", "PersonalDisplay.height")
	-- (one look Q4: Edit Layout's Size of the bars and of the shield column, the same value)
	R("UnitGroupFrames", "personal:element", "Layout", "PersonalDisplay.@scale:personalbars", { name = "Scale" })
	R("UnitGroupFrames", "personal:shield", "Layout", "PersonalDisplay.@scale:personalshield", { name = "Scale" })
	R("UnitGroupFrames", "personal:cooldowns", "Layout", "PersonalDisplay.cdSize", { when = { key = "PersonalDisplay.cooldowns", notValue = false, line = "Only with Big Cooldowns on" } })
	R("UnitGroupFrames", "personal:element", "Behaviour", "PersonalDisplay.zoom")
	-- (2.1.114; the user, 2026-12-03: "should not be under animations, instead Unit and Group Frames -> Personal ->
	-- Behaviour")
	R("UnitGroupFrames", "personal:element", "Behaviour", "PersonalDisplay.followJump")
	R("UnitGroupFrames", "personal:element", "Behaviour", "PersonalDisplay.lowHealth")
	R("UnitGroupFrames", "personal:element", "Behaviour", "PersonalDisplay.stun")
	R("UnitGroupFrames", "personal:element", "Behaviour", "PersonalDisplay.fiveSecond")   -- (2.1.60: Mana Regen Pause, the five-second rule)
	R("UnitGroupFrames", "personal:element", "Behaviour", "PersonalDisplay.clickThrough")   -- (2.1.68: Click Through, Slayristo)
	-- (0.21.0: its border on Oldschool > Borders, its fade on the Fader's page)

	-- Quest Tracker (header: its module's switch; one look, stage E, the user 2026-10-15: its Painted Skin row is
	-- removed -- the tracker always wears MelloUI's look)
	-- (one look; the user, 2026-10-15: "the quest tracker the same as the chat does, needs to have the option to
	-- enable or disable parchment and not be depending on the reskin on/off": its own row here, as the chat's
	-- Parchment on the Chat page, live whatever the reskin -- Kit.ownParchments; asleep with the tracker off, as
	-- the page's other rows)
	R("QuestTracker", "Quest Tracker", "Look", "UIModifications.parchment_questTracker", { name = "Parchment", free = true,
		when = { key = "QuestTracker.!enabled", value = true, line = "Only with MelloUI's Quest Tracker on" } })
	-- (el-07, the user, 2026-10-29: "the objective tracker by either clicking on it in edit mode or edit layout does
	-- not have the opacity slider") the tracker's backing, also in its Edit Layout box with Height and Text Size
	R("QuestTracker", "Quest Tracker", "Look", "QuestTracker.opacity")
	-- (0.19.4: Match Minimap needs MelloUI's minimap -- onelook D7: the core
	-- module MinimapPanel, painted or not; Width is live while it is off)
	R("QuestTracker", "Quest Tracker", "Layout", "QuestTracker.matchMinimap",
		{ when = { key = "MinimapPanel.!enabled", value = true, line = "Only with MelloUI's minimap on" } })
	R("QuestTracker", "Quest Tracker", "Layout", "QuestTracker.width", { when = { any = {
		{ key = "QuestTracker.matchMinimap", value = false }, { key = "MinimapPanel.!enabled", value = false } },
		line = "Only while the tracker does not match the minimap (Match Minimap or MelloUI's minimap off)" } })
	R("QuestTracker", "Quest Tracker", "Layout", "QuestTracker.maxHeight")
	R("QuestTracker", "Quest Tracker", "Layout", "QuestTracker.#Reset Position")
	-- (2.1.53; the user, 2026-11-15: "the Questie Custom Quest Tracker does not Respond to Any setting in the Quest
	-- Tracker category") while Questie's tracker lists the quests in MelloUI's look, the rows above, the text sizes and
	-- Nearest Quest First are written into Questie's (Core/QuestieLook.lua); the ones its tracker has nothing for sleep
	local OWN_LINES = { key = "QuestTracker.ownLines", value = true,
		line = "Only while MelloUI's tracker lists the quests (Questie's tracker has none of it)" }
	L.unplaced["QuestTracker.ownLines"] = "asked by the Quest Tracker rows' `when` only: no setting to offer"
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.itemButtons", { when = OWN_LINES })
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.nearestFirst")
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.nearestTurnIn", { when = OWN_LINES })   -- (2.1.50, Tereith's request)
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.showDistance", { when = OWN_LINES })
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.showXP", { when = OWN_LINES })   -- (2.1.39: the user)
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.questKind", { when = OWN_LINES })   -- (2.1.108)
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.turnInLine", { when = OWN_LINES })
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.guideNext")   -- (the guide's steps: MelloUI's in both)
	R("QuestTracker", "Quest Tracker", "Behaviour", "QuestTracker.scrollStep", { when = OWN_LINES })
	R("QuestTracker", "Objective Tracker", "Look", "UIModifications.TrackerPanel", { name = "Painted Skin", when = GAME_TRACKER })

	-- Quest List (header: its module's switch)
	R("QuestList", "List", "General", "QuestList.filter")
	R("QuestList", "List", "General", "QuestList.hideCompleted")
	R("QuestList", "List", "General", "QuestList.showHidden")
	R("QuestList", "List", "General", "QuestList.startGiver")
	R("QuestList", "List", "General", "QuestList.startDrop")
	R("QuestList", "List", "General", "QuestList.startPickup")
	R("QuestList", "List", "General", "QuestList.startUnknown")
	R("QuestList", "List", "General", "QuestList.otherFaction")
	R("QuestList", "List", "General", "QuestList.otherClass")
	R("QuestList", "List", "General", "QuestList.levelAbove")
	R("QuestList", "List", "Behaviour", "QuestList.dungeonSummary")
	-- (0.19.8: Auto Accept & Hand In, Modules/QuestAuto.lua -- the addon study's item 6, off by default)
	R("QualityOfLife", "Quests", "Behaviour", "QuestAuto.accept")
	R("QualityOfLife", "Quests", "Behaviour", "QuestAuto.handIn")
	R("QualityOfLife", "Quests", "Behaviour", "QuestAuto.takeUpgrade", { when = { key = "QuestAuto.handIn", value = true,
		line = "Only with Auto Hand In" } })
	R("QualityOfLife", "Quests", "Behaviour", "QuestAuto.skipKey", { when = { any = { { key = "QuestAuto.accept", value = true },
		{ key = "QuestAuto.handIn", value = true } }, line = "Only with Auto Accept or Auto Hand In" } })
	R("QuestList", "Map", "General", "QuestList.mapPins")
	R("QuestList", "Map", "General", "QuestList.zoneBadges")
	R("QuestList", "Map", "General", "QuestList.zoneProgress")
	R("QuestList", "Map", "General", "QuestList.entrancePins")
	R("QuestList", "Map", "General", "QuestList.transportPins")
	R("QuestList", "Map", "General", "QuestList.objectiveMarks")
	R("QuestList", "Map", "General", "QuestList.objectiveTrackedOnly")
	R("QuestList", "Map", "General", "QuestList.objectiveFocusedOnly")   -- (2.1.68: the quest followed alone)
	R("QuestList", "Map", "General", "QuestList.hideGameObjectives")
	R("QuestList", "Map", "General", "QuestList.objectiveMinimap",
		{ when = { key = "Route.!enabled", value = true, line = "Only with Route on (its minimap drawing)" } })

	-- Route (header: its module's switch)
	R("Route", "Route", "General", "Route.trackQuests")
	R("Route", "Route", "General", "Route.trackFirstWatched")
	R("Route", "Route", "General", "Route.followGuide")
	R("Route", "Route", "General", "Route.worldMap")
	R("Route", "Route", "General", "Route.minimap")
	R("Route", "Route", "General", "Route.distanceText")
	R("Route", "Route", "General", "Route.travelTime")
	R("Route", "Route", "Look", "Route.trailLook")
	R("Route", "Route", "Look", "Route.lineWidth")
	-- (2.1.123; a player via the user, colour blind: "is there a way to change the route line to a different color?")
	R("Route", "Route", "Look", "Route.trailOwnColour")
	R("Route", "Route", "Look", "Route.trailColour")
	R("Route", "Route", "Behaviour", "Route.arrive")
	-- (2.1.97; the user, of a click on coordinates people post in chat: "Yes, add it")
	R("Route", "Route", "Behaviour", "Route.chatCoords")
	R("Route", "Route", "Behaviour", "Route.learn")
	R("Route", "Route", "Behaviour", "Route.preload")
	R("Route", "Arrow & Marker", "General", "Route.worldMarker")
	R("Route", "Arrow & Marker", "General", "Route.routeBeam")
	R("Route", "Arrow & Marker", "Sound", "Route.markerSound")
	R("Route", "Flights", "General", "Route.flightHint")
	R("Route", "Flights", "General", "Route.flightWindow")
	R("Route", "Beta", "General", "Route.pathfinding2")
	R("Route", "Beta", "General", "Route.usePorts", { card = "Travel" })
	R("Route", "Beta", "General", "Route.mageTeleports", { card = "Travel" })
	R("Route", "Beta", "General", "Route.boatTimes", { card = "Travel" })
	R("Route", "Beta", "General", "Route.boatMargin", { card = "Travel" })
	R("Route", "Beta", "General", "Route.repairStop", { card = "Stops On The Way" })
	R("Route", "Beta", "General", "Route.repairBelow", { card = "Stops On The Way" })
	R("Route", "Beta", "General", "Route.flightStops", { card = "Stops On The Way" })
	R("Route", "Beta", "General", "Route.avoidMobs", { card = "Things To Avoid" })
	R("Route", "Beta", "General", "Route.avoidLevels", { card = "Things To Avoid" })
	R("Route", "Beta", "General", "Route.avoidTowns", { card = "Things To Avoid" })
	R("Route", "Beta", "General", "Route.partyView", { card = "Party & Friends" })
	R("Route", "Beta", "General", "Route.shareRoute", { card = "Party & Friends" })
	R("Route", "Beta", "General", "Route.shareFriends", { card = "Party & Friends" })
	R("Route", "Beta", "General", "Route.speedReminder", { card = "Reminders" })
	R("Route", "Beta", "General", "Route.remindEvery", { card = "Reminders" })
	R("Map", "Map", "General", "Map.#Open The Map")
	R("Map", "Map", "General", "Map.dungeonMaps")
	R("Map", "Map", "General", "Map.coords")   -- (2.1.41: yours and the mouse's, in the footer)
	R("Map", "Map", "General", "Map.fog")   -- (2.1.42: Fog Of War)
	R("Map", "Map", "General", "Map.clouds")   -- (2.1.108: the clouds near the world's zoom, MapClouds)
	R("Map", "Map", "Behaviour", "Map.boatsShare")   -- (2.1.98: the boats' times, MapBoats)
	R("Map", "Map", "Behaviour", "Map.boatsChannel")
	-- (2.1.117; the user, 2026-12-07: the dots' size, offline members' last places, your own place shared or not)
	R("Map", "Guild Members", "Look", "Map.guildDotScale")
	R("Map", "Guild Members", "Look", "Map.guildZoomScale")
	R("Map", "Guild Members", "Behaviour", "Map.guildShare")
	R("Map", "Guild Members", "Behaviour", "Map.guildOffline")
	R("Map", "Guild Members", "Behaviour", "Map.guildOfflineDays",
		{ when = { key = "Map.guildOffline", value = true, line = "Only with Show Offline Members on" } })
	R("Map", "Dungeon Info", "General", "DungeonInfo.!enabled", { name = "Dungeon Info" })
	R("Map", "Dungeon Info", "General", "DungeonInfo.#Open Dungeon Info")
	R("Map", "Dungeon Info", "General", "DungeonInfo.doorRow")

	-- Reminders (each tab's first row its module's switch)
	-- (2.1.55; the user, 2026-11-16: "every time i enter a instance, above my character there appears a role
	-- selection", "And a checkbox that asks if i want to save that role for future dungeons") its own tab
	R("QualityOfLife", "Role Picker", "General", "RolePicker.!enabled", { name = "Role Picker" })
	R("QualityOfLife", "Role Picker", "Behaviour", "RolePicker.remember")
	-- (2.1.59; a player's wish: "a list of our alts at the mailbox, so you only click which one", "the same with
	-- Battle.net friends") its own tab
	R("QualityOfLife", "Mail", "General", "MailRecipients.!enabled", { name = "Mail Recipients" })
	R("QualityOfLife", "Mail", "General", "MailRecipients.bnet")
	-- (2.1.84, the list redone: the last names written to; the game's own names for a letter while one is typed)
	R("QualityOfLife", "Mail", "General", "MailRecipients.recent")
	R("QualityOfLife", "Mail", "General", "MailRecipients.found")
	R("QualityOfLife", "Mail", "General", "MailRecipients.subject")
	R("QualityOfLife", "Reminders", "General", "Reminders.!enabled", { name = "Reminders" })
	R("QualityOfLife", "Reminders", "General", "Reminders.remind_mail")
	R("QualityOfLife", "Reminders", "General", "Reminders.remind_repair")
	R("QualityOfLife", "Reminders", "General", "Reminders.repairAt")
	R("QualityOfLife", "Reminders", "General", "Reminders.remind_trainer")
	R("QualityOfLife", "Reminders", "General", "Reminders.trainerClass")
	R("QualityOfLife", "Reminders", "General", "Reminders.trainerProfession")
	-- (2.1.105; the user: "move the section to be under Reminders in Quality of Life", then of Which Buffs: "should be
	-- placed somewhere in picture 1, to have all of it under 1 category") every reminder by the portrait, the Widgets
	-- module's (asleep with its switch while it is off): the bags, talents, buffs, weapon and tracking ones
	-- (2.1.105, the user: "select a gear slot and set a enchant that they want to have on that slot") Gear Enchants and
	-- Which Enchants after the weapon's; (2.1.114, the user's pick "on") Enchant Marks, the same picks on the character
	-- window's slots, between them
	-- (2.1.106; the user: "pick and choose which buffs they want to get notified not having") Buffs By Name after Which
	-- Buffs
	for _, key in ipairs({ "bags", "bagsAt", "talents", "buffs", "groupBuffs", "buffPicks", "buffNames", "wellfed",
		"weapon", "enchants", "enchantMarks", "enchantPicks" }) do
		R("QualityOfLife", "Reminders", "General", "Widgets." .. key)
	end
	R("QualityOfLife", "Reminders", "General", "Widgets.tracking")
	R("QualityOfLife", "Reminders", "General", "Widgets.trackPicks")
	R("QualityOfLife", "Reminders", "General", "Widgets.trackNames")
	R("QualityOfLife", "Reminders", "Look", "Reminders.glow")
	R("QualityOfLife", "Reminders", "Layout", "Reminders.place")
	R("QualityOfLife", "Reminders", "Layout", "Reminders.detached")
	R("QualityOfLife", "Reminders", "Behaviour", "Reminders.stayResting")
	R("QualityOfLife", "Reminders", "Behaviour", "Reminders.hold")
	R("QualityOfLife", "Restock", "General", "Restock.!enabled", { name = "Restock List And Shop" })
	R("QualityOfLife", "Restock", "General", "Restock.below")
	R("QualityOfLife", "Restock", "General", "Restock.shopPanel")
	R("QualityOfLife", "Restock", "General", "Restock.shopBelow")
	R("QualityOfLife", "Restock", "General", "Restock.#Restock List")
	R("QualityOfLife", "Vendor", "General", "UIModifications.qol_Vendor")
	R("QualityOfLife", "Vendor", "Behaviour", "Vendor.autoRepair")
	R("QualityOfLife", "Vendor", "Behaviour", "Vendor.guildRepair")
	R("QualityOfLife", "Vendor", "Behaviour", "Vendor.autoSell")
	R("QualityOfLife", "Vendor", "Behaviour", "Vendor.report")
	R("QualityOfLife", "Vendor", "General", "DemonGrimoires.!enabled", { name = "Demon Grimoires" })
	R("QualityOfLife", "Vendor", "Behaviour", "DemonGrimoires.merchant")
	R("QualityOfLife", "Vendor", "Behaviour", "DemonGrimoires.tooltip")
	-- (0.16.0: the widget column's users and three more portrait reminders,
	-- Modules/Widgets.lua; the column's lock is the Reminders module's)
	R("QualityOfLife", "Widgets", "General", "Widgets.!enabled", { name = "Widgets" })
	-- (2.1.105: the reminders by the portrait moved to the Reminders tab, above)
	for _, key in ipairs({ "loot", "corpse", "timed", "summon", "resurrect", "ready", "threat", "whisper", "pet", "auction",
		"craft", "cooldown", "questItem", "healer", "rare", "rareSound" }) do
		-- (0.19.4: the whisper row is raised by Chat's popup alone; 0.23.0: or the Minimal Chat View's whisper window)
		R("QualityOfLife", "Widgets", "General", "Widgets." .. key, key == "whisper"
			and { when = { any = { { key = "Chat.whisperPopup", value = true }, { key = "Chat.view", value = "minimal" } },
				line = "Needs Chat's Whisper Popup Window or the Minimal Chat View" } } or nil)
	end
	R("QualityOfLife", "Widgets", "Layout", "Reminders.widgetLock")
	R("QualityOfLife", "Widgets", "Layout", "Reminders.widgetMax")

	-- Gains (header: its module's switch)
	R("QualityOfLife", "Gains", "General", "Gains.!enabled", { name = "Gains" })
	R("QualityOfLife", "Gains", "General", "Gains.skills")
	R("QualityOfLife", "Gains", "General", "Gains.values")
	R("QualityOfLife", "Gains", "General", "Gains.items")
	R("QualityOfLife", "Gains", "General", "Gains.bought")
	R("QualityOfLife", "Gains", "General", "Gains.junk")
	-- (0.17.0) money, the other currencies and the names' quality colour
	R("QualityOfLife", "Gains", "General", "Gains.money")
	R("QualityOfLife", "Gains", "General", "Gains.currencies")
	-- (2.1.117; the user, 2026-12-08: "Old school only") reputation and experience: Oldschool's lines, asleep in
	-- Modern and Default (Gains' DRESS_ONLY: no such line there)
	local OLDSCHOOL_LINES = { key = "UIModifications.reskin", value = true, line = "Only with the Oldschool skin" }
	R("QualityOfLife", "Gains", "General", "Gains.reputation", { when = OLDSCHOOL_LINES })
	R("QualityOfLife", "Gains", "General", "Gains.experience", { when = OLDSCHOOL_LINES })
	-- (2.1.117; the brain, 2026-12-09: Oldschool's lines draw an item's name in its quality colour, as the concept
	-- paints it -- MelloUI_Oldschool/Modules/GainsPainted.lua -- so the switch is Modern's and Default's, dimmed there)
	R("QualityOfLife", "Gains", "Look", "Gains.qualityNames", { when = { key = "UIModifications.reskin", value = false,
		line = "Only without the Oldschool skin" } })
	R("QualityOfLife", "Gains", "Behaviour", "Gains.hold")

	-- (2.1.116, MelloUI_DungeonCall; the user, 2026-12-03: on by default, "a easy way to opt in and out of this
	-- feature": its switch here and its button on the Services bar) Dungeon Call (header: its module's switch)
	R("QualityOfLife", "Dungeon Call", "General", "DungeonCall.!enabled", { name = "Dungeon Call" })
	R("QualityOfLife", "Dungeon Call", "General", "DungeonCall.#Show A Call")
	R("QualityOfLife", "Dungeon Call", "Sound", "DungeonCall.sound")
	-- (2.1.117; the user, 2026-12-06: the Leatrix Plus helpers, "Split by kind")
	local DUELS_ON = { key = "Tweaks.blockDuels", value = true, line = "Only while Block Duels is on" }
	R("QualityOfLife", "Duels", "General", "Tweaks.blockDuels")
	R("QualityOfLife", "Duels", "Behaviour", "Tweaks.duelGuild", { when = DUELS_ON })
	R("QualityOfLife", "Duels", "Behaviour", "Tweaks.duelCommunities", { when = DUELS_ON })
	R("QualityOfLife", "Loot", "General", "Tweaks.fastLoot")
	-- (each setting's rows only where this client has its cvar: Tweaks' MelloUI.ScreenEffects.Has)
	local SE = MelloUI.ScreenEffects
	for _, e in ipairs(SE and SE.LIST or {}) do
		local switch = SE.Switch(e)
		if SE.Has(e.cvar) then
			R("QualityOfLife", "Screen Effects", "General", "Tweaks." .. switch)
			if not e.fixed then
				R("QualityOfLife", "Screen Effects", "General", "Tweaks." .. e.key,
					{ when = { key = "Tweaks." .. switch, value = true, line = "Only while its switch is on" } })
			end
		else
			L.unplaced["Tweaks." .. switch] = "this client has no " .. e.cvar .. " cvar: the switch would change nothing"
			if not e.fixed then
				L.unplaced["Tweaks." .. e.key] = "this client has no " .. e.cvar .. " cvar: the slider would move nothing"
			end
		end
	end
	R("QualityOfLife", "Game Popups", "General", "Tweaks.hideTalentAlert")
	R("QualityOfLife", "Game Popups", "General", "Tweaks.hideBagAlert")

	-- (2.1.20, the Animations page) every animation MelloUI plays: Reduce Motion first (it stops them all), then a tab
	-- for each place they play, a card per part. Each row's Play is its module's (an option's `play`, CONFIG.Play)
	R("Animations", "General", "General", "UIModifications.reduceMotion", { free = true })
	R("Animations", "General", "Behaviour", "UIModifications.fadeWindows")
	-- (0.20.0) Frame Effects, Heals: Heal Flight's switch, a made-up heal and every kind's landing, the look, the light
	R("Animations", "Frames", "General", "HealFlight.!enabled", { name = "Heal Effects", card = "Heal Effects" })
	R("Animations", "Frames", "General", "HealFlight.#Preview", { card = "Heal Effects" })
	R("Animations", "Frames", "General", "HealFlight.#Every Kind", { card = "Heal Effects" })
	R("Animations", "Frames", "General", "HealFlight.look", { card = "Heal Effects" })
	R("Animations", "Frames", "General", "HealFlight.flight", { card = "Heal Effects" })
	R("Animations", "Frames", "General", "HealFlight.hotTicks", { card = "Heal Effects" })
	-- (an-05, the user, 2026-10-30: "Yes, sketch first", then the picks) a buff landing on the group's frames
	R("Animations", "Frames", "General", "HealFlight.buffs", { card = "Heal Effects" })
	-- (the audit, 2026-10-12: gated as Route's minimap drawing is -- it does nothing without Heal Flight)
	R("Animations", "Frames", "General", "PersonalDisplay.healFrom", { card = "Heal Effects",
		when = { key = "HealFlight.!enabled", value = true, line = "Only with Heal Flight on" } })
	-- (0.20.0) Frame Effects, Cooldowns: its switch, every kind to see, whose (one look C13d: Your Own + Your Group's)
	R("Animations", "Frames", "General", "FrameEffects.!enabled", { name = "Cooldown Effects", card = "Cooldown Effects" })
	R("Animations", "Frames", "General", "FrameEffects.#Every Effect", { card = "Cooldown Effects" })
	R("Animations", "Frames", "General", "FrameEffects.whose", { card = "Cooldown Effects" })
	-- (0.25.0 / 1.2.0) the Personal Display's moments (its switch on Unit & Group Frames > Personal)
	-- (2.1.76; the user's pick B of group_moment_sketch: a fellow MelloUI player joining your group. An easter egg --
	-- the user: "i dont want people to know what it is until they join a group with another melloui user": its row
	-- is laid only once the moment has played for this player, Core/GroupMoment.lua's `revealed`)
	R("Animations", "Frames", "General", "GroupMoment.moment", { card = "MelloUI Players", reveal = "GroupMoment.revealed" })
	R("Animations", "Frames", "General", "PersonalDisplay.castMotion", { card = "Personal Display" })
	R("Animations", "Frames", "General", "PersonalDisplay.chunk", { card = "Personal Display" })
	R("Animations", "Frames", "General", "PersonalDisplay.lead", { card = "Personal Display" })
	R("Animations", "Frames", "General", "PersonalDisplay.heavy", { card = "Personal Display" })
	R("Animations", "Frames", "General", "PersonalDisplay.spend", { card = "Personal Display" })
	R("Animations", "Frames", "General", "PersonalDisplay.gain", { card = "Personal Display" })
	R("Animations", "Frames", "General", "PersonalDisplay.avoid", { card = "Personal Display" })
	R("Animations", "Frames", "General", "PersonalDisplay.settle", { card = "Personal Display" })
	-- (0.25.0, the user's "yes build it" to the Nameplate Impact page: the target's plate answers the fight)
	R("Animations", "Nameplates", "General", "PlateImpact.!enabled", { name = "Impact Effects" })
	R("Animations", "Nameplates", "Behaviour", "PlateImpact.flash")
	R("Animations", "Nameplates", "Behaviour", "PlateImpact.chunk")
	R("Animations", "Nameplates", "Behaviour", "PlateImpact.crit")
	R("Animations", "Nameplates", "Behaviour", "PlateImpact.kill")
	R("Animations", "Nameplates", "Behaviour", "PlateImpact.evade")
	R("Animations", "Nameplates", "Behaviour", "PlateImpact.cast")
	R("Animations", "Nameplates", "Behaviour", "PlateImpact.targetFrame", { gate = UF_AREA })
	R("Animations", "Bars & Windows", "Look", "ActionButtons.readyFlash", { gate = AB_AREA, card = "Action Bars" })
	R("Animations", "Bars & Windows", "Look", "Tweaks.levelUp", { card = "XP Bar" })
	-- (0.21.3 / 0.22.1, the animations: an item looted flies into its slot, items glide to their new slots, the money
	-- rolls, the bags full shake their Empty slot)
	R("Animations", "Bars & Windows", "Behaviour", "BagWindow.lootFlight", { free = true, card = "Bag Window" })
	R("Animations", "Bars & Windows", "Behaviour", "BagWindow.itemsGlide", { free = true, card = "Bag Window" })
	R("Animations", "Bars & Windows", "Behaviour", "BagWindow.moneyRoll", { free = true, card = "Bag Window" })
	R("Animations", "Bars & Windows", "Behaviour", "BagWindow.fullWarning", { free = true, card = "Bag Window" })
	R("Animations", "Bars & Windows", "Look", "QuestTracker.progressMotion", { card = "Quest Tracker", when = OWN_LINES })
	-- (2.1.52, the user's picks "C, A, A" to the Quest Moments sketch: the game's yellow quest lines played as moments)
	R("Animations", "Bars & Windows", "Look", "QuestMoments.!enabled", { name = "Quest Moments", card = "Quest Moments" })
	R("Animations", "Bars & Windows", "Look", "QuestMoments.progress", { card = "Quest Moments" })
	R("Animations", "Bars & Windows", "Look", "QuestMoments.objective", { card = "Quest Moments" })
	R("Animations", "Bars & Windows", "Look", "QuestMoments.quest", { card = "Quest Moments" })
	R("Animations", "Bars & Windows", "Look", "QuestMoments.accepted", { card = "Quest Moments" })   -- (2.1.117)
	-- (2.1.55; the user, 2026-11-16: the role picker above the character, "A, but make it animated", the pick "B, 4, B")
	R("Animations", "Bars & Windows", "Look", "RolePicker.motion", { card = "Role Picker" })
	R("Animations", "Bars & Windows", "Look", "DungeonCall.motion", { card = "Dungeon Call" })   -- (2.1.116: the call's arrival)
	R("Animations", "Bars & Windows", "Look", "Book.pageTurn", { card = "Book" })   -- (2.1.116: the book's page turn)
	-- (2.1.117: the NPC talk scroll unrolls, rolls for each page, seals a quest)
	R("Animations", "Bars & Windows", "Look", "TalkScroll.motion", { card = "NPC Talk Scroll", gate = "UIModifications.TalkScroll" })
	R("Animations", "Bars & Windows", "Look", "Services.trayDrawer", { card = "Services Bar" })   -- (0.22.1: the trays slide out)
	R("Animations", "Travel", "General", "Route.drawIn")
	R("Animations", "Travel", "General", "Route.markerWisp")
	R("Animations", "Travel", "General", "Route.arriveLight")
	R("Animations", "Travel", "General", "Map.waves")   -- (2.1.98: the painted map's waves)
	R("Animations", "Travel", "General", "Map.fogMotion")   -- (2.1.107: the map fog's drift and its blowing away)
	R("Animations", "Travel", "General", "Map.cloudMotion")   -- (2.1.108: the map clouds' drift)

	-- Voice Over (header: its module's switch)
	R("VoiceOver", "Reading", "General", "VoiceOver.gossip")
	R("VoiceOver", "Reading", "General", "VoiceOver.questDetail")
	-- (one switch for the objectives after an offer and after the Read
	-- button, only the voice pack's recorded line: 0.15.0, 2026-09-29)
	R("VoiceOver", "Reading", "General", "VoiceOver.recordedObjectives")
	R("VoiceOver", "Reading", "General", "VoiceOver.questProgress")
	R("VoiceOver", "Reading", "General", "VoiceOver.questComplete")
	R("VoiceOver", "Reading", "General", "VoiceOver.questLog")
	-- (the item text window's pages: books, letters, plaques; 0.15.0)
	R("VoiceOver", "Reading", "General", "VoiceOver.readBooks")
	R("VoiceOver", "Reading", "Behaviour", "VoiceOver.queueLines")
	R("VoiceOver", "Reading", "Behaviour", "VoiceOver.stopOnClose")
	R("VoiceOver", "Reading", "Behaviour", "VoiceOver.stopOnMove")
	-- (text-to-speech only: a recorded line keeps its own voice, pace and
	-- volume, so these sleep while no line is read by text-to-speech: Read
	-- Unvoiced Lines off with Use Voice Packs on (0.19.4: with the packs off
	-- every line is text-to-speech); the race pitch and speed profiles are
	-- gone, user 2026-09-29)
	local TTS = { when = { any = { { key = "VoiceOver.speakUnrecorded", value = true },
		{ key = "VoiceOver.soundPacks", value = false } },
		line = "Only for text-to-speech (Read Unvoiced Lines on, or Use Voice Packs off)" } }
	R("VoiceOver", "Voices", "Text-to-Speech", "VoiceOver.maleVoice", TTS)
	R("VoiceOver", "Voices", "Text-to-Speech", "VoiceOver.femaleVoice", TTS)
	R("VoiceOver", "Voices", "Text-to-Speech", "VoiceOver.rate", TTS)
	R("VoiceOver", "Voices", "Text-to-Speech", "VoiceOver.volume", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_human", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_elf", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_dwarf", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_gnome", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_orc", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_troll", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_tauren", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_undead", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_goblin", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_ogre", TTS)
	R("VoiceOver", "Voices", "Advanced", "VoiceOver.voice_monster", TTS)
	R("VoiceOver", "Sound Packs", "General", "VoiceOver.soundPacks")
	R("VoiceOver", "Sound Packs", "General", "VoiceOver.speakUnrecorded")
	R("VoiceOver", "Sound Packs", "General", "VoiceOver.preferRecordings")
	-- (stage H, the plain pages' audit: Record Dialog Lines, the voice work's recorder, is no player choice)
	L.unplaced["VoiceOver.collectLines"] = "the voice work's recorder, off for players: not a setting to offer"
	R("VoiceOver", "Sound Packs", "Sound", "VoiceOver.soundChannel")
	-- (0.16.0: the widget in MelloUI's widget column; its lock is the
	-- column's, a link row, and its size is Edit Layout's wheel)
	R("VoiceOver", "Widget", "General", "VoiceOver.overlay")
	R("VoiceOver", "Widget", "General", "VoiceOver.overlayPortrait")
	R("VoiceOver", "Widget", "General", "VoiceOver.overlaySubtitles")
	R("VoiceOver", "Widget", "General", "VoiceOver.overlayCompact")

	-- Custom Sounds (header: its module's switch)
	R("CustomSounds", "Sounds", "General", "CustomSounds.clicks")
	R("CustomSounds", "Sounds", "General", "CustomSounds.windows")
	R("CustomSounds", "Sounds", "General", "CustomSounds.inventory")
	R("CustomSounds", "Sounds", "General", "CustomSounds.equipment")
	R("CustomSounds", "Sounds", "General", "CustomSounds.vendor")
	R("CustomSounds", "Sounds", "General", "CustomSounds.social")
	R("CustomSounds", "Sounds", "General", "CustomSounds.groupFinder")
	R("CustomSounds", "Sounds", "General", "CustomSounds.crafting")
	R("CustomSounds", "Sounds", "General", "CustomSounds.quests")
	R("CustomSounds", "Sounds", "General", "CustomSounds.errors")
	R("CustomSounds", "Sounds", "General", "CustomSounds.targets")
	R("CustomSounds", "Sounds", "General", "CustomSounds.levelUp")
	R("CustomSounds", "Sounds", "General", "CustomSounds.loot")
	R("CustomSounds", "Sounds", "General", "CustomSounds.spells")
	R("CustomSounds", "Sounds", "General", "CustomSounds.map")
	R("CustomSounds", "Sounds", "General", "CustomSounds.scrollWheel")
	R("CustomSounds", "Sounds", "General", "CustomSounds.hover")
	R("CustomSounds", "Sounds", "Sound", "CustomSounds.channel")
	-- (2.1.45, Your Sounds: the custom_sounds sketch's tab) every sound's pick, in its group's card
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.yours", { card = "Your Sounds" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_UI_Click_Light", { card = "Clicks and windows" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_UI_Click_Heavy", { card = "Clicks and windows" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_UI_Cancel", { card = "Clicks and windows" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Scroll_Parchment", { card = "Clicks and windows" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Page_Turn", { card = "Clicks and windows" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_UI_Hover", { card = "Clicks and windows" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Scroll_Wheel", { card = "Clicks and windows" })
	-- (2.1.54: what a window and the bags do, each a row of its own -- Yours.ACTIONS)
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_window_open", { card = "Windows and bags" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_window_close", { card = "Windows and bags" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_window_tab", { card = "Windows and bags" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_bags_open", { card = "Windows and bags" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_bags_close", { card = "Windows and bags" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Inventory_Pickup", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Inventory_Move", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Inventory_Drop", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Rare_Item_Interaction", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Equip_Armor", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Unequip_Armor", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Equip_Weapon", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Equip_Accessory", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Craft_Item", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Vendor_Buy", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Vendor_Sell", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Loot_Coins", { card = "Items" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Social_GroupInvite", { card = "Groups and quests" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Social_Whisper", { card = "Groups and quests" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_DungeonFinder_Queue", { card = "Groups and quests" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_DungeonFinder_QueueDropped", { card = "Groups and quests" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_DungeonFinder_Ready", { card = "Groups and quests" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_UI_Success", { card = "Groups and quests" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_UI_Error", { card = "Groups and quests" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_UI_TargetSelect", { card = "Character and world" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Character_LevelUp", { card = "Character and world" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_SpellIcon_Drag", { card = "Character and world" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_SpellIcon_Place", { card = "Character and world" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_Map_Ping", { card = "Character and world" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_check_on", { card = "MelloUI's own" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_check_off", { card = "MelloUI's own" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_tab", { card = "MelloUI's own" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_page", { card = "MelloUI's own" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_notice_track", { card = "MelloUI's own" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_notice_arrive", { card = "MelloUI's own" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_notice_learn", { card = "MelloUI's own" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_notice_fail", { card = "MelloUI's own" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_rare", { card = "MelloUI's alerts" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_marker", { card = "MelloUI's alerts" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_waypoint_set", { card = "MelloUI's alerts" })
	R("CustomSounds", "Your Sounds", "Sound", "CustomSounds.pick_waypoint_clear", { card = "MelloUI's alerts" })
	R("CustomSounds", "Preview", "Sound", { prefix = "CustomSounds.#" })   -- (the Play buttons, in the module's order)

	-- (one look, Q5 -- ugf-audit.md section 14, bars-audit.md: the user's yes) each frame's and bar's Fade is found on
	-- its own element's page; (1.2.4, the configurator audit) its one place is the Fader page, a Link row here at the
	-- element's end
	local function Fade(page, tab, key, label)
		Link(page, tab, "Behaviour", "Fader." .. (key == "petToo" and key or "show_" .. key), label or "Fade", OWNED[key])
	end
	for _, key in ipairs({ "player", "target", "focus", "party", "raid", "personal" }) do
		Fade("UnitGroupFrames", key .. ":element", key)
	end
	Fade("Buffs", BUFFS, "buffs")   -- (2.1.30: your buffs' own page)
	Fade("UnitGroupFrames", "pet:element", "petToo", "Fades With The Player")
	Fade("ActionBars", "actionbars:element", "bar1", "Fade: Main Action Bar")
	Fade("ActionBars", "menubags:micro", "micro")
	Fade("ActionBars", "menubags:bags", "bags")
	Fade("ActionBars", "xprep:element", "xp")
	Fade("QualityOfLife", "Reminders", "reminders")
	Fade("QualityOfLife", "Widgets", "widgets")
	Fade("QualityOfLife", "FPS / Latency", "stats")
	Fade("Minimap", "minimap:element", "minimap")
	Fade("QuestTracker", "Quest Tracker", "tracker")
	Fade("Chat", "Chat Frame", "chat")

	-- the link rows: a setting whose one place is another page (the global
	-- look on Look; the map's width on Minimap; the quest log's skin on
	-- Windows), named on each page it reaches
	Link("Windows", "Windows", "Look", { ["*"] = "UIModifications.shade_windows", BackpackPanel = "UIModifications.shade_bags" }, "UI Shade")
	Link("Windows", "Windows", "Look", { CharacterPanel = "UIModifications.parchment_character", DialogPanel = "UIModifications.parchment_dialog", ColorPickerPanel = "UIModifications.parchment_dialog", ReadyPanel = "UIModifications.parchment_dialog", StackSplitPanel = "UIModifications.parchment_dialog" }, "Parchment")
	Link("Windows", "Windows", "Look", "UIModifications.buttonBorder", "Button Border")
	-- (one look Q7: the one Health Colour on every frame's Health bar)
	-- (1.2.4: Party's are the portraits, no Health bar part of their own: the frame's tab)
	for _, tab in ipairs({ "player:health", "target:health", "focus:health", "party:element", "raid:health" }) do
		Link("UnitGroupFrames", tab, "Look", "BarTextures.healthColor", "Health Bar Colour")
	end
	Link("Windows", "Windows", "Look", "UIModifications.sideTabBorder", "Side Tab Border")
	Link("Windows", "Windows", "Look", "UIModifications.roundBorder", "Round Border")
	-- (0.21.0, the settings audit, the user's picks: the windows' own frame and title too)
	Link("Windows", "Windows", "Look", "UIModifications.windowBorder", "Window Border")
	Link("Windows", "Windows", "Look", "UIModifications.windowTitle", "Window Title")
	Link("VoiceOver", "Widget", "Layout", "Reminders.widgetLock", "Lock The Widgets")
	Link("QualityOfLife", "Widgets", "General", "Meter.summary", "Fight Summary")
	-- (0.17.0: the fades moved to the Fader; 1.2.4, the configurator audit: Tabs Only On Mouseover is the chat's own,
	-- on its page, linked from the Fader's chat row)
	R("Chat", "Chat Frame", "Behaviour", "Chat.tabsOnMouseover", { when = GAME_TABS })
	Link("Fader", "Chat, Map & More", "General", "Chat.tabsOnMouseover", "Chat: Tabs Only On Mouseover",
		{ when = GAME_TABS })
	-- (0.16.0: the merged settings, from where their members were)
	Link("Chat", "Messages", "Text", "UIModifications.nameFormat", "Names")
	Link("Chat", "Messages", "Text", "UIModifications.classNames", "Class Coloured Names")
	Link("QualityOfLife", "Tooltip", "Text", "UIModifications.classNames", "Class Coloured Names")
	Link("QualityOfLife", "Notices", "Text", "Tweaks.textShade", "Text Shade")
	Link("Route", "Arrow & Marker", "Text", "Tweaks.textShade", "Text Shade")
	-- (the user, 2026-10-16: Text Shade the one switch of every shade behind text -- the nameplates' Name Shade and
	-- the chat's Shade Behind Tags and Links went into it; the unit frames' name bands follow it)
	Link("Nameplates", "enemies:name", "Look", "Tweaks.textShade", "Text Shade")
	Link("Chat", "Messages", "Text", "Tweaks.textShade", "Text Shade")
	Link("UnitGroupFrames", "player:name", "Text", "Tweaks.textShade", "Text Shade")
	Link("Route", "Route", "General", "Tweaks.noticeOnScreen", "On-screen Notices")
	Link("Route", "Route", "Sound", "Tweaks.noticeSounds", "Notice Sounds")
	-- (0.19.4, the options audit: the name band keeps its own strength; the UI Shade reaches the plates on Whole plate only)
	-- (one-look D6: Whole plate is the Nameplate Kit's, so these two links need the kit too)
	-- (0.19.8, rule 9: the unit frames, the cast bars and the personal display have borders of their own now)
	-- (0.21.0, the user's picks: the level orb beside the portrait ring; the Personal Display's hold on the cast bar
	-- where the cast bar is set)
	-- (the Group Frames wear the Raid Frames pick's skin, border and bar texture)
	-- (the Swing Badge makes the Swing Timers step aside)
	Link("ActionBars", "swing:element", "General", "PersonalDisplay.swing", "Swing Badge (Personal Display)",
		{ when = { key = "PersonalDisplay.!enabled", value = true, line = "Only with the Personal Display on" } })
	-- (0.19.4: the aura border is worn by MelloUI's own rows only)
	Link("Nameplates", "enemies:health", "Look", "BarTextures.healthColor", "Health Bar Colour")
	Link("Nameplates", "enemies:name", "Text", "UIModifications.nameFormat", "Names")
	Link("Nameplates", "enemies:debuffs", "Text", "Auras.textFont", "Numbers Font")
	Link("Minimap", "minimap:element", "Look", "UIModifications.shade_minimap", "UI Shade")

	-- (the swing bars wear the cast bar's Bar Texture)
	Link("ActionBars", "swing:element", "Look", "BarTextures.castbarsTexture", "Bar Texture (Cast Bar)")
	-- (2.1.42; the user: "Yes, add the links") the swing badge's ring, where its other settings are: the Personal
	-- Display's badge part and the nameplate's (its size); the rows themselves on Bars > Swing Timers
	for _, at in ipairs({ { "UnitGroupFrames", "personal:swing" }, { "Nameplates", "enemies:swing" } }) do
		Link(at[1], at[2], "Look", "SwingTimers.ringWidth", "Swing Ring Width")
		Link(at[1], at[2], "Look", "SwingTimers.ringColour", "Swing Ring Colour")
	end
	Link("Chat", "Chat Frame", "Look", "UIModifications.shade_chat", "UI Shade")
	Link("Chat", "Chat Frame", "Text", "Fonts.scaleChat", "Chat Size")
	Link("Chat", "Whispers", "Look", "UIModifications.parchment_whisper", "Parchment",
		{ when = { key = "Chat.whisperPopup", value = true, line = "Only with the Whisper Popup Window" } })
	Link("QualityOfLife", "Tooltip", "Look", "UIModifications.barBorder", "Progress Bar Border", { when = HEALTH_BAR })
	Link("QualityOfLife", "Combat Text", "Text", "Fonts.style", "Font")
	-- (one look: the Quest Tracker's paper on its own page; the Parchment tab keeps it in its list, the user's
	-- 0.19.1 "any Parchment Enable/Disable into the Parchment tab")
	Link("Oldschool", "Parchment", "Look", "UIModifications.parchment_questTracker", "Parchment: Quest Tracker")
	-- (one look, 2026-10-15: the chat's paper on the Chat page the same way)
	Link("Oldschool", "Parchment", "Look", "UIModifications.parchment_chat", "Parchment: Chat", { when = CHAT_PAPER })
	-- (1.2.4: the damage meter's paper on its own page the same way)
	Link("Oldschool", "Parchment", "Look", "UIModifications.parchment_meter", "Parchment: Damage Meter")
	Link("QuestTracker", "Quest Tracker", "Look", "UIModifications.shade_tracker", "UI Shade")
	Link("QuestTracker", "Quest Tracker", "Text", "Fonts.style", "Font")
	Link("QuestTracker", "Quest Tracker", "Layout", "MinimapPanel.width", "Map Width")
	Link("QuestTracker", "Objective Tracker", "Look", "UIModifications.parchment_tracker", "Parchment", { when = GAME_TRACKER })
	Link("QuestTracker", "Objective Tracker", "Look", "UIModifications.shade_tracker", "UI Shade")
	Link("QuestList", "List", "Look", "UIModifications.QuestLogPanel", "Painted Skin (Quest Log)")
	-- (0.19.1, the user 2026-10-04: the borders on Oldschool > Borders, the text sizes and fonts on Look > Fonts, named
	-- where they were; 2.1.85: Oldschool > Borders' link to the Minimap's Square Border gone, the user's word)
	Link("Chat", "Chat Frame", "Text", "Fonts.fontChatText", "Chat Font")
	Link("Chat", "Chat Frame", "Text", "Fonts.scaleChatParchment", "Chat On Parchment Size")
	-- (the Bars audit's point 2: the timers' style on Look > Icons, linked from both of its places)
	Link("ActionBars", "actionbars:cooldown", "Text", "CooldownText.fontRatio", "Timer Text Size")
	Link("Nameplates", "enemies:auras", "Text", "CooldownText.fontRatio", "Timer Text Size")
	-- (one look, 2026-10-15: no Swing Timer Border link here -- the swing timers' Round rim wears no painted frame,
	-- the user's decision 8; the row on Oldschool > Borders stays until stage E's option table)
	Link("QuestTracker", "Quest Tracker", "Text", "QuestTracker.textSize", "Text Size")
	Link("QuestTracker", "Quest Tracker", "Text", "QuestTracker.headerSize", "Header Size")
	Link("QualityOfLife", "Combat Text", "Text", "Fonts.fontDamage", "Game Numbers Font")
end
