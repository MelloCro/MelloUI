--------------------------------------------------------------------------------
-- MelloUI Book - the Quest Log window's Dungeon Info
--
-- (2.1.116; docs/plans/book-dungeoninfo.md) The user, 2026-12-06: "also make a ribbon for dungeon info and migrate it
-- aswell", then "A, list and dungeon" (Workspace/BuildData/output/book_questlog_sketch/dungeoninfo_sketch.py, the pick
-- page published as "Dungeon Info in the book: pick a layout"). MelloUI's Dungeon Info (MelloUI_DungeonInfo) on the
-- Quest Log's spread while the book stands in, the window's third ribbon, "dungeon" (BookQuestLog.lua: Page.SetView,
-- its ribbons, its list and its search). Dungeon Info's own engine (J.List, J.Quests, J.Drops, J.Tracked, J.Door; its
-- panel's Section, Where, Takeable, BestDrops, ItemTip, ItemModified, ItemLine, Chance, QuestLine, RouteToGiver, Door,
-- MineGroups, FindBoss; its trip's View, Act, ShowStop) drawn in the book's pieces (CLAUDE.md rule 5); beside the map
-- (DungeonInfoPanel.lua) while the book does not stand in.
--
--   The left page: "Dungeon Info", the chips Dungeons / Raids / My Items (N); the sections For your level (open),
--     Later, Earlier, Others, folding (all open while searching); each dungeon its name, "- zone, levels" under it,
--     its picture fading in at the right (fainter when not for your level), the quests to take and your starred items
--     on the picture's end. My Items: your stars by dungeon, each its slot, its name in its quality's ink, its boss; a
--     click its boss's page, Shift links, Ctrl tries on, the star takes it off. The banner's search: names, zones,
--     bosses and items.
--   The right page, the picked dungeon: its picture with "Dungeon - zone, levels" on it; Bosses (N), each with his best
--     three drops (Shift / Ctrl on one as an item's, a click his page); the trash's drops; Quests (N) with their states
--     (a click: Route to the giver). The foot: Show (the map at its door), Route, Pick Up Quests (N) (the trip), Story
--     (Spoken), Floor Plan (the map at its plan).
--   A boss's page: the back plate (his dungeon), "Boss N of M", the picture, Loot (N): each drop's slot, its name in its
--     quality's ink, its kind and level, its chance, its star; the clicks' hint. The foot: Back, Story.
--   The trip's page (Pick Up Quests): its line, its stops (a click: the map at it). The foot: Back, Skip This Stop,
--     End The Trip.
--   Dungeon Info off: no ribbon. Its openers go through DungeonInfo.lua's J.Open (Book.OpenDungeon first).
--   With a pad: A picks, X stars an item; LB / RB the ribbons (BookQuestLog.lua).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Book = MelloUI.Book
local W = MelloUI.Widgets
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Dungeon Info)")
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = Book.Pages and Book.Pages.questlog
if not (Page and Page.Views) then
	return
end

local max, min = math.max, math.min
local U = function(px)
	return Book.U(px)
end

local V = { rows = {}, search = nil, tab = "dungeons", inst = nil, boss = nil, item = nil, page = "inst",
	folds = { {}, {}, {} } }   -- (the sections' folds: dungeons, raids, My Items' dungeons)
Page.DI = V
Page.Views.dungeon = V   -- (the window's views: BookQuestLog.lua)
local P = { heads = {}, paras = {}, bosses = {}, quests = {}, items = {}, stops = {}, feet = {}, chips = {} }
V.parts = P

local function DI()
	local J = rawget(MelloUI, "DungeonInfo")
	return (type(J) == "table" and J.List and type(J.Panel) == "table" and J.Panel.CutPicture) and J or nil
end

-- Dungeon Info there and on (its ribbon shown)
function V.Available()
	local J = DI()
	return J ~= nil and type(J.M) == "table" and J.M.isEnabled and true or false
end

--------------------------------------------------------------------------------
-- where things are (picture px of the trimmed 1469 x 1002 background; the sketch's places)
--------------------------------------------------------------------------------

local EMBLEM = "Interface\\LFGFrame\\LFGIcon-"
local WELL, FRAME_W, FRAME_H = { 8, 6, 80, 75 }, 87, 78   -- (the Spellbook's slot frame, when its L does not say)
local FADE_MID, FADE_V = 0.4, 0.3125   -- (the soft shade's flat middle and its rising part: DungeonInfoPanel.lua's)
local HOVER_A = 0.6
local CLEAR = CreateColor and CreateColor(1, 1, 1, 0)
local WHOLE = CreateColor and CreateColor(1, 1, 1, 1)
local CHIPS = { "dungeons", "raids", "mine" }
local VL = {
	-- (the three as wide: 150 is the painted plate's own width, the user: "the dungeons button looks good")
	CHIPS = { dungeons = { 136, 304, 286, 344 }, raids = { 298, 304, 448, 344 }, mine = { 460, 304, 610, 344 } },
	-- a list row: its name's line (the picked band), "- zone, levels" under it, the picture at its right end
	ROW_H = 58, BAND = 32, INK_X = 14, WHERE_X = 20, WHERE_Y = 28, LINE = 20, INK_END = 136,
	PIC_W = 190, PIC_R = 6, PIC_Y = 3, PIC_B = 55, PIC_FADE = 0.45, LATER_A = 0.55,
	-- the stars (the stamped emblems): the list's count mark, the item rows' button and its light, a starred drop's mark
	MARK = 20, STAR = 20, MARKS_R = 12, COUNT_W = 30, ARROW = 16,
	ITEM_ICON = 34, ITEM_X = 10, ITEM_Y = 9, ITEM_INK = 56, ITEM_WHERE = 60, STAR_BTN = 26, STAR_LIT = 0.35,
	DROP_STAR = 14,
	-- the right page
	PAGE = { 784, 346, 1244, 828 },
	PIC_H = 84, BOSS_PIC_H = 70, RIM = 2, SUB_H = 26, FALL = 40, HEAD_H = 26,
	BOSS_STEP = 28, DROP = 24, DROP_PITCH = 32, NUM_X = 12, NAME_X = 32,
	QUEST_STEP = 26, QUEST_ICON = 20, WORD_W = 170,
	LOOT_STEP = 58, LOOT_ROW = 52, LOOT_ICON = 40, LOOT_INK = 62, CHANCE_W = 70,
	STOP_STEP = 40, BACK_W = 214, BACK_H = 30, TIME_W = 70,
	FOOT = {
		inst = { { "show", 74 }, { "route", 74 }, { "quests", 138 }, { "story", 74 }, { "plan", 88 } },
		boss = { { "back", 100 }, { "story", 100 } },
		trip = { { "back", 90 }, { "skip", 150 }, { "stop", 150 } },
	},
	FOOT_GAP = 20,
}
V.L = VL   -- (the tests)

local TEXT = {
	name = "Dungeon Info", back = "Back", floorPlan = "Floor Plan",
	tabs = { dungeons = "Dungeons", raids = "Raids", mine = "My Items" },
	tabTips = { dungeons = "Every dungeon, by your level.", raids = "Every raid, by your level.",
		mine = "The items you starred, by dungeon. A loot roll marks them when one drops." },
	mineN = "My Items (%d)",
	backTip = "Back to its dungeon's page.",
	floorPlanTip = "MelloUI's map opens at its floor plan.",
	floorPlanNone = "No floor plan of it on MelloUI's map.",
	storyNone = "Spoken has no story of it to tell.",
	hint = "Shift-click: link it   Ctrl-click: try it on   the star: your list",
	bossTip = "Click: what he drops", mineTip = "Click: its boss's page",
	noMatch = "Nothing matches the search.",
	details = "Details", loot = "Loot", route = "Route",
}
V.TEXT = TEXT

-- Dungeon Info's own words (its panel's TEXT), in MelloUI's language
local function DT(key)
	local J = DI()
	local t = J and J.Panel.TEXT
	return W.Tr(t and t[key] or key)
end

local function Kit()
	return Page.Kit
end

-- the right page's width (picture px)
local function PW()
	return VL.PAGE[3] - VL.PAGE[1]
end

function V.Name()
	return Tr(TEXT.name)
end

function V.OptionsTitle()
	return nil   -- (no options of its own: no cog)
end

function V.OptionRows()
	return {}
end

--------------------------------------------------------------------------------
-- the data: the dungeons by section (or your stars by dungeon) as the book's rows, the picked one
--------------------------------------------------------------------------------

local lists, matches, counts = {}, {}, {}
local scratch = {}   -- (J.Quality's item-only drop: reused)

local function Has(text, want)
	return type(text) == "string" and text:lower():find(want, 1, true) ~= nil
end

local function DropsMatch(J, boss, want)
	for _, d in ipairs(J.Drops(boss)) do
		if Has(J.ItemName(d.item, d.name), want) then
			return true
		end
	end
	return false
end

-- an instance found by the search: its name, its zone, a boss's name or a drop's (kept until the search changes)
local function InstMatches(J, inst, want)
	local hit = matches[inst]
	if hit ~= nil then
		return hit
	end
	hit = Has(J.Shown(inst), want) or Has(inst.name, want) or Has(J.Zone(inst), want)
	for _, boss in ipairs(inst.bosses) do
		if hit then
			break
		end
		hit = Has(J.BossShown(boss), want) or DropsMatch(J, boss, want)
	end
	if not hit and inst.trash then
		hit = DropsMatch(J, inst.trash, want)
	end
	matches[inst] = hit
	return hit
end

local function MineMatches(J, e, want)
	if not want then
		return true
	end
	return Has(J.ItemName(e.id, e.d and e.d.name), want) or (e.boss ~= nil and Has(J.BossShown(e.boss), want))
		or (e.inst ~= nil and Has(J.Shown(e.inst), want))
end

local function Row(n)
	local d = V.rows[n] or {}
	V.rows[n] = d
	d.view, d.di = "dungeon", true
	return d
end

local function Header(d, name, index, count, collapsed, fold)
	d.kind, d.depth, d.folds, d.pick, d.collapsed = "group", 1, true, nil, collapsed
	d.name, d.index, d.count, d.fold = name, index, tostring(count), fold
	d.inst, d.e, d.h, d.bandH, d.inkX, d.inkEnd = nil, nil, nil, nil, nil, nil
end

local function InstEntry(d, J, inst, near)
	d.kind, d.depth, d.folds, d.pick, d.collapsed = "di", 1, nil, true, nil
	d.inst, d.e, d.fold, d.count = inst, nil, nil, nil
	d.index = "d:" .. tostring(inst.key)
	d.name = J.Shown(inst)
	d.where = "- " .. J.Panel.Where(inst)
	d.near = near
	d.q, d.s = J.Panel.Takeable(inst), J.TrackedIn(inst)
	d.u = J.GearIn(inst)   -- (2.1.119: OneForAll's upgrades for you here; nil while still counting)
	d.h, d.bandH, d.inkX, d.inkEnd = VL.ROW_H, VL.BAND, VL.INK_X, Page.L.LIST.w - VL.INK_END
end

local function ItemEntry(d, J, e)
	d.kind, d.depth, d.folds, d.pick, d.collapsed = "diitem", 1, nil, true, nil
	d.inst, d.e, d.fold, d.count = e.inst, e, nil, nil
	d.index = "i:" .. tostring(e.id)
	d.name = J.ItemName(e.id, e.d and e.d.name)
	d.where = e.boss and ("- " .. J.BossShown(e.boss)) or nil
	scratch.item = e.id
	d.quality = J.Quality(e.d or scratch)
	d.h, d.bandH, d.inkX, d.inkEnd = VL.ROW_H, VL.BAND, VL.ITEM_INK, Page.L.LIST.w - VL.STAR_BTN - 20 - VL.ARROW - 4
end

-- My Items: your stars under their dungeons (Dungeon Info's MineGroups), the ones found nowhere last
local function ReadMine(J, want, n)
	local order, by = J.Panel.MineGroups()
	local folds = V.folds[3]
	for _, key in ipairs(order) do
		local count = 0
		for _, e in ipairs(by[key]) do
			if MineMatches(J, e, want) then
				count = count + 1
			end
		end
		if count > 0 then
			local fkey = key and key.key or "elsewhere"
			local collapsed = not want and folds[fkey] == true
			n = n + 1
			Header(Row(n), key and J.Shown(key) or DT("elsewhere"), "m:" .. tostring(fkey), count, collapsed, fkey)
			if not collapsed then
				for _, e in ipairs(by[key]) do
					if MineMatches(J, e, want) then
						n = n + 1
						ItemEntry(Row(n), J, e)
					end
				end
			end
		end
	end
	return n
end

-- the dungeons (or raids) under For your level, Later, Earlier, Others (Dungeon Info's sections); the first one there
-- open until you fold it, every one open while searching
local function ReadList(J, want, n)
	local kind = V.tab == "raids" and 2 or 1
	local all = J.List(kind, lists[kind])
	lists[kind] = all
	local level = Safe.Finite(UnitLevel("player")) or 1
	local Section = J.Panel.Section
	for sec = 1, 4 do
		counts[sec] = 0
	end
	local first
	for _, inst in ipairs(all) do
		if not want or InstMatches(J, inst, want) then
			local sec = Section(inst, level)
			counts[sec] = counts[sec] + 1
			first = first and min(first, sec) or sec
		end
	end
	local folds = V.folds[kind]
	for sec = 1, 4 do
		if counts[sec] > 0 then
			local collapsed = false
			if not want then
				if folds[sec] == nil then
					collapsed = sec ~= first
				else
					collapsed = folds[sec]
				end
			end
			n = n + 1
			Header(Row(n), DT(J.Panel.SECTIONS[sec]), "s:" .. sec, counts[sec], collapsed, sec)
			if not collapsed then
				for _, inst in ipairs(all) do
					if Section(inst, level) == sec and (not want or InstMatches(J, inst, want)) then
						n = n + 1
						InstEntry(Row(n), J, inst, sec == 1)
					end
				end
			end
		end
	end
	return n
end

local function Read()
	local J, rows = DI(), V.rows
	local n = 0
	if J then
		local want = V.search and V.search:lower() or nil
		if V.tab == "mine" then
			n = ReadMine(J, want, n)
		else
			n = ReadList(J, want, n)
		end
	end
	for k = n + 1, #rows do
		rows[k] = nil
	end
	-- nothing picked yet: the first dungeon shown
	if not V.inst and V.tab ~= "mine" then
		for _, d in ipairs(rows) do
			if d.inst then
				V.inst, V.boss, V.page = d.inst, nil, "inst"
				break
			end
		end
	end
	return rows
end
V.Read = Read

function V.Selected()
	if V.tab == "mine" then
		return V.item and ("i:" .. tostring(V.item)) or nil
	end
	return V.inst and ("d:" .. tostring(V.inst.key)) or nil
end

--------------------------------------------------------------------------------
-- the rows' own parts (on the Quest Log's list rows: Extras / DrawExtras call these)
--------------------------------------------------------------------------------

-- an icon of `size` px whose top left is at x, y, in the Spellbook's slot frame (its rim over it)
local function Slot(rim, icon, x, y, size, rel)
	local S = Kit().Spells()
	if not (S and S.InFrame) then
		Book.Rect(icon, x, y, x + size, y + size, rel)
		rim:Hide()
		return
	end
	local L = S.L or {}
	local w, fw, fh = L.WELL or WELL, L.FRAME_W or FRAME_W, L.FRAME_H or FRAME_H
	local kx, ky = size / (w[3] - w[1]), size / (w[4] - w[2])
	S.InFrame(rim, icon, x - w[1] * kx, y - w[2] * ky, x + (fw - w[1]) * kx, y + (fh - w[2]) * ky, rel)
	rim:Show()
end

local function StarWord(J, id)
	return DT(J.IsTracked(id) and "starOn" or "starOff")
end

local function ToggleStar(J, id)
	local on = not J.IsTracked(id)
	J.SetTracked(id, on)   -- (its bus: "dungeonInfo:tracked" reads the view again)
	MelloUI:PlayUISound(on and "check_on" or "check_off")
	return on
end

local function StarTip(self, J, id)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(StarWord(J, id))
	Book.TipLine(DT("starTip"))
	if J.Wished(id) then
		Book.TipLine(DT("wished"))   -- (2.1.119: on OneForAll's wishlist too)
	end
	GameTooltip:Show()
end

-- the favourite star: the book's own stamped emblem, grey when not starred, gold when starred (pick C, the user
-- 2026-12-06: "1 gray when not favorited, and 1 golden when favorited"; one file, Tools/make_book_stars.py)
local STARS = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\stars.tga"

local function Star(tex, on)
	tex:SetTexture(STARS)
	tex:SetTexCoord(on and 0.5 or 0, on and 1 or 0.5, 0, 1)
end
V.Star = Star   -- (the tests)

-- the star as a button (an item's row, My Items): its emblem, the same emblem lit under the mouse
local function StarButton(parent, onClick, onEnter)
	local b = CreateFrame("Button", nil, parent)
	b.tex = b:CreateTexture(nil, "ARTWORK")
	b.tex:SetAllPoints()
	b.hl = b:CreateTexture(nil, "HIGHLIGHT")
	b.hl:SetAllPoints()
	b.hl:SetBlendMode("ADD")
	b.hl:SetAlpha(VL.STAR_LIT)
	Perf.SetScript(b, "OnClick", onClick)
	Perf.SetScript(b, "OnEnter", onEnter)
	Perf.SetScript(b, "OnLeave", GameTooltip_Hide)
	local Pad = rawget(MelloUI, "Gamepad")
	if Pad and Pad.Skip then
		Pad.Skip(b)   -- (the pad's X stars: no stop of its own beside the row)
	end
	return b
end

local function SetStar(b, on)
	Star(b.tex, on)
	Star(b.hl, on)
end

-- (2.1.119) an item's star: gold while yours or on OneForAll's wishlist (only there: fainter)
local function SetStarOf(b, J, id)
	local mine = J.IsTracked(id)
	SetStar(b, mine or J.Wished(id))
	b.tex:SetAlpha((mine or not J.Wished(id)) and 1 or 0.6)
end

local function RowStar_OnClick(self)
	local J, d = DI(), self:GetParent().data
	if J and d and d.e then
		ToggleStar(J, d.e.id)
		SetStarOf(self, J, d.e.id)
		StarTip(self, J, d.e.id)
	end
end

local function RowStar_OnEnter(self)
	local J, d = DI(), self:GetParent().data
	if J and d and d.e then
		StarTip(self, J, d.e.id)
	end
end

local function Text(parent, font, justify)
	local fs = Book.Text(parent, font, "ink")
	fs:SetJustifyH(justify or "LEFT")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

function V.Extras(r)
	local q = {}
	q.picL = r:CreateTexture(nil, "BACKGROUND", nil, 3)   -- (over the picked band, under the row's words)
	q.picR = r:CreateTexture(nil, "BACKGROUND", nil, 3)
	q.where = Text(r.content, "GameFontHighlightSmall")
	q.qmark = r.content:CreateTexture(nil, "ARTWORK", nil, 3)
	W.Icon(q.qmark, "quest_mark")
	q.qn = Text(r.content, "GameFontNormal", "RIGHT")
	q.star = r.content:CreateTexture(nil, "ARTWORK", nil, 3)
	Star(q.star, true)
	q.sn = Text(r.content, "GameFontNormal", "RIGHT")
	q.icon = r.content:CreateTexture(nil, "ARTWORK", nil, 1)
	q.rim = r.content:CreateTexture(nil, "ARTWORK", nil, 2)
	q.starB = StarButton(r, RowStar_OnClick, RowStar_OnEnter)
	-- (2.1.119) OneForAll's arrows: an instance's upgrades (with their count), an item's own
	q.upmark = r.content:CreateTexture(nil, "ARTWORK", nil, 3)
	q.un = Text(r.content, "GameFontNormal", "RIGHT")
	q.up = r.content:CreateTexture(nil, "ARTWORK", nil, 3)
	r.di = q
end

-- the dungeon's picture at the row's right end, clear at its left and whole from PIC_FADE across; false for none
local function LayPicture(q, r, J, inst, near)
	local LW = Page.L.LIST.w
	local x0, x1, y0, y1 = LW - VL.PIC_R - VL.PIC_W, LW - VL.PIC_R, VL.PIC_Y, VL.PIC_B
	if not J.Panel.CutPicture(q.picL, inst, VL.PIC_W, y1 - y0) then
		return false
	end
	local ulx, uly, _, lly, urx = q.picL:GetTexCoord()
	ulx, uly, lly, urx = Safe.Finite(ulx), Safe.Finite(uly), Safe.Finite(lly), Safe.Finite(urx)
	local xm = x0 + VL.PIC_W * VL.PIC_FADE
	if ulx and uly and lly and urx then
		local um = ulx + (urx - ulx) * VL.PIC_FADE
		q.picL:SetTexCoord(ulx, um, uly, lly)
		q.picR:SetTexture(inst.pic)
		q.picR:SetTexCoord(um, urx, uly, lly)
		Book.Rect(q.picL, x0, y0, xm, y1, r)
		Book.Rect(q.picR, xm, y0, x1, y1, r)
		q.picR:Show()
	else
		Book.Rect(q.picL, x0, y0, x1, y1, r)
		q.picR:Hide()
	end
	if q.picL.SetGradient and CLEAR then
		pcall(q.picL.SetGradient, q.picL, "HORIZONTAL", CLEAR, WHOLE)
	end
	local a = near and 1 or VL.LATER_A
	q.picL:SetAlpha(a)
	q.picR:SetAlpha(a)
	q.picL:Show()
	return true
end

local function CountInk(fs, light)
	if light then
		Book.Light(fs, "plate")
	else
		Book.Ink(fs, "text")
	end
end

-- the quests to take and your starred items, right-aligned on the picture's end (as the column's band)
local function LayMarks(q, r, d, light)
	local x, cy = Page.L.LIST.w - VL.MARKS_R, VL.ROW_H / 2
	local s, n = d.s or 0, d.q or 0
	q.star:SetShown(s > 0)
	q.sn:SetShown(s > 0)
	if s > 0 then
		Book.Rect(q.star, x - VL.STAR, cy - VL.STAR / 2, x, cy + VL.STAR / 2, r.content)
		Book.Rect(q.sn, x - VL.STAR - 4 - VL.COUNT_W, cy - 10, x - VL.STAR - 4, cy + 10, r.content)
		q.sn:SetText(s)
		CountInk(q.sn, light)
		x = x - VL.STAR - 8 - VL.COUNT_W
	end
	q.qmark:SetShown(n > 0)
	q.qn:SetShown(n > 0)
	if n > 0 then
		Book.Rect(q.qmark, x - VL.MARK, cy - VL.MARK / 2, x, cy + VL.MARK / 2, r.content)
		Book.Rect(q.qn, x - VL.MARK - 4 - VL.COUNT_W, cy - 10, x - VL.MARK - 4, cy + 10, r.content)
		q.qn:SetText(n)
		CountInk(q.qn, light)
		x = x - VL.MARK - 8 - VL.COUNT_W
	end
	-- (2.1.119) OneForAll's upgrades for you here, left of the rest
	local u = d.u or 0
	q.un:SetShown(u > 0)
	if u > 0 then
		Book.Rect(q.upmark, x - VL.ARROW, cy - VL.ARROW / 2, x, cy + VL.ARROW / 2, r.content)
		Book.Rect(q.un, x - VL.ARROW - 4 - VL.COUNT_W, cy - 10, x - VL.ARROW - 4, cy + 10, r.content)
		q.un:SetText(u)
		q.un:SetTextColor(0.15, 0.6, 0.15)
	end
	DI().Panel.Arrow(q.upmark, u > 0 and "up" or nil)
end

function V.DrawExtras(r, d)
	local q = r.di
	if not q then
		return
	end
	local J = DI()
	local inst = J ~= nil and d.di and d.kind == "di"
	local item = J ~= nil and d.di and d.kind == "diitem"
	local pic = inst and LayPicture(q, r, J, d.inst, d.near) or false
	if not pic then
		q.picL:Hide()
		q.picR:Hide()
	end
	q.where:SetShown(inst or (item and d.where ~= nil))
	q.icon:SetShown(item)
	q.starB:SetShown(item)
	if not item then
		q.rim:Hide()
	end
	if not inst then
		q.qmark:Hide()
		q.qn:Hide()
		q.star:Hide()
		q.sn:Hide()
		q.upmark:Hide()
		q.un:Hide()
	end
	if not item then
		q.up:Hide()
	end
	local LW = Page.L.LIST.w
	if inst then
		Book.Ink(r.ink, "text")
		Book.Rect(q.where, VL.WHERE_X, VL.WHERE_Y, d.inkEnd, VL.WHERE_Y + VL.LINE, r.content)
		q.where:SetText(d.where)
		Book.Ink(q.where, "faded")
		LayMarks(q, r, d, pic)
	elseif item then
		Kit().QualityInk(r.ink, d.quality)
		q.icon:SetTexture(J.ItemIcon(d.e.id))
		Slot(q.rim, q.icon, VL.ITEM_X, VL.ITEM_Y, VL.ITEM_ICON, r.content)
		if d.where then
			Book.Rect(q.where, VL.ITEM_WHERE, VL.WHERE_Y, d.inkEnd, VL.WHERE_Y + VL.LINE, r.content)
			q.where:SetText(d.where)
			Book.Ink(q.where, "faded")
		end
		local b = VL.STAR_BTN
		local y = (VL.ROW_H - b) / 2
		Book.Rect(q.starB, LW - 12 - b, y, LW - 12, y + b, r)
		SetStarOf(q.starB, J, d.e.id)
		local a = VL.ARROW
		Book.Rect(q.up, LW - 12 - b - 4 - a, (VL.ROW_H - a) / 2, LW - 12 - b - 4, (VL.ROW_H + a) / 2, r.content)
		J.Panel.Arrow(q.up, J.GearMark(d.e.id))
	end
end

--------------------------------------------------------------------------------
-- the list's acts: pick, fold, its tooltip
--------------------------------------------------------------------------------

local DrawPage   -- (below)

-- an instance's page shown on the right (a boss's: his loot), the list's row lit
function V.ShowInst(inst, boss, quiet)
	if not inst then
		return
	end
	local page = boss and "boss" or "inst"
	if V.inst ~= inst or V.boss ~= boss or V.page ~= page then
		V.inst, V.boss, V.page = inst, boss, page
		if not quiet then
			MelloUI:PlayUISound("click")
		end
		if P.scroll then
			P.scroll:SetVerticalScroll(0)
		end
	end
	local list = Page.parts.list
	if list then
		list.Draw()
	end
	DrawPage()
end

function V.Back()
	if V.inst and V.page ~= "inst" then
		V.ShowInst(V.inst, nil)
	end
end

function V.Pick(d)
	local J = DI()
	if not J or Kit().Clicked() == "RightButton" then
		return
	end
	if d.kind == "di" then
		V.ShowInst(d.inst)
	elseif d.kind == "diitem" then
		local e = d.e
		if J.Panel.ItemModified(e.id) then
			return
		end
		V.item = e.id
		if e.inst then
			V.ShowInst(e.inst, e.boss)
		end
	end
end

function V.Fold(d)
	if V.search or d.fold == nil or Kit().Clicked() == "RightButton" then
		return   -- (every section open while searching)
	end
	local folds = V.folds[V.tab == "mine" and 3 or V.tab == "raids" and 2 or 1]
	folds[d.fold] = not d.collapsed
	MelloUI:PlayUISound(folds[d.fold] and "menu_close" or "menu_open")
	V.Update()
end

function V.Tip(row)
	local d, J = row and row.data, DI()
	if not (J and d) then
		return
	end
	if d.kind == "di" then
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(d.name or "")
		Book.TipLine(J.Panel.Where(d.inst))
		Book.TipHint(DT("rowTip"), "GREEN_FONT_COLOR")
		GameTooltip:Show()
	elseif d.kind == "diitem" then
		J.Panel.ItemTip(row, d.e.id, d.e.d)
		Book.TipHint(Tr(TEXT.mineTip), "GREEN_FONT_COLOR")
		GameTooltip:Show()
	end
end

--------------------------------------------------------------------------------
-- the left page's head: the chips (Dungeons, Raids, My Items)
--------------------------------------------------------------------------------

function V.SetTab(key)
	if V.tab == key or not VL.CHIPS[key] then
		return
	end
	V.tab, V.item = key, nil
	if key ~= "mine" and V.inst and V.inst.kind ~= (key == "raids" and 2 or 1) then
		V.inst, V.boss, V.page = nil, nil, "inst"   -- (the other kind's first, Read)
	end
	local list = Page.parts.list
	if list then
		list.Reset()
	end
	V.Update()
end

local function Chip_OnClick(self)
	V.SetTab(self.key)
end

local function DrawChips()
	local J = DI()
	for _, key in ipairs(CHIPS) do
		local b = P.chips[key]
		b:SetPicked(key == V.tab)
		if key == "mine" then
			local n = J and J.TrackedCount() or 0
			b.text:SetText(n > 0 and Tr(TEXT.mineN):format(n) or Tr(TEXT.tabs.mine))
			local r = VL.CHIPS.mine
			Book.Fit(b.text, U(r[3] - r[1] - 24))
		end
	end
end

local function MakeHead(holder)
	local head = CreateFrame("Frame", nil, holder)
	head:SetAllPoints(holder)
	head:SetFrameLevel(holder:GetFrameLevel() + 6)
	P.head = head
	for _, key in ipairs(CHIPS) do
		local rect = VL.CHIPS[key]
		Kit().Plate(head, rect)
		local b = Book.Button(head, rect, TEXT.tabs[key], Chip_OnClick, Tr(TEXT.tabs[key]), Tr(TEXT.tabTips[key]))
		Book.SliceButton(b, rect)
		b.key = key
		P.chips[key] = b
	end
	-- (the list empty: nothing found, or no stars yet)
	local Lx = Page.L.LIST
	P.empty = Book.Text(head, "GameFontHighlight", "ink")
	Book.Ink(P.empty, "faded")
	Book.Rect(P.empty, Lx.x + 20, Lx.y + 40, Lx.x + Lx.w - 20, Lx.y + 200)
	P.empty:SetJustifyH("CENTER")
	P.empty:SetJustifyV("TOP")
	P.empty:SetWordWrap(true)
end

--------------------------------------------------------------------------------
-- the right page's pieces: the picture, the headings, the rows (pooled), the words
--------------------------------------------------------------------------------

local function Unlit(self)
	self.lit:Hide()
	GameTooltip_Hide()
end

local function Band(r, h)
	r.lit = Book.Piece(r, "band", "BACKGROUND", 1)
	Book.Rect(r.lit, 0, 0, PW(), h, r)
	r.lit:SetAlpha(HOVER_A)
	r.lit:Hide()
end

-- a boss's or a stop's number, "1.", in the page's ink at cx, cy of the row (pick A, the user 2026-12-06: the red
-- discs "dont really match the theme")
local function Num(r, cx, cy)
	r.num = Book.Text(r, "GameFontHighlight", "ink")
	r.num:SetJustifyH("LEFT")
	r.num:SetJustifyV("MIDDLE")
	Book.Rect(r.num, cx - 12, cy - 11, cx + 18, cy + 12, r)
end

local function SetNum(r, n)
	r.num:SetText(n .. ".")
end

local function Head(key, text, y)
	local h = P.heads[key]
	if not h then
		h = Kit().SheetText("GameFontNormal", "ink", nil, P.sheet)
		Book.Ink(h, "mark")
		h:SetWordWrap(false)
		h:SetJustifyV("MIDDLE")
		P.heads[key] = h
	end
	h:SetText(text)
	Book.Rect(h, 0, y, PW(), y + VL.HEAD_H, P.sheet)
	h:Show()
	return y + VL.HEAD_H
end

local function Counted(word, n)
	return n > 0 and ("%s (%d)"):format(word, n) or word
end

-- a wrapped line of faded ink on the sheet; -> its height
local function Para(key, text, y)
	local fs = P.paras[key]
	if not fs then
		fs = Kit().SheetText("GameFontHighlight", "ink", "LEFT", P.sheet)
		Book.Ink(fs, "faded")
		P.paras[key] = fs
	end
	fs:SetText(text)
	return Kit().Para(fs, 2, y, PW() - 4, P.sheet)
end

-- the instance's picture across the page (from y, h tall) in its rim, `sub` on its dark foot; none: `sub` as a line;
-- -> y under it
local function Picture(J, inst, y, h, sub)
	local x0, x1 = VL.RIM, PW() - VL.RIM
	local pic = J.Panel.CutPicture(P.pic, inst, x1 - x0, h)
	P.pic:SetShown(pic)
	P.fall:SetShown(pic)
	for _, e in ipairs(P.rim) do
		e:SetShown(pic)
	end
	P.sub:SetText(sub)
	P.sub:Show()
	if pic then
		local t = VL.RIM
		Book.Rect(P.pic, x0, y, x1, y + h, P.sheet)
		Book.Rect(P.fall, x0, y + h - VL.FALL, x1, y + h, P.sheet)
		Book.Rect(P.rim[1], 0, y - t, x1 + t, y, P.sheet)
		Book.Rect(P.rim[2], 0, y + h, x1 + t, y + h + t, P.sheet)
		Book.Rect(P.rim[3], 0, y, x0, y + h, P.sheet)
		Book.Rect(P.rim[4], x1, y, x1 + t, y + h, P.sheet)
		Book.Rect(P.sub, x0 + 12, y + h - VL.SUB_H - 2, x1 - 12, y + h - 2, P.sheet)
		Book.Light(P.sub, "plate")
		return y + h + t
	end
	Book.Rect(P.sub, 0, y, PW(), y + VL.SUB_H, P.sheet)
	Book.Ink(P.sub, "faded")
	return y + VL.SUB_H
end

local function Map()
	local map = MelloUI.GetModule and MelloUI:GetModule("Map")
	return (map and map.isEnabled) and map or nil
end

-- MelloUI's map opened from the book (the book closed first); never in the Gamepad UI (a map opened from MelloUI code
-- there blocks its bindings: QuestActs.Open's rule) -> the map, or nil
local function OpenMap()
	local map = Map()
	if not map then
		return nil
	end
	if Safe.GamepadUI() then
		local A = rawget(MelloUI, "QuestActs")
		MelloUI:Print(A and A.GAMEPAD or "")
		return nil
	end
	Book.Hide()
	map:Toggle(true)
	return map
end

local function Story(b, J, kind, id)
	local SP = rawget(MelloUI, "Spoken")
	local has = SP and id and SP.Story(kind, id) or false
	b:SetEnabled(has)
	b.text:SetText(DT(has and SP.Playing(kind, id) and "storyStop" or "story"))
	b.tipLine = has and DT(kind == "boss" and "bossStoryTip" or "storyTip") or Tr(TEXT.storyNone)
end

--------------------------------------------------------------------------------
-- a dungeon's page: its picture, its bosses (their best drops), its trash, its quests
--------------------------------------------------------------------------------

local function Drop_OnEnter(self)
	local J = DI()
	if J then
		self:GetParent().lit:Show()
		J.Panel.ItemTip(self, self.item, self.d)
	end
end

local function Drop_OnClick(self)
	local J = DI()
	if J and not J.Panel.ItemModified(self.item) and V.inst then
		V.ShowInst(V.inst, self:GetParent().boss)
	end
end

local function Boss_OnClick(self)
	if self.boss and V.inst then
		V.ShowInst(V.inst, self.boss)
	end
end

local function Boss_OnEnter(self)
	self.lit:Show()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.name:GetText() or "")
	Book.TipHint(Tr(TEXT.bossTip), "GREEN_FONT_COLOR")
	GameTooltip:Show()
end

local function BossRow(i)
	local r = P.bosses[i]
	if r then
		return r
	end
	local h = VL.BOSS_STEP
	r = CreateFrame("Button", nil, P.sheet)
	r:SetSize(U(PW()), U(h))
	r:RegisterForClicks("LeftButtonUp")
	r.viewPad, r.padKind = "dungeon", "boss"
	Band(r, h)
	Num(r, VL.NUM_X, h / 2)
	r.skull = r:CreateTexture(nil, "ARTWORK", nil, 3)
	Book.Rect(r.skull, VL.NUM_X - 12, h / 2 - 12, VL.NUM_X + 12, h / 2 + 12, r)
	r.name = Text(r, "GameFontHighlight")
	Book.Rect(r.name, VL.NAME_X, 0, PW() - 3 * VL.DROP_PITCH - 8, h, r)
	r.drops = {}
	for k = 1, 3 do
		local s = CreateFrame("Button", nil, r)
		s:RegisterForClicks("LeftButtonUp")
		s.viewPad, s.padKind = "dungeon", "drop"
		s.icon = s:CreateTexture(nil, "ARTWORK", nil, 1)
		s.rim = s:CreateTexture(nil, "ARTWORK", nil, 2)
		s.star = s:CreateTexture(nil, "OVERLAY")
		Star(s.star, true)
		s.up = s:CreateTexture(nil, "OVERLAY")   -- (2.1.119: OneForAll's arrow, the other corner)
		Perf.SetScript(s, "OnEnter", Drop_OnEnter)
		Perf.SetScript(s, "OnLeave", Unlit)
		Perf.SetScript(s, "OnClick", Drop_OnClick)
		s.lit = r.lit
		r.drops[k] = s
	end
	Perf.SetScript(r, "OnClick", Boss_OnClick)
	Perf.SetScript(r, "OnEnter", Boss_OnEnter)
	Perf.SetScript(r, "OnLeave", Unlit)
	P.bosses[i] = r
	return r
end

-- a boss's row (the trash's: its kill mark, no number): his name, his best three drops from the right end
local function FillBoss(r, J, boss, i, n)
	r.boss = boss
	local trash = boss.trash and true or false
	local last = not trash and i == n
	r.num:SetShown(not (trash or last))
	r.skull:SetShown(trash or last)
	W.Icon(r.skull, trash and "kill" or "kill_elite")
	SetNum(r, i)
	r.name:SetText(trash and DT("trashDrops") or J.BossShown(boss))
	Book.Ink(r.name, "text")
	local best = J.Panel.BestDrops(boss, r.best)
	r.best = best
	local x0 = PW() - #best * VL.DROP_PITCH
	local y = (VL.BOSS_STEP - VL.DROP) / 2
	for k = 1, 3 do
		local s, d = r.drops[k], best[k]
		s:SetShown(d ~= nil)
		if d then
			local x = x0 + (k - 1) * VL.DROP_PITCH + (VL.DROP_PITCH - VL.DROP) / 2
			s.item, s.d = d.item, d
			Book.Rect(s, x, y, x + VL.DROP, y + VL.DROP, r)
			s.icon:SetTexture(J.ItemIcon(d.item))
			Slot(s.rim, s.icon, x, y, VL.DROP, r)
			local tracked = J.Starred(d.item)
			s.star:SetShown(tracked)
			-- (on the slot's top corners, inside the row: the page's scroll clips what sticks out above it)
			local m, top = VL.DROP_STAR, math.max(0, y - 2)
			if tracked then
				Book.Rect(s.star, x + VL.DROP - m + 4, top, x + VL.DROP + 4, top + m, r)
			end
			Book.Rect(s.up, x - 4, top, x - 4 + m, top + m, r)
			J.Panel.Arrow(s.up, J.GearMark(d.item))
		else
			s.up:Hide()
		end
	end
end

local function Quest_OnClick(self)
	local J = DI()
	if J and self.row then
		J.Panel.RouteToGiver(self.row)
	end
end

local function Quest_OnEnter(self)
	local J = DI()
	self.lit:Show()
	if not (J and self.q) then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.title:GetText() or "")
	Book.TipLine(J.Panel.QuestLine(self.q))
	Book.TipHint(DT("questTip"), "GREEN_FONT_COLOR")
	GameTooltip:Show()
end

local function QuestRow(i)
	local r = P.quests[i]
	if r then
		return r
	end
	local h = VL.QUEST_STEP
	r = CreateFrame("Button", nil, P.sheet)
	r:SetSize(U(PW()), U(h))
	r:RegisterForClicks("LeftButtonUp")
	r.viewPad, r.padKind = "dungeon", "quest"
	Band(r, h)
	r.mark = r:CreateTexture(nil, "ARTWORK", nil, 2)
	local b = VL.QUEST_ICON
	Book.Rect(r.mark, 4, (h - b) / 2, 4 + b, (h + b) / 2, r)
	r.title = Text(r, "GameFontHighlight")
	Book.Rect(r.title, VL.NAME_X, 0, PW() - VL.WORD_W - 6, h, r)
	r.word = Text(r, "GameFontHighlightSmall", "RIGHT")
	Book.Rect(r.word, PW() - VL.WORD_W, 0, PW(), h, r)
	Book.Ink(r.word, "faded")
	Perf.SetScript(r, "OnClick", Quest_OnClick)
	Perf.SetScript(r, "OnEnter", Quest_OnEnter)
	Perf.SetScript(r, "OnLeave", Unlit)
	P.quests[i] = r
	return r
end

local function FillQuest(r, J, q)
	local F, row = J.F, q.row
	r.row, r.q = row, q
	W.Icon(r.mark, J.Panel.MARK[q.state] or "quest_mark")
	local dim = q.state == "done" or q.state == "later"
	r.mark:SetDesaturated(dim)
	r.mark:SetAlpha(dim and 0.6 or 1)
	r.title:SetText("[" .. tostring(row[F.LEVEL]) .. "] " .. tostring(row[F.TITLE]))
	Book.Ink(r.title, dim and "faded" or "text")
	r.word:SetText(q.state == "take" and "" or J.Panel.QuestLine(q))   -- (to take: its giver in the tooltip)
end

local function DrawInst(J, inst)
	local Pn, w = J.Panel, PW()
	local LP = Page.parts
	LP.nameR:SetText(J.Shown(inst))
	Book.Fit(LP.nameR, U(Page.L.NAME_R[3] - Page.L.NAME_R[1]))
	local kind = DT("dungeon")
	if inst.kind == 2 then
		kind = (inst.players or 0) >= 10 and W.Tr(Pn.TEXT.raidOf):format(inst.players) or DT("raid")
	end
	local y = Picture(J, inst, 4, VL.PIC_H, kind .. "   -   " .. Pn.Where(inst)) + 18
	-- its bosses, each with his best three drops; its trash's drops
	local n = #inst.bosses
	y = Head("bosses", Counted(DT("bosses"), n), y)
	for i, boss in ipairs(inst.bosses) do
		local r = BossRow(i)
		FillBoss(r, J, boss, i, n)
		Book.Rect(r, 0, y, w, y + VL.BOSS_STEP, P.sheet)
		r:Show()
		y = y + VL.BOSS_STEP
	end
	if n == 0 then
		y = y + Para("noBosses", DT("noBosses"), y + 2) + 6
	end
	if inst.trash then
		local r = P.trash or BossRow(0)
		P.trash = r
		P.bosses[0] = nil   -- (its own: never one of the bosses' rows)
		FillBoss(r, J, inst.trash, 1, 1)
		Book.Rect(r, 0, y, w, y + VL.BOSS_STEP, P.sheet)
		r:Show()
		y = y + VL.BOSS_STEP
	end
	-- its quests, with their states
	local quests = J.Quests(inst, P.qlist)
	P.qlist = quests
	y = Head("quests", Counted(DT("quests"), #quests), y + 10)
	for i, q in ipairs(quests) do
		local r = QuestRow(i)
		FillQuest(r, J, q)
		Book.Rect(r, 0, y, w, y + VL.QUEST_STEP, P.sheet)
		r:Show()
		y = y + VL.QUEST_STEP
	end
	if #quests == 0 then
		-- (without Questie there are no quests to list: the line says where they come from)
		local QS = MelloUI.QuestSource
		y = y + Para("noQuests", DT((QS and QS.Questie and not QS.Questie()) and "needsQuestie" or "noQuests"), y + 2) + 6
	end
	-- the foot: Show, Route, Pick Up Quests (N), Story, Floor Plan
	local F, map = P.feet.inst, Map()
	local take = Pn.Takeable(inst)
	F.quests.text:SetText(take > 0 and W.Tr(Pn.TEXT.pickUpN):format(take) or DT("pickUp"))
	F.quests:SetEnabled(take > 0)
	F.quests.tipLine = DT(take > 0 and "pickUpTip" or "pickUpNone")
	local door = J.Door(inst) ~= nil
	F.show:SetEnabled(door and map ~= nil)
	F.show.tipLine = DT(door and "showTip" or "noDoor")
	F.route:SetEnabled(door)
	F.route.tipLine = DT(door and "routeTip" or "noDoor")
	Story(F.story, J, "instance", inst.map)
	local plan = map and map.HasDungeonMap and map:HasDungeonMap(inst.map) and true or false
	F.plan:SetEnabled(plan)
	F.plan.tipLine = Tr(plan and TEXT.floorPlanTip or TEXT.floorPlanNone)
	return y
end

--------------------------------------------------------------------------------
-- a boss's page: the back plate, which boss he is, the picture, his loot
--------------------------------------------------------------------------------

local function Item_OnEnter(self)
	local J = DI()
	self.lit:Show()
	if J then
		J.Panel.ItemTip(self, self.item, self.d)
	end
end

local function Item_OnClick(self)
	local J = DI()
	if J then
		J.Panel.ItemModified(self.item)   -- (Shift links, Ctrl tries on)
	end
end

local function ItemStar_OnClick(self)
	local J, r = DI(), self:GetParent()
	if J and r.item then
		ToggleStar(J, r.item)
		SetStarOf(self, J, r.item)
		StarTip(self, J, r.item)
	end
end

local function ItemStar_OnEnter(self)
	local J, r = DI(), self:GetParent()
	if J and r.item then
		StarTip(self, J, r.item)
	end
end

local function ItemRow(i)
	local r = P.items[i]
	if r then
		return r
	end
	local h, w, ic = VL.LOOT_ROW, PW(), VL.LOOT_ICON
	r = CreateFrame("Button", nil, P.sheet)
	r:SetSize(U(w), U(h))
	r:RegisterForClicks("LeftButtonUp")
	r.viewPad, r.padKind = "dungeon", "item"
	Band(r, h)
	r.icon = r:CreateTexture(nil, "ARTWORK", nil, 1)
	r.rim = r:CreateTexture(nil, "ARTWORK", nil, 2)
	r.name = Text(r, "GameFontNormal")
	r.kind = Text(r, "GameFontHighlightSmall")
	Book.Ink(r.kind, "faded")
	r.chance = Text(r, "GameFontNormal", "RIGHT")
	r.up = r:CreateTexture(nil, "ARTWORK", nil, 3)   -- (2.1.119: OneForAll's arrow, left of the chance)
	local sb = VL.STAR_BTN
	r.starB = StarButton(r, ItemStar_OnClick, ItemStar_OnEnter)
	local cy = (ic + 4) / 2 + 2
	Book.Rect(r.icon, 6, 4, 6 + ic, 4 + ic, r)
	local a = VL.ARROW
	Book.Rect(r.name, VL.LOOT_INK, 0, w - VL.CHANCE_W - sb - 18 - a, 24, r)
	Book.Rect(r.kind, VL.LOOT_INK, 24, w - VL.CHANCE_W - sb - 18 - a, 44, r)
	Book.Rect(r.up, w - VL.CHANCE_W - sb - 14 - a, cy - a / 2, w - VL.CHANCE_W - sb - 14, cy + a / 2, r)
	Book.Rect(r.chance, w - VL.CHANCE_W - sb - 12, cy - 12, w - sb - 12, cy + 12, r)
	Book.Rect(r.starB, w - sb - 4, cy - sb / 2, w - 4, cy + sb / 2, r)
	Perf.SetScript(r, "OnClick", Item_OnClick)
	Perf.SetScript(r, "OnEnter", Item_OnEnter)
	Perf.SetScript(r, "OnLeave", Unlit)
	P.items[i] = r
	return r
end

local function FillItem(r, J, item, d, line)
	r.item, r.d = item, d
	scratch.item = item
	r.icon:SetTexture(J.ItemIcon(item))
	Slot(r.rim, r.icon, 6, 4, VL.LOOT_ICON, r)
	r.name:SetText(J.ItemName(item, d and d.name))
	Kit().QualityInk(r.name, J.Quality(d or scratch))
	r.kind:SetText(J.Panel.ItemLine(item, d, line))
	r.chance:SetText(J.Panel.Chance(d))
	Book.Ink(r.chance, "text")
	SetStarOf(r.starB, J, item)
	J.Panel.Arrow(r.up, J.GearMark(item))
end

local function DrawBoss(J, inst, boss)
	local Pn, w = J.Panel, PW()
	local LP = Page.parts
	local trash = boss.trash and true or false
	LP.nameR:SetText(trash and DT("trashDrops") or J.BossShown(boss))
	Book.Fit(LP.nameR, U(Page.L.NAME_R[3] - Page.L.NAME_R[1]))
	-- the back plate (his dungeon), which boss he is
	P.back.text:SetText(J.Shown(inst))
	Book.Fit(P.back.text, U(VL.BACK_W - 48))
	P.back:Show()
	P.backPlate:Show()
	local n = #inst.bosses
	P.bossOf:SetText(trash and "" or W.Tr(boss.index == n and Pn.TEXT.lastBoss or Pn.TEXT.bossOf):format(boss.index or 1, n))
	P.bossOf:Show()
	local y = Picture(J, inst, VL.BACK_H + 16, VL.BOSS_PIC_H, trash and DT("trashSub") or Pn.Where(inst)) + 18
	-- his loot: the data's, DungeonJournal's and the ones seen fall, in one list
	local drops = J.Drops(boss)
	y = Head("loot", Counted(DT("loot"), #drops), y) + 4
	for i, d in ipairs(drops) do
		local r = ItemRow(i)
		FillItem(r, J, d.item, d, trash and d.mobs ~= "" and d.mobs or nil)
		Book.Rect(r, 0, y, w, y + VL.LOOT_ROW, P.sheet)
		r:Show()
		y = y + VL.LOOT_STEP
	end
	if #drops == 0 then
		y = y + Para("noLoot", DT(trash and "noTrash" or "noLoot"), y + 2) + 6
	else
		y = y + Para("hint", Tr(TEXT.hint), y + 2) + 6
	end
	-- the foot: Back, Story
	local F = P.feet.boss
	F.back.tipLine = Tr(TEXT.backTip)
	Story(F.story, J, "boss", not trash and boss.id or nil)
	return y
end

--------------------------------------------------------------------------------
-- the quest trip's page (Pick Up Quests): its line, its stops
--------------------------------------------------------------------------------

local function Stop_OnClick(self)
	local J = DI()
	if J and self.stop and OpenMap() then
		J.Trip.ShowStop(self.stop)
	end
end

local function Stop_OnEnter(self)
	local J = DI()
	self.lit:Show()
	if J and self.stop then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.title:GetText() or "")
		Book.TipHint(W.Tr(J.Trip.TEXT.rowTip), "GREEN_FONT_COLOR")
		GameTooltip:Show()
	end
end

local function StopRow(i)
	local r = P.stops[i]
	if r then
		return r
	end
	local h, w = VL.STOP_STEP, PW()
	r = CreateFrame("Button", nil, P.sheet)
	r:SetSize(U(w), U(h))
	r:RegisterForClicks("LeftButtonUp")
	r.viewPad, r.padKind = "dungeon", "stop"
	Band(r, h)
	Num(r, VL.NUM_X, h / 2)
	r.icon = r:CreateTexture(nil, "ARTWORK", nil, 3)
	Book.Rect(r.icon, VL.NUM_X - 11, h / 2 - 11, VL.NUM_X + 11, h / 2 + 11, r)
	r.title = Text(r, "GameFontHighlight")
	Book.Rect(r.title, VL.NAME_X, 1, w - VL.TIME_W - 6, 21, r)
	r.line = Text(r, "GameFontHighlightSmall")
	Book.Rect(r.line, VL.NAME_X, 20, w - VL.TIME_W - 6, 38, r)
	Book.Ink(r.line, "faded")
	r.time = Text(r, "GameFontHighlightSmall", "RIGHT")
	Book.Rect(r.time, w - VL.TIME_W, 0, w, h, r)
	Book.Ink(r.time, "faded")
	Perf.SetScript(r, "OnClick", Stop_OnClick)
	Perf.SetScript(r, "OnEnter", Stop_OnEnter)
	Perf.SetScript(r, "OnLeave", Unlit)
	P.stops[i] = r
	return r
end

local function FillStop(r, v, e)
	r.stop = e.stop
	local num = not (e.passed or e.door)
	r.num:SetShown(num)
	SetNum(r, e.n)
	r.icon:SetShown(not num)
	if e.passed then
		W.Icon(r.icon, "ql_completed")
	elseif e.door then
		r.icon:SetTexture(EMBLEM .. tostring(v.inst.emblem))
		r.icon:SetTexCoord(0, 1, 0, 1)
	end
	r.title:SetText(e.title)
	Book.Ink(r.title, e.now and "mark" or (e.passed and "faded" or "text"))
	r.line:SetText(e.line)
	r.time:SetText(e.time)
end

local function DrawTrip(J, v)
	local TT, w = J.Trip.TEXT, PW()
	local LP = Page.parts
	LP.nameR:SetText(W.Tr(TT.title))
	Book.Fit(LP.nameR, U(Page.L.NAME_R[3] - Page.L.NAME_R[1]))
	local y = 4
	y = y + Para("tripSub", v.sub or "", y) + 12
	y = Head("stops", Counted(W.Tr(TT.stopsHead), #v.stops), y)
	for i, e in ipairs(v.stops) do
		local r = StopRow(i)
		FillStop(r, v, e)
		Book.Rect(r, 0, y, w, y + VL.STOP_STEP, P.sheet)
		r:Show()
		y = y + VL.STOP_STEP
	end
	local F = P.feet.trip
	F.back.tipLine = Tr(TEXT.backTip)
	F.skip:SetEnabled(v.led)
	F.stop:SetEnabled(v.led)
	F.skip.tipLine = W.Tr(TT.skipTip)
	F.stop.tipLine = W.Tr(TT.stopTip)
	return y
end

--------------------------------------------------------------------------------
-- the right page drawn: the page shown (the dungeon's, a boss's or the trip's), its foot
--------------------------------------------------------------------------------

local POOLS = { "bosses", "quests", "items", "stops" }

local function HideAll()
	for _, h in pairs(P.heads) do
		h:Hide()
	end
	for _, fs in pairs(P.paras) do
		fs:Hide()
	end
	for _, key in ipairs(POOLS) do
		for _, r in ipairs(P[key]) do
			r:Hide()
		end
	end
	if P.trash then
		P.trash:Hide()
	end
	P.back:Hide()
	P.backPlate:Hide()
	P.bossOf:Hide()
	P.pic:Hide()
	P.fall:Hide()
	P.sub:Hide()
	for _, e in ipairs(P.rim) do
		e:Hide()
	end
end

function DrawPage()
	if not P.sheet then
		return
	end
	local J, inst = DI(), V.inst
	local LP = Page.parts
	local trip = V.page == "trip" and J and J.Trip and J.Trip.View() or nil
	if V.page == "trip" and not trip then
		V.page = "inst"   -- (the trip gone: its dungeon's page)
	end
	if V.page == "boss" and not V.boss then
		V.page = "inst"
	end
	local shown = J ~= nil and inst ~= nil and V.shown
	P.scroll:SetShown(shown)
	for key, f in pairs(P.feet) do
		f:SetShown(shown and key == V.page)
	end
	LP.info:Hide()
	LP.infoPip:Hide()
	LP.nameR:SetShown(shown)
	HideAll()
	if not shown then
		LP.nameR:SetText("")
		return
	end
	local y
	if V.page == "boss" then
		y = DrawBoss(J, inst, V.boss)
	elseif V.page == "trip" then
		y = DrawTrip(J, trip)
	else
		y = DrawInst(J, inst)
	end
	local p = VL.PAGE
	P.sheet:SetHeight(U(y + 10))
	P.range = max(0, y + 10 - (p[4] - p[2]))
	if (Safe.Finite(P.scroll:GetVerticalScroll()) or 0) > U(P.range) then
		P.scroll:SetVerticalScroll(U(P.range))
	end
end
V.DrawPage = function()
	DrawPage()
end

local function FootClick(self)
	local J, inst, key = DI(), V.inst, self.key
	if not (J and inst) then
		return
	end
	if key == "back" then
		V.Back()
	elseif key == "show" then
		if J.Door(inst) and OpenMap() then
			J.Panel.Door(inst, false, true)
		end
	elseif key == "route" then
		J.Panel.Door(inst, true, true)
	elseif key == "quests" then
		if J.Trip and J.Trip.Start then
			J.Trip.Start(inst)   -- (its page: J.ShowTrip, Book.DungeonTrip)
		end
	elseif key == "story" then
		local SP = rawget(MelloUI, "Spoken")
		if SP then
			local boss = V.page == "boss" and V.boss
			if boss and not boss.trash then
				SP.Toggle("boss", boss.id)
			else
				SP.Toggle("instance", inst.map)
			end
		end
		DrawPage()
	elseif key == "plan" then
		local map = OpenMap()
		if map and map.ShowDungeon then
			map:ShowDungeon(inst.map)
		end
	elseif key == "skip" or key == "stop" then
		if J.Trip and J.Trip.Act then
			J.Trip.Act(key == "skip", true)
		end
	end
end

local function FootWord(key)
	if key == "show" or key == "route" or key == "story" then
		return DT(key)
	elseif key == "quests" then
		return DT("pickUp")
	elseif key == "plan" then
		return Tr(TEXT.floorPlan)
	elseif key == "back" then
		return Tr(TEXT.back)
	end
	local J = DI()
	local TT = J and J.Trip and J.Trip.TEXT
	return TT and W.Tr(TT[key]) or key
end

-- a foot: its plates across the right page (two: side by side in its middle)
local function Foot(holder, list)
	local f = CreateFrame("Frame", nil, holder)
	f:SetAllPoints(holder)
	f:SetFrameLevel(holder:GetFrameLevel() + 6)
	local p, L = VL.PAGE, Page.L
	local total = 0
	for _, e in ipairs(list) do
		total = total + e[2]
	end
	local gap = (p[3] - p[1] - total) / max(1, #list - 1)
	local x = p[1]
	if #list <= 2 then
		gap = VL.FOOT_GAP
		x = (p[1] + p[3]) / 2 - (total + gap * (#list - 1)) / 2
	end
	for _, e in ipairs(list) do
		local key, w = e[1], e[2]
		local rect = { x, L.FOOT_Y, x + w, L.FOOT_Y + L.FOOT_H }
		Kit().Plate(f, rect)
		local word = FootWord(key)
		local b = Book.Button(f, rect, word, FootClick, word, nil)
		Book.SliceButton(b, rect)
		b.key = key
		f[key] = b
		x = x + w + gap
	end
	f:Hide()
	return f
end

local function Back_OnClick()
	V.Back()
end

local function Scroll_OnWheel(self, delta)
	local cur = Safe.Finite(self:GetVerticalScroll()) or 0
	self:SetVerticalScroll(max(0, min(U(P.range or 0), cur - delta * U(Page.L.WHEEL))))
end

local function MakePage(holder)
	local p = VL.PAGE
	local scroll = CreateFrame("ScrollFrame", nil, holder)
	Book.Rect(scroll, p[1], p[2], p[3], p[4])
	scroll:SetFrameLevel(holder:GetFrameLevel() + 4)
	scroll:EnableMouseWheel(true)
	Perf.SetScript(scroll, "OnMouseWheel", Scroll_OnWheel)
	local sheet = CreateFrame("Frame", nil, scroll)
	sheet:SetSize(U(PW()), U(p[4] - p[2]))
	scroll:SetScrollChild(sheet)
	P.scroll, P.sheet = scroll, sheet
	-- the picture, the dark fall at its foot its words stand on, its rim
	P.pic = sheet:CreateTexture(nil, "ARTWORK", nil, 1)
	P.fall = sheet:CreateTexture(nil, "ARTWORK", nil, 2)
	P.fall:SetTexture(MelloUI.Shade.FILE)
	P.fall:SetTexCoord(FADE_MID, 1 - FADE_MID, 0, FADE_V)   -- (clear at the top, full at the foot)
	W.Paint(P.fall, "innerPanel", "vertex")
	P.fall:SetAlpha(0.8)
	local QI = MelloUI.QuestInk
	local ink = QI and QI.INK and QI.INK.title
	P.rim = {}
	for i = 1, 4 do
		local t = sheet:CreateTexture(nil, "ARTWORK", nil, 3)
		if ink then
			t:SetColorTexture(ink[1], ink[2], ink[3], 1)
		end
		P.rim[i] = t
	end
	P.sub = Text(sheet, "GameFontNormal")
	-- the boss page's back plate (his dungeon) and which boss he is
	local r = { 0, 0, VL.BACK_W, VL.BACK_H }
	P.backPlate = Kit().Plate(sheet, r, sheet)
	local back = Book.Button(sheet, r, "", Back_OnClick, Tr(TEXT.back), Tr(TEXT.backTip), sheet)
	Book.SliceButton(back, r, sheet)
	back:SetFrameLevel(sheet:GetFrameLevel() + 2)
	back.text:ClearAllPoints()
	back.text:SetPoint("LEFT", back, "LEFT", U(36), 0)
	back.text:SetJustifyH("LEFT")
	back.arrow = back:CreateTexture(nil, "ARTWORK", nil, 3)
	W.Icon(back.arrow, "btn_arrow")
	back.arrow:SetRotation(math.pi / 2)
	Book.Rect(back.arrow, 12, 6, 30, 24, back)
	P.back = back
	P.bossOf = Text(sheet, "GameFontHighlight", "RIGHT")
	Book.Rect(P.bossOf, VL.BACK_W + 10, 0, PW(), VL.BACK_H, sheet)
	Book.Ink(P.bossOf, "faded")
	-- the feet: the dungeon's, a boss's, the trip's
	for key, list in pairs(VL.FOOT) do
		P.feet[key] = Foot(holder, list)
	end
	scroll:Hide()
end

--------------------------------------------------------------------------------
-- the view's life (BookQuestLog.lua asks): made with the page, shown with its ribbon, read and drawn
--------------------------------------------------------------------------------

local function Later()
	if V.shown and Page.parts.built then
		V.Update()
	end
end

local function Soon()
	MelloUI.Schedule:NextFrame("MelloUI_Book (Dungeon Info)", Later)
end

local function PageLater()
	if V.shown and Page.parts.built then
		DrawPage()
	end
end

-- (the trip's page, Spoken's story ending: the right page alone)
local function PageSoon()
	MelloUI.Schedule:NextFrame("MelloUI_Book (Dungeon Info's page)", PageLater)
end

local listening = false
function V.Build(holder)
	MakeHead(holder)
	MakePage(holder)
	V.Show(false)
	if not listening then
		listening = true
		MelloUI:On("dungeonInfo:tracked", Soon, "Book: Dungeon Info")   -- (a star: the counts, the chip, the stars)
		MelloUI:On("questsource", Soon, "Book: Dungeon Info")           -- (the quests' rows are there)
		MelloUI:On("dungeonInfo:names", Soon, "Book: Dungeon Info")     -- (the bosses' names in your language)
		MelloUI:On("dungeonInfo:gear", Soon, "Book: Dungeon Info")      -- (2.1.119: your gear, the upgrades counted)
		MelloUI:On("oneForAll:gear", Soon, "Book: Dungeon Info")        -- (2.1.119: OneForAll's wishlist, its Gear Value)
		MelloUI:On("dungeonInfo:trip", PageSoon, "Book: Dungeon Info")  -- (the trip priced, a stop passed, its end)
		local SP = rawget(MelloUI, "Spoken")
		if SP and SP.On then
			SP.On("AUDIO_CHANGED", PageSoon)   -- (a story's end: Story again)
		end
	end
end

function V.Show(on)
	V.shown = on and true or false
	if not P.head then
		return
	end
	P.head:SetShown(V.shown)
	if not V.shown then
		P.empty:Hide()
		P.scroll:Hide()
		for _, f in pairs(P.feet) do
			f:Hide()
		end
	end
end

function V.Draw()
	local list = Page.parts.list
	if not (list and V.shown) then
		return
	end
	DrawChips()
	list.data = V.rows
	list.Draw()
	local none = #V.rows == 0
	P.empty:SetShown(none)
	if none then
		P.empty:SetText(V.search and Tr(TEXT.noMatch) or (V.tab == "mine" and DT("mineEmpty")) or "")
	end
	DrawPage()
end

function V.Update()
	if not V.shown then
		return
	end
	Read()
	V.Draw()
end

function V.SearchNow(want)
	if want == V.search then
		return
	end
	V.search = want
	wipe(matches)
	local list = Page.parts.list
	if list then
		list.Reset()
	end
	V.Update()
end

-- what it reads again (the book's events while it shows): an item's name and icon known, your quests, your level
local WANTS = { GET_ITEM_INFO_RECEIVED = true, QUEST_LOG_UPDATE = true, QUEST_TURNED_IN = true, PLAYER_LEVEL_UP = true }
function V.Wants(event)
	return WANTS[event] and "list" or nil
end

--------------------------------------------------------------------------------
-- the pad (BookQuestLog.lua asks): A picks, X stars an item
--------------------------------------------------------------------------------

function V.PadKeys(c)
	local J = DI()
	if not (J and c) then
		return nil
	end
	local d = c.data
	local id = d and d.di and d.kind == "diitem" and d.e.id or (c.padKind == "item" and c.item) or nil
	if id then
		return { A = d and Tr(TEXT.details) or false, X = { StarWord(J, id), function()
			ToggleStar(J, id)
		end } }
	end
	if d and d.di then
		if d.kind == "di" then
			return { A = Tr(TEXT.details) }
		end
		return Page.parts.list and Page.parts.list.PadKeys(c) or nil
	end
	if c.padKind == "boss" or c.padKind == "drop" then
		return { A = Tr(TEXT.loot) }
	elseif c.padKind == "quest" then
		return { A = Tr(TEXT.route) }
	end
	return nil
end

--------------------------------------------------------------------------------
-- opened from anywhere (DungeonInfo.lua's J.Open, J.Toggle, J.ShowTrip)
--------------------------------------------------------------------------------

-- the book on its Quest Log at Dungeon Info: the instance's page (a boss's with an encounter id; the list as it was
-- without one); false while the book does not stand in (Dungeon Info opens beside the map then)
function Book.OpenDungeon(inst, encounterID)
	if not (Book.standing and Book.Active()) or Page.KeyDead() or not V.Available() then
		return false
	end
	-- (a dungeon's door clicked on MelloUI's map: the map shut first, as it stands over the book; the book's Show shuts
	-- the book for the map the same way)
	local mapFrame = rawget(_G, "MelloUIMapFrame")
	local map = mapFrame and mapFrame:IsShown() and Map()
	if map then
		map:Toggle(false)
	end
	local f = Book.frame
	if not (f and f:IsShown() and Book.page == Page) then
		Book.Show("questlog")
	end
	f = Book.frame
	if not (f and f:IsShown() and Book.page == Page and Page.parts.built) then
		return false
	end
	Page.SetView("dungeon", true)
	V.Open(inst, encounterID)
	return true
end

-- Dungeon Info showing in the book now
function Book.DungeonShown()
	local f = Book.frame
	return f ~= nil and f:IsShown() and Book.page == Page and Page.D.view == "dungeon" and V.shown or false
end

-- the quest trip's page shown (its dungeon's trip started); false while Dungeon Info does not show in the book
function Book.DungeonTrip(inst)
	if not (inst and Book.DungeonShown()) then
		return false
	end
	V.inst, V.boss, V.page = inst, nil, "trip"
	if P.scroll then
		P.scroll:SetVerticalScroll(0)
	end
	local list = Page.parts.list
	if list then
		list.Draw()
	end
	DrawPage()
	return true
end

-- the view at an instance (its tab, its section unfolded, a search that hides it cleared, its row in sight)
function V.Open(inst, encounterID)
	local J = DI()
	if not J then
		return
	end
	if inst then
		local boss = J.Panel.FindBoss(inst, encounterID)
		V.tab = inst.kind == 2 and "raids" or "dungeons"
		V.inst, V.boss, V.page, V.item = inst, boss, boss and "boss" or "inst", nil
		local level = Safe.Finite(UnitLevel("player")) or 1
		V.folds[inst.kind == 2 and 2 or 1][J.Panel.Section(inst, level)] = false
		if V.search and not InstMatches(J, inst, V.search:lower()) then
			V.search = nil
			wipe(matches)
			local box = Page.parts.search
			if box then
				box:SetText("")
				box:ClearFocus()
			end
		end
		if P.scroll then
			P.scroll:SetVerticalScroll(0)
		end
	end
	V.Update()
	local list = Page.parts.list
	if list and inst then
		for i, d in ipairs(V.rows) do
			if d.inst == inst and d.kind == "di" then
				list.ShowEntry(i)
				break
			end
		end
		list.Draw()
	end
end
