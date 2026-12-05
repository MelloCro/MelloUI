--------------------------------------------------------------------------------
-- MelloUI Book - the PvP page
--
-- (2.1.116; docs/plans/book-pvp.md, its parity list docs/plans/book-character-parity.md section E) The user,
-- 2026-12-04: "looks good, Player vs Player Next", then of the sketch's dial: "the game's own dial". The game's PvP
-- tab (Camelot PVPRankFrame.lua / .xml and the Character window's side pane) on the book's PvP spread (pvp.tga: the
-- Reputation spread with the PvP ribbon lit, the left page's list groove and the right page's bar plate painted out,
-- the divider under the subtitle, a twin of the name plate on the left page for the rank line; the right page's
-- name plate painted out 2026-12-05 for the carved title).
--
--   The left page: the season's end (every second while the page shows; whole days over a day, else down to seconds,
--     two units; hidden at 0), the season, the rank line ("Rank 6 - Knight", "Civilian" before rank 1), the game's
--     own dial (its glow, the faction cloth, the bronze ring, the rank insignia, the orange fill for the rank points,
--     the rank number in its gold ring), "Rank Points: x / y".
--   The right page: the rank's title (carved in the parchment, else engraved) and "Rank N", the weekly cap, Total Rank Progress, this week's cap increase, the
--     first rank above yours with rewards (each reward's icon in the book's slot frame, its name) and the vendor line
--     by faction. No rank data: the game's line on the right page, the left page not filled (the game's).
--   No tooltips, no sound, no clicks (the game's tab has none). Everything from the PvP rank faction (2800); a number
--     read secret counts as no data.
--   Its life: built on its first show; heard only while it shows; the timer's ticker only while it shows.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Book = MelloUI.Book
local Tree = Book.Tree
local W = MelloUI.Widgets
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "pvp", art = "pvp" }
Book.Pages = Book.Pages or {}
Book.Pages.pvp = Page

local format, floor, max, min = string.format, math.floor, math.max, math.min

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background, pvp.tga, as the sketch the
-- user approved, 2026-12-04) and the game's rules
--------------------------------------------------------------------------------

local LCX = 387                         -- the left page's middle
local TIMER_X, TIMER_Y = 650, 272       -- the season's end: its right end, its middle
local SEASON_Y = 314
local RANK = { 191, 340, 583, 402 }     -- the left page's plate (the rank line)
local DIAL_Y = 612
local POINTS_Y = 798
local NAME = { 795, 241, 1224, 283 }    -- the right page's name (the rank's title: carved, else engraved live)
local SUB_Y = 304
local TEXT_X, TEXT_Y, TEXT_W = 792, 360, 440
local EMPTY_Y = 520
local PLATE_OUT = 6                     -- the heading's plate past the text on each side
local ICON = 32                         -- a reward's icon (the game's icon row), in the book's units
local NAME_GAP = 12
-- the rank's title carved in the parchment where the game's dark plate was (plates_paint_out.py painted it out; the
-- user, 2026-12-05: "Expend that to Player vs Player, Currency and Statistics tab aswell", of the Reputation and
-- Skills pages' carved names): ChatGPT's carvings the Spellbook's way, one cell each in pvp_names.tga
-- (book_spec_titles/cut_plates.py, Book.Carving); a title without one (another language, a rank Forever renames)
-- engraved live in NAME
local NAME_X = 1009.5   -- (the old plate's middle: the Spellbook names' notch)
local CARVED = { file = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\pvp_names.tga", w = 2048, h = 256,
	y = 237, cellH = 60, cells = {
		["Blood Guard"] = { 578, 124, 275, -137.5 }, ["Centurion"] = { 1385, 124, 227, -113.5 },
		["Champion"] = { 1614, 124, 221, -110.5 }, ["Civilian"] = { 372, 186, 179, -89.5 },
		["Commander"] = { 855, 124, 271, -135.5 }, ["Corporal"] = { 1837, 124, 195, -97.5 },
		["Field Marshal"] = { 0, 124, 293, -146.5 }, ["First Sergeant"] = { 1621, 62, 297, -148.5 },
		["General"] = { 553, 186, 179, -89.5 }, ["Grand Marshal"] = { 662, 62, 325, -162.5 },
		["Grunt"] = { 1062, 186, 147, -73.5 }, ["High Warlord"] = { 1310, 62, 309, -154.5 },
		["Knight"] = { 901, 186, 159, -79.5 }, ["Knight-Captain"] = { 0, 62, 333, -166.5 },
		["Knight-Champion"] = { 780, 0, 367, -183.5 }, ["Knight-Lieutenant"] = { 1149, 0, 359, -179.5 },
		["Legionnaire"] = { 1128, 124, 255, -127.5 }, ["Lieutenant Commander"] = { 0, 0, 399, -199.5 },
		["Lieutenant General"] = { 401, 0, 377, -188.5 }, ["Marshal"] = { 187, 186, 183, -91.5 },
		["Master Sergeant"] = { 1510, 0, 335, -167.5 }, ["Private"] = { 734, 186, 165, -82.5 },
		["Scout"] = { 1211, 186, 133, -66.5 }, ["Senior Sergeant"] = { 335, 62, 325, -162.5 },
		["Sergeant"] = { 1847, 0, 197, -98.5 }, ["Sergeant Major"] = { 989, 62, 319, -159.5 },
		["Stone Guard"] = { 295, 124, 281, -140.5 }, ["Warlord"] = { 0, 186, 185, -92.5 },
	} }

-- (PVPRankFrame.lua / .xml) the rank faction; the dial in the game's units and its pieces
local FACTION = 2800
local DIAL = 154
local RING = "UI-Character-Info-Honor-Bar-BG"   -- (the code asks for "...-Honor-Bar", which this client has not got)
local SWIPE = "Interface\\PVPFrame\\pvpqueue-sidebar-honorbar-fill"   -- look-ok: the game's own dial fill
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"       -- look-ok: the game's round mask on the badge
-- the gaps of the game's side pane (its rows 2 apart, its spacers), in the book's units
local GAP_TEXT, GAP_ROW, GAP_CAP, GAP_HEAD, GAP_REWARD, GAP_VENDOR = 8, 2, 6, 10, 6, 8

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

local function MF()
	return rawget(_G, "C_MajorFactions") or {}
end

-- the game's colour codes in a text turned to ink for the parchment; its highlighted numbers (white on the game's
-- dark pane) in the darker title ink, as the sketch the user approved (the book's own: BookTree.lua)
local Ink = Tree.Ink

-- a text with its colour codes taken out (a heading on a plate: the plate's own colour)
local function Bare(s)
	return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""))
end

local function Say(fmt, ...)
	local ok, s = pcall(format, fmt, ...)
	return ok and s or ""
end

local function Faction()
	return Safe.Text(Call(UnitFactionGroup, "player"))
end

local function Horde()
	return Faction() == "Horde"
end

--------------------------------------------------------------------------------
-- the game's reads and rules
--------------------------------------------------------------------------------

-- (the game's GetPVPRankText) rank 0 "Civilian"; else the rank's title by faction and sex
function Page.RankText(rank)
	if not rank or rank <= 0 then
		return G("PVP_RANK_0_NAME", "Civilian")
	end
	local enum = rawget(_G, "Enum") and Enum.PvPRanks
	local first = enum and Num(enum.Rank_1) or 5
	local key = "PVP_RANK_" .. (first + rank - 1) .. "_" .. (Faction() == "Alliance" and 1 or 0)
	local text = Call(rawget(_G, "GetText"), key, Call(UnitSex, "player"))
	return Safe.Text(text) or G(key, "")
end

-- the rank faction's progress, its numbers plain (one table, filled again); nil: no data, or a number read secret
local info = {}
function Page.Info()
	local t = Call(MF().GetMajorFactionProgressionInfo, FACTION)
	if type(t) ~= "table" then
		return nil
	end
	local rank, points = Num(t.renownLevel), Num(t.renownReputationEarned)
	local threshold, top = Num(t.renownLevelThreshold), Num(t.maxLevel)
	if not (rank and points and threshold and top) then
		return nil
	end
	info.rank, info.points, info.threshold, info.top = rank, points, threshold, top
	info.week = Num(t.currentWeekProgressiveMaxLevel) or 0
	info.lastWeek = Num(t.previousWeekProgressiveMaxLevel) or 0
	return info
end

-- the rank points it takes from nothing to a rank
local function Total(level)
	return Num(Call(MF().GetTotalReputationForRenownLevel, FACTION, level)) or 0
end

-- (the game's AddNextRewardRows) the first rank above yours, up to the season's last, that has rewards
function Page.NextRewards(rank, top)
	for r = rank + 1, top do
		local list = Call(MF().GetRenownRewardsForLevel, FACTION, r)
		if type(list) == "table" and #list > 0 then
			return r, list
		end
	end
	return nil
end

-- (the game's durationFormatter: no abbreviation, two units; whole days over a day, else down to seconds) made on the
-- first ask from the game's own SecondsFormatterMixin
local formatter
local function MakeFormatter()
	local SF, SFC = rawget(_G, "SecondsFormatter"), rawget(_G, "SecondsFormatterConstants")
	local f = CreateFromMixins(rawget(_G, "SecondsFormatterMixin"))
	f:Init(SFC.ZeroApproximationThreshold, SF.Abbreviation.None, SFC.DontRoundUpLastUnit, SFC.DontConvertToLower)
	f:SetDesiredUnitCount(2)
	formatter = f
end

function Page.Duration(seconds)
	if formatter == nil then
		formatter = false
		pcall(MakeFormatter)
	end
	if formatter then
		local day = Num(rawget(_G, "SECONDS_PER_DAY")) or 86400
		local interval = rawget(_G, "SecondsFormatter").Interval
		pcall(formatter.SetMinInterval, formatter, seconds > day and interval.Days or interval.Seconds)
		local ok, s = pcall(formatter.Format, formatter, seconds)
		if ok and type(s) == "string" then
			return s
		end
	end
	local f = rawget(_G, "SecondsToTime")
	return Safe.Text(Call(f, seconds)) or tostring(floor(seconds))
end

--------------------------------------------------------------------------------
-- the parts (made on the page's first show)
--------------------------------------------------------------------------------

local P = {}
Page.parts = P
local rewards = {}   -- the reward rows, made as many as a rank has had, kept

local function Wrapped(holder, font)
	local fs = Book.Text(holder, font or "GameFontHighlight", "ink")
	fs:SetWidth(U(TEXT_W))
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(true)
	if fs.SetSpacing then
		fs:SetSpacing(U(4))
	end
	return fs
end

local function Centred(fs, x, y)
	fs:SetPoint("CENTER", Book.frame, "TOPLEFT", U(x), -U(y))
	fs:SetJustifyH("CENTER")
end

-- the game's dial (PVPRankFrame.xml's RankProgressBarDisplay and its badge), in the game's units
local function BuildDial(holder)
	local dial = CreateFrame("Cooldown", nil, holder)
	dial:SetSize(DIAL, DIAL)
	dial:SetPoint("CENTER", Book.frame, "TOPLEFT", U(LCX), -U(DIAL_Y))
	dial:SetReverse(true)
	pcall(dial.SetRotation, dial, math.rad(180))
	dial:SetHideCountdownNumbers(true)
	dial:SetSwipeTexture(SWIPE)   -- (its swipe then drawn in the fill's own colours, the game's)
	dial:Pause()
	local glow = dial:CreateTexture(nil, "BACKGROUND", nil, 0)
	glow:SetAtlas("UI-Character-Info-Honor-Bar-BG-Glow")
	glow:SetSize(275, 295)
	glow:SetPoint("CENTER")
	local cloth = dial:CreateTexture(nil, "BACKGROUND", nil, 1)
	cloth:SetPoint("CENTER")
	cloth:SetAtlas(Horde() and "UI-Character-Info-Honor-Bar-BG-Horde" or "UI-Character-Info-Honor-Bar-BG-Alliance", true)
	local ring = dial:CreateTexture(nil, "BORDER")
	ring:SetAtlas(RING)
	ring:SetSize(235, 209)
	ring:SetPoint("CENTER", 0, -1)
	local badge = dial:CreateTexture(nil, "ARTWORK")
	badge:SetPoint("CENTER")
	-- the rank number in its gold ring on a dark disc at the dial's foot (the game's PVPHonorRewardTemplate)
	local foot = CreateFrame("Frame", nil, dial)
	foot:SetSize(36, 36)
	foot:SetPoint("BOTTOM", dial, "BOTTOM", 0, -1)
	local disc = foot:CreateTexture(nil, "BACKGROUND", nil, -1)
	disc:SetSize(36, 36)
	disc:SetPoint("CENTER")
	W.Paint(disc, "mainWindow")
	local mask = foot:CreateMaskTexture()
	mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetSize(36, 36)
	mask:SetPoint("CENTER")
	disc:AddMaskTexture(mask)
	local rim = foot:CreateTexture(nil, "BORDER")
	rim:SetAtlas("UI-Character-Info-Honor-RewardRing")
	rim:SetSize(48, 48)
	rim:SetPoint("CENTER")
	local level = W.Text(foot, "GameFontNormalLarge")
	Book.Light(level, "lit")
	level:SetPoint("CENTER")
	level:SetJustifyH("CENTER")
	P.dial, P.cloth, P.ring, P.badge, P.level = dial, cloth, ring, badge, level
end

-- (the game's UpdateFactionBadge) the faction's crest at rank 0, else the rank's insignia, at its own size
local function Badge(rank)
	if not rank or rank == 0 then
		P.badge:SetAtlas(Horde() and "UI-Character-Info-Honor-Icon-Horde" or "UI-Character-Info-Honor-Icon-Alliance", true)
	else
		P.badge:SetAtlas(format("UI-Character-Info-Honor-Icon-%d", rank), true)
	end
end

local function BuildLeft(holder)
	P.timer = Book.Text(holder, "GameFontNormal", "ink")
	P.timer:SetPoint("RIGHT", Book.frame, "TOPLEFT", U(TIMER_X), -U(TIMER_Y))
	P.timer:SetJustifyH("RIGHT")
	P.season = Book.Text(holder, "GameFontNormalMed2", "ink")
	Centred(P.season, LCX, SEASON_Y)
	P.rank = Book.Text(holder, "GameFontHighlightLarge", "plate")
	Book.Rect(P.rank, RANK[1], RANK[2], RANK[3], RANK[4])
	P.rank:SetJustifyH("CENTER")
	P.rank:SetJustifyV("MIDDLE")
	P.rank:SetWordWrap(false)
	BuildDial(holder)
	Badge(0)   -- (the game's dial before any data: the crest, no fill, no number)
	P.points = Book.Text(holder, "GameFontNormal", "ink")
	Centred(P.points, LCX, POINTS_Y)
end

local function BuildRight(holder)
	P.title = Book.Text(holder, "Fancy20Font", "engraved")
	Book.Rect(P.title, NAME[1], NAME[2], NAME[3], NAME[4])
	P.title:SetJustifyH("CENTER")
	P.title:SetJustifyV("MIDDLE")
	P.title:SetWordWrap(false)
	P.carving = Book.Carving(holder, CARVED, P.title)
	P.carved = P.carving.art
	P.sub = Book.Text(holder, "GameFontHighlight", "ink")
	Centred(P.sub, (NAME[1] + NAME[3]) / 2, SUB_Y)
	P.desc = Wrapped(holder)
	P.desc:SetPoint("TOPLEFT", Book.frame, "TOPLEFT", U(TEXT_X), -U(TEXT_Y))
	P.progress = Wrapped(holder)
	P.cap = Wrapped(holder)
	-- "Next Rewards at Rank N" on the fold list's group plate
	local head = CreateFrame("Frame", nil, holder)
	local plateH = 34
	head:SetSize(U(TEXT_W), U(plateH))
	local l, r = Tree.Atlas(head, "group", "ARTWORK"), Tree.Atlas(head, "group", "ARTWORK")
	Tree.Ends(l, r, "group", -PLATE_OUT, 0, TEXT_W + 2 * PLATE_OUT, head)
	head.text = Book.Text(head, "GameFontNormal", "plate")
	head.text:SetPoint("CENTER")
	head.text:SetJustifyH("CENTER")
	P.head = head
	P.vendor = Wrapped(holder)
	P.empty = Wrapped(holder)
	P.empty:SetJustifyH("CENTER")
	Centred(P.empty, (NAME[1] + NAME[3]) / 2, EMPTY_Y)
	P.right = { P.title, P.carved, P.sub, P.desc, P.progress, P.cap, P.head, P.vendor }
end

-- a reward's row: its icon in the book's slot frame, its name beside it (made the first time a rank has that many)
local function Reward(i)
	local row = rewards[i]
	if row then
		return row
	end
	local F = Book.Flyout
	local k = ICON / U(F.WELL[4] - F.WELL[2])   -- (the piece's px to the book's px: its well ICON units high)
	local w, h = F.SLOT_W * k, F.SLOT_H * k
	row = CreateFrame("Frame", nil, Page.frame)
	row:SetSize(U(TEXT_W), U(h))
	row.slot = row:CreateTexture(nil, "ARTWORK")
	F.Slot(row.slot)
	Book.Rect(row.slot, 0, 0, w, h, row)
	row.icon = row:CreateTexture(nil, "ARTWORK", nil, 1)
	local side = (F.WELL[4] - F.WELL[2]) * k
	local x0 = (F.WELL[1] + F.WELL[3]) / 2 * k - side / 2
	Book.Rect(row.icon, x0, F.WELL[2] * k, x0 + side, F.WELL[2] * k + side, row)
	row.text = Book.Text(row, "GameFontNormal", "ink")
	row.text:SetJustifyH("LEFT")
	row.text:SetWordWrap(true)
	row.textX = U(w + NAME_GAP)
	rewards[i] = row
	return row
end

--------------------------------------------------------------------------------
-- the page filled (the game's Update, its side pane's Refresh)
--------------------------------------------------------------------------------

-- (the game's UpdateSeasonCountdownTimer) hidden at 0: the season's end not known
local function Timer()
	local seasons = rawget(_G, "C_SeasonInfo")
	local left = Num(Call(seasons and seasons.GetTimeUntilCurrentPVPSeasonEnd)) or 0
	if left > 0 then
		P.timer:SetText(Ink(Say(G("SEASON_ENDS_IN_TIME", "Season ends in: %s"), Page.Duration(left))))
	end
	P.timer:SetShown(left > 0)
end

local function Season()
	return Num(Call(rawget(_G, "GetCurrentArenaSeason"))) or 0
end

local function FillLeft(d)
	local s = Say(G("EXPANSION_SEASON_NAME", "%s Season %d"), "", Page.season)
	P.season:SetText((s:gsub("^%s+", "")))
	P.season:SetShown(Page.season > 0)
	if d.rank == 0 then
		P.rank:SetText(G("PVP_RANK_0_NAME", "Civilian"))
	else
		P.rank:SetText(Say(G("PVP_RANK_NUMBER_AND_TITLE", "Rank %d - %s"), d.rank, Page.RankText(d.rank)))
	end
	Book.Fit(P.rank, U(RANK[3] - RANK[1] - 24))
	Badge(d.rank)
	-- (the fill: the rank points of the next rank's threshold, full when it has none)
	local pct = 1
	if d.threshold > 0 then
		pct = d.points / d.threshold
	end
	local set = rawget(_G, "CooldownFrame_SetDisplayAsPercentage")
	if not (set and pcall(set, P.dial, pct)) then
		P.dial:Pause()
		P.dial:SetCooldown(GetTime() - 100 * max(0, min(1, pct)), 100)
	end
	P.dial.pct = pct
	P.level:SetText(d.rank)
	P.points:SetText(Ink(Say(G("PVP_RANK_CURRENT_PROGRESS", "Rank Points: %d / %d"), d.points, d.threshold)))
end

local order, used = {}, 0   -- (the rows shown, in order: their pairs made once and filled again)

-- the right page's rows one under another (only those shown), the game's gaps between them
local function Lay()
	local above
	for i = 1, used do
		local part, gap = order[i][1], order[i][2]
		part:ClearAllPoints()
		if above then
			part:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap)
		else
			part:SetPoint("TOPLEFT", Book.frame, "TOPLEFT", U(TEXT_X), -U(TEXT_Y))
		end
		above = part
	end
end

local function Put(part, gap)
	used = used + 1
	local item = order[used] or {}
	order[used] = item
	item[1], item[2] = part, gap
	part:Show()
end

local function FillRight(d)
	P.empty:Hide()
	local title = Page.RankText(d.rank)
	P.title:SetText(title)
	Book.Fit(P.title, U(NAME[3] - NAME[1] - 12))
	Book.Carve(P.carving, title, NAME_X)
	P.sub:SetText(d.rank > 0 and Say(G("PVP_RANK_NUMBER", "Rank %d"), d.rank) or "")
	P.sub:SetShown(d.rank > 0)
	used = 0
	local all = Total(d.top)
	P.desc:SetText(Ink(Say(G("PVP_RANK_SEASON_RANKUP_DESCRIPTION",
		"Each week, the Rank Points cap is increased, up to a maximum of %d for Rank %d."), all, d.top)))
	Put(P.desc, 0)
	local mine, week = Total(d.rank) + d.points, Total(d.week)
	local increase = week - Total(d.lastWeek)
	P.progress:Hide()
	if mine > 0 and week == 0 then
		P.progress:SetText(Ink(Say(G("PVP_RANK_SEASON_PROGRESS_NO_MAX", "Total Rank Progress: %d"), mine)))
		Put(P.progress, GAP_TEXT)
	elseif mine > 0 and week > 0 then
		P.progress:SetText(Ink(Say(G("PVP_RANK_SEASON_PROGRESS", "Total Rank Progress: %d / %d"), mine, week)))
		Put(P.progress, GAP_TEXT)
	end
	P.cap:Hide()
	if increase > 0 then
		P.cap:SetText(Ink(Say(G("PVP_RANK_WEEKLY_CAP_INCREASE", "Cap increase this week: %d"), increase)))
		Put(P.cap, used > 1 and GAP_CAP or GAP_TEXT)
	end
	P.head:Hide()
	P.vendor:Hide()
	local n = 0
	local at, list = Page.NextRewards(d.rank, d.top)
	if at then
		P.head.text:SetText(Bare(Say(G("PVP_RANK_NEXT_REWARD", "Next Rewards at Rank %d"), at)))
		Put(P.head, GAP_HEAD)
		for _, reward in ipairs(list) do
			local text = type(reward) == "table" and Safe.Text(reward.description)
			if text then
				n = n + 1
				local row = Reward(n)
				local icon = reward.icon
				row.slot:SetShown(icon ~= nil)
				row.icon:SetShown(icon ~= nil)
				if icon ~= nil then
					if MelloUI.Icons and MelloUI.Icons.Set then
						MelloUI.Icons.Set(row.icon, icon, ICON)
					else
						row.icon:SetTexture(icon)
					end
				end
				row.text:ClearAllPoints()
				row.text:SetPoint("LEFT", row, "LEFT", icon ~= nil and row.textX or 0, 0)
				row.text:SetWidth(U(TEXT_W) - (icon ~= nil and row.textX or 0))
				row.text:SetText(Ink(text))
				Put(row, n == 1 and GAP_ROW or GAP_REWARD)
			end
		end
		P.vendor:SetText(Ink(Horde() and G("PVP_RANK_REWARDS_VENDOR_HORDE",
			"Rewards may be purchased at the Hall of Legends in Orgrimmar.")
			or G("PVP_RANK_REWARDS_VENDOR_ALLIANCE", "Rewards may be purchased at the Champion's Hall in Stormwind.")))
		Put(P.vendor, GAP_VENDOR)
	end
	for i = n + 1, #rewards do
		rewards[i]:Hide()
	end
	Lay()
end

-- (the game's SetEmpty) only its line; the left page as it was
local function Empty()
	for _, part in ipairs(P.right) do
		part:Hide()
	end
	for _, row in ipairs(rewards) do
		row:Hide()
	end
	P.empty:SetText(Ink(G("PVP_RANK_DETAIL_UNAVAILABLE", "PvP Ranks are currently unavailable.")))
	P.empty:Show()
end

function Page.Update()
	Timer()
	Page.season = Season()   -- (the game's: its ticker redoes the page when the season turns)
	local d = Page.Info()
	if not d then
		Empty()
		return
	end
	FillLeft(d)
	FillRight(d)
end

--------------------------------------------------------------------------------
-- the page's life
--------------------------------------------------------------------------------

function Page.Build(holder)
	BuildLeft(holder)
	BuildRight(holder)
end

Page.EVENTS = { "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "UNIT_NAME_UPDATE", "PLAYER_PVP_RANK_CHANGED" }

function Page.Wants(event, unit)
	if event == "UNIT_NAME_UPDATE" or event == "PLAYER_PVP_RANK_CHANGED" then
		if event == "UNIT_NAME_UPDATE" and unit and unit ~= "player" then
			return nil
		end
		return "name"
	end
	return "rank"
end

function Page.Refresh(what)
	if what == "all" or what.rank then
		Page.Update()
	end
	if what == "all" or what.name then
		Book.UpdateName()
	end
end

-- (the game's ticker, every second while the tab shows: the season's end, and the whole page when the season turns)
local ticker
local function Tick()
	Timer()
	if Page.season ~= Season() then
		Page.Update()
	end
end
Page.Tick = Tick   -- (the tests)

function Page.OnShow()
	Page.Refresh("all")
	if not ticker and C_Timer and C_Timer.NewTicker then
		ticker = C_Timer.NewTicker(1, Tick)
	end
end

function Page.OnHide()
	if ticker then
		ticker:Cancel()
		ticker = nil
	end
end
