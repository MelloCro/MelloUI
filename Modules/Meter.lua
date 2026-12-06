--------------------------------------------------------------------------------
-- MelloUI - Damage Meter (0.17.0)
--
-- MelloUI's damage meter IN PLACE OF the game's (the user, 2026-10-01: "make
-- sure it knows that this is a replacement of the default damage meters, and
-- not have the original shown when using these custom ones"; the plan and
-- every decision: docs/plans/meter-and-gains.md, the sketches in
-- MelloUI-BuildData/output/meter_sketch). The module's switch is the master
-- switch, "Use MelloUI's Damage Meter (replaces the game's)", on:
--   * the game's meter is switched off by its own switch while it is on --
--     the CVar damageMeterEnabled (Settings > Advanced, "Enable Damage
--     Meter"), 0 out of combat, the user's value noted first and put back
--     when the module goes off. The game's data (C_DamageMeter) keeps
--     recording with it off (the user's check, 2026-10-01). The game's meter
--     windows never show then (DamageMeterMixin:ShouldBeShown), except while
--     Edit Mode edits them
--   * the values by the frames: three numbers per player -- the sword this
--     fight's damage per second (gold), the hourglass this run's (the text
--     colour), the cross healing per second (green); a zero a dim dash.
--     Stacked in a tab on a frame's plate end: the party's (Party Values;
--     1.2.4, fr-10: the user's pick A) on each party frame, your own party
--     frame's too (Group Frames' Show Yourself In Your Party) -- no room
--     between the frames needed, so the game's Show Party Pets is the
--     player's own (a value held for the old rows given back once); yours
--     (Your Values; fr-11, the user: "Fixed to the frame") on your player
--     frame, moved, scaled and faded with it. Its old row's own mover
--     ("metervalues") is gone: a place stored for it is no longer read
--   * the race bar in a fight (Modules/MeterBar.lua), the summary in the
--     widget column after it, and the Fight History window with its chat
--     button (Modules/MeterHistory.lua)
-- The data: the game's own (C_DamageMeter; pets are merged into their owner
-- by the game, a pet's attacks are its owner's spells "Claw (Wolf)": never a
-- pet row, never counted twice; never ResetAllCombatSessions):
--   live      the Current session's damage and healing, read at most 4 times
--             a second while its updates come (a timer, no OnUpdate). In a
--             fight its amounts, names and GUIDs are SECRET: they only ever go
--             to FontString:SetText (Meter.Format: the game's own
--             abbreviation, one decimal) and StatusBar:SetMinMaxValues /
--             SetValue; the list's ORDER gives the ranks, isLocalPlayer and
--             classFilename are never secret. Your line is live by
--             isLocalPlayer; a party member's by their class while it is the
--             only one of it in the group, else a dash until the fight ends
--   the fight its record when it ends (PLAYER_REGEN_ENABLED, then the next
--             session update or RECORD_WAIT; all plain by then): its name
--             (the game's session name, else the first foe), time, length,
--             zone, run, won or lost, every source's name, class, damage,
--             DPS, healing and HPS, and your top 8 spells. A session already
--             recorded or with nothing done is not recorded again
--   the run   MelloUI's own, from its records: a new one at a dungeon or raid
--             entered alive (a ghost's corpse run keeps it), a change of the
--             group, or the first fight in another place; out in the world,
--             one since login. Run DPS = the run's damage / the run's fight
--             time. In a fight the hourglass shows it as of the last fight
-- Kept per character (MelloUIFights, SavedVariablesPerCharacter): the last
-- Fights Kept fights of THIS login, over a /reload, dropped at the next login
-- (isInitialLogin, and the login's own stamp for a module switched on later).
-- Nothing is made at login: one event frame with OnEnable; the tabs with
-- the first placement after login (your frame) or in a group (the party's);
-- the race bar with the first fight; the History with its first open.
--
-- The shared table ns.Meter (MeterBar.lua and MeterHistory.lua):
--   Meter.M, Meter.TEXT, Meter.Store(), Meter.Fights() (oldest first),
--   Meter.Run(id), Meter.RunStats(id), Meter.Format(v) (plain or secret),
--   Meter.Plain(v), Meter.Big(v), Meter.Clock(seconds), Meter.Ordinal(n),
--   Meter.ClassIcon(classFile), Meter.KeyOf(source), Meter.Session(kind),
--   Meter.KIND, Meter.Last() -> the last record, Meter.Clear(),
--   Meter.Sources(kind) -> the Current session's sources (in a fight: secret
--   amounts), Meter.InFight()
-- /mello meter test: a made-up fight recorded (the summary, the History).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Meter")
local C_Timer = Perf.C_Timer
local Safe = MelloUI.Safe
local Secret, Num, Text, Finite = Safe.IsSecret, Safe.Number, Safe.Text, Safe.Finite
local W = MelloUI.Widgets
-- (0.17.1, docs/plans/game-look.md) the look of MelloUI's own parts: the
-- palette's (one look since onelook stage E)
local Look = MelloUI.Look
local pcall, type, pairs, ipairs, tostring = pcall, type, pairs, ipairs, tostring
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local tremove, sort, wipe = table.remove, table.sort, wipe

local OWNER = "Meter"

-- the shared table (MeterBar.lua, MeterHistory.lua)
local Meter = { OWNER = OWNER }
ns.Meter = Meter

-- (one table: the file's main chunk stays far from Lua 5.1's 200 locals)
local T = {
	COALESCE = 0.25,        -- the live read: at most 4 a second
	RECORD_WAIT = 0.6,      -- the record this long after the fight, when no update came first
	RECORD_TRIES = 3,       -- ... tried again a second apart while a value still reads secret
	SPELLS = 8,             -- your spells kept per fight (and each player's of each kind, 2.1.101)
	DETAIL = 25,            -- (2.1.101) the newest fights keeping every player's spells; older ones their totals only
	KIND_MAX = 40,          -- (2.1.101) a kind's sources kept per fight at most (Damage To Enemies: every foe hit)
	HISTORY = 100, HISTORY_MIN = 10, HISTORY_MAX = 200,
	PINS = 5, PINS_MIN = 2, PINS_MAX = 10,
	SUMMARY_HOLD = 8,       -- the summary's time in the column after a fight (user, 2026-10-01: "only few seconds
	                        -- before fading"); longer while the pointer is on it or its list is open
	LOGIN_SLACK = 10,       -- the login's stamp read again: within this, the same login
	-- the values: a zero's dash this dim
	DIM = 0.45,
	-- (fr-10) the tab on a frame's plate end: its width (the widest value, "999.9", with its icon), its rows' text
	-- and icons, the icons' inset from the plate's side, the number's gap, its rims' depth
	TAB_W = 42, TAB_SIZE = 10, TAB_GLYPH = 9, TAB_INSET = 4, TAB_GAP = 2, TAB_RIM = 3.5,
	-- the game's party picture on its 120 x 53 member (PartyFrameTemplates.xml: 120 wide, 1 in from its side) and
	-- its plate's end and edge on the member, for a frame with no picture to read (the game's own art); OLD_X: past
	-- the painted skin's bars (their painted ends reach 9.2 past the member's side, their shadows 15: measured in
	-- wowsim, fr-10); ASIDE_GAP: the tab's gap past the game's own icons there
	PIC_W = 120, PIC_IN = 1, PLATE_END = 118, PLATE_TOP = 5, PLATE_BOTTOM = 40.5, OLD_X = 14,
	ASIDE_GAP = 2,
	-- (fr-11) yours on your player frame: the game's player picture (PlayerFrame.xml: 198 x 71 in the middle of the
	-- 232 x 100 frame) its plate's end and edge on the frame, for a frame with no picture to read; ME_OLD: past the
	-- painted skin's bars there (the health bar's gem cap reaches 12.5 past the frame's side, its shadow 27: measured
	-- in wowsim, fr-11; the same gap past the paint as the party's OLD_X)
	ME_END = 213, ME_TOP = 25.5, ME_BOTTOM = 75.5, ME_OLD = 249,
	PLACE_WAIT = 0.2,       -- the tabs laid again this long after the look, the flip or your party frame changed
}
Meter.T = T

-- the in-game strings (read only by convention)
local TEXT = {
	dash = "\226\128\147",          -- an en dash: a zero, or not known yet
	won = "Fight won",
	lost = "You died",
	you = "You",
	summaryLabel = "Fight summary",
	summaryHint = "Click: this fight in the Fight History",
	summaryText = "You %s \194\183 %s/s \194\183 #%d of %d",
	summarySolo = "You %s \194\183 %s/s",
	summaryHeal = "You %s healed \194\183 %s/s \194\183 #%d of %d",
	topFive = "The top five",
	topFiveDesc = "Everyone in the fight, best first.",
	history = "Fight History",
	historyDesc = "Every fight of this session.",
	trayFoot = "Click: the Fight History",
	world = "Out in the world",
	runOf = "%s, run %d",
	someone = "Someone",
	test = "A made-up fight was recorded: see the summary and the Fight History.",
	testCombat = "Not in a fight.",
	-- the preview's made-up fight (Core/Preview.lua)
	pvFoe = "Defias Pillager",
	pvClick = "A preview: this fight is made up and not in your Fight History.",
}
Meter.TEXT = TEXT

local M = MelloUI:RegisterModule("Meter", {
	title = "Damage Meter",
	desc = "MelloUI's damage meter: numbers on your frames, a race bar in fights, a summary after, and a fight history. Replaces the game's meter.",
	icon = "Interface\\Icons\\Ability_DualWield",
	flavour = "How the fight went, where you already look.",
	enabledByDefault = true,
	-- the player's own game settings, given back when off (the game's meter;
	-- the party's pets, given back once since fr-10): never in a profile
	keep = { "savedMeter", "savedPets", "historyW", "historyH" },   -- (2.1.37: the Fight History's size, the screen's)
	defaults = {
		values = true,
		party = true,
		bar = true,
		-- (2.1.62, pull request #50) Race Bar Shows: Auto or Your Pick, and Your Pick's rows (MeterBar.lua's Kinds; the
		-- old one Race Bar Shows, metric, read once into them: Bar.Migrate). Auto stays the default and stays ONE row,
		-- healing for a healer and damage otherwise (the user's pick of 2026-11-20, C: nobody's bar changes until they
		-- choose more rows)
		raceShows = "auto", raceDps = true, raceHps = false, raceThreat = false,
		pins = T.PINS,
		barWidth = 260,
		-- (onelook B "Rail", 2026-10-15: Race Bar Thickness, your share's height
		-- on the rail, took Race Bar Height's place -- a new key, since every
		-- player has barHeight = 10 saved; that saved value is not read)
		railHeight = 4,
		summary = true,
		history = true,
		historyW = false, historyH = false,   -- (2.1.37) the Fight History's own size (its grip); false: the standard
		historySize = T.HISTORY,
		raid = true,
	},
	options = {
		{ type = "toggle", key = "values", name = "Your Values",
		  desc = "Your damage per second, run total and healing per second beside your player frame." },
		{ type = "toggle", key = "party", name = "Party Values",
		  desc = "The same numbers beside each party frame, and beside your own when it shows in your party." },
		{ type = "toggle", key = "raid", name = "On Raid-Style Frames",
		  desc = "A damage or healing number on each raid-style frame. Point at a frame for all three." },
		{ type = "toggle", key = "bar", name = "Race Bar",
		  desc = "In a fight, a race bar of your group's damage, with you highlighted. Point at it for everyone's numbers." },
		-- (2.1.62; #26 and the German player: "leave it to the player what to show, damage, healing and threat?": stacked
		-- rows of the player's pick; Auto kept as the default and as one row -- the user's pick, above)
		{ type = "dropdown", key = "raceShows", name = "Race Bar Shows",
		  values = { { value = "auto", label = "Auto" }, { value = "pick", label = "Your Pick" } },
		  desc = "Auto: one row, healing as a healer and damage otherwise. Your Pick: the rows ticked below, one under the other." },
		{ type = "toggle", key = "raceDps", name = "Damage",
		  desc = "A row of your group's damage." },
		{ type = "toggle", key = "raceHps", name = "Healing",
		  desc = "A row of your group's healing." },
		{ type = "toggle", key = "raceThreat", name = "Threat",
		  desc = "In a group or with your pet out, a row of everyone's threat on your target. Its right end is where you pull." },
		{ type = "slider", key = "pins", name = "Race Bar Pins", min = T.PINS_MIN, max = T.PINS_MAX, step = 1,
		  desc = "How many players the race bar shows. You are always on it." },
		{ type = "slider", key = "barWidth", name = "Race Bar Width", min = 150, max = 600, step = 10,
		  desc = "How wide the race bar is." },
		{ type = "slider", key = "railHeight", name = "Race Bar Thickness", min = 2, max = 8, step = 1,
		  desc = "How thick the race bar's line is." },
		{ type = "toggle", key = "summary", name = "Fight Summary",
		  desc = "After a fight, a short summary in the widget column: your damage, DPS and rank. Click it for the full fight." },
		{ type = "toggle", key = "history", name = "Fight History",
		  desc = "A window with every fight of this session: damage, healing, damage taken, deaths, interrupts and more, and anyone's spells. Opens from the chat's buttons." },
		{ type = "slider", key = "historySize", name = "Fights Kept", min = T.HISTORY_MIN, max = T.HISTORY_MAX, step = 10,
		  desc = "How many fights the history keeps. It starts empty at each login." },
	},
})
Meter.M = M

-- the Fight History opened or closed from elsewhere (the chat view's row: MelloUI_Chat/ChatView.lua)
function M.ToggleHistory()
	if Meter.ToggleHistory then
		Meter.ToggleHistory()
	end
end

--------------------------------------------------------------------------------
-- Reads (secret-safe; a missing API is nil)
--------------------------------------------------------------------------------

local function EnumValue(group, name, fallback)
	local e = type(Enum) == "table" and Enum[group]
	local v = type(e) == "table" and e[name]
	return type(v) == "number" and v or fallback
end

local SESSION_CURRENT = EnumValue("DamageMeterSessionType", "Current", 1)
-- (2.1.101; sh4dd0w on Discord: "make your Fight Summary window more functional, effectively copying the game's
-- damage meter ... deaths, dispels, interrupts", the user's pick A of fight_history_sketch) every kind the game
-- records, the Fight History's tabs and its More list (MeterHistory.lua)
local KIND = {
	damage = EnumValue("DamageMeterType", "DamageDone", 0),
	healing = EnumValue("DamageMeterType", "HealingDone", 2),
	absorbs = EnumValue("DamageMeterType", "Absorbs", 4),
	interrupts = EnumValue("DamageMeterType", "Interrupts", 5),
	dispels = EnumValue("DamageMeterType", "Dispels", 6),
	taken = EnumValue("DamageMeterType", "DamageTaken", 7),
	avoidable = EnumValue("DamageMeterType", "AvoidableDamageTaken", 8),
	deaths = EnumValue("DamageMeterType", "Deaths", 9),
	enemy = EnumValue("DamageMeterType", "EnemyDamageTaken", 10),
}
Meter.KIND = KIND
-- the kinds a fight's record keeps past damage and healing (fight.kinds), and those counted rather than summed (no
-- per second: a count of casts, of deaths)
Meter.OTHER = { "taken", "deaths", "absorbs", "interrupts", "dispels", "avoidable", "enemy" }
Meter.COUNTS = { interrupts = true, dispels = true, deaths = true }

local function Api(name)
	local api = _G.C_DamageMeter
	local fn = type(api) == "table" and api[name]
	return type(fn) == "function" and fn or nil
end

-- the Current session of a kind (in a fight: its amounts secret), or nil
function Meter.Session(kind)
	local fn = Api("GetCombatSessionFromType")
	if not fn then
		return nil
	end
	local ok, s = pcall(fn, SESSION_CURRENT, kind)
	if ok and type(s) == "table" then
		return s
	end
	return nil
end

-- its sources (the game's order: the best first), or nil
function Meter.Sources(kind)
	local s = Meter.Session(kind)
	local list = s and s.combatSources
	return type(list) == "table" and list or nil, s
end

function Meter.InFight()
	return MelloUI.InCombat() and true or false
end

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c, d, e, f, g, h = pcall(fn, ...)
	if ok then
		return a, b, c, d, e, f, g, h
	end
	return nil
end

-- a real frame (a widget's methods are functions)
local function IsFrame(f)
	return type(f) == "table" and type(f.GetObjectType) == "function"
end
Meter.IsFrame = IsFrame

local function MyGUID()
	return Text((Ask(_G.UnitGUID, "player")))
end

-- a source's key: its GUID, else its name (plain), else nil
function Meter.KeyOf(source)
	if type(source) ~= "table" then
		return nil
	end
	return Text(source.sourceGUID) or Text(source.name)
end

function Meter.ClassIcon(classFile)
	classFile = Text(classFile)
	return classFile and MelloUI.ClassIconPath and MelloUI:ClassIconPath(classFile) or nil
end

--------------------------------------------------------------------------------
-- Numbers: one decimal, the game's own abbreviation for a secret
--------------------------------------------------------------------------------

-- the breakpoints for a secret amount: "41.8", "1.2k", "3.4m" (the game's
-- AbbreviateNumbers, NumberAbbrevOptions; probed with a plain number the
-- first time, else the game's own meter's AbbreviateLargeNumbers)
local ABBREV = {
	breakpointData = {
		{ breakpoint = 1000000, abbreviation = "m", significandDivisor = 100000, fractionDivisor = 10, abbreviationIsGlobal = false },
		{ breakpoint = 1000, abbreviation = "k", significandDivisor = 100, fractionDivisor = 10, abbreviationIsGlobal = false },
		{ breakpoint = 0, abbreviation = "", significandDivisor = 0.1, fractionDivisor = 10, abbreviationIsGlobal = false },
	},
}
local abbrev = { probed = false, ok = false }

-- a plain amount as the lines say it
function Meter.Plain(v)
	v = Finite(v)
	if not v then
		return TEXT.dash
	end
	if v >= 1000000 then
		return ("%.1fm"):format(v / 1000000)
	elseif v >= 1000 then
		return ("%.1fk"):format(v / 1000)
	end
	return ("%.1f"):format(v)
end

local function Probe()
	abbrev.probed = true
	local fn = _G.AbbreviateNumbers
	if type(fn) ~= "function" then
		return
	end
	local ok1, a = pcall(fn, 41.83, ABBREV)
	local ok2, b = pcall(fn, 1234, ABBREV)
	abbrev.ok = ok1 and ok2 and Text(a) == "41.8" and Text(b) == "1.2k"
end

-- an amount (plain or secret) as text for SetText; nil for none
function Meter.Format(v)
	if v == nil then
		return nil
	end
	if not Secret(v) then
		return Meter.Plain(v)
	end
	if not abbrev.probed then
		Probe()
	end
	if abbrev.ok then
		local ok, s = pcall(_G.AbbreviateNumbers, v, ABBREV)
		if ok then
			return s
		end
	end
	local large = _G.AbbreviateLargeNumbers
	if type(large) == "function" then
		local ok, s = pcall(large, v)
		if ok then
			return s
		end
	end
	return nil
end

-- a plain total with the game's thousands ("2,510")
function Meter.Big(v)
	v = Finite(v)
	if not v then
		return TEXT.dash
	end
	v = floor(v + 0.5)
	local fn = _G.BreakUpLargeNumbers
	if type(fn) == "function" then
		local ok, s = pcall(fn, v)
		if ok and Text(s) then
			return s
		end
	end
	return tostring(v)
end

function Meter.Clock(seconds)
	seconds = Finite(seconds) or 0
	seconds = floor(seconds + 0.5)
	return ("%d:%02d"):format(floor(seconds / 60), seconds % 60)
end

local ORDINAL = { "1st", "2nd", "3rd" }
function Meter.Ordinal(n)
	return ORDINAL[n] or (n .. "th")
end

--------------------------------------------------------------------------------
-- The store: this login's fights (MelloUIFights, per character)
--------------------------------------------------------------------------------

local store = nil

-- this login's stamp: when it began (the same over a /reload)
local function LoginStamp()
	local since = Num((Ask(_G.GetSessionTime)))
	local now = Num((Ask(_G.time)))
	if since and now then
		return now - since
	end
	return nil
end

local function Drop(sv)
	wipe(sv.fights)
	wipe(sv.runs)
	sv.run, sv.session = nil, nil
end

function Meter.Store()
	if store then
		return store
	end
	local sv = rawget(_G, "MelloUIFights")
	if type(sv) ~= "table" then
		sv = {}
		_G.MelloUIFights = sv
	end
	if type(sv.fights) ~= "table" then
		sv.fights = {}
	end
	if type(sv.runs) ~= "table" then
		sv.runs = {}
	end
	local login = LoginStamp()
	if login and (type(sv.login) ~= "number" or abs(sv.login - login) > T.LOGIN_SLACK) then
		Drop(sv)
	end
	sv.login = login or sv.login
	store = sv
	return sv
end

function Meter.Fights()
	return Meter.Store().fights
end

function Meter.Run(id)
	return id and Meter.Store().runs[id] or nil
end

function Meter.Last()
	local fights = Meter.Fights()
	return fights[#fights]
end

-- the run's sums, made again when a fight joins or leaves it
local runCache = {}

function Meter.RunStats(id)
	if not id then
		return nil
	end
	local c = runCache[id]
	if c then
		return c
	end
	-- (2.1.101) kinds[kind][key] = { v, n, c, me }: each other kind summed over the run's fights that kept it; kept:
	-- how many of its fights kept the other kinds (one from before 2.1.101 did not)
	c = { dur = 0, fights = 0, by = {}, first = nil, last = nil, kinds = {}, kept = 0 }
	for _, f in ipairs(Meter.Fights()) do
		if f.run == id then
			c.fights = c.fights + 1
			c.dur = c.dur + (f.dur or 0)
			c.first = c.first or f
			c.last = f
			for _, s in ipairs(f.src) do
				local e = c.by[s.k]
				if not e then
					e = { d = 0, h = 0, n = s.n, c = s.c, me = s.me }
					c.by[s.k] = e
				end
				e.d, e.h = e.d + (s.d or 0), e.h + (s.h or 0)
			end
			if type(f.kinds) == "table" then
				c.kept = c.kept + 1
				for kind, list in pairs(f.kinds) do
					local sums = c.kinds[kind] or {}
					c.kinds[kind] = sums
					for _, s in ipairs(list) do
						local e = sums[s.k]
						if not e then
							e = { v = 0, n = s.n, c = s.c, me = s.me }
							sums[s.k] = e
						end
						e.v = e.v + (s.v or 0)
					end
				end
			end
		end
	end
	runCache[id] = c
	return c
end

-- (2.1.101) a player's spells of a kind over a run: the fights that kept them added up by spell (and by the creature
-- named with it), best first; and how many of the run's fights they came from
function Meter.RunSpells(id, key, kind)
	local by, list, from = {}, {}, 0
	for _, f in ipairs(Meter.Fights()) do
		local mine = f.run == id and type(f.spells) == "table" and f.spells[key]
		local spells = mine and mine[kind]
		if spells then
			from = from + 1
			for _, sp in ipairs(spells) do
				local k = sp.id .. ":" .. (sp.cr or "")
				local e = by[k]
				if not e then
					e = { id = sp.id, a = 0, cr = sp.cr }
					by[k] = e
					list[#list + 1] = e
				end
				e.a = e.a + sp.a
			end
		end
	end
	sort(list, function(a, b) return a.a > b.a end)
	return list, from
end

-- a player's run DPS / HPS (plain), or nil
local function RunRate(key, healing)
	local st = Meter.Store()
	local c = Meter.RunStats(st.run)
	local e = c and key and c.by[key]
	if not (e and c.dur > 0) then
		return nil
	end
	return (healing and e.h or e.d) / c.dur
end
Meter.RunRate = RunRate

function Meter.Clear()
	Drop(Meter.Store())
	wipe(runCache)
	MelloUI:Fire("meter", "clear")
end

--------------------------------------------------------------------------------
-- Where a fight is: the run's place and group
--------------------------------------------------------------------------------

local S = {
	ready = false, fighting = false, fightAt = 0, due = false, tries = 0, waiting = false,
	foe = nil, newRun = false, sig = nil, liveDue = false, summaryAt = nil, summary = nil,
	gameMeter = false, pets = false, cvarDue = false, linesOn = false, partyOn = false,
}

-- the instance's id while in a dungeon or raid, else "world"; and its name
local function Place()
	local name, kind, _, _, _, _, _, id = Ask(_G.GetInstanceInfo)
	kind = Text(kind)
	if (kind == "party" or kind == "raid") and Num(id) then
		return tostring(Num(id)), Text(name)
	end
	return "world", Text((Ask(_G.GetRealZoneText))) or Text((Ask(_G.GetZoneText)))
end

local PARTY_UNITS = { "party1", "party2", "party3", "party4" }
local RAID_UNITS = {}
for i = 1, 40 do
	RAID_UNITS[i] = "raid" .. i
end

-- the group's members as one text (sorted GUIDs); a secret one keeps the last
local sigParts = {}
local function GroupSig()
	wipe(sigParts)
	local raid = Ask(_G.IsInRaid)
	local units = (raid == true) and RAID_UNITS or PARTY_UNITS
	for i = 1, #units do
		local guid = Ask(_G.UnitGUID, units[i])
		if guid ~= nil then
			if Secret(guid) then
				return S.sig or ""
			end
			sigParts[#sigParts + 1] = guid
		end
	end
	sort(sigParts)
	S.sig = table.concat(sigParts, ",")
	return S.sig
end

-- the run a new fight belongs to (a new one at another place, another
-- group, or a dungeon entered alive)
local function RunFor(zone)
	local st = Meter.Store()
	local key, placeName = Place()
	local sig = GroupSig()
	local run = st.run and st.runs[st.run]
	if run and run.key == key and run.sig == sig and not S.newRun then
		return run.id
	end
	S.newRun = false
	local label = placeName or zone or TEXT.world
	local n = 1
	for _, r in ipairs(st.runs) do
		if r.zone == label then
			n = n + 1
		end
	end
	run = { id = #st.runs + 1, key = key, sig = sig, zone = label, n = n, instance = key ~= "world" }
	st.runs[run.id] = run
	st.run = run.id
	return run.id
end

-- a run's name as the History groups it ("The Deadmines, run 1"; out in
-- the world, the zone where it began)
function Meter.RunName(id)
	local run = Meter.Run(id)
	if not run then
		return TEXT.world
	end
	if run.instance then
		return TEXT.runOf:format(run.zone, run.n)
	end
	return run.zone
end

--------------------------------------------------------------------------------
-- The fight's record
--------------------------------------------------------------------------------

-- the game's name for its latest session, and its id (plain after a fight)
local function LatestSession()
	local fn = Api("GetAvailableCombatSessions")
	if not fn then
		return nil, nil
	end
	local ok, list = pcall(fn)
	if not (ok and type(list) == "table") then
		return nil, nil
	end
	local last = list[#list]
	if type(last) ~= "table" then
		return nil, nil
	end
	return Num(last.sessionID), Text(last.name)
end

local function SpellName(id)
	id = Num(id)
	if not id then
		return nil
	end
	local C_Spell = _G.C_Spell
	if type(C_Spell) == "table" and C_Spell.GetSpellName then
		local name = Text((Ask(C_Spell.GetSpellName, id)))
		if name then
			return name
		end
	end
	return Text((Ask(_G.GetSpellInfo, id)))
end
Meter.SpellName = SpellName

-- (2.1.101) a spell's icon (the question mark when the game has none)
function Meter.SpellIcon(id)
	id = Num(id)
	local C_Spell = _G.C_Spell
	local icon = id and type(C_Spell) == "table" and C_Spell.GetSpellTexture and Num((Ask(C_Spell.GetSpellTexture, id)))
	return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- a spell's name with the creature the game names with it ("Bite (Wolf)": a pet's; who cast what hit you)
function Meter.SpellLabel(sp)
	local name = SpellName(sp.id) or ("#" .. tostring(sp.id))
	if sp.cr then
		local fmt = Text(_G.DAMAGE_METER_SPELL_ENTRY_CREATURE) or "%s (%s)"
		local ok, joined = pcall(string.format, fmt, name, sp.cr)
		return ok and joined or name
	end
	return name
end

-- your top spells this fight (a pet's under its own name, as the game says it)
local function MySpells(guid)
	local fn = Api("GetCombatSessionSourceFromType")
	if not (fn and guid) then
		return {}
	end
	local ok, src = pcall(fn, SESSION_CURRENT, KIND.damage, guid)
	local spells = ok and type(src) == "table" and src.combatSpells
	local list = {}
	if type(spells) ~= "table" then
		return list
	end
	for _, sp in ipairs(spells) do
		local amount = Num(sp.totalAmount)
		local name = SpellName(sp.spellID)
		if amount and amount > 0 and name then
			local creature = Text(sp.creatureName)
			if creature and creature ~= "" then
				local fmt = Text(_G.DAMAGE_METER_SPELL_ENTRY_CREATURE) or "%s (%s)"
				local okF, joined = pcall(string.format, fmt, name, creature)
				name = okF and joined or name
			end
			list[#list + 1] = { n = name, a = amount }
		end
	end
	sort(list, function(a, b) return a.a > b.a end)
	for i = #list, T.SPELLS + 1, -1 do
		list[i] = nil
	end
	return list
end

-- the sources of both kinds merged by player: nil while a value still reads
-- secret (tried again), else the list, best damage first
local function MergedSources(dur)
	local dmg = Meter.Sources(KIND.damage)
	local heal = Meter.Sources(KIND.healing)
	local by, list = {}, {}
	local function Take(sources, healing)
		for _, src in ipairs(sources or {}) do
			local key = Meter.KeyOf(src)
			local amount = Num(src.totalAmount)
			if not (key and amount) then
				return false
			end
			local e = by[key]
			if not e then
				e = { k = key, n = Text(src.name) or TEXT.someone, c = Text(src.classFilename), d = 0, h = 0,
					me = src.isLocalPlayer == true or nil, g = Text(src.sourceGUID), cr = Num(src.sourceCreatureID) }
				by[key] = e
				list[#list + 1] = e
			end
			local rate = Num(src.amountPerSecond) or (dur > 0 and amount / dur or 0)
			if healing then
				e.h, e.hps = amount, rate
			else
				e.d, e.dps = amount, rate
			end
		end
		return true
	end
	if not (Take(dmg, false) and Take(heal, true)) then
		return nil
	end
	sort(list, function(a, b) return a.d > b.d end)
	return list
end

-- (2.1.101) a kind's sources in the Current session, plain (after a fight): { k, n, c, v (its total: an amount or a
-- count), r (per second), me, g (GUID), cr (a creature's id)[, t (a death's time into the fight)] }, best first (a
-- death: first first), T.KIND_MAX at most; a value still secret: that source left out
local function KindSources(kind, dur)
	local list = Meter.Sources(KIND[kind])
	local out = {}
	for _, src in ipairs(list or {}) do
		local key, amount = Meter.KeyOf(src), Num(src.totalAmount)
		if key and amount and amount > 0 then
			local e = { k = key, n = Text(src.name) or TEXT.someone, c = Text(src.classFilename), v = amount,
				r = Num(src.amountPerSecond) or (dur > 0 and amount / dur or 0), me = src.isLocalPlayer == true or nil,
				g = Text(src.sourceGUID), cr = Num(src.sourceCreatureID) }
			if kind == "deaths" then
				e.t = Num(src.deathTimeSeconds)
			end
			out[#out + 1] = e
		end
	end
	if kind == "deaths" then
		sort(out, function(a, b) return (a.t or 0) < (b.t or 0) end)
	else
		sort(out, function(a, b) return a.v > b.v end)
	end
	for i = #out, T.KIND_MAX + 1, -1 do
		out[i] = nil
	end
	return out
end

-- (2.1.101) a source's spells of a kind, best first, T.SPELLS kept: { id, a, r[, cr (the creature named with it: a
-- pet's, or who cast what hit them), ok (overkill), dl (it killed)] }; nil when none
local function SpellsOf(kind, e)
	local fn = Api("GetCombatSessionSourceFromType")
	if not (fn and (e.g or e.cr)) then
		return nil
	end
	local ok, src = pcall(fn, SESSION_CURRENT, KIND[kind], e.g, e.cr)
	local spells = ok and type(src) == "table" and src.combatSpells
	if type(spells) ~= "table" then
		return nil
	end
	local list = {}
	for _, sp in ipairs(spells) do
		local id, a = Num(sp.spellID), Num(sp.totalAmount)
		if id and a and a > 0 then
			local creature, over = Text(sp.creatureName), Num(sp.overkillAmount)
			list[#list + 1] = { id = id, a = a, r = Num(sp.amountPerSecond),
				cr = (creature and creature ~= "") and creature or nil, ok = (over and over > 0) and over or nil,
				dl = sp.isDeadly == true or nil }
		end
	end
	if #list == 0 then
		return nil
	end
	sort(list, function(a, b) return a.a > b.a end)
	for i = #list, T.SPELLS + 1, -1 do
		list[i] = nil
	end
	return list
end

-- (2.1.101) every source's spells of every kind: spells[key][kind]
local function AllSpells(fight)
	local spells = {}
	local function Each(kind, list, field)
		for _, e in ipairs(list or {}) do
			if (field == nil or (e[field] or 0) > 0) then
				local sp = SpellsOf(kind, e)
				if sp then
					spells[e.k] = spells[e.k] or {}
					spells[e.k][kind] = sp
				end
			end
		end
	end
	Each("damage", fight.src, "d")
	Each("healing", fight.src, "h")
	for _, kind in ipairs(Meter.OTHER) do
		Each(kind, fight.kinds[kind])
	end
	return spells
end

local Record   -- (below: the summary and the lines told)

local function TryRecord()
	if not S.due then
		return
	end
	S.waiting = false
	if MelloUI.InCombat() then
		-- (a new fight began first: this one's numbers are its now)
		S.due = false
		return
	end
	local sessionID, sessionName = LatestSession()
	local st = Meter.Store()
	if sessionID and st.session == sessionID then
		S.due = false   -- (no new session: nothing was done)
		return
	end
	local _, session = Meter.Sources(KIND.damage)
	local dur = Finite(session and session.durationSeconds)
	if not dur or dur <= 0 then
		dur = max(1, GetTime() - S.fightAt)
	end
	local sources = MergedSources(dur)
	if not sources then
		S.tries = S.tries + 1
		if S.tries < T.RECORD_TRIES then
			S.waiting = true
			C_Timer.After(1, TryRecord)
		else
			S.due = false
		end
		return
	end
	S.due = false
	local done = 0
	for _, s in ipairs(sources) do
		done = done + s.d + s.h
	end
	if done <= 0 then
		return
	end
	st.session = sessionID or st.session
	local _, zoneName = Place()
	local dead = Ask(_G.UnitIsDeadOrGhost, "player")
	local fight = {
		at = Num((Ask(_G.time))) or 0,
		clock = Text((Ask(_G.date, "%H:%M"))) or "",
		dur = dur,
		name = (sessionName and sessionName ~= "" and sessionName) or S.foe or zoneName or TEXT.world,
		zone = zoneName,
		won = dead ~= true,
		src = sources,
		sp = MySpells(MyGUID()),
		kinds = {},
	}
	for _, kind in ipairs(Meter.OTHER) do
		fight.kinds[kind] = KindSources(kind, dur)
	end
	fight.spells = AllSpells(fight)
	fight.run = RunFor(zoneName)
	Record(fight)
end

local RecordSoon = function()
	if S.due and not S.waiting then
		S.waiting = true
		C_Timer.After(0.1, TryRecord)
	end
end

-- the fight's record kept: the history's cap, the run's sums, the summary
Record = function(fight)
	local st = Meter.Store()
	local fights = st.fights
	fights[#fights + 1] = fight
	local cap = Num(M.db and M.db.historySize) or T.HISTORY
	while #fights > cap do
		tremove(fights, 1)
	end
	-- (2.1.101) every player's spells kept for the newest T.DETAIL fights only: the saved file stays small
	for i = #fights - T.DETAIL, 1, -1 do
		if fights[i].spells == nil then
			break
		end
		fights[i].spells = nil
	end
	wipe(runCache)
	S.summary, S.summaryAt = fight, GetTime()
	Meter.Summary()
	Meter.LinesAfter()
	MelloUI:Fire("meter", "fight", fight)
end

--------------------------------------------------------------------------------
-- The game's meter switched off while ours is on (its own CVar). Out of
-- combat only: in a fight it waits for its end. (Until fr-10 Party Values
-- held the game's Show Party Pets on for its rows' room; a value noted then
-- is given back once.)
--------------------------------------------------------------------------------

local CVAR = { meter = "damageMeterEnabled", pets = "showPartyPets" }

-- one CVar held at `want` while `on` (its value noted in db[savedKey] the
-- first time), put back when not: MelloUI:HoldCVar (Core, 0.17.1: lifted
-- from here for the swing timers)
local function Hold(name, savedKey, on, want)
	MelloUI:HoldCVar(M.db, name, savedKey, on, want)
end

local Events   -- (below)

function Meter.Switches()
	if MelloUI.InCombat() then
		S.cvarDue = true
		Events()
		return
	end
	S.cvarDue = false
	local on = M.isEnabled and true or false
	Hold(CVAR.meter, "savedMeter", on, "0")
	-- (fr-10, the user 2026-10-30: Show Party Pets "back to your own setting" -- the tabs need no room: never held)
	Hold(CVAR.pets, "savedPets", false, "1")
end

--------------------------------------------------------------------------------
-- The values: a tab on each party frame's plate end (1.2.4, fr-10, the user's
-- pick A of 2026-10-30 -- "rework how the party members damage meters are
-- displayed and where they are positioned"; the sketch in
-- MelloUI-BuildData/output/meter_values_sketch) and on your player frame's
-- (fr-11, the user, 2026-10-30: "you forgot the DPS meter numbers on the
-- Player Unitframe", then "Fixed to the frame": it replaced the row over your
-- frame on its own mover): the three values stacked, the sword on the
-- name's row, in a box cut from the plate's own picture (its rims and a bar
-- slot's fill: MelloUI Frames' picture, the Default skin's the game's own)
-- joined to the plate's free end -- its right, its left while Flip
-- Horizontally mirrors a party member; under the painted skin (no picture of
-- the plate to cut) the soft shade band past its painted bars. Your own party
-- frame (Group Frames' Show Yourself In Your Party) wears one too: yours on
-- both frames then, each its own frame's. The game's own icons on a party
-- frame's side shown (its "not here" eye, a boss's power bar): the tab past
-- them. Each a child of its frame: moved, scaled, shown and faded with it. A
-- tab shows once it has a number (a fight's, the run's) or in a fight.
-- Anchors only (laid by one pass at the events that move the frames or
-- change their look; yours also as your frame's picture swaps); the texts set
-- at most 4 times a second in a fight
--------------------------------------------------------------------------------

local Lines = { me = nil, party = {}, self = nil }
Meter.Lines = Lines
local PARTS = { "sword", "hourglass", "heal" }
-- (0.25.0, the user's Batch 13: MelloUI's icon set) a part's mark, its own colours: the sword, the hourglass, the
-- green cross (the widget glyphs, tinted, until then); the raid-style frames' and their tooltips' too
Meter.ICON = { sword = "meter_damage", hourglass = "meter_time", heal = "meter_heal" }

-- a part's text colour: the sword's gold, the hourglass the text colour, the cross healing's green (the meaning
-- colour Combat Text's heals wear)
local TINT = { sword = "gold", hourglass = "text", heal = "heal" }
local function PaintPart(p)
	Look.Tint(p.text, TINT[p.kind] or "text")
end

Meter.PaintPart = PaintPart   -- (the raid-style frames' number: Modules/MeterRaid.lua)

local BAND = { alpha = 0.6, feather = 10 }

-- The tab. Cut from the plate's picture by its plain parts (Unit Frames' Frames.CUT, in texels of the picture drawn
-- two a unit): a bar slot's fill, the top and bottom rims' runs (stretched along: a rim is the same all along), the
-- plate's end (its rim stretched down: the same all down) and its two corners. Made once per frame, laid at a
-- placement. Its host: the frame kind it stands on -- where the plate ends on a frame with no picture to cut (the
-- game's own art with MelloUI Frames off) and past the painted skin's bars, and the game's own icons on the plate's
-- side, followed by their Show / Hide (PartyMemberFrameTemplate: its "not here" eye -- another group, a summons,
-- phased -- and a boss's power bar; the player frame has none there)
local Tab = {
	PIECES = { "fill", "top", "bottom", "edge", "topEnd", "bottomEnd" },
	HOST = {
		party = { x = T.PLATE_END, top = T.PLATE_TOP, bottom = T.PLATE_BOTTOM, painted = T.PIC_W + T.OLD_X,
			aside = { "NotPresentIcon", "PowerBarAlt" } },
		player = { x = T.ME_END, top = T.ME_TOP, bottom = T.ME_BOTTOM, painted = T.ME_OLD },
	},
	lineOf = setmetatable({}, { __mode = "k" }),   -- [a frame] = its tab
	hooked = setmetatable({}, { __mode = "k" }),   -- [one of the game's icons] = true
}
Meter.Tab = Tab   -- (the tests)

function Tab.New(member, host)
	host = host or Tab.HOST.party
	local f = CreateFrame("Frame", nil, member)
	f:SetSize(T.TAB_W, host.bottom - host.top)
	f:EnableMouse(false)
	f:Hide()
	local line = { frame = f, tab = true, member = member, host = host, parts = {}, cut = {}, want = false,
		data = false }
	local Kit = MelloUI.Kit
	for _, piece in ipairs(Tab.PIECES) do
		local t = f:CreateTexture(nil, "BACKGROUND", nil, piece == "fill" and 0 or 1)
		t:Hide()
		-- (Dark Mode: the kit's shade, as MelloUI Frames' own pictures wear it)
		if Kit and Kit.RegisterTexture then
			Kit:RegisterTexture(t)
		end
		line.cut[piece] = t
	end
	for i, kind in ipairs(PARTS) do
		local g = f:CreateTexture(nil, "ARTWORK")
		W.Icon(g, Meter.ICON[kind])
		g:SetSize(T.TAB_GLYPH, T.TAB_GLYPH)
		local fs = f:CreateFontString(nil, "OVERLAY")
		Look.Text(fs, "text", T.TAB_SIZE)
		fs:SetShadowOffset(1, -1)
		fs:SetText(TEXT.dash)
		local p = { glyph = g, text = fs, kind = kind }
		PaintPart(p)
		line.parts[i] = p
	end
	local band = MelloUI.Shade:Band(f, BAND)
	if band then
		band:Anchor(f, 0, 0)
		band:SetShown(false)
	end
	line.band = band
	Tab.lineOf[member] = line
	return line
end

-- the box cut from the plate's picture (`file` and the picture's place in it, `cut` its plain parts), its end on the
-- right or (mirror) the left; no file: the soft shade band. Its anchors laid again only when its side changed
function Tab.Art(line, file, l, r, t, b, mirror, cut)
	local on = file ~= nil and type(cut) == "table"
	for _, piece in ipairs(Tab.PIECES) do
		local tex, c = line.cut[piece], on and cut[piece]
		if c then
			local x0, x1 = l + (r - l) * c[1] / cut[1], l + (r - l) * c[2] / cut[1]
			if mirror then
				x0, x1 = x1, x0
			end
			MelloUI.Icons.Set(tex, file, nil, x0, x1, t + (b - t) * c[3] / cut[2], t + (b - t) * c[4] / cut[2])
		end
		tex:SetShown(c and true or false)
	end
	if line.band then
		line.band:SetShown(not on)
	end
	if not on or line.artSide == mirror then
		return
	end
	line.artSide = mirror
	local f, R = line.frame, T.TAB_RIM
	local out, inn = mirror and "LEFT" or "RIGHT", mirror and "RIGHT" or "LEFT"
	local back = mirror and R or -R   -- (from the end toward the plate)
	local pieces = line.cut
	pieces.fill:ClearAllPoints()
	pieces.fill:SetAllPoints(f)
	for _, row in ipairs({ { pieces.top, "TOP" }, { pieces.bottom, "BOTTOM" } }) do
		local tex, side = row[1], row[2]
		tex:ClearAllPoints()
		tex:SetPoint(side .. inn, f, side .. inn, 0, 0)
		tex:SetPoint(side .. out, f, side .. out, back, 0)
		tex:SetHeight(R)
	end
	for _, row in ipairs({ { pieces.topEnd, "TOP" }, { pieces.bottomEnd, "BOTTOM" } }) do
		row[1]:ClearAllPoints()
		row[1]:SetPoint(row[2] .. out, f, row[2] .. out, 0, 0)
		row[1]:SetSize(R, R)
	end
	pieces.edge:ClearAllPoints()
	pieces.edge:SetPoint("TOP" .. out, f, "TOP" .. out, 0, -R)
	pieces.edge:SetPoint("BOTTOM" .. out, f, "BOTTOM" .. out, 0, R)
	pieces.edge:SetWidth(R)
end

-- the three rows between the rims: the icons by the plate, the numbers after them (a secret text has no width to
-- read: the engine lays it); laid again only when the side or the height changed
function Tab.Rows(line, mirror, height)
	if line.rowSide == mirror and line.rowHeight == height then
		return
	end
	line.rowSide, line.rowHeight = mirror, height
	local f, R = line.frame, T.TAB_RIM
	local step = (height - 2 * R) / #line.parts
	for k, p in ipairs(line.parts) do
		local y = -(R + step * (k - 0.5))
		p.glyph:ClearAllPoints()
		p.text:ClearAllPoints()
		if mirror then
			p.glyph:SetPoint("RIGHT", f, "TOPRIGHT", -T.TAB_INSET, y)
			p.text:SetPoint("RIGHT", p.glyph, "LEFT", -T.TAB_GAP, 0)
		else
			p.glyph:SetPoint("LEFT", f, "TOPLEFT", T.TAB_INSET, y)
			p.text:SetPoint("LEFT", p.glyph, "RIGHT", T.TAB_GAP, 0)
		end
	end
end

-- how far the game's own icons on the plate's side (its host's `aside`) reach past the member's side now (its units;
-- 0: none shown)
function Tab.Aside(member, keys)
	local far = 0
	for _, key in ipairs(keys or {}) do
		local r = rawget(member, key)
		local okS, shown = false, nil
		if IsFrame(r) then
			okS, shown = pcall(r.IsShown, r)
		end
		if okS and shown == true then
			local okP, _, _, _, x = pcall(r.GetPoint, r, 1)
			local okW, w = pcall(r.GetWidth, r)
			local okC, s = pcall(r.GetScale, r)
			x, w, s = okP and Num(x), okW and Num(w), okC and Num(s) or 1
			if x and w then
				far = max(far, abs(x) + w * s)
			end
		end
	end
	return far
end

-- the picture's size on the member (the game's picture's own; a secret or refused answer: its cut's, two texels a
-- unit)
local function PictureSize(tex, cut)
	local ok, w, h = pcall(tex.GetSize, tex)
	w, h = ok and Num(w), ok and Num(h)
	if not (w and h and w > 0 and h > 0) then
		return cut[1] / 2, cut[2] / 2
	end
	return w, h
end

-- the game's icon on the side shown or hidden: its member's tab laid past it, or back on the plate
Tab.OnAside = Perf.Shared("Show / Hide of a party frame's 'not here' eye or power bar: the meter's tab", function(icon)
	local okP, member = pcall(icon.GetParent, icon)
	local line = okP and Tab.lineOf[member]
	if line and line.want and line.aside ~= Tab.Aside(member, line.host.aside) then
		Tab.Place(line)
	end
end)

-- laid on its frame's plate as the frame wears it now (Unit Frames' M:PlateCut)
function Tab.Place(line)
	local member, f, host = line.member, line.frame, line.host
	local uf = MelloUI:GetModule("UnitFrames")
	local tex, edge, mirror, file, l, r, t, b, cut, painted
	if uf and uf.PlateCut then
		local ok, a1, a2, a3, a4, a5, a6, a7, a8, a9 = pcall(uf.PlateCut, uf, member)
		if ok and a1 then
			tex, edge, mirror, file, l, r, t, b, cut = a1, a2, a3 and true or false, a4, a5, a6, a7, a8, a9
		elseif ok then
			painted = a2 and true or false
		end
	end
	local far = Tab.Aside(member, host.aside)
	line.aside = far
	local height
	f:ClearAllPoints()
	if tex and type(cut) == "table" and type(edge) == "table" and Num(edge[1]) and Num(edge[2]) and Num(edge[3])
		and Num(edge[4]) then
		local w, h = PictureSize(tex, cut)
		height = (edge[4] - edge[2]) * h
		if mirror then
			local x = edge[1] * w
			if far > 0 then
				x = min(x, T.PIC_IN - far - T.ASIDE_GAP)
			end
			f:SetPoint("TOPRIGHT", tex, "TOPLEFT", x, -edge[2] * h)
		else
			local x = edge[3] * w
			if far > 0 then
				x = max(x, w - T.PIC_IN + far + T.ASIDE_GAP)
			end
			f:SetPoint("TOPLEFT", tex, "TOPLEFT", x, -edge[2] * h)
		end
	else
		file, mirror = nil, false
		height = host.bottom - host.top
		local x = painted and host.painted or host.x
		if far > 0 then
			x = max(x, T.PIC_W + far + T.ASIDE_GAP)
		end
		f:SetPoint("TOPLEFT", member, "TOPLEFT", x, -host.top)
	end
	f:SetHeight(height)
	Tab.Art(line, file, l, r, t, b, mirror, cut)
	Tab.Rows(line, mirror, height)
	for _, key in ipairs(host.aside or {}) do
		local icon = rawget(member, key)
		if IsFrame(icon) and not Tab.hooked[icon] then
			Tab.hooked[icon] = true
			for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
				Perf.hooksecurefunc(icon, method, Tab.OnAside)
			end
		end
	end
end

-- shown while wanted and holding a number (or in a fight); written only when it changes
function Tab.Show(line)
	local on = (line.want and (line.data or S.fighting)) and true or false
	if line.on ~= on then
		line.on = on
		line.frame:SetShown(on)
	end
end

-- a value: a plain or secret number, nil for "none" (a dim dash). Whether it is a number
local function SetPart(p, v)
	if v ~= nil and not Secret(v) and (Finite(v) or 0) <= 0 then
		v = nil
	end
	local text = Meter.Format(v)
	if text == nil then
		p.text:SetText(TEXT.dash)
		p.text:SetAlpha(T.DIM)
		return false
	end
	p.text:SetText(text)
	p.text:SetAlpha(1)
	return true
end

local function SetLine(line, fight, run, heal)
	if not line then
		return
	end
	local a = SetPart(line.parts[1], fight)
	local b = SetPart(line.parts[2], run)
	local c = SetPart(line.parts[3], heal)
	if line.tab then
		line.data = a or b or c
		Tab.Show(line)
	end
end

-- the last fight's entry for a key (plain), or nil (Meter.LastEntry)
local function LastEntry(key)
	local last = Meter.Last()
	if not (last and key) then
		return nil
	end
	for _, s in ipairs(last.src) do
		if s.k == key then
			return s
		end
	end
	return nil
end

Meter.LastEntry = LastEntry

-- the last fight's numbers on a line (out of a fight, or the party's in one
-- when they cannot be told apart)
local function LineFromRecord(line, key)
	local e = LastEntry(key)
	SetLine(line, e and e.dps, RunRate(key, false), e and e.hps)
end

-- the party's units and their keys (plain GUIDs out of a fight)
local function UnitKey(unit)
	local guid = Ask(_G.UnitGUID, unit)
	if guid ~= nil and not Secret(guid) then
		return guid
	end
	return Text((Ask(_G.UnitName, unit)))
end

-- party i's frame on the screen: Group Frames' portrait party frame of ours while those stand in (fr-16: the game's
-- party frames never show then -- MelloUI.GroupFrames:PartyMember), else the game's own member
local function MemberFrame(i)
	local GF = MelloUI.GroupFrames
	if GF and GF.PartyMember then
		local ok, own = pcall(GF.PartyMember, GF, i)
		if ok and IsFrame(own) then
			return own
		end
	end
	local pf = _G.PartyFrame
	local f = IsFrame(pf) and pf["MemberFrame" .. i]
	return IsFrame(f) and f or nil
end

-- party i's tab, on the frame that shows it now (made again when that frame changed: the old one's tab hidden)
local function PartyLine(i)
	local line = Lines.party[i]
	local member = MemberFrame(i)
	if line and line.member == member then
		return line
	end
	if line then
		line.want = false
		Tab.Show(line)
		Lines.party[i] = nil
	end
	if not member then
		return nil
	end
	line = Tab.lineOf[member] or Tab.New(member)
	Lines.party[i] = line
	return line
end

-- your own party frame's tab: on Group Frames' frame for you while it shows in your party (its Show Yourself In Your
-- Party: MelloUI.GroupFrames:HostOf("player") a "party" frame), made the first time; it shows and hides with it
local function SelfLine()
	local GF = MelloUI.GroupFrames
	local frame = nil
	if GF and GF.HostOf then
		local ok, e = pcall(GF.HostOf, GF, "player")
		if ok and type(e) == "table" and e.kind == "party" and IsFrame(e.frame) then
			frame = e.frame
		end
	end
	if not frame then
		return Lines.self
	end
	if not (Lines.self and Lines.self.member == frame) then
		if Lines.self then
			Lines.self.want = false
			Tab.Show(Lines.self)
		end
		Lines.self = Tab.New(frame)
	end
	return Lines.self
end

-- after a fight (and at a placement): every line from the records
function Meter.LinesAfter()
	if Meter.Raid and Meter.Raid.After then
		Meter.Raid.After()
	end
	if not S.linesOn then
		return
	end
	local me = MyGUID()
	if Lines.me and M.db.values ~= false then
		LineFromRecord(Lines.me, me)
	end
	if Lines.self then
		LineFromRecord(Lines.self, me)
	end
	if S.partyOn then
		for i = 1, #PARTY_UNITS do
			local line = Lines.party[i]
			if line then
				LineFromRecord(line, UnitKey(PARTY_UNITS[i]))
			end
		end
	end
end

-- Who is who in a fight (0.17.1: one way for the party lines and the
-- raid-style frames, Modules/MeterRaid.lua). The game hides a source's name
-- and GUID in a fight; its class and isLocalPlayer stay plain. A unit is its
-- source when it is you (isLocalPlayer), or when its class is the only one
-- of its kind in the group (yours counted); else nil (nothing shown).
--   Meter.WhoCount()              the group's classes counted (once per read)
--   Meter.SourceFor(unit, sources) -> the unit's source, or nil
local whoCount = {}

function Meter.WhoCount()
	wipe(whoCount)
	local raid = Ask(_G.IsInRaid) == true
	local units, n = PARTY_UNITS, #PARTY_UNITS
	if raid then
		units, n = RAID_UNITS, math.min(40, Num((Ask(_G.GetNumGroupMembers))) or 0)
	end
	for i = 1, n do
		local _, class = Ask(_G.UnitClass, units[i])
		class = Text(class)
		if class then
			whoCount[class] = (whoCount[class] or 0) + 1
		end
	end
	if not raid then
		-- (yours: a raid's units hold you already)
		local _, mine = Ask(_G.UnitClass, "player")
		mine = Text(mine)
		if mine then
			whoCount[mine] = (whoCount[mine] or 0) + 1
		end
	end
end

function Meter.SourceFor(unit, sources)
	if type(unit) ~= "string" or type(sources) ~= "table" then
		return nil
	end
	local me = unit == "player"
	if not me then
		local same = Ask(_G.UnitIsUnit, unit, "player")
		me = not Secret(same) and same == true
	end
	if me then
		for _, src in ipairs(sources) do
			if src.isLocalPlayer == true then
				return src
			end
		end
		return nil
	end
	local _, class = Ask(_G.UnitClass, unit)
	class = Text(class)
	if not class or whoCount[class] ~= 1 then
		return nil
	end
	for _, src in ipairs(sources) do
		if src.isLocalPlayer ~= true and Text(src.classFilename) == class then
			return src
		end
	end
	return nil
end

-- in a fight: yours live (isLocalPlayer); a party member's by Meter.SourceFor
-- (their class while no one else in the group has it), else a dash
local function LinesLive(dmg, heal)
	if not S.linesOn then
		return
	end
	local mine, myHeal = nil, nil
	for _, src in ipairs(dmg or {}) do
		if src.isLocalPlayer == true then
			mine = src
			break
		end
	end
	for _, src in ipairs(heal or {}) do
		if src.isLocalPlayer == true then
			myHeal = src
			break
		end
	end
	if Lines.me and M.db.values ~= false then
		SetLine(Lines.me, mine and mine.amountPerSecond, RunRate(MyGUID(), false), myHeal and myHeal.amountPerSecond)
	end
	if not S.partyOn then
		return
	end
	if Lines.self then
		SetLine(Lines.self, mine and mine.amountPerSecond, RunRate(MyGUID(), false), myHeal and myHeal.amountPerSecond)
	end
	for i, unit in ipairs(PARTY_UNITS) do
		local line = Lines.party[i]
		if line then
			local d, h = Meter.SourceFor(unit, dmg), Meter.SourceFor(unit, heal)
			SetLine(line, d and d.amountPerSecond, RunRate(UnitKey(unit), false), h and h.amountPerSecond)
		end
	end
end

local function MineWanted()
	return M.isEnabled and M.db and M.db.values ~= false or false
end

-- your frame's picture swapped (the class bar's art, a vehicle's): your tab laid on the one it wears now, at once --
-- in a fight too (our own frame's anchors only)
Tab.OnPlayerArt = Perf.Shared("PlayerFrame_ToPlayerArt / ToVehicleArt: the meter's tab on your frame", function()
	local line = Lines.me
	if line and line.want then
		Tab.Place(line)
	end
end)

-- (after 2.0.0, fr-12; the user's pick: "The Edit Layout box over the player frame covers the meter tab") Edit
-- Layout's box for your player frame -- the mover Edit Layout's bridge makes for Edit Mode's Player system -- takes in
-- your tab while it is laid on the frame (Your Values on; shown or waiting for its first number): Core's mover `box`,
-- the frame's rect and the tab's (screen px), so the plate, its snapping and its drag go by both. Only the box: where
-- the frame is saved, its scale and its anchors stay as they were (the tab hangs right of the frame, the box's left
-- and bottom are the frame's). Nil -- the frame's own rect -- without a tab, and in a fight (Core clamps the frame by
-- its box: a protected call on the game's secure frame)
function Tab.Box(entry)
	local line = Lines.me
	local frame = type(entry) == "table" and entry.frame
	-- (fr-17: the mover's frame is the game's player frame, which MelloUI's own stands on: either is yours)
	if not (line and line.want and (frame == line.member or frame == _G.PlayerFrame)) or InCombatLockdown() then
		return nil
	end
	local l, b, r, t = Safe.ScreenRect(frame)
	local tl, tb, tr, tt = Safe.ScreenRect(line.frame)
	if not (l and tl) then
		return nil
	end
	return min(l, tl), min(b, tb), max(r, tr), max(t, tt)
end

-- the box given to your frame's mover as Edit Layout registers it (the bus's "mover"), or at once when it is there;
-- never one some other part gave it
function Tab.OnMover(what, entry)
	if what == "registered" and type(entry) == "table" and entry.frame == _G.PlayerFrame and entry.box == nil then
		entry.box = Tab.Box
	end
end

-- yours: the tab on your player frame, made the first time it is wanted
local function MineLine()
	-- (fr-17: the player frame on the screen -- MelloUI's own while it stands in, else the game's; the tab moves onto
	-- the other one when it changes, the old one put away)
	local U = MelloUI.Units
	local pf = U and U.Player() or _G.PlayerFrame
	if (Lines.me and Lines.me.member == pf) or not IsFrame(pf) then
		return Lines.me
	end
	if Lines.me then
		Lines.me.want = false
		Tab.Show(Lines.me)
	end
	Lines.me = Tab.New(pf, Tab.HOST.player)
	if not Tab.artHooked then
		Tab.artHooked = true
		for _, name in ipairs({ "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt" }) do
			if U then
				U.Hook(name, Tab.OnPlayerArt)
			elseif type(rawget(_G, name)) == "function" then
				Perf.hooksecurefunc(name, Tab.OnPlayerArt)
			end
		end
	end
	return Lines.me
end

-- the one placement pass: the tabs made where wanted, shown or hidden, laid
function Meter.PlaceLines()
	if not S.linesOn then
		return
	end
	local mine = MineWanted()
	local me = mine and MineLine() or Lines.me
	if me then
		me.want = mine
		if mine then
			Tab.Place(me)
		end
		Tab.Show(me)
	end
	local grouped = Ask(_G.IsInGroup) == true and Ask(_G.IsInRaid) ~= true
	local want = (S.partyOn and grouped) and true or false
	for i = 1, #PARTY_UNITS + 1 do
		local line
		if i > #PARTY_UNITS then
			line = want and SelfLine() or Lines.self
		else
			line = want and PartyLine(i) or Lines.party[i]
		end
		if line then
			line.want = want
			if want then
				Tab.Place(line)
			end
			Tab.Show(line)
		end
	end
	if S.fighting then
		local dmg = Meter.Sources(KIND.damage)
		local heal = Meter.Sources(KIND.healing)
		LinesLive(dmg, heal)
	else
		Meter.LinesAfter()
	end
end

local function HideLines()
	if Lines.me then
		Lines.me.want = false
		Tab.Show(Lines.me)
	end
	for i = 1, #PARTY_UNITS + 1 do
		local line = Lines.party[i] or (i > #PARTY_UNITS and Lines.self) or nil
		if line then
			line.want = false
			Tab.Show(line)
		end
	end
end

local function Repaint()
	local function Each(line)
		for _, p in ipairs(line.parts) do
			PaintPart(p)
		end
	end
	if Lines.me then
		Each(Lines.me)
	end
	if Lines.self then
		Each(Lines.self)
	end
	for _, line in pairs(Lines.party) do
		Each(line)
	end
end

-- the tabs laid again a moment after the frames' look changed (the skin, MelloUI Frames, Flip Horizontally, a
-- member's art) or your party frame came or went (Group Frames' layout and settings): out of combat, once a burst
local function PlaceDue()
	S.placeDue = false
	if M.isEnabled and S.ready and not MelloUI.InCombat() then
		Meter.PlaceLines()
	end
end

local function PlaceSoon()
	if not S.placeDue then
		S.placeDue = true
		C_Timer.After(T.PLACE_WAIT, PlaceDue)
	end
end

-- [module] = true (any setting) or { [key] = true }: the settings that change the party frames' look or your frame
local PLACE_KEYS = { UnitFrames = { partyFlip = true, frames = true }, GroupFrames = true }
local function OnSetting(name, key)
	local keys = PLACE_KEYS[name]
	if keys == true or (type(keys) == "table" and keys[key]) then
		PlaceSoon()
	end
end

local function OnGroupFrames(what)
	-- (fr-16, "game": the game's party frames hidden or given back -- the tabs on the frames that show now)
	if what == "layout" or what == "game" then
		PlaceSoon()
	end
end

--------------------------------------------------------------------------------
-- The live read: at most 4 a second while the session's updates come
--------------------------------------------------------------------------------

local function LiveRead()
	S.liveDue = false
	if not (M.isEnabled and S.fighting) then
		return
	end
	local dmg = Meter.Sources(KIND.damage)
	local heal = Meter.Sources(KIND.healing)
	Meter.WhoCount()
	LinesLive(dmg, heal)
	if Meter.Bar and Meter.Bar.Live then
		Meter.Bar.Live(dmg, heal)
	end
	if Meter.Raid and Meter.Raid.Live then
		Meter.Raid.Live(dmg, heal)
	end
end

local function LiveSoon()
	if S.liveDue then
		return
	end
	S.liveDue = true
	C_Timer.After(T.COALESCE, LiveRead)
end

--------------------------------------------------------------------------------
-- The summary: a row of the widget column after a fight (Core/Reminders.lua)
--------------------------------------------------------------------------------

local SUMMARY_KEY = "meterSummary"
local function Rem()
	return MelloUI.Reminders
end

-- your entry in a fight, your rank and the group's count (by damage, or by
-- healing for a healer's fight)
local function Mine(fight)
	if not fight then
		return nil
	end
	for i, s in ipairs(fight.src) do
		if s.me then
			local healing = s.d <= 0 and s.h > 0
			if healing then
				local rank = 1
				for _, o in ipairs(fight.src) do
					if o ~= s and o.h > s.h then
						rank = rank + 1
					end
				end
				return s, rank, #fight.src, true
			end
			return s, i, #fight.src, false
		end
	end
	return nil
end
Meter.Mine = Mine

local function SummaryShare()
	local fight = S.summary
	local s, _, _, healing = Mine(fight)
	if not s then
		return nil
	end
	local total = 0
	for _, o in ipairs(fight.src) do
		total = total + (healing and o.h or o.d)
	end
	if total <= 0 then
		return nil
	end
	return min(1, (healing and s.h or s.d) / total)
end

-- the top five, best first (the tray and the tooltip)
local function TopFive(fight)
	local list = {}
	for i = 1, min(5, #(fight and fight.src or {})) do
		list[i] = fight.src[i]
	end
	return list
end

local function OpenHistory(fight)
	if fight and fight.preview then
		MelloUI:Announce(TEXT.pvClick, "info")
		return
	end
	if Meter.OpenHistory then
		Meter.OpenHistory(fight)
	end
end

-- the summary's row under the pointer, or its list open
local function SummaryHeld()
	local r = Rem()
	local col = r and r.Column and r:Column()
	for _, row in ipairs(col and col.rows or {}) do
		if row.key == SUMMARY_KEY and row:IsShown() then
			local ok, over = pcall(row.IsMouseOver, row)
			return (ok and over == true) or row.trayOpen == true
		end
	end
	return false
end

-- up for SUMMARY_HOLD seconds after the fight, out of combat; held while
-- looked at, and two seconds more after the pointer leaves
local function SummaryUp()
	if not (S.summary and S.summaryAt) or MelloUI.InCombat() then
		return false
	end
	if GetTime() - S.summaryAt < T.SUMMARY_HOLD then
		return true
	end
	if SummaryHeld() then
		S.summaryAt = GetTime() - T.SUMMARY_HOLD + 2
		return true
	end
	return false
end

local SUMMARY = {
	key = SUMMARY_KEY, column = true, label = TEXT.summaryLabel, hint = TEXT.summaryHint,
	enabled = function()
		return M.isEnabled and M.db and M.db.summary ~= false or false
	end,
	check = SummaryUp,
	title = function()
		local fight = S.summary
		return W.Tr(fight and (fight.won and TEXT.won or TEXT.lost) or TEXT.summaryLabel)
	end,
	text = function()
		local fight = S.summary
		local s, rank, of, healing = Mine(fight)
		if not s then
			return ""
		end
		local amount, rate = healing and s.h or s.d, healing and s.hps or s.dps
		if healing then
			return W.Tr(TEXT.summaryHeal):format(Meter.Big(amount), Meter.Plain(rate), rank, of)
		elseif of <= 1 then
			return W.Tr(TEXT.summarySolo):format(Meter.Big(amount), Meter.Plain(rate))
		end
		return W.Tr(TEXT.summaryText):format(Meter.Big(amount), Meter.Plain(rate), rank, of)
	end,
	time = function()
		local fight = S.summary
		return fight and Meter.Clock(fight.dur) or nil
	end,
	icon = function()
		local s = Mine(S.summary)
		local _, class = Ask(_G.UnitClass, "player")
		return Meter.ClassIcon(s and s.c or class) or "Interface\\Icons\\Ability_DualWield"
	end,
	fraction = SummaryShare,
	onClick = function()
		OpenHistory(S.summary)
	end,
	tray = function(_, rows)
		local fight = S.summary
		local list = TopFive(fight)
		for i, s in ipairs(list) do
			local r = rows[i] or {}
			rows[i] = r
			r.glyph, r.onClick = nil, nil
			r.icon = Meter.ClassIcon(s.c)
			r.text = Meter.Ordinal(i) .. "  " .. (s.me and W.Tr(TEXT.you) or s.n)
			r.right = Meter.Big(s.d) .. "  " .. Meter.Plain(s.dps) .. "/s"
		end
		rows.n = #list
		return TEXT.trayFoot
	end,
	tooltip = function(_, tip)
		local QI = MelloUI.QuestInk
		local tr, tg, tb = Look.RoleColour("text")   -- (the palette's text)
		for i, s in ipairs(TopFive(S.summary)) do
			local r, g, b = tr, tg, tb
			local cr, cg, cb
			if QI and QI.ClassColour then
				cr, cg, cb = QI.ClassColour(s.c)
			end
			if cr then
				r, g, b = cr, cg, cb
			end
			tip:AddDoubleLine(Meter.Ordinal(i) .. " " .. (s.me and W.Tr(TEXT.you) or s.n),
				Meter.Big(s.d) .. "  " .. Meter.Plain(s.dps) .. "/s", r, g, b, tr, tg, tb)
		end
	end,
	actions = {
		{ glyph = "list", tip = TEXT.topFive, desc = TEXT.topFiveDesc, tray = true },
		{ glyph = "chart", tip = TEXT.history, desc = TEXT.historyDesc, fn = function() OpenHistory(S.summary) end },
	},
}

Meter.SUMMARY = SUMMARY   -- (read only: the tests')
local summary = { registered = false, timer = false }

local SummaryRefresh   -- (below)

-- one timer at a time: the summary looked at again after `delay`
local function SummaryLater(delay)
	if not summary.timer then
		summary.timer = true
		C_Timer.After(delay, SummaryRefresh)
	end
end

SummaryRefresh = function()
	summary.timer = false
	local r = Rem()
	if r and summary.registered then
		r:Refresh(SUMMARY_KEY)
	end
	-- (still up: its hold not over, or the pointer on it -- looked at again)
	if summary.registered and SummaryUp() then
		SummaryLater(1)
	end
end

function Meter.Summary()
	local r = Rem()
	local want = M.isEnabled and M.db and M.db.summary ~= false and true or false
	if want ~= summary.registered and r then
		summary.registered = want
		if want then
			r:Register(SUMMARY)
		else
			r:Unregister(SUMMARY_KEY)
		end
	end
	if want and r then
		local up = SummaryUp()
		r:Refresh(SUMMARY_KEY, S.summary ~= nil and up)
		if up then
			SummaryLater(T.SUMMARY_HOLD + 0.1)
		end
	end
end

--------------------------------------------------------------------------------
-- Events: the module's one frame
--------------------------------------------------------------------------------

local events = nil
local FIGHT_EVENTS = { "DAMAGE_METER_CURRENT_SESSION_UPDATED", "DAMAGE_METER_COMBAT_SESSION_UPDATED" }

local function FightStart()
	S.fighting, S.fightAt, S.due = true, GetTime(), false
	local foe = Ask(_G.UnitName, "target")
	local hostile = Ask(_G.UnitCanAttack, "player", "target")
	S.foe = hostile == true and Text(foe) or nil
	if summary.registered and Rem() then
		Rem():Refresh(SUMMARY_KEY)
	end
	if Meter.Bar and Meter.Bar.Fight then
		Meter.Bar.Fight(true)
	end
	if Meter.Raid and Meter.Raid.Fight then
		Meter.Raid.Fight()
	end
	LiveSoon()
end

local function FightEnd()
	S.fighting = false
	-- (the record at the next session update, else after RECORD_WAIT)
	S.due, S.tries, S.waiting = true, 0, false
	C_Timer.After(T.RECORD_WAIT, TryRecord)
	if Meter.Bar and Meter.Bar.Fight then
		Meter.Bar.Fight(false)
	end
	if S.cvarDue then
		Meter.Switches()
	end
end

local function OnEvent(_, event, a1, a2)
	if not M.isEnabled then
		-- (switched off in a fight: the game's meter back at its end)
		if event == "PLAYER_REGEN_ENABLED" and S.cvarDue then
			Meter.Switches()
			Events()
		end
		return
	end
	if event == "PLAYER_ENTERING_WORLD" then
		if a1 == true then
			-- (a new login: the last one's fights go)
			Drop(Meter.Store())
			wipe(runCache)
		elseif a2 ~= true then
			-- a dungeon or raid entered alive: a new run (a ghost's corpse
			-- run, or a /reload, keeps it)
			local key = Place()
			local ghost = Ask(_G.UnitIsDeadOrGhost, "player")
			if key ~= "world" and ghost ~= true then
				S.newRun = true
			end
		end
		if S.ready then
			Meter.Switches()
			Meter.PlaceLines()
		end
		return
	end
	if not S.ready then
		return   -- (the login's own frames: Ready comes after them)
	end
	if event == "PLAYER_REGEN_DISABLED" then
		FightStart()
	elseif event == "PLAYER_REGEN_ENABLED" then
		FightEnd()
		Meter.PlaceLines()
	elseif event == "DAMAGE_METER_CURRENT_SESSION_UPDATED" or event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" then
		if S.fighting then
			LiveSoon()
		elseif S.due then
			RecordSoon()
		end
	elseif event == "GROUP_ROSTER_UPDATE" or event == "UNIT_PET" then
		if not MelloUI.InCombat() then
			Meter.PlaceLines()
		end
	elseif event == "DAMAGE_METER_RESET" then
		LiveSoon()
	elseif event == "CVAR_UPDATE" then
		-- the game's meter switched on again (its settings) while ours holds
		-- it off: held again (out of combat)
		if a1 == CVAR.meter and not MelloUI.InCombat() then
			Meter.Switches()
		end
	end
end

Events = function()
	if not events then
		events = CreateFrame("Frame")
		Perf.SetScript(events, "OnEvent", OnEvent)
	end
	if not M.isEnabled then
		events:UnregisterAllEvents()
		if S.cvarDue then
			events:RegisterEvent("PLAYER_REGEN_ENABLED")
		end
		return
	end
	for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
		"GROUP_ROSTER_UPDATE", "DAMAGE_METER_RESET", "CVAR_UPDATE" }) do
		pcall(events.RegisterEvent, events, e)
	end
	for _, e in ipairs(FIGHT_EVENTS) do
		pcall(events.RegisterEvent, events, e)
	end
	pcall(events.RegisterUnitEvent, events, "UNIT_PET", "player")
end

--------------------------------------------------------------------------------
-- A made-up fight (/mello meter test): the summary and the History to see
--------------------------------------------------------------------------------

local SAMPLE = {
	{ n = "Fellaria", c = "MAGE", d = 2184, h = 0 },
	{ n = "Shadeleaf", c = "HUNTER", d = 1946, h = 0 },
	{ n = "Tarnok", c = "SHAMAN", d = 1402, h = 120 },
	{ n = "Brightwood", c = "PRIEST", d = 388, h = 2734 },
}

function Meter.TestFight()
	if MelloUI.InCombat() then
		MelloUI:Print(TEXT.testCombat)
		return
	end
	local dur = 42
	local _, class = Ask(_G.UnitClass, "player")
	local me = { k = MyGUID() or "me", n = Text((Ask(_G.UnitName, "player"))) or TEXT.you,
		c = Text(class), d = 2510, h = 0, me = true }
	local src = { me }
	for _, s in ipairs(SAMPLE) do
		src[#src + 1] = { k = "sample:" .. s.n, n = s.n, c = s.c, d = s.d, h = s.h }
	end
	for _, s in ipairs(src) do
		s.dps, s.hps = s.d / dur, s.h / dur
	end
	sort(src, function(a, b) return a.d > b.d end)
	local _, zoneName = Place()
	local fight = {
		at = Num((Ask(_G.time))) or 0, clock = Text((Ask(_G.date, "%H:%M"))) or "", dur = dur,
		name = "Defias Pillager", zone = zoneName, won = true, src = src,
		sp = { { n = "Mortal Strike", a = 1020 }, { n = "Auto Attack", a = 690 }, { n = "Rend", a = 412 },
			{ n = "Heroic Strike", a = 388 } },
	}
	Meter.TestKinds(fight, me, dur)
	fight.run = RunFor(zoneName)
	Record(fight)
	MelloUI:Print(TEXT.test)
end

-- (2.1.101) the made-up fight's other kinds and everyone's spells (the game's spell ids: their names and icons)
function Meter.TestKinds(fight, me, dur)
	local key = { me = me.k, Fellaria = "sample:Fellaria", Shadeleaf = "sample:Shadeleaf", Tarnok = "sample:Tarnok",
		Brightwood = "sample:Brightwood" }
	local class = { me = me.c, Fellaria = "MAGE", Shadeleaf = "HUNTER", Tarnok = "SHAMAN", Brightwood = "PRIEST" }
	local function E(who, v, t)
		return { k = key[who] or ("enemy:" .. who), n = who == "me" and me.n or who, c = class[who], v = v,
			r = v / dur, me = who == "me" or nil, t = t }
	end
	fight.kinds = {
		taken = { E("me", 1840), E("Tarnok", 1210), E("Brightwood", 980), E("Fellaria", 610), E("Shadeleaf", 420) },
		deaths = { E("Brightwood", 1, 31) },
		absorbs = { E("Brightwood", 640) },
		interrupts = { E("Fellaria", 3), E("me", 2), E("Tarnok", 1) },
		dispels = { E("Brightwood", 2) },
		avoidable = { E("me", 180), E("Tarnok", 95) },
		enemy = { E("Defias Pillager", 8430), E("Defias Looter", 2140) },
	}
	local function Sp(id, a, cr, ok, dl)
		return { id = id, a = a, r = a / dur, cr = cr, ok = ok, dl = dl }
	end
	local foe = "Defias Pillager"
	fight.spells = {
		[key.me] = { damage = { Sp(12294, 1020), Sp(6603, 690), Sp(772, 412), Sp(78, 388) },
			taken = { Sp(78, 920, foe), Sp(6603, 610, foe), Sp(133, 310, foe) }, interrupts = { Sp(6552, 2) },
			avoidable = { Sp(6343, 180, foe) } },
		[key.Fellaria] = { damage = { Sp(116, 1106), Sp(133, 604), Sp(2136, 288), Sp(5143, 126), Sp(120, 60) },
			taken = { Sp(6603, 610, foe) }, interrupts = { Sp(2139, 3) } },
		[key.Shadeleaf] = { damage = { Sp(3044, 1012), Sp(1978, 534), Sp(75, 400) }, taken = { Sp(6603, 420, foe) } },
		[key.Tarnok] = { damage = { Sp(403, 802), Sp(8042, 600) }, healing = { Sp(331, 120) },
			taken = { Sp(78, 700, foe), Sp(772, 510, foe) }, interrupts = { Sp(8042, 1) }, avoidable = { Sp(6343, 95, foe) } },
		[key.Brightwood] = { damage = { Sp(585, 388) }, healing = { Sp(2061, 1560), Sp(2054, 790), Sp(139, 384) },
			taken = { Sp(78, 412, foe, 88, true), Sp(772, 230, foe), Sp(6603, 180, foe), Sp(6343, 96, foe) },
			deaths = { Sp(78, 412, foe, 88, true), Sp(772, 230, foe), Sp(6603, 180, foe) },
			absorbs = { Sp(17, 640) }, dispels = { Sp(527, 2) } },
	}
end

-- /mello meter test
function M:SlashTest()
	Meter.TestFight()
end

-- (2.1.62, #26) /mello meter threat: the race bar's Threat with a made-up group (MeterBar.lua, Bar.ThreatTest)
M.SlashWords = {
	threat = function()
		if Meter.Bar and Meter.Bar.ThreatTest then
			Meter.Bar.ThreatTest()
		end
	end,
}

--------------------------------------------------------------------------------
-- The preview (0.17.0, Core/Preview.lua): a made-up fight that is never
-- recorded. Your numbers tick over your frame on the scene's hits; in a party
-- scene the stand-ins' numbers (Core/ConfigPreview.lua) and the race bar too;
-- after its kill the summary row shows it (a click says it is made up). Its
-- stop puts the last real fight back on every line and the summary's own
-- state back.
--------------------------------------------------------------------------------

local pv = { fight = nil, saved = nil, savedAt = nil, lines = {}, bar = {} }
local PV_ME = { dps = 48, hps = 0 }

local function ByDamage(a, b)
	return a.d > b.d
end

local function PvFight(mode)
	local P = MelloUI.Preview
	local _, class = Ask(_G.UnitClass, "player")
	local src = { { k = "preview:me", n = Text((Ask(_G.UnitName, "player"))) or TEXT.you, c = Text(class),
		rate = PV_ME.dps, hrate = PV_ME.hps, d = 0, h = 0, dps = 0, hps = 0, me = true } }
	if mode == "party" and P then
		for i, m in ipairs(P.PARTY) do
			src[#src + 1] = { k = "preview:" .. i, n = m.name, c = m.class, rate = m.dps, hrate = m.hps,
				d = 0, h = 0, dps = 0, hps = 0, party = i }
		end
	end
	return { preview = true, name = TEXT.pvFoe, zone = "", won = true, dur = 0, src = src, sp = {} }
end

-- the made-up fight after hit n: its time and every amount, best first
local function PvAt(n)
	local f = pv.fight
	local P = MelloUI.Preview
	local every = P and P.T and P.T.HIT_EVERY or 1
	f.dur = math.max(1, n * every)
	-- (the pull: nothing dealt yet, every line at its dash)
	local k = n > 0 and 1 or 0
	for _, s in ipairs(f.src) do
		s.dps, s.hps = s.rate * k, s.hrate * k
		s.d, s.h = math.floor(s.rate * f.dur * k + 0.5), math.floor(s.hrate * f.dur * k + 0.5)
	end
	sort(f.src, ByDamage)
end

-- a stand-in's tab (Core/Preview.lua's), as a party frame's (PartyLine): laid
-- on its plate at the pull
local function PvLine(i, place)
	local P = MelloUI.Preview
	local stand = P and P.StandIn and P:StandIn(i)
	if not stand then
		return nil
	end
	local line = pv.lines[i]
	if not (line and line.member == stand) then
		if line then
			line.want = false
			Tab.Show(line)
		end
		line = Tab.New(stand)
		pv.lines[i] = line
		place = true
	end
	line.want = true
	if place then
		Tab.Place(line)
	end
	return line
end

-- the numbers on every line, and the race bar's pins
local function PvShow(mode, place)
	local f = pv.fight
	for _, s in ipairs(f.src) do
		if s.me then
			if Lines.me and M.db.values ~= false then
				SetLine(Lines.me, s.dps, s.dps, s.hps)
			end
			if Lines.self and mode == "party" and S.partyOn then
				SetLine(Lines.self, s.dps, s.dps, s.hps)
			end
		elseif s.party and mode == "party" and S.partyOn then
			local line = PvLine(s.party, place)
			if line then
				SetLine(line, s.dps, s.dps, s.hps)
			end
		end
	end
	if mode == "party" and Meter.Bar and Meter.Bar.Preview then
		local list = pv.bar
		for i, s in ipairs(f.src) do
			local e = list[i] or {}
			list[i] = e
			e.name, e.classFilename = s.me and W.Tr(TEXT.you) or s.n, s.c
			e.totalAmount, e.amountPerSecond, e.isLocalPlayer = s.d, s.dps, s.me or nil
		end
		for i = #f.src + 1, #list do
			list[i] = nil
		end
		Meter.Bar.Preview(true, list)
	end
end

local function OnPreview(beat, mode, n)
	if not (M.isEnabled and S.linesOn) then
		return
	end
	if beat == "start" then
		local P = MelloUI.Preview
		if not (P and P:Plays("meter")) then
			return
		end
		pv.fight = PvFight(mode)
		pv.saved, pv.savedAt = S.summary, S.summaryAt
	elseif not pv.fight then
		return
	elseif beat == "pull" then
		PvAt(0)
		PvShow(mode, true)
	elseif beat == "hit" then
		PvAt(n)
		PvShow(mode)
	elseif beat == "kill" then
		if Meter.Bar and Meter.Bar.Preview then
			Meter.Bar.Preview(false)
		end
		S.summary, S.summaryAt = pv.fight, GetTime()
		Meter.Summary()
	elseif beat == "stop" then
		pv.fight = nil
		for _, line in pairs(pv.lines) do
			line.want = false
			Tab.Show(line)
		end
		if Meter.Bar and Meter.Bar.Preview then
			Meter.Bar.Preview(false)
		end
		S.summary, S.summaryAt = pv.saved, pv.savedAt
		pv.saved, pv.savedAt = nil, nil
		Meter.Summary()
		Meter.LinesAfter()
	end
end

--------------------------------------------------------------------------------
-- Turning it on and off
--------------------------------------------------------------------------------

local function Apply()
	local on = M.isEnabled and true or false
	if on and not S.ready then
		Events()
		return
	end
	S.linesOn = on
	S.partyOn = on and M.db and M.db.party ~= false or false
	Events()
	Meter.Switches()
	if on then
		Meter.PlaceLines()
	else
		HideLines()
		S.fighting, S.due = false, false
	end
	Meter.Summary()
	if Meter.Bar and Meter.Bar.Apply then
		Meter.Bar.Apply()
	end
	if Meter.HistoryApply then
		Meter.HistoryApply()
	end
	if Meter.Raid and Meter.Raid.Apply then
		Meter.Raid.Apply()
	end
end

local function OnEditLayout()
	if Meter.Bar and Meter.Bar.Samples then
		Meter.Bar.Samples()
	end
end

function M:OnInit(db)
	self.db = db
	-- (the preview's made-up fight: OnPreview, above)
	MelloUI:On("preview", OnPreview, "Meter: preview")
end

-- after the login's own frames (at once for a module switched on later)
local function Ready()
	if not M.isEnabled then
		return
	end
	S.ready = true
	S.fighting = MelloUI.InCombat() and true or false
	Apply()
end

-- (0.19.8) switched on after the login's PLAYER_ENTERING_WORLD (Core's
-- start-up pass over the login's first frames): that event as it came
function M:OnLoginWorld(...)
	MelloUI:ReplayWorld(events, ...)
end

function M:OnEnable(db)
	self.db = db
	MelloUI:On("palette", Repaint, OWNER)
	MelloUI:On("editlayout", OnEditLayout, OWNER)
	-- (fr-10) the party's tabs laid again as the frames' look, their flip or your party frame change
	MelloUI:On("setting", OnSetting, OWNER)
	MelloUI:On("skin", PlaceSoon, OWNER)
	MelloUI:On("partyart", PlaceSoon, OWNER)
	MelloUI:On("groupframes", OnGroupFrames, OWNER)
	-- (fr-12) Edit Layout's box over your player frame takes in your tab
	MelloUI:On("mover", Tab.OnMover, OWNER)
	Tab.OnMover("registered", MelloUI:MoverEntry(_G.PlayerFrame))
	-- (fr-17) the player frame of ours come or gone: your tab laid on the one that stands now
	MelloUI:On("units", PlaceSoon, OWNER)
	-- (the events now: the login's PLAYER_ENTERING_WORLD drops the last
	-- login's fights; the rest waits for Ready)
	Events()
	MelloUI:AfterLogin(Ready, "Damage Meter: ready")
end

function M:OnDisable()
	MelloUI:Off(OWNER)
	Apply()   -- (the game's meter back as it was)
end

-- (fr-10; Group Frames' party plate, MelloUI_GroupFrames/GroupHeaders.lua GameFootprint) how far the party's values
-- reach past a party frame's side, in its units: its tab while Party Values is on, else 0 -- at the plate's end (a
-- picture's plate ends there too: 118), or (fr-12) past the painted skin's bars while it draws the party frames
-- (Tab.Place's band, OLD_X past the frame: 56; asked as Tab.Place asks it, Unit Frames' M:PlateCut on a member)
function M:PartyReach()
	if not (self.isEnabled and self.db and self.db.party ~= false) then
		return 0
	end
	local host, uf, member = Tab.HOST.party, MelloUI:GetModule("UnitFrames"), MemberFrame(1)
	local painted = false
	if member and uf and uf.PlateCut then
		local ok, tex, covered = pcall(uf.PlateCut, uf, member)
		painted = ok and not tex and covered and true or false
	end
	return (painted and host.painted or host.x) + T.TAB_W - T.PIC_W
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	if key == "values" or key == "party" then
		Apply()
	elseif key == "raid" then
		if Meter.Raid and Meter.Raid.Apply then
			Meter.Raid.Apply()
		end
	elseif key == "summary" then
		Meter.Summary()
	elseif key == "historySize" then
		local fights = Meter.Fights()
		local cap = Num(value) or T.HISTORY
		while #fights > cap do
			tremove(fights, 1)
		end
		wipe(runCache)
		MelloUI:Fire("meter", "clear")
	elseif key == "bar" or key == "raceShows" or key == "raceDps" or key == "raceHps" or key == "raceThreat" or key == "pins" or key == "barWidth" or key == "railHeight" then
		if Meter.Bar and Meter.Bar.Apply then
			Meter.Bar.Apply()
		end
	elseif key == "history" then
		if Meter.HistoryApply then
			Meter.HistoryApply()
		end
	end
end
