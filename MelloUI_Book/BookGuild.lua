--------------------------------------------------------------------------------
-- MelloUI Book - the Guild window
--
-- (2.1.116; the parity list docs/plans/book-guild-parity.md) The user, 2026-12-06: "Continue the Work on Legacy, Guild,
-- Group Finder and Collections"; the sketch picked: "C" (the hall), the chat "Both" (the guild's lines stay in
-- MelloUI's chat and are in the book's own chat too), the other communities "Go in the Book and you can switch between
-- them" ("the banners name is a good place"), the member search kept, "Preffered play insode guild info". The book's
-- Guild bookmark is its own window: one painted spread (guild.tga: the Quest Log spread with the Guild bookmark lit;
-- Tools/make_book_guild.py), live text and the book's own pieces (the Quest Log's plates, the Reputation page's plates,
-- fold list and tick, the Spellbook's ribbons, slot rims and tray, the Quest List's chip).
--
-- What it reads: the game's own Guild & Communities window reads every club through C_Club (the guild is a club too:
-- C_Club.GetGuildClubId), and so does this page: one way for the guild and the communities.
--
--   The banner: the picked club's name; a click opens the switch (the guild, each community, an invitation, Join or
--     Create Community, the Guild Finder where the game has it). The search finds members by name (on any ribbon it
--     turns to the Roster).
--   Chat (the hall): the left page the club's name, who is online and your rank, the message of the day (a community:
--     what it is about) with Edit, what is coming up on the guild calendar (a click opens the calendar on it), who is
--     online now (a click opens their page on the Roster); the right page the club's chat: its channels on plates
--     (Guild, Officer for officers, a community's own), its lines with the newest at the foot (the wheel scrolls back,
--     older lines are asked for at the top as the game asks), names in their class colour (a click whispers, a right
--     click opens their page), links (a click shows them, Shift links them in chat), the typing line (Enter sends).
--   Roster: the members on the left (two lines each: the class, the name with away / busy, the rank; the level and
--     zone, or when they were last online), sorted by name, level, zone or rank (again: reversed), Show Offline (the
--     book's own setting); Invite Member and Guild Settings (the game's rank editor) at its foot. The picked member on
--     the right: level, race and class, zone, status, the rank with Promote / Demote (only what your rank allows), the
--     public and officer notes with Edit (the officer note only where you may see it), and Whisper, Invite, Target (a
--     secure button: /targetexact), More (Add Friend, Ignore, Make Guild Master, a community's roles, Leave) and Remove.
--   Guild Info: the guild information with Edit, Preferred Play under it (language and location, each a chip that
--     opens its list, with Apply: the Guild Master only, the waiting days in Apply's tooltip; shown where the game
--     shows its tab), View Log at the foot (the right page turns to the guild's event log); the right page the message
--     of the day with Edit and the guild news (hover for the item or achievement, Shift-click links it, a right click
--     makes it sticky for those who may) with Filters.
--   Doors: the Guild key (TOGGLEGUILDTAB), the Guild micro button, the bookmark; the game's own code opening its Guild
--     & Communities window (the guild toast, another addon's call) out of a fight: the book in its place.
--   With a pad (BookPad.lua asks): every ribbon, plate, row and button a stop; LB / RB the ribbons.
--
-- The calls the game holds back while one of its restrictions is on (a fight, an encounter, a battleground, the chat
-- lockdown of an instance: HasRestrictions) -- sending a line, notes, the message of the day, the guild information,
-- a rank, Remove, a community's edits -- run from the player's click or key press only, first in it, and are greyed
-- with the reason while a restriction is on. In the chat lockdown the club reads are secret: the page keeps what it
-- read before and says so.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Txt = Safe.Text
local Book = MelloUI.Book
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Guild)")
local W = MelloUI.Widgets
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "guild", art = "guild", window = "guild", ownTitle = true }
Book.Pages = Book.Pages or {}
Book.Pages.guild = Page

local floor, max, min = math.floor, math.max, math.min
local U = function(px)
	return Book.U(px)
end

-- the game's text by its global, else the English
local function G(global, english)
	local v = rawget(_G, global)
	return type(v) == "string" and v ~= "" and v or Tr(english)
end

-- a table of the game's (C_Club, C_GuildInfo ...) function, or nil
local function API(space, name)
	local t = rawget(_G, space)
	return type(t) == "table" and t[name] or nil
end

-- fn(...) guarded: its results, nil when it is missing or raised
local function Pass(ok, ...)
	if ok then
		return ...
	end
	return nil
end

-- (all its results: the guild log's GetGuildEventInfo has eight)
local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	return Pass(pcall(fn, ...))
end

local function Club(name, ...)
	return Call(API("C_Club", name), ...)
end

local function GI(name, ...)
	return Call(API("C_GuildInfo", name), ...)
end

-- a plain true (a secret, nil or false: false)
local function Yes(v)
	return Safe.Value(v) == true
end

-- a global function of the game's, called guarded
local function Global(name, ...)
	return Call(rawget(_G, name), ...)
end

local function EnumOf(group, key, fallback)
	local E = rawget(_G, "Enum")
	local t = E and E[group]
	local v = t and t[key]
	return type(v) == "number" and v or fallback
end

local PRESENCE = { unknown = EnumOf("ClubMemberPresence", "Unknown", 0), online = EnumOf("ClubMemberPresence", "Online", 1),
	mobile = EnumOf("ClubMemberPresence", "OnlineMobile", 2), offline = EnumOf("ClubMemberPresence", "Offline", 3),
	away = EnumOf("ClubMemberPresence", "Away", 4), busy = EnumOf("ClubMemberPresence", "Busy", 5) }
local KIND = { bnet = EnumOf("ClubType", "BattleNet", 0), guildStream = EnumOf("ClubStreamType", "Guild", 1) }
local ROLE = { { "COMMUNITY_MEMBER_ROLE_NAME_OWNER", "Owner" }, { "COMMUNITY_MEMBER_ROLE_NAME_LEADER", "Leader" },
	{ "COMMUNITY_MEMBER_ROLE_NAME_MODERATOR", "Moderator" }, { "COMMUNITY_MEMBER_ROLE_NAME_MEMBER", "Member" } }

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background; the sketch's places,
-- guild_sketch.py layouts C, g1 .. g5)
--------------------------------------------------------------------------------

local L = {
	FLY = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\flyout.tga",
	BAR_ART = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\reputation_states.tga",
	CIRCLES = "Interface\\TargetingFrame\\UI-Classes-Circles",
	ITALIC = "Interface\\AddOns\\MelloUI\\Media\\Fonts\\Alegreya\\Alegreya-Italic.ttf",
	TITLE = { 560, 150, 910, 206 }, SEARCH = { 920, 157, 1250, 201 }, ARROW = 18,
	NAME_L = { 200, 266, 564, 308 }, NAME_R = { 826, 266, 1190, 308 },
	SUB_L = { 140, 311, 624, 333 }, SUB_R = { 784, 347, 1236, 369 },
	LX = 140, LX1 = 610, RX = 784, RX1 = 1236, IN = 6,        -- the pages' columns, the text's indent in them
	HEAD_H = 24, EDIT_W = 80, EDIT_H = 34, GAP = 26,
	STREAMS = { 784, 330, 104, 36, 6 },                       -- x, y, w, h, gap (four across the right page)
	LINES = { 790, 384, 1234, 828 },
	TYPE = { 784, 840, 1240, 874 }, TYPE_CAP = 14,
	SORT_Y = { 346, 378 }, SORT_X = { 182, 290, 398, 506, 614 },
	LIST = { x = 136, y = 392, w = 474, rows = 14, groove = { 635, 255, 647, 873 } },
	ROW = 50, ONLINE = 26, EVENT = 42, NEWS = 44, LOG = 40,
	OFFLINE = { 420, 322 },
	FOOT_Y = 844, FOOT_H = 42, FOOT_GAP = 7,
	MEMBER_FOOT = { { "whisper", 88 }, { "invite", 80 }, { "target", 80 }, { "more", 72 }, { "remove", 94 } },
	RANK = { 890, 452, 1080, 492 }, PROMOTE = { 1092, 452, 1188, 492 }, DEMOTE = { 1092, 498, 1188, 538 },
	CHIP = { 182, 98, 345, 142 }, CHIP_CAP = 28, FLY_W = 512,
	BAR = { 0, 114, 230, 140 }, BAR_TEX = { 512, 256 },
	DROP = { 535, 206, 935 }, DROP_ROW = 42, DROP_PAD = 36, FLY_K = 0.8,
	ICON = 30, NOTE_SIZE = 15, NOTE_MAX = 31, COMMUNITY_NOTE_MAX = 127, MOTD_MAX = 255, INFO_MAX = 499,
	DIM_A = 0.47, BAND_A = 0.6, WHEEL = 3,
}
Page.L = L   -- (the tests)

local TEXT = {
	guild = "Guild", communities = "Guild & Communities", chat = "Chat", roster = "Roster", info = "Guild Info",
	guildChat = "Guild Chat", motd = "Message of the Day", about = "About", comingUp = "Coming up",
	onlineNow = "Online now", more = "and %d more: Roster", sub = "%d online - %d members",
	subYou = "%d online - %d members - you: %s", subInfo = "%s - %d members",
	say = "Say something to the guild", sayTo = "Say something to %s", edit = "Edit", save = "Save",
	sort = "Sort", name = "Name", level = "Level", zone = "Zone", rank = "Rank", status = "Status",
	showOffline = "Show offline", showOfflineTip = "Members who are offline in the list too.",
	levelZone = "Level %d - %s", levelLast = "Level %d - last online %s", who = "Level %d %s %s",
	online = "Online", offline = "Offline", away = "Away", busy = "Busy", mobile = "Mobile chat",
	promote = "Promote", demote = "Demote", publicNote = "Public note", officerNote = "Officer note", noNote = "No note.",
	whisper = "Whisper", invite = "Invite", target = "Target", moreBtn = "More", remove = "Remove",
	whisperTip = "Whisper to them.", inviteTip = "Invite them to your group.", targetTip = "Target them.",
	moreTip = "Add Friend, Ignore and the rest.", removeTip = "Remove them (you are asked first).",
	guildSettings = "Guild Settings", guildSettingsTip = "The game's rank editor: ranks, their rights, the guild bank.",
	inviteMember = "Invite Member", inviteMemberTip = "Type a name, then Enter.", inviteHint = "Name to invite",
	guildInfo = "Guild Information", preferred = "Preferred play", language = "Language", location = "Location",
	apply = "Apply", gmOnly = "Only the Guild Master can change these.", viewLog = "View Log", news = "News",
	guildNews = "Guild news", filters = "Filters", noNews = "No news yet.", log = "Guild Log", backNews = "Guild News",
	noLog = "Nothing in the log yet.", viewLogTip = "The guild's log of who joined, left, was promoted or removed.",
	switchTip = "Your guild and your communities: pick one to turn the book to it.",
	invitation = "Invitation", invitationTo = "Invitation: %s", invitedBy = "Invited by %s", accept = "Accept",
	decline = "Decline", join = "Join or Create Community", finder = "Guild Finder", noGuild = "You are not in a guild.",
	noClub = "You are not in a guild or a community.",
	loading = "Loading the members...", locked = "The game hides this in an instance or a fight: it comes back after.",
	notNow = "Not now: the game holds this back in a fight, an encounter or an instance.",
	removeAsk = "Remove %s from the guild?", kickAsk = "Remove %s from %s?", leaveAsk = "Leave %s?",
	leaderAsk = "Make %s the Guild Master? You give the guild to them.",
	addFriend = "Add Friend", ignore = "Ignore", unignore = "Stop Ignoring", setLeader = "Make Guild Master",
	leaveGuild = "Leave Guild", leaveCommunity = "Leave Community", role = "Make %s",
	search = "Search members", none = "No members match.",
	sticky = "Make Sticky", unsticky = "Remove Sticky", stickyTip = "Right-click: %s", linkTip = "Shift-click: link it in chat.",
	achievementTip = "Click: open the achievement.",
	eventTip = "Click: open the calendar on it.", lastHour = "less than an hour",
	editTip = "Write it; Enter (or Save) keeps it, Escape leaves it as it was.",
	chatTip = "Click a name to whisper, right-click it for their page.",
}
Page.TEXT = TEXT

-- the ribbons: key, icon, name
local RIBBON = {
	chat = { "Interface\\Icons\\UI_Chat", "chat" },
	roster = { "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend", "roster" },
	info = { "Interface\\Icons\\INV_Misc_ScrollUnrolled01", "info" },
}
local GUILD_VIEWS = { "chat", "roster", "info" }
local CLUB_VIEWS = { "chat", "roster" }

--------------------------------------------------------------------------------
-- the data: the clubs, the picked club's members, streams, lines, events, news
--------------------------------------------------------------------------------

-- club: the picked club's id (nil: the first there); view: its ribbon; picked[club]: the member shown; stream[club]:
-- the channel shown; invite: an invitation's club shown in place of a club
local D = { view = "chat", picked = {}, stream = {}, sort = "name", rev = false, search = nil, log = false,
	stage = {}, newsTop = 0 }
Page.D = D
local C = { clubs = {}, invites = {}, members = {}, byId = {}, rows = {}, online = 0, total = 0, events = {},
	news = {}, logs = {}, streams = {} }
Page.C = C
local P = { ribbons = {}, online = {}, events = {}, news = {}, logs = {}, streams = {}, sort = {}, foot = {}, drop = {} }
Page.parts = P
local list

-- the book's own Show Offline (Book.M's profile), off until switched on (the game's is a CVar: never written)
local function ShowOffline()
	local db = Book.M and Book.M.db
	return db and db.guildOffline == true or false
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
	return Yes(Call(API("C_ChatInfo", "InChatMessagingLockdown")))
end
Page.Restricted = Restricted

-- the club reads secret now (an instance's chat lockdown): kept as they were read
local function Lockdown()
	return Yes(Call(API("C_ChatInfo", "InChatMessagingLockdown")))
end

local function Guild()
	return Num(Club("GetGuildClubId"))
end

local function IsGuild(id)
	return id ~= nil and id == C.guild
end

local function ClubOf(id)
	for _, c in ipairs(C.clubs) do
		if c.id == id then
			return c
		end
	end
	return nil
end

-- the class file and name of a class id; the race's name
local function ClassOf(id)
	id = Num(id)
	local info = id and Call(API("C_CreatureInfo", "GetClassInfo"), id)
	if type(info) == "table" then
		return Txt(info.classFile), Txt(info.className)
	end
	return nil, nil
end

local function RaceOf(id)
	id = Num(id)
	local info = id and Call(API("C_CreatureInfo", "GetRaceInfo"), id)
	return type(info) == "table" and Txt(info.raceName) or nil
end

-- a class's colour as an ink on the parchment (its hue kept), r, g, b; nil for none
local function NameInk(file)
	local QI = MelloUI.QuestInk
	if not (QI and QI.NameInkOf and QI.ClassColour) or not file then
		return nil
	end
	local r, g, b = QI.ClassColour(file)
	if not r then
		return nil
	end
	return QI.NameInkOf(r, g, b)
end

local function InkCode(r, g, b)
	return ("|cff%02x%02x%02x"):format(floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

local function Ink(role)
	local QI = MelloUI.QuestInk
	local c = QI and QI.INK and QI.INK[role]
	if c then
		return c[1], c[2], c[3]
	end
	return 0.23, 0.17, 0.11
end

-- "N days ago" for a member offline (the game's own words where it has them)
local function LastOnline(m)
	local y, mo, d, h = m.lastY or 0, m.lastM or 0, m.lastD or 0, m.lastH or 0
	local util = rawget(_G, "TimeUtil")
	local s = util and Call(util.GetRecentTimeDate, y, mo, d, h)
	if type(s) == "string" and s ~= "" then
		return s
	end
	if y > 0 then
		return ("%d yr"):format(y)
	elseif mo > 0 then
		return ("%d mo"):format(mo)
	elseif d > 0 then
		return ("%d days"):format(d)
	elseif h > 0 then
		return ("%d hr"):format(h)
	end
	return Tr(TEXT.lastHour)
end

local function RoleName(role)
	role = Num(role)
	return role and ROLE[role] and G(ROLE[role][1], ROLE[role][2]) or ""
end

-- the clubs you are in (the guild first, then your favourites, then by name), the invitations to you
local function ReadClubs()
	if Lockdown() then
		return
	end
	C.guild = Guild()
	wipe(C.clubs)
	local subs = Club("GetSubscribedClubs")
	if type(subs) == "table" then
		for _, info in ipairs(subs) do
			local id = type(info) == "table" and Num(info.clubId)
			if id then
				C.clubs[#C.clubs + 1] = { id = id, name = Txt(info.name) or "", kind = Num(info.clubType),
					about = Txt(info.description) or "", broadcast = Txt(info.broadcast) or "",
					fav = Num(info.favoriteTimeStamp) or 0, count = Num(info.memberCount) }
			end
		end
	end
	table.sort(C.clubs, function(a, b)
		if (a.id == C.guild) ~= (b.id == C.guild) then
			return a.id == C.guild
		end
		if (a.fav > 0) ~= (b.fav > 0) then
			return a.fav > 0
		end
		if a.fav ~= b.fav then
			return a.fav > b.fav
		end
		return a.name:lower() < b.name:lower()
	end)
	wipe(C.invites)
	local inv = Club("GetInvitationsForSelf")
	if type(inv) == "table" then
		for _, i in ipairs(inv) do
			local club = type(i) == "table" and i.club
			local id = type(club) == "table" and Num(club.clubId)
			if id then
				local who = type(i.inviter) == "table" and Txt(i.inviter.name) or ""
				C.invites[#C.invites + 1] = { id = id, name = Txt(club.name) or "", about = Txt(club.description) or "",
					by = who }
			end
		end
	end
	-- an invitation just accepted: its club once the game has it; the picked club still yours (a club left: the first)
	if D.pending and ClubOf(D.pending) then
		D.club, D.pending = D.pending, nil
	end
	if D.club and not ClubOf(D.club) then
		D.club = nil
	end
	if not D.club and not D.invite then
		D.club = C.clubs[1] and C.clubs[1].id or nil
	end
end
Page.ReadClubs = ReadClubs

-- a member of the picked club as the page keeps it (plain values only)
local function Member(clubId, id)
	local info = Club("GetMemberInfo", clubId, id)
	if type(info) ~= "table" then
		return nil
	end
	local file, className = ClassOf(info.classID)
	local presence = Num(info.presence) or PRESENCE.unknown
	local m = { id = id, name = Txt(info.name) or "", guid = Txt(info.guid), level = Num(info.level), file = file,
		className = className or "", race = RaceOf(info.race) or "", zone = Txt(info.zone) or "", presence = presence,
		online = presence == PRESENCE.online or presence == PRESENCE.mobile or presence == PRESENCE.away
			or presence == PRESENCE.busy,
		note = Txt(info.memberNote) or "", onote = Txt(info.officerNote), self = Yes(info.isSelf),
		remote = Yes(info.isRemoteChat) or presence == PRESENCE.mobile, role = Num(info.role),
		lastY = Num(info.lastOnlineYear), lastM = Num(info.lastOnlineMonth), lastD = Num(info.lastOnlineDay),
		lastH = Num(info.lastOnlineHour) }
	if IsGuild(clubId) then
		m.rank, m.order = Txt(info.guildRank) or "", Num(info.guildRankOrder) or 99
	else
		m.rank, m.order = RoleName(m.role), m.role or 99
	end
	return m
end

-- the picked club's members (asked again on its events; kept as they were in the chat lockdown)
local function ReadMembers()
	if Lockdown() then
		return
	end
	wipe(C.members)
	wipe(C.byId)
	C.online, C.total, C.me = 0, 0, nil
	local id = D.club
	C.ready = id ~= nil and Club("AreMembersReady", id) ~= false
	local ids = id and Club("GetClubMembers", id)
	if type(ids) ~= "table" then
		return
	end
	for _, mid in ipairs(ids) do
		mid = Num(mid)
		local m = mid and Member(id, mid)
		if m then
			C.members[#C.members + 1] = m
			C.byId[mid] = m
			C.total = C.total + 1
			if m.online then
				C.online = C.online + 1
			end
			if m.self then
				C.me = m
			end
		end
	end
end
Page.ReadMembers = ReadMembers

-- the members in the list's order: the sort plate's (again: reversed), the name after it
local SORTS = {
	name = function(a, b)
		return nil
	end,
	level = function(a, b)
		if (a.level or 0) ~= (b.level or 0) then
			return (a.level or 0) > (b.level or 0)
		end
		return nil
	end,
	zone = function(a, b)
		if a.online ~= b.online then
			return a.online
		end
		if a.online then
			if a.zone ~= b.zone then
				return a.zone < b.zone
			end
		else
			local ka = (a.lastY or 0) * 400000 + (a.lastM or 0) * 32000 + (a.lastD or 0) * 1000 + (a.lastH or 0)
			local kb = (b.lastY or 0) * 400000 + (b.lastM or 0) * 32000 + (b.lastD or 0) * 1000 + (b.lastH or 0)
			if ka ~= kb then
				return ka < kb
			end
		end
		return nil
	end,
	rank = function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		end
		return nil
	end,
}

local function Sorted(a, b)
	local first = SORTS[D.sort](a, b)
	if first == nil then
		local na, nb = a.name:lower(), b.name:lower()
		if na == nb then
			return a.id < b.id
		end
		first = na < nb
	end
	if D.rev then
		return not first
	end
	return first
end

local function Matches(m)
	local s = D.search
	return not s or s == "" or m.name:lower():find(s:lower(), 1, true) ~= nil
end

-- the list's rows: the members shown (Show Offline, the search), sorted
local order = {}
local function Flatten()
	wipe(order)
	local offline = ShowOffline()
	for _, m in ipairs(C.members) do
		if (m.online or offline or (D.search and D.search ~= "")) and Matches(m) then
			order[#order + 1] = m
		end
	end
	table.sort(order, Sorted)
	local rows = C.rows
	for i, m in ipairs(order) do
		local d = rows[i] or { kind = "member", depth = 1, pick = true, h = L.ROW, inkX = 0, inkEnd = 2 }
		d.index, d.name, d.m = m.id, "", m
		rows[i] = d
	end
	for i = #order + 1, #rows do
		rows[i] = nil
	end
end
Page.Flatten = Flatten

-- the picked member (the picked club's), else nil
local function Picked()
	local id = D.club and D.picked[D.club]
	return id and C.byId[id] or nil
end
Page.Picked = Picked

-- the channels of the picked club; the shown one (the first, else the one picked before)
local function ReadStreams()
	if Lockdown() then
		return
	end
	wipe(C.streams)
	local id = D.club
	local list_ = id and Club("GetStreams", id)
	if type(list_) == "table" then
		for _, s in ipairs(list_) do
			local sid = type(s) == "table" and Num(s.streamId)
			if sid then
				C.streams[#C.streams + 1] = { id = sid, name = Txt(s.name) or "", kind = Num(s.streamType) }
			end
		end
	end
	table.sort(C.streams, function(a, b)
		if (a.kind or 9) ~= (b.kind or 9) then
			return (a.kind or 9) < (b.kind or 9)
		end
		return a.id < b.id
	end)
end

local function Stream()
	local id = D.club
	if not id then
		return nil
	end
	local want = D.stream[id]
	for _, s in ipairs(C.streams) do
		if s.id == want then
			return want
		end
	end
	return C.streams[1] and C.streams[1].id or nil
end
Page.Stream = Stream

-- the guild's calendar events (up to 7, as the game's news column): their day, time, title and icon
local function ReadEvents()
	wipe(C.events)
	if not IsGuild(D.club) then
		return
	end
	local n = Num(Call(API("C_Calendar", "GetNumGuildEvents"))) or 0
	local today = date("*t")
	local weekdays = rawget(_G, "CALENDAR_WEEKDAY_NAMES")
	for i = 1, min(7, n) do
		local e = Call(API("C_Calendar", "GetGuildEventInfo"), i)
		if type(e) == "table" then
			local day, month, wd = Num(e.monthDay) or 0, Num(e.month) or 0, Num(e.weekday) or 1
			local when
			if today.day == day and today.month == month then
				when = G("GUILD_EVENT_TODAY", "Today")
			else
				local year = today.year + (month < today.month and 1 or 0)
				local at = time({ year = year, month = month, day = day })
				local name = type(weekdays) == "table" and weekdays[wd] or ""
				if at - time() < 6 * 24 * 3600 then
					when = name
				else
					when = G("GUILD_NEWS_DATE", "%s %d/%d"):format(name, day, month)
				end
			end
			local clock = Global("GameTime_GetFormattedTime", Num(e.hour) or 0, Num(e.minute) or 0, true)
				or ("%02d:%02d"):format(Num(e.hour) or 0, Num(e.minute) or 0)
			C.events[#C.events + 1] = { index = i, title = Txt(e.title) or "", when = when .. " " .. clock,
				icon = Safe.Value(e.texture) }
		end
	end
end

-- the guild news (the game's sorted list: headers for each day, sticky ones first); its kinds by the game's own numbers
-- (GuildUtil.lua's NEWS_*: Forever's are not the retail client's -- 0 a guild achievement, 3 an item looted)
local NK = {}
for key, forever in pairs({ GUILD_ACHIEVEMENT = 0, PLAYER_ACHIEVEMENT = 1, DUNGEON_ENCOUNTER = 2, ITEM_LOOTED = 3,
	ITEM_CRAFTED = 4, ITEM_PURCHASED = 5, GUILD_LEVEL = 6, GUILD_CREATE = 7, LEGENDARY_LOOTED = 8 }) do
	local v = rawget(_G, "NEWS_" .. key)
	NK[key] = type(v) == "number" and v or forever
end
local NEWS_LOOT = { [NK.ITEM_LOOTED] = true, [NK.ITEM_CRAFTED] = true, [NK.ITEM_PURCHASED] = true,
	[NK.LEGENDARY_LOOTED] = true }
local function ReadNews()
	wipe(C.news)
	if not IsGuild(D.club) then
		return
	end
	local n = Num(Global("GetNumGuildNews")) or 0
	for i = 1, n do
		local info = GI("GetGuildNewsInfo", i)
		if type(info) == "table" then
			local kind = Num(info.newsType)
			local what = Txt(info.whatText)
			local who = Txt(info.whoText) or G("UNKNOWN", "Unknown")
			local text, achievement
			local data = type(info.data) == "table" and info.data or {}
			if Yes(info.isHeader) then
				local wd = rawget(_G, "CALENDAR_WEEKDAY_NAMES")
				text = G("GUILD_NEWS_DATE", "%s %d/%d"):format(type(wd) == "table" and wd[(Num(info.weekday) or 0) + 1] or "",
					(Num(info.day) or 0) + 1, (Num(info.month) or 0) + 1)
			else
				local text2
				achievement = kind == NK.PLAYER_ACHIEVEMENT or kind == NK.GUILD_ACHIEVEMENT
				if what and kind and NEWS_LOOT[kind] then
					text2 = what
				elseif what and kind == NK.PLAYER_ACHIEVEMENT then
					text2 = "[" .. what .. "]"
				elseif what and kind == NK.GUILD_ACHIEVEMENT then
					who = "[" .. what .. "]"   -- (only the achievement's name, as the game)
				elseif what and kind == NK.DUNGEON_ENCOUNTER then
					local diff = Num(data[3])
					local heroic, mythic
					if diff then
						heroic, mythic = select(5, Global("GetDifficultyInfo", diff))
					end
					text2 = G(heroic and "GUILD_NEWS_DUNGEON_ENCOUNTER_HEROIC" or mythic and "GUILD_NEWS_DUNGEON_ENCOUNTER_MYTHIC"
						or "GUILD_NEWS_DUNGEON_ENCOUNTER_NORMAL", "%s"):format(what)
				elseif not what and kind ~= NK.GUILD_CREATE then
					text2 = G("UNKNOWN", "Unknown")
				end
				local fmt = kind and rawget(_G, "GUILD_NEWS_FORMAT" .. kind)
				text = type(fmt) == "string" and fmt:format(who, text2 or "") or (who .. " " .. (text2 or ""))
			end
			C.news[#C.news + 1] = { index = i, header = Yes(info.isHeader), sticky = Yes(info.isSticky), kind = kind,
				text = text, link = (kind and NEWS_LOOT[kind]) and what or nil, id = Num(info.newsDataID),
				achievement = achievement and Num(info.newsDataID) or nil, what = what,
				zone = kind == NK.DUNGEON_ENCOUNTER and Num(data[1]) or nil }
		end
	end
end

-- the guild's event log, newest first (the game's own lines)
local LOG_FORMAT = { invite = "GUILDEVENT_TYPE_INVITE", join = "GUILDEVENT_TYPE_JOIN", promote = "GUILDEVENT_TYPE_PROMOTE",
	demote = "GUILDEVENT_TYPE_DEMOTE", remove = "GUILDEVENT_TYPE_REMOVE", quit = "GUILDEVENT_TYPE_QUIT" }
local function ReadLog()
	wipe(C.logs)
	local n = Num(Global("GetNumGuildEvents")) or 0
	for i = n, 1, -1 do
		local kind, p1, p2, rank, y, mo, d, h = Global("GetGuildEventInfo", i)
		local fmt = Txt(kind) and rawget(_G, LOG_FORMAT[kind] or "")
		if type(fmt) == "string" then
			local unknown = G("UNKNOWN", "Unknown")
			local ok, line = pcall(string.format, fmt, Txt(p1) or unknown, Txt(p2) or unknown, Txt(rank) or "")
			if ok then
				local m = { lastY = Num(y), lastM = Num(mo), lastD = Num(d), lastH = Num(h) }
				C.logs[#C.logs + 1] = { text = line, when = LastOnline(m) }
			end
		end
	end
end

--------------------------------------------------------------------------------
-- the pieces: texts, plates, chips, the typing bar
--------------------------------------------------------------------------------

local function Texture(parent, layer, sub)
	return parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
end

local function Spells()
	return Book.Pages.spellbook and Book.Pages.spellbook.Shared
end

local function QLKit()
	return Book.Pages.questlog and Book.Pages.questlog.Kit
end

local function TextH(fs)
	return (Safe.Finite(fs:GetStringHeight()) or 0) / U(1)
end

local function Text(parent, font, role, justify, wrap)
	local fs = Book.Text(parent, font, role or "ink")
	fs:SetJustifyH(justify or "LEFT")
	fs:SetJustifyV(wrap and "TOP" or "MIDDLE")
	fs:SetWordWrap(wrap and true or false)
	return fs
end

-- the italic face on a text: a font file the game has not read yet this session answers false at first (the Quest
-- Log's letter, the user's game 2026-12-06): tried again a few times, the member's page drawn again once it holds
local function ItalicFace(fs, tries)
	if MelloUI:SetFace(fs, L.ITALIC, L.NOTE_SIZE, "") then
		if tries and Page.Redraw then
			Page.Redraw()
		end
		return
	end
	tries = (tries or 0) + 1
	if tries <= 5 and C_Timer and C_Timer.After then
		C_Timer.After(0.2, function()
			ItalicFace(fs, tries)
		end)
	end
end

-- the italic hand of the notes (the Quest Log's letter's face; the book's own font first, so never without one)
local function Italic(parent)
	local fs = parent:CreateFontString(nil, "ARTWORK", W.FontObject("GameFontHighlight"))
	ItalicFace(fs)
	Book.Ink(fs, "text")
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(true)
	return fs
end

-- a heading in the red ink
local function Heading(parent)
	local h = Text(parent, "GameFontNormal", "ink")
	Book.Ink(h, "mark")
	return h
end

local function Rule(parent)
	local t = Texture(parent, "ARTWORK", 1)
	local r, g, b = Ink("faded")
	t:SetColorTexture(r, g, b, 0.45)
	return t
end

-- a painted button: the Quest Log's plate under it (three slices at another size), the book's lit and pressed pieces
-- (movable: laid on a frame of its own, every piece relative to it, so b.Move(x, y) moves the plate with its lit and
-- pressed pieces; an Edit plate that follows its heading)
local function Btn_Move(b, x, y)
	Book.Rect(b.anchor, x, y, x + b.w, y + b.h)
end

local function Btn(parent, rect, label, onClick, title, line, movable)
	local rel, r = nil, rect
	local anchor
	if movable then
		anchor = CreateFrame("Frame", nil, parent)
		anchor:SetFrameLevel(parent:GetFrameLevel() + 3)
		Book.Rect(anchor, rect[1], rect[2], rect[3], rect[4])
		r = { 0, 0, rect[3] - rect[1], rect[4] - rect[2] }
		rel = anchor
	end
	local b = Book.Button(anchor or parent, r, label, onClick, title and Tr(title), line and Tr(line), rel)
	local K = QLKit()
	if K and K.Plate then
		b.plate = K.Plate(b, r, rel)
	end
	if r[3] - r[1] ~= 86 or r[4] - r[2] ~= 42 then
		Book.SliceButton(b, r, rel)
	end
	b:SetFrameLevel(parent:GetFrameLevel() + 4)
	if movable then
		b.anchor, b.w, b.h, b.Move = anchor, r[3], r[4], Btn_Move
	end
	return b
end

-- the flyout's chip (the Quest List's group plate): its two cut ends kept, its plain middle stretched
local LayChip, Chip
do
	local function ChipPart(t, x0, x1)
		local c, w = L.CHIP, L.FLY_W
		t:SetTexture(L.FLY)
		t:SetTexCoord(x0 / w, x1 / w, c[2] / w, c[4] / w)
	end

	function LayChip(g, r)
		local c = L.CHIP
		local cap = L.CHIP_CAP * (r[4] - r[2]) / (c[4] - c[2])
		ChipPart(g.l, c[1], c[1] + L.CHIP_CAP)
		ChipPart(g.m, c[1] + L.CHIP_CAP, c[3] - L.CHIP_CAP)
		ChipPart(g.r, c[3] - L.CHIP_CAP, c[3])
		Book.Rect(g.l, r[1], r[2], r[1] + cap, r[4])
		Book.Rect(g.m, r[1] + cap, r[2], r[3] - cap, r[4])
		Book.Rect(g.r, r[3] - cap, r[2], r[3], r[4])
	end

	local function Chip_OnEnter(self)
		if self:IsEnabled() then
			self.lit:Show()
		end
		if self.tipTitle then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.tipTitle)
			if self.tipLine then
				Book.TipLine(self.tipLine)
			end
			GameTooltip:Show()
		end
	end

	local function Chip_OnLeave(self)
		self.lit:Hide()
		GameTooltip_Hide()
	end

	-- a chip with its value and the little arrow (a dropdown: onClick opens its list); arrow false: a plate for a value
	function Chip(parent, r, onClick, arrow)
		local g = CreateFrame("Button", nil, parent)
		g:SetFrameLevel(parent:GetFrameLevel() + 4)
		Book.Rect(g, r[1], r[2], r[3], r[4])
		g.l, g.m, g.r = Texture(g, "ARTWORK", 1), Texture(g, "ARTWORK", 1), Texture(g, "ARTWORK", 1)
		LayChip(g, r)
		g.lit = Book.Piece(g, "lit", "ARTWORK", 2)
		Book.Over(g.lit, r)
		g.lit:Hide()
		local aw = arrow ~= false and L.ARROW or 0
		g.text = Text(g, "GameFontNormal", "plate", arrow ~= false and "LEFT" or "CENTER")
		Book.Rect(g.text, r[1] + 16, r[2], r[3] - 16 - aw - (aw > 0 and 4 or 0), r[4])
		if arrow ~= false then
			g.arrow = Texture(g, "ARTWORK", 3)
			W.Icon(g.arrow, "ctl_dropdown")
			local ay = (r[2] + r[4]) / 2
			Book.Rect(g.arrow, r[3] - 14 - aw, ay - aw / 2, r[3] - 14, ay + aw / 2)
			Perf.SetScript(g, "OnClick", onClick)
			Perf.SetScript(g, "OnEnter", Chip_OnEnter)
			Perf.SetScript(g, "OnLeave", Chip_OnLeave)
		else
			g:EnableMouse(false)
		end
		return g
	end
end

-- the typing bar (the Reputation page's bar frame, its ends kept) with its line on it
local function Bar(parent, r)
	local b = L.BAR
	local g = Book.Slices(parent, "ARTWORK", 0, L.BAR_ART, L.BAR_TEX[1], L.BAR_TEX[2], b, L.TYPE_CAP)
	Book.LaySlices(g, r[1], r[2], r[3], r[4])
	return g
end

local TypeLine
do
	local function Box_OnTextChanged(self)
		if self.hint then
			self.hint:SetShown(self:GetText() == "" and not self:HasFocus())
		end
	end

	local function Box_OnFocusGained(self)
		if self.hint then
			self.hint:Hide()
		end
	end

	local function Box_OnFocusLost(self)
		if self.hint then
			self.hint:SetShown(self:GetText() == "")
		end
	end

	-- a line to type in on the bar at r (picture px): its hint while empty
	function TypeLine(parent, r, hint, maxLetters)
		local bar = Bar(parent, r)
		local box = CreateFrame("EditBox", nil, parent)
		Book.Rect(box, r[1] + 18, r[2] + 4, r[3] - 14, r[4] - 4)
		box:SetFrameLevel(parent:GetFrameLevel() + 6)
		box:SetFontObject(W.FontObject("GameFontHighlight"))
		box:SetAutoFocus(false)
		box:SetMaxLetters(maxLetters or 255)
		box.hint = W.Text(box, "GameFontHighlight")
		Book.Light(box.hint, "faint")
		box.hint:SetPoint("LEFT", 0, 0)
		box.hint:SetText(hint or "")
		box.bar = bar
		Perf.SetScript(box, "OnTextChanged", Box_OnTextChanged)
		Perf.SetScript(box, "OnEditFocusGained", Box_OnFocusGained)
		Perf.SetScript(box, "OnEditFocusLost", Box_OnFocusLost)
		return box
	end
end

-- a class's round icon on a texture (the game's UI-Classes-Circles)
local function ClassIcon(t, file)
	local coords = rawget(_G, "CLASS_ICON_TCOORDS")
	local c = file and type(coords) == "table" and coords[file]
	t:SetShown(c ~= nil)
	if c then
		t:SetTexture(L.CIRCLES)
		t:SetTexCoord(c[1], c[2], c[3], c[4])
	end
end

-- the away / busy mark (the game's friends list marks); nothing for the rest
local PRESENCE_ICON = { [PRESENCE.away] = "Interface\\FriendsFrame\\StatusIcon-Away",
	[PRESENCE.busy] = "Interface\\FriendsFrame\\StatusIcon-DnD" }
local function PresenceIcon(t, m)
	local pic = m and PRESENCE_ICON[m.presence]
	t:SetShown(pic ~= nil)
	if pic then
		t:SetTexture(pic)
	end
end

-- a name in its class ink (offline: the faded ink)
local function NameColour(fs, m)
	if m and not m.online then
		Book.Ink(fs, "faded")
		return
	end
	local r, g, b = NameInk(m and m.file)
	if r then
		fs:SetTextColor(r, g, b)
	else
		Book.Ink(fs, "title")
	end
end

local function Width(fs)
	local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
	return (Safe.Finite(w) or 0) / U(1)
end

local function Clicked()
	local ok, b = pcall(rawget(_G, "GetMouseButtonClicked") or error)
	return ok and b or "LeftButton"
end

-- a link put in the chat's typing line (the game's Shift-click)
local function LinkInChat(link)
	local util = rawget(_G, "ChatFrameUtil")
	if util and util.InsertLink then
		return Call(util.InsertLink, link)
	end
	return Global("ChatEdit_InsertLink", link)
end

local function Whisper(name)
	local util = rawget(_G, "ChatFrameUtil")
	if util and util.SendTell then
		Call(util.SendTell, name)
	else
		Global("ChatFrame_SendTell", name)
	end
end

--------------------------------------------------------------------------------
-- the menus: one tray (the Spellbook's options tray, its cog put away) for More, Preferred Play's lists and the
-- news filters; the community switch's own plates under the banner
--------------------------------------------------------------------------------

local menu = { rows = {}, at = { 0, 0, 0 } }
Page.menu = menu   -- (the tests)

-- the tray opened at (x0, y0)-(x1) with rows (the tray's: label, kind "do" | "check", ticked, dim, tip, click)
local function OpenMenu(x0, y0, x1, rows, from)
	local T = P.menu
	if not T then
		return
	end
	menu.from = from
	menu.at[1], menu.at[2], menu.at[3] = x0, y0, x1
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

-- the switch: a plate for each club, each invitation, Join or Create Community and the Guild Finder where the game has
-- them; the shown club's lit; a click turns to it
local DropOpen
local function DropRows()
	local rows = {}
	for _, c in ipairs(C.clubs) do
		rows[#rows + 1] = { label = c.name, club = c.id, lit = not D.invite and c.id == D.club }
	end
	for _, i in ipairs(C.invites) do
		rows[#rows + 1] = { label = Tr(TEXT.invitationTo):format(i.name), invite = i.id, lit = D.invite == i.id, green = true }
	end
	local canChar = Yes(Club("ShouldAllowClubType", EnumOf("ClubType", "Character", 1)))
	local canBnet = Yes(Club("ShouldAllowClubType", KIND.bnet))
	if canChar or canBnet then
		rows[#rows + 1] = { label = Tr(TEXT.join), join = true }
	end
	if Yes(Call(API("C_ClubFinder", "IsEnabled"))) then
		rows[#rows + 1] = { label = G("GUILD_FINDER", TEXT.finder), finder = true }
	end
	return rows
end
Page.DropRows = DropRows

local function DropKey(key)
	if key == "ESCAPE" and P.dropFrame and P.dropFrame:IsShown() then
		P.dropFrame:Hide()
		MelloUI:PlayUISound("menu_close")
		return true
	end
	return false
end

local DropPick
local function Drop_OnClick(self)
	local r = self.row
	if not r then
		return
	end
	MelloUI:PlayUISound("click")
	DropPick(r)
end

local function Drop_OnEnter(self)
	self.band:Show()
end

local function Drop_OnLeave(self)
	self.band:Hide()
end

local function DropRow(i)
	local f = P.dropFrame
	local b = P.drop[i]
	if b then
		return b
	end
	b = CreateFrame("Button", nil, f)
	b:SetFrameLevel(f:GetFrameLevel() + 2)
	local x0, y0, x1 = L.DROP[1], L.DROP[2] + (i - 1) * L.DROP_ROW, L.DROP[3]
	Book.Rect(b, x0, y0, x1, y0 + 34)
	b.l = MelloUI.Book.Tree.Atlas(b, "group", "ARTWORK", 1)
	b.r = MelloUI.Book.Tree.Atlas(b, "group", "ARTWORK", 1)
	MelloUI.Book.Tree.Ends(b.l, b.r, "group", x0, y0, x1 - x0)
	b.band = Book.Piece(b, "band", "ARTWORK", 2)
	Book.Rect(b.band, x0 - 20, y0 - 3, x1 + 20, y0 + 37)
	b.band:Hide()
	b.text = Text(b, "GameFontNormal", "plate", "CENTER")
	Book.Rect(b.text, x0 + 30, y0, x1 - 30, y0 + 34)
	Perf.SetScript(b, "OnClick", Drop_OnClick)
	Perf.SetScript(b, "OnEnter", Drop_OnEnter)
	Perf.SetScript(b, "OnLeave", Drop_OnLeave)
	P.drop[i] = b
	return b
end

function DropOpen(on)
	local f = P.dropFrame
	if not f then
		return
	end
	if not on then
		f:Hide()
		return
	end
	CloseMenu()
	local rows = DropRows()
	for i, r in ipairs(rows) do
		local b = DropRow(i)
		b.row = r
		b.text:SetText(r.label)
		Book.Fit(b.text, U(L.DROP[3] - L.DROP[1] - 60))
		if r.lit then
			Book.Light(b.text, "lit")
		elseif r.green then
			b.text:SetTextColor(0.66, 0.9, 0.59)
		else
			Book.Light(b.text, "plate")
		end
		b:Show()
	end
	for i = #rows + 1, #P.drop do
		P.drop[i].row = nil
		P.drop[i]:Hide()
	end
	Book.Rect(f.back, L.DROP[1] - L.DROP_PAD, L.DROP[2] - L.DROP_PAD / 2, L.DROP[3] + L.DROP_PAD,
		L.DROP[2] + (#rows - 1) * L.DROP_ROW + 34 + L.DROP_PAD / 2)
	f:Show()
	MelloUI:PlayUISound("menu_open")
end
Page.DropOpen = DropOpen

local function Drop_OnShow(self)
	pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
	if MelloUI.LendKeyboard then
		MelloUI:LendKeyboard(DropKey, { polite = true })
	end
	if Book.Pad and Book.Pad.Steps then
		Book.Pad.Steps(true)
	end
end

local function Drop_OnHide(self)
	pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN")
	if MelloUI.TakeBackKeyboard then
		MelloUI:TakeBackKeyboard(DropKey)
	end
	if Book.Pad and Book.Pad.Steps then
		Book.Pad.Steps(false, P.title)
	end
end

local function Drop_OnEvent(self, event)
	if event == "GLOBAL_MOUSE_DOWN" and not (self:IsMouseOver() or (P.title and P.title:IsMouseOver())) then
		self:Hide()
	end
end

--------------------------------------------------------------------------------
-- the views' drawing
--------------------------------------------------------------------------------

local Update, DrawRoster, DrawMember, DrawChatPage, DrawInfo, DrawLines

local function ClubName()
	if D.invite then
		for _, i in ipairs(C.invites) do
			if i.id == D.invite then
				return i.name
			end
		end
	end
	local c = D.club and ClubOf(D.club)
	return c and c.name or nil
end

local function Views()
	if D.invite or not D.club then
		return {}
	end
	return IsGuild(D.club) and GUILD_VIEWS or CLUB_VIEWS
end
Page.Views = Views

-- the banner: the club's name and the switch's arrow just after it
local function DrawTitle()
	local name = ClubName() or G("COMMUNITIES_FRAME_TITLE", TEXT.communities)
	P.titleText:SetText(name)
	Book.Fit(P.titleText, U(L.TITLE[3] - L.TITLE[1] - L.ARROW - 12))
	local w = min(Width(P.titleText), L.TITLE[3] - L.TITLE[1] - L.ARROW - 12)
	local cx, cy = (L.TITLE[1] + L.TITLE[3]) / 2, (L.TITLE[2] + L.TITLE[4]) / 2
	local x = cx + w / 2 + 8
	Book.Rect(P.titleArrow, x, cy - L.ARROW / 2, x + L.ARROW, cy + L.ARROW / 2)
end

local function DrawRibbons()
	local views = Views()
	for i, r in ipairs(P.ribbons) do
		local key = views[i]
		r:SetShown(key ~= nil)
		r.art:SetShown(key ~= nil)
		if key then
			if r.view ~= key then
				r.view = key
				local rb = RIBBON[key]
				r.icon:SetTexture(rb[1])
				local name = key == "info" and G("GUILD_INFORMATION", TEXT.info) or Tr(TEXT[rb[2]])
				if key == "info" then
					name = Tr(TEXT.info)
				end
				r.label:SetText(name)
				Book.Fit(r.label, U(r.nameW))
				Book.Tip(r, name)
			end
			local on = key == D.view
			r.rest:SetShown(not on)
			r.lit:SetShown(on)
			Book.Light(r.label, on and "lit" or "plate")
		end
	end
end

-- the hall's left page: the club's name, the message of the day (or what it is about), coming up, online now
local HallRow_OnLeave, HallRow, EventRow
do
	local function HallRow_OnClick(self)
		local m = self.m
		if not m then
			return
		end
		D.picked[D.club] = m.id
		Page.SetView("roster")
	end

	local function HallRow_OnEnter(self)
		self.band:Show()
		local m = self.m
		if m then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(m.name)
			Book.TipLine(Tr(TEXT.who):format(m.level or 0, m.race, m.className))
			if m.rank ~= "" then
				Book.TipLine(m.rank, "NORMAL_FONT_COLOR")
			end
			GameTooltip:Show()
		end
	end

	function HallRow_OnLeave(self)
		self.band:Hide()
		GameTooltip_Hide()
	end

	function HallRow(i)
		local r = P.online[i]
		if r then
			return r
		end
		r = CreateFrame("Button", nil, P.chat)
		r:SetFrameLevel(P.chat:GetFrameLevel() + 3)
		r.band = Book.Piece(r, "band", "BACKGROUND")
		r.band:SetAlpha(L.BAND_A)
		r.band:Hide()
		r.icon = Texture(r, "ARTWORK", 1)
		r.pres = Texture(r, "ARTWORK", 1)
		r.nm = Text(r, "GameFontHighlight", "ink")
		r.zone = Text(r, "GameFontHighlightSmall", "ink", "RIGHT")
		Book.Ink(r.zone, "faded")
		Perf.SetScript(r, "OnClick", HallRow_OnClick)
		Perf.SetScript(r, "OnEnter", HallRow_OnEnter)
		Perf.SetScript(r, "OnLeave", HallRow_OnLeave)
		P.online[i] = r
		return r
	end

	local function Event_OnClick(self)
		if InCombatLockdown() or not self.e then
			return
		end
		MelloUI:PlayUISound("click")
		local cal = rawget(_G, "CalendarFrame")
		if not (cal and cal:IsShown()) then
			Global("ToggleCalendar")
		end
		Global("CalendarFrame_OpenToGuildEventIndex", self.e.index)
	end

	local function Event_OnEnter(self)
		self.band:Show()
		if self.e then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.e.title)
			Book.TipLine(self.e.when, "NORMAL_FONT_COLOR")
			Book.TipLine(Tr(TEXT.eventTip))
			GameTooltip:Show()
		end
	end

	function EventRow(i)
		local r = P.events[i]
		if r then
			return r
		end
		r = CreateFrame("Button", nil, P.chat)
		r:SetFrameLevel(P.chat:GetFrameLevel() + 3)
		r.band = Book.Piece(r, "band", "BACKGROUND")
		r.band:SetAlpha(L.BAND_A)
		r.band:Hide()
		r.icon = Texture(r, "ARTWORK", 1)
		r.rim = Texture(r, "ARTWORK", 2)
		r.title = Text(r, "GameFontHighlight", "ink")
		r.when = Text(r, "GameFontHighlightSmall", "ink", "RIGHT")
		Book.Ink(r.when, "faded")
		Perf.SetScript(r, "OnClick", Event_OnClick)
		Perf.SetScript(r, "OnEnter", Event_OnEnter)
		Perf.SetScript(r, "OnLeave", HallRow_OnLeave)
		P.events[i] = r
		return r
	end
end

-- an icon in the Spellbook's slot rim at (x, y), `px` the icon's size
local function Rimmed(r, x, y, px, rel)
	local S = Spells()
	local kx, ky = 87 / 72, 78 / 69
	local w, h = px * kx, px * ky
	if S and S.InFrame then
		S.InFrame(r.rim, r.icon, x - (w - px) / 2, y - (h - px) / 2, x - (w - px) / 2 + w, y - (h - px) / 2 + h, rel)
	else
		Book.Rect(r.icon, x, y, x + px, y + px, rel)
	end
end

-- (the Group Finder window's pieces are this page's: BookGroupFinder.lua)
Page.Kit = { Text = Text, Italic = Italic, Heading = Heading, Rule = Rule, Btn = Btn, Chip = Chip, LayChip = LayChip,
	Bar = Bar, TypeLine = TypeLine, ClassIcon = ClassIcon, NameInk = NameInk, Width = Width, Clicked = Clicked,
	Whisper = Whisper, Rimmed = Rimmed, Restricted = Restricted, Ink = Ink, LinkInChat = LinkInChat }

-- the message of the day (or a community's about) laid at y on the page's column; -> the y after it
local function LayMotd(parts, x0, x1, y, head, text, canEdit)
	parts.head:SetText(Tr(head))
	Book.Rect(parts.head, x0, y, x1 - L.EDIT_W - 8, y + L.HEAD_H)
	parts.edit:SetShown(canEdit)
	if canEdit then
		parts.edit:Move(x1 - L.EDIT_W, y - 5)
	end
	y = y + L.HEAD_H + 4
	local editing = parts.box and parts.box:IsShown()
	parts.text:ClearAllPoints()
	parts.text:SetPoint("TOPLEFT", Book.frame, "TOPLEFT", U(x0 + L.IN), -U(y))
	parts.text:SetWidth(U(x1 - x0 - L.IN))
	parts.text:SetText(text ~= "" and text or " ")
	parts.text:SetShown(not editing)
	local h = max(TextH(parts.text), 20)
	if editing then
		h = max(h, parts.box:IsMultiLine() and 160 or 24)
		Book.Rect(parts.box, x0 + L.IN, y, x1, y + h)
		Book.Rect(parts.boxBand, x0 - 4, y - 4, x1 + 4, y + h + 4)
	end
	return y + h
end

-- who is online now: rows from y until the page's foot; the rest as "and N more: Roster"
local function LayOnline(y)
	local x0, x1 = L.LX, L.LX1
	local shown, room = 0, floor((860 - 30 - y) / L.ONLINE)
	local online = {}
	for _, m in ipairs(C.members) do
		if m.online then
			online[#online + 1] = m
		end
	end
	table.sort(online, function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		end
		return a.name:lower() < b.name:lower()
	end)
	local fit = #online > room and room - 1 or #online
	for i = 1, max(fit, 0) do
		local m = online[i]
		local r = HallRow(i)
		r.m = m
		Book.Rect(r, x0, y, x1, y + L.ONLINE)
		Book.Rect(r.band, 0, -2, x1 - x0, L.ONLINE + 2, r)
		Book.Rect(r.icon, L.IN, 3, L.IN + 20, 23, r)
		ClassIcon(r.icon, m.file)
		r.nm:SetText(m.name)
		NameColour(r.nm, m)
		Book.Rect(r.nm, 34, 0, 260, L.ONLINE, r)
		local w = min(Width(r.nm), 226)
		Book.Rect(r.pres, 34 + w + 5, 5, 34 + w + 21, 21, r)
		PresenceIcon(r.pres, m)
		r.zone:SetText(m.remote and Tr(TEXT.mobile) or m.zone)
		Book.Rect(r.zone, 270, 0, x1 - x0 - 4, L.ONLINE, r)
		r:Show()
		shown = i
		y = y + L.ONLINE
	end
	for i = shown + 1, #P.online do
		P.online[i].m = nil
		P.online[i]:Hide()
	end
	local rest = #online - shown
	P.moreOnline:SetShown(rest > 0)
	if rest > 0 then
		P.moreOnline.text:SetText(Tr(TEXT.more):format(rest))
		Book.Rect(P.moreOnline, x0, y + 2, x1, y + 26)
	end
end

function DrawChatPage()
	local club = D.club and ClubOf(D.club)
	if not club then
		return
	end
	local guild = IsGuild(club.id)
	P.nameL:SetText(club.name)
	Book.Fit(P.nameL, U(L.NAME_L[3] - L.NAME_L[1]))
	local you = C.me and C.me.rank ~= "" and C.me.rank
	P.subL:SetText(you and Tr(TEXT.subYou):format(C.online, C.total, you) or Tr(TEXT.sub):format(C.online, C.total))
	-- the message of the day: the guild's broadcast (the game's own GetMOTD may not be called by an addon in a
	-- restriction; the guild's club carries the same words); a community: what it is about
	local y = 348
	if guild then
		y = LayMotd(P.hallMotd, L.LX, L.LX1, y, TEXT.motd, club.broadcast, Yes(Global("CanEditMOTD")))
	else
		y = LayMotd(P.hallMotd, L.LX, L.LX1, y, TEXT.about, club.about, false)
	end
	y = y + L.GAP
	-- coming up (the guild calendar)
	local n = 0
	if guild and #C.events > 0 then
		P.eventsHead:SetText(Tr(TEXT.comingUp))
		Book.Rect(P.eventsHead, L.LX, y, L.LX1, y + L.HEAD_H)
		P.eventsHead:Show()
		y = y + L.HEAD_H + 4
		for i = 1, min(3, #C.events) do
			local e = C.events[i]
			local r = EventRow(i)
			r.e = e
			Book.Rect(r, L.LX, y, L.LX1, y + L.EVENT - 4)
			Book.Rect(r.band, 0, -2, L.LX1 - L.LX, L.EVENT - 2, r)
			Rimmed(r, 4, 4, L.ICON, r)
			r.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_Note_01")
			r.title:SetText(e.title)
			Book.Rect(r.title, 50, 0, 300, L.EVENT - 4, r)
			r.when:SetText(e.when)
			Book.Rect(r.when, 300, 0, L.LX1 - L.LX - 4, L.EVENT - 4, r)
			r:Show()
			n = i
			y = y + L.EVENT
		end
		y = y + 16
	else
		P.eventsHead:Hide()
	end
	for i = n + 1, #P.events do
		P.events[i]:Hide()
	end
	-- online now
	P.onlineHead:SetText(Tr(TEXT.onlineNow))
	Book.Rect(P.onlineHead, L.LX, y, L.LX1, y + L.HEAD_H)
	LayOnline(y + L.HEAD_H + 2)
	-- the right page: the chat
	P.nameR:SetText(guild and Tr(TEXT.guildChat) or Tr(TEXT.chat))
	Book.Fit(P.nameR, U(L.NAME_R[3] - L.NAME_R[1]))
	local want = Stream()
	local s = L.STREAMS
	for i = 1, 4 do
		local b = P.streams[i]
		local st = C.streams[i]
		b:SetShown(st ~= nil)
		if st then
			b.sid = st.id
			b.text:SetText(st.name)
			Book.Fit(b.text, U(s[3] - 20))
			b:SetPicked(st.id == want)
		end
	end
	local hint = guild and Tr(TEXT.say) or Tr(TEXT.sayTo):format(club.name)
	P.type.hint:SetText(hint)
	P.type:SetEnabled(want ~= nil)
end

-- the roster's left page: its name, the count, Show Offline, the sort plates, the list
function DrawRoster()
	P.nameL:SetText(Tr(TEXT.roster))
	Book.Fit(P.nameL, U(L.NAME_L[3] - L.NAME_L[1]))
	P.count:SetText(Tr(TEXT.sub):format(C.online, C.total))
	MelloUI.Book.Tree.SetCheck(P.offline, true, ShowOffline())
	for _, b in ipairs(P.sort) do
		b:SetPicked(b.key == D.sort)
	end
	local guild = IsGuild(D.club)
	local privileges = D.club and Club("GetClubPrivileges", D.club)
	local canInvite = guild and Yes(Global("CanGuildInvite"))
		or (not guild and type(privileges) == "table" and Yes(privileges.canSendInvitation))
	local typing = P.inviteBox.frame:IsShown()
	P.inviteBtn:SetShown(canInvite and not typing)
	P.settingsBtn:SetShown(guild and not typing)
	P.loading:SetShown(not C.ready and #C.rows == 0)
	P.noMatch:SetShown(C.ready and #C.rows == 0 and D.search ~= nil and D.search ~= "")
	-- (the picked member kept while in the club, else the list's first: the right page never stands empty, as the
	-- Quest Log's picked quest)
	if D.club and not Picked() and C.rows[1] and C.rows[1].m then
		D.picked[D.club] = C.rows[1].m.id
	end
	if list then
		list.Draw()
	end
	DrawMember()
end

-- a note laid at y (its heading, Edit where you may, its words or "No note."); -> the y after it
local function LayNote(n, y, head, text, canEdit)
	n.head:SetText(Tr(head))
	Book.Rect(n.head, L.RX, y, L.RX1 - L.EDIT_W - 8, y + L.HEAD_H)
	n.head:Show()
	n.edit:SetShown(canEdit and not n.box:IsShown())
	n.edit:Move(L.RX1 - L.EDIT_W, y - 5)
	y = y + L.HEAD_H + 6
	n.text:ClearAllPoints()
	n.text:SetPoint("TOPLEFT", Book.frame, "TOPLEFT", U(L.RX + L.IN), -U(y))
	n.text:SetWidth(U(L.RX1 - L.RX - L.IN))
	local empty = not text or text == ""
	n.text:SetText(empty and Tr(TEXT.noNote) or text)
	n.text:SetAlpha(empty and 0.7 or 1)
	n.text:SetShown(not n.box:IsShown())
	if n.box:IsShown() then
		Book.Rect(n.box, L.RX + L.IN, y, L.RX1, y + 24)
		Book.Rect(n.boxBand, L.RX - 4, y - 4, L.RX1 + 4, y + 28)
	end
	return y + max(TextH(n.text), 30)
end

local function MyOrder()
	return C.me and C.me.order or 99
end

-- what the rank plates may do to member m: promote, demote (the game's own rules: below your rank only)
local function RankActs(m)
	if not (m and IsGuild(D.club) and m.guid) or m.self then
		return false, false
	end
	local mine = MyOrder()
	local up, down = false, false
	if Yes(Global("CanGuildPromote")) and m.order - 1 > mine then
		up = Yes(GI("IsGuildRankAssignmentAllowed", m.guid, m.order - 1))
	end
	local ranks = Num(Global("GuildControlGetNumRanks")) or 0
	if Yes(Global("CanGuildDemote")) and m.order > mine and m.order < ranks then
		down = Yes(GI("IsGuildRankAssignmentAllowed", m.guid, m.order + 1))
	end
	return up, down
end
Page.RankActs = RankActs

local function CanRemove(m)
	if not m or m.self then
		return false
	end
	if IsGuild(D.club) then
		return Yes(Global("CanGuildRemove")) and m.order > MyOrder() and m.guid ~= nil
	end
	local pr = Club("GetClubPrivileges", D.club)
	if type(pr) == "table" and type(pr.kickableRoleIds) == "table" then
		for _, role in ipairs(pr.kickableRoleIds) do
			if Num(role) == m.role then
				return true
			end
		end
	end
	return false
end

local function NoteRights(m)
	if IsGuild(D.club) then
		local pub = m.self or Yes(Global("CanEditPublicNote"))
		local view = Yes(GI("CanViewOfficerNote"))
		return pub, view, view and Yes(GI("CanEditOfficerNote"))
	end
	local pr = Club("GetClubPrivileges", D.club)
	local own = type(pr) == "table" and (m.self and Yes(pr.canSetOwnMemberNote) or Yes(pr.canSetOtherMemberNote))
	return own, false, false
end

-- the secure Target's line: /targetexact the picked member (laid out of a fight only)
local targetLine = ""
local function ArmTarget()
	local m = Picked()
	targetLine = m and m.name ~= "" and ("/targetexact " .. m.name) or ""
	if InCombatLockdown() or not P.foot.target then
		return
	end
	local cover = Book.CoverOf and Book.CoverOf(P.foot.target)
	if cover then
		cover:SetAttribute("macrotext", targetLine)
	end
end

-- the member's page drawn again (the notes' italic face come late)
function Page.Redraw()
	if P.built and P.member and P.member:IsVisible() then
		DrawMember()
	end
end

-- the picked member's page
function DrawMember()
	local m = Picked()
	P.member:SetShown(m ~= nil)
	if not m then
		P.nameR:SetText("")
		return
	end
	P.nameR:SetText(m.name)
	Book.Fit(P.nameR, U(L.NAME_R[3] - L.NAME_R[1]))
	local who = Tr(TEXT.who):format(m.level or 0, m.race, m.className)
	P.who:SetText(who)
	local w = min(Width(P.who), L.SUB_R[3] - L.SUB_R[1])
	local cx = (L.SUB_R[1] + L.SUB_R[3]) / 2
	Book.Rect(P.whoIcon, cx - w / 2 - 30, 346, cx - w / 2 - 6, 370)
	ClassIcon(P.whoIcon, m.file)
	P.zoneValue:SetText(m.remote and Tr(TEXT.mobile) or (m.zone ~= "" and m.zone or "-"))
	local status
	if m.presence == PRESENCE.away then
		status = G("FRIENDS_LIST_AWAY", TEXT.away)
	elseif m.presence == PRESENCE.busy then
		status = G("FRIENDS_LIST_BUSY", TEXT.busy)
	elseif m.online then
		status = Tr(TEXT.online)
	else
		status = Tr(TEXT.offline) .. " - " .. LastOnline(m)
	end
	P.statusValue:SetText(status)
	if m.online then
		P.statusValue:SetTextColor(0.13, 0.38, 0.12)
	else
		Book.Ink(P.statusValue, "faded")
	end
	P.rankChip.text:SetText(m.rank ~= "" and m.rank or "-")
	Book.Fit(P.rankChip.text, U(L.RANK[3] - L.RANK[1] - 32))
	local up, down = RankActs(m)
	local guild = IsGuild(D.club)
	P.promote:SetShown(guild)
	P.demote:SetShown(guild)
	P.promote:SetEnabled(up)
	P.demote:SetEnabled(down)
	-- the notes
	local pub, view, offEdit = NoteRights(m)
	local y = LayNote(P.pubNote, 572, TEXT.publicNote, m.note, pub)
	if guild and view then
		LayNote(P.offNote, y + 20, TEXT.officerNote, m.onote or "", offEdit)
	else
		P.offNote.head:Hide()
		P.offNote.edit:Hide()
		P.offNote.text:Hide()
	end
	-- the foot
	local f = P.foot
	f.whisper:SetEnabled(not m.self and m.online)
	f.invite:SetEnabled(not m.self and m.online and not m.remote)
	f.target:SetEnabled(not m.self)
	f.remove:SetEnabled(CanRemove(m))
	ArmTarget()
end

-- the chat's lines: the shown channel's newest, older ones asked for at the top
local oldest
local function LineOf(m)
	local a = type(m.author) == "table" and m.author or {}
	local name = Txt(a.name) or " "
	local file = ClassOf(a.classID)
	local r, g, b = NameInk(file)
	local shown = r and (InkCode(r, g, b) .. name .. "|r") or name
	-- (the game's community link: the club, channel and message with the name, so its right click is the game's menu
	-- for that line -- Report among it; the brackets are the format's, as the game's)
	local mid = type(m.messageId) == "table" and m.messageId or {}
	local club, stream, epoch, pos = D.club or 0, Stream() or 0, Num(mid.epoch) or 0, Num(mid.position) or 0
	local link
	if a.clubType == KIND.bnet and Num(a.bnetAccountId) then
		link = Global("GetBNPlayerCommunityLink", name, shown, a.bnetAccountId, club, stream, epoch, pos)
	else
		link = Global("GetPlayerCommunityLink", name, shown, club, stream, epoch, pos)
	end
	if type(link) ~= "string" then
		link = ("|HplayerCommunity:%s:%s:%s:%s:%s|h%s|h"):format(name, club, stream, epoch, pos, shown)
	end
	local QI = MelloUI.QuestInk
	local content
	if Yes(m.destroyed) then
		local by = type(m.destroyer) == "table" and Txt(m.destroyer.name)
		content = by and G("COMMUNITIES_CHAT_MESSAGE_DESTROYED_BY", "Message deleted by %s"):format(by)
			or G("COMMUNITIES_CHAT_MESSAGE_DESTROYED", "Message deleted")
		local fr, fg, fb = Ink("faded")
		content = InkCode(fr, fg, fb) .. content .. "|r"
	else
		content = Txt(m.content) or ""
		if QI and QI.InkCodes then
			content = QI.InkCodes(content)
		end
		if Yes(m.edited) then
			content = G("COMMUNITIES_CHAT_MESSAGE_EDITED_FMT", "%s %s"):format(content,
				G("COMMUNITIES_CHAT_MESSAGE_EDITED", "(edited)"))
		end
	end
	local line = G("COMMUNITIES_CHAT_MESSAGE_FORMAT", "[%s]: %s"):format(link, content)
	local util = rawget(_G, "ChatFrameUtil")
	local fmt = util and Call(util.GetTimestampFormat)
	local id = type(m.messageId) == "table" and Num(m.messageId.epoch)
	if type(fmt) == "string" and id then
		local tu = rawget(_G, "TimeUtil")
		local stamp = tu and Call(tu.BetterDate, fmt, id / 1000000)
		if type(stamp) == "string" then
			local fr, fg, fb = Ink("faded")
			line = InkCode(fr, fg, fb) .. stamp .. "|r" .. line
		end
	end
	return line
end
Page.LineOf = LineOf

local function AddLine(m, front)
	if type(m) ~= "table" then
		return
	end
	local r, g, b = Ink("text")
	local f = P.lines
	if front and f.BackFillMessage then
		f:BackFillMessage(LineOf(m), r, g, b)
	else
		f:AddMessage(LineOf(m), r, g, b)
	end
end

local function RangeEmpty(range)
	local n, o = type(range) == "table" and range.newestMessageId, type(range) == "table" and range.oldestMessageId
	local ne, oe = type(n) == "table" and Num(n.epoch), type(o) == "table" and Num(o.epoch)
	if not (ne and oe) then
		return true
	end
	return ne < oe or (ne == oe and (Num(n.position) or 0) < (Num(o.position) or 0))
end

-- the shown channel's lines read again from the newest (the game's DisplayChat)
function DrawLines()
	local f = P.lines
	f:Clear()
	oldest = nil
	local club, sid = D.club, Stream()
	if not (club and sid) or Lockdown() then
		return
	end
	local ranges = Club("GetMessageRanges", club, sid)
	if type(ranges) ~= "table" or #ranges == 0 or RangeEmpty(ranges[#ranges]) then
		Club("RequestMoreMessagesBefore", club, sid, nil)
		return
	end
	local msgs = Club("GetMessagesBefore", club, sid, ranges[#ranges].newestMessageId, 100)
	if type(msgs) ~= "table" then
		return
	end
	for _, m in ipairs(msgs) do
		AddLine(m)
	end
	oldest = msgs[1] and msgs[1].messageId
	Club("AdvanceStreamViewMarker", club, sid)
end

-- older lines at the top: asked for once the top shows (the game's RequestMoreHistory)
local asked = false
local function MoreHistory()
	local club, sid = D.club, Stream()
	if asked or not (club and sid and oldest) or Lockdown() then
		return
	end
	if Yes(Club("IsBeginningOfStream", club, sid, oldest)) then
		return
	end
	if Yes(Club("RequestMoreMessagesBefore", club, sid, oldest, 100)) then
		Page.Backfill()
	else
		asked = true
	end
end

function Page.Backfill()
	local club, sid = D.club, Stream()
	if not (club and sid and oldest) or Lockdown() then
		return
	end
	local msgs = Club("GetMessagesBefore", club, sid, oldest, 100)
	if type(msgs) ~= "table" or #msgs == 0 then
		return
	end
	local last = #msgs
	local lm = msgs[last].messageId
	if type(lm) == "table" and Num(lm.epoch) == Num(oldest.epoch) and Num(lm.position) == Num(oldest.position) then
		last = last - 1
	end
	for i = last, 1, -1 do
		AddLine(msgs[i], true)
	end
	oldest = msgs[1].messageId
end

-- the channel shown: focused as the game focuses it (its new lines come), its lines read
local focused = {}
local function Focus(club, sid)
	if focused.club and focused.sid and (focused.club ~= club or focused.sid ~= sid) then
		Club("UnfocusStream", focused.club, focused.sid)
	end
	focused.club, focused.sid = club, sid
	if club and sid then
		Club("FocusStream", club, sid)
		Club("SetAutoAdvanceStreamViewMarker", club, sid)
	end
end

local function Unfocus()
	if focused.club and focused.sid then
		Club("UnfocusStream", focused.club, focused.sid)
	end
	focused.club, focused.sid = nil, nil
	Club("ClearAutoAdvanceStreamViewMarker")
end

-- the guild information, read only out of the game's restrictions (its GetInfoText is held back in them)
local function ReadInfoText()
	if not Restricted() then
		local s = GI("GetInfoText")
		if Txt(s) then
			C.infoText = s
		end
	end
end

-- Preferred Play's state (the game's GetPreferredPlaySettings) and its lists
local function PrefState()
	local loaded, locale, dc, lastL, lastD, days = GI("GetPreferredPlaySettings")
	return { loaded = Yes(loaded), locale = Num(locale) or 0, dc = Num(dc) or 0, lastL = Num(lastL) or 0,
		lastD = Num(lastD) or 0, days = Num(days) or 0 }
end

local function NameFor(ids, names, id)
	if type(ids) ~= "table" then
		return nil
	end
	for i, v in ipairs(ids) do
		if v == id then
			return type(names) == "table" and Txt(names[i]) or tostring(v)
		end
	end
	return nil
end

local function Lockout(last, days)
	if not last or last <= 0 then
		return 0
	end
	return max(0, last + days * 86400 - time())
end

local PREF = {
	locale = { "GetPreferredLocales", "lastL", "locale", TEXT.language },
	dc = { "GetPreferredDatacenterLocalities", "lastD", "dc", TEXT.location },
}

local function PrefLists(key)
	return Call(API("C_AccountServices", PREF[key][1]))
end

local function DrawPref(y)
	local canL, canD = GI("GetPreferredPlaySettingsFeatures")
	local show = { locale = Yes(canL), dc = Yes(canD) }
	local any = show.locale or show.dc
	P.prefHead:SetShown(any)
	P.prefNote:SetShown(any and not Yes(Global("IsGuildLeader")))
	P.prefRule:SetShown(any)
	for key, part in pairs(P.pref) do
		part.label:SetShown(show[key])
		part.chip:SetShown(show[key])
		part.apply:SetShown(show[key])
	end
	if not any then
		return
	end
	Book.Rect(P.prefRule, L.LX + 10, y - 8, L.LX1 - 10, y - 6)
	P.prefHead:SetText(Tr(TEXT.preferred))
	Book.Rect(P.prefHead, L.LX, y + 6, L.LX1, y + 6 + L.HEAD_H)
	y = y + 6 + L.HEAD_H + 12
	local st = PrefState()
	local gm = Yes(Global("IsGuildLeader"))
	for _, key in ipairs({ "locale", "dc" }) do
		local part = P.pref[key]
		if show[key] then
			local ids, names = PrefLists(key)
			local staged = D.stage[key] or st[PREF[key][3]]
			part.label:SetText(Tr(PREF[key][4]))   -- (the short word: the head says "Preferred play"; the game's long label cut)
			Book.Rect(part.label, L.LX + L.IN, y, 256, y + 40)
			LayChip(part.chip, { 260, y, 470, y + 40 })
			Book.Rect(part.chip, 260, y, 470, y + 40)
			Book.Rect(part.chip.text, 276, y, 470 - 16 - L.ARROW - 4, y + 40)
			Book.Rect(part.chip.arrow, 470 - 14 - L.ARROW, y + 20 - L.ARROW / 2, 470 - 14, y + 20 + L.ARROW / 2)
			Book.Over(part.chip.lit, { 260, y, 470, y + 40 })
			part.chip.text:SetText(NameFor(ids, names, staged) or "")
			part.chip.y = y
			part.chip:SetEnabled(gm)
			part.chip:SetAlpha(gm and 1 or L.DIM_A + 0.2)
			part.apply:Move(486, y)
			local lock = Lockout(st[PREF[key][2]], st.days)
			part.apply:SetEnabled(gm and st.loaded and lock == 0 and staged ~= st[PREF[key][3]])
			part.lock = lock
			y = y + 50
		end
	end
	if P.prefNote:IsShown() then
		P.prefNote:SetText(G("GUILD_PREFERRED_PLAY_SETTINGS_NO_PERMISSION", TEXT.gmOnly))
		Book.Rect(P.prefNote, L.LX, y, L.LX1, y + 24)
	end
end

local Sticky, NewsRow
do
	-- a game function's every answer (pcall's ok first): Call keeps six
	local function AllOf(name, ...)
		local fn = rawget(_G, name)
		if type(fn) ~= "function" then
			return false
		end
		return pcall(fn, ...)
	end

	local function NewsRow_OnEnter(self)
		self.band:Show()
		local n = self.n
		if not n or n.header then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if n.link and n.link:find("|H", 1, true) then
			pcall(GameTooltip.SetHyperlink, GameTooltip, n.link)
		elseif n.achievement then
			-- (the game's: the name, what it asks, its steps two to a line, progress bars left out)
			local id = n.achievement
			local _, _, name, _, _, _, _, _, desc = AllOf("GetAchievementInfo", id)   -- (past Call's six answers)
			GameTooltip:SetText(Txt(name) or n.text)
			if Txt(desc) then
				GameTooltip:AddLine(desc, 1, 1, 1, true)
			end
			local bar = rawget(_G, "EVALUATION_TREE_FLAG_PROGRESS_BAR") or 1
			local left, first = nil, true
			for c = 1, Num(Global("GetAchievementNumCriteria", id)) or 0 do
				local _, s, _, _, _, _, _, flags = AllOf("GetAchievementCriteriaInfo", id, c)
				s = Txt(s)
				if s and not (type(flags) == "number" and bit.band(flags, bar) == bar) then
					if left then
						if first then
							GameTooltip:AddLine(" ")
							first = false
						end
						GameTooltip:AddDoubleLine(left, s, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8)
						left = nil
					else
						left = s
					end
				end
			end
			if left then
				if first then
					GameTooltip:AddLine(" ")
				end
				GameTooltip:AddLine(left, 0.8, 0.8, 0.8)
			end
			if type(rawget(_G, "ShowAchievementFrameForAchievement")) == "function" then
				Book.TipLine(Tr(TEXT.achievementTip), "NORMAL_FONT_COLOR")
			end
		elseif n.zone and n.what then
			GameTooltip:SetText(n.what)
			local zone = Txt(Global("GetRealZoneText", n.zone))
			if zone then
				GameTooltip:AddLine(zone, 1, 1, 1)
			end
		else
			GameTooltip:SetText(n.text, 1, 1, 1, 1, true)
		end
		if n.link then
			Book.TipLine(Tr(TEXT.linkTip), "NORMAL_FONT_COLOR")
		end
		if Yes(Global("CanEditMOTD")) then
			Book.TipLine(Tr(TEXT.stickyTip):format(Tr(n.sticky and TEXT.unsticky or TEXT.sticky)), "NORMAL_FONT_COLOR")
		end
		GameTooltip:Show()
	end

	function Sticky(n)
		if n and not n.header and Yes(Global("CanEditMOTD")) then
			Global("GuildNewsSetSticky", n.index, n.sticky and 0 or 1)
			return true
		end
		return false
	end

	local function NewsRow_OnClick(self, button)
		local n = self.n
		if not n or n.header then
			return
		end
		if button == "RightButton" then
			if Sticky(n) then
				MelloUI:PlayUISound("click")
			end
			return
		end
		if IsModifiedClick("CHATLINK") and n.link then
			LinkInChat(n.link)
		elseif n.achievement and type(rawget(_G, "ShowAchievementFrameForAchievement")) == "function" then
			Global("ShowAchievementFrameForAchievement", n.achievement)   -- (the game's View Achievement)
		end
	end

	function NewsRow(i)
		local r = P.news[i]
		if r then
			return r
		end
		r = CreateFrame("Button", nil, P.info)
		r:SetFrameLevel(P.info:GetFrameLevel() + 3)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r.band = Book.Piece(r, "band", "BACKGROUND")
		r.band:SetAlpha(L.BAND_A)
		r.band:Hide()
		r.text = Text(r, "GameFontHighlightSmall", "ink", "LEFT", true)
		r.text:SetMaxLines(2)
		Perf.SetScript(r, "OnClick", NewsRow_OnClick)
		Perf.SetScript(r, "OnEnter", NewsRow_OnEnter)
		Perf.SetScript(r, "OnLeave", HallRow_OnLeave)
		P.news[i] = r
		return r
	end
end

local function LogRow(i)
	local r = P.logs[i]
	if r then
		return r
	end
	r = CreateFrame("Frame", nil, P.info)
	r.text = Text(r, "GameFontHighlightSmall", "ink", "LEFT", true)
	r.text:SetMaxLines(2)
	r.when = Text(r, "GameFontHighlightSmall", "ink", "RIGHT")
	Book.Ink(r.when, "faded")
	P.logs[i] = r
	return r
end

-- the right page's news (or the log) from y, as many rows as fit, from D.newsTop (the wheel)
local function LayNews(y)
	local x0, x1 = L.RX, L.RX1
	local room = floor((900 - y) / L.NEWS)
	local items = D.log and C.logs or C.news
	D.newsTop = max(0, min(D.newsTop, #items - room))
	local shown = 0
	for i = 1, room do
		local n = items[D.newsTop + i]
		if not n then
			break
		end
		if D.log then
			local r = LogRow(i)
			Book.Rect(r, x0, y, x1, y + L.NEWS - 4)
			Book.Rect(r.text, L.IN, 0, x1 - x0 - 120, L.NEWS - 4, r)
			r.text:SetText(n.text)
			Book.Rect(r.when, x1 - x0 - 116, 0, x1 - x0, L.NEWS - 4, r)
			r.when:SetText(n.when)
			r:Show()
		else
			local r = NewsRow(i)
			r.n = n
			Book.Rect(r, x0, y, x1, y + L.NEWS - 4)
			Book.Rect(r.band, 0, -2, x1 - x0, L.NEWS - 2, r)
			Book.Rect(r.text, n.header and 0 or L.IN + 10, 0, x1 - x0, L.NEWS - 4, r)
			local QI = MelloUI.QuestInk   -- (the links' quality colours inked to stand on the paper, as the chat's)
			r.text:SetText((n.sticky and "* " or "") .. (QI and QI.InkCodes and QI.InkCodes(n.text) or n.text))
			if n.header then
				Book.Ink(r.text, "mark")
			else
				Book.Ink(r.text, "text")
			end
			r:EnableMouse(not n.header)
			r:Show()
		end
		shown = i
		y = y + L.NEWS
	end
	for i = (D.log and shown or 0) + 1, #P.logs do
		P.logs[i]:Hide()
	end
	for i = (D.log and 0 or shown) + 1, #P.news do
		P.news[i].n = nil
		P.news[i]:Hide()
	end
	P.noNews:SetShown(shown == 0)
	P.noNews:SetText(Tr(D.log and TEXT.noLog or TEXT.noNews))
	Book.Rect(P.noNews, x0, y + 6, x1, y + 30)
end

function DrawInfo()
	local club = D.club and ClubOf(D.club)
	if not club then
		return
	end
	P.nameL:SetText(Tr(TEXT.info))
	Book.Fit(P.nameL, U(L.NAME_L[3] - L.NAME_L[1]))
	P.subL:SetText(Tr(TEXT.subInfo):format(club.name, C.total))
	local y = LayMotd(P.guildInfo, L.LX, L.LX1, 352, TEXT.guildInfo, C.infoText or "", Yes(Global("CanEditGuildInfo")))
	DrawPref(y + L.GAP)
	P.viewLog.text:SetText(Tr(D.log and TEXT.backNews or TEXT.viewLog))
	-- the right page
	P.nameR:SetText(Tr(D.log and TEXT.log or TEXT.news))
	Book.Fit(P.nameR, U(L.NAME_R[3] - L.NAME_R[1]))
	local ry = LayMotd(P.infoMotd, L.RX, L.RX1, 352, TEXT.motd, club.broadcast, Yes(Global("CanEditMOTD")))
	ry = ry + 18
	Book.Rect(P.newsRule, L.RX + 16, ry - 6, L.RX1 - 16, ry - 4)
	P.newsHead:SetText(Tr(D.log and TEXT.log or TEXT.guildNews))
	Book.Rect(P.newsHead, L.RX, ry + 8, L.RX1 - L.EDIT_W - 8, ry + 8 + L.HEAD_H)
	P.filters:SetShown(not D.log)
	P.filters:Move(L.RX1 - L.EDIT_W, ry + 3)
	P.filters.y = ry + 3 + L.EDIT_H
	LayNews(ry + 8 + L.HEAD_H + 8)
end

-- an invitation's page, or the page with no club at all
local function DrawInvite()
	local inv
	for _, i in ipairs(C.invites) do
		if i.id == D.invite then
			inv = i
		end
	end
	if not inv then
		D.invite = nil
		return false
	end
	P.nameL:SetText(inv.name)
	Book.Fit(P.nameL, U(L.NAME_L[3] - L.NAME_L[1]))
	P.subL:SetText(Tr(TEXT.invitation))
	P.inviteBy:SetText(inv.by ~= "" and Tr(TEXT.invitedBy):format(inv.by) or "")
	P.inviteAbout:SetText(inv.about)
	P.nameR:SetText("")
	return true
end

-- the views shown: the picked club's (its ribbon's parts), an invitation's, or none
local function ShowView()
	CloseMenu()
	local club = D.club and ClubOf(D.club)
	local invite = D.invite ~= nil and DrawInvite()
	local view = (not invite and club) and D.view or nil
	P.chat:SetShown(view == "chat")
	P.roster:SetShown(view == "roster")
	P.info:SetShown(view == "info")
	P.invite:SetShown(invite and true or false)
	P.none:SetShown(not invite and not club)
	P.subL:SetShown(view ~= "roster")
	if not invite and not club then
		P.nameL:SetText(G("GUILD", TEXT.guild))
		P.nameR:SetText("")
		P.noneText:SetText(Tr(TEXT.noClub))
		P.noneFinder:SetShown(Yes(Call(API("C_ClubFinder", "IsEnabled"))))
	end
	P.locked:SetShown(Lockdown())
	DrawTitle()
	DrawRibbons()
end

-- read what the shown view needs, then draw it
function Update(what)
	if not P.built then
		return
	end
	what = what or {}
	local all = what.all
	if all or what.clubs then
		ReadClubs()
	end
	if all or what.clubs or what.members then
		ReadMembers()
		Flatten()
	end
	if D.view == "chat" and (all or what.clubs or what.streams) then
		ReadStreams()
		local club, sid = D.club, Stream()
		if P.chat:IsVisible() or D.view == "chat" then
			Focus(club, sid)
		end
		DrawLines()
	end
	if all or what.events then
		ReadEvents()
	end
	if D.view == "info" and (all or what.news or what.clubs) then
		ReadInfoText()
		ReadNews()
	end
	if D.view == "info" and D.log and (all or what.log) then
		ReadLog()
	end
	ShowView()
	if D.invite or not D.club then
		return
	end
	if D.view == "chat" then
		DrawChatPage()
	elseif D.view == "roster" then
		DrawRoster()
	elseif D.view == "info" then
		DrawInfo()
	end
end
Page.Update = Update

local ALL = { all = true }
function Page.SetView(view, quiet)
	local views = Views()
	local ok = false
	for _, v in ipairs(views) do
		if v == view then
			ok = true
		end
	end
	if not ok then
		view = views[1] or "chat"
	end
	local was = D.view
	local changed = was ~= view
	D.view = view
	if not P.built then
		return
	end
	if changed and not quiet then
		Book.TurnView(Page, was, view, views)   -- (the leaf turns: BookTurn.lua)
	end
	if changed and list then
		list.Reset()
	end
	if view ~= "chat" then
		Unfocus()
	end
	if view == "info" and changed then
		GI("RequestPreferredPlaySettings")
		Global("QueryGuildNews")
	end
	Update(ALL)
end

-- the book turned to another club (or an invitation)
function Page.SetClub(id, invite)
	CloseMenu()
	Unfocus()
	if D.club and D.club ~= id then
		Club("UnfocusMembers", D.club)
	end
	D.invite = invite and id or nil
	if not invite then
		D.club = id
		Club("FocusMembers", id)
		Club("SetClubPresenceSubscription", id)
	end
	D.log = false
	D.newsTop = 0
	if list then
		list.Reset()
	end
	local views = Views()
	local keep = false
	for _, v in ipairs(views) do
		keep = keep or v == D.view
	end
	if not keep then
		D.view = views[1] or "chat"
	end
	if IsGuild(id) then
		GI("GuildRoster")
	end
	MelloUI:PlayUISound("page")
	Update(ALL)
end

function DropPick(r)
	DropOpen(false)
	if r.club then
		Page.SetClub(r.club)
	elseif r.invite then
		Page.SetClub(r.invite, true)
	elseif r.join then
		Page.JoinOrCreate()
	elseif r.finder then
		Page.Finder()
	end
end

-- Join or Create Community: the game's own dialog for it (a window of its own in the game too: its search by name
-- or link, Create Community), over the book; out of a fight
function Page.JoinOrCreate()
	if InCombatLockdown() then
		return
	end
	Global("AddCommunitiesFlow_Toggle")
end

-- the Guild Finder (where the game has it on): the game's own window in its finder view, the book closed (the door
-- kept from turning back into the book)
function Page.Finder()
	if InCombatLockdown() then
		return
	end
	Book.dooring = true
	Global("ToggleGuildFinder")
	Book.dooring = nil
	local game = rawget(_G, "CommunitiesFrame")
	if game and game:IsShown() then
		Book.Hide()
	end
end

--------------------------------------------------------------------------------
-- the acts: each one the player's click (the calls the game holds back run first in it)
--------------------------------------------------------------------------------

local function NotNow()
	if Restricted() then
		UIErrorsFrame:AddMessage(Tr(TEXT.notNow), 1, 0.1, 0.1)
		return true
	end
	return false
end

local function Send(text)
	local club, sid = D.club, Stream()
	if not (club and sid) or text == "" then
		return
	end
	if NotNow() then
		return
	end
	local info = Club("GetStreamInfo", club, sid)
	if type(info) == "table" and Num(info.streamType) == KIND.guildStream and not Yes(GI("CanSpeakInGuildChat")) then
		local r, g, b = 1, 0.82, 0
		P.lines:AddMessage(G("ERR_GUILD_PERMISSIONS", "You don't have permission to do that."), r * 0.6, g * 0.5, b)
		return
	end
	Club("SendMessage", club, sid, text)
end
Page.Send = Send

local ChatOn = {}
do
	local function Type_OnEnterPressed(self)
		local text = self:GetText() or ""
		Send(text)
		self:SetText("")
		self:ClearFocus()
	end

	local function Type_OnEscapePressed(self)
		self:SetText("")
		self:ClearFocus()
	end

	local function Stream_OnClick(self)
		if not D.club or not self.sid then
			return
		end
		D.stream[D.club] = self.sid
		asked = false
		Focus(D.club, self.sid)
		DrawLines()
		DrawChatPage()
	end

	local function Lines_OnWheel(self, delta)
		if delta > 0 then
			self:ScrollUp()
			if self:AtTop() then
				MoreHistory()
			end
		else
			self:ScrollDown()
		end
	end

	-- a name in the chat: a click whispers, Shift-click links the name, a right click the game's menu for that line (its
	-- own, Report among it); another link as the game's chat shows it
	local function Lines_OnLink(self, link, text, button)
		local kind, rest = tostring(link):match("^(%a+):(.*)$")
		if (kind == "player" or kind == "playerCommunity") and button ~= "RightButton" then
			local name = rest:match("^([^:]+)")
			if IsModifiedClick("CHATLINK") then
				LinkInChat(name)
				return
			end
			Whisper(name)
			return
		end
		Global("SetItemRef", link, text, button, self)
	end

	local function Lines_OnLinkEnter(self, link)
		local kind = tostring(link):match("^(%a+):")
		if kind == "item" or kind == "spell" or kind == "achievement" or kind == "quest" or kind == "enchant" then
			GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
			if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then
				GameTooltip:Show()
			end
		end
	end
	ChatOn.Type_OnEnterPressed, ChatOn.Type_OnEscapePressed = Type_OnEnterPressed, Type_OnEscapePressed
	ChatOn.Stream_OnClick, ChatOn.Lines_OnWheel = Stream_OnClick, Lines_OnWheel
	ChatOn.Lines_OnLink, ChatOn.Lines_OnLinkEnter = Lines_OnLink, Lines_OnLinkEnter
end

-- an edit on the page (the message of the day, the guild information, a note): its box in the words' place
local editing
local function EndEdit()
	if editing then
		local e = editing
		editing = nil
		e.box:ClearFocus()
		e.box:Hide()
		if e.boxBand then
			e.boxBand:Hide()
		end
		if e.edit then
			e.edit.text:SetText(Tr(TEXT.edit))
		end
		Update()
	end
end

-- the edit kept: the game's call first, from this key press or click
local function SaveEdit()
	local e = editing
	if not e then
		return
	end
	if NotNow() then
		return
	end
	local text = e.box:GetText() or ""
	e.save(text)
	EndEdit()
end

local StartEdit, EditBox
do
	local function Edit_OnEnterPressed(self)
		if self:IsMultiLine() and not Yes(Global("IsModifierKeyDown")) then
			self:Insert("\n")
			return
		end
		SaveEdit()
	end

	local function Edit_OnEscapePressed()
		EndEdit()
	end

	function StartEdit(parts, text, maxLetters, save)
		if NotNow() then
			return
		end
		if editing and editing ~= parts then
			EndEdit()
		end
		if editing == parts then
			SaveEdit()
			return
		end
		editing = parts
		parts.save = save
		parts.box:SetMaxLetters(maxLetters)
		parts.box:SetText(text or "")
		parts.box:Show()
		if parts.boxBand then
			parts.boxBand:Show()
		end
		if parts.edit then
			parts.edit.text:SetText(Tr(TEXT.save))
		end
		Update()
		parts.box:SetFocus()
		parts.box:SetCursorPosition(#(text or ""))
	end
	Page.StartEdit = StartEdit

	function EditBox(parent, multi)
		local box = CreateFrame("EditBox", nil, parent)
		box:SetFrameLevel(parent:GetFrameLevel() + 8)
		box:SetFontObject(W.FontObject("GameFontHighlight"))
		box:SetAutoFocus(false)
		box:SetMultiLine(multi and true or false)
		box:SetTextColor(Ink("text"))
		box:Hide()
		Perf.SetScript(box, "OnEnterPressed", Edit_OnEnterPressed)
		Perf.SetScript(box, "OnEscapePressed", Edit_OnEscapePressed)
		return box
	end
end

-- the club's message of the day / the guild information edited
local function MotdEdit(parts)
	local club = D.club and ClubOf(D.club)
	if not club then
		return
	end
	StartEdit(parts, club.broadcast, L.MOTD_MAX, function(text)
		GI("SetMOTD", text)
	end)
end

local function InfoEdit(parts)
	StartEdit(parts, C.infoText or "", L.INFO_MAX, function(text)
		GI("SetInfoText", text)
		C.infoText = text
	end)
end

local function NoteEdit(n, public)
	local m = Picked()
	if not m then
		return
	end
	local guild = IsGuild(D.club)
	local club = D.club
	StartEdit(n, public and m.note or (m.onote or ""), guild and L.NOTE_MAX or L.COMMUNITY_NOTE_MAX, function(text)
		if guild then
			GI("SetNote", m.guid, text, public)
		else
			Club("SetClubMemberNote", club, m.id, text)
		end
	end)
end

local function Rank(step)
	local m = Picked()
	if not (m and m.guid) or NotNow() then
		return
	end
	GI("SetGuildRankOrder", m.guid, m.order + step)
end

local function Confirm(text, onAccept)
	MelloUI:Confirm({ text = text, accept = "OK", onAccept = onAccept })
end

local function Remove()
	local m = Picked()
	if not (m and CanRemove(m)) then
		return
	end
	local club = D.club
	if IsGuild(club) then
		Confirm(Tr(TEXT.removeAsk):format(m.name), function()
			if not NotNow() then
				GI("RemoveFromGuild", m.guid)
			end
		end)
	else
		local c = ClubOf(club)
		Confirm(Tr(TEXT.kickAsk):format(m.name, c and c.name or ""), function()
			if not NotNow() then
				Club("KickMember", club, m.id)
			end
		end)
	end
end

-- More: the member's other acts in the tray
local function MoreRows(m)
	local rows = {}
	local guild = IsGuild(D.club)
	local club = D.club
	if not m.self then
		local friends = rawget(_G, "C_FriendList")
		if type(friends) == "table" then
			rows[#rows + 1] = { label = G("ADD_FRIEND", TEXT.addFriend), kind = "do", click = function()
				Call(friends.AddFriend, m.name)
			end }
			local ignored = Yes(Call(friends.IsIgnored, m.name))
			rows[#rows + 1] = { label = ignored and G("UNIGNORE_QUEST", TEXT.unignore) or G("IGNORE", TEXT.ignore), kind = "do",
				click = function()
					if ignored then
						Call(friends.DelIgnore, m.name)
					else
						Call(friends.AddIgnore, m.name)
					end
				end }
		end
		if guild and Yes(Global("IsGuildLeader")) then
			rows[#rows + 1] = { label = Tr(TEXT.setLeader), kind = "do", click = function()
				Confirm(Tr(TEXT.leaderAsk):format(m.name), function()
					GI("SetLeader", m.name)
				end)
			end }
		end
		if not guild then
			local roles = Club("GetAssignableRoles", club, m.id)
			for _, role in ipairs(type(roles) == "table" and roles or {}) do
				role = Num(role)
				if role and role ~= m.role then
					rows[#rows + 1] = { label = Tr(TEXT.role):format(RoleName(role)), kind = "do", dim = Restricted(),
						tip = Restricted() and Tr(TEXT.notNow) or nil, click = function()
							if NotNow() then
								return false
							end
							Club("AssignMemberRole", club, m.id, role)
						end }
				end
			end
		end
	else
		local c = ClubOf(club)
		rows[#rows + 1] = { label = guild and G("GUILD_LEAVE", TEXT.leaveGuild) or G("COMMUNITIES_LEAVE_COMMUNITY",
			TEXT.leaveCommunity), kind = "do", click = function()
			Confirm(Tr(TEXT.leaveAsk):format(c and c.name or ""), function()
				if guild then
					GI("Leave")
				elseif not NotNow() then
					Club("LeaveClub", club)
				end
			end)
		end }
	end
	return rows
end
Page.MoreRows = MoreRows

local FOOT = {
	whisper = function(m)
		Whisper(m.name)
	end,
	invite = function(m)
		Call(API("C_PartyInfo", "InviteUnit"), m.name)
	end,
	more = function(m)
		local x = L.RX + 160
		OpenMenu(x, L.FOOT_Y - 12 - #MoreRows(m) * 40, x + 260, MoreRows(m), P.foot.more)
	end,
	remove = function()
		Remove()
	end,
}

local function Foot_OnClick(self)
	local m = Picked()
	local fn = m and FOOT[self.key]
	if fn then
		fn(m)
	end
end

-- Invite Member: a name typed on the foot's bar, Enter invites (the guild's, or a community's invitation)
local function Invite_OnEnterPressed(self)
	local name = (self:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name ~= "" then
		if IsGuild(D.club) then
			GI("Invite", name)
		elseif not NotNow() then
			Club("SendCharacterInvitation", D.club, name)
		end
	end
	self:SetText("")
	self:ClearFocus()
	self.frame:Hide()
	Update()
end

local function Invite_OnEscapePressed(self)
	self:SetText("")
	self:ClearFocus()
	self.frame:Hide()
	Update()
end

local function SortClick(self)
	if D.sort == self.key then
		D.rev = not D.rev
	else
		D.sort, D.rev = self.key, false
	end
	Flatten()
	DrawRoster()
end

function Page.SearchNow(box)
	local s = Txt(box:GetText()) or ""
	D.search = s ~= "" and s or nil
	if D.search and D.view ~= "roster" and not D.invite and D.club then
		Page.SetView("roster")
		return
	end
	if list then
		list.Reset()
	end
	Flatten()
	if D.view == "roster" then
		DrawRoster()
	end
end

-- Preferred Play: a chip's list (the tray), Apply (the game's call; the Guild Master only)
local function PrefOpen(self)
	local key = self.prefKey
	local ids, names = PrefLists(key)
	if type(ids) ~= "table" then
		return
	end
	local st = PrefState()
	local staged = D.stage[key] or st[PREF[key][3]]
	local rows = {}
	for i, id in ipairs(ids) do
		rows[#rows + 1] = { label = type(names) == "table" and Txt(names[i]) or tostring(id), kind = "check",
			ticked = id == staged, click = function()
				D.stage[key] = id
				CloseMenu()
				DrawInfo()
			end }
	end
	OpenMenu(260, (self.y or 600) + 46, 470, rows, self)
end

local function PrefApply(self)
	local key = self.prefKey
	local st = PrefState()
	local staged = D.stage[key]
	if not staged or staged == st[PREF[key][3]] then
		return
	end
	if key == "locale" then
		GI("SetPreferredPlaySettings", staged, 0)
	else
		GI("SetPreferredPlaySettings", 0, staged)
	end
end

local function PrefApply_OnEnter(self)
	local part = self.part
	if part and part.lock and part.lock > 0 then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local secs = Global("SecondsToTime", part.lock) or tostring(part.lock)
		GameTooltip:SetText(G("PREFERRED_PLAY_SETTINGS_LOCKED_REASON_FORMAT", "You can change this again in %s."):format(secs),
			1, 1, 1, 1, true)
		GameTooltip:Show()
	end
end

-- the news filters (the game's: only those its window shows)
local FILTERS = { 1, 2, 3, 4, 5, 6, 9 }
local function FilterRows()
	local now = { Global("GetGuildNewsFilters") }
	local rows = {}
	for _, i in ipairs(FILTERS) do
		local show = true
		if i == 1 then
			show = Yes(Call(API("C_AchievementInfo", "AreGuildAchievementsEnabled")))
		elseif i == 2 then
			show = Yes(Global("CanShowAchievementUI"))
		elseif i == 3 then
			show = Yes(GI("IsEncounterGuildNewsEnabled"))
		end
		local label = rawget(_G, "GUILD_NEWS_FILTER" .. i)
		if show and type(label) == "string" then
			local on = Safe.Value(now[i]) and true or false
			rows[#rows + 1] = { label = label, kind = "check", ticked = on, click = function(r)
				Global("SetGuildNewsFilter", i, r.ticked and 0 or 1)
				r.ticked = not r.ticked
			end }
		end
	end
	return rows
end

--------------------------------------------------------------------------------
-- the roster's rows (Book.Tree): the class, the name with its mark, the rank; the level and the zone under them
--------------------------------------------------------------------------------

local RowSpec = {}
do
	local function Extras(r)
		local c = r.content
		r.cls = Texture(c, "ARTWORK", 1)
		r.pres = Texture(c, "ARTWORK", 1)
		r.nm = Text(c, "GameFontHighlight", "ink")
		r.rk = Text(c, "GameFontHighlightSmall", "ink", "RIGHT")
		r.under = Text(c, "GameFontHighlightSmall", "ink")
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	end

	local function DrawExtras(r, d, sel)
		local m = d.m
		local c = r.content
		local RW = L.LIST.w
		Book.Rect(r.cls, 8, 7, 40, 39, c)
		ClassIcon(r.cls, m.file)
		r.cls:SetAlpha(m.online and 1 or 0.55)
		r.nm:SetText(m.name)
		NameColour(r.nm, m)
		Book.Rect(r.nm, 52, 0, RW - 150, 25, c)
		local w = min(Width(r.nm), RW - 202)
		Book.Rect(r.pres, 52 + w + 6, 5, 52 + w + 22, 21, c)
		PresenceIcon(r.pres, m)
		r.rk:SetText(m.rank)
		Book.Rect(r.rk, RW - 146, 0, RW - 14, 25, c)
		local under
		if m.online then
			under = Tr(TEXT.levelZone):format(m.level or 0, m.remote and Tr(TEXT.mobile) or m.zone)
		else
			under = Tr(TEXT.levelLast):format(m.level or 0, LastOnline(m))
		end
		r.under:SetText(under)
		Book.Rect(r.under, 52, 23, RW - 14, 44, c)
		local picked = d.index == sel
		for _, fs in ipairs({ r.rk, r.under }) do
			Book.Ink(fs, picked and "text" or "faded")
		end
	end

	local function Row_Enter(row)
		local d = row.data
		local m = d and d.m
		if not m then
			return
		end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(m.name)
		Book.TipLine(Tr(TEXT.who):format(m.level or 0, m.race, m.className))
		if m.rank ~= "" then
			Book.TipLine(m.rank, "NORMAL_FONT_COLOR")
		end
		if m.note ~= "" then
			Book.TipLine(m.note)
		end
		GameTooltip:Show()
	end

	local function Row_Leave()
		GameTooltip_Hide()
	end

	local function Pick(d)
		local m = d and d.m
		if not m then
			return
		end
		D.picked[D.club] = m.id
		MelloUI:PlayUISound("click")
		DrawMember()
		if Clicked() == "RightButton" then
			FOOT.more(m)
		end
	end
	RowSpec.Extras, RowSpec.DrawExtras, RowSpec.Tip, RowSpec.Leave, RowSpec.Pick = Extras, DrawExtras, Row_Enter, Row_Leave, Pick
end

--------------------------------------------------------------------------------
-- the pad (BookPad.lua asks): A opens a member, X whispers, Y invites; a news row's X makes it sticky
--------------------------------------------------------------------------------

function Page.PadFirst()
	if D.view == "roster" and list then
		return list.PadFirst()
	end
	if D.view == "chat" then
		return P.streams[1] and P.streams[1]:IsShown() and P.streams[1] or P.online[1]
	end
	if D.view == "info" then
		local n = P.news[1]
		return n and n:IsShown() and n or P.viewLog
	end
	return nil
end

do
	local function MemberKeys(m)
		if not m then
			return nil
		end
		return { A = Tr(TEXT.name),
			X = { G("WHISPER", TEXT.whisper), function()
				Whisper(m.name)
			end },
			Y = { Tr(TEXT.invite), function()
				Call(API("C_PartyInfo", "InviteUnit"), m.name)
			end } }
	end

	function Page.PadKeys(c)
		local d = c and c.data
		if d and d.m then
			return MemberKeys(d.m)
		end
		if c and c.m then
			return MemberKeys(c.m)
		end
		if c and c.n and not c.n.header then
			local n = c.n
			local keys = { A = n.link and G("LINK", "Link") or false }
			if Yes(Global("CanEditMOTD")) then
				keys.X = { Tr(n.sticky and TEXT.unsticky or TEXT.sticky), function()
					Sticky(n)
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
end

local function Refocus(first)
	local g = rawget(MelloUI, "Gamepad")
	if g and g.Refocus then
		g.Refocus(first)
	end
end

do
	local function DropFirst()
		local b = P.drop[1]
		return b and b:IsVisible() and b or nil
	end

	local function MenuFirst()
		return P.menu and P.menu.First()
	end

	-- A on the banner's name opens the switch, on More / a Preferred Play chip / Filters its list: the focus on its first row
	function Page.PadPress(c)
		if c and c == P.title then
			DropOpen(not P.dropFrame:IsShown())
			if P.dropFrame:IsShown() then
				Refocus(DropFirst)
			end
			return true
		end
		if c and P.menu and (c == P.foot.more or c == P.filters or c.prefKey and c.text and c.arrow) then
			if not c:IsEnabled() then
				return true
			end
			c:Click()
			if P.menu.frame:IsShown() then
				Refocus(MenuFirst)
			end
			return true
		end
		return false
	end

	local function ShutDrop()
		P.dropFrame:Hide()
		MelloUI:PlayUISound("menu_close")
	end

	function Page.PadStep()
		if P.dropFrame and P.dropFrame:IsShown() then
			return ShutDrop
		end
		return P.menu and P.menu.PadStep() or nil
	end

	function Page.PadFocus(c)
		if P.menu then
			P.menu.PadFocus(c)
		end
		if P.dropFrame and P.dropFrame:IsShown() and c and c ~= P.title and c:GetParent() ~= P.dropFrame then
			P.dropFrame:Hide()
		end
	end

	-- LB / RB: the ribbons there, top down
	local shoulders
	function Page.PadShoulders()
		local views = Views()
		if not P.built or #views < 2 then
			return nil
		end
		if not shoulders then
			shoulders = { vertical = true, skip = {}, focus = Page.PadFirst }
			function shoulders.step(step)
				local vs = Views()
				local at = 1
				for i, key in ipairs(vs) do
					if key == D.view then
						at = i
					end
				end
				local to = vs[at + (step > 0 and 1 or -1)]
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
		shoulders.first, shoulders.last = P.ribbons[1], P.ribbons[#views]
		return shoulders
	end
end

--------------------------------------------------------------------------------
-- the page made (its first show)
--------------------------------------------------------------------------------

do
	local function Engraved(holder, rect)
		local fs = Book.Text(holder, "Fancy24Font", "engraved")
		Book.Rect(fs, rect[1], rect[2], rect[3], rect[4])
		fs:SetJustifyH("CENTER")
		fs:SetJustifyV("MIDDLE")
		fs:SetWordWrap(false)
		return fs
	end

	local function Ribbon_OnClick(self)
		Page.SetView(self.view)
	end

	local function Title_OnClick()
		DropOpen(not (P.dropFrame and P.dropFrame:IsShown()))
	end

	local function View(holder)
		local f = CreateFrame("Frame", nil, holder)
		f:SetAllPoints(holder)
		f:SetFrameLevel(holder:GetFrameLevel() + 2)
		f:Hide()
		return f
	end

	-- the message of the day's (or the guild information's) parts on a view: heading, Edit, words, its edit box
	local function MotdParts(view, onEdit, multi, lines)
		local parts = {}
		parts.head = Heading(view)
		parts.text = Text(view, "GameFontHighlight", "ink", "LEFT", true)
		parts.text:SetMaxLines(lines or 6)
		parts.edit = Btn(view, { 0, 0, L.EDIT_W, L.EDIT_H }, TEXT.edit, function()
			onEdit(parts)
		end, TEXT.edit, TEXT.editTip, true)
		parts.box = EditBox(view, multi)
		parts.boxBand = Book.Piece(view, "band", "ARTWORK", 0)
		parts.boxBand:SetAlpha(0.35)
		parts.boxBand:Hide()
		return parts
	end

	local function NoteParts(view, public)
		local n = {}
		n.head = Heading(view)
		n.text = Italic(view)
		n.edit = Btn(view, { 0, 0, L.EDIT_W, L.EDIT_H }, TEXT.edit, function()
			NoteEdit(n, public)
		end, TEXT.edit, TEXT.editTip, true)
		n.box = EditBox(view, false)
		n.boxBand = Book.Piece(view, "band", "ARTWORK", 0)
		n.boxBand:SetAlpha(0.35)
		n.boxBand:Hide()
		return n
	end

	local function BuildChat(holder)
		local v = View(holder)
		P.chat = v
		P.hallMotd = MotdParts(v, MotdEdit)
		P.eventsHead = Heading(v)
		P.onlineHead = Heading(v)
		local more = CreateFrame("Button", nil, v)
		more:SetFrameLevel(v:GetFrameLevel() + 3)
		more.text = Text(more, "GameFontHighlightSmall", "ink", "CENTER")
		more.text:SetAllPoints()
		Book.Ink(more.text, "faded")
		more:SetScript("OnClick", function()
			Page.SetView("roster")
		end)
		P.moreOnline = more
		local s = L.STREAMS
		for i = 1, 4 do
			local x = s[1] + (i - 1) * (s[3] + s[5])
			local b = Btn(v, { x, s[2], x + s[3], s[2] + s[4] }, "", ChatOn.Stream_OnClick)
			P.streams[i] = b
		end
		local lines = CreateFrame("ScrollingMessageFrame", nil, v)
		local r = L.LINES
		Book.Rect(lines, r[1], r[2], r[3], r[4])
		lines:SetFrameLevel(v:GetFrameLevel() + 3)
		lines:SetFontObject(W.FontObject("GameFontHighlight"))
		-- (the user, 2026-12-06: "Guild chat is hard to read as well as the officer chat"; measured in the picture:
		-- the lines in the text ink, a hard black copy of every letter under them) the lines are ink on the
		-- parchment, so the font's shadow goes, as QuestInk's Ink takes it off every text of the page -- a message
		-- frame is no text, its Ink is not for it
		lines:SetShadowColor(0, 0, 0, 0)
		lines:SetJustifyH("LEFT")
		lines:SetFading(false)
		lines:SetMaxLines(1000)
		if lines.SetIndentedWordWrap then
			lines:SetIndentedWordWrap(true)
		end
		lines:SetHyperlinksEnabled(true)
		lines:EnableMouseWheel(true)
		Perf.SetScript(lines, "OnMouseWheel", ChatOn.Lines_OnWheel)
		Perf.SetScript(lines, "OnHyperlinkClick", ChatOn.Lines_OnLink)
		Perf.SetScript(lines, "OnHyperlinkEnter", ChatOn.Lines_OnLinkEnter)
		Perf.SetScript(lines, "OnHyperlinkLeave", GameTooltip_Hide)
		local Pad = rawget(MelloUI, "Gamepad")
		if Pad and Pad.Rows then
			Pad.Rows(lines, function(n)
				if n < 0 then
					if lines:AtTop() then
						MoreHistory()
						return false
					end
					lines:ScrollUp()
				else
					if lines:AtBottom() then
						return false
					end
					lines:ScrollDown()
				end
				return true
			end, function()
				return not (lines:AtTop() and lines:AtBottom())
			end)
		end
		P.lines = lines
		local t = L.TYPE
		P.type = TypeLine(v, t, "", 255)
		Perf.SetScript(P.type, "OnEnterPressed", ChatOn.Type_OnEnterPressed)
		Perf.SetScript(P.type, "OnEscapePressed", ChatOn.Type_OnEscapePressed)
	end

	local function BuildRoster(holder)
		local v = View(holder)
		P.roster = v
		P.count = Text(v, "GameFontHighlightSmall", "ink")
		Book.Rect(P.count, L.LX, L.SUB_L[2], 400, L.SUB_L[4])
		-- Show Offline: the tray's box and the Reputation page's tick (as the Quest Log's objectives: its 46 px box scaled)
		local o = CreateFrame("Button", nil, v)
		o:SetFrameLevel(v:GetFrameLevel() + 4)
		local ox, oy = L.OFFLINE[1], L.OFFLINE[2]
		local k = 26 / 46
		Book.Rect(o, ox - 14, oy - 14, 610, oy + 14)
		o.off = MelloUI.Book.Tree.Atlas(o, "boxOff", "ARTWORK", 1)
		Book.Rect(o.off, ox - 13, oy - 13, ox + 13, oy + 13)
		o.box = Texture(o, "ARTWORK", 0)
		local S = Spells()
		if S and S.Art then
			S.Art(o.box, "box")
		end
		Book.Rect(o.box, ox - 13 - 6 * k, oy - 13 - 2 * k, ox - 13 + 50 * k, oy - 13 + 52 * k)
		o.tick = MelloUI.Book.Tree.Atlas(o, "tick", "ARTWORK", 2)
		Book.Rect(o.tick, ox - 14 * k, oy - 13.5 * k, ox + 14 * k, oy + 11.5 * k)
		o.label = Text(o, "GameFontHighlightSmall", "ink")
		Book.Rect(o.label, ox + 20, oy - 12, 610, oy + 12)
		o.label:SetText(Tr(TEXT.showOffline))
		o.tip = Tr(TEXT.showOfflineTip)
		o.onClick = function(on)
			local db = Book.M and Book.M.db
			if not db then
				return false
			end
			db.guildOffline = on and true or nil
			if list then
				list.Reset()
			end
			Flatten()
			DrawRoster()
		end
		o:SetScript("OnClick", function(self)
			local on = not self.checked
			if self.onClick(on) ~= false then
				MelloUI:PlayUISound(on and "check_on" or "check_off")
			end
		end)
		Book.Tip(o, Tr(TEXT.showOffline), Tr(TEXT.showOfflineTip))
		P.offline = o
		-- the sort plates
		local label = Text(v, "GameFontHighlightSmall", "ink")
		Book.Ink(label, "faded")
		Book.Rect(label, L.LX, L.SORT_Y[1], 180, L.SORT_Y[2])
		label:SetText(Tr(TEXT.sort))
		local keys = { "name", "level", "zone", "rank" }
		for i, key in ipairs(keys) do
			local b = Btn(v, { L.SORT_X[i], L.SORT_Y[1], L.SORT_X[i + 1] - 4, L.SORT_Y[2] }, TEXT[key], SortClick,
				TEXT[key], nil)
			b.key = key
			P.sort[i] = b
		end
		list = MelloUI.Book.Tree.New({ data = C.rows, box = L.LIST, wheel = 1, Selected = function()
			return D.club and D.picked[D.club] or nil
		end, Pick = RowSpec.Pick, Fold = function() end, Extras = RowSpec.Extras, DrawExtras = RowSpec.DrawExtras,
			Tip = RowSpec.Tip, Leave = RowSpec.Leave })
		list.Build(v)
		P.list = list
		P.loading = Text(v, "GameFontHighlight", "ink", "CENTER")
		Book.Ink(P.loading, "faded")
		Book.Rect(P.loading, L.LIST.x, L.LIST.y + 40, L.LIST.x + L.LIST.w, L.LIST.y + 80)
		P.loading:SetText(Tr(TEXT.loading))
		P.noMatch = Text(v, "GameFontHighlight", "ink", "CENTER")
		Book.Ink(P.noMatch, "faded")
		Book.Rect(P.noMatch, L.LIST.x, L.LIST.y + 40, L.LIST.x + L.LIST.w, L.LIST.y + 80)
		P.noMatch:SetText(Tr(TEXT.none))
		-- the foot: Invite Member (its name typed on the bar), Guild Settings
		local fy = L.FOOT_Y
		P.inviteBtn = Btn(v, { 150, fy, 310, fy + L.FOOT_H }, TEXT.inviteMember, function()
			if NotNow() and not IsGuild(D.club) then
				return
			end
			P.inviteBox.frame:Show()
			P.inviteBox:SetFocus()
			DrawRoster()
		end, TEXT.inviteMember, TEXT.inviteMemberTip)
		P.settingsBtn = Btn(v, { 318, fy, 468, fy + L.FOOT_H }, TEXT.guildSettings, function()
			if not InCombatLockdown() then
				Global("GuildControlUI_Show")
			end
		end, TEXT.guildSettings, TEXT.guildSettingsTip)
		local ih = CreateFrame("Frame", nil, v)
		ih:SetAllPoints(v)
		ih:SetFrameLevel(v:GetFrameLevel() + 6)
		ih:Hide()
		P.inviteBox = TypeLine(ih, { 150, fy + 4, 610, fy + 38 }, Tr(TEXT.inviteHint), 48)
		P.inviteBox.frame = ih
		Perf.SetScript(P.inviteBox, "OnEnterPressed", Invite_OnEnterPressed)
		Perf.SetScript(P.inviteBox, "OnEscapePressed", Invite_OnEscapePressed)
		-- the member's page
		local mp = CreateFrame("Frame", nil, v)
		mp:SetAllPoints(v)
		mp:SetFrameLevel(v:GetFrameLevel() + 2)
		P.member = mp
		P.who = Text(mp, "GameFontHighlight", "ink", "CENTER")
		Book.Rect(P.who, L.SUB_R[1], L.SUB_R[2], L.SUB_R[3], L.SUB_R[4])
		P.whoIcon = Texture(mp, "ARTWORK", 1)
		local function Label(text, y)
			local fs = Heading(mp)
			fs:SetText(Tr(text))
			Book.Rect(fs, L.RX, y - 14, 896, y + 14)
			return fs
		end
		local function Value(y)
			local fs = Text(mp, "GameFontHighlight", "ink")
			Book.Rect(fs, 900, y - 14, L.RX1, y + 14)
			return fs
		end
		Label(TEXT.zone, 400)
		P.zoneValue = Value(400)
		Label(TEXT.status, 432)
		P.statusValue = Value(432)
		Label(TEXT.rank, 472)
		P.rankChip = Chip(mp, L.RANK, nil, false)
		P.promote = Btn(mp, L.PROMOTE, TEXT.promote, function()
			Rank(-1)
		end, TEXT.promote, nil)
		P.demote = Btn(mp, L.DEMOTE, TEXT.demote, function()
			Rank(1)
		end, TEXT.demote, nil)
		local rule = Rule(mp)
		Book.Rect(rule, L.RX + 16, 547, L.RX1 - 20, 549)
		P.pubNote = NoteParts(mp, true)
		P.offNote = NoteParts(mp, false)
		local x = L.RX
		local tips = { whisper = TEXT.whisperTip, invite = TEXT.inviteTip, target = TEXT.targetTip, more = TEXT.moreTip,
			remove = TEXT.removeTip }
		local names = { whisper = TEXT.whisper, invite = TEXT.invite, target = TEXT.target, more = TEXT.moreBtn,
			remove = TEXT.remove }
		for _, it in ipairs(L.MEMBER_FOOT) do
			local key, w = it[1], it[2]
			local b = Btn(mp, { x, L.FOOT_Y, x + w, L.FOOT_Y + L.FOOT_H }, names[key], Foot_OnClick, names[key], tips[key])
			b.key = key
			P.foot[key] = b
			x = x + w + L.FOOT_GAP
		end
		-- Target: a secure button over its plate (/targetexact the picked member: laid out of a fight)
		Book.Secure(P.foot.target, function(s)
			s:SetAttribute("type", "macro")
			s:SetAttribute("macrotext", targetLine)
			Book.Tip(s, Tr(TEXT.target), Tr(TEXT.targetTip))
		end, { page = "guild" })
	end

	local function BuildInfo(holder)
		local v = View(holder)
		P.info = v
		P.guildInfo = MotdParts(v, InfoEdit, true, 12)
		P.prefRule = Rule(v)
		P.prefHead = Heading(v)
		P.prefNote = Text(v, "GameFontHighlightSmall", "ink", "CENTER")
		Book.Ink(P.prefNote, "faded")
		P.pref = {}
		for _, key in ipairs({ "locale", "dc" }) do
			local part = {}
			part.label = Text(v, "GameFontHighlight", "ink")
			Book.Ink(part.label, "faded")
			part.chip = Chip(v, { 260, 600, 470, 640 }, PrefOpen)
			part.chip.prefKey = key
			part.apply = Btn(v, { 486, 600, 586, 640 }, TEXT.apply, PrefApply, nil, nil, true)
			part.apply.prefKey, part.apply.part = key, part
			part.apply:SetMotionScriptsWhileDisabled(true)
			part.apply:HookScript("OnEnter", PrefApply_OnEnter)
			P.pref[key] = part
		end
		P.viewLog = Btn(v, { 236, L.FOOT_Y, 396, L.FOOT_Y + L.FOOT_H }, TEXT.viewLog, function()
			D.log = not D.log
			D.newsTop = 0
			if D.log then
				Global("QueryGuildEventLog")
				ReadLog()
			end
			DrawInfo()
		end, TEXT.viewLog, TEXT.viewLogTip)
		P.infoMotd = MotdParts(v, MotdEdit)
		P.newsRule = Rule(v)
		P.newsHead = Heading(v)
		P.filters = Btn(v, { 0, 0, L.EDIT_W, L.EDIT_H }, TEXT.filters, function(self)
			OpenMenu(L.RX1 - 300, (self.y or 500) + 6, L.RX1, FilterRows(), self)
		end, TEXT.filters, nil, true)
		P.noNews = Text(v, "GameFontHighlight", "ink", "CENTER")
		Book.Ink(P.noNews, "faded")
		-- the wheel over the right page scrolls the news (or the log)
		local wheel = CreateFrame("Frame", nil, v)
		Book.Rect(wheel, L.RX, 360, L.RX1, 900)
		wheel:SetFrameLevel(v:GetFrameLevel() + 1)
		wheel:EnableMouseWheel(true)
		wheel:SetScript("OnMouseWheel", function(_, delta)
			D.newsTop = max(0, D.newsTop - delta * L.WHEEL)
			DrawInfo()
		end)
	end

	local function BuildInvite(holder)
		local v = View(holder)
		P.invite = v
		P.inviteBy = Text(v, "GameFontHighlight", "ink", "CENTER")
		Book.Rect(P.inviteBy, L.LX, 352, L.LX1, 378)
		P.inviteAbout = Text(v, "GameFontHighlight", "ink", "LEFT", true)
		Book.Rect(P.inviteAbout, L.LX + L.IN, 392, L.LX1, 820)
		Btn(v, { 168, L.FOOT_Y, 328, L.FOOT_Y + L.FOOT_H }, TEXT.accept, function()
			local id = D.invite
			if id and not NotNow() then
				Club("AcceptInvitation", id)
				D.pending, D.invite = id, nil   -- (the club joined comes with the game's CLUB_ADDED: turned to then)
				Update(ALL)
			end
		end)
		Btn(v, { 336, L.FOOT_Y, 496, L.FOOT_Y + L.FOOT_H }, TEXT.decline, function()
			local id = D.invite
			if id and not NotNow() then
				Club("DeclineInvitation", id)
				D.invite = nil
				Update(ALL)
			end
		end)
		-- no club at all
		local n = View(holder)
		P.none = n
		P.noneText = Text(n, "GameFontHighlight", "ink", "CENTER", true)
		Book.Rect(P.noneText, L.LX, 380, L.LX1, 440)
		Btn(n, { 220, 470, 530, 512 }, TEXT.join, Page.JoinOrCreate)
		P.noneFinder = Btn(n, { 220, 524, 530, 566 }, TEXT.finder, function()
			Page.Finder()
		end)
	end

	function Page.Build(holder)
		P.holder = holder
		-- the banner: the club's name (the switch) and the search
		local title = CreateFrame("Button", nil, holder)
		title:SetFrameLevel(holder:GetFrameLevel() + 20)
		Book.Rect(title, L.TITLE[1], L.TITLE[2], L.TITLE[3], L.TITLE[4])
		P.titleText = Book.Text(title, "GameFontNormalLarge", "title")
		Book.Rect(P.titleText, L.TITLE[1], L.TITLE[2], L.TITLE[3] - L.ARROW - 12, L.TITLE[4])
		P.titleText:SetJustifyH("CENTER")
		P.titleText:SetJustifyV("MIDDLE")
		P.titleText:SetWordWrap(false)
		P.titleText:ClearAllPoints()
		P.titleText:SetPoint("CENTER", Book.frame, "TOPLEFT", U((L.TITLE[1] + L.TITLE[3]) / 2 - (L.ARROW + 12) / 2),
			-U((L.TITLE[2] + L.TITLE[4]) / 2))
		P.titleText:SetSize(U(L.TITLE[3] - L.TITLE[1] - L.ARROW - 12), U(L.TITLE[4] - L.TITLE[2]))
		P.titleArrow = Texture(title, "ARTWORK", 3)
		W.Icon(P.titleArrow, "ctl_dropdown")
		P.titleLit = title:CreateTexture(nil, "HIGHLIGHT")
		P.titleLit:SetAllPoints(P.titleText)
		P.titleLit:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
		P.titleLit:SetBlendMode("ADD")
		P.titleLit:SetAlpha(0.35)
		Perf.SetScript(title, "OnClick", Title_OnClick)
		Book.Tip(title, Tr(TEXT.communities), Tr(TEXT.switchTip))
		P.title = title
		P.search = Book.SearchBox(holder, L.SEARCH, Tr(TEXT.search), Page.SearchNow)
		-- the pages' carved names and the line under the left one
		P.nameL = Engraved(holder, L.NAME_L)
		P.nameR = Engraved(holder, L.NAME_R)
		P.subL = Text(holder, "GameFontHighlightSmall", "ink", "CENTER")
		Book.Rect(P.subL, L.SUB_L[1], L.SUB_L[2], L.SUB_L[3], L.SUB_L[4])
		P.locked = Text(holder, "GameFontHighlightSmall", "ink", "CENTER", true)
		Book.Ink(P.locked, "mark")
		Book.Rect(P.locked, L.RX, 232, L.RX1, 262)
		P.locked:SetText(Tr(TEXT.locked))
		P.locked:Hide()
		-- the ribbons: Chat, Roster, Guild Info (a community: Chat and Roster)
		local S = Spells()
		if S then
			for i = 1, #GUILD_VIEWS do
				local r = S.Ribbon(holder, i)
				r.nameW = S.L.RIB_NAME[3]
				Perf.SetScript(r, "OnClick", Ribbon_OnClick)
				P.ribbons[i] = r
			end
		end
		BuildChat(holder)
		BuildRoster(holder)
		BuildInfo(holder)
		BuildInvite(holder)
		-- the one menu tray (More, Preferred Play's lists, the news filters)
		if S and S.Tray then
			P.menu = S.Tray(holder, { cog = { L.RX1 - 30, 300 }, at = function()
				return menu.at[1], menu.at[2], menu.at[3], 1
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
		end
		-- the switch's plates under the banner
		local drop = CreateFrame("Frame", nil, holder)
		drop:SetAllPoints(holder)
		drop:SetFrameLevel(holder:GetFrameLevel() + 40)
		drop:EnableMouse(false)
		drop:Hide()
		-- (behind the plates the book's tray painting, as the options tray's: the page never shows between them; a click
		-- between two plates stays on the switch)
		drop.back = CreateFrame("Frame", nil, drop)
		drop.back:SetFrameLevel(drop:GetFrameLevel() + 1)
		drop.back:EnableMouse(true)
		Book.Flyout.Nine(drop.back, L.FLY_K)
		Perf.SetScript(drop, "OnShow", Drop_OnShow)
		Perf.SetScript(drop, "OnHide", Drop_OnHide)
		Perf.SetScript(drop, "OnEvent", Drop_OnEvent)
		P.dropFrame = drop
		P.built = true
		if not D.club then
			ReadClubs()
		end
		if D.club then
			Club("FocusMembers", D.club)
			Club("SetClubPresenceSubscription", D.club)
		end
		Page.SetView(D.view, true)
	end
end

--------------------------------------------------------------------------------
-- the page's life: read on its show and on the game's events while it shows
--------------------------------------------------------------------------------

Page.EVENTS = { "CLUB_MESSAGE_ADDED", "CLUB_MESSAGE_UPDATED", "CLUB_MESSAGE_HISTORY_RECEIVED", "CLUB_UPDATED",
	"CLUB_ADDED", "CLUB_REMOVED", "CLUB_STREAMS_LOADED", "CLUB_STREAM_ADDED", "CLUB_STREAM_REMOVED",
	"CLUB_STREAM_SUBSCRIBED", "CLUB_MEMBER_ADDED", "CLUB_MEMBER_REMOVED", "CLUB_MEMBER_UPDATED", "CLUB_MEMBERS_UPDATED",
	"CLUB_MEMBER_PRESENCE_UPDATED", "CLUB_MEMBER_ROLE_UPDATED", "CLUB_SELF_MEMBER_ROLE_UPDATED",
	"CLUB_INVITATION_ADDED_FOR_SELF", "CLUB_INVITATION_REMOVED_FOR_SELF", "GUILD_ROSTER_UPDATE", "GUILD_MOTD",
	"GUILD_RANKS_UPDATE", "PLAYER_GUILD_UPDATE", "GUILD_NEWS_UPDATE", "GUILD_EVENT_LOG_UPDATE",
	"CALENDAR_UPDATE_GUILD_EVENTS", "GUILD_PREFERRED_PLAY_SETTINGS_UPDATED", "BN_DISCONNECTED" }

do
	local CLUB_WIDE = { CLUB_UPDATED = "clubs", CLUB_ADDED = "clubs", CLUB_REMOVED = "clubs",
		CLUB_INVITATION_ADDED_FOR_SELF = "clubs", CLUB_INVITATION_REMOVED_FOR_SELF = "clubs", PLAYER_GUILD_UPDATE = "clubs",
		GUILD_MOTD = "clubs", GUILD_RANKS_UPDATE = "members", GUILD_ROSTER_UPDATE = "members",
		CLUB_SELF_MEMBER_ROLE_UPDATED = "members", GUILD_NEWS_UPDATE = "news", GUILD_EVENT_LOG_UPDATE = "log",
		CALENDAR_UPDATE_GUILD_EVENTS = "events", GUILD_PREFERRED_PLAY_SETTINGS_UPDATED = "pref" }
	local STREAM_EVENTS = { CLUB_STREAMS_LOADED = true, CLUB_STREAM_ADDED = true, CLUB_STREAM_REMOVED = true,
		CLUB_STREAM_SUBSCRIBED = true }
	local MEMBER_EVENTS = { CLUB_MEMBER_ADDED = true, CLUB_MEMBER_REMOVED = true, CLUB_MEMBER_UPDATED = true,
		CLUB_MEMBERS_UPDATED = true, CLUB_MEMBER_PRESENCE_UPDATED = true, CLUB_MEMBER_ROLE_UPDATED = true }

	function Page.Wants(event, a, b, c)
		if event == "BN_DISCONNECTED" then
			Book.Hide()
			return nil
		end
		if Lockdown() then
			return nil   -- (the reads are secret now: kept as they were)
		end
		local club = Num(a)
		if event == "CLUB_MESSAGE_ADDED" then
			if club and club == D.club and Num(b) == Stream() and D.view == "chat" then
				AddLine(Club("GetMessageInfo", club, b, c))
			end
			return nil
		end
		if event == "CLUB_MESSAGE_HISTORY_RECEIVED" then
			asked = false
			if club and club == D.club and Num(b) == Stream() and D.view == "chat" then
				if P.lines:GetNumMessages() > 0 then
					Page.Backfill()
				else
					DrawLines()
				end
			end
			return nil
		end
		if event == "CLUB_MESSAGE_UPDATED" then
			return (club == D.club and D.view == "chat") and "streams" or nil
		end
		if STREAM_EVENTS[event] then
			return club == D.club and "streams" or nil
		end
		if MEMBER_EVENTS[event] then
			return club == D.club and "members" or nil
		end
		return CLUB_WIDE[event]
	end
end

function Page.Refresh(what)
	if what == "all" then
		Update(ALL)
		return
	end
	if what.pref and D.view == "info" then
		DrawInfo()
	end
	Update(what)
end

function Page.OnShow()
	-- the game's Chat Channels window shares the one presence subscription: not both at once (as the game's window);
	-- in the Gamepad UI the game's windows are the player's to close
	local channels = rawget(_G, "ChannelFrame")
	if channels and channels:IsShown() and not InCombatLockdown() and not MelloUI.Safe.GamepadUI() then
		HideUIPanel(channels)
	end
	if D.club then
		Club("FocusMembers", D.club)
		Club("SetClubPresenceSubscription", D.club)
	end
	if IsGuild(D.club) or IsInGuild() then
		GI("GuildRoster")
		Call(API("C_Calendar", "OpenCalendar"))
	end
	if D.view == "info" then
		GI("RequestPreferredPlaySettings")
		Global("QueryGuildNews")
	end
	if P.search and D.search then
		P.search:SetText(D.search)
	end
	-- (the game's own window open under the book -- the Gamepad UI's cover, BookPad.lua: the same club)
	local game = rawget(_G, "CommunitiesFrame")
	local shown = game and game:IsShown() and Num(Call(game.GetSelectedClubId, game))
	if shown and shown ~= D.club and P.built then
		ReadClubs()
		if ClubOf(shown) then
			D.club, D.invite = shown, nil
		end
	end
	Page.Refresh("all")
end

function Page.OnHide()
	CloseMenu()
	DropOpen(false)
	EndEdit()
	-- (the game's own window still open -- the Gamepad UI's cover stepping off it: its stream, members and presence
	-- stay as it set them)
	local game = rawget(_G, "CommunitiesFrame")
	if not (game and game:IsShown()) then
		Unfocus()
		if D.club then
			Club("UnfocusMembers", D.club)
		end
		Club("ClearClubPresenceSubscription")
	else
		focused.club, focused.sid = nil, nil
	end
	Club("Flush")
	if P.search then
		P.search:ClearFocus()
	end
	if P.type then
		P.type:ClearFocus()
	end
end

-- the Guild key and button do nothing where the game's own do nothing (ToggleGuildFrame: a Neutral character, a trial
-- account, Battle.net away, the clubs restricted; the game's rule shutting the window)
function Page.KeyDead()
	local faction = UnitFactionGroup("player")
	if faction == "Neutral" then
		return true
	end
	if Yes(Global("IsCommunitiesUIDisabledByTrialAccount")) then
		return true
	end
	if Club("IsEnabled") ~= true then
		return true
	end
	if not Yes(Global("BNConnected")) then
		return true
	end
	local restricted = Num(Club("IsRestricted"))
	if restricted and restricted ~= EnumOf("ClubRestrictionReason", "None", 0) then
		return true
	end
	local rules = rawget(_G, "C_GameRules")
	local E = rawget(_G, "Enum")
	local rule = E and E.GameRule and E.GameRule.CommunitiesPanelDisabled
	if rules and rules.IsGameRuleActive and rule then
		local ok, off = pcall(rules.IsGameRuleActive, rule)
		if ok and off == true then
			return true
		end
	end
	return false
end

-- (the game's own code opening its Guild & Communities window: the guild toast, another addon's ToggleGuildFrame) the
-- book in its place, out of a fight, while it stands in; its Gamepad UI keeps the game's (BookPad.lua covers it there)
local function GameOpened()
	if Book.dooring or not Book.standing or InCombatLockdown() or Safe.GamepadUI() then
		return
	end
	local game = rawget(_G, "CommunitiesFrame")
	if not (game and game:IsShown()) then
		return
	end
	local id = Num(Call(game.GetSelectedClubId, game))
	HideUIPanel(game)
	if Book.frame and Book.frame:IsShown() then
		Book.SetPage("guild")
		Book.Raise()
		Book.LaySecure()
	else
		Book.Show("guild")
	end
	if id and id ~= D.club and P.built then
		ReadClubs()
		if ClubOf(id) then
			Page.SetClub(id)
		end
	end
end
Page.GameOpened = GameOpened

for _, name in ipairs({ "ToggleGuildFrame", "ToggleCommunitiesFrame" }) do
	if type(rawget(_G, name)) == "function" then
		hooksecurefunc(name, GameOpened)
	end
end
