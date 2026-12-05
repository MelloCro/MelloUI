--------------------------------------------------------------------------------
-- MelloUI Book - the Statistics page
--
-- (2.1.116; docs/plans/book-statistics.md, its parity list docs/plans/book-character-parity.md section G) The user,
-- 2026-12-04: "Ok, onto the Statistics page now". The game's Statistics tab (Camelot Blizzard_Statistics) is one
-- folding list with no right pane; the book lays it on its two pages as the sketch the user picked ("A: categories
-- left"): one painted background (statistics.tga: the Reputation spread with the Statistics ribbon lit, the right
-- page's bar plate and checkboxes painted out, its divider moved up, the left page's groove copied onto it, the
-- name plate painted out 2026-12-05 for the carved names), live
-- text and the book's own pieces (the fold list's, BookTree.lua, twice).
--
--   The left page (the fold list): the game's categories in the game's order (GetStatisticsCategoryList by its
--     number keys; a category whose parent is -1 a top one, the others under their parent, a parent before its
--     children however deep). A top category on the group plate: a click picks it (its name in the picked colour),
--     its fold button (only with sub-categories) folds them. A sub-category a line in ink under it: a click picks it
--     (the gold band). The folds are the player's, kept by category while the session lasts (the game's tab opened
--     them all again at every update).
--   The right page: the picked category's name (carved in the parchment, else engraved); its statistics (GetStatistic by
--     GetCategoryNumAchievements, a skipped one left out, the name from GetAchievementInfo), then every category under
--     it on the small plate with its own (the game's own Achievement window lays statistics so: Forever has not got
--     it). A line: its name in ink, its value at the right; the faint band under the pointer; its own groove.
--   The value (the user's answer 3): the game's tab writes "--" for anything but a plain number above 0, money and
--     text too; the book writes a number with its thousands marks, money and text as the client gives them, "--"
--     only for none or 0.
--   A name cut short shows its whole text in a tooltip (both pages, the game's rule).
--   Its life: built on its first show; heard only while it shows (CRITERIA_UPDATE reads it again, both scroll places
--     kept); the first category picked when none is or the picked one left the list; the pick kept as it hides.
--     No key: the game's Statistics key (TOGGLESTATISTICS) opens Legacy Challenges on Forever and stays the game's;
--     the game's code opening its Character window on this tab opens the book here (Book.lua's GAME_TABS).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Book = MelloUI.Book
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "statistics", art = "statistics" }
Book.Pages = Book.Pages or {}
Book.Pages.statistics = Page

local max, min = math.max, math.min

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background: statistics.tga, made
-- 2026-12-04 from reputation.tga; docs/plans/book-statistics.md); the left list's places are the fold list's
--------------------------------------------------------------------------------

local Tree = Book.Tree
local Ink, ROW_H = Tree.Ink, Tree.ROW_H
-- the right page's lines: under the divider, from the panel's left to the groove painted at its right
local LINES = { x = 792, y = 356, w = 442, rows = 16, groove = { 1250, 347, 1262, 873 } }
local NAME = { 795, 241, 1224, 283 }     -- the picked category's name (carved, else engraved live)
local TEXT_X = 12                       -- a line's name and a plate's from the line's left
local VALUE_X1 = LINES.w - 8             -- a value's right end
local NAME_GAP, NAME_MIN = 10, 160       -- between a name and its value; the room a name keeps
local ROOT = -1                          -- (the game's ROOT_CATEGORY_ID)
-- the picked category's name carved in the parchment where the game's dark plate was (plates_paint_out.py painted it
-- out; the user, 2026-12-05: "Expend that to Player vs Player, Currency and Statistics tab aswell", of the Reputation
-- and Skills pages' carved names): ChatGPT's carvings the Spellbook's way, one cell each in statistics_names.tga
-- (book_spec_titles/cut_plates.py, Book.Carving); a name without one (another language, a category Forever adds)
-- engraved live in NAME
local NAME_X = 1009.5   -- (the old plate's middle: the Spellbook names' notch)
local CARVED = { file = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\statistics_names.tga", w = 2048, h = 256,
	y = 238, cellH = 58, cells = {
		["Battlegrounds"] = { 309, 60, 307, -153.5 }, ["Boss Kills"] = { 1670, 60, 217, -108.5 },
		["Character"] = { 1451, 60, 217, -108.5 }, ["Combat"] = { 219, 120, 185, -92.5 },
		["Consumables"] = { 0, 60, 307, -153.5 }, ["Creatures"] = { 0, 120, 217, -108.5 },
		["Deaths"] = { 567, 120, 157, -78.5 }, ["Dungeons & Raids"] = { 387, 0, 369, -184.5 },
		["Dungeons and Raids"] = { 0, 0, 385, -192.5 }, ["Gear"] = { 1300, 120, 119, -59.5 },
		["Honorable Kills"] = { 1462, 0, 331, -165.5 }, ["Killing Blows"] = { 907, 60, 285, -142.5 },
		["Kills"] = { 1421, 120, 109, -54.5 }, ["Player vs. Player"] = { 758, 0, 353, -176.5 },
		["Professions"] = { 1194, 60, 255, -127.5 }, ["Quests"] = { 406, 120, 159, -79.5 },
		["Reputation"] = { 1795, 0, 253, -126.5 }, ["Resurrection"] = { 618, 60, 287, -143.5 },
		["Secondary Skills"] = { 1113, 0, 347, -173.5 }, ["Skills"] = { 1173, 120, 125, -62.5 },
		["Social"] = { 1030, 120, 141, -70.5 }, ["Travel"] = { 726, 120, 151, -75.5 },
		["Wealth"] = { 1889, 60, 159, -79.5 }, ["World"] = { 879, 120, 149, -74.5 },
	} }

local function U(px)
	return Book.U(px)
end

local function G(name, fallback)
	local v = rawget(_G, name)
	return type(v) == "string" and v ~= "" and v or Tr(fallback)
end

local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c = pcall(fn, ...)
	if ok then
		return a, b, c
	end
	return nil
end

--------------------------------------------------------------------------------
-- the data: the game's categories and statistics (StatisticsFrame.lua: BuildCategoryEntriesFromSource,
-- AppendStatisticRows)
--------------------------------------------------------------------------------

local cats = {}       -- every category listed: [id] = { id, name, depth, kids = { ids } }
local order = {}      -- the categories in the game's order (a parent before its children, however deep)
local left = {}       -- the left page's rows (the fold list's: index = the category's id)
local lines = {}      -- the right page's rows
local folded = {}     -- [a top category's id] = true: folded by the player
local pick = {}       -- pick.id: the picked category
Page.Data, Page.Lines, Page.pick, Page.folded, Page.order = left, lines, pick, folded, order   -- (the tests, dumps)

local function Unknown()
	return G("UNKNOWN", "Unknown")
end

local function ReadTree()
	wipe(cats)
	wipe(order)
	local source = Call(rawget(_G, "GetStatisticsCategoryList"))
	if type(source) ~= "table" then
		return
	end
	-- (the game's BuildOrderedCategoryIDs: the number keys in order)
	local keys = {}
	for k, v in pairs(source) do
		if v and type(k) == "number" then
			keys[#keys + 1] = k
		end
	end
	table.sort(keys)
	local roots, kids = {}, {}
	for _, k in ipairs(keys) do
		local id = Num(source[k])
		if id and not cats[id] then
			local name, parent = Call(rawget(_G, "GetCategoryInfo"), id)
			parent = Num(parent)
			cats[id] = { id = id, name = Safe.Text(name) or Unknown() }
			if parent == ROOT then
				roots[#roots + 1] = id
			elseif parent then
				kids[parent] = kids[parent] or {}
				table.insert(kids[parent], id)
			end
		end
	end
	-- (the game's AddCategoryAndChildren: each emitted once, after its parent; one whose parent is not listed never)
	local function Add(id, depth)
		local c = cats[id]
		if c.depth then
			return
		end
		c.depth = depth
		c.kids = kids[id] or {}
		order[#order + 1] = c
		for _, kid in ipairs(c.kids) do
			Add(kid, depth + 1)
		end
	end
	for _, id in ipairs(roots) do
		Add(id, 1)
	end
end

-- a statistic's value: a number above 0 with its thousands marks, money or a text as the client gives it (the game's
-- tab wrote "--" for those: the user's answer 3), "--" for none, 0 or a secret
local function Value(q)
	if q == nil or Safe.IsSecret(q) then
		return "--"
	end
	local n = tonumber(q)
	if n then
		return n > 0 and (Safe.Text(Call(rawget(_G, "BreakUpLargeNumbers"), n)) or tostring(n)) or "--"
	end
	q = Safe.Text(q)
	return q and q ~= "" and Ink(q) or "--"
end
Page.Value = Value   -- (the tests)

-- a category's statistics, as the game's: a skipped one or one without an id left out
local function Statistics(id, into)
	local n = Num(Call(rawget(_G, "GetCategoryNumAchievements"), id)) or 0
	for i = 1, n do
		local q, skip, stat = Call(rawget(_G, "GetStatistic"), id, i)
		stat = Num(stat)
		local skipped = not Safe.IsSecret(skip) and skip   -- (a secret never tested)
		if stat and not skipped then
			local name = select(2, Call(rawget(_G, "GetAchievementInfo"), stat))
			into[#into + 1] = { index = #into + 1, kind = "stat", depth = 1, name = Safe.Text(name) or Unknown(),
				value = Value(q), lit = true }
		end
	end
end

-- the left page: the top categories, each one's sub-categories under it unless folded
local function ReadLeft()
	wipe(left)
	local shut = false
	for _, c in ipairs(order) do
		if c.depth == 1 then
			shut = folded[c.id] == true
			left[#left + 1] = { index = c.id, kind = "group", depth = 1, name = c.name, pick = true,
				noFold = #c.kids == 0, collapsed = shut }
		elseif not shut then
			left[#left + 1] = { index = c.id, kind = "cat", depth = min(c.depth, 3), name = c.name, pick = true }
		end
	end
end

-- the right page: the picked category's statistics, then every category under it (its sub-categories and theirs, in
-- the game's order) on the small plate with its own
local function ReadLines()
	wipe(lines)
	local c = pick.id and cats[pick.id]
	if not c then
		return
	end
	Statistics(c.id, lines)
	local function Under(cat)
		for _, id in ipairs(cat.kids) do
			local kid = cats[id]
			lines[#lines + 1] = { index = #lines + 1, kind = "sub", depth = 1, name = kid.name, noFold = true,
				headX = TEXT_X }
			Statistics(id, lines)
			Under(kid)
		end
	end
	Under(c)
end

--------------------------------------------------------------------------------
-- the two lists (the book's fold list) and the name plate
--------------------------------------------------------------------------------

local L, R
local P = {}
Page.parts = P   -- (the tests and the dumps)

local function DrawName()
	local c = pick.id and cats[pick.id]
	if c then
		P.name:SetText(c.name)
		Book.Fit(P.name, U(NAME[3] - NAME[1] - 12))
		Book.Carve(P.carving, c.name, NAME_X)
	else
		P.name:Hide()
		P.carved:Hide()
	end
end

local function Update()
	ReadTree()
	-- (the first category picked when none is, or the picked one left the list)
	if not (pick.id and cats[pick.id]) then
		pick.id = order[1] and order[1].id or nil
		R.Reset()
	end
	ReadLeft()
	ReadLines()
	L.Draw()
	R.Draw()
	DrawName()
end
Page.Update = Update

local function Pick(d)
	if pick.id ~= d.index then
		pick.id = d.index
		R.Reset()
		ReadLines()
		R.Draw()
		DrawName()
	end
end

local function Fold(d)
	folded[d.index] = not folded[d.index] or nil
	ReadLeft()
	L.Draw()
end

local function Extras(r)
	local c = r.content
	r.value = Book.Text(c, "GameFontHighlight", "ink")
	r.value:SetJustifyH("RIGHT")
	r.value:SetWordWrap(false)
	r.value:SetPoint("RIGHT", c, "TOPLEFT", U(VALUE_X1), -U(ROW_H / 2))
end

-- a line: its value at the right, its name up to it (a long value leaves the name its room)
local function DrawExtras(r, d)
	local line = d.kind == "stat"
	r.value:SetShown(line)
	if line then
		r.value:SetText(d.value)
		local stop = VALUE_X1 - (Num(r.value:GetStringWidth()) or 0) / U(1) - NAME_GAP
		Book.Rect(r.ink, TEXT_X, 0, max(stop, TEXT_X + NAME_MIN), ROW_H, r.content)
	end
end

L = Tree.New({
	data = left,
	Selected = function()
		return pick.id or 0
	end,
	Pick = Pick,
	Fold = Fold,
	nudge = true,      -- (the game's rows: pressed, their content 1 px right and down)
	goldPick = true,   -- (a picked top category: its name in the picked colour)
	tips = true,
})

R = Tree.New({
	data = lines,
	box = LINES,
	Selected = function()
		return 0
	end,
	Pick = function() end,
	Fold = function() end,
	Extras = Extras,
	DrawExtras = DrawExtras,
	nudge = true,
	tips = true,
})
Page.list, Page.lines = L, R   -- (the tests and the dumps)
-- (the pad, BookPad: the first stop the picked category, else the top one; A nothing on a statistic's line)
Page.PadFirst, Page.PadKeys = L.PadFirst, R.PadKeys

--------------------------------------------------------------------------------
-- the page's life
--------------------------------------------------------------------------------

function Page.Build(holder)
	L.Build(holder)
	R.Build(holder)
	P.name = Book.Text(holder, "Fancy20Font", "engraved")
	Book.Rect(P.name, NAME[1], NAME[2], NAME[3], NAME[4])
	P.name:SetJustifyH("CENTER")
	P.name:SetJustifyV("MIDDLE")
	P.name:SetWordWrap(false)
	P.carving = Book.Carving(holder, CARVED, P.name)
	P.carved = P.carving.art
end

Page.EVENTS = { "CRITERIA_UPDATE", "UNIT_NAME_UPDATE", "PLAYER_PVP_RANK_CHANGED" }

function Page.Wants(event, unit)
	if event == "UNIT_NAME_UPDATE" or event == "PLAYER_PVP_RANK_CHANGED" then
		if unit and unit ~= "player" and event == "UNIT_NAME_UPDATE" then
			return nil
		end
		return "name"
	end
	return "list"
end

function Page.Refresh(what)
	if what == "all" or what.list then
		Update()
	end
	if what == "all" or what.name then
		Book.UpdateName()
	end
end

function Page.OnShow()
	Page.Refresh("all")
end

function Page.OnHide()
	L.hovered, R.hovered = nil, nil
end
