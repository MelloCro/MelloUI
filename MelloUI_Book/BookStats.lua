--------------------------------------------------------------------------------
-- MelloUI Book - the Character page's stat rows
--
-- The game's Character window's stats (docs/plans/book-character-parity.md B4: the client's own
-- PaperDollFrame / PaperDollFrameStats, Camelot), read again here for the book's six boxes. Every number can be
-- secret on this client: a read that is secret is never compared, added or formatted in Lua; it goes to the row as
-- it is and the row writes it with SetFormattedText (which takes a secret). A value the game works out from two
-- reads (a sum, a ratio) is worked out only when every read is plain. A row the game leaves out at 0 is left out
-- only when its value is plain and 0 (the user, 2026-12-04: Critical Strike too).
--
-- In a fight the game hands the page secret numbers: they cannot be tested for 0 or added up, so a row read secret
-- shows as it last did from plain reads (left out or not, its colour, its tooltip, its text), and no row comes or
-- goes and no box changes (the user in game, 2026-12-04: "stats are switching places, picture 1 is in combat,
-- picture 2 is outside of combat"). Its live number stays where it is the same number written the same way (an
-- attribute's "183"); the rest show the number from before the fight until the fight ends (PLAYER_REGEN_ENABLED).
--
--   Stats.Groups()          the groups for the boxes, in the book's order: { key, title, rows = { row, ... } }
--   row = { label, text | secret + fmt, mood (1 up, -1 down), icon (an atlas), tip(row, tooltip) }
--
-- The rows' tables are made once (Stats.Groups() refills them), so a refresh makes nothing.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Secret = Safe.IsSecret
local Num = Safe.Number
local Book = MelloUI.Book

local Stats = {}
Book.Stats = Stats

local floor, ceil, max, min, format = math.floor, math.ceil, math.max, math.min, string.format

local function G(name, fallback)
	local v = _G[name]
	return type(v) == "string" and v ~= "" and v or fallback
end

-- a plain number as the game writes it (4,139)
local function Big(n)
	local f = _G.BreakUpLargeNumbers
	if type(f) == "function" then
		local ok, s = pcall(f, n)
		if ok and type(s) == "string" then
			return s
		end
	end
	return tostring(n)
end

-- every result of fn(...), or nothing when fn is missing or raised
local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	return select(2, pcall(fn, ...))
end

-- true when any of the reads is secret or missing (then nothing is worked out from them)
local function AnySecret(...)
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if v == nil or Secret(v) then
			return true
		end
	end
	return false
end

--------------------------------------------------------------------------------
-- the rows (one table each, refilled)
--------------------------------------------------------------------------------

local rows = {}
local function Row(key)
	local r = rows[key]
	if not r then
		r = { key = key }
		rows[key] = r
	end
	r.label, r.text, r.secret, r.fmt, r.mood, r.icon, r.tip, r.hide, r.lines = nil, nil, nil, nil, nil, nil, nil, nil, nil
	r.blind, r.pfmt, r.pval = nil, nil, nil
	return r
end

-- the row's value: a plain number in `fmt` (or the text given), a secret as it is (the row then read blind: Settle)
local function SetValue(r, v, fmt, plainText)
	if v == nil then
		r.text = "--"
	elseif Secret(v) then
		r.secret, r.fmt, r.blind = v, fmt or "%s", true
	else
		r.text = plainText or format(fmt or "%s", v)
		r.pfmt, r.pval = fmt, v
	end
end

-- true, and the row marked blind, when any of the reads is secret (a missing read is not): the row's caller then
-- leaves its value unset and Settle gives it the one from its last plain reads
local function Blind(r, ...)
	for i = 1, select("#", ...) do
		if Secret((select(i, ...))) then
			r.blind = true
			return true
		end
	end
	return false
end

local function HideAtZero(r, v)
	if Num(v) and v == 0 then
		r.hide = true
	end
end

local function Mood(pos, neg)
	pos, neg = Num(pos), Num(neg)
	if neg and neg < 0 then
		return -1
	end
	if pos and pos > 0 then
		return 1
	end
	return 0
end

local function Lines(r, ...)
	local t = r.buf or {}   -- (one table a row, made once)
	r.buf = t
	wipe(t)
	for i = 1, select("#", ...) do
		local s = select(i, ...)
		if type(s) == "string" and s ~= "" then
			t[#t + 1] = s
		end
	end
	r.lines = t
end

-- what a stat does, in the game's own words (the user in game, 2026-12-04: hovering a stat "does not actually show
-- what each stat does it only says the name of the stat and how much you have"): the lines the game's Character
-- window gives (Camelot PaperDollFrame.lua, PaperDollFrameStats.lua), their numbers from the same reads. Where the
-- game writes its line into the stat's frame (an attribute's, a resistance's), its own function writes it into a
-- table of the book's (it writes nothing else); where it writes the tooltip itself (haste, hit, crit, armor), its
-- strings by its rules.
local stand = {}
local function GameLine(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	wipe(stand)
	local ok = pcall(fn, stand, ...)
	local line = stand.tooltip2
	if ok and type(line) == "string" and not Secret(line) then
		return line
	end
end

-- one of the game's strings filled in, or nothing when it is missing or the values do not fit it
local function GF(name, ...)
	local s = _G[name]
	if type(s) ~= "string" then
		return nil
	end
	local ok, line = pcall(format, s, ...)
	if ok and type(line) == "string" and not Secret(line) then
		return line
	end
end

-- the player's class file name ("WARRIOR"), "" when it cannot be read
local function ClassFile()
	local _, class = Call(UnitClass, "player")
	return type(class) == "string" and not Secret(class) and class or ""
end

-- the classes the game gives ranged lines (haste, hit, crit: PaperDollFrameStats.lua)
local function RangedClass()
	local class = ClassFile()
	return class == "WARRIOR" or class == "HUNTER" or class == "ROGUE"
end

local function Level()
	return Num(Call(UnitLevel, "player"))
end

--------------------------------------------------------------------------------
-- General
--------------------------------------------------------------------------------

local function Health()
	local r = Row("health")
	r.label = G("HEALTH", "Health")
	local v = Call(UnitHealthMax, "player")
	SetValue(r, v, "%d", Num(v) and Big(v))
	Lines(r, G("STAT_HEALTH_TOOLTIP", ""))
	return r
end

local function Power()
	local r = Row("power")
	local powerType, token = Call(UnitPowerType, "player")
	local name = Safe.Text(token) and G(token, nil)
	if not name then
		r.hide = true
		return r
	end
	r.label = name
	local v = Call(UnitPowerMax, "player", powerType)
	SetValue(r, v, "%d", Num(v) and Big(v))
	Lines(r, G("STAT_" .. token .. "_TOOLTIP", ""))
	return r
end

-- (the user's fix, 2026-12-04: it follows while the page shows -- the page asks again on SPEED_UPDATE and while moving;
-- read secret in a fight it says "--", not the speed from before it: a fight slows and hastes)
local function MoveSpeed()
	local r = Row("speed")
	r.label = G("STAT_MOVEMENT_SPEED", "Movement Speed")
	local _, run, _, swim = Call(GetUnitSpeed, "player")
	local swimming = Call(IsSwimming)
	local speed = swimming and swim or run
	if Num(speed) then
		SetValue(r, speed, nil, format("%d%%", floor(speed / 7 * 100 + 0.5)))
	else
		SetValue(r, nil)
	end
	return r
end

local function ItemLevel()
	local r = Row("itemlevel")
	r.label = G("STAT_AVERAGE_ITEM_LEVEL", "Item Level")
	local overall, equipped = Call(GetAverageItemLevel)
	if Blind(r, overall, equipped) then
		return r
	end
	local v = Num(equipped) or Num(overall)
	SetValue(r, v, nil, v and format("%d", floor(v)))
	if Num(overall) and Num(equipped) then
		Lines(r, format(G("STAT_AVERAGE_ITEM_LEVEL_TOOLTIP", "%s"), format("%d", floor(overall))))
	end
	return r
end

-- durability: the worn items' average, the lowest one and the repair cost (at a merchant that repairs) in its tip
local DURABLE = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
function Stats.Durability(slot)
	local cur, top = Call(GetInventoryItemDurability, slot)
	cur, top = Num(cur), Num(top)
	if cur and top and top > 0 then
		return cur / top
	end
end

local function Durability()
	local r = Row("durability")
	r.label = G("DURABILITY", "Durability")
	local sum, n, low = 0, 0, nil
	for _, slot in ipairs(DURABLE) do
		if Blind(r, Call(GetInventoryItemDurability, slot)) then
			return r
		end
		local f = Stats.Durability(slot)
		if f then
			sum, n = sum + f, n + 1
			low = low and min(low, f) or f
		end
	end
	if n == 0 then
		r.hide = true
		return r
	end
	SetValue(r, 0, nil, format("%d%%", floor(sum / n * 100 + 0.5)))
	r.mood = (low < 0.25 and -1) or 0
	local cost
	if Call(CanMerchantRepair) then
		local c = Num((Call(GetRepairAllCost)))
		if c and c > 0 and _G.GetMoneyString then
			cost = Call(GetMoneyString, c, true)
		end
	end
	Lines(r, MelloUI.Lang.F("Lowest: %d%%", floor(low * 100 + 0.5)),
		cost and MelloUI.Lang.F("Repair all: %s", cost) or nil)
	return r
end

--------------------------------------------------------------------------------
-- Primary Attributes
--------------------------------------------------------------------------------

local STAT_KEYS = { "STRENGTH", "AGILITY", "STAMINA", "INTELLECT", "SPIRIT" }
local STAT_INDEX = { 1, 2, 3, 4, 5 }
local lastLine = {}   -- each attribute's line from its last read that was not secret (in a fight they may be)

local function Attribute(i)
	local token = STAT_KEYS[i]
	local r = Row(token)
	r.label = G("SPELL_STAT" .. STAT_INDEX[i] .. "_NAME", token:sub(1, 1) .. token:sub(2):lower())
	local base, stat, pos, neg = Call(UnitStat, "player", STAT_INDEX[i])
	SetValue(r, stat, "%d")
	Blind(r, pos, neg)   -- (its colour then the one from before)
	r.mood = Mood(pos, neg)
	if not AnySecret(base, stat, pos, neg) then
		local parts = format("%d", stat)
		if pos > 0 or neg < 0 then
			parts = parts .. format(" (%d", base)
			if pos > 0 then
				parts = parts .. format(" |cff20ff20+%d|r", pos)
			end
			if neg < 0 then
				parts = parts .. format(" |cffff2020%d|r", neg)
			end
			parts = parts .. ")"
		end
		lastLine[token] = GameLine(_G.PaperDollFrame_SetStatTooltip2, r.label, STAT_INDEX[i], stat, "player")
			or lastLine[token]
		Lines(r, parts, lastLine[token])
	else
		Lines(r, lastLine[token])
	end
	return r
end

--------------------------------------------------------------------------------
-- Weapons
--------------------------------------------------------------------------------

local function Damage(r, lo, hi, pos, neg, speed)
	if Blind(r, lo, hi) then
		return
	end
	if AnySecret(lo, hi) then
		SetValue(r, lo, "%d")
		return
	end
	local a, b = max(floor(lo), 1), max(ceil(hi), 1)
	SetValue(r, 0, nil, format("%d - %d", a, b))
	Blind(r, pos, neg, speed)
	r.mood = Mood(pos, neg)
	if Num(speed) and speed > 0 then
		Lines(r, format("%s %.2f", G("ATTACK_SPEED_COLON", "Attack Speed:"), speed),
			format("%s %d - %d", G("DAMAGE_COLON", "Damage:"), a, b),
			format("%s %.1f", G("DAMAGE_PER_SECOND", "Damage per second") .. ":", (a + b) / 2 / speed))
	end
end

local function MainHand()
	local r = Row("mainhand")
	r.label = G("INVTYPE_WEAPONMAINHAND", "Main Hand")
	local lo, hi, _, _, pos, neg = Call(UnitDamage, "player")
	local speed = Call(UnitAttackSpeed, "player")
	Damage(r, lo, hi, pos, neg, speed)
	return r
end

local function OffHand()
	local r = Row("offhand")
	r.label = G("INVTYPE_WEAPONOFFHAND", "Off Hand")
	if not Call(IsDualWielding) then
		r.hide = true
		return r
	end
	local _, _, lo, hi, pos, neg = Call(UnitDamage, "player")
	local _, speed = Call(UnitAttackSpeed, "player")
	Damage(r, lo, hi, pos, neg, speed)
	return r
end

local function Ranged()
	local r = Row("ranged")
	r.label = G("INVTYPE_RANGED", "Ranged")
	if Call(IsRangedWeapon) == false then
		r.hide = true
		return r
	end
	local speed, lo, hi, pos, neg = Call(UnitRangedDamage, "player")
	if Num(hi) and hi == 0 then
		r.hide = true
		return r
	end
	Damage(r, lo, hi, pos, neg, speed)
	return r
end

local function AttackPower(key, label, fn, ranged)
	local r = Row(key)
	r.label = label
	local base, pos, neg = Call(fn, "player")
	if Blind(r, base, pos, neg) then
		return r
	end
	if AnySecret(base, pos, neg) then
		SetValue(r, base, "%d")
		return r
	end
	local v = max(base + pos + neg, 0)
	SetValue(r, v, "%d", Big(v))
	r.mood = Mood(pos, neg)
	HideAtZero(r, v)
	local tip = ranged and "RANGED_ATTACK_POWER_TOOLTIP" or ClassFile() .. "_MELEE_ATTACK_POWER_TOOLTIP"
	if not _G[tip] then
		tip = "MELEE_ATTACK_POWER_TOOLTIP"
	end
	Lines(r, GF(tip, format("%.1f", v / (Num(_G.ATTACK_POWER_MAGIC_NUMBER) or 14))))
	return r
end

--------------------------------------------------------------------------------
-- Modifiers
--------------------------------------------------------------------------------

local CR_HIT_MELEE, CR_HIT_RANGED, CR_HIT_SPELL = _G.CR_HIT_MELEE or 6, _G.CR_HIT_RANGED or 7, _G.CR_HIT_SPELL or 8

local function Hit()
	local r = Row("hit")
	r.label = G("STAT_HIT_CHANCE", "Hit")
	local mr, mm = Call(GetCombatRatingBonus, CR_HIT_MELEE), Call(GetHitModifier)
	local rr, rm = Call(GetCombatRatingBonus, CR_HIT_RANGED), Call(GetRangedHitModifier)
	local sr, sm = Call(GetCombatRatingBonus, CR_HIT_SPELL), Call(GetSpellHitModifier)
	-- (read secret, the sum is not worked out from the plain ones: a secret was 0 here, and the row went away)
	if Blind(r, mr, mm, rr, rm, sr, sm) then
		return r
	end
	local m = (Num(mr) or 0) + (Num(mm) or 0)
	local rg = (Num(rr) or 0) + (Num(rm) or 0)
	local s = (Num(sr) or 0) + (Num(sm) or 0)
	local v = max(m, rg, s)
	SetValue(r, v, nil, format("%.2f%%", v))
	HideAtZero(r, v)
	local level = Level() or 0
	Lines(r, m > 0 and GF("CR_HIT_MELEE_TOOLTIP", m), RangedClass() and rg > 0 and GF("CR_HIT_RANGED_TOOLTIP", rg),
		s > 0 and GF("CR_HIT_SPELL_TOOLTIP", s),
		GF("CR_" .. ClassFile() .. "_HIT_CAP_TOOLTIP", level) or GF("CR_DEFAULT_HIT_CAP_TOOLTIP", level))
	return r
end

local function Crit()
	local r = Row("crit")
	r.label = G("STAT_CRITICAL_STRIKE", "Critical Strike")
	local s, rg, m = Call(GetSpellCritChance), Call(GetRangedCritChance), Call(GetCritChance)
	if Blind(r, s, rg, m) then
		return r
	end
	if AnySecret(s, rg, m) then
		SetValue(r, m, "%.2f%%")
		return r
	end
	local v = max(s, rg, m)
	SetValue(r, v, nil, format("%.2f%%", v))
	HideAtZero(r, v)
	Lines(r, GF("STAT_CRIT_MELEE", m), RangedClass() and GF("STAT_CRIT_RANGED", rg), GF("STAT_CRIT_SPELL", s), " ",
		GF("STAT_" .. ClassFile() .. "_CRIT_BONUS") or GF("STAT_CRIT_BONUS"))
	return r
end

local function Haste()
	local r = Row("haste")
	r.label = G("STAT_HASTE", "Haste")
	local m = Call(GetMeleeHaste)
	local rb, ammo = Call(GetRangedHaste)
	local s = Call(UnitSpellHaste, "player")
	if Blind(r, m, rb, ammo, s) then
		return r
	end
	if AnySecret(m, s) then
		SetValue(r, m, "%.2f%%")
		return r
	end
	local rg = (Num(rb) or 0) + (Num(ammo) or 0)
	local v = max(m, rg, s)
	SetValue(r, v, nil, format("%.2f%%", v))
	HideAtZero(r, v)
	Lines(r, m > 0 and GF("CR_HASTE_MELEE_TOOLTIP", m), RangedClass() and rg > 0 and GF("CR_HASTE_RANGED_TOOLTIP", rg),
		s > 0 and GF("CR_HASTE_SPELL_TOOLTIP", s))
	return r
end

-- (the user's fix, 2026-12-04: the tooltip by melee / ranged; "mh / oh" while dual wielding, as the game)
local function Expertise()
	local r = Row("expertise")
	r.label = G("STAT_EXPERTISE", "Expertise")
	local e, oh, rg = Call(GetExpertise)
	if Blind(r, e, oh, rg) then
		return r
	end
	if AnySecret(e) then
		SetValue(r, e, "%.1f%%")
		return r
	end
	local _, ohSpeed = Call(UnitAttackSpeed, "player")
	local text = format("%.1f%%", e)
	if Num(ohSpeed) and Num(oh) then
		text = text .. " / " .. format("%.1f%%", oh)
	end
	SetValue(r, e, nil, text)
	HideAtZero(r, max(e, Num(oh) or 0, Num(rg) or 0))
	Lines(r, format("%s %.1f%%", G("MELEE", "Melee") .. ":", e), Num(rg) and format("%s %.1f%%", G("RANGED", "Ranged") .. ":", rg) or nil,
		" ", GF("CR_EXPERTISE_TOOLTIP", text))
	return r
end

local function ArmorPen()
	local r = Row("armorpen")
	r.label = G("STAT_ARMOR_PENETRATION", "Armor Penetration")
	local v = Call(GetArmorPenetration)
	SetValue(r, v, "%d")
	HideAtZero(r, v)
	Lines(r, Num(v) and GF("ARMOR_PENETRATION_TOOLTIP", v))
	return r
end

local function SpellPower()
	local r = Row("spellpower")
	r.label = G("STAT_SPELLPOWER", "Spell Power")
	local low, high
	for school = 2, _G.MAX_SPELL_SCHOOLS or 7 do
		local v = Call(GetSpellBonusDamage, school)
		if Blind(r, v) then
			return r
		end
		if not Num(v) then
			SetValue(r, v, "%d")
			return r
		end
		low = low and min(low, v) or v
		high = high and max(high, v) or v
	end
	SetValue(r, low, "%d", low and Big(low))
	HideAtZero(r, low)
	Lines(r, high and GF("STAT_SPELLPOWER_TOOLTIP", high))
	return r
end

local function Healing()
	local r = Row("healing")
	r.label = G("STAT_SPELLHEALING", "Healing")
	local v = Call(GetSpellBonusHealing)
	SetValue(r, v, "%d", Num(v) and Big(v))
	HideAtZero(r, v)
	Lines(r, Num(v) and GF("STAT_SPELLHEALING_TOOLTIP", v))
	return r
end

local function SpellPen()
	local r = Row("spellpen")
	r.label = G("STAT_SPELLPENETRATION", "Spell Penetration")
	local v = Call(GetSpellPenetration)
	SetValue(r, v, "%d")
	HideAtZero(r, v)
	local level = Level()
	if Num(v) and level and level > 0 then
		local each = v * 0.75 / (level * 5)
		Lines(r, GF("SPELL_PENETRATION_TOOLTIP", v, each, each / 2))
	end
	return r
end

--------------------------------------------------------------------------------
-- Defense
--------------------------------------------------------------------------------

local function Defense()
	local r = Row("defense")
	r.label = G("DEFENSE", "Defense")
	local base, mod = Call(UnitDefenseSkill, "player")
	local level = Num(Call(UnitLevel, "player"))
	if Blind(r, base, mod) then
		return r
	end
	if AnySecret(base, mod) or not level then
		SetValue(r, base, "%d")
		return r
	end
	local most = level * (_G.SKILL_RANKS_PER_SKILL_LEVEL or 5)
	SetValue(r, 0, nil, format("%d / %d", max(0, base + mod), most))
	r.mood = Mood(mod, mod)
	local past = max(max(0, base + mod) - most, 0) * 0.04
	Lines(r, GF("DEFAULT_STATDEFENSE_TOOLTIP", past, past))
	return r
end

local function Chance(key, label, fn, tip)
	local r = Row(key)
	r.label = label
	local v = Call(fn)
	SetValue(r, v, "%.2f%%")
	HideAtZero(r, v)
	if tip and Num(v) then
		Lines(r, GF(tip, v))
	end
	return r
end

local function Block()
	local r = Chance("block", G("STAT_BLOCK", "Block"), GetBlockChance)
	local shield = C_PaperDollInfo and C_PaperDollInfo.OffhandHasShield
	if shield and not Call(shield) then
		r.hide = true
	end
	local value = Num(Call(GetShieldBlock))
	local chance = Num(Call(GetBlockChance))
	if value then
		Lines(r, chance and GF("STAT_BLOCK_VALUE_FLAT_TOOLTIP", chance, value) or MelloUI.Lang.F("Block value: %d", value))
	end
	return r
end

local function Armor()
	local r = Row("armor")
	r.label = G("STAT_ARMOR", "Armor")
	local _, effective, _, bonus = Call(UnitArmor, "player")
	SetValue(r, effective, "%d", Num(effective) and Big(effective))
	Blind(r, bonus)
	r.mood = Mood(bonus, bonus)
	local P = C_PaperDollInfo
	if Num(effective) and P then
		local cut = Num(Call(P.GetArmorEffectiveness, effective, Num(Call(UnitEffectiveLevel, "player")) or Level() or 1))
		local onTarget = Num(Call(P.GetArmorEffectivenessAgainstTarget, effective))
		Lines(r, cut and GF("STAT_ARMOR_TOOLTIP", cut * 100), onTarget and " ",
			onTarget and GF("STAT_ARMOR_TARGET_TOOLTIP", onTarget * 100), " ", GF("ARMOR_MAX_EFFECTIVENESS_TOOLTIP"))
	end
	return r
end

--------------------------------------------------------------------------------
-- Resistances (the game's order and its icons, CharacterFrame.lua RESISTANCE_STAT_ENTRIES)
--------------------------------------------------------------------------------

local SCHOOLS = {
	{ "arcane", "DAMAGE_SCHOOL7", "Arcane", 6, "UI-Character-Info-Resistance-Arcane" },
	{ "fire", "DAMAGE_SCHOOL3", "Fire", 2, "UI-Character-Info-Resistance-Fire" },
	{ "frost", "DAMAGE_SCHOOL5", "Frost", 4, "UI-Character-Info-Resistance-Frost" },
	{ "nature", "DAMAGE_SCHOOL4", "Nature", 3, "UI-Character-Info-Resistance-Nature" },
	{ "shadow", "DAMAGE_SCHOOL6", "Shadow", 5, "UI-Character-Info-Resistance-Shadow" },
}

local function Resistance(s)
	local r = Row("res_" .. s[1])
	r.label = G(s[2], s[3])
	r.icon = s[5]
	local _, _, effective, bonus = Call(UnitResistance, "player", s[4])
	SetValue(r, effective, "%d", Num(effective) and Big(effective))
	Blind(r, bonus)
	r.mood = Mood(bonus, bonus)
	if Num(effective) then
		Lines(r, GameLine(_G.PaperDollFrame_SetResistanceTooltips, r.label, effective, "player", s[4]))
	end
	return r
end

--------------------------------------------------------------------------------
-- the groups, in the book's order (left column: General, Primary Attributes, Weapons; right: Modifiers or
-- Resistances in the tall box, whichever has more rows, then the other, then Defense)
--------------------------------------------------------------------------------

local groups = {
	{ key = "general", title = "STAT_CATEGORY_GENERAL", fallback = "General", rows = {} },
	{ key = "attributes", title = "STAT_CATEGORY_PRIMARY_ATTRIBUTES", fallback = "Primary Attributes", rows = {} },
	{ key = "weapons", title = "STAT_CATEGORY_WEAPONS", fallback = "Weapons", rows = {} },
	{ key = "modifiers", title = "STAT_CATEGORY_MODIFIERS", fallback = "Modifiers", rows = {} },
	{ key = "resistances", title = "STAT_CATEGORY_RESISTANCE", fallback = "Resistances", rows = {} },
	{ key = "defense", title = "STAT_CATEGORY_DEFENSE", fallback = "Defense", rows = {} },
}

-- what each row last showed from plain reads (its text, colour, tooltip, whether it was left out; the header's
-- rule): a row read blind takes it, its live number kept only where it is the same number written the same way. A
-- row with no plain reads yet (the page first opened in a fight) shows what its reads give.
local seen = {}
local function Settle(r)
	local s = seen[r.key]
	if not r.blind then
		if not s then
			s = { lines = {} }
			seen[r.key] = s
		end
		s.text, s.mood, s.hide = r.text, r.mood, r.hide
		local ok, again = false, nil
		if r.pfmt and r.pval ~= nil then
			ok, again = pcall(format, r.pfmt, r.pval)
		end
		s.same = (ok and again == r.text) or false
		wipe(s.lines)
		if r.lines then
			for i, line in ipairs(r.lines) do
				s.lines[i] = line
			end
		end
		return
	end
	if not s then
		return
	end
	r.hide, r.mood = s.hide, s.mood
	if not (r.lines and r.lines[1]) then
		r.lines = s.lines   -- (a row with lines of its own in the fight keeps them: an attribute's game line)
	end
	if r.secret ~= nil and s.same then
		return   -- (the live number, written as before)
	end
	if r.secret == nil and r.text ~= nil then
		return   -- (a plain value read whole; only its colour was secret)
	end
	r.secret, r.fmt, r.text = nil, nil, s.text
end
Stats.Settle = Settle   -- (the tests)

local function Fill(g, ...)
	wipe(g.rows)
	for i = 1, select("#", ...) do
		local r = select(i, ...)
		Settle(r)
		if not r.hide then
			g.rows[#g.rows + 1] = r
		end
	end
end

function Stats.Groups()
	for _, g in ipairs(groups) do
		g.name = G(g.title, g.fallback)
	end
	Fill(groups[1], Health(), Power(), MoveSpeed(), ItemLevel(), Durability())
	Fill(groups[2], Attribute(1), Attribute(2), Attribute(3), Attribute(4), Attribute(5))
	Fill(groups[3], MainHand(), OffHand(), Ranged(),
		AttackPower("ap", G("STAT_ATTACK_POWER", "Attack Power"), UnitAttackPower),
		AttackPower("rap", G("STAT_RANGED_ATTACK_POWER", "Ranged Attack Power"), UnitRangedAttackPower, true))
	Fill(groups[4], Hit(), Crit(), Haste(), Expertise(), ArmorPen(), SpellPower(), Healing(), SpellPen())
	Fill(groups[5], Resistance(SCHOOLS[1]), Resistance(SCHOOLS[2]), Resistance(SCHOOLS[3]), Resistance(SCHOOLS[4]),
		Resistance(SCHOOLS[5]))
	Fill(groups[6], Defense(), Chance("dodge", G("STAT_DODGE", "Dodge"), GetDodgeChance, "CR_DODGE_BASE_STAT_TOOLTIP"),
		Block(), Chance("parry", G("STAT_PARRY", "Parry"), GetParryChance, "CR_PARRY_BASE_STAT_TOOLTIP"), Armor())
	return groups
end

-- which of Modifiers and Resistances takes the right column's tall box (the user, 2026-12-04: a warrior's three
-- Modifiers do not get the tall box while the five Resistances squeeze into the small one): the one with more rows;
-- a caster's Modifiers (up to eight) take it, and the Resistances then sit in the small box in two columns.
-- Returns the tall box's group, the small box's group and the small box's columns.
function Stats.Arrange(modifiers, resistances)
	if #modifiers.rows < #resistances.rows then
		return resistances, modifiers, 1
	end
	return modifiers, resistances, (#resistances.rows > 4) and 2 or 1
end

-- the stat events the page hears while it shows (PaperDollFrame.lua's own list), batched into one refresh
Stats.EVENTS = {
	"UNIT_STATS", "UNIT_ATTACK", "UNIT_DAMAGE", "UNIT_ATTACK_SPEED", "UNIT_ATTACK_POWER", "UNIT_RANGEDDAMAGE",
	"UNIT_RANGED_ATTACK_POWER", "UNIT_SPELL_HASTE", "UNIT_RESISTANCES", "UNIT_MAXHEALTH", "UNIT_MAXPOWER", "UNIT_AURA",
	"UNIT_DEFENSE", "COMBAT_RATING_UPDATE", "SPELL_POWER_CHANGED", "SPEED_UPDATE", "PLAYER_EQUIPMENT_CHANGED",
	"SKILL_LINES_CHANGED", "PLAYER_DAMAGE_DONE_MODS", "UPDATE_INVENTORY_DURABILITY", "MERCHANT_SHOW",
	"MERCHANT_CLOSED", "PLAYER_AVG_ITEM_LEVEL_UPDATE",
	"PLAYER_REGEN_ENABLED",   -- (the fight's end: the rows read plain again)
}
