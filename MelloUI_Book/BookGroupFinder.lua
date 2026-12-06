--------------------------------------------------------------------------------
-- MelloUI Book - the Group Finder window
--
-- (2.1.116; the parity list docs/plans/book-groupfinder-parity.md) The user, 2026-12-06: "A" (one ribbon per page
-- of the game's: Create Listing, Group Browser, Who List; the list on the left, the picked one on the right). The
-- book's Group Finder bookmark is its own window: one painted spread (groupfinder.tga: the Quest Log spread with the
-- Group Finder bookmark lit; Tools/make_book_groupfinder.py), live text and the book's own pieces (the Quest Log's
-- plates, the Reputation page's plates, folds and tick, the Spellbook's ribbons, slot rims, tray and cog, the Quest
-- List's chip, the Guild page's pieces through its Kit), the Oldschool look's role pictures, the game's class circles,
-- crown, newcomer and Discord marks.
--
-- What it reads: the game's own Group Finder (Blizzard_GroupFinder_VanillaStyle, Forever's "modern" style) reads
-- C_LFGList, C_LFGListRoles and C_FriendList, and so does this page; nothing at login, and nothing before the game has
-- loaded its Group Finder (its helpers -- the result order, the best display, the report -- are the game's own).
--
--   Create Listing: the left page you (the three role pictures with their ticks, a role your class can't do greyed; in
--     a group your assigned role with Role Check and Select Your Role; New Players Welcome; the categories), the right
--     page the picked category's activities (groups fold, the level range beside each, orange above you, faded below,
--     the warning mark where you are saved with bosses down), Playstyle, Voice chat, the description and Back / List
--     Self (Update and Delist once listed). The description is typed into the game's own box (its secure field, the
--     only place the client reads it from), lent to the book's field while Create Listing shows and given back as the
--     page shuts or the game's window opens. In a group and not its leader: what your group is listed for.
--   Group Browser: the filters (category, activities, Refresh, the cog's Show All Level Ranges) and the listings on the
--     left (yours on top with its Delist mark, then Players and Groups, each folds), the picked listing on the right as a
--     notice (who leads, the comment, the members and their roles, voice chat, bosses already down) with Send Message,
--     Group Invite and Report.
--   Who List: the search in the banner (from any ribbon: Enter searches and turns here), the Class / Race / Zone
--     filters and the sort plates over the people on the left, the picked person's page on the right (Whisper, Invite,
--     Target, Add Friend, Ignore, Copy Name, Report).
--   Doors: the Group Finder key (Create Listing), the Who key and /who (Who List), the micro button and the bookmark (the
--     ribbon shown last); the game's own code opening its window (the queue eye's View Group, a who answer, another
--     addon's call) out of a fight: the book in its place.
--   With a pad (BookPad.lua asks): every ribbon, plate, row, tick and button a stop; LB / RB the ribbons.
--
-- The calls the game holds back (List Self, Update, Delist, Refresh and every search, the who search, Select Your
-- Role, Copy Name, a report) run from the player's click or key press only, first in it. The listing's and the
-- results' names and comments are the game's protected strings: shown, never read or measured; in the chat lockdown
-- the reads are secret and the page keeps the game's order. The book writes none of the game's settings: Show All
-- Level Ranges and New Players Welcome are its own (the game's are CVars whose changes its own window answers).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Txt = Safe.Text
local Book = MelloUI.Book
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Group Finder)")
local W = MelloUI.Widgets
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "groupfinder", art = "groupfinder", window = "groupfinder", ownTitle = true }
Book.Pages = Book.Pages or {}
Book.Pages.groupfinder = Page

local floor, max, min = math.floor, math.max, math.min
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

-- fn(...) guarded: all its results (GetSavedInstanceInfo's fourteen), nil when it is missing or raised
local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	return Pass(pcall(fn, ...))
end

local function LFG(name, ...)
	return Call(API("C_LFGList", name), ...)
end

local function Friends(name, ...)
	return Call(API("C_FriendList", name), ...)
end

local function Global(name, ...)
	return Call(rawget(_G, name), ...)
end

-- a plain true (a secret, nil or false: false)
local function Yes(v)
	return Safe.Value(v) == true
end

local function EnumOf(group, key, fallback)
	local E = rawget(_G, "Enum")
	local t = E and E[group]
	local v = t and t[key]
	return type(v) == "number" and v or fallback
end

local VOICE = { none = EnumOf("LFGEntryVoiceMode", "None", 0), legacy = EnumOf("LFGEntryVoiceMode", "Legacy", 1),
	discord = EnumOf("LFGEntryVoiceMode", "Discord", 2), custom = EnumOf("LFGEntryVoiceMode", "Custom", 3) }
local DISPLAY = { comment = EnumOf("LFGListDisplayType", "Comment", 5), roleCount = EnumOf("LFGListDisplayType", "RoleCount", 0),
	playerCount = EnumOf("LFGListDisplayType", "PlayerCount", 4), roleEnum = EnumOf("LFGListDisplayType", "RoleEnumerate", 1),
	classEnum = EnumOf("LFGListDisplayType", "ClassEnumerate", 2), hideAll = EnumOf("LFGListDisplayType", "HideAll", 3) }
local MAX_ACTIVITIES = 16   -- (Constants.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY, read when there)
local MAX_WHOS = 50         -- (MAX_WHOS_FROM_SERVER)

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background; the sketch's places,
-- gf_sketch.py layout A, a1 .. a3)
--------------------------------------------------------------------------------

local L = {
	FLY = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\flyout.tga", FLY_W = 512,
	REP = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\reputation_states.tga", REP_W = 512, REP_H = 256,
	CIRCLES = "Interface\\TargetingFrame\\UI-Classes-Circles",
	CROWN = "Interface\\GroupFrame\\UI-Group-LeaderIcon",
	WARN = "Interface\\EncounterJournal\\UI-EJ-WarningTextIcon",
	REFRESH = "Interface\\Buttons\\UI-RefreshButton",
	ITALIC = "Interface\\AddOns\\MelloUI\\Media\\Fonts\\Alegreya\\Alegreya-Italic.ttf",
	NO_SIGN = { 0, 180, 76, 248 },                              -- the book's red "no" sign in flyout.tga
	PLATE = { 0, 0, 510, 34 }, PLATE_CAP = 30,                  -- the Reputation page's group plate (a category's)
	TITLE = { 560, 150, 910, 206 }, SEARCH = { 920, 157, 1250, 201 },
	NAME_L = { 200, 266, 564, 308 }, NAME_R = { 826, 266, 1190, 308 },
	SUB_L = { 140, 311, 624, 333 }, SUB_R = { 784, 347, 1236, 369 },
	LX = 140, LX1 = 610, RX = 784, RX1 = 1236, MID_L = 382, MID_R = 1010,
	COG_L = { 590, 285 }, COG_R = { 1214, 285 },
	FOOT_Y = 844, FOOT_H = 42, EDIT_W = 80, EDIT_H = 34,
	-- Create Listing, the left page: the roles, New Players Welcome, the categories
	ROLE_Y = 346, ROLE_PX = 60, ROLE_GAP = 128, ROLE_BOX = 22, ROLE_LABEL = 424,
	MY_ROLE = { 170, 346 }, POLL = { 262, 350, 432, 390 }, ROLE_CHIP = { 262, 398, 500, 438 },
	NPW = { 222, 454 }, RULE_L = 480,
	CAT_Y = 500, CAT_STEP = 48, CAT_H = 40, CAT_X = 160, CAT_X1 = 580, CAT_ICON = 32, CAT_MAX = 7,
	SLOT = { 0, 98, 87, 176 },                                  -- the flyout's slot (a category's picture, Refresh)
	LOCKED_L = { 150, 520, 600, 600 },
	-- Create Listing, the right page: the activities, Playstyle, Voice chat, the description, Back and List Self
	ACT_X = 816, ACT_Y = 378, ACT_H = 31, ACT_ROWS = 7, ACT_IND = 34, ACT_BOX = 22,
	STYLE_Y = 617, VOICE_Y = 665, LABEL_W = 112, CHIP_W = 220, CHIP_H = 40,
	DESC_Y = 731, DESC = { 784, 753, 1236, 830 }, DESC_IN = 10,   -- (the field: about three lines, as the game's)
	BACK = { 784, 844, 904, 886 }, POST = { 1096, 844, 1236, 886 },
	MINE = { 784, 384, 1236, 830 },
	-- Group Browser
	CAT_CHIP = { 140, 318, 304, 358 }, ACT_CHIP = { 314, 318, 558, 358 }, SEARCH_BTN = { 570, 318, 610, 358 },
	RESULTS = { x = 136, y = 376, w = 474, rows = 14, groove = { 635, 255, 647, 873 } }, RESULT_H = 50, DIVIDER_H = 40,
	NOTICE_ACT = 358, NOTICE_NPW = 384, COMMENT = { 792, 400, 1228, 486 }, MEMBERS_Y = 500, MEMBER_H = 30, MEMBERS_MAX = 8,
	SEND = { 784, 844, 934, 886 }, INVITE = { 942, 844, 1082, 886 }, REPORT = { 1116, 844, 1236, 886 },
	-- Who List
	WHO_SUB = 322, WHO_CHIPS = { 146, 298, 450 }, WHO_CHIP_W = 142, WHO_CHIP_Y = { 342, 382 },
	SORT_X = { 222, 352, 482, 612 }, SORT_Y = { 396, 428 },   -- ("Sort By" whole before them)
	WHO = { x = 136, y = 440, w = 474, rows = 12, groove = { 635, 255, 647, 873 } }, WHO_H = 50,
	PERSON_ROWS = { 404, 438 }, PERSON_RULE = 466, PERSON_BTN = { 790, 498, 140, 52, 8 },
	ICON = 26, DIM_A = 0.47, WHEEL = 1,
}
Page.L = L   -- (the tests)

local TEXT = {
	groupFinder = "Group Finder", listing = "Create Listing", browse = "Group Browser", who = "Who List",
	you = "%s - Level %d %s", solo = "not in a group", inGroup = "in a group", leading = "leading the group",
	npw = "New players welcome", npwTip = "New players are welcome in your group: they see the mark beside your listing.",
	pickCategory = "Pick a category on the left.", picked = "%d activities picked", pickedOne = "1 activity picked",
	pickSome = "Pick what you want to do", playstyle = "Playstyle", voice = "Voice chat", description = "Description",
	listed = "Listed", listedFor = "Your listing", back = "Back", delist = "Delist", listSelf = "List Self",
	listGroup = "List Group", update = "Update", roleCheck = "Role Check", selectRole = "Select Your Role",
	showAll = "Show All Level Ranges", showAllTip = "Activities for every level, not only those near yours.",
	options = "Options", category = "Category", filterActivity = "Filter by activity", activities = "%d activities selected",
	yourListing = "Your Listing", none = "None", refresh = "Search Again", searching = "Searching...",
	noResults = "No groups found.", failed = "Search failed. Please wait a moment and try again.",
	players = "Players", groups = "Groups", lvl = "Lvl %d", roles = "Roles:", groupOf = "%s's group",
	members = "Members: %d (%d/%d/%d)", membersOne = "Members: %d", moreMembers = "and %d more",
	voiceFormat = "Voice Chat: %s", bosses = "Bosses Defeated:", delisted = "This group has been delisted.",
	welcome = "New Players Welcome", sendMessage = "Send Message", groupInvite = "Group Invite", report = "Report",
	reportGroup = "Report Group", reportAd = "Report Advertisement", pickListing = "Pick a listing on the left.",
	delistTip = "Delist", activityCount = "%d activities", matching = "%d matching activities",
	found = "%d People Found", shown = "(%d displayed)", class = "Class", race = "Race", zone = "Zone", guild = "Guild",
	sort = "Sort", name = "Name", level = "Level", checkAll = "Check All", uncheckAll = "Uncheck All",
	whoSearch = "Search Name, Guilds, Levels", whoLine = "Level %d %s %s", whoZone = "Level %d %s %s - %s",
	pickPerson = "Pick someone on the left.", noPeople = "Search for players in the banner above.",
	whisper = "Whisper", invite = "Invite", target = "Target", addFriend = "Add Friend", removeFriend = "Remove Friend",
	ignore = "Ignore", unignore = "Stop Ignoring", copyName = "Copy Name", inviteTip = "Invite to Group",
	copied = "Copied: %s", noReport = "The game can report only someone it can find near you or in chat.",
	notNow = "Not now: the game holds this back in a fight, an encounter or an instance.",
	locked = "The game hides this in an instance or a fight: it comes back after.",
	onlyLeaderCreate = "Only your group leader can create a listing.",
	onlyLeaderUpdate = "Only your group leader can update the listing.",
	myListHeader = "Your group is currently listed for:", tooMany = "Too many activities selected.",
	tooManyFor = "Your group is too big for one of these activities (%d players at most).",
	styleRequired = "Select Playstyle (required)", descRequired = "This category needs a description: type one first.",
	unavailable = "The Group Finder is not available right now.", saved = "%d/%d Bosses Defeated",
	roleNot = "Your class can't take this role.", pollTip = "Only the group leader or an assistant can start a role check.",
	authenticator = "This category's description needs the Authenticator on your account.",
}
Page.TEXT = TEXT

-- the ribbons: key, icon (the game's own side tabs' pictures), name
local RIBBON = {
	listing = { "Interface\\Icons\\INV_SideTab_GroupFinder_c60", "LFG_LIST_TAB_1", TEXT.listing },
	browse = { "Interface\\Icons\\INV_SideTab_GroupBrowsing_c60", "LFG_LIST_TAB_2", TEXT.browse },
	who = { "Interface\\Icons\\INV_SideTab_WhoList_c60", "LFG_LIST_TAB_3", TEXT.who },
}
local VIEWS = { "listing", "browse", "who" }
Page.VIEWS = VIEWS

-- a category's picture (the game's art by category id, Mainline LFGVanilla_Constants.lua: the Oldschool set's marks)
local CATEGORY_ICON = { [2] = "mark_dungeon", [114] = "mark_raid", [116] = "quest_mark", [118] = "svc_battlemaster",
	[120] = "btn_list" }
local ROLE_KEYS = { "tank", "healer", "dps" }
local ROLE_ICON = { tank = "role_tank", healer = "role_healer", dps = "role_damage", TANK = "role_tank",
	HEALER = "role_healer", DAMAGER = "role_damage" }
local ROLE_NAME = { tank = { "TANK", "Tank" }, healer = { "HEALER", "Healer" }, dps = { "DAMAGER", "Damage" } }
local ROLE_TIP = { tank = { "ROLE_DESCRIPTION_TANK", "Protects the group." },
	healer = { "ROLE_DESCRIPTION_HEALER", "Keeps the group alive." },
	dps = { "ROLE_DESCRIPTION_DAMAGER", "Deals damage." } }

--------------------------------------------------------------------------------
-- the data
--------------------------------------------------------------------------------

-- view: the ribbon shown; cat: Create Listing's picked category; acts[id]: an activity of it ticked (false: shown,
-- unticked); dirty: something changed since the listing (the game's Post state); style: the playstyle picked (the
-- game asks one for a new listing); voice: the voice chat picked; npw: New Players Welcome (the book's own tick);
-- folded[group]: an activity group folded; actTop: the activity list's first row shown
-- browse: cat (0: none), acts (the filter's ticked ids, in the order ticked), results, total, searching, failed,
-- picked (a result id), folded[kind]
-- who: picked (a row's index), sort ("name" | "class" | "level"), asc, classOff[id], raceOff[id], mapsOn[id], mapsSet
local D = { view = "listing", acts = {}, folded = {}, dirty = false, actTop = 0, voice = VOICE.none, npw = false,
	browse = { cat = 0, acts = {}, results = {}, total = 0, folded = {} },
	who = { sort = "name", asc = true, classOff = {}, raceOff = {}, mapsOn = {} } }
Page.D = D
local C = { cats = {}, actRows = {}, results = {}, whoRows = {}, saved = {} }
Page.C = C
local P = { ribbons = {}, roles = {}, cats = {}, actRows = {}, members = {}, bosses = {}, sort = {}, person = {},
	whoChips = {} }
Page.parts = P
local results, people   -- the Group Browser's and the Who List's Book.Tree lists

-- the listing and results reads secret now (an instance's chat lockdown)
local function Lockdown()
	return Yes(Call(API("C_ChatInfo", "InChatMessagingLockdown")))
end

-- a restriction of the game's on now (a fight, an encounter, a match, the chat lockdown): the calls it holds back wait
local function Restricted()
	if InCombatLockdown() then
		return true
	end
	local api, kinds = rawget(_G, "C_RestrictedActions"), rawget(_G, "Enum") and Enum.AddOnRestrictionType
	if type(api) == "table" and api.IsAddOnRestrictionActive and type(kinds) == "table" then
		for _, kind in pairs(kinds) do
			local ok, on = pcall(api.IsAddOnRestrictionActive, kind)
			if ok and Yes(on) then
				return true
			end
		end
	end
	return Lockdown()
end
Page.Restricted = Restricted

local function NotNow()
	if Restricted() then
		UIErrorsFrame:AddMessage(Tr(TEXT.notNow), 1, 0.1, 0.1)
		return true
	end
	return false
end

local function InHome()
	local cat = rawget(_G, "LE_PARTY_CATEGORY_HOME")
	return IsInGroup(cat) and true or false
end

-- the game's rule for editing the listing (LFGListingUtil_CanEditListing): solo, or the home party's leader
local function CanEdit()
	local cat = rawget(_G, "LE_PARTY_CATEGORY_HOME")
	return not IsInGroup(cat) or UnitIsGroupLeader("player", cat) and true or false
end

local function Listed()
	return Yes(LFG("HasActiveEntryInfo"))
end

-- the listing (plain parts only: its activities; the protected comment kept as the game's value, shown only)
local function Entry()
	local e = LFG("GetActiveEntryInfo")
	return type(e) == "table" and e or nil
end

local function EntryActivities()
	local e = Entry()
	local ids = e and Safe.Value(e.activityIDs)
	return type(ids) == "table" and ids or {}
end

local function Contains(list, v)
	for _, x in ipairs(list) do
		if x == v then
			return true
		end
	end
	return false
end

-- an activity's info (the game's table), cached per read
local infoCache = {}
local function Info(id)
	local i = infoCache[id]
	if i == nil then
		i = LFG("GetActivityInfoTable", id) or false
		infoCache[id] = i
	end
	return i or nil
end

local function ActName(i)
	if not i then
		return ""
	end
	local short = Txt(i.shortName)
	return short and short ~= "" and short or Txt(i.fullName) or ""
end

local function GroupInfo(gid)
	local name, order = LFG("GetActivityGroupInfo", gid)
	return Txt(name) or "", Num(order) or 0
end

-- Show All Level Ranges: the book's own (Book.M's profile), or the game's own setting on already
local function ShowAll()
	local db = Book.M and Book.M.db
	if db and db.gfShowAll then
		return true
	end
	local cvar = rawget(_G, "C_CVar")
	return cvar and Yes(Call(cvar.GetCVarBool, "disableSuggestedLevelActivityFilter")) or false
end

local function MyLevel()
	return Num(UnitLevel("player")) or 1
end

-- the game's level filter (LFGUtil_GetFilteredActivities): a category's activities near your level, every activity of
-- your listing kept; group nil: all of them, 0 those without a group
local function Filtered(cat, gid)
	local list = LFG("GetAvailableActivities", cat, gid)
	if type(list) ~= "table" then
		return {}
	end
	local out = {}
	local all, level, mine = ShowAll(), MyLevel(), EntryActivities()
	for _, id in ipairs(list) do
		local keep = true
		if not all and not Contains(mine, id) then
			local i = Info(id)
			local lo, hi = i and Num(i.minLevelSuggestion) or 0, i and Num(i.maxLevelSuggestion) or 0
			keep = not ((lo > 0 and lo > level) or (hi > 0 and hi < level))
		end
		if keep then
			out[#out + 1] = id
		end
	end
	return out
end
Page.Filtered = Filtered

-- the categories with something to do at your level (C_LFGList.GetAvailableCategories, in the game's order)
local function ReadCategories()
	wipe(infoCache)
	wipe(C.cats)
	local list = LFG("GetAvailableCategories")
	if type(list) ~= "table" then
		return C.cats
	end
	for _, cat in ipairs(list) do
		cat = Num(cat)
		if cat and #Filtered(cat) > 0 then
			local info = LFG("GetLfgCategoryInfo", cat)
			C.cats[#C.cats + 1] = { id = cat, name = type(info) == "table" and Txt(info.name) or tostring(cat),
				auto = type(info) == "table" and Yes(info.autoChooseActivity) or false }
		end
	end
	return C.cats
end
Page.ReadCategories = ReadCategories

local function CatOf(id)
	for _, c in ipairs(C.cats) do
		if c.id == id then
			return c
		end
	end
	return nil
end

-- your saved instances with bosses down (the game's FetchSavedInstances: the lock warning beside an activity)
local function ReadSaved()
	wipe(C.saved)
	local n = Num(Global("GetNumSavedInstances")) or 0
	local locks = rawget(_G, "C_RaidLocks")
	for i = 1, n do
		local _, _, _, diff, _, _, _, _, _, _, total, done, _, map = Global("GetSavedInstanceInfo", i)
		map, diff, total, done = Num(map), Num(diff), Num(total) or 0, Num(done) or 0
		if map and total > 0 and done > 0 then
			C.saved[#C.saved + 1] = { map = map, diff = diff, redirected = locks and Num(Call(locks.GetRedirectedDifficultyID,
				map, diff)), done = done, total = total }
		end
	end
end

local function LockOf(id)
	local i = Info(id)
	local map, diff = i and Num(i.mapID), i and Num(i.difficultyID)
	if not (map and diff) then
		return nil
	end
	for _, s in ipairs(C.saved) do
		if s.map == map and (s.diff == diff or (s.redirected and s.redirected == Num(i.redirectedDifficultyID))) then
			return s
		end
	end
	return nil
end

local function Ticked()
	local n = 0
	for _, on in pairs(D.acts) do
		if on then
			n = n + 1
		end
	end
	return n
end

-- the picked category's activities known, unticked; your listing's ticked; a category that takes every activity
-- (autoChooseActivity) all ticked (the game's UpdateActivities)
local function SetCategory(cat)
	D.cat = cat
	wipe(D.acts)
	wipe(D.folded)
	D.actTop = 0
	if not cat then
		return
	end
	for _, id in ipairs(Filtered(cat)) do
		D.acts[id] = false
	end
	if Listed() then
		for _, id in ipairs(EntryActivities()) do
			if D.acts[id] ~= nil then
				D.acts[id] = true
			end
		end
	else
		local c = CatOf(cat)
		if c and c.auto then
			for id in pairs(D.acts) do
				D.acts[id] = true
			end
		end
	end
	-- (a group with nothing for your level starts folded where the category has more than one group)
	local groups = LFG("GetAvailableActivityGroups", cat)
	if type(groups) == "table" and #groups > 1 then
		local level = MyLevel()
		for _, gid in ipairs(groups) do
			local near = false
			for _, id in ipairs(Filtered(cat, gid)) do
				local i = Info(id)
				local lo, hi = i and Num(i.minLevelSuggestion) or 0, i and Num(i.maxLevelSuggestion) or 0
				near = near or (lo <= level and level <= hi)
			end
			D.folded[gid] = not near or nil
		end
	end
end
Page.SetCategory = SetCategory

-- the listing loaded into the page (the game's LoadActiveEntry: its category, ticks, New Players Welcome, voice chat)
local function LoadEntry()
	local e = Entry()
	local ids = EntryActivities()
	if not (e and ids[1]) then
		return false
	end
	local i = Info(ids[1])
	ReadCategories()
	SetCategory(i and Num(i.categoryID) or nil)
	D.npw = Yes(e.newPlayerFriendly)
	D.voice = Num(e.voiceMode) or VOICE.none
	D.dirty = false
	return true
end
Page.LoadEntry = LoadEntry

-- the activity rows of the picked category (the game's ActivityView order): free activities first, then each group
-- with its activities under it
local function ActivityOrder(a, b)
	if a.order ~= b.order then
		return a.order > b.order
	elseif a.hi ~= b.hi then
		if a.hi == 0 or b.hi == 0 then
			return a.hi == 0
		end
		return a.hi > b.hi
	elseif a.lo ~= b.lo then
		return a.lo > b.lo
	end
	return a.name < b.name
end

local function ActRow(id, depth)
	local i = Info(id)
	return { kind = "act", id = id, depth = depth, name = ActName(i), lo = i and Num(i.minLevelSuggestion) or 0,
		hi = i and Num(i.maxLevelSuggestion) or 0, order = i and Num(i.orderIndex) or 0 }
end

local function BuildActRows()
	wipe(C.actRows)
	local cat = D.cat
	if not cat then
		return C.actRows
	end
	local free = {}
	for _, id in ipairs(Filtered(cat, 0)) do
		free[#free + 1] = ActRow(id, 1)
	end
	table.sort(free, ActivityOrder)
	for _, r in ipairs(free) do
		C.actRows[#C.actRows + 1] = r
	end
	local groups = LFG("GetAvailableActivityGroups", cat)
	local list = {}
	if type(groups) == "table" then
		for _, gid in ipairs(groups) do
			local ids = Filtered(cat, gid)
			if #ids > 0 then
				local name, order = GroupInfo(gid)
				list[#list + 1] = { kind = "group", gid = gid, name = name, order = order, ids = ids, depth = 1,
					fold = #groups > 1 }
			end
		end
	end
	table.sort(list, function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		end
		return a.name < b.name
	end)
	for _, g in ipairs(list) do
		C.actRows[#C.actRows + 1] = g
		if not D.folded[g.gid] then
			local subs = {}
			for _, id in ipairs(g.ids) do
				subs[#subs + 1] = ActRow(id, 2)
			end
			table.sort(subs, ActivityOrder)
			for _, r in ipairs(subs) do
				r.gid = g.gid
				C.actRows[#C.actRows + 1] = r
			end
		end
	end
	return C.actRows
end
Page.BuildActRows = BuildActRows

-- a group's tick: "all", "some" or nil
local function GroupTick(g)
	local any, all = false, true
	for _, id in ipairs(g.ids) do
		if D.acts[id] then
			any = true
		else
			all = false
		end
	end
	return any and (all and "all" or "some") or nil
end

-- the game's box lent to the book's field (the description field below): where it stood, and whether it stands here
local CM = { hosted = false }
Page.CM = CM   -- (the tests)

-- the game's own description box (LFGListingComment: a ScrollFrame and its EditBox), nil before its Group Finder loads
function CM.Box()
	local f = rawget(_G, "LFGListingFrame")
	local box = f and f.ActivityView and f.ActivityView.Comment
	return box and box.EditBox and box or nil
end

-- the description the game's own box holds (its secure field: read only, and only when it reads as plain text)
local function GameComment()
	local box = CM.Box()
	if not box then
		return nil
	end
	local e = box.EditBox
	local text = Txt(Call(e.GetText, e))
	return text ~= "" and text or nil
end
Page.GameComment = GameComment

-- what keeps List Self / Update off, first match wins (the game's UpdatePostButtonEnableState): the reason, or nil
-- when it may post; quiet: off with no reason
local function PostBlock()
	if not CanEdit() then
		return Listed() and G("LFG_LIST_ONLY_LEADER_UPDATE", TEXT.onlyLeaderUpdate)
			or G("LFG_LIST_ONLY_LEADER_CREATE", TEXT.onlyLeaderCreate)
	end
	local consts = rawget(_G, "Constants")
	local cap = consts and consts.LFGConstsExposed and Num(consts.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY)
	if Ticked() > (cap or MAX_ACTIVITIES) then
		return G("LFG_LIST_TOO_MANY_ACTIVITIES_SELECTED", TEXT.tooMany)
	end
	if not D.style then
		return G("GROUP_FINDER_PLAYSTYLE_REQUIRED", TEXT.styleRequired)
	end
	if not D.dirty or (not Listed() and Ticked() == 0) then
		return false
	end
	local c = D.cat and CatOf(D.cat)
	if c and c.auto and not GameComment() then
		return Tr(TEXT.descRequired)
	end
	if InHome() then
		local size = Num(GetNumGroupMembers(rawget(_G, "LE_PARTY_CATEGORY_HOME"))) or 0
		local smallest
		for id, on in pairs(D.acts) do
			local i = on and Info(id)
			local most = i and Num(i.maxNumPlayers) or 0
			if most ~= 0 and most <= size and (not smallest or most < smallest) then
				smallest = most
			end
		end
		if smallest then
			return G("LFG_LIST_TOO_MANY_FOR_ACTIVITY", TEXT.tooManyFor):format(smallest)
		end
	end
	return nil
end
Page.PostBlock = PostBlock

-- the voice chat choices in the game's order (VOICE_CHAT_MODE_ORDER: None, Discord, Legacy, Other)
local VOICE_ORDER = {
	{ VOICE.none, "VOICE_CHAT_MODE_NONE", "None" }, { VOICE.discord, "VOICE_CHAT_MODE_DISCORD", "In-Game Voice (Discord)" },
	{ VOICE.legacy, "VOICE_CHAT_MODE_LEGACY", "In-Game Voice (Legacy)" }, { VOICE.custom, "VOICE_CHAT_MODE_CUSTOM", "Other" },
}
local STYLES = { { EnumOf("LFGEntryGeneralPlaystyle", "Learning", 1), "Learning" },
	{ EnumOf("LFGEntryGeneralPlaystyle", "FunRelaxed", 2), "Relaxed" },
	{ EnumOf("LFGEntryGeneralPlaystyle", "FunSerious", 3), "Competitive" },
	{ EnumOf("LFGEntryGeneralPlaystyle", "Expert", 4), "Carry Offered" } }

local function VoiceName(mode)
	for _, v in ipairs(VOICE_ORDER) do
		if v[1] == mode then
			return G(v[2], v[3])
		end
	end
	return G("VOICE_CHAT_MODE_NONE", "None")
end
Page.VoiceName = VoiceName

local function StyleName(style)
	for i, s in ipairs(STYLES) do
		if s[1] == style then
			return G("GROUP_FINDER_GENERAL_PLAYSTYLE" .. i, s[2])
		end
	end
	return ""
end
Page.StyleName = StyleName

-- the voice chat the game picks for a new listing (in a voice channel: its provider's; else none)
local function DefaultVoice()
	local vc = rawget(_G, "C_VoiceChat")
	if not (vc and Call(vc.GetActiveChannelID)) then
		return VOICE.none
	end
	local E = rawget(_G, "Enum")
	local discord = E and E.VoiceProviderID and E.VoiceProviderID.Discord
	return (discord and Call(vc.GetActiveVoiceProviderID) == discord) and VOICE.discord or VOICE.legacy
end

-- your roles for the listing (C_LFGListRoles: tank, healer, dps), held here as the game's window holds them in its three
-- boxes (Blizzard_LFGVanilla_Listing.lua: LoadSoloRolesOnStartup, LoadSoloRoles, SaveSoloRoles): first the saved ones
-- (GetSavedRoles), a tick's three kept on SetRoles' yes, GetRoles read only on LFG_LIST_ROLE_UPDATE and with a listing
-- up (2.1.116: SetRoles answers yes and saves, but GetRoles may not show it and no event may follow -- the private
-- client, 2026-12-06, the user: "i cant select my role here"; asked after each click, the tick fell back)
local function ReadRoles(r)
	if type(r) ~= "table" then
		return nil
	end
	return { tank = Yes(r.tank), healer = Yes(r.healer), dps = Yes(r.dps) }
end

local function Roles()
	if not D.roles then
		D.roles = ReadRoles(Call(API("C_LFGListRoles", "GetSavedRoles"))) or { tank = false, healer = false, dps = false }
	end
	return D.roles
end
Page.Roles = Roles

-- the game's own answer taken (its LoadSoloRoles)
local function LoadRoles()
	local r = ReadRoles(Call(API("C_LFGListRoles", "GetRoles")))
	if r then
		D.roles = r
	end
end
Page.LoadRoles = LoadRoles

-- the roles your class can take (a secret read: all of them)
local function CanRoles()
	local t, h, d = Global("UnitGetAvailableRoles", "player")
	t, h, d = Safe.Value(t), Safe.Value(h), Safe.Value(d)
	return { tank = t ~= false, healer = h ~= false, dps = d ~= false }
end

-- your assigned role in a group ("TANK", "HEALER", "DAMAGER", or nil)
local function MyRole()
	local r = Safe.Value(UnitGroupRolesAssigned("player"))
	return (r == "TANK" or r == "HEALER" or r == "DAMAGER") and r or nil
end

local function MayPoll()
	return InHome() and (UnitIsGroupLeader("player") or Yes(Global("UnitIsGroupAssistant", "player"))) and true or false
end

--------------------------------------------------------------------------------
-- the book's pieces: the Guild page's (its Kit: texts, plates, chips, the typing bar, class circles, inks), the
-- Spellbook's (slot rims, the tray, the ribbons), the Reputation page's (plates, folds, ticks)
--------------------------------------------------------------------------------

local K   -- the Guild page's Kit (made with the page)
local Tree = Book.Tree
local INK = { blue = { 0.078, 0.275, 0.588 }, green = { 0.133, 0.376, 0.118 }, orange = { 0.77, 0.35, 0.10 },
	grey = { 0.46, 0.42, 0.37 } }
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

-- the book's tick box (the tray's box; for one that is off the Reputation page's dark box) with its middle at cx, cy
-- (picture px), `s` px across, its label after it to x1
local Tick, TickLay
do
	local function Tick_OnClick(self)
		local on = not self.checked
		if self.onClick and self.onClick(on, self) ~= false then
			MelloUI:PlayUISound(on and "check_on" or "check_off")
		end
	end

	function TickLay(o, cx, cy, x1)
		local s = o.s
		local k, h = s / 46, s / 2
		Book.Rect(o, cx - h - 2, cy - h - 2, max(x1 or 0, cx + h + 2), cy + h + 2)
		Book.Rect(o.off, cx - h, cy - h, cx + h, cy + h)
		Book.Rect(o.box, cx - h - 6 * k, cy - h - 2 * k, cx - h + 50 * k, cy - h + 52 * k)
		Book.Rect(o.tick, cx - 14 * k, cy - 13.5 * k, cx + 14 * k, cy + 11.5 * k)
		Book.Rect(o.label, cx + h + 8, cy - 12, max(x1 or 0, cx + h + 10), cy + 12)
	end

	function Tick(parent, cx, cy, x1, label, onClick, s)
		local o = CreateFrame("Button", nil, parent)
		o:SetFrameLevel(parent:GetFrameLevel() + 4)
		o.s = s or 22
		o.off = Tree.Atlas(o, "boxOff", "ARTWORK", 1)
		o.box = Texture(o, "ARTWORK", 0)
		local S = Spells()
		if S and S.Art then
			S.Art(o.box, "box")
		end
		o.tick = Tree.Atlas(o, "tick", "ARTWORK", 2)
		o.label = K.Text(o, "GameFontHighlightSmall", "ink")
		o.label:SetText(label or "")
		TickLay(o, cx, cy, x1)
		o.onClick = onClick
		Perf.SetScript(o, "OnClick", Tick_OnClick)
		return o
	end
end
Page.Tick = Tick

-- a tick drawn: "some" (a group with some of its activities ticked) the tick faint
local function SetTick(o, enabled, state)
	Tree.SetCheck(o, enabled, state and true or false)
	if state == "some" then
		o.tick:SetAlpha(enabled and 0.45 or L.DIM_A * 0.45)
	end
end

local function Engraved(holder, rect)
	local fs = Book.Text(holder, "Fancy24Font", "engraved")
	Book.Rect(fs, rect[1], rect[2], rect[3], rect[4])
	fs:SetJustifyH("CENTER")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

local function View(holder)
	local f = CreateFrame("Frame", nil, holder)
	f:SetAllPoints(holder)
	f:SetFrameLevel(holder:GetFrameLevel() + 2)
	f:Hide()
	return f
end

-- a button the game keeps off now: faded (Book.Button fades its own label), its reason in its tooltip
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
	if b.text and not b.SetPicked then
		b.text:SetAlpha(on and 1 or L.DIM_A)
	end
end

-- the game's atlas on a texture (false when it has none)
local function Atlas(t, name)
	local ok = pcall(t.SetAtlas, t, name)
	return ok
end

local function Refocus(first)
	local g = rawget(MelloUI, "Gamepad")
	if g and g.Refocus then
		g.Refocus(first)
	end
end

--------------------------------------------------------------------------------
-- the menus: one tray (the Spellbook's options tray, its cog put away) for every chip's list
--------------------------------------------------------------------------------

local menu = { rows = {}, at = { 0, 0, 0, 1 } }
Page.menu = menu   -- (the tests)

local function OpenMenu(x0, y0, x1, rows, from, cols)
	local T = P.menu
	if not T then
		return
	end
	menu.from = from
	menu.at[1], menu.at[2], menu.at[3], menu.at[4] = x0, y0, x1, cols or 1
	wipe(menu.rows)
	for i, r in ipairs(rows) do
		menu.rows[i] = r
	end
	if #menu.rows == 0 then
		return
	end
	T.Open(true)
end
Page.OpenMenu = OpenMenu

local function CloseMenu()
	if P.menu and P.menu.frame:IsShown() then
		P.menu.frame:Hide()
	end
end

-- a pick list's rows: one ticked, a click picks it and shuts the tray
local function Radio(list, now, pick)
	local rows = {}
	for _, it in ipairs(list) do
		rows[#rows + 1] = { label = it.label, kind = "check", ticked = it.value == now, dim = it.dim, tip = it.tip,
			click = function()
				if pick(it.value) == false then
					return false
				end
				CloseMenu()
			end }
	end
	return rows
end

--------------------------------------------------------------------------------
-- Create Listing: you on the left (roles, New Players Welcome, the categories), the picked category's activities,
-- Playstyle, Voice chat, the description, Back and List Self on the right
--------------------------------------------------------------------------------

local DrawListing, Update

-- the category's activities as drawn on the right page from row `top`
local function DrawActivities()
	local rows = C.actRows
	local n = L.ACT_ROWS
	D.actTop = max(0, min(D.actTop, #rows - n))
	local edit = CanEdit()
	local level = MyLevel()
	for i = 1, n do
		local r = P.actRows[i]
		local d = rows[D.actTop + i]
		r.d = d
		r:SetShown(d ~= nil)
		if d then
			local y = L.ACT_Y + (i - 1) * L.ACT_H
			local cy = y + L.ACT_H / 2
			local ix = L.ACT_X + (d.kind == "act" and d.depth == 2 and L.ACT_IND or 0)
			Book.Rect(r, L.RX, y, L.RX1, y + L.ACT_H)
			r.fold:SetShown(d.kind == "group" and d.fold or false)
			if d.kind == "group" then
				Tree.SetPiece(r.fold.t, D.folded[d.gid] and "plus" or "minus")
				Book.Rect(r.fold, ix - 26, cy - 10, ix - 6, cy + 10)
			end
			TickLay(r.tick, ix + 11, cy, ix + 22)
			SetTick(r.tick, edit, d.kind == "group" and GroupTick(d) or D.acts[d.id])
			r.name:SetText(d.name)
			r.name:SetFontObject(W.FontObject(d.kind == "group" and "GameFontNormal" or "GameFontHighlight"))
			local x1 = L.RX1 - 34
			Book.Rect(r.name, ix + 32, y, x1, y + L.ACT_H)
			if d.kind == "group" then
				Book.Ink(r.name, "title")
			elseif d.hi > 0 and d.hi < level then
				Paint(r.name, INK.grey)
			elseif d.lo > level then
				Paint(r.name, INK.orange)
			else
				Book.Ink(r.name, "text")
			end
			local lv = ""
			if d.kind == "act" and d.lo > 0 then
				lv = (d.hi > 0 and d.hi ~= d.lo) and G("LFD_LEVEL_FORMAT_RANGE", "(%d - %d)"):format(d.lo, d.hi)
					or G("LFD_LEVEL_FORMAT_SINGLE", "(%d)"):format(d.lo)
			end
			r.lv:SetText(lv)
			local w = min(K.Width(r.name), x1 - ix - 32 - (lv ~= "" and 70 or 0))
			Book.Rect(r.lv, ix + 32 + w + 8, y, x1, y + L.ACT_H)
			local lock = d.kind == "act" and LockOf(d.id) or nil
			r.lock:SetShown(lock ~= nil)
			r.lockInfo = lock
			Book.Rect(r.lock, L.RX1 - 26, cy - 11, L.RX1 - 4, cy + 11)
		end
	end
end
Page.DrawActivities = DrawActivities

-- the left page in a group: your assigned role, Role Check, Select Your Role; solo: the three role pictures
local function DrawRoles()
	local group = InHome()
	local roles, can = Roles(), CanRoles()
	for i, key in ipairs(ROLE_KEYS) do
		local b = P.roles[i]
		b:SetShown(not group)
		b.tickBox:SetShown(not group)
		if not group then
			local able = can[key]
			b.pic:SetDesaturated(not able)
			b.pic:SetAlpha(able and 1 or 0.5)
			SetTick(b.tickBox, true, roles[key])
			Book.Ink(b.label, able and "text" or "faded")
			b.able = able
		end
	end
	local mine = group and MyRole() or nil
	P.myRole:SetShown(mine ~= nil)
	if mine then
		W.Icon(P.myRole, ROLE_ICON[mine])
	end
	P.myRoleName:SetShown(group)
	P.myRoleName:SetText(mine and G(mine, ROLE_NAME[mine == "TANK" and "tank" or mine == "HEALER" and "healer" or "dps"][2])
		or G("NO_ROLE", "No Role"))
	P.poll:SetShown(group)
	SetOff(P.poll, MayPoll(), G("ERR_LFG_ROLE_CHECK_ONLY_LEADER", TEXT.pollTip))
	P.roleChip:SetShown(group)
	P.roleChip.text:SetText(G("SELECT_YOUR_ROLE", TEXT.selectRole))
end

-- the categories (a plate each with its picture in a slot rim; the picked one lit gold, its name in dark ink)
local function DrawCategories(show)
	for i, b in ipairs(P.cats) do
		local c = show and C.cats[i]
		b:SetShown(c ~= nil and c ~= false)
		if c then
			b.cat = c.id
			b.label:SetText(c.name)
			Book.Fit(b.label, U(L.CAT_X1 - L.CAT_X - L.CAT_H - 40))
			W.Icon(b.icon, CATEGORY_ICON[c.id] or "quest_mark")
			local on = c.id == D.cat
			b.band:SetShown(on)
			if on then
				Book.Ink(b.label, "title")   -- (the sketch: the picked plate lit gold, its name in the book's dark ink)
			else
				local QI = MelloUI.QuestInk
				if QI and QI.Plain then
					QI.Plain(b.label)
				end
				Book.Light(b.label, "plate")
			end
		end
	end
end

-- the description's hint, as the game's OnShow sets it on its box
function CM.Hint(c)
	return c and c.auto and G("DESCRIPTION_OF_YOUR_GROUP_MANDATORY", "More details about your group (required)")
		or G("DESCRIPTION_OF_YOUR_GROUP", "More details about your group (optional)")
end

-- the description field when the game's box is not lent to it (the game's window open under the book, the Gamepad UI's
-- cover): what that box holds, the listing's (shown, never read), else the hint
local function DrawDescription()
	if CM.hosted then
		return
	end
	local text = GameComment()
	local e = not text and Listed() and Entry()
	if text then
		P.descText:SetText(text)
		Book.Ink(P.descText, "text")
	elseif e and e.comment ~= nil then
		P.descText:SetText(e.comment)
		Book.Ink(P.descText, "text")
	else
		P.descText:SetText(CM.Hint(D.cat and CatOf(D.cat)))
		Book.Ink(P.descText, "faded")
	end
end

-- List Self / List Group / Update with its rule, Back / Delist
local function DrawPost()
	local listed = Listed()
	P.post.text:SetText(listed and G("LFG_POST_GROUP_UPDATE", TEXT.update)
		or InHome() and G("LFG_POST_GROUP_PARTY", TEXT.listGroup) or G("LFG_POST_GROUP_SOLO", TEXT.listSelf))
	local block = PostBlock()
	SetOff(P.post, block == nil, block or nil)
	P.back.text:SetText(listed and G("LFG_LIST_UNLIST", TEXT.delist) or G("BACK", TEXT.back))
	SetOff(P.back, D.cat ~= nil and CanEdit(), listed and G("LFG_LIST_ONLY_LEADER_UPDATE", TEXT.onlyLeaderUpdate) or nil)
end
Page.DrawPost = DrawPost

--------------------------------------------------------------------------------
-- the description typed in the book (the user, 2026-12-06: "i cant writte in the description, clicking on "Write" opens
-- the games default dungeon finder, which shouldnt be the case")
--
-- The game's box is its secure field (StoreSecureReference; no addon sets its text) and CreateListing reads the
-- description from it alone, so the book keeps no text of its own: while Create Listing's field shows (and the game's
-- window does not) the box itself stands in the book's field and the player types into it there. It goes home -- its
-- parent, places, size, strata and level, widths, fonts, colours, its frame and scroll bar -- as the page or the book
-- shuts, another ribbon shows, the category goes, or the game's own window opens (its OnShow places it again while it
-- stands here: those places kept, moved onto its own parent). Method calls only on the game's frames (no key written,
-- nothing of the game's run); its text never set. As in the game's: Enter a new line, Escape lets go, a typed letter
-- marks the listing changed (its SetDirty), the hint the category's, the box off without the Authenticator a category
-- asks for (a click on it then: the game's own popup, from its own script).
--------------------------------------------------------------------------------

do
	local BORDER = { "TopLeftTex", "TopRightTex", "TopTex", "BottomLeftTex", "BottomRightTex", "BottomTex", "LeftTex",
		"RightTex", "MiddleTex" }

	-- (a box the game made protected is never moved in a fight: it stays where it stands until the next draw or hide)
	local function Held(box)
		return InCombatLockdown() and Yes(Call(box.IsProtected, box))
	end

	local function Points(f)
		local pts = {}
		for i = 1, Num(f:GetNumPoints()) or 0 do
			local p, rel, rp, x, y = f:GetPoint(i)
			pts[i] = { p, rel, rp, x, y }
		end
		return pts
	end

	-- (2.1.116; the user, 2026-12-06: "i tried to list my dungeon in the Dungeon FInder, which caused a critical error
	-- and crashed my game" -- the client's own report: a stack overflow inside EditBox:SetFontObject, called from
	-- GiveBack with what the box's GetFontObject had answered at the lending, "Font <UnknownFile:0>") The font a text
	-- goes home to, by NAME. An edit box answers GetFontObject with a nameless font of its own -- the one it draws in,
	-- not the GameFontHighlightSmall its template names -- and given that one back it is its own parent: the client
	-- follows the two round until its stack is gone, and no pcall holds that. So nothing a GetFontObject answered is
	-- ever set again: only a font the game knows by a name (the global of that name is that very object) goes home by
	-- that name, and any other text by its template's.
	local function FontHome(text, template)
		local font = Call(text.GetFontObject, text)
		local name = type(font) == "table" and font ~= text and Txt(Call(font.GetName, font))
		if name and name ~= "" and rawget(_G, name) == font then
			return name
		end
		return rawget(_G, template) ~= nil and template or nil
	end

	function CM.GiveBack(moved)
		if not CM.hosted or Held(CM.box) then
			return
		end
		local box, home = CM.box, CM.home
		local e, hint = box.EditBox, box.EditBox.Instructions
		local pts = home.points
		if moved then
			local here = box:GetParent()
			pts = Points(box)
			for _, p in ipairs(pts) do
				if p[2] == here then
					p[2] = home.parent
				end
			end
		end
		CM.hosted = false
		e:ClearFocus()
		box:SetParent(home.parent)
		box:ClearAllPoints()
		for _, p in ipairs(pts) do
			box:SetPoint(p[1], p[2], p[3], p[4], p[5])
		end
		box:SetWidth(home.w)
		if not moved then
			box:SetHeight(home.h)
		end
		box:SetFrameStrata(home.strata)
		box:SetFrameLevel(home.level)
		for k, a in pairs(home.border) do
			box[k]:SetAlpha(a)
		end
		if box.ScrollBar then
			box.ScrollBar:SetAlpha(home.bar)
		end
		e:SetWidth(home.ew)
		if home.font then
			e:SetFontObject(home.font)
		end
		e:SetTextColor(home.r, home.g, home.b, home.a)
		if hint then
			hint:SetWidth(home.hw)
			if home.hfont then
				hint:SetFontObject(home.hfont)
			end
			hint:SetTextColor(home.hr, home.hg, home.hb, home.ha)
		end
		P.descText:Show()
		DrawDescription()
	end

	-- (the first lending) a letter typed marks the listing changed; the game's window opening takes its box home
	local function HookComment(box)
		if CM.hooked then
			return
		end
		CM.hooked = true
		box.EditBox:HookScript("OnTextChanged", function(_, typed)
			if CM.hosted and typed then
				D.dirty = true
				DrawPost()
			end
		end)
		local view = rawget(_G, "LFGListingFrame").ActivityView
		view:HookScript("OnShow", function()
			CM.GiveBack(true)
		end)
		local game = rawget(_G, "LFGParentFrame")
		if game then
			game:HookScript("OnShow", function()
				CM.GiveBack()
			end)
		end
	end

	local function Lend(box)
		local e, hint = box.EditBox, box.EditBox.Instructions
		local home = { parent = box:GetParent(), points = Points(box), strata = box:GetFrameStrata(),
			level = box:GetFrameLevel(), w = box:GetWidth(), h = box:GetHeight(), border = {},
			bar = box.ScrollBar and box.ScrollBar:GetAlpha(), ew = e:GetWidth(),
			font = FontHome(e, "GameFontHighlightSmall") }
		home.r, home.g, home.b, home.a = e:GetTextColor()
		if hint then
			home.hw, home.hfont = hint:GetWidth(), FontHome(hint, "GameFontNormalSmall")
			home.hr, home.hg, home.hb, home.ha = hint:GetTextColor()
		end
		CM.box, CM.home, CM.hosted = box, home, true
		HookComment(box)
		box:SetParent(P.descField)
		for _, k in ipairs(BORDER) do
			local t = box[k]
			if t then
				home.border[k] = t:GetAlpha()
				t:SetAlpha(0)
			end
		end
		if box.ScrollBar then
			box.ScrollBar:SetAlpha(0)
		end
		local font = W.FontObject and W.FontObject("GameFontHighlightSmall")
		if font then
			e:SetFontObject(font)
			if hint then
				hint:SetFontObject(font)
			end
		end
		e:SetTextColor(K.Ink("text"))
		if hint then
			hint:SetTextColor(K.Ink("faded"))
		end
		P.descText:Hide()
	end

	-- (each draw of Create Listing, Update) the box in the book's field while that field shows, else at home
	function CM.Place()
		local box = CM.Box()
		local game = rawget(_G, "LFGParentFrame")
		local field = P.descField
		if box and Held(box) then
			return
		end
		if not (box and field and D.view == "listing" and field:IsVisible()) or (game and game:IsShown()) then
			CM.GiveBack()
			return
		end
		if not CM.hosted then
			Lend(box)
		end
		local d, i = L.DESC, L.DESC_IN
		Book.Rect(box, d[1] + i, d[2] + 6, d[3] - i, d[4] - 6)
		box:SetFrameLevel(field:GetFrameLevel() + 1)
		local e, hint = box.EditBox, box.EditBox.Instructions
		local w = U(d[3] - d[1] - 2 * i)
		e:SetWidth(w)
		-- (the game's OnShow: the box off without the Authenticator the category asks for, the hint the category's)
		local ok = Safe.Value(LFG("IsPlayerAuthenticatedForLFG", D.cat)) ~= false
		e:SetEnabled(ok)
		if hint then
			hint:SetWidth(w)
			hint:SetText(ok and CM.Hint(D.cat and CatOf(D.cat))
				or G("LFG_AUTHENTICATOR_DESCRIPTION_BOX", TEXT.authenticator))
		end
	end
end
Page.GiveBack, Page.PlaceComment = CM.GiveBack, CM.Place

-- in a group and not its leader: what the group is listed for (the game's locked view)
local function DrawLocked()
	local listed = Listed()
	P.lockedText:SetText(listed and G("LFG_LIST_ONLY_LEADER_UPDATE", TEXT.onlyLeaderUpdate)
		or G("LFG_LIST_ONLY_LEADER_CREATE", TEXT.onlyLeaderCreate))
	local lines = {}
	if listed then
		lines[1] = G("LFG_LIST_MY_ACTIVITY_LIST_HEADER", TEXT.myListHeader)
		local byGroup, free, order = {}, {}, {}
		for _, id in ipairs(EntryActivities()) do
			local i = Info(id)
			local gid = i and Num(i.groupFinderActivityGroupID) or 0
			if gid and gid > 0 then
				if not byGroup[gid] then
					byGroup[gid] = {}
					local name, o = GroupInfo(gid)
					order[#order + 1] = { gid = gid, name = name, order = o }
				end
				local t = byGroup[gid]
				t[#t + 1] = ActName(i)
			else
				free[#free + 1] = ActName(i)
			end
		end
		table.sort(order, function(a, b)
			if a.order ~= b.order then
				return a.order < b.order
			end
			return a.name < b.name
		end)
		for _, name in ipairs(free) do
			lines[#lines + 1] = name
		end
		for _, g in ipairs(order) do
			local acts = byGroup[g.gid]
			table.sort(acts)
			lines[#lines + 1] = "|cff2a1d12" .. g.name .. "|r " .. G("LFG_LIST_ACTIVITY_COUNT", "(%d activities)"):format(#acts)
			for _, name in ipairs(acts) do
				lines[#lines + 1] = "    " .. name
			end
		end
	end
	P.mine:SetText(table.concat(lines, "\n"))
end

function DrawListing()
	if not P.listing then
		return
	end
	local name = UnitName("player")
	local className = Safe.Value((UnitClass("player")))
	P.subL:SetText(Tr(TEXT.you):format(Txt(name) or "", MyLevel(), type(className) == "string" and className or "")
		.. "  -  " .. Tr(InHome() and (UnitIsGroupLeader("player") and TEXT.leading or TEXT.inGroup) or TEXT.solo))
	DrawRoles()
	local edit = CanEdit()
	SetTick(P.npw, edit, D.npw)
	P.ruleL:Show()
	DrawCategories(edit)
	P.lockedText:SetShown(not edit)
	local listed = Listed()
	local cat = edit and D.cat or nil
	local c = cat and CatOf(cat)
	P.mine:SetShown(not edit)
	P.actPart:SetShown(edit and cat ~= nil)
	P.pickCat:SetShown(edit and cat == nil)
	P.optR.cog:SetShown(edit)
	CM.Place()   -- (the game's box in the description field while it shows)
	if not edit then
		P.nameR:SetText(listed and Tr(TEXT.listedFor) or "")
		DrawLocked()
		return
	end
	P.nameR:SetText(c and c.name or Tr(TEXT.listing))
	if not cat then
		return
	end
	BuildActRows()
	local auto = c and c.auto
	for _, r in ipairs(P.actRows) do
		r:SetShown(not auto)
	end
	local n = Ticked()
	P.actSub:SetText(listed and n > 0 and Tr(TEXT.listed) .. "  -  " .. (n == 1 and Tr(TEXT.pickedOne) or Tr(TEXT.picked):format(n))
		or n == 0 and Tr(TEXT.pickSome) or n == 1 and Tr(TEXT.pickedOne) or Tr(TEXT.picked):format(n))
	if not auto then
		DrawActivities()
	end
	P.styleChip.text:SetText(D.style and StyleName(D.style) or G("GROUP_FINDER_PLAYSTYLE_REQUIRED", TEXT.styleRequired))
	if D.style then
		Book.Light(P.styleChip.text, "plate")
	else
		Book.Light(P.styleChip.text, "faint")
	end
	P.voiceChip.text:SetText(VoiceName(D.voice))
	DrawDescription()
	DrawPost()
end
Page.DrawListing = DrawListing

--------------------------------------------------------------------------------
-- Create Listing's acts (the calls the game holds back run first in the player's click)
--------------------------------------------------------------------------------

local function MarkDirty()
	D.dirty = Listed() or Ticked() > 0
end

-- a role ticked or not (C_LFGListRoles.SetRoles with the three; the game's yes: kept, as its box keeps its tick; its no:
-- the tick stays as it was)
local function RoleTick(key, on)
	local now = Roles()
	local roles = { tank = now.tank, healer = now.healer, dps = now.dps }
	roles[key] = on and true or false
	local ok = Yes(Call(API("C_LFGListRoles", "SetRoles"), roles))
	if ok then
		D.roles = roles
	end
	DrawRoles()
	return ok
end
Page.RoleTick = RoleTick

local function PickCategory(id)
	if not CanEdit() then
		return
	end
	if D.cat == id then
		return
	end
	SetCategory(id)
	MarkDirty()
	MelloUI:PlayUISound("click")
	DrawListing()
end
Page.PickCategory = PickCategory

-- an activity row's tick: a group ticks all of its activities, or unticks all when any is ticked
local function ActTick(d)
	if not (d and CanEdit()) then
		return false
	end
	if d.kind == "group" then
		local any = GroupTick(d) ~= nil
		for _, id in ipairs(d.ids) do
			D.acts[id] = not any
		end
	else
		D.acts[d.id] = not D.acts[d.id]
	end
	MarkDirty()
	DrawListing()
	return true
end
Page.ActTick = ActTick

local function ActFold(d)
	if d and d.kind == "group" and d.fold then
		D.folded[d.gid] = not D.folded[d.gid] or nil
		MelloUI:PlayUISound(D.folded[d.gid] and "menu_close" or "menu_open")
		DrawListing()
	end
end

-- the activities picked, in the game's order
local function PickedIds()
	local ids = {}
	for _, d in ipairs(C.actRows) do
		if d.kind == "act" and D.acts[d.id] then
			ids[#ids + 1] = d.id
		end
	end
	-- (an activity of a folded group is not among the rows: its tick kept all the same)
	local seen = {}
	for _, id in ipairs(ids) do
		seen[id] = true
	end
	for id, on in pairs(D.acts) do
		if on and not seen[id] then
			ids[#ids + 1] = id
		end
	end
	return ids
end
Page.PickedIds = PickedIds

-- List Self / List Group / Update (listed with nothing ticked: the listing removed, as the game's)
local function Post()
	if PostBlock() ~= nil or not D.dirty or NotNow() then
		return
	end
	local ids = PickedIds()
	local listed = Listed()
	local ok
	if listed and #ids == 0 then
		ok = LFG("RemoveListing")
	elseif listed then
		ok = LFG("UpdateListing", { activityIDs = ids, newPlayerFriendly = D.npw, voiceMode = D.voice })
		if ok ~= nil and D.cat then
			LFG("Search", D.cat, 0, 0, nil, false, nil, ids)
		end
	else
		ok = LFG("CreateListing", { activityIDs = ids, newPlayerFriendly = D.npw, generalPlaystyle = D.style,
			voiceMode = D.voice })
	end
	if #ids > 0 then
		Call(API("C_LFGListRoles", "SetRoles"), Roles())   -- (the game's SaveSoloRoles, on a listing made or updated)
	end
	D.posted = listed and #ids == 0 and "gone" or "posted"
	return ok
end
Page.Post = Post

-- Back (not listed: the categories again) / Delist
local function Back()
	if Listed() then
		if not CanEdit() or NotNow() then
			return
		end
		LFG("RemoveListing")
		D.posted = "gone"
		return
	end
	MelloUI:PlayUISound("click")
	SetCategory(nil)
	D.voice, D.dirty = VOICE.none, false
	DrawListing()
end
Page.Back = Back

-- the chips' lists
local function StyleMenu(from)
	local list = {}
	for i, s in ipairs(STYLES) do
		list[i] = { value = s[1], label = StyleName(s[1]) }
	end
	OpenMenu(896, L.STYLE_Y + L.CHIP_H + 4, 1180, Radio(list, D.style, function(v)
		D.style = v
		DrawListing()
	end), from)
end

local function VoiceMenu(from)
	local list = {}
	for i, v in ipairs(VOICE_ORDER) do
		list[i] = { value = v[1], label = G(v[2], v[3]) }
	end
	OpenMenu(896, L.VOICE_Y + L.CHIP_H + 4, 1180, Radio(list, D.voice, function(v)
		D.voice = v
		D.dirty = true
		DrawListing()
	end), from)
end

local function RoleMenu(from)
	local list = {}
	for _, key in ipairs({ "TANK", "HEALER", "DAMAGER" }) do
		list[#list + 1] = { value = key, label = G(key, ROLE_NAME[key == "TANK" and "tank" or key == "HEALER" and "healer"
			or "dps"][2]) }
	end
	local r = L.ROLE_CHIP
	OpenMenu(r[1], r[4] + 4, r[3] + 40, Radio(list, MyRole(), function(v)
		if NotNow() then
			return false
		end
		Global("UnitSetRole", "player", v)
	end), from)
end
Page.StyleMenu, Page.VoiceMenu, Page.RoleMenu = StyleMenu, VoiceMenu, RoleMenu

-- Show All Level Ranges turned (the cogs): the lists filtered again, the Browser's filters back to none (the game's)
local function ReFilter()
	local keep = {}
	for id, on in pairs(D.acts) do
		keep[id] = on
	end
	ReadCategories()
	if D.cat and CatOf(D.cat) then
		SetCategory(D.cat)
		for id in pairs(D.acts) do
			if keep[id] then
				D.acts[id] = true
			end
		end
	else
		SetCategory(nil)
	end
	D.browse.cat = 0
	wipe(D.browse.acts)
end
Page.ReFilter = ReFilter

local function OptionRows()
	return { { label = G("LFG_LIST_IGNORE_SUGGESTED_LEVEL", TEXT.showAll), kind = "check", ticked = ShowAll(),
		tip = Tr(TEXT.showAllTip), click = function(r)
			local db = Book.M and Book.M.db
			if not db then
				return false
			end
			db.gfShowAll = (not r.ticked) or nil
			r.ticked = ShowAll()
			ReFilter()
			Update()
		end } }
end

--------------------------------------------------------------------------------
-- Group Browser: the filters and the listings on the left, the picked listing as a notice on the right
--------------------------------------------------------------------------------

local B = D.browse

-- a result's info (nil when it is gone); the leader (LfgSearchResultPlayerInfo)
local function Result(id)
	local r = LFG("GetSearchResultInfo", id)
	return type(r) == "table" and r or nil
end

local function Leader(id)
	local r = LFG("GetSearchResultLeaderInfo", id)
	if type(r) ~= "table" then
		r = LFG("GetSearchResultPlayerInfo", id, 1)
	end
	return type(r) == "table" and r or nil
end

local function Counts(id)
	local r = LFG("GetSearchResultMemberCounts", id)
	return type(r) == "table" and r or {}
end

-- how many of a result's activities your listing has too
local function Matching(ids)
	local mine = EntryActivities()
	local n = 0
	if type(ids) == "table" and mine[1] then
		for _, id in ipairs(ids) do
			if Contains(mine, Safe.Value(id)) then
				n = n + 1
			end
		end
	end
	return n
end

-- a result kept by the filter's ticks (none ticked: all of them)
local function InFilter(ids)
	if not next(B.acts) or type(ids) ~= "table" then
		return true
	end
	for _, id in ipairs(ids) do
		if B.acts[Safe.Value(id)] then
			return true
		end
	end
	return false
end

-- the results in the game's order (its own sort, LFGBrowseUtil_SortSearchResults; a secret read keeps the order the
-- game sent) under Players and Groups, yours on top; the rows for the list (Book.Tree)
local function ReadResults()
	wipe(C.results)
	local total, list = LFG("GetFilteredSearchResults")
	B.total = Num(total) or 0
	if type(list) ~= "table" then
		return
	end
	local ids = {}
	for i, id in ipairs(list) do
		ids[i] = id
	end
	local sort = rawget(_G, "LFGBrowseUtil_SortSearchResults")
	if type(sort) == "function" then
		pcall(sort, ids)
	end
	local kind, n, k = nil, 0, 0
	for _, id in ipairs(ids) do
		local r = Result(id)
		if r then
			local self = Yes(r.hasSelf)
			local solo = (Num(r.numMembers) or 1) <= 1
			if not self and kind ~= (solo and "solo" or "group") then
				kind = solo and "solo" or "group"
				k = k + 1
				n = n + 1
				C.results[n] = { kind = "group", folds = true, collapsed = B.folded[k] or false, fold = k,
					name = solo and G("LFG_LIST_CATEGORY_SOLO_PLAYERS", TEXT.players) or G("LFG_LIST_CATEGORY_GROUPS", TEXT.groups),
					depth = 1, h = L.DIVIDER_H, bandH = 34, headX = 32, index = n }
			end
			if self or not B.folded[k] then
				n = n + 1
				C.results[n] = { kind = "res", id = id, self = self, solo = solo, name = "", depth = 1, h = L.RESULT_H,
					pick = not self and not Yes(r.isDelisted), index = n, inkX = 0, inkEnd = 10 }
			end
		end
	end
	if B.picked and not Result(B.picked) then
		B.picked = nil
	end
end
Page.ReadResults = ReadResults

-- the search (the player's click only: C_LFGList.Search is one of the calls the game holds back): the filter's
-- ticked activities, else every activity of the category
local function Search()
	if B.searching or (B.cat or 0) <= 0 or NotNow() then
		return false
	end
	local ids = {}
	for _, id in ipairs(B.order or {}) do
		if B.acts[id] then
			ids[#ids + 1] = id
		end
	end
	if #ids == 0 then
		ids = Filtered(B.cat)
	end
	LFG("Search", B.cat, 0, 0, nil, false, nil, ids)
	B.searching, B.failed, B.picked = true, false, nil
	wipe(C.results)
	MelloUI:PlayUISound("click")
	if Update then
		Update()
	end
	return true
end
Page.Search = Search

-- the Browser on your listing's activities (after your own List Self / Update, "Your Listing")
local function BrowseMine()
	local ids = EntryActivities()
	local i = ids[1] and Info(ids[1])
	if not i then
		return false
	end
	B.cat = Num(i.categoryID) or 0
	wipe(B.acts)
	B.order = {}
	for _, id in ipairs(ids) do
		B.acts[id] = true
		B.order[#B.order + 1] = id
	end
	return true
end
Page.BrowseMine = BrowseMine

-- the activity filter's rows: the free activities, each group (ticked when any of its are) and its activities under it
local function FilterRows()
	local rows = {}
	local cat = B.cat or 0
	if cat <= 0 then
		return rows
	end
	B.order = B.order or {}
	local function Act(id, indent)
		local i = Info(id)
		rows[#rows + 1] = { label = (indent and "   " or "") .. ActName(i), kind = "check", ticked = B.acts[id] and true or false,
			click = function(r)
				B.acts[id] = not B.acts[id] or nil
				if B.acts[id] and not Contains(B.order, id) then
					B.order[#B.order + 1] = id
				end
				r.ticked = B.acts[id] and true or false
			end }
	end
	local free = Filtered(cat, 0)
	for _, id in ipairs(free) do
		Act(id)
	end
	local groups = LFG("GetAvailableActivityGroups", cat)
	local list = {}
	if type(groups) == "table" then
		for _, gid in ipairs(groups) do
			local ids = Filtered(cat, gid)
			if #ids > 0 then
				local name, order = GroupInfo(gid)
				list[#list + 1] = { gid = gid, name = name, order = order, ids = ids }
			end
		end
	end
	table.sort(list, function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		end
		return a.name < b.name
	end)
	for _, g in ipairs(list) do
		local any = false
		for _, id in ipairs(g.ids) do
			any = any or B.acts[id] and true
		end
		rows[#rows + 1] = { label = g.name, kind = "check", ticked = any, click = function()
			local on = true
			for _, id in ipairs(g.ids) do
				if B.acts[id] then
					on = false
				end
			end
			for _, id in ipairs(g.ids) do
				B.acts[id] = on or nil
				if on and not Contains(B.order, id) then
					B.order[#B.order + 1] = id
				end
			end
			Search()
			CloseMenu()
		end }
		for _, id in ipairs(g.ids) do
			Act(id, true)
		end
	end
	return rows
end
Page.FilterRows = FilterRows

local function CategoryMenu(from)
	local list = {}
	local listed = Listed()
	if listed then
		list[1] = { value = -1, label = G("LFG_SELF_LISTING", TEXT.yourListing) }
	end
	for _, c in ipairs(C.cats) do
		list[#list + 1] = { value = c.id, label = c.name }
	end
	if #list == 0 then
		list[1] = { value = 0, label = G("LFG_TYPE_NONE", TEXT.none), dim = true }
	end
	local r = L.CAT_CHIP
	OpenMenu(r[1], r[4] + 4, r[1] + 280, Radio(list, B.cat, function(v)
		if v == -1 then
			BrowseMine()
		elseif v > 0 then
			B.cat = v
			wipe(B.acts)
			B.order = {}
		else
			return false
		end
		Search()
	end), from)
end

local function ActivityMenu(from)
	local rows = FilterRows()
	if #rows == 0 then
		return
	end
	local r = L.ACT_CHIP
	local cols = #rows > 14 and 2 or 1
	OpenMenu(cols > 1 and L.LX or r[1], r[4] + 4, cols > 1 and L.LX1 + 160 or r[3] + 60, rows, from, cols)
end
Page.CategoryMenu, Page.ActivityMenu = CategoryMenu, ActivityMenu

-- the filter's chips: the category's name, the activity filter's head
local function DrawFilters()
	local c = (B.cat or 0) > 0 and CatOf(B.cat)
	if (B.cat or 0) > 0 and not c then
		local info = LFG("GetLfgCategoryInfo", B.cat)
		c = { name = type(info) == "table" and Txt(info.name) or G("CATEGORY", TEXT.category) }
	end
	P.catChip.text:SetText(c and c.name or (#C.cats == 0 and not Listed()) and G("LFG_TYPE_NONE", TEXT.none)
		or G("CATEGORY", TEXT.category))
	local n, one = 0, nil
	for id in pairs(B.acts) do
		n = n + 1
		one = id
	end
	P.actChip.text:SetText(n == 0 and G("LFGBROWSE_ACTIVITY_HEADER_DEFAULT", TEXT.filterActivity)
		or n == 1 and ActName(Info(one)) or G("LFGBROWSE_ACTIVITY_HEADER", TEXT.activities):format(n))
	Book.Fit(P.actChip.text, U(L.ACT_CHIP[3] - L.ACT_CHIP[1] - 56))
	SetOff(P.actChip, c and true or false)
	SetOff(P.refresh, (B.cat or 0) > 0 and not B.searching, nil)
	P.refresh.icon:SetDesaturated((B.cat or 0) <= 0 or B.searching)
end

-- the picked listing as a notice: who leads, the comment, the members and their roles, voice chat, bosses down
local DrawNotice
do
	local function Member(i, info, lead)
		local m = P.members[i]
		local y = m.y
		m.crown:SetShown(lead)
		Book.Rect(m.crown, L.RX + 2, y + 3, L.RX + 18, y + 19)
		Book.Rect(m.cls, L.RX + 24, y + 1, L.RX + 46, y + 23)
		K.ClassIcon(m.cls, Safe.Value(info.classFilename))
		m.name:SetText(info.name)
		local r, g, b = K.NameInk(Safe.Value(info.classFilename))
		if r then
			m.name:SetTextColor(r, g, b)
		else
			Book.Ink(m.name, "title")
		end
		Book.Rect(m.name, L.RX + 52, y, L.RX + 166, y + 24)
		local level = Num(info.level)
		m.lvl:SetText(level and level > 0 and G("LEVEL_ABBR", "Lvl") .. " " .. level or "")
		Book.Rect(m.lvl, L.RX + 170, y, L.RX + 226, y + 24)
		m.class:SetText(info.className)
		Book.Rect(m.class, L.RX + 230, y, L.RX1 - 40, y + 24)
		local role = Safe.Value(info.assignedRole)
		local icon = ROLE_ICON[role]
		m.role:SetShown(icon ~= nil)
		if icon then
			W.Icon(m.role, icon)
		end
		Book.Rect(m.role, L.RX1 - 30, y + 1, L.RX1 - 8, y + 23)
		m:Show()
	end

	local function Quoted(s)
		local ok, q = pcall(string.format, G("LFG_LIST_COMMENT_FORMAT", "\"%s\""), s)
		return ok and q or s
	end

	function DrawNotice()
		local id = B.picked
		local r = id and Result(id)
		P.notice:SetShown(r ~= nil)
		P.pickListing:SetShown(r == nil)
		local leader = r and Leader(id)
		SetOff(P.send, r ~= nil and r.leaderName ~= nil)
		local inv = rawget(_G, "LFGBrowseUtil_GetInviteActionForResult")
		local fn
		if r and type(inv) == "function" then
			local ok, _, f = pcall(inv, id)
			fn = ok and f or nil
		end
		P.invite.inviteTo = fn and r.leaderName or nil
		SetOff(P.invite, fn ~= nil)
		SetOff(P.report, r ~= nil)
		if not r then
			P.nameR:SetText(Tr(TEXT.browse))
			return
		end
		local solo = (Num(r.numMembers) or 1) <= 1
		local name = r.leaderName
		if solo or name == nil then
			P.nameR:SetText(name or "")
		else
			local ok, s = pcall(string.format, Tr(TEXT.groupOf), name)
			P.nameR:SetText(ok and s or name)
		end
		local ids = type(r.activityIDs) == "table" and r.activityIDs or {}
		local match = Matching(ids)
		if #ids == 1 then
			P.noticeAct:SetText(ActName(Info(Safe.Value(ids[1]))))
		else
			P.noticeAct:SetText(match > 0 and G("LFGBROWSE_ACTIVITY_MATCHING_COUNT", TEXT.matching):format(match)
				or G("LFGBROWSE_ACTIVITY_COUNT", TEXT.activityCount):format(#ids))
		end
		Paint(P.noticeAct, match > 0 and INK.blue or INK.grey)
		local dead = Yes(r.isDelisted)
		local npw = not dead and Yes(r.newPlayerFriendly)
		P.noticeFlag:SetShown(dead or npw)
		P.noticeNew:SetShown(npw)
		if dead then
			P.noticeFlag:SetText(G("LFG_LIST_ENTRY_DELISTED", TEXT.delisted))
			Book.Ink(P.noticeFlag, "mark")
		elseif npw then
			P.noticeFlag:SetText(G("LFG_LIST_NEW_PLAYER_FRIENDLY_HEADER", TEXT.welcome))
			Paint(P.noticeFlag, INK.green)
		end
		-- the comment (the game's protected text: shown as it is, never read)
		local comment = r.comment
		local hasComment = comment ~= nil and not (type(comment) == "string" and comment == "")
		P.comment:SetShown(hasComment)
		if hasComment then
			P.comment:SetText(Quoted(comment))
		end
		local y = hasComment and L.MEMBERS_Y or L.COMMENT[2] + 8
		-- the members
		local n = Num(r.numMembers) or 1
		local counts = Counts(id)
		if solo then
			P.membersHead:SetText(G("LFG_LIST_TOOLTIP_MEMBERS_SIMPLE", TEXT.membersOne):format(n))
		else
			P.membersHead:SetText(G("LFG_LIST_TOOLTIP_MEMBERS", TEXT.members):format(n, Num(counts.TANK) or 0,
				Num(counts.HEALER) or 0, Num(counts.DAMAGER) or 0))
		end
		Book.Rect(P.membersHead, L.RX, y, L.RX1, y + 24)
		y = y + 30
		local shown = 0
		local most = n > 10 and 1 or min(n, L.MEMBERS_MAX)
		for i = 1, most do
			local info = i == 1 and leader or LFG("GetSearchResultPlayerInfo", id, i)
			if type(info) == "table" then
				shown = shown + 1
				P.members[shown].y = y
				Member(shown, info, (not solo) and (i == 1 or Yes(info.isLeader)))
				y = y + L.MEMBER_H
			end
		end
		for i = shown + 1, #P.members do
			P.members[i]:Hide()
		end
		P.moreMembers:SetShown(n > shown and not solo)
		if n > shown and not solo then
			P.moreMembers:SetText(Tr(TEXT.moreMembers):format(n - shown))
			Book.Rect(P.moreMembers, L.RX + 52, y, L.RX1, y + 22)
			y = y + 24
		end
		-- (the game's line paints the mode in its highlight white: inked, as the sketch's)
		local voice = G("VOICE_CHAT_MODE_FORMAT", TEXT.voiceFormat):format(VoiceName(Num(r.voiceMode) or VOICE.none))
		local QI = MelloUI.QuestInk
		P.voiceLine:SetText(QI and QI.InkCodes and QI.InkCodes(voice) or voice)
		Book.Rect(P.voiceLine, L.RX, y + 2, L.RX1, y + 26)
		y = y + 34
		-- the activities (more than one: each, yours in blue), the bosses already down (one activity)
		local lines = {}
		if #ids > 1 then
			local mine = EntryActivities()
			for _, a in ipairs(ids) do
				a = Safe.Value(a)
				local nm = ActName(Info(a))
				lines[#lines + 1] = Contains(mine, a) and ("|cff144696" .. nm .. "|r") or nm
			end
		end
		P.noticeActs:SetShown(#lines > 0)
		if #lines > 0 then
			P.noticeActs:SetText(table.concat(lines, "\n"))
			Book.Rect(P.noticeActs, L.RX + 8, y, L.RX1, L.FOOT_Y - 8)
			y = y + 20 * #lines + 8
		end
		local bosses = #ids == 1 and LFG("GetSearchResultEncounterInfo", id) or nil
		local hasBosses = type(bosses) == "table" and #bosses > 0 and y < L.FOOT_Y - 60
		P.ruleN:SetShown(hasBosses)
		P.bossHead:SetShown(hasBosses)
		P.bosses:SetShown(hasBosses)
		if hasBosses then
			Book.Rect(P.ruleN, L.RX + 16, y - 4, L.RX1 - 16, y - 2)
			P.bossHead:SetText(G("LFG_LIST_BOSSES_DEFEATED", TEXT.bosses))
			Book.Rect(P.bossHead, L.RX, y + 6, L.RX1, y + 30)
			local names = {}
			for i, b in ipairs(bosses) do
				names[i] = Txt(b) or ""
			end
			P.bosses:SetText(table.concat(names, "\n"))
			Book.Rect(P.bosses, L.RX + 10, y + 34, L.RX1, L.FOOT_Y - 8)
		end
	end
end
Page.DrawNotice = function()
	DrawNotice()
end

-- a result row (Book.Tree's extras): the crown, class circle, name, level and marks; the activity and playstyle under
-- them; on the right the comment, the roles or the role counts (the game's best display); yours its Delist mark
local ResultSpec = {}
do
	local function Extras(r)
		local c = r.content
		r.crown = Texture(c, "ARTWORK", 1)
		r.crown:SetTexture(L.CROWN)
		r.cls = Texture(c, "ARTWORK", 1)
		r.nm = K.Text(c, "GameFontHighlight", "ink")
		r.lvl = K.Text(c, "GameFontHighlightSmall", "ink")
		r.npw = Texture(c, "ARTWORK", 1)
		Atlas(r.npw, "newplayerchat-chaticon-newcomer")
		r.discord = Texture(c, "ARTWORK", 1)
		Atlas(r.discord, "UI-ChatIcon-Discord")
		r.line = K.Text(c, "GameFontHighlightSmall", "ink")
		r.right = K.Text(c, "GameFontHighlightSmall", "ink", "RIGHT")
		r.comment = K.Italic(c)
		r.comment:SetJustifyH("RIGHT")
		r.comment:SetJustifyV("MIDDLE")
		r.comment:SetWordWrap(false)
		r.icons, r.nums = {}, {}
		for i = 1, 5 do
			r.icons[i] = Texture(c, "ARTWORK", 1)
			r.nums[i] = K.Text(c, "GameFontNormalSmall", "ink", "RIGHT")
		end
		r.delist = CreateFrame("Button", nil, r)
		r.delist:SetFrameLevel(r:GetFrameLevel() + 3)
		r.delist.t = Texture(r.delist, "ARTWORK", 2)
		r.delist.t:SetAllPoints()
		r.delist.t:SetTexture(L.FLY)
		local s = L.NO_SIGN
		r.delist.t:SetTexCoord(s[1] / L.FLY_W, s[3] / L.FLY_W, s[2] / L.FLY_W, s[4] / L.FLY_W)
		r.delist:SetScript("OnClick", function()
			if NotNow() then
				return
			end
			LFG("RemoveListing")
			D.posted = "gone"
		end)
		Book.Tip(r.delist, G("UNLIST_MY_GROUP", TEXT.delistTip))
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	end

	local function HideExtras(r)
		for _, t in ipairs({ r.crown, r.cls, r.nm, r.lvl, r.npw, r.discord, r.line, r.right, r.comment, r.delist }) do
			t:Hide()
		end
		for i = 1, 5 do
			r.icons[i]:Hide()
			r.nums[i]:Hide()
		end
	end

	-- the right side: up to five icons from the right end `x1` (role pictures or class circles), counts before them
	local function Icons(r, list, x1, dim, withNums)
		local x = x1
		for i = 1, 5 do
			local it = list[i]
			r.icons[i]:SetShown(it ~= nil)
			r.nums[i]:SetShown(it ~= nil and withNums or false)
			if it then
				if withNums then
					r.nums[i]:SetText(it.n)
					Book.Ink(r.nums[i], dim and "faded" or "text")
					Book.Rect(r.nums[i], x - 26, 0, x, 28, r.content)
					x = x - 28
				end
				if it.file then
					K.ClassIcon(r.icons[i], it.file)
				elseif it.atlas then
					r.icons[i]:SetTexCoord(0, 1, 0, 1)
					Atlas(r.icons[i], it.atlas)
				else
					W.Icon(r.icons[i], it.icon)
				end
				r.icons[i]:SetDesaturated(dim)
				r.icons[i]:SetAlpha(dim and 0.5 or (withNums and 0.85 or 1))
				Book.Rect(r.icons[i], x - 18, 5, x, 23, r.content)
				x = x - (withNums and 26 or 21)
			end
		end
		return x
	end

	local function DrawExtras(r, d)
		if d.kind ~= "res" then
			HideExtras(r)
			return
		end
		local id = d.id
		local info = Result(id)
		if not info then
			HideExtras(r)
			return
		end
		local RW = L.RESULTS.w
		local c = r.content
		local leader = Leader(id)
		local file = leader and Safe.Value(leader.classFilename)
		local dead = Yes(info.isDelisted)
		local ids = type(info.activityIDs) == "table" and info.activityIDs or {}
		local grey = dead or not InFilter(ids)
		local solo = (Num(info.numMembers) or 1) <= 1
		r.crown:SetShown(not solo)
		Book.Rect(r.crown, 0, 4, 16, 20, c)
		r.cls:Show()
		Book.Rect(r.cls, 6, 11, 30, 35, c)
		K.ClassIcon(r.cls, file)
		r.cls:SetDesaturated(grey)
		r.nm:Show()
		r.nm:SetText(info.leaderName or "")
		local ir, ig, ib = K.NameInk(file)
		if grey or not ir then
			Book.Ink(r.nm, grey and "faded" or "title")
		else
			r.nm:SetTextColor(ir, ig, ib)
		end
		Book.Rect(r.nm, 40, 0, 220, 28, c)
		local nw = min(K.Width(r.nm), 180)
		local x = 40 + nw + 8
		local level = leader and Num(leader.level)
		r.lvl:SetShown(level ~= nil and level > 0)
		if level and level > 0 then
			r.lvl:SetText(Tr(TEXT.lvl):format(level))
			Book.Ink(r.lvl, "faded")
			Book.Rect(r.lvl, x, 0, x + 60, 28, c)
			x = x + min(K.Width(r.lvl), 56) + 6
		end
		local npw = Yes(info.newPlayerFriendly)
		r.npw:SetShown(npw)
		if npw then
			Book.Rect(r.npw, x, 6, x + 15, 21, c)
			x = x + 20
		end
		local discord = Num(info.voiceMode) == VOICE.discord
		r.discord:SetShown(discord)
		if discord then
			Book.Rect(r.discord, x, 5, x + 18, 23, c)
			x = x + 22
		end
		-- the activity line
		local match = Matching(ids)
		local text
		if d.self then
			text = G("LFG_SELF_LISTING", TEXT.yourListing)
			Paint(r.line, INK.green)
		else
			if #ids == 1 then
				text = ActName(Info(Safe.Value(ids[1])))
			else
				text = match > 0 and G("LFGBROWSE_ACTIVITY_MATCHING_COUNT", TEXT.matching):format(match)
					or G("LFGBROWSE_ACTIVITY_COUNT", TEXT.activityCount):format(#ids)
			end
			Paint(r.line, (match > 0 and not grey) and INK.blue or INK.grey)
		end
		local style = not d.self and not dead and Num(info.generalPlaystyle)
		local styleText = style and StyleName(style) or ""
		if dead then
			text = text .. "  -  " .. G("LFG_LIST_ENTRY_DELISTED", "delisted")
		elseif styleText ~= "" then
			text = text .. "  -  |cff22601e" .. styleText .. "|r"
		end
		r.line:Show()
		r.line:SetText(text)
		Book.Rect(r.line, 40, 24, RW - 10, 46, c)
		-- the right side
		local x1 = RW - 6
		r.delist:SetShown(d.self and CanEdit())
		if d.self then
			Book.Rect(r.delist, RW - 30, 10, RW - 8, 32, r)
			x1 = RW - 40
		end
		r.comment:Hide()
		r.right:Hide()
		for i = 1, 5 do
			r.icons[i]:Hide()
			r.nums[i]:Hide()
		end
		local best, most = nil, 0
		local fn = rawget(_G, "LFGBrowseUtil_GetBestDisplayTypeForActivityIDs")
		if type(fn) == "function" then
			local ok, b, m = pcall(fn, ids)
			if ok then
				best, most = b, Num(m) or 0
			end
		end
		local comment = info.comment
		if best == DISPLAY.comment and comment ~= nil and not (type(comment) == "string" and comment == "") then
			r.comment:Show()
			local ok, q = pcall(string.format, G("LFG_LIST_COMMENT_FORMAT", "\"%s\""), comment)
			r.comment:SetText(ok and q or comment)
			Book.Rect(r.comment, max(x + 4, RW - 230), 2, x1, 26, c)
		elseif solo then
			local roles = leader and leader.lfgRoles
			local list = {}
			if type(roles) == "table" then
				for _, k in ipairs(ROLE_KEYS) do
					if Yes(roles[k]) then
						list[#list + 1] = { icon = ROLE_ICON[k] }
					end
				end
			end
			if #list > 0 then
				-- (icons laid right to left)
				local rev = {}
				for i = #list, 1, -1 do
					rev[#rev + 1] = list[i]
				end
				local left = Icons(r, rev, x1, grey)
				r.right:Show()
				r.right:SetText(G("LFG_TOOLTIP_ROLES", TEXT.roles))
				Book.Ink(r.right, "faded")
				Book.Rect(r.right, left - 80, 0, left - 2, 28, c)
			end
		elseif best == DISPLAY.roleCount then
			local counts = Counts(id)
			Icons(r, { { icon = ROLE_ICON.DAMAGER, n = Num(counts.DAMAGER) or 0 }, { icon = ROLE_ICON.HEALER,
				n = Num(counts.HEALER) or 0 }, { icon = ROLE_ICON.TANK, n = Num(counts.TANK) or 0 } }, x1, grey, true)
		elseif best == DISPLAY.roleEnum or best == DISPLAY.classEnum then
			local list = {}
			local n = Num(info.numMembers) or 0
			for i = 1, min(n, 5) do
				local p = i == 1 and leader or LFG("GetSearchResultPlayerInfo", id, i)
				if type(p) == "table" then
					list[#list + 1] = best == DISPLAY.classEnum and { file = Safe.Value(p.classFilename), order = i }
						or { icon = ROLE_ICON[Safe.Value(p.assignedRole)] or "role_damage",
							order = ({ TANK = 1, HEALER = 2, DAMAGER = 3 })[Safe.Value(p.assignedRole)] or 4 }
				end
			end
			table.sort(list, function(a, b)
				return a.order < b.order
			end)
			for _ = #list + 1, min(max(most, n), 5) do
				list[#list + 1] = { atlas = "groupfinder-icon-emptyslot", order = 9 }
			end
			local rev = {}
			for i = #list, 1, -1 do
				rev[#rev + 1] = list[i]
			end
			Icons(r, rev, x1, grey)
		elseif best == DISPLAY.playerCount then
			Icons(r, { { atlas = "groupfinder-waitdot", n = Num(info.numMembers) or 0 } }, x1, grey, true)
		end
	end

	local function Tip(row)
		local d = row.data
		local info = d and d.kind == "res" and Result(d.id)
		if not info then
			return
		end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(info.leaderName or "")
		if Yes(info.isDelisted) then
			Book.TipLine(G("LFG_LIST_ENTRY_DELISTED", TEXT.delisted), "RED_FONT_COLOR")
		elseif Yes(info.newPlayerFriendly) then
			Book.TipLine(G("LFG_LIST_NEW_PLAYER_FRIENDLY_HEADER", TEXT.welcome), "GREEN_FONT_COLOR")
		end
		local ids = type(info.activityIDs) == "table" and info.activityIDs or {}
		local mine = EntryActivities()
		for _, a in ipairs(ids) do
			a = Safe.Value(a)
			Book.TipLine(ActName(Info(a)), Contains(mine, a) and "LIGHTBLUE_FONT_COLOR" or "GRAY_FONT_COLOR")
		end
		GameTooltip:Show()
	end

	local function Leave()
		GameTooltip_Hide()
	end

	local RowMenu
	local function Pick(d, row)
		if not (d and d.kind == "res" and d.pick) then
			return
		end
		local right = K.Clicked() == "RightButton"
		if right then
			B.picked = d.id
		else
			B.picked = B.picked ~= d.id and d.id or nil
		end
		MelloUI:PlayUISound("click")
		DrawNotice()
		if right then
			RowMenu(d.id, row)
		end
	end

	-- the row's menu (the game's right click): Send Message, Group Invite, Report Group, Report Advertisement
	function RowMenu(id, from)
		local r = Result(id)
		if not r then
			return
		end
		local name = r.leaderName
		local inv = rawget(_G, "LFGBrowseUtil_GetInviteActionForResult")
		local fn
		if type(inv) == "function" then
			local ok, _, f = pcall(inv, id)
			fn = ok and f or nil
		end
		local y = from and from.y and (L.RESULTS.y + from.y + L.RESULT_H) or L.RESULTS.y
		OpenMenu(L.LX + 160, min(y, 700), L.LX1 + 80, {
			{ label = G("SEND_MESSAGE", TEXT.sendMessage), kind = "do", dim = name == nil, click = function()
				K.Whisper(name)
				CloseMenu()
			end },
			{ label = G("GROUP_INVITE", TEXT.groupInvite), kind = "do", dim = fn == nil, click = function()
				if NotNow() then
					return false
				end
				Call(API("C_PartyInfo", "InviteUnit"), name)
				CloseMenu()
			end },
			{ label = G("LFG_LIST_REPORT_GROUP_FOR", TEXT.reportGroup), kind = "do", click = function()
				Page.ReportListing(id, name)
				CloseMenu()
			end },
			{ label = G("REPORT_GROUP_FINDER_ADVERTISEMENT", TEXT.reportAd), kind = "do", click = function()
				Page.ReportAd(id, name)
				CloseMenu()
			end } }, from)
	end
	Page.RowMenu = RowMenu

	ResultSpec.Extras, ResultSpec.DrawExtras, ResultSpec.Tip, ResultSpec.Leave, ResultSpec.Pick = Extras, DrawExtras, Tip,
		Leave, Pick
end

function Page.ReportListing(id, name)
	if InCombatLockdown() then
		return
	end
	Global("LFGBrowseUtil_ReportListing", id, name)
end

function Page.ReportAd(id, name)
	if NotNow() then
		return
	end
	Global("LFGBrowseUtil_ReportAdvertisement", id, name)
end

local function DrawBrowse()
	if not P.browse then
		return
	end
	DrawFilters()
	results.Draw()
	local empty = #C.results == 0
	P.searching:SetShown(B.searching and true or false)
	P.noResults:SetShown(empty and not B.searching)
	P.noResults:SetText(B.failed and G("LFG_LIST_SEARCH_FAILED", TEXT.failed) or G("LFG_LIST_NO_RESULTS_FOUND", TEXT.noResults))
	DrawNotice()
end
Page.DrawBrowse = DrawBrowse

--------------------------------------------------------------------------------
-- Who List: the search in the banner, the filters and sort plates over the people on the left, the picked person's
-- page on the right
--------------------------------------------------------------------------------

local WH = D.who
local SORT_MODE = { name = "WHO_SORT_NAME", class = "WHO_SORT_CLASS", level = "WHO_SORT_LEVEL" }

local function SortMode(key)
	local v = rawget(_G, SORT_MODE[key])
	return type(v) == "string" and v or key
end

local function ClassIDs()
	local ids = Call(API("C_SpecializationInfo", "GetAllClassIDs"))
	if type(ids) == "table" then
		return ids
	end
	ids = {}
	for i = 1, Num(Global("GetNumClasses")) or 0 do
		ids[#ids + 1] = i
	end
	return ids
end

local function RaceFilters()
	local r = Friends("GetWhoRaceFilters")
	return type(r) == "table" and r or {}
end

-- the world map of where you are (the game's top map for its zone list)
local function TopMap()
	local map = Num(Call(API("C_Map", "GetBestMapForUnit"), "player")) or Num(Call(API("C_Map", "GetFallbackWorldMapID")))
	local util = rawget(_G, "MapUtil")
	local E = rawget(_G, "Enum")
	local world = E and E.UIMapType and E.UIMapType.World
	if not (map and util and util.GetMapParentInfo and world) then
		return nil
	end
	local info = Call(util.GetMapParentInfo, map, world, true)
	return type(info) == "table" and Num(info.mapID) or nil
end

local function Children(map)
	local list = Call(API("C_Map", "GetMapChildrenInfo"), map)
	local out = {}
	if type(list) ~= "table" then
		return out
	end
	local valid = API("C_Map", "IsMapValidForNavBarDropdown")
	for _, m in ipairs(list) do
		local id = Num(m.mapID)
		if id and Yes(Call(valid, id)) then
			out[#out + 1] = { id = id, name = Txt(m.name) or "" }
		end
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

local function HasKids(map)
	return #Children(map) > 0
end

-- every zone (a map with no pickable maps under it) under map: on, or off
local function SetZones(map, on)
	for _, m in ipairs(Children(map)) do
		if HasKids(m.id) then
			SetZones(m.id, on)
		else
			WH.mapsOn[m.id] = on or nil
		end
	end
end

-- (the game ticks every zone the first time its zone list is made)
local function DefaultZones()
	if WH.mapsSet then
		return
	end
	local top = TopMap()
	if top then
		SetZones(top, true)
	end
	WH.mapsSet = true
end

local function WhoFilters()
	local f = { classIDs = {}, raceIDs = {}, uiMapIDs = {} }
	for id in pairs(WH.classOff) do
		f.classIDs[#f.classIDs + 1] = id
	end
	for id in pairs(WH.raceOff) do
		f.raceIDs[#f.raceIDs + 1] = id
	end
	for id in pairs(WH.mapsOn) do
		f.uiMapIDs[#f.uiMapIDs + 1] = id
	end
	return f
end
Page.WhoFilters = WhoFilters

-- the who search (the player's Enter or click only: C_FriendList.SendWho is one of the calls the game holds back)
local function WhoSearch(text)
	if NotNow() then
		return false
	end
	local E = rawget(_G, "Enum")
	local origin = E and E.SocialWhoOrigin and E.SocialWhoOrigin.Social or 1
	Friends("SendWho", text or "", origin, WhoFilters())
	WH.text = text
	return true
end
Page.WhoSearch = WhoSearch

-- the people the last search found (C_FriendList.GetWhoInfo), the rows for the list (Book.Tree)
local function ReadWho()
	wipe(C.whoRows)
	local shown, total = Friends("GetNumWhoResults")
	shown, total = Num(shown) or 0, Num(total) or 0
	WH.total, WH.shown = total, shown
	local keep
	for i = 1, min(shown, MAX_WHOS) do
		local w = Friends("GetWhoInfo", i)
		if type(w) == "table" then
			local n = #C.whoRows + 1
			C.whoRows[n] = { kind = "who", w = w, index = n, pick = true, depth = 1, h = L.WHO_H, name = "", inkX = 0,
				inkEnd = 10 }
			if WH.pickedName and Txt(w.fullName) == WH.pickedName then
				keep = n
			end
		end
	end
	WH.picked = keep
end
Page.ReadWho = ReadWho

local function Person()
	local d = WH.picked and C.whoRows[WH.picked]
	return d and d.w or nil
end
Page.Person = Person

local function PersonName()
	local w = Person()
	return w and Txt(w.fullName) or nil
end

local targetLine = ""
local function ArmTarget()
	local name = PersonName()
	targetLine = name and name ~= "" and ("/targetexact " .. name) or ""
	if InCombatLockdown() or not P.person.target then
		return
	end
	local cover = Book.CoverOf and Book.CoverOf(P.person.target)
	if cover then
		cover:SetAttribute("macrotext", targetLine)
	end
end

-- the person's GUID where the game can find them (target, mouseover, focus, the group, the nameplates): a report needs it
local function GuidOf(name)
	if not name then
		return nil
	end
	local units = { "target", "mouseover", "focus" }
	for i = 1, 4 do
		units[#units + 1] = "party" .. i
	end
	for i = 1, 40 do
		units[#units + 1] = "raid" .. i
		units[#units + 1] = "nameplate" .. i
	end
	for _, u in ipairs(units) do
		if UnitExists(u) and UnitIsPlayer(u) then
			local full = Txt(Call(rawget(_G, "GetUnitName"), u, true))
			local short = Txt((UnitName(u)))
			if full == name or short == name then
				local guid = Safe.Value(UnitGUID(u))
				if type(guid) == "string" then
					return guid
				end
			end
		end
	end
	return nil
end
Page.GuidOf = GuidOf

local function IsFriend(name)
	return name and Friends("GetFriendInfo", name) ~= nil or false
end

local function IsIgnored(name)
	return name and Yes(Friends("IsIgnored", name)) or false
end

-- the person page's buttons, each the player's click
local PERSON = {}
do
	function PERSON.whisper(name)
		K.Whisper(name)
	end

	function PERSON.invite(name)
		if NotNow() then
			return
		end
		Call(API("C_PartyInfo", "InviteUnit"), name)
	end

	function PERSON.friend(name)
		if IsFriend(name) then
			Friends("RemoveFriend", name)
		else
			Friends("AddFriend", name)
		end
		C_Timer.After(0.3, function()
			if Page.DrawPerson then
				Page.DrawPerson()
			end
		end)
	end

	function PERSON.ignore(name)
		if IsIgnored(name) then
			Friends("DelIgnore", name)
		else
			Friends("AddIgnore", name)
		end
		C_Timer.After(0.3, function()
			if Page.DrawPerson then
				Page.DrawPerson()
			end
		end)
	end

	function PERSON.copy(name)
		if NotNow() then
			return
		end
		local ok = pcall(rawget(_G, "CopyToClipboard") or error, name)
		if ok then
			UIErrorsFrame:AddMessage(Tr(TEXT.copied):format(name), 1, 0.82, 0)
		end
	end

	function PERSON.report(name)
		local guid = GuidOf(name)
		local info, loc = rawget(_G, "ReportInfo"), rawget(_G, "PlayerLocation")
		local frame = rawget(_G, "ReportFrame")
		local E = rawget(_G, "Enum")
		if not (guid and info and loc and frame and E and E.ReportType) or InCombatLockdown() then
			UIErrorsFrame:AddMessage(Tr(TEXT.noReport), 1, 0.1, 0.1)
			return
		end
		pcall(function()
			local r = info:CreateReportInfoFromType(E.ReportType.InWorld)
			frame:InitiateReport(r, name, loc:CreateFromGUID(guid))
		end)
	end
end
Page.PERSON = PERSON

local DrawPerson
function DrawPerson()
	if not P.who then
		return
	end
	local w = Person()
	P.personPart:SetShown(w ~= nil)
	P.pickPerson:SetShown(w == nil and #C.whoRows > 0)
	P.pickPerson:SetText(Tr(TEXT.pickPerson))
	ArmTarget()
	if not w then
		P.nameR:SetText(Tr(TEXT.who))
		return
	end
	local name = Txt(w.fullName) or ""
	P.nameR:SetText(name)
	local line = G("LFG_WHO_LEVEL", "Level %d"):format(Num(w.level) or 0) .. " " .. (Txt(w.raceStr) or "") .. " "
		.. (Txt(w.classStr) or "")
	P.personLine:SetText(line)
	local lw = min(K.Width(P.personLine), L.RX1 - L.RX - 60)
	local cx = (L.RX + L.RX1) / 2 + 14
	Book.Rect(P.personCls, cx - lw / 2 - 32, L.NOTICE_ACT - 12, cx - lw / 2 - 8, L.NOTICE_ACT + 12)
	K.ClassIcon(P.personCls, Txt(w.filename))
	P.zoneVal:SetText(Txt(w.area) or "")
	local guild = Txt(w.fullGuildName) or ""
	P.guildVal:SetText(guild ~= "" and guild or "-")
	local b = P.person
	b.friend.text:SetText(IsFriend(name) and G("REMOVE_FRIEND", TEXT.removeFriend) or G("ADD_FRIEND", TEXT.addFriend))
	b.ignore.text:SetText(IsIgnored(name) and Tr(TEXT.unignore) or G("IGNORE", TEXT.ignore))
	local me = Txt((UnitName("player")))
	local self = name == me or name == Txt(Call(rawget(_G, "GetUnitName"), "player", true))
	for _, key in ipairs({ "whisper", "invite", "friend", "ignore" }) do
		SetOff(b[key], not self)
	end
	SetOff(b.report, not self and GuidOf(name) ~= nil, Tr(TEXT.noReport))
end
Page.DrawPerson = DrawPerson

-- the class / race / zone lists (Check All and Uncheck All keep the tray open, as the game's)
local function ClassRows()
	local rows = { { label = G("CHECK_ALL", TEXT.checkAll), kind = "do", click = function()
		wipe(WH.classOff)
	end }, { label = G("UNCHECK_ALL", TEXT.uncheckAll), kind = "do", click = function()
		for _, id in ipairs(ClassIDs()) do
			WH.classOff[id] = true
		end
	end } }
	for _, id in ipairs(ClassIDs()) do
		local name = Txt((Global("GetClassInfo", id)))
		if name then
			rows[#rows + 1] = { label = name, kind = "check", ticked = not WH.classOff[id], click = function(r)
				WH.classOff[id] = not WH.classOff[id] or nil
				r.ticked = not WH.classOff[id]
			end }
		end
	end
	return rows
end

local function RaceRows()
	local rows = { { label = G("CHECK_ALL", TEXT.checkAll), kind = "do", click = function()
		wipe(WH.raceOff)
	end }, { label = G("UNCHECK_ALL", TEXT.uncheckAll), kind = "do", click = function()
		for _, r in ipairs(RaceFilters()) do
			local id = Num(r.ID)
			if id then
				WH.raceOff[id] = true
			end
		end
	end } }
	for _, r in ipairs(RaceFilters()) do
		local id = Num(r.ID)
		if id then
			rows[#rows + 1] = { label = Txt(r.name) or "", kind = "check", ticked = not WH.raceOff[id], click = function(row)
				WH.raceOff[id] = not WH.raceOff[id] or nil
				row.ticked = not WH.raceOff[id]
			end }
		end
	end
	return rows
end

-- the zones: the maps under your world, a map with zones under it a line that opens them (Back goes up again)
local ZoneMenu
local function ZoneRows()
	DefaultZones()
	local top = TopMap()
	local at = WH.mapAt and WH.mapAt[#WH.mapAt] or top
	local rows = {}
	if not at then
		return rows
	end
	if WH.mapAt and #WH.mapAt > 0 then
		rows[1] = { label = "< " .. G("BACK", TEXT.back), kind = "do", click = function()
			table.remove(WH.mapAt)
			ZoneMenu()
			return false
		end }
	end
	rows[#rows + 1] = { label = G("CHECK_ALL", TEXT.checkAll), kind = "do", click = function()
		SetZones(top, true)
	end }
	rows[#rows + 1] = { label = G("UNCHECK_ALL", TEXT.uncheckAll), kind = "do", click = function()
		SetZones(top, false)
	end }
	for _, m in ipairs(Children(at)) do
		if HasKids(m.id) then
			rows[#rows + 1] = { label = m.name .. "  >", kind = "do", click = function()
				WH.mapAt = WH.mapAt or {}
				WH.mapAt[#WH.mapAt + 1] = m.id
				ZoneMenu()
				return false
			end }
		else
			rows[#rows + 1] = { label = m.name, kind = "check", ticked = WH.mapsOn[m.id] and true or false, click = function(r)
				WH.mapsOn[m.id] = not WH.mapsOn[m.id] or nil
				r.ticked = WH.mapsOn[m.id] and true or false
			end }
		end
	end
	return rows
end

local CHIP_ROWS = { ClassRows, RaceRows, ZoneRows }
local function ChipMenu(i, from)
	local rows = CHIP_ROWS[i]()
	local cols = #rows > 24 and 4 or #rows > 16 and 3 or #rows > 8 and 2 or 1
	-- (under its own chip; a wide one moved left until it stays on the page)
	local x0 = max(L.WHO_CHIPS[1], min(L.WHO_CHIPS[i], L.LX1 - 230 * cols))
	OpenMenu(x0, L.WHO_CHIP_Y[2] + 4, x0 + 230 * cols, rows, from or P.whoChips[i], cols)
end
Page.ChipMenu = ChipMenu

function ZoneMenu()
	ChipMenu(3, menu.from)
end

-- a sort plate: the same one again turns the order, another sorts by it (C_FriendList.SortWho)
local function SortBy(key)
	if WH.sort == key then
		WH.asc = not WH.asc
		Friends("SortWho", SortMode(key), WH.asc)
	else
		WH.sort, WH.asc = key, true
		Friends("SortWho", SortMode(key))
	end
	MelloUI:PlayUISound("click")
	Update()   -- (the plate lit at once; the list again on the game's answer)
end
Page.SortBy = SortBy

local function DrawWho()
	if not P.who then
		return
	end
	local total = WH.total or 0
	local found = G("WHO_FRAME_TOTAL_TEMPLATE", TEXT.found):format(total)
	if total > MAX_WHOS then
		found = found .. " " .. G("WHO_FRAME_SHOWN_TEMPLATE", TEXT.shown):format(MAX_WHOS)
	end
	P.subL:SetText(found)
	for _, b in ipairs(P.sort) do
		local on = b.key == WH.sort
		b:SetPicked(on)
		b.arrow:SetShown(on)
		if on then
			b.arrow:SetTexCoord(0, 1, WH.asc and 1 or 0, WH.asc and 0 or 1)
		end
	end
	people.Draw()
	P.whoEmpty:SetShown(#C.whoRows == 0)
	DrawPerson()
end
Page.DrawWho = DrawWho

-- a person row (Book.Tree's extras): the class circle, the name in its class ink, the guild; level, race, class and
-- zone under them; the invite button at the right end
local WhoSpec = {}
do
	local function Invite_OnClick(self)
		local d = self:GetParent().data
		local name = d and d.w and Txt(d.w.fullName)
		if name and not NotNow() then
			MelloUI:PlayUISound("click")
			Call(API("C_PartyInfo", "InviteUnit"), name)
		end
	end

	local function Extras(r)
		local c = r.content
		r.cls = Texture(c, "ARTWORK", 1)
		r.nm = K.Text(c, "GameFontHighlight", "ink")
		r.guild = K.Text(c, "GameFontHighlightSmall", "ink", "RIGHT")
		r.under = K.Text(c, "GameFontHighlightSmall", "ink")
		r.inv = CreateFrame("Button", nil, r)
		r.inv:SetFrameLevel(r:GetFrameLevel() + 3)
		r.inv.t = Texture(r.inv, "ARTWORK", 2)
		r.inv.t:SetAllPoints()
		W.Icon(r.inv.t, "btn_invite")
		r.inv.lit = r.inv:CreateTexture(nil, "HIGHLIGHT")
		r.inv.lit:SetAllPoints()
		r.inv.lit:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
		r.inv.lit:SetBlendMode("ADD")
		Perf.SetScript(r.inv, "OnClick", Invite_OnClick)
		Book.Tip(r.inv, G("WHO_PARTY_BUTTON_TOOLTIP", TEXT.inviteTip))
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	end

	local function DrawExtras(r, d, sel)
		local w = d.w
		local c = r.content
		local RW = L.WHO.w
		Book.Rect(r.cls, 4, 10, 30, 36, c)
		K.ClassIcon(r.cls, Txt(w.filename))
		r.nm:SetText(Txt(w.fullName) or "")
		local ir, ig, ib = K.NameInk(Txt(w.filename))
		if ir then
			r.nm:SetTextColor(ir, ig, ib)
		else
			Book.Ink(r.nm, "title")
		end
		Book.Rect(r.nm, 40, 0, RW - 200, 28, c)
		local guild = Txt(w.fullGuildName) or ""
		r.guild:SetText(guild ~= "" and ("<" .. guild .. ">") or "")
		Book.Rect(r.guild, RW - 200, 0, RW - 40, 28, c)
		Book.Ink(r.guild, d.index == sel and "text" or "faded")
		r.under:SetText(G("LFG_WHO_LEVEL", "Level %d"):format(Num(w.level) or 0) .. " " .. (Txt(w.raceStr) or "") .. " "
			.. (Txt(w.classStr) or "") .. "  -  " .. (Txt(w.area) or ""))
		Book.Rect(r.under, 40, 24, RW - 40, 46, c)
		Book.Ink(r.under, d.index == sel and "text" or "faded")
		Book.Rect(r.inv, RW - 32, 10, RW - 4, 38, r)
	end

	local function Tip(row)
		local d = row.data
		local w = d and d.w
		if not w then
			return
		end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(Txt(w.fullName) or "")
		Book.TipLine(G("WHO_LIST_LEVEL_TOOLTIP", "Level %d"):format(Num(w.level) or 0))
		Book.TipLine(Txt(w.area) or "")
		GameTooltip:Show()
	end

	local function Leave()
		GameTooltip_Hide()
	end

	local function Pick(d, row)
		if not (d and d.w) then
			return
		end
		WH.picked = d.index
		WH.pickedName = Txt(d.w.fullName)
		MelloUI:PlayUISound("click")
		DrawPerson()
		if K.Clicked() == "RightButton" then
			Page.PersonMenu(row)
		end
	end
	WhoSpec.Extras, WhoSpec.DrawExtras, WhoSpec.Tip, WhoSpec.Leave, WhoSpec.Pick = Extras, DrawExtras, Tip, Leave, Pick
end

-- a person's menu (the row's right click): the person page's acts but Target (a secure button on the page)
function Page.PersonMenu(from)
	local name = PersonName()
	if not name then
		return
	end
	local y = from and from.y and (L.WHO.y + from.y + L.WHO_H) or L.WHO.y
	-- (the act first, the tray shut after: a hide ends the click's permission)
	local function Do(key)
		return function()
			PERSON[key](name)
			CloseMenu()
		end
	end
	OpenMenu(L.LX + 160, min(y, 640), L.LX1 + 80, {
		{ label = G("WHISPER", TEXT.whisper), kind = "do", click = Do("whisper") },
		{ label = G("INVITE", TEXT.invite), kind = "do", click = Do("invite") },
		{ label = IsFriend(name) and G("REMOVE_FRIEND", TEXT.removeFriend) or G("ADD_FRIEND", TEXT.addFriend), kind = "do",
			click = Do("friend") },
		{ label = IsIgnored(name) and Tr(TEXT.unignore) or G("IGNORE", TEXT.ignore), kind = "do",
			click = Do("ignore") },
		{ label = G("COPY_CHARACTER_NAME", TEXT.copyName), kind = "do", click = Do("copy") },
		{ label = G("REPORT_PLAYER", TEXT.report), kind = "do", dim = GuidOf(name) == nil, tip = Tr(TEXT.noReport),
			click = Do("report") } }, from)
end

--------------------------------------------------------------------------------
-- the views shown, the ribbons
--------------------------------------------------------------------------------

local function DrawRibbons()
	for i, r in ipairs(P.ribbons) do
		local key = VIEWS[i]
		r.view = key
		local on = key == D.view
		r.rest:SetShown(not on)
		r.lit:SetShown(on)
		Book.Light(r.label, on and "lit" or "plate")
	end
end

local function ShowView()
	local v = D.view
	P.listing:SetShown(v == "listing")
	P.browse:SetShown(v == "browse")
	P.who:SetShown(v == "who")
	P.nameL:SetText(G(RIBBON[v][2], RIBBON[v][3]))
	P.subL:SetShown(v ~= "browse")
	P.locked:SetShown(Lockdown())
	DrawRibbons()
end

function Update()
	if not P.built then
		return
	end
	ShowView()
	if D.view == "listing" then
		DrawListing()
	elseif D.view == "browse" then
		DrawBrowse()
	else
		DrawWho()
	end
	if D.view ~= "listing" then
		CM.Place()   -- (home)
	end
end
Page.Update = Update

-- the chapter keys' secure driver (BookFight.lua: "at" says whether the open page shows that ribbon, "turn" turns to
-- it): VIEW kept in step out of a fight
local driver
local AT = [[
	local c = ...
	return c ~= nil and VIEW == c
]]
local TURN = [[
	local how, c = ...
	if how == "chapter" and c then
		VIEW = c
		self:CallMethod("Turn", c)
	end
]]

local function SyncDriver()
	if driver and not InCombatLockdown() then
		driver:Execute(("VIEW = %q"):format(D.view))
	end
end

function Page.Driver()
	if not driver and not InCombatLockdown() then
		driver = CreateFrame("Frame", "MelloUIBookGroupFinderDriver", UIParent, "SecureHandlerBaseTemplate")
		driver:Hide()
		driver:SetAttribute("at", AT)
		driver:SetAttribute("turn", TURN)
		driver.Turn = function(_, c)
			Page.SetView(c, true)
		end
		SyncDriver()
	end
	return driver
end

-- Create Listing shown (the game's OnShow): listed, the listing loaded; not listed, the voice chat and New Players
-- Welcome as the game starts them; the saved instances asked for
local function ListingShown()
	ReadCategories()
	if Listed() then
		if not D.dirty then
			LoadEntry()
		end
	else
		if not D.dirty then
			D.voice = DefaultVoice()
			local cvar = rawget(_G, "C_CVar")
			D.npw = cvar and Yes(Call(cvar.GetCVarBool, "lfgNewPlayerFriendly")) or false
		end
		D.dirty = Ticked() > 0
	end
	Global("RequestRaidInfo")
	ReadSaved()
end

function Page.SetView(view, quiet)
	if not RIBBON[view] then
		view = "listing"
	end
	local was = D.view
	local changed = was ~= view
	D.view = view
	SyncDriver()
	if not P.built then
		return
	end
	CloseMenu()
	if changed and not quiet then
		Book.TurnView(Page, was, view, VIEWS)   -- (the leaf turns: BookTurn.lua)
	end
	if was == "who" and view ~= "who" then
		Friends("SetWhoToUi", false)
	end
	if view == "who" then
		Friends("SetWhoToUi", true)
		ReadWho()
		if changed then
			people.Reset()
		end
	elseif view == "browse" then
		ReadCategories()
		ReadResults()
	else
		ListingShown()
	end
	Update()
end

--------------------------------------------------------------------------------
-- the pad (BookPad.lua asks): A ticks, picks and opens; X and Y a row's acts; LB / RB the ribbons
--------------------------------------------------------------------------------

local function MenuFirst()
	return P.menu and P.menu.First()
end

function Page.PadFirst()
	if D.view == "listing" then
		for _, c in ipairs({ P.roles[1], P.poll, P.cats[1], P.actRows[1] }) do
			if c and c:IsVisible() then
				return c
			end
		end
		return nil
	end
	if D.view == "browse" then
		return results.PadFirst() or P.catChip
	end
	return people.PadFirst() or P.whoChips[1]
end

function Page.PadKeys(c)
	local d = c and c.data
	if d and d.kind == "res" and d.pick then
		local r = Result(d.id)
		local name = r and r.leaderName
		local keys = { A = G("SELECT", "Select") }
		if name then
			keys.X = { G("SEND_MESSAGE", TEXT.sendMessage), function()
				K.Whisper(name)
			end }
		end
		if P.invite:IsEnabled() and B.picked == d.id then
			keys.Y = { G("GROUP_INVITE", TEXT.groupInvite), function()
				P.invite:Click()
			end }
		end
		return keys
	end
	if d and d.kind == "who" then
		local name = Txt(d.w.fullName)
		return { A = G("SELECT", "Select"),
			X = { G("WHISPER", TEXT.whisper), function()
				K.Whisper(name)
			end },
			Y = { G("INVITE", TEXT.invite), function()
				PERSON.invite(name)
			end } }
	end
	if c and c.d then
		local keys = { A = c.d.kind == "group" and G("CHECK_ALL", "Tick all") or G("SELECT", "Select") }
		if c.d.kind == "group" and c.d.fold then
			keys.X = { D.folded[c.d.gid] and G("EXPAND", "Expand") or G("COLLAPSE", "Collapse"), function()
				ActFold(c.d)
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
			end }
		end
		return keys
	end
	if D.view == "browse" then
		return results.PadKeys(c)
	elseif D.view == "who" then
		return people.PadKeys(c)
	end
	return nil
end

-- A on a chip (or Report): its list, the focus on the first row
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
			if not to then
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
-- the page made (its first show)
--------------------------------------------------------------------------------

do
	local function Chip(v, r, fn, arrow)
		local c = K.Chip(v, r, fn, arrow)
		c.menuFn = fn
		return c
	end

	local function Label(v, rect, text, justify)
		local fs = K.Text(v, "GameFontHighlight", "ink", justify or "LEFT")
		Book.Rect(fs, rect[1], rect[2], rect[3], rect[4])
		fs:SetText(text or "")
		return fs
	end

	-- a picture in the flyout's slot (the category plates', Refresh's): px the slot's size
	local function Slot(parent, x, y, px)
		local t = Texture(parent, "ARTWORK", 1)
		t:SetTexture(L.FLY)
		local s = L.SLOT
		t:SetTexCoord(s[1] / L.FLY_W, s[3] / L.FLY_W, s[2] / L.FLY_W, s[4] / L.FLY_W)
		Book.Rect(t, x, y, x + px, y + px)
		return t
	end

	local function Role_OnClick(self)
		local on = not Roles()[self.key]
		if RoleTick(self.key, on) then
			MelloUI:PlayUISound(on and "check_on" or "check_off")
		end
	end

	local function Role_OnEnter(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local n = ROLE_NAME[self.key]
		GameTooltip:SetText(G(n[1], n[2]))
		local t = ROLE_TIP[self.key]
		Book.TipLine(G(t[1], t[2]))
		if not self.able then
			Book.TipLine(G("CLASS_ROLE_NOT_RECOMMENDED", TEXT.roleNot), "RED_FONT_COLOR")
		end
		GameTooltip:Show()
	end

	local function Cat_OnClick(self)
		PickCategory(self.cat)
	end

	local function Cat_OnEnter(self)
		if self.cat ~= D.cat then
			self.band:SetAlpha(0.45)
			self.band:Show()
		end
	end

	local function Cat_OnLeave(self)
		self.band:SetAlpha(1)
		self.band:SetShown(self.cat == D.cat)
	end

	local function Act_OnClick(self)
		if ActTick(self.d) then
			MelloUI:PlayUISound(self.tick.checked and "check_off" or "check_on")
		end
	end

	local function Act_OnEnter(self)
		local lock = self.lockInfo
		if lock then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.d and self.d.name or "")
			Book.TipLine(G("BOSSES_KILLED", TEXT.saved):format(lock.done, lock.total), "RED_FONT_COLOR")
			GameTooltip:Show()
		end
	end

	local function Fold_OnClick(self)
		ActFold(self:GetParent().d)
	end

	local function ActWheel(_, delta)
		local top = D.actTop
		D.actTop = D.actTop - delta * L.WHEEL
		DrawActivities()
		return top ~= D.actTop
	end

	local function BuildListing(holder)
		local v = View(holder)
		P.listing = v
		-- the roles: solo, the three pictures; in a group, your assigned role, Role Check, Select Your Role
		for i, key in ipairs(ROLE_KEYS) do
			local x = L.MID_L + (i - 2) * L.ROLE_GAP - L.ROLE_PX / 2
			local y = L.ROLE_Y
			local b = CreateFrame("Button", nil, v)
			b:SetFrameLevel(v:GetFrameLevel() + 3)
			Book.Rect(b, x, y, x + L.ROLE_PX, y + L.ROLE_PX)
			b.key = key
			b.pic = Texture(b, "ARTWORK", 1)
			b.pic:SetAllPoints()
			W.Icon(b.pic, ROLE_ICON[key])
			b.hl = b:CreateTexture(nil, "HIGHLIGHT")
			b.hl:SetAllPoints()
			b.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
			b.hl:SetBlendMode("ADD")
			b.label = Label(v, { x - 40, L.ROLE_LABEL - 12, x + L.ROLE_PX + 40, L.ROLE_LABEL + 12 },
				G(ROLE_NAME[key][1], ROLE_NAME[key][2]), "CENTER")
			b.tickBox = Tick(v, x + 5, y + 55, nil, "", function(on)
				return RoleTick(key, on)
			end)
			Perf.SetScript(b, "OnClick", Role_OnClick)
			Perf.SetScript(b, "OnEnter", Role_OnEnter)
			Perf.SetScript(b, "OnLeave", GameTooltip_Hide)
			P.roles[i] = b
		end
		local m = L.MY_ROLE
		P.myRole = Texture(v, "ARTWORK", 1)
		Book.Rect(P.myRole, m[1], m[2], m[1] + L.ROLE_PX, m[2] + L.ROLE_PX)
		P.myRoleName = Label(v, { m[1] - 30, L.ROLE_LABEL - 12, m[1] + L.ROLE_PX + 30, L.ROLE_LABEL + 12 }, "", "CENTER")
		P.poll = K.Btn(v, L.POLL, G("ROLE_POLL", TEXT.roleCheck), function()
			if MayPoll() then
				Global("InitiateRolePoll")
			end
		end)
		P.roleChip = Chip(v, L.ROLE_CHIP, function(self)
			RoleMenu(self)
		end)
		-- New Players Welcome (the book's own tick: the game's setting is never written)
		local n = L.NPW
		P.npw = Tick(v, n[1] + 11, n[2], 600, "", function(on)
			if not CanEdit() then
				return false
			end
			D.npw = on
			D.dirty = true
			DrawListing()
		end)
		P.npwIcon = Texture(P.npw, "ARTWORK", 3)
		Atlas(P.npwIcon, "newplayerchat-chaticon-newcomer")
		Book.Rect(P.npwIcon, n[1] + 30, n[2] - 9, n[1] + 48, n[2] + 9)
		Book.Rect(P.npw.label, n[1] + 54, n[2] - 12, 600, n[2] + 12)
		P.npw.label:SetText(G("LFG_LIST_NEW_PLAYER_FRIENDLY", TEXT.npw))
		Book.Tip(P.npw, G("LFG_LIST_NEW_PLAYER_FRIENDLY", TEXT.npw), G("LFG_LIST_NEW_PLAYER_FRIENDLY_TOOLTIP", TEXT.npwTip))
		P.ruleL = K.Rule(v)
		Book.Rect(P.ruleL, 150, L.RULE_L - 1, 600, L.RULE_L + 1)
		-- the categories
		for i = 1, L.CAT_MAX do
			local y = L.CAT_Y + (i - 1) * L.CAT_STEP
			local b = CreateFrame("Button", nil, v)
			b:SetFrameLevel(v:GetFrameLevel() + 3)
			Book.Rect(b, L.CAT_X, y - 2, L.CAT_X1, y + L.CAT_H + 2)
			b.slot = Slot(b, L.CAT_X, y - 2, L.CAT_H + 4)
			b.icon = Texture(b, "ARTWORK", 2)
			Book.Rect(b.icon, L.CAT_X + 6, y + 4, L.CAT_X + 6 + L.CAT_ICON, y + 4 + L.CAT_ICON)
			b.plate = Book.Slices(b, "ARTWORK", 1, L.REP, L.REP_W, L.REP_H, L.PLATE, L.PLATE_CAP)
			Book.LaySlices(b.plate, L.CAT_X + L.CAT_H + 10, y, L.CAT_X1, y + L.CAT_H)
			b.band = Book.Piece(b, "band", "ARTWORK", 3)
			Book.Rect(b.band, L.CAT_X + L.CAT_H - 10, y - 3, L.CAT_X1 + 10, y + L.CAT_H + 3)
			b.band:Hide()
			b.label = K.Text(b, "GameFontNormal", "plate", "CENTER")
			b.label:SetDrawLayer("OVERLAY")
			Book.Rect(b.label, L.CAT_X + L.CAT_H + 24, y, L.CAT_X1 - 14, y + L.CAT_H)
			Perf.SetScript(b, "OnClick", Cat_OnClick)
			Perf.SetScript(b, "OnEnter", Cat_OnEnter)
			Perf.SetScript(b, "OnLeave", Cat_OnLeave)
			P.cats[i] = b
		end
		P.lockedText = K.Text(v, "GameFontHighlight", "ink", "CENTER", true)
		local lk = L.LOCKED_L
		Book.Rect(P.lockedText, lk[1], lk[2], lk[3], lk[4])
		P.mine = K.Text(v, "GameFontHighlight", "ink", "LEFT", true)
		local mn = L.MINE
		Book.Rect(P.mine, mn[1] + 8, mn[2], mn[3], mn[4])
		P.pickCat = K.Text(v, "GameFontHighlight", "ink", "CENTER", true)
		Book.Ink(P.pickCat, "faded")
		Book.Rect(P.pickCat, L.RX, 540, L.RX1, 600)
		P.pickCat:SetText(Tr(TEXT.pickCategory))
		-- the right page: the activities, Playstyle, Voice chat, the description, Back and List Self
		local a = CreateFrame("Frame", nil, v)
		a:SetAllPoints(v)
		a:SetFrameLevel(v:GetFrameLevel() + 1)
		P.actPart = a
		P.actSub = K.Text(a, "GameFontHighlightSmall", "ink", "CENTER")
		Book.Rect(P.actSub, L.SUB_R[1], L.SUB_R[2], L.SUB_R[3], L.SUB_R[4])
		local list = CreateFrame("Frame", nil, a)
		list:SetFrameLevel(a:GetFrameLevel() + 2)
		Book.Rect(list, L.RX, L.ACT_Y, L.RX1, L.ACT_Y + L.ACT_ROWS * L.ACT_H)
		list:EnableMouseWheel(true)
		Perf.SetScript(list, "OnMouseWheel", ActWheel)
		P.actList = list
		for i = 1, L.ACT_ROWS do
			local r = CreateFrame("Button", nil, list)
			r:SetFrameLevel(list:GetFrameLevel() + 1)
			r.fold = CreateFrame("Button", nil, r)
			r.fold:SetFrameLevel(r:GetFrameLevel() + 2)
			r.fold.t = Tree.Atlas(r.fold, "plus", "ARTWORK", 1)
			r.fold.t:SetAllPoints()
			Perf.SetScript(r.fold, "OnClick", Fold_OnClick)
			r.tick = Tick(r, 0, 0, nil, "", function()
				return ActTick(r.d)
			end)
			r.name = K.Text(r, "GameFontHighlight", "ink")
			r.lv = K.Text(r, "GameFontHighlightSmall", "ink")
			Book.Ink(r.lv, "faded")
			r.lock = Texture(r, "ARTWORK", 1)
			r.lock:SetTexture(L.WARN)
			r.hl = Book.Piece(r, "band", "BACKGROUND")
			r.hl:SetAllPoints()
			r.hl:SetAlpha(0.45)
			r.hl:Hide()
			r:SetScript("OnEnter", function(self)
				self.hl:Show()
				Act_OnEnter(self)
			end)
			r:SetScript("OnLeave", function(self)
				self.hl:Hide()
				GameTooltip_Hide()
			end)
			Perf.SetScript(r, "OnClick", Act_OnClick)
			r:Hide()
			P.actRows[i] = r
		end
		local Pad = rawget(MelloUI, "Gamepad")
		if Pad and Pad.Rows then
			Pad.Rows(list, function(step)
				return ActWheel(nil, -step)
			end, function()
				return #C.actRows > L.ACT_ROWS
			end)
		end
		P.ruleR = K.Rule(a)
		Book.Rect(P.ruleR, 800, 602, 1216, 604)
		local labelW = L.LABEL_W
		Label(a, { L.RX, L.STYLE_Y, L.RX + labelW, L.STYLE_Y + L.CHIP_H }, G("GROUP_FINDER_PLAYSTYLE_LABEL", TEXT.playstyle))
		P.styleChip = Chip(a, { L.RX + labelW, L.STYLE_Y, L.RX + labelW + L.CHIP_W, L.STYLE_Y + L.CHIP_H }, function(self)
			StyleMenu(self)
		end)
		Label(a, { L.RX, L.VOICE_Y, L.RX + labelW, L.VOICE_Y + L.CHIP_H }, G("VOICE_CHAT", TEXT.voice))
		P.voiceChip = Chip(a, { L.RX + labelW, L.VOICE_Y, L.RX + labelW + L.CHIP_W, L.VOICE_Y + L.CHIP_H }, function(self)
			VoiceMenu(self)
		end)
		P.descHead = K.Heading(a)
		Book.Rect(P.descHead, L.RX, L.DESC_Y - 12, L.RX + 300, L.DESC_Y + 12)
		P.descHead:SetText(G("DESCRIPTION", TEXT.description))
		-- the field: the Guild page's writing band, the game's own box laid in it (CM.Place)
		local d = L.DESC
		P.descField = CreateFrame("Frame", nil, a)
		P.descField:SetFrameLevel(a:GetFrameLevel() + 3)
		Book.Rect(P.descField, d[1], d[2], d[3], d[4])
		P.descBand = Book.Piece(P.descField, "band", "ARTWORK", 0)
		P.descBand:SetAlpha(0.35)
		Book.Rect(P.descBand, d[1] - 4, d[2] - 4, d[3] + 4, d[4] + 4)
		P.descText = K.Text(P.descField, "GameFontHighlightSmall", "ink", "LEFT", true)
		Book.Rect(P.descText, d[1] + L.DESC_IN, d[2] + 6, d[3] - L.DESC_IN, d[4] - 6)
		P.back = K.Btn(a, L.BACK, TEXT.back, Back)
		P.post = K.Btn(a, L.POST, TEXT.listSelf, Post)
		-- Show All Level Ranges: the cog on the right page
		local S = Spells()
		P.optR = S.Tray(v, { cog = L.COG_R, tip = G("OPTIONS", TEXT.options), at = function()
			return L.RX + 120, L.COG_R[2] + 26, L.RX1, 1
		end, rows = OptionRows })
	end

	local function BuildBrowse(holder)
		local v = View(holder)
		P.browse = v
		P.catChip = Chip(v, L.CAT_CHIP, function(self)
			CategoryMenu(self)
		end)
		P.actChip = Chip(v, L.ACT_CHIP, function(self)
			ActivityMenu(self)
		end)
		local s = L.SEARCH_BTN
		local rf = CreateFrame("Button", nil, v)
		rf:SetFrameLevel(v:GetFrameLevel() + 4)
		Book.Rect(rf, s[1], s[2], s[3], s[4])
		local px = s[3] - s[1]
		rf.slot = Slot(rf, s[1], s[2], px)
		rf.icon = Texture(rf, "ARTWORK", 2)
		rf.icon:SetTexture(L.REFRESH)
		Book.Rect(rf.icon, s[1] + px * 0.19, s[2] + px * 0.19, s[3] - px * 0.19, s[4] - px * 0.19)
		rf.hl = rf:CreateTexture(nil, "HIGHLIGHT")
		rf.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
		rf.hl:SetBlendMode("ADD")
		rf.hl:SetAllPoints(rf.icon)
		Perf.SetScript(rf, "OnClick", function()
			Search()
		end)
		Book.Tip(rf, G("LFG_LIST_SEARCH_AGAIN", TEXT.refresh))
		P.refresh = rf
		local S = Spells()
		P.optL = S.Tray(v, { cog = L.COG_L, tip = G("OPTIONS", TEXT.options), at = function()
			return L.LX + 120, L.COG_L[2] + 26, L.LX1, 1
		end, rows = OptionRows })
		results = Tree.New({ data = C.results, box = L.RESULTS, wheel = L.WHEEL, tips = true, Selected = function()
			for _, d in ipairs(C.results) do
				if d.kind == "res" and d.id == B.picked then
					return d.index
				end
			end
			return nil
		end, Pick = ResultSpec.Pick, Fold = function(d)
			B.folded[d.fold] = not B.folded[d.fold] or nil
			MelloUI:PlayUISound(B.folded[d.fold] and "menu_close" or "menu_open")
			ReadResults()
			DrawBrowse()
		end, Extras = ResultSpec.Extras, DrawExtras = ResultSpec.DrawExtras, Tip = ResultSpec.Tip,
			Leave = ResultSpec.Leave })
		results.Build(v)
		P.results = results
		local bx = L.RESULTS
		P.searching = K.Text(v, "GameFontHighlight", "ink", "CENTER")
		Book.Ink(P.searching, "faded")
		Book.Rect(P.searching, bx.x, bx.y + 40, bx.x + bx.w, bx.y + 80)
		P.searching:SetText(G("SEARCHING", TEXT.searching))
		P.noResults = K.Text(v, "GameFontHighlight", "ink", "CENTER", true)
		Book.Ink(P.noResults, "faded")
		Book.Rect(P.noResults, bx.x, bx.y + 40, bx.x + bx.w, bx.y + 100)
		-- the notice
		local n = CreateFrame("Frame", nil, v)
		n:SetAllPoints(v)
		n:SetFrameLevel(v:GetFrameLevel() + 1)
		P.notice = n
		P.noticeAct = K.Text(n, "GameFontNormal", "ink", "CENTER")
		Book.Rect(P.noticeAct, L.RX, L.NOTICE_ACT - 12, L.RX1, L.NOTICE_ACT + 12)
		P.noticeFlag = K.Text(n, "GameFontHighlight", "ink", "CENTER")
		Book.Rect(P.noticeFlag, L.RX + 30, L.NOTICE_NPW - 12, L.RX1, L.NOTICE_NPW + 12)
		P.noticeNew = Texture(n, "ARTWORK", 1)
		Atlas(P.noticeNew, "newplayerchat-chaticon-newcomer")
		Book.Rect(P.noticeNew, L.MID_R - 110, L.NOTICE_NPW - 9, L.MID_R - 92, L.NOTICE_NPW + 9)
		P.comment = K.Italic(n)
		local cm = L.COMMENT
		Book.Rect(P.comment, cm[1], cm[2], cm[3], cm[4])
		P.comment:SetMaxLines(4)
		P.membersHead = K.Heading(n)
		for i = 1, L.MEMBERS_MAX do
			local m = CreateFrame("Frame", nil, n)
			m:SetAllPoints(n)
			m:SetFrameLevel(n:GetFrameLevel() + 1)
			m.crown = Texture(m, "ARTWORK", 1)
			m.crown:SetTexture(L.CROWN)
			m.cls = Texture(m, "ARTWORK", 1)
			m.name = K.Text(m, "GameFontHighlight", "ink")
			m.lvl = K.Text(m, "GameFontHighlightSmall", "ink")
			m.class = K.Text(m, "GameFontHighlightSmall", "ink")
			m.role = Texture(m, "ARTWORK", 1)
			m:Hide()
			P.members[i] = m
		end
		P.moreMembers = K.Text(n, "GameFontHighlightSmall", "ink")
		Book.Ink(P.moreMembers, "faded")
		P.voiceLine = K.Text(n, "GameFontHighlight", "ink")
		P.noticeActs = K.Text(n, "GameFontHighlightSmall", "ink", "LEFT", true)
		Book.Ink(P.noticeActs, "faded")
		P.ruleN = K.Rule(n)
		P.bossHead = K.Heading(n)
		P.bosses = K.Text(n, "GameFontHighlight", "ink", "LEFT", true)
		Book.Ink(P.bosses, "mark")
		P.pickListing = K.Text(v, "GameFontHighlight", "ink", "CENTER", true)
		Book.Ink(P.pickListing, "faded")
		Book.Rect(P.pickListing, L.RX, 540, L.RX1, 600)
		P.pickListing:SetText(Tr(TEXT.pickListing))
		-- the foot: Send Message, Group Invite, Report
		P.send = K.Btn(v, L.SEND, TEXT.sendMessage, function()
			local r = B.picked and Result(B.picked)
			if r and r.leaderName then
				K.Whisper(r.leaderName)
			end
		end)
		P.invite = K.Btn(v, L.INVITE, TEXT.groupInvite, function(self)
			if self.inviteTo and not NotNow() then
				Call(API("C_PartyInfo", "InviteUnit"), self.inviteTo)
			end
		end)
		P.report = K.Btn(v, L.REPORT, TEXT.report, function(self)
			local id = B.picked
			local r = id and Result(id)
			if not r then
				return
			end
			local rr = L.REPORT
			OpenMenu(rr[3] - 300, rr[2] - 120, rr[3], {
				{ label = G("LFG_LIST_REPORT_GROUP_FOR", TEXT.reportGroup), kind = "do", click = function()
					Page.ReportListing(id, r.leaderName)
					CloseMenu()
				end },
				{ label = G("REPORT_GROUP_FINDER_ADVERTISEMENT", TEXT.reportAd), kind = "do", click = function()
					Page.ReportAd(id, r.leaderName)
					CloseMenu()
				end } }, self)
		end)
		P.report.menuFn = function(self)
			self:Click()
		end
	end

	local function SortClick(self)
		SortBy(self.key)
	end

	local function BuildWho(holder)
		local v = View(holder)
		P.who = v
		local names = { G("CLASS", TEXT.class), G("RACE", TEXT.race), G("ZONE", TEXT.zone) }
		for i, x in ipairs(L.WHO_CHIPS) do
			local c = Chip(v, { x, L.WHO_CHIP_Y[1], x + L.WHO_CHIP_W, L.WHO_CHIP_Y[2] }, function(self)
				if i == 3 then
					WH.mapAt = nil
				end
				ChipMenu(i, self)
			end)
			c.text:SetText(names[i])
			P.whoChips[i] = c
		end
		local sl = K.Text(v, "GameFontHighlightSmall", "ink")
		Book.Ink(sl, "faded")
		Book.Rect(sl, L.LX, L.SORT_Y[1], L.SORT_X[1] - 4, L.SORT_Y[2])
		sl:SetText(G("WHO_SORT_LABEL", TEXT.sort))
		local keys = { { "name", "NAME", TEXT.name }, { "class", "CLASS", TEXT.class }, { "level", "LEVEL", TEXT.level } }
		for i, k in ipairs(keys) do
			local x0, x1 = L.SORT_X[i], L.SORT_X[i + 1] - 6
			local b = K.Btn(v, { x0, L.SORT_Y[1], x1, L.SORT_Y[2] }, G(k[2], k[3]), SortClick)
			b.key = k[1]
			b.arrow = Texture(b, "OVERLAY", 1)
			W.Icon(b.arrow, "ctl_dropdown")
			local cy = (L.SORT_Y[1] + L.SORT_Y[2]) / 2
			Book.Rect(b.arrow, x1 - 26, cy - 7, x1 - 12, cy + 7)
			b.arrow:Hide()
			P.sort[i] = b
		end
		people = Tree.New({ data = C.whoRows, box = L.WHO, wheel = L.WHEEL, Selected = function()
			return WH.picked
		end, Pick = WhoSpec.Pick, Fold = function() end, Extras = WhoSpec.Extras, DrawExtras = WhoSpec.DrawExtras,
			Tip = WhoSpec.Tip, Leave = WhoSpec.Leave })
		people.Build(v)
		P.people = people
		local bx = L.WHO
		P.whoEmpty = K.Text(v, "GameFontHighlight", "ink", "CENTER", true)
		Book.Ink(P.whoEmpty, "faded")
		Book.Rect(P.whoEmpty, bx.x + 20, bx.y + 40, bx.x + bx.w - 20, bx.y + 100)
		P.whoEmpty:SetText(Tr(TEXT.noPeople))
		-- the person's page
		local pp = CreateFrame("Frame", nil, v)
		pp:SetAllPoints(v)
		pp:SetFrameLevel(v:GetFrameLevel() + 1)
		P.personPart = pp
		P.personCls = Texture(pp, "ARTWORK", 1)
		P.personLine = K.Text(pp, "GameFontHighlight", "ink", "CENTER")
		Book.Rect(P.personLine, L.RX + 28, L.NOTICE_ACT - 12, L.RX1, L.NOTICE_ACT + 12)
		local rows = L.PERSON_ROWS
		local zl = K.Heading(pp)
		Book.Rect(zl, L.RX, rows[1] - 12, L.RX + 106, rows[1] + 12)
		zl:SetText(G("ZONE", TEXT.zone))
		P.zoneVal = Label(pp, { L.RX + 110, rows[1] - 12, L.RX1, rows[1] + 12 }, "")
		local gl = K.Heading(pp)
		Book.Rect(gl, L.RX, rows[2] - 12, L.RX + 106, rows[2] + 12)
		gl:SetText(G("GUILD", TEXT.guild))
		P.guildVal = Label(pp, { L.RX + 110, rows[2] - 12, L.RX1, rows[2] + 12 }, "")
		local rule = K.Rule(pp)
		Book.Rect(rule, L.RX + 16, L.PERSON_RULE - 1, L.RX1 - 16, L.PERSON_RULE + 1)
		local pb = L.PERSON_BTN
		local grid = { { "whisper", "WHISPER", TEXT.whisper }, { "invite", "INVITE", TEXT.invite },
			{ "target", "TARGET", TEXT.target }, { "friend", "ADD_FRIEND", TEXT.addFriend },
			{ "ignore", "IGNORE", TEXT.ignore }, { "copy", "COPY_NAME", TEXT.copyName },   -- (the sketch's short name)
			{ "report", "REPORT_PLAYER", TEXT.report } }
		for i, g in ipairs(grid) do
			local col, row = (i - 1) % 3, floor((i - 1) / 3)
			local x, y = pb[1] + col * (pb[3] + pb[5]), pb[2] + row * pb[4]
			local key = g[1]
			local b = K.Btn(pp, { x, y, x + pb[3], y + 42 }, G(g[2], g[3]), function()
				local name = PersonName()
				if name and PERSON[key] then
					PERSON[key](name)
				end
			end)
			P.person[key] = b
		end
		-- Target: a secure button over its plate (/targetexact the picked person: laid out of a fight)
		Book.Secure(P.person.target, function(sb)
			sb:SetAttribute("type", "macro")
			sb:SetAttribute("macrotext", targetLine)
			Book.Tip(sb, G("TARGET", TEXT.target))
		end, { page = "groupfinder" })
		P.pickPerson = K.Text(v, "GameFontHighlight", "ink", "CENTER", true)
		Book.Ink(P.pickPerson, "faded")
		Book.Rect(P.pickPerson, L.RX, 540, L.RX1, 600)
	end

	local function Ribbon_OnClick(self)
		Page.SetView(self.view)
	end

	-- the banner's search: a who search on Enter (the key press is the player's), the Who List turned to
	local function Who_OnEnterPressed(self)
		local text = Txt(self:GetText()) or ""
		self:ClearFocus()
		if WhoSearch(text) and D.view ~= "who" then
			Page.SetView("who")
		end
	end

	local function Who_OnTextChanged(self)
		self.hint:SetShown(self:GetText() == "" and not self:HasFocus())
	end

	local function Who_OnEscapePressed(self)
		self:ClearFocus()
	end

	function Page.Build(holder)
		K = Book.Pages.guild and Book.Pages.guild.Kit
		local S = Spells()
		if not (K and S and S.Tray and S.Ribbon) then
			return
		end
		P.holder = holder
		-- the banner: the window's name, the who search
		P.titleText = Book.Text(holder, "GameFontNormalLarge", "title")
		Book.Rect(P.titleText, L.TITLE[1], L.TITLE[2], L.TITLE[3], L.TITLE[4])
		P.titleText:SetJustifyH("CENTER")
		P.titleText:SetJustifyV("MIDDLE")
		P.titleText:SetWordWrap(false)
		P.titleText:SetText(G("DUNGEONS_BUTTON", TEXT.groupFinder))
		P.search = Book.SearchBox(holder, L.SEARCH, G("WHO_LIST_SEARCH_INSTRUCTIONS", TEXT.whoSearch), function() end)
		P.search:SetMaxLetters(255)
		Book.Fit(P.search.hint, U(L.SEARCH[3] - L.SEARCH[1] - 70))
		Perf.SetScript(P.search, "OnEnterPressed", Who_OnEnterPressed)
		Perf.SetScript(P.search, "OnTextChanged", Who_OnTextChanged)
		Perf.SetScript(P.search, "OnEscapePressed", Who_OnEscapePressed)
		-- the pages' carved names and the line under the left one
		P.nameL = Engraved(holder, L.NAME_L)
		P.nameR = Engraved(holder, L.NAME_R)
		P.subL = K.Text(holder, "GameFontHighlightSmall", "ink", "CENTER")
		Book.Rect(P.subL, L.SUB_L[1], L.SUB_L[2], L.SUB_L[3], L.SUB_L[4])
		P.locked = K.Text(holder, "GameFontHighlightSmall", "ink", "CENTER", true)
		Book.Ink(P.locked, "mark")
		Book.Rect(P.locked, L.RX, 232, L.RX1, 262)
		P.locked:SetText(Tr(TEXT.locked))
		P.locked:Hide()
		-- the ribbons: Create Listing, Group Browser, Who List
		for i, key in ipairs(VIEWS) do
			local r = S.Ribbon(holder, i)
			r.nameW = S.L.RIB_NAME[3]
			r.view = key
			local rb = RIBBON[key]
			r.icon:SetTexture(rb[1])
			local name = G(rb[2], rb[3])
			r.label:SetText(name)
			Book.Fit(r.label, U(r.nameW))
			Book.Tip(r, name)
			Perf.SetScript(r, "OnClick", Ribbon_OnClick)
			P.ribbons[i] = r
		end
		BuildListing(holder)
		BuildBrowse(holder)
		BuildWho(holder)
		-- the one menu tray (every chip's list)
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
		Page.SetView(D.view, true)
	end
end

--------------------------------------------------------------------------------
-- the page's life: read on its show and on the game's events while it shows
--------------------------------------------------------------------------------

Page.EVENTS = { "LFG_LIST_ACTIVE_ENTRY_UPDATE", "LFG_LIST_AVAILABILITY_UPDATE", "LFG_LIST_ROLE_UPDATE",
	"LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_FAILED", "LFG_LIST_SEARCH_RESULT_UPDATED", "GROUP_ROSTER_UPDATE",
	"GROUP_LEFT", "PARTY_LEADER_CHANGED", "PLAYER_ROLES_ASSIGNED", "UPDATE_INSTANCE_INFO", "CVAR_UPDATE",
	"PLAYER_LEVEL_UP", "WHO_LIST_UPDATE", "REPORT_PLAYER_RESULT", "FRIENDLIST_UPDATE", "IGNORELIST_UPDATE" }

do
	local GROUP = { GROUP_ROSTER_UPDATE = true, PARTY_LEADER_CHANGED = true, PLAYER_ROLES_ASSIGNED = true,
		LFG_LIST_ROLE_UPDATE = true }

	function Page.Wants(event, a)
		if event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" then
			B.searching, B.failed = false, false
			return "results"
		elseif event == "LFG_LIST_SEARCH_FAILED" then
			B.searching, B.failed = false, true
			return "results"
		elseif event == "LFG_LIST_SEARCH_RESULT_UPDATED" or event == "REPORT_PLAYER_RESULT" then
			return D.view == "browse" and "results" or nil
		elseif event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" then
			if Yes(a) then
				D.created = true   -- (createdNew: a new listing)
			end
			return "entry"
		elseif event == "LFG_LIST_AVAILABILITY_UPDATE" then
			return "available"
		elseif event == "GROUP_LEFT" then
			return "left"
		elseif event == "LFG_LIST_ROLE_UPDATE" then
			LoadRoles()   -- (the game's own answer: its LoadSoloRoles)
			return "group"
		elseif GROUP[event] then
			return "group"
		elseif event == "UPDATE_INSTANCE_INFO" then
			return "saved"
		elseif event == "CVAR_UPDATE" then
			return a == "disableSuggestedLevelActivityFilter" and "filter" or nil
		elseif event == "PLAYER_LEVEL_UP" then
			LFG("RequestAvailableActivities")
			return "available"
		elseif event == "WHO_LIST_UPDATE" then
			return "who"
		elseif event == "FRIENDLIST_UPDATE" or event == "IGNORELIST_UPDATE" then
			return D.view == "who" and "person" or nil
		end
		return nil
	end
end

-- the listing changed: your own List Self / Update turns to the Group Browser on your activities (a new one: the
-- game's listing hears the same event, plays its sound and searches; an update of the book's: the book's sound, its
-- search made in the click), your own Delist the categories again
local function EntryChanged()
	local listed = Listed()
	local mine, created = D.posted, D.created
	D.posted, D.created = nil, nil
	if listed then
		D.dirty = false
		LoadEntry()
		if mine == "posted" then
			if not created then
				local kit = rawget(_G, "SOUNDKIT")
				if kit and kit.PVP_ENTER_QUEUE then
					MelloUI:PlayGameSound(kit.PVP_ENTER_QUEUE)
				end
			end
			BrowseMine()
			B.searching = true
			Page.SetView("browse", true)
			return
		end
	else
		if mine == "gone" then
			local kit = rawget(_G, "SOUNDKIT")
			if kit and kit.LFG_DENIED then
				MelloUI:PlayGameSound(kit.LFG_DENIED)
			end
			B.picked = nil
		end
		if not InHome() or mine then
			SetCategory(nil)
			D.voice, D.dirty = VOICE.none, false
		end
		if mine == "gone" and D.view == "browse" then
			Page.SetView("listing", true)
			return
		end
	end
	Update()
end

function Page.Refresh(what)
	if not P.built then
		return
	end
	if what == "all" then
		Page.SetView(D.view, true)
		return
	end
	if Lockdown() and not what.who then
		Update()
		return   -- (the reads are secret now: kept as they were)
	end
	if what.available or what.filter then
		ReFilter()
		if what.available and Listed() then
			LoadEntry()
		end
	end
	if what.left and not Listed() then
		SetCategory(nil)
	end
	if what.saved then
		ReadSaved()
	end
	if what.entry then
		EntryChanged()
		return
	end
	if what.results then
		ReadResults()
	end
	if what.who then
		ReadWho()
	end
	Update()
end

function Page.OnShow()
	-- (the game's own window open under the book -- the Gamepad UI's cover, BookPad.lua: the same page of it)
	local game = rawget(_G, "LFGParentFrame")
	if game and game:IsShown() then
		D.view = VIEWS[Num(game.selectedTab) or 0] or D.view
	end
	if Listed() then
		LoadRoles()   -- (a listing up: its roles, as the game's OnShow)
	end
	Page.Refresh("all")
end

function Page.OnHide()
	CloseMenu()
	CM.GiveBack()
	if D.view == "who" then
		Friends("SetWhoToUi", false)
	end
	if P.search then
		P.search:ClearFocus()
	end
end

-- the Group Finder key, the Who key and the micro button do nothing where the game's do nothing (LFGVanilla_ToggleFrame:
-- another Group Finder style, the premade groups not usable now; the micro button: a Neutral character)
function Page.KeyDead()
	local vanilla = EnumOf("PremadeGroupFinderStyle", "Vanilla", nil)
	local style = Num(LFG("GetPremadeGroupFinderStyle"))
	if vanilla and style and style ~= vanilla then
		return true
	end
	local info = rawget(_G, "C_LFGInfo")
	if info and info.CanPlayerUsePremadeGroup then
		local ok, can = pcall(info.CanPlayerUsePremadeGroup)
		if ok and Safe.Value(can) == false then
			return true
		end
	end
	return UnitFactionGroup("player") == "Neutral"
end

-- (the game's own code opening its Group Finder: the queue eye's View Group, /who and a who answer, a search the game
-- shows, another addon's call) the book in its place on the page the game picked, out of a fight, while it stands in;
-- its Gamepad UI keeps the game's (BookPad.lua covers it there); not through the book's own door (looked at as the
-- game opens it, GameOpenedSoon)
local function GameOpened()
	if not Book.standing or InCombatLockdown() or Safe.GamepadUI() then
		return
	end
	local game = rawget(_G, "LFGParentFrame")
	if not (game and game:IsShown()) then
		return
	end
	local view = VIEWS[Num(game.selectedTab) or 1] or "listing"
	if view == "browse" then
		-- (a search the game made, LFG_LIST_SHOW_SEARCH: its category and activities)
		local f = rawget(_G, "LFGBrowseFrame")
		local ok, cat = pcall(function()
			return f.CategoryDropdown:GetValue()
		end)
		cat = ok and Num(cat) or nil
		if cat and cat > 0 then
			B.cat = cat
			wipe(B.acts)
			B.order = {}
			local ok2, ids = pcall(function()
				return f.ActivityDropdown.selectedValues
			end)
			if ok2 and type(ids) == "table" then
				for _, id in ipairs(ids) do
					id = Num(id)
					if id then
						B.acts[id] = true
						B.order[#B.order + 1] = id
					end
				end
			end
		end
		B.searching = f and f.searching and true or false
	elseif view == "who" then
		local box = rawget(_G, "WhoFrameEditBox")
		local text = box and Txt(Call(box.GetText, box))
		if text and P.search then
			P.search:SetText(text)
		end
	end
	HideUIPanel(game)
	D.view = view
	if Book.frame and Book.frame:IsShown() then
		Book.SetPage("groupfinder")
		Book.Raise()
		Book.LaySecure()
	else
		Book.Show("groupfinder")
	end
	Page.SetView(view, true)
end
Page.GameOpened = GameOpened

-- (the book's own door looked at now: the deferred look comes after it is shut again)
local function GameOpenedSoon()
	if Book.dooring then
		return
	end
	C_Timer.After(0, GameOpened)
end

local hooked
local function HookGame()
	local game = rawget(_G, "LFGParentFrame")
	if hooked or not game then
		return
	end
	hooked = true
	if type(rawget(_G, "LFGVanilla_ShowFrame")) == "function" then
		hooksecurefunc("LFGVanilla_ShowFrame", GameOpenedSoon)
	end
	game:HookScript("OnShow", GameOpenedSoon)
end
Page.HookGame = HookGame

-- (a search answered while the book is shut: no longer searching -- the page hears its events only while it shows,
-- and a search left "searching" would hold every later one back, as the game's)
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("LFG_LIST_SEARCH_RESULTS_RECEIVED")
	f:RegisterEvent("LFG_LIST_SEARCH_FAILED")
	f:SetScript("OnEvent", function(_, event)
		B.searching = false
		B.failed = event == "LFG_LIST_SEARCH_FAILED"
	end)
end

HookGame()
if not hooked then
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:SetScript("OnEvent", function(self, _, name)
		if name == "Blizzard_GroupFinder_VanillaStyle" then
			HookGame()
			self:UnregisterEvent("ADDON_LOADED")
		end
	end)
end
