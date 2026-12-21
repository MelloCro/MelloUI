--------------------------------------------------------------------------------
-- MelloUI Map - guild members (2.1.117)
--
-- The user, 2026-12-07: "looks like OneForAll has similar option - lets also add compat for that so both work"; a
-- player's feedback: "if someone has both installed, they show on the map twice right next to each other", "could we
-- make both look like OneForAll's?", "lets make sure the tooltip accurately says which addon (or both) are providing
-- the data"; then "can we have an option to show class icons? also is it possible to show offline players last known
-- location, and share that between a private addon channel for each guild as well?", "the option to turn off your own
-- tracking information being shared with others. this should also disable the other addons if we can when its
-- unchecked" (the picks: MelloUI shares too; 7 days; Dot or Class icon; OneForAll left alone).
--
-- One list of your guild's members, each once, from three sources, read (never written) while the map shows:
--   OneForAll   its global OneForAll.MapGuild._members / ._openMap ({ map, x, y, cls, lvl, t }); its rules kept --
--               its own switch (qol.guildMap), 3 minutes (OpenMap's 150 s, a fresh OneForAll report first)
--   MelloUI     the guild's MelloUI players' own places, heard on the guild's addon messages (prefix MelloUIGuild)
--   GuildMap    its global guild_map_pins ({ title, wp = { mapID, x, y }, remainingData = { className,
--               targetLevel } }) while its own icons are on; a player hidden by its Stealth (map 1458 at 0, 0) never
-- (the user, 2026-12-08: "Lets prefer in-memory but if a player does not have an addon, monitor that addon's channel")
-- GuildMap or OneForAll not installed here: their players' own messages to the guild heard directly instead, read
-- only, never sent (Wire below): GuildMap's prefix GuildMapEx1 ("name,rank,level,CLASS,race,x,y,mapID,..."; its class
-- STEALTH: gone; its Stealth place: no place), OneForAll's OFAGuildPos ("P\tmap\tx\ty\tCLASS\tlevel\ttoken", x and
-- y in ten-thousandths; "I\t..." in a dungeon and "X": gone) and OpenMap's OpenMapLoc ("L1\tmap\tx\ty\tCLASS\tlevel",
-- x and y 0..1; "L0": gone), forgotten as the addons themselves forget them. Installed: its own list read, as above.
-- A member more than one has: OneForAll's place, then MelloUI's, then GuildMap's; the tooltip names every source.
-- Your group's members are left to the map's own marks. Each a dot in its class colour (the user: "the class icons
-- dont look great on the map, lets remove them, lets also add an option for dot scale, as well as a checkbox to scale
-- larger when zoomed out"): guildDotScale its size, guildZoomScale bigger as the map zooms out; a right click whispers
-- or invites.
--
-- Offline members (guildOffline): every member seen is remembered by the guild (db.guildSeen[guild][name] = { map, x,
-- y, cls, lvl, at }: the server's time, so it compares between players), forgotten after guildOfflineDays. A member
-- the guild roster says is offline is drawn faded at their last known place. The places go round the guild on the
-- same messages: a member who just went offline is told once (by one player: the others hold back), and a player
-- logging in asks; one answers, the newest places first. One who logged out in another zone than their last place (a
-- hearthstone out of a dungeon) stands in the middle of that zone instead, the tooltip saying only the zone is known.
--
-- Your own place (guildShare, off until you switch it on): sent to your guild only, never from a dungeon or raid; off,
-- nothing of yours goes out and the others are told to drop your dot. GuildMap's and OneForAll's own settings are
-- left as you set them (GuildMap sends your place while it is installed, by its own Stealth).
--
-- The beat (T.BEAT): runs only while it has work -- you share your place, or the guild members show on the open map --
-- and stops itself otherwise (Wake, Needed). Nothing polls for a player who uses neither.
-- Without it, a member the game says went offline is written down from what the sources have of them then, and every
-- member at your logout (KeepPlaces), so their last place is kept all the same.
--
-- The guild's addon messages (prefix MelloUIGuild, kind GUILD; Core/Channel.lua), fields by ",":
--   P,1,map,x,y,CLASS,level            my place (x, y in ten-thousandths)
--   X,1                                 I stopped sharing: my dot gone
--   Q,1                                 a player logging in asks for the offline places
--   L,1,rec;rec;...                     offline places, rec = name:map:x:y:CLASS:level:at
--
--   Guild.Start(db) / Stop()            the module on / off (Map.lua)
--   Guild.Lay()                         the members laid again on the map (its open, close, a setting)
--   Guild.Tick(t)                       the window's OnUpdate
--   Guild.ShareChanged()                guildShare switched
--   Guild.There() -> bool               anything to show: a source loaded or you in a guild
--   Guild.InGuild() -> bool             you are in a guild (the map's rail shows its Guild button)
--
-- (the user, 2026-12-08: "When multiple players are on top of each other, its hard to see who is there ... Ideally we
-- can group players close enough together (based on zoom)") dots that touch on the screen are held as one with a
-- count (MapAddonPins' layer merge, its reach the dots' size): its tooltip lists each member, a click zooms in until
-- they part, a right click whispers or invites any of them.
--
-- The Guild page (the user, 2026-12-08: "add a 'Guild' icon in the map sidebar", "guild display opens to the right and
-- lists all players by last-online with currently online at the top. clicking a name jumps the map view to that player
-- on the map"): the column beside the map (MapQuestLog's mode "guild") lists the whole roster, online first, then by
-- when each was last on; a name on the map glides the map there (MelloUI.Map:GoTo). The game lists offline members
-- only while its guild window's Show Offline Members is ticked: while the page shows it is held ticked, given back
-- when it closes.
--   Guild.Page(pane, width, Head) -> h  the page's rows laid on `pane` (Head(parent): a heading's look), its height
--   Guild.PageShown(on)                 the page shown or not (the roster's offline members held for it)
--   Guild.onChange                      called when the roster or the places changed while the page shows
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Finite, Text, Secret = Safe.Finite, Safe.Text, Safe.IsSecret
local pairs, ipairs, pcall, type, tonumber, tostring, next = pairs, ipairs, pcall, type, tonumber, tostring, next
local floor, random, abs = math.floor, math.random, math.abs
local wipe, concat, sort = wipe, table.concat, table.sort

local Guild = {}
ns.Guild = Guild

local T = {
	OWNER = "MelloUI:Guild", PREFIX = "MelloUIGuild", VERSION = "1",
	EVERY = 1,             -- the members laid again while the map shows
	BEAT = 3,              -- the sharing's beat
	FORGET = 180, FORGET_OPENMAP = 150,   -- (OneForAll's own)
	LIVE_FORGET = 60,      -- a MelloUI player's place, not heard again
	MOVED = 0.005,         -- my place sent again past this share of the map
	ALIVE = 20,            -- else once in this
	REMEMBER = 10,         -- the members seen written down
	ROSTER = 60,           -- the roster asked of the server
	ASK_AFTER = 30, ASK_EVERY = 600,
	TOLD_WITHIN = 300,     -- a member just gone offline: told when seen in the last 5 minutes
	SEND_GAP = 0.5, MSG_MAX = 250, ANSWER_MAX = 60,
	STEALTH_MAP = 1458,    -- (GuildMap's Stealth place)
	SIZE = 14, OFFLINE_ALPHA = 0.45,
	-- (guildZoomScale) the dots' size by the canvas's zoom (canvas.z: a zone filling the view about 19, a continent below
	-- 2.5, the world about 1): as set from ZOOM_NEAR in, up to ZOOM_MAX times at ZOOM_FAR and out
	ZOOM_NEAR = 10, ZOOM_FAR = 1, ZOOM_MAX = 1.8,
	MERGE = 0.9,           -- the dots held as one within this share of their size (on the screen)
	PAGE_ROW = 24, PAGE_LEVEL = 24, PAGE_OFF_ALPHA = 0.6,   -- the Guild page: a member's row, the level's room
	ATLAS = "PlayerPartyBlip", ICON = "Interface\\AddOns\\OneForAll\\Assets\\gem_fill",
	DAY = 86400,
	-- (the addons' own messages, heard while they are not installed: their prefixes, how long a place is kept)
	WIRE = {
		gm = { prefix = "GuildMapEx1", addon = "GuildMap", forget = 30 },    -- (it sends every 4 to 6 s)
		ofa = { prefix = "OFAGuildPos", addon = "OneForAll", forget = 180 },   -- (OneForAll's FORGET)
		om = { prefix = "OpenMapLoc", addon = "OneForAll", forget = 150 },     -- (OneForAll's OPENMAP_FORGET)
	},
}
Guild.T = T

local S = {
	db = nil, on = false,
	keys = {}, found = {},   -- [short name] = { name, map, x, y, cls, lvl, ofa, mello, gm, offline, at }
	live = {},               -- [short name] = { name, map, x, y, cls, lvl, t }: the MelloUI players heard
	wire = { gm = {}, ofa = {}, om = {} },   -- the same, heard on GuildMap's, OneForAll's and OpenMap's own messages
	wired = {},              -- [prefix] = true: listened to now (that addon not installed)
	online = nil,            -- [short name] = true: online by the roster; anyone not in it is offline (the roster lists
	                         -- offline members only while the guild window's Show Offline Members is ticked)
	next = 0, beating = false,
	mine = { map = nil, x = 0, y = 0, t = -1000 }, told = false,   -- my last place sent; told: the guild has one
	remembered = 0, rostered = -1000, asked = -1000, askAt = nil,
	out = {}, sending = false,
	roster = {},             -- (the Guild page) every member the roster lists: { key, name, lvl, cls, zone, rank, online,
	                         -- hours (since last online; nil online) }
	zones = nil,             -- [short name] = the zone an offline member logged out in (LoggedOutIn)
	zoneMaps = nil,          -- [zone's name] = its map (ZoneMap)
	page = false, heldOffline = nil,   -- the page shows; the guild window's Show Offline Members as it was
	tellAt = {},             -- [short name] = at: an offline place to tell, waiting
	answerAt = nil, heard = {},   -- an answer waiting; [short name] = at others told meanwhile
}
Guild.S = S

local function API()
	return MelloUI.Map
end

local function Used(key)
	local I = rawget(MelloUI, "Integrations")
	return not (I and not I.Use(key))
end

local function Now()
	return Finite(GetServerTime and GetServerTime()) or floor(GetTime())
end

local function InGuild()
	local ok, g = pcall(IsInGuild)
	return ok and not Secret(g) and g and true or false
end

local Lang = MelloUI.Lang

-- one key for a player whichever source named them ("Name-Realm", or the name a sender gave)
local function Short(name)
	if type(name) ~= "string" or name == "" or Secret(name) then
		return nil
	end
	local ok, s = pcall(Ambiguate or function(n) return n end, name, "short")
	return (ok and type(s) == "string" and s ~= "") and s or name
end

-- your whole name, "First Last" (the user, 2026-12-08: "Wow forever has first and last names"): UnitName("player")
-- alone is the first name here, the second return of UnitName("player", true) the surname, and the roster and the
-- senders name everyone by both (GuildMap builds its own the same way) -- the first name alone took every guild
-- member who shares it for you, and missed you
local function Me()
	local ok, first, last = pcall(UnitName, "player", true)
	first, last = ok and Text(first) or nil, ok and Text(last) or nil
	if first and last and last ~= "" then
		return first .. " " .. last
	end
	return first
end

-- (the user, 2026-12-07: "We should also never show ourselves on the map") a key that is you, whatever its case or
-- realm
local function IsMe(key)
	local me = Me()
	key = Short(key)
	return me ~= nil and key ~= nil and key:lower() == me:lower()
end

local function InGroup(name)
	if not (IsInGroup and IsInGroup()) then
		return false
	end
	local n = Ambiguate and Ambiguate(name, "none") or name
	return (UnitInParty and UnitInParty(n)) or (UnitInRaid and UnitInRaid(n)) and true or false
end

local function Sharing()
	return S.db ~= nil and S.db.guildShare == true
end
Guild.Sharing = Sharing

-- the guild's own key in what is remembered (its name and realm)
local function GuildKey()
	if not InGuild() then
		return nil
	end
	local ok, name, _, _, realm = pcall(rawget(_G, "GetGuildInfo"), "player")
	name, realm = ok and Text(name) or nil, ok and Text(realm) or nil
	if not name or name == "" then
		return nil
	end
	if not realm or realm == "" then
		local okR, r = pcall(rawget(_G, "GetNormalizedRealmName"))
		realm = okR and Text(r) or "?"
	end
	return name .. "-" .. realm
end

local function Seen(create)
	local db, key = S.db, GuildKey()
	if not (db and key) then
		return nil
	end
	if type(db.guildSeen) ~= "table" then
		if not create then
			return nil
		end
		db.guildSeen = {}
	end
	local list = db.guildSeen[key]
	if type(list) ~= "table" and create then
		list = {}
		db.guildSeen[key] = list
	end
	return type(list) == "table" and list or nil
end

local function KeepFor()
	local d = S.db and Finite(S.db.guildOfflineDays) or 7
	return math.max(1, math.min(30, d)) * T.DAY
end

-- a place a message or a table gave, made sure of
local function Place(map, x, y, cls)
	map, x, y = Finite(tonumber(map)), Finite(tonumber(x)), Finite(tonumber(y))
	if not (map and x and y) or x < 0 or x > 1 or y < 0 or y > 1 or (x == 0 and y == 0) then
		return nil
	end
	map = floor(map)
	if not (C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)) then
		return nil
	end
	if cls ~= nil and not (type(cls) == "string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]) then
		cls = nil
	end
	return map, x, y, cls
end

-- (2026-12-08: a name here is "First Last": one space between words passes, as before no | , : ; nor any other
-- space -- every surname was refused before, so no last place of anyone was kept, sent or taken in)
local function PlainName(n)
	return type(n) == "string" and #n > 0 and #n <= 48 and not n:find("[|,:;\t\r\n]") and not n:find("^ ")
		and not n:find(" $") and not n:find("  ") and n or nil
end

--------------------------------------------------------------------------------
-- The sources
--------------------------------------------------------------------------------

-- OneForAll's guild table, while its switch is on and you are in a guild
local function OneForAll()
	if not Used("OneForAll") then
		return nil
	end
	local F1 = rawget(_G, "OneForAll")
	local GM = type(F1) == "table" and rawget(F1, "MapGuild")
	if type(GM) ~= "table" or type(rawget(GM, "_members")) ~= "table" then
		return nil
	end
	local Q = rawget(F1, "QoL")
	local ok, on = pcall(function()
		return Q.Get("guildMap")
	end)
	if not (ok and on) or not InGuild() then
		return nil
	end
	return GM
end

-- GuildMap's members' pins, while its switch is on, its icons are on and you are in a guild
local function GuildMap()
	if not Used("GuildMap") then
		return nil
	end
	local db = rawget(_G, "GuildMapDB")
	if type(db) == "table" and rawget(db, "toggleIcons") == false then
		return nil
	end
	local pins = rawget(_G, "guild_map_pins")
	if type(pins) ~= "table" or not InGuild() then
		return nil
	end
	return pins
end

-- (GuildMap or OneForAll loaded, or you in a guild: MelloUI's own players) the Guild members row has a use
function Guild.InGuild()
	return InGuild()
end

function Guild.There()
	local fn = C_AddOns and C_AddOns.IsAddOnLoaded
	if fn then
		for _, folder in ipairs({ "GuildMap", "OneForAll" }) do
			local ok, on = pcall(fn, folder)
			if ok and on == true then
				return true
			end
		end
	end
	return InGuild()
end

local liveOnly   -- (Guild.Member: the one member looked for, their key lowered; the others not put)

local function Put(found, key, name, map, x, y, cls, lvl, src)
	if liveOnly and key:lower() ~= liveOnly and tostring(name):lower() ~= liveOnly then
		return
	end
	local had = found[key]
	if had then
		had[src] = true
		return
	end
	local m = { name = name, map = map, x = x, y = y, cls = cls, lvl = lvl }
	m[src] = true
	found[key] = m
end

-- every member a source has now, each once (OneForAll's place, then MelloUI's, then GuildMap's)
local function Live(found)
	local t = GetTime()
	local GM = OneForAll()
	if GM then
		local own = GM._members
		for name, m in pairs(own) do
			local key = Short(name)
			if key and not IsMe(key) and type(m) == "table" and m.map and t - (Finite(m.t) or 0) <= T.FORGET
				and not InGroup(name) then
				Put(found, key, name, m.map, m.x, m.y, m.cls, m.lvl, "ofa")
			end
		end
		local open = rawget(GM, "_openMap")
		if type(open) == "table" then
			for name, m in pairs(open) do
				local key = Short(name)
				local mine = own[name]
				if key and not IsMe(key) and type(m) == "table" and m.map and t - (Finite(m.t) or 0) <= T.FORGET_OPENMAP
					and not (type(mine) == "table" and t - (Finite(mine.t) or 0) <= T.FORGET) and not InGroup(name) then
					Put(found, key, name, m.map, m.x, m.y, m.cls, m.lvl, "ofa")
				end
			end
		end
	end
	-- (the addons not installed here: their members heard on their own messages; the source named the same)
	for kind, list in pairs(S.wire) do
		local forget = T.WIRE[kind].forget
		for key, m in pairs(list) do
			if t - m.t > forget then
				list[key] = nil
			elseif not IsMe(key) and not InGroup(m.name) then
				Put(found, key, m.name, m.map, m.x, m.y, m.cls, m.lvl, kind == "gm" and "gm" or "ofa")
			end
		end
	end
	for key, m in pairs(S.live) do
		if t - m.t > T.LIVE_FORGET then
			S.live[key] = nil
		elseif not InGroup(m.name) then
			Put(found, key, m.name, m.map, m.x, m.y, m.cls, m.lvl, "mello")
		end
	end
	local pins = GuildMap()
	if pins then
		for _, p in pairs(pins) do
			local wp = type(p) == "table" and p.wp
			local key = type(wp) == "table" and Short(p.title)
			if key and not IsMe(key) and not InGroup(p.title) then
				local rd = type(p.remainingData) == "table" and p.remainingData or {}
				local map, x, y = tonumber(wp.mapID), tonumber(wp.x), tonumber(wp.y)
				local hidden = map == T.STEALTH_MAP and x == 0 and y == 0   -- (its Stealth: no place)
				if Finite(map) and not hidden then
					Put(found, key, p.title, map, x, y, rd.className, rd.targetLevel, "gm")
				end
			end
		end
	end
end

-- (2.1.127) where one member is now, by any of their names (any case): map, x, y, their name, offline (their last
-- known place, as the map draws it); nil when none is known -- Route's way to them (MelloUI.Map:GuildMember)
function Guild.Member(name)
	if not (S.on and type(name) == "string" and name ~= "") then
		return nil
	end
	local want = name:lower()
	local found = {}
	liveOnly = want
	local ok = pcall(Live, found)
	liveOnly = nil
	local _, m = next(found)
	if ok and m and not IsMe(m.name) then
		return m.map, m.x, m.y, m.name, false
	end
	for key, f in pairs(S.found) do
		if f.offline and (key:lower() == want or tostring(f.name):lower() == want) then
			return f.map, f.x, f.y, f.name, true
		end
	end
	return nil
end

function MelloUI.Map:GuildMember(name)
	return Guild.Member(name)
end

--------------------------------------------------------------------------------
-- The roster: who is offline
--------------------------------------------------------------------------------

local function AskRoster(force)
	local t = GetTime()
	if not InGuild() or (not force and t - S.rostered < T.ROSTER) then
		return
	end
	S.rostered = t
	local GI = rawget(_G, "C_GuildInfo")
	local ask = (GI and GI.GuildRoster) or rawget(_G, "GuildRoster")
	if ask then
		pcall(ask)
	end
end

local Tell

local function ReadRoster()
	local get, count = rawget(_G, "GetGuildRosterInfo"), rawget(_G, "GetNumGuildMembers")
	if not (get and count) or not InGuild() then
		S.online = nil
		return
	end
	local ok, n = pcall(count)
	n = ok and Finite(n) or 0
	if n <= 0 then
		return   -- (not read yet: the last kept)
	end
	local was, now = S.online, {}
	local roster = {}
	local last = rawget(_G, "GetGuildRosterLastOnline")
	for i = 1, n do
		local okI, name, rank, _, lvl, _, zone, _, _, online, _, cls = pcall(get, i)
		local key = okI and Short(Text(name))
		if key and not Secret(online) and online then
			now[key] = true
		end
		if key and not IsMe(key) then
			local r = { key = key, name = Text(name), lvl = Finite(lvl), cls = Text(cls), zone = Text(zone),
				rank = Text(rank), online = (not Secret(online) and online) and true or false }
			if not r.online and last then
				local okL, y, mo, d, h = pcall(last, i)
				if okL then
					r.hours = (((Finite(y) or 0) * 12 + (Finite(mo) or 0)) * 30 + (Finite(d) or 0)) * 24 + (Finite(h) or 0)
				end
			end
			roster[#roster + 1] = r
		end
	end
	S.roster = roster
	if next(now) == nil then
		return   -- (nothing read, not even you: the last kept, no one taken for offline)
	end
	S.online = now
	if was then
		for key in pairs(was) do
			if not now[key] then
				Tell(key)   -- (just gone offline: their last place to the guild)
			end
		end
	end
	if S.page and Guild.onChange then
		Guild.onChange()
	end
end

--------------------------------------------------------------------------------
-- Messages
--------------------------------------------------------------------------------

local function Channel()
	return MelloUI.Channel
end

local function Flush()
	local msg = table.remove(S.out, 1)
	if not msg then
		S.sending = false
		return
	end
	if InGuild() then
		Channel().Send(T.PREFIX, msg, "GUILD")
	end
	C_Timer.After(T.SEND_GAP, Flush)
end

local function Send(msg)
	S.out[#S.out + 1] = msg
	if not S.sending then
		S.sending = true
		Flush()
	end
end

local function Rec(key, r)
	return concat({ key, r.map, floor(r.x * 10000 + 0.5), floor(r.y * 10000 + 0.5), r.cls or "", Finite(r.lvl) or 0,
		r.at }, ":")
end

-- records packed into messages under the size the game takes
local function SendRecs(list)
	local head = "L," .. T.VERSION .. ","
	local parts, len = {}, #head
	for _, s in ipairs(list) do
		if #parts > 0 and len + #s + 1 > T.MSG_MAX then
			Send(head .. concat(parts, ";"))
			parts, len = {}, #head
		end
		parts[#parts + 1] = s
		len = len + #s + 1
	end
	if #parts > 0 then
		Send(head .. concat(parts, ";"))
	end
end

-- my place to the guild: moved, or once in T.ALIVE; nothing from a dungeon or raid
local function SendMine()
	if not (Sharing() and InGuild()) then
		return
	end
	local inst = IsInInstance and IsInInstance()
	if Secret(inst) or inst then
		return
	end
	local okM, map = pcall(C_Map.GetBestMapForUnit, "player")
	map = okM and Finite(map)
	if not map then
		return
	end
	local okP, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
	if not okP or not pos then
		return
	end
	local okX, x, y = pcall(pos.GetXY, pos)
	x, y = okX and Finite(x), okX and Finite(y)
	if not (x and y) or (x == 0 and y == 0) then
		return
	end
	local m, t = S.mine, GetTime()
	local moved = map ~= m.map or abs(x - m.x) > T.MOVED or abs(y - m.y) > T.MOVED
	if not moved and t - m.t < T.ALIVE then
		return
	end
	local _, cls = UnitClass("player")
	local lvl = Finite(UnitLevel("player")) or 0
	Send(concat({ "P", T.VERSION, map, floor(x * 10000 + 0.5), floor(y * 10000 + 0.5), Text(cls) or "", lvl }, ","))
	m.map, m.x, m.y, m.t = map, x, y, t
	S.told = true
end

-- a member just gone offline: their last place to the guild, after a moment -- unless another told a place as new
Tell = function(key)
	if not (Sharing() and S.on) then
		return
	end
	local list = Seen(false)
	local r = list and list[key]
	if type(r) ~= "table" or Now() - (Finite(r.at) or 0) > T.TOLD_WITHIN then
		return
	end
	S.tellAt[key] = r.at
	C_Timer.After(2 + random() * 8, function()
		local at = S.tellAt[key]
		S.tellAt[key] = nil
		local now = Seen(false)
		local rr = now and now[key]
		if at and type(rr) == "table" and rr.at == at and Sharing() then
			SendRecs({ Rec(key, rr) })
		end
	end)
end

local function Ask()
	if not (Sharing() and InGuild() and S.on) then
		return
	end
	local t = GetTime()
	if t - S.asked < T.ASK_EVERY then
		return
	end
	S.asked = t
	Send("Q," .. T.VERSION)
end

-- asked: the offline places we hold, newest first, after a moment; places another told meanwhile as new left out
local function Answer()
	if S.answerAt or not Sharing() then
		return
	end
	S.answerAt = GetTime()
	wipe(S.heard)
	C_Timer.After(3 + random() * 9, function()
		S.answerAt = nil
		local list = Seen(false)
		if not (list and Sharing()) then
			return
		end
		local recs, now, keep = {}, Now(), KeepFor()
		for key, r in pairs(list) do
			if not IsMe(key) and type(r) == "table" and now - (Finite(r.at) or 0) <= keep
				and (S.heard[key] or -1) < (Finite(r.at) or 0) then
				recs[#recs + 1] = { key = key, r = r }
			end
		end
		sort(recs, function(a, b) return a.r.at > b.r.at end)
		local out = {}
		for i = 1, math.min(#recs, T.ANSWER_MAX) do
			out[i] = Rec(recs[i].key, recs[i].r)
		end
		if #out > 0 then
			SendRecs(out)
		end
	end)
end

local function Heard(_, msg, kind, sender)
	if kind ~= "GUILD" or type(msg) ~= "string" then
		return
	end
	local who = Short(sender)
	if not who or IsMe(who) then
		return
	end
	local what, ver, rest = msg:match("^(%a),(%d+),?(.*)$")
	if ver ~= T.VERSION then
		return
	end
	if what == "P" then
		local map, x, y, cls, lvl = rest:match("^(%d+),(%d+),(%d+),(%u*),(%d+)$")
		map, x, y, cls = Place(map, x and tonumber(x) / 10000, y and tonumber(y) / 10000, cls)
		if map then
			S.live[who] = { name = sender, map = map, x = x, y = y, cls = cls, lvl = tonumber(lvl), t = GetTime() }
		end
	elseif what == "X" then
		S.live[who] = nil
	elseif what == "Q" then
		Answer()
	elseif what == "L" then
		local list = Seen(true)
		if not list then
			return
		end
		local now, keep = Now(), KeepFor()
		for rec in rest:gmatch("[^;]+") do
			local name, map, x, y, cls, lvl, at = rec:match("^([^:]+):(%d+):(%d+):(%d+):(%u*):(%d+):(%d+)$")
			name, at = PlainName(name), Finite(tonumber(at))
			map, x, y, cls = Place(map, x and tonumber(x) / 10000, y and tonumber(y) / 10000, cls)
			if name and map and at and not IsMe(name) and at <= now + 300 and now - at <= keep then
				local had = list[name]
				if not (type(had) == "table" and (Finite(had.at) or 0) >= at) then
					list[name] = { map = map, x = x, y = y, cls = cls, lvl = tonumber(lvl), at = at }
				end
				S.heard[name] = math.max(S.heard[name] or 0, at)
				if S.tellAt[name] and S.tellAt[name] <= at then
					S.tellAt[name] = nil   -- (another told it: ours held back)
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The other addons' own messages, heard while they are not installed (read only: nothing is ever sent on them)
--------------------------------------------------------------------------------

local function Wired(kind, sender, map, x, y, cls, lvl)
	local who = Short(sender)
	if not who or IsMe(who) then
		return
	end
	local list = S.wire[kind]
	if map == nil then
		list[who] = nil   -- (gone: stopped sharing, in a dungeon, or hidden)
		return
	end
	map, x, y, cls = Place(map, x, y, cls)
	if map then
		list[who] = { name = sender, map = map, x = x, y = y, cls = cls, lvl = Finite(tonumber(lvl)), t = GetTime() }
	end
end

local function HeardGuildMap(_, msg, kind, sender)
	if kind ~= "GUILD" or type(msg) ~= "string" or type(sender) ~= "string" then
		return
	end
	local lvl, cls, x, y, map = msg:match("^[^,]*,[^,]*,([^,]*),([^,]*),[^,]*,([^,]*),([^,]*),([^,]*)")
	if cls == "STEALTH" then
		Wired("gm", sender, nil)
		return
	end
	map, x, y = tonumber(map), tonumber(x), tonumber(y)
	if map == T.STEALTH_MAP and x == 0 and y == 0 then
		Wired("gm", sender, nil)   -- (its Stealth: no place)
		return
	end
	Wired("gm", sender, map, x, y, type(cls) == "string" and cls:upper() or nil, lvl)
end

local function HeardOneForAll(_, msg, kind, sender)
	if kind ~= "GUILD" or type(msg) ~= "string" or type(sender) ~= "string" then
		return
	end
	local what = msg:sub(1, 1)
	if what == "X" or what == "I" then
		Wired("ofa", sender, nil)
	elseif what == "P" then
		local map, x, y, cls, lvl = msg:match("^P\t(%d+)\t(%d+)\t(%d+)\t(%u*)\t(%d+)")
		if map then
			Wired("ofa", sender, map, tonumber(x) / 10000, tonumber(y) / 10000, cls, lvl)
		end
	end
end

local function HeardOpenMap(_, msg, kind, sender)
	if kind ~= "GUILD" or type(msg) ~= "string" or type(sender) ~= "string" then
		return
	end
	if msg == "L0" then
		Wired("om", sender, nil)
		return
	end
	local map, x, y, cls, lvl = msg:match("^L1\t(%d+)\t(%d+%.?%d*)\t(%d+%.?%d*)\t(%u*)\t(%d+)$")
	if map then
		Wired("om", sender, map, x, y, cls, lvl)
	end
end

local HEARD = { gm = HeardGuildMap, ofa = HeardOneForAll, om = HeardOpenMap }

local function Loaded(folder)
	local fn = C_AddOns and C_AddOns.IsAddOnLoaded or rawget(_G, "IsAddOnLoaded")
	local ok, on = pcall(fn, folder)
	return ok and on == true
end

-- each addon's messages listened to while it is not installed here (and its switch on the Addons page is on), let go
-- when it is or MelloUI's guild members stop
local function Wire(on)
	for kind, w in pairs(T.WIRE) do
		local want = on and Used(w.addon) and not Loaded(w.addon) or false
		if want ~= (S.wired[w.prefix] == true) then
			S.wired[w.prefix] = want or nil
			Channel().Listen(w.prefix, want and HEARD[kind] or nil)
		end
		if not want then
			wipe(S.wire[kind])
		end
	end
end
Guild.Wire = Wire

--------------------------------------------------------------------------------
-- Remembering
--------------------------------------------------------------------------------

local function Forget(list)
	local now, keep = Now(), KeepFor()
	for key, r in pairs(list) do
		if type(r) ~= "table" or now - (Finite(r.at) or 0) > keep or IsMe(key) then
			list[key] = nil
		end
	end
end

-- (`any`: the roster not asked -- a member the game just said went offline)
local function Remember(found, any)
	local list = Seen(true)
	if not list then
		return
	end
	local now = Now()
	local online = not any and S.online
	for key, m in pairs(found) do
		local map, x, y, cls = Place(m.map, m.x, m.y, m.cls)
		if map and PlainName(key) and not IsMe(key) and not (online and not online[key]) then
			list[key] = { map = map, x = x, y = y, cls = cls, lvl = Finite(tonumber(m.lvl)), at = now }
		end
	end
	Forget(list)
end

--------------------------------------------------------------------------------
-- On the map
--------------------------------------------------------------------------------

local function Age(sec)
	sec = math.max(0, sec)
	if sec < 3600 then
		return Lang.F("%d min", math.max(1, floor(sec / 60)))
	elseif sec < T.DAY then
		return Lang.F("%d h", floor(sec / 3600))
	end
	return Lang.F("%d days", floor(sec / T.DAY))
end

function Guild.Tip(key)
	local m = S.found[key]
	if type(m) ~= "table" then
		return Text(key)
	end
	local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.cls]
	local who = Ambiguate and Ambiguate(m.name, "guild") or m.name
	if c and c.colorStr then
		who = "|c" .. c.colorStr .. who .. "|r"
	end
	local cname = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[m.cls]) or m.cls or ""
	local body = (rawget(_G, "LEVEL") or "Level") .. " " .. tostring(Finite(m.lvl) or "?") .. " " .. cname
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m.map)
	if type(info) == "table" and info.name then
		body = body .. "\n" .. info.name
	end
	local line
	if m.offline then
		body = body .. "\n|cff999999" .. (m.about and Lang.T("Offline, logged out somewhere in this zone")
			or Lang.F("Offline, last seen %s ago", Age(Now() - (m.at or Now())))) .. "|r"
		line = Lang.T("Last known place (MelloUI)")
	else
		local from = {}
		if m.gm then
			from[#from + 1] = "GuildMap"
		end
		if m.mello then
			from[#from + 1] = "MelloUI"
		end
		if m.ofa then
			from[#from + 1] = "OneForAll"
		end
		line = Lang.F("Guild member (%s)", concat(from, ", "))
	end
	return who, body .. "\n|cff66ccff" .. line .. "|r"
end

local function ShortName(name)
	return Ambiguate and Ambiguate(name, "guild") or name
end

-- (2.1.127, Route's Pathfinding 2.0 Beta) the way to a member, followed as they move (Route's M.Chase); nil while
-- Route cannot
local function Route()
	local R = rawget(MelloUI, "Route")
	return type(R) == "table" and type(R.CanChase) == "function" and R:CanChase() and R or nil
end

-- a member's whisper and invite on a menu (or a submenu of one), and the way to them
local function Acts(menu, name)
	local W = MelloUI.Widgets
	if Route() then
		menu:CreateButton(W.Tr("Navigate"), function()
			local R = Route()
			if R and not R:NavigateToPlayer(name) then
				MelloUI:Print(Lang.F("Route: no place known for %s right now.", ShortName(name)))
			end
		end)
	end
	menu:CreateButton(W.Tr("Whisper"), function()
		local CF = rawget(_G, "ChatFrameUtil")
		local tell = (CF and CF.SendTell) or rawget(_G, "ChatFrame_SendTell")
		if tell then
			tell(name)
		end
	end)
	menu:CreateButton(W.Tr("Invite"), function()
		local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or rawget(_G, "InviteUnit")
		if invite then
			invite(name)
		end
	end)
end

-- (a right click: whisper or invite, as GuildMap's own pins had)
local function Menu(name)
	local MU = rawget(_G, "MenuUtil")
	if not (MU and MU.CreateContextMenu and name) then
		return
	end
	MU.CreateContextMenu(UIParent, function(_, root)
		root:CreateTitle(ShortName(name))
		Acts(root, name)
	end)
end

function Guild.Click(key, button)
	local m = S.found[key]
	if button ~= "RightButton" or type(m) ~= "table" or m.offline then
		return
	end
	Menu(m.name)
end

-- the members a merged dot holds, online first, then by name
local function Sorted(keys)
	local list = {}
	for _, key in ipairs(keys) do
		local m = S.found[key]
		if type(m) == "table" then
			list[#list + 1] = m
		end
	end
	sort(list, function(a, b)
		if (a.offline and true or false) ~= (b.offline and true or false) then
			return not a.offline
		end
		return tostring(a.name) < tostring(b.name)
	end)
	return list
end

local function ClassText(m, text)
	local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.cls]
	if c and c.colorStr then
		return "|c" .. c.colorStr .. text .. "|r"
	end
	return text
end

-- (a merged dot) each member on a line: level, name in their class colour, offline ones grey
function Guild.TipMany(keys)
	local list = Sorted(keys)
	local lines = {}
	for _, m in ipairs(list) do
		local line = tostring(Finite(m.lvl) or "?") .. "  " .. ClassText(m, ShortName(m.name))
		if m.offline then
			line = line .. "  |cff999999" .. Lang.T("(offline)") .. "|r"
		end
		lines[#lines + 1] = line
	end
	lines[#lines + 1] = "|cff66ccff" .. Lang.T("Click: zoom in until they part. Right-click: whisper or invite.") .. "|r"
	return Lang.F("%d guild members", #list), concat(lines, "\n")
end

-- (a merged dot's right click) a submenu for each online member
function Guild.ClickMany(keys, button)
	if button ~= "RightButton" then
		return
	end
	local MU = rawget(_G, "MenuUtil")
	if not (MU and MU.CreateContextMenu) then
		return
	end
	local list = {}
	for _, m in ipairs(Sorted(keys)) do
		if not m.offline then
			list[#list + 1] = m
		end
	end
	if #list == 0 then
		return
	end
	MU.CreateContextMenu(UIParent, function(_, root)
		root:CreateTitle(Lang.F("%d guild members", #keys))
		for _, m in ipairs(list) do
			Acts(root:CreateButton(ShortName(m.name)), m.name)
		end
	end)
end

local function HasAtlas(a)
	return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(a) and true or false
end

-- the dots' size now: the setting's scale, bigger as the map zooms out (guildZoomScale)
local function DotScale()
	local db = S.db
	local k = db and Finite(db.guildDotScale) or 1
	k = math.max(0.5, math.min(2.5, k))
	if db and db.guildZoomScale ~= false then
		local AP = ns.AddonPins
		local c = AP and AP.S and AP.S.canvas
		local z = c and Finite(c.z)
		if z and z > 0 then
			local f = (math.log(T.ZOOM_NEAR) - math.log(math.max(T.ZOOM_FAR, math.min(T.ZOOM_NEAR, z))))
				/ (math.log(T.ZOOM_NEAR) - math.log(T.ZOOM_FAR))
			k = k * (1 + (T.ZOOM_MAX - 1) * f)
		end
	end
	return floor(k * 100 + 0.5) / 100   -- (a step of 1%: laid again only when it changes)
end

local function Pin(key, m, k)
	local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.cls]
	local atlas = HasAtlas(T.ATLAS) and T.ATLAS or nil
	return API():AddPin(T.OWNER, key, m.map, m.x, m.y, {
		size = T.SIZE * k, show = "guild", tip = Guild.Tip, click = Guild.Click, right = true,
		tipMany = Guild.TipMany, clickMany = Guild.ClickMany,
		alpha = m.offline and T.OFFLINE_ALPHA or nil,
		atlas = atlas, icon = not atlas and T.ICON or nil, rgb = c and { c.r, c.g, c.b } or nil,
	})
end

local function Shown()
	local A = API()
	return A and A:IsShown() or false
end

-- The zone an offline member logged out in, as the guild itself keeps it (the user, 2026-12-16: "One player logged out
-- immediately after finishing a dungeon and using their hearthstone ... their position is still at the dungeon
-- entrance"): no one sends a place from a dungeon, so the last one heard can be an old one. The roster's zone, else the
-- guild club's (C_Club: its offline members too, whatever the guild window shows); read once a roster update.
local function LoggedOutIn()
	if S.zones then
		return S.zones
	end
	local zones = {}
	S.zones = zones
	local club = rawget(_G, "C_Club")
	if type(club) == "table" and club.GetGuildClubId and club.GetClubMembers and club.GetMemberInfo then
		local E = rawget(_G, "Enum")
		local offline = type(E) == "table" and type(E.ClubMemberPresence) == "table" and E.ClubMemberPresence.Offline or 3
		local okC, id = pcall(club.GetGuildClubId)
		local okM, ids = false, nil
		if okC and id then
			okM, ids = pcall(club.GetClubMembers, id)
		end
		for _, member in ipairs(okM and type(ids) == "table" and ids or {}) do
			local ok, info = pcall(club.GetMemberInfo, id, member)
			if ok and type(info) == "table" and Finite(info.presence) == offline then
				local key, zone = Short(Text(info.name)), Text(info.zone)
				if key and zone and zone ~= "" then
					zones[key] = zone
				end
			end
		end
	end
	for _, r in ipairs(S.roster) do
		if not r.online and r.zone and r.zone ~= "" then
			zones[r.key] = r.zone
		end
	end
	return zones
end

-- the client's zone maps by their names (its own language, as the roster's), read once
local function ZoneMap(name)
	if not S.zoneMaps then
		local root, kind = 947, 3
		local E = rawget(_G, "Enum")
		if type(E) == "table" and type(E.UIMapType) == "table" then
			kind = E.UIMapType.Zone or kind
		end
		if C_Map.GetFallbackWorldMapID then
			local ok, id = pcall(C_Map.GetFallbackWorldMapID)
			root = ok and Finite(id) or root
		end
		local ok, list = pcall(C_Map.GetMapChildrenInfo, root, kind, true)
		if not ok or type(list) ~= "table" or #list == 0 then
			return nil
		end
		S.zoneMaps = {}
		for _, info in ipairs(list) do
			local n, id = Text(info.name), Finite(info.mapID)
			if n and id and not S.zoneMaps[n] then
				S.zoneMaps[n] = id
			end
		end
	end
	return S.zoneMaps[name]
end

-- the zone map a member's remembered place is out of date for: they logged out in another zone. nil: the place stands
-- (the same zone, or one that is no zone on the map -- a dungeon, whose entrance the place is)
local function MovedTo(map, zone)
	local to = zone and ZoneMap(zone)
	if not to then
		return nil
	end
	for _ = 1, 6 do
		if map == to then
			return nil
		end
		local ok, info = pcall(C_Map.GetMapInfo, map)
		if not ok or type(info) ~= "table" then
			break
		end
		if Text(info.name) == zone then
			return nil
		end
		map = Finite(info.parentMapID)
		if not map or map <= 0 then
			break
		end
	end
	return to
end

-- every member laid again; the ones gone let go
function Guild.Lay()
	local found = {}
	if S.on and Shown() then
		Live(found)
		local online = S.online
		if online then
			for key in pairs(found) do
				if not online[key] then
					found[key] = nil   -- (gone offline: their last known place below, not a source's stale one)
				end
			end
		end
		if S.db.guildOffline ~= false and online then
			local list = Seen(false)
			if list then
				local now, keep = Now(), KeepFor()
				for key, r in pairs(list) do
					if not found[key] and not online[key] and type(r) == "table" and now - (Finite(r.at) or 0) <= keep then
						local map, x, y, cls = Place(r.map, r.x, r.y, r.cls)
						if map then
							local to = MovedTo(map, LoggedOutIn()[key])
							if to then
								map, x, y = to, 0.5, 0.5   -- (only the zone is known: its middle, the tooltip says so)
							end
							found[key] = { name = key, map = map, x = x, y = y, cls = cls, lvl = r.lvl, at = r.at,
								offline = true, about = to and true or nil }
						end
					end
				end
			end
		end
	end
	for key in pairs(found) do
		if IsMe(key) then
			found[key] = nil   -- (never yourself, from any source or memory)
		end
	end
	S.found = found
	local A = API()
	for key in pairs(S.keys) do
		if not found[key] then
			A:ClearPin(T.OWNER, key)
			S.keys[key] = nil
		end
	end
	local k = DotScale()
	S.scale = k
	local AP = ns.AddonPins
	if AP and AP.GuildMerge then
		AP.GuildMerge(floor(T.SIZE * k * T.MERGE + 0.5))   -- (the dots that touch held as one)
	end
	for key, m in pairs(found) do
		if Pin(key, m, k) then
			S.keys[key] = true
		end
	end
	if S.page and Guild.onChange then
		Guild.onChange()   -- (the page's names on the map or not)
	end
end

--------------------------------------------------------------------------------
-- The Guild page (the column beside the map: MapQuestLog's mode "guild")
--------------------------------------------------------------------------------

local P = { rows = {}, heads = {}, empty = nil, unplacedOpen = false }

local function LastOn(hours)
	if not hours then
		return ""
	elseif hours < 1 then
		return Lang.T("under an hour ago")
	elseif hours < 24 then
		return Lang.F("%d h ago", hours)
	end
	return Lang.F("%d days ago", floor(hours / 24))
end

local function RowEnter(self)
	local W = MelloUI.Widgets
	local r = self.member
	if not r then
		return
	end
	local title, body
	if S.found[r.key] then
		title, body = Guild.Tip(r.key)
		body = body .. "\n" .. W.Tr("Click: show them on the map")
	else
		local cname = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[r.cls]) or r.cls or ""
		title = ClassText(r, ShortName(r.name))
		body = (rawget(_G, "LEVEL") or "Level") .. " " .. tostring(r.lvl or "?") .. " " .. cname
		if r.rank then
			body = body .. "\n" .. r.rank
		end
		if r.online then
			body = body .. (r.zone and ("\n" .. r.zone) or "")
		else
			body = body .. "\n|cff999999" .. W.Tr("Offline") .. ", " .. LastOn(r.hours) .. "|r"
		end
		body = body .. "\n|cff999999" .. W.Tr("Not on the map: no place known.") .. "|r"
	end
	W.ShowTooltip(self, title, body)
end

local function RowClick(self, button)
	local r = self.member
	if not r then
		return
	end
	if button == "RightButton" then
		if r.online then
			Menu(r.name)
		end
		return
	end
	local A = API()
	if S.found[r.key] and A and A:GoTo(T.OWNER, r.key) then
		MelloUI:PlayUISound("click")
	end
end

local function Row(pane, i)
	local W = MelloUI.Widgets
	local row = P.rows[i]
	if row then
		return row
	end
	row = CreateFrame("Button", nil, pane)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:SetHeight(T.PAGE_ROW)
	row.lvl = W.Text(row, "GameFontHighlightSmall", nil, "mutedText")
	row.lvl:SetPoint("LEFT", row, "LEFT", 2, 0)
	row.lvl:SetWidth(T.PAGE_LEVEL)
	row.lvl:SetJustifyH("RIGHT")
	row.name = W.Text(row, "GameFontHighlight", nil, "text")
	row.name:SetPoint("LEFT", row.lvl, "RIGHT", 8, 0)
	row.name:SetWordWrap(false)
	row.right = W.Text(row, "GameFontHighlightSmall", nil, "mutedText")
	row.right:SetPoint("RIGHT", row, "RIGHT", -4, 0)
	row.right:SetJustifyH("RIGHT")
	row.right:SetWordWrap(false)
	row.name:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
	row:SetScript("OnEnter", RowEnter)
	row:SetScript("OnLeave", W.TipLeave)
	row:SetScript("OnClick", RowClick)
	row.plate = W.RowPlate(row)
	P.rows[i] = row
	return row
end

-- (the user, 2026-12-08: "lets move all the players we don't have a location for to a group at the bottom that is
-- collapsed by default") a heading; the last group's opens and closes with a click (this session)
local function HeadClick(self)
	if not self.folds then
		return
	end
	MelloUI:PlayUISound("click")
	P.unplacedOpen = not P.unplacedOpen
	if Guild.onChange then
		Guild.onChange()
	end
end

local function HeadEnter(self)
	if self.folds then
		MelloUI.Widgets.ShowTooltip(self, self.label:GetText() or "", MelloUI.Widgets.Tr("Click: show or hide them"))
	end
end

local function Head(pane, i, Look)
	local h = P.heads[i]
	if not h then
		h = Look(CreateFrame("Button", nil, pane))
		h:RegisterForClicks("LeftButtonUp")
		h.toggle = h:CreateTexture(nil, "ARTWORK")
		h.toggle:SetSize(14, 14)
		h.toggle:SetPoint("RIGHT", h, "RIGHT", -4, 0)
		h.toggle:SetPoint("BOTTOM", h.label, "BOTTOM", 0, -1)
		h:SetScript("OnClick", HeadClick)
		h:SetScript("OnEnter", HeadEnter)
		h:SetScript("OnLeave", MelloUI.Widgets.TipLeave)
		P.heads[i] = h
	end
	return h
end

-- online first (by name), then by when last online, the latest first
local function ByLastOn(a, b)
	if a.online ~= b.online then
		return a.online
	end
	if not a.online and (a.hours or 1e9) ~= (b.hours or 1e9) then
		return (a.hours or 1e9) < (b.hours or 1e9)
	end
	return tostring(a.name) < tostring(b.name)
end

function Guild.Page(pane, width, Look)
	local W = MelloUI.Widgets
	local list = {}
	for _, r in ipairs(S.roster) do
		list[#list + 1] = r
	end
	sort(list, ByLastOn)
	for _, row in ipairs(P.rows) do
		row:Hide()
		row.member = nil
	end
	for _, h in ipairs(P.heads) do
		h:Hide()
	end
	if not P.empty then
		P.empty = W.Text(pane, "GameFontHighlight", nil, "mutedText")
		P.empty:SetJustifyH("LEFT")
		P.empty:SetWordWrap(true)
	end
	P.empty:Hide()
	if #list == 0 then
		P.empty:SetText(W.Tr(InGuild() and "Reading your guild's roster..." or "You are not in a guild."))
		P.empty:ClearAllPoints()
		P.empty:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, -8)
		P.empty:SetWidth(width - 8)
		P.empty:Show()
		return 40
	end
	-- the groups: online, offline (each with a place on the map), then everyone without one (folded)
	local groups = { { text = "Online: %d" }, { text = "Offline: %d" }, { text = "No location known: %d", folds = true } }
	for _, r in ipairs(list) do
		local g = S.found[r.key] == nil and groups[3] or (r.online and groups[1] or groups[2])
		g[#g + 1] = r
	end
	local y, nh, nr = 0, 0, 0
	for _, g in ipairs(groups) do
		if #g > 0 then
			nh = nh + 1
			local h = Head(pane, nh, Look)
			h.folds = g.folds
			h.label:SetText(W.Tr(g.text):format(#g))
			h.toggle:SetShown(g.folds and true or false)
			if g.folds then
				W.Icon(h.toggle, P.unplacedOpen and "btn_collapse" or "btn_expand")
			end
			h:EnableMouse(g.folds and true or false)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -y)
			h:SetWidth(width)
			h:Show()
			y = y + (Finite(h:GetHeight()) or 28) + 2
			if not g.folds or P.unplacedOpen then
				for _, r in ipairs(g) do
					nr = nr + 1
					local row = Row(pane, nr)
					row.member = r
					row:ClearAllPoints()
					row:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -y)
					row:SetWidth(width)
					row.lvl:SetText(r.lvl and tostring(r.lvl) or "")
					row.name:SetText(ClassText(r, ShortName(r.name)))
					row.right:SetText(r.online and (r.zone or "") or LastOn(r.hours))
					row:SetAlpha((r.online and not g.folds) and 1 or T.PAGE_OFF_ALPHA)
					row:Show()
					y = y + T.PAGE_ROW
				end
			end
		end
	end
	return y + 4
end

-- (the pad) the page's first name
function Guild.FirstRow()
	local row = P.rows[1]
	return row and row:IsShown() and row or nil
end

-- the game's roster lists offline members only while its guild window's Show Offline Members is ticked: held so while
-- the page shows, given back after
local function HoldOffline(on)
	local get, set = rawget(_G, "GetGuildRosterShowOffline"), rawget(_G, "SetGuildRosterShowOffline")
	if not (get and set) then
		return
	end
	if on and S.heldOffline == nil then
		local ok, was = pcall(get)
		if ok and not Secret(was) and not was then
			S.heldOffline = false
			pcall(set, true)
		end
	elseif not on and S.heldOffline ~= nil then
		S.heldOffline = nil
		pcall(set, false)
	end
end

function Guild.PageShown(on)
	on = on and true or false
	if on == S.page then
		return
	end
	S.page = on
	HoldOffline(on)
	if on then
		AskRoster(true)
		ReadRoster()
	end
end

function Guild.Tick(t)
	if not S.beating then
		Guild.Wake()   -- (the guild layer switched on while the map shows)
	end
	-- (zoomed: the dots' size followed at once, not at the next second)
	if t >= S.next or (S.db and S.db.guildZoomScale ~= false and next(S.keys) and DotScale() ~= S.scale) then
		S.next = t + T.EVERY
		Guild.Lay()
		return true
	end
	return false
end

function Guild.Open()
	AskRoster(true)
	Guild.Lay()
	S.next = GetTime() + T.EVERY
	Guild.Wake()
end

--------------------------------------------------------------------------------
-- The beat, the events
--------------------------------------------------------------------------------

-- the guild members on the open map, their layer on
local function Showing()
	local Map = MelloUI.modules and MelloUI.modules.Map
	return Shown() and not (type(Map) == "table" and type(Map.LayerOn) == "function" and Map:LayerOn("guild") == false)
end

-- the beat has work: your place shared, or the guild members shown
local function Needed()
	return S.on and (Sharing() or Showing()) and InGuild()
end

local Beat

-- the beat started when it has work (one chain of timers; each beat looks again and stops when there is none)
local function Wake()
	if not S.beating and Needed() then
		S.beating = true
		C_Timer.After(T.BEAT, Beat)
	end
end
Guild.Wake = Wake

Beat = function()
	if not Needed() then
		S.beating = false
		return
	end
	local t = GetTime()
	SendMine()
	if t - S.remembered >= T.REMEMBER then
		S.remembered = t
		local found = {}
		Live(found)
		Remember(found)
	end
	AskRoster(false)
	if S.askAt and t >= S.askAt then
		S.askAt = nil
		Ask()
	end
	C_Timer.After(T.BEAT, Beat)
end

-- The places written down without the beat (it runs only while you share or the map shows): a member the game says
-- went offline (its line "Name has gone offline.", ERR_FRIEND_OFFLINE_S; the name perhaps a player link) from what
-- the sources have of them now, and every member at your logout
local OFFLINE

local function OfflineName(msg)
	msg = Text(msg)
	if not msg or #msg > 300 then
		return nil
	end
	if OFFLINE == nil then
		local f = Text(rawget(_G, "ERR_FRIEND_OFFLINE_S"))
		OFFLINE = f and ("^" .. f:gsub("%%s", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(.+)") .. "$")
			or false
	end
	if not OFFLINE then
		return nil
	end
	msg = msg:gsub("|Hplayer:[^|]*|h%[?([^%]|]*)%]?|h", "%1")
	return Short(msg:match(OFFLINE))
end

local function KeepPlaces(only)
	if not (S.on and InGuild()) then
		return
	end
	local found = {}
	Live(found)
	if only then
		local m = found[only]
		if not m then
			return
		end
		found = { [only] = m }
	end
	Remember(found, only ~= nil)
end

local frame
local function OnEvent(_, event, arg)
	if event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_GUILD_UPDATE" then
		S.zones = nil
	end
	if event == "CHAT_MSG_SYSTEM" then
		local key = OfflineName(arg)
		if key then
			KeepPlaces(key)
		end
	elseif event == "PLAYER_LOGOUT" then
		KeepPlaces(nil)
	elseif event == "GUILD_ROSTER_UPDATE" then
		ReadRoster()
	elseif event == "PLAYER_GUILD_UPDATE" then
		S.online = nil
		AskRoster(true)
		Wake()
	elseif event == "ADDON_LOADED" and (arg == "GuildMap" or arg == "OneForAll") then
		Wire(S.on)   -- (loaded after all: its own list read, its messages let go)
	end
end

function Guild.Db(db)
	S.db = db or S.db
end

function Guild.Start(db)
	S.db = db
	if S.on then
		return
	end
	S.on = true
	Channel().Listen(T.PREFIX, Heard)
	Wire(true)   -- (GuildMap's and OneForAll's own messages, while they are not installed)
	if not frame then
		frame = CreateFrame("Frame")
		frame:SetScript("OnEvent", OnEvent)
	end
	frame:RegisterEvent("GUILD_ROSTER_UPDATE")
	frame:RegisterEvent("PLAYER_GUILD_UPDATE")
	frame:RegisterEvent("ADDON_LOADED")
	frame:RegisterEvent("CHAT_MSG_SYSTEM")
	frame:RegisterEvent("PLAYER_LOGOUT")
	S.askAt = GetTime() + T.ASK_AFTER
	local list = Seen(false)
	if list then
		Forget(list)
	end
	AskRoster(true)
	Wake()
end

function Guild.Stop()
	if not S.on then
		return
	end
	if S.told and InGuild() then
		Channel().Send(T.PREFIX, "X," .. T.VERSION, "GUILD")
	end
	S.told = false
	S.on = false   -- (the beat stops itself at its next look)
	Channel().Listen(T.PREFIX, nil)
	Wire(false)
	if frame then
		frame:UnregisterAllEvents()
	end
	wipe(S.live)
	Guild.Lay()
end

function Guild.ShareChanged()
	if not Sharing() then
		if S.told and InGuild() then
			Send("X," .. T.VERSION)   -- (the others drop my dot)
		end
		S.told = false
		S.mine.map = nil
		wipe(S.tellAt)
	else
		S.mine.t = -1000
		S.askAt = S.askAt or GetTime()
	end
	Wake()
end
