--------------------------------------------------------------------------------
-- MelloUI Map - the boats and zeppelins, estimated (2.1.98; docs/plans/live-transports.md)
--
-- The user, 2026-11-28: "We are still missing the realtime tracking of boats and zepelins on the map". The client
-- tells addons nothing of them (/mellomap vehicles: none, even on board), so they are worked out: each one runs a
-- fixed loop (MapLoops.lua: its docks, its wait in each, the yards between, the loop's seconds), and one moment of it
-- -- it came into a dock, or it left one -- places it at every moment after, until the server restarts. The user's
-- pick "C" of worldmap_sketch/boats: the boat sailing its trail, a little see-through with a clock on it, and the
-- times at the docks ("leaves 0:35", "in 2:10"); learned, all four ("your rides, party and guild, every MelloUI
-- player, zeppelin shouts"), from:
--   your rides      standing on a boat, your place moves along under you: it left the dock you stood by; it stops by
--                   the next: it came in there (a watch of your place, only near a dock or on board -- started by a
--                   zone's change or your stopping, stopped far from any dock)
--   the shouts      a zeppelin master's "The zeppelin to ... has just arrived" (if Forever has them)
--   your party and guild, every MelloUI player (the core's hidden channel, MelloUI.Channel, 2.1.116; the boats'
--                   own before): the times others learned, sent as they learn them, asked for once (a reply waits a
--                   moment; another's as good: none)
-- Getting better over time (2.1.99; the user, 2026-11-29: "how do we ensure that our users have the most accurate data,
-- is it going to improve over time?"):
--   lengths kept    a loop's length and each crossing's time, once learned, are kept for good (boatLoops): only the
--                   moment a boat was seen goes stale. A length is measured from two sightings of one moment (the
--                   same dock, coming in or leaving) some loops apart, yours or others'; crossings are averaged
--   better wins     every time says how far off it may be now: the moment's own (a ride's, a call's) and the drift
--                   of a length not known exactly, each loop since. The one off by less is kept, not the newer; a
--                   time far off a good one waits for a second sender to agree (a misread, a wrong report)
--   shared basis    a time sent carries the moment it saw, how good it is, the length it was placed by and what
--                   that length rests on, and the crossings timed (an earlier build's times: the moment only)
--   each release    Tools/build_boat_loops.py --learned (run by Tools/release.py) writes the lengths players
--                   measured into MapLoops.lua, so each release starts closer
-- A time off by more than T.FAINT shows fainter and says by how much; off by half a loop it shows nothing; older than
-- T.FORGET it is forgotten. Kept in the module's settings (boatTimes, boatLoops; never in a profile: Map.lua's keep).
--
--   Boats.Start(db) / Stop()          the learning (Map's OnEnable / OnDisable); db: the module's settings
--   Boats.Init(canvas, pins)          the map's layer and its beat (the map's window made)
--   Boats.DockLine(row)               a dock tooltip's line of a data row: its estimate, and the source's line
--   Boats.Channel(on)                 the channel joined or left (the setting)
--   Boats.Mini(on)                    the boats on the minimap (Route's minimap layer), by the same switch
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Finite, Text, Secret = Safe.Finite, Safe.Text, Safe.IsSecret
local W = MelloUI.Widgets
local pairs, ipairs, type, pcall, tonumber = pairs, ipairs, type, pcall, tonumber
local floor, abs, sqrt, min, max, random = math.floor, math.abs, math.sqrt, math.min, math.max, math.random
local wipe = wipe
local EMPTY = {}

local Boats = {}
ns.Boats = Boats

local T = {
	DOCK = 100,           -- yards: a loop's dock and a data row's this near are one (build_quest_list's TRANSPORT_DOCK)
	NEAR = 600,           -- yards from a dock: your place watched
	ABOARD = 45,          -- yards from a dock's point: on its boat or zeppelin (its deck round the point its path names)
	SAMPLE = 0.5,         -- seconds between two looks at your place while watched
	CARRIED = 1.5,        -- yards a second you move standing still: carried
	TOO_FAST = 200,       -- ... past this: a jump (a loading screen, a hearthstone), not a ride
	STILL = 0.3,          -- yards a second under which you are still again ...
	STILL_LOOKS = 3,      -- ... for this many looks in a row: it stopped (or you stepped off and stopped)
	SURE_LOOKS = 2,       -- looks in a row carried before a ride is taken (one: a push, a blink -- not a boat)
	CARRIED_PLUS = 8,     -- yards a second you move past your own speed, walking on deck: carried still
	ARRIVE_NEAR = 100,    -- yards from a dock the boat last carried you: it came in there (you may walk off at once,
	                      -- the user's ride of 2026-11-29 into Powderfuse Port learned nothing: a still deck asked)
	AWAY = 300,           -- yards from the dock a ride left (or another continent): back there is a loop's arrival
	LOOK_AFTER = 3,       -- seconds after the start your place is looked at once (the start comes after the login's
	                      -- events: the user, 2026-11-29, 20 yards from a dock after a reload, no watch)
	TRACE = 8,            -- the ride's last moments kept for /mellomap boats
	RIDE_LOOKS = 2400,    -- looks a ride is watched at most (20 minutes)
	SHOUT_NEAR = 500,     -- yards: a zeppelin master's call is of the tower this near
	-- how far off a time may be now: its moment's own, and its loop's length's doubt for every loop since
	E_RIDE = 3,           -- seconds a ride's moment may be off (two looks a second, a still deck asked)
	E_SHOUT = 2,          -- ... a zeppelin master's call's
	E_EARLIER = 6,        -- ... a time an earlier build sent (it says nothing of how good it is)
	E_PASSED = 0.5,       -- ... more each time a time is passed on
	DATA_CE = 0.5,        -- seconds a length of the server's data (cmangos') may be off a loop (2026-11-29, against
	                      -- the lengths measured on Forever: five of its seven within 0.01, one 0.15, one 2.3 short)
	LEG_CE = 2,           -- ... a loop of crossings timed whole, for each crossing
	SOME_CE = 0.05,       -- ... a share of the loop: some crossings timed, the others at their pace
	GUESS_CE = 0.1,       -- ... a share of the loop: none timed, the yards at the known boats' pace
	CE_MIN = 0.02,        -- a length never surer than this
	AMBIGUOUS = 0.25,     -- two sightings this share of a loop's doubt apart: which loop each was is not sure
	AVERAGE = 10,         -- a crossing's time: the mean of its last this many timings at most (it can still move)
	FAINT = 20,           -- seconds a time may be off: past this it shows fainter, saying by how much
	FORGET = 7 * 24 * 3600,   -- seconds: a time this old is forgotten (the lengths are kept for good)
	DISAGREE = 20,        -- seconds another's time lies off a good one of yours: held until a second sender agrees
	SKEW = 120,           -- seconds a time may lie ahead of your clock
	CYCLE_OFF = 0.2,      -- a loop's length this share off the data's: a misread, not taken
	LEG_OFF = 0.4,        -- a crossing timed whole this share off the data's guess: a misread, not kept (the user's
	                      -- rides of 2026-11-29: Steamwheedle to Powderfuse 75 s, back 72, the guesses 65 and 66)
	ALPHA = 0.82,         -- the boat's mark (an estimate) ...
	ALPHA_OLD = 0.5,      -- ... an old time's
	CORNER = "badge_clock",   -- its clock (MapPins' spec.corner)
	MOVE_SLOW = 0.5,      -- seconds between the boats' places on the map ...
	MOVE_FAST = 0.1,      -- ... from this zoom on (they move further on the screen)
	FAST_FROM = 4,
	MINI_SIZE = 13,       -- on the minimap (the flight masters': MapLayers' MINI.SIZE)
	OWNER = "Map boats",  -- on Route's minimap layer
	PREFIX = "MelloUIBoat",
	JOIN_AFTER = 30,      -- seconds after the start the channel is wanted and the guild asked (Core/Channel.lua)
	ASK_AFTER = 8,        -- ... the channel asked after joining
	ASK_EVERY = 600,      -- seconds between two asks of one audience
	REPLY = { 2, 8 },     -- seconds a reply waits (at random)
	SEND_EVERY = 60,      -- seconds between two sends of one loop's time
	PER_SENDER = 20,      -- messages a minute taken from one sender
	ICONS = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\",
	MARK = { [1] = "mark_boat", [2] = "mark_zeppelin", [5] = "mark_zeppelin" },
}
Boats.T = T

local TEXT = {
	estimate = "%s (estimate)",
	arrives = "Arrives in %s in about %s",
	inDock = "In the dock, leaves in about %s",
	nextIn = "Next one in about %s",
	leaves = "leaves %s",
	comes = "in %s",
	ride = "Estimated from your ride %s ago.",
	shout = "Estimated from the zeppelin master's call %s ago.",
	other = "Estimated from %s's time, %s ago.",
	oneForAll = "From OneForAll's timetable.",   -- (2.1.119)
	off = "It may be off by up to %s.",
	moment = "a moment",
	minutes = "%d min",
	hours = "%d h",
}
Boats.TEXT = TEXT

local S = { settings = nil, db = nil, loops = nil, ver = 0, doubt = {}, index = nil, watch = nil, ride = nil, last = nil,
	sent = {}, asked = {}, senders = {}, waiting = {}, events = nil, canvas = nil, pins = nil, beat = nil, specs = {}, on = false,
	mini = { marks = {}, n = 0, want = false },
	-- (/mellomap boats: what the learning saw -- the watch's starts, the zeppelin calls, the messages)
	count = { watch = 0, calls = 0, sent = 0, got = 0, blank = 0, mine = 0 }, call = nil, trace = {}, traceN = 0,
	-- (a number of this session's on every message: the game hands your own back, and Forever's sender names are
	-- not UnitName's -- the user's /mellomap boats of 2026-11-29: "8 sent, 8 got")
	tag = tostring(math.random(100000, 999999)), from = nil }
for i = 1, T.TRACE do
	S.trace[i] = { at = 0 }
end
Boats.S = S

--------------------------------------------------------------------------------
-- The clock: the server's seconds (the same for every player), smooth between its ticks
--------------------------------------------------------------------------------

local syncS, syncT
local function Now()
	local s = Finite(GetServerTime and GetServerTime())
	local t = GetTime()
	if not s then
		return t
	end
	if s ~= syncS then
		syncS, syncT = s, t
	end
	return s + min(0.999, max(0, t - syncT))
end
Boats.Now = Now

local function Clock(s)
	s = max(0, floor(s + 0.5))
	return ("%d:%02d"):format(floor(s / 60), s % 60)
end
Boats.Clock = Clock

--------------------------------------------------------------------------------
-- The loops, each dock with its row of the map's data (its name, its way's title, its kind, its side)
--------------------------------------------------------------------------------

local function Near(c1, x1, y1, c2, x2, y2, r)
	return c1 == c2 and abs(x1 - x2) < r and abs(y1 - y2) < r
end

local function Index()
	local index = S.index
	if index then
		return index
	end
	local data = rawget(_G, "MelloUI_QuestListData")
	local rows = type(data) == "table" and type(data.transports) == "table" and data.transports or {}
	index = { list = {}, byId = {}, byRow = {} }
	for _, loop in ipairs(ns.MapLoops or {}) do
		local n = #loop.docks
		local e = { loop = loop, id = loop.id, docks = {} }
		for i, d in ipairs(loop.docks) do
			local nx = loop.docks[i % n + 1]
			local dock = { cont = d[1], x = d[2], y = d[3] }
			for _, row in ipairs(rows) do
				if Near(row[5], row[6], row[7], d[1], d[2], d[3], T.DOCK)
					and Near(row[11], row[12], row[13], nx[1], nx[2], nx[3], T.DOCK) then
					dock.row = row
					e.kind, e.side = e.kind or row[1], e.side or row[2]
					index.byRow[row] = { e, i }
					break
				end
			end
			e.docks[i] = dock
		end
		index.list[#index.list + 1] = e
		index.byId[loop.id] = e
	end
	S.index = index
	return index
end
Boats.Index = Index

-- a loop's lengths learned, kept for good (the module's boatLoops; `make`: made when missing): c seconds a loop, give or
-- take ce, by "measured" (two sightings of one moment some loops apart) or "shared" (another's measured one); legs[i]
-- the crossing from dock i timed whole (the mean of its last ln[i] timings); marks[mark] the last sighting of each
-- moment ({ t, e }); pend a measured length far off a good one, waiting for a second to agree
local function Loop(id, make)
	local db = S.loops
	local L = db and db[id]
	if type(L) ~= "table" then
		if not (make and db) then
			return nil
		end
		L = {}
		db[id] = L
	end
	if make then
		L.legs = type(L.legs) == "table" and L.legs or {}
		L.ln = type(L.ln) == "table" and L.ln or {}
		L.marks = type(L.marks) == "table" and L.marks or {}
	end
	return L
end
Boats.Loop = Loop

local function Bump()
	S.ver = S.ver + 1
end

-- a loop's moments by its lengths known (`dataOnly`: the shipped data's alone): it comes into dock i at arr[i] (arr[1]
-- = 0), leaves at dep[i], sails ride[i] seconds to the next, a loop of c, give or take ce, by: "measured" / "shared"
-- (boatLoops), "data" (MapLoops: the server's, or measured by players before the release), "crossings" (every
-- crossing timed whole), "some" (some timed, the others at their pace), "guess" (the yards at the known boats' pace).
-- A crossing timed (yours, then the shipped one) takes its own time (the user's rides of 2026-11-29: 75 s there, 72
-- back -- one loop time by the yards swung between the two); with the loop's length known, the untimed ones share
-- what is left, all timed ones fitted to it
local function Times(e, dataOnly)
	local ver = dataOnly and -1 or S.ver
	local tm = dataOnly and e.dataTimes or e.times
	if tm and tm.ver == ver then
		return tm
	end
	local loop = e.loop
	local L = not dataOnly and Loop(e.id) or nil
	local mine = L and type(L.legs) == "table" and L.legs or EMPTY
	local shipped = type(loop.rides) == "table" and loop.rides or EMPTY
	local n = #loop.docks
	local waits, yards, knownT, knownY, timed, count = 0, 0, 0, 0, {}, 0
	for i, d in ipairs(loop.docks) do
		local y = loop.legs[i] or 0
		waits, yards = waits + d[4], yards + y
		local v = (not dataOnly and Finite(mine[i])) or Finite(shipped[i])
		if v and v > 0 then
			timed[i] = v
			knownT, knownY, count = knownT + v, knownY + y, count + 1
		end
	end
	local c, ce, by
	if L and Finite(L.c) and Finite(L.ce) and L.c > waits then
		c, ce, by = L.c, L.ce, L.by == "shared" and "shared" or "measured"
	elseif loop.data then
		c, ce, by = loop.cycle, Finite(loop.ce) or T.DATA_CE, "data"
	end
	local restY = yards - knownY
	local rest, fit = 0, 1
	if c then
		rest = max(0, c - waits - knownT)
		if restY <= 0 and knownT > 0 then
			fit, rest = max(0, c - waits) / knownT, 0   -- (every crossing timed: fitted to the length known)
		end
	elseif count == n and n > 0 then
		ce, by = T.LEG_CE * n, "crossings"
	elseif knownY > 0 then
		rest = restY * knownT / knownY
		ce, by = T.SOME_CE * (waits + knownT + rest), "some"
	else
		rest = max(0, loop.cycle - waits)
		ce, by = T.GUESS_CE * loop.cycle, "guess"
	end
	tm = { ver = ver, arr = {}, dep = {}, ride = {}, ce = max(T.CE_MIN, ce), by = by }
	local t = 0
	for i, d in ipairs(loop.docks) do
		tm.arr[i] = t
		t = t + d[4]
		tm.dep[i] = t
		tm.ride[i] = timed[i] and timed[i] * fit or (restY > 0 and rest * (loop.legs[i] or 0) / restY or 0)
		t = t + tm.ride[i]
	end
	tm.c = t
	if dataOnly then
		e.dataTimes = tm
	else
		e.times = tm
	end
	return tm
end
Boats.Times = Times

-- a time's loop zero (the moment its boat came into its first dock), by the lengths known now: from the moment it saw
-- (k.mark "<dock><arrive|depart>", k.markAt), so a length learned later places it better; a time with no moment (an
-- earlier build's share): its own k.at. Kept a time while the lengths stay
local zeros = setmetatable({}, { __mode = "k" })
local function At(e, k)
	local z = zeros[k]
	if z and z.ver == S.ver then
		return z.at
	end
	local at = Finite(k.at)
	local i, kind = nil, nil
	if type(k.mark) == "string" then
		i, kind = k.mark:match("^(%d+)(%a+)$")
		i = tonumber(i)
	end
	local t = Finite(k.markAt)
	local tm = Times(e)
	if t and i and tm.arr[i] then
		at = t - (kind == "arrive" and tm.arr[i] or tm.dep[i])
	end
	at = at or 0
	zeros[k] = { ver = S.ver, at = at }
	return at
end
Boats.At = At

-- how far off a time may be at `now`, in seconds: its moment's own, and the length's doubt for every loop since
local function Err(e, k, now)
	local tm = Times(e)
	local age = max(0, now - (Finite(k.learned) or now))
	return (Finite(k.e) or T.E_EARLIER) + age / tm.c * tm.ce
end
Boats.Err = Err

-- a loop's time known, its age and how far off it may be now; nil: none, forgotten, or off by half a loop (it says
-- nothing then; a length learned later may make it good again)
local function Entry(e)
	local db = S.db
	local k = db and db[e.id]
	if type(k) ~= "table" or not (Finite(k.at) or Finite(k.markAt)) then
		return nil
	end
	local now = Now()
	local age = now - (Finite(k.learned) or 0)
	if age > T.FORGET or age < -T.SKEW then
		db[e.id] = nil
		return nil
	end
	local err = Err(e, k, now)
	if err > Times(e).c / 2 then
		return nil
	end
	return k, max(0, age), err
end
Boats.Entry = Entry

-- a loop's time known and how far off it may be (Entry's, its age left out)
local function Held(e)
	local k, _, err = Entry(e)
	return k, err
end

-- where a loop's boat is at `now`: in dock i (`leaves` seconds), or on leg i (from dock i to the next, p of the way,
-- `arrives` seconds)
function Boats.Where(e, k, now)
	local tm = Times(e)
	local c = tm.c
	local t = (now - At(e, k)) % c
	local n = #tm.arr
	for i = 1, n do
		if t < tm.dep[i] then
			return { dock = i, leaves = tm.dep[i] - t }
		end
		local arrive = i < n and tm.arr[i + 1] or c
		if t < arrive then
			local r = tm.ride[i]
			return { leg = i, p = r > 0 and (t - tm.dep[i]) / r or 1, arrives = arrive - t }
		end
	end
	return { dock = 1, leaves = tm.dep[1] }
end

-- seconds until a loop's boat next comes into dock i; 0 and the seconds it leaves in while it is in
local function NextIn(e, k, i, now)
	local tm = Times(e)
	local c = tm.c
	local t = (now - At(e, k)) % c
	if t >= tm.arr[i] and t < tm.dep[i] then
		return 0, tm.dep[i] - t
	end
	return (tm.arr[i] - t) % c
end
Boats.NextIn = NextIn

--------------------------------------------------------------------------------
-- Learning: the lengths (kept for good), and the time a boat was seen (the better one kept)
--------------------------------------------------------------------------------

local Send

-- two lengths of a loop as one: by their doubts (the surer one weighs more)
local function Join(c1, e1, c2, e2)
	local w1, w2 = 1 / (e1 * e1), 1 / (e2 * e2)
	return (c1 * w1 + c2 * w2) / (w1 + w2), max(T.CE_MIN, 1 / sqrt(w1 + w2))
end

-- far apart by more than their doubts allow (three times)
local function Apart(c1, e1, c2, e2)
	return abs(c1 - c2) > 3 * sqrt(e1 * e1 + e2 * e2)
end

-- a crossing timed whole (`secs` from dock `from` to the next) into its mean; a misread one (far off the data's
-- guess) not kept
local function Cross(e, from, secs)
	local guess = Times(e, true).ride[from]
	if not (guess and guess > 0 and abs(secs - guess) <= guess * T.LEG_OFF) then
		return
	end
	local L = Loop(e.id, true)
	local had = Finite(L.legs[from])
	local n = had and min(Finite(L.ln[from]) or 1, T.AVERAGE - 1) or 0
	L.legs[from] = had and (had * n + secs) / (n + 1) or secs
	L.ln[from] = n + 1
	Bump()
end

-- a sighting of one moment (`mark`) at `t`, off by up to `err`: with the last one of that moment some loops before, the
-- loop's length -- when which loop each was is sure (their distance times the length's doubt within T.AMBIGUOUS of a
-- loop). One far off a good length waits for a second like it (a misread; or the data wrong: route 301's cmangos
-- length is 2.3 s short of Forever's)
local function Measure(e, mark, t, err)
	local L = Loop(e.id, true)
	local a = L.marks[mark]
	L.marks[mark] = { t = t, e = err }
	local at, ae = type(a) == "table" and Finite(a.t), type(a) == "table" and Finite(a.e)
	if not (at and ae) then
		return
	end
	local tm = Times(e)
	local c, ce = tm.c, tm.ce
	local span = t - at
	if span < c / 2 or span * ce / (c * c) > T.AMBIGUOUS then
		return
	end
	local n = floor(span / c + 0.5)
	local cm, cme = span / n, max(T.CE_MIN, (err + ae) / n)
	if abs(cm - e.loop.cycle) > e.loop.cycle * T.CYCLE_OFF then
		return
	end
	if Apart(cm, cme, c, ce) then
		-- (a second from another visit: a ride's leaving and coming in measured against the same earlier ride are one)
		local p = L.pend
		local other = type(p) ~= "table" or not Finite(p.t) or t - p.t >= c / 2
		if other and type(p) == "table" and Finite(p.c) and Finite(p.ce) and not Apart(p.c, p.ce, cm, cme) then
			L.c, L.ce = Join(p.c, p.ce, cm, cme)
			L.by, L.pend = "measured", nil
			Bump()
		elseif other then
			L.pend = { c = cm, ce = cme, t = t }
		end
		return
	end
	L.c, L.ce = Join(c, ce, cm, cme)
	L.by, L.pend = "measured", nil
	Bump()
end

-- the one of two times kept: the one off by less now (the newer of two as good); another's far off a good one of yours
-- only when a second sender agrees with it (your own eyes always)
local function Better(e, new, old, now, mine)
	if type(old) ~= "table" or not (Finite(old.at) or Finite(old.markAt)) then
		return true
	end
	local c = Times(e).c
	local oldErr, newErr = Err(e, old, now), Err(e, new, now)
	local function Off(a, b)
		return abs((a - b + c / 2) % c - c / 2)
	end
	local at = At(e, new)
	if not mine and oldErr < T.FAINT and Off(at, At(e, old)) > max(T.DISAGREE, 3 * (oldErr + newErr)) then
		local d = S.doubt[e.id]
		if d and d.who ~= new.who and Off(at, d.at) <= 3 * (newErr + d.e) then
			S.doubt[e.id] = nil
			return true
		end
		S.doubt[e.id] = { at = at, e = newErr, who = new.who }
		return false, true
	end
	return newErr <= oldErr + 0.5
end

-- a time held (k) or not: the better kept, yours sent on; took, and whether it was held in doubt
local function Take(e, k, now, mine)
	local db = S.db
	if not db then
		return false
	end
	local took, doubted = Better(e, k, db[e.id], now, mine)
	if took then
		db[e.id] = k
	end
	Boats.Changed()
	if took and mine then
		Send(e, k)
	end
	return took, doubted
end

-- a loop's boat came into ("arrive") or left ("depart") its dock i at `when`; src: "ride" | "shout" | "party" |
-- "guild" | "channel", who: a sender's name, err: how far off the moment may be (yours: T.E_RIDE / T.E_SHOUT).
-- `leg`: an arrival's crossing timed whole (seconds from the dock before); `now`: the tests'
local function Learn(e, i, kind, when, src, who, leg, err, now)
	if not S.db then
		return
	end
	local mine = src == "ride" or src == "shout"
	err = err or (src == "shout" and T.E_SHOUT) or T.E_RIDE
	if leg then
		Cross(e, (i - 2) % #e.docks + 1, leg)
	end
	local mark = i .. kind
	Measure(e, mark, when, err)
	local k = { learned = when, src = src, who = who, e = err, mark = mark, markAt = when }
	k.at = At(e, k)
	return Take(e, k, now or Now(), mine)
end
Boats.Learn = Learn

--------------------------------------------------------------------------------
-- Your rides: your place watched near a dock or on board
--------------------------------------------------------------------------------

-- your place in the world's yards (the paths' own: GetWorldPosFromMapPos), nil where it is not to be had
local function PlayerWorld()
	local CM = C_Map
	if not (CM and CM.GetBestMapForUnit and CM.GetPlayerMapPosition and CM.GetWorldPosFromMapPos) then
		return nil
	end
	local ok, mapID = pcall(CM.GetBestMapForUnit, "player")
	mapID = ok and Finite(mapID) or nil
	if not mapID then
		return nil
	end
	local okP, pos = pcall(CM.GetPlayerMapPosition, mapID, "player")
	if not (okP and type(pos) == "table") then
		return nil
	end
	local okW, cont, wp = pcall(CM.GetWorldPosFromMapPos, mapID, pos)
	if not (okW and type(wp) == "table" and wp.GetXY) then
		return nil
	end
	local okX, x, y = pcall(wp.GetXY, wp)
	cont, x, y = Finite(cont), okX and Finite(x) or nil, okX and Finite(y) or nil
	if cont and x and y then
		return cont, x, y
	end
	return nil
end
Boats.PlayerWorld = PlayerWorld

-- the loops' dock nearest a place within r yards (of loop `only`, when given): its loop, its index
local function DockNear(cont, x, y, r, only)
	local best, bi, bd
	for _, e in ipairs(Index().list) do
		if not only or e == only then
			for i, d in ipairs(e.docks) do
				if d.cont == cont then
					local dd = sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2)
					if dd < r and (not bd or dd < bd) then
						best, bi, bd = e, i, dd
					end
				end
			end
		end
	end
	return best, bi
end

local function Speed()
	local get = rawget(_G, "GetUnitSpeed")
	if not get then
		return 0
	end
	local ok, s = pcall(get, "player")
	return ok and Finite(s) or 0
end

-- you moving by your own feet (or mount, or swimming): GetUnitSpeed's, or the game's own "moving" when it says 0
local function Moving(speed)
	if speed > 0 then
		return true
	end
	local get = rawget(_G, "IsPlayerMoving")
	if not get then
		return false
	end
	local ok, on = pcall(get)
	return ok and not Secret(on) and on == true
end

-- a moment of the ride kept (/mellomap boats): what, at, the dock's loop and index, a measure (yards a second or
-- yards), the ring's tables made once
local function Trace(what, at, e, i, v)
	S.traceN = S.traceN + 1
	local t = S.trace[(S.traceN - 1) % T.TRACE + 1]
	t.what, t.at, t.e, t.i, t.v = what, at, e, i, v
end
Boats.Trace = Trace

local function OnTaxi()
	if not UnitOnTaxi then
		return false
	end
	local ok, on = pcall(UnitOnTaxi, "player")
	return ok and not Secret(on) and on == true
end

-- one look at your place (the watch's beat; `now`, `cont, x, y`, `speed`: the tests')
function Boats.Look(now, cont, x, y, speed)
	now = now or Now()
	if not cont then
		cont, x, y = PlayerWorld()
	end
	local given = speed ~= nil
	speed = speed or Speed()
	local last = S.last
	if not cont then
		if last then
			last.cont = nil
		end
		if S.ride then
			S.count.blank = S.count.blank + 1
		end
		return
	end
	if not last then
		last = {}
		S.last = last
	end
	-- (the look before this one: where you were, and when)
	local pc, px, py, pat = last.cont, last.x, last.y, last.at
	last.cont, last.x, last.y, last.at = cont, x, y, now
	local rate
	if pc == cont and now > pat then
		rate = sqrt((x - px) ^ 2 + (y - py) ^ 2) / (now - pat)
	end
	local moving = given and speed > 0 or (not given and Moving(speed))
	local fast = rate and rate < T.TOO_FAST and not OnTaxi()
	local carried = fast and not moving and rate > T.CARRIED
	last.rate, last.speed, last.carried = rate, speed, carried   -- (/mellomap boats)
	local ride = S.ride
	if not ride then
		if carried then
			-- it moves under you: the boat leaving the dock you stood by (taken on the next look, still carried)
			local e, i = DockNear(pc, px, py, T.ABOARD)
			S.ride = { e = e, from = i, at = pat, sure = false, n = 1, still = 0, looks = 0, far = false,
				cc = cont, cx = x, cy = y, cat = now }
		elseif not DockNear(cont, x, y, T.NEAR) then
			Boats.Watch(false)
		end
		return
	end
	ride.looks = ride.looks + 1
	-- (walking on a moving deck: faster over the ground than your own feet)
	local aboard = carried or (fast and moving and rate > speed + T.CARRIED_PLUS)
	if aboard then
		ride.still = 0
		ride.cc, ride.cx, ride.cy, ride.cat = cont, x, y, now
		if not ride.sure then
			ride.n = ride.n + 1
			if ride.n >= T.SURE_LOOKS then
				ride.sure = true
				Trace("left", ride.at, ride.e, ride.from, rate)
				if ride.e then
					Learn(ride.e, ride.from, "depart", ride.at, "ride")
				end
			end
		end
		if not ride.far then
			local d = ride.e and ride.e.docks[ride.from]
			if not d or d.cont ~= cont or sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) > T.AWAY then
				ride.far = true
			end
		end
	elseif not ride.sure then
		S.ride = nil   -- (one look: a push, a blink, a fall -- no boat)
		return
	elseif rate and rate < T.STILL and not moving then
		ride.still = ride.still + 1
		if ride.still >= T.STILL_LOOKS then
			-- still: the boat stopped, or you stepped off and stopped -- the dock by the place it last carried you
			-- (a loop's own; back at the one it left only after a loop away), at that moment
			local e, i = DockNear(ride.cc, ride.cx, ride.cy, T.ARRIVE_NEAR, ride.e)
			if e and (e ~= ride.e or i ~= ride.from or ride.far) then
				Trace("arrived", ride.cat, e, i)
				-- (from the dock before, straight: the crossing timed whole)
				local leg = e == ride.e and ride.from and i == ride.from % #e.docks + 1 and ride.cat - ride.at or nil
				Learn(e, i, "arrive", ride.cat, "ride", nil, leg)
			else
				local ne, ni = DockNear(ride.cc, ride.cx, ride.cy, 100000)
				local d = ne and ne.docks[ni]
				Trace(e and "back" or "off", ride.cat, ne, ni, d and sqrt((d.x - ride.cx) ^ 2 + (d.y - ride.cy) ^ 2))
			end
			S.ride = nil
		end
	elseif moving then
		ride.still = 0   -- (walking about on deck, or off it)
	end
	if S.ride and ride.looks > T.RIDE_LOOKS then
		S.ride = nil
	end
end

local function WatchBeat(f, elapsed)
	f.wait = (f.wait or 0) - elapsed
	if f.wait > 0 then
		return
	end
	f.wait = T.SAMPLE
	Boats.Look()
end

function Boats.Watch(on)
	local f = S.watch
	if on and not f then
		f = CreateFrame("Frame")
		f:Hide()
		f:SetScript("OnUpdate", WatchBeat)
		S.watch = f
	end
	if on and not f:IsShown() then
		S.count.watch = S.count.watch + 1
	end
	if f then
		f:SetShown(on and true or false)
	end
	if not on then
		S.ride, S.last = nil, nil
	end
end

-- (a zone's change, your stopping, the start) near a dock: your place watched
local function Nearby()
	if S.watch and S.watch:IsShown() then
		return
	end
	local cont, x, y = PlayerWorld()
	if cont and DockNear(cont, x, y, T.NEAR) then
		Boats.Watch(true)
	end
end
Boats.Nearby = Nearby

--------------------------------------------------------------------------------
-- The zeppelin masters' calls
--------------------------------------------------------------------------------

-- a call heard: "The zeppelin to <its next tower> has just arrived" -- the tower near you, the zeppelin whose next
-- tower it names (or the only one there); `cont, x, y`: the tests'
function Boats.Shout(text, cont, x, y)
	text = Text(text)
	if type(text) ~= "string" then
		return
	end
	local low = text:lower()
	if low:find("zeppelin", 1, true) then
		S.count.calls, S.call = S.count.calls + 1, text   -- (/mellomap boats: the call's own words)
	end
	if not (low:find("zeppelin", 1, true) and low:find("arriv", 1, true)) then
		return
	end
	if not cont then
		cont, x, y = PlayerWorld()
	end
	if not cont then
		return
	end
	local named, only, n = nil, nil, 0
	for _, e in ipairs(Index().list) do
		if e.kind == 2 then
			for i, d in ipairs(e.docks) do
				if d.cont == cont and sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) < T.SHOUT_NEAR then
					n = n + 1
					only = { e, i }
					local nx = e.docks[i % #e.docks + 1]
					local word = nx.row and type(nx.row[4]) == "string" and nx.row[4]:lower():match("^[^%s]+")
					if word and low:find(word, 1, true) then
						named = { e, i }
					end
				end
			end
		end
	end
	local hit = named or (n == 1 and only)
	if hit then
		Learn(hit[1], hit[2], "arrive", Now(), "shout")
	end
end

--------------------------------------------------------------------------------
-- Sharing: your party, raid and guild, and the channel
--------------------------------------------------------------------------------

local CODE = { ride = "r", shout = "s" }   -- (a time passed on: "o")
local FROM = { PARTY = "party", RAID = "party", INSTANCE_CHAT = "party", GUILD = "guild", CHANNEL = "channel" }

-- what a sent length rests on (Times' by)
local BY = { data = "d", measured = "m", shared = "s", crossings = "x", some = "p", guess = "g" }
local UNBY = { m = "measured", s = "shared" }

-- a time sent (2.1.99): "2,<loop>,<mark>,<its moment>,<learned>,<r|s|o>,<off by>,<length>,<its doubt>,<what it rests
-- on>,<crossings timed, a/b/->,<the session's number>"; a time with no moment (an earlier build's): mark "-", the
-- moment its loop zero. (2.1.98 sent "1,<loop>,<loop zero>,<length x10>,<learned>,<r|s|o>,<number>": the moment
-- only taken of those, their length resting on nothing said)
local function Encode(e, k)
	local tm = Times(e)
	local L = Loop(e.id)
	local legs = {}
	for j = 1, #e.docks do
		local v = L and type(L.legs) == "table" and Finite(L.legs[j])
		legs[j] = v and ("%.1f"):format(v) or "-"
	end
	local mark, t = k.mark, Finite(k.markAt)
	if type(mark) ~= "string" or not t then
		mark, t = "-", At(e, k)
	end
	return ("2,%d,%s,%.1f,%d,%s,%.1f,%.2f,%.2f,%s,%s,%s"):format(e.id, mark, t, floor((Finite(k.learned) or t) + 0.5),
		CODE[k.src] or "o", Finite(k.e) or T.E_EARLIER, tm.c, tm.ce, BY[tm.by] or "g", table.concat(legs, "/"), S.tag)
end
Boats.Encode = Encode

-- (2.1.116) the channel is the core's (Core/Channel.lua): Dungeon Call shares it
local Channel = MelloUI.Channel
local ChannelId, Group = Channel.Id, Channel.Group

local function SendTo(msg, kind, target)
	if Channel.Send(T.PREFIX, msg, kind, target) then
		S.count.sent = S.count.sent + 1
	end
end

-- a time you learned to everyone sharing (a loop at most every T.SEND_EVERY)
Send = function(e, k)
	local set = S.settings
	if not set then
		return
	end
	local now = Now()
	if (S.sent[e.id] or 0) > now - T.SEND_EVERY then
		return
	end
	S.sent[e.id] = now
	local msg = Encode(e, k)
	if set.boatsShare ~= false then
		local g = Group()
		if g then
			SendTo(msg, g)
		end
		if IsInGuild and IsInGuild() then
			SendTo(msg, "GUILD")
		end
	end
	local id = set.boatsChannel ~= false and ChannelId()
	if id then
		SendTo(msg, "CHANNEL", id)
	end
end

-- the times asked of an audience ("GROUP", "GUILD", "CHANNEL"; once in T.ASK_EVERY)
function Boats.Ask(audience)
	local set = S.settings
	if not (set and S.on) then
		return
	end
	local now = Now()
	if (S.asked[audience] or -T.ASK_EVERY) > now - T.ASK_EVERY then
		return
	end
	if audience == "CHANNEL" then
		local id = set.boatsChannel ~= false and ChannelId()
		if id then
			S.asked[audience] = now
			SendTo("Q," .. S.tag, "CHANNEL", id)
		end
	elseif set.boatsShare ~= false then
		local kind = audience == "GUILD" and (IsInGuild and IsInGuild() and "GUILD") or (audience == "GROUP" and Group())
		if kind then
			S.asked[audience] = now
			SendTo("Q," .. S.tag, kind)
		end
	end
end

-- asked: the good times you have (off by under T.FAINT), after a moment -- none another sent as good meanwhile
local function Answer(kind)
	if S.answering then
		return
	end
	local now = Now()
	local index = Index()
	for id, k in pairs(S.db or {}) do
		local e = index.byId[id]
		if e and type(k) == "table" and Finite(k.learned) then
			local err = Err(e, k, now)
			if err < T.FAINT then
				S.waiting[id] = err
			end
		end
	end
	if not next(S.waiting) then
		return
	end
	S.answering = true
	C_Timer.After(T.REPLY[1] + random() * (T.REPLY[2] - T.REPLY[1]), function()
		S.answering = false
		local target = kind == "CHANNEL" and ChannelId() or nil
		if kind ~= "CHANNEL" or target then
			for id in pairs(S.waiting) do
				local e, k = index.byId[id], S.db and S.db[id]
				if e and type(k) == "table" then
					SendTo(Encode(e, k), kind, target)
				end
			end
		end
		wipe(S.waiting)
	end)
end

-- another's lengths: a measured length surer than yours taken ("shared"; far off a good one of yours only when a
-- second sender agrees), their crossings where you timed none
local function Lengths(e, c, ce, by, legs, who)
	local L
	if UNBY[by] and c and ce and ce > 0 and abs(c - e.loop.cycle) <= e.loop.cycle * T.CYCLE_OFF then
		local tm = Times(e)
		ce = max(T.CE_MIN, ce + T.CE_MIN)   -- (a little less sure for being passed on)
		if ce < tm.ce * 0.8 then
			L = Loop(e.id, true)
			local strong = tm.by == "data" or tm.by == "measured" or tm.by == "shared"
			local p = L.spend
			if strong and Apart(c, ce, tm.c, tm.ce) then
				if type(p) == "table" and p.who ~= who and Finite(p.c) and Finite(p.ce) and not Apart(p.c, p.ce, c, ce) then
					L.c, L.ce = Join(p.c, p.ce, c, ce)
					L.by, L.spend = "shared", nil
					Bump()
				else
					L.spend = { c = c, ce = ce, who = who }
				end
			else
				L.c, L.ce, L.by, L.spend = c, ce, "shared", nil
				Bump()
			end
		end
	end
	if type(legs) == "string" then
		local j = 0
		for part in (legs .. "/"):gmatch("([^/]*)/") do
			j = j + 1
			local v = tonumber(part)
			if v and j <= #e.docks then
				L = Loop(e.id, true)
				if not Finite(L.legs[j]) then
					Cross(e, j, v)
				end
			end
		end
	end
end

-- a message of another MelloUI player (`now`: the tests')
function Boats.Receive(prefix, msg, kind, sender, now)
	if prefix ~= T.PREFIX or Secret(msg) or Secret(sender) or Secret(kind) then
		return
	end
	local set = S.settings
	local from = FROM[kind]
	if not (set and S.db and from and type(msg) == "string" and type(sender) == "string") then
		return
	end
	if (from == "channel" and set.boatsChannel == false) or (from ~= "channel" and set.boatsShare == false) then
		return
	end
	local tag = msg:match(",(%d+)$")
	if tag and tag == S.tag then
		S.count.mine = S.count.mine + 1   -- (your own, handed back)
		return
	end
	local who = Ambiguate and Ambiguate(sender, "short") or sender
	local me = UnitName and UnitName("player")
	if who == me then
		return
	end
	S.count.got = S.count.got + 1
	S.from = sender
	now = now or Now()
	local r = S.senders[sender]
	if not r or r.at < now - 60 then
		r = { at = now, n = 0 }
		S.senders[sender] = r
	end
	r.n = r.n + 1
	if r.n > T.PER_SENDER then
		return
	end
	if msg == "Q" or msg:match("^Q,%d+$") then
		return Answer(kind)
	end
	local f = {}
	for part in (msg .. ","):gmatch("([^,]*),") do
		f[#f + 1] = part
	end
	local id, learned = tonumber(f[2]), tonumber(f[5])
	local e = id and Index().byId[id]
	if not (e and learned) or learned > now + T.SKEW or learned < now - T.FORGET then
		return
	end
	local k, i, sight
	if f[1] == "2" then
		-- (2.1.99: the moment seen, how good, the lengths and what they rest on)
		local t, err = tonumber(f[4]), tonumber(f[7])
		if not (t and err and err >= 0 and err < 600) then
			return
		end
		err = err + T.E_PASSED
		Lengths(e, tonumber(f[8]), tonumber(f[9]), f[10], f[11], who)
		i, sight = f[3]:match("^(%d+)(%a+)$")
		i = tonumber(i)
		if i and e.docks[i] and (sight == "arrive" or sight == "depart") then
			k = { learned = learned, src = from, who = who, e = err, mark = i .. sight, markAt = t }
		else
			k = { at = t, learned = learned, src = from, who = who, e = err }
		end
	elseif f[1] == "1" then
		-- (2.1.98's: the loop zero only; the length it sent rests on nothing it says)
		local at = tonumber(f[3])
		if not at then
			return
		end
		k = { at = at, learned = learned, src = from, who = who, e = T.E_EARLIER }
	else
		return
	end
	k.at = At(e, k)
	local err = Err(e, k, now)
	if S.waiting[id] and err <= S.waiting[id] + 0.5 then
		S.waiting[id] = nil   -- (another answered with one as good: ours stays unsent)
	end
	local _, doubted = Take(e, k, now, false)
	if k.mark and not doubted then
		Measure(e, k.mark, k.markAt, k.e)   -- (a moment another saw, measuring the length too; a doubted one not)
	end
end

-- the channel wanted, or no longer (the core joins it, keeps its notices out of the chat, and leaves it when no
-- feature wants it); joined: the channel asked after a moment
local function AskChannel()
	C_Timer.After(T.ASK_AFTER, function()
		Boats.Ask("CHANNEL")
	end)
end

function Boats.Channel(on)
	Channel.Want("Boats", on and true or false, AskChannel)
end

--------------------------------------------------------------------------------
-- The start: the events, the prefix, the channel a while after
--------------------------------------------------------------------------------

local EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
	"PLAYER_STOPPED_MOVING", "CHAT_MSG_MONSTER_YELL", "GROUP_JOINED" }

-- (2.1.116) the messages come through the core's channel (every way they came: the channel, the party, the guild)
local function Heard(prefix, msg, kind, sender)
	Boats.Receive(prefix, msg, kind, sender)
end

local function OnEvent(_, event, a1)
	if event == "CHAT_MSG_MONSTER_YELL" then
		Boats.Shout(a1)
	elseif event == "GROUP_JOINED" then
		Boats.Ask("GROUP")
	else
		Nearby()
	end
end

-- an earlier build's times (2.1.98): their crossings into the lengths kept for good, how good each was said, the
-- length they held dropped (it rested on nothing said: one player's guess passed on as if measured)
local function Migrate()
	for id, k in pairs(S.db) do
		if type(k) == "table" and k.e == nil then
			local own = k.src == "ride" or k.src == "shout"
			k.e = (k.src == "shout" and T.E_SHOUT) or (own and T.E_RIDE) or T.E_EARLIER
			if type(k.legs) == "table" then
				local L = Loop(id, true)
				for j, v in pairs(k.legs) do
					if Finite(v) and not Finite(L.legs[j]) then
						L.legs[j], L.ln[j] = v, 1
					end
				end
			end
			if own and type(k.mark) == "string" and Finite(k.markAt) then
				local L = Loop(id, true)
				L.marks[k.mark] = L.marks[k.mark] or { t = k.markAt, e = k.e }
			else
				k.mark, k.markAt = nil, nil
			end
			k.legs, k.cycle, k.by = nil, nil, nil
		end
	end
	Bump()
end

--------------------------------------------------------------------------------
-- OneForAll's timetable (2.1.119; the user, 2026-12-08: "Additional data for syncing boat/zepplin times depending on
-- how it gets this?"). OneForAll times every boat, zeppelin and the tram with no ride and no sharing: each follows
-- the server's millisecond counter -- Unix time in 32 bits, wrapping every 49.7 days -- so its place in its loop is
-- the time since the last wrap modulo the loop's length (its Data/TransportTimes.lua, from Azeroth Tripview: per route
-- the loop's seconds, q how far off it may be, each dock's arrival and leaving in seconds into the loop; `at` names
-- each route's dock by its landmark's map and destination). Read here while OneForAll is loaded and used with MelloUI
-- (Core/OneForAll.lua): each of its docks placed in the world by its landmark (Data/MapLandmarks.lua) and matched to a
-- loop's dock near it whose length agrees with its route's (T.OFA_SAME: two that do not -- a loop of ours or of its
-- data off -- are left alone, /mellomap boats lists them); that dock's last arrival taken as a time of OneForAll's
-- (src "oneforall", off by its q), the better one kept as every other time. Never a length measured from it (its
-- loop's length is not a sighting). At the start, then as the map lays the boats, T.OFA_EVERY seconds apart
--------------------------------------------------------------------------------

T.OFA_WRAP = 4294967.296   -- seconds: the server's 32-bit millisecond counter wraps
T.OFA_SAME = 1             -- seconds a route's loop may differ from ours and still be the same
T.OFA_NEAR = 300           -- yards from its landmark to our dock
T.OFA_EVERY = 600
S.ofa = { took = 0, apart = {}, at = nil }

-- a landmark's place in the world's yards (the paths' own, as PlayerWorld's)
local function WorldOf(mapID, x, y)
	local CM, V = C_Map, rawget(_G, "CreateVector2D")
	if not (CM and CM.GetWorldPosFromMapPos and V) then
		return nil
	end
	local ok, cont, wp = pcall(CM.GetWorldPosFromMapPos, mapID, V(x / 100, y / 100))
	if not (ok and type(wp) == "table" and wp.GetXY) then
		return nil
	end
	local okX, wx, wy = pcall(wp.GetXY, wp)
	cont, wx, wy = Finite(cont), okX and Finite(wx) or nil, okX and Finite(wy) or nil
	if cont and wx and wy then
		return cont, wx, wy
	end
	return nil
end

-- its landmarks by "<map>:<destination>": { map, x, y } (a ship's and an airship's row names its sides first)
local function Landmarks(F)
	local data = rawget(F, "MAP_LANDMARKS")
	local out = {}
	if type(data) ~= "table" then
		return out
	end
	for kind, first in pairs({ zeppelin = 4, tram = 4, ship = 5, air = 5 }) do
		for _, r in ipairs(type(data[kind]) == "table" and data[kind] or EMPTY) do
			local map, x, y = type(r) == "table" and Finite(r[1]), Finite(r and r[2]), Finite(r and r[3])
			if map and x and y then
				for j = first, #r do
					if type(r[j]) == "string" then
						out[map .. ":" .. r[j]] = { map, x, y }
					end
				end
			end
		end
	end
	return out
end

function Boats.FromOneForAll(now)
	local OFA = rawget(MelloUI, "OneForAll")
	local F = OFA and OFA.Addon()
	local tt = F and rawget(F, "TRANSPORT_TIMES")
	if not (S.db and type(tt) == "table" and type(tt.routes) == "table" and type(tt.at) == "table") then
		return 0
	end
	now = now or Now()
	local since = now - floor((now - 1) / T.OFA_WRAP) * T.OFA_WRAP
	local marks = Landmarks(F)
	local took = 0
	wipe(S.ofa.apart)
	for where, list in pairs(tt.at) do
		local lm = type(list) == "table" and marks[where]
		local cont, wx, wy
		if lm then
			cont, wx, wy = WorldOf(lm[1], lm[2], lm[3])
		end
		for _, h in ipairs(cont and list or EMPTY) do
			local r = type(h) == "table" and tt.routes[h[1]]
			local d = type(r) == "table" and r[h[2]]
			local period, q = type(r) == "table" and Finite(r.period), type(r) == "table" and Finite(r.q)
			local arrive = type(d) == "table" and Finite(d[1])
			if period and period > 0 and q and arrive then
				-- the nearest dock of a loop as long as its route
				local best, bi, bd
				for _, e in ipairs(Index().list) do
					for i, dock in ipairs(e.docks) do
						if dock.cont == cont then
							local dd = sqrt((dock.x - wx) ^ 2 + (dock.y - wy) ^ 2)
							if dd < T.OFA_NEAR and (not bd or dd < bd) then
								best, bi, bd = e, i, dd
							end
						end
					end
				end
				if best then
					local c = Times(best).c
					if abs(c - period) <= T.OFA_SAME then
						local when = now - (since - arrive) % period
						local k = { learned = now, src = "oneforall", e = q, mark = bi .. "arrive", markAt = when }
						k.at = At(best, k)
						if Take(best, k, now, false) then
							took = took + 1
						end
					else
						S.ofa.apart[best.id] = { route = h[1], ours = c, theirs = period }
					end
				end
			end
		end
	end
	S.ofa.took, S.ofa.at = took, now
	return took
end

function Boats.Start(settings)
	if type(settings) ~= "table" then
		return
	end
	S.settings = settings
	if type(settings.boatTimes) ~= "table" then
		settings.boatTimes = {}
	end
	if type(settings.boatLoops) ~= "table" then
		settings.boatLoops = {}
	end
	S.db, S.loops = settings.boatTimes, settings.boatLoops
	Bump()
	Migrate()
	S.on = true
	local f = S.events
	if not f then
		f = CreateFrame("Frame")
		f:SetScript("OnEvent", OnEvent)
		S.events = f
	end
	for _, event in ipairs(EVENTS) do
		f:RegisterEvent(event)
	end
	Channel.Listen(T.PREFIX, Heard)
	C_Timer.After(T.LOOK_AFTER, function()
		if S.on then
			Nearby()   -- (the login's own events came before this start)
		end
	end)
	if not S.ofaPlanned then
		S.ofaPlanned = true   -- (2.1.119: OneForAll's timetable, once the login's loading is done; then as the map lays the boats)
		C_Timer.After(T.LOOK_AFTER, function()
			S.ofaPlanned = false
			if S.on then
				Boats.FromOneForAll()
			end
		end)
	end
	if not S.joinPlanned then
		S.joinPlanned = true
		C_Timer.After(T.JOIN_AFTER, function()
			S.joinPlanned = false
			if S.on and S.settings then
				if S.settings.boatsChannel ~= false then
					Boats.Channel(true)
				end
				Boats.Ask("GUILD")
				Boats.Ask("GROUP")
			end
		end)
	end
end

function Boats.Stop()
	S.on = false
	if S.events then
		S.events:UnregisterAllEvents()
	end
	Channel.Listen(T.PREFIX, nil)
	Boats.Watch(false)
	Boats.Channel(false)
end

--------------------------------------------------------------------------------
-- The map: the boats on their trails, the times at the docks, the tooltips
--------------------------------------------------------------------------------

local function Mine(e)
	local side = e.side
	if side == 0 or side == nil then
		return true
	end
	local f = UnitFactionGroup and Text((UnitFactionGroup("player")))
	return (side == 1 and f == "Alliance") or (side == 2 and f == "Horde")
end

local function Ago(age)
	if age < 60 then
		return W.Tr(TEXT.moment)
	elseif age < 3600 then
		return W.Tr(TEXT.minutes):format(floor(age / 60))
	end
	return W.Tr(TEXT.hours):format(floor(age / 3600))
end

-- where a time came from, said in a line; off by more than T.FAINT: by how much
function Boats.SourceLine(k, age, err)
	local line
	if k.src == "ride" then
		line = W.Tr(TEXT.ride):format(Ago(age))
	elseif k.src == "shout" then
		line = W.Tr(TEXT.shout):format(Ago(age))
	elseif k.src == "oneforall" then
		line = W.Tr(TEXT.oneForAll)   -- (2.1.119)
	else
		line = W.Tr(TEXT.other):format(k.who or "?", Ago(age))
	end
	if err and err > T.FAINT then
		line = line .. " " .. W.Tr(TEXT.off):format(Clock(err))
	end
	return line
end

local function LayerOn()
	local layer = S.pins and S.pins.layers.boats
	return layer and layer.on and true or false
end

-- (MapLayers' dock tooltip) a data row's estimate: its line, and the source's
function Boats.DockLine(row)
	local hit = LayerOn() and Index().byRow[row]
	if not hit then
		return nil
	end
	local e, i = hit[1], hit[2]
	local k, age, err = Entry(e)
	if not k then
		return nil
	end
	local wait, leaves = NextIn(e, k, i, Now())
	local line = wait == 0 and W.Tr(TEXT.inDock):format(Clock(leaves)) or W.Tr(TEXT.nextIn):format(Clock(wait))
	return line, Boats.SourceLine(k, age, err)
end

-- a boat's own tooltip
local function BoatTip(pin)
	local e = Index().byId[pin.key]
	local k, age, err
	if e then
		k, age, err = Entry(e)
	end
	if not k then
		return nil
	end
	local where = Boats.Where(e, k, Now())
	local dock = e.docks[where.leg or where.dock]
	local row = dock and dock.row
	if not row then
		return nil
	end
	local title = W.Tr(TEXT.estimate):format(W.Tr(row[3]))
	local first = where.leg and W.Tr(TEXT.arrives):format(W.Tr(e.docks[where.leg % #e.docks + 1].row
		and e.docks[where.leg % #e.docks + 1].row[4] or "?"), Clock(where.arrives))
		or W.Tr(TEXT.inDock):format(Clock(where.leaves))
	return title, first .. "\n" .. Boats.SourceLine(k, age, err)
end

-- a boat's mark: its kind's (the docks' own, MapLayers' TransportSpec) see-through, with a clock; a time that may be
-- off by more than T.FAINT fainter
local function Spec(e, old)
	local key = (e.kind or 1) .. (old and "o" or "")
	local spec = S.specs[key]
	if not spec then
		local dock = ns.Layers.TransportSpec and ns.Layers.TransportSpec(e.kind or 1)
		spec = {}
		for k, v in pairs(dock or {}) do
			spec[k] = v
		end
		spec.icon = spec.icon or (T.ICONS .. (T.MARK[e.kind or 1] or T.MARK[1]))
		spec.alpha = old and T.ALPHA_OLD or T.ALPHA
		spec.tip, spec.enter, spec.leave, spec.click = BoatTip, nil, nil, nil
		spec.corner = T.CORNER
		spec.sub = (spec.sub or 1) + 1
		S.specs[key] = spec
	end
	return spec
end

-- a place p of the way along a trail's points (by their lengths, kept a trail)
local lengths = setmetatable({}, { __mode = "k" })
local function Along(pts, p)
	local cum = lengths[pts]
	if not cum then
		cum = { 0 }
		local total = 0
		for i = 3, #pts - 1, 2 do
			total = total + sqrt((pts[i] - pts[i - 2]) ^ 2 + (pts[i + 1] - pts[i - 1]) ^ 2)
			cum[#cum + 1] = total
		end
		lengths[pts] = cum
	end
	local want = max(0, min(1, p)) * cum[#cum]
	for j = 2, #cum do
		if cum[j] >= want then
			local seg = cum[j] - cum[j - 1]
			local f = seg > 0 and (want - cum[j - 1]) / seg or 0
			local i = 2 * j - 3
			return pts[i] + (pts[i + 2] - pts[i]) * f, pts[i + 1] + (pts[i + 3] - pts[i + 1]) * f
		end
	end
	return pts[#pts - 1], pts[#pts]
end
Boats.Along = Along

-- a leg's place on the canvas, p of the way (its trail: MapTrails' own, from the two docks' data points)
local function OnCanvas(e, leg, p)
	local row = e.docks[leg] and e.docks[leg].row
	local Trails, Layers = ns.Trails, ns.Layers
	if not (row and Trails and Trails.Between and Layers and Layers.WorldPoint) then
		return nil
	end
	e.ends = e.ends or {}
	local ends = e.ends[leg]
	if not ends then
		local ax, ay = Layers.WorldPoint(row[5], row[6], row[7])
		local bx, by = Layers.WorldPoint(row[11], row[12], row[13])
		ends = ax and bx and { ax, ay, bx, by } or false
		e.ends[leg] = ends
	end
	if not ends then
		return nil
	end
	local pts, back = Trails.Between(ends[1], ends[2], ends[3], ends[4])
	if not pts then
		return nil
	end
	return Along(pts, back and 1 - p or p)
end

-- the docks' times: the soonest of a dock's ways (the one in the dock first)
local function Notes(now)
	local pins = S.pins
	local docks = pins and pins.layers.transports
	if not docks then
		return
	end
	local on = LayerOn()
	local index = Index()
	for _, pin in pairs(docks.pins) do
		local text, hot
		local d = on and type(pin.data) == "table" and pin.data.rows
		if d then
			local best
			for _, row in ipairs(d) do
				local hit = index.byRow[row]
				local k = hit and Mine(hit[1]) and Entry(hit[1])
				if k then
					local wait, leaves = NextIn(hit[1], k, hit[2], now)
					if wait == 0 then
						text, hot, best = W.Tr(TEXT.leaves):format(Clock(leaves)), true, -1
					elseif not best or (best >= 0 and wait < best) then
						text, best = W.Tr(TEXT.comes):format(Clock(wait)), wait
					end
				end
			end
		end
		pins:Note(pin, text, hot)
	end
end

-- the boats and the times laid (the map's beat; `now`: the tests')
function Boats.Lay(now)
	local pins = S.pins
	if not pins then
		return
	end
	now = now or Now()
	if S.ofa.at and now - S.ofa.at >= T.OFA_EVERY then
		Boats.FromOneForAll(now)   -- (2.1.119: OneForAll's timetable again)
	end
	local on = LayerOn()
	local layer = pins.layers.boats
	local changed = false
	for _, e in ipairs(Index().list) do
		local k, err
		if on and Mine(e) then
			k, err = Held(e)
		end
		local x, y
		if k then
			local where = Boats.Where(e, k, now)
			if where.leg then
				x, y = OnCanvas(e, where.leg, where.p)
			end
		end
		if x then
			pins:Set("boats", e.id, x, y, Spec(e, err > T.FAINT))
			changed = true
		elseif layer and layer.pins[e.id] then
			pins:Remove("boats", e.id)
			changed = true
		end
	end
	if changed then
		pins:Lay()
	end
	Notes(now)
end

local function Beat(f, elapsed)
	f.wait = (f.wait or 0) - elapsed
	if f.wait > 0 then
		return
	end
	local c = S.canvas
	f.wait = c and c.z and c.z >= T.FAST_FROM and T.MOVE_FAST or T.MOVE_SLOW
	Boats.Lay()
end

function Boats.Init(canvas, pins)
	S.canvas, S.pins = canvas, pins
	pins:Layer("boats", ns.Layers.T.ORDER.boats)
	local f = CreateFrame("Frame", nil, canvas.frame)   -- (its beat only while the map shows)
	f:SetScript("OnUpdate", Beat)
	S.beat = f
end

-- a time learned or taken: the map and the minimap at once
function Boats.Changed()
	if S.beat then
		S.beat.wait = 0
	end
end

--------------------------------------------------------------------------------
-- /mellomap boats: what the learning sees -- your place and speed, the watch and the ride, the calls and the
-- messages, each loop's time. A dump only (the in-game test of the rides): its tables made on the command
--------------------------------------------------------------------------------

local function Yd(v)
	return v and ("%.1f"):format(v) or "-"
end

function Boats.Dump(now)
	now = now or Now()
	local out = {}
	local function Add(...)
		out[#out + 1] = string.format(...)
	end
	local index = Index()
	local function Name(e, i)
		local d = e and e.docks[i]
		return d and d.row and Text(W.Tr(d.row[4])) or ("dock " .. tostring(i))
	end
	Add("Learning %s, map layer %s, %d loops (%d matched to the map's docks)", S.on and "on" or "off",
		not S.pins and "not made yet (the map not opened)" or LayerOn() and "on" or "off", #index.list, (function()
			local n = 0
			for _ in pairs(index.byRow) do
				n = n + 1
			end
			return n
		end)())
	local cont, x, y = PlayerWorld()
	if cont then
		local e, i = DockNear(cont, x, y, 100000)
		local d = e and e.docks[i]
		Add("You: continent %d at %.1f, %.1f, speed %s; nearest dock %s (loop %s) %s yd away", cont, x, y,
			Yd(Speed()), e and Name(e, i) or "-", e and tostring(e.id) or "-",
			d and Yd(sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2)) or "-")
	else
		Add("You: no place in the world right now (GetPlayerMapPosition gave none)")
	end
	local watching = S.watch and S.watch:IsShown()
	Add("Watch: %s (started %d times)", watching and "on" or "off", S.count.watch)
	local last = S.last
	if last then
		Add("Last look: moving %s yd/s, speed %s, carried %s", Yd(last.rate), Yd(last.speed),
			last.carried and "yes" or "no")
	end
	local ride = S.ride
	if ride then
		Add("Ride: from %s (loop %s), %s, %d looks, still %d, %s", ride.e and Name(ride.e, ride.from) or "a place off the docks",
			ride.e and tostring(ride.e.id) or "-", ride.sure and "sure" or "not sure yet", ride.looks, ride.still,
			ride.far and "gone far" or "near where it left")
	end
	if S.count.blank > 0 then
		Add("Looks with no place while riding: %d", S.count.blank)
	end
	local said = { left = "left", arrived = "came into", back = "back where it left, too soon:", off = "stopped off the docks; nearest" }
	for j = math.max(1, S.traceN - T.TRACE + 1), S.traceN do
		local t = S.trace[(j - 1) % T.TRACE + 1]
		Add("  %s ago: %s %s (loop %s)%s", Clock(now - t.at), said[t.what] or t.what, t.e and Name(t.e, t.i) or "-",
			t.e and tostring(t.e.id) or "-", t.v and (" " .. Yd(t.v) .. (t.what == "left" and " yd/s" or " yd")) or "")
	end
	Add("Zeppelin calls heard: %d%s", S.count.calls, S.call and (", the last: " .. S.call) or "")
	Add("Messages: %d sent (%d of them handed back to you), %d got%s; channel %s", S.count.sent, S.count.mine,
		S.count.got, S.from and (", the last from " .. S.from) or "",
		ChannelId() and ("joined (" .. ChannelId() .. ")") or "not joined")
	-- (2.1.119) OneForAll's timetable: how many it placed, and the loops whose length differs from its route's
	if S.ofa.at then
		Add("OneForAll's timetable: %d times taken, %s ago", S.ofa.took, Clock(now - S.ofa.at))
		for id, a in pairs(S.ofa.apart) do
			Add("  loop %s left alone: ours %.3f s, its %s %.3f s", tostring(id), a.ours, tostring(a.route), a.theirs)
		end
	end
	local by = { measured = "measured", shared = "measured by another", data = "the data's",
		crossings = "its crossings timed", some = "some crossings timed", guess = "a guess from the yards" }
	for _, e in ipairs(index.list) do
		local k, age, err = Entry(e)
		local title = Name(e, 1) .. " - " .. Name(e, 2)
		local tm, L = Times(e), Loop(e.id)
		local timed = {}
		for j = 1, #e.docks do
			local v = L and type(L.legs) == "table" and Finite(L.legs[j])
			if v then
				timed[#timed + 1] = ("%s to %s %ss (%d)"):format(Name(e, j), Name(e, j % #e.docks + 1), Yd(v),
					type(L.ln) == "table" and Finite(L.ln[j]) or 1)
			end
		end
		local pend = L and type(L.pend) == "table" and Finite(L.pend.c)
		local loop = ("loop %ss give or take %ss (%s; data %ss)%s%s"):format(Yd(tm.c), ("%.2f"):format(tm.ce),
			by[tm.by] or tm.by, Yd(e.loop.cycle), #timed > 0 and ("; timed: " .. table.concat(timed, ", ")) or "",
			pend and ("; a length far off waits for a second: " .. Yd(pend)) or "")
		if k then
			local where = Boats.Where(e, k, now)
			local at = where.leg and ("sailing to %s, %d%%, in %s"):format(Name(e, where.leg % #e.docks + 1),
				floor(where.p * 100 + 0.5), Clock(where.arrives))
				or ("in %s, leaves in %s"):format(Name(e, where.dock), Clock(where.leaves))
			Add("  %d %s: %s; from %s%s %s ago, off by up to %ss; %s", e.id, title, at, k.src or "?",
				k.who and (" " .. k.who) or "", Clock(age), Yd(err), loop)
		else
			Add("  %d %s: not known yet; %s", e.id, title, loop)
		end
	end
	return table.concat(out, "\n")
end

--------------------------------------------------------------------------------
-- The minimap: the boats round you, as the map lays them (the minimap wears what the map wears)
--------------------------------------------------------------------------------

-- a world place on Route's minimap yards: the continent's map place is linear in the world's yards (worked out once a
-- continent from three places)
local affine = {}
local function RouteYards(cont, x, y)
	local a = affine[cont]
	if a == nil then
		a = false
		local CM = C_Map
		if CM and CM.GetMapPosFromWorldPos and CreateVector2D then
			local p = {}
			for i, v in ipairs({ { 0, 0 }, { 1000, 0 }, { 0, 1000 } }) do
				local ok, mapID, pos = pcall(CM.GetMapPosFromWorldPos, cont, CreateVector2D(v[1], v[2]))
				local px, py
				if ok and type(pos) == "table" and pos.GetXY then
					px, py = pos:GetXY()
				end
				p[i] = Finite(mapID) and Finite(px) and Finite(py) and { mapID, px, py } or nil
			end
			if p[1] and p[2] and p[3] and p[1][1] == p[2][1] and p[1][1] == p[3][1] then
				a = { map = p[1][1], x0 = p[1][2], y0 = p[1][3], xx = (p[2][2] - p[1][2]) / 1000,
					yx = (p[2][3] - p[1][3]) / 1000, xy = (p[3][2] - p[1][2]) / 1000, yy = (p[3][3] - p[1][3]) / 1000 }
			end
		end
		affine[cont] = a
	end
	local R = MelloUI.Route
	if not (a and R and R.ToYards) then
		return nil
	end
	local mx, my = a.x0 + a.xx * x + a.xy * y, a.y0 + a.yx * x + a.yy * y
	local ok, c, yx, yy = pcall(R.ToYards, a.map, mx, my)
	if ok then
		return c, yx, yy
	end
	return nil
end

-- a leg's world place, p of the way: along its course while the course reaches the next dock, else straight
local function OnWorld(e, leg, p)
	local a = e.docks[leg]
	local b = e.docks[leg % #e.docks + 1]
	if not (a and b) or a.cont ~= b.cont then
		return nil
	end
	local course = a.row and a.row[15]
	if type(course) == "table" and #course >= 4 and abs(course[#course - 1] - b.x) < T.DOCK
		and abs(course[#course] - b.y) < T.DOCK then
		local x, y = Along(course, p)
		return a.cont, x, y
	end
	return a.cont, a.x + (b.x - a.x) * p, a.y + (b.y - a.y) * p
end

local function MiniEnter(f)
	local title, body = BoatTip({ key = f.id })
	if title then
		W.ShowTooltip(f, title, body, nil, "ANCHOR_CURSOR")
	end
end

local function MiniLeave()
	GameTooltip:Hide()
end

local function MiniMark(i, frame)
	local f = S.mini.marks[i]
	if not f then
		f = CreateFrame("Frame", nil, frame)
		f:SetFrameLevel(frame:GetFrameLevel() + 1)
		f.icon = f:CreateTexture(nil, "ARTWORK")
		f.icon:SetAllPoints(f)
		if f.SetMouseClickEnabled then
			f:EnableMouse(true)
			f:SetMouseClickEnabled(false)
			f:SetScript("OnEnter", MiniEnter)
			f:SetScript("OnLeave", MiniLeave)
			f:SetScript("OnHide", MiniLeave)
		end
		S.mini.marks[i] = f
	end
	return f
end

-- Route's minimap layer's tick (cont nil: hidden)
function Boats.MiniDraw(cont, round, R, RX, RY)
	local Route = MelloUI.Route
	local frame = Route and Route.MinimapFrame()
	local n = 0
	if cont and frame and LayerOn() ~= false then
		local now = Now()
		local Offset, m = Route.MinimapOffset, T.MINI_SIZE / 2
		for _, e in ipairs(Index().list) do
			local k, err
			if Mine(e) then
				k, err = Held(e)
			end
			local where = k and Boats.Where(e, k, now)
			if where and where.leg then
				local wc, wx, wy = OnWorld(e, where.leg, where.p)
				local c, yx, yy
				if wc then
					c, yx, yy = RouteYards(wc, wx, wy)
				end
				if c == cont then
					local gx, gy = Offset(yx, yy)
					local inside
					if round then
						inside = gx * gx + gy * gy <= (R - m) * (R - m)
					else
						inside = abs(gx) <= RX - m and abs(gy) <= RY - m
					end
					if inside then
						n = n + 1
						local f = MiniMark(n, frame)
						if f.kind ~= e.kind then
							f.kind = e.kind
							W.Icon(f.icon, T.MARK[e.kind or 1] or T.MARK[1])
						end
						f.id = e.id
						f.icon:SetAlpha(err > T.FAINT and T.ALPHA_OLD or T.ALPHA)
						Route.MarkPlace(f, T.MINI_SIZE, frame, "CENTER", gx, gy)
					end
				end
			end
		end
	end
	for i = n + 1, S.mini.n do
		S.mini.marks[i]:Hide()
	end
	S.mini.n = n
end

-- (Map.lua: its OnEnable and OnDisable, the switch) the minimap's boats wanted or not
function Boats.Mini(on)
	local R = MelloUI.Route
	if type(R) == "table" and type(R.WantMinimap) == "function" and type(R.ToYards) == "function" then
		R.WantMinimap(T.OWNER, on and Boats.MiniDraw or nil)
	end
end

return Boats
