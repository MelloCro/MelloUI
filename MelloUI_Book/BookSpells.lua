--------------------------------------------------------------------------------
-- MelloUI Book - the Spellbook window
--
-- (2.1.116; docs/plans/book-spellbook.md, its parity list docs/plans/book-spellbook-parity.md) The user, 2026-12-04:
-- "Spellbook next, remember, it does not have to be 1-1 same as the default, but needs to have the full functionality
-- of it, just much more beutifull"; the sketch's layout picked: "A: chapters". The book's second bookmark is its own
-- window: one painted spread (spellbook.tga: the Reputation spread with the Spellbook bookmark lit, the pages' name
-- plates painted out, the Character ribbons off, the search plate on the banner; Workspace/BuildData/output/
-- book_spellbook_sketch/sb_art.py, sb_titles.py), live text and the book's own pieces (flyout.tga's slot frame, ring and side
-- arrows; spellbook_states.tga's ribbons, checkbox and cogwheel).
--
--   The pages (the user, 2026-12-05: "i want the general spells to only be on the left side, and people choose other
--     specializations on the right side"; first built as chapters running across the spread): the left page is
--     always General (the game's first skill line); the right page the line picked by its ribbon (the class's lines
--     after General in the game's order, then Pet with a pet spellbook; the first at the start, the pick kept). Each
--     page turns on its own: its two arrows at its foot (shown when it has more than one page, dimmed at its ends),
--     the mouse wheel over it; its page number "p / n" then. A ribbon down the side for each of the right page's
--     lines (its icon in a small slot frame, its name on the strip), the picked one lit; each page's name carved in
--     its parchment, painted by ChatGPT (the user, 2026-12-05: "you are going to generate the pages with ChatGPT, a
--     page for each specialization"; spellbook_titles.tga, book_spec_titles/cut_titles.py), live text in other
--     languages.
--   A page: two columns of six spells, down the first column then the second (the game's order). A spell: its icon in
--     the slot frame, its name in ink, its rank or "Passive" under it; one not learned yet greyed with "Available at
--     level N"; the gold ring on one that is on none of the bars; its cooldown; a pet spell's autocast marks.
--   The banner: the title; the search on its plate; left of it a brass cogwheel (ChatGPT's, the user's pick
--     2026-12-05: "B: next to search"), the game's settings menu: it opens the gear flyout's tray under the search with
--     Hide Passives, Use Flyouts (not with the Gamepad UI) and Show All Ranks (every class: the user, 2026-12-05; the
--     game's leaves it out for warriors and rogues) in the game's own words, each the book's painted checkbox, the
--     game's own settings (its CVars, shared with its window). It shuts on the cog, a press anywhere else, Escape (the
--     book stays) and the page turned away from or closed.
--   Flyouts (Use Flyouts on: the flyout in its slot, its spells not loose; off: the spells loose, the flyout hidden; the
--     game's rule): a flyout's slot carries the gear flyout's side arrow (on the left page's right edge, the right
--     page's left edge, to where its tray opens); its click opens the book's tray of its spells (the gear flyout's
--     painting, Book.Flyout.Nine; each spell in the slot frame), the game's list from a spellbook (every rank with Show
--     All Ranks, else the highest of each); a spell picked casts and closes it, as do another spell's click, a page
--     turned and the book closed. The game's SpellFlyout is never used: opened from a button of ours it taints the
--     casts (Own Bars, 2.1.19). The tray and its spell buttons are secure (on the page's secure holder, made out of a
--     fight), opened by the slot's own secure click from the driver's lists: it works in a fight.
--   Search (the game's rules, SpellSearch): the typed text against every spell's name (exact first), the spells an
--     exact match's description names, names and ranks that hold it, descriptions; the game's "not on action bar"
--     text finds the spells missing from the bars. The results take the right page while it lasts (General stays on
--     the left), each kind of match from a new page with its name carved; passives and low ranks found too;
--     the options are off meanwhile; a ribbon clears it.
--   A spell's clicks (the game's): a click casts (a secure button of its own: SecureActionButtonTemplate, the cast
--     the game's own secure path), the self-cast modifier on yourself, the chat-link modifier links it (or writes its
--     name into the macro being written), the pick-up modifier or a drag picks it up for the bars; a pet spell's right
--     click toggles its autocast; the tooltip the game's with its "not on your action bars" line.
--   In a fight (memory ellesmereui-secure-buttons, EllesmereUI's own spellbook): the 24 spell buttons, the ribbons and
--     the arrows are secure buttons on the book's secure holder, made before the fight (Book.Prepare builds the page
--     as a fight starts if the book never showed it); the whole book's casts are handed to restricted code (the
--     driver: General's pages, each line's and the search's; its "turn" snippet points the left page's 12 buttons at
--     General's page and the right page's 12 at the picked line's page) out of a fight, so a ribbon, an arrow or the
--     wheel turns the pages and every spell casts in a fight; the pages are drawn after (Drawn). What waits for the
--     fight's end: a search, an option, a spell learned in it.
--   With a pad (docs/plans/book-gamepad.md, stage 4; the game's SetUpSpellBookGamepad): every spell a stop, A casts it
--     (its secure cover's click; a flyout: its tray, walked as a list over the book), X binds it to the controller's
--     bars (Own Bars' question), Y on a pet's spell that may autocast its More (Auto-cast); LB / RB the right page's
--     lines; the D-pad off the left page's left edge or the right page's right edge turns that page; the cog's tray
--     and the search stops (X clears it). "the pad", below.
--   Later (the plan's open list): the search's preview list and its two suggestions, the Transmog chapter (Gamepad UI
--     only), the bars' marks of the spell under the pointer.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Txt = Safe.Text
local Book = MelloUI.Book
local W = MelloUI.Widgets
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Spellbook)")
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "spellbook", art = "spellbook", window = "spellbook", ownTitle = true, fightCovers = true }
Book.Pages = Book.Pages or {}
Book.Pages.spellbook = Page

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local U = function(px)
	return Book.U(px)
end

-- the game's text by its global, else the English
local function G(global, english)
	local v = rawget(_G, global)
	return type(v) == "string" and v ~= "" and v or Tr(english)
end

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background, as the sketch laid them:
-- sb_sketch.py)
--------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local FLY, STATES = MEDIA .. "flyout.tga", MEDIA .. "spellbook_states.tga"
local SIZE = { [FLY] = 512, [STATES] = 256 }   -- (both square)
local PIECE = {
	ring = { FLY, 89, 98, 180, 179 },
	side_lit = { FLY, 190, 181, 224, 237 },
	side_open = { FLY, 226, 181, 260, 237 },   -- (its arrow turned back: the gear flyout's open state)
	rest = { STATES, 0, 0, 139, 96 }, lit = { STATES, 0, 128, 139, 250 }, box = { STATES, 144, 0, 200, 54 },
	-- (the slot frame with its well cut out, laid over the icon: 70 x 62, the size it is drawn at, so its texels are
	-- the painting's px; FRAME_W / FRAME_H and WELL below stay the 87 x 78 frame's: InFrame scales by them;
	-- book_cuts/cut_pieces.py)
	rim = { STATES, 160, 56, 230, 118 },
	-- (the page arrows: the side tabs turned round, rounded on the arrow's side, the arrow kept; mirrored: Previous)
	page = { STATES, 144, 136, 178, 192 }, page_lit = { STATES, 180, 136, 214, 192 },
	page_down = { STATES, 216, 136, 250, 192 },
	-- (the options' cogwheel, ChatGPT's in the fold buttons' brass: at rest, lit, pressed; each a 52 px cell, the
	-- button 40 px across in it, the size it is drawn at; book_cuts/cut_cog.py)
	cog = { STATES, 142, 200, 194, 252 }, cog_lit = { STATES, 202, 2, 254, 54 }, cog_down = { STATES, 198, 200, 250, 252 },
}

local L = {   -- (the layout: one table, the file's locals kept few)
	PER_PAGE = 12, ROWS = 6, PER_SPREAD = 24,
	SW = 70, SH = 62,                           -- the slot frame at 0.8 (87 x 78)
	FRAME_W = 87, FRAME_H = 78, WELL = { 8, 6, 80, 75 },   -- the frame's picture and its hole (x 9..79, y 7..74),
	                                            -- the icon a pixel under its rim all round
	RING_X = -1.6, RING_Y = -1.6, RING_W = 73, RING_H = 65,
	Y0 = 362, PITCH = 74,
	COLS = { { 146, 396 }, { 770, 1018 } },     -- [the left page, the right][column]
	TEXT_X = 79, TEXT_W = 168,                  -- the name right of the slot
	EDGE = 0.07,                                -- an icon's own painted edge, trimmed
	RIB_TOPS = { 236, 340, 442, 545, 650, 752 },
	RIB_X = 1330, RIB_W = 139, RIB_REST_H = 96, RIB_LIT_H = 122, RIB_REST_UP = 4, RIB_LIT_UP = 12,
	RIB_HIT = { 1335, 1462, 92 },               -- the ribbon's click: x0, x1, its height from its top
	RIB_FRAME = { 1371, 4, 62, 56 },            -- the small slot frame: x, y from the top, w, h
	RIB_NAME = { 1402, 72, 105 },               -- the name's middle x, y from the top, its width
	-- the pages' names in the parchment where the plates were (sb_titles.py painted the plates out): left General,
	-- right the picked line's (the class's own) or the search's kind. Carved by ChatGPT (the user, 2026-12-05: "a
	-- page for each specialization"; their pick, dark ink in carved letters), one cell each in spellbook_titles.tga:
	-- { atlas x, atlas y, width, x from its page's NOTCH }, every cell CARVE_H tall at CARVE_Y
	-- (book_spec_titles/cut_titles.py). The game names its lines in the client's language: a name without a
	-- carving (another language, a name Forever changes) is live text engraved there instead
	NAMES = { { 214, 240, 580, 286 }, { 828, 240, 1194, 286 } }, NAME_FONT = "Fancy24Font",
	CARVE_FILE = MEDIA .. "spellbook_titles.tga", CARVE_SIZE = 1024, CARVE_Y = 238, CARVE_H = 80,
	NOTCH = { 395.5, 1009.5 },   -- (the tips of the pages' divider lines)
	CARVED = {
		["General"] = { 464, 574, 225, -112.5 }, ["Arms"] = { 845, 492, 163, -81.5 }, ["Fury"] = { 314, 656, 147, -73.5 },
		["Protection"] = { 724, 328, 285, -142.5 }, ["Holy"] = { 463, 656, 145, -72.5 },
		["Retribution"] = { 333, 410, 321, -160.5 }, ["Beast Mastery"] = { 393, 164, 383, -191.5 },
		["Marksmanship"] = { 0, 164, 391, -195.5 }, ["Survival"] = { 758, 246, 249, -124.5 },
		["Assassination"] = { 0, 328, 371, -185.5 }, ["Combat"] = { 233, 574, 229, -114.5 },
		["Subtlety"] = { 778, 164, 239, -119.5 }, ["Discipline"] = { 287, 492, 277, -138.5 },
		["Enhancement"] = { 0, 246, 379, -189.5 }, ["Restoration"] = { 656, 410, 321, -160.5 },
		["Arcane"] = { 804, 82, 209, -104.5 }, ["Fire"] = { 882, 0, 121, -60.5 }, ["Frost"] = { 0, 656, 155, -77.5 },
		["Affliction"] = { 566, 492, 277, -138.5 }, ["Demonology"] = { 373, 328, 349, -174.5 },
		["Destruction"] = { 0, 410, 331, -165.5 }, ["Balance"] = { 691, 574, 223, -111.5 },
		["Feral"] = { 157, 656, 155, -77.5 }, ["Feral Combat"] = { 381, 246, 375, -187.5 },
		["Shadow"] = { 0, 574, 231, -115.5 }, ["Elemental"] = { 0, 492, 285, -142.5 }, ["Pet"] = { 916, 574, 105, -52.5 },
		["Exact Matches"] = { 0, 82, 403, -201.5 }, ["Related Matches"] = { 453, 0, 427, -213.5 },
		["Name Matches"] = { 405, 82, 397, -198.5 }, ["Description Matches"] = { 0, 0, 451, -225.5 },
	},
	NUMBERS = { 394, 1004 }, FOOT_Y = 858,   -- (the page numbers: between each page's arrows)
	-- the arrows: [1] [2] the left page's back and on, [3] [4] the right page's (each pair 30 px in from its page's
	-- edges: the left page 110 .. 678, the right 722 .. 1285)
	ARROWS = { { 140, 830, 174, 886 }, { 614, 830, 648, 886 }, { 757, 830, 791, 886 }, { 1216, 830, 1250, 886 } },
	SPINE = 707,                                -- the pillar's middle: the wheel left of it turns the left page
	TITLE = { 610, 152, 860, 204 },             -- (its middle at 735, as before the cog; ending short of it)
	-- the options: a cogwheel left of the search (the user, 2026-12-05: "B: next to search") opening the gear
	-- flyout's tray under the search, a row each in the game's own words, as the game's settings menu
	OPTIONS = 3,                                -- (the rows made: the most the game offers)
	COG = { 891, 179 }, COG_R = 20, COG_CELL = 52,   -- its middle, the button's radius, its picture's cell
	TRAY = { 760, 210, 1230 }, TRAY_PAD = 17,   -- the tray's left, top and right; its room above and under the rows
	ROW_H = 54, ROW_X = 20, ROW_BAND = 8,       -- a row's pitch, its box's room from the tray's sides, the lit band's
	BOX = 46, LABEL_GAP = 58,
	BOX_ART = { -6, -2, 56, 54 },   -- the box's painting from its 46 x 46 place: its cut outline and shadow round it
	SEARCH = { 920, 157, 1250, 201 },           -- the plate (on the painting)
	DIM_A = 0.47, UNLEARNED_A = 0.6,
	BAND_A = 0.3,   -- an options row's lit band: the lists' gold band, fainter (the lists' 0.6 washed out the light
	                -- label on the dark tray in the simulator)
	FLY_K = 0.8, FLY_PAD = 16, FLY_GAP = 6, FLY_EDGE = 9,   -- the spell flyout's tray: its painting's scale, its room,
	                                                        -- the slot to it (past the arrow's tip)
	FLY_ARROW_W = 19, FLY_ARROW_H = 31, FLY_ARROW_IN = 12,   -- a flyout slot's side arrow (0.55 of the gear one's), how far
}                                                           -- it reaches into the slot

local function Art(t, name, mirror)
	local p = PIECE[name]
	local s = SIZE[p[1]]
	t:SetTexture(p[1])
	local x0, x1 = p[2] / s, p[4] / s
	if mirror then
		x0, x1 = x1, x0
	end
	t:SetTexCoord(x0, x1, p[3] / s, p[5] / s)
end

-- a slot's rect on the spread: i 1 .. 24 (1 .. 12 the left page, down the first column then the second)
local function SlotPlace(i)
	local side = i > L.PER_PAGE and 2 or 1
	local k = (i - 1) % L.PER_PAGE
	local col, row = floor(k / L.ROWS) + 1, k % L.ROWS
	return L.COLS[side][col], L.Y0 + row * L.PITCH
end

--------------------------------------------------------------------------------
-- the data: the game's reads and its rules (Camelot's Blizzard_SpellBookFrame.lua, Blizzard_SpellBookCategory.lua,
-- Blizzard_SpellBookItem.lua, SpellSearch)
--------------------------------------------------------------------------------

local D = {}            -- the data's functions
Page.data = D           -- (the tests and the dumps)
-- a chapter: { key, name, icon, items = { item ... }, pages = { [p] = { chapter = c, items = { up to 12 } } } }
D.left = { name = "", items = {}, pages = {} }   -- General (the left page)
D.lines = {}            -- the right page's lines: the skill lines after General, then Pet (the ribbons)
D.found = {}            -- the search's pages on the right page (each kind of match from a new page)
local searching         -- the search's text while one is shown (nil: none)
-- the left page's page, the right page's line (its key) and page (the driver's LPAGE, LINE, RPAGE, mirrored by Drawn)
local wanted = { lpage = 1, rpage = 1 }
local EMPTY = {}

local function SB(name, ...)
	local api = rawget(_G, "C_SpellBook")
	local fn = type(api) == "table" and api[name]
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b = pcall(fn, ...)
	if not ok then
		return nil
	end
	return a, b
end

local function EnumOf(group, name, default)
	local e = rawget(_G, "Enum")
	local v = e and e[group] and e[group][name]
	return type(v) == "number" and v or default
end

local function Bank(name)
	return EnumOf("SpellBookSpellBank", name, name == "Pet" and 1 or 0)
end

local function Kind(name)
	return EnumOf("SpellBookItemType", name, ({ None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 })[name])
end

local function CVarOn(name)
	local get = rawget(_G, "GetCVarBool")
	local ok, v = pcall(get or error, name)
	return ok and v == true
end

-- the game's Gamepad UI on (its spellbook then has no Use Flyouts: the flyouts always shown)
local function GamepadUI()
	local util = rawget(_G, "InputUtil")
	local ok, on = pcall(type(util) == "table" and util.IsGamepadUIEnabled or error)
	return ok and on == true
end

-- Use Flyouts (the game's IsHidingFlyouts turned round: its CVar spellBookHideFlyouts, never with the Gamepad UI)
function D.Flyouts()
	return GamepadUI() or not CVarOn("spellBookHideFlyouts")
end

-- the options the game offers this character (Camelot's settings menu): Use Flyouts not with the Gamepad UI (its
-- tick is the CVar turned round: invert), Show All Ranks to every class
function D.Options()
	local list = { { key = "passives", cvar = "spellBookHidePassives", label = G("SPELLBOOK_FILTER_PASSIVES", "Hide Passives"),
		off = G("SPELLBOOK_SEARCH_HIDE_PASSIVES_DISABLED", "Clear the search to change this.") } }
	if not GamepadUI() then
		list[#list + 1] = { key = "flyouts", cvar = "spellBookHideFlyouts", invert = true,
			label = G("SPELLBOOK_USE_FLYOUTS", "Group Similar Spells on Flyouts"),
			off = G("SPELLBOOK_SEARCH_HIDE_PASSIVES_DISABLED", "Clear the search to change this.") }
	end
	-- (the game's classic book leaves it out for rogues and warriors; the user, 2026-12-05: "We are missing the option
	-- to show all spell ranks" on a warrior: every class gets it)
	list[#list + 1] = { key = "ranks", cvar = "ShowAllSpellRanks", label = G("SHOW_ALL_SPELL_RANKS", "Show All Spell Ranks"),
		off = G("SPELLBOOK_SEARCH_HIDE_PASSIVES_DISABLED", "Clear the search to change this.") }
	return list
end

-- a spell book item read (nil: none, or nothing the book shows)
local function Item(slot, bank)
	local info = SB("GetSpellBookItemInfo", slot, bank)
	if type(info) ~= "table" then
		return nil
	end
	local kind = Num(info.itemType)
	if not kind or kind == Kind("None") then
		return nil
	end
	local spell = Num(info.spellID)
	return { slot = slot, bank = bank, kind = kind, action = Num(info.actionID), spell = spell or Num(info.actionID),
		name = info.name, sub = info.subName, icon = info.iconID, passive = info.isPassive == true,
		offSpec = info.isOffSpec == true, future = kind == Kind("FutureSpell") }
end

-- the game's display filter (SpellBookFrameMixin:ShouldDisplaySpellBookItem, Camelot): passives hidden by the option,
-- low ranks unless Show All Ranks; Use Flyouts on: the flyouts shown and the spells in them not loose, off: the
-- flyouts hidden and their spells loose; while searching only the flyout rule
local function Shown(it, search)
	if D.Flyouts() then
		if SB("IsSpellBookItemLooseFlyoutMember", it.slot, it.bank) == true then
			return false
		end
	elseif it.kind == Kind("Flyout") then
		return false
	end
	if search then
		return true
	end
	if it.passive and CVarOn("spellBookHidePassives") then
		return false
	end
	if it.bank == Bank("Player") and not CVarOn("ShowAllSpellRanks") and SB("IsSpellBookItemLowRank", it.slot, it.bank) then
		return false
	end
	return true
end

-- the skill lines and the pet's spells, as the game's tabs: { key, name, icon, bank, first slot, count }
function D.Lines()
	local out = {}
	local n = Num(SB("GetNumSpellBookSkillLines")) or 0
	for i = 1, n do
		local info = SB("GetSpellBookSkillLineInfo", i)
		if type(info) == "table" and info.shouldHide ~= true then
			local icon = info.iconID
			if i == 1 then
				local class = SB("GetClassSkillLineInfo")
				icon = type(class) == "table" and class.iconID or icon
			end
			out[#out + 1] = { key = i, name = info.name, icon = icon, bank = Bank("Player"),
				first = (Num(info.itemIndexOffset) or 0) + 1, count = Num(info.numSpellBookItems) or 0 }
		end
	end
	local pets = Num(SB("HasPetSpells"))
	local book = rawget(_G, "PetHasSpellbook")
	local ok, has = pcall(book or error)
	if pets and pets > 0 and ok and has then
		local icon = rawget(_G, "GetPetIcon")
		local iok, tex = pcall(icon or error)
		out[#out + 1] = { key = "pet", name = G("PET", "Pet"), icon = iok and tex or nil, bank = Bank("Pet"), first = 1,
			count = pets }
	end
	return out
end

-- the lowercase text holds the lowercase find (the game's plain strfind, SpellSearchUtil.DoesStringContain)
local function Holds(text, find)
	text = Txt(text)
	return text ~= nil and text:lower():find(find, 1, true) ~= nil
end

local function Same(a, b)
	a, b = Txt(a), Txt(b)
	if not (a and b) then
		return false
	end
	local cmp = rawget(_G, "strcmputf8i")
	if type(cmp) == "function" then
		local ok, r = pcall(cmp, a, b)
		if ok then
			return r == 0
		end
	end
	return a:lower() == b:lower()
end

-- an item's status on the bars (ActionButtonUtil's, as the game's SpellSearchUtil reads it): 1 on a bar or nothing
-- to put there, 2 on none, 3 on another stance's bar, 4 on a bar switched off
local function BarStatus(it)
	if it.passive or it.offSpec or it.future then
		return 1
	end
	local util = rawget(_G, "ActionButtonUtil")
	if type(util) ~= "table" then
		return 1
	end
	local ok, status
	if it.kind == Kind("Spell") then
		local spell = rawget(_G, "C_Spell")
		local auto = spell and spell.IsAutoAttackSpell and select(2, pcall(spell.IsAutoAttackSpell, it.spell))
		local ranged = spell and spell.IsRangedAutoAttackSpell and select(2, pcall(spell.IsRangedAutoAttackSpell, it.spell))
		if auto == true or ranged == true or not util.GetActionBarStatusForSpell then
			return 1
		end
		ok, status = pcall(util.GetActionBarStatusForSpell, it.action, true, false)
	elseif it.kind == Kind("PetAction") and util.GetActionBarStatusForPetAction then
		ok, status = pcall(util.GetActionBarStatusForPetAction, it.action)
	elseif it.kind == Kind("Flyout") and util.GetActionBarStatusForFlyout then
		ok, status = pcall(util.GetActionBarStatusForFlyout, it.action)
	else
		return 1
	end
	return ok and Num(status) or 1
end
D.BarStatus = BarStatus

-- the search's chapters (the game's match types, best first): Exact, Related (named in an exact match's description),
-- Name (name or rank holds it), Description; the "not on action bar" text: the bars' three kinds
local SEARCH_KINDS = {
	{ "exact", "SPELLBOOK_SEARCH_HEADER_EXACT", "Exact Match" },
	{ "related", "SPELLBOOK_SEARCH_HEADER_RELATED", "Related" },
	{ "name", "SPELLBOOK_SEARCH_HEADER_NAME", "Name Match" },
	{ "description", "SPELLBOOK_SEARCH_HEADER_DESCRIPTION", "Description Match" },
}
local BAR_KINDS = { [2] = "TALENT_BUTTON_TOOLTIP_NOT_ON_ACTION_BAR", [3] = "TALENT_BUTTON_TOOLTIP_ON_INACTIVE_BONUSBAR",
	[4] = "TALENT_BUTTON_TOOLTIP_ON_DISABLED_ACTIONBAR" }
local BAR_ENGLISH = { [2] = "Not on your action bars", [3] = "On an inactive bar", [4] = "On a disabled action bar" }

local function Searched(all, text)
	local out = {}
	if Same(text, G("SPELLBOOK_SEARCH_NOT_ON_ACTIONBAR", "Not on action bar")) then
		local by = { {}, {}, {} }
		for _, it in ipairs(all) do
			local s = BarStatus(it)
			if s >= 2 and s <= 4 then
				local list = by[s - 1]
				list[#list + 1] = it
			end
		end
		for s = 2, 4 do
			if #by[s - 1] > 0 then
				out[#out + 1] = { key = "bars" .. s, name = G(BAR_KINDS[s], BAR_ENGLISH[s]), items = by[s - 1] }
			end
		end
		return out
	end
	local find = text:lower()
	local by = { exact = {}, related = {}, name = {}, description = {} }
	local exactDesc = {}
	for _, it in ipairs(all) do
		if Same(it.name, text) then
			local list = by.exact
			list[#list + 1] = it
			it.matched = true
			local desc = SB("GetSpellBookItemDescription", it.slot, it.bank)
			if Txt(desc) then
				exactDesc[#exactDesc + 1] = desc:lower()
			end
		end
	end
	for _, it in ipairs(all) do
		if not it.matched then
			local name = Txt(it.name)
			local related = false
			if name and name ~= "" then
				for _, d in ipairs(exactDesc) do
					if d:find(name:lower(), 1, true) then
						related = true
						break
					end
				end
			end
			local kind = related and "related"
				or (Holds(it.name, find) or Holds(it.sub, find)) and "name"
				or Holds(SB("GetSpellBookItemDescription", it.slot, it.bank), find) and "description"
				or nil
			if kind then
				local list = by[kind]
				list[#list + 1] = it
			end
		end
		it.matched = nil
	end
	for _, k in ipairs(SEARCH_KINDS) do
		local list = by[k[1]]
		if #list > 0 then
			-- (in a kind: learned before not yet, actives before passives, then the book's order)
			table.sort(list, function(a, b)
				if a.future ~= b.future then
					return not a.future
				end
				if a.passive ~= b.passive then
					return not a.passive
				end
				if a.bank ~= b.bank then
					return a.bank < b.bank
				end
				return a.slot < b.slot
			end)
			out[#out + 1] = { key = k[1], name = G(k[2], k[3]), items = list }
		end
	end
	return out
end

-- a chapter's items laid on its pages, 12 a page (an empty one: one empty page); into: its own pages, or the
-- search's (a kind of match from a new page)
local function LayPages(c, into)
	local n = max(1, ceil(#c.items / L.PER_PAGE))
	for p = 1, n do
		local page = { chapter = c, items = {} }
		for k = 1, L.PER_PAGE do
			page.items[k] = c.items[(p - 1) * L.PER_PAGE + k]
		end
		into[#into + 1] = page
	end
end

-- every line read again (its spells by the display filter) and laid on pages: General on the left, the others for
-- the right page; while searching, the search's results too (every line's spells by the search's filter)
function D.Read()
	local lines = {}
	local left
	local all = {}
	for _, line in ipairs(D.Lines()) do
		local c = { key = line.key, name = line.name, icon = line.icon, items = {}, pages = {} }
		for slot = line.first, line.first + line.count - 1 do
			local it = Item(slot, line.bank)
			if it then
				if Shown(it, false) then
					c.items[#c.items + 1] = it
				end
				if searching and Shown(it, true) then
					all[#all + 1] = it
				end
			end
		end
		LayPages(c, c.pages)
		if line.key == 1 then
			left = c
		else
			lines[#lines + 1] = c
		end
	end
	if not left then
		left = { name = "", items = {}, pages = {} }
		LayPages(left, left.pages)
	end
	local found = {}
	if searching then
		local kinds = Searched(all, searching)
		if #kinds == 0 then
			return false   -- (no results: the game clears its search)
		end
		for _, c in ipairs(kinds) do
			LayPages(c, found)
		end
	end
	D.left, D.lines, D.found = left, lines, found
	return true
end

-- the right page's line now: its index in D.lines (the pick kept by its key; the first when it is gone)
local function LineIndex()
	for i, c in ipairs(D.lines) do
		if c.key == wanted.line then
			return i
		end
	end
	return D.lines[1] and 1 or nil
end

-- the right page's pages: the search's while it lasts, else the picked line's
local function RightPages()
	if searching then
		return D.found
	end
	local c = D.lines[LineIndex() or 0]
	return c and c.pages or EMPTY
end
D.RightPages = RightPages   -- (the tests)

-- a slot's item (1 .. 12 the left page's, 13 .. 24 the right page's) and its page
function D.At(i)
	local page
	if i <= L.PER_PAGE then
		page = D.left.pages[wanted.lpage]
	else
		page = RightPages()[wanted.rpage]
	end
	return page and page.items[(i - 1) % L.PER_PAGE + 1], page
end

Page.wanted = wanted   -- (the tests and the dumps)

-- a flyout's spells as the game's flyout lists them opened from its spellbook (SpellFlyoutMixin:Toggle, not from a
-- bar): the known slots; every rank with Show All Ranks, else the highest of each spell in its place; { spell, show
-- (the spell its icon shows), name }
function D.FlyoutSpells(id)
	local list = {}
	local info, slotInfo = rawget(_G, "GetFlyoutInfo"), rawget(_G, "GetFlyoutSlotInfo")
	if type(info) ~= "function" or type(slotInfo) ~= "function" or not id then
		return list
	end
	local ok, _, _, num, known = pcall(info, id)
	num = ok and Num(num)
	if not (num and num > 0 and known == true) then
		return list
	end
	local getCVar = rawget(_G, "GetCVar")
	local cok, ranks = pcall(getCVar or error, "ShowAllSpellRanks")
	local all = cok and Txt(ranks) ~= "0"
	local spellApi = rawget(_G, "C_Spell")
	local last
	for i = 1, num do
		local sok, spell, override, isKnown, name = pcall(slotInfo, id, i)
		spell, override, name = sok and Num(spell), sok and Num(override), sok and Txt(name)
		if spell and isKnown == true then
			local lok, level = pcall(spellApi and spellApi.GetSpellLevelLearned or error, spell)
			level = lok and Num(level) or 0
			if all or not last or last.name ~= name then
				last = { spell = spell, show = override or spell, name = name, level = level }
				list[#list + 1] = last
			elseif last.level < level then
				last.spell, last.show, last.level = spell, override or spell, level   -- (the higher rank in its place)
			end
		end
	end
	return list
end

--------------------------------------------------------------------------------
-- the secure driver (restricted code: the whole book's casts handed to it out of a fight; its "turn" points the left
-- page's 12 spell buttons at General's page and the right page's 12 at the picked line's page (or the search's), its
-- "at" says whether a line is on the right page, its "ribbon" turns the right page to a ribbon's line) and what each
-- spell button does
--------------------------------------------------------------------------------

local driver
local covers = {}       -- [1 .. 24] the spell buttons (made by Book.LaySecure out of a fight)
local fly = { lists = {}, buttons = {} }   -- the spell flyout: [id] = its spells (pushed), the tray's buttons; its
                                           -- functions with the parts (fly.Ready, fly.Opened)

-- (what Push hands over: SLOTS[page * 12 + k] every page's spells, General's pages first (LN of them), then each
-- line's (RBASE[i] its first, RN[i] how many; PET the pet's line), then the search's (SBASE, SN); NLINES, SEARCH;
-- LPAGE, LINE, RPAGE the pages shown. how: "chapter" (n a line, or "pet"), "step" (n -1 or 1 on page `side`, 1 the
-- left), "set" (as handed over))
local TURN = [[
	local how, n, side = ...
	local l, line, r = LPAGE or 1, LINE, RPAGE or 1
	if how == "chapter" then
		if SEARCH then
			self:CallMethod("Unsearch", n)
			return
		end
		if n == "pet" then
			n = PET
		end
		if n and n ~= line then
			line, r = n, 1
		end
	elseif how == "step" then
		if side == 1 then
			l = l + n
		else
			r = r + n
		end
	end
	local lines = NLINES or 0
	if not line or line < 1 or line > lines then
		line = lines > 0 and 1 or nil
	end
	local ln, rn = LN or 1, 1
	if SEARCH then
		rn = SN or 1
	elseif line then
		rn = RN[line] or 1
	end
	if l > ln then
		l = ln
	end
	if l < 1 then
		l = 1
	end
	if r > rn then
		r = rn
	end
	if r < 1 then
		r = 1
	end
	local moved = l ~= LPAGE or line ~= LINE or r ~= RPAGE
	LPAGE, LINE, RPAGE = l, line, r
	local tray = self:GetFrameRef("tray")
	if tray then
		tray:Hide()
	end
	local lb, rb = (l - 1) * 12, nil
	if SEARCH then
		rb = SBASE
	elseif line then
		rb = RBASE[line]
	end
	if rb then
		rb = rb + (r - 1) * 12
	end
	for i = 1, 24 do
		local b = self:GetFrameRef("slot" .. i)
		if b then
			local e
			if i <= 12 then
				e = SLOTS and SLOTS[lb + i]
			elseif rb then
				e = SLOTS and SLOTS[rb + i - 12]
			end
			if e then
				b:SetAttribute("type", e[1] ~= "" and e[1] or nil)
				b:SetAttribute("spell", e[2] ~= "" and e[2] or nil)
				b:SetAttribute("action", e[3] ~= 0 and e[3] or nil)
				b:SetAttribute("type2", e[4] ~= "" and e[4] or nil)
				b:SetAttribute("macrotext2", e[5] ~= "" and e[5] or nil)
				b:SetAttribute("mellofly", e[6] ~= 0 and e[6] or nil)
			else
				b:SetAttribute("type", nil)
				b:SetAttribute("spell", nil)
				b:SetAttribute("action", nil)
				b:SetAttribute("type2", nil)
				b:SetAttribute("macrotext2", nil)
				b:SetAttribute("mellofly", nil)
			end
		end
	end
	self:CallMethod("Drawn", l, line or 0, r, how, moved)
]]

-- (BookFight's key on a line, the pet book key: "at" true closes the book, else it turns there)
local AT = [[
	local c = ...
	if c == "pet" then
		c = PET
	end
	return c ~= nil and not SEARCH and LINE == c
]]

local RIBBON = [[
	local c = ...
	if SEARCH then
		self:CallMethod("Unsearch", c)
		return
	end
	self:RunAttribute("turn", "chapter", c)
]]

-- the spells', the ribbons' and the arrows' wheel (wrapped: self the button, control the driver): its page turned
-- ("melloside" the page it is on: 1 the left)
local WHEEL = [[
	control:RunAttribute("turn", "step", offset > 0 and -1 or 1, self:GetAttribute("melloside") or 2)
]]

-- a spell button's click, before its own (wrapped: self the button, control the driver): a flyout's ("mellofly", its
-- id) opens the tray of its spells beside it (the driver's FLY lists; "mellodir" the side it opens to), or closes it
-- when it shows for this one, and casts nothing (false: its click stops here); the chat-link and pick-up modifiers
-- go on to its PostClick; any other spell's click closes the tray
local FLY_OPEN = [[
	local tray = control:GetFrameRef("tray")
	local id = self:GetAttribute("mellofly")
	if not id then
		if tray and tray:IsShown() then
			tray:Hide()
		end
		return
	end
	if IsModifiedClick("CHATLINK") or IsModifiedClick("PICKUPACTION") then
		return
	end
	if not tray then
		return false
	end
	local n = self:GetAttribute("melloslot")
	if tray:IsShown() and OPEN == n then
		tray:Hide()
		return false
	end
	local list, count = FLY and FLY[id], FLYN and FLYN[id] or 0
	if not list or count < 1 then
		return false
	end
	local left = self:GetAttribute("mellodir") == "LEFT"
	for k = 1, FLYMADE or 0 do
		local b = control:GetFrameRef("fly" .. k)
		if k <= count then
			local x = FLYPAD + (k - 1) * FLYSTEP
			b:SetAttribute("spell", list[k])
			b:ClearAllPoints()
			if left then
				b:SetPoint("RIGHT", tray, "RIGHT", -x, 0)
			else
				b:SetPoint("LEFT", tray, "LEFT", x, 0)
			end
			b:Show()
		else
			b:Hide()
		end
	end
	tray:SetWidth(2 * FLYPAD + count * FLYSTEP - FLYGAP)
	tray:ClearAllPoints()
	if left then
		tray:SetPoint("RIGHT", self, "LEFT", -FLYEDGE, 0)
	else
		tray:SetPoint("LEFT", self, "RIGHT", FLYEDGE, 0)
	end
	tray:Show()
	OPEN = n
	control:CallMethod("FlyOpened", id, n)
	return false
]]

-- a spell in the tray picked (wrapped: control the driver): cast by its own click, then the tray closed (the game's
-- ClosePopup after its cast); the chat-link and pick-up clicks leave it open
local FLY_PICK = [[
	if IsModifiedClick("CHATLINK") or IsModifiedClick("PICKUPACTION") then
		return
	end
	return nil, true
]]
local FLY_PICKED = [[
	local tray = control:GetFrameRef("tray")
	if tray then
		tray:Hide()
	end
]]

-- a spell button's drag, before its own (wrapped: self the button): in a fight the pick-up made by the game's restricted
-- code (the handler's "spell" pick-up, C_Spell.PickupSpell), a plain drag's C_SpellBook.PickupSpellBookItem being
-- forbidden there (the user, 2026-12-05: a spell put on the bars in a fight, blocked); a player's spell (its id) only,
-- else nothing (false: its drag stops here); out of a fight the plain drag, the game's own pick-up
local DRAG = [[
	if not PlayerInCombat() then
		return
	end
	local spell = self:GetAttribute("spell")
	if self:GetAttribute("type") == "spell" and type(spell) == "number" then
		return "spell", spell
	end
	return false
]]

-- the pet bar's slot holding a pet's spell or action (the secure "pet" click casts it as the pet bar does)
local function PetSlot(it)
	local info = rawget(_G, "GetPetActionInfo")
	if type(info) ~= "function" then
		return nil
	end
	local want = Txt(it.name)
	for i = 1, rawget(_G, "NUM_PET_ACTION_SLOTS") or 10 do
		local ok, name, _, token, _, _, _, spell = pcall(info, i)
		if ok then
			name = Txt(name)
			if name and token then
				name = Txt(rawget(_G, name)) or name
			end
			if (it.spell and Num(spell) == it.spell) or (want and name == want) then
				return i
			end
		end
	end
	return nil
end

-- what a spell button does for an item: type, spell, action, type2, macrotext2 (the secure button's attributes), and a
-- flyout's id (its click opens the tray: FLY_OPEN)
local NONE = "mellonone"   -- (a type no handler has: the click does nothing)
function D.Entry(it)
	if not it or it.future or it.passive then
		return nil
	end
	if it.kind == Kind("Flyout") then
		return it.action and NONE or nil, nil, nil, nil, nil, it.action
	end
	local pet = it.bank == Bank("Pet")
	if pet then
		local slot = PetSlot(it)
		local t, spell = slot and "pet" or nil, nil
		if not slot and it.kind == Kind("Spell") and Txt(it.name) then
			t, spell = "spell", it.name
		end
		-- (the game's right click on a pet's spell: its autocast toggled, never cast)
		local allowed = SB("GetSpellBookItemAutoCast", it.slot, it.bank)
		local t2, m2 = NONE, nil
		if allowed == true and Txt(it.name) then
			t2, m2 = "macro", "/petautocasttoggle " .. it.name
		end
		return t, spell, slot, t2, m2
	end
	if it.kind == Kind("Spell") and it.spell then
		return "spell", it.spell, nil, nil, nil
	end
	return nil
end

local function Q(v)
	if v == nil then
		return '""'
	end
	if type(v) == "number" then
		return tostring(v)
	end
	return string.format("%q", v)
end

-- a list of pages handed to the driver from its page g on (their spells, the flyouts' lists): the next free page, the
-- longest flyout
local function PushPages(out, list, g, most)
	for _, page in ipairs(list) do
		for k = 1, L.PER_PAGE do
			local t, spell, action, t2, m2, id = D.Entry(page.items[k])
			if t or t2 then
				out[#out + 1] = ("SLOTS[%d] = newtable(%s, %s, %s, %s, %s, %d)"):format(g * L.PER_PAGE + k, Q(t),
					Q(spell), tostring(action or 0), Q(t2), Q(m2), id or 0)
			end
			if id and not fly.lists[id] then
				local spells = D.FlyoutSpells(id)
				fly.lists[id] = spells
				most = max(most, #spells)
				local ids = {}
				for n, e in ipairs(spells) do
					ids[n] = tostring(e.spell)
				end
				out[#out + 1] = ("FLY[%d] = newtable(%s); FLYN[%d] = %d"):format(id, table.concat(ids, ", "), id, #spells)
			end
		end
		g = g + 1
	end
	return g, most
end

-- the whole book handed to the driver (out of a fight), then the pages `wanted` shown
local function Push()
	if not driver or InCombatLockdown() then
		return false
	end
	local out = { "SLOTS = newtable(); RBASE = newtable(); RN = newtable(); FLY = newtable(); FLYN = newtable()" }
	wipe(fly.lists)
	local g, most = PushPages(out, D.left.pages, 0, 0)
	out[#out + 1] = ("LN = %d; NLINES = %d; SEARCH = %s; PET = nil"):format(#D.left.pages, #D.lines,
		searching and "true" or "false")
	for i, c in ipairs(D.lines) do
		out[#out + 1] = ("RBASE[%d] = %d; RN[%d] = %d"):format(i, g * L.PER_PAGE, i, #c.pages)
		if c.key == "pet" then
			out[#out + 1] = ("PET = %d"):format(i)
		end
		g, most = PushPages(out, c.pages, g, most)
	end
	out[#out + 1] = ("SBASE = %d; SN = %d"):format(g * L.PER_PAGE, max(1, #D.found))
	most = select(2, PushPages(out, D.found, g, most))
	-- (the tray and enough spell buttons for the longest flyout, made now: out of a fight)
	local made = fly.Ready and fly.Ready(most) or 0
	out[#out + 1] = ("FLYMADE = %d; FLYPAD = %s; FLYSTEP = %s; FLYGAP = %s; FLYEDGE = %s"):format(made,
		Q(U(L.FLY_PAD)), Q(U(L.SW + L.FLY_GAP)), Q(U(L.FLY_GAP)), Q(U(L.FLY_EDGE)))
	out[#out + 1] = ("LPAGE = %d; LINE = %s; RPAGE = %d"):format(wanted.lpage, tostring(LineIndex()), wanted.rpage)
	out[#out + 1] = 'self:RunAttribute("turn", "set")'
	local ok, err = pcall(driver.Execute, driver, table.concat(out, "\n"))
	if not ok then
		geterrorhandler()(err)
	end
	return ok
end

-- (made out of a fight, the first time the page or a key asks; it shows nothing)
function Page.Driver()
	if not driver and not InCombatLockdown() then
		driver = CreateFrame("Frame", "MelloUIBookSpellDriver", UIParent, "SecureHandlerBaseTemplate")
		driver:Hide()
		driver:SetAttribute("turn", TURN)
		driver:SetAttribute("at", AT)
		driver:SetAttribute("ribbon", RIBBON)
		driver.Drawn = function(_, l, line, r, how, moved)
			Page.Drawn(l, line, r, how, moved)
		end
		driver.Unsearch = function(_, c)
			Page.Unsearch(c)
		end
		driver.FlyOpened = function(_, id, n)
			fly.Opened(id, n)
		end
	end
	return driver
end

-- the pet book key dead without a pet spellbook (the game's opens nothing then)
function Page.KeyDead(chapter)
	if chapter ~= "pet" then
		return false
	end
	for _, line in ipairs(D.Lines()) do
		if line.key == "pet" then
			return false
		end
	end
	return true
end

--------------------------------------------------------------------------------
-- the parts (made with the page)
--------------------------------------------------------------------------------

local P = { slots = {}, ribbons = {}, options = {} }
Page.parts = P   -- (the tests and the dumps)
local bodies = {}   -- [a slot's body: the pad's stop for its spell] = the slot ("the pad", below)

local function PadCore()
	return rawget(MelloUI, "Gamepad")
end
-- the pages' names carved (Book.Carving: L.CARVED in spellbook_titles.tga), else engraved live
L.CARVINGS = { file = L.CARVE_FILE, w = L.CARVE_SIZE, h = L.CARVE_SIZE, y = L.CARVE_Y, cellH = L.CARVE_H,
	cells = L.CARVED }

local function Texture(parent, layer, sub)
	return parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
end

-- an icon in a slot frame laid at x0, y0 .. x1, y1 (book units; rel: from that frame's top left, else the book's):
-- the frame's rim (the slot frame with its well cut out) on `rim`, drawn over the icon as the game's buttons' borders
-- are; the icon on the hole, a pixel under the rim, cut to the hole's shape (its own painted edge trimmed)
local function InFrame(rim, icon, x0, y0, x1, y1, rel)
	local w = L.WELL
	local kx, ky = (x1 - x0) / L.FRAME_W, (y1 - y0) / L.FRAME_H
	Art(rim, "rim")
	Book.Rect(rim, x0, y0, x1, y1, rel)
	Book.Rect(icon, x0 + w[1] * kx, y0 + w[2] * ky, x0 + w[3] * kx, y0 + w[4] * ky, rel)
	local aspect = (w[3] - w[1]) * kx / ((w[4] - w[2]) * ky)
	local cw, ch = (1 - 2 * L.EDGE) * min(aspect, 1), (1 - 2 * L.EDGE) / max(aspect, 1)
	icon:SetTexCoord(0.5 - cw / 2, 0.5 + cw / 2, 0.5 - ch / 2, 0.5 + ch / 2)
end

-- a spell's slot (plain: its look on its body, hidden while the slot is empty; the slot itself always shown, so its
-- secure button is made with the page and is there for any spread a fight turns to)
local function MakeSlot(holder, i)
	local x, y = SlotPlace(i)
	local slot = CreateFrame("Frame", nil, holder)
	Book.Rect(slot, x, y, x + L.SW, y + L.SH)
	-- (a button: the pad's stop for the spell, its A the secure cover's click; the pointer's is the cover over it)
	local s = CreateFrame("Button", nil, slot)
	s:SetAllPoints(slot)
	slot.body = s
	s.icon = Texture(s, "ARTWORK", 1)
	s.cooldown = CreateFrame("Cooldown", nil, s, "CooldownFrameTemplate")
	s.cooldown:SetAllPoints(s.icon)
	s.cooldown:SetDrawEdge(false)
	s.cooldown:SetHideCountdownNumbers(true)
	s.marks = CreateFrame("Frame", nil, s)
	s.marks:SetAllPoints(s)
	s.marks:SetFrameLevel(s.cooldown:GetFrameLevel() + 2)
	-- (the rim over the cooldown's sweep too)
	s.frame = Texture(s.marks, "ARTWORK", 1)
	InFrame(s.frame, s.icon, x, y, x + L.SW, y + L.SH)
	s.ring = Texture(s.marks, "OVERLAY", 1)
	Art(s.ring, "ring")
	Book.Rect(s.ring, x + L.RING_X, y + L.RING_Y, x + L.RING_X + L.RING_W, y + L.RING_Y + L.RING_H)
	-- (a pet's spell: the game's autocast marks, its corners when it may autocast, the turning ants while it does)
	s.corners = Texture(s.marks, "OVERLAY", 2)
	s.corners:SetAllPoints(s.icon)
	pcall(s.corners.SetAtlas, s.corners, "spellbook-item-petautocast-corners")
	s.ants = Texture(s.marks, "OVERLAY", 3)
	s.ants:SetAllPoints(s.icon)
	pcall(s.ants.SetAtlas, s.ants, "UI-HUD-ActionBar-PetAutoCast-Ants")
	s.spin = MelloUI.Anim:Group(s.ants, "REPEAT")
	local rot = s.spin:CreateAnimation("Rotation")
	rot:SetDegrees(-360)
	rot:SetDuration(4)
	s.light = Texture(s.marks, "OVERLAY", 4)
	s.light:SetAllPoints(s.icon)
	s.light:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	s.light:SetBlendMode("ADD")
	s.light:Hide()
	-- (a flyout: the gear flyout's side arrow on the edge its tray opens from)
	s.arrow = Texture(s.marks, "OVERLAY", 5)
	local ax = i > L.PER_PAGE and x - L.FLY_ARROW_W + L.FLY_ARROW_IN or x + L.SW - L.FLY_ARROW_IN
	local ay = y + (L.SH - L.FLY_ARROW_H) / 2
	Book.Rect(s.arrow, ax, ay, ax + L.FLY_ARROW_W, ay + L.FLY_ARROW_H)
	s.arrow:Hide()
	s.name = Book.Text(s, "GameFontNormal", "ink")
	s.name:SetJustifyH("LEFT")
	s.name:SetWidth(U(L.TEXT_W))
	s.name:SetMaxLines(2)
	s.sub = Book.Text(s, "GameFontNormalSmall", "ink")
	Book.Ink(s.sub, "faded")
	s.sub:SetJustifyH("LEFT")
	s.sub:SetWidth(U(L.TEXT_W))
	s.sub:SetWordWrap(false)
	s.req = Book.Text(s, "GameFontNormalSmall", "ink")
	Book.Ink(s.req, "faded")
	s.req:SetJustifyH("LEFT")
	s.req:SetWidth(U(L.TEXT_W))
	s.req:SetWordWrap(false)
	s.x, s.y, s.index = x, y, i
	return slot
end

-- the name, the rank and the level line laid as one block centred on the slot
local function LayText(slot)
	local s = slot.body
	local h = Num(s.name:GetStringHeight()) or 0
	local sh = s.sub:IsShown() and (Num(s.sub:GetStringHeight()) or 0) + U(1) or 0
	local rh = s.req:IsShown() and (Num(s.req:GetStringHeight()) or 0) + U(1) or 0
	local top = U(L.SH / 2) - (h + sh + rh) / 2
	s.name:ClearAllPoints()
	s.name:SetPoint("TOPLEFT", slot, "TOPLEFT", U(L.TEXT_X), -top)
	s.sub:ClearAllPoints()
	s.sub:SetPoint("TOPLEFT", s.name, "BOTTOMLEFT", 0, -U(1))
	s.req:ClearAllPoints()
	s.req:SetPoint("TOPLEFT", s.sub:IsShown() and s.sub or s.name, "BOTTOMLEFT", 0, -U(1))
end

local function Cooldown(slot, it)
	local cd = slot.body.cooldown
	local spell = rawget(_G, "C_Spell")
	if it and it.spell and not it.passive and not it.future and it.kind ~= Kind("Flyout") and spell
		and spell.GetSpellCooldownDuration and cd.SetCooldownFromDurationObject then
		local ok, d = pcall(spell.GetSpellCooldownDuration, it.spell)
		if ok and d ~= nil and pcall(cd.SetCooldownFromDurationObject, cd, d, true) then
			return
		end
	end
	cd:Clear()
end

local function Autocast(slot, it)
	local s = slot.body
	local allowed, on
	if it and it.bank == Bank("Pet") and not it.offSpec then
		allowed, on = SB("GetSpellBookItemAutoCast", it.slot, it.bank)
	end
	s.corners:SetShown(allowed == true)
	s.ants:SetShown(allowed == true and on == true)
	if allowed == true and on == true then
		if not s.spin:IsPlaying() then
			MelloUI.Anim:PlayGroup(s.spin)
		end
	else
		MelloUI.Anim:StopGroup(s.spin)
	end
end

-- the gold ring: a spell on none of the bars (not while one is dragged)
local function Ring(slot)
	local it = slot.item
	slot.body.ring:SetShown(it ~= nil and not P.dragging and BarStatus(it) == 2)
end

-- a flyout's side arrow, the gear flyout's lit one (its dark resting one reads as a speck at a slot's size); turned
-- back while its tray shows for it (mirrored on the right page: its tray opens leftward)
local function Arrow(slot)
	local s, it = slot.body, slot.item
	local on = it ~= nil and it.kind == Kind("Flyout")
	s.arrow:SetShown(on)
	if on then
		Art(s.arrow, fly.open == s.index and "side_open" or "side_lit", s.index > L.PER_PAGE)
	end
end

-- a spell drawn in its slot (nil: the slot empty)
local function DrawSlot(slot, it)
	slot.item = it
	local s = slot.body
	s:SetShown(it ~= nil)
	if not it then
		return
	end
	local icon = SB("GetSpellBookItemTexture", it.slot, it.bank)
	s.icon:SetTexture(icon or it.icon)
	local unlearned = it.future or it.offSpec
	s.icon:SetDesaturated(unlearned)
	s.icon:SetAlpha(unlearned and L.UNLEARNED_A or 1)
	s.name:SetText(it.name)
	local sub = Txt(it.sub)
	if (not sub or sub == "") and it.passive then
		sub = G("SPELL_PASSIVE", "Passive")
	end
	s.sub:SetText(sub or "")
	s.sub:SetShown(sub ~= nil and sub ~= "")
	local req
	if it.future then
		local level = Num(SB("GetSpellBookItemLevelLearned", it.slot, it.bank))
		local mine = Num(UnitLevel("player"))
		if level and mine and level > mine then
			local fmt = G("SPELLBOOK_AVAILABLE_AT", "Available at level %d")
			req = fmt:format(level)
		else
			req = G("SPELLBOOK_TRAINABLE", "Trainable")
		end
	end
	s.req:SetText(req or "")
	s.req:SetShown(req ~= nil)
	for _, fs in ipairs({ s.name, s.sub, s.req }) do
		fs:SetAlpha(unlearned and L.UNLEARNED_A or 1)
	end
	LayText(slot)
	Ring(slot)
	Arrow(slot)
	Cooldown(slot, it)
	Autocast(slot, it)
end

-- a ribbon: the resting piece and the lit one (one shown), the small slot frame with the chapter's icon, its name
local function MakeRibbon(holder, i)
	local top = L.RIB_TOPS[i]
	local r = CreateFrame("Button", nil, holder)
	Book.Rect(r, L.RIB_HIT[1], top, L.RIB_HIT[2], top + L.RIB_HIT[3])
	r:SetFrameLevel(holder:GetFrameLevel() + 20)
	local art = CreateFrame("Frame", nil, holder)
	art:SetAllPoints(holder)
	art:SetFrameLevel(holder:GetFrameLevel() + 2)
	r.rest = Texture(art, "ARTWORK", 1)
	Art(r.rest, "rest")
	Book.Rect(r.rest, L.RIB_X, top - L.RIB_REST_UP, L.RIB_X + L.RIB_W, top - L.RIB_REST_UP + L.RIB_REST_H)
	r.lit = Texture(art, "ARTWORK", 1)
	Art(r.lit, "lit")
	Book.Rect(r.lit, L.RIB_X, top - L.RIB_LIT_UP, L.RIB_X + L.RIB_W, top - L.RIB_LIT_UP + L.RIB_LIT_H)
	local f = L.RIB_FRAME
	r.icon = Texture(art, "ARTWORK", 2)
	r.frame = Texture(art, "ARTWORK", 3)
	InFrame(r.frame, r.icon, f[1], top + f[2], f[1] + f[3], top + f[2] + f[4])
	r.label = W.Text(art, "GameFontNormalSmall")
	Book.Light(r.label, "plate")
	r.label:SetPoint("CENTER", Book.frame, "TOPLEFT", U(L.RIB_NAME[1]), -U(top + L.RIB_NAME[2]))
	r.label:SetWidth(U(L.RIB_NAME[3]))
	r.label:SetWordWrap(false)
	r.label:SetJustifyH("CENTER")
	r.art, r.index = art, i
	return r
end

-- the pieces the Talents page shares (BookTalents.lua: the same spread, its ribbons, slots and carvings)
Page.Shared = { Art = Art, InFrame = InFrame, Ribbon = MakeRibbon, L = L, CARVINGS = L.CARVINGS }

--------------------------------------------------------------------------------
-- the pages drawn (plain code: after the driver turned them, in a fight too)
--------------------------------------------------------------------------------

-- a page arrow's look: held, lit under the pointer, dimmed at its page's end; hidden while its page has one page
local function Arrow_Look(self)
	local on = self:IsEnabled()
	Art(self.face, (on and self.held) and "page_down" or (on and self.over) and "page_lit" or "page", self.prev)
	self.face:SetAlpha(on and 1 or L.DIM_A)
	self.face:SetShown(self.needed ~= false)
end

-- a page's name (its line's, or the search's kind: carved, else live), its number "p / n" and its two arrows (shown
-- when it has more than one page, dimmed at its ends; their secure covers stay laid: a fight may give the page more)
local function DrawSide(side, list, p)
	local page = list[p]
	local plate = P.plates[side]
	plate:SetText(page and page.chapter.name or "")
	Book.Fit(plate, U(L.NAMES[side][3] - L.NAMES[side][1] - 20))
	Book.Carve(P.carvings[side], page and Txt(page.chapter.name), L.NOTCH[side])
	local n = #list
	P.numbers[side]:SetText(n > 1 and ("%d / %d"):format(p, n) or "")
	for k = side * 2 - 1, side * 2 do
		local a = P.arrows[k]
		a.needed = n > 1
		a:SetEnabled(n > 1 and (a.prev and p > 1 or not a.prev and p < n))
		Arrow_Look(a)
	end
end

local function DrawPages()
	for i = 1, L.PER_SPREAD do
		DrawSlot(P.slots[i], (D.At(i)))
	end
	DrawSide(1, D.left.pages, wanted.lpage)
	DrawSide(2, RightPages(), wanted.rpage)
	-- the ribbons: the right page's lines (kept while searching), the picked one lit (none while searching)
	local line = not searching and D.lines[1] and LineIndex()
	local count = 0
	for i, r in ipairs(P.ribbons) do
		local c = D.lines[i]
		local lit = c ~= nil and i == line
		count = c and i or count
		r:SetShown(c ~= nil)
		r.art:SetShown(c ~= nil)
		if c then
			r.rest:SetShown(not lit)
			r.lit:SetShown(lit)
			r.icon:SetTexture(c.icon)
			r.label:SetText(c.name)
			Book.Fit(r.label, U(L.RIB_NAME[3]))
			Book.Light(r.label, lit and "lit" or "plate")
			r.tipTitle = c.name
		end
	end
	-- (a ribbon come or gone, the pet's: its secure cover made or put away, out of a fight)
	if P.ribbonCount ~= count and not InCombatLockdown() and Book.frame and Book.frame:IsShown() and P.laid then
		P.ribbonCount = count
		Book.LaySecure()
	end
	P.ribbonCount = count
end

-- the driver turned the pages (or a push showed them): drawn, the leaf turned (2.1.116: a page arrow the way it
-- stepped on its page, a ribbon by the lines' order; Book.TurnView, the plain click when no leaf turns)
function Page.Drawn(l, line, r, how, moved)
	local wasL, wasR, wasLine = wanted.lpage, wanted.rpage, LineIndex()
	wanted.lpage, wanted.rpage = Num(l) or 1, Num(r) or 1
	local c = D.lines[Num(line) or 0]
	if c then
		wanted.line = c.key
	end
	if not P.built then
		return
	end
	DrawPages()
	if moved and how ~= "set" and Book.frame and Book.frame:IsShown() then
		if how == "step" and wanted.lpage ~= wasL then
			Book.TurnView(Page, wasL, wanted.lpage)
		elseif how == "step" then
			Book.TurnView(Page, wasR, wanted.rpage)
		else
			Book.TurnView(Page, wasLine, Num(line))
		end
	end
	-- (the spell under the pointer drawn again: its tooltip follows; the one under the pad's focus too)
	local over = P.over
	if over and over:IsMouseOver() then
		Page.SlotEnter(over)
	end
	local g = PadCore()
	local cur = g and g.Current and g.Current()
	if cur and bodies[cur] and cur:IsVisible() then
		Page.SlotEnter(bodies[cur])
	end
end

--------------------------------------------------------------------------------
-- the spell buttons (secure, over the slots: Book.Secure on the page's secure holder)
--------------------------------------------------------------------------------

-- the modifiers the player set for self-cast, linking and picking up (their attributes on each button: the self-cast
-- one a unit, the other two a type no handler has, so the click casts nothing and the PostClick links or picks up)
local function Modifiers(b)
	local get = rawget(_G, "GetModifiedClick")
	local function Prefix(action)
		local ok, m = pcall(get or error, action)
		m = ok and Txt(m)
		if not m or m == "" or m == "NONE" then
			return nil
		end
		return m:lower() .. "-"
	end
	for _, attr in ipairs({ "alt-unit*", "ctrl-unit*", "shift-unit*", "alt-type*", "ctrl-type*", "shift-type*" }) do
		b:SetAttribute(attr, nil)
	end
	local mine = Prefix("SELFCAST")
	if mine then
		b:SetAttribute(mine .. "unit*", "player")
	end
	for _, action in ipairs({ "PICKUPACTION", "CHATLINK" }) do
		local p = Prefix(action)
		if p then
			b:SetAttribute(p .. "type*", NONE)
		end
	end
end

local function Tooltip(owner, it)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	local ok = pcall(GameTooltip.SetSpellBookItem, GameTooltip, it.slot, it.bank)
	if not ok then
		GameTooltip:SetText(Txt(it.name) or "")
	end
	local status = BarStatus(it)
	if BAR_KINDS[status] then
		local c = rawget(_G, "LIGHTBLUE_FONT_COLOR")
		local line = G(BAR_KINDS[status], BAR_ENGLISH[status])
		if c and c.GetRGB then
			GameTooltip:AddLine(line, c:GetRGB())
		else
			GameTooltip:AddLine(line, 0.53, 0.67, 1)
		end
	end
	GameTooltip:Show()
end

function Page.SlotEnter(s)
	P.over = s
	local it = s.item
	s.body.light:SetShown(it ~= nil and not it.future and not it.offSpec)
	if it then
		Tooltip(s, it)
	else
		GameTooltip_Hide()
	end
end

local function SlotLeave(s)
	if P.over == s then
		P.over = nil
	end
	s.body.light:Hide()
	GameTooltip_Hide()
end

-- the modified clicks the secure click leaves to plain code (the game's SpellBookItemButtonMixin:OnModifiedClick)
local function Linked(it)
	local macro = rawget(_G, "MacroFrameText")
	if macro and macro.HasFocus and macro:HasFocus() then
		local name, sub = Txt(it.name), Txt(it.sub)
		if name then
			local text = (sub and sub ~= "" and not it.passive) and ("%s(%s)"):format(name, sub) or name
			macro:Insert(text)
		end
		return
	end
	local link = SB("GetSpellBookItemTradeSkillLink", it.slot, it.bank) or SB("GetSpellBookItemLink", it.slot, it.bank)
	local util = rawget(_G, "ChatFrameUtil")
	if link and util and util.InsertLink then
		pcall(util.InsertLink, link)
	elseif link and rawget(_G, "ChatEdit_InsertLink") then
		pcall(ChatEdit_InsertLink, link)
	end
end

-- (in a fight only the drag picks up, by restricted code: DRAG; the pick-up modifier's click waits)
local function PickUp(it)
	if InCombatLockdown() then
		MelloUI:Announce(Tr("After the fight"))
		return
	end
	local api = rawget(_G, "C_SpellBook")
	if api and api.PickupSpellBookItem then
		pcall(api.PickupSpellBookItem, it.slot, it.bank)
	end
end

-- (the Professions page's spell buttons: the same modified clicks)
Page.Shared.Modifiers, Page.Shared.Linked, Page.Shared.PickUp = Modifiers, Linked, PickUp

local function Slot_PostClick(self)
	local it = self.slot and self.slot.item
	if not it then
		return
	end
	if IsModifiedClick("CHATLINK") then
		Linked(it)
	elseif IsModifiedClick("PICKUPACTION") then
		PickUp(it)
	end
end

local function Slot_OnDragStart(self)
	local it = self.slot and self.slot.item
	if it then
		PickUp(it)
		P.dragging = true
		self.slot.body.ring:Hide()
	end
end

local function Slot_OnEnter(self)
	Page.SlotEnter(self.slot)
end

local function Slot_OnLeave(self)
	SlotLeave(self.slot)
end

local function NoWheel() end

local function Wheel(b)
	b:EnableMouseWheel(true)
	b:SetScript("OnMouseWheel", NoWheel)
	local wrap = rawget(_G, "SecureHandlerWrapScript")
	if wrap and Page.Driver() then
		pcall(wrap, b, "OnMouseWheel", Page.Driver(), WHEEL)
	end
end

-- a spell button made (Book.LaySecure, out of a fight): the driver's ref, the modifiers, the plain parts, its page;
-- pointed at the spell shown now
local function SlotSetup(i)
	return function(b, s)
		covers[i] = b
		b.slot = s
		Page.Driver():SetFrameRef("slot" .. i, b)
		b:RegisterForDrag("LeftButton")
		Modifiers(b)
		b:SetScript("PostClick", Slot_PostClick)
		b:SetScript("OnDragStart", Slot_OnDragStart)
		b:SetScript("OnEnter", Slot_OnEnter)
		b:SetScript("OnLeave", Slot_OnLeave)
		Wheel(b)
		b:SetAttribute("melloslot", i)
		b:SetAttribute("melloside", i > L.PER_PAGE and 2 or 1)
		b:SetAttribute("mellodir", i > L.PER_PAGE and "LEFT" or "RIGHT")
		local wrap = rawget(_G, "SecureHandlerWrapScript")
		if wrap then
			pcall(wrap, b, "OnClick", Page.Driver(), FLY_OPEN)
			pcall(wrap, b, "OnDragStart", Page.Driver(), DRAG)
		end
		local t, spell, action, t2, m2, id = D.Entry(s.item)
		b:SetAttribute("type", t)
		b:SetAttribute("spell", spell)
		b:SetAttribute("action", action)
		b:SetAttribute("type2", t2)
		b:SetAttribute("macrotext2", m2)
		b:SetAttribute("mellofly", id)
	end
end

--------------------------------------------------------------------------------
-- the spell flyout's tray (Use Flyouts): secure, on the Spellbook page's secure holder (shown with the page), made
-- out of a fight with the first push that has a flyout; its spell buttons cast as the slots' do, placed and pointed
-- at a flyout's spells by the slot's FLY_OPEN; drawn here after (fly.Opened)
--------------------------------------------------------------------------------

local function FlyButton_OnEnter(self)
	self.light:Show()
	if self.spell then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 4, 4)
		if not pcall(GameTooltip.SetSpellByID, GameTooltip, self.spell, false, true) then
			GameTooltip:SetText(self.name or "")
		end
		GameTooltip:Show()
	end
end

local function FlyButton_OnLeave(self)
	self.light:Hide()
	GameTooltip_Hide()
end

-- (in a fight only the drag picks up, by restricted code: DRAG)
local function FlyPickUp(self)
	if InCombatLockdown() then
		MelloUI:Announce(Tr("After the fight"))
		return
	end
	local api = rawget(_G, "C_Spell")
	if self.spell and api and api.PickupSpell then
		pcall(api.PickupSpell, self.spell)
	end
end

-- the chat-link and pick-up clicks (the game's SpellFlyoutPopupButtonMixin:OnClick and its drag)
local function FlyButton_PostClick(self)
	if not self.spell then
		return
	end
	if IsModifiedClick("CHATLINK") then
		local macro = rawget(_G, "MacroFrameText")
		if macro and macro.HasFocus and macro:HasFocus() then
			if self.name then
				macro:Insert(self.name)
			end
			return
		end
		local api = rawget(_G, "C_Spell")
		local link = api and ((api.GetSpellTradeSkillLink and select(2, pcall(api.GetSpellTradeSkillLink, self.spell)))
			or (api.GetSpellLink and select(2, pcall(api.GetSpellLink, self.spell))))
		local util = rawget(_G, "ChatFrameUtil")
		if Txt(link) and util and util.InsertLink then
			pcall(util.InsertLink, link)
		end
	elseif IsModifiedClick("PICKUPACTION") then
		FlyPickUp(self)
	end
end

local flyLit   -- (the tray's button under the pad's focus: its light and tooltip, as under the pointer)

-- (the bus: the pad's focus moved) the tray's buttons are protected, so the pad's look does not run their own OnEnter
local function FlyFocus(c)
	if flyLit and flyLit ~= c then
		FlyButton_OnLeave(flyLit)
		flyLit = nil
	end
	if c and c.melloFly and c:IsVisible() then
		FlyButton_OnEnter(c)
		flyLit = c
	end
end

-- the pad in the tray (MelloUI.Gamepad's popup over the book): on its first spell, B shuts it
local function FlyFirst()
	local b = fly.buttons[1]
	return b and b:IsVisible() and b or nil
end

local function FlyBack()
	if fly.tray and not InCombatLockdown() then
		fly.tray:Hide()
	end
	return true
end

local function FlyTray_OnHide()
	if flyLit then
		FlyButton_OnLeave(flyLit)
		flyLit = nil
	end
	fly.open = nil
	for i = 1, L.PER_SPREAD do
		local slot = P.slots[i]
		if slot then
			Arrow(slot)
		end
	end
end

-- the tray and at least `need` spell buttons (out of a fight); how many there are (0: no tray: the book's secure
-- layer not made, as in the simulator)
function fly.Ready(need)
	local Fight = Book.Fight
	local holder = Fight and Fight.Ready and not InCombatLockdown() and Fight.Ready() and Fight.pages
		and Fight.pages.spellbook
	if not holder or not driver then
		return #fly.buttons
	end
	local tray = fly.tray
	if not tray and need > 0 then
		tray = CreateFrame("Frame", nil, holder, "SecureHandlerShowHideTemplate")
		tray:SetFrameStrata("DIALOG")
		tray:SetClampedToScreen(true)
		tray:SetHeight(U(2 * L.FLY_PAD + L.SH))
		tray:SetWidth(U(2 * L.FLY_PAD + L.SW))
		tray:EnableMouse(true)
		tray:Hide()
		-- (the book closed or the page turned away from in a fight: the tray shut too, not shown again with it)
		tray:SetAttribute("_onhide", [[ self:Hide() ]])
		tray:HookScript("OnHide", FlyTray_OnHide)
		Book.Flyout.Nine(tray, L.FLY_K)
		driver:SetFrameRef("tray", tray)
		fly.tray = tray
		local g = PadCore()
		if g and g.Popup then
			g.Popup(tray, { back = FlyBack, first = FlyFirst })
			MelloUI:On("gamepad:focus", FlyFocus, "MelloUI_Book (Spellbook): a flyout's spell under the pad's focus lit")
		end
	end
	if not tray then
		return 0
	end
	local wrap = rawget(_G, "SecureHandlerWrapScript")
	for k = #fly.buttons + 1, need do
		local b = Fight.Button(tray, "MelloUIBookFly" .. k)
		if not b then
			break
		end
		b.melloFly = true
		b:SetSize(U(L.SW), U(L.SH))
		b:SetPoint("LEFT", tray, "LEFT", U(L.FLY_PAD + (k - 1) * (L.SW + L.FLY_GAP)), 0)
		b:RegisterForDrag("LeftButton")
		b:SetAttribute("type", "spell")
		Modifiers(b)
		b.icon = Texture(b, "ARTWORK", 1)
		b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
		b.cooldown:SetAllPoints(b.icon)
		b.cooldown:SetDrawEdge(false)
		b.cooldown:SetHideCountdownNumbers(true)
		-- (the rim over the cooldown's sweep, as on the page's slots)
		local rim = CreateFrame("Frame", nil, b)
		rim:SetAllPoints(b)
		rim:SetFrameLevel(b.cooldown:GetFrameLevel() + 1)
		b.frame = Texture(rim, "ARTWORK", 1)
		InFrame(b.frame, b.icon, 0, 0, L.SW, L.SH, b)
		b.light = Texture(b, "OVERLAY", 1)
		b.light:SetAllPoints(b.icon)
		b.light:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
		b.light:SetBlendMode("ADD")
		b.light:Hide()
		b:SetScript("OnEnter", FlyButton_OnEnter)
		b:SetScript("OnLeave", FlyButton_OnLeave)
		b:SetScript("PostClick", FlyButton_PostClick)
		b:SetScript("OnDragStart", FlyPickUp)
		if wrap then
			pcall(wrap, b, "OnClick", driver, FLY_PICK, FLY_PICKED)
			pcall(wrap, b, "OnDragStart", driver, DRAG)
		end
		driver:SetFrameRef("fly" .. k, b)
		b:Hide()
		fly.buttons[k] = b
	end
	return #fly.buttons
end

-- a flyout's cooldowns on the tray's buttons
local function FlyCooldowns()
	local api = rawget(_G, "C_Spell")
	for _, b in ipairs(fly.buttons) do
		local cd, done = b.cooldown, false
		if b.spell and b:IsShown() and api and api.GetSpellCooldownDuration and cd.SetCooldownFromDurationObject then
			local ok, d = pcall(api.GetSpellCooldownDuration, b.spell)
			done = ok and d ~= nil and pcall(cd.SetCooldownFromDurationObject, cd, d, true)
		end
		if not done then
			cd:Clear()
		end
	end
end

-- the tray opened by the slot `n` on flyout `id` (FLY_OPEN, in a fight too): its spells drawn, the arrow open
function fly.Opened(id, n)
	fly.open = Num(n)
	local list = fly.lists[Num(id) or 0] or {}
	local api = rawget(_G, "C_Spell")
	for k, b in ipairs(fly.buttons) do
		local e = list[k]
		b.spell, b.name = e and e.spell, e and e.name
		if e then
			local ok, tex = pcall(api and api.GetSpellTexture or error, e.show)
			b.icon:SetTexture(ok and tex or nil)
		end
	end
	FlyCooldowns()
	for i = 1, L.PER_SPREAD do
		Arrow(P.slots[i])
	end
	MelloUI:PlayUISound("check_on")
end

--------------------------------------------------------------------------------
-- the banner: the title, the options' cogwheel and its tray (the book's painted checkboxes in it), the search
--------------------------------------------------------------------------------

-- (2.1.116; the Professions page's filter came: the cogwheel and its tray made one of the book's, shared through
-- Page.Shared.Tray -- CLAUDE.md rule 5) a cogwheel and the gear flyout's tray it opens, a row each: the book's
-- painted checkbox and its label, or a plain line that does something (kind "do"), the lit band under the pointer.
--   spec = { cog = { x, y }                 the cogwheel's middle (picture px)
--            at() -> x0, y0, x1[, cols]     the tray's left, top and right (picture px), its columns (1 by default)
--            rows() -> { row, ... }         row = { label, kind = "check" | "do", ticked, dim (faded: its click
--                                           does nothing), tip (the tooltip's line: red while dim), click(row) ->
--                                           false when nothing was done (no sound) } }
--   -> T = { cog, frame, Draw(), Open(on), First() (the pad's first row), PadPress(c), PadStep(), PadFocus(c) }
-- Escape and a press anywhere else shut it (MelloUI's one keyboard frame lent while it is open, never in a fight);
-- the pad's B shuts it first (Book.Pad.Steps). Made with its page (the rows as many as the most asked).

-- a row's place, its top at y: the box at its column's left, the label after it to the column's right, the lit band
-- across the column
local function PlaceRow(b, x, x1, y)
	Book.Rect(b, x + L.ROW_X, y, x1 - L.ROW_X, y + L.BOX)
	local bx = x + L.ROW_X
	local a = L.BOX_ART
	Book.Rect(b.box, bx + a[1], y + a[2], bx + a[1] + a[3], y + a[2] + a[4])
	local cx, cy = bx + L.BOX / 2, y + L.BOX / 2
	Book.Rect(b.tick, cx - 14, cy - 13.5, cx + 14, cy + 11.5)
	Book.Rect(b.label, bx + L.LABEL_GAP, y, x1 - L.ROW_X, y + L.BOX)
	Book.Rect(b.band, x + L.ROW_BAND, y - (L.ROW_H - L.BOX) / 2, x1 - L.ROW_BAND, y + L.BOX + (L.ROW_H - L.BOX) / 2)
	b.width = x1 - L.ROW_X - bx - L.LABEL_GAP
end

local function TrayRow_OnEnter(self)
	self.band:Show()
	local r = self.row
	if r and r.tip then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(r.label or "")
		Book.TipLine(r.tip, r.dim and "RED_FONT_COLOR" or "NORMAL_FONT_COLOR")
		GameTooltip:Show()
	end
end

local function TrayRow_OnLeave(self)
	self.band:Hide()
	GameTooltip_Hide()
end

local function TrayRow_OnClick(self)
	local r, T = self.row, self.tray
	if not r or r.dim then
		return
	end
	local was = r.ticked
	if r.click(r) == false then
		return
	end
	if r.kind == "do" then
		MelloUI:PlayUISound("click")
	else
		MelloUI:PlayUISound(was and "check_off" or "check_on")
		-- (the game's menu closes after a pick with the Gamepad UI, stays open with the mouse)
		if GamepadUI() then
			T.frame:Hide()
		end
	end
	if T.frame:IsShown() then
		T.Draw()
	end
end

local function MakeRow(T)
	local tray = T.frame
	local b = CreateFrame("Button", nil, tray)
	b:SetFrameLevel(tray:GetFrameLevel() + 2)
	b.band = Book.Piece(b, "band", "BACKGROUND")
	b.band:SetAlpha(L.BAND_A)
	b.band:Hide()
	b.box = Texture(b, "ARTWORK", 1)
	Art(b.box, "box")
	b.tick = MelloUI.Book.Tree.Atlas(b, "tick", "ARTWORK", 2)
	b.label = W.Text(b, "GameFontHighlight")
	Book.Light(b.label, "plate")
	b.label:SetJustifyH("LEFT")
	b.label:SetJustifyV("MIDDLE")
	b.label:SetWordWrap(false)
	b.tray = T
	Perf.SetScript(b, "OnClick", TrayRow_OnClick)
	Perf.SetScript(b, "OnEnter", TrayRow_OnEnter)
	Perf.SetScript(b, "OnLeave", TrayRow_OnLeave)
	return b
end

local function NewTray(holder, spec)
	local T = { buttons = {} }
	local tray, cog

	-- the cogwheel: at rest, lit under the pointer and while its tray is open, pressed while held
	local function CogLook()
		Art(cog.face, cog.held and "cog_down" or (cog.over or tray:IsShown()) and "cog_lit" or "cog")
	end

	-- the tray sized to its rows, a row each down its columns
	function T.Draw()
		local list = spec.rows()
		local x0, y0, x1, cols = spec.at()
		cols = max(1, cols or 1)
		local per = max(1, math.ceil(#list / cols))
		local cw = (x1 - x0) / cols
		Book.Rect(tray, x0, y0, x1, y0 + 2 * L.TRAY_PAD + (per - 1) * L.ROW_H + L.BOX)
		for i = #T.buttons + 1, #list do
			T.buttons[i] = MakeRow(T)
		end
		for i, b in ipairs(T.buttons) do
			local r = list[i]
			b:SetShown(r ~= nil)
			b.row = r
			if r then
				local col, k = floor((i - 1) / per), (i - 1) % per
				PlaceRow(b, x0 + col * cw, x0 + (col + 1) * cw, y0 + L.TRAY_PAD + k * L.ROW_H)
				b.label:SetText(r.label)
				Book.Fit(b.label, U(b.width))
				local check = r.kind ~= "do"
				b.box:SetShown(check)
				b.tick:SetShown(check and r.ticked and true or false)
				local a = r.dim and L.DIM_A or 1
				b.box:SetAlpha(a)
				b.tick:SetAlpha(a)
				b.label:SetAlpha(a)
			end
		end
	end

	-- Escape while the tray is open: the tray shut, the key kept from the game (the book stays)
	local function Key(key)
		if key == "ESCAPE" and tray:IsShown() then
			tray:Hide()
			MelloUI:PlayUISound("menu_close")
			return true
		end
		return false
	end

	local function Tray_OnShow(self)
		pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
		if MelloUI.LendKeyboard then
			MelloUI:LendKeyboard(Key, { polite = true })
		end
		CogLook()
		if Book.Pad and Book.Pad.Steps then
			Book.Pad.Steps(true)   -- (the pad's B shuts the tray now)
		end
	end

	local function Tray_OnHide(self)
		pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN")
		if MelloUI.TakeBackKeyboard then
			MelloUI:TakeBackKeyboard(Key)
		end
		for _, b in ipairs(T.buttons) do
			b.band:Hide()
		end
		CogLook()
		if Book.Pad and Book.Pad.Steps then
			Book.Pad.Steps(false, cog)   -- (the pad: B the book's again, the focus back on the cog)
		end
	end

	-- a press anywhere but the tray and the cog shuts it (the cog's own click toggles it)
	local function Tray_OnEvent(self, event)
		if event == "GLOBAL_MOUSE_DOWN" and not (self:IsMouseOver() or cog:IsMouseOver()) then
			self:Hide()
		end
	end

	function T.Open(on)
		if on then
			T.Draw()
		end
		tray:SetShown(on)
		MelloUI:PlayUISound(on and "menu_open" or "menu_close")
	end

	local function Cog_OnClick()
		T.Open(not tray:IsShown())
	end

	local function Cog_OnEnter(self)
		self.over = true
		CogLook()
		if self.tipTitle then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.tipTitle)
			GameTooltip:Show()
		end
	end

	local function Cog_OnLeave(self)
		self.over = nil
		CogLook()
		GameTooltip_Hide()
	end

	local function Cog_OnMouseDown(self)
		self.held = true
		CogLook()
	end

	local function Cog_OnMouseUp(self)
		self.held = nil
		CogLook()
	end

	-- (the gear flyout's tray, over the page's own parts: the dialog strata, as the spell flyout's; shut with the
	-- page, as the book closes or turns away)
	tray = CreateFrame("Frame", nil, holder)
	tray:SetFrameStrata("DIALOG")
	tray:EnableMouse(true)
	tray:Hide()
	Book.Flyout.Nine(tray, L.FLY_K)
	Perf.SetScript(tray, "OnShow", Tray_OnShow)
	Perf.SetScript(tray, "OnHide", Tray_OnHide)
	Perf.SetScript(tray, "OnEvent", Tray_OnEvent)
	cog = CreateFrame("Button", nil, holder)
	cog:SetFrameLevel(holder:GetFrameLevel() + 20)
	local x, y, r, h = spec.cog[1], spec.cog[2], L.COG_R, L.COG_CELL / 2
	Book.Rect(cog, x - r, y - r, x + r, y + r)
	cog.face = Texture(cog, "ARTWORK")
	Book.Rect(cog.face, x - h, y - h, x + h, y + h)
	Art(cog.face, "cog")
	cog.tipTitle = spec.tip
	Perf.SetScript(cog, "OnClick", Cog_OnClick)
	Perf.SetScript(cog, "OnEnter", Cog_OnEnter)
	Perf.SetScript(cog, "OnLeave", Cog_OnLeave)
	Perf.SetScript(cog, "OnMouseDown", Cog_OnMouseDown)
	Perf.SetScript(cog, "OnMouseUp", Cog_OnMouseUp)
	T.frame, T.cog = tray, cog

	-- the pad (BookPad.lua asks the page, the page its tray): A on the cog opens it, the focus on its first row (the
	-- game's settings menu with a pad); B shuts it first; the focus off it (onto anything but the cog) shuts it
	function T.First()
		local b = T.buttons[1]
		return b and b:IsVisible() and b or nil
	end

	function T.PadPress(c)
		if c ~= cog then
			return false
		end
		Cog_OnClick()
		local g = PadCore()
		if tray:IsShown() and g and g.Refocus then
			g.Refocus(T.First)
		end
		return true
	end

	local function Shut()
		tray:Hide()
		MelloUI:PlayUISound("menu_close")
	end

	function T.PadStep()
		return tray:IsShown() and Shut or nil
	end

	function T.PadFocus(c)
		if tray:IsShown() and c ~= cog and not (c and c:GetParent() == tray) then
			tray:Hide()
		end
	end

	return T
end

-- the Spellbook's options: the game's own, each a CVar (Use Flyouts' tick its CVar turned round); faded while
-- searching, its tooltip then says why
local function Ticked(opt)
	local on = CVarOn(opt.cvar)
	if opt.invert then
		return not on
	end
	return on
end

local function Option_Click(r)
	if InCombatLockdown() then
		MelloUI:Announce(Tr("After the fight"))
		return false
	end
	local opt = r.opt
	local value = not r.ticked
	if opt.invert then
		value = not value
	end
	pcall(SetCVar, opt.cvar, value and "1" or "0")
	Page.Update()
end

local optionRows = {}
local function OptionRows()
	local list = D.Options()
	for i, opt in ipairs(list) do
		local r = optionRows[i] or {}
		optionRows[i] = r
		r.opt, r.label, r.kind, r.click = opt, opt.label, "check", Option_Click
		r.ticked = Ticked(opt)
		r.dim = searching ~= nil
		r.tip = searching and opt.off or nil
	end
	for i = #list + 1, #optionRows do
		optionRows[i] = nil
	end
	return optionRows
end

local function TrayAt()
	return L.TRAY[1], L.TRAY[2], L.TRAY[3], 1
end

Page.Shared.Tray = NewTray   -- (the Professions page's filter)

-- the search: the typed text runs the game's full search as it changes (its preview list comes later), its results on
-- the right page; empty, the picked line back; in a fight it waits for the fight's end
local function SearchNow()
	local text = Txt(P.search:GetText()) or ""
	text = text:match("^%s*(.-)%s*$")
	local want = text ~= "" and text or nil
	if want == searching then
		return
	end
	if InCombatLockdown() then
		P.searchLater = true
		return
	end
	searching = want
	wanted.rpage = 1
	Page.Update()
end

-- (the field itself the book's, shared with the Talents page: Book.SearchBox)
local function MakeSearch(holder)
	return Book.SearchBox(holder, L.SEARCH, G("SPELLBOOK_SEARCH_INSTRUCTIONS", "Search"), SearchNow)
end

-- a ribbon pressed while searching (the driver's "ribbon", or the pet book key): the search cleared, the right page on
-- that line (c its ribbon, or "pet")
function Page.Unsearch(c)
	if InCombatLockdown() then
		MelloUI:Announce(Tr("After the fight"))
		return
	end
	searching = nil
	P.search:SetText("")
	P.search:ClearFocus()
	Book.TurnView(Page)   -- (2.1.116: the leaf turns forward to the line, else the plain click)
	Page.Update(nil, c)
end

--------------------------------------------------------------------------------
-- the pad (BookPad.lua asks; docs/plans/book-gamepad.md, stage 4; the game's PlayerSpellsFrame SetUpSpellBookGamepad,
-- each button as the game's): every spell a stop (its slot's body; A is its secure cover's click: a cast, or a flyout's
-- tray opened, walked over the book as a list, B shuts it); X binds a learned spell to the controller's bars (Own
-- Bars' question, the game's Bind to Action Bar, never its edit frame: called from here it would run tainted); Y on a
-- pet's spell that may autocast: More, its Auto-cast; LB / RB the right page's lines (the search cleared first, as the
-- game's; the ribbons no stops); the D-pad off the left page's left edge or the right page's right edge turns that
-- page (the game's spellbook turns at its edges; the arrows, stops, the other ways); the cog (A: its tray, the focus in
-- it, B or the focus leaving shuts it) and the search (A types, X clears it) stops
--------------------------------------------------------------------------------

-- a slot's body made the pad's stop for its spell (shown with a spell): its look and tooltip on the pad's focus as
-- under the pointer
local function PadSlot(slot)
	local s = slot.body
	bodies[s] = slot
	Perf.SetScript(s, "OnEnter", function()
		Page.SlotEnter(slot)
	end)
	Perf.SetScript(s, "OnLeave", function()
		SlotLeave(slot)
	end)
	s:EnableMouse(false)   -- (the pointer's is the secure cover over it)
	local g = PadCore()
	if g and g.Focusable then
		g.Focusable(s)
	end
end

-- learned and not passive (the game's IsSpellButtonButtonContextUsable)
local function Usable(it)
	return it ~= nil and not it.future and not it.offSpec and not it.passive
end

-- usable, and not a flyout of passives only (its IsSpellButtonButtonContextBindable)
local function Bindable(it)
	if not Usable(it) then
		return false
	end
	if it.kind ~= Kind("Flyout") then
		return true
	end
	local api = rawget(_G, "C_Spell")
	for _, e in ipairs(D.FlyoutSpells(it.action)) do
		local ok, passive = pcall(api and api.IsSpellPassive or error, e.show)
		if not (ok and passive == true) then
			return true
		end
	end
	return false
end

-- A's button on a spell: its secure cover (its click casts, or opens a flyout's tray; nil: none laid)
function Page.PadTarget(c)
	local slot = bodies[c]
	local cover = slot and Book.CoverOf and Book.CoverOf(slot)
	return cover and cover:GetName() or nil
end

-- the first stop: the left page's first spell (the game's cursor on the first entry), else the right page's
local function SideFirst(side)
	return function()
		local slot = P.slots[side == 1 and 1 or L.PER_PAGE + 1]
		local s = slot and slot.body
		return s and s:IsVisible() and s or nil
	end
end
local FIRST = { SideFirst(1), SideFirst(2) }

function Page.PadFirst()
	return FIRST[1]() or FIRST[2]()
end

-- LB / RB: the right page's lines (the ribbons no stops; fewer than two: none, the one a stop); the search cleared
-- first, as the game's; the focus then on the right page's first spell
local shoulders
function Page.PadShoulders()
	if not P.built then
		return nil
	end
	if not shoulders then
		shoulders = { vertical = true, skip = {}, focus = FIRST[2] }
		function shoulders.step(step)
			local at = LineIndex()
			if not at or InCombatLockdown() then
				return false
			end
			local to = at + step
			if searching then
				Page.Unsearch(D.lines[to] and to or at)
				return true
			end
			if not D.lines[to] then
				return false
			end
			Page.Turn("chapter", to)
			return true
		end
	end
	local first, last
	for _, r in ipairs(P.ribbons) do
		shoulders.skip[r] = true
		if r:IsShown() then
			first = first or r
			last = r
		end
	end
	if first == last then
		return nil
	end
	shoulders.first, shoulders.last = first, last
	return shoulders
end

-- the D-pad off the left page's left edge or the right page's right edge: that page turned, the focus on its first
-- spell; at its end nothing moves (the focus stays)
function Page.PadEdge(c, dir)
	local slot = bodies[c]
	if not slot or InCombatLockdown() then
		return false
	end
	local side = slot.body.index > L.PER_PAGE and 2 or 1
	local step = (side == 1 and dir == "LEFT" and -1) or (side == 2 and dir == "RIGHT" and 1) or nil
	if not step then
		return false
	end
	local n = side == 1 and #D.left.pages or #RightPages()
	local to = (side == 1 and wanted.lpage or wanted.rpage) + step
	if to >= 1 and to <= n then
		Page.Turn("step", step, side)
		local g = PadCore()
		if g and g.Refocus then
			g.Refocus(FIRST[side])
		end
	end
	return true
end

-- A on the cog: its tray, the focus on its first option (the game's settings menu with a pad); B shuts the open tray
-- first; the focus off it shuts it (the shared tray's own: NewTray)
function Page.PadPress(c)
	return P.optionsTray ~= nil and P.optionsTray.PadPress(c)
end

function Page.PadStep()
	return P.optionsTray and P.optionsTray.PadStep() or nil
end

function Page.PadFocus(c)
	if P.optionsTray then
		P.optionsTray.PadFocus(c)
	end
end

-- Y on a pet's spell that may autocast: its Auto-cast turned (the cover's right click's macro, a secure choice: the
-- game's own toggle is no plain code's)
local function More(slot)
	local it = slot.item
	local _, _, _, t2, m2 = D.Entry(it)
	if t2 ~= "macro" or not m2 then
		return
	end
	local _, on = SB("GetSpellBookItemAutoCast", it.slot, it.bank)
	local link = SB("GetSpellBookItemLink", it.slot, it.bank)
	MelloUI:Confirm({ text = Txt(link) or Txt(it.name) or "", choices = {
		{ label = G("CONTEXT_ACTION_LABEL_AUTO_CAST", "Auto-cast") .. " (" .. (on == true and Tr("On") or Tr("Off")) .. ")",
			secure = { type = "macro", macrotext = m2 } },
	} })
end
Page.More = More   -- (the tests)

-- X on a spell: the controller's bars' question (Own Bars), the spell as the game's bind picks it up
local function Bind(it)
	local bars = MelloUI.OwnBars and MelloUI.OwnBars.Pad
	if not (bars and bars.BindSpell) then
		return
	end
	local link = SB("GetSpellBookItemLink", it.slot, it.bank)
	bars.BindSpell({ name = Txt(link) or Txt(it.name), spell = it.spell, slot = it.slot, bank = it.bank,
		flyout = it.kind == Kind("Flyout") and it.action or nil, pet = it.bank == Bank("Pet") })
end

-- the pad's buttons on the focused control (BookPad.lua): A's words (false: A does nothing there), X and Y
function Page.PadKeys(c)
	local slot = bodies[c]
	if slot then
		local it, keys = slot.item, {}
		if Usable(it) and Page.PadTarget(c) then
			keys.A = it.kind == Kind("Flyout") and G("CONTEXT_ACTION_LABEL_OPEN", "Open")
				or G("CONTEXT_ACTION_LABEL_CAST", "Cast")
		else
			keys.A = false
		end
		local bars = MelloUI.OwnBars and MelloUI.OwnBars.Pad
		if bars and bars.BindSpell and Bindable(it) then
			keys.X = { G("CONTEXT_ACTION_LABEL_BIND_TO_GAMEPAD_ACTION_BAR", "Bind to Action Bar"), function()
				Bind(it)
			end }
		end
		if Usable(it) and it.bank == Bank("Pet") and SB("GetSpellBookItemAutoCast", it.slot, it.bank) == true then
			keys.Y = { G("ACTION_LABEL_MORE", "More"), function()
				More(slot)
			end }
		end
		return keys
	end
	if P.search and c == P.search then
		local keys = { A = G("SEARCH", "Search") }
		if (Txt(c:GetText()) or "") ~= "" then
			keys.X = { G("NARRATION_OBJECT_CLEAR_BUTTON", "Clear"), function()
				Page.Unsearch(nil)
			end }
		end
		return keys
	end
	return nil
end

--------------------------------------------------------------------------------
-- the page made (out of a fight: its own first show, or Book.Prepare as a fight starts)
--------------------------------------------------------------------------------

local function MakeArrow(holder, i)
	local r = L.ARROWS[i]
	local b = CreateFrame("Button", nil, holder)
	Book.Rect(b, r[1], r[2], r[3], r[4])
	b:SetFrameLevel(holder:GetFrameLevel() + 20)
	b.prev = i % 2 == 1
	b.step = b.prev and -1 or 1
	b.side = i <= 2 and 1 or 2
	b.face = Texture(b, "ARTWORK")
	b.face:SetAllPoints()
	b:SetScript("OnEnter", function(self)
		self.over = true
		Arrow_Look(self)
	end)
	b:SetScript("OnLeave", function(self)
		self.over, self.held = nil, nil
		Arrow_Look(self)
	end)
	b:SetScript("OnMouseDown", function(self)
		self.held = true
		Arrow_Look(self)
	end)
	b:SetScript("OnMouseUp", function(self)
		self.held = nil
		Arrow_Look(self)
	end)
	b:SetScript("OnEnable", Arrow_Look)
	b:SetScript("OnDisable", Arrow_Look)
	b:SetScript("OnClick", function(self)
		Page.Turn("step", self.step, self.side)
	end)
	Arrow_Look(b)
	return b
end

-- a turn asked by plain code (the arrows and ribbons with no secure cover yet, the wheel over the parchment): through
-- the driver out of a fight, so its buttons follow; in a fight only the secure covers turn (side: the page, 1 the left)
function Page.Turn(how, n, side)
	if InCombatLockdown() or not driver then
		return
	end
	pcall(driver.Execute, driver, ("self:RunAttribute(\"turn\", %q, %s, %s)"):format(how, Q(n), Q(side or 2)))
end

-- the wheel over the parchment: the page under the pointer turned (left of the spine's middle: the left page)
local function Holder_OnMouseWheel(self, delta)
	local x = GetCursorPosition()
	local scale, left = Num(self:GetEffectiveScale()), Num(Book.frame:GetLeft())
	local side = 2
	if scale and left and scale > 0 then
		side = (x / scale - left) / U(1) < L.SPINE and 1 or 2
	end
	Page.Turn("step", delta > 0 and -1 or 1, side)
end

-- a secure cover's look follows the pointer on the plain part under it
local function Hover(part)
	return function(s)
		s:HookScript("OnEnter", function()
			if part.LockHighlight then
				part:LockHighlight()
			end
			if part:GetScript("OnEnter") then
				part:GetScript("OnEnter")(part)
			end
		end)
		s:HookScript("OnLeave", function()
			if part:GetScript("OnLeave") then
				part:GetScript("OnLeave")(part)
			end
		end)
		for _, script in ipairs({ "OnMouseDown", "OnMouseUp" }) do
			s:HookScript(script, function()
				if part:GetScript(script) then
					part:GetScript(script)(part)
				end
			end)
		end
	end
end

local function TurnCover(part, snippet, attrs)
	local look = Hover(part)
	Book.Secure(part, function(s)
		s:RegisterForClicks("LeftButtonUp")
		s:SetFrameRef("driver", Page.Driver())
		for k, v in pairs(attrs) do
			s:SetAttribute(k, v)
		end
		s:SetAttribute("_onclick", snippet)
		Wheel(s)
		look(s)
	end, { fight = true, page = "spellbook", template = "SecureHandlerClickTemplate" })
end

local function Ribbon_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.tipTitle or "")
	GameTooltip:Show()
end

function Page.Build(holder)
	Page.Driver()
	P.holder = holder
	holder:EnableMouseWheel(true)
	holder:SetScript("OnMouseWheel", Holder_OnMouseWheel)
	for i = 1, L.PER_SPREAD do
		local s = MakeSlot(holder, i)
		P.slots[i] = s
		PadSlot(s)
		Book.Secure(s, SlotSetup(i), { fight = true, page = "spellbook" })
	end
	P.plates, P.numbers, P.carved, P.carvings = {}, {}, {}, {}
	for side = 1, 2 do
		local r = L.NAMES[side]
		local t = Book.Text(holder, L.NAME_FONT, "engraved")
		Book.Rect(t, r[1], r[2], r[3], r[4])
		t:SetJustifyH("CENTER")
		t:SetJustifyV("MIDDLE")
		t:SetWordWrap(false)
		P.plates[side] = t
		P.carvings[side] = Book.Carving(holder, L.CARVINGS, t)
		P.carved[side] = P.carvings[side].art
		local n = Book.Text(holder, "GameFontNormal", "ink")
		Book.Ink(n, "faded")
		n:SetPoint("CENTER", Book.frame, "TOPLEFT", U(L.NUMBERS[side]), -U(L.FOOT_Y))
		P.numbers[side] = n
	end
	P.arrows = {}
	for i = 1, #L.ARROWS do
		local a = MakeArrow(holder, i)
		P.arrows[i] = a
		TurnCover(a, [[ self:GetFrameRef("driver"):RunAttribute("turn", "step", self:GetAttribute("step"),
			self:GetAttribute("melloside")) ]], { step = a.step, melloside = a.side })
	end
	for i = 1, #L.RIB_TOPS do
		local r = MakeRibbon(holder, i)
		r:SetScript("OnClick", function()
			if searching then
				Page.Unsearch(i)
			else
				Page.Turn("chapter", i)
			end
		end)
		r:SetScript("OnEnter", Ribbon_OnEnter)
		r:SetScript("OnLeave", GameTooltip_Hide)
		P.ribbons[i] = r
		TurnCover(r, [[ self:GetFrameRef("driver"):RunAttribute("ribbon", self:GetAttribute("chapter")) ]],
			{ chapter = i, melloside = 2 })
	end
	-- (the shared tray; its rows the parts' options, as before)
	P.optionsTray = NewTray(holder, { cog = L.COG, at = TrayAt, rows = OptionRows })
	P.options, P.tray, P.cog = P.optionsTray.buttons, P.optionsTray.frame, P.optionsTray.cog
	P.title = Book.Text(holder, "GameFontNormalLarge", "title")
	Book.Rect(P.title, L.TITLE[1], L.TITLE[2], L.TITLE[3], L.TITLE[4])
	P.title:SetJustifyH("CENTER")
	P.title:SetJustifyV("MIDDLE")
	P.title:SetText(G("SPELLBOOK", "Spellbook"))
	Book.Fit(P.title, U(L.TITLE[3] - L.TITLE[1]))
	P.search = MakeSearch(holder)
	P.built = true
	Page.Update()
end

--------------------------------------------------------------------------------
-- the page's life: read and pushed out of a fight (on its show and the game's events); in a fight only drawn (what
-- the driver holds stays) and read again as it ends
--------------------------------------------------------------------------------

-- the book read again and handed to the driver; the pages kept (or the right page on the line `c`: its ribbon, or
-- "pet")
function Page.Update(_, c)
	if not P.built then
		return
	end
	if InCombatLockdown() then
		P.later = true
		DrawPages()
		return
	end
	P.later = nil
	local key = c == "pet" and "pet" or (c and D.lines[c] and D.lines[c].key)
	if not D.Read() then
		-- (a search with no results: cleared, as the game's)
		searching = nil
		P.search:SetText("")
		D.Read()
	end
	if key then
		wanted.line, wanted.rpage = key, 1
	end
	wanted.lpage = min(max(1, wanted.lpage or 1), #D.left.pages)
	wanted.rpage = min(max(1, wanted.rpage or 1), max(1, #RightPages()))
	if not Push() then
		DrawPages()
	end
	P.optionsTray.Draw()
end

Page.EVENTS = { "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "SPELL_UPDATE_COOLDOWN", "PET_BAR_UPDATE",
	"ACTIONBAR_SLOT_CHANGED", "UPDATE_SHAPESHIFT_FORM", "CURSOR_CHANGED", "PLAYER_SPECIALIZATION_CHANGED",
	"SPELL_TEXT_UPDATE", "PLAYER_REGEN_ENABLED", "CVAR_UPDATE", "UPDATE_BINDINGS" }
local CVARS = { spellBookHidePassives = true, ShowAllSpellRanks = true, spellBookHideFlyouts = true }

function Page.Wants(event, arg)
	if event == "SPELL_UPDATE_COOLDOWN" then
		return "cooldown"
	elseif event == "CURSOR_CHANGED" then
		return "cursor"
	elseif event == "ACTIONBAR_SLOT_CHANGED" or event == "UPDATE_SHAPESHIFT_FORM" or event == "SPELL_TEXT_UPDATE"
		or event == "PET_BAR_UPDATE" then
		return "draw", event == "PET_BAR_UPDATE" and "list" or nil
	elseif event == "PLAYER_SPECIALIZATION_CHANGED" then
		if arg and arg ~= "player" then
			return nil
		end
		return "list", "first"
	elseif event == "PLAYER_REGEN_ENABLED" then
		return (P.later or P.searchLater) and "list" or nil
	elseif event == "CVAR_UPDATE" then
		return CVARS[Txt(arg) or ""] and "list" or nil
	elseif event == "UPDATE_BINDINGS" then
		return "mods"
	end
	return "list"
end

function Page.Refresh(what)
	if not P.built then
		return
	end
	local all = what == "all"
	if all or what.mods then
		if not InCombatLockdown() then
			for _, b in pairs(covers) do
				Modifiers(b)
			end
			for _, b in ipairs(fly.buttons) do
				Modifiers(b)
			end
		end
	end
	if all or what.list then
		if P.searchLater and not InCombatLockdown() then
			P.searchLater = nil
			local text = Txt(P.search:GetText()) or ""
			searching = text ~= "" and text or nil
		end
		if what ~= "all" and what.first then
			wanted.lpage, wanted.rpage = 1, 1
		end
		Page.Update()
		return
	end
	if what.draw then
		DrawPages()
		return
	end
	if what.cursor then
		P.dragging = nil
		for i = 1, L.PER_SPREAD do
			Ring(P.slots[i])
		end
		return
	end
	if what.cooldown then
		for i = 1, L.PER_SPREAD do
			local slot = P.slots[i]
			if slot.item then
				Cooldown(slot, slot.item)
			end
		end
		if fly.tray and fly.tray:IsVisible() then
			FlyCooldowns()
		end
	end
end

function Page.OnShow()
	Page.Refresh("all")
	P.laid = true
end

function Page.OnHide()
	P.over = nil
	if P.search then
		P.search:ClearFocus()
	end
end
