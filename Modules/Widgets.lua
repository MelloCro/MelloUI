--------------------------------------------------------------------------------
-- MelloUI - Widgets (0.16.0)
--
-- The widget column's users besides Voice Over, and three more reminders by
-- the portrait (the user, 2026-09-29: "all 12 look awesome", each in the
-- picked look; docs/plans/next-update-refs/widget_ideas.jpg). Every one is
-- ONE spec on the widget (Core/Reminders.lua, MelloUI.Reminders:Register):
-- no window, frame or look of its own. In the column (column = true):
--   Loot Rolls      a roll waiting (START_LOOT_ROLL): the item in its quality
--                   colour, the ring the roll's time, Need / Greed / Pass
--                   (RollOnLoot); (2.1.53) up to four rolls at once, a row
--                   each, the count on the last the rolls waiting past them;
--                   its tooltip who has rolled so far (the loot history). The
--                   game's own roll windows stay (a faded one would still take
--                   clicks)
--   Corpse Run      a ghost: how far the body is and which way, the ring the
--                   corpse recovery delay; a click shows the way (Route)
--   Timed Quests    a quest with a time limit (C_QuestLog.GetQuestTimers): the
--                   ring its whole time (GetTimeAllowed)
--   Summons         Accept / Decline (C_SummonInfo), the ring its time left
--   Resurrect       an offer: Accept / Decline, the ring the game dialog's
--                   own time (the recovery delay + 60 s)
--   Ready Checks    the leader's check and its ring; the answer is the game's
--                   box (ConfirmReadyCheck is not ours to call)
--   Whispers        the Chat module's whisper popups tell it (its bus event
--                   'whisper': no second listener): the sender in their class
--                   colour, the last line when it is plain, the unread count,
--                   Reply opens their popup
--   Hunter Pet      a pet that is not happy: its face, the ring its
--                   happiness, Feed Pet (a secure button, out of combat)
--   Auction House   outbid, sold and won (the system messages): the list in a
--                   tray, a click the way to the nearest mailbox
--   Crafting        a batch (C_TradeSkillUI.CraftRecipe, post-hooked):
--                   "Crafting 12 of 20", the ring each item's cast, Stop
--   Profession      a cooldown ready again (Transmute, Mooncloth, the Salt
--   Cooldowns       Shaker): read while the profession is open, the ready
--                   time kept per character, told once it has passed
--   Quest Items     (0.17.0) in a quest's objective area with its item in the
--                   bags: the item, the ring the objective's progress, the
--                   count carried; a click on the face uses it (out of combat)
--   Healer Drinking (0.17.0) for the group's tank between pulls: a healer
--                   drinking (their Drink buff; party mana is secret here)
--   Rare Alert      (0.18.5) a rare or rare elite spotted nearby (the
--                   minimap's rare mark, a plate, the target, the mouse): its
--                   3D face, the rare crest, how far and which way, a bright
--                   pulse and the user's sound as it comes up; a click on the
--                   face targets it, Lead Me There routes to it
-- By the portrait (the reminders as they are):
--   Bags Almost Full    free slots at or under Free Slots; a click: the way
--                       to the nearest vendor
--   Talent Points       points to spend
--   Well Fed Ending     the buff's last two minutes (read out of combat)
--   Weapon Buffs        (0.17.0) a poison, an oil or a stone run out on a
--                       weapon, or its last two minutes, while you carry one;
--                       (2.1.105) a shaman's imbue too, while you know it
--   Your Buffs          (0.17.0) a buff of yours missing on you
--   Your Buffs On The Group   (0.17.0) your group buffs missing on the others
--   Tracking            (2.1.104, off at first) none of the trackings picked
--                       is on (Find Minerals, Find Herbs ...); a click: on
--   Gear Enchants       (2.1.105, off at first) an item worn without the
--                       enchant set for its slot (Which Enchants)
-- The column's order and fold (user, 2026-09-30; Core/Reminders.lua's
-- `priority` and `combat`): "now" -- loot rolls, summons, resurrect offers,
-- ready checks -- always show, right above Voice Over; the others ongoing,
-- but whispers, the auction house and profession cooldowns "wait" (the first
-- to fold past Most Widgets Shown) and, with Feed Pet and Crafting, fold
-- while in combat and come back after it.
-- Each has its switch on Quality of Life's Widgets tab, those by the portrait
-- on its Reminders tab (2.1.105, the user: "all of it under 1 category"). Nothing is made
-- or read at login: one event frame with the first OnEnable, only the
-- switched-on uses' events, and the widget builds nothing before a row or a
-- reminder comes up. Secret-safe: a secret value leaves the state as it was.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Widgets")
local C_Timer = Perf.C_Timer

local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number
local Text = MelloUI.Safe.Text
local pcall, type, floor = pcall, type, math.floor
-- (the game's namespaces this file asks, looked up once)
local C_Spell, C_Loot, C_SummonInfo, C_UnitAuras = _G.C_Spell, _G.C_Loot, _G.C_SummonInfo, _G.C_UnitAuras

local M = MelloUI:RegisterModule("Widgets", {
	title = "Widgets",
	desc = "Small live widgets in one column (loot rolls, summons, ready checks, whispers and more), and reminders by your portrait.",
	icon = "Interface\\Icons\\INV_Misc_PocketWatch_01",
	flavour = "What needs you now, in one small column.",
	-- (no group: its rows sit on the Reminders page's Widgets tab, Core/ConfigLayout.lua)
	-- each character's profession cooldowns (cd_<GUID>): never in a profile; (2.1.43) RareScanner's alert button
	-- switched off once here (Core/RareScannerLook.lua); (2.1.114) each character's own reminder picks (mine_<its
	-- key>_<field>: M.Mine below)
	keep = { "^cd_", "rareScannerAlertOff", "^mine_" },
	enabledByDefault = true,
	defaults = {
		loot = true, corpse = true, timed = true, summon = true, resurrect = true, ready = true, threat = true, whisper = true,
		pet = true, auction = true, craft = true, cooldown = true, questItem = true, healer = true,
		rare = true, rareSound = true,
		bags = true, bagsAt = 2, talents = true, wellfed = true,
		weapon = true, buffs = true, groupBuffs = true,
		tracking = false,   -- (2.1.104: off at first, the user's word)
		enchants = false,   -- (2.1.105: off at first, as new reminders are)
		enchantMarks = true,   -- (2.1.114: on from the start, the user's pick; a cog on each gear slot until its enchant is picked)
	},
	options = {
		{ type = "header", name = "In The Column" },
		{ type = "toggle", key = "loot", name = "Loot Rolls",
		  desc = "Group loot rolls, with Need, Greed and Pass." },
		{ type = "toggle", key = "corpse", name = "Corpse Run",
		  desc = "As a ghost: how far your body is. Click for the way there." },
		{ type = "toggle", key = "timed", name = "Timed Quests",
		  desc = "Timed quests and the time left." },
		{ type = "toggle", key = "summon", name = "Summons",
		  desc = "Summons, with Accept and Decline." },
		{ type = "toggle", key = "resurrect", name = "Resurrect Offers",
		  desc = "Resurrect offers, with Accept and Decline." },
		{ type = "toggle", key = "ready", name = "Ready Checks",
		  desc = "Ready checks, with Ready and Not Ready." },
		{ type = "toggle", key = "threat", name = "Threat",
		  desc = "In group fights, a warning when you are close to pulling or have aggro." },
		{ type = "toggle", key = "whisper", name = "Whispers",
		  desc = "New whispers. Reply opens the whisper window. Needs the Whisper Popup Window." },
		{ type = "toggle", key = "pet", name = "Hunter Pet",
		  desc = "Your hunter pet is unhappy, with Feed Pet." },
		{ type = "toggle", key = "auction", name = "Auction House",
		  desc = "Outbid, sold, won and expired auctions." },
		{ type = "toggle", key = "craft", name = "Crafting",
		  desc = "Crafting progress, with Stop." },
		{ type = "toggle", key = "cooldown", name = "Profession Cooldowns",
		  desc = "A profession cooldown is ready again." },
		{ type = "toggle", key = "questItem", name = "Quest Items",
		  desc = "In a quest's area, the quest's item. Click to use it." },
		{ type = "toggle", key = "healer", name = "Healer Drinking",
		  desc = "When you tank: a healer is drinking, so wait before the next pull." },
		{ type = "toggle", key = "rare", name = "Rare Alert",
		  desc = "A rare nearby, with its distance. Click to target it." },
		{ type = "toggle", key = "rareSound", parent = "rare", name = "Rare Alert Sound",
		  desc = "A sound when a rare is spotted." },
		{ type = "header", name = "By The Portrait" },
		{ type = "toggle", key = "bags", name = "Bags Almost Full",
		  desc = "Your bags are almost full. Click for the way to the nearest vendor." },
		{ type = "slider", key = "bagsAt", parent = "bags", name = "Free Slots", min = 0, max = 10, step = 1,
		  desc = "Reminds you when this many free bag slots or fewer are left." },
		{ type = "toggle", key = "talents", name = "Talent Points",
		  desc = "You have talent points to spend." },
		{ type = "toggle", key = "wellfed", name = "Well Fed Ending",
		  desc = "Well Fed has two minutes left." },
		-- (2.1.105; the user: "Make sure to also include sharpening stones, enchants etc") a shaman's weapon imbues too,
		-- under a plainer name
		{ type = "toggle", key = "weapon", name = "Weapon Buffs",
		  desc = "A sharpening stone, weightstone, oil, poison or a shaman's weapon imbue on your weapon has run out or is ending. Click to put it back on." },
		{ type = "toggle", key = "buffs", name = "Your Buffs",
		  desc = "One of your own buffs is missing on you. Click to cast it." },
		{ type = "toggle", key = "groupBuffs", name = "Your Buffs On The Group",
		  desc = "Group members are missing a buff you can cast. Click to cast it on them." },
		-- (2.1.28; Emghey in feature-requests: "It would be great to be able to pick which buffs you receive reminders
		-- about"; the user's pick B of BuildData/output/buff_picks_sketch) your class's buffs, each with a switch for the
		-- reminder on you and, a buff for the others, one for the group (the module itself: M is not known here yet)
		{ type = "canvas", key = "buffPicks", name = "Which Buffs",
		  heightAt = function()
			return MelloUI:GetModule("Widgets").BuffPicks.Height()
		  end,
		  search = "buffs reminder pick choose which single fortitude intellect mark wild inner fire armor spirit group",
		  desc = "Your class's buffs, each with a switch for its reminder on you and one for the group. All on at first.",
		  build = function(canvas)
			MelloUI:GetModule("Widgets").BuffPicks.Build(canvas)
		  end },
		-- (2.1.106; the user: "give the people the option to pick and choose which buffs they want to get notified not
		-- having ... Scrolls, elixirs oils, food") buffs typed by name -- or by the item that gives one --, watched by
		-- Your Buffs with the class's own
		{ type = "canvas", key = "buffNames", name = "Buffs By Name",
		  heightAt = function()
			return MelloUI:GetModule("Widgets").BuffNames.Height()
		  end,
		  search = "buff buffs name spell id typed custom own add scroll elixir flask food potion consumable item rank missing well fed oil stone poison weapon main off hand dual wield",
		  desc = "Type a buff, or an item that gives one such as a scroll, an elixir or food, for Your Buffs to watch too. Every rank counts. An item is reminded while you carry one, and a click uses it. For a weapon's oil, stone or poison, pick the hand it goes on. Up to 50.",
		  build = function(canvas)
			MelloUI:GetModule("Widgets").BuffNames.Build(canvas)
		  end },
		-- (2.1.104; the user: "people need more options to track for example missing professions skills like Find
		-- Minerals, Find Herbs etc, off by default but the option should be there")
		{ type = "toggle", key = "tracking", name = "Tracking",
		  desc = "None of the trackings you picked is on, as Find Minerals or Find Herbs. Click to turn it on." },
		{ type = "canvas", key = "trackPicks", name = "Which Tracking",
		  heightAt = function()
			return MelloUI:GetModule("Widgets").Tracking.Height()
		  end,
		  search = "tracking track find minerals herbs fish treasure beasts humanoids sense undead demons",
		  desc = "What your character can track, each with a switch. One of the picked ones on is enough. The gathering ones on at first.",
		  build = function(canvas)
			MelloUI:GetModule("Widgets").Tracking.Build(canvas)
		  end },
		-- (2.1.105; the user: "we need a option for people to manually type either the name or Spell ID to track
		-- something in the reminder") a tracking typed by its name or spell ID, watched with the picked ones
		{ type = "canvas", key = "trackNames", name = "Track By Name",
		  heightAt = function()
			return MelloUI:GetModule("Widgets").Tracking.NamesHeight()
		  end,
		  search = "tracking track name spell id typed custom own add find treasure",
		  desc = "Type a tracking's name (or its spell ID) for the reminder to watch with the ones picked above, such as one the list does not show.",
		  build = function(canvas)
			MelloUI:GetModule("Widgets").Tracking.BuildNames(canvas)
		  end },
		-- (2.1.105; the user: "where people can select a gear slot and set a enchant that they want to have on that slot,
		-- when its missing, it shows the reminder") off at first
		{ type = "toggle", key = "enchants", name = "Gear Enchants",
		  desc = "An item you wear is missing the enchant you set for its slot in Which Enchants." },
		-- (2.1.114; the user's picks "A, look 1, on" of enchant_marks_sketch) the same picks on the character window
		{ type = "toggle", key = "enchantMarks", name = "Enchant Marks",
		  desc = "On the character window, a mark on each gear slot an enchant goes on: a cog until you pick its enchant, then a tick while the enchant is on and a cross while it is missing. Click a mark to pick or change that slot's enchant." },
		{ type = "canvas", key = "enchantPicks", name = "Which Enchants",
		  heightAt = function()
			return MelloUI:GetModule("Widgets").Gear.Height()
		  end,
		  search = "enchant enchants gear slot missing head shoulder cloak back chest bracer wrist gloves hands legs boots feet weapon shield scope arcanum",
		  desc = "Each gear slot with the enchant it should have: any enchant, or one you pick. Not checked at first.",
		  build = function(canvas)
			MelloUI:GetModule("Widgets").Gear.Build(canvas)
		  end },
	},
})

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

-- f(...)'s first four results, or nil when f is not a function or raised
local function Ask(f, ...)
	if type(f) ~= "function" then
		return nil
	end
	local ok, a, b, c, d = pcall(f, ...)
	if not ok then
		return nil
	end
	return a, b, c, d
end

-- (2.1.0; the user, 2026-10-31: "Polestar takes priority") the uses another addon does too, off while it does
-- (MelloUI.Overlaps: Polestar's death helper, its rare alerts)
local OVERLAP = { corpse = "corpse", rare = "rare", rareSound = "rare" }

local function On(key)
	if not (M.isEnabled and M.db ~= nil and M.db[key] == true) then
		return false
	end
	local job, O = OVERLAP[key], MelloUI.Overlaps
	return not (job and O and O.By(job))
end

local function Rem()
	local r = MelloUI.Reminders
	return type(r) == "table" and type(r.Register) == "function" and r or nil
end

--------------------------------------------------------------------------------
-- This character's own picks (2.1.114; the user, 2026-12-03, of one character's Buffs By Name and Which Enchants seen
-- on another: "the reminders, they need to be character Specific"). What a character picks or types for its reminders
-- -- Which Buffs, Buffs By Name, Which Tracking, Track By Name, Which Enchants -- is that character's: kept under a key
-- of its own (mine_<its GUID's letters and digits>_<field>, personal: `keep`), so no profile carries it, a profile
-- loaded leaves it as it is, and a new character starts with none (its profile is a copy of the last one used: it
-- used to get that character's lists with it). The reminders' switches stay settings as any other.
--   M.Mine.Get(field) -> its table, or nil     M.Mine.Set(field, value)   written and told (the settings bus)
-- A list from before this (the profile's own `field`) becomes this character's at its first login with this, once per
-- character -- never for a character new at that login (MelloUI.characterNewAtLogin: its settings are another's copy)
-- -- and is no setting from then on: one a profile loaded later brings is dropped (Mine.Sweep: at the module's start,
-- and at a read that still finds one).
-- (No local of its own: the file is near Lua's 200.)
--------------------------------------------------------------------------------
M.Mine = { FIELDS = { "buffOff", "groupBuffOff", "buffNames", "trackPick", "trackNames", "gearEnchants" },
	keys = {},     -- [field] = this character's key for it (made once)
	loose = {} }   -- the picks of a session whose character cannot be read: never saved

-- this character's key for a field (nil: the character unreadable now)
function M.Mine.Key(field)
	local keys = M.Mine.keys
	local key = keys[field]
	if key == nil then
		local who = MelloUI.CharacterKey and MelloUI.CharacterKey()
		if not who then
			return nil
		end
		key = "mine_" .. who .. "_" .. field
		keys[field] = key
	end
	return key
end

-- the lists from before: this character's once (see above), and out of the settings
function M.Mine.Sweep(db)
	local Mine = M.Mine
	local seen = Mine.Key("seen")
	if not (db and seen) then
		return
	end
	local take = not db[seen] and not MelloUI.characterNewAtLogin
	db[seen] = true
	for i = 1, #Mine.FIELDS do
		local field = Mine.FIELDS[i]
		local old = db[field]
		if old ~= nil then
			local key = Mine.Key(field)
			if take and type(old) == "table" and db[key] == nil then
				db[key] = old
			end
			db[field] = nil
		end
	end
end

function M.Mine.Get(field)
	local Mine, db = M.Mine, M.db
	local key = Mine.Key(field)
	if not (db and key) then
		return Mine.loose[field]
	end
	if db[field] ~= nil or not db[Mine.Key("seen")] then
		Mine.Sweep(db)
	end
	local t = db[key]
	return type(t) == "table" and t or nil
end

function M.Mine.Set(field, value)
	local Mine = M.Mine
	local key = Mine.Key(field)
	if not (M.db and key) then
		Mine.loose[field] = value
		if M.isEnabled then
			M:OnSettingChanged(field, value, M.db)
		end
		return
	end
	Mine.Get(field)   -- (the lists from before taken first: a write is never one of them back)
	MelloUI:NotifySettingChanged("Widgets", key, value)
end

local state = { registered = false, frame = nil }

-- a use's row or reminder looked at again on the next frame; raise: a new
-- moment of it (a Not now until then is over)
local function Refresh(key, raise)
	local r = Rem()
	if r and state.registered then
		r:Refresh(key, raise)
	end
end

local function Clock(secs)
	local r = Rem()
	return r and r.Clock and r.Clock(secs) or tostring(floor(secs + 0.5))
end

local function Services()
	local s = MelloUI:GetModule("Services")
	return (type(s) == "table" and type(s.GoTo) == "function") and s or nil
end

local function Route()
	local r = MelloUI.Route
	return type(r) == "table" and r or nil
end

-- "ffRRGGBB" (a class colour's hex) -> r, g, b
local function HexColour(hex)
	if type(hex) ~= "string" or Secret(hex) then
		return nil
	end
	local r, g, b = hex:match("^%x%x(%x%x)(%x%x)(%x%x)$")
	if not r then
		return nil
	end
	return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

local function Spell(id, fallback)
	local name
	if C_Spell and C_Spell.GetSpellName then
		name = Text(Ask(C_Spell.GetSpellName, id))
	end
	if not name and _G.GetSpellInfo then
		name = Text((Ask(_G.GetSpellInfo, id)))
	end
	return name or fallback
end

local function SpellIcon(id)
	if C_Spell and C_Spell.GetSpellTexture then
		local t = Ask(C_Spell.GetSpellTexture, id)
		if not Secret(t) and t then
			return t
		end
	end
	return nil
end

local TEXT = {
	-- (0.18.5) the Rare Alert
	rareLabel = "Rare Alert", rare = "Rare", rareElite = "Rare Elite", rareLine = "%s \194\183 %s",
	rareFar = "%s to the %s", rareNear = "nearby", rareHint = "Click its face: target it",
	rareWay = "Lead Me There", rareWayDesc = "Route to where the minimap shows it.",
	rareDismiss = "Dismiss", rareDismissDesc = "Until another rare comes up.",
	rareSample = "Ghost Howl", rareTest = "Rare Alert test: %s as a rare, for a minute.",
	rareTestOff = "Rare Alert is off (Reminders > Widgets).",
	loot = "Loot Rolls", lootLine = "Roll before the ring runs out", lootMine = "On your list: roll Need", need = "Need", needDesc = "Roll for it as Need.",
	greed = "Greed", greedDesc = "Roll for it as Greed.", pass = "Pass", passDesc = "Pass on it.",
	rolls = "Rolls", rollsOf = "%d of %d", rollsDeciding = "Deciding", rollsYou = "(you)", rollsMore = "+%d more",
	rollsPassed = "%d passed", rollsWaiting = "%d still deciding",
	corpse = "Your corpse", corpseLabel = "Corpse Run", corpseFar = "%s, to the %s", corpseNear = "Your body is near",
	corpseLine = "Go back to your body", way = "Show the way", wayCorpse = "The arrow points at your corpse.",
	corpseRes = "Resurrect", corpseResDesc = "Come back to life here.", corpseReady = "Resurrect now",
	corpseUnknown = "Your body's place is not known here yet.", corpseNoWay = "No way to your body from here.",
	ready_ = "Ready", timedLabel = "Timed Quests", timedLine = "Timed quest",
	summonLabel = "Summons", summons = "%s summons you", summonLine = "to %s", someone = "Someone",
	accept = "Accept", decline = "Decline", summonAccept = "Go to %s.", summonDecline = "Stay where you are.",
	resLabel = "Resurrect Offers", resKind = "Resurrect", resurrects = "%s resurrects you", resLine = "Accept to come back here",
	resAccept = "Come back where you died.", resDecline = "Stay dead for now.",
	readyLabel = "Ready Checks", readyTitle = "Ready check", readyLine = "from %s", readyHint = "Click: Ready. Point at it for Not Ready.",
	readyYes = "Ready", readyYesDesc = "Tell the group you are ready.", readyNo = "Not Ready",
	readyNoDesc = "Tell the group you are not ready yet.",
	threatLabel = "Threat", threatHint = "Point at it: the group's threat on your target", threatOf = "%d%% of %s's threat",
	threatPct = "%d%% of the pull", threatClose = "Close to pulling", threatOnYou = "It is attacking you",
	threatEase = "Ease off", threatAggro = "Aggro", threatLoose = "%d mobs not on you", threatLooseOne = "1 mob not on you",
	threatOn = "%s \226\134\146 %s", threatList = "Threat", threatListDesc = "The group's threat on your target.",
	threatTank = "%s (tank)", threatYou = "You", threatFoot = "On %s", threatNone = "Nobody on its list yet",
	whisperLabel = "Whispers", whisperKind = "Whisper", whisperNew = "New whisper", reply = "Reply", replyDesc = "Opens their whisper window.",
	petLabel = "Hunter Pet", petTitle = "%s, your pet", petContent = "Content: feed it soon", petUnhappy = "Unhappy: feed it now",
	feed = "Feed Pet", feedDesc = "Then click a food in your bags that your pet eats.",
	auctionLabel = "Auction House", outbid = "Outbid: %s", sold = "Sold: %s", won = "Won: %s", expired = "Expired: %s",
	anItem = "an item", auctionFoot = "Click one: the way to a mailbox",
	auctionHint = "Click: the way to the nearest mailbox",
	craftLabel = "Crafting", crafting = "Crafting %d of %d", craftLeft = "%s left", stop = "Stop", stopDesc = "Stops after this one.",
	cdLabel = "Profession Cooldowns", cdKind = "Cooldown", cdReady = "%s ready", cdLine = "%s: the cooldown is over", cdLineItem = "The cooldown is over",
	bagsLabel = "Bags Almost Full", bags = "Bags: %d free slots", bagsOne = "Bags: 1 free slot", bagsFull = "Bags: full",
	bagsHint = "Click: the way to the nearest vendor",
	talentsLabel = "Talent Points", talents = "Talent points: %d to spend", talentsHint = "Open your talents to spend them.",
	wellfedLabel = "Well Fed", wellfed = "Well Fed ends in %s", wellfedHint = "Eat something to keep it.",
	weaponLabel = "Weapon", mainHand = "Main hand", offHand = "Off hand", weaponOut = "%s: %s ran out",
	weaponLeft = "%s: %s, %s left", weaponHint = "Click: put it back on.", anEnchant = "its enchant",
	weaponMissing = "%s: %s is missing",   -- (2.1.106: an oil typed in Buffs By Name, not on the weapon yet)
	buffsLabel = "Your Buffs", buffOne = "%s is missing", buffTwo = "%s and %s are missing",
	buffMany = "%d of your buffs are missing", buffsHint = "Click: cast it.", buffsDied = "Since you died.",
	groupLabel = "Your Buffs On The Group", groupOne = "%s is without your %s", groupMany = "%d without your %s",
	groupAll = "%d without your buffs", groupList = "%s: %s", groupMore = "%s and %d more",
	groupHint = "Click: cast it on them, one by one.",
	-- (2.1.104) Tracking
	trackLabel = "Tracking", trackOne = "%s is off", trackTwo = "%s and %s are off", trackMany = "Your tracking is off",
	trackHint = "Click: turn it on.", trackNone = "Nothing to track yet: learn a gathering skill or a tracking.",
	-- (2.1.105, Track By Name: W.SpellList's words, as Personal Display's)
	trackAddLabel = "Add by name", trackAddTip = "a tracking spell you know", trackAddHint = "Spell name or ID",
	trackAdd = "+ Add", trackRemove = "Remove", trackNamed = "by its name",
	trackUnknown = "not a tracking you know. For a buff, use Buffs By Name.",   -- (2.1.106)
	-- (2.1.106, Buffs By Name: the box's words, each row's line, why a typed one was not taken)
	namedAddLabel = "Add by name", namedAddTip = "a buff, or an item you carry that gives one",
	namedAddHint = "Buff, item or spell ID",
	namedItem = "the buff %s, any rank, while you carry one", namedSpell = "the buff %s, any rank",
	namedItemSlot = "the buff %s, any rank, while you carry one and no other %s buff is on",
	namedSpellSlot = "the buff %s, any rank, while no other %s buff is on",
	namedName = "no item of this name in your bags: watched as a buff's name",
	namedHand = "on your weapon, while you carry one (Weapon Buffs)", bothHands = "Both hands",
	namedHave = "That one is in the list already.", namedFull = "The list is full: %d at most.",
	namedNoBuff = "That item puts no buff on you.", namedNoSpell = "No spell has that ID.",
	-- (2.1.105, Gear Enchants)
	gearLabel = "Enchants", gearNone = "%s: no enchant", gearWrong = "%s: %s missing", gearMany = "%d items miss their enchant",
	gearHint = "Put the enchant back on, or ask an enchanter.", gearOff = "Not checked", gearAny = "Any enchant",
	gearNow = "Now: %s", gearNowNone = "Now: no enchant", gearNowEmpty = "Nothing worn there", gearThis = "The one on it now",
	gearUnknown = "an enchant",
	-- (2.1.114, Enchant Marks: a mark's tooltip on the character window)
	markApplied = "Applied: %s", markClick = "Click: pick this slot's enchant.",
	markSettings = "Right-click: the reminder settings.",
	-- (2.1.28) Which Buffs' rows
	picksYou = "You", picksGroup = "Group", picksOr = "or %s", picksNone = "Your class has no buffs these reminders check.",
	qiLabel = "Quest Items", qiUse = "Click to use", qiHint = "Click: use it.", qiBags = "%d in your bags",
	qiFor = "For %s",
	healerLabel = "Healer Drinking", healerKind = "Healer", healerOne = "%s is drinking", healerTwo = "%s and %s are drinking",
	healerMany = "%d healers are drinking", healerLine = "Wait for them before the next pull",
	healerWhy = "The game keeps party mana hidden from addons: this shows while they drink.",
	-- the preview's samples (Core/Preview.lua)
	pvQiName = "Bundle of Kindling", pvQiLine = "3 of 8 gathered", pvLootName = "Militia Shortsword",
	pvClick = "A preview: nothing happens.", pvGroupWho = "Tarnok",
	DIRS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" },
}
M.TEXT = TEXT
-- a TEXT line in the language in use, translated before it is filled in ("%s, to the %s"); a name, a quest's title
-- or an item as it is (MelloUI.Widgets.Tr; on M, not a new file local)
function M.Tr(s)
	local W = MelloUI.Widgets
	return W and W.Tr and W.Tr(s) or s
end
-- string.format of a TEXT template in the language in use, its string arguments looked up too (Lang.F: "Main hand", a
-- direction; a name or an item the table lacks as it is)
function M.F(fmt, ...)
	M.Tr(fmt)   -- (the language's table loaded first)
	local Lang = MelloUI.Lang
	if Lang and Lang.F then
		return Lang.F(fmt, ...)
	end
	return string.format(fmt, ...)
end

--------------------------------------------------------------------------------
-- Loot rolls
--------------------------------------------------------------------------------

local loot = { rolls = {}, n = 0 }   -- rolls[1..n] = { id, startAt, total }, the soonest to end first

-- (2.1.53; the user, 2026-11-15: "i want to see more roll widgets at the same time", pick A of Loot Roll Picks, fixed
-- at 4) up to loot.ROWS rolls in the column at once, each its own row. Slot i holds one roll's ID for as long as that
-- roll waits, so a roll answered or over takes only its own row away and the others stay where they are. A roll past
-- the fourth waits for a slot (the count on the last row says how many); a slot let go takes the next roll loot.REST
-- later, so its row goes out and a new one comes in instead of the item changing in place. Four loot rows are "now"
-- rows, so the column's cap folds the other widgets into "+N more" until the rolls are done (Core/Reminders.lua).
-- (its constants and state on `loot`: the file is near Lua's 200 locals)
loot.ROWS, loot.REST, loot.KEYS = 4, 0.6, { "loot", "loot2", "loot3", "loot4" }
loot.slots = {}       -- slots[i] = the roll ID slot i shows, or nil
loot.restUntil = {}   -- restUntil[i] = the GetTime() before which slot i takes no new roll
loot.fresh = {}       -- fresh[i] = true: slot i took a roll since it was last refreshed (a new moment: raised)

local function LootFind(id)
	for i = 1, loot.n do
		if loot.rolls[i].id == id then
			return i
		end
	end
	return nil
end

local function LootDrop(id)
	local i = LootFind(id)
	if not i then
		return
	end
	table.remove(loot.rolls, i)
	loot.n = loot.n - 1
end

local function SoonerRoll(a, b)
	return a.startAt + a.total < b.startAt + b.total
end

-- a roll added (its whole time from the event, what is left asked)
local function LootAdd(id, rollTime)
	id = Num(id)
	if not id or LootFind(id) then
		return
	end
	local total = Num(rollTime)
	total = total and total / 1000 or nil
	local left = Num((Ask(_G.GetLootRollTimeLeft, id)))
	left = left and left / 1000 or total
	if not total and C_Loot and C_Loot.GetLootRollDuration then
		total = Num((Ask(C_Loot.GetLootRollDuration, id)))
		total = total and total / 1000 or nil
	end
	total = total or left or 60
	left = left or total
	loot.n = loot.n + 1
	loot.rolls[loot.n] = { id = id, startAt = GetTime() - (total - left), total = total }
	table.sort(loot.rolls, SoonerRoll)
end

-- the rolls the game has now (a login or a reload in a group)
local function LootRead()
	loot.n = 0
	wipe(loot.rolls)
	local ids = Ask(_G.GetActiveLootRollIDs)
	if type(ids) ~= "table" then
		return
	end
	for i = 1, #ids do
		LootAdd(ids[i], nil)
	end
end

-- the roll slot i shows (nil: none, or its roll gone)
local function SlotRoll(i)
	local id = loot.slots[i]
	local j = id and LootFind(id)
	return j and loot.rolls[j] or nil
end

-- the slots matched to the rolls: a roll gone lets its slot go (resting loot.REST), a roll not shown takes the lowest
-- free slot, the soonest to end first. True while a roll waits for a resting slot.
local function LootSlots()
	local now = GetTime()
	for i = 1, loot.ROWS do
		local id = loot.slots[i]
		if id and not LootFind(id) then
			loot.slots[i] = nil
			loot.restUntil[i] = now + loot.REST
		end
	end
	local waiting = false
	for j = 1, loot.n do
		local id, held = loot.rolls[j].id, false
		for i = 1, loot.ROWS do
			if loot.slots[i] == id then
				held = true
				break
			end
		end
		if not held then
			local free, resting = nil, false
			for i = 1, loot.ROWS do
				if not loot.slots[i] then
					if (loot.restUntil[i] or 0) <= now then
						free = i
						break
					end
					resting = true
				end
			end
			if free then
				loot.slots[free], loot.fresh[free] = id, true
			elseif resting then
				waiting = true
			end
		end
	end
	return waiting
end

-- every loot row looked at again (raise: a new moment for all of them; a slot that took a roll is one anyway), and a
-- roll waiting for a resting slot given it once the slot has rested
local RefreshLoot
loot.timer = false
function loot.Rested()
	loot.timer = false
	RefreshLoot()
end
RefreshLoot = function(raise)
	local waiting = LootSlots()
	for i = 1, loot.ROWS do
		local fresh = loot.fresh[i]
		loot.fresh[i] = nil
		Refresh(loot.KEYS[i], raise or fresh)
	end
	if waiting and not loot.timer then
		loot.timer = true
		C_Timer.After(loot.REST + 0.05, loot.Rested)
	end
end

-- the rolls waiting past the four rows, and the slot of the last row shown (where its count goes)
local function LootWaiting()
	local held, last = 0, nil
	for i = 1, loot.ROWS do
		if SlotRoll(i) then
			held, last = held + 1, i
		end
	end
	return loot.n - held, last
end

local function LootInfo(r)
	if not r then
		return nil
	end
	-- (all seven results: Ask keeps four)
	local fn = _G.GetLootRollItemInfo
	if type(fn) ~= "function" then
		return r
	end
	local ok, texture, name, count, quality, _, canNeed, canGreed = pcall(fn, r.id)
	if not ok then
		return r
	end
	return r, texture, name, count, quality, canNeed, canGreed
end

-- (1.2.0, the user's pick B of journal_loot_trip) the roll's item on your Dungeon Info list (MelloUI_DungeonInfo): its
-- row marked -- the star on the item, the sun rays as it comes, the rim lit -- its line saying so, Need out and lit
local function LootMine(r)
	local J = rawget(MelloUI, "DungeonInfo")
	if not (r and type(J) == "table" and J.IsTracked and J.LinkID and J.M and J.M.isEnabled) then
		return false
	end
	local id = J.LinkID((Ask(_G.GetLootRollItemLink, r.id)))
	return id ~= nil and J.IsTracked(id)
end

local function Roll(r, kind)
	if not r then
		return
	end
	local ok = pcall(_G.RollOnLoot, r.id, kind)
	if ok then
		LootDrop(r.id)
		RefreshLoot()
	end
end

-- (2.1.53; asked on Discord by Nixxen: "When hovering an item in the widget, it would be nice to see who has rolled
-- on it already, at a glance. A bit like the /loot window") who has rolled so far, under the roll's item tooltip,
-- from the game's loot history (what /loot shows): the list by roll ID (C_LootHistory.GetItem) where the game has
-- it, else its encounters' drops (C_LootHistory.GetSortedDropsForEncounter), the drop matched by the item's link and
-- not yet won. Read only while the tooltip shows (again as the history changes: Rem:Retip); nothing kept.
do
	local LH = _G.C_LootHistory
	local who = { n = 0 }   -- who[1..n] = { name, class, kind = "need" | "greed" | "pass" | "wait", roll, self } (reused)
	local KIND_BY_TYPE = { [0] = "pass", [1] = "need", [2] = "greed", [3] = "greed" }   -- (3: disenchant, a greed)
	local KIND_BY_STATE = nil   -- Enum.EncounterLootDropRollState's values, made the first time
	local KIND_RANK = { need = 1, greed = 2, pass = 3, wait = 4 }
	local KIND_ICON = { need = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", greed = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
		pass = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
		wait = "Interface\\Buttons\\UI-GroupLoot-Dice-Up:14:14:0:0:32:32:0:32:0:32:90:90:90" }   -- (still deciding: the dice greyed)
	local LIST_ALL, LIST_MOST = 8, 10   -- a group this size or under: everyone listed; else Need and Greed, at most LIST_MOST

	local function WhoAdd(name, class, kind, roll, isSelf)
		name = Text(name)
		if not name then
			return
		end
		local n = who.n + 1
		local e = who[n] or {}
		who[n] = e
		e.name, e.class, e.kind, e.roll, e.self = name, Text(class), kind, Num(roll), not Secret(isSelf) and isSelf == true
		who.n = n
	end

	local function WhoByID(rollID)
		if not (type(LH) == "table" and type(LH.GetNumItems) == "function" and type(LH.GetItem) == "function"
			and type(LH.GetPlayerInfo) == "function") then
			return false
		end
		local me = Text((Ask(_G.UnitName, "player")))
		for i = 1, Num((Ask(LH.GetNumItems))) or 0 do
			local id, _, players = Ask(LH.GetItem, i)
			if Num(id) == rollID then
				for p = 1, Num(players) or 0 do
					local name, class, rollType, roll = Ask(LH.GetPlayerInfo, i, p)
					local t = Num(rollType)
					WhoAdd(name, class, t and KIND_BY_TYPE[t] or "wait", roll, me ~= nil and Text(name) == me)
				end
				return true
			end
		end
		return false
	end

	local function KindOfState(rollState)
		if not KIND_BY_STATE then
			local E = type(_G.Enum) == "table" and _G.Enum.EncounterLootDropRollState
			E = type(E) == "table" and E or {}
			KIND_BY_STATE = {}
			KIND_BY_STATE[Num(E.NeedMainSpec) or 0] = "need"
			KIND_BY_STATE[Num(E.NeedOffSpec) or 1] = "need"
			KIND_BY_STATE[Num(E.Transmog) or 2] = "greed"
			KIND_BY_STATE[Num(E.Greed) or 3] = "greed"
			KIND_BY_STATE[Num(E.NoRoll) or 4] = "wait"
			KIND_BY_STATE[Num(E.Pass) or 5] = "pass"
		end
		return rollState and KIND_BY_STATE[rollState] or "wait"
	end

	local function WhoByLink(link)
		if not (link and type(LH) == "table" and type(LH.GetAllEncounterInfos) == "function"
			and type(LH.GetSortedDropsForEncounter) == "function") then
			return false
		end
		local encounters = Ask(LH.GetAllEncounterInfos)
		if type(encounters) ~= "table" then
			return false
		end
		for e = #encounters, 1, -1 do
			local enc = encounters[e]
			local drops = type(enc) == "table" and Ask(LH.GetSortedDropsForEncounter, enc.encounterID)
			if type(drops) == "table" then
				for d = 1, #drops do
					local drop = drops[d]
					-- (still being rolled on: no winner yet, not passed by all -- each tested for a secret first)
					if type(drop) == "table" and Text(drop.itemHyperlink) == link
						and not Secret(drop.winner) and drop.winner == nil
						and not Secret(drop.allPassed) and drop.allPassed ~= true and type(drop.rollInfos) == "table" then
						for k = 1, #drop.rollInfos do
							local ri = drop.rollInfos[k]
							if type(ri) == "table" then
								WhoAdd(ri.playerName, ri.playerClass, KindOfState(Num(ri.state)), ri.roll, ri.isSelf)
							end
						end
						return true
					end
				end
			end
		end
		return false
	end

	local function WhoRead(r)
		who.n = 0
		if not WhoByID(r.id) then
			WhoByLink(Text((Ask(_G.GetLootRollItemLink, r.id))))
		end
		-- Need, Greed, Pass, still deciding (an insertion sort: a group at most)
		for i = 2, who.n do
			local e, j = who[i], i
			while j > 1 and KIND_RANK[who[j - 1].kind] > KIND_RANK[e.kind] do
				who[j] = who[j - 1]
				j = j - 1
			end
			who[j] = e
		end
		return who.n
	end

	function loot.WhoTip(tip, r)
		if not (r and WhoRead(r) > 0) then
			return
		end
		-- (the title's gold and the lines' text from the tooltips' palette, as every tooltip MelloUI writes)
		local P = MelloUI.Look.TipPalette()
		local gold, soft = P.selectedTrim, P.text
		local rolled, passed, deciding = 0, 0, 0
		for i = 1, who.n do
			local kind = who[i].kind
			if kind ~= "wait" then
				rolled = rolled + 1
			end
			if kind == "pass" then
				passed = passed + 1
			elseif kind == "wait" then
				deciding = deciding + 1
			end
		end
		tip:AddLine(" ")
		tip:AddDoubleLine(TEXT.rolls, TEXT.rollsOf:format(rolled, who.n), gold[1], gold[2], gold[3], soft[1], soft[2], soft[3])
		local all, listed, more = who.n <= LIST_ALL, 0, 0
		local Colours = MelloUI.Colours
		for i = 1, who.n do
			local e = who[i]
			if all or e.kind == "need" or e.kind == "greed" then
				if all or listed < LIST_MOST then
					listed = listed + 1
					local icon = KIND_ICON[e.kind]
					icon = e.kind == "wait" and icon or (icon .. ":14:14")
					local left = "|T" .. icon .. "|t " .. e.name .. (e.self and (" " .. TEXT.rollsYou) or "")
					local right = TEXT[e.kind == "wait" and "rollsDeciding" or e.kind]
					if e.roll then
						right = right .. " " .. e.roll
					end
					local cr, cg, cb
					if Colours and type(Colours.Class) == "function" then
						cr, cg, cb = Colours.Class(e.class)
					end
					if not (Num(cr) and Num(cg) and Num(cb)) then
						cr, cg, cb = soft[1], soft[2], soft[3]
					end
					tip:AddDoubleLine(left, right, cr, cg, cb, soft[1], soft[2], soft[3])
				else
					more = more + 1
				end
			end
		end
		if not all then
			local parts = {}
			if more > 0 then
				parts[#parts + 1] = TEXT.rollsMore:format(more)
			end
			if passed > 0 then
				parts[#parts + 1] = TEXT.rollsPassed:format(passed)
			end
			if deciding > 0 then
				parts[#parts + 1] = TEXT.rollsWaiting:format(deciding)
			end
			if parts[1] then
				tip:AddLine(table.concat(parts, ", "), soft[1], soft[2], soft[3], true)
			end
		end
	end

	-- the loot history changed: an open roll tooltip drawn again
	function loot.WhoChanged()
		local r = Rem()
		if r and type(r.Retip) == "function" and state.registered then
			for i = 1, loot.ROWS do
				r:Retip(loot.KEYS[i])
			end
		end
	end

	-- (2.1.61, Oldschool's loot roll window: MelloUI.LootRolls below) the drop the game keeps for a roll in its loot
	-- history: found by the roll's item among the drops still unwon (one no other roll holds), its place (encounter,
	-- list key) kept, so it is read again by that place once the roll has ended -- its winner. The game's own table,
	-- read only; nil while the history has no such drop
	loot.dropAt = {}   -- [roll ID] = { encounter ID, list key }
	local function Held(enc, key, rollID)
		for id, at in pairs(loot.dropAt) do
			if id ~= rollID and at[1] == enc and at[2] == key then
				return true
			end
		end
		return false
	end
	-- (rollID: a roll's, or any key of the caller's with the item's `link` -- the loot master's item on the boss, its
	-- roll asked for: the window's slot rows)
	function loot.Drop(rollID, link)
		if not (type(LH) == "table" and type(LH.GetSortedInfoForDrop) == "function") then
			return nil
		end
		local at = loot.dropAt[rollID]
		if at then
			local d = Ask(LH.GetSortedInfoForDrop, at[1], at[2])
			return type(d) == "table" and d or nil
		end
		link = link or Text((Ask(_G.GetLootRollItemLink, rollID)))
		if not (link and type(LH.GetAllEncounterInfos) == "function" and type(LH.GetSortedDropsForEncounter) == "function") then
			return nil
		end
		local encounters = Ask(LH.GetAllEncounterInfos)
		if type(encounters) ~= "table" then
			return nil
		end
		for e = #encounters, 1, -1 do
			local enc = encounters[e]
			local encID = type(enc) == "table" and Num(enc.encounterID)
			local drops = encID and Ask(LH.GetSortedDropsForEncounter, encID)
			if type(drops) == "table" then
				for k = 1, #drops do
					local d = drops[k]
					local key = type(d) == "table" and Num(d.lootListKey)
					if key and Text(d.itemHyperlink) == link and not Secret(d.winner) and d.winner == nil
						and not Held(encID, key, rollID) then
						loot.dropAt[rollID] = { encID, key }
						return d
					end
				end
			end
		end
		return nil
	end

	-- the newest encounter's drops in the history (the game's own tables, read only) and its ID; nil while none
	function loot.Latest()
		if not (type(LH) == "table" and type(LH.GetAllEncounterInfos) == "function"
			and type(LH.GetSortedDropsForEncounter) == "function") then
			return nil
		end
		local encounters = Ask(LH.GetAllEncounterInfos)
		local enc = type(encounters) == "table" and encounters[#encounters]
		local id = type(enc) == "table" and Num(enc.encounterID)
		local drops = id and Ask(LH.GetSortedDropsForEncounter, id)
		return type(drops) == "table" and drops or nil, id
	end

	-- a drop's place held by a roll (or a key of the caller's)
	function loot.Holds(enc, key)
		return Held(enc, key, nil)
	end

	-- a drop's picks into `list` (reused): list[1..n] = { name, class, kind = "need" | "greed" | "pass" | "wait", roll,
	-- self, winner }, each value tested for a secret first (a secret one left out)
	function loot.Picks(d, list)
		list.n = 0
		if type(d) ~= "table" or type(d.rollInfos) ~= "table" then
			return list
		end
		for k = 1, #d.rollInfos do
			local ri = d.rollInfos[k]
			local name = type(ri) == "table" and Text(ri.playerName)
			if name then
				local n = list.n + 1
				local e = list[n] or {}
				list[n] = e
				e.name, e.class, e.kind, e.roll = name, Text(ri.playerClass), KindOfState(Num(ri.state)), Num(ri.roll)
				e.self = not Secret(ri.isSelf) and ri.isSelf == true
				e.winner = not Secret(ri.isWinner) and ri.isWinner == true
				list.n = n
			end
		end
		return list
	end
end

-- slot i's row: one roll, its item in its quality colour, the ring its time, Need / Greed / Pass
local function LootSpec(i)
	local function R()
		return SlotRoll(i)
	end
	local function Mine()
		return LootMine(R())
	end
	return {
		key = loot.KEYS[i], column = true, label = TEXT.loot, priority = "now",
		check = function()
			return R() ~= nil and not loot.Elsewhere()
		end,
		title = function()
			local _, _, name, count, quality = LootInfo(R())
			name = Text(name)
			if not name then
				return TEXT.loot
			end
			if Num(count) and count > 1 then
				name = name .. " x" .. count
			end
			quality = Num(quality)
			local fn = C_Item and C_Item.GetItemQualityColor or _G.GetItemQualityColor
			if quality and fn then
				local r, g, b = Ask(fn, quality)
				if Num(r) and Num(g) and Num(b) then
					return name, r, g, b
				end
			end
			return name
		end,
		text = function()
			return Mine() and TEXT.lootMine or TEXT.lootLine
		end,
		mark = Mine,
		icon = function()
			local _, texture = LootInfo(R())
			return (not Secret(texture) and texture) or "Interface\\Buttons\\UI-GroupLoot-Dice-Up"
		end,
		-- the rolls waiting past the four rows: on the last row shown
		count = function()
			local waiting, last = LootWaiting()
			return last == i and waiting > 0 and waiting or nil
		end,
		progress = function()
			local r = R()
			if r then
				return r.startAt, r.total
			end
		end,
		tooltip = function(_, tip)
			local r = R()
			if r and tip.SetLootRollItem then
				pcall(tip.SetLootRollItem, tip, r.id)
			end
			loot.WhoTip(tip, r)
		end,
		-- (2.1.50, asked on Discord: "CTRL + Click to show how items look on your character in the need and greed loot
		-- roll window") Ctrl-click: the item tried on in the dressing room, Shift-click: linked in the chat -- the game's
		-- own modified clicks (HandleModifiedItemClick); a plain click does nothing, as before
		onClick = function()
			local r = R()
			local link = r and Text((Ask(_G.GetLootRollItemLink, r.id)))
			local fn = rawget(_G, "HandleModifiedItemClick")
			if link and fn then
				pcall(fn, link)
			end
		end,
		actions = {
			{ icon = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", tip = TEXT.need, desc = TEXT.needDesc,
			  shown = function() local _, _, _, _, _, canNeed = LootInfo(R()) return canNeed == true end,
			  lit = Mine,
			  fn = function() Roll(R(), 1) end },
			{ icon = "Interface\\Buttons\\UI-GroupLoot-Coin-Up", tip = TEXT.greed, desc = TEXT.greedDesc,
			  shown = function() local _, _, _, _, _, _, canGreed = LootInfo(R()) return canGreed ~= false end,
			  fn = function() Roll(R(), 2) end },
			{ icon = "Interface\\Buttons\\UI-GroupLoot-Pass-Up", tip = TEXT.pass, desc = TEXT.passDesc,
			  fn = function() Roll(R(), 0) end },
		},
	}
end

local LOOT = LootSpec(1)

-- (2.1.61; the user, 2026-11-20: "We need a redesign of the OldSchool Loot Roll Window, currently its attached by the
-- Widget, but i need to see this data, Which Loot Dropped, who has rolled what and what roll they got") the rolls for
-- a look's own display -- Oldschool's loot roll window (MelloUI_Oldschool/Modules/LootRollWindow.lua) -- read through
-- this one reader, never a second copy of it; the bus's 'lootrolls' (event, roll ID) tells it what changed. While
-- its Display() answers true the column shows no loot rows (the game's four roll frames stay out of sight as before)
MelloUI.LootRolls = {
	-- the rolls are MelloUI's to show: Loot Rolls on, the column there, not the game's Gamepad UI (its D-pad keeps the
	-- game's boxes)
	On = function()
		return On("loot") and Rem() ~= nil and not MelloUI.Safe.GamepadUI()
	end,
	-- the rolls waiting for your answer: rolls[1..n] = { id, startAt, total }, the soonest to end first (read only)
	List = function()
		return loot.rolls, loot.n
	end,
	-- a roll's item: texture, name, count, quality, canNeed, canGreed, link (nil where secret or gone)
	Info = function(id)
		local _, texture, name, count, quality, canNeed, canGreed = LootInfo({ id = id })
		return (not Secret(texture)) and texture or nil, Text(name), Num(count), Num(quality), canNeed == true,
			canGreed ~= false, Text((Ask(_G.GetLootRollItemLink, id)))
	end,
	Drop = loot.Drop,
	Picks = loot.Picks,
	-- (Master Loot: the items handed out) the newest encounter's drops and its ID; a drop's place held by a roll
	Latest = loot.Latest,
	Holds = loot.Holds,
	-- (Dungeon Info's list: the item is one you track)
	Mine = function(id)
		return LootMine({ id = id })
	end,
	-- your answer: 1 Need, 2 Greed, 0 Pass (the roll then leaves the list: you answered it)
	Roll = function(id, kind)
		Roll({ id = id }, kind)
	end,
	-- a roll the display is done with: its drop's place let go
	Forget = function(id)
		loot.dropAt[id] = nil
	end,
	-- the display's claim (set by it): function() -> true while it shows the rolls
	Display = nil,
	-- the display came or went: the column's loot rows looked at again
	Changed = function()
		RefreshLoot()
	end,
}

function loot.Elsewhere()
	local D = MelloUI.LootRolls.Display
	return type(D) == "function" and D() == true
end

--------------------------------------------------------------------------------
-- Corpse run
--------------------------------------------------------------------------------

local corpse = { ghost = false, until_ = nil, total = nil, mapID = nil, x = nil, y = nil, near = false }

local function IsGhost()
	local g = Ask(_G.UnitIsGhost, "player")
	if Secret(g) then
		return corpse.ghost
	end
	return g == true
end

-- where the body lies: on the player's map, else on the first map above it
-- that holds it; nil when not known here (MelloUI.Coords.Corpse, the map's
-- corpse pin's reader too). Read again while it is missing (user,
-- 2026-09-30: the release reads it as the player is moved to the
-- graveyard, when the game may have no place yet, and "clicking on the
-- waypoint doesn't do anything")
local function CorpseRead()
	local C = MelloUI.Coords
	if C and C.Corpse then
		corpse.mapID, corpse.x, corpse.y = C.Corpse()
	else
		corpse.mapID, corpse.x, corpse.y = nil, nil, nil
	end
end

local function CorpseDelay()
	local d = Num((Ask(_G.GetCorpseRecoveryDelay)))
	if d and d > 0 then
		corpse.until_, corpse.total = GetTime() + d, d
	else
		corpse.until_, corpse.total = nil, nil
	end
end

local CANDIDATE = {}   -- (Route's candidate for the body, one table)

local function CorpseCandidate()
	if not corpse.mapID and corpse.ghost then
		CorpseRead()
	end
	if not corpse.mapID then
		return nil
	end
	CANDIDATE.mapID, CANDIDATE.x, CANDIDATE.y = corpse.mapID, corpse.x, corpse.y
	return CANDIDATE
end

-- the way to the body (a click, the way button): its place read again
-- first (the player may be on another map now); a place not known, or one
-- Route cannot lay a way to, said on the centre line instead of nothing
local function CorpseWay()
	if corpse.ghost then
		CorpseRead()
	end
	local R, c = Route(), CorpseCandidate()
	if not c then
		MelloUI:Announce(M.Tr(TEXT.corpseUnknown), "fail")
		return
	end
	if not (R and type(R.SetDestinationTo) == "function") then
		MelloUI:Announce(M.Tr(TEXT.corpseNoWay), "fail")
		return
	end
	local ok, placed = pcall(R.SetDestinationTo, R, c, M.Tr(TEXT.corpse), true)
	if not ok then
		geterrorhandler()(placed)
	elseif placed == false then
		MelloUI:Announce(M.Tr(TEXT.corpseNoWay), "fail")
	end
end

-- which way a map point is from the player, in words (map north up; map y
-- grows south): the body's, a rare's (0.18.5)
local function Bearing(mapID, x, y)
	if not (mapID and x and y and C_Map and C_Map.GetPlayerMapPosition) then
		return nil
	end
	local pos = Ask(C_Map.GetPlayerMapPosition, mapID, "player")
	if type(pos) ~= "table" or Secret(pos) then
		return nil
	end
	local px, py = Ask(pos.GetXY, pos)
	px, py = Num(px), Num(py)
	if not (px and py) then
		return nil
	end
	local dx, dy = x - px, py - y
	if dx == 0 and dy == 0 then
		return nil
	end
	local angle = math.deg(math.atan2(dx, dy)) % 360   -- 0 = north, clockwise
	return M.Tr(TEXT.DIRS[floor((angle + 22.5) / 45) % 8 + 1])
end

-- the game's own Resurrect at the body (RetrieveCorpse: no restriction)
local function CorpseRes()
	local fn = _G.RetrieveCorpse
	if type(fn) == "function" then
		local ok, err = pcall(fn)
		if not ok then
			geterrorhandler()(err)
		end
	end
end

local CORPSE = {
	-- (its label, title, hint and its buttons' lines plain: the column translates each where it draws it)
	key = "corpse", column = true, label = TEXT.corpseLabel,
	check = function()
		return corpse.ghost
	end,
	title = TEXT.corpse,
	text = function()
		if corpse.near then
			return M.Tr(TEXT.corpseReady)
		end
		local R, c = Route(), CorpseCandidate()
		if R and c and type(R.DistanceTo) == "function" then
			local ok, d = pcall(R.DistanceTo, R, c, true)
			d = ok and Num(d) or nil
			if d then
				if d < 25 then
					return M.Tr(TEXT.corpseNear)
				end
				local yards = type(R.YardsText) == "function" and R:YardsText(d) or (floor(d) .. " yd")
				local dir = Bearing(corpse.mapID, corpse.x, corpse.y)
				return dir and M.F(TEXT.corpseFar, yards, dir) or yards
			end
		end
		return M.Tr(TEXT.corpseLine)
	end,
	icon = "Interface\\Icons\\Ability_Vanish",
	progress = function()
		if corpse.until_ and corpse.until_ > GetTime() then
			return corpse.until_ - corpse.total, corpse.total
		end
	end,
	time = function(_, left)
		if left and left > 0 then
			return Clock(left)
		end
		return nil
	end,
	-- (at the body, CORPSE_IN_RANGE: Resurrect on it, as the game's popup has
	-- it; that popup is made invisible while this widget shows, user
	-- 2026-09-30; the ring is the recovery delay, a click before it ends
	-- gets the game's own "not yet")
	onClick = function()
		if corpse.near then
			CorpseRes()
		else
			CorpseWay()
		end
	end,
	hint = TEXT.way,
	actions = {
		{ glyph = "check", tip = TEXT.corpseRes, desc = TEXT.corpseResDesc, fn = function() CorpseRes() end,
		  shown = function() return corpse.near end },
		{ glyph = "way", tip = TEXT.way, desc = TEXT.wayCorpse, fn = function() CorpseWay() end,
		  shown = function() return not corpse.near end },
	},
}

-- Route's 'where' (every few seconds while the player travels): the
-- distance again, only while a ghost
local function CorpseWhere()
	if corpse.ghost then
		Refresh("corpse")
	end
end

local function CorpseState()
	local was = corpse.ghost
	corpse.ghost = On("corpse") and IsGhost() or false
	if corpse.ghost then
		CorpseRead()
		if not was then
			CorpseDelay()
		end
	else
		corpse.until_, corpse.total, corpse.near = nil, nil, false
	end
	local R = Route()
	if R and type(R.WantWhere) == "function" and was ~= corpse.ghost then
		pcall(R.WantWhere, R, "Widgets", corpse.ghost)
	end
	Refresh("corpse", corpse.ghost and not was)
end

--------------------------------------------------------------------------------
-- Timed quests
--------------------------------------------------------------------------------

local timed = { n = 0, id = nil, startAt = nil, total = nil }

local function TimedRead()
	timed.n, timed.id, timed.startAt, timed.total = 0, nil, nil, nil
	local list = C_QuestLog and Ask(C_QuestLog.GetQuestTimers)
	if type(list) ~= "table" then
		return
	end
	local best
	for i = 1, #list do
		local info = list[i]
		local id = type(info) == "table" and Num(info.questID)
		local left = type(info) == "table" and Num(info.questTimer)
		if id and left and left > 0 then
			timed.n = timed.n + 1
			if not best or left < best then
				best, timed.id = left, id
			end
		end
	end
	if not timed.id then
		return
	end
	local total, elapsed = Ask(C_QuestLog.GetTimeAllowed, timed.id)
	total, elapsed = Num(total), Num(elapsed)
	local now = GetTime()
	if total and elapsed and total > 0 then
		timed.startAt, timed.total = now - elapsed, total
	else
		timed.startAt, timed.total = now, best
	end
end

local TIMED = {
	key = "timed", column = true, label = TEXT.timedLabel,
	check = function(_, why)
		TimedRead()
		return timed.id ~= nil
	end,
	title = function()
		local title = timed.id and C_QuestLog and Text((Ask(C_QuestLog.GetTitleForQuestID, timed.id)))
		return title or TEXT.timedLabel
	end,
	text = function()
		local objectives = timed.id and C_QuestLog and Ask(C_QuestLog.GetQuestObjectives, timed.id)
		local first = type(objectives) == "table" and objectives[1]
		local line = type(first) == "table" and Text(first.text)
		return line or TEXT.timedLine
	end,
	icon = "Interface\\Icons\\INV_Misc_PocketWatch_02",
	count = function()
		return timed.n > 1 and timed.n or nil
	end,
	progress = function()
		if timed.startAt then
			return timed.startAt, timed.total
		end
	end,
	time = function(_, left)
		return left and Clock(left) or nil
	end,
}

--------------------------------------------------------------------------------
-- Summons, resurrect offers, ready checks
--------------------------------------------------------------------------------

local summon = { at = nil, total = nil, who = nil, where = nil, unit = nil }
local res = { at = nil, total = nil, who = nil }
local ready = { at = nil, total = nil, who = nil }

local function SummonRead()
	local S = C_SummonInfo
	summon.at, summon.total, summon.who, summon.where, summon.unit = nil, nil, nil, nil, nil
	if not S then
		return
	end
	local left = Num((Ask(S.GetSummonConfirmTimeLeft)))
	if not (left and left > 0) then
		return
	end
	summon.at, summon.total = GetTime(), left
	summon.who = Text((Ask(S.GetSummonConfirmSummoner)))
	summon.where = Text((Ask(S.GetSummonConfirmAreaName)))
	summon.unit = summon.Unit(summon.who)
end

-- (2.1.117) the summoner's unit in your group: the one member whose full name is the summoner's (first names are not
-- one character's on Forever: a first name alone, or two members with the name, is no one) -> unit, or nil
function summon.Unit(name)
	if not name or name == "" then
		return nil
	end
	local raid = Ask(_G.IsInRaid) == true
	local n = Num((Ask(_G.GetNumGroupMembers))) or 0
	local found
	for i = 1, raid and math.min(n, 40) or math.min(n - 1, 4) do
		local unit = (raid and "raid" or "party") .. i
		local full = MelloUI:UnitNameAs(unit, "both")
		if not Secret(full) and full == name and full:find(" ", 1, true) then
			if found then
				return nil
			end
			found = unit
		end
	end
	return found
end

local function Live(t)
	return t.at ~= nil and (not t.total or GetTime() < t.at + t.total)
end

local SUMMON = {
	key = "summon", column = true, label = TEXT.summonLabel, priority = "now",
	check = function()
		return Live(summon)
	end,
	title = function()
		return M.F(TEXT.summons, summon.who or TEXT.someone)
	end,
	text = function()
		return summon.where and M.F(TEXT.summonLine, summon.where) or ""
	end,
	icon = "Interface\\Icons\\Spell_Shadow_Twilight",
	-- (2.1.117: a dress that lays its rows as its concept draws them -- WGT0: the summoner in the ring, when one of
	-- your group)
	person = function()
		return summon.unit
	end,
	progress = function()
		if summon.at and summon.total then
			return summon.at, summon.total
		end
	end,
	actions = {
		{ glyph = "check", tip = TEXT.accept, desc = function() return M.F(TEXT.summonAccept, summon.where or "") end,
		  fn = function()
			if C_SummonInfo and pcall(C_SummonInfo.ConfirmSummon) then
				summon.at = nil
				Refresh("summon")
			end
		  end },
		{ glyph = "cross", tip = TEXT.decline, desc = TEXT.summonDecline,
		  fn = function()
			if C_SummonInfo and pcall(C_SummonInfo.CancelSummon) then
				summon.at = nil
				Refresh("summon")
			end
		  end },
	},
}

local RESURRECT = {
	key = "resurrect", column = true, label = TEXT.resLabel, kind = TEXT.resKind, priority = "now",
	check = function()
		return Live(res)
	end,
	title = function()
		return M.F(TEXT.resurrects, res.who or TEXT.someone)
	end,
	text = TEXT.resLine,
	icon = "Interface\\Icons\\Spell_Holy_Resurrection",
	progress = function()
		if res.at and res.total then
			return res.at, res.total
		end
	end,
	actions = {
		{ glyph = "check", tip = TEXT.accept, desc = TEXT.resAccept,
		  fn = function()
			if pcall(_G.AcceptResurrect) then
				res.at = nil
				Refresh("resurrect")
			end
		  end },
		{ glyph = "cross", tip = TEXT.decline, desc = TEXT.resDecline,
		  fn = function()
			if pcall(_G.DeclineResurrect) then
				res.at = nil
				Refresh("resurrect")
			end
		  end },
	},
}

-- the player's answer, as the game's own box gives it
local function ReadyAnswer(yes)
	local P = C_PartyInfo
	local fn = type(P) == "table" and P.ConfirmReadyCheck or nil
	if type(fn) == "function" then
		local ok, err = pcall(fn, yes and true or false)
		if not ok then
			geterrorhandler()(err)
		end
	end
	ready.at = nil
	Refresh("ready")
end

local READY = {
	key = "ready", column = true, label = TEXT.readyLabel, hint = TEXT.readyHint, priority = "now",
	check = function()
		return Live(ready)
	end,
	title = TEXT.readyTitle,
	text = function()
		return ready.who and M.F(TEXT.readyLine, ready.who) or ""
	end,
	icon = MelloUI.Widgets.IconPath("turnin_mark"),   -- (0.25.0: the set's ?, as the game's waiting one; its 1x file until then)
	progress = function()
		if ready.at and ready.total then
			return ready.at, ready.total
		end
	end,
	-- (user, 2026-09-30: the widget answers, the game's box stays away;
	-- C_PartyInfo.ConfirmReadyCheck wants a click behind it: these are)
	onClick = function()
		ReadyAnswer(true)
	end,
	actions = {
		{ glyph = "check", tip = TEXT.readyYes, desc = TEXT.readyYesDesc, fn = function() ReadyAnswer(true) end },
		{ glyph = "cross", tip = TEXT.readyNo, desc = TEXT.readyNoDesc, fn = function() ReadyAnswer(false) end },
	},
}

--------------------------------------------------------------------------------
-- Threat (0.16.0; user, 2026-09-30: threat_sketch, the widget "as sketched",
-- pulled into 0.16.0): in a group fight only when it matters -- a damage
-- dealer or healer close to pulling their target ("Ease off") or with it on
-- them ("Aggro"), a tank with mobs not on them. The one reader is
-- MelloUI.Threat (Core/Threat.lua; the nameplates' threat line reads it
-- too). Once up for being close it stays until the threat falls under
-- STAY_UNDER of the pull (no flicker at the edge). Where the numbers are
-- secret (a boss) the warning only: no ring, no percentages. A "now" widget:
-- it never folds, in a fight least of all. Its tray: the group's threat on
-- the player's target, highest first.
--------------------------------------------------------------------------------

local Threat = MelloUI.Threat
local STAY_UNDER = 0.7
local PLATE_UNITS, PLATE_TARGETS = {}, {}
for i = 1, 40 do
	PLATE_UNITS[i], PLATE_TARGETS[i] = "nameplate" .. i, "nameplate" .. i .. "target"
end
local PARTY_UNITS, RAID_UNITS = { "player", "party1", "party2", "party3", "party4" }, {}
for i = 1, 40 do
	RAID_UNITS[i] = "raid" .. i
end
local threat = { state = nil, fraction = nil, tank = false, name = nil, holder = nil, loose = 0, looseName = nil,
	looseOn = nil, up = false, list = {} }

local function Yes(v)
	return not Secret(v) and v == true
end

-- the fight as it stands, into `threat` (nothing made)
local function ThreatRead()
	local wasUp = threat.up
	threat.state, threat.fraction, threat.loose, threat.looseName, threat.looseOn, threat.up = nil, nil, 0, nil, nil, false
	if not (On("threat") and Threat.Grouped() and Yes(Ask(UnitAffectingCombat, "player"))) then
		return
	end
	local tank = Threat.IsTank()
	threat.tank = tank
	if tank then
		-- the mobs in the fight not on the tank, on the plates in sight
		for i = 1, #PLATE_UNITS do
			local unit = PLATE_UNITS[i]
			if Yes(Ask(UnitExists, unit)) and Yes(Ask(UnitCanAttack, "player", unit)) and Yes(Ask(UnitAffectingCombat, unit)) then
				local status, fraction = Threat.Read("player", unit)
				if type(status) == "number" and status < 2 then
					threat.loose = threat.loose + 1
					if not threat.looseName then
						threat.looseName = Text((Ask(UnitName, unit)))
						threat.looseOn = Text((Ask(UnitName, PLATE_TARGETS[i])))
						threat.fraction = fraction
					end
				end
			end
		end
		if threat.loose > 0 then
			threat.state, threat.up = "aggro", true
		end
		return
	end
	if not Yes(Ask(UnitCanAttack, "player", "target")) then
		return
	end
	local status, fraction, tanking = Threat.Read("player", "target")
	local now = Threat.State(status, fraction, false)
	if now == "safe" and wasUp and fraction and fraction >= STAY_UNDER then
		now = "close"
	end
	if now == "close" or now == "aggro" then
		threat.state, threat.fraction, threat.up = now, fraction, true
		threat.name = Text((Ask(UnitName, "target")))
		threat.holder = not tanking and Text((Ask(UnitName, "targettarget"))) or nil
	end
end

local function Percent(fraction)
	return floor(fraction * 100 + 0.5)
end

local function Coloured(kind, text)
	local c = kind == "aggro" and MelloUI.Meaning.threatAggro or MelloUI.Meaning.threatClose
	return "|cff" .. c.hex .. M.Tr(text) .. "|r"
end

-- the tray: the group's threat on the player's target, highest first
local function ThreatTray(_, rows)
	local list, n = threat.list, 0
	local grouped = Yes(Ask(_G.IsInRaid))
	local units = grouped and RAID_UNITS or PARTY_UNITS
	for i = 1, #units do
		local unit = units[i]
		if Yes(Ask(UnitExists, unit)) then
			local status, fraction, tanking = Threat.Read(unit, "target")
			if type(status) == "number" and fraction then
				n = n + 1
				local e = list[n] or {}
				list[n] = e
				e.fraction, e.tanking = fraction, tanking
				e.name = Yes(Ask(UnitIsUnit, unit, "player")) and TEXT.threatYou or (Text((Ask(UnitName, unit))) or TEXT.someone)
			end
		end
	end
	for i = n + 1, #list do
		list[i] = nil
	end
	table.sort(list, function(a, b) return a.fraction > b.fraction end)
	for i = 1, n do
		local e = list[i]
		local r = rows[i] or {}
		rows[i] = r
		r.glyph, r.icon, r.onClick = nil, nil, nil
		r.text = e.tanking and M.F(TEXT.threatTank, e.name) or e.name
		r.right = Percent(e.fraction) .. "%"
	end
	rows.n = n
	if n == 0 then
		return TEXT.threatNone
	end
	return M.F(TEXT.threatFoot, threat.name or (Text((Ask(UnitName, "target"))) or TEXT.someone))
end

local THREAT = {
	key = "threat", column = true, label = TEXT.threatLabel, hint = TEXT.threatHint, priority = "now",
	check = function()
		ThreatRead()
		return threat.state ~= nil
	end,
	title = function()
		if threat.tank then
			return threat.loose == 1 and TEXT.threatLooseOne or M.F(TEXT.threatLoose, threat.loose)
		end
		return threat.name or TEXT.threatLabel
	end,
	text = function()
		if threat.tank then
			if threat.looseName and threat.looseOn then
				return M.F(TEXT.threatOn, threat.looseName, threat.looseOn)
			end
			return threat.looseName or ""
		end
		if threat.state == "aggro" then
			return TEXT.threatOnYou
		elseif threat.fraction and threat.holder then
			return M.F(TEXT.threatOf, Percent(threat.fraction), threat.holder)
		elseif threat.fraction then
			return M.F(TEXT.threatPct, Percent(threat.fraction))
		end
		return TEXT.threatClose
	end,
	portrait = function()
		return not threat.tank and "target" or nil
	end,
	icon = "Interface\\Icons\\Ability_Warrior_Challange",
	fraction = function()
		return threat.fraction and math.min(threat.fraction, 1) or nil
	end,
	time = function()
		if threat.tank then
			return threat.fraction and Coloured("aggro", Percent(threat.fraction) .. "%") or ""
		end
		return Coloured(threat.state, threat.state == "aggro" and TEXT.threatAggro or TEXT.threatEase)
	end,
	-- (2.1.117: what a dress that lays its rows as its concept draws them asks -- Oldschool's Book look, WGT0:
	-- "Threat" on the plate, the target under it, the share at the right, the state as the line; a tank's as its
	-- time and text)
	value = function()
		if threat.tank or not threat.fraction then
			return nil
		end
		return Coloured(threat.state, Percent(threat.fraction) .. "%")
	end,
	line = function()
		if threat.tank or not threat.fraction then
			return nil
		end
		return Coloured(threat.state, threat.state == "aggro" and TEXT.threatAggro or TEXT.threatEase)
	end,
	count = function()
		return threat.tank and threat.loose > 1 and threat.loose or nil
	end,
	onClick = function()
		Rem():Tray("threat")
	end,
	tray = ThreatTray,
	actions = {
		{ glyph = "list", tip = TEXT.threatList, desc = TEXT.threatListDesc, tray = true },
	},
}

--------------------------------------------------------------------------------
-- Whispers (the Chat module's popups tell it: bus 'whisper')
--------------------------------------------------------------------------------

local whisper = { key = nil, title = nil, hex = nil, last = nil, unread = 0, byKey = {} }

local function OnWhisper(key, title, classHex, text, incoming, open)
	if not On("whisper") or type(key) ~= "string" then
		return
	end
	local c = whisper.byKey[key]
	if not c then
		c = { unread = 0 }
		whisper.byKey[key] = c
	end
	-- (a line to a window that is open: read there, no widget for it)
	if incoming and not open then
		c.unread = c.unread + 1
		c.title = Text(title) or c.title
		c.hex = (type(classHex) == "string" and not Secret(classHex)) and classHex or c.hex
		c.last = Text(text)
		whisper.key = key
	else
		c.unread = 0   -- (answered)
	end
	local total = 0
	for _, conv in pairs(whisper.byKey) do
		total = total + conv.unread
	end
	whisper.unread = total
	Refresh("whisper", incoming and not open)
end

local function Reply()
	local key = whisper.key
	local chat = MelloUI:GetModule("Chat")
	if key and chat and type(chat.OpenWhisper) == "function" then
		pcall(chat.OpenWhisper, chat, key)
	end
	for _, conv in pairs(whisper.byKey) do
		conv.unread = 0
	end
	whisper.unread = 0
	Refresh("whisper")
end

local WHISPER = {
	key = "whisper", column = true, label = TEXT.whisperLabel, onClick = function() Reply() end, hint = TEXT.replyDesc,
	priority = "wait", combat = false, kind = TEXT.whisperKind,
	check = function()
		return whisper.unread > 0 and whisper.key ~= nil
	end,
	title = function()
		local c = whisper.key and whisper.byKey[whisper.key]
		if not c then
			return TEXT.whisperLabel
		end
		local r, g, b = HexColour(c.hex)
		return c.title or TEXT.someone, r, g, b
	end,
	text = function()
		local c = whisper.key and whisper.byKey[whisper.key]
		return (c and c.last) and ('"' .. c.last .. '"') or TEXT.whisperNew
	end,
	-- (2.1.117: a dress that lays its rows as its concept draws them -- WGT0: the words without quote marks, leaning)
	line = function()
		local c = whisper.key and whisper.byKey[whisper.key]
		return (c and c.last) or TEXT.whisperNew
	end,
	icon = "Interface\\Icons\\INV_Letter_18",
	count = function()
		return whisper.unread > 1 and whisper.unread or nil
	end,
	actions = {
		{ glyph = "reply", tip = TEXT.reply, desc = TEXT.replyDesc, fn = function() Reply() end },
	},
}

--------------------------------------------------------------------------------
-- Hunter pet
--------------------------------------------------------------------------------

local FEED_PET = 6991
local pet = { happiness = nil, name = nil, hunter = nil }

local function PetRead()
	pet.happiness, pet.name = nil, nil
	if pet.hunter == nil then
		local _, token = Ask(UnitClass, "player")
		pet.hunter = Text(token) == "HUNTER"
	end
	if not pet.hunter then
		return
	end
	local exists = Ask(UnitExists, "pet")
	if Secret(exists) or not exists then
		return
	end
	pet.happiness = Num((Ask(_G.GetPetHappiness)))
	pet.name = Text((Ask(UnitName, "pet")))
end

local PET = {
	key = "pet", column = true, label = TEXT.petLabel, combat = false,
	check = function()
		PetRead()
		return pet.happiness ~= nil and pet.happiness < 3
	end,
	title = function()
		return M.F(TEXT.petTitle, pet.name or TEXT.petLabel)
	end,
	text = function()
		return pet.happiness == 1 and TEXT.petUnhappy or TEXT.petContent
	end,
	portrait = "pet",
	icon = "Interface\\Icons\\Ability_Hunter_BeastTaming",
	fraction = function()
		return pet.happiness and pet.happiness / 3 or nil
	end,
	actions = {
		{ icon = function() return SpellIcon(FEED_PET) or "Interface\\Icons\\Ability_Hunter_BeastTraining" end,
		  tip = function() return Spell(FEED_PET, TEXT.feed) end, desc = TEXT.feedDesc,
		  secure = function() return "/cast " .. Spell(FEED_PET, TEXT.feed) end },
	},
}

--------------------------------------------------------------------------------
-- Auction house (the system messages, matched against the game's own
-- strings: built once, the first time one is needed)
--------------------------------------------------------------------------------

local auction = { list = {}, patterns = nil }
local AUCTION_MAX = 12

local function Pattern(s)
	if type(s) ~= "string" or Secret(s) then
		return nil
	end
	s = s:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
	return "^" .. s:gsub("%%%%s", "(.+)") .. "$"
end

local function AuctionPatterns()
	local p = auction.patterns
	if not p then
		p = {
			{ kind = "outbid", pat = Pattern(_G.ERR_AUCTION_OUTBID_S) },
			{ kind = "sold", pat = Pattern(_G.ERR_AUCTION_SOLD_S) },
			{ kind = "won", pat = Pattern(_G.ERR_AUCTION_WON_S) },
		}
		auction.patterns = p
	end
	return p
end

-- one on the list (the same one heard twice in a moment: once)
local function AuctionAdd(kind, item)
	local list, now = auction.list, GetTime()
	local top = list[1]
	if top and top.kind == kind and top.item == item and now - top.at < 2 then
		return
	end
	table.insert(list, 1, { kind = kind, item = item, at = now })
	if #list > AUCTION_MAX then
		table.remove(list)
	end
	Refresh("auction", true)
end

local function OnSystem(text)
	if type(text) ~= "string" or Secret(text) then
		return
	end
	for _, p in ipairs(AuctionPatterns()) do
		local item = p.pat and text:match(p.pat)
		if item then
			AuctionAdd(p.kind, item)
			return
		end
	end
end

-- The auction house's own notices (user, 2026-09-30: a sale showed no
-- widget): this client sends them as AUCTION_HOUSE_SHOW_NOTIFICATION and
-- ..._FORMATTED_NOTIFICATION, whose chat line the game writes itself, with
-- no CHAT_MSG_SYSTEM. Enum.AuctionHouseNotification: 2 won, 3 outbid, 4
-- sold, 5 expired; the item its format argument.
local AUCTION_NOTICE = { [2] = "won", [3] = "outbid", [4] = "sold", [5] = "expired" }

local function OnAuctionNotice(notice, item)
	local kind = AUCTION_NOTICE[Num(notice) or -1]
	if kind then
		AuctionAdd(kind, Text(item) or TEXT.anItem)
	end
end

local function Mailbox()
	local s = Services()
	if s then
		pcall(s.GoTo, s, "mailbox")
	end
end

local AUCTION_WORD = { outbid = TEXT.outbid, sold = TEXT.sold, won = TEXT.won, expired = TEXT.expired }

local AUCTION = {
	key = "auction", column = true, label = TEXT.auctionLabel, hint = TEXT.auctionHint, priority = "wait", combat = false,
	check = function()
		return #auction.list > 0
	end,
	title = TEXT.auctionLabel,
	text = function()
		local e = auction.list[1]
		return e and M.F(AUCTION_WORD[e.kind], e.item) or ""
	end,
	icon = "Interface\\Icons\\INV_Misc_Coin_02",
	count = function()
		return #auction.list > 1 and #auction.list or nil
	end,
	onClick = function()
		Rem():Tray("auction")
	end,
	tray = function(_, rows)
		for i, e in ipairs(auction.list) do
			local r = rows[i] or {}
			rows[i] = r
			r.glyph, r.icon, r.right = nil, nil, ""
			r.text = M.F(AUCTION_WORD[e.kind], e.item)
			r.onClick = Mailbox
		end
		rows.n = #auction.list
		return TEXT.auctionFoot
	end,
	actions = {
		{ glyph = "list", tip = TEXT.auctionLabel, tray = true },
		{ glyph = "way", tip = TEXT.way, desc = TEXT.auctionHint, fn = Mailbox },
	},
}

--------------------------------------------------------------------------------
-- Crafting (a batch: C_TradeSkillUI.CraftRecipe post-hooked, the casts
-- counted by their events)
--------------------------------------------------------------------------------

local craft = { recipe = nil, total = 0, done = 0, name = nil, icon = nil, castAt = nil, castFor = nil }

local function CraftEnd()
	if craft.recipe then
		craft.recipe = nil
		Refresh("craft")
	end
end

local function OnCraftRecipe(recipeID, numCasts)
	if not On("craft") then
		return
	end
	recipeID, numCasts = Num(recipeID), Num(numCasts) or 1
	if not recipeID or numCasts < 2 then
		CraftEnd()
		return
	end
	craft.recipe, craft.total, craft.done, craft.castAt, craft.castFor = recipeID, numCasts, 0, nil, nil
	local info = C_TradeSkillUI and Ask(C_TradeSkillUI.GetRecipeInfo, recipeID)
	craft.name = type(info) == "table" and Text(info.name) or nil
	craft.icon = type(info) == "table" and not Secret(info.icon) and info.icon or nil
	Refresh("craft", true)
end

-- a cast of the batch's recipe (a secret spell id: counted as ours while a batch runs)
local function OurCast(spellID)
	return craft.recipe ~= nil and (Secret(spellID) or Num(spellID) == craft.recipe)
end

local function CraftCastStart(spellID)
	if not OurCast(spellID) then
		return
	end
	local startMS, endMS
	if type(_G.UnitCastingInfo) == "function" then
		local ok, _, _, _, s, e = pcall(_G.UnitCastingInfo, "player")
		if ok then
			startMS, endMS = Num(s), Num(e)
		end
	end
	craft.castAt = GetTime()
	craft.castFor = (startMS and endMS and endMS > startMS) and (endMS - startMS) / 1000 or nil
	Refresh("craft")
end

local CRAFT = {
	key = "craft", column = true, label = TEXT.craftLabel, combat = false,
	check = function()
		return craft.recipe ~= nil and craft.done < craft.total
	end,
	title = function()
		return craft.name or TEXT.craftLabel
	end,
	text = function()
		return M.F(TEXT.crafting, math.min(craft.done + 1, craft.total), craft.total)
	end,
	icon = function()
		return craft.icon or "Interface\\Icons\\Trade_BlackSmithing"
	end,
	count = function()
		local left = craft.total - craft.done
		return left > 1 and left or nil
	end,
	progress = function()
		if craft.castAt and craft.castFor then
			return craft.castAt, craft.castFor
		end
	end,
	-- (2.1.50; TribalInstincts, Discord: "would love it more if it did the math for me for how long the whole stack
	-- will take", the user's pick A of BuildData/output/craft_stable_turnin_sketch) the time on the right the whole
	-- stack's: this cast's time left and the casts after it at this one's length (between two casts: the ones to go,
	-- each at that length). The ring still fills with each cast
	time = function(_, left)
		local per = craft.castFor
		if not per then
			return left and M.F(TEXT.craftLeft, Clock(left)) or nil
		end
		local after = math.max(0, craft.total - craft.done - 1)
		return M.F(TEXT.craftLeft, Clock((left or per) + after * per))
	end,
	actions = {
		{ glyph = "stop", tip = TEXT.stop, desc = TEXT.stopDesc, secure = function() return "/stopcasting" end },
	},
}

--------------------------------------------------------------------------------
-- Profession cooldowns (read while a profession is open; the ready time
-- kept per character as a server time, so it holds over a logout)
--------------------------------------------------------------------------------

local SALT_SHAKER = 15846
local cd = { key = nil, next = nil, serial = 0, scanAt = 0 }

local function CdStore()
	if not M.db then
		return nil
	end
	if not cd.key then
		local guid = Text((Ask(UnitGUID, "player")))
		if not guid then
			return nil
		end
		cd.key = "cd_" .. guid:gsub("[^%w]", "")
	end
	local s = M.db[cd.key]
	if type(s) ~= "table" then
		s = {}
		M.db[cd.key] = s
	end
	return s
end

-- the first one ready and not told yet
local function CdReady()
	local s = CdStore()
	if not s then
		return nil
	end
	local now = time()
	local best
	for id, e in pairs(s) do
		if type(e) == "table" and e.ready and e.ready <= now and not e.told then
			if not best or e.ready < s[best].ready then
				best = id
			end
		end
	end
	return best and s[best], best
end

-- (2.1.79; BaQstein, Discord 2026-11-23: "a notification for every single transmute when its ready, but they share a
-- cooldown. So you get like 8 notification") Recipes of one profession whose cooldowns end together (within a minute:
-- they were read in one scan) are one cooldown: one notice, told at once, named by what their names share before the
-- colon ("Transmute: Arcanite", "Transmute: Iron to Gold" -> "Transmute")
local CD_SAME = 60
local cdShared = {}

function cd.Shared(e)
	for i = #cdShared, 1, -1 do
		cdShared[i] = nil
	end
	local s = CdStore()
	if not (s and e and e.ready) then
		return cdShared
	end
	for _, o in pairs(s) do
		if type(o) == "table" and o.ready and not o.told and o.prof == e.prof and math.abs(o.ready - e.ready) <= CD_SAME then
			cdShared[#cdShared + 1] = o
		end
	end
	return cdShared
end

-- a recipe name's part before its colon (either width), nil without one
function cd.Before(name)
	if type(name) ~= "string" then
		return nil
	end
	local a, b = name:find(":", 1, true), name:find("\239\188\154", 1, true)   -- (":" and the full-width one)
	local at = (a and b) and math.min(a, b) or a or b
	local part = at and name:sub(1, at - 1):gsub("%s+$", "") or nil
	return (part and part ~= "") and part or nil
end

-- the ready one's name: what the recipes sharing its cooldown are called together, else its own
function cd.Name(e)
	if not e then
		return nil
	end
	local list = cd.Shared(e)
	if #list > 1 then
		local shared = cd.Before(list[1].name)
		for i = 2, #list do
			if not shared or cd.Before(list[i].name) ~= shared then
				shared = nil
				break
			end
		end
		if shared then
			return shared
		end
	end
	return e.name
end

-- the ready one told, with every recipe sharing its cooldown
function cd.Tell()
	local e = CdReady()
	if not e then
		return
	end
	for _, o in ipairs(cd.Shared(e)) do
		o.told = true
	end
	e.told = true
end

local CdTimer   -- (below)

-- (2.1.124, a player's report: "C_Timer.After duration is too large", 46 times a session, a hunter with the Salt
-- Shaker in the bags) the game refuses a long wait, so a cooldown days away is waited for an hour at a time: a wake
-- before it is due only plans the next one (no refresh, nothing raised)
local CD_WAKE_MAX = 3600

-- one timer for the next one due (a newer ask makes the older one do nothing)
local function CdSchedule()
	local s = CdStore()
	if not s then
		return
	end
	local now, soon = time(), nil
	for _, e in pairs(s) do
		if type(e) == "table" and e.ready and e.ready > now and (not soon or e.ready < soon) then
			soon = e.ready
		end
	end
	if soon then
		cd.serial = cd.serial + 1
		local serial = cd.serial
		local wait = soon - now + 1
		local early = wait > CD_WAKE_MAX
		C_Timer.After(early and CD_WAKE_MAX or wait, function()
			if serial == cd.serial then
				if early then
					CdSchedule()
				else
					CdTimer()
				end
			end
		end)
	end
end

CdTimer = function()
	Refresh("cooldown", true)
	CdSchedule()
end

local function CdSet(id, name, icon, secs, profession)
	local s = CdStore()
	if not s then
		return
	end
	local e = s[id]
	if secs and secs > 0 then
		local readyAt = time() + floor(secs + 0.5)
		if not e or not e.ready or math.abs(e.ready - readyAt) > 60 then
			s[id] = { name = name, icon = icon, ready = readyAt, prof = profession }
		end
	end
end

local function CdScan()
	local T = C_TradeSkillUI
	if not (T and T.GetAllRecipeIDs and T.GetRecipeCooldown) or not On("cooldown") then
		return
	end
	local now = GetTime()
	if now - cd.scanAt < 2 then
		return   -- (the list's updates come in bursts)
	end
	cd.scanAt = now
	local ids = Ask(T.GetAllRecipeIDs)
	if type(ids) ~= "table" then
		return
	end
	local prof
	local info = T.GetBaseProfessionInfo and Ask(T.GetBaseProfessionInfo)
	if type(info) == "table" then
		prof = Text(info.professionName)
	end
	for i = 1, #ids do
		local id = Num(ids[i])
		local secs = id and Num((Ask(T.GetRecipeCooldown, id)))
		if secs and secs > 0 then
			local r = Ask(T.GetRecipeInfo, id)
			local name = type(r) == "table" and Text(r.name) or nil
			local icon = type(r) == "table" and not Secret(r.icon) and r.icon or nil
			CdSet(id, name, icon, secs, prof)
		end
	end
	CdSchedule()
	Refresh("cooldown")
end

-- the Salt Shaker: an item's cooldown (while it is in the bags)
local function CdSalt()
	if not On("cooldown") then
		return
	end
	local count = C_Item and Num((Ask(C_Item.GetItemCount, SALT_SHAKER)))
	if not (count and count > 0) then
		return
	end
	local fn = (C_Container and C_Container.GetItemCooldown) or _G.GetItemCooldown
	local start, duration = Ask(fn, SALT_SHAKER)
	start, duration = Num(start), Num(duration)
	if start and duration and duration > 60 then
		local name = C_Item and Text((Ask(C_Item.GetItemNameByID, SALT_SHAKER)))
		local icon = C_Item and Ask(C_Item.GetItemIconByID, SALT_SHAKER)
		-- (2.1.124) a cooldown begun before the computer last started reads as a start in the future (GetTime counts
		-- from the computer's start, its milliseconds wrap at 2^32): taken back by the wrap, and the time left never
		-- more than the cooldown itself
		local now = GetTime()
		if start > now then
			start = start - 2 ^ 32 / 1000
		end
		local left = math.min(start + duration - now, duration)
		CdSet("item" .. SALT_SHAKER, name, (not Secret(icon)) and icon or nil, left)
		CdSchedule()
	end
end

local COOLDOWN = {
	key = "cooldown", column = true, label = TEXT.cdLabel, kind = TEXT.cdKind, dismiss = "session", priority = "wait",
	combat = false,
	check = function()
		return CdReady() ~= nil
	end,
	title = function()
		local e = CdReady()
		return M.F(TEXT.cdReady, cd.Name(e) or TEXT.cdLabel)
	end,
	text = function()
		local e = CdReady()
		return (e and e.prof) and M.F(TEXT.cdLine, e.prof) or TEXT.cdLineItem
	end,
	icon = function()
		local e = CdReady()
		return e and e.icon or "Interface\\Icons\\INV_Misc_PocketWatch_01"
	end,
	-- (a click: told, with the recipes sharing its cooldown; the next one ready shows, if any)
	onClick = function()
		cd.Tell()
		Refresh("cooldown", true)
	end,
	actions = {
		{ glyph = "check", tip = TEXT.ready_, desc = TEXT.cdLineItem,
		  fn = function()
			cd.Tell()
			Refresh("cooldown", true)
		  end },
	},
}

--------------------------------------------------------------------------------
-- By the portrait: bags, talents, Well Fed
--------------------------------------------------------------------------------

local portrait = { free = nil, points = nil, fedLeft = nil, fedSerial = 0 }
local NUM_BAGS = Num(_G.NUM_BAG_SLOTS) or 4

local function FreeSlots()
	local fn = (C_Container and C_Container.GetContainerNumFreeSlots) or _G.GetContainerNumFreeSlots
	if type(fn) ~= "function" then
		return nil
	end
	local free = 0
	for bag = 0, NUM_BAGS do
		local n, family = Ask(fn, bag)
		n, family = Num(n), Num(family)
		if n and (family == nil or family == 0) then
			free = free + n
		end
	end
	return free
end

local function StayUp(key)
	local r = Rem()
	return r and r.StayUp and r:StayUp() and true or false
end

local BAGS = {
	key = "bags", label = TEXT.bagsLabel, urgency = 30, kind = "vendor", hint = TEXT.bagsHint,
	enabled = function() return On("bags") end,
	check = function()
		portrait.free = FreeSlots()
		local at = Num(M.db and M.db.bagsAt) or 2
		return portrait.free ~= nil and portrait.free <= at
	end,
	text = function()
		local f = portrait.free or 0
		return f == 0 and TEXT.bagsFull or (f == 1 and TEXT.bagsOne or M.F(TEXT.bags, f))
	end,
	icon = "Interface\\Icons\\INV_Misc_Bag_08",
	-- (user, 2026-09-30: it stays the whole time the bags are at or under
	-- Free Slots, "even in combat until the space is freed")
	persistent = function()
		local at = Num(M.db and M.db.bagsAt) or 2
		return portrait.free ~= nil and portrait.free <= at
	end,
	fight = function()
		local at = Num(M.db and M.db.bagsAt) or 2
		return portrait.free ~= nil and portrait.free <= at
	end,
	onClick = function()
		local s = Services()
		if s then
			pcall(s.GoTo, s, "vendor")
		end
	end,
}

local TALENTS = {
	key = "talents", label = TEXT.talentsLabel, urgency = 15, hint = TEXT.talentsHint,
	enabled = function() return On("talents") end,
	check = function()
		portrait.points = Num((Ask(_G.GetUnspentTalentPoints)))
		return portrait.points ~= nil and portrait.points > 0
	end,
	text = function()
		return M.F(TEXT.talents, portrait.points or 0)
	end,
	icon = "Interface\\Icons\\Ability_Marksmanship",
	persistent = function(key)
		return (portrait.points or 0) > 0 and StayUp(key)
	end,
}

local WELL_FED_SPELL = 19705
local FED_WARN = 120   -- s: the last two minutes

local function FedLeft()
	local name = Spell(WELL_FED_SPELL, "Well Fed")
	local U = C_UnitAuras
	if not (U and U.GetAuraDataBySpellName) then
		return nil
	end
	local aura = Ask(U.GetAuraDataBySpellName, "player", name, "HELPFUL")
	if type(aura) ~= "table" or Secret(aura) then
		return nil
	end
	local expires = Num(aura.expirationTime)
	if not (expires and expires > 0) then
		return nil
	end
	return expires - GetTime()
end

-- raised again when the last two minutes begin (one timer per change of the
-- buff; a newer ask makes the older one do nothing)
local function FedSchedule(left)
	portrait.fedSerial = portrait.fedSerial + 1
	if left and left > FED_WARN then
		local serial = portrait.fedSerial
		C_Timer.After(left - FED_WARN + 0.5, function()
			if serial == portrait.fedSerial then
				Refresh("wellfed", true)
			end
		end)
	end
end

local WELLFED = {
	key = "wellfed", label = TEXT.wellfedLabel, urgency = 5, hint = TEXT.wellfedHint,
	enabled = function() return On("wellfed") end,
	check = function()
		local left = FedLeft()
		local was = portrait.fedLeft
		portrait.fedLeft = left
		if left and (not was or math.abs((was or 0) - left) > 5) then
			FedSchedule(left)
		end
		return left ~= nil and left > 0 and left <= FED_WARN
	end,
	text = function()
		return M.F(TEXT.wellfed, Clock(math.max(0, portrait.fedLeft or 0)))
	end,
	icon = "Interface\\Icons\\Spell_Misc_Food",
}

--------------------------------------------------------------------------------
-- By the portrait: weapon enchants and buffs (0.17.0; the user's picks of
-- 2026-09-30, MelloUI-BuildData/output/more_ideas_sketch/more_buff_reminders.jpg)
--   Weapon      a poison, an oil or a stone run out on a weapon, or its last
--               two minutes, while you carry one that puts it back
--               (BUFF.ITEMS); the enchant wanted back is the one last seen
--               on that hand, forgotten when another weapon goes there
--   Your Buffs  a buff of your own missing on you (BUFF.CLASS: only the ones
--               you know)
--   Group       your group buffs missing on the others in your group
--               (Arcane Intellect and Divine Spirit only on mana users): how
--               many, their names in the tooltip
-- (user, 2026-09-30: "the missing buffs should also show in combat, outside
-- of combat, and outside of towns"; "clickable to apply") Each stays up while
-- it is wanted, anywhere, fights too (persistent, fight). A fight's auras are
-- the game's secrets (C_Secrets.ShouldAurasBeSecret, asked first): a read
-- that cannot see them keeps the last state it knew, and the group is not
-- read in a fight at all; the weapon's enchant is no secret and is read
-- then too. A click runs its macro (the widget's secure part, `secure`):
-- the weapon's item put back on the hand, the buff cast on you, the group's
-- on the first one missing it -- out of combat (the game places no
-- protected frame in a fight). Each comes up when something goes missing
-- (one more missing while it is up raises it again) and at Core's moments;
-- Not now lasts until all is back on and something goes missing again
-- (dismiss "change").
--------------------------------------------------------------------------------

local BUFF = {
	WARN = 120,           -- s: a weapon enchant's last two minutes
	HANDS = { 16, 17 },   -- the main hand, the off hand
	-- [enchant id] = { the items that put it on } (Tools/weapon_enchants.py,
	-- from the client's own tables; the names are the game's, read when shown)
	ITEMS = {
		[7] = { 2892 },   -- Deadly Poison
		[8] = { 2893 },   -- Deadly Poison II
		[10] = { 2896 },   -- Creeping Anguish
		[11] = { 2927 },   -- Creeping Torment
		[13] = { 2863 },   -- Coarse Sharpening Stone
		[14] = { 2871 },   -- Heavy Sharpening Stone
		[19] = { 3239 },   -- Rough Weightstone
		[20] = { 3240 },   -- Coarse Weightstone
		[21] = { 3241 },   -- Heavy Weightstone
		[22] = { 3775 },   -- Crippling Poison
		[23] = { 6951 },   -- Mind-numbing Poison II
		[25] = { 3824 },   -- Shadow Oil
		[26] = { 3829 },   -- Frost Oil
		[35] = { 5237 },   -- Mind-numbing Poison
		[40] = { 2862, 287978 },   -- Rough Sharpening Stone, Rough Sharpening Stone
		[42] = { 5654 },   -- Instant Toxin
		[323] = { 6947 },   -- Instant Poison
		[324] = { 6949 },   -- Instant Poison II
		[325] = { 6950 },   -- Instant Poison III
		[483] = { 7964 },   -- Solid Sharpening Stone
		[484] = { 7965 },   -- Solid Weightstone
		[603] = { 3776 },   -- Crippling Poison II
		[623] = { 8926 },   -- Instant Poison IV
		[624] = { 8927 },   -- Instant Poison V
		[625] = { 8928 },   -- Instant Poison VI
		[626] = { 8984 },   -- Deadly Poison III
		[627] = { 8985 },   -- Deadly Poison IV
		[643] = { 9186 },   -- Mind-numbing Poison III
		[703] = { 10918 },   -- Wound Poison
		[704] = { 10920 },   -- Wound Poison II
		[705] = { 10921 },   -- Wound Poison III
		[706] = { 10922 },   -- Wound Poison IV
		[1643] = { 12404 },   -- Dense Sharpening Stone
		[1703] = { 12643 },   -- Dense Weightstone
		[1803] = { 1254 },   -- Lesser Firestone
		[1823] = { 13699 },   -- Firestone
		[1824] = { 13700 },   -- Greater Firestone
		[1825] = { 13701 },   -- Major Firestone
		[2506] = { 18262, 287980 },   -- Elemental Sharpening Stone, Elemental Sharpening Stone
		[2623] = { 20744 },   -- Minor Wizard Oil
		[2624] = { 20745 },   -- Minor Mana Oil
		[2625] = { 20747 },   -- Lesser Mana Oil
		[2626] = { 20746, 287979 },   -- Lesser Wizard Oil, Lesser Wizard Oil
		[2627] = { 20750 },   -- Wizard Oil
		[2628] = { 20749 },   -- Brilliant Wizard Oil
		[2629] = { 20748 },   -- Brilliant Mana Oil
		[2630] = { 20844 },   -- Deadly Poison V
		[2684] = { 23122 },   -- Consecrated Sharpening Stone
		[2685] = { 23123 },   -- Blessed Wizard Oil
		[7098] = { 211845 },   -- Blackfathom Sharpening Stone
		[7254] = { 217345 },   -- Sebacious Poison
		[7255] = { 217346 },   -- Numbing Poison
		[7256] = { 217347 },   -- Atrophic Poison
		[7542] = { 226374 },   -- Occult Poison I
		[7644] = { 232611 },   -- Magnificent Trollshine
		[7651] = { 234444 },   -- Occult Poison II
		[8059] = { 5522 },   -- Spellstone
		[8060] = { 13602 },   -- Greater Spellstone
		[8061] = { 13603 },   -- Major Spellstone
		[8698] = { 275067 },   -- Scroll of Imbue Chillknife
		[8700] = { 274947, 277503 },   -- Scroll of Imbue Lesser Flame, Scroll of Imbue Spellbreak
		[8706] = { 277487 },   -- Scroll of Imbue Baleflame
		[8707] = { 277489 },   -- Scroll of Imbue Spark
		[8708] = { 277486 },   -- Scroll of Imbue Striking
		[8709] = { 277485 },   -- Scroll of Imbue Frost
		[8710] = { 277488 },   -- Scroll of Imbue Iceknife
		[8711] = { 277494 },   -- Scroll of Imbue Accuracy
		[8712] = { 277495 },   -- Scroll of Imbue Quickening
		[8713] = { 277497 },   -- Scroll of Imbue Flame
		[8714] = { 277496 },   -- Scroll of Imbue Balefrost
		[8715] = { 277498 },   -- Scroll of Imbue Manablade
		[8716] = { 277500 },   -- Scroll of Imbue Greater Flame
		[8717] = { 277501 },   -- Scroll of Imbue Greater Frost
		[8718] = { 277502 },   -- Scroll of Imbue Precision
	},
	-- (2.1.105; the user: "include sharpening stones, enchants etc") [enchant id] = { the class spells that put it on:
	-- a shaman's imbues, every rank } (Tools/weapon_enchants.py --spells, from the client's own tables)
	SPELLS = {
		[1] = { 8019 },   -- Rockbiter Weapon
		[2] = { 8033 },   -- Frostbrand Weapon
		[3] = { 8030 },   -- Flametongue Weapon
		[4] = { 8027 },   -- Flametongue Weapon
		[5] = { 8024 },   -- Flametongue Weapon
		[6] = { 8018 },   -- Rockbiter Weapon
		[12] = { 8038 },   -- Frostbrand Weapon
		[29] = { 8017 },   -- Rockbiter Weapon
		[283] = { 8232 },   -- Windfury Weapon
		[284] = { 8235 },   -- Windfury Weapon
		[503] = { 10399 },   -- Rockbiter Weapon
		[523] = { 16339 },   -- Flametongue Weapon
		[524] = { 10456 },   -- Frostbrand Weapon
		[525] = { 10486 },   -- Windfury Weapon
		[683] = { 16315 },   -- Rockbiter Weapon
		[1663] = { 16314 },   -- Rockbiter Weapon
		[1664] = { 16316 },   -- Rockbiter Weapon
		[1665] = { 16341 },   -- Flametongue Weapon
		[1666] = { 16342 },   -- Flametongue Weapon
		[1667] = { 16355 },   -- Frostbrand Weapon
		[1668] = { 16356 },   -- Frostbrand Weapon
		[1669] = { 16362 },   -- Windfury Weapon
	},
	-- (2.1.106, Buffs By Name) what an item's use leaves on you when that is not the use's own spell: [the use's spell]
	-- = the spell of the buff that stays -- food: the use is "Nutritious Food", the buff "Well Fed"
	-- (Tools/weapon_enchants.py --leads, from the client's own tables; the names are the game's, read when shown)
	LEADS = {
		[5004] = 19705,   -- Food -> Well Fed (Pine Nut Butter)
		[6974] = 6955,   -- Gnome Camera Connection -> Gnome Car Camera (Gnome Camera Key)
		[7023] = 7022,   -- Goblin Camera Connection -> Goblin Car Camera (Goblin Camera Key)
		[10256] = 19710,   -- Food -> Well Fed (Clamlette Surprise)
		[21149] = 19705,   -- Egg Nog -> Well Fed (Egg Nog)
		[25660] = 25661,   -- Food -> Increased Stamina (Dirge's Kickin' Chimaerok Chops)
		[470362] = 470361,   -- Food -> Increased Spell Damage (Darkclaw Bisque)
		[470369] = 470367,   -- Food -> Increased Healing Power (Smoked Redgill)
		[1225769] = 1225778,   -- Food -> Well Fed (Prowler Steak)
		[1225771] = 1225779,   -- Food -> Well Fed (Filet o' Flank)
		[1225772] = 1225780,   -- Food -> Well Fed (Sunrise Omelette)
		[1248377] = 1248406,   -- Nutritious Food -> Well Fed (Kaldorei Spider Kabob)
		[1248378] = 1248420,   -- Nutritious Food -> Well Fed (Spiced Wolf Meat)
		[1248379] = 1248421,   -- Nutritious Food -> Well Fed (Cooked Crab Claw)
		[1248380] = 1248422,   -- Nutritious Food -> Well Fed (Roasted Boar Meat)
		[1248381] = 1248406,   -- Nutritious Food -> Well Fed (Murloc Fin Soup)
		[1248382] = 1248420,   -- Nutritious Food -> Well Fed (Coyote Steak)
		[1248383] = 1248421,   -- Nutritious Food -> Well Fed (Redridge Goulash)
		[1248384] = 1248422,   -- Nutritious Food -> Well Fed (Goretusk Liver Pie)
		[1248386] = 1248406,   -- Nutritious Food -> Well Fed (Curiously Tasty Omelet)
		[1248387] = 1248420,   -- Nutritious Food -> Well Fed (Seasoned Wolf Kabob)
		[1248388] = 1248421,   -- Nutritious Food -> Well Fed (Roast Raptor)
		[1248389] = 1248422,   -- Nutritious Food -> Well Fed (Succulent Pork Ribs)
		[1248390] = 1248406,   -- Nutritious Food -> Well Fed (Giant Clam Scorcho)
		[1248391] = 1248420,   -- Nutritious Food -> Well Fed (Tasty Lion Steak)
		[1248392] = 1248421,   -- Nutritious Food -> Well Fed (Barbecued Buzzard Wing)
		[1248393] = 1248422,   -- Nutritious Food -> Well Fed (Bear Brisket)
		[1248394] = 1248406,   -- Nutritious Food -> Well Fed (Monster Omelet)
		[1248395] = 1248420,   -- Nutritious Food -> Well Fed (Jungle Stew)
		[1248396] = 1248421,   -- Nutritious Food -> Well Fed (Runn Tum Tuber Surprise)
		[1248397] = 1248422,   -- Nutritious Food -> Well Fed (Savory Stag Sliders)
		[1248398] = 1248406,   -- Nutritious Food -> Well Fed (Savory Turtle Stew)
		[1248399] = 1248420,   -- Nutritious Food -> Well Fed (Flank au Poivre)
		[1248400] = 1248421,   -- Nutritious Food -> Well Fed (Soaring Pamplona)
		[1248401] = 1248422,   -- Nutritious Food -> Well Fed (Smoked Desert Dumplings)
		[1248687] = 1248688,   -- Nutritious Food -> Well Fed (Westfall Stew)
		[1249500] = 1249519,   -- Nutritious Food -> Well Fed (Brilliant Smallfish)
		[1249501] = 1249520,   -- Nutritious Food -> Well Fed (Rainbow Fin Albacore)
		[1249502] = 1249521,   -- Nutritious Food -> Well Fed (Loch Frenzy Delight)
		[1249503] = 1249519,   -- Nutritious Food -> Well Fed (Slitherskin Mackerel)
		[1249504] = 1249520,   -- Nutritious Food -> Well Fed (Smoked Sagefish)
		[1249505] = 1249521,   -- Nutritious Food -> Well Fed (Fillet of Frenzy)
		[1249506] = 1249519,   -- Nutritious Food -> Well Fed (Longjaw Mud Snapper)
		[1249507] = 1249520,   -- Nutritious Food -> Well Fed (Sagefish Delight)
		[1249508] = 1249521,   -- Nutritious Food -> Well Fed (Bristle Whisker Catfish)
		[1249509] = 1249519,   -- Nutritious Food -> Well Fed (Mithril Head Trout)
		[1249510] = 1249520,   -- Nutritious Food -> Well Fed (Briny Seafood Stew)
		[1249511] = 1249521,   -- Nutritious Food -> Well Fed (Rockscale Cod)
		[1249512] = 1249519,   -- Nutritious Food -> Well Fed (Cooked Glossy Mightfish)
		[1249513] = 1249520,   -- Nutritious Food -> Well Fed (Spotted Yellowtail)
		[1249514] = 1249521,   -- Nutritious Food -> Well Fed (Spinefin Halibut)
		[1249515] = 1249519,   -- Nutritious Food -> Well Fed (Poached Sunscale Salmon)
		[1249516] = 1249520,   -- Nutritious Food -> Well Fed (Lobster Stew)
		[1249522] = 1249523,   -- Nutritious Food -> Well Fed (Grilled Squid)
		[1249906] = 1249907,   -- Nutritious Drink -> Well Fed (Goldthorn Tea)
		[1249914] = 1249926,   -- Nutritious Drink -> Well Fed (Venomous Smoothie)
		[1249915] = 1249926,   -- Nutritious Drink -> Well Fed (Slimy Smoothie)
		[1249916] = 1249926,   -- Nutritious Drink -> Well Fed (Mrrggl Smrrthle)
		[1249917] = 1249926,   -- Nutritious Drink -> Well Fed (Calcified Smoothie)
		[1249918] = 1249926,   -- Nutritious Drink -> Well Fed (Spicy Smoothie)
		[1249919] = 1249926,   -- Nutritious Drink -> Well Fed (Wicked Smoothie)
		[1249920] = 1249927,   -- Nutritious Drink -> Well Fed (Peace Tea)
		[1249921] = 1249927,   -- Nutritious Drink -> Well Fed (Royal Tea)
		[1249922] = 1249927,   -- Nutritious Drink -> Well Fed (Root Tea)
		[1249923] = 1249927,   -- Nutritious Drink -> Well Fed (Triage Tea)
		[1249924] = 1249927,   -- Nutritious Drink -> Well Fed (Sunny Tea)
		[1249925] = 1249927,   -- Nutritious Drink -> Well Fed (Sage's Tea)
		[1294006] = 1294007,   -- Nutritious Food -> Well Fed (Sweetpaw Jam)
		[1319311] = 1319310,   -- Nutritious Food -> Well Fed (Plated Armorfish)
	},
	-- (2.1.106, Buffs By Name; the user: "Scroll of Intellect and Arcane Intellect cant be on together, neither does
	-- elixir of wisdom, those 3 collide with eachother") the plain single-stat buffs a player casts or uses -- a scroll's,
	-- an elixir's, a class's -- by the stat they raise: [stat] = { spell, ... } (0 strength, 1 agility, 2 stamina,
	-- 3 intellect, 4 spirit). This client keeps one of a stat on at a time: one place a stat, BUFF.Named.Slot
	-- (Tools/weapon_enchants.py --stats, from the client's own tables; the names are the game's, read when shown)
	STATS = {
		-- Elixir of Strength, Greater Strength, Juju Power, Lesser Strength, Permanent R.O.I.D.S., Rage of Ages,
		-- Strength
		[0] = { 2367, 3164, 8118, 8119, 8120, 10667, 11405, 12179, 16323, 30178, 1250984, },
		-- Agility, Greater Agility, Guile of the Raptor, Lesser Agility, Permanent Ground Scorpok Assay,
		-- Strike of the Scorpok
		[1] = { 2374, 3160, 4318, 8115, 8116, 8117, 10669, 11328, 11334, 12174, 30173, },
		-- Commanding Shout, Greater Mark of the Dawn, Lesser Mark of the Dawn, Mark of the Dawn,
		-- Permanent Lung Juice Cocktail, Power Word: Fortitude, Prayer of Fortitude, Spirit of Boar, Stamina,
		-- Thunderbrew
		[2] = { 1243, 1244, 1245, 2791, 5257, 8099, 8100, 8101, 10668, 10937, 10938, 12178, 21562, 21564, 30088,
			30089, 30090, 30164, 403215, },
		-- Arcane Brilliance, Arcane Intellect, Elixir of Endless Intellect, Elixir of Intellect,
		-- Elixir of Lesser Intellect, Greater Intellect, Infallible Mind, Intellect, Juju Guile, Lesser Intellect,
		-- Permanent Cerebral Cortex Compound
		[3] = { 1459, 1460, 1461, 3166, 8096, 8097, 8098, 10156, 10157, 10692, 11396, 12176, 16327, 23028, 30175,
			1250988, 1250989, 1327736, },
		-- Crystal Force, Divine Spirit, Elixir of Greater Spirit, Elixir of Lesser Spirit, Elixir of Minor Spirit,
		-- Elixir of Spirit, Permanent Gizzard Gum, Prayer of Spirit, Serenity, Spirit, Spiritual Domination
		[4] = { 8112, 8113, 8114, 10693, 12177, 14752, 14818, 14819, 15231, 27681, 27841, 30177, 1250974, 1250976,
			1250978, 1250979, 1291103, },
	},
	-- (2.1.105) a weapon's places: a hand's stone, oil or poison (its slot) and its imbue (100 + its slot) -- Forever keeps
	-- both on one weapon; the hands' names in Enum.WeaponSlot
	PLACES = { 16, 17, 116, 117 },
	WS = { [16] = "MainHand", [17] = "OffHand" },
	-- [class] = its buffs: spells[1] is the one cast (known? its name and
	-- icon); any other in the list counts as on (the group version, another
	-- armor). any: one of them known and on is enough, named as the one last
	-- seen (else the first known). group: on the others too, "all" or "mana"
	-- (only those who use mana)
	CLASS = {
		MAGE = {
			{ spells = { 1459, 23028 }, group = "mana" },   -- Arcane Intellect, Arcane Brilliance
			{ spells = { 7302, 168, 6117 }, any = true },   -- Ice Armor, Frost Armor, Mage Armor
		},
		PRIEST = {
			{ spells = { 1243, 21562 }, group = "all" },    -- Power Word: Fortitude, Prayer of Fortitude
			{ spells = { 14752, 27681 }, group = "mana" },  -- Divine Spirit, Prayer of Spirit
			{ spells = { 588 } },                            -- Inner Fire
		},
		DRUID = {
			{ spells = { 1126, 21849 }, group = "all" },    -- Mark of the Wild, Gift of the Wild
		},
		WARLOCK = {
			{ spells = { 706, 687 }, any = true },           -- Demon Armor, Demon Skin
		},
	},
	MANA = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, SHAMAN = true, PALADIN = true, HUNTER = true },
	PARTY = {}, RAID = {},   -- the group's unit tokens, made once
	NAMES_SHOWN = 5,         -- names in a tooltip line before "and 3 more"
}
for i = 1, 4 do
	BUFF.PARTY[i] = "party" .. i
end
for i = 1, 40 do
	BUFF.RAID[i] = "raid" .. i
end

local weapon = { seen = {}, item = {}, want = {}, left = {}, name = {}, carried = {}, wanted = false, due = nil,
	serial = 0, now = {}, nowLeft = {}, spell = {}, blind = {},   -- (by place: BUFF.PLACES)
	fresh = {} }   -- (2.1.106: a place wanted for a typed item never seen on it -- "is missing", not "ran out")
local buffs = { class = nil, mine = {}, missing = {}, scratch = {}, had = {}, seen = {}, died = false, active = false,
	places = {} }
local group = { lists = {}, order = {}, count = 0, units = {}, active = false }

local function Known(id)
	local k = Ask(_G.IsPlayerSpell or _G.IsSpellKnown, id)
	return not Secret(k) and k == true
end

-- the item carried that puts this enchant back on, or nil
local function Carried(enchant)
	local list = BUFF.ITEMS[enchant]
	local count = (_G.C_Item and _G.C_Item.GetItemCount) or _G.GetItemCount
	if not list then
		return nil
	end
	for i = 1, #list do
		local n = Num((Ask(count, list[i])))
		if n and n > 0 then
			return list[i]
		end
	end
	return nil
end

local function ItemName(item)
	local byID = _G.C_Item and _G.C_Item.GetItemNameByID
	local name = byID and Text((Ask(byID, item)))
	if not name then
		name = Text((Ask(_G.GetItemInfo, item)))
	end
	return name
end

-- raised again when a hand's last two minutes begin (one timer per new due
-- time; a newer ask makes an older one do nothing)
local function WeaponSchedule(due)
	weapon.serial = weapon.serial + 1
	weapon.due = due
	if due then
		local serial = weapon.serial
		C_Timer.After(math.max(0, due - GetTime()) + 0.5, function()
			if serial == weapon.serial then
				Refresh("weapon", true)
			end
		end)
	end
end

-- (2.1.105) the hands' timed enchants now, by place (BUFF.PLACES): weapon.now[place] its enchant, weapon.nowLeft[place]
-- its seconds left. C_Item.GetWeaponEnchantInfo lists both of a weapon's (a stone's, oil's or poison's and a shaman's
-- imbue: the old global misses the imbue, memory forever-weapon-enchants), the old global where it is missing; an
-- enchant neither BUFF.ITEMS nor BUFF.SPELLS knows is no place's. A hand read secret is blind (its places kept as they
-- were). false when the game cannot say
function BUFF.WeaponNow()
	local now, left = weapon.now, weapon.nowLeft
	for _, p in ipairs(BUFF.PLACES) do
		now[p], left[p] = nil, nil
	end
	local function Put(slot, id, ms)
		id, ms = Num(id), Num(ms)
		local p = id and (BUFF.ITEMS[id] and slot or BUFF.SPELLS[id] and 100 + slot) or nil
		if p then
			now[p], left[p] = id, ms and ms / 1000 or nil
		end
	end
	local CI, E = _G.C_Item, _G.Enum
	local ws = type(E) == "table" and E.WeaponSlot or nil
	if type(CI) == "table" and CI.GetWeaponEnchantInfo and type(ws) == "table" then
		for _, slot in ipairs(BUFF.HANDS) do
			local list = Ask(CI.GetWeaponEnchantInfo, ws[BUFF.WS[slot]])
			weapon.blind[slot] = Secret(list) or type(list) ~= "table" or nil
			if not weapon.blind[slot] then
				for _, e in ipairs(list) do
					local has = type(e) == "table" and e.hasEnchant
					if Secret(has) then
						weapon.blind[slot] = true
					elseif has == true then
						Put(slot, e.enchantID, e.timeLeft)
					end
				end
			end
		end
		return true
	end
	local ok, mh, mhLeft, _, mhID, oh, ohLeft, _, ohID = pcall(_G.GetWeaponEnchantInfo)
	if not ok then
		return false
	end
	weapon.blind[16] = (Secret(mh) or Secret(mhLeft) or Secret(mhID)) or nil
	weapon.blind[17] = (Secret(oh) or Secret(ohLeft) or Secret(ohID)) or nil
	if not weapon.blind[16] and mh then
		Put(16, mhID, mhLeft)
	end
	if not weapon.blind[17] and oh then
		Put(17, ohID, ohLeft)
	end
	return true
end

-- the hands' timed enchants: each place's one seen, run out or in its last two minutes, and whether one to put back is
-- carried (a stone, an oil, a poison: its item) or known (an imbue: its spell)
local function WeaponRead()
	if not BUFF.WeaponNow() then
		return false
	end
	local wanted, soonest = false, nil
	for _, p in ipairs(BUFF.PLACES) do
		local slot = p > 100 and p - 100 or p
		-- (another weapon in the hand: the old one's enchant is not its to miss)
		local item = Num((Ask(_G.GetInventoryItemID, "player", slot)))
		if item ~= weapon.item[p] then
			weapon.item[p], weapon.seen[p] = item, nil
		end
		if not weapon.blind[slot] then
			weapon.want[p], weapon.left[p], weapon.name[p], weapon.carried[p], weapon.spell[p] = nil, nil, nil, nil, nil
			weapon.fresh[p] = nil
			local id, secs = weapon.now[p], weapon.nowLeft[p]
			if id then
				weapon.seen[p] = id
			end
			local seen = weapon.seen[p]
			-- (2.1.106, Buffs By Name; the user: "select which one goes into which weapon slot") an oil, a stone or a
			-- poison typed there for this hand, while one is carried, is the one wanted on it, whatever was last seen:
			-- with nothing on the weapon, or in the last two minutes of one of its name. Another enchant on the
			-- weapon is left alone until it runs out
			local pick, typed
			if p < 100 then
				pick, typed = BUFF.Named.HandWant(slot, item)
			end
			if pick then
				if not id or (secs and secs <= BUFF.WARN and BUFF.Named.Mine(typed, id)) then
					weapon.want[p], weapon.name[p], weapon.carried[p] = true, ItemName(pick), pick
					weapon.left[p] = id and secs or nil
					weapon.fresh[p] = (not id and not (seen and BUFF.Named.Mine(typed, seen))) or nil
					wanted = true
				end
			elseif seen and (not id or (secs and secs <= BUFF.WARN)) then
				if p > 100 then
					local spells = BUFF.SPELLS[seen]
					local spell = spells and spells[1]
					if spell and Known(spell) then
						weapon.want[p], weapon.spell[p] = true, Spell(spell)
						weapon.name[p] = weapon.spell[p]
						weapon.left[p] = id and secs or nil
						wanted = true
					end
				else
					local carried = Carried(seen)
					if carried then
						weapon.want[p], weapon.name[p], weapon.carried[p] = true, ItemName(carried), carried
						weapon.left[p] = id and secs or nil
						wanted = true
					end
				end
			end
			if secs and secs > BUFF.WARN then
				local due = GetTime() + secs - BUFF.WARN
				soonest = (soonest == nil or due < soonest) and due or soonest
			end
		elseif weapon.want[p] then
			wanted = true   -- (a hand read secret: as it was)
		end
	end
	if soonest ~= weapon.due and (soonest == nil or weapon.due == nil or math.abs(soonest - weapon.due) > 5) then
		WeaponSchedule(soonest)
	end
	weapon.wanted = wanted
	return wanted
end

-- the first place wanted (main hand first, its item enchant before its imbue), and the n-th
function BUFF.WeaponWanted(n)
	n = n or 1
	local order = { 16, 116, 17, 117 }
	for _, p in ipairs(order) do
		if weapon.want[p] then
			n = n - 1
			if n == 0 then
				return p
			end
		end
	end
	return nil
end

local function WeaponLine(p)
	local slot = p > 100 and p - 100 or p
	local hand = slot == BUFF.HANDS[1] and TEXT.mainHand or TEXT.offHand
	local name = weapon.name[p] or TEXT.anEnchant
	if weapon.left[p] then
		return M.F(TEXT.weaponLeft, hand, name, Clock(math.max(0, weapon.left[p])))
	end
	return M.F(weapon.fresh[p] and TEXT.weaponMissing or TEXT.weaponOut, hand, name)
end

-- whether the game shows auras plainly now (out of combat, and not held
-- secret: an encounter, PvP)
local function AurasOpen()
	local S = _G.C_Secrets
	if S and type(S.ShouldAurasBeSecret) == "function" then
		local secret = Ask(S.ShouldAurasBeSecret)
		return not Secret(secret) and secret == false
	end
	return not InCombatLockdown()   -- (a client that cannot say: closed in a fight)
end

-- the player's class buffs known now (read at each check: a rank or a talent
-- learned meanwhile)
local function MyBuffs()
	if buffs.class == nil then
		local _, class = Ask(UnitClass, "player")
		buffs.class = (not Secret(class) and type(class) == "string") and class or false
	end
	local list = buffs.class and BUFF.CLASS[buffs.class]
	wipe(buffs.mine)
	for i = 1, list and #list or 0 do
		local b = list[i]
		local known = false
		for j = 1, b.any and #b.spells or 1 do
			known = known or Known(b.spells[j])
		end
		if known then
			buffs.mine[#buffs.mine + 1] = b
		end
	end
	-- (2.1.106) the buffs typed in Buffs By Name, after the class's own
	local named = BUFF.Named.List()
	for i = 1, #named do
		buffs.mine[#buffs.mine + 1] = named[i]
	end
	return buffs.mine
end

-- (2.1.28; Emghey: "pick which buffs you receive reminders about"; the user's pick B of buff_picks_sketch) a buff left out
-- of a reminder: buffOff[its spell cast] (on you), groupBuffOff (on the group) -- (2.1.114) this character's own picks,
-- M.Mine --; every buff on at first. The
-- option's rows: a heading naming the two columns, then a row per buff of your class (its icon, its name, the others it
-- counts -- the armors --, a switch for you and, a buff for the others, one for the group)
local Picks = { ICON = 18, YOU_X = -75, GROUP_X = -25 }   -- (the columns' middles from the row's right: the switches'
                                                          -- 26 px, the configurator's 12 px edge, 24 px between)
M.BuffPicks = Picks

function Picks.On(b, field)
	local t = M.Mine.Get(field)
	return not (t and t[b.spells[1]])
end

function Picks.List()
	local _, class = Ask(UnitClass, "player")
	return (not Secret(class) and type(class) == "string") and BUFF.CLASS[class] or nil
end

function Picks.Height()
	local list = Picks.List()
	return (list and #list + 1 or 1) * MelloUI.Widgets.ROW_HEIGHT
end

function Picks.Switch(r, b, field, x)
	local W, id = MelloUI.Widgets, b.spells[1]
	local sw = W.Switch(r, function()
		return Picks.On(b, field)
	end, function(on)
		local t = {}
		for k, v in pairs(M.Mine.Get(field) or t) do
			t[k] = v
		end
		t[id] = (not on) and true or nil
		M.Mine.Set(field, next(t) ~= nil and t or nil)
	end)
	sw:SetPoint("CENTER", r, "RIGHT", x, 0)
	sw:Refresh()   -- (2.1.104: a canvas's switch shows its state from the start -- the configurator refreshes no canvas)
	return sw
end

function Picks.Build(canvas)
	local W = MelloUI.Widgets
	local list = Picks.List()
	if not list then
		W.Row(canvas, 0, W.ROW_HEIGHT, TEXT.picksNone, nil, nil)
		return
	end
	local head = W.Row(canvas, 0, W.ROW_HEIGHT, "", nil, nil)
	W.Text(head, "GameFontHighlightSmall", W.Tr(TEXT.picksYou), "text"):SetPoint("CENTER", head, "RIGHT", Picks.YOU_X, 0)
	W.Text(head, "GameFontHighlightSmall", W.Tr(TEXT.picksGroup), "text"):SetPoint("CENTER", head, "RIGHT", Picks.GROUP_X, 0)
	for i, b in ipairs(list) do
		local alt
		if b.any and #b.spells > 1 then
			local others = {}
			for j = 2, #b.spells do
				others[#others + 1] = Spell(b.spells[j], nil)
			end
			alt = #others > 0 and W.Tr(TEXT.picksOr):format(table.concat(others, ", ")) or nil
		end
		local r = W.Row(canvas, i * W.ROW_HEIGHT, W.ROW_HEIGHT, Spell(b.spells[1], tostring(b.spells[1])), alt, nil,
			{ indent = Picks.ICON + 6 })
		W.IconBox(r, Picks.ICON, SpellIcon(b.spells[1])):SetPoint("LEFT", r, "LEFT", 12, 0)
		Picks.Switch(r, b, "buffOff", Picks.YOU_X)
		if b.group then
			Picks.Switch(r, b, "groupBuffOff", Picks.GROUP_X)
		else
			W.Text(r, "GameFontHighlight", "-", "text"):SetPoint("CENTER", r, "RIGHT", Picks.GROUP_X, 0)
		end
	end
end

--------------------------------------------------------------------------------
-- (2.1.106; the user: "give the people the option to pick and choose which buffs they want to get notified not having,
-- for example, i have a lot of Scrolls, elixirs oils, food etc ... these scrolls also have ranks, but i want them to
-- function for all ranks if i type that in") Buffs By Name: buffs the player types, watched by Your Buffs with the
-- class's own (buffNames: entries { name, spell, item }; 2.1.114: this character's own, M.Mine). What is typed:
--   an item's name   one carried (its name, with or without its rank: "Scroll of Intellect" finds "Scroll of
--                    Intellect III"), else one the game knows by that name. Its buff is its use's spell, or what that
--                    use leaves on you (BUFF.LEADS: food's Well Fed); `item` its ID, `spell` the buff's spell
--   a spell ID       that spell's buff (`spell`)
--   another name     a spell the character knows (`spell`), else the buff's own name, as its tooltip shows it
-- A buff is on while an aura of its NAME is on you (the spell's name, read from the game: every rank carries it, and
-- a client in another language names it itself). An item's is asked only while one is carried, as Weapon Buffs does:
-- the item typed or another rank of it (the same name but for the rank, the same buff), a click using the highest
-- your level may use. A name typed before its item was ever carried is watched as a buff's name until the item is in
-- the bags (Named.BagsChanged).
-- (the user, of a refused oil: "there seems to be a limit") A weapon's stone, oil or poison typed (an item of
-- BUFF.ITEMS: no spell, its `item`) is no buff: Weapon Buffs wants its enchant on the main hand while none was seen
-- there (Named.WeaponWant, WeaponRead) -- one reminder for a weapon's enchant, never two.
-- (the user: "we should set the limit to 50 entries") Named.MAX entries at most.
-- (In a block: the file is near Lua's 200 locals)
--------------------------------------------------------------------------------
do
	local Named = {
		MAX = 50,        -- entries at most (the user's number)
		list = {},       -- the typed buffs as Your Buffs reads them (see Named.List)
		hands = {},      -- the typed weapon items (an oil, a stone, a poison): Weapon Buffs', not Your Buffs'
		src = false,     -- the saved list those were made from
		fam = {},        -- the bags now: [an item's name without its rank, lower case] = { item IDs }
		famOK = false,   -- read since the bags last changed
		baseOf = {},     -- [item ID] = that name (kept: an item's name does not change)
		slotNames = {},  -- [a stat] = the names of its plain buffs (see Named.SlotOn)
		STAT_SPELL = { [0] = 8118, [1] = 8115, [2] = 8099, [3] = 8096, [4] = 8112 },   -- (each stat's scroll buff)
		NONE = {},
		ICON = "Interface\\Icons\\INV_Misc_QuestionMark",
	}
	BUFF.Named = Named
	M.BuffNames = Named   -- (Buffs By Name's rows; the tests)

	local function Trim(s)
		return type(s) == "string" and (s:gsub("^%s+", ""):gsub("%s+$", "")) or ""
	end

	-- a name without its rank ("Scroll of Intellect III" -> "Scroll of Intellect")
	function Named.NoRank(name)
		return (name:gsub("%s+[IVX]+$", ""))
	end

	-- the saved entries
	function Named.Saved()
		return M.Mine.Get("buffNames") or Named.NONE
	end

	-- the buff an item's use leaves on you: its spell (nil: the game names no use of it)
	function Named.BuffOf(item)
		local f = (_G.C_Item and _G.C_Item.GetItemSpell) or _G.GetItemSpell
		local _, use = Ask(f, item)
		use = Num(use)
		return use and (BUFF.LEADS[use] or use) or nil
	end

	-- the bags' items by their names without rank; read again after the bags changed (an item the game cannot name yet
	-- is read again at the next ask)
	function Named.Bags()
		local fam = Named.fam
		if Named.famOK then
			return fam
		end
		for _, t in pairs(fam) do
			wipe(t)
		end
		local C = _G.C_Container
		local slots = (C and C.GetContainerNumSlots) or _G.GetContainerNumSlots
		local idAt = (C and C.GetContainerItemID) or _G.GetContainerItemID
		local all = true
		for bag = 0, NUM_BAGS do
			for slot = 1, Num((Ask(slots, bag))) or 0 do
				local id = Num((Ask(idAt, bag, slot)))
				if id then
					local base = Named.baseOf[id]
					if not base then
						local name = ItemName(id)
						base = name and Named.NoRank(name):lower() or nil
						Named.baseOf[id] = base
						all = all and base ~= nil
					end
					if base then
						local t = fam[base]
						if not t then
							t = {}
							fam[base] = t
						end
						local has = false
						for i = 1, #t do
							has = has or t[i] == id
						end
						if not has then
							t[#t + 1] = id
						end
					end
				end
			end
		end
		Named.famOK = all
		return fam
	end

	-- the carried items of a typed name, whatever its rank (typed in any case: "scroll of intellect ii")
	function Named.InBags(text)
		local fam, low = Named.Bags(), text:lower()
		return fam[low] or fam[(low:gsub("%s+[ivx]+$", ""))]
	end

	-- the typed buffs as Your Buffs reads them, after the class's own: { typed = true, label (as typed), aura (the
	-- buff's name), spells = { its spell }, item, base }. The same tables until the list changes: the reminder knows a
	-- buff by its table
	-- (a typed weapon item -- an oil, a stone, a poison -- is not among them: Named.hands, Weapon Buffs')
	function Named.List()
		local src = Named.Saved()
		if Named.src ~= src then
			Named.src = src
			wipe(Named.list)
			wipe(Named.hands)
			for i = 1, #src do
				local e = src[i]
				local name = type(e) == "table" and Text(e.name) or nil
				if name and name ~= "" then
					local spell, item = Num(e.spell), Num(e.item)
					local aura = (spell and Spell(spell)) or name
					local into = (item and Named.Weapon(item)) and Named.hands or Named.list
					into[#into + 1] = { typed = true, label = name, aura = aura, auraLow = aura:lower(), spells = { spell },
						item = item, base = Named.NoRank(name):lower(), hand = Named.Hand(e) }
				end
			end
		end
		return Named.list
	end

	-- the carried item of a typed one's name (but for the rank) that fits, the highest your level may use
	local function Best(b, fits)
		if not b.named then
			-- (the item's own name, as this client spells it: the typed one until the game says)
			local name = ItemName(b.item)
			if name then
				b.base, b.named = Named.NoRank(name):lower(), true
			end
		end
		local t = Named.Bags()[b.base]
		if not t then
			return nil
		end
		local level = Num((Ask(_G.UnitLevel, "player"))) or 0
		local info = (_G.C_Item and _G.C_Item.GetItemInfo) or _G.GetItemInfo
		local best, bestAt
		for i = 1, #t do
			if fits(b, t[i]) then
				local ok, _, _, _, _, min = pcall(info, t[i])
				min = ok and Num(min) or 0
				if min <= level and (not bestAt or min > bestAt) then
					best, bestAt = t[i], min
				end
			end
		end
		return best
	end

	local function SameBuff(b, item)
		local buff = Named.BuffOf(item)
		local name = buff and Spell(buff)
		return name ~= nil and name:lower() == b.auraLow
	end

	local function ForWeapon(_, item)
		return Named.Weapon(item) ~= nil
	end

	-- the item a click uses for an item's buff: one of its name (but for the rank) that leaves this buff, the highest
	-- your level may use; nil when none is carried
	function Named.Carried(b)
		return b.item and Best(b, SameBuff) or nil
	end

	-- (the user: "we need to make sure that people can select which one goes into which weapon slot, especially with
	-- classes that can dual wield weapons") the hand a typed weapon item is for: "main" (at first), "off" or "both"
	function Named.Hand(e)
		local h = type(e) == "table" and e.hand or nil
		return (h == "off" or h == "both") and h or "main"
	end

	-- the typed weapon item Weapon Buffs wants on that hand (16, 17; `worn` the item in it): the first one typed for it
	-- that is carried -- the item to use (the highest of its name your level may use) and the typed one. nil: none
	-- typed for it, none carried, or no weapon in that hand (a shield, a held item: the game's own item class; a main
	-- hand the game cannot name yet counts as one)
	function Named.HandWant(slot, worn)
		Named.List()
		if #Named.hands == 0 or not worn then
			return nil
		end
		local main = slot == BUFF.HANDS[1]
		local instant = _G.C_Item and _G.C_Item.GetItemInfoInstant
		local ok, _, _, _, _, _, class = pcall(instant, worn)
		class = ok and Num(class) or nil
		if class ~= 2 and not (class == nil and main) then
			return nil
		end
		for i = 1, #Named.hands do
			local b = Named.hands[i]
			if b.hand == "both" or b.hand == (main and "main" or "off") then
				local item = Best(b, ForWeapon)
				if item then
					return item, b
				end
			end
		end
		return nil
	end

	-- an enchant on a weapon is this typed item's: its own, or a carried rank's of its name
	function Named.Mine(b, enchant)
		if Named.Weapon(b.item) == enchant then
			return true
		end
		local t = Named.Bags()[b.base]
		for i = 1, t and #t or 0 do
			if Named.Weapon(t[i]) == enchant then
				return true
			end
		end
		return false
	end

	-- a typed weapon item's hand set (its row's list)
	function Named.SetHand(i, hand)
		local list = {}
		for j, o in ipairs(Named.Saved()) do
			if j == i and type(o) == "table" then
				o = { name = o.name, spell = o.spell, item = o.item, hand = hand ~= "main" and hand or nil }
			end
			list[j] = o
		end
		M.Mine.Set("buffNames", list)
	end

	-- a buff's picture: its item's, else its spell's
	function Named.Icon(e)
		local item, spell = Num(e.item), Num(e.spell or (e.spells and e.spells[1]))
		local byID = _G.C_Item and _G.C_Item.GetItemIconByID
		local t = item and byID and Ask(byID, item) or nil
		if Secret(t) or not t then
			t = spell and SpellIcon(spell) or nil
		end
		return t or Named.ICON
	end

	-- the timed enchant an item puts on a weapon (Weapon Buffs' table, turned round once); nil for any other item
	function Named.Weapon(item)
		local map = Named.enchantOf
		if not map then
			map = {}
			for enchant, list in pairs(BUFF.ITEMS) do
				for i = 1, #list do
					map[list[i]] = enchant
				end
			end
			Named.enchantOf = map
		end
		return map[item]
	end

	-- (the user: "Scroll of Intellect and Arcane Intellect cant be on together, neither does elixir of wisdom, those 3
	-- collide with eachother") The place a buff holds: a plain single-stat buff's stat (BUFF.STATS -- this client keeps
	-- one of a stat on at a time), nil for any other buff. One of a place on is enough for every buff of that place,
	-- the class's own too (BuffsRead); with none on, the first one asked is the one missing -- the class's before a
	-- typed one, a typed one before those under it
	function Named.Slot(spell)
		local map = Named.slotOf
		if not map then
			map = {}
			for stat, list in pairs(BUFF.STATS) do
				for i = 1, #list do
					map[list[i]] = stat
				end
			end
			Named.slotOf = map
		end
		return spell and map[spell] or nil
	end

	-- a buff of that place on the player: true, false, or nil (a secret answer). Asked by the names of the place's
	-- spells, read from the game once (every rank carries its name)
	function Named.SlotOn(slot)
		local names = Named.slotNames[slot]
		if not names then
			local seen = {}
			names = {}
			for _, id in ipairs(BUFF.STATS[slot]) do
				local n = Spell(id)
				if n and not seen[n] then
					seen[n] = true
					names[#names + 1] = n
				end
			end
			Named.slotNames[slot] = names
		end
		local U = C_UnitAuras
		if not (U and U.GetAuraDataBySpellName) then
			return nil
		end
		for i = 1, #names do
			local aura = Ask(U.GetAuraDataBySpellName, "player", names[i], "HELPFUL")
			if Secret(aura) then
				return nil
			end
			if type(aura) == "table" then
				return true
			end
		end
		return false
	end

	-- a place's name as the game writes it: its stat's (the name of that stat's scroll buff: "Intellect")
	function Named.SlotName(slot)
		return Spell(Named.STAT_SPELL[slot], "")
	end

	-- a typed text as an entry { name, spell, item }; nil and why when it is nothing to watch
	function Named.Resolve(typed)
		typed = Trim(typed)
		if typed == "" then
			return nil
		end
		local Typed = MelloUI.Widgets.SpellTyped
		if tonumber(typed) then
			local name, id = Typed(typed)
			if not name then
				return nil, TEXT.namedNoSpell
			end
			return { name = name, spell = id }
		end
		-- an item: one carried of that name (whatever its rank), else one the game knows by that name (the bags read
		-- now: with nothing typed yet no bag change was heard)
		Named.famOK = false
		local t = Named.InBags(typed)
		local item = t and t[1] or nil
		if not item then
			local instant = _G.C_Item and _G.C_Item.GetItemInfoInstant
			item = Num((Ask(instant, typed)))
		end
		if item then
			local name = ItemName(item)
			name = name and Named.NoRank(name) or typed
			if Named.Weapon(item) then
				return { name = name, item = item }   -- (an oil, a stone, a poison: Weapon Buffs', on the main hand)
			end
			local buff = Named.BuffOf(item)
			if not buff then
				return nil, TEXT.namedNoBuff
			end
			return { name = name, spell = buff, item = item }
		end
		local name, id = Typed(typed)
		return { name = name or typed, spell = id }
	end

	-- the buff an entry watches, lower case (two entries of one buff are one)
	local function AuraOf(e)
		local spell = Num(e.spell)
		return ((spell and Spell(spell)) or Text(e.name) or ""):lower()
	end

	function Named.Add(typed)
		local e, why = Named.Resolve(typed)
		if not e then
			return false, why
		end
		local list, aura = {}, AuraOf(e)
		for _, o in ipairs(Named.Saved()) do
			if type(o) == "table" then
				if AuraOf(o) == aura then
					return false, TEXT.namedHave
				end
				list[#list + 1] = o
			end
		end
		if #list >= Named.MAX then
			return false, M.F(TEXT.namedFull, Named.MAX)
		end
		list[#list + 1] = e
		M.Mine.Set("buffNames", list)
		return true
	end

	function Named.Remove(i)
		local list = {}
		for j, o in ipairs(Named.Saved()) do
			if j ~= i then
				list[#list + 1] = o
			end
		end
		M.Mine.Set("buffNames", #list > 0 and list or nil)
	end

	-- the bags changed: read again at the next ask; a name typed before its item was ever carried becomes that item's
	-- buff once one is in the bags
	function Named.BagsChanged()
		Named.famOK = false
		local saved, list = Named.Saved(), nil
		for i = 1, #saved do
			local o = saved[i]
			if type(o) == "table" and not Num(o.spell) and not Num(o.item) and Text(o.name) then
				local t = Named.InBags(o.name)
				local item = t and t[1]
				local hand = item and Named.Weapon(item) ~= nil
				local buff = item and not hand and Named.BuffOf(item) or nil
				if buff or hand then
					if not list then
						list = {}
						for j = 1, #saved do
							list[j] = saved[j]
						end
					end
					list[i] = { name = o.name, spell = buff, item = item }
				end
			end
		end
		if list then
			M.Mine.Set("buffNames", list)
		end
	end

	-- Buffs By Name: the box and a row per typed buff (W.SpellList, as Track By Name's), each row saying what it watches
	function Named.Height()
		return (1 + #Named.Saved()) * MelloUI.Widgets.ROW_HEIGHT
	end

	function Named.Names()
		local names = {}
		for i, o in ipairs(Named.Saved()) do
			names[i] = type(o) == "table" and Text(o.name) or "?"
		end
		return names
	end

	function Named.Build(canvas)
		local W = MelloUI.Widgets
		local hands = { { value = "main", label = M.Tr(TEXT.mainHand) }, { value = "off", label = M.Tr(TEXT.offHand) },
			{ value = "both", label = M.Tr(TEXT.bothHands) } }
		W.SpellList(canvas, { label = TEXT.namedAddLabel, tip = TEXT.namedAddTip, hint = TEXT.namedAddHint,
			add = TEXT.trackAdd, remove = TEXT.trackRemove, names = Named.Names, added = Named.Add, removed = Named.Remove,
			-- a weapon item's row: the hand it goes on, picked from a list left of Remove
			rowMore = function(r, _, i)
				local o = Named.Saved()[i]
				local item = type(o) == "table" and Num(o.item) or nil
				local hand = item ~= nil and Named.Weapon(item) ~= nil
				if hand and not r.hand then
					r.hand = W.Dropdown(r, 120, function()
						return Named.Hand(Named.Saved()[r.index])
					end, function(v)
						Named.SetHand(r.index, v)
					end, hands, { default = M.Tr(TEXT.mainHand) })
					r.hand:SetPoint("RIGHT", r.remove, "LEFT", -8, 0)
				end
				if r.hand then
					r.hand:SetShown(hand)
					if hand then
						r.hand:Refresh()
					end
				end
			end,
			icon = function(_, i)
				local o = Named.Saved()[i]
				return type(o) == "table" and Named.Icon(o) or Named.ICON
			end,
			rowTipOf = function(_, i)
				local o = Named.Saved()[i]
				local spell = type(o) == "table" and Num(o.spell) or nil
				local item = type(o) == "table" and Num(o.item) or nil
				local aura = spell and Spell(spell) or nil
				if item and Named.Weapon(item) then
					return M.Tr(TEXT.namedHand)
				elseif not aura then
					return M.Tr(TEXT.namedName)
				end
				-- (a plain single-stat buff says what else takes its place)
				local slot = Named.Slot(spell)
				if slot then
					return M.F(item and TEXT.namedItemSlot or TEXT.namedSpellSlot, aura, Named.SlotName(slot))
				end
				return M.F(item and TEXT.namedItem or TEXT.namedSpell, aura)
			end, height = Named.Height })
	end
end

-- one of a buff's spells on the unit: true (and which), false, or nil (not
-- known: a secret answer). (2.1.106) A typed buff (Buffs By Name) is asked by the name it watches
local function Wears(unit, b)
	local U = C_UnitAuras
	if not (U and U.GetAuraDataBySpellName) then
		return nil
	end
	for i = 1, b.aura and 1 or #b.spells do
		local id = b.spells[i]
		local name = b.aura or Spell(id)
		if name then
			local aura = Ask(U.GetAuraDataBySpellName, unit, name, "HELPFUL")
			if Secret(aura) then
				return nil
			end
			if type(aura) == "table" then
				return true, id
			end
		end
	end
	return false
end

-- a buff's name as told: the armor last seen on the player, else the first
-- one known (any), else the one cast
local function BuffName(b)
	local id = b.spells[1]
	if b.typed then
		return b.label, id   -- (2.1.106, Buffs By Name: as it was typed)
	end
	if b.any then
		id = buffs.seen[b]
		if not id then
			for j = 1, #b.spells do
				if Known(b.spells[j]) then
					id = b.spells[j]
					break
				end
			end
		end
	end
	return Spell(id or b.spells[1], "?"), id or b.spells[1]
end

-- the player's own: which are missing; one more missing while some are
-- already (no edge of its own) raises it again
local function BuffsRead()
	if not AurasOpen() then
		return buffs.active   -- (not seen now, a fight: the last state known stays)
	end
	local mine = MyBuffs()
	local now, places = buffs.scratch, buffs.places
	wipe(now)
	wipe(places)   -- ([a stat] = one of its plain buffs on, or false once one was named as missing)
	for i = 1, #mine do
		local b = mine[i]
		local on, which = true, nil   -- (2.1.28: a buff left out counts as on)
		local asked
		if b.typed then
			-- (2.1.106, Buffs By Name: an item's buff only while one is carried)
			asked = not b.item or BUFF.Named.Carried(b) ~= nil
		else
			asked = Picks.On(b, "buffOff")
		end
		if asked then
			-- (2.1.106; the user: "Scroll of Intellect and Arcane Intellect cant be on together, neither does elixir of
			-- wisdom") a plain single-stat buff: one of its stat on is enough for all of them, and with none on the
			-- first one asked is the one missing
			local place = BUFF.Named.Slot(b.spells[1])
			if not place then
				on, which = Wears("player", b)
			elseif places[place] == nil then
				on = BUFF.Named.SlotOn(place)
				if on ~= nil then
					places[place] = on
				end
			end
		end
		if on == nil then
			return buffs.active
		elseif on then
			if b.any then
				buffs.seen[b] = which
			end
		else
			now[#now + 1] = b
		end
	end
	buffs.missing, buffs.scratch = now, buffs.missing
	local newly, before = false, next(buffs.had) ~= nil
	for i = 1, #buffs.missing do
		newly = newly or not buffs.had[buffs.missing[i]]
	end
	wipe(buffs.had)
	for i = 1, #buffs.missing do
		buffs.had[buffs.missing[i]] = true
	end
	if #buffs.missing == 0 then
		buffs.died = false
	elseif newly and before then
		Refresh("buffs", true)
	end
	buffs.active = #buffs.missing > 0
	return buffs.active
end

-- a group member who can take a buff now: there, online, alive, in sight
local function Useful(unit)
	for _, fn in ipairs({ _G.UnitExists, _G.UnitIsConnected, _G.UnitIsVisible }) do
		local v = Ask(fn, unit)
		if Secret(v) or v ~= true then
			return false
		end
	end
	local dead = Ask(_G.UnitIsDeadOrGhost, unit)
	return not Secret(dead) and dead == false
end

-- the others in the group missing a buff of the player's: per buff, their
-- names; how many in all
local function GroupRead()
	-- (a fight: the last state known stays -- nothing read, however many
	-- UNIT_AURA the group sends)
	if InCombatLockdown() or not AurasOpen() then
		return group.active
	end
	for _, list in pairs(group.lists) do
		wipe(list)
	end
	wipe(group.order)
	wipe(group.units)
	group.count = 0
	local mine = MyBuffs()
	local raid = Ask(_G.IsInRaid) == true
	local n = Num((Ask(_G.GetNumGroupMembers))) or 0
	local units = raid and BUFF.RAID or BUFF.PARTY
	for i = 1, raid and math.min(n, 40) or math.min(n - 1, 4) do
		local unit = units[i]
		if Ask(UnitIsUnit, unit, "player") ~= true and Useful(unit) then
			local _, class = Ask(UnitClass, unit)
			local name = Text((Ask(UnitName, unit)))
			for j = 1, #mine do
				local b = mine[j]
				if b.group and name and Picks.On(b, "groupBuffOff")
					and (b.group == "all" or (not Secret(class) and BUFF.MANA[class])) then
					local on = Wears(unit, b)
					if on == false then
						local list = group.lists[b]
						if not list then
							list = {}
							group.lists[b] = list
						end
						if #list == 0 then
							group.order[#group.order + 1] = b
							list.unit = unit   -- (the first one missing it: a click casts on them)
						end
						list[#list + 1] = name
						if not group.units[unit] then
							group.units[unit] = true
							group.count = group.count + 1
						end
					end
				end
			end
		end
	end
	group.active = group.count > 0
	return group.active
end

local function Names(list)
	if #list <= BUFF.NAMES_SHOWN then
		return table.concat(list, ", ")
	end
	local shown = table.concat(list, ", ", 1, BUFF.NAMES_SHOWN)
	return M.F(TEXT.groupMore, shown, #list - BUFF.NAMES_SHOWN)
end

local function TipLine(tip, line)
	local c = MelloUI.Look.TipPalette().text
	-- (2.1.117: a line that says what to press leans -- W.TipHint)
	if MelloUI.Widgets.IsHintText(line) then
		MelloUI.Widgets.TipHint(tip, M.Tr(line), c[1], c[2], c[3], true)
	else
		tip:AddLine(M.Tr(line), c[1], c[2], c[3], true)
	end
end

local WEAPON = {
	key = "weapon", label = TEXT.weaponLabel, urgency = 20, hint = TEXT.weaponHint, dismiss = "change",
	enabled = function() return On("weapon") end,
	check = function()
		return WeaponRead()
	end,
	text = function()
		local p = BUFF.WeaponWanted()
		return p and WeaponLine(p) or ""
	end,
	icon = function()
		local p = BUFF.WeaponWanted()
		local t = p and Ask(_G.GetInventoryItemTexture, "player", p > 100 and p - 100 or p)
		return (not Secret(t) and t) or "Interface\\Icons\\INV_Misc_Bag_08"
	end,
	tooltip = function(_, tip)
		for n = 2, #BUFF.PLACES do
			local p = BUFF.WeaponWanted(n)
			if not p then
				break
			end
			TipLine(tip, WeaponLine(p))
		end
	end,
	-- the item used (an imbue cast, the highest rank known: by its name), then the hand's slot: the game puts it on
	-- that weapon
	secure = function()
		local p = BUFF.WeaponWanted()
		if not p then
			return nil
		end
		local slot = p > 100 and p - 100 or p
		if weapon.spell[p] then
			return "/cast " .. weapon.spell[p] .. "\n/use " .. slot
		end
		local item = weapon.carried[p]
		return item and ("/use item:" .. item .. "\n/use " .. slot) or nil
	end,
	persistent = function()
		return weapon.wanted
	end,
	fight = function()
		return weapon.wanted
	end,
}

local BUFFS_SPEC = {
	key = "buffs", label = TEXT.buffsLabel, urgency = 12, hint = TEXT.buffsHint, dismiss = "change",
	enabled = function() return On("buffs") end,
	check = function()
		return BuffsRead() == true
	end,
	text = function()
		local m = buffs.missing
		if #m == 1 then
			return M.F(TEXT.buffOne, (BuffName(m[1])))
		elseif #m == 2 then
			return M.F(TEXT.buffTwo, (BuffName(m[1])), (BuffName(m[2])))
		end
		return M.F(TEXT.buffMany, #m)
	end,
	icon = function()
		local b = buffs.missing[1]
		if b and b.typed then
			return BUFF.Named.Icon(b)   -- (2.1.106: a typed buff's item's picture, else its spell's)
		end
		local id = b and select(2, BuffName(b))
		return (id and SpellIcon(id)) or "Interface\\Icons\\Spell_Holy_MagicalSentry"
	end,
	tooltip = function(_, tip)
		if #buffs.missing > 2 then
			for i = 1, #buffs.missing do
				TipLine(tip, (BuffName(buffs.missing[i])))
			end
		end
		if buffs.died then
			TipLine(tip, TEXT.buffsDied)
		end
	end,
	secure = function()
		local b = buffs.missing[1]
		if b and b.typed then
			-- (2.1.106, Buffs By Name: its item used, the highest rank your level may use; a spell you know cast; a
			-- buff only named has nothing to click)
			local item = BUFF.Named.Carried(b)
			if item then
				return "/use item:" .. item
			end
			return (b.spells[1] and Known(b.spells[1])) and ("/cast [@player] " .. b.aura) or nil
		end
		return b and ("/cast [@player] " .. BuffName(b)) or nil
	end,
	persistent = function()
		return buffs.active
	end,
	fight = function()
		return buffs.active
	end,
}

local GROUP = {
	key = "groupBuffs", label = TEXT.groupLabel, urgency = 10, hint = TEXT.groupHint, dismiss = "change",
	enabled = function() return On("groupBuffs") end,
	check = function()
		return GroupRead() == true
	end,
	text = function()
		local b = group.order[1]
		if not b then
			return M.F(TEXT.groupAll, 0)
		end
		if #group.order > 1 then
			return M.F(TEXT.groupAll, group.count)
		end
		local list = group.lists[b]
		if #list == 1 then
			return M.F(TEXT.groupOne, list[1], (BuffName(b)))
		end
		return M.F(TEXT.groupMany, #list, (BuffName(b)))
	end,
	icon = function()
		local b = group.order[1]
		local id = b and select(2, BuffName(b))
		return (id and SpellIcon(id)) or "Interface\\Icons\\Spell_Holy_MagicalSentry"
	end,
	tooltip = function(_, tip)
		for i = 1, #group.order do
			local b = group.order[i]
			TipLine(tip, M.F(TEXT.groupList, (BuffName(b)), Names(group.lists[b])))
		end
	end,
	secure = function()
		local b = group.order[1]
		local unit = b and group.lists[b].unit
		return unit and ("/cast [@" .. unit .. "] " .. BuffName(b)) or nil
	end,
	persistent = function()
		return group.active
	end,
	fight = function()
		return group.active
	end,
}

-- their moments: out of combat only (after a fight, PLAYER_REGEN_ENABLED
-- reads them again)
local function BuffEvent(event, a1)
	if event == "PLAYER_DEAD" then
		buffs.died = true
		return
	end
	if event == "UNIT_AURA" then
		if a1 == "player" then
			if On("buffs") then
				Refresh("buffs")
			end
		elseif On("groupBuffs") and not InCombatLockdown() and type(a1) == "string" and not Secret(a1)
			and (a1:find("^party%d") or a1:find("^raid%d")) then
			Refresh("groupBuffs")
		end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if On("weapon") then
			Refresh("weapon", weapon.wanted)   -- (after a fight: up again while wanted)
		end
		if On("buffs") then
			Refresh("buffs")
		end
		if On("groupBuffs") then
			Refresh("groupBuffs")
		end
	elseif event == "UNIT_INVENTORY_CHANGED" then
		if a1 == "player" and On("weapon") then
			Refresh("weapon")
		end
	elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "BAG_UPDATE_DELAYED" then
		-- (2.1.106, Buffs By Name: an item's buff is asked while one is carried, a typed oil wanted while carried)
		local typed = event == "BAG_UPDATE_DELAYED" and #BUFF.Named.Saved() > 0
		if typed then
			BUFF.Named.BagsChanged()
		end
		if On("weapon") then
			Refresh("weapon")
		end
		if typed and On("buffs") then
			Refresh("buffs")
		end
	elseif event == "SPELLS_CHANGED" then
		if On("buffs") then
			Refresh("buffs")
		end
		if On("groupBuffs") then
			Refresh("groupBuffs")
		end
	elseif event == "GROUP_ROSTER_UPDATE" or event == "UNIT_CONNECTION" then
		if On("groupBuffs") then
			Refresh("groupBuffs")
		end
	elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
		if On("buffs") then
			Refresh("buffs")
		end
	end
end

local BUFF_EVENTS = { PLAYER_DEAD = true, UNIT_AURA = true, PLAYER_REGEN_ENABLED = true, UNIT_INVENTORY_CHANGED = true,
	PLAYER_EQUIPMENT_CHANGED = true, BAG_UPDATE_DELAYED = true, SPELLS_CHANGED = true, GROUP_ROSTER_UPDATE = true,
	UNIT_CONNECTION = true, PLAYER_ALIVE = true, PLAYER_UNGHOST = true }

--------------------------------------------------------------------------------
-- By the portrait: tracking (2.1.104; the user: "people need more options to track for example missing professions
-- skills like Find Minerals, Find Herbs etc, off by default but the option should be there"). Off at first. Up while none
-- of the trackings watched is on: what this character can track is the game's own list (the minimap's tracking types
-- with a spell -- Find Minerals, Find Herbs, Find Fish, Find Treasure, a hunter's tracks, Sense Undead, Sense Demons; only
-- those known), the gathering ones picked at first (db.trackPick[key]: a choice other than that; a key the spell's ID,
-- or its name for a type the game names no spell of). One watched on is enough. Its face is the watched one last seen on
-- (else the first); a click casts it (the widget's secure part: out of combat). Not in fights; Not now until one is on
-- and all go off again (dismiss "change"). Read at the game's tracking change, a spell learned, back to life, after a
-- fight. (One table: the file is near Lua's 200 locals)
-- (2.1.105; the user: "Find treasure is missing from the Reminder Tracker") a type the game's info names no spell of
-- takes its filter's (as the game's own tracking menu reads it), else its name; a known tracking spell the game's list
-- leaves out (TRACK.SPELLS: Find Treasure, the gathering ones) is listed all the same, its aura on you telling whether
-- it is on. And ("an option for people to manually type either the name or Spell ID") Track By Name: the trackings
-- typed (db.trackNames, their names: W.SpellList's box), always watched -- one the list holds is that row, another
-- known one its own, read by its aura
--------------------------------------------------------------------------------

local TRACK = {
	-- the gathering trackings, picked at first (this client's spells: Find Minerals, Find Herbs -- each twice --, Find Fish)
	GATHER = { [2580] = true, [8388] = true, [2383] = true, [8387] = true, [43308] = true },
	-- the tracking spells listed when known even where the game's list leaves them out (the client's SpellEffect: each
	-- the resource tracking aura, 45): Find Minerals, Find Herbs, Find Fish, Find Treasure
	SPELLS = { 2580, 8388, 2383, 8387, 43308, 2481 },
	ICON = "Interface\\Icons\\INV_Misc_Map_01",
	EVENTS = { "MINIMAP_UPDATE_TRACKING", "SPELLS_CHANGED", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_REGEN_ENABLED" },
	HEARS = {},
	list = {},      -- Which Tracking's: entries { key, id, name, icon, on, index, typed } (from `pool`)
	typed = {},     -- Track By Name's known ones the list does not hold
	pool = {},
	used = 0,
	missing = {},   -- the watched ones, all off (when none watched is on)
	last = nil,     -- the key of the watched tracking last seen on
	active = false,
	NONE = {},
}
M.Tracking = TRACK   -- (Which Tracking's rows, Track By Name's; the tests)
for _, e in ipairs(TRACK.EVENTS) do
	TRACK.HEARS[e] = true
end

-- an entry of the pool's into `into`
function TRACK.Add(into, key, id, name, on, icon, index)
	TRACK.used = TRACK.used + 1
	local e = TRACK.pool[TRACK.used] or {}
	TRACK.pool[TRACK.used] = e
	e.key, e.id, e.name, e.on, e.icon, e.index, e.typed = key, id, name, on and true or false, icon or TRACK.ICON, index, nil
	into[#into + 1] = e
	return e
end

-- the entry of that spell (its ID) or that name in `list`
function TRACK.Find(list, id, name)
	local low = type(name) == "string" and name:lower() or nil
	for i = 1, #list do
		local e = list[i]
		if (id and e.id == id) or (low and type(e.name) == "string" and e.name:lower() == low) then
			return e
		end
	end
	return nil
end

-- a spell this character knows
function TRACK.Known(id)
	local f = rawget(_G, "IsPlayerSpell")
	local C = rawget(_G, "C_SpellBook")
	local v
	if f then
		v = Ask(f, id)
	elseif C and C.IsSpellKnown then
		v = Ask(C.IsSpellKnown, id)
	end
	return not Secret(v) and v == true
end

-- a tracking the game's list leaves out: on while its aura is on you
function TRACK.AuraOn(id, name)
	local U = C_UnitAuras
	if not U then
		return false
	end
	local a = U.GetPlayerAuraBySpellID and Ask(U.GetPlayerAuraBySpellID, id) or nil
	if a == nil and name and U.GetAuraDataBySpellName then
		a = Ask(U.GetAuraDataBySpellName, "player", name, "HELPFUL")
	end
	return type(a) == "table"
end

-- Track By Name's names
function TRACK.Names()
	return M.Mine.Get("trackNames") or TRACK.NONE
end

-- the game's tracking types with a spell, the known ones it leaves out and the typed ones; false when the game cannot say
function TRACK.Read()
	local C = _G.C_Minimap
	local list, typed = TRACK.list, TRACK.typed
	wipe(list)
	wipe(typed)
	TRACK.used = 0
	if not (C and C.GetNumTrackingTypes and C.GetTrackingInfo) then
		return false
	end
	local n = Num((Ask(C.GetNumTrackingTypes))) or 0
	for i = 1, n do
		local info = Ask(C.GetTrackingInfo, i)
		if type(info) == "table" then
			local id = Num(info.spellID)
			if not id and C.GetTrackingFilter then
				local f = Ask(C.GetTrackingFilter, i)
				id = type(f) == "table" and Num(f.spellID) or nil
			end
			local name, on = Text(info.name), info.active
			local key = id or (Text(info.type) == "spell" and name) or nil
			if key and not Secret(on) then
				TRACK.Add(list, key, id, name or Spell(id, tostring(id)), on == true,
					(not Secret(info.texture) and info.texture) or (id and SpellIcon(id)), i)
			end
		end
	end
	for _, id in ipairs(TRACK.SPELLS) do
		local name = Spell(id)
		if TRACK.Known(id) and not TRACK.Find(list, id, name) then
			name = name or tostring(id)
			TRACK.Add(list, id, id, name, TRACK.AuraOn(id, name), SpellIcon(id), nil)
		end
	end
	local Typed = MelloUI.Widgets.SpellTyped
	for _, t in ipairs(TRACK.Names()) do
		local name, id = Typed(t)
		name = name or t
		local e = TRACK.Find(list, id, name) or TRACK.Find(typed, id, name)
		if e then
			e.typed = true
		elseif id and TRACK.Known(id) then
			TRACK.Add(typed, id, id, name, TRACK.AuraOn(id, name), SpellIcon(id), nil).typed = true
		end
	end
	return true
end

-- a tracking watched: typed by name, else the player's choice, else on when it is a gathering one
function TRACK.Picked(e)
	if e.typed then
		return true
	end
	local t = M.Mine.Get("trackPick")
	local v
	if t then
		v = t[e.key]
	end
	if v == nil then
		return e.id ~= nil and TRACK.GATHER[e.id] == true
	end
	return v == true
end

-- up: none watched is on (one known)
function TRACK.Check()
	if not TRACK.Read() then
		return TRACK.active
	end
	local miss = TRACK.missing
	wipe(miss)
	local anyOn = false
	for _, from in ipairs({ TRACK.list, TRACK.typed }) do
		for i = 1, #from do
			local e = from[i]
			if TRACK.Picked(e) then
				if e.on then
					anyOn, TRACK.last = true, e.key
				else
					miss[#miss + 1] = e
				end
			end
		end
	end
	if anyOn then
		wipe(miss)
	end
	TRACK.active = #miss > 0
	return TRACK.active
end

-- the one a click turns on: the watched one last seen on, else the first watched
function TRACK.Want()
	local m = TRACK.missing
	for i = 1, #m do
		if m[i].key == TRACK.last then
			return m[i]
		end
	end
	return m[1]
end

TRACK.SPEC = {
	key = "tracking", label = TEXT.trackLabel, urgency = 8, hint = TEXT.trackHint, dismiss = "change",
	enabled = function() return On("tracking") end,
	check = function()
		return TRACK.Check() == true
	end,
	text = function()
		local m, want = TRACK.missing, TRACK.Want()
		if #m == 1 and want then
			return M.F(TEXT.trackOne, want.name)
		elseif #m == 2 then
			return M.F(TEXT.trackTwo, m[1].name, m[2].name)
		end
		return M.Tr(TEXT.trackMany)
	end,
	icon = function()
		local want = TRACK.Want()
		return want and want.icon or TRACK.ICON
	end,
	tooltip = function(_, tip)
		if #TRACK.missing > 2 then
			for i = 1, #TRACK.missing do
				TipLine(tip, TRACK.missing[i].name)
			end
		end
	end,
	secure = function()
		local want = TRACK.Want()
		return want and ("/cast " .. (want.id and Spell(want.id, want.name) or want.name)) or nil
	end,
	persistent = function()
		return TRACK.active
	end,
}

-- Which Tracking: a row per tracking the character knows, its icon, its name, its switch
function TRACK.Height()
	TRACK.Read()
	return math.max(1, #TRACK.list) * MelloUI.Widgets.ROW_HEIGHT
end

function TRACK.Build(canvas)
	local W = MelloUI.Widgets
	TRACK.Read()
	if #TRACK.list == 0 then
		W.Row(canvas, 0, W.ROW_HEIGHT, W.Tr(TEXT.trackNone), nil, nil)
		return
	end
	for i = 1, #TRACK.list do
		local e = TRACK.list[i]
		local key, gather = e.key, e.id ~= nil and TRACK.GATHER[e.id] == true
		local r = W.Row(canvas, (i - 1) * W.ROW_HEIGHT, W.ROW_HEIGHT, e.name, nil, nil, { indent = Picks.ICON + 6 })
		W.IconBox(r, Picks.ICON, e.icon):SetPoint("LEFT", r, "LEFT", 12, 0)
		local sw = W.Switch(r, function()
			local t = M.Mine.Get("trackPick")
			local v = t and t[key] or nil
			if v == nil then
				return gather
			end
			return v == true
		end, function(on)
			local t = {}
			for k, v in pairs(M.Mine.Get("trackPick") or t) do
				t[k] = v
			end
			-- (kept only where it is not the default)
			if on == gather then
				t[key] = nil
			else
				t[key] = on and true or false
			end
			M.Mine.Set("trackPick", next(t) ~= nil and t or nil)
		end)
		sw:SetPoint("CENTER", r, "RIGHT", Picks.GROUP_X, 0)
		sw:Refresh()
	end
end

-- Track By Name: the box and a row per typed tracking (W.SpellList, as Personal Display's)
function TRACK.NamesHeight()
	return (1 + #TRACK.Names()) * MelloUI.Widgets.ROW_HEIGHT
end

function TRACK.AddName(typed)
	local name = MelloUI.Widgets.SpellTyped(typed)
	if not name then
		return false
	end
	local list, low = {}, name:lower()
	for _, n in ipairs(TRACK.Names()) do
		if n:lower() == low then
			return false
		end
		list[#list + 1] = n
	end
	list[#list + 1] = name
	M.Mine.Set("trackNames", list)
	return true
end

function TRACK.RemoveName(i)
	local list = {}
	for j, n in ipairs(TRACK.Names()) do
		if j ~= i then
			list[#list + 1] = n
		end
	end
	M.Mine.Set("trackNames", #list > 0 and list or nil)
end

function TRACK.BuildNames(canvas)
	MelloUI.Widgets.SpellList(canvas, { label = TEXT.trackAddLabel, tip = TEXT.trackAddTip, hint = TEXT.trackAddHint,
		add = TEXT.trackAdd, remove = TEXT.trackRemove, rowTip = TEXT.trackNamed, names = TRACK.Names,
		added = TRACK.AddName, removed = TRACK.RemoveName, icon = function(name)
			local _, id = MelloUI.Widgets.SpellTyped(name)
			return id and SpellIcon(id) or TRACK.ICON
		end,
		-- (2.1.106; the user typed a scroll here and saw nothing: "it does not show me that its missing") a typed name
		-- that is no tracking this character knows says so
		rowTipOf = function(name)
			TRACK.Read()
			local n, id = MelloUI.Widgets.SpellTyped(name)
			local known = TRACK.Find(TRACK.list, id, n or name) or TRACK.Find(TRACK.typed, id, n or name)
			return M.Tr(known and TEXT.trackNamed or TEXT.trackUnknown)
		end, height = TRACK.NamesHeight })
end

--------------------------------------------------------------------------------
-- By the portrait: gear enchants (2.1.105; the user: "where people can select a gear slot and set a enchant that they
-- want to have on that slot, when its missing, it shows the reminder"). Off at first. Which Enchants: each gear slot an
-- enchant can go on, "Not checked" at first, "Any enchant" or one of GEAR.ENCHANTS for that slot (db.gearEnchants[slot]:
-- "any" or the enchant's ID; the one on the item now offered too where the list lacks it). Up while an item worn in a
-- checked slot has no enchant, or not the one set (its link's enchant: item:<id>:<enchant>); a slot with nothing worn
-- asks nothing. Not in fights; Not now until all is as set and one goes missing again (dismiss "change"). Read at a gear
-- change, an item enchanted, after a fight. (One table: the file is near Lua's 200 locals)
--------------------------------------------------------------------------------

local GEAR = {
	-- the slots an enchant goes on, in the character window's order, each with the game's own name for it
	ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 16, 17, 18 },
	SLOTNAME = { [1] = "HEADSLOT", [2] = "NECKSLOT", [3] = "SHOULDERSLOT", [15] = "BACKSLOT", [5] = "CHESTSLOT",
		[9] = "WRISTSLOT", [10] = "HANDSSLOT", [6] = "WAISTSLOT", [7] = "LEGSSLOT", [8] = "FEETSLOT", [11] = "FINGER0SLOT",
		[12] = "FINGER1SLOT", [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT", [18] = "RANGEDSLOT" },
	SLOTEN = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [15] = "Back", [5] = "Chest", [9] = "Wrist", [10] = "Hands",
		[6] = "Waist", [7] = "Legs", [8] = "Feet", [11] = "Finger", [12] = "Finger", [16] = "Main Hand", [17] = "Off Hand",
		[18] = "Ranged" },
	EVENTS = { "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED", "PLAYER_REGEN_ENABLED" },
	HEARS = {},
	-- [enchant id] = { source, slot, ... }: the source an Enchanting spell (its name read in game, "Enchant Chest -"
	-- cut off) or minus the item that puts it on (its name; `t` the enchant's own text where two share one name) --
	-- Tools/weapon_enchants.py --gear, from the client's own tables (Forever's own enchants)
	ENCHANTS = {
		[15] = { -2304, 5, 7, 8, 10 },   -- Light Armor Kit
		[24] = { 7443, 5 },   -- Enchant Chest - Minor Intellect
		[30] = { -4405, 18, t = "Scope (+1 Damage)" },   -- Crude Scope
		[32] = { -4406, 18, t = "Scope (+2 Damage)" },   -- Standard Scope
		[33] = { -4407, 18, t = "Scope (+3 Damage)" },   -- Accurate Scope
		[34] = { -6043, 16, t = "Counterweight +3% Attack Speed" },   -- Iron Counterweight
		[36] = { -5421, 16, 17, t = "Enchant: Fiery Blaze" },   -- Fiery Blaze Enchantment
		[37] = { -6041, 16, 17, t = "Weapon Chain - Immune Disarm" },   -- Steel Weapon Chain
		[41] = { 7420, 5 },   -- Enchant Chest - Inferior Stamina
		[43] = { -6042, 17, t = "Iron Spike (8-12)" },   -- Iron Shield Spike
		[44] = { 7426, 5 },   -- Enchant Chest - Minor Absorption
		[63] = { 13538, 5 },   -- Enchant Chest - Lesser Absorption
		[65] = { 7454, 15 },   -- Enchant Cloak - Minor Resistance
		[66] = { 7863, 8 },   -- Enchant Boots - Minor Stamina
		[241] = { 13503, 16, 17 },   -- Enchant Weapon - Lesser Striking
		[242] = { 7748, 5 },   -- Enchant Chest - Lesser Stamina
		[243] = { 7766, 9 },   -- Enchant Bracer - Minor Spirit
		[246] = { 7776, 5 },   -- Enchant Chest - Lesser Intellect
		[247] = { 7867, 8 },   -- Enchant Boots - Minor Agility
		[248] = { 7782, 9 },   -- Enchant Bracer - Minor Strength
		[249] = { 7786, 16, 17 },   -- Enchant Weapon - Minor Beastslayer
		[250] = { 7788, 16, 17 },   -- Enchant Weapon - Minor Striking
		[254] = { 7857, 5 },   -- Enchant Chest - Stamina
		[255] = { 13485, 17 },   -- Enchant Shield - Lesser Spirit
		[256] = { 7861, 15 },   -- Enchant Cloak - Lesser Fire Resistance
		[463] = { -7967, 17, t = "Mithril Spike (16-20)" },   -- Mithril Shield Spike
		[464] = { -7969, 8, t = "Mithril Spurs" },   -- Mithril Spurs
		[663] = { -10546, 18, t = "Scope (+5 Damage)" },   -- Deadly Scope
		[664] = { -10548, 18, t = "Scope (+7 Damage)" },   -- Sniper Scope
		[723] = { 7793, 16 },   -- Enchant 2H Weapon - Lesser Intellect
		[744] = { 13421, 15 },   -- Enchant Cloak - Lesser Protection
		[783] = { 7771, 15 },   -- Enchant Cloak - Minor Protection
		[803] = { 13898, 16, 17 },   -- Enchant Weapon - Fiery Weapon
		[804] = { 13522, 15 },   -- Enchant Cloak - Lesser Shadow Resistance
		[805] = { 7745, 16 },   -- Enchant 2H Weapon - Minor Impact
		[823] = { 13536, 9 },   -- Enchant Bracer - Lesser Strength
		[843] = { 13607, 5 },   -- Enchant Chest - Intellect
		[844] = { 13612, 10 },   -- Enchant Gloves - Mining
		[845] = { 13617, 10 },   -- Enchant Gloves - Herbalism
		[847] = { 13626, 5 },   -- Enchant Chest - Minor Stats
		[848] = { 13635, 15 },   -- Enchant Cloak - Defense
		[849] = { 13882, 15 },   -- Enchant Cloak - Lesser Agility
		[850] = { 13640, 5 },   -- Enchant Chest - Greater Stamina
		[851] = { 13380, 16 },   -- Enchant 2H Weapon - Lesser Spirit
		[852] = { 13631, 17 },   -- Enchant Shield - Lesser Stamina
		[853] = { 13653, 16, 17 },   -- Enchant Weapon - Lesser Beastslayer
		[854] = { 13655, 16, 17 },   -- Enchant Weapon - Lesser Elemental Slayer
		[856] = { 13661, 9 },   -- Enchant Bracer - Strength
		[857] = { 13663, 5 },   -- Enchant Chest - Greater Intellect
		[863] = { 13689, 17 },   -- Enchant Shield - Lesser Block
		[865] = { 13698, 10 },   -- Enchant Gloves - Skinning
		[866] = { 13700, 5 },   -- Enchant Chest - Lesser Stats
		[884] = { 13746, 15 },   -- Enchant Cloak - Greater Defense
		[903] = { 13794, 15 },   -- Enchant Cloak - Resistance
		[904] = { 13935, 8 },   -- Enchant Boots - Agility
		[905] = { 13822, 9 },   -- Enchant Bracer - Intellect
		[906] = { 13841, 10 },   -- Enchant Gloves - Advanced Mining
		[907] = { 13905, 17 },   -- Enchant Shield - Greater Spirit
		[908] = { 13858, 5 },   -- Enchant Chest - Superior Stamina
		[909] = { 13868, 10 },   -- Enchant Gloves - Advanced Herbalism
		[910] = { 25083, 15 },   -- Enchant Cloak - Stealth
		[911] = { 13890, 8 },   -- Enchant Boots - Minor Speed
		[912] = { 13915, 16, 17 },   -- Enchant Weapon - Demonslaying
		[913] = { 13917, 5 },   -- Enchant Chest - Superior Intellect
		[923] = { 13931, 9 },   -- Enchant Bracer - Deflection
		[924] = { 7428, 9 },   -- Enchant Bracer - Minor Deflect
		[925] = { 13646, 9 },   -- Enchant Bracer - Lesser Deflection
		[926] = { 13933, 17 },   -- Enchant Shield - Frost Resistance
		[927] = { 13887, 10 },   -- Enchant Gloves - Strength
		[928] = { 13941, 5 },   -- Enchant Chest - Stats
		[929] = { 13817, 17 },   -- Enchant Shield - Stamina
		[930] = { 13947, 10 },   -- Enchant Gloves - Riding Skill
		[931] = { 13948, 10 },   -- Enchant Gloves - Minor Haste
		[943] = { 13693, 16, 17 },   -- Enchant Weapon - Striking
		[963] = { 13937, 16 },   -- Enchant 2H Weapon - Greater Impact
		[1483] = { -11622, 1, 7, t = "Mana +150" },   -- Lesser Arcanum of Rumination
		[1503] = { -11642, 1, 7, t = "HP +100" },   -- Lesser Arcanum of Constitution
		[1504] = { -11643, 1, 7, t = "Armor +125" },   -- Lesser Arcanum of Tenacity
		[1505] = { -11644, 1, 7, t = "+20 Fire Resistance" },   -- Lesser Arcanum of Resilience
		[1506] = { -11645, 1, 7, t = "Strength +8" },   -- Lesser Arcanum of Voracity
		[1507] = { -11646, 1, 7, t = "Stamina +8" },   -- Lesser Arcanum of Voracity
		[1508] = { -11647, 1, 7, t = "Agility +8" },   -- Lesser Arcanum of Voracity
		[1509] = { -11648, 1, 7, t = "Intellect +8" },   -- Lesser Arcanum of Voracity
		[1510] = { -11649, 1, 7, t = "Spirit +8" },   -- Lesser Arcanum of Voracity
		[1704] = { -12645, 17, t = "Thorium Spike (20-30)" },   -- Thorium Shield Spike
		[1883] = { 20008, 9 },   -- Enchant Bracer - Greater Intellect
		[1884] = { 20009, 9 },   -- Enchant Bracer - Superior Spirit
		[1885] = { 20010, 9 },   -- Enchant Bracer - Superior Strength
		[1886] = { 20017, 17 },   -- Enchant Shield - Greater Stamina
		[1887] = { 13815, 10 },   -- Enchant Gloves - Agility
		[1888] = { 20014, 15 },   -- Enchant Cloak - Greater Resistance
		[1889] = { 20015, 15 },   -- Enchant Cloak - Superior Defense
		[1890] = { 20016, 17 },   -- Enchant Shield - Superior Spirit
		[1891] = { 20025, 5 },   -- Enchant Chest - Greater Stats
		[1892] = { 20026, 5 },   -- Enchant Chest - Major Stamina
		[1893] = { 20028, 5 },   -- Enchant Chest - Major Intellect
		[1894] = { 20029, 16, 17 },   -- Enchant Weapon - Icy Chill
		[1896] = { 20030, 16 },   -- Enchant 2H Weapon - Superior Impact
		[1897] = { 13529, 16 },   -- Enchant 2H Weapon - Lesser Impact
		[1898] = { 20032, 16, 17 },   -- Enchant Weapon - Lifestealing
		[1899] = { 20033, 16, 17 },   -- Enchant Weapon - Unholy Weapon
		[1900] = { 20034, 16, 17 },   -- Enchant Weapon - Crusader
		[1903] = { 20035, 16 },   -- Enchant 2H Weapon - Major Spirit
		[1904] = { 20036, 16 },   -- Enchant 2H Weapon - Major Intellect
		[2443] = { 21931, 16, 17 },   -- Enchant Weapon - Winter's Might
		[2463] = { 13657, 15 },   -- Enchant Cloak - Fire Resistance
		[2483] = { -18169, 3, t = "+5 Fire Resistance" },   -- Flame Mantle of the Dawn
		[2484] = { -18170, 3, t = "+5 Frost Resistance" },   -- Frost Mantle of the Dawn
		[2485] = { -18171, 3, t = "+5 Arcane Resistance" },   -- Arcane Mantle of the Dawn
		[2486] = { -18172, 3, t = "+5 Nature Resistance" },   -- Nature Mantle of the Dawn
		[2487] = { -18173, 3, t = "+5 Shadow Resistance" },   -- Shadow Mantle of the Dawn
		[2488] = { -18182, 3, t = "+5 All Resistances" },   -- Chromatic Mantle of the Dawn
		[2503] = { -18251, 5, 7, 8, 10, t = "Defense +3" },   -- Core Armor Kit
		[2504] = { 22749, 16, 17 },   -- Enchant Weapon - Spell Power
		[2505] = { 22750, 16, 17 },   -- Enchant Weapon - Healing Power
		[2523] = { -18283, 18, t = "+3% Hit" },   -- Biznicks 247x128 Accurascope
		[2543] = { -18329, 1, 7, t = "Attack Speed +1%" },   -- Arcanum of Rapidity
		[2544] = { -18330, 1, 7, t = "Healing and Spell Damage +8" },   -- Arcanum of Focus
		[2545] = { -18331, 1, 7, t = "Dodge +1%" },   -- Arcanum of Protection
		[2563] = { 23799, 16, 17 },   -- Enchant Weapon - Strength
		[2564] = { 23800, 16, 17 },   -- Enchant Weapon - Agility
		[2565] = { 23801, 9 },   -- Enchant Bracer - Mana Regeneration
		[2566] = { 23802, 9 },   -- Enchant Bracer - Healing Power
		[2567] = { 23803, 16, 17 },   -- Enchant Weapon - Mighty Spirit
		[2568] = { 23804, 16, 17 },   -- Enchant Weapon - Mighty Intellect
		[2583] = { -19782, 1, 7, t = "Defense +7/Stamina +10/Block Value +15" },   -- Presence of Might
		[2584] = { -19783, 1, 7, t = "Defense +7/Stamina +10/Healing Spells +24" },   -- Syncretist's Sigil
		[2585] = { -19784, 1, 7, t = "Attack Power +28/Dodge +1%" },   -- Death's Embrace
		[2586] = { -19785, 1, 7, t = "Ranged Attack Power +24/Stamina +10/Hit +1%" },   -- Falcon's Call
		[2587] = { -19786, 1, 7, t = "Healing and Spell Damage +13/Intellect +15" },   -- Vodouisant's Vigilant Embrace
		[2588] = { -19787, 1, 7, t = "Healing and Spell Damage +18/Spell Hit +1%" },   -- Presence of Sight
		[2589] = { -19788, 1, 7, t = "Healing and Spell Damage +18/Stamina +10" },   -- Hoodoo Hex
		[2590] = { -19789, 1, 7, t = "Mana Regen +4/Stamina +10/Healing Spells +24" },   -- Prophetic Aura
		[2591] = { -19790, 1, 7, t = "Intellect +10/Stamina +10/Healing Spells +24" },   -- Animist's Caress
		[2604] = { -20078, 3, t = "+33 Healing Spells" },   -- Zandalar Signet of Serenity
		[2605] = { -20076, 3, t = "+18 Spell Damage and Healing" },   -- Zandalar Signet of Mojo
		[2606] = { -20077, 3, t = "+30 Attack Power" },   -- Zandalar Signet of Might
		[2613] = { 25072, 10 },   -- Enchant Gloves - Threat
		[2614] = { 25073, 10 },   -- Enchant Gloves - Shadow Power
		[2615] = { 25074, 10 },   -- Enchant Gloves - Frost Power
		[2616] = { 25078, 10 },   -- Enchant Gloves - Fire Power
		[2617] = { 25079, 10 },   -- Enchant Gloves - Healing Power
		[2619] = { 25081, 15 },   -- Enchant Cloak - Greater Fire Resistance
		[2620] = { 25082, 15 },   -- Enchant Cloak - Greater Nature Resistance
		[2621] = { 25084, 15 },   -- Enchant Cloak - Subtlety
		[2622] = { 25086, 15 },   -- Enchant Cloak - Dodge
		[2646] = { 27837, 16 },   -- Enchant 2H Weapon - Agility
		[2681] = { -22635, 1, 7, t = "+10 Nature Resistance" },   -- Savage Guard
		[2682] = { -22636, 1, 7, t = "+10 Frost Resistance" },   -- Ice Guard
		[2683] = { -22638, 1, 7, t = "+10 Shadow Resistance" },   -- Shadow Guard
		[2715] = { -23547, 3, t = "Healing +31 and 5 mana per 5 sec." },   -- Resilience of the Scourge
		[2716] = { -23549, 3, t = "Stamina +16 and Armor +100" },   -- Fortitude of the Scourge
		[2717] = { -23548, 3, t = "Attack Power +26 and +1% Critical Strike" },   -- Might of the Scourge
		[2721] = { -23545, 3, t = "Spell Damage +15 and +1% Spell Critical Strike" },   -- Power of the Scourge
		[8203] = { 7859, 9 },   -- Enchant Bracer - Lesser Spirit
		[8204] = { 13637, 8 },   -- Enchant Boots - Lesser Agility
		[8205] = { 13695, 16 },   -- Enchant 2H Weapon - Impact
		[8206] = { 20012, 10 },   -- Enchant Gloves - Greater Agility
		[8207] = { 20013, 10 },   -- Enchant Gloves - Greater Strength
		[8481] = { -2313, 5, 7, 8, 10 },   -- Medium Armor Kit
		[8484] = { -4265, 5, 7, 8, 10 },   -- Heavy Armor Kit
		[8487] = { -8173, 5, 7, 8, 10 },   -- Thick Armor Kit
		[8490] = { -15564, 5, 7, 8, 10 },   -- Rugged Armor Kit
		[8734] = { 13622, 9 },   -- Enchant Bracer - Lesser Intellect
	},
	slots = nil,    -- the slots with an enchant to pick, made at the first need (Which Enchants, the reminder)
	missing = {},   -- the checked slots missing theirs
	active = false,
	NONE = {},
}
M.Gear = GEAR   -- (Which Enchants' rows; the tests)
for _, e in ipairs(GEAR.EVENTS) do
	GEAR.HEARS[e] = true
end

-- the slots any enchant goes on, made once: [slot] = { enchant id, ... }, and their order
function GEAR.Slots()
	if not GEAR.slots then
		local by, list = {}, {}
		for id, e in pairs(GEAR.ENCHANTS) do
			for i = 2, #e do
				by[e[i]] = by[e[i]] or {}
				local l = by[e[i]]
				l[#l + 1] = id
			end
		end
		for _, slot in ipairs(GEAR.ORDER) do
			if by[slot] then
				list[#list + 1] = slot
			end
		end
		GEAR.slots, GEAR.bySlot = list, by
	end
	return GEAR.slots
end

-- a slot's name, the game's own
function GEAR.SlotName(slot)
	local g = GEAR.SLOTNAME[slot]
	local name = g and Text(rawget(_G, g))
	return name or M.Tr(GEAR.SLOTEN[slot] or tostring(slot))
end

-- an enchant's name: an Enchanting spell's ("Enchant Chest - Greater Stats" -> "Greater Stats"; whole with `full`), an
-- item's (its own text while the game has not loaded the item); nil for one the list does not hold
function GEAR.Name(id, full)
	local e = GEAR.ENCHANTS[id]
	if not e then
		return nil
	end
	local name
	if e[1] > 0 then
		name = Spell(e[1])
		if name and not full then
			name = name:match("^.- %- (.+)$") or name
		end
	else
		name = ItemName(-e[1])
		if name and full and e.t then
			name = name .. " (" .. e.t .. ")"
		end
	end
	return name or e.t or ("#" .. id)
end

-- the enchant on what is worn in a slot: its ID, 0 for none; nil while nothing is worn or the game will not say (and
-- the worn item's link: its tooltip names an enchant the list does not hold)
function GEAR.On(slot)
	local link = Ask(_G.GetInventoryItemLink, "player", slot)
	if Secret(link) or type(link) ~= "string" then
		return nil
	end
	local e = link:match("item:%-?%d+:(%-?%d*)")
	if not e then
		return nil
	end
	return tonumber(e) or 0, link
end

-- a slot's state: "bad" (checked, its item without the enchant set), "ok" (checked, its item wears it), nil (not
-- checked, or nothing worn there: it asks nothing). `want`: this character's picks, read by the caller (a loop's)
function GEAR.State(slot, want)
	if want == nil then
		want = M.Mine.Get("gearEnchants")
	end
	local w = want and want[slot]
	if w == nil then
		return nil
	end
	local have = GEAR.On(slot)
	if have == nil then
		return nil
	end
	if (w == "any" and have == 0) or (type(w) == "number" and have ~= w) then
		return "bad"
	end
	return "ok"
end

-- a slot's pick set: "off" (not checked), "any" or an enchant's ID (Which Enchants' row, a mark's list)
function GEAR.Pick(slot, v)
	local t = {}
	for k, x in pairs(M.Mine.Get("gearEnchants") or t) do
		t[k] = x
	end
	t[slot] = v ~= "off" and v or nil
	M.Mine.Set("gearEnchants", next(t) ~= nil and t or nil)
end

-- up: a checked slot's item without its enchant
function GEAR.Check()
	local want = M.Mine.Get("gearEnchants")
	local miss = GEAR.missing
	wipe(miss)
	if want then
		for _, slot in ipairs(GEAR.ORDER) do
			if GEAR.State(slot, want) == "bad" then
				miss[#miss + 1] = slot
			end
		end
	end
	GEAR.active = #miss > 0
	return GEAR.active
end

function GEAR.Line(slot)
	local want = M.Mine.Get("gearEnchants")
	local w = want and want[slot]
	if type(w) == "number" then
		return M.F(TEXT.gearWrong, GEAR.SlotName(slot), GEAR.Name(w) or M.Tr(TEXT.gearUnknown))
	end
	return M.F(TEXT.gearNone, GEAR.SlotName(slot))
end

GEAR.SPEC = {
	key = "enchants", label = TEXT.gearLabel, urgency = 6, hint = TEXT.gearHint, dismiss = "change",
	enabled = function() return On("enchants") end,
	check = function()
		return GEAR.Check() == true
	end,
	text = function()
		local m = GEAR.missing
		if #m == 1 then
			return GEAR.Line(m[1])
		end
		return M.F(TEXT.gearMany, #m)
	end,
	icon = function()
		local slot = GEAR.missing[1]
		local t = slot and Ask(_G.GetInventoryItemTexture, "player", slot)
		return (not Secret(t) and t) or "Interface\\Icons\\Trade_Engraving"
	end,
	tooltip = function(_, tip)
		if #GEAR.missing > 1 then
			for i = 1, #GEAR.missing do
				TipLine(tip, GEAR.Line(GEAR.missing[i]))
			end
		end
	end,
	persistent = function()
		return GEAR.active
	end,
}

-- Which Enchants: a row per slot, what is on it now under its name, the pick on its right
function GEAR.Height()
	return math.max(1, #GEAR.Slots()) * MelloUI.Widgets.ROW_HEIGHT
end

-- a slot's list: Not checked, Any enchant, the one on it now when the list lacks it, then its enchants by name (two of
-- one name told apart by their whole name); every label read again (an item's name the game loads later). (2.1.114;
-- the user: "they should show its tooltip for people to know what they are") each enchant's row with the game's own
-- tooltip of what puts it on, its Enchanting spell or its item; the one on it now, the worn item's
function GEAR.Values(slot, values)
	values = values or {}
	wipe(values)
	values[1] = { value = "off", label = M.Tr(TEXT.gearOff) }
	values[2] = { value = "any", label = M.Tr(TEXT.gearAny) }
	local now, worn = GEAR.On(slot)
	if now and now > 0 and not GEAR.ENCHANTS[now] then
		values[#values + 1] = { value = now, label = M.Tr(TEXT.gearThis), tipLink = worn }
	end
	local list, seen = {}, {}
	for _, id in ipairs(GEAR.bySlot[slot] or GEAR.NONE) do
		local name = GEAR.Name(id)
		local src = GEAR.ENCHANTS[id][1]
		list[#list + 1] = { value = id, label = name, tipSpell = src > 0 and src or nil, tipItem = src < 0 and -src or nil }
		seen[name] = (seen[name] or 0) + 1
	end
	for _, v in ipairs(list) do
		if seen[v.label] > 1 then
			v.label = GEAR.Name(v.value, true)
		end
	end
	table.sort(list, function(a, b)
		return a.label < b.label
	end)
	for _, v in ipairs(list) do
		values[#values + 1] = v
	end
	return values
end

function GEAR.NowText(slot)
	local now = GEAR.On(slot)
	if now == nil then
		return M.Tr(TEXT.gearNowEmpty)
	elseif now == 0 then
		return M.Tr(TEXT.gearNowNone)
	end
	return M.F(TEXT.gearNow, GEAR.Name(now) or M.Tr(TEXT.gearUnknown))
end

function GEAR.Build(canvas)
	local W = MelloUI.Widgets
	local slots = GEAR.Slots()
	local CI = _G.C_Item
	for _, list in pairs(GEAR.bySlot) do   -- (the items' names asked of the game: read when they come, at a refresh)
		for _, id in ipairs(list) do
			local src = GEAR.ENCHANTS[id][1]
			if src < 0 and CI and CI.RequestLoadItemDataByID then
				Ask(CI.RequestLoadItemDataByID, -src)
			end
		end
	end
	local rows = {}
	for i, slot in ipairs(slots) do
		local r = W.Row(canvas, (i - 1) * W.ROW_HEIGHT, W.ROW_HEIGHT, GEAR.SlotName(slot), GEAR.NowText(slot), nil)
		local values = GEAR.Values(slot)
		local dd = W.Dropdown(r, 220, function()
			local t = M.Mine.Get("gearEnchants")
			local v = t and t[slot] or nil
			return v == nil and "off" or v
		end, function(v)
			GEAR.Pick(slot, v)
		end, values, { default = M.Tr(TEXT.gearOff) })
		dd:SetPoint("RIGHT", r, "RIGHT", -12, 0)
		rows[i] = { row = r, dd = dd, values = values, slot = slot }
	end
	-- (the page shown again, a setting changed: what is worn read again, the lists' names too)
	canvas.Refresh = function()
		for _, x in ipairs(rows) do
			if x.row.hint and x.row.hint.SetText then
				x.row.hint:SetText(GEAR.NowText(x.slot))
			end
			GEAR.Values(x.slot, x.values)
			x.dd:Refresh()
		end
	end
end

--------------------------------------------------------------------------------
-- Enchant Marks (2.1.114; the user: "a shortcut to those settings on the Character pane slots, where people can also
-- choose which enchants to place on specific slots, and information if either the Enchant is Applied or Missing";
-- the picks "A, look 1, on" of Workspace/BuildData/output/enchant_marks_sketch). On the game's character window, on
-- each gear slot an enchant goes on (GEAR.Slots): a small round button on the slot's corner by the model (a weapon's:
-- its top right) -- the tick while the slot is checked in Which Enchants and its item wears what is set, the cross
-- while it does not, and the cog on every slot that shows neither. A click opens that slot's list (Which Enchants'
-- own: GEAR.Values, the same picks -- M.Mine), a right-click the Reminders tab; its tooltip says the slot's state in
-- words. The buttons are W.GlyphButton's (check, cross, cog): each look's own picture of them, as every round button.
-- (The user in game, 2026-12-03, on the first build, whose cog showed only under the pointer: "the idea was that the
-- Cogwheel is always shown and lets me choose the enchant i want on the gear right from the Character Pane and not
-- having to navigate to it in Quality of Life".)
-- The game's frames are only read and listened to (the paper doll's OnShow / OnHide): a mark is a frame of ours, a
-- child of its slot (shown, hidden and scaled with it), no key written on a game frame, kept out of the game's pad
-- navigation (Safe.PadIgnore: a button of ours inside a game window); the list's host a frame of ours over the
-- window. Nothing is made until the character window first shows; the gear's events are heard only while it is open.
-- (One table on GEAR: the file is near Lua's 200 locals.)
--------------------------------------------------------------------------------

GEAR.Marks = {
	SIZE = 18,   -- (the sketch's 20 px on the user's screen, where a slot of 37 units is 41 px)
	OVER = 4,    -- how far a mark reaches past its slot's corner
	-- the game's slot buttons, by the slot they hold
	FRAMES = { [1] = "CharacterHeadSlot", [3] = "CharacterShoulderSlot", [15] = "CharacterBackSlot",
		[5] = "CharacterChestSlot", [9] = "CharacterWristSlot", [10] = "CharacterHandsSlot", [7] = "CharacterLegsSlot",
		[8] = "CharacterFeetSlot", [16] = "CharacterMainHandSlot", [17] = "CharacterSecondaryHandSlot",
		[18] = "CharacterRangedSlot" },
	-- the mark's corner: the model's side of a column's slot, a weapon's top right
	CORNER = { [1] = "BOTTOMRIGHT", [3] = "BOTTOMRIGHT", [15] = "BOTTOMRIGHT", [5] = "BOTTOMRIGHT", [9] = "BOTTOMRIGHT",
		[10] = "BOTTOMLEFT", [7] = "BOTTOMLEFT", [8] = "BOTTOMLEFT", [16] = "TOPRIGHT", [17] = "TOPRIGHT", [18] = "TOPRIGHT" },
	GLYPH = { ok = "check", bad = "cross" },
	marks = {},       -- [slot] = its button (made at the window's first show)
	listMark = nil,   -- the mark whose list opened last
	built = false, hooked = false,
	-- (2.1.116, MelloUI's book; the user in game: "We have the option to click on the cogwheel on each of the Gear
	-- piece and to select which enchat we are going to track on it, this is missing here entierly") another window
	-- whose slots wear the same marks -- the same picks, list, tooltip and clicks: [key] = { window, buttons, corners,
	-- size, marks }, MK.Attach; MelloUI.EnchantMarks the calls its window makes
	others = {},
}

do
	local MK = GEAR.Marks

	-- what a mark shows now: the tick, the cross, or the cog of a slot that shows neither (not checked, or nothing
	-- worn there); nothing with the switch off
	function MK.Lay(mark)
		local glyph = On("enchantMarks") and (MK.GLYPH[GEAR.State(mark.slot)] or "cog") or nil
		if not glyph then
			mark:Hide()
			return
		end
		if mark.glyph ~= glyph then
			mark.glyph = glyph
			mark:SetGlyph(glyph)
		end
		mark:Show()
	end

	function MK.Refresh()
		for _, mark in pairs(MK.marks) do
			MK.Lay(mark)
		end
		for _, o in pairs(MK.others) do
			for _, mark in pairs(o.marks) do
				MK.Lay(mark)
			end
		end
	end

	-- a mark's tooltip: the slot's state in words ("Chest: Greater Stats missing", "Now: Stats"), what the clicks do
	function MK.Tip(mark)
		local slot = mark.slot
		local st = GEAR.State(slot)
		local title, line, body = GEAR.SlotName(slot), nil, nil
		if st == "bad" then
			-- ("Shoulders: no enchant" says it all; a set enchant's line gets what the item wears instead)
			local want = M.Mine.Get("gearEnchants")
			title = GEAR.Line(slot)
			body = type(want and want[slot]) == "number" and GEAR.NowText(slot) or nil
		elseif st == "ok" then
			line = M.F(TEXT.markApplied, GEAR.Name((GEAR.On(slot))) or M.Tr(TEXT.gearUnknown))   -- (On's link is not Name's `full`)
		else
			local want = M.Mine.Get("gearEnchants")
			line = not (want and want[slot] ~= nil) and M.Tr(TEXT.gearOff) or nil
			body = GEAR.NowText(slot)
		end
		MelloUI.Widgets.ShowTooltip(mark, title, body, line)
		TipLine(GameTooltip, TEXT.markClick)
		TipLine(GameTooltip, TEXT.markSettings)
		GameTooltip:Show()
	end

	-- (a mark left or hidden: its tooltip goes with it)
	function MK.MarkLeave(mark)
		if GameTooltip:GetOwner() == mark then
			GameTooltip:Hide()
		end
	end

	-- the list's own calls (W.OpenList: the flyout's list of a box that carries them), all of the mark whose list
	-- opened last -- one function each, no closure per mark
	function MK.Get()
		local mark = MK.listMark
		local want = mark and M.Mine.Get("gearEnchants")
		local v = want and want[mark.slot]
		return v == nil and "off" or v
	end

	function MK.Set(v)
		if MK.listMark then
			GEAR.Pick(MK.listMark.slot, v)
		end
	end

	-- the list's host: a frame of ours over the character window (the flyout's own frames are its children, never the
	-- game's), as large as the window's controls are drawn
	function MK.Host(mark)
		local host = MK.host
		if not host then
			host = CreateFrame("Frame", "MelloUIEnchantMarksHost", UIParent)
			host:SetFrameStrata("DIALOG")
			MK.host = host
		end
		-- (over the window the mark is on: the game's character window, or another's -- MK.Attach)
		host:ClearAllPoints()
		host:SetAllPoints(mark.melloWindow or rawget(_G, "CharacterFrame") or UIParent)
		local own, ui = Num(mark:GetEffectiveScale()), Num(UIParent:GetEffectiveScale())
		if own and ui and ui > 0 then
			host:SetScale(own / ui)
		end
		return host
	end

	function MK.Click(mark, button)
		local W = MelloUI.Widgets
		if GameTooltip:GetOwner() == mark then
			GameTooltip:Hide()
		end
		if button == "RightButton" then
			if MK.host then
				W.ClosePictureMenu(MK.host)
			end
			MelloUI:OpenConfig("reminders")
			return
		end
		mark.melloHost = MK.Host(mark)
		mark.melloValues = GEAR.Values(mark.slot, mark.melloValues)
		MK.listMark = mark
		W.OpenList(mark)
		MK.Lay(mark)
	end

	-- one mark on a slot button (the game's, or another window's: MK.Attach), at its corner, `size` px (MK.SIZE);
	-- `grab` { left, right, top, bottom }: how far past its edges it takes the click (drawn as it is)
	function MK.Make(button, slot, corner, size, grab)
		local W = MelloUI.Widgets
		size = size or MK.SIZE
		local over = MK.OVER * size / MK.SIZE
		local mark = W.GlyphButton(button, size, "check")
		mark.slot, mark.glyph = slot, "check"
		mark:SetPoint(corner, button, corner, corner:find("RIGHT") and over or -over, corner:find("TOP") and over or -over)
		if grab then
			mark:SetHitRectInsets(-grab[1], -grab[2], -grab[3], -grab[4])
		end
		mark:SetFrameLevel((Num(button:GetFrameLevel()) or 1) + 6)
		mark.melloList, mark.melloGet, mark.melloSet = true, MK.Get, MK.Set
		mark.Refresh = MK.Lay
		Perf.SetScript(mark, "OnClick", MK.Click)
		Perf.HookScript(mark, "OnEnter", MK.Tip)
		Perf.HookScript(mark, "OnLeave", MK.MarkLeave)
		Perf.HookScript(mark, "OnHide", MK.MarkLeave)
		mark:Hide()
		-- (a button of ours inside a window of the game's: never one of its pad navigation's own -- Core.lua,
		-- Safe.PadIgnore; the frame itself made by Core/Widgets.lua's Safe.CreateFrame)
		if MelloUI.Safe.PadIgnore then
			MelloUI.Safe.PadIgnore(mark)
		end
		-- (2.1.116; the user: "the cogwheel option should not be clickable on its own button in gamepad mode, instead
		-- when pressing Triangle, you get the option to select a enchant to track") no stop of MelloUI's own pad
		-- either: the slot's Y (the book's More) opens the same list, MelloUI.EnchantMarks.Open
		local Pad = rawget(MelloUI, "Gamepad")
		if Pad and Pad.Skip then
			Pad.Skip(mark)
		end
		return mark
	end

	function MK.Build()
		if MK.built then
			return
		end
		MK.built = true
		for _, slot in ipairs(GEAR.Slots()) do
			local game = MK.FRAMES[slot] and rawget(_G, MK.FRAMES[slot])
			local corner = MK.CORNER[slot]
			if game and corner then
				MK.marks[slot] = MK.Make(game, slot, corner)
			end
		end
	end

	-- another window's marks, made at its first show with the switch on
	function MK.BuildOther(o)
		if o.built then
			return
		end
		o.built = true
		for _, slot in ipairs(GEAR.Slots()) do
			local button = o.buttons[slot]
			local corner = o.corners[slot] or MK.CORNER[slot]
			if button and corner then
				local mark = MK.Make(button, slot, corner, o.size, o.grab[slot])
				mark.melloWindow = o.window   -- (its list opens over that window: MK.Host)
				o.marks[slot] = mark
			end
		end
	end

	-- (2.1.116) another window's slots wear the marks: `buttons` [slot] = its slot button, `corners` [slot] = the
	-- mark's corner on it (default: the game window's), `size` the mark's px, `grab` [slot] = how far past its edges
	-- each mark takes the click (MK.Make; none: its own square); nothing made until it shows. Its show and hide call
	-- MelloUI.EnchantMarks.Changed()
	function MK.Attach(key, window, buttons, corners, size, grab)
		MK.others[key] = { window = window, buttons = buttons, corners = corners or {}, size = size, grab = grab or {},
			marks = {} }
		MK.Shown()
	end

	-- (2.1.116; the user: "i think that the item slot button is overlayed on top of the cogwheel button") the mark on
	-- another window's slot `button` (nil: none made yet), for a frame that window lays over the slot (the book's
	-- secure cover: its stand-in of the mark, BookFight.lua)
	function MK.MarkOf(button)
		for _, o in pairs(MK.others) do
			for slot, b in pairs(o.buttons) do
				if b == button then
					return o.marks[slot]
				end
			end
		end
	end

	function MK.Event(_, event, unit)
		if event == "UNIT_INVENTORY_CHANGED" and (Secret(unit) or unit ~= "player") then
			return
		end
		MK.Refresh()
	end

	-- the gear's events, heard while the window is open with the marks on
	function MK.Listen(on)
		local f = MK.frame
		if not f then
			if not on then
				return
			end
			f = CreateFrame("Frame")
			Perf.SetScript(f, "OnEvent", MK.Event)
			MK.frame = f
		end
		if on then
			f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
			f:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
		else
			f:UnregisterAllEvents()
		end
	end

	-- the paper doll shown (or the switch flipped while it is): the marks made at the first need, laid, listening
	-- (and another window's: the gear heard while any window with marks is open)
	function MK.Shown()
		local paper = rawget(_G, "PaperDollFrame")
		local open = paper and paper:IsShown() and On("enchantMarks") or false
		if open then
			MK.Build()
		end
		local any = open
		for _, o in pairs(MK.others) do
			local shown = o.window:IsShown() and On("enchantMarks") or false
			if shown then
				MK.BuildOther(o)
			end
			any = any or shown
		end
		MK.Listen(any)
		MK.Refresh()
	end

	-- a window with marks hidden: the list closed; the gear still heard while another one is open
	function MK.Hidden()
		if MK.host then
			MelloUI.Widgets.ClosePictureMenu(MK.host)
		end
		MK.Shown()
	end

	-- the module switched off: no mark, no list, nothing heard
	function MK.Off()
		if MK.host then
			MelloUI.Widgets.ClosePictureMenu(MK.host)
		end
		MK.Listen(false)
		for _, mark in pairs(MK.marks) do
			mark:Hide()
		end
		for _, o in pairs(MK.others) do
			for _, mark in pairs(o.marks) do
				mark:Hide()
			end
		end
	end

	-- at the module's start, once: the paper doll's show and hide heard (nothing made)
	function MK.Hook()
		local paper = rawget(_G, "PaperDollFrame")
		if MK.hooked or not paper then
			return
		end
		MK.hooked = true
		Perf.HookScript(paper, "OnShow", MK.Shown)
		Perf.HookScript(paper, "OnHide", MK.Hidden)
	end

	-- the calls another window makes (MelloUI's book): Attach once, Changed at each show and hide, Mark for a slot's
	-- mark as it lays a frame of its own over the slot, Open for its list from the pad
	MelloUI.EnchantMarks = {
		Attach = MK.Attach,
		Mark = MK.MarkOf,
		-- (2.1.116) the list of the mark on another window's slot `button`, opened as its click opens it (the book's
		-- Y with a pad: More's Track Enchant); false: no mark shown there
		Open = function(button)
			local mark = MK.MarkOf(button)
			if not (mark and mark:IsShown()) then
				return false
			end
			MK.Click(mark, "LeftButton")
			return true
		end,
		Changed = function(window)
			if window and not window:IsShown() then
				MK.Hidden()
			else
				MK.Shown()
			end
		end,
	}
end

--------------------------------------------------------------------------------
-- Quest items (0.17.0; the user's pick of 2026-09-30, MelloUI-BuildData/
-- output/more_ideas_sketch/more_widgets.jpg, the top row). In a quest's
-- objective area -- the game's quest blob (C_Minimap.IsInsideQuestBlob), or
-- within NEAR yards of the objective Route follows -- with an item to use for
-- that quest in the bags (GetQuestLogSpecialItemInfo, as the Quest Tracker's
-- item buttons): the item's face, the ring the open objective's progress, the
-- count carried. A click on the face uses it: the column's secure face
-- ("/use item:<id>", Core/Reminders.lua `secure`), out of combat only, so the
-- row folds away in a fight. Checked on the quest log, the bags, a zone, a
-- stop and Route's 'where' (asked for only while a quest's item is carried).
--------------------------------------------------------------------------------

local qitem = { quest = nil, item = nil, icon = nil, name = nil, title = nil, have = 0, line = nil, done = nil,
	need = nil, any = false, wantsWhere = false, NEAR = 100, OWNER = "Widgets: quest items",
	guide = nil, fromGuide = false, spell = nil }   -- guide: a guide's items (the bus's "guideitem"); spell: its name

-- the open objective's line and progress: the first not finished (all done:
-- the last one)
function qitem.Objective(questID)
	qitem.line, qitem.done, qitem.need = nil, nil, nil
	local list = C_QuestLog and Ask(C_QuestLog.GetQuestObjectives, questID)
	if Secret(list) or type(list) ~= "table" then
		return
	end
	for i = 1, #list do
		local o = list[i]
		if type(o) == "table" then
			qitem.line, qitem.done, qitem.need = Text(o.text), Num(o.numFulfilled), Num(o.numRequired)
			if o.finished ~= true then
				return
			end
		end
	end
end

-- the player stands in the quest's objective area
function qitem.Inside(questID)
	local mm = _G.C_Minimap
	if mm and type(mm.IsInsideQuestBlob) == "function" then
		local inside = Ask(mm.IsInsideQuestBlob, questID)
		if not Secret(inside) and inside == true then
			return true
		end
	end
	local R = Route()
	if R and type(R.FollowedRemaining) == "function" then
		local left = Num((Ask(R.FollowedRemaining, R, questID)))
		return left ~= nil and left <= qitem.NEAR
	end
	return false
end

-- Route's 'where' wanted only while some quest's item is carried
function qitem.Where(on)
	on = on and On("questItem") or false
	local R = Route()
	if on ~= qitem.wantsWhere and R and type(R.WantWhere) == "function" then
		qitem.wantsWhere = on
		pcall(R.WantWhere, R, qitem.OWNER, on)
	end
end

function qitem.Read()
	qitem.quest, qitem.item, qitem.any = nil, nil, false
	local QL, special = C_QuestLog, _G.GetQuestLogSpecialItemInfo
	local count = (_G.C_Item and _G.C_Item.GetItemCount) or _G.GetItemCount
	if not (QL and type(QL.GetNumQuestLogEntries) == "function" and type(special) == "function") then
		return false
	end
	for i = 1, Num((Ask(QL.GetNumQuestLogEntries))) or 0 do
		local info = Ask(QL.GetInfo, i)
		local id = type(info) == "table" and not Secret(info.isHeader) and not info.isHeader and Num(info.questID)
		if id then
			local link, icon, _, whenDone = Ask(special, i)
			link = Text(link)
			local itemID = link and tonumber(link:match("item:(%d+)"))
			local have = itemID and Num((Ask(count, itemID))) or 0
			-- (2.1.52: an item the player made, named by MelloUI's own objective data, went with that data)
			-- (a finished quest keeps its item only when the game says so)
			local open = whenDone == true or Ask(QL.IsComplete, id) ~= true
			if have > 0 and open then
				qitem.any = true
				if not qitem.quest and qitem.Inside(id) then
					qitem.quest, qitem.item, qitem.have = id, itemID, have
					qitem.icon = not Secret(icon) and icon or nil
					qitem.name = Text((Ask(_G.C_Item and _G.C_Item.GetItemNameByID, itemID))) or (link and link:match("%[(.-)%]"))
					qitem.title = Text((Ask(QL.GetTitleForQuestID, id)))
					qitem.Objective(id)
				end
			end
		end
	end
	qitem.Where(qitem.any)
	return qitem.quest ~= nil
end

-- (the user, 2026-10-18: RestedXP's items for a step -- quest items, a
-- hearthstone, a mage's teleports and portals -- in this widget, not its own
-- window) no quest item here: the first a guide publishes on the bus's
-- "guideitem" (Route's reader of RestedXP Guides: { title, step, items = {
-- { kind = "item" / "spell", id, name, icon, count } } }), used by its own
-- secure face: "/use item:<id>", or "/cast <name>" for a spell
function qitem.Guide()
	local g = qitem.guide
	local e = type(g) == "table" and type(g.items) == "table" and g.items[1]
	if type(e) ~= "table" or not (e.id or e.name) then
		return false
	end
	qitem.fromGuide = true
	qitem.quest = nil
	qitem.item = e.kind == "item" and e.id or nil
	qitem.spell = e.kind == "spell" and e.name or nil
	qitem.have = Num(e.count) or 0
	qitem.icon, qitem.name = e.icon, e.name
	qitem.title, qitem.line, qitem.done, qitem.need = g.title, g.step, nil, nil
	return qitem.item ~= nil or qitem.spell ~= nil
end

local QITEM = {
	key = "questItem", column = true, label = TEXT.qiLabel, combat = false, hint = TEXT.qiHint,
	check = function()
		qitem.fromGuide, qitem.spell = false, nil
		return qitem.Read() or qitem.Guide()
	end,
	title = function()
		return qitem.name or TEXT.qiLabel
	end,
	text = function()
		return qitem.line or qitem.title or ""
	end,
	icon = function()
		return qitem.icon
	end,
	count = function()
		return not qitem.spell and qitem.have or nil
	end,
	fraction = function()
		if qitem.done and qitem.need and qitem.need > 0 then
			return qitem.done / qitem.need
		end
	end,
	time = function()
		return not InCombatLockdown() and M.Tr(TEXT.qiUse) or ""   -- (2.1.60: "Click to use" in German too)
	end,
	secure = function()
		if qitem.spell then
			return "/cast " .. qitem.spell
		end
		return qitem.item and ("/use item:" .. qitem.item) or nil
	end,
	tooltip = function(_, tip)
		local text = MelloUI.Look.TipPalette().text
		if qitem.title then
			tip:AddLine(M.F(TEXT.qiFor, qitem.title), text[1], text[2], text[3], true)
		end
		if not qitem.spell then
			tip:AddLine(M.F(TEXT.qiBags, qitem.have), text[1], text[2], text[3], true)
		end
	end,
}

--------------------------------------------------------------------------------
-- The healer drinking (0.17.0; the user's pick of 2026-09-30, more_widgets.jpg,
-- the bottom left: "if the game hides party mana: their Drink buff only, no
-- %"). Measured that day: party mana IS secret here
-- (C_Secrets.ShouldUnitPowerBeSecret), so nothing compares a mana value. For
-- the group's tank (Threat.IsTank) between pulls, a healer of the group with
-- the Drink buff: wait before the next pull. A healer is the HEALER role, or
-- with no roles set in the group a class that heals. Read out of combat only
-- (auras are hidden in a fight, AurasOpen); it goes when they stop drinking or
-- a fight starts.
--------------------------------------------------------------------------------

local healer = { names = {}, n = 0, icon = nil, fight = false, DRINK = 430,
	HEALS = { PRIEST = true, DRUID = true, PALADIN = true, SHAMAN = true } }

-- a group unit's token worth an aura look (UNIT_AURA's own: not the player's)
function healer.Watched(unit)
	return not Secret(unit) and type(unit) == "string" and (unit:find("^party%d") or unit:find("^raid%d")) ~= nil
end

function healer.Read()
	healer.n = 0
	wipe(healer.names)
	local T = MelloUI.Threat
	if healer.fight or InCombatLockdown() or not (T and T.Grouped() and T.IsTank()) or not AurasOpen() then
		return false
	end
	local U = C_UnitAuras
	local drink = Spell(healer.DRINK)
	if not (U and U.GetAuraDataBySpellName and drink) then
		return false
	end
	local raid = Ask(_G.IsInRaid) == true
	local last = raid and (Num((Ask(_G.GetNumGroupMembers))) or 0) or 4
	-- roles: when nobody in the group has one, the healing classes
	local roles = false
	for i = 1, last do
		local unit = (raid and "raid" or "party") .. i
		local role = Ask(_G.UnitGroupRolesAssigned, unit)
		roles = roles or (not Secret(role) and role ~= nil and role ~= "NONE")
	end
	for i = 1, last do
		local unit = (raid and "raid" or "party") .. i
		local me = Ask(UnitIsUnit, unit, "player")
		local heals
		if roles then
			heals = Ask(_G.UnitGroupRolesAssigned, unit) == "HEALER"
		else
			local _, class = Ask(UnitClass, unit)
			heals = not Secret(class) and healer.HEALS[class] == true
		end
		if me ~= true and heals and Useful(unit) then
			local aura = Ask(U.GetAuraDataBySpellName, unit, drink, "HELPFUL")
			if not Secret(aura) and type(aura) == "table" then
				healer.n = healer.n + 1
				healer.names[healer.n] = Text((Ask(UnitName, unit))) or "?"
				healer.icon = (not Secret(aura.icon) and aura.icon) or SpellIcon(healer.DRINK)
			end
		end
	end
	return healer.n > 0
end

local HEALER = {
	key = "healer", column = true, label = TEXT.healerLabel, kind = TEXT.healerKind, combat = false,
	check = function()
		return healer.Read()
	end,
	title = function()
		local n, names = healer.n, healer.names
		if n == 1 then
			return M.F(TEXT.healerOne, names[1])
		elseif n == 2 then
			return M.F(TEXT.healerTwo, names[1], names[2])
		end
		return M.F(TEXT.healerMany, n)
	end,
	text = TEXT.healerLine,
	icon = function()
		return healer.icon or SpellIcon(healer.DRINK)
	end,
	count = function()
		return healer.n > 1 and healer.n or nil
	end,
	tooltip = function(_, tip)
		local text = MelloUI.Look.TipPalette().text
		if healer.n > 2 then
			tip:AddLine(table.concat(healer.names, ", "), text[1], text[2], text[3], true)
		end
		tip:AddLine(M.Tr(TEXT.healerWhy), text[1], text[2], text[3], true)
	end,
}

--------------------------------------------------------------------------------
-- Rare Alert (0.18.5; user, 2026-10-04: MelloUI-BuildData/output/
-- rare_alert_sketch, look A, "make the Widget pulse when its detected"): a
-- rare or rare elite spotted nearby comes up as a row of the column -- its 3D
-- face (the creature id in its GUID: the column's model face; the icon where
-- the GUID is secret), the rare crest on the rim (the column's crest), its
-- name in silver (a rare elite's in gold), how far and which way while its
-- place is known, the glow bright and pulsing for its first PULSE seconds
-- (the column's alert) and the user's own sound (PlayUISound "rare", Rare
-- Alert Sound). Spotted by the game's own rare marks on the minimap
-- (VIGNETTE_MINIMAP_UPDATED, C_VignetteInfo: the mark's atlas says rare or
-- rare elite, its object GUID the creature, GetVignettePosition its place)
-- and by the units met -- a plate added, the target, the mouse -- whose
-- UnitClassification says rare or rareelite, hostile and alive. Every read
-- is tested for a secret first; a secret answer spots nothing. A click on
-- the face targets it (/targetexact, the column's secure face click, out of
-- combat); Lead Me There routes to its place (Route with the map pin: the
-- World Marker on it); the right click or Dismiss: Not now until a new rare
-- is raised. One rare at a time, the newest; the same one again
-- within AGAIN seconds comes back quietly (no sound, no pulse). It goes when
-- it dies, KEEP seconds after its mark left the minimap, or KEEP seconds
-- after a sighting without a mark. One table for the rare up (filled again,
-- never made per event); one timer at a time while it is up.
--------------------------------------------------------------------------------

local rare = { now = nil, alerted = {}, c = {}, pending = false, AGAIN = 300, KEEP = 60, PULSE = 12, EVERY = 15,
	KINDS = { vignettekill = "rare", vignettekillelite = "rareelite" },
	CLASSES = { rare = "rare", rareelite = "rareelite" },
	ICON = MelloUI.Widgets.IconPath("kill_rare") }   -- (0.25.0: the set's rare skull; a game icon until then)

-- the creature id in a creature's GUID ("Creature-0-...-<id>-<spawn>"); nil
-- for a secret, another kind or none
function rare.Npc(guid)
	guid = Text(guid)
	if not guid then
		return nil
	end
	local kind, id = guid:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)%-")
	if kind ~= "Creature" and kind ~= "Vehicle" then
		return nil
	end
	return tonumber(id)
end

-- a mark's place on the player's map: mapID, x, y (nil when not known)
function rare.Place(vignette)
	local mapID = Num((Ask(C_Map.GetBestMapForUnit, "player")))
	local V = _G.C_VignetteInfo
	if not (mapID and V and V.GetVignettePosition) then
		return nil
	end
	local pos = Ask(V.GetVignettePosition, vignette, mapID)
	if type(pos) ~= "table" or Secret(pos) then
		return nil
	end
	local x, y = Ask(pos.GetXY, pos)
	x, y = Num(x), Num(y)
	if not (x and y) then
		return nil
	end
	return mapID, x, y
end

-- whether the row belongs up now
function rare.Active()
	local r = rare.now
	if not (r and r.name) or r.dead then
		return false
	end
	if r.vignette and not r.off then
		return true   -- its mark on the minimap
	end
	return GetTime() - (r.off or r.seen) < rare.KEEP
end

-- one timer at a time while a rare is up: the row looked at again (its pulse
-- over, its time run out)
function rare.Tick()
	rare.pending = false
	Refresh("rare")
	if rare.Active() then
		rare.Wait()
	end
end

-- the pulse over: the glow back down (a refresh only; the Tick chain stays one)
function rare.PulseOver()
	Refresh("rare")
end

-- (every EVERY s, or sooner when its time runs out before that: it goes on
-- time, never up to EVERY s late)
function rare.Wait()
	if rare.pending then
		return
	end
	rare.pending = true
	local r, delay = rare.now, rare.EVERY
	if r and not (r.vignette and not r.off) then
		local left = rare.KEEP - (GetTime() - (r.off or r.seen)) + 0.1
		if left < delay then
			delay = left > 0.1 and left or 0.1
		end
	end
	C_Timer.After(delay, rare.Tick)
end

-- a rare spotted: the row up for it, a new one with the sound and the pulse
function rare.Spot(kind, name, npc, vignette, mapID, x, y)
	local now = GetTime()
	local r = rare.now
	local same = r ~= nil and r.name ~= nil and ((npc and r.npc == npc) or r.name == name)
	if not same then
		r = r or {}
		r.name, r.npc, r.vignette, r.mapID, r.x, r.y, r.dead, r.off, r.alertUntil = name, npc, nil, nil, nil, nil, nil, nil, nil
		local key = npc or name
		local last = rare.alerted[key]
		if not last or now - last >= rare.AGAIN then
			rare.alerted[key] = now
			r.alertUntil = now + rare.PULSE
			if M.db.rareSound ~= false then
				MelloUI:PlayUISound("rare")
			end
			C_Timer.After(rare.PULSE + 0.1, rare.PulseOver)
		end
		rare.now = r
	end
	r.kind, r.seen, r.off = kind, now, nil
	r.npc = r.npc or npc
	if vignette then
		r.vignette = vignette
	end
	if mapID then
		r.mapID, r.x, r.y = mapID, x, y
	end
	Refresh("rare", not same)
	rare.Wait()
end

-- VIGNETTE_MINIMAP_UPDATED: a mark come onto the minimap or gone from it
function rare.Vignette(guid, onMinimap)
	if Secret(guid) or type(guid) ~= "string" then
		return
	end
	local V = _G.C_VignetteInfo
	local info = V and Ask(V.GetVignetteInfo, guid)
	local r = rare.now
	local ours = r ~= nil and r.vignette == guid
	local dead = type(info) == "table" and not Secret(info.isDead) and info.isDead == true
	if type(info) ~= "table" or dead or (not Secret(onMinimap) and onMinimap == false) then
		if ours then
			if type(info) ~= "table" or dead then
				r.dead = true
			else
				r.off = GetTime()
			end
			Refresh("rare")
		end
		return
	end
	local atlas = Text(info.atlasName)
	local kind = atlas and rare.KINDS[atlas:lower()]
	local name = kind and Text(info.name)
	if not name then
		return
	end
	rare.Spot(kind, name, rare.Npc(info.objectGUID), guid, rare.Place(guid))
end

-- a unit met (a plate, the target, the mouse): a living, hostile rare
function rare.Unit(unit)
	local class = Text((Ask(UnitClassification, unit)))
	local kind = class and rare.CLASSES[class]
	if not kind then
		return
	end
	local hostile, dead = Ask(UnitCanAttack, "player", unit), Ask(UnitIsDead, unit)
	local name = Text((Ask(UnitName, unit)))
	if Secret(hostile) or hostile ~= true or Secret(dead) or not name then
		return
	end
	local r = rare.now
	if dead then
		if r and r.name == name then
			r.dead = true   -- (seen dead: the row goes)
			Refresh("rare")
		end
		return
	end
	rare.Spot(kind, name, rare.Npc((Ask(UnitGUID, unit))))
end

-- (2.1.43; the user: "Rarescanner is the engine ... we already have the rare notification in our widget") a rare
-- another addon spotted -- RareScanner's finds, Core/RareScannerLook.lua -- through the same path as ours (one row, the
-- same creature or name never twice)
function M:RareSpot(kind, name, npc, mapID, x, y)
	if not On("rare") or type(name) ~= "string" then
		return
	end
	rare.Spot(kind == "rareelite" and "rareelite" or "rare", name, npc, nil, mapID, x, y)
end

-- /mello widgets rare [elite] (the user, 2026-10-04: "how can i test the
-- widget without encountering a rare"): a made-up sighting through the same
-- path as a real one -- your target as the rare (its face, its name: the
-- face's click targets it), else a sample rare; its place a little north-east
-- of you, so the distance, the way and Lead Me There work. Always new: the
-- sound and the pulse each time. It goes 60 s later, as a unit seen.
function M:TestRare(elite)
	if not On("rare") then
		MelloUI:Print(M.Tr(TEXT.rareTestOff))
		return
	end
	local name = Text((Ask(UnitName, "target")))
	local npc = name and rare.Npc((Ask(UnitGUID, "target"))) or nil
	if not name then
		name, npc = TEXT.rareSample, 3056   -- (Ghost Howl, a rare of Mulgore; its face shows once the game knows it)
	end
	local mapID, x, y = Num((Ask(C_Map.GetBestMapForUnit, "player"))), nil, nil
	local pos = mapID and Ask(C_Map.GetPlayerMapPosition, mapID, "player")
	if type(pos) == "table" and not Secret(pos) then
		x, y = Ask(pos.GetXY, pos)
		x, y = Num(x), Num(y)
	end
	if x and y then
		x, y = x + 0.01, y - 0.01   -- (a little north-east)
	else
		mapID = nil
	end
	rare.now = nil
	rare.alerted[npc or name] = nil
	rare.Spot(elite and "rareelite" or "rare", name, npc, nil, mapID, x, y)
	MelloUI:Print(M.F(TEXT.rareTest, name))
end

-- (the /mello handler's "<module> <word>": Core/Config.lua reads a module's
-- SlashWords; "widgets" is a module and page word there, so its words live
-- here, never in a branch of the handler: /mello widgets column dumps the
-- widget column into the copy window)
M.SlashWords = {
	rare = function() M:TestRare(false) end,
	["rare elite"] = function() M:TestRare(true) end,
	column = function() MelloUI.Reminders:DumpColumn() end,
}

-- the way to its place (Lead Me There): Route with the map pin
function rare.Way()
	local r, R = rare.now, Route()
	if not (r and r.mapID and R and type(R.SetDestinationTo) == "function") then
		return
	end
	local c = rare.c
	c.mapID, c.x, c.y = r.mapID, r.x, r.y
	pcall(R.SetDestinationTo, R, c, r.name, true)
end

-- the way to the rare as words: its distance ("120 yd") and its bearing, or nil (its line, a dress's value)
function rare.Where()
	local r, R = rare.now, Route()
	if not (r and r.mapID and R and type(R.DistanceTo) == "function") then
		return nil
	end
	local c = rare.c
	c.mapID, c.x, c.y = r.mapID, r.x, r.y
	local ok, d = pcall(R.DistanceTo, R, c, true)
	d = ok and Num(d) or nil
	if not d then
		return nil
	end
	return type(R.YardsText) == "function" and R:YardsText(d) or (floor(d) .. " yd"), Bearing(r.mapID, r.x, r.y)
end

local RARE = {
	key = "rare", column = true, label = TEXT.rareLabel, priority = "now",
	when = { "where" },   -- (how far, again as the player moves)
	hint = TEXT.rareHint,
	check = function()
		return rare.Active()
	end,
	title = function()
		local r = rare.now
		if not (r and r.name) then
			return TEXT.rareLabel
		end
		if r.kind == "rareelite" then
			return r.name   -- (the column's gold)
		end
		local c = MelloUI.Meaning.rareSilver
		return r.name, c[1], c[2], c[3]
	end,
	text = function()
		local r = rare.now
		local what = r and r.kind == "rareelite" and TEXT.rareElite or TEXT.rare
		local where = TEXT.rareNear
		local yards, dir = rare.Where()
		if yards then
			where = dir and M.F(TEXT.rareFar, yards, dir) or yards
		end
		return M.F(TEXT.rareLine, what, where)
	end,
	-- (2.1.117: what a dress that lays its rows as its concept draws them asks -- Oldschool's Book look, WGT0:
	-- "Rare" on the plate, the name under it, the distance at the right, no line)
	kind = function()
		local r = rare.now
		return r and r.kind == "rareelite" and TEXT.rareElite or TEXT.rare
	end,
	value = function()
		return (rare.Where())
	end,
	line = "",
	model = function()
		return rare.now and rare.now.npc
	end,
	icon = rare.ICON,
	crest = function()
		return rare.now and rare.now.kind
	end,
	alert = function()
		local r = rare.now
		return r ~= nil and r.alertUntil ~= nil and GetTime() < r.alertUntil
	end,
	secure = function()
		local r = rare.now
		return r and r.name and ("/targetexact " .. r.name) or nil
	end,
	actions = {
		{ glyph = "way", tip = TEXT.rareWay, desc = TEXT.rareWayDesc, fn = rare.Way,
		  shown = function() return rare.now ~= nil and rare.now.mapID ~= nil end },
		{ glyph = "cross", tip = TEXT.rareDismiss, desc = TEXT.rareDismissDesc,
		  fn = function()
			local r = Rem()
			if r then
				r:Dismiss("rare")   -- (Not now: until a new rare is raised)
			end
		  end },
	},
}

--------------------------------------------------------------------------------
-- The specs, the events
--------------------------------------------------------------------------------

local ORDER = { "loot", "loot2", "loot3", "loot4", "corpse", "timed", "summon", "resurrect", "ready", "threat", "whisper",
	"pet", "auction", "craft",
	"cooldown", "questItem", "healer", "rare", "bags", "talents", "wellfed", "weapon", "buffs", "groupBuffs", "tracking", "enchants" }
local SPECS = { loot = LOOT, loot2 = LootSpec(2), loot3 = LootSpec(3), loot4 = LootSpec(4), corpse = CORPSE, timed = TIMED,
	summon = SUMMON, resurrect = RESURRECT, ready = READY, threat = THREAT,
	whisper = WHISPER, pet = PET, auction = AUCTION, craft = CRAFT, cooldown = COOLDOWN, questItem = QITEM,
	healer = HEALER, rare = RARE, bags = BAGS, talents = TALENTS,
	wellfed = WELLFED, weapon = WEAPON, buffs = BUFFS_SPEC, groupBuffs = GROUP, tracking = TRACK.SPEC,
	enchants = GEAR.SPEC }
-- (2.1.53) the loot rows past the first: on and off with Loot Rolls' one switch
local LOOT_USE = { loot2 = "loot", loot3 = "loot", loot4 = "loot" }
for _, key in ipairs(ORDER) do
	local spec = SPECS[key]
	if spec.column then
		local use = LOOT_USE[key] or key
		spec.enabled = function()
			return On(use)
		end
	end
end
M.SPECS = SPECS   -- (read only: the tests, a dump)

local EVENTS = {
	-- (2.1.53) the loot history: an open roll tooltip's list of who rolled drawn again (each flavour has some of these)
	loot = { "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS", "LOOT_HISTORY_ROLL_CHANGED", "LOOT_HISTORY_ROLL_COMPLETE",
		"LOOT_HISTORY_FULL_UPDATE", "LOOT_HISTORY_UPDATE_DROP", "LOOT_HISTORY_UPDATE_ENCOUNTER" },
	corpse = { "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "ZONE_CHANGED_NEW_AREA", "CORPSE_IN_RANGE", "CORPSE_OUT_OF_RANGE" },
	timed = { "QUEST_LOG_UPDATE" },
	summon = { "CONFIRM_SUMMON", "CANCEL_SUMMON" },
	resurrect = { "RESURRECT_REQUEST", "PLAYER_ALIVE", "PLAYER_UNGHOST" },
	ready = { "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED" },
	threat = { "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED",
		"PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" },
	whisper = {},   -- (the Chat module's bus event 'whisper': no game event of its own)
	pet ={ "UNIT_PET", "UNIT_HAPPINESS", "PET_UI_UPDATE" },
	auction = { "CHAT_MSG_SYSTEM", "AUCTION_HOUSE_SHOW_NOTIFICATION", "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", "MAIL_SHOW" },
	craft = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
		"UPDATE_TRADESKILL_CAST_STOPPED" },
	cooldown = { "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "BAG_UPDATE_COOLDOWN" },
	questItem = { "QUEST_LOG_UPDATE", "BAG_UPDATE_DELAYED", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
		"PLAYER_STOPPED_MOVING", "PLAYER_REGEN_ENABLED" },
	healer = { "UNIT_AURA", "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "UPDATE_SHAPESHIFT_FORM", "PLAYER_REGEN_DISABLED",
		"PLAYER_REGEN_ENABLED" },
	rare = { "VIGNETTE_MINIMAP_UPDATED", "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT" },
	bags = { "BAG_UPDATE_DELAYED" },
	talents = { "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE" },
	wellfed = { "UNIT_AURA" },
	weapon = { "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED" },
	buffs = { "UNIT_AURA", "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
		"BAG_UPDATE_DELAYED" },   -- (2.1.106: the bags, for Buffs By Name's items)
	groupBuffs = { "UNIT_AURA", "GROUP_ROSTER_UPDATE", "UNIT_CONNECTION", "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED" },
	tracking = TRACK.EVENTS,
	enchants = GEAR.EVENTS,
}
-- (the three that hear several of these: sets of their own)
qitem.HEARS, healer.HEARS, rare.HEARS = {}, {}, {}
for _, e in ipairs(EVENTS.questItem) do
	qitem.HEARS[e] = true
end
for _, e in ipairs(EVENTS.healer) do
	healer.HEARS[e] = true
end
for _, e in ipairs(EVENTS.rare) do
	rare.HEARS[e] = true
end

local function OnEvent(_, event, a1, a2, a3)
	if BUFF_EVENTS[event] then
		BuffEvent(event, a1)
	end
	if TRACK.HEARS[event] and On("tracking") then
		Refresh("tracking")
	end
	if GEAR.HEARS[event] and On("enchants") and (event ~= "UNIT_INVENTORY_CHANGED" or (not Secret(a1) and a1 == "player")) then
		Refresh("enchants")
	end
	if rare.HEARS[event] and On("rare") then
		if event == "VIGNETTE_MINIMAP_UPDATED" then
			rare.Vignette(a1, a2)
		elseif event == "NAME_PLATE_UNIT_ADDED" then
			if not Secret(a1) and type(a1) == "string" then
				rare.Unit(a1)
			end
		else
			rare.Unit(event == "PLAYER_TARGET_CHANGED" and "target" or "mouseover")
		end
	end
	if qitem.HEARS[event] and On("questItem") then
		Refresh("questItem")
	end
	if healer.HEARS[event] and On("healer") then
		if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
			healer.fight = event == "PLAYER_REGEN_DISABLED"
		end
		if event ~= "UNIT_AURA" or (not healer.fight and healer.Watched(a1)) then
			Refresh("healer")
		end
	end
	-- (2.1.61: each also told on the bus's 'lootrolls', for a look's own display: MelloUI.LootRolls)
	if event == "START_LOOT_ROLL" then
		LootAdd(a1, a2)
		RefreshLoot()
		MelloUI:Fire("lootrolls", event, Num(a1))
	elseif event == "CANCEL_LOOT_ROLL" then
		local id = Num(a1)
		if id then
			LootDrop(id)
			RefreshLoot()
			MelloUI:Fire("lootrolls", event, id)
		end
	elseif event == "CANCEL_ALL_LOOT_ROLLS" then
		loot.n = 0
		wipe(loot.rolls)
		RefreshLoot()
		MelloUI:Fire("lootrolls", event)
	elseif event == "LOOT_HISTORY_ROLL_CHANGED" or event == "LOOT_HISTORY_ROLL_COMPLETE" or event == "LOOT_HISTORY_FULL_UPDATE"
		or event == "LOOT_HISTORY_UPDATE_DROP" or event == "LOOT_HISTORY_UPDATE_ENCOUNTER" then
		if loot.n > 0 then
			loot.WhoChanged()
		end
		MelloUI:Fire("lootrolls", event)
	elseif event == "CORPSE_IN_RANGE" or event == "CORPSE_OUT_OF_RANGE" then
		corpse.near = event == "CORPSE_IN_RANGE" and corpse.ghost
		Refresh("corpse", corpse.near)
	elseif event == "UNIT_THREAT_LIST_UPDATE" or event == "UNIT_THREAT_SITUATION_UPDATE" or event == "PLAYER_TARGET_CHANGED"
		or event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_REGEN_ENABLED" then
		if On("threat") then
			Refresh("threat")
		end
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- (a new fight: a Not now from the last one is over)
		if On("threat") then
			Refresh("threat", true)
		end
	elseif event == "QUEST_LOG_UPDATE" then
		Refresh("timed")
	elseif event == "CONFIRM_SUMMON" then
		SummonRead()
		Refresh("summon", true)
	elseif event == "CANCEL_SUMMON" then
		summon.at = nil
		Refresh("summon")
	elseif event == "RESURRECT_REQUEST" then
		res.who = Text(a1)
		res.at = GetTime()
		local timer = Ask(_G.ResurrectHasTimer)
		local delay = Num((Ask(_G.GetCorpseRecoveryDelay))) or 0
		res.total = (Secret(timer) or timer ~= false) and (delay + 60) or nil
		Refresh("resurrect", true)
	elseif event == "READY_CHECK" then
		-- (the player's own check: nothing to answer, as in the game's box)
		if Ask(UnitIsUnit, a1, "player") == true then
			ready.at = nil
			Refresh("ready")
			return
		end
		ready.who, ready.at, ready.total = Text(a1), GetTime(), Num(a2)
		Refresh("ready", true)
		-- the game's box stays away (it no longer hears READY_CHECK), and its
		-- show was what played the alert and flashed the taskbar: both from
		-- here then (the game's kit, which Custom Sounds swaps for its bell)
		local box = _G.ReadyCheckFrame
		if not (type(box) == "table" and Ask(box.IsEventRegistered, box, "READY_CHECK") == true) then
			MelloUI:PlayUISound("ready_check")
			Ask(_G.FlashClientIcon)
		end
	elseif event == "READY_CHECK_CONFIRM" then
		local isPlayer = not Secret(a1) and type(a1) == "string" and Ask(UnitIsUnit, a1, "player")
		if isPlayer == true then
			ready.at = nil   -- (answered)
			Refresh("ready")
		end
	elseif event == "READY_CHECK_FINISHED" then
		ready.at = nil
		Refresh("ready")
	elseif event == "CHAT_MSG_SYSTEM" then
		if On("auction") then
			OnSystem(a1)
		end
	elseif event == "AUCTION_HOUSE_SHOW_NOTIFICATION" or event == "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION" then
		if On("auction") then
			OnAuctionNotice(a1, a2)
		end
	elseif event == "MAIL_SHOW" then
		if #auction.list > 0 then
			wipe(auction.list)
			Refresh("auction")
		end
	elseif event == "UNIT_SPELLCAST_START" then
		if a1 == "player" then
			CraftCastStart(a3)
		end
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if a1 == "player" and OurCast(a3) then
			craft.done = craft.done + 1
			craft.castAt = nil
			if craft.done >= craft.total then
				CraftEnd()
			else
				Refresh("craft")
			end
		end
	elseif event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
		if a1 == "player" and OurCast(a3) then
			CraftEnd()
		end
	elseif event == "UPDATE_TRADESKILL_CAST_STOPPED" then
		CraftEnd()
	elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
		CdScan()
	elseif event == "BAG_UPDATE_COOLDOWN" then
		CdSalt()
	elseif event == "BAG_UPDATE_DELAYED" then
		Refresh("bags")
	elseif event == "UNIT_PET" or event == "PET_UI_UPDATE" then
		if event == "PET_UI_UPDATE" or a1 == "player" then
			Refresh("pet", true)
		end
	elseif event == "UNIT_HAPPINESS" then
		Refresh("pet", true)
	elseif event == "PLAYER_LEVEL_UP" or event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
		Refresh("talents", true)
	elseif event == "UNIT_AURA" then
		if a1 == "player" and not InCombatLockdown() then
			Refresh("wellfed")
		end
	end
	-- (the corpse run and the resurrect offer both hear these)
	if event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST"
		or (event == "ZONE_CHANGED_NEW_AREA" and corpse.ghost) then
		if On("corpse") then
			CorpseState()
		end
		if event ~= "PLAYER_DEAD" and event ~= "ZONE_CHANGED_NEW_AREA" and res.at then
			res.at = nil
			Refresh("resurrect")
		end
	end
end

-- the switched-on uses' events (one this client does not have is refused,
-- not an error)
local function Listen()
	local f = state.frame
	if not f then
		return
	end
	f:UnregisterAllEvents()
	if not (M.isEnabled and M.db) then
		return
	end
	for _, key in ipairs(ORDER) do
		if M.db[key] == true then
			for _, event in ipairs(EVENTS[key]) do
				pcall(f.RegisterEvent, f, event)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The game's own windows the widgets stand in for (user, 2026-09-30: "i only
-- want people to see the widget one"). While a use is on, its game window
-- stays out of sight, put back when it goes off. Only C calls on the game's
-- frames, no key written on them and none of their layout run from here:
--   the ready check's box stops listening for READY_CHECK (its alert sound
--   and the taskbar flash are played by the widget's event instead);
--   the four loot roll frames still open and close as the game has them,
--   but draw nothing and take no clicks (hiding them from here would lay out
--   the screen's bottom frames as MelloUI's code: blocked in a fight).
--   the game's popups for a summon, a resurrect offer and the corpse (user,
--   2026-09-30, "Invisible popup") still open, time out and answer as the
--   game has them, but draw nothing and take no clicks; put back as they
--   close. Never hidden or shown from here: hiding one from an addon froze
--   Escape in 0.15.0, and the popup system's own "do not show" hook would
--   decline the summon. Told by the popup system's own callbacks
--   (PopupEventManager's PopupOpened / PopupClosed, each run through
--   securecallfunction: nothing of ours in the game's own calls). They
--   take a popup's place still: the next popup shows below them. None of
--   the three closes on Escape.
-- The Gamepad UI keeps the game's boxes (its D-pad does not reach a widget).
--------------------------------------------------------------------------------

local taken = { ready = false, loot = false, mouse = {} }   -- mouse: [frame] = true, its mouse taken off here

local function Mouse(frame, off, depth)
	if off then
		local ok, enabled = pcall(frame.IsMouseEnabled, frame)
		if ok and enabled == true then
			taken.mouse[frame] = true
			frame:EnableMouse(false)
		end
	elseif taken.mouse[frame] then
		taken.mouse[frame] = nil
		frame:EnableMouse(true)
	end
	if depth > 0 then
		for i = 1, select("#", frame:GetChildren()) do
			Mouse((select(i, frame:GetChildren())), off, depth - 1)
		end
	end
end

local function LootFrames(off)
	for i = 1, 4 do
		local f = _G["GroupLootFrame" .. i]
		if type(f) == "table" and f.SetAlpha and f.GetChildren then
			f:SetAlpha(off and 0 or 1)
			Mouse(f, off, 2)
		end
	end
end

local function ReadyBox(off)
	local f = _G.ReadyCheckFrame
	if type(f) == "table" and f.UnregisterEvent then
		if off then
			f:UnregisterEvent("READY_CHECK")
		else
			f:RegisterEvent("READY_CHECK")
		end
	end
end

local VEIL = { CONFIRM_SUMMON = "summon", RESURRECT = "resurrect", RESURRECT_NO_SICKNESS = "resurrect",
	RESURRECT_NO_TIMER = "resurrect", RECOVER_CORPSE = "corpse" }
local veiled = {}   -- [dialog] = true: made invisible here

local function Veil(dialog, on)
	veiled[dialog] = on or nil
	dialog:SetAlpha(on and 0 or 1)
	Mouse(dialog, on, 3)
end

local function PopupOpened(_, dialog)
	if type(dialog) ~= "table" or not dialog.SetAlpha then
		return
	end
	local which = dialog.which
	local use = type(which) == "string" and VEIL[which]
	local seen = use and On(use) and Rem() ~= nil and not MelloUI.Safe.GamepadUI()
	if seen and use == "summon" then
		if not Live(summon) then
			SummonRead()
			Refresh("summon", true)   -- (the box with no CONFIRM_SUMMON of its own: the row comes up all the same)
		end
		seen = Live(summon)
	elseif seen and use == "resurrect" then
		seen = Live(res)   -- (no offer heard, no row: the game's box stays)
	end
	local F = MelloUI.Fader
	if seen and F and type(F.Shown) == "function" and F:Shown("widgets") == false then
		seen = false
	end
	if seen then
		Veil(dialog, true)
	elseif veiled[dialog] then
		Veil(dialog, false)
	end
end

local function PopupClosed(_, dialog)
	if veiled[dialog] then
		Veil(dialog, false)
	end
end

local function TakeOver()
	local can = Rem() ~= nil and not MelloUI.Safe.GamepadUI()
	local takeReady, takeLoot = can and On("ready"), can and On("loot")
	if takeReady ~= taken.ready then
		taken.ready = takeReady
		ReadyBox(takeReady)
	end
	if takeLoot ~= taken.loot then
		taken.loot = takeLoot
		LootFrames(takeLoot)
	end
	-- the popups' two callbacks, once, from the first use that wants them
	-- (each looks at the switch itself); a popup shown now put back when
	-- its use went off
	local P = _G.PopupEventManager
	if not taken.popups and can and (On("summon") or On("resurrect") or On("corpse"))
		and type(P) == "table" and type(P.RegisterCallback) == "function" then
		taken.popups = true
		P:RegisterCallback("PopupOpened", PopupOpened, M)
		P:RegisterCallback("PopupClosed", PopupClosed, M)
	end
	for dialog in pairs(veiled) do
		local use = VEIL[dialog.which]
		if not (can and use and On(use)) then
			Veil(dialog, false)
		end
	end
end

-- (the Chat module: a new whisper's window waits for the widget's Reply
-- while the Whispers widget is on)
function M:Takes(use)
	return use == "whisper" and On("whisper") and Rem() ~= nil or false
end

-- the crafting batch: one post-hook for good, made with the first OnEnable
-- (it runs after the game's call, and only counts)
local hooked = false
local function HookCraft()
	if hooked or not (C_TradeSkillUI and type(C_TradeSkillUI.CraftRecipe) == "function") then
		return
	end
	hooked = true
	hooksecurefunc(C_TradeSkillUI, "CraftRecipe", function(recipeID, numCasts)
		if M.isEnabled then
			OnCraftRecipe(recipeID, numCasts)
		end
	end)
end

local function Register(on)
	local r = Rem()
	if not r or state.registered == on then
		return
	end
	state.registered = on
	for _, key in ipairs(ORDER) do
		if on then
			r:Register(SPECS[key])
		else
			r:Unregister(key)
		end
	end
end

-- a use's state read afresh (switched on, or the module on)
local function Read(key)
	if key == "loot" then
		LootRead()
		RefreshLoot()
		MelloUI:Fire("lootrolls", "READ")   -- (2.1.61: a reload in a group -- a look's own display reads them too)
		return
	elseif key == "corpse" then
		CorpseState()
	elseif key == "pet" then
		pet.hunter = nil
	end
	Refresh(key)
end

--------------------------------------------------------------------------------
-- The preview (0.17.0, Core/Preview.lua): sample rows of the widgets that are
-- switched on, while the scene wants them -- made-up names and numbers; a
-- click says it is a preview. Solo: Quest Items, your own buff missing (one
-- you know). Party: + a healer drinking until the pull, a group buff missing
-- (one of yours for the group), a loot roll after the kill. Registered with
-- the first scene, gone at its stop.
--------------------------------------------------------------------------------

local pv = { want = {}, registered = false, lootAt = 0, buffName = nil, buffIcon = nil, groupName = nil,
	groupIcon = nil }

local function PvWanted(key)
	return function()
		return pv.want[key] == true
	end
end

local function PvClick()
	MelloUI:Announce(M.Tr(TEXT.pvClick), "info")
end

local PV = {
	questItem = { key = "preview:questItem", column = true, label = TEXT.qiLabel, combat = false,
		check = PvWanted("questItem"), onClick = PvClick,
		title = function() return TEXT.pvQiName end,
		text = function() return TEXT.pvQiLine end,
		-- (INV_Misc_Bundle_01 is not in this client: an empty ring, seen 2026-12-09)
		icon = function() return "Interface\\Icons\\INV_Misc_Bag_10" end,
		count = function() return 5 end,
		fraction = function() return 3 / 8 end,
		time = function() return M.Tr(TEXT.qiUse) end },
	healer = { key = "preview:healer", column = true, label = TEXT.healerLabel, combat = false,
		check = PvWanted("healer"), onClick = PvClick,
		title = function()
			local P = MelloUI.Preview
			local h = P and P.PARTY[4]
			return M.F(TEXT.healerOne, h and h.name or "")
		end,
		text = function() return TEXT.healerLine end,
		icon = function() return SpellIcon(healer.DRINK) end },
	loot = { key = "preview:loot", column = true, label = TEXT.loot, priority = "now",
		check = PvWanted("loot"), onClick = PvClick,
		title = function()
			local fn = C_Item and C_Item.GetItemQualityColor or _G.GetItemQualityColor
			local r, g, b = Ask(fn, 2)
			if Num(r) and Num(g) and Num(b) then
				return TEXT.pvLootName, r, g, b
			end
			return TEXT.pvLootName
		end,
		text = function() return TEXT.lootLine end,
		icon = function() return "Interface\\Icons\\INV_Sword_04" end,
		progress = function() return pv.lootAt, 20 end,
		actions = {
			{ icon = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", tip = TEXT.need, desc = TEXT.needDesc, fn = PvClick },
			{ icon = "Interface\\Buttons\\UI-GroupLoot-Coin-Up", tip = TEXT.greed, desc = TEXT.greedDesc, fn = PvClick },
			{ icon = "Interface\\Buttons\\UI-GroupLoot-Pass-Up", tip = TEXT.pass, desc = TEXT.passDesc, fn = PvClick },
		} },
	buffs = { key = "preview:buffs", label = TEXT.buffsLabel, urgency = 12,
		check = PvWanted("buffs"), onClick = PvClick, persistent = PvWanted("buffs"),
		text = function() return M.F(TEXT.buffOne, pv.buffName or "") end,
		icon = function() return pv.buffIcon end },
	groupBuffs = { key = "preview:groupBuffs", label = TEXT.groupLabel, urgency = 10,
		check = PvWanted("groupBuffs"), onClick = PvClick, persistent = PvWanted("groupBuffs"),
		fight = PvWanted("groupBuffs"),
		text = function() return M.F(TEXT.groupOne, TEXT.pvGroupWho, pv.groupName or "") end,
		icon = function() return pv.groupIcon end },
}
local PV_ORDER = { "questItem", "healer", "loot", "buffs", "groupBuffs" }

-- your own buffs for the samples: the first you know, the first for the group
local function PvBuffs()
	pv.buffName, pv.buffIcon, pv.groupName, pv.groupIcon = nil, nil, nil, nil
	local ok, mine = pcall(MyBuffs)
	for i = 1, ok and #mine or 0 do
		local b = mine[i]
		local name, id = BuffName(b)
		if not pv.buffName then
			pv.buffName, pv.buffIcon = name, SpellIcon(id)
		end
		if b.group and not pv.groupName then
			pv.groupName, pv.groupIcon = name, SpellIcon(id)
		end
	end
end

local function PvRefresh()
	local R = Rem()
	if not R then
		return
	end
	for _, key in ipairs(PV_ORDER) do
		R:Refresh(PV[key].key, true)
	end
end

local function OnPreview(beat, mode)
	local R = Rem()
	if not (R and M.isEnabled) then
		return
	end
	local want = pv.want
	if beat == "start" then
		if not pv.registered then
			pv.registered = true
			for _, key in ipairs(PV_ORDER) do
				R:Register(PV[key])
			end
		end
		PvBuffs()
		local P = MelloUI.Preview
		local party = mode == "party"
		local column, byPortrait = P:Plays("widgets"), P:Plays("reminders")
		want.questItem = column and On("questItem")
		want.buffs = byPortrait and On("buffs") and pv.buffName ~= nil
		want.healer = column and party and On("healer")
		want.groupBuffs = byPortrait and party and On("groupBuffs") and pv.groupName ~= nil
		want.loot = false
	elseif beat == "pull" then
		want.healer = false   -- (the tank pulled: no more waiting)
	elseif beat == "kill" then
		if mode == "party" and On("loot") and MelloUI.Preview:Plays("widgets") then
			want.loot, pv.lootAt = true, GetTime()
		end
	elseif beat == "stop" then
		wipe(want)
		if pv.registered then
			pv.registered = false
			for _, key in ipairs(PV_ORDER) do
				R:Unregister(PV[key].key)
			end
		end
		return
	end
	PvRefresh()
end

--------------------------------------------------------------------------------
-- Module
--------------------------------------------------------------------------------

function M:OnInit(db)
	self.db = db
	M.Mine.Sweep(db)   -- (2.1.114: the picks from before, this character's or nobody's; a few lookups)
	MelloUI:On("whisper", OnWhisper, "Widgets: whispers")
	MelloUI:On("where", CorpseWhere, "Widgets: corpse")
	MelloUI:On("preview", OnPreview, "Widgets: preview")
	MelloUI:On("fade", function(key, how)
		if key == "widgets" and how == "faded" then
			for dialog in pairs(veiled) do
				Veil(dialog, false)
			end
		end
	end, "Widgets: popups")
	MelloUI:On("where", function()
		if qitem.wantsWhere then
			Refresh("questItem")
		end
	end, qitem.OWNER)
	-- (1.2.0) a star put on or taken off in Dungeon Info: a roll up for that item marked again
	MelloUI:On("dungeonInfo:tracked", function()
		if loot.n > 0 then
			RefreshLoot()
		end
	end, "Widgets: loot rolls")
	-- a guide's items for its step (qitem.Guide)
	MelloUI:On("guideitem", function(data)
		qitem.guide = type(data) == "table" and data or nil
		if On("questItem") then
			Refresh("questItem")
		end
	end, qitem.OWNER .. ": a guide's")
	-- (2.1.0) another addon took a use over or gave it back: as its switch moving (MelloUI.Overlaps)
	MelloUI:On("overlap", function(job)
		if M.isEnabled and M.db and M.db[job] == true and OVERLAP[job] == job then
			M:OnSettingChanged(job, On(job), M.db)
		end
	end, "Widgets: overlaps")
end

function M:OnEnable(db)
	self.db = db
	if not state.frame then
		state.frame = CreateFrame("Frame")
		Perf.SetScript(state.frame, "OnEvent", OnEvent)
	end
	HookCraft()
	GEAR.Marks.Hook()   -- (2.1.114: the character window's show heard; nothing made)
	GEAR.Marks.Shown()
	Listen()
	Register(true)
	TakeOver()
	for _, key in ipairs(ORDER) do
		if db[key] == true then
			Read(key)
		end
	end
end

function M:OnDisable()
	Listen()
	TakeOver()
	GEAR.Marks.Off()   -- (2.1.114: the module off, no mark on the character window)
	if not (MelloUI.restartingModules and M.isEnabled) then
		Register(false)
	end
	local R = Route()
	if corpse.ghost and R and type(R.WantWhere) == "function" then
		pcall(R.WantWhere, R, "Widgets", false)
	end
	corpse.ghost = false
	qitem.Where(false)
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	-- (2.1.114) one of this character's own picks (M.Mine): its field
	if type(key) == "string" and key:sub(1, 5) == "mine_" then
		key = key:match("_(%a+)$") or key
	end
	if SPECS[key] then
		Listen()
		TakeOver()
		if value then
			Read(key)
		else
			if key == "corpse" then
				CorpseState()
			elseif key == "questItem" then
				qitem.Where(false)
			end
			if key == "loot" then
				RefreshLoot()
			else
				Refresh(key)
			end
		end
	elseif key == "bagsAt" then
		Refresh("bags", true)
	elseif key == "buffOff" or key == "buffNames" then   -- (2.1.28: Which Buffs; 2.1.106: Buffs By Name)
		Refresh("buffs", true)
		if key == "buffNames" then
			Refresh("weapon", true)   -- (a typed oil, stone or poison is Weapon Buffs')
		end
	elseif key == "groupBuffOff" then
		Refresh("groupBuffs", true)
	elseif key == "trackPick" or key == "trackNames" then   -- (2.1.104: Which Tracking; 2.1.105: Track By Name)
		Refresh("tracking", true)
	elseif key == "gearEnchants" then   -- (2.1.105: Which Enchants)
		Refresh("enchants", true)
		GEAR.Marks.Refresh()   -- (2.1.114: the character window's marks show the same picks)
	elseif key == "enchantMarks" then
		GEAR.Marks.Shown()
	end
end
