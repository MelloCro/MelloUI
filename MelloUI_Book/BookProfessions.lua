--------------------------------------------------------------------------------
-- MelloUI Book - the Professions window
--
-- (2.1.116; docs/plans/book-professions.md, its parity list docs/plans/book-professions-parity.md) The user,
-- 2026-12-05: "Continue onto Professions, fitting to the theme, fully functional like the default one, but unique look
-- fitting in our theme"; the sketch picked: "C (workbench)". The book's fourth bookmark is its own window: two painted
-- spreads (professions_overview.tga: the Spellbook spread with the Professions bookmark lit; professions.tga: the same
-- with the Statistics page's left page and its list groove; Workspace/BuildData/output/book_professions_sketch/
-- prof_art.py), live text and the book's own pieces (the Spellbook's slot frame, ring, ribbons and options tray; the
-- Reputation page's bars and fold list; the gear flyout's plate; the stand-in seal and pips of professions_marks.tga).
--
--   The Overview (needs no trade skill): the left page the two primary professions, the right page Cooking, Fishing and
--     First Aid (Camelot's order: GetProfessions); each its icon in the slot frame, its name, its rank's title, the
--     rank bar (with a modifier, the trial cap), its spells (a click casts: secure covers, the Spellbook's way; the open
--     profession's own spell only turns to its recipes), the Unlearn seal on a primary (asked first with
--     MelloUI:Confirm, never the game's popup: CLAUDE.md rule 1).
--   A profession's recipes (its trade skill open): the game keeps a trade skill's recipes only while its window shows,
--     so its window stays open under the book, veiled (alpha 0, scale 0.001, laid again when the game re-lays it); in
--     the Gamepad UI the book's cover hides it instead (BookPad.lua). The left page: the profession's name, rank and bar,
--     the filter cog (the Spellbook's options tray, shared: Page.Shared.Tray), the recipe list (Book.Tree: the game's
--     categories in its order, favourites on top, a difficulty pip and "[N]" on each recipe; a click picks, Shift links,
--     the watch modifier tracks, a right click favours). The right page, the workbench: the picked recipe's product
--     ringed in the middle, its requirements, description and cooldown, its reagents in slots with "have/need" on a
--     plate under each, "You can make N", Track, the count, Create All and Create on the bench's plates.
--   The ribbons: Overview, then one a profession with a crafting window (the game's side tabs, in its order); a
--     profession's ribbon casts it (secure), the open one only turns to it. A rogue's Poisons: its own, green, under
--     the book's lower edge (2.1.118, the user's idea).
--   The banner: the title, the search (the game's: a name, or "N", "N-M", "~N" an item level range).
--   Closing the book on the recipes (or turning away) closes the trade skill; the trade skill closed by the game
--     (walked away, another window took the room) closes the book there, not on the Overview.
--   With a pad (BookPad.lua asks): every spell, recipe, reagent and control a stop; LB / RB the Overview and the open
--     profession; A casts or picks, X creates, Y favours.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Txt = Safe.Text
local Book = MelloUI.Book
local W = MelloUI.Widgets
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Professions)")
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "professions", art = "professions_overview", window = "professions", ownTitle = true }
Book.Pages = Book.Pages or {}
Book.Pages.professions = Page

local floor, max, min = math.floor, math.max, math.min
local U = function(px)
	return Book.U(px)
end

-- the game's text by its global, else the English
local function G(global, english)
	local v = rawget(_G, global)
	return type(v) == "string" and v ~= "" and v or Tr(english)
end

-- a call into one of the game's API tables (nil when it is missing or errs)
local function Api(space, name, ...)
	local t = rawget(_G, space)
	local fn = type(t) == "table" and t[name]
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then
		return a, b, c, d
	end
	return nil
end

local function TS(name, ...)
	return Api("C_TradeSkillUI", name, ...)
end

-- an icon worth drawing (a file id above 0 or a path), else nil
local function Icon(v)
	if type(v) == "string" then
		return v ~= "" and v or nil
	end
	v = Num(v)
	return v and v > 0 and v or nil
end

-- an item's icon by its id: the item table's (GetItemIconByID), else GetItemInfoInstant's fifth value
local function ItemIcon(id)
	id = Num(id)
	if not id then
		return nil
	end
	local icon = Icon(Api("C_Item", "GetItemIconByID", id))
	if icon then
		return icon
	end
	local t = rawget(_G, "C_Item")
	local fn = type(t) == "table" and t.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant")
	if type(fn) == "function" then
		local ok, _, _, _, _, tex = pcall(fn, id)
		return ok and Icon(tex) or nil
	end
	return nil
end

-- a spell's icon by its id (C_Spell.GetSpellTexture, else GetSpellTexture)
local function SpellIcon(id)
	id = Num(id)
	if not id then
		return nil
	end
	local icon = Icon(Api("C_Spell", "GetSpellTexture", id))
	if icon then
		return icon
	end
	local fn = rawget(_G, "GetSpellTexture")
	if type(fn) == "function" then
		local ok, tex = pcall(fn, id)
		return ok and Icon(tex) or nil
	end
	return nil
end

local function EnumOf(kind, name, fallback)
	local e = rawget(_G, "Enum")
	local t = type(e) == "table" and e[kind]
	local v = type(t) == "table" and t[name]
	if v == nil then
		return fallback
	end
	return v
end

local BANK = EnumOf("SpellBookSpellBank", "Player", 0)

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background; the sketch's places,
-- prof_sketch.py layout C)
--------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local FLY = MEDIA .. "flyout.tga"
local MARKS = MEDIA .. "professions_marks.tga"
local BENCH_ART = MEDIA .. "professions_bench.tga"
local POISON_ART = MEDIA .. "poison_ribbon.tga"   -- (ChatGPT's, Tools/make_book_poison.py: at rest, lit; 128 x 132 of 256)
local POISONS, POISON_SPELL = 40, 2842   -- (its skill line; the spell that opens it, learned at 20)
local L = {
	TITLE = { 610, 152, 860, 204 },
	-- (2.1.118; the user, 2026-12-09, their mark on the book's lower edge: "maybe add a ribbon on the bottom size, and
	-- in green") Poisons' ribbon, hanging from under the lower rail: its click, its picture (a cell of POISON_ART, the
	-- lit one's glow in it), its icon's frame, its name's middle and width
	POISON = { 1118, 942, 1242, 1070 }, POISON_CELL = { 1116, 940, 1244, 1072 },
	POISON_FRAME = { 1149, 950, 1211, 1006 }, POISON_NAME = { 1180, 1024, 96 },
	SEARCH = { 920, 157, 1250, 201 },
	NAME_L = { 200, 266, 564, 308 }, NAME_R = { 826, 266, 1190, 308 },   -- the pages' names (their middles 382, 1008)
	-- the Overview: a primary at full slot size, a secondary at the Spellbook's; the text right of it, its bar, its
	-- spells under it (a row of two, a second row for more)
	PRIMARY = { { 140, 350 }, { 140, 610 } }, SECONDARY = { 780, 345, 175 },
	BIG = { 87, 78 }, SMALL = { 70, 62 }, GAP = 18, BAR_BIG = 330, BAR_SMALL = 300, BAR_H = 26,
	BAR_WELL = { 11, 6, 10, 18 },                -- the bar's well: from its left, top, from its right, bottom
	SPELL = 44, SPELL_PITCH = 200, SPELL_DY = 26, SPELL_ROW = 56, SEAL = 26,
	-- the recipes: the head row (the rank's title, the bar, the cog), the list under it in the left page's panel
	HEAD_Y = 318, RANK_X = 140, RANK_BAR = { 262, 560 }, COG = { 594, 330 },
	LIST = { x = 136, y = 366, w = 474, rows = 16, groove = { 635, 255, 647, 873 } },
	PIP = { 18, 8, 34, 24 }, INK_X = 40,         -- a recipe row's pip (px in the row), its name after it
	TRAY = { 120, 356, 620 }, TRAY_ROWS = 9, TRAY_COL = 375,
	-- the workbench
	MID = 1008, PRODUCT = { 957, 322, 1059, 412 }, INFO = { 788, 1228 }, INFO_Y = 422, INFO_END = 498,
	RULES = { 504, 760 }, RULE_X = { 800, 1216 },
	REAGENT_Y = 528, REAGENT_PITCH = 112, REAGENT = { 80, 72 }, PLATE = { 76, 28 }, REAGENT_NAME = 104,
	REAGENT_SMALL = 0.75, REAGENT_ROWS = { 512, 624 }, REAGENT_PER_ROW = 4,
	MAKE_Y = 738,
	TRACK = { 786, 778 }, TRACK_BOX = 30, TRACK_END = 1000,
	COUNT = { 780, 826 },                        -- minus, the plate (its number), plus
	BENCH = { 904, 812, 1252, 876 }, CREATE_ALL = { 915, 822, 1070, 864 }, CREATE = { 1085, 822, 1240, 864 },
	DIM_A = 0.47,
}
Page.L = L   -- (the tests)

-- the gear flyout's dark plate; the stand-in marks (prof_art.py prints them); the bench strip's cut
local FLY_SIZE = 512
local PLATE = { 182, 98, 345, 142 }
local MARK_W, MARK_H = 256, 64
local MARK = { seal = { 2, 2, 54, 54 }, optimal = { 66.5, 6.5, 93.5, 33.5 }, medium = { 98.5, 6.5, 125.5, 33.5 },
	easy = { 130.5, 6.5, 157.5, 33.5 }, trivial = { 162.5, 6.5, 189.5, 33.5 } }
local BENCH_W, BENCH_H = 512, 64

local OVERVIEW_ICON = "Interface\\Icons\\INV_SideTab_Professions_c60"
local MISSING_ICON = "Interface\\Icons\\INV_Scroll_04"

--------------------------------------------------------------------------------
-- the data: the game's reads and its rules (Camelot's ProfessionsFrame and book page, Blizzard_Professions'
-- crafting page, recipe list and schematic)
--------------------------------------------------------------------------------

local D = { profs = {}, ribbons = {}, folds = {}, picked = {}, count = 1 }
Page.D = D   -- (the tests, the dumps)
local C = { rows = {}, roots = {}, bench = { reagents = {} } }
Page.C = C

-- the trade skill open now: its profession (the child's, else the base's: Professions.GetProfessionInfo), or nil
local function OpenInfo()
	local info = TS("GetChildProfessionInfo")
	if not (type(info) == "table" and (Num(info.professionID) or 0) ~= 0) then
		info = TS("GetBaseProfessionInfo")
	end
	if type(info) == "table" and (Num(info.professionID) or 0) ~= 0 then
		return info
	end
	return nil
end

local function CraftOpen()
	return OpenInfo() ~= nil
end
Page.CraftOpen = CraftOpen

-- the open profession's skill line (Professions.GetEffectiveSkillLineID)
local function OpenLine()
	local info = OpenInfo()
	return info and (Num(info.parentProfessionID) or Num(info.professionID)) or nil
end

local function Spell(index)
	local api = rawget(_G, "C_SpellBook")
	local ok, info = pcall(api and api.GetSpellBookItemInfo or error, index, BANK)
	return ok and type(info) == "table" and info or nil
end

-- the rank bar's numbers: the trade skill's own when it has them, else GetProfessionInfo's (Camelot's UpdateRankBar)
local function Ranks(skillLine, rank, maxRank, mod)
	local info = TS("GetProfessionInfoBySkillLineID", skillLine)
	if type(info) == "table" then
		local lvl, top = Num(info.skillLevel) or 0, Num(info.maxSkillLevel) or 0
		if not (lvl == 0 and top == 0) then
			return lvl, top, Num(info.skillModifier) or 0
		end
	end
	return Num(rank) or 0, Num(maxRank) or 0, Num(mod) or 0
end

-- the trial's profession cap (the bar's text red, CAP_REACHED_TRIAL in its tooltip)
local function TrialCapped(rank)
	local limited = rawget(_G, "GameLimitedMode_IsActive")
	local ok, on = pcall(limited or error)
	if not (ok and on) then
		return false
	end
	local data = rawget(_G, "GetRestrictedAccountData")
	local ok2, _, _, cap = pcall(data or error)
	cap = ok2 and Num(cap) or 0
	return cap > 0 and rank >= cap
end

local function Profession(index, slot)
	local p = { slot = slot }
	if not index then
		return p
	end
	local ok, name, icon, rank, maxRank, numSpells, offset, skillLine, mod = pcall(GetProfessionInfo, index)
	if not ok then
		return p
	end
	p.known, p.index = true, index
	p.name, p.icon, p.skillLine = Txt(name) or "", icon, Num(skillLine)
	p.rank, p.max, p.mod = Ranks(p.skillLine, rank, maxRank, mod)
	p.capped = TrialCapped(p.rank)
	p.spells = {}
	offset, numSpells = Num(offset) or 0, Num(numSpells) or 0
	for i = 1, numSpells do
		local info = Spell(offset + i)
		if info then
			p.spells[#p.spells + 1] = { slot = offset + i, bank = BANK, spell = Num(info.spellID), name = Txt(info.name),
				sub = Txt(info.subName), icon = Icon(info.iconID) or SpellIcon(info.spellID), passive = info.isPassive == true, skillLine = p.skillLine }
		end
	end
	local first = p.spells[1]
	p.title = first and first.sub or ""
	p.icon = Icon(p.icon) or (first and first.icon)
	p.crafts = first and first.spell and TS("CanTradeSkillShowCraftingUI", first.spell) == true or false
	return p
end

-- the Overview's five (prof1, prof2, Cooking, Fishing, First Aid: the book page's order) and the ribbons (Overview,
-- then each with a crafting window in GetProfessions' order: Camelot's RefreshRightTabs). It hands out two more (a
-- rogue's Poisons): ribbons alone, the book page has no place for them, as the game's has not. Poisons' the last one,
-- drawn under the book (2.1.118: the five others fill the side's six places)
local function ReadOverview()
	local ok, prof1, prof2, faid, fish, cook, sec4, sec5 = pcall(GetProfessions)
	if not ok then
		prof1, prof2, faid, fish, cook, sec4, sec5 = nil, nil, nil, nil, nil, nil, nil
	end
	local list = { Profession(prof1, 1), Profession(prof2, 2), Profession(cook, 3), Profession(fish, 4),
		Profession(faid, 5), Profession(sec4, 6), Profession(sec5, 7) }
	D.profs = list
	wipe(D.ribbons)
	D.poison = nil
	D.ribbons[1] = { overview = true }
	local line = OpenLine()
	for _, p in ipairs({ list[1], list[2], list[5], list[4], list[3], list[6], list[7] }) do
		if p.known and p.crafts then
			local rb = { prof = p, spell = p.spells[1].spell, open = line ~= nil and p.skillLine == line }
			if p.skillLine == POISONS then
				D.poison = rb
			else
				D.ribbons[#D.ribbons + 1] = rb
			end
		end
	end
	-- (the game's list without it, a rogue who knows the spell: the ribbon from the spell)
	if not D.poison then
		local known = rawget(_G, "IsPlayerSpell")
		local okK, yes = pcall(known or error, POISON_SPELL)
		if okK and yes == true then
			D.poison = { prof = { known = true, crafts = true, skillLine = POISONS, icon = SpellIcon(POISON_SPELL),
				name = Txt(Api("C_Spell", "GetSpellName", POISON_SPELL)) or Tr("Poisons") },
				spell = POISON_SPELL, open = line == POISONS }
		end
	end
	D.side = #D.ribbons
	D.ribbons[#D.ribbons + 1] = D.poison
	D.line = line
end
Page.ReadOverview = ReadOverview

-- the recipes' order (the game's SortRootData / SortCategoryData)
local function NameLess(a, b)
	local cmp = rawget(_G, "strcmputf8i")
	if cmp then
		local ok, r = pcall(cmp, a or "", b or "")
		if ok and type(r) == "number" then
			return r < 0
		end
	end
	return (a or ""):lower() < (b or ""):lower()
end

local function CatLess(a, b)
	if a.group ~= b.group then
		return a.group < b.group
	end
	local x, y = Num(a.info.uiOrder) or 0, Num(b.info.uiOrder) or 0
	if x ~= y then
		return x < y
	end
	return NameLess(a.info.name, b.info.name)
end

local function RecipeLess(a, b)
	local x, y = Num(a.difficulty) or 0, Num(b.difficulty) or 0
	if x ~= y then
		return x < y
	end
	x, y = Num(a.maxTrivialLevel) or 0, Num(b.maxTrivialLevel) or 0
	if x ~= y then
		return x > y
	end
	x, y = Num(a.itemLevel) or 0, Num(b.itemLevel) or 0
	if x ~= y then
		return x > y
	end
	return NameLess(a.name, b.name)
end

-- a recipe's first rank and its highest learned one (Professions.GetFirstRecipe / GetHighestLearnedRecipe)
local function First(info)
	local guard = 0
	while type(info) == "table" and info.previousRecipeID and guard < 20 do
		local prev = TS("GetRecipeInfo", info.previousRecipeID)
		if type(prev) ~= "table" then
			break
		end
		info, guard = prev, guard + 1
	end
	return info
end

local function Highest(info)
	local best, guard = nil, 0
	while type(info) == "table" and guard < 20 do
		if not info.learned then
			break
		end
		best = info
		info = info.nextRecipeID and TS("GetRecipeInfo", info.nextRecipeID) or nil
		guard = guard + 1
	end
	return best
end

local GROUP_FAV, GROUP_LEARNED, GROUP_UNLEARNED = 1, 2, 4

-- the list as the game builds it (Professions.GenerateCraftingDataProvider): the filtered recipes of this skill line
-- (every one while searching), favourites in their own category first (not while searching), learned and unlearned
-- each under their categories; not searching, a category without recipes of its own left out (its sub-categories at
-- the top instead)
local function ReadTree()
	wipe(C.roots)
	local info = OpenInfo()
	if not info then
		return
	end
	local searching = D.search ~= nil
	local npc = TS("IsNPCCrafting") == true
	local profID = Num(info.professionID)
	local recipes, favs, seen = {}, {}, {}
	for _, id in ipairs(TS("GetFilteredRecipeIDs") or {}) do
		local r = First(TS("GetRecipeInfo", id))
		if type(r) == "table" and r.recipeID then
			if searching or npc or TS("IsRecipeInSkillLine", id, profID) then
				recipes[r.recipeID] = r
			end
			if not searching and r.favorite and not seen[r.recipeID] then
				seen[r.recipeID] = true
				favs[#favs + 1] = r
			end
		end
	end
	local maps = { {}, {} }
	local function Cat(map, id, group)
		local c = map[id]
		if not c then
			local ci = TS("GetCategoryInfo", id)
			if type(ci) ~= "table" then
				return nil
			end
			c = { info = ci, id = id, group = group, kids = {} }
			map[id] = c
			if ci.parentCategoryID then
				Cat(map, ci.parentCategoryID, group)
			end
		end
		return c
	end
	for _, r in pairs(recipes) do
		local learned = r.learned and true or false
		local c = Cat(maps[learned and 1 or 2], r.categoryID, learned and GROUP_LEARNED or GROUP_UNLEARNED)
		if c then
			c.recipes = c.recipes or {}
			c.recipes[#c.recipes + 1] = r
		end
	end
	if not searching or npc then
		for _, map in ipairs(maps) do
			for id, c in pairs(map) do
				if not c.recipes then
					map[id] = nil
				end
			end
		end
	end
	for _, map in ipairs(maps) do
		for _, c in pairs(map) do
			local parent = c.info.parentCategoryID and map[c.info.parentCategoryID]
			local into = parent and parent.kids or C.roots
			into[#into + 1] = c
		end
	end
	if #favs > 0 then
		C.roots[#C.roots + 1] = { info = { name = G("PROFESSIONS_CATEGORY_FAVORITE", "Favorites"), uiOrder = 0 }, id = -1,
			group = GROUP_FAV, kids = {}, recipes = favs, fav = true }
	end
	local function SortAll(list)
		table.sort(list, CatLess)
		for _, c in ipairs(list) do
			SortAll(c.kids)
			if c.recipes then
				table.sort(c.recipes, RecipeLess)
			end
		end
	end
	SortAll(C.roots)
	C.prof = info
	C.profID = profID
	C.empty = next(recipes) == nil
end

-- the game's difficulty pips (canSkillUp: optimal, medium, easy; a recipe that teaches nothing more: trivial)
local DIFF = {}
local function Difficulty(r)
	if not DIFF.ready then
		DIFF.ready = true
		DIFF[EnumOf("TradeskillRelativeDifficulty", "Optimal", 0)] = "optimal"
		DIFF[EnumOf("TradeskillRelativeDifficulty", "Medium", 1)] = "medium"
		DIFF[EnumOf("TradeskillRelativeDifficulty", "Easy", 2)] = "easy"
		DIFF[EnumOf("TradeskillRelativeDifficulty", "Trivial", 3)] = "trivial"
	end
	if not r.canSkillUp then
		return "trivial"
	end
	return DIFF[Num(r.relativeDifficulty) or -1] or "trivial"
end
Page.Difficulty = Difficulty

-- the lock after a disabled recipe's name
local function LockMark()
	local fn = rawget(_G, "CreateAtlasMarkup")
	local ok, s = pcall(fn or error, "Talents-lock-c60", 10, 14)
	return ok and type(s) == "string" and s or ""
end

-- the rows for the book's fold list (Book.Tree): a category a plate that folds (its folds kept per profession), its
-- sub-categories and recipes under it
local function Flatten()
	wipe(C.rows)
	local folds = D.folds[C.profID or 0] or {}
	D.folds[C.profID or 0] = folds
	local craftable = rawget(_G, "C_TradeSkillUI") and C_TradeSkillUI.GetCraftableCount
	local guild = TS("IsTradeSkillGuild") == true
	local function Recipe(r, depth)
		local shown = Highest(r) or r
		local name = Txt(shown.name) or ""
		local n = 0
		if craftable then
			local ok, v = pcall(craftable, shown.recipeID)
			n = ok and Num(v) or 0
		end
		if n > 0 then
			name = ("%s [%d]"):format(name, n)
		end
		if r.disabled then
			name = name .. " " .. LockMark()
		end
		C.rows[#C.rows + 1] = { kind = "recipe", depth = min(depth, 3), index = r.recipeID, name = name, pick = true,
			inkX = L.INK_X, inkEnd = L.LIST.w - 8, recipe = r, shown = shown,
			pip = not (guild or r.disabled) and Difficulty(r) or nil, ups = Num(r.numSkillUps) or 0 }
	end
	local function Emit(c, depth)
		local d = min(depth, 3)
		local collapsed = folds[c.id] and true or false
		C.rows[#C.rows + 1] = { kind = d == 1 and "group" or "sub", depth = d, index = "c" .. c.group .. ":" .. c.id,
			name = Txt(c.info.name) or "", folds = true, collapsed = collapsed, cat = c }
		if collapsed then
			return
		end
		for _, k in ipairs(c.kids) do
			Emit(k, depth + 1)
		end
		for _, r in ipairs(c.recipes or {}) do
			Recipe(r, depth + 1)
		end
	end
	for _, c in ipairs(C.roots) do
		Emit(c, 1)
	end
end
Page.Flatten = Flatten

-- the picked recipe: kept per profession, else the game's own pick (its window's, which follows the tracker's
-- OpenRecipe and its last pick), else the list's first
local function GamePick()
	local game = rawget(_G, "ProfessionsFrame")
	local form = game and game.CraftingPage and game.CraftingPage.SchematicForm
	if not (form and form.GetRecipeInfo) then
		return nil
	end
	local ok, info = pcall(form.GetRecipeInfo, form)
	return ok and type(info) == "table" and info.recipeID or nil
end

local function InList(id)
	for _, d in ipairs(C.rows) do
		if d.kind == "recipe" and (d.index == id or d.shown.recipeID == id) then
			return d.index
		end
	end
	return nil
end

local function SettlePick()
	local want
	if D.adopt then
		D.adopt = nil
		want = InList(GamePick())
	end
	want = want or InList(D.picked[C.profID or 0])
	if not want then
		for _, d in ipairs(C.rows) do
			if d.kind == "recipe" and not d.recipe.isRecraft then
				want = d.index
				break
			end
		end
	end
	-- (a recipe folded away stays picked, as the game's)
	C.pick = want or D.picked[C.profID or 0]
	if C.pick then
		D.picked[C.profID or 0] = C.pick
	end
end

-- a reagent's count in your bags and bank (ProfessionsUtil.GetReagentQuantityInPossession)
local function Have(reagent)
	if reagent.itemID then
		local util = rawget(_G, "ItemUtil")
		if util and util.GetCraftingReagentCount then
			local ok, n = pcall(util.GetCraftingReagentCount, reagent.itemID, false)
			if ok then
				return Num(n) or 0
			end
		end
		return Num(Api("C_Item", "GetItemCount", reagent.itemID, true, false, true)) or 0
	elseif reagent.currencyID then
		local info = Api("C_CurrencyInfo", "GetCurrencyInfo", reagent.currencyID)
		return type(info) == "table" and Num(info.quantity) or 0
	end
	return 0
end

local function ReagentLook(reagent)
	if reagent.itemID then
		return Txt(Api("C_Item", "GetItemNameByID", reagent.itemID)), ItemIcon(reagent.itemID)
	elseif reagent.currencyID then
		local info = Api("C_CurrencyInfo", "GetCurrencyInfo", reagent.currencyID)
		if type(info) == "table" then
			return Txt(info.name), Icon(info.iconFileID)
		end
	end
	return nil, nil
end

local REASON = { cooldown = "PROFESSIONS_RECIPE_COOLDOWN", reagents = "PROFESSIONS_INSUFFICIENT_REAGENTS",
	requirement = "PROFESSIONS_MISSING_REQUIREMENT" }
local REASON_EN = { cooldown = "Recipe is on cooldown.", reagents = "Missing reagents.",
	requirement = "Missing requirement." }

-- Create Several (Modules/Tweaks.lua's M.Craft, the same switch and the same count as in the game's window) while it is
-- on, else nil
local function Several()
	local tweaks = MelloUI.GetModule and MelloUI:GetModule("Tweaks")
	local craft = tweaks and tweaks.Craft
	return craft and craft.On and craft.On() and craft or nil
end

-- the workbench's recipe: its product, reagents, texts, and Create's rules (ProfessionsCraftingPageMixin:
-- ValidateControls / ValidateCraftRequirements)
local function ReadBench()
	local B = C.bench
	wipe(B.reagents)
	B.id = nil
	local d
	for _, row in ipairs(C.rows) do
		if row.kind == "recipe" and row.index == C.pick then
			d = row
			break
		end
	end
	local first = d and d.recipe or (C.pick and TS("GetRecipeInfo", C.pick))
	if type(first) ~= "table" then
		return
	end
	local r = Highest(first) or first
	B.info, B.id, B.name = r, r.recipeID, Txt(r.name) or ""
	local s = TS("GetRecipeSchematic", r.recipeID, false)
	s = type(s) == "table" and s or {}
	-- the product as the game's crafting form draws it (GetRecipeOutputItemData: its icon and link; Forever leaves
	-- the schematic's icon empty), then the schematic's, the recipe's, the item's, the recipe spell's
	local out = TS("GetRecipeOutputItemData", r.recipeID, {}, nil, nil)
	out = type(out) == "table" and out or {}
	B.output = Num(s.outputItemID) or Num(out.itemID)
	B.link = Txt(out.hyperlink)
	B.icon = Icon(out.icon) or Icon(s.icon) or Icon(r.icon) or ItemIcon(B.output) or SpellIcon(r.recipeID)
		or MISSING_ICON
	B.qmin, B.qmax = Num(s.quantityMin) or 1, Num(s.quantityMax) or 1
	B.enchant = s.recipeType ~= nil and s.recipeType == EnumOf("TradeskillRecipeType", "Enchant", -1)
	local basic = EnumOf("CraftingReagentType", "Basic", 1)
	local most = math.huge
	for _, slot in ipairs(s.reagentSlotSchematics or {}) do
		local reagent = slot.reagents and slot.reagents[1]
		if reagent and slot.reagentType == basic then
			local need = Num(slot.quantityRequired) or 1
			local have = Have(reagent)
			local name, icon = ReagentLook(reagent)
			B.reagents[#B.reagents + 1] = { reagent = reagent, need = need, have = have, name = name, icon = icon,
				slot = Num(slot.slotIndex) or #B.reagents + 1, dataSlot = Num(slot.dataSlotIndex) }
			if slot.required ~= false and need > 0 then
				most = min(most, floor(have / need))
			end
		end
	end
	if most == math.huge then
		local craftable = rawget(_G, "C_TradeSkillUI") and C_TradeSkillUI.GetCraftableCount
		local ok, v = pcall(craftable or error, r.recipeID)
		most = ok and Num(v) or 0
	end
	-- (2.1.119, a player: "cannot create poisons ... i have the legacy point Reagent Economy") a recipe that costs no
	-- reagents, by the game's own word (the live build's hasNoReagentCost): nothing to count, its Create on all the
	-- same, its Create All and its Track off; Create Several's count and its own Create on Create All's plate
	local free = TS("HasNoReagentCost", r.recipeID) == true
	B.free = free
	B.max = free and 1 or max(0, most)
	B.several = free and not B.enchant and Several() or nil
	-- the texts: what it needs (a tool, a place: red while not met), its description, its cooldown or charges, a
	-- disabled one's reason, where the next rank is learned
	local reqs, unmet = {}, false
	for _, q in ipairs(TS("GetRecipeRequirements", r.recipeID) or {}) do
		local name = Txt(q.name)
		if name then
			if not q.met then
				unmet = true
				local red = rawget(_G, "RED_FONT_COLOR")
				name = red and red.WrapTextInColorCode and red:WrapTextInColorCode(name) or name
			end
			reqs[#reqs + 1] = name
		end
	end
	B.req = #reqs > 0 and (G("REQUIRES_LABEL", "Requires:") .. " " .. table.concat(reqs, ", ")) or nil
	B.desc = Txt(TS("GetRecipeDescription", r.recipeID, {}, nil))
	local cd, day, charges, maxCharges = TS("GetRecipeCooldown", r.recipeID)
	cd, charges, maxCharges = Num(cd), Num(charges) or 0, Num(maxCharges) or 0
	B.onCooldown = cd ~= nil and charges <= 0
	B.cool = nil
	if maxCharges > 0 then
		B.cool = ("%s %d/%d"):format(G("CHARGES", "Charges:"):gsub(":?%s*$", ":"), charges, maxCharges)
	end
	if cd and cd > 0 then
		local left = day and G("COOLDOWN_EXPIRES_AT_MIDNIGHT", "Cooldown expires at midnight")
		if not left then
			local fmt = rawget(_G, "SecondsToTime")
			local ok, s2 = pcall(fmt or error, cd)
			left = G("COOLDOWN_REMAINING", "Cooldown remaining:") .. " " .. (ok and Txt(s2) or "")
		end
		B.cool = B.cool and (B.cool .. "  " .. left) or left
	end
	B.disabled = r.disabled and Txt(r.disabledReason) or nil
	B.nextSource = nil
	local nextInfo = r.nextRecipeID and TS("GetRecipeInfo", r.nextRecipeID)
	if type(nextInfo) == "table" and not nextInfo.learned then
		B.nextSource = Txt(TS("GetRecipeSourceText", r.nextRecipeID))
	end
	-- Create: a learned recipe of your own list (not a linked or guild view), not a gathering or dummy one
	local own = not (TS("IsTradeSkillGuild") or TS("IsTradeSkillGuildMember") or TS("IsTradeSkillLinked"))
	local npc = TS("IsNPCCrafting") == true
	B.show = r.learned and (own or npc) and not r.isRecraft and not r.isDummyRecipe and not r.isGatheringRecipe or false
	B.canMulti = r.canCreateMultiple and not B.enchant and not free or false
	local verb = B.enchant and G("CREATE_PROFESSION_ENCHANT", "Enchant")
		or Txt(r.abilityVerb) or Txt(r.alternateVerb) or G("CREATE_PROFESSION", "Create")
	B.label = verb
	local allFmt = G("PROFESSIONS_CREATE_ALL_FORMAT", "%s [%d]")
	B.allLabel = allFmt:format(Txt(r.abilityAllVerb) or G("PROFESSIONS_CREATE_ALL", "Create All"), B.max)
	-- off, and why (the play time limits first, as the game)
	B.why, B.enabled = nil, true
	local partial, none = rawget(_G, "PartialPlayTime"), rawget(_G, "NoPlayTime")
	local okP, isPartial = pcall(partial or error)
	local okN, isNone = pcall(none or error)
	if (okP and isPartial) or (okN and isNone) then
		B.enabled = false
		B.why = G(okP and isPartial and "PLAYTIME_TIRED_ABILITY" or "PLAYTIME_UNHEALTHY_ABILITY", "You are too tired.")
		B.why = B.why:gsub("%%d", "?")
	elseif not r.craftable or r.disabled then
		B.enabled = false
	elseif B.onCooldown then
		B.enabled, B.why = false, G(REASON.cooldown, REASON_EN.cooldown)
	elseif unmet then
		B.enabled, B.why = false, G(REASON.requirement, REASON_EN.requirement)
	elseif B.max <= 0 then
		B.enabled, B.why = false, G(REASON.reagents, REASON_EN.reagents)
	end
	B.tracked = TS("IsRecipeTracked", r.recipeID, false) == true
	B.canTrack = own and not r.isSalvageRecipe and not r.isDummyRecipe and not r.isGatheringRecipe and not r.isRecraft
		and TS("IsRuneforging") ~= true and not free
	B.favourite = first.favorite and true or false
end
Page.ReadBench = ReadBench

-- the count as the game keeps it: the repeats left (+1) when the box is set again (a pick, the bags changing), 1 .. the
-- most you can make; 0 while you can make none
local function ResetCount()
	local B = C.bench
	if B.several then
		D.count = B.several.count
		return
	end
	local left = Num(TS("GetRemainingRecasts")) or 0
	D.count = (B.max or 0) > 0 and max(1, min(left + 1, B.max)) or 0
end

local function ClampCount()
	local B = C.bench
	if B.several then
		D.count = B.several.count
	elseif (B.max or 0) <= 0 then
		D.count = 0
	else
		D.count = max(1, min(D.count or 1, B.max))
	end
end

--------------------------------------------------------------------------------
-- the parts
--------------------------------------------------------------------------------

local P = { entries = {}, spells = {}, ribbons = {}, reagents = {}, covers = {} }
Page.parts = P

local function Texture(parent, layer, sub)
	return parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
end

local function Fly(t, r)
	t:SetTexture(FLY)
	t:SetTexCoord(r[1] / FLY_SIZE, r[3] / FLY_SIZE, r[2] / FLY_SIZE, r[4] / FLY_SIZE)
end

local function Mark(t, name)
	local r = MARK[name]
	t:SetTexture(MARKS)
	t:SetTexCoord(r[1] / MARK_W, r[3] / MARK_W, r[2] / MARK_H, r[4] / MARK_H)
end

-- the Spellbook's shared pieces: the slot frame round an icon, the gold ring, its ribbons, its options tray, its
-- spell buttons' modified clicks
local function Spells()
	return Book.Pages.spellbook and Book.Pages.spellbook.Shared
end

-- a text's line: ink on the parchment, fitted
local function Line(parent, font, role, justify)
	local fs = Book.Text(parent, font, role or "ink")
	fs:SetJustifyH(justify or "LEFT")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

-- a rank bar (the Reputation page's bar laid by its two ends to `w`, its gold fill, its text); its hit area tells the
-- trial cap
local function MakeBar(parent)
	local Tree = Book.Tree
	local b = { left = Tree.Atlas(parent, "bar", "ARTWORK", 0), right = Tree.Atlas(parent, "bar", "ARTWORK", 0),
		fill = Tree.Atlas(parent, "fill", "ARTWORK", 1) }
	b.text = Book.Text(parent, "GameFontHighlightSmall", "plate")
	b.text:SetJustifyH("CENTER")
	b.text:SetJustifyV("MIDDLE")
	b.text:SetWordWrap(false)
	b.hit = CreateFrame("Frame", nil, parent)
	b.hit:SetScript("OnEnter", function(self)
		if self.tip then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.tip)
			GameTooltip:Show()
		end
	end)
	b.hit:SetScript("OnLeave", GameTooltip_Hide)
	return b
end

local function DrawBar(b, x, y, w, rank, top, mod, capped)
	local Tree = Book.Tree
	local shown = top > 0
	for _, part in ipairs({ b.left, b.right, b.text }) do
		part:SetShown(shown)
	end
	b.hit:SetShown(shown)
	if not shown then
		b.fill:Hide()
		return
	end
	Tree.Ends(b.left, b.right, "bar", x, y, w)
	local well = L.BAR_WELL
	Tree.Fill(b.fill, x + well[1], y + well[2], x + w - well[3], y + well[4], min(1, rank / top),
		rawget(_G, "NORMAL_FONT_COLOR"))
	Book.Rect(b.text, x + well[1], y, x + w - well[3], y + L.BAR_H)
	if mod > 0 then
		b.text:SetText(G("TRADESKILL_RANK_WITH_MODIFIER", "%d (+%d) / %d"):format(rank, mod, top))
	else
		b.text:SetText(G("TRADESKILL_RANK", "%d / %d"):format(rank, top))
	end
	if capped then
		local red = rawget(_G, "RED_FONT_COLOR")
		b.text:SetTextColor(Book.Tree.RGB(red))
	else
		Book.Light(b.text, "plate")
	end
	Book.Rect(b.hit, x, y, x + w, y + L.BAR_H)
	b.hit:EnableMouse(capped and true or false)
	b.hit.tip = capped and G("CAP_REACHED_TRIAL", "Trial accounts are capped.") or nil
end

--------------------------------------------------------------------------------
-- the Overview: a profession's entry, its spells (plain buttons under their secure covers)
--------------------------------------------------------------------------------

local SpellTip, SpellLeave

local function MakeSpell(holder)
	local s = CreateFrame("Button", nil, holder)
	s:SetFrameLevel(holder:GetFrameLevel() + 6)
	s:RegisterForDrag("LeftButton")
	s.icon = Texture(s, "ARTWORK", 1)
	s.cooldown = CreateFrame("Cooldown", nil, s, "CooldownFrameTemplate")
	s.cooldown:SetDrawEdge(false)
	s.cooldown:SetHideCountdownNumbers(true)
	local rim = CreateFrame("Frame", nil, s)
	rim:SetAllPoints(s)
	rim:SetFrameLevel(s.cooldown:GetFrameLevel() + 1)
	s.frame = Texture(rim, "ARTWORK", 1)
	s.light = Texture(rim, "OVERLAY", 1)
	W.SquareLight(s.light)
	s.light:Hide()
	s.name = Line(holder, "GameFontNormal")
	s.sub = Line(holder, "GameFontNormalSmall")
	Book.Ink(s.sub, "faded")
	s:SetScript("OnEnter", function(self)
		SpellTip(self, self)
	end)
	s:SetScript("OnLeave", function(self)
		SpellLeave(self)
	end)
	s:SetScript("OnClick", function(self)
		Page.SpellClick(self)
	end)
	s:SetScript("OnDragStart", function(self)
		local S = Spells()
		if self.item and S and S.PickUp then
			S.PickUp(self.item)
		end
	end)
	P.spells[#P.spells + 1] = s
	return s
end

local function MakeEntry(holder, i)
	local e = { index = i, primary = i <= 2, spells = {} }
	e.icon = Texture(holder, "ARTWORK", 1)
	e.frame = Texture(holder, "ARTWORK", 2)
	e.name = Line(holder, e.primary and "GameFontNormalLarge" or "GameFontNormal")
	e.title = Line(holder, "GameFontNormalSmall")
	Book.Ink(e.title, "faded")
	e.bar = MakeBar(holder)
	e.missing = Line(holder, e.primary and "GameFontNormalLarge" or "GameFontNormal")
	e.missingText = Book.Text(holder, "GameFontNormalSmall", "ink")
	Book.Ink(e.missingText, "faded")
	e.missingText:SetJustifyH("LEFT")
	e.missingText:SetJustifyV("TOP")
	if e.primary then
		e.seal = CreateFrame("Button", nil, holder)
		e.seal:SetFrameLevel(holder:GetFrameLevel() + 6)
		e.seal.face = Texture(e.seal, "ARTWORK")
		e.seal.face:SetAllPoints()
		Mark(e.seal.face, "seal")
		e.seal.face:SetAlpha(0.85)
		e.seal.entry = e
		e.seal:SetScript("OnEnter", function(self)
			self.face:SetAlpha(1)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(G("UNLEARN_SKILL_TOOLTIP", "Unlearn"))
			GameTooltip:Show()
		end)
		e.seal:SetScript("OnLeave", function(self)
			self.face:SetAlpha(0.85)
			GameTooltip_Hide()
		end)
		e.seal:SetScript("OnClick", function(self)
			Page.Unlearn(self.entry.prof)
		end)
	end
	-- (the profession's place: a primary on the left page, a secondary on the right)
	if e.primary then
		e.x, e.y = L.PRIMARY[i][1], L.PRIMARY[i][2]
	else
		e.x, e.y = L.SECONDARY[1], L.SECONDARY[2] + (i - 3) * L.SECONDARY[3]
	end
	e.fw, e.fh = (e.primary and L.BIG or L.SMALL)[1], (e.primary and L.BIG or L.SMALL)[2]
	e.tx = e.x + e.fw + L.GAP
	e.bw = e.primary and L.BAR_BIG or L.BAR_SMALL
	local S = Spells()
	if S then
		S.InFrame(e.frame, e.icon, e.x, e.y, e.x + e.fw, e.y + e.fh)
	end
	Book.Rect(e.name, e.tx, e.y + 4, e.tx + e.bw + 40, e.y + 32)
	Book.Rect(e.title, e.tx, e.y + 33, e.tx + e.bw, e.y + 55)
	Book.Rect(e.missing, e.tx, e.y + 4, e.tx + e.bw + 40, e.y + 32)
	Book.Rect(e.missingText, e.tx, e.y + 36, e.tx + e.bw + 40, e.y + e.fh + 40)
	if e.seal then
		local cx, cy = e.tx + e.bw + 22, e.y + 58 + L.BAR_H / 2
		Book.Rect(e.seal, cx - L.SEAL / 2, cy - L.SEAL / 2, cx + L.SEAL / 2, cy + L.SEAL / 2)
	end
	return e
end

-- a spell's place under its profession: two a row
local function SpellPlace(e, k)
	local col, row = (k - 1) % 2, floor((k - 1) / 2)
	return e.tx + col * L.SPELL_PITCH, e.y + e.fh + L.SPELL_DY + row * L.SPELL_ROW
end

local function SpellCooldown(s)
	local api = rawget(_G, "C_Spell")
	local cd, done = s.cooldown, false
	local it = s.item
	if it and it.spell and api and api.GetSpellCooldownDuration and cd.SetCooldownFromDurationObject then
		local ok, d = pcall(api.GetSpellCooldownDuration, it.spell)
		done = ok and d ~= nil and pcall(cd.SetCooldownFromDurationObject, cd, d, true)
	end
	if not done then
		cd:Clear()
	end
	-- (greyed while its cooldown is not enabled: the game's UpdateButton)
	local book = rawget(_G, "C_SpellBook")
	local ok, info = pcall(book and book.GetSpellBookItemCooldown or error, it and it.slot or 0, BANK)
	local off = ok and type(info) == "table" and not Safe.IsSecret(info.isEnabled) and info.isEnabled == false
	s.icon:SetDesaturated(off and true or false)
end

local function DrawSpell(s, e, k, it)
	s.item = it
	local x, y = SpellPlace(e, k)
	local ip = L.SPELL
	local rw, rh = ip * 70 / 58, ip * 62 / 50
	local x0, y0 = x - (rw - ip) / 2, y - (rh - ip) / 2
	Book.Rect(s, x0, y0, x0 + rw, y0 + rh)
	local S = Spells()
	if S then
		S.InFrame(s.frame, s.icon, x0, y0, x0 + rw, y0 + rh)
	end
	s.cooldown:SetAllPoints(s.icon)
	s.light:SetAllPoints(s.icon)
	s.icon:SetTexture(it.icon)
	Book.Rect(s.name, x0 + rw + 8, y0 + 4, x0 + L.SPELL_PITCH - 6, y0 + rh / 2 + 2)
	Book.Rect(s.sub, x0 + rw + 8, y0 + rh / 2 + 2, x0 + L.SPELL_PITCH - 6, y0 + rh - 4)
	s.name:SetText(it.name or "")
	s.sub:SetText(it.sub or "")
	-- (a passive spell's name in the game's passive colour: here the faded ink)
	Book.Ink(s.name, it.passive and "faded" or "text")
	Book.Fit(s.name, U(L.SPELL_PITCH - rw - 14))
	s:Show()
	s.name:Show()
	s.sub:Show()
	SpellCooldown(s)
end

-- an empty place: its name and where to learn it (Camelot's book page)
local MISSING = { { "PROFESSIONS_FIRST_PROFESSION", "First Profession", "PROFESSIONS_MISSING_PROFESSION",
	"Visit a trainer in any major city to learn a profession." },
	{ "PROFESSIONS_SECOND_PROFESSION", "Second Profession", "PROFESSIONS_MISSING_PROFESSION",
		"Visit a trainer in any major city to learn a profession." },
	{ "PROFESSIONS_COOKING", "Cooking", "PROFESSIONS_COOKING_MISSING", "Visit a Cooking trainer to learn Cooking." },
	{ "PROFESSIONS_FISHING", "Fishing", "PROFESSIONS_FISHING_MISSING", "Visit a Fishing trainer to learn Fishing." },
	{ "PROFESSIONS_FIRST_AID", "First Aid", "PROFESSIONS_FIRST_AID_MISSING",
		"Visit a First Aid trainer to learn First Aid." } }

local function DrawEntry(e, p)
	e.prof = p
	local known = p.known and true or false
	e.icon:SetTexture(known and p.icon or MISSING_ICON)
	e.name:SetShown(known)
	e.title:SetShown(known)
	e.missing:SetShown(not known)
	e.missingText:SetShown(not known)
	if e.seal then
		e.seal:SetShown(known)
	end
	if known then
		e.name:SetText(p.name)
		Book.Fit(e.name, U(e.bw + 40))
		e.title:SetText(p.title or "")
		DrawBar(e.bar, e.tx, e.y + 58, e.bw, p.rank, p.max, p.mod, p.capped)
	else
		DrawBar(e.bar, 0, 0, 0, 0, 0, 0, false)
		local m = MISSING[e.index]
		e.missing:SetText(G(m[1], m[2]))
		e.missingText:SetText(G(m[3], m[4]))
	end
	local list = known and p.spells or {}
	for k, it in ipairs(list) do
		local s = e.spells[k]
		if not s then
			s = MakeSpell(P.holder)
			e.spells[k] = s
		end
		DrawSpell(s, e, k, it)
	end
	for k = #list + 1, #e.spells do
		local s = e.spells[k]
		s.item = nil
		s:Hide()
		s.name:Hide()
		s.sub:Hide()
	end
end

--------------------------------------------------------------------------------
-- the secure covers: a spell's and a profession ribbon's click casts (Book.Secure, the page's own: shown while the book
-- is on it, hidden in a fight); pointed at their spell out of a fight (Arm)
--------------------------------------------------------------------------------

local NONE = "mellonone"

-- out of a fight: each cover's spell, or none where the click only turns to the open profession's recipes
local function ArmCover(b, target)
	if InCombatLockdown() or not b then
		return
	end
	local spell, open
	if target.item then
		local it = target.item
		local line = D.line
		open = line ~= nil and it.skillLine == line and it.spell ~= nil
			and TS("CanTradeSkillShowCraftingUI", it.spell) == true
		spell = not it.passive and it.spell or nil
	elseif target.ribbon then
		open = target.ribbon.open
		spell = target.ribbon.spell
	end
	if spell and not open then
		b:SetAttribute("type", "spell")
		b:SetAttribute("spell", spell)
	else
		b:SetAttribute("type", NONE)
		b:SetAttribute("spell", nil)
	end
end

local function Arm()
	if InCombatLockdown() then
		return
	end
	for _, o in ipairs(P.covers) do
		if o.button then
			ArmCover(o.button, o.target)
		end
	end
end
Page.Arm = Arm

local function Cover_PostClick(self)
	local s = self.target
	local it = s and s.item
	if it and IsModifiedClick("CHATLINK") then
		local S = Spells()
		if S and S.Linked then
			S.Linked(it)
		end
		return
	end
	if it and IsModifiedClick("PICKUPACTION") then
		local S = Spells()
		if S and S.PickUp then
			S.PickUp(it)
		end
		return
	end
	if self:GetAttribute("type") == NONE then
		Page.SpellClick(s)
	end
end

local function Cover_OnDragStart(self)
	local it = self.target and self.target.item
	local S = Spells()
	if it and S and S.PickUp then
		S.PickUp(it)
	end
end

local function Cover_OnEnter(self)
	local s = self.target
	if s.item then
		SpellTip(s, self)
	elseif s.tipTitle then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(s.tipTitle)
		GameTooltip:Show()
	end
end

local function Cover_OnLeave(self)
	SpellLeave(self.target)
end

local function CoverSetup(b, target)
	b.target = target
	b:RegisterForDrag("LeftButton")
	local S = Spells()
	if S and S.Modifiers then
		S.Modifiers(b)
	end
	b:SetScript("PostClick", Cover_PostClick)
	b:SetScript("OnDragStart", Cover_OnDragStart)
	b:SetScript("OnEnter", Cover_OnEnter)
	b:SetScript("OnLeave", Cover_OnLeave)
	ArmCover(b, target)
end

local function Secure(target)
	local o = Book.Secure(target, CoverSetup, { page = "professions" })
	P.covers[#P.covers + 1] = o
	return o
end

function SpellTip(s, owner)
	local it = s.item
	s.light:Show()
	if not it then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if not pcall(GameTooltip.SetSpellBookItem, GameTooltip, it.slot, it.bank) then
		GameTooltip:SetText(it.name or "")
	end
	GameTooltip:Show()
end

function SpellLeave(s)
	if s.light then
		s.light:Hide()
	end
	GameTooltip_Hide()
end

--------------------------------------------------------------------------------
-- the recipes' left page: the head (rank title, bar, cog), the list (Book.Tree), the filter tray
--------------------------------------------------------------------------------

local list   -- (the fold list: Book.Tree.New, made with the page)

local function RecipeTip(row)
	local d = row.data
	if not (d and d.kind == "recipe") then
		return
	end
	local fs = row.ink
	local okCut, cut = pcall(fs.IsTruncated, fs)
	local lines = {}
	if okCut and cut == true then
		lines[#lines + 1] = { Txt(d.shown.name) or "", "HIGHLIGHT_FONT_COLOR" }
	end
	if d.recipe.disabled and Txt(d.recipe.disabledReason) then
		lines[#lines + 1] = { Txt(d.recipe.disabledReason), "RED_FONT_COLOR" }
	end
	if d.pip and d.pip ~= "trivial" and d.ups > 0 then
		local key = d.pip == "optimal" and "PROFESSIONS_SKILL_UP_OPTIMAL" or d.pip == "medium"
			and "PROFESSIONS_SKILL_UP_MEDIUM" or "PROFESSIONS_SKILL_UP_EASY"
		local fmt = G(key, "Chance to gain %d skill points")
		local ok, text = pcall(string.format, fmt, d.ups)
		lines[#lines + 1] = { ok and text or fmt, "NORMAL_FONT_COLOR" }
	end
	if #lines == 0 then
		return
	end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetText(lines[1][1], Book.Tree.RGB(rawget(_G, lines[1][2])))
	for i = 2, #lines do
		Book.TipLine(lines[i][1], lines[i][2])
	end
	GameTooltip:Show()
end

local function Row_Enter(self)
	RecipeTip(self)
end

local function Row_Leave(self)
	if GameTooltip:IsOwned(self) then
		GameTooltip_Hide()
	end
end

-- a recipe row's own parts: its pip and the optimal skill-ups' number before it; both clicks
local function Extras(r)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r.pip = Texture(r.content, "ARTWORK", 3)
	r.ups = Book.Text(r.content, "GameFontNormalSmall", "ink")
	r.ups:SetJustifyH("RIGHT")
	r.ups:SetJustifyV("MIDDLE")
end

local function DrawExtras(r, d)
	local recipe = d.kind == "recipe"
	local pip = recipe and d.pip
	r.pip:SetShown(pip and true or false)
	r.ups:SetShown(recipe and pip == "optimal" and d.ups > 1 or false)
	if not recipe then
		return
	end
	local x = Book.Tree.INDENT[d.depth] or 0
	if pip then
		Mark(r.pip, pip)
		Book.Rect(r.pip, x + L.PIP[1], L.PIP[2], x + L.PIP[3], L.PIP[4], r.content)
	end
	if pip == "optimal" and d.ups > 1 then
		Book.Rect(r.ups, x - 2, 0, x + L.PIP[1] - 1, Book.Tree.ROW_H, r.content)
		r.ups:SetText(d.ups)
	end
	-- (a learned recipe in ink, an unlearned one faded: the game's label colour)
	Book.Ink(r.ink, d.recipe.learned and "text" or "faded")
end

local function Clicked()
	local fn = rawget(_G, "GetMouseButtonClicked")
	local ok, b = pcall(fn or error)
	return ok and b or "LeftButton"
end

local function OwnList()
	return not (TS("IsTradeSkillGuild") or TS("IsTradeSkillGuildMember") or TS("IsTradeSkillLinked") or TS("IsNPCCrafting"))
end

function Page.Favourite(id, on)
	if not OwnList() then
		return
	end
	TS("SetRecipeFavorite", id, on)
	MelloUI:PlayUISound(on and "check_on" or "check_off")
end

function Page.Track(id, on)
	TS("SetRecipeTracked", id, on, false)
	MelloUI:PlayUISound(on and "check_on" or "check_off")
end

local Draw, DrawBench   -- (below)

-- a recipe row clicked (the game's recipe list: Shift links it, the watch modifier tracks it, a right click favours
-- it, a click picks it)
local function Pick(d)
	local r = d.recipe
	local button = Clicked()
	if button == "RightButton" then
		Page.Favourite(r.recipeID, not r.favorite)
		return
	end
	if IsModifiedClick("CHATLINK") then
		local link = TS("GetRecipeLink", d.shown.recipeID)
		local insert = rawget(_G, "ChatEdit_InsertLink")
		if link and insert then
			pcall(insert, link)
		end
		return
	end
	if IsModifiedClick("RECIPEWATCHTOGGLE") then
		local id = d.shown.recipeID
		Page.Track(id, TS("IsRecipeTracked", id, false) ~= true)
		return
	end
	if C.pick ~= d.index then
		C.pick = d.index
		D.picked[C.profID or 0] = d.index
		MelloUI:PlayUISound("click")
		ReadBench()
		ResetCount()
		DrawBench()
	end
end
Page.Pick = function(id)
	for _, d in ipairs(C.rows) do
		if d.index == id and d.kind == "recipe" then
			C.pick = id
			D.picked[C.profID or 0] = id
			ReadBench()
			ResetCount()
			if list then
				list.Draw()
			end
			DrawBench()
			return true
		end
	end
	return false
end

local function Fold(d)
	local folds = D.folds[C.profID or 0] or {}
	D.folds[C.profID or 0] = folds
	folds[d.cat.id] = not d.collapsed or nil
	MelloUI:PlayUISound(d.collapsed and "menu_open" or "menu_close")
	Flatten()
	list.data = C.rows
	list.Draw()
end

-- the filter tray (the game's filter menu: Has skill up, Have materials, Slots, and Reset; the profession's link and
-- the channels it posts to, as the game's link button)
local function SlotCount()
	return Num(TS("GetAllFilterableInventorySlotsCount")) or 0
end

local function Gathering()
	local info = OpenInfo()
	local p = info and Num(info.profession)
	local E = rawget(_G, "Enum") and Enum.Profession
	if not (p and E) then
		return false
	end
	return p == E.Mining or p == E.Herbalism or p == E.Skinning or p == E.Fishing
end

local trayRows = {}
local function Row(i, label, kind, ticked, click, dim, tip)
	local r = trayRows[i] or {}
	trayRows[i] = r
	r.label, r.kind, r.ticked, r.click, r.dim, r.tip = label, kind, ticked, click, dim, tip
	return r
end

local function Mode(m)
	return function()
		D.trayMode = m
	end
end

local function PostTo(slash)
	return function()
		local link = TS("GetTradeSkillListLink")
		local util = rawget(_G, "ChatFrameUtil")
		if not link then
			return false
		end
		if util and util.OpenChat then
			pcall(util.OpenChat, ("%s %s"):format(slash, link), rawget(_G, "DEFAULT_CHAT_FRAME"))
		end
	end
end

local function FilterRows()
	local out = {}
	local n = 0
	local function Add(...)
		n = n + 1
		out[n] = Row(n, ...)
	end
	local mode = D.trayMode or "main"
	if mode == "slots" then
		Add("< " .. G("BACK", "Back"), "do", nil, Mode("main"))
		Add(G("CHECK_ALL", "Check All"), "do", nil, function()
			for i = 1, SlotCount() do
				TS("SetInventorySlotFilter", i, true)
			end
		end)
		Add(G("UNCHECK_ALL", "Uncheck All"), "do", nil, function()
			for i = 1, SlotCount() do
				TS("SetInventorySlotFilter", i, false)
			end
		end)
		for i = 1, SlotCount() do
			local checked = not TS("IsInventorySlotFiltered", i)
			Add(Txt(TS("GetFilterableInventorySlotName", i)) or "?", "check", checked, function()
				TS("SetInventorySlotFilter", i, not (not TS("IsInventorySlotFiltered", i)))
			end)
		end
	elseif mode == "link" then
		Add("< " .. G("BACK", "Back"), "do", nil, Mode("main"))
		Add(G("LINK_TRADESKILL_TOOLTIP", "Link to chat"), "do", nil, function()
			local link = TS("GetTradeSkillListLink")
			local insert = rawget(_G, "ChatEdit_InsertLink")
			if not link then
				return false
			end
			if not (insert and select(2, pcall(insert, link))) then
				PostTo("")()
			end
		end)
		local function Channel(slash, name, on)
			Add(name, "do", nil, PostTo(slash), not on)
		end
		local okG, guild = pcall(IsInGuild)
		local okP, party = pcall(rawget(_G, "GetNumSubgroupMembers") or error)
		local okR, raid = pcall(IsInRaid)
		Channel(G("SLASH_GUILD1", "/g"), G("GUILD", "Guild"), okG and guild)
		Channel(G("SLASH_PARTY1", "/p"), G("PARTY", "Party"), okP and (Num(party) or 0) > 0)
		Channel(G("SLASH_RAID1", "/raid"), G("RAID", "Raid"), okR and raid)
		local ok, a = pcall(function()
			return { rawget(_G, "GetChannelList")() }
		end)
		local channels = ok and a or {}
		local util = rawget(_G, "ChatFrameUtil")
		for k = 1, #channels, 3 do
			local name = Txt(channels[k + 1])
			if util and util.ResolveChannelName then
				local okN, resolved = pcall(util.ResolveChannelName, channels[k + 1])
				name = okN and Txt(resolved) or name
			end
			Channel("/" .. tostring(channels[k]), name or tostring(channels[k]), not channels[k + 2])
		end
	else
		local info = OpenInfo() or {}
		if not TS("IsTradeSkillGuild") and not (TS("IsNPCCrafting") and (Num(info.maxSkillLevel) or 0) == 0) then
			Add(G("TRADESKILL_FILTER_HAS_SKILL_UP", "Has skill up"), "check", TS("GetOnlyShowSkillUpRecipes") == true,
				function()
					TS("SetOnlyShowSkillUpRecipes", not TS("GetOnlyShowSkillUpRecipes"))
				end)
		end
		Add(G("CRAFT_IS_MAKEABLE", "Have Materials"), "check", TS("GetOnlyShowMakeableRecipes") == true, function()
			TS("SetOnlyShowMakeableRecipes", not TS("GetOnlyShowMakeableRecipes"))
		end)
		if not Gathering() then
			Add(G("TRADESKILL_FILTER_SLOTS", "Slots") .. " >", "do", nil, Mode("slots"))
		end
		if TS("CanTradeSkillListLink") and OwnList() then
			Add(G("TRADESKILL_POST", "Link Profession") .. " >", "do", nil, Mode("link"))
		end
		-- (Reset: Professions.SetDefaultFilters' own calls, the skill line left as it is)
		Add(G("RESET", "Reset"), "do", nil, function()
			TS("SetShowLearned", true)
			TS("SetShowUnlearned", false)
			TS("SetOnlyShowMakeableRecipes", false)
			TS("SetOnlyShowSkillUpRecipes", false)
			TS("SetOnlyShowFirstCraftRecipes", false)
			TS("ClearInventorySlotFilter")
			TS("ClearRecipeSourceTypeFilter")
			TS("ClearRecipeCategoryFilter")
		end)
	end
	return out
end
Page.FilterRows = FilterRows

local function TrayAt()
	local x0, y0, x1 = L.TRAY[1], L.TRAY[2], L.TRAY[3]
	if (D.trayMode or "main") == "slots" then
		local cols = min(3, max(1, math.ceil((SlotCount() + 3) / L.TRAY_ROWS)))
		return x0, y0, x0 + cols * L.TRAY_COL, cols
	end
	return x0, y0, x1, 1
end

--------------------------------------------------------------------------------
-- the workbench (the right page)
--------------------------------------------------------------------------------

local function ProductTip(self)
	local B = C.bench
	if not B.id then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok = pcall(GameTooltip.SetRecipeResultItem, GameTooltip, B.id, {}, nil, nil, nil)
	if not ok and B.link then
		ok = pcall(GameTooltip.SetHyperlink, GameTooltip, B.link)
	end
	if not ok and B.output then
		ok = pcall(GameTooltip.SetItemByID, GameTooltip, B.output)
	end
	if not ok then
		GameTooltip:SetText(B.name or "")
	end
	GameTooltip:Show()
end

local function ProductClick()
	local B = C.bench
	if not B.id then
		return
	end
	local link = B.link or TS("GetRecipeItemLink", B.id)
	local handle = rawget(_G, "HandleModifiedItemClick")
	if link and handle then
		pcall(handle, link)
	end
end

local function ReagentTip(self)
	local g = self.reagent
	if not g then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok
	if g.reagent.currencyID then
		ok = pcall(GameTooltip.SetCurrencyByID, GameTooltip, g.reagent.currencyID)
	else
		ok = pcall(GameTooltip.SetRecipeReagentItem, GameTooltip, C.bench.id, g.dataSlot or g.slot)
		if not ok then
			ok = pcall(GameTooltip.SetItemByID, GameTooltip, g.reagent.itemID)
		end
	end
	if not ok then
		GameTooltip:SetText(g.name or "")
	end
	GameTooltip:Show()
	self.light:Show()
end

local function ReagentLeave(self)
	self.light:Hide()
	GameTooltip_Hide()
end

-- a reagent's click: Shift links it; a plain click puts its name in the search (the game's ReagentClicked)
local function ReagentClick(self)
	local g = self.reagent
	if not g then
		return
	end
	if g.reagent.itemID and IsModifiedClick() then
		local info = { pcall(GetItemInfo, g.reagent.itemID) }
		local link = info[1] and info[3]
		local handle = rawget(_G, "HandleModifiedItemClick")
		if link and handle then
			pcall(handle, link)
		end
		return
	end
	if g.name and P.search then
		P.search:SetText(g.name)
		Page.SearchNow(P.search)
	end
end

local function MakeReagent(holder)
	local b = CreateFrame("Button", nil, holder)
	b:SetFrameLevel(holder:GetFrameLevel() + 6)
	b.icon = Texture(b, "ARTWORK", 1)
	b.frame = Texture(b, "ARTWORK", 2)
	b.light = Texture(b, "OVERLAY", 1)
	W.SquareLight(b.light)
	b.light:Hide()
	b.plate = Texture(holder, "ARTWORK", 3)
	Fly(b.plate, PLATE)
	b.count = Book.Text(holder, "GameFontHighlightSmall", "plate")
	b.count:SetDrawLayer("OVERLAY", 7)
	b.count:SetJustifyH("CENTER")
	b.count:SetJustifyV("MIDDLE")
	b.count:SetWordWrap(false)
	b.name = Book.Text(holder, "GameFontNormalSmall", "ink")
	b.name:SetJustifyH("CENTER")
	b.name:SetJustifyV("TOP")
	b:SetScript("OnEnter", ReagentTip)
	b:SetScript("OnLeave", ReagentLeave)
	b:SetScript("OnClick", ReagentClick)
	return b
end

local function HideReagent(b)
	b.reagent = nil
	b:Hide()
	b.plate:Hide()
	b.count:Hide()
	b.name:Hide()
end

local function DrawReagents()
	local B = C.bench
	local n = #B.reagents
	local small = n > L.REAGENT_PER_ROW
	local k = small and L.REAGENT_SMALL or 1
	local sw, sh = L.REAGENT[1] * k, L.REAGENT[2] * k
	local pw, ph = L.PLATE[1] * k, L.PLATE[2] * k
	local pitch = L.REAGENT_PITCH
	local S = Spells()
	for i, g in ipairs(B.reagents) do
		local b = P.reagents[i]
		if not b then
			b = MakeReagent(P.holder)
			P.reagents[i] = b
		end
		b.reagent = g
		local row = small and floor((i - 1) / L.REAGENT_PER_ROW) or 0
		local inRow = small and min(L.REAGENT_PER_ROW, n - row * L.REAGENT_PER_ROW) or n
		local col = small and (i - 1) % L.REAGENT_PER_ROW or i - 1
		local cx = L.MID - (inRow - 1) * pitch / 2 + col * pitch
		local y = small and L.REAGENT_ROWS[row + 1] or L.REAGENT_Y
		Book.Rect(b, cx - sw / 2, y, cx + sw / 2, y + sh)
		if S then
			S.InFrame(b.frame, b.icon, cx - sw / 2, y, cx + sw / 2, y + sh)
		end
		b.light:SetAllPoints(b.icon)
		b.icon:SetTexture(g.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
		local short = g.have < g.need
		b.icon:SetDesaturated(short)
		Book.Rect(b.plate, cx - pw / 2, y + sh + 4, cx + pw / 2, y + sh + 4 + ph)
		Book.Rect(b.count, cx - pw / 2, y + sh + 4, cx + pw / 2, y + sh + 4 + ph)
		b.count:SetText(("%d/%d"):format(g.have, g.need))
		if short then
			b.count:SetTextColor(Book.Tree.RGB(rawget(_G, "RED_FONT_COLOR")))
		else
			Book.Light(b.count, "plate")
		end
		local ny = y + sh + 4 + ph + 4
		Book.Rect(b.name, cx - L.REAGENT_NAME / 2, ny, cx + L.REAGENT_NAME / 2, ny + (small and 18 or 34))
		b.name:SetWordWrap(not small)
		b.name:SetText(g.name or "")
		b:Show()
		b.plate:Show()
		b.count:Show()
		b.name:Show()
	end
	for i = n + 1, #P.reagents do
		HideReagent(P.reagents[i])
	end
end

-- the info block between the product and the reagents: what it needs, its description, its cooldown, why it is off,
-- where the next rank is learned; as many as fit
local function DrawInfo()
	local B = C.bench
	local y = L.INFO_Y
	local Tree = Book.Tree
	local function Put(fs, text, lines)
		fs:SetShown(text ~= nil)
		if not text then
			return
		end
		local h = 20 * (lines or 1)
		if y + h > L.INFO_END + 4 then
			fs:Hide()
			return
		end
		Book.Rect(fs, L.INFO[1], y, L.INFO[2], y + h)
		fs:SetText(Tree.Ink(text))
		y = y + h
	end
	Put(P.req, B.req)
	Put(P.desc, B.desc and B.desc ~= "" and B.desc or nil, 2)
	Put(P.cool, B.cool)
	Put(P.off, B.disabled)
	P.next:SetShown(B.nextSource ~= nil)
	if B.nextSource then
		Put(P.nextText, G("TRADESKILL_NEXT_RANK_HEADER", "Next Rank:"))
		P.next:SetAllPoints(P.nextText)
	else
		P.nextText:Hide()
	end
end

local function DrawCount()
	local B = C.bench
	local on = B.show and (B.canMulti or B.several ~= nil) and B.enabled or false
	local least, most = B.several and B.several.MIN or 1, B.several and B.several.MAX or B.max or 0
	P.count:SetText(D.count or 0)
	P.count:SetEnabled(on)
	P.count:SetAlpha(on and 1 or L.DIM_A)
	P.minus:SetEnabled(on and (D.count or 0) > least)
	P.plus:SetEnabled(on and (D.count or 0) < most)
	for _, b in ipairs({ P.minus, P.plus }) do
		b.face:SetAlpha(b:IsEnabled() and 1 or L.DIM_A)
	end
end

function DrawBench()
	if not P.built then
		return
	end
	local B = C.bench
	local craft = Page.view == "craft"
	local has = craft and B.id ~= nil
	for _, part in ipairs(P.benchParts) do
		part:SetShown(has)
	end
	if not has then
		for _, b in ipairs(P.reagents) do
			HideReagent(b)
		end
		P.bench:Hide()
		for _, part in ipairs(P.createParts) do
			part:Hide()
		end
		P.make:SetShown(craft and C.empty)
		if craft and C.empty then
			P.make:SetText(G("PROFESSIONS_NO_JOURNAL_ENTRIES", "No recipes found"))
		end
		if P.carveR then
			Book.Carve(P.carveR, nil, L.MID)
		end
		P.nameR:SetText(craft and "" or P.nameR:GetText())
		return
	end
	P.nameR:SetText(B.name)
	Book.Fit(P.nameR, U(L.NAME_R[3] - L.NAME_R[1]))
	if P.carveR then
		Book.Carve(P.carveR, nil, L.MID)
	end
	P.productIcon:SetTexture(B.icon)
	if B.qmax > 1 then
		P.productCount:SetText(B.qmin == B.qmax and B.qmax or ("%d-%d"):format(B.qmin, B.qmax))
	else
		P.productCount:SetText("")
	end
	DrawInfo()
	DrawReagents()
	P.make:SetShown(not B.free)
	P.make:SetText(Tr("You can make %d"):format(B.max or 0))
	-- the controls along the foot: Track, the count, Create All and Create on the bench
	P.track:SetShown(B.canTrack)
	P.track.tick:SetShown(B.tracked)
	local show = B.show
	P.bench:SetShown(show)
	P.create:SetShown(show)
	local many = B.canMulti or B.several ~= nil
	P.createAll:SetShown(show and many)
	for _, part in ipairs({ P.minus, P.plus, P.countPlate, P.count }) do
		part:SetShown(show and many)
	end
	if show then
		local label = B.label
		local fmt = G("PROFESSIONS_CREATE_ALL_FORMAT", "%s [%d]")
		-- (the Gamepad UI's Create says how many: the game's own)
		if MelloUI.Safe.GamepadUI() and B.canMulti and (D.count or 0) > 1 then
			label = fmt:format(label, D.count)
		end
		P.create.text:SetText(label)
		Book.Fit(P.create.text, U(L.CREATE[3] - L.CREATE[1] - 24))
		P.create:SetEnabled(B.enabled)
		P.create.tipTitle = B.why and label or nil
		P.create.tipLine = B.why
		local all = B.several and fmt:format(label, D.count or 0) or B.allLabel
		P.createAll.text:SetText(all)
		Book.Fit(P.createAll.text, U(L.CREATE_ALL[3] - L.CREATE_ALL[1] - 24))
		P.createAll:SetEnabled(B.enabled and many)
		P.createAll.tipTitle = B.why and all or nil
		P.createAll.tipLine = B.why
		DrawCount()
	end
end

--------------------------------------------------------------------------------
-- drawing the page
--------------------------------------------------------------------------------

local function DrawRibbon(S, r, rb, width)
	r:SetShown(rb ~= nil)
	r.art:SetShown(rb ~= nil)
	r.ribbon = rb
	if rb then
		local picked = rb.overview and Page.view ~= "craft" or (not rb.overview and rb.open and Page.view == "craft")
		r.rest:SetShown(not picked)
		r.lit:SetShown(picked)
		local name = rb.overview and G("TRADE_SKILLS", "Professions") or rb.prof.name
		r.icon:SetTexture(rb.overview and OVERVIEW_ICON or rb.prof.icon)
		r.label:SetText(name)
		if S then
			Book.Fit(r.label, U(width))
		end
		Book.Light(r.label, picked and "lit" or "plate")
		r.tipTitle = name
	end
end

local function DrawRibbons()
	local S = Spells()
	for i, r in ipairs(P.ribbons) do
		DrawRibbon(S, r, i <= D.side and D.ribbons[i] or nil, S and S.L.RIB_NAME[3])
	end
	if P.poison then
		DrawRibbon(S, P.poison, D.poison, L.POISON_NAME[3])
	end
	-- (2.1.118) another number of them (a profession learned with the page open): their covers laid again (Update)
	local n = #D.ribbons
	if P.drawn ~= n then
		P.drawn, P.recover = n, true
	end
end

local function DrawOverview()
	local on = Page.view ~= "craft"
	for _, e in ipairs(P.entries) do
		for _, part in ipairs({ e.icon, e.frame, e.name, e.title, e.missing, e.missingText, e.bar.left, e.bar.right,
			e.bar.fill, e.bar.text, e.bar.hit }) do
			if not on then
				part:Hide()
			end
		end
		if e.seal and not on then
			e.seal:Hide()
		end
	end
	for _, s in ipairs(P.spells) do
		if not on then
			s:Hide()
			s.name:Hide()
			s.sub:Hide()
		end
	end
	if not on then
		return
	end
	for i, e in ipairs(P.entries) do
		e.icon:Show()
		e.frame:Show()
		DrawEntry(e, D.profs[i] or {})
	end
	P.nameL:SetText(G("TRADE_SKILLS", "Professions"))
	local second = G("SECONDARY_SKILLS", "Secondary Skills"):gsub(":%s*$", "")
	P.nameR:SetText(second)
end

local function DrawCraftHead()
	local on = Page.view == "craft"
	local info = on and C.prof
	P.rankTitle:SetShown(on)
	P.optionsTray.cog:SetShown(on)
	if not on then
		P.optionsTray.frame:Hide()
		DrawBar(P.rankBar, 0, 0, 0, 0, 0, 0, false)
		return
	end
	local name = info and (Txt(info.parentProfessionName) or Txt(info.professionName)) or ""
	P.nameL:SetText(name)
	-- (the rank: none for a guild or a linked view without one, or with max 0)
	local rank, top, mod = Num(info and info.skillLevel) or 0, Num(info and info.maxSkillLevel) or 0,
		Num(info and info.skillModifier) or 0
	local linked = TS("IsTradeSkillGuild") or TS("IsTradeSkillLinked")
	if linked and rank == 0 then
		top = 0
	end
	local title = ""
	for _, p in ipairs(D.profs) do
		if p.known and p.skillLine == D.line then
			title = p.title or ""
		end
	end
	P.rankTitle:SetText(title)
	Book.Fit(P.rankTitle, U(L.RANK_BAR[1] - 6 - L.RANK_X))
	DrawBar(P.rankBar, L.RANK_BAR[1], L.HEAD_Y, L.RANK_BAR[2] - L.RANK_BAR[1], rank, top, mod, TrialCapped(rank))
end

function Draw()
	if not P.built then
		return
	end
	local craft = Page.view == "craft"
	P.title:SetText(craft and C.prof and (Txt(C.prof.parentProfessionName) or Txt(C.prof.professionName))
		or G("TRADE_SKILLS", "Professions"))
	Book.Fit(P.title, U(L.TITLE[3] - L.TITLE[1]))
	DrawRibbons()
	DrawOverview()
	DrawCraftHead()
	Book.Fit(P.nameL, U(L.NAME_L[3] - L.NAME_L[1]))
	Book.Fit(P.nameR, U(L.NAME_R[3] - L.NAME_R[1]))
	if P.carveL then
		Book.Carve(P.carveL, P.nameL:GetText(), L.MID - 626)
		Book.Carve(P.carveR, P.nameR:GetText(), L.MID)
	end
	if list then
		list.data = craft and C.rows or {}
		list.Draw()
		list.frame:SetShown(craft)
	end
	P.searchOn = craft
	P.search:EnableMouse(craft)
	P.search:SetAlpha(craft and 1 or L.DIM_A)
	if not craft then
		P.search:ClearFocus()
	end
	DrawBench()
	if P.optionsTray.frame:IsShown() then
		P.optionsTray.Draw()
	end
end
Page.Draw = Draw

--------------------------------------------------------------------------------
-- reading, turning between the Overview and the recipes, the painting
--------------------------------------------------------------------------------

local function Read()
	ReadOverview()
	if Page.view == "craft" and CraftOpen() then
		if TS("IsDataSourceChanging") == true then
			return
		end
		-- (another profession: its own search, the old one's cleared as the game's)
		local info = OpenInfo()
		local id = info and Num(info.professionID)
		if id ~= D.searchProf then
			D.searchProf = id
			if D.search then
				D.search = nil
				if P.search then
					P.search:SetText("")
				end
				TS("SetRecipeItemNameFilter", nil)
				TS("SetRecipeItemLevelFilter", 0, 0)
			end
		end
		ReadTree()
		Flatten()
		SettlePick()
		ReadBench()
		ClampCount()
	else
		C.prof = nil
		wipe(C.rows)
		C.bench.id = nil
	end
end

-- (2.1.116, the user: "switching from Professions to Enchanting and vice versa i get the animation of switching the
-- pages, going to skinning, first aid, fishing and cooking does not") the leaf turns whenever the ribbon shown changes
-- -- the Overview and a profession's recipes, and one profession's recipes and another's -- the way the ribbons' order
-- goes (BookTurn.lua); the first draw of a shown page turns nothing (the page's own turn did)
local function Shown()
	if Page.view ~= "craft" then
		return 1
	end
	for i, rb in ipairs(D.ribbons) do
		if rb.open then
			return i
		end
	end
	return nil
end

local function Turned()
	local now, was = Shown(), P.shown
	P.shown = now
	local f = Book.frame
	if was and now and was ~= now and Book.page == Page and f and f:IsShown() then
		Book.TurnView(Page, was, now)
	end
end

local function Update()
	if not P.built then
		return
	end
	if Page.view == "craft" and not CraftOpen() then
		Page.view = "overview"
	end
	Read()
	Turned()
	Draw()
	Arm()
	-- (2.1.118) another number of ribbons: their covers over them again (in a fight as it ends: BookFight)
	if P.recover then
		P.recover = nil
		if Book.page == Page and Book.LaySecure and not InCombatLockdown() then
			Book.LaySecure()
		end
	end
end
Page.Update = Update

-- the view: the Overview or the open profession's recipes (its painting with it)
function Page.SetView(view)
	if view == "craft" and not CraftOpen() then
		view = "overview"
	end
	local changed = Page.view ~= view
	Page.view = view
	Page.art = view == "craft" and "professions" or "professions_overview"
	if Book.page == Page and Book.Repaint then
		Book.Repaint()
	end
	-- (the leaf turns from the old picture as Update draws the new view: Turned)
	if view == "craft" then
		D.adopt = D.adopt or changed
	end
	Update()
	if Book.page == Page and not InCombatLockdown() then
		Book.LaySecure()
	end
end

-- a spell's click left to plain code (its cover cast it; else the open profession's own: its recipes; in a fight with
-- the covers down: only that)
function Page.SpellClick(s)
	local it = s and s.item
	local rb = s and s.ribbon
	if rb and rb.overview then
		Page.SetView("overview")
		return
	end
	local line = D.line
	local open = (rb and rb.open) or (it and line ~= nil and it.skillLine == line)
	if open and CraftOpen() then
		Page.SetView("craft")
	elseif InCombatLockdown() then
		-- (2.1.116, the user: "i cant navigate the professions tab when in combat") the covers are down in a fight; a
		-- profession with a crafting window opens by the game's own call (C_TradeSkillUI.OpenTradeSkill, plain code's
		-- as the game's new-recipe alert's), the book turning to it as the game answers; a spell to cast waits
		local to = rb and rb.prof and rb.prof.skillLine
			or it and not it.passive and it.spell and TS("CanTradeSkillShowCraftingUI", it.spell) == true and it.skillLine
		if not (to and TS("OpenTradeSkill", to) == true) then
			MelloUI:Announce(Tr("After the fight"))
		end
	end
end

-- Unlearn: asked first (the game's words), then the game's AbandonSkill; its trade skill closed if open (Camelot's
-- OnSkillAbandoned), the book staying on the Overview
function Page.Unlearn(p)
	if not (p and p.known and p.skillLine) then
		return
	end
	local line = p.skillLine
	MelloUI:Confirm({
		text = G("UNLEARN_SKILL", "Do you really want to unlearn %s?"):format(p.name or ""),
		accept = G("UNLEARN", "Unlearn"),
		onAccept = function()
			if D.line == line then
				TS("CloseTradeSkill")
			end
			local abandon = rawget(_G, "AbandonSkill")
			if abandon then
				pcall(abandon, line)
			end
		end,
	})
end

--------------------------------------------------------------------------------
-- Create (the game's CreateInternal for a plain recipe: C_TradeSkillUI.CraftRecipe; an enchant with no item picked
-- casts as the game's does without one: the cursor asks for the item)
--------------------------------------------------------------------------------

function Page.Create(all)
	local B = C.bench
	if not (B.id and B.show and B.enabled) then
		return
	end
	local n = all and B.max or (D.count or 1)
	if B.several then
		n = all and D.count or 1
	elseif B.enchant or not B.canMulti then
		n = 1
	end
	if n < 1 then
		return
	end
	TS("CraftRecipe", B.id, n, {}, nil, nil, false)
	if P.count then
		P.count:ClearFocus()
	end
	MelloUI.Schedule:NextFrame("MelloUI_Book (Professions): the count after a craft", function()
		if Book.page == Page and Page.view == "craft" then
			ReadBench()
			ResetCount()
			DrawBench()
		end
	end)
end

local function SetCount(n)
	D.count = n
	if C.bench.several then
		C.bench.several.Set(n)
	end
	ClampCount()
	DrawBench()
end

--------------------------------------------------------------------------------
-- the search (the game's OnRecipeListSearchTextChanged: "N", "N-M" or "~N" an item level range, else a name)
--------------------------------------------------------------------------------

local function ApplySearch(text)
	local minL, maxL
	local approx = text:match("^~(%d+)")
	if approx then
		minL, maxL = tonumber(approx) - 2, tonumber(approx) + 2
	else
		minL, maxL = text:match("^(%d+)%s*-*%s*(%d*)$")
	end
	if minL then
		if not maxL or maxL == "" then
			maxL = minL
		end
		minL = max(1, min(10000, tonumber(minL) or 1))
		maxL = max(1, min(10000, max(minL, tonumber(maxL) or minL)))
		TS("SetRecipeItemNameFilter", nil)
		TS("SetRecipeItemLevelFilter", minL, maxL)
	else
		TS("SetRecipeItemNameFilter", text)
		TS("SetRecipeItemLevelFilter", 0, 0)
	end
end
Page.ApplySearch = ApplySearch

function Page.SearchNow(box)
	local text = (Txt(box:GetText()) or ""):match("^%s*(.-)%s*$")
	local want = text ~= "" and text or nil
	if want == D.search or Page.view ~= "craft" then
		return
	end
	D.search = want
	ApplySearch(text)
	-- (the game answers with TRADE_SKILL_LIST_UPDATE; read now too, the list ready or not)
	Update()
end

--------------------------------------------------------------------------------
-- the game's window: veiled under the book while it holds the trade skill (out of the Gamepad UI: there BookPad's
-- cover hides it); the book in its place as it opens
--------------------------------------------------------------------------------

local veil = {}
Page.veil = veil

-- (2.1.116; the user's blocked-action report, 2026-12-06: "SetScale < MelloUI_Book/BookProfessions.lua:2123 <
-- MelloUI_Book/BookProfessions.lua:2175 < Hide < MelloUI_Book/Book.lua:1188 Hide", x41, in combat -- the book closed in a
-- fight closed the trade skill, and the window's scale was given back as it hid) the game's window guards its scale in a
-- fight: nothing sets it then. A window still small from before the fight stays veiled; one the game sized again in it
-- keeps its own alpha too (veiled at its size it would take the mouse unseen)
local function Lay(game)
	if not veil.on or veil.laying then
		return
	end
	veil.laying = true
	local small = (Num(game:GetScale()) or 1) <= 0.002
	if not small and not InCombatLockdown() then
		game:SetScale(0.001)
		small = true
	end
	local want = small and 0 or (veil.alpha or 1)
	if (Num(game:GetAlpha()) or 0) ~= want then
		game:SetAlpha(want)
	end
	veil.laying = nil
end

local function Veil(game)
	if veil.on then
		Lay(game)
		return
	end
	local Anim = MelloUI.Anim
	local to = Anim and Anim.Target and Anim:Target(game, "alpha")
	if to then
		Anim:Stop(game, "alpha")
	end
	veil.alpha = Num(to) or Num(game:GetAlpha()) or 1
	veil.scale = Num(game:GetScale()) or 1
	veil.on = true
	if not veil.hooked then
		veil.hooked = true
		hooksecurefunc(game, "SetAlpha", Lay)
		hooksecurefunc(game, "SetScale", Lay)
	end
	Lay(game)
end

local AfterFight

local function Unveil(game)
	if not veil.on then
		return
	end
	if InCombatLockdown() then
		AfterFight(game)   -- (its scale given back as the fight ends: Lay's note)
		return
	end
	veil.on = nil
	veil.laying = true
	game:SetScale(veil.scale or 1)
	game:SetAlpha(veil.alpha or 1)
	veil.laying = nil
end
Page.Unveil = Unveil

-- the book's recipes standing in for the game's window now
local function Holding(game)
	local f = Book.frame
	return game:IsShown() and Book.page == Page and f ~= nil and f:IsShown() and Page.view == "craft"
end

-- the fight's two ends, on one frame made the first time a veil waits for one: as it starts with the book open on
-- Professions and the game's window shut, the window is veiled (the last moment its scale may be set), so a trade skill
-- opened in the fight -- a ribbon of the book's (OpenTradeSkill: Page.SpellClick), a profession on a bar -- shows in the
-- book alone; as it ends a veil kept through it is given back, unless the book stands on its recipes
do
	local ends
	local function OnEvent(_, event)
		local game = rawget(_G, "ProfessionsFrame")
		if not game then
			return
		end
		if event == "PLAYER_REGEN_DISABLED" then
			local f = Book.frame
			if not veil.on and not game:IsShown() and Book.page == Page and f and f:IsShown()
				and Book.standing and Book.Active and Book.Active() and not Safe.GamepadUI() then
				Veil(game)
				AfterFight(game)
			end
			return
		end
		ends:UnregisterEvent("PLAYER_REGEN_ENABLED")
		if not veil.waiting then
			return
		end
		veil.waiting = nil
		if Holding(game) then
			Lay(game)
		else
			Unveil(game)
		end
	end
	local function Ends()
		if not ends then
			ends = CreateFrame("Frame")
			Perf.SetScript(ends, "OnEvent", OnEvent)
		end
		return ends
	end
	function AfterFight()
		veil.waiting = true
		Ends():RegisterEvent("PLAYER_REGEN_ENABLED")
	end
	-- (the game's window loaded: HookGame)
	function Page.WatchFights()
		Ends():RegisterEvent("PLAYER_REGEN_DISABLED")
	end
	Page.FightEvent = OnEvent
end

-- the book opened (or turned) to the Professions window on `view`
local function OpenBook(view)
	Page.view = view
	Page.art = view == "craft" and "professions" or "professions_overview"
	local f = Book.frame
	if f and f:IsShown() then
		if Book.page ~= Page then
			Book.SetPage("professions")
		else
			Page.SetView(view)
		end
		Book.Raise()
		Book.LaySecure()
	else
		Book.Show("professions")
	end
end

local function Settle()
	local game = rawget(_G, "ProfessionsFrame")
	if game and veil.on and game:IsShown() then
		Lay(game)
	end
end

-- the game's window shown: its trade skill's recipes in the book, the window veiled; its own Overview (another addon's
-- ToggleProfessionsBook): closed, the book's Overview instead. Not in a fight, not while the book does not stand in,
-- not in the Gamepad UI (BookPad's cover)
local function GameShown(game)
	if not (Book.standing and Book.Active and Book.Active()) or Safe.GamepadUI() then
		return
	end
	-- (in a fight only a window still veiled -- from before it, its scale the game's to guard now -- is taken: the book
	-- stands in on its recipes; any other shows as the game's own, as before)
	if InCombatLockdown() then
		if veil.on then
			Lay(game)
			D.adopt = true
			OpenBook("craft")
		end
		return
	end
	if game.BookPage and game.BookPage:IsShown() and not CraftOpen() then
		HideUIPanel(game)
		OpenBook("overview")
		return
	end
	Veil(game)
	D.adopt = true
	OpenBook("craft")
	MelloUI.Schedule:NextFrame("MelloUI_Book (Professions): the game's window veiled again", Settle)
end

-- the game's window hidden (its trade skill closed with it): seen again next time; the book on the recipes closes (the
-- game's rule), on the Overview it stays
local function GameHidden(game)
	Unveil(game)
	local f = Book.frame
	if Book.page == Page and f and f:IsShown() and Page.view == "craft" and not Safe.GamepadUI() then
		Book.Hide()
	end
end

local function HookGame()
	local game = rawget(_G, "ProfessionsFrame")
	if not game or veil.gameHooked then
		return
	end
	veil.gameHooked = true
	Perf.HookScript(game, "OnShow", GameShown)
	Perf.HookScript(game, "OnHide", GameHidden)
	Page.WatchFights()
	if game:IsShown() then
		GameShown(game)
	end
end
Page.HookGame = HookGame

do
	local watch = CreateFrame("Frame")
	watch:RegisterEvent("ADDON_LOADED")
	Perf.SetScript(watch, "OnEvent", function(self, _, name)
		if name == "Blizzard_Professions" then
			self:UnregisterEvent("ADDON_LOADED")
			HookGame()
		end
	end)
	local loaded = rawget(_G, "C_AddOns") and C_AddOns.IsAddOnLoaded
	local ok, is = pcall(loaded or error, "Blizzard_Professions")
	if ok and is then
		watch:UnregisterEvent("ADDON_LOADED")
		HookGame()
	end
end

--------------------------------------------------------------------------------
-- the pad (BookPad.lua asks; the game's footers: A casts or picks, X creates, Y favours; LB / RB the Overview and the
-- open profession)
--------------------------------------------------------------------------------

function Page.PadFirst()
	if Page.view == "craft" then
		return list and list.PadFirst() or nil
	end
	for _, s in ipairs(P.spells) do
		if s:IsVisible() then
			return Book.CoverOf(s) or s
		end
	end
	return nil
end

local shoulders
function Page.PadShoulders()
	if not P.built then
		return nil
	end
	local open
	for _, rb in ipairs(D.ribbons) do
		if rb.open then
			open = rb
		end
	end
	if not open then
		return nil
	end
	if not shoulders then
		shoulders = { vertical = true, skip = {}, focus = Page.PadFirst }
		function shoulders.step(step)
			local to = step > 0 and "craft" or "overview"
			if Page.view == to or (to == "craft" and not CraftOpen()) then
				return false
			end
			Page.SetView(to)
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
	shoulders.first, shoulders.last = first, last
	return shoulders
end

local function Target(c)
	if not c then
		return nil
	end
	return c.target or c
end

function Page.PadKeys(c)
	local t = Target(c)
	if t and t.item then
		return { A = t.item.name or false }
	end
	if t and t.entry then
		return { A = G("UNLEARN", "Unlearn") }
	end
	if t and t.reagent then
		return { A = G("SEARCH", "Search") }
	end
	local d = c and c.data
	if d and d.kind == "recipe" then
		local B = C.bench
		local keys = { A = G("SELECT", "Select") }
		if B.id and B.show and B.enabled and C.pick == d.index then
			keys.X = { B.label, function()
				Page.Create(false)
			end }
		end
		if OwnList() then
			keys.Y = { d.recipe.favorite and G("PROFESSIONS_UNFAVORITE", "Unfavorite") or G("PROFESSIONS_FAVORITE",
				"Favorite"), function()
				Page.Favourite(d.recipe.recipeID, not d.recipe.favorite)
			end }
		end
		return keys
	end
	if P.search and c == P.search then
		local keys = { A = G("SEARCH", "Search") }
		if (Txt(c:GetText()) or "") ~= "" then
			keys.X = { G("NARRATION_OBJECT_CLEAR_BUTTON", "Clear"), function()
				c:SetText("")
				c:ClearFocus()
				Page.SearchNow(c)
			end }
		end
		return keys
	end
	return list and list.PadKeys(c) or nil
end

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

--------------------------------------------------------------------------------
-- the page made (its first show)
--------------------------------------------------------------------------------

local function Name(holder, rect)
	local fs = Book.Text(holder, "Fancy24Font", "engraved")
	Book.Rect(fs, rect[1], rect[2], rect[3], rect[4])
	fs:SetJustifyH("CENTER")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

local function MakeRibbons(holder)
	local S = Spells()
	if not S then
		return
	end
	for i = 1, 6 do
		local r = S.Ribbon(holder, i)
		r:SetScript("OnClick", function(self)
			Page.SpellClick(self)
		end)
		Book.Tip(r)   -- (its name: DrawRibbons)
		P.ribbons[i] = r
		if i > 1 then
			Secure(r)
		end
	end
	-- Poisons' own, under the book (2.1.118: L.POISON); made as the side's are (BookSpells' MakeRibbon)
	local r = CreateFrame("Button", nil, holder)
	Book.Rect(r, unpack(L.POISON))
	r:SetFrameLevel(holder:GetFrameLevel() + 20)
	local art = CreateFrame("Frame", nil, holder)
	art:SetAllPoints(holder)
	art:SetFrameLevel(holder:GetFrameLevel() + 2)
	for k, key in ipairs({ "rest", "lit" }) do
		local tex = Texture(art, "ARTWORK", 1)
		tex:SetTexture(POISON_ART)
		tex:SetTexCoord((k - 1) / 2, k / 2, 0, 132 / 256)
		Book.Rect(tex, unpack(L.POISON_CELL))
		r[key] = tex
	end
	r.icon = Texture(art, "ARTWORK", 2)
	r.frame = Texture(art, "ARTWORK", 3)
	S.InFrame(r.frame, r.icon, unpack(L.POISON_FRAME))
	r.label = W.Text(art, "GameFontNormalSmall")
	Book.Light(r.label, "plate")
	r.label:SetPoint("CENTER", Book.frame, "TOPLEFT", U(L.POISON_NAME[1]), -U(L.POISON_NAME[2]))
	r.label:SetWidth(U(L.POISON_NAME[3]))
	r.label:SetWordWrap(false)
	r.label:SetJustifyH("CENTER")
	r.art = art
	r:SetScript("OnClick", function(self)
		Page.SpellClick(self)
	end)
	Book.Tip(r)
	r:Hide()
	art:Hide()
	P.poison = r
	Secure(r)
end

local function MakeCountBox(holder)
	local Tree = Book.Tree
	local x, y = L.COUNT[1], L.COUNT[2]
	local function Step(name, x0, delta)
		local b = CreateFrame("Button", nil, holder)
		b:SetFrameLevel(holder:GetFrameLevel() + 6)
		Book.Rect(b, x0, y + 8, x0 + 26, y + 34)
		b.face = Tree.Atlas(b, name, "ARTWORK")
		b.face:SetAllPoints()
		b:SetScript("OnMouseDown", function(self)
			Tree.SetPiece(self.face, name .. "Down")
		end)
		b:SetScript("OnMouseUp", function(self)
			Tree.SetPiece(self.face, name)
		end)
		b:SetScript("OnClick", function()
			MelloUI:PlayUISound("click")
			SetCount((D.count or 0) + delta)
		end)
		return b
	end
	P.minus = Step("minus", x, -1)
	P.countPlate = Texture(holder, "ARTWORK", 2)
	Fly(P.countPlate, PLATE)
	Book.Rect(P.countPlate, x + 30, y, x + 92, y + 40)
	P.plus = Step("plus", x + 96, 1)
	local box = CreateFrame("EditBox", nil, holder)
	Book.Rect(box, x + 34, y + 4, x + 88, y + 36)
	box:SetFrameLevel(holder:GetFrameLevel() + 7)
	box:SetFontObject(W.FontObject("GameFontHighlight"))
	box:SetJustifyH("CENTER")
	box:SetAutoFocus(false)
	box:SetNumeric(true)
	box:SetMaxLetters(4)
	box:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	box:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	box:SetScript("OnEditFocusLost", function(self)
		SetCount(Num(tonumber(self:GetText() or "")) or D.count or 1)
	end)
	P.count = box
end

local function MakeTrack(holder)
	local S = Spells()
	local x, y, s = L.TRACK[1], L.TRACK[2], L.TRACK_BOX
	local b = CreateFrame("Button", nil, holder)
	b:SetFrameLevel(holder:GetFrameLevel() + 6)
	Book.Rect(b, x, y, L.TRACK_END, y + s)
	b.box = Texture(b, "ARTWORK", 1)
	if S then
		S.Art(b.box, "box")
		local a, k = S.L.BOX_ART, s / S.L.BOX
		Book.Rect(b.box, x + a[1] * k, y + a[2] * k, x + (a[1] + a[3]) * k, y + (a[2] + a[4]) * k)
	end
	b.tick = Book.Tree.Atlas(b, "tick", "ARTWORK", 2)
	local cx, cy, k = x + s / 2, y + s / 2, s / 46
	Book.Rect(b.tick, cx - 14 * k, cy - 13.5 * k, cx + 14 * k, cy + 11.5 * k)
	b.label = Line(b, "GameFontHighlight")
	Book.Rect(b.label, x + s + 8, y, L.TRACK_END, y + s)
	b.label:SetText(G("PROFESSIONS_TRACK_RECIPE", "Track Recipe"))
	b:SetScript("OnClick", function()
		local B = C.bench
		if B.id then
			Page.Track(B.id, not B.tracked)
		end
	end)
	return b
end

local function MakeBench(holder)
	local S = Spells()
	P.benchParts = {}
	local function Keep(part)
		P.benchParts[#P.benchParts + 1] = part
		return part
	end
	-- the product, ringed, its count at its foot's right
	local r = L.PRODUCT
	P.product = Keep(CreateFrame("Button", nil, holder))
	P.product:SetFrameLevel(holder:GetFrameLevel() + 6)
	Book.Rect(P.product, r[1], r[2], r[3], r[4])
	P.productIcon = Texture(P.product, "ARTWORK", 1)
	P.productFrame = Texture(P.product, "ARTWORK", 2)
	P.productRing = Texture(P.product, "OVERLAY", 1)
	if S then
		S.InFrame(P.productFrame, P.productIcon, r[1], r[2], r[3], r[4])
		S.Art(P.productRing, "ring")
		local sl, k = S.L, (r[3] - r[1]) / S.L.SW
		Book.Rect(P.productRing, r[1] + sl.RING_X * k, r[2] + sl.RING_Y * k, r[1] + (sl.RING_X + sl.RING_W) * k,
			r[2] + (sl.RING_Y + sl.RING_H) * k)
	end
	P.productCount = Book.Text(P.product, "NumberFontNormalLarge", "plate")
	P.productCount:SetDrawLayer("OVERLAY", 7)
	P.productCount:SetJustifyH("RIGHT")
	Book.Rect(P.productCount, r[1], r[4] - 30, r[3] - 12, r[4] - 8)
	P.product:SetScript("OnEnter", ProductTip)
	P.product:SetScript("OnLeave", GameTooltip_Hide)
	P.product:SetScript("OnClick", ProductClick)
	-- the info lines
	local function Info(role)
		local fs = Keep(Book.Text(holder, "GameFontHighlightSmall", "ink"))
		Book.Ink(fs, role)
		fs:SetJustifyH("CENTER")
		fs:SetJustifyV("MIDDLE")
		return fs
	end
	P.req = Info("text")
	P.desc = Info("text")
	P.desc:SetWordWrap(true)
	P.cool = Info("mark")
	P.off = Info("mark")
	P.nextText = Info("faded")
	P.next = CreateFrame("Frame", nil, holder)
	P.next:EnableMouse(true)
	P.next:SetScript("OnEnter", function(self)
		local B = C.bench
		if B.nextSource then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(G("TRADESKILL_NEXT_RANK_HEADER", "Next Rank:"))
			Book.TipLine(B.nextSource)
			GameTooltip:Show()
		end
	end)
	P.next:SetScript("OnLeave", GameTooltip_Hide)
	-- the two rules (the sketch's: the faded ink, thin)
	local QI = MelloUI.QuestInk
	local ink = QI and QI.INK and QI.INK.faded
	for _, y in ipairs(L.RULES) do
		local t = Keep(Texture(holder, "ARTWORK", 1))
		if ink then
			t:SetColorTexture(ink[1], ink[2], ink[3], 0.45)
		end
		Book.Rect(t, L.RULE_X[1], y, L.RULE_X[2], y + 2)
	end
	P.make = Book.Text(holder, "GameFontNormal", "ink")
	P.make:SetJustifyH("CENTER")
	P.make:SetPoint("CENTER", Book.frame, "TOPLEFT", U(L.MID), -U(L.MAKE_Y))
	P.track = MakeTrack(holder)
	-- the bench: its strip with the two plates, Create All and Create on them, the count left of it
	P.bench = Texture(holder, "ARTWORK", 1)
	P.bench:SetTexture(BENCH_ART)
	local b = L.BENCH
	P.bench:SetTexCoord(0, (b[3] - b[1]) / BENCH_W, 0, (b[4] - b[2]) / BENCH_H)
	Book.Rect(P.bench, b[1], b[2], b[3], b[4])
	P.createAll = Book.Button(holder, L.CREATE_ALL, "Create All", function()
		Page.Create(true)
	end)
	P.create = Book.Button(holder, L.CREATE, "Create", function()
		Page.Create(false)
	end)
	for _, btn in ipairs({ P.createAll, P.create }) do
		btn:SetFrameLevel(holder:GetFrameLevel() + 8)
	end
	MakeCountBox(holder)
	P.createParts = { P.bench, P.create, P.createAll, P.minus, P.plus, P.countPlate, P.count, P.track }
end

function Page.Build(holder)
	P.holder = holder
	P.title = Book.Text(holder, "GameFontNormalLarge", "title")
	Book.Rect(P.title, L.TITLE[1], L.TITLE[2], L.TITLE[3], L.TITLE[4])
	P.title:SetJustifyH("CENTER")
	P.title:SetJustifyV("MIDDLE")
	P.nameL = Name(holder, L.NAME_L)
	P.nameR = Name(holder, L.NAME_R)
	local S = Spells()
	if S then
		P.carveL = Book.Carving(holder, S.CARVINGS, P.nameL)
		P.carveR = Book.Carving(holder, S.CARVINGS, P.nameR)
	end
	for i = 1, 5 do
		P.entries[i] = MakeEntry(holder, i)
	end
	-- (each profession's spells: two made now, the covers laid over them; more made as a profession has them)
	for i = 1, 5 do
		local e = P.entries[i]
		for k = 1, 2 do
			local s = MakeSpell(holder)
			e.spells[k] = s
			Secure(s)
		end
	end
	MakeRibbons(holder)
	-- the recipes' head and list
	P.rankTitle = Line(holder, "GameFontNormalSmall")
	Book.Ink(P.rankTitle, "faded")
	Book.Rect(P.rankTitle, L.RANK_X, L.HEAD_Y, L.RANK_BAR[1] - 6, L.HEAD_Y + L.BAR_H)
	P.rankBar = MakeBar(holder)
	if S and S.Tray then
		P.optionsTray = S.Tray(holder, { cog = L.COG, at = TrayAt, rows = FilterRows, tip = G("FILTER", "Filter") })
		P.optionsTray.frame:HookScript("OnHide", function()
			D.trayMode = nil
		end)
		-- (a filter changed: the game's list answers with TRADE_SKILL_LIST_UPDATE; drawn again now as well)
		local draw = P.optionsTray.Draw
		P.optionsTray.Draw = function()
			draw()
		end
	end
	list = Book.Tree.New({ data = C.rows, box = L.LIST, Selected = function()
		return C.pick
	end, Pick = Pick, Fold = Fold, Extras = Extras, DrawExtras = DrawExtras, Tip = Row_Enter, Leave = Row_Leave })
	list.Build(holder)
	P.list = list
	MakeBench(holder)
	P.search = Book.SearchBox(holder, L.SEARCH, G("SEARCH", "Search"), Page.SearchNow)
	P.built = true
	Update()
end

--------------------------------------------------------------------------------
-- the page's life: read on its show and on the game's events while it shows
--------------------------------------------------------------------------------

Page.EVENTS = { "SKILL_LINES_CHANGED", "TRIAL_STATUS_UPDATE", "SPELLS_CHANGED", "SPELL_UPDATE_COOLDOWN",
	"TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED",
	"TRADE_SKILL_NAME_UPDATE", "TRADE_SKILL_FAVORITES_CHANGED", "NEW_RECIPE_LEARNED", "TRACKED_RECIPE_UPDATE",
	"BAG_UPDATE_DELAYED", "UPDATE_TRADESKILL_CAST_STOPPED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
	"GET_ITEM_INFO_RECEIVED", "CURRENCY_DISPLAY_UPDATE", "OPEN_RECIPE_RESPONSE", "PLAYER_REGEN_ENABLED" }

function Page.Wants(event, unit)
	if event == "SPELL_UPDATE_COOLDOWN" then
		return Page.view ~= "craft" and "spells" or nil
	end
	if (event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED") and unit ~= "player" then
		return nil
	end
	if event == "BAG_UPDATE_DELAYED" or event == "GET_ITEM_INFO_RECEIVED" or event == "CURRENCY_DISPLAY_UPDATE"
		or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED"
		or event == "UPDATE_TRADESKILL_CAST_STOPPED" then
		return Page.view == "craft" and "bench" or nil
	end
	if event == "PLAYER_REGEN_ENABLED" then
		return "arm"
	end
	if event == "TRADE_SKILL_SHOW" or event == "OPEN_RECIPE_RESPONSE" then
		D.adopt = true
		D.turn = true
	end
	if event == "TRADE_SKILL_CLOSE" then
		D.closed = true
	end
	return "list"
end

function Page.Refresh(what)
	if what == "all" or what.list then
		-- (a trade skill opened while the book shows the Overview -- a profession cast from a bar -- turns to it; its
		-- end while on the recipes: the game's window closes the book, GameHidden)
		local turn, closed = D.turn, D.closed
		D.turn, D.closed = nil, nil
		if turn and CraftOpen() and Page.view ~= "craft" then
			Page.SetView("craft")
			return
		end
		if closed and Page.view == "craft" and not CraftOpen() then
			Page.SetView("overview")
			return
		end
		Update()
		return
	end
	if what.bench and P.built then
		ReadBench()
		ResetCount()
		if list then
			Flatten()
			list.data = C.rows
			list.Draw()
		end
		DrawBench()
	end
	if what.spells then
		for _, s in ipairs(P.spells) do
			if s:IsShown() and s.item then
				SpellCooldown(s)
			end
		end
	end
	if what.arm then
		Arm()
	end
end

function Page.OnShow()
	if not CraftOpen() then
		Page.view = "overview"
	elseif Page.view == nil then
		Page.view = "craft"
	end
	local art = Page.view == "craft" and "professions" or "professions_overview"
	if Page.art ~= art then
		Page.art = art
		if Book.Repaint then
			Book.Repaint()
		end
	end
	if P.search and D.search then
		P.search:SetText(D.search)
	end
	Page.Refresh("all")
end

-- the book closed (or turned away): the trade skill closed (the game's window hides with it: GameHidden). In the
-- Gamepad UI a turn to another page leaves it open, its window under the book's cover (the Character window's way:
-- closing it would take the cover and the book with it, BookPad.lua)
function Page.OnHide()
	if P.optionsTray then
		P.optionsTray.frame:Hide()
	end
	if P.search then
		P.search:ClearFocus()
	end
	if P.count then
		P.count:ClearFocus()
	end
	-- (the view gone first: the game's window hiding as the trade skill closes must not close the book turning away)
	Page.view = nil
	P.shown = nil   -- (the next show's first draw turns no leaf: Turned)
	local pad, f = Book.Pad, Book.frame
	local covered = pad and pad.game ~= nil and pad.game == rawget(_G, "ProfessionsFrame")
	if CraftOpen() and not (covered and f and f:IsShown()) then
		TS("CloseTradeSkill")
	end
end

-- the Professions key and button do nothing while the game's rule shuts its window (its button disabled); else they
-- open the book, with or without a profession (the game's window opens so too)
function Page.KeyDead()
	local rules = rawget(_G, "C_GameRules")
	local E = rawget(_G, "Enum")
	local rule = E and E.GameRule and E.GameRule.ProfessionsPanelDisabled
	if not (rules and rules.IsGameRuleActive and rule) then
		return false
	end
	local ok, off = pcall(rules.IsGameRuleActive, rule)
	return ok and off == true
end
