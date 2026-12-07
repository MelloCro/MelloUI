--------------------------------------------------------------------------------
-- MelloUI Book - the Talents window
--
-- (2.1.116; docs/plans/book-talents.md, its parity list docs/plans/book-talents-parity.md) The user, 2026-12-05:
-- "Talents Page next"; the sketch's layout picked: "A: summary + tree". The book's third bookmark is its own window:
-- one painted spread (talents.tga: the Spellbook spread with the Talents bookmark lit and four of the book's own tab
-- plates added; Workspace/BuildData/output/book_talents_sketch/ta_art.py), live text and the book's own pieces (the
-- Spellbook's slot frame, gold ring and ribbons; the Reputation page's bars; the gear flyout's plate and arrow).
--
-- Forever's talents (Camelot's ClassTalentsFrame): one trait tree for the class, its three talent trees GROUPS of it
-- (C_Traits.GetGroupDisplayInfoByTreeID: name, icon), each talent a node of one group, laid 4 columns by 7 rows
-- (posX / posY in steps of 600); a row opens every 5 points spent in its tree (the tree's gates); the arrows are the
-- prerequisites (a node's visibleEdges). One currency, the class's talent points.
--
--   The left page: the three trees, each with its icon in the slot frame, its name, its points and a bar of them (of
--     the most a character can spend); a click picks it. Under them the unspent points, then Apply Changes and Undo
--     on their plates. Viewing the other spec's talents (dual spec): Apply turns Activate.
--   The right page: the picked tree (its name carved: the Spellbook's carvings), its talents in the slot frame with
--     their rank on a small plate (gold maxed, green open or part learned, grey shut), the gold ring on a maxed one, a
--     shut one greyed; the arrows between them; the first row still shut has its gate's points at its left.
--   The ribbons: one a tree (its icon and name), the picked one lit.
--   The banner: Talents; the spec tabs on the book's tab plates (Primary, Secondary: the active one with a tick, a
--     locked one with a lock until dual spec), the search on its plate.
--   Clicks (the game's): a click learns a rank, a right click takes a staged one back (Shift: and the talents that
--     hang on it), Shift with the chat-link modifier links its spell; a drag picks a learned spell up for the bars.
--     Every change is staged until Apply Changes (C_ClassTalents.CommitConfig: a cast, the player's cast bar shows it);
--     Undo drops them (C_Traits.RollbackConfig); with nothing staged and a tree that may be reset, Undo's plate offers
--     Reset Talents (asked first). Nothing changes in a fight (the game's rule); the page still opens to read.
--   The tooltip: the game's (its name, rank, this rank's and the next rank's text, whether it is on your bars, what to
--     click, what it waits for).
--   Search: the typed text marks the talents whose name or text holds it (the others faded, a tree with a match has
--     its ribbon's name lit); the game's own "not on action bar" text marks the learned ones missing from the bars.
--   With a pad (BookPad.lua asks; the game's PlayerSpellsFrame talents footer): every talent a stop, A learns, Y takes
--     a staged rank back, X applies; LB / RB the trees.
--   Inspecting another player's talents and talent build links stay the game's window.
--
-- (2.1.116, the Legacy page: docs/plans/book-legacy.md) One engine for the book's talent trees (CLAUDE.md rule 5):
-- the Legacy window's Trees (BookLegacy.lua) are the same three trees summed up on the left and the picked one on the
-- right, so the page's state and drawing live in Book.TalentEngine(page, src): the Talents page is its first user
-- (src = {}: everything as above), the Legacy Trees its second. src's hooks (all optional):
--   Read(D, page) -> ok    the data in D's shape (groups with id, name, icon, spent, cfg, tree, max; nodes with cfg,
--                          group, col, row; byGroup; gates; left; staged; cannotRefund), page.Look(entry, cfg) to help
--   Icon(t, g)             a tree's picture on a texture (its icon by default)
--   Points(g), Frac(g, D)  a tree's points line and its bar's share
--   LeftLine(D)            the unspent points line; Build(holder, P), Draw(P, D): the page's own parts
--   commit = "traits"      Apply commits each staged tree's config (C_Traits.CommitConfig), Undo rolls each back
--   CanReset(D, page), resetText   Undo's plate as Reset (asked first): the picked tree reset (C_Traits.ResetTree)
--   L                      the layout's changes (the rest the Talents painting's)
--   title, leftName        the banner's and the left page's names (false: none); tabs, ribbons, search = false:
--                          no spec tabs, no ribbons (the page's own), no search field (the page's own calls SearchNow)
--   DefaultPick(D)         the tree shown first
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Txt = Safe.Text
local Book = MelloUI.Book
local W = MelloUI.Widgets
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Talents)")
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local floor, max, min, abs = math.floor, math.max, math.min, math.abs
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
	local ok, a, b, c = pcall(fn, ...)
	if ok then
		return a, b, c
	end
	return nil
end

local function Traits(name, ...)
	return Api("C_Traits", name, ...)
end

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background: talents.tga, made 2026-12-05
-- by ta_art.py; the sketch's places, tal_sketch.py layout A)
--------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local FLY = MEDIA .. "flyout.tga"
local BASE_L = {
	TITLE = { 610, 152, 860, 204 },
	TABS = { { 118, 156, 273, 198 }, { 289, 156, 444, 198 } },   -- the spec tabs' plates (Primary, Secondary)
	APPLY = { 225, 796, 380, 838 }, UNDO = { 409, 796, 564, 838 },
	SEARCH = { 920, 157, 1250, 201 },
	LEFT_NAME = { 214, 240, 580, 286 },   -- the left page's name (engraved live)
	RIGHT_X = 1009.5,                      -- the right page's divider notch: the picked tree's carved name
	RIGHT_NAME = { 828, 240, 1194, 286 },
	-- the left page: a row a tree (the slot frame at full size, 87 x 78), its name and points, its bar
	SUM_Y0 = 352, SUM_PITCH = 118, SUM_X = 136, SUM_W = 87, SUM_H = 78, SUM_TEXT_X = 242, SUM_TEXT_W = 150,
	SUM_HIT = { 128, 640 },                -- the row's click, left to right
	BAR_X = 400, BAR_W = 230, BAR_H = 26, BAR_WELL = { 11, 6, 220, 18 },
	LEFT_Y = 752,                          -- the unspent points line's middle
	-- the right page: the tree's grid (the Spellbook's slot, 70 x 62); columns and rows shrink when a tree has more
	GRID_X0 = 760, GRID_X1 = 1250, GRID_Y0 = 352, GRID_Y1 = 858, COL = 120, ROW = 74, SW = 70, SH = 62,
	COLS = 4, ROWS = 7,
	BADGE_W = 46, BADGE_H = 19,            -- the rank's plate at a slot's foot right (the gear flyout's plate)
	GATE_W = 40,                           -- the gate's number left of its row
	TIP_IN = 4,                            -- an arrow's tip this far into the talent's rim (its hole starts at 5)
	UNDER = 6,                             -- an arrow's tail this far under the talent it leaves
	DIM_A = 0.47, SHUT_A = 0.6,
	-- Forever's grid (posX / posY): a column or row every 600, the trees 4000 apart (the warrior's, seen in wowsim)
	STEP = 600, TREE_GAP = 4000,
	-- the game's own talents window (Camelot's Blizzard_PlayerSpellsFrame.xml, 1618 x 883): a node stands at posX / 10,
	-- posY / 10 under its buttons' top left (TalentButtonUtil.TranslateNodePositionsToAnchorPositions, the pan offsets
	-- a few dozen px) and that area clips (ButtonsParent clipChildren), so a node past it is never seen there
	GAME_W = 1618, GAME_H = 883,
}

-- the gear flyout's dark plate (its name plate)
local FLY_SIZE = 512
local PLATE = { 182, 98, 345, 142 }

-- the arrows (painted, talent_arrows.tga 512 x 256, kept at twice the size drawn): gold when the link is met, iron
-- when not, red when a refund would break it; per look its rod (running right, and turned to run down: lit on its
-- left), its head (pointing right, and down), the elbow (across, then down), and where their lines and tips are
-- (Tools/make_book_arrows.py cuts them and prints this table)
local ARROW_TEX, ARROW_W, ARROW_H, ARROW_K = MEDIA .. "talent_arrows.tga", 512, 256, 0.5
local ARROWS = {
	gold = { rod = { 2, 2, 125, 33 }, rodDown = { 330, 2, 361, 125 }, head = { 129, 2, 170, 59 }, headDown = { 174, 2, 231, 43 }, elbow = { 235, 2, 281, 46 },
		rodMid = 13.3, headMid = 27.7, headLen = 36.4, elbowY = 12.7, elbowX = 31.9 },
	iron = { rod = { 2, 63, 113, 93 }, rodDown = { 365, 2, 395, 113 }, head = { 117, 63, 158, 121 }, headDown = { 162, 63, 220, 104 }, elbow = { 224, 63, 269, 107 },
		rodMid = 12.8, headMid = 28.6, headLen = 36.4, elbowY = 12.8, elbowX = 31.3 },
	red = { rod = { 2, 125, 118, 155 }, rodDown = { 399, 2, 429, 118 }, head = { 122, 125, 163, 184 }, headDown = { 167, 125, 226, 166 }, elbow = { 230, 125, 275, 169 },
		rodMid = 13.0, headMid = 29.0, headLen = 36.4, elbowY = 12.8, elbowX = 31.3 },
}

--------------------------------------------------------------------------------
-- the engine (one per page that shows trees: its own state, parts and drawing; its body is not indented)
--------------------------------------------------------------------------------

function Book.TalentEngine(Page, Src)
Src = Src or {}
local L = Src.L and setmetatable(Src.L, { __index = BASE_L }) or BASE_L
Page.L = L   -- (the tests)
Page.src = Src

--------------------------------------------------------------------------------
-- the data: the game's reads and its rules (Camelot's ClassTalentsFrame, the shared TalentFrameBase and its buttons)
--------------------------------------------------------------------------------

local D = { groups = {}, nodes = {}, byGroup = {}, gates = {}, matches = {} }
Page.D = D   -- (the tests, the dumps)

local function ActiveGroup()
	return Num(Api("C_SpecializationInfo", "GetActiveSpecGroup")) or 1
end

local function DualSpec()
	local fn = rawget(_G, "GetNumSpecGroups")
	local ok, n = pcall(fn or error)
	return ok and (Num(n) or 1) > 1
end

-- the talent window may open (the game's IsTabAvailable: talents from the first point on)
local function CanUse()
	local util = rawget(_G, "PlayerUtil")
	if type(util) == "table" and type(util.CanUseClassTalents) == "function" then
		local ok, yes = pcall(util.CanUseClassTalents)
		if ok then
			return yes == true
		end
	end
	return Api("C_SpecializationInfo", "CanPlayerUseTalentUI") == true
end
Page.CanUse = CanUse

-- the talent's spell, name and icon (the game's TalentUtil: an override name or icon first); cfg: its tree's config
-- (the Legacy trees have one each), the page's by default
local function Look(entryID, cfg)
	local entry = entryID and Traits("GetEntryInfo", cfg or D.cfg, entryID)
	local def = entry and entry.definitionID and Traits("GetDefinitionInfo", entry.definitionID)
	local spell = def and Num(def.spellID)
	local name = def and Txt(def.overrideName)
	if (not name or name == "") and spell then
		name = Txt(Api("C_Spell", "GetSpellName", spell))
	end
	local icon = def and def.overrideIcon
	if not icon and spell then
		icon = Api("C_Spell", "GetSpellTexture", spell)
	end
	return spell, name or "", icon or 134400
end
Page.Look = Look

-- a node's place on the page's grid: its column from its tree's left, its row from the class tree's top
local function Grid(n, g, origin, top)
	n.col = max(0, floor((n.x - origin) / L.STEP + 0.5))
	n.row = max(0, floor((n.y - top) / L.STEP + 0.5))
	g.cols = max(g.cols, n.col + 1)
	g.rows = max(g.rows, n.row + 1)
end

-- every group laid on its grid: a tree's columns from its own left, unless it truly starts further right (worked out
-- from the others: the trees TREE_GAP apart)
local function Lay(top)
	local base
	for i, g in ipairs(D.groups) do
		if g.minX then
			local o = g.minX - (i - 1) * L.TREE_GAP
			base = base and min(base, o) or o
		end
	end
	for i, g in ipairs(D.groups) do
		local origin = g.minX or 0
		if base and g.minX then
			local k = floor((g.minX - base - (i - 1) * L.TREE_GAP) / L.STEP + 0.5)
			origin = g.minX - max(0, k) * L.STEP
		end
		g.origin = g.minX and origin or nil
		g.cols, g.rows = L.COLS, L.ROWS
		for _, n in ipairs(D.byGroup[i]) do
			Grid(n, g, origin, top)
		end
	end
end

-- one talent read onto its tree; the class tree's top with it. `own`: it is in the tree's own group, so the tree's
-- left counts it
local function Take(id, n, at, x, y, top, own)
	local entry = (n.activeEntry and n.activeEntry.entryID) or (n.entryIDs and n.entryIDs[1])
	local spell, name, icon = Look(entry)
	local node = { id = id, info = n, group = at, entry = entry, spell = spell, name = name, icon = icon, x = x, y = y }
	node.canBuy = n.canPurchaseRank == true and not D.locked and D.left > 0
	node.canRefund = n.canRefundRank == true and not D.locked and (Num(n.ranksPurchased) or 0) > 0
	D.nodes[id] = node
	table.insert(D.byGroup[at], node)
	if own then
		local g = D.groups[at]
		g.minX = g.minX and min(g.minX, x) or x
	end
	return top and min(top, y) or y
end

-- the tree a talent in none of the trees' groups stands in (the trees laid): the one whose own columns and rows hold
-- it; nil for one standing between the trees or above or under them -- that one would grow a tree, so it stays out
local function TreeAt(x, y, top)
	local row = floor((y - top) / L.STEP + 0.5)
	if row < 0 or row >= L.ROWS then
		return nil
	end
	for i, g in ipairs(D.groups) do
		local col = g.origin and floor((x - g.origin) / L.STEP + 0.5)
		if col and col >= 0 and col < L.COLS then
			return i
		end
	end
	return nil
end

-- the node's look, the game's first match (TalentButtonBase: UpdateVisualState; Camelot's colours)
local function State(n)
	local i = n.info
	local bought = Num(i.ranksPurchased) or 0
	local rank, top = Num(i.currentRank) or 0, Num(i.maxRanks) or 1
	if bought > 0 and i.meetsEdgeRequirements == false then
		return "invalid"
	end
	if rank >= top then
		return "maxed"
	end
	if n.canBuy then
		return "selectable"
	end
	if bought > 0 or rank > 0 then
		return "normal"
	end
	if i.isAvailable == false then
		return "gated"
	end
	if i.meetsEdgeRequirements == false or D.locked then
		return "locked"
	end
	return "disabled"
end
Page.State = State

local function GroupOf(info)
	for _, id in ipairs(info.groupIDs or {}) do
		local at = D.groupAt[id]
		if at then
			return at
		end
	end
	return nil
end

-- everything read again: the viewed spec's config, its tree, its groups and their points, every node, the gates (a
-- source of its own reads its trees itself: Src.Read)
local function Read()
	if Src.Read then
		wipe(D.groups)
		wipe(D.nodes)
		wipe(D.byGroup)
		wipe(D.gates)
		return Src.Read(D, Page)
	end
	wipe(D.groups)
	wipe(D.nodes)
	wipe(D.byGroup)
	wipe(D.gates)
	D.groupAt = {}
	D.active = ActiveGroup()
	D.dual = DualSpec()
	local tab = Page.tab or D.active
	if tab ~= 1 and not D.dual then
		tab = 1
	end
	Page.tab = tab
	D.locked = tab ~= D.active
	local cfg = Num(Api("C_SpecializationInfo", "GetCombatConfigIDForSpecGroup", tab))
	if not cfg and not D.locked then
		cfg = Num(Api("C_ClassTalents", "GetActiveConfigID"))
	end
	D.cfg = cfg
	local info = cfg and Traits("GetConfigInfo", cfg)
	D.tree = info and info.treeIDs and Num(info.treeIDs[1]) or nil
	if not D.tree then
		return false
	end
	local tree = Traits("GetTreeInfo", cfg, D.tree)
	D.cannotRefund = tree and tree.cannotRefund == true
	local shows = Traits("GetGroupDisplayInfoByTreeID", D.tree) or {}
	local ids = {}
	for _, g in ipairs(shows) do
		ids[#ids + 1] = g
	end
	table.sort(ids, function(a, b)
		return (Num(a.orderIndex) or 0) < (Num(b.orderIndex) or 0)
	end)
	local groupIDs = {}
	for i, g in ipairs(ids) do
		D.groups[i] = { id = g.groupID, name = Txt(g.displayName) or "", icon = g.icon, spent = 0 }
		D.groupAt[g.groupID] = i
		D.byGroup[i] = {}
		groupIDs[i] = g.groupID
	end
	for _, c in ipairs(Traits("GetGroupCurrencyInfo", cfg, groupIDs) or {}) do
		local at = D.groupAt[c.traitNodeGroupID]
		local cur = c.currencyInfos and c.currencyInfos[1]
		if at and cur then
			D.groups[at].spent = Num(cur.spent) or 0
		end
	end
	local cur = (Traits("GetTreeCurrencyInfo", cfg, D.tree, false) or {})[1] or {}
	D.left, D.max = Num(cur.quantity) or 0, Num(cur.maxQuantity) or 0
	D.staged = Traits("ConfigHasStagedChanges", cfg) == true
	local top, loose
	for _, id in ipairs(Traits("GetTreeNodes", D.tree) or {}) do
		local n = Traits("GetNodeInfo", cfg, id)
		local kind = n and Num(n.type)
		local x, y = Num(n and n.posX) or 0, Num(n and n.posY) or 0
		-- (not visible, a sub-tree's pick, or a node the game's own window clips -- the Holy priest's "Holy
		-- Specialization" at posY 21300, 2130 px under a window 883 tall, which grew the tree to 8 x 33 and bunched
		-- it in a corner: never built, as the game's)
		if n and n.isVisible and kind ~= 3 and x <= L.GAME_W * 10 and y <= L.GAME_H * 10 then
			local at = GroupOf(n)
			if at then
				top = Take(id, n, at, x, y, top, true)
			else
				loose = loose or {}
				loose[#loose + 1] = { id, n, x, y }
			end
		end
	end
	Lay(top or 0)
	-- (2.1.116; the user, 2026-12-06: "Check talent trees for all other classes so that we dont have the problem
	-- like we had with the Priest Holy Talents" -- every class's tables run through this page: the mage's Arcane
	-- Wrath of an earlier build stood under Arcane Blast in none of the trees' groups, shown in the game's window
	-- and missing here) a talent in none of the trees' groups goes to the tree it stands in
	if loose then
		local took = false
		for _, s in ipairs(loose) do
			local at = TreeAt(s[3], s[4], top or 0)
			if at then
				Take(s[1], s[2], at, s[3], s[4], top)
				took = true
			end
		end
		if took then
			Lay(top or 0)
		end
	end
	-- the gates: per tree its first row still shut (the game's: its gate left of its top left node)
	for _, gate in ipairs(tree and tree.gates or {}) do
		local n = D.nodes[gate.topLeftNodeID]
		local g = n and D.groups[n.group]
		local cond = n and Traits("GetConditionInfo", cfg, gate.conditionID, false, g.name)
		if cond and cond.isMet == false then
			local have = D.gates[n.group]
			if not have or n.row < have.node.row then
				D.gates[n.group] = { node = n, need = Num(cond.spentAmountRequired) or 0, cond = gate.conditionID }
			end
		end
	end
	return true
end
Page.Read = Read

-- the action bar status of a learned talent's spell (SpellSearchUtil's, as the game's tooltip reads it)
local BAR_LINES = { [2] = "TALENT_BUTTON_TOOLTIP_NOT_ON_ACTION_BAR", [3] = "TALENT_BUTTON_TOOLTIP_ON_INACTIVE_BONUSBAR",
	[4] = "TALENT_BUTTON_TOOLTIP_ON_DISABLED_ACTIONBAR" }
local function BarStatus(n)
	if D.staged or not n.spell then
		return nil
	end
	local util = rawget(_G, "SpellSearchUtil")
	if type(util) == "table" and type(util.GetActionBarStatusForTraitNode) == "function" then
		local ok, s = pcall(util.GetActionBarStatusForTraitNode, n.info, n.spell)
		return ok and Num(s) or nil
	end
	return nil
end

-- missing from the bars (ClassTalentUtil.IsTalentMissingFromActionBars): learned, not passive, on no bar
local function Missing(n)
	local i = n.info
	if not (i.entryIDsWithCommittedRanks and #i.entryIDsWithCommittedRanks > 0) or not n.spell then
		return false
	end
	if Api("C_Spell", "IsSpellPassive", n.spell) == true then
		return false
	end
	return Api("C_ActionBar", "IsOnBarOrSpecialBar", n.spell) == false
end

--------------------------------------------------------------------------------
-- the parts (made with the page)
--------------------------------------------------------------------------------

local P = { rows = {}, slots = {}, edges = {}, ribbons = {}, slotOf = {} }
Page.parts = P

local function Texture(parent, layer, sub)
	return parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
end

local function Fly(t, r)
	t:SetTexture(FLY)
	t:SetTexCoord(r[1] / FLY_SIZE, r[3] / FLY_SIZE, r[2] / FLY_SIZE, r[4] / FLY_SIZE)
end

-- the Spellbook's shared pieces: the slot frame round an icon, the gold ring, its ribbons, the carved names
local function Spells()
	return Book.Pages.spellbook and Book.Pages.spellbook.Shared
end

local function SlotPlace(n)
	local g = D.groups[n.group]
	local cols, rows = g and g.cols or L.COLS, g and g.rows or L.ROWS
	local colW = min(L.COL, (L.GRID_X1 - L.GRID_X0 - L.SW) / max(1, cols - 1))
	local rowH = min(L.ROW, (L.GRID_Y1 - L.GRID_Y0 - L.SH) / max(1, rows - 1))
	local x0 = (L.GRID_X0 + L.GRID_X1) / 2 - ((cols - 1) * colW + L.SW) / 2
	local y0 = L.GRID_Y0
	if L.MIDDLE_Y then
		y0 = (L.GRID_Y0 + L.GRID_Y1) / 2 - ((rows - 1) * rowH + L.SH) / 2
	end
	return x0 + n.col * colW, y0 + n.row * rowH
end
Page.SlotPlace = SlotPlace

local Slot_OnEnter, Slot_OnLeave, Slot_OnClick, Slot_OnDragStart

local function MakeSlot(holder, i)
	local s = CreateFrame("Button", nil, holder)
	s:SetFrameLevel(holder:GetFrameLevel() + 6)
	s:RegisterForClicks("LeftButtonDown", "RightButtonDown")
	s:RegisterForDrag("LeftButton")
	s.icon = Texture(s, "ARTWORK", 1)
	s.frame = Texture(s, "ARTWORK", 2)
	s.ring = Texture(s, "OVERLAY", 1)
	s.light = Texture(s, "OVERLAY", 2)
	s.light:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	s.light:SetBlendMode("ADD")
	s.light:Hide()
	s.badge = Texture(s, "OVERLAY", 3)
	Fly(s.badge, PLATE)
	s.rank = W.Text(s, "GameFontNormalSmall")
	s.rank:SetDrawLayer("OVERLAY", 7)   -- (over its plate)
	s.rank:SetJustifyH("CENTER")
	s.rank:SetWordWrap(false)
	s.index = i
	Perf.SetScript(s, "OnEnter", Slot_OnEnter)
	Perf.SetScript(s, "OnLeave", Slot_OnLeave)
	Perf.SetScript(s, "OnClick", Slot_OnClick)
	Perf.SetScript(s, "OnDragStart", Slot_OnDragStart)
	return s
end

local function SlotAt(i)
	local s = P.slots[i]
	if not s then
		s = MakeSlot(P.holder, i)
		P.slots[i] = s
	end
	return s
end

-- an arrow: its rods and elbow under the talents, its head on the talent it points into (over that one's rim, under
-- the talent it leaves: the rows' frame levels fall downwards)
local function EdgeAt(i)
	local e = P.edges[i]
	if not e then
		e = { shaft = Texture(P.art, "ARTWORK", 3), shaft2 = Texture(P.art, "ARTWORK", 3),
			elbow = Texture(P.art, "ARTWORK", 4), head = Texture(P.art, "OVERLAY", 4) }
		for _, t in ipairs({ e.shaft, e.shaft2, e.elbow, e.head }) do
			t:SetTexture(ARROW_TEX)
		end
		P.edges[i] = e
	end
	return e
end

-- a piece of the arrows' picture (flip: mirrored, for an arrow that runs left)
local function Piece(t, x0, y0, x1, y1, flip)
	if flip then
		x0, x1 = x1, x0
	end
	t:SetTexCoord(x0 / ARROW_W, x1 / ARROW_W, y0 / ARROW_H, y1 / ARROW_H)
end

-- a rod from x, y (its line) len units right, or down; as much of the painted rod as it needs, stretched only when
-- the rod is longer than the painting's
local function Rod(t, set, down, x, y, len)
	local r = down and set.rodDown or set.rod
	local mid = set.rodMid * ARROW_K
	local w, h = (r[3] - r[1]) * ARROW_K, (r[4] - r[2]) * ARROW_K
	len = max(1, len)
	if down then
		Piece(t, r[1], r[2], r[3], r[2] + (r[4] - r[2]) * min(1, len / h))
		Book.Rect(t, x - mid, y, x - mid + w, y + len)
	else
		Piece(t, r[1], r[2], r[1] + (r[3] - r[1]) * min(1, len / w), r[4])
		Book.Rect(t, x, y - mid, x + len, y - mid + h)
	end
	t:Show()
end

-- an arrowhead with its tip at x, y, pointing down, right or left; where its base starts (the rod runs into it)
local function Head(t, set, way, x, y)
	local mid, len = set.headMid * ARROW_K, set.headLen * ARROW_K
	local r = way == "down" and set.headDown or set.head
	local w, h = (r[3] - r[1]) * ARROW_K, (r[4] - r[2]) * ARROW_K
	Piece(t, r[1], r[2], r[3], r[4], way == "left")
	if way == "down" then
		Book.Rect(t, x - mid, y - len, x - mid + w, y - len + h)
	elseif way == "left" then
		Book.Rect(t, x - (w - len), y - mid, x - (w - len) + w, y - mid + h)
	else
		Book.Rect(t, x - len, y - mid, x - len + w, y - mid + h)
	end
	t:Show()
	return way == "down" and y - len or (way == "left" and x + len or x - len)
end

-- the elbow with its across leg's line at y and its down leg's at x (flip: coming from the right); its left, right, foot
local function Elbow(t, set, x, y, flip)
	local r = set.elbow
	local w, h = (r[3] - r[1]) * ARROW_K, (r[4] - r[2]) * ARROW_K
	local ex, ey = set.elbowX * ARROW_K, set.elbowY * ARROW_K
	Piece(t, r[1], r[2], r[3], r[4], flip)
	local left = flip and x - (w - ex) or x - ex
	Book.Rect(t, left, y - ey, left + w, y - ey + h)
	t:Show()
	return left, left + w, y - ey + h
end

--------------------------------------------------------------------------------
-- the page drawn
--------------------------------------------------------------------------------

local COLOURS = {
	maxed = "YELLOW_FONT_COLOR", selectable = "GREEN_FONT_COLOR", normal = "GREEN_FONT_COLOR",
	invalid = "RED_FONT_COLOR", gated = "DISABLED_FONT_COLOR", locked = "DISABLED_FONT_COLOR",
	disabled = "DISABLED_FONT_COLOR",
}
local FALLBACK = { maxed = { 1, 0.82, 0 }, selectable = { 0.1, 1, 0.1 }, normal = { 0.1, 1, 0.1 },
	invalid = { 1, 0.13, 0.13 }, gated = { 0.5, 0.5, 0.5 }, locked = { 0.5, 0.5, 0.5 }, disabled = { 0.5, 0.5, 0.5 } }

local function Colour(state)
	local c = rawget(_G, COLOURS[state] or "")
	if type(c) == "table" and c.GetRGB then
		return c:GetRGB()
	end
	local f = FALLBACK[state] or FALLBACK.disabled
	return f[1], f[2], f[3]
end

local function DrawSlot(s, n)
	s.node = n
	s:SetFrameLevel(P.holder:GetFrameLevel() + 6 + max(0, 12 - n.row))   -- (a row over the next: the arrows' heads)
	local x, y = SlotPlace(n)
	Book.Rect(s, x, y, x + L.SW, y + L.SH)
	local S = Spells()
	if S then
		S.InFrame(s.frame, s.icon, x, y, x + L.SW, y + L.SH)
		S.Art(s.ring, "ring")
		local sl = S.L
		Book.Rect(s.ring, x + sl.RING_X, y + sl.RING_Y, x + sl.RING_X + sl.RING_W, y + sl.RING_Y + sl.RING_H)
	end
	Book.Rect(s.light, x + 7, y + 6, x + L.SW - 7, y + L.SH - 6)
	s.icon:SetTexture(n.icon)
	local state = State(n)
	s.state = state
	local shut = state == "gated" or state == "locked" or state == "disabled"
	s.icon:SetDesaturated(shut)
	s.icon:SetVertexColor(1, state == "invalid" and 0.45 or 1, state == "invalid" and 0.45 or 1)
	s.ring:SetShown(state == "maxed")
	local bx, by = x + L.SW - L.BADGE_W + 8, y + L.SH - L.BADGE_H + 5
	Book.Rect(s.badge, bx, by, bx + L.BADGE_W, by + L.BADGE_H)
	s.rank:ClearAllPoints()
	s.rank:SetPoint("CENTER", s.badge, "CENTER", 0, 0)
	s.rank:SetText(("%d/%d"):format(Num(n.info.currentRank) or 0, Num(n.info.maxRanks) or 1))
	s.rank:SetTextColor(Colour(state))
	local match = D.searching and D.matches[n.id]
	s.light:SetShown(match == true)
	s:SetAlpha((D.searching and not match) and L.DIM_A or (shut and L.SHUT_A or 1))
	s:Show()
end

-- an arrow's look, the game's (TalentEdgeArrowMixin: UpdateState): red when a refund would break the link (the talent
-- it leaves is out of order, or the one it leads to is while the first is full), gold when met, iron when not
local function EdgeLook(from, to, edge)
	local a = State(from)
	if a == "invalid" or (a == "maxed" and State(to) == "invalid") then
		return "red"
	end
	return edge.isActive == true and "gold" or "iron"
end
Page.EdgeLook = EdgeLook

-- one arrow from talent n (slot) into talent to (its slot: the head goes on it, and both fade with it)
local function DrawEdge(e, n, to, target, edge)
	local look = EdgeLook(n, to, edge)
	local set = ARROWS[look]
	e.look = look
	e.head:SetParent(target)
	e.head:SetDrawLayer("OVERLAY", 4)
	local ax, ay = SlotPlace(n)
	local bx, by = SlotPlace(to)
	local acx, bcx = ax + L.SW / 2, bx + L.SW / 2
	local cy = ay + L.SH / 2
	e.shaft2:Hide()
	e.elbow:Hide()
	if abs(acx - bcx) < 1 then
		-- straight down
		local from = ay + L.SH - L.UNDER
		local base = Head(e.head, set, "down", bcx, by + L.TIP_IN)
		Rod(e.shaft, set, true, acx, from, base + 3 - from)
	elseif abs(ay - by) < 1 then
		-- straight across (leftward arrows do not occur in Forever's trees; drawn mirrored if one ever does)
		if bx > ax then
			local from = ax + L.SW - L.UNDER
			local base = Head(e.head, set, "right", bx + L.TIP_IN, cy)
			Rod(e.shaft, set, false, from, cy, base + 3 - from)
		else
			local base = Head(e.head, set, "left", bx + L.SW - L.TIP_IN, cy)
			Rod(e.shaft, set, false, base - 3, cy, ax + L.UNDER - (base - 3))
		end
	else
		-- across to above the talent, round the elbow, then down
		local right = bcx > acx
		local left, rightX, foot = Elbow(e.elbow, set, bcx, cy, not right)
		if right then
			local from = ax + L.SW - L.UNDER
			Rod(e.shaft, set, false, from, cy, left + 2 - from)
		else
			Rod(e.shaft, set, false, rightX - 2, cy, ax + L.UNDER - (rightX - 2))
		end
		local base = Head(e.head, set, "down", bcx, by + L.TIP_IN)
		Rod(e.shaft2, set, true, bcx, foot - 2, base + 3 - (foot - 2))
	end
	local a = target:GetAlpha()
	e.shaft:SetAlpha(a)
	e.shaft2:SetAlpha(a)
	e.elbow:SetAlpha(a)
end

-- the arrows of the shown tree: from a talent to each it leads to (the game's edges)
local function DrawEdges(group)
	local list = D.byGroup[group] or {}
	local slotOf = P.slotOf
	wipe(slotOf)
	for i, n in ipairs(list) do
		slotOf[n.id] = P.slots[i]
	end
	local k = 0
	for _, n in ipairs(list) do
		for _, edge in ipairs(n.info.visibleEdges or {}) do
			local to = D.nodes[edge.targetNode]
			local target = to and to.group == group and slotOf[to.id]
			-- (2.1.116; seen on the druid's Balance tree, 2026-12-06: an arrowhead on top of Nature's Majesty with
			-- no arrow to it) an arrow never runs back up the tree. The game's tables hold a few links both ways
			-- (the druid's Nature's Majesty and Nature's Splendor, the hunter's Intimidation and Bestial Wrath: the
			-- game's window draws a head at each end); the half that runs down says the link, the other put its
			-- head on the upper talent's top, as if the talent above led to it
			if target and to.row >= n.row then
				k = k + 1
				DrawEdge(EdgeAt(k), n, to, target, edge)
			end
		end
	end
	for i = k + 1, #P.edges do
		local e = P.edges[i]
		e.shaft:Hide()
		e.shaft2:Hide()
		e.elbow:Hide()
		e.head:Hide()
		e.look = nil
	end
end

local function DrawGate(group)
	local gate = D.gates[group]
	P.gate:SetShown(gate ~= nil)
	P.gateHit:SetShown(gate ~= nil)
	if gate then
		local x, y = SlotPlace(gate.node)
		Book.Rect(P.gate, x - L.GATE_W - 6, y, x - 6, y + L.SH)
		P.gate:SetText(gate.need)
		Book.Rect(P.gateHit, x - L.GATE_W - 6, y, x - 6, y + L.SH)
		P.gateHit.need = gate.need
	end
end

local function DrawRibbons()
	local S = Spells()
	for i, r in ipairs(P.ribbons) do
		local g = D.groups[i]
		r:SetShown(g ~= nil)
		r.art:SetShown(g ~= nil)
		if g then
			local picked = i == Page.pick
			r.rest:SetShown(not picked)
			r.lit:SetShown(picked)
			r.icon:SetTexture(g.icon)
			r.label:SetText(g.name)
			if S then
				Book.Fit(r.label, U(S.L.RIB_NAME[3]))
			end
			local lit = picked or (D.searching and D.found[i])
			Book.Light(r.label, lit and "lit" or "plate")
			r.tipTitle = g.name
		end
	end
end

local function DrawSummary()
	local most = D.max > 0 and D.max or 1
	for i, row in ipairs(P.rows) do
		local g = D.groups[i]
		row:SetShown(g ~= nil)
		if g then
			if Src.Icon then
				Src.Icon(row.icon, g)
			else
				row.icon:SetTexture(g.icon)
			end
			row.name:SetText(g.name)
			Book.Fit(row.name, U(L.SUM_TEXT_W))   -- (a long tree name, the Legacy's "Resourcefulness")
			row.points:SetText(Src.Points and Src.Points(g)
				or (g.spent == 1 and Tr("1 point") or Tr("%d points"):format(g.spent)))
			row.ring:SetShown(i == Page.pick)
			local w = L.BAR_WELL
			local Tree = Book.Tree
			local frac = Src.Frac and Src.Frac(g, D) or g.spent / most
			Tree.Fill(row.fill, L.BAR_X + w[1], row.y + w[2], L.BAR_X + w[3], row.y + w[4], min(1, frac),
				rawget(_G, "NORMAL_FONT_COLOR"))
		end
	end
	P.left:SetText(Src.LeftLine and Src.LeftLine(D) or ("%s: %d"):format(G("UNSPENT_POINTS", "Unspent Talents"), D.left))
	if Src.Draw then
		Src.Draw(P, D)
	end
end

-- the spec tabs: the viewed one lit, the active one ticked, a locked one with the lock
local TICK = "|T" .. MEDIA .. "reputation_states.tga:14:16:0:0:512:256:144:172:142:167|t"
local function LockMark()
	local fn = rawget(_G, "CreateAtlasMarkup")
	local ok, s = pcall(fn or error, "Talents-lock-c60", 10, 14)
	return ok and type(s) == "string" and s or ""
end

local function DrawTabs()
	for i, b in ipairs(P.tabs) do
		local name = i == 1 and G("DUAL_SPEC_PRIMARY", "Primary") or G("DUAL_SPEC_SECONDARY", "Secondary")
		local open = i == 1 or D.dual
		b:SetEnabled(open)
		b:SetPicked(i == Page.tab)
		b.text:SetText(name .. (i == D.active and (" " .. TICK) or (not open and (" " .. LockMark()) or "")))
		Book.Fit(b.text, U(L.TABS[i][3] - L.TABS[i][1] - 24))
		-- (a locked tab: the game's own words for when dual spec comes)
		b.tipTitle = not open and name or nil
		b.tipLine = not open and G("TALENT_SPEC_LOCKED", "Locked") or nil
	end
end

local function DrawButtons()
	local fight = InCombatLockdown()
	if D.locked then
		P.apply.text:SetText(G("TALENT_SPEC_ACTIVATE", "Activate"))
		P.apply:SetEnabled(not fight and not D.commit and D.dual)
	else
		P.apply.text:SetText(G("TALENT_FRAME_APPLY_BUTTON_TEXT", "Apply Changes"))
		-- (a source of its own: no class talent rule over it)
		local can = true
		if Src.commit ~= "traits" then
			can = Api("C_ClassTalents", "CanChangeTalents")
		end
		P.apply:SetEnabled(D.staged and not D.commit and not fight and can ~= false)
	end
	Book.Fit(P.apply.text, U(L.APPLY[3] - L.APPLY[1] - 24))
	-- Undo with staged changes; else Reset Talents where the tree may be reset (Forever's may not: cannotRefund; a
	-- source's own rule: Src.CanReset)
	if Src.CanReset then
		P.reset = not D.staged and not D.locked and Src.CanReset(D, Page) == true
	else
		P.reset = not D.staged and not D.cannotRefund and not D.locked
	end
	P.undo.text:SetText(P.reset and G("TALENT_FRAME_RESET_BUTTON_DROPDOWN_TITLE", "Reset Talents") or Tr("Undo"))
	Book.Fit(P.undo.text, U(L.UNDO[3] - L.UNDO[1] - 24))
	P.undo:SetEnabled(not D.commit and not fight and not D.locked and (D.staged or P.reset))
	P.undo.tipTitle = P.reset and G("TALENT_FRAME_RESET_BUTTON_TOOLTIP", "Reset All Talents")
		or G("TALENT_FRAME_DISCARD_CHANGES_BUTTON_TOOLTIP", "Undo Pending Changes")
end

-- the right page: the picked tree
local function DrawTree()
	local group = Page.pick
	local g = D.groups[group]
	local name = g and g.name or ""
	P.treeName:SetText(name)
	Book.Fit(P.treeName, U(L.RIGHT_NAME[3] - L.RIGHT_NAME[1] - 20))
	if P.carving then
		Book.Carve(P.carving, name ~= "" and name or nil, L.RIGHT_X)
	end
	local list = D.byGroup[group] or {}
	for i, n in ipairs(list) do
		DrawSlot(SlotAt(i), n)
	end
	for i = #list + 1, #P.slots do
		P.slots[i]:Hide()
		P.slots[i].node = nil
	end
	DrawEdges(group)
	DrawGate(group)
end

local function Draw()
	if not P.built then
		return
	end
	DrawSummary()
	DrawTabs()
	DrawButtons()
	DrawRibbons()
	DrawTree()
	if P.over and P.over:IsShown() and P.over.node then
		Slot_OnEnter(P.over)
	end
end
Page.Draw = Draw

-- the search's marks: the talents whose name or text holds the typed text (the game's own "not on action bar" text:
-- the learned ones missing from the bars)
local function Holds(hay, find)
	return type(hay) == "string" and hay:lower():find(find, 1, true) ~= nil
end

local function Search()
	wipe(D.matches)
	D.found = {}
	local text = D.searching
	if not text then
		return
	end
	local find = text:lower()
	local bars = Holds(G("TALENT_FRAME_SEARCH_NOT_ON_ACTIONBAR", "Not on action bar"), find)
	for id, n in pairs(D.nodes) do
		local hit = Holds(n.name, find)
		if not hit and n.spell then
			hit = Holds(Txt(Api("C_Spell", "GetSpellDescription", n.spell)), find)
		end
		if not hit and bars then
			hit = Missing(n)
		end
		if hit then
			D.matches[id] = true
			D.found[n.group] = true
		end
	end
end

-- the default tree: the one with the most points (the first when none has any)
local function DefaultPick()
	if Src.DefaultPick then
		return Src.DefaultPick(D)
	end
	local best, most = 1, -1
	for i, g in ipairs(D.groups) do
		if g.spent > most then
			best, most = i, g.spent
		end
	end
	return best
end

local function Update()
	if not P.built then
		return
	end
	Read()
	if not (Page.pick and D.groups[Page.pick]) then
		Page.pick = DefaultPick()
	end
	Search()
	Draw()
end
Page.Update = Update

function Page.Pick(i)
	if D.groups[i] and Page.pick ~= i then
		local was = Page.pick
		Page.pick = i
		Draw()
		Book.TurnView(Page, was, i)   -- (the leaf turns, by the ribbons' order: BookTurn.lua)
	end
end

function Page.SetTab(i)
	if i == Page.tab or (i ~= 1 and not D.dual) then
		return
	end
	Page.tab = i
	MelloUI:PlayUISound("tab")
	Update()
end

--------------------------------------------------------------------------------
-- clicks and the tooltip (the game's TalentButtonSpend, TalentDisplay, the frame's purchase calls)
--------------------------------------------------------------------------------

local function Error(msg)
	local f = rawget(_G, "UIErrorsFrame")
	if f and msg then
		if not pcall(f.AddExternalErrorMessage, f, msg) then
			pcall(f.AddMessage, f, msg, 1, 0.1, 0.1)
		end
	end
end

local function Busy()
	if D.commit then
		Error(G("TALENT_FRAME_CONFIG_OPERATION_TOO_FAST", "Talent operation still in progress, try again later."))
		return true
	end
	return InCombatLockdown()
end

function Page.Buy(n)
	if not n or not n.canBuy or Busy() then
		return false
	end
	if Traits("PurchaseRank", n.cfg or D.cfg, n.id) then
		MelloUI:PlayUISound("talent_spend")
		Update()
		return true
	end
	Error(G("GENERIC_TRAIT_FRAME_INTERNAL_ERROR", "Internal error. Try again later."))
	return false
end

function Page.Refund(n, clearEdges)
	if not n or not n.canRefund or Busy() then
		return false
	end
	if Traits("RefundRank", n.cfg or D.cfg, n.id, clearEdges and true or false) then
		MelloUI:PlayUISound("talent_refund")
		Update()
		return true
	end
	Error(G("GENERIC_TRAIT_FRAME_INTERNAL_ERROR", "Internal error. Try again later."))
	return false
end

-- the commit's end: the config read again (TRAIT_CONFIG_UPDATED, CONFIG_COMMIT_FAILED, or 6 s with neither)
local function Committed()
	if D.commit then
		D.commit = nil
		Update()
	end
end

function Page.Apply()
	if D.locked then
		if not InCombatLockdown() and D.dual and not D.commit then
			D.commit = true
			MelloUI:PlayUISound("talent_spec")
			Api("C_SpecializationInfo", "SetActiveSpecGroup", Page.tab)
			C_Timer.After(10, Committed)
			Draw()
		end
		return
	end
	if not D.staged or Busy() then
		return
	end
	D.commit = true
	MelloUI:PlayUISound("talent_apply")
	local done
	if Src.commit == "traits" then
		done = Page.EachStaged(function(cfg)
			return Traits("CommitConfig", cfg)
		end)
	else
		done = Api("C_ClassTalents", "CommitConfig", nil)
	end
	if not done then
		D.commit = nil
		Error(G("GENERIC_TRAIT_FRAME_INTERNAL_ERROR", "Internal error. Try again later."))
	else
		C_Timer.After(6, Committed)
	end
	Update()
end

function Page.Undo()
	if Busy() or D.locked then
		return
	end
	if D.staged then
		if Src.commit == "traits" then
			Page.EachStaged(function(cfg)
				return Traits("RollbackConfig", cfg)
			end)
		else
			Traits("RollbackConfig", D.cfg)
		end
		Update()
	elseif P.reset then
		-- (a source of its own: the picked tree, in its own config)
		local g = Src.commit == "traits" and D.groups[Page.pick] or nil
		MelloUI:Confirm({
			text = g and Src.resetText and Src.resetText:format(g.name)
				or Tr("Reset every talent? It takes effect when you apply the changes."),
			accept = g and G("TALENT_FRAME_RESET_BUTTON_DROPDOWN_TITLE", "Reset")
				or G("TALENT_FRAME_RESET_BUTTON_DROPDOWN_ALL", "All"),
			onAccept = function()
				if not Busy() then
					if g then
						Traits("ResetTree", g.cfg, g.tree)
					else
						Traits("ResetTree", D.cfg, D.tree)
					end
					Update()
				end
			end,
		})
	end
end

-- each tree's own config with changes staged (a source of its own: Src.commit = "traits"), fn(cfg) on each; true
-- when every call said yes and there was one
function Page.EachStaged(fn)
	local seen, any, all = {}, false, true
	for _, g in ipairs(D.groups) do
		local cfg = g.cfg
		if cfg and not seen[cfg] then
			seen[cfg] = true
			if Traits("ConfigHasStagedChanges", cfg) == true then
				any = true
				all = (fn(cfg) and true or false) and all
			end
		end
	end
	return any and all
end

local function Line(fn, ...)
	local f = rawget(_G, fn)
	if type(f) == "function" then
		pcall(f, GameTooltip, ...)
		return true
	end
	return false
end

local function Blank()
	if not Line("GameTooltip_AddBlankLineToTooltip") then
		GameTooltip:AddLine(" ")
	end
end

local function Coloured(text, colour)
	local c = rawget(_G, colour)
	if type(c) == "table" and c.GetRGB then
		GameTooltip:AddLine(text, c.r, c.g, c.b, true)
	else
		GameTooltip:AddLine(text, 1, 1, 1, true)
	end
end

-- a rank's text (the game's AppendInfo of the trait entry; its spell's description where that is missing)
local function RankText(entry, rank, spell)
	if GameTooltip.AppendInfo and pcall(GameTooltip.AppendInfo, GameTooltip, "GetTraitEntry", entry.entryID, rank) then
		return
	end
	local d = spell and Txt(Api("C_Spell", "GetSpellDescription", spell))
	if d and d ~= "" then
		GameTooltip:AddLine(d, 1, 0.82, 0, true)
	end
end

-- the conditions the talent waits for (the game's AddConditionsToTooltip: the highest gate, the lowest unmet level)
local function Conditions(n)
	local g = D.groups[n.group]
	local best, bestNeed, met = nil, nil, {}
	local conds = {}
	for _, id in ipairs(n.info.conditionIDs or {}) do
		local c = Traits("GetConditionInfo", n.cfg or D.cfg, id, false, g and g.name or "")
		if c then
			conds[#conds + 1] = { id = id, c = c }
			if c.isSufficient and c.isMet then
				met[c.type] = true
			end
			local need = Num(c.spentAmountRequired)
			if c.isGate and need and (not bestNeed or need > bestNeed) then
				best, bestNeed = id, need
			end
		end
	end
	local spaced = false
	for _, it in ipairs(conds) do
		local c = it.c
		local show = c.tooltipText ~= nil and not (not c.isMet and met[c.type]) and not (c.isGate and it.id ~= best)
		if show then
			if not spaced then
				Blank()
				spaced = true
			end
			Coloured(c.tooltipText, "HIGHLIGHT_FONT_COLOR")
		end
	end
	-- (Camelot's rule: any arrow into it not met)
	local edges, allOn = 0, true
	for _, other in pairs(D.nodes) do
		for _, e in ipairs(other.info.visibleEdges or {}) do
			if e.targetNode == n.id then
				edges = edges + 1
				allOn = allOn and e.isActive == true
			end
		end
	end
	if edges > 0 and not allOn then
		Blank()
		Coloured(G("GENERIC_TRAIT_FRAME_EDGE_REQUIREMENTS_BUTTON_TOOLTIP", "Requires all preceding talents"),
			"RED_FONT_COLOR")
	end
end

local function Tooltip(s)
	local n = s.node
	if not n then
		return
	end
	local i = n.info
	GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
	if not Line("GameTooltip_SetTitle", n.name) then
		GameTooltip:SetText(n.name)
	end
	local raised = (Num(i.ranksIncreased) or 0) > 0
	local rank = tostring(Num(i.currentRank) or 0)
	local green = rawget(_G, "GREEN_FONT_COLOR")
	if raised and green and green.WrapTextInColorCode then
		rank = green:WrapTextInColorCode(rank)
	end
	Coloured(G("TALENT_BUTTON_TOOLTIP_RANK_FORMAT", "Rank %s/%s"):format(rank, Num(i.maxRanks) or 1),
		"HIGHLIGHT_FONT_COLOR")
	if raised then
		local list = Traits("GetIncreasedTraitData", n.id, n.entry) or {}
		for _, it in ipairs(list) do
			Coloured(G("TALENT_FRAME_INCREASED_RANKS_TEXT", "(+%d Ranks from %s)"):format(Num(it.numPointsIncreased) or 0,
				Txt(it.itemNameIncreasing) or ""), "GREEN_FONT_COLOR")
		end
	end
	-- replaced by another spell of another name
	local over = n.spell and Num(Api("C_Spell", "GetOverrideSpell", n.spell))
	if over and over ~= n.spell then
		local oname = Txt(Api("C_Spell", "GetSpellName", over))
		if oname and oname ~= "" and oname ~= n.name then
			Blank()
			Coloured(G("TALENT_BUTTON_TOOLTIP_REPLACED_BY_FORMAT", "Replaced by %s"):format(oname), "SPELL_LINK_COLOR")
		end
	end
	local plus = Num(i.ranksIncreased) or 0
	if i.activeEntry then
		Blank()
		RankText(i.activeEntry, (Num(i.activeEntry.rank) or 0) + plus, n.spell)
	end
	if i.nextEntry and (Num(i.ranksPurchased) or 0) > 0 then
		Blank()
		Coloured(G("TALENT_BUTTON_TOOLTIP_NEXT_RANK", "Next Rank:"), "HIGHLIGHT_FONT_COLOR")
		RankText(i.nextEntry, (Num(i.nextEntry.rank) or 0) + plus, n.spell)
	end
	local status = BarStatus(n)
	local bar = status and BAR_LINES[status] and rawget(_G, BAR_LINES[status])
	if type(bar) == "string" then
		Coloured(bar, "LIGHTBLUE_FONT_COLOR")
	end
	if n.canBuy or n.canRefund then
		Blank()
		if n.canBuy then
			if not Line("GameTooltip_AddInstructionLine", G("TALENT_BUTTON_TOOLTIP_PURCHASE_INSTRUCTIONS", "Click to learn")) then
				Coloured(G("TALENT_BUTTON_TOOLTIP_PURCHASE_INSTRUCTIONS", "Click to learn"), "GREEN_FONT_COLOR")
			end
		else
			Coloured(G("TALENT_BUTTON_TOOLTIP_REFUND_INSTRUCTIONS", "Right click to unlearn"), "DISABLED_FONT_COLOR")
		end
		-- (2.1.117: what a click does leans -- the line just added, MelloUI.Widgets.TipLeanLast)
		local Lean = MelloUI.Widgets and MelloUI.Widgets.TipLeanLast
		if Lean then
			Lean(GameTooltip)
		end
	end
	if s.state == "invalid" then
		Blank()
		Coloured(G("TALENT_BUTTON_TOOLTIP_REFUND_INVALID_LINKS_ERROR", "No active links. Reconnect or unlearn this talent."),
			"RED_FONT_COLOR")
	elseif not D.locked then
		Conditions(n)
	end
	GameTooltip:Show()
end
Page.Tooltip = Tooltip

function Slot_OnEnter(self)
	P.over = self
	Tooltip(self)
end

function Slot_OnLeave(self)
	if P.over == self then
		P.over = nil
	end
	GameTooltip_Hide()
end

-- the chat-link click (Shift with the game's chat-link modifier): the talent's spell linked
local function Linked(n)
	if not (IsModifiedClick and IsModifiedClick("CHATLINK")) or not n.spell then
		return false
	end
	local link = Api("C_Spell", "GetSpellLink", n.spell)
	local insert = rawget(_G, "ChatEdit_InsertLink")
	if link and type(insert) == "function" then
		pcall(insert, link)
	end
	return true
end

function Slot_OnClick(self, button)
	local n = self.node
	if not n then
		return
	end
	if button == "RightButton" then
		Page.Refund(n, IsShiftKeyDown())
	elseif not Linked(n) then
		Page.Buy(n)
	end
end

function Slot_OnDragStart(self)
	local n = self.node
	if n and n.spell and (Num(n.info.currentRank) or 0) > 0 and Api("C_Spell", "IsSpellPassive", n.spell) ~= true then
		Api("C_Spell", "PickupSpell", n.spell)
	end
end

--------------------------------------------------------------------------------
-- the pad (BookPad.lua asks; the game's talents footer: A adds a point, Y takes one back, X applies; LB / RB the trees
-- here, the book's ribbons, as the Spellbook's lines)
--------------------------------------------------------------------------------

local function FirstSlot()
	local s = P.slots[1]
	return s and s:IsVisible() and s or nil
end

function Page.PadFirst()
	return FirstSlot() or (P.rows[1] and P.rows[1]:IsVisible() and P.rows[1]) or nil
end

local shoulders
function Page.PadShoulders()
	if not P.built or #D.groups < 2 or Src.ribbons == false then
		return nil
	end
	if not shoulders then
		shoulders = { vertical = true, skip = {}, focus = FirstSlot }
		function shoulders.step(step)
			local to = (Page.pick or 1) + step
			if not D.groups[to] then
				return false
			end
			Page.Pick(to)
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

function Page.PadKeys(c)
	local n = c and c.node
	if n then
		local keys = { A = n.canBuy and Tr("Learn") or false }
		if n.canRefund then
			keys.Y = { Tr("Unlearn"), function()
				Page.Refund(n)
			end }
		end
		if D.staged and not D.locked then
			keys.X = { G("TALENT_FRAME_APPLY_BUTTON_TEXT", "Apply Changes"), Page.Apply }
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
	return nil
end

--------------------------------------------------------------------------------
-- the page made (its first show)
--------------------------------------------------------------------------------

function Page.SearchNow(box)
	local text = Txt(box:GetText()) or ""
	text = text:match("^%s*(.-)%s*$")
	local want = text ~= "" and text or nil
	if want ~= D.searching then
		D.searching = want
		Search()
		Draw()
	end
end

local function MakeRow(holder, i)
	local y = L.SUM_Y0 + (i - 1) * L.SUM_PITCH
	local row = CreateFrame("Button", nil, holder)
	Book.Rect(row, L.SUM_HIT[1], y - 6, L.SUM_HIT[2], y + L.SUM_H + 6)
	row:SetFrameLevel(holder:GetFrameLevel() + 6)
	row.y = y + (L.SUM_H - L.BAR_H) / 2
	row.icon = Texture(row, "ARTWORK", 1)
	row.frame = Texture(row, "ARTWORK", 2)
	local S = Spells()
	local x = L.SUM_X
	if S then
		S.InFrame(row.frame, row.icon, x, y, x + L.SUM_W, y + L.SUM_H)
	end
	row.ring = Texture(row, "OVERLAY", 1)
	if S then
		S.Art(row.ring, "ring")
		local k = L.SUM_W / S.L.SW
		local sl = S.L
		Book.Rect(row.ring, x + sl.RING_X * k, y + sl.RING_Y * k, x + (sl.RING_X + sl.RING_W) * k,
			y + (sl.RING_Y + sl.RING_H) * k)
	end
	row.name = Book.Text(row, "GameFontNormalLarge", "ink")
	Book.Rect(row.name, L.SUM_TEXT_X, y + 12, L.SUM_TEXT_X + L.SUM_TEXT_W, y + 42)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.points = Book.Text(row, "GameFontNormal", "ink")
	Book.Ink(row.points, "faded")
	Book.Rect(row.points, L.SUM_TEXT_X, y + 42, L.SUM_TEXT_X + L.SUM_TEXT_W, y + 66)
	row.points:SetJustifyH("LEFT")
	row.points:SetWordWrap(false)
	local Tree = Book.Tree
	row.bar = Tree.Atlas(row, "bar", "ARTWORK", 0)
	Book.Rect(row.bar, L.BAR_X, row.y, L.BAR_X + L.BAR_W, row.y + L.BAR_H)
	row.fill = Tree.Atlas(row, "fill", "ARTWORK", 1)
	row.index = i
	row:SetScript("OnClick", function(self)
		Page.Pick(self.index)
	end)
	return row
end

local function MakeRibbons(holder)
	local S = Spells()
	if not S then
		return
	end
	for i = 1, 3 do
		local r = S.Ribbon(holder, i)
		r:SetScript("OnClick", function(self)
			Page.Pick(self.index)
		end)
		Book.Tip(r)   -- (its tree's name: DrawRibbons)
		P.ribbons[i] = r
	end
end

local function GateTip(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT", 4, -4)
	local fmt = G("TALENT_FRAME_GATE_TOOLTIP_FORMAT", "Spend %d more points to unlock this row")
	Coloured(fmt:format(self.need or 0), "RED_FONT_COLOR")
	GameTooltip:Show()
end

function Page.Build(holder)
	P.holder = holder
	-- (the arrows under the talents: their own frame just over the page)
	P.art = CreateFrame("Frame", nil, holder)
	P.art:SetAllPoints(holder)
	P.art:SetFrameLevel(holder:GetFrameLevel() + 2)
	if Src.title ~= false then
		P.title = Book.Text(holder, "GameFontNormalLarge", "title")
		Book.Rect(P.title, L.TITLE[1], L.TITLE[2], L.TITLE[3], L.TITLE[4])
		P.title:SetJustifyH("CENTER")
		P.title:SetJustifyV("MIDDLE")
		P.title:SetText(Src.title or G("TALENTS", "Talents"))
		Book.Fit(P.title, U(L.TITLE[3] - L.TITLE[1]))
	end
	P.leftName = Book.Text(holder, "Fancy24Font", "engraved")
	Book.Rect(P.leftName, L.LEFT_NAME[1], L.LEFT_NAME[2], L.LEFT_NAME[3], L.LEFT_NAME[4])
	P.leftName:SetJustifyH("CENTER")
	P.leftName:SetJustifyV("MIDDLE")
	P.leftName:SetText(Src.leftName or G("TALENTS", "Talents"))
	P.treeName = Book.Text(holder, "Fancy24Font", "engraved")
	Book.Rect(P.treeName, L.RIGHT_NAME[1], L.RIGHT_NAME[2], L.RIGHT_NAME[3], L.RIGHT_NAME[4])
	P.treeName:SetJustifyH("CENTER")
	P.treeName:SetJustifyV("MIDDLE")
	P.treeName:SetWordWrap(false)
	local S = Spells()
	if S then
		P.carving = Book.Carving(holder, S.CARVINGS, P.treeName)
	end
	for i = 1, 3 do
		P.rows[i] = MakeRow(holder, i)
	end
	P.left = Book.Text(holder, "GameFontNormalLarge", "ink")
	P.left:SetPoint("CENTER", Book.frame, "TOPLEFT", U((L.LEFT_NAME[1] + L.LEFT_NAME[3]) / 2), -U(L.LEFT_Y))
	P.tabs = {}
	for i = 1, Src.tabs == false and 0 or 2 do
		P.tabs[i] = Book.Button(holder, L.TABS[i], i == 1 and G("DUAL_SPEC_PRIMARY", "Primary")
			or G("DUAL_SPEC_SECONDARY", "Secondary"), function()
			Page.SetTab(i)
		end)
		P.tabs[i]:SetFrameLevel(holder:GetFrameLevel() + 20)
	end
	P.apply = Book.Button(holder, L.APPLY, G("TALENT_FRAME_APPLY_BUTTON_TEXT", "Apply Changes"), Page.Apply)
	P.undo = Book.Button(holder, L.UNDO, "Undo", Page.Undo,
		G("TALENT_FRAME_DISCARD_CHANGES_BUTTON_TOOLTIP", "Undo Pending Changes"))
	P.gate = Book.Text(holder, "GameFontNormalLarge", "ink")
	Book.Ink(P.gate, "mark")
	P.gate:SetJustifyH("RIGHT")
	P.gate:SetJustifyV("MIDDLE")
	P.gateHit = CreateFrame("Frame", nil, holder)
	P.gateHit:SetFrameLevel(holder:GetFrameLevel() + 6)
	P.gateHit:EnableMouse(true)
	P.gateHit:SetScript("OnEnter", GateTip)
	P.gateHit:SetScript("OnLeave", GameTooltip_Hide)
	if Src.ribbons ~= false then
		MakeRibbons(holder)
	end
	if Src.search ~= false then
		P.search = Book.SearchBox(holder, L.SEARCH, G("TALENT_FRAME_SEARCH_INSTRUCTIONS", "Search"), Page.SearchNow)
	end
	if Src.Build then
		Src.Build(holder, P)
	end
	P.built = true
	Update()
end

--------------------------------------------------------------------------------
-- the page's life: read on its show and on the game's talent events while it shows
--------------------------------------------------------------------------------

Page.EVENTS = { "TRAIT_CONFIG_UPDATED", "CONFIG_COMMIT_FAILED", "TRAIT_TREE_CHANGED", "PLAYER_TALENT_UPDATE",
	"ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "TRAIT_NODE_CHANGED", "TRAIT_NODE_CHANGED_PARTIAL",
	"TRAIT_NODE_ENTRY_UPDATED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "ACTIVE_COMBAT_CONFIG_CHANGED",
	"TRAIT_CONFIG_LIST_UPDATED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "ACTIONBAR_SLOT_CHANGED",
	"UNIT_SPELLCAST_SUCCEEDED", "PLAYER_LEVEL_UP" }

function Page.Wants(event, unit, _, spell)
	if event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit ~= "player" then
			return nil
		end
		local commit = rawget(_G, "COMMIT_COMBAT_TRAIT_CONFIG_CHANGES_SPELL_ID")
			or (type(rawget(_G, "Constants")) == "table" and Constants.TraitConsts
				and Constants.TraitConsts.COMMIT_COMBAT_TRAIT_CONFIG_CHANGES_SPELL_ID)
		if D.commit and commit and Num(spell) == commit then
			MelloUI:PlayUISound("talent_done")
		end
		return nil
	end
	if event == "TRAIT_CONFIG_UPDATED" or event == "CONFIG_COMMIT_FAILED" or event == "ACTIVE_COMBAT_CONFIG_CHANGED" then
		D.commit = nil
	end
	return "list"
end

function Page.Refresh(what)
	if what == "all" or what.list then
		Update()
	end
end

function Page.OnShow()
	-- (opened: on the active spec, as the game's window)
	Page.tab = nil
	Page.Refresh("all")
end

function Page.OnHide()
	P.over = nil
	if P.search then
		P.search:ClearFocus()
	end
end

-- the Talents key dead while the game's would open nothing (no talent point yet)
function Page.KeyDead()
	return not CanUse()
end

return Page
end

--------------------------------------------------------------------------------
-- the Talents page: the engine on the class's own trees
--------------------------------------------------------------------------------

Book.Pages = Book.Pages or {}
Book.Pages.talents = Book.TalentEngine({ key = "talents", art = "talents", window = "talents", ownTitle = true })
