--------------------------------------------------------------------------------
-- MelloUI Book - the Collections window
--
-- (2.1.116; the parity list docs/plans/book-collections-parity.md) The user, 2026-12-06: "A" (the stage: the
-- Character page's spread, the model in the stone alcove with its name on the plate and the brass buttons turning it,
-- the pillars beside it, the list on the right page); then, on why the gear slots stand beside toys and pets, "Yes, i
-- agree" and "Yes" to Mounts, Pets and the Toy Box on a spread of their own: no slot frames, a much bigger alcove,
-- the favourites first in the list with their star (as the game has them). The book's Collections bookmark is its own
-- window: one painted spread per ribbon (collections_stage.tga for Mounts, Pets and the Toy Box, ChatGPT's left page
-- in the shipped spread, Tools/make_book_collections_stage.py; collections.tga for Appearances: the Character spread
-- with the Quest Log's right page, its ribbons off and the Collections bookmark lit, Tools/make_book_collections.py;
-- the frame, the bookmarks, the close button and the right page the same on both), live text and the book's own
-- pieces (the Character page's slots, the Quest Log's plates, the Spellbook's ribbons, slot rims, page arrows, tray
-- and cog, the Quest List's chip, the Reputation page's tick, the Guild page's pieces through its Kit, the book's
-- stamped stars).
--
-- What it reads: the client's own journals (C_MountJournal, C_PetJournal, C_ToyBox, C_TransmogCollection,
-- C_TransmogSets), as the game's window does; the game's Collections addon is never loaded for it, nothing is read at
-- login, and the game's frames are never touched.
--
--   Mounts: the mount on the big stage (you on it with Show Character, the book's own setting), the list on the
--     right page in the game's order, your favourites first with their star (the picked one opens up with its source
--     and its story), Total Mounts, the Filter plate (the game's own entries), Mount / Dismount / Unwrap.
--   Pets: the same for companions (Summon / Dismiss / Unwrap, favourites, Total Pets).
--   Toy Box: the picked toy on the big stage (its use and cooldown), the toys two to a row with their pages (your
--     favourites first with their star), Use; a toy is used by a secure button made before a fight (its click), so
--     they work in one.
--   Appearances: Items: your gear slots on the pillars as on the Character page, the picked slot's looks on the right
--     page (you wearing each), you wearing the picked one on the stage, the weapon type on the plate; Sets (only where
--     the game has sets): the sets on the right page, the picked set's pieces on the pillars, you wearing it.
--   Doors: the Collections key (the ribbon shown last), the Mounts, Pets, Toy Box and Appearances keys, the micro
--     button and the bookmark; the game's own code opening its window (a toast, a link, another addon's call) out of a
--     fight: the book in its place, on what the game wanted.
--   With a pad (BookPad.lua asks): every ribbon, plate, row, tile, slot and button a stop; LB / RB the ribbons.
--
-- Summon, dismiss, favourite, unwrap, make and every filter or search change run from the player's click only. The
-- book writes none of the game's settings: its tab and Show Character are its own (the game's are CVars whose changes
-- the game answers in the same call).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Txt = Safe.Text
local Book = MelloUI.Book
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Collections)")
local W = MelloUI.Widgets
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "collections", art = "collections_stage", window = "collections", ownTitle = true, fightCovers = true }
Book.Pages = Book.Pages or {}
Book.Pages.collections = Page

local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local U = function(px)
	return Book.U(px)
end

-- the game's text by its global, else the English
local function G(global, english)
	local v = rawget(_G, global)
	return type(v) == "string" and v ~= "" and v or Tr(english)
end

local function API(space, name)
	local t = rawget(_G, space)
	return type(t) == "table" and t[name] or nil
end

local function Pass(ok, ...)
	if ok then
		return ...
	end
	return nil
end

-- fn(...) guarded: all its results, nil when it is missing or raised
local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	return Pass(pcall(fn, ...))
end

local function MJ(name, ...)
	return Call(API("C_MountJournal", name), ...)
end

local function PJ(name, ...)
	return Call(API("C_PetJournal", name), ...)
end

local function TB(name, ...)
	return Call(API("C_ToyBox", name), ...)
end

local function TBI(name, ...)
	return Call(API("C_ToyBoxInfo", name), ...)
end

local function TC(name, ...)
	return Call(API("C_TransmogCollection", name), ...)
end

local function TS(name, ...)
	return Call(API("C_TransmogSets", name), ...)
end

local function Global(name, ...)
	return Call(rawget(_G, name), ...)
end

-- a plain true (a secret, nil or false: false)
local function Yes(v)
	return Safe.Value(v) == true
end

-- a plain number or string id (a secret: nil; never passed back to the game's calls)
local function Id(v)
	v = Safe.Value(v)
	local t = type(v)
	return (t == "number" or t == "string") and v or nil
end

local function EnumOf(group, key, fallback)
	local E = rawget(_G, "Enum")
	local t = E and E[group]
	local v = t and t[key]
	return type(v) == "number" and v or fallback
end

-- the game window's own sounds, through MelloUI's one player of the game's kits (Custom Sounds swaps them as any)
local function Sound(kit)
	local k = rawget(_G, "SOUNDKIT")
	local id = k and k[kit]
	if id then
		MelloUI:PlayGameSound(id)
	end
end

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background; the sketch's places,
-- coll_sketch.py layout A, a1 .. a3; the stage's parts the Character page's own)
--------------------------------------------------------------------------------

local ART = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local L = {
	FLY = ART .. "flyout.tga", FLY_W = 512,
	STARS = ART .. "stars.tga",
	ITALIC = "Interface\\AddOns\\MelloUI\\Media\\Fonts\\Alegreya\\Alegreya-Italic.ttf",
	GIFT = "Interface\\Icons\\Item_Shop_GiftBox01",
	QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark",
	SLOT = { 0, 98, 87, 176 },                                  -- the flyout's slot frame (the stage's picture, a look)
	TITLE = { 560, 150, 910, 206 }, SEARCH = { 920, 157, 1250, 201 },
	-- the stage (the Character spread's alcove)
	PLATE = { 220, 224, 565, 264 },                             -- the name plate over the arch
	MODEL = { 238, 296, 548, 832 },                             -- the arch and its pedestal (Appearances: you dressed)
	BIG_MODEL = { 140, 290, 640, 870 },                         -- the big stage's arch and pedestal (a mount, a pet)
	PET_FEET = 798,                                             -- the pedestal's top, its middle: where a pet stands
	PEDESTAL_TOP = { 117, 764, 663, 848 },                      -- its painted ellipse (left, back, right, front): seen
	                                                            -- from asin(84 / 546), 8.8 degrees above
	TURN = { { 299, 273, 349, 321 }, { 368, 273, 418, 321 }, { 437, 273, 487, 321 } },
	TURN_STEP = math.pi / 8,
	NOTURN = { 290, 266, 497, 329 }, NOTURN_AT = { 1488, 16 },  -- the arch's top without the turn buttons (the Toy
	STAGE_CANVAS = { 2048, 1024 },                              -- Box's), on the stage art's empty part
	COL_L = { 126, 199 }, COL_R = { 578, 651 },                -- Appearances' slots
	ROWS_Y = { { 282, 349 }, { 362, 423 }, { 435, 497 }, { 509, 571 }, { 583, 643 }, { 655, 715 }, { 727, 791 },
		{ 804, 866 } },
	FOOT = { { 215, 829, 295, 902 }, { 315, 829, 395, 902 }, { 417, 829, 500, 902 }, { 520, 829, 570, 902 } },
	PILLAR_EDGE = 0.07,
	SHOWN = { 321, 470, 461, 600 },                             -- a toy's picture on the big stage
	SHOWN_TEXT = { 241, 622, 541, 720 }, SHOWN_CD = { 241, 726, 541, 750 },
	STAGE_NOTE = { 258, 640, 528, 720 },
	-- the right page
	RX = 760, RX1 = 1240, MID_R = 1003,
	COUNT = { 860, 266, 1146, 294 },
	FILTER = { 1092, 300, 1240, 338 },
	LIST = { x = 746, y = 352, w = 508, rows = 15, groove = { 1258, 352, 1270, 832 } },
	ROW_H = 62, ROW_ICON = 44, ROW_NAME_X = 66, LORE_W = 400,
	SHOWCHAR = { 781, 878 }, ACT = { 1060, 856, 1240, 900 },
	EMPTY = { 780, 520, 1226, 640 },
	-- the toys' pages: two to a row, six rows
	GRID = { x = 760, y = 352, cols = 2, colw = 250, rowh = 74, per = 12, icon = 46 },
	PAGER = { 900, 878 }, ARROW_W = 34, ARROW_H = 56, ARROW_GAP = 96,
	-- Appearances: Items / Sets, the filter, the looks three to a row
	ITEMS_BTN = { 760, 262, 890, 302 }, SETS_BTN = { 898, 262, 1028, 302 }, LOOK_FILTER = { 1092, 262, 1240, 300 },
	TILES = { x = 790, y = 342, w = 118, h = 136, gx = 44, gy = 28, cols = 3, rows = 3 },
	LOOK_PAGER = { 1003, 880 },
	SETS = { x = 746, y = 330, w = 508, rows = 15, groove = { 1258, 330, 1270, 832 } },
	VARIANT = { 760, 856, 1040, 896 },
	STAR = 20, DIM_A = 0.47, WHEEL = 1, LORE_SIZE = 13,
}
Page.L = L   -- (the tests)

local TEXT = {
	collections = "Collections", mounts = "Mounts", pets = "Pet Journal", toys = "Toy Box",
	appearances = "Appearances", items = "Items", sets = "Sets", filter = "Filter", search = "Search",
	totalMounts = "Total Mounts", totalPets = "Total Pets", totalToys = "Total Toys",
	totalPetsTip = "Total number of pets owned.",
	mount = "Mount", dismount = "Dismount", unwrap = "Unwrap", summon = "Summon", dismiss = "Dismiss", use = "Use",
	summoned = "Summoned", notCollected = "Not collected", horde = "Horde only", alliance = "Alliance only",
	steady = "Steady Flight Only", new = "NEW", showCharacter = "Show Character",
	mountTip = "Summons or dismisses your selected mount.", unwrapMountTip = "Open to receive your new mount.",
	petTip = "Summons or dismisses your selected pet.", unwrapPetTip = "Open to receive your new pet.",
	setFavorite = "Set Favorite", removeFavorite = "Remove Favorite",
	noMounts = "You can learn riding and obtain a mount from your riding trainer.",
	noPet = "Select a pet from the list on the left.", noTradable = "This pet is not tradeable.", unique = "Unique",
	collected = "Collected", notCollectedF = "Not Collected", unusable = "Unusable", usableOnly = "Usable Only",
	type = "Type", sources = "Sources", expansion = "Expansion", checkAll = "Check All", uncheckAll = "Uncheck All",
	reset = "Reset to default", back = "Back",
	page = "Page %d / %d", cooldown = "Cooldown: %s",
	class = "Class",
	turnLeft = "Rotate Left", turnRight = "Rotate Right", resetView = "Reset Position",
	fightToys = "Not in a fight: the toys shown stay until it ends. Click a toy itself to use it.",
	useFight = "In a fight: click the toy itself.", toyHint = "Hover over a toy to see it here.",
	noToys = "No toys found.", noLooks = "No appearances found.",
	weapon = "Weapon type", slotNone = "Nothing to show for this slot.",
	setsNone = "No sets found.", variant = "Variant", setPieces = "%d/%d",
	favWarn = "Favoriting this appearance will make the item in your inventory non-refundable and non-tradeable.\nDo you wish to continue?",
	transmogAs = "Transmogrify as:", lookTip = "Visit a Transmogrifier to apply this appearance to your outfit.",
	pvE = "PvE", pvP = "PvP", limited = "Limited Time Set",
	pickPet = "Pick a pet in the list.", notAvailable = "Not available on your character.",
}
Page.TEXT = TEXT

-- the ribbons: key, icon (the game's own side tabs' pictures), the title's global and English
local RIBBON = {
	mounts = { "Interface\\Icons\\INV_Horse3Saddle008_Chestnut", "MOUNTS", TEXT.mounts },
	pets = { "Interface\\Icons\\INV_ArfusPet_Classic", "PET_JOURNAL", TEXT.pets },
	toys = { "Interface\\Icons\\INV_SideTab_ToyBox_c60", "TOY_BOX", TEXT.toys },
	appearances = { "Interface\\Icons\\UI_Transmog_ShowEquippedGear", "WARDROBE", TEXT.appearances },
}
local ALL_VIEWS = { "mounts", "pets", "toys", "appearances" }
-- the game's tabs by number (its fourth, Heirlooms, is not a part of Forever)
local VIEW_OF = { [1] = "mounts", [2] = "pets", [3] = "toys", [5] = "appearances" }
local VIEWS = {}   -- the views shown now ("only show collected items": those with something in them): ShownViews
Page.VIEWS = VIEWS
Page.ALL_VIEWS = ALL_VIEWS

-- the twenty spots of the stage: the Character page's slots, its left column, its right column, its foot
local SPOTS = {}
for i = 1, 8 do
	SPOTS[i] = { "L", i }
	SPOTS[8 + i] = { "R", i }
end
for i = 1, 4 do
	SPOTS[16 + i] = { "F", i }
end

local function SpotRect(i)
	local s = SPOTS[i]
	if s[1] == "F" then
		local r = L.FOOT[s[2]]
		return r[1], r[2], r[3], r[4]
	end
	local col = s[1] == "L" and L.COL_L or L.COL_R
	local y = L.ROWS_Y[s[2]]
	return col[1], y[1], col[2], y[2]
end
Page.SpotRect = SpotRect

-- Appearances' slots on the spots, as the Character page has them (the game's transmog slot names; a spot with none
-- is empty: neck, rings, trinkets)
local LOOK_SLOTS = { [1] = "HEAD", [3] = "SHOULDER", [4] = "BACK", [5] = "CHEST", [6] = "BODY", [7] = "TABARD",
	[8] = "WRIST", [9] = "HANDS", [10] = "WAIST", [11] = "LEGS", [12] = "FEET", [17] = "MAINHAND",
	[18] = "SECONDARYHAND", [19] = "RANGED" }
-- the inventory slot names (GetInventorySlotInfo) and the slot's own text
local SLOT_INV = { HEAD = { "HeadSlot", "HEADSLOT", "Head" }, SHOULDER = { "ShoulderSlot", "SHOULDERSLOT", "Shoulders" },
	BACK = { "BackSlot", "BACKSLOT", "Back" }, CHEST = { "ChestSlot", "CHESTSLOT", "Chest" },
	BODY = { "ShirtSlot", "SHIRTSLOT", "Shirt" }, TABARD = { "TabardSlot", "TABARDSLOT", "Tabard" },
	WRIST = { "WristSlot", "WRISTSLOT", "Wrist" }, HANDS = { "HandsSlot", "HANDSSLOT", "Hands" },
	WAIST = { "WaistSlot", "WAISTSLOT", "Waist" }, LEGS = { "LegsSlot", "LEGSSLOT", "Legs" },
	FEET = { "FeetSlot", "FEETSLOT", "Feet" }, MAINHAND = { "MainHandSlot", "MAINHANDSLOT", "Main Hand" },
	SECONDARYHAND = { "SecondaryHandSlot", "SECONDARYHANDSLOT", "Off Hand" },
	RANGED = { "RangedSlot", "RANGEDSLOT", "Ranged" } }
Page.LOOK_SLOTS, Page.SLOT_INV = LOOK_SLOTS, SLOT_INV

--------------------------------------------------------------------------------
-- the data
--------------------------------------------------------------------------------

-- view: the ribbon shown (the book's own, never the game's petJournalTab); mount: the picked mount's id; pet: the picked
-- pet (an owned pet's GUID, or "s<species>" for one not owned); toy, toyPage, toyHover; look: Items or
-- Sets ("items" | "sets"), its slot, its category, page, the picked look (visual id) and set; search[view]: the text
-- typed for that view (the client keeps one search per journal)
local D = { view = "mounts", toyPage = 1, search = {},
	look = { mode = "items", slot = "HEAD", page = 1, weapon = {} } }
Page.D = D
-- the lists read: mounts, pets (rows for Book.Tree), toys (ids in order), looks, sets; toyIds: the Toy Box's
-- snapshot drawn (kept in a fight: the secure buttons hold their toys)
local C = { mounts = {}, pets = {}, toys = {}, looks = {}, sets = {}, toyIds = {} }
Page.C = C
local P = { ribbons = {}, spots = {}, tiles = {}, grid = {}, arrows = {} }
Page.parts = P
local mountList, petList, setList   -- the Book.Tree lists

local function Saved()
	return Book.M and Book.M.db
end

-- Show Character: the book's own (the game's is the CVar mountJournalShowPlayer, whose change its window answers)
local function ShowRider()
	local db = Saved()
	if db and db.collRider ~= nil then
		return db.collRider and true or false
	end
	return true
end
Page.ShowRider = ShowRider

local function InFight()
	return InCombatLockdown() and true or false
end

--------------------------------------------------------------------------------
-- the book's pieces: the Guild page's (its Kit: texts, plates, chips, slot rims), the Spellbook's (page arrows, the
-- tray, the ribbons), the Reputation page's (the tick)
--------------------------------------------------------------------------------

local K   -- the Guild page's Kit (made with the page)
local Tree = Book.Tree
local INK = { green = { 0.133, 0.376, 0.118 }, red = { 0.55, 0.10, 0.08 }, orange = { 0.77, 0.47, 0.07 },
	grey = { 0.46, 0.42, 0.37 }, light = { 0.94, 0.88, 0.74 }, faint = { 0.74, 0.67, 0.55 } }
Page.INK = INK

local function Texture(parent, layer, sub)
	return parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
end

local function Spells()
	return Book.Pages.spellbook and Book.Pages.spellbook.Shared
end

local function Paint(fs, c)
	fs:SetTextColor(c[1], c[2], c[3])
end

local function Refocus(first)
	local g = rawget(MelloUI, "Gamepad")
	if g and g.Refocus then
		g.Refocus(first)
	end
end

-- the favourite star: the book's stamped emblem (gold when starred)
local function Star(tex, on)
	tex:SetTexture(L.STARS)
	tex:SetTexCoord(on and 0.5 or 0, on and 1 or 0.5, 0, 1)
end

-- an icon cut to a slot's shape from its middle (the painted slots are a little wider than tall), its own painted
-- edge trimmed as the game's buttons trim it
local function Crop(tex, aspect)
	local e = L.PILLAR_EDGE
	local h = (1 - 2 * e) / max(aspect, 1)
	local w = (1 - 2 * e) * min(aspect, 1)
	tex:SetTexCoord(0.5 - w / 2, 0.5 + w / 2, 0.5 - h / 2, 0.5 + h / 2)
end

-- the flyout's slot frame on a texture (a look's frame, the stage's picture)
local function SlotFrame(t)
	t:SetTexture(L.FLY)
	local s, w = L.SLOT, L.FLY_W
	t:SetTexCoord(s[1] / w, s[3] / w, s[2] / w, s[4] / w)
end

-- the look of a thing not collected (grey, faint) or not usable now (the red look), else plain
local function IconLook(t, how)
	t:SetDesaturated(how == "grey" or how == "red")
	if how == "grey" then
		t:SetVertexColor(1, 1, 1)
		t:SetAlpha(0.4)
	elseif how == "red" then
		t:SetVertexColor(0.9, 0.35, 0.35)
		t:SetAlpha(0.8)
	else
		t:SetVertexColor(1, 1, 1)
		t:SetAlpha(1)
	end
end

-- the book's tick box (the tray's box) with its middle at cx, cy (picture px), its label after it to x1
local Tick
do
	local function Tick_OnClick(self)
		local on = not self.checked
		if self.onClick and self.onClick(on, self) ~= false then
			MelloUI:PlayUISound(on and "check_on" or "check_off")
		end
	end

	function Tick(parent, cx, cy, x1, label, onClick)
		local o = CreateFrame("Button", nil, parent)
		o:SetFrameLevel(parent:GetFrameLevel() + 4)
		local s = 22
		local k, h = s / 46, s / 2
		o.off = Tree.Atlas(o, "boxOff", "ARTWORK", 1)
		o.box = Texture(o, "ARTWORK", 0)
		local S = Spells()
		if S and S.Art then
			S.Art(o.box, "box")
		end
		o.tick = Tree.Atlas(o, "tick", "ARTWORK", 2)
		o.label = K.Text(o, "GameFontHighlightSmall", "ink")
		o.label:SetText(label or "")
		Book.Rect(o, cx - h - 2, cy - h - 2, x1, cy + h + 2)
		Book.Rect(o.off, cx - h, cy - h, cx + h, cy + h)
		Book.Rect(o.box, cx - h - 6 * k, cy - h - 2 * k, cx - h + 50 * k, cy - h + 52 * k)
		Book.Rect(o.tick, cx - 14 * k, cy - 13.5 * k, cx + 14 * k, cy + 11.5 * k)
		Book.Rect(o.label, cx + h + 8, cy - 12, x1, cy + 12)
		o.onClick = onClick
		Perf.SetScript(o, "OnClick", Tick_OnClick)
		return o
	end
end
Page.Tick = Tick

-- a button the game keeps off now: faded, its reason in its tooltip
local function SetOff(b, on, why)
	on = on and true or false
	b:SetEnabled(on)
	if b.origTip == nil then
		b.origTip = { b.tipTitle or false, b.tipLine or false }
	end
	if not on and why then
		b.tipTitle = b.tipTitle or (b.text and b.text:GetText())
		b.tipLine = why
	else
		b.tipTitle, b.tipLine = b.origTip[1] or nil, b.origTip[2] or nil
	end
end

-- a plate button's label (Book.Button's) and its tooltip title with it
local function Label(b, text)
	if b.text then
		b.text:SetText(text)
	end
	b.tipTitle = text
	if b.origTip then
		b.origTip[1] = text
	end
end

local function ShowTip(owner, fill)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	local ok = pcall(fill)
	if ok then
		GameTooltip:Show()
	else
		GameTooltip_Hide()
	end
end

local function Linked(link)
	if type(link) == "string" and link ~= "" then
		K.LinkInChat(link)
		return true
	end
	return false
end

-- the cooldown of an item (a toy's), its numbers handed to the widget as they come (they may be
-- secret: never measured)
local function ItemCooldown(cd, itemID)
	local start, duration
	local info = Call(API("C_Spell", "GetItemCooldown"), itemID)
	if type(info) == "table" then
		start, duration = info.startTime, info.duration
	end
	if start == nil then
		start, duration = Call(API("C_Container", "GetItemCooldown"), itemID)
	end
	if start == nil or not pcall(cd.SetCooldown, cd, start, duration) then
		cd:Clear()
	end
end

-- a cooldown's time left as text ("2 min"), or nil (a secret: nil)
local function CooldownLeft(itemID)
	local s = rawget(_G, "C_Container")
	if not (s and s.GetItemCooldown) then
		return nil
	end
	local ok, start, duration = pcall(s.GetItemCooldown, itemID)
	start, duration = ok and Safe.Finite(start), ok and Safe.Finite(duration)
	if not (start and duration) or duration <= 1.5 then
		return nil
	end
	local left = start + duration - GetTime()
	if left <= 0 then
		return nil
	end
	local fmt = rawget(_G, "SecondsToTime")
	return type(fmt) == "function" and fmt(left, false, true) or ("%d s"):format(left)
end

--------------------------------------------------------------------------------
-- the menus: one tray (the Spellbook's options tray, its cog put away) for every plate's list
--------------------------------------------------------------------------------

local menu = { rows = {}, at = { 0, 0, 0, 1 } }
Page.menu = menu   -- (the tests)

local function OpenMenu(x0, y0, x1, rows, from, cols, again)
	local T = P.menu
	if not T then
		return
	end
	menu.from, menu.again = from, again
	menu.at[1], menu.at[2], menu.at[3], menu.at[4] = x0, y0, x1, cols or 1
	wipe(menu.rows)
	for i, r in ipairs(rows) do
		menu.rows[i] = r
	end
	if #menu.rows == 0 then
		return
	end
	if T.frame:IsShown() then
		T.Draw()
	else
		T.Open(true)
	end
end
Page.OpenMenu = OpenMenu

local function CloseMenu()
	if P.menu and P.menu.frame:IsShown() then
		P.menu.frame:Hide()
	end
end
Page.CloseMenu = CloseMenu

-- a menu at a control (a row's right click, a plate's list): under it, on the right page or the left; again() builds
-- it anew after a tick (its rows read what the game holds now)
local function MenuAt(from, rows, x0, y0, x1, cols, again)
	if not x0 then
		x0, y0, x1 = L.RX + 120, 340, L.RX1
	end
	OpenMenu(x0, y0, x1, rows, from, cols, again)
end

--------------------------------------------------------------------------------
-- the stage: a mount or a pet in the game's own model scene (you on the mount), you wearing a look, or a toy's
-- picture on the pedestal; the name on the plate; the three brass buttons turn it and set it back
--------------------------------------------------------------------------------

local Stage = { rotation = 0, zoom = 0 }
Page.Stage = Stage

local function Const(name, fallback)
	local v = rawget(_G, name)
	return type(v) == "number" and v or fallback
end

-- a plain model turned by a drag, zoomed by the wheel (the Character page's hero: the looks, and the mounts and pets
-- where the game's model scene cannot be made)
do
	local function Model_OnUpdate(self)
		local x = GetCursorPosition()
		if self.dragX then
			Stage.rotation = Stage.rotation + (x - self.dragX) / 120
			self:SetRotation(Stage.rotation)
		end
		self.dragX = x
	end

	local function Model_OnMouseDown(self, button)
		if button == "LeftButton" then
			self.dragX = nil
			self:SetScript("OnUpdate", Model_OnUpdate)
		end
	end

	local function Model_OnMouseUp(self)
		self:SetScript("OnUpdate", nil)
		self.dragX = nil
	end

	local function Model_OnWheel(self, delta)
		Stage.zoom = max(0, min(0.9, Stage.zoom + delta * 0.1))
		self:SetPortraitZoom(Stage.zoom)
	end

	function Stage.Plain(kind, r)
		local m = CreateFrame(kind, nil, P.stage)
		Book.Rect(m, r[1], r[2], r[3], r[4])
		m:SetFrameLevel(P.stage:GetFrameLevel() + 1)
		m:EnableMouse(true)
		m:EnableMouseWheel(true)
		m:SetScript("OnMouseDown", Model_OnMouseDown)
		m:SetScript("OnMouseUp", Model_OnMouseUp)
		m:SetScript("OnHide", Model_OnMouseUp)
		m:SetScript("OnMouseWheel", Model_OnWheel)
		m:Hide()
		return m
	end
end

-- the game's model scene (its wrapped present and its unwrap included), made the first time a mount or a pet shows;
-- on the big stage
function Stage.Scene()
	if Stage.scene == nil and P.stage then
		local ok, s = pcall(CreateFrame, "ModelScene", nil, P.stage, "WrappedAndUnwrappedModelScene")
		Stage.scene = ok and s or false
		if ok and s then
			Book.Rect(s, L.BIG_MODEL[1], L.BIG_MODEL[2], L.BIG_MODEL[3], L.BIG_MODEL[4])
			s:SetFrameLevel(P.stage:GetFrameLevel() + 1)
			s:Hide()
		end
	end
	return Stage.scene or nil
end

function Stage.Flat()
	Stage.flat = Stage.flat or Stage.Plain("PlayerModel", L.BIG_MODEL)
	return Stage.flat
end

function Stage.Dress()
	if not Stage.dress then
		Stage.dress = Stage.Plain("DressUpModel", L.MODEL)
		Book.OnDais(Stage.dress, L.MODEL[1], L.MODEL[2], L.MODEL[3], L.MODEL[4])
	end
	return Stage.dress
end

-- one of the stage's parts shown, the others hidden ("scene", "flat", "dress", "pic" or nil)
function Stage.Use(mode)
	Stage.mode = mode
	if Stage.scene then
		Stage.scene:SetShown(mode == "scene")
	end
	if Stage.flat then
		Stage.flat:SetShown(mode == "flat")
	end
	if Stage.dress then
		Stage.dress:SetShown(mode == "dress")
	end
	P.pic:SetShown(mode == "pic")
	-- (the Toy Box: a toy is a picture, nothing to turn; its arch painted without the buttons, a toy picked or not)
	local toys = mode == "pic" or D.view == "toys"
	P.noTurn:SetShown(toys)
	for _, b in ipairs(P.turns) do
		b:SetShown(not toys)
	end
end

local function Actor(s)
	local ok, a = pcall(s.GetActorByTag, s, "unwrapped")
	return ok and a or nil
end

local function Blend(actor, none)
	local E = rawget(_G, "Enum")
	local op = E and E.ModelBlendOperation
	if op then
		pcall(actor.SetAnimationBlendOperation, actor, none and op.None or op.Anim)
	end
end

local function NativeForm()
	local util = rawget(_G, "PlayerUtil")
	return util and util.ShouldUseNativeFormInModelScene and Yes(Call(util.ShouldUseNativeFormInModelScene)) or false
end

-- a mount (MountJournal_UpdateMountDisplay): its display (or its first one), self-mounts in their own idle, you on it
-- unless the mount forbids it or Show Character is off; the camera set back for another mount (force: anyway)
function Stage.Mount(id, force)
	local display, _, _, isSelf, _, sceneID, animID, kitID, noRider = MJ("GetMountInfoExtraByID", id)
	if not display then
		local all = MJ("GetMountAllCreatureDisplayInfoByID", id)
		display = type(all) == "table" and all[1] and all[1].creatureDisplayID or nil
	end
	local fanfare = Yes(MJ("NeedsFanfare", id))
	local s = sceneID and Stage.Scene()
	if s then
		local ok = pcall(function()
			if force or Stage.shown ~= "m" .. id then
				s:TransitionToModelSceneID(sceneID, Const("CAMERA_TRANSITION_TYPE_IMMEDIATE", 1),
					Const("CAMERA_MODIFICATION_TYPE_DISCARD", 1), true)
			end
			s:PrepareForFanfare(fanfare)
			local actor = Actor(s)
			if actor then
				actor:SetModelByCreatureDisplayID(display, true)
				Blend(actor, isSelf)
				actor:SetAnimation(isSelf and 618 or 0)
				s:AttachPlayerToMount(actor, animID, isSelf, (noRider or not ShowRider()) and true or false, kitID,
					NativeForm())
				pcall(Stage.Ground.Watch, s, actor, sceneID)
			end
		end)
		if ok then
			Stage.shown = "m" .. id
			Stage.Use("scene")
			return
		end
	end
	local f = Stage.Flat()
	if display then
		pcall(f.SetDisplayInfo, f, display)
	end
	Stage.shown = "m" .. id
	Stage.Use(display and "flat" or nil)
end

-- (the user, 2026-12-06: "pets need to be standing on the platform") A pet's scene frames it as the game's card does,
-- in the card's middle; on the stage it stands on the pedestal. Once its model is loaded and sized (the actor's size
-- callback, as the game's party pose screen lays its shadows), the camera's target is moved straight up or down (its
-- turn and zoom kept, so the turn buttons still turn it where it stands) until the pet's feet -- its place, where the
-- game stands a model -- fall on the pedestal's top (L.PET_FEET), and the camera tilted to see them as the
-- pedestal is painted, from L.PEDESTAL_TOP's angle. The feet are measured as the game measures them
-- (Transform3DPointTo2D: the screen's pixels from the scene's bottom left, checked by the camera's target falling in the
-- scene's middle); the first move worked out from the camera's place and field of view, then corrected by what the
-- scene answers. A scene that answers nothing usable: the pet stays where its camera put it
do
	local Ground = { TRIES = 3, NEAR = 0.004, FAR = 25, TILTS = 3, LEVEL = math.rad(0.25) }
	Stage.Ground = Ground

	local function N(...)
		local ok, a, b, c = pcall(...)
		if not ok then
			return nil
		end
		return Safe.Finite(a), Safe.Finite(b), Safe.Finite(c)
	end

	-- the bottom of the actor's bounding box (a vector or six numbers, by client)
	local function Bottom(actor)
		local ok, a, b, c, _, _, f = pcall(actor.GetActiveBoundingBox, actor)
		if not ok then
			return nil
		end
		if type(a) == "table" then
			return Safe.Finite(a.z), type(b) == "table" and Safe.Finite(b.z) or nil
		end
		return Safe.Finite(c), Safe.Finite(f)
	end

	-- the model's feet in the world: its place, where the game stands a model on the ground (`top`: its box's top, its
	-- place as it is and the box by its scale). (The user's dump and screenshot, 2026-12-06, the lines on the stage: the
	-- Mini Diablo, place z 2.5, scale 2.222, box 0.0138 to 3.1151, drawn from z 2.53 to 9.42 -- its ears where 2.5 +
	-- 3.1151 x 2.222 falls; the place scaled too, the first reckoning here, put its feet 3 units high: "the Pets are too
	-- far down now". Then the box's floor by its scale: right for the Mini Diablo, its floor at its place, but the
	-- Sprite Darter Hatchling sank into the pedestal and the mounts stood on its front edge, "the mounts are too far
	-- down": a box floored above the place, the model drawn under its floor)
	function Ground.Feet(actor, top)
		local low, high = Bottom(actor)
		local x, y, z = N(actor.GetPosition, actor)
		local k = N(actor.GetScale, actor)
		if not (low and high and x and y and z and k) or high - low <= 0 or k <= 0 then
			return nil   -- (not loaded yet: an empty box)
		end
		return x, y, top and z + high * k or z
	end

	-- the scene's pet ("unwrapped", Actor): its useCenterForOriginZ in the scene's own data, as the game's ModelSceneMixin
	-- reads it (the actor has a setter for it and no getter), for the dump alone. (Taken as the pet drawn round its box's
	-- middle for the sunk Sprite Darter Hatchling, 2026-12-06, it lifted every pet half its height: the user's
	-- screenshots, the pets in the arch's middle -- the flag is set and the game draws them from their box's floor all
	-- the same, the Mini Diablo's ears where the uncentred box puts them)
	function Ground.Centred(sceneID)
		local info = rawget(_G, "C_ModelInfo")
		local ok, centred = pcall(function()
			local _, _, actors = info.GetModelSceneInfoByID(sceneID)
			for _, id in ipairs(actors) do
				local a = info.GetModelSceneActorInfoByID(id)
				if type(a) == "table" and a.scriptTag == "unwrapped" then
					return a.useCenterForOriginZ == true
				end
			end
			return false
		end)
		return ok and centred == true
	end

	-- the angle the camera looks down at a point, from its place (radians; nil: unread)
	function Ground.Down(s, fx, fy, fz)
		local px, py, pz = N(s.GetCameraPosition, s)
		if not px then
			return nil
		end
		return math.atan2(pz - fz, math.sqrt((px - fx) ^ 2 + (py - fy) ^ 2))
	end

	-- the angle the pedestal is painted from: its top's ellipse, as deep for as wide (a circle seen from above that much)
	function Ground.View()
		local p = L.PEDESTAL_TOP
		return math.asin((p[4] - p[2]) / (p[3] - p[1]))
	end

	-- where the feet fall, as a part of the stage's height from its top (nil: the scene's answer is not one we can read)
	function Ground.Where(s, cam, fx, fy, fz)
		local tx, ty, tz = N(cam.GetDerivedTarget, cam)
		local h, es = N(s.GetHeight, s), N(s.GetEffectiveScale, s)
		if not (tx and h and es) or h <= 0 then
			return nil
		end
		local _, cy = N(s.Transform3DPointTo2D, s, tx, ty, tz)
		local _, uy = N(s.Transform3DPointTo2D, s, tx, ty, tz + 1)
		local _, y = N(s.Transform3DPointTo2D, s, fx, fy, fz)
		if not (cy and uy and y) or uy == cy then
			return nil
		end
		-- the measure: the screen's pixels (the party pose's), else the scene's own units (the shop's); the target in
		-- the middle tells which
		for _, H in ipairs({ h * es, h }) do
			if math.abs(cy - H / 2) <= H * 0.05 then
				local up = uy > cy and 1 or -1
				return 0.5 - up * (y - cy) / H
			end
		end
		return nil
	end

	-- the first move: the camera's own place, forward, up and field of view (taken as the height's), the target's
	-- move upward dz that brings the feet to `want`
	function Ground.Guess(s, fx, fy, fz, want)
		local px, py, pz = N(s.GetCameraPosition, s)
		local ax, ay, az = N(s.GetCameraForward, s)
		local bx, by, bz = N(s.GetCameraUp, s)
		local fov = N(s.GetCameraFieldOfView, s)
		if not (px and ax and bx and fov) or fov <= 0 then
			return nil
		end
		local vx, vy, vz = fx - px, fy - py, fz - pz
		local depth, high = vx * ax + vy * ay + vz * az, vx * bx + vy * by + vz * bz
		local slope = (0.5 - want) * 2 * math.tan(fov / 2)
		local d = bz - slope * az
		if depth <= 0 or math.abs(d) < 1e-6 then
			return nil
		end
		return (high - slope * depth) / d
	end

	function Ground.Fit(s, actor)
		local ok, cam = pcall(s.GetActiveCamera, s)
		if not (ok and cam and cam.GetTarget and cam.SetTarget) or Stage.scene ~= s then
			return false
		end
		local fx, fy, fz = Ground.Feet(actor)
		if not (fx and N(cam.GetTarget, cam)) then
			return false
		end
		local want = (L.PET_FEET - L.BIG_MODEL[2]) / (L.BIG_MODEL[4] - L.BIG_MODEL[2])
		-- (the user, 2026-12-06, after the first fit: "the Pets are too far down now") the camera glides -- its zoom, turn
		-- and tilt eased over frames from the last pet's (OrbitCameraMixin: UpdateCameraOrientationAndPosition reads the
		-- interpolated ones) -- so it is settled first and at each step: what is measured is where it comes to rest
		local function Settle()
			pcall(cam.SnapAllInterpolatedValues, cam)
			pcall(s.SynchronizeActiveCamera, s)
		end
		local last = { want = want, tilts = 0 }
		Ground.last = last
		-- (the user, 2026-12-06, a mount with its rider "left of its middle": a mount's scene aims beside the mount) the
		-- target set over the feet, so the model stands in the stage's middle and turns where it stands (the target's
		-- zoom offset, the derived target's, allowed for)
		local bx, by, bz = N(cam.GetTarget, cam)
		local dx, dy = N(cam.GetDerivedTarget, cam)
		if dx and (math.abs(dx - fx) > 1e-3 or math.abs(dy - fy) > 1e-3) then
			cam:SetTarget(bx + fx - dx, by + fy - dy, bz)
		end
		-- the target's height that sets the feet on `want`, from where it stands now
		local function Height()
			local tx, ty, tz = N(cam.GetTarget, cam)
			local function At(dz)
				dz = max(-Ground.FAR, min(Ground.FAR, dz))
				cam:SetTarget(tx, ty, tz + dz)
				Settle()
				local f = Ground.Where(s, cam, fx, fy, fz)
				last.dz, last.f, last.steps = dz, f, (last.steps or 0) + 1
				return dz, f
			end
			Settle()
			local f0 = Ground.Where(s, cam, fx, fy, fz)
			local guess = Ground.Guess(s, fx, fy, fz, want)
			last.f0, last.guess = f0, guess
			if not f0 then
				last.how = guess and "worked out (the scene's answer unreadable)" or "none"
				if guess then
					At(guess)   -- (no answer to check it by: the worked-out move alone)
				end
				return guess ~= nil
			end
			last.how = "measured"
			if math.abs(f0 - want) <= Ground.NEAR then
				return true
			end
			-- (the target up: the picture down, the feet lower on the stage)
			local a, fa = 0, f0
			local b, fb = At(guess or (want > f0 and 0.5 or -0.5))
			for _ = 1, Ground.TRIES do
				if not fb or math.abs(fb - want) <= Ground.NEAR or fb == fa then
					break
				end
				local c = b + (want - fb) * (b - a) / (fb - fa)
				a, fa = b, fb
				b, fb = At(c)
			end
			if not fb then
				At(guess or 0)
			end
			return true
		end
		if not Height() then
			return false
		end
		-- (the user, 2026-12-06, the pets on the pedestal: "almost", "probably because you changed the camera angle") a
		-- camera lifted to set a pet low on the stage sees it from above, far steeper than the pedestal is painted (the
		-- Mini Diablo's feet seen from 36 degrees, the pedestal from 9): the camera tilted until it sees the feet from the
		-- pedestal's angle (the tilt and the feet's lean in the picture add up), the height set again after each tilt
		local view = Ground.View()
		for _ = 1, Ground.TILTS do
			local down, pitch = Ground.Down(s, fx, fy, fz), N(cam.GetPitch, cam)
			if not (down and pitch and cam.SetPitch) or math.abs(down - view) <= Ground.LEVEL then
				break
			end
			cam:SetPitch(pitch + view - down)
			last.tilts = last.tilts + 1
			Height()
		end
		last.down, last.view = Ground.Down(s, fx, fy, fz), view
		return true
	end

	-- the pet's or the mount's actor (the user, 2026-12-06: "Place ... the Mount model ... onto the pedastal"): fitted
	-- once it is sized (and now, for a model already there); `sceneID` its scene's (the dump's)
	function Ground.Watch(s, actor, sceneID)
		pcall(actor.SetOnSizeChangedCallback, actor, function(a)
			local shown = Stage.shown
			if Stage.mode == "scene" and type(shown) == "string" and shown:match("^[pm]") then
				Ground.Fit(s, a)
			end
		end)
		Ground.actor, Ground.sceneID = actor, sceneID   -- (Book.StageDump's)
		Ground.Fit(s, actor)
	end

	-- the stage dump: what the stage's scene answers now, raw (a secret said so), and how the last fit went -- the pet on
	-- the stage first (the copy window opens)
	local function Raw(...)
		local out = {}
		for i = 1, select("#", ...) do
			local v = select(i, ...)
			if Safe.IsSecret and Safe.IsSecret(v) then
				out[i] = "secret"
			elseif type(v) == "table" and v.x ~= nil then
				out[i] = "(" .. Raw(v.x, v.y, v.z) .. ")"   -- (a vector: the bounding box's corners)
			elseif type(v) == "number" then
				out[i] = ("%.4f"):format(v)
			else
				out[i] = tostring(v)
			end
		end
		return table.concat(out, ", ")
	end
	local function Ask(obj, name, ...)
		local fn = obj and obj[name]
		if type(fn) ~= "function" then
			return "(no " .. name .. ")"
		end
		return Raw(select(2, pcall(fn, obj, ...)))
	end
	function Ground.Report()
		local s, actor = Stage.scene, Ground.actor
		local lines = { "stagedump: mode " .. tostring(Stage.mode) .. ", shown " .. tostring(Stage.shown) }
		if not s then
			lines[#lines + 1] = "no scene made yet"
			return lines
		end
		local cam = select(2, pcall(s.GetActiveCamera, s))
		lines[#lines + 1] = "scene: size " .. Ask(s, "GetSize") .. "; effective scale " .. Ask(s, "GetEffectiveScale")
			.. "; insets " .. Ask(s, "GetViewInsets") .. "; field of view " .. Ask(s, "GetCameraFieldOfView")
		lines[#lines + 1] = "camera: position " .. Ask(s, "GetCameraPosition") .. "; forward " .. Ask(s, "GetCameraForward")
			.. "; up " .. Ask(s, "GetCameraUp") .. "; right " .. Ask(s, "GetCameraRight")
		if type(cam) == "table" then
			lines[#lines + 1] = "orbit: target " .. Ask(cam, "GetTarget") .. "; derived " .. Ask(cam, "GetDerivedTarget")
				.. "; yaw " .. Ask(cam, "GetYaw") .. "; pitch " .. Ask(cam, "GetPitch") .. "; zoom " .. Ask(cam, "GetZoomDistance")
				.. "; panning " .. Raw(cam.panningXOffset, cam.panningYOffset)
			local tx, ty, tz = N(cam.GetDerivedTarget, cam)
			if tx then
				lines[#lines + 1] = "projected: target " .. Ask(s, "Transform3DPointTo2D", tx, ty, tz) .. "; a unit above it "
					.. Ask(s, "Transform3DPointTo2D", tx, ty, tz + 1)
			end
		end
		if actor then
			lines[#lines + 1] = "pet: position " .. Ask(actor, "GetPosition") .. "; scale " .. Ask(actor, "GetScale")
				.. "; box " .. Ask(actor, "GetActiveBoundingBox") .. "; loaded " .. Ask(actor, "IsLoaded")
				.. "; scene " .. tostring(Ground.sceneID) .. ", its useCenterForOriginZ " .. tostring(Ground.Centred(Ground.sceneID))
			local fx, fy, fz = Ground.Feet(actor)
			if fx then
				lines[#lines + 1] = "feet " .. Raw(fx, fy, fz) .. " projected " .. Ask(s, "Transform3DPointTo2D", fx, fy, fz)
					.. "; where now " .. Raw(type(cam) == "table" and Ground.Where(s, cam, fx, fy, fz))
			end
		end
		local last = Ground.last
		if last then
			lines[#lines + 1] = "last fit: " .. tostring(last.how) .. "; want " .. Raw(last.want) .. "; first " .. Raw(last.f0)
				.. "; worked out " .. Raw(last.guess) .. "; steps " .. Raw(last.steps) .. "; last move " .. Raw(last.dz)
				.. "; landed " .. Raw(last.f) .. "; tilts " .. Raw(last.tilts) .. "; the feet seen from "
				.. Raw(last.down and math.deg(last.down)) .. " degrees (the pedestal from " .. Raw(last.view and math.deg(last.view)) .. ")"
		end
		return lines
	end
	-- the dump's lines on the stage: where the game's projection puts the pet's feet and its box's top, to hold against
	-- the pet as it is drawn (the user's screenshot with them, 2026-12-06, found the feet's reckoning: Ground.Feet).
	-- Made at the first dump, gone after a minute and a half (time to shut the copy window), and with the scene (the
	-- user's picture: the line still across Appearances' model)
	local marks, marked = nil, 0
	-- (a line where the scene says the point falls: Ground.Where's part of the height from the top, its units and its
	-- way up read as the fit reads them)
	local function Line(i, s, cam, x, y, z)
		local m = marks[i]
		m:Hide()
		local f = x and Ground.Where(s, cam, x, y, z)
		local w, h = N(s.GetWidth, s), N(s.GetHeight, s)
		if not (f and w and h) then
			return "none"
		end
		m:ClearAllPoints()
		m:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", 0, (1 - f) * h - 1)
		m:SetSize(w, 2)
		m:Show()
		return Raw(f)
	end
	function Ground.Mark()
		local s, actor = Stage.scene, Ground.actor
		local ok, cam = pcall(s and s.GetActiveCamera, s)
		if not (s and actor and ok and type(cam) == "table" and Ground.Feet(actor)) then
			return "lines: no pet to mark"
		end
		if not marks then
			marks = { f = CreateFrame("Frame", nil, s) }
			for i, key in ipairs({ "selectedTrim", "text" }) do
				marks[i] = marks.f:CreateTexture(nil, "OVERLAY")
				W.Paint(marks[i], key)
			end
			Ground.marks = marks   -- (the tests)
		end
		marks.f:SetParent(s)
		marks.f:ClearAllPoints()
		marks.f:SetAllPoints(s)
		marks.f:SetFrameLevel(s:GetFrameLevel() + 5)
		marks.f:Show()
		local feet = Line(1, s, cam, Ground.Feet(actor))
		local top = Line(2, s, cam, Ground.Feet(actor, true))
		marked = marked + 1
		local mine = marked
		C_Timer.After(90, function()
			if marked == mine then
				marks.f:Hide()
			end
		end)
		return "lines (part of the stage's height from its top): the feet " .. feet .. " (gold); the box's top " .. top
			.. " (white)"
	end

	-- /run MelloUI.Book.StageDump() (the book's dumps are calls, as the pad's: no slash command of its own)
	function Book.StageDump()
		MelloUI:ClearLog()
		for _, line in ipairs(Ground.Report()) do
			MelloUI:Print("%s", line)
		end
		MelloUI:Print("%s", Ground.Mark())
		MelloUI:ShowLog("stagedump")
	end
end

-- a pet (PetJournal_UpdatePetCard): its species' scene, the camera kept between pets
function Stage.Pet(speciesID, displayID, fanfare, force)
	local sceneID = PJ("GetPetModelSceneInfoBySpeciesID", speciesID)
	local s = sceneID and Stage.Scene()
	if s and displayID then
		local ok = pcall(function()
			if force or Stage.shown ~= "p" .. displayID then
				s:TransitionToModelSceneID(sceneID, Const("CAMERA_TRANSITION_TYPE_IMMEDIATE", 1),
					Const("CAMERA_MODIFICATION_TYPE_MAINTAIN", 2), force and true or false)
				local actor = Actor(s)
				if actor then
					actor:SetModelByCreatureDisplayID(displayID)
					Blend(actor, true)
					actor:SetAnimation(0, -1)
					pcall(Stage.Ground.Watch, s, actor, sceneID)
				end
			end
			s:PrepareForFanfare(fanfare and true or false)
		end)
		if ok then
			Stage.shown = "p" .. displayID
			Stage.Use("scene")
			return
		end
	end
	local f = Stage.Flat()
	if displayID then
		pcall(f.SetDisplayInfo, f, displayID)
	end
	Stage.shown = displayID and "p" .. displayID or nil
	Stage.Use(displayID and "flat" or nil)
end

-- you wearing what you wear with one look over it (Items), or undressed in a whole set (Sets)
function Stage.Wear(sources, undress)
	local m = Stage.Dress()
	pcall(m.SetUnit, m, "player")
	if undress then
		pcall(m.Undress, m)
	end
	for _, id in ipairs(sources) do
		pcall(m.TryOn, m, id)
	end
	pcall(m.SetRotation, m, Stage.rotation)
	pcall(m.SetPortraitZoom, m, Stage.zoom)
	Stage.shown = nil
	Stage.Use("dress")
end

-- a toy's picture on the pedestal, its lines under it
function Stage.Picture(icon, line, cd, how)
	P.picIcon:SetTexture(icon or L.QUESTION)
	IconLook(P.picIcon, how)
	P.picText:SetText(line or "")
	P.picCd:SetText(cd or "")
	Stage.shown = nil
	Stage.Use("pic")
end

-- the name on the plate over the arch
function Stage.Name(text)
	P.plateText:SetText(text or "")
	Book.Fit(P.plateText, U(L.PLATE[3] - L.PLATE[1] - 40))
end

-- the unwrap (a new mount's or pet's present opened on the stage), then `done`
function Stage.Unwrap(done)
	local s = Stage.scene
	if s and Stage.mode == "scene" then
		local ok = pcall(s.StartUnwrapAnimation, s, done)
		if ok then
			return
		end
	end
	done()
end

-- the brass buttons: turn left, turn right (the scene's camera, or the plain model), back to the start
function Stage.Turn(step)
	if Stage.mode == "scene" and Stage.scene then
		local ok, cam = pcall(Stage.scene.GetActiveCamera, Stage.scene)
		if ok and cam and cam.HandleMouseMovement then
			pcall(cam.HandleMouseMovement, cam, Const("ORBIT_CAMERA_MOUSE_MODE_YAW_ROTATION", 1), step, true)
		end
		return
	end
	Stage.rotation = Stage.rotation + step
	local m = Stage.mode == "dress" and Stage.dress or Stage.mode == "flat" and Stage.flat
	if m then
		m:SetRotation(Stage.rotation)
	end
end

function Stage.Reset()
	Stage.rotation, Stage.zoom = 0, 0
	for _, m in ipairs({ Stage.flat, Stage.dress }) do
		if m then
			pcall(m.SetRotation, m, 0)
			pcall(m.SetPortraitZoom, m, 0)
		end
	end
	if Stage.scene and Stage.mode == "scene" then
		pcall(Stage.scene.Reset, Stage.scene)
		Stage.shown = nil
		if Page.Redraw then
			Page.Redraw(true)
		end
	end
end

--------------------------------------------------------------------------------
-- the spots: the twenty slots down the pillars and along the foot (Appearances: the gear slots, a set's pieces;
-- shown on its ribbon only).
-- An entry: { icon, star, how ("grey" | "red"), lit, cd (an item id), tip(owner), click(button),
-- drag(), toy (a toy's item id: its secure button uses it) }
--------------------------------------------------------------------------------

local Spot = {}
Page.Spot = Spot

function Spot.Draw(b, e)
	b.entry = e
	local on = e ~= nil
	b.icon:SetShown(on and e.icon ~= nil)
	b.star:SetShown(on and e.star or false)
	b.band:SetShown(on and e.lit or false)
	b.dim:SetShown(on and e.empty or false)
	if on and e.icon then
		b.icon:SetTexture(e.icon)
		IconLook(b.icon, e.how)
	end
	if on and e.cd then
		ItemCooldown(b.cd, e.cd)
	else
		b.cd:Clear()
	end
	b:EnableMouse(on and not e.inert or false)
end

local function Spot_OnClick(self, button)
	local e = self.entry
	if e and e.click then
		e.click(button, self)
	end
end

local function Spot_OnEnter(self)
	local e = self.entry
	if e and e.enter then
		e.enter(self)
	end
	if e and e.tip then
		ShowTip(self, function()
			e.tip(self)
		end)
	end
end

local function Spot_OnLeave(self)
	local e = self.entry
	if e and e.leave then
		e.leave(self)
	end
	GameTooltip_Hide()
end

local function Spot_OnDrag(self)
	local e = self.entry
	if e and e.drag then
		e.drag(self)
	end
end
Page.Spot_OnClick, Page.Spot_OnEnter = Spot_OnClick, Spot_OnEnter

--------------------------------------------------------------------------------
-- the grid: the Toy Box's tiles, two to a row on the right page. An entry: { icon, name, ink, sub, subInk, star,
-- how, lit, cd, glow, toy, tip, click, drag, enter }
--------------------------------------------------------------------------------

local Grid = {}
Page.Grid = Grid

function Grid.Place(i)
	local g = L.GRID
	local k = i - 1
	return g.x + (k % g.cols) * g.colw, g.y + floor(k / g.cols) * g.rowh
end

-- (a tile itself always shown: its secure cover is laid only over a shown part -- BookFight.lua; an empty one shows
-- nothing and takes no pointer)
function Grid.Draw(t, e)
	t.entry = e
	t.face:SetShown(e ~= nil)
	t:EnableMouse(e ~= nil)
	if not e then
		if t.cover and not InFight() then
			t.cover:SetAttribute("toy", nil)
			t.cover:SetAttribute("type1", "mellonone")
		end
		return
	end
	t.icon:SetTexture(e.icon or L.QUESTION)
	IconLook(t.icon, e.how)
	t.star:SetShown(e.star and true or false)
	t.band:SetShown(e.lit and true or false)
	t.glow:SetShown(e.glow and true or false)
	if e.glow then
		pcall(t.glow.SetAtlas, t.glow, "collections-newglow")
	end
	t.name:SetText(e.name or "")
	Paint(t.name, e.ink or INK.grey)
	if e.how == nil and not e.ink then
		Book.Ink(t.name, "ink")
	end
	t.sub:SetText(e.sub or "")
	if e.subInk then
		Paint(t.sub, e.subInk)
	else
		Book.Ink(t.sub, "faded")
	end
	local two = e.sub and e.sub ~= ""
	local x, y = Grid.Place(t.index)
	local g = L.GRID
	local nx = x + g.icon + 20
	-- (a name without a second line may take two lines, as the game's toy buttons wrap theirs; smaller only past
	-- that)
	local line = g.colw - g.icon - 34
	t.name:SetWordWrap(not two)
	t.name:SetMaxLines(two and 1 or 2)
	Book.Rect(t.name, nx, y + (two and 6 or -10), x + g.colw - 12, y + (two and 28 or 56))
	Book.Rect(t.sub, nx, y + 28, x + g.colw - 12, y + 46)
	Book.Fit(t.name, U(two and line or line * 1.8))
	if not two then
		-- (the words' breaks waste room the width can't see: smaller while the game still cuts it, down to 70 %)
		local fs = t.name
		local scale = Safe.Finite(fs:GetTextScale()) or 1
		local ok, cut = pcall(fs.IsTruncated, fs)
		while ok and cut and scale > 0.7 do
			scale = max(0.7, scale - 0.05)
			fs:SetTextScale(scale)
			ok, cut = pcall(fs.IsTruncated, fs)
		end
	end
	if e.cd then
		ItemCooldown(t.cd, e.cd)
	else
		t.cd:Clear()
	end
	if t.cover and not InFight() then
		t.cover:SetAttribute("toy", e.toy)
		t.cover:SetAttribute("type1", e.toy and not e.fanfare and "toy" or "mellonone")
	end
end

local function Tile_OnClick(self, button)
	local e = self.entry
	if e and e.click then
		e.click(button, self)
	end
end

local function Tile_OnEnter(self)
	local e = self.entry
	if not e then
		return
	end
	if e.enter then
		e.enter(self)
	end
	if e.tip then
		ShowTip(self, function()
			e.tip(self)
		end)
	end
end

local function Tile_OnLeave(self)
	local e = self.entry
	if e and e.leave then
		e.leave(self)
	end
	GameTooltip_Hide()
end

local function Tile_OnDrag(self)
	local e = self.entry
	if e and e.drag then
		e.drag(self)
	end
end

-- the pager under a list: "Page x / y" between the Spellbook's page arrows
function Grid.Pager(n, page, cx, y)
	local pg = P.pager
	pg.n, pg.page = n, page
	pg.text:SetText(G("COLLECTION_PAGE_NUMBER", TEXT.page):format(page, n))
	Book.Rect(pg.text, cx - 80, y - 14, cx + 80, y + 14)
	local aw, ah = L.ARROW_W, L.ARROW_H
	local gap = L.ARROW_GAP
	Book.Rect(P.arrows[1], cx - gap - aw / 2 - 18, y - ah / 2, cx - gap + aw / 2 - 18, y + ah / 2)
	Book.Rect(P.arrows[2], cx + gap - aw / 2 + 18, y - ah / 2, cx + gap + aw / 2 + 18, y + ah / 2)
	for _, a in ipairs(P.arrows) do
		a.needed = n > 1
		a:SetEnabled(n > 1 and (a.prev and page > 1 or not a.prev and page < n) and not pg.frozen)
		a.Look(a)
	end
	pg:Show()
end

--------------------------------------------------------------------------------
-- the right page's rows (Mounts, Pets, Sets: Book.Tree with the book's own parts on each row): the icon in a slot rim
-- (its tooltip, its drag), the star, the name in its ink and a line under it, NEW; the picked row opens up with its
-- source and its story
--------------------------------------------------------------------------------

local Rows = {}
Page.Rows = Rows

local function Icon_OnEnter(self)
	local d = self:GetParent():GetParent().data
	if d and d.iconTip then
		ShowTip(self, function()
			d.iconTip(self)
		end)
	end
end

local function Icon_OnClick(self, button)
	local r = self:GetParent():GetParent()
	local d = r.data
	if not d then
		return
	end
	if button == "LeftButton" and not IsModifiedClick("CHATLINK") and d.pickup then
		d.pickup()
		return
	end
	r:Click(button)
end

local function Icon_OnDrag(self)
	local d = self:GetParent():GetParent().data
	if d and d.pickup then
		d.pickup()
	end
end

function Rows.Extras(r)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local c = r.content
	local ib = CreateFrame("Button", nil, c)
	ib:SetFrameLevel(r:GetFrameLevel() + 3)
	ib:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	ib:RegisterForDrag("LeftButton")
	r.icon = Texture(ib, "ARTWORK", 1)
	r.rim = Texture(ib, "ARTWORK", 2)
	r.cd = CreateFrame("Cooldown", nil, ib, "CooldownFrameTemplate")
	r.cd:SetDrawEdge(false)
	r.cd:SetDrawBling(false)
	r.cd:SetHideCountdownNumbers(true)
	r.cd:SetAllPoints(r.icon)
	local hl = ib:CreateTexture(nil, "HIGHLIGHT")
	hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	hl:SetBlendMode("ADD")
	hl:SetAllPoints(r.icon)
	r.iconBtn = ib
	Perf.SetScript(ib, "OnEnter", Icon_OnEnter)
	Perf.SetScript(ib, "OnLeave", GameTooltip_Hide)
	Perf.SetScript(ib, "OnClick", Icon_OnClick)
	Perf.SetScript(ib, "OnDragStart", Icon_OnDrag)
	r.star = Texture(ib, "OVERLAY", 3)
	r.nm = K.Text(c, "GameFontNormal", "ink")
	r.under = K.Text(c, "GameFontHighlightSmall", "ink")
	r.newMark = K.Text(c, "GameFontNormal", "ink", "RIGHT")
	Paint(r.newMark, INK.orange)
	r.newMark:SetText(G("NEW_CAPS", TEXT.new))
	r.crest = Texture(c, "ARTWORK", 1)
	r.src = K.Text(c, "GameFontHighlightSmall", "ink", "LEFT", true)
	r.lore = K.Italic(c)
end

function Rows.DrawExtras(r, d)
	local x, px = 18, L.ROW_ICON
	local rel = r.content
	Book.Rect(r.iconBtn, x, 6, x + px, 6 + px, rel)
	K.Rimmed(r, x, 6, px, rel)
	r.icon:SetTexture(d.new and L.GIFT or d.icon or L.QUESTION)
	IconLook(r.icon, d.how)
	if d.cdGuid then
		local s, dur = PJ("GetPetCooldownByGUID", d.cdGuid)
		if s then
			pcall(r.cd.SetCooldown, r.cd, s, dur)
		else
			r.cd:Clear()
		end
	else
		r.cd:Clear()
	end
	Star(r.star, true)
	Book.Rect(r.star, x - 8, -2, x - 8 + L.STAR, -2 + L.STAR, rel)
	r.star:SetShown(d.fav and true or false)
	local nx = L.ROW_NAME_X + 14
	local two = d.under and d.under ~= ""
	Book.Rect(r.nm, nx, two and 8 or 16, L.LIST.w - 70, two and 30 or 40, rel)
	r.nm:SetText(d.title or "")
	if d.ink then
		Paint(r.nm, d.ink)
	else
		Book.Ink(r.nm, "ink")
	end
	r.under:SetShown(two)
	if two then
		Book.Rect(r.under, nx, 30, L.LIST.w - 70, 48, rel)
		r.under:SetText(d.under)
		if d.underInk then
			Paint(r.under, d.underInk)
		else
			Book.Ink(r.under, "faded")
		end
	end
	r.newMark:SetShown(d.new and true or false)
	Book.Rect(r.newMark, L.LIST.w - 80, 14, L.LIST.w - 24, 40, rel)
	local crest = d.crest
	r.crest:SetShown(crest ~= nil)
	if crest then
		pcall(r.crest.SetAtlas, r.crest, crest == 0 and "MountJournalIcons-Horde" or "MountJournalIcons-Alliance")
		Book.Rect(r.crest, L.LIST.w - 96, 14, L.LIST.w - 60, 46, rel)
		r.crest:SetAlpha(0.6)
	end
	local open = d.open and true or false
	r.src:SetShown(open and d.src ~= nil)
	r.lore:SetShown(open and d.lore ~= nil)
	if open then
		local w = L.LORE_W
		local y = L.ROW_H
		if d.src then
			Book.Rect(r.src, nx, y - 4, nx + w, y - 4 + d.srcH + 2, rel)
			r.src:SetText(Tree.Ink(d.src))   -- (the game's gold labels in the parchment's inks)
			Book.Ink(r.src, "ink")
			y = y - 4 + d.srcH + 6
		end
		if d.lore then
			Book.Rect(r.lore, nx, y, nx + w, y + d.loreH + 4, rel)
			r.lore:SetText(d.lore)
		end
	end
end

-- a row's height with its source and story open (measured on unseen twins of the row's texts)
function Rows.Open(d, src, lore)
	d.open = true
	d.src = src ~= "" and src or nil
	d.lore = lore ~= "" and lore or nil
	local w = U(L.LORE_W)
	local h = L.ROW_H
	if d.src then
		P.measureSrc:SetWidth(w)
		P.measureSrc:SetText(d.src)
		d.srcH = (Safe.Finite(P.measureSrc:GetStringHeight()) or 14) / U(1)
		h = h + d.srcH + 2
	end
	if d.lore then
		P.measureLore:SetWidth(w)
		P.measureLore:SetText(d.lore)
		d.loreH = (Safe.Finite(P.measureLore:GetStringHeight()) or 16) / U(1)
		h = h + d.loreH + 8
	end
	d.h = h + 6
	d.bandH = L.ROW_H
end

function Rows.Tip(r)
	local d = r.data
	if d and d.rowTip then
		ShowTip(r, function()
			d.rowTip(r)
		end)
	end
end

function Rows.Leave()
	GameTooltip_Hide()
end

--------------------------------------------------------------------------------
-- Mounts (MountJournal): the list on the right page (the game's order: your favourites first, starred), the picked
-- mount on the big stage
--------------------------------------------------------------------------------

local MT = {}
Page.Mounts = MT
local FILTER_COLLECTED = Const("LE_MOUNT_JOURNAL_FILTER_COLLECTED", 1)
local FILTER_NOT_COLLECTED = Const("LE_MOUNT_JOURNAL_FILTER_NOT_COLLECTED", 2)
local FILTER_UNUSABLE = Const("LE_MOUNT_JOURNAL_FILTER_UNUSABLE", 3)

function MT.Info(id)
	local name, spell, icon, active, usable, _, fav, fspec, faction, hide, collected, _, steady = MJ("GetMountInfoByID", id)
	if name == nil then
		return nil
	end
	return { id = id, name = Txt(name) or "", spell = Id(spell), icon = icon, active = Yes(active), usable = Yes(usable),
		fav = Yes(fav), crest = Yes(fspec) and Num(faction) or nil, hide = Yes(hide), collected = Yes(collected),
		steady = Yes(steady), new = Yes(MJ("NeedsFanfare", id)) }
end

-- the picked mount's index in the list shown (the calls that take an index: pick up, favourite)
local function MountIndex(id)
	for _, d in ipairs(C.mounts) do
		if d.id == id then
			return d.at
		end
	end
	return nil
end

local function MountLook(d)
	d.title = d.mname
	d.how = (not d.collected) and "grey" or (not d.usable and not d.new) and "red" or nil
	d.ink = (not d.collected) and INK.grey or (not d.usable and not d.new) and INK.red or nil
	if d.active then
		d.under, d.underInk = Tr(TEXT.summoned), INK.green
	elseif not d.collected then
		d.under, d.underInk = Tr(TEXT.notCollected), INK.grey
	elseif d.crest and not d.usable then
		d.under, d.underInk = d.crest == 0 and Tr(TEXT.horde) or Tr(TEXT.alliance), INK.red
	elseif d.steady then
		d.under, d.underInk = G("MOUNT_JOURNAL_STEADY_FLIGHT_ONLY", TEXT.steady), nil
	else
		d.under = nil
	end
end

function MT.Read()
	wipe(C.mounts)
	local n = Num(MJ("GetNumDisplayedMounts")) or 0
	for i = 1, n do
		local name, spell, icon, active, usable, _, fav, fspec, faction, _, collected, id, steady = MJ("GetDisplayedMountInfo", i)
		id = Id(id) or Id(MJ("GetDisplayedMountID", i))
		if id then
			local d = { index = #C.mounts + 1, kind = "mount", pick = true, name = "", depth = 1, h = L.ROW_H,
				inkEnd = 1, id = id, at = i, spell = Id(spell), mname = Txt(name) or "", icon = icon,
				active = Yes(active), usable = Yes(usable), fav = Yes(fav), crest = Yes(fspec) and Num(faction) or nil,
				collected = Yes(collected), steady = Yes(steady), new = Yes(MJ("NeedsFanfare", id)) }
			MountLook(d)
			d.iconTip = function()
				GameTooltip:SetMountBySpellID(d.spell)
			end
			d.pickup = d.collected and function()
				MJ("Pickup", d.at)
			end or nil
			C.mounts[#C.mounts + 1] = d
		end
	end
	if not D.mount and C.mounts[1] then
		D.mount = C.mounts[1].id
	end
	for _, d in ipairs(C.mounts) do
		if d.id == D.mount then
			local _, lore, src = MJ("GetMountInfoExtraByID", d.id)
			Rows.Open(d, Txt(src) or "", Txt(lore) or "")
		end
	end
	-- the count: your mounts not hidden on this character, whatever the filters (MountJournal_UpdateMountList)
	local total = 0
	local ids = MJ("GetMountIDs")
	if type(ids) == "table" then
		for _, id in ipairs(ids) do
			local _, _, _, _, _, _, _, _, _, hide, collected = MJ("GetMountInfoByID", id)
			if Yes(collected) and not Yes(hide) then
				total = total + 1
			end
		end
	end
	C.mountTotal = total
end

-- the mount's own calls, each the player's click
function MT.Summon(id)
	local info = MT.Info(id)
	if not info then
		return
	end
	if info.new then
		D.mount = id
		Page.Redraw()
		MT.Act()
		return
	end
	if info.active then
		MJ("Dismiss")
	else
		MJ("SummonByID", id)
	end
end

function MT.Favorite(id, on)
	local at = MountIndex(id)
	if at then
		MJ("SetIsFavorite", at, on and true or false)
	end
end

function MT.Link(id)
	local info = MT.Info(id)
	if not info then
		return
	end
	local macro = rawget(_G, "MacroFrameText")
	if macro and macro.HasFocus and macro:HasFocus() then
		local name = Txt(Call(API("C_Spell", "GetSpellName"), info.spell))
		if name then
			macro:Insert(name)
		end
		return
	end
	Linked(MJ("GetMountLink", info.spell))
end

-- the mount's menu (MountJournal's MENU_MOUNT_COLLECTION_MOUNT): Unwrap, or Mount / Dismount and the favourite
function MT.Menu(id, from)
	local info = MT.Info(id)
	if not (info and info.collected) then
		return
	end
	local rows = {}
	if info.new then
		rows[#rows + 1] = { label = G("UNWRAP", TEXT.unwrap), kind = "do", click = function()
			CloseMenu()
			D.mount = id
			Page.Redraw()
			MT.Act()
		end }
	elseif info.active then
		rows[#rows + 1] = { label = G("BINDING_NAME_DISMOUNT", TEXT.dismount), kind = "do", click = function()
			CloseMenu()
			MJ("Dismiss")
		end }
	else
		rows[#rows + 1] = { label = G("MOUNT", TEXT.mount), kind = "do", dim = not info.usable, click = function()
			CloseMenu()
			MJ("SummonByID", id)
		end }
	end
	if not info.new then
		local at = MountIndex(id)
		local _, can = MJ("GetIsFavorite", at or 0)
		rows[#rows + 1] = { label = info.fav and G("BATTLE_PET_UNFAVORITE", TEXT.removeFavorite)
			or G("BATTLE_PET_FAVORITE", TEXT.setFavorite), kind = "do", dim = not (at and Yes(can)), click = function()
			CloseMenu()
			MT.Favorite(id, not info.fav)
		end }
	end
	MenuAt(from, rows)
end

-- a row clicked: Shift links, the right button its menu, else it is picked
function MT.Pick(d, row)
	if IsModifiedClick("CHATLINK") then
		MT.Link(d.id)
		return
	end
	if K.Clicked() == "RightButton" then
		MT.Menu(d.id, row)
		return
	end
	if D.mount ~= d.id then
		D.mount = d.id
		MelloUI:PlayUISound("click")
		MT.Read()
		MT.Draw()
	end
end

-- the Mount button (MountJournalMountButton): Unwrap a new one, Dismount the summoned one, else Mount
function MT.Act()
	local id = D.mount
	local info = id and MT.Info(id)
	if not info then
		return
	end
	if info.new then
		Stage.Unwrap(function()
			MJ("ClearFanfare", id)
			MT.Read()
			MT.Draw(true)
		end)
	elseif info.active then
		MJ("Dismiss")
	else
		MJ("SummonByID", id)
	end
end

function MT.ActTip(owner)
	local id = D.mount
	local info = id and MT.Info(id)
	GameTooltip:SetText(owner.text and owner.text:GetText() or "", 1, 1, 1)
	Book.TipLine(info and info.new and G("MOUNT_UNWRAP_TOOLTIP", TEXT.unwrapMountTip)
		or G("MOUNT_SUMMON_TOOLTIP", TEXT.mountTip))
	if info and not info.new then
		local usable, err = MJ("GetMountUsabilityByID", id, true)
		err = Txt(err)
		if not Yes(usable) and err and err ~= "" then
			Book.TipLine(err, "RED_FONT_COLOR")
		end
	end
end

-- the filter's rows (MENU_MOUNT_COLLECTION_FILTER): Collected, Not Collected, Unusable, the types the game allows,
-- Sources (a line that opens them), the reset while they are not the defaults
local function Check(label, get, set, tip, dim)
	local on = get()
	return { label = label, kind = "check", ticked = on, tip = tip, dim = dim, click = function()
		set(not on)
		Page.Changed()
	end }
end

local function Opener(label, open)
	return { label = label .. "  >", kind = "do", click = function()
		open()
		return false
	end }
end

function MT.FilterRows(from)
	local rows = {
		Check(G("COLLECTED", TEXT.collected), function()
			return Yes(MJ("GetCollectedFilterSetting", FILTER_COLLECTED))
		end, function(v)
			MJ("SetCollectedFilterSetting", FILTER_COLLECTED, v)
		end),
		Check(G("NOT_COLLECTED", TEXT.notCollectedF), function()
			return Yes(MJ("GetCollectedFilterSetting", FILTER_NOT_COLLECTED))
		end, function(v)
			MJ("SetCollectedFilterSetting", FILTER_NOT_COLLECTED, v)
		end),
		Check(G("MOUNT_JOURNAL_FILTER_UNUSABLE", TEXT.unusable), function()
			return Yes(MJ("GetCollectedFilterSetting", FILTER_UNUSABLE))
		end, function(v)
			MJ("SetCollectedFilterSetting", FILTER_UNUSABLE, v)
		end),
	}
	local TYPES = { { "MOUNT_JOURNAL_FILTER_GROUND", "Ground" }, { "MOUNT_JOURNAL_FILTER_FLYING", "Flying" },
		{ "MOUNT_JOURNAL_FILTER_AQUATIC", "Aquatic" }, { "MOUNT_JOURNAL_FILTER_DRAGONRIDING", "Skyriding" },
		{ "MOUNT_JOURNAL_FILTER_RIDEALONG", "Ride Along" } }
	for i, t in ipairs(TYPES) do
		if Yes(MJ("IsValidTypeFilter", i)) then
			rows[#rows + 1] = Check(G(t[1], t[2]), function()
				return Yes(MJ("IsTypeChecked", i))
			end, function(v)
				MJ("SetTypeFilter", i, v)
			end, G("MOUNT_JOURNAL_FILTER_TYPE", TEXT.type))
		end
	end
	rows[#rows + 1] = Opener(G("SOURCES", TEXT.sources), function()
		Page.SourceMenu(from, "mounts")
	end)
	if MJ("IsUsingDefaultFilters") == false then
		rows[#rows + 1] = { label = Tr(TEXT.reset), kind = "do", click = function()
			MJ("SetDefaultFilters")
			Page.Changed()
		end }
	end
	return rows
end

-- the sources (one menu for Mounts and the Toy Box): Check All, Uncheck All, the sources the game allows
-- (BATTLE_PET_SOURCE_n), Back to the filter
local SOURCE_CALLS = {
	mounts = { "C_MountJournal", "IsValidSourceFilter", "IsSourceChecked", "SetSourceFilter", "SetAllSourceFilters" },
	toys = { "C_ToyBoxInfo", "IsToySourceValid", nil, nil, nil },
}

function Page.SourceMenu(from, view)
	local s = SOURCE_CALLS[view]
	local valid = API(s[1], s[2])
	local isOn, set, all
	if view == "mounts" then
		isOn, set, all = API("C_MountJournal", "IsSourceChecked"), API("C_MountJournal", "SetSourceFilter"),
			API("C_MountJournal", "SetAllSourceFilters")
	else
		isOn, set, all = API("C_ToyBox", "IsSourceTypeFilterChecked"), API("C_ToyBox", "SetSourceTypeFilter"),
			API("C_ToyBox", "SetAllSourceTypeFilters")
	end
	local rows = {
		{ label = G("CHECK_ALL", TEXT.checkAll), kind = "do", click = function()
			Call(all, true)
			Page.Changed()
		end },
		{ label = G("UNCHECK_ALL", TEXT.uncheckAll), kind = "do", click = function()
			Call(all, false)
			Page.Changed()
		end },
	}
	local n = Num(PJ("GetNumPetSources")) or 0
	for i = 1, n do
		if valid == nil or Yes(Call(valid, i)) then
			rows[#rows + 1] = Check(G("BATTLE_PET_SOURCE_" .. i, "Source " .. i), function()
				return Yes(Call(isOn, i))
			end, function(v)
				Call(set, i, v)
			end)
		end
	end
	rows[#rows + 1] = { label = "<  " .. Tr(TEXT.back), kind = "do", click = function()
		Page.FilterMenu(from)
		return false
	end }
	MenuAt(from, rows, nil, nil, nil, #rows > 9 and 2 or 1, function()
		Page.SourceMenu(from, view)
	end)
end

function MT.Draw(force)
	if not P.built then
		return
	end
	P.count:SetText(("%s: %d"):format(G("TOTAL_MOUNTS", TEXT.totalMounts), C.mountTotal or 0))
	mountList.Draw()
	local none = (Num(MJ("GetNumMounts")) or 0) < 1
	local info = D.mount and MT.Info(D.mount)
	P.stageNote:SetShown(none)
	if none or not info then
		Stage.Use(nil)
		Stage.Name("")
		P.stageNote:SetText(G("ERR_NO_RIDING_SKILL", TEXT.noMounts))
		Label(P.act, G("MOUNT", TEXT.mount))
		SetOff(P.act, false)
	else
		Stage.Name(info.name)
		Stage.Mount(D.mount, force)
		if info.new then
			Label(P.act, G("UNWRAP", TEXT.unwrap))
			SetOff(P.act, true)
		elseif info.active then
			Label(P.act, G("BINDING_NAME_DISMOUNT", TEXT.dismount))
			SetOff(P.act, true)
		else
			Label(P.act, G("MOUNT", TEXT.mount))
			SetOff(P.act, info.usable)
		end
	end
	P.rider:Show()
	Tree.SetCheck(P.rider, true, ShowRider())
end

--------------------------------------------------------------------------------
-- Pets (PetJournal, the Classic family Forever loads): the list (the game's order: your favourites first, starred),
-- the picked pet on the big stage; Summon / Dismiss / Unwrap
--------------------------------------------------------------------------------

local PT = {}
Page.Pets = PT
local PET_COLLECTED = Const("LE_PET_JOURNAL_FILTER_COLLECTED", 1)
local PET_NOT_COLLECTED = Const("LE_PET_JOURNAL_FILTER_NOT_COLLECTED", 2)

local function PetKey(guid, species)
	return guid or ("s" .. tostring(species))
end

-- the pet's card data: owned (by its GUID) or a species not owned
function PT.Card(key)
	if type(key) ~= "string" then
		return nil
	end
	local species = key:match("^s(%d+)$")
	local c = { key = key }
	if species then
		c.species = tonumber(species)
		local name, icon, _, _, src, desc, _, _, tradable, unique, _, display = PJ("GetPetInfoBySpeciesID", c.species)
		if name == nil then
			return nil
		end
		c.name, c.icon, c.src, c.desc, c.tradable, c.unique, c.display = Txt(name) or "", icon, Txt(src) or "",
			Txt(desc) or "", Yes(tradable), Yes(unique), Num(display)
		return c
	end
	local spec, custom, _, _, _, display, fav, name, icon, _, _, src, desc, _, _, tradable, unique = PJ("GetPetInfoByPetID", key)
	if spec == nil then
		return nil
	end
	c.guid, c.species = key, Num(spec)
	c.custom = Txt(custom)
	c.name = (c.custom and c.custom ~= "") and c.custom or Txt(name) or ""
	c.speciesName = Txt(name) or ""
	c.icon, c.src, c.desc, c.tradable, c.unique, c.display, c.fav = icon, Txt(src) or "", Txt(desc) or "",
		Yes(tradable), Yes(unique), Num(display), Yes(fav)
	c.new = Yes(PJ("PetNeedsFanfare", key))
	c.summoned = Yes(PJ("IsCurrentlySummoned", key)) or Id(PJ("GetSummonedPetGUID")) == key
	c.revoked = Yes(PJ("PetIsRevoked", key))
	c.locked = Yes(PJ("PetIsLockedForConvert", key))
	c.summonable = Yes(PJ("PetIsSummonable", key))
	return c
end

local function PetSource(c)
	local lines = {}
	if c.src and c.src ~= "" then
		lines[#lines + 1] = c.src
	end
	if c.tradable == false and c.guid then
		lines[#lines + 1] = "|cffcc3322" .. G("BATTLE_PET_NOT_TRADABLE", TEXT.noTradable) .. "|r"
	end
	if c.unique then
		lines[#lines + 1] = G("ITEM_UNIQUE", TEXT.unique)
	end
	return table.concat(lines, "\n")
end

function PT.Read()
	wipe(C.pets)
	local n = Num((PJ("GetNumPets"))) or 0
	local _, owned = PJ("GetNumPets")
	C.petOwned = Num(owned) or 0
	local summoned = Id(PJ("GetSummonedPetGUID"))
	local invalid = EnumOf("PetJournalError", "InvalidFaction", nil)
	for i = 1, n do
		local guid, species, isOwned, custom, _, fav, revoked, name, icon = PJ("GetPetInfoByIndex", i)
		guid, species = Id(guid), Num(species)
		if species then
			isOwned = Yes(isOwned)
			local d = { index = #C.pets + 1, kind = "pet", pick = true, name = "", depth = 1, h = L.ROW_H, inkEnd = 1,
				at = i, guid = isOwned and guid or nil, species = species, key = PetKey(isOwned and guid or nil, species),
				fav = Yes(fav), icon = icon, revoked = Yes(revoked), owned = isOwned }
			local cname = Txt(custom)
			d.title = (cname and cname ~= "") and cname or Txt(name) or ""
			d.new = d.guid and Yes(PJ("PetNeedsFanfare", d.guid)) or false
			if not isOwned then
				d.how, d.ink, d.under, d.underInk = "grey", INK.grey, Tr(TEXT.notCollected), INK.grey
			elseif d.revoked then
				d.how = "grey"
			else
				local _, err = PJ("GetPetSummonInfo", d.guid)
				if invalid and Num(err) == invalid then
					d.how, d.ink = "red", INK.red
				end
			end
			if d.guid and d.guid == summoned then
				d.under, d.underInk = Tr(TEXT.summoned), INK.green
			end
			d.cdGuid = d.guid
			d.iconTip = d.guid and function()
				GameTooltip:SetCompanionPet(d.guid)
			end or nil
			d.pickup = (d.guid and not d.revoked) and function()
				PJ("PickupPet", d.guid)
			end or nil
			C.pets[#C.pets + 1] = d
		end
	end
	if not D.pet and C.pets[1] then
		D.pet = C.pets[1].key
	end
	for _, d in ipairs(C.pets) do
		if d.key == D.pet then
			local c = PT.Card(d.key)
			if c then
				Rows.Open(d, PetSource(c), c.desc ~= "" and ('"%s"'):format(c.desc) or "")
			end
		end
	end
end

function PT.Link(d)
	local macro = rawget(_G, "MacroFrameText")
	if macro and macro.HasFocus and macro:HasFocus() then
		return
	end
	local level, mists = rawget(_G, "GetClassicExpansionLevel"), rawget(_G, "LE_EXPANSION_MISTS_OF_PANDARIA")
	local battle = type(level) == "function" and mists and (Num(Call(level)) or 0) >= mists
	if battle and d.guid then
		Linked(PJ("GetBattlePetLink", d.guid))
	elseif d.at then
		Linked(PJ("GetNonBattlePetLinkByIndex", d.at))
	end
end

-- the pet's menu (MENU_PET_COLLECTION_PET): Unwrap for a new one; Summon / Dismiss; the favourite
function PT.Menu(key, from)
	local c = PT.Card(key)
	if not (c and c.guid) then
		return
	end
	local rows = {}
	if c.new then
		rows[1] = { label = G("UNWRAP", TEXT.unwrap), kind = "do", click = function()
			CloseMenu()
			D.pet = key
			Page.Redraw()
			PT.Act()
		end }
	else
		if not c.revoked and not c.locked then
			rows[#rows + 1] = { label = c.summoned and G("PET_DISMISS", TEXT.dismiss) or G("BATTLE_PET_SUMMON", TEXT.summon),
				kind = "do", dim = not c.summonable, click = function()
					CloseMenu()
					PJ("SummonPetByGUID", c.guid)
				end }
		end
		if c.fav or (not c.revoked and not c.locked) then
			rows[#rows + 1] = { label = c.fav and G("BATTLE_PET_UNFAVORITE", TEXT.removeFavorite)
				or G("BATTLE_PET_FAVORITE", TEXT.setFavorite), kind = "do", dim = not Yes(PJ("IsJournalUnlocked")),
				click = function()
					CloseMenu()
					PJ("SetFavorite", c.guid, c.fav and 0 or 1)
				end }
		end
	end
	MenuAt(from, rows)
end

-- a row clicked (PetJournalListItem_OnClick's order): Shift links, the right button its menu, a waiting spell takes
-- the pet, a pet on the cursor is put back, else it is picked
function PT.Pick(d, row)
	if IsModifiedClick("CHATLINK") then
		PT.Link(d)
		return
	end
	if K.Clicked() == "RightButton" then
		if d.guid then
			PT.Menu(d.key, row)
		end
		return
	end
	if d.guid and Yes(Global("SpellIsTargeting")) then
		PJ("SpellTargetBattlePet", d.guid)
		return
	end
	if Global("GetCursorInfo") == "battlepet" then
		ClearCursor()
		return
	end
	if D.pet ~= d.key then
		D.pet = d.key
		MelloUI:PlayUISound("click")
		PT.Read()
		PT.Draw()
	end
end

-- Summon / Dismiss / Unwrap (PetJournalSummonButton_OnClick)
function PT.Act()
	local c = PT.Card(D.pet)
	if not (c and c.guid) then
		return
	end
	if c.summoned then
		PJ("DismissSummonedPet", c.guid)
		Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
	elseif c.new then
		Stage.Unwrap(function()
			PJ("ClearFanfare", c.guid)
			PT.Read()
			PT.Draw(true)
		end)
		Sound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
	else
		PJ("SummonPetByGUID", c.guid)
		Sound("IG_MAINMENU_OPTION_CHECKBOX_OFF")
	end
end

function PT.ActTip(owner)
	local c = PT.Card(D.pet)
	GameTooltip:SetText(owner.text and owner.text:GetText() or "", 1, 1, 1)
	Book.TipLine(c and c.new and G("BATTLE_PETS_UNWRAP_TOOLTIP", TEXT.unwrapPetTip)
		or G("BATTLE_PETS_SUMMON_TOOLTIP", TEXT.petTip))
	if c and c.guid and not c.new then
		local _, _, err = PJ("GetPetSummonInfo", c.guid)
		err = Txt(err)
		if err and err ~= "" then
			Book.TipLine(err, "RED_FONT_COLOR")
		end
	end
end

function PT.FilterRows()
	local rows = {
		Check(G("COLLECTED", TEXT.collected), function()
			return Yes(PJ("IsFilterChecked", PET_COLLECTED))
		end, function(v)
			PJ("SetFilterChecked", PET_COLLECTED, v)
		end),
		Check(G("NOT_COLLECTED", TEXT.notCollectedF), function()
			return Yes(PJ("IsFilterChecked", PET_NOT_COLLECTED))
		end, function(v)
			PJ("SetFilterChecked", PET_NOT_COLLECTED, v)
		end),
	}
	if not (Yes(PJ("IsFilterChecked", PET_COLLECTED)) and Yes(PJ("IsFilterChecked", PET_NOT_COLLECTED))) then
		rows[#rows + 1] = { label = Tr(TEXT.reset), kind = "do", click = function()
			PJ("SetFilterChecked", PET_COLLECTED, true)
			PJ("SetFilterChecked", PET_NOT_COLLECTED, true)
			Page.Changed()
		end }
	end
	return rows
end

function PT.Draw(force)
	if not P.built then
		return
	end
	P.count:SetText(("%s: %d"):format(G("BATTLE_PETS_TOTAL_PETS", TEXT.totalPets), C.petOwned or 0))
	petList.Draw()
	local c = D.pet and PT.Card(D.pet)
	P.stageNote:SetShown(c == nil)
	P.rider:Hide()
	if not c then
		Stage.Use(nil)
		Stage.Name("")
		P.stageNote:SetText(G("PET_JOURNAL_CARD_NAME_DEFAULT", TEXT.noPet))
		Label(P.act, G("BATTLE_PET_SUMMON", TEXT.summon))
		SetOff(P.act, false)
	else
		Stage.Name(c.name)
		Stage.Pet(c.species, c.display, c.new, force)
		Label(P.act, c.summoned and G("PET_DISMISS", TEXT.dismiss) or c.new and G("UNWRAP", TEXT.unwrap)
			or G("BATTLE_PET_SUMMON", TEXT.summon))
		SetOff(P.act, c.guid ~= nil and (c.summonable or c.new))
	end
end

-- what a toy does (its item's spell's text; "" while the game has not read it yet)
local function UseText(itemID)
	local _, spellID = Call(API("C_Item", "GetItemSpell"), itemID)
	if spellID == nil then
		_, spellID = Global("GetItemSpell", itemID)
	end
	spellID = Id(spellID)
	local text = spellID and Txt(Call(API("C_Spell", "GetSpellDescription"), spellID))
	return text or ""
end

local function NoNewWhileFighting()
	if InFight() then
		MelloUI:Announce(Tr("After the fight"))
		return true
	end
	return false
end

--------------------------------------------------------------------------------
-- the Toy Box (ToyBox): the toys two to a row on the right page, twelve to a page (the game's order: your favourites
-- first, starred); the hovered or picked toy on the big stage (what it does, its cooldown). A toy is used by its
-- secure cover (made before a fight: type "toy"), so a click uses it in a fight too; in one the page shown stays as
-- it was (a secure button cannot take another toy then)
--------------------------------------------------------------------------------

local TY = {}
Page.Toys = TY
C.newToys = {}   -- the toys learned while the page was open this session (TOYS_UPDATED with new: NEW until hovered)

function TY.Info(id)
	local _, name, icon, fav, fanfare = TB("GetToyInfo", id)
	if name == nil and icon == nil then
		return nil
	end
	name = Txt(name)
	return { id = id, name = (name and name ~= "") and name or tostring(id), icon = icon, fav = Yes(fav),
		fanfare = Yes(fanfare), owned = Yes(Global("PlayerHasToy", id)) }
end

-- the toys the filters show, in the client's order (favourites first); out of a fight only (the snapshot drawn stays)
function TY.Read()
	if InFight() then
		return
	end
	wipe(C.toyIds)
	local n = Num(TB("GetNumFilteredToys")) or 0
	for i = 1, n do
		local id = Id(TB("GetToyFromIndex", i))
		if type(id) == "number" and id > 0 then
			C.toyIds[#C.toyIds + 1] = id
		end
	end
	C.toyTotal = Num(TB("GetNumLearnedDisplayedToys")) or 0
	C.toyPages = max(1, ceil(#C.toyIds / L.GRID.per))
	if D.toyJump then
		for i, id in ipairs(C.toyIds) do
			if id == D.toyJump then
				D.toyPage, D.toy = ceil(i / L.GRID.per), id
			end
		end
		D.toyJump = nil
	end
	D.toyPage = max(1, min(D.toyPage, C.toyPages))
end

function TY.Link(id)
	Linked(TB("GetToyLink", id))
end

function TY.Pickup(id)
	if NoNewWhileFighting() then
		return
	end
	TB("PickupToyBoxItem", id)
end

-- the toy's menu (MENU_TOYBOX_FAVORITE): Set / Remove Favorite, an owned toy's only; not in a fight (the page stays)
function TY.Menu(id, from)
	local t = TY.Info(id)
	if not (t and t.owned) then
		return
	end
	MenuAt(from, { { label = t.fav and G("BATTLE_PET_UNFAVORITE", TEXT.removeFavorite)
		or G("BATTLE_PET_FAVORITE", TEXT.setFavorite), kind = "do", dim = InFight(), tip = InFight() and Tr(TEXT.fightToys)
		or nil, click = function()
			CloseMenu()
			TB("SetIsFavorite", id, not t.fav)
			Page.Changed()
		end } })
end

-- a toy clicked (its cover's PostClick: the secure part has used it on a plain left click already): Shift links it,
-- another modified click does nothing, the right button its menu, a wrapped one unwrapped, else it is picked
function TY.Click(id, button, b)
	if IsModifiedClick("CHATLINK") then
		TY.Link(id)
		return
	end
	if IsModifiedClick() then
		return
	end
	if button == "RightButton" then
		TY.Menu(id, b)
		return
	end
	local t = TY.Info(id)
	if t and t.fanfare and not InFight() then
		TBI("ClearFanfare", id)
		C.newToys[id] = nil
	end
	D.toy = id
	TY.Draw()
end

-- the toy under the pointer (or the picked one) on the pedestal; hovering clears its NEW (a wrapped one keeps it)
function TY.Hover(id)
	if id and C.newToys[id] then
		local t = TY.Info(id)
		if not (t and t.fanfare) then
			C.newToys[id] = nil
		end
	end
	D.toyHover = id
	TY.Stage()
end

function TY.Stage()
	if D.view ~= "toys" then
		return
	end
	local id = D.toyHover or D.toy
	local t = id and TY.Info(id)
	P.stageNote:SetShown(t == nil)
	if not t then
		Stage.Use(nil)
		Stage.Name("")
		P.stageNote:SetText(Tr(TEXT.toyHint))
		return
	end
	Stage.Name(t.name)
	local left = t.owned and not t.fanfare and CooldownLeft(id)
	Stage.Picture(t.fanfare and L.GIFT or t.icon, UseText(id), left and Tr(TEXT.cooldown):format(left) or "",
		not t.owned and "grey" or nil)
	ItemCooldown(P.picCooldown, t.owned and not t.fanfare and id or 0)
end

local function ToyEntry(id)
	local t = TY.Info(id)
	if not t then
		return { icon = L.QUESTION, name = tostring(id), inert = true }
	end
	local new = t.fanfare or C.newToys[id]
	local e = { id = id, icon = t.fanfare and L.GIFT or t.icon, name = t.name, star = t.fav,
		toy = t.owned and id or nil, fanfare = t.fanfare, how = not t.owned and "grey" or nil,
		ink = not t.owned and INK.grey or nil, lit = D.toy == id, cd = (t.owned and not t.fanfare) and id or nil,
		glow = new and "new" or false, sub = new and G("NEW_CAPS", TEXT.new) or nil, subInk = INK.orange }
	e.tip = function()
		GameTooltip:SetToyByItemID(id)
	end
	e.enter = function()
		TY.Hover(id)
	end
	e.leave = function()
		TY.Hover(nil)
	end
	e.click = function(button, b)
		TY.Click(id, button, b)
	end
	e.drag = function()
		TY.Pickup(id)
	end
	return e
end
Page.ToyEntry = ToyEntry

function TY.FilterRows(from)
	local fight = InFight()
	local tip = fight and Tr(TEXT.fightToys) or nil
	local rows = {
		Check(G("COLLECTED", TEXT.collected), function()
			return Yes(TB("GetCollectedShown"))
		end, function(v)
			TB("SetCollectedShown", v)
		end, tip, fight),
		Check(G("NOT_COLLECTED", TEXT.notCollectedF), function()
			return Yes(TB("GetUncollectedShown"))
		end, function(v)
			TB("SetUncollectedShown", v)
		end, tip, fight),
		Check(G("PET_JOURNAL_FILTER_USABLE_ONLY", TEXT.usableOnly), function()
			return not Yes(TB("GetUnusableShown"))
		end, function(v)
			TB("SetUnusableShown", not v)
		end, tip, fight),
	}
	if not fight then
		rows[#rows + 1] = Opener(G("SOURCES", TEXT.sources), function()
			Page.SourceMenu(from, "toys")
		end)
		rows[#rows + 1] = Opener(G("EXPANSION_FILTER_TEXT", TEXT.expansion), function()
			Page.ExpansionMenu(from)
		end)
		if TBI("IsUsingDefaultFilters") == false then
			rows[#rows + 1] = { label = Tr(TEXT.reset), kind = "do", click = function()
				TBI("SetDefaultFilters")
				Page.Changed()
			end }
		end
	end
	return rows
end

-- the toys' expansions (EXPANSION_NAMEn): Check All, Uncheck All, one per expansion the game counts, Back
function Page.ExpansionMenu(from)
	local rows = {
		{ label = G("CHECK_ALL", TEXT.checkAll), kind = "do", click = function()
			TB("SetAllExpansionTypeFilters", true)
			Page.Changed()
		end },
		{ label = G("UNCHECK_ALL", TEXT.uncheckAll), kind = "do", click = function()
			TB("SetAllExpansionTypeFilters", false)
			Page.Changed()
		end },
	}
	for i = 1, Num(Global("GetNumExpansions")) or 0 do
		rows[#rows + 1] = Check(G("EXPANSION_NAME" .. (i - 1), "Expansion " .. i), function()
			return Yes(TB("IsExpansionTypeFilterChecked", i))
		end, function(v)
			TB("SetExpansionTypeFilter", i, v)
		end)
	end
	rows[#rows + 1] = { label = "<  " .. Tr(TEXT.back), kind = "do", click = function()
		Page.FilterMenu(from)
		return false
	end }
	MenuAt(from, rows, nil, nil, nil, #rows > 9 and 2 or 1, function()
		Page.ExpansionMenu(from)
	end)
end

-- the game's switch: with onlyShowCollectedItemsInJournal on, the Toy Box has no filter (read only)
local function OnlyCollected()
	local cvar = rawget(_G, "C_CVar")
	return cvar and Yes(Call(cvar.GetCVarBool, "onlyShowCollectedItemsInJournal")) or false
end
Page.OnlyCollected = OnlyCollected

function TY.Draw()
	if not P.built then
		return
	end
	P.count:SetText(("%s: %d"):format(G("TOTAL_TOYS", TEXT.totalToys), C.toyTotal or 0))
	P.filter:SetShown(not OnlyCollected())
	local per = L.GRID.per
	local first = (D.toyPage - 1) * per
	for i, t in ipairs(P.grid) do
		local id = C.toyIds[first + i]
		Grid.Draw(t, id and ToyEntry(id) or nil)
	end
	P.empty:SetShown(#C.toyIds == 0)
	P.empty:SetText(Tr(TEXT.noToys))
	P.pager.frozen = InFight()
	Grid.Pager(C.toyPages or 1, D.toyPage, L.PAGER[1], L.PAGER[2])
	-- Use: the picked toy (its secure cover uses it; in a fight the toy itself)
	local t = D.toy and TY.Info(D.toy)
	Label(P.act, G("USE", TEXT.use))
	SetOff(P.act, t ~= nil and t.owned and not t.fanfare and not InFight(), InFight() and Tr(TEXT.useFight) or nil)
	TY.ArmUse()
	TY.Stage()
end

function TY.Turn(step)
	if InFight() then
		return
	end
	local to = max(1, min(C.toyPages or 1, D.toyPage + step))
	if to ~= D.toyPage then
		local was = D.toyPage
		D.toyPage = to
		TY.Draw()
		-- (2.1.116: the book's leaf turns over the Toy Box's pages; without it the game's own page sound, as before)
		if not Book.TurnLeaf(Page, was, to) then
			Sound("IG_ABILITY_PAGE_TURN")
		end
	end
end

-- a class's name and colour code (the Items' and Sets' class plates, ClassMenu; the colour MelloUI's, a picked one
-- included: MelloUI.Colours)
local function ClassName(classID)
	local info = classID and Call(API("C_CreatureInfo", "GetClassInfo"), classID)
	local name = type(info) == "table" and Txt(info.className) or nil
	local file = type(info) == "table" and Txt(info.classFile) or nil
	local colours = rawget(MelloUI, "Colours")
	return name, file and colours and colours.ClassHex and colours.ClassHex(file) or nil
end

local function ClassIDs()
	local ids = Call(API("C_SpecializationInfo", "GetAllClassIDs"))
	if type(ids) == "table" and #ids > 0 then
		return ids
	end
	ids = {}
	for i = 1, Num(Global("GetNumClasses")) or 0 do
		ids[#ids + 1] = i
	end
	return ids
end
Page.ClassIDs = ClassIDs

-- the class list (the Items' or the Sets' filter's Class line): one per class; Back
function Page.ClassMenu(from, view)
	local cur
	if view == "sets" then
		cur = TS("GetTransmogSetsClassFilter")
	else
		cur = TC("GetClassFilter")
	end
	cur = Num(cur) or 0
	local function Pick(cls)
		if view == "sets" then
			TS("SetTransmogSetsClassFilter", cls)
			Page.Changed()
		else
			Page.Looks.SetClass(cls)
		end
	end
	local rows = {}
	for _, id in ipairs(ClassIDs()) do
		local name, hex = ClassName(id)
		if name then
			rows[#rows + 1] = { label = hex and ("|c" .. hex .. name .. "|r") or name,
				kind = "check", ticked = cur == id, click = function()
					Pick(id)
				end }
		end
	end
	rows[#rows + 1] = { label = "<  " .. Tr(TEXT.back), kind = "do", click = function()
		Page.FilterMenu(from)
		return false
	end }
	MenuAt(from, rows, nil, nil, nil, #rows > 9 and 2 or 1, function()
		Page.ClassMenu(from, view)
	end)
end

--------------------------------------------------------------------------------
-- Appearances, Items (WardrobeItemsCollection): your gear slots on the pillars (the picked one lit), its looks on the
-- right page nine to a page (you wearing each; a weapon alone), the picked look on you on the stage, the slot's name
-- on the plate (a weapon slot: its weapon type there, a chip). Only collected looks are ever listed (Forever's rule:
-- the client's flags and the book's own check)
--------------------------------------------------------------------------------

local LK = {}
Page.Looks = LK
local SEARCH_ITEMS = EnumOf("TransmogSearchType", "Items", 1)
local SEARCH_SETS = EnumOf("TransmogSearchType", "BaseSets", 2)
C.chosen = {}   -- [visualID] = the item picked for it ("Transmogrify as", the session's)

-- the slots the client has (C_TransmogOutfitInfo; an armour slot's category, a weapon slot none), read once
function LK.Slots()
	if C.lookSlots then
		return C.lookSlots
	end
	local slots = {}
	local apps = Call(API("C_TransmogOutfitInfo", "GetAllSlotLocationInfo"))
	local none = EnumOf("TransmogCollectionType", "None", 0)
	if type(apps) == "table" then
		for _, info in ipairs(apps) do
			local name = type(info) == "table" and not Yes(info.isSecondary) and Txt(info.slotName)
			if name then
				for key, inv in pairs(SLOT_INV) do
					if name:upper() == inv[2] then
						local cat = Num(info.collectionType)
						slots[key] = { cat = cat ~= none and cat or nil }
					end
				end
			end
		end
	end
	if next(slots) == nil then
		local ENUM = { HEAD = "Head", SHOULDER = "Shoulder", BACK = "Back", CHEST = "Chest", BODY = "Shirt",
			TABARD = "Tabard", WRIST = "Wrist", HANDS = "Hands", WAIST = "Waist", LEGS = "Legs", FEET = "Feet" }
		for key in pairs(SLOT_INV) do
			local cat = ENUM[key] and EnumOf("TransmogCollectionType", ENUM[key], nil)
			if not ENUM[key] or cat then
				slots[key] = { cat = cat }
			end
		end
	end
	if slots.RANGED and Call(API("C_PaperDollInfo", "IsRangedSlotShown")) == false then
		slots.RANGED = nil
	end
	C.lookSlots = slots
	return slots
end

-- the weapon types a weapon slot takes (WeaponDropdown: Wand onward, by the slot's hand)
function LK.Weapons(key)
	local E = rawget(_G, "Enum")
	local meta = E and E.TransmogCollectionTypeMeta
	local first = Const("FIRST_TRANSMOG_COLLECTION_WEAPON_TYPE", EnumOf("TransmogCollectionType", "Wand", 12))
	local last = Const("LAST_TRANSMOG_COLLECTION_WEAPON_TYPE", meta and meta.NumValues and meta.NumValues - 1 or 30)
	local list = {}
	for id = first, last do
		local name, weapon, _, main, off, ranged = TC("GetCategoryInfo", id)
		name = Txt(name)
		if name and name ~= "" and Yes(weapon) and ((key == "MAINHAND" and Yes(main))
			or (key == "SECONDARYHAND" and Yes(off)) or (key == "RANGED" and Yes(ranged))) then
			list[#list + 1] = { id = id, name = name }
		end
	end
	return list
end

-- an inventory slot's id and its empty picture
local function InvSlot(key)
	local inv = SLOT_INV[key]
	local id, tex = Global("GetInventorySlotInfo", inv[1])
	return Num(id), tex
end

-- the weapon slot's type: the last one picked this session, else the worn weapon's, else the first it takes
local function WeaponCategory(key)
	local list = LK.Weapons(key)
	local function Valid(cat)
		for _, w in ipairs(list) do
			if w.id == cat then
				return true
			end
		end
		return false
	end
	local last = D.look.weapon[key]
	if last and Valid(last) then
		return last
	end
	local slot = InvSlot(key)
	local item = slot and Id(GetInventoryItemID("player", slot))
	local src
	if item then
		src = select(2, TC("GetItemInfo", item))
	end
	local info = Id(src) and TC("GetSourceInfo", src)
	local cat = type(info) == "table" and Num(info.categoryID)
	if cat and Valid(cat) then
		return cat
	end
	return list[1] and list[1].id or nil
end

-- the shown slot's category (the first visit's too: the saved slot, else Head; a weapon slot its picked weapon type)
local function LookCat()
	if D.look.cat == nil then
		local slots = LK.Slots()
		if not slots[D.look.slot] then
			D.look.slot = "HEAD"
		end
		local s = slots[D.look.slot]
		D.look.cat = s and s.cat or WeaponCategory(D.look.slot)
	end
	return D.look.cat
end

-- the search (the banner's box) for the active category, sent anew when it changes (SwitchSearchCategory)
function LK.Search()
	LookCat()
	local text = D.search.appearances or ""
	if D.look.mode == "sets" then
		if text == "" then
			TC("ClearSearch", SEARCH_SETS)
		else
			TC("SetSearch", SEARCH_SETS, text)
		end
		return
	end
	if D.look.cat then
		TC("SetSearchAndFilterCategory", D.look.cat)
	end
	if text == "" then
		TC("ClearSearch", SEARCH_ITEMS)
	else
		TC("SetSearch", SEARCH_ITEMS, text)
	end
end

-- the slot picked (its sound, page 1, the search sent again in its category)
function LK.SetSlot(key, quiet)
	local slots = LK.Slots()
	if not slots[key] then
		return
	end
	D.look.slot = key
	D.look.cat = slots[key].cat or WeaponCategory(key)
	D.look.page = 1
	D.look.picked = nil
	if not quiet then
		Sound("UI_TRANSMOG_GEAR_SLOT_CLICK")
		LK.Search()
	end
	LK.Read()
	LK.Draw()
end

function LK.SetWeapon(cat)
	D.look.weapon[D.look.slot] = cat
	D.look.cat = cat
	D.look.page = 1
	D.look.picked = nil
	LK.Search()
	LK.Read()
	LK.Draw()
end

-- the class (the client's; a weapon category first goes back to Head, as the game's)
function LK.SetClass(cls)
	local s = LK.Slots()[D.look.slot]
	if not (s and s.cat) then
		D.look.slot = "HEAD"
		D.look.cat = (LK.Slots().HEAD or {}).cat
	end
	TC("SetClassFilter", cls)
	Page.Changed()
end

local function CompareLook(a, b)
	if a.isUsable ~= b.isUsable then
		return a.isUsable
	end
	if a.isFavorite ~= b.isFavorite then
		return a.isFavorite
	end
	if a.canDisplayOnPlayer ~= b.canDisplayOnPlayer then
		return a.canDisplayOnPlayer
	end
	if a.hasActiveRequiredHoliday ~= b.hasActiveRequiredHoliday then
		return a.hasActiveRequiredHoliday
	end
	if a.minIlvl and b.minIlvl then
		return a.minIlvl < b.minIlvl
	end
	if a.uiOrder and b.uiOrder then
		return a.uiOrder > b.uiOrder
	end
	return a.visualID > b.visualID
end

-- the looks of the active category (the client's filtered list, collected only, no hidden looks), camelot's order
function LK.Read()
	wipe(C.looks)
	local cat = LookCat()
	local list = cat and TC("GetCategoryAppearances", cat)
	if type(list) == "table" then
		for _, a in ipairs(list) do
			local v = type(a) == "table" and Id(a.visualID)
			if v and Yes(a.isCollected) and not Yes(a.isHideVisual) then
				C.looks[#C.looks + 1] = { visualID = v, isFavorite = Yes(a.isFavorite), isUsable = Yes(a.isUsable),
					canDisplayOnPlayer = Yes(a.canDisplayOnPlayer), minIlvl = Num(a.minIlvl), uiOrder = Num(a.uiOrder),
					hasActiveRequiredHoliday = Yes(a.hasActiveRequiredHoliday) }
			end
		end
	end
	table.sort(C.looks, CompareLook)
	local per = L.TILES.cols * L.TILES.rows
	C.lookPages = max(1, ceil(#C.looks / per))
	D.look.page = max(1, min(D.look.page, C.lookPages))
end

-- a look's items (sorted as the game's), the one it shows (picked, else the first collected usable one)
local function Sources(visualID)
	local util = rawget(_G, "CollectionWardrobeUtil")
	local list = util and Call(util.GetSortedAppearanceSources, visualID, D.look.cat)
	if type(list) ~= "table" then
		list = TC("GetAppearanceSources", visualID, D.look.cat)
	end
	return type(list) == "table" and list or {}
end

local function ShownSource(visualID)
	local list = Sources(visualID)
	local chosen = C.chosen[visualID]
	local first
	for _, s in ipairs(list) do
		local id = Id(s.sourceID)
		if id and Yes(s.isCollected) then
			if id == chosen then
				return id
			end
			first = first or id
		end
	end
	return first or (list[1] and Id(list[1].sourceID))
end
Page.ShownSource = ShownSource

-- the look's tooltip (CollectionWardrobeUtil.SetAppearanceTooltip: the items valid for the class filter)
local function LookTip(owner, visualID)
	local util = rawget(_G, "CollectionWardrobeUtil")
	local cls = Num(TC("GetClassFilter")) or select(3, UnitClass("player"))
	local sources = util and Call(util.GetSortedAppearanceSourcesForClass, visualID, cls, D.look.cat)
	if type(sources) ~= "table" or #sources == 0 then
		GameTooltip_Hide()
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	local ok = pcall(util.SetAppearanceTooltip, GameTooltip, { sources = sources,
		primarySourceID = C.chosen[visualID] or ShownSource(visualID), showUseError = true })
	if not ok then
		GameTooltip_Hide()
	end
end

-- a look's favourite (TransmogUtil.ToggleFavorite: setting one on a look whose every item is only conditionally
-- collected asks first, in the book's own question)
function LK.Favorite(visualID, on)
	if on then
		local permanent = false
		for _, s in ipairs(TC("GetAppearanceSources", visualID, D.look.cat) or {}) do
			local info = Id(s.sourceID) and TC("GetAppearanceInfoBySource", s.sourceID)
			if type(info) == "table" and Yes(info.sourceIsCollectedPermanent) then
				permanent = true
				break
			end
		end
		if not permanent then
			MelloUI:Confirm({ text = G("TRANSMOG_FAVORITE_LOSE_REFUND_AND_TRADE", TEXT.favWarn), accept = "OK",
				onAccept = function()
					TC("SetIsAppearanceFavorite", visualID, true)
					Page.Changed()
				end })
			return
		end
	end
	TC("SetIsAppearanceFavorite", visualID, on and true or false)
	Page.Changed()
end

-- a look's menu (MENU_WARDROBE_ITEMS_MODEL_FILTER): the favourite, then "Transmogrify as:" and its items
function LK.Menu(visualID, from)
	local fav = Yes(TC("GetIsAppearanceFavorite", visualID))
	local rows = { { label = fav and G("TRANSMOG_ITEM_UNSET_FAVORITE", TEXT.removeFavorite)
		or G("TRANSMOG_ITEM_SET_FAVORITE", TEXT.setFavorite), kind = "do", click = function()
		CloseMenu()
		LK.Favorite(visualID, not fav)
	end } }
	local items = {}
	local shown = ShownSource(visualID)
	for _, s in ipairs(Sources(visualID)) do
		local id = Id(s.sourceID)
		if id and Yes(s.isCollected) and Yes(s.isValidSourceForPlayer ~= false) then
			local name = Txt(s.name) or "?"
			local q = Num(s.quality)
			local c = q and rawget(_G, "ITEM_QUALITY_COLORS") and ITEM_QUALITY_COLORS[q]
			items[#items + 1] = { label = c and c.hex and (c.hex .. name .. "|r") or name, kind = "check", ticked = id == shown,
				click = function()
					C.chosen[visualID] = id
					D.look.picked = visualID
					LK.Draw()
					LK.Menu(visualID, from)
				end }
		end
	end
	if #items > 0 then
		rows[#rows + 1] = { label = G("WARDROBE_TRANSMOGRIFY_AS", TEXT.transmogAs), kind = "do", dim = true }
		for _, r in ipairs(items) do
			rows[#rows + 1] = r
		end
	end
	MenuAt(from, rows)
end

-- a look clicked: Shift links the item shown, Ctrl shows it in the game's dressing room (out of a fight), the right
-- button its menu, else it is picked (you wear it on the stage)
function LK.Click(visualID, button, b)
	local src = ShownSource(visualID)
	if IsModifiedClick("CHATLINK") then
		local util = rawget(_G, "CollectionWardrobeUtil")
		Linked(util and src and Call(util.GetAppearanceItemHyperlink, { sourceID = src }))
		return
	end
	if IsModifiedClick("DRESSUP") then
		if src and not InFight() then
			Global("DressUpCollectionAppearance", src, nil, D.look.cat)
		end
		return
	end
	if button == "RightButton" then
		LK.Menu(visualID, b)
		return
	end
	D.look.picked = visualID
	MelloUI:PlayUISound("click")
	LK.Draw()
end

-- a look's tile: you wearing it (an armour slot), the weapon alone; its camera the game's; the book's slot frame
local function DrawTile(t, a)
	t.entry = a
	t.face:SetShown(a ~= nil)
	t:EnableMouse(a ~= nil)
	if not a then
		return
	end
	local src = ShownSource(a.visualID)
	local m = t.model
	local weapon = LK.Slots()[D.look.slot] and not LK.Slots()[D.look.slot].cat
	-- (2.1.116; the user, 2026-12-06, the Items page's tiles empty: "i dont see the items here") as the game's own tiles
	-- (ItemModelBaseMixin): the model shown before it is set, kept while its page is hidden (SetKeepModelOnHide at its
	-- making: a model let go on a hide was never set again, the tile's key unchanged), its camera laid again once the
	-- model has loaded (LK.ModelLoaded)
	m:SetShown(a.canDisplayOnPlayer)
	if t.shown ~= a.visualID .. ":" .. tostring(src) then
		t.shown = a.visualID .. ":" .. tostring(src)
		if weapon then
			pcall(m.SetItemAppearance, m, a.visualID)
		else
			pcall(m.SetUnit, m, "player", false, NativeForm())
			pcall(m.Undress, m)
			if src then
				pcall(m.TryOn, m, src)
			end
		end
		local cam = Num(TC("GetAppearanceCameraID", a.visualID))
		m.cameraID = cam
		if cam then
			Global("Model_ApplyUICamera", m, cam)
		end
	end
	t.icon:SetShown(not a.canDisplayOnPlayer)
	t.icon:SetTexture(src and TC("GetSourceIcon", src) or L.QUESTION)
	IconLook(t.icon, "grey")
	t.star:SetShown(a.isFavorite)
	t.band:SetShown(D.look.picked == a.visualID)
	t.bad:SetShown(not a.isUsable)
	local new = Yes(TC("IsNewAppearance", a.visualID))
	t.new:SetShown(new)
end

-- a tile's model loaded: its camera laid again (the game's ItemModelBaseMixin:OnModelLoaded; a load resets it)
function LK.ModelLoaded(m)
	if m.cameraID then
		Global("Model_ApplyUICamera", m, m.cameraID)
	end
end

local function Look_OnEnter(self)
	local a = self.entry
	if not a then
		return
	end
	if Yes(TC("IsNewAppearance", a.visualID)) then
		TC("ClearNewAppearance", a.visualID)
		self.new:Hide()
	end
	LookTip(self, a.visualID)
end

local function Look_OnClick(self, button)
	local a = self.entry
	if a then
		LK.Click(a.visualID, button, self)
	end
end
Page.Look_OnEnter, Page.Look_OnClick = Look_OnEnter, Look_OnClick

function LK.Turn(step)
	local to = max(1, min(C.lookPages or 1, D.look.page + step))
	if to ~= D.look.page then
		local was = D.look.page
		D.look.page = to
		LK.Draw()
		-- (2.1.116, the user: "Yes, them too": the book's leaf turns over the Appearances' pages; without it the game's own
		-- transmog page sound, as before)
		if not Book.TurnLeaf(Page, was, to) then
			Sound("UI_TRANSMOG_PAGE_TURN")
		end
	end
end

-- the filter (camelot's: the sources directly, collected only forced; the class line ours, the game's Class plate)
function LK.FilterRows(from)
	local cls = Num(TC("GetClassFilter"))
	local rows = {
		Opener(G("CLASS", TEXT.class) .. ": " .. (ClassName(cls) or ""), function()
			Page.ClassMenu(from, "items")
		end),
		{ label = G("CHECK_ALL", TEXT.checkAll), kind = "do", click = function()
			TC("SetAllSourceTypeFilters", true)
			Page.Changed()
		end },
		{ label = G("UNCHECK_ALL", TEXT.uncheckAll), kind = "do", click = function()
			TC("SetAllSourceTypeFilters", false)
			Page.Changed()
		end },
	}
	for i = 1, Num(TC("GetNumTransmogSources")) or 0 do
		if Yes(TC("IsValidTransmogSource", i)) then
			rows[#rows + 1] = Check(G("TRANSMOG_SOURCE_" .. i, "Source " .. i), function()
				return Yes(TC("IsSourceTypeFilterChecked", i))
			end, function(v)
				TC("SetSourceTypeFilter", i, v)
			end)
		end
	end
	if TC("IsUsingDefaultFilters") == false then
		rows[#rows + 1] = { label = Tr(TEXT.reset), kind = "do", click = function()
			TC("SetDefaultFilters")
			Page.Changed()
		end }
	end
	return rows
end

-- the weapon chip's list (MENU_WARDROBE_WEAPONS_FILTER)
function LK.WeaponMenu(from)
	local rows = {}
	for _, w in ipairs(LK.Weapons(D.look.slot)) do
		rows[#rows + 1] = { label = w.name, kind = "check", ticked = w.id == D.look.cat, click = function()
			CloseMenu()
			LK.SetWeapon(w.id)
		end }
	end
	MenuAt(from, rows, L.PLATE[1], L.PLATE[4] + 4, L.PLATE[3], #rows > 9 and 2 or 1)
end

function LK.Draw()
	if not P.built then
		return
	end
	local slots = LK.Slots()
	local key = D.look.slot
	-- the pillars: the gear slots (what you wear, or the empty slot), the picked one lit
	for i, b in ipairs(P.spots) do
		local k = LOOK_SLOTS[i]
		local s = k and slots[k]
		if s then
			local id, empty = InvSlot(k)
			local tex = id and GetInventoryItemTexture("player", id) or empty
			local name = G(SLOT_INV[k][2], SLOT_INV[k][3])
			Spot.Draw(b, { icon = tex, lit = k == key, tip = function()
				GameTooltip:SetText(name)
			end, click = function()
				LK.SetSlot(k)
			end })
		else
			Spot.Draw(b, { inert = true, empty = true })
		end
	end
	-- the plate: the slot's name, or its weapon type (a chip)
	local weapon = slots[key] and not slots[key].cat
	P.weapon:SetShown(weapon and true or false)
	P.plateText:SetShown(not weapon)
	if weapon then
		local name = ""
		for _, w in ipairs(LK.Weapons(key)) do
			if w.id == D.look.cat then
				name = w.name
			end
		end
		P.weapon.text:SetText(name)
		P.weapon:SetEnabled(#LK.Weapons(key) > 0)
	else
		Stage.Name(G(SLOT_INV[key][2], SLOT_INV[key][3]))
	end
	-- the looks
	local per = L.TILES.cols * L.TILES.rows
	local first = (D.look.page - 1) * per
	for i, t in ipairs(P.tiles) do
		DrawTile(t, C.looks[first + i])
	end
	P.empty:SetShown(#C.looks == 0)
	P.empty:SetText(Tr(TEXT.noLooks))
	P.pager.frozen = false
	Grid.Pager(C.lookPages or 1, D.look.page, L.LOOK_PAGER[1], L.LOOK_PAGER[2])
	-- the stage: you, the picked look over what you wear
	P.stageNote:Hide()
	local src = D.look.picked and ShownSource(D.look.picked)
	Stage.Wear(src and { src } or {}, false)
end

--------------------------------------------------------------------------------
-- Appearances, Sets (WardrobeSetsCollection; only where the game has sets): the base sets on the right page (the
-- picked one opens up with its label), its pieces on the pillars (collected or not), you undressed in the whole set
-- on the stage, the set's name on the plate, its variants on the chip at the foot
--------------------------------------------------------------------------------

local ST = {}
Page.Sets = ST
C.variant = {}   -- [base set] = the variant picked this session

function ST.Available()
	return Yes(TS("HasAnyValidSets"))
end

-- the variants shown of a base set (hidden-until-collected ones only once collected), in uiOrder
local function Variants(base)
	local list = {}
	local info = TS("GetSetInfo", base)
	if type(info) == "table" then
		list[1] = info
	end
	for _, v in ipairs(TS("GetVariantSets", base) or {}) do
		if type(v) == "table" and (not Yes(v.hiddenUntilCollected) or Yes(v.collected)) then
			list[#list + 1] = v
		end
	end
	table.sort(list, function(a, b)
		return (Num(a.uiOrder) or 0) < (Num(b.uiOrder) or 0)
	end)
	return list
end

-- a set's collected and total pieces (its primary appearances)
local function Counts(setID)
	local have, all = 0, 0
	for _, a in ipairs(TS("GetSetPrimaryAppearances", setID) or {}) do
		all = all + 1
		if Yes(a.collected) then
			have = have + 1
		end
	end
	return have, all
end

-- the variant shown for a base set: the one picked this session, else the favourite, else the most collected one
local function ShownVariant(base)
	local list = Variants(base)
	local picked = C.variant[base]
	local best, bestHave, fav
	for _, v in ipairs(list) do
		local id = Id(v.setID)
		if id == picked then
			return id
		end
		if Yes(v.favorite) then
			fav = id
		end
		local have = Counts(id)
		if not bestHave or have >= bestHave then
			best, bestHave = id, have
		end
	end
	return fav or best or base
end

function ST.Read()
	wipe(C.sets)
	local bases = TS("GetBaseSets")
	if type(bases) == "table" then
		for _, s in ipairs(bases) do
			local id = type(s) == "table" and Id(s.setID)
			if id then
				local shown = ShownVariant(id)
				local info = TS("GetSetInfo", shown) or s
				local have, all = Counts(shown)
				local d = { index = #C.sets + 1, kind = "set", pick = true, name = "", depth = 1, h = L.ROW_H, inkEnd = 1,
					id = id, shown = shown, title = Txt(info.name) or "", fav = Yes(s.favorite), have = have, all = all,
					valid = Yes(info.validForCharacter), new = Yes(TS("SetHasNewSources", id)),
					order = { Yes(s.favorite) and 1 or 0, Num(s.expansionID) or 0, Num(s.patchID) or 0, Num(s.uiOrder) or 0 } }
				if not (have == all and all > 0) then
					d.ink = have > 0 and INK.green or INK.grey   -- (a whole set: the plain ink)
				end
				d.under = ("%s  %s"):format(Txt(info.label) or "", Tr(TEXT.setPieces):format(have, all))
				if Yes(info.limitedTimeSet) then
					d.under = d.under .. "  " .. G("TRANSMOG_SET_LIMITED_TIME_SET", TEXT.limited)
				end
				d.how = not d.valid and "red" or have == 0 and "grey" or nil
				local first = (TS("GetSetPrimaryAppearances", shown) or {})[1]
				local src = first and Id(first.appearanceID)
				d.icon = src and TC("GetSourceIcon", src) or L.QUESTION
				d.iconTip = function()
					GameTooltip:SetText(d.title, 1, 1, 1)
					if not d.valid then
						Book.TipLine(Tr(TEXT.notAvailable), "RED_FONT_COLOR")
					end
				end
				C.sets[#C.sets + 1] = d
			end
		end
	end
	table.sort(C.sets, function(a, b)
		for k = 1, 4 do
			if a.order[k] ~= b.order[k] then
				return a.order[k] > b.order[k]
			end
		end
		return a.id > b.id
	end)
	local keep
	for i, d in ipairs(C.sets) do
		d.index = i
		if d.id == D.look.set then
			keep = true
		end
	end
	if not keep then
		D.look.set = C.sets[1] and C.sets[1].id or nil
	end
	for _, d in ipairs(C.sets) do
		if d.id == D.look.set then
			Rows.Open(d, "", "")
		end
	end
end

-- the set's menu (MENU_WARDROBE_SETS_SET): its favourite (the shown variant's, named when it has variants)
function ST.Menu(d, from)
	local list = Variants(d.id)
	local favID
	for _, v in ipairs(list) do
		if Yes(v.favorite) then
			favID = Id(v.setID)
		end
	end
	local target = favID or d.shown
	local info = TS("GetSetInfo", target)
	local desc = type(info) == "table" and Txt(info.description)
	local label
	if favID then
		label = #list > 1 and desc and G("TRANSMOG_SETS_UNFAVORITE_WITH_DESCRIPTION", "Remove Favorite (%s)"):format(desc)
			or G("TRANSMOG_ITEM_UNSET_FAVORITE", TEXT.removeFavorite)
	else
		label = #list > 1 and desc and G("TRANSMOG_SETS_FAVORITE_WITH_DESCRIPTION", "Set Favorite (%s)"):format(desc)
			or G("TRANSMOG_ITEM_SET_FAVORITE", TEXT.setFavorite)
	end
	MenuAt(from, { { label = label, kind = "do", click = function()
		CloseMenu()
		TS("SetIsFavorite", target, favID == nil)
		Page.Changed()
	end } })
end

function ST.Pick(d, row)
	if K.Clicked() == "RightButton" then
		ST.Menu(d, row)
		return
	end
	if D.look.set ~= d.id then
		D.look.set = d.id
		Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
		ST.Read()
		ST.Draw()
	end
end

-- the variant chip's list (MENU_WARDROBE_VARIANT_SETS): "name (x/y)" each
function ST.VariantMenu(from)
	local base = D.look.set
	if not base then
		return
	end
	local rows = {}
	local shown = ShownVariant(base)
	for _, v in ipairs(Variants(base)) do
		local id = Id(v.setID)
		local have, all = Counts(id)
		rows[#rows + 1] = { label = G("ITEM_SET_NAME", "%s (%d/%d)"):format(Txt(v.description) or Txt(v.name) or "",
			have, all), kind = "check", ticked = id == shown, click = function()
			CloseMenu()
			C.variant[base] = id
			ST.Read()
			ST.Draw()
		end }
	end
	MenuAt(from, rows, L.VARIANT[1], L.VARIANT[2] - 40 - 30 * #rows, L.VARIANT[3])
end

-- a piece's look of the shown set on the pillars, by its slot
local INV_SPOT = { INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CLOAK = 4, INVTYPE_CHEST = 5,
	INVTYPE_ROBE = 5, INVTYPE_BODY = 6, INVTYPE_TABARD = 7, INVTYPE_WRIST = 8, INVTYPE_HAND = 9, INVTYPE_WAIST = 10,
	INVTYPE_LEGS = 11, INVTYPE_FEET = 12, INVTYPE_WEAPON = 17, INVTYPE_2HWEAPON = 17, INVTYPE_WEAPONMAINHAND = 17,
	INVTYPE_WEAPONOFFHAND = 18, INVTYPE_SHIELD = 18, INVTYPE_HOLDABLE = 18, INVTYPE_RANGED = 19,
	INVTYPE_RANGEDRIGHT = 19, INVTYPE_THROWN = 19, INVTYPE_RELIC = 19 }

function ST.Draw()
	if not P.built then
		return
	end
	setList.Draw()
	local base = D.look.set
	local shown = base and ShownVariant(base)
	local info = shown and TS("GetSetInfo", shown)
	P.plateText:Show()
	P.weapon:Hide()
	P.stageNote:SetShown(info == nil)
	P.stageNote:SetText(Tr(TEXT.setsNone))
	local list, sources = {}, {}
	if type(info) == "table" then
		Stage.Name(Txt(info.name) or "")
		for _, a in ipairs(TS("GetSetPrimaryAppearances", shown) or {}) do
			local src = Id(a.appearanceID)
			local si = src and TC("GetSourceInfo", src)
			if type(si) == "table" then
				sources[#sources + 1] = src
				local _, _, _, equip = Global("GetItemInfoInstant", Id(si.itemID) or 0)
				local at = INV_SPOT[Txt(equip) or ""]
				local have = Yes(a.collected)
				local visual = Id(si.visualID)
				if at and not list[at] then
					list[at] = { icon = TC("GetSourceIcon", src), how = not have and "grey" or nil,
						star = visual and Yes(TC("GetIsAppearanceFavorite", visual)) or false,
						tip = function(owner)
							local slot = Num(Call(API("C_Transmog", "GetSlotForInventoryType"), Num(si.invType) or 0))
								or InvSlot(LOOK_SLOTS[at] or "HEAD")
							local slotSources = slot and TS("GetSourcesForSlot", shown, slot)
							local util = rawget(_G, "CollectionWardrobeUtil")
							if type(slotSources) ~= "table" or #slotSources == 0 then
								slotSources = { si }
							end
							GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
							if not (util and pcall(util.SetAppearanceTooltip, GameTooltip, { sources = slotSources,
								primarySourceID = src, showUseError = true })) then
								GameTooltip:SetText(Txt(si.name) or "")
							end
						end,
						click = function(button, b)
							if IsModifiedClick("CHATLINK") then
								local util = rawget(_G, "CollectionWardrobeUtil")
								Linked(util and Call(util.GetAppearanceItemHyperlink, { sourceID = src }))
							elseif IsModifiedClick("DRESSUP") then
								if not InFight() then
									Global("DressUpVisual", src)
								end
							elseif button == "RightButton" and have and visual then
								local fav = Yes(TC("GetIsAppearanceFavorite", visual))
								MenuAt(b, { { label = fav and G("TRANSMOG_ITEM_UNSET_FAVORITE", TEXT.removeFavorite)
									or G("TRANSMOG_ITEM_SET_FAVORITE", TEXT.setFavorite), kind = "do", click = function()
										CloseMenu()
										TC("SetIsAppearanceFavorite", visual, not fav)
										Page.Changed()
									end } })
							end
						end }
				end
			end
		end
		Stage.Wear(sources, true)
	else
		Stage.Name("")
		Stage.Use(nil)
	end
	for i, b in ipairs(P.spots) do
		Spot.Draw(b, list[i] or { inert = true, empty = true })
	end
	-- the variant chip: shown with more than one variant
	local variants = base and Variants(base) or {}
	P.variant:SetShown(#variants > 1)
	if #variants > 1 and type(info) == "table" then
		P.variant.text:SetText(Txt(info.description) or Txt(info.name) or "")
	end
	P.empty:SetShown(#C.sets == 0)
	P.empty:SetText(Tr(TEXT.setsNone))
end

function ST.FilterRows(from)
	local COLLECTED = Const("LE_TRANSMOG_SET_FILTER_COLLECTED", 1)
	local UNCOLLECTED = Const("LE_TRANSMOG_SET_FILTER_UNCOLLECTED", 2)
	local PVE = Const("LE_TRANSMOG_SET_FILTER_PVE", 3)
	local PVP = Const("LE_TRANSMOG_SET_FILTER_PVP", 4)
	local cls = Num(TS("GetTransmogSetsClassFilter"))
	local rows = {
		Opener(G("CLASS", TEXT.class) .. ": " .. (ClassName(cls) or ""), function()
			Page.ClassMenu(from, "sets")
		end),
	}
	for _, f in ipairs({ { COLLECTED, "COLLECTED", TEXT.collected }, { UNCOLLECTED, "NOT_COLLECTED", TEXT.notCollectedF },
		{ PVE, "TRANSMOG_SET_PVE", TEXT.pvE }, { PVP, "TRANSMOG_SET_PVP", TEXT.pvP } }) do
		rows[#rows + 1] = Check(G(f[2], f[3]), function()
			return Yes(TS("GetBaseSetsFilter", f[1]))
		end, function(v)
			TS("SetBaseSetsFilter", f[1], v)
		end)
	end
	if TS("IsUsingDefaultBaseSetsFilters") == false then
		rows[#rows + 1] = { label = Tr(TEXT.reset), kind = "do", click = function()
			TS("SetDefaultBaseSetsFilters")
			Page.Changed()
		end }
	end
	return rows
end

--------------------------------------------------------------------------------
-- the toys' secure covers (made before a fight: BookFight.lua's Book.Secure): one over each Toy Box tile and Use,
-- on a holder of the page's own that shows only on the Toy Box (a ribbon or a key turns it in a fight through the
-- page's secure driver); armed out of a fight with the toys they show, whatever ribbon is open, so a fight begun on
-- another ribbon still uses them there
--------------------------------------------------------------------------------

local TH   -- the toys' covers' holder (a secure frame on the page's own secure holder)
local driver

local function ToyHolder(parent)
	if not TH and not InCombatLockdown() and parent then
		TH = CreateFrame("Frame", nil, parent, "SecureHandlerBaseTemplate")
		TH:SetShown(D.view == "toys")
		local d = Page.Driver()
		if d then
			d:SetFrameRef("toys", TH)
		end
	end
	return TH
end

local function ArmToy(cover, id, fanfare)
	if not cover or InFight() then
		return
	end
	local on = id ~= nil and not fanfare
	cover:SetAttribute("toy", on and id or nil)
	cover:SetAttribute("type1", on and "toy" or "mellonone")
end

-- Use's cover: the picked toy
function TY.ArmUse()
	if InFight() then
		return
	end
	if P.useCover then
		local t = D.toy and TY.Info(D.toy)
		P.useCover:SetAttribute("toy", t and t.owned and not t.fanfare and D.toy or nil)
	end
end

-- the Toy Box read and its covers armed (its tiles drawn on their hidden ribbon too)
function TY.Arm()
	if InFight() or not P.built then
		return
	end
	TY.Read()
	local first = (D.toyPage - 1) * L.GRID.per
	for i, t in ipairs(P.grid) do
		local id = C.toyIds[first + i]
		Grid.Draw(t, id and ToyEntry(id) or nil)
	end
	TY.ArmUse()
end

do
	local Run = rawget(_G, "ExecuteFrameScript")

	-- a part's own script run (with its hooks: the game's ExecuteFrameScript)
	local function PassScript(part, script, ...)
		if Run then
			pcall(Run, part, script, ...)
			return
		end
		local fn = part:GetScript(script)
		if fn then
			fn(part, ...)
		end
	end

	-- a cover hands the part under it the pointer: its light, its tooltip, its pressed look
	local function Forward(b, part)
		b:HookScript("OnEnter", function()
			PassScript(part, "OnEnter")
			if part.LockHighlight then
				part:LockHighlight()
			end
		end)
		b:HookScript("OnLeave", function()
			PassScript(part, "OnLeave")
			if part.UnlockHighlight then
				part:UnlockHighlight()
			end
		end)
		b:HookScript("OnMouseDown", function(_, button)
			PassScript(part, "OnMouseDown", button)
		end)
		b:HookScript("OnMouseUp", function(_, button)
			PassScript(part, "OnMouseUp", button)
		end)
	end
	Page.Forward = Forward

	local function Cover_PostClick(self, button)
		local t = self.target
		local fn = t and t:GetScript("OnClick")
		if fn then
			fn(t, button)
		end
	end

	local function Cover_OnDrag(self)
		local t = self.target
		local fn = t and t:GetScript("OnDragStart")
		if fn then
			fn(t)
		end
	end

	local function Cover_OnWheel(_, delta)
		TY.Turn(delta > 0 and -1 or 1)
	end

	-- a tile's cover: a plain left click uses the toy it holds (type "toy"); every click then reaches the tile (pick,
	-- link, menu); a modified click uses nothing (S.Modifiers: its type no handler has)
	local function ToyCover(b, target)
		local th = ToyHolder(b:GetParent())
		if th then
			b:SetParent(th)
		end
		target.cover, b.target = b, target
		b:RegisterForDrag("LeftButton")
		local S = Spells()
		if S and S.Modifiers then
			S.Modifiers(b)
		end
		b:SetScript("PostClick", Cover_PostClick)
		b:SetScript("OnDragStart", Cover_OnDrag)
		b:EnableMouseWheel(true)
		b:SetScript("OnMouseWheel", Cover_OnWheel)
		Forward(b, target)
		local e = target.entry
		ArmToy(b, e and e.toy, e and e.fanfare)
	end
	Page.ToyCover = ToyCover

	-- Use's cover (out of a fight only: in one the toy itself is clicked)
	local function UseCover(b, target)
		local th = ToyHolder(b:GetParent())
		if th then
			b:SetParent(th)
		end
		P.useCover, b.target = b, target
		b:SetAttribute("type1", "toy")
		local t = D.toy and TY.Info(D.toy)
		b:SetAttribute("toy", t and t.owned and not t.fanfare and D.toy or nil)
		Forward(b, target)
	end
	Page.UseCover = UseCover

	-- a ribbon's cover: its turn through the page's driver (the toys' holder shown with the Toy Box, in a fight too)
	local RIBBON_SNIPPET = [[
		local d = self:GetFrameRef("driver")
		local c = self:GetAttribute("chapter")
		if d and c then
			d:RunAttribute("turn", "chapter", c)
		end
	]]
	local function RibbonCover(b, r)
		b:RegisterForClicks("LeftButtonUp")
		b:SetFrameRef("driver", Page.Driver())
		b:SetAttribute("chapter", r.view)
		b:SetAttribute("_onclick", RIBBON_SNIPPET)
		r.cover = b
		Forward(b, r)
	end
	Page.RibbonCover = RibbonCover
end

--------------------------------------------------------------------------------
-- the views shown, the ribbons, the page's driver
--------------------------------------------------------------------------------

-- the ribbons the game would show now (CollectionsJournal_ValidateTab: with "only show collected items" on, a
-- ribbon only with something collected); out of a fight
local function ShownViews()
	wipe(VIEWS)
	local only = OnlyCollected()
	for _, v in ipairs(ALL_VIEWS) do
		local ok = true
		if only then
			if v == "mounts" then
				ok = Yes(MJ("HasDisplayableMount"))
			elseif v == "pets" then
				local _, owned = PJ("GetNumPets")
				ok = (Num(owned) or 0) > 0
			elseif v == "toys" then
				ok = Yes(TBI("HasAnyToy"))
			else
				ok = Yes(TC("HasAnyAppearance"))
			end
		end
		if ok then
			VIEWS[#VIEWS + 1] = v
		end
	end
	if #VIEWS == 0 then
		VIEWS[1] = "mounts"
	end
end
Page.ShownViews = ShownViews

local function Has(view)
	for _, v in ipairs(VIEWS) do
		if v == view then
			return true
		end
	end
	return false
end

local function DrawRibbons()
	for i, r in ipairs(P.ribbons) do
		local key = VIEWS[i]
		r.view = key
		local on = key ~= nil
		r:SetShown(on)
		r.art:SetShown(on)
		if on then
			local rb = RIBBON[key]
			r.icon:SetTexture(rb[1])
			local name = G(rb[2], rb[3])
			r.label:SetText(name)
			Book.Fit(r.label, U(r.nameW))
			r.tipTitle = name
			local lit = key == D.view
			r.rest:SetShown(not lit)
			r.lit:SetShown(lit)
			Book.Light(r.label, lit and "lit" or "plate")
			if r.cover and not InFight() then
				r.cover:SetAttribute("chapter", key)
			end
		end
	end
end

local function ShowView()
	local v = D.view
	local looks = v == "appearances"
	local sets = looks and D.look.mode == "sets"
	P.mountsView:SetShown(v == "mounts")
	P.petsView:SetShown(v == "pets")
	P.toysView:SetShown(v == "toys")
	P.appearView:SetShown(looks)
	P.itemsView:SetShown(looks and not sets)
	P.setsView:SetShown(sets)
	P.itemsBtn:SetPicked(not sets)
	P.setsBtn:SetPicked(sets)
	P.setsBtn:SetShown(ST.Available())
	P.titleText:SetText(G(RIBBON[v][2], RIBBON[v][3]))
	P.count:SetShown(not looks)
	P.filter:SetShown(not looks and not OnlyCollected())
	P.act:SetShown(not looks)
	P.rider:SetShown(v == "mounts")
	P.pager:SetShown(v == "toys" or (looks and not sets))
	P.empty:Hide()
	P.weapon:Hide()
	P.plateText:Show()
	P.variant:Hide()
	P.stageNote:Hide()
	for _, b in ipairs(P.spots) do
		b:SetShown(looks)
	end
	DrawRibbons()
end

-- the shown ribbon's lists read again (the client's filtered lists)
function Page.Read()
	local v = D.view
	if v == "mounts" then
		MT.Read()
	elseif v == "pets" then
		PT.Read()
	elseif v == "toys" then
		TY.Read()
	elseif D.look.mode == "sets" then
		ST.Read()
	else
		LK.Read()
		-- (a look the game opened the window on: the page holding it)
		local find = D.look.find
		if find then
			D.look.find = nil
			local per = L.TILES.cols * L.TILES.rows
			for i, a in ipairs(C.looks) do
				if a.visualID == find then
					D.look.page = ceil(i / per)
				end
			end
		end
	end
end

function Page.Redraw(force)
	if not P.built then
		return
	end
	local v = D.view
	if v == "mounts" then
		MT.Draw(force)
	elseif v == "pets" then
		PT.Draw(force)
	elseif v == "toys" then
		TY.Draw()
	elseif D.look.mode == "sets" then
		ST.Draw()
	else
		LK.Draw()
	end
end

-- a filter, a favourite or a search changed by the player: read, drawn, the open list built again
function Page.Changed()
	Page.Read()
	Page.Redraw()
	if P.menu and P.menu.frame:IsShown() and menu.again then
		menu.again()
	end
end

local function Update()
	if not P.built then
		return
	end
	ShowView()
	Page.Redraw()
end
Page.Update = Update

-- the cooldowns laid again (the swipes; nothing read)
local function Cooldowns()
	for _, list in ipairs({ P.grid, P.spots }) do
		for _, t in ipairs(list) do
			local e = t.entry
			if e and e.cd then
				ItemCooldown(t.cd, e.cd)
			end
		end
	end
	if D.view == "toys" then
		TY.Stage()
	elseif D.view == "pets" then
		petList.Draw()
	end
end

-- the chapter keys' and the ribbons' secure driver (BookFight.lua: "at" says whether the open page shows that ribbon,
-- "turn" turns to it, the toys' covers shown with the Toy Box): VIEW and the ribbons shown kept in step out of a fight
local AT = [[
	local c = ...
	return c ~= nil and VIEW == c
]]
local TURN = [[
	local how, c = ...
	if how == "chapter" and c then
		if not self:GetAttribute("has-" .. c) then
			c = self:GetAttribute("first") or c
		end
		VIEW = c
		local th = self:GetFrameRef("toys")
		if th then
			if c == "toys" then
				th:Show()
			else
				th:Hide()
			end
		end
		self:CallMethod("Turn", c)
	end
]]

local function SyncDriver()
	if InCombatLockdown() then
		return
	end
	if driver then
		for _, v in ipairs(ALL_VIEWS) do
			driver:SetAttribute("has-" .. v, Has(v) or nil)
		end
		driver:SetAttribute("first", VIEWS[1] or "mounts")
		driver:Execute(("VIEW = %q"):format(D.view))
	end
	if TH then
		TH:SetShown(D.view == "toys")
	end
end

function Page.Driver()
	if not driver and not InCombatLockdown() then
		driver = CreateFrame("Frame", "MelloUIBookCollectionsDriver", UIParent, "SecureHandlerBaseTemplate")
		driver:Hide()
		driver:SetAttribute("at", AT)
		driver:SetAttribute("turn", TURN)
		driver.Turn = function(_, c)
			local was = D.view
			Page.SetView(c, true)
			if was ~= D.view and Book.frame and Book.frame:IsShown() then
				Book.TurnView(Page, was, D.view, VIEWS)   -- (the leaf turns: BookTurn.lua)
			end
		end
		if #VIEWS == 0 then
			ShownViews()
		end
		SyncDriver()
	end
	return driver
end

-- a ribbon's search: the mounts' cleared as their ribbon is left (MountJournal's OnHide), the appearances' too
-- (Items' and Sets' OnHide), the box emptied with it; the pets' and toys' kept (the client's)
local function LeaveSearch(view)
	local text = D.search[view]
	if not text or text == "" then
		return
	end
	if view == "mounts" then
		D.search.mounts = ""
		MJ("SetSearch", "")
	elseif view == "appearances" then
		D.search.appearances = ""
		TC("ClearSearch", D.look.mode == "sets" and SEARCH_SETS or SEARCH_ITEMS)
	end
end

local function Search_Changed(box)
	local text = Txt(box:GetText()) or ""
	local v = D.view
	if (D.search[v] or "") == text then
		return
	end
	if v == "toys" and InFight() then
		box:SetText(D.search.toys or "")   -- (the Toy Box stays as it is in a fight: its covers hold their toys)
		return
	end
	D.search[v] = text
	if v == "mounts" then
		MJ("SetSearch", text)
	elseif v == "pets" then
		if text == "" then
			PJ("ClearSearchFilter")
		else
			PJ("SetSearchFilter", text)
		end
	elseif v == "toys" then
		TB("SetFilterString", text)
		D.toyPage = 1
	else
		D.look.page = 1
		LK.Search()
	end
	Page.Changed()
end

-- a ribbon's painting: Mounts, Pets and the Toy Box on the big stage (no slot frames), Appearances on the Character
-- spread's slots (the user, 2026-12-06: "Yes, i agree")
local function ArtFor(view)
	return view == "appearances" and "collections" or "collections_stage"
end
Page.ArtFor = ArtFor

function Page.SetView(view, quiet)
	if not InFight() then
		ShownViews()
	end
	if not Has(view) then
		view = VIEWS[1] or "mounts"
	end
	local was = D.view
	local changed = was ~= view
	if changed then
		LeaveSearch(was)
	end
	D.view = view
	local art = ArtFor(view)
	if Page.art ~= art then
		Page.art = art
		if Book.page == Page and Book.Repaint then
			Book.Repaint()
		end
	end
	local db = Saved()
	if db then
		db.collView = view
	end
	SyncDriver()
	if not P.built then
		return
	end
	CloseMenu()
	if changed and not quiet then
		Book.TurnView(Page, was, view, VIEWS)
	end
	if P.search then
		P.search:SetText(D.search[view] or "")
		P.search.hint:SetShown(P.search:GetText() == "" and not P.search:HasFocus())
	end
	D.toyHover = nil
	if view == "appearances" then
		LK.Search()
	end
	Page.Read()
	Update()
	if not InFight() and Book.frame and Book.frame:IsShown() and Book.page == Page then
		Book.LaySecure()
	end
end

-- Items / Sets (the Appearances' two tabs): the search of the one left cleared, page 1 of the other
local function SetLookMode(mode)
	if mode == "sets" and not ST.Available() then
		mode = "items"
	end
	if D.look.mode == mode then
		return
	end
	LeaveSearch("appearances")
	if P.search then
		P.search:SetText("")
	end
	D.look.mode = mode
	CloseMenu()
	LK.Search()
	Page.Read()
	Update()
end
Page.SetLookMode = SetLookMode

-- Mount / Summon / Use (the toys' Use: its secure cover)
function Page.Act()
	local v = D.view
	if v == "mounts" then
		MT.Act()
	elseif v == "pets" then
		PT.Act()
	end
end

function Page.ActTip(owner)
	local v = D.view
	if v == "mounts" then
		MT.ActTip(owner)
		return
	elseif v == "pets" then
		PT.ActTip(owner)
		return
	end
	GameTooltip:SetText(owner.text and owner.text:GetText() or "", 1, 1, 1)
	if v == "toys" then
		if InFight() then
			Book.TipLine(Tr(TEXT.useFight), "RED_FONT_COLOR")
		end
	end
end

-- a page turned on the Toy Box or Items
function Page.Turn(step)
	local v = D.view
	if v == "toys" then
		TY.Turn(step)
	elseif v == "appearances" and D.look.mode ~= "sets" then
		LK.Turn(step)
	end
end

-- the Filter plate's list (the shown ribbon's own entries)
function Page.FilterMenu(from)
	local v = D.view
	local rows
	if v == "mounts" then
		rows = MT.FilterRows(from)
	elseif v == "pets" then
		rows = PT.FilterRows(from)
	elseif v == "toys" then
		rows = TY.FilterRows(from)
	elseif D.look.mode == "sets" then
		rows = ST.FilterRows(from)
	else
		rows = LK.FilterRows(from)
	end
	local r = from == P.lookFilter and L.LOOK_FILTER or L.FILTER
	MenuAt(from, rows, L.RX + 120, r[4] + 6, L.RX1, #rows > 9 and 2 or 1, function()
		Page.FilterMenu(from)
	end)
end

--------------------------------------------------------------------------------
-- the pad (BookPad.lua asks): A picks and uses (a toy through its cover), X and Y a row's or a tile's acts; LB / RB
-- the ribbons
--------------------------------------------------------------------------------

local function MenuFirst()
	return P.menu and P.menu.First()
end

local function FirstShown(list)
	for _, t in ipairs(list) do
		if t.entry and t:IsVisible() then
			return t
		end
	end
	return nil
end

function Page.PadFirst()
	local v = D.view
	if v == "mounts" then
		return mountList.PadFirst() or P.filter
	elseif v == "pets" then
		return petList.PadFirst() or P.filter
	elseif v == "toys" then
		return FirstShown(P.grid) or P.filter
	elseif D.look.mode == "sets" then
		return setList.PadFirst() or P.itemsBtn
	end
	return FirstShown(P.tiles) or P.itemsBtn
end

-- the toys' secure covers are A's buttons on the Toy Box (a plain click on their own name: the toy used, in a fight too)
function Page.PadTarget(c)
	if D.view ~= "toys" or not c then
		return nil
	end
	local cover = c.cover or (c == P.act and P.useCover) or nil
	return cover and cover:IsVisible() and cover:GetName() or nil
end

local function Fav(label, fn)
	return { label, fn }
end

function Page.PadKeys(c)
	if not c then
		return nil
	end
	local d = c.data
	if d and d.kind == "mount" then
		local info = MT.Info(d.id)
		local keys = { A = G("SELECT", "Select") }
		if info and info.collected then
			keys.X = { info.new and G("UNWRAP", TEXT.unwrap) or info.active and G("BINDING_NAME_DISMOUNT", TEXT.dismount)
				or G("MOUNT", TEXT.mount), function()
				D.mount = d.id
				MT.Summon(d.id)
				Page.Redraw()
			end }
			if not info.new then
				keys.Y = Fav(info.fav and G("BATTLE_PET_UNFAVORITE", TEXT.removeFavorite)
					or G("BATTLE_PET_FAVORITE", TEXT.setFavorite), function()
					MT.Favorite(d.id, not info.fav)
				end)
			end
		end
		return keys
	end
	if d and d.kind == "pet" then
		local keys = { A = G("SELECT", "Select") }
		local card = d.guid and PT.Card(d.key)
		if card and not card.revoked and not card.locked then
			keys.X = { card.summoned and G("PET_DISMISS", TEXT.dismiss) or G("BATTLE_PET_SUMMON", TEXT.summon), function()
				PJ("SummonPetByGUID", card.guid)
			end }
			keys.Y = Fav(card.fav and G("BATTLE_PET_UNFAVORITE", TEXT.removeFavorite)
				or G("BATTLE_PET_FAVORITE", TEXT.setFavorite), function()
				PJ("SetFavorite", card.guid, card.fav and 0 or 1)
			end)
		end
		return keys
	end
	if d and d.kind == "set" then
		return { A = G("SELECT", "Select"), Y = Fav(G("TRANSMOG_ITEM_SET_FAVORITE", TEXT.setFavorite), function()
			ST.Menu(d, c)
			Refocus(MenuFirst)
		end) }
	end
	if c.isToy and c.entry then
		local e = c.entry
		local keys = { A = (e.toy and not e.fanfare) and G("USE", TEXT.use) or G("SELECT", "Select") }
		local t = e.id and TY.Info(e.id)
		if t and t.owned and not InFight() then
			keys.X = Fav(t.fav and G("BATTLE_PET_UNFAVORITE", TEXT.removeFavorite)
				or G("BATTLE_PET_FAVORITE", TEXT.setFavorite), function()
				TB("SetIsFavorite", e.id, not t.fav)
				Page.Changed()
			end)
		end
		return keys
	end
	if c.isLook and c.entry then
		local a = c.entry
		return { A = G("SELECT", "Select"), X = Fav(a.isFavorite and G("TRANSMOG_ITEM_UNSET_FAVORITE", TEXT.removeFavorite)
			or G("TRANSMOG_ITEM_SET_FAVORITE", TEXT.setFavorite), function()
			LK.Favorite(a.visualID, not a.isFavorite)
		end), Y = { G("OPTIONS", "Options"), function()
			LK.Menu(a.visualID, c)
			Refocus(MenuFirst)
		end } }
	end
	if P.search and c == P.search then
		local keys = { A = G("SEARCH", "Search") }
		if (Txt(c:GetText()) or "") ~= "" then
			keys.X = { G("NARRATION_OBJECT_CLEAR_BUTTON", "Clear"), function()
				c:SetText("")
				c:ClearFocus()
				Search_Changed(c)
			end }
		end
		return keys
	end
	return nil
end

-- A on a plate with a list (Filter, the weapon type, the variant): its list, the focus on the first row
function Page.PadPress(c)
	if c and c.menuFn then
		if c:IsEnabled() then
			c.menuFn(c)
			if P.menu and P.menu.frame:IsShown() then
				Refocus(MenuFirst)
			end
		end
		return true
	end
	return false
end

function Page.PadStep()
	return P.menu and P.menu.PadStep() or nil
end

function Page.PadFocus(c)
	if P.menu then
		P.menu.PadFocus(c)
	end
end

local shoulders
function Page.PadShoulders()
	if not P.built then
		return nil
	end
	if not shoulders then
		shoulders = { vertical = true, skip = {}, focus = Page.PadFirst }
		function shoulders.step(step)
			local at = 1
			for i, key in ipairs(VIEWS) do
				if key == D.view then
					at = i
				end
			end
			local to = VIEWS[at + (step > 0 and 1 or -1)]
			-- (the Toy Box's covers turn only through the secure ribbons in a fight: not with the shoulders then)
			if not to or (InFight() and (to == "toys" or D.view == "toys")) then
				return false
			end
			Page.SetView(to)
			return true
		end
	end
	wipe(shoulders.skip)
	for _, r in ipairs(P.ribbons) do
		shoulders.skip[r] = true
	end
	shoulders.first, shoulders.last = P.ribbons[1], P.ribbons[#VIEWS]
	return shoulders
end

--------------------------------------------------------------------------------
-- the page made (its first show, or Book.Prepare as a fight starts: its toys' covers made before it)
--------------------------------------------------------------------------------

do
	local function Chip(parent, r, fn)
		local c = K.Chip(parent, r, fn)
		c.menuFn = fn
		return c
	end

	local function View(holder)
		local v = CreateFrame("Frame", nil, holder)
		v:SetAllPoints(holder)
		v:SetFrameLevel(holder:GetFrameLevel() + 3)
		v:Hide()
		return v
	end

	local function Wheel(_, delta)
		Page.Turn(delta > 0 and -1 or 1)
	end

	-- a spot: one of the Character spread's painted slots (its icon cut to the slot's shape)
	local function MakeSpot(holder, i)
		local x0, y0, x1, y1 = SpotRect(i)
		local b = CreateFrame("Button", nil, holder)
		Book.Rect(b, x0 + 1.5, y0 + 1.5, x1 - 1.5, y1 - 1.5)
		b:SetFrameLevel(holder:GetFrameLevel() + 10)
		b.aspect = (x1 - x0) / (y1 - y0)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:RegisterForDrag("LeftButton")
		b.dim = Texture(b, "ARTWORK", 0)
		b.dim:SetAllPoints()
		b.dim:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
		b.dim:SetDesaturated(true)
		b.dim:SetAlpha(0.35)
		b.dim:Hide()
		b.icon = Texture(b, "ARTWORK", 1)
		b.icon:SetAllPoints()
		Crop(b.icon, b.aspect)
		b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
		b.cd:SetAllPoints()
		b.cd:SetDrawEdge(false)
		b.band = Texture(b, "OVERLAY", 1)
		b.band:SetAllPoints()
		b.band:SetTexture("Interface\\Buttons\\CheckButtonHilight")
		b.band:SetBlendMode("ADD")
		b.band:Hide()
		b.star = Texture(b, "OVERLAY", 3)
		Star(b.star, true)
		Book.Rect(b.star, x0 - 6, y0 - 6, x0 - 6 + L.STAR, y0 - 6 + L.STAR)
		b.star:Hide()
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
		hl:SetBlendMode("ADD")
		Perf.SetScript(b, "OnClick", Spot_OnClick)
		Perf.SetScript(b, "OnEnter", Spot_OnEnter)
		Perf.SetScript(b, "OnLeave", Spot_OnLeave)
		Perf.SetScript(b, "OnDragStart", Spot_OnDrag)
		b:EnableMouse(false)
		return b
	end

	-- a Toy Box tile: the icon in the Spellbook's slot rim, the name and a line under it; its cooldown, star and
	-- NEW glow (the game's)
	local function MakeTile(parent, i)
		local g = L.GRID
		local x, y = Grid.Place(i)
		local t = CreateFrame("Button", nil, parent)
		Book.Rect(t, x, y, x + g.colw - 8, y + g.rowh - 6)
		t:SetFrameLevel(parent:GetFrameLevel() + 4)
		t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		t:RegisterForDrag("LeftButton")
		t.index = i
		local f = CreateFrame("Frame", nil, t)
		f:SetAllPoints(t)
		t.face = f
		t.band = Book.Piece(f, "band", "BACKGROUND", 1)
		Book.Rect(t.band, x - 6, y, x + g.colw - 6, y + g.rowh - 6)
		local iy = y + (g.rowh - 6 - g.icon) / 2
		t.icon = Texture(f, "ARTWORK", 1)
		t.rim = Texture(f, "ARTWORK", 2)
		K.Rimmed(t, x + 10, iy, g.icon)
		t.glow = Texture(f, "OVERLAY", 1)
		t.glow:SetBlendMode("ADD")
		Book.Rect(t.glow, x + 10 - 16, iy - 16, x + 10 + g.icon + 16, iy + g.icon + 16)
		t.cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
		t.cd:SetAllPoints(t.icon)
		t.cd:SetDrawEdge(false)
		t.star = Texture(f, "OVERLAY", 3)
		Star(t.star, true)
		Book.Rect(t.star, x + 2, iy - 8, x + 2 + L.STAR, iy - 8 + L.STAR)
		t.name = K.Text(f, "GameFontNormal", "ink")
		t.sub = K.Text(f, "GameFontHighlightSmall", "ink")
		local hl = t:CreateTexture(nil, "HIGHLIGHT")
		hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
		hl:SetBlendMode("ADD")
		hl:SetAllPoints(t.icon)
		Perf.SetScript(t, "OnClick", Tile_OnClick)
		Perf.SetScript(t, "OnEnter", Tile_OnEnter)
		Perf.SetScript(t, "OnLeave", Tile_OnLeave)
		Perf.SetScript(t, "OnDragStart", Tile_OnDrag)
		t:EnableMouseWheel(true)
		Perf.SetScript(t, "OnMouseWheel", Wheel)
		f:Hide()
		t:EnableMouse(false)
		return t
	end

	-- a look's tile: you wearing it (or the weapon alone) in the flyout's slot frame; the game's picked border, its
	-- unusable mark, NEW with the game's glow
	local function MakeLook(parent, i)
		local T = L.TILES
		local k = i - 1
		local x = T.x + (k % T.cols) * (T.w + T.gx)
		local y = T.y + floor(k / T.cols) * (T.h + T.gy)
		local t = CreateFrame("Button", nil, parent)
		Book.Rect(t, x, y, x + T.w, y + T.h)
		t:SetFrameLevel(parent:GetFrameLevel() + 4)
		t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		t.index, t.isLook = i, true
		local f = CreateFrame("Frame", nil, t)
		f:SetAllPoints(t)
		t.face = f
		t.frame = Texture(f, "ARTWORK", 2)
		SlotFrame(t.frame)
		t.frame:SetAllPoints()
		t.model = CreateFrame("DressUpModel", nil, f)
		Book.Rect(t.model, x + 8, y + 8, x + T.w - 8, y + T.h - 8)
		t.model:SetFrameLevel(f:GetFrameLevel() + 1)
		t.model:EnableMouse(false)
		pcall(t.model.SetKeepModelOnHide, t.model, true)   -- (the game's tiles': DrawTile's note)
		Perf.SetScript(t.model, "OnModelLoaded", LK.ModelLoaded)
		local over = CreateFrame("Frame", nil, f)
		over:SetAllPoints(t)
		over:SetFrameLevel(t.model:GetFrameLevel() + 1)
		-- (over the slot frame: its middle is the painted slot's dark stone, the icon under it was never seen)
		t.icon = Texture(f, "ARTWORK", 3)
		Book.Rect(t.icon, x + 24, y + 32, x + T.w - 24, y + T.h - 32)
		t.band = Texture(over, "OVERLAY", 1)
		t.band:SetAllPoints()
		pcall(t.band.SetAtlas, t.band, "transmog-wardrobe-border-selected")
		t.band:SetBlendMode("ADD")
		t.bad = Texture(over, "OVERLAY", 2)
		pcall(t.bad.SetAtlas, t.bad, "transmog-icon-unsupported")
		Book.Rect(t.bad, x + T.w - 30, y + T.h - 30, x + T.w - 8, y + T.h - 8)
		t.star = Texture(over, "OVERLAY", 3)
		Star(t.star, true)
		Book.Rect(t.star, x + 4, y + 4, x + 4 + L.STAR, y + 4 + L.STAR)
		t.new = K.Text(over, "GameFontHighlightSmall", "ink", "CENTER")
		Paint(t.new, INK.orange)
		t.new:SetText(G("NEW_CAPS", TEXT.new))
		Book.Rect(t.new, x, y + 6, x + T.w, y + 22)
		local hl = t:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		pcall(hl.SetAtlas, hl, "transmog-wardrobe-border-highlighted")
		hl:SetBlendMode("ADD")
		Perf.SetScript(t, "OnClick", Look_OnClick)
		Perf.SetScript(t, "OnEnter", Look_OnEnter)
		Perf.SetScript(t, "OnLeave", GameTooltip_Hide)
		t:EnableMouseWheel(true)
		Perf.SetScript(t, "OnMouseWheel", Wheel)
		f:Hide()
		t:EnableMouse(false)
		return t
	end

	-- a page arrow (the Spellbook's: the side tab turned round, mirrored for Previous)
	local function Arrow_Look(a)
		local on = a:IsEnabled()
		P.Art(a.face, (on and a.held) and "page_down" or (on and a.over) and "page_lit" or "page", a.prev)
		a.face:SetAlpha(on and 1 or L.DIM_A)
		a.face:SetShown(a.needed ~= false)
	end

	local function MakeArrow(parent, prev)
		local a = CreateFrame("Button", nil, parent)
		a:SetFrameLevel(parent:GetFrameLevel() + 2)
		a.prev = prev
		a.face = Texture(a, "ARTWORK")
		a.face:SetAllPoints()
		a.Look = Arrow_Look
		a:SetScript("OnEnter", function(self)
			self.over = true
			Arrow_Look(self)
		end)
		a:SetScript("OnLeave", function(self)
			self.over, self.held = nil, nil
			Arrow_Look(self)
		end)
		a:SetScript("OnMouseDown", function(self)
			self.held = true
			Arrow_Look(self)
		end)
		a:SetScript("OnMouseUp", function(self)
			self.held = nil
			Arrow_Look(self)
		end)
		a:SetScript("OnEnable", Arrow_Look)
		a:SetScript("OnDisable", Arrow_Look)
		a:SetScript("OnClick", function(self)
			Page.Turn(self.prev and -1 or 1)
		end)
		Book.Tip(a, prev and G("PREV", "Previous") or G("NEXT", "Next"))
		return a
	end

	local function Ribbon_OnClick(self)
		if self.view then
			Page.SetView(self.view)
		end
	end

	local function Act_OnEnter(self)
		ShowTip(self, function()
			Page.ActTip(self)
		end)
	end

	local function Rider_OnClick(on)
		local db = Saved()
		if db then
			db.collRider = on and true or false
		end
		MT.Draw(true)
	end

	local function BuildStage(holder)
		local st = CreateFrame("Frame", nil, holder)
		st:SetAllPoints(holder)
		st:SetFrameLevel(holder:GetFrameLevel() + 2)
		P.stage = st
		-- the plate over the arch: the name, or Appearances' weapon type (a plate with its list)
		P.plateText = Book.Text(st, "GameFontNormal", "plate")
		Book.Rect(P.plateText, L.PLATE[1] + 20, L.PLATE[2], L.PLATE[3] - 20, L.PLATE[4])
		P.plateText:SetJustifyH("CENTER")
		P.plateText:SetJustifyV("MIDDLE")
		P.plateText:SetWordWrap(false)
		local w = Book.Button(st, L.PLATE, "", function(self)
			LK.WeaponMenu(self)
		end, G("WEAPON", TEXT.weapon))
		Book.SliceButton(w, L.PLATE)
		w:SetFrameLevel(st:GetFrameLevel() + 12)
		w.arrow = Texture(w, "ARTWORK", 3)
		W.Icon(w.arrow, "ctl_dropdown")
		local ay = (L.PLATE[2] + L.PLATE[4]) / 2
		Book.Rect(w.arrow, L.PLATE[3] - 34, ay - 8, L.PLATE[3] - 18, ay + 8)
		w.menuFn = LK.WeaponMenu
		w:Hide()
		P.weapon = w
		-- the brass buttons: turn left, turn right, back
		local turns = {
			{ function() Stage.Turn(-L.TURN_STEP) end, TEXT.turnLeft },
			{ function() Stage.Turn(L.TURN_STEP) end, TEXT.turnRight },
			{ Stage.Reset, TEXT.resetView },
		}
		P.turns = {}
		for i, a in ipairs(turns) do
			local b = CreateFrame("Button", nil, st)
			P.turns[i] = b
			local r = L.TURN[i]
			Book.Rect(b, r[1], r[2], r[3], r[4])
			b:SetFrameLevel(st:GetFrameLevel() + 10)
			b:SetScript("OnClick", function()
				MelloUI:PlayUISound("click")
				a[1]()
			end)
			Book.Tip(b, Tr(a[2]))
			local hl = b:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
			hl:SetBlendMode("ADD")
		end
		-- (the user, 2026-12-06: "these buttons are not needed on the Toy Box since its only a icon") the Toy Box's arch:
		-- its top painted again without the turn buttons (Tools/make_book_collections_stage.py's no_turns) over the
		-- painted ones, their click areas hidden with it (Stage.Use)
		local n, at, cv = L.NOTURN, L.NOTURN_AT, L.STAGE_CANVAS
		P.noTurn = Texture(st, "BACKGROUND")
		P.noTurn:SetTexture(ART .. "collections_stage.tga")
		P.noTurn:SetTexCoord(at[1] / cv[1], (at[1] + n[3] - n[1]) / cv[1], at[2] / cv[2], (at[2] + n[4] - n[2]) / cv[2])
		Book.Rect(P.noTurn, n[1], n[2], n[3], n[4])
		P.noTurn:Hide()
		-- a toy's picture on the pedestal, its lines under it
		local pic = CreateFrame("Frame", nil, st)
		pic:SetAllPoints(st)
		pic:SetFrameLevel(st:GetFrameLevel() + 3)
		pic:Hide()
		P.pic = pic
		local s = L.SHOWN
		P.picFrame = Texture(pic, "ARTWORK", 2)
		SlotFrame(P.picFrame)
		Book.Rect(P.picFrame, s[1] - 10, s[2] - 10, s[3] + 10, s[4] + 10)
		-- (2.1.116; the user, 2026-12-06, the Toy Box's pedestal an empty frame: "i dont see ... icons on the toys") the
		-- picture over the slot frame: its middle is the painted slot's dark stone, the icon under it was never seen
		P.picIcon = Texture(pic, "ARTWORK", 3)
		Book.Rect(P.picIcon, s[1] + 6, s[2] + 6, s[3] - 6, s[4] - 6)
		P.picCooldown = CreateFrame("Cooldown", nil, pic, "CooldownFrameTemplate")
		P.picCooldown:SetAllPoints(P.picIcon)
		P.picCooldown:SetDrawEdge(false)
		P.picText = Book.Text(pic, "GameFontHighlight", "plate")
		Book.Rect(P.picText, L.SHOWN_TEXT[1], L.SHOWN_TEXT[2], L.SHOWN_TEXT[3], L.SHOWN_TEXT[4])
		P.picText:SetJustifyH("CENTER")
		P.picText:SetJustifyV("TOP")
		P.picText:SetWordWrap(true)
		P.picCd = Book.Text(pic, "GameFontHighlightSmall", "plate")
		Book.Light(P.picCd, "faint")
		Book.Rect(P.picCd, L.SHOWN_CD[1], L.SHOWN_CD[2], L.SHOWN_CD[3], L.SHOWN_CD[4])
		P.picCd:SetJustifyH("CENTER")
		-- what stands here when nothing does (no mount yet, no pet picked)
		P.stageNote = Book.Text(st, "GameFontHighlight", "plate")
		Book.Light(P.stageNote, "faint")
		Book.Rect(P.stageNote, L.STAGE_NOTE[1], L.STAGE_NOTE[2], L.STAGE_NOTE[3], L.STAGE_NOTE[4])
		P.stageNote:SetJustifyH("CENTER")
		P.stageNote:SetJustifyV("MIDDLE")
		P.stageNote:SetWordWrap(true)
		P.stageNote:Hide()
		-- the spots
		for i = 1, #SPOTS do
			P.spots[i] = MakeSpot(holder, i)
		end
	end

	local function BuildRight(holder, S)
		-- the unseen twins a row's source and story are measured on
		P.measureSrc = K.Text(holder, "GameFontHighlightSmall", "ink", "LEFT", true)
		P.measureSrc:SetAlpha(0)
		P.measureLore = K.Italic(holder)
		P.measureLore:SetAlpha(0)
		P.count = K.Text(holder, "GameFontHighlight", "ink", "CENTER")
		Book.Ink(P.count, "faded")
		Book.Rect(P.count, L.COUNT[1], L.COUNT[2], L.COUNT[3], L.COUNT[4])
		P.filter = Chip(holder, L.FILTER, Page.FilterMenu)
		P.filter.text:SetText(G("FILTER", TEXT.filter))
		P.filter.tipTitle = G("FILTER", TEXT.filter)
		P.act = K.Btn(holder, L.ACT, G("MOUNT", TEXT.mount), Page.Act)
		P.act:HookScript("OnEnter", Act_OnEnter)
		P.rider = Tick(holder, L.SHOWCHAR[1], L.SHOWCHAR[2], L.SHOWCHAR[1] + 260,
			G("MOUNT_JOURNAL_PLAYER", TEXT.showCharacter), Rider_OnClick)
		P.empty = K.Text(holder, "GameFontHighlight", "ink", "CENTER", true)
		Book.Ink(P.empty, "faded")
		Book.Rect(P.empty, L.EMPTY[1], L.EMPTY[2], L.EMPTY[3], L.EMPTY[4])
		P.empty:Hide()
		-- the pager: "Page x / y" between the page arrows
		local pg = CreateFrame("Frame", nil, holder)
		pg:SetAllPoints(holder)
		pg:SetFrameLevel(holder:GetFrameLevel() + 6)
		pg.text = K.Text(pg, "GameFontHighlight", "ink", "CENTER")
		Book.Ink(pg.text, "faded")
		P.pager = pg
		P.Art = S.Art
		P.arrows[1] = MakeArrow(pg, true)
		P.arrows[2] = MakeArrow(pg, false)
		pg:Hide()
	end

	local function BuildViews(holder)
		P.mountsView, P.petsView, P.toysView, P.appearView = View(holder), View(holder), View(holder), View(holder)
		local function List(data, box, sel, pick, view)
			local l = Tree.New({ data = data, box = box, wheel = L.WHEEL, Selected = sel, Pick = pick, Fold = function() end,
				Extras = Rows.Extras, DrawExtras = Rows.DrawExtras, Tip = Rows.Tip, Leave = Rows.Leave })
			l.Build(view)
			return l
		end
		mountList = List(C.mounts, L.LIST, function()
			for _, d in ipairs(C.mounts) do
				if d.id == D.mount then
					return d.index
				end
			end
			return nil
		end, MT.Pick, P.mountsView)
		petList = List(C.pets, L.LIST, function()
			for _, d in ipairs(C.pets) do
				if d.key == D.pet then
					return d.index
				end
			end
			return nil
		end, PT.Pick, P.petsView)
		Page.mountList, Page.petList = mountList, petList
		-- the Toy Box's tiles (each with its secure cover)
		for i = 1, L.GRID.per do
			local t = MakeTile(P.toysView, i)
			t.isToy = true
			P.grid[i] = t
			Book.Secure(t, Page.ToyCover, { fight = true, page = "collections" })
		end
		-- Appearances: Items and Sets, the filter, the looks, the sets, the variant
		local av = P.appearView
		P.itemsBtn = K.Btn(av, L.ITEMS_BTN, G("WARDROBE_ITEMS", TEXT.items), function()
			SetLookMode("items")
		end)
		P.setsBtn = K.Btn(av, L.SETS_BTN, G("WARDROBE_SETS", TEXT.sets), function()
			SetLookMode("sets")
		end)
		P.lookFilter = Chip(av, L.LOOK_FILTER, Page.FilterMenu)
		P.lookFilter.text:SetText(G("FILTER", TEXT.filter))
		P.lookFilter.tipTitle = G("FILTER", TEXT.filter)
		P.itemsView, P.setsView = View(av), View(av)
		for i = 1, L.TILES.cols * L.TILES.rows do
			P.tiles[i] = MakeLook(P.itemsView, i)
		end
		setList = List(C.sets, L.SETS, function()
			for _, d in ipairs(C.sets) do
				if d.id == D.look.set then
					return d.index
				end
			end
			return nil
		end, ST.Pick, P.setsView)
		Page.setList = setList
		P.variant = Chip(P.setsView, L.VARIANT, ST.VariantMenu)
		P.variant.tipTitle = G("TRANSMOG_SET_VARIANTS", TEXT.variant)
		P.variant:Hide()
	end

	function Page.Build(holder)
		K = Book.Pages.guild and Book.Pages.guild.Kit
		local S = Spells()
		if not (K and S and S.Tray and S.Ribbon and S.Art) then
			return
		end
		Page.Driver()
		P.holder = holder
		-- the banner: the ribbon's name, the search
		P.titleText = Book.Text(holder, "GameFontNormalLarge", "title")
		Book.Rect(P.titleText, L.TITLE[1], L.TITLE[2], L.TITLE[3], L.TITLE[4])
		P.titleText:SetJustifyH("CENTER")
		P.titleText:SetJustifyV("MIDDLE")
		P.titleText:SetWordWrap(false)
		P.search = Book.SearchBox(holder, L.SEARCH, G("SEARCH", TEXT.search), Search_Changed)
		BuildStage(holder)
		BuildRight(holder, S)
		BuildViews(holder)
		-- the ribbons (the game's side tabs: their pictures, names and order)
		for i = 1, #ALL_VIEWS do
			local r = S.Ribbon(holder, i)
			r.nameW = S.L.RIB_NAME[3]
			Book.Tip(r, "")
			Perf.SetScript(r, "OnClick", Ribbon_OnClick)
			P.ribbons[i] = r
			Book.Secure(r, Page.RibbonCover, { fight = true, page = "collections", template = "SecureHandlerClickTemplate" })
		end
		-- Use's toy cover
		Book.Secure(P.act, Page.UseCover, { page = "collections" })
		-- the one menu tray (every plate's list)
		P.menu = S.Tray(holder, { cog = { L.RX1 - 30, 300 }, at = function()
			return menu.at[1], menu.at[2], menu.at[3], menu.at[4]
		end, rows = function()
			return menu.rows
		end })
		P.menu.cog:Hide()
		P.menu.cog:EnableMouse(false)
		P.menu.frame:HookScript("OnHide", function()
			local g = rawget(MelloUI, "Gamepad")
			local cur = g and g.Current and g.Current()
			if menu.from and menu.from:IsVisible() and not (cur and cur:IsVisible()) then
				Refocus(menu.from)
			end
		end)
		P.built = true
		local db = Saved()
		if db and type(db.collView) == "string" and RIBBON[db.collView] then
			D.view = db.collView
		end
		ShownViews()
		TY.Arm()
		Page.SetView(D.view, true)
	end
end

--------------------------------------------------------------------------------
-- the page's life: read on its show and on the game's events while it shows
--------------------------------------------------------------------------------

Page.EVENTS = { "MOUNT_JOURNAL_USABILITY_CHANGED", "MOUNT_JOURNAL_SEARCH_UPDATED", "MOUNT_JOURNAL_LIST_UPDATE",
	"COMPANION_LEARNED", "COMPANION_UNLEARNED", "COMPANION_UPDATE", "NEW_MOUNT_ADDED", "PLAYER_MOUNT_DISPLAY_CHANGED",
	"PET_JOURNAL_LIST_UPDATE", "PET_JOURNAL_PET_DELETED", "NEW_PET_ADDED", "TOYS_UPDATED",
	"TRANSMOG_COLLECTION_UPDATED", "TRANSMOG_SEARCH_UPDATED",
	"TRANSMOG_SETS_UPDATE_FAVORITE", "TRANSMOG_COLLECTION_ITEM_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "UNIT_FORM_CHANGED",
	"SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "GET_ITEM_INFO_RECEIVED", "PLAYER_REGEN_DISABLED",
	"PLAYER_REGEN_ENABLED", "CVAR_UPDATE" }

do
	local MOUNT = { MOUNT_JOURNAL_USABILITY_CHANGED = true, MOUNT_JOURNAL_SEARCH_UPDATED = true,
		MOUNT_JOURNAL_LIST_UPDATE = true, NEW_MOUNT_ADDED = true, PLAYER_MOUNT_DISPLAY_CHANGED = true }
	local PET = { PET_JOURNAL_LIST_UPDATE = true, PET_JOURNAL_PET_DELETED = true, NEW_PET_ADDED = true }
	local LOOK = { TRANSMOG_COLLECTION_UPDATED = true, TRANSMOG_SEARCH_UPDATED = true,
		TRANSMOG_SETS_UPDATE_FAVORITE = true, TRANSMOG_COLLECTION_ITEM_UPDATE = true }

	function Page.Wants(event, a)
		if MOUNT[event] then
			return "mounts"
		elseif PET[event] then
			return "pets"
		elseif LOOK[event] then
			return "looks"
		elseif event == "COMPANION_LEARNED" or event == "COMPANION_UNLEARNED" or event == "COMPANION_UPDATE" then
			return "mounts", "pets"
		elseif event == "TOYS_UPDATED" then
			return "toys"
		elseif event == "PLAYER_EQUIPMENT_CHANGED" then
			return "gear"
		elseif event == "UNIT_FORM_CHANGED" then
			return a == "player" and "form" or nil
		elseif event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" then
			return "cd"
		elseif event == "GET_ITEM_INFO_RECEIVED" then
			local v = D.view
			return (v == "toys" or v == "appearances") and "items" or nil
		elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
			return "fight"
		elseif event == "CVAR_UPDATE" then
			return a == "onlyShowCollectedItemsInJournal" and "views" or nil
		end
		return nil
	end
end

local CARES = {
	mounts = { mounts = true, form = true, fight = true },
	pets = { pets = true, fight = true },
	toys = { toys = true, fight = true, items = true },
	appearances = { looks = true, gear = true, fight = true, items = true },
}

function Page.Refresh(what)
	if not P.built then
		return
	end
	if what == "all" then
		TY.Arm()
		Page.SetView(D.view, true)
		return
	end
	if not InFight() and (what.toys or what.fight) and D.view ~= "toys" then
		TY.Arm()   -- (the Toy Box's covers armed while another ribbon shows)
	end
	if what.views and not InFight() then
		Page.SetView(D.view, true)
		return
	end
	local care = CARES[D.view]
	for k in pairs(what) do
		if care[k] then
			Page.Read()
			Page.Redraw(what.form)
			return
		end
	end
	if what.cd then
		Cooldowns()
	end
end

-- the game window's tab: Forever keeps it on its tab box (Camelot's CollectionsJournal_SetTab_Internal), never on the
-- window itself (PanelTemplates_GetSelectedTab reads nothing there)
local function GameTab(game)
	local box = game.TabContainer
	return Num(type(box) == "table" and box.selectedTab) or Num(Global("PanelTemplates_GetSelectedTab", game))
end
Page.GameTab = GameTab

function Page.OnShow()
	-- (the game's own window open under the book -- the Gamepad UI's cover, BookPad.lua: the same ribbon of it)
	local game = rawget(_G, "CollectionsJournal")
	if game and game:IsShown() then
		D.view = VIEW_OF[GameTab(game) or 0] or D.view
	end
	Page.Refresh("all")
end

-- (the game's window's hide: the new mounts' and pets' marks seen, the mounts' and appearances' searches ended)
function Page.OnHide()
	CloseMenu()
	if P.search then
		P.search:ClearFocus()
	end
	MJ("ClearRecentFanfares")
	PJ("ClearRecentFanfares")
	local v = D.view
	if v == "mounts" or v == "appearances" then
		LeaveSearch(v)
		if P.search then
			P.search:SetText("")
		end
	end
	TC("EndSearch")
	D.toyHover = nil
end

-- the Collections keys and the micro button do nothing where the game's do nothing: the game rule that takes the
-- window away, or the journal off ("only show collected items" with nothing collected: CollectionsUtil)
function Page.KeyDead()
	local rules = rawget(_G, "C_GameRules")
	local rule = EnumOf("GameRule", "CollectionsPanelDisabled", nil)
	if rule and rules and rules.IsGameRuleActive and Yes(Call(rules.IsGameRuleActive, rule)) then
		return true
	end
	local util = rawget(_G, "CollectionsUtil")
	return util ~= nil and Yes(Call(util.IsJournalDisabled)) or false
end

-- a look or a set the game opened its window on (TransmogUtil's doors): Items on that look's slot and page, or Sets on
-- that set
local function LookJump()
	local src = D.lookJump
	D.lookJump = nil
	local info = src and TC("GetSourceInfo", src)
	local visual = type(info) == "table" and Id(info.visualID)
	local cat = type(info) == "table" and Num(info.categoryID)
	if visual and cat then
		D.look.mode = "items"
		local slots = LK.Slots()
		local found
		for key, s in pairs(slots) do
			if s.cat == cat then
				found = key
			end
		end
		if not found then
			for _, key in ipairs({ "MAINHAND", "SECONDARYHAND", "RANGED" }) do
				for _, w in ipairs(slots[key] and LK.Weapons(key) or {}) do
					if not found and w.id == cat then
						found = key
						D.look.weapon[key] = cat
					end
				end
			end
		end
		if found then
			D.look.slot, D.look.cat, D.look.picked, D.look.find = found, cat, visual, visual
			C.chosen[visual] = src
		end
	end
	local set = D.setJump
	D.setJump = nil
	if set and ST.Available() then
		local base = Id(TS("GetBaseSetID", set)) or set
		D.look.mode, D.look.set = "sets", base
		C.variant[base] = set
	end
end

-- (the game's own code opening its Collections window: a key of another addon, a toast, a link, a set or
-- look's door) the book in its place on the ribbon the game picked, out of a fight, while it stands in; its
-- Gamepad UI keeps the game's (BookPad.lua covers it there)
local function GameOpened()
	if not Book.standing or InCombatLockdown() or Safe.GamepadUI() then
		D.lookJump, D.setJump, D.toyJump = nil, nil, nil
		return
	end
	local game = rawget(_G, "CollectionsJournal")
	if not (game and game:IsShown()) then
		return
	end
	local view = VIEW_OF[GameTab(game) or 0] or D.view
	if view == "appearances" then
		LookJump()
	end
	HideUIPanel(game)
	D.view = view
	if Book.frame and Book.frame:IsShown() then
		Book.SetPage("collections")
		Book.Raise()
		Book.LaySecure()
	else
		Book.Show("collections")
	end
	Page.SetView(view, true)
end
Page.GameOpened = GameOpened

-- (the book's own door looked at now: the deferred look comes after it is shut again, and after the door's own
-- picks -- the toy, the look)
local function GameOpenedSoon()
	if Book.dooring then
		return
	end
	C_Timer.After(0, GameOpened)
end

local hooked = {}
local function Hook(name, fn)
	if not hooked[name] and type(rawget(_G, name)) == "function" then
		hooked[name] = true
		hooksecurefunc(name, fn)
	end
end

local function HookGame()
	Hook("SetCollectionsJournalShown", function(shown)
		if shown then
			GameOpenedSoon()
		end
	end)
	Hook("ToggleToyCollection", function(id)
		D.toyJump = Id(id)
	end)
	local game = rawget(_G, "CollectionsJournal")
	if game and not hooked.show then
		hooked.show = true
		game:HookScript("OnShow", GameOpenedSoon)
	end
	local util = rawget(_G, "TransmogUtil")
	if util and not hooked.transmog then
		hooked.transmog = true
		if type(util.OpenCollectionToItem) == "function" then
			hooksecurefunc(util, "OpenCollectionToItem", function(src)
				D.lookJump = Id(src)
			end)
		end
		if type(util.OpenCollectionToSet) == "function" then
			hooksecurefunc(util, "OpenCollectionToSet", function(id)
				D.setJump = Id(id)
			end)
		end
	end
end
Page.HookGame = HookGame

-- (always, cheap: what was learned since, as the game's journals mark it while they are loaded) a new toy NEW
-- until seen, the newest mount or pet picked (the "You collected" toast opens on it)
do
	local f = CreateFrame("Frame")
	for _, e in ipairs({ "TOYS_UPDATED", "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "ADDON_LOADED" }) do
		pcall(f.RegisterEvent, f, e)
	end
	f:SetScript("OnEvent", function(_, event, a, b)
		if event == "ADDON_LOADED" then
			if a == "Blizzard_Collections" or a == "Blizzard_TransmogShared" then
				HookGame()
			end
		elseif event == "TOYS_UPDATED" then
			local id = Id(a)
			if id and Yes(b) then
				C.newToys[id] = true
			end
		elseif event == "NEW_MOUNT_ADDED" then
			D.mount = Id(a) or D.mount
		elseif event == "NEW_PET_ADDED" then
			D.pet = Id(a) or D.pet
		end
	end)
end

HookGame()
