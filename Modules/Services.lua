--------------------------------------------------------------------------------
-- MelloUI - Services
--
-- Service icons under the minimap (and an optional minimap button that opens
-- the list of them) that lead you to the nearest repair, mailbox,
-- innkeeper, flight master, auction house, bank, trainer, barber or
-- transmogrifier. Vanilla service NPCs and mailboxes come from the Quest
-- List data (placed by the client), flight masters from the flight point
-- data, and anything new (Forever's barbers and transmogrifiers, NPCs the
-- database does not know) is remembered the first time you use it. "Nearest"
-- is by route cost through the Route module, so a flight master across the
-- river is not "near" when the bridge is a long way round.
-- Button Layout (the minimap column's layout E, user, 2026-09-25): Groups,
-- one row of group buttons as wide as the map, each opening a tray of its
-- services with their distances (GROUPS, below: adding a group is one entry),
-- or All Buttons, the two rows of an icon per service as before. The tray is
-- the nearest-service list's own frame (one menu for both). What MinimapPanel
-- asks of the row: M:ColumnRow().
-- 0.14.0: a sixth group, Errands (the user named it, 2026-09-26; its cells a
-- little smaller): Restock, Mail, Repair Gear and Trainer, each routed as its
-- reminder routes (Core/Reminders.lua), with the reminder's own line in the
-- tray. The routing is public for the reminders and their users:
--   M:GoTo(kind[, opts]) -> true | false, why   route to the nearest one
--   M:Nearest(kind[, opts]) -> yards, name, subname | nil, why
-- (kind: a key of KINDS, STATIONS or HIDDEN below; opts and why: at M:GoTo). The side
-- is Route's shared rule (a Neutral character gets the rows open to both),
-- the player's continent Route's one answer (Route.ContinentOf: a map with no
-- continent above it, as Zephras Isle, is its own). The bar's box and the
-- tray's wear the kit's shade (Kit:ShadeElement, the minimap's area).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Services")
local C_Timer = Perf.C_Timer
local function Tr(text)
	local W = MelloUI.Widgets
	return W and W.Tr and W.Tr(text) or text
end

local function F(text, ...)
	-- Load the selected catalogue before formatting a translated template.
	Tr(text)
	local Lang = MelloUI.Lang
	return Lang and Lang.F(text, ...) or string.format(text, ...)
end

local function Language()
	Tr("Services")   -- load the selected catalogue before reading its code
	local Lang = MelloUI.Lang
	return Lang and Lang.code or "enUS"
end

local M = MelloUI:RegisterModule("Services", {
	title = "Services",
	keep = { "learned" },   -- services recorded by hand (when Route's store is missing): never in a profile
	desc = "Buttons under the minimap that route you to the nearest repair, mailbox, inn, flight master, bank or trainer.",
	icon = "Interface\\Icons\\Ability_Repair",
	flavour = "Repair, mailbox, innkeeper, bank... the nearest one is a click under the minimap.",
	group = "Quests and travel", navOrder = 3,
	area = { key = "services", follows = "MinimapKit" },   -- the bar under the minimap: as the painted minimap (onelook D7)
	enabledByDefault = true,
	defaults = {
		showBar = true,
		buttonLayout = "groups",
		barOffset = -26,
		roundIcons = true,
		showButton = false,
		angle = 205,
		addonButtons = true,   -- (0.22.0) the AddOns group
		trayDrawer = true,     -- (0.22.1) the trays slide out
	},
	options = {
		{ type = "toggle", key = "showBar", name = "Icon Bar Under The Minimap",
		  desc = "Buttons for nearby services (repair, trainers, flights...) under the minimap. Click one to get a route there; right-click stops it." },
		{ type = "dropdown", key = "buttonLayout", parent = "showBar", name = "Button Layout",
		  values = {
			{ value = "groups", label = "Groups" },
			{ value = "all", label = "All Buttons" },
		  },
		  desc = "Groups: one row of group buttons, each opening a list of services with distances. All Buttons: two rows, one icon per service." },
		-- (0.22.0, a player's request "Minimap bar for addon icons"; the user's pick A of addon_bar_sketch)
		{ type = "toggle", key = "addonButtons", parent = "showBar", name = "AddOns Group",
		  search = "addon addons minimap buttons icons libdbicon questie tidy gather",
		  desc = "Gathers other addons' minimap buttons into an AddOns group on the Services bar. Off: they go back on the minimap." },
		{ type = "slider", key = "barOffset", parent = "showBar", name = "Bar Distance From The Minimap", min = -80, max = 20, step = 2,
		  desc = "How far below the minimap the Services bar sits." },
		{ type = "toggle", key = "roundIcons", parent = "showBar", name = "Round Icons",
		  desc = "Service icons as round medallions instead of squares." },
		-- (0.22.1; the user, 2026-10-14: "build all 5" to the animation previews)
		{ type = "toggle", key = "trayDrawer", parent = "showBar", play = "tray", name = "Trays Slide Out",
		  desc = "A group's list slides out like a drawer." },
		{ type = "toggle", key = "showButton", name = "Minimap Button",
		  desc = "A round button on the minimap's edge that opens the list of the nearest services. /services does the same." },
	},
})

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua); Plain(v)
-- is v, or nil when v is secret
local IsSecret = MelloUI.Safe.IsSecret
local Plain = MelloUI.Safe.Value
local Num = MelloUI.Safe.Number
local Safe = MelloUI.Safe

-- the minimap's shown part (MinimapPanel's Width x Height, 0.15.0: its
-- square map cropped): what the row lines up with and the minimap button
-- stands round; the game's map without it
local function MapFrame()
	local mp = MelloUI:GetModule("MinimapPanel")
	if mp and mp.MapFrame then
		return mp:MapFrame()
	end
	return Minimap
end

local function VectorXY(pos)
	if type(pos) ~= "table" then
		return nil, nil
	end
	local x, y = Plain(pos.x), Plain(pos.y)
	if (x == nil or y == nil) and type(pos.GetXY) == "function" then
		local ok, gx, gy = pcall(pos.GetXY, pos)
		if ok then
			x, y = Plain(gx), Plain(gy)
		end
	end
	return x, y
end

local function Route()
	local R = MelloUI.Route
	if R and R.isEnabled and R.Cheapest then
		return R
	end
	return nil
end

local function Data()
	return MelloUI_QuestListData
end

-- (2.1.54) a distance as Route writes it (metres in French and German, its own rounding); Route off, the same here
local function Yards(d)
	local R = MelloUI.Route
	local text = R and type(R.YardsText) == "function" and R:YardsText(d) or nil
	if text then
		return text
	end
	local lang = Language()
	if lang == "frFR" or lang == "deDE" then
		local metres = math.floor(d * 0.9144 + 0.5)
		if metres >= 1000 then
			local tenths = math.floor(metres / 100 + 0.5)
			return F("%d,%d km", math.floor(tenths / 10), tenths % 10)
		end
		return F("%d yd", metres)
	end
	if d >= 1000 then
		return F("%.1f km", d / 1000)
	end
	return F("%d yd", d)
end

local function PlayerMapPoint()
	local okM, mapID = pcall(C_Map.GetBestMapForUnit, "player")
	mapID = okM and Plain(mapID) or nil
	if not mapID then
		return nil
	end
	local okP, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
	local x, y
	if okP then
		x, y = VectorXY(pos)
	end
	if not (x and y) then
		return nil
	end
	return mapID, x, y
end

local function NPCName()
	for _, unit in ipairs({ "npc", "target" }) do
		local ok, name = pcall(UnitName, unit)
		if ok and type(name) == "string" and not IsSecret(name) and name ~= "" then
			return name
		end
	end
	return nil
end

-- The NPC's title line ("Warrior Trainer") from its tooltip.
local function NPCSubName()
	if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then
		return ""
	end
	local ok, data = pcall(C_TooltipInfo.GetUnit, "npc")
	if ok and type(data) == "table" and type(data.lines) == "table" and data.lines[2] then
		local text = Plain(data.lines[2].leftText)
		if type(text) == "string" and not text:find("^Level ") then
			return text
		end
	end
	return ""
end

-- (2026-10-21, the user: "all icons and its borders should always stay smooth") a button's or a row's picture from
-- its copy for its size (MelloUI.Icons), cut by `crop` of each side (ROUND_CROP: a game icon's baked edge, under the
-- round mask)
local ROUND_CROP = 0.06
local function Pic(tex, icon, crop)
	crop = crop or 0
	MelloUI.Icons.Set(tex, icon, nil, crop, 1 - crop, crop, 1 - crop)
end

--------------------------------------------------------------------------------
-- Kinds
--------------------------------------------------------------------------------

local KINDS = {
	{ key = "repair", label = "Repair", data = "repair", event = "MERCHANT_SHOW", icon = MelloUI.Widgets.IconPath("svc_repair") },
	{ key = "mailbox", label = "Mailbox", data = "mailbox", event = "MAIL_SHOW", object = true, icon = MelloUI.Widgets.IconPath("svc_mail") },
	{ key = "innkeeper", label = "Innkeeper", data = "innkeeper", icon = MelloUI.Widgets.IconPath("svc_inn") },
	{ key = "flight", label = "Flight Master", taxi = true, event = "TAXIMAP_OPENED", icon = MelloUI.Widgets.IconPath("svc_flight") },
	{ key = "auction", label = "Auction House", data = "auction", event = "AUCTION_HOUSE_SHOW", icon = MelloUI.Widgets.IconPath("svc_auction") },
	{ key = "banker", label = "Bank", data = "banker", event = "BANKFRAME_OPENED", icon = MelloUI.Widgets.IconPath("svc_bank") },
	{ key = "classtrainer", label = "Class Trainer", data = "trainer", trainer = "class", icon = MelloUI.Widgets.IconPath("svc_classtrainer") },
	{ key = "proftrainer", label = "Profession Trainer", data = "trainer", trainer = "profession", icon = MelloUI.Widgets.IconPath("svc_proftrainer") },
	-- a class's second trainer (`classes`: ForClass, below), told from the data's other trainers by its title (`title`,
	-- lower case). A demon trainer sells grimoires: its window is a merchant's (MERCHANT_SHOW, below)
	{ key = "pettrainer", label = "Pet Trainer", data = "trainer", trainer = "title", title = "pet trainer",
	  classes = { HUNTER = true }, icon = "Interface/Icons/Ability_Hunter_BeastTaming" },
	{ key = "demontrainer", label = "Demon Trainer", data = "trainer", trainer = "title", title = "demon trainer",
	  classes = { WARLOCK = true }, icon = "Interface/Icons/Spell_Shadow_SummonImp" },
	{ key = "portaltrainer", label = "Portal Trainer", data = "trainer", trainer = "title", title = "portal trainer",
	  classes = { MAGE = true }, icon = MelloUI.Widgets.IconPath("pin_portal") },
	-- (2.1.50; TribalInstincts: "Add Services button for Stable Masters", the user's pick S2 of
	-- BuildData/output/craft_stable_turnin_sketch) hunters only (`classes`: ForClass, below)
	{ key = "stable", label = "Stable Master", data = "stable", event = "PET_STABLE_SHOW", classes = { HUNTER = true },
	  icon = MelloUI.Widgets.IconPath("svc_stable") },
	{ key = "barber", label = "Barber", event = "BARBER_SHOP_OPEN", icon = MelloUI.Widgets.IconPath("svc_barber") },
	{ key = "transmog", label = "Transmogrifier", event = "TRANSMOGRIFY_OPEN", icon = "Interface/Minimap/Tracking/Transmogrifier" },
}

-- The crafting stations (the Services group's Crafting list): objects of the world, from the data alone. `skills`: the professions
-- (their skill lines) whose crafts need one; the list has only what the character's own need (Craft, below). Not
-- among All Buttons' icons nor the minimap button's menu, which list KINDS; /services finds them for anyone.
local STATIONS = {
	{ key = "anvil", label = "Anvil", data = "anvil", object = true, icon = "Interface/Icons/Trade_BlackSmithing",
	  skills = { 164, 202 } },   -- blacksmithing, engineering
	{ key = "forge", label = "Forge", data = "forge", object = true, icon = "Interface/Icons/Spell_Fire_FlameBlades",
	  skills = { 186, 164 } },   -- mining (smelting), blacksmithing
	{ key = "cookfire", label = "Cooking Fire", data = "cookfire", object = true, icon = "Interface/Icons/Spell_Fire_Fire",
	  skills = { 185 } },        -- cooking
	{ key = "moonwell", label = "Moonwell", data = "moonwell", object = true, icon = "Interface/Icons/INV_Fabric_MoonRag_01",
	  skills = { 197 } },        -- tailoring (mooncloth)
}

-- (0.25.0, the user's pick: the Services icons of MelloUI's icon set, Media/Textures/Icons; the minimap's 1x
-- tracking icons until then -- the transmogrifier keeps the game's)
-- Kinds the bar never shows, reached by key through M:GoTo and M:Nearest (the
-- Errands group, the reminders): a vendor of the restock goods, from the
-- data's vendor rows, each with the families it sells (its 8th field, in the
-- order "dfabr": drink, food, arrows, bullets, class reagents; opts.letters
-- picks them)
local HIDDEN = {
	{ key = "vendor", label = "Vendor", data = "vendor", icon = MelloUI.Widgets.IconPath("svc_vendor") },
}

-- The Errands group's entries (0.14.0; the user named the group, 2026-09-26):
-- each is routed as its reminder routes (Rem:Act, Core/Reminders.lua, by its
-- `reminder` key), or, with no reminder to ask, to the nearest `service`
-- (M:GoTo with `opts`). Its tray row shows the reminder's own line (Rem:Text)
-- where it has one, else the nearest one's distance.
local ERRANDS = {
	{ key = "restock", label = "Restock", reminder = "restock", service = "vendor", icon = MelloUI.Widgets.IconPath("svc_vendor"),
	  opts = { letters = "df", fallback = "innkeeper", what = "vendor with food and drink", label = "Restock" } },
	{ key = "mail", label = "Mail", reminder = "mail", service = "mailbox", icon = MelloUI.Widgets.IconPath("svc_mail") },
	{ key = "repairgear", label = "Repair Gear", reminder = "repair", service = "repair", icon = MelloUI.Widgets.IconPath("svc_repair") },
	{ key = "trainer", label = "Trainer", reminder = "trainer", service = "classtrainer", icon = MelloUI.Widgets.IconPath("svc_classtrainer") },
}

-- The groups of Button Layout's Groups, in the row's order (layout E, 2026-09-25:
-- the user did not object to these). `members`: KINDS keys (an `errands`
-- group's: ERRANDS keys), the first one's icon is the group's unless it has
-- its own. A new group is one entry; LayoutFit's model asks the row's height of
-- M.GroupRowAt with M.GroupCount (2.1.117: one rule, GroupRow's). (0.22.0) The
-- AddOns group (`addons`) shows only while there are addon buttons for it;
-- its kinds are Addon.list, the other addons' minimap buttons (the AddOns
-- section: LibDBIcon's and their own, 1.2.4). The
-- row's buttons keep the six's size where the map has room for a seventh
-- (GroupRow), smaller where it has not; the model asks the same rule.
-- AddOns (0.22.0): the entries its tray lists, one per addon button (the
-- section of its own below, before the menu)
local Addon = {
	ICON = MelloUI.Widgets.IconPath("svc_addons"),   -- (0.25.0: the set's; the game's gear before)
	list = {},      -- the tray's entries, in name order: { addon = true, name, label, icon, obj, button, tex }
	                -- (an own button's: own = true, no obj; atlas when its icon is one)
	byName = {},    -- [LibDBIcon name] = its entry (reused)
	byButton = {},  -- (1.2.4) [an own button] = its entry (reused)
	parent = {},    -- [button] = the parent it had, given back
	level = {},     -- [button] = its frame level then, and
	strata = {},    -- its strata, given back with it
	keep = {},      -- [button] = true: listed this time (Collect; reused)
	libs = {},      -- [button] = true: the library's (Collect; reused)
	last = {},      -- the list the bar was laid with (Same; reused)
	hooked = setmetatable({}, { __mode = "k" }),   -- [own button] = true: its Show / Hide / SetShown watched
	shown = {},     -- the group buttons that show (UseButtons; reused)
	-- where other addons' own buttons stand (globals of the game's minimap)
	ON = { "Minimap", "MinimapBackdrop", "MinimapCluster" },
	-- a minimap button's size, smallest side to biggest (LibDBIcon's 31, the game's template's usual 32-33; map pins
	-- are 12-16)
	SIZE = { 20, 48 },
	SHOWS = { "Show", "Hide", "SetShown" },
	-- the standard minimap-button art, never a button's icon: the ring, its background, the highlight
	ART = { [136430] = true, [136467] = true, [136477] = true, ["interface\\minimap\\minimap-trackingborder"] = true,
		["interface\\minimap\\ui-minimap-background"] = true, ["interface\\minimap\\ui-minimap-zoombutton-highlight"] = true },
}

-- (2.1.116, the user, 2026-12-03: "add another button to the Services, with 2 distinct Looks depending if the feature
-- is on or off") Dungeon Call's switch: a group with no services (`call`), its click switching the feature addon's
-- module (MelloUI_DungeonCall) off and on, its picture the module's state (the open gate, the shut one; the Default
-- skin's: the game's eye, greyed with the game's "no" over it: Core/Skin.lua's ICON); only with that addon loaded
local Call = { ON = MelloUI.Widgets.IconPath("svc_call_on_b"), OFF = MelloUI.Widgets.IconPath("svc_call_off_b"),
	MODULE = "DungeonCall" }
function Call.There()
	return MelloUI:GetModule(Call.MODULE) ~= nil
end
function Call.On()
	return MelloUI:IsModuleEnabled(Call.MODULE)
end
function Call.Icon()
	return Call.On() and Call.ON or Call.OFF
end

local GROUPS = {
	{ key = "travel", label = "Travel", members = { "flight", "innkeeper" } },
	{ key = "trade", label = "Trade", members = { "auction", "banker", "mailbox" } },
	{ key = "services", label = "Services", craft = true, members = { "repair" } },
	{ key = "trainers", label = "Trainers", members = { "classtrainer", "proftrainer", "pettrainer", "demontrainer", "portaltrainer" } },
	{ key = "stable", label = "Stable Master", members = { "stable" }, classes = { HUNTER = true } },   -- (2.1.50)
	{ key = "looks", label = "Looks", members = { "barber", "transmog" } },
	{ key = "errands", label = "Errands", errands = true, icon = MelloUI.Widgets.IconPath("svc_errands"),
	  members = { "restock", "mail", "repairgear", "trainer" } },
	{ key = "call", label = "Dungeon Call", call = true, icon = Call.ON, members = {} },   -- (2.1.116)
	{ key = "addons", label = "AddOns", addons = true, icon = Addon.ICON, members = {} },
}

-- The Services group's Crafting row (Craft.entry), which opens a tray of its own (Craft.tray): the stations the
-- character's professions need (Craft.list, that tray's kinds: one table, kept). No row while it knows no such
-- profession, the group then Repair alone. With one station the row's icon is that station's
local Craft = { list = {}, known = {} }
Craft.tray = { key = "craft", label = "Crafting", kinds = Craft.list }
Craft.entry = { key = "craft", label = "Crafting", opens = Craft.tray, icon = STATIONS[1].icon }

-- -> true when the list is another than it was
function Craft.Refresh()
	local known = Craft.known
	wipe(known)
	if GetProfessions and GetProfessionInfo then
		local ok, a, b, c, d, e, f = pcall(GetProfessions)
		for i = 1, ok and 6 or 0 do
			local index = select(i, a, b, c, d, e, f)
			if index then
				local okI, _, _, _, _, _, _, skill = pcall(GetProfessionInfo, index)
				skill = okI and Plain(skill) or nil
				if skill then
					known[skill] = true
				end
			end
		end
	end
	local list, n, changed = Craft.list, 0, false
	for _, kind in ipairs(STATIONS) do
		local wanted = false
		for _, skill in ipairs(kind.skills) do
			wanted = wanted or known[skill] == true
		end
		if wanted then
			n = n + 1
			if list[n] ~= kind then
				list[n], changed = kind, true
			end
		end
	end
	for i = #list, n + 1, -1 do
		list[i], changed = nil, true
	end
	if changed then
		Craft.entry.icon = (n == 1 and list[1] or STATIONS[1]).icon
		local kinds = Craft.group.kinds
		for i = #kinds, 1, -1 do
			if kinds[i] == Craft.entry then
				table.remove(kinds, i)
			end
		end
		if n > 0 then
			kinds[#kinds + 1] = Craft.entry
		end
	end
	return changed
end

-- Each kind's look (found on this continent, its nearest, how far a look got):
-- one plain table per kind, whichever buttons show it (All Buttons' icon,
-- the group's button, a row of the tray). slot.button: its All Buttons icon,
-- slot.groupButton: its group's button, once made. KIND[key]: every kind,
-- shown or not (the public calls take keys).
local slots, slotOf, KIND = {}, {}, {}
-- (2.1.50) A kind or group for some classes only (`classes`, by the class's token: the Stable Master's, hunters') is
-- left out for every other class, here at load (a character's class never changes): the bar, its menus and counts
-- never see it
do
	local ok, _, token = pcall(UnitClass, "player")
	token = ok and Plain(token) or nil
	local function ForClass(list)
		for i = #list, 1, -1 do
			local only = list[i].classes
			if only and not (type(token) == "string" and only[token]) then
				table.remove(list, i)
			end
		end
	end
	ForClass(KINDS)
	ForClass(GROUPS)
end
do
	for i, kind in ipairs(KINDS) do
		local s = { kind = kind }
		slots[i], slotOf[kind], KIND[kind.key] = s, s, kind
	end
	for _, kind in ipairs(STATIONS) do
		local s = { kind = kind }   -- (after KINDS': All Buttons' icons go by the first ones)
		slots[#slots + 1], slotOf[kind], KIND[kind.key] = s, s, kind
	end
	for _, kind in ipairs(HIDDEN) do
		KIND[kind.key] = kind
	end
	local errandOf = {}
	for _, e in ipairs(ERRANDS) do
		e.errand = true
		errandOf[e.key] = e
		-- (its letters as the candidates' filter, made once: EachCandidate)
		local letters = e.opts and e.opts.letters
		if letters then
			e.opts.filter = { pattern = "[" .. letters .. "]" }
		end
	end
	for _, group in ipairs(GROUPS) do
		group.kinds = group.addons and Addon.list or {}
		if group.craft then
			Craft.group = group
		end
		for _, key in ipairs(group.members) do
			-- (another class's kind is not in KIND: nothing added)
			group.kinds[#group.kinds + 1] = group.errands and errandOf[key] or KIND[key]
		end
		group.icon = group.icon or group.kinds[1].icon
	end
end

-- The player's side as the rows' side field has it: 1 Alliance, 2 Horde, 0 a
-- Neutral character (one who has not picked a faction yet, as on Zephras
-- Isle), who gets only the rows open to both (a row passes when its side is
-- 0 or this one: Route.SideOpen's rule, asked once per pass here). The one
-- shared helper, Route.PlayerSide (Modules/Route.lua, defined at its load,
-- the module on or off; the docks and flight points go by the same; a
-- faction that reads secret is Neutral there); no second copy of the rule
-- here: without an answer, the rows open to both.
local function PlayerSide()
	local R = MelloUI.Route
	local shared = R and R.PlayerSide
	if type(shared) == "function" then
		local ok, side = pcall(shared)
		if ok and (side == 1 or side == 2) then
			return side
		end
	end
	return 0
end

-- Lower-cased stems of the player's professions ("leat", "blac", "mini"...),
-- into `stems` (emptied first: one table kept and filled again). The list
-- ends at the first missing profession, as it always has. Each name's stem
-- is kept (the bar's looks read them, and two new strings a look were
-- garbage).
local stemOf = {}
local function ProfessionStems(stems)
	wipe(stems)
	if GetProfessions and GetProfessionInfo then
		local ok, a, b, c, d, e, f = pcall(GetProfessions)
		if ok then
			for i = 1, 6 do
				local index = select(i, a, b, c, d, e, f)
				if not index then
					break
				end
				local okI, name = pcall(GetProfessionInfo, index)
				if okI and type(name) == "string" and not IsSecret(name) then
					local stem = stemOf[name]
					if not stem then
						stem = name:lower():sub(1, 4)
						stemOf[name] = stem
					end
					stems[#stems + 1] = stem
				end
			end
		end
	end
	return stems
end

-- A subname in lower case, kept: every pass over the candidates reads each
-- trainer's, and a fresh string per row was garbage.
local lowerOf = {}
local function Lower(s)
	s = s or ""
	local l = lowerOf[s]
	if not l then
		l = s:lower()
		lowerOf[s] = l
	end
	return l
end

-- Professions a trainer can teach, recognised from the trainer's subname
-- ("Journeyman Blacksmith", "Herbalism Trainer", "Fisherman", ...).
local PROFESSIONS = {
	{ key = "alchemy",        label = "Alchemy",        match = { "alchem" } },
	{ key = "blacksmithing",  label = "Blacksmithing",  match = { "blacksmith", "armorsmith", "weaponsmith", "armor crafter", "weapon crafter" } },
	{ key = "enchanting",     label = "Enchanting",     match = { "enchant" } },
	{ key = "engineering",    label = "Engineering",    match = { "engineer" } },
	{ key = "herbalism",      label = "Herbalism",      match = { "herbal" } },
	{ key = "leatherworking", label = "Leatherworking", match = { "leather" } },
	{ key = "mining",         label = "Mining",         match = { "mining", "miner" } },
	{ key = "skinning",       label = "Skinning",       match = { "skinn" } },
	{ key = "tailoring",      label = "Tailoring",      match = { "tailor" } },
	{ key = "cooking",        label = "Cooking",        match = { "cook", "butcher" } },
	{ key = "fishing",        label = "Fishing",        match = { "fish" } },
	-- ("medic": Forever's first aid trainers, round 2's data)
	{ key = "firstaid",       label = "First Aid",      match = { "first aid", "physician", "trauma surgeon", "medic" } },
	{ key = "riding",         label = "Riding",         match = { "riding", "mechanostrider pilot" } },
	{ key = "weapons",        label = "Weapon Skills",  match = { "weapon master" } },
}
-- (by key, for M:GoTo's opts.profession; by the stem of its name, the stems
-- the player's professions give: a "Medic" teaches First Aid, "firs")
PROFESSIONS.byKey, PROFESSIONS.byStem = {}, {}
for _, prof in ipairs(PROFESSIONS) do
	PROFESSIONS.byKey[prof.key] = prof
	PROFESSIONS.byStem[prof.label:lower():sub(1, 4)] = prof
end

local function ProfessionOf(sub)
	sub = (sub or ""):lower()
	if sub == "" then
		return nil
	end
	for _, prof in ipairs(PROFESSIONS) do
		for _, stem in ipairs(prof.match) do
			if sub:find(stem, 1, true) then
				return prof
			end
		end
	end
	return nil
end

-- Names of the professions the character knows, lower case.
local function KnownProfessions()
	local known = {}
	if GetProfessions and GetProfessionInfo then
		local ok, a, b, c, d, e, f = pcall(GetProfessions)
		if ok then
			for _, index in ipairs({ a, b, c, d, e, f }) do
				if index then
					local okI, name = pcall(GetProfessionInfo, index)
					if okI and type(name) == "string" and not IsSecret(name) then
						known[name:lower()] = true
					end
				end
			end
		end
	end
	return known
end

-- What a trainer's subname is matched against, worked out once per pass
-- over the candidates (per row it cost a professions lookup and two tables):
-- the class trainer's "<class> trainer", a title's own ("pet trainer"), the
-- player's profession stems.
local passNeedle = nil
local passStems = {}
local needleOf = {}   -- class name -> "<class> trainer", made once

local function PreparePass(kind)
	passNeedle = nil
	if kind.trainer == "title" then
		passNeedle = kind.title
	elseif kind.trainer == "class" then
		local localizedClass, englishClass = UnitClass("player")
		local class = englishClass or localizedClass
		if type(class) == "string" and not IsSecret(class) then
			passNeedle = needleOf[class]
			if not passNeedle then
				passNeedle = class:lower() .. " trainer"
				needleOf[class] = passNeedle
			end
		end
	elseif kind.trainer == "profession" then
		ProfessionStems(passStems)
	end
end

local function TrainerMatches(kind, sub)
	sub = Lower(sub)
	if kind.trainer == "class" or kind.trainer == "title" then
		return passNeedle ~= nil and sub:find(passNeedle, 1, true) ~= nil
	end
	-- Profession trainer: one of the player's professions, else any trade one.
	if #passStems == 0 then
		return not sub:find(" trainer") or sub:find("journeyman") or sub:find("expert") or sub:find("artisan")
	end
	for _, stem in ipairs(passStems) do
		if sub:find(stem, 1, true) then
			return true
		end
		-- (a trainer named by another word for it: "Medic", "Fisherman")
		local prof = PROFESSIONS.byStem[stem]
		if prof then
			for _, word in ipairs(prof.match) do
				if sub:find(word, 1, true) then
					return true
				end
			end
		end
	end
	return false
end

-- Recorded services, kept with the Route module's learned paths.
local function Learned()
	local R = MelloUI.Route
	local store = R and R.Pins and R:Pins()
	if store then
		store.services = store.services or {}
		return store.services
	end
	local db = M.db
	if not db then
		return {}   -- (asked through the public calls before the module's settings were read)
	end
	db.learned = db.learned or {}
	return db.learned
end

local function Wanted(kind, profession, sub)
	if profession then
		return ProfessionOf(sub) == profession
	end
	return not kind.trainer or TrainerMatches(kind, sub)
end

-- Flight points the character may use: the Route module's answer, kept per
-- node (/melloperf, 2026-09-24: while the world map lists no flight points,
-- each answer walked every zone of the world map again, one walk per node on
-- every look at the flight masters). Forgotten when a flight master's map
-- opens (the Route module learns the known points a moment later); an answer
-- older than the Route module's own two minutes is asked again, one a pass,
-- and when it has changed, every one is.
--
-- Asked again only on the way to a route (GoTo), never by a look: the bar's
-- icons, the tooltip, the menu (/melloperf, the user's recording,
-- 2026-09-24: the bar's timer was slow once, 20 ms, and made 37 KB/s of
-- garbage). The flight icon's look every 15 s asked one old answer again,
-- and the Route module answers every question after refreshing its list of
-- the world map's flight points once that is two minutes old: a C_TaxiMap
-- list for every zone of both continents, each point with its own position
-- vector, 3.6 MB and 19 ms in one tick on a model of the client that gives
-- the recording's figures. That list decides nothing for a character who
-- has opened a flight master (its own points do), and the answers only
-- change at a flight master, whose map forgets them here, so a look loses
-- nothing by keeping the ones it has. Nor does the check at a flight
-- master's window (Remember): with no look asking again, the Route module's
-- list was always old by then, and every visit paid those 19 ms in the
-- window's event for answers forgotten half a second later.
local TAXI_KEEP = 120
local taxiOk, taxiAt = {}, {}   -- node ID -> usable, and when it was asked
local taxiRechecked = false     -- this pass has asked an old one again
local taxiForgot = 0            -- how often the answers were forgotten (a look notices)

local function ForgetTaxis()
	wipe(taxiOk)
	taxiForgot = taxiForgot + 1
end

-- Every flight point of the player's side not asked yet, asked at once when
-- one is: that first question had the Route module's list made (or found it
-- fresh), so the rest cost next to nothing. Asked one by one as the looks
-- came to them, the first look on another continent (after a boat) set the
-- list off again.
local function AskAllTaxis(R)
	local data = Data()
	if type(data) ~= "table" or type(data.taxiNodes) ~= "table" then
		return
	end
	local side, now = PlayerSide(), GetTime()
	for id, n in pairs(data.taxiNodes) do
		if taxiOk[id] == nil and (n[5] == 0 or n[5] == side) then
			taxiOk[id], taxiAt[id] = R:IsTaxiUsable(id) and true or false, now
		end
	end
end

-- ask: also when not asked yet (else nil for that one); keep: an old answer
-- as it is (a look, the check at a flight master's window)
local function TaxiOk(R, id, ask, keep)
	local ok = taxiOk[id]
	if ok == nil then
		if not ask then
			return nil
		end
	elseif keep or taxiRechecked or GetTime() - taxiAt[id] < TAXI_KEEP then
		return ok
	else
		taxiRechecked = true
	end
	local usable = R:IsTaxiUsable(id) and true or false
	if ok ~= nil and usable ~= ok then
		ForgetTaxis()
	end
	taxiOk[id], taxiAt[id] = usable, GetTime()
	if usable ~= ok then
		AskAllTaxis(R)   -- the first answer, or one that changed (the rest forgotten)
	end
	return usable
end

-- One pass over the candidates of a kind: visit(entry, name, sub, cont, wx,
-- wy, mapID, x, y) for each, the database's and the flight points' by
-- continent and world position, the learned ones by map and map position,
-- until visit returns true. The entries in `skip` (optional) are passed over
-- untested. profession (optional): only trainers teaching that profession.
-- lazy (a look, not a route): a flight point not asked about yet is visited
-- with its node ID last, for visit to ask once it has a distance (and that
-- asks them all, AskAllTaxis); an old answer is kept (see TaxiOk).
-- cur, stopAt (optional; the bar's looks): a pass that may stop part way.
-- Once debugprofilestop() is past stopAt after a visit, where it got to is
-- kept on cur (the service button) and true returned; the next pass with cur
-- goes on from there, in the same order. The database's rows and the flight
-- points can stop; the remembered ones, a handful that can change in
-- between, are gone through in one go.
-- keep (optional; not lazy): an old flight answer kept as it is, as a look
-- keeps it; one not asked yet is still asked.
-- filter (optional; the public calls, never the bar's looks): { pattern: a
-- vendor row's families must match it ("[df]"), skip: { [NPC name] = true }
-- shipped rows passed over (a learned inventory says otherwise), extra: a
-- list of candidates { name, sub, cont, wx, wy } or { name, sub, mapID, x,
-- y } visited after the remembered ones }. The side (Route's shared rule, 0
-- for a Neutral character) and the continent are the player's; 1,322 rows
-- since 0.14.0's vendors, each tested for its kind first.
-- (2.1.51; Nixxen: the route "selects the nearest 'general supplies' vendor ... Kreg only has the level 0 drink")
-- filter.atLeast { [family letter] = level } (Restock's: the best of it you carry): a vendor row counts only by a
-- family it sells at that level or above (its 9th field, the data's "d45f35"), or one asked for without a level; a
-- row with no levels is kept as before. LevelsOk(row, filter)
local LevelsOk
do
	local PAT = { d = "d(%d+)", f = "f(%d+)", a = "a(%d+)", b = "b(%d+)" }
	LevelsOk = function(row, filter)
		local least = filter and filter.atLeast
		local letters, levels = row[8], row[9]
		if not least or type(letters) ~= "string" or type(levels) ~= "string" then
			return true
		end
		local wanted = filter.letters or letters
		for i = 1, #wanted do
			local c = wanted:sub(i, i)
			if letters:find(c, 1, true) then
				local min = least[c]
				local lv = PAT[c] and tonumber(levels:match(PAT[c]))
				if not min or not lv or lv >= min then
					return true
				end
			end
		end
		return false
	end
end

local function EachCandidate(kind, profession, visit, skip, lazy, cur, stopAt, keep, filter)
	PreparePass(kind)   -- again on going on: another pass may have run since
	local phase, pos = 1, 0
	if cur and cur.scanPhase then
		phase, pos = cur.scanPhase, cur.scanPos
		cur.scanPhase = nil
	else
		taxiRechecked = false
	end
	local data = Data()
	local side = PlayerSide()
	local pattern, names = filter and filter.pattern, filter and filter.skip
	if phase == 1 then
		if kind.data and type(data) == "table" and type(data.services) == "table" then
			local rows = data.services
			local i = pos + 1
			local row = rows[i]
			while row ~= nil do
				if row[1] == kind.data and (row[4] == 0 or row[4] == side) and not (skip and skip[row])
					and not (names and names[row[2]]) and (not pattern or (type(row[8]) == "string" and row[8]:find(pattern)))
					and LevelsOk(row, filter) and Wanted(kind, profession, row[3]) then
					if visit(row, row[2], row[3], row[5], row[6], row[7]) then
						return false
					end
					if stopAt and debugprofilestop() > stopAt then
						cur.scanPhase, cur.scanPos = 1, i
						return true
					end
				end
				i = i + 1
				row = rows[i]
			end
		end
		pos = nil
	end
	if phase <= 2 and kind.taxi and type(data) == "table" and type(data.taxiNodes) == "table" then
		local R = Route()
		local nodes = data.taxiNodes
		local id, n = next(nodes, pos)
		while id ~= nil do
			if (n[5] == 0 or n[5] == side) and not (skip and skip[n]) then
				local usable = not R or TaxiOk(R, id, not lazy, lazy or keep)
				if usable ~= false then
					if visit(n, n[1], "", n[2], n[3], n[4], nil, nil, nil, usable == nil and id or nil) then
						return false
					end
					if stopAt and debugprofilestop() > stopAt then
						cur.scanPhase, cur.scanPos = 2, id
						return true
					end
				end
			end
			id, n = next(nodes, id)
		end
	end
	for _, l in pairs(Learned()) do
		if (l.kind == kind.key or (kind.data and l.kind == kind.data and Wanted(kind, profession, l.sub))) and not (skip and skip[l])
			and (not pattern or (type(l.sells) == "string" and l.sells:find(pattern)))
			and visit(l, l.name, l.sub or "", nil, nil, nil, l.mapID, l.x, l.y) then
			return false
		end
	end
	local extra = filter and filter.extra
	if type(extra) == "table" then
		for _, c in ipairs(extra) do
			if type(c) == "table" and not (skip and skip[c])
				and visit(c, c.name or "", c.sub or "", c.cont, c.wx, c.wy, c.mapID, c.x, c.y) then
				return false
			end
		end
	end
	return false
end

-- Candidates of a kind: { name, sub, cont/wx/wy or mapID/x/y }.
-- profession (optional): only trainers teaching that profession. keep
-- (optional): the flight answers kept however old (EachCandidate). filter
-- (optional): EachCandidate's.
local function Candidates(kind, profession, keep, filter)
	local out = {}
	EachCandidate(kind, profession, function(entry, name, sub, cont, wx, wy, mapID, x, y)
		if cont ~= nil then
			out[#out + 1] = { name = name, sub = sub, cont = cont, wx = wx, wy = wy, entry = entry }
		else
			out[#out + 1] = { name = name, sub = sub, mapID = mapID, x = x, y = y, entry = entry }
		end
	end, nil, false, nil, nil, keep, filter)
	return out
end

-- (0.17.0; the user, 2026-10-01, from Deathknell: "wouldnt it be logical
-- for him to first try to find the nearest innkeeper in my current zone?")
-- The nearest by road wins, but one in the player's own zone wins a near
-- tie: at most NEAR_TIE farther by road, or NEAR_FLOOR yards, whichever is
-- more (docs/plans/services-nearest-roads.md section 4: at the Undercity's
-- gate its own services, at Silverpine's border the Sepulcher). A
-- candidate's zone is read once per data row and kept (weak keys).
local Zone = { NEAR_TIE = 1.25, NEAR_FLOOR = 300, of = setmetatable({}, { __mode = "k" }) }

function Zone.Of(R, c)
	local key = c.entry
	local z = key and Zone.of[key]
	if z == nil then
		z = R:ZoneOf(c) or false
		if key then
			Zone.of[key] = z
		end
	end
	return z or nil
end

-- best (Cheapest's) or the cheapest in the player's zone within the tie
function Zone.Prefer(R, near, costs, best, bestCost)
	if not (best and bestCost and type(R.ZoneAt) == "function") then
		return best
	end
	local mine = R:ZoneAt(R:Where())
	if not mine or Zone.Of(R, near[best]) == mine then
		return best
	end
	local walk = tonumber(R.WALK) or 7
	local limit = math.max(bestCost * Zone.NEAR_TIE, bestCost + Zone.NEAR_FLOOR / walk)
	local pick, pickCost = best, nil
	for i = 1, #near do
		local cost = costs[i]
		if cost and cost <= limit and (not pickCost or cost < pickCost) and Zone.Of(R, near[i]) == mine then
			pick, pickCost = i, cost
		end
	end
	return pick
end
M.Zone = Zone   -- (read only: the tests)

-- The nearest few by straight line, with their distances (the player's
-- place read once for them all: Route's DistanceTo with sameFrame).
local function Nearest(kind, count, profession, filter)
	local R = Route()
	if not R then
		return {}
	end
	local list = {}
	for _, c in ipairs(Candidates(kind, profession, nil, filter)) do
		local d = R:DistanceTo(c, true)
		if d then
			c.distance = d
			list[#list + 1] = c
		end
	end
	table.sort(list, function(a, b) return a.distance < b.distance end)
	while #list > count do
		list[#list] = nil
	end
	return list
end

-- The bar's and the menu's look at a kind (/melloperf, 2026-09-24: the
-- bar's refresh took 17 ms and made 1.7 MB of garbage every 15 s; every
-- candidate of every kind got a table and a route distance, and each
-- distance asks the client for the player's position). An icon only says
-- whether one is known on this continent, and the first candidate with a
-- distance answers that; the nearest, with its distance, is looked for when
-- a tooltip or the menu shows it. Candidates found on another continent are
-- kept per continent and passed over: their answer cannot change while the
-- player is on it.
local WEAK_KEYS = { __mode = "k" }
local contOf = {}         -- the player's map -> the continent map above it
local elsewhereOn = {}    -- continent -> { [entry] = true }: candidates on another one
local probe = {}          -- the candidate handed to Route:DistanceTo, filled again each time
local scanR, scanSkip, scanFirst, scanMap, scanPlayerOk = nil, nil, false, nil, nil
local bestD, bestName, bestSub = nil, nil, nil

-- The player's continent and map; nil without a map. The continent is the
-- Route module's one answer (Route.ContinentOf, Modules/Route.lua: the
-- continent map above the player's map, else the highest map under the
-- world -- Zephras Isle, 2521, is its own), kept per map here (a map info
-- table per level on every look was garbage); the map itself while Route
-- gives none. What is kept per continent only needs a key the map fixes.
local function PlayerContinent()
	local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
	mapID = ok and Plain(mapID) or nil
	if not mapID then
		return nil
	end
	local cont = contOf[mapID]
	if cont then
		return cont, mapID
	end
	local R = MelloUI.Route
	local of = R and R.ContinentOf
	if type(of) == "function" then
		local okC, c = pcall(of, mapID)   -- (Route.ContinentOf(mapID): its function, not a method)
		cont = okC and type(c) == "number" and c or nil
	end
	cont = cont or mapID
	contOf[mapID] = cont
	return cont, mapID
end

-- Whether the player has a place on the map now (a point on the player's own
-- map has a distance): "none known" and "can't place you" told apart
local function Placed(R)
	local _, mapID = PlayerContinent()
	if not mapID then
		return false
	end
	probe.cont, probe.wx, probe.wy, probe.mapID, probe.x, probe.y = nil, nil, nil, mapID, 0.5, 0.5
	return R:DistanceTo(probe, true) ~= nil
end

-- (every distance of a pass is asked with sameFrame: the player's place read
-- once a frame, not once a candidate; Route's DistanceTo(c, sameFrame))
local function ScanVisit(entry, name, sub, cont, wx, wy, mapID, x, y, taxi)
	probe.cont, probe.wx, probe.wy, probe.mapID, probe.x, probe.y = cont, wx, wy, mapID, x, y
	local d, elsewhere = scanR:DistanceTo(probe, true)
	if d then
		scanPlayerOk = true
		-- a flight point not asked about yet: asked now it is on this continent
		if taxi and not TaxiOk(scanR, taxi, true) then
			return false
		end
		if not bestD or d < bestD then
			bestD, bestName, bestSub = d, name, sub
		end
		return scanFirst
	end
	if elsewhere then
		scanPlayerOk = true
		scanSkip[entry] = true
		return false
	end
	-- no distance, not elsewhere: this one's place is not known, or the
	-- player's is not (then none has a distance, and the pass ends); a point
	-- on the player's own map tells which
	if scanPlayerOk == nil then
		probe.cont, probe.wx, probe.wy, probe.mapID, probe.x, probe.y = nil, nil, nil, scanMap, 0.5, 0.5
		scanPlayerOk = scanR:DistanceTo(probe, true) ~= nil
	end
	return not scanPlayerOk
end

-- Distance to the nearest candidate of a kind with its name and subname
-- (first: to the first one found, which is enough for an icon); nil when
-- none has a distance. cur, stopAt: an icon's look (first) that may stop
-- part way (EachCandidate); then nil, nil, nil, true, and the next call with
-- cur goes on, where it stopped while the player is still on that map.
-- profession, filter (the public M:Nearest; never with cur): EachCandidate's.
local function ScanKind(kind, first, cur, stopAt, profession, filter)
	local R = Route()
	if not R then
		return nil
	end
	local cont, mapID = PlayerContinent()
	if not cont then
		return nil
	end
	local skip = elsewhereOn[cont]
	if not skip then
		skip = setmetatable({}, WEAK_KEYS)
		elsewhereOn[cont] = skip
	end
	local playerOk = nil
	if cur and cur.scanPhase then
		if cur.scanR == R and cur.scanMap == mapID then
			playerOk = cur.scanOk
		else
			cur.scanPhase = nil
		end
	end
	scanR, scanSkip, scanFirst, scanMap, scanPlayerOk = R, skip, first and true or false, mapID, playerOk
	bestD, bestName, bestSub = nil, nil, nil
	local stopped = EachCandidate(kind, profession, ScanVisit, scanSkip, true, cur, stopAt, nil, filter)
	if stopped then
		cur.scanR, cur.scanMap, cur.scanOk = R, mapID, scanPlayerOk
	end
	scanR, scanSkip = nil, nil
	if stopped then
		return nil, nil, nil, true
	end
	return bestD, bestName, bestSub
end

-- MelloUI's one on-screen notice (Core/Notice.lua), Route on or off
local function Notify(text, kind)
	MelloUI:Announce(text, kind)
end

local function CleanSub(sub)
	if type(sub) ~= "string" or sub == "" or sub:upper() == "NULL" then
		return ""
	end
	return sub
end

-- The public calls' options, read once per call (a click or a reminder's
-- moment, never a look): the profession (a PROFESSIONS key or entry) and the
-- candidates' filter (EachCandidate: letters -> a pattern of the restock
-- families "dfabr", skip, extra); nil where there is nothing to filter
local function Profession(opts)
	local p = opts and opts.profession
	if type(p) == "string" then
		return PROFESSIONS.byKey[p]
	end
	return type(p) == "table" and p.match and p or nil
end

-- (one filter table, filled per call: a filter is used only during the pass
-- that asked for it, so a reminder's check makes no table)
local Filter
do
	local scratch = {}
	Filter = function(opts)
		if type(opts) ~= "table" then
			return nil
		end
		if opts.filter then
			return opts.filter   -- (made before: an errand's)
		end
		local given = type(opts.letters) == "string"
		local letters = given and opts.letters:gsub("[^dfabr]", "") or ""
		local skip = type(opts.skip) == "table" and opts.skip or nil
		local extra = type(opts.extra) == "table" and opts.extra or nil
		if not given and not skip and not extra then
			return nil
		end
		-- (letters of no family match no row: "%z", a character no row's letters hold)
		scratch.pattern = letters ~= "" and ("[" .. letters .. "]") or (given and "%z" or nil)
		scratch.skip, scratch.extra = skip, extra
		-- (2.1.51) the least level of each family asked for (LevelsOk), and the families it is about
		scratch.atLeast = type(opts.atLeast) == "table" and opts.atLeast or nil
		scratch.letters = letters ~= "" and letters or nil
		return scratch
	end
end

-- A kind by its key (KINDS, STATIONS or HIDDEN), or the kind itself
local function KindOf(kind)
	if type(kind) == "string" then
		return KIND[kind]
	end
	return type(kind) == "table" and kind.key and KIND[kind.key] == kind and kind or nil
end

-- Route to the nearest one of a kind (by road among the nearest six by
-- straight line). opts (optional): profession, letters / skip / extra
-- (Filter), what (the notice's name for it: "vendor with food and drink"),
-- label (the route's name before the NPC's), fallback (a kind key routed to
-- when none is known: the innkeeper for restock goods). -> true (routed, or
-- once Route's roads are built), or false and why: "off" (the Route module
-- is off), "noplace" (the player has no place on this map: an instance, a
-- map the client does not place), "none" (none known on this continent)
local function GoTo(kind, opts)
	local R = Route()
	if not R then
		Notify(Tr("The Route module is off; enable it under /mello."), "fail")
		return false, "off"
	end
	local profession = Profession(opts)
	local what = (opts and type(opts.what) == "string" and opts.what) or (profession and F("trainer for %s", profession.label)) or Tr(kind.label)
	local near = Nearest(kind, 6, profession, Filter(opts))
	if #near == 0 then
		-- (Zephras Isle before 0.14.0 said "none known on this continent" when
		-- the player had no place there)
		if not Placed(R) then
			Notify(F("Can't place you on this map, so no route to the nearest %s.", what), "fail")
			return false, "noplace"
		end
		local fallback = opts and KIND[opts.fallback]
		if fallback and fallback ~= kind then
			return GoTo(fallback)
		end
		Notify(F("No %s known on this continent yet.", what), "fail")
		return false, "none"
	end
	local costs = {}
	local best, bestCost, later = R:Cheapest(near, costs)
	best = Zone.Prefer(R, near, costs, best, bestCost)
	if later and R.WhenReady then
		-- the first route of the session: Route's road graph is still being
		-- built (user, 2026-09-24: built on the first route, not at login), so
		-- the nearest is chosen once it is, by route as ever, not by straight
		-- line (a flight master across the river is not near)
		R:WhenReady(function() GoTo(kind, opts) end)
		return true
	end
	local c = near[best or 1]
	local icon = kind.icon and ("|T" .. kind.icon .. ":16:16|t ") or ""
	local name = (opts and type(opts.label) == "string" and opts.label) or (profession and profession.label) or kind.label
	local label = icon .. Tr("%s: %s"):format(Tr(name), c.name)
	local big = kind.icon and ("|T" .. kind.icon .. ":22:22|t  ") or ""
	local notice = F("Tracking nearest %s, closest one {dist} away", what)
	R:SetDestinationTo(c, label, true, big .. notice)
	return true
end

-- (2.1.128) the nearest one by road, found and handed over instead of routed to (Route's stops and detours):
-- done(candidate, label, seconds) once it is known, or done(nil, why) -- "off", "noplace", "none"; nothing said
local function Find(kind, opts, done)
	local R = Route()
	if not R then
		done(nil, "off")
		return
	end
	local profession = Profession(opts)
	local near = Nearest(kind, 6, profession, Filter(opts))
	if #near == 0 then
		local fallback = opts and KIND[opts.fallback]
		if fallback and fallback ~= kind and Placed(R) then
			Find(fallback, nil, done)
			return
		end
		done(nil, Placed(R) and "none" or "noplace")
		return
	end
	local costs = {}
	local best, bestCost, later = R:Cheapest(near, costs)
	best = Zone.Prefer(R, near, costs, best, bestCost)
	if later and R.WhenReady then
		R:WhenReady(function() Find(kind, opts, done) end)
		return
	end
	local c = near[best or 1]
	local icon = kind.icon and ("|T" .. kind.icon .. ":16:16|t ") or ""
	local name = (opts and type(opts.label) == "string" and opts.label) or (profession and profession.label) or kind.label
	done(c, icon .. Tr("%s: %s"):format(Tr(name), c.name), costs[best or 1])
end

-- The professions the profession trainer's pick offers: every one with a
-- known trainer, the character's own ones first -> that list, and the
-- character's own ones by lower-case name (KnownProfessions)
local function ProfessionChoices(kind)
	local known = KnownProfessions()
	local available = {}
	for _, prof in ipairs(PROFESSIONS) do
		if #Candidates(kind, prof) > 0 then
			available[#available + 1] = prof
		end
	end
	table.sort(available, function(a, b)
		local ka, kb = known[a.label:lower()] or false, known[b.label:lower()] or false
		if ka ~= kb then
			return ka
		end
		return a.label < b.label
	end)
	return available, known
end

local PickProfession   -- the pick as MelloUI's own list (the menu's, below)

-- The profession trainer button asks which profession: a menu of every
-- profession with a known trainer, the character's own ones first. In the
-- Gamepad UI (0.15.0) that is MelloUI's own list (PickProfession): the
-- game's menu opened from MelloUI code runs the Gamepad UI's frame manager
-- in MelloUI's run and blocks its bindings (the Gamepad UI freeze).
local function ProfessionMenu(owner, kind)
	if MelloUI.Safe.GamepadUI() then
		PickProfession(owner, kind)
		return
	end
	if not (MenuUtil and MenuUtil.CreateContextMenu) then
		GoTo(kind)
		return
	end
	local available, known = ProfessionChoices(kind)
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(Tr("Profession Trainer"))
		for _, prof in ipairs(available) do
			local text = Tr(prof.label)
			if known[prof.label:lower()] then
				text = MelloUI.Lang.F("%s (yours)", Tr(prof.label))
				text = "|cff40ff40" .. text .. "|r"
			end
			root:CreateButton(text, function() GoTo(kind, { profession = prof }) end)
		end
		if #available > 0 then
			root:CreateDivider()
		end
		root:CreateButton(Tr("Nearest of any"), function() GoTo(kind) end)
	end)
end

-- A service's own click (the bar's icon, a group of one, a row of a group's
-- tray): the profession trainer asks which profession, the rest route to the
-- nearest one
local function KindClick(owner, kind)
	if kind.trainer == "profession" then
		ProfessionMenu(owner, kind)
	else
		GoTo(kind)
	end
end

--------------------------------------------------------------------------------
-- Errands (the sixth group, 0.14.0): the reminders' errands (Core/
-- Reminders.lua, MelloUI.Reminders; Modules/Reminders.lua and Modules/
-- Restock.lua register them under the keys "restock", "mail", "repair" and
-- "trainer"). What is asked of the reminders, the one system: Rem:Label(key)
-- (nil: none registered), Rem:State(key) (up now), Rem:Text(key) (its line)
-- and Rem:Act(key, button) (what a click on it does: its way there). With no
-- reminder registered (the reminders off, their module off) an errand routes
-- to the nearest place that sees to it, and its row shows that one's distance.
--------------------------------------------------------------------------------

local Errand = {}

-- the errand's reminder: registered, and up now; nil when none is there
function Errand.Reminder(e)
	local Rem = MelloUI.Reminders
	if type(Rem) ~= "table" or type(Rem.Label) ~= "function" then
		return nil
	end
	local ok, label = pcall(Rem.Label, Rem, e.reminder)
	if not ok or label == nil then
		return nil
	end
	local active = false
	if type(Rem.State) == "function" then
		local okS, up = pcall(Rem.State, Rem, e.reminder)
		active = okS and up == true
	end
	return Rem, active, label
end

-- the reminder's own line, when it gives a plain one of its own (not its
-- name again, nor a secret)
function Errand.Line(Rem, e, label)
	if type(Rem.Text) ~= "function" then
		return nil
	end
	local ok, line = pcall(Rem.Text, Rem, e.reminder)
	if ok and type(line) == "string" and not IsSecret(line) and line ~= "" and line ~= label then
		return line
	end
	return nil
end

-- A click: the reminder's own action (Rem:Act, its way there), else the
-- nearest one
function Errand.Click(e)
	local Rem = Errand.Reminder(e)
	if Rem and type(Rem.Act) == "function" then
		local ok, err = pcall(Rem.Act, Rem, e.reminder, "LeftButton")
		if not ok then
			geterrorhandler()(err)
		end
		return
	end
	GoTo(KIND[e.service], e.opts)
end

local function StopRoute()
	local R = MelloUI.Route
	if R and R.Clear then
		R:Clear()
	end
	if C_Map.ClearUserWaypoint then
		pcall(C_Map.ClearUserWaypoint)
	end
end

--------------------------------------------------------------------------------
-- Learning
--------------------------------------------------------------------------------

local function Remember(kindKey, name, sub)
	if not name then
		return
	end
	local mapID, x, y = PlayerMapPoint()
	if not mapID then
		return
	end
	local key = kindKey .. "|" .. name .. "|" .. mapID
	local learned = Learned()
	if learned[key] then
		return
	end
	-- The database may already know this one: skip when a known candidate of
	-- the kind stands within 40 yards.
	local R = Route()
	local me = { mapID = mapID, x = x, y = y }
	if R then
		local here = R:DistanceTo(me) or 0
		for _, kind in ipairs(KINDS) do
			-- every kind of this data (the class trainer entry filters its
			-- candidates by class; a profession trainer is in the next one)
			if kind.key == kindKey or kind.data == kindKey then
				-- the flight answers as they are (TaxiOk): a flight master's
				-- map forgets them half a second later
				for _, c in ipairs(Candidates(kind, nil, true)) do
					if not c.mapID then
						local d = R:DistanceTo(c, true)   -- (the player's place read once)
						if d and math.abs(d - here) < 40 then
							return
						end
					end
				end
			end
		end
	end
	learned[key] = { kind = kindKey, name = name, sub = sub or "", mapID = mapID, x = x, y = y }
	local icon = ""
	local label = kindKey == "trainer" and "Trainer" or kindKey
	for _, kind in ipairs(KINDS) do
		if (kind.key == kindKey or (kind.data == kindKey and kindKey ~= "trainer")) and kind.icon then
			icon = "|T" .. kind.icon .. ":22:22|t  "
			label = kind.label
			break
		end
	end
	Notify(icon .. Tr("Remembered %s as a %s"):format(name, Tr(label)), "learn")
end

local eventFrame = CreateFrame("Frame")
Perf.SetScript(eventFrame, "OnEvent", function(_, event, a1, a2)
	if event == "ADDON_LOADED" or (event == "PLAYER_ENTERING_WORLD" and (a1 or a2)) then
		-- (1.2.4) an addon loaded, the login or a reload: its minimap button may be new (the AddOns group)
		if Addon.Wanted() then
			Addon.Soon()
		end
	elseif event == "SKILL_LINES_CHANGED" then
		Craft.Changed()
	elseif event == "MERCHANT_SHOW" then
		local ok, can = pcall(CanMerchantRepair)
		if ok and can then
			Remember("repair", NPCName(), NPCSubName())
		end
		-- a demon trainer the data lacks (warlocks only: the kind is theirs)
		if KIND.demontrainer then
			local sub = NPCSubName()
			if Lower(sub):find(KIND.demontrainer.title, 1, true) then
				Remember("trainer", NPCName(), sub)
			end
		end
	elseif event == "MAIL_SHOW" then
		Remember("mailbox", "Mailbox", "")
	elseif event == "GOSSIP_SHOW" then
		if C_GossipInfo and C_GossipInfo.GetOptions then
			local ok, options = pcall(C_GossipInfo.GetOptions)
			if ok and type(options) == "table" then
				for _, option in ipairs(options) do
					local text = Plain(option.name)
					if type(text) == "string" and text:lower():find("inn your home", 1, true) then
						Remember("innkeeper", NPCName(), NPCSubName())
						break
					end
				end
			end
		end
	elseif event == "TAXIMAP_OPENED" then
		Remember("flight", NPCName(), NPCSubName())
		-- the Route module learns the known flight points 0.2 s in
		C_Timer.After(0.5, ForgetTaxis)
	elseif event == "AUCTION_HOUSE_SHOW" then
		Remember("auction", NPCName(), NPCSubName())
	elseif event == "BANKFRAME_OPENED" then
		Remember("banker", NPCName(), NPCSubName())
	elseif event == "TRAINER_SHOW" then
		Remember("trainer", NPCName(), NPCSubName())
	elseif event == "BARBER_SHOP_OPEN" then
		Remember("barber", NPCName() or "Barber", NPCSubName())
	elseif event == "TRANSMOGRIFY_OPEN" then
		Remember("transmog", NPCName() or "Transmogrifier", NPCSubName())
	elseif event == "PET_STABLE_SHOW" then
		-- (2.1.50) a stable master the data lacks (hunters only: the kind is theirs)
		if KIND.stable then
			Remember("stable", NPCName(), NPCSubName())
		end
	end
end)

local EVENTS = { "MERCHANT_SHOW", "MAIL_SHOW", "GOSSIP_SHOW", "TAXIMAP_OPENED", "AUCTION_HOUSE_SHOW", "BANKFRAME_OPENED",
	"TRAINER_SHOW", "BARBER_SHOP_OPEN", "TRANSMOGRIFY_OPEN", "PET_STABLE_SHOW", "ADDON_LOADED", "PLAYER_ENTERING_WORLD",
	"SKILL_LINES_CHANGED" }

--------------------------------------------------------------------------------
-- AddOns (0.22.0; a player's request, 2026-10-10, "Minimap bar for addon icons": "Would be awesome to have a minimap
-- bar like "Services" but for addon icons. They currently just float on my minimap."; the user's pick A of
-- MelloUI-BuildData/output/addon_bar_sketch: a seventh group, AddOns, its tray listing them). While the group is
-- wanted (Services on, its bar with Groups, AddOns Group on) each button its addon shows is held under a hidden frame
-- of ours (a re-parent: the addon's own Show cannot bring it back on the map), and a row of the tray stands for it,
-- its icon and name. Wanted no more, each goes back to the parent it had (unless its addon has moved it since).
-- Nothing of an addon's own settings is written.
-- (1.2.4; the user, 2026-10-30: "users report that a lot of addons dont appear there, can you investigate and make
-- sure that every other addon that has that appears there?") Two kinds, each found by what the game tells, never by
-- an addon's name (0.22.0 took the first only; the game's Addon Compartment loads on retail only):
--  * LibDBIcon-1.0's buttons (its `objects`): the click (any button), the hover and its leaving are the addon's data
--    object's own (LibDataBroker's OnClick, OnTooltipShow or OnEnter, OnLeave: as the library's button calls them),
--    on the row.
--  * an addon's own button (CreateFrame or XML, on the game's MiniMapButtonTemplate or not): a frame on the Minimap,
--    MinimapBackdrop or MinimapCluster (or held by us) whose global name an addon made (issecurevariable: the game's
--    own buttons are secure and stay; MelloUI's stay), shown, not protected, clickable (OnClick or OnMouseUp), as big
--    as a minimap button and square (pins are smaller), neither the library's nor a pin of HereBeDragons-Pins-2.0.
--    Its row: its icon (its `icon`, <name>Icon, its normal texture, else its biggest picture that is not the
--    minimap ring's art), its addon's title; the click, the hover and its leaving are the button's own scripts, on
--    the button, the game's tooltip it shows moved beside the row. An unnamed frame is never taken (nothing tells an
--    addon's from the game's).
-- Looked at again (Addon.Soon): the library's callback, Show and Hide; an own button's Show, Hide or SetShown
-- (post-hooks on the addon's frame); an addon loaded; the login, and once 5 s after it (buttons made on a timer).
-- The bar is laid again only when the list changed (Addon.Changed).
--------------------------------------------------------------------------------

-- a library by its major name (LibDBIcon-1.0 when none given), nil when not loaded
function Addon.Lib(major)
	local LS = rawget(_G, "LibStub")
	if type(LS) ~= "table" then
		return nil
	end
	local ok, lib = pcall(LS.GetLibrary, LS, major or "LibDBIcon-1.0", true)
	return ok and type(lib) == "table" and lib or nil
end

-- the group wanted: Services on, its bar with Groups, AddOns Group on
function Addon.Wanted()
	local db = M.db
	return (M.isEnabled and db and db.showBar and db.buttonLayout ~= "all" and db.addonButtons ~= false) and true or false
end

function Addon.Holder()
	local h = Addon.holder
	if not h then
		h = CreateFrame("Frame", nil, UIParent)
		h:Hide()
		Addon.holder = h
	end
	return h
end

-- a button held (its parent, level and strata kept to give back)
function Addon.Take(button)
	local had = Addon.parent[button]
	if had then
		if Safe.Call(button, "GetParent") == had then
			button:SetParent(Addon.holder)   -- (its addon put it back on the map itself; never taken from another addon)
		end
		return
	end
	Addon.parent[button] = Safe.Call(button, "GetParent") or Minimap
	Addon.level[button] = Safe.Call(button, "GetFrameLevel")
	Addon.strata[button] = Safe.Call(button, "GetFrameStrata")
	button:SetParent(Addon.Holder())
end

-- a button given back to the parent it had, as it stood -- unless its addon has moved it out of our frame since
function Addon.Give(button)
	local parent, level, strata = Addon.parent[button], Addon.level[button], Addon.strata[button]
	Addon.parent[button], Addon.level[button], Addon.strata[button] = nil, nil, nil
	if Safe.Call(button, "GetParent") == Addon.holder then
		Addon.gaveBack = true   -- (2.1.117: onto the map's edge as it is now, Addon.Settle)
		pcall(button.SetParent, button, parent)
		if strata then
			pcall(button.SetFrameStrata, button, strata)
		end
		if level then
			pcall(button.SetFrameLevel, button, level)
		end
	end
end

-- every button taken given back
function Addon.GiveAll()
	for button in pairs(Addon.parent) do
		Addon.Give(button)
	end
end

-- the buttons' own changes looked at once on the next frame: a button made (the library's callback), shown or hidden
-- (its addon's switch), an addon loaded: the bar laid again when the list changed (Addon.Changed, set with the bar's
-- code below)
function Addon.Soon()
	if Addon.due then
		return
	end
	Addon.due = true
	C_Timer.After(0, function()
		Addon.due = false
		if Addon.Changed then
			Addon.Changed()
		end
		-- (2.1.117) a button made on a cropped map: onto the shown part's edge (the library and its addon read the canvas)
		Addon.Settle(Addon.Cropped())
	end)
end

-- (once per library table: a newer copy loaded later replaces its functions, the hooks then made again)
function Addon.Watch(lib)
	if Addon.watched ~= lib and lib.RegisterCallback then
		Addon.watched = lib
		pcall(lib.RegisterCallback, Addon, "LibDBIcon_IconCreated", Addon.Soon)
	end
	for _, method in ipairs({ "Show", "Hide" }) do
		local fn = lib[method]
		if type(fn) == "function" and Addon["hooked" .. method] ~= fn then
			Perf.hooksecurefunc(lib, method, Addon.Soon)
			Addon["hooked" .. method] = lib[method]
		end
	end
end

-- an own button shown or hidden by its addon (its Show, Hide, SetShown): looked at again only when that changes
-- whether it is held (an addon showing its button every frame costs nothing). (A pooled frame hooked while hidden
-- and later shown as a HereBeDragons pin -- its library shows its pins on every update -- is never looked at for it.)
Addon.Toggled = Perf.Shared("an addon's own minimap button shown or hidden", function(button)
	if Addon.Wanted() and (Safe.Call(button, "IsShown") and true or false) ~= (Addon.parent[button] ~= nil) then
		local pins = Addon.Lib("HereBeDragons-Pins-2.0")
		if pins and type(pins.minimapPins) == "table" and pins.minimapPins[button] then
			return
		end
		Addon.Soon()
	end
end, "hook")

-- (once per button: post-hooks on the addon's frame, never on one of the game's)
function Addon.Hook(button)
	if Addon.hooked[button] then
		return
	end
	Addon.hooked[button] = true
	for _, method in ipairs(Addon.SHOWS) do
		if type(button[method]) == "function" then
			Perf.hooksecurefunc(button, method, Addon.Toggled)
		end
	end
end

-- the addon that made a global name (issecurevariable's taint; "" when it names none), nil for the game's own (a
-- secure name) and for none
function Addon.Maker(name)
	local check = rawget(_G, "issecurevariable")
	if type(check) ~= "function" then
		return nil
	end
	local ok, secure, taint = pcall(check, name)
	if not ok or secure ~= false then
		return nil
	end
	return Safe.Text(taint) or ""
end

-- what an addon's own minimap button `f` is: its maker (Addon.Maker) when it is one by the rule above, else nil; a
-- frame of the right make that is hidden is watched (its Show), not listed
function Addon.Own(f, pins)
	local name = Safe.Text(Safe.Call(f, "GetName"))
	if not name or Addon.libs[f] or (pins and pins[f]) or Safe.Call(f, "IsForbidden") or Safe.Call(f, "IsProtected") then
		return nil
	end
	local maker = Addon.Maker(name)
	if not maker or maker:sub(1, 7) == "MelloUI" then
		return nil
	end
	if not (Safe.Call(f, "GetScript", "OnClick") or Safe.Call(f, "GetScript", "OnMouseUp")) then
		return nil
	end
	local scale = Num(Safe.Call(f, "GetScale")) or 1
	local w, h = Num(Safe.Call(f, "GetWidth")), Num(Safe.Call(f, "GetHeight"))
	if not (w and h) then
		return nil
	end
	w, h = w * scale, h * scale
	local big, small = math.max(w, h), math.min(w, h)
	if small < Addon.SIZE[1] or big > Addon.SIZE[2] or big - small > big * 0.25 then
		return nil
	end
	return maker
end

-- a texture's picture: its file (a file id or a path) or its atlas, nil when it shows none, the standard minimap
-- button art (the ring, its background, the highlight) or a secret
function Addon.Picture(tex)
	local atlas = Safe.Text(Safe.Call(tex, "GetAtlas"))
	if atlas and atlas ~= "" then
		return nil, atlas
	end
	local file = Safe.Call(tex, "GetTexture")
	if type(file) == "string" then
		local key = file:lower():gsub("/", "\\"):gsub("%.blp$", "")
		if file == "" or Addon.ART[key] then
			return nil
		end
		return file
	end
	if type(file) == "number" and not Addon.ART[file] then
		return file
	end
	return nil
end

-- the biggest of a button's own pictures (its regions after `button`, `limit`) that is not the standard art, the
-- highlight, nor bigger than the button (the ring is)
function Addon.Biggest(button, limit, best, area, region, ...)
	if region == nil then
		return best
	end
	if Safe.Call(region, "GetObjectType") == "Texture" and region ~= Safe.Call(button, "GetHighlightTexture") then
		local file, atlas = Addon.Picture(region)
		local w, h = Num(Safe.Call(region, "GetWidth")), Num(Safe.Call(region, "GetHeight"))
		if (file or atlas) and w and h and w <= limit and h <= limit and w * h > area then
			best, area = region, w * h
		end
	end
	return Addon.Biggest(button, limit, best, area, ...)
end

-- an own button's icon: the texture, its file, its atlas
function Addon.IconOf(button, name)
	for i = 1, 4 do
		local tex
		if i == 1 then
			tex = rawget(button, "icon") or rawget(button, "Icon")
		elseif i == 2 then
			tex = rawget(_G, name .. "Icon")
		elseif i == 3 then
			tex = Safe.Call(button, "GetNormalTexture")
		else
			local w, h = Num(Safe.Call(button, "GetWidth")) or 0, Num(Safe.Call(button, "GetHeight")) or 0
			tex = Addon.Biggest(button, math.max(w, h), nil, 0, button:GetRegions())
		end
		if type(tex) == "table" and Safe.Call(tex, "GetObjectType") == "Texture" then
			local file, atlas = Addon.Picture(tex)
			if file or atlas then
				return tex, file, atlas
			end
		end
	end
	return nil, Addon.ICON, nil
end

-- an addon's title from its TOC, its colour and picture codes taken out (its folder's name, else the button's)
function Addon.Title(addon, name)
	local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
	local title
	if addon ~= "" and type(get) == "function" then
		local ok, t = pcall(get, addon, "Title")
		title = ok and Safe.Text(t) or nil
	end
	if title then
		title = title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", ""):gsub("|T.-|t", "")
			:gsub("|A.-|a", "")
		title = strtrim(title)
	end
	if title and title ~= "" then
		return title
	end
	return addon ~= "" and addon or name
end

-- one of the minimap's frames' children (and ours) looked at: an addon's own shown button held and listed
function Addon.Consider(f, pins)
	local maker = Addon.Own(f, pins)
	if not maker then
		return
	end
	Addon.Hook(f)
	if not Safe.Call(f, "IsShown") then
		return   -- (hidden by its addon: not listed, given back by the caller)
	end
	local e = Addon.byButton[f]
	if not e then
		local name = f:GetName()
		e = { addon = true, own = true, name = name, label = Addon.Title(maker, name), button = f }
		Addon.byButton[f] = e
	end
	e.tex, e.icon, e.atlas = Addon.IconOf(f, e.name)
	local list = Addon.list
	list[#list + 1] = e
	Addon.keep[f] = true
	Addon.Take(f)
end

-- (a frame's children one by one, no table made)
function Addon.Walk(pins, f, ...)
	if f == nil then
		return
	end
	Addon.Consider(f, pins)
	return Addon.Walk(pins, ...)
end

local function ByLabel(a, b)
	return a.label < b.label
end

-- The tray's entries read again (Addon.list), each button its addon shows held, every other given back; the count
function Addon.Collect()
	local list = Addon.list
	for i = #list, 1, -1 do
		list[i] = nil
	end
	if not Addon.Wanted() then
		Addon.GiveAll()
		Addon.Settle()
		return 0
	end
	local keep, libs = Addon.keep, Addon.libs
	wipe(keep)
	wipe(libs)
	local lib = Addon.Lib()
	if lib then
		Addon.Watch(lib)
		for name, button in pairs(type(lib.objects) == "table" and lib.objects or {}) do
			local db = type(button) == "table" and button.db
			local hidden = type(db) == "table" and db.hide == true   -- (the player hid it in its addon's options)
			local obj = type(button) == "table" and button.dataObject
			if type(button) == "table" then
				libs[button] = true
			end
			if type(name) == "string" and button.GetParent and not hidden and type(obj) == "table" then
				local e = Addon.byName[name]
				if not e then
					e = { addon = true, name = name }
					Addon.byName[name] = e
				end
				local label = obj.label
				e.label = (type(label) == "string" and label ~= "" and not IsSecret(label)) and label or name
				local icon = obj.icon
				if not (type(icon) == "string" or type(icon) == "number") then
					icon = button.icon and button.icon:GetTexture()
				end
				e.icon, e.obj, e.button, e.tex = icon, obj, button, button.icon
				list[#list + 1] = e
				keep[button] = true
				Addon.Take(button)
			end
		end
	end
	-- an addon's own buttons: on the minimap's frames, and those we hold
	local pins = Addon.Lib("HereBeDragons-Pins-2.0")
	pins = pins and type(pins.minimapPins) == "table" and pins.minimapPins or nil
	for _, key in ipairs(Addon.ON) do
		local f = rawget(_G, key)
		if type(f) == "table" and f.GetChildren then
			Addon.Walk(pins, f:GetChildren())
		end
	end
	if Addon.holder then
		Addon.Walk(pins, Addon.holder:GetChildren())
	end
	for button in pairs(Addon.parent) do
		if not keep[button] then
			Addon.Give(button)
		end
	end
	Addon.Settle()
	table.sort(list, ByLabel)
	return #list
end

-- the list read again, true when it is the one the bar was laid with (the same entries in the same order)
function Addon.Same()
	local list, last = Addon.list, Addon.last
	for i = #last, 1, -1 do
		last[i] = nil
	end
	for i, e in ipairs(list) do
		last[i] = e
	end
	Addon.Collect()
	if #list ~= #last then
		return false
	end
	for i, e in ipairs(list) do
		if last[i] ~= e then
			return false
		end
	end
	return true
end

-- the group buttons that show (`all`: GroupButtons'): the AddOns one only with addon buttons to list, Dungeon Call's
-- only with its addon loaded
function Addon.Groups(all)
	local shown = Addon.shown
	for i = #shown, 1, -1 do
		shown[i] = nil
	end
	for _, b in ipairs(all) do
		if (not b.group.addons or #Addon.list > 0) and (not b.group.call or Call.There()) then
			shown[#shown + 1] = b
		else
			b:Hide()
		end
	end
	return shown
end

-- a row for an addon: its icon (as its button crops it), its name
function Addon.Fill(row, e)
	row.kind = e
	local tex = e.tex
	if e.atlas then
		row.icon:SetAtlas(e.atlas)
	elseif tex and tex.GetTexCoord and not MelloUI.Icons.Has(e.icon) then
		row.icon:SetTexture(e.icon)
		row.icon:SetTexCoord(tex:GetTexCoord())
	else
		Pic(row.icon, e.icon, ROUND_CROP)
	end
	row.label:SetText(Tr(e.label))
	row.where:SetText("")
	MelloUI.Look.Tint(row.label, "text")
	row.icon:SetDesaturated(false)
	row.icon:SetAlpha(1)
	row:Show()
end

-- an addon's own handler run on the row (an error in it reported as the game reports one, the tray going on; its
-- two arguments handed through a closure, as a plain Lua 5.1 xpcall passes none -- one per click or hover)
local function Run(fn, a, b)
	if type(fn) == "function" then
		xpcall(function()
			fn(a, b)
		end, geterrorhandler())
	end
end

-- a click on a row: the data object's OnClick on the row, or an own button's OnClick on the button (else its
-- OnMouseDown and OnMouseUp, as a click runs them)
function Addon.Click(e, row, mouse)
	if not e.own then
		Run(e.obj.OnClick, row, mouse)
		return
	end
	local b = e.button
	local click = Safe.Call(b, "GetScript", "OnClick")
	if click then
		Run(click, b, mouse)
	else
		Run(Safe.Call(b, "GetScript", "OnMouseDown"), b, mouse)
		Run(Safe.Call(b, "GetScript", "OnMouseUp"), b, mouse)
	end
end

-- its tooltip as its button shows it, by the row: true when it is the game's tooltip (placed off the tray's far side
-- by the caller). An own button's OnEnter runs on the button; the game's tooltip it owns is moved beside the row
-- (shown, as its button is hidden); one without an OnEnter gets its name
function Addon.Enter(e, row)
	local obj = e.obj
	if e.own then
		local b = e.button
		local enter = Safe.Call(b, "GetScript", "OnEnter")
		Run(enter, b)
		if Safe.Call(GameTooltip, "GetOwner") == b then
			GameTooltip:ClearAllPoints()
			GameTooltip:SetPoint("BOTTOMRIGHT", row, "TOPLEFT", 0, 0)
			GameTooltip:Show()
			return true
		end
		if enter then
			return false   -- (its own frame, or nothing: as on the minimap)
		end
		MelloUI.Widgets.ShowTooltip(row, e.label, nil, nil, "ANCHOR_LEFT")
		return true
	end
	if type(obj.OnTooltipShow) == "function" then
		GameTooltip:SetOwner(row, "ANCHOR_LEFT")
		Run(obj.OnTooltipShow, GameTooltip)
		GameTooltip:Show()
		return true
	end
	Run(obj.OnEnter, row)
	return false
end

function Addon.Leave(e, row)
	if e.own then
		Run(Safe.Call(e.button, "GetScript", "OnLeave"), e.button)
		return
	end
	Run(e.obj.OnLeave, row)
end

--------------------------------------------------------------------------------
-- AddOns on the map's edge (2.1.117; a player: MelloUI's minimap made the addons' minimap buttons "gone", and with the
-- AddOns Group off they stood inside the map, on one another). An addon lays its button for the map as it reads it
-- then: LibDBIcon-1.0 at the login, on the game's 198 wide round map, before MinimapPanel gives the map its Width,
-- Height and square shape -- so the buttons stood where the old edge was, 26 inside a 250 wide map, and nothing laid
-- them again. Now, while a button is on the map (the AddOns group not wanted, Services off, or one the group does not
-- take), it stays on the shown part's edge whenever MelloUI changes the map under it (MinimapPanel's size, crop and
-- shape, this file's giving back, a button made on a cropped map: M:AddonButtonsOnMap, Addon.Settle). Each button
-- keeps its angle round the map and its distance from the edge:
--  * LibDBIcon-1.0's at the angle its addon keeps (db.minimapPos) by the library's own rule (Addon.EdgePoint, its
--    updatePosition), round the shown part -- the library reads the square canvas, taller or wider than a map
--    cropped to Width x Height.
--  * an addon's own (Addon.Own's rule): its angle and its distance outside (or inside) the edge of the map it was
--    laid for, on the shown part's edge (Addon.Fit). The map it was laid for: the one we laid it on; for a place its
--    addon wrote (at the login, a drag, its own refresh, by a fixed radius or the map's size), of the map it reads
--    now and the game's own 198 wide round one, the edge it stands nearer (Addon.SeeOne). A button near the middle
--    is no edge button and stays.
-- Only a button whose one point is CENTER on the Minimap is moved (another addon's button bag, holding one
-- elsewhere, is left alone). Positions only, out of combat (MinimapPanel's size waits for the fight's end), written
-- only when they move; never an addon's settings, its parent, its show, nor the game's own buttons. /mmdump buttons
-- lists every one and where it stands.
--------------------------------------------------------------------------------

Addon.at = setmetatable({}, { __mode = "k" })   -- [own button] = { x, y, w, h, round }: its place and the map it fits
Addon.SLACK = 0.5                               -- UI units: a place read back as the one written
Addon.HOME = 198                                -- the game's own map, round: what a fixed radius is laid for
Addon.MIDDLE = 0.5                              -- nearer the middle than this share of the edge: no edge button

function Addon.Near(a, b)
	return a ~= nil and b ~= nil and math.abs(a - b) <= Addon.SLACK
end

-- the map's shape answer (GetMinimapShape, another addon's perhaps: guarded), "ROUND" without one
function Addon.Shape()
	local fn = rawget(_G, "GetMinimapShape")
	if type(fn) ~= "function" then
		return "ROUND"
	end
	local ok, shape = pcall(fn)
	return ok and Safe.Text(shape) or "ROUND"
end

-- the map as an addon reads it (the Minimap's own size: the square canvas) and its shown part (MinimapPanel's
-- Width x Height, the canvas cropped; the canvas itself without MinimapPanel)
function Addon.Maps()
	local cw, ch = Num(Safe.Call(Minimap, "GetWidth")), Num(Safe.Call(Minimap, "GetHeight"))
	local shown = MapFrame()
	local sw, sh = Num(Safe.Call(shown, "GetWidth")), Num(Safe.Call(shown, "GetHeight"))
	if not (sw and sh and sw > 0 and sh > 0) then
		sw, sh = cw, ch
	end
	return cw, ch, sw, sh
end

-- true while the shown part is not the whole canvas (MinimapPanel's Width and Height differ)
function Addon.Cropped()
	local cw, ch, sw, sh = Addon.Maps()
	return not (Addon.Near(cw, sw) and Addon.Near(ch, sh))
end

-- a button's one CENTER point on the Minimap's centre: its offsets, else nil (placed otherwise: left as it is)
function Addon.OnCentre(button)
	if Safe.Call(button, "GetNumPoints") ~= 1 then
		return nil
	end
	local p, rel, rp, x, y = Safe.Call(button, "GetPoint", 1)
	x, y = Num(x), Num(y)
	if p == "CENTER" and rp == "CENTER" and rel == Minimap and x and y then
		return x, y
	end
	return nil
end

-- (a frame's children, the addons' own buttons among them handed to fn; no table made)
function Addon.EachOwn(fn, pins, f, ...)
	if f == nil then
		return
	end
	if Addon.Own(f, pins) then
		fn(f)
	end
	return Addon.EachOwn(fn, pins, ...)
end

-- every addon's own minimap button on the minimap's frames or held by us (the AddOns group's rule, Addon.Own), and
-- the library's buttons marked so the rule passes them over; the library watched (a button it makes, shows or hides
-- looked at: Addon.Soon), the AddOns group wanted or not
function Addon.ForOwn(fn)
	local lib = Addon.Lib()
	if lib and type(lib.objects) == "table" then
		Addon.Watch(lib)
		for _, button in pairs(lib.objects) do
			if type(button) == "table" then
				Addon.libs[button] = true
			end
		end
	end
	local pins = Addon.Lib("HereBeDragons-Pins-2.0")
	pins = pins and type(pins.minimapPins) == "table" and pins.minimapPins or nil
	for _, key in ipairs(Addon.ON) do
		local f = rawget(_G, key)
		if type(f) == "table" and f.GetChildren then
			Addon.EachOwn(fn, pins, f:GetChildren())
		end
	end
	if Addon.holder then
		Addon.EachOwn(fn, pins, Addon.holder:GetChildren())
	end
end

-- how far the edge of a map w x h stands from its middle toward angle `a` (radians): its ellipse when round, its box
function Addon.EdgeAt(a, w, h, round)
	local c, s = math.abs(math.cos(a)), math.abs(math.sin(a))
	local hw, hh = w / 2, h / 2
	if round then
		return 1 / math.sqrt((c / hw) ^ 2 + (s / hh) ^ 2)
	end
	return math.min(c > 1e-6 and hw / c or math.huge, s > 1e-6 and hh / s or math.huge)
end

-- an own button's place as its addon wrote it (new, or not the one we laid): laid for the map it reads now (the
-- canvas, its shape answer) or for the game's own round one -- whichever edge it stands nearer; near the middle, no
-- edge button (`free`: never moved)
function Addon.SeeOne(button)
	local x, y = Addon.OnCentre(button)
	if not x then
		Addon.at[button] = nil
		return
	end
	local at = Addon.at[button]
	if at and Addon.Near(at.x, x) and Addon.Near(at.y, y) then
		return
	end
	at = at or {}
	local a, r = math.atan2(y, x), math.sqrt(x * x + y * y)
	local cw, ch, round = Addon.seeW, Addon.seeH, Addon.seeRound
	local now = r - Addon.EdgeAt(a, cw, ch, round)
	local home = r - Addon.EdgeAt(a, Addon.HOME, Addon.HOME, true)
	if math.abs(home) < math.abs(now) then
		cw, ch, round = Addon.HOME, Addon.HOME, true
	end
	at.x, at.y, at.w, at.h, at.round = x, y, cw, ch, round
	at.free = r < Addon.MIDDLE * Addon.EdgeAt(a, cw, ch, round)
	Addon.at[button] = at
end

function Addon.See()
	local cw, ch = Addon.Maps()
	if not (cw and ch and cw > 0 and ch > 0) then
		return
	end
	Addon.seeW, Addon.seeH, Addon.seeRound = cw, ch, Addon.Shape() == "ROUND"
	Addon.ForOwn(Addon.SeeOne)
end

-- (x, y) laid for a map w x h (round or not) moved to the same angle and the same distance from the edge of a map
-- w2 x h2 (round2)
function Addon.Fit(x, y, w, h, round, w2, h2, round2)
	local a, r = math.atan2(y, x), math.sqrt(x * x + y * y)
	local d = Addon.EdgeAt(a, w2, h2, round2) + (r - Addon.EdgeAt(a, w, h, round))
	return math.cos(a) * d, math.sin(a) * d
end

-- LibDBIcon-1.0's place for `angle` (degrees) round a map w x h (its updatePosition: round quadrants on the ellipse,
-- square ones clamped to the box, GetMinimapShape's quadrants)
Addon.QUADRANTS = {
	ROUND = { true, true, true, true }, SQUARE = { false, false, false, false },
	["CORNER-TOPLEFT"] = { false, false, false, true }, ["CORNER-TOPRIGHT"] = { false, false, true, false },
	["CORNER-BOTTOMLEFT"] = { false, true, false, false }, ["CORNER-BOTTOMRIGHT"] = { true, false, false, false },
	["SIDE-LEFT"] = { false, true, false, true }, ["SIDE-RIGHT"] = { true, false, true, false },
	["SIDE-TOP"] = { false, false, true, true }, ["SIDE-BOTTOM"] = { true, true, false, false },
	["TRICORNER-TOPLEFT"] = { false, true, true, true }, ["TRICORNER-TOPRIGHT"] = { true, false, true, true },
	["TRICORNER-BOTTOMLEFT"] = { true, true, false, true }, ["TRICORNER-BOTTOMRIGHT"] = { true, true, true, false },
}
function Addon.EdgePoint(angle, w, h, radius, shape)
	local a = math.rad(angle or 225)
	local x, y, q = math.cos(a), math.sin(a), 1
	if x < 0 then
		q = q + 1
	end
	if y > 0 then
		q = q + 2
	end
	local round = (Addon.QUADRANTS[shape] or Addon.QUADRANTS.ROUND)[q]
	local hw, hh = w / 2 + radius, h / 2 + radius
	if round then
		return x * hw, y * hh
	end
	local dw, dh = math.sqrt(2 * hw ^ 2) - 10, math.sqrt(2 * hh ^ 2) - 10
	return math.max(-hw, math.min(x * dw, hw)), math.max(-hh, math.min(y * dh, hh))
end

-- a button moved to (x, y) on the Minimap's centre, only when it is not there already
function Addon.PlaceAt(button, x, y)
	local ox, oy = Addon.OnCentre(button)
	if Addon.Near(ox, x) and Addon.Near(oy, y) then
		return false
	end
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x, y)
	return true
end

-- the library's buttons that stand on the map (one CENTER point on it), each at its angle round the shown part
function Addon.LayLibrary(sw, sh, shape)
	local lib = Addon.Lib()
	if not (lib and type(lib.objects) == "table") then
		return
	end
	local radius = Num(lib.radius) or 5
	for _, button in pairs(lib.objects) do
		if type(button) == "table" and Addon.OnCentre(button) then
			local db = type(button.db) == "table" and button.db or nil
			local x, y = Addon.EdgePoint(Num(db and db.minimapPos) or Num(button.minimapPos), sw, sh, radius, shape)
			pcall(Addon.PlaceAt, button, x, y)
		end
	end
end

-- an own button from the map it was laid for onto the shown part's edge
function Addon.LayOne(button)
	local at = Addon.at[button]
	local x, y = Addon.OnCentre(button)
	if not (at and x and Addon.Near(at.x, x) and Addon.Near(at.y, y)) or at.free then
		return   -- (not seen yet, placed otherwise or near the middle: left as it is)
	end
	local w, h, round = Addon.layW, Addon.layH, Addon.layRound
	if Addon.Near(at.w, w) and Addon.Near(at.h, h) and at.round == round then
		return
	end
	local nx, ny = Addon.Fit(at.x, at.y, at.w, at.h, at.round, w, h, round)
	if pcall(Addon.PlaceAt, button, nx, ny) then
		at.x, at.y, at.w, at.h, at.round = nx, ny, w, h, round
	end
end

function Addon.Lay()
	if InCombatLockdown() then
		MelloUI.Schedule:WhenOutOfCombat(Addon.Lay, "Services: the addons' minimap buttons on the map's edge")
		return
	end
	local cw, ch, sw, sh = Addon.Maps()
	if not (cw and ch and sw and sh and cw > 0 and ch > 0) then
		return
	end
	local shape = Addon.Shape()
	Addon.LayLibrary(sw, sh, shape)
	Addon.layW, Addon.layH, Addon.layRound = sw, sh, shape == "ROUND"
	Addon.ForOwn(Addon.LayOne)
end

-- buttons given back (Addon.Give) or `force`: each on the shown part's edge (seen first: one made since is laid for
-- the map as it is)
function Addon.Settle(force)
	if not (force or Addon.gaveBack) then
		return
	end
	Addon.gaveBack = false
	Addon.See()
	Addon.Lay()
end

-- The minimap's frame about to change ("see": each own button's place kept with the map it was laid for) or
-- changed ("lay": every button on the shown part's edge); MinimapPanel asks, Services on or off. Makes nothing.
function M:AddonButtonsOnMap(step)
	Addon.See()   -- ("lay": a button made since, laid for the map as it is)
	if step ~= "see" then
		Addon.Lay()
	end
end

-- /mmdump buttons: every addon's minimap button, where it stands and what it fits (MinimapPanel's dump)
function M:DumpAddonButtons(print)
	local cw, ch, sw, sh = Addon.Maps()
	print("== addon buttons  map %s x %s, shows %s x %s; AddOns group wanted %s", tostring(cw), tostring(ch),
		tostring(sw), tostring(sh), tostring(Addon.Wanted()))
	local function Where(button)
		if Addon.holder and Safe.Call(button, "GetParent") == Addon.holder then
			return "in the AddOns group"
		end
		if not Safe.Call(button, "IsShown") then
			return "hidden by its addon"
		end
		return Addon.OnCentre(button) and "on the map" or "placed by its addon (not on the map's centre)"
	end
	local lib = Addon.Lib()
	if lib and type(lib.objects) == "table" then
		for name, button in pairs(lib.objects) do
			local x, y = Addon.OnCentre(button)
			print("  LibDBIcon %s: %s at %s, %s", tostring(name), Where(button), tostring(x and math.floor(x + 0.5)),
				tostring(y and math.floor(y + 0.5)))
		end
	end
	Addon.ForOwn(function(button)
		local at, x, y = Addon.at[button], Addon.OnCentre(button)
		print("  own %s (%s): %s at %s, %s; fits %s", tostring(button:GetName()),
			tostring(Addon.Maker(button:GetName())), Where(button), tostring(x and math.floor(x + 0.5)),
			tostring(y and math.floor(y + 0.5)), at and (at.free and "near the middle, left as it is"
			or (math.floor(at.w + 0.5) .. " x " .. math.floor(at.h + 0.5) .. (at.round and " round" or ""))) or "not seen")
	end)
end

--------------------------------------------------------------------------------
-- Menu: the list of the nearest services and a group's tray (layout E, user,
-- 2026-09-25), ONE frame, built on its first open and reused. The minimap
-- button and /services show every service ("Nearest ...", with the Stop route
-- button); a group button of the bar (Button Layout: Groups) shows its
-- members as a tray beside the minimap column, toward the screen's centre,
-- its middle on the row's. A row: the service's icon, its name and the
-- nearest one's distance (the list adds that one's name), grey while none is
-- known on this continent; the distances are the bar's own looks (FindNearest,
-- a look kept 5 s), no scan of their own. A click routes there (a tray's
-- profession trainer row asks which profession, as the bar's icon did; in
-- the Gamepad UI that pick is this menu too, as a tray: Pick, below).
-- Escape, a press elsewhere, the same group again or the list's button closes
-- it; another group's button switches it. Colours are palette keys (repainted
-- on 'palette'), the text in Font Style, the sounds Core's, and the fade-in
-- lands at once under Reduce Motion.
--------------------------------------------------------------------------------

local menu = nil
local bar = nil            -- the bar under the minimap (below)
local FindNearest          -- a kind's nearest, with its distance (below)
local ROW_HEIGHT = 24
local MENU_WIDTH = 340     -- the list of every service
local TRAY_WIDTH = 250     -- a group's tray
local MENU_ICON = 20
local TITLE_SIZE = 15
local NEAREST_KEEP = 5     -- s: a kind's nearest looked for again after this
local TRAY_GAP = 10        -- UI units between the tray and the minimap column
local MENU_FADE = 0.12
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local MENU_BACKDROP = {
	bgFile = "Interface/Tooltips/UI-Tooltip-Background",
	edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
	tile = true, tileSize = 16, edgeSize = 16,
	insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local KitOn, SetKitBox   -- the kit look (below)

-- The trays' drawer (0.22.1; the user, 2026-10-14: "build all 5" to BuildData/output/animation_previews_2, 5. Trays):
-- a group's tray slides out from the minimap column's side like a drawer -- shown from its edge by the column outward
-- (the menu's holder clips it while it moves), its box a little behind that edge, its rows one after another -- and
-- back in as it closes (a press elsewhere, its button again; a row's click, Stop route and the UI hiding close it at
-- once). The holder is the menu's parent from the first open: UIParent's size, clipping nothing, but while a tray
-- moves. The list under the minimap button fades in as before. Not under Reduce Motion or with the option off.
local Tray = { OUT = 0.22, IN = 0.16, LAG = 0.35, PAD = 24, ROW_AT = 0.08, ROW_STEP = 0.05, ROW_FADE = 0.14, job = {} }

function Tray.On()
	return M.db ~= nil and M.db.trayDrawer ~= false and not MelloUI.Anim.reduceMotion
end

-- the menu's parent (made with the menu)
function Tray.Holder()
	local h = Tray.holder
	if not h then
		h = CreateFrame("Frame", nil, UIParent)
		h:SetFrameStrata("DIALOG")
		h:SetAllPoints(UIParent)
		Tray.holder = h
	end
	return h
end

-- the tray's place as PlaceTray left it (its one point, beside the bar): true when read
function Tray.Read(job)
	local ok, p, rel, rp, x, y = pcall(menu.GetPoint, menu, 1)
	x, y = ok and Num(x) or nil, ok and Num(y) or nil
	local w, h = Num(menu:GetWidth()), Num(menu:GetHeight())
	if not (x and y and w and h and (p == "RIGHT" or p == "LEFT")) then
		return false
	end
	job.p, job.rel, job.rp, job.x, job.y, job.w, job.h = p, rel, rp, x, y, w, h
	job.side = p == "RIGHT" and 1 or -1   -- (the column on its right: the box comes from the right)
	job.holder, job.content, job.pad, job.lag = Tray.holder, menu, Tray.PAD, Tray.LAG
	return true
end

-- the drawer `e` out (0: in, 1: out): the holder's clip from the tray's edge by the column, the box LAG of its
-- width behind (0.23.0: the one drawer, Anim:DrawerLay)
function Tray.Lay(job, e)
	MelloUI.Anim:DrawerLay(job, e)
end

function Tray.Step(job, u)
	local t = u * job.total
	if job.closing then
		local q = math.min(1, t / Tray.IN)
		Tray.Lay(job, 1 - q * q * (3 - 2 * q))
		return
	end
	local q = 1 - math.min(1, t / Tray.OUT)
	Tray.Lay(job, 1 - q * q * q)
	for i = 1, job.rows do
		local a = (t - Tray.ROW_AT - (i - 1) * Tray.ROW_STEP) / Tray.ROW_FADE
		menu.rows[i]:SetAlpha(a < 0 and 0 or a > 1 and 1 or a)
	end
end

-- the holder back to clipping nothing, the tray at its place, its rows whole
function Tray.Rest()
	if not Tray.holder then
		return
	end
	local job = Tray.job
	job.holder, job.content = Tray.holder, menu
	MelloUI.Anim:DrawerRest(job)
	for i = 1, job.rows or 0 do
		menu.rows[i]:SetAlpha(1)
	end
	job.p, job.rows, job.closing = nil, nil, nil
	menu.closing, Tray.moving = nil, nil
end

-- a drawer under way ended where it is (nothing to do while none moves: every hide of the menu asks)
function Tray.Stop()
	if not Tray.moving then
		return
	end
	MelloUI.Anim:Stop(Tray.job, "drive")
	Tray.Rest()
end

-- a group's tray placed (PlaceTray) and filled: shown, sliding out
function Tray.Out()
	Tray.Stop()
	local A = MelloUI.Anim
	A:Stop(menu, "alpha")
	menu:SetAlpha(1)
	menu:Show()
	local job = Tray.job
	if not Tray.Read(job) then
		return
	end
	job.closing = false
	job.rows = math.min(#menu.rows, #(menu.group and menu.group.kinds or KINDS))
	job.total = math.max(Tray.OUT, Tray.ROW_AT + (job.rows - 1) * Tray.ROW_STEP + Tray.ROW_FADE)
	Tray.moving = true
	Tray.holder:SetClipsChildren(true)
	Tray.Step(job, 0)
	A:Drive(job, Tray.Step, job.total, "linear", Tray.Rest)
end

function Tray.Closed()
	Tray.Rest()
	menu:Hide()
end

-- the menu closed by the player: a tray slides in first; the list (or the option off) at once
function Tray.Close(m)
	if m.closing then
		return
	end
	if not (m.group and m:IsShown() and Tray.On() and Tray.holder) then
		m:Hide()
		return
	end
	Tray.Stop()
	local job = Tray.job
	if not Tray.Read(job) then
		m:Hide()
		return
	end
	job.closing, job.rows, job.total = true, 0, Tray.IN
	m.closing, Tray.moving = true, true
	Tray.holder:SetClipsChildren(true)
	MelloUI.Anim:Drive(job, Tray.Step, Tray.IN, "linear", Tray.Closed)
end
M.Tray = Tray   -- (the tests)

-- The profession trainer's pick in the Gamepad UI (0.15.0; ProfessionMenu):
-- the menu as a tray of its own, beside the bar as a group's, titled
-- Profession Trainer. A row per profession with a known trainer, the
-- character's own ones first and marked "yours", then Nearest of any; a
-- row's click routes as the game's menu's entries do. Its entries are kept
-- and filled again on each open, and the menu makes the rows it needs past
-- its first ten then.
local Pick = { group = { key = "pick", label = "Profession Trainer", kinds = {} }, entries = {},
	HINT = "Click to route to its nearest trainer by road.",
	HINT_ANY = "Click to route to the nearest profession trainer by road." }

-- a palette key's colour role for a menu string (MelloUI.Look's Tint): the
-- palette's key painted
local TINT = { text = "text", selectedTrim = "gold", mutedText = "muted" }
local function Tint(fs, key)
	MelloUI.Look.Tint(fs, TINT[key] or "text")
end

-- the pointer over a frame; a secret answer counts as not over
local function Over(frame, ...)
	local over = frame:IsMouseOver(...)
	return not IsSecret(over) and over and true or false
end


-- the menu's box: the kit's L1 box while the painted minimap is on (SV1, as
-- the bar), else the tooltip's backdrop in the palette's inner panel and trim
-- (MelloUI.Look)
local function MenuBox(kit)
	if not menu or SetKitBox(menu, kit) or not menu.SetBackdrop then
		return
	end
	menu:SetBackdrop(MENU_BACKDROP)
	MelloUI.Look.Paint(menu, "innerPanel", "backdrop", 0.95)
	MelloUI.Look.Paint(menu, "trim", "border", 1)
end

-- A kind's nearest distance as shown (with the nearest one's name: the
-- list's), the string made again only when the distance or the name changed
local function DistanceText(s, named)
	local c = s.nearest
	local language = Language()
	if s.textD ~= c.distance or s.textName ~= c.name or s.textLang ~= language then
		s.textD, s.textName, s.textLang = c.distance, c.name, language
		s.yards, s.named, s.tip = Yards(c.distance), nil, nil
	end
	if named then
		s.named = s.named or (c.name .. "  " .. s.yards)
		return s.named
	end
	return s.yards
end

-- a row's tooltip line for a kind's nearest, made again only when it changed
local function NearestLine(s)
	local c = s.nearest
	local yards = DistanceText(s)   -- drops s.tip when the nearest changed
	local language = Language()
	if not s.tip or s.tipSub ~= c.sub or s.tipLang ~= language then
		local sub = CleanSub(c.sub)
		s.tipSub, s.tipLang = c.sub, language
		s.tip = F("Nearest: %s%s, %s", c.name, sub ~= "" and (" (" .. sub .. ")") or "", yards)
	end
	return s.tip
end

-- An errand's row and tooltip line: its reminder's own line (in the gold
-- while the reminder is up, muted while not), else the nearest place that
-- sees to it (the bar's look, kept NEAREST_KEEP s; the restock vendors,
-- which the bar never looks at, looked for now), else the one its click
-- falls back to ("Innkeeper 120 yd": the row never says none while a click
-- goes somewhere) -> text, palette key. The strings are made again only
-- when they changed.
function Errand.Status(e)
	local Rem, active, label = Errand.Reminder(e)
	local line = Rem and Errand.Line(Rem, e, label)
	if line then
		return line, active and "selectedTrim" or "mutedText"
	end
	if not Route() then
		return "Route module off", "mutedText"
	end
	local kind = KIND[e.service]
	local s = slotOf[kind]
	if s then
		if not s.nearestAt or GetTime() - s.nearestAt > NEAREST_KEEP then
			FindNearest(s)
		end
		if s.nearest then
			return DistanceText(s), "selectedTrim"
		end
	else
		local d = ScanKind(kind, false, nil, nil, nil, e.opts and e.opts.filter)
		if d then
			local language = Language()
			if e.yardsD ~= d or e.yardsLang ~= language then
				e.yardsD, e.yards, e.yardsLang = d, Yards(d), language
			end
			return e.yards, "selectedTrim"
		end
	end
	-- none of those: where its click goes instead (GoTo's fallback, the
	-- innkeeper for restock goods), named, from that kind's kept look
	local fb = e.opts and KIND[e.opts.fallback]
	local fs = fb and slotOf[fb]
	if fs then
		if not fs.nearestAt or GetTime() - fs.nearestAt > NEAREST_KEEP then
			FindNearest(fs)
		end
		if fs.nearest then
			local yards = DistanceText(fs)
			return Tr(fb.label) .. " " .. yards, "selectedTrim"
		end
	end
	return "none known here", "mutedText"
end

Errand.HINT = "Click to route there by road."

-- The Crafting row and tooltip line: the nearest of its stations, named ("Forge 40 yd") -> text, palette key
Craft.HINT = "Click for the crafting stations your professions need, with distances."
function Craft.Status()
	if not Route() then
		return "Route module off", "mutedText"
	end
	local best
	for _, kind in ipairs(Craft.list) do
		local s = slotOf[kind]
		if not s.nearestAt or GetTime() - s.nearestAt > NEAREST_KEEP then
			FindNearest(s)
		end
		if s.nearest and (not best or s.nearest.distance < best.nearest.distance) then
			best = s
		end
	end
	if best then
		return Tr(best.kind.label) .. " " .. DistanceText(best), "selectedTrim"
	end
	return "none known here", "mutedText"
end

local OpenMenu   -- (below)

-- the shared handlers of the menu's rows and the menu itself (one function
-- each, not one per row)
local function RowClick(row, mouse)
	local kind, tray, owner = row.kind, menu.group ~= nil, menu.owner
	-- (0.22.0) an addon's row: its own click (any button; its menu may hang from the row), then the tray closed
	if kind and kind.addon then
		Addon.Click(kind, row, mouse)
		menu.quiet = true
		menu:Hide()
		return
	end
	if mouse and mouse ~= "LeftButton" then
		return   -- (the rows take every button for the addons' rows: the others answer the left one)
	end
	menu.quiet = true   -- the route's notice has its own chime
	menu:Hide()
	if kind.errand then
		Errand.Click(kind)
	elseif kind.opens then
		OpenMenu(kind.opens, owner)
	elseif kind.choice then
		GoTo(kind.kind, kind.prof and kind.opts or nil)   -- (the pick's row)
	elseif tray then
		KindClick(owner or row, kind)
	else
		GoTo(kind)
	end
end

local function RowEnter(row)
	local kind = row.kind
	if kind and kind.addon then
		if not Addon.Enter(kind, row) then
			return   -- (its own frame, not the game's tooltip: where it shows is the addon's)
		end
	elseif kind and kind.errand then
		MelloUI.Widgets.ShowTooltip(row, kind.label, Errand.HINT, (Errand.Status(kind)))
	elseif kind and kind.opens then
		MelloUI.Widgets.ShowTooltip(row, kind.label, Craft.HINT, (Craft.Status()))
	elseif kind and kind.choice then
		MelloUI.Widgets.ShowTooltip(row, kind.label, kind.prof and Pick.HINT or Pick.HINT_ANY)
	else
		local s = kind and slotOf[kind]
		if not s then
			return
		end
		local line
		if s.nearest then
			line = NearestLine(s)
		elseif Route() then
			line = "None known on this continent yet; it is remembered the first time you use one."
		else
			line = "The Route module is off."
		end
		local body = (menu.group and kind.trainer == "profession") and "Click to pick a profession and route to its nearest trainer."
			or "Click to route there by road."
		MelloUI.Widgets.ShowTooltip(row, kind.label, body, line)
	end
	if menu.group and menu.leftOfColumn then
		-- off the tray's far side, not over the minimap column
		GameTooltip:ClearAllPoints()
		GameTooltip:SetPoint("BOTTOMRIGHT", row, "TOPLEFT", 0, 0)
	end
end

-- (0.22.0) leaving a row: an addon's own leave, then the tooltip hidden
local RowLeave = Perf.Shared("OnLeave on a Services tray row", function(row)
	local kind = row.kind
	if kind and kind.addon then
		Addon.Leave(kind, row)
	end
	GameTooltip:Hide()
end, "script")

local function StopClick()
	menu.quiet = true
	menu:Hide()
	StopRoute()
end

-- a press elsewhere: not on the menu (or just round it), the list's minimap
-- button, or -- a group's tray -- the bar (its buttons open, close and
-- switch the tray themselves)
local function Away(self)
	if Over(self, 20, -20, -20, 20) or (M.button and Over(M.button)) then
		return false
	end
	return not (self.group and bar and Over(bar))
end

local MenuPress = function(self, _, button)
	if (button == "LeftButton" or button == "RightButton") and Away(self) then
		Tray.Close(self)   -- (0.22.1: a tray slides in)
	end
end

local MenuShown = function(self)
	self:RegisterEvent("GLOBAL_MOUSE_DOWN")
end

-- Closed: the press listener off, the group button let go, the close sound
-- (none after a row's click, Stop route or the UI hiding: `quiet`). Once per
-- open: the menu's OnHide runs it, and the bar's hiding too (a menu hidden
-- while the UI already was gets no OnHide of its own).
local function MenuClosed(self)
	if not self.open then
		self.quiet = nil
		return
	end
	self.open = nil
	self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
	MelloUI.Anim:Land(self, "alpha")
	local owner = self.owner
	if self.group and owner and owner.UnlockHighlight then
		owner:UnlockHighlight()
	end
	self.group, self.owner = nil, nil
	if self.quiet then
		self.quiet = nil
	else
		MelloUI:PlayUISound("menu_close")
	end
end

local MenuHidden = function(self)
	Tray.Stop()   -- (0.22.1: a drawer under way ends: the holder clips nothing again)
	if self:IsShown() then
		-- hidden with the UI (Alt+Z, a cinematic, a pet battle): closed for
		-- real, quietly, so it does not come back without its group
		self.quiet = true
		self:Hide()
	end
	MenuClosed(self)
end

-- A client without GLOBAL_MOUSE_DOWN: the mouse buttons looked at every
-- frame while the menu is open
local MenuWatch = function(self)
	if Away(self) then
		local down = IsMouseButtonDown and (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton"))
		if down then
			self:Hide()
		end
	end
end

local function MenuRow(i)
	local W = MelloUI.Widgets
	local row = CreateFrame("Button", nil, menu)
	row:SetHeight(ROW_HEIGHT)
	row:SetPoint("TOPLEFT", 8, -30 - (i - 1) * ROW_HEIGHT)
	row:SetPoint("RIGHT", -8, 0)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(MENU_ICON, MENU_ICON)
	row.icon:SetPoint("LEFT", 4, 0)
	local mask = row:CreateMaskTexture()
	mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(row.icon)
	row.icon:AddMaskTexture(mask)
	row.label = row:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlight")
	row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
	MelloUI.Look.Text(row.label, "text")
	row.where = row:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlight")
	row.where:SetPoint("RIGHT", -6, 0)
	row.where:SetPoint("LEFT", row.label, "RIGHT", 8, 0)
	row.where:SetJustifyH("RIGHT")
	row.where:SetWordWrap(false)
	MelloUI.Look.Text(row.where, "text")
	row:RegisterForClicks("AnyUp")   -- (0.22.0: an addon's row answers every button; the others the left one)
	Perf.SetScript(row, "OnClick", RowClick)
	Perf.SetScript(row, "OnEnter", RowEnter)
	Perf.SetScript(row, "OnLeave", RowLeave)
	W.RowPlate(row)   -- the palette's hover wash (the scripts are set first)
	return row
end

local function CreateMenu()
	if menu then
		return menu
	end
	local W = MelloUI.Widgets
	menu = CreateFrame("Frame", "MelloUIServicesMenu", Tray.Holder(), "BackdropTemplate")   -- (0.22.1: the drawer's clip)
	menu:SetFrameStrata("DIALOG")
	menu:SetClampedToScreen(true)
	menu:SetWidth(MENU_WIDTH)
	menu.title = menu:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
	menu.title:SetPoint("TOPLEFT", 12, -10)
	MelloUI.Look.Text(menu.title, "gold", TITLE_SIZE, { font = "fontTitle", object = "GameFontNormal" })
	menu.rows = {}
	for i = 1, #KINDS do
		menu.rows[i] = MenuRow(i)
	end
	-- the own window's controls are the widget set's (WINDOW-RULES 6): Stop
	-- route a flat button, the hint in the rows' hint look (small text in
	-- `text`: muted text is only for large labels, the palette's rule)
	menu.stop = W.Button(menu, "Stop route", 110, nil, { height = 20, onClick = StopClick })
	menu.stop:SetPoint("TOPLEFT", 12, -34 - #KINDS * ROW_HEIGHT)
	menu.hint = menu:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
	menu.hint:SetPoint("LEFT", menu.stop, "RIGHT", 8, 0)
	menu.hint:SetPoint("RIGHT", -12, 0)
	menu.hint:SetJustifyH("LEFT")
	menu.hint:SetText(Tr("nearest by road"))
	MelloUI.Look.Text(menu.hint, "note", nil, { object = "GameFontHighlightSmall" })
	menu:SetHeight(30 + #KINDS * ROW_HEIGHT + 34)
	menu:Hide()
	-- Close on a press elsewhere, listened for only while the menu is open.
	-- The scripts are set before the kit's box hooks the frame (SetScript
	-- drops hooks).
	Perf.SetScript(menu, "OnHide", MenuHidden)
	local okEvent, registered = pcall(menu.RegisterEvent, menu, "GLOBAL_MOUSE_DOWN")
	if okEvent and registered ~= false then
		menu:UnregisterEvent("GLOBAL_MOUSE_DOWN")
		Perf.SetScript(menu, "OnEvent", MenuPress)
		Perf.SetScript(menu, "OnShow", MenuShown)
	else
		Perf.SetScript(menu, "OnUpdate", MenuWatch)
	end
	MenuBox(KitOn())
	tinsert(UISpecialFrames, "MelloUIServicesMenu")   -- Escape closes it
	return menu
end

-- A row for a kind: its icon, name and the nearest one's distance (the list
-- adds that one's name), grey while none is known on this continent
local function FillRow(row, kind, tray)
	row.kind = kind
	Pic(row.icon, kind.icon, ROUND_CROP)
	row.label:SetText(Tr(kind.label))
	local s = slotOf[kind]
	if not s.nearestAt or GetTime() - s.nearestAt > NEAREST_KEEP then
		FindNearest(s)
	end
	local c = s.nearest
	if c then
		row.where:SetText(DistanceText(s, not tray))
	else
		row.where:SetText(Tr(Route() and "none known here" or "Route module off"))
	end
	Tint(row.label, c and "text" or "mutedText")
	Tint(row.where, c and "selectedTrim" or "mutedText")
	row.icon:SetDesaturated(not c)
	row.icon:SetAlpha(c and 1 or 0.45)
	row:Show()
end

-- An errand's row: its icon, name and how it stands (Errand.Status); the Crafting row's too (Craft.Status)
function Errand.Fill(row, e)
	row.kind = e
	Pic(row.icon, e.icon, ROUND_CROP)
	row.label:SetText(Tr(e.label))
	local text, key = (e.opens and Craft or Errand).Status(e)
	row.where:SetText(Tr(text))
	Tint(row.label, "text")
	Tint(row.where, key)
	row.icon:SetDesaturated(false)
	row.icon:SetAlpha(1)
	row:Show()
end

-- A row of the profession trainer's pick: the profession (no icon, as the
-- game's menu), "yours" for the character's own; Nearest of any with the
-- trainer's icon
function Pick.Fill(row, e)
	row.kind = e
	Pic(row.icon, not e.prof and e.kind.icon or nil, ROUND_CROP)
	row.label:SetText(Tr(e.label))
	row.where:SetText(e.yours and Tr("yours") or "")
	Tint(row.label, "text")
	Tint(row.where, "selectedTrim")
	row.icon:SetDesaturated(false)
	row.icon:SetAlpha(1)
	row:Show()
end

-- group: a group's tray (or the pick's); nil: the list of every service
local function FillMenu(group)
	local kinds = group and group.kinds or KINDS
	for i = #menu.rows + 1, #kinds do
		menu.rows[i] = MenuRow(i)   -- (the pick's rows past the first ten)
	end
	for i, row in ipairs(menu.rows) do
		local kind = kinds[i]
		if kind and kind.addon then
			Addon.Fill(row, kind)
		elseif kind and (kind.errand or kind.opens) then
			Errand.Fill(row, kind)
		elseif kind and kind.choice then
			Pick.Fill(row, kind)
		elseif kind then
			FillRow(row, kind, group ~= nil)
		else
			row:Hide()
		end
	end
	menu.title:SetText(Tr(group and group.label or "Nearest ..."))
	if group then
		menu.stop:Hide()
		menu.hint:Hide()
		menu:SetSize(TRAY_WIDTH, 30 + #kinds * ROW_HEIGHT + 8)
	else
		local R = Route()
		local hasDest = R and R.HasDestination and R:HasDestination()
		menu.stop:SetShown(hasDest and true or false)
		menu.hint:SetShown(not hasDest)
		menu:SetSize(MENU_WIDTH, 30 + #kinds * ROW_HEIGHT + 34)
	end
end

-- The tray beside the minimap column, toward the screen's centre: left of
-- the column while it stands in the screen's right half, right of it
-- otherwise, its middle on the row's, clear of the column's painted frame or
-- ring (MinimapPanel's ColumnRect and ColumnPart "frame"); the screen's edge
-- keeps it on (clamped). The bar's rect on the screen is the addon's one
-- reader's (MelloUI.Safe.ScreenRect, Core.lua: secret-safe, nil when it
-- cannot be read plainly), the half of the screen MinimapPanel's
-- (M:ColumnSide), as the Auras rows ask it too
local function PlaceTray()
	local mp = MelloUI:GetModule("MinimapPanel")
	local bl, _, br = MelloUI.Safe.ScreenRect(bar)
	local colL, colR = bl, br
	local fl, fr   -- the painted frame's edges, for the half of the screen
	if bl and br and mp and mp.ColumnRect and mp.ColumnPart then
		for i = 1, 2 do
			local ok, l, _, r
			if i == 1 then
				ok, l, _, r = pcall(mp.ColumnRect, mp)
			else
				ok, l, _, r = pcall(mp.ColumnPart, mp, "frame")
				fl, fr = ok and Num(l) or nil, ok and Num(r) or nil
			end
			l, r = ok and Num(l) or nil, ok and Num(r) or nil
			if l and r then
				colL, colR = math.min(colL, l), math.max(colR, r)
			end
		end
	end
	local right = true
	if bl and br and mp and mp.ColumnSide then
		local ok, side = pcall(mp.ColumnSide, mp, fl, fr)
		if ok and side then
			right = side == "right"
		end
	end
	local okS, ms = pcall(menu.GetEffectiveScale, menu)
	ms = okS and Num(ms) or nil
	if not (ms and ms > 0) then
		ms = nil
	end
	menu:ClearAllPoints()
	menu.leftOfColumn = right
	if right then
		local over = (bl and ms) and (bl - colL) / ms or 0
		menu:SetPoint("RIGHT", bar, "LEFT", -(TRAY_GAP + over), 0)
	else
		local over = (br and ms) and (colR - br) / ms or 0
		menu:SetPoint("LEFT", bar, "RIGHT", TRAY_GAP + over, 0)
	end
end

-- The menu shown for a group (its tray, beside the bar) or the list (group
-- nil: under `owner`, the minimap button, or mid-screen)
function OpenMenu(group, owner)
	CreateMenu()
	local was = menu:IsShown()
	local before = menu.owner
	if menu.group and before and before ~= owner and before.UnlockHighlight then
		before:UnlockHighlight()
	end
	menu.group, menu.owner, menu.open = group, owner, true
	FillMenu(group)
	if group then
		PlaceTray()
		if owner and owner.LockHighlight then
			owner:LockHighlight()
		end
	else
		menu:ClearAllPoints()
		if owner then
			menu:SetPoint("TOPRIGHT", owner, "BOTTOMLEFT", 0, 0)
		else
			menu:SetPoint("CENTER", UIParent, "CENTER")
		end
	end
	MelloUI:PlayUISound("menu_open")
	if group and Tray.On() then
		Tray.Out()   -- (0.22.1: out of the column's side, a tray switched to as well)
	elseif not was then
		MelloUI.Anim:FadeIn(menu, MENU_FADE)
	end
end

-- (2.1.20, the Animations page) Trays Slide Out's Play (Core/Config.lua's CONFIG.Play, Preview:Once): the first shown
-- group's tray out, and back in a moment later (unless another took its place)
Tray.PLAY = { HOLD = 1.4, NONE = "Services: no group button is shown under the minimap (Button Layout: Groups)." }
function Tray.PlayBack()
	local g = Tray.played
	Tray.played = nil
	if g and menu and menu:IsShown() and menu.group == g then
		Tray.Close(menu)
	end
end
M.Plays = {
	tray = function()
		for _, b in ipairs(bar and bar.groupButtons or {}) do
			if b:IsVisible() and b.group then
				OpenMenu(b.group, b)
				Tray.played = b.group
				C_Timer.After(Tray.PLAY.HOLD, Tray.PlayBack)
				return true, Tray.PLAY.HOLD + 0.6
			end
		end
		MelloUI:Announce(Tray.PLAY.NONE, "info")
		return false
	end,
}

local function ToggleMenu(anchor)
	if menu and menu:IsShown() and not menu.group then
		menu:Hide()
		return
	end
	OpenMenu(nil, anchor)
end

-- a group button's click: its tray opened, closed (the same group again, or
-- the profession trainer's pick or the Crafting list this button's tray row
-- opened) or switched to it
local function ToggleTray(button, group)
	if menu and menu:IsShown() and not menu.closing
		and (menu.group == group or ((menu.group == Pick.group or menu.group == Craft.tray) and menu.owner == button)) then
		Tray.Close(menu)
		return
	end
	OpenMenu(group, button)
end

-- The profession trainer's pick in the Gamepad UI (ProfessionMenu): its
-- entries for `kind` filled, the tray opened beside the bar, or closed (the
-- same button again)
function PickProfession(owner, kind)
	if menu and menu:IsShown() and not menu.closing and menu.group == Pick.group and menu.owner == owner then
		Tray.Close(menu)
		return
	end
	local available, known = ProfessionChoices(kind)
	local list = Pick.group.kinds
	wipe(list)
	for i = 1, #available + 1 do
		local e = Pick.entries[i]
		if not e then
			e = { choice = true, opts = {} }
			Pick.entries[i] = e
		end
		local prof = available[i]
		e.kind, e.prof, e.opts.profession = kind, prof, prof
		e.label = prof and prof.label or "Nearest of any"
		e.yours = prof and known[prof.label:lower()] or false
		list[i] = e
	end
	OpenMenu(Pick.group, owner)
end

--------------------------------------------------------------------------------
-- Icon bar under the minimap
--------------------------------------------------------------------------------

local ICON = 26
local GAP = 5
local PER_ROW = 5

-- (2.1.50) All Buttons' rows, PER_ROW to a row: two, three with a hunter's Stable Master (LayoutFit's model asks)
function M.AllRows()
	return math.ceil(#KINDS / PER_ROW)
end

-- Groups' row: a group button, its rim included (UI units; smaller where the
-- map is too narrow for them all), the least gap between two, and the row's
-- padding above and under them is GAP
local GROUP_CELL = 38
local MIN_GAP = 4
local ROW_SIX = 6   -- (0.22.0) the row the buttons are sized for (layout E's six groups; AddOns a seventh)
-- the game's map at 100 % (UI units): the buttons as they fit under it are
-- their 100 % size, never grown with a wider map (0.15.0, the Minimap Kit's
-- Width; user, 2026-09-28: the service and group buttons "stay at 100 %")
local MAP_HOME = 198

-- The icons: bright with one of the kind known on this continent, grey
-- without. Each kind is looked at every 15 s while the bar is visible, one
-- kind at a time on a ticker that stops while the bar is hidden; all of them
-- when it shows or is set up again, a millisecond's worth a frame (the new
-- bar's first pass whole, or an icon not looked at yet would show bright,
-- then turn grey). The nearest one with its distance is looked for when its
-- tooltip opens.
--
-- (/melloperf, the user's recording, 2026-09-24) A bright icon is not looked
-- at again while nothing its answer hangs on has changed (SameLook): where
-- the player stands on the continent does not change it, and each look
-- asked the client for the player's position again, a new position vector
-- every 1.5 s for the same answer. A grey one is looked at as ever (a place
-- the client could not map yet may be mapped now); that costs next to
-- nothing, the candidates elsewhere being passed over. A look stops after
-- its share of the tick and goes on at the next one, the icon as it was
-- meanwhile.
--
-- The looks are per kind (slots, above), whichever buttons show them: All
-- Buttons' icons, Groups' buttons (a group is grey only while none of its
-- kinds is known; one not looked at yet counts as known, as an icon did) and
-- the rows of a group's tray.
local CHECK_EVERY = 15
local SPREAD_MS = 1
local TICK_MS = 1
local ticker = nil

-- a group's button bright while one of its kinds is known (or not looked at);
-- Errands always (its rows say how each errand stands)
local function GroupLook(gb)
	if gb.group.call then
		-- (its picture is its state: group.icon, Call.Icon; never greyed as a service none of is known -- the Default
		-- skin's off picture greys itself: Core/Skin.lua's `grey`)
		return
	end
	local found = false
	for i = 1, gb.group.craft and 2 or 1 do
		for _, kind in ipairs(i == 1 and gb.group.kinds or Craft.list) do
			local s = slotOf[kind]
			if not kind.opens and (not s or s.found ~= false) then
				found = true
				break
			end
		end
	end
	gb.icon:SetDesaturated(not found)
	gb.icon:SetAlpha(found and 1 or 0.45)
end

-- a kind's answer (s: its slot) on its All Buttons icon and its group's button
local function ShowFound(s, found)
	if found ~= s.found then
		s.found = found
		s.nearestAt = nil   -- the tooltip looks again
	end
	if not found then
		s.nearest = nil
	end
	local b = s.button
	if b then
		b.icon:SetDesaturated(not found)
		b.icon:SetAlpha(found and 1 or 0.45)
	end
	if s.groupButton then
		GroupLook(s.groupButton)
	end
end

-- What an icon's answer hangs on besides the candidates' own places: the
-- Route module, the player's map (its continent, and whether the client
-- gives a position there: none in an instance), the side, the class (class
-- trainers), the professions (profession trainers), the flight answers
-- (flight masters) and the remembered services. True while it is as it was
-- at the button's last look; keep: taken as the new look's.
local lookStems = {}

local function SameLook(b, keep)
	local kind = b.kind
	local R = Route()
	local _, mapID = PlayerContinent()
	local store = Learned()
	local count = 0
	for _ in pairs(store) do
		count = count + 1
	end
	local side = PlayerSide()
	local class = kind.trainer == "class" and Plain(UnitClass("player")) or nil
	local taxi = kind.taxi and taxiForgot or nil
	local same = b.lookR == R and b.lookMap == mapID and b.lookSide == side and b.lookClass == class
		and b.lookTaxi == taxi and b.lookStore == store and b.lookCount == count
	if kind.trainer == "profession" then
		ProfessionStems(lookStems)
		local kept = b.lookStems
		if not kept then
			kept = {}
			b.lookStems = kept
			same = false
		elseif #kept ~= #lookStems then
			same = false
		else
			for i = 1, #kept do
				if kept[i] ~= lookStems[i] then
					same = false
					break
				end
			end
		end
		if keep then
			wipe(kept)
			for i = 1, #lookStems do
				kept[i] = lookStems[i]
			end
		end
	end
	if keep then
		b.lookR, b.lookMap, b.lookSide, b.lookClass = R, mapID, side, class
		b.lookTaxi, b.lookStore, b.lookCount = taxi, store, count
	end
	return same
end

-- A look at a kind (b: its slot); true once it is done. stopAt: it may stop
-- there and go on at the next call (from the start again when what it hangs
-- on has changed meanwhile). force: looked at even when bright and unchanged.
local function CheckButton(b, stopAt, force)
	if b.scanPhase and not SameLook(b) then
		b.scanPhase = nil
	end
	if not b.scanPhase then
		if not force and b.found and b.looked and SameLook(b) then
			ShowFound(b, true)
			return true
		end
		SameLook(b, true)
		b.looked = false
	end
	local d, _, _, stopped = ScanKind(b.kind, true, b, stopAt)
	if stopped then
		return false
	end
	b.looked = true
	ShowFound(b, d ~= nil)
	return true
end

-- a kind's nearest one with its distance (b: its slot), for a tooltip or a
-- row of the menu (declared above the menu)
function FindNearest(b)
	b.scanPhase = nil   -- a whole look, in place of one under way
	SameLook(b, true)
	local d, name, sub = ScanKind(b.kind, false)
	if d then
		local c = b.near or {}
		b.near = c
		c.name, c.sub, c.distance = name, sub, d
		b.nearest = c
	end
	b.looked = true
	ShowFound(b, d ~= nil)
	b.nearestAt = GetTime()
end

-- The kinds from bar.spread on, for about a millisecond (the first pass to
-- its end: the last kind has no state until then); true while some are left
-- for the next frames. A look that stops goes on in the next frame.
local function Spread(self)
	local t0 = debugprofilestop()
	local last = slots[#slots]
	while self.spread do
		local b = slots[self.spread]
		if not b then
			self.spread = nil
		else
			local i = self.spread
			self.spread = i + 1
			if not CheckButton(b, last.found ~= nil and t0 + SPREAD_MS or nil, true) then
				self.spread = i   -- stopped part way: this one again
			end
			if last.found ~= nil and debugprofilestop() - t0 > SPREAD_MS then
				break
			end
		end
	end
	if not self.spread and self.spreading then
		self.spreading = nil
		Perf.SetScript(self, "OnUpdate", nil)
	end
	return self.spread ~= nil
end

local function RefreshBar()
	if not (bar and bar:IsShown()) then
		return
	end
	-- (0.21.3; the user's /reload, 2026-10-13: every icon grey for seconds
	-- after it) no look while the start-up pass runs: Route, a feature addon,
	-- is switched on after this module, and before it nothing is known
	-- anywhere (each icon grey until its turn on the ticker). The first look in
	-- the frame after the modules are on; the icons as they were meanwhile.
	if MelloUI.ModulesStarting and MelloUI:ModulesStarting() then
		if not bar.lookAfterStart then
			bar.lookAfterStart = true
			MelloUI:WhenModulesOn(function()
				C_Timer.After(0, function()
					bar.lookAfterStart = nil
					RefreshBar()
				end)
			end)
		end
		return
	end
	for _, s in ipairs(slots) do
		s.scanPhase = nil   -- every one looked at again, from the start
	end
	bar.spread = 1
	if Spread(bar) and not bar.spreading then
		bar.spreading = true
		Perf.SetScript(bar, "OnUpdate", Spread)
	end
end

-- One kind a tick, TICK_MS of it; a look that stops keeps its turn
local function Tick()
	if not (bar and bar:IsVisible()) or (MelloUI.ModulesStarting and MelloUI:ModulesStarting()) then
		return
	end
	local i = bar.nextCheck or 1
	bar.nextCheck = i % #slots + 1
	if not CheckButton(slots[i], debugprofilestop() + TICK_MS) then
		bar.nextCheck = i
	end
end

local function WatchBar(on)
	if on and not ticker then
		ticker = C_Timer.NewTicker(CHECK_EVERY / #slots, Tick)
	elseif not on and ticker then
		ticker:Cancel()
		ticker = nil
	end
end

-- A service button's tooltip (All Buttons): palette colours, as the group
-- button's below -- the service's name and the nearest one in the gold, the
-- hints in the text colour (0.14.0: the palettes; greys of its own before)
local function BarTooltip(self)
	local P = MelloUI.Look.TipPalette()
	local gold, text = P.selectedTrim, P.text
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText(Tr(self.kind.label), gold[1], gold[2], gold[3])
	local c = self.slot.nearest
	if c then
		local sub = CleanSub(c.sub)
		GameTooltip:AddLine(F("Nearest: %s%s, %s", c.name, sub ~= "" and (" (" .. sub .. ")") or "", Yards(c.distance)),
			gold[1], gold[2], gold[3])
		-- (2.1.117: what a click does leans -- W.TipHint)
		if self.kind.trainer == "profession" then
			MelloUI.Widgets.TipHint(GameTooltip, Tr("Click to pick a profession and route to its nearest trainer. Right-click stops the route."),
				text[1], text[2], text[3], true)
		else
			MelloUI.Widgets.TipHint(GameTooltip, Tr("Click to route there by road. Right-click stops the route."), text[1], text[2], text[3], true)
		end
	elseif Route() then
		GameTooltip:AddLine(Tr("None known on this continent yet; it is remembered the first time you use one."),
			text[1], text[2], text[3], true)
	else
		GameTooltip:AddLine(Tr("The Route module is off."), text[1], text[2], text[3])
	end
	GameTooltip:Show()
end

-- A group button's tooltip: each of its services with the nearest one's
-- distance (each kind's look, kept NEAREST_KEEP s), palette colours
local function GroupTooltip(self)
	local group = self.group
	local P = MelloUI.Look.TipPalette()
	local gold, text, muted = P.selectedTrim, P.text, P.mutedText
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText(Tr(group.label), gold[1], gold[2], gold[3])
	if group.call then
		local on = Call.On()
		GameTooltip:AddLine(Tr(on and "On: calls for your dungeons from other MelloUI players reach you, and your own listing calls them."
			or "Off: no calls reach you, and your listing calls no one."), text[1], text[2], text[3], true)
		MelloUI.Widgets.TipHint(GameTooltip, Tr(on and "Click to switch Dungeon Call off." or "Click to switch Dungeon Call on."),
			text[1], text[2], text[3], true)
		GameTooltip:Show()
		return
	end
	if group.addons then
		for _, e in ipairs(group.kinds) do
			GameTooltip:AddLine(Tr(e.label), text[1], text[2], text[3])
		end
		MelloUI.Widgets.TipHint(GameTooltip, Tr("Click for your addons' minimap buttons. A click on one there is the addon's own."),
			text[1], text[2], text[3], true)
		GameTooltip:Show()
		return
	end
	local R = Route()
	for _, kind in ipairs(group.kinds) do
		local s = slotOf[kind]
		if kind.errand or kind.opens then
			local line, key = (kind.opens and Craft or Errand).Status(kind)
			local c = P[key] or muted
			GameTooltip:AddDoubleLine(Tr(kind.label), Tr(line), text[1], text[2], text[3], c[1], c[2], c[3])
		else
			if not s.nearestAt or GetTime() - s.nearestAt > NEAREST_KEEP then
				FindNearest(s)
			end
			local c = s.nearest
			if c then
				GameTooltip:AddDoubleLine(Tr(kind.label), DistanceText(s), text[1], text[2], text[3], gold[1], gold[2], gold[3])
			else
				GameTooltip:AddDoubleLine(Tr(kind.label), Tr(R and "none known here" or "Route module off"),
					muted[1], muted[2], muted[3], muted[1], muted[2], muted[3])
			end
		end
	end
	local only = #group.kinds == 1 and group.kinds[1] or nil
	local hint
	if group.errands then
		hint = "Click for your errands, each with how it stands. Right-click stops the route."
	elseif only and only.trainer == "profession" then
		hint = "Click to pick a profession and route to its nearest trainer. Right-click stops the route."
	elseif only then
		hint = "Click to route to the nearest one by road. Right-click stops the route."
	else
		hint = "Click for the list with distances. Right-click stops the route."
	end
	MelloUI.Widgets.TipHint(GameTooltip, Tr(hint), text[1], text[2], text[3], true)
	GameTooltip:Show()
end

local TipHide = function()
	GameTooltip:Hide()
end

-- A group button's click: a group of one routes at once (as its icon did),
-- the others open or close their tray; right-click stops the route
local GroupClick = function(self, mouse)
	local tray = menu and menu:IsShown() and menu.group
	if mouse == "RightButton" then
		if tray then
			menu:Hide()
		end
		StopRoute()
		return
	end
	local group = self.group
	if group.call then
		if tray then
			menu.quiet = true
			menu:Hide()
		end
		local on = not Call.On()
		MelloUI:SetModuleEnabled(Call.MODULE, on)
		MelloUI:PlayUISound(on and "check_on" or "check_off")
		if GameTooltip:IsOwned(self) then
			GroupTooltip(self)
		end
		return
	end
	if #group.kinds == 1 and not group.addons then
		if tray then
			menu.quiet = true
			menu:Hide()
		end
		KindClick(self, group.kinds[1])
	else
		ToggleTray(self, group)
	end
end

-- All Buttons' icons, one per kind, made the first time that layout shows
-- (in the bar's first build, just as they always were)
local function KindButtons()
	if bar.kindButtons then
		return bar.kindButtons
	end
	local list = {}
	for i, kind in ipairs(KINDS) do
		local b = CreateFrame("Button", nil, bar)
		b:SetSize(ICON, ICON)
		local col, row = (i - 1) % PER_ROW, math.floor((i - 1) / PER_ROW)
		b:SetPoint("TOPLEFT", GAP + col * (ICON + GAP), -(GAP + row * (ICON + GAP)))
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints()
		Pic(b.icon, kind.icon)
		MelloUI.Widgets.HoverLight(b, "square")   -- (its shape follows Round Icons: ApplyIconShape)
		b.kind = kind
		b.slot = slots[i]
		slots[i].button = b
		Perf.SetScript(b, "OnClick", function(self, mouse)
			-- a tray here is the profession trainer's pick (the Gamepad UI),
			-- and a press on the bar leaves it to the bar's buttons (Away):
			-- closed as GroupClick closes one, but for its own icon's click
			-- (PickProfession: the same button again closes it)
			local tray = menu and menu:IsShown() and menu.group
			if mouse == "RightButton" then
				if tray then
					menu:Hide()
				end
				StopRoute()
			else
				if tray and menu.owner ~= self then
					menu.quiet = true
					menu:Hide()
				end
				KindClick(self, self.kind)
			end
		end)
		Perf.SetScript(b, "OnEnter", function(self)
			local s = self.slot
			if not s.nearestAt or GetTime() - s.nearestAt > NEAREST_KEEP then
				FindNearest(s)
			end
			BarTooltip(self)
		end)
		Perf.SetScript(b, "OnLeave", TipHide)
		list[i] = b
		if slots[i].found == false then
			b.icon:SetDesaturated(true)   -- looked at while Groups showed
			b.icon:SetAlpha(0.45)
		end
	end
	bar.kindButtons = list
	return list
end

-- Groups' buttons, one per group (GROUPS), made the first time that layout
-- shows; the shared handlers above
local function GroupButtons()
	if bar.groupButtons then
		return bar.groupButtons
	end
	local list = {}
	for i, group in ipairs(GROUPS) do
		if group.call then
			group.icon = Call.Icon()
		end
		local b = CreateFrame("Button", nil, bar)
		b:SetSize(GROUP_CELL, GROUP_CELL)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints()
		Pic(b.icon, group.icon)
		MelloUI.Widgets.HoverLight(b, "square")   -- (its shape follows Round Icons: ApplyIconShape)
		b.group = group
		Perf.SetScript(b, "OnClick", GroupClick)
		Perf.SetScript(b, "OnEnter", GroupTooltip)
		Perf.SetScript(b, "OnLeave", TipHide)
		for _, kind in ipairs(group.kinds) do
			local s = slotOf[kind]
			if s then
				s.groupButton = b
			end
		end
		for _, kind in ipairs(group.craft and STATIONS or {}) do
			slotOf[kind].groupButton = b
		end
		GroupLook(b)
		list[i] = b
	end
	bar.groupButtons = list
	return list
end

-- Button Layout: Groups (the default), else All Buttons
local function GroupsOn()
	return not (M.db and M.db.buttonLayout == "all")
end

-- The bar's buttons as the layout wants them (bar.buttons), made on first
-- use; the other layout's hidden, and a tray closed with Groups
local function UseButtons()
	local list, other
	Addon.Collect()
	Craft.Refresh()
	if GroupsOn() then
		list, other = Addon.Groups(GroupButtons()), bar.kindButtons
	else
		list, other = KindButtons(), bar.groupButtons
		if menu and menu.group then
			menu:Hide()
		end
	end
	if other then
		for _, b in ipairs(other) do
			b:Hide()
		end
	end
	bar.buttons = list
	return list
end

-- The bar hid (switched off, the minimap hidden...): its tray with it
local function BarHidden(self)
	WatchBar(false)
	if self.spreading then
		self.spread, self.spreading = nil, nil
		Perf.SetScript(self, "OnUpdate", nil)
	end
	if menu and menu.group then
		if not menu:IsVisible() then
			menu.quiet = true   -- gone with the UI already
		end
		menu:Hide()
		MenuClosed(menu)   -- (no OnHide when the UI was hidden first)
	end
end

-- The bar's own box while neither the kit's box nor the square frame holds
-- it (plain: true), in palette keys, Groups row and All Buttons alike (0.14.0:
-- the palettes; All Buttons kept 0.13.6's literal colours before), painted
-- through the kit's one registry, which paints them again on 'palette'. The
-- registry paints `barPaint`, which hands the colours to the bar only while
-- the bar wears this box, so the kit's box and the square frame never take
-- them.
local barPaint = {}
function barPaint:SetBackdropColor(r, g, b, a)
	if self.on and bar then
		bar:SetBackdropColor(r, g, b, a)
	end
end
function barPaint:SetBackdropBorderColor(r, g, b, a)
	if self.on and bar then
		bar:SetBackdropBorderColor(r, g, b, a)
	end
end

local function PlainBarBox(plain)
	barPaint.on = plain and true or false
	if not plain then
		return
	end
	bar:SetBackdrop({
		bgFile = "Interface/Tooltips/UI-Tooltip-Background",
		edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	})
	MelloUI.Look.Paint(barPaint, "innerPanel", "backdrop", 0.85)
	MelloUI.Look.Paint(barPaint, "trim", "border", 1)
end

local function CreateBar()
	if bar or not Minimap then
		return
	end
	local rows = math.ceil(#KINDS / PER_ROW)
	bar = CreateFrame("Frame", "MelloUIServicesBar", Minimap, "BackdropTemplate")
	bar:SetSize(PER_ROW * ICON + (PER_ROW + 1) * GAP, rows * ICON + (rows + 1) * GAP)
	if bar.SetBackdrop then
		PlainBarBox(true)
	end
	UseButtons()
	-- The known-here state is looked at now and then while the bar is visible.
	Perf.SetScript(bar, "OnShow", function()
		RefreshBar()
		WatchBar(true)
	end)
	Perf.SetScript(bar, "OnHide", BarHidden)
end

--------------------------------------------------------------------------------
-- The painted minimap stand (ring, zone bar, scaffold with slots) was removed
-- on 2026-09-21 with the restore-first rule: the minimap is the game's, the
-- service icons sit on the plain bar below it.
--------------------------------------------------------------------------------

local function LayerBar()
	if not (bar and Minimap) then
		return
	end
	bar:SetFrameStrata(Minimap:GetFrameStrata())
	bar:SetFrameLevel(Minimap:GetFrameLevel() + 3)
end

local function ApplyStand()
	LayerBar()
end

-- Bar layout: a grid of icons under the minimap (round medallions with a rim
-- when roundIcons is on).
local RIM_RATIO = 31 / 21   -- medallion outer diameter over icon diameter (rim art: 31 px ring, 21 px opening)
local KIT_RIM_RATIO = 130 / 79   -- the kit's round rim (buttons/roundslot: 130 px, 79 px opening)
local RINGED_GROW = 31 / 21 * 0.96   -- (0.25.0) a set icon's size against the icon's: the old rim's reach

-- (2.1.50) a cell against its icon: the kit's rim, Round Icons' rim, or none (the icon the cell); and whether the kit
-- dresses the bar. LayoutBar and GroupRow
local function RowRing()
	if KitOn() then
		return KIT_RIM_RATIO, true
	end
	return (M.db and M.db.roundIcons) and RIM_RATIO or 1, false
end

--------------------------------------------------------------------------------
-- The kit look (user's picks SV1 SR2, 2026-09-22, kit_raw/services_catalog.png):
-- the bar and the nearest-service menu on the L1 box (single rail, list-box
-- stone), the icons in the kit's round rims. It goes with the minimap area
-- of the reskin (Kit:IsCovered("minimap")): on while the painted minimap
-- is, the game's own backdrop and tracking rims otherwise. Square icons
-- ("Round Icons" off) get the square R1 rim.
--------------------------------------------------------------------------------

KitOn = function()
	local kit = MelloUI.Kit
	return kit and kit.IsCovered and kit:IsCovered("minimap") and kit.Replace and true or false
end

-- An invisible region for Kit:Replace where the frame has none of its own
-- (alpha 0: in the palette's inner panel, no colour of its own)
local function KitAnchor(frame)
	local tex = frame:CreateTexture(nil, "BACKGROUND")
	tex:SetAllPoints(frame)
	local none = MelloUI.Palette.innerPanel   -- look-ok: alpha 0: the kit's invisible anchor
	tex:SetColorTexture(none[1], none[2], none[3], 0)
	return tex
end

-- The L1 box on a frame of ours (the bar, the menu), one level under it.
-- The box's rule lays the palette's inner panel over its stone (the eye
-- strain rule, user 2026-09-24: "apply the eye strain rule to all existing
-- windows"; WINDOW-RULES 2e): kept on the nearest-service menu, a list of
-- text rows; left off the bar, a grid of icons in their rims with no text on
-- the stone, which keeps the plain stone it was picked with (SV1).
local function KitBox(frame)
	if frame.kitBox ~= nil then
		return frame.kitBox
	end
	-- nil: the rule's panel; false: none (an `and false or nil` would give nil)
	local dim = nil
	if frame ~= menu then
		dim = false
	end
	local rep = MelloUI.Kit:Replace(KitAnchor(frame), { as = "Professions-background-summarylist", rect = frame, parent = frame, level = -1, dim = dim })
	frame.kitBox = rep or false
	-- its shade (0.14.0, the UI shade's minimap area: Kit:ShadeElement): the
	-- bar's with the minimap column's one element (drawn under the map and
	-- everything of the column, over the world); the menu, a box of its own
	-- in the dialog strata, drawn by its box's rail (its nine, outside only,
	-- as a window's). Shown and hidden with the box (Enable / Disable: merged,
	-- the bar has none); made when the area is on.
	local K = MelloUI.Kit
	if rep and rep.skin and K.ShadeElement and Minimap then
		local ok, el
		if frame == menu then
			ok, el = pcall(K.ShadeElement, K, frame, "minimap", { host = rep.skin })
		else
			ok, el = pcall(K.ShadeElement, K, Minimap, "minimap")
		end
		if ok and type(el) == "table" and type(el.Add) == "function" then
			el:Add(rep)
		end
	end
	return frame.kitBox
end

SetKitBox = function(frame, on)
	if not frame then
		return
	end
	if on then
		local rep = KitBox(frame)
		if rep then
			rep:Enable()
			if frame.SetBackdrop then
				frame:SetBackdrop(nil)
			end
			return true
		end
	elseif frame.kitBox then
		frame.kitBox:Disable()
	end
	return false
end

-- A service button's mouseover light in its border's shape (W.HoverLight;
-- user, 2026-10-04): round over a round medallion -- the kit's round rim (the
-- button itself) or the plain look's tracking rim (31 : 21 round the icon,
-- the button: 5 of 21 past each side) -- square over a square icon. Laid
-- again with the button's size (LayoutBar).
local function LayLight(b, round, kit)
	local out = (round and not kit) and 5 * b:GetWidth() / 21 or 0
	MelloUI.Widgets.HoverLight(b, round and "round" or "square", b, out)
end

-- (2.1.104; the user: the services "dont respect the shape of the buttons, the highlight is rounded where the icons
-- are square in oldschool") one of the set's pictures (b.ringedIcon) wears its look's shape: round, or square where
-- the set showing it frames its buttons square (MelloUI.Icons.Square, Oldschool's, as W.RoundIcon's square mode) --
-- then laid over the picture itself, drawn RINGED_GROW times the button
local function RingedLight(b)
	local of = b.kind or b.group
	if of and MelloUI.Icons.Square(of.icon) then
		MelloUI.Widgets.HoverLight(b, "square", b.icon, 0)
	else
		LayLight(b, true, false)
	end
end

-- A service button's kit rim (round or square), made once each, the icon
-- fitted into the shown one's opening.
local function KitRim(b, round)
	local key = round and "kitRoundRim" or "kitSquareRim"
	if not b[key] then
		b[key] = MelloUI.Kit:Slot(b, { kind = round and "roundslot" or "slot" })   -- look-ok: the kit's rim, only while the minimap wears the kit (KitOn)
		if MelloUI.Kit.RegisterTexture then
			MelloUI.Kit:RegisterTexture(b[key])   -- Dark Mode's shade
		end
	end
	return b[key]
end

-- Merged into the square minimap's frame (MinimapPanel's Merge With
-- Services; user, 2026-09-23: the header, the minimap and the services "into
-- 1 thing", a header plate between map and services, "D"): the bar spans the
-- map's width under that plate, on the frame's stone instead of its own box
-- (the Chat panel's: on the panel, no stone). (onelook D7) It follows
-- MelloUI's minimap (MinimapPanel, the core) and its border, never the
-- painted minimap's cover: the merge works without the painted skin. The kit
-- rims and box still follow the cover (KitOn: the painted look's handshake).
local function Merged()
	local mp = MelloUI:GetModule("MinimapPanel")
	return mp and mp.isEnabled and mp.WantsServices and mp:WantsServices() and true or false
end

-- the frame's stone under the merged bar
local function BarStone(on)
	if not bar then
		return
	end
	if on and not bar.stone then
		bar.stone = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
		bar.stone:SetAllPoints(bar)
	end
	if bar.stone then
		local mp = MelloUI:GetModule("MinimapPanel")
		-- (0.24.0: false, the minimap's Chat panel: it shows through, no stone)
		if on and mp and mp.BodyPiece and mp:BodyPiece() == false then
			on = false
		end
		if on then
			local piece = mp and mp.BodyPiece and mp:BodyPiece() or "window/frame_body"
			if MelloUI.Kept.pieceNameOf[bar.stone] ~= piece then
				MelloUI.Kit:Apply(bar.stone, piece)   -- look-ok: the merged frame's stone, only with the kit (Merged)
			end
			MelloUI.Kit:Retile(bar.stone)
		end
		bar.stone:SetShown(on and true or false)
	end
end

-- (0.22.0) the groups that show (AddOns only with addon buttons); with no bar laid yet AddOns counted only with addon
-- buttons, Dungeon Call's only with its addon. (2.1.117) LayoutFit's model asks it too (its Inputs)
function M.GroupCount()
	local n = (bar and bar.groupButtons and bar.buttons == Addon.shown) and #Addon.shown
		or (#GROUPS - (#Addon.list > 0 and 0 or 1) - (Call.There() and 0 or 1))
	return math.max(n, 1)
end

-- (2.1.117) the row's one rule, the live bar's (GroupRow) and LayoutFit's model's (M.GroupRowAt): `n` groups on a map
-- `mapW` wide, a cell `ring` times its icon (RowRing) -> the cell and the gap. Every button at the six's size (layout
-- E's row, the size they have at 100 %), smaller only where the map is too narrow for the ones that show.
-- (2.1.50; the user, 2026-11-13: "Keep a gap", BuildData/output/stable_icon_sketch) MIN_GAP between what is DRAWN,
-- not only between the buttons: every group's picture is one of the set's, drawn RINGED_GROW times its icon (the
-- cell over RowRing; the Default skin's game ring as large), so with no rim of ours (Round Icons off, no kit) it
-- reaches past its cell, and eight (a hunter's, with AddOns) touched. Spread evenly, the pictures `reach` times the
-- cell stay MIN_GAP apart while cell + gap - reach x cell >= MIN_GAP: the cell at most (w - (n+1) gap) / ((n+1)
-- reach - 1) -- reach 1 is the rule before, (w - (n+1) gap) / n
function M.GroupRowFit(mapW, n, ring)
	local cell = math.min(GROUP_CELL, (MAP_HOME - (ROW_SIX + 1) * MIN_GAP) / ROW_SIX)
	local reach = math.max(1, RINGED_GROW / ring)
	cell = math.min(cell, (mapW - (n + 1) * MIN_GAP) / ((n + 1) * reach - 1))
	return cell, (mapW - n * cell) / (n + 1)
end

-- (2.1.117; the brain, 2026-12-09: the fitter's row from the one source) the row LayoutFit's model lays for a map
-- `mapW` wide: `n` groups (M.GroupCount), the kit's rim (`kit`), Round Icons' (`round`) or none -> the cell and the
-- row's height (a GAP above and under, as M:ColumnRow gives it). Pure: no frame read, nothing made
function M.GroupRowAt(mapW, n, kit, round)
	local ring = kit and KIT_RIM_RATIO or round and RIM_RATIO or 1
	local cell = M.GroupRowFit(mapW, math.max(n or ROW_SIX, 1), ring)
	return cell, cell + 2 * GAP
end

-- Groups' row: one line as wide as the map (in the square frame or under the
-- map alike), the cells as they fit the game's map at 100 % (GROUP_CELL,
-- smaller where they do not all fit MAP_HOME with MIN_GAP between them;
-- smaller still only on a map narrower than that), spread evenly across it:
-- its width, cell and gap (a map whose width cannot be read: the cells at
-- their size, MIN_GAP apart)
local function GroupRow()
	local n = M.GroupCount()
	local map = MapFrame()
	local okW, mapW = pcall(map.GetWidth, map)
	mapW = okW and Num(mapW) or nil
	if not (mapW and mapW > 0) then
		mapW = n * math.min(GROUP_CELL, (MAP_HOME - (ROW_SIX + 1) * MIN_GAP) / ROW_SIX) + (n + 1) * MIN_GAP
	end
	local cell, gap = M.GroupRowFit(mapW, n, (RowRing()))
	return mapW, cell, gap
end

-- Round medallion icons: the icon under a circular mask with the classic
-- minimap tracking rim around it.
-- (1.2.4, the Default skin: MelloUI.Skin) the game's map icon for the service in the game's gold ring, on a dark disc:
-- the ring at the button's size grown as the set's pictures were (RINGED_GROW), the icon in its opening
local RIM_TEXTURE = "Interface\\Minimap\\MiniMap-TrackingBorder"
local GAME_OPENING = 0.775
local function LayRim(b, game)
	b.rim:ClearAllPoints()
	if game then
		b.rim:SetAtlas(MelloUI.Skin.ART.ring)
		local w = b:GetWidth() * RINGED_GROW
		b.rim:SetSize(w, w)
		b.rim:SetPoint("CENTER", b, "CENTER", 0, 0)
		if not b.disc then
			b.disc = b:CreateTexture(nil, "BACKGROUND")
			b.disc:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
			MelloUI.Widgets.Paint(b.disc, "mainWindow", "vertex", 0.9)
		end
		b.disc:ClearAllPoints()
		b.disc:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.disc:SetSize(w * GAME_OPENING, w * GAME_OPENING)
		return
	end
	b.rim:SetTexture(RIM_TEXTURE)
	-- the rim art sits in the top left of its texture: 53 wide for a 21 wide opening
	local k = b:GetWidth() / 21
	b.rim:SetSize(53 * k, 53 * k)
	b.rim:SetPoint("TOPLEFT", b, "TOPLEFT", -5 * k, 4 * k)
end

-- (2.1.116) Services' row on the minimap's chart (Oldschool's Cartographer's chart round the square map, Services
-- merged: MinimapPanel's ServicesChart, its numbers from the painted skin's dresser, which draws the rail and slots):
-- each button in its slot, at most `perRow` a row, more rows growing the rail -- every service fits, now and later
local Chart = {}

-- the chart's numbers while Services lies on its rail, else nil
function Chart.Get()
	local mp = MelloUI:GetModule("MinimapPanel")
	return mp and mp.isEnabled and mp.ServicesChart and mp:ServicesChart() or nil
end

-- a button in its slot: no rim of ours, the kit's or the game's; the icon over the slot's body (Round Icons' mask on
-- a plain icon; a set's picture whole, its own ring) -> the icon's crop
function Chart.Icon(b, of, round, chart)
	b.rimGame = false
	b.rim:Hide()
	if b.disc then
		b.disc:Hide()
	end
	for _, key in ipairs({ "kitRoundRim", "kitSquareRim" }) do
		if b[key] then
			b[key]:Hide()
		end
	end
	b.ringedIcon = (of and MelloUI.Widgets.IconRinged(of.icon)) and true or nil
	local crop = 0
	if round and not b.ringedIcon then
		b.icon:AddMaskTexture(b.mask)
		crop = ROUND_CROP
	else
		b.icon:RemoveMaskTexture(b.mask)
	end
	chart.Slot(b, true)
	local w = chart.body * chart.icon
	b.icon:ClearAllPoints()
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.icon:SetSize(w, w)
	if b.ringedIcon then
		MelloUI.Icons.Fit(b.icon)   -- (a game picture at most its own size)
	end
	return crop
end

-- the row on the rail: the buttons the slots' size, at most chart.perRow a row (wrapped rows share them evenly), each
-- row spread across the frame's width inside the rail's padding, the bar as tall as its rows
function Chart.Lay(chart)
	local n = math.max(1, #bar.buttons)
	local rows = math.ceil(n / chart.perRow)
	local per = math.ceil(n / rows)
	local cell, pad, rowGap, width = chart.body, chart.pad, chart.rowGap, chart.width
	-- (2.1.117: the Book frame's plate has its own room over and under a row)
	local padTop, padFoot = chart.padTop or pad, chart.padFoot or pad
	bar:SetSize(width, rows * cell + (rows - 1) * rowGap + padTop + padFoot)
	for i, b in ipairs(bar.buttons) do
		local row, col = math.floor((i - 1) / per), (i - 1) % per
		local inRow = math.min(per, n - row * per)
		local x = (width - cell) / 2
		if inRow > 1 then
			local step = cell + (width - 2 * pad - inRow * cell) / (inRow - 1)
			-- (2.1.117: the Book frame's rail has its own step from one button to the next; a short row in the middle)
			if chart.step and chart.step < step then
				step = chart.step
			end
			x = (width - cell - (inRow - 1) * step) / 2 + col * step
		end
		b:SetSize(cell, cell)
		b:ClearAllPoints()
		b:Show()
		b:SetPoint("TOPLEFT", x, -(padTop + row * (cell + rowGap)))
		-- (b.chartIcon: the share the chart's own picture for this button takes, chart.Glyph's answer)
		local icon = cell * (b.chartIcon or chart.icon)
		b.icon:SetSize(icon, icon)
		if b.ringedIcon and not b.chartIcon then
			MelloUI.Icons.Fit(b.icon)
		end
	end
	chart.Rail(bar, true)   -- (the rail for the rows the bar has now)
end

local function LayoutBar()
	if not bar then
		return
	end
	-- (2.1.116) on the chart's rail (Chart.Get), else the grid
	local chart = Chart.Get()
	if chart then
		Chart.Lay(chart)
	else
		local rows = math.ceil(#KINDS / PER_ROW)
		-- a medallion needs room for its rim; on the kit every icon has one
		-- (round or square), and the BUTTON is the rim: the icon is fitted
		-- into its opening
		local ring, kit = RowRing()
		local icon, gap = ICON, GAP
		local cell = icon * ring
		local inset = kit and 0 or (cell - icon) / 2
		local merged = Merged()
		local perRow, pad, width, height = PER_ROW
		local vgap = gap   -- (between two rows)
		if GroupsOn() then
			-- one row of groups, GAP above and under it
			perRow, pad = #bar.buttons, GAP
			width, cell, gap = GroupRow()
			icon = cell / ring
			inset = kit and 0 or (cell - icon) / 2
			height = cell + 2 * pad
		else
			width = PER_ROW * cell + (PER_ROW + 1) * gap
			if merged then
				-- as wide as the map: the cells made smaller where five do not fit
				-- the game's map at 100 % (user, 2026-09-23: "the buttons are not
				-- quite fitting the borders"), smaller still only on a narrower map
				-- (never grown with a wider one: MAP_HOME), then spread evenly
				-- across it; the rows minGap apart, as at 100 %
				local map = MapFrame()
				local okW, mapW = pcall(map.GetWidth, map)
				if okW and mapW and not IsSecret(mapW) and mapW > 0 then
					width = mapW
					local minGap = 4
					local fit = (math.min(mapW, MAP_HOME) - (PER_ROW + 1) * minGap) / PER_ROW
					if cell > fit then
						local k = fit / cell
						cell, icon = fit, icon * k
						inset = kit and 0 or (cell - icon) / 2
					end
					gap = (mapW - PER_ROW * cell) / (PER_ROW + 1)
					vgap = minGap
				end
			end
			pad = vgap
			height = rows * cell + (rows + 1) * vgap
		end
		bar:SetSize(width, height)
		for i, b in ipairs(bar.buttons) do
			local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
			b:SetSize(kit and cell or icon, kit and cell or icon)
			b:ClearAllPoints()
			b:Show()
			b:SetPoint("TOPLEFT", gap + col * (cell + gap) + inset, -(pad + row * (cell + vgap) + inset))
			if b.rim then
				LayRim(b, b.rimGame)   -- (the rim at this size: the game's ring under the Default skin, MelloUI.Skin)
			end
			if b.ringedIcon then
				-- (0.25.0) one of the set's icons, at this size: as large as the old rim reached round the icon, and its
				-- round light the same in every look (it wears no kit rim); the game's map icon in its ring's opening
				local w = icon * RINGED_GROW * (b.rimGame and GAME_OPENING or 1)
				b.icon:SetSize(w, w)
				MelloUI.Icons.Fit(b.icon)   -- (a game picture at most its own size)
				RingedLight(b)
			else
				LayLight(b, M.db.roundIcons and true or false, kit)
			end
		end
		if kit then
			for _, b in ipairs(bar.buttons) do
				for _, key in ipairs({ "kitRoundRim", "kitSquareRim" }) do
					local rim = b[key]
					if rim and rim:IsShown() and rim.icon then
						MelloUI.Kit:SlotPlaceIcon(rim)
					end
				end
			end
		end
	end
	-- hung where the column under the minimap keeps it (MinimapPanel's
	-- column: under the map by the bar's offset, or under the divider
	-- merged; audit, 2026-09-24, rank 18). MinimapPanel is always there with
	-- its ColumnSlot by now (its file loads before any module starts): the
	-- two fallbacks that stood here never ran (options audit, 2026-10-05)
	bar:ClearAllPoints()
	local mp = MelloUI:GetModule("MinimapPanel")
	if mp then
		local rel, relPoint, x, y = mp:ColumnSlot("services")
		bar:SetPoint("TOP", rel, relPoint, x, y)
	end
end

-- The bar laid out, shown or hidden: the column under the minimap laid again
-- (MinimapPanel lays its frame round the map and the bar first while it is
-- on). The game's objective tracker is an Edit Mode system and nothing here
-- ever moves it: an anchor set by addon code taints what Edit Mode reads
-- back on exit. (The objective tracker's panel has no layout to call: the
-- call the bar made to it did nothing; audit, 2026-09-24, rank 18.)
local function TellColumn()
	local mp = MelloUI:GetModule("MinimapPanel")
	if not mp then
		return
	end
	if mp.isEnabled and mp.Relayout then
		mp:Relayout()
	elseif mp.LayColumn then
		mp:LayColumn()
	end
end

local function ApplyIconShape()
	if not bar then
		return
	end
	local round = M.db.roundIcons and true or false
	local kit = KitOn()
	local Skin = rawget(MelloUI, "Skin")
	-- (2.1.116) on the chart's rail: each button in its slot (Chart.Icon); else the rail and the slots off
	local chart = Chart.Get()
	if not chart then
		local mp = MelloUI:GetModule("MinimapPanel")
		if mp and mp.ServicesUnchart then
			mp:ServicesUnchart()
		end
	end
	for _, b in ipairs(bar.buttons) do
		if not b.mask then
			b.mask = b:CreateMaskTexture()
			b.mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			b.mask:SetAllPoints(b.icon)
			b.rim = b:CreateTexture(nil, "OVERLAY")
		end
		local of = b.kind or b.group
		local crop = 0
		if chart then
			crop = Chart.Icon(b, of, round, chart)
		else
			local game = of and Skin and Skin.Icon(of.icon) or nil
			b.rimGame = game and true or false
			LayRim(b, game)   -- (every pass: the button's size is the bar's, laid after it was made)
			if b.disc then
				b.disc:SetShown(game and true or false)
			end
			b.ringedIcon = (of and MelloUI.Widgets.IconRinged(of.icon)) and true or nil
			if b.ringedIcon then
				-- (0.25.0) one of the set's Services icons: whole, its own disc and ring, as large as the old rim
				-- reached round the button, with no rim of ours or the kit's over it (Round Icons or not); (1.2.4) under
				-- the Default skin the game's map icon for it in the game's gold ring, on its dark disc, as large
				b.icon:RemoveMaskTexture(b.mask)
				b.rim:SetShown(game and true or false)
				for _, key in ipairs({ "kitRoundRim", "kitSquareRim" }) do
					if b[key] then
						b[key]:Hide()
					end
				end
				local w = b:GetWidth() * RINGED_GROW * (game and GAME_OPENING or 1)
				b.icon:ClearAllPoints()
				b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
				b.icon:SetSize(w, w)
				MelloUI.Icons.Fit(b.icon)   -- (a game picture at most its own size)
				RingedLight(b)
			else
				if round then
					b.icon:AddMaskTexture(b.mask)
					crop = ROUND_CROP
					b.rim:SetShown(not kit)
				else
					b.icon:RemoveMaskTexture(b.mask)
					b.rim:Hide()
				end
				-- the hover glow takes the icon's shape too (user, 2026-09-26: "they
				-- turn round, but the Highlight Glow stays a square"; 2026-10-04: the
				-- round light, no square one cut round)
				LayLight(b, round, kit)
				-- the kit's rim (SR2 round; square for square icons), the icon in
				-- its opening; the game's anchors back when the kit is off
				if kit then
					local want = KitRim(b, round)
					for _, key in ipairs({ "kitRoundRim", "kitSquareRim" }) do
						if b[key] then
							b[key]:SetShown(b[key] == want)
						end
					end
					want.icon = b.icon
					MelloUI.Kit:SlotPlaceIcon(want)
				else
					for _, key in ipairs({ "kitRoundRim", "kitSquareRim" }) do
						if b[key] then
							b[key]:Hide()
						end
					end
					b.icon:ClearAllPoints()
					b.icon:SetAllPoints(b)
				end
			end
		end
		Pic(b.icon, of and of.icon, crop)   -- (laid: its copy for the size it has now)
		b.chartIcon = nil
		if chart and chart.Glyph then
			-- (2.1.117) the Book frame: ChatGPT's picture as the button's own where it painted one for it -- the
			-- concept's button whole, or a glyph in the ring (its state stays the button's own: greyed while none is
			-- known here; Dungeon Call's by its switch); the answer is the picture's share of the button's body
			b.chartIcon = chart.Glyph(b, of, of and of.call and not Call.On() or false) or nil
		end
	end
	if round then
		-- Dark Mode shades the rims with the minimap art.
		local dark = MelloUI:GetModule("DarkMode")
		if dark and dark.isEnabled and dark.Reapply then
			dark:Reapply("minimap")
		end
	end
	local merged = Merged()
	BarStone(merged and not chart)   -- (the chart's rail is the row's ground)
	if bar.SetBackdrop then
		local plain = false
		-- (2.1.117: not merged under the Book frame, the chart's own bar painting is its box: MinimapKit's Gild.Bar)
		if merged or chart then
			SetKitBox(bar, false)   -- the minimap's frame is its border, its stone the ground
			bar:SetBackdrop(nil)
		else
			plain = not SetKitBox(bar, kit)
		end
		PlainBarBox(plain)
	end
	if chart then
		chart.Rail(bar, true)
	end
	-- the nearest-service menu and the trays on the same box (SV1)
	MenuBox(kit)
end

-- (2.1.78; a controller player's blocked-actions report on 2.1.75, 2026-11-23: an addon showed its minimap button in a
-- fight, Addon.Changed laid the bar, and the game refused its size, place, level and show, then the minimap frame's
-- and the cluster's clamp after it) The bar and the column under the minimap are laid out of combat only: something
-- protected can hang from them (in the Gamepad UI the minimap cluster itself is), and what changed in a fight is laid
-- once it is over, from what stands then.
local function ApplyBar()
	if InCombatLockdown() then
		MelloUI.Schedule:WhenOutOfCombat(ApplyBar, "Services: the bar laid")
		return
	end
	if M.db.showBar and M.isEnabled then
		CreateBar()
	end
	if bar then
		UseButtons()
		LayerBar()
		bar:SetShown(M.isEnabled and M.db.showBar and true or false)
		if bar:IsShown() then
			RefreshBar()
		end
		WatchBar(bar:IsVisible())
	end
	ApplyStand()
	ApplyIconShape()
	LayoutBar()
	TellColumn()
end
-- (0.22.0) the addon buttons changed (made, shown, hidden): the bar laid again with them (Addon.Soon); (1.2.4) only
-- when the list changed, as an addon's load or the login's later look mostly finds the same
function Addon.Changed()
	if bar or Addon.Wanted() then
		if bar and Addon.Same() then
			return
		end
		ApplyBar()
	end
end

-- a profession learned or dropped (SKILL_LINES_CHANGED: every skill point too, the list then as it was)
function Craft.Changed()
	if Craft.Refresh() and bar then
		ApplyBar()
	end
end

--------------------------------------------------------------------------------
-- Minimap button
--------------------------------------------------------------------------------

local function UpdateButtonPosition()
	local button = M.button
	if not button then
		return
	end
	local angle = math.rad(tonumber(M.db.angle) or 205)
	-- where it always sat on the game's 198 wide map (80 from the middle),
	-- in proportion should the map's shown part differ (MinimapPanel's
	-- Width and Height; Edit Mode's Size scales the map's container, not
	-- its width)
	local rx = 80
	local map = MapFrame()
	local okW, w, h = pcall(map.GetSize, map)
	w, h = okW and Num(w) or nil, okW and Num(h) or nil
	if w and w > 0 then
		rx = w * 80 / 198
	end
	local ry = (h and h > 0) and h * 80 / 198 or rx
	local x, y = math.cos(angle) * rx, math.sin(angle) * ry
	-- A square minimap wants the button on its edge, not on a circle.
	if GetMinimapShape then
		local ok, shape = pcall(GetMinimapShape)
		if ok and shape == "SQUARE" then
			local q = math.max(math.abs(math.cos(angle)), math.abs(math.sin(angle)))
			x, y = math.cos(angle) / q * rx, math.sin(angle) / q * ry
		end
	end
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

-- While the button is dragged (its OnUpdate is on only then): it follows the
-- cursor round the minimap.
local function FollowCursor()
	local mx, my = Minimap:GetCenter()
	local cx, cy = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	cx, cy = cx / scale, cy / scale
	M.db.angle = math.deg(math.atan2(cy - my, cx - mx))
	UpdateButtonPosition()
end

local function CreateButton()
	if M.button or not Minimap then
		return
	end
	local button = CreateFrame("Button", "MelloUIServicesButton", Minimap)
	M.button = button
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	MelloUI.Widgets.HoverLight(button, "round")
	local overlay = button:CreateTexture(nil, "OVERLAY")
	overlay:SetSize(53, 53)
	overlay:SetTexture("Interface/Minimap/MiniMap-TrackingBorder")
	overlay:SetPoint("TOPLEFT")
	local background = button:CreateTexture(nil, "BACKGROUND")
	background:SetSize(20, 20)
	background:SetTexture("Interface/Minimap/UI-Minimap-Background")
	background:SetPoint("TOPLEFT", 7, -5)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetSize(17, 17)
	icon:SetTexture("Interface/Icons/INV_Misc_Map_01")
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon:SetPoint("TOPLEFT", 7, -6)
	button.icon = icon
	Perf.SetScript(button, "OnClick", function(self, mouse)
		if mouse == "RightButton" then
			local R = MelloUI.Route
			if R and R.Clear then
				R:Clear()
			end
			if C_Map.ClearUserWaypoint then
				pcall(C_Map.ClearUserWaypoint)
			end
			if menu then
				menu:Hide()
			end
			return
		end
		ToggleMenu(self)
	end)
	Perf.SetScript(button, "OnEnter", function(self)
		-- (the palette's gold and text, as MelloUI's one tooltip; the reskin
		-- off, the game's)
		local P = MelloUI.Look.TipPalette()
		local gold, text = P.selectedTrim, P.text
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText(Tr("Services"), gold[1], gold[2], gold[3])
		MelloUI.Widgets.TipHint(GameTooltip, Tr("Click: the list of the nearest services."), text[1], text[2], text[3], true)
		MelloUI.Widgets.TipHint(GameTooltip, Tr("Right-click: stop the route.  Drag: move the button."), text[1], text[2], text[3], true)
		GameTooltip:Show()
	end)
	Perf.SetScript(button, "OnLeave", function() GameTooltip:Hide() end)
	Perf.SetScript(button, "OnDragStart", function(self)
		self.dragging = true
		GameTooltip:Hide()
		Perf.SetScript(self, "OnUpdate", FollowCursor)
	end)
	Perf.SetScript(button, "OnDragStop", function(self)
		self.dragging = nil
		Perf.SetScript(self, "OnUpdate", nil)
		MelloUI:NotifySettingChanged(M.name, "angle", M.db.angle)
	end)
	UpdateButtonPosition()
end

local function ApplyButton()
	if M.db.showButton and M.isEnabled then
		CreateButton()
	end
	if M.button then
		M.button:SetShown(M.isEnabled and M.db.showButton and true or false)
		UpdateButtonPosition()
	end
end

--------------------------------------------------------------------------------
-- Slash command and lifecycle
--------------------------------------------------------------------------------

SLASH_MELLOSERVICES1 = "/services"
SlashCmdList.MELLOSERVICES = function(msg)
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if msg == "" then
		ToggleMenu(M.button)
		return
	end
	for _, list in ipairs({ KINDS, STATIONS }) do
		for _, kind in ipairs(list) do
			if kind.key == msg or kind.label:lower() == msg or kind.label:lower():find(msg, 1, true) == 1 then
				GoTo(kind)
				return
			end
		end
	end
	MelloUI:Print("/services  |  /services repair | mailbox | innkeeper | flight | auction | bank | class trainer | profession trainer | barber | transmog | anvil | forge | cooking fire | moonwell")
end

function M:OnInit(db)
	self.db = db
end

-- the map's own size changed by the game: the bar and the minimap button's
-- place fitted to it again (Edit Mode's Size scales the map's container,
-- not the map: Edit Mode's close, below, fits them then)
local function Resized()
	ApplyBar()
	UpdateButtonPosition()
end

local relayoutHooked = false
local function HookRelayout()
	if relayoutHooked then
		return
	end
	relayoutHooked = true
	-- the minimap can be resized or moved in Edit Mode: fit the stand and the bar again
	if Minimap and Minimap.HookScript then
		Perf.HookScript(Minimap, "OnSizeChanged", function() C_Timer.After(0, Resized) end)
	end
	-- and when Edit Mode closes (the kit's one Edit Mode registration, the
	-- bus's 'editmode'; audit, 2026-09-24)
	MelloUI:On("editmode", function(entering)
		if not entering then
			C_Timer.After(0, ApplyBar)
		end
	end, M)
end

local coverWatched = false

function M:OnEnable(db)
	self.db = db
	ForgetTaxis()
	HookRelayout()
	ApplyButton()
	ApplyBar()
	if not coverWatched and MelloUI.Kit and MelloUI.Kit.OnCover then
		coverWatched = true
		MelloUI.Kit:OnCover(function(group)
			if group == "minimap" and M.isEnabled then
				ApplyBar()   -- the bar's look goes with the painted minimap
			end
		end)
	end
	for _, event in ipairs(EVENTS) do
		pcall(eventFrame.RegisterEvent, eventFrame, event)
	end
	if not Addon.later then
		Addon.later = true
		C_Timer.After(5, Addon.Soon)   -- (1.2.4) once, for the addon buttons made on a timer after the login
	end
end

function M:OnDisable()
	eventFrame:UnregisterAllEvents()
	if M.button then
		M.button:Hide()
	end
	if bar then
		bar:Hide()
	end
	if menu then
		menu:Hide()
	end
	Addon.GiveAll()   -- (0.22.0) the addons' buttons back on the minimap
	Addon.Settle()    -- (2.1.117) on its edge as it is now
	ApplyStand()
	-- (also a profile load's restart: MinimapPanel lays the map out with the
	-- new settings here, its mask and shape answer included, before OnEnable
	-- puts the minimap button on that shape's edge)
	TellColumn()
end

-- The minimap's frame changed (its shape, border, Merge With Services, its
-- size): the bar laid out again, without calling back (MinimapPanel lays
-- itself out), and the minimap button's place with the map
function M:LayoutForMinimap()
	if bar and M.isEnabled then
		ApplyIconShape()
		LayoutBar()
	end
	UpdateButtonPosition()
end

-- (1.2.4) the skin switched (MelloUI.Skin): the buttons' pictures and rims in its look
MelloUI:On("skin", Perf.Shared("'skin' on the bus: the Services buttons", function()
	if bar and M.isEnabled then
		ApplyIconShape()
	end
end), M)

-- (2.1.116) Dungeon Call switched (its button, its page, a slash): its button's picture follows
MelloUI:On("module", Perf.Shared("'module' on the bus: the Services' Dungeon Call switch", function(name)
	if name ~= Call.MODULE then
		return
	end
	for _, group in ipairs(GROUPS) do
		if group.call then
			group.icon = Call.Icon()
		end
	end
	if bar and bar.groupButtons and M.isEnabled then
		-- (then the row's sizes again, as LayoutForMinimap does: ApplyIconShape sizes a set icon by the button, which
		-- under the kit is the whole cell; LayoutBar by the icon in it. Alone it grew every picture of the row with
		-- the switch's click in Oldschool: the user's screenshots, 2026-12-04)
		ApplyIconShape()
		LayoutBar()
	end
end), M)

-- (2.1.104) a look's icon set switched (the bus's 'icons'): the set pictures' lights in its shape (RingedLight)
MelloUI:On("icons", Perf.Shared("'icons' on the bus: the Services set pictures' lights", function()
	if bar and M.isEnabled then
		for _, b in ipairs(bar.buttons) do
			if b.ringedIcon then
				RingedLight(b)
			end
		end
	end
end), M)

-- A live language choice invalidates the formatted cache by its language code;
-- close the old tooltip/tray so it cannot keep showing the previous wording.
MelloUI:On("language", function()
	if not M.isEnabled then
		return
	end
	if GameTooltip then
		GameTooltip:Hide()
	end
	if menu then
		menu:Hide()
	end
end, M)

-- MinimapPanel's question about the row under the map (its column, layout
-- E), asked at call time: `groups`, true while the buttons stand as ONE row
-- of groups (the merged frame's divider rail then keeps its "Services" name
-- beside Route's distance line and puts the clock on the zone band), and the
-- row's height in the bar's own units;
-- otherwise false, nil (the bar's own height, as always). Makes nothing.
function M:ColumnRow()
	if not (self.isEnabled and self.db and self.db.showBar and GroupsOn()) then
		return false, nil
	end
	-- (2.1.116: on the chart's rail its rows are the bar's own height)
	if bar and Chart.Get() then
		return true, nil
	end
	local _, cell = GroupRow()
	return true, cell + 2 * GAP
end

-- The public routing (0.14.0: the reminders, the Errands group). `kind`: a
-- key -- "repair", "mailbox", "innkeeper", "flight", "auction", "banker",
-- "classtrainer", "proftrainer", "barber", "transmog" or "vendor", a crafting
-- station ("anvil", "forge", "cookfire", "moonwell"), or its own class's "pettrainer", "demontrainer" or "portaltrainer" -- or a kind
-- of this file's. Asked at the caller's moments (a click, a reminder's
-- check), never per frame; the Services module on or off (Route must be on).
--
-- M:GoTo(kind[, opts]) -> true, or false and why ("unknown", "off",
-- "noplace", "none"): routes to the nearest one by road, with Route's notice,
-- or says why not ("Can't place you on this map ..." / "No ... known on this
-- continent yet."). opts: profession (a PROFESSIONS key such as "cooking",
-- the proftrainer's), letters (a vendor's restock families: "df" food and
-- drink, "ab" ammunition, "r" reagents), skip ({ [NPC name] = true }: the
-- shipped rows of those NPCs passed over), extra (a list of candidates { name,
-- sub, cont, wx, wy } or { name, sub, mapID, x, y }: learned ones), what (the
-- notice's name for it), label (the route's name), fallback (a kind key for
-- when none is known: "innkeeper"). For a click only: it makes a table per
-- candidate on the player's continent (the nearest six chosen by road), so
-- a check asks M:Nearest, which makes none.
function M:GoTo(kind, opts)
	kind = KindOf(kind)
	if not kind then
		return false, "unknown"
	end
	return GoTo(kind, type(opts) == "table" and opts or nil)
end

-- M:Find(kind, opts, done) (2.1.128): as M:GoTo, but the one found is handed to done(candidate, label, seconds)
-- -- the candidate { name, sub, cont, wx, wy } or { name, sub, mapID, x, y } -- instead of routed to; done(nil, why)
-- when there is none ("unknown", "off", "noplace", "none"). Nothing is said. For a click or a moment, as M:GoTo.
function M:Find(kind, opts, done)
	if type(done) ~= "function" then
		return
	end
	kind = KindOf(kind)
	if not kind then
		done(nil, "unknown")
		return
	end
	Find(kind, type(opts) == "table" and opts or nil, done)
end

-- M:Nearest(kind[, opts]) -> yards, name, subname: the nearest one by
-- straight line on the player's continent, read now (the player's place read
-- once); or nil and why ("unknown", "off", "noplace", "none"). opts:
-- profession, letters, skip, extra (as M:GoTo). Makes no table, with or
-- without them (the filter is one kept table): the call for a check.
function M:Nearest(kind, opts)
	kind = KindOf(kind)
	if not kind then
		return nil, "unknown"
	end
	local R = Route()
	if not R then
		return nil, "off"
	end
	if type(opts) ~= "table" then
		opts = nil
	end
	local d, name, sub = ScanKind(kind, false, nil, nil, Profession(opts), Filter(opts))
	if d then
		return d, name, sub
	end
	return nil, Placed(R) and "none" or "noplace"
end

-- M:LearnedPlaces() -> the places recorded in game, { ["kind|name|mapID"] =
-- { kind, name, sub, mapID, x, y, ... } }: Route's store, or this module's
-- own while Route's is missing. Read it; record through M:Learn.
function M:LearnedPlaces()
	return Learned()
end

-- M:Learn(kindKey, name, sub, create) -> the recorded place of that NPC on
-- the player's map, made at the player's place unless create is false, and
-- the NPC's name (name nil: the NPC whose window is open). nil (and the
-- name) when the player has no place on this map, or when none is kept and
-- create is false. Its user may keep fields of its own on the entry
-- (Restock: sells, items).
function M:Learn(kindKey, name, sub, create)
	if name == nil then
		name = NPCName()
	end
	if type(kindKey) ~= "string" or type(name) ~= "string" or name == "" then
		return nil, nil
	end
	local mapID, x, y = PlayerMapPoint()
	if not mapID then
		return nil, name
	end
	local learned = Learned()
	local key = kindKey .. "|" .. name .. "|" .. mapID
	local e = learned[key]
	if not e and create ~= false then
		e = { kind = kindKey, name = name, sub = sub or "", mapID = mapID, x = x, y = y }
		learned[key] = e
	end
	return e, name
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	if key == "trayDrawer" then
		return   -- (0.22.1: read as each tray opens)
	end
	ApplyButton()
	ApplyBar()
end

MelloUI:Profile("Services", "service window events", eventFrame)
