--------------------------------------------------------------------------------
-- MelloUI Book - the Legacy window
--
-- (2.1.116; docs/plans/book-legacy.md) The user, 2026-12-06: "Continue the Work on Legacy, Guild, Group Finder and
-- Collections, You take Legacy", "as always, with Controller in mind"; the sketches' layouts picked: "All A"; ChatGPT's
-- sheet: "Yes, save it". The book's sixth bookmark is its own window with three ribbons, as the game's three tabs: two
-- painted spreads (legacy.tga: the Spellbook spread with the Legacy bookmark lit; legacy_trees.tga: the same with the
-- Talents page's Apply and Undo plates; Workspace/BuildData/output/book_legacy_sketch/legacy_art.py), live text and
-- pieces: the book's own (the Spellbook's slot frames, ring, box, ribbons and cog tray; the fold list; the Reputation
-- page's bar) and ChatGPT's Legacy sheet (the Legacy shield and the three trees' emblems, the reward road empty and
-- gold, the medallions reached and not, the points seal, the challenge card at rest and lit: legacy_pieces.tga and
-- legacy_cards.tga, cut by Tools/make_book_legacy.py).
--
--   Reward Track (layout A, the road): the left page your Legacy Points on the shield, big, the whole track as one bar
--     with a mark at each reward's level, where the rewards are claimed (the line every reward's text ends with,
--     written once); the right page the rewards down the road, gold up to your points, each on its medallion (brass
--     reached, iron not), its icon in the slot frame (the gold ring and a tick once earned), name and text; the
--     game's tooltip on each (Blizzard_LegacyRewardTrack, RewardTrackTemplates' RenownLevelMixin).
--   Challenges (layout A, list and cards): the left page the shield, your points against all there are, the cog
--     (Completed / Incomplete: the game's filters, kept by the book for the session -- the game's LegacyChallengeFilters
--     are its own table), the categories as the game builds them (every one folded at first, a parent shown while a
--     child has a challenge that passes), the red dot on a category with a challenge earned since it was last opened;
--     the right page the picked category's challenges as cards: icon, name, text, the points on the seal, the tick and
--     date when done, else how many steps are done; a click opens one (its steps in two columns, each with the book's
--     box or a bar for a counted one, a lone bar across the card; Track), Shift links it in chat or tracks it (the
--     game's CHATLINK, then QUESTWATCHTOGGLE). The search (the banner's, as the game's: SetAchievementSearchString)
--     marks what passes; typing on the Reward Track turns to Challenges.
--   Trees (layout A, summary and tree): the book's Talents page on the three Legacy trees (one engine for both:
--     Book.TalentEngine in BookTalents.lua) -- each tree's emblem, name and points out of its most on the left with
--     the points to spend, Apply Changes and Undo (Reset where the picked tree has points: asked first, the game resets
--     without asking); the picked tree on the right with its gates. Each tree has a config of its own: Apply commits
--     each with changes, Undo rolls each back.
--   Doors: the Legacy key (TOGGLELEGACYSYSTEM), the Legacy micro button's cover, the bookmark, and the game's own code
--     opening its Legacy window (ToggleLegacySystemUI, ToggleLegacyChallenges -- the achievement key -- and
--     ShowLegacyChallenge, an achievement shown: straight to its card), out of a fight; all of them only once Legacy is
--     unlocked (the game's: its renown above 0), the bookmark greyed with the game's tooltip until then.
--   The red dot: the game keeps the challenges earned and not yet seen (LegacyChallengesUnviewed); the book reads that
--     list and keeps its own list of what it showed (per character), never writing the game's (CLAUDE.md rule 1).
--   With a pad (BookPad.lua asks): LB / RB the ribbons; the track's rewards, the categories, the cards and the talents
--     stops; on a card A opens it, X links it, Y tracks it; on a talent A learns, Y takes a rank back (else Undo, or
--     Reset), X applies.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Txt = Safe.Text
local Book = MelloUI.Book
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Legacy)")
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "legacy", art = "legacy", window = "legacy", ownTitle = true, deadMark = true }
Book.Pages = Book.Pages or {}
Book.Pages.legacy = Page

local floor, max, min = math.floor, math.max, math.min
local U = function(px)
	return Book.U(px)
end

-- the game's text by its global, else the English
local function G(global, english)
	local v = rawget(_G, global)
	return type(v) == "string" and v ~= "" and v or Tr(english)
end

local function Pack(ok, ...)
	if ok then
		return ...
	end
	return nil
end

-- one of the game's functions by its global name, or one of its API tables' (nil when missing or when it errs)
local function Call(name, ...)
	local fn = rawget(_G, name)
	if type(fn) ~= "function" then
		return nil
	end
	return Pack(pcall(fn, ...))
end

local function Api(space, name, ...)
	local t = rawget(_G, space)
	local fn = type(t) == "table" and t[name]
	if type(fn) ~= "function" then
		return nil
	end
	return Pack(pcall(fn, ...))
end

-- the game's Legacy constants (Constants.LegacyConsts), else Forever's own numbers
local function Const(name, fallback)
	local C = rawget(_G, "Constants")
	local t = type(C) == "table" and C.LegacyConsts or nil
	return type(t) == "table" and Num(t[name]) or fallback
end
local FACTION = Const("LEGACY_REWARD_TRACK_FACTION_ID", 2802)
local POINTS_ID = Const("LEGACY_POINTS_TRAIT_CURRENCY_ID", 4225)
-- the three trees in the game's order (its LegacyTreeData, a table of its LoD window's: never needed)
local TREES = {
	{ id = Const("LEGACY_TREE_PROFESSIONS_ID", 1187), global = "LEGACY_TREE_PROFESSIONS", english = "Professions",
		art = "professions" },
	{ id = Const("LEGACY_TREE_ADVENTURE_ID", 1188), global = "LEGACY_TREE_ADVENTURE", english = "Adventure",
		art = "adventure" },
	{ id = Const("LEGACY_TREE_PROGRESSION_ID", 1189), global = "LEGACY_TREE_PROGRESSION", english = "Progression",
		art = "progression" },
}

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background: legacy.tga and
-- legacy_trees.tga; the sketch's places, legacy_sketch.py layouts A)
--------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local PIECES, CARDS = MEDIA .. "legacy_pieces.tga", MEDIA .. "legacy_cards.tga"
local PIECES_W, PIECES_H, CARDS_W, CARDS_H = 512, 512, 1024, 256
-- the pieces in their files (file px): Tools/make_book_legacy.py prints this table and checks it
local ART = {   -- (Tools/make_book_legacy.py)
	shield = { 0, 0, 128, 128 },
	professions = { 128, 0, 256, 128 },
	adventure = { 256, 0, 384, 128 },
	progression = { 384, 0, 512, 128 },
	track = { 4, 136, 30, 298 },
	trackGold = { 38, 136, 64, 298 },
	medal = { 72, 136, 136, 200 },
	medalOff = { 144, 136, 208, 200 },
	seal = { 216, 136, 280, 200 },
	card = { 0, 0, 512, 179 },
	cardLit = { 512, 0, 1024, 179 },
}
Page.ART = ART   -- (the tests)
local ROAD_CAP = { 0, 16, 0, 16 }     -- the road's brass ends (file px); its sides never stretched across
local CARD_CAP = { 40, 36, 40, 36 }   -- the card's brass corners (file px)

local L = {
	TITLE = { 610, 152, 860, 204 }, SEARCH = { 920, 157, 1250, 201 },
	NAME_L = { 214, 240, 580, 286 }, NAME_R = { 828, 240, 1194, 286 },
	-- the Reward Track's left page: the shield in the slot frame, the points under it, the bar, its marks, the claim
	SHIELD = { 307, 326, 457, 460 }, POINTS_Y = 500, POINTS_LABEL_Y = 540,
	TBAR = { 150, 650, 460 }, MARK_Y = 680, MARK_H = 10, MARK_TEXT_Y = 702, CLAIM = { 150, 736, 614, 800 },
	-- its right page: the road, a medallion on it at each reward, the reward beside it (a row each, as tall as fits)
	ROAD_X = 830, ROAD_W = 17, ROW_TOP = 352, ROW_PITCH = 134, ROW_ROOM = 120, ROW_BOTTOM = 880, MEDAL = 46,
	MEDAL_Y = 34, SLOT = { 872, 6, 64, 57 }, TEXT_X = 954, TEXT_R = 1214, TICK = { 1218, 6, 24, 22 },
	NOTE = { 800, 560, 1220, 640 },
	-- the Challenges' left page: the shield, the points, the bar, the cog, the categories
	HEAD = { 137, 330, 199, 385 }, HEAD_POINTS = { 208, 358 }, HBAR = { 250, 345, 300 }, COG = { 582, 358 },
	TRAY = { 300, 386, 620 },
	LIST = { x = 136, y = 404, w = 474, rows = 14, groove = { 635, 404, 647, 873 } },
	DOT = 14, DOT_X = 26,
	-- its right page: the picked category's cards, scrolled (a card's own places are px from its top left)
	CARDS = { 780, 318, 1248, 884 }, CARD_X = 4, CARD_W = 452, CARD_GAP = 10, CARD_K = 0.5, CARD_H = 78,
	CARD_SLOT = { 12, 12, 72, 66 }, CARD_TEXT_X = 84, CARD_SEAL = 38, CARD_PAD = 20, CARD_COL_GAP = 10, BOX = 20,
	CRIT_MIN = 24, BAR_H = 26, WHEEL = 40, DIM_A = 0.47,
}
Page.L = L   -- (the tests)

local TEXT = {
	points = "Legacy Points", rewards = "Rewards", claim = "", none = "No challenges match.",
	track = "Reward Track", challenges = "Challenges", trees = "Trees", legacyTrees = "Legacy Trees",
	locked = "Legacy is not unlocked yet.", loading = "The reward track is not loaded yet.",
	searchChallenges = "Search challenges", searchTalents = "Search talents",
	filters = "Filter", treePoints = "%d / %d points", available = "Available: %d points",
	earnedSpent = "%d earned, %d spent", spentHere = "%d points spent", link = "Link in Chat", open = "Open",
	close = "Close", reset = "Reset the %s tree? Its points come back to spend again once you apply the changes.",
	undo = "Undo", resetShort = "Reset",
}
Page.TEXT = TEXT

--------------------------------------------------------------------------------
-- the shared reads: your points, whether Legacy is unlocked
--------------------------------------------------------------------------------

-- the renown of the Legacy track: your Legacy Points earned (the game's renownCurrency), 0 until it is unlocked
local function Earned()
	return Num(Api("C_MajorFactions", "GetCurrentRenownLevel", FACTION)) or 0
end

-- your points earned, all there are to earn (GetMaxAvailableTraitCurrency), the points left to spend, this season's cap
-- (the game's LegacySystem.GetCurrencyInfo and its point bar)
local function Points()
	local tree = TREES[1].id
	local cfg = Num(Api("C_Traits", "GetConfigIDByTreeID", tree))
	local list = cfg and Api("C_Traits", "GetTreeCurrencyInfo", cfg, tree, false)
	local cur = type(list) == "table" and list[1] or nil
	local all = 0
	local id = cur and Num(cur.traitCurrencyID)
	if id then
		all = Num(Api("C_Traits", "GetMaxAvailableTraitCurrency", id, false)) or 0
	end
	return Earned(), all, cur and Num(cur.quantity) or 0, cur and Num(cur.maxQuantity) or 0
end
Page.Points = Points

-- the game's Legacy micro button turned off by the game (locked, or another of its rules)
local function GameButtonOff()
	local b = rawget(_G, "LegacyMicroButton")
	if not (b and b.IsEnabled) then
		return false
	end
	local ok, on = pcall(b.IsEnabled, b)
	return ok and on == false
end

-- the Legacy key, button and bookmark do nothing until Legacy is unlocked (the game's ToggleLegacySystemUI)
function Page.KeyDead()
	return Earned() <= 0 or GameButtonOff()
end

-- the game's words for why (its micro button's disabled tooltip)
function Page.DeadTip()
	local b = rawget(_G, "LegacyMicroButton")
	local tip = b and b.disabledTooltip
	return type(tip) == "string" and tip ~= "" and tip or G("LEGACY_MICRO_BUTTON_LOCKED_TOOLTIP", TEXT.locked)
end

--------------------------------------------------------------------------------
-- the pieces
--------------------------------------------------------------------------------

local P = { ribbons = {}, marks = {}, rewards = {}, cards = {} }
Page.parts = P
local D = { view = "track", folded = {} }
Page.D = D

local function Spells()
	return Book.Pages.spellbook and Book.Pages.spellbook.Shared
end

local function Texture(parent, layer, sub)
	return parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
end

local function Piece(t, name)
	local r = ART[name]
	t:SetTexture(PIECES)
	t:SetTexCoord(r[1] / PIECES_W, r[3] / PIECES_W, r[2] / PIECES_H, r[4] / PIECES_H)
end

-- an emblem's cell on an icon texture laid in the book's slot frame, cropped as Shared.InFrame crops a whole icon
-- (its painted edge trimmed, the well's aspect kept)
local function EmblemArt(icon, name)
	local S = Spells()
	local cw, ch = 0.86, 0.86
	if S then
		local w, e = S.L.WELL, S.L.EDGE
		local aspect = (w[3] - w[1]) / (w[4] - w[2])
		cw, ch = (1 - 2 * e) * min(aspect, 1), (1 - 2 * e) / max(aspect, 1)
	end
	local r = ART[name]
	local u0, u1, v0, v1 = r[1] / PIECES_W, r[3] / PIECES_W, r[2] / PIECES_H, r[4] / PIECES_H
	icon:SetTexture(PIECES)
	icon:SetTexCoord(u0 + (0.5 - cw / 2) * (u1 - u0), u0 + (0.5 + cw / 2) * (u1 - u0), v0 + (0.5 - ch / 2) * (v1 - v0),
		v0 + (0.5 + ch / 2) * (v1 - v0))
end

local function Emblem(frame, icon, name, rect, rel)
	local S = Spells()
	if S then
		S.InFrame(frame, icon, rect[1], rect[2], rect[3], rect[4], rel)
	end
	EmblemArt(icon, name)
end

-- the shield's tooltip: your points, and this season's cap (the game's point summary)
local function Shield_OnEnter(self)
	local _, _, _, cap = Points()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT", -4, -10)
	GameTooltip:SetText(G("LEGACY_REWARD_TRACK_POINTS", TEXT.points))
	local fmt = rawget(_G, "LEGACY_POINTS_SEASONAL_CAP")
	if type(fmt) == "string" and cap > 0 then
		local ok, s = pcall(string.format, fmt, cap)
		if ok then
			Book.TipLine(s, "NORMAL_FONT_COLOR")
		end
	end
	GameTooltip:Show()
end

local function ShieldHit(parent, rect)
	local f = CreateFrame("Frame", nil, parent)
	Book.Rect(f, rect[1], rect[2], rect[3], rect[4])
	f:SetFrameLevel(parent:GetFrameLevel() + 4)
	f:EnableMouse(true)
	Perf.SetScript(f, "OnEnter", Shield_OnEnter)
	Perf.SetScript(f, "OnLeave", GameTooltip_Hide)
	return f
end

local function Centred(parent, font, role, x, y, width)
	local fs = Book.Text(parent, font, role)
	fs:SetJustifyH("CENTER")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	fs:SetWidth(U(width or 300))
	fs:SetPoint("CENTER", Book.frame, "TOPLEFT", U(x), -U(y))
	return fs
end

-- the game's error line (UIErrorsFrame)
local function Error(msg)
	local f = rawget(_G, "UIErrorsFrame")
	if f and type(msg) == "string" then
		if not pcall(f.AddExternalErrorMessage, f, msg) then
			pcall(f.AddMessage, f, msg, 1, 0.1, 0.1)
		end
	end
end

local function Ink(name)
	local QI = MelloUI.QuestInk
	return QI and QI.INK and QI.INK[name]
end

--------------------------------------------------------------------------------
-- the Reward Track
--------------------------------------------------------------------------------

local track = { levels = {} }
Page.track = track   -- (the tests, the dumps)
local DrawTrack

-- a reward's icon, name and text (the game's RenownRewardUtil); an item's arriving later draws the track again
local function RewardInfo(reward)
	local util = rawget(_G, "RenownRewardUtil")
	if type(util) ~= "table" or type(util.GetRenownRewardInfo) ~= "function" then
		return nil
	end
	local ok, icon, name, desc = pcall(util.GetRenownRewardInfo, reward, track.later)
	if ok then
		return icon, Txt(name), Txt(desc)
	end
	return nil
end

-- a text's head and its last sentence ("... companion. Visit Innkeeper Wiley in Ratchet to claim your reward.")
local function LastSentence(s)
	local cut
	for at in s:gmatch("()[%.!%?\n]%s+%S") do
		cut = at
	end
	if not cut then
		return nil
	end
	return (s:sub(1, cut):gsub("%s+$", "")), (s:sub(cut + 1):match("^%s*(.-)%s*$"))
end

-- the track read: the faction's data (nil until the game has it), each reward's level with its rewards; where they are
-- claimed written once (the sentence every reward's text ends with, when there are two or more)
local function ReadTrack()
	wipe(track.levels)
	track.data = Api("C_MajorFactions", "GetMajorFactionData", FACTION)
	track.earned = Earned()
	track.claim = nil
	if type(track.data) ~= "table" then
		return
	end
	local levels = Api("C_MajorFactions", "GetRenownLevels", FACTION)
	for _, info in ipairs(type(levels) == "table" and levels or {}) do
		local level = type(info) == "table" and Num(info.level)
		if level then
			local rewards = Api("C_MajorFactions", "GetRenownRewardsForLevel", FACTION, level)
			local e = { level = level, rewards = type(rewards) == "table" and rewards or {} }
			if e.rewards[1] then
				e.icon, e.name, e.desc = RewardInfo(e.rewards[1])
			end
			track.levels[#track.levels + 1] = e
		end
	end
	local tail, all = nil, #track.levels >= 2
	for _, e in ipairs(track.levels) do
		local head, last = LastSentence(e.desc or "")
		if not last or (tail and last ~= tail) then
			all = false
			break
		end
		tail = last
		e.head = head
	end
	if all and tail then
		track.claim = tail
	end
	for _, e in ipairs(track.levels) do
		e.text = all and e.head or e.desc
	end
end
Page.ReadTrack = ReadTrack

-- the game's tooltip on a reward (RenownLevelMixin:RefreshTooltip): one reward its name and text, more the level's
-- title and a line each
local function Reward_OnEnter(self)
	local e = self.entry
	if not e then
		return
	end
	P.overReward = self
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT", -8, -8)
	local rewards = e.rewards
	if #rewards == 1 then
		local _, name, desc = RewardInfo(rewards[1])
		GameTooltip:SetText(name or "")
		if desc then
			Book.TipLine(desc, "NORMAL_FONT_COLOR")
		end
	else
		local fmt = rawget(_G, "RENOWN_REWARD_MILESTONE_TOOLTIP_TITLE")
		local ok, title = pcall(string.format, type(fmt) == "string" and fmt or Tr("Level %d"), e.level)
		GameTooltip:SetText(ok and title or "")
		local line = rawget(_G, "RENOWN_REWARD_TOOLTIP_REWARD_LINE")
		for _, reward in ipairs(rewards) do
			local _, name = RewardInfo(reward)
			if name then
				local done, s = pcall(string.format, type(line) == "string" and line or "%s", name)
				Book.TipLine(done and s or name, "NORMAL_FONT_COLOR")
			end
		end
	end
	GameTooltip:Show()
end

local function Reward_OnLeave()
	P.overReward = nil
	GameTooltip_Hide()
end

local function RewardRow(i)
	local r = P.rewards[i]
	if r then
		return r
	end
	local v = P.trackView
	r = CreateFrame("Button", nil, v)
	r:SetFrameLevel(v:GetFrameLevel() + 6)
	r.medal = Texture(r, "ARTWORK", 3)
	r.level = Book.Text(r, "GameFontNormal", "plate")
	r.level:SetJustifyH("CENTER")
	r.level:SetJustifyV("MIDDLE")
	r.level:SetWordWrap(false)
	r.icon = Texture(r, "ARTWORK", 1)
	r.frame = Texture(r, "ARTWORK", 2)
	r.ring = Texture(r, "OVERLAY", 1)
	r.name = Book.Text(r, "GameFontNormalLarge", "ink")
	r.name:SetJustifyH("LEFT")
	r.name:SetJustifyV("MIDDLE")
	r.name:SetWordWrap(false)
	r.desc = Book.Text(r, "GameFontHighlightSmall", "ink")
	r.desc:SetJustifyH("LEFT")
	r.desc:SetJustifyV("TOP")
	r.tick = Book.Tree.Atlas(r, "tick", "OVERLAY", 2)
	r.reward = true
	Perf.SetScript(r, "OnEnter", Reward_OnEnter)
	Perf.SetScript(r, "OnLeave", Reward_OnLeave)
	P.rewards[i] = r
	return r
end

local function MarkAt(i)
	local m = P.marks[i]
	if not m then
		local v = P.trackView
		m = { line = Texture(v, "ARTWORK", 3), num = Book.Text(v, "GameFontNormal", "ink") }
		local ink = Ink("faded")
		if ink then
			m.line:SetColorTexture(ink[1], ink[2], ink[3], 0.7)
		end
		m.num:SetJustifyH("CENTER")
		m.num:SetWordWrap(false)
		P.marks[i] = m
	end
	return m
end

-- a reward row's place: the rows as tall as fit between the road's top and the page's foot
local function RowPitch(n)
	if n < 2 then
		return L.ROW_PITCH
	end
	return min(L.ROW_PITCH, (L.ROW_BOTTOM - L.ROW_TOP - L.ROW_ROOM) / (n - 1))
end

local function DrawRoad(levels, earned, pitch)
	local n = #levels
	local shown = n >= 2
	P.road:SetShown(shown)
	P.gold:SetShown(shown)
	P.goldClip:SetShown(false)
	if not shown then
		return
	end
	local ry0, ry1 = L.ROW_TOP + L.MEDAL_Y, L.ROW_TOP + (n - 1) * pitch + L.MEDAL_Y
	local k = L.ROAD_W / (ART.track[3] - ART.track[1])
	local cap = ROAD_CAP[2] * k
	local x0, x1 = L.ROAD_X - L.ROAD_W / 2, L.ROAD_X + L.ROAD_W / 2
	Book.LayNine(P.road, x0, ry0 - cap, x1, ry1 + cap, k)
	Book.LayNine(P.gold, x0, ry0 - cap, x1, ry1 + cap, k)
	-- gold to your points: to the last reward reached, then on toward the next as far as the points go
	local fy
	for i, e in ipairs(levels) do
		local y = L.ROW_TOP + (i - 1) * pitch + L.MEDAL_Y
		if earned >= e.level then
			fy = i == n and ry1 + cap or y
		else
			if i > 1 then
				local prev = levels[i - 1].level
				fy = (y - pitch) + pitch * (earned - prev) / max(1, e.level - prev)
			end
			break
		end
	end
	if fy then
		P.goldClip:Show()
		Book.Rect(P.goldClip, x0 - 4, ry0 - cap, x1 + 4, fy)
	end
end

DrawTrack = function()
	if not (P.built and P.trackView) then
		return
	end
	ReadTrack()
	local earned, levels = track.earned, track.levels
	local n = #levels
	local top = n > 0 and levels[n].level or 0
	P.points:SetText(earned)
	local Tree = Book.Tree
	Tree.LayBar(P.tbar, P.tfill, L.TBAR[1], L.TBAR[2], L.TBAR[3], top > 0 and earned / top or 0,
		rawget(_G, "NORMAL_FONT_COLOR"))
	P.tbarText:SetText(("%d / %d"):format(min(earned, top), top))
	for i, e in ipairs(levels) do
		local m = MarkAt(i)
		local x = L.TBAR[1] + 11 + (L.TBAR[3] - 21) * e.level / max(1, top)
		Book.Rect(m.line, x - 1, L.MARK_Y, x + 1, L.MARK_Y + L.MARK_H)
		m.num:ClearAllPoints()
		m.num:SetPoint("CENTER", Book.frame, "TOPLEFT", U(x), -U(L.MARK_TEXT_Y))
		m.num:SetText(e.level)
		Book.Ink(m.num, earned >= e.level and "text" or "faded")
		m.line:Show()
		m.num:Show()
	end
	for i = n + 1, #P.marks do
		P.marks[i].line:Hide()
		P.marks[i].num:Hide()
	end
	P.claim:SetText(track.claim or "")
	-- the right page
	local pitch = RowPitch(n)
	DrawRoad(levels, earned, pitch)
	local S = Spells()
	local lines = max(1, floor((pitch - 44) / 14))
	for i, e in ipairs(levels) do
		local r = RewardRow(i)
		r.entry = e
		local y = L.ROW_TOP + (i - 1) * pitch
		local reached = earned >= e.level
		Book.Rect(r, L.ROAD_X - L.MEDAL / 2, y, L.TEXT_R + 30, y + pitch - 8)
		Piece(r.medal, reached and "medal" or "medalOff")
		local my = y + L.MEDAL_Y
		Book.Rect(r.medal, L.ROAD_X - L.MEDAL / 2, my - L.MEDAL / 2, L.ROAD_X + L.MEDAL / 2, my + L.MEDAL / 2)
		r.level:ClearAllPoints()
		r.level:SetPoint("CENTER", r.medal, "CENTER", 0, 0)
		r.level:SetText(e.level)
		Book.Light(r.level, reached and "lit" or "plate")
		local s = L.SLOT
		if S then
			S.InFrame(r.frame, r.icon, s[1], y + s[2], s[1] + s[3], y + s[2] + s[4])
			S.Art(r.ring, "ring")
			local sl, k = S.L, s[3] / S.L.SW
			Book.Rect(r.ring, s[1] + sl.RING_X * k, y + s[2] + sl.RING_Y * k, s[1] + (sl.RING_X + sl.RING_W) * k,
				y + s[2] + (sl.RING_Y + sl.RING_H) * k)
		end
		r.icon:SetTexture(e.icon or 134400)
		r.icon:SetDesaturated(not reached)
		r.ring:SetShown(reached)
		Book.Rect(r.name, L.TEXT_X, y + 4, L.TEXT_R, y + 28)
		r.name:SetText(e.name or "")
		Book.Ink(r.name, reached and "text" or "faded")
		Book.Rect(r.desc, L.TEXT_X, y + 30, L.TEXT_R, y + 30 + lines * 14)
		r.desc:SetMaxLines(lines)
		r.desc:SetText(e.text or "")
		Book.Ink(r.desc, "faded")
		local t = L.TICK
		Book.Rect(r.tick, t[1], y + t[2], t[1] + t[3], y + t[2] + t[4])
		r.tick:SetShown(reached)
		r:Show()
	end
	for i = n + 1, #P.rewards do
		P.rewards[i]:Hide()
		P.rewards[i].entry = nil
	end
	local note = earned <= 0 and Page.DeadTip() or (type(track.data) ~= "table" and Tr(TEXT.loading)) or nil
	P.trackNote:SetText(note or "")
	P.trackNote:SetShown(note ~= nil and n == 0)
	if P.overReward and P.overReward:IsShown() then
		Reward_OnEnter(P.overReward)
	end
end
Page.DrawTrack = function()
	DrawTrack()
end

track.later = function()
	if P.built and D.view == "track" then
		MelloUI.Schedule:NextFrame("MelloUI_Book (Legacy track)", DrawTrack)
	end
end

local function BuildTrack(holder)
	local v = CreateFrame("Frame", nil, holder)
	v:SetAllPoints(holder)
	v:SetFrameLevel(holder:GetFrameLevel() + 1)
	P.trackView = v
	P.shieldIcon = Texture(v, "ARTWORK", 1)
	P.shieldFrame = Texture(v, "ARTWORK", 2)
	Emblem(P.shieldFrame, P.shieldIcon, "shield", L.SHIELD)
	ShieldHit(v, L.SHIELD)
	local cx = (L.SHIELD[1] + L.SHIELD[3]) / 2
	P.points = Centred(v, "Fancy32Font", "ink", cx, L.POINTS_Y)
	P.pointsLabel = Centred(v, "GameFontNormalLarge", "ink", cx, L.POINTS_LABEL_Y)
	Book.Ink(P.pointsLabel, "faded")
	P.pointsLabel:SetText(G("LEGACY_REWARD_TRACK_POINTS", TEXT.points))
	local Tree = Book.Tree
	P.tbar = Tree.Bar(v, "ARTWORK", 1)
	P.tfill = Tree.Atlas(v, "fill", "ARTWORK", 2)
	P.tbarText = Centred(v, "GameFontHighlightSmall", "plate", L.TBAR[1] + L.TBAR[3] / 2, L.TBAR[2] + 12, L.TBAR[3])
	P.claim = Book.Text(v, "GameFontHighlightSmall", "ink")
	Book.Ink(P.claim, "faded")
	Book.Rect(P.claim, L.CLAIM[1], L.CLAIM[2], L.CLAIM[3], L.CLAIM[4])
	P.claim:SetJustifyH("CENTER")
	P.claim:SetJustifyV("TOP")
	-- the road (under the rows), its gold in a frame of its own cut off at your points
	P.road = Book.Nine(v, "ARTWORK", 1, PIECES, PIECES_W, PIECES_H, ART.track, ROAD_CAP)
	P.goldClip = CreateFrame("Frame", nil, v)
	P.goldClip:SetFrameLevel(v:GetFrameLevel() + 2)
	P.goldClip:SetClipsChildren(true)
	local inner = CreateFrame("Frame", nil, P.goldClip)
	inner:SetAllPoints(v)
	P.gold = Book.Nine(inner, "ARTWORK", 1, PIECES, PIECES_W, PIECES_H, ART.trackGold, ROAD_CAP)
	P.trackNote = Book.Text(v, "GameFontHighlight", "ink")
	Book.Rect(P.trackNote, L.NOTE[1], L.NOTE[2], L.NOTE[3], L.NOTE[4])
	P.trackNote:SetJustifyH("CENTER")
	P.trackNote:SetJustifyV("MIDDLE")
	Book.Ink(P.trackNote, "faded")
end

--------------------------------------------------------------------------------
-- the Challenges: the game's categories and challenges (Blizzard_LegacyChallenges.lua, its category list and detail
-- pane, LegacySystem.GetChallengeIndices; the cards: Blizzard_LegacyChallengeButton.lua)
--------------------------------------------------------------------------------

local ch = { cats = {}, roots = {}, rows = {}, cards = {}, dots = {}, tracked = {} }
Page.ch = ch   -- (the tests, the dumps)
-- the game's two filters, its defaults (shown both); the book's own for the session
local filters = { completed = true, incomplete = true }
Page.filters = filters
local list   -- the categories (Book.Tree)
local DrawCards, DrawChallenges

local function NumIn(cat)
	local n, done, open = Call("GetCategoryNumAchievements", cat)
	return Num(n) or 0, Num(done) or 0, Num(open) or 0
end

-- the slice of a category's challenges the filters show (LegacySystem.GetChallengeIndices: the done ones first)
local function Indices(cat)
	local n, done, open = NumIn(cat)
	local start, count = 0, n
	if not filters.completed then
		start, count = done, open
	end
	if not filters.incomplete then
		start, count = 0, done
	end
	return start, count
end
Page.Indices = Indices

local function HasChallenges(cat)
	local n, done, open = NumIn(cat)
	if filters.completed and not filters.incomplete then
		return done > 0
	elseif filters.incomplete and not filters.completed then
		return open > 0
	elseif filters.completed and filters.incomplete then
		return n > 0
	end
	return false
end

-- a challenge passes the search (none typed: every one)
local function Passes(id)
	return ch.filtered == nil or ch.filtered[id] == true
end

local function AllFiltered(cat)
	if ch.filtered == nil then
		return false
	end
	local start, count = Indices(cat)
	for i = start + 1, start + count do
		local id = Num((Call("GetAchievementInfo", cat, i)))
		if id and ch.filtered[id] then
			return false
		end
	end
	return true
end

-- a category's parent (-1 at the top: nil)
local function ParentOf(cat)
	local _, parent = Call("GetCategoryInfo", cat)
	parent = Num(parent)
	return parent ~= -1 and parent or nil
end

-- the categories as the game's GenerateDataProvider builds them: shown while one of its own or a child's challenges
-- passes, a parent before its children
local function ReadCats()
	wipe(ch.cats)
	wipe(ch.roots)
	local all = Call("GetCategoryList")
	if type(all) ~= "table" then
		return
	end
	local visible = {}
	for _, id in ipairs(all) do
		id = Num(id)
		if id and HasChallenges(id) and not AllFiltered(id) then
			local cur, guard = id, 0
			while cur and not visible[cur] and guard < 8 do
				visible[cur] = true
				cur, guard = ParentOf(cur), guard + 1
			end
		end
	end
	local function Node(id, depth)
		if not visible[id] or depth > 8 then
			return nil
		end
		local c = ch.cats[id]
		if c then
			return c
		end
		local name = Call("GetCategoryInfo", id)
		c = { id = id, name = Txt(name) or G("UNKNOWN", "Unknown"), has = HasChallenges(id), kids = {} }
		ch.cats[id] = c
		local up = ParentOf(id)
		local p = up and Node(up, depth + 1) or nil
		if p then
			p.kids[#p.kids + 1] = c
			p.isParent = true
			c.up = p
		else
			ch.roots[#ch.roots + 1] = c
		end
		return c
	end
	for _, id in ipairs(all) do
		id = Num(id)
		if id then
			Node(id, 1)
		end
	end
end

-- the list's rows: every category folded at first (the game's), a parent's children under it while it is open
local function Flatten()
	wipe(ch.rows)
	local function Add(c, depth)
		local folded = c.isParent and not D.folded[c.id]
		ch.rows[#ch.rows + 1] = { index = c.id, name = c.name, cat = c, depth = min(depth, 3),
			kind = depth == 1 and "group" or (c.isParent and "sub" or "cat"),
			pick = c.has, folds = c.isParent and not c.has, collapsed = folded, noFold = not c.isParent,
			inkEnd = L.LIST.w - L.DOT_X - L.DOT }   -- (a category's name up to its dot: no bar on these rows)
		if c.isParent and not folded then
			for _, kid in ipairs(c.kids) do
				Add(kid, depth + 1)
			end
		end
	end
	for _, c in ipairs(ch.roots) do
		Add(c, 1)
	end
end
-- (D.folded: [id] = true while OPEN -- every category starts folded, as the game's)

-- the book's own list of the earned challenges it showed (per character; the game's list is its own, never written)
local function Seen()
	local db = Book.M and Book.M.db
	local guid = type(UnitGUID) == "function" and Txt(UnitGUID("player")) or nil
	if not (db and guid) then
		return nil
	end
	db.legacySeen = type(db.legacySeen) == "table" and db.legacySeen or {}
	local mine = db.legacySeen[guid]
	if type(mine) ~= "table" then
		mine = {}
		db.legacySeen[guid] = mine
	end
	return mine
end

-- the red dots: a category with a challenge earned and not yet shown, and every category above it (the game's
-- LegacyChallengeViewedUtil, its unviewed list read, the book's seen list kept to what the game still holds)
local function ReadDots()
	wipe(ch.dots)
	local unviewed = rawget(_G, "LegacyChallengesUnviewed")
	if type(unviewed) ~= "table" then
		return
	end
	local seen = Seen()
	for id, cat in pairs(unviewed) do
		id, cat = Num(id), Num(cat)
		if id and cat and not (seen and seen[id]) then
			local cur, guard = cat, 0
			while cur and not ch.dots[cur] and guard < 8 do
				ch.dots[cur] = true
				cur, guard = ParentOf(cur), guard + 1
			end
		end
	end
	if seen then
		for id in pairs(seen) do
			if unviewed[id] == nil then
				seen[id] = nil
			end
		end
	end
end
Page.ReadDots = ReadDots

-- a category opened: its own challenges shown (the game's MarkCategoryViewed, in the book's list)
local function MarkSeen(cat)
	local unviewed = rawget(_G, "LegacyChallengesUnviewed")
	local seen = Seen()
	if type(unviewed) ~= "table" or not seen then
		return
	end
	local changed = false
	for id, c in pairs(unviewed) do
		if Num(c) == cat and not seen[id] then
			seen[id] = true
			changed = true
		end
	end
	if changed then
		ReadDots()
	end
end

local function DrawDots()
	local r = P.ribbons[2]
	if r and r.dot then
		r.dot:SetShown(next(ch.dots) ~= nil)
	end
end

-- the achievements you track (the game's content tracking)
local function TrackKind()
	local E = rawget(_G, "Enum")
	return E and E.ContentTrackingType and E.ContentTrackingType.Achievement
end

local function ReadTracked()
	wipe(ch.tracked)
	local kind = TrackKind()
	local ids = kind and Api("C_ContentTracking", "GetTrackedIDs", kind)
	for _, id in ipairs(type(ids) == "table" and ids or {}) do
		id = Num(id)
		if id then
			ch.tracked[id] = true
		end
	end
end

local function TrackingOff()
	local rules, E = rawget(_G, "C_GameRules"), rawget(_G, "Enum")
	local rule = E and E.GameRule and E.GameRule.TrackAchievementsDisabled
	if not (type(rules) == "table" and rule) then
		return false
	end
	local ok, on = pcall(rules.IsGameRuleActive, rule)
	return ok and on == true
end

-- the game's ToggleTracking: the most it tracks, a done one never
local function ToggleTrack(e)
	local kind = TrackKind()
	if not kind or TrackingOff() then
		return
	end
	if ch.tracked[e.id] then
		local E = rawget(_G, "Enum")
		Api("C_ContentTracking", "StopTracking", kind, e.id, E.ContentTrackingStopType
			and E.ContentTrackingStopType.Manual)
		MelloUI:PlayUISound("check_off")
	else
		local ids = Api("C_ContentTracking", "GetTrackedIDs", kind)
		local C = rawget(_G, "Constants")
		local most = type(C) == "table" and C.ContentTrackingConsts and Num(C.ContentTrackingConsts.MaxTrackedAchievements)
		if most and type(ids) == "table" and #ids >= most then
			local fmt = rawget(_G, "ACHIEVEMENT_WATCH_TOO_MANY")
			local ok, s = pcall(string.format, type(fmt) == "string" and fmt or "%d", most)
			Error(ok and s or nil)
			return
		end
		if (e.completed and e.isGuild) or e.mine then
			Error(rawget(_G, "ERR_ACHIEVEMENT_WATCH_COMPLETED"))
			return
		end
		local err = Api("C_ContentTracking", "StartTracking", kind, e.id)
		if err then
			local util = rawget(_G, "ContentTrackingUtil")
			if type(util) == "table" and type(util.DisplayTrackingError) == "function" then
				pcall(util.DisplayTrackingError, err)
			end
		end
		MelloUI:PlayUISound("check_on")
	end
	ReadTracked()
	DrawCards()
end
Page.ToggleTrack = ToggleTrack

-- the challenge's link into the open chat line (the game's LinkInChat); true when it went in
local function Link(e, open)
	local link = Call("GetAchievementLink", e.id)
	if type(link) ~= "string" then
		return false
	end
	local util = rawget(_G, "ChatFrameUtil")
	local insert = type(util) == "table" and util.InsertLink or rawget(_G, "ChatEdit_InsertLink")
	local ok, done = pcall(insert or error, link)
	if ok and done then
		return true
	end
	if open then   -- (the pad: no chat line open, so one is opened with the link in it)
		local openChat = type(util) == "table" and util.OpenChat or rawget(_G, "ChatFrame_OpenChat")
		return (pcall(openChat or error, link, rawget(_G, "DEFAULT_CHAT_FRAME")))
	end
	return false
end

-- the picked category's challenges (the game's detail pane: the filters' slice, the search's, one earned by another
-- character counted as not done while Incomplete is off)
local function ReadCards()
	wipe(ch.cards)
	local cat = D.cat and ch.cats[D.cat] and D.cat
	if not cat then
		return
	end
	local start, count = Indices(cat)
	for i = start + 1, start + count do
		local id, name, _, completed, month, day, year, desc, _, icon, reward, isGuild, mine = Call("GetAchievementInfo",
			cat, i)
		id = Num(id)
		if id and (mine or filters.incomplete) and Passes(id) then
			ch.cards[#ch.cards + 1] = { id = id, index = i, name = Txt(name) or "", desc = Txt(desc) or "", icon = icon,
				completed = completed == true, mine = mine == true, isGuild = isGuild == true,
				done = completed == true and mine == true, day = Num(day), month = Num(month), year = Num(year),
				reward = Txt(reward), points = Num(Api("C_Traits", "GetTraitCurrencyForAchievement", POINTS_ID, id)) or 0 }
		end
	end
end
Page.ReadCards = ReadCards

-- a counted step shows a bar (the game's ShouldShowCriteriaProgress)
local function ShowsBar(flags, have, need)
	local bit_ = rawget(_G, "bit")
	local flag = rawget(_G, "EVALUATION_TREE_FLAG_PROGRESS_BAR")
	flags, have, need = Num(flags), Num(have), Num(need)
	if not (flags and have and need and need > 0 and flag and bit_) then
		return false
	end
	return bit_.band(flags, flag) == flag
end

local function Steps(e)
	local n = Num(Call("GetAchievementNumCriteria", e.id)) or 0
	local done = 0
	for k = 1, n do
		local _, _, ok = Call("GetAchievementCriteriaInfo", e.id, k)
		if ok then
			done = done + 1
		end
	end
	return done, n
end

local function TextH(fs)
	return (Safe.Finite(fs:GetStringHeight()) or 0) / U(1)
end

local Card_OnClick, Card_OnEnter, Card_OnLeave, Track_OnClick

local function NewCard(i)
	local sheet = P.sheet
	local c = CreateFrame("Button", nil, sheet)
	c:SetFrameLevel(sheet:GetFrameLevel() + 2)
	c:RegisterForClicks("LeftButtonUp")
	c.bg = Book.Nine(c, "BACKGROUND", 1, CARDS, CARDS_W, CARDS_H, ART.card, CARD_CAP)
	c.lit = Book.Nine(c, "BACKGROUND", 2, CARDS, CARDS_W, CARDS_H, ART.cardLit, CARD_CAP)
	c.icon = Texture(c, "ARTWORK", 1)
	c.frame = Texture(c, "ARTWORK", 2)
	c.title = Book.Text(c, "GameFontNormalLarge", "ink")
	c.title:SetJustifyH("LEFT")
	c.title:SetJustifyV("MIDDLE")
	c.title:SetWordWrap(false)
	c.desc = Book.Text(c, "GameFontHighlightSmall", "ink")
	c.desc:SetJustifyH("LEFT")
	c.desc:SetJustifyV("TOP")
	c.seal = Texture(c, "ARTWORK", 3)
	Piece(c.seal, "seal")
	c.sealText = Book.Text(c, "GameFontNormalSmall", "plate")
	c.sealText:SetPoint("CENTER", c.seal, "CENTER", 0, 1)
	c.tick = Book.Tree.Atlas(c, "tick", "ARTWORK", 3)
	c.right = Book.Text(c, "GameFontHighlightSmall", "ink")
	c.right:SetJustifyH("RIGHT")
	c.right:SetWordWrap(false)
	Book.Ink(c.right, "faded")
	c.crit = {}
	-- Track: the book's box and tick, the game's word
	local t = CreateFrame("Button", nil, c)
	t:SetFrameLevel(c:GetFrameLevel() + 2)
	t.box = Texture(t, "ARTWORK", 1)
	local S = Spells()
	if S then
		S.Art(t.box, "box")
	end
	t.tick = Book.Tree.Atlas(t, "tick", "ARTWORK", 2)
	t.label = Book.Text(t, "GameFontNormal", "ink")
	t.label:SetJustifyH("LEFT")
	t.label:SetText(G("TRACK_ACHIEVEMENT", "Track"))
	t.card = c
	Perf.SetScript(t, "OnClick", Track_OnClick)
	c.track = t
	c.index = i
	Perf.SetScript(c, "OnClick", Card_OnClick)
	Perf.SetScript(c, "OnEnter", Card_OnEnter)
	Perf.SetScript(c, "OnLeave", Card_OnLeave)
	return c
end

local function CardAt(i)
	local c = P.cards[i]
	if not c then
		c = NewCard(i)
		P.cards[i] = c
	end
	return c
end

-- a step's parts on the card (made as a card first needs them)
local function CritAt(c, k)
	local s = c.crit[k]
	if not s then
		s = { box = Texture(c, "ARTWORK", 1), tick = Book.Tree.Atlas(c, "tick", "ARTWORK", 2),
			text = Book.Text(c, "GameFontHighlightSmall", "ink"), bar = Book.Tree.Bar(c, "ARTWORK", 1),
			fill = Book.Tree.Atlas(c, "fill", "ARTWORK", 2), count = Book.Text(c, "GameFontHighlightSmall", "plate") }
		local S = Spells()
		if S then
			S.Art(s.box, "box")
		end
		s.text:SetJustifyH("LEFT")
		s.text:SetJustifyV("TOP")
		s.count:SetJustifyH("CENTER")
		s.count:SetWordWrap(false)
		c.crit[k] = s
	end
	return s
end

local function HideCrit(s)
	s.box:Hide()
	s.tick:Hide()
	s.text:Hide()
	s.bar:Hide()
	s.fill:Hide()
	s.count:Hide()
end

-- an open card's steps in two columns (the game's LegacyChallengeObjectivesMixin:Display), from y; the y under them
local function LayCrit(c, e, y)
	local CW = L.CARD_W
	local n = Num(Call("GetAchievementNumCriteria", e.id)) or 0
	local colW = (CW - 2 * L.CARD_PAD - L.CARD_COL_GAP) / 2
	local Tree = Book.Tree
	local rowH = 0
	for k = 1, n do
		local text, _, done, have, need, _, flags = Call("GetAchievementCriteriaInfo", e.id, k)
		local s = CritAt(c, k)
		local bar = ShowsBar(flags, have, need)
		local col = (k - 1) % 2
		local lone = n == 1 and bar
		local x = L.CARD_PAD + col * (colW + L.CARD_COL_GAP)
		local w = lone and (CW - 2 * L.CARD_PAD) or colW
		HideCrit(s)
		local h
		if bar then
			have, need = Num(have) or 0, Num(need) or 1
			s.bar:Show()
			Tree.LayBar(s.bar, s.fill, x, y, w, have / need, rawget(_G, "NORMAL_FONT_COLOR"), c)
			s.count:Show()
			s.count:ClearAllPoints()
			s.count:SetPoint("CENTER", c, "TOPLEFT", U(x + w / 2), -U(y + L.BAR_H / 2))
			s.count:SetText(("%d / %d"):format(min(have, need), need))
			h = L.BAR_H
		else
			s.box:Show()
			Book.Rect(s.box, x, y + 1, x + L.BOX, y + 1 + L.BOX, c)
			s.tick:SetShown(done == true)
			Book.Rect(s.tick, x + 2, y + 3, x + L.BOX - 2, y + L.BOX - 1, c)
			s.text:Show()
			Book.Rect(s.text, x + L.BOX + 8, y + 3, x + w, y + 60, c)
			s.text:SetText(Txt(text) or "")
			Book.Ink(s.text, done and "text" or "faded")
			h = max(L.CRIT_MIN, TextH(s.text) + 6)
			Book.Rect(s.text, x + L.BOX + 8, y + 3, x + w, y + 3 + h, c)
		end
		rowH = max(rowH, h)
		if col == 1 or k == n then
			y = y + rowH + 6
			rowH = 0
		end
	end
	for k = n + 1, #c.crit do
		HideCrit(c.crit[k])
	end
	return y
end

-- a card drawn at y on the sheet: collapsed its name, a line of its text and its count; open its whole text, its steps
-- and Track; -> its height
local function DrawCard(c, e, open, y)
	local CW = L.CARD_W
	c.entry = e
	local dim = not e.done and not open
	local S = Spells()
	local s = L.CARD_SLOT
	if S then
		S.InFrame(c.frame, c.icon, s[1], s[2], s[3], s[4], c)
	end
	c.icon:SetTexture(e.icon or 134400)
	c.icon:SetDesaturated(dim)
	Book.Rect(c.title, L.CARD_TEXT_X, 12, CW - 96, 36, c)
	c.title:SetText(e.name)
	Book.Fit(c.title, U(CW - 96 - L.CARD_TEXT_X))
	Book.Ink(c.title, dim and "faded" or "text")
	local tracked = ch.tracked[e.id] == true
	local showTrack = (open or tracked) and not e.done and not TrackingOff()
	-- the seal with its points
	local points = e.points > 0
	c.seal:SetShown(points)
	c.sealText:SetShown(points)
	if points then
		Book.Rect(c.seal, CW - 20 - L.CARD_SEAL, 8, CW - 20, 8 + L.CARD_SEAL, c)
		c.sealText:SetText("+" .. e.points)
	end
	c.tick:SetShown(e.done)
	Book.Rect(c.tick, CW - 88, 16, CW - 66, 36, c)
	-- the line under the name: its date when done, else its steps done
	if e.done then
		local date = e.day and Call("FormatShortDate", e.day, e.month, e.year)
		c.right:SetText(Txt(date) or "")
	else
		local done, n = Steps(e)
		c.right:SetText(n > 0 and ("%d / %d"):format(done, n) or "")
	end
	Book.Rect(c.right, CW - 120, 50, CW - 14, 68, c)
	local descR = CW - 130
	local h
	if open then
		Book.Rect(c.desc, L.CARD_TEXT_X, 40, descR, 140, c)
		c.desc:SetMaxLines(0)
		c.desc:SetText(e.desc)
		local bottom = max(68, 40 + TextH(c.desc))
		Book.Rect(c.desc, L.CARD_TEXT_X, 40, descR, bottom + 2, c)
		local cy = LayCrit(c, e, bottom + 10)
		h = cy + (showTrack and 32 or 6) + 8
	else
		Book.Rect(c.desc, L.CARD_TEXT_X, 40, tracked and descR - 70 or descR, 60, c)
		c.desc:SetMaxLines(1)
		c.desc:SetText(e.desc)
		for k = 1, #c.crit do
			HideCrit(c.crit[k])
		end
		h = L.CARD_H
	end
	Book.Ink(c.desc, "faded")
	-- Track: at the card's foot when open, beside the count when only tracked
	local t = c.track
	t:SetShown(showTrack)
	if showTrack then
		local ty = open and h - 36 or 46
		local tx = open and CW - 150 or CW - 196
		Book.Rect(t, tx, ty, tx + 100, ty + 26, c)
		Book.Rect(t.box, 0, 2, L.BOX, 2 + L.BOX, t)
		Book.Rect(t.tick, 2, 4, L.BOX - 2, L.BOX, t)
		Book.Rect(t.label, L.BOX + 8, 0, 100, 26, t)
		t.label:SetJustifyV("MIDDLE")
		t.tick:SetShown(tracked)
	end
	local k = L.CARD_K
	Book.LayNine(c.bg, 0, 0, CW, h, k, c)
	Book.LayNine(c.lit, 0, 0, CW, h, k, c)
	c.bg:SetShown(not open)
	c.lit:SetShown(open or c.over == true)
	c.lit:SetAlpha(open and 1 or 0.6)
	Book.Rect(c, L.CARD_X, y, L.CARD_X + CW, y + h, P.sheet)
	c:Show()
	return h
end

DrawCards = function()
	if not (P.built and P.sheet) then
		return
	end
	ReadCards()
	local y = 0
	for i, e in ipairs(ch.cards) do
		local c = CardAt(i)
		local h = DrawCard(c, e, e.id == D.open, y)
		c.top, c.h = y, h
		y = y + h + L.CARD_GAP
	end
	for i = #ch.cards + 1, #P.cards do
		P.cards[i]:Hide()
		P.cards[i].entry = nil
	end
	local view = L.CARDS[4] - L.CARDS[2]
	P.sheet:SetHeight(U(max(y, view)))
	P.cardRange = max(0, y - view)
	local cur = (Safe.Finite(P.cardScroll:GetVerticalScroll()) or 0) / U(1)
	if cur > P.cardRange then
		P.cardScroll:SetVerticalScroll(U(P.cardRange))
	end
	P.cardsNone:SetShown(#ch.cards == 0)
	P.cardsNone:SetText(D.cat and Tr(TEXT.none) or "")
end
Page.DrawCards = function()
	DrawCards()
end

-- the open card brought into the page's room
local function ScrollTo(c)
	local view = L.CARDS[4] - L.CARDS[2]
	local cur = (Safe.Finite(P.cardScroll:GetVerticalScroll()) or 0) / U(1)
	local to = cur
	if c.top + c.h > cur + view then
		to = c.top + c.h - view
	end
	if c.top < to then
		to = c.top
	end
	P.cardScroll:SetVerticalScroll(U(max(0, min(P.cardRange or 0, to))))
end

-- a card opened or closed (one open at a time, as the game's selection)
local function Toggle(c)
	local e = c.entry
	if not e then
		return
	end
	D.open = D.open ~= e.id and e.id or nil
	MelloUI:PlayUISound(D.open and "check_on" or "check_off")
	DrawCards()
	if D.open then
		ScrollTo(c)
	end
end
Page.ToggleCard = Toggle

-- the game's ProcessClick: the chat-link modifier links it, the watch modifier (with no chat line open) tracks it,
-- else it opens or closes
Card_OnClick = function(self)
	local e = self.entry
	if not e then
		return
	end
	if IsModifiedClick() then
		if IsModifiedClick("CHATLINK") and Link(e) then
			return
		end
		if IsModifiedClick("QUESTWATCHTOGGLE") then
			ToggleTrack(e)
			return
		end
	end
	Toggle(self)
end

Card_OnEnter = function(self)
	self.over = true
	if self.entry and self.entry.id ~= D.open then
		self.lit:Show()
		self.lit:SetAlpha(0.6)
	end
	-- (the points' seal: the game's shield tooltip, its reward text, when there is one)
	local e = self.entry
	if e and e.reward and e.reward ~= "" then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(e.name)
		Book.TipLine(e.reward, "NORMAL_FONT_COLOR")
		GameTooltip:Show()
	end
end

Card_OnLeave = function(self)
	self.over = nil
	if self.entry and self.entry.id ~= D.open then
		self.lit:Hide()
	end
	GameTooltip_Hide()
end

Track_OnClick = function(self)
	local e = self.card and self.card.entry
	if e then
		ToggleTrack(e)
	end
end

-- the picked category's name on the right page
local function DrawName()
	if D.view ~= "challenges" then
		return
	end
	local c = D.cat and ch.cats[D.cat]
	P.nameR:SetText(c and c.name or "")
	Book.Fit(P.nameR, U(L.NAME_R[3] - L.NAME_R[1] - 20))
end

-- the first category with challenges of its own (its parents opened), when none is picked
local function FirstCat()
	local function Find(cats)
		for _, c in ipairs(cats) do
			if c.has then
				return c
			end
			local kid = Find(c.kids)
			if kid then
				return kid
			end
		end
		return nil
	end
	local c = Find(ch.roots)
	if c then
		local up = c.up
		while up do
			D.folded[up.id] = true
			up = up.up
		end
		MarkSeen(c.id)
	end
	return c and c.id or nil
end

DrawChallenges = function()
	if not (P.built and P.chView) then
		return
	end
	ReadTracked()
	ReadCats()
	if not (D.cat and ch.cats[D.cat] and ch.cats[D.cat].has) then
		D.cat = FirstCat()
		D.open = nil
	end
	Flatten()
	list.Draw()
	DrawCards()
	DrawName()
	local earned, all = Points()
	P.headPoints:SetText(earned)
	local fmt = rawget(_G, "LEGACY_POINTS_CURR_MAX")
	local ok, s = pcall(string.format, type(fmt) == "string" and fmt or "%d / %d", earned, all)
	P.hbarText:SetText(ok and s or "")
	Book.Tree.LayBar(P.hbar, P.hfill, L.HBAR[1], L.HBAR[2], L.HBAR[3], all > 0 and earned / all or 0,
		rawget(_G, "NORMAL_FONT_COLOR"))
	P.chNone:SetShown(#ch.rows == 0)
end
Page.DrawChallenges = function()
	DrawChallenges()
end

-- a category clicked: a parent opens or closes (the game's SelectCategory), one with challenges is picked
local function Pick(d)
	local c = d.cat
	if not c then
		return
	end
	if c.isParent then
		D.folded[c.id] = not D.folded[c.id] or nil
	end
	MarkSeen(c.id)
	if c.has and D.cat ~= c.id then
		D.cat = c.id
		D.open = nil
		P.cardScroll:SetVerticalScroll(0)
		MelloUI:PlayUISound("page")
	end
	Flatten()
	list.Draw()
	DrawCards()
	DrawName()
	DrawDots()
end

local function Fold(d)
	D.folded[d.index] = not D.folded[d.index] or nil
	if d.cat and not d.cat.has then
		MarkSeen(d.index)
		DrawDots()
	end
	Flatten()
	list.Draw()
end

local function Extras(r)
	r.dot = r.content:CreateTexture(nil, "OVERLAY", nil, 3)
	pcall(r.dot.SetAtlas, r.dot, "UI-HUD-MicroMenu-Communities-Icon-Notification")
	r.dot:SetSize(U(L.DOT), U(L.DOT))
	r.dot:SetPoint("CENTER", r.content, "TOPLEFT", U(L.LIST.w - L.DOT_X), -U(16))
	r.dot:Hide()
end

local function DrawExtras(r, d)
	r.dot:SetShown(d ~= nil and ch.dots[d.index] == true)
end

-- the search's results (ACHIEVEMENT_SEARCH_UPDATED): the challenges that pass (the game's GetFilteredChallenges)
local function ReadFiltered()
	if not D.search then
		ch.filtered = nil
		return
	end
	local found = {}
	local n = Num(Call("GetNumFilteredAchievements")) or 0
	for i = 1, n do
		local id = Num(Call("GetFilteredAchievementID", i))
		if id then
			found[id] = true
		end
	end
	ch.filtered = found
end

-- the search typed: the game's own (it answers with ACHIEVEMENT_SEARCH_UPDATED); none: every challenge
local function Search(text)
	text = text ~= "" and text or nil
	if text == D.search and not D.searchAgain then
		return
	end
	D.searchAgain = nil
	D.search = text
	if text then
		Call("SetAchievementSearchString", text)
		D.searched = true
	else
		if D.searched then
			Call("SetAchievementSearchString", "")
			D.searched = nil
		end
		ch.filtered = nil
		DrawChallenges()
	end
end
Page.Search = Search

-- the filters' rows on the cog (the game's two checkboxes)
local filterRows = {}
local function FilterRows()
	for i, key in ipairs({ "completed", "incomplete" }) do
		local r = filterRows[i] or {}
		filterRows[i] = r
		r.label = key == "completed" and G("ACHIEVEMENTFRAME_FILTER_COMPLETED", "Completed")
			or G("ACHIEVEMENTFRAME_FILTER_INCOMPLETE", "Incomplete")
		r.kind, r.ticked = "check", filters[key]
		r.click = function()
			filters[key] = not filters[key]
			DrawChallenges()
		end
	end
	return filterRows
end
Page.FilterRows = FilterRows

local function TrayAt()
	return L.TRAY[1], L.TRAY[2], L.TRAY[3], 1
end

local function Scroll_OnWheel(self, delta)
	local cur = Safe.Finite(self:GetVerticalScroll()) or 0
	self:SetVerticalScroll(max(0, min(U(P.cardRange or 0), cur - delta * U(L.WHEEL))))
end

local function BuildChallenges(holder)
	local v = CreateFrame("Frame", nil, holder)
	v:SetAllPoints(holder)
	v:SetFrameLevel(holder:GetFrameLevel() + 1)
	P.chView = v
	P.headIcon = Texture(v, "ARTWORK", 1)
	P.headFrame = Texture(v, "ARTWORK", 2)
	Emblem(P.headFrame, P.headIcon, "shield", L.HEAD)
	ShieldHit(v, L.HEAD)
	P.headPoints = Book.Text(v, "Fancy24Font", "ink")
	P.headPoints:SetJustifyH("LEFT")
	P.headPoints:SetPoint("LEFT", Book.frame, "TOPLEFT", U(L.HEAD_POINTS[1]), -U(L.HEAD_POINTS[2]))
	P.hbar = Book.Tree.Bar(v, "ARTWORK", 1)
	P.hfill = Book.Tree.Atlas(v, "fill", "ARTWORK", 2)
	P.hbarText = Centred(v, "GameFontHighlightSmall", "plate", L.HBAR[1] + L.HBAR[3] / 2, L.HBAR[2] + 12, L.HBAR[3])
	list = Book.Tree.New({ data = ch.rows, box = L.LIST, Selected = function()
		return D.cat or 0
	end, Pick = Pick, Fold = Fold, Extras = Extras, DrawExtras = DrawExtras, tips = true })
	list.Build(v)
	P.list = list
	P.chNone = Book.Text(v, "GameFontHighlight", "ink")
	Book.Ink(P.chNone, "faded")
	Book.Rect(P.chNone, L.LIST.x, L.LIST.y + 40, L.LIST.x + L.LIST.w, L.LIST.y + 80)
	P.chNone:SetJustifyH("CENTER")
	P.chNone:SetText(G("LEGACY_NO_CHALLENGES", TEXT.none))
	-- the cards on the right page, scrolled with the wheel
	local r = L.CARDS
	local scroll = CreateFrame("ScrollFrame", nil, v)
	Book.Rect(scroll, r[1], r[2], r[3], r[4])
	scroll:SetFrameLevel(v:GetFrameLevel() + 3)
	scroll:EnableMouseWheel(true)
	Perf.SetScript(scroll, "OnMouseWheel", Scroll_OnWheel)
	local sheet = CreateFrame("Frame", nil, scroll)
	sheet:SetSize(U(r[3] - r[1]), U(r[4] - r[2]))
	scroll:SetScrollChild(sheet)
	P.cardScroll, P.sheet = scroll, sheet
	P.cardsNone = Book.Text(v, "GameFontHighlight", "ink")
	Book.Ink(P.cardsNone, "faded")
	Book.Rect(P.cardsNone, r[1] + 20, r[2] + 40, r[3] - 20, r[2] + 80)
	P.cardsNone:SetJustifyH("CENTER")
end

--------------------------------------------------------------------------------
-- the Trees: the book's talent engine on the three Legacy trees (each its own trait tree and config)
--------------------------------------------------------------------------------

local Trees = { key = "legacy", art = "legacy_trees", window = "legacy", ownTitle = true }
Page.Trees = Trees

-- every node of the three trees read into the engine's shape: a tree a group, its nodes on one 4 x 4 grid (the trees
-- share it: posX / posY in steps of 900 from the lowest of all three), its gates, the shared points
local function ReadTrees(D_, page)
	D_.groupAt = {}
	D_.left, D_.max, D_.staged, D_.locked, D_.cannotRefund = 0, 0, false, false, false
	D_.cfg, D_.tree = nil, nil
	local any, minX, minY = false, nil, nil
	for i, t in ipairs(TREES) do
		local cfg = Num(Api("C_Traits", "GetConfigIDByTreeID", t.id))
		local g = { id = t.id, tree = t.id, cfg = cfg, art = t.art, name = G(t.global, t.english), spent = 0, max = 0,
			cols = 4, rows = 4, icon = 134400 }
		D_.groups[i] = g
		D_.byGroup[i] = {}
		D_.groupAt[t.id] = i
		if cfg then
			any = true
			D_.cfg, D_.tree = D_.cfg or cfg, D_.tree or t.id
			local cur = (Api("C_Traits", "GetTreeCurrencyInfo", cfg, t.id, false) or {})[1]
			if type(cur) == "table" then
				D_.left = Num(cur.quantity) or 0
				D_.cap = Num(cur.maxQuantity) or 0
				g.spent = Num(cur.spentInTree) or 0
			end
			if Api("C_Traits", "ConfigHasStagedChanges", cfg) == true then
				D_.staged = true
			end
			for _, id in ipairs(Api("C_Traits", "GetTreeNodes", t.id) or {}) do
				local n = Api("C_Traits", "GetNodeInfo", cfg, id)
				if type(n) == "table" and n.isVisible and Num(n.type) ~= 3 then
					local entry = (n.activeEntry and n.activeEntry.entryID) or (n.entryIDs and n.entryIDs[1])
					local spell, name, icon = page.Look(entry, cfg)
					local node = { id = id, info = n, group = i, entry = entry, spell = spell, name = name, icon = icon,
						x = Num(n.posX) or 0, y = Num(n.posY) or 0, cfg = cfg }
					D_.nodes[id] = node
					table.insert(D_.byGroup[i], node)
					local ranks = Num(n.maxRanks) or 0
					local cost = Api("C_Traits", "GetNodeCost", cfg, id)
					local each = type(cost) == "table" and cost[1] and Num(cost[1].amount) or 1
					g.max = g.max + ranks * each
					minX = minX and min(minX, node.x) or node.x
					minY = minY and min(minY, node.y) or node.y
				end
			end
			local info = Api("C_Traits", "GetTreeInfo", cfg, t.id)
			g.gates = type(info) == "table" and info.gates or {}
		end
	end
	local step = page.L.STEP
	for _, node in pairs(D_.nodes) do
		local n = node.info
		node.col = max(0, floor((node.x - (minX or 0)) / step + 0.5))
		node.row = max(0, floor((node.y - (minY or 0)) / step + 0.5))
		local g = D_.groups[node.group]
		g.cols, g.rows = max(g.cols, node.col + 1), max(g.rows, node.row + 1)
		node.canBuy = n.canPurchaseRank == true and D_.left > 0
		node.canRefund = n.canRefundRank == true and (Num(n.ranksPurchased) or 0) > 0
	end
	-- the gates: per tree its first row still shut (its gate left of its top left node)
	for i, g in ipairs(D_.groups) do
		for _, gate in ipairs(g.gates or {}) do
			local n = D_.nodes[gate.topLeftNodeID]
			local cond = n and Api("C_Traits", "GetConditionInfo", g.cfg, gate.conditionID)
			if type(cond) == "table" and cond.isMet == false then
				local have = D_.gates[i]
				if not have or n.row < have.node.row then
					D_.gates[i] = { node = n, need = Num(cond.spentAmountRequired) or 0, cond = gate.conditionID }
				end
			end
		end
	end
	return any
end
Page.ReadTrees = ReadTrees

local SRC = {
	Read = ReadTrees,
	Icon = function(t, g)
		EmblemArt(t, g.art)
	end,
	Points = function(g)
		return Tr(TEXT.treePoints):format(g.spent, g.max)
	end,
	Frac = function(g)
		return g.max > 0 and g.spent / g.max or 0
	end,
	LeftLine = function(D_)
		local amount, avail = rawget(_G, "LEGACY_POINTS_AMOUNT"), rawget(_G, "LEGACY_POINTS_AVAILABLE")
		if type(amount) == "string" and type(avail) == "string" then
			local ok, s = pcall(function()
				return avail:format(amount:format(D_.left))
			end)
			if ok then
				return s
			end
		end
		return Tr(TEXT.available):format(D_.left)
	end,
	Build = function(holder, parts)
		-- the points' shield and the line under the points left (the sketch's places), the picked tree's points
		local rect = { 172, 712, 228, 762 }
		parts.legacyIcon = Texture(holder, "ARTWORK", 1)
		parts.legacyFrame = Texture(holder, "ARTWORK", 2)
		Emblem(parts.legacyFrame, parts.legacyIcon, "shield", rect)
		ShieldHit(holder, rect)
		parts.left:ClearAllPoints()
		parts.left:SetPoint("LEFT", Book.frame, "TOPLEFT", U(242), -U(728))
		parts.leftSub = Book.Text(holder, "GameFontNormal", "ink")
		Book.Ink(parts.leftSub, "faded")
		parts.leftSub:SetPoint("LEFT", Book.frame, "TOPLEFT", U(242), -U(756))
		parts.treeSpent = Centred(holder, "GameFontNormal", "ink", 1009.5, 324, 380)
		Book.Ink(parts.treeSpent, "faded")
	end,
	Draw = function(parts, D_)
		local spent = 0
		for _, g in ipairs(D_.groups) do
			spent = spent + g.spent
		end
		parts.leftSub:SetText(Tr(TEXT.earnedSpent):format(Earned(), spent))
		local g = D_.groups[Trees.pick or 1]
		parts.treeSpent:SetText(g and Tr(TEXT.spentHere):format(g.spent) or "")
	end,
	commit = "traits",
	CanReset = function(D_, page)
		local g = D_.groups[page.pick or 1]
		return g ~= nil and g.cfg ~= nil and g.spent > 0
	end,
	resetText = Tr(TEXT.reset),
	L = { MIDDLE_Y = true, STEP = 900, COL = 120, ROW = 116 },
	title = false, leftName = Tr(TEXT.legacyTrees), tabs = false, ribbons = false, search = false,
	DefaultPick = function()
		return 1
	end,
}
Page.SRC = SRC   -- (the tests)

--------------------------------------------------------------------------------
-- the window's views (its ribbons): the Reward Track, the Challenges, the Trees
--------------------------------------------------------------------------------

Page.ORDER = { "track", "challenges", "trees" }
local RIBBON = {
	track = { "Interface\\Icons\\UI_Chat", "LEGACY_REWARD_TRACK_TAB_TOOLTIP", TEXT.track },
	challenges = { "Interface\\Icons\\Achievement_GuildPerk_HonorableMention", "LEGACY_CHALLENGE_TAB_TOOLTIP",
		TEXT.challenges },
	trees = { "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend", "LEGACY_TREE_TAB_TOOLTIP", TEXT.trees },
}

local function ViewName(key)
	local rb = RIBBON[key]
	return G(rb[2], rb[3])
end

local function DrawRibbons()
	for i, r in ipairs(P.ribbons) do
		local on = Page.ORDER[i] == D.view
		r.rest:SetShown(not on)
		r.lit:SetShown(on)
		Book.Light(r.label, on and "lit" or "plate")
	end
	DrawDots()
end

-- the Trees' engine made on their first show (its parts on a holder of their own)
local function TreesReady()
	if not Trees.built then
		Book.TalentEngine(Trees, SRC)
		P.treesView = CreateFrame("Frame", nil, P.holder)
		P.treesView:SetAllPoints(P.holder)
		P.treesView:SetFrameLevel(P.holder:GetFrameLevel() + 1)
		Trees.Build(P.treesView)
		Trees.built = true
	end
	return Trees
end

local function ShowView()
	local view = D.view
	P.trackView:SetShown(view == "track")
	P.chView:SetShown(view == "challenges")
	if view == "trees" then
		TreesReady()
	end
	if P.treesView then
		P.treesView:SetShown(view == "trees")
	end
	local own = view ~= "trees"   -- (the Trees' engine carves its own names)
	P.nameL:SetShown(own)
	P.nameR:SetShown(own)
	if own then
		P.nameL:SetText(ViewName(view))
		Book.Fit(P.nameL, U(L.NAME_L[3] - L.NAME_L[1] - 20))
		if view == "track" then
			P.nameR:SetText(Tr(TEXT.rewards))
			Book.Fit(P.nameR, U(L.NAME_R[3] - L.NAME_R[1] - 20))
		end
	end
	if P.tray then
		P.tray.frame:Hide()
		P.tray.cog:SetShown(view == "challenges")
	end
	if P.search then
		P.search.hint:SetText(Tr(view == "trees" and TEXT.searchTalents or TEXT.searchChallenges))
	end
	DrawRibbons()
end

local function DrawView()
	if D.view == "track" then
		DrawTrack()
	elseif D.view == "challenges" then
		DrawName()
		DrawChallenges()
	elseif Trees.built then
		Trees.Update()
	end
end

-- the view shown (keep: the search's text left as typed -- typing on the Reward Track turns to Challenges)
function Page.SetView(view, quiet, keep)
	if not RIBBON[view] then
		view = "track"
	end
	local was = D.view
	local changed = was ~= view
	if changed and D.view == "trees" and Trees.built then
		Trees.OnHide()
	end
	D.view = view
	Page.art = view == "trees" and "legacy_trees" or "legacy"
	if not P.built then
		return
	end
	if changed then
		if Book.page == Page then
			Book.Repaint()
		end
		if not quiet then
			Book.TurnView(Page, was, view, Page.ORDER)   -- (the leaf turns, from the old picture: BookTurn.lua)
		end
	end
	if P.search and not keep then
		local text = view == "trees" and Trees.D and Trees.D.searching or (view ~= "trees" and D.search) or nil
		P.search:SetText(text or "")
		P.search:ClearFocus()
	end
	ShowView()
	if changed and view == "trees" then
		Trees.OnShow()
	else
		DrawView()
	end
end

local function Ribbon_OnClick(self)
	Page.SetView(Page.ORDER[self.index])
end

-- the banner's search: the Trees' marks their talents (the engine's), else the challenges (the Reward Track turned
-- to Challenges as it is typed in)
function Page.SearchNow(box)
	if D.view == "trees" then
		if Trees.built then
			Trees.SearchNow(box)
		end
		return
	end
	local text = (Txt(box:GetText()) or ""):match("^%s*(.-)%s*$")
	if D.view == "track" then
		if text == "" then
			return
		end
		Page.SetView("challenges", true, true)
	end
	Search(text)
end

--------------------------------------------------------------------------------
-- the pad (BookPad.lua asks; the game's footers: on the track navigate; on a card A opens it, X links it, Y tracks
-- it; on a talent A adds a point, Y takes one back, X applies)
--------------------------------------------------------------------------------

function Page.PadFirst()
	if D.view == "track" then
		local r = P.rewards[1]
		return r and r:IsVisible() and r or nil
	elseif D.view == "challenges" then
		return list and list.PadFirst() or nil
	end
	return Trees.built and Trees.PadFirst() or nil
end

local function SearchKeys(c)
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

function Page.PadKeys(c)
	if P.search and c == P.search then
		return SearchKeys(c)
	end
	if D.view == "trees" then
		local keys = Trees.built and Trees.PadKeys(c) or nil
		-- (Y with nothing to take back on the talent: Undo the waiting changes, or Reset the tree)
		if keys and not keys.Y and Trees.parts.undo and Trees.parts.undo:IsEnabled() then
			keys.Y = { Trees.parts.reset and Tr(TEXT.resetShort) or Tr(TEXT.undo), Trees.Undo }
		end
		return keys
	end
	if c and c.reward then
		return { A = false }
	end
	local e = c and c.entry
	if e and c.track then
		local keys = { A = Tr(e.id == D.open and TEXT.close or TEXT.open),
			X = { Tr(TEXT.link), function()
				Link(e, true)
			end } }
		if not e.done and not TrackingOff() then
			keys.Y = { ch.tracked[e.id] and G("UNTRACK_ACHIEVEMENT", "Untrack") or G("TRACK_ACHIEVEMENT", "Track"),
				function()
					ToggleTrack(e)
				end }
		end
		return keys
	end
	return list and list.PadKeys(c) or nil
end

function Page.PadPress(c)
	return P.tray ~= nil and P.tray.PadPress(c)
end

function Page.PadStep()
	return P.tray and P.tray.PadStep() or nil
end

function Page.PadFocus(c)
	if P.tray then
		P.tray.PadFocus(c)
	end
	-- (a card walked to on a long page: brought into the room)
	if c and c.entry and c.track and c.top then
		ScrollTo(c)
	end
end

-- LB / RB: the three ribbons
local shoulders
function Page.PadShoulders()
	if not P.built then
		return nil
	end
	if not shoulders then
		shoulders = { vertical = true, skip = {}, focus = Page.PadFirst }
		function shoulders.step(step)
			local at = 1
			for i, key in ipairs(Page.ORDER) do
				if key == D.view then
					at = i
				end
			end
			local to = Page.ORDER[at + (step > 0 and 1 or -1)]
			if not to then
				return false
			end
			Page.SetView(to)
			return true
		end
	end
	for _, r in ipairs(P.ribbons) do
		shoulders.skip[r] = true
	end
	shoulders.first, shoulders.last = P.ribbons[1], P.ribbons[#P.ribbons]
	return shoulders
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

function Page.Build(holder)
	P.holder = holder
	P.title = Book.Text(holder, "GameFontNormalLarge", "title")
	Book.Rect(P.title, L.TITLE[1], L.TITLE[2], L.TITLE[3], L.TITLE[4])
	P.title:SetJustifyH("CENTER")
	P.title:SetJustifyV("MIDDLE")
	P.title:SetText(G("LEGACY_BUTTON", "Legacy"))
	Book.Fit(P.title, U(L.TITLE[3] - L.TITLE[1]))
	P.nameL = Name(holder, L.NAME_L)
	P.nameR = Name(holder, L.NAME_R)
	local S = Spells()
	if S then
		for i, key in ipairs(Page.ORDER) do
			local r = S.Ribbon(holder, i)
			local rb = RIBBON[key]
			r.icon:SetTexture(rb[1])
			r.label:SetText(ViewName(key))
			Book.Fit(r.label, U(S.L.RIB_NAME[3]))
			Book.Tip(r, ViewName(key))
			Perf.SetScript(r, "OnClick", Ribbon_OnClick)
			if key == "challenges" then
				r.dot = r.art:CreateTexture(nil, "OVERLAY", nil, 4)
				pcall(r.dot.SetAtlas, r.dot, "UI-HUD-MicroMenu-Communities-Icon-Notification")
				local f = S.L.RIB_FRAME
				local top = S.L.RIB_TOPS[i]
				Book.Rect(r.dot, f[1] + f[3] - 10, top + f[2] - 4, f[1] + f[3] + 8, top + f[2] + 14)
				r.dot:Hide()
			end
			P.ribbons[i] = r
		end
	end
	BuildTrack(holder)
	BuildChallenges(holder)
	if S and S.Tray then
		P.tray = S.Tray(holder, { cog = L.COG, at = TrayAt, tip = Tr(TEXT.filters), rows = FilterRows })
	end
	P.search = Book.SearchBox(holder, L.SEARCH, Tr(TEXT.searchChallenges), Page.SearchNow)
	P.built = true
	ReadDots()
	Page.SetView(D.view, true)
end

--------------------------------------------------------------------------------
-- the page's life: read on its show and on the game's events while it shows (each view its own)
--------------------------------------------------------------------------------

local TRACK_EVENTS = { MAJOR_FACTION_RENOWN_LEVEL_CHANGED = true, MAJOR_FACTION_UNLOCKED = true }
local CH_EVENTS = { CRITERIA_UPDATE = true, CONTENT_TRACKING_UPDATE = true, TRACKED_ACHIEVEMENT_LIST_CHANGED = true }
local TREE_EVENTS = {}
do
	local E = { "TRAIT_CONFIG_UPDATED", "CONFIG_COMMIT_FAILED", "TRAIT_TREE_CHANGED", "TRAIT_NODE_CHANGED",
		"TRAIT_NODE_CHANGED_PARTIAL", "TRAIT_NODE_ENTRY_UPDATED", "TRAIT_TREE_CURRENCY_INFO_UPDATED",
		"TRAIT_CONFIG_LIST_UPDATED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "UNIT_SPELLCAST_SUCCEEDED" }
	for _, e in ipairs(E) do
		TREE_EVENTS[e] = true
	end
end
Page.EVENTS = { "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "MAJOR_FACTION_UNLOCKED", "ACHIEVEMENT_EARNED", "CRITERIA_UPDATE",
	"ACHIEVEMENT_SEARCH_UPDATED", "CONTENT_TRACKING_UPDATE", "TRACKED_ACHIEVEMENT_LIST_CHANGED" }
for e in pairs(TREE_EVENTS) do
	Page.EVENTS[#Page.EVENTS + 1] = e
end

function Page.Wants(event, ...)
	if event == "ACHIEVEMENT_SEARCH_UPDATED" then
		ReadFiltered()
		return "challenges"
	end
	if event == "ACHIEVEMENT_EARNED" then
		return "dots", "challenges", "points"   -- (the game's unviewed list written by its own handler: read after)
	end
	if TRACK_EVENTS[event] then
		return "points", "track"
	end
	if CH_EVENTS[event] then
		return D.view == "challenges" and "challenges" or nil
	end
	if TREE_EVENTS[event] then
		local a
		if Trees.built then
			a = Trees.Wants(event, ...)
		end
		if event == "TRAIT_TREE_CURRENCY_INFO_UPDATED" then
			return "points", a and "trees" or nil
		end
		return a and "trees" or nil
	end
	return nil
end

function Page.Refresh(what)
	if not P.built then
		return
	end
	local all = what == "all"
	if all or what.dots then
		ReadDots()
		DrawDots()
	end
	if D.view == "track" and (all or what.track or what.points) then
		DrawTrack()
	elseif D.view == "challenges" and (all or what.challenges or what.points or what.dots) then
		DrawChallenges()
	elseif D.view == "trees" and Trees.built and (all or what.trees or what.points) then
		Trees.Refresh("all")
	end
end

function Page.OnShow()
	if D.search then
		D.searchAgain = true   -- (the game's search string may have changed while the book was closed)
		Search(D.search)
	end
	if D.view == "trees" and Trees.built then
		Trees.OnShow()
	end
	Page.Refresh("all")
end

function Page.OnHide()
	if P.tray then
		P.tray.frame:Hide()
	end
	if P.search then
		P.search:ClearFocus()
	end
	if Trees.built then
		Trees.OnHide()
	end
	P.overReward = nil
end

-- (the game's ShowLegacyChallenge: an achievement shown) its card open in its category: the search cleared and the
-- filters back to the game's defaults, its parents opened, it brought into the room
function Page.ToChallenge(id)
	id = Num(id)
	if not id then
		return false
	end
	Page.SetView("challenges", true)
	if D.search then
		if P.search then
			P.search:SetText("")
		end
		Search("")
	end
	local cat = Num(Call("GetAchievementCategory", id))
	if not cat then
		return false
	end
	-- (the filters back to the game's defaults: the challenge asked for shows, whether it is done or not)
	filters.completed, filters.incomplete = true, true
	ReadCats()
	if not ch.cats[cat] then
		return false
	end
	local up = ch.cats[cat].up
	while up do
		D.folded[up.id] = true
		up = up.up
	end
	D.cat, D.open = cat, id
	MarkSeen(cat)
	P.cardScroll:SetVerticalScroll(0)
	DrawChallenges()
	DrawDots()
	for _, c in ipairs(P.cards) do
		if c.entry and c.entry.id == id and c:IsShown() then
			ScrollTo(c)
		end
	end
	return true
end

-- (BookPad.lua: the game's Legacy window covered in the Gamepad UI) the book on the view the game's shows (its tab:
-- 1 the track, 2 the challenges, 3 the trees; read only)
function Page.FromGame(game)
	local at = game and Num(game.currentPage)
	local view = at and Page.ORDER[at]
	if view then
		Page.SetView(view, true)
	end
end

--------------------------------------------------------------------------------
-- the doors: the game's own code opening its Legacy window, the book in its place (out of a fight, out of the
-- Gamepad UI -- there BookPad.lua covers the game's window -- while the book stands in)
--------------------------------------------------------------------------------

-- the game's window closed for the book (its HideUIPanel, its secure panel delegate): only while it shows, out of a
-- fight, out of the Gamepad UI (there BookPad.lua covers it), while the book stands in; true when it was
local function CloseGame()
	local game = rawget(_G, "LegacySystemFrame")
	if not (game and game:IsShown()) or Book.dooring or not Book.standing or InCombatLockdown() or Safe.GamepadUI() then
		return false
	end
	HideUIPanel(game)
	return true
end

-- the book open on the Legacy page now (on its view), else opened there; or closed when it already showed that view
local function Open(view, toggle)
	local f = Book.frame
	local shown = f and f:IsShown() and Book.page == Page
	if toggle and shown and (not view or D.view == view) then
		Book.Hide()
		return
	end
	if view then
		Page.SetView(view, true)
	end
	if shown then
		return
	end
	if f and f:IsShown() then
		Book.SetPage("legacy")
		Book.Raise()
		Book.LaySecure()
	else
		Book.Show("legacy")
	end
end

-- ToggleLegacySystemUI (another addon's call; the micro button and the key are the book's already)
local function SystemToggled()
	if CloseGame() then
		Open(nil, true)
	end
end

-- ToggleLegacyChallenges (the achievement key: the game's AchievementFrame_ToggleAchievementFrame)
local function ChallengesToggled()
	if CloseGame() then
		Open("challenges", true)
	end
end

-- ShowLegacyChallenge (an achievement shown: the game's ShowAchievementFrameForAchievement)
local function ChallengeShown(id)
	if CloseGame() then
		Open("challenges")
		Page.ToChallenge(id)
	end
end

-- (Book.lua's OnEnable) the game's openers heard, post-hooks only
function Page.Hook()
	if Page.hooked then
		return
	end
	Page.hooked = true
	for name, fn in pairs({ ToggleLegacySystemUI = SystemToggled, ToggleLegacyChallenges = ChallengesToggled,
		ShowLegacyChallenge = ChallengeShown }) do
		if type(rawget(_G, name)) == "function" then
			hooksecurefunc(name, fn)
		end
	end
end

-- the Legacy micro button's cover and the key: the book's Legacy window (nothing while Legacy is locked)
function Page.MicroClick()
	if Page.KeyDead() then
		return
	end
	Book.Toggle("legacy")
end

function Page.CoverTip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local name = G("LEGACY_BUTTON", "Legacy")
	if Page.KeyDead() then
		GameTooltip:SetText(name)
		Book.TipLine(Page.DeadTip(), "RED_FONT_COLOR")
		GameTooltip:Show()
		return
	end
	local fn = rawget(_G, "MicroButtonTooltipText")
	local ok, s = pcall(fn or error, name, "TOGGLELEGACYSYSTEM")
	GameTooltip:SetText(ok and type(s) == "string" and s or name)
	GameTooltip:Show()
end
