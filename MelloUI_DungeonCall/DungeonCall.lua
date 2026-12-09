--------------------------------------------------------------------------------
-- MelloUI Dungeon Call (2.1.116; docs/plans/dungeon-call.md)
--
-- The user, 2026-12-03 (their working title "Call to Action"): you list yourself in the game's Group Finder for a
-- dungeon; MelloUI calls the other MelloUI players who fit; they pick a role and join or decline; you get one list of
-- everyone who joined and invite from it. "we need to be carefull which users we are sending the Notification to, for
-- example only send Appropriate users who are in the Level Range of the Dungeon". On by default, with an easy way out
-- (the Services bar's button, two looks; Quality of Life > On screen); off works both ways: no calls in, none sent.
--
-- The caller   your own listing (LFG_LIST_ACTIVE_ENTRY_UPDATE, C_LFGList.GetActiveEntryInfo) for a dungeon (the
--              activity's category: the game's dungeons) sends a call on MelloUI's hidden channel (MelloUI.Channel):
--              the dungeons listed, their suggested levels, your role, the roles still open. Only alone or as the
--              group's leader; once a listing (Call Again after T.AGAIN); ended when the listing ends or the group is
--              full (End Call ends it too). Those who join whisper back (an addon whisper, never seen in the chat):
--              the list (DungeonCallList.lua) in the order they joined, an Invite button each. Never an invite by
--              itself.
-- Who is called (each receiver decides, silently): Dungeon Call on; not yourself; the same faction; your level in a
--              listed dungeon's range; not in a group, a dungeon, a battleground or a fight; your class can take a
--              role still open; not on your ignore list; not the same caller again after Not Now for T.NOT_NOW.
--              Nothing is shown to a player who does not fit.
-- The call     a small notice (DungeonCallNotice.lua; its arrival A, its sound each look's own) that stays while the
--              call lives, above the chat (2.1.117, the reminder: up to three, kept per character over a /reload); a
--              click opens the call card (DungeonCallCard.lua): the dungeon, its levels, the caller and their role,
--              the open roles; a role, then Join, or Not Now. A call lives T.LIFE.
--
-- Messages (prefix T.PREFIX, "," between the parts; version 1):
--   C,1,<id>,<activities a/b/c>,<lowest level>,<highest>,<the caller's role letter>,<open: three digits, how many
--     tanks, healers, damage>,<group size>,<the caller's class>,<faction A|H>,<the caller's level>
--                                                              a call, on the channel (Call Again: the same id)
--   J,1,<id>,<role letter>,<class>,<level>                     joined: whispered to the caller
--   E,1,<id>                                                   the call ended, on the channel
--   (role letters: T tank, H healer, D damage)
--
--   ns.DungeonCall (D)            the parts the other files share: T, S, TEXT, Fits, Call, Join, NotNow, EndCall ...
--   /mello call                   your call's list; /mello call test: a call as it arrives (a made-up one);
--                                 /mello call sound: the call's sound in your look
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_DungeonCall (Dungeon Call)")
local Shared = Perf.Shared
local C_Timer = Perf.C_Timer
local Safe = MelloUI.Safe
local Secret, Num, Text = Safe.IsSecret, Safe.Number, Safe.Text
local pairs, ipairs, type, pcall, tonumber, tostring, rawget = pairs, ipairs, type, pcall, tonumber, tostring, rawget
local random, min, max = math.random, math.min, math.max
local concat = table.concat

local D = {}
ns.DungeonCall = D

local T = {
	PREFIX = "MelloUICall",
	VERSION = "1",
	LIFE = 15 * 60,       -- seconds a call lives (its card's Join after it: "This call has ended")
	HOLD = 20,            -- seconds the notice stays at the top before it goes above the chat (the reminder's arrival A)
	AGAIN = 120,          -- seconds before Call Again may send the call once more
	NOT_NOW = 10 * 60,    -- seconds a caller's calls stay away after your Not Now
	PER_SENDER = 6,       -- messages a minute taken from one sender
	DUNGEONS = 2,         -- the game's dungeon category (GROUP_FINDER_CATEGORY_ID_DUNGEONS)
	MAX = 5,              -- a dungeon group
	NEED = { T = 1, H = 1, D = 3 },   -- the roles of a group of five
	ORDER = { "T", "H", "D" },
	ROLE = { T = "TANK", H = "HEALER", D = "DAMAGER" },
	LETTER = { TANK = "T", HEALER = "H", DAMAGER = "D" },
}
D.T = T

-- the texts it draws or says (Tools/languages/strings.py reads this table)
local TEXT = {
	sent = "Dungeon Call sent: MelloUI players who fit %s will see it.",
	again = "Dungeon Call sent again.",
	ended = "Your Dungeon Call ended.",
	joinedLine = "%s joined your Dungeon Call as %s.",
	asked = "Sent to %s: they invite you if there is room.",
	none = "No Dungeon Call of yours is running. List yourself for a dungeon in the Group Finder.",
	off = "Dungeon Call is off: switch it on with its button on the Services bar, or in Quality of Life > On screen.",
	sample = "Shadowfang Keep",
	sampleCaller = "Mello",
}
D.TEXT = TEXT

local function Tr(s)
	return MelloUI.Lang and MelloUI.Lang.T and MelloUI.Lang.T(s) or s
end
D.Tr = Tr

local M = MelloUI:RegisterModule("DungeonCall", {
	title = "Dungeon Call",
	new = "2.1.116",
	play = "arrive",   -- its arrival's row on the Animations page
	slash = "call",    -- /mello call [test | sound | end]
	desc = "List yourself in the Group Finder for a dungeon and MelloUI calls the other MelloUI players who fit it: their level in its range, not in a group, their class able to take a role still open. They pick a role and join; you get one list of everyone who joined and invite them from it. Off: no calls come to you and none go out for your own listing.",
	icon = MelloUI.Widgets.IconPath("svc_call_on_b"),   -- (the Services switch's gate, each look its own)
	flavour = "Your Group Finder listing calls the MelloUI players who fit it.",
	enabledByDefault = true,   -- (the user, 2026-12-03: "the Feature should be on by Default")
	defaults = {
		sound = true,
		motion = true,
	},
	options = {
		{ type = "toggle", key = "sound", name = "Call Sound", new = "2.1.116",
		  desc = "A call arriving plays its sound: each look its own (Modern a fanfare and a charge, Oldschool war drums and a charge, the Default skin the game's own)." },
		{ type = "toggle", key = "motion", name = "Dungeon Call Motion", play = "arrive", new = "2.1.116",
		  desc = "A call's notice arrives with its picture first: it opens in a flash, and the rest unrolls from it. Off: it fades in." },
		{ type = "button", name = "Show A Call", text = "Show", new = "2.1.116",
		  desc = "Shows a made-up call as it arrives, to see its notice and card. /mello call test shows it too.",
		  onClick = function() D.Test() end },
	},
})
D.M = M

--------------------------------------------------------------------------------
-- The game's answers (secret-safe: every one asked in a pcall and tested before it is used)
--------------------------------------------------------------------------------

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c = pcall(fn, ...)
	if not ok or Secret(a) or Secret(b) or Secret(c) then
		return nil
	end
	return a, b, c
end
D.Ask = Ask

local function Now()
	return GetTime and GetTime() or 0
end
D.Now = Now

local function Level()
	return Num(Ask(UnitLevel, "player"))
end

local function Grouped()
	return Ask(IsInGroup) == true
end

local function Inside()
	local inside, kind = Ask(IsInInstance)
	return inside == true and kind ~= "none" and kind ~= nil
end

local function Fighting()
	return Ask(InCombatLockdown) == true or Ask(UnitAffectingCombat, "player") == true
end

local function Faction()
	local f = Ask(UnitFactionGroup, "player")
	return f == "Horde" and "H" or (f == "Alliance" and "A" or nil)
end
D.Faction = Faction

local function ClassToken()
	local _, token = Ask(UnitClass, "player")
	return type(token) == "string" and token or "WARRIOR"
end

-- the roles your class can take, as letters (Role Picker's one answer)
local function ClassLetters()
	local RP = MelloUI.RolePicker
	local roles = RP and RP.ClassRoles and RP.ClassRoles() or { "DAMAGER" }
	local out = {}
	for _, role in ipairs(roles) do
		out[#out + 1] = T.LETTER[role]
	end
	return out
end
D.ClassLetters = ClassLetters

local function Activity(id)
	local L = rawget(_G, "C_LFGList")
	local info = L and Ask(L.GetActivityInfoTable, id)
	return type(info) == "table" and info or nil
end
D.Activity = Activity

-- a listed activity's name and levels (Text: a secret one is no name)
local function ActivityFacts(id)
	local info = Activity(id)
	if not info then
		return nil
	end
	local name = Text(info.fullName) or Text(info.shortName)
	local lo = Num(info.minLevelSuggestion) or Num(info.minLevel) or 0
	local hi = Num(info.maxLevelSuggestion) or 0
	if hi < lo then
		hi = lo
	end
	return name, lo, hi, Num(info.categoryID), info
end
D.ActivityFacts = ActivityFacts

local function Ignored(name)
	local F = rawget(_G, "C_FriendList")
	return F and Ask(F.IsIgnored, name) == true or false
end

--------------------------------------------------------------------------------
-- The state
--------------------------------------------------------------------------------

local S = {
	call = nil,        -- your call: { id, acts, lo, hi, role, open, size, sent, at, joins = { ... }, by = { [name] = row } }
	calls = {},        -- the calls you got: [id] = { id, sender, who, acts, act, name, lo, hi, role, open, size, class, at }
	shown = nil,       -- the call the notice or the card shows
	notNow = {},       -- [sender] = when you said Not Now
	senders = {},      -- [sender] = { at, n } (the rate)
	mine = {},         -- [id] = true: the ids of your own calls (the channel hands your own back)
	seen = nil,        -- the activities of the listing last looked at ("a/b/c")
	events = nil,
	count = { calls = 0, shown = 0, dropped = 0, joins = 0 },
	why = nil,         -- the last call's reason it was not shown (/mello call why)
}
D.S = S

local function NewId()
	local id
	repeat
		id = tostring(random(100000, 999999))
	until not S.mine[id]
	return id
end

--------------------------------------------------------------------------------
-- The caller: your listing, your group's roles
--------------------------------------------------------------------------------

-- your own role: your group role, else the first of the roles your listing says, else your class's first
local function MyRole()
	local assigned = Ask(rawget(_G, "UnitGroupRolesAssigned"), "player")
	if T.LETTER[assigned] then
		return T.LETTER[assigned]
	end
	local R = rawget(_G, "C_LFGListRoles")
	local roles = R and Ask(R.GetRoles)
	if type(roles) == "table" then
		if roles.tank == true then
			return "T"
		elseif roles.healer == true then
			return "H"
		elseif roles.dps == true then
			return "D"
		end
	end
	return ClassLetters()[1] or "D"
end
D.MyRole = MyRole

-- how many of a role a call still wants (its `open`: three digits, tanks, healers, damage)
local AT = { T = 1, H = 2, D = 3 }
function D.Wants(c, letter)
	local i = AT[letter]
	return i and tonumber((c.open or ""):sub(i, i)) or 0
end

-- the roles still open: a group of five's less your group's (a member with no role counts as damage), as three digits
local function Open()
	local need = { T = T.NEED.T, H = T.NEED.H, D = T.NEED.D }
	local size = 1
	local mine = MyRole()
	need[mine] = need[mine] - 1
	local n = Num(Ask(rawget(_G, "GetNumGroupMembers"))) or 0
	if n > 1 and Ask(IsInRaid) ~= true then
		for i = 1, n - 1 do
			local role = Ask(rawget(_G, "UnitGroupRolesAssigned"), "party" .. i)
			local letter = T.LETTER[role] or "D"
			need[letter] = need[letter] - 1
			size = size + 1
		end
	end
	local out = {}
	for i, letter in ipairs(T.ORDER) do
		out[i] = tostring(max(0, min(9, need[letter])))
	end
	return concat(out), size, mine
end
D.Open = Open

-- your listing's dungeons: { ids }, their lowest and highest suggested level (nil: no dungeon listed)
local function Listing()
	local L = rawget(_G, "C_LFGList")
	local entry = L and Ask(L.GetActiveEntryInfo)
	if type(entry) ~= "table" or type(entry.activityIDs) ~= "table" then
		return nil
	end
	local ids, lo, hi = {}, nil, nil
	for _, id in ipairs(entry.activityIDs) do
		id = Num(id)
		local _, a, b, cat = ActivityFacts(id or 0)
		if id and a and cat == T.DUNGEONS and #ids < 3 then
			ids[#ids + 1] = id
			lo = (lo and lo < a) and lo or a
			hi = (hi and hi > b) and hi or b
		end
	end
	if #ids == 0 then
		return nil
	end
	return ids, lo, hi
end
D.Listing = Listing

local function Leader()
	return not Grouped() or Ask(UnitIsGroupLeader, "player") == true
end

local function Encode(c)
	return concat({ "C", T.VERSION, c.id, concat(c.acts, "/"), c.lo, c.hi, c.role, c.open, c.size, c.class,
		c.faction or "-", c.level or 0 }, ",")
end
D.Encode = Encode

local Channel = MelloUI.Channel

local function SendCall(c)
	c.open, c.size, c.role = Open()
	c.sent = Now()
	return Channel.Send(T.PREFIX, Encode(c))
end

-- a call for your listing (its dungeons); the same listing: the call running
local function Call(ids, lo, hi)
	if not M.isEnabled then
		return nil
	end
	local id = NewId()
	S.mine[id] = true
	local c = { id = id, acts = ids, lo = lo, hi = hi, class = ClassToken(), faction = Faction(), level = Level(),
		at = Now(), joins = {}, by = {} }
	S.call = c
	SendCall(c)
	local name = ActivityFacts(ids[1])
	MelloUI:Announce(Tr(TEXT.sent):format(name or ""), "info")
	return c
end
D.Call = Call

function D.CanCallAgain()
	local c = S.call
	return c and (Now() - (c.sent or 0)) >= T.AGAIN or false
end

function D.CallAgain()
	local c = S.call
	if not (c and D.CanCallAgain()) then
		return false
	end
	SendCall(c)
	MelloUI:Announce(Tr(TEXT.again), "info")
	if D.ListChanged then
		D.ListChanged()
	end
	return true
end

function D.EndCall(quiet)
	local c = S.call
	if not c then
		return
	end
	S.call = nil
	Channel.Send(T.PREFIX, concat({ "E", T.VERSION, c.id }, ","))
	if not quiet then
		MelloUI:Announce(Tr(TEXT.ended), "info")
	end
	if D.ListChanged then
		D.ListChanged()
	end
end

-- the listing looked at: a new dungeon listing calls; the listing gone ends the call
local function LookAtListing()
	if not M.isEnabled then
		return
	end
	local ids, lo, hi = Listing()
	local key = ids and concat(ids, "/") or nil
	if key == S.seen then
		return
	end
	S.seen = key
	if not ids then
		D.EndCall(false)
		return
	end
	if not Leader() then
		return
	end
	if S.call then
		D.EndCall(true)
	end
	Call(ids, lo, hi)
end
D.LookAtListing = LookAtListing

-- your group grew: the open roles again; full, the call ends
local function GroupChanged()
	local c = S.call
	if not c then
		return
	end
	local open, size = Open()
	c.open, c.size = open, size
	if size >= T.MAX or open == "000" then
		D.EndCall(false)
	elseif D.ListChanged then
		D.ListChanged()
	end
end

-- a whisper back: joined
local function Joined(sender, id, letter, class, level)
	local c = S.call
	if not (c and c.id == id and T.ROLE[letter]) then
		return
	end
	if c.by[sender] then
		c.by[sender].role = letter
	else
		local row = { name = sender, who = Ambiguate and Ambiguate(sender, "short") or sender, role = letter,
			class = class, level = tonumber(level), at = Now() }
		c.joins[#c.joins + 1] = row
		c.by[sender] = row
		S.count.joins = S.count.joins + 1
		MelloUI:Announce(Tr(TEXT.joinedLine):format(row.who, D.RoleName(letter)), "learn")
	end
	if D.ShowList then
		D.ShowList()
	end
end

--------------------------------------------------------------------------------
-- The receiver: who is called
--------------------------------------------------------------------------------

function D.RoleName(letter)
	local role = T.ROLE[letter] or "DAMAGER"
	local g = rawget(_G, role)
	if type(g) == "string" and g ~= "" then
		return g
	end
	return Tr(({ TANK = "Tank", HEALER = "Healer", DAMAGER = "Damage" })[role])
end

-- whether a call fits you (and why not): the first listed dungeon whose range holds your level is the one shown
local function Fits(c, now)
	if not M.isEnabled then
		return false, "off"
	end
	if S.mine[c.id] then
		return false, "yours"
	end
	local mine = Faction()
	if c.faction ~= "-" and mine and c.faction ~= mine then
		return false, "faction"
	end
	if Grouped() then
		return false, "grouped"
	end
	if Inside() then
		return false, "inside"
	end
	if Fighting() then
		return false, "fight"
	end
	if Ignored(c.sender) then
		return false, "ignored"
	end
	local said = S.notNow[c.sender]
	if said and (now or Now()) - said < T.NOT_NOW then
		return false, "not now"
	end
	local level = Level()
	local act, name
	for _, id in ipairs(c.acts) do
		local n, lo, hi = ActivityFacts(id)
		lo, hi = lo or c.lo, hi or c.hi
		if level and level >= lo and level <= hi then
			act, name, c.lo, c.hi = id, n, lo, hi
			break
		end
	end
	if not act then
		return false, "level"
	end
	local can = false
	for _, letter in ipairs(ClassLetters()) do
		if D.Wants(c, letter) > 0 then
			can = true
			break
		end
	end
	if not can then
		return false, "role"
	end
	c.act, c.name = act, name
	return true
end
D.Fits = Fits

local function Rate(sender, now)
	local r = S.senders[sender]
	if not r or r.at < now - 60 then
		r = { at = now, n = 0 }
		S.senders[sender] = r
	end
	r.n = r.n + 1
	return r.n <= T.PER_SENDER
end

local function Parts(msg)
	local f = {}
	for part in (msg .. ","):gmatch("([^,]*),") do
		f[#f + 1] = part
	end
	return f
end

-- a message of another MelloUI player (`now`: the tests')
function D.Receive(prefix, msg, kind, sender, now)
	if prefix ~= T.PREFIX or Secret(msg) or Secret(sender) or Secret(kind) then
		return
	end
	if type(msg) ~= "string" or type(sender) ~= "string" or not M.isEnabled then
		return
	end
	now = now or Now()
	if not Rate(sender, now) then
		return
	end
	local f = Parts(msg)
	if f[2] ~= T.VERSION then
		return
	end
	local what, id = f[1], f[3]
	if what == "J" and kind == "WHISPER" then
		return Joined(sender, id, f[4], f[5], f[6])
	elseif what == "E" then
		local c = S.calls[id]
		if c then
			c.ended = true
			if D.CallEnded then
				D.CallEnded(c)
			end
		end
		return
	elseif what ~= "C" or kind ~= "CHANNEL" then
		return
	end
	if S.mine[id] then
		return
	end
	local acts = {}
	for a in (f[4] or ""):gmatch("%d+") do
		acts[#acts + 1] = tonumber(a)
	end
	local lo, hi = tonumber(f[5]), tonumber(f[6])
	if #acts == 0 or not (lo and hi) or not T.ROLE[f[7]] or not (f[8] or ""):match("^%d%d%d$") then
		return
	end
	S.count.calls = S.count.calls + 1
	local old = S.calls[id]
	if old and (old.answered or old.shown) then
		return   -- (Call Again: those who saw it once are not called again)
	end
	local c = { id = id, sender = sender, who = Ambiguate and Ambiguate(sender, "short") or sender, acts = acts,
		lo = lo, hi = hi, role = f[7], open = f[8], size = tonumber(f[9]) or 1, class = f[10],
		faction = f[11] or "-", level = tonumber(f[12]), at = now }
	local ok, why = Fits(c, now)
	if not ok then
		S.why = why
		S.count.dropped = S.count.dropped + 1
		return
	end
	S.calls[id] = c
	c.shown = true
	S.count.shown = S.count.shown + 1
	if D.ShowNotice then
		D.ShowNotice(c)
	end
end

-- the call's card: Join with a role
function D.Join(c, letter)
	if not (c and T.ROLE[letter]) or c.answered then
		return false
	end
	if c.ended or Now() - c.at > T.LIFE then
		c.ended = true
		return false
	end
	c.answered = letter
	local msg = concat({ "J", T.VERSION, c.id, letter, ClassToken(), Level() or 0 }, ",")
	if not c.test then
		Channel.Send(T.PREFIX, msg, "WHISPER", c.sender)
	end
	MelloUI:Announce(Tr(TEXT.asked):format(c.who), "info")
	return true
end

function D.NotNow(c)
	if not c then
		return
	end
	c.answered = c.answered or "no"
	if not c.test then
		S.notNow[c.sender] = Now()
	end
end

-- a made-up call as it arrives (the configurator's Show, /mello call test, the Animations page's Play)
function D.Test()
	if not M.isEnabled then
		MelloUI:Announce(Tr(TEXT.off), "info")
		return false
	end
	-- (the caller a tank unless you are one: then a healer; the rest open)
	local tank = ClassLetters()[1] == "T"
	local c = { id = "test", test = true, sender = Tr(TEXT.sampleCaller), who = Tr(TEXT.sampleCaller), acts = {},
		name = Tr(TEXT.sample), lo = 22, hi = 30, role = tank and "H" or "T", open = tank and "103" or "013",
		size = 2, class = tank and "PRIEST" or "WARRIOR", faction = Faction() or "-", level = 25, at = Now() }
	if D.ShowNotice then
		D.ShowNotice(c)
	end
	return true
end

-- the call's sound: each look's own (Core's PlayUISound: Modern's file, Oldschool's, the game's kit)
function D.Sound()
	if M.db and M.db.sound == false then
		return
	end
	MelloUI:PlayUISound("dungeon_call")
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local events = {}

function events.LFG_LIST_ACTIVE_ENTRY_UPDATE()
	LookAtListing()
end

function events.GROUP_ROSTER_UPDATE()
	GroupChanged()
	-- (in a group now: a call's notice and card go)
	if Grouped() and D.HideCall then
		D.HideCall()
	end
end

local OnEvent = Shared("OnEvent on Dungeon Call", function(_, event, ...)
	local fn = events[event]
	if fn then
		fn(...)
	end
end, "script")

-- (2.1.117) the calls kept for this character back above the chat after a /reload or a relog: never in a group
D.Restore = Shared("Dungeon Call: the kept calls back", function()
	if M.isEnabled and not Grouped() and D.RestoreCalls then
		D.RestoreCalls()
	end
end, "timer")

local function Heard(prefix, msg, kind, sender)
	D.Receive(prefix, msg, kind, sender)
end

--------------------------------------------------------------------------------
-- The Play, the slash words
--------------------------------------------------------------------------------

M.Plays = {
	arrive = function()
		if not D.Test() then
			return false
		end
		return true, 3
	end,
}

-- /mello call test | list | end | why | sound
M.SlashWords = {
	test = function()
		D.Test()
	end,
	sound = function()
		MelloUI:PlayUISound("dungeon_call")
	end,
	list = function()
		if S.call and D.ShowList then
			D.ShowList(true)
		else
			MelloUI:Announce(Tr(TEXT.none), "info")
		end
	end,
	["end"] = function()
		D.EndCall(false)
	end,
	why = function()
		local id = Channel.Id()
		MelloUI:Print(("Dungeon Call: %d calls heard, %d shown, %d not for you (the last: %s); %d joined yours; the "
			.. "channel %s; your listing %s"):format(S.count.calls, S.count.shown, S.count.dropped, tostring(S.why),
			S.count.joins, id and ("joined (" .. id .. ")") or "not joined", S.seen or "none"))
	end,
}

--------------------------------------------------------------------------------
-- Enable / disable
--------------------------------------------------------------------------------

function M:OnEnable(db)
	self.db = db
	local f = S.events
	if not f then
		f = CreateFrame("Frame")
		Perf.SetScript(f, "OnEvent", OnEvent)
		S.events = f
	end
	for event in pairs(events) do
		f:RegisterEvent(event)
	end
	Channel.Listen(T.PREFIX, Heard)
	Channel.Want("DungeonCall", true)
	S.seen = nil
	C_Timer.After(2, LookAtListing)
	C_Timer.After(2, D.Restore)
	MelloUI:Fire("dungeoncall", true)
end

function M:OnDisable()
	if S.events then
		S.events:UnregisterAllEvents()
	end
	D.EndCall(true)
	Channel.Listen(T.PREFIX, nil)
	Channel.Want("DungeonCall", false)
	if D.HideCall then
		D.HideCall()
	end
	if D.HideList then
		D.HideList()
	end
	MelloUI:Fire("dungeoncall", false)
end

function M:OnSettingChanged(_, _, db)
	self.db = db
end

-- (the tests')
M.D = D
