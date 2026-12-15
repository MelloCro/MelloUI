--------------------------------------------------------------------------------
-- MelloUI - Bag Window: the bags by kind (0.19.0)
--
-- The user, 2026-10-04 (after the bag addon study): "sketch first", then A of
-- MelloUI-BuildData/output/bag_view_sketch/bag_view_looks.jpg. One bag window
-- of MelloUI's own in place of the game's: a heading over each kind of item,
-- small kinds side by side in a row, the empty slots folded into one. The
-- plan and every decision: docs/plans/bag-window.md.
--
-- Kinds (0.20.4: the game's item types, bag_kinds_sketch): an item goes to the
-- first that takes it (KindOf): Recent (the game's new-item mark; kept in
-- Recent until the window closes, so a hovered item does not jump away under
-- the mouse), Junk (poor quality), Quest, Hearthstone, then its type --
-- Consumable, Weapon, Armour, Reagent, Trade Goods, Recipe, Projectile, Bag,
-- Quiver, Key, Miscellaneous -- else Other; an item the player placed (dropped
-- on a kind's + slot, shown while an item is held) goes there first. Shown in the
-- player's order (Windows > Bags > Kinds: lines between them, groups with a
-- fold arrow), Empty
-- (0.21.1, bag_own_kinds_sketch, the user's picks) the player's own kinds:
-- each takes what is dropped on its + slot and what its rule matches (an
-- item type and subtype, a word in the name, a quality), before the game's
-- kinds, the higher on the list first; any kind renamed, any kind split by
-- item type (a heading per type in its place -- 0.19.0's Split Trade Goods
-- is Trade Goods' own); each kind's settings open under its row on the list.
-- The bank by kind (0.21.1, the user's pick: inside the game's bank window):
-- the same engine lays the bank's items in the same kinds where the game's
-- bank grid stood (a view each: BAGS, BANK); the bank window stays the game's
-- the first free slot's own button with the number of free slots on it (an item
-- dropped there goes into that slot), one more for each special bag type
-- with room (its rim in the bag type's colour, as every slot of such a bag).
-- A heading clicked folds its kind into one slot (its first item, the kind's
-- count beside it), kept per character. Junk's heading shows what it sells
-- for, and at a vendor a Sell Junk button (the game's own sell-all-junk).
-- The Reagent Bag (0.22.0, a player's report; the user's side tabs): with one
-- on, two side tabs on the window's left, Backpack and Reagent Bag, each
-- laying its bags by kind in the same window; an item dropped on a tab goes
-- into that bag's first free slot. The game's Reagent Bag window
-- (ContainerFrame6) is held under the same hidden holder as its combined one.
--
-- How it stays out of the game's way:
--   * the game keeps deciding when the bags are open. Combined Bags is held
--     on (its CVar, put back when this goes off), so the held bags are all
--     in the game's one combined window, and that window is re-parented to a
--     hidden holder: the game's IsBagOpen and its toggles read IsShown, which
--     the holder leaves alone, so every open and close the game does (the
--     bag key, the backpack button, a vendor, the bank, mail, trade, the
--     auction house, Escape) still happens -- and nothing of the game's
--     window is drawn or can be clicked (its OnShow, its layout, never run).
--     Post-hooks on the game's bag functions show or hide this window from
--     it; this window's close button and Escape hide the game's with :Hide(),
--     as the game's own backpack toggle does. The bank's bags keep their own
--     windows. No global replaced, no key written on a game frame.
--   * the item buttons are the game's ContainerFrameItemButtonTemplate (use,
--     sell, deposit at the bank, split, drag, the tooltip, the cooldown: the
--     game's own code), each in a holder frame per bag whose ID is the bag
--     (the button's GetBagID reads its parent's ID, its own ID is the slot):
--     no Initialize, no attribute, nothing the game's code reads is written.
--     They are dressed by the game's bag slots' own dressing
--     (BackpackPanel:DressSlots) while the kit is on. Their quality gems and
--     Grey Out Junk come from Tweaks' engine (MelloUI.ItemGems): each holder
--     is a host of it, its buttons found at their first fill.
-- Nothing at login: the window and its buttons are made on the first open.
-- While it is hidden it listens to nothing; it is laid out again on each open.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("BagWindow")
local Shared, hooksecurefunc, C_Timer = Perf.Shared, Perf.hooksecurefunc, Perf.C_Timer
local Kit = MelloUI.Kit
local W = MelloUI.Widgets
local Look = MelloUI.Look
local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number

local function F(fmt, ...)
	W.Tr(fmt) -- load the selected catalogue before formatting a translated string
	return MelloUI.Lang.F(fmt, ...)
end

-- (the user, 2026-10-04: "what kind of customization options can we give the players?" -- the kinds and the layout
-- picked; their own kinds, saved searches, come with a sketch first)
local RECENT_FOR = {
	{ value = "close", label = "Until The Bags Close" },
	{ value = "hover", label = "Until Hovered" },
	{ value = "minutes", label = "For 5 Minutes" },
}
local SORT_BY = {
	{ value = "quality", label = "Quality" },
	{ value = "name", label = "Name" },
	{ value = "newest", label = "Newest First" },
	{ value = "level", label = "Item Level" },
}

-- (0.20.4) the room round the Kinds list on its row. (2.1.13) The row is as tall as the list: M.KindRowHeight, D.ListHeight
local KINDS_PAD = 12

local M   -- (the Kinds row's build reads it)
M = MelloUI:RegisterModule("BagWindow", {
	-- (2.1.49; pmyszczynski, GitHub issue #8: "Bags by Kind" read as a sorting option, but it is the whole window)
	title = "MelloUI Bag Window",
	slash = "bags",   -- (0.21.3: /mello bags loot, /mello bags coins)
	desc = "MelloUI's own bag window: your bags in one window, sorted by kind (new items, gear, quest items, consumables, junk and more). Off: the game's bags. While Baganator, Bagnon, ArkInventory or BetterBags runs it steps aside by itself (the Addons page).",
	icon = "Interface\\Icons\\INV_Misc_Bag_08",
	flavour = "A place for everything, and everything under its heading.",
	-- (no group: its rows sit on the Windows page, the bag window's)
	enabledByDefault = true,
	keep = { "seen", "seenN" },   -- (1.2.4, pr-01's G1) the player's own record of the items seen: never in a profile
	defaults = { recentFor = "close", columns = 10, itemSize = 37, foldEmpty = true, sortBy = "quality", bank = true,
		lootFlight = true, itemsGlide = true, moneyRoll = true, fullWarning = true, specialBags = true,
		reagentWithBags = false, currencies = true, bulkMove = true },
	options = {
		-- (0.20.4; the user, 2026-10-11: "the categories have a priority, whats shown on top ... most people have their
		-- hearthstone on top", look A of bag_kinds_sketch: the kinds in the player's order, lines and groups among them,
		-- a tick each -- the Recent / Gear / Quest / Consumables / Junk / Trade Goods Kind switches folded in)
		{ type = "canvas", key = "kinds", name = "Kinds",
		  heightAt = function()
			return M.KindRowHeight()
		  end,
		  search = "kinds order categories priority hearthstone groups lines separator equipment crafting recent junk own custom new add rename subcategories split type subtype rule",
		  desc = "The kinds your bag window sorts items into, top first. Drag to reorder, untick to hide, Add kind to make your own; double-click a name to rename it, its cog opens its settings.",
		  build = function(canvas, width)
			M.BuildKindList(canvas, width)
		  end },
		-- (0.20.4, stage 2 of bag_kinds_sketch; the user: "picking up an item does not show that i can manually place
		-- that item into a group") the + slots while an item is held; the placed items forgotten here
		{ type = "button", name = "Items You Placed", text = "Forget",
		  search = "place drop plus slot item kind assign",
		  desc = "While you hold an item, drop it on a kind's + to always sort it there. Forget puts every placed item back.",
		  onClick = function()
			MelloUI:NotifySettingChanged("BagWindow", "placed", nil)
		  end },
		-- (0.21.1; the user, 2026-10-13: "modification to bank aswell" -- the kinds inside the game's bank window)
		{ type = "toggle", key = "bank", name = "Bank by Kind",
		  search = "bank kinds sorted categories banker",
		  desc = "Your bank sorted by the same kinds as your bags. Off: the game's grid." },
		-- (2.1.109; Wolvegrimm on Discord: "Deposit all reagents except Leather, or Herbs ... Same for withdrawal" --
		-- the user's pick B of deposit_kinds_sketch, the buttons in the bank windows alone)
		{ type = "toggle", key = "bulkMove", name = "Deposit By Kind",
		  search = "deposit take out withdraw reagents materials bank guild bank kinds all cloth leather herbs",
		  desc = "Two buttons in the bank and the guild bank. Deposit moves every stack of the kinds you ticked from your bags in, Take Out moves its own ticked kinds out. The arrow next to a button picks its kinds." },
		{ type = "dropdown", key = "recentFor", name = "Recent Lasts", values = RECENT_FOR,
		  desc = "How long new items stay under Recent: until you close your bags, until you point at them, or 5 minutes." },
		{ type = "slider", key = "columns", name = "Columns", min = 8, max = 16, step = 1,
		  desc = "How many slots wide the bag window is." },
		{ type = "slider", key = "itemSize", name = "Item Size", min = 30, max = 46, step = 1,
		  desc = "The size of the item slots. 37 is the game's size." },
		{ type = "toggle", key = "foldEmpty", name = "Fold Empty Slots",
		  desc = "All empty slots shown as one, with their count." },
		-- (2.1.40; TribalInstincts on Discord: "Ideally, I'd like to be able to see everything I have in one view. With
		-- the same dedicated Empty counter for each bag type"; the user's pick C, Lime, of
		-- BuildData/output/bag_reagent_oneview_sketch) the Reagent Bag in the bags' one view, not on its side tab
		{ type = "toggle", key = "reagentWithBags", name = "Reagent Bag With The Bags",
		  search = "reagent bag one view together tab empty lime",
		  desc = "The Reagent Bag's items among your bags' kinds in one view, its slots in its own colour and its free slots in an Empty slot of their own, instead of on its own side tab." },
		-- (2.1.26; Nixxen in feature-requests: "it would be nice to see which items were currently in that bag", the
		-- user's pick 1B of BuildData/output/bag_special_kinds_sketch) a special bag's slots in its colour, the bags at
		-- the window's foot
		{ type = "toggle", key = "specialBags", name = "Special Bags",
		  search = "special bag profession mining herb ammo pouch quiver soul shard enchanting colour color",
		  desc = "Items in a special bag (a mining bag, an herb bag, an ammo pouch, a quiver ...) wear that bag's colour, and the window's foot lists those bags with how full they are." },
		-- (2.1.100; Nixxen on Discord: "Add currency visibility options to the bag", the user's pick C of
		-- bag_currency_sketch) the game's Show on Backpack currencies at the window's foot (CU, The item buttons)
		{ type = "toggle", key = "currencies", name = "Currencies",
		  search = "currency currencies token tokens backpack show honor marks foot",
		  desc = "The currencies you tick Show on Backpack in the game's Currency tab show at the bottom left of the bag window, with their count. Point at one for its tooltip." },
		{ type = "dropdown", key = "sortBy", name = "Sort Items By", values = SORT_BY,
		  desc = "How items are ordered inside each kind." },
		-- (0.21.3; the user, 2026-10-13: "Yes to all" to the animation previews, and "more impactfull animations
		-- depending on the rarity of the item")
		{ type = "toggle", key = "lootFlight", play = "loot", name = "Loot Flight",
		  search = "loot animation fly flight rarity quality legendary epic",
		  desc = "Looted items fly into your bag window; the rarer the item, the bigger the effect." },
		-- (0.22.1; the user, 2026-10-14: "make a preview on 1, 2, 3, 4 aand 5", then "build all 5" -- previews round 2)
		{ type = "toggle", key = "itemsGlide", play = "glide", name = "Items Glide",
		  search = "animation glide slide move items slots reorder sort tab fade",
		  desc = "Items glide to their new slots instead of jumping." },
		{ type = "toggle", key = "moneyRoll", play = "money", name = "Rolling Money",
		  search = "animation money gold count roll counter",
		  desc = "Your money counts up or down to its new amount." },
		{ type = "toggle", key = "fullWarning", play = "full", name = "Bags Full Warning",
		  search = "bags full inventory space empty slots warning shake red",
		  desc = "The bag window shakes and flashes red when your bags are full." },
	},
})

local AREA = "backpack"   -- the bag windows' look (Kit.Areas)

-- the window's grid, in UI units (the game's combined bags: 37 px slots, 5 apart, ten across); SLOT and COLS are
-- the player's (Item Size, Columns: Grid)
local G = {
	BASE = 37,       -- the game's slot (the template's size): a slot of another size is the button scaled
	SLOT = 37, GAP = 5, COLS = 10,
	SIDE = 12,       -- the content's inset from the window's sides
	TOP = 74,        -- the content's top below the window's top (the title rail, the search row, the ring's foot)
	SEARCH_X = 70,   -- the search box's left, past the ring (the painted look's: the game's portrait corner; FitSearch)
	FIELD_IN = 5,    -- the search field's own edge this far left of its box (W.FlatField's span: the game's box art's)
	-- (0.20.1, the window pass: the search field on its buttons' line, as tall as their plates -- the user's pick E,
	-- THE text field)
	ROW_Y = -32,     -- the search row's top below the window's top (the sort / bin / settings buttons and the box)
	ROW_H = 26,      -- its height: the buttons' (the game's sort button's) and the search field's
	PANEL_PAD = 6,   -- the dark panel round the items
	PANEL_ALPHA = 0.9,
	FOOT = 38,       -- the money row under the content (and its dark panel)
	-- (0.20.1, the user: the items' panel "needs to be readjusted to fit inside the thick borders") with the kit look
	-- on, the side inset and the foot from the window rail's own depth (Insets): the panel EDGE_GAP clear of the rails
	EDGE_GAP = 4,
	MONEY_Y = 12,    -- the money's bottom above the window's bottom (the plain look's; past the bottom rail in the kit's)
	MONEY_H = 14,    -- the money row's height
	HEAD = 17,       -- a kind's heading above its items
	ROW_GAP = 8,     -- between rows of kinds
	KIND_GAP = 15,   -- between kinds side by side
	GROUP_H = 23,    -- (0.20.4) a group's heading over its kinds
	LINE_GAP = 10,   -- (0.20.4) a line, and the room under it
	-- (0.22.0) the Reagent Bag's side tabs: the game's side tabs (their look, the kit's dress) at this share of their
	-- size (the user, 2026-10-14: "reduce its size to a reasonable size" -- about an item slot), on the window's left
	-- below the ring, TAB_GAP apart
	REAGENT = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag or 5,
	TAB_SCALE = 0.7, TAB_Y = 68, TAB_GAP = 4,
	-- (2.1.116) what the book's backpack lays otherwise (M.Look: its own while it dresses the bags): a heading's and a
	-- group's own height, the room a heading's name takes past it, a folded one's mark, the name's inset (folded: past
	-- the mark), the Junk worth's and Sell Junk's inset from the heading's right, the room Sell Junk takes, a group's
	-- name inset, the money's inset past the side's
	HEAD_H = 17, GROUP_HEAD_H = 23, HEAD_PAD = 4, FOLD_W = 14, TEXT_IN = 1, FOLD_IN = 14, WORTH_IN = 1, SELL_IN = 0,
	SELL_W = 0, GROUP_TEXT_IN = 19, MONEY_IN = -4,
	-- (2.1.117) the foot's row on a painted money strip (the book's backpack; FootPoint): the strip's middle above the
	-- window's bottom, and where its left block starts from the window's left
	FOOT_MID = false, FOOT_LEFT = false,
}
-- the grid from the player's Columns and Item Size
local function Clamp(v, lo, hi, default)
	v = Num(v) or default
	return math.max(lo, math.min(hi, math.floor(v + 0.5)))
end

local function Grid()
	local db = M.db or {}
	G.COLS = Clamp(db.columns, 8, 16, 10)
	G.SLOT = Clamp(db.itemSize, 30, 46, G.BASE)
	G.SCALE = G.SLOT / G.BASE
	G.PITCH = G.SLOT + G.GAP
	G.CONTENT_W = G.COLS * G.PITCH - G.GAP
	G.INSET, G.FOOT_NOW, G.MONEY_Y_NOW = G.INSET or G.SIDE, G.FOOT_NOW or G.FOOT, G.MONEY_Y_NOW or G.MONEY_Y
	G.WIDTH = G.CONTENT_W + 2 * G.INSET
end
Grid()
M.G = G   -- (the tests)

local TEXT = {
	title = "Bags",
	-- (2.1.49) the pad's prompts under the window (the game's backpack's words)
	padSelect = "Select",
	padUse = "Use",
	padEquip = "Equip",
	padOpen = "Open",
	padSell = "Sell",
	padClose = "Close",
	-- (Y's menu: the game's own words where it has them, CONTEXT_ACTION_LABEL_*)
	padMore = "More",
	padFeed = "Feed to Pet",
	padBind = "Bind to Action Bar",
	padDestroy = "Destroy Item",
	padSplit = "Split Stack",
	padDestroyAsk = "Destroy %s? It cannot be undone.\nPress %s to destroy it, %s to keep it.",
	padSplitAsk = "Split %s: %d of %d.\nD-pad left / right: one fewer / more, up / down: ten. %s splits them off, %s cancels.",
	grip = "Drag to size your bags",
	gripBody = "Wider or narrower changes the columns. Right-click: the standard size.",
	fold = "Click to fold this kind into one slot.",
	unfold = "Click to show every item of this kind.",
	sell = "Sell Junk",
	worth = "Sells for %s",
	free = "%d free |4slot:slots;",
	sort = "Clean Up Bags",
	settings = "Bag Settings",
	settingsTip = "The bag window's options: its kinds and its layout (Windows > Bags).",
	-- (0.22.0) the side tabs
	backpack = "Backpack",
	reagentBag = "Reagent Bag",
	tabFree = "%d of %d slots free",
	tabDrop = "Drop the item here: it goes into this bag's first free slot. Hold it here a moment: the tab opens.",
	-- (0.20.4) the groups, and the Kinds list on Windows > Bags
	foldGroup = "Click to fold this group: only its heading shows.",
	unfoldGroup = "Click to show the kinds of this group.",
	kindsTitle = "Kinds",
	kindsHelp = "Drag a row to order it. Double-click a name to rename it. The cog: a kind's settings.",
	addLine = "Add line",
	addGroup = "Add group",
	resetOrder = "Reset order",
	newGroup = "New group",
	-- (0.21.1) own kinds and a kind's settings (opened under its row)
	addKind = "Add kind",
	newKind = "New kind",
	ownNote = "your own",
	splitNote = "split by type",
	name = "Name",
	split = "Split By Type",
	splitTip = "a heading for each item type",
	takes = "Takes",
	takesTip = "what matches all of these (none set: only what you drop on it)",
	-- (2.1.26) several rules in one kind
	takesAny = "what matches any one of these rules (all of a rule's fields)",
	rule = "Rule %d",
	addRule = "Add Rule",
	removeRule = "Remove Rule",
	-- (2.1.26) Special Bags: a bag the game gives no name
	specialBag = "Special bag",
	itemType = "Item Type",
	subtype = "Subtype",
	nameHas = "Name Contains",
	quality = "Quality",
	any = "Any",
	orBetter = "%s or better",
	dropped = "Items you dropped here: %d",
	forget = "Forget Them",
	remove = "Remove Kind",
	removeAsk = "Remove the kind %s? Its items go back to their own kinds.",
	removeAccept = "Remove",
	-- (0.20.4) the + slots while an item is held
	placeTip = "Drop the item here: it always goes under %s.",
	placeBack = "Drop it here: it goes back under its own kind.",
}

-- The kinds (0.20.4; the user, 2026-10-11: "the categories have a priority, whats shown on top ... most people have
-- their hearthstone on top" -- bag_kinds_sketch): the game's item types. `note`: a line beside it on the Kinds list;
-- `always`: no tick (Other takes what the others pass on, Empty is the free slots)
local KINDS = {
	{ key = "recent", name = "Recent", note = "while you have new items" },
	{ key = "hearth", name = "Hearthstone" },
	{ key = "consumable", name = "Consumable" },
	{ key = "quest", name = "Quest" },
	{ key = "weapon", name = "Weapon" },
	{ key = "armour", name = "Armour" },
	{ key = "reagent", name = "Reagent" },
	{ key = "tradegoods", name = "Trade Goods" },
	{ key = "recipe", name = "Recipe" },
	{ key = "projectile", name = "Projectile" },
	{ key = "bag", name = "Bag" },
	{ key = "quiver", name = "Quiver" },
	{ key = "key", name = "Key" },
	{ key = "misc", name = "Miscellaneous" },
	{ key = "other", name = "Other", always = true },
	{ key = "junk", name = "Junk" },
	{ key = "empty", name = "Empty", always = true, note = "folded into one slot" },
}
local KIND = {}
for _, k in ipairs(KINDS) do
	KIND[k.key] = k
end
M.KINDS = KINDS

-- the order a player starts with (and Reset order's): "-" a line, "group:<name>" a group, its kinds the ones after it
-- up to the next line or group (the sketch's)
local DEFAULT_ORDER = { "recent", "-", "hearth", "consumable", "quest", "-", "group:Equipment", "weapon", "armour", "-",
	"group:Crafting", "reagent", "tradegoods", "recipe", "-", "projectile", "bag", "quiver", "key", "misc", "other", "-",
	"junk", "empty" }

-- an item's class (Enum.ItemClass numbers: this client's) to its kind
local CLASS_KIND = {
	[0] = "consumable",                  -- food, drink, potions, elixirs, scrolls, bandages
	[1] = "bag",
	[2] = "weapon", [4] = "armour",
	[3] = "tradegoods", [7] = "tradegoods",   -- gems, trade goods
	[5] = "reagent",
	[6] = "projectile",
	[9] = "recipe",
	[11] = "quiver",
	[12] = "quest",
	[13] = "key",
	[15] = "misc",
}
local HEARTH = { [6948] = true }   -- the Hearthstone

-- (0.21.1; the user, 2026-10-13: "people ask for a option to add and rename subcategories" -- bag_own_kinds_sketch,
-- the picks: own kinds by drag + rules, Split By Type per kind, every kind renamed) the player's own kinds:
-- db.ownKinds[key] = { name, class, subclass, nameHas, quality } (keys "own:<n>", db.ownN the last n); a game kind's
-- name of the player's: db.kindNames[key]; Split By Type: db.kindSplit[key]
local function IsOwn(key)
	return type(key) == "string" and key:sub(1, 4) == "own:"
end
local function Own(key)
	local own = M.db and type(M.db.ownKinds) == "table" and M.db.ownKinds
	local o = own and IsOwn(key) and own[key]
	return type(o) == "table" and o or nil
end
local function KnownKind(key)
	return KIND[key] ~= nil or Own(key) ~= nil
end
local function KindName(key)
	local o = Own(key)
	local name
	if o then
		name = type(o.name) == "string" and o.name ~= "" and o.name or TEXT.newKind
	else
		local names = M.db and type(M.db.kindNames) == "table" and M.db.kindNames
		local n = names and names[key]
		name = type(n) == "string" and n ~= "" and n or (KIND[key] and KIND[key].name or tostring(key))
	end
	return W.Tr(name)
end
local function Split(key)
	local t = M.db and type(M.db.kindSplit) == "table" and M.db.kindSplit
	return t and t[key] == true or false
end
M.KindName, M.IsOwn = KindName, IsOwn   -- (the tests)

-- an own kind's rule against an item: every condition set must hold (a quality of 10 + q: q or better)
local function Matches(r, quality, classID, subclassID, name)
	if r.class and r.class ~= classID then
		return false
	elseif r.subclass and r.subclass ~= subclassID then
		return false
	elseif r.nameHas and not (type(name) == "string" and name:lower():find(r.nameHas, 1, true)) then
		return false
	elseif r.quality then
		if r.quality >= 10 then
			return (quality or 1) >= r.quality - 10
		end
		return quality == r.quality
	end
	return true
end
local POOR = 0   -- Enum.ItemQuality.Poor
local TRADE_GOODS = 7   -- the trade goods' class (split by its subclasses: Cloth, Leather ...)
local ALL_ON = {}

-- Which kind an item is: the first that takes it, of the kinds switched on
-- (`on`: [kind] = false for a kind unticked, OnTable; a kind off passes its items on: Recent's to their own kind,
-- Junk's, Quest's and Hearthstone's to their type's, the types' to Other). `placed` (0.20.4): [itemID] = the kind the
-- player dropped it on (its + slot), taken after Recent while that kind is on; `rules` (0.21.1): the own kinds' rules
-- in the list's order (Rules), taken next -- before the game's kinds -- by the item's subclass and name too
function M.KindOf(quality, classID, isQuestItem, recent, on, itemID, placed, subclassID, name, rules)
	on = on or ALL_ON
	local mine = placed and itemID and placed[itemID]
	if recent and on.recent ~= false then
		return "recent"
	elseif mine and KnownKind(mine) and mine ~= "recent" and mine ~= "empty" and on[mine] ~= false then
		return mine
	end
	for i = 1, rules and #rules or 0 do
		local r = rules[i]
		if on[r.key] ~= false and Matches(r, quality, classID, subclassID, name) then
			return r.key
		end
	end
	if quality == POOR and on.junk ~= false then
		return "junk"
	elseif (isQuestItem or classID == 12) and on.quest ~= false then
		return "quest"
	elseif itemID and HEARTH[itemID] and on.hearth ~= false then
		return "hearth"
	end
	local kind = CLASS_KIND[classID]
	if kind and kind ~= "quest" and on[kind] ~= false then
		return kind
	end
	return "other"
end

-- the kinds on (the Kinds list's ticks: db.kindOff), as KindOf reads them (one table, reused)
local onNow = {}
local function OnTable()
	local off = M.db and type(M.db.kindOff) == "table" and M.db.kindOff or nil
	wipe(onNow)
	for _, k in ipairs(KINDS) do
		onNow[k.key] = not (off and off[k.key]) and true or false
	end
	for key in pairs(M.db and type(M.db.ownKinds) == "table" and M.db.ownKinds or ALL_ON) do
		onNow[key] = not (off and off[key]) and true or false
	end
	return onNow
end
local function On(key)
	local off = M.db and type(M.db.kindOff) == "table" and M.db.kindOff or nil
	return not (off and off[key])
end

-- (0.20.4) the kinds' old switches -- Recent, Gear, Quest, Consumables, Junk and Trade Goods Kind -- into the Kinds
-- list's ticks: a switch that was off unticks its kinds; the old keys go (at each enable: a profile may bring them)
local OLD_SWITCHES = { recent = { "recent" }, gear = { "weapon", "armour" }, quest = { "quest" },
	consumables = { "consumable" }, junk = { "junk" }, trade = { "reagent", "tradegoods", "recipe" } }
local function Migrate(db)
	-- (0.21.1) Split Trade Goods: Trade Goods' own Split By Type
	if db.splitTrade ~= nil then
		if db.splitTrade == true then
			local t = type(db.kindSplit) == "table" and db.kindSplit or {}
			db.kindSplit = t
			t.tradegoods = true
		end
		db.splitTrade = nil
	end
	for old, kinds in pairs(OLD_SWITCHES) do
		if db[old] ~= nil then
			if db[old] == false then
				local off = type(db.kindOff) == "table" and db.kindOff or {}
				db.kindOff = off
				for _, k in ipairs(kinds) do
					off[k] = true
				end
			end
			db[old] = nil
		end
	end
end
M.Migrate = Migrate   -- (the tests)

-- The player's order (Kinds: db.kindOrder; DEFAULT_ORDER until they change it), read into one table (reused): every
-- known kind once, the lines ("-"), the groups ("group:<name>"); a kind the saved order lacks (one an update added)
-- goes in before Empty
local ord, ordSeen = {}, {}
local function IsGroup(v)
	return type(v) == "string" and v:sub(1, 6) == "group:"
end
local function ReadOrder()
	local saved = M.db and M.db.kindOrder
	local src = (type(saved) == "table" and #saved > 0) and saved or DEFAULT_ORDER
	wipe(ord)
	wipe(ordSeen)
	for _, v in ipairs(src) do
		if v == "-" or IsGroup(v) then
			ord[#ord + 1] = v
		elseif KnownKind(v) and not ordSeen[v] then
			ordSeen[v] = true
			ord[#ord + 1] = v
		end
	end
	local function Missing(key)
		if not ordSeen[key] then
			local at = #ord + 1
			for i, v in ipairs(ord) do
				if v == "empty" then
					at = i
					break
				end
			end
			table.insert(ord, at, key)
			ordSeen[key] = true
		end
	end
	for _, k in ipairs(KINDS) do
		Missing(k.key)
	end
	-- (0.21.1: an own kind the order lacks -- a profile's -- before Empty too)
	for key in pairs(M.db and type(M.db.ownKinds) == "table" and M.db.ownKinds or ALL_ON) do
		if IsOwn(key) then
			Missing(key)
		end
	end
	return ord
end
M.ReadOrder = ReadOrder   -- (the tests)

-- (0.21.1) the own kinds' rules, in the list's order (one table, reused): what KindOf asks. (2.1.26, Nixxen: "add
-- multiple filters to one kind"; the user's pick 2A of bag_special_kinds_sketch) a kind may hold several: its first
-- in its own fields, the others in its `more` ({ class, subclass, nameHas, quality } each); an item matching any one
-- is the kind's, a rule with nothing set takes nothing
local rules = {}
local function Rules()
	local n = 0
	for _, v in ipairs(ReadOrder()) do
		local o = Own(v)
		local more = o and type(o.more) == "table" and o.more or nil
		for i = 0, more and #more or 0 do
			local src = o
			if i > 0 then
				src = more[i]
			end
			local has = type(src) == "table" and type(src.nameHas) == "string" and src.nameHas:match("%S")
				and src.nameHas:lower() or nil
			if type(src) == "table" and (Num(src.class) or Num(src.subclass) or has or Num(src.quality)) then
				n = n + 1
				local r = rules[n] or {}
				rules[n] = r
				r.key, r.class, r.subclass, r.quality, r.nameHas = v, Num(src.class), Num(src.subclass),
					Num(src.quality), has
			end
		end
	end
	for i = #rules, n + 1, -1 do
		rules[i] = nil
	end
	return rules
end
M.Rules = Rules   -- (the tests)

-- Split By Type (0.21.1, any kind; 0.19.0's Split Trade Goods is Trade Goods'): an item's own part of a split kind
-- (its key and its heading: the client's own name of its subtype, else of its type) -- Trade Goods' as Split Trade
-- Goods had them (a trade good by its subtype, a reagent, recipe or gem by its type)
local partNames = {}   -- [key] = the heading, read once
local function SplitKind(parent, classID, subclassID)
	local key
	if parent == "tradegoods" then
		key = classID == TRADE_GOODS and ("trade:7:" .. subclassID) or ("trade:" .. classID)
	else
		key = "split:" .. parent .. ":" .. classID .. ":" .. subclassID
	end
	if not partNames[key] then
		local C = C_Item
		local name
		if (parent ~= "tradegoods" or (classID == TRADE_GOODS and subclassID ~= 0)) and C and C.GetItemSubClassInfo then
			name = C.GetItemSubClassInfo(classID, subclassID)
		end
		if not (type(name) == "string" and name ~= "") and (parent ~= "tradegoods" or classID ~= TRADE_GOODS)
			and C and C.GetItemClassInfo then
			name = C.GetItemClassInfo(classID)
		end
		partNames[key] = type(name) == "string" and name ~= "" and name or KindName(parent)
	end
	return key
end

--------------------------------------------------------------------------------
-- The bags read: every slot of the held bags, each item's kind
--------------------------------------------------------------------------------

local win = { tab = "bags" }   -- the window's parts (made on the first open); tab: the side tab shown ("reagent": the Reagent Bag)
local SB = {}   -- (2.1.26) Special Bags: a special bag's slots in its colour, the bags at the foot (set below, The item buttons)
-- (0.22.1) the window's motion (Items Glide, Rolling Money, Bags Full Warning; previews round 2): each button's last laid
-- place in the content [b] = { x, y }, the rest set with its code below (the end of this file)
local Move = { at = setmetatable({}, { __mode = "k" }), GLIDE = 0.3, POP = 0.25, TAB = 0.18 }
local heldID = {}       -- [bag * 1000 + slot] = itemID: Recent (until the bags close, or for some minutes)
local heldAt = {}       -- [bag * 1000 + slot] = when it was first seen new (For 5 Minutes)
local RECENT_MINUTES = 5

-- (0.21.1) A view: one place the kinds are laid -- the bag window's, the bank window's grid (the user, 2026-10-13:
-- the bank by kind "inside the bank window") -- with its own containers read, buttons, headings, lines and + slots;
-- S the view being read or laid (one engine, the bags' and the bank's alike)
--   containers()   the containers it shows (reused list)
--   recent         Recent and Newest First's records (the bags only: the game marks new items there)
--   content        the frame its kinds are laid on
--   holders [bag] the frame a container's buttons sit in (its ID: the container); slots [bag] = { [slot] = button };
--   made, undressed  every button made, in order, and how many since the last dressing; entries, nEntries the items
--   read; byKind [kind] = its entries; empties, nEmpties the free slots shown; junkWorth (copper; nil while an item's
--   price is not known yet); parts [split kind] = its parts this layout; headings, folds [kind]; groupHeads [group];
--   lines, pluses (made as many as a layout lays); stamp (a layout's); holding (an item held at its last layout);
--   bagColour [bag] = a special bag's colour this read (false: a normal bag), special / nSpecial its special bags
--   ({ bag, colour, used, slots }, 2.1.26)
local function NewView(name, containers, recent)
	local v = { name = name, containers = containers, recent = recent, holders = {}, slots = {}, made = {},
		undressed = 0, entries = {}, nEntries = 0, byKind = {}, empties = {}, nEmpties = 0, junkWorth = 0, parts = {},
		headings = {}, folds = {}, groupHeads = {}, lines = {}, pluses = {}, dressedPitch = nil, stamp = 0, holding = false,
		bagColour = {}, special = {}, nSpecial = 0 }   -- (2.1.26, Special Bags: SB)
	for _, k in ipairs(KINDS) do
		v.byKind[k.key] = {}
	end
	return v
end

-- the held bags the window shows: the backpack and its bag slots, or the Reagent Bag alone on its side tab (0.22.0; a
-- player's report, 2026-10-14: items could not be moved between the two); `all`: every held bag, the Reagent Bag too
local heldBags = {}
local function HeldBags(all)
	local inv = Constants and Constants.InventoryConstants
	local last = inv and Num(inv.NumBagSlots) or 4
	local n = 0
	local together = SB.Together()   -- (2.1.40: the Reagent Bag in the bags' view)
	if win.tab == "reagent" and not all and not together then
		n = 1
		heldBags[1] = G.REAGENT
	else
		for bag = 0, last do
			n = n + 1
			heldBags[n] = bag
		end
		if all or together then
			n = n + 1
			heldBags[n] = G.REAGENT
		end
	end
	for i = #heldBags, n + 1, -1 do
		heldBags[i] = nil
	end
	return heldBags
end
local BAGS = NewView("bags", HeldBags, true)
local S = BAGS

-- the bank's containers: the bank tabs the active bank type has bought (the game's bank window's own reads)
local bankTabs = {}
local function BankContainers()
	wipe(bankTabs)
	local bf = rawget(_G, "BankFrame")
	local panel = bf and bf.BankPanel
	local ok, bankType = pcall(function()
		return panel:GetActiveBankType()
	end)
	if not (ok and bankType ~= nil) then
		bankType = Enum and Enum.BankType and Enum.BankType.Character or 0
	end
	local CB = rawget(_G, "C_Bank")
	local okData, data = pcall(CB and CB.FetchPurchasedBankTabData, bankType)
	if okData and type(data) == "table" then
		for _, tab in ipairs(data) do
			local id = type(tab) == "table" and Num(tab.ID)
			if id then
				bankTabs[#bankTabs + 1] = id
			end
		end
	end
	return bankTabs
end
local BANK = NewView("bank", BankContainers, false)

-- (2.1.103) the public API's bag item buttons (MelloUI_API.BagButtons, Core/PublicAPI.lua): every slot button of the
-- bags and the bank (the API keeps the shown ones). The API missing -- a /reload after an update made while the game
-- runs cannot open its new file -- nothing here
if MelloUI.PublicAPI then
	MelloUI.PublicAPI.Source("bags", "BagWindow", function(add)
		for _, view in ipairs({ BAGS, BANK }) do
			for bag, list in pairs(view.slots) do
				for slot, b in pairs(list) do
					add(b, bag, slot, view.name)
				end
			end
		end
	end)
end
local BankShown   -- (the bank's section: is the bank by kind showing)

local function Entry(i)
	local e = S.entries[i]
	if not e then
		e = {}
		S.entries[i] = e
	end
	return e
end

local function Quest(bag, slot)
	local C = C_Container
	local q = C.GetContainerItemQuestInfo and C.GetContainerItemQuestInfo(bag, slot)
	if type(q) ~= "table" then
		return false, nil, nil
	end
	local active = q.isActive
	if Secret(active) then
		active = true
	end
	return (q.isQuestItem or q.questID ~= nil) and true or false, q.questID, active
end

local function SellPrice(itemID)
	local GetInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
	if not GetInfo then
		return nil
	end
	local ok, name, _, _, _, _, _, _, _, _, _, price = pcall(GetInfo, itemID)
	if not ok or not name then
		return nil
	end
	return Num(price) or 0
end

-- The order inside a kind (Sort Items By): better quality first, then by
-- class and item, bigger stacks first, then where they lie; Name, Newest
-- First (the order they were picked up in, as far as this window saw them
-- arrive: db.seen) and Item Level first by theirs
local function ByQuality(a, b)
	if a.quality ~= b.quality then
		return a.quality > b.quality
	elseif a.classID ~= b.classID then
		return a.classID < b.classID
	elseif a.itemID ~= b.itemID then
		return a.itemID < b.itemID
	elseif a.count ~= b.count then
		return a.count > b.count
	elseif a.bag ~= b.bag then
		return a.bag < b.bag
	end
	return a.slot < b.slot
end
local SORTS = {
	quality = ByQuality,
	name = function(a, b)
		if a.name ~= b.name then
			return a.name < b.name
		end
		return ByQuality(a, b)
	end,
	newest = function(a, b)
		if a.seen ~= b.seen then
			return a.seen > b.seen
		end
		return ByQuality(a, b)
	end,
	level = function(a, b)
		if a.level ~= b.level then
			return a.level > b.level
		end
		return ByQuality(a, b)
	end,
}

local function ItemLevel(info, itemID)
	local C = C_Item
	local link = info.hyperlink
	if C and C.GetDetailedItemLevelInfo and type(link) == "string" then
		local ok, level = pcall(C.GetDetailedItemLevelInfo, link)
		level = ok and Num(level)
		if level then
			return level
		end
	end
	local GetInfo = C and C.GetItemInfo or GetItemInfo
	local ok, _, _, _, level = pcall(GetInfo, itemID)
	return ok and Num(level) or 0
end

-- Newest First: the order items were seen arrive (the game's new-item mark),
-- kept per character between sessions; an item no longer in the bags is
-- forgotten at the next layout
local seenSlot = {}   -- [bag * 1000 + slot] = the itemID last numbered there (this session)
local present = {}    -- [itemID] = the layout's stamp (the pruning's)
local readStamp = 0
local function Seen(db, itemID, key, isNewNow)
	local seen = db.seen
	if type(seen) ~= "table" then
		seen = {}
		db.seen, db.seenN = seen, 0
	end
	if isNewNow and seenSlot[key] ~= itemID then
		seenSlot[key] = itemID
		db.seenN = (Num(db.seenN) or 0) + 1
		seen[itemID] = db.seenN
	end
	present[itemID] = readStamp
end

local function PruneSeen(db)
	local seen = db.seen
	if type(seen) ~= "table" then
		return
	end
	for itemID in pairs(seen) do
		if present[itemID] ~= readStamp then
			seen[itemID] = nil
		end
	end
end

-- Recent (Recent Lasts): new now, or held -- until the bags close (wiped at
-- the close), or for some minutes from when it was first seen new; Until
-- Hovered: only while the game's own new mark is on it
local function Recent(mode, key, itemID, isNewNow, now)
	if mode == "hover" then
		return isNewNow
	end
	if isNewNow and heldID[key] ~= itemID then
		heldID[key], heldAt[key] = itemID, now
	elseif heldID[key] ~= itemID then
		return false
	end
	if not heldAt[key] then
		heldAt[key] = now   -- (never without a clock: one without stayed for ever)
	end
	return mode ~= "minutes" or now - heldAt[key] < RECENT_MINUTES * 60
end

-- the free slots read (reused: one layout's)
local familyFree, familyBag, familySlot = {}, {}, {}
local recentEnds = nil   -- For 5 Minutes: when the first item shown under Recent leaves it

local function AddEmpty(bag, slot, free)
	S.nEmpties = S.nEmpties + 1
	local e = S.empties[S.nEmpties]
	if not e then
		e = {}
		S.empties[S.nEmpties] = e
	end
	e.bag, e.slot, e.free = bag, slot, free
end

local function ByPartName(a, b)
	return partNames[a] < partNames[b]
end

local function ReadBags()
	local C = C_Container
	local db = M.db or ALL_ON
	for _, list in pairs(S.byKind) do
		wipe(list)
	end
	S.nEntries, S.nEmpties, S.junkWorth, recentEnds = 0, 0, 0, nil
	for _, list in pairs(S.parts) do
		wipe(list)
	end
	readStamp = readStamp + 1
	wipe(S.bagColour)
	S.nSpecial = 0
	SB.kit = SB.KitTints()
	local normalFree, normalBag, normalSlot = 0, nil, nil
	wipe(familyFree)
	wipe(familyBag)
	wipe(familySlot)
	local isNew = C_NewItems and C_NewItems.IsNewItem
	local recentMode = db.recentFor or "close"
	local sortBy = SORTS[db.sortBy] and db.sortBy or "quality"
	local fold = db.foldEmpty ~= false
	local on = OnTable()
	local placed = type(db.placed) == "table" and db.placed or nil
	local ownRules = Rules()
	local now = GetTime()
	for _, bag in ipairs(S.containers()) do
		local n = Num(C.GetContainerNumSlots(bag)) or 0
		local family = 0
		if bag > 0 and n > 0 and C.GetContainerNumFreeSlots then
			local ok, _, fam = pcall(C.GetContainerNumFreeSlots, bag)
			family = ok and Num(fam) or 0
		end
		-- (2.1.26) Special Bags: the bag's colour by its type, its items counted; (2.1.40) the Reagent Bag's own colour
		-- only while it shows with the bags (Reagent Bag With The Bags), and its free slots folded apart from the
		-- normal bags' (it takes only reagents) whatever the type the game gives it
		local colour = false
		if SB.On() then
			if bag == G.REAGENT then
				colour = SB.Together() and MelloUI.ReagentBagColour() or false
			else
				colour = MelloUI.BagTypeColour(family) or false
			end
		end
		if bag == G.REAGENT then
			family = "reagent"
		end
		S.bagColour[bag] = colour
		local used = 0
		for slot = 1, n do
			local info = C.GetContainerItemInfo(bag, slot)
			local itemID = info and Num(info.itemID)
			if itemID then
				used = used + 1
				S.nEntries = S.nEntries + 1
				local e = Entry(S.nEntries)
				e.bag, e.slot, e.itemID, e.info = bag, slot, itemID, info
				e.quality = Num(info.quality) or 1
				e.count = Num(info.stackCount) or 1
				local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
				e.classID = Num(classID) or 15
				e.subclassID = Num(subclassID) or 0
				e.isQuest, e.questID, e.questActive = Quest(bag, slot)
				local key = bag * 1000 + slot
				local isNewNow = S.recent and isNew and isNew(bag, slot) and true or false
				local recent = S.recent and Recent(recentMode, key, itemID, isNewNow, now)
				if recent and recentMode == "minutes" then
					local ends = heldAt[key] + RECENT_MINUTES * 60
					recentEnds = recentEnds and math.min(recentEnds, ends) or ends
				end
				-- (the name: Sort Items By's Name, and an own kind's Name Contains)
				e.name = type(info.hyperlink) == "string" and info.hyperlink:match("%[(.-)%]") or ""
				local kind = M.KindOf(e.quality, e.classID, e.isQuest, recent, on, itemID, placed, e.subclassID, e.name,
					ownRules)
				if kind ~= "recent" and Split(kind) then
					local part = SplitKind(kind, e.classID, e.subclassID)
					local list = S.byKind[part]
					if not list then
						list = {}
						S.byKind[part] = list
					end
					if #list == 0 then
						local of = S.parts[kind]
						if not of then
							of = {}
							S.parts[kind] = of
						end
						of[#of + 1] = part
					end
					kind = part
				end
				e.kind = kind
				local list = S.byKind[kind]
				if not list then
					list = {}   -- (an own kind's, the first time it takes an item)
					S.byKind[kind] = list
				end
				list[#list + 1] = e
				if sortBy == "level" then
					e.level = ItemLevel(info, itemID)
				end
				if M.db and S.recent then
					Seen(M.db, itemID, key, isNewNow)   -- (the numbers read after the pass: every stack of a type alike)
				end
				if e.quality == POOR and S.junkWorth and not info.hasNoValue then
					local price = SellPrice(itemID)
					S.junkWorth = price and S.junkWorth + price * e.count or nil
				end
			elseif not fold then
				AddEmpty(bag, slot, nil)   -- (Fold Empty Slots off: every free slot)
			elseif family == 0 then
				normalFree = normalFree + 1
				if not normalBag then
					normalBag, normalSlot = bag, slot
				end
			else
				familyFree[family] = (familyFree[family] or 0) + 1
				if not familyBag[family] then
					familyBag[family], familySlot[family] = bag, slot
				end
			end
		end
		if colour then
			S.nSpecial = S.nSpecial + 1
			local sp = S.special[S.nSpecial] or {}
			S.special[S.nSpecial] = sp
			sp.bag, sp.colour, sp.used, sp.slots = bag, colour, used, n
		end
	end
	local seen = M.db and type(M.db.seen) == "table" and M.db.seen or nil
	for i = 1, S.nEntries do
		local e = S.entries[i]
		e.seen = seen and Num(seen[e.itemID]) or 0
	end
	local order = SORTS[sortBy]
	for _, list in pairs(S.byKind) do
		if #list > 1 then
			table.sort(list, order)
		end
	end
	for _, of in pairs(S.parts) do
		if #of > 1 then
			table.sort(of, ByPartName)
		end
	end
	if M.db and S.recent then
		PruneSeen(M.db)
	end
	-- the free slots folded: the normal bags' first, then each bag type's
	if normalBag then
		AddEmpty(normalBag, normalSlot, normalFree)
	end
	for family, bag in pairs(familyBag) do
		AddEmpty(bag, familySlot[family], familyFree[family])
	end
	return S.nEntries
end
M.byKind, M.empties = BAGS.byKind, BAGS.empties   -- (the tests: the bags')

--------------------------------------------------------------------------------
-- The item buttons: the game's own template, one holder per bag
--------------------------------------------------------------------------------

local LayoutSoon   -- (the events' one, below)

-- Recent Lasts Until Hovered: was this slot's item laid under Recent, and is
-- the game's new-item mark off it now?
local function LeftRecent(bag, slot)
	local list = S.byKind.recent
	if not (list and M.db and M.db.recentFor == "hover") then
		return false
	end
	if C_NewItems and C_NewItems.IsNewItem and C_NewItems.IsNewItem(bag, slot) then
		return false
	end
	for i = 1, #list do
		if list[i].bag == bag and list[i].slot == slot then
			return true
		end
	end
	return false
end

local SlotLeft = Shared("OnLeave on a bag window slot", function(self)
	-- the game cleared its new-item mark on the hover: the glow follows
	local bag, slot = self:GetBagID(), self:GetID()
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if info and self.UpdateNewItem then
		self:UpdateNewItem(info.quality)
	end
	-- Until Hovered: the item leaves Recent as the pointer leaves it (laid
	-- again on the next frame, never while it is under the mouse; options
	-- audit, 2026-10-05: it stayed until the next relayout)
	if LeftRecent(bag, slot) then
		LayoutSoon()
	end
end, "script")

-- an empty slot's own picture: the one the game's combined bags give their buttons (its Initialize, which is not
-- called here), by the game's template. (2026-10-30: a client whose UI files lack the template -- the user's test
-- client: "Couldn't find inherited node" -- gets the same picture by its file and the template's crop; whether the
-- template is there is asked once, as a missing one is reported, not thrown)
function G.SlotBack(b)
	if G.slotTemplate == nil then
		local XML = rawget(_G, "C_XMLUtil")
		local ok, info = pcall(XML and XML.GetTemplateInfo or error, "ItemSlotBackgroundCombinedBagsTemplate")
		G.slotTemplate = (ok and info ~= nil) and true or false
	end
	local tex
	if G.slotTemplate then
		tex = b:CreateTexture(nil, "BACKGROUND", "ItemSlotBackgroundCombinedBagsTemplate", -6)
	else
		tex = b:CreateTexture(nil, "BACKGROUND", nil, -6)
		tex:SetTexture("Interface\\ContainerFrame\\UI-Bag-Components")
		tex:SetTexCoord(0.64453125, 0.7890625, 0.42578125, 0.498046875)
	end
	tex:SetAllPoints(b)
	b.ItemSlotBackground = tex
end

-- (2.1.113; a controller player's /mellobug on 2.1.111, 2026-12-02: "The game's pad code run from MelloUI's own ...
-- SmartNavigation:RefreshButtonGroups(BankFrame), from [MelloUI/Modules/BagWindow.lua]:1122", :1492 and :1741, then
-- "forbidden SetPreferredGamepadInteractTarget()") Bank By Kind lays its kinds INSIDE the game's bank window, and the
-- game's pad navigation hooks CreateFrame itself: a frame made with a parent inside an open game window makes it
-- list that window's buttons again, inside MelloUI's run -- what it writes then is MelloUI's, and a later close of a
-- game window is forbidden. Every frame of the kinds' layout is made by MelloUI.Safe.CreateFrame (made with no
-- parent, given it after: nothing of the game's runs): a kind's holder, a slot, a heading, a group's head, a +
-- slot, the bank's content. In the bag window itself (no game window above it) it is the plain call
local function Holder(bag)
	local h = S.holders[bag]
	if not h then
		h = MelloUI.Safe.CreateFrame("Frame", nil, S.content)
		h:SetID(bag)
		h:SetAllPoints(S.content)
		S.holders[bag] = h
		-- (its buttons' quality gems and junk grey: Tweaks' engine finds them at their first fill)
		local gems = MelloUI.ItemGems
		if gems then
			gems.AddHost(h)
		end
	end
	return h
end

local function SlotButton(bag, slot)
	local list = S.slots[bag]
	if not list then
		list = {}
		S.slots[bag] = list
	end
	local b = list[slot]
	if not b then
		-- (2.1.25, MelloCro/MelloUI#1: every bag button made in combat came out tainted, and the game blocked its
		-- clicks for good -- M.MakePool) none made in a fight: the slot waits, the window laid again after it
		if InCombatLockdown() then
			M.waiting = true
			return nil
		end
		local bug = MelloUI.Perf.bug   -- (2.1.15: how it was made, for /mellobug: BUG.Made)
		local secure = bug and bug.Secure()
		-- (2.1.49) named: the pad's A and X are bound to a slot's own click by its name (the game allows a use or a
		-- sale only from the player's click: The pad, below)
		M.slotNames = (M.slotNames or 0) + 1
		b = MelloUI.Safe.CreateFrame("ItemButton", "MelloUIBagSlot" .. M.slotNames, Holder(bag), "ContainerFrameItemButtonTemplate")
		if bug then
			pcall(bug.Made, b, secure)
		end
		b:SetID(slot)
		b:SetSize(G.BASE, G.BASE)   -- (Item Size scales it: Place)
		G.SlotBack(b)
		Perf.HookScript(b, "OnLeave", SlotLeft)
		list[slot] = b
		S.made[#S.made + 1] = b
		S.undressed = S.undressed + 1
	end
	return b
end

-- The slot as the game's bag window fills it (ContainerFrameMixin:UpdateItems)
local function Fill(b, e)
	local info = e and e.info
	local texture = info and info.iconFileID
	ClearItemButtonOverlay(b)
	b:SetHasItem(texture)
	b:SetItemButtonTexture(texture)
	SetItemButtonQuality(b, info and info.quality, info and info.hyperlink, false, info and info.isBound)
	SetItemButtonCount(b, info and info.stackCount)
	SetItemButtonDesaturated(b, info and info.isLocked)
	b:UpdateQuestItem(e and e.isQuest or false, e and e.questID, e and e.questActive)
	b:UpdateNewItem(info and info.quality)
	b:UpdateJunkItem(info and info.quality, info and info.hasNoValue)
	b:UpdateItemContextMatching()
	b:UpdateCooldown(texture)
	b:SetReadable(info and info.isReadable)
	b:SetMatchesSearch(not (info and info.isFiltered))
	SB.Mark(b, e and e.bag)
end

-- the free slots' button: empty, the number of free slots on it; `bag` the one the slot is of (a special bag's free
-- slots wear its colour)
local function FillEmpty(b, free, bag)
	Fill(b, nil)
	SB.Mark(b, bag)
	if free then
		b.Count:SetText(free)
		b.Count:Show()
	end
end

-- (2.1.26; Nixxen in feature-requests: "it would be nice to see which items were currently in that bag", the user's
-- pick 1B of BuildData/output/bag_special_kinds_sketch) Special Bags: a slot of a special bag (a mining bag, an herb
-- bag, an ammo pouch, a quiver ...) wears its bag type's colour (MelloUI.BagTypeColour, Meaning.bagFamily) -- a rim
-- round the slot (not while Oldschool's painted rims wear it: BackpackPanel:TintsSlots) and a mark in its
-- bottom-left corner (the top-left one is the quality gem's, the bottom-right the count's), under the game's own dim
-- (the search's, OVERLAY 4 and 5); the bags themselves at the window's foot with how full they are (SB.Key). The marks
-- made the first time a slot sits in such a bag, kept in this file's table (nothing on the game's button)
SB.marks = setmetatable({}, { __mode = "k" })   -- [button] = { edges = 4 textures, shade, corner, on }
SB.RIM, SB.CORNER = 2, 0.3   -- the rim's width (the button's units); the corner mark's side, of the button's
SB.WHITE = "Interface\\Buttons\\WHITE8X8"
SB.parts = {}   -- the foot's text, a bag a part (reused)

function SB.On()
	return not (M.db and M.db.specialBags == false)
end

-- (2.1.40) Reagent Bag With The Bags: the Reagent Bag's items and free slots in the bags' one view (HeldBags), its
-- slots in its own colour (MelloUI.ReagentBagColour, with Special Bags), its free slots folded apart, no side tabs
function SB.Together()
	return (M.db and M.db.reagentWithBags == true) and true or false
end

function SB.KitTints()
	if S == BAGS and M.Look.on then
		return true   -- (2.1.116: the book's backpack tints its rims: M.Look)
	end
	local panel = MelloUI:GetModule("BackpackPanel")
	return panel and panel.TintsSlots and panel:TintsSlots() or false
end

-- a triangle in the slot's bottom-left corner: a square, its top-right corner laid on its top-left
-- (SetVertexOffset, UPPER_RIGHT_VERTEX)
function SB.Wedge(b, side, sub)
	local t = b:CreateTexture(nil, "OVERLAY", nil, sub)
	t:SetTexture(SB.WHITE)
	t:SetSize(side, side)
	t:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	if t.SetVertexOffset then
		t:SetVertexOffset(3, -side, 0)
	end
	return t
end

function SB.Make(b)
	local m = { edges = {} }
	local e, r = m.edges, SB.RIM
	for i = 1, 4 do
		e[i] = b:CreateTexture(nil, "OVERLAY", nil, 1)
		e[i]:SetTexture(SB.WHITE)
	end
	e[1]:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	e[1]:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", 0, -r)
	e[2]:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, r)
	e[2]:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	e[3]:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -r)
	e[3]:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", r, r)
	e[4]:SetPoint("TOPLEFT", b, "TOPRIGHT", -r, -r)
	e[4]:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, r)
	local side = math.floor(G.BASE * SB.CORNER + 0.5)
	m.shade = SB.Wedge(b, side + 2, 2)   -- (a dark edge along the mark's long side)
	W.Paint(m.shade, "innerPanel", "vertex", 0.85)
	m.corner = SB.Wedge(b, side, 3)
	return m
end

function SB.Mark(b, bag)
	local c = bag and S.bagColour[bag] or false
	if S == BAGS and M.Look.on then
		M.Look.d:Tint(b, c)   -- (2.1.116: the book's pale rim in the bag's colour)
	end
	local m = SB.marks[b]
	if not c then
		if m and m.on then
			m.on = false
			for i = 1, 4 do
				m.edges[i]:Hide()
			end
			m.shade:Hide()
			m.corner:Hide()
		end
		return
	end
	if not m then
		m = SB.Make(b)
		SB.marks[b] = m
	end
	m.on = true
	local rim = not SB.kit
	for i = 1, 4 do
		local t = m.edges[i]
		t:SetVertexColor(c[1], c[2], c[3])
		t:SetShown(rim)
	end
	m.corner:SetVertexColor(c[1], c[2], c[3])
	m.corner:Show()
	m.shade:Show()
end
M.SpecialBags = SB   -- (the tests)

-- The foot's row (the special bags' key, the currencies, the money): a part's bottom at G.MONEY_Y_NOW, `x` in from the
-- content's inset on its side. On a painted money strip (2.1.117, the book's backpack: G.FOOT_MID, G.FOOT_LEFT; the
-- Design Standard's ruling on the strip: "Both content blocks must be optically centred vertically", the left block
-- 6 units in from the paper's edge) its middle on the strip's instead, and a left part at the strip's own inset.
local function FootPoint(region, side, x)
	local f = win.frame
	if G.FOOT_MID then
		region:SetPoint(side, f, "BOTTOM" .. side, side == "LEFT" and (G.FOOT_LEFT or G.INSET + x) or -(G.INSET + x),
			G.FOOT_MID)
	else
		region:SetPoint("BOTTOM" .. side, f, "BOTTOM" .. side, side == "LEFT" and (G.INSET + x) or -(G.INSET + x),
			G.MONEY_Y_NOW)
	end
end

-- the special bags at the window's foot, left of the money: each one's colour, its name, its items of its slots (the
-- bags only, not the Reagent Bag's tab)
function SB.Key()
	local f, key = win.frame, win.specialKey
	if win.tab == "reagent" or BAGS.nSpecial == 0 or not f then
		if key then
			key:Hide()
		end
		return
	end
	if not key then
		key = W.Text(f, "GameFontHighlightSmall", "", "text")
		key:SetJustifyH("LEFT")
		key:SetWordWrap(false)
		win.specialKey = key
	end
	wipe(SB.parts)
	local C = C_Container
	for i = 1, BAGS.nSpecial do
		local sp = BAGS.special[i]
		local c = sp.colour
		local ok, name = pcall(C and C.GetBagName or error, sp.bag)
		name = ok and MelloUI.Safe.Text(name) or nil
		SB.parts[i] = ("|T%s:10:10:0:0:8:8:0:8:0:8:%d:%d:%d|t %s %d/%d"):format(SB.WHITE,
			math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5),
			(name and name ~= "") and name or TEXT.specialBag, sp.used, sp.slots)
	end
	for i = #SB.parts, BAGS.nSpecial + 1, -1 do
		SB.parts[i] = nil
	end
	key:SetText(table.concat(SB.parts, "    "))
	M.Look.Ink(key)
	key:ClearAllPoints()
	local CU = M.Currencies
	local last = CU and CU.n > 0 and CU.buttons[CU.n]
	if last then
		-- (2.1.100: after the currencies, the foot's left shared)
		key:SetPoint("LEFT", last, "RIGHT", CU.GAP + 4, 0)
	elseif win.coins and win.coins:IsShown() then
		key:SetPoint("LEFT", win.coins, "LEFT", 8, 0)
	else
		FootPoint(key, "LEFT", 0)
	end
	local money = win.money and win.money:GetWidth() or 0
	key:SetWidth(math.max(40, G.WIDTH - 2 * G.INSET - money - 16 - (CU and CU.width or 0)
		- (G.FOOT_LEFT and G.FOOT_LEFT - G.INSET or 0)))
	key:Show()
end

-- (2.1.100; Nixxen on Discord, 2026-11-28: "Add currency visibility options to the bag", the user's pick C of
-- BuildData/output/bag_currency_sketch: "Left of the foot") the currencies marked Show on Backpack in the game's
-- Currency tab, at the window's foot from the left as the game's bag shows them (its count, then its icon; the
-- count broken up, shortened past five characters: BackpackTokenFrameMixin:Update), each its own tooltip (the game's
-- SetBackpackToken); the special bags' key after them, the money on the right. Off: Currencies (Windows > Look).
-- Laid with the window and on CURRENCY_DISPLAY_UPDATE while it shows (Listen); a button made at its first need
-- (in a do-block: the file's main chunk is at Lua's 200 locals)
-- (the sketch's: a 13 px icon, 10 between them, the first 10 in from the content's edge; the count in the money's
-- own number font, as the sketch drew it the money's size)
M.Currencies = { buttons = {}, n = 0, width = 0, ICON = 13, GAP = 10, LEFT = 10, MAX = 10 }
do
local CU = M.Currencies

function CU.On()
	return not (M.db and M.db.currencies == false)
end

function CU.Count(n)
	local ok, s = pcall(BreakUpLargeNumbers, n)
	s = ok and MelloUI.Safe.Text(s) or tostring(n)
	local len = rawget(_G, "strlenutf8")
	if (len and len(s) or #s) > 5 then
		local okA, a = pcall(AbbreviateNumbers, n)
		s = okA and MelloUI.Safe.Text(a) or s
	end
	return s
end

local CurrencyEnter = Shared("OnEnter on a bag window currency", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok = pcall(GameTooltip.SetBackpackToken, GameTooltip, self.index)
	if not ok or GameTooltip:NumLines() == 0 then
		GameTooltip:SetText(self.name or "")   -- (no tooltip of the game's: its name)
	end
	GameTooltip:Show()
end, "script")

local CurrencyLeave = Shared("OnLeave on a bag window currency", function(self)
	W.TipLeave(self)
end, "script")

function CU.Button(i)
	local b = CU.buttons[i]
	if not b then
		b = CreateFrame("Frame", nil, win.frame)
		b:SetHeight(G.MONEY_H)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetSize(CU.ICON, CU.ICON)
		b.icon:SetPoint("RIGHT", b, "RIGHT", 0, 0)
		b.count = W.Text(b, "NumberFontNormal", "", "text")
		b.count:SetPoint("RIGHT", b.icon, "LEFT", -2, 0)
		b:EnableMouse(true)
		Perf.SetScript(b, "OnEnter", CurrencyEnter)
		Perf.SetScript(b, "OnLeave", CurrencyLeave)
		CU.buttons[i] = b
	end
	return b
end

function CU.Lay()
	local f = win.frame
	local n, width, prev = 0, 0, nil
	local CI = C_CurrencyInfo
	if f and CU.On() and win.tab ~= "reagent" and CI and CI.GetBackpackCurrencyInfo then
		local Number = MelloUI.Safe.Number
		for i = 1, CU.MAX do
			local ok, info = pcall(CI.GetBackpackCurrencyInfo, i)
			if not (ok and type(info) == "table") then
				break
			end
			local count = Number(info.quantity)
			if count then
				n = n + 1
				local b = CU.Button(n)
				b.index, b.name = i, MelloUI.Safe.Text(info.name)
				MelloUI.Icons.Set(b.icon, Number(info.iconFileID) or 134400, CU.ICON)
				b.count:SetText(CU.Count(count))
				M.Look.Ink(b.count)
				local w = math.ceil(b.count:GetStringWidth()) + 2 + CU.ICON
				b:SetWidth(w)
				b:ClearAllPoints()
				if prev then
					b:SetPoint("LEFT", prev, "RIGHT", CU.GAP, 0)
				elseif win.coins and win.coins:IsShown() then
					b:SetPoint("LEFT", win.coins, "LEFT", 8, 0)
				else
					FootPoint(b, "LEFT", CU.LEFT)
				end
				b:Show()
				prev, width = b, width + w + CU.GAP
			end
		end
	end
	for i = n + 1, #CU.buttons do
		CU.buttons[i]:Hide()
	end
	CU.n, CU.width = n, width
end

-- the foot's left laid again: the currencies, the special bags' key after them
function CU.Foot()
	CU.Lay()
	SB.Key()
end

-- (2.1.116) how many the foot shows while this window holds the bags (nil: the game's bags do): the book's Currency
-- page keeps Show on Backpack to it (MelloUI_Book/BookCurrency.lua), as the game keeps it to its backpack's width
function CU.Limit()
	if M.isEnabled and not M.Aside() then
		return CU.MAX
	end
	return nil
end

-- a currency put on or off the backpack by MelloUI (the book's Currency page): the foot at once while it shows (laid
-- with the window when it opens)
MelloUI:On("currency:backpack", function()
	if win.frame and win.frame:IsShown() then
		CU.Foot()
	end
end, "Bag window: a currency put on or off the backpack")
end

-- every button made since the last time dressed as the game's bag slots
-- (while the kit is on; the game's look stays on them otherwise)
local function Dress()
	-- (the pitch in the buttons' own units: they are scaled to Item Size)
	local pitch = G.PITCH / G.SCALE
	if pitch ~= S.dressedPitch then
		S.undressed = #S.made   -- (a new Item Size: every rim laid on the new pitch)
	end
	if S.undressed == 0 then
		return
	end
	-- (2.1.116: the book's backpack in its own slot frames, the bags' only: M.Look)
	if S == BAGS and M.Look.on then
		M.Look.d:Slots(S.made, #S.made)
		S.undressed, S.dressedPitch = 0, pitch
		return
	end
	local panel = MelloUI:GetModule("BackpackPanel")
	if panel and panel.DressSlots and panel:DressSlots(S.made, #S.made, { pitch, pitch }) then
		S.undressed, S.dressedPitch = 0, pitch
	end
end

--------------------------------------------------------------------------------
-- The headings: one per kind, made with the window
--------------------------------------------------------------------------------


local function Folded(key)
	local f = M.db and M.db.folded
	return type(f) == "table" and f[key] == true
end

local function HeadingWidth(h, key)
	local w = Num(h.text:GetStringWidth()) or 0
	if Folded(key) then
		w = w + G.FOLD_W
	end
	if key == "junk" then
		w = w + 10 + math.max(Num(h.worth:GetStringWidth()) or 0, G.SELL_W)
	end
	return w + G.HEAD_PAD
end

local HeadingClick = Shared("OnClick on a bag window heading", function(self)
	local key = self.key
	if key == "empty" then
		return
	end
	local f = M.db.folded
	if type(f) ~= "table" then
		f = {}
		M.db.folded = f
	end
	f[key] = not f[key] or nil
	MelloUI:PlayUISound(f[key] and "check_off" or "check_on")
	M.LayAll()
	if self:IsMouseOver() then
		self:GetScript("OnEnter")(self)
	end
end, "script")

local HeadingEnter = Shared("OnEnter on a bag window heading", function(self)
	if self.key == "empty" then
		W.ShowTooltip(self, self.name, F(TEXT.free, self.free or 0))
		return
	end
	-- (2.1.117: the junk's worth the body, the fold's click under it, leaning: W.ShowTooltip's hint)
	local hint = Folded(self.key) and TEXT.unfold or TEXT.fold
	local worth = self.key == "junk" and S.junkWorth and S.junkWorth > 0 and F(TEXT.worth, GetMoneyString(S.junkWorth, true))
	W.ShowTooltip(self, self.name, worth or nil, nil, nil, hint)
end, "script")

-- a kind's heading, made the first time that kind shows (a trade good's type
-- with Split Trade Goods: one per type ever, kept)
local function Heading(key, name)
	local h = S.headings[key]
	if h then
		if h.name ~= name then
			h.name = name   -- (0.21.1: renamed)
			h.text:SetText(W.Tr(name))
		end
		return h
	end
	h = MelloUI.Safe.CreateFrame("Button", nil, S.content)
	h:SetHeight(G.HEAD)
	h.key, h.name = key, name
	h.text = h:CreateFontString(nil, "OVERLAY")
	Look.Text(h.text, "gold", 12)
	h.text:SetText(name)
	h.plus = h:CreateTexture(nil, "OVERLAY")
	h.plus:SetSize(12, 12)
	MelloUI.Icons.Set(h.plus, "btn_expand", 12)   -- (0.25.0: the set's +; the game's 1x art until then)
	h.plus:SetPoint("LEFT", h, "LEFT", 0, 0)
	if key == "junk" then
		h.worth = h:CreateFontString(nil, "OVERLAY")
		Look.Text(h.worth, "text", 11)
		h.worth:SetPoint("RIGHT", h, "RIGHT", -1, 0)
	end
	Perf.SetScript(h, "OnClick", HeadingClick)
	Perf.SetScript(h, "OnEnter", HeadingEnter)
	Perf.SetScript(h, "OnLeave", W.TipLeave)
	S.headings[key] = h
	local fold = S.content:CreateFontString(nil, "OVERLAY")
	Look.Text(fold, "number", 12)
	S.folds[key] = fold
	return h
end

local function LayHeading(h, folded)
	h:SetHeight(G.HEAD_H)
	h.text:ClearAllPoints()
	h.text:SetPoint("LEFT", h, "LEFT", folded and G.FOLD_IN or G.TEXT_IN, 0)
	-- (2.1.116: the book's backpack draws its own fold mark: M.Look)
	h.plus:SetShown(folded and not (S == BAGS and M.Look.on))
	if h.worth then
		h.worth:ClearAllPoints()
		h.worth:SetPoint("RIGHT", h, "RIGHT", -G.WORTH_IN, 0)
	end
end

-- (0.20.4) a group's heading over its kinds: its name with the kit's gold caret (down while open, right while folded:
-- its kinds hidden, their count beside it), made the first time that group shows; and the lines between kinds (a
-- light line over a dark one, as in the user's shot), made as many as a layout lays

local function GroupFolded(name)
	local f = M.db and M.db.foldedGroups
	return type(f) == "table" and f[name] == true
end

local GroupClick = Shared("OnClick on a bag window group heading", function(self)
	local f = M.db.foldedGroups
	if type(f) ~= "table" then
		f = {}
		M.db.foldedGroups = f
	end
	f[self.name] = not f[self.name] or nil
	MelloUI:PlayUISound(f[self.name] and "check_off" or "check_on")
	M.LayAll()
	if self:IsMouseOver() then
		self:GetScript("OnEnter")(self)
	end
end, "script")

local GroupEnter = Shared("OnEnter on a bag window group heading", function(self)
	W.Caret(self.caret, 12, GroupFolded(self.name) and "right" or "down", true)
	W.ShowTooltip(self, self.name, GroupFolded(self.name) and TEXT.unfoldGroup or TEXT.foldGroup)
end, "script")

local GroupLeave = Shared("OnLeave on a bag window group heading", function(self)
	W.Caret(self.caret, 12, GroupFolded(self.name) and "right" or "down")
	W.TipLeave(self)
end, "script")

local function GroupHead(name)
	local h = S.groupHeads[name]
	if h then
		return h
	end
	h = MelloUI.Safe.CreateFrame("Button", nil, S.content)
	h:SetHeight(G.GROUP_H)
	h.name = name
	h.caret = h:CreateTexture(nil, "OVERLAY")
	h.caret:SetSize(12, 12)
	h.caret:SetPoint("LEFT", h, "LEFT", 1, 0)
	h.text = h:CreateFontString(nil, "OVERLAY")
	Look.Text(h.text, "gold", 14)
	h.text:SetPoint("LEFT", h.caret, "RIGHT", 6, 0)
	h.text:SetText(W.Tr(name))
	h.count = h:CreateFontString(nil, "OVERLAY")
	Look.Text(h.count, "text", 11)
	h.count:SetPoint("LEFT", h.text, "RIGHT", 8, 0)
	Perf.SetScript(h, "OnClick", GroupClick)
	Perf.SetScript(h, "OnEnter", GroupEnter)
	Perf.SetScript(h, "OnLeave", GroupLeave)
	S.groupHeads[name] = h
	return h
end

local function LayGroupHead(h, folded, count)
	h.text:SetText(W.Tr(h.name))   -- (the name in the language in use: "Equipment", "Crafting"; a player's own as it is)
	W.Caret(h.caret, 12, folded and "right" or "down")
	h.count:SetText(folded and count or "")
	h:SetWidth((Num(h.text:GetStringWidth()) or 0) + 18 + (folded and 40 or 0))
	-- (2.1.116: the book's backpack: its own plate and fold mark under the name, M.Look)
	h:SetHeight(G.GROUP_HEAD_H)
	local book = S == BAGS and M.Look.on
	h.text:ClearAllPoints()
	if book then
		h.text:SetPoint("LEFT", h, "LEFT", G.GROUP_TEXT_IN, 0)
	else
		h.text:SetPoint("LEFT", h.caret, "RIGHT", 6, 0)
	end
	h.caret:SetShown(not book)
end

-- (0.20.4, stage 2 of bag_kinds_sketch; the user, 2026-10-11: "picking up an item does not show that i can manually
-- place that item into a group") While the cursor holds an item every kind on shows a + slot after its items (a
-- kind with none shows its heading and the slot; a folded group opens): the item dropped there (or clicked onto it)
-- always goes under that kind -- db.placed[itemID], forgotten when it is dropped on its own kind's -- and goes back
-- to its slot. Made as many as a layout lays.

-- the item the cursor holds (its ID), else nil
local function CursorItem()
	local ok, what, id = pcall(GetCursorInfo)
	if ok and what == "item" then
		return Num(id)
	end
	return nil
end

-- the kind a + slot places in (a part of a kind split by type: that kind)
local function PlaceKind(key)
	if type(key) ~= "string" then
		return key
	elseif key:sub(1, 6) == "trade:" then
		return "tradegoods"
	end
	return key:match("^split:(.-):%-?%d+:%-?%d+$") or key
end

local function TakesPlus(key)
	return key ~= "recent" and key ~= "empty" and On(PlaceKind(key))
end

-- the kind an item goes to by itself (no placing, not Recent): its read entry's, else its type's
local function NaturalKind(id)
	for i = 1, S.nEntries do
		local e = S.entries[i]
		if e.itemID == id then
			return M.KindOf(e.quality, e.classID, e.isQuest, false, OnTable(), id, nil, e.subclassID, e.name, Rules())
		end
	end
	local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(id)
	local GetInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
	local ok, name, _, quality = pcall(GetInfo, id)
	return M.KindOf(ok and Num(quality) or 1, Num(classID) or 15, false, false, OnTable(), id, nil, Num(subclassID) or 0,
		ok and type(name) == "string" and name or nil, Rules())
end

local function PlusLook(b, lit)
	W.PlusMark(b.mark, b.markSize, lit)
	for _, e in ipairs(b.edges) do
		W.Paint(e, lit and "selectedTrim" or "border", "fill", 1)
	end
end

-- An item from the bags dropped on a + slot goes into a free slot of its view. Held from the bags, the item still
-- stands locked in its own slot; ClearCursor only put it back there, and a split stack's part then joined its stack
-- again -- dropped on a + slot it went nowhere (the + slot's place was kept, the stack stayed whole). A free slot
-- takes it whole or split alike: the window lays the bags by kind, not by slot, so a whole stack moving loses nothing.
-- Worn gear taken off onto a + slot goes into a free slot too (2.1.60, a German player: "in the grouped bags I can't
-- drag a weapon or armour I wear into a free slot"); one held from another view (the bank in the bags' window) goes
-- back as before (ClearCursor). (2.1.54: without the post-hook on C_Container.SplitContainerItem #23 had -- no hook
-- on the game's bag calls.)
-- (On M, not in new file locals: the file's main chunk is close to Lua's 200 locals.)
M.Plus = {}

-- the item held (`id`) came from a slot of the view `view`: one of its slots holds it, locked while it is held
function M.Plus.FromView(view, id)
	local C = C_Container
	for _, bag in ipairs(view and view.containers() or {}) do
		for slot = 1, Num(C.GetContainerNumSlots(bag)) or 0 do
			local info = C.GetContainerItemInfo(bag, slot)
			if info and info.isLocked == true and Num(info.itemID) == id then
				return true
			end
		end
	end
	return false
end

-- the item held (`id`) is worn gear taken off: an equipment slot holds it, locked while it is held
function M.Plus.FromBody(id)
	local locked = rawget(_G, "IsInventoryItemLocked")
	if type(locked) ~= "function" then
		return false
	end
	for slot = 1, 19 do
		local ok, worn = pcall(GetInventoryItemID, "player", slot)
		if ok and Num(worn) == id then
			local okL, isLocked = pcall(locked, slot)
			if okL and not Secret(isLocked) and isLocked == true then
				return true
			end
		end
	end
	return false
end

-- the item held put into the first free slot of the view `view`'s containers; false: none free
function M.Plus.Put(view)
	local C = C_Container
	local fb, fs
	for _, bag in ipairs(view and view.containers() or {}) do
		for slot = 1, Num(C.GetContainerNumSlots(bag)) or 0 do
			if not C.GetContainerItemInfo(bag, slot) then
				local ok, _, family = pcall(C.GetContainerNumFreeSlots, bag)
				if bag == 0 or not (ok and Num(family) and Num(family) ~= 0) then
					C.PickupContainerItem(bag, slot)
					return true
				end
				fb, fs = fb or bag, fs or slot
				break
			end
		end
	end
	if fb then
		C.PickupContainerItem(fb, fs)
		return true
	end
	return false
end

local PlusDrop = Shared("OnReceiveDrag / OnClick on a bag window + slot", function(self)
	local id = CursorItem()
	if not id then
		return
	end
	local kind = PlaceKind(self.placeKind)
	local placed = {}
	for k, v in pairs(type(M.db.placed) == "table" and M.db.placed or {}) do
		placed[k] = v
	end
	placed[id] = (kind ~= NaturalKind(id)) and kind or nil
	-- (from the bags or taken off: into a free slot, not back where it stood -- M.Plus)
	if not ((M.Plus.FromView(self.view, id) or M.Plus.FromBody(id)) and M.Plus.Put(self.view)) then
		ClearCursor()
	end
	MelloUI:PlayUISound("check_on")
	MelloUI:NotifySettingChanged(M.name, "placed", placed)
end, "script")

local PlusEnter = Shared("OnEnter on a bag window + slot", function(self)
	PlusLook(self, true)
	local kind = PlaceKind(self.placeKind)
	local id = CursorItem()
	local name = KindName(kind)
	W.ShowTooltip(self, name, (id and NaturalKind(id) == kind) and TEXT.placeBack or F(TEXT.placeTip, name))
end, "script")

local PlusLeave = Shared("OnLeave on a bag window + slot", function(self)
	PlusLook(self, false)
	W.TipLeave(self)
end, "script")

local function LayPlus(i, key, x, y)
	local b = S.pluses[i]
	if not b then
		b = MelloUI.Safe.CreateFrame("Button", nil, S.content)
		b:RegisterForClicks("LeftButtonUp")
		b.fill = W.Solid(b, "BACKGROUND", "innerPanel", 0.9)
		b.fill:SetAllPoints(b)
		b.edges = W.Edges(b, "border", "BORDER")
		b.mark = b:CreateTexture(nil, "ARTWORK")
		b.mark:SetPoint("CENTER", b, "CENTER", 0, 0)
		Perf.SetScript(b, "OnClick", PlusDrop)
		Perf.SetScript(b, "OnReceiveDrag", PlusDrop)
		Perf.SetScript(b, "OnEnter", PlusEnter)
		Perf.SetScript(b, "OnLeave", PlusLeave)
		S.pluses[i] = b
	end
	b.placeKind = key
	b.view = S   -- (the view it is laid in: the bags' or the bank's -- M.Plus)
	b:SetSize(G.SLOT, G.SLOT)
	b.markSize = math.floor(G.SLOT * 0.55 + 0.5)
	b.mark:SetSize(b.markSize, b.markSize)
	PlusLook(b, false)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", S.content, "TOPLEFT", x, -y)
	b:Show()
	if M.Look.d then
		M.Look.d:Plus(b, S == BAGS and M.Look.on)   -- (2.1.116: the book's slot and its brass +, or back)
	end
end

local function LayLine(i, y)
	local l = S.lines[i]
	if not l then
		l = {}
		l.light = W.Solid(S.content, "ARTWORK", "trim", 0.55)
		l.dark = W.Solid(S.content, "ARTWORK", "innerPanel", 1)
		l.light:SetHeight(1)
		l.dark:SetHeight(1)
		S.lines[i] = l
	end
	l.light:ClearAllPoints()
	l.light:SetPoint("TOPLEFT", S.content, "TOPLEFT", 0, -y)
	l.light:SetPoint("RIGHT", S.content, "RIGHT", 0, 0)
	l.dark:ClearAllPoints()
	l.dark:SetPoint("TOPLEFT", l.light, "BOTTOMLEFT", 0, 0)
	l.dark:SetPoint("RIGHT", l.light, "RIGHT", 0, 0)
	l.light:Show()
	l.dark:Show()
end

--------------------------------------------------------------------------------
-- The layout: the kinds packed in rows, each kind's items under its heading
--------------------------------------------------------------------------------

local used = setmetatable({}, { __mode = "k" })   -- [button] = the stamp of the layout that placed it

-- a slot at x, y of the content: the button at the game's own size, scaled to
-- Item Size (its points then in its own scale's units)
local function Place(b, x, y)
	local k = G.SCALE
	if b:GetScale() ~= k then
		b:SetScale(k)
	end
	local was = b:IsShown()   -- (0.22.1: laid in the layout before; Move.Glide)
	if Move.sliding[b] then
		Move.sliding[b] = nil
		MelloUI.Anim:Stop(b, "slide")   -- (a glide under way ends here: its slide would set the point again)
	end
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", S.content, "TOPLEFT", x / k, -y / k)
	b:Show()
	used[b] = S.stamp
	if S == BAGS then
		Move.Glide(b, was, x, y)
	end
end

-- what this layout lays, in the player's order: the kinds (a kind split by type: its parts in its place, by name),
-- the lines and the groups -- orderType "kind", "line" or "group" (a group's name in orderName)
local order, orderName, orderType = {}, {}, {}
local function Order()
	local n = 0
	for _, v in ipairs(ReadOrder()) do
		if v == "-" then
			n = n + 1
			order[n], orderName[n], orderType[n] = v, nil, "line"
		elseif IsGroup(v) then
			n = n + 1
			order[n], orderName[n], orderType[n] = v, v:sub(7), "group"
		elseif v ~= "recent" and Split(v) then
			for _, part in ipairs(S.parts[v] or ALL_ON) do
				n = n + 1
				order[n], orderName[n], orderType[n] = part, partNames[part], "kind"
			end
		else
			n = n + 1
			order[n], orderName[n], orderType[n] = v, KindName(v), "kind"
		end
	end
	for i = #order, n + 1, -1 do
		order[i], orderName[i], orderType[i] = nil, nil, nil
	end
	return n
end

-- the items under a group's kinds (the order's entries after it, to the next line or group); `holding`: their + slots
-- too
local function GroupCount(i, n, holding)
	local count, zero = 0, false
	for j = i + 1, n do
		if orderType[j] ~= "kind" then
			break
		end
		local key = order[j]
		count = count + (key == "empty" and S.nEmpties or (S.byKind[key] and #S.byKind[key] or 0))
		if holding and TakesPlus(key) then
			count = count + 1
		end
		zero = zero or (key == "empty" and S.nEmpties == 0 and Move.Zero())   -- (its 0 slot: the group shown)
	end
	return count, zero
end

-- the layout's place (one table: no closure per layout) -- x, y, the row's height, whether anything is laid yet,
-- whether a line is asked for before the next thing laid, the lines laid, the + slots laid; (2.1.116) the book's
-- backpack: its dresser while it lays the concept's rows, the kinds of the row held (M.Look.row), whether a row lies
-- above (a seam over the next), the seams laid
local at = { x = 0, y = 0, rowH = 0, laid = false, lineDue = false, nLines = 0, nPlus = 0, book = false, held = 0,
	above = false, nSeams = 0 }

-- a new row under what is laid (the row held in the book's look laid first: M.Look.Flush)
local function NewRow()
	if at.held > 0 then
		M.Look.Flush()
	end
	if at.x > 0 or at.rowH > 0 then
		at.y = at.y + at.rowH + G.ROW_GAP
	end
	at.x, at.rowH = 0, 0
end

-- the line asked for, before the next thing laid: never at the top, never two at once
local function DueLine()
	if at.lineDue and at.laid then
		local plate = at.x == 0 and at.rowH == 0   -- (a group's plate the last laid: a folded group's)
		NewRow()
		if at.book then
			-- (2.1.116: the book's look: the line ends the row, a seam over the next marks it; under a plate, with room)
			at.above = true
			if plate then
				at.y = at.y + G.ROW_GAP / 2
			end
		else
			at.nLines = at.nLines + 1
			LayLine(at.nLines, at.y + 1)
			at.y = at.y + G.LINE_GAP
		end
	end
	at.lineDue = false
end

local function AtVendor()
	local mf = rawget(_G, "MerchantFrame")
	return mf and mf:IsShown() and true or false
end

local function SellShown()
	return AtVendor() and S.junkWorth ~= 0 and #S.byKind.junk > 0
end

local function RecentEnded()
	win.expiryAt = nil
	if win.frame and win.frame:IsShown() then
		M:Layout()
	end
end

-- the row's buttons from the right: Sort, Discard while it shows, Settings;
-- the search box up to the last of them, from the look's left: the painted look's past the game's portrait corner
-- (G.SEARCH_X); the modern look's (onelook; the user, 2026-10-15, twice: "the modern frame" -- no corner, the backpack
-- in the strip's rim) its field's edge on the window's inset, under the rim's left edge as the sort's right edge stands
-- under the close's (shell:Inset: the look's one answer; laid again at a switch, the shell's OnKit's layout)
local function FitSearch()
	local d = win.discard
	local to = (d and d:IsShown()) and d or win.sort
	-- (lk-12: under the game's window frame past its portrait, as the painted look)
	local x = win.shell.game and G.SEARCH_X or (win.shell:Inset(G.SEARCH_X - G.FIELD_IN) + G.FIELD_IN)
	if win.searchTo ~= to or win.searchX ~= x then
		win.searchTo, win.searchX = to, x
		win.settings:ClearAllPoints()
		win.settings:SetPoint("RIGHT", to, "LEFT", -2, 0)
		win.search:ClearAllPoints()
		win.search:SetPoint("TOPLEFT", win.frame, "TOPLEFT", x, G.ROW_Y)
		win.search:SetPoint("RIGHT", win.settings, "LEFT", -8, 0)
	end
end

-- The window's own parts past the rails (0.20.1, the user: the items' panel "needs to be readjusted to fit inside the
-- thick borders"; their pick "Move them inward"): with the kit look on, the content's side inset and the foot under it
-- from the window rail's own depth (Kit:OuterRailInset) -- the dark panel round the items EDGE_GAP clear of the rails,
-- the search row's buttons (the row hangs from the sort button) at the same inset, the money between the panel and
-- the bottom rail; the fixed G.SIDE / G.FOOT where those are larger (the plain look, a thin rail)
local function Insets()
	local side, foot, moneyY = G.SIDE, G.FOOT, G.MONEY_Y
	-- (2.1.116: the book's backpack: its own insets, G's while it dresses the bags -- M.Look.Heights)
	if win.shell and win.shell.kit and Kit.OuterRailInset and not M.Look.on then
		local ins = Kit:OuterRailInset()
		side = math.max(side, math.max(ins[1], ins[2]) + G.PANEL_PAD + G.EDGE_GAP)
		moneyY = math.max(moneyY, ins[4] + G.EDGE_GAP)
		foot = math.max(foot, moneyY + G.MONEY_H + G.EDGE_GAP + G.PANEL_PAD)
	end
	G.INSET, G.FOOT_NOW, G.MONEY_Y_NOW = side, foot, moneyY
	G.WIDTH = G.CONTENT_W + 2 * side
	local f = win.frame
	if win.content then
		win.content:ClearAllPoints()
		win.content:SetPoint("TOPLEFT", f, "TOPLEFT", side, -G.TOP)
	end
	if win.sort then
		win.sort:ClearAllPoints()
		win.sort:SetPoint("TOPRIGHT", f, "TOPRIGHT", -side, G.ROW_Y)
	end
	if win.money then
		win.money:ClearAllPoints()
		FootPoint(win.money, "RIGHT", G.MONEY_IN)
	end
	M.GameLook()
end

-- (2.1.116, the Oldschool backpack: docs/plans/backpack-oldschool.md) While Oldschool's look dresses the bags and
-- MelloUI_Book is loaded, the bag window wears the book's backpack (MelloUI_Book/BookBag.lua, the dresser d): its
-- frame, top row, money strip, slot frames, plates, grooves and side ribbons stand in for the kit's (the shell covered:
-- shell:Cover), the window still growing with its kinds. The bags' view only: the bank by kind keeps the kit's.
--   M.Look.Set(d)       the dresser (BookBag.lua, as it loads)
--   M.Look.on           the book's look on now; M.Look.Sync() follows the shell's look (its OnKit)
--   M.Look.Heights(on)  G's heights and insets: the dresser's (d.G), else the window's own (M.Look.PLAIN)
--   M.Look.Ink(fs)      a text on the money strip in dark ink while the book's look is on
-- The dresser: d.G, d.GRAB (the drag band's foot), d:Dress(win, on) (off: everything it laid undone), d:Lay(win, G)
-- (each layout, last), d:Slots(buttons, n), d:Tint(b, colour), d:Heading(h, w, folded), d:Group(h, folded, w),
-- d:Seam(i, x, y, len, down), d:Seams(n), d:Plus(b, on), d:Tabs(tabs, open). (The user's pick of round 2, 2026-12-05:
-- "Concept's, ivory") its rows the concept's: M.Look.Flush
M.Look = { on = false, row = {}, PLAIN = { TOP = G.TOP, SIDE = G.SIDE, FOOT = G.FOOT, MONEY_Y = G.MONEY_Y, HEAD = G.HEAD,
	HEAD_H = G.HEAD_H, GROUP_H = G.GROUP_H, GROUP_HEAD_H = G.GROUP_HEAD_H, LINE_GAP = G.LINE_GAP, HEAD_PAD = G.HEAD_PAD,
	FOLD_W = G.FOLD_W, TEXT_IN = G.TEXT_IN, FOLD_IN = G.FOLD_IN, WORTH_IN = G.WORTH_IN, SELL_IN = G.SELL_IN,
	SELL_W = G.SELL_W, GROUP_TEXT_IN = G.GROUP_TEXT_IN, MONEY_IN = G.MONEY_IN, ROW_GAP = G.ROW_GAP,
	FOOT_MID = G.FOOT_MID, FOOT_LEFT = G.FOOT_LEFT } }

function M.Look.Set(d)
	M.Look.d = d
	if win.shell then
		win.shell:Cover(d ~= nil, d and d.GRAB)
		M.Look.Sync()
	end
end

function M.Look.Sync()
	local L = M.Look
	local want = (L.d and win.shell and win.shell.kit) and true or false
	if want == L.on then
		return
	end
	L.on = want
	L.d:Dress(win, want)
	win.searchTo = nil            -- (the search row laid again: FitSearch)
	BAGS.undressed = #BAGS.made   -- (every slot dressed again: Dress)
end

function M.Look.Heights(on)
	local L = M.Look
	local from = (on and L.d and L.d.G) or L.PLAIN
	for key, v in pairs(L.PLAIN) do
		G[key] = from[key] or v
	end
end

function M.Look.Ink(fs)
	local QI = MelloUI.QuestInk
	if fs and QI and QI.InkText and QI.PlainText then
		if M.Look.on then
			QI.InkText(fs)
		else
			QI.PlainText(fs)
		end
	end
end

-- (lk-12, stage 2; the user's pick 1A of default_windows_sketch, 2026-10-29: "MelloUI's categories inside the game's
-- bag frame") Under the game's window frame (the Default skin, shell.game): the money in the game's coin box where the
-- game's bag window keeps it (Skin.CoinBox, made at its first need: 8 in from the sides and the bottom, the money's
-- right on the box's), the items on the window's own ground as the game's bag slots lie (the dark panel round them
-- stands down); the other looks as they were
function M.GameLook()
	local shell, f = win.shell, win.frame
	if not (shell and f) then
		return
	end
	local game = shell.game and true or false
	local Skin = MelloUI.Skin
	if game and not win.coins and Skin.CoinBox then
		local box = Skin.CoinBox(f)
		local c = Skin.COIN
		box:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", c.inset, c.inset)
		box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -c.inset, c.inset)
		win.coins = box
	end
	if win.coins then
		win.coins:SetShown(game)
	end
	if game and win.money and win.coins then
		win.money:ClearAllPoints()
		win.money:SetPoint("RIGHT", win.coins, "RIGHT", 0, 0)
	end
	if win.panel then
		win.panel:SetShown(not game and not M.Look.on)   -- (2.1.116: the book's backpack: its stone round the items)
	end
end

-- (2.1.116) a kind's place in the layout: the next of the row held in the book's look, else the one laid at once
-- (M.Look.row: kept and used again, no table per layout)
function M.Look.Hold(book)
	local i = 0
	if book then
		i = at.held + 1
		at.held = i
	end
	local k = M.Look.row[i]
	if not k then
		k = {}
		M.Look.row[i] = k
	end
	return k
end

-- a kind laid: its heading at x, y of the content (its plate the book's while it dresses the bags), its items under
-- it from `off` further in, its + slot, the count of a folded kind
function M.Look.Kind(k, x, y, off)
	local h, key, cols, n = k.h, k.key, k.cols, k.n
	h:ClearAllPoints()
	h:SetPoint("TOPLEFT", S.content, "TOPLEFT", x, -y)
	h:SetWidth(k.w)
	if at.book then
		at.book:Heading(h, k.w, k.folded)
	end
	h:Show()
	x, y = x + off, y + G.HEAD
	if key == "empty" then
		h.free = 0
		for j = 1, k.zero and 0 or n do
			local e = S.empties[j]
			local b = SlotButton(e.bag, e.slot)
			if b then   -- (2.1.25: none made in a fight)
				FillEmpty(b, e.free, e.bag)
				Place(b, x + ((j - 1) % cols) * G.PITCH, y + math.floor((j - 1) / cols) * G.PITCH)
			end
			h.free = h.free + (e.free or 1)
		end
		if k.zero then
			local b = Move.ZeroButton()
			FillEmpty(b, 0)
			Place(b, x, y)
		end
	else
		local list, shown = k.list, k.shown
		for j = 1, shown do
			local e = list[j]
			local b = SlotButton(e.bag, e.slot)
			if b then   -- (2.1.25: none made in a fight)
				Fill(b, e)
				Place(b, x + ((j - 1) % cols) * G.PITCH, y + math.floor((j - 1) / cols) * G.PITCH)
			end
		end
		if k.plus then
			at.nPlus = at.nPlus + 1
			LayPlus(at.nPlus, key, x + (shown % cols) * G.PITCH, y + math.floor(shown / cols) * G.PITCH)
		end
	end
	local fold = S.folds[key]
	if k.folded then
		fold:SetText(n)
		fold:ClearAllPoints()
		fold:SetPoint("BOTTOMLEFT", S.content, "TOPLEFT", x + G.SLOT + 3, -(y + G.SLOT))
		fold:Show()
	else
		fold:Hide()
	end
	k.list = nil   -- (no hold on the bags' table)
end

-- a seam in the book's stone (its dresser's d:Seam), the next of this layout's
function M.Look.Seam(x, y, len, down)
	at.nSeams = at.nSeams + 1
	at.book:Seam(at.nSeams, x, y, len, down)
end

-- the row held in the book's look laid as the concept lays it (the user's pick, 2026-12-05: "Concept's, ivory"): the
-- room the row leaves shared out between its kinds, each in the middle of its share and its items in the middle of its
-- plate; a seam between its kinds, and one over it when a row lies above
function M.Look.Flush()
	local n, row = at.held, M.Look.row
	at.held = 0
	local y, h = at.y, at.rowH
	if at.above then
		M.Look.Seam(4, y - G.ROW_GAP / 2, G.CONTENT_W - 8)
	end
	local pad = math.max(0, G.CONTENT_W - at.x) / n
	local x = 0
	for i = 1, n do
		local k = row[i]
		local w = k.w
		M.Look.Kind(k, x + pad / 2, y, (w - (k.cols * G.PITCH - G.GAP)) / 2)
		x = x + w + pad
		if i < n then
			M.Look.Seam(x + G.KIND_GAP / 2, y - 2, h + 4, true)
			x = x + G.KIND_GAP
		end
	end
	at.above = true
end

-- (0.21.1) the kinds laid in the view S, on its content, on G's grid (set for it): the height they take
local function LayKinds()
	S.content:SetWidth(G.CONTENT_W)
	ReadBags()
	S.stamp = S.stamp + 1
	at.x, at.y, at.rowH, at.laid, at.lineDue, at.nLines, at.nPlus = 0, 0, 0, false, false, 0, 0
	local holding = CursorItem() ~= nil   -- (an item held: a + slot in every kind on, the groups open)
	S.holding = holding
	local book = S == BAGS and M.Look.on and M.Look.d   -- (2.1.116: the book's backpack draws the plates: M.Look)
	at.book, at.held, at.above, at.nSeams = book or false, 0, false, 0
	-- (the headings of kinds and groups not shown this time are hidden after: a kind
	-- emptied or switched off, a trade type gone, the split off, a group emptied)
	for _, h in pairs(S.headings) do
		h.laid = false
	end
	for _, h in pairs(S.groupHeads) do
		h.laid = false
	end
	local skipping = false   -- (the kinds of a folded group: passed by)
	local nOrder = Order()
	for i = 1, nOrder do
		local t, key = orderType[i], order[i]
		if t == "line" then
			at.lineDue, skipping = true, false
		elseif t == "group" then
			skipping = false
			local count, zero = GroupCount(i, nOrder, holding)
			if count > 0 or zero then
				DueLine()
				NewRow()
				local gh = GroupHead(orderName[i])
				local folded = GroupFolded(orderName[i]) and not holding
				LayGroupHead(gh, folded, count)
				gh:ClearAllPoints()
				if book then
					-- (the book's: its plate in the middle, a seam over it when a row lies above)
					if at.above then
						M.Look.Seam(4, at.y - G.ROW_GAP / 2, G.CONTENT_W - 8)
					end
					at.above = false
					local gw = book:Group(gh, folded, G.CONTENT_W)
					gh:SetPoint("TOPLEFT", S.content, "TOPLEFT", (G.CONTENT_W - gw) / 2, -at.y)
				else
					gh:SetPoint("TOPLEFT", S.content, "TOPLEFT", 0, -at.y)
				end
				gh:Show()
				gh.laid = true
				at.y = at.y + G.GROUP_H
				at.laid = true
				skipping = folded
			end
		elseif not skipping then
			local list = S.byKind[key]
			local n = key == "empty" and S.nEmpties or (list and #list or 0)
			-- (0.22.1, Bags Full Warning) the bags full: Empty shows a slot with 0 on it, the warning's place
			local zero = key == "empty" and n == 0 and Move.Zero()
			if zero then
				n = 1
			end
			local plus = holding and TakesPlus(key)
			local h = (n > 0 or plus) and Heading(key, orderName[i]) or S.headings[key]
			if n > 0 or plus then
				DueLine()
				h.laid = true
				local folded = key ~= "empty" and Folded(key) and n > 1
				if key == "junk" then
					h.worth:SetText(S.junkWorth and S.junkWorth > 0 and GetMoneyString(S.junkWorth, true) or "")
					h.worth:SetShown(not SellShown())
				end
				LayHeading(h, folded)
				local shown = folded and 1 or n
				local items = shown + (plus and 1 or 0)
				local hw = HeadingWidth(h, key)
				local cols = math.min(items, G.COLS)
				local w = math.min(math.max(cols * G.PITCH - G.GAP, hw), G.CONTENT_W)
				if at.x > 0 and at.x + G.KIND_GAP + w > G.CONTENT_W then
					-- (0.20.4, bag_kinds_sketch: a big kind wraps in the room its row has left -- Hearthstone and
					-- Consumable share a row -- while that makes it at most one line taller than a row of its own)
					local room = G.CONTENT_W - at.x - G.KIND_GAP
					local fit = math.floor((room + G.GAP) / G.PITCH)
					if fit >= 2 and hw <= room and math.ceil(items / fit) <= math.ceil(items / G.COLS) + 1 then
						cols = math.min(items, fit)
						w = math.max(cols * G.PITCH - G.GAP, hw)
						at.x = at.x + G.KIND_GAP
					else
						NewRow()
					end
				elseif at.x > 0 then
					at.x = at.x + G.KIND_GAP
				end
				local x, y = at.x, at.y
				local nLines = math.ceil(items / cols)
				-- (2.1.116: in the book's look the kind is held till its row is laid, M.Look.Flush; else laid now)
				local k = M.Look.Hold(book)
				k.key, k.h, k.w, k.cols, k.n, k.shown, k.plus = key, h, w, cols, n, shown, plus
				k.zero, k.folded, k.list = zero, folded, list
				if not book then
					M.Look.Kind(k, x, y, 0)
				end
				at.rowH = math.max(at.rowH, G.HEAD + nLines * G.PITCH - G.GAP)
				at.x = x + w
				at.laid = true
			end
		end
	end
	if at.held > 0 then
		M.Look.Flush()   -- (the last row held in the book's look)
	end
	local y, rowH = at.y, at.rowH
	for _, gh in pairs(S.groupHeads) do
		if not gh.laid and gh:IsShown() then
			gh:Hide()
		end
	end
	for i = book and 1 or at.nLines + 1, #S.lines do
		S.lines[i].light:Hide()
		S.lines[i].dark:Hide()
	end
	if book then
		book:Seams(at.nSeams)
	end
	for i = at.nPlus + 1, #S.pluses do
		S.pluses[i]:Hide()
	end
	-- the headings and buttons this layout did not lay: hidden
	for key, h in pairs(S.headings) do
		if not h.laid and h:IsShown() then
			h:Hide()
			S.folds[key]:Hide()
		end
	end
	for _, b in ipairs(S.made) do
		if used[b] ~= S.stamp and b:IsShown() then
			b:Hide()
		end
	end
	local height = y + rowH
	S.content:SetHeight(math.max(height, 1))
	Dress()
	return height
end

-- the bag window laid: its grid, its kinds, its height, the Sell Junk button
function M:Layout()
	if not win.frame then
		return
	end
	S = BAGS
	M.LayTabs()   -- (0.22.0: the tab shown, before the bags are read: HeldBags)
	FitSearch()
	Grid()
	M.Look.Heights(M.Look.on)   -- (2.1.116: the book's backpack's heights while it dresses the bags)
	Insets()
	win.frame:SetWidth(G.WIDTH)
	Move.Before()   -- (0.22.1: whether this layout glides)
	local height = LayKinds()
	Move.After()
	M.Currencies.Foot()   -- (2.1.100: the currencies, then the special bags' key)
	-- For 5 Minutes: laid out again as the first item leaves Recent (one
	-- timer at a time, unless an earlier end comes)
	if recentEnds and not (win.expiryAt and win.expiryAt <= recentEnds) then
		win.expiryAt = recentEnds
		C_Timer.After(math.max(recentEnds - GetTime(), 0) + 0.2, RecentEnded)
	end
	win.frame:SetHeight(G.TOP + math.max(height, G.SLOT) + G.FOOT_NOW)
	-- the Sell Junk button on Junk's heading, at a vendor
	local sell = win.sell
	if SellShown() and S.headings.junk.laid then
		sell:ClearAllPoints()
		sell:SetPoint("RIGHT", S.headings.junk, "RIGHT", -G.SELL_IN, 0)
		sell:Show()
	else
		sell:Hide()
	end
	if M.Look.on then
		M.Look.d:Lay(win, G)   -- (2.1.116: the book's backpack laid on the window's new size)
	end
	MelloUI:Fire("bagwindow", true)
end

-- every view that shows laid again (a heading or group folded, a setting changed, the bags or the bank changed)
local function LayAll()
	if win.frame and win.frame:IsShown() then
		M:Layout()
	end
	if BankShown() then
		M:BankLayout()
	end
end

-- the items' marks only (the lock while one is moved, the search, the cooldowns): no new layout -- in every view
-- that shows
local function RefreshView(v)
	local C = C_Container
	for _, b in ipairs(v.made) do
		if b:IsShown() then
			local info = C.GetContainerItemInfo(b:GetBagID(), b:GetID())
			SetItemButtonDesaturated(b, info and info.isLocked)
			b:SetMatchesSearch(not (info and info.isFiltered))
			b:UpdateCooldown(info and info.iconFileID)
		end
	end
end
local function Refresh()
	if win.frame and win.frame:IsShown() then
		RefreshView(BAGS)
	end
	if BankShown() then
		RefreshView(BANK)
	end
end

--------------------------------------------------------------------------------
-- The game's bag window: kept in step, never shown
--------------------------------------------------------------------------------

local hidden = nil       -- the holder the game's combined window is parented to while this is on
local gameParent = {}    -- [the game's window] = its own parent, given back
local captured = false

-- the game's combined window; `reagent` (0.22.0): its Reagent Bag's window, ContainerFrame6 (the one
-- ContainerFrameReagentBagTemplate frame, the only one the game opens the Reagent Bag in: CanUseForBagID) -- held
-- under the same holder, the Reagent Bag shown on this window's side tab
local function Game(reagent)
	if reagent then
		local r = rawget(_G, "ContainerFrame6")
		return r and r.canUseForReagentBag == true and r or nil
	end
	return rawget(_G, "ContainerFrameCombinedBags")
end

local function GameOpen(reagent)
	local g = Game(reagent)
	return g and g:IsShown() and true or false
end

local Capture   -- (below)

-- (0.22.0) The window shows while the game has the bags or the Reagent Bag open; opened by the Reagent Bag alone (its
-- button on the bag bar) on its tab, else on the bags'. While it shows: the Reagent Bag's button (`how` "flip": the
-- game's ToggleBag of it) switches between the two tabs; the bags opened by the game (the backpack's button) their
-- tab; the bags the tab shows closed by the game while the other stays open, the other tab (a change of tab laid out
-- on the next frame: the game's own close of both goes on in this one). The Reagent Bag opened while the window shows
-- keeps the tab (the bag key opens the backpack, then the Reagent Bag). A tab the player picked stays while nothing
-- of it closes.
-- (2.1.49; pmyszczynski, GitHub issue #8) another bag addon showing the bags (Core/Overlaps.lua's "bags" job): this
-- window and its bank by kind step aside, as if switched off -- B opens one bag window. Read at each Apply (the module
-- on, a setting, the Addons page's switch: a /reload)
function M.Aside()
	local OV = rawget(MelloUI, "Overlaps")
	return type(OV) == "table" and type(OV.By) == "function" and OV.By("bags") or nil
end

local function Sync(how)
	if M.Aside() then
		return
	end
	if M.isEnabled and not captured and M.pending and not InCombatLockdown() then
		Capture()   -- (switched on while the bags were open: now they are closed)
	end
	if not (M.isEnabled and captured) then
		return
	end
	local open, reagent = GameOpen(), GameOpen(true)
	local f = win.frame
	local shown = f and f:IsShown()
	if not (open or reagent) then
		if shown then
			f:Hide()
		end
	elseif not shown then
		win.tab = (reagent and not open and not SB.Together()) and "reagent" or "bags"
		M:Open()
	elseif how == "flip" then
		M.SetTab(win.tab == "reagent" and "bags" or "reagent", true)
	elseif win.tab == "reagent" and open and not win.wasOpen then
		M.SetTab("bags", true)
	elseif win.tab == "bags" and win.wasOpen and not open then
		M.SetTab("reagent", true)
	elseif win.tab == "reagent" and win.wasReagent and not reagent then
		M.SetTab("bags", true)
	end
	win.wasOpen, win.wasReagent = open, reagent
end
M.Sync = Sync

local SyncHook = Shared("the bag window's step with the game's bags", function()
	Sync()
end, "hook")

local hooked = false
local function Hook()
	if hooked then
		return
	end
	hooked = true
	for _, name in ipairs({ "OpenAllBags", "CloseAllBags", "ToggleAllBags", "ToggleBackpack", "OpenBackpack",
		"CloseBackpack", "OpenBag", "CloseBag" }) do
		if type(rawget(_G, name)) == "function" then
			hooksecurefunc(name, SyncHook)
		end
	end
	-- (0.22.0) the bag bar's buttons: the Reagent Bag's switches the tab while the window stays
	if type(rawget(_G, "ToggleBag")) == "function" then
		hooksecurefunc("ToggleBag", Shared("the bag window's step with the game's ToggleBag", function(id)
			Sync(id == G.REAGENT and "flip" or nil)
		end, "hook"))
	end
end

-- Combined Bags held on while this is on (the game's own setting: a CVar),
-- put back as it was when this goes off.
-- (2.1.116; a player's /mellobug of 2026-12-03: every right-click sell at a vendor forbidden, out of combat, for a whole
-- session -- UseContainerItem, the game's own bag click) Setting it fires the game's USE_COMBINED_BAGS_CHANGED inside the
-- call (a synchronous event), so the game's handler ran in MelloUI's run and its note of the setting
-- (ContainerFrameSettingsManager.isUsingCombinedBags) kept MelloUI's taint for the rest of the session. Every bag open
-- reads that note -- the vendor's and the bank's own OnShow open the bags first -- so the vendor's tab
-- (MerchantFrame.selectedTab) and the bank's type were written in that taint, and the bag click read them on its way to
-- UseContainerItem. So the setting is never changed in a session: only at MelloUI's own load (ADDON_LOADED: before the
-- game's VARIABLES_LOADED start-up, which reads it and writes the note in the game's own run) and at the logout or
-- /reload (PLAYER_LOGOUT: the next load reads it). Switched on in a session with the setting off, the game's own bags
-- stay until a /reload (Capture asks for it). (Fields of M, not locals: the file is at Lua's 200 locals.)
function M.SetCombined(on)
	local db = M.db
	if not db then
		return
	end
	if on then
		if not GetCVarBool("combinedBags") then
			db.combinedWas = false
			SetCVar("combinedBags", 1)
		end
	elseif db.combinedWas == false then
		db.combinedWas = nil
		SetCVar("combinedBags", 0)
	end
end

-- the game's bags are its one combined window now (the setting on; the Gamepad UI always uses it)
function M.CombinedNow()
	return GetCVarBool("combinedBags") or MelloUI.Safe.GamepadUI() and true or false
end

-- The game's window is moved under the holder only while it is closed (at
-- login, or at its next close when this is switched on with the bags open):
-- moved while it shows, its OnHide would run from this code (tainted), and
-- the game's own bag records with it. Out of combat too.
function Capture()
	local g, r = Game(), Game(true)
	if captured or not g then
		return
	end
	if InCombatLockdown() or g:IsShown() or (r and r:IsShown()) then
		M.pending = true
		return
	end
	M.pending = nil
	if not M.CombinedNow() then
		-- (2.1.116, SetCombined above) the game's setting off: it is set at the logout or /reload, never here
		MelloUI:AskReload("MelloUI's bag window is on: type /reload to finish putting the game's bags away.")
		return
	end
	hidden = hidden or CreateFrame("Frame", nil, UIParent)
	hidden:Hide()
	gameParent[g] = g:GetParent()
	g:SetParent(hidden)
	if r then
		gameParent[r] = r:GetParent()
		r:SetParent(hidden)
	end
	captured = true
end

-- Given back closed: while it is under the holder its Hide runs no script
-- (it is not visible), and given back hidden its OnShow does not run either;
-- the game's own next open lays it out
local function Release()
	if not captured then
		M.pending = nil
		return
	end
	if InCombatLockdown() then
		M.pending = true
		return
	end
	M.pending = nil
	captured = false
	local g, r = Game(), Game(true)
	if g and g:IsShown() then
		g:Hide()
	end
	if r and r:IsShown() then
		r:Hide()
	end
	if win.frame and win.frame:IsShown() then
		win.closing = true
		win.frame:Hide()
		win.closing = false
	end
	if g then
		g:SetParent(gameParent[g] or UIParent)
	end
	if r and gameParent[r] then
		r:SetParent(gameParent[r])
	end
	-- (2.1.116: the player's own Combined Bags given back at the logout or /reload, SetCombined)
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------

local Listen   -- (below: the events while shown)

-- The bags' Window Background (0.19.4, the options audit: Backpack Kit's, as the game's bag windows and the bank wear
-- it) on this window's page: the shell's page stone takes it (opts.background), with the kit look, as theirs do
local function WindowBackground()
	local panel = MelloUI:GetModule("BackpackPanel")
	return panel and panel.WindowBackground and panel:WindowBackground() or nil
end

-- The money lies on the page: in dark ink while the page is parchment (the parchment ink rule, QuestInk.lua), in its
-- own colours otherwise (the texts of this window's own money frame, the game's template)
local MONEY_TEXTS = { "GoldButton", "SilverButton", "CopperButton" }

-- (2.1.116; the user, 2026-12-05: "mousing over the gold in my backpack, makes the numbers gain this outline") a coin's
-- text is its button's: the game puts the button's state font (NumberFontNormalRight: light, outlined) back on it as
-- the mouse comes and goes, in the engine, past QuestInk's hooks. While inked every state's font is the ink's (the
-- text's own face, size, colour and shadow as inked; one font a coin, made at its first ink), the game's back after
function M.CoinFonts(button, fs, inked, name)
	if not button.SetNormalFontObject then
		return
	end
	local saved = win.coinFonts   -- [button] = { its normal, highlight and disabled fonts; ink = its ink's font }
	if not saved then
		saved = {}
		win.coinFonts = saved
	end
	local s = saved[button]
	if inked then
		if not s then
			local normal = button:GetNormalFontObject()
			-- (a state with no font of its own shows the normal one: given it back as that)
			s = { normal = normal, highlight = button:GetHighlightFontObject() or normal,
				disabled = button:GetDisabledFontObject() or normal, ink = CreateFont(name .. "Ink") }
			saved[button] = s
		end
		local font = s.ink
		local ok, path, size = pcall(fs.GetFont, fs)
		if ok and type(path) == "string" and type(size) == "number" then
			font:SetFont(path, size, "")
		end
		font:SetTextColor(fs:GetTextColor())
		font:SetShadowColor(fs:GetShadowColor())
		font:SetJustifyH(fs:GetJustifyH())
		s.on = true
	elseif s and s.on and s.normal then
		s.on = false
	else
		return
	end
	-- (the fonts switched are ours, not the game's: QuestInk keeps the game's colour it had, QI.inking)
	local QI = MelloUI.QuestInk
	local was = QI.inking
	QI.inking = true
	button:SetNormalFontObject(s.on and s.ink or s.normal)
	button:SetHighlightFontObject(s.on and s.ink or s.highlight)
	button:SetDisabledFontObject(s.on and s.ink or s.disabled)
	QI.inking = was
end

local function InkMoney()
	local QI, money = MelloUI.QuestInk, win.money
	if not (QI and QI.InkText and QI.PlainText and money) then
		return
	end
	-- (the aged parchment too, 0.19.8; 2.1.116: the book's backpack's money strip)
	local paper = M.Look.on or (Kit:IsOn(AREA) and Kit:BackgroundIsPaper(WindowBackground()))
	for _, key in ipairs(MONEY_TEXTS) do
		local button = money[key]
		local fs = button and button.Text
		if fs then
			-- (its button's state fonts after the ink, before the plain look: QI.PlainText's face and colour last)
			if paper then
				QI.InkText(fs)
				M.CoinFonts(button, fs, true, "MelloUIBagWindowMoney" .. key)
			else
				M.CoinFonts(button, fs, false)
				QI.PlainText(fs)
			end
		end
	end
end

-- the bags' Window Background changed (Backpack Kit's option or the picker, on the bus whether that module is on or
-- off): the page and the money's ink at once (taken with the window, at its first open)
local BackgroundChanged = Shared("'setting' on the bus (the bag window's background)", function(name, key)
	if name == "BackpackPanel" and key == "windowBackground" and win.shell then
		win.shell:SetBackground()
		InkMoney()
	end
end)

local Shown = Shared("OnShow on the bag window", function()
	MelloUI:PlayUISound("bags_open")
	Listen(true)
	if win.money then
		MoneyFrame_UpdateMoney(win.money)
	end
	InkMoney()
	Move.Opened()   -- (0.22.1: the first layout lays, the money's sum as shown)
	if not M.pooled then
		M.MakePool()   -- (2.1.25: every slot's button made out of combat, MelloCro/MelloUI#1)
	end
	M:Layout()
end, "script")

local Hidden = Shared("OnHide on the bag window", function()
	Listen(false)
	Move.Closed()
	-- Recent Lasts Until The Bags Close: let go now (For 5 Minutes keeps its clock)
	if not (M.db and M.db.recentFor == "minutes") then
		wipe(heldID)
		wipe(heldAt)
	end
	-- closed here (its close button, Escape): the game's bags closed too, its Reagent Bag too (0.22.0)
	if not win.closing and captured then
		if GameOpen() then
			Game():Hide()
		end
		if GameOpen(true) then
			Game(true):Hide()
		end
	end
	MelloUI:PlayUISound("bags_close")
	MelloUI:Fire("bagwindow", false)
end, "script")

local SortClick = Shared("OnClick on the bag window's sort button", function()
	MelloUI:PlayUISound("menu_button")
	C_Container.SortBags()
end, "script")

local SortEnter = Shared("OnEnter on the bag window's sort button", function(self)
	W.ShowTooltip(self, TEXT.sort)
end, "script")

-- Settings: the settings window on Windows, the Bags pick (the bag window's
-- panel module's word: its page and pick)
local SETTINGS_SCRIPTS = {
	OnClick = Shared("OnClick on the bag window's Settings", function()
		MelloUI:OpenConfig("BackpackPanel")
	end, "script"),
	OnEnter = Shared("OnEnter on the bag window's Settings", function(self)
		W.ShowTooltip(self, TEXT.settings, TEXT.settingsTip)
	end, "script"),
	OnLeave = W.TipLeave,
}

local SellClick = Shared("OnClick on the bag window's Sell Junk", function()
	if not AtVendor() then
		return
	end
	local CM = C_MerchantFrame
	if CM and CM.SellAllJunkItems and (not CM.IsSellAllJunkEnabled or CM.IsSellAllJunkEnabled()) then
		CM.SellAllJunkItems()
	else
		for _, e in ipairs(S.byKind.junk) do
			C_Container.UseContainerItem(e.bag, e.slot)
		end
		MelloUI:Fire("junksold")   -- (Custom Sounds' sale: 2.1.13, its hook on the use gone)
	end
end, "script")

-- The side tabs (0.22.0; a player's report, 2026-10-14: "When opening the Reagent Bag, we cannot move items from it to
-- our regular bags ... integrate the Reagent Bag into the main inventory as a separate tab"; the user: "why not just
-- add like 2 tabs on the side of it, 1 for backpack, other for reagent bag", then the side tabs of
-- MelloUI-BuildData/output/bag_reagent_sketch/bag_reagent_sidetabs.jpg, "reduce its size to a reasonable size").
-- The game's own side tabs (LargeSideTabButtonTemplate: its art; the kit's side tab on it, Kit:SkinSideTab, every
-- window's Side Tab Border) at G.TAB_SCALE, on the window's left under its ring, shown while a Reagent Bag is on:
-- the Backpack (the bags) and the Reagent Bag (its slots, laid by kind as the bags'). Clicked, a tab shows its bags;
-- an item dropped on a tab goes into that bag's first free slot (the game's own: a Reagent Bag takes only reagents,
-- and the game says so); an item held over a tab a moment opens it.
do
	local TABS = { "bags", "reagent" }
	-- (0.25.0) the backpack and the Reagent Bag of MelloUI's icon set (the game's art until then)
	local ICONS = { bags = MelloUI.Widgets.IconPath("bag_backpack"), reagent = MelloUI.Widgets.IconPath("bag_reagent") }
	local HOLD = 0.6   -- s an item is held over a tab before the tab opens
	-- (2026-10-21) a tab's icon from its copy for its size (MelloUI.Icons): the template's interior (50 units, its
	-- texture coordinates cut 1/32 in: SidePanelTabButtonMixin:UpdateIconInterior), laid again each time it does
	local iconOf = setmetatable({}, { __mode = "k" })
	local INTERIOR, CUT = 50, 0.03125
	local function TabIcon(tab)
		MelloUI.Icons.Set(tab.Icon, iconOf[tab], INTERIOR, CUT, 1 - CUT, CUT, 1 - CUT)
	end
	-- the game's art is drawn for a window's right: on the left it is mirrored (the plain look; the kit's rim is
	-- square), the icon nudged the other way (the template's Camelot offset is -4)
	local MIRROR = { Background = "common-sidetab", HighlightTexture = "common-sidetab-hover",
		SelectedTexture = "common-sidetab-selected", TabGlow = "common-sidetab-selected", Mask = "common-sidetab-mask" }

	local function Mirror(tab)
		local info = C_Texture and C_Texture.GetAtlasInfo
		for key, atlas in pairs(MIRROR) do
			local region = tab[key]
			local ok, a = pcall(info, atlas)
			if region and ok and type(a) == "table" then
				local l, r, t, b = Num(a.leftTexCoord), Num(a.rightTexCoord), Num(a.topTexCoord), Num(a.bottomTexCoord)
				if l and r and t and b then
					pcall(region.SetTexCoord, region, r, l, t, b)
				end
			end
		end
	end

	local function IconOffsets()
		return 4, 0
	end

	local function KeyOf(tab)
		return win.tabs and tab == win.tabs.reagent and "reagent" or "bags"
	end

	-- a bag's first free slot
	local function FreeSlot(bag)
		local C = C_Container
		for slot = 1, Num(C.GetContainerNumSlots(bag)) or 0 do
			if not C.GetContainerItemInfo(bag, slot) then
				return slot
			end
		end
		return nil
	end

	-- the bags a tab shows: free slots, all slots (the tip)
	local function Room(key)
		local C, free, all = C_Container, 0, 0
		local inv = Constants and Constants.InventoryConstants
		local first, last = 0, inv and Num(inv.NumBagSlots) or 4
		if key == "reagent" then
			first, last = G.REAGENT, G.REAGENT
		end
		for bag = first, last do
			local ok, n = pcall(C.GetContainerNumFreeSlots, bag)
			free = free + (ok and Num(n) or 0)
			all = all + (Num(C.GetContainerNumSlots(bag)) or 0)
		end
		return free, all
	end

	-- the item held dropped on a tab: into the Reagent Bag (the game's own PutItemInBag: its first free slot, or the
	-- game's word that it does not go there or the bag is full); into the bags' first free slot, a normal bag's before
	-- a bag type's (the game's own pickup on it), or, the bags full, the game's PutItemInBackpack and its word
	local function Drop(key)
		if not CursorItem() then
			return false
		end
		win.dropAt = GetTime()
		local C = C_Container
		if key == "reagent" then
			local ok, inv = pcall(C.ContainerIDToInventoryID, G.REAGENT)
			if ok and Num(inv) then
				PutItemInBag(inv)
			end
			return true
		end
		local inv = Constants and Constants.InventoryConstants
		local fb, fs
		for bag = 0, inv and Num(inv.NumBagSlots) or 4 do
			local slot = FreeSlot(bag)
			if slot then
				local ok, _, family = pcall(C.GetContainerNumFreeSlots, bag)
				if bag == 0 or not (ok and Num(family) and Num(family) ~= 0) then
					C.PickupContainerItem(bag, slot)
					return true
				end
				fb, fs = fb or bag, fs or slot
			end
		end
		if fb then
			C.PickupContainerItem(fb, fs)
		else
			PutItemInBackpack()
		end
		return true
	end

	-- the tabs' picked look: the game's SelectedTexture, the kit's rim read again (its glow); MelloUI's own look's
	-- plate (M.TabLook)
	local function Checked()
		for _, key in ipairs(TABS) do
			local tab = win.tabs and win.tabs[key]
			if tab then
				if tab.SetChecked then
					tab:SetChecked(key == win.tab)
				elseif tab.SelectedTexture then
					tab.SelectedTexture:SetShown(key == win.tab)   -- (retail's mixin has none: M.MakeTabs)
				end
				local rep = Kit.repOf and Kit.repOf[tab]
				local rim = rep and rep.object
				if rim and rim.Update then
					rim:Update()
				end
			end
		end
		M.TabLook(win.shell and win.shell.kit)
	end

	-- an item held over a tab a moment: the tab opens (one shared function: the tab and the time in win.hold*)
	local function Held()
		local tab = win.holdTab
		if tab and GetTime() - (win.holdAt or 0) >= HOLD - 0.05 and CursorItem() and tab:IsMouseOver() then
			win.holdTab = nil
			M.SetTab(KeyOf(tab))
		end
	end

	-- (the click's sound: the template's own, the game's side tab sound)
	local TabUp = Shared("OnMouseUp on the bag window's side tabs", function(tab, button, upInside)
		if button ~= "LeftButton" or not upInside or Drop(KeyOf(tab)) or win.dropAt == GetTime() then
			return
		end
		M.SetTab(KeyOf(tab))
	end, "script")

	local TabDrag = Shared("OnReceiveDrag on the bag window's side tabs", function(tab)
		Drop(KeyOf(tab))
	end, "script")

	local TabEnter = Shared("OnEnter on the bag window's side tabs", function(tab)
		local key = KeyOf(tab)
		if tab.melloPlate and not win.shell.kit then
			W.Paint(tab.melloPlate, "hover")
		end
		local held = CursorItem() ~= nil
		local free, all = Room(key)
		W.ShowTooltip(tab, key == "reagent" and TEXT.reagentBag or TEXT.backpack,
			held and TEXT.tabDrop or F(TEXT.tabFree, free, all), nil, "ANCHOR_LEFT")
		if held and key ~= win.tab then
			win.holdTab, win.holdAt = tab, GetTime()
			C_Timer.After(HOLD, Held)
		end
	end, "script")

	local TabLeave = Shared("OnLeave on the bag window's side tabs", function(tab)
		win.holdTab = nil
		if tab and tab.melloPlate then
			W.Paint(tab.melloPlate, "innerPanel")
		end
		GameTooltip:Hide()
	end, "script")

	local function ShellReplace(region, opts)
		return win.shell:Replace(region, opts)
	end

	local function SkinTab(K, tab)
		K:SkinSideTab(tab, ShellReplace)
	end

	-- (1.0, the user's pick C of the side tabs' sheet, 2026-10-20: "these 2 side tabs on the Backpack have a wierd
	-- texture" -- the game's side tab art showed, the kit's dress not run in MelloUI's look) MelloUI's look's own tab:
	-- a slim plate of the dark panel (the hover's colour under the pointer), a line on its outer edge -- the open
	-- tab's gold, the other's the border's -- the closed tab's icon dimmed, and the game's art out of sight (the art
	-- the kit's rim fades too: Kit:SkinSideTab's Background and alsoFade). The kit look dresses the template as ever.
	M.TAB_ART = { "Background", "SelectedTexture", "TabGlow", "HighlightTexture" }

	function M.TabPlate(tab)
		local bg = tab:CreateTexture(nil, "BACKGROUND", nil, -7)
		bg:SetAllPoints()
		W.Paint(bg, "innerPanel")
		local edge = tab:CreateTexture(nil, "OVERLAY", nil, 6)
		edge:SetPoint("TOPLEFT")
		edge:SetPoint("BOTTOMLEFT")
		edge:SetWidth(3 / G.TAB_SCALE)
		W.Paint(edge, "border")
		tab.melloPlate, tab.melloEdge = bg, edge
		win.shell:Plain(bg)
		win.shell:Plain(edge)
	end

	-- the tabs in the look now (`kit`: the kit look on, its rim fading the game's art itself)
	function M.TabLook(kit)
		-- (2.1.116: the book's backpack hangs its own ribbons on them, the template's art out of sight as in
		-- MelloUI's look: M.Look)
		local book = M.Look.on
		if book and win.tabs then
			M.Look.d:Tabs(win.tabs, win.tab)
		end
		for _, key in ipairs(TABS) do
			local tab = win.tabs and win.tabs[key]
			if tab then
				if not kit or book then
					for _, name in ipairs(M.TAB_ART) do
						local region = tab[name]
						if region then
							region:SetAlpha(0)
						end
					end
				end
				-- (the user's screenshot, 2026-10-20: "they dont show the icons") the template's mask cuts the icon to the
				-- game's tab shape, mirrored here for the left: in the game nothing of the icon was left. MelloUI's plate
				-- shows it whole -- and the kit's rim too (2.1.4; a player, 2026-11-05: "Bag icons missing in
				-- oldschool"): the rim is square and fits the icon in itself (Kit:SlotPlaceIcon), which the game's
				-- mask, left where the game's art stood, no longer covered
				local mask, icon = tab.Mask, tab.Icon
				if mask and icon.RemoveMaskTexture and not tab.melloUnmasked then
					pcall(icon.RemoveMaskTexture, icon, mask)
					tab.melloUnmasked = true
				end
				local open = key == win.tab
				if tab.melloEdge then
					W.Paint(tab.melloEdge, open and "selectedTrim" or "border")
				end
				tab.Icon:SetDesaturated((not kit or book) and not open)
				tab.Icon:SetAlpha(((kit and not book) or open) and 1 or 0.7)
			end
		end
	end

	-- the tabs, with the window (Build), hidden until a layout finds a Reagent Bag
	function M.MakeTabs(f)
		local k = G.TAB_SCALE
		local tabs, above = {}, nil
		for _, key in ipairs(TABS) do
			local tab = CreateFrame("Frame", nil, f, "LargeSideTabButtonTemplate")
			tab:SetScale(k)
			Mirror(tab)
			tab.GetIconAnchorOffsetsForTabArt = IconOffsets   -- (an own frame of the game's template: its mixin's hook)
			-- (1.2.3, the user's error on retail: "attempt to call a nil value" -- retail's mixin of this template has
			-- fewer methods than Forever's: each one asked for where it is, its job done here where it is not)
			if tab.InitializeIconAnchoring then
				tab:InitializeIconAnchoring()
			else
				tab.Icon:ClearAllPoints()
				tab.Icon:SetPoint("CENTER", tab, "CENTER", IconOffsets())
			end
			if tab.SetFillToInterior then
				tab:SetFillToInterior(true)
			end
			iconOf[tab] = ICONS[key]
			TabIcon(tab)   -- (the interior's size and crop too)
			if tab.UpdateIconInterior then
				hooksecurefunc(tab, "UpdateIconInterior", TabIcon)   -- (its crop set again by the template: ours after it)
			end
			if tab.SetCustomOnMouseUpHandler then
				tab:SetCustomOnMouseUpHandler(TabUp)
			else
				Perf.HookScript(tab, "OnMouseUp", TabUp)
			end
			Perf.HookScript(tab, "OnReceiveDrag", TabDrag)
			-- (1.2.3, the user's retail error: "SharedUIPanelTemplates.lua:346: bad argument #1 to 'SetText'" -- the
			-- template's own OnEnter shows its tooltipText, which these tabs never set; Forever's returns early without
			-- one, retail's does not) ours alone: its tooltip is the tab's whole hover
			Perf.SetScript(tab, "OnEnter", TabEnter)
			Perf.HookScript(tab, "OnLeave", TabLeave)
			if above then
				tab:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, -G.TAB_GAP / k)
			else
				tab:SetPoint("TOPRIGHT", f, "TOPLEFT", 0, -G.TAB_Y / k)
			end
			tab:Hide()
			M.TabPlate(tab)
			win.shell:Kit(SkinTab, tab)
			tabs[key] = tab
			above = tab
		end
		win.tabs = tabs
		M.TabLook(win.shell.kit)
	end

	-- the tabs laid (each layout): shown while a Reagent Bag is on (else the bags, no tab), its own icon on its tab
	function M.LayTabs()
		local n = Num(C_Container.GetContainerNumSlots(G.REAGENT)) or 0
		-- (2.1.40) Reagent Bag With The Bags: one view, no tabs
		local together = SB.Together()
		if n == 0 or together then
			win.tab = "bags"
		end
		local tabs = win.tabs
		if not tabs then
			return
		end
		for _, key in ipairs(TABS) do
			tabs[key]:SetShown(n > 0 and not together)
		end
		if n > 0 then
			local ok, inv = pcall(C_Container.ContainerIDToInventoryID, G.REAGENT)
			local okT, icon = pcall(GetInventoryItemTexture, "player", ok and inv or 0)
			-- (2.1.4; a player, 2026-11-05: "Bag icons missing", every skin) through MelloUI.Icons as the Backpack's: a
			-- plain SetTexture kept the crop of the set's copy sheet (MelloUI.Icons' size copies), so the bag's own
			-- icon showed only that sliver of itself
			iconOf[tabs.reagent] = okT and icon and not Secret(icon) and icon or ICONS.reagent
			TabIcon(tabs.reagent)
		end
		Checked()
	end

	-- a tab picked (its click, an item held over it, the game's bag buttons: Sync); `soon`: laid out on the next
	-- frame
	function M.SetTab(key, soon)
		-- (2.1.40: with the Reagent Bag in the bags' view, the one view only)
		key = (key == "reagent" and not SB.Together()) and "reagent" or "bags"
		if win.tab == key then
			return
		end
		win.tab = key
		Checked()
		Move.Tab()   -- (0.22.1: the items faded over, not glided)
		if soon then
			LayoutSoon()
		elseif win.frame and win.frame:IsShown() then
			M:Layout()
		end
	end
end

-- (2.1.37; the user, 2026-11-10, after the map's grip: "what can we do for other windows then?") the bag window sized
-- by its grip: across, the columns (8 to 16, Columns: Grid's own setting, so the configurator's slider shows it); its
-- height stays the items'. Held by the side across from the grip and the screen edge it stands nearer (bags low on the
-- screen grow up), so the grip stays under the pointer
local Cols = {}

function Cols.Pin(f)
	local x, y = f:GetCenter()
	local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	x, y = (Num(x) or 0) * s, (Num(y) or 0) * s
	local low = y < (Num(UIParent:GetHeight()) or 768) / 2
	local right = x > (Num(UIParent:GetWidth()) or 1024) / 2
	return (low and "BOTTOM" or "TOP") .. (right and "RIGHT" or "LEFT")
end

function Cols.Start()
	return G.COLS
end

function Cols.Drag(from, gx, _, roomX)
	from = from or G.COLS
	local cols = from + math.floor(gx / G.PITCH + 0.5)
	cols = Clamp(math.min(cols, from + math.floor(roomX / G.PITCH)), 8, 16, 10)
	if M.db and cols ~= Clamp(M.db.columns, 8, 16, 10) then
		MelloUI:NotifySettingChanged("BagWindow", "columns", cols)
	end
end

function Cols.Reset()
	MelloUI:NotifySettingChanged("BagWindow", "columns", 10)
end

--------------------------------------------------------------------------------
-- The pad (2.1.49; the user, 2026-11-12, at a vendor with a controller: "the controls dont appear on the backpack,
-- picking up the item with "X" leads to me not being able to drop it anymore", then "MelloUI's bag, controller-ready")
-- In the Gamepad UI the game's frame manager focuses the game's own backpack -- held hidden under this window's holder
-- -- so its keys went to slots nobody saw. This window reads the pad itself while it holds it (MelloUI.Gamepad's
-- G.Own), with the game's backpack's own buttons (ContainerFrameCombinedBagsMixin:SetupGamepad): the D-pad walks the
-- window (the gold frame), A a slot's left click (pick up, put down), X its right click (use, equip, open, sell at a
-- vendor) -- both the slot's own click through the binding, by its name (spec.direct: the game takes a use or a sale
-- only from the player's click) --, B a held item put back first, else the window's own steps and its close (as
-- Escape). A strip of the pad's coins under the window says them, X's word by the focused slot. While the game's
-- frame manager focuses a window of its own that shows (the vendor's, with its L2 / R2), the pad is the game's; back
-- on the backpack, this window's again.
--------------------------------------------------------------------------------

do   -- (its locals in a block: the file's main chunk is near Lua's 200)
	local PAD_KEYS = {
		PADDUP = "UP", PADDDOWN = "DOWN", PADDLEFT = "LEFT", PADDRIGHT = "RIGHT",
		PAD1 = "A", PAD2 = "BACK", PAD3 = "X", PAD4 = "MORE",
		PADLSHOULDER = "NONE", PADRSHOULDER = "NONE",   -- (LB / RB a tab row's: MelloUI.Gamepad binds them)
	}
	M.PAD_KEYS = PAD_KEYS

	local PadPress = Shared("the bag window's pad keys", function(name, down)
		if down and name == "MORE" then
			local Pad = MelloUI.Gamepad
			M.PadMore(Pad and Pad.Current and Pad.Current())
			return
		end
		if not down or name ~= "BACK" then
			return
		end
		if GetCursorInfo() then
			ClearCursor()   -- (the game's own Back: a held item put back where it came from first)
			return
		end
		local Pad = MelloUI.Gamepad
		if Pad and Pad.Back then
			Pad.Back()
		end
	end, "script")
	M.PadPress = PadPress

	-- X's word for a focused slot (nil: X does nothing there, its prompt hidden)
	local function PadWord(c)
		if not (c and c.GetBagID and c.GetID and C_Container and C_Container.GetContainerItemInfo) then
			return nil
		end
		local okBag, bag = pcall(c.GetBagID, c)
		local okInfo, info = false, nil
		if okBag and bag then
			okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, c:GetID())
		end
		if not (okInfo and type(info) == "table") then
			return nil
		end
		local merchant = rawget(_G, "MerchantFrame")
		if merchant and merchant:IsShown() then
			return TEXT.padSell
		end
		if info.hasLoot then
			return TEXT.padOpen
		end
		local link, I = info.hyperlink, rawget(_G, "C_Item")
		if link and I and I.IsEquippableItem then
			local ok, yes = pcall(I.IsEquippableItem, link)
			if ok and yes then
				return TEXT.padEquip
			end
		end
		if link and I and I.GetItemSpell then
			local ok, spell = pcall(I.GetItemSpell, link)
			if ok and spell then
				return TEXT.padUse
			end
		end
		return nil
	end
	M.PadWord = PadWord

	-- Y's menu on a focused slot: the game's backpack's More (ContainerFrame.lua, itemMoreActions), its entries as it
	-- shows them -- Feed to Pet (a hunter whose pet eats it), Bind to Action Bar (an item that is used), Destroy Item,
	-- Split Stack (more than one); nothing while an item is held or at a vendor (the game's own rule). The menu and each
	-- step are MelloUI's questions (MelloUI:Confirm: the pad drives them; every look -- Modern, Default, Oldschool)
	local FEED_PET = 6991   -- (the game's FEED_PET_SPELL_ID)

	local function Word(global, fallback)
		local w = rawget(_G, global)
		return W.Tr(type(w) == "string" and w ~= "" and w or fallback)
	end

	local function Call(fn, ...)
		if type(fn) ~= "function" then
			return false, nil
		end
		return pcall(fn, ...)
	end

	-- a focused slot's bag, slot and item (nil: no item there)
	local function SlotOf(c)
		local C = rawget(_G, "C_Container")
		if not (c and c.GetBagID and c.GetID and type(C) == "table") then
			return nil
		end
		local okBag, bag = pcall(c.GetBagID, c)
		bag = okBag and Num(bag) or nil
		local slot = bag and Num(c:GetID())
		if not slot then
			return nil
		end
		local ok, info = Call(C.GetContainerItemInfo, bag, slot)
		if not (ok and type(info) == "table" and Num(info.itemID)) then
			return nil
		end
		return bag, slot, info
	end

	-- the item in its slot still, picked up onto the cursor (nil: not there, or the cursor busy)
	local function Lift(bag, slot, id)
		if GetCursorInfo() then
			return false
		end
		local ok, info = Call(C_Container.GetContainerItemInfo, bag, slot)
		if not (ok and type(info) == "table" and Num(info.itemID) == id) then
			return false
		end
		Call(C_Container.PickupContainerItem, bag, slot)
		local kind, got = GetCursorInfo()
		return kind == "item" and Num(got) == id
	end

	local function Feed(bag, slot, id)
		if Lift(bag, slot, id) then
			local I = rawget(_G, "C_Item")
			Call((type(I) == "table" and I.DropItemOnUnit) or rawget(_G, "DropItemOnUnit"), "pet")
		end
		if GetCursorInfo() then
			ClearCursor()
		end
	end

	-- a pad button's name as the pad's own labels say it (MelloUI.Gamepad's faces: "X", "Square")
	local function PadName(key)
		local Pad = MelloUI.Gamepad
		local faces = Pad and Pad.FACES and Pad.FACES[Pad.Style and Pad.Style() or "Letters"] or nil
		local n = faces and faces[key] or key
		return n:sub(1, 1) == "@" and (n:sub(2, 2):upper() .. n:sub(3)) or n
	end

	-- Destroy: asked first, answered with X (not A: a quick second press of the menu's A never throws an item away);
	-- deleted in that press's own run (the game deletes only from the player's press: Discard's way). The other face
	-- buttons and the D-pad do nothing meanwhile ("NONE": never the game's own -- A a jump, the D-pad a spell)
	local DESTROY_KEYS = { PAD3 = "DESTROY", PAD2 = "KEEP", PAD1 = "NONE", PAD4 = "NONE", PADDUP = "NONE",
		PADDDOWN = "NONE", PADDLEFT = "NONE", PADDRIGHT = "NONE" }
	local function Destroy(bag, slot, id, link)
		MelloUI:Confirm({
			text = F(TEXT.padDestroyAsk, link, PadName("PAD3"), PadName("PAD2")),
			pad = { keys = DESTROY_KEYS, press = function(name, down)
				if not down then
					return nil
				end
				if name == "DESTROY" then
					if Lift(bag, slot, id) then
						Call(rawget(_G, "DeleteCursorItem"))
					end
					if GetCursorInfo() then
						ClearCursor()   -- (the game did not let it go: back in its slot)
					end
					return "done"
				end
				return name == "KEEP" and "cancel" or nil
			end },
		})
	end

	-- Split Stack: MelloUI's question counting the part (the user's ask, 2026-11-12: every look, Oldschool or not). Not
	-- the game's split box: opened from MelloUI in the Gamepad UI it hands itself to the game's frame manager from its
	-- OnShow -- that run MelloUI's, tainted (the 0.15.0 freeze's kind) -- and its own key handler takes the pad's
	-- buttons before any binding (the simulator, 2026-11-12). From 1 (the game's start): D-pad left / right one, up /
	-- down ten; A splits that many off onto the cursor (A puts them down, B back), B cancels
	local SPLIT_KEYS = { PADDLEFT = "LESS", PADDRIGHT = "MORE", PADDDOWN = "LESS10", PADDUP = "MORE10", PAD1 = "SPLIT",
		PAD2 = "CANCEL", PAD3 = "NONE", PAD4 = "NONE" }

	local function SplitText(link, n, count)
		return F(TEXT.padSplitAsk, link, n, count, PadName("PAD1"), PadName("PAD2"))
	end

	local function SplitAsk(bag, slot, id, link, count)
		local n = 1
		MelloUI:Confirm({
			text = SplitText(link, n, count),
			pad = { keys = SPLIT_KEYS, press = function(name, down, say)
				if not down then
					return nil
				end
				if name == "CANCEL" then
					return "cancel"
				end
				if name == "SPLIT" then
					local ok, info = Call(C_Container.GetContainerItemInfo, bag, slot)
					if not GetCursorInfo() and ok and type(info) == "table" and Num(info.itemID) == id
						and (Num(info.stackCount) or 0) >= n and not info.isLocked then
						Call(C_Container.SplitContainerItem, bag, slot, n)
					end
					return "done"
				end
				local step = (name == "LESS" or name == "MORE") and 1 or 10
				local sign = (name == "LESS" or name == "LESS10") and -1 or 1
				n = math.min(count, math.max(1, n + sign * step))
				if type(say) == "function" then
					say(SplitText(link, n, count))
				end
				return nil
			end },
		})
	end

	-- the entries for a focused slot, and its item's link (nil: no menu)
	local function MoreEntries(c)
		local bag, slot, info = SlotOf(c)
		if not bag or GetCursorInfo() then
			return nil
		end
		local merchant = rawget(_G, "MerchantFrame")
		if merchant and merchant:IsShown() then
			return nil
		end
		local id = Num(info.itemID)
		local link = MelloUI.Safe.Text(info.hyperlink) or ("item " .. id)
		local list = {}
		local _, class = UnitClass("player")
		if class == "HUNTER" then
			local Spells, Pet = rawget(_G, "C_Spell"), rawget(_G, "C_PetInfo")
			local okU, usable = Call(type(Spells) == "table" and Spells.IsSpellUsable, FEED_PET)
			local okE, eats = Call(type(Pet) == "table" and Pet.CanPetEatItem, id)
			if okU and usable == true and okE and eats == true then
				list[#list + 1] = { label = Word("CONTEXT_ACTION_LABEL_FEED_TO_PET", TEXT.padFeed), onClick = function()
					Feed(bag, slot, id)
				end }
			end
		end
		local Pad = MelloUI.OwnBars and MelloUI.OwnBars.Pad
		local I = rawget(_G, "C_Item")
		local okUse, usableItem = Call(type(I) == "table" and I.IsUsableItem, id)
		if Pad and Pad.BindItem and okUse and usableItem == true then
			list[#list + 1] = { label = Word("CONTEXT_ACTION_LABEL_BIND_TO_GAMEPAD_ACTION_BAR", TEXT.padBind),
				onClick = function()
					Pad.BindItem(id, link)
				end }
		end
		list[#list + 1] = { label = Word("CONTEXT_ACTION_LABEL_DESTROY_ITEM", TEXT.padDestroy), onClick = function()
			Destroy(bag, slot, id, link)
		end }
		local count = Num(info.stackCount) or 1
		if count > 1 and not info.isLocked then
			list[#list + 1] = { label = Word("CONTEXT_ACTION_LABEL_SPLIT_ITEM_STACK", TEXT.padSplit), onClick = function()
				SplitAsk(bag, slot, id, link, count)
			end }
		end
		return list, link
	end

	function M.PadMore(c)
		local list, link = MoreEntries(c)
		if not list or #list == 0 or InCombatLockdown() then
			return
		end
		MelloUI:Confirm({ text = link, choices = list })
	end

	-- the strip of prompts under the window (made at the first time the pad holds it): A, X (by the slot), Y, B
	local function PadStripMake()
		if win.strip then
			return win.strip
		end
		local Pad, f = MelloUI.Gamepad, win.frame
		local strip = CreateFrame("Frame", nil, f)
		strip:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -4)
		strip:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -4)
		strip:SetHeight(24)
		strip:EnableMouse(false)
		W.Solid(strip, "BACKGROUND", "innerPanel", 0.9):SetAllPoints(strip)
		strip.items = {}
		for i, key in ipairs({ "PAD1", "PAD3", "PAD4", "PAD2" }) do
			local coin = Pad.Coin()
			coin:SetParent(strip)
			coin:SetFrameLevel(strip:GetFrameLevel() + 2)
			local words = W.Text(strip, "GameFontHighlight", "", "text")
			words:SetPoint("LEFT", coin, "RIGHT", 4, 0)
			strip.items[i] = { coin = coin, words = words, key = key }
		end
		strip:Hide()
		win.strip = strip
		return strip
	end

	-- the strip shown while the pad holds this window, its X by the focused slot (laid left to right, a hidden one skipped)
	local function PadStrip(c)
		local Pad, f = MelloUI.Gamepad, win.frame
		local on = f ~= nil and Pad ~= nil and Pad.Holder ~= nil and Pad.Holder() == f
		if not on then
			if win.strip then
				win.strip:Hide()
			end
			return
		end
		local strip = PadStripMake()
		c = c or Pad.Current()
		local word = PadWord(c)
		local more = MoreEntries(c) and TEXT.padMore or nil
		local texts = { TEXT.padSelect, word, more, TEXT.padClose }
		local prev, tall = nil, 24
		for i, item in ipairs(strip.items) do
			local text = texts[i]
			item.coin:ClearAllPoints()
			if text then
				if prev then
					item.coin:SetPoint("LEFT", prev, "RIGHT", 14, 0)
				else
					item.coin:SetPoint("LEFT", strip, "LEFT", 8, 0)
				end
				Pad.SetCoin(item.coin, item.key)
				item.words:SetText(text)
				item.coin:Show()
				item.words:Show()
				prev = item.words
				tall = math.max(tall, (Num(item.coin:GetHeight()) or 0) * (Num(item.coin:GetScale()) or 1) + 4)
			else
				item.coin:Hide()
				item.words:Hide()
			end
		end
		strip:SetHeight(tall)
		strip:Show()
	end
	M.PadStrip = PadStrip

	MelloUI:On("gamepad:nav", function()
		PadStrip()
	end, "Bag window: the pad's prompts (the pad taken or given back)")
	MelloUI:On("gamepad:focus", function(c)
		PadStrip(c)
	end, "Bag window: the pad's prompts (the focus moved)")
end

local function Build()
	local f = CreateFrame("Frame", "MelloUIBagWindow", UIParent)
	f:SetFrameStrata("MEDIUM")
	f:SetToplevel(true)
	f:SetSize(G.WIDTH, G.TOP + G.SLOT + G.FOOT)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:Hide()
	-- (its own scripts before the shell's hooks: SetScript drops hooks)
	Perf.SetScript(f, "OnShow", Shown)
	Perf.SetScript(f, "OnHide", Hidden)
	win.frame = f
	-- the game's own backpack corner (the user, 2026-10-10: the game windows' top-left portrait and its border stay
	-- the game's; "you did not make that change on the backpack"): the shell's ring.game -- the game's corner art,
	-- the backpack icon round at the game's portrait size and place, with the painted look; the modern shell (onelook
	-- stage B: the strip of a window without a side column; the user's pick, 2026-10-15, twice: "the modern frame")
	-- wears the backpack's portrait in its rim, the strip's ends on the search row's (G.SIDE: the row's field from the
	-- rim's left edge, the sort's right edge under the close's; FitSearch)
	win.shell = Kit:OwnWindow(f, {
		area = AREA, plate = "rail",
		-- (the backpack's portrait: 0.25.0 the backpack of MelloUI's icon set, the game's 1x button art until then)
		ring = { at = "tl", texture = W.IconPath("bag_backpack"), game = true, bag = 0 },
		title = W.Tr(TEXT.title), close = true, escape = true, fit = true, background = WindowBackground,
		mover = { key = "MelloUIBagWindow", label = W.Tr(TEXT.title), page = "Windows", default = M.Home,
			plainDrag = "always" },
		inset = G.SIDE,
		cover = M.Look.d ~= nil,   -- (2.1.116: the book's backpack dresses it in Oldschool's look: M.Look)
	})
	if M.Look.d then
		win.shell:Cover(true, M.Look.d.GRAB)
	end
	MelloUI:On("setting", BackgroundChanged, "Bag window background")
	-- (2.1.49) in the Gamepad UI the window reads the pad itself while it holds it: The pad, above (after the shell:
	-- Kit:OwnWindow registers the window with MelloUI.Gamepad first)
	local Pad = MelloUI.Gamepad
	if Pad and Pad.Own then
		Pad.Own(f, { keys = M.PAD_KEYS, press = M.PadPress, nav = f, direct = true })
	end
	-- the items, on the own windows' dark panel (user, 2026-10-04: "this part should have a darker background for
	-- clarity and less eye strain, that part should scale with the inventory size"; WINDOW-RULES 2e): W.Panel, the
	-- game's inset in its look, held round the items by its corners so it grows and shrinks with them
	local panel = W.Panel(f, { alpha = G.PANEL_ALPHA })
	local content = CreateFrame("Frame", nil, f)
	content:SetPoint("TOPLEFT", f, "TOPLEFT", G.SIDE, -G.TOP)
	content:SetWidth(G.CONTENT_W)
	content:SetHeight(G.SLOT)
	content:SetFrameLevel(panel:GetFrameLevel() + 1)
	panel:SetPoint("TOPLEFT", content, "TOPLEFT", -G.PANEL_PAD, G.PANEL_PAD)
	panel:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", G.PANEL_PAD, -G.PANEL_PAD)
	win.content, win.panel = content, panel
	BAGS.content = content
	-- the search row: the game's own bag search (its text kept with the
	-- game's other search boxes; what does not match is dimmed)
	local sort = CreateFrame("Button", nil, f)
	sort:SetSize(28, G.ROW_H)
	-- (0.25.0, the user's Batch 11) the broom button of MelloUI's icon set, round at the row's height (the game's
	-- sort atlases until then); pressed a shade darker, the round light over it
	local side = math.min(28, G.ROW_H)
	for i, set in ipairs({ sort.SetNormalTexture, sort.SetPushedTexture }) do
		set(sort, W.IconPath("btn_sort"))
		local t = i == 1 and sort:GetNormalTexture() or sort:GetPushedTexture()
		t:ClearAllPoints()
		t:SetPoint("CENTER")
		t:SetSize(side, side)
		MelloUI.Icons.Set(t, "btn_sort", side)   -- (2026-10-21: the copy for its size)
		if i == 2 then
			t:SetVertexColor(0.8, 0.8, 0.8)
		end
	end
	W.HoverLight(sort, "round", sort:GetNormalTexture())
	sort:SetPoint("TOPRIGHT", f, "TOPRIGHT", -G.SIDE, G.ROW_Y)
	Perf.SetScript(sort, "OnClick", SortClick)
	Perf.SetScript(sort, "OnEnter", SortEnter)
	Perf.SetScript(sort, "OnLeave", W.TipLeave)
	win.sort = sort
	local search = CreateFrame("EditBox", nil, f, "BagSearchBoxTemplate")
	search:SetHeight(G.ROW_H)
	W.FlatSearch(search)   -- (the Configurator's search box, as every own window's)
	win.search = search
	win.shell:Kit(function(K)
		if sort:GetNormalTexture() then
			win.shell:Replace(sort:GetNormalTexture(), { as = "bags-button-autosort-up", button = sort, noFade = true })
		end
	end)
	-- the Discard button (its own module's: the same button as on the game's bag window)
	local discard = MelloUI:GetModule("Discard")
	if discard and discard.KindWindowButton then
		win.discard = discard:KindWindowButton(f)
		if win.discard then
			win.discard:SetPoint("RIGHT", sort, "LEFT", -2, 0)
		end
	end
	-- the Settings button (user, 2026-10-04: "a button in the backpack like a shortcut to that window"; pick A of
	-- bag_view_sketch/bag_settings_looks.jpg): Discard's button with the game's options gear, the settings opened on
	-- Windows > Bags; 0.19.9 (the user, 2026-10-09: "why arent the cogwheel ... changed"): the NewUI2 cog plate, which
	-- draws its own cog (onelook stage E: no game gear)
	local settings = W.PlateButton(f, 28, G.ROW_H, 16, AREA, SETTINGS_SCRIPTS, "cog")
	win.settings = settings
	-- the money
	local money = CreateFrame("Frame", "MelloUIBagWindowMoney", f, "SmallMoneyFrameTemplate")
	Perf.HookScript(money, "OnEvent", Move.MoneyEvent)   -- (0.22.1, Rolling Money: after the template's own update)
	money:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -G.SIDE + 4, 12)
	win.money = money
	-- the headings (a trade good type's with its first show)
	for _, kind in ipairs(KINDS) do
		Heading(kind.key, kind.name)
	end
	win.sell = W.Button(content, TEXT.sell, 74, win.shell, { height = 17, onClick = SellClick })
	win.sell:SetFrameLevel(S.headings.junk:GetFrameLevel() + 2)
	win.sell:Hide()
	M.MakeTabs(f)   -- (0.22.0) the Backpack and Reagent Bag side tabs
	W.Dress(f, win.shell)
	-- (2.1.37) the size grip: wider or narrower, the columns (W.SizeGrip's drag; Columns: Grid's setting)
	win.grip = W.SizeGrip(f, { corner = "auto", x = 2, y = 2, level = 30, tip = TEXT.grip, body = TEXT.gripBody,
		size = { pin = Cols.Pin, start = Cols.Start, drag = Cols.Drag, reset = Cols.Reset } })
	-- the look switched: the slots dressed as the game's bag slots, or left in the game's look; the money's ink with
	-- the page (the Window Background is the kit look's)
	win.shell:OnKit(function(_, on)
		M.Look.Sync()   -- (2.1.116: the book's backpack on or off with Oldschool's look)
		if on then
			S = BAGS
			S.undressed = #S.made
			Dress()
		end
		M.TabLook(on)   -- (1.0: the side tabs' own look, or the kit's)
		InkMoney()
		-- (the insets follow the look: laid out again)
		if win.content and win.frame:IsShown() then
			M:Layout()
		end
	end)
	M.Look.Sync()   -- (the look the shell was made in)
	return f
end

-- the window's place: the game's bags' own corner (bottom right, over the action bars)
function M.Home(frame)
	frame:ClearAllPoints()
	frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -60, 120)
end

function M:Open()
	local f = win.frame or Build()
	if f:IsShown() then
		self:Layout()
		return
	end
	f:Show()
end

-- (2.1.25; MelloCro/MelloUI#1, Nixxen's reports of 2026-11-08: every batch of bag buttons made in combat came out
-- TAINTED and every batch made out of combat clean, and the blocked clicks -- "MelloUI took an action reserved for the
-- Blizzard UI", UseContainerItem from the game's own OnClick -- hit those buttons, in a fight and long after it) a
-- button for every slot of every held bag (the Reagent Bag's too), made out of combat: at the window's first show, and
-- as a fight starts (PLAYER_REGEN_DISABLED comes before the lockdown) while none was made yet, so a first open in a
-- fight finds them all; topped up after a fight. In a fight none is made (SlotButton): a slot without one waits for its
-- end. Cheap once made: a slot that has its button is passed by
function M.MakePool()
	if InCombatLockdown() or not M.isEnabled then
		return
	end
	if not win.frame then
		Build()
	end
	local was = S
	S = BAGS
	local get = C_Container and C_Container.GetContainerNumSlots
	for _, bag in ipairs(HeldBags(true)) do
		local ok, n = false, nil
		if get then
			ok, n = pcall(get, bag)
		end
		for slot = 1, (ok and Num(n)) or 0 do
			SlotButton(bag, slot)
		end
	end
	S = was
	M.pooled = true
end

--------------------------------------------------------------------------------
-- Events: only while the window shows
--------------------------------------------------------------------------------

local events = nil
local LAYOUT_EVENTS = { "BAG_UPDATE_DELAYED", "BAG_NEW_ITEMS_UPDATED", "QUEST_ACCEPTED", "UNIT_QUEST_LOG_CHANGED",
	"MERCHANT_SHOW", "MERCHANT_CLOSED", "GET_ITEM_INFO_RECEIVED", "CURSOR_CHANGED",
	"PLAYERBANKSLOTS_CHANGED", "BANK_TABS_CHANGED" }   -- (0.21.1: the bank's; registered only where the client has them)
local MARK_EVENTS = { "ITEM_LOCK_CHANGED", "BAG_UPDATE_COOLDOWN", "INVENTORY_SEARCH_UPDATE" }
local FOOT_EVENTS = { "CURRENCY_DISPLAY_UPDATE" }   -- (2.1.100: the currencies at the foot)

local relay = false
function LayoutSoon()
	if relay then
		return
	end
	relay = true
	C_Timer.After(0, function()
		relay = false
		LayAll()
	end)
end

local OnEvent = Shared("OnEvent of the bag window", function(_, event, arg1)
	if event == "PLAYER_LOGOUT" then
		-- (2.1.116) the game's Combined Bags as the next load wants it (SetCombined: never in a session)
		M.SetCombined(M.isEnabled and not M.Aside())
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- (2.1.25, MelloCro/MelloUI#1) a fight starting, the lockdown not yet on: every slot's button made now if the
		-- window never was, so none is made in the fight
		if not M.pooled then
			M.MakePool()
		end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if M.pending then
			M.pending = nil
			M:Apply()
		end
		-- (2.1.25) the fight over: the buttons topped up, a slot that waited for one laid now
		if M.pooled or M.waiting then
			M.MakePool()
		end
		if M.waiting then
			M.waiting = nil
			LayAll()
		end
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		if S.junkWorth == nil then
			LayoutSoon()
		end
	elseif event == "UNIT_QUEST_LOG_CHANGED" then
		if arg1 == "player" then
			LayoutSoon()
		end
	elseif event == "CURSOR_CHANGED" then
		-- (0.20.4) an item picked up or put down: the + slots shown or gone (0.21.1: in the bags or the bank)
		local held = CursorItem() ~= nil
		if (win.frame and win.frame:IsShown() and held ~= (BAGS.holding or false))
			or (BankShown() and held ~= (BANK.holding or false)) then
			LayoutSoon()
		end
	elseif event == "ITEM_LOCK_CHANGED" or event == "BAG_UPDATE_COOLDOWN" or event == "INVENTORY_SEARCH_UPDATE" then
		Refresh()
	elseif event == "CURRENCY_DISPLAY_UPDATE" then
		if win.frame and win.frame:IsShown() then
			M.Currencies.Foot()
		end
	else
		LayoutSoon()
	end
end, "event")

-- (0.21.1) while the bag window or the bank by kind shows (`on` ignored: both asked)
function Listen()
	if not events then
		events = CreateFrame("Frame")
		Perf.SetScript(events, "OnEvent", OnEvent)
	end
	local on = (win.frame and win.frame:IsShown()) or BankShown()
	for _, list in ipairs({ LAYOUT_EVENTS, MARK_EVENTS, FOOT_EVENTS }) do
		for _, ev in ipairs(list) do
			if on then
				pcall(events.RegisterEvent, events, ev)
			else
				pcall(events.UnregisterEvent, events, ev)
			end
		end
	end
end

-- on or off as the module is (a change in combat waits for the combat's end)
function M:Apply()
	if not events then
		events = CreateFrame("Frame")
		Perf.SetScript(events, "OnEvent", OnEvent)
	end
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:RegisterEvent("PLAYER_REGEN_DISABLED")   -- (2.1.25: the buttons made before a fight's lockdown)
	events:RegisterEvent("PLAYER_LOGOUT")   -- (2.1.116: the game's Combined Bags set there, SetCombined)
	if self.isEnabled and not M.Aside() then
		Hook()
		Capture()
	else
		Release()
	end
	M.BankSwitched()
end

--------------------------------------------------------------------------------
-- The bank by kind (0.21.1; the user, 2026-10-13: "modification to bank aswell", then the kinds "inside the bank
-- window"): the bank window stays the game's -- the banker, a right-click deposit from the bags (its bank type), a
-- tab bought, its close, the Bank Kit's dress -- and its item grid is taken by the kinds: as the game lays its grid
-- (post-hooks) its own item buttons are hidden and the BANK view lays the kinds where they stood, by the bags' engine
-- (the game's ContainerFrameItemButtonTemplate on the bank tabs' containers, as the bags'), the window as tall as they
-- need. A bank type's side tab stays only where the game shows more than one bank type (an account bank: none on
-- Forever, the user's /bankdump of 2026-10-13), the first page's; the other pages' go (the kinds show every page).
--------------------------------------------------------------------------------

local BANK_X, BANK_Y = 40, -60   -- the kinds' top left in the bank panel (the game's first slot: 47, -63)
local BANK_FOOT = 118            -- the window under its grid (the game's: 460 for six rows of 47 from -63)
local BANK_MIN = 460             -- the game's own height for its smallest grid

local function BankOn()
	return M.isEnabled and M.db and M.db.bank ~= false and not M.Aside() and true or false
end

local function BankParts()
	local bf = rawget(_G, "BankFrame")
	return bf, bf and bf.BankPanel
end

function BankShown()
	local c = BANK.content
	return BankOn() and c ~= nil and c:IsVisible() and true or false
end

-- the game's own grid hidden (shown again: `back`), its pages' tabs but each bank type's first while it shows two
local function GameGrid(back)
	local bf, panel = BankParts()
	local pool = panel and panel.itemButtonPool
	if pool and pool.EnumerateActive then
		for b in pool:EnumerateActive() do
			if back then
				b:Show()
			else
				b:Hide()
			end
		end
	end
	local tabs = bf and bf.bankPageTabPool
	if tabs and tabs.EnumerateActive then
		local types, n = {}, 0
		for t in tabs:EnumerateActive() do
			if t.bankType ~= nil and not types[t.bankType] then
				types[t.bankType] = true
				n = n + 1
			end
		end
		for t in tabs:EnumerateActive() do
			t:SetShown(back or (n > 1 and t.pageNumber == 1))
		end
	end
end

-- the bank laid by kind: the game's grid hidden, the kinds where it stood, the window as tall as they need
function M:BankLayout()
	local bf, panel = BankParts()
	if not (BankOn() and panel and bf:IsShown()) then
		return
	end
	if not BANK.content then
		local c = MelloUI.Safe.CreateFrame("Frame", nil, panel)
		c:SetPoint("TOPLEFT", panel, "TOPLEFT", BANK_X, BANK_Y)
		c:SetFrameLevel(panel:GetFrameLevel() + 5)
		BANK.content = c
	end
	BANK.content:Show()
	GameGrid(false)
	S = BANK
	Grid()
	M.Look.Heights(false)   -- (2.1.116: the bank keeps the window's own heights, the book's backpack the bags')
	local w = (Num(panel:GetWidth()) or 480) - 2 * BANK_X
	G.COLS = math.max(4, math.floor((w + G.GAP) / G.PITCH))
	G.CONTENT_W = G.COLS * G.PITCH - G.GAP
	local height = LayKinds()
	S = BAGS
	Grid()   -- (the bags' grid back)
	M.Look.Heights(M.Look.on)
	local h = math.max(BANK_MIN, -BANK_Y + height + BANK_FOOT)
	if math.abs((Num(bf:GetHeight()) or 0) - h) > 0.5 then
		MelloUI.Perf.WriteBack("bank by kind: the bank window's height")
		bf:SetHeight(h)
		panel:SetHeight(h)
	end
	Listen()
end

-- the game laid its grid or its pages' tabs: ours again (while on)
local BankGrid = Shared("the bank grid's post-hook (the bank by kind)", function()
	if BankOn() then
		M:BankLayout()
	end
end, "hook")
local BankTabs = Shared("the bank page tabs' post-hook (the bank by kind)", function()
	if BankShown() then
		GameGrid(false)
	end
end, "hook")
local BankClosed = Shared("OnHide on the game's bank window (the bank by kind)", function()
	if BANK.content then
		BANK.content:Hide()
	end
	Listen()
end, "script")

local bankHooked = false
local function HookBank()
	local bf, panel = BankParts()
	if bankHooked or not (panel and type(panel.GenerateItemSlotsForSelectedTab) == "function") then
		return
	end
	bankHooked = true
	hooksecurefunc(panel, "GenerateItemSlotsForSelectedTab", BankGrid)
	if type(bf.RefreshPageTabs) == "function" then
		hooksecurefunc(bf, "RefreshPageTabs", BankTabs)
	end
	Perf.HookScript(bf, "OnHide", BankClosed)
end

-- Bank by Kind switched (or the module): on, the kinds at once if the bank shows; off, the game's grid back (its
-- height the game's again at its next lay)
function M.BankSwitched()
	if BankOn() then
		HookBank()
		local bf = BankParts()
		if bf and bf:IsShown() then
			M:BankLayout()
		end
	elseif BANK.content and BANK.content:IsShown() then
		BANK.content:Hide()
		GameGrid(true)
		Listen()
	end
end
M.LayAll, M.BANK = LayAll, BANK   -- (the headings' clicks; the tests)

-- (the bag slots' dock and others ask whether the window shows)
-- (fr-18) the backpack's button on the screen: MelloUI's own while its bag bar stands in (MelloUI.OwnBars), else the
-- game's
function ns.BackpackButton()
	local OB = MelloUI.OwnBars
	return OB and OB.G("MainMenuBarBackpackButton") or rawget(_G, "MainMenuBarBackpackButton")
end

function ns.BagWindowShown()
	local f = win.frame
	return (M.isEnabled and captured and f and f:IsShown()) and f or nil
end

--------------------------------------------------------------------------------
-- Kinds on Windows > Bags (0.20.4, the user's pick A of bag_kinds_sketch: W.OrderList): the order, its lines and
-- groups, a tick each; every change saved as the module's kindOrder / kindOff (the bus's 'setting': laid out again)
--------------------------------------------------------------------------------

-- the order as it stands, a copy to change and save
local function OrderCopy()
	local out = {}
	for i, v in ipairs(ReadOrder()) do
		out[i] = v
	end
	return out
end

local function SaveOrder(list)
	MelloUI:NotifySettingChanged(M.name, "kindOrder", list)
end

-- (0.21.1) a kind's note on its row: your own, split by type (else the game's kind's own note)
local function KindNote(v)
	local note = IsOwn(v) and W.Tr(TEXT.ownNote) or (KIND[v] and W.Tr(KIND[v].note)) or nil
	if Split(v) and v ~= "recent" and v ~= "empty" then
		note = note and (note .. ", " .. W.Tr(TEXT.splitNote)) or W.Tr(TEXT.splitNote)
	end
	return note
end

local function KindRows()
	local rows, inGroup = {}, false
	local off = M.db and type(M.db.kindOff) == "table" and M.db.kindOff or nil
	for i, v in ipairs(ReadOrder()) do
		if v == "-" then
			inGroup = false
			rows[i] = { kind = "line", removable = true }
		elseif IsGroup(v) then
			inGroup = true
			rows[i] = { kind = "group", label = W.Tr(v:sub(7)), removable = true, renamable = true }
		else
			local k = KIND[v]
			local ticked = nil
			if not (k and k.always) then
				ticked = not (off and off[v])
			end
			rows[i] = { kind = "item", id = v, label = KindName(v), note = KindNote(v), indent = inGroup and 1 or 0,
				ticked = ticked, renamable = true, settings = true }
		end
	end
	return rows
end

-- a group moves with its kinds
local function KindBlock(i)
	local o = ReadOrder()
	if not IsGroup(o[i]) then
		return 1
	end
	local n = 1
	for j = i + 1, #o do
		if o[j] == "-" or IsGroup(o[j]) then
			break
		end
		n = n + 1
	end
	return n
end

local function KindMove(from, count, to)
	local o = OrderCopy()
	local moved = {}
	for j = 1, count do
		moved[j] = table.remove(o, from)
	end
	if to > from then
		to = to - count
	end
	for j = count, 1, -1 do
		table.insert(o, to, moved[j])
	end
	SaveOrder(o)
end

local function KindTick(i, on)
	local v = ReadOrder()[i]
	if not (KnownKind(v) and not (KIND[v] and KIND[v].always)) then
		return
	end
	local off = {}
	for k, flag in pairs(type(M.db.kindOff) == "table" and M.db.kindOff or {}) do
		off[k] = flag
	end
	off[v] = (not on) or nil
	MelloUI:NotifySettingChanged(M.name, "kindOff", off)
end

local function KindRemove(i)
	local o = OrderCopy()
	if o[i] == "-" or IsGroup(o[i]) then
		table.remove(o, i)
		SaveOrder(o)
	end
end

-- (0.21.1) a kind's settings saved: a copy of the table changed, handed to the settings bus (laid out again)
local function Copy(t)
	local out = {}
	for k, v in pairs(type(t) == "table" and t or ALL_ON) do
		out[k] = v
	end
	return out
end

local function Save(key, value)
	if type(value) == "table" and next(value) == nil then
		value = nil   -- (an emptied table: none kept)
	end
	MelloUI:NotifySettingChanged(M.name, key, value)
end

-- an own kind's field (or two) set
local function SetOwn(key, field, value, field2, value2)
	local own = Copy(M.db.ownKinds)
	local e = Copy(own[key])
	e[field] = value
	if field2 then
		e[field2] = value2
	end
	own[key] = e
	Save("ownKinds", own)
end

-- a kind renamed: an own kind's name; a game kind's own name (its game name again: none kept)
local function SetName(key, text)
	text = type(text) == "string" and text:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if text == "" then
		return
	elseif IsOwn(key) then
		SetOwn(key, "name", text)
		return
	end
	local names = Copy(M.db.kindNames)
	names[key] = (KIND[key] and text ~= KIND[key].name) and text or nil
	Save("kindNames", names)
end

local function SetSplit(key, on)
	local t = Copy(M.db.kindSplit)
	t[key] = on and true or nil
	Save("kindSplit", t)
end

-- the items dropped on a kind: how many, forgotten
local function PlacedOn(key)
	local n = 0
	for _, v in pairs(type(M.db.placed) == "table" and M.db.placed or ALL_ON) do
		if v == key then
			n = n + 1
		end
	end
	return n
end

local function Forget(key)
	local placed = Copy(M.db.placed)
	for id, v in pairs(placed) do
		if v == key then
			placed[id] = nil
		end
	end
	Save("placed", placed)
end

local kindList   -- the Kinds list (W.OrderList), once built

local function RefreshKinds()
	if kindList then
		kindList:Refresh()
	end
end

-- an own kind removed (asked first): its entry, its place, its tick, split and fold, the items dropped on it
local function RemoveKind(key)
	MelloUI:Confirm({
		text = F(TEXT.removeAsk, KindName(key)),
		accept = TEXT.removeAccept,
		onAccept = function()
			local own = Copy(M.db.ownKinds)
			own[key] = nil
			local o = {}
			for _, v in ipairs(ReadOrder()) do
				if v ~= key then
					o[#o + 1] = v
				end
			end
			for _, t in ipairs({ "kindOff", "kindSplit", "folded" }) do
				if type(M.db[t]) == "table" and M.db[t][key] ~= nil then
					local c = Copy(M.db[t])
					c[key] = nil
					Save(t, c)
				end
			end
			Forget(key)
			Save("ownKinds", own)
			SaveOrder(o)
			if kindList then
				kindList:Open(nil)
			end
		end,
	})
end

-- a new own kind on top of the list, its settings open
local function AddKind()
	local n = (Num(M.db.ownN) or 0) + 1
	M.db.ownN = n
	local key = "own:" .. n
	local own = Copy(M.db.ownKinds)
	own[key] = { name = TEXT.newKind }
	Save("ownKinds", own)
	local o = OrderCopy()
	table.insert(o, 1, key)
	SaveOrder(o)
	if kindList then
		kindList:Open(key)
	end
	return key
end
M.AddKind, M.SetName, M.SetSplit, M.SetOwn = AddKind, SetName, SetSplit, SetOwn   -- (the tests)

local function KindRename(i, text)
	local o = OrderCopy()
	if IsGroup(o[i]) then
		o[i] = "group:" .. text
		SaveOrder(o)
	elseif KnownKind(o[i]) then
		SetName(o[i], text)
	end
end

-- (0.21.1, the user's pick 2A of bag_own_kinds_sketch) a kind's settings, opened under its row: its name; Split By
-- Type; an own kind's rule (an item type and subtype, a word in the name, a quality: all set must hold) -- since
-- 2.1.26 its rules, Add Rule and Remove Rule (an item matching any one rule); the items dropped on it, forgotten; an
-- own kind removed. The controls made once on the list's holder (a rule's as the kind first needs it), filled for the
-- kind open
local D = { LABEL_X = 12, FIELD_X = 150, ROW = 32, FIELD_W = 220, MAX_RULES = 8,   -- (one table: the file's locals)
	FIELDS = { "class", "subclass", "nameHas", "quality" } }
D.CLASSES = { 0, 1, 2, 4, 3, 5, 6, 7, 9, 11, 12, 13, 15 }   -- the item types an own kind may take (Enum.ItemClass)
D.subValues = {}   -- [classID] = its subtypes' values, read on first need

-- the item types / one type's subtypes / the qualities, as dropdown values (read from the client on first need)
function D.Types()
	if not D.types then
		local C = C_Item
		D.types = { { value = -1, label = TEXT.any } }
		for _, id in ipairs(D.CLASSES) do
			local name = C and C.GetItemClassInfo and C.GetItemClassInfo(id)
			name = type(name) == "string" and name ~= "" and name or (KIND[CLASS_KIND[id]] and KIND[CLASS_KIND[id]].name)
			if name then
				D.types[#D.types + 1] = { value = id, label = name }
			end
		end
	end
	return D.types
end

function D.Subtypes(classID)
	classID = Num(classID)
	if not classID then
		return { { value = -1, label = TEXT.any } }
	end
	local list = D.subValues[classID]
	if not list then
		list = { { value = -1, label = TEXT.any } }
		local C = C_Item
		for sub = 0, 30 do
			local name = C and C.GetItemSubClassInfo and C.GetItemSubClassInfo(classID, sub)
			if type(name) == "string" and name ~= "" then
				list[#list + 1] = { value = sub, label = name }
			end
		end
		D.subValues[classID] = list
	end
	return list
end

function D.Qualities()
	if not D.qualities then
		local names = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }
		D.qualities = { { value = -1, label = TEXT.any } }
		for q = 0, 5 do
			local name = rawget(_G, "ITEM_QUALITY" .. q .. "_DESC")
			names[q] = type(name) == "string" and name ~= "" and name or names[q]
			D.qualities[#D.qualities + 1] = { value = q, label = names[q] }
		end
		for q = 2, 4 do
			D.qualities[#D.qualities + 1] = { value = 10 + q, label = F(TEXT.orBetter, W.Tr(names[q])) }
		end
	end
	return D.qualities
end

-- an edit box of the settings (a name, a word): saved on Enter and as it loses focus, Escape puts it back
D.BoxSave = Shared("OnEnterPressed / OnEditFocusLost in a bag kind's settings box", function(box)
	local key = box.holder.key
	if box.saving or not key then
		return
	end
	box.saving = true
	local text = box:GetText()
	if box.field == "name" then
		SetName(key, text)
	elseif Own(key) then
		text = type(text) == "string" and text:gsub("^%s+", ""):gsub("%s+$", "") or ""
		D.SetRule(key, box.rule or 1, "nameHas", text ~= "" and text or nil)
	end
	box:ClearFocus()
	box.saving = false
	RefreshKinds()
end, "script")
D.BoxEscape = Shared("OnEscapePressed in a bag kind's settings box", function(box)
	box.saving = true
	box:ClearFocus()
	box.saving = false
	RefreshKinds()
end, "script")

function D.Box(holder, field)
	local box = CreateFrame("EditBox", nil, holder)
	box:SetAutoFocus(false)
	box:SetSize(D.FIELD_W, 22)
	box:SetFontObject("MelloUIFont_GameFontHighlight")
	box:SetTextInsets(6, 6, 0, 0)
	box:SetMaxLetters(32)
	box.field, box.holder = field, holder
	W.Field(box, nil, "field")   -- (2.1.116: the Book's field in Oldschool's look)
	Perf.SetScript(box, "OnEnterPressed", D.BoxSave)
	Perf.SetScript(box, "OnEditFocusLost", D.BoxSave)
	Perf.SetScript(box, "OnEscapePressed", D.BoxEscape)
	return box
end

function D.Label(holder, text, font, key)
	return W.Text(holder, font or "GameFontHighlight", text, key or "text")
end

-- an own kind's rule `i` (1, the first: the kind's own fields; the others its `more`), its field read (nil: not set)
function D.RuleOf(key, i)
	local o = Own(key)
	if not o or (i or 1) == 1 then
		return o
	end
	local r = type(o.more) == "table" and o.more[i - 1] or nil
	return type(r) == "table" and r or nil
end

function D.Rule(key, field, i)
	local r = D.RuleOf(key, i)
	return r and Num(r[field]) or nil
end

-- how many rules an own kind holds (at least its first)
function D.Count(key)
	local o = Own(key)
	return 1 + (o and type(o.more) == "table" and #o.more or 0)
end

-- a rule's field (or two) set; a rule added (an empty one, under the others); a rule removed (the first: the second
-- takes its place in the kind's own fields)
function D.SetRule(key, i, field, value, field2, value2)
	if (i or 1) == 1 then
		return SetOwn(key, field, value, field2, value2)
	end
	local own = Copy(M.db.ownKinds)
	local e = Copy(own[key])
	local more = Copy(e.more)
	local r = Copy(more[i - 1])
	r[field] = value
	if field2 then
		r[field2] = value2
	end
	more[i - 1], e.more, own[key] = r, more, e
	Save("ownKinds", own)
end

function D.AddRule(key)
	local own = Copy(M.db.ownKinds)
	local e = Copy(own[key])
	local more = Copy(e.more)
	more[#more + 1] = {}
	e.more, own[key] = more, e
	Save("ownKinds", own)
end

function D.RemoveRule(key, i)
	local own = Copy(M.db.ownKinds)
	local e = Copy(own[key])
	local more = Copy(e.more)
	if i == 1 then
		local second = type(more[1]) == "table" and more[1] or ALL_ON
		for _, f in ipairs(D.FIELDS) do
			e[f] = second[f]
		end
		table.remove(more, 1)
	elseif more[i - 1] then
		table.remove(more, i - 1)
	end
	e.more = #more > 0 and more or nil
	own[key] = e
	Save("ownKinds", own)
end
M.AddRule, M.RemoveRule, M.SetRule = D.AddRule, D.RemoveRule, D.SetRule   -- (the tests)

-- one rule's controls, made as the kind first needs them (the first's also c.type, c.sub, c.has, c.quality): its
-- heading and Remove Rule (while the kind holds several), its item type, subtype, word in the name, quality
function D.RuleSet(holder, c, i)
	local s = c.rules[i]
	if s then
		return s
	end
	s = {}
	s.head = D.Label(holder, F(TEXT.rule, i), "GameFontNormal", "selectedTrim")
	s.drop = W.Button(holder, TEXT.removeRule, 110, nil, { height = 20, onClick = function()
		MelloUI:PlayUISound("check_off")
		D.RemoveRule(holder.key, i)
		RefreshKinds()
	end })
	s.typeLabel = D.Label(holder, TEXT.itemType)
	s.type = W.Dropdown(holder, D.FIELD_W, function()
		return D.Rule(holder.key, "class", i) or -1
	end, function(v)
		v = Num(v)
		D.SetRule(holder.key, i, "class", (v and v >= 0) and v or nil, "subclass", nil)
		RefreshKinds()
	end, D.Types())
	s.subLabel = D.Label(holder, TEXT.subtype)
	s.sub = W.Dropdown(holder, D.FIELD_W, function()
		return D.Rule(holder.key, "subclass", i) or -1
	end, function(v)
		v = Num(v)
		D.SetRule(holder.key, i, "subclass", (v and v >= 0) and v or nil)
		RefreshKinds()
	end, D.Subtypes(nil))
	s.hasLabel = D.Label(holder, TEXT.nameHas)
	s.has = D.Box(holder, "nameHas")
	s.has.rule = i
	s.qualityLabel = D.Label(holder, TEXT.quality)
	s.quality = W.Dropdown(holder, 160, function()
		return D.Rule(holder.key, "quality", i) or -1
	end, function(v)
		v = Num(v)
		D.SetRule(holder.key, i, "quality", (v and v >= 0) and v or nil)
		RefreshKinds()
	end, D.Qualities())
	s.parts = { s.head, s.drop, s.typeLabel, s.type, s.subLabel, s.sub, s.hasLabel, s.has, s.qualityLabel, s.quality }
	c.rules[i] = s
	if i == 1 then
		c.type, c.sub, c.has, c.quality = s.type, s.sub, s.has, s.quality
	end
	return s
end

function D.Make(holder)
	local c = {}
	local fill = W.Solid(holder, "BACKGROUND", "mainWindow", 1)
	fill:SetAllPoints(holder)
	W.Edges(holder, "trim", "BORDER")
	c.nameLabel = D.Label(holder, TEXT.name)
	c.name = D.Box(holder, "name")
	c.split = W.Switch(holder, function()
		return Split(holder.key)
	end, function(on)
		SetSplit(holder.key, on)
		RefreshKinds()
	end)
	c.splitLabel = D.Label(holder, TEXT.split)
	c.splitTip = D.Label(holder, TEXT.splitTip, "GameFontHighlightSmall")
	c.takes = D.Label(holder, TEXT.takes, "GameFontNormal", "selectedTrim")
	c.takesTip = D.Label(holder, TEXT.takesTip, "GameFontHighlightSmall")
	c.rules = {}
	D.RuleSet(holder, c, 1)
	c.addRule = W.Button(holder, TEXT.addRule, 110, nil, { onClick = function()
		MelloUI:PlayUISound("check_on")
		D.AddRule(holder.key)
		RefreshKinds()
	end })
	c.dropped = D.Label(holder, "")
	c.forget = W.Button(holder, TEXT.forget, 110, nil, { onClick = function()
		MelloUI:PlayUISound("check_off")
		Forget(holder.key)
		RefreshKinds()
	end })
	c.remove = W.Button(holder, TEXT.remove, 110, nil, { onClick = function()
		RemoveKind(holder.key)
	end })
	return c
end

-- a control on its row of the settings (the label at the left, the field at FIELD_X), y px below the top
local function At(region, x, y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", region:GetParent(), "TOPLEFT", x, -y)
	region:Show()
end

-- what a kind's settings hold: the name, Split By Type (not Recent's, not Empty's), an own kind's rule (5 rows), the
-- items dropped on it (a kind that takes them) -- in rows of D.ROW
function D.Parts(key)
	local split = key ~= "recent" and key ~= "empty"
	local own = Own(key) ~= nil
	local drops = key ~= "recent" and key ~= "empty"
	return split, own, drops
end

function D.Rows(r)
	local split, own, drops = D.Parts(r.id)
	local px = 12 + D.ROW * (1 + (split and 1 or 0) + (drops and 1 or 0))
	if own then
		-- Takes, each rule's four rows (and its heading while several), Add Rule
		local n = D.Count(r.id)
		px = px + D.ROW + n * 4 * D.ROW + (n > 1 and n * (D.ROW - 6) or 0) + D.ROW
	end
	return math.ceil((px + 6) / 26)
end

function D.Fill(holder, r)
	local key = r.id
	local c = holder.kindParts
	if not c then
		c = D.Make(holder)
		holder.kindParts = c
	end
	holder.key = key
	local split, own, drops = D.Parts(key)
	local y = 10
	At(c.nameLabel, D.LABEL_X, y + 4)
	At(c.name, D.FIELD_X, y)
	if not c.name:HasFocus() then
		c.name:SetText(KindName(key))
	end
	y = y + D.ROW
	c.split:SetShown(split)
	c.splitLabel:SetShown(split)
	c.splitTip:SetShown(split)
	if split then
		At(c.split, D.LABEL_X - 4, y - 3)
		c.split:Refresh()
		At(c.splitLabel, D.LABEL_X + 26, y + 4)
		At(c.splitTip, D.FIELD_X, y + 6)
		y = y + D.ROW
	end
	local nRules = own and D.Count(key) or 0
	for _, part in ipairs({ c.takes, c.takesTip, c.addRule, c.remove }) do
		part:SetShown(own)
	end
	for i, s in ipairs(c.rules) do
		if i > nRules then
			for _, part in ipairs(s.parts) do
				part:Hide()
			end
		end
	end
	if own then
		c.takesTip:SetText(W.Tr(nRules > 1 and TEXT.takesAny or TEXT.takesTip))
		At(c.takes, D.LABEL_X, y + 4)
		At(c.takesTip, D.LABEL_X + 60, y + 6)
		y = y + D.ROW - 6
		for i = 1, nRules do
			local s = D.RuleSet(holder, c, i)
			local several = nRules > 1
			s.head:SetShown(several)
			s.drop:SetShown(several)
			if several then
				y = y + 6
				At(s.head, D.LABEL_X, y + 4)
				At(s.drop, D.FIELD_X + D.FIELD_W - 110, y)
				y = y + D.ROW - 12
			end
			At(s.typeLabel, D.LABEL_X, y + 4)
			At(s.type, D.FIELD_X, y)
			s.type:Refresh()
			y = y + D.ROW
			At(s.subLabel, D.LABEL_X, y + 4)
			At(s.sub, D.FIELD_X, y)
			s.sub:SetValues(D.Subtypes(D.Rule(key, "class", i)))
			s.sub:Refresh()
			y = y + D.ROW
			At(s.hasLabel, D.LABEL_X, y + 4)
			At(s.has, D.FIELD_X, y)
			if not s.has:HasFocus() then
				local rule = D.RuleOf(key, i)
				s.has:SetText(rule and type(rule.nameHas) == "string" and rule.nameHas or "")
			end
			y = y + D.ROW
			At(s.qualityLabel, D.LABEL_X, y + 4)
			At(s.quality, D.FIELD_X, y)
			s.quality:Refresh()
			y = y + D.ROW
		end
		At(c.addRule, D.FIELD_X, y)
		c.addRule:SetEnabled(nRules < D.MAX_RULES)
		y = y + D.ROW + 6
	end
	c.dropped:SetShown(drops)
	c.forget:SetShown(drops)
	if drops then
		local n = PlacedOn(key)
		c.dropped:SetText(F(TEXT.dropped, n))
		At(c.dropped, D.LABEL_X, y + 5)
		At(c.forget, D.FIELD_X + 80, y)
		c.forget:SetEnabled(n > 0)
		if own then
			At(c.remove, D.FIELD_X + 200, y)
		end
	elseif own then
		At(c.remove, D.FIELD_X, y)
	end
end
M.KindDetail = D   -- (the tests)

local KIND_LIST = {
	title = TEXT.kindsTitle, help = TEXT.kindsHelp,
	rows = KindRows, block = KindBlock, move = KindMove, tick = KindTick, remove = KindRemove, rename = KindRename,
	detail = D.Fill, detailRows = D.Rows,
	buttons = {
		{ TEXT.addKind, AddKind },
		{ TEXT.addLine, function()
			local o = OrderCopy()
			table.insert(o, 1, "-")
			SaveOrder(o)
		end },
		{ TEXT.addGroup, function()
			local o = OrderCopy()
			table.insert(o, 1, "group:" .. TEXT.newGroup)
			SaveOrder(o)
		end },
		{ TEXT.resetOrder, function()
			MelloUI:NotifySettingChanged(M.name, "kindOrder", nil)
		end },
	},
}

local function RefreshKindList(canvas)
	if canvas.list then
		canvas.list:Refresh()
	end
end

-- (2.1.13) the room the list takes on its row before it is built, and its row with it after (a row added or gone, a
-- kind's settings opened or closed): the page's scroll follows
function M.KindRowHeight()
	return W.OrderListHeight(#KindRows()) + KINDS_PAD
end

function D.ListHeight(list, height)
	W.CanvasHeight(list.frame:GetParent(), height + KINDS_PAD)
end

function M.BuildKindList(canvas, width)
	local list = W.OrderList(canvas, math.min((Num(width) or 600) - 28, 560), KIND_LIST)
	list.frame:SetPoint("TOPLEFT", canvas, "TOPLEFT", 14, -6)
	list.onHeight = D.ListHeight
	D.ListHeight(list, list.height)
	canvas.list = list
	canvas.Refresh = RefreshKindList
	kindList = list
end

--------------------------------------------------------------------------------
-- Loot Flight (0.21.3; the user, 2026-10-13: "Yes to all" to BuildData/output/
-- animation_previews, 4. Loot into the bags, and "more impactfull animations
-- depending on the rarity of the item"): an item looted flies from where it
-- was picked up -- the pointer as it came (on the corpse, or on the loot
-- window's row) -- into its slot in this window (laid out first, in its
-- kind), or with the bags closed onto the bag button; the rarer the more
-- (MelloUI.FrameFX's loot look). A legendary flashes this window's border as
-- it lands and says its name (MelloUI:Announce). Only loot and a quest's
-- reward: from the loot window's or the reward window's opening (auto loot
-- too) to LINGER seconds after it closes -- never a purchase, the mail or a
-- craft. A quest turned in (Animations 6, "Turning in a quest") also sends
-- its money as COINS coins (FX.Loot's coin) from the pointer into this
-- window's money, which counts up as each lands (Fly.Coins; MoneyFrame_Update
-- on the window's own money frame, the real sum at the end), or with the bags
-- closed onto the bag button. The pushes (ITEM_PUSH: the bag and
-- the icon) are matched to their slots once the bags are updated (the game's
-- new-item mark first); up to MAX at once, STAGGER apart. Its events only
-- while the option is on; its records reused; the engine's layers made at
-- its first flight. Not under Reduce Motion (FX.Loot's own door)
--------------------------------------------------------------------------------

local Fly = { AFTER = 0.05, FALLBACK = 0.4, STAGGER = 0.08, LINGER = 1.5, MAX = 8, SPILL = 3, COINS = 6, COIN_GAP = 0.08,
	COIN_ICONS = { "Interface\\MoneyFrame\\UI-SilverIcon", "Interface\\MoneyFrame\\UI-CopperIcon" },
	coin = { sum = 0, from = 0, landed = 0 },
	open = false, closedAt = -100, n = 0, pushes = {}, queue = {}, q = 0, due = false, spill = {},
	taken = {} }

function Fly.On()
	return M.isEnabled and M.db ~= nil and M.db.lootFlight ~= false
end

-- the quality's tier (0 poor and common .. 4 legendary and up) and its colour ({ r, g, b, hex }): the loot flight's own
-- (2.1.61: MelloUI.FrameFX's, one copy for every item flight)
function Fly.Tier(quality)
	return MelloUI.FrameFX.LootTier(quality)
end

function Fly.Tint(quality)
	return MelloUI.FrameFX.LootTint(quality)
end

-- the pointer in UIParent's units (nil when it cannot be read)
function Fly.Pointer()
	local x, y = GetCursorPosition()
	x, y = Num(x), Num(y)
	local k = Num(UIParent:GetEffectiveScale())
	if not (x and y and k and k > 0) then
		return nil
	end
	return x / k, y / k
end

-- the slot an icon came into: one the game marks new first, else the first
-- holding it, not taken by another push of this pass (`used`)
function Fly.Find(icon, taken)
	local fb, fs, finfo
	for _, bag in ipairs(HeldBags(true)) do   -- (0.22.0: the Reagent Bag too)
		local okN, count = pcall(C_Container.GetContainerNumSlots, bag)
		for slot = 1, (okN and Num(count)) or 0 do
			if not taken[bag * 1000 + slot] then
				local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
				if ok and type(info) == "table" and Num(info.iconFileID) == icon then
					local okNew, new = pcall(C_NewItems.IsNewItem, bag, slot)
					if okNew and new == true then
						return bag, slot, info
					end
					if not fb then
						fb, fs, finfo = bag, slot, info
					end
				end
			end
		end
	end
	return fb, fs, finfo
end

-- the pushes of a loot matched to their slots and queued (reused records)
function Fly.Go()
	Fly.due = false
	if Fly.n == 0 or not Fly.On() then
		Fly.n = 0
		return
	end
	local taken = Fly.taken
	wipe(taken)
	for i = 1, Fly.n do
		local p = Fly.pushes[i]
		local bag, slot, info = Fly.Find(p.icon, taken)
		if bag and Fly.q < Fly.MAX then
			taken[bag * 1000 + slot] = true
			Fly.q = Fly.q + 1
			local r = Fly.queue[Fly.q] or {}
			Fly.queue[Fly.q] = r
			r.x, r.y, r.bag, r.slot, r.icon = p.x, p.y, bag, slot, p.icon
			r.quality = Num(info.quality) or 1
			local name = info.itemName
			if not (type(name) == "string" and not Secret(name)) and C_Item and C_Item.GetItemNameByID then
				local okName, n = pcall(C_Item.GetItemNameByID, Num(info.itemID))
				name = okName and type(n) == "string" and not Secret(n) and n or nil
			end
			r.name = type(name) == "string" and not Secret(name) and name or nil
		end
	end
	Fly.n = 0
	Fly.Next()
end

-- the next queued item away (then the one after it, STAGGER later)
function Fly.Next()
	if Fly.q == 0 then
		return
	end
	local r = table.remove(Fly.queue, 1)
	Fly.q = Fly.q - 1
	Fly.queue[#Fly.queue + 1] = r   -- (kept for the next push, past the queue's end)
	Fly.Launch(r)
	if Fly.q > 0 then
		C_Timer.After(Fly.STAGGER, Fly.Next)
	end
end

function Fly.Launch(r)
	local FX = MelloUI.FrameFX
	if not (FX and FX.Loot and Fly.On()) then
		return
	end
	local frame, target = win.frame, nil
	if frame and frame:IsShown() then
		local list = BAGS.slots[r.bag]
		local b = list and list[r.slot]
		if b and b:IsVisible() then
			target = b
		else
			-- (0.22.0) into the bags of the tab not shown: onto that side tab
			local key = r.bag == G.REAGENT and "reagent" or "bags"
			local tab = key ~= win.tab and win.tabs and win.tabs[key]
			if tab and tab:IsVisible() then
				target = tab
			end
		end
	else
		local bb = ns.BackpackButton()
		if bb and bb:IsVisible() then
			target = bb
		end
	end
	if not target then
		return
	end
	local tier, tint = Fly.Tier(r.quality), Fly.Tint(r.quality)
	local reach = G.SLOT * Fly.SPILL
	Fly.spill[1], Fly.spill[2] = reach, reach
	local layer = FX.Loot(r.x, r.y, target, tier, r.icon, tint, Fly.spill)
	if layer and tier == 4 then
		-- a legendary: its name on the screen, in its colour; the window's
		-- border flashing as it lands
		if r.name and tint then
			MelloUI:Announce(W.Tr("Legendary: ") .. "|cff" .. tint.hex:sub(2) .. r.name .. "|r")
		end
		local st = FX.state[layer]
		if frame and frame:IsShown() and st and st.loot then
			Fly.flashTint = tint
			C_Timer.After(st.loot.total, Fly.Flash)
		end
	end
end

function Fly.Flash()
	local FX = MelloUI.FrameFX
	if FX and FX.ShowOn and win.frame and win.frame:IsShown() then
		FX.ShowOn(win.frame, "loot", "frame", nil, Fly.flashTint)
	end
end

-- a quest's money as coins (COINS of them, COIN_GAP apart) from where the
-- pointer is to the window's money (counting up as each lands), or with the
-- bags closed to the bag button. One job (Fly.coin) drives the count; the
-- money frame shows the real sum at its end
function Fly.Coins(money)
	money = Num(money)
	local FX = MelloUI.FrameFX
	if not (money and money > 0 and FX and FX.Loot and Fly.On()) then
		return
	end
	local frame = win.frame
	local target = frame and frame:IsShown() and win.money or nil
	if not target then
		local bb = ns.BackpackButton()
		target = bb and bb:IsVisible() and bb or nil
	end
	local x, y = Fly.Pointer()
	if not (target and x) then
		return
	end
	local tint = Fly.Tint(1)
	local job = Fly.coin
	job.x, job.y, job.target, job.tint = x, y, target, tint
	job.sum, job.landed, job.sent = money, 0, 0
	local okM, now = pcall(GetMoney)
	now = okM and Num(now) or nil
	job.counting = target == win.money and now ~= nil and type(_G.MoneyFrame_Update) == "function"
	job.from = job.counting and math.max(0, now - money) or 0
	if job.counting then
		Move.StopRoll()   -- (0.22.1: the coins count the sum; a roll started for it gives way)
	end
	local L = FX.LOOT
	local total = (Fly.COINS - 1) * Fly.COIN_GAP + L.COIN_FLIGHT
	MelloUI.Anim:Drive(job, Fly.CoinStep, total, "linear", Fly.CoinsLanded)
end

-- the coins sent COIN_GAP apart, and the money counted up as each lands
function Fly.CoinStep(job, u)
	local FX = MelloUI.FrameFX
	local L = FX.LOOT
	local total = (Fly.COINS - 1) * Fly.COIN_GAP + L.COIN_FLIGHT
	local t = u * total
	while job.sent < Fly.COINS and t >= job.sent * Fly.COIN_GAP do
		job.sent = job.sent + 1
		FX.Loot(job.x, job.y, job.target, 0, Fly.COIN_ICONS[job.sent % 2 + 1], job.tint, nil, true)
	end
	local landed = 0
	for i = 1, Fly.COINS do
		if t >= (i - 1) * Fly.COIN_GAP + L.COIN_FLIGHT then
			landed = i
		end
	end
	if landed ~= job.landed then
		job.landed = landed
		if job.counting and win.money then
			pcall(_G.MoneyFrame_Update, win.money, job.from + math.floor(job.sum * landed / Fly.COINS + 0.5))
		end
	end
end

function Fly.CoinsLanded(job)
	if job.counting and win.money and type(MoneyFrame_UpdateMoney) == "function" then
		pcall(MoneyFrame_UpdateMoney, win.money)
	end
end

-- (the reward's money, a moment after the turn-in: the bags' sum is the new one then)
function Fly.TurnedIn()
	Fly.Coins(Fly.reward)
	Fly.reward = nil
end

Fly.OnEvent = Shared("OnEvent of the bag window's loot flight", function(_, event, arg1, arg2, arg3)
	if event == "LOOT_OPENED" or event == "LOOT_READY" or event == "QUEST_COMPLETE" then
		Fly.open = true
		Fly.looting = event ~= "QUEST_COMPLETE" or Fly.looting   -- (0.22.1: looted coins fly, Move.MoneyEvent)
	elseif event == "LOOT_CLOSED" or event == "QUEST_FINISHED" then
		Fly.open, Fly.closedAt = false, GetTime()
		if event == "LOOT_CLOSED" then
			Fly.looting, Fly.lootClosedAt = false, GetTime()
		end
	elseif event == "QUEST_TURNED_IN" then
		-- (questID, xp, money): the coins a moment later, the bags' sum the new one then
		local money = Num(arg3)
		if money and money > 0 then
			Fly.reward = money
			C_Timer.After(Fly.AFTER, Fly.TurnedIn)
		end
	elseif event == "ITEM_PUSH" then
		local icon = Num(arg2)
		if icon and Fly.n < Fly.MAX and (Fly.open or GetTime() - Fly.closedAt <= Fly.LINGER) then
			local x, y = Fly.Pointer()
			if x then
				Fly.n = Fly.n + 1
				local p = Fly.pushes[Fly.n] or {}
				Fly.pushes[Fly.n] = p
				p.icon, p.x, p.y = icon, x, y
				if not Fly.due then
					-- (the bags' update normally sends it sooner: BAG_UPDATE_DELAYED)
					Fly.due = true
					C_Timer.After(Fly.FALLBACK, Fly.Go)
				end
			end
		end
	elseif event == "BAG_UPDATE_DELAYED" then
		if Fly.n > 0 then
			C_Timer.After(Fly.AFTER, Fly.Go)
		end
	end
end, "event")

-- its events while the option is on (and the module)
function Fly.Listen()
	local on = Fly.On()
	if not (on or Fly.frame) then
		return
	end
	if not Fly.frame then
		Fly.frame = CreateFrame("Frame")
		Perf.SetScript(Fly.frame, "OnEvent", Fly.OnEvent)
	end
	for _, ev in ipairs({ "LOOT_OPENED", "LOOT_READY", "LOOT_CLOSED", "ITEM_PUSH", "BAG_UPDATE_DELAYED", "QUEST_COMPLETE",
		"QUEST_FINISHED", "QUEST_TURNED_IN" }) do
		if on then
			pcall(Fly.frame.RegisterEvent, Fly.frame, ev)
		else
			pcall(Fly.frame.UnregisterEvent, Fly.frame, ev)
		end
	end
	if not on then
		Fly.n, Fly.open = 0, false
	end
end
M.Fly = Fly   -- (the tests)

-- (0.21.3) Loot Flight played to see it: /mello bags loot [poor | common |
-- uncommon | rare | epic | legendary | all] -- an item of that quality from
-- the pointer into the first slot shown in the bag window (its own picture
-- and name), or with the bags closed onto the bag button; all: every
-- quality, one after another. /mello bags coins: quest money flying in
Fly.SAMPLE = { poor = 0, common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5, MONEY = 1234,
	ICON = "Interface\\Icons\\INV_Misc_QuestionMark", NAME = "a made-up item", GAP = 1.4, GAP_BIG = 2.2,
	off = "Bag window: Loot Flight is off (Animations > Bars & Windows), or Reduce Motion is on.",
	none = "Bag window: no item is shown in the bag window to fly into." }

function Fly.Sample(quality)
	local anim = MelloUI.Anim
	if not Fly.On() or (anim and anim.reduceMotion) then
		MelloUI:Print(Fly.SAMPLE.off)
		return
	end
	local x, y = Fly.Pointer()
	if not x then
		return
	end
	local r = Fly.sample or {}
	Fly.sample = r
	r.x, r.y, r.quality, r.bag, r.slot, r.icon, r.name = x, y, quality, nil, nil, Fly.SAMPLE.ICON, nil
	if win.frame and win.frame:IsShown() then
		for _, bag in ipairs(HeldBags()) do
			for slot, b in pairs(BAGS.slots[bag] or {}) do
				if not r.bag and b:IsVisible() then
					local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
					local icon = ok and type(info) == "table" and Num(info.iconFileID)
					if icon then
						r.bag, r.slot, r.icon = bag, slot, icon
						r.name = type(info.itemName) == "string" and not Secret(info.itemName) and info.itemName or nil
					end
				end
			end
		end
		if not r.bag then
			MelloUI:Print(Fly.SAMPLE.none)
			return
		end
	end
	r.name = r.name or Fly.SAMPLE.NAME
	Fly.Launch(r)
end

-- every quality, poor to legendary, one after another
function Fly.SampleNext()
	local q = Fly.sampleQ or 0
	Fly.Sample(q)
	if q < 5 then
		Fly.sampleQ = q + 1
		C_Timer.After(q >= 3 and Fly.SAMPLE.GAP_BIG or Fly.SAMPLE.GAP, Fly.SampleNext)
	else
		Fly.sampleQ = nil
	end
end

-- (the words made in a function of their own: this file's main chunk is at Lua's limit of locals)
function Fly.Words()
	local words = {
		loot = function() Fly.Sample(Fly.SAMPLE.epic) end,
		["loot all"] = function()
			Fly.sampleQ = 0
			Fly.SampleNext()
		end,
		coins = function()
			local anim = MelloUI.Anim
			if not Fly.On() or (anim and anim.reduceMotion) then
				MelloUI:Print(Fly.SAMPLE.off)
				return
			end
			Fly.Coins(Fly.SAMPLE.MONEY)
		end,
	}
	for _, word in ipairs({ "poor", "common", "uncommon", "rare", "epic", "legendary" }) do
		words["loot " .. word] = function() Fly.Sample(Fly.SAMPLE[word]) end
	end
	return words
end
M.SlashWords = Fly.Words()

--------------------------------------------------------------------------------
-- The window's motion (0.22.1; the user, 2026-10-14: "make a preview on 1, 2, 3, 4 aand 5", then "build all 5": the
-- previews' round 2, MelloUI-BuildData/output/animation_previews_2). The one engine, MelloUI.Anim; Reduce Motion: none.
--   Items Glide: a layout that moves a slot glides its button from where it stood (Anim:Slide); one that goes to
--   another row slides in at its new place from part of a slot the far side, fading in; one new in the window fades
--   in. Never the first layout of an open, a new grid (Item Size, Columns), the + slots coming or going (an item held
--   or let go) or a tab switched (the window's items faded over instead).
--   Rolling Money: the money frame's own update (PLAYER_MONEY, the template's handler) post-hooked: the sum shown set
--   back and rolled to the new one (Anim:Drive), its numbers warm going up, red going down, then their own colour;
--   coins you loot with the window open fly in as Loot Flight's quest coins do (Fly.Coins counts them).
--   Bags Full Warning: the game's "Inventory is full." (UI_ERROR_MESSAGE): the Empty slot -- 0 while the bags are full
--   (Move.ZeroButton) -- shakes once and flashes red (FrameFX's warn look); the bags closed, the backpack button
--   flashes (the game's own button, never moved).
--------------------------------------------------------------------------------

Move.sliding = setmetatable({}, { __mode = "k" })   -- [button] = true while its glide may run
Move.roll, Move.shake, Move.color = {}, {}, {}
Move.SHAKE, Move.SHAKE_DX, Move.SHAKE_HZ, Move.SHAKE_DAMP, Move.ROLL = 0.45, 5, 13, 7, 0.55

function Move.On()
	return M.db ~= nil and M.db.itemsGlide ~= false and not MelloUI.Anim.reduceMotion
end

-- whether this layout glides (the + slots: BAGS.holding is the layout before's)
function Move.Before()
	local holding = CursorItem() ~= nil
	Move.gliding = Move.On() and win.laid and not Move.snap and win.laidPitch == G.PITCH
		and holding == (BAGS.holding or false)
	Move.snap = false
end

function Move.After()
	win.laid, win.laidPitch = true, G.PITCH
end

-- a button laid at x, y (content units; `was`: laid in the layout before)
function Move.Glide(b, was, x, y)
	local pos = Move.at[b]
	if not pos then
		pos = {}
		Move.at[b] = pos
	end
	local ox, oy = pos[1], pos[2]
	pos[1], pos[2] = x, y
	if not Move.gliding then
		return
	end
	local A, k = MelloUI.Anim, G.SCALE
	if was and ox and (ox ~= x or oy ~= y) then
		Move.sliding[b] = true
		if oy ~= y then
			local dx = (y > oy and -1 or 1) * G.PITCH * 0.6
			A:Slide(b, "TOPLEFT", S.content, "TOPLEFT", (x + dx) / k, -y / k, -dx / k, 0, Move.GLIDE)
			A:FadeIn(b, Move.GLIDE)
		else
			A:Slide(b, "TOPLEFT", S.content, "TOPLEFT", ox / k, -oy / k, (x - ox) / k, (oy - y) / k, Move.GLIDE)
		end
	elseif not was then
		A:FadeIn(b, Move.POP)
	end
end

-- a tab switched: the window's items faded over (and this layout not glided)
function Move.Tab()
	Move.snap = true
	local c = win.content
	if c and win.frame and win.frame:IsShown() and Move.On() then
		MelloUI.Anim:FadeIn(c, Move.TAB)
	end
end

-- the money the frame shows (its template's own reading: the player's, less what trade and the mail hold)
function Move.Shown()
	local m = win.money
	local info = m and m.info
	if not (info and info.UpdateFunc) then
		return nil
	end
	local ok, v = pcall(info.UpdateFunc, m)
	return ok and Num(v) or nil
end

function Move.Opened()
	win.laid = false
	Move.money = Move.Shown()
end

function Move.Closed()
	win.laid = false
	Move.StopRoll()
end

-- the money's numbers tinted while it rolls (not on parchment: its dark ink stays)
function Move.Tint(up)
	local money = win.money
	-- (the money inked on paper: none; 2.1.116, the book's backpack's strip too -- a tint there was inked over at once,
	-- and its untint left the ink as the game's own colour, the money dark in the other looks)
	if not money or M.Look.on or (Kit:IsOn(AREA) and Kit:BackgroundIsPaper(WindowBackground())) then
		return
	end
	local r, g, b
	if up then
		r, g, b = MelloUI.Look.RoleColour("gold")
	else
		local c = rawget(_G, "RED_FONT_COLOR")   -- (the game's red: money going)
		if not (c and c.GetRGB) then
			return
		end
		r, g, b = c:GetRGB()
	end
	for _, key in ipairs(MONEY_TEXTS) do
		local fs = money[key] and money[key].Text
		if fs then
			if not Move.color[fs] then
				Move.color[fs] = { fs:GetTextColor() }
			end
			fs:SetTextColor(r, g, b)
		end
	end
end

function Move.Untint()
	for fs, c in pairs(Move.color) do
		fs:SetTextColor(c[1], c[2], c[3], c[4])
	end
	wipe(Move.color)
	InkMoney()
end

function Move.RollStep(job, u)
	job.at = math.floor(job.from + (job.to - job.from) * u + 0.5)
	if win.money then
		pcall(_G.MoneyFrame_Update, win.money, job.at)
	end
end

function Move.Rolled()
	if win.money then
		pcall(MoneyFrame_UpdateMoney, win.money)
	end
	Move.Untint()
end

function Move.StopRoll()
	if MelloUI.Anim:IsRunning(Move.roll, "drive") then
		MelloUI.Anim:Stop(Move.roll, "drive")
		Move.Untint()
	end
end

Move.MoneyEvent = Shared("OnEvent on the bag window's money (Rolling Money)", function(self, event)
	if event ~= "PLAYER_MONEY" or not self:IsVisible() then
		return
	end
	local new, old = Move.Shown(), Move.money
	Move.money = new
	if not (new and old) or new == old then
		return
	end
	local A = MelloUI.Anim
	-- coins you loot, the window open: they fly in and count the sum up (Loot Flight's)
	if new > old and Fly.On() and not A.reduceMotion
		and (Fly.looting or GetTime() - (Fly.lootClosedAt or -99) <= Fly.LINGER) then
		Fly.Coins(new - old)
		if A:IsRunning(Fly.coin, "drive") then
			if Fly.coin.counting then
				pcall(_G.MoneyFrame_Update, self, Fly.coin.from)   -- (the sum before: the first coin counts from it)
			end
			return
		end
	end
	if A:IsRunning(Fly.coin, "drive") or Fly.reward or not (M.db and M.db.moneyRoll ~= false) or A.reduceMotion then
		return   -- (a quest's coins count it; the option off)
	end
	Move.Roll(old, new)
end, "script")

-- the money shown rolled from `old` to `new` (one under way: on from where it stands)
function Move.Roll(old, new)
	local A, job = MelloUI.Anim, Move.roll
	job.from = A:IsRunning(job, "drive") and job.at or old
	job.to, job.at = new, job.from
	pcall(_G.MoneyFrame_Update, win.money, job.from)
	Move.Untint()
	Move.Tint(new > old)
	A:Drive(job, Move.RollStep, Move.ROLL, "outCubic", Move.Rolled)
end

-- the 0 slot: shown while the bags are full and the warning is on (the bags' view)
function Move.Zero()
	return S == BAGS and M.db ~= nil and M.db.fullWarning ~= false
end

-- the 0 slot's button: the bags' slot template (dressed with them), on no slot (bag 0, slot 0: nothing to read), the
-- mouse off it -- made the first time the bags are full in the window
function Move.ZeroButton()
	local b = Move.zero
	if not b then
		local holder = CreateFrame("Frame", nil, BAGS.content)
		holder:SetID(0)
		holder:SetAllPoints(BAGS.content)
		b = CreateFrame("ItemButton", nil, holder, "ContainerFrameItemButtonTemplate")
		b:SetID(0)
		b:SetSize(G.BASE, G.BASE)
		G.SlotBack(b)
		b:EnableMouse(false)
		BAGS.made[#BAGS.made + 1] = b
		BAGS.undressed = BAGS.undressed + 1
		Move.zero = b
	end
	return b
end

-- the window's Empty slot shown now (the 0 slot, or the first free slot's)
function Move.EmptyButton()
	if Move.zero and Move.zero:IsVisible() then
		return Move.zero
	end
	local e = BAGS.empties[1]
	local list = e and BAGS.slots[e.bag]
	local b = list and list[e.slot]
	return b and b:IsVisible() and b or nil
end

function Move.Red()
	local t = Move.red
	if not t then
		local c = rawget(_G, "RED_FONT_COLOR")
		if not (c and c.GetRGB) then
			return nil
		end
		local r, g, b = c:GetRGB()
		t = { r, g, b, hex = string.format("#%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5),
			math.floor(b * 255 + 0.5)) }
		Move.red = t
	end
	return t
end

function Move.ShakeStep(_, u)
	local b = Move.shaking
	local pos = b and Move.at[b]
	if not pos then
		return
	end
	local t = u * Move.SHAKE
	local dx = Move.SHAKE_DX * math.sin(2 * math.pi * Move.SHAKE_HZ * t) * math.exp(-Move.SHAKE_DAMP * t)
	local k = G.SCALE
	b:SetPoint("TOPLEFT", BAGS.content, "TOPLEFT", (pos[1] + dx) / k, -pos[2] / k)
end

function Move.Shaken()
	local b = Move.shaking
	local pos = b and Move.at[b]
	Move.shaking = nil
	if pos then
		local k = G.SCALE
		b:SetPoint("TOPLEFT", BAGS.content, "TOPLEFT", pos[1] / k, -pos[2] / k)
	end
end

-- the bags full: the window's Empty slot shakes and flashes red, or the backpack button flashes
function Move.Warn()
	local FX = MelloUI.FrameFX
	if not (FX and FX.ShowOn) or MelloUI.Anim.reduceMotion then
		return
	end
	local b, target
	if win.frame and win.frame:IsShown() then
		b = Move.EmptyButton()
		target = b
	else
		local bb = ns.BackpackButton()
		target = bb and bb:IsVisible() and bb or nil
	end
	if not target then
		return
	end
	local reach = G.SLOT * 2
	Move.spill = Move.spill or {}
	Move.spill[1], Move.spill[2] = reach, reach
	FX.ShowOn(target, "warn", "full", Move.spill, Move.Red())
	if b and Move.at[b] then
		Move.shaking = b
		MelloUI.Anim:Drive(Move.shake, Move.ShakeStep, Move.SHAKE, "linear", Move.Shaken)
	end
end

Move.OnEvent = Shared("OnEvent of the bag window's Bags Full Warning", function(_, event, _, message)
	if event == "UI_ERROR_MESSAGE" and not Secret(message) and message == rawget(_G, "ERR_INV_FULL") then
		Move.Warn()
	end
end, "event")

-- its event while the option is on (and the module)
function Move.Listen()
	local on = M.isEnabled and M.db ~= nil and M.db.fullWarning ~= false
	if not (on or Move.frame) then
		return
	end
	if not Move.frame then
		Move.frame = CreateFrame("Frame")
		Perf.SetScript(Move.frame, "OnEvent", Move.OnEvent)
	end
	if on then
		Move.frame:RegisterEvent("UI_ERROR_MESSAGE")
	else
		Move.frame:UnregisterEvent("UI_ERROR_MESSAGE")
	end
end
M.Move = Move   -- (the tests)

-- (/mello bags full, /mello bags money: the warning, and the money rolling up to what you have, played to see them)
Move.SAMPLE_MONEY = 12345
M.SlashWords.full = function()
	if not (M.db and M.db.fullWarning ~= false) or MelloUI.Anim.reduceMotion then
		MelloUI:Print("Bag window: Bags Full Warning is off (Animations > Bars & Windows), or Reduce Motion is on.")
		return
	end
	Move.Warn()
end
M.SlashWords.money = function()
	local now = Move.Shown()
	if not (M.db and M.db.moneyRoll ~= false) or MelloUI.Anim.reduceMotion then
		MelloUI:Print("Bag window: Rolling Money is off (Animations > Bars & Windows), or Reduce Motion is on.")
	elseif not (now and win.frame and win.frame:IsShown()) then
		MelloUI:Print("Bag window: open your bags to see the money roll.")
	else
		Move.Roll(math.max(0, now - Move.SAMPLE_MONEY), now)
	end
end

-- (2.1.20, the Animations page) each row's Play (Core/Config.lua's CONFIG.Play, Preview:Once): true when it played,
-- and how long it lasts. Loot Flight: an epic item flies in (into a slot of yours while the window shows, else to
-- the bag button); Items Glide: two items of one row trade places; Rolling Money: the sum rolls up to yours; Bags
-- Full Warning: the warning as the game's "Inventory is full." plays it. The window opened where the play needs it
Move.PLAY = { OPEN = 0.3, NONE = "Bag window: no two items in one row to move -- put some in your bags first." }

-- the window shown (opened now when it was not): the seconds to wait for its layout
function Move.OpenForPlay()
	local f = win.frame
	if f and f:IsShown() then
		return 0
	end
	M:Open()
	return Move.PLAY.OPEN
end

-- two shown items of one row, slid from each other's place to their own
function Move.Swap()
	local a, b
	for btn, pos in pairs(Move.at) do
		if btn:IsVisible() and pos[1] then
			if not a then
				a = btn
			elseif not b and Move.at[a][2] == pos[2] then
				b = btn
			end
		end
	end
	if not (a and b) then
		MelloUI:Announce(Move.PLAY.NONE, "info")
		return
	end
	local A, k, pa, pb = MelloUI.Anim, G.SCALE, Move.at[a], Move.at[b]
	A:Slide(a, "TOPLEFT", S.content, "TOPLEFT", pb[1] / k, -pb[2] / k, (pa[1] - pb[1]) / k, 0, Move.GLIDE * 2)
	A:Slide(b, "TOPLEFT", S.content, "TOPLEFT", pa[1] / k, -pa[2] / k, (pb[1] - pa[1]) / k, 0, Move.GLIDE * 2)
end

function Move.RollSample()
	local now = Move.Shown()
	if now then
		Move.Roll(math.max(0, now - Move.SAMPLE_MONEY), now)
	end
end

M.Plays = {
	loot = function()
		Fly.Sample(Fly.SAMPLE.epic)
		return true, 1.8
	end,
	glide = function()
		C_Timer.After(Move.OpenForPlay() + 0.05, Move.Swap)
		return true, 1.8
	end,
	money = function()
		C_Timer.After(Move.OpenForPlay() + 0.05, Move.RollSample)
		return true, 1.8
	end,
	full = function()
		Move.Warn()
		return true, 1.4
	end,
}

--------------------------------------------------------------------------------
-- Deposit and Take Out by kind (2.1.109; Wolvegrimm on Discord, 2026-11-25: "Deposit all reagents except Leather, or
-- Herbs, or First-Aid, etc. Same for withdrawal"; the user's pick B of BuildData/output/deposit_kinds_sketch, 2026-12-02,
-- with "make sure that the button appears only in the bank or guild bank, not in character inventory and fits the look
-- of all 3 themes"). Two buttons in the game's bank window, and two in its guild bank window: Deposit moves every
-- stack of the ticked kinds from your bags in, Take Out moves every stack of its own ticked kinds out. A right-click
-- on a button opens its list of kinds with ticks (the game's menu), kept in the module's settings (moveDeposit,
-- moveTake: [kind] = true / false).
--
-- The kinds are the bag window's own (M.KindOf: the built-in ones, the player's own, an item placed by hand), every
-- kind counted whether or not the Kinds list shows it, and Trade Goods always by its types (Cloth, Leather, Herb ...),
-- which is what the request leaves out one by one. Never the Hearthstone, never Recent or Empty.
--
-- The buttons are the game's own button template, as the bank's Purchase button is (the user, 2026-12-02, of the three
-- looks' pictures: "Match the pourchuse button"), so each look has them as it has that one: the game's red plate in
-- Modern and under the Default skin, the painted red plate in Oldschool, whose bank panels dress them with the
-- window's own (MelloUI.BankMoveButtons, the bus's 'bankbuttons'). Made the first time a bank shows; nothing in the
-- bag window. Against each stands a small arrow button of the same template that opens its list with one click (the
-- user, 2026-12-02: "why not put the selection buttons what to deposit and take out right next to them", then A of
-- the sketch, an arrow on each button); the right-click on the button itself stays. Items move by the call the game's own right-click makes (C_Container.UseContainerItem with the bank
-- open; AutoStoreGuildBankItem out of a guild bank), a few stacks a step in the bank and one a step in a guild bank,
-- stopped when the target has no room, the window closes or a fight starts.
--------------------------------------------------------------------------------
-- (in a function of its own: this file's main chunk holds the 200 locals Lua allows, not one more)
M.Bulk = (function()
local Bulk = { W = 84, H = 21, BATCH = 4, DELAY = 0.25, GUILD_DELAY = 0.6, GUILD_SLOTS = 98,
	-- a button's arrow: its width, how far it reaches into its button's end (the two plates read as one), the game's
	-- own small arrow on it; the room between an arrow and the next button
	ARROW = 22, JOIN = -3, PAIR = 8, ARROW_ART = "Interface\\Buttons\\Arrow-Down-Up", ARROW_SIZE = 14, ARROW_Y = -3,
	BOTH = { "deposit", "take" }, LIST_Y = 4,   -- (an arrow's list: that far above it)
	SHUT = 0.5,   -- (a click that long after an arrow's list shut is the click that shut it)
	-- a guild bank's row: from its first column's left edge, at its search box's height
	GUILD_X = 18, GUILD_Y = -36,
	queue = {}, n = 0, at = 0, made = {}, NONE = {},
	-- Trade Goods' types in the list's order (the client's subclass numbers; its own names) and its gems (class 3)
	TRADE = { 5, 6, 7, 9, 10, 12, 8, 4, 1, 3, 2, 11 },
	-- (a type the client has no name for keeps its row, by this name)
	TRADE_NAME = { [5] = "Cloth", [6] = "Leather", [7] = "Metal & Stone", [9] = "Herb", [10] = "Elemental",
		[12] = "Enchanting", [8] = "Meat", [4] = "Jewelcrafting", [1] = "Parts", [3] = "Devices", [2] = "Explosives",
		[11] = "Other" },
	-- what Deposit moves until the player ticks otherwise: the crafting materials
	FIRST = { reagent = true },
	TEXT = {
		deposit = "Deposit", take = "Take Out", depositItems = "Deposit Items", takeItems = "Take Out Items",
		depositTitle = "Deposit moves these kinds", takeTitle = "Take Out moves these kinds",
		depositTip = "Moves every stack of the ticked kinds from your bags into this bank.",
		takeTip = "Moves every stack of the ticked kinds from this bank into your bags.",
		pick = "Right-click: pick the kinds.", more = "Other Kinds", otherTrade = "Other Trade Goods",
		none = "No kind is ticked. Click the arrow next to the button to pick the kinds.",
		arrowTip = "Click to pick the kinds.",
		nothing = "Nothing of the ticked kinds to move.",
		deposited = "Deposited %d stacks.", taken = "Took out %d stacks.",
		left = "%d stacks stayed: no room.",
	},
}
for _, sub in ipairs(Bulk.TRADE) do
	Bulk.FIRST["trade:7:" .. sub] = true
end
Bulk.FIRST["trade:3"] = true
Bulk.isTrade = {}
for _, sub in ipairs(Bulk.TRADE) do
	Bulk.isTrade[sub] = true
end

-- (2.1.120; a bank without them, the user's picture of 2026-12-11) by their own switch alone: they stand in the game's
-- bank windows, and a player who keeps the game's bags -- the bag window off, the installer's own choice -- has those
-- too. Its settings are read afresh then: a module that is off was handed none
function Bulk.On()
	if not M.isEnabled then
		M.db = MelloUI.db and MelloUI:GetModuleDB("BagWindow") or nil
	end
	return M.db ~= nil and M.db.bulkMove ~= false
end

-- whether a button's list has a kind ticked: the saved ticks, else Deposit's first set (Take Out starts with none)
function Bulk.Ticked(which, key)
	local t = M.db and M.db[which == "take" and "moveTake" or "moveDeposit"]
	if type(t) ~= "table" then
		return which ~= "take" and Bulk.FIRST[key] == true
	end
	return t[key] == true
end

-- an item's kind for the lists: the bag window's kind (every kind on), Trade Goods by its type
function Bulk.KeyOf(itemID, quality, isQuest, name, placed, own)
	local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
	classID, subclassID = Num(classID) or 15, Num(subclassID) or 0
	local kind = M.KindOf(quality or 1, classID, isQuest, false, nil, itemID, placed, subclassID, name or "", own)
	if kind == "tradegoods" then
		if classID == TRADE_GOODS then
			return "trade:7:" .. (Bulk.isTrade[subclassID] and subclassID or 11)
		end
		return "trade:3"
	end
	return kind
end

-- the list's rows, made as a list opens: { key, name } each, { line = true } between the materials and the rest
function Bulk.Kinds()
	local rows = {}
	local C = C_Item
	rows[#rows + 1] = { key = "reagent", name = W.Tr(KindName("reagent")) }
	for _, sub in ipairs(Bulk.TRADE) do
		local name = C and C.GetItemSubClassInfo and C.GetItemSubClassInfo(TRADE_GOODS, sub)
		-- (the type the client calls Other by a name of its own: the bag window has a kind Other too)
		if sub == 11 then
			name = W.Tr(Bulk.TEXT.otherTrade)
		end
		rows[#rows + 1] = { key = "trade:7:" .. sub,
			name = (type(name) == "string" and name ~= "") and W.Tr(name) or W.Tr(Bulk.TRADE_NAME[sub]) }
	end
	local gems = C and C.GetItemClassInfo and C.GetItemClassInfo(3)
	rows[#rows + 1] = { key = "trade:3", name = (type(gems) == "string" and gems ~= "") and W.Tr(gems) or W.Tr("Gem") }
	rows[#rows + 1] = { key = "recipe", name = W.Tr(KindName("recipe")) }
	rows[#rows + 1] = { line = true }
	for _, k in ipairs(KINDS) do
		local key = k.key
		if not (key == "recent" or key == "hearth" or key == "empty" or key == "reagent" or key == "tradegoods"
			or key == "recipe") then
			rows[#rows + 1] = { key = key, name = W.Tr(KindName(key)) }
		end
	end
	for key in pairs(M.db and type(M.db.ownKinds) == "table" and M.db.ownKinds or Bulk.NONE) do
		rows[#rows + 1] = { key = key, name = KindName(key) }
	end
	return rows
end

-- a tick turned: a fresh table saved (the saved one is never changed in place)
function Bulk.Turn(which, key)
	local field = which == "take" and "moveTake" or "moveDeposit"
	local saved = M.db and M.db[field]
	local now = {}
	if type(saved) == "table" then
		for k, v in pairs(saved) do
			if v == true then
				now[k] = true
			end
		end
	elseif which ~= "take" then
		for k in pairs(Bulk.FIRST) do
			now[k] = true
		end
	end
	now[key] = (not now[key]) or nil
	MelloUI:NotifySettingChanged("BagWindow", field, now)
end

Bulk.IsTicked = function(data)
	return Bulk.Ticked(data[1], data[2])
end
Bulk.SetTicked = function(data)
	Bulk.Turn(data[1], data[2])
	local R = rawget(_G, "MenuResponse")
	return R and R.Refresh or nil
end

-- a button's list: at the mouse (a right-click on the button), or standing on its arrow (`above`: the arrow's click)
function Bulk.Menu(owner, which, above)
	local MU = rawget(_G, "MenuUtil")
	if not (type(MU) == "table" and MU.CreateContextMenu) or MelloUI.Safe.GamepadUI() then
		return
	end
	local function List(_, root)
		root:CreateTitle(W.Tr(which == "take" and Bulk.TEXT.takeTitle or Bulk.TEXT.depositTitle))
		-- (the materials in the list itself, the bag window's other kinds one step in: the list stays short)
		local into = root
		for _, row in ipairs(Bulk.Kinds()) do
			if row.line then
				root:CreateDivider()
				into = root:CreateButton(W.Tr(Bulk.TEXT.more))
			else
				into:CreateCheckbox(row.name, Bulk.IsTicked, Bulk.SetTicked, { which, row.key })
			end
		end
	end
	-- (the game's own menu, opened by its manager at a place of ours; without one of its parts: at the mouse)
	local M_, MV, AU = rawget(_G, "Menu"), rawget(_G, "MenuVariants"), rawget(_G, "AnchorUtil")
	if above and type(M_) == "table" and M_.GetManager and M_.PopulateDescription and type(MV) == "table"
		and MV.GetDefaultContextMenuMixin and MU.CreateRootMenuDescription and type(AU) == "table" and AU.CreateAnchor then
		local desc = MU.CreateRootMenuDescription(MV.GetDefaultContextMenuMixin())
		M_.PopulateDescription(List, owner, desc)
		local menu = M_.GetManager():OpenMenu(owner, desc, AU.CreateAnchor("BOTTOMLEFT", owner, "TOPLEFT", 0, Bulk.LIST_Y))
		-- (when it shut and whose it was: the arrow's own click shuts it, and must not open it again)
		if type(menu) == "table" and menu.SetClosedCallback then
			menu:SetClosedCallback(function()
				if Bulk.listBy == owner then
					Bulk.listBy = nil
				end
				Bulk.shutBy, Bulk.shutAt = owner, GetTime()
			end)
			Bulk.listBy = owner
		end
		return
	end
	MU.CreateContextMenu(owner, List)
end

-- the bank a place's buttons work on is open
function Bulk.Open(place)
	local f = rawget(_G, place == "guild" and "GuildBankFrame" or "BankFrame")
	if not (type(f) == "table" and f:IsShown()) then
		return false
	end
	return place ~= "guild" or rawget(f, "mode") == "bank"
end

-- an item ID out of a link
function Bulk.LinkID(link)
	return type(link) == "string" and Num(tonumber(link:match("item:(%d+)"))) or nil
end

-- the stacks of the ticked kinds, queued as (a, b, itemID) triples: a bag and its slot, or a guild bank's tab and
-- slot; how many
function Bulk.Collect(place, which)
	local q, n = Bulk.queue, 0
	local placed = M.db and type(M.db.placed) == "table" and M.db.placed or nil
	local own = Rules()
	local C = C_Container
	if place == "guild" and which == "take" then
		local tabOf, linkOf, infoOf = rawget(_G, "GetCurrentGuildBankTab"), rawget(_G, "GetGuildBankItemLink"),
			rawget(_G, "GetGuildBankItemInfo")
		local tab = tabOf and Num(tabOf())
		for slot = 1, (tab and linkOf) and Bulk.GUILD_SLOTS or 0 do
			local link = linkOf(tab, slot)
			local id = Bulk.LinkID(link)
			local locked = infoOf and select(3, infoOf(tab, slot)) or false
			if id and not locked then
				local quality = C_Item.GetItemQualityByID and Num(C_Item.GetItemQualityByID(id)) or 1
				if Bulk.Ticked(which, Bulk.KeyOf(id, quality, false, link:match("%[(.-)%]"), placed, own)) then
					q[n + 1], q[n + 2], q[n + 3] = tab, slot, id
					n = n + 3
				end
			end
		end
	else
		for _, bag in ipairs(which == "take" and BankContainers() or HeldBags(true)) do
			for slot = 1, Num(C.GetContainerNumSlots(bag)) or 0 do
				local info = C.GetContainerItemInfo(bag, slot)
				local id = info and Num(info.itemID)
				if id and not info.isLocked then
					local name = type(info.hyperlink) == "string" and info.hyperlink:match("%[(.-)%]") or ""
					if Bulk.Ticked(which, Bulk.KeyOf(id, Num(info.quality) or 1, Quest(bag, slot), name, placed, own)) then
						q[n + 1], q[n + 2], q[n + 3] = bag, slot, id
						n = n + 3
					end
				end
			end
		end
	end
	for i = #q, n + 1, -1 do
		q[i] = nil
	end
	return n / 3
end

-- free slots where the stacks go (a guild bank's are not counted: its own rule says no)
function Bulk.Room(place, which)
	if place == "guild" and which ~= "take" then
		return 1
	end
	local free = 0
	local C = C_Container
	for _, bag in ipairs(which == "take" and HeldBags(true) or BankContainers()) do
		free = free + (Num(C.GetContainerNumFreeSlots(bag)) or 0)
	end
	return free
end

function Bulk.Finish()
	local run = Bulk.run
	if not run then
		return
	end
	Bulk.run = nil
	-- what is still there of the ticked kinds, read again: the rest went
	local left = Bulk.Open(run.place) and Bulk.Collect(run.place, run.which) or 0
	local moved = math.max(0, run.total - left)
	local T = Bulk.TEXT
	local text = W.Tr(run.which == "take" and T.taken or T.deposited):format(moved)
	if left > 0 then
		text = text .. " " .. W.Tr(T.left):format(left)
	end
	MelloUI:Announce(text)
	Bulk.Enable()
end

Bulk.Next = Shared("Deposit / Take Out: the next stacks", function()
	local run = Bulk.run
	if not run then
		return
	end
	if not Bulk.Open(run.place) or InCombatLockdown() or Bulk.Room(run.place, run.which) <= 0 then
		Bulk.Finish()
		return
	end
	local q, C = Bulk.queue, C_Container
	local guild = run.place == "guild"
	local did = 0
	while Bulk.at < Bulk.n and did < (guild and 1 or Bulk.BATCH) do
		local i = Bulk.at * 3
		Bulk.at = Bulk.at + 1
		local a, b, id = q[i + 1], q[i + 2], q[i + 3]
		if guild and run.which == "take" then
			local linkOf, store = rawget(_G, "GetGuildBankItemLink"), rawget(_G, "AutoStoreGuildBankItem")
			if store and Bulk.LinkID(linkOf(a, b)) == id then
				store(a, b)
				did = did + 1
			end
		else
			local info = C.GetContainerItemInfo(a, b)
			if info and Num(info.itemID) == id and not info.isLocked then
				C.UseContainerItem(a, b)
				did = did + 1
			end
		end
	end
	if Bulk.at < Bulk.n then
		C_Timer.After(guild and Bulk.GUILD_DELAY or Bulk.DELAY, Bulk.Next)
	else
		C_Timer.After(0.6, Bulk.Finish)   -- (the server's answer to the last ones)
	end
end)

-- a button's click: the left one moves, the right one opens its list
Bulk.Click = Shared("OnClick on Deposit / Take Out", function(b, mouse)
	local which, place = b.bulkWhich, b.bulkPlace
	if mouse == "RightButton" then
		Bulk.Menu(b, which)
		return
	end
	if Bulk.run or InCombatLockdown() or not Bulk.Open(place) then
		return
	end
	local any = false
	for _, row in ipairs(Bulk.Kinds()) do
		if row.key and Bulk.Ticked(which, row.key) then
			any = true
			break
		end
	end
	if not any then
		MelloUI:Announce(W.Tr(Bulk.TEXT.none))
		return
	end
	local n = Bulk.Collect(place, which)
	if n == 0 then
		MelloUI:Announce(W.Tr(Bulk.TEXT.nothing))
		return
	end
	Bulk.n, Bulk.at = n, 0
	Bulk.run = { place = place, which = which, total = n }
	Bulk.Enable()
	Bulk.Next()
end, "script")

Bulk.Enter = Shared("OnEnter on Deposit / Take Out", function(b)
	local T = Bulk.TEXT
	W.ShowTooltip(b, b:GetText(), b.bulkWhich == "take" and T.takeTip or T.depositTip, nil, nil, T.pick)
end, "script")

-- a button's arrow: its list, with either mouse button; a click with its list open shuts it (the game shut it as the
-- mouse went down: this click only does not open it again)
Bulk.ArrowClick = Shared("OnClick on the arrow of Deposit / Take Out", function(a)
	W.TipLeave(a)   -- (its tooltip would lie on the list)
	if Bulk.listBy == a then   -- (still open: nothing shut it as the mouse went down)
		local menus = rawget(_G, "Menu")
		if type(menus) == "table" and menus.GetManager then
			menus.GetManager():CloseMenus()
		end
		Bulk.shutBy = nil
		return
	end
	if Bulk.shutBy == a and GetTime() - (Bulk.shutAt or 0) < Bulk.SHUT then
		Bulk.shutBy = nil
		return
	end
	Bulk.Menu(a, a.bulkKinds, true)
end, "script")
Bulk.ArrowEnter = Shared("OnEnter on the arrow of Deposit / Take Out", function(a)
	local T = Bulk.TEXT
	W.ShowTooltip(a, a.bulkKinds == "take" and T.takeTitle or T.depositTitle, nil, nil, nil, T.arrowTip)
end, "script")

-- the buttons off while a move runs
function Bulk.Enable()
	local free = Bulk.run == nil
	for _, set in pairs(Bulk.made) do
		for _, which in ipairs(Bulk.BOTH) do
			set[which]:SetEnabled(free)
			local a = set[which .. "Kinds"]
			a:SetEnabled(free)
			a.arrow:SetDesaturated(not free)
		end
	end
end

-- a place's two buttons, each with its arrow, made the first time its bank shows: at the bank's lower left corner, in
-- a guild bank at its upper left, on the row of its search box (their names say Items there: that window's own
-- Deposit and Withdraw move money). Not on the row of those money buttons, where 2.1.109 had them: the game writes a
-- tab's "Remaining Daily Withdrawals" line there, in the row's middle and as wide as the tab's name makes it, and the
-- buttons stood on its start.
function Bulk.Make(place)
	local set = Bulk.made[place]
	local host = rawget(_G, place == "guild" and "GuildBankFrame" or "BankFrame")
	if set or type(host) ~= "table" then
		return set
	end
	local T = Bulk.TEXT
	local guild = place == "guild"
	local holder = MelloUI.Safe.CreateFrame("Frame", nil, host)
	holder:SetFrameLevel(host:GetFrameLevel() + 20)
	set = { holder = holder }
	local w = guild and Bulk.W + 30 or Bulk.W
	holder:SetSize(2 * w, Bulk.H)
	if guild then
		holder:SetPoint("TOPLEFT", host, "TOPLEFT", Bulk.GUILD_X, Bulk.GUILD_Y)
	else
		holder:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 22, 8)
	end
	for _, which in ipairs(Bulk.BOTH) do
		local label = guild and (which == "take" and T.takeItems or T.depositItems) or (which == "take" and T.take or T.deposit)
		local b = MelloUI.Safe.CreateFrame("Button", nil, holder, "UIPanelButtonTemplate")
		b:SetSize(w, Bulk.H)
		b:SetText(W.Tr(label))
		W.FitButton(b)   -- (a longer label in another language: wider)
		Perf.SetScript(b, "OnClick", Bulk.Click)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		if which == "deposit" then
			b:SetPoint("LEFT", holder, "LEFT", 0, 0)
		else
			b:SetPoint("LEFT", set.depositKinds, "RIGHT", Bulk.PAIR, 0)
		end
		b.bulkWhich, b.bulkPlace = which, place
		Perf.HookScript(b, "OnEnter", Bulk.Enter)
		Perf.HookScript(b, "OnLeave", W.TipLeave)
		if MelloUI.Safe.PadIgnore then
			MelloUI.Safe.PadIgnore(b)
		end
		set[which] = b
		-- its arrow, against its end
		local a = MelloUI.Safe.CreateFrame("Button", nil, holder, "UIPanelButtonTemplate")
		a:SetSize(Bulk.ARROW, Bulk.H)
		a:SetPoint("LEFT", b, "RIGHT", Bulk.JOIN, 0)
		a.arrow = a:CreateTexture(nil, "OVERLAY")
		a.arrow:SetTexture(Bulk.ARROW_ART)
		a.arrow:SetSize(Bulk.ARROW_SIZE, Bulk.ARROW_SIZE)
		a.arrow:SetPoint("CENTER", a, "CENTER", 0, Bulk.ARROW_Y)
		a.bulkKinds = which
		Perf.SetScript(a, "OnClick", Bulk.ArrowClick)
		a:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		Perf.HookScript(a, "OnEnter", Bulk.ArrowEnter)
		Perf.HookScript(a, "OnLeave", W.TipLeave)
		if MelloUI.Safe.PadIgnore then
			MelloUI.Safe.PadIgnore(a)
		end
		set[which .. "Kinds"] = a
	end
	-- (the row's width as its buttons came out: a longer label in another language made its button wider)
	holder:SetWidth(set.deposit:GetWidth() + set.take:GetWidth() + 2 * (Bulk.ARROW + Bulk.JOIN) + Bulk.PAIR)
	Bulk.made[place] = set
	-- (the window shown, hidden or, a guild bank, turned to its log: followed from now on)
	Perf.HookScript(host, "OnShow", Bulk.Event)
	Perf.HookScript(host, "OnHide", Bulk.Event)
	if guild and type(host.Update) == "function" then
		hooksecurefunc(host, "Update", Bulk.Event)
	end
	MelloUI:Fire("bankbuttons", place)   -- (the painted skin's bank panel: its red plate on them)
	return set
end

-- a place's two buttons and their arrows once made ("bank" | "guild"), for the painted skin's bank panels
function MelloUI.BankMoveButtons(place)
	local set = Bulk.made[place]
	if set then
		return set.deposit, set.take, set.depositKinds, set.takeKinds
	end
	return nil
end

-- each place's buttons as wanted now (a bank shown, the switch, the module)
function Bulk.Lay()
	for _, place in ipairs({ "bank", "guild" }) do
		local f = rawget(_G, place == "guild" and "GuildBankFrame" or "BankFrame")
		local on = Bulk.On() and type(f) == "table" and f:IsShown()
		local set = Bulk.made[place] or (on and Bulk.Make(place)) or nil
		if set then
			set.holder:SetShown(on and Bulk.Open(place) and true or false)
		end
	end
	Bulk.Enable()
end

Bulk.Later = Shared("a bank opened: Deposit / Take Out once its window shows", function()
	Bulk.Lay()
end)
Bulk.Event = Shared("a bank opened or closed (Deposit / Take Out)", function(_, event)
	Bulk.Lay()
	-- (the game shows its window on the same event: once more after it)
	if event == "BANKFRAME_OPENED" or event == "GUILDBANKFRAME_OPENED" then
		C_Timer.After(0, Bulk.Later)
	end
end, "script")

-- the two banks' events, heard from the load on (Lay asks the switch as one opens), and the switch itself on the bus:
-- a module that is off is told neither its start nor its settings
Bulk.frame = MelloUI.Safe.CreateFrame("Frame")
Perf.SetScript(Bulk.frame, "OnEvent", Bulk.Event)
for _, e in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" }) do
	pcall(Bulk.frame.RegisterEvent, Bulk.frame, e)
end
MelloUI:On("setting", Shared("'setting' on the bus: Deposit By Kind", function(name, key)
	if name == "BagWindow" and key == "bulkMove" then
		Bulk.Lay()
	end
end), "Deposit By Kind")
return Bulk   -- (M.Bulk: the tests)
end)()

-- (2.1.116) at MelloUI's own ADDON_LOADED, while this is on: the game's Combined Bags on before the game's start-up reads
-- it (SetCombined above: never set later in the session)
function M:OnAddonLoaded(db)
	self.db = db
	if not M.Aside() then
		M.SetCombined(true)
	end
end

function M:OnEnable(db)
	self.db = db
	Migrate(db)
	self:Apply()
	Fly.Listen()
	Move.Listen()
end

function M:OnDisable()
	self:Apply()
	Fly.Listen()
	Move.Listen()
end

-- a setting changed: laid out again while the window shows (else at its next open)
function M:OnSettingChanged(key, value, db)
	self.db = db
	if key == "recentFor" then
		-- (Recent starts afresh: an item held under the old setting had no
		-- clock of For 5 Minutes, and stayed for ever)
		wipe(heldID)
		wipe(heldAt)
	end
	if key == "bank" then
		M.BankSwitched()
	end
	-- (2.1.109: Deposit By Kind's switch, Bulk's own; its lists' ticks are read as a button is clicked)
	if key == "bulkMove" or key == "moveDeposit" or key == "moveTake" then
		return
	end
	if key == "lootFlight" then
		Fly.Listen()
		return
	end
	if key == "itemsGlide" or key == "moneyRoll" then
		return   -- (read as each moves)
	end
	if key == "fullWarning" then
		Move.Listen()   -- (and laid again below: the 0 slot)
	end
	LayAll()
end

-- (the tests)
M.win = win
M.lines, M.groupHeads, M.pluses = BAGS.lines, BAGS.groupHeads, BAGS.pluses   -- (0.20.4; the bags')
