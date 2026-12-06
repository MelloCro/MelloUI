--------------------------------------------------------------------------------
-- MelloUI - the quest log read (2.1.116)
--
-- One reader of the game's quest log for every window of MelloUI's that shows it (CLAUDE.md rule 5: one system per
-- job): MelloUI's map quest log (MelloUI_Map/MapQuestLog.lua) and the book's Quest Log page
-- (MelloUI_Book/BookQuestLog.lua). Taken out of MapQuestLog.lua when the book's page came (docs/plans/book-questlog.md).
-- Only reads: no Blizzard frame touched. A few of the game's reads ask its selected quest (the timer, the criteria
-- spell, the skill, honor and title rewards: its QuestInfo.lua); those select the quest for the moment and put the
-- selection back, as the game's own abandon does (QuestMapQuestOptions_AbandonQuest). Every value read secret-safe.
--
--   QR.Ask(fn, ...)               fn(...) guarded: its first result, or nil (missing, raised, secret)
--   QR.Read(entries) -> n, quests the log in the game's order into `entries` (its tables reused, n of them filled): a
--                                 zone heading { header = true, title, count, collapsed } and its quests { header =
--                                 false, id, index, title, level, tag ("(Dungeon)": QuestInk.Tag), zone, complete,
--                                 failed }; hidden quests left out; quests: how many
--   QR.Text(index) -> story, summary   the quest's log text (the game's own words)
--   QR.TurnIn(id) -> name, cont, wx, wy, zone   who takes it back, and where (the Quest List's data)
--   QR.Giver(id) -> name, zone, item   who gave it, and where (the Quest List's data; item: started from an item, its
--                                 name); else the game's portrait giver's name (no zone)
--   QR.Details(id, out) -> out    the quest's page beyond its lines: timeLeft (s), failed, waypoint (the next one's
--                                 text), requiredMoney, groupSize, spell = { id, name, icon, done } (a spell to learn),
--                                 repeatable
--   QR.Rewards(id, out) -> out    every reward the game's log shows: out.reward / out.choice (items: { kind, index,
--                                 name, icon, count, itemID, quality, usable }), out.currencies ({ name, icon, count,
--                                 currencyID, quality }), out.spells ({ id, name, icon }), out.money (copper), out.xp,
--                                 out.honor, out.skill = { name, icon, points }, out.title; out.any: something to show
--   QR.RewardLink(kind, index, id, name, itemID)   a reward's item link: the quest's own (checked against its name),
--                                 else the item's own
--   QR.Coins(copper)              the money as the client writes it (coin pictures), or nil
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Safe = MelloUI.Safe
local Plain, Finite, Text, Secret = Safe.Value, Safe.Finite, Safe.Text, Safe.IsSecret
local pcall, type, wipe = pcall, type, wipe

local QR = {}
MelloUI.QuestLogRead = QR

local function Ask(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, v = pcall(fn, ...)
	if ok and not Secret(v) then
		return v
	end
	return nil
end
QR.Ask = Ask

local function Q(name)
	local t = rawget(_G, "C_QuestLog")
	return type(t) == "table" and t[name] or nil
end

local function Global(name)
	local fn = rawget(_G, name)
	return type(fn) == "function" and fn or nil
end

--------------------------------------------------------------------------------
-- the list
--------------------------------------------------------------------------------

local function Entry(entries, n)
	local e = entries[n]
	if not e then
		e = {}
		entries[n] = e
	end
	return e
end

function QR.Read(entries)
	local n, quests = 0, 0
	local count = Finite(Ask(Q("GetNumQuestLogEntries"))) or 0
	local getInfo = Q("GetInfo")
	if not getInfo then
		return 0, 0
	end
	local QI = MelloUI.QuestInk
	local head
	for i = 1, count do
		local info = Ask(getInfo, i)
		if type(info) == "table" and not Plain(info.isHidden) then
			if Plain(info.isHeader) then
				n = n + 1
				head = Entry(entries, n)
				head.header, head.title, head.count, head.id = true, Text(info.title) or "", 0, nil
				head.collapsed = Plain(info.isCollapsed) == true
			else
				local id = Finite(info.questID)
				if id and id > 0 then
					n = n + 1
					local e = Entry(entries, n)
					e.header, e.id, e.index = false, id, i
					e.title, e.level = Text(info.title) or "", Finite(info.level)
					-- (2.1.107: its kind as the game's own log writes it after the title -- "(Dungeon)" --, nil a plain one)
					e.tag = QI and QI.Tag and QI.Tag(id, true) or nil
					e.zone = head and head.title or ""
					e.complete = Ask(Q("IsComplete"), id) == true
					e.failed = Ask(Q("IsFailed"), id) == true
					e.collapsed = nil
					quests = quests + 1
					if head then
						head.count = head.count + 1
					end
				end
			end
		end
	end
	return n, quests
end

-- a quest's log text: its story and its objectives' summary (the game's own words)
function QR.Text(index)
	local fn = Global("GetQuestLogQuestText")
	if not (fn and index) then
		return nil, nil
	end
	local ok, story, summary = pcall(fn, index)
	if not ok then
		return nil, nil
	end
	return Text(story), Text(summary)
end

-- who takes it back, and where (the Quest List's data, when it is loaded)
function QR.TurnIn(id)
	local fn = rawget(MelloUI, "QuestTurnIn")
	if type(fn) ~= "function" then
		return nil
	end
	local ok, name, _, cont, wx, wy, zone = pcall(fn, MelloUI, id)
	if not ok then
		return nil
	end
	return Text(name), Finite(cont), Finite(wx), Finite(wy), Text(zone)
end

-- who gave it, and where: the Quest List's data (MelloUI_QuestList: MelloUI:QuestGiver), else the game's own portrait
-- giver's name
function QR.Giver(id)
	local fn = rawget(MelloUI, "QuestGiver")
	if type(fn) == "function" then
		local ok, name, zone, item = pcall(fn, MelloUI, id)
		if ok and Text(name) then
			return Text(name), Text(zone), item == true
		end
	end
	local index = Finite(Ask(Q("GetLogIndexForQuestID"), id))
	local portrait = Q("GetQuestLogPortraitGiver")
	if index and portrait then
		local ok, _, _, name = pcall(portrait, index)
		name = ok and Text(name) or nil
		if name then
			return name, nil, false
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- a quest's page
--------------------------------------------------------------------------------

-- fn(...) read while quest `id` is the game's selected one, the selection put back after
local function WithSelected(id, fn, ...)
	local get, set = Q("GetSelectedQuest"), Q("SetSelectedQuest")
	if not (get and set and type(fn) == "function") then
		return nil
	end
	local was = Ask(get)
	local swap = was ~= id
	if swap then
		pcall(set, id)
	end
	local ok, a, b, c, d = pcall(fn, ...)
	if swap then
		pcall(set, was or 0)
	end
	if ok then
		return a, b, c, d
	end
	return nil
end
QR.WithSelected = WithSelected

local function ReadSelected(out)
	-- (QuestInfo.lua: the timer, the spell a quest teaches as its criteria)
	out.timeLeft = Finite((Ask(Global("GetQuestLogTimeLeft"))))
	local crit = Global("GetQuestLogCriteriaSpell")
	if crit then
		local ok, spellID, name, icon, done = pcall(crit)
		if ok and Finite(spellID) and Text(name) then
			out.spell = { id = Finite(spellID), name = Text(name), icon = Plain(icon), done = Plain(done) == true }
		end
	end
end

function QR.Details(id, out)
	out = wipe(out or {})
	WithSelected(id, ReadSelected, out)
	if out.timeLeft and out.timeLeft <= 0 then
		out.timeLeft = nil
	end
	out.failed = Ask(Q("IsFailed"), id) == true
	out.waypoint = Text(Ask(Q("GetNextWaypointText"), id))
	local money = Finite(Ask(Q("GetRequiredMoney"), id)) or 0
	out.requiredMoney = money > 0 and money or nil
	local group = Finite(Ask(Q("GetSuggestedGroupSize"), id)) or 0
	out.groupSize = group > 0 and group or nil
	out.repeatable = Ask(Q("IsRepeatableQuest"), id) == true
	return out
end

-- the item rewards of one kind ("reward": every one; "choice": one of them) into `list`
local function Items(id, kind, list)
	local count = Finite(Ask(Global(kind == "choice" and "GetNumQuestLogChoices" or "GetNumQuestLogRewards"), id, true))
		or 0
	local info = Global(kind == "choice" and "GetQuestLogChoiceInfo" or "GetQuestLogRewardInfo")
	if count <= 0 or not info then
		return
	end
	for i = 1, count do
		local ok, name, texture, amount, quality, usable, itemID = pcall(info, i, id)
		name = ok and Text(name) or nil
		if name then
			list[#list + 1] = { kind = kind, index = i, name = name, icon = Plain(texture), count = Finite(amount) or 1,
				quality = Finite(quality), usable = Plain(usable) ~= false, itemID = Finite(itemID) }
		end
	end
end

local function ReadSelectedRewards(out, id)
	local ok, name, icon, points = pcall(Global("GetQuestLogRewardSkillPoints") or error, id)
	points = ok and Finite(points) or 0
	if points > 0 then
		out.skill = { name = Text(name) or "", icon = Plain(icon), points = points }
	end
	local honor = Finite((Ask(Global("GetQuestLogRewardHonor"), id))) or 0
	out.honor = honor > 0 and honor or nil
	out.title = Text((Ask(Global("GetQuestLogRewardTitle"))))
end

function QR.Rewards(id, out)
	out = out or {}
	out.reward, out.choice, out.currencies, out.spells = wipe(out.reward or {}), wipe(out.choice or {}),
		wipe(out.currencies or {}), wipe(out.spells or {})
	out.money, out.xp, out.honor, out.skill, out.title, out.any = 0, 0, nil, nil, nil, false
	local show = Q("ShouldShowQuestRewards")
	if show and Ask(show, id) == false then
		return out
	end
	Items(id, "reward", out.reward)
	Items(id, "choice", out.choice)
	local sys = rawget(_G, "C_QuestInfoSystem")
	local cur = type(sys) == "table" and Ask(sys.GetQuestRewardCurrencies, id)
	if type(cur) == "table" then
		for _, c in ipairs(cur) do
			local name = type(c) == "table" and Text(c.name)
			if name then
				out.currencies[#out.currencies + 1] = { name = name, icon = Plain(c.texture),
					count = Finite(c.totalRewardAmount) or Finite(c.baseRewardAmount) or 0,
					currencyID = Finite(c.currencyID), quality = Finite(c.quality) }
			end
		end
	end
	local spells = type(sys) == "table" and Ask(sys.GetQuestRewardSpells, id)
	if type(spells) == "table" then
		for _, spellID in ipairs(spells) do
			spellID = Finite(spellID)
			local info = spellID and Ask(sys.GetQuestRewardSpellInfo, id, spellID)
			if type(info) == "table" and Text(info.name) then
				out.spells[#out.spells + 1] = { id = spellID, name = Text(info.name), icon = Plain(info.texture) }
			end
		end
	end
	out.money = Finite(Ask(Global("GetQuestLogRewardMoney"), id)) or 0
	out.xp = Finite(Ask(Global("GetQuestLogRewardXP"), id)) or 0
	WithSelected(id, ReadSelectedRewards, out, id)
	out.any = #out.reward > 0 or #out.choice > 0 or #out.currencies > 0 or #out.spells > 0 or out.money > 0
		or out.xp > 0 or out.honor ~= nil or out.skill ~= nil or out.title ~= nil
	return out
end

-- (2.1.102; Agge on Discord: "Shift-clicking Vanq Sword in questlog ... for my personal bug") a reward's link, as the
-- game's own quest log has it: the quest's item link (its quest named, as the tooltip's), checked against the reward's
-- own name (a client that read the game's selected quest instead links nothing wrong); else the item's own link
function QR.RewardLink(kind, index, id, name, itemID)
	name = Text(name)
	local link = Text((Ask(Global("GetQuestLogItemLink"), kind, index, id)))
	if link and name and link:find("[" .. name .. "]", 1, true) then
		return link
	end
	local item = rawget(_G, "C_Item")
	if itemID and type(item) == "table" then
		local ok, _, own = pcall(item.GetItemInfo, itemID)
		own = ok and Text(own) or nil
		if own then
			return own
		end
	end
	return nil
end

-- the coins as the client writes them: C_CurrencyInfo's, else the old global
function QR.Coins(copper)
	copper = Finite(copper) or 0
	if copper <= 0 then
		return nil
	end
	local C = rawget(_G, "C_CurrencyInfo")
	return Text(Ask(type(C) == "table" and C.GetCoinTextureString or Global("GetCoinTextureString"), copper))
end
