--------------------------------------------------------------------------------
-- MelloUI Book - the Skills page
--
-- (2.1.116; docs/plans/book-skills.md, its parity list docs/plans/book-character-parity.md section D) The user,
-- 2026-12-04: "Onto Skills now", then of the sketch: "Build it". The game's Skills window (Camelot SkillsFrame.lua /
-- .xml and the Character window's side pane) on the book's Skills spread: the Reputation spread (skills.tga: its two
-- pages, the right page's checkboxes painted out, the third ribbon lit), the list on the left, the picked skill on the
-- right.
--
--   The list (the book's fold list, BookTree.lua): the game's skill lines that have no parent line (a profession's own
--     lines never listed), the Class Skills category hidden; a group (its plate and fold button: a click folds it), a
--     sub-group (its fold button and a bar of its own; a click folds it, lit under the pointer), a skill (its name and
--     its bar). Every bar blue, its "rank / max" always on it, "(+mod)" in green; Defense's modifier the player's own
--     (UnitDefenseSkill). A press nudges a row's name and bar, as the game's. No sound anywhere.
--   The details: the picked skill's name (carved in the parchment, else engraved), its bar, its description; a weapon skill's lines against an enemy of your
--     level and against a raid boss (hit and crit by the weapon skill against the expected defense, and a melee
--     weapon's glancing blows), the game's own words and sums. Nothing picked: the game's prompt.
--   Its life: built on its first show; heard only while it shows; the first skill picked as it shows when none is
--     (the game's SelectFirstSkillIfNoneSelected); the game keeps its pick when the window hides, and so does the book.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Book = MelloUI.Book
local Tree = Book.Tree
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "skills", art = "skills" }
Book.Pages = Book.Pages or {}
Book.Pages.skills = Page

local max, min, format = math.max, math.min, string.format

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background: skills.tga, the Reputation
-- spread's right page: its name plate and wide bar in the same places) and the game's rules
--------------------------------------------------------------------------------

local NAME = { 795, 241, 1224, 283 }   -- (the picked skill's name: carved, else engraved live)
local BIG = { 812, 371, 1206, 400 }
local DESC_X, DESC_Y, DESC_W = 792, 465, 440
-- the picked skill's name carved in the parchment where the game's dark plate was (plates_paint_out.py painted it
-- out; the user, 2026-12-05: "In the Reputation and Skills tab in the Charater pane, i also want these to be
-- engraved"): ChatGPT's carvings the Spellbook's way, one cell each in skills_names.tga
-- (book_spec_titles/cut_plates.py, Book.Carving); a name without one (another language, a skill Forever adds)
-- engraved live in NAME
local NAME_X = 1009.5   -- (the old plate's middle: the Spellbook names' notch)
local CARVED = { file = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\skills_names.tga", w = 2048, h = 512,
	y = 237, cellH = 62, cells = {
		["Alchemy"] = { 434, 384, 207, -103.5 }, ["Axes"] = { 1580, 448, 115, -57.5 },
		["Blacksmithing"] = { 1709, 192, 315, -157.5 }, ["Bows"] = { 1453, 448, 125, -62.5 },
		["Cloth"] = { 1316, 448, 135, -67.5 }, ["Comprehension"] = { 1045, 192, 337, -168.5 },
		["Cooking"] = { 1055, 384, 195, -97.5 }, ["Crossbows"] = { 1066, 320, 239, -119.5 },
		["Daggers"] = { 1445, 384, 187, -93.5 }, ["Defense"] = { 1634, 384, 187, -93.5 },
		["Enchanting"] = { 809, 320, 255, -127.5 }, ["Engineering"] = { 277, 320, 271, -135.5 },
		["First Aid"] = { 219, 384, 213, -106.5 }, ["Fishing"] = { 0, 448, 181, -90.5 },
		["Fist Weapons"] = { 624, 256, 299, -149.5 }, ["Galestrider Riding"] = { 0, 192, 351, -175.5 },
		["Guns"] = { 1925, 64, 119, -59.5 }, ["Herbalism"] = { 1548, 320, 233, -116.5 },
		["Horse Riding"] = { 925, 256, 283, -141.5 }, ["Kodo Riding"] = { 1210, 256, 277, -138.5 },
		["Language: Common"] = { 778, 64, 381, -190.5 }, ["Language: Darnassian"] = { 816, 0, 399, -199.5 },
		["Language: Demon Tongue"] = { 0, 0, 411, -205.5 }, ["Language: Draconic"] = { 0, 128, 379, -189.5 },
		["Language: Dwarven"] = { 393, 64, 383, -191.5 }, ["Language: Gnomish"] = { 381, 128, 379, -189.5 },
		["Language: Gutterspeak"] = { 1217, 0, 397, -198.5 }, ["Language: Old Tongue"] = { 0, 64, 391, -195.5 },
		["Language: Orcish"] = { 353, 192, 345, -172.5 }, ["Language: Taurahe"] = { 1139, 128, 371, -185.5 },
		["Language: Thalassian"] = { 1161, 64, 381, -190.5 }, ["Language: Titan"] = { 1384, 192, 323, -161.5 },
		["Language: Troll"] = { 0, 256, 315, -157.5 }, ["Leather"] = { 1823, 384, 183, -91.5 },
		["Leatherworking"] = { 700, 192, 343, -171.5 }, ["Lockpicking"] = { 1489, 256, 275, -137.5 },
		["Maces"] = { 1167, 448, 147, -73.5 }, ["Mail"] = { 1697, 448, 111, -55.5 },
		["Mechanostrider Piloting"] = { 413, 0, 401, -200.5 }, ["Mining"] = { 366, 448, 167, -83.5 },
		["Plate Mail"] = { 1307, 320, 239, -119.5 }, ["Poisons"] = { 183, 448, 181, -90.5 },
		["Polearms"] = { 850, 384, 203, -101.5 }, ["Ram Riding"] = { 550, 320, 257, -128.5 },
		["Raptor Riding"] = { 317, 256, 305, -152.5 }, ["Riding"] = { 535, 448, 163, -81.5 },
		["Shield"] = { 1016, 448, 149, -74.5 }, ["Skinning"] = { 643, 384, 205, -102.5 },
		["Staves"] = { 865, 448, 149, -74.5 }, ["Swords"] = { 1869, 128, 169, -84.5 },
		["Tailoring"] = { 1783, 320, 219, -109.5 }, ["Thrown"] = { 1252, 384, 191, -95.5 },
		["Tiger Riding"] = { 1766, 256, 275, -137.5 }, ["Two-Handed Axes"] = { 1512, 128, 355, -177.5 },
		["Two-Handed Maces"] = { 762, 128, 375, -187.5 }, ["Two-Handed Swords"] = { 1544, 64, 379, -189.5 },
		["Unarmed"] = { 0, 384, 217, -108.5 }, ["Undead Horsemanship"] = { 1616, 0, 395, -197.5 },
		["Wands"] = { 700, 448, 163, -81.5 }, ["Wolf Riding"] = { 0, 320, 275, -137.5 },
	} }
local DESC_LINES, WEAPON_DESC_LINES = 8, 3   -- (the game's description box: 120 high, 40 for a weapon skill)

-- (SkillsFrame.lua) a skill level is 5 ranks; the expected skill of an enemy of your level and of a raid boss (3
-- levels above); the hidden categories; Defense; the weapon skill lines (true: ranged)
local RANKS_PER_LEVEL = 5
local SAME_LEVEL, BOSS_LEVEL = 0, 3
local HIDDEN = { [7] = true }   -- Class Skills
local DEFENSE = 95
local WEAPONS = {
	[43] = false, [44] = false, [45] = true, [46] = true, [54] = false, [55] = false, [136] = false, [160] = false,
	[172] = false, [173] = false, [176] = true, [226] = true, [228] = true, [229] = false, [162] = false,
	[3014] = false,
}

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
	local ok, a, b, c, d, e = pcall(fn, ...)
	if ok then
		return a, b, c, d, e
	end
	return nil
end

local function SK()
	return rawget(_G, "C_SkillInfo") or {}
end

-- the game's colour codes in a text turned to ink for the parchment (its white words dark)
local function Ink(s)
	local QI = MelloUI.QuestInk
	return QI and QI.InkCodes and QI.InkCodes(s) or s
end

--------------------------------------------------------------------------------
-- the data: the game's own reads and its rules
--------------------------------------------------------------------------------

local data = {}            -- the rows: { index, id, name, kind, depth, collapsed, bar, pick, folds, lit }
local needsPick = false    -- the first skill to be picked as the page shows

local function Read(index)
	local info = Call(SK().GetSkillLineInfo, index)
	return type(info) == "table" and info or nil
end

-- (the game's Update filter and ShouldShowSkillLine: a line with no parent line, not of a hidden category -- a
-- group by its own id, a line by its category)
local function Listed(info)
	if not info or Num(info.parentSkillLineID) ~= 0 then
		return false
	end
	if info.isHeader then
		return not HIDDEN[Num(info.skillID) or 0]
	end
	return not HIDDEN[Num(info.skillLineCategoryID) or 0]
end

-- the list's modifier: Defense's is the player's own (UnitDefenseSkill), every other line's its own
local function ModifierOf(info)
	if Num(info.skillID) == DEFENSE then
		local _, mod = Call(rawget(_G, "UnitDefenseSkill"), "player")
		return Num(mod) or 0
	end
	return Num(info.modifier) or 0
end

-- the game's bar (InitializeBarForStandardSkill): rank of max, blue, "rank / max" or "rank (+mod) / max" with the
-- modifier in green
local function BarOf(info, mod)
	local rank, top = Num(info.rank), Num(info.maxRank)
	local colour = rawget(_G, "RARE_BLUE_COLOR")
	if not (rank and top) then
		return { frac = 0, text = "?", colour = colour }
	end
	local text
	if mod == 0 then
		text = rank .. " / " .. top
	else
		text = rank .. " |cnPURE_GREEN_COLOR:(+" .. mod .. ")|r / " .. top
	end
	return { frac = top ~= 0 and max(0, min(1, rank / top)) or 0, text = text, colour = colour }
end

-- a row: a group (isHeader, not isChild) folds by its whole row; a sub-group (isHeader and isChild) has a bar and
-- folds by its whole row, lit under the pointer; a skill (under a sub-group: isChild) is picked by a click
local function RowOf(index, info)
	local d = { index = index, id = Num(info.skillID) or 0, name = Safe.Text(info.name) or "",
		collapsed = info.isCollapsed == true }
	if info.isHeader and not info.isChild then
		d.kind, d.depth, d.folds = "group", 1, true
	elseif info.isHeader then
		d.kind, d.depth, d.folds, d.lit = "sub", 2, true, true
		d.bar = BarOf(info, ModifierOf(info))
	else
		d.kind, d.depth, d.pick = "skill", info.isChild and 3 or 2, true
		d.bar = BarOf(info, ModifierOf(info))
	end
	return d
end

local function ReadAll()
	wipe(data)
	for index = 1, Num(Call(SK().GetNumSkillLines)) or 0 do
		local info = Read(index)
		if Listed(info) then
			data[#data + 1] = RowOf(index, info)
		end
	end
end

local function Selected()
	return Num(Call(SK().GetSelectedSkill)) or 0
end

local function Select(index)
	Call(SK().SetSelectedSkill, index or 0)
end

-- (the game's SelectFirstSkillIfNoneSelected: the pick kept when it is a skill, else the first listed skill)
local function PickFirst()
	local sel = Selected()
	if sel > 0 then
		local info = Read(sel)
		if info and not info.isHeader then
			return
		end
	end
	for index = 1, Num(Call(SK().GetNumSkillLines)) or 0 do
		local info = Read(index)
		if info and not info.isHeader and Listed(info) then
			Select(index)
			return
		end
	end
end

Page.Data = data   -- (the tests and the dumps)

--------------------------------------------------------------------------------
-- a weapon skill's lines (SkillDetailFrameMixin:AddWeaponSkillRows): its skill (rank and modifier) against the
-- expected skill of an enemy of your level and of a raid boss
--------------------------------------------------------------------------------

local function Expected(levels)
	local level = Num(Call(rawget(_G, "UnitLevel"), "player"))
	return level and (level + levels) * RANKS_PER_LEVEL or nil
end

-- (the game's: hit, avoiding dodge and parry, and crit move alike, 0.04 % a point of difference)
local function Chance(levels, skill)
	local expected = Expected(levels)
	return expected and (expected - skill) * -0.04 or nil
end

-- (the game's FormatSignedPercent: two places, a plus before a gain, never "-0.00%")
local function Signed(v)
	if v == 0 then
		v = 0
	end
	local s = format("%.2f%%", v)
	return v > 0 and "+" .. s or s
end

local function Percent(v)
	return v and format("%.0f%%", v * 100) or "?"
end

local function Say(fmt, ...)
	local ok, s = pcall(format, fmt, ...)
	return ok and s or ""
end

-- the two lines' bodies (nil: not a weapon skill, or the level or the rank not to be read)
local function WeaponLines(info)
	local ranged = WEAPONS[Num(info.skillID) or 0]
	local rank = Num(info.rank)
	if ranged == nil or not rank then
		return nil
	end
	local skill = rank + (Num(info.modifier) or 0)
	local same, boss = Chance(SAME_LEVEL, skill), Chance(BOSS_LEVEL, skill)
	if not (same and boss) then
		return nil
	end
	local hitCrit = "Chance to Hit: %s\n\nChance to Critically Hit: %s"
	local melee = "Chance to Hit, and to avoid being Dodged or Parried: %s\n\nChance to Critically Hit: %s"
	local sameText = ranged and Say(G("WEAPON_SKILL_DETAIL_SAME_LEVEL_RANGED", hitCrit), Signed(same), Signed(same))
		or Say(G("WEAPON_SKILL_DETAIL_SAME_LEVEL", melee), Signed(same), Signed(same))
	local bossText
	if ranged then
		bossText = Say(G("WEAPON_SKILL_DETAIL_BOSS_RANGED", hitCrit), Signed(boss), Signed(boss))
	else
		local defense = Expected(BOSS_LEVEL)
		local chance = Num(Call(rawget(_G, "GetGlancingBlowChance"), skill, defense))
		local penalty = Num(Call(rawget(_G, "GetGlancingBlowPenalty"), skill, defense))
		bossText = Say(G("WEAPON_SKILL_DETAIL_BOSS", melee .. "\n\nGlancing Blows occur %s of the time and deal %s less damage"),
			Signed(boss), Signed(boss), Percent(chance), Percent(penalty))
	end
	-- (the game's blank line between the parts closed to the lines' own spacing: the page has room for both lines
	-- under a short description)
	return (sameText:gsub("\n\n", "\n")), (bossText:gsub("\n\n", "\n"))
end
Page.WeaponLines = WeaponLines   -- (the tests)

--------------------------------------------------------------------------------
-- the rows: the book's fold list
--------------------------------------------------------------------------------

local L
local DrawDetails

local function Update()
	ReadAll()
	L.Draw()
end
Page.Update = Update

-- (the game's: no sound for a fold or a pick)
local function Fold(d)
	if d.collapsed then
		Call(SK().ExpandSkillHeader, d.index)
	else
		Call(SK().CollapseSkillHeader, d.index)
	end
	Update()
end

L = Tree.New({
	data = data,
	Selected = Selected,
	Pick = function(d)
		Select(d.index)
	end,
	Fold = Fold,
	nudge = true,
	OnDraw = function()
		DrawDetails()
	end,
})
Page.list = L   -- (the tests and the dumps)
Page.PadFirst = L.PadFirst   -- (the pad's first stop, BookPad: the picked row, else the top one)

--------------------------------------------------------------------------------
-- the picked skill (the game's SkillDetailFrame): name, bar, description, a weapon skill's two lines
--------------------------------------------------------------------------------

local nameText, carving, bigFill, bigText, desc
local heads, bodies = {}, {}   -- [1] against an enemy of your level, [2] against a raid boss
local HEADS = { { "WEAPON_SKILL_DETAIL_SAME_LEVEL_HEADER", "Equal-Level Enemy" },
	{ "WEAPON_SKILL_DETAIL_BOSS_HEADER", "Against Raid Bosses" } }

local function BuildDetails(holder)
	nameText = Book.Text(holder, "Fancy20Font", "engraved")
	Book.Rect(nameText, NAME[1], NAME[2], NAME[3], NAME[4])
	nameText:SetJustifyH("CENTER")
	nameText:SetJustifyV("MIDDLE")
	nameText:SetWordWrap(false)
	carving = Book.Carving(holder, CARVED, nameText)
	bigFill = Tree.Atlas(holder, "fill", "ARTWORK", 1)
	bigText = Book.Text(holder, "GameFontHighlight", "plate")
	Book.Rect(bigText, BIG[1], BIG[2], BIG[3], BIG[4])
	bigText:SetJustifyH("CENTER")
	bigText:SetJustifyV("MIDDLE")
	desc = Book.Text(holder, "GameFontHighlight", "ink")
	desc:SetPoint("TOPLEFT", Book.frame, "TOPLEFT", U(DESC_X), -U(DESC_Y))
	desc:SetWidth(U(DESC_W))
	desc:SetJustifyH("LEFT")
	desc:SetJustifyV("TOP")
	desc:SetWordWrap(true)
	local above = desc
	for i = 1, 2 do
		local h = Book.Text(holder, "GameFontNormal", "ink")
		h:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -U(i == 1 and 16 or 22))
		h:SetWidth(U(DESC_W))
		h:SetJustifyH("LEFT")
		local b = Book.Text(holder, "GameFontHighlight", "ink")
		b:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -U(8))
		b:SetWidth(U(DESC_W))
		b:SetJustifyH("LEFT")
		b:SetJustifyV("TOP")
		b:SetWordWrap(true)
		if b.SetSpacing then
			b:SetSpacing(U(4))
		end
		heads[i], bodies[i] = h, b
		above = b
	end
	Page.parts = { name = nameText, carved = carving.art, bar = bigText, fill = bigFill, desc = desc, heads = heads, bodies = bodies }
end

function DrawDetails()
	local sel = Selected()
	local info = sel > 0 and Read(sel) or nil
	local lines
	if info and not info.isHeader then
		nameText:SetText(Safe.Text(info.name) or "")
		Book.Fit(nameText, U(NAME[3] - NAME[1] - 12))
		Book.Carve(carving, Safe.Text(info.name), NAME_X)
		-- (the game's details: the line's own modifier, Defense's too)
		local b = BarOf(info, Num(info.modifier) or 0)
		Tree.Fill(bigFill, BIG[1], BIG[2], BIG[3], BIG[4], b.frac, b.colour)
		bigText:SetText(b.text)
		lines = { WeaponLines(info) }
		if desc.SetMaxLines then
			desc:SetMaxLines(lines[1] and WEAPON_DESC_LINES or DESC_LINES)
		end
		desc:SetText(Safe.Text(info.description) or "")
	else
		-- (the game's empty pane: its prompt, no bar)
		nameText:SetText("")
		Book.Carve(carving, nil, NAME_X)
		bigFill:Hide()
		bigText:SetText("")
		desc:SetText(G("SKILL_DETAIL_SELECT_PROMPT", "Select a skill to view its details."))
		lines = {}
	end
	for i = 1, 2 do
		local body = lines[i]
		heads[i]:SetText(body and Ink(G(HEADS[i][1], HEADS[i][2])) or "")
		bodies[i]:SetText(body and Ink(body) or "")
		heads[i]:SetShown(body ~= nil)
		bodies[i]:SetShown(body ~= nil)
	end
end

--------------------------------------------------------------------------------
-- the page's life
--------------------------------------------------------------------------------

function Page.Build(holder)
	L.Build(holder)
	BuildDetails(holder)
end

-- (the game hears SKILL_LINES_CHANGED; the level and the gear move a weapon skill's lines and modifiers too)
Page.EVENTS = { "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "UNIT_NAME_UPDATE",
	"PLAYER_PVP_RANK_CHANGED" }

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
		if needsPick then
			needsPick = false
			PickFirst()
		end
		Update()
	end
	if what == "all" or what.name then
		Book.UpdateName()
	end
end

function Page.OnShow()
	needsPick = true
	Page.Refresh("all")
end

function Page.OnHide()
	L.hovered = nil
end
