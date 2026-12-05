--------------------------------------------------------------------------------
-- MelloUI Book - the Reputation page
--
-- (2.1.116; docs/plans/book-reputation.md, its parity list docs/plans/book-character-parity.md section C) The user,
-- 2026-12-04: "lets start on the Reputation tab next, never forget that the Original Reputation tab must not lose any
-- functionality". The game's Reputation window (Camelot ReputationFrame.lua / .xml) on the book's Reputation spread
-- (layout A, the user's pick: the list on the left page, the picked faction on the right): one painted background
-- (reputation.tga: the Character spread's frame with this page's two pages and its lit ribbon), live text, the game's
-- icons and ChatGPT's pieces (reputation_states.tga: the list's plates, fold buttons, bars and their fill, the at-war
-- band, the checkbox's greyed face and its tick; the book's own gold band, knob and lit plate: states.tga).
--
--   The list (the book's fold list, BookTree.lua, shared with the Skills page; this page's own parts on its rows):
--     every row of C_Reputation in the game's order -- a group (its plate and fold button: a click folds it),
--     a sub-group (its own fold button; with a standing of its own: its bar, and a click picks it), a faction (its
--     name and bar). The bar as the game's by kind (standard, friendship, renown) in the game's colours, its standing
--     on it ("current / max" under the pointer), the bonus star, the paragon bag, the account-wide mark (picked or
--     under the pointer); the picked row on the book's gold band, an at-war row on the red band; the scroll kept as
--     the list changes.
--   No sort: the game builds a dropdown for C_Reputation's sort type and hides it on this client (ShouldShowFilters);
--     the book's three sort plates went with it (the user, 2026-12-04: "Yes, remove them"), the list panel reaching
--     up into their place.
--   The details: the picked faction's name (carved in the parchment, else engraved), standing, bar ("current / max"), description, the account-wide line; At
--     War, Move to Inactive and Show as Experience Bar as the game's checkboxes (their rules, calls, sounds and
--     tooltips). The game's StatusTrackingBarManager:UpdateBarsShown() after the last is a Blizzard layout call the
--     book never makes (CLAUDE.md rule 1): the bars follow UPDATE_FACTION.
--   Its life: built on its first show; heard only while it shows, one refresh a frame for a burst of events; the
--     first faction picked as it shows when none is, the pick cleared as it hides (the game's detail pane's hide).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Reputation)")
local Safe = MelloUI.Safe
local Num = Safe.Number
local Book = MelloUI.Book
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "reputation", art = "reputation" }
Book.Pages = Book.Pages or {}
Book.Pages.reputation = Page

local max, min = math.max, math.min

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background: reputation.tga, measured
-- 2026-12-04 when it was made; docs/plans/book-reputation.md); the list's places and pieces are the book's fold
-- list's (BookTree.lua)
--------------------------------------------------------------------------------

local Tree = Book.Tree
local Atlas, RGB = Tree.Atlas, Tree.RGB
local BAR_X, ROW_W = Tree.BAR_X, Tree.ROW_W
-- the picked faction: its name's room (carved, else engraved live), the standing under it, the wide bar's well (the
-- level plate pasted into the painting), the description's room (the three painted checkboxes: Tree.Check)
local NAME = { 795, 241, 1224, 283 }
local STANDING = { 846, 305, 1177, 341 }
local BIG = { 812, 371, 1206, 400 }
local DESC_X, DESC_Y, DESC_W, DESC_LINES = 792, 465, 440, 8
-- the picked faction's name carved in the parchment where the game's dark plate was (plates_paint_out.py painted it
-- out; the user, 2026-12-05: "In the Reputation and Skills tab in the Charater pane, i also want these to be
-- engraved"): ChatGPT's carvings the Spellbook's way, one cell each in reputation_names.tga
-- (book_spec_titles/cut_plates.py, Book.Carving); a name without one (another language, a faction Forever adds)
-- engraved live in NAME
local NAME_X = 1009.5   -- (the old plate's middle: the Spellbook names' notch)
local CARVED = { file = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\reputation_names.tga", w = 2048, h = 1024,
	y = 237, cellH = 62, cells = {
		["Argent Dawn"] = { 309, 384, 295, -147.5 }, ["Azeroth Commerce Authority"] = { 0, 0, 407, -203.5 },
		["Barkskin Burrow"] = { 1081, 256, 345, -172.5 }, ["Bloodsail Buccaneers"] = { 397, 64, 387, -193.5 },
		["Bolder'ok Clan"] = { 1657, 320, 309, -154.5 }, ["Booty Bay"] = { 691, 512, 225, -112.5 },
		["Brood of Nozdormu"] = { 0, 192, 373, -186.5 }, ["Brotherhood of the Horse"] = { 1608, 0, 395, -197.5 },
		["Caer Darrow"] = { 1773, 256, 271, -135.5 }, ["Cenarion Circle"] = { 1332, 320, 323, -161.5 },
		["Cenarion Scouts"] = { 337, 320, 333, -166.5 }, ["Darkmoon Faire"] = { 672, 320, 331, -165.5 },
		["Darkspear Raiders"] = { 724, 256, 355, -177.5 }, ["Darkspear Trolls"] = { 0, 320, 335, -167.5 },
		["Darnassus"] = { 233, 512, 227, -113.5 }, ["Durotar Supply and Logistics"] = { 409, 0, 399, -199.5 },
		["Earthen Ring"] = { 1489, 384, 277, -138.5 }, ["Emerald Wardens"] = { 1428, 256, 343, -171.5 },
		["Everlook"] = { 1342, 512, 193, -96.5 }, ["Frostwolf Clan"] = { 606, 384, 295, -147.5 },
		["Gadgetzan"] = { 1594, 448, 231, -115.5 }, ["Gelkis Clan Centaur"] = { 750, 192, 369, -184.5 },
		["Gnomeregan Exiles"] = { 1121, 192, 369, -184.5 }, ["Guardians of Hyjal"] = { 1492, 192, 369, -184.5 },
		["High Order"] = { 1335, 448, 257, -128.5 }, ["Hydraxian Waterlords"] = { 1562, 64, 383, -191.5 },
		["Ironforge"] = { 1827, 448, 217, -108.5 }, ["Kirin Tor"] = { 918, 512, 215, -107.5 },
		["Magram Clan Centaur"] = { 786, 64, 387, -193.5 }, ["Moro'gai"] = { 1135, 512, 205, -102.5 },
		["Nightclaw Druids"] = { 365, 256, 357, -178.5 }, ["Orgrimmar"] = { 538, 448, 265, -132.5 },
		["Powderfuse"] = { 0, 448, 267, -133.5 }, ["Ratchet"] = { 1863, 192, 183, -91.5 },
		["Ravasaur Trainers"] = { 0, 128, 381, -190.5 }, ["Ravenholdt"] = { 1768, 384, 269, -134.5 },
		["Shatterspear Trolls"] = { 383, 128, 381, -190.5 }, ["Shen'dralar"] = { 805, 448, 263, -131.5 },
		["Silverwing Sentinels"] = { 810, 0, 397, -198.5 }, ["Stormpike Guard"] = { 1528, 128, 375, -187.5 },
		["Stormwind"] = { 1070, 448, 263, -131.5 }, ["Syndicate"] = { 0, 512, 231, -115.5 },
		["The Defilers"] = { 269, 448, 267, -133.5 }, ["The League of Arathor"] = { 766, 128, 379, -189.5 },
		["The Watchers"] = { 1200, 384, 287, -143.5 }, ["Theramore Expeditionary Force"] = { 0, 64, 395, -197.5 },
		["Thorium Brotherhood"] = { 1175, 64, 385, -192.5 }, ["Thunder Bluff"] = { 0, 384, 307, -153.5 },
		["Timbermaw Hold"] = { 0, 256, 363, -181.5 }, ["Undercity"] = { 462, 512, 227, -113.5 },
		["Warsong Outriders"] = { 375, 192, 373, -186.5 }, ["Wildhammer Clan"] = { 1147, 128, 379, -189.5 },
		["Windshapers"] = { 903, 384, 295, -147.5 }, ["Wintersaber Trainers"] = { 1209, 0, 397, -198.5 },
		["Zandalar Tribe"] = { 1005, 320, 325, -162.5 },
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
	local ok, a, b, c, d, e = pcall(fn, ...)
	if ok then
		return a, b, c, d, e
	end
	return nil
end

local function Rep()
	return rawget(_G, "C_Reputation") or {}
end

--------------------------------------------------------------------------------
-- the data: the game's own reads and its rules (ReputationFrame.lua: GetReputationTypeFromElementData, the three
-- InitializeBarFor* and the entries' highlight)
--------------------------------------------------------------------------------

local data = {}            -- the rows: { index, id, name, kind, depth, collapsed, withRep, bar, bonus, account, war,
                           -- and the fold list's pick, folds, inkEnd }
local needsPick = false    -- the first faction to be picked as the page shows (the game's needsInitialSelection)

local function Read(index)
	local fd = Call(Rep().GetFactionDataByIndex, index)
	return type(fd) == "table" and fd or nil
end

-- the game's bar for a faction or a sub-group with a standing: how full, its standing, its "current / max" (none
-- when full), its colour
local function BarOf(fd)
	local id = Num(fd.factionID) or 0
	local fr = Call(rawget(_G, "C_GossipInfo") and C_GossipInfo.GetFriendshipReputation, id)
	local cur, top, full, word, colour
	if type(fr) == "table" and (Num(fr.friendshipFactionID) or 0) > 0 then
		full = fr.nextThreshold == nil
		cur = (Num(fr.standing) or 0) - (Num(fr.reactionThreshold) or 0)
		top = (Num(fr.nextThreshold) or 0) - (Num(fr.reactionThreshold) or 0)
		word = Safe.Text(fr.reaction)
		colour = FACTION_BAR_COLORS and FACTION_BAR_COLORS[5]   -- (the game's: friendships always green)
	elseif Call(Rep().IsMajorFaction, id) == true then
		local mf = rawget(_G, "C_MajorFactions") or {}
		local md = Call(mf.GetMajorFactionData, id)
		full = Call(mf.HasMaximumRenown, id) == true
		md = type(md) == "table" and md or {}
		cur, top = Num(md.renownReputationEarned) or 0, Num(md.renownLevelThreshold) or 0
		local label = rawget(_G, "RENOWN_LEVEL_LABEL")
		word = type(label) == "string" and label:format(Num(md.renownLevel) or 0) or nil
		colour = rawget(_G, "BLUE_FONT_COLOR")
	else
		local reaction = Num(fd.reaction) or 4
		full = reaction == (rawget(_G, "MAX_REPUTATION_REACTION") or 8)
		cur = (Num(fd.currentStanding) or 0) - (Num(fd.currentReactionThreshold) or 0)
		top = (Num(fd.nextReactionThreshold) or 0) - (Num(fd.currentReactionThreshold) or 0)
		word = Call(rawget(_G, "GetText"), "FACTION_STANDING_LABEL" .. reaction, Call(UnitSex, "player"))
		colour = FACTION_BAR_COLORS and FACTION_BAR_COLORS[reaction]
	end
	local frac = full and 1 or (top ~= 0 and cur / top or 0)
	local progress
	if not full then
		local fmt = rawget(_G, "REPUTATION_PROGRESS_FORMAT") or "%s / %s"
		progress = fmt:format(BreakUpLargeNumbers(cur), BreakUpLargeNumbers(top))
	end
	word = word or ""
	-- (on a row: its standing, "current / max" under the pointer -- the fold list's text and hoverText)
	return { frac = max(0, min(1, frac)), word = word, progress = progress, colour = colour, text = word,
		hoverText = progress }
end

-- what a row of the game's list is: a group (isHeader, not isChild), a sub-group (isHeader and isChild), a faction
-- under a sub-group (isChild) or under a group
local function RowOf(index, fd)
	local d = { index = index, id = Num(fd.factionID) or 0, name = Safe.Text(fd.name) or "",
		collapsed = fd.isCollapsed == true, war = fd.atWarWith == true }
	if fd.isHeader and not fd.isChild then
		d.kind, d.depth = "group", 1
	elseif fd.isHeader then
		d.kind, d.depth, d.withRep = "sub", 2, fd.isHeaderWithRep == true
	else
		d.kind, d.depth = "faction", fd.isChild and 3 or 2
	end
	-- (the fold list: a group's whole row folds it; a faction, or a sub-group with a standing, is picked by a click)
	d.folds = d.kind == "group"
	d.pick = d.kind == "faction" or d.withRep
	if d.pick then
		d.bar = BarOf(fd)
		d.bonus = fd.hasBonusRepGain == true
		d.account = Call(Rep().IsAccountWideReputation, d.id) == true
		d.inkEnd = d.account and BAR_X - 34 or nil
		if Call(Rep().IsFactionParagonForCurrentPlayer, d.id) == true then
			local _, _, _, pending, tooLow = Call(Rep().GetFactionParagonInfo, d.id)
			Call(Rep().RequestFactionParagonPreloadRewardData, d.id)
			d.paragon = { reward = pending == true and tooLow ~= true }
		end
	end
	return d
end

local function ReadAll()
	wipe(data)
	for index = 1, Num(Call(Rep().GetNumFactions)) or 0 do
		local fd = Read(index)
		if fd then
			data[#data + 1] = RowOf(index, fd)
		end
	end
end

-- a faction the details can show: an id, and not a group (the game's IsSelectableFaction)
local function Selectable(fd)
	return fd ~= nil and (Num(fd.factionID) or 0) > 0 and not (fd.isHeader and not fd.isChild)
end

local function Selected()
	return Num(Call(Rep().GetSelectedFaction)) or 0
end

local function Select(index)
	Call(Rep().SetSelectedFaction, index or 0)
end

-- (the game's SelectFirstFactionIfNoneSelected)
local function PickFirst()
	local sel = Selected()
	if sel > 0 and Selectable(Read(sel)) then
		return
	end
	for index = 1, Num(Call(Rep().GetNumFactions)) or 0 do
		if Selectable(Read(index)) then
			Select(index)
			return
		end
	end
end

-- (the game's ReselectFactionByID: the faction's place moves to or from the Inactive group)
local function Reselect(id)
	if id then
		for index = 1, Num(Call(Rep().GetNumFactions)) or 0 do
			local fd = Read(index)
			if fd and fd.factionID == id then
				Select(index)
				return
			end
		end
	end
	Select(0)
end

Page.Data = data   -- (the tests and the dumps)

--------------------------------------------------------------------------------
-- the rows: the book's fold list (BookTree.lua) with the Reputation page's own parts on them (the bonus star, the
-- paragon bag, the account-wide mark)
--------------------------------------------------------------------------------

local L
local INK_RED, INK_GREEN

local function Update()
	ReadAll()
	L.Draw()
end
Page.Update = Update

-- (the game's: no sound for a fold or a pick)
local function Fold(d)
	if d.collapsed then
		Call(Rep().ExpandFactionHeader, d.index)
	else
		Call(Rep().CollapseFactionHeader, d.index)
	end
	Update()
end

local function Icon_OnLeave()
	GameTooltip_Hide()
end

local function Star_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(G("BONUS_REPUTATION_TITLE", "Bonus Reputation"))
	Book.TipLine(G("BONUS_REPUTATION_TOOLTIP", "You earn more reputation with this faction."), "NORMAL_FONT_COLOR")
	GameTooltip:Show()
end

local function Account_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	Book.TipLine(G("REPUTATION_TOOLTIP_ACCOUNT_WIDE_LABEL", "Account-wide"), "NORMAL_FONT_COLOR")
	GameTooltip:Show()
	L.Enter(self.row)
end

local function Account_OnLeave(self)
	GameTooltip_Hide()
	L.Leave(self.row)
end

local function Hold(r, x0, y0, x1, y1)
	local f = CreateFrame("Frame", nil, r.content)
	Book.Rect(f, x0, y0, x1, y1, r.content)
	f:EnableMouse(true)
	f.row = r
	return f
end

-- the game's icons: the bonus star on the bar's left end, the paragon bag on its right, the account-wide mark before
-- it (each with the game's tooltip)
local function Extras(r)
	r.star = Hold(r, BAR_X - 4, 8, BAR_X + 12, 24)
	local star = r.star:CreateTexture(nil, "OVERLAY")
	star:SetAllPoints()
	star:SetTexture("Interface\\Common\\ReputationStar")
	star:SetTexCoord(0.5, 1, 0.5, 1)
	Perf.SetScript(r.star, "OnEnter", Star_OnEnter)
	Perf.SetScript(r.star, "OnLeave", Icon_OnLeave)
	-- (the game's bag lights under the pointer and lets the row have the click)
	r.bag = CreateFrame("Button", nil, r.content)
	Book.Rect(r.bag, ROW_W - 12, 4, ROW_W + 12, 28, r.content)
	pcall(r.bag.SetPropagateMouseClicks, r.bag, true)
	pcall(r.bag.SetPropagateMouseMotion, r.bag, true)
	local Pad = rawget(MelloUI, "Gamepad")
	if Pad and Pad.Skip then
		Pad.Skip(r.bag)   -- (no stop of the pad's: the row has its click)
	end
	local lit = r.bag:CreateTexture(nil, "HIGHLIGHT")
	lit:SetAtlas("ParagonReputation_Bag")
	lit:SetAllPoints()
	lit:SetBlendMode("ADD")
	r.bag.glow = r.bag:CreateTexture(nil, "BACKGROUND")
	r.bag.glow:SetAtlas("ParagonReputation_Glow")
	r.bag.glow:SetPoint("CENTER")
	r.bag.glow:SetSize(U(42), U(42))
	r.bag.icon = r.bag:CreateTexture(nil, "ARTWORK")
	r.bag.icon:SetAtlas("ParagonReputation_Bag")
	r.bag.icon:SetAllPoints()
	r.bag.check = r.bag:CreateTexture(nil, "OVERLAY")
	r.bag.check:SetAtlas("ParagonReputation_Checkmark")
	r.bag.check:SetPoint("CENTER")
	r.bag.check:SetSize(U(18), U(18))
	r.account = Hold(r, BAR_X - 30, 5, BAR_X - 8, 27)
	local mark = r.account:CreateTexture(nil, "OVERLAY")
	mark:SetAtlas("warbands-icon")
	mark:SetAllPoints()
	Perf.SetScript(r.account, "OnEnter", Account_OnEnter)
	Perf.SetScript(r.account, "OnLeave", Account_OnLeave)
end

local function DrawExtras(r, d, sel, over)
	r.star:SetShown(d.bonus == true)
	r.bag:SetShown(d.paragon ~= nil)
	if d.paragon then
		r.bag.glow:SetShown(d.paragon.reward)
		r.bag.check:SetShown(d.paragon.reward)
	end
	r.account:SetShown(d.account == true and (d.index == sel or over))
end

local DrawDetails

L = Tree.New({
	data = data,
	Selected = Selected,
	Pick = function(d)
		Select(d.index)
	end,
	Fold = Fold,
	Extras = Extras,
	DrawExtras = DrawExtras,
	OnDraw = function()
		DrawDetails()
	end,
})
Page.list = L   -- (the tests and the dumps)
Page.PadFirst = L.PadFirst   -- (the pad's first stop, BookPad: the picked row, else the top one)

--------------------------------------------------------------------------------
-- the picked faction (the game's ReputationDetailFrame): name, standing, bar, description, the account-wide line,
-- the three checkboxes
--------------------------------------------------------------------------------

local nameText, carving, standingText, bigFill, bigText, desc, accountLine
local boxes = {}

-- a box's click on the picked faction: the game's call, then the page again (nothing picked: nothing done)
local function OnPicked(fn)
	return function(on)
		local sel = Selected()
		local fd = sel > 0 and Read(sel)
		if not fd then
			return false
		end
		fn(sel, fd, on)
		Update()
	end
end

-- (the game's three: ReputationDetailAtWarCheckboxMixin, ReputationDetailInactiveCheckboxMixin,
-- ReputationDetailWatchFactionCheckboxMixin)
local BOXES = {
	{ "war", "AT_WAR", "At War", "REPUTATION_AT_WAR_DESCRIPTION", "Turn on to fight this faction.",
		function(sel)
			Call(Rep().ToggleFactionAtWar, sel)
		end },
	{ "inactive", "MOVE_TO_INACTIVE", "Move to Inactive", "REPUTATION_MOVE_TO_INACTIVE",
		"Moves this faction to the Inactive group at the bottom of the list.",
		function(sel, fd, on)
			Call(Rep().SetFactionActive, sel, not on)
			Reselect(fd.factionID)
		end },
	{ "watch", "SHOW_FACTION_ON_MAINSCREEN", "Show as Experience Bar", "REPUTATION_SHOW_AS_XP",
		"Shows this faction's reputation on your experience bar.",
		function(sel, _, on)
			Call(Rep().SetWatchedFactionByIndex, on and sel or 0)
		end },
}

local function BuildDetails(holder)
	nameText = Book.Text(holder, "Fancy20Font", "engraved")
	Book.Rect(nameText, NAME[1], NAME[2], NAME[3], NAME[4])
	nameText:SetJustifyH("CENTER")
	nameText:SetJustifyV("MIDDLE")
	nameText:SetWordWrap(false)
	carving = Book.Carving(holder, CARVED, nameText)
	standingText = Book.Text(holder, "GameFontNormal", "ink")
	Book.Rect(standingText, STANDING[1], STANDING[2], STANDING[3], STANDING[4])
	standingText:SetJustifyH("CENTER")
	standingText:SetJustifyV("MIDDLE")
	bigFill = Atlas(holder, "fill", "ARTWORK", 1)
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
	if desc.SetMaxLines then
		desc:SetMaxLines(DESC_LINES)
	end
	accountLine = Book.Text(holder, "GameFontHighlight", "ink")
	accountLine:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -U(12))
	accountLine:SetWidth(U(DESC_W))
	accountLine:SetJustifyH("LEFT")
	accountLine:SetText(G("REPUTATION_TOOLTIP_ACCOUNT_WIDE_LABEL", "Account-wide"))
	for i, spec in ipairs(BOXES) do
		boxes[spec[1]] = Tree.Check(holder, i, G(spec[2], spec[3]), G(spec[4], spec[5]), OnPicked(spec[6]))
	end
	Page.parts = { name = nameText, carved = carving.art, standing = standingText, bar = bigText, fill = bigFill, desc = desc,
		account = accountLine, boxes = boxes }   -- (the tests and the dumps)
end

local SetBox = Tree.SetCheck

function DrawDetails()
	local sel = Selected()
	local fd = sel > 0 and Read(sel) or nil
	if not (fd and (Num(fd.factionID) or 0) > 0) then
		-- (the game's empty state: the prompt; the painted boxes greyed, nothing to tick)
		nameText:SetText("")
		Book.Carve(carving, nil, NAME_X)
		standingText:SetText("")
		bigFill:Hide()
		bigText:SetText("")
		desc:SetText(G("REPUTATION_DETAIL_SELECT_PROMPT", "Pick a faction to see it here."))
		accountLine:Hide()
		for _, b in pairs(boxes) do
			SetBox(b, false, false)
		end
		return
	end
	local b = BarOf(fd)
	nameText:SetText(Safe.Text(fd.name) or "")
	Book.Fit(nameText, U(NAME[3] - NAME[1] - 12))
	Book.Carve(carving, Safe.Text(fd.name), NAME_X)
	standingText:SetText(b.word)
	Tree.Fill(bigFill, BIG[1], BIG[2], BIG[3], BIG[4], b.frac, b.colour)
	bigText:SetText(b.progress or "")   -- (the game's: no text on a full bar)
	desc:SetText(Safe.Text(fd.description) or "")
	accountLine:SetShown(Call(Rep().IsAccountWideReputation, fd.factionID) == true)
	accountLine:SetTextColor(INK_GREEN[1], INK_GREEN[2], INK_GREEN[3])
	local header = fd.isHeader == true
	SetBox(boxes.war, fd.canToggleAtWar == true and not header, fd.atWarWith == true, INK_RED)
	SetBox(boxes.inactive, fd.canSetInactive == true, Call(Rep().IsFactionActive, sel) == false)
	SetBox(boxes.watch, true, fd.isWatched == true)
end

--------------------------------------------------------------------------------
-- the page's life
--------------------------------------------------------------------------------

local function Colour(name)
	return RGB(rawget(_G, name))
end

function Page.Build(holder)
	INK_RED = { MelloUI.QuestInk.InkOf(Colour("RED_FONT_COLOR")) }
	INK_GREEN = { MelloUI.QuestInk.InkOf(Colour("GREEN_FONT_COLOR")) }
	L.Build(holder)
	BuildDetails(holder)
end

Page.EVENTS = { "UPDATE_FACTION", "QUEST_LOG_UPDATE", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "MAJOR_FACTION_UNLOCKED",
	"UNIT_NAME_UPDATE", "PLAYER_PVP_RANK_CHANGED" }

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
	Select(0)   -- (the game's detail pane clears the pick as it hides)
end
