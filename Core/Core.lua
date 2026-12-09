--------------------------------------------------------------------------------
-- MelloUI - Core
--
-- Module registry, saved variables and lifecycle.
--
-- A module is a plain table registered through MelloUI:RegisterModule(name, tbl).
-- Supported fields:
--   title            display name shown in the config panel
--   desc             tooltip / description text
--   defaults         table of default settings for the module
--   enabledByDefault boolean (default true)
--   options          declarative list used by Core/Config.lua to build controls
--   OnAddonLoaded(db) called at ADDON_LOADED (only if the module is enabled)
--   OnInit(db)       called once after saved variables are available
--   OnEnable(db)     called when the module is switched on (and at login if enabled)
--   OnDisable(db)    called when the module is switched off
--   applyWhenDisabled  true: OnDisable is called at start-up too when the
--                    module is off, for a module that drives others
--   OnSettingChanged(key, value, db)  called when one of its options changes
--   hidden           true: not listed in the configurator (driven by another
--                    module: the kit panels by Painted UI); /mello list shows it.
--                    Declared by a module itself (onelook stage D4: Action
--                    Bars): always on, no switch of its own (each of its rows
--                    switches one thing); profiles and Everything Off leave
--                    its flag alone
--   slash            a short word /mello finds the module by besides its key
--                    and title (0.17.1: "swing" for Swing Timers: /mello swing log)
--   play             (2.1.20) a word: the Play beside its switch row plays
--                    `module.Plays[word]` (an option's own `play` the same
--                    way; Preview:Once in Core/Preview.lua): a function that
--                    shows its animation once and returns true when it played
--                    (else it said why), and how long it lasts
--   important        true: the configurator's tile keeps a gold border, a glowing
--                    icon and an IMPORTANT badge (the UI Modifications entry)
--   keep             the settings that are this player's own, not choices
--                    (learned flight points, a borrowed game setting, a
--                    one-time flag): exact keys, or Lua patterns starting
--                    with ^. Profiles and share strings leave them out and
--                    loading one never touches them (IsPersonalKey below)
--   options entries may carry `module = "<name>"` (the option belongs to that
--   module: built against its settings) or be `{ type = "include", module = }`
--   (that module's whole option list laid out in place); a toggle with
--   `important = true` is drawn gold with an IMPORTANT hint; every entry
--   with a control (toggle, slider, dropdown, button, any kind) names the
--   update it came with, `new = "<version>"`: its New tag while that update
--   runs (MelloUI:IsNew below; the user's rule of 2026-09-26)
-- The registry's own fields (audit, 2026-09-24, rank 4: one place that says
-- what a module is, for the configurator and UI Modifications). All
-- optional, kept on the module as given. UI Modifications builds its rows and
-- the switches' defaults from `window` and `tweak` (UIModifications.lua's
-- header); the configurator reads `icon` and `flavour` (its tiles) and `group`
-- and `navOrder` (its side list); `area` and the window's `addon` and
-- `firstOpen` are facts nothing reads yet. (The game windows Edit Layout
-- moves are no registry field: Core/EditLayoutWindows.lua's one list, since
-- onelook D2; the window's `frames` and `plainGrab = true`, which named them,
-- are gone. 1.2.4: `role`, which the old installer's setups read, is gone
-- too; the installer asks skin first.)
--   icon             texture path (or file id) of its tile
--   flavour          one line under its title
--   group            the side-list group its entry sits in: "The look",
--                    "Quests and travel", "Chat and sound" or "Frames and
--                    bars" (Home and Profiles are the configurator's own
--                    pages). A module shown in the configurator is a page
--                    entry; a hidden one a shortcut to its qol_ switch on UI
--                    Modifications' tabs. No group: no entry (a folded
--                    feature is found on UI Modifications' tabs only)
--   navOrder         a number: its place in that group, 1 first; entries
--                    without one come after, in the order they registered
--   new              a brand-new module or page: the update it came with
--                    ("<version>"), its side-list entry and page title tagged
--                    New while that update runs (its options carry their own)
--   window           a window (or HUD part) the reskin dresses: { label, desc,
--                    tab = "Windows" | "HUD", order = n (rows with one lead
--                    their tab, lowest first), addon =
--                    "Blizzard_..." (loaded on demand),
--                    firstOpen = true (dressed on its first show),
--                    include = true | { keys } (its own options laid out
--                    under its row, indented and live only while it is on;
--                    { keys }: only those, in that order) }
--   tweak            a feature folded under UI Modifications: { label, desc,
--                    order = n (as window's), off = true (off until switched
--                    on), always = true (no switch: its rows each switch one
--                    thing) }
--   area             an own window's look switch: { key = "questTracker",
--                    follows = nil | "<module whose switch it follows>" };
--                    without `follows` it may be always on (Kit.Areas'
--                    `always`: the Quest Tracker's and the Quest List's since
--                    onelook stage C)
-- One of the wrong type goes to the error handler and is left off the
-- module; the module itself still registers.
-- MelloUI:ModulesInOrder() lists the modules in the order they registered.
--------------------------------------------------------------------------------

local ADDON_NAME, ns = ...

local MelloUI = CreateFrame("Frame")

-- What MelloUI keeps about the game's frames and regions it dresses: beside
-- them in weak-keyed tables by name (MelloUI.Kept.repOf[button]), never on
-- them (hard rule 1: no key written on a game frame or table; 0.19.8). Made
-- here, in the first file, so every file reads the same tables whatever
-- loads after it; the kit names them too (Modules/Kit.lua: MelloUI.Kept.repOf is
-- MelloUI.Kept.repOf). A name read the first time is made then.
MelloUI.Kept = setmetatable({}, { __index = function(kept, name)
	local t = setmetatable({}, { __mode = "k" })
	rawset(kept, name, t)
	return t
end })
ns.MelloUI = MelloUI
_G.MelloUI = MelloUI

MelloUI.name = ADDON_NAME
MelloUI.version = C_AddOns and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "dev"
MelloUI.modules = {}
-- (1.2.4; the user, 2026-10-27: this build tested on the retail client until WoW Forever launches -- "fix this here")
-- the client by its interface number: WoW Forever's 1.x (16001), retail's 10 and up (120105). The one test every
-- retail guard reads (its art, its frames' templates, its secrets); on WoW Forever false and nothing changes
do
	local ok, _, _, _, interface = pcall(GetBuildInfo)
	MelloUI.Retail = ok and type(interface) == "number" and interface >= 20000 or false
end

--------------------------------------------------------------------------------
-- New tags (the user's rule, 2026-09-26: "every new Dropdown menu, every new
-- slider, every new checkbox etc needs to get a "New" tag ... every next
-- update, the old "New" tags are being removed and reapplied to the new
-- stuff"). An option names the update it came with -- `new` on its schema
-- entry, the same in a hand-built row's options (WINDOW-RULES 6) -- and its
-- tag shows only while that update is the one running, so the next update
-- hides it by itself. The release check (Tools/lint/check_new_tags.py) fails
-- on a new option without one and takes the old ones out of the files.
--   MelloUI:IsNew(v) -> true while `v` names the running update ("0.14" is
--       0.14.0; a test build's "0.14.0-rc5" or "0.14.0 RC5" runs 0.14.0, a
--       "dev" build none); false for nil or anything else
--------------------------------------------------------------------------------

do
	local seen = {}   -- [a version as written] = its three numbers, or false
	local function ThreeNumbers(v)
		if type(v) ~= "string" then
			return nil
		end
		local known = seen[v]
		if known == nil then
			local a, b, c = v:match("^%s*[vV]?(%d+)%.(%d+)%.?(%d*)")
			known = a and string.format("%d.%d.%d", tonumber(a), tonumber(b), tonumber(c) or 0) or false
			seen[v] = known
		end
		return known or nil
	end
	function MelloUI:IsNew(v)
		if v == nil then
			return false
		end
		local running = ThreeNumbers(self.version)
		return running ~= nil and ThreeNumbers(v) == running
	end
end

--------------------------------------------------------------------------------
-- The palette (user, 2026-09-23: "a Color Palette that i would like us to hold
-- as a rule in this UI"; the hex of each is the colour of its swatch -- "match
-- the hex code with the actual color" -- not the label written under it).
-- Every colour MelloUI draws itself -- fills, lines, text, selection, hover --
-- comes from here; the painted kit art is tuned to sit with it. { r, g, b } in
-- 0..1. Contrast on mainWindow: text 8.0:1, selectedTrim 5.1:1, mutedText
-- 3.2:1 (large or bold labels only, never small body text).
--   mainWindow    #1F1B16  a window's ground
--   innerPanel    #11100D  a panel sunk into the window (lists, insets)
--   raisedPanel   #2E1F14  a panel standing out of it (cards, plates)
--   border        #3D342A  rules and plain borders
--   trim          #8D642F  ornamental trim
--   text          #C6AF85  body text
--   mutedText     #7F6846  secondary text: labels, hints
--   selectedTab   #4E1812  the selected tab or row
--   selectedTrim  #AE8546  the selected tab's trim, gold highlights, headings
--   hover         #5A3C24  what the pointer is over
-- Those are Ember's, the palette MelloUI shipped with (the default until
-- 0.25.0). Gilded Slate (0.25.0, the user 2026-10-19: "i want the Default
-- Modern to only have this as its Color Palette") is the modern look's one
-- palette: slate panels, gilded trim. The others are the painted reskin's
-- (MelloUI_Oldschool): chosen and used only while it dresses
-- (MelloUI:PaintedPalettes); their pickers show only then. Six
-- more came with 0.14.0 (user, 2026-09-26: "Obsidian, Royal Azure and Fel
-- Ember, each with a Vibrant version"; their colours from
-- MelloUI-BuildData/palette/additions_0.14.0/palettes_0.14.0.json, the same
-- values as Tools/palettes.json, which the art tools read):
--   MelloUI.Palettes      { [id] = { id, name, blurb, roles = { [role] =
--                         { r, g, b, hex = "RRGGBB" } } }, order = { ids } }
--                         ids: ember, emberVibrant (0.19.1), obsidian,
--                         obsidianVibrant, royalAzure, royalAzureVibrant,
--                         felEmber, felEmberVibrant
--   MelloUI.Palette       THE palette in use: one palette's roles table, so
--                         a switch always puts another table there (read it
--                         when painting, never hold it from load)
--   MelloUI:PaletteId()   the id of the palette in use ("ember" for any
--                         table that is none of these)
--   MelloUI:KnownPalette(id) -> id   a palette id as the setting is read:
--                         one of the registry's, any other value (nil, "order",
--                         a number, an unknown name) "ember". The one rule for
--                         it: the switch below, the kit's folders, UI
--                         Modifications' Kit Colours, the widgets and the
--                         installer ask here
--   MelloUI:SetPalette(id) (below, with the settings) the setting
--                         UIModifications.palette; nil or unknown: ember
--   MelloUI:PaintedPalettes() -> true while the painted reskin's palettes
--                         apply: MelloUI_Oldschool there (not refused), UI
--                         Modifications on, its reskin switch on. Otherwise
--                         the palette in use is Gilded Slate, whatever the
--                         setting holds (kept for the reskin)
--   a palette entry's `modern` (Gilded Slate): the modern look's own, never
--                         one of the reskin's choices; its `looks`
--                         "original": the kit's uncoloured art (Media\Kit)
--   MelloUI.Meaning       the few FIXED meaning colours, the same under every
--                         palette (a 0.14.0 build decision, like the game's
--                         own can't-use red): cannotUse, #4E1812, what the
--                         player cannot use or learn (the merchant's and
--                         trade's red cards, the trainer's unlearnable rows);
--                         threatClose (amber) and threatAggro (red), the
--                         threat line's and the Threat widget's (0.16.0,
--                         Core/Threat.lua); bagFamily, a special bag's
--                         slot rims by its bag type (0.16.0); routeTrail
--                         and routeBeam, Route's red on the map and in the
--                         world (0.16.0). Read when drawing.
-- Every palette passes the palette's hard rules: text on mainWindow 8:1 or
-- more, text on hover 4.65:1 or more (Ember's 4.69 is the lowest), so muted
-- text never sits on hover.
--------------------------------------------------------------------------------
local function Hex(hex)
	return { tonumber(hex:sub(2, 3), 16) / 255, tonumber(hex:sub(4, 5), 16) / 255, tonumber(hex:sub(6, 7), 16) / 255, hex = hex:sub(2) }
end
MelloUI.Palettes = { order = {} }
do
	-- each palette's ten swatches in this order
	local ROLES = { "mainWindow", "innerPanel", "raisedPanel", "border", "trim", "text", "mutedText", "selectedTab",
		"selectedTrim", "hover" }
	-- `looks` (0.19.1): "ember" for a palette with Ember's two kit looks (Warm iron, Bronze) rather than one kit of
	-- its own (Modules/Kit.lua: Kit:LookFolder; Tools/palettes.json, the same field)
	local function Add(id, name, blurb, hexes, looks, modern)
		local roles = {}
		for i = 1, #ROLES do
			roles[ROLES[i]] = Hex(hexes[i])
		end
		local palettes = MelloUI.Palettes
		palettes[id] = { id = id, name = name, blurb = blurb, roles = roles, looks = looks, modern = modern }
		palettes.order[#palettes.order + 1] = id
	end
	--   id, name, blurb, { mainWindow, innerPanel, raisedPanel, border, trim, text, mutedText, selectedTab, selectedTrim, hover }
	-- (0.25.0) the modern look's own: text 12.6:1 on the window, 8.8:1 on hover; gold 9.3:1 on the inner panel
	-- (docs/plans/icons-and-palette.md, its artifact the user picked)
	Add("gildedSlate", "Gilded Slate", "MelloUI's modern look: slate panels, gilded trim, warm off-white text.",
		{ "#1D2026", "#14161A", "#272B33", "#383D47", "#A8873A", "#E8E2D3", "#A39C8C", "#4A3A17", "#E0B53A", "#353A45" },
		"original", true)
	Add("ember", "Ember", "MelloUI's first palette: warm dark brown, bronze-gold trim, a deep red for the selection.",
		{ "#1F1B16", "#11100D", "#2E1F14", "#3D342A", "#8D642F", "#C6AF85", "#7F6846", "#4E1812", "#AE8546", "#5A3C24" })
	-- (0.19.1, user 2026-10-04: "a more Vivid and Vibrant Variation of the Ember Profile, both Bronze and Warm Iron":
	-- the vivid of two samples; Ember's two looks made from its roles, Media\KitEmberVibrant and KitEmberVibrantBronze)
	Add("emberVibrant", "Ember Vibrant",
		"Ember, lit: ember-black panels, vivid bronze trim, bright cream-gold text, a jewel ember red for the selection.",
		{ "#23190A", "#110F06", "#401F03", "#4E3B24", "#C27F18", "#FEE0AA", "#AF8E5D", "#730201", "#F3AF3C", "#683602" }, "ember")
	Add("obsidian", "Obsidian",
		"Neutral black glass and pewter, cold white text, one crimson accent. The calmest, highest-contrast base.",
		{ "#18191B", "#0D0E10", "#212326", "#353739", "#72767D", "#BEC1C5", "#75797E", "#54040A", "#9A9FA5", "#3B3F44" })
	Add("obsidianVibrant", "Obsidian Vibrant",
		"Black glass, deeper and crisper: blued-steel trim, silver titles, ice-white text, a jewel crimson for the selection.",
		{ "#121418", "#07090C", "#21252A", "#3B4047", "#5481C3", "#E8EDF4", "#8E99A9", "#9E0018", "#ACCFFC", "#3D444F" })
	Add("royalAzure", "Royal Azure", "Throne room: deep navy, polished gold trim, cream text, royal blue selection.",
		{ "#0F1A2A", "#050E1E", "#10233E", "#27374F", "#90712B", "#CBC0A4", "#867852", "#012169", "#BF9840", "#28405E" })
	Add("royalAzureVibrant", "Royal Azure Vibrant",
		"Throne room, lit: deep sapphire navy, polished gold trim, crisp cream text, a jewel-blue royal selection.",
		{ "#011942", "#000D2C", "#02275D", "#1B3E6F", "#B8871B", "#F1E7D0", "#B29859", "#022988", "#ECB33C", "#174885" })
	Add("felEmber", "Fel Ember", "Fel and void: charred black, fel-green trim and titles, void purple for the selection.",
		{ "#1E1815", "#130D0A", "#2B201B", "#3E3430", "#59843F", "#C4C1B3", "#797A6A", "#361851", "#7AB146", "#384232" })
	Add("felEmberVibrant", "Fel Ember Vibrant",
		"Fel and void, stronger: ember-charred black, vivid fel-green trim and titles, deep void purple for the selection.",
		{ "#1C0F08", "#0F0704", "#301C13", "#422F27", "#58982A", "#E7E3D2", "#8E916F", "#400568", "#85C545", "#254804" })
end
MelloUI.Palette = MelloUI.Palettes.gildedSlate.roles

-- (0.25.0) whether the painted reskin's palettes apply: MelloUI_Oldschool there (its Oldschool.lua; not one from
-- another MelloUI version, which it refuses), UI Modifications on and its reskin switch on (as stored: the defaults
-- not laid on, a switch never saved is on). Read when the palette is put in place
function MelloUI:PaintedPalettes()
	local oldschool = rawget(self, "Oldschool")
	if type(oldschool) ~= "table" or oldschool.refused then
		return false
	end
	if not (type(self.db) == "table" and type(self.db.enabled) == "table" and self:IsModuleEnabled("UIModifications")) then
		return false
	end
	local modules = self.db.modules
	local um = type(modules) == "table" and modules.UIModifications
	return not (type(um) == "table" and um.reskin == false)
end

-- the id of the palette in use, found by its table (worked out again only
-- when MelloUI.Palette is another table: no table made, a loop per switch)
do
	local seen, seenId = nil, "ember"
	function MelloUI:PaletteId()
		local current = self.Palette
		if current ~= seen then
			seen, seenId = current, "ember"
			local palettes = self.Palettes
			for _, id in ipairs(palettes.order) do
				if palettes[id].roles == current then
					seenId = id
					break
				end
			end
		end
		return seenId
	end
end

-- a palette id as the setting is read (the registry's `order` list is no
-- palette; a table read by self, so a test world's own registry answers)
function MelloUI:KnownPalette(id)
	local palettes = self.Palettes
	if type(id) == "string" and id ~= "order" and type(palettes) == "table" and type(palettes[id]) == "table" then
		return id
	end
	return "ember"
end

-- A palette colour as a chat / font-string colour code: "|cffAE8546"
-- (docs/plans/game-look.md wave 4: the palette as MelloUI.Look shows it --
-- the game's own colours by the same keys with the reskin off)
-- (2.1.41; the user, of the coordinates' gold and the Game Menu's "Mello" under Dark Mode: "why do you keep making
-- numbers and letters who are affected by Dark Mode") a code colours words: the palette for text, never dimmed (Dark
-- Mode darkens surfaces, never words: Look.Palette(area, true))
function MelloUI:PaletteCode(role)
	local Look = self.Look
	local c = (type(Look) == "table" and type(Look.Palette) == "function" and Look.Palette(nil, true) or self.Palette)[role]
	return "|cff" .. (c and c.hex or "FFFFFF")
end

-- the fixed meaning colours (the header above): { r, g, b } in 0..1
MelloUI.Meaning = {
	cannotUse = { 0.306, 0.094, 0.071 },   -- #4E1812, an item the player cannot use, a spell not to be learned (meaning colour)
	-- (0.16.0, the threat line and the Threat widget, Core/Threat.lua: close to
	-- pulling, and the mob on you -- a loose mob for a tank)
	threatClose = { 0.878, 0.541, 0.118, hex = "E08A1E" },   -- #E08A1E, amber (meaning colour)
	threatAggro = { 0.816, 0.188, 0.118, hex = "D0301E" },   -- #D0301E, red (meaning colour)
	-- (2.1.53, the nameplates' Threat Colours By Role, Modules/Nameplates.lua M.THREAT_TINT: a mob that is safe -- a
	-- tank's held, anyone else's nowhere near them)
	threatSafe = Hex("#4CB848"),   -- green (meaning colour)
	-- (2.1.66, pull request #58, Modules/CastMarks.lua) the cast bar's end hatched: the spell queue window and your
	-- latency, the next spell can be pressed (the red the player approved)
	spellQueue = Hex("#D92626"),   -- red (meaning colour)
	-- (2.1.66, pull request #61, Modules/DemonGrimoires.lua) a grimoire your demon does not know yet: one to learn --
	-- cannotUse's counterpart
	canLearn = Hex("#40FF40"),   -- green (meaning colour)
	-- (0.16.0, the user's pick C of bag_family_sketch: a special bag's slots
	-- wear their bag type's colour on the rim) [bag family bit] = colour;
	-- MelloUI_Oldschool/Modules/BackpackPanel.lua reads it
	bagFamily = {
		[0x0001] = Hex("#E1C850"),   -- quiver (meaning colour)
		[0x0002] = Hex("#E1C850"),   -- ammo pouch (meaning colour)
		[0x0004] = Hex("#8246C8"),   -- soul bag (meaning colour)
		[0x0008] = Hex("#C8A06E"),   -- leatherworking (meaning colour)
		[0x0010] = Hex("#6482E6"),   -- inscription (meaning colour)
		[0x0020] = Hex("#46BE46"),   -- herbs (meaning colour)
		[0x0040] = Hex("#BE5ADC"),   -- enchanting (meaning colour)
		[0x0080] = Hex("#DC963C"),   -- engineering (meaning colour)
		[0x0200] = Hex("#3CBED7"),   -- gems (meaning colour)
		[0x0400] = Hex("#CD8442"),   -- mining (meaning colour)
		[0x8000] = Hex("#46AAAA"),   -- fishing (meaning colour)
		[0x10000] = Hex("#DC6446"),  -- cooking (meaning colour)
	},
	-- (2.1.40, the user's pick C, Lime, of bag_reagent_oneview_sketch) the Reagent Bag's slots while the bag window
	-- shows it with the bags (MelloUI.ReagentBagColour): a yellow-green, away from the herb bag's green
	bagReagent = Hex("#B9D84A"),   -- the Reagent Bag (meaning colour)
	-- (0.16.0, the user's picks of route_marks_sketch: Route's red, the way
	-- and the destination -- the trail's dots on the map and the minimap, the
	-- World Marker's beam with the light at its foot; Modules/Route.lua)
	routeTrail = Hex("#CD261C"),   -- the trail's dots (meaning colour)
	routeBeam = Hex("#FF291A"),    -- the beam, its ring and glow, the lit gem (meaning colour)
	-- (0.17.0, Combat Text's lines, the user's sketch combat_text_looks: the
	-- damage you take, the healing you get, the resources you gain; softened
	-- to sit with the palette. Modules/CombatText.lua)
	combatTaken = Hex("#E25C48"),      -- (meaning colour)
	combatHeal = Hex("#7AC860"),       -- (meaning colour)
	combatResource = Hex("#609CE6"),   -- (meaning colour)
	-- (Your Damage: a spell's hit on an enemy, as the game tells them apart)
	combatSpell = Hex("#BE96E6"),      -- (meaning colour)
	-- (2.1.85, Your Damage; the user: "make sure that the damage is colored correctly") a spell's hit on an enemy
	-- in its school's colour: the game's own combat log hues, lightened to read as text on a dark outline
	combatHoly = Hex("#FFE68C"),       -- (meaning colour)
	combatFire = Hex("#FF8A3C"),       -- (meaning colour)
	combatNature = Hex("#8CE06A"),     -- (meaning colour)
	combatFrost = Hex("#7FD8FF"),      -- (meaning colour)
	combatShadow = Hex("#B79CFF"),     -- (meaning colour)
	combatArcane = Hex("#F2A0FF"),     -- (meaning colour)
	-- (0.17.1, the swing timers, the user's picks of swing_looks: a melee swing pale -- since 1.2.0 the swing badge's
	-- strike, Core/SwingBadge.lua; the shot bar's cream went with the bars)
	swingMelee = Hex("#EFEBE3"),       -- (meaning colour)
	-- (the shot's aim, the red of the picked swing_looks: stand still)
	swingAim = Hex("#D63428"),         -- (meaning colour)
	-- (0.18.5, the Rare Alert, the user's pick A of rare_alert_sketch: a rare's
	-- name in the game's silver, as its crest's metal; a rare elite's stays gold)
	rareSilver = Hex("#D2D6DC"),       -- (meaning colour)
	-- (2.1.43, the user's pick B of rarescanner_sketch: RareScanner's "not found yet" -- its red -- on the plate's rim;
	-- Core/RareScannerLook.lua)
	rareNotFound = Hex("#FF6152"),     -- (meaning colour)
	-- (2.1.50, the user's pick B of fake_link_sketch: Fake Link Warning's FAKE LINK and its card's title; the chat's
	-- ChatView.lua View.Fake)
	fakeLink = Hex("#FF6152"),         -- (meaning colour)
	addonWorking = Hex("#7AC860"),     -- (2.1.44, the Addons page: an integration that works) (meaning colour)
	addonPartly = Hex("#E08A1E"),      -- (2.1.44: one whose addon changed under it, a part off) (meaning colour)
	-- (2.1.24, the Nameplate Designer, the user's pick A: two parts on one spot outlined, a warning)
	partClash = Hex("#E0612E"),        -- (meaning colour)
	-- (0.19.8, the user's pick C of button_press_sketch: an action's icon out
	-- of range, short of mana; Modules/ActionButtons.lua. gameMana: the
	-- game's own pale blue for it, ActionButton.lua's UpdateUsable, which the
	-- cover deepens into actionMana)
	actionRange = Hex("#FF4028"),      -- (meaning colour)
	actionMana = Hex("#4066FF"),       -- (meaning colour)
	gameMana = Hex("#8080FF"),         -- (meaning colour)
	-- (0.21.0, the Personal Display, the user's pick A of personal_display_sketch: health green, the cast gold, the
	-- shield column blue, amber when low, the part a hit took pale; MelloUI_PersonalDisplay)
	personalHealth = Hex("#26BE2E"),     -- (meaning colour)
	personalCast = Hex("#E89E16"),       -- (meaning colour)
	personalShield = Hex("#409CFF"),     -- (meaning colour)
	personalShieldLow = Hex("#F0961C"),  -- (meaning colour)
	personalLoss = Hex("#E6F0FF"),       -- (meaning colour)
	-- (0.25.0, the Personal Display's Low Health: the health bar under 35%, the sketch's ember)
	personalLow = Hex("#E5823A"),        -- (meaning colour)
	-- (1.2.0, the user's pick A of widget_looks: a widget's time in its last 10 seconds, its ring and its text;
	-- Core/Reminders.lua's column)
	widgetEmber = Hex("#E5823A"),        -- (meaning colour)
	-- (0.21.0, the user's pick B of prd_multishield: each shield its part, in its school's colour)
	personalShieldHoly = Hex("#FFE28C"),    -- (meaning colour)
	personalShieldFire = Hex("#FF8028"),    -- (meaning colour)
	personalShieldNature = Hex("#78DC5A"),  -- (meaning colour)
	personalShieldFrost = Hex("#6ED6FF"),   -- (meaning colour)
	personalShieldShadow = Hex("#7A3CC0"),  -- (meaning colour)
	personalShieldArcane = Hex("#C08CFF"),  -- (meaning colour)
	-- (0.25.0, the user: "the Tooltips also need to be updated a bit, more colors for example for factions, Guilds
	-- etc ... maybe even quest objectives get their own colors": a unit tooltip's lines, Modules/Tooltip.lua; the
	-- factions' and the quest gold the Quest List's own)
	tipGuild = Hex("#8CD878"),         -- a player's guild (meaning colour)
	factionAlliance = Hex("#4D99FF"),  -- (meaning colour)
	factionHorde = Hex("#FF4D4D"),     -- (meaning colour)
	questTitle = Hex("#FFD100"),       -- a quest's title: the game's quest gold (meaning colour)
	questLeft = Hex("#E9DCAA"),        -- an objective still to do (meaning colour)
	questDone = Hex("#7AC860"),        -- an objective done (meaning colour)
	-- (0.21.0, the Personal Display's Big Cooldowns: each kind's ring round you)
	personalCdImmunity = Hex("#FFD66E"),    -- (meaning colour)
	personalCdFortify = Hex("#BEC8D7"),     -- (meaning colour)
	personalCdHealth = Hex("#E04040"),      -- (meaning colour)
	personalCdBlock = Hex("#E8B04A"),       -- (meaning colour)
	personalCdEvasion = Hex("#D8E4F0"),     -- (meaning colour)
	personalCdOffence = Hex("#FF6E28"),     -- (meaning colour)
	-- (the cooldown timers' numbers by the time left: red under 5 s, yellow under a minute, dim white for
	-- minutes, grey for hours; Modules/CooldownText.lua)
	cooldownSoon = { 1.0, 0.1, 0.1, hex = "FF1A1A" },      -- (meaning colour)
	cooldownSeconds = { 1.0, 1.0, 0.1, hex = "FFFF1A" },   -- (meaning colour)
	cooldownMinutes = { 0.8, 0.8, 0.9, hex = "CCCCE6" },   -- (meaning colour)
	cooldownHours = { 0.7, 0.7, 0.7, hex = "B3B3B3" },     -- (meaning colour)
	-- (the group frames' grey: a member with no class to read, offline or dead;
	-- MelloUI_GroupFrames/GroupButton.lua)
	groupGrey = { 0.5, 0.5, 0.5, hex = "808080" },         -- (meaning colour)
}
-- (2.1.26) a special bag's colour by its bag type -- the family C_Container.GetContainerNumFreeSlots hands over, a
-- plain number (the caller reads it safely) -- the lowest of its bits Meaning.bagFamily has; nil: a normal bag. The
-- one reading for Oldschool's tinted rims and the bag window's Special Bags marks
do
	local bits   -- the bag types, lowest bit first (listed at the first read)
	function MelloUI.BagTypeColour(family)
		if type(family) ~= "number" or family <= 0 then
			return nil
		end
		if not bits then
			bits = {}
			for b in pairs(MelloUI.Meaning.bagFamily) do
				bits[#bits + 1] = b
			end
			table.sort(bits)
		end
		for i = 1, #bits do
			if bit.band(family, bits[i]) ~= 0 then
				return MelloUI.Meaning.bagFamily[bits[i]]
			end
		end
		return nil
	end

	-- (2.1.40) the Reagent Bag's colour while the bag window shows it with the bags (BagWindow's Reagent Bag With The
	-- Bags), nil otherwise (on its own side tab it needs none): the same one reading for both
	function MelloUI.ReagentBagColour()
		local db = MelloUI.GetModuleDB and MelloUI:GetModuleDB("BagWindow")
		return (type(db) == "table" and db.reagentWithBags == true) and MelloUI.Meaning.bagReagent or nil
	end
end
MelloUI.moduleOrder = {}

local DB_VERSION = 1

local DB_DEFAULTS = {
	version = DB_VERSION,
	enabled = {},   -- [moduleName] = boolean
	modules = {},   -- [moduleName] = { settings }
	profiles = {},  -- [name] = serialised settings (see Profiles below)
}

--------------------------------------------------------------------------------
-- Secret-safe reads: one set for the whole addon (audit, 2026-09-24: 59 files
-- carried their own Secret / IsSecret, in 4 bodies, and 11 their own Plain,
-- with 6 meanings). This client hands some values over SECRET
-- (issecretvalue): comparing one -- even with nil --, joining it into text or
-- doing arithmetic on it is refused, so each helper asks issecretvalue FIRST,
-- before any other test of the value. None of them makes a table.
-- A file binds the ones it needs once, at load, as upvalues (a call costs
-- what its own copy did):
--   local Secret = MelloUI.Safe.IsSecret
-- Core is first in the TOC, so Safe is always there; a test world that loads
-- a file without Core runs this block itself (wave 3, 2026-09-25: the
-- `MelloUI.Safe and ... or <stand-in>` bindings went with that).
--------------------------------------------------------------------------------

local Safe = {}
MelloUI.Safe = Safe

-- true when v is secret; always a boolean (false on a client without secrets)
function Safe.IsSecret(v)
	return issecretvalue and issecretvalue(v) or false
end

-- v, or nil when v is secret (or nil)
function Safe.Value(v)
	if issecretvalue and issecretvalue(v) then
		return nil
	end
	return v
end

-- v when it is a plain number, else nil (secret, nil or not a number)
function Safe.Number(v)
	if (issecretvalue and issecretvalue(v)) or type(v) ~= "number" then
		return nil
	end
	return v
end

-- v when it is a plain, finite number, else nil (secret, not a number, NaN
-- or infinite): for anything that becomes a size, a place, a scale or a
-- loop's step (a player's game froze opening the map, 2026-09-26)
function Safe.Finite(v)
	if (issecretvalue and issecretvalue(v)) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
		return nil
	end
	return v
end

-- v when it is a plain string, else nil (secret, nil or not a string)
function Safe.Text(v)
	if (issecretvalue and issecretvalue(v)) or type(v) ~= "string" then
		return nil
	end
	return v
end

-- a pcall's results, or nil when it raised or its first result is secret
local function Checked(ok, first, ...)
	if not ok or (issecretvalue and issecretvalue(first)) then
		return nil
	end
	return first, ...
end

-- obj:method(...) guarded: its results, or nil when obj has no such method,
-- the call raised or the first result is secret. Only the first is tested;
-- any further results are the caller's to test.
function Safe.Call(obj, method, ...)
	local fn = type(obj) == "table" and obj[method]
	if type(fn) ~= "function" then
		return nil
	end
	return Checked(pcall(fn, obj, ...))
end

-- Where a frame or region lies on the screen, in pixels (its effective scale
-- applied): left, bottom, right, top -- or nil when it cannot be read
-- plainly: no GetRect or GetEffectiveScale, either one raised (not laid out
-- yet, a restricted region), a value secret or not a number, or an edge that
-- comes out not a number (NaN). The one screen-rect reader (0.14.0: four
-- copies with four return shapes went); a caller that needs a size tests
-- r > l and t > b itself. Makes no table.
function Safe.ScreenRect(region)
	if type(region) ~= "table" then
		return nil
	end
	local getRect, getScale = region.GetRect, region.GetEffectiveScale
	if type(getRect) ~= "function" or type(getScale) ~= "function" then
		return nil
	end
	local ok, l, b, w, h = pcall(getRect, region)
	if not ok then
		return nil
	end
	local okS, s = pcall(getScale, region)
	if not okS then
		return nil
	end
	local Num = Safe.Number
	l, b, w, h, s = Num(l), Num(b), Num(w), Num(h), Num(s)
	if not (l and b and w and h and s) then
		return nil
	end
	local left, bottom, right, top = l * s, b * s, (l + w) * s, (b + h) * s
	if left ~= left or bottom ~= bottom or right ~= right or top ~= top then
		return nil   -- (not a number: no place on the screen)
	end
	return left, bottom, right, top
end

-- (2.1.106; the user's error 2026-12-01, a target's cast with the Frame Set on: "CastBarPanel.lua:244: 'for' limit must
-- be a number" -- the cast bar icon's GetNumPoints answered a secret number) A frame's or region's anchors, each
-- { point, relativeTo, relativePoint, x, y } -- or nil when they cannot be read plainly: no such methods, a call raised,
-- or the count or any value secret (a unit's bar and the regions on it answer secrets while the unit casts). For an
-- anchor set that is saved to be put back: one read whole or not at all. No anchors: an empty list.
function Safe.Points(region)
	if type(region) ~= "table" or type(region.GetNumPoints) ~= "function" or type(region.GetPoint) ~= "function" then
		return nil
	end
	local okN, n = pcall(region.GetNumPoints, region)
	n = okN and Safe.Number(n) or nil
	if not n then
		return nil
	end
	local IsSecret, list = Safe.IsSecret, {}
	for i = 1, n do
		local ok, p, rel, rp, x, y = pcall(region.GetPoint, region, i)
		if not ok or IsSecret(p) or IsSecret(rel) or IsSecret(rp) or IsSecret(x) or IsSecret(y) then
			return nil
		end
		list[i] = { p, rel, rp, x, y }
	end
	return list
end

-- (0.21.0, lifted from Swing Timers' ReadWand for the Personal Display's rails too) the ranged slot's weapon a wand:
-- its shots are Shoot, with no aim (Swing Timers run them on the melee bar, the Personal Display's seam rail without
-- the aim's red); false when it is no wand or cannot be read (no item, a secret answer)
function Safe.RangedIsWand()
	local okI, item = pcall(_G.GetInventoryItemID, "player", 18)
	if not okI or Safe.IsSecret(item) or not item then
		return false
	end
	local api = _G.C_Item
	local info = api and api.GetItemInfoInstant or _G.GetItemInfoInstant
	if not info then
		return false
	end
	local ok, _, _, _, _, _, classID, subclassID = pcall(info, item)
	if not ok or Safe.IsSecret(classID) or Safe.IsSecret(subclassID) then
		return false
	end
	local enum = _G.Enum
	local wand = enum and enum.ItemWeaponSubclass and enum.ItemWeaponSubclass.Wand or 19
	local weapon = enum and enum.ItemClass and enum.ItemClass.Weapon or 2
	return classID == weapon and subclassID == wand
end

--------------------------------------------------------------------------------
-- Frames made in a game window while the game's Gamepad UI is on (0.14.0
-- RC6: a player's game froze opening the world map with a gamepad, "insecure
-- scripts exceeded execution limit for addon MelloUI", 2026-09-26).
-- The game's gamepad navigation (Blizzard_GamepadSmartNavigation) hooks
-- CreateFrame: for every frame made with a parent that lies in a window it
-- has open (SmartNavigation.activePanels: a window opened by ShowUIPanel --
-- the world map, the character window, the spell book ... --, a bag, a menu;
-- only while the Gamepad UI is on) it walks that WHOLE window again, every
-- frame in it, hidden ones too, looking for its buttons. The walk runs in the
-- maker's own run, so its time counts against the maker's script time, which
-- the engine limits per addon: K frames made one by one in the open map (a
-- row dressed a frame, a pin, a list's row) are K walks of the whole map.
-- The hook passes over a frame made with no parent, and SetParent is not
-- hooked. So:
--   Safe.CreateFrame(frameType, name, parent, ...) -> the frame: the game's
--       CreateFrame itself, unless `parent` lies in a window the navigation
--       has open: then it is made with no parent and put on `parent` at once,
--       at its parent's strata and one level over it, where CreateFrame puts
--       a child. With the Gamepad UI off no window is ever open for the
--       navigation: always the game's call, as before (a length read more).
--       Every file that dresses a window binds it once, in the game's place:
--           local CreateFrame = MelloUI.Safe.CreateFrame
--       (the ratchet's window-createframe check holds that)
--   Safe.UnderOpenWindow(frame) -> true when a frame made in `frame` would
--       make the navigation walk a window (the climb its hook does)
--   Safe.GamepadUI() -> true while the game's Gamepad UI is on
--------------------------------------------------------------------------------

function Safe.GamepadUI()
	local util = InputUtil
	local fn = type(util) == "table" and util.IsGamepadUIEnabled
	if type(fn) ~= "function" then
		return false
	end
	local ok, on = pcall(fn)
	if not ok or (issecretvalue and issecretvalue(on)) then
		return false
	end
	return on == true
end

do
	-- (the navigation's own climb: the parent and each of its parents up to
	-- UIParent, against every window it has open)
	local function InOpenWindow(frame, panels, n)
		local top = UIParent
		local f = frame
		for _ = 1, 200 do
			if f == nil or f == top then
				return false
			end
			for i = 1, n do
				local info = panels[i]
				if type(info) == "table" and info.frame == f then
					return true
				end
			end
			f = f:GetParent()
		end
		return false
	end

	function Safe.UnderOpenWindow(frame)
		if type(frame) ~= "table" then
			return false
		end
		local nav = SmartNavigation
		if type(nav) ~= "table" then
			return false
		end
		local panels = nav.activePanels
		if type(panels) ~= "table" then
			-- (a build that keeps its open windows elsewhere: in the Gamepad UI
			-- every parent counts)
			return Safe.GamepadUI()
		end
		local n = #panels
		if n == 0 then
			return false
		end
		local ok, under = pcall(InOpenWindow, frame, panels, n)
		return ok and under or false
	end
end

function Safe.CreateFrame(frameType, name, parent, ...)
	if parent == nil or not Safe.UnderOpenWindow(parent) then
		return CreateFrame(frameType, name, parent, ...)
	end
	local frame = CreateFrame(frameType, name, nil, ...)
	frame:SetParent(parent)
	local strata = parent:GetFrameStrata()
	if frame:GetFrameStrata() ~= strata then
		frame:SetFrameStrata(strata)
	end
	local level = math.min(parent:GetFrameLevel() + 1, 10000)
	if frame:GetFrameLevel() ~= level then
		frame:SetFrameLevel(level)
	end
	return frame
end

-- (2.1.81; the controller player's 2.1.79 report, 2026-11-24, read against the game's own source of that build) One
-- of MelloUI's own controls that stands INSIDE a game window (Discard's button on the loot window, the split box's
-- half) is a button to the game's pad navigation like the window's own: its walk lists it, the pad's cursor can stand
-- on it, and from then on the navigation hooks its OnEnable / OnDisable and fires its own events from MelloUI's runs
-- (SmartNavigation.lua TrackButtonEnabledState) -- which leaves a value in its callback registry that the next game
-- window's pad footer reads: that window's bindings are written as MelloUI's and a later close is forbidden.
--   Safe.PadIgnore(frame) -> frame   kept out of the game's pad navigation, it and everything in it, by the game's
--       own switch for that (SmartNavigation_MarkFrameIgnored: never selected, so never hooked). The game sets the
--       mark itself, without taint, out of combat only -- in a fight it waits for the fight's end (asked in one, the
--       game shows its blocked-action line). Asked once a frame; nothing on a client without the navigation
do
	local marked = setmetatable({}, { __mode = "k" })    -- [frame] = true: asked for (the mark stays for the session)
	local waiting = setmetatable({}, { __mode = "k" })   -- [frame] = true: asked in a fight
	local queued = false

	local function InFight()
		local api, kinds = rawget(_G, "C_RestrictedActions"), Enum and Enum.AddOnRestrictionType
		if type(api) == "table" and api.IsAddOnRestrictionActive and kinds and kinds.Combat ~= nil then
			local ok, on = pcall(api.IsAddOnRestrictionActive, kinds.Combat)
			if ok and not (issecretvalue and issecretvalue(on)) then
				return on and true or false
			end
		end
		return InCombatLockdown and InCombatLockdown() and true or false
	end

	local function Mark(frame)
		local mark = rawget(_G, "SmartNavigation_MarkFrameIgnored")
		if type(mark) == "function" then
			pcall(mark, frame)
		end
	end

	local function Flush()
		queued = false
		if InFight() then
			return   -- (asked again at the next PadIgnore; the frames wait)
		end
		for frame in pairs(waiting) do
			waiting[frame] = nil
			Mark(frame)
		end
	end
	Safe.PadIgnoreFlush = Flush   -- (the tests')

	function Safe.PadIgnore(frame)
		if type(frame) ~= "table" or marked[frame] or type(rawget(_G, "SmartNavigation_MarkFrameIgnored")) ~= "function" then
			return frame
		end
		marked[frame] = true
		if InFight() then
			waiting[frame] = true
			if not queued and MelloUI.Schedule and MelloUI.Schedule.WhenOutOfCombat then
				queued = true
				MelloUI.Schedule:WhenOutOfCombat(Flush, "pad: MelloUI's controls kept out of the game's navigation")
			end
			return frame
		end
		Mark(frame)
		return frame
	end
end

-- (2.1.117; the controller player's 2.1.115 report of 2026-12-06, read against build 71309's own source) A map pin
-- set from MelloUI's own code with the game's map open in the Gamepad UI: the map's waypoint layer lays its pin at
-- once (WaypointLocationDataProviderMixin:RefreshAllData, on USER_WAYPOINT_UPDATED), and the first pin of a session
-- has no frame yet -- the map makes one (MapCanvasMixin:AcquirePin: a frame pool on its canvas, kept under the pin's
-- template in the map's pinPools). That is a CreateFrame under an open window in MelloUI's run: the navigation's hook
-- walks the map window there and then (the report: SmartNavigation:RefreshButtonGroups(WorldMapFrame), from Route's
-- SetDestinationTo), the walk above. The pin's frame is the game's own to make, so the pin waits until the map is
-- closed: the layer listens only while shown, and makes its frame in the run that opens the map next. A map with a
-- pin frame of its own takes a pin at once (a pool that is there has a frame: it is made with its first pin, and a
-- pin given back stays in it). The close is heard by one post-hook on the map's OnHide, set with the first pin that
-- waits; the pin goes up a frame later, in a run of its own.
--   Safe.PinNeedsFrame() -> true while a pin set now would have the game's map make its pin frame in MelloUI's run
--   Safe.SetPin(mapID, x, y, done, still) -> ok, kept: the game's map pin there, super-tracked. Kept back while
--       PinNeedsFrame (ok true, kept true) and set later, unless `still` (a function, asked then) answers false;
--       `done(ok)` runs right after the game's call either way. One pin waits at most: a newer one takes its place
--   Safe.HeldPin() -> mapID, x, y of the pin kept back, for whoever draws the pin or reads the game's
--   Safe.DropPin() -> the pin kept back forgotten (the player took the pin away meanwhile)
--   Safe.PinChanged() -> the game's pin changed (USER_WAYPOINT_UPDATED): a pin of someone else's up now is newer than
--       the one kept back, which goes. Safe listens itself while a pin waits; a reader of the event calls it first
do
	local PIN_TEMPLATE = "WaypointLocationPinTemplate"   -- (the game's WaypointLocationDataProvider.lua)
	local held           -- { mapID, x, y, done, still }: the one pin kept back
	local listener       -- hears the game's pin change while one waits
	local hooked         -- the map's close is heard (nil: not asked for yet; false: it cannot be)
	local asked = false  -- a look at the waiting pin is queued for the next frame

	function Safe.PinNeedsFrame()
		local map = rawget(_G, "WorldMapFrame")
		if type(map) ~= "table" or type(map.IsVisible) ~= "function" or type(map.GetCanvas) ~= "function" then
			return false
		end
		local okV, visible = pcall(map.IsVisible, map)
		if not okV or (issecretvalue and issecretvalue(visible)) or not visible then
			return false   -- (hidden: its waypoint layer does not listen)
		end
		local okC, canvas = pcall(map.GetCanvas, map)
		if not (okC and type(canvas) == "table" and Safe.UnderOpenWindow(canvas)) then
			return false
		end
		local pools = rawget(map, "pinPools")
		if type(pools) ~= "table" then
			return true   -- (a build that keeps its pins elsewhere: any pin could be the first)
		end
		return rawget(pools, PIN_TEMPLATE) == nil
	end

	local function CanLay(mapID)
		local api, point = C_Map, UiMapPoint
		if not (type(api) == "table" and api.SetUserWaypoint and type(point) == "table" and point.CreateFromCoordinates) then
			return false
		end
		if api.CanSetUserWaypointOnMap then
			local ok, can = pcall(api.CanSetUserWaypointOnMap, mapID)
			if ok and can == false then
				return false
			end
		end
		return true
	end

	local function HasPin()
		local api = C_Map
		if not (type(api) == "table" and api.HasUserWaypoint) then
			return false
		end
		local ok, has = pcall(api.HasUserWaypoint)
		return ok and not (issecretvalue and issecretvalue(has)) and has == true
	end

	local function Put(mapID, x, y, done)
		local okP, at = pcall(UiMapPoint.CreateFromCoordinates, mapID, x, y)
		local ok = okP and at ~= nil and pcall(C_Map.SetUserWaypoint, at) or false
		if done then
			done(ok)
		end
		if ok and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
			pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
		end
		return ok
	end

	-- nothing waits: no listening
	local function Rest()
		if listener then
			listener:UnregisterEvent("USER_WAYPOINT_UPDATED")
		end
	end

	function Safe.DropPin()
		if held then
			held = nil
			Rest()
		end
	end

	function Safe.HeldPin()
		if held then
			return held.mapID, held.x, held.y
		end
	end

	function Safe.PinChanged()
		if held and HasPin() then
			Safe.DropPin()
		end
	end

	-- the frame after the map's close: the waiting pin up, unless the map is open again already (its next close then)
	local function Look()
		asked = false
		local h = held
		if not h or Safe.PinNeedsFrame() then
			return
		end
		held = nil
		Rest()
		if h.still and not h.still() then
			return
		end
		Put(h.mapID, h.x, h.y, h.done)
	end

	local function MapHidden()
		if held and not asked then
			asked = true
			C_Timer.After(0, Look)
		end
	end

	-- the map's close heard, from the first pin that waits on; false where it cannot be (no pin waits there)
	local function Hear()
		if hooked == nil then
			local map = rawget(_G, "WorldMapFrame")
			hooked = type(map) == "table" and type(map.HookScript) == "function"
				and pcall(map.HookScript, map, "OnHide", MapHidden) or false
		end
		return hooked
	end

	function Safe.SetPin(mapID, x, y, done, still)
		if not (mapID and x and y and CanLay(mapID)) then
			return false
		end
		Safe.DropPin()   -- (the newest pin is the one that counts)
		if not Safe.PinNeedsFrame() or not Hear() then
			return Put(mapID, x, y, done), false
		end
		held = { mapID = mapID, x = x, y = y, done = done, still = still }
		if not listener then
			listener = CreateFrame("Frame")
			listener:SetScript("OnEvent", function() Safe.PinChanged() end)
		end
		listener:RegisterEvent("USER_WAYPOINT_UPDATED")
		return true, true
	end
end

-- (2.1.90; the controller player's reports on 2.1.89) /mellobug typed into the chat opened the copy window, whose box
-- took the keyboard from the game's chat line: the chat window's own pad focus then ended inside MelloUI's run (its
-- footer hidden, the window manager's FrameHidden, three slots of the registries), which the chat line's next open
-- reads -- its pad buttons MelloUI's from there. In the Gamepad UI a box of MelloUI's takes the keyboard from nothing
-- or from another of MelloUI's, never from a box of the game's: there the player's own press on it does, a run of the
-- game's.
--   Safe.Focus(box) -> true when the box took the keyboard
do
	local ours = setmetatable({}, { __mode = "k" })   -- [box] = true: asked here before

	local function Own(frame)
		if ours[frame] then
			return true
		end
		local ok, name = pcall(frame.GetName, frame)
		return ok and type(name) == "string" and not (issecretvalue and issecretvalue(name)) and name:find("^MelloUI") ~= nil
	end

	function Safe.Focus(box)
		if type(box) ~= "table" or type(box.SetFocus) ~= "function" then
			return false
		end
		ours[box] = true
		if Safe.GamepadUI() then
			local get = rawget(_G, "GetCurrentKeyBoardFocus")
			local ok, held = pcall(get or error)
			if ok and type(held) == "table" and held ~= box and not Own(held) then
				return false
			end
		end
		box:SetFocus()
		return true
	end
end

-- The screen as a player names it: its size in pixels and its aspect ratio
-- ("32:9", "21:9", "16:9", "16:10", "3:2", "4:3", "5:4": the nearest one,
-- and no label when none is within 4 %, as a triple screen or a 32:10), from
-- GetPhysicalScreenSize read through Safe.Number. One helper for the
-- configurator's Your setup and the installer's Screen step. Returns width,
-- height, label (nil when none is close); nothing while the client does not
-- say. Makes no table.
-- (2.1.84) a size's shape by its name -- the nearest of the ratios above, nil when none is within 4 % -- for this
-- screen (ScreenInfo) and for the screen a profile's places were made for (the configurator's Profiles page)
function MelloUI:ShapeName(w, h)
	if not (type(w) == "number" and type(h) == "number" and w > 0 and h > 0) then
		return nil
	end
	-- (the nearest ratio: each bound is half way between two neighbours;
	-- "21:9" as the screens sold under it measure, 2560 x 1080 and 3440 x
	-- 1440, about 2.37)
	local ratio = w / h
	local label, target
	if ratio >= 2.96 then
		label, target = "32:9", 32 / 9
	elseif ratio >= 2.07 then
		label, target = "21:9", 2.37
	elseif ratio >= 1.689 then
		label, target = "16:9", 16 / 9
	elseif ratio >= 1.55 then
		label, target = "16:10", 1.6
	elseif ratio >= 1.417 then
		label, target = "3:2", 1.5
	elseif ratio >= 1.29 then
		label, target = "4:3", 4 / 3
	else
		label, target = "5:4", 1.25
	end
	local off = ratio / target - 1
	if off > 0.04 or off < -0.04 then
		label = nil   -- (nothing close: no label rather than a wrong one)
	end
	return label
end

function MelloUI:ScreenInfo()
	if not GetPhysicalScreenSize then
		return nil
	end
	local ok, w, h = pcall(GetPhysicalScreenSize)
	if not ok then
		return nil
	end
	w, h = Safe.Number(w), Safe.Number(h)
	if not (w and h and w > 0 and h > 0) then
		return nil
	end
	return w, h, self:ShapeName(w, h)
end

-- The screen as the texts show it: "3440 × 1440 (21:9)" (no label: the size
-- alone), and the aspect as a word ("21:9", else "2.39:1"); nil while
-- ScreenInfo says nothing. Made again only when the size changes: the one
-- formatter for the configurator's Your setup and the installer's lines.
do
	local memo = { w = false, h = false, text = nil, ratio = nil }
	function MelloUI:ScreenText()
		local w, h, label = self:ScreenInfo()
		if not w then
			return nil
		end
		if memo.w ~= w or memo.h ~= h then
			memo.w, memo.h = w, h
			local size = string.format("%d \195\151 %d", math.floor(w + 0.5), math.floor(h + 0.5))
			memo.text = label and (size .. " (" .. label .. ")") or size
			memo.ratio = label or string.format("%.2f:1", w / h)
		end
		return memo.text, memo.ratio
	end
end

-- Two reads MelloUI's own engines share (the installer, its window, the Edit
-- Mode layout; one reader each, plain functions a file binds once):
--   MelloUI.InCombat()      in combat (the game's lockdown)
--   MelloUI.EditModeOpen()  Edit Mode open, read only: its manager shown, or
--                           still active while a game panel hides it for a
--                           moment (its own flag: it leaves Edit Mode, and
--                           tells so, only on a real exit)
function MelloUI.InCombat()
	return InCombatLockdown and InCombatLockdown() and true or false
end

-- (2.1.21; the user, 2026-11-08: "Addon Clique does not work with MelloUI Unitframes, Party/Raid, Pet, Target, Focus,
-- Target of Target, Personal Nameplates, fix that") click-casting addons on MelloUI's own unit buttons: one place for
-- every frame that stands where the game's would. A click-cast addon (Clique, and those that read its table) takes
-- the frames in the shared ClickCastFrames table -- set there by whichever loads first; Clique adopts the entries
-- already in it when it loads, and registers a new one at once (out of a fight; in one, at its end). Nothing of the
-- game's is written: the table is the addons' own.
--   MelloUI:ClickCast(button)   a secure unit button of ours offered to the click-cast addons
--   MelloUI:ClickCastOn() -> true while a click-cast addon is there (its table or Clique's header)
function MelloUI:ClickCast(button)
	-- (2.1.44: not while Clique's switch on the Addons page, Use with MelloUI, is off -- Core/Integrations.lua)
	local I = rawget(MelloUI, "Integrations")
	if type(button) ~= "table" or (I and not I.Use("Clique")) then
		return
	end
	local list = rawget(_G, "ClickCastFrames")
	if type(list) ~= "table" then
		list = {}
		rawset(_G, "ClickCastFrames", list)
	end
	list[button] = true
end

function MelloUI:ClickCastOn()
	local I = rawget(MelloUI, "Integrations")
	if I and not I.Use("Clique") then
		return false
	end
	return rawget(_G, "ClickCastHeader") ~= nil
		or (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Clique") and true) or false
end

-- (2.1.68; Slayristo on Discord: "Clique interacts with the Personal Bar ... if Click through Frames is possible option
-- that would be great") click-through for MelloUI's own unit buttons, one place for every frame that gets the switch
-- (the Personal Display's Click Through first). Let through, the button takes no click and no hover: a click or a
-- camera drag over it reaches the world, and a click-cast addon's bindings on it (its clicks, its hover keys) never
-- fire -- its registration stays, harmless, and works again once the button takes the mouse again. A protected
-- button's mouse is set out of a fight only: asked for in one, the last wish is set at its end (MelloUI.Schedule's
-- combat queue, one piece per button).
--   MelloUI:ClickThrough(button, on)   on: the pointer passes through; false or nil: the button takes it again
do
	local through, setters = {}, {}   -- [button] = true while let through; [button] = its setter (its queue key too)
	function MelloUI:ClickThrough(button, on)
		if type(button) ~= "table" or type(button.EnableMouse) ~= "function" then
			return
		end
		through[button] = on and true or nil
		local set = setters[button]
		if not set then
			set = function()
				button:EnableMouse(not through[button])
			end
			setters[button] = set
		end
		local S = rawget(MelloUI, "Schedule")
		if S and S.WhenOutOfCombat then
			S:WhenOutOfCombat(set, set)
		elseif not MelloUI.InCombat() then
			set()
		end
	end
end

function MelloUI.EditModeOpen()
	local manager = EditModeManagerFrame
	if type(manager) ~= "table" or type(manager.IsShown) ~= "function" then
		return false
	end
	local active = manager.editModeActive
	if not Safe.IsSecret(active) and active == true then
		return true
	end
	local ok, shown = pcall(manager.IsShown, manager)
	if not ok or Safe.IsSecret(shown) then
		return false
	end
	return shown and true or false
end

--------------------------------------------------------------------------------
-- Languages
--
-- The configurator's and the installer's languages (post-1.0; the user,
-- 2026-10-20: "German, french, spanish, russian, portugese, and add simple
-- chinesse and korean ... the language dropdown should sit somewhere on top
-- of the configurator"; docs/plans/languages.md).
--
-- The English text is the key: the schemas, Core/ConfigLayout.lua and the
-- windows keep their English as they are, and a language's table maps an
-- English line to its translation. A line the table lacks shows in English.
-- The tables live in the load-on-demand addon MelloUI_Languages, one file a
-- language; loading it builds only the wanted one (each file asks Wants
-- first). It loads at the first open of a window that speaks it (the
-- configurator, the installer), never at login: until then, and for English,
-- T hands every text back as it is.
--   Lang.T(text)        the text in the language in use (any non-string, a
--                       secret, or a line the table lacks: as it is)
--   Lang.F(fmt, ...)    string.format of the translated template
--   Lang.code           the language in use ("enUS" until a table is in)
--   Lang:Want()         the language wanted: the player's choice
--                       (MelloUIDB.language), else the game's (GetLocale)
--   Lang:Wants(code)    (the language files' guard) is `code` the one wanted?
--   Lang:Add(code, t)   (the files) a language's table
--   Lang:Load()         the tables loaded (once) and the wanted one put in use;
--                       true when the language in use is the wanted one
--   Lang:Choose(code)   the player's choice saved; "live" when it is in use at
--                       once, "reload" when it needs a /reload (another
--                       language's file was passed by at the load)
--   Lang.LIST           the languages, each with its own name (never
--                       translated: a player who reads no English still finds it)
--   Lang:Fire()         'language' on the bus (the windows lay their texts again)
-- Binding captions are applied when the selected catalogue is loaded.
--------------------------------------------------------------------------------

do
	local Lang = {
		code = "enUS",
		ENGLISH = "enUS",
		ADDON = "MelloUI_Languages",
		-- (each in its own words; `alphabet`: the font family's member that draws it -- Core/Widgets.lua's own fonts)
		LIST = {
			{ code = "enUS", name = "English", alphabet = "roman" },
			{ code = "deDE", name = "Deutsch", alphabet = "roman" },
			{ code = "frFR", name = "Français", alphabet = "roman" },
			{ code = "esES", name = "Español", alphabet = "roman" },
			{ code = "ptBR", name = "Português", alphabet = "roman" },
			{ code = "ruRU", name = "Русский", alphabet = "russian" },
			{ code = "zhCN", name = "简体中文", alphabet = "simplifiedchinese" },
			{ code = "koKR", name = "한국어", alphabet = "korean" },
		},
		-- the game's locales that read another's table (esMX: Spain's until a Mexican one is made; ptPT: Brazil's)
		ALIAS = { esMX = "esES", ptPT = "ptBR", enGB = "enUS", enCN = "enUS", enTW = "enUS" },
		tables = {},
		-- the configurator's Language dropdown (Core/Config.lua's top line; the user's pick A, 2026-10-20)
		TEXT = {
			label = "Language",
			tip = "The language of the configurator and the installer. A line not translated yet shows in English.",
			reload = "Type /reload to finish switching the language.",
		},
	}
	MelloUI.Lang = Lang

	local known = {}
	for _, l in ipairs(Lang.LIST) do
		known[l.code] = l
	end

	local bindingLabels = {}
	local current   -- the table in use (nil: English)
	local loaded    -- the addon's load was asked (true), or failed ("failed")
	local Secret = Safe.IsSecret

	-- (Lang.misses, a table a test sets: every text asked for that the table in use lacks -- the simulator's sweep lists
	-- the English a window still draws)
	function Lang.T(text)
		if current and type(text) == "string" and not Secret(text) then
			local v = current[text]
			if v then
				return v
			end
			-- (a path joined in English, "Swing Timers > Shots": each of its pieces looked up where the whole is not)
			if text:find(" > ", 1, true) then
				local pieces, any = {}, false
				for piece in (text .. " > "):gmatch("(.-) > ") do
					local p = current[piece]
					pieces[#pieces + 1] = p or piece
					any = any or p ~= nil
				end
				if any then
					return table.concat(pieces, " > ")
				end
			end
			local misses = Lang.misses
			if misses then
				misses[text] = true
			end
		end
		return text
	end

	-- (its string arguments looked up too: a label, a page's title or a pick's name joined into a line; a name the
	-- table lacks, a player's own text, stays as it is)
	local format, select, unpack = string.format, select, unpack
	function Lang.F(fmt, ...)
		if not current then
			return format(fmt, ...)
		end
		local n = select("#", ...)
		local args = { ... }
		for i = 1, n do
			local a = args[i]
			if type(a) == "string" and not Secret(a) then
				args[i] = current[a] or a
			end
		end
		return format(Lang.T(fmt), unpack(args, 1, n))
	end

	-- a game locale or a saved choice as one of the LIST's codes (English for any other)
	local function Known(code)
		code = type(code) == "string" and (Lang.ALIAS[code] or code) or nil
		return known[code] and code or Lang.ENGLISH
	end
	Lang.Known = Known

	function Lang:Want()
		local db = MelloUI.db
		local chosen = type(db) == "table" and db.language or nil
		if type(chosen) == "string" and known[chosen] then
			return chosen
		end
		return Known(type(GetLocale) == "function" and GetLocale() or nil)
	end

	-- (the language files' guard: the file of any other language returns at once, its table never made)
	function Lang:Wants(code)
		return self:Want() == code
	end

	function Lang:Add(code, t)
		if type(t) == "table" and known[code] then
			self.tables[code] = t
		end
	end

	function Lang:BindingLabel(binding, text)
		bindingLabels[binding] = text
		_G[binding] = self.T(text)
	end

	local function Use(code)
		local t = code ~= Lang.ENGLISH and Lang.tables[code] or nil
		current = t
		Lang.code = t and code or Lang.ENGLISH
		for binding, text in pairs(bindingLabels) do
			_G[binding] = Lang.T(text)
		end
	end

	function Lang:Load()
		local want = self:Want()
		if want ~= self.ENGLISH and not self.tables[want] and not loaded then
			loaded = true
			local load = C_AddOns and C_AddOns.LoadAddOn
			local ok, done = pcall(load, self.ADDON)
			if not (ok and done) then
				loaded = "failed"
			end
		end
		Use(want)
		return self.code == want
	end

	-- Is the language in use the one wanted? (false: a choice waits for a /reload)
	function Lang:Current()
		return self.code == self:Want()
	end

	function Lang:Fire()
		MelloUI:Fire("language", self.code)
	end

	function Lang:Choose(code)
		code = Known(code)
		local db = MelloUI.db
		if type(db) ~= "table" then
			return nil
		end
		-- (the game's own language chosen: no choice kept, so a client switched to another language follows it)
		local game = Known(type(GetLocale) == "function" and GetLocale() or nil)
		db.language = code ~= game and code or nil
		if code == self.code then
			return "live"
		end
		if code == self.ENGLISH or self.tables[code] or not loaded then
			self:Load()
			if self.code == code then
				self:Fire()
				return "live"
			end
		end
		return "reload"
	end
end

--------------------------------------------------------------------------------
-- A text's face (2.1.1; a player on a Russian client, 2026-11-05: Combat Text, the zone's name and the tracker's
-- headings in boxes). SetFont with one file makes a text that one face, and the letters it lacks draw as boxes. Every
-- text MelloUI gives a face takes it here, from any file:
--   MelloUI:SetFace(fs, face, size, flags[, object]) -> ok   false: the client cannot read the face's file (asked
--       of a font object, Fonts.lua's Glyph.Readable: a text's own SetFont answers false for every file no text
--       has worn yet, a good one too -- measured in the game, 2026-12-07); `object`: the font object whose other
--       alphabets it takes (nil: the text's own; GameFontNormal's when it has none)
--   MelloUI.FaceGlyphs  Modules/Fonts.lua's family side (its Glyph): the face for Latin (and Cyrillic where it has
--       those letters), the game's own faces for the other alphabets, the text's own look kept. Until it is in, or
--       on a client without families: SetFont.
-- (2.1.116; seen in a client started cold, 2026-12-06: "Error in module 'Chat' (OnEnable): FontString:SetText(): Font
-- not set") A text is never left without any font: one that had none and could not take its face yet (a string made
-- bare, the face's file not read at the login's first frames) wears `object`'s or GameFontNormal's own face until
-- the caller's next try, so writing to it is no error. SetFont, not SetFontObject: the text's colour, shadow and
-- alignment stay its own. The answer stays false: the face asked for is not on it.
--------------------------------------------------------------------------------

function MelloUI:SetFace(fs, face, size, flags, object)
	flags = type(flags) == "string" and flags or ""
	local glyphs = self.FaceGlyphs
	local done
	if glyphs then
		done = glyphs(fs, face, size, flags, object)
	else
		local ok, set = pcall(fs.SetFont, fs, face, size, flags)
		done = ok and set ~= false
	end
	if not done then
		local ok, has = pcall(fs.GetFont, fs)
		if ok and not Safe.IsSecret(has) and has == nil then
			local stand = type(object) == "table" and object or rawget(_G, "GameFontNormal")
			local okS, path, own = pcall(function() return stand:GetFont() end)
			if okS and type(path) == "string" and not Safe.IsSecret(path) then
				local okF, set = pcall(fs.SetFont, fs, path, size, flags)
				if not okF or set == false then
					pcall(fs.SetFont, fs, path, own, flags)   -- (a size the client refuses: the stand-in's own)
				end
			end
		end
	end
	return done
end

--------------------------------------------------------------------------------
-- Utilities
--------------------------------------------------------------------------------

local PREFIX = "|cff9b8cffMello|rUI: "

-- Everything printed is also kept (the last LOG_MAX lines, colour codes
-- stripped) for the copy window: /mellolog shows it in a text box that can
-- be selected and copied, so a dump travels as text instead of screenshots.
local LOG_MAX = 2000
local log = {}

-- MelloUI.printHold: while this counter is above 0, printed lines go to the
-- log only (/mellolog), not to the chat. The installer holds them while it
-- applies a setup, so a new player's chat gets its one summary line instead
-- of each module's own ("Font Style: ...", "Custom Sounds switched on ...").
-- Whoever raises it lowers it again, also on an error.
MelloUI.printHold = 0

-- A secret value (this client) prints as "[secret]": a format with one
-- secret argument would make the whole message secret and unindexable.
local function Printable(v)
	if Safe.IsSecret(v) then
		return "[secret]"
	end
	return v
end

function MelloUI:Print(msg, ...)
	-- (the languages, Core.lua's Languages section: a line the configurator or the installer prints, in the language in use)
	local Lang = MelloUI.Lang
	if Lang then
		msg = Lang.T(msg)
	end
	local n = select("#", ...)
	if n > 0 then
		local args = { ... }
		for i = 1, n do
			local v = Printable(args[i])
			-- a nil argument prints as nothing, never as a stray "%s ... nil"
			if v == nil then v = "" end
			args[i] = v
		end
		local ok, formatted = pcall(string.format, Printable(msg), unpack(args, 1, n))
		if ok then
			msg = formatted
		else
			-- a "[secret]" where a number was expected: the pieces, joined
			local parts = { tostring(Printable(msg)) }
			for i = 1, n do
				parts[#parts + 1] = tostring(args[i])
			end
			msg = table.concat(parts, " ")
		end
	end
	msg = tostring(Printable(msg))
	local hold = MelloUI.printHold
	if not (type(hold) == "number" and hold > 0) then
		print(PREFIX .. msg)
	end
	log[#log + 1] = (msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
	if #log > LOG_MAX then
		table.remove(log, 1)
	end
end

function MelloUI:ClearLog()
	wipe(log)
end

-- One game setting (a CVar) held at `want` while `on`, and the player's own
-- value given back when not (0.17.1, lifted from the damage meter's when the
-- swing timers needed the same: one way for every module that steps in for
-- a part of the game). The player's value is noted in db[savedKey] the first
-- time it is changed; keep savedKey in the module's `keep` (never in a
-- profile). Ask out of combat: the caller waits for the fight's end. Returns
-- true when it wrote the CVar.
--   MelloUI:HoldCVar(db, name, savedKey, on, want)
--   MelloUI:CVarText(name) -> the CVar's value as text (nil: unknown)
--   MelloUI:CVarHeldBy(name) -> the module holding it now, or nil (1.2.4:
--     read only, from the holds HoldCVar makes; Edit Layout's switches of
--     the game's features stand back from a held one)
function MelloUI:CVarText(name)
	local api = C_CVar
	if not (api and api.GetCVar) then
		return nil
	end
	local ok, v = pcall(api.GetCVar, name)
	return ok and Safe.Text(v) or nil
end

local cvarHolds = {}   -- [name] = { [a module's db] = true } while it holds the CVar (weak keys)

function MelloUI:HoldCVar(db, name, savedKey, on, want)
	local api = C_CVar
	if not (db and api and api.SetCVar) then
		return false
	end
	local holders = cvarHolds[name]
	if on then
		if not holders then
			holders = setmetatable({}, { __mode = "k" })
			cvarHolds[name] = holders
		end
		holders[db] = true
	elseif holders then
		holders[db] = nil
	end
	if on then
		local now = self:CVarText(name)
		if now ~= nil and now ~= want then
			if db[savedKey] == nil then
				db[savedKey] = now
			end
			pcall(api.SetCVar, name, want)
			return true
		end
	elseif db[savedKey] ~= nil then
		local saved = db[savedKey]
		db[savedKey] = nil
		pcall(api.SetCVar, name, saved)
		return true
	end
	return false
end

-- (2.1.78) One of the minimap's tracking types held off while `on`, as HoldCVar
-- holds a CVar: found by its filter (Enum.MinimapTrackingFilter), turned off
-- once, db[savedKey] noting that MelloUI turned it off, and turned on again only
-- then when the module lets go (one the player turned off stays off). Players
-- with Questie off, 2026-11-23: the minimap's blue quest areas are its always-on
-- Quest POIs tracking, not the questPOI CVar the world map asks. A client
-- without the type: nothing. Returns true when it changed the tracking.
--   MelloUI:HoldTracking(db, filterID, savedKey, on)
do
	local function Find(api, filterID)
		local ok, n = pcall(api.GetNumTrackingTypes)
		n = ok and Safe.Number(n) or 0
		for i = 1, n do
			local okF, f = pcall(api.GetTrackingFilter, i)
			if okF and type(f) == "table" and Safe.Value(f.filterID) == filterID then
				local okI, info = pcall(api.GetTrackingInfo, i)
				return i, (okI and type(info) == "table" and Safe.Value(info.active) == true) or false
			end
		end
		return nil
	end

	function MelloUI:HoldTracking(db, filterID, savedKey, on)
		local api = rawget(_G, "C_Minimap")
		if not (db and filterID and api and api.SetTracking and api.GetNumTrackingTypes and api.GetTrackingFilter
			and api.GetTrackingInfo) then
			return false
		end
		if not (on or db[savedKey]) then
			return false   -- (nothing held: not even looked for)
		end
		local index, active = Find(api, filterID)
		if not index then
			return false
		end
		if on then
			if active then
				db[savedKey] = true
				pcall(api.SetTracking, index, false)
				return true
			end
		else
			db[savedKey] = nil
			if not active then
				pcall(api.SetTracking, index, true)
				return true
			end
		end
		return false
	end
end

function MelloUI:CVarHeldBy(name)
	local mods, holders = self.db and self.db.modules, cvarHolds[name]
	if type(mods) ~= "table" or not holders then
		return nil
	end
	for db in pairs(holders) do
		for module, t in pairs(mods) do
			if t == db then
				return module
			end
		end
	end
	return nil
end

-- an error in a listener or a callback: to the game's error handler, and on
local function Report(err)
	local handler = geterrorhandler and geterrorhandler()
	if type(handler) == "function" then
		handler(err)
	end
end

--------------------------------------------------------------------------------
-- The settings bus (audit, 2026-09-24, rank 5): one path for "this changed",
-- where files hooked MelloUI's own functions (NotifySettingChanged,
-- SetModuleEnabled, Kit.SetParchment: a hook runs for every setting of every
-- module and can never be taken off) or kept a listener list per subject.
--
--   MelloUI:On(topic, fn, owner)  fn(...) is called with what the topic is
--                                 fired with (not the topic). One listener per
--                                 owner and topic: On again with the same
--                                 owner replaces its fn where it stands.
--                                 owner defaults to fn. Listeners run in the
--                                 order they came.
--   MelloUI:Off(owner[, topic])   that owner's listeners, of one topic or all
--   MelloUI:Fire(topic, ...)      every listener of the topic, each in its own
--                                 pcall: one that raises goes to the error
--                                 handler and the others still run. No table
--                                 is made per Fire. One added during a Fire
--                                 first runs on the next; one taken off
--                                 during it is not called any more.
--   MelloUI:Batch(fn, ...)        fn(...), with the 'setting' Fires raised
--                                 meanwhile held and fired after it, one per
--                                 module and key (its last value), in the
--                                 order first raised; the settings backup is
--                                 scheduled once at the end, not per setting
--                                 (the installer's apply engine). Batches
--                                 nest. fn's results are returned; an error
--                                 in fn is raised again once the held Fires
--                                 went out.
--   MelloUI:InBatch()             true while a Batch runs (its 'setting'
--                                 Fires held)
-- Topics, with what they carry:
--   "setting"      moduleName, key, value  end of NotifySettingChanged
--   "module"       moduleName, enabled     end of SetModuleEnabled (not before
--                                          login's start-up: the flag only)
--   "restart"      -                       end of RestartModules
--   "look:<area>"  on                      an area's kit look switched
--   "cover"        area, on                Kit:Cover
--   "parchment"    area, on                Kit:SetParchment
--   "border"       kind                    a Button / window Border changed
--   "fonts"        -                       the Font Style or a face changed
--   "scale"        reason                  "uiscale" | "editmode" (Core/Schedule.lua's watcher)
--   "editmode"     entering                Edit Mode entered (true) / left
--   "shell"        window                  a kit window shell was built
--   "palette"      -                       MelloUI.Palette or the Kit Colours changed
--                                          (fired after both are in place; a new
--                                          palette is a new table; a palette
--                                          switch fires it once, after 'border':
--                                          MelloUI:SetPalette)
--   "shade"        area, on, strength      an area's UI Shade switched or its
--                                          strength changed (Modules/KitShade.lua),
--                                          once its partners follow
--   "column"       -                     the column under the minimap re-laid
--   "drawn"        what                    (1.2.0) what an element draws round its
--                                          frame changed (a mover `box`): "chat",
--                                          the chat's own view put on or taken off
--   "partyroom"    -                       (2.1.58) Oldschool's frame set put on the
--                                          party or taken off it: the room its painting
--                                          needs changed (Group Frames lay the party again)
--   "whisperwindow" window                 (2.1.58) MelloUI_Chat's whisper window
--                                          built (once, at its first open)
--   "lootrolls"    event, rollID           (2.1.61) a group loot roll began or ended,
--                                          or the loot history changed (Widgets'
--                                          loot events: MelloUI.LootRolls reads them)
--   "where"        cont, x, y              the player's place for Route:WantWhere's
--                                          owners, from Route's tick every 2 s while
--                                          wanted, after 10 yd moved or a continent
--                                          change (all nil when lost)
--   "reminder"     key, active, up         a reminder's state changed
--                                          (Core/Reminders.lua): active =
--                                          wanted now, up = on the widget
--   "meter"        what, fight             the damage meter's history changed
--                                          (Modules/Meter.lua): "fight", the
--                                          new record / "clear"
--   "editmodelayout" what, name            a layout went into Edit Mode
--                                          (Core/EditModeLayout.lua): "put",
--                                          name (put in, made active) /
--                                          "active", name (a saved one made
--                                          active)
--   "editlayout"   showing, state          Edit Layout shown or not (Core/EditLayout.lua):
--                                          state "open" | "paused" | "closed"; on every
--                                          change of showing and on its close
--   "configurator" shown                   the configurator window shown or hidden
--                                          (0.17.0: the Fader shows every element
--                                          while it is open)
--   "mover"        what, entry, ...        the mover registry (the window places
--                                          below): ("registered", entry),
--                                          ("shown", entry, shown), ("released",
--                                          entry) when an Edit Layout session lets
--                                          go of an entry it held
--   "installer"    what, ...               the installer (Core/Installer.lua):
--                    "installed", setupKey                a setup went in
--                    "countdown", seconds, paused, why    the Keep countdown
--                    "kept"                               Keep pressed
--                    "reverted", reason, reloadOwed       back to 'Before
--                                          install' (reason "button",
--                                          "timeout" or "error")
--                    "revertFailed", reason, why          it could not be
--                                          put back (the restore point stays)
--------------------------------------------------------------------------------

do
	local topics = {}   -- [topic] = { fn = {}, owner = {}, n = 0, depth = 0, dirty = false }
	local batch = 0     -- Batch depth

	-- the slots taken off during a Fire are false until it ends: then the
	-- list closes up, in order
	local function Compact(t)
		local fns, owners, j = t.fn, t.owner, 0
		for i = 1, t.n do
			local fn = fns[i]
			if fn then
				j = j + 1
				fns[j], owners[j] = fn, owners[i]
			end
		end
		for i = j + 1, t.n do
			fns[i], owners[i] = nil, nil
		end
		t.n, t.dirty = j, false
	end

	function MelloUI:On(topic, fn, owner)
		assert(topic ~= nil and type(fn) == "function", "MelloUI:On(topic, fn, owner) needs a topic and a function")
		if owner == nil then
			owner = fn
		end
		local t = topics[topic]
		if not t then
			t = { fn = {}, owner = {}, n = 0, depth = 0, dirty = false }
			topics[topic] = t
		end
		local fns, owners = t.fn, t.owner
		for i = 1, t.n do
			if fns[i] and owners[i] == owner then
				fns[i] = fn
				return
			end
		end
		local n = t.n + 1
		t.n = n
		fns[n], owners[n] = fn, owner
	end

	local function OffIn(t, owner)
		local fns, owners = t.fn, t.owner
		for i = 1, t.n do
			if fns[i] and owners[i] == owner then
				fns[i], owners[i] = false, false
				t.dirty = true
			end
		end
		if t.dirty and t.depth == 0 then
			Compact(t)
		end
	end

	function MelloUI:Off(owner, topic)
		if owner == nil then
			return
		end
		if topic ~= nil then
			local t = topics[topic]
			if t then
				OffIn(t, owner)
			end
			return
		end
		for _, t in pairs(topics) do
			OffIn(t, owner)
		end
	end

	-- a Batch's held 'setting' Fires: parallel lists, and at[module][key] =
	-- its slot. Two kept (one filling while the other goes out), their
	-- tables reused from batch to batch.
	local function NewHold()
		return { n = 0, mod = {}, key = {}, val = {}, at = {} }
	end
	local held, spare = NewHold(), nil

	local function Hold(module, key, value)
		local h = held
		local byKey
		if module ~= nil and key ~= nil then
			byKey = h.at[module]
			if not byKey then
				byKey = {}
				h.at[module] = byKey
			end
			local i = byKey[key]
			if i then
				h.val[i] = value
				return
			end
		end
		local i = h.n + 1
		h.n = i
		h.mod[i], h.key[i], h.val[i] = module, key, value
		if byKey then
			byKey[key] = i
		end
	end

	function MelloUI:Fire(topic, ...)
		if batch > 0 and topic == "setting" then
			Hold(...)
			return
		end
		local t = topics[topic]
		if not t or t.n == 0 then
			return
		end
		t.depth = t.depth + 1
		local fns = t.fn
		for i = 1, t.n do   -- (the count as it was when the Fire began)
			local fn = fns[i]
			if fn then
				local ok, err = pcall(fn, ...)
				if not ok then
					Report(err)
				end
			end
		end
		t.depth = t.depth - 1
		if t.dirty and t.depth == 0 then
			Compact(t)
		end
	end

	local function Flush()
		local h = held
		if h.n == 0 then
			return
		end
		-- a listener may start a Batch of its own: it fills the other list
		held = spare or NewHold()
		spare = nil
		for i = 1, h.n do
			local module, key, value = h.mod[i], h.key[i], h.val[i]
			h.mod[i], h.key[i], h.val[i] = nil, nil, nil
			MelloUI:Fire("setting", module, key, value)
		end
		h.n = 0
		for _, byKey in pairs(h.at) do
			wipe(byKey)
		end
		spare = h
	end

	local function EndBatch(ok, ...)
		batch = batch - 1
		if batch == 0 then
			Flush()
		end
		if not ok then
			error((...), 0)
		end
		return ...
	end

	function MelloUI:Batch(fn, ...)
		batch = batch + 1
		return EndBatch(pcall(fn, ...))
	end

	function MelloUI:InBatch()
		return batch > 0
	end
end

--------------------------------------------------------------------------------
-- UI sounds (moved from the configurator, audit 2026-09-24: its sounds are
-- for every MelloUI window, and the configurator is being rebuilt). The soft
-- clicks made by Tools\make_ui_sounds.py; the game's own sounds if a file is
-- missing or while the Default skin shows (1.2.4); the Custom Sounds module's
-- own click when it is on (the set of the skin: Modern's, Oldschool's).
--   MelloUI:PlayUISound(kind)
--     the soft clicks:  "page", "tab", "check_on", "check_off"; "click" (a
--                       plain button: the same as "tab")
--     the game's own:   "option_on", "option_off" (its checkbox clicks),
--                       "menu_open", "menu_close", "menu_button" (the game
--                       menu's), "window_open", "window_close", "tick" (the
--                       chat's scroll button), "waypoint_set", "waypoint_clear",
--                       "bags_open", "bags_close" (the bag window by kind),
--                       "window_tab" (a game window's tab: Custom Sounds' row)
--                       "ready_check" (the Ready Check widget's alert)
--     the notice's:    "notice_track", "notice_arrive", "notice_learn",
--                       "notice_fail" (MelloUI:Announce, on the Master channel)
--     the user's own:   "marker" (Route's World Marker as it changes), "rare"
--                       (the Rare Alert: a rare spotted, on the Master channel)
--     each look's own:  "dungeon_call" (2.1.116: a Dungeon Call arriving; Modern's
--                       file, Oldschool's, the game's kit under the Default skin)
--     the talents':     "talent_spend", "talent_refund", "talent_apply",
--                       "talent_done", "talent_spec" (2.1.116: the book's
--                       Talents page, the game's own kits)
--     the book's turn:  "book_turn", "book_riffle2", "book_riffle3" (2.1.116:
--                       a leaf, a far jump's two or three; recordings)
-- Every MelloUI window plays its UI sounds through here, never PlaySound
-- itself (audit, 2026-09-24: Dynamic UI, Voice Over, the Quest List and the
-- mover each called it directly; Tools/lint/check_panels.py holds it).
--------------------------------------------------------------------------------

do
	local SOUND_PATH = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Sounds\\"
	-- file: MelloUI's own click, played first. kit: the SOUNDKIT name (alt:
	-- the one for a client without it), looked up when played -- played when
	-- there is no file or the file is missing. A kit-only kind is the game's
	-- sound the window played before, id for id; Custom Sounds' PlaySound hook
	-- swaps it as it does any game click.
	local SOUNDS = {
		-- (soft: MelloUI's own click, which the Default skin leaves to the game's kit, see PlayUISound)
		check_on  = { file = "check_on.ogg",  kit = "IG_MAINMENU_OPTION_CHECKBOX_ON", soft = true },
		check_off = { file = "check_off.ogg", kit = "IG_MAINMENU_OPTION_CHECKBOX_OFF", soft = true },
		tab       = { file = "tab.ogg",       kit = "IG_CHARACTER_INFO_TAB", soft = true },
		page      = { file = "page.ogg",      kit = "IG_MAINMENU_OPTION", soft = true },
		option_on      = { kit = "IG_MAINMENU_OPTION_CHECKBOX_ON" },
		option_off     = { kit = "IG_MAINMENU_OPTION_CHECKBOX_OFF" },
		menu_open      = { kit = "IG_MAINMENU_OPEN" },
		menu_close     = { kit = "IG_MAINMENU_CLOSE" },
		menu_button    = { kit = "IG_MAINMENU_OPTION" },
		window_open    = { kit = "IG_CHARACTER_INFO_OPEN" },
		window_close   = { kit = "IG_CHARACTER_INFO_CLOSE" },
		window_tab     = { kit = "IG_CHARACTER_INFO_TAB" },   -- (2.1.54: Custom Sounds' Window Tab row's Play)
		tick           = { kit = "U_CHAT_SCROLL_BUTTON" },
		waypoint_set   = { kit = "UI_MAP_WAYPOINT_CLICK_TO_PLACE", alt = "IG_MAINMENU_OPTION_CHECKBOX_ON" },
		waypoint_clear = { kit = "UI_MAP_WAYPOINT_REMOVE", alt = "IG_MAINMENU_OPTION_CHECKBOX_OFF" },
		-- the on-screen notice's chimes (Core/Notice.lua): Route's own from
		-- before, on the Master channel as they were
		notice_track   = { kit = "UI_MAP_WAYPOINT_SUPER_TRACK_ON", alt = "UI_MAP_WAYPOINT_CLICK_TO_PLACE", channel = "Master" },
		notice_arrive  = { kit = "UI_MAP_WAYPOINT_SUPER_TRACK_OFF", alt = "IG_QUEST_LIST_COMPLETE", channel = "Master" },
		notice_learn   = { kit = "UI_MAP_WAYPOINT_CLICK_TO_PLACE", alt = "IG_MAINMENU_OPTION_CHECKBOX_ON", channel = "Master" },
		notice_fail    = { kit = "UI_MAP_WAYPOINT_REMOVE", alt = "IG_QUEST_LOG_ABANDON_QUEST", channel = "Master" },
		-- Route's World Marker as it changes (0.18.4, user 2026-10-04): a new
		-- destination, the far beacon into the near look over the place and
		-- back -- the user's own sound (their SFX library: Quest_TrackChange_01)
		marker         = { file = "SFX\\Quest_TrackChange.ogg", kit = "UI_RUNECARVING_CLOSE_MAIN_WINDOW", alt = "UI_MAP_WAYPOINT_CLICK_TO_PLACE" },
		-- the Rare Alert (0.18.5, user 2026-10-04): a rare just spotted -- the
		-- user's own sound (their SFX library: Alert/RareMob/RareMob_Ward_01),
		-- on the Master channel as the notice's chimes, so it is heard
		rare           = { file = "SFX\\RareMob_Ward.ogg", kit = "RAID_WARNING", alt = "UI_MAP_WAYPOINT_SUPER_TRACK_ON", channel = "Master" },
		-- the bag window by kind (0.19.0): the game's own bag sounds, as its
		-- bag window played them
		bags_open      = { kit = "IG_BACKPACK_OPEN" },
		bags_close     = { kit = "IG_BACKPACK_CLOSE" },
		-- the Ready Check widget (0.19.4): the game's box stays away while it
		-- is on, so its alert, as the box's OnShow played it (Custom Sounds'
		-- hook swaps in its bell)
		ready_check    = { kit = "READY_CHECK" },
		-- (2.1.116) a Dungeon Call arriving (MelloUI_DungeonCall; the user's picks of 2026-12-03: Modern's "3", a
		-- fanfare and a crowd's charge; Oldschool's "C", war drums and the same charge): each look its own sound
		-- (skinned: Oldschool's `oldschool` file, the Default skin the game's kit: the queue horn, the user's "C",
		-- heard in game 2026-12-04), on the Master channel so it is heard
		dungeon_call   = { file = "SFX\\Modern_DungeonCall.ogg", oldschool = "SFX\\DungeonCall.ogg",
			kit = "PVP_THROUGH_QUEUE", alt = "RAID_WARNING", channel = "Master", skinned = true },
		-- (2.1.116) the book's Talents page (MelloUI_Book): the game's own talent sounds, as its talent window plays
		-- them (a rank learned, one taken back, Apply Changes, the change done, another spec activated)
		talent_spend   = { kit = "UI_CLASS_TALENT_NODE_SPEND", alt = "IG_MAINMENU_OPTION_CHECKBOX_ON" },
		talent_refund  = { kit = "UI_CLASS_TALENT_NODE_REFUND", alt = "IG_MAINMENU_OPTION_CHECKBOX_OFF" },
		talent_apply   = { kit = "UI_CLASS_TALENT_APPLY_CHANGES", alt = "IG_MAINMENU_OPTION" },
		talent_done    = { kit = "UI_CLASS_TALENT_APPLY_COMPLETE", alt = "IG_MAINMENU_OPTION" },
		talent_spec    = { kit = "UI_CLASS_TALENT_SPEC_ACTIVATE", alt = "IG_MAINMENU_OPTION" },
		-- (2.1.116) the book's page turn (MelloUI_Book/BookTurn.lua; the user's picks of 2026-12-06, "T2, R3"): one
		-- leaf, then two or three leaves of a far jump, each slap on its leaf's landing -- a CC0 recording
		-- (pierreluclandry, Freesound 840192) cut to the leaf by the sketch's rec_cut.py
		book_turn      = { file = "SFX\\Book_PageTurn.ogg", kit = "IG_ABILITY_PAGE_TURN", alt = "IG_MAINMENU_OPTION" },
		book_riffle2   = { file = "SFX\\Book_PageRiffle2.ogg", kit = "IG_ABILITY_PAGE_TURN", alt = "IG_MAINMENU_OPTION" },
		book_riffle3   = { file = "SFX\\Book_PageRiffle3.ogg", kit = "IG_ABILITY_PAGE_TURN", alt = "IG_MAINMENU_OPTION" },
	}
	for _, sound in pairs(SOUNDS) do
		if sound.file then
			sound.path = SOUND_PATH .. sound.file
		end
		if sound.oldschool then
			sound.oldPath = SOUND_PATH .. sound.oldschool
		end
	end

	-- a kind that plays another's sound, so Custom Sounds swaps it the same way
	-- (1.2.4, user 2026-10-24: Dungeon Info's and the Map's plain buttons asked
	-- for "click", which no kind answered, and were silent)
	local SAME_AS = { click = "tab" }

	function MelloUI:PlayUISound(kind)
		kind = SAME_AS[kind] or kind
		local sound = SOUNDS[kind]
		if not sound then
			return
		end
		-- the Custom Sounds module, when it is on, plays its own click instead (2.1.45: or the player's pick, Your
		-- Sounds; "game" when the pick is the game's own: the kit, never MelloUI's file)
		local custom = self.PlayCustomUISound and self:PlayCustomUISound(kind)
		if custom == true then
			return
		end
		-- (1.2.4, the user, 2026-10-28: "The Default Profile should use games own sounds so nothing changes there")
		-- while the sound set is the game's own (the Default skin: Custom Sounds' SoundSet, its one answer) MelloUI's
		-- soft clicks give way to the kit they stand for: the game's own click (Custom Sounds, which plays nothing
		-- then, leaves the kit be)
		local game = custom == "game" or (sound.soft and self.SoundSet and self:SoundSet() == "game")
		local path = sound.path
		-- (2.1.116) a sound of each look's own (skinned): Oldschool's file, the Default skin's the game's kit
		if sound.skinned and self.Skin then
			local skin = self.Skin.Current()
			game = game or skin == "default"
			path = skin == "oldschool" and sound.oldPath or path
		end
		if path and not game then
			local ok, played = pcall(PlaySoundFile, path, sound.skinned and sound.channel or "SFX")
			if ok and played then
				return
			end
		end
		local kit = SOUNDKIT and (SOUNDKIT[sound.kit] or (sound.alt and SOUNDKIT[sound.alt]))
		if kit and sound.channel then
			PlaySound(kit, sound.channel)
		elseif kit then
			PlaySound(kit)
		end
	end

	-- (2.1.52) the game's own sound for one of its messages, played as its error frame would have played it with the
	-- line -- for a line MelloUI shows another way (Core/QuestMoments.lua). Its voice line first, else its sound kit;
	-- Custom Sounds' PlaySound hook swaps it as it does any. Plain numbers only (a secret plays nothing)
	function MelloUI:PlayGameSound(kit, voiceID)
		local Num = self.Safe.Number
		local sounds = rawget(_G, "C_Sound")
		if Num(voiceID) and sounds and sounds.PlayVocalErrorSound then
			pcall(sounds.PlayVocalErrorSound, voiceID)
		elseif Num(kit) then
			pcall(PlaySound, kit)
		end
	end
end

--------------------------------------------------------------------------------
-- The game's screen (2.1.53). THE RULE (the user, 2026-11-15, after the Quest
-- Moments played between Offhand's two screens: "we have fixed that but we
-- didnt make it a rule for future animations to follow the same rule"): every
-- animation, and every place MelloUI picks by the screen's middle -- a moment,
-- what centres on the character, an element's place before the player gave it
-- one -- goes by the game's screen, never by the whole UI's middle. With
-- Offhand the UI spans two screens and its middle is the gap between them.
--   MelloUI:PlayArea() -> left, bottom, width, height (UIParent's units): for a
--       place that is worked out (a moment's middle)
--   MelloUI:PlayPoint(frame, point, rel, x, y): an anchor -- `point` of the
--       frame on the game's screen's `rel` (default: point), x, y from it;
--       the frame's other points cleared
-- Core/Integrations.lua has what stands behind them (Offhand's main screen
-- while it runs with its switch on); before it has loaded, and in a world
-- without it, the game's screen is the UI whole. Tools/lint/check_panels.py's
-- "screen-middle" fails on a new place taken from the UI's middle.
--------------------------------------------------------------------------------

function MelloUI:PlayArea()
	local I = rawget(self, "Integrations")
	if I and I.PlayArea then
		return I.PlayArea()
	end
	return 0, 0, UIParent:GetWidth(), UIParent:GetHeight()
end

function MelloUI:PlayPoint(frame, point, rel, x, y)
	local I = rawget(self, "Integrations")
	if I and I.PlayPoint then
		return I.PlayPoint(frame, point, rel, x, y)
	end
	frame:ClearAllPoints()
	frame:SetPoint(point, UIParent, rel or point, x or 0, y or 0)
end

--------------------------------------------------------------------------------
-- Keys while hovered (2.1.65; a player on Discord, 2026-11-21, of a quest on
-- the map: "Holding shift doesnt expand the quest when you are already
-- hovering the quest ... it only works when you move your cursor of the icon
-- and back on"). A tooltip that reads Shift, Ctrl or Alt as it is drawn is
-- drawn again the moment one goes down or up while the mouse stays on its
-- frame: one way for every such hover, never a copy per tooltip.
--   MelloUI:WatchKeys(frame, redraw)  from the frame's OnEnter (or the call
--       that shows its tooltip): redraw(frame, key, down) at each modifier
--       change while the mouse is on it (key: the game's "LSHIFT", "RCTRL",
--       ...; down: 1 or 0)
--   MelloUI:UnwatchKeys(frame)        from its OnLeave; also run by itself on
--       the frame's OnLeave and OnHide (hooked once a frame) and at a key once
--       the frame is out of sight
-- One event frame, made at the first hover; MODIFIER_STATE_CHANGED registered
-- only while a frame is watched (nothing at login, no poll). One frame at a
-- time: the mouse is on one.
--------------------------------------------------------------------------------

do
	local events, owner, redraw
	local hooked = setmetatable({}, { __mode = "k" })   -- [frame] = true: Stop hooked on its OnLeave and OnHide
	local stopShared

	local function Stop(frame)
		if frame ~= nil and frame ~= owner then
			return
		end
		owner, redraw = nil, nil
		if events then
			events:UnregisterEvent("MODIFIER_STATE_CHANGED")
		end
	end

	local function OnKey(_, _, key, down)
		local frame, fn = owner, redraw
		if not (frame and fn and frame:IsVisible()) then
			return Stop()
		end
		fn(frame, key, down)
	end

	function MelloUI:WatchKeys(frame, fn)
		if type(frame) ~= "table" or type(fn) ~= "function" or not frame.IsVisible then
			return
		end
		local scope = MelloUI.CorePerf
		scope = scope and scope.Shared and scope.SetScript and scope.HookScript and scope or nil
		if not events then
			events = CreateFrame("Frame")
			if scope then
				scope.SetScript(events, "OnEvent", OnKey)
			else
				events:SetScript("OnEvent", OnKey)
			end
		end
		if not hooked[frame] and frame.HookScript then
			hooked[frame] = true
			stopShared = stopShared or (scope and scope.Shared("the hovered frame's key watch let go", Stop, "script"))
				or Stop
			if scope then
				scope.HookScript(frame, "OnLeave", stopShared)
				scope.HookScript(frame, "OnHide", stopShared)
			else
				frame:HookScript("OnLeave", Stop)
				frame:HookScript("OnHide", Stop)
			end
		end
		owner, redraw = frame, fn
		events:RegisterEvent("MODIFIER_STATE_CHANGED")
	end

	function MelloUI:UnwatchKeys(frame)
		Stop(frame)
	end
end

--------------------------------------------------------------------------------
-- Window places: one store, one mover registry and one keep-on-screen for
-- every element MelloUI moves (audit, 2026-09-24, rank 6: the whisper popups,
-- the Route arrow, the Voice Over overlay and the copy window each dragged
-- themselves and kept their place their own way). Core keeps the
-- registration, the store, the put-backs and the pending changes of an Edit
-- Layout session (0.15.0: Edit Layout, Core/EditLayout.lua and its files, is
-- THE one place to move things; the old Unlock the Windows mode and its
-- provider went with it), so all of it works with UI Modifications off.
--
--   MelloUI:RegisterMover(frame, handle, opts) -> entry
--       handle (default: the frame) is what the plain drag takes. opts, all
--       optional:
--         key        its place in the store (default: the frame's name; no
--                    key, no saved place)
--         anchor     the frame's point that is saved, held to the same point
--                    of the screen ("TOPRIGHT": it grows down and left from
--                    there); nil: BOTTOMLEFT to the screen's CENTER
--         default    function(frame) -> placed[, line]: lays its standard
--                    place (a Reset's preview, a window with no anchor);
--                    false and a line when it cannot (a Reset prints it)
--         save       function(frame[, pos]): a window that keeps its own
--                    place (the Quest Tracker): called on a plain drag's
--                    release and at Edit Layout's Save (with the pending
--                    place, its anchor's form), the store untouched
--         reset      function(): its own settings back, for such a window
--         min, max   the wheel's scale range; base: its 100 %
--         with       a frame, a list of frames, or a function returning
--                    either (looked up when needed: the Quest List beside
--                    the world map is made on the map's first show), kept on
--                    the screen with it (they move with it)
--         plainDrag  "always": dragged by its handle at any time (while
--                    Edit Layout shows only a "tool"'s); false (default; the
--                    old "unlocked" too): moved in Edit Layout only
--       and Edit Layout's (0.15.0):
--         label      the plate's name ("Quest Tracker"); default: the key,
--                    else the frame's name
--         page       the Configurator page its "All options >" opens (a
--                    module name, as MelloUI:OpenConfig takes)
--         group      "own" (default) | "window" | "hud" | "tool" (never a
--                    plate, never in Reset all or the change count)
--         category   (1.2.4) its group in Edit Layout's Elements list:
--                    "frames" | "bars" | "combat" | "text" | "quests" |
--                    "chat" | "windows" | "misc" (default: "windows" for
--                    the "window" group, else "misc"; Edit Mode's systems
--                    are sorted by the bridge)
--         placeholder true (its own size) or { w, h } (UI units): a plate
--                    even while it is hidden or 0 x 0, at its anchored place
--         visible    function(entry) -> shown: the plate's own test (default:
--                    the frame shown)
--         follow     true: the game lays it out again (the panel manager,
--                    the bag layout, Edit Mode): its place is put back after
--                    anyone else's SetPoint / SetScale and after
--                    UpdateUIPanelPositions / UpdateContainerFrameAnchors
--                    (post-hooks only), a protected one in combat after the
--                    fight; its own scale noted as its 100 % (base) at the
--                    registration and whenever someone else scales it
--         resize     false: no size change in Edit Layout
--         locked     function(entry) -> reason | nil: shown, not movable
--                    (in Edit Layout, and by its plain drag)
--         note       function(entry) -> text | nil: a line in its box
--         resetLabel its box's Reset text (default "Reset")
--         when       function(entry) -> live: its place kept and its plate
--                    shown only while true (a module's element: while that
--                    module is on)
--         waiting    function(entry) -> waits: true while it stands on a
--                    place of its own the store has not taken in yet (the
--                    Route arrow's from before 0.14): Reset all resets it
--                    too, so its reset lets that place go
--         box        (0.20.3) function(entry) -> l, b, r, t | nil: the rect
--                    it draws (screen px, as Safe.ScreenRect), when the
--                    frame's own rect is not that (the minimap's cluster):
--                    EntryRect gives it, MoveEntry moves the frame as far as
--                    it, so the plate, the snapping and the drag go by it;
--                    a saved place keeps it on the screen, and the frame is
--                    clamped to the screen by it (the game's clamp insets
--                    replaced, theirs put back while it gives none)
--       The entry holds all of these (resize a boolean, group always set,
--       label always a string when it has a key or a name) and `moving`
--       ("plain" or Edit Layout's "layout"), `placing` and `scaling` (held
--       while Core or Edit Layout lays it: its post-hooks stand back). A
--       frame registered again gets its first entry back. A saved place is
--       put back at once and on every show (not for a `save` window), and on
--       a UI Scale change for the shown ones ("scale" topic, reason
--       "uiscale"). Every entry's OnShow / OnHide are hooked, so set them
--       BEFORE registering (SetScript drops hooks).
--   MelloUI:SavePosition(key, frame[, scale]) -> saved
--       the frame's place under key: hung by its entry's anchor (else by the
--       screen's point), from the side of the screen it stands in (1.2.4:
--       the third its middle is in -- an anchored one's: its anchor corner --
--       across and down, as Edit Mode keeps a frame); scale: a number is
--       kept with it (to a hundredth), false drops it, nil leaves it.
--       Always the store; a key an Edit Layout session holds leaves the
--       session (the outside write wins: LayoutSession.Release)
--   MelloUI:ForgetPosition(key)          the same rule
--   MelloUI:RestorePosition(key, frame) -> placed[, "combat"]
--       the saved scale, then the place, kept on the screen; false when
--       nothing is saved, or for a protected frame in combat
--   MelloUI:GetPosition(key) -> { point, relPoint, x, y, scale } or nil
--       point nil = BOTTOMLEFT, relPoint nil = CENTER; x, y in the frame's
--       own units (a place saved before 1.2.4: the frame's BOTTOMLEFT from
--       the screen's CENTER, or its anchor from the same point; it loads as
--       it is). While a session holds the key: its pending place (nil
--       for a pending reset), so every put-back places pending values
--       without knowing it. Read only: change it through Save / Forget.
--       (A reset is Edit Layout's: LayoutSession.Reset, then Commit.)
--   MelloUI:MeasurePlace(frame[, anchor]) -> point, relPoint, x, y | nil
--       (1.2.4, el-12) the store's measure of a frame, for an owner that
--       keeps its place in its own settings (the Quest Tracker): hung by
--       anchor (else the screen's point), from the side of the screen it
--       stands in; the points always named; nil when it cannot be read
--   MelloUI:MoverEntries()             the entries, in registration order
--   MelloUI:AddMoverHandle(frame, handle) -> added
--       one more handle a registered plainDrag "always" frame is dragged by
--       (the widget column's rows, 0.16.0); its drag as the first handle's
--   MelloUI:MoverEntry(frame) -> entry | nil
--   MelloUI:EntryLive(entry) -> live       its `when` true, the frame not forbidden
--   MelloUI:EntryWaiting(entry) -> waits   its `waiting` true
--   MelloUI:EntryShown(entry) -> shown     its `visible`, else IsShown (secret: false)
--   MelloUI:EntryRect(entry) -> l, b, w, h
--       UIParent units, nil when anything reads secret or not finite; its
--       `box` while that gives a rect (MoveEntry's l, b are then the box's). A
--       hidden frame with no rect (and a 0 x 0 one with a placeholder) is
--       measured from its first anchor: the relative frame's rect (the
--       screen, or any frame whose rect reads plainly), the offsets and its
--       size (the placeholder's when 0), in its scale
--   MelloUI:EntryBase(entry) -> scale      its 100 %: base when a plain positive number, else 1
--   MelloUI:MoveEntry(entry, l, b) -> ok   BOTTOMLEFT to the screen's BOTTOMLEFT
--       at l, b (UI units), in the frame's own units; the Raw methods,
--       `placing` held; false (nothing done) for a protected frame in combat
--   MelloUI:ClampEntry(entry) -> changed  a `box` entry's clamp laid again
--       (what it draws changed size round its frame)
--   MelloUI:ScaleEntry(entry, scale) -> ok the scale (Kit:SetFrameScale with
--       the Raw SetScale), `scaling` held; the same combat rule
--   MelloUI:PlaceEntryAt(entry, point, relTo, relPoint, x, y) -> ok
--       any anchor (Edit Mode's place), the Raw methods, `placing` held
--   MelloUI:AddMoverSource(fn)            fn() registers what its owner has
--       that is not registered yet (idempotent; Edit Layout runs every
--       source at each open and resume: the first-open rule, nothing made
--       at login); MelloUI:MoverSources() -> the list, in the order they came
--   MelloUI:EditingLayout() -> false      Core/EditLayout.lua's own answers
--       while Edit Layout shows; the plain drags wait meanwhile (not a
--       "tool"'s)
--   MelloUI:EditSession() -> nil          (2.1.85) Core/EditLayout.lua's own names the feature whose own session
--       shows (a mover's opts.session, StartEditLayout's scope); EditingLayout() answers false then
--   MelloUI:FitOnScreen(frame, extraRects) -> moved, dx, dy
--       a laid-out frame moved (its points shifted) just enough to be on
--       the screen, together with extraRects (a frame or a list of frames
--       that move with it; hidden ones do not count); one larger than the
--       screen keeps its top-left corner on it. dx, dy in its own units.
--   MelloUI.LayoutSession                 Edit Layout's pending changes (below)
-- Edit Mode's systems are moved and scaled only through their plain
-- <Method>Base methods (Raw), their SetPoint / SetScale post-hooked.
-- The bus's "mover" topic: ("registered", entry) at a registration,
-- ("shown", entry, shown) from each entry's OnShow / OnHide, ("released",
-- entry) when a session lets go of an entry it held (Save, Discard,
-- Abandon, Drop, Release): an owner that waited re-lays it then.
-- The store is UI Modifications' `positions` setting, which is in its
-- settings whether the module is on or off, so profiles and share strings
-- carry every place. Nothing is made or hooked
-- until an element registers (the 'scale' listener aside: one entry on the
-- bus); the follow hooks' after-combat frame is made the first time a put-
-- back waits for a fight's end.
--
-- The session (MelloUI.LayoutSession; in memory only, never saved). Only Edit
-- Layout's own paths write it (Set, Reset); SavePosition and ForgetPosition
-- always write the store.
--   Begin(onEnd) -> began                 a session on the store table as it
--                                         is now; onEnd(reason, n) once at its
--                                         end: "saved" (n changes), "discarded",
--                                         "abandoned" (n: why)
--   Active() -> active                    false once the store table is not the
--                                         one it began on (abandoned first)
--   Touch(entry) -> rec                   the first touch: its snapshot (every
--                                         point, the scale, shown), its follow
--                                         hook; entries of one key share a record
--                                         (each element's own snapshot kept)
--   Set(entry[, scale])                   its rect now, by its anchor, as its
--                                         pending place (scale as SavePosition's:
--                                         nil keeps the one it has; dropped at
--                                         exactly the 100 % it names)
--   Hang(entry)                           hung by its anchor from the pending
--                                         place, kept on the screen
--   Reset(entry)                          the pending reset: its base scale, the
--                                         preview (its default; a followed game
--                                         window without one closed), its reset
--                                         called only at Save
--   ResetAll() -> n                       Reset for every live entry but a "tool"'s
--                                         with a stored, pending or waiting place,
--                                         and every live `save` entry, once per key
--   Holds(entry), Pos(entry), IsReset(entry), Count(), Touched() -> entries
--   Differs(entry) -> bool                its change counts in Count() (a reset,
--                                         or a place unlike the stored one, else
--                                         its snapshot's; moved back: false)
--   Drop(entry)                           out of it, put back from its snapshot
--   Release(entry)                        out of it, not put back
--   Commit() -> saved, n                  Save: the session off FIRST, then in
--                                         one Batch the keyed places into the
--                                         store (a reset forgets and calls its
--                                         reset), each `save`'s save(frame, pos)
--                                         or reset; "released" for each
--   Discard()                             put back from the snapshots, the last
--                                         touched first (unreadable: the store,
--                                         else its default); no 'setting'
--   Abandon(reason)                       ended with NO put-back from the
--                                         snapshots where the store can place:
--                                         a profile load (RestartModules), the
--                                         installer, a replaced store
-- Every touched entry is held where its pending place says while the session
-- is active: its SetPoint / SetScale post-hooks hang it again after anyone
-- else's call (idle outside a session, guarded by `placing`). Owners that lay
-- their element from their own settings wait while it Holds it and lay it
-- again on "released".
--------------------------------------------------------------------------------

do
	local Num = Safe.Number
	local Finite = Safe.Finite
	local Secret = Safe.IsSecret
	local POSITIONS_MODULE = "UIModifications"

	-- where a point sits on its frame: 0 left / bottom .. 1 right / top
	local POINT_X = { TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0, TOP = 0.5, CENTER = 0.5, BOTTOM = 0.5,
		TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1 }
	local POINT_Y = { TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 0.5, CENTER = 0.5, RIGHT = 0.5,
		BOTTOMLEFT = 0, BOTTOM = 0, BOTTOMRIGHT = 0 }
	local GROUPS = { own = true, window = true, hud = true, tool = true }

	local entries = {}                 -- in registration order
	local byFrame, byKey, byHandle = {}, {}, {}
	local sources = {}                 -- MelloUI:AddMoverSource's, in the order they came

	local LayoutSession = {}
	MelloUI.LayoutSession = LayoutSession
	-- the session while one runs: { store = the positions table it began on,
	-- onEnd, recs = { rec, ... } (first touch first), byEntry = { [entry] =
	-- rec }, byKey = { [key] = rec } }; rec = { entry, pos, reset, snap }
	local session = nil
	local Held, Later   -- (below)

	-- the one table of places, looked up each time (a profile load puts a
	-- new one there); create: made when missing
	local function Positions(create)
		local db = MelloUI.db
		local modules = db and db.modules
		if type(modules) ~= "table" then
			return nil
		end
		local um = modules[POSITIONS_MODULE]
		if type(um) ~= "table" then
			if not create then
				return nil
			end
			if MelloUI.modules[POSITIONS_MODULE] then
				um = MelloUI:GetModuleDB(POSITIONS_MODULE)
			else
				um = {}
				modules[POSITIONS_MODULE] = um
			end
		end
		local positions = um.positions
		if type(positions) ~= "table" then
			if not create then
				return nil
			end
			positions = {}
			um.positions = positions
		end
		return positions
	end

	-- the store's own entry for a key (never the pending one)
	local function Stored(key)
		local positions = key ~= nil and Positions(false)
		local pos = positions and positions[key]
		return type(pos) == "table" and pos or nil
	end

	-- written through the setting path, as every setting
	local function Written(positions)
		MelloUI:NotifySettingChanged(POSITIONS_MODULE, "positions", positions)
	end

	-- Edit Mode's own SetPoint / ClearAllPoints / SetScale / Hide on its
	-- systems leave tainted state behind when called from here (the damage
	-- meter's fight timer then failed on its secret combat duration, user
	-- 2026-09-23); the plain methods it kept aside (<Method>Base) are used
	-- where a frame has them. A frame without the overrides answers with its own.
	local function Raw(frame, method)
		return frame[method .. "Base"] or frame[method]
	end

	-- a protected frame in combat cannot be moved or scaled by an addon
	local function Locked(frame)
		if not (InCombatLockdown and InCombatLockdown()) then
			return false
		end
		local ok, protected = pcall(frame.IsProtected, frame)
		return ok and not Secret(protected) and protected and true or false
	end

	-- left, bottom, width, height in the frame's own units; nil when any
	-- reads secret or is missing
	local function Rect(frame)
		local ok, l, b, w, h = pcall(frame.GetRect, frame)
		if not ok then
			return nil
		end
		l, b, w, h = Num(l), Num(b), Num(w), Num(h)
		if not (l and b and w and h) then
			return nil
		end
		return l, b, w, h
	end

	local function Size(frame)
		local ok, w, h = pcall(frame.GetSize, frame)
		if not ok then
			return nil
		end
		return Num(w), Num(h)
	end

	-- the frame's effective scale, and the screen's scale and size (in its
	-- units); nil when any cannot be read plainly
	local function Screen(frame)
		local okS, fs = pcall(frame.GetEffectiveScale, frame)
		local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
		local okP, sw, sh = pcall(UIParent.GetSize, UIParent)
		fs, us = okS and Num(fs), okU and Num(us)
		sw, sh = okP and Num(sw), okP and Num(sh)
		if not (fs and us and sw and sh) or fs <= 0 or us <= 0 or sw <= 0 or sh <= 0 then
			return nil
		end
		return fs, us, sw, sh
	end

	-- (0.20.3) an entry's `box` (its option: the rect it draws, screen px) against its frame's rect, the frame's own
	-- units: box - frame on each side (left, bottom, right, top); nil without one, or while it gives none
	local function BoxInsets(entry)
		local box = type(entry) == "table" and entry.box
		local frame = box and entry.frame
		if not frame then
			return nil
		end
		local ok, bl, bb, br, bt = pcall(box, entry)
		if not ok then
			Report(bl)
			return nil
		end
		bl, bb, br, bt = Finite(bl), Finite(bb), Finite(br), Finite(bt)
		local fs = Screen(frame)
		local l, b, w, h = Rect(frame)
		if not (bl and bb and br and bt and fs and l) or w <= 0 or h <= 0 or br <= bl or bt <= bb then
			return nil
		end
		return bl / fs - l, bb / fs - b, br / fs - (l + w), bt / fs - (b + h)
	end
	local ClampToBox   -- (below: a `box` entry's frame clamped to the screen by its box)

	-- How far a box (in pixels) must move to be on a screen of sw x sh
	-- pixels (user 2026-09-24: "UI Scaling Break the UI"): past the right or
	-- the bottom it comes in; one larger than the screen keeps its left and
	-- top edges on it.
	local function Pull(left, bottom, right, top, sw, sh)
		local dx, dy = 0, 0
		if right > sw then
			dx = sw - right
		end
		if left + dx < 0 then
			dx = -left
		end
		if bottom < 0 then
			dy = -bottom
		end
		if top + dy > sh then
			dy = sh - top
		end
		return dx, dy
	end

	-- a box (pixels) grown by a shown frame's rect
	local function Grow(extra, left, bottom, right, top)
		if type(extra) ~= "table" or not extra.GetRect then
			return left, bottom, right, top
		end
		local okV, shown = pcall(extra.IsShown, extra)
		if not okV or Secret(shown) or not shown then
			return left, bottom, right, top
		end
		local okS, es = pcall(extra.GetEffectiveScale, extra)
		es = okS and Num(es)
		local l, b, w, h = Rect(extra)
		if not (es and l) or es <= 0 or w <= 0 or h <= 0 then
			return left, bottom, right, top
		end
		l, b = l * es, b * es
		return math.min(left, l), math.min(bottom, b), math.max(right, l + w * es), math.max(top, b + h * es)
	end

	-- extras: a frame, or a list of frames
	local function Union(extras, left, bottom, right, top)
		if type(extras) ~= "table" then
			return left, bottom, right, top
		end
		if extras.GetRect then
			return Grow(extras, left, bottom, right, top)
		end
		for i = 1, #extras do
			left, bottom, right, top = Grow(extras[i], left, bottom, right, top)
		end
		return left, bottom, right, top
	end

	-- an entry's `with`: a frame or a list, or a function's answer (looked up
	-- now: the Quest List is made on the map's first show)
	local function WithOf(entry)
		local with = entry and entry.with
		if type(with) == "function" then
			local ok, got = pcall(with, entry)
			return (ok and type(got) == "table") and got or nil
		end
		return with
	end

	-- The offsets that keep a frame of w x h (its own units) on the screen
	-- when it is hung by `point` from the screen's `relPoint` at x, y. Its
	-- extras are measured where they are now, against the frame where it is
	-- now (they move with it), before its anchors go.
	local function FitOffsets(frame, point, relPoint, x, y, w, h, extras, entry)
		local fs, us, sw, sh = Screen(frame)
		if not fs or not w or not h or w <= 0 or h <= 0 then
			return x, y
		end
		local SW, SH = sw * us, sh * us
		local left = POINT_X[relPoint] * SW + (x - POINT_X[point] * w) * fs
		local bottom = POINT_Y[relPoint] * SH + (y - POINT_Y[point] * h) * fs
		local right, top = left + w * fs, bottom + h * fs
		-- (0.20.3) an entry with a `box`: its box kept on the screen, not the frame's whole rect
		local il, ib, ir, it = BoxInsets(entry)
		if il then
			left, bottom, right, top = left + il * fs, bottom + ib * fs, right + ir * fs, top + it * fs
		end
		if extras ~= nil then
			local l, b, cw, ch = Rect(frame)
			if l and cw > 0 and ch > 0 then
				local cl, cb = l * fs, b * fs
				local cr, ct = cl + cw * fs, cb + ch * fs
				local ul, ub, ur, ut = Union(extras, cl, cb, cr, ct)
				left, bottom, right, top = left + (ul - cl), bottom + (ub - cb), right + (ur - cr), top + (ut - ct)
			end
		end
		local dx, dy = Pull(left, bottom, right, top, SW, SH)
		return x + dx / fs, y + dy / fs
	end

	-- every point of a frame moved by dx, dy (its own units), its anchoring
	-- kept; the points read into these lists, emptied after
	local sP, sRel, sRP, sX, sY = {}, {}, {}, {}, {}
	local function Shift(frame, dx, dy)
		local okN, n = pcall(frame.GetNumPoints, frame)
		n = okN and Num(n)
		if not n or n < 1 then
			return false
		end
		local plain = true
		for i = 1, n do
			local ok, p, rel, rp, x, y = pcall(frame.GetPoint, frame, i)
			if not ok or Secret(p) or Secret(rel) or Secret(rp) or Secret(x) or Secret(y) then
				plain = false
			else
				sP[i], sRel[i], sRP[i], sX[i], sY[i] = p, rel, rp, Num(x) or 0, Num(y) or 0
			end
		end
		local ok = false
		if plain then
			ok = pcall(Raw(frame, "ClearAllPoints"), frame)
			if ok then
				local set = Raw(frame, "SetPoint")
				for i = 1, n do
					pcall(set, frame, sP[i], sRel[i], sRP[i], sX[i] + dx, sY[i] + dy)
				end
			end
		end
		for i = 1, n do
			sP[i], sRel[i], sRP[i], sX[i], sY[i] = nil, nil, nil, nil, nil
		end
		return ok
	end

	function MelloUI:FitOnScreen(frame, extraRects)
		if type(frame) ~= "table" or not frame.GetRect then
			return false
		end
		local fs, us, sw, sh = Screen(frame)
		local l, b, w, h = Rect(frame)
		if not (fs and l) or w <= 0 or h <= 0 then
			return false
		end
		local left, bottom = l * fs, b * fs
		local right, top
		left, bottom, right, top = Union(extraRects, left, bottom, left + w * fs, bottom + h * fs)
		local dx, dy = Pull(left, bottom, right, top, sw * us, sh * us)
		if (dx == 0 and dy == 0) or Locked(frame) then
			return false
		end
		dx, dy = dx / fs, dy / fs
		return Shift(frame, dx, dy), dx, dy
	end

	local function Round(v, step)
		return math.floor(v * step + 0.5) / step
	end

	-- (1.2.4, el-12; the user 2026-10-30, a profile made on 16:9 installed on
	-- a wide screen: "the Profile does not adjust the MelloUI Layout
	-- Depending on your Aspect Ratio") the screen's point a place is kept
	-- from: the side of the screen the frame stands in, by the third its
	-- middle is in, across and down -- the left third's from the left edge,
	-- the middle's from the middle, the right third's from the right edge --
	-- as the game keeps a frame its Edit Mode moved. So a saved place follows
	-- the screen's sides on any shape by itself. A frame that grows from a
	-- corner (its `anchor`: the tracker's list, a feed's lines, the group
	-- plates) stands where that corner is: the part that stays put, whatever
	-- its length now. px, py: that point (else the frame's middle), sw x sh:
	-- the screen, both in the frame's own units
	local SIDE = { [0] = { [0] = "BOTTOMLEFT", [0.5] = "LEFT", [1] = "TOPLEFT" },
		[0.5] = { [0] = "BOTTOM", [0.5] = "CENTER", [1] = "TOP" },
		[1] = { [0] = "BOTTOMRIGHT", [0.5] = "RIGHT", [1] = "TOPRIGHT" } }
	local function Side(px, py, sw, sh)
		local across = (px < sw / 3 and 0) or (px > 2 * sw / 3 and 1) or 0.5
		local down = (py < sh / 3 and 0) or (py > 2 * sh / 3 and 1) or 0.5
		return SIDE[across][down]
	end

	-- where a frame sits: point, relPoint, x, y (its own units, to a tenth;
	-- the store's measure); nil when it cannot be read. The frame hangs by
	-- its `anchor` (the corner it grows from), else by the same point as the
	-- screen's; the screen's point is the side it stands in (Side). A place
	-- stored before 1.2.4's side form (the frame's BOTTOMLEFT from the
	-- screen's CENTER; an anchor's from the same point) loads as it is and
	-- takes this form only when it is saved again.
	local function Measure(frame, anchor)
		local fs, us, sw, sh = Screen(frame)
		local l, b, w, h = Rect(frame)
		if not (fs and l) then
			return nil
		end
		-- the screen in the frame's own units
		local k = us / fs
		sw, sh = sw * k, sh * k
		local ax, ay = 0.5, 0.5
		if anchor then
			ax, ay = POINT_X[anchor], POINT_Y[anchor]
		end
		local relPoint = Side(l + ax * w, b + ay * h, sw, sh)
		local point = anchor or relPoint
		local x = l + POINT_X[point] * w - POINT_X[relPoint] * sw
		local y = b + POINT_Y[point] * h - POINT_Y[relPoint] * sh
		return point, relPoint, Round(x, 10), Round(y, 10)
	end

	function MelloUI:MeasurePlace(frame, anchor)
		if type(frame) ~= "table" or not frame.GetRect then
			return nil
		end
		return Measure(frame, POINT_X[anchor] and anchor or nil)
	end

	-- the scale set with its plain SetScale (Raw), its backgrounds laid
	-- again only when its scale really changed (Kit:SetFrameScale, the old
	-- name of Core/Schedule.lua's SetFrameScale since one look D1; the kit
	-- looked up now: it loads after this file)
	local function SetFrameScale(frame, scale)
		local Kit = MelloUI.Kit
		if Kit and Kit.SetFrameScale then
			Kit:SetFrameScale(frame, scale, Raw(frame, "SetScale"))
		else
			Raw(frame, "SetScale")(frame, scale)
		end
	end

	-- a place laid on a frame: its scale first, while it still hangs where
	-- it was, then its anchor, kept on the screen with its `with`
	local function PlaceNow(frame, entry, point, relPoint, pos)
		local scale = Finite(tonumber(pos.scale))
		if scale and scale > 0 then
			SetFrameScale(frame, scale)
		end
		if entry and entry.box then
			ClampToBox(entry)
		end
		-- measured before the anchors go: a window sized by them reads 0
		-- wide after
		local w, h = Size(frame)
		local x, y = FitOffsets(frame, point, relPoint, Finite(tonumber(pos.x)) or 0, Finite(tonumber(pos.y)) or 0, w, h,
			entry and WithOf(entry), entry)
		Raw(frame, "ClearAllPoints")(frame)
		Raw(frame, "SetPoint")(frame, point, UIParent, relPoint, x, y)
	end

	-- RestorePosition's and Hang's placing: `placing` held on its entry (its
	-- post-hooks stand back); placed, or false[, "combat"]
	local function Place(frame, entry, pos)
		local point, relPoint = pos.point or "BOTTOMLEFT", pos.relPoint or "CENTER"
		if not (POINT_X[point] and POINT_X[relPoint]) then
			return false
		end
		if Locked(frame) then
			return false, "combat"
		end
		local was = entry and entry.placing
		if entry then
			entry.placing = true
		end
		local ok, err = pcall(PlaceNow, frame, entry, point, relPoint, pos)
		if entry then
			entry.placing = was
		end
		if not ok then
			Report(err)
			return false
		end
		return true
	end

	-- whether an entry is live (MelloUI:EntryLive) and shown (EntryShown)
	local function Live(entry)
		local frame = entry.frame
		if frame.IsForbidden then
			local ok, forbidden = pcall(frame.IsForbidden, frame)
			if not ok or Secret(forbidden) or forbidden then
				return false
			end
		end
		local when = entry.when
		if when then
			local ok, live = pcall(when, entry)
			if not ok then
				Report(live)
				return false
			end
			return (not Secret(live) and live) and true or false
		end
		return true
	end

	-- a place of its own the store has not taken in yet (its `waiting`)
	local function Waiting(entry)
		local waiting = entry.waiting
		if not waiting then
			return false
		end
		local ok, waits = pcall(waiting, entry)
		if not ok then
			Report(waits)
			return false
		end
		return (not Secret(waits) and waits) and true or false
	end

	local function Shown(entry)
		local visible = entry.visible
		if visible then
			local ok, shown = pcall(visible, entry)
			return (ok and not Secret(shown) and shown) and true or false
		end
		local frame = entry.frame
		local ok, shown = pcall(frame.IsShown, frame)
		return (ok and not Secret(shown) and shown) and true or false
	end

	function MelloUI:GetPosition(key)
		if key == nil then
			return nil
		end
		local rec = session and session.byKey[key]
		if rec and LayoutSession.Active() then
			if rec.reset then
				return nil
			end
			if rec.pos then
				return rec.pos
			end
		end
		return Stored(key)
	end

	function MelloUI:SavePosition(key, frame, scale)
		if key == nil or type(frame) ~= "table" then
			return false
		end
		local entry = byKey[key]
		local point, relPoint, x, y = Measure(frame, entry and entry.anchor)
		if not point then
			return false
		end
		local positions = Positions(true)
		if not positions then
			return false
		end
		local pos = positions[key]
		if type(pos) ~= "table" then
			pos = {}
			positions[key] = pos
		end
		-- compact: a tenth of a unit, the scale to a hundredth, the points
		-- only when not the mover's own
		pos.point = point ~= "BOTTOMLEFT" and point or nil
		pos.relPoint = relPoint ~= "CENTER" and relPoint or nil
		pos.x, pos.y = x, y
		if scale == false then
			pos.scale = nil
		elseif Num(scale) and scale > 0 then
			pos.scale = Round(scale, 100)
		end
		Written(positions)
		-- (an Edit Layout session that held it lets it go: this write wins)
		local rec = session and session.byKey[key]
		if rec then
			LayoutSession.Release(rec.entry)
		end
		return true
	end

	function MelloUI:ForgetPosition(key)
		local positions = key ~= nil and Positions(false)
		if positions and positions[key] ~= nil then
			positions[key] = nil
			Written(positions)
		end
		local rec = key ~= nil and session and session.byKey[key]
		if rec then
			LayoutSession.Release(rec.entry)
		end
	end

	function MelloUI:RestorePosition(key, frame)
		local pos = self:GetPosition(key)
		if not pos or type(frame) ~= "table" then
			return false
		end
		return Place(frame, byFrame[frame], pos)
	end

	-- Core's handlers go through a /melloperf scope of their own, one handler
	-- for every frame (Shared). Core loads before Perf.lua, so its scope is
	-- opened by Anim.lua while the files load (MelloUI.CorePerf): one asked
	-- for here after login would open a file load that never closes
	-- (review, 2026-09-25). Without it, plain hooks.
	local wrapped = {}
	local function Wrap(label, fn, kind)
		local scope = MelloUI.CorePerf
		if not (scope and scope.Shared) then
			return fn
		end
		local w = wrapped[fn]
		if not w then
			w = scope.Shared(label, fn, kind)
			wrapped[fn] = w
		end
		return w
	end

	local function Hook(frame, script, label, fn)
		local scope = MelloUI.CorePerf
		if scope and scope.Shared and scope.HookScript then
			return scope.HookScript(frame, script, Wrap(label, fn, "script"))
		end
		return frame:HookScript(script, fn)
	end

	--------------------------------------------------------------------------
	-- The follow put-back and the session's hold: one post-hook pair per
	-- frame (SetPoint, SetScale), made at a `follow` registration or a first
	-- touch; idle for an entry that is neither followed nor held
	--------------------------------------------------------------------------

	--------------------------------------------------------------------------------
	-- (2.1.109; the user's two recordings, 2026-12-02: with the addon Offhand a game window jumped between two places,
	-- frame after frame, for as long as it showed) Offhand lays the game's own panels on its two screens and keeps a
	-- place of its own for each one the player put somewhere: at every SetPoint anybody else gives such a panel it puts
	-- the panel back -- at once, and once more a frame later (its HookKnownPanelAnchorResets). MelloUI's saved place for
	-- the same panel does the same, and from 2.1.108 on once more a frame later too (Crowd.Again): each undid the
	-- other, a frame each. While Offhand spans two screens the game's panels are Offhand's to place
	-- (Core/Integrations.lua's I.OwnsPanels): MelloUI's saved place for one stands down -- no put-back, no giving way --
	-- and stays in the store for when Offhand is off. A frame that is no panel of the game's (MelloUI's own windows,
	-- the bags, every HUD element) keeps its place as ever. The game's registry of its panels is read, never written.
	--------------------------------------------------------------------------------
	function MelloUI:YieldsPanel(frame)
		local I = rawget(self, "Integrations")
		if not (I and I.OwnsPanels and type(frame) == "table") then
			return false
		end
		local reg = rawget(_G, "UIPanelWindows")
		local okN, name = pcall(frame.GetName, frame)
		if not (okN and type(name) == "string" and not Secret(name) and type(reg) == "table" and reg[name] ~= nil) then
			return false
		end
		return I.OwnsPanels() and true or false
	end

	-- a followed entry put back from the store (its pending place while held)
	local function Follow(entry)
		if entry.save or entry.key == nil or not Live(entry) or MelloUI:YieldsPanel(entry.frame) then
			return
		end
		local pos = MelloUI:GetPosition(entry.key)
		if not pos then
			return
		end
		local placed, why = Place(entry.frame, entry, pos)
		if not placed and why == "combat" then
			Later(entry)
		end
	end

	-- held by the session: hung from its pending place; else followed
	local function Keep(entry)
		local rec = Held(entry)
		if rec then
			if rec.pos then
				LayoutSession.Hang(entry)
			end
		elseif entry.follow then
			Follow(entry)
		end
	end

	--------------------------------------------------------------------------------
	-- (2.1.108; Jin on Discord, 2026-12-01: "When trading someone everytime i open character menu the trade menu or
	-- character menu blocks the other, so for enchanting i have to move weapon to inventory then put it in trade
	-- window", then "its not just trade menu" -- the dressing room under the character window) The game lays its
	-- open panels side by side (UIParentPanelManager's slots: one pushed along when the next opens). A panel with a
	-- saved place went back to it after every one of those layouts -- Mello's layout saves one for the Character
	-- window -- and stood on its neighbour. Now a saved place gives way while it would cover another of the game's
	-- open panels: the panel stands where the game just put it (the last SetPoint someone else gave it, Crowd.Note),
	-- and goes back to its saved place with the next layout that leaves it room. Asked as the game moves it, and once
	-- more a frame later (the game lays its slots one after the other: the neighbour may not stand yet). Only the
	-- game's own panels, read through its GetUIPanel (never written, never laid out here); not in an Edit Layout
	-- session, whose places are the player's hand.
	--------------------------------------------------------------------------------
	local Crowd = { SLOTS = { "left", "center", "right", "doublewide" }, MIN = 8, queued = false }

	function Crowd.Note(entry, ...)
		local n = select("#", ...)
		local g = entry.game
		if not g then
			g = {}
			entry.game = g
		end
		g.n = 0
		for i = 1, n do
			local v = select(i, ...)
			if Secret(v) then
				return   -- (a place it cannot be given again: none kept)
			end
			g[i] = v
		end
		g.n = n
	end

	-- the frame is one of the game's open panels now (in one of its slots)
	function Crowd.Mine(frame)
		local get = rawget(_G, "GetUIPanel")
		if type(get) ~= "function" then
			return false
		end
		for _, key in ipairs(Crowd.SLOTS) do
			local ok, panel = pcall(get, key)
			if ok and panel == frame then
				return true
			end
		end
		return false
	end

	-- the entry's frame is one of the game's open panels and covers another of them where it stands now
	function Crowd.On(entry)
		local frame = entry.frame
		if not Crowd.Mine(frame) then
			return false
		end
		local get = rawget(_G, "GetUIPanel")
		local l, b, r, t = MelloUI.Safe.ScreenRect(frame)
		if not l then
			return false
		end
		for _, key in ipairs(Crowd.SLOTS) do
			local ok, panel = pcall(get, key)
			if ok and type(panel) == "table" and panel ~= frame then
				local l2, b2, r2, t2 = MelloUI.Safe.ScreenRect(panel)
				if l2 and math.min(r, r2) - math.max(l, l2) > Crowd.MIN and math.min(t, t2) - math.max(b, b2) > Crowd.MIN then
					return true
				end
			end
		end
		return false
	end

	-- at its saved place the entry covers another panel: back where the game put it. true when it gave way
	function Crowd.Yield(entry)
		local g, frame = entry.game, entry.frame
		if session or not (entry.follow and g and (g.n or 0) > 0) or Held(entry) or Locked(frame) or not Crowd.On(entry)
			or MelloUI:YieldsPanel(frame) then
			return false
		end
		entry.placing = true
		local ok = pcall(frame.ClearAllPoints, frame) and pcall(frame.SetPoint, frame, unpack(g, 1, g.n))
		entry.placing = false
		return ok
	end

	-- a frame after the game's layout: every shown panel at its saved place again, the ones that cover a neighbour
	-- back at the game's (one function, queued once: no closure a layout)
	function Crowd.Again()
		Crowd.queued = false
		for i = 1, #entries do
			local entry = entries[i]
			if entry.follow and entry.game and not (entry.moving or entry.placing) and Shown(entry)
				and Crowd.Mine(entry.frame) then
				Keep(entry)
				Crowd.Yield(entry)
			end
		end
	end

	local OnSetPoint = function(frame, ...)
		local entry = byFrame[frame]
		if not entry or entry.placing or entry.scaling or entry.moving then
			return
		end
		if entry.follow or session then
			local wb = MelloUI.Perf and MelloUI.Perf.WriteBack
			if wb then
				wb("mover: a window put back after the game moved it")
			end
			if entry.follow then
				Crowd.Note(entry, ...)
			end
			Keep(entry)
			-- (a game panel: where it gives way now, and asked again a frame on, the whole layout done; 2.1.109: none
			-- of it while another addon lays the game's panels, MelloUI:YieldsPanel)
			if entry.follow and not session and Crowd.Mine(frame) and not MelloUI:YieldsPanel(frame) then
				Crowd.Yield(entry)
				if not Crowd.queued and C_Timer and C_Timer.After then
					Crowd.queued = true
					C_Timer.After(0, Crowd.Again)
				end
			end
		end
	end

	local OnSetScale = function(frame)
		local entry = byFrame[frame]
		if not entry or entry.placing or entry.scaling or entry.moving then
			return
		end
		-- someone else scaled it (Edit Mode's Size, the panel manager's fit):
		-- that is the game's scale for it, its 100 %
		if entry.follow then
			local ok, scale = pcall(frame.GetScale, frame)
			scale = ok and Finite(scale)
			if scale and scale > 0 then
				entry.base = scale
			end
		end
		local rec = Held(entry)
		if rec then
			if rec.pos then
				LayoutSession.Hang(entry)
			end
			return
		end
		if entry.follow then
			local pos = entry.key ~= nil and Stored(entry.key)
			if pos and pos.scale then
				Follow(entry)
			end
		end
	end

	local hooked = setmetatable({}, { __mode = "k" })   -- [frame] = true: its pair of post-hooks made
	-- (0.20.3) The game clamps every Edit Mode system to the screen by its own selection box (EditModeSystemMixin:
	-- UpdateClampOffsets, its SetClampRectInsets): a `box` entry's frame is clamped by its box instead, so what it
	-- draws reaches the screen's edges (the user, 2026-10-11, the minimap at the top corner: "the square moves, but the
	-- map does not follow it" -- its cluster reaches past the map MelloUI draws). Laid before it is placed or moved
	-- here, and again after each of the game's own (a post-hook; the game's insets kept, put back while the box gives
	-- none). -> true when the insets changed
	local clampOf = setmetatable({}, { __mode = "k" })   -- [frame] = { left, right, top, bottom }: the game's last
	local clampLaying = false
	local clampLater = setmetatable({}, { __mode = "k" })   -- [frame] = its key in the combat queue
	local function SetClamp(frame, l, r, t, b)
		local ok0, l0, r0, t0, b0 = pcall(frame.GetClampRectInsets, frame)
		if ok0 and Num(l0) == l and Num(r0) == r and Num(t0) == t and Num(b0) == b then
			return false
		end
		-- (2.1.78; a blocked-actions report, 2026-11-23: the minimap's cluster, protected in the Gamepad UI, clamped
		-- again in a fight as the column under the map was laid) a protected frame clamped after the fight, by its box
		-- as it stands then
		if InCombatLockdown() then
			local okP, protected = pcall(frame.IsProtected, frame)
			if not okP or Secret(protected) or protected then
				local S = rawget(MelloUI, "Schedule")
				if S and S.WhenOutOfCombat then
					clampLater[frame] = clampLater[frame] or {}   -- (its own key: never the frame's other queued work)
					S:WhenOutOfCombat(function()
						local entry = byFrame[frame]
						if entry and entry.box then
							ClampToBox(entry)
						end
					end, clampLater[frame])
				end
				return false
			end
		end
		clampLaying = true
		local ok, err = pcall(frame.SetClampRectInsets, frame, l, r, t, b)
		clampLaying = false
		if not ok then
			Report(err)
			return false
		end
		return true
	end
	local function GameClamp(frame, l, r, t, b)
		if clampLaying then
			return
		end
		local game = clampOf[frame]
		if game then
			game[1], game[2], game[3], game[4] = Num(l) or 0, Num(r) or 0, Num(t) or 0, Num(b) or 0
		end
		local entry = byFrame[frame]
		if entry and entry.box then
			ClampToBox(entry)
		end
	end
	ClampToBox = function(entry)
		local frame = entry.frame
		if type(frame.SetClampRectInsets) ~= "function" or type(frame.GetClampRectInsets) ~= "function" then
			return false
		end
		if not clampOf[frame] then
			local ok, l, r, t, b = pcall(frame.GetClampRectInsets, frame)
			clampOf[frame] = { ok and Num(l) or 0, ok and Num(r) or 0, ok and Num(t) or 0, ok and Num(b) or 0 }
			hooksecurefunc(frame, "SetClampRectInsets", Wrap("mover: clamped by its box", GameClamp, "hook"))
		end
		local il, ib, ir, it = BoxInsets(entry)
		if il then
			return SetClamp(frame, il, ir, it, ib)
		end
		local game = clampOf[frame]
		return SetClamp(frame, game[1], game[2], game[3], game[4])
	end

	function MelloUI:ClampEntry(entry)
		if type(entry) ~= "table" or not entry.box or type(entry.frame) ~= "table" then
			return false
		end
		return ClampToBox(entry)
	end

	local function HookFrame(frame)
		if hooked[frame] then
			return
		end
		hooked[frame] = true
		if type(frame.SetPoint) == "function" then
			hooksecurefunc(frame, "SetPoint", Wrap("mover: put back after a SetPoint", OnSetPoint, "hook"))
		end
		if type(frame.SetScale) == "function" then
			hooksecurefunc(frame, "SetScale", Wrap("mover: put back after a SetScale", OnSetScale, "hook"))
		end
	end

	-- the game lays its panels out again on every show / hide of one, and the
	-- bags on every open (UpdateContainerFrameAnchors): the followed ones
	-- that show go back where they were put after each of those
	local function PutBackShown()
		for i = 1, #entries do
			local entry = entries[i]
			if entry.follow and not (entry.moving or entry.placing) and Shown(entry) then
				Keep(entry)
			end
		end
	end
	local panelHooks = false
	local function HookPanelLayout()
		if panelHooks then
			return
		end
		panelHooks = true
		for _, name in ipairs({ "UpdateUIPanelPositions", "UpdateContainerFrameAnchors" }) do
			if type(_G[name]) == "function" then
				hooksecurefunc(name, Wrap("mover: put back after the panel layout", PutBackShown, "hook"))
			end
		end
	end

	-- a put-back refused in combat (a protected window): once the fight is
	-- over, for the ones that show then. The frame is made the first time.
	local waiting = {}   -- [entry] = true
	local combatFrame
	local function AfterCombat()
		combatFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
		for entry in pairs(waiting) do
			waiting[entry] = nil
			if Shown(entry) then
				Keep(entry)
			end
		end
	end
	Later = function(entry)
		waiting[entry] = true
		if not combatFrame then
			combatFrame = CreateFrame("Frame")
			combatFrame:SetScript("OnEvent", Wrap("mover: put back after the fight", AfterCombat, "script"))
		end
		combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
	end

	--------------------------------------------------------------------------
	-- The plain drag ("always"): the frame's own StartMoving, saved at once
	--------------------------------------------------------------------------

	-- a plain drag let go: saved in the store (or by the window itself) and
	-- hung by its own anchor again, kept on the screen
	local function SaveEntry(entry)
		local frame = entry.frame
		if entry.save then
			local ok, err = pcall(entry.save, frame)
			if not ok then
				Report(err)
			end
		elseif entry.key ~= nil and MelloUI:SavePosition(entry.key, frame) then
			MelloUI:RestorePosition(entry.key, frame)
		end
	end

	-- a plain drag over: let go (saved, hung by its anchor again; stale: a
	-- drag left over from before a hide, only stopped). Edit Layout's own
	-- drag ("layout") is its to end.
	local function EndDrag(entry, stale)
		if entry.moving ~= "plain" then
			return
		end
		entry.moving = nil
		entry.frame:StopMovingOrSizing()
		if not stale then
			SaveEntry(entry)
		end
	end

	local function DragStart(handle)
		local entry = byHandle[handle]
		if not entry then
			return
		end
		-- a drag that never saw its OnDragStop (its window hidden while it
		-- was held): ended first, or the window could never be dragged or
		-- put back again (review, 2026-09-25); this drag saves its place
		if entry.moving == "plain" then
			EndDrag(entry, true)
		elseif entry.moving then
			return   -- (Edit Layout's)
		end
		if entry.plainDrag ~= "always" then
			return
		end
		-- while Edit Layout shows, its plate is the one way to move an
		-- element: only its tools (its own bar, the Configurator, the
		-- installer window) are dragged by themselves then
		if entry.group ~= "tool" and MelloUI:EditingLayout() then
			return
		end
		local frame = entry.frame
		if Locked(frame) then
			return
		end
		-- (locked in place by its own switch: the widget column's lock)
		if entry.locked then
			local ok, reason = pcall(entry.locked, entry)
			if not ok or reason then
				return
			end
		end
		frame:SetMovable(true)
		frame:StartMoving()
		entry.moving = "plain"
	end

	local function DragStop(handle)
		local entry = byHandle[handle]
		if entry and entry.moving == "plain" then
			EndDrag(entry)
		end
	end

	-- a window hidden while it is dragged (Esc, its close key) gets no
	-- OnDragStop: its drag ends here, where it was let go
	local function OnHide(frame)
		local entry = byFrame[frame]
		if not entry then
			return
		end
		if entry.moving == "plain" then
			EndDrag(entry)
		end
		MelloUI:Fire("mover", "shown", entry, false)
	end

	-- a saved place put back on every show (the window may have been laid
	-- elsewhere, or the screen changed, while it was hidden); a drag still
	-- marked from before it was hidden is over, its place not taken
	local function OnShow(frame)
		local entry = byFrame[frame]
		if not entry then
			return
		end
		if entry.moving == "plain" then
			EndDrag(entry, true)
		end
		if not entry.save and entry.key ~= nil and Live(entry) then
			local placed, why = MelloUI:RestorePosition(entry.key, frame)
			if not placed and why == "combat" and entry.follow then
				Later(entry)
			end
		end
		MelloUI:Fire("mover", "shown", entry, true)
	end

	function MelloUI:RegisterMover(frame, handle, opts)
		if type(frame) ~= "table" then
			return nil
		end
		local entry = byFrame[frame]
		if entry then
			return entry
		end
		if type(opts) ~= "table" then
			opts = {}
		end
		handle = type(handle) == "table" and handle or frame
		local key, name = opts.key, nil
		if frame.GetName then
			local ok, n = pcall(frame.GetName, frame)
			name = ok and Safe.Text(n) or nil
		end
		if key == nil then
			key = name
		end
		local anchor = opts.anchor
		local placeholder = opts.placeholder
		if placeholder ~= true and not (type(placeholder) == "table" and Finite(placeholder[1]) and Finite(placeholder[2])) then
			placeholder = nil
		end
		local label = opts.label
		if type(label) ~= "string" then
			label = type(key) == "string" and key or name
		end
		entry = {
			frame = frame, handle = handle, key = key,
			anchor = POINT_X[anchor] and anchor or nil,
			default = opts.default, save = opts.save, reset = opts.reset,
			min = opts.min, max = opts.max, base = opts.base, with = opts.with,
			-- (the old "unlocked" mode is gone: such a window moves in Edit
			-- Layout only)
			plainDrag = opts.plainDrag == "always" and "always" or false,
			label = label,
			page = type(opts.page) == "string" and opts.page or nil,
			group = GROUPS[opts.group] and opts.group or "own",
			category = type(opts.category) == "string" and opts.category or nil,
			placeholder = placeholder,
			visible = type(opts.visible) == "function" and opts.visible or nil,
			follow = opts.follow and true or nil,
			resize = opts.resize ~= false,
			locked = type(opts.locked) == "function" and opts.locked or nil,
			note = type(opts.note) == "function" and opts.note or nil,
			resetLabel = type(opts.resetLabel) == "string" and opts.resetLabel or nil,
			when = type(opts.when) == "function" and opts.when or nil,
			waiting = type(opts.waiting) == "function" and opts.waiting or nil,
			box = type(opts.box) == "function" and opts.box or nil,
			-- (2.1.85; the user, 2026-11-24, of Combat Text's areas: "that specific feature should have its special
			-- session in the Edit Layout where only it is shown, nothing else") `session`: an element of one feature's
			-- own Edit Layout session (MelloUI:StartEditLayout's third value); it has no plate in the common one
			session = type(opts.session) == "string" and opts.session or nil,
		}
		entries[#entries + 1] = entry
		byFrame[frame] = entry
		if key ~= nil and byKey[key] == nil then
			byKey[key] = entry
		end
		-- the handle's plain drag is Core's (a game window the game lays out
		-- keeps its handle as it is: it moves in Edit Layout only)
		if not entry.follow and not byHandle[handle] then
			byHandle[handle] = entry
			if handle.RegisterForDrag and entry.plainDrag then
				handle:RegisterForDrag("LeftButton")
			end
			if entry.plainDrag == "always" and handle.EnableMouse then
				handle:EnableMouse(true)
			end
			Hook(handle, "OnDragStart", "mover: drag start", DragStart)
			Hook(handle, "OnDragStop", "mover: drag stop", DragStop)
		end
		Hook(frame, "OnHide", "mover: hidden", OnHide)
		Hook(frame, "OnShow", "mover: shown (its saved place)", OnShow)
		if entry.follow then
			-- its 100 %: the game's own scale for it now, before a saved one
			-- is put on it
			if not (Num(entry.base) and entry.base > 0) then
				local ok, scale = pcall(frame.GetScale, frame)
				scale = ok and Finite(scale)
				entry.base = (scale and scale > 0) and scale or nil
			end
			HookFrame(frame)
			HookPanelLayout()
		end
		if not entry.save and key ~= nil and Live(entry) then
			local placed, why = MelloUI:RestorePosition(key, frame)
			if not placed and why == "combat" and entry.follow then
				Later(entry)
			end
		end
		-- no saved place and no anchor of its own: its default place (the game
		-- draws nothing for a frame with no anchor; user, 2026-09-26: the new
		-- Restock List never showed until it had been placed once)
		if entry.default and frame.GetNumPoints and not Locked(frame) then
			local okN, n = pcall(frame.GetNumPoints, frame)
			if okN and not Secret(n) and n == 0 then
				local okD, err = pcall(entry.default, frame)
				if not okD then
					Report(err)
				end
			end
		end
		MelloUI:Fire("mover", "registered", entry)
		return entry
	end

	function MelloUI:MoverEntries()
		return entries
	end

	function MelloUI:AddMoverHandle(frame, handle)
		local entry = byFrame[frame]
		if not (entry and entry.plainDrag == "always" and type(handle) == "table") or byHandle[handle] then
			return false
		end
		byHandle[handle] = entry
		if handle.RegisterForDrag then
			handle:RegisterForDrag("LeftButton")
		end
		Hook(handle, "OnDragStart", "mover: drag start", DragStart)
		Hook(handle, "OnDragStop", "mover: drag stop", DragStop)
		return true
	end

	function MelloUI:MoverEntry(frame)
		return frame ~= nil and byFrame[frame] or nil
	end

	function MelloUI:EntryLive(entry)
		if type(entry) ~= "table" or type(entry.frame) ~= "table" then
			return false
		end
		return Live(entry)
	end

	function MelloUI:EntryWaiting(entry)
		if type(entry) ~= "table" then
			return false
		end
		return Waiting(entry)
	end

	function MelloUI:EntryShown(entry)
		if type(entry) ~= "table" or type(entry.frame) ~= "table" then
			return false
		end
		return Shown(entry)
	end

	-- a hidden frame's rect from its first anchor, UI units (EntryRect); k:
	-- its scale against the screen's
	local function AnchorRect(entry, frame, k)
		local okP, p, rel, rp, x, y = pcall(frame.GetPoint, frame, 1)
		if not okP or Secret(p) or Secret(rel) or Secret(rp) or Secret(x) or Secret(y) then
			return nil
		end
		rp = rp or p
		if not (POINT_X[p] and POINT_X[rp]) then
			return nil
		end
		local rl, rb, rw, rh
		if rel == nil or rel == UIParent then
			local ok, sw, sh = pcall(UIParent.GetSize, UIParent)
			sw, sh = ok and Finite(sw), ok and Finite(sh)
			if not (sw and sh) then
				return nil
			end
			rl, rb, rw, rh = 0, 0, sw, sh
		else
			-- any frame whose rect reads plainly (the one screen-rect reader)
			local left, bottom, right, top = Safe.ScreenRect(rel)
			local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
			us = okU and Finite(us)
			if not (left and us) or us <= 0 then
				return nil
			end
			rl, rb, rw, rh = left / us, bottom / us, (right - left) / us, (top - bottom) / us
		end
		local w, h = Size(frame)
		w, h = (Finite(w) or 0) * k, (Finite(h) or 0) * k
		local ph = entry.placeholder
		if (w <= 0 or h <= 0) and type(ph) == "table" then
			w, h = ph[1], ph[2]
		end
		local ax = rl + POINT_X[rp] * rw + (Finite(x) or 0) * k
		local ay = rb + POINT_Y[rp] * rh + (Finite(y) or 0) * k
		return ax - POINT_X[p] * w, ay - POINT_Y[p] * h, w, h
	end

	-- (0.20.3) `box`: the rect the element draws, when its frame's own rect is not that (the user, 2026-10-11, the
	-- minimap's plate up and left of the map: "the Drag layout clearely does not match the size of the minimap" -- the
	-- game's cluster is laid round its own parts too). UI units; nil when it gives none
	local function BoxRect(entry)
		local box = type(entry) == "table" and entry.box
		if not box then
			return nil
		end
		local ok, l, b, r, t = pcall(box, entry)
		if not ok then
			Report(l)
			return nil
		end
		l, b, r, t = Finite(l), Finite(b), Finite(r), Finite(t)
		local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
		us = okU and Finite(us)
		if not (l and b and r and t and us) or us <= 0 or r <= l or t <= b then
			return nil
		end
		return l / us, b / us, (r - l) / us, (t - b) / us
	end

	-- the frame's own rect, UI units (EntryRect without a box)
	local function FrameRect(entry)
		local frame = type(entry) == "table" and entry.frame
		if type(frame) ~= "table" or not frame.GetRect then
			return nil
		end
		local okS, fs = pcall(frame.GetEffectiveScale, frame)
		local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
		fs, us = okS and Finite(fs), okU and Finite(us)
		if not (fs and us) or fs <= 0 or us <= 0 then
			return nil
		end
		local k = fs / us
		local ok, l, b, w, h = pcall(frame.GetRect, frame)
		if not ok or Secret(l) or Secret(b) or Secret(w) or Secret(h) then
			return nil
		end
		if l ~= nil then
			l, b, w, h = Finite(l), Finite(b), Finite(w), Finite(h)
			if not (l and b and w and h) then
				return nil
			end
			if (w > 0 and h > 0) or not entry.placeholder then
				return l * k, b * k, w * k, h * k
			end
		end
		return AnchorRect(entry, frame, k)
	end

	function MelloUI:EntryRect(entry)
		local l, b, w, h = BoxRect(entry)
		if l then
			return l, b, w, h
		end
		return FrameRect(entry)
	end

	function MelloUI:EntryBase(entry)
		local base = type(entry) == "table" and entry.base
		return (Finite(base) and base > 0) and base or 1
	end

	local function MovePoints(frame, x, y)
		Raw(frame, "ClearAllPoints")(frame)
		Raw(frame, "SetPoint")(frame, "BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
	end

	function MelloUI:MoveEntry(entry, l, b)
		local frame = type(entry) == "table" and entry.frame
		l, b = Finite(l), Finite(b)
		if type(frame) ~= "table" or not (l and b) or Locked(frame) then
			return false
		end
		local okS, fs = pcall(frame.GetEffectiveScale, frame)
		local okU, us = pcall(UIParent.GetEffectiveScale, UIParent)
		fs, us = okS and Finite(fs), okU and Finite(us)
		if not (fs and us) or fs <= 0 or us <= 0 then
			return false
		end
		-- (a `box`: l, b are its corner's; the frame goes as far as the box, clamped by it)
		local bl, bb = BoxRect(entry)
		if bl then
			ClampToBox(entry)
			local fl, fb = FrameRect(entry)
			if not fl then
				return false
			end
			l, b = l - (bl - fl), b - (bb - fb)
		end
		local k = us / fs
		local was = entry.placing
		entry.placing = true
		local ok, err = pcall(MovePoints, frame, l * k, b * k)
		entry.placing = was
		if not ok then
			Report(err)
			return false
		end
		return true
	end

	function MelloUI:ScaleEntry(entry, scale)
		local frame = type(entry) == "table" and entry.frame
		scale = Finite(scale)
		if type(frame) ~= "table" or not scale or scale <= 0 or Locked(frame) then
			return false
		end
		local was = entry.scaling
		entry.scaling = true
		local ok, err = pcall(SetFrameScale, frame, scale)
		entry.scaling = was
		if not ok then
			Report(err)
			return false
		end
		return true
	end

	-- (one look Q4, the user 2026-10-15) sized to `scale` about (px, py), UI
	-- units (nil: its centre); `round`: a function laying a coordinate on the
	-- pixel grid (Edit Layout's). The one sizing about a point: Edit Layout's
	-- wheel and Size box and the configurator's Scale rows. The new rect
	function MelloUI:ScaleEntryAbout(entry, scale, px, py, round)
		local l, b, w, h = self:EntryRect(entry)
		local frame = type(entry) == "table" and entry.frame
		local ok, s0 = false, nil
		if type(frame) == "table" then
			ok, s0 = pcall(frame.GetScale, frame)
		end
		s0 = ok and Finite(s0) or nil
		if not (l and s0 and s0 > 0) then
			return nil
		end
		if not self:ScaleEntry(entry, scale) then
			return nil
		end
		local k = scale / s0
		px, py = px or (l + w / 2), py or (b + h / 2)
		local nl, nb = px - (px - l) * k, py - (py - b) * k
		if round then
			nl, nb = round(nl), round(nb)
		end
		self:MoveEntry(entry, nl, nb)
		return nl, nb, w * k, h * k
	end

	-- an element's Edit Layout Size as a fraction of its 100 % (its base),
	-- read from the store (a session's place first), else the frame: the
	-- configurator's Scale row and Edit Layout's Size are one stored value
	function MelloUI:EntryFraction(key)
		local entry = byKey[key]
		local base = entry and self:EntryBase(entry) or 1
		local pos = self:GetPosition(key)
		local s = type(pos) == "table" and Finite(pos.scale) or nil
		if not s and entry then
			local ok, fs = pcall(entry.frame.GetScale, entry.frame)
			s = ok and Finite(fs) or nil
		end
		if not (s and s > 0) then
			return 1
		end
		return s / base
	end

	-- the Scale row's write: clamped to the entry's range, sized about its
	-- anchor (else its centre) and stored as Edit Layout stores it (none at
	-- exactly the 100 % an entry names); a protected frame in a fight waits
	-- for its end (MelloUI.Schedule). False: no such element registered now
	local SCALE_LO, SCALE_HI = 0.5, 2   -- (Edit Layout's range, of the 100 %, an entry's min / max otherwise)
	function MelloUI:SetEntryFraction(key, fraction)
		fraction = Finite(fraction)
		local entry = byKey[key]
		if not (entry and fraction and fraction > 0) then
			return false
		end
		local frame = entry.frame
		if InCombatLockdown() then
			local okP, protected = pcall(frame.IsProtected, frame)
			if not okP or Secret(protected) or protected then
				local S = self.Schedule or self.Kit
				if S and S.WhenOutOfCombat then
					S:WhenOutOfCombat(function()
						self:SetEntryFraction(key, fraction)
					end, "Scale " .. tostring(key))
				end
				return true
			end
		end
		local base = self:EntryBase(entry)
		local lo, hi = Finite(entry.min) or SCALE_LO * base, Finite(entry.max) or SCALE_HI * base
		local scale = math.max(lo, math.min(hi, base * fraction))
		local l, b, w, h = self:EntryRect(entry)
		local a = entry.anchor
		if l and a and POINT_X[a] then
			self:ScaleEntryAbout(entry, scale, l + POINT_X[a] * w, b + POINT_Y[a] * h)
		else
			self:ScaleEntryAbout(entry, scale)
		end
		local named = Finite(entry.base)
		local stored = scale
		if named and named > 0 and math.abs(scale - named) <= 0.001 then
			stored = false   -- (exactly the 100 % it names: none stored)
		end
		return self:SavePosition(key, frame, stored)
	end

	local function PlaceAt(frame, point, relTo, relPoint, x, y)
		Raw(frame, "ClearAllPoints")(frame)
		Raw(frame, "SetPoint")(frame, point, relTo, relPoint, x, y)
	end

	function MelloUI:PlaceEntryAt(entry, point, relTo, relPoint, x, y)
		local frame = type(entry) == "table" and entry.frame
		if type(frame) ~= "table" or not (POINT_X[point] and POINT_X[relPoint]) or Locked(frame) then
			return false
		end
		relTo = type(relTo) == "table" and relTo or UIParent
		local was = entry.placing
		entry.placing = true
		local ok, err = pcall(PlaceAt, frame, point, relTo, relPoint, Finite(x) or 0, Finite(y) or 0)
		entry.placing = was
		if not ok then
			Report(err)
			return false
		end
		return true
	end

	function MelloUI:AddMoverSource(fn)
		if type(fn) ~= "function" then
			return
		end
		for i = 1, #sources do
			if sources[i] == fn then
				return
			end
		end
		sources[#sources + 1] = fn
	end

	function MelloUI:MoverSources()
		return sources
	end

	-- (Core/EditLayout.lua replaces it: true while Edit Layout shows)
	function MelloUI:EditingLayout()
		return false
	end

	-- (2.1.85; Core/EditLayout.lua replaces it: the feature whose own session shows -- StartEditLayout's scope)
	function MelloUI:EditSession()
		return nil
	end

	--------------------------------------------------------------------------
	-- The session (the API in the block's header)
	--------------------------------------------------------------------------

	-- the record of an entry the active session holds (the store replaced
	-- meanwhile: the session is abandoned first, nil)
	Held = function(entry)
		local s = session
		if not s then
			return nil
		end
		local rec = s.byEntry[entry] or (entry.key ~= nil and s.byKey[entry.key]) or nil
		if rec and LayoutSession.Active() then
			return rec
		end
		return nil
	end

	-- the frame as it is now: every point (plain reads; a secret one, or
	-- none, makes it unreadable), the scale, shown, and its place measured
	-- by its anchor (the change count's reference for a `save` window)
	local function Snapshot(entry)
		local frame = entry.frame
		local snap = { points = {} }
		local okN, n = pcall(frame.GetNumPoints, frame)
		n = okN and Num(n)
		if not n or n < 1 then
			snap.unreadable = true
		else
			for i = 1, n do
				local ok, p, rel, rp, x, y = pcall(frame.GetPoint, frame, i)
				if not ok or Secret(p) or Secret(rel) or Secret(rp) or Secret(x) or Secret(y) or type(p) ~= "string" then
					snap.unreadable = true
					break
				end
				snap.points[i] = { p, rel, rp, Num(x) or 0, Num(y) or 0 }
			end
		end
		local okS, scale = pcall(frame.GetScale, frame)
		snap.scale = okS and Finite(scale) or nil
		snap.shown = Shown(entry)
		local point, relPoint, x, y = Measure(frame, entry.anchor)
		if point then
			snap.pos = { point = point ~= "BOTTOMLEFT" and point or nil, relPoint = relPoint ~= "CENTER" and relPoint or nil,
				x = x, y = y }
			local base = MelloUI:EntryBase(entry)
			if snap.scale and math.abs(snap.scale - base) > 0.001 then
				snap.pos.scale = Round(snap.scale, 100)
			end
		end
		return snap
	end

	-- a frame back where its snapshot had it; false when it has no readable one
	local function Unwind(rec)
		local entry, snap = rec.entry, rec.snap
		local frame = entry.frame
		if snap.unreadable then
			return false
		end
		if Locked(frame) then
			if entry.follow then
				Later(entry)
			end
			return true
		end
		local was = entry.placing
		entry.placing = true
		local ok, err = pcall(function()
			if snap.scale and snap.scale > 0 then
				SetFrameScale(frame, snap.scale)
			end
			Raw(frame, "ClearAllPoints")(frame)
			local set = Raw(frame, "SetPoint")
			for i = 1, #snap.points do
				local pt = snap.points[i]
				set(frame, pt[1], pt[2], pt[3], pt[4], pt[5])
			end
		end)
		entry.placing = was
		if not ok then
			Report(err)
		end
		return true
	end

	local function Default(entry)
		if not entry.default then
			return false
		end
		local was = entry.placing
		entry.placing = true
		local ok, placed, line = pcall(entry.default, entry.frame)
		entry.placing = was
		if not ok then
			Report(placed)
			return false
		end
		return placed ~= false, line
	end

	-- a record's elements put back: the first touched from its snapshot
	-- (unreadable: the store, else its default), then every other element of
	-- its key from its own
	local function Undo(rec)
		local entry = rec.entry
		if not Unwind(rec) and not (entry.key ~= nil and not entry.save and MelloUI:RestorePosition(entry.key, entry.frame)) then
			Default(entry)
		end
		local more = rec.more
		for i = 1, more and #more or 0 do
			Unwind(more[i])
		end
	end

	local function Remove(s, rec)
		local recs = s.recs
		for i = #recs, 1, -1 do
			if recs[i] == rec then
				table.remove(recs, i)
			end
		end
		for e, r in pairs(s.byEntry) do
			if r == rec then
				s.byEntry[e] = nil
			end
		end
		for k, r in pairs(s.byKey) do
			if r == rec then
				s.byKey[k] = nil
			end
		end
	end

	local function Released(recs)
		for i = 1, #recs do
			MelloUI:Fire("mover", "released", recs[i].entry)
		end
	end

	local function Ended(s, reason, extra)
		if s.onEnd then
			local ok, err = pcall(s.onEnd, reason, extra)
			if not ok then
				Report(err)
			end
		end
	end

	-- (el-12) where a place puts its frame on this screen: the frame's left
	-- and bottom from the screen's, in its own units; nil when unreadable
	local function Where(pos, frame)
		local point, relPoint = pos.point or "BOTTOMLEFT", pos.relPoint or "CENTER"
		local fs, us, sw, sh = Screen(frame)
		local w, h = Size(frame)
		if not (fs and w and h and POINT_X[point] and POINT_X[relPoint]) then
			return nil
		end
		local k = us / fs
		return (Num(pos.x) or 0) + POINT_X[relPoint] * sw * k - POINT_X[point] * w,
			(Num(pos.y) or 0) + POINT_Y[relPoint] * sh * k - POINT_Y[point] * h
	end

	-- two places alike: x and y within 0.05 units, the scale within 0.005
	-- (none: its 100 %). Two of one anchor compare as stored; two of
	-- different anchors (one stored before the side form, Measure) by where
	-- they put the frame on this screen, so one moved back exactly is alike
	local function Alike(a, b, base, frame)
		if a == nil or b == nil then
			return a == b
		end
		local ax, ay, bx, by = Num(a.x) or 0, Num(a.y) or 0, Num(b.x) or 0, Num(b.y) or 0
		if (a.point or "BOTTOMLEFT") ~= (b.point or "BOTTOMLEFT") or (a.relPoint or "CENTER") ~= (b.relPoint or "CENTER") then
			if not frame then
				return false
			end
			ax, ay = Where(a, frame)
			bx, by = Where(b, frame)
			if not (ax and bx) then
				return false
			end
		end
		if math.abs(ax - bx) > 0.05 or math.abs(ay - by) > 0.05 then
			return false
		end
		return math.abs((Num(a.scale) or base) - (Num(b.scale) or base)) <= 0.005
	end

	local function Copy(pos)
		return { point = pos.point, relPoint = pos.relPoint, x = pos.x, y = pos.y, scale = pos.scale }
	end

	function LayoutSession.Begin(onEnd)
		if session and LayoutSession.Active() then
			return false
		end
		local store = Positions(true)
		if not store then
			return false
		end
		session = { store = store, onEnd = type(onEnd) == "function" and onEnd or nil, recs = {}, byEntry = {}, byKey = {} }
		return true
	end

	function LayoutSession.Active()
		local s = session
		if not s then
			return false
		end
		if Positions(false) ~= s.store then
			LayoutSession.Abandon("store")
			return false
		end
		return true
	end

	function LayoutSession.Touch(entry)
		if type(entry) ~= "table" or byFrame[entry.frame] == nil or not LayoutSession.Active() then
			return nil
		end
		local s = session
		local rec = s.byEntry[entry] or (entry.key ~= nil and s.byKey[entry.key]) or nil
		if rec then
			if s.byEntry[entry] == nil then
				-- another element of the key (a whisper popup after the
				-- stand-in): its own snapshot, so Discard and Drop put it
				-- back too
				rec.more = rec.more or {}
				rec.more[#rec.more + 1] = { entry = entry, snap = Snapshot(entry) }
			end
			s.byEntry[entry] = rec
			return rec
		end
		rec = { entry = entry, reset = false, snap = Snapshot(entry) }
		s.recs[#s.recs + 1] = rec
		s.byEntry[entry] = rec
		if entry.key ~= nil then
			s.byKey[entry.key] = rec
		end
		HookFrame(entry.frame)
		return rec
	end

	-- the frame's place now, by its anchor, as the pending place; scale as
	-- SavePosition's (nil: the one it has kept -- the pending one, else the
	-- stored one, else a `save` element's own from its snapshot, which its
	-- owner set; none after a reset that laid no place: Reset scaled it to
	-- its 100 %, and the store's old scale is no longer it), dropped at
	-- exactly the 100 % its entry names
	local function Measured(rec, entry, scale, wasReset)
		local point, relPoint, x, y = Measure(entry.frame, entry.anchor)
		if not point then
			return false
		end
		local pos = { point = point ~= "BOTTOMLEFT" and point or nil, relPoint = relPoint ~= "CENTER" and relPoint or nil,
			x = x, y = y }
		if scale == nil then
			local was = rec.pos
			if not (was or wasReset) then
				was = (entry.key ~= nil and not entry.save and Stored(entry.key)) or (entry.save and rec.snap.pos) or nil
			end
			pos.scale = was and Finite(was.scale) or nil
		elseif Finite(scale) and scale > 0 then
			local base = entry.base
			if not (Finite(base) and base > 0 and math.abs(scale - base) <= 0.001) then
				pos.scale = Round(scale, 100)
			end
		end
		rec.pos = pos
		return true
	end

	function LayoutSession.Set(entry, scale)
		local rec = LayoutSession.Touch(entry)
		if not rec then
			return false
		end
		local wasReset = rec.reset
		rec.reset = false
		return Measured(rec, entry, scale, wasReset)
	end

	function LayoutSession.Hang(entry)
		local rec = type(entry) == "table" and Held(entry)
		if not (rec and rec.pos) then
			return false
		end
		local placed, why = Place(entry.frame, entry, rec.pos)
		if not placed and why == "combat" then
			Later(entry)
		end
		return placed
	end

	function LayoutSession.Reset(entry)
		local rec = LayoutSession.Touch(entry)
		if not rec then
			return false
		end
		rec.reset, rec.pos = true, nil
		local frame = entry.frame
		-- its standard size (one whose size is set elsewhere keeps it)
		if entry.resize ~= false then
			MelloUI:ScaleEntry(entry, MelloUI:EntryBase(entry))
		end
		-- the preview of its standard place: its default; a game window the
		-- game lays out closed (it opens afresh at the game's place; never
		-- from here while the Gamepad UI is on, the freeze rule)
		if entry.default then
			local placed, line = Default(entry)
			if placed then
				Measured(rec, entry, false)
			elseif type(line) == "string" then
				MelloUI:Print(line)
			end
		elseif entry.follow and Shown(entry) and not Locked(frame) and not Safe.GamepadUI() then
			local was = entry.placing
			entry.placing = true
			local ok, err = pcall(Raw(frame, "Hide"), frame)
			entry.placing = was
			if not ok then
				Report(err)
			end
		end
		return true
	end

	function LayoutSession.ResetAll()
		if not LayoutSession.Active() then
			return 0
		end
		local n, done = 0, {}
		for i = 1, #entries do
			local entry = entries[i]
			local key = entry.key
			if entry.group ~= "tool" and not (key ~= nil and done[key]) and Live(entry) then
				local rec = Held(entry)
				if entry.save or (key ~= nil and (Stored(key) ~= nil or (rec and rec.pos ~= nil))) or Waiting(entry) then
					if key ~= nil then
						done[key] = true
					end
					if LayoutSession.Reset(entry) then
						n = n + 1
					end
				end
			end
		end
		return n
	end

	function LayoutSession.Holds(entry)
		return type(entry) == "table" and Held(entry) ~= nil
	end

	function LayoutSession.Pos(entry)
		local rec = type(entry) == "table" and Held(entry)
		return (rec and not rec.reset) and rec.pos or nil
	end

	function LayoutSession.IsReset(entry)
		local rec = type(entry) == "table" and Held(entry)
		return (rec and rec.reset) and true or false
	end

	-- one record counts: a reset, or a pending place unlike the stored one
	-- (keyed, not `save`), else the snapshot's; a place moved back exactly is
	-- none
	local function Counts(rec)
		if rec.reset then
			return true
		end
		if not rec.pos then
			return false
		end
		local entry = rec.entry
		local was = (entry.key ~= nil and not entry.save and Stored(entry.key)) or rec.snap.pos
		return not Alike(rec.pos, was, MelloUI:EntryBase(entry), entry.frame)
	end

	function LayoutSession.Count()
		if not LayoutSession.Active() then
			return 0
		end
		local n = 0
		local recs = session.recs
		for i = 1, #recs do
			if Counts(recs[i]) then
				n = n + 1
			end
		end
		return n
	end

	-- this element's change counts (its plate's pending mark: Count's rule)
	function LayoutSession.Differs(entry)
		if not LayoutSession.Active() then
			return false
		end
		local rec = type(entry) == "table" and Held(entry) or nil
		return rec ~= nil and Counts(rec)
	end

	function LayoutSession.Touched()
		local list = {}
		if LayoutSession.Active() then
			for i, rec in ipairs(session.recs) do
				list[i] = rec.entry
			end
		end
		return list
	end

	function LayoutSession.Drop(entry)
		local rec = type(entry) == "table" and Held(entry)
		if not rec then
			return false
		end
		Remove(session, rec)
		Undo(rec)
		MelloUI:Fire("mover", "released", rec.entry)
		return true
	end

	function LayoutSession.Release(entry)
		local s = session
		local rec = s and type(entry) == "table" and (s.byEntry[entry] or (entry.key ~= nil and s.byKey[entry.key])) or nil
		if not rec then
			return false
		end
		Remove(s, rec)
		MelloUI:Fire("mover", "released", rec.entry)
		return true
	end

	-- Save's writes, each record in its own pcall (one that raises is
	-- reported; the rest still commit); true when a keyed place was written
	local function CommitOne(rec, positions)
		local entry = rec.entry
		if entry.save then
			if rec.reset then
				if entry.reset then
					entry.reset()
				end
			elseif rec.pos then
				entry.save(entry.frame, Copy(rec.pos))
			end
			return false
		end
		if rec.reset then
			local wrote = entry.key ~= nil and positions[entry.key] ~= nil
			if entry.key ~= nil then
				positions[entry.key] = nil
			end
			if entry.reset then
				entry.reset()
			end
			return wrote
		end
		if entry.key ~= nil and rec.pos then
			positions[entry.key] = Copy(rec.pos)
			return true
		end
		return false
	end

	local function CommitAll(recs)
		local positions = Positions(true)
		local wrote = false
		for i = 1, #recs do
			local ok, did = pcall(CommitOne, recs[i], positions)
			if not ok then
				Report(did)
			elseif did then
				wrote = true
			end
		end
		if wrote then
			Written(positions)
		end
	end

	function LayoutSession.Commit()
		if not LayoutSession.Active() then
			return false
		end
		local s = session
		local n = LayoutSession.Count()
		-- off FIRST: every read and write below is the store's, and the
		-- owners' own saves (through SavePosition) land there
		session = nil
		local ok, err = pcall(MelloUI.Batch, MelloUI, CommitAll, s.recs)
		if not ok then
			Report(err)
		end
		Released(s.recs)
		Ended(s, "saved", n)
		return true, n
	end

	function LayoutSession.Discard()
		if not LayoutSession.Active() then
			return false
		end
		local s = session
		session = nil
		local recs = s.recs
		-- (a window the reset closed stays closed: its stored place applies
		-- on its next show)
		for i = #recs, 1, -1 do
			Undo(recs[i])
		end
		Released(recs)
		Ended(s, "discarded")
		return true
	end

	function LayoutSession.Abandon(reason)
		local s = session
		if not s then
			return false
		end
		session = nil
		-- the store now (a profile's, about to be the installer's) is the
		-- truth: nothing put back over it from the snapshots
		local recs = s.recs
		for i = 1, #recs do
			local rec = recs[i]
			local entry = rec.entry
			if not entry.save then
				local live = Live(entry)
				local placed = live and entry.key ~= nil and Stored(entry.key) ~= nil and MelloUI:RestorePosition(entry.key, entry.frame)
				if not placed and not (live and Default(entry)) then
					Unwind(rec)
				end
			end
		end
		Released(recs)
		Ended(s, "abandoned", reason)
		return true
	end

	-- a new UI Scale or resolution: the shown elements with a saved place put
	-- back, so they stay on the new screen (the hidden ones on their next
	-- show); a pending place is the place here
	MelloUI:On("scale", function(reason)
		if reason ~= "uiscale" then
			return
		end
		for i = 1, #entries do
			local entry = entries[i]
			if not entry.moving and Shown(entry) and Live(entry) then
				local rec = Held(entry)
				if rec then
					if rec.pos then
						LayoutSession.Hang(entry)
					end
				elseif not entry.save and entry.key ~= nil then
					local placed, why = MelloUI:RestorePosition(entry.key, entry.frame)
					if not placed and why == "combat" and entry.follow then
						Later(entry)
					end
				end
			end
		end
	end, "Core mover")

	-- (2.1.0; the user, 2026-11-03: "the profiles section in the configurator to update the saving of placements of
	-- bag bar, micro bar, action bars and every other window") A profile saved carries every element's place as it
	-- stands: the store's where it has one, else measured now -- a bar still following the game's frame, an Edit Mode
	-- system the store let go at login (Edit Mode's layout held it), a part at its default (the wowsim measure: a
	-- profile held 32 places, none of the action bars', the micro menu's, the bag bar's, the experience bar's, the
	-- unit frames' or the cast bar's). Shown: from its rect, as Edit Layout's Save keeps it (Measure); hidden: its own
	-- anchor while it hangs on the screen. Not the windows (the game lays a closed one out afresh; theirs are the
	-- places the player gave them), nor an owner that keeps its own (`save`: the Quest Tracker's settings), nor an Edit
	-- Mode system in Edit Mode's own default place (it hangs on another one -- the end caps on the main bar, 2 units
	-- off the screen's bottom, which a place of the store's would keep on it -- and stays Edit Mode's).
	--   MelloUI:SnapshotPlaces() -> { [key] = pos }   the places the store lacks, in its form
	local function AtEditModeDefault(frame)
		if type(frame.IsInDefaultPosition) ~= "function" then
			return false
		end
		local ok, default = pcall(frame.IsInDefaultPosition, frame)
		return ok and not Secret(default) and default == true
	end

	local function SnapshotOf(entry)
		local frame = entry.frame
		if AtEditModeDefault(frame) then
			return nil
		end
		local point, relPoint, x, y
		if Shown(entry) then
			point, relPoint, x, y = Measure(frame, entry.anchor)
		else
			local ok, p, rel, rp, ox, oy = pcall(frame.GetPoint, frame, 1)
			if ok and not (Secret(p) or Secret(rp)) and POINT_X[p] and POINT_X[rp] and (rel == nil or rel == UIParent) then
				ox, oy = Finite(ox), Finite(oy)
				if ox and oy then
					point, relPoint, x, y = p, rp, Round(ox, 10), Round(oy, 10)
				end
			end
		end
		if not point then
			return nil
		end
		return { point = point ~= "BOTTOMLEFT" and point or nil, relPoint = relPoint ~= "CENTER" and relPoint or nil, x = x, y = y }
	end

	function MelloUI:SnapshotPlaces()
		-- (every owner's elements registered first, as Edit Layout's open does: a profile saved before Edit Layout was
		-- opened this session holds them too; not in a fight)
		if not InCombatLockdown() then
			for i = 1, #sources do
				local ok, err = pcall(sources[i])
				if not ok then
					Report(err)
				end
			end
		end
		local out = {}
		for i = 1, #entries do
			local entry = entries[i]
			local key = entry.key
			if key ~= nil and not entry.save and entry.group ~= "window" and Stored(key) == nil and Live(entry) then
				local ok, pos = pcall(SnapshotOf, entry)
				if ok and pos then
					out[key] = pos
				elseif not ok then
					Report(pos)
				end
			end
		end
		return out
	end

	-- ... and a profile loaded puts every element it holds a place for there (MelloUI:ApplySettingsText, after the
	-- modules came up again). The owners that place themselves as they come up do so as well; this is every other one
	-- (the wowsim measure: Swing Timers' melee bar and the Level Up Card kept the places the last profile gave them).
	-- One it holds none for is left to its owner (never its default laid here: Edit Mode's layout and the installer's
	-- fit lay those -- laid here, the fit that follows a load waited for good, inst/setup C8). Not the windows (a
	-- closed one takes its place on its next show), nor an owner keeping its own. In a fight: once it is over.
	--   MelloUI:PlaceAllFromStore()
	local placeAfterFight
	function MelloUI:PlaceAllFromStore()
		if InCombatLockdown() then
			if not placeAfterFight then
				placeAfterFight = CreateFrame("Frame")
				placeAfterFight:SetScript("OnEvent", Wrap("mover: a profile's places after the fight", function(f)
					f:UnregisterEvent("PLAYER_REGEN_ENABLED")
					MelloUI:PlaceAllFromStore()
				end, "script"))
			end
			placeAfterFight:RegisterEvent("PLAYER_REGEN_ENABLED")
			return
		end
		for i = 1, #entries do
			local entry = entries[i]
			if entry.key ~= nil and not entry.save and not entry.moving and entry.group ~= "window" and Live(entry)
				and Stored(entry.key) then
				MelloUI:RestorePosition(entry.key, entry.frame)
			end
		end
	end
end

local copyFrame

-- The copy window (/mellolog, the dumps, a profile's share string): a large
-- text box to select and copy from. In PASTE mode (MelloUI:ShowPaste) the
-- box takes typing and Import hands the text on; otherwise whatever is typed
-- is put back at once. An own window on the one shell (WINDOW-RULES 6; the
-- audit of 2026-09-29: it was the last one on the game's templates), built on
-- its first open: the corner ring, its title on the plate in the title face,
-- the flat close, Escape, its place in the one mover (the store's 'copy',
-- dragged by its top at any time, back in the middle with its Reset in Edit
-- Layout), the text on the dark inner panel (the eye strain rule) and the
-- widget set's Import. The look is the 'copy' area's (Kit.Areas).
local COPY_W, COPY_H = 760, 480
local COPY_TITLE = "MelloUI: "   -- (plain: the plate paints its title)
local COPY_TOP = -64      -- the text's panel under the corner ring
local COPY_EDGE = 28      -- the panel's margin (on the calm ground, clear of its band)
local COPY_FOOT = 56      -- the band under the panel: the hint and Import
local COPY_BUTTON_W, COPY_BUTTON_H = 120, 24

local function CopyFrame()
	if copyFrame then
		return copyFrame
	end
	local W = MelloUI.Widgets
	local f = CreateFrame("Frame", "MelloUICopyFrame", UIParent)
	f:SetSize(COPY_W, COPY_H)
	f:SetPoint("CENTER")
	-- (the configurator walk, 2026-11-04: Edit Layout's Share lay under the element plates, FULLSCREEN) over them
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:Hide()
	-- (its own script before the shell's and the mover's hooks: SetScript
	-- drops hooks; review, 2026-09-25)
	f:SetScript("OnHide", function() f.onAccept = nil end)
	local shell = MelloUI.Kit:OwnWindow(f, { area = "copy", ring = { at = "tl" }, plate = "rail", title = "MelloUI",
		close = true, escape = true, fit = true, sounds = true, calm = true,
		mover = { key = "copy", plainDrag = "always", label = "Copy window" } })
	f.shell, f.title = shell, shell.title
	local body = W.Panel(f)   -- (placed by the look: Lay, below)
	f.body = body
	-- (the scroll bar inside the panel, on its right)
	local scroll = CreateFrame("ScrollFrame", "MelloUICopyScroll", body, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", body, "TOPLEFT", 10, -8)
	scroll:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -30, 8)
	f.scroll = scroll
	-- (2.1.116: the game's classic bar, as the configurator's page has; the Book's groove and knob in Oldschool's look)
	if W.BookScrollBar and scroll.ScrollBar then
		W.BookScrollBar(scroll.ScrollBar)
	end
	local edit = CreateFrame("EditBox", "MelloUICopyEdit", scroll)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetFontObject(ChatFontNormal)
	W.Paint(edit, "text", "text")
	edit:SetScript("OnEscapePressed", function() f:Hide() end)
	edit:SetScript("OnEditFocusGained", function(self)
		if not f.onAccept then
			self:HighlightText()
		end
	end)
	-- typing must not change the text: put it back (not while pasting)
	edit:SetScript("OnTextChanged", function(self, userInput)
		if userInput and not f.onAccept then
			self:SetText(f.text or "")
			self:HighlightText()
		end
	end)
	scroll:SetScrollChild(edit)
	f.edit = edit
	-- the band under the panel: what the keys do (full-size text: no small
	-- text on the window's ground), and Import while pasting
	f.hint = W.Text(f, "GameFontHighlight", nil, "text")
	f.accept = W.Button(f, "Import", COPY_BUTTON_W, shell, { height = COPY_BUTTON_H, gold = true, onClick = function()
		local fn = f.onAccept
		if fn and fn(f.edit:GetText()) then
			f:Hide()
		end
	end })
	-- the panel, the text's width and the band under it on the look's inset
	-- (onelook, the modern shell: under its strip on the one inset; the
	-- painted one: under the corner ring), again at every look switch
	local function Lay(sh)
		local edge, top = sh:Inset(COPY_EDGE, COPY_TOP)
		body:SetPoint("TOPLEFT", f, "TOPLEFT", edge, top)
		body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -edge, COPY_FOOT)
		edit:SetWidth(COPY_W - 2 * edge - 44)
		f.hint:SetPoint("LEFT", f, "BOTTOMLEFT", edge + 4, COPY_FOOT / 2)
		f.accept:SetPoint("RIGHT", f, "BOTTOMRIGHT", -edge, COPY_FOOT / 2)
	end
	Lay(shell)
	shell:OnKit(Lay)
	copyFrame = f
	return f
end

-- Show `text` to be selected and copied.
function MelloUI:ShowText(title, text)
	local f = CopyFrame()
	local W = MelloUI.Widgets
	f.onAccept = nil
	f.accept:Hide()
	f.title:SetText(COPY_TITLE .. W.Tr(title or ""))
	f.text = text or ""
	f.edit:SetText(f.text)
	f:Show()
	-- (2.1.90: Safe.Focus -- in the Gamepad UI the keyboard is never taken from the game's chat line; the player's click
	-- on the text takes it, and the box marks all of it then)
	if Safe.Focus(f.edit) then
		f.hint:SetText(W.Tr("Ctrl+A, Ctrl+C to copy  -  Esc closes"))
		f.edit:HighlightText()
	else
		f.hint:SetText(W.Tr("Click the text, then Ctrl+C to copy  -  Esc closes"))
	end
end

-- An empty box to paste into; Import calls onAccept(text), and the window
-- closes when it returns true.
function MelloUI:ShowPaste(title, onAccept)
	local f = CopyFrame()
	local W = MelloUI.Widgets
	f.onAccept = onAccept
	f.accept:Show()
	f.title:SetText(COPY_TITLE .. W.Tr(title or ""))
	f.text = ""
	f.edit:SetText("")
	f:Show()
	if Safe.Focus(f.edit) then
		f.hint:SetText(W.Tr("Ctrl+V to paste  -  Esc closes"))
	else
		f.hint:SetText(W.Tr("Click the box, then Ctrl+V to paste  -  Esc closes"))
	end
end

function MelloUI:ShowLog(title)
	self:ShowText((title or "log") .. string.format("  (%d lines)", #log), table.concat(log, "\n"))
end

SLASH_MELLOLOG1 = "/mellolog"
SlashCmdList.MELLOLOG = function(msg)
	if msg == "clear" then
		MelloUI:ClearLog()
		MelloUI:Print("Log cleared.")
		return
	end
	MelloUI:ShowLog("log")
end

-- Chat lines nobody asked for: something learned, settings restored late, a
-- hint. Replies to slash commands use Print and always show; these can be
-- turned off with Tweaks > Chat Notices.
function MelloUI:Notice(msg, ...)
	local tweaks = self.db and self.db.modules and self.db.modules.Tweaks
	if tweaks and tweaks.chatNotices == false then
		return
	end
	self:Print(msg, ...)
end

-- One-time hint after the update that moved the settings out of Options > AddOns.
-- The flag lives in the Tweaks settings (a personal key: kept by the saved
-- variables, never by a profile). It
-- yields to the installer (its window shows, its countdown runs, or its
-- first-login check has not decided yet): the installer marks the tip shown
-- when it opens.
function MelloUI:ShowMenuButtonTip()
	local tweaks = self.db and self.db.modules and self.db.modules.Tweaks
	if not tweaks or tweaks.menuTipShown then
		return
	end
	local installer = self.Installer
	if type(installer) == "table" and type(installer.Busy) == "function" and installer:Busy() then
		return
	end
	tweaks.menuTipShown = true
	self:Notice("The settings have their own window now: the MelloUI button in the game menu (Escape), or /mello.")
end

-- Fill missing keys of tbl from defaults (shallow, one nested level for tables).
local function ApplyDefaults(tbl, defaults)
	for k, v in pairs(defaults) do
		if type(v) == "table" then
			if type(tbl[k]) ~= "table" then
				tbl[k] = {}
			end
			ApplyDefaults(tbl[k], v)
		elseif tbl[k] == nil then
			tbl[k] = v
		end
	end
	return tbl
end
MelloUI.ApplyDefaults = ApplyDefaults

-- Safe call wrapper so one broken module cannot take the whole addon down.
local function SafeCall(module, method, ...)
	local fn = module[method]
	if type(fn) ~= "function" then
		return true
	end
	local perf = MelloUI.Perf
	local t0, m0 = perf and debugprofilestop(), perf and collectgarbage("count")
	local ok, err = pcall(fn, module, ...)
	if perf then
		perf:ModuleCall(module.name, method, debugprofilestop() - t0, collectgarbage("count") - m0)
	end
	if not ok then
		MelloUI:Print("|cffff4040Error|r in module '%s' (%s): %s", module.name, method, tostring(err))
	end
	return ok
end

--------------------------------------------------------------------------------
-- Module registry
--------------------------------------------------------------------------------

-- the modules as registered (MelloUI:ModulesInOrder), and the types of the
-- registry's own fields (see the header): checked, kept as given
MelloUI.moduleList = {}
local REGISTRY_FIELDS = { flavour = "string", group = "string", window = "table", tweak = "table", area = "table",
	navOrder = "number" }
REGISTRY_FIELDS.new = "string"   -- (0.14.0: a new module's New tag, the update it came with)
REGISTRY_FIELDS.slash = "string"   -- (0.17.1: its short /mello word)
-- (2.1.20, the Animations page) the word of its own switch row's Play: the module's `Plays[word]` (an option's own
-- `play` names one the same way; Core/Preview.lua's Preview:Once plays it)
REGISTRY_FIELDS.play = "string"

-- MelloUI's features that ship as addons of their own (0.19.9; the user,
-- 2026-10-08: docs/plans/split-addons.md): module name -> { addon, title }.
-- Each is a MelloUI_<x> folder (## Dependencies: MelloUI, ## X-MelloUI-Feature:
-- <module> -- or several, one addon for both: Frame Effects' Heal Flight and
-- Frame Effects, 2026-10-09) the game loads right after MelloUI, so it registers as every
-- module does and counts on a script budget of its own. MelloUI's own switch
-- stays its one switch; one the player turned off in the game's AddOns list is
-- not loaded: the configurator says so where its switch stands, and its saved
-- settings stay as they are (profiles carry them: Backup.lua).
MelloUI.Features = {
	Chat = { addon = "MelloUI_Chat", title = "Chat" },
	CombatText = { addon = "MelloUI_CombatText", title = "Combat Text" },
	QuestList = { addon = "MelloUI_QuestList", title = "Quest List" },
	GroupFrames = { addon = "MelloUI_GroupFrames", title = "Group Frames" },
	HealFlight = { addon = "MelloUI_FrameEffects", title = "Heal Flight" },
	FrameEffects = { addon = "MelloUI_FrameEffects", title = "Frame Effects" },
	Route = { addon = "MelloUI_Route", title = "Route" },
	VoiceOver = { addon = "MelloUI_VoiceOver", title = "Voice Over" },
	PersonalDisplay = { addon = "MelloUI_PersonalDisplay", title = "Personal Display" },
	Map = { addon = "MelloUI_Map", title = "Map" },
	-- (1.2.0, docs/plans/dungeon-info.md) Dungeon Info: the map's column, a dungeon's bosses and loot
	DungeonInfo = { addon = "MelloUI_DungeonInfo", title = "Dungeon Info" },
	-- (2.1.116, docs/plans/dungeon-call.md) Dungeon Call: your group finder listing calls the MelloUI players who fit
	DungeonCall = { addon = "MelloUI_DungeonCall", title = "Dungeon Call" },
	-- (2.1.116, docs/plans/universal-book.md) the book: MelloUI's own Character window in place of the game's
	Book = { addon = "MelloUI_Book", title = "Book" },
	-- (one look, stage I) the painted reskin, MelloUI_Oldschool: every module
	-- of its painted skins (its TOC's '## X-MelloUI-Feature:' line names them)
	CharacterPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	DialogPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	MacroPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	EditModePanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	AddonListPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	OptionsPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	QuestDialogPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	MerchantPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	AuctionHousePanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	TrainerPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	TabardPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	TaxiPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	MailPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	BankPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	GuildBankPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	TradePanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	LootPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ItemTextPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	CharterPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	InspectPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	DressUpPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	BarberShopPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	SocketingPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	StablePanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	PvPPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	BattlefieldMapPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ReadyPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	StackSplitPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ColorPickerPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	CalendarPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ClockPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ChannelPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	HelpPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ChatConfigPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },   -- (2.1.117) the chat settings window
	ProfessionsPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	SpellBookPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	LegacyPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	QuestLogPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	GuildPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	GroupFinderPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	CollectionsPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	UnitFramePanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	CastBarPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	RaidFramePanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ActionBarPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	BackpackPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	MinimapKit = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	TrackerPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	SocialPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ChatPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	DamageMeterPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	TooltipPanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	ChatBubblePanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	NameplatePanel = { addon = "MelloUI_Oldschool", title = "Oldschool" },
	TalkScroll = { addon = "MelloUI_Oldschool", title = "Oldschool" },
}

-- a feature of its own addon that is not loaded (turned off in AddOns)
function MelloUI:FeatureNotLoaded(name)
	return self.Features[name] ~= nil and self.modules[name] == nil
end

function MelloUI:RegisterModule(name, module)
	assert(type(name) == "string" and name ~= "", "MelloUI:RegisterModule requires a name")
	assert(not self.modules[name], "MelloUI module '" .. name .. "' is already registered")

	module = module or {}
	module.name = name
	module.title = module.title or name
	module.desc = module.desc or ""
	module.defaults = module.defaults or {}
	module.options = module.options or {}
	assert(module.keep == nil or type(module.keep) == "table", "MelloUI module '" .. name .. "': keep must be a list of keys")
	-- a registry field of the wrong type: reported and left off, so only the
	-- tile or row that would read it goes without; an error here would take
	-- the whole module (and the rest of its file) out (review, 2026-09-25)
	local icon = module.icon
	if icon ~= nil and type(icon) ~= "string" and type(icon) ~= "number" then
		Report("MelloUI module '" .. name .. "': icon must be a texture path or a file id")
		module.icon = nil
	end
	for field, kind in pairs(REGISTRY_FIELDS) do
		if module[field] ~= nil and type(module[field]) ~= kind then
			Report("MelloUI module '" .. name .. "': " .. field .. " must be a " .. kind)
			module[field] = nil
		end
	end
	if module.enabledByDefault == nil then
		module.enabledByDefault = true
	end
	module.isEnabled = false

	self.modules[name] = module
	table.insert(self.moduleOrder, name)
	self.moduleList[#self.moduleList + 1] = module

	-- Late registration (after login) still gets initialised.
	if self.initialized then
		self:InitModule(module)
	end

	return module
end

function MelloUI:GetModule(name)
	return self.modules[name]
end

function MelloUI:IterateModules()
	local i = 0
	return function()
		i = i + 1
		local name = self.moduleOrder[i]
		if name then
			return name, self.modules[name]
		end
	end
end

-- The modules in the order they registered (the TOC's): the list kept as
-- they come, not a copy, so read it and do not change it (for the lists
-- the configurator and the installer make from the registry's fields).
function MelloUI:ModulesInOrder()
	return self.moduleList
end

--------------------------------------------------------------------------------
-- CPU profiling (/mello cpu, needs the scriptProfile CVar)
--------------------------------------------------------------------------------

MelloUI.profiled = {}

-- Register a frame (its script handlers) or a function so that /mello cpu can
-- report how much CPU it used. Costs nothing while profiling is off.
function MelloUI:Profile(moduleName, label, target)
	if target ~= nil then
		self.profiled[#self.profiled + 1] = { module = moduleName, label = label, target = target }
	end
	return target
end

function MelloUI:GetModuleDB(name)
	local module = self.modules[name]
	if not module then
		return nil
	end
	self.db.modules[name] = self.db.modules[name] or {}
	return ApplyDefaults(self.db.modules[name], module.defaults)
end

function MelloUI:IsModuleEnabled(name)
	local module = self.modules[name]
	if not module then
		return false
	end
	local flag = self.db.enabled[name]
	if flag == nil then
		return module.enabledByDefault
	end
	return flag
end

function MelloUI:SetModuleEnabled(name, enabled)
	local module = self.modules[name]
	if not module then
		return
	end
	enabled = not not enabled
	self.db.enabled[name] = enabled

	if not self.initialized then
		return
	end

	if enabled and not module.isEnabled then
		module.isEnabled = true
		SafeCall(module, "OnEnable", self:GetModuleDB(name))
	elseif not enabled and module.isEnabled then
		module.isEnabled = false
		SafeCall(module, "OnDisable", self:GetModuleDB(name))
	end
	self:Fire("module", name, enabled)
end

-- Called by the config panel when a module setting changes.
function MelloUI:NotifySettingChanged(name, key, value)
	local module = self.modules[name]
	if not module then
		return
	end
	local db = self:GetModuleDB(name)
	db[key] = value
	if module.isEnabled then
		SafeCall(module, "OnSettingChanged", key, value, db)
	end
	-- last, after everything above (held until the end of a Batch)
	self:Fire("setting", name, key, value)
end

--------------------------------------------------------------------------------
-- Areas (2.1.6): the parts of the screen a player can give back to the game whole. Every module that draws
-- on one asks here first, so its one switch takes everything MelloUI puts there (OpTick, Discord 2026-11-05: with the
-- unit frames' and the nameplates' switches off, MelloUI's numbers stayed on the player frame and its icons on the
-- plates; the user: "maybe people want to use all other features but not the unitframes").
--
--   local Area = MelloUI.Area
--   Area.On(key) -> bool               MelloUI may draw in the area: its switch is on (the saved flag, so a module
--                                      asking in the login's start-up pass reads the same answer as after it)
--   Area.Holds(key, region) -> bool    the region is in the area: one of its frames or under one (ours standing in
--                                      for the game's are their children); read once per region
--   Area.Listen(key, fn, owner)        fn(on) the frame after the area's switch moved (the bus's 'module' for its
--                                      module: once however often it moved, with its state then -- never inside a
--                                      profile load's switching pass; never in the login's start-up pass either:
--                                      OnEnable reads Area.On then)
--
-- The areas, each switched by one module (a module the player switches: off is the game's own, untouched):
--   unitframes   Unit Frames (UI Modifications' row, on the player's, target's, focus's and pet's pages): those
--                frames, their targets', the game's party frames and the boss frames
--   nameplates   Nameplates (UI Modifications' row, on the Nameplates page): every nameplate
--   actionbars   Action Bars (its row on the Bars page): the action bars, the stance, pet and possess bars, the
--                micro menu, the bag bar and the experience bars
-- MelloUI's own windows and the Fader's and Dark Mode's own choices are not an area's: a player picks those one by one.
--------------------------------------------------------------------------------

do
	local Area = {}
	MelloUI.Area = Area

	local SWITCH = { unitframes = "UnitFrames", nameplates = "Nameplates", actionbars = "ActionBars" }
	Area.SWITCH = SWITCH   -- (read only: the tests and the configurator's rows)

	-- the frames each area is made of, by the game's global names (looked up when asked: the boss frames and the focus
	-- frame come with their addons); MelloUI's own unit frames standing in are children of the game's they stand on
	local ROOTS = {
		unitframes = { "PlayerFrame", "TargetFrame", "TargetFrameToT", "FocusFrame", "FocusFrameToT", "PetFrame",
			"PartyFrame", "Boss1TargetFrame", "Boss2TargetFrame", "Boss3TargetFrame", "Boss4TargetFrame", "Boss5TargetFrame" },
		actionbars = { "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight",
			"MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar",
			"MicroMenuContainer", "BagsBar", "StatusTrackingBarManager", "MainStatusTrackingBarContainer",
			"SecondaryStatusTrackingBarContainer" },
	}
	local PLATE = "^NamePlate%d+$"   -- (the game's nameplates: NamePlate1, NamePlate2 ...)
	local DEPTH = 10                 -- (a region's parents looked at, at most)

	function Area.On(key)
		local name = SWITCH[key]
		-- (no such area, before the saved settings, or its switch's module not there -- a file that failed to load
		-- must not take a whole area off with it: nothing is held back)
		if not (name and MelloUI.db and MelloUI.modules and MelloUI.modules[name]) then
			return true
		end
		return MelloUI:IsModuleEnabled(name) and true or false
	end

	-- the area's frames standing now: [frame] = true (made per ask: Holds caches its answers)
	local function Roots(key)
		local set = {}
		for _, name in ipairs(ROOTS[key] or {}) do
			local f = rawget(_G, name)
			if type(f) == "table" then
				set[f] = true
			end
		end
		return set
	end

	local held = {}   -- [key] = { [region] = bool }, weak keys: a region's answer, read once
	for key in pairs(SWITCH) do
		held[key] = setmetatable({}, { __mode = "k" })
	end

	local function Named(f, pattern)
		local ok, name = pcall(f.GetName, f)
		return ok and type(name) == "string" and name:find(pattern) ~= nil
	end

	function Area.Holds(key, region)
		local cache = held[key]
		if not (cache and type(region) == "table") then
			return false
		end
		local was = cache[region]
		if was ~= nil then
			return was
		end
		local roots = key ~= "nameplates" and Roots(key) or nil
		local cur, found = region, false
		for _ = 1, DEPTH do
			if roots and roots[cur] or (not roots and Named(cur, PLATE)) then
				found = true
				break
			end
			local ok, parent = pcall(cur.GetParent, cur)
			cur = ok and parent or nil
			if type(cur) ~= "table" then
				break
			end
		end
		cache[region] = found
		return found
	end

	-- the listeners by area: one list each, an owner's again replaces its own; run once a frame after a switch, with
	-- the area's state then (a profile load turns an area off and on in one pass: they run once, outside it, and
	-- never spend its share of the Lua budget)
	local listeners, due = {}, {}
	for key in pairs(SWITCH) do
		listeners[key] = { fns = {}, owners = {} }
	end
	local function RunDue()
		for key in pairs(due) do
			due[key] = nil
			local on, l = Area.On(key), listeners[key]
			for i = 1, #l.fns do
				local ok, err = pcall(l.fns[i], on)
				if not ok then
					Report(err)
				end
			end
		end
	end
	local function Due(key)
		if next(due) == nil then
			if C_Timer and C_Timer.After then
				C_Timer.After(0, RunDue)
			else
				due[key] = true
				RunDue()   -- (a world with no timer: at once)
				return
			end
		end
		due[key] = true
	end
	local byModule = {}
	for key, name in pairs(SWITCH) do
		byModule[name] = key
	end
	MelloUI:On("module", function(module)
		local key = byModule[module]
		if key and #listeners[key].fns > 0 then
			Due(key)
		end
	end, "MelloUI.Area")

	function Area.Listen(key, fn, owner)
		local l = listeners[key]
		assert(l and type(fn) == "function", "MelloUI.Area.Listen(key, fn, owner): an area and a function")
		owner = owner or fn
		for i = 1, #l.owners do
			if l.owners[i] == owner then
				l.fns[i] = fn
				return
			end
		end
		l.fns[#l.fns + 1], l.owners[#l.owners + 1] = fn, owner
	end
end

--------------------------------------------------------------------------------
-- Colours (2.1.9): the class, power and reaction colours a player picks on Look > Colours (the user, 2026-11-06: "custom
-- coloring options for people to custom choose from a colour wheel to colour classes, mana bars, power bars, etc"). The
-- one place MelloUI reads those colours: a pick first, else the game's. Nothing is ever written on the game's tables
-- (RAID_CLASS_COLORS, PowerBarColor, FACTION_BAR_COLORS: hard rule 1), so the game's own windows keep the game's colours.
--
--   local Colours = MelloUI.Colours
--   Colours.Class(class) -> r, g, b        nil for no such class. A secret class keys no table: the game's own lookup
--                                          answers it in kind (its values secret, a pick not asked)
--   Colours.ClassHex(class) -> "ffrrggbb"  for a text's colour code (nil for a secret class or none)
--   Colours.Power(token) -> r, g, b        "MANA", "RAGE" ...; nil for none or a secret token
--   Colours.PowerPicked(token) -> r, g, b  only a player's pick: the game's power art carries its own colour, so a pick
--                                          swaps it for the game's colourable fill
--   Colours.Reaction(reaction) -> r, g, b  UnitReaction's 1-8
--   Colours.Dispel(type) -> r, g, b        (2.1.54) an aura type's: "Magic", "Curse", "Disease", "Poison", "Bleed",
--                                          "None" (no type) -- the type borders' tint (Modules/Auras.lua)
--   Colours.Game(value) -> r, g, b         a row's default, the game's colour by name: "class:MAGE", "power:MANA",
--                                          "reaction:4" (W.ColourValue reads them; nil for any other value)
--   the bus's "colours"                    the frame after a pick moved (a drag on the wheel moves it many times), or the
--                                          module was switched: everything painted with one paints again
--------------------------------------------------------------------------------

do
	local Colours = {}
	MelloUI.Colours = Colours

	local Secret = MelloUI.Safe.IsSecret

	-- (the game's lists, Camelot's Constants.lua and PowerBarColor; the names the game's own, from its tables when the
	-- file loads, these where a world has none)
	local CLASSES = {
		{ key = "WARRIOR", label = "Warrior" }, { key = "PALADIN", label = "Paladin" }, { key = "PRIEST", label = "Priest" },
		{ key = "SHAMAN", label = "Shaman" }, { key = "DRUID", label = "Druid" }, { key = "ROGUE", label = "Rogue" },
		{ key = "MAGE", label = "Mage" }, { key = "WARLOCK", label = "Warlock" }, { key = "HUNTER", label = "Hunter" },
	}
	Colours.CLASSES = CLASSES   -- (2.1.84: the game's classes for whoever lists them -- Mail Recipients' class pick)
	local POWERS = {
		{ key = "MANA", label = "Mana" }, { key = "RAGE", label = "Rage" }, { key = "ENERGY", label = "Energy" },
		{ key = "FOCUS", label = "Focus" },
	}
	-- the game paints 1-2 alike and 5-8 alike (FACTION_BAR_COLORS): one pick each
	local REACTIONS = {
		{ key = 2, label = "Hostile" }, { key = 3, label = "Unfriendly" }, { key = 4, label = "Neutral" },
		{ key = 5, label = "Friendly" },
	}
	local REACTION_OF = { 2, 2, 3, 4, 5, 5, 5, 5 }
	-- (2.1.54; the user, 2026-11-15: "colour the Borders depending on the Debuff / Buff Type", the pick "D, colour
	-- wheels") the aura types the game colours (DEBUFF_TYPE_<TYPE>_COLOR; "None": a debuff with no type)
	local DISPELS = {
		{ key = "Magic", label = "Magic" }, { key = "Curse", label = "Curse" }, { key = "Disease", label = "Disease" },
		{ key = "Poison", label = "Poison" }, { key = "Bleed", label = "Bleed" }, { key = "None", label = "Untyped" },
	}
	Colours.DISPELS = DISPELS

	local M   -- (the module, below; a world without the registry has no picks)

	-- a pick's colour, nil without one: its "#rrggbb" read once per value (a default names the game's)
	local seen = {}
	local function Picked(key)
		if not (M and M.isEnabled) then
			return nil
		end
		local mods = MelloUI.db and MelloUI.db.modules
		local db = mods and mods.Colours
		local v = db and db[key]
		if type(v) ~= "string" or v:byte(1) ~= 35 then
			return nil
		end
		local s = seen[key]
		if not s or s.v ~= v then
			local hex = v:match("^#(%x%x%x%x%x%x)$")
			s = { v = v }
			if hex then
				s.r = tonumber(hex:sub(1, 2), 16) / 255
				s.g = tonumber(hex:sub(3, 4), 16) / 255
				s.b = tonumber(hex:sub(5, 6), 16) / 255
			end
			seen[key] = s
		end
		return s.r, s.g, s.b
	end

	-- a game's table entry as plain numbers
	local function RGBOf(c)
		if type(c) ~= "table" then
			return nil
		end
		local r, g, b = c.r, c.g, c.b
		if Secret(r) or Secret(g) or Secret(b) or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
			return nil
		end
		return r, g, b
	end

	local function Entry(tableName, key)
		local list = rawget(_G, tableName)
		return type(list) == "table" and list[key] or nil
	end

	local function GameClassObject(class)
		local CC = rawget(_G, "C_ClassColor")
		if type(CC) == "table" and type(CC.GetClassColor) == "function" then
			local ok, c = pcall(CC.GetClassColor, class)
			if ok and type(c) == "table" then
				return c
			end
		end
		return nil
	end

	local function GameClass(class)
		local r, g, b = RGBOf(Entry("RAID_CLASS_COLORS", class))
		if r then
			return r, g, b
		end
		local c = GameClassObject(class)
		if c and c.GetRGB then
			return c:GetRGB()
		end
		return nil
	end

	function Colours.Class(class)
		if Secret(class) then
			local c = GameClassObject(class)
			if c and c.GetRGB then
				return c:GetRGB()
			end
			return nil
		end
		if type(class) ~= "string" then
			return nil
		end
		local r, g, b = Picked("class" .. class)
		if r then
			return r, g, b
		end
		return GameClass(class)
	end

	function Colours.ClassHex(class)
		if Secret(class) or type(class) ~= "string" then
			return nil
		end
		local r, g, b = Picked("class" .. class)
		if r then
			return string.format("ff%02x%02x%02x", r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5)
		end
		local c = GameClassObject(class) or Entry("RAID_CLASS_COLORS", class)
		if type(c) ~= "table" then
			return nil
		end
		if c.GenerateHexColor then
			return c:GenerateHexColor()
		end
		return c.colorStr
	end

	function Colours.PowerPicked(token)
		if Secret(token) or type(token) ~= "string" then
			return nil
		end
		return Picked("power" .. token)
	end

	function Colours.Power(token)
		if Secret(token) or type(token) ~= "string" then
			return nil
		end
		local r, g, b = Picked("power" .. token)
		if r then
			return r, g, b
		end
		return RGBOf(Entry("PowerBarColor", token))
	end

	function Colours.Reaction(reaction)
		if Secret(reaction) or type(reaction) ~= "number" then
			return nil
		end
		local step = REACTION_OF[reaction]
		local r, g, b
		if step then
			r, g, b = Picked("reaction" .. step)
		end
		if r then
			return r, g, b
		end
		return RGBOf(Entry("FACTION_BAR_COLORS", reaction))
	end

	-- the game's colour of an aura type (its global ColorMixin; a client with only DebuffTypeColor: that table's)
	local function GameDispel(name)
		if type(name) ~= "string" then
			return nil
		end
		local r, g, b = RGBOf(rawget(_G, "DEBUFF_TYPE_" .. name:upper() .. "_COLOR"))
		if r then
			return r, g, b
		end
		return RGBOf(Entry("DebuffTypeColor", name == "None" and "none" or name))
	end

	function Colours.Dispel(name)
		if Secret(name) or type(name) ~= "string" then
			return nil
		end
		local r, g, b = Picked("dispel" .. name)
		if r then
			return r, g, b
		end
		return GameDispel(name)
	end

	function Colours.Game(value)
		if type(value) ~= "string" then
			return nil
		end
		local kind, name = value:match("^(%l+):(%w+)$")
		if kind == "class" then
			return GameClass(name)
		elseif kind == "power" then
			return RGBOf(Entry("PowerBarColor", name))
		elseif kind == "reaction" then
			return RGBOf(Entry("FACTION_BAR_COLORS", tonumber(name)))
		elseif kind == "dispel" then
			return GameDispel(name)
		end
		return nil
	end

	-- the options: one module with no page of its own, its rows Look > Colours' cards (ConfigLayout)
	if MelloUI.RegisterModule then
		local CLASS_DESC = "This class's colour wherever MelloUI shows one: health bars in class colours, party and raid "
			.. "frames, chat, tooltips and the damage meter. The game's own windows keep the game's."
		local POWER_DESC = "This power's colour on MelloUI's player, target and focus frames, party and raid frames and the "
			.. "Personal Display."
		local REACTION_DESC = "An NPC's health bar in this standing, with Health Bar Colour on Class (players) / reaction (NPCs)."
		local DISPEL_DESC = "The border of buffs and debuffs of this type on MelloUI's icons: yours, your target's and enemy "
			.. "nameplates', where their type borders are on."
		local defaults, options = {}, {}
		local function Row(key, name, default, desc, new)
			defaults[key] = default
			options[#options + 1] = { type = "colour", key = key, name = name, desc = desc, free = true, new = new }
		end
		local names = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
		for _, c in ipairs(CLASSES) do
			local game = type(names) == "table" and names[c.key]
			Row("class" .. c.key, type(game) == "string" and game or c.label, "class:" .. c.key, CLASS_DESC)
		end
		for _, p in ipairs(POWERS) do
			local game = rawget(_G, p.key)
			Row("power" .. p.key, type(game) == "string" and game or p.label, "power:" .. p.key, POWER_DESC)
		end
		for _, s in ipairs(REACTIONS) do
			local game = rawget(_G, "FACTION_STANDING_LABEL" .. s.key)
			Row("reaction" .. s.key, type(game) == "string" and game or s.label, "reaction:" .. s.key, REACTION_DESC)
		end
		for _, d in ipairs(DISPELS) do
			Row("dispel" .. d.key, d.label, "dispel:" .. d.key, DISPEL_DESC)
		end
		M = MelloUI:RegisterModule("Colours", {
			title = "Colours",
			desc = "Your own colours for the classes, the powers and NPC standings.",
			enabledByDefault = true,
			defaults = defaults,
			options = options,
		})

		local due = false
		local function Tell()
			due = false
			MelloUI:Fire("colours")
		end
		local function Soon()
			if due then
				return
			end
			if C_Timer and C_Timer.After then
				due = true
				C_Timer.After(0, Tell)
			else
				Tell()   -- (a world with no timer: at once)
			end
		end
		function M:OnSettingChanged()
			Soon()
		end
		MelloUI:On("module", function(module)
			if module == "Colours" then
				Soon()
			end
		end, "MelloUI.Colours")
	end
end

function MelloUI:InitModule(module)
	if module.initialized then
		return
	end
	module.initialized = true
	local db = self:GetModuleDB(module.name)
	SafeCall(module, "OnInit", db)
	if self:IsModuleEnabled(module.name) then
		module.isEnabled = true
		SafeCall(module, "OnEnable", db)
	elseif module.applyWhenDisabled then
		-- A module that DRIVES other modules has to be obeyed while it is off
		-- as well. OnDisable otherwise only runs on the switch being thrown,
		-- never at login, so what it drives came up from its own saved flags
		-- and the screen disagreed with the switch (UI Modifications off with
		-- the whole reskin still on screen, 2026-09-22).
		SafeCall(module, "OnDisable", db)
	end
end

--------------------------------------------------------------------------------
-- The login's own frames (0.14.0): from PLAYER_LOGIN (the modules dress the
-- HUD there) until LOGIN_SETTLE seconds after the first PLAYER_ENTERING_WORLD
-- (a /reload's too). Work that can wait for them waits, so the login makes no
-- more than 0.13.7's did (Modules/KitShade.lua: the UI shade's partners of
-- the HUD, whose first show is the login).
--   MelloUI:LoggingIn() -> true while they last
--   MelloUI:AfterLogin(fn, label)  fn() once they are over (at once outside them);
--                           `label`: its name in /melloperf load (each one's cost there);
--                           each fn once however often asked, in the order
--                           they came, each in its own pcall
-- One timer (C_Timer.After) per session; nothing polls.
--------------------------------------------------------------------------------

local LOGIN_SETTLE = 3
local login = { going = false, timed = false, waiting = {}, labels = {} }

function MelloUI:LoggingIn()
	return login.going
end

function MelloUI:AfterLogin(fn, label)
	if not login.going then
		fn()
		return
	end
	local waiting = login.waiting
	for i = 1, #waiting do
		if waiting[i] == fn then
			return
		end
	end
	waiting[#waiting + 1] = fn
	login.labels[#waiting] = label
end

--------------------------------------------------------------------------------
-- The login's curtain (0.21.3; the user, 2026-10-13: "the UI elements still
-- take time to load in, and it just looks bad"). The start-up pass dresses
-- the HUD over the first frames after the loading screen (never in it: the
-- game's per-addon budget), so the game's own look showed first and
-- MelloUI's came in piece by piece. Now the UI (UIParent's alpha only:
-- nothing shown, hidden or moved) is see-through from PLAYER_LOGIN until the
-- pass is over and two frames more have made what waits a frame for it (the
-- group's frames, the Personal Display, the Fader's late frames), then comes
-- in with a short fade (Reduce Motion: at once); at the latest when the
-- login's frames end (LoginSettled), whatever happened. Once a session.
--   login.Raise()   PLAYER_LOGIN (not when the UI is see-through already)
--   login.Lift()    in again (once; later calls do nothing)
--------------------------------------------------------------------------------
login.FADE = 0.3   -- s

function login.Raise()
	if login.up ~= nil then
		return
	end
	local ok, a = pcall(UIParent.GetAlpha, UIParent)
	a = ok and Safe.Finite(a) or nil
	login.up = a ~= nil and a > 0
	if login.up then
		login.alpha = a
		UIParent:SetAlpha(0)
	end
end

function login.Lift()
	if not login.up then
		return
	end
	login.up = false
	local Anim = MelloUI.Anim
	if Anim and Anim.To then
		Anim:To(UIParent, "alpha", login.alpha, login.FADE, "outQuad")
	else
		UIParent:SetAlpha(login.alpha)
	end
end

local function LoginSettled()
	login.Lift()   -- (the curtain's last moment, whatever happened)
	login.going = false
	local waiting, labels = login.waiting, login.labels
	-- (2.1.116: each one's cost in /melloperf load -- Core/Perf.lua's LoginStep, the clock and the heap after each)
	local Tell = MelloUI.Perf and MelloUI.Perf.LoginStep
	if Tell then
		Tell("the login settled: the work that waited for it")
	end
	for i = 1, #waiting do
		local fn = waiting[i]
		waiting[i] = nil
		local ok, err = pcall(fn)
		if not ok then
			geterrorhandler()(err)
		end
		if Tell then
			Tell("after the login: " .. (labels[i] or ("function " .. i)))
		end
		labels[i] = nil
	end
end

-- a step of the login for /melloperf load (Core/Perf.lua's LoginStep: the
-- clock and the heap; a few dozen at login only)
local function Step(label)
	local P = MelloUI.Perf
	if P and P.LoginStep then
		P.LoginStep(label)
	end
end

--------------------------------------------------------------------------------
-- The start-up pass (0.19.8): the modules switched on over the login's first
-- frames, in TOC order as ever, a slice of LOGIN_SLICE_MS a frame. The game
-- holds each addon to a script budget (a 1000 ms burst); the whole pass in
-- the login's one frame (with the files and PLAYER_ENTERING_WORLD) was
-- charged 1778 ms (the user, 2026-10-06: then every game function MelloUI
-- hooks fails for seconds, "attempt to call a nil value"). A module is
-- switched on as from the options mid-session, which every module supports;
-- what only the login's PLAYER_ENTERING_WORLD did, a module switched on after
-- it does in its OnLoginWorld(isInitialLogin, isReloadingUi) (most replay
-- the event to their frame: MelloUI:ReplayWorld). Then the configurator's
-- pages, MelloUI:WhenModulesOn's waiting functions, a restart asked meanwhile.
--   MelloUI:WhenModulesOn(fn)  fn() once the pass is done (at once after it)
--   MelloUI:ModulesStarting()  -> true while it runs
-- One C_Timer.After(0) a slice; nothing at all once it is done.
--------------------------------------------------------------------------------
local LOGIN_SLICE_MS = 50
local startup = { list = nil, nextIndex = 1, world = nil, restart = false, whenOn = {} }

function MelloUI:ModulesStarting()
	return startup.list ~= nil
end

-- the login's PLAYER_ENTERING_WORLD has come (a module switched on in the
-- start-up pass is switched on after it)
function MelloUI:WorldEntered()
	return startup.world ~= nil
end

function MelloUI:WhenModulesOn(fn)
	if not startup.list then
		fn()
		return
	end
	startup.whenOn[#startup.whenOn + 1] = fn
end

-- `frame` hears the login's PLAYER_ENTERING_WORLD as it came, if it takes
-- that event now (its own handler: what it does on any loading screen)
function MelloUI:ReplayWorld(frame, ...)
	if frame and frame.IsEventRegistered and frame:IsEventRegistered("PLAYER_ENTERING_WORLD") then
		local handler = frame:GetScript("OnEvent")
		if handler then
			handler(frame, "PLAYER_ENTERING_WORLD", ...)
		end
	end
end

local function ModulesOn(self)
	startup.list = nil
	self.initializingModules = nil
	Step("the modules switched on")
	if self.BuildConfig then
		self:BuildConfig()
	end
	Step("the configurator's pages registered")
	local waiting = startup.whenOn
	startup.whenOn = {}
	for i = 1, #waiting do
		local ok, err = pcall(waiting[i])
		if not ok then
			geterrorhandler()(err)
		end
	end
	if startup.restart then
		startup.restart = false
		self:RestartModules()
	end
	-- (0.21.3) the login's curtain lifts two frames on: what waits a frame for
	-- the pass made by then (login.Lift)
	if login.up then
		C_Timer.After(0, function()
			C_Timer.After(0, login.Lift)
		end)
	end
end

local StartSlice
StartSlice = function()
	local self, list = MelloUI, startup.list
	if not list then
		return
	end
	local began = debugprofilestop()
	while startup.nextIndex <= #list do
		local module = list[startup.nextIndex]
		startup.nextIndex = startup.nextIndex + 1
		self:InitModule(module)
		local world = startup.world
		if world and module.isEnabled and type(module.OnLoginWorld) == "function" then
			SafeCall(module, "OnLoginWorld", world[1], world[2])
		end
		if startup.nextIndex <= #list and debugprofilestop() - began >= LOGIN_SLICE_MS then
			C_Timer.After(0, StartSlice)
			return
		end
	end
	ModulesOn(self)
end

-- the pass begun (PLAYER_LOGIN): its first slice on the next frame, out of
-- the login's own
local function StartModules(self)
	local list = {}
	for _, module in self:IterateModules() do
		list[#list + 1] = module
	end
	startup.list, startup.nextIndex = list, 1
	self.initializingModules = true
	C_Timer.After(0, StartSlice)
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

function MelloUI:InitDB()
	if type(MelloUIDB) == "table" then
		self.db = MelloUIDB
		self.dbIsTemporary = false
		self.savedVariablesStage = "ADDON_LOADED"
	else
		-- Saved variables are not in place yet. Forever loads them late and
		-- will NOT overwrite a global that already exists, so the global must
		-- stay untouched until the real data shows up. Work on a private
		-- table meanwhile and adopt the real one as soon as it appears.
		self.db = {}
		self.dbIsTemporary = true
	end
	ApplyDefaults(self.db, DB_DEFAULTS)
	self.db.version = DB_VERSION
end

-- Called at every later lifecycle point. If the client replaced the global
-- with the loaded saved variables after we initialised, switch to that table.
-- If it replaced it with something else, keep ours and make sure ours is what
-- gets saved.
function MelloUI:AdoptSavedVariables(stage)
	if self.dbIsTemporary then
		if type(MelloUIDB) ~= "table" then
			return false -- still not loaded; keep waiting
		end
		local temp = self.db
		ApplyDefaults(MelloUIDB, DB_DEFAULTS)
		MelloUIDB.version = DB_VERSION
		self.db = MelloUIDB
		self.dbIsTemporary = false
		self.savedVariablesStage = stage or "late"
		-- Carry over anything changed while the temporary table was in use
		for name, values in pairs(temp.modules or {}) do
			local module = self.modules[name]
			if module then
				local real = self:GetModuleDB(name)
				for k, v in pairs(values) do
					if module.defaults[k] ~= v and real[k] == module.defaults[k] then
						real[k] = v
					end
				end
			end
		end
		for name, flag in pairs(temp.enabled or {}) do
			if self.db.enabled[name] == nil then
				self.db.enabled[name] = flag
			end
		end
		self.db.profiles = self.db.profiles or {}
		for name, text in pairs(temp.profiles or {}) do
			if self.db.profiles[name] == nil then
				self.db.profiles[name] = text
			end
		end
		-- (a baked copy carried over stays known as one: it follows a newer
		-- baked text, see Profiles)
		if type(temp.profilesShipped) == "table" then
			local record = type(self.db.profilesShipped) == "table" and self.db.profilesShipped or {}
			for name, text in pairs(temp.profilesShipped) do
				if self.db.profiles[name] == text and record[name] == nil then
					record[name] = text
				end
			end
			if next(record) ~= nil then
				self.db.profilesShipped = record
			end
		end
		if self.db.defaultProfile == nil then
			self.db.defaultProfile = temp.defaultProfile
		end
		if self.db.activeProfile == nil then
			self.db.activeProfile = temp.activeProfile
		end
		-- The kit editor writes straight into the db rather than through a
		-- module, so it was not on this list and every edit made before the
		-- client got round to loading its saved variables was thrown away
		-- here (they load late on this client). What was edited THIS session
		-- is the newer of the two, so it wins.
		local function Graft(into, from)
			for key, value in pairs(from) do
				if type(value) ~= "table" then
					into[key] = value
				elseif value[1] ~= nil or type(into[key]) ~= "table" then
					-- an array (a tint, a crop) is replaced whole, never
					-- merged index by index
					into[key] = value
				else
					Graft(into[key], value)
				end
			end
		end
		for _, key in ipairs({ "kitTuning", "kitEditor" }) do
			if type(temp[key]) == "table" then
				if type(self.db[key]) ~= "table" then
					self.db[key] = temp[key]
				else
					Graft(self.db[key], temp[key])
				end
			end
		end
		if self.KitTuning then
			self.KitTuning:Reload()
		end
		-- Modules that acted on the temporary table get a second pass.
		for _, module in self:IterateModules() do
			module.db = nil
			if self:IsModuleEnabled(module.name) and type(module.OnAddonLoaded) == "function" then
				SafeCall(module, "OnAddonLoaded", self:GetModuleDB(module.name))
			end
		end
		return true
	end
	if type(MelloUIDB) == "table" and not rawequal(MelloUIDB, self.db) then
		MelloUIDB = self.db
	end
	return false
end

--------------------------------------------------------------------------------
-- The palette switch (0.14.0). The setting is UI Modifications' `palette`
-- (an id of MelloUI.Palettes; nil or an unknown one is Ember): profiles,
-- share strings and the installer's setup carry it; it is no personal key.
-- Applied at login (after the default profile, before the modules start:
-- nothing is drawn yet, so only the table is put in place), when the
-- settings are replaced (RestartModules: a profile load, a late settings
-- load; before the modules restart and before its 'restart'. A profile
-- load puts the table in place before it switches modules on or off, so
-- those start in the new palette, and holds the kit's walk for its
-- RestartModules: the one walk then reads the loaded Kit Colours through
-- the umbrella's settings, bound by then) and when the setting changes
-- (UI Modifications hands its bus 'setting' to SetPalette, the module on
-- or off). A switch, in this order: MelloUI.Palette becomes
-- the palette's table; the kit's art follows (Kit:ApplyBorder("colours"):
-- the folder for this palette and the Kit Colours, one walk over the kit's
-- textures), which fires 'border', then exactly one 'palette'. Without the
-- kit (a test world) the one 'palette' goes out from here.
--   MelloUI:SetPalette(id) -> switched
--       the palette in use, and the setting written when it names another
--       (its 'setting' comes back here and finds the palette in place);
--       the palette already in use: nothing at all
--------------------------------------------------------------------------------
-- (self, switch): the palette the settings name, put in place. switch:
-- false, only the table (the login); "hold", the table now and the kit's
-- walk held for the next switch (a profile load, before its module
-- switches); true, the whole switch (or the walk that was held)
local ApplyStoredPalette
do
	local walkHeld = false

	local function Put(id, switch)
		local roles = MelloUI.Palettes[id].roles
		if MelloUI.Palette ~= roles then
			MelloUI.Palette = roles
			if switch == "hold" then
				walkHeld = true
			end
		elseif not (switch == true and walkHeld) then
			return
		end
		if switch ~= true then
			return
		end
		walkHeld = false
		local Kit = MelloUI.Kit
		if type(Kit) == "table" and type(Kit.ApplyBorder) == "function" then
			Kit:ApplyBorder("colours")   -- (fires 'border', then the one 'palette')
		else
			MelloUI:Fire("palette")
		end
	end

	-- the palette the settings name, read as stored (the module's defaults
	-- not laid on, so a world without UI Modifications reads Ember). (0.25.0)
	-- The setting is the reskin's choice: the modern look's own palette there
	-- reads Ember too
	local function Choice(self, id)
		id = self:KnownPalette(id)
		if self.Palettes[id].modern then
			return "ember"
		end
		return id
	end

	local function Stored(self)
		local modules = self.db and self.db.modules
		local um = type(modules) == "table" and modules.UIModifications
		return Choice(self, type(um) == "table" and um.palette or nil)
	end

	-- (0.25.0) the palette in use: the stored one while the painted reskin's palettes apply, else Gilded Slate (the
	-- setting kept for the reskin)
	local function InUse(self, id)
		if self:PaintedPalettes() then
			return id
		end
		return "gildedSlate"
	end

	ApplyStoredPalette = function(self, switch)
		Put(InUse(self, Stored(self)), switch)
	end

	function MelloUI:SetPalette(id)
		id = Choice(self, id)
		local before = self.Palette
		if self.db and self.modules.UIModifications and Stored(self) ~= id then
			self:NotifySettingChanged("UIModifications", "palette", id)
		end
		Put(InUse(self, id), true)
		return self.Palette ~= before
	end

	-- (0.25.0) the reskin's palettes come and go with UI Modifications' switch and its reskin switch: the palette in
	-- use put in place again (a restart or a profile load puts it in place itself, below)
	local function Again(self)
		if self.initialized and not self.restartingModules then
			ApplyStoredPalette(self, true)
		end
	end
	MelloUI:On("module", function(name)
		if name == "UIModifications" then
			Again(MelloUI)
		end
	end, "Core palette")
	MelloUI:On("setting", function(name, key)
		if name == "UIModifications" and key == "reskin" then
			Again(MelloUI)
		end
	end, "Core palette reskin")
end

-- Runs fn(self) with restartingModules set, and puts the outer value back
-- even when fn raises (the error goes on after it): a flag left set would
-- keep the reskin's own reactions out for the rest of the session.
local function WhileRestarting(self, fn)
	local outer = self.restartingModules
	self.restartingModules = true
	local ok, err = pcall(fn, self)
	self.restartingModules = outer
	if not ok then
		error(err, 0)
	end
end

local function RestartEach(self)
	for _, module in self:IterateModules() do
		if module.isEnabled then
			local db = self:GetModuleDB(module.name)
			SafeCall(module, "OnDisable", db)
			SafeCall(module, "OnEnable", db)
		end
	end
end

--------------------------------------------------------------------------------
-- Merged settings (0.16.0; the user, 2026-09-29: twelve of the Configurator
-- spec's same-meaning groups, docs/plans/next-update.md section 4). One key
-- lives on for each: a saved value of an old key is carried to it while
-- that key still holds its default, then the old key goes, so every
-- player keeps what they had. Run on the raw saved tables before the
-- modules come up (MelloUI:OnInitialize's pass) and before they come up
-- again after a profile or a share string is taken in
-- (RestartModules): a settings text from before the merge is carried too.
-- Reads and writes only MelloUI.db; makes nothing when there is nothing to
-- carry. (The Voice Over widget's padlock and old place: Modules/VoiceOver
-- OnInit; the Route arrow's size needs its frame: Route's PlaceArrow.)
--------------------------------------------------------------------------------

do
	local function Raw(self, name)
		local mods = self.db and self.db.modules
		local t = type(mods) == "table" and mods[name]
		return type(t) == "table" and t or nil
	end

	local function Own(self, name)
		local mods = self.db and self.db.modules
		if type(mods) ~= "table" then
			return nil
		end
		if type(mods[name]) ~= "table" then
			mods[name] = {}
		end
		return mods[name]
	end

	local MERGES = {
		-- 1: Chat's Names In Chat into Show Names As (its "full" is "both")
		function(self)
			local chat = Raw(self, "Chat")
			local style = chat and chat.nameStyle
			if style == nil then
				return
			end
			chat.nameStyle = nil
			local ui = Own(self, "UIModifications")
			if ui and (ui.nameFormat == nil or ui.nameFormat == "both") and type(style) == "string" and style ~= "full" then
				ui.nameFormat = style
			end
		end,
		-- 2: the Route's, the zone text's and the centre texts' shades into
		-- one Text Shade (off only when all three were off)
		function(self)
			local route, tweaks = Raw(self, "Route"), Raw(self, "Tweaks")
			local r = route and route.textShade
			local z, c = tweaks and tweaks.zoneTextShade, tweaks and tweaks.centreTextShade
			if r == nil and z == nil and c == nil then
				return
			end
			if route then
				route.textShade = nil
			end
			if tweaks then
				tweaks.zoneTextShade, tweaks.centreTextShade = nil, nil
			end
			if r ~= true and z ~= true and c ~= true then
				local t = Own(self, "Tweaks")
				if t and t.textShade ~= false then
					t.textShade = false
				end
			end
		end,
		-- 3: the nameplates' own Shade Strength: they follow the UI Shade's
		function(self)
			local np = Raw(self, "NameplatePanel")
			if np then
				np.shadeStrength = nil
			end
		end,
		-- 4: the UI Shade's Nameplates switch into Name Shade (Whole plate
		-- needed both: one that was off is a Name shade now)
		function(self)
			local ui = Raw(self, "UIModifications")
			local on = ui and ui.shade_nameplates
			if on == nil then
				return
			end
			ui.shade_nameplates = nil
			local np = on == false and Raw(self, "NameplatePanel")
			if np and np.nameShade == "plate" then
				np.nameShade = "name"
			end
		end,
		-- 6: chat's and the tooltip's Class Coloured Names into one (off
		-- when either was off: the player's no)
		function(self)
			local chat, tip = Raw(self, "Chat"), Raw(self, "Tooltip")
			local a, b = chat and chat.classColors, tip and tip.classNames
			if a == nil and b == nil then
				return
			end
			if chat then
				chat.classColors = nil
			end
			if tip then
				tip.classNames = nil
			end
			if a == false or b == false then
				local ui = Own(self, "UIModifications")
				if ui then
					ui.classNames = false
				end
			end
		end,
		-- 7: the tooltip's Use Bar Texture into Bar Textures' Tooltip area
		function(self)
			local tip = Raw(self, "Tooltip")
			local v = tip and tip.barTexture
			if v == nil then
				return
			end
			tip.barTexture = nil
			if v == false then
				local bt = Own(self, "BarTextures")
				if bt then
					bt.tooltip = false
				end
			end
		end,
		-- 10: Dark Mode's Icon Border: part of the aura border now
		function(self)
			local dm = Raw(self, "DarkMode")
			if dm then
				dm.auraIconBorder = nil
			end
		end,
		-- 12: Route Announces and Announce Sound: the notice's own switches
		function(self)
			local route = Raw(self, "Route")
			if route then
				route.notice, route.noticeSound = nil, nil
			end
		end,
		-- 17: the Restock reminder's switch: the Restock switch itself
		function(self)
			local rem = Raw(self, "Reminders")
			if rem then
				rem.remind_restock = nil
			end
		end,
		-- 0.17.0: Unit Frames' Fade Out Of Combat into the Fader (Modules/
		-- Fader.lua): on (with Unit Frames on) -> the Fader on and the Player
		-- Frame's Show "In Combat"; Faded Opacity and Pet Frame Too as they were
		function(self)
			local uf = Raw(self, "UnitFrames")
			if not uf then
				return
			end
			local on, alpha, pet = uf.fadeOutOfCombat, uf.fadeAlpha, uf.fadePet
			if on == nil and alpha == nil and pet == nil then
				return
			end
			uf.fadeOutOfCombat, uf.fadeAlpha, uf.fadePet = nil, nil, nil
			local fd = Own(self, "Fader")
			if not fd then
				return
			end
			local enabled = self.db.enabled
			if on == true and not (type(enabled) == "table" and enabled.UnitFrames == false) then
				if fd.show_player == nil then
					fd.show_player = "combat"
				end
				if type(enabled) == "table" and enabled.Fader == nil then
					enabled.Fader = true
				end
			end
			if type(alpha) == "number" and fd.alpha == nil then
				fd.alpha = alpha
			end
			if pet == false and fd.petToo == nil then
				fd.petToo = false
			end
		end,
		-- 0.19.4 (the options audit): the Fonts' Scale Title and Scale Text
		-- held a Font Style's face correction and the player's own size in
		-- one; the face's part is the face's now (Fonts' FaceFactor), Size
		-- Title and Size Text the player's alone: an old scale over its face's
		-- correction, so every look stays as it was. Scale Damage sized
		-- nothing on this client: gone. (MelloUI.FontFaceFactor is set when
		-- Modules/Fonts.lua loads, before any MergeSettings; without it every
		-- face counts 1)
		function(self)
			local fonts = Raw(self, "Fonts")
			if not fonts then
				return
			end
			fonts.scaleDamage = nil
			local faceFactor = self.FontFaceFactor
			local function Carry(old, new, face)
				local scale = fonts[old]
				if scale == nil then
					return
				end
				fonts[old] = nil
				scale = tonumber(scale)
				if not scale or not (fonts[new] == nil or fonts[new] == 1) then
					return
				end
				local f = type(faceFactor) == "function" and tonumber(faceFactor(face, fonts[face])) or 1
				if not f or f <= 0 then
					f = 1
				end
				local size = math.floor(scale / f * 20 + 0.5) / 20
				fonts[new] = math.max(0.7, math.min(1.5, size))
			end
			Carry("scaleTitle", "sizeTitle", "fontTitle")
			Carry("scaleText", "sizeText", "fontText")
		end,
		-- 0.19.4 (the options audit): Class Icons' PvP Flag Icon is gone (its
		-- hook was on a function this client never calls): its saved key goes
		function(self)
			local icons = Raw(self, "ClassIcons")
			if icons then
				icons.pvpFlag = nil
			end
		end,
		-- 0.19.4 (the options audit, C3): the character window's parchment
		-- is one choice, Oldschool > Parchment's Character Window (UI
		-- Modifications' parchment_character: "off", "pane" -- the right
		-- pane's sheet -- or "window", the whole window's). Its old switch
		-- (a boolean): on is the right pane. Window Background's Parchment
		-- (CharacterPanel's windowBackground, a value it no longer has) is
		-- the whole window, the Window Background back to its default (the
		-- window's stone, which that sheet lay on)
		function(self)
			local ui, cp = Raw(self, "UIModifications"), Raw(self, "CharacterPanel")
			local old = ui and ui.parchment_character
			if type(old) == "boolean" then
				ui.parchment_character = old and "pane" or "off"
			end
			if cp and cp.windowBackground == "parchment" then
				cp.windowBackground = nil
				local t = Own(self, "UIModifications")
				if t then
					t.parchment_character = "window"
				end
			end
		end,
		-- 0.19.8 (the border library, stage 2): the unit frames' bars got a
		-- border of their own, Unit Frame Border (unitFrameBorder), and left
		-- Progress Bar Border (rule 9): the Progress Bar Border a player
		-- chose is the unit frames' start, so they keep their look. Once
		-- set, it is never carried again. (2.1.58: Unit Frame Border is gone -- Oldschool's Frame Set took its place --
		-- so nothing is carried into it any more and a key carried before is dropped. It had kept writing the key at
		-- every login once the option's default no longer filled it, and the installer's new-player check
		-- (I.FreshSettings) read that as a choice made: a new player's installer never opened -- inst/login I3)
		function(self)
			local ui = Raw(self, "UIModifications")
			if ui then
				ui.unitFrameBorder = nil
			end
		end,
		-- 0.21.0 (the user: the Personal Display's borders "should reflect the changes made in the Look -> Borders"):
		-- Personal Resource Border moved to a key of its own with the bar looks (personalBarBorder, the Ornate bracket
		-- first); a frame picked before for the game's display carried over (the thin rims by their bar names), the
		-- old default "none" left behind. Once set, never carried again
		-- (2.1.58: Personal Display Border is gone too, for the Frame Set: both keys dropped, nothing carried)
		function(self)
			local ui = Raw(self, "UIModifications")
			if ui then
				ui.personalBorder = nil
				ui.personalBarBorder = nil
			end
		end,
		-- one-look D5: Level Up and XP Gain moved from the Unit Frames Kit
		-- (UnitFramePanel) to Unit Frames (core, following Unit Frame Tweaks).
		-- A player's "off" is carried (ApplyDefaults may have written the new
		-- keys' true first: a profile text, a backup); the old keys go, so it
		-- runs once
		function(self)
			local ufp = Raw(self, "UnitFramePanel")
			if not ufp or (ufp.levelUp == nil and ufp.xpGain == nil) then
				return
			end
			local lu, xp = ufp.levelUp, ufp.xpGain
			ufp.levelUp, ufp.xpGain = nil, nil
			local uf = Own(self, "UnitFrames")
			if uf and lu == false and uf.levelUp ~= false then
				uf.levelUp = false
			end
			if uf and xp == false and uf.xpGain ~= false then
				uf.xpGain = false
			end
		end,
		-- one-look D7: the minimap's painted half is a module of its own,
		-- MinimapKit (MelloUI_Oldschool/Modules/MinimapKit.lua, Oldschool's), and MinimapPanel
		-- is MelloUI's minimap for everyone (the user, 2026-10-15: option b).
		-- The Painted Skin's switch moved with the painted half:
		-- UIModifications.MinimapPanel -> UIModifications.MinimapKit (a
		-- player's "off" carried; the old key goes, so it runs once). The
		-- core's own switch was UI Modifications' to set until now (on with
		-- the painted minimap, off with the reskin or that switch off): that
		-- derived "off" is cleared, so the modern minimap comes on -- unless
		-- UI Modifications itself is off (Everything Off: the game's minimap)
		function(self)
			local ui = Raw(self, "UIModifications")
			local old = ui and ui.MinimapPanel
			if old == nil then
				return
			end
			ui.MinimapPanel = nil
			if old == false then
				ui.MinimapKit = false
			end
			local enabled = self.db and self.db.enabled
			if type(enabled) == "table" and enabled.MinimapPanel == false and enabled.UIModifications ~= false then
				enabled.MinimapPanel = nil
			end
		end,
		-- one-look D4: Hide Page Arrows and the backdrop switches moved from
		-- the action bars' painted skin (ActionBarPanel) to the core's Action
		-- Bars (ActionBars, Modules/ActionBars.lua), the 0.18.5 migration's
		-- flag with them. A stored value is carried where the new key is still
		-- unset or at its default (a profile text, a share string or a backup
		-- from before: ApplyDefaults has written the default first); the old
		-- keys go, so it runs once. The skin's own looks (barBackdrop ...) stay
		function(self)
			local old = Raw(self, "ActionBarPanel")
			if not old then
				return
			end
			local moved = { hidePageArrows = true, backdropsMigrated = "none" }   -- [key] = its default ("none": none)
			for _, e in ipairs({ "Bar1", "Bar2", "Bar3", "Bar4", "Bar5", "Bar6", "Bar7", "Bar8", "Stance", "Pet", "Possess",
				"Totem", "Micro", "Bags", "XP", "XP2" }) do
				moved["backdrop" .. e] = false
			end
			local new
			for key, default in pairs(moved) do
				local v = old[key]
				if v ~= nil then
					old[key] = nil
					new = new or Own(self, "ActionBars")
					if new and (new[key] == nil or new[key] == default) then
						new[key] = v
					end
				end
			end
		end,
		-- one look (2026-10-15): the chat's Background no longer stands for
		-- the painted chat (UIModifications.ChatPanel, Oldschool's Painted
		-- Skin row) nor its paper (parchment_chat, the Chat page's Parchment,
		-- as the Quest Tracker's); its values are Dark, Game and None, and
		-- Chat.background -- the dropdown's own copy -- is the player's pick
		-- (MelloUI_Chat/Chat.lua's Background: Dark's plates and the Minimal
		-- Chat View's clear panel by it). Carried once -- the save's own mark,
		-- MelloUIDB.merged.chatBackground, outside the Chat table and set on
		-- the first run whatever is there: a new save has no Chat table at
		-- its first login and makes one with no pick later, which must never
		-- read as an old save at the next (a ChatPanel turned off meanwhile
		-- would make up a pick) -- from what the old reading made of the
		-- keys, whatever its copy held (the old dropdown read the keys alone):
		-- the painted chat or its paper (ChatPanel not saved off) is no pick
		-- (false) -- their own keys keep both, and the Background shows no
		-- Dark plates and no clear panel, as before; else the None, Dark or
		-- Game it read (Hide Background and Dark Mode's chat at their
		-- defaults, on, where not saved: the running modules' tables held
		-- them). A save with no Chat table then (a new player) has nothing to
		-- carry. On every run after, an old value ("painted", "parchment": a
		-- backup from before brought back) is no pick
		function(self)
			local db = self.db
			if type(db) ~= "table" then
				return
			end
			local chat = Raw(self, "Chat")
			local done = type(db.merged) == "table" and db.merged.chatBackground == true
			if done then
				if chat and (chat.background == "painted" or chat.background == "parchment") then
					chat.background = false
				end
				return
			end
			if type(db.merged) ~= "table" then
				db.merged = {}
			end
			db.merged.chatBackground = true
			if not chat then
				return
			end
			local ui = Raw(self, "UIModifications")
			if not (ui and ui.ChatPanel == false) then
				chat.background = false
			elseif chat.hideBackground ~= false then
				chat.background = "none"
			else
				local dm = Raw(self, "DarkMode")
				chat.background = (dm == nil or dm.chat ~= false) and "dark" or "game"
			end
		end,
		-- one look, stage D3: Quality Gems and Grey Out Junk left Backpack Kit
		-- (BackpackPanel) for Tweaks, the core's (Modules/Tweaks.lua: the gems
		-- on every slot, dressed or not). An off stays off: a saved false is
		-- carried, even over Tweaks' default the settings text wrote first (a
		-- loaded profile, share string or backup is the player's choice); the
		-- old keys go whatever they held (a true the old defaults wrote would
		-- read as a stray key), so it runs once per stored table and a table
		-- with neither is left alone
		function(self)
			local bp = Raw(self, "BackpackPanel")
			local gems, junk = bp and bp.qualityGems, bp and bp.greyJunk
			if gems == nil and junk == nil then
				return
			end
			bp.qualityGems, bp.greyJunk = nil, nil
			if gems == false or junk == false then
				local t = Own(self, "Tweaks")
				if t then
					if gems == false then
						t.qualityGems = false
					end
					if junk == false then
						t.greyJunk = false
					end
				end
			end
		end,
		-- one look, stage E (the user, 2026-10-15): the Quest Tracker's Painted
		-- Skin, UI Modifications' questTrackerKit, is removed -- the tracker
		-- always wears MelloUI's look. A saved key is dropped here, UI
		-- Modifications on or off (its own one-time flag, questTrackerKitMigrated,
		-- stays the player's: `keep`), so no new profile or share string carries it
		function(self)
			local ui = Raw(self, "UIModifications")
			if ui then
				ui.questTrackerKit = nil
			end
		end,
		-- one look (the user, 2026-10-15): the Fader's switch is gone, its
		-- engine runs while any element fades. A player whose Fader was off
		-- (off was its default) saw nothing fade, so the fades they stored go
		-- back to Always; then it stays on. Once per saved Fader table:
		-- Fader.switchGone (true in its defaults, so a new player's table is
		-- born migrated and nothing is written for it; a table saved before
		-- the update lacks it here, before the defaults are laid). The old
		-- switch's own flag is dropped either way (on is the default now)
		function(self)
			local enabled = self.db.enabled
			local was
			if type(enabled) == "table" then
				was = enabled.Fader   -- (true, false or nil: the old switch)
			end
			local fd = Raw(self, "Fader")
			if fd and fd.switchGone ~= true then
				if was ~= true then
					for k, v in pairs(fd) do
						if type(k) == "string" and k:sub(1, 5) == "show_" and v ~= "always" then
							fd[k] = nil
						end
					end
				end
				fd.switchGone = true
			end
			if was ~= nil then
				enabled.Fader = nil
			end
		end,
		-- one look Q3 (the user, 2026-10-15): each Bar Textures area has a
		-- Bar Texture of its own (Shared / The game's / a picture) in place of
		-- its Apply To switch: a stored switch on -> "shared", off -> "game"
		-- (an area's own key already set wins); the switch's key dropped. A
		-- table with no old key is left alone (a profile or share string from
		-- before the update is carried at its load too)
		function(self)
			local bt = Raw(self, "BarTextures")
			if not bt then
				return
			end
			-- (a settings text's load: its defaults laid first, so a key the
			-- text did not set holds the new default -- MelloUI.textKeys)
			local loaded = self.textKeys
			for _, area in ipairs({ "unitframes", "raidframes", "nameplates", "personal", "statusbars", "castbars",
				"cooldowns", "tooltip" }) do
				local old = bt[area]
				if type(old) == "boolean" then
					local key = area .. "Texture"
					if bt[key] == nil or (loaded and not loaded["BarTextures." .. key]) then
						bt[key] = old and "shared" or "game"
					end
					bt[area] = nil
				end
			end
		end,
		-- one look Q7 (the user, 2026-10-15): ONE Health Colour for every
		-- frame, Bar Textures' healthColor, its colours in the core
		-- (healthCustom, healthHigh, healthMid, healthLow); Group Frames'
		-- Health Colour and colours go. A saved table holds its defaults
		-- (ApplyDefaults writes them), so a stored Green on the game's frames
		-- or Class on the group frames counts as left alone: the game frames'
		-- other choice wins, else the group frames' other choice is carried,
		-- else the new default (Class & Reaction). The group colours are
		-- carried where the core has none; the old keys dropped. A table with
		-- none of them is left alone (a profile or share string from before
		-- the update is carried at its load too)
		function(self)
			local gf = Raw(self, "GroupFrames")
			if not gf or (gf.healthColour == nil and gf.healthCustom == nil and gf.healthHigh == nil
				and gf.healthMid == nil and gf.healthLow == nil) then
				return
			end
			local bt = Own(self, "BarTextures")
			local old = gf.healthColour
			-- (a settings text's load lays the defaults first: a key the text
			-- did not set holds the new default, untouched -- MelloUI.textKeys)
			local loaded = self.textKeys
			if bt.healthColor == nil or bt.healthColor == "green"
				or (loaded and not loaded["BarTextures.healthColor"]) then
				if old ~= nil and old ~= "class" then
					bt.healthColor = old
				elseif bt.healthColor == nil or old ~= nil then
					bt.healthColor = "reaction"
				end
			end
			for _, key in ipairs({ "healthCustom", "healthHigh", "healthMid", "healthLow" }) do
				if gf[key] ~= nil and (bt[key] == nil or (loaded and not loaded["BarTextures." .. key])) then
					bt[key] = gf[key]
				end
				gf[key] = nil
			end
			gf.healthColour = nil
		end,
		-- one look C13 (the user's yes to the audit's five drops, 2026-10-15):
		-- Frame Art Opacity, Centre Names, Transparent Name Band, Landing In A
		-- Raid and Hop When You Jump are MelloUI's choices now (the art at
		-- full, the names centred, the band transparent, quiet in a raid, the
		-- hop): their saved keys go, so no profile carries them
		-- one look C13d (the user's yes to the audit's merges, 2026-10-15):
		-- Show Maximum folded into Bar Text's Format (its "/ max" forms);
		-- Fade When Out Of Range into the opacity (off = 100%); Cooldown
		-- Effects' Your Own and Your Group's into one Whose (both off: the
		-- module off). The old keys dropped; a table with none left alone (a
		-- settings text's load lays the defaults first: its own keys only)
		function(self)
			local bt = Raw(self, "BarText")
			if bt and bt.showMax ~= nil then
				if bt.showMax == true then
					local to = ({ short = "shortmax", full = "fullmax", both = "bothmax" })[bt.format or "short"]
					if to then
						bt.format = to
					end
				end
				bt.showMax = nil
			end
			local gf = Raw(self, "GroupFrames")
			if gf and gf.rangeFade ~= nil then
				if gf.rangeFade == false then
					gf.rangeAlpha = 1
				end
				gf.rangeFade = nil
			end
			local fe = Raw(self, "FrameEffects")
			if fe and (fe.mine ~= nil or fe.group ~= nil) then
				local mine, group = fe.mine ~= false, fe.group ~= false
				fe.whose = (mine and group and "both") or (mine and "mine") or (group and "group") or "both"
				if not (mine or group) and type(self.db.enabled) == "table" then
					self.db.enabled.FrameEffects = false
				end
				fe.mine, fe.group = nil, nil
			end
		end,
		-- one look stage G (the user's yes to Q12): Name Shade is the
		-- Nameplates module's (Name / Off); the Nameplate Kit's Whole plate is
		-- its own switch, Whole Plate Shade (the band stays: Name). The kit's
		-- old key carried, then dropped (a table with none left alone)
		function(self)
			local kit = Raw(self, "NameplatePanel")
			local old = kit and kit.nameShade
			if old == nil then
				return
			end
			kit.nameShade = nil
			if old == "plate" then
				kit.plateShade = true
			end
		end,
		-- one look (the user, 2026-10-16: Text Shade the one switch of every
		-- shade behind text): the nameplates' Name Shade and the chat's Shade
		-- Behind Tags and Links are Text Shade's now. Their keys go; an Off of
		-- theirs is not carried (Text Shade holds the zone text's and the
		-- centre texts' shades too)
		function(self)
			for name, key in pairs({ Nameplates = "nameShade", Chat = "nameShade" }) do
				local t = Raw(self, name)
				if t then
					t[key] = nil
				end
			end
		end,
		-- one look C13b (the audit's Q9): Level Up and XP Gain are Tweaks'
		-- (no switch over them), no longer Unit Frames' under Unit Frame
		-- Tweaks: a saved off carried, the old keys dropped
		function(self)
			local uf = Raw(self, "UnitFrames")
			if not uf or (uf.levelUp == nil and uf.xpGain == nil) then
				return
			end
			local level, xp = uf.levelUp, uf.xpGain
			uf.levelUp, uf.xpGain = nil, nil
			if level == false or xp == false then
				local t = Own(self, "Tweaks")
				if t then
					if level == false then
						t.levelUp = false
					end
					if xp == false then
						t.xpGain = false
					end
				end
			end
		end,
		function(self)
			for name, keys in pairs({ UnitFrames = { "frameAlpha", "centerNames", "hideReputationColor" },
				HealFlight = { "raidLanding" }, PersonalDisplay = { "hop" } }) do
				local t = Raw(self, name)
				if t then
					for _, key in ipairs(keys) do
						t[key] = nil
					end
				end
			end
		end,
		-- one look Q9 (the user, 2026-10-15; the installer's A, 2026-10-16): a
		-- feature's master switch (UI Modifications' qol_<name>) folded into
		-- its own rows' switches (the module's `switches`): Buffs & Debuffs
		-- (qol_Auras, off by default: Auras.player, target, nameplates), Bar
		-- Values (qol_BarText, on: BarText.player, target, focus), Class Icons
		-- (qol_ClassIcons, on: ClassIcons.portraits), Cooldown Timers (the Bars
		-- audit: qol_CooldownText, on: CooldownText.actionBars, nameplates).
		-- From before: a save with
		-- no fold mark (<name>.qolFolded), or a settings text with none in it
		-- (a text made since carries it: it has no default). Its master not
		-- on: its rows off, as it showed them -- a new player's too (their
		-- first login: Everything Off holds them off anyway). The master's key
		-- goes; the mark is set, once
		function(self)
			local ui, loaded = Raw(self, "UIModifications"), self.textKeys
			for name, wasOn in pairs({ Auras = false, BarText = true, ClassIcons = true, CooldownText = true }) do
				local m = self.modules and self.modules[name]
				local t = m and type(m.switches) == "table" and Own(self, name)
				if t then
					local old
					if loaded then
						old = not loaded[name .. ".qolFolded"]
					else
						old = t.qolFolded ~= true
					end
					local master = ui and ui["qol_" .. name]
					local on = (wasOn and master ~= false) or (not wasOn and master == true)
					if old and not on then
						for _, key in ipairs(m.switches) do
							t[key] = false
						end
					end
					if ui then
						ui["qol_" .. name] = nil
					end
					t.qolFolded = true
				end
			end
		end,
		-- (2.1.41) Hide Minimap Coordinates gave way to Minimap Coordinates (MelloUI's own line, Core/Coords.lua; the
		-- game's own always hidden): a saved off of the old -- the game's line shown -- carried as the new one on;
		-- the old key dropped (only a save, profile or settings text from before has it: no later choice is undone;
		-- the new key may hold its default already, filled in at the module's init)
		function(self)
			local tw = Raw(self, "Tweaks")
			if not tw or tw.hideMinimapCoords == nil then
				return
			end
			if tw.hideMinimapCoords == false then
				tw.minimapCoords = true
			end
			tw.hideMinimapCoords = nil
		end,
	}

	function MelloUI:MergeSettings()
		for i = 1, #MERGES do
			local ok, err = pcall(MERGES[i], self)
			if not ok then
				geterrorhandler()(err)
			end
		end
		self.textKeys = nil   -- (the last settings text's keys: read once, ApplySettingsText)
	end

end

-- After a (late) adoption, modules that are already running must re-read
-- their settings.
-- (restartingModules while it runs: a module's own reaction to a switch --
-- UI Modifications' reskin bringing Custom Sounds and the Edit Mode layout --
-- is the player's switch only, never a restart's or a profile load's)
function MelloUI:RestartModules()
	-- (asked while the start-up pass runs -- the late settings at login: once
	-- it is done, every module then up)
	if startup.list then
		startup.restart = true
		return
	end
	-- an Edit Layout session ends first, nothing of it put back over the
	-- settings now in place (a profile load):
	-- every OnEnable below places from the store as it is
	self.LayoutSession.Abandon("restart")
	-- the palette the settings now name first (or a profile load's held
	-- walk): the modules come back up in it, and the kit's own look check
	-- on 'restart' finds its art in place
	ApplyStoredPalette(self, true)
	-- (a settings text from before 0.16.0's merged settings: carried first)
	self:MergeSettings()
	WhileRestarting(self, RestartEach)
	if self.RefreshConfig then
		self:RefreshConfig()
	end
	self:Fire("restart")
end

--------------------------------------------------------------------------------
-- Unit names on this client have a first name and a surname (user,
-- 2026-09-22: "only show the character's first name, last name or both").
-- The game's NameUtil (C side) gives the display name with or without the
-- surname and the first name alone; the surname is the rest of the full
-- name. A unit token or a name can be a secret value here (nameplates): a
-- secret first or full name is still handed back (SetText takes it), only
-- the surname needs string work and is nil when it cannot be done.
-- mode: "first", "last", "both" (the full name), "initial" ("P. Skillybones")
-- or "firstinitial" ("Professor S."; 0.16.0: Show Names As took Names In
-- Chat's forms). nil when nothing could be read.
-- A pcall's first result, secret or not; nil when it raised. The value is
-- never compared: a secret refuses even the nil test (audit, 2026-09-24).
local function PlainOrSecret(ok, value)
	if not ok then
		return nil
	end
	return value
end

function MelloUI:UnitNameAs(unit, mode)
	if not unit then
		return nil
	end
	-- (one look, the user 2026-10-15: only players' names are shortened; an
	-- NPC's second word is no surname -- "Forest Spider" stays whole. A
	-- secret or refused answer keeps the chosen form)
	if mode ~= "both" then
		local okP, isPlayer = pcall(UnitIsPlayer, unit)
		if okP and not Safe.IsSecret(isPlayer) and not isPlayer then
			mode = "both"
		end
	end
	local util = NameUtil
	local full, first
	if type(util) == "table" and util.FormatUnitNameForDisplay then
		full = PlainOrSecret(pcall(util.FormatUnitNameForDisplay, unit, true))
		if util.GetUnitFirstName then
			first = PlainOrSecret(pcall(util.GetUnitFirstName, unit))
		end
	end
	-- (each name asked for secret before its nil test)
	if not Safe.IsSecret(full) and full == nil then
		full = PlainOrSecret(pcall(UnitName, unit))
	end
	local secretFull = Safe.IsSecret(full)
	if not secretFull and full == nil then
		return nil
	end
	local secretFirst = Safe.IsSecret(first)
	if not (secretFull or secretFirst) and first == nil then
		first = full:match("^(%S+)") or full
	end
	if mode == "both" then
		return full
	elseif mode == "first" then
		return first
	elseif mode == "last" or mode == "initial" or mode == "firstinitial" then
		if secretFull or secretFirst or first == nil then
			return nil
		end
		local rest = full:sub(#first + 1):gsub("^%s+", "")
		if rest == "" then
			return full   -- no surname: the name as it is
		end
		if mode == "last" then
			return rest
		end
		-- (a letter is a UTF-8 character, not a byte)
		if mode == "initial" then
			return (first:match("^[%z\1-\127\194-\244][\128-\191]*") or first:sub(1, 1)) .. ". " .. rest
		end
		return first .. " " .. (rest:match("^[%z\1-\127\194-\244][\128-\191]*") or rest:sub(1, 1)) .. "."
	end
	return nil
end

-- Profiles
--
-- A profile is the settings serialised (only values that differ from the
-- defaults). Profiles live in
-- MelloUIDB.profiles; Tools\bake_routes.py bakes them into Media\Profiles.lua
-- (MelloUI_Profiles) so they ship with the addon,
-- and the one marked default is applied on a fresh install, that is when no
-- setting differs from the defaults after login.
--------------------------------------------------------------------------------

-- The built-in profile with every module off (user, 2026-09-22: "when the
-- addon is installed for the first time, everything should be off"): the
-- default for a fresh install, made from the module list at every login so
-- a module added later is off in it too. Not baked, not deletable, not
-- overwritable.
MelloUI.FRESH_PROFILE = "Everything Off"

function MelloUI:FreshProfileText()
	local parts = {}
	for name, module in self:IterateModules() do
		-- (a module with no switch of its own -- noSwitch, the Fader -- has no
		-- flag to turn off; one UI Modifications drives, a kit panel's
		-- `window` or a folded feature's `tweak`, is its switch's below, told
		-- by those tables as the configurator tells it -- never by `hidden`,
		-- which UI Modifications' OnInit sets only after the login has read
		-- this text: with MelloUI_Oldschool every painted panel's flag went in
		-- then and landed on its switch, off, so a new player got no installer
		-- and the umbrella switched on ran no panel. el-13, 2026-10-30)
		local driven = type(module.window) == "table" or type(module.tweak) == "table"
		if module.enabledByDefault and not module.hidden and not driven and not module.noSwitch then
			parts[#parts + 1] = "!" .. name .. "=b0"
		end
		-- the tweak modules folded under UI Modifications follow its qol_
		-- switches: those off too, so switching the umbrella on brings the
		-- reskin alone (user, 2026-09-22: "it should only auto enable the
		-- full reskin and the custom sounds")
		local keys = {}
		for key, value in pairs(module.defaults) do
			if type(key) == "string" and key:sub(1, 4) == "qol_" and value == true then
				keys[#keys + 1] = key
			end
		end
		table.sort(keys)
		for _, key in ipairs(keys) do
			parts[#parts + 1] = name .. "." .. key .. "=b0"
		end
		-- (one look, the user's A: a module whose rows are its switches --
		-- Buffs & Debuffs' -- has those off)
		for _, key in ipairs(type(module.switches) == "table" and module.switches or {}) do
			if module.defaults[key] == true then
				parts[#parts + 1] = name .. "." .. key .. "=b0"
			end
		end
	end
	return table.concat(parts, ";")
end

-- the baked text copied into the player's list, recorded (db.profilesShipped)
local function RecordShipped(db, name, text)
	if type(db.profilesShipped) ~= "table" then
		db.profilesShipped = {}
	end
	db.profilesShipped[name] = text
end

-- The shipped setup: MelloUI's own (MelloUI_Profiles' "MelloUI", the Edit
-- Mode layout MelloUI_EditModeLayout), one for every skin (1.2.4, the user
-- 2026-10-28: "make sure that all 3 Themes follow the same Profiles, no more
-- separate profiles depending on the Theme"; its "MelloUI" carries the
-- painted reskin's own settings too, Tools/installer/bake_full.py). The
-- (2.1.33; the user, 2026-11-09: "people complain that the oldschool look broke" -- after 2.1.32 the CurseForge app
-- brought MelloUI's file before MelloUI_Oldschool's, a CurseForge project of its own whose file is approved apart, and
-- an Oldschool from the version before refused itself: its painted look off until both matched, after every release)
-- An Oldschool from the same major.minor fits: its refusal -- its own Oldschool.lua's, an older file's exact check
-- among them -- taken back at the login, before the palette and any module reads it. Another series stays refused.
function MelloUI.OldschoolFits(theirs, mine)
	local a1, a2 = tostring(theirs or ""):match("^(%d+)%.(%d+)%.")
	local b1, b2 = tostring(mine or ""):match("^(%d+)%.(%d+)%.")
	return a1 ~= nil and a1 == b1 and a2 == b2
end

function MelloUI:OldschoolFit()
	local oldschool = rawget(self, "Oldschool")
	if type(oldschool) == "table" and oldschool.refused and MelloUI.OldschoolFits(oldschool.version, self.version) then
		oldschool.refused = nil
		oldschool.near = true   -- (another patch of the same series: dressed all the same)
	end
end

-- frozen "MelloUI Oldschool" of 1.0 is no longer shipped nor applied: a
-- player's copy of it in the list stays theirs (MelloUI:Profiles never
-- deletes one).
-- Whether MelloUI_Oldschool is loaded, and not refused for another version:
-- its table, else nil (the installer's Oldschool skin; the name is 1.0's,
-- when it brought a setup of its own).
function MelloUI:OldschoolShipped()
	local oldschool = rawget(self, "Oldschool")
	if type(oldschool) == "table" and not oldschool.refused then
		return oldschool
	end
	return nil
end

-- the shipped profiles by name (a new table)
function MelloUI:ShippedProfiles()
	local out = {}
	local baked = type(MelloUI_Profiles) == "table" and MelloUI_Profiles.profiles
	if type(baked) == "table" then
		for name, text in pairs(baked) do
			out[name] = text
		end
	end
	return out
end

-- the shipped profile the installer applies, whatever the skin
function MelloUI:FullProfileName()
	return "MelloUI"
end

-- the shipped Edit Mode layout ({ name, layout }), whatever the skin
function MelloUI:ShippedEditMode()
	return rawget(_G, "MelloUI_EditModeLayout")
end

-- The player's profiles, the baked ones (MelloUI:ShippedProfiles) copied in while
-- the name is free. db.profilesShipped[name] records the baked text copied,
-- so a copy the player never changed follows a newer baked text (a release's
-- new "MelloUI"); a copy they saved over, or an older copy that was never
-- recorded, stays theirs.
function MelloUI:Profiles()
	local db = self.db
	db.profiles = db.profiles or {}
	local profiles = db.profiles
	local baked = self:ShippedProfiles()
	if type(baked) == "table" then
		for name, text in pairs(baked) do
			if type(text) == "string" and name ~= self.FRESH_PROFILE then
				local have = profiles[name]
				local copied = type(db.profilesShipped) == "table" and db.profilesShipped[name] or nil
				if have == nil or (copied ~= nil and have == copied and have ~= text) then
					profiles[name] = text
					RecordShipped(db, name, text)
				elseif have == text and copied ~= text then
					RecordShipped(db, name, text)   -- (a copy equal to the baked text follows it from now on)
				end
			end
		end
	end
	profiles[self.FRESH_PROFILE] = self:FreshProfileText()
	if self.db.defaultProfile == nil then
		self.db.defaultProfile = self.FRESH_PROFILE
	end
	return self.db.profiles
end

function MelloUI:IsProfileBaked(name)
	if name == self.FRESH_PROFILE then
		return true
	end
	local baked = self:ShippedProfiles()[name]
	return baked ~= nil and baked == self:Profiles()[name]
end

-- Personal keys (audit, 2026-09-24). Some settings are no choice at all but
-- this player's own: the flight points a character has learned (Route's
-- flights_<character>), a game setting MelloUI borrowed and must give back
-- (Chat's savedWhisperMode), a one-time step that was done (UI
-- Modifications' layoutApplied). A module names them in `keep` when it
-- registers. A profile or a share string never carries them: a posted
-- string held the sharer's character IDs, and a layoutApplied in it kept
-- the importer's reskin from ever placing its layout. Loading a profile
-- leaves them as they are: it used to wipe every character's flight points.
-- (1.2.4) A feature addon turned off has no module to ask: its list as
-- remembered while it was loaded (MelloUIDB.featureKeep, Core/Backup.lua).
function MelloUI:IsPersonalKey(moduleName, key)
	local module = self.modules[moduleName]
	local keep = module and module.keep
	if not module and self.Features and self.Features[moduleName] then
		local known = type(self.db) == "table" and type(self.db.featureKeep) == "table" and self.db.featureKeep[moduleName]
		keep = type(known) == "table" and known or nil
	end
	if not keep or type(key) ~= "string" then
		return false
	end
	for i = 1, #keep do
		local entry = keep[i]
		if entry == key or (type(entry) == "string" and entry:sub(1, 1) == "^" and key:find(entry)) then
			return true
		end
	end
	return false
end

-- Serialised settings without their personal entries ("Module.key=value",
-- parsed as DeserializeSettings does); the text itself when it holds none.
local function StripPersonal(self, text)
	if type(text) ~= "string" or text == "" then
		return text
	end
	local parts, dropped = {}, false
	for entry in text:gmatch("[^;]+") do
		local moduleName, key = entry:match("^([^=.]+)%.([^=]+)=")
		if moduleName and self:IsPersonalKey(moduleName, key) then
			dropped = true
		else
			parts[#parts + 1] = entry
		end
	end
	return dropped and table.concat(parts, ";") or text
end

-- The screen a profile's places were made on (UI Modifications' placesFor, "WxH" in UI units, as the installer's
-- layoutFitFor: the installer and its Fit to this screen lay them out for another screen's shape, Core/LayoutFit.lua's
-- F0s). ScreenSize: this screen, as the fit reads it (secret-safe), nil while the client does not say. StampPlaces: a
-- profile's text with this screen added (1.2.4, el-11: ExportProfile; 2.1.0, pr-03: SaveProfile too, so a profile
-- saved here loads again without the question); one that already says keeps its own, one with no places needs none.
local ScreenSize, StampPlaces
do
	local PLACES_FOR = ";UIModifications.placesFor="

	function ScreenSize(self)
		local LayoutFit = rawget(self, "LayoutFit")
		if type(LayoutFit) == "table" and LayoutFit.ScreenSize then
			return LayoutFit:ScreenSize()
		end
		local ok, w, h = pcall(UIParent.GetSize, UIParent)
		w, h = ok and Safe.Number(w) or nil, ok and Safe.Number(h) or nil
		if w and h and w > 0 and h > 0 then
			return w, h
		end
		return nil
	end

	function StampPlaces(self, text)
		if type(text) ~= "string" then
			return text
		end
		local entries = ";" .. text
		if entries:find(PLACES_FOR, 1, true)
			or not (entries:find(";UIModifications.positions=", 1, true) or entries:find(";QuestTracker.pos=", 1, true)) then
			return text
		end
		local w, h = ScreenSize(self)
		if not w then
			return text
		end
		return text .. (text == "" and "" or ";") .. string.format("UIModifications.placesFor=s%.1fx%.1f", w, h)
	end
end

-- (2.1.0; the user, 2026-11-03: "the profiles section in the configurator to update the saving of placements of bag
-- bar, micro bar, action bars and every other window") the settings as text with every element's place in the store's
-- form (MelloUI:SnapshotPlaces: the places the store lacks, measured now), the live store as it was: a bar following
-- the game's frame goes on following it here, the profile holds where it stands
local function SerializeWithPlaces(self)
	local snap = self.SnapshotPlaces and self:SnapshotPlaces()
	if not (snap and next(snap)) then
		return self:SerializeSettings()
	end
	local um = self:GetModuleDB("UIModifications")
	local made = type(um.positions) ~= "table"
	if made then
		um.positions = {}
	end
	local positions = um.positions
	for key, pos in pairs(snap) do
		positions[key] = pos
	end
	local ok, text = pcall(self.SerializeSettings, self)
	for key in pairs(snap) do
		positions[key] = nil
	end
	if made then
		um.positions = nil
	end
	if not ok then
		geterrorhandler()(text)
		return self:SerializeSettings()
	end
	return text
end

-- (2.1.46) the active Edit Mode layout into the settings (UI Modifications' emKind / emName / emText), so the profile
-- written next carries it (Core/EditModeLayout.lua's EditModeForProfile): its kind and name, and its share string when
-- the game gives it. (2.1.47) Unreadable: none recorded -- never an older one kept (a stale "Modern" was put back over
-- the player's own layout). And putting a profile's back (EditModeToProfile): a load, a new character's first login
local EM_REV = 2   -- (the record's revision, UI Modifications' emRev: 2 = read by 2.1.54's reader)
function MelloUI:RecordEditMode()
	if not self.EditModeForProfile then
		return
	end
	local um = self:GetModuleDB("UIModifications")
	if type(um) ~= "table" then
		return
	end
	-- (2.1.54) the settings' layout still owed to this character (a new character's login, a profile loaded in a
	-- fight: ApplyProfileEditMode): the layout in use is not yet the profile's, so what the settings name stays --
	-- a logout before it was in place would else write the game's preset over it
	local key = self.CharacterKey and self.CharacterKey()
	if key and um["emDue_" .. key] then
		return
	end
	local ok, kind, name, text = pcall(self.EditModeForProfile, self)
	if ok and type(kind) == "string" and type(name) == "string" then
		um.emKind, um.emName, um.emText = kind, name, text
		um.emRev = EM_REV
		-- (2.1.54) an account layout is every character's: who was on it last, and how it read then (a character
		-- that finds it changed by another gets its own, ProfileEditModeAtLogin)
		if kind == "account" and key and type(text) == "string" then
			if type(self.db.emWriter) ~= "table" then
				self.db.emWriter = {}
			end
			self.db.emWriter[name] = { char = key, text = text }
		end
	else
		um.emKind, um.emName, um.emText, um.emRev = nil, nil, nil, nil
	end
end

-- (2.1.54) whether the settings' layout record can be put on: a record naming a PRESET made before 2.1.54 is what
-- every logout wrote then, whatever layout was in use (the game answers its first preset while a session ends:
-- Core/EditModeLayout.lua) -- put on, it would throw the player's layout back to the preset. One with a share
-- string was read in a running session (a save by the player): right then as now.
function MelloUI:ProfileEditModeTrusted(um)
	um = um or self:GetModuleDB("UIModifications")
	if type(um) ~= "table" or type(um.emKind) ~= "string" then
		return false
	end
	return um.emKind ~= "preset" or um.emRev == EM_REV
end

-- (2.1.54) The settings' Edit Mode layout on this character (Core/EditModeLayout.lua: by its content, into the
-- character's own layout), asked until the active layout reads as it, never before the game's Edit Mode has the
-- saved layouts. Owed over a logout (UI Modifications' emDue_<character>, a personal key: the sessions it was asked
-- in): the next login asks again (`again`), EM_DUE_SESSIONS sessions at most -- a layout the game never takes (no
-- room for one more, a string it cannot read) is given up, and the layout in use is the character's again.
-- done(ok, how) once; how "reload": its content shows after a /reload
local EM_DUE_SESSIONS = 3
function MelloUI:ApplyProfileEditMode(done, again)
	local um = self:GetModuleDB("UIModifications")
	local key = self.CharacterKey and self.CharacterKey()
	local mark = key and ("emDue_" .. key)
	if not (self.EditModeProfileSoon and type(um) == "table" and self:ProfileEditModeTrusted(um)) then
		-- (none recorded, or a preset recorded by an older logout: the layout in use stays, nothing owed)
		if mark and type(um) == "table" then
			um[mark] = nil
		end
		if done then
			done(false)
		end
		return
	end
	if mark then
		um[mark] = (again and tonumber(um[mark]) or 0) + 1
	end
	local ok, err = pcall(self.EditModeProfileSoon, self, um.emKind, um.emName, um.emText, function(placed, how)
		local now = self:GetModuleDB("UIModifications")
		if mark and type(now) == "table" and (placed or (tonumber(now[mark]) or 0) >= EM_DUE_SESSIONS) then
			now[mark] = nil
		end
		if done then
			done(placed, how)
		end
	end)
	if not ok then
		geterrorhandler()(err)
	end
end

-- (2.1.54) Once the login is over. A new character's copied profile, or a layout still owed from an earlier session:
-- put on. A returning character is left alone (2.1.47), with one exception, measured in the real client: its
-- profile's layout is an ACCOUNT layout -- every character's -- and another character was the last on it and left it
-- reading otherwise than this character's profile recorded. That character changed it (an alt's save in Edit
-- Layout): this one gets its own layout with what its profile holds, once -- from then on nobody else writes it.
-- Never when the layout reads otherwise than the last character left it (this character's own change in a session
-- that ended without a logout): nothing of the player's is put back over.
function MelloUI:ProfileEditModeAtLogin()
	local um = self:GetModuleDB("UIModifications")
	local key = self.CharacterKey and self.CharacterKey()
	if type(um) ~= "table" or not key or type(um.emKind) ~= "string" then
		return
	end
	if self.newCharacterProfile or um["emDue_" .. key] then
		self.newCharacterProfile = nil
		self:ApplyProfileEditMode(nil, true)
		return
	end
	local writer = type(self.db.emWriter) == "table" and self.db.emWriter[um.emName]
	if um.emKind ~= "account" or type(um.emText) ~= "string" or type(writer) ~= "table" or writer.char == key
		or not self.EditModeForProfile then
		return
	end
	local ok, kind, name, text = pcall(self.EditModeForProfile, self)
	if ok and kind == "account" and name == um.emName and type(text) == "string" and text ~= um.emText
		and text == writer.text then
		self:ApplyProfileEditMode()
	end
end

-- `plain` (2.1.0): the settings only, no places measured -- the installer's restore point ("Before install", saved in
-- the middle of an install: the elements' registration the measure runs held its fit up for good, inst/setup C8)
function MelloUI:SaveProfile(name, plain)
	name = type(name) == "string" and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if name == "" then
		return false, "a profile needs a name"
	end
	if name == self.FRESH_PROFILE then
		return false, "'" .. name .. "' is built in"
	end
	-- (2.1.46) the player's save: the changes into this character's profile first, then the new one is this
	-- character's; the installer's restore point (plain) is no character's
	local mine = not plain and self.CharacterProfile and self:CharacterProfile() or nil
	if mine ~= nil and name ~= mine then
		self:SaveCharacterProfile(true)
	end
	if not plain then
		self:RecordEditMode()
	end
	self:Profiles()[name] = StampPlaces(self, StripPersonal(self, plain and self:SerializeSettings() or SerializeWithPlaces(self)))
	-- (saved over another character's own profile: written, as asked, but it stays that character's; this one keeps
	-- its own)
	if not plain and self.ProfileUser and self:ProfileUser(name) then
		return true
	end
	self.db.activeProfile = name
	if not plain and self.SetCharacterProfile then
		self:SetCharacterProfile(name)
	end
	return true
end

function MelloUI:DeleteProfile(name)
	local profiles = self:Profiles()
	if profiles[name] == nil or name == self.FRESH_PROFILE then
		return false
	end
	profiles[name] = nil
	if self.db.defaultProfile == name then
		self.db.defaultProfile = nil
	end
	if self.db.activeProfile == name then
		self.db.activeProfile = nil
	end
	-- (2.1.46) the characters that used it: each gets its own copy at its next logout or login
	if type(self.db.charProfiles) == "table" then
		for key, used in pairs(self.db.charProfiles) do
			if used == name then
				self.db.charProfiles[key] = nil
			end
		end
	end
	return true
end

function MelloUI:SetDefaultProfile(name)
	if name ~= nil and self:Profiles()[name] == nil then
		return false
	end
	-- false, not nil: "none" chosen, as against never set (Profiles() makes
	-- the built-in profile the default when nothing was chosen)
	self.db.defaultProfile = name or false
	return true
end

-- Replace every setting with the serialised ones: defaults first, then the
-- profile, then the running modules pick the new values up. The personal
-- keys stay as they are, whatever the text holds (IsPersonalKey). The
-- tables are emptied in place: a module holding its db (Route's cached
-- flight points read from it) keeps reading the same one.
-- The modules UI Modifications drives (hidden) are its to switch, never the
-- profile's flags: their flags were cleared with the rest (so each would
-- read as its enabledByDefault), and an old text may carry one ("!DarkMode"
-- lands in the flags, Dark Mode's switch being off until switched on). The
-- umbrella switched on or off by the load drives them from its OnEnable /
-- OnDisable; one off before and after is obeyed as at login (InitModule's
-- applyWhenDisabled), so what it drives stays off (a load with UI
-- Modifications off left Dark Mode and every panel running, 2026-09-26).
local function SwitchForProfile(self)
	for name, module in self:IterateModules() do
		if not module.hidden then
			local want = self:IsModuleEnabled(name)
			if want ~= (module.isEnabled or false) then
				self:SetModuleEnabled(name, want)
			elseif not want and module.applyWhenDisabled then
				SafeCall(module, "OnDisable", self:GetModuleDB(name))
			end
		end
	end
	self:RestartModules()
end

-- The text's personal keys are left out (StripPersonal); a personal key
-- stays as it is. A deep table setting the text does not carry readably (an
-- older profile's empty lists) stays as it is too, with its companions
-- (MelloUI:HoldDeep, Core/Backup.lua).
function MelloUI:ApplySettingsText(text)
	local hold = self.HoldDeep and self:HoldDeep(text) or nil
	for name, module in self:IterateModules() do
		local db = self:GetModuleDB(name)
		local held = hold and hold[name]
		for k in pairs(db) do
			if not ((module.keep and self:IsPersonalKey(name, k)) or (held and held[k])) then
				db[k] = nil
			end
		end
		ApplyDefaults(db, module.defaults)
	end
	for name in pairs(self.db.enabled) do
		self.db.enabled[name] = nil
	end
	-- (one look C12) the keys the text itself sets ("Module.key" = true), read
	-- by the next MergeSettings (RestartModules below, else the login's), then
	-- forgotten: the defaults are laid before the text, so a key it leaves out
	-- holds the NEW default -- never a choice the profile made
	self.textKeys = {}
	local applied = self:DeserializeSettings(StripPersonal(self, text), nil, hold)
	if self.initialized then
		-- the loaded palette's table before any module is switched on or off
		-- (they start in it); the kit's one walk in RestartModules, below
		ApplyStoredPalette(self, "hold")
		-- (a module's switch here is the profile's, not the player's: the
		-- reskin's own reactions stay out, as in RestartModules)
		WhileRestarting(self, SwitchForProfile)
		-- (2.1.0) every element where the profile says, or at its default (MelloUI:PlaceAllFromStore)
		if self.PlaceAllFromStore then
			self:PlaceAllFromStore()
		end
		if self.RefreshConfig then
			self:RefreshConfig()
		end
	end
	return applied
end

--------------------------------------------------------------------------------
-- Share strings (user, 2026-09-23: "Profile share strings with the game's own
-- encoders"). A profile is already its settings' differences from the
-- defaults, as text; to share it, that text is compressed and turned into
-- plain letters by the game's own encoders (C_EncodingUtil: Deflate, then
-- Base64) behind a tag naming the format:
--
--   !MelloUI1!<base64 of the deflated profile text>
--
-- An import is decoded back and checked -- every entry "key=value", at least
-- one for a module this addon has -- before it becomes a profile. It is only
-- stored under the name given: nothing changes until it is loaded.
--------------------------------------------------------------------------------

local SHARE_TAG = "!MelloUI1!"
-- (1.2.4) the most a string is read from: 128 KB of letters (the largest
-- profile -- every class's indicator lists, 52 KB, and the rest -- packs to a
-- tenth of that) and 1 MB of settings text once unpacked; anything longer is
-- no profile of ours, and the game's unpacking is never asked to make more
local SHARE_LETTERS, SHARE_TEXT = 131072, 1048576

local function Deflate()
	return Enum and Enum.CompressionMethod and Enum.CompressionMethod.Deflate
end

function MelloUI:ExportProfile(name)
	local text = self:Profiles()[name]
	if type(text) ~= "string" then
		return nil, "no profile '" .. tostring(name) .. "'"
	end
	-- a profile saved before they were left out may still hold personal keys
	text = StripPersonal(self, text)
	-- (1.2.4, el-11) the screen its places were made on goes with them (StampPlaces: the installer and the refit
	-- lay them out for the receiver's screen shape); one saved since 2.1.0 says already, and a profile without it
	-- works as before
	text = StampPlaces(self, text)
	local enc = C_EncodingUtil
	if not (enc and enc.CompressString and enc.EncodeBase64) then
		return nil, "this client cannot make share strings"
	end
	local method = Deflate()
	local okC, packed
	if method then
		okC, packed = pcall(enc.CompressString, text, method)
	else
		okC, packed = pcall(enc.CompressString, text)
	end
	if not (okC and type(packed) == "string") then
		return nil, "the profile could not be compressed"
	end
	local okB, letters = pcall(enc.EncodeBase64, packed)
	if not (okB and type(letters) == "string") then
		return nil, "the profile could not be encoded"
	end
	return SHARE_TAG .. letters
end

-- The profile text inside a share string, and how many of its entries are for
-- modules this addon has; nil and the reason when it is not one.
function MelloUI:DecodeProfileString(str)
	if type(str) ~= "string" then
		return nil, "nothing to import"
	end
	if #str > 4 * SHARE_LETTERS then
		return nil, "the string is far longer than any MelloUI profile"
	end
	-- copied from a chat or a web page it may have gained spaces or line breaks
	str = str:gsub("%s+", "")
	if str:sub(1, #SHARE_TAG) ~= SHARE_TAG then
		return nil, "not a MelloUI profile string (it starts with " .. SHARE_TAG .. ")"
	end
	if #str > SHARE_LETTERS then
		return nil, "the string is far longer than any MelloUI profile"
	end
	local enc = C_EncodingUtil
	if not (enc and enc.DecodeBase64 and enc.DecompressString) then
		return nil, "this client cannot read share strings"
	end
	local okB, packed = pcall(enc.DecodeBase64, str:sub(#SHARE_TAG + 1))
	if not (okB and type(packed) == "string" and packed ~= "") then
		return nil, "the string is damaged (cut short while copying?)"
	end
	local method = Deflate()
	local okD, text
	if method then
		okD, text = pcall(enc.DecompressString, packed, method)
	else
		okD, text = pcall(enc.DecompressString, packed)
	end
	if not (okD and type(text) == "string") then
		return nil, "the string is damaged (cut short while copying?)"
	end
	if #text > SHARE_TEXT then
		return nil, "the string is far longer than any MelloUI profile"
	end
	-- never taken in: another player's personal keys (their characters' flight
	-- points, a game setting of theirs to give back, their one-time flags),
	-- which strings posted before profiles left them out still carry
	local stripped = StripPersonal(self, text)
	if stripped == "" and text ~= "" then
		return nil, "it holds no settings, only one player's own data, which profiles never carry"
	end
	text = stripped
	local total, known = 0, 0
	for entry in text:gmatch("[^;]+") do
		total = total + 1
		local key = entry:match("^([^=]+)=.")
		if not key then
			return nil, "the string holds something that is not a MelloUI setting"
		end
		local module = key:match("^!?([^.]+)")
		-- (a feature addon turned off here is still ours: its settings are kept for it)
		if module and (self.modules[module] or (self.Features and self.Features[module])) then
			known = known + 1
		end
	end
	if text ~= "" and known == 0 then
		return nil, "none of its settings belong to a MelloUI module"
	end
	return text, known, total
end

-- Store a share string as the profile `name` (replacing one of that name).
function MelloUI:ImportProfile(name, str)
	name = type(name) == "string" and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if name == "" then
		return false, "type a name for the profile first"
	end
	if name == self.FRESH_PROFILE then
		return false, "'" .. name .. "' is built in"
	end
	local text, known, total = self:DecodeProfileString(str)
	if not text then
		return false, known
	end
	self:Profiles()[name] = text
	return true, known, total
end

--------------------------------------------------------------------------------
-- Each character's own profile (2.1.46; the user, 2026-11-12: "more and more people complain about their profiles not
-- getting saved properly, and when playing alts the ui breaks when loding the profile they set up, in some cases
-- breaks the profile when returning to their main character" -- the picked answer "Own copy per character"). The
-- settings stay the account's (MelloUIDB, one set live); which profile they are is each character's:
--   db.charProfiles[key] = name   the profile this character uses (key: its GUID's letters and digits)
-- * the login (CharacterProfileAtLogin, before any module reads a setting): a character whose profile is not the one
--   live gets it put in place (the one live went into its own character's profile at that one's logout); a new
--   character gets its own copy of what is live, under its name ("Name", else "Name - Realm", else "Name 2" ...);
--   the first login since this came adopts the live profile as that character's (its settings are that profile's)
-- * the changes follow (SaveCharacterProfile): at every logout and /reload, and before the player loads or saves
--   another profile, the settings go into this character's profile, its elements' places measured -- a profile is
--   never a stale copy. One that cannot hold them (the built-in Everything Off, none, a deleted one) becomes the
--   character's own named copy, unless the settings are still the built-in's
-- * a load or a save by the player makes that profile this character's; the installer's restore point (a plain
--   save) never does, and loading this character's own profile again goes back to how it was saved
-- Nothing per frame, nothing at login but the one lookup (and the one load when the character's profile is another).
--------------------------------------------------------------------------------
do
	-- this character's key, nil while unreadable (as Route's and the installer's per-character keys)
	local function Key()
		local ok, guid = pcall(UnitGUID, "player")
		if not ok or Safe.IsSecret(guid) or type(guid) ~= "string" or guid == "" then
			return nil
		end
		return (guid:gsub("[^%w]", ""))
	end
	MelloUI.CharacterKey = Key   -- (read only: the profile's Edit Mode layout's bookkeeping above, the tests)

	local function Owners(self)
		if type(self.db.charProfiles) ~= "table" then
			self.db.charProfiles = {}
		end
		return self.db.charProfiles
	end

	-- a name the game gave, plain and not empty (Safe.Text), else nil
	local function Named(v)
		v = Safe.Text(v)
		return v ~= "" and v or nil
	end

	-- a free name for this character's own profile
	local function OwnName(self, profiles)
		local okN, name = pcall(UnitName, "player")
		name = okN and Named(name) or "My Setup"
		if profiles[name] == nil and name ~= self.FRESH_PROFILE then
			return name
		end
		local okR, realm = pcall(GetRealmName)
		realm = okR and Named(realm) or nil
		if realm and profiles[name .. " - " .. realm] == nil then
			return name .. " - " .. realm
		end
		for i = 2, 999 do
			if profiles[name .. " " .. i] == nil then
				return name .. " " .. i
			end
		end
		return name .. " " .. tostring(time())
	end

	-- the same entries in any order (the built-in profile's text against the live settings')
	local function SameEntries(a, b)
		if a == b then
			return true
		end
		if type(a) ~= "string" or type(b) ~= "string" then
			return false
		end
		local set, n = {}, 0
		for entry in a:gmatch("[^;]+") do
			set[entry] = true
			n = n + 1
		end
		for entry in b:gmatch("[^;]+") do
			if not set[entry] then
				return false
			end
			n = n - 1
		end
		return n == 0
	end

	-- the live settings as a profile's text, as SaveProfile writes it (`places`: the elements' places measured; the
	-- active Edit Mode layout recorded, but at a login's copy: the layout there is this character's, not yet the
	-- profile's -- `keepLayout`)
	local function LiveText(self, places, keepLayout)
		if type(self.SerializeSettings) ~= "function" then
			return nil   -- (a world without Core/Backup.lua's serializer: nothing to write)
		end
		if not keepLayout then
			self:RecordEditMode()
		end
		return StampPlaces(self, StripPersonal(self, places and SerializeWithPlaces(self) or self:SerializeSettings()))
	end

	-- this character's profile's name (nil: none known yet, or the character unreadable)
	function MelloUI:CharacterProfile()
		local key = Key()
		return key and type(self.db.charProfiles) == "table" and self.db.charProfiles[key] or nil
	end

	-- the key of ANOTHER character using `name` (nil: none, the built-in profile, or only this one)
	function MelloUI:ProfileUser(name)
		if type(name) ~= "string" or name == self.FRESH_PROFILE or type(self.db.charProfiles) ~= "table" then
			return nil
		end
		local me = Key()
		for key, used in pairs(self.db.charProfiles) do
			if used == name and key ~= me then
				return key
			end
		end
		return nil
	end

	-- the name of this character's own copy of another character's profile: "<name> (<character>)", that one again
	-- while it is this character's (a load of the same profile refreshes it), else numbered
	function MelloUI:CopyProfileName(name)
		local profiles = self:Profiles()
		local okN, who = pcall(UnitName, "player")
		who = okN and Named(who) or "My Setup"
		local base = name .. " (" .. who .. ")"
		local function Free(n)
			return profiles[n] == nil or (self:CharacterProfile() == n and not self:ProfileUser(n))
		end
		if Free(base) then
			return base
		end
		for i = 2, 999 do
			if Free(base .. " " .. i) then
				return base .. " " .. i
			end
		end
		return base .. " " .. tostring(time())
	end

	-- `name` made this character's profile (the player loaded or saved it)
	function MelloUI:SetCharacterProfile(name)
		local key = Key()
		if key and type(name) == "string" then
			Owners(self)[key] = name
		end
	end

	-- the settings into this character's profile -> the name written, nil when nothing was (the character unreadable,
	-- the settings still the built-in profile's). (A fresh install's first session works on the table its logout hands
	-- the client -- dbIsTemporary all along -- so it is saved into that one.)
	function MelloUI:SaveCharacterProfile(places)
		local key = Key()
		if not key then
			return nil
		end
		local owners = Owners(self)
		local profiles = self:Profiles()
		local name = owners[key]
		local text = LiveText(self, places)
		if text == nil then
			return nil
		end
		if name == nil or name == self.FRESH_PROFILE or type(profiles[name]) ~= "string" then
			if name == self.FRESH_PROFILE and SameEntries(text, StripPersonal(self, profiles[name])) then
				return nil
			end
			name = OwnName(self, profiles)
			owners[key] = name
		end
		profiles[name] = text
		self.db.activeProfile = name
		return name
	end

	-- the login: this character's profile in place (before any module reads a setting) -> true when it was loaded.
	-- Not while the settings are a stand-in (none saved yet, or the client still bringing them: asked again then)
	function MelloUI:CharacterProfileAtLogin()
		self.newCharacterProfile = nil
		local key = Key()
		if not key or self.dbIsTemporary or type(self.SerializeSettings) ~= "function" then
			return false
		end
		local db = self.db
		local first = type(db.charProfiles) ~= "table"
		local owners = Owners(self)
		-- (read as saved: the list made up -- the shipped ones copied in, the default chosen -- only when one is written)
		local profiles = type(db.profiles) == "table" and db.profiles or {}
		local want, active = owners[key], db.activeProfile
		if want ~= nil and type(profiles[want]) == "string" then
			if want == active then
				return false
			end
			self:ApplySettingsText(profiles[want])
			db.activeProfile = want
			self.profileAppliedAtLogin = want
			return true
		end
		local saved = type(active) == "string" and active ~= self.FRESH_PROFILE and type(profiles[active]) == "string"
		if first and saved then
			owners[key] = active
			return false
		end
		-- a new character (or its profile deleted): its own copy of what is live
		-- (2.1.114) told for the session: what the copy holds of another character's own (the reminders' picks from
		-- before they were each character's, Modules/Widgets.lua's M.Mine) is not this one's to take
		self.characterNewAtLogin = true
		local text = saved and profiles[active] or LiveText(self, false, true)
		if text == nil then
			return false
		end
		profiles = self:Profiles()
		local name = OwnName(self, profiles)
		profiles[name] = text
		owners[key] = name
		db.activeProfile = name
		-- (the copy put in place too: the places the last save measured -- every element, the ones a later version
		-- adds included -- stand in the store from the first frame, as on the character it came from)
		if saved then
			self:ApplySettingsText(text)
			self.profileAppliedAtLogin = name
			self.newCharacterProfile = true   -- (its Edit Mode layout put in once the login is over: the copy's)
			-- (2.1.54: owed from here on, so a /reload in the login's first seconds does not record the game's preset)
			local um = self:GetModuleDB("UIModifications")
			if type(um) == "table" and self:ProfileEditModeTrusted(um) then
				um["emDue_" .. key] = 0
			end
			return true
		end
		return false
	end
end

function MelloUI:LoadProfile(name)
	local text = self:Profiles()[name]
	if type(text) ~= "string" then
		return false
	end
	-- (2.1.46) the changes made since into this character's profile first, unless that is the one loaded (loading
	-- it again goes back to how it was saved)
	local mine = self:CharacterProfile()
	if mine ~= nil and name ~= mine then
		self:SaveCharacterProfile(true)
	end
	text = self:Profiles()[name]
	self:ApplySettingsText(text)
	-- (another character's own profile: this one gets its own copy -- nothing it changes reaches that character)
	local use = name
	if name ~= mine and self:ProfileUser(name) then
		use = self:CopyProfileName(name)
		self:Profiles()[use] = text
	end
	self.db.activeProfile = use
	self:SetCharacterProfile(use)
	-- (the game's frames where the profile's Edit Mode layout puts them; this character's own layout taking other
	-- content while it is the active one is read by the game at the next reload: said)
	if self.initialized then
		self:ApplyProfileEditMode(function(_, how)
			if how == "reload" and self.AskReload then
				self:AskReload("Profile loaded. Type /reload to lay the game's frames out as the profile has them.")
			end
		end)
	end
	return true   -- (the copy's name: MelloUI:CharacterProfile())
end

-- (2.1.0, pr-03; the user picked "Profile fit on load": a shared layout lands right on any screen shape) Whether the
-- places the settings now hold -- a profile just loaded -- were made for another screen, so the configurator's load
-- offers the installer's Fit to this screen (Core/Config.lua; the fit reads the same placesFor). true and their screen
-- ("WxH" UI units) when it is another size or shape; true and nil when they do not say (a profile saved before 2.1.0,
-- a string shared before 2.0.0); false with no places, or made for this screen (to the tenth the screen is written
-- in), or when they say a screen and this one's size cannot be read.
function MelloUI:ProfileFitDue()
	local um, qt = self:GetModuleDB("UIModifications"), self:GetModuleDB("QuestTracker")
	local positions = um and um.positions
	if not ((type(positions) == "table" and next(positions) ~= nil) or (qt and type(qt.pos) == "table")) then
		return false
	end
	local made = um and um.placesFor
	local mw, mh
	if type(made) == "string" then
		mw, mh = made:match("^(%d+%.?%d*)x(%d+%.?%d*)$")
		mw, mh = tonumber(mw), tonumber(mh)
	end
	if not (mw and mh and mw > 0 and mh > 0) then
		return true, nil
	end
	local w, h = ScreenSize(self)
	if not w or (math.abs(mw - w) < 0.1 and math.abs(mh - h) < 0.1) then
		return false
	end
	return true, made
end

-- Nothing configured at all (a fresh install, or the saved variables
-- missing): apply the default profile.
function MelloUI:ApplyDefaultProfileIfFresh()
	if self:SerializeSettings() ~= "" then
		return false
	end
	local profiles = self:Profiles()
	local name = self.db.defaultProfile
	if not name or type(profiles[name]) ~= "string" then
		return false
	end
	-- as a loaded one: its personal keys never land (a profile saved before
	-- they were left out could carry one that would stand in for the player's own)
	self:DeserializeSettings(StripPersonal(self, profiles[name]))
	self.db.activeProfile = name
	self.profileAppliedAtLogin = name
	return true
end

MelloUI:RegisterEvent("ADDON_LOADED")
MelloUI:RegisterEvent("VARIABLES_LOADED")
MelloUI:RegisterEvent("PLAYER_LOGIN")
MelloUI:SetScript("OnEvent", function(self, event, arg1, arg2)
	if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
		Step("ADDON_LOADED: the files loaded, the saved settings read")
		self:UnregisterEvent("ADDON_LOADED")
		self:InitDB()
		self:RegisterEvent("PLAYER_LOGOUT")
		-- Early hook for modules that must act before PLAYER_LOGIN (e.g. world fonts).
		for _, module in self:IterateModules() do
			if self:IsModuleEnabled(module.name) and type(module.OnAddonLoaded) == "function" then
				SafeCall(module, "OnAddonLoaded", self:GetModuleDB(module.name))
			end
		end
		Step("ADDON_LOADED done")
	elseif event == "VARIABLES_LOADED" then
		Step("VARIABLES_LOADED")
		self:UnregisterEvent("VARIABLES_LOADED")
		if not self.db then
			self:InitDB()
		end
		self:AdoptSavedVariables("VARIABLES_LOADED")
		Step("VARIABLES_LOADED done")
	elseif event == "PLAYER_LOGIN" then
		Step("PLAYER_LOGIN")
		self:UnregisterEvent("PLAYER_LOGIN")
		login.going = true   -- (the login's frames: MelloUI:LoggingIn)
		login.Raise()   -- (the UI see-through until the pass has dressed it)
		if not self.db then
			self:InitDB()
		end
		self:AdoptSavedVariables("PLAYER_LOGIN")
		if not self.dbIsTemporary then
			self.Lang:Load()
		end
		-- (2.1.33) an Oldschool from another patch of the same series dresses: before the palette and the modules
		self:OldschoolFit()
		-- (saved variables still missing here: the settings are a new
		-- player's)
		-- (no line for it: a new player gets the installer a few seconds in,
		-- Core/Installer.lua's one login check)
		self:ApplyDefaultProfileIfFresh()
		-- (2.1.46) this character's own profile in place, before any module reads a setting. (2.1.47; players, 2026-11-12:
		-- "When I reload my blizzard edit mode reset back to Modern", "for a brief second my bars are placed correctly,
		-- then everything is moved and my edit mode profile is back to Modern(preset)") Edit Mode is never touched at a
		-- returning character's login or /reload: the game keeps each character's own active layout already. Only a new
		-- character's first login puts its copied profile's layout in (and a profile the player loads: LoadProfile)
		-- (2.1.54: and a layout still owed, and a shared account layout another character changed --
		-- ProfileEditModeAtLogin, once the login is over)
		self:CharacterProfileAtLogin()
		self:AfterLogin(function()
			self:ProfileEditModeAtLogin()
		end, "Core: the profile's Edit Mode layout")
		-- (2.1.55) Controller Forever: MelloUI's rows in its two tables as this character's settings say, now that they
		-- are read (Core/ControllerForever.lua put every row in while its file loaded)
		local controller = rawget(self, "ControllerForever")
		if controller then
			controller.Sync()
		end
		-- the palette the settings name, before any module draws (only the
		-- table: nothing is on the screen to repaint yet)
		ApplyStoredPalette(self, false)
		self.initialized = true
		-- the modules come up in TOC order; a module that drives others
		-- (UI Modifications) must not pull them forward out of that order
		-- during this pass (the unit frame panel read the bars' layers
		-- before Bar Textures had set them, 2026-09-21): it sets their
		-- flags and lets this loop enable them in their turn
		-- (0.16.0's merged settings carried before any module reads its own)
		self:MergeSettings()
		Step("PLAYER_LOGIN: the settings adopted and merged")
		-- (0.21.3) what must be done in the login's own frame, while the
		-- loading screen is up, not in the start-up pass after it: a module's
		-- OnLoginFrame(db) (UI Modifications' Preload Artwork: the files asked
		-- for while the screen hides their loading)
		for _, module in self:IterateModules() do
			if self:IsModuleEnabled(module.name) and type(module.OnLoginFrame) == "function" then
				SafeCall(module, "OnLoginFrame", self:GetModuleDB(module.name))
			end
		end
		-- (the modules over the login's first frames: the start-up pass)
		StartModules(self)
		self:RegisterEvent("PLAYER_ENTERING_WORLD")
	elseif event == "PLAYER_LOGOUT" then
		local began = debugprofilestop()
		-- Whatever table we have been editing is the one that must be saved.
		self:AdoptSavedVariables("PLAYER_LOGOUT")
		-- (2.1.46) the session's changes into this character's profile (logout and /reload alike; 2.1.54: the game
		-- answers its first preset for the layout in use from here on -- sessionEnding, Core/EditModeLayout.lua)
		self.sessionEnding = true
		local okSave, err = pcall(self.SaveCharacterProfile, self, true)
		if not okSave then
			geterrorhandler()(err)
		end
		MelloUIDB = self.db
		if self.Perf and self.Perf.LogoutStep then
			self.Perf.LogoutStep("Core: the settings handed over", debugprofilestop() - began)
		end
	elseif event == "PLAYER_ENTERING_WORLD" then
		-- (first: the login's frames end LOGIN_SETTLE s from now, whatever
		-- the rest of this does)
		if login.going and not login.timed then
			login.timed = true
			C_Timer.After(LOGIN_SETTLE, LoginSettled)
			startup.world = { arg1, arg2 }
			Step("PLAYER_ENTERING_WORLD (the login's)")
			if self.Perf and self.Perf.LoginFrames then
				self.Perf.LoginFrames()
			end
		end
		if self:AdoptSavedVariables("PLAYER_ENTERING_WORLD") then
			self.Lang:Load()
			-- (2.1.46: this character's profile, which restarts them itself when it is another)
			if not self:CharacterProfileAtLogin() then
				self:RestartModules()
			end
		end
		if not self.menuTipTimer then
			-- a few seconds in, after the login spam and a possible late settings load
			self.menuTipTimer = C_Timer.NewTimer(8, function() self:ShowMenuButtonTip() end)
		end
		-- Saved variables may still be on their way: keep checking for a while.
		if self.dbIsTemporary and not self.adoptTicker then
			local ticks = 0
			self.adoptTicker = C_Timer.NewTicker(1, function(ticker)
				ticks = ticks + 1
				if not self.dbIsTemporary then
					ticker:Cancel()
					self.adoptTicker = nil
					return
				end
				if self:AdoptSavedVariables("late poll " .. ticks .. "s") then
					if not self:CharacterProfileAtLogin() then
						self:RestartModules()
					end
					self.Lang:Load()
					self:Notice("Settings loaded late by the client and applied.")
					ticker:Cancel()
					self.adoptTicker = nil
				elseif ticks >= 60 then
					ticker:Cancel()
					self.adoptTicker = nil
					-- none came: a fresh start (/mello status says so)
					self.savedVariablesNone = true
					self.Lang:Load()
				end
			end)
		end
	end
end)
