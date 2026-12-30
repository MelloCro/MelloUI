--------------------------------------------------------------------------------
-- MelloUI - Personal Display (0.21.0; docs/plans/personal-display.md)
--
-- Legion's resource display under your character, revived (the user, 2026-10-12: "back in Legion, WoW added Personal
-- Resource Display under your character ... revive that feature and also expand on it, to have a cast bar and also a
-- shield bar"; their picks on personal_display_sketch: look A -- the unit frames' gem-capped bracket --, the shield
-- column on the right side of the character, the cast bar only while casting, the animations judged in game first).
-- This client makes no player nameplate (probed in game: C_NamePlate.GetNamePlateForUnit("player") nil, forbidden
-- ones too) and nothing projects the character onto the screen: the display stands where Edit Layout puts it (under
-- the character by default) and hops while you jump (IsFalling, plain).
--   the bars    health and power in the kit's bracket (Kit:Bar; without MelloUI_Oldschool's painted engine a flat fill
--               on a dark track with a thin border, PlainStrip), their percent the game's own curve
--               (UnitHealthPercent / UnitPowerPercent with CurveConstants.ScaleTo100: the secret values handed to the
--               font strings, which take them); the cast bar under them while you cast or channel (Anim:Timer: the
--               engine counts it)
--   the shield  an upright column of its own beside the character (Kit:VBar): the total absorb (UnitGetTotalAbsorbs,
--               secret on this client: handed to the bars) against the amount it went up with, the engine's smooth
--               fill rising and draining, a pale bar of the part lost; in it a band for each shield in its school's
--               colour, its icon on the right, the total under it; its light (MelloUI.FrameFX's "shield" look)
--               at its events only: applied, a hit, low (only while the amount reads plain), broken, then faded out
--               (no repeating pulse: the user, 2026-10-12, "this animation keeps flashing the whole time every few
--               seconds" -- a shield whose end this client keeps secret pulsed on unseen)
-- A plain amount tells it all; a secret one is read from the events around it (an aura added with it: applied, one
-- taken with it: broken, else a hit) -- no feature hung on a secret. /mello personal secrets: what this client hands
-- over plain; /mello shield (/mello personal shield): the column, your shields and their last events, to send. Preview (Core/Preview.lua, part "personal"; /mello personal test): a made-up shield and casts on the
-- solo scene's beats. The game's own Personal Resource Display is held off while this is on (its CVar, given back).
-- Motion (0.25.0, the section after the hop): the bars answer the fight -- the part a hit or a cost took held lit and
-- drained, a heal or a gain lit ahead of the bar, a heavy blow's red rim, the dodge's word, low health ember, a stun
-- run down under the bars, the bars settled out of a fight.
-- Nothing at login but the frames it shows (built in the frame after it is switched on); its events only while it is
-- on.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_PersonalDisplay (Personal Display)")
local hooksecurefunc = Perf.hooksecurefunc
local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number
local W = MelloUI.Widgets
local Anim = MelloUI.Anim
local FX = MelloUI.FrameFX
local pairs, ipairs, type, pcall = pairs, ipairs, type, pcall

local OWNER = "PersonalDisplay"
local GAME_CVAR = "nameplateShowSelf"   -- the game's own display (Blizzard_PersonalResourceDisplay's switch)
local PREVIEW_PART = "personal"

-- sizes in UI units (the sketch's, at the game's scale) and the timings
local T = {
	power = 0.7, cast = 0.9,             -- the power and cast fills' heights, shares of the health fill's (Height)
	-- (2.1.61, Druid Forms; the user's pick A of druid_bars_sketch) the other forms' row: as high as the power fill,
	-- split in two with this gap between its halves, their numbers this size
	split = 2, formText = 9,
	gap = 1,                             -- between two brackets' painted edges
	colW = 7, colH = 70,                 -- the shield column's fill
	text = 11,                           -- the percents' and the spell's size
	textGap = 3,                         -- the percents past the widest cap
	sampleHealth = 4200, samplePower = 3100,   -- (2.1.70) the preview's made-up full amounts (Number On The Bars)
	hop = 12, hopTime = 0.62,            -- the hop when you jump: how high, how long
	jumpCheck = 0.06,                    -- the jump key pressed: airborne this soon after, a jump
	zoomMin = 0.35, zoomMax = 2.5,       -- the zoom's scaling of the display's offset, at most
	zoomNear = 0.5,                      -- (yards) a camera nearer than this counts as this near
	zoomSettle = 0.3, zoomLonger = 4,    -- the zoom followed until it held still this long (s), this long at most
	worldSettle = 2, worldLonger = 12,   -- the same after a loading screen, where the camera comes in late
	castFade = 0.2,                      -- the cast bar in and out
	columnFade = 0.25,                   -- the column in
	breakHold = 0.5, breakFade = 0.7,    -- the broken column held, then faded out
	lossDelay = 0.3,                     -- the part lost held pale this long, then drained
	low = 0.3,                           -- (a plain amount) under this share of the amount it went up with: low
	recent = 0.25,                       -- (a secret amount) an aura added or taken this close: applied / broken
	spill = { 6, 5 },                    -- how far the shield's light may reach past the column's fill (its units)
	-- (Heal Light From Your Character) the character's middle: this share of the way from the screen's middle (the
	-- camera's target, about the chest) down to the bars' top (under the feet); the light's size there, scaled with
	-- the zoom as the character is, within its bounds
	stomach = 0.38, charge = 20, chargeMin = 12, chargeMax = 34,
	-- (the swing badge, 1.2.0: MelloUI.SwingBadge's, Core/SwingBadge.lua) its size under the display (its units) and
	-- the gap to the health bar's end there
	badgeHere = 22, badgeGap = 4,
	-- (the shields in parts, the user's pick B of prd_multishield) at most this many bands (more: the first ones), their
	-- icons' size beside the column and the gap between them; your cast of a shield this close (either side) to a new
	-- buff of yours read secret that came with the total's change: that buff its shield (2.1.0, fr-19: 0.5 and only
	-- before it -- the user's sixth report, the three events of one cast up to a second apart in any order); after a
	-- fight, a shield taken in it read again this long after
	partMax = 6, partIcon = 11, partGap = 2, castLink = 1.2, reread = 1,
	-- (Big Cooldowns) the icons above the health bar: their size as made (Big Cooldown Size scales them from it), the
	-- gap between them, how far over the bar's painted top, at most this many; one lasting "until used" with no aura of
	-- it seen, ended after this long
	cdIcon = 16, cdGap = 3, cdLift = 2, cdMax = 4, cdUntilUsed = 30,
	-- (2.1.20, the crest) a square icon's gilded rim past its edges, its picture's crop (the game's icons' own border
	-- off), the gap between the swing badge and the cooldowns beside it
	cdRim = 1.5, cdCrop = 0.08, crestGap = 3,
	-- (1.2.0, animations round 3) the icons' motion: the pop-in, the row's glide, the end's flash and shrink, and how
	-- long before its end an icon turns ember
	cdPop = 0.32, cdGlide = 0.25, cdEnd = 0.3, cdEmber = 1.5,
	cdLink = 1.5,   -- an aura of a cooldown's kind this soon after its cast: its own (its early end ends it)
	-- (2.1.24, Tracked Spells) their row under the bars: its icons this share of the Big Cooldowns' size, at most this
	-- many, how far under the cast bar's place; a cast of one reached you when an aura update of yours with something
	-- added (read or not) comes this soon after it
	trackShare = 0.8, trackMax = 6, trackDrop = 3, trackLink = 0.4,
	-- (Motion, the user's "aproved" to the Personal Display Motion page) the part lost held this long, then drained;
	-- the ghost's strength; the lead's lift toward white; a heavy blow's rim and its dip (how deep, how long); the low
	-- health share, its colour's edge, its beat; a big gain's share of the bar (its spark), the spark's size (its width,
	-- its height a share of the power fill's) and fade; the rim's soft glow past the bracket's painted edge (at its ends,
	-- over and under; its solid core tucked this far inside the art); the word's place, way and time; the loss of
	-- control's line, its rim's strength, its fades, its grace past its time; the settle: the bars' rest out of a fight
	-- (dimmed, a little lower), the wait before they settle, the times in and out
	ghostDelay = 0.24, ghostAlpha = 0.85, pale = 0.6,
	heavyRim = 0.38, dipDepth = 3, dip = 0.2,
	lowHealth = 0.35, lowEdge = 0.001, beat = 0.6,
	sparkShare = 0.08, sparkW = 8, sparkH = 2.4, spark = 0.42,
	-- (2.1.60, Five-Second Rule) the rule's span after mana spent, the light's width and how far it stands past the
	-- fill over and under, the veil it leaves behind it, the fade once the span is over
	five = 5, fiveW = 12, fiveOver = 5, fiveCore = 4, fiveVeil = 0.35, fiveFade = 0.6,
	fiveFlash = 0.55,   -- (the regeneration back: the whole bar lit this strong, then faded -- the player: "that I see when my mana regen starts again")
	rimFeather = 12, rimFeatherY = 9, rimTuck = 3,
	wordX = 4, wordY = 2, wordDX = 22, wordDY = 8, word = 0.85,
	lineH = 3, locRim = 0.8, locFade = 0.15, locGrace = 0.2,
	restDrop = 5, settleDelay = 0.3, settleIn = 0.34, settleOut = 0.7,
	-- (1.2.0, Gilded: the user's pick A of prd_looks) the gold rim's rail past every fill; health to power, fill to fill,
	-- and the trim's hairline between them; the cast's spell icon, a share of the cast fill's depth; the soft shade
	-- under the rims (its strength, its feather)
	rim = 2.7, joint = 3, hair = 1, hairAlpha = 0.55, castIcon = 1.7, shade = 0.5, shadeFeather = 4,
	-- (1.2.0, the ten motions: the user's "All of them" to prd_motion2, seen in look A) the cast bar opening from its
	-- middle (from this wide), the light on its head (its glow, its core); a cast landed: the flash, the light off its
	-- end (how far, how long), the fold (when, how long, to this deep); cut: the jolt (how long, how far), the drop
	-- (when, how long, how far); pushed back: the old fill held, then faded, the red at the head
	unfold = 0.2, unfoldFrom = 12, head = 12, headCore = 5,
	flash = 0.35, landRun = 30, landStreak = 26, landTip = 10, land = 0.4, foldAt = 0.22, fold = 0.2, foldTo = 2,
	jolt = 0.3, joltX = 3, dropAt = 0.45, drop = 0.35, dropY = 6,
	pushHold = 0.24, pushFade = 0.46, castLate = 0.4,
	-- a heal's rush over the part it gave (how long, the light's width) and the light at its end; a heal heard this
	-- recently (UNIT_COMBAT) makes the next health change one; the glint along the bar back at full (its share of
	-- the bar, the glint's width, how long)
	rush = 0.38, rushW = 18, rushEnd = 0.35, rushGlow = 16, healRecent = 0.4,
	full = 0.995, glintW = 14, glint = 0.55,
	-- a heavy blow's shards: how long they fall, how far down at the end, how far apart sideways
	shards = 0.75, shardFall = 40, shardSpread = 9,
	-- a big spend (a plain share of the bar at least): the block dropped, how far, how long
	spendShare = 0.15, spendDrop = 6, spendTime = 0.45,
	-- into a fight: the gold line (grown, held, faded), the bars opening from their middle; out of it the slim rest
	-- (the fills' depths) and its percents out
	openLine = 0.2, openHold = 0.25, openFade = 0.3, open = 0.25, openFrom = 0.02, restHealth = 3, restPower = 2,
	-- death: the fills drained, greyed, folded (to this deep); back: unfolded, filled with the sweep
	deathDrain = 0.4, deathGrey = 0.5, deathFold = 0.35, deathAt = 0.8, deathTo = 1.5, back = 0.3, backFill = 0.6,
	-- (the shield crack) its shards: how many, how long, how far out
	crackN = 6, crack = 0.7, crackOut = 22,
}
local TEXT = {
	-- (2.1.20, the Animations page's Play)
	momentNone = "Personal Display: it is off or hidden, so there is nothing to play on.",
	momentHeal = "Heal Effects are off.",
	bars = "Personal Display",
	column = "Shield Column",
	secrets = "Personal Display: what this client hands over",
	shieldLog = "Personal Display: the shield column",
	plain = "plain",
	secret = "secret",
	none = "nothing",
	failed = "refused (%s)",
	-- (Motion) the words where the game's own strings are missing
	stunned = "Stunned",
	interrupted = "Interrupted", castFailed = "Failed",   -- (1.2.0, Cast Motion: a cut cast's word)
	words = { DODGE = "Dodge", PARRY = "Parry", BLOCK = "Block", MISS = "Miss" },
	-- (2.1.24, Tracked Spells' rows on the page)
	trackBuff = "Buff, %g s",
	trackDebuff = "Debuff, %g s",
	trackNone = "Your class has no short spells to track here.",
	-- (2.1.26, Track By Name's rows)
	trackNameLabel = "Add by name",
	trackNameTip = "a buff or debuff on you",
	trackNameHint = "Spell name or ID",
	trackNameAdd = "+ Add",
	trackNameRemove = "Remove",
	trackNamed = "by its name",
}
-- Preview's made-up shield (plain amounts) and casts, on the solo scene's beats (Core/Preview.lua: pull, hit 1..12,
-- kill): the shield up at the pull, drained hit by hit to low, broken at the sixth; a heal cast; a second shield
local SAMPLE = {
	shield = 600,
	-- (the shields in parts) the pull's three -- Power Word: Shield, Ice Barrier, a Greater Fire Protection Potion --
	-- and the second rise's one (Ice Barrier): [spell, amount], spent from the bottom up
	parts = { { 17, 250 }, { 11426, 200 }, { 17543, 150 } }, againParts = { { 11426, 420 } },
	-- (Big Cooldowns) Shield Wall at the pull, Recklessness at the fourth hit, Shield Block at the seventh
	cooldowns = { pull = 871, [4] = 1719, [7] = 2565 },
	-- (Motion) the power at the start, gained each hit, spent at these hits; a critical blow at the fifth (it takes
	-- this much), a dodge, a parry and a block, a stun at the tenth for 1.7 s (the user's clip, 2026-10-18; no cast
	-- of the preview's running then)
	power = 30, gain = 9, spend = { [4] = 30, [8] = 25, [11] = 30 },
	crit = 5, critHurt = 30, avoid = { [3] = "DODGE", [9] = "PARRY", [12] = "BLOCK" }, stun = { 10, 1.7 },
	hits = { [1] = 470, [2] = 340, [3] = 230, [4] = 150, [5] = 70, [6] = 0, [10] = 260 },
	again = 9, againAmount = 420,
	health = 100, hurt = 4,              -- the health falling this many % a hit
	casts = { pull = { "Power Word: Shield", 1.2, 17 }, [7] = { "Flash Heal", 1.5, 2061 } },   -- (name, seconds, spell)
	swing = 0.9,                         -- the main hand's swing (the scene's hit spacing), the off hand's twice it
	-- (the swing badge) your blows' outcomes as the game would report them: a critical one, a parry
	outcomes = { [4] = { "WOUND", "CRITICAL" }, [9] = { "PARRY" } },
}

local EASE = (Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut) or 1
-- the game's 0..100 curve for a percent (Blizzard_SharedXMLBase's CurveConstants), looked up when asked
local function Curve()
	local c = rawget(_G, "CurveConstants")
	return type(c) == "table" and c.ScaleTo100 or nil
end

local M   -- (the module, registered below)

-- state: the frames (Build), the shield's story, the cast, the events' frame
local S = {
	ui = nil,
	shieldOn = false, low = false, max = nil, value = nil,
	absorbAt = 0, lastKind = nil, lastAmount = nil,
	-- (the shields in parts, known by their aura instances: Parts) your shields' instances in the order they went up;
	-- by instance: its school (0..6, -1 not known yet), its icon (plain or secret), its share (a plain amount); your
	-- buffs read plain and not shields; your buffs at the last look at the client's list (and the look's own, swapped);
	-- new ones not told yet (when they came); your last cast of a shield; when a shield was last learned, a buff last gone
	shieldIDs = {}, school = {}, icon = {}, weight = {}, notShield = {}, seen = {}, seenNow = {}, fresh = {},
	castSpell = nil, castAt = 0, learnedAt = 0, goneAt = 0,
	-- (2.1.0, fr-19: a shield of yours put up in a fight, its three events in any order) by instance: when a buff not
	-- told came (a cast may still tell it), whether a shield's school was told by what came around it (read again when
	-- its aura reads), its spell; the client's list as read now; no instance told at all (S.listless: a cast's own band,
	-- made-up instances below S.pseudo), when such an update took a buff; when a shield of yours last went, the column
	-- last broke; how the auras were read last (/mello shield) and the events' log
	born = {}, guess = {}, spell = {}, listNow = {}, listless = false, pseudo = 0, removedAt = 0, shieldGoneAt = 0,
	brokeAt = 0, lastRead = nil,
	log = { at = {}, kind = {}, arg = {}, known = {}, unknown = {}, n = 0, pos = 0, size = 40 },
	partsOn = false, previewParts = nil,   -- the column in bands (each shield its own); the preview's made-up ones
	-- (Big Cooldowns) the ones up, in the order shown, their icons
	cds = {}, cdOrder = {}, cdIcons = {}, cdSpare = {},   -- (cdIcons every icon made, cdSpare the free ones)
	-- (2.1.24, Tracked Spells: their entries are in cds too, row "track") their row in order; a cast of one waiting
	-- for an aura of yours
	trackOrder = {}, trackWait = { at = 0, spell = nil },
	casting = false, hopping = false, hooked = false, preview = false, previewHealth = nil,
	watching = false,
	reads = { shield = nil, cast = nil, path = {} },   -- what was read plain or secret (/mello personal secrets)
	texts = setmetatable({}, { __mode = "k" }),   -- [fs] = its size: the texts in Text Font's face (StyleText)
}
local Shield = {}
local Motion = {}   -- (0.25.0: the bars answering the fight; its section after the hop)
local Gilded = {}   -- (1.2.0: the modern look's gold rims; its section after the bars' look)
local CastFX = {}   -- (1.2.0, Cast Motion: the cast bar's moments; in the cast bar's section)
local Click = {}    -- (2.1.21, click-casting on the display; its section after the placing)
local Druid = {}    -- (2.1.60, Druid Forms: the other forms' powers; its section after the power bar)
local Block = {}    -- (2.1.61: health, power and a druid's form row in ONE border; its section before Gilded)
Druid.outlined = setmetatable({}, { __mode = "k" })   -- (2.1.61: its numbers, on the fills: outlined -- StyleText)
-- (2.1.65; Wolvegrimm, Discord 2026-11-21: "actual numbers on the health and main power bar just like the new Druid
-- bars have" -- the user: the percents, ON the bars) Percent Position: the health and power percents beside the bars
-- (as ever) or centred on their fills in the form row's numbers' size and outline, over the rims as those are
-- (Druid.Row). Only where they stand: Percent reads them as before
local Pct = { texts = setmetatable({}, { __mode = "k" }),   -- [the two percents' font strings] = true
	values = setmetatable({}, { __mode = "k" }) }            -- (2.1.70) [the two amounts' font strings] = true

local function On()
	return M and M.isEnabled and true or false
end

local function Db()
	return M and M.db or {}
end

local function Width()
	local w = Num(Db().width) or 160
	return math.floor(w + 0.5)
end

-- the fills' heights (Height: the health bar's; power and the cast bar their shares of it)
local function Heights()
	local h = Num(Db().height) or 10
	h = math.floor(h + 0.5)
	return h, math.max(3, math.floor(h * T.power + 0.5)), math.max(3, math.floor(h * T.cast + 0.5))
end

-- (2.1.73, the Personal Display Designer: docs/plans/personal-designer.md; the user's picks "everything at once" and
-- "drag to move now") a part's place -- { point, x, y, size } on the health bar's fill's same point, the Nameplate
-- Designer's shape -- laid on the live display and on the configurator's stage alike: the cast bar, the percents, the
-- swing badge, the Big Cooldowns' row. None: the code's own place, as before (nothing moves for anyone who never
-- drags). Places.off: the stage reading its homes (every part at the code's own place for that one lay)
local Places = { off = false, SIZE = { cooldowns = "cdSize" } }   -- (a size that is an option's goes to it)

function Places.Get(key)
	if Places.off then
		return nil
	end
	local all = Db().parts
	local t = type(all) == "table" and all[key]
	return type(t) == "table" and t or nil
end

-- (a fresh table each write: the saved one is never changed in place)
function Places.Set(key, t)
	local db = M and M.db
	if not db then
		return
	end
	local sizeKey = Places.SIZE[key]
	if type(t) == "table" and sizeKey and Num(t.size) then
		local size = math.floor(Num(t.size) + 0.5)
		if size ~= Num(db[sizeKey]) then
			MelloUI:NotifySettingChanged("PersonalDisplay", sizeKey, size)
		end
	end
	local all = {}
	for k, v in pairs(type(db.parts) == "table" and db.parts or {}) do
		all[k] = v
	end
	if type(t) == "table" then
		local copy = {}
		for k, v in pairs(t) do
			if k ~= "show" and (k ~= "size" or not sizeKey) then
				copy[k] = v
			end
		end
		all[key] = copy
	else
		all[key] = nil
	end
	MelloUI:NotifySettingChanged("PersonalDisplay", "parts", next(all) and all or nil)
end

-- a place laid on a region: its point on the box's same point; `scale` the region's own (its offsets given unscaled)
function Places.Lay(region, box, place, scale)
	local point = type(place.point) == "string" and place.point or "CENTER"
	local s = (Num(scale) and scale > 0) and scale or 1
	region:ClearAllPoints()
	region:SetPoint(point, box, point, (Num(place.x) or 0) / s, (Num(place.y) or 0) / s)
	return point
end

local function Paint(bar, key)
	local c = MelloUI.Meaning[key]
	if c then
		bar:SetStatusBarColor(c[1], c[2], c[3])
	end
end

-- the health bar's colour: your class's with Class Colours (MelloUI.Colours, as the group frames read it), else the
-- meaning green
local function HealthRGB()
	if Db().classColour then
		local ok, _, class = pcall(UnitClass, "player")
		if ok and class ~= nil then
			local r, g, b = MelloUI.Colours.Class(class)
			if type(r) == "number" then
				return r, g, b
			end
		end
	end
	local c = MelloUI.Meaning.personalHealth
	return c[1], c[2], c[3]
end

local function PaintHealth(bar)
	bar:SetStatusBarColor(HealthRGB())
end

local function Note(path)
	local list = S.reads.path
	list[#list + 1] = path
	if #list > 12 then
		table.remove(list, 1)
	end
end

--------------------------------------------------------------------------------
-- The frames
--------------------------------------------------------------------------------

-- a bracket look's painted rows (bars/<kind>_mid, the Ornate's by default): its opening, the clear rows over and under
-- its painted box
local function Rows(kind)
	local p = MelloUI.Kit:Piece("bars/" .. (kind or "frame") .. "_mid")
	local open, box = p and p.open, p and p.box
	if not (open and box) and kind and kind ~= "frame" then
		return Rows("frame")
	end
	return open and (open[4] - open[2]) or 21, box and box[2] or 14, p and box and (p.h - box[4]) or 10
end

-- (2.1.65) the percents on the bars (Percent Position On The Bars)
function Pct.OnBars()
	return Db().textPlace == "bars"
end

-- (2.1.70; Wolvegrimm, Discord 2026-11-22: "Could we have actual values inside the bar and % besides it?") Percent
-- Position's Number On The Bars, Percent Beside: the health and power amounts centred on the bars, whole (the
-- player's "actual values": a font string takes the amount as it is, secret or plain, nothing read or compared), the
-- percents beside them
function Pct.Number()
	return Db().textPlace == "number"
end

local function StyleText(fs, size)
	-- (one look C11: their own face, Text Font; Shared the Interface text's)
	S.texts[fs] = size
	-- (2.1.61: a number on a fill -- Druid Forms' halves -- outlined, so it reads on a bright power's colour; 2.1.65:
	-- the percents on the bars the same, in the form row's size; 2.1.70: the amounts, always on the bars)
	local onBar = (Pct.texts[fs] and Pct.OnBars()) or Pct.values[fs] or false
	-- (2.1.70: Text Size, a share of each text's own size)
	local k = (Num(Db().textSize) or 100) / 100
	MelloUI.Look.Text(fs, "text", math.max(4, math.floor((onBar and T.formText or size) * k + 0.5)),
		{ face = Db().textFont, outline = Druid.outlined[fs] or onBar })
	fs:SetShadowOffset(1, -1)
	-- (2.1.70: Text Colour; the palette's text colour, the first, left to the look: it follows the palette)
	local c = Db().textColour
	if type(c) == "string" and c ~= "palette:text" then
		local r, g, b = W.ColourValue(c)
		MelloUI.Look.Colour(fs, { r, g, b })
	else
		MelloUI.Look.Colour(fs, nil)
	end
end

-- (the setting; Start again: a profile's) the two percents in their size and outline where they stand
function Pct.Style()
	for fs in pairs(Pct.texts) do
		StyleText(fs, S.texts[fs] or T.text)
	end
	for fs in pairs(Pct.values) do
		StyleText(fs, S.texts[fs] or T.text)
	end
end

-- (LayStack, the setting) each percent past the widest cap on its bar's middle, or centred on its own fill; (2.1.70)
-- each amount centred on its fill while Number On The Bars, Percent Beside, else hidden
function Pct.Lay(ui)
	local onBar = Pct.OnBars()
	local number = Pct.Number()
	local textX = (ui.widest or Width()) / 2 + T.textGap
	local place = Places.Get("text")   -- (2.1.73: the Designer's place, each on its own bar, over Percent Position's)
	for _, b in ipairs(ui.stack) do
		if b.text then
			b.text:ClearAllPoints()
			if place then
				local point = Places.Lay(b.text, b.strip.fill, place)
				b.text:SetJustifyH(point:find("LEFT") and "LEFT" or (point:find("RIGHT") and "RIGHT") or "CENTER")
			elseif onBar then
				b.text:SetPoint("CENTER", b.strip.fill, "CENTER", 0, 0)
				b.text:SetJustifyH("CENTER")
			else
				b.text:SetPoint("LEFT", b.strip.fill, "CENTER", textX, 0)
				b.text:SetJustifyH("LEFT")
			end
		end
		if b.value then
			b.value:ClearAllPoints()
			b.value:SetPoint("CENTER", b.strip.fill, "CENTER", 0, 0)
			b.value:SetJustifyH("CENTER")
			b.value:SetShown(number)
		end
	end
end

-- (Health, Power, the preview) an amount on its bar: blank unless Number On The Bars, Percent Beside and the text on
function Pct.Value(fs, v)
	if not fs then
		return
	end
	if not Pct.Number() or Db().text == false or v == nil or not pcall(fs.SetText, fs, v) then
		fs:SetText("")
	end
end

-- a bar's scale for a fill `h` tall in its bracket look, and the caps' solid arms either side of the opening at it (as
-- Kit:Bar sets the fill in)
local function Fit(b, h)
	local Kit = MelloUI.Kit
	local kind = b.kind or "frame"
	b.h = h
	b.scale = h / Rows(kind)
	local capL, capR = Kit:Piece("bars/" .. kind .. "_cap_l"), Kit:Piece("bars/" .. kind .. "_cap_r")
	local armL = capL and capL.open and capL.open[1] * b.scale or b.strip.wl or 0
	local armR = capR and capR.open and (capR.w - capR.open[3]) * b.scale or b.strip.wr or 0
	b.arms = armL + armR
end

-- (one look stage I, step 4) the bar without the painted engine (MelloUI_Oldschool not loaded): the Personal
-- Display's own -- a flat fill on a dark track, in the palette -- in the shape Kit:Bar and Kit:VBar hand back (the
-- fill, the trough, the insets, the arms, SetBarLook / SetBarScale), dressed as "gilded" (Dress.Value; 1.2.0, the
-- user's pick A of prd_looks: its 1 px border of 0.21.0 went for the gold rims, Gilded). The track on the fill, under
-- the Motion layers as the bracket's trough is
local function PlainStrip(parent, vertical)
	local strip = CreateFrame("Frame", nil, parent)
	local fill = CreateFrame("Frame", nil, strip)
	fill:SetFrameLevel(strip:GetFrameLevel() + 1)
	fill:SetPoint("TOPLEFT", strip, "TOPLEFT", 1, -1)
	fill:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", -1, 1)
	strip.fill = fill
	strip.trough = W.Solid(fill, "BACKGROUND", "innerPanel", 0.9)
	strip.trough:SetAllPoints(fill)
	strip.plain, strip.vertical = true, vertical or nil
	strip.insets, strip.wl, strip.wr = { 1, 1, 1, 1 }, 1, 1
	function strip.GetInsets()
		return 1, 1, 1, 1
	end
	function strip.SetBarLook(self)
		if self.vertical then
			self:SetWidth(T.colW + 2)
		end
		return true
	end
	function strip.SetBarScale() end
	if vertical then
		strip:SetWidth(T.colW + 2)
	end
	return strip
end

-- one bar: the bracket (Kit:Bar) round a fill `h` tall and the Width() wide, a StatusBar on its opening. Layered
-- (health, power: Motion): the ghost and the lead under it, a level each, the bracket's art lifted over all three
local function NewBar(parent, h, area, layered)
	local Kit = MelloUI.Kit
	local strip = Kit.Bar and Kit:Bar(parent, { kind = "frame", scale = h / Rows("frame") }) or PlainStrip(parent)
	local level = parent:GetFrameLevel()
	local ghost, lead
	if layered then
		strip:SetFrameLevel(level + 5)
		strip.fill:SetFrameLevel(level + 1)
		ghost = Motion.Fill(strip.fill, area, level + 2)
		lead = Motion.Fill(strip.fill, area, level + 3)
	end
	local bar = CreateFrame("StatusBar", nil, strip.fill)
	if layered then
		bar:SetFrameLevel(level + 4)
	end
	bar:SetAllPoints(strip.fill)
	bar:SetStatusBarTexture(W.BarFill(area))
	W.SoftEnds(bar)   -- (every bar's ends soft: the user, 2026-10-16)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(1)
	local b = { strip = strip, bar = bar, kind = "frame", ghost = ghost, lead = lead }
	Fit(b, h)
	return b
end

-- (Motion) a fill under the bar: the ghost (the part lost) or the lead (the part gained)
function Motion.Fill(parent, area, level)
	local f = CreateFrame("StatusBar", nil, parent)
	f:SetAllPoints(parent)
	f:SetFrameLevel(level)
	f:SetStatusBarTexture(W.BarFill(area))
	W.SoftEnds(f)
	f:SetMinMaxValues(0, 1)
	f:SetValue(1)
	return f
end

--------------------------------------------------------------------------------
-- The bars' look (0.21.0, the user: "i also want to be able to change the borders from the personal resources, they
-- should reflect the changes made in the Look -> Borders"; the pick: Personal Resource Border with every bar look):
-- a bracket look in place (Kit:Bar's and Kit:VBar's SetBarLook), a style of the border library round each fill
-- (Kit:NewBorder, the bracket put out, the trough run half a rail under it as Kit:BarLibraryFit does), or none (the
-- fill on its trough). Each bar's reach -- its painted frame past its fill, over and under -- stacks the bars; its
-- painted width past the fill places the swing badge at the display's left end
--------------------------------------------------------------------------------
local Dress = {}

function Dress.Value()
	local Kit = MelloUI.Kit
	-- (the painted reskin answers it: its bracket only while that reskin is on, MelloUI_Oldschool's Kit:PersonalLook --
	-- the user's test, 2026-10-27: the Default skin "loaded from the Oldschool")
	if not (Kit and Kit.Bar and Kit.PersonalLook) then
		return "gilded"   -- (the plain strip in MelloUI's gold rims: 1.2.0, Gilded)
	end
	return Kit:PersonalLook()
end

-- a value's bracket look (its own bar pieces; an unknown one the Ornate), nil for a library style, none or a frame set
function Dress.Kind(value)
	local Kit = MelloUI.Kit
	if value == "none" or value == "gilded" or (value == "set" and Kit.Sets) or (Kit.BorderStyles and Kit.BorderStyles[value]) then
		return nil
	end
	return Kit:Piece("bars/" .. tostring(value) .. "_mid") and value or "frame"
end

-- the column's bracket across, for a fill T.colW wide in that look
function Dress.Across(kind)
	local p = MelloUI.Kit:Piece("bars/" .. kind .. "_mid")
	return T.colW * ((p and p.h) or 64) / Rows(kind)
end

-- a library style's rails at most a quarter of the Ornate bracket's painted depth round a fill `h` deep (a thin bar, a
-- thin rail)
function Dress.Band(h)
	local open, padTop, padBottom = Rows("frame")
	local p = MelloUI.Kit:Piece("bars/frame_mid")
	local boxRows = p and (p.h - padTop - padBottom) or (open * 1.9)
	return h * boxRows / open * (MelloUI.Kit.BorderBandRail or 0.25)
end

-- a strip's painted pieces shown or put out (alpha: the strip's own show and hide untouched)
function Dress.Pieces(strip, on)
	local a = on and 1 or 0
	for _, key in ipairs({ "capL", "mid", "capR", "capT", "capB" }) do
		local tex = rawget(strip, key)
		if tex then
			tex:SetAlpha(a)
		end
	end
end

-- the library's style round a fill (the border made with the first), or put away. Frameless -- the fill's own
-- regions on an empty anchor of it -- so a rail family's eight are laid again in place for each new depth
-- (RailSet:Relay; a framed one would be made again, the 2026-10-12 crash's kind of leak)
function Dress.Round(owner, fill, style, depth)
	if not style then
		if owner.border then
			owner.border:SetShown(false)
		end
		return
	end
	if not owner.border then
		local anchor = fill:CreateTexture(nil, "BACKGROUND")
		anchor:SetAllPoints(fill)
		owner.border = MelloUI.Kit:NewBorder({ rect = anchor, owner = fill, place = "round", layer = "ARTWORK", sub = 3,
			noBg = true })
	end
	owner.border:SetFit(Dress.Band(depth), nil)
	owner.border:Lay(style, "light")
	owner.border:SetShown(true)
end

-- the trough on the fill (none), half a rail under a style's border on each side (the bars' rule: Kit:TuckTrough), or
-- as the bracket laid it
function Dress.Trough(owner, strip)
	if owner.style or owner.bare then
		MelloUI.Kit:TuckTrough(strip.trough, strip.fill, owner.style and owner.border or nil)
	end
end

-- (2.1.58) The painted reskin's frame set (MelloUI_Oldschool's Kit.Sets; the user, 2026-11-17: "Unitframe, Personal
-- Resource, Nameplates, Chat ... all generated as 1 texture, which are scalable horizontally and Vertically"): each bar
-- in its set's bar, the shield column in its upright one -- ONE texture round the fill as a region of the strip (over
-- the fill), its ends whole at the fill's depth, its plain middle stretched; the bracket put out, the trough on the
-- fill (the hole's ground). The shield's colours, icons and bands are the column's own, untouched
function Dress.SetPiece(kind, depth)
	local Sets = MelloUI.Kit.Sets
	local set = Sets and Sets.Data()
	return set and set[kind], set
end

-- a set's piece's reach past a fill `depth` deep: over, under, before, after (0s without one)
function Dress.SetReach(kind, depth)
	local p = Dress.SetPiece(kind, depth)
	if not p then
		return 0, 0, 0, 0
	end
	local hole = p.hole
	local s = depth / (hole[4] - hole[2])
	return hole[2] * s, (p.h - hole[4]) * s, hole[1] * s, (p.w - hole[3]) * s
end

-- an owner's (a bar's, the column's) pieces round its fill in the set, or put away
function Dress.Set(owner, strip, vertical, depth, length)
	local Sets = MelloUI.Kit.Sets
	if not (owner.set and Sets) then
		if owner.setStrip then
			owner.setStrip:Hide()
		end
		return
	end
	if not owner.setStrip then
		owner.setStrip = Sets.Strip(strip, "ARTWORK", 7)
	end
	local _, set = Dress.SetPiece("plate", depth)
	owner.setStrip:Lay(set, vertical and "shield" or "plate", strip.fill, depth, length, vertical)
end

-- one bar in the look `value` (its fill b.h deep; b.kind the strip's bracket look)
function Dress.Bar(b, value)
	local kind = Dress.Kind(value)
	b.gilded = value == "gilded"
	b.set = value == "set" and MelloUI.Kit.Sets ~= nil
	b.style = (not kind and value ~= "none" and not b.gilded and not b.set) and value or nil
	b.bare = value == "none" or b.gilded or b.set
	-- (a library style or none: the Ornate strip, put out, keeps the fill where it was; the plain strip: no pieces)
	b.kind = b.strip.plain and "plain" or kind or "frame"
	Fit(b, b.h)
	local strip = b.strip
	strip:SetBarLook(b.kind)
	strip:SetBarScale(b.scale)
	if strip.plain then
		strip:SetHeight(b.h + 2)
	end
	Dress.Pieces(strip, kind ~= nil)
	Dress.Round(b, strip.fill, b.style, b.h)
	Dress.Trough(b, strip)
end

-- the shield column in the look `value` (its upright pieces; a bracket look with none: the Ornate's)
function Dress.Column(col, value)
	local kind = Dress.Kind(value)
	col.gilded = value == "gilded"
	col.set = value == "set" and MelloUI.Kit.Sets ~= nil
	col.style = (not kind and value ~= "none" and not col.gilded and not col.set) and value or nil
	col.bare = value == "none" or col.gilded or col.set
	col.kind = col.strip.plain and "plain" or kind or "frame"
	local strip = col.strip
	if not strip:SetBarLook(col.kind, Dress.Across(col.kind)) then
		col.kind = "frame"
		strip:SetBarLook("frame", Dress.Across("frame"))
	end
	local ins = strip.insets
	strip:SetHeight(T.colH + ins[3] + ins[4])
	col.holder:SetSize(strip:GetWidth(), strip:GetHeight())
	Dress.Pieces(strip, kind ~= nil)
	Dress.Round(col, strip.fill, col.style, T.colW)
	Dress.Trough(col, strip)
	Dress.Set(col, strip, true, T.colW, T.colH)
end

-- every part in the Personal Resource Border's look (laid again by the caller: LayStack, Place)
function Dress.Apply(ui)
	local value = Dress.Value()
	ui.look = value
	for _, b in ipairs(ui.stack) do
		Dress.Bar(b, value)
	end
	if ui.column then
		Dress.Column(ui.column, value)
	end
	if value == "gilded" and ui.column then
		Gilded.Make(ui)
	end
end

-- a bar's painted reach past its fill, over and under
function Dress.Reach(b)
	if b.set then
		-- (2.1.61: a bar of the block wears the block's one piece, at the health fill's depth; 2.1.73: its own
		-- display's -- the live one or the configurator's stage)
		local ui = b.ui or S.ui
		local over, under = Dress.SetReach("plate", Block.Index(ui, b) and ui.health.h or b.h)
		return Block.Reach(ui, b, over, under)
	elseif b.gilded then
		return Gilded.Reach(b)
	elseif b.style and b.border then
		local _, y = b.border:Inset()
		return y, y
	elseif b.bare then
		return 0, 0
	end
	local p = MelloUI.Kit:Piece("bars/" .. b.kind .. "_mid")
	local open, box = p and p.open, p and p.box
	if not (open and box) then
		return 0, 0
	end
	return (open[2] - box[2]) * b.scale, (box[4] - open[4]) * b.scale
end

-- its painted width past the fill's, both sides together
function Dress.Side(b)
	if b.set then
		local ui = b.ui or S.ui
		local _, _, before, after = Dress.SetReach("plate", Block.Index(ui, b) and ui.health.h or b.h)
		return before + after
	elseif b.gilded then
		return 2 * T.rim
	elseif b.style and b.border then
		return 2 * b.border:Inset()
	elseif b.bare then
		return 0
	end
	return b.arms
end

--------------------------------------------------------------------------------
-- Gilded (1.2.0; the user, 2026-10-22: "lets try with some custom borders for hp, mana and cast bar", "Dont forget
-- the shield bar"; their pick "I would go with A" of BuildData/output/animation_previews/prd_looks.html): the modern
-- look's frames in MelloUI's gold rim (W.RimArt) -- health and power in one, a dark joint between them with a hairline
-- of trim; the cast bar in its own, the spell's icon in the gold ring (W.RoundIcon) at its left; the shield column in
-- its own -- a soft shade under each (MelloUI.Shade). Made the first time the look is laid (the build, with no painted
-- engine), kept; laid again with the stack (LayStack)
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- The block (2.1.61; the user, 2026-11-20: "can we have those bars be more condense like we do in the modern version,
-- like 1 main border with separators in the middle, depending on how many bars we have active at the same time"):
-- health, power and -- for a druid with Druid Forms on -- the form row in ONE border, a dark joint with a hairline of
-- trim between each two. In MelloUI's gold rims (the Modern and Default skins: health and power were so since 1.2.0,
-- the form row had a rim of its own) and under the painted reskin's frame set (each bar had its own piece: now the
-- set's one piece laid tall round all of them, Kit.Sets' strip). The cast bar and the shield column keep their own.
-- Any other look: every bar as it was. Its pieces are made the first time a look joins them, laid with the stack.
--------------------------------------------------------------------------------

-- the bars it holds now, top down (LayStack, after Druid.Mark)
function Block.Rows(ui)
	local rows = { ui.health, ui.power }
	local row = ui.druid and ui.druid[1]
	if row and not row.off then
		rows[#rows + 1] = row
	end
	return rows
end

function Block.On(ui)
	return ui.look == "gilded" or (ui.look == "set" and MelloUI.Kit.Sets ~= nil)
end

-- a bar's place in it and how many it holds, or nil (not one of its bars, a look that joins none, nothing laid yet)
function Block.Index(ui, b)
	if not (ui and ui.rows and Block.On(ui)) then
		return nil
	end
	for i, r in ipairs(ui.rows) do
		if r == b then
			return i, #ui.rows
		end
	end
	return nil
end

-- a bar's reach past its fill: the border's (`over`, `under`) over the first and under the last, half the joint
-- between two of its bars; any other bar: the border's own
function Block.Reach(ui, b, over, under)
	local i, n = Block.Index(ui, b)
	if not i then
		return over, under
	end
	local half = (T.joint - T.gap) / 2
	return i == 1 and over or half, i == n and under or half
end

-- its pieces (once): the dark joint under the fills (over the Motion rims), the hairlines, and a frame over the
-- fills for the frame set's piece
function Block.Make(ui)
	local level = ui.float:GetFrameLevel()
	local k = {}
	k.back = CreateFrame("Frame", nil, ui.float)
	k.back:SetFrameLevel(level + 1)
	k.joint = W.Solid(k.back, "BACKGROUND", "innerPanel", 1)
	k.joint:SetDrawLayer("BACKGROUND", -7)
	k.joint:SetAllPoints(k.back)
	k.hairs = {}
	for i = 1, 2 do
		local hair = W.Solid(k.back, "BACKGROUND", "trim", T.hairAlpha)
		hair:SetDrawLayer("BACKGROUND", -6)
		k.hairs[i] = hair
	end
	k.over = CreateFrame("Frame", nil, ui.float)
	k.over:SetAllPoints(k.back)
	k.over:SetFrameLevel(level + 6)
	ui.blk = k
	return k
end

-- (LayStack) round its bars as they are laid now: the joint from the first fill to the last, a hairline in each
-- joint, the form row's own hair between its halves, the frame set's piece round all of it; put away in any other look
function Block.Lay(ui)
	local on = Block.On(ui)
	local k = ui.blk
	for _, b in ipairs(ui.druid) do
		b.mid:SetShown(on)
	end
	if not on then
		if k then
			k.back:Hide()
			k.over:Hide()
		end
		return
	end
	k = k or Block.Make(ui)
	local rows = ui.rows
	k.back:ClearAllPoints()
	k.back:SetPoint("TOPLEFT", rows[1].strip.fill, "TOPLEFT")
	k.back:SetPoint("BOTTOMRIGHT", rows[#rows].strip.fill, "BOTTOMRIGHT")
	k.back:Show()
	local y = -(T.joint - T.hair) / 2
	for i, hair in ipairs(k.hairs) do
		local above = rows[i + 1] and rows[i].strip.fill
		hair:SetShown(above and true or false)
		if above then
			hair:ClearAllPoints()
			hair:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, y)
			hair:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, y)
			hair:SetHeight(T.hair)
		end
	end
	local Sets = MelloUI.Kit.Sets
	local set = ui.look == "set" and Sets and Sets.Data() or nil
	k.over:SetShown(set ~= nil)
	if set then
		if not k.strip then
			k.strip = Sets.Strip(k.over, "ARTWORK", 7)
		end
		k.strip:Lay(set, "plate", k.back, ui.health.h, Width(), false, true)
	end
end

-- a bar's reach past its fill: the rim over and under; the block's bars one frame, a joint between each two
function Gilded.Reach(b)
	return Block.Reach(b.ui or S.ui, b, T.rim, T.rim)
end

-- a rim on a frame of its own at `level` (laid by Gilded.Round), its shade on `under` (a frame under the fills)
function Gilded.Rim(parent, level, under)
	local f = CreateFrame("Frame", nil, parent)
	f:SetFrameLevel(level)
	f.art = f:CreateTexture(nil, "OVERLAY")
	W.RimArt(f.art, T.rim)
	f.art:SetAllPoints(f)
	local Shade = MelloUI.Shade
	f.shade = Shade and Shade:Band(under, { alpha = T.shade, feather = T.shadeFeather, featherY = T.shadeFeather,
		sublevel = -8 })
	return f
end

-- round `from`'s top left to `to`'s bottom right, the rail past them; its shade under it
function Gilded.Round(f, from, to)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", from, "TOPLEFT", -T.rim, T.rim)
	f:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", T.rim, -T.rim)
	if f.shade then
		f.shade:Anchor(f, -1, -1)
	end
end

-- (2.1.11; the user, 2026-11-06: the UI Shade's slider left the Personal Display out) the rims' shades follow the UI Shade:
-- its master, its Personal Display switch and its strength (T.shade at the slider's default)
function Gilded.Shade(ui)
	local g = ui and ui.gild
	local Kit = MelloUI.Kit
	if not (g and Kit and Kit.ShadeOn and Kit.ShadeStrength) then
		return
	end
	local on = Kit:ShadeOn("personal") and true or false
	local set = Kit.shadeSettings
	local base = type(set) == "table" and tonumber(set.default) or Kit:ShadeStrength()
	local alpha = math.min(1, T.shade * Kit:ShadeStrength() / base)
	for _, f in ipairs({ g.block, g.cast, g.column }) do
		if f.shade then
			f.shade:SetStrength(alpha)
			f.shade:SetShown(on)
		end
	end
end

-- the pieces (once): the block's rim over its fills (its joint and hairlines are the block's own, Block.Make); the
-- cast bar's rim and icon on its strip (its fades and folds theirs); the column's rim
function Gilded.Make(ui)
	if ui.gild then
		return
	end
	local level = ui.float:GetFrameLevel()
	local g = {}
	local k = ui.blk or Block.Make(ui)
	g.block = Gilded.Rim(ui.float, level + 6, k.back)
	local cast = ui.cast
	g.cast = Gilded.Rim(cast.strip, cast.bar:GetFrameLevel() + 2, cast.strip)
	local icon = W.RoundIcon(cast.strip, 16, nil)
	icon:EnableMouse(false)   -- (the pointer passes through the display to the world)
	icon:SetFrameLevel(cast.bar:GetFrameLevel() + 3)
	g.icon = icon
	local col = ui.column
	g.column = Gilded.Rim(col.strip, col.bar:GetFrameLevel() + 3, col.strip)
	-- (2.1.61: a druid's form row had a rim of its own in 2.1.60; it is a bar of the block now, in the block's rim)
	ui.gild = g
	Gilded.Shade(ui)
end

-- (LayStack) every piece round its fills, shown in the gilded look only
function Gilded.Lay(ui)
	local g = ui.gild
	if not g then
		return
	end
	local on = ui.look == "gilded"
	for _, f in ipairs({ g.block, g.cast, g.icon, g.column }) do
		f:SetShown(on)
	end
	if not on then
		return
	end
	-- (2.1.61: round the block's bars as they are laid now -- its joint and hairlines are Block.Lay's)
	local rows = ui.rows or Block.Rows(ui)
	Gilded.Round(g.block, rows[1].strip.fill, rows[#rows].strip.fill)
	local cf = ui.cast.strip.fill
	Gilded.Round(g.cast, cf, cf)
	-- (the icon's ring over the rail's left end, its right edge on the fill's)
	local d = math.floor(T.castIcon * ui.cast.h + 0.5)
	g.icon.size = d
	g.icon:SetSize(d, d)
	g.icon:SetKit(false)
	g.icon:ClearAllPoints()
	g.icon:SetPoint("RIGHT", cf, "LEFT", 0, 0)
	local colFill = ui.column.strip.fill
	Gilded.Round(g.column, colFill, colFill)
end

-- the cast's spell icon (plain or secret: the texture takes it), the question mark when there is none
function Gilded.Icon(texture)
	local g = S.ui and S.ui.gild
	if g and not (texture ~= nil and pcall(g.icon.icon.SetTexture, g.icon.icon, texture)) then
		g.icon.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
	end
end

-- the rims' colour: a meaning's (a cut cast's red), or the palette's gold again
function Gilded.Tint(f, key)
	local c = key and MelloUI.Meaning[key]
	if c then
		f.art:SetVertexColor(c[1], c[2], c[3])
	else
		W.Paint(f.art, "selectedTrim", "vertex", 1)
	end
end

-- the Height changed: each bar at its new depth, in its look (no frame made again)
local function Refit(ui)
	local hh, hp, hc = Heights()
	ui.health.h, ui.power.h, ui.cast.h = hh, hp, hc
	for _, b in ipairs(ui.druid) do
		b.h = hp
	end
	Dress.Apply(ui)
end

-- the bars' widths: each fill the Width(), its caps outside it; the widest painted width
local function LayWidth(ui)
	local w = Width()
	local widest = 0
	for _, b in ipairs(ui.stack) do
		b.strip:SetWidth(w + b.arms)
		widest = math.max(widest, w + Dress.Side(b))
	end
	return widest
end

-- (the glows: Frame Effects' own art, added; Motion's spark, Big Cooldowns' light)
local SPARK_ART = "Interface\\AddOns\\MelloUI\\Media\\FrameFX\\"

local function Spark(parent, layer, sub, file, colour)
	local tex = parent:CreateTexture(nil, layer, nil, sub)
	tex:SetTexture(SPARK_ART .. file)
	tex:SetBlendMode("ADD")
	if colour then
		tex:SetVertexColor(colour[1], colour[2], colour[3])
	end
	return tex
end

-- (the swing badge: MelloUI.SwingBadge, the one for everyone; this display one of its hosts -- below, at Events --
-- laid again with the stack, its place under the display)
local SB = MelloUI.SwingBadge
local SwingOn   -- (below)
local Cds = {}  -- (Big Cooldowns: below, after Heal Light From Your Character; 2.1.73: here, LayStack lays its row)

-- (2.1.73) the cast bar at its place: its fill's point on the health fill's same point, its bracket round it (the
-- strip's insets: the fill's edges in it); Cast Motion's moves start from there (CastFX.Place)
function Places.Cast(ui, place)
	local cast = ui.cast
	local l, r, t, b = cast.strip:GetInsets()
	l, r, t, b = Num(l) or 0, Num(r) or 0, Num(t) or 0, Num(b) or 0
	local point = type(place.point) == "string" and place.point or "CENTER"
	local ox = point:find("LEFT") and -l or (point:find("RIGHT") and r) or (r - l) / 2
	local oy = point:find("TOP") and t or (point:find("BOTTOM") and -b) or (t - b) / 2
	cast.anchorTo, cast.anchorPoint, cast.anchorRel = ui.health.strip.fill, point, point
	cast.anchorX, cast.anchorY = (Num(place.x) or 0) + ox, (Num(place.y) or 0) + oy
	cast.strip:SetPoint(point, cast.anchorTo, point, cast.anchorX, cast.anchorY)
end

-- the stack: health, power, the cast bar under them, each bracket's painted edge on the one above's (their
-- transparent rows overlapping), centred (their fills line up: each cap the same both sides)
local function LayStack(ui)
	local widest = LayWidth(ui)
	local float = ui.float
	local y, prev, prevBelow = 0, nil, 0
	-- (2.1.60) the bars laid: a druid's form bars only for a druid with Druid Forms on (Druid.Mark), no room kept else
	Druid.Mark(ui)
	ui.rows = Block.Rows(ui)   -- (2.1.61: the bars of the one border, as laid now)
	local laid = {}
	for _, b in ipairs(ui.stack) do
		if not b.off then
			laid[#laid + 1] = b
		end
	end
	local castPlace = Places.Get("cast")   -- (2.1.73: the Designer's place for the cast bar, out of the chain)
	for i, b in ipairs(laid) do
		local above, below = Dress.Reach(b)
		local _, _, top = b.strip:GetInsets()   -- (the strip's top to its opening: the fill's)
		b.strip:ClearAllPoints()
		local placed = castPlace and b == ui.cast
		if placed then
			Places.Cast(ui, castPlace)
		elseif not prev then
			-- the first one's painted top on the float's
			b.strip:SetPoint("TOP", float, "TOP", 0, top - above)
		else
			-- each painted top a gap under the one before's painted foot (kept: the cast bar's moves start there)
			b.anchorTo, b.anchorY = prev.strip.fill, top - (prevBelow + T.gap + above)
			b.anchorPoint, b.anchorRel, b.anchorX = nil, nil, nil
			b.strip:SetPoint("TOP", b.anchorTo, "BOTTOM", 0, b.anchorY)
		end
		if not placed then
			if i < #laid then
				y = y + above + b.h + below + T.gap
			end
			prev, prevBelow = b, below
		end
	end
	-- (the holder: health and power, the cast bar hanging under them when it shows)
	ui.holder:SetSize(widest, math.max(1, y - T.gap))
	-- the percents past the widest caps, each on its bar's middle (2.1.65: or on the fills, Percent Position)
	ui.widest = widest
	Pct.Lay(ui)
	-- (2.1.58) the frame set's texture round each fill at its width now
	-- (2.1.61: the block's bars wear the block's one piece, Block.Lay)
	for _, b in ipairs(ui.stack) do
		if b.set and Block.Index(ui, b) then
			if b.setStrip then
				b.setStrip:Hide()
			end
		else
			Dress.Set(b, b.strip, false, b.h, Width())
		end
	end
	Block.Lay(ui)
	Gilded.Lay(ui)
	Cds.Anchor(ui)   -- (2.1.73: the Big Cooldowns' row over the health bar, or at its place)
	if ui ~= S.ui then
		return   -- (2.1.73: the configurator's stage -- no badge of the game's, no motion)
	end
	if SwingOn() then
		SB.Lay()
	end
	Motion.Lay(ui)
	Motion.FormApply()   -- (the bars' form again: at rest, folded, opening)
end

local function Home(kind)
	-- (2.1.53: the character stands in the middle of the GAME'S screen -- MelloUI:PlayPoint's rule:
	-- Offhand's main screen, never the gap between two screens)
	return function(holder)
		if kind == "bars" then
			-- under the character's feet as the default camera shows them (the user, 2026-10-12: "more under the feet
			-- of the character ... i dont want them covering my character model"; Follow Camera Zoom keeps them there)
			MelloUI:PlayPoint(holder, "TOP", "CENTER", 0, -105)
		else
			-- the shield column on the character's right
			MelloUI:PlayPoint(holder, "LEFT", "CENTER", 55, -10)
		end
		return true
	end
end

local Refresh   -- (below)
local Track = {}   -- (2.1.24, Tracked Spells: below Big Cooldowns, whose icons they wear)

-- the display's frames on `host` (Build: the live one, S.ui; 2.1.73, `sample`: a copy on the configurator's stage --
-- the same bars, look, texts and layout, no name, no motion, no shield on the health bar, never Edit Layout's)
local function Make(host, sample)
	local Kit = MelloUI.Kit
	if not Kit then
		return nil
	end
	local ui = { sample = sample or nil }
	if not sample then
		S.ui = ui
	end
	-- the bars: a holder Edit Layout moves, a float inside it the hop lifts
	local holder = CreateFrame("Frame", (not sample) and "MelloUIPersonalDisplay" or nil, host)
	if not sample then
		holder:SetFrameStrata("MEDIUM")
		holder:SetClampedToScreen(true)
	end
	holder:EnableMouse(false)
	ui.holder = holder
	local float = CreateFrame("Frame", nil, holder)
	float:SetAllPoints(holder)
	ui.float = float
	-- (2.1.73) the Big Cooldowns' row: a frame round it, over the health bar or at its place (Cds.Anchor)
	ui.cdRow = CreateFrame("Frame", nil, float)
	ui.cdRow:SetSize(1, 1)
	ui.cdRow:EnableMouse(false)
	local hh, hp, hc = Heights()
	ui.health = NewBar(float, hh, "personal", true)
	if not sample then
		MelloUI.Shields.Attach(ui.health.bar)   -- (2.1.0: your shield on it, Core/Shields.lua)
	end
	ui.power = NewBar(float, hp, "personal", true)
	-- (2.1.60, Druid Forms) the two powers the power bar does not show, under it; laid only for a druid (Druid.Mark).
	-- (2.1.61: one row, split in two -- Druid.Row; the list keeps the one bar of the stack)
	ui.druid = { Druid.Row(float, hp) }
	ui.cast = NewBar(float, hc, "castbars")
	ui.stack = { ui.health, ui.power, ui.druid[1], ui.cast }
	for _, b in ipairs(ui.stack) do
		b.ui = ui   -- (2.1.73: the look's reach reads its own display's block -- Dress.Reach)
		if sample and b.ghost then
			b.ghost:Hide()   -- (no motion on the stage: the part lost and gained not drawn)
			b.lead:Hide()
		end
	end
	PaintHealth(ui.health.bar)
	Paint(ui.cast.bar, "personalCast")
	if not sample then
		Motion.Make(ui)
	end
	for _, b in ipairs({ ui.health, ui.power }) do
		-- (2.1.65) on a frame of its own over the fill, over the block's rim as the form row's numbers (Druid.Row):
		-- with Percent Position On The Bars the percent stands on the fill, and the rim's dark inside edge would cover
		-- its feet
		b.over = CreateFrame("Frame", nil, b.strip)
		b.over:SetAllPoints(b.strip.fill)
		b.over:SetFrameLevel(float:GetFrameLevel() + 7)
		b.text = b.over:CreateFontString(nil, "OVERLAY")
		Pct.texts[b.text] = true
		StyleText(b.text, T.text)
		b.text:SetJustifyH("LEFT")
		-- (2.1.70) the amount, on the bar while Percent Position is Number On The Bars, Percent Beside (Pct.Lay)
		b.value = b.over:CreateFontString(nil, "OVERLAY")
		Pct.values[b.value] = true
		StyleText(b.value, T.text)
		b.value:Hide()
	end
	-- the cast bar: the spell on its left, the seconds on its right (the engine writes them: Anim:TimerText)
	local cast = ui.cast
	cast.name = cast.bar:CreateFontString(nil, "OVERLAY")
	StyleText(cast.name, T.text - 1)
	cast.name:SetPoint("LEFT", cast.strip.fill, "LEFT", 3, 0)
	cast.name:SetJustifyH("LEFT")
	cast.time = cast.bar:CreateFontString(nil, "OVERLAY")
	StyleText(cast.time, T.text - 1)
	cast.time:SetPoint("RIGHT", cast.strip.fill, "RIGHT", -3, 0)
	cast.timed = Anim:TimerText(cast.time, cast.bar)
	cast.strip:SetAlpha(0)
	cast.strip:Hide()
	if not sample then
		CastFX.Make(ui)
	end
	LayStack(ui)

	-- the shield column: its own holder beside the character, a float the hop lifts with the bars
	local colHolder = CreateFrame("Frame", (not sample) and "MelloUIPersonalShield" or nil, host)
	if not sample then
		colHolder:SetFrameStrata("MEDIUM")
		colHolder:SetClampedToScreen(true)
	end
	colHolder:EnableMouse(false)
	local colFloat = CreateFrame("Frame", nil, colHolder)
	colFloat:SetAllPoints(colHolder)
	-- (the user's video, 2026-10-12: a shield broken before its time left its column up -- its 0 is secret, no Lua
	-- sees it) the column's presence is the engine's: an unseen StatusBar holding the shield's amount against 1 (full
	-- while any is left, empty at 0) and a frame clipping the column to that fill -- at 0 the column is clipped away,
	-- whatever Lua knows. The column itself anchored to the float, not the clip: its rect stays readable (the light,
	-- the zoom)
	-- (2.1.73: the configurator's stage has no shield's 0 to hide -- its column whole on its float, no presence)
	local presence, clip = nil, colFloat
	if not sample then
		presence = CreateFrame("StatusBar", nil, colFloat)
		presence:SetOrientation("VERTICAL")
		presence:SetStatusBarTexture(W.BarFill("personal"))
		presence:GetStatusBarTexture():SetAlpha(0)
		presence:SetMinMaxValues(0, 1)
		presence:SetValue(0)
		clip = CreateFrame("Frame", nil, colFloat)
		clip:SetClipsChildren(true)
		clip:SetPoint("TOPLEFT", presence:GetStatusBarTexture(), "TOPLEFT")
		clip:SetPoint("BOTTOMRIGHT", presence:GetStatusBarTexture(), "BOTTOMRIGHT")
	end
	local strip = Kit.VBar and Kit:VBar(clip, { kind = "frame", width = Dress.Across("frame") }) or PlainStrip(clip, true)
	local ins = strip.insets
	strip:SetHeight(T.colH + ins[3] + ins[4])
	strip:SetPoint("CENTER", colFloat, "CENTER")
	colHolder:SetSize(strip:GetWidth(), strip:GetHeight())
	-- (the presence's fill covers the column, its rim and its number under it, and the shields' icons on its right --
	-- 2.1.0, fr-19: at a secret 0 they go with the column, whatever Lua knows of the shields)
	if presence then
		presence:SetPoint("TOPLEFT", strip, "TOPLEFT", -T.text, T.gap + T.rim + T.partIcon)
		presence:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", T.text + T.partGap + T.partIcon, -(T.text + 6))
	end
	-- the part lost (pale, under the fill) and the fill, upright
	local loss = CreateFrame("StatusBar", nil, strip.fill)
	loss:SetAllPoints(strip.fill)
	loss:SetOrientation("VERTICAL")
	loss:SetStatusBarTexture(W.BarFill("personal"))
	Paint(loss, "personalLoss")
	loss:SetMinMaxValues(0, 1)
	loss:SetValue(0)
	local bar = CreateFrame("StatusBar", nil, strip.fill)
	bar:SetAllPoints(strip.fill)
	bar:SetOrientation("VERTICAL")
	bar:SetStatusBarTexture(W.BarFill("personal"))
	bar:SetFrameLevel(loss:GetFrameLevel() + 1)
	Paint(bar, "personalShield")
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local amount = clip:CreateFontString(nil, "OVERLAY")
	StyleText(amount, T.text)
	amount:SetPoint("TOP", strip, "BOTTOM", 0, -2)
	colHolder:SetAlpha(0)
	ui.column = { holder = colHolder, float = colFloat, strip = strip, bar = bar, loss = loss, amount = amount,
		presence = presence, clip = clip }   -- (clip: the tests' Q6 reads the column's structure from it)
	if not sample then
		Motion.MakeCrack(ui)
	end
	-- every part in the Personal Resource Border's look, the bars stacked by it
	Dress.Apply(ui)
	LayStack(ui)
	return ui
end

local function Build()
	if S.ui then
		return S.ui
	end
	-- (0.21.0, the user: "a option in the fader to fade out of combat") both holders on the Fader's host: their own
	-- fades (the column's, the cast bar's) never meet the Fader's
	local ui = Make(MelloUI.Fader and MelloUI.Fader:Host("personal") or UIParent, false)
	if not ui then
		return nil
	end
	local holder, colHolder = ui.holder, ui.column.holder
	-- (Follow Camera Zoom's frame: its OnUpdate set only while the zoom moves)
	S.zoomFrame = CreateFrame("Frame", nil, holder)

	-- Edit Layout: each where it stands
	ui.entry = MelloUI:RegisterMover(holder, holder, { key = "personalbars", default = Home("bars"), min = 0.5, max = 2,
		base = 1, label = TEXT.bars, page = OWNER, when = On, placeholder = true, category = "combat" })
	if not MelloUI:RestorePosition("personalbars", holder) then
		Home("bars")(holder)
	end
	ui.colEntry = MelloUI:RegisterMover(colHolder, colHolder, { key = "personalshield", default = Home("shield"), min = 0.5,
		max = 2, base = 1, label = TEXT.column, page = OWNER, when = function() return On() and Db().shield ~= false end,
		placeholder = true, category = "combat" })
	if not MelloUI:RestorePosition("personalshield", colHolder) then
		Home("shield")(colHolder)
	end
	return ui
end

--------------------------------------------------------------------------------
-- Health, power
--------------------------------------------------------------------------------

-- a value or its secret: either goes to the bar or the font string as it is
local function Usable(v)
	return Secret(v) or type(v) == "number"
end

-- the share a text reads: the client's, none while you are dead or a ghost (as the bar: MelloUI.Units.Value)
local function NoShare()
	return 0
end
local function Share(fn)
	return (fn and MelloUI.Units.Gone("player")) and NoShare or fn
end

local function Percent(fs, fn, ...)
	if Db().text == false or not fn then
		fs:SetText("")
		return
	end
	local ok, pct = pcall(fn, ...)
	if ok and Usable(pct) then
		fs:SetFormattedText("%.0f%%", pct)
	end
end

local function Health()
	local ui = S.ui
	if not ui or S.preview then
		return
	end
	local okM, max = pcall(UnitHealthMax, "player")
	local okV, v = pcall(UnitHealth, "player")
	if okM and okV and Usable(max) and Usable(v) then
		v = MelloUI.Units.Value("player", v)   -- (dead or a ghost: none, the one rule of every bar of a unit)
		ui.health.bar:SetMinMaxValues(0, max)
		ui.health.bar:SetValue(v, EASE)
		Motion.Value(ui.health, max, v)
		Pct.Value(ui.health.value, v)   -- (2.1.70)
		-- (its share only where both read plain: the beat as it turns low; else the game's curves, secret)
		local pm, pv = Num(max), Num(v)
		local share = pm and pv and pm > 0 and pv / pm or nil
		Motion.Low(share)
		Motion.HealthMoment(share, S.healAt and GetTime() - S.healAt < T.healRecent)
	end
	MelloUI.Shields.Update(ui.health.bar, "player")
	Percent(ui.health.text, Share(rawget(_G, "UnitHealthPercent")), "player", true, Curve())
end

local function Power()
	local ui = S.ui
	if not ui or S.preview then
		return
	end
	local okT, _, token = pcall(UnitPowerType, "player")
	local plain = okT and not Secret(token) and type(token) == "string" and token or nil
	-- (another power -- a druid's form --: its fills set at once, no cost or gain shown)
	local shifted = plain ~= S.powerToken
	S.powerToken = plain
	local cr, cg, cb = MelloUI.Colours.Power(plain)
	if cr then
		ui.power.bar:SetStatusBarColor(cr, cg, cb)
		ui.power.lead:SetStatusBarColor(Motion.Pale(cr, cg, cb))
	else
		Paint(ui.power.bar, "combatResource")
		local m = MelloUI.Meaning.combatResource
		ui.power.lead:SetStatusBarColor(Motion.Pale(m[1], m[2], m[3]))
	end
	local okM, max = pcall(UnitPowerMax, "player")
	local okV, v = pcall(UnitPower, "player")
	if okM and okV and Usable(max) and Usable(v) then
		v = MelloUI.Units.Value("player", v)
		ui.power.bar:SetMinMaxValues(0, max)
		ui.power.bar:SetValue(v, EASE)
		Motion.Value(ui.power, max, v, shifted)
		Pct.Value(ui.power.value, v)   -- (2.1.70)
		if shifted then
			S.powerLast = nil
		end
		Motion.Gain(Num(max), Num(v), plain)
		Motion.FiveRead(plain, Num(v), shifted)   -- (2.1.60, Five-Second Rule)
	end
	Percent(ui.power.text, Share(rawget(_G, "UnitPowerPercent")), "player", nil, false, Curve())
	Druid.Update()
end

--------------------------------------------------------------------------------
-- Druid Forms (2.1.60; #12, a player: "show the Rage, Energy and Mana each druid form would give you before you
-- shift ... especially mana, while shifted"; the German player's pick: always the other two): under the power bar
-- the two of mana, energy and rage the power bar does not show -- energy and rage in caster form, mana and rage in
-- cat form, mana and energy in bear form. Their amounts handed to the bars as the client gives them (secret or
-- plain: the bars take them), each in its power's colour. Only for a druid with Druid Forms on; for anyone else no
-- room is kept (LayStack).
-- (2.1.61; a player: "could we also have rage & energy bar on the player unit frames with numbers?", the user's pick
-- of druid_bars_sketch, "A for both") ONE row as high as the power fill, split in two: a bar of the stack as any
-- other (its bracket, rim or set piece round the whole row), its fill holding two StatusBars with a gap between
-- them, each with its amount as a short number in its middle (the client's own helper takes a secret as it is). The
-- player frame's own row is Modules/UnitFramesOwn.lua's
--------------------------------------------------------------------------------

Druid.POWERS = { "MANA", "ENERGY", "RAGE" }
Druid.TYPE = { MANA = 0, RAGE = 1, ENERGY = 3 }   -- (Enum.PowerType's, its fallback)

-- a druid with the setting on (or /mello personal druid's look at them, any class)
function Druid.Want()
	if S.druidTest then
		return true
	end
	if Db().druidForms == false then
		return false
	end
	if S.druidClass == nil then
		local ok, _, class = pcall(UnitClass, "player")
		S.druidClass = ok and not Secret(class) and class == "DRUID" or false
	end
	return S.druidClass
end

-- (LayStack) the form bars laid or put away
function Druid.Mark(ui)
	local want = Druid.Want()
	for _, b in ipairs(ui.druid) do
		b.off = not want
		b.strip:SetShown(want)
	end
end

-- a bar in a power's colour, its amount against its most (secret or plain)
function Druid.Fill(bar, token, max, v)
	local r, g, b = MelloUI.Colours.Power(token)
	if r then
		bar:SetStatusBarColor(r, g, b)
	end
	if not Secret(max) and max <= 0 then
		max = 1
	end
	bar:SetMinMaxValues(0, max)
	bar:SetValue(v, EASE)
end

-- (2.1.61) the row: a bar of the stack whose fill holds two halves (b.halves, b.bar the left one) with T.split
-- between them, a hair in the gap for the gilded look (b.mid, Gilded.Lay) and a number on each (b.nums), over the rims
function Druid.Row(parent, h)
	local b = NewBar(parent, h, "personal")
	local fill = b.strip.fill
	local left = b.bar
	left:ClearAllPoints()
	left:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
	left:SetPoint("BOTTOMRIGHT", fill, "BOTTOM", -T.split / 2, 0)
	local right = CreateFrame("StatusBar", nil, fill)
	right:SetFrameLevel(left:GetFrameLevel())
	right:SetPoint("TOPLEFT", fill, "TOP", T.split / 2, 0)
	right:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
	right:SetStatusBarTexture(W.BarFill("personal"))
	W.SoftEnds(right)
	right:SetMinMaxValues(0, 1)
	right:SetValue(1)
	b.halves = { left, right }
	b.mid = W.Solid(fill, "ARTWORK", "trim", T.hairAlpha)
	b.mid:SetWidth(T.hair)
	b.mid:SetPoint("TOP", fill, "TOP", 0, 0)
	b.mid:SetPoint("BOTTOM", fill, "BOTTOM", 0, 0)
	b.mid:Hide()
	-- (over the block's rim, which stands six levels over the display's own: the Default skin's rim picture has a dark
	-- inside edge that would cover the numbers' feet)
	local over = CreateFrame("Frame", nil, b.strip)
	over:SetAllPoints(fill)
	over:SetFrameLevel(parent:GetFrameLevel() + 7)
	b.nums = {}
	for i, half in ipairs(b.halves) do
		local fs = over:CreateFontString(nil, "OVERLAY")
		Druid.outlined[fs] = true
		StyleText(fs, T.formText)
		fs:SetPoint("CENTER", half, "CENTER", 0, 0)
		b.nums[i] = fs
	end
	return b
end

-- a half's amount as a short number (the client's helper takes a secret as it is: nothing is read or compared)
function Druid.Number(fs, v)
	local short = rawget(_G, "AbbreviateNumbers")
	if short then
		local ok, text = pcall(short, v)
		if ok and (Secret(text) or type(text) == "string") then
			fs:SetText(text)
			return
		end
	end
	-- (no helper in this client: the amount as it is -- a font string takes a number, secret or plain)
	if not pcall(fs.SetText, fs, v) then
		fs:SetText("")
	end
end

-- the two the power bar does not show, read (Power: every power event of yours, a shift's too)
function Druid.Update()
	local ui = S.ui
	if not (ui and ui.druid and Druid.Want()) or S.druidTest then
		return
	end
	local row = ui.druid[1]
	local E = Enum and Enum.PowerType
	local i = 0
	for _, token in ipairs(Druid.POWERS) do
		if token ~= S.powerToken and i < 2 then
			i = i + 1
			local kind = E and E[token:sub(1, 1) .. token:sub(2):lower()] or Druid.TYPE[token]
			local okM, max = pcall(UnitPowerMax, "player", kind)
			local okV, v = pcall(UnitPower, "player", kind)
			if okM and okV and Usable(max) and Usable(v) then
				Druid.Fill(row.halves[i], token, max, v)
				Druid.Number(row.nums[i], v)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The cast bar: only while you cast or channel
--------------------------------------------------------------------------------

local function HideFrame(frame)
	frame:Hide()
end

-- a cast's start or end: the Fader looks again (the Personal Display back while casting, In Combat)
local function FadePoke()
	local F = MelloUI.Fader
	if F and F.Poke then
		F:Poke()
	end
end

-- (1.2.0, Cast Motion; the user's "All of them" to prd_motion2, seen in look A) the cast bar's moments: a cast begun
-- opens the bar from its middle, a light on its head running with the fill (anchored to the fill's edge: the engine
-- moves it, no Lua a frame); one landed flashes, sends a light off the bar's end and folds it; one cut turns red, jolts,
-- says why and drops; a pushback holds the old fill a moment, the head red. Told by the events (SUCCEEDED before STOP:
-- landed; INTERRUPTED, FAILED: cut), never by a secret; a cast whose times are secret runs full, no head. The spell's
-- icon in its ring is never scaled: it moves and fades with the bar (the user: "make sure that the icon borders stay
-- sharp in all animations"). Off (Cast Motion): the bar fades in and out, as before

function CastFX.On()
	return Db().castMotion ~= false
end

-- the pieces (Build, once): the old fill a pushback leaves (under the bar), the head's light, the flash over the fill,
-- the light off its end, a frame for the end's drive
function CastFX.Make(ui)
	local cast = ui.cast
	local fill = cast.strip.fill
	local level = cast.bar:GetFrameLevel()
	local ghost = CreateFrame("StatusBar", nil, fill)
	ghost:SetAllPoints(fill)
	ghost:SetFrameLevel(level)
	ghost:SetStatusBarTexture(W.BarFill("castbars"))
	W.SoftEnds(ghost)
	ghost:SetMinMaxValues(0, 1)
	ghost:SetAlpha(0)
	cast.bar:SetFrameLevel(level + 1)
	cast.ghost = ghost
	local head = CreateFrame("Frame", nil, cast.strip)
	head:SetFrameLevel(level + 2)
	head:SetPoint("CENTER", cast.bar:GetStatusBarTexture(), "RIGHT", 0, 0)
	head:SetSize(T.head, T.head)
	head:SetAlpha(0)
	head.glow = Spark(head, "OVERLAY", 5, "glow_white.tga")
	head.glow:SetAllPoints(head)
	head.core = Spark(head, "OVERLAY", 6, "glow_white.tga")
	head.core:SetSize(T.headCore, T.headCore)
	head.core:SetPoint("CENTER", head, "CENTER", 0, 0)
	cast.head = head
	cast.flash = Spark(cast.bar, "OVERLAY", -1, "glow_white.tga")
	cast.flash:SetTexture(W.BarFill("castbars"))
	cast.flash:SetAllPoints(fill)
	cast.flash:SetAlpha(0)
	local run = CreateFrame("Frame", nil, cast.strip)
	run:SetFrameLevel(level + 2)
	run:SetSize(1, 1)
	run:SetAlpha(0)
	run.streak = Spark(run, "OVERLAY", 5, "glow_white.tga")
	run.streak:SetSize(T.landStreak, cast.h / 2)
	run.streak:SetPoint("RIGHT", run, "CENTER", 0, 0)
	run.tip = Spark(run, "OVERLAY", 6, "glow_white.tga")
	run.tip:SetSize(T.landTip, T.landTip)
	run.tip:SetPoint("CENTER", run, "CENTER", 0, 0)
	cast.run = run
	cast.fx = CreateFrame("Frame", nil, cast.strip)
	CastFX.Paint(ui)
end

-- (Motion.Paint, the bus's 'palette') their colours: the head and the flash the text's warm white, the light off the
-- end the gold, the old fill the ghosts' colour
function CastFX.Paint(ui)
	local cast = ui and ui.cast
	if not (cast and cast.head) then
		return
	end
	local r, g, b = Motion.Look("text")
	cast.head.glow:SetVertexColor(r, g, b)
	cast.head.core:SetVertexColor(1, 1, 1)
	cast.flash:SetVertexColor(r, g, b)
	cast.run.streak:SetVertexColor(Motion.Look("selectedTrim"))
	cast.run.tip:SetVertexColor(r, g, b)
	cast.ghost:SetStatusBarColor(r, g, b, T.ghostAlpha)
end

-- the bar where LayStack hangs it, moved by dx, dy (the jolt, the drop, the fold's middle)
function CastFX.Place(cast, dx, dy)
	if cast.anchorTo then
		-- (2.1.73: or at the Designer's place -- Places.Cast)
		cast.strip:SetPoint(cast.anchorPoint or "TOP", cast.anchorTo, cast.anchorRel or "BOTTOM", (cast.anchorX or 0) + dx,
			cast.anchorY + dy)
	end
end

-- everything a moment moved put back: its place, depth and width, its colours, every light out
function CastFX.Reset(cast)
	Anim:Stop(cast.strip, "drive")
	Anim:Stop(cast.fx, "drive")
	Anim:Stop(cast.ghost, "drive")
	CastFX.Place(cast, 0, 0)
	if cast.strip.plain then
		cast.strip:SetHeight(cast.h + 2)
	end
	cast.strip:SetWidth(Width() + cast.arms)
	Paint(cast.bar, "personalCast")
	local g = S.ui.gild
	if g then
		Gilded.Tint(g.cast, nil)
	end
	cast.name:SetAlpha(1)
	cast.time:SetAlpha(1)
	cast.flash:SetAlpha(0)
	cast.run:SetAlpha(0)
	cast.ghost:SetAlpha(0)
	CastFX.Head(cast, false)
end

-- the head's light: on while a timed cast runs (its colour the warm white, or a pushback's red)
function CastFX.Head(cast, on, key)
	local head = cast.head
	if not head then
		return
	end
	head:SetAlpha(on and CastFX.On() and 0.85 or 0)
	local c = key and MelloUI.Meaning[key]
	if c then
		head.glow:SetVertexColor(c[1], c[2], c[3])
	else
		head.glow:SetVertexColor(Motion.Look("text"))
	end
end

-- the cast's share shown now (its time read plain), nil when unknown
function CastFX.Share(now)
	local total = Num(S.castTotal)
	if not (total and total > 0 and S.castStart) then
		return nil
	end
	local p = math.min(1, math.max(0, (now - S.castStart) / total))
	return S.castChannel and 1 - p or p
end

-- opening: the bar from T.unfoldFrom wide out to its width, its texts in
function CastFX.UnfoldStep(strip, p)
	local cast = S.ui.cast
	local w = Width() + cast.arms
	strip:SetWidth(T.unfoldFrom + (w - T.unfoldFrom) * p)
	cast.name:SetAlpha(p)
	cast.time:SetAlpha(p)
end

local function Seg(t, a, d)
	return math.min(1, math.max(0, (t - a) / d))
end

local function OutCubic(p)
	return 1 - (1 - p) ^ 3
end

-- landed: the flash, the light off the end, the fold to its middle as it fades
function CastFX.LandStep(_, p)
	local cast = S.ui.cast
	local t = p * (T.foldAt + T.fold)
	cast.flash:SetAlpha(1 - Seg(t, 0, T.flash))
	local q = Seg(t, 0, T.land)
	cast.run:SetPoint("CENTER", cast.strip.fill, "RIGHT", 2 + T.landRun * OutCubic(q), 0)
	cast.run:SetAlpha(0.9 * (1 - q))
	local u = OutCubic(Seg(t, T.foldAt, T.fold))
	if cast.strip.plain then
		-- (the fill folded to its middle line; the painted bracket only fades)
		local h = cast.h + (T.foldTo - cast.h) * u
		cast.strip:SetHeight(h + 2)
		CastFX.Place(cast, 0, -(cast.h - h) / 2)
	end
	cast.strip:SetAlpha(1 - u)
end

-- cut: the jolt, then the drop as it fades
function CastFX.CutStep(_, p)
	local cast = S.ui.cast
	local t = p * (T.dropAt + T.drop)
	local s = Seg(t, 0, T.jolt)
	local dx = s < 1 and math.sin(s * math.pi * 4) * T.joltX * (1 - s) or 0
	local d = Seg(t, T.dropAt, T.drop)
	CastFX.Place(cast, dx, -T.dropY * d)
	cast.strip:SetAlpha(1 - d)
end

-- pushed back: the old fill held, then faded; the head red a moment
function CastFX.PushStep(ghost, p)
	local t = p * (T.pushHold + T.pushFade)
	ghost:SetAlpha(1 - Seg(t, T.pushHold, T.pushFade))
	if t >= T.pushHold then
		CastFX.Head(S.ui.cast, S.casting, nil)
	end
end

-- an end played out: the bar away, put back for the next
function CastFX.Gone()
	local cast = S.ui and S.ui.cast
	if cast and not S.casting then
		cast.strip:Hide()
		cast.strip:SetAlpha(0)
		CastFX.Reset(cast)
	end
end

function CastFX.PushDone(ghost)
	ghost:SetAlpha(0)
end

-- a cast read again later than it was (a pushback, a channel cut short): the fill it had, held and faded
function CastFX.Push(old)
	local cast = S.ui.cast
	if not (CastFX.On() and old and cast.ghost) then
		return
	end
	cast.ghost:SetValue(old)
	cast.ghost:SetAlpha(1)
	CastFX.Head(cast, true, "combatTaken")
	Anim:Drive(cast.ghost, CastFX.PushStep, T.pushHold + T.pushFade, "linear", CastFX.PushDone)
end

-- its end played: landed, cut (the game's word for why), or the plain fade
function CastFX.Play(cast, kind, text)
	Anim:Stop(cast.strip, "drive")
	Anim:Stop(cast.strip, "alpha")
	cast.strip:SetAlpha(1)
	cast.strip:SetWidth(Width() + cast.arms)
	if kind == "cut" then
		local share = CastFX.Share(GetTime())
		Anim:StopTimer(cast.bar, share or true)
		Paint(cast.bar, "combatTaken")
		local g = S.ui.gild
		if g then
			Gilded.Tint(g.cast, "combatTaken")
		end
		cast.name:SetAlpha(1)
		-- (2.1.0, fr-13: the word part of the moment, shown with Percent And Spell Text off too; the next cast's
		-- name follows that option again)
		cast.name:SetText(text)
		cast.time:SetShown(false)
		Anim:Drive(cast.fx, CastFX.CutStep, T.dropAt + T.drop, "linear", CastFX.Gone)
	else
		Anim:StopTimer(cast.bar, not S.castChannel)
		Anim:Drive(cast.fx, CastFX.LandStep, T.foldAt + T.fold, "linear", CastFX.Gone)
	end
end

-- how a cast ended, from its event: landed (its SUCCEEDED just heard; a channel run out), cut (interrupted, failed: the
-- game's word for it), else plain
function CastFX.Kind(event, a4)
	if event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
		local word = rawget(_G, event == "UNIT_SPELLCAST_FAILED" and "FAILED" or "INTERRUPTED")
		if Secret(word) or type(word) ~= "string" or word == "" then
			word = W.Tr(event == "UNIT_SPELLCAST_FAILED" and TEXT.castFailed or TEXT.interrupted)
		end
		return "cut", word
	elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
		-- (its fourth: who interrupted it, nil when it ran out -- this client's own cast bar reads it so)
		if Secret(a4) or a4 ~= nil then
			return "cut", rawget(_G, "INTERRUPTED") or W.Tr(TEXT.interrupted)
		end
		return "land"
	elseif S.castLanded and GetTime() - S.castLanded < T.castLate then
		return "land"
	end
	return "plain"
end

local function CastIn(fresh)
	local cast = S.ui.cast
	local strip = cast.strip
	if fresh and cast.fx then
		CastFX.Reset(cast)
	end
	if not strip:IsShown() then
		strip:Show()
	end
	Anim:To(strip, "alpha", 1, T.castFade, "outQuad")
	if fresh and CastFX.On() and cast.fx then
		cast.name:SetAlpha(0)
		cast.time:SetAlpha(0)
		Anim:Drive(strip, CastFX.UnfoldStep, T.unfold, "outCubic")
	end
	Motion.LayLine()
end

-- the cast's end: `kind` landed, cut (`text` its word) or plain (the fade). Told once: a cut heard just after a plain
-- end (the game's order may be either) still turns it
local function CastOut(kind, text)
	S.casting = false
	FadePoke()
	local cast = S.ui and S.ui.cast
	if not cast then
		return
	end
	local marks = MelloUI.CastMarks
	if marks and marks.Clear then
		marks.Clear(cast.bar)
	end
	Motion.LayLine()
	kind = kind or "plain"
	local now = GetTime()
	if S.castEnd and not (kind == "cut" and S.castEnd == "plain" and now - S.castEndAt < T.castLate) then
		return
	end
	S.castEnd, S.castEndAt = kind, now
	if not cast.fx then
		Anim:To(cast.strip, "alpha", 0, T.castFade, "inQuad", HideFrame)
		return
	end
	CastFX.Head(cast, false)
	if kind ~= "plain" and CastFX.On() and cast.strip:IsShown() then
		CastFX.Play(cast, kind, text)
	else
		Anim:To(cast.strip, "alpha", 0, T.castFade, "inQuad", CastFX.Gone)
	end
end

-- a cast (or a channel: its bar runs down) shown: the spell's name, its icon and the time left, counted by the engine
-- from when it began (`from`: a cast read again after a pushback stands where its time has it)
local function CastShow(name, seconds, channel, texture, from)
	local cast = S.ui.cast
	local fresh = not S.casting
	local old = not fresh and CastFX.Share(GetTime()) or nil
	cast.name:SetText(Db().text == false and "" or name)
	-- (the seconds the engine's: shown or not with the text)
	cast.time:SetShown(Db().text ~= false and cast.timed and true or false)
	if seconds then
		Anim:Timer(cast.bar, seconds, not channel, from)
	else
		Anim:StopTimer(cast.bar, true)   -- (its times unreadable: the bar full, no seconds)
	end
	S.castStart, S.castTotal, S.castChannel = from or GetTime(), seconds, channel or nil
	local marks = MelloUI.CastMarks   -- (latency and channel ticks on this bar too: Modules/CastMarks.lua)
	if marks and marks.Lay then
		marks.Lay(cast.bar, seconds, channel, name)
	end
	S.casting, S.castEnd, S.castLanded = true, nil, nil
	Gilded.Icon(texture)
	FadePoke()
	CastIn(fresh)
	if cast.head then
		CastFX.Head(cast, seconds ~= nil)
	end
	local now = CastFX.Share(GetTime())
	if old and now and now < old - 0.01 then
		CastFX.Push(old)
	end
end

-- a cast or a channel still running (its name read, plain or secret)
local function Casting(info)
	local ok, name = pcall(info, "player")
	return ok and (Secret(name) or type(name) == "string") or false
end

local function StillCasting()
	return Casting(UnitCastingInfo) or Casting(UnitChannelInfo)
end

local function CastRead(channel)
	if not S.ui or S.preview then
		return
	end
	local info = channel and UnitChannelInfo or UnitCastingInfo
	local ok, name, _, texture, startMS, endMS = pcall(info, "player")
	if not ok or not (Secret(name) or type(name) == "string") then
		CastOut()
		return
	end
	local seconds, from
	if Secret(startMS) or Secret(endMS) then
		S.reads.cast = TEXT.secret
	elseif type(endMS) == "number" and type(startMS) == "number" then
		S.reads.cast = TEXT.plain
		from, seconds = startMS / 1000, math.max(0.05, (endMS - startMS) / 1000)
	end
	CastShow(name, seconds, channel, texture, from)
end

--------------------------------------------------------------------------------
-- The shields in parts (the user's pick B of prd_multishield, 2026-10-12: "a single shield bar which includes all of
-- the shields in the game, there are certain passives and active spells that give you a shield, also some items which
-- absorb certain damage types"; fixed for good on their fourth report, 2026-10-31: "i want this shield bar to always
-- folow the school of magic color, i always want icons on the right side, and its spliting up depending on how many
-- shields are active, with each shield type having its icon and color"): the column one band for each shield on you
-- -- a spell's, a talent's, an item's -- stacked in the order they went up, each in its school's colour
-- (ShieldSpells.lua: the client's own spell data), its icon in a stack on the column's right. Nothing hangs on a secret:
--   which are shields  each known by its aura instance: UNIT_AURA's lists while they read plain, else the client's list
--                      of your buffs (C_UnitAuras.GetUnitAuraInstanceIDs, no secret flag in the docs), else each buff
--                      by its index. Its spell read once while its aura reads plain and kept by instance for the fight
--                      (S.school, S.icon); one gone up in a fight with its aura secret is your own cast of a shield
--                      around it (UNIT_SPELLCAST_SUCCEEDED's spell ID is plain for you; its three events in any order,
--                      Parts.Settle), else a buff heard with the total's change -- the plain shield colour until its
--                      aura reads again (the fight's end); no instance told at all: your cast's own band
--                      (2.1.0, fr-19: the user's sixth report -- the cast between its aura and the total's change, or
--                      the three half a second apart, left the column the one total in the plain blue, no icon)
--   how full           the game's total (UnitGetTotalAbsorbs, secret on this client: handed to the column's bar as it
--                      is), the bands in a frame clipped to that bar's fill: the newest drains first
--   each band's share  its shield's amount where every one reads plain (AuraData.points), else an equal share
-- More than T.partMax: the first T.partMax drawn. (Until 2.0.0 a shield whose spell or amount read secret -- every
-- one in a fight -- put the column back to the game's one total in the plain blue, its icons gone.)
--------------------------------------------------------------------------------
local Parts = {}
local SPELLS = ns and ns.ShieldSpells or {}
local SCHOOL_KEY = { [0] = "personalShield", "personalShieldHoly", "personalShieldFire", "personalShieldNature",
	"personalShieldFrost", "personalShieldShadow", "personalShieldArcane" }
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"   -- (a shield whose aura told nothing yet)
local DRAW = { school = {}, icon = {}, weight = {} }   -- the bands to draw now (the live shields' or the preview's)

-- an aura of yours by its instance, asked guarded: answered, and its data (nil: gone)
function Parts.Data(id)
	local api = _G.C_UnitAuras
	local get = api and api.GetAuraDataByAuraInstanceID
	if type(get) ~= "function" then
		return false, nil
	end
	local ok, aura = pcall(get, "player", id)
	if not ok then
		return false, nil
	end
	return true, aura
end

-- a field of an aura's data as the game handed it (plain or secret); a table that refuses an index: nil
function Parts.Field(aura, key)
	return aura[key]
end

function Parts.Read(aura, key)
	local ok, v = pcall(Parts.Field, aura, key)
	if ok then
		return v
	end
	return nil
end

-- whether a buff of yours passes the client's filter (C_UnitAuras.IsAuraFilteredOutByInstanceID, its answer plain:
-- "HELPFUL" not harmful, "HELPFUL|PLAYER" cast by you): true, false, or nil (not told)
function Parts.Is(id, filter)
	local api = _G.C_UnitAuras
	local fn = api and api.IsAuraFilteredOutByInstanceID
	if type(fn) ~= "function" then
		return nil
	end
	local ok, out = pcall(fn, "player", id, filter)
	if ok and not Secret(out) and type(out) == "boolean" then
		return not out
	end
	return nil
end

-- a spell's icon (a plain spell ID: plain)
function Parts.SpellIcon(spell)
	local get = (_G.C_Spell and _G.C_Spell.GetSpellTexture) or rawget(_G, "GetSpellTexture")
	if type(get) ~= "function" then
		return nil
	end
	local ok, tex = pcall(get, spell)
	return ok and tex or nil
end

-- its amount, where it reads plain and above 0 (the band's share), else nil
function Parts.Share(points, code)
	if Secret(points) or type(points) ~= "table" then
		return nil
	end
	local v = Parts.Read(points, math.floor(code / 10))
	if Secret(v) or type(v) ~= "number" or v <= 0 then
		return nil
	end
	return v
end

-- a shield of yours kept by its instance: its school (0..6; -1 not known yet), its icon (plain or secret), its share,
-- its spell where known; `guess`: told by what came around it (your cast, the total's change), not by its own aura --
-- read again when that reads (the fight's end)
function Parts.Keep(id, school, icon, share, now, guess, spell)
	if S.school[id] == nil then
		S.shieldIDs[#S.shieldIDs + 1] = id
		S.learnedAt = now
	end
	S.school[id], S.icon[id], S.weight[id], S.spell[id] = school, icon, share, spell
	S.guess[id] = guess or nil
	S.fresh[id], S.notShield[id] = nil, nil
	if school ~= -1 then
		S.born[id] = nil
	end
end

-- an instance no longer a shield of yours (its aura gone, or read plain and not one)
function Parts.Drop(id)
	for j = #S.shieldIDs, 1, -1 do
		if S.shieldIDs[j] == id then
			table.remove(S.shieldIDs, j)
		end
	end
	S.school[id], S.icon[id], S.weight[id], S.spell[id], S.guess[id], S.born[id] = nil, nil, nil, nil, nil, nil
end

-- an aura of yours gone: off every list
function Parts.Gone(id, now)
	if S.school[id] ~= nil then
		Parts.Drop(id)
		S.shieldGoneAt = now
	end
	S.notShield[id], S.fresh[id], S.seen[id], S.born[id] = nil, nil, nil, nil
	S.goneAt = now
end

-- everything known forgotten (the display off, the column switched off)
function Parts.Forget()
	wipe(S.shieldIDs)
	wipe(S.school)
	wipe(S.icon)
	wipe(S.weight)
	wipe(S.spell)
	wipe(S.guess)
	wipe(S.notShield)
	wipe(S.seen)
	wipe(S.fresh)
	wipe(S.born)
	S.castSpell, S.listless, S.removedAt = nil, false, 0
end

-- a buff of yours told by its data as the game handed it (UNIT_AURA's, or asked by instance): its spell read plain --
-- a shield by the client's own spell data, or not one. -> true: a shield, false: not one, nil: not told (its data
-- secret, nil, or a table that refuses an index; what came around it tells: Parts.Settle)
function Parts.Learn(id, aura, now)
	if type(aura) ~= "table" or Secret(aura) then
		return nil
	end
	local spell = Parts.Read(aura, "spellId")
	if Secret(spell) or spell == nil then
		return nil
	end
	local code = SPELLS[spell]
	if not code then
		if S.school[id] ~= nil then
			Parts.Drop(id)   -- (taken for a shield in a fight, read now: not one)
		end
		S.notShield[id], S.fresh[id], S.born[id] = true, nil, nil
		return false
	end
	local icon = Parts.Read(aura, "icon")
	if not Secret(icon) and icon == nil then
		icon = Parts.SpellIcon(spell)
	end
	Parts.Keep(id, code % 10, icon, Parts.Share(Parts.Read(aura, "points"), code), now, false, spell)
	return true
end

-- its icon as the game handed it (plain or secret), where its data reads at all
function Parts.IconOf(aura)
	if type(aura) == "table" and not Secret(aura) then
		return Parts.Read(aura, "icon")
	end
	return nil
end

-- a new buff of yours not told (its data secret): kept a moment for what comes around it (Parts.Settle)
function Parts.Fresh(id, now)
	S.fresh[id] = S.fresh[id] or now
	S.born[id] = S.born[id] or now
end

-- (no instance told at all: the client's list and UNIT_AURA's lists secret, no instance read by index) your cast of a
-- shield that changed the total stands in as its band, by a made-up instance below 0; the same school again: that
-- band (a recast). Taken at the next update that takes a buff with the total's change (Parts.Settle), the fight's end
-- (the list read again) or the column's break
function Parts.Stand(spell, now)
	local school = SPELLS[spell] % 10
	for _, id in ipairs(S.shieldIDs) do
		if id < 0 and S.school[id] == school then
			return
		end
	end
	S.pseudo = S.pseudo - 1
	Parts.Keep(S.pseudo, school, Parts.SpellIcon(spell), nil, now, true, spell)
	Note("cast: its band stood in (no instance told)")
end

-- your buffs not told, matched with what came around them in ANY order (the user's sixth report, 2026-11-01: "when i
-- place a shield onto myself in combat, the colour turns blue and there is no spell icon" -- the cast heard between
-- its aura and the total's change, or the three half a second apart, never met: the plain blue, no icon):
--   your cast of a shield (T.castLink either side) and a buff of yours that came with the total's change (or in the
--   place of a shield of yours gone: a recast) -> that buff its shield, the cast's school and icon; one taken with its
--   school not known gets them the same way; one the client's filter says another cast (HELPFUL|PLAYER) never
--   the total's change alone (T.recent either side) -> a shield of unknown school: the plain colour, the aura's own
--   icon (another's shield, an item's proc), read again at the fight's end
--   no instance told at all: the cast's own band (Parts.Stand); an update taking a buff with the total's change takes
--   the oldest of those
-- -> whether the shields known changed
function Parts.Settle(now)
	local changed = false
	local spell = S.castSpell
	if spell and now - S.castAt > T.castLink then
		spell, S.castSpell = nil, nil
	end
	if spell then
		local best, bestGap, bestMine
		for id, born in pairs(S.born) do
			local gap = math.abs(born - S.castAt)
			local pending = S.fresh[id] ~= nil
			local tied = not pending or math.abs(S.absorbAt - born) <= T.castLink
				or math.abs(S.shieldGoneAt - born) <= T.castLink
			if gap <= T.castLink and tied and (pending or S.school[id] == -1) then
				local mine = Parts.Is(id, "HELPFUL|PLAYER")
				if mine ~= false then
					mine = mine == true
					if not best or (mine and not bestMine)
							or (mine == bestMine and (gap < bestGap or (gap == bestGap and id > best))) then
						best, bestGap, bestMine = id, gap, mine
					end
				end
			end
		end
		if best then
			S.castSpell = nil
			Parts.Keep(best, SPELLS[spell] % 10, Parts.SpellIcon(spell), nil, now, true, spell)
			Note("cast: its shield told by it")
			changed = true
		elseif S.listless and math.abs(S.absorbAt - S.castAt) <= T.castLink then
			S.castSpell = nil
			Parts.Stand(spell, now)
			changed = true
		end
	end
	for id, born in pairs(S.fresh) do
		if math.abs(S.absorbAt - born) <= T.recent then
			local _, aura = Parts.Data(id)
			Parts.Keep(id, -1, Parts.IconOf(aura), nil, now, true)
			Note("a buff with the total's change: a shield, its school not known")
			changed = true
		elseif now - born > T.castLink then
			S.fresh[id], S.born[id] = nil, nil
		end
	end
	for id, born in pairs(S.born) do
		if not S.fresh[id] and now - born > T.castLink then
			S.born[id] = nil
		end
	end
	if S.listless and S.removedAt > 0 and math.abs(S.removedAt - S.absorbAt) <= T.recent then
		S.removedAt = 0
		for _, id in ipairs(S.shieldIDs) do
			if id < 0 then
				Parts.Drop(id)
				S.goneAt, S.shieldGoneAt = now, now
				Note("a buff taken with the total's change: a stood-in band gone")
				changed = true
				break
			end
		end
	end
	return changed
end

-- whether a buff of yours came in this very update, not told yet (a recast's new instance: the last shield's going
-- waits for what tells it)
function Parts.Waiting(now)
	for _, born in pairs(S.fresh) do
		if born == now then
			return true
		end
	end
	return false
end

-- whether an aura update took something (its removed list there, plain or secret: never read)
function Parts.Took(info)
	if Secret(info) or type(info) ~= "table" then
		return false
	end
	local removed = Parts.Read(info, "removedAuraInstanceIDs")
	return Secret(removed) or type(removed) == "table"
end

-- an aura update's lists read, where they read plain (in a fight they come as secret tables -- type() calls them a
-- table, only ipairs refuses -- and a full update has none). -> whether they were read
function Parts.News(info, now)
	if Secret(info) or type(info) ~= "table" then
		return false
	end
	local full = info.isFullUpdate
	if Secret(full) or full then
		return false
	end
	local added, removed, updated = info.addedAuras, info.removedAuraInstanceIDs, info.updatedAuraInstanceIDs
	if Secret(added) or Secret(removed) or Secret(updated) then
		return false
	end
	if type(removed) == "table" then
		for _, r in ipairs(removed) do
			if not Secret(r) then
				Parts.Gone(r, now)
			end
		end
	end
	if type(added) == "table" then
		for _, aura in ipairs(added) do
			local id, harmful
			if type(aura) == "table" and not Secret(aura) then
				id, harmful = Parts.Read(aura, "auraInstanceID"), Parts.Read(aura, "isHarmful")
			end
			if not Secret(id) and type(id) == "number" then
				-- (the harmful ones left out: Weakened Soul comes with Power Word: Shield; its flag read secret in a
				-- fight, the client's filter asked)
				if Secret(harmful) or harmful == nil then
					harmful = Parts.Is(id, "HELPFUL") == false
				end
				if harmful ~= true then
					S.seen[id] = true
					if Parts.Learn(id, aura, now) == nil and S.school[id] == nil then
						Parts.Fresh(id, now)
					end
				end
			end
		end
	end
	if type(updated) == "table" then
		for _, id in ipairs(updated) do
			if not Secret(id) and S.school[id] ~= nil then
				local ok, aura = Parts.Data(id)
				if ok and (Secret(aura) or aura ~= nil) then
					Parts.Learn(id, aura, now)   -- (its amount changed: its share; a shield in a fight read now)
				end
			end
		end
	end
	return true
end

-- the instances of a list the client handed, the plain ones, into S.listNow (a list whose contents are secret
-- refuses its length or an index: the caller's pcall)
function Parts.Copy(ids)
	local out = S.listNow
	for i = 1, #ids do
		local id = ids[i]
		if not Secret(id) and type(id) == "number" then
			out[#out + 1] = id
		end
	end
end

-- your buffs' instances as the client lists them now, into S.listNow: its list of your buffs
-- (C_UnitAuras.GetUnitAuraInstanceIDs, no secret flag in the client's docs), else each buff's instance by its index
-- (C_UnitAuras.GetAuraDataByIndex) where its ID reads plain. -> "list", "index", or nil (none told)
function Parts.List()
	local api = _G.C_UnitAuras
	local out = S.listNow
	wipe(out)
	local list = api and api.GetUnitAuraInstanceIDs
	if type(list) == "function" then
		local ok, ids = pcall(list, "player", "HELPFUL")
		if ok and not Secret(ids) and type(ids) == "table" and pcall(Parts.Copy, ids) then
			return "list"
		end
		wipe(out)
	end
	local get = api and api.GetAuraDataByIndex
	if type(get) ~= "function" then
		return nil
	end
	for i = 1, 255 do
		local ok, aura = pcall(get, "player", i, "HELPFUL")
		if not ok or Secret(aura) then
			wipe(out)
			return nil
		end
		if aura == nil then
			return "index"
		end
		local id = type(aura) == "table" and Parts.Read(aura, "auraInstanceID") or nil
		if Secret(id) or type(id) ~= "number" then
			wipe(out)
			return nil
		end
		out[#out + 1] = id
	end
	return "index"
end

-- your buffs as the client lists them now: the new ones told (or kept for what comes around them), the ones gone off
-- every list, the ones told by what came around them read again; `reread` (a /reload, a new zone): the ones not told
-- are your buffs from before, never new. -> how the list was read ("list", "index"), or nil
function Parts.Scan(now, reread)
	local how = Parts.List()
	if not how then
		return nil
	end
	local ids = S.listNow
	local here, before = S.seenNow, S.seen
	wipe(here)
	for i = 1, #ids do
		local id = ids[i]
		here[id] = true
		local school = S.school[id]
		if (school == nil and not S.notShield[id]) or S.guess[id] then
			local okD, aura = Parts.Data(id)
			local told
			if okD then
				told = Parts.Learn(id, aura, now)
			end
			if told == nil and school == nil and not before[id] and not reread then
				Parts.Fresh(id, now)
			end
		end
	end
	for id in pairs(before) do
		if not here[id] then
			S.goneAt = now
		end
	end
	for j = #S.shieldIDs, 1, -1 do
		local id = S.shieldIDs[j]
		if not here[id] then
			Parts.Drop(id)
			S.goneAt, S.shieldGoneAt = now, now
		end
	end
	for id in pairs(S.notShield) do
		if not here[id] then
			S.notShield[id] = nil
		end
	end
	for id in pairs(S.fresh) do
		if not here[id] then
			S.fresh[id], S.born[id] = nil, nil
		end
	end
	S.seen, S.seenNow = here, before   -- (the two kept and swapped: no table made)
	return how
end

-- (a full update with no list to read) the shields no longer on taken off (one that cannot be told: kept; a band
-- stood in for a cast: kept)
function Parts.Prune(now)
	for j = #S.shieldIDs, 1, -1 do
		local id = S.shieldIDs[j]
		if id > 0 then
			local ok, aura = Parts.Data(id)
			if ok and not Secret(aura) and aura == nil then
				Parts.Gone(id, now)
			end
		end
	end
end

-- (/mello shield) the shield's events, the last S.log.size of them, kept in place (nothing made per event): when,
-- which, what it held (a spell, how the auras were read, the total plain or secret), and your shields known and not
-- known after it
function Parts.Log(kind, arg)
	local L = S.log
	local i = L.pos % L.size + 1
	L.pos = i
	if L.n < L.size then
		L.n = L.n + 1
	end
	local known, unknown = 0, 0
	for _, id in ipairs(S.shieldIDs) do
		if S.school[id] == -1 then
			unknown = unknown + 1
		else
			known = known + 1
		end
	end
	L.at[i], L.kind[i], L.arg[i], L.known[i], L.unknown[i] = GetTime(), kind, arg, known, unknown
end

-- band i and its icon, made the first time a shield needs them and kept: the bands in a frame on the column's fill,
-- clipped to the column's bar's fill (the game's total, secret or not: the engine draws how full); each icon in the
-- stack on the column's right. The bands over the column's rim (Gilded.Rim, col.bar's level + 3) and whatever a skin
-- lays in its place, under the crack (+ 6): the Default skin's rim is the game's tooltip border on the rim's rect, its
-- edges deeper than the rail, and over a fill only T.colW wide it dimmed every band to about half (the user's olive,
-- 2026-10-31); a rim never covers a shield's colour
function Parts.Get(i)
	local col = S.ui.column
	if not col.parts then
		col.parts = {}
		local clip = CreateFrame("Frame", nil, col.strip.fill)
		clip:SetClipsChildren(true)
		clip:SetFrameLevel(col.bar:GetFrameLevel() + 5)
		col.bands = clip
		Parts.Anchor(col)
	end
	local p = col.parts[i]
	if p then
		return p
	end
	local band = col.bands:CreateTexture(nil, "ARTWORK")
	band:SetTexture(W.BarFill("personal"))
	band:Hide()
	local icon = W.RoundIcon(col.clip or col.float, T.partIcon, nil)   -- (in the presence's clip: gone at a 0)
	icon:EnableMouse(false)   -- (the pointer passes through the display to the world)
	icon:SetKit(W.KitFor("unitframes"))   -- (0.25.0: MelloUI's ring unless Oldschool dresses the frames)
	icon:SetPoint("BOTTOMLEFT", col.strip, "BOTTOMRIGHT", T.partGap,
		col.strip.insets[4] + (i - 1) * (T.partIcon + T.partGap))
	icon:Hide()
	p = { band = band, icon = icon, key = "personalShield" }
	col.parts[i] = p
	return p
end

-- the bands' clip on the column's bar's fill (again after its texture is set: the Bar Texture switched)
function Parts.Anchor(col)
	local clip = col.bands
	if clip then
		local fill = col.bar:GetStatusBarTexture()
		clip:ClearAllPoints()
		clip:SetPoint("TOPLEFT", fill, "TOPLEFT")
		clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
	end
end

-- a band in its school's colour (MelloUI.Meaning by its own key: a repaint never changes its school)
function Parts.PaintOne(p)
	local c = MelloUI.Meaning[p.key] or MelloUI.Meaning.personalShield
	p.band:SetVertexColor(c[1], c[2], c[3])
end

-- (the bus's 'palette', Motion.Paint) every band again by its own school's key
function Parts.Paint()
	local col = S.ui and S.ui.column
	if col and col.parts then
		for _, p in ipairs(col.parts) do
			Parts.PaintOne(p)
		end
	end
end

-- (the Bar Texture switched) the bands' fill
function Parts.Fill(texture)
	local col = S.ui and S.ui.column
	if col and col.parts then
		Parts.Anchor(col)
		for _, p in ipairs(col.parts) do
			p.band:SetTexture(texture)
		end
	end
end

-- an icon in the stack: a plain one through the ring's own picture (round, sharp: MelloUI.Icons), a secret one handed
-- to the picture as it is (the ring's own logic reads it)
function Parts.Icon(p, icon)
	local b = p.icon
	if not Secret(icon) and icon == nil then
		icon = UNKNOWN_ICON
	end
	if Secret(icon) then
		b.texture = nil   -- (a skin switch puts no old picture back)
		b.secretPic = true
		pcall(b.icon.SetTexture, b.icon, icon)
	elseif b.secretPic or b.texture ~= icon then
		b.secretPic = nil
		if not pcall(b.SetIcon, b, icon) then
			pcall(b.icon.SetTexture, b.icon, icon)
		end
	end
	b:Show()
end

-- the live shields, the first T.partMax, into DRAW. -> how many
function Parts.FromLive()
	local n = 0
	for _, id in ipairs(S.shieldIDs) do
		if n >= T.partMax then
			break
		end
		n = n + 1
		DRAW.school[n], DRAW.icon[n], DRAW.weight[n] = S.school[id], S.icon[id], S.weight[id]
	end
	return n
end

-- (the preview) its made-up shields into DRAW: [spell, amount]. -> how many
function Parts.FromSample()
	local list = S.previewParts
	local n = 0
	if not list then
		return 0
	end
	for _, part in ipairs(list) do
		if n >= T.partMax then
			break
		end
		n = n + 1
		local code = SPELLS[part[1]] or 0
		DRAW.school[n], DRAW.icon[n], DRAW.weight[n] = code % 10, Parts.SpellIcon(part[1]), part[2]
	end
	return n
end

-- n bands up the column from DRAW: each its share of the column (every amount plain: by amount, else equal), its
-- school's colour, its icon; the rest put away. The column's own bar shows only with no band (a total with no shield
-- of yours told: the plain shield colour)
function Parts.Lay(col, n)
	local sum, all = 0, true
	for i = 1, n do
		local w = DRAW.weight[i]
		if w then
			sum = sum + w
		else
			all = false
		end
	end
	local h, y = T.colH, 0
	local fill = col.strip.fill
	for i = 1, n do
		local p = Parts.Get(i)
		local share = (all and sum > 0) and DRAW.weight[i] / sum or 1 / n
		local top = i == n and h or y + h * share
		local band = p.band
		band:ClearAllPoints()
		band:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 0, y)
		band:SetPoint("TOPRIGHT", fill, "BOTTOMRIGHT", 0, top)
		band:SetTexCoord(0, 1, 1 - top / h, 1 - y / h)
		p.key = SCHOOL_KEY[DRAW.school[i]] or "personalShield"
		Parts.PaintOne(p)
		band:Show()
		Parts.Icon(p, DRAW.icon[i])
		y = top
	end
	if col.parts then
		for i = n + 1, #col.parts do
			col.parts[i].band:Hide()
			col.parts[i].icon:Hide()
		end
	end
	S.partsOn = n > 0
	col.bar:SetAlpha(S.partsOn and 0 or 1)
end

-- the column in bands (each shield its own) or its own bar: drawn again at each rise, hit and aura update
function Parts.Update()
	local col = S.ui and S.ui.column
	if not col then
		return
	end
	local n = 0
	if S.shieldOn and Db().shield ~= false then
		n = S.preview and Parts.FromSample() or Parts.FromLive()
	end
	Parts.Lay(col, n)
end

--------------------------------------------------------------------------------
-- The shield column
--------------------------------------------------------------------------------

-- its light (MelloUI.FrameFX, the "shield" look), at its events: a = applied, x = hit, l = low, k = broken. On the
-- column's fill, the bar itself (the strip's rect reaches far past the painted bracket: the light started under the
-- bar, the user's screenshot of 2026-10-12), its room past it in the column's own units, at the column's scale
local spillNow = {}
local function Light(kind)
	local col = S.ui and S.ui.column
	local F = MelloUI.Fader
	if F and F.Shown and not F:Shown("personal") then
		return   -- (the display faded by the Fader: no light round a column nobody sees)
	end
	if col and FX and FX.ShowOn and Db().shield ~= false then
		local fill = col.strip.fill
		local k = (Num(fill:GetEffectiveScale()) or 1) / (Num(UIParent:GetEffectiveScale()) or 1)
		spillNow[1], spillNow[2] = T.spill[1] * k, T.spill[2] * k
		FX.ShowOn(fill, "shield", kind, spillNow)
	end
end

local function ColumnIn()
	local h = S.ui.column.holder
	if Db().shield == false then
		h:SetAlpha(0)
		return
	end
	Anim:To(h, "alpha", 1, T.columnFade, "outQuad")
end

local function ColumnOut()
	if S.shieldOn then
		return
	end
	Anim:To(S.ui.column.holder, "alpha", 0, T.breakFade, "inQuad")
end

function Shield.Low(on)
	if S.low == on then
		return
	end
	S.low = on
	Paint(S.ui.column.bar, on and "personalShieldLow" or "personalShield")
	if on then
		Light("l")
	end
end

-- the total under the column: always, whatever Percent And Spell Text (the user, 2026-10-31: "does not say the absorb
-- amount on the bottom" -- their texts off hid it); a secret too, the font string takes it (never compared); a read
-- the font string refuses: nothing, the column's story goes on
local function Amount(amount)
	local fs = S.ui.column.amount
	if amount == nil or not pcall(fs.SetFormattedText, fs, "%.0f", amount) then
		fs:SetText("")
	end
end

-- up (or up again above what it was): the fill rising from empty to the whole of it, the light round the column
function Shield.Apply(amount)
	local col = S.ui.column
	S.shieldOn, S.max, S.value = true, amount, amount
	col.presence:SetValue(amount)
	col.bar:SetMinMaxValues(0, amount)
	col.loss:SetMinMaxValues(0, amount)
	col.loss:SetValue(0)
	col.bar:SetValue(0)
	col.bar:SetValue(amount, EASE)
	Amount(amount)
	Shield.Low(false)
	ColumnIn()
	Light("a")
	Parts.Update()
end

local function LossDrain()
	local col = S.ui and S.ui.column
	if col and S.shieldOn then
		col.loss:SetValue(S.value, EASE)
	end
end

-- a hit: the fill down to what is left, the part lost held pale a moment and drained after it; low under T.low of
-- the whole (a plain amount only)
function Shield.Hit(amount)
	local col = S.ui.column
	col.presence:SetValue(amount)
	col.loss:SetValue(S.value)
	col.bar:SetValue(amount, EASE)
	S.value = amount
	Amount(amount)
	Light("x")
	C_Timer.After(T.lossDelay, LossDrain)
	local max, now = Num(S.max), Num(amount)
	if max and now and max > 0 then
		Shield.Low(now / max < T.low)
	end
	Parts.Update()
end

-- broken (or run out): the shards, the column emptied, held a moment, faded out (the shields' auras go with their own
-- updates)
function Shield.Break()
	local col = S.ui.column
	S.shieldOn, S.brokeAt = false, GetTime()
	Shield.Low(false)
	col.bar:SetValue(0, EASE)
	col.loss:SetValue(0, EASE)
	Amount(nil)
	Light("k")
	Motion.Crack()
	C_Timer.After(T.breakHold, ColumnOut)
	Parts.Update()
end

-- your cast landed (UNIT_SPELLCAST_SUCCEEDED, its spell ID plain for you): one the client's data names a shield given to
-- the buff of yours it puts on you, whichever of its three events comes first (Parts.Settle: its aura heard before it,
-- or the total's change, or both)
function Shield.Cast(spell)
	if Db().shield == false then
		return
	end
	if not SPELLS[spell] then
		Parts.Log("UNIT_SPELLCAST_SUCCEEDED", spell)   -- (/mello shield: every cast of yours, a shield's or not)
		return
	end
	local now = GetTime()
	S.castSpell, S.castAt = spell, now
	local changed = Parts.Settle(now)
	Parts.Log("UNIT_SPELLCAST_SUCCEEDED", spell)
	if changed and S.shieldOn and not S.preview then
		Parts.Update()
	end
end

-- (the fight over: auras read plain again) your buffs read again a moment after (the restriction ends just after the
-- fight does): a shield taken in it with its school not known gets it, one up since a /reload in it is known
function Shield.FightOver()
	if S.shieldOn or #S.shieldIDs > 0 then
		C_Timer.After(T.reread, Shield.Reread)
	end
end

function Shield.Reread()
	if On() and S.ui then
		Shield.Aura(nil)
	end
end

-- the total absorb changed: a plain amount tells it all, a secret one is read from the auras around it
function Shield.Changed()
	if not S.ui then
		return
	end
	local ok, amount = pcall(UnitGetTotalAbsorbs, "player")
	if not ok then
		return
	end
	local now = GetTime()
	S.absorbAt, S.lastAmount = now, amount
	if Db().shield ~= false then
		Parts.Settle(now)   -- (a buff heard around it, its data secret: a shield; your cast of one tells which)
	end
	Parts.Log("UNIT_ABSORB_AMOUNT_CHANGED", (Secret(amount) or type(amount) ~= "number") and TEXT.secret or amount)
	if S.preview then
		return
	end
	-- (the column's presence: the amount itself, secret or not -- the engine hides the column at 0)
	if Usable(amount) then
		S.ui.column.presence:SetValue(amount)
	end
	if not Secret(amount) then
		if type(amount) ~= "number" then
			return
		end
		S.reads.shield = TEXT.plain
		local max, value = Num(S.max), Num(S.value)
		if amount <= 0 then
			if S.shieldOn then
				Note("plain: broken")
				Shield.Break()
			end
		elseif not S.shieldOn or (max and amount > max) or (value and amount > value) then
			Note("plain: applied")
			S.lastKind = "apply"
			Shield.Apply(amount)
		elseif value and amount < value then
			Note("plain: hit")
			S.lastKind = "hit"
			Shield.Hit(amount)
		end
		return
	end
	S.reads.shield = TEXT.secret
	-- (with shields of yours known, their going is the break: Shield.Aura)
	if S.shieldOn and #S.shieldIDs == 0 and now - S.goneAt <= T.recent then
		Note("secret: broken (an aura taken with it)")
		S.lastKind = "break"
		Shield.Break()
	elseif not S.shieldOn and #S.shieldIDs == 0 and S.lastKind == "break" and now - S.brokeAt <= T.recent then
		-- (2.1.0, fr-19: the last shield's aura heard going first, then the total down to its 0: that change is the
		-- break's own -- the column came up again as the one total, the plain blue)
		Note("secret: the break's own change")
	elseif not S.shieldOn or now - S.learnedAt <= T.recent then
		Note("secret: applied")
		S.lastKind = "apply"
		Shield.Apply(amount)
	else
		Note("secret: hit")
		S.lastKind = "hit"
		Shield.Hit(amount)
	end
end

-- the auras changed: your shields known again (the update's lists, else the client's list, else each buff by its
-- index; none of them told: S.listless); the buffs not told matched with what came around them (Parts.Settle); the
-- last of them gone, broken; one come just after a change read as a hit, an application after all
function Shield.Aura(info)
	if Db().shield == false then
		return
	end
	local now = GetTime()
	local had = #S.shieldIDs
	local ok, read = pcall(Parts.News, info, now)
	local how = (ok and read) and "lists" or nil
	if not how then
		local okS, scanned = pcall(Parts.Scan, now)
		how = okS and scanned or nil
		if not how then
			pcall(Parts.Prune, now)
			if Parts.Took(info) then
				S.removedAt = now
			end
		end
	end
	S.listless, S.lastRead = not how, how or "none"
	Parts.Settle(now)
	Parts.Log("UNIT_AURA", S.lastRead)
	if not S.ui or S.preview then
		return
	end
	-- (the user's video, 2026-10-12: a shield broken before its time stayed up) the last of them gone: broken; one of
	-- several (a second shield still holding): the column stays, the bands laid again. A buff of yours come in the same
	-- update, not told yet (a recast's new instance): the total's change or your cast tells (Shield.Changed breaks it
	-- when neither makes it a shield)
	if S.shieldOn and had > 0 and #S.shieldIDs == 0 then
		if Parts.Waiting(now) then
			Note("the last gone, a new buff with it: waited")
			return
		end
		Note("broken (its own auras gone)")
		S.lastKind = "break"
		Shield.Break()
		return
	end
	local recent = now - S.absorbAt <= T.recent
	if S.learnedAt == now and S.lastKind == "hit" and recent and S.reads.shield == TEXT.secret then
		Note("secret: applied (an aura added just after)")
		S.lastKind = "apply"
		Shield.Apply(S.lastAmount)
		return
	end
	if S.shieldOn and had == 0 and S.goneAt == now and S.lastKind == "hit" and recent
			and S.reads.shield == TEXT.secret then
		Note("secret: broken (an aura taken just after)")
		S.lastKind = "break"
		Shield.Break()
		return
	end
	if S.shieldOn then
		Parts.Update()   -- (one went or came, or its amount changed: the bands laid again)
	end
end

-- (Refresh: the login, a /reload, a new zone, the preview's end, a setting) your shields read again from the client's
-- list; a total up with shields of yours on: the column up at once (the total itself, secret or not)
function Shield.Refresh()
	if Db().shield == false then
		return
	end
	local now = GetTime()
	local had = #S.shieldIDs
	pcall(Parts.Scan, now, true)
	Parts.Log("refresh", nil)
	local ok, amount = pcall(UnitGetTotalAbsorbs, "player")
	if not ok then
		return
	end
	if not Secret(amount) then
		if type(amount) ~= "number" then
			return
		end
		-- (read again: a shield already up kept as it is, one gone meanwhile broken)
		if amount > 0 and not S.shieldOn then
			Shield.Apply(amount)
		elseif amount <= 0 and S.shieldOn then
			Shield.Break()
		elseif S.shieldOn then
			Parts.Update()
		end
		return
	end
	S.reads.shield = TEXT.secret
	if #S.shieldIDs > 0 and not S.shieldOn then
		Note("secret: shields on, read again")
		Shield.Apply(amount)
	elseif S.shieldOn and had > 0 and #S.shieldIDs == 0 then
		Shield.Break()
	elseif S.shieldOn then
		Amount(amount)
		Parts.Update()
	end
	-- (secret with none of yours known: whether one is up cannot be told until it changes; the column waits for that)
end

-- the column put away; `keep`: what is known of your shields kept (the preview over a live one)
local function ShieldOff(keep)
	S.shieldOn, S.low, S.max, S.value = false, false, nil, nil
	if not keep then
		Parts.Forget()
	end
	local col = S.ui and S.ui.column
	if col then
		col.presence:SetValue(0)
		Anim:Stop(col.holder, "alpha")
		col.holder:SetAlpha(0)
		col.bar:SetValue(0)
		col.loss:SetValue(0)
		col.amount:SetText("")
		Paint(col.bar, "personalShield")
		Parts.Update()
	end
end

--------------------------------------------------------------------------------
-- Where it stands: Edit Layout's place, moved with the camera's zoom and lifted by the hop
--------------------------------------------------------------------------------

-- Follow Camera Zoom (the user, 2026-10-12: "place them more under the feet of the character and adjust with the
-- zoom, i dont want them covering my character model"). The camera looks at the character from the screen's middle:
-- the further it pulls back, the closer every point of the character comes to that middle, as zoomRef / zoom. Each
-- holder's own point (the bars' top middle, under the feet; the column's left middle, beside the body) is scaled so
-- about the screen's middle from where Edit Layout put it; zoomRef is the zoom it was placed at (noted when Edit
-- Layout closes with it moved; the first start's otherwise). The zoom read plainly (GetCameraZoom; anything else: no
-- following), and followed only while it moves (the zoom keys' post-hooks), never polled
local Zoom = { last = nil, still = 0, time = 0, following = false }

function Zoom.Read()
	local get = rawget(_G, "GetCameraZoom")
	if type(get) ~= "function" then
		return nil
	end
	local ok, z = pcall(get)
	if ok and not Secret(z) and type(z) == "number" then
		return z
	end
	return nil
end

function Zoom.Factor()
	if S.editing or Db().zoom == false then
		return 1
	end
	local z, ref = Zoom.Read(), Num(Db().zoomRef)
	if not (z and ref and ref > 0) then
		return 1
	end
	return math.max(T.zoomMin, math.min(T.zoomMax, ref / math.max(z, T.zoomNear)))
end

-- a holder's float moved by its point's share of the scaling (px, py: the point less the screen's middle, in screen
-- pixels) and the hop
local function Shift(holder, float, px, py, k, hop)
	local s = holder:GetEffectiveScale()
	local dx, dy = px * (k - 1) / s, py * (k - 1) / s + hop
	float:ClearAllPoints()
	float:SetPoint("TOPLEFT", holder, "TOPLEFT", dx, dy)
	float:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", dx, dy)
end

local function Place()
	local ui = S.ui
	if not ui then
		return
	end
	-- (the float's lift: the hop, a heavy blow's dip, the settle's drop -- Motion)
	local k, hop = Zoom.Factor(), (S.hopY or 0) + (S.dipY or 0) + (S.settleY or 0)
	-- (2.1.53: the character's place is the middle of the game's screen -- MelloUI:PlayArea)
	local us = UIParent:GetEffectiveScale()
	local al, ab, aw, ah = MelloUI:PlayArea()
	local mx, my = (al + aw / 2) * us, (ab + ah / 2) * us
	local h = ui.holder
	local hs = h:GetEffectiveScale()
	local l, r, t = h:GetLeft(), h:GetRight(), h:GetTop()
	if l and r and t then
		Shift(h, ui.float, (l + r) / 2 * hs - mx, t * hs - my, k, hop)
	end
	local c = ui.column.holder
	local cs = c:GetEffectiveScale()
	local cl, cb, ct = c:GetLeft(), c:GetBottom(), c:GetTop()
	if cl and cb and ct then
		Shift(c, ui.column.float, cl * cs - mx, (cb + ct) / 2 * cs - my, k, hop)
	end
	Click.Lay()
end

--------------------------------------------------------------------------------
-- Click-casting on the display (2.1.21; the user, 2026-11-08: "Addon Clique does not work with MelloUI Unitframes,
-- ... Personal Nameplates, fix that"): while a click-cast addon is there (MelloUI:ClickCastOn), a secure unit button
-- of yours over the health and power bars, offered to it (MelloUI:ClickCast) -- a click on them works as on your
-- player frame; without one the display lets the pointer through to the world as before. The button is never tied to
-- the display's frames: their float moves in a fight (the zoom, the hop, the settle), and a frame a secure one is
-- anchored to may not move then. It is UIParent's, laid over the bars out of a fight only (each Place, a fight's
-- end), as tall as the bars' settled rest and their place in a fight together; hidden while Edit Layout is open.
-- (2.1.68) Click Through on: the button takes no mouse (MelloUI:ClickThrough, out of a fight), so the pointer passes
-- through to the world again and the click-cast addon's bindings on it never fire; off: it takes clicks again
--------------------------------------------------------------------------------

-- Click Through's wish handed to the button: only once it was let through, so a button never let through is never
-- touched
function Click.Through()
	local b, on = Click.button, Db().clickThrough == true
	if b and (on or Click.through) then
		Click.through = on
		MelloUI:ClickThrough(b, on)
	end
end

function Click.Make()
	if Click.button or InCombatLockdown() or not MelloUI:ClickCastOn() then
		return Click.button
	end
	local b = CreateFrame("Button", "MelloUIPersonalDisplayClick", UIParent, "SecureUnitButtonTemplate")
	b:SetAttribute("unit", "player")
	b:SetAttribute("*type1", "target")
	b:SetAttribute("*type2", "togglemenu")
	b:RegisterForClicks("AnyUp")
	b:Hide()
	MelloUI:ClickCast(b)
	Click.button = b
	return b
end

function Click.Lay()
	local b, ui = Click.button, S.ui
	if not (b and ui) or InCombatLockdown() then
		return
	end
	local top, low = ui.health.strip, ui.power.strip
	local l, t = top:GetLeft(), top:GetTop()
	local r, bt = low:GetRight(), low:GetBottom()
	if not (On() and not S.editing and ui.holder:IsShown() and l and t and r and bt) then
		b:Hide()
		return
	end
	local us = UIParent:GetEffectiveScale()
	local k = top:GetEffectiveScale() / us
	-- (out of a fight the bars rest this much lower than in one: the settle)
	local lift = math.max(0, -(S.settleY or 0)) * ui.holder:GetEffectiveScale() / us
	b:SetFrameStrata(ui.holder:GetFrameStrata())
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l * k, t * k + lift)
	b:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", r * (low:GetEffectiveScale() / us), bt * (low:GetEffectiveScale() / us))
	b:Show()
end

-- the zoom keys pressed: the camera eases to its new distance; followed each frame until it has held still
local function FollowStep(frame, elapsed)
	local z = Zoom.Read()
	Zoom.time = Zoom.time + elapsed
	if z ~= Zoom.last then
		Zoom.last, Zoom.still = z, 0
		Place()
	else
		Zoom.still = Zoom.still + elapsed
	end
	if Zoom.still >= Zoom.hold or Zoom.time >= Zoom.most then
		Zoom.following = false
		Perf.SetScript(frame, "OnUpdate", nil)
		if M.db and (Num(M.db.zoomRef) or 0) <= 0 and z and z > 0 then
			M.db.zoomRef = z
		end
		Place()
	end
end

function Zoom.Follow()
	if not (On() and S.ui and S.zoomFrame) or Db().zoom == false then
		return
	end
	Zoom.time, Zoom.still = 0, 0
	Zoom.hold, Zoom.most = T.zoomSettle, T.zoomLonger
	if not Zoom.following then
		Zoom.following = true
		Perf.SetScript(S.zoomFrame, "OnUpdate", FollowStep)
	end
end

function Zoom.FollowWorld()
	Zoom.Follow()
	Zoom.hold, Zoom.most = T.worldSettle, T.worldLonger
end

-- where Edit Layout has the holders (screen pixels): a move there noted, so the zoom it was placed at is kept
local function Spot()
	local ui = S.ui
	local h, c = ui.holder, ui.column.holder
	local hs, cs = h:GetEffectiveScale(), c:GetEffectiveScale()
	return string.format("%.1f %.1f %.1f %.1f %.3f %.3f", (h:GetLeft() or 0) * hs, (h:GetTop() or 0) * hs,
		(c:GetLeft() or 0) * cs, (c:GetTop() or 0) * cs, hs, cs)
end

-- the holders put where the zoom has moved the display, at the zoom now: the plates open over the bars as they
-- stand on the screen
function Zoom.Rebase()
	local ui, z = S.ui, Zoom.Read()
	if not (On() and M.db and z and z > 0) or math.abs(Zoom.Factor() - 1) < 0.01 then
		return
	end
	Place()
	local hop = (S.hopY or 0) + (S.dipY or 0) + (S.settleY or 0)
	local us = UIParent:GetEffectiveScale()
	local moves = {}
	for _, part in ipairs({ { ui.entry, ui.holder, ui.float }, { ui.colEntry, ui.column.holder, ui.column.float } }) do
		local entry, h, f = part[1], part[2], part[3]
		local hl, ht, fl, ft = h:GetLeft(), h:GetTop(), f:GetLeft(), f:GetTop()
		local l, b = MelloUI:EntryRect(entry)
		if not (hl and ht and fl and ft and l) then
			return
		end
		local s = h:GetEffectiveScale() / us
		moves[#moves + 1] = { entry = entry, holder = h, l = l + (fl - hl) * s, b = b + (ft - ht - hop) * s }
	end
	M.db.zoomRef = z
	for _, m in ipairs(moves) do
		if MelloUI:MoveEntry(m.entry, m.l, m.b) and MelloUI:SavePosition(m.entry.key, m.holder) then
			MelloUI:RestorePosition(m.entry.key, m.holder)
			MelloUI:Fire("mover", "shown", m.entry, true)
		end
	end
end

-- Edit Layout open: the display on its plate (no zoom); closed or paused with it moved: the zoom now its reference,
-- and the one before again when the move was undone
local function OnEditLayout(showing, state)
	if not S.ui then
		return
	end
	if showing then
		if not S.editFrom then
			Zoom.Rebase()
			S.editFrom, S.editRef = Spot(), Num(Db().zoomRef)
			S.editLast = S.editRef
		end
		S.editing = true
	else
		S.editing = false
		if S.editFrom and M.db and Num(M.db.zoomRef) == S.editLast then
			M.db.zoomRef = Spot() ~= S.editFrom and Zoom.Read() or S.editRef
			S.editLast = Num(M.db.zoomRef)
		end
		if state ~= "paused" then
			S.editFrom, S.editRef, S.editLast = nil, nil, nil
		end
	end
	-- (Combat Settle: the display at its full place on the plate, no drop or dimming)
	Motion.SettleGo(MelloUI.InCombat(), true)
	Place()
end

--------------------------------------------------------------------------------
-- The hop: the jump key pressed and airborne just after, the display lifted and set down
--------------------------------------------------------------------------------

local function HopStep(_, p)
	S.hopY = T.hop * 4 * p * (1 - p)
	Place()
end

local function HopDone()
	S.hopping, S.hopY = false, 0
	Place()
end

local function HopCheck()
	if S.hopping or not (On() and S.ui) then
		return
	end
	local ok, falling = pcall(IsFalling)
	if ok and not Secret(falling) and falling then
		S.hopping = true
		Anim:Drive(S.ui.holder, HopStep, T.hopTime, "linear", HopDone)
	end
end

local function OnJump()
	-- (one look C13 made the hop MelloUI's choice, Hop When You Jump gone. 2.1.114, the user, 2026-12-03: "an option
	-- for the Personal Nameplate, to disable following the players Jump, some people like to have it static, as well
	-- as the Shield Bar" -- Follow Your Jump, one switch for the bars and the Shield Column, which the hop lifts
	-- together (Place). Its key is its own: the old "hop" is dropped from every profile, Core.lua's migration.
	-- Reduce Motion keeps it still as before, Anim's. Its row: Unit & Group Frames > Personal > Behaviour, beside
	-- Follow Camera Zoom -- the user, the same day: "should not be under animations"; a plain checkbox, no Play)
	if On() and Db().followJump ~= false then
		C_Timer.After(T.jumpCheck, HopCheck)
	end
end

--------------------------------------------------------------------------------
-- Motion (0.25.0; the user, 2026-10-18: "aproved" to the Personal Display Motion page,
-- https://claude.ai/artifact/9D9x4hxRGXxffC7afGhNdD, after the nameplates' Impact Effects): the bars answer the
-- fight, each effect its own switch (Behaviour), all on:
--   Damage Chunk, Power Spent  the part lost held lit, then drained: a ghost fill under the bar, set to the new value
--                              T.ghostDelay after the change and eased there by the engine
--   Heal Lead, Power Gained    the part gained lit at once: a lead fill between the ghost and the bar, which the bar
--                              (eased) grows into; a big plain gain of power a spark at its edge (energy's ticks none)
--   Heavy Hit                  a critical or crushing blow on you (UNIT_COMBAT, plain): the bars' rim red a moment,
--                              the bars dipped a hair
--   Dodge, Parry, Block        the word off the health bar's end (the Revenge window, where you look)
--   Low Health                 under T.lowHealth the health bar ember: the game's curves on its secret percent (one
--                              curve a colour channel -- numbers, no table made per event); its beat as it turns low
--                              only where the health reads plain (the preview)
--   Loss Of Control            stunned, feared, silenced, locked out: the bars' rim red and a line under them running
--                              its time down (the engine's timer on the game's own duration), its name under it; the
--                              game's banner over the character held off while it is on (its CVar, given back)
--   Combat Settle              into a fight the bars rise into place; out of it, a moment later, they settle a little
--                              lower, dimmed (the Fader's fades are its host's: they never meet)
-- A secret value is never compared: the three fills, layered (ghost, lead, the bar), show a loss or a gain by drawing
-- alone. The shield column's own light (applied, hit, low, broken: FrameFX's "shield") was there before. Reduce
-- Motion: the dip, the word's way and the settle's drop go; Anim's fades end at once. One driver (its OnUpdate only
-- while something is due); every piece made once, in Build
--------------------------------------------------------------------------------

Motion.CVAR = "lossOfControl"   -- the game's banner (LossOfControlFrame's switch)
Motion.NONE = 0                 -- (LossOfControlData.displayType: shown by nothing)
Motion.ACTIVE = (Constants and Constants.LossOfControlConsts
	and Constants.LossOfControlConsts.LOSS_OF_CONTROL_ACTIVE_INDEX) or 1
-- [UNIT_COMBAT's action] = its word's global string (the game's own text)
Motion.AVOID = { DODGE = "DODGE", PARRY = "PARRY", BLOCK = "BLOCK" }

function Motion.On(key)
	return Db()[key] ~= false
end

-- a palette colour as the Look shows it (the reskin's own by the same keys)
function Motion.Look(key)
	local look = MelloUI.Look
	local p = look and look.Palette and look.Palette() or MelloUI.Palette
	local c = p and p[key]
	if type(c) == "table" then
		return c[1] or 1, c[2] or 1, c[3] or 1
	end
	return 1, 1, 1
end

-- a fill's colour lifted toward white: the lead's (the part gained, lit)
function Motion.Pale(r, g, b)
	local k = T.pale
	return r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k
end

-- (2.1.60, Five-Second Rule; a German player: "in WoW Forever there is the five-second rule ... can we fit it into the
-- resource bar?") Spirit's mana regeneration pauses for five seconds after a spell costs mana. An unseen StatusBar over
-- the power fill that the engine fills in those five seconds (Anim:Timer: no Lua a frame), a light on its edge running
-- left to right and a faint veil behind it; then faded out. Told by the mana going down while it reads plain (a cost,
-- or a drain on you), only while the power shown is mana; a secret amount shows nothing
function Motion.FiveMake(ui, level)
	local pb = ui.power
	local five = CreateFrame("StatusBar", nil, pb.strip)
	five:SetAllPoints(pb.strip.fill)
	five:SetFrameLevel(level + 6)
	five:SetStatusBarTexture(W.BarFill("personal"))
	five:SetMinMaxValues(0, 1)
	five:SetValue(0)
	five:SetAlpha(0)
	five:Hide()
	local fill = five:GetStatusBarTexture()
	local head = CreateFrame("Frame", nil, five)
	head:SetPoint("TOPLEFT", fill, "TOPRIGHT", -T.fiveW / 2, T.fiveOver)
	head:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", T.fiveW / 2, -T.fiveOver)
	head.tex = Spark(head, "OVERLAY", 6, "glow_white.tga")
	head.tex:SetAllPoints(head)
	-- (a bright core in the glow: the power fill is a few pixels tall at the default height -- the player's screenshots)
	head.core = Spark(head, "OVERLAY", 7, "glow_white.tga")
	head.core:SetPoint("TOP", head, "TOP", 0, 0)
	head.core:SetPoint("BOTTOM", head, "BOTTOM", 0, 0)
	head.core:SetWidth(T.fiveCore)
	five.head = head
	ui.five = five
	Motion.FivePaint(ui)
end

-- its colours: the light's glow the gold (against the mana's blue), its core and the veil the text's warm white
function Motion.FivePaint(ui)
	local five = ui and ui.five
	if not five then
		return
	end
	local r, g, b = Motion.Look("text")
	five:SetStatusBarColor(r, g, b, T.fiveVeil)
	five.head.core:SetVertexColor(r, g, b)
	five.head.tex:SetVertexColor(Motion.Look("selectedTrim"))
end

-- mana spent: the five seconds start over
function Motion.FiveStart()
	local five = S.ui and S.ui.five
	if not (five and Motion.On("fiveSecond")) then
		return
	end
	-- (another client without the engine's timer bars: nothing drawn, no Lua loop stands in)
	if not Anim:Timer(five, T.five, true) then
		return
	end
	Anim:Stop(five, "alpha")
	Motion.FivePaint(S.ui)   -- (the veil faint again after the last end's flash)
	five:Show()
	five:SetAlpha(1)
	-- (its end told by the section's one driver, as a loss of control's: no timer made a cast -- Motion.Tick; mana
	-- spent again moves the end on)
	S.fiveEnds = GetTime() + T.five
	Motion.Wake()
end

-- the five seconds over (faded) or cut off (the setting off, another power shown: at once)
function Motion.FiveOff(fade)
	S.fiveEnds = nil
	local five = S.ui and S.ui.five
	if not (five and five:IsShown()) then
		return
	end
	Anim:Stop(five, "alpha")
	if fade then
		local r, g, b = Motion.Look("text")
		Anim:StopTimer(five, true)   -- (full: the flash over the whole bar)
		five:SetStatusBarColor(r, g, b, T.fiveFlash)
		Anim:To(five, "alpha", 0, T.fiveFade, "outQuad", HideFrame)
	else
		five:SetAlpha(0)
		five:Hide()
	end
end

-- (UNIT_SPELLCAST_SUCCEEDED, its spell ID plain) a cast of yours whose cost is mana starts it: the German player's
-- probe, the mana itself is secret on this client (UnitPower: no plain amount to see it go down), the spell's cost is
-- plain data (C_Spell.GetSpellPowerCost)
function Motion.FiveCast(spell)
	if S.powerToken ~= "MANA" or not Motion.On("fiveSecond") then
		return
	end
	local spellApi = rawget(_G, "C_Spell")
	local get = (type(spellApi) == "table" and spellApi.GetSpellPowerCost) or rawget(_G, "GetSpellPowerCost")
	if type(get) ~= "function" then
		return
	end
	local ok, costs = pcall(get, spell)
	if not ok or Secret(costs) or type(costs) ~= "table" then
		return
	end
	local mana = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
	for _, c in ipairs(costs) do
		local kind = type(c) == "table" and not Secret(c.type) and c.type
		local name = type(c) == "table" and not Secret(c.name) and c.name
		if kind == mana or name == "MANA" then
			local n = (Num(c.cost) or 0) + (Num(c.minCost) or 0) + (Num(c.costPercent) or 0)
			if n > 0 then
				Motion.FiveStart()
				return
			end
		end
	end
end

-- (Power) the mana read: lower than before, the rule starts; another power, it ends
function Motion.FiveRead(token, v, shifted)
	local last = S.manaLast
	S.manaLast = token == "MANA" and v or nil
	if token ~= "MANA" then
		Motion.FiveOff(false)
	elseif v and last and not shifted and v < last then
		Motion.FiveStart()
	end
end

-- the pieces (Build, once): each bar's rim under it, the loss of control's line, two words, the power's spark, the
-- driver
function Motion.Make(ui)
	local float = ui.float
	local level = float:GetFrameLevel()
	local Shade = MelloUI.Shade
	ui.motionBars = { ui.health, ui.power }
	for _, b in ipairs(ui.motionBars) do
		-- (under the fill: a glow round the bar, never on it -- the nameplates' lesson, seen in the simulator)
		local rim = CreateFrame("Frame", nil, float)
		rim:SetFrameLevel(level)
		rim:SetAllPoints(b.strip.fill)
		rim:SetAlpha(0)
		-- (full strength under the bracket's art, soft past its painted edge: Lay anchors it)
		local band = Shade and Shade:Band(rim, { colour = "combatTaken", feather = T.rimFeather,
			featherY = T.rimFeatherY })
		if band then
			band:SetStrength(1)
		end
		b.rim, b.rimBand = rim, band
	end
	-- the loss of control's line: the engine counts it down (Anim:TimerFor / Anim:Timer)
	local line = CreateFrame("StatusBar", nil, float)
	line:SetFrameLevel(level + 4)
	line:SetStatusBarTexture(W.BarFill("personal"))
	W.SoftEnds(line)
	line:SetMinMaxValues(0, 1)
	line:SetValue(1)
	line:SetHeight(T.lineH)
	line:SetAlpha(0)
	line:Hide()
	line.name = line:CreateFontString(nil, "OVERLAY")
	StyleText(line.name, T.text - 1)
	line.name:SetPoint("TOP", line, "BOTTOM", 0, -1)
	ui.loc = line
	-- two words, in turn (over the bracket's art)
	ui.words, ui.nextWord = {}, 1
	for i = 1, 2 do
		local w = CreateFrame("Frame", nil, float)
		w:SetSize(1, 1)
		w:SetFrameLevel(level + 9)
		w.text = w:CreateFontString(nil, "OVERLAY")
		StyleText(w.text, T.text + 1)
		w.text:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT")
		w:Hide()
		ui.words[i] = w
	end
	-- the spark on the power lead's edge (over the bracket's art)
	local spark = CreateFrame("Frame", nil, ui.power.strip)
	spark:SetFrameLevel(level + 6)
	spark:SetPoint("CENTER", ui.power.lead:GetStatusBarTexture(), "RIGHT", 0, 0)
	spark:SetAlpha(0)
	Spark(spark, "OVERLAY", 6, "glow_white.tga"):SetAllPoints(spark)
	ui.spark = spark
	ui.motionFrame = CreateFrame("Frame", nil, float)
	S.settle = { 0, 0 }
	S.settleY, S.dipY = 0, 0
	Motion.MakeMoments(ui, level)
	Motion.FiveMake(ui, level)
end

-- (1.2.0, the ten motions) a frame between two anchors of the fills: from `a`'s right edge to `b`'s (the part a heal
-- gave, a hit or a cost took) -- the engine's own anchors, no value read, so a secret one draws as a plain one
local function Between(parent, level, a, b)
	local f = CreateFrame("Frame", nil, parent)
	f:SetFrameLevel(level)
	f:SetPoint("TOPLEFT", a:GetStatusBarTexture(), "TOPRIGHT")
	f:SetPoint("BOTTOMRIGHT", b:GetStatusBarTexture(), "BOTTOMRIGHT")
	return f
end

-- a frame from `a`'s point to `b`'s, top to bottom (the halves and quarters the shards are cut by)
local function Span(parent, a, aPoint, b, bPoint)
	local f = CreateFrame("Frame", nil, parent)
	f:SetPoint("TOPLEFT", a, aPoint)
	f:SetPoint("BOTTOMRIGHT", b, bPoint)
	return f
end

-- an unseen StatusBar over the health fill (and a glint's room either side), holding 0 or 1 as the game's curve has
-- it, and a frame clipped to its fill: shown only while it holds 1 (the shield column's way: no Lua reads the value)
local function Presence(parent, fill)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetPoint("TOPLEFT", fill, "TOPLEFT", -T.glintW, T.rim)
	bar:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", T.glintW, -T.rim)
	bar:SetStatusBarTexture(W.BarFill("personal"))
	bar:GetStatusBarTexture():SetAlpha(0)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local clip = CreateFrame("Frame", nil, parent)
	clip:SetClipsChildren(true)
	clip:SetPoint("TOPLEFT", bar:GetStatusBarTexture(), "TOPLEFT")
	clip:SetPoint("BOTTOMRIGHT", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
	return bar, clip
end

-- a glint to sweep across a fill: a soft light a little wider than tall, on `parent` (a clip)
local function Glint(parent, level)
	local f = CreateFrame("Frame", nil, parent)
	f:SetFrameLevel(level)
	f:SetSize(T.glintW, 1)
	f:SetAlpha(0)
	f.tex = Spark(f, "OVERLAY", 6, "glow_white.tga")
	f.tex:SetAllPoints(f)
	return f
end

-- (1.2.0) the moments' pieces: the heal's rush and its light, the shards of a heavy blow (the part lost cut in four by
-- anchors), the block a big cost drops, the gold line a fight opens from, the glint back at full (behind two presence
-- clips: full now, not full before) and the sweep coming back to life; each its own driver frame
function Motion.MakeMoments(ui, level)
	local float = ui.float
	local hb, pb = ui.health, ui.power
	-- the rush: over the bar, under the rim; its light clipped to the part given
	local rush = Between(float, level + 5, hb.bar, hb.lead)
	rush:SetClipsChildren(true)
	rush:SetAlpha(0)
	rush.light = rush:CreateTexture(nil, "OVERLAY")
	rush.light:SetTexture(W.BarFill("personal"))
	rush.light:SetBlendMode("ADD")
	rush.light:SetAllPoints(rush)
	rush.tip = Spark(rush, "OVERLAY", 6, "glow_white.tga")
	rush.tip:SetSize(T.rushGlow, T.rushGlow)
	rush.tip:SetPoint("CENTER", rush, "RIGHT", 0, 0)
	ui.rush = rush
	-- the shards: the part lost (the lead at the new value, the ghost held at the old), halves, quarters
	local lost = Between(float, level + 5, hb.lead, hb.ghost)
	local halves = { Span(lost, lost, "TOPLEFT", lost, "BOTTOM"), Span(lost, lost, "TOP", lost, "BOTTOMRIGHT") }
	ui.shards = {}
	for _, half in ipairs(halves) do
		for _, q in ipairs({ Span(half, half, "TOPLEFT", half, "BOTTOM"), Span(half, half, "TOP", half, "BOTTOMRIGHT") }) do
			local s = CreateFrame("Frame", nil, float)
			s:SetFrameLevel(level + 7)
			s.quarter = q
			s.tex = s:CreateTexture(nil, "OVERLAY")
			s.tex:SetTexture(W.BarFill("personal"))
			s.tex:SetAllPoints(s)
			s:SetAlpha(0)
			ui.shards[#ui.shards + 1] = s
		end
	end
	ui.shardFrame = CreateFrame("Frame", nil, float)
	-- the block a big cost drops: the part spent (the power's lead at the new value, its ghost at the old)
	local spent = Between(float, level + 5, pb.lead, pb.ghost)
	local drop = CreateFrame("Frame", nil, float)
	drop:SetFrameLevel(level + 7)
	drop.from = spent
	drop.tex = drop:CreateTexture(nil, "OVERLAY")
	drop.tex:SetTexture(W.BarFill("personal"))
	drop.tex:SetAllPoints(drop)
	drop:SetAlpha(0)
	ui.drop = drop
	-- the gold line a fight opens from, at the joint
	local line = CreateFrame("Frame", nil, float)
	line:SetFrameLevel(level + 7)
	line:SetPoint("CENTER", hb.strip.fill, "BOTTOM", 0, -T.joint / 2)
	line:SetSize(1, 2)
	line:SetAlpha(0)
	line.core = line:CreateTexture(nil, "OVERLAY")
	line.core:SetTexture(W.BarFill("personal"))
	line.core:SetAllPoints(line)
	line.glow = Spark(line, "OVERLAY", -1, "glow_white.tga")
	line.glow:SetPoint("TOPLEFT", line, "TOPLEFT", -4, 4)
	line.glow:SetPoint("BOTTOMRIGHT", line, "BOTTOMRIGHT", 4, -4)
	ui.openLine = line
	-- the glint back at full: inside "full now", inside "not full before"
	local nowBar, nowClip = Presence(float, hb.strip.fill)
	local beforeBar, beforeClip = Presence(nowClip, hb.strip.fill)
	nowClip:SetFrameLevel(level + 5)
	beforeClip:SetFrameLevel(level + 5)
	ui.fullNow, ui.fullBefore = nowBar, beforeBar
	ui.glint = Glint(beforeClip, level + 5)
	-- the sweep back to life, inside the health fill
	local lifeClip = CreateFrame("Frame", nil, float)
	lifeClip:SetClipsChildren(true)
	lifeClip:SetAllPoints(hb.strip.fill)
	lifeClip:SetFrameLevel(level + 5)
	ui.lifeGlint = Glint(lifeClip, level + 5)
	ui.formFrame = CreateFrame("Frame", nil, float)
	ui.deathFrame = CreateFrame("Frame", nil, float)
	S.restK, S.deathK, S.openK = 0, 0, 1
end

-- (1.2.0, the shield crack) the column's shards, made with the column (Build, once)
function Motion.MakeCrack(ui)
	local col = ui.column
	local crack = CreateFrame("Frame", nil, col.float)
	crack:SetFrameLevel(col.bar:GetFrameLevel() + 6)
	crack:SetAllPoints(col.strip.fill)
	crack:SetAlpha(0)
	crack.pieces = {}
	for i = 1, T.crackN do
		local p = crack:CreateTexture(nil, "OVERLAY")
		p:SetTexture(W.BarFill("personal"))
		p:SetSize(5, 7)
		crack.pieces[i] = p
	end
	col.crack = crack
end

-- (LayStack) each rim out to its bracket's painted edge, the line, the spark the power fill's depth
function Motion.Lay(ui)
	if not ui.loc then
		return
	end
	for _, b in ipairs(ui.motionBars) do
		local above, below = Dress.Reach(b)
		if b.rimBand then
			b.rimBand:Anchor(b.strip.fill, math.max(0, Dress.Side(b) / 2 - T.rimTuck),
				math.max(0, math.max(above, below) - T.rimTuck))
		end
	end
	Motion.LayLine()
	ui.spark:SetSize(T.sparkW, (ui.power.h or T.lineH) * T.sparkH)
end

-- the line under the lowest bar shown, as wide as its fill: the power bar, or the cast bar while you cast (a root
-- leaves the cast running; seen in the simulator, the line over the cast bar)
function Motion.LayLine()
	local ui = S.ui
	local line = ui and ui.loc
	if not line then
		return
	end
	local b = S.casting and ui.cast or (ui.druid and not ui.druid[1].off and ui.druid[1]) or ui.power   -- (2.1.60: under a druid's form row)
	local _, below = Dress.Reach(b)
	local fill = b.strip.fill
	local y = -(below + T.gap + 1)
	line:ClearAllPoints()
	line:SetPoint("TOPLEFT", fill, "BOTTOMLEFT", 0, y)
	line:SetPoint("TOPRIGHT", fill, "BOTTOMRIGHT", 0, y)
end

-- the ghosts the text's colour (as the nameplates' Impact Effects show the part lost), the health's lead its own
-- colour lifted (the power's: Power, by its kind), the line the selected trim's; again on the bus's 'palette'
function Motion.Paint()
	local ui = S.ui
	if not (ui and ui.loc) then
		return
	end
	local r, g, b = Motion.Look("text")
	for _, bar in ipairs(ui.motionBars) do
		bar.ghost:SetStatusBarColor(r, g, b, T.ghostAlpha)
	end
	ui.health.lead:SetStatusBarColor(Motion.Pale(HealthRGB()))
	ui.loc:SetStatusBarColor(Motion.Look("selectedTrim"))
	ui.loc.name:SetTextColor(r, g, b)
	CastFX.Paint(ui)
	Motion.FivePaint(ui)
	-- (1.2.0) the moments: the rush the health's lead lifted, the shards and the dropped block the ghosts' colour, the
	-- line and the glints gold and warm white
	if ui.rush then
		ui.rush.light:SetVertexColor(Motion.Pale(HealthRGB()))
		ui.rush.tip:SetVertexColor(r, g, b)
		ui.drop.tex:SetVertexColor(r, g, b, T.ghostAlpha)
		ui.openLine.core:SetVertexColor(Motion.Look("selectedTrim"))
		ui.openLine.glow:SetVertexColor(Motion.Look("selectedTrim"))
		ui.glint.tex:SetVertexColor(r, g, b)
		ui.lifeGlint.tex:SetVertexColor(Motion.Look("selectedTrim"))
	end
	local col = ui.column
	Parts.Paint()   -- (each band by its own school's key: a repaint never changes a band's school)
	if col and col.crack then
		local c = MelloUI.Meaning.personalShield
		for _, p in ipairs(col.crack.pieces) do
			p:SetVertexColor(Motion.Pale(c[1], c[2], c[3]))
		end
	end
end

-- each fill shown by its switch
function Motion.Shown()
	local ui = S.ui
	if not (ui and ui.loc) then
		return
	end
	ui.health.ghost:SetShown(Motion.On("chunk"))
	ui.health.lead:SetShown(Motion.On("lead"))
	ui.power.ghost:SetShown(Motion.On("spend"))
	ui.power.lead:SetShown(Motion.On("gain"))
end

-- a bar's new value, plain or secret (it goes to the fills as it is): the lead at once, the ghost T.ghostDelay after
-- the first change (the driver), eased there; at once with `snap` or S.snap (read again, another power)
function Motion.Value(b, max, v, snap)
	local lead, ghost = b.lead, b.ghost
	if not lead then
		return
	end
	lead:SetMinMaxValues(0, max)
	lead:SetValue(v)
	ghost:SetMinMaxValues(0, max)
	b.ghostV = v
	if snap or S.snap then
		b.ghostAt = nil
		ghost:SetValue(v)
	elseif not b.ghostAt then
		b.ghostAt = GetTime() + T.ghostDelay
		Motion.Wake()
	end
end

-- the driver: awake only while a drain, the settle's wait, a loss of control's end or the mana pause's end is due
function Motion.Wake()
	local f = S.ui and S.ui.motionFrame
	if f and not S.motionAwake then
		S.motionAwake = true
		Perf.SetScript(f, "OnUpdate", Motion.Tick)
	end
end

function Motion.Tick(f)
	local now, busy = GetTime(), false
	for _, b in ipairs(S.ui.motionBars) do
		local at = b.ghostAt
		if at and now >= at then
			b.ghostAt = nil
			b.ghost:SetValue(b.ghostV, EASE)
		elseif at then
			busy = true
		end
	end
	if S.settleAt and now >= S.settleAt then
		S.settleAt = nil
		Motion.SettleGo(MelloUI.InCombat())
	elseif S.settleAt then
		busy = true
	end
	if S.locDue and now >= S.locDue then
		Motion.LocEnd()
	elseif S.locDue then
		busy = true
	end
	-- (2.1.60, Mana Regen Pause) its five seconds over: the bar lit, then faded
	if S.fiveEnds and now >= S.fiveEnds then
		Motion.FiveOff(true)
	elseif S.fiveEnds then
		busy = true
	end
	if not busy then
		S.motionAwake = false
		Perf.SetScript(f, "OnUpdate", nil)
	end
end

-- a rim lit at once, faded over `time` to its rest (lit while control is lost)
function Motion.Rim(b, time)
	local rim = b.rim
	Anim:Stop(rim, "alpha")
	rim:SetAlpha(1)
	Anim:To(rim, "alpha", S.locOn and T.locRim or 0, time, "outQuad")
end

-- (Heavy Hit) the rims red a moment, the bars dipped a hair (and Damage Chunk's shards)
function Motion.Heavy()
	Motion.Shards()   -- (1.2.0: the part lost in shards, Damage Chunk's)
	local ui = S.ui
	if not (ui and ui.loc and Motion.On("heavy")) then
		return
	end
	for _, b in ipairs(ui.motionBars) do
		Motion.Rim(b, T.heavyRim)
	end
	if not Anim.reduceMotion then
		Anim:Drive(ui.motionFrame, Motion.DipStep, T.dip, "linear", Motion.DipDone)
	end
end

-- down a hair and back, the deepest at 30% of the way
function Motion.DipStep(_, p)
	local d = p < 0.3 and p / 0.3 or (1 - p) / 0.7
	S.dipY = -T.dipDepth * d
	Place()
end

function Motion.DipDone()
	S.dipY = 0
	Place()
end

-- (Dodge, Parry, Block) the word off the health bar's end, up and out, faded
function Motion.Word(action)
	local ui = S.ui
	if not (ui and ui.loc and Motion.On("avoid")) then
		return
	end
	local w = ui.words[ui.nextWord]
	ui.nextWord = ui.nextWord % #ui.words + 1
	local text = rawget(_G, Motion.AVOID[action] or "")
	if Secret(text) or type(text) ~= "string" or text == "" then
		text = W.Tr(TEXT.words[action] or action)
	end
	w.text:SetText(text)
	w.text:SetTextColor(Motion.Look("text"))
	local fill = ui.health.strip.fill
	Anim:Stop(w, "alpha")
	w:ClearAllPoints()
	w:SetPoint("BOTTOMLEFT", fill, "TOPRIGHT", T.wordX, T.wordY)
	w:SetAlpha(1)
	w:Show()
	Anim:Slide(w, "BOTTOMLEFT", fill, "TOPRIGHT", T.wordX, T.wordY, T.wordDX, T.wordDY, T.word, "outCubic")
	Anim:To(w, "alpha", 0, T.word, "inQuad", HideFrame)
end

-- (UNIT_COMBAT on you: the action and its flag, plain strings) a heavy blow, a dodge, parry or block
function Motion.Combat(action, flag)
	if S.preview or Secret(action) or Secret(flag) then
		return
	end
	if action == "HEAL" then
		S.healAt = GetTime()   -- (the next health change a heal's: its rush)
	elseif action == "WOUND" then
		if flag == "CRITICAL" or flag == "CRUSHING" then
			Motion.Heavy()
		elseif flag == "BLOCK" then
			Motion.Word("BLOCK")
		end
	elseif Motion.AVOID[action] then
		Motion.Word(action)
	end
end

-- (Low Health) three curves, one a colour channel: the health colour from T.lowHealth up, ember under it; made once
-- (false: this client has none; nil again when Class Colours turns)
function Motion.Curves()
	if S.lowCurves ~= nil then
		return S.lowCurves or nil
	end
	S.lowCurves = false
	local CU = rawget(_G, "C_CurveUtil")
	if not (CU and CU.CreateCurve and rawget(_G, "UnitHealthPercent")) then
		return nil
	end
	local hi, lo = { HealthRGB() }, MelloUI.Meaning.personalLow
	local list = {}
	for i = 1, 3 do
		local ok, c = pcall(CU.CreateCurve)
		if not (ok and c and pcall(c.AddPoint, c, 0, lo[i]) and pcall(c.AddPoint, c, T.lowHealth - T.lowEdge, lo[i])
			and pcall(c.AddPoint, c, T.lowHealth, hi[i]) and pcall(c.AddPoint, c, 1, hi[i])) then
			return nil
		end
		list[i] = c
	end
	S.lowCurves = list
	return list
end

-- the health bar's colour: a plain share (the preview, a client handing it plain) told here, the beat as it turns
-- low; else the game's curves on the secret percent, straight into the bar's colour
function Motion.Low(pct)
	local ui = S.ui
	if not (ui and ui.loc and Motion.On("lowHealth")) then
		return
	end
	local bar = ui.health.bar
	if pct then
		local low = pct < T.lowHealth
		if low then
			Paint(bar, "personalLow")
		else
			PaintHealth(bar)
		end
		if low and S.lowWas == false then
			Motion.Rim(ui.health, T.beat)
		end
		S.lowWas = low
		return
	end
	local curves = Motion.Curves()
	if not curves then
		PaintHealth(bar)
		return
	end
	local Percent100 = rawget(_G, "UnitHealthPercent")
	local okR, r = pcall(Percent100, "player", true, curves[1])
	local okG, g = pcall(Percent100, "player", true, curves[2])
	local okB, b = pcall(Percent100, "player", true, curves[3])
	if not (okR and okG and okB and pcall(bar.SetStatusBarColor, bar, r, g, b)) then
		PaintHealth(bar)
	end
end

-- (Power Gained) a big plain gain: a spark at the lead's edge; energy's steady ticks (a fifth of the bar) none
function Motion.Gain(max, v, token)
	local last = S.powerLast
	S.powerLast = v
	local ui = S.ui
	if S.snap or not (ui and ui.spark and max and v and last) or max <= 0 then
		return
	end
	if (last - v) / max >= T.spendShare then
		Motion.Drop()   -- (1.2.0: a big cost's block dropped off)
		return
	end
	if token ~= "ENERGY" and Motion.On("gain") and (v - last) / max >= T.sparkShare then
		Anim:Stop(ui.spark, "alpha")
		ui.spark:SetAlpha(1)
		Anim:To(ui.spark, "alpha", 0, T.spark, "outQuad")
	end
end

-- (Loss Of Control) the game's active one, shown by something (nil: none)
function Motion.LocData()
	local L = rawget(_G, "C_LossOfControl")
	if not (L and L.GetActiveLossOfControlData) then
		return nil
	end
	local ok, data = pcall(L.GetActiveLossOfControlData, Motion.ACTIVE)
	if ok and not Secret(data) and type(data) == "table" and not Secret(data.displayType)
		and data.displayType ~= Motion.NONE then
		return data
	end
	return nil
end

-- LOSS_OF_CONTROL_ADDED / _UPDATE: one taken on (a new one: its time from now), or the last one over
function Motion.Loc(added)
	if S.preview or not Motion.On("stun") then
		return
	end
	local data = Motion.LocData()
	if not data then
		Motion.LocEnd()
	elseif added or not S.locOn then
		Motion.LocStart(data)
	end
end

-- its time on the line: the engine's timer on the game's own duration
function Motion.LocTimer(line)
	local L = rawget(_G, "C_LossOfControl")
	if not (L and L.GetActiveLossOfControlDuration) then
		return false
	end
	local ok, d = pcall(L.GetActiveLossOfControlDuration, "player", Motion.ACTIVE)
	return ok and Anim:TimerFor(line, d) or false
end

-- the rims red, the line in, run down: the game's duration (the engine reads it), else its seconds read plain, else
-- held full until it ends; its name under it (plain or secret: the font string takes it). The preview: its seconds
-- and its name
function Motion.LocStart(data, seconds, name)
	local ui = S.ui
	if not (ui and ui.loc) then
		return
	end
	local line = ui.loc
	S.locOn, S.locDue = true, nil
	Motion.LayLine()
	local s = seconds or (data and Num(data.timeRemaining))
	local timed = data ~= nil and Motion.LocTimer(line)
	if not timed and s and s > 0 then
		timed = Anim:Timer(line, s)
	end
	if not timed then
		Anim:StopTimer(line, true)
	end
	if s and s > 0 then
		S.locDue = GetTime() + s + T.locGrace
		Motion.Wake()
	end
	local text
	if Db().text == false then
		text = ""
	elseif name then
		text = name
	elseif data then
		text = data.displayText
	else
		text = W.Tr(TEXT.stunned)
	end
	pcall(line.name.SetText, line.name, text)
	line:Show()
	Anim:Stop(line, "alpha")
	Anim:To(line, "alpha", 1, T.locFade, "outQuad")
	for _, b in ipairs(ui.motionBars) do
		Anim:Stop(b.rim, "alpha")
		Anim:To(b.rim, "alpha", T.locRim, T.locFade, "outQuad")
	end
end

function Motion.LocHidden(line)
	line:Hide()
	Anim:StopTimer(line, true)
end

-- over: the rims and the line out
function Motion.LocEnd()
	local ui = S.ui
	if not (S.locOn and ui and ui.loc) then
		return
	end
	S.locOn, S.locDue = false, nil
	Anim:To(ui.loc, "alpha", 0, T.locFade, "inQuad", Motion.LocHidden)
	for _, b in ipairs(ui.motionBars) do
		Anim:To(b.rim, "alpha", 0, T.locFade, "inQuad")
	end
end

-- the game's banner held off while Loss Of Control is on (its CVar, the player's own value given back); out of combat
function Motion.HoldNow()
	MelloUI:HoldCVar(M.db, Motion.CVAR, "savedLoc", M.isEnabled and Motion.On("stun"), "0")
end

function Motion.HoldBanner()
	if not (M.db and MelloUI.HoldCVar) then
		return
	end
	if MelloUI.InCombat() and MelloUI.Kit and MelloUI.Kit.WhenOutOfCombat then
		MelloUI.Kit:WhenOutOfCombat(Motion.HoldNow, "Personal Display: the game's loss of control banner")
	else
		Motion.HoldNow()
	end
end

-- (Combat Settle) where the bars rest: in place in a fight, while Edit Layout places them, with it off or with Reduce
-- Motion; else a little lower. Never dimmed (the user, 2026-10-19: the bars "are transparent" out of a fight): fading
-- out of combat is the Fader's (its "personal" host, the Fader's page)
function Motion.Rest(fight)
	if fight or S.editing or not Motion.On("settle") or Anim.reduceMotion then
		return 0
	end
	return -T.restDrop
end

function Motion.SettleStep(_, p)
	local m = S.settle
	S.settleY = m[1] + (m[2] - m[1]) * p
	Place()
end

-- from where they are to their rest: eased (into a fight quick, out of it slow), or at once (`now`)
function Motion.SettleGo(fight, now)
	local ui = S.ui
	if not (ui and ui.loc) then
		return
	end
	local y = Motion.Rest(fight)
	Motion.Form(fight, now)   -- (1.2.0: opened from the gold line, slim at rest)
	local m = S.settle
	m[1], m[2] = S.settleY, y
	if now then
		Anim:Stop(ui.float, "drive")
		Motion.SettleStep(nil, 1)
		return
	end
	Anim:Drive(ui.float, Motion.SettleStep, fight and T.settleIn or T.settleOut, fight and "outQuad" or "inOutQuad")
end

-- a fight begun (at once) or over (a moment later: the driver)
function Motion.Settle(fight)
	S.settleAt = nil
	if fight then
		Motion.SettleGo(true)
	else
		S.settleAt = GetTime() + T.settleDelay
		Motion.Wake()
	end
end

--------------------------------------------------------------------------------
-- The moments (1.2.0; the user's "All of them" to prd_motion2, seen in look A of prd_looks): a heal's rush over the
-- part it gave and the light at its end; a heavy blow's part lost broken in shards that fall; the glint along the bar
-- back at full; a big cost's block dropped off; a fight opening from a gold line, the bars slim at rest out of it; at
-- death grey and folded, back to life unfolded with a sweep; the shield's crack. Each plays once at its moment (no
-- pulse), from the events and the engine's anchors -- never a secret compared. Their switches the effects' own: Heal
-- Lead, Heavy Hit, Power Spent, Combat Settle; the crack with the column
--------------------------------------------------------------------------------

local function Lerp(a, b, p)
	return a + (b - a) * p
end

-- (Heal Lead) the rush: the part given lit and fading, the light at its end after it (both clipped to the part: none
-- with nothing given, a heal at full)
function Motion.RushStep(rush, p)
	local t = p * T.rush * 2
	rush.light:SetAlpha(0.9 * (1 - Seg(t, 0, T.rush)))
	rush.tip:SetAlpha(0.9 * Seg(t, 0.25, 0.07) * (1 - Seg(t, 0.32, T.rushEnd)))
end

function Motion.RushDone(rush)
	rush:SetAlpha(0)
end

function Motion.Rush()
	local ui = S.ui
	if not (ui and ui.rush and Motion.On("lead")) or Anim.reduceMotion then
		return
	end
	ui.rush:SetAlpha(1)
	Anim:Drive(ui.rush, Motion.RushStep, T.rush * 2, "linear", Motion.RushDone)
end

-- the health's two presences: "full now" (the share now at T.full or more), "not full before" (under it): a plain share
-- told, else the game's curves on the secret percent
function Motion.FullCurves()
	if S.fullCurves ~= nil then
		return S.fullCurves or nil
	end
	S.fullCurves = false
	local CU = rawget(_G, "C_CurveUtil")
	if not (CU and CU.CreateCurve and rawget(_G, "UnitHealthPercent")) then
		return nil
	end
	local list = {}
	for i, low in ipairs({ 0, 1 }) do
		local ok, c = pcall(CU.CreateCurve)
		if not (ok and c and pcall(c.AddPoint, c, 0, low) and pcall(c.AddPoint, c, T.full - 0.001, low)
			and pcall(c.AddPoint, c, T.full, 1 - low) and pcall(c.AddPoint, c, 1, 1 - low)) then
			return nil
		end
		list[i] = c
	end
	S.fullCurves = list
	return list
end

function Motion.FullSet(bar, share, before)
	if share then
		local full = share >= T.full
		bar:SetValue((full ~= before) and 1 or 0)
		return
	end
	local curves = Motion.FullCurves()
	local fn = rawget(_G, "UnitHealthPercent")
	local ok, v = false, nil
	if curves and fn then
		ok, v = pcall(fn, "player", true, curves[before and 2 or 1])
	end
	if not (ok and pcall(bar.SetValue, bar, v)) then
		bar:SetValue(0)   -- (unreadable: no glint)
	end
end

-- the glint along the health bar, seen only back at full (the presences: full now, not full before)
function Motion.GlintStep(g, p)
	local w = Width()
	g:ClearAllPoints()
	g:SetPoint("CENTER", S.ui.health.strip.fill, "LEFT", -T.glintW / 2 + (w + T.glintW) * p, 0)
	g:SetHeight(S.ui.health.h + 2)
	g:SetAlpha(1)
end

function Motion.GlintDone(g)
	g:SetAlpha(0)
	S.glinting = false
	local ui = S.ui
	if ui and ui.fullBefore then
		Motion.FullSet(ui.fullBefore, S.healthShare, true)
	end
end

-- a health change: the presences read, a heal's rush and glint played (`healed`: a heal just heard)
function Motion.HealthMoment(share, healed)
	local ui = S.ui
	if not (ui and ui.fullNow) then
		return
	end
	S.healthShare = share
	Motion.FullSet(ui.fullNow, share, false)
	if healed and not S.snap then
		Motion.Rush()
		if Motion.On("lead") and not Anim.reduceMotion and not S.glinting then
			S.glinting = true
			Anim:Drive(ui.glint, Motion.GlintStep, T.glint, "inOutQuad", Motion.GlintDone)
		end
	end
	if not S.glinting then
		Motion.FullSet(ui.fullBefore, share, true)
	end
end

-- (Heavy Hit) the part lost in four shards, falling apart (the ghost held unseen meanwhile, drained after them)
function Motion.ShardStep(_, p)
	local ui = S.ui
	local q = p
	local r, g, b = Motion.Look("text")
	local red = MelloUI.Meaning.combatTaken
	local k = 0.35 * q
	for i, s in ipairs(ui.shards) do
		local x = (i - 2.5) * T.shardSpread * q
		local y = -((14 + (i % 2) * 8) * q + T.shardFall * q * q)
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", s.quarter, "TOPLEFT", x + 0.6, y)
		s:SetPoint("BOTTOMRIGHT", s.quarter, "BOTTOMRIGHT", x - 0.6, y)
		s.tex:SetRotation((i % 2 == 1 and 1 or -1) * (0.6 + i * 0.3) * q * 3)
		s.tex:SetVertexColor(Lerp(r, red[1], k), Lerp(g, red[2], k), Lerp(b, red[3], k))
		s:SetAlpha(1 - q)
	end
end

function Motion.ShardDone()
	local ui = S.ui
	for _, s in ipairs(ui.shards) do
		s:SetAlpha(0)
	end
	ui.health.ghost:SetAlpha(1)
end

function Motion.Shards()
	local ui = S.ui
	if not (ui and ui.shards) or Anim.reduceMotion or not Motion.On("chunk") then
		return
	end
	local b = ui.health
	b.ghost:SetAlpha(0)
	b.ghostAt = GetTime() + T.shards
	Motion.Wake()
	Anim:Drive(ui.shardFrame, Motion.ShardStep, T.shards, "linear", Motion.ShardDone)
end

-- (Power Spent) a big cost's block dropped off (the ghost held unseen meanwhile, drained after it)
function Motion.DropStep(drop, p)
	local dy = -T.spendDrop * OutCubic(p)
	drop:ClearAllPoints()
	drop:SetPoint("TOPLEFT", drop.from, "TOPLEFT", 2 * p, dy)
	drop:SetPoint("BOTTOMRIGHT", drop.from, "BOTTOMRIGHT", 2 * p, dy)
	drop:SetAlpha(1 - p)
end

function Motion.DropDone(drop)
	drop:SetAlpha(0)
	S.ui.power.ghost:SetAlpha(1)
end

function Motion.Drop()
	local ui = S.ui
	if not (ui and ui.drop and Motion.On("spend")) or Anim.reduceMotion then
		return
	end
	local b = ui.power
	b.ghost:SetAlpha(0)
	b.ghostAt = GetTime() + T.spendTime
	Motion.Wake()
	Anim:Drive(ui.drop, Motion.DropStep, T.spendTime, "linear", Motion.DropDone)
end

-- (Combat Settle) the bars' form: slim at rest (S.restK 1), folded at death (S.deathK 1), opened to S.openK of their
-- width; laid on the plain strips (a painted bracket keeps its depth), again after every LayStack
function Motion.FormApply()
	local ui = S.ui
	if not (ui and ui.formFrame) then
		return
	end
	local rest, dead = S.restK or 0, S.deathK or 0
	local w = Width()
	for i, b in ipairs({ ui.health, ui.power }) do
		local strip = b.strip
		if strip.plain then
			local h = Lerp(b.h, i == 1 and T.restHealth or T.restPower, rest)
			h = Lerp(h, i == 1 and T.deathTo or 0.5, dead)
			strip:SetHeight(h + 2)
			strip:SetWidth(Lerp(T.unfoldFrom, w, S.openK or 1) + b.arms)
		end
		if b.text then
			b.text:SetAlpha(1 - math.max(rest, dead))
		end
		if b.value then
			b.value:SetAlpha(1 - math.max(rest, dead))
		end
	end
	-- (2.1.60) a druid's form row slim at rest, folds and opens from the middle with them (the German player's
	-- screenshots: out of a fight it stood thicker than the slimmed health and power); 2.1.61: as slim as the power
	-- bar there, its numbers gone with the bars' own texts
	for _, b in ipairs(ui.druid) do
		if b.strip.plain then
			local h = Lerp(Lerp(b.h, T.restPower, rest), 0.5, dead)
			b.strip:SetHeight(h + 2)
			b.strip:SetWidth(Lerp(T.unfoldFrom, w, S.openK or 1) + b.arms)
		end
		for _, fs in ipairs(b.nums) do
			fs:SetAlpha(1 - math.max(rest, dead))
		end
	end
end

-- into a fight: the gold line grown from the middle, held, faded; the bars opening from it and filling out to their
-- depth. Out of one: slim at rest
function Motion.OpenStep(_, p)
	local ui = S.ui
	local t = p * (T.openLine + T.openHold + T.openFade)
	local line = ui.openLine
	line:SetWidth(math.max(1, Width() * OutCubic(Seg(t, 0, T.openLine))))
	line:SetAlpha(1 - Seg(t, T.openLine + T.openHold, T.openFade))
	S.openK = Lerp(T.openFrom, 1, OutCubic(Seg(t, 0.12, T.open)))
	S.restK = S.restFrom * (1 - OutCubic(Seg(t, 0.18, T.open)))
	Motion.FormApply()
end

function Motion.RestStep(_, p)
	S.restK = Lerp(S.restFrom, 1, p)
	Motion.FormApply()
end

function Motion.FormDone()
	S.ui.openLine:SetAlpha(0)
	S.openK = 1
	Motion.FormApply()
end

-- the form for a fight begun or over (Motion.SettleGo's): at rest only where the bars settle (Motion.Rest)
function Motion.Form(fight, now)
	local ui = S.ui
	if not (ui and ui.formFrame) then
		return
	end
	local rest = Motion.Rest(fight) ~= 0
	S.restFrom = S.restK or 0
	if now or Anim.reduceMotion or S.deathK > 0 then
		Anim:Stop(ui.formFrame, "drive")
		S.restK, S.openK = rest and 1 or 0, 1
		ui.openLine:SetAlpha(0)
		Motion.FormApply()
	elseif rest then
		Anim:Drive(ui.formFrame, Motion.RestStep, T.settleOut, "inOutQuad", Motion.FormDone)
	elseif S.restFrom > 0 then
		-- (from rest into a fight: the line and the opening; a fight begun at full form only fills out)
		S.openK = T.openFrom
		Anim:Drive(ui.formFrame, Motion.OpenStep, T.openLine + T.openHold + T.openFade, "linear", Motion.FormDone)
	end
end

-- death: the fills greyed, the bars folded, their percents out; back: unfolded, the colours back, the sweep
function Motion.DeathStep(_, p)
	local ui = S.ui
	local t = p * (T.deathAt + T.deathFold)
	local grey = Seg(t, T.deathDrain / 2, T.deathGrey)
	for _, b in ipairs({ ui.health, ui.power }) do
		b.bar:GetStatusBarTexture():SetDesaturated(grey > 0.5)
		b.bar:SetAlpha(1 - 0.2 * grey)
	end
	S.deathK = OutCubic(Seg(t, T.deathAt, T.deathFold))
	Motion.FormApply()
end

function Motion.BackStep(_, p)
	local ui = S.ui
	local t = p * (T.back + T.backFill)
	S.deathK = 1 - OutCubic(Seg(t, 0, T.back))
	Motion.FormApply()
	local g = ui.lifeGlint
	local q = Seg(t, T.back * 0.8, T.backFill)
	g:ClearAllPoints()
	g:SetPoint("CENTER", ui.health.strip.fill, "LEFT", Width() * q, 0)
	g:SetHeight(ui.health.h + 2)
	g:SetAlpha(q > 0 and q < 1 and 1 or 0)
end

function Motion.BackDone()
	S.deathK = 0
	S.ui.lifeGlint:SetAlpha(0)
	Motion.FormApply()
end

function Motion.Death(dead)
	local ui = S.ui
	if not (ui and ui.deathFrame) or S.preview or (dead and S.dead) or (not dead and not S.dead) then
		return
	end
	S.dead = dead
	for _, b in ipairs({ ui.health, ui.power }) do
		b.bar:GetStatusBarTexture():SetDesaturated(false)
		b.bar:SetAlpha(1)
	end
	if not Motion.On("settle") then
		S.deathK = 0
		Motion.FormApply()
		return
	end
	if dead then
		Anim:Drive(ui.deathFrame, Motion.DeathStep, T.deathAt + T.deathFold, "linear")
	else
		Anim:Drive(ui.deathFrame, Motion.BackStep, T.back + T.backFill, "linear", Motion.BackDone)
	end
end

-- dead or a ghost now (plain on this client; a secret: alive)
function Motion.IsDead()
	local ok, dead = pcall(UnitIsDeadOrGhost, "player")
	return ok and not Secret(dead) and dead and true or false
end

-- death or life read again: the game can still say dead as its own event comes, so the health's changes, a ghost's
-- auras and every refresh ask too (nothing done while the answer is the same)
function Motion.Life()
	Motion.Death(Motion.IsDead())
end

-- (the shield crack) the column broken: its shards flung out either side and falling
function Motion.CrackStep(crack, p)
	local fill = S.ui.column.strip.fill
	local q = OutCubic(p)
	for i, piece in ipairs(crack.pieces) do
		local side = i % 2 == 1 and -1 or 1
		local x = side * (4 + T.crackOut * q) * (0.6 + i * 0.12)
		local y = -T.colH * (0.55 + i * 0.07) - 18 * p * p
		piece:ClearAllPoints()
		piece:SetPoint("CENTER", fill, "TOP", x, y)
		piece:SetRotation(side * p * (1.5 + i * 0.4))
	end
	crack:SetAlpha(1 - p)
end

function Motion.Crack()
	local col = S.ui and S.ui.column
	if not (col and col.crack) or Anim.reduceMotion or Db().shield == false then
		return
	end
	col.crack:SetAlpha(1)
	Anim:Drive(col.crack, Motion.CrackStep, T.crack, "linear")
end

-- off: nothing of it left lit or moved; the game's banner given back
function Motion.Off()
	local ui = S.ui
	if not (ui and ui.loc) then
		return
	end
	S.settleAt, S.locDue, S.locOn, S.motionAwake = nil, nil, false, false
	Perf.SetScript(ui.motionFrame, "OnUpdate", nil)
	for _, b in ipairs(ui.motionBars) do
		b.ghostAt = nil
		Anim:Stop(b.rim, "alpha")
		b.rim:SetAlpha(0)
	end
	Anim:Stop(ui.loc, "alpha")
	Motion.LocHidden(ui.loc)
	ui.loc:SetAlpha(0)
	for _, w in ipairs(ui.words) do
		Anim:Stop(w, "alpha")
		Anim:Stop(w, "slide")
		w:Hide()
	end
	Anim:Stop(ui.spark, "alpha")
	ui.spark:SetAlpha(0)
	Anim:Stop(ui.motionFrame, "drive")
	Anim:Stop(ui.float, "drive")
	S.dipY, S.settleY = 0, 0
	-- (1.2.0) the moments
	for _, f in ipairs({ ui.rush, ui.glint, ui.lifeGlint, ui.drop, ui.shardFrame, ui.formFrame, ui.deathFrame }) do
		Anim:Stop(f, "drive")
	end
	ui.rush:SetAlpha(0)
	ui.glint:SetAlpha(0)
	ui.lifeGlint:SetAlpha(0)
	ui.drop:SetAlpha(0)
	ui.openLine:SetAlpha(0)
	for _, s in ipairs(ui.shards) do
		s:SetAlpha(0)
	end
	for _, b in ipairs(ui.motionBars) do
		b.ghost:SetAlpha(1)
		b.bar:GetStatusBarTexture():SetDesaturated(false)
		b.bar:SetAlpha(1)
	end
	S.glinting, S.dead = false, false
	S.restK, S.deathK, S.openK = 0, 0, 1
	Motion.FormApply()
	if ui.column and ui.column.crack then
		Anim:Stop(ui.column.crack, "drive")
		ui.column.crack:SetAlpha(0)
	end
	Motion.HoldBanner()
end

--------------------------------------------------------------------------------
-- The swing badge (1.2.0; the user, 2026-10-21: the swing on the rails "reimagined ... a visual indicator/feedback
-- without it cluttering the screen with bars"; docs/plans/swing-badge.md): MelloUI.SwingBadge (Core/SwingBadge.lua),
-- since animations round 3 (the user 2026-10-22, "yes to all") the one for everyone -- this display its host while the
-- Swing Badge is on, ahead of the Swing Timers: with no plate for your target the badge stands at the display's left
-- end, hung on the health bar (T.badgeHere); the display's preview plays its swings, the game's left out meanwhile;
-- its word in the display's Text Font
--------------------------------------------------------------------------------

SwingOn = function()
	return On() and Db().swing ~= false
end

local Host = { key = "personal" }

-- (2.1.19) Over The Personal Display: the badge here even while your target has a plate (Core/SwingBadge.lua's
-- Badge.Place asks)
function Host.Over()
	return Db().swingOver == true
end

-- the two at the display's left end, the off hand's left of the main one (the strike toward the display); (2.1.19)
-- Over The Personal Display: centred above the health bar at the Swing Badge Size; (2.1.20, the crest -- the user's
-- pick D of 2026-11-08) on the Big Cooldowns' row, in its middle, standing where they stand (Cds.X lays them beside
-- it), the off hand's small one at its lower left -- the row keeps its width, nothing climbs toward your character
-- (2.1.73) where the big badge stands on `ui` (the live display or the configurator's stage): its scale against the
-- badge's made size, its point on the health bar's fill and the fill's point, the offsets in the display's units, and
-- how ("place": the Designer's, its size in px; "over"; "here")
function Host.Spot(ui)
	local place = Places.Get("swing")
	if place then
		local point = type(place.point) == "string" and place.point or "CENTER"
		return (Num(place.size) or T.badgeHere) / SB.T.badge, point, point, Num(place.x) or 0, Num(place.y) or 0, "place"
	end
	if Host.Over() then
		return (SB.PlateScale and SB.PlateScale()) or 1, "BOTTOM", "TOP", 0, Dress.Reach(ui.health) + T.cdLift, "over"
	end
	return T.badgeHere / SB.T.badge, "RIGHT", "BOTTOMLEFT", -(Dress.Side(ui.health) / 2 + T.badgeGap), -(T.gap / 2), "here"
end

function Host.Here(big, small)
	local ui = S.ui
	if not ui then
		return
	end
	local fill = ui.health.strip.fill
	local level = ui.float:GetFrameLevel() + 12
	local k, point, rel, x, y, how = Host.Spot(ui)
	SB.Attach(big, ui.float, level, k)
	SB.Attach(small, ui.float, level, k)
	big:ClearAllPoints()
	big:SetPoint(point, fill, rel, x / k, y / k)
	small:ClearAllPoints()
	if how == "over" then
		small:SetPoint("CENTER", big, "BOTTOMLEFT", SB.T.badge * 0.12, SB.T.badge * 0.12)
		small:SetFrameLevel(big:GetFrameLevel() + 6)
		-- (the badge's size changed -- Swing Badge Size --: the cooldowns beside it laid again)
		if S.crestK ~= k then
			S.crestK = k
			Cds.Refresh()
		end
		return
	end
	small:SetPoint("RIGHT", big, "LEFT", -3, 0)
end

function Host.Quiet()
	return S.preview == true
end

function Host.Style(fs, size)
	StyleText(fs, size)
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local UNIT_EVENTS = {
	"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER",
	"UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_AURA",
	"UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE",
	"UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_SUCCEEDED",
	"UNIT_COMBAT", "LOSS_OF_CONTROL_ADDED", "LOSS_OF_CONTROL_UPDATE",   -- (Motion)
}
local CAST_START = { UNIT_SPELLCAST_START = false, UNIT_SPELLCAST_DELAYED = false, UNIT_SPELLCAST_CHANNEL_START = true,
	UNIT_SPELLCAST_CHANNEL_UPDATE = true }
local CAST_END = { UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_INTERRUPTED = true,
	UNIT_SPELLCAST_CHANNEL_STOP = true }

local function OnEvent(_, event, a1, a2, a3, a4)
	if not S.ui then
		return
	end
	if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
		Motion.Life()
		Health()
	elseif event == "UNIT_POWER_FREQUENT" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
		Power()
	elseif event == "UNIT_COMBAT" then
		-- (a blow on you: Motion's; one on your target is the swing badge's own)
		Motion.Combat(a2, a3)
	elseif event == "UNIT_ABSORB_AMOUNT_CHANGED" then
		Shield.Changed()
		if S.ui and not S.preview then
			MelloUI.Shields.Update(S.ui.health.bar, "player")   -- (2.1.0: on the health bar too, Core/Shields.lua)
		end
	elseif event == "UNIT_AURA" then
		if S.dead then
			Motion.Life()
		end
		Shield.Aura(a2)
		Track.Aura(a2)   -- (2.1.24: a tracked one put on you; Cds.Aura ends one whose aura went)
		Cds.Aura(a2)
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		-- (a cooldown of yours cast: its spell ID plain, as Frame Effects reads its own; a secret one plays nothing)
		if not S.preview and not Secret(a3) and type(a3) == "number" then
			Motion.FiveCast(a3)   -- (2.1.60, Five-Second Rule: a cast that costs mana)
			Cds.Start(a3)
			Track.Cast(a3)   -- (2.1.24: a cast that puts a tracked one on, waiting for an aura of yours)
			Shield.Cast(a3)   -- (a shield's: the aura it puts on you known by it)
		elseif Secret(a3) and Db().shield ~= false then
			Parts.Log(event, TEXT.secret)   -- (/mello shield: a cast whose spell this client hands secret)
		end
		-- (Cast Motion: the cast in hand landed -- its STOP comes after this)
		if S.casting and not S.castChannel then
			S.castLanded = GetTime()
		end
	elseif CAST_START[event] ~= nil then
		CastRead(CAST_START[event])
	elseif CAST_END[event] then
		-- (a failed or interrupted attempt -- another spell pressed mid-cast -- while a cast still runs: that cast
		-- stays, as the game's own cast bar keeps it by its castID)
		local attempt = event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED"
		if not S.preview and not (attempt and StillCasting()) then
			CastOut(CastFX.Kind(event, a4))
		end
	elseif event == "LOSS_OF_CONTROL_ADDED" or event == "LOSS_OF_CONTROL_UPDATE" then
		Motion.Loc(event == "LOSS_OF_CONTROL_ADDED")
	elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
		if not S.preview then
			Motion.Settle(event == "PLAYER_REGEN_DISABLED")
		end
		Parts.Log(event, nil)   -- (/mello shield: where the fight began and ended among the shield's events)
		if event == "PLAYER_REGEN_ENABLED" then
			Shield.FightOver()
			Click.Lay()   -- (2.1.21: the click-cast button over the bars where they stand now)
		end
	elseif event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
		Motion.Life()   -- (1.2.0: grey and folded, back with the sweep)
		Health()   -- (2.1.16: the bars at none, or back: your release brings no health or power event of its own)
		Power()
	elseif event == "PLAYER_ENTERING_WORLD" then
		Refresh()
		Zoom.FollowWorld()
	end
end

local function Events(on)
	local f = S.frame
	if not f then
		if not on then
			return
		end
		f = CreateFrame("Frame")
		Perf.SetScript(f, "OnEvent", OnEvent)
		S.frame = f
	end
	f:UnregisterAllEvents()
	-- (the swing badge's host while the Swing Badge is on: its own events, Core/SwingBadge.lua)
	if on and SwingOn() then
		SB:Use(Host)
	else
		SB:Drop(Host)
	end
	if not on then
		return
	end
	for _, event in ipairs(UNIT_EVENTS) do
		pcall(f.RegisterUnitEvent, f, event, "player")
	end
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	f:RegisterEvent("PLAYER_REGEN_DISABLED")
	f:RegisterEvent("PLAYER_REGEN_ENABLED")
	for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
		f:RegisterEvent(event)
	end
end

-- everything read again (the login, a setting, the preview's end)
Refresh = function()
	local ui = S.ui
	if not ui then
		return
	end
	-- (read again: the fills set at once, no loss or gain shown)
	S.snap = true
	Health()
	Power()
	S.snap = false
	Motion.Paint()
	Motion.Life()
	CastRead(false)
	if not S.casting then
		CastRead(true)
	end
	Shield.Refresh()   -- (your shields read again from the client's list, the column up with them)
end

-- Hide The Game's Cast Bar (the user, 2026-10-12: "when i have the Personal Display option enabled, i want the normal
-- castbar to be hidden"): no CVar switches the player's cast bar off, so it is held see-through -- its alpha 0, and
-- the game's own write of it (ApplyAlpha(1) as each cast starts: once a cast, its fade an animation, no write a
-- frame) answered by a post-hook, counted (Perf.WriteBack). Never Show / Hide or a key of the game's; its 1 given
-- back when off.
-- (2.1.0; the user, 2026-10-31: "the Cast Interrupted animation is still playing on my Normal Cast bar, and not on the
-- Castbar attached to the Personal Nameplate") an interrupt or a fail holds the bar up by an animation of its own
-- alpha (HoldFadeOutAnim: 1 for a second, then out; a landed cast's FadeOutAnim the same), which the engine lays over
-- the alpha set, past the post-hook: its fades stopped as the game plays them (once a cast's end, counted). The cut
-- plays on the display's own bar (CastFX)
-- (2.1.95) the hold itself is one system with Unit Frames' detached target cast bar: MelloUI.CastHold
-- (Modules/CastBars.lua), lifted from here as it was
local function HoldGameCast(on)
	local hold = MelloUI.CastHold
	if hold then
		hold.Hold(rawget(_G, "PlayerCastingBarFrame"), on, "PersonalDisplay: the game's cast bar", StillCasting)
	end
end

local function CastHeld()
	return On() and Db().hideCastBar ~= false
end

-- Heal Light From Your Character (the user, 2026-10-12: "this casting animation that we have for Frame Effects, to
-- be anchored on the stomach of my Character, and after the cast is done, shoot the healing animation from my
-- stomach onto the Party/Raid Frames"): Heal Flight's charge placed at the character's middle (MelloUI.FrameFX's
-- SetChargePlace: the flight leaves from there), the place worked out as the bars' (the screen's middle, the bars'
-- top under the feet, the zoom); Heal Flight's own settings (its look, Flying Light) as they are
local function ChargePlace(C)
	local ui = S.ui
	if not (ui and On() and ui.holder:IsShown()) then
		return false
	end
	local l, b, r, t = FX.Rect(ui.float)
	local ml, mb, mr, mt = FX.Rect(UIParent)
	if not (l and b and r and t and ml) then
		return false
	end
	local mx, my = (ml + mr) / 2, (mb + mt) / 2
	local x = mx + ((l + r) / 2 - mx) * T.stomach
	local y = my + (t - my) * T.stomach
	local s = math.max(T.chargeMin, math.min(T.chargeMax, T.charge * Zoom.Factor()))
	C.ix, C.iy, C.isz = x, y, s
	C.bl, C.br, C.bb, C.bt = x - s * 0.9, x + s * 0.9, y - s * 0.35, y + s * 0.35
	C.fill = nil
	return true
end

local function ChargeFrom()
	if FX and FX.SetChargePlace then
		FX.SetChargePlace((On() and Db().healFrom ~= false) and ChargePlace or nil)
	end
end

--------------------------------------------------------------------------------
-- Big Cooldowns (the user, 2026-10-12: "How would it make sense to add aditional effects like big cooldowns ... not
-- add more bars"; their pick C with B's icons of prd_cooldowns, the icons "above the hp bar center aligned", "Also
-- effects like recklessness and shield block"): the buffs you give yourself on a cooldown (CooldownSpells.lua, the
-- client's own spell data, Tools/personal_cooldowns.py: immunity, fortify, more health, block, evasion, offence),
-- begun by your own cast (its spell ID plain; how long from the data), ended by its time or by its aura going (an aura
-- of its kind seen just after the cast is its own). Above the health bar, centred, every one's icon with the game's
-- sweep and its seconds (the engine's timer text), the most important kind first (an immunity, offence last).
-- (2.1.20; the user's picks of 2026-11-08, BuildData/output/swing_cooldowns_sketch: "D", "Square", and seen in game
-- the same day: "scrap the duration bar, just make sure that the duration text is looking the same as it does on the
-- debuffs") each icon square in the gilded rim, its seconds the nameplate debuffs' own -- their bare seconds, their
-- colours by the time left, their face, size and outline (Auras' M.TimeFont) -- shown whatever Percent And Spell Text
-- says (that switch had hidden them); with Over The Personal Display the crest: one row on the bar, the swing badge in its
-- middle and the cooldowns beside it, the first on its right, then its left, in turn (Cds.X). Nothing
-- drawn on your character (the user, 2026-10-12: "lets scrap this idea of those visual cooldown effects on my
-- character ... the only thing i like to keep are the Big Cooldown Icons above the Personal Resource Healthbar").
-- Nothing per frame in Lua; nothing made at login (each icon the first time one is needed, then kept).
-- (1.2.0, the user's pick of 2026-10-22: BuildData/output/animation_previews/more_anims.html, "yes to all") Its motion:
-- an icon pops in with a ring of light, the row glides as icons come and go, its last T.cdEmber seconds in ember (the
-- ring and the seconds: personalLow), a flash and a shrink as it ends (its time, or its aura gone). Each icon is its
-- cooldown's from start to end (e.icon), not the row's n-th; Lua each frame only while one moves (Anim:Drive), the
-- moves from the times they began (Cds.Place); Reduce Motion: in place at once
--------------------------------------------------------------------------------
local CDS, CD_LASTS = ns and ns.Cooldowns or {}, ns and ns.CooldownLasts or {}
local CD_PRIO = { I = 1, F = 2, L = 3, B = 4, E = 5, O = 6 }

local function CdsOn()
	return On() and Db().cooldowns ~= false
end

-- the order shown: the most important kind first, then the newest
local function CdOrder(a, b)
	local pa, pb = CD_PRIO[a.kind] or 9, CD_PRIO[b.kind] or 9
	if pa ~= pb then
		return pa < pb
	end
	return a.start > b.start
end

local function SpellIcon(spell)
	local api = _G.C_Spell
	local fn = api and api.GetSpellTexture or _G.GetSpellTexture
	local ok, tex = false, nil
	if type(fn) == "function" then
		ok, tex = pcall(fn, spell)
	end
	return ok and tex or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- one of them up (cast again: its time from now)
function Cds.Start(spell, now)
	local kind = CDS[spell]
	if not (kind and S.ui and CdsOn()) then
		return
	end
	now = now or GetTime()
	local entry
	for _, e in ipairs(S.cds) do
		if e.spell == spell and not e.leaving and not e.row then
			entry = e
		end
	end
	if not entry then
		entry = { spell = spell }
		S.cds[#S.cds + 1] = entry
	end
	local dur = CD_LASTS[spell] or 0
	entry.kind, entry.start, entry.dur, entry.aura = kind, now, dur, nil
	entry.ends = now + (dur > 0 and dur or T.cdUntilUsed)
	entry.ember = false
	if entry.icon then
		Cds.Ember(entry.icon, false)
	end
	C_Timer.After(entry.ends - now + 0.05, Cds.Expire)
	if dur > T.cdEmber then
		C_Timer.After(dur - T.cdEmber, Cds.EmberDue)
	end
	Cds.Refresh()
end

-- one at its end (its time, or its aura gone): its flash and shrink, then away (Reduce Motion: away at once)
function Cds.End(e)
	local ic = e.icon
	if ic and not Anim.reduceMotion then
		e.leaving = true
		ic.endAt = GetTime()
		Cds.Move(ic)
		C_Timer.After(T.cdEnd + 0.02, Cds.Gone)
		return
	end
	Cds.Release(e)
	for i = #S.cds, 1, -1 do
		if S.cds[i] == e then
			table.remove(S.cds, i)
		end
	end
end

-- (C_Timer.After) the ones whose end has played taken off
function Cds.Gone()
	local now = GetTime()
	for i = #S.cds, 1, -1 do
		local e = S.cds[i]
		if e.leaving and (not e.icon or now + 0.01 >= (e.icon.endAt or 0) + T.cdEnd) then
			Cds.Release(e)
			table.remove(S.cds, i)
		end
	end
end

-- the ones whose time is over: their end
function Cds.Expire()
	local now, changed = GetTime(), false
	for i = #S.cds, 1, -1 do
		local e = S.cds[i]
		if not e.leaving and e.ends <= now + 0.01 then
			Cds.End(e)
			changed = true
		end
	end
	if changed then
		Cds.Refresh()
	end
end

-- (C_Timer.After) the ones in their last T.cdEmber seconds: ember
function Cds.EmberDue()
	local now = GetTime()
	for _, e in ipairs(S.cds) do
		if e.icon and not e.ember and not e.leaving and now + 0.01 >= e.ends - T.cdEmber then
			e.ember = true
			Cds.Ember(e.icon, true)
		end
	end
end

-- (UNIT_AURA) an aura of a cooldown's kind just after its cast: its own; its own taken: it ends there
function Cds.Aura(info)
	if #S.cds == 0 or type(info) ~= "table" then
		return
	end
	local now, changed = GetTime(), false
	-- (1.2.3, the user's error: Forever hands a whole list over secret -- a secret one read as nothing, as AuraNews;
	-- a cooldown whose own aura's going is not told ends at its time)
	local added, removed = info.addedAuras, info.removedAuraInstanceIDs
	if not Secret(added) and type(added) == "table" then
		for _, aura in ipairs(added) do
			local id, spell = aura.auraInstanceID, aura.spellId
			local kind = not Secret(spell) and CDS[spell]
			if kind and not Secret(id) then
				for _, e in ipairs(S.cds) do
					if e.aura == nil and e.kind == kind and now - e.start <= T.cdLink then
						e.aura = id
						break
					end
				end
			end
		end
	end
	if not Secret(removed) and type(removed) == "table" then
		for _, r in ipairs(removed) do
			if not Secret(r) then
				for i = #S.cds, 1, -1 do
					local e = S.cds[i]
					if e and e.aura == r and not e.leaving then
						Cds.End(e)
						changed = true
					end
				end
			end
		end
	end
	if changed then
		Cds.Refresh()
	end
end

-- an icon (made the first time one is needed, kept, used again): (2.1.20) the spell's icon square in the gilded rim
-- (the display's own, W.RimArt; an ember rim over it for the last seconds), its seconds on top as the nameplate
-- debuffs' (the engine counts them on a hidden timer bar), its light (the pop's ring and the end's flash)
function Cds.SetIcon(ic, tex)
	ic.icon:SetTexture(tex)
end

-- one icon on `parent` (Cds.Make: the live row's; 2.1.73: the configurator's stage's too)
function Cds.New(parent)
	local ic = CreateFrame("Frame", nil, parent)
	ic:SetSize(T.cdIcon, T.cdIcon)
	ic:EnableMouse(false)   -- (the pointer passes through the display to the world)
	ic.icon = ic:CreateTexture(nil, "ARTWORK")
	ic.icon:SetAllPoints(ic)
	ic.icon:SetTexCoord(T.cdCrop, 1 - T.cdCrop, T.cdCrop, 1 - T.cdCrop)
	ic.SetIcon = Cds.SetIcon
	local rim = CreateFrame("Frame", nil, ic)
	rim:SetPoint("TOPLEFT", ic, "TOPLEFT", -T.cdRim, T.cdRim)
	rim:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", T.cdRim, -T.cdRim)
	rim:SetFrameLevel(ic:GetFrameLevel() + 3)
	rim.art = rim:CreateTexture(nil, "OVERLAY")
	rim.art:SetAllPoints(rim)
	W.RimArt(rim.art, T.cdRim)
	rim.ember = rim:CreateTexture(nil, "OVERLAY", nil, 1)
	rim.ember:SetAllPoints(rim)
	W.RimArt(rim.ember, T.cdRim, true)
	rim.ember:Hide()
	ic.rim = rim
	local top = CreateFrame("Frame", nil, ic)
	top:SetAllPoints(ic)
	top:SetFrameLevel(ic:GetFrameLevel() + 2)
	local timer = CreateFrame("StatusBar", nil, top)
	timer:SetAlpha(0)   -- (its seconds only: the engine counts them)
	ic.timer = timer
	local secs = top:CreateFontString(nil, "OVERLAY")
	Cds.TimeFont(secs, T.cdIcon)
	secs:SetTextColor(1, 1, 1)   -- (a client without the time-left colours)
	secs:SetPoint("CENTER", ic, "CENTER", 0, 0)
	ic.top, ic.secs = top, secs
	-- (2.1.20: the nameplate debuffs' bare seconds and colours by the time left)
	ic.timed = Anim:TimerText(secs, timer, { formatter = Anim:RawSeconds(), colours = Anim:TimeLeftColours() })
	ic.flare = Spark(top, "OVERLAY", 7, "glow_white.tga", SB.GOLD)
	ic.flare:SetPoint("CENTER", ic, "CENTER", 0, 0)
	ic.flare:SetSize(T.cdIcon * 2.2, T.cdIcon * 2.2)
	ic.flare:SetAlpha(0)
	return ic
end

function Cds.Make()
	local ic = Cds.New(S.ui.float)
	S.cdIcons[#S.cdIcons + 1] = ic
	return ic
end

-- a free icon, else a new one
function Cds.Take()
	local spare = S.cdSpare
	local ic = spare[#spare]
	if ic then
		spare[#spare] = nil
		return ic
	end
	return Cds.Make()
end

-- an entry's icon put away and freed
function Cds.Release(e)
	local ic = e.icon
	if not ic then
		return
	end
	e.icon = nil
	Anim:Stop(ic, "drive")
	Anim:StopTimer(ic.timer)
	ic.popAt, ic.glideAt, ic.endAt = nil, nil, nil
	Cds.Ember(ic, false)
	ic:SetAlpha(1)
	ic.flare:SetAlpha(0)
	ic:Hide()
	S.cdSpare[#S.cdSpare + 1] = ic
end

-- (2.1.20) an icon's seconds in the nameplate debuffs' face, size and outline for its size (on the icon's text layer,
-- which keeps the display's units: the icon's size on screen)
function Cds.TimeFont(fs, size)
	local A = MelloUI.modules.Auras
	if A and A.TimeFont then
		A.TimeFont(fs, size)
	else
		StyleText(fs, T.text - 1)
	end
end

-- an icon in ember (its last seconds) or back to its own look: (2.1.20) the ember rim over the gilded one (its seconds
-- keep the debuffs' colours by the time left: red by then)
function Cds.Ember(ic, on)
	local c = on and MelloUI.Meaning.personalLow or nil
	ic.rim.ember:SetShown(c ~= nil)
	if c then
		ic.rim.ember:SetVertexColor(c[1], c[2], c[3])
	end
end

-- an icon where its moves have it now (from the times they began): the pop's scale and ring of light, the glide's
-- place, the end's flash, shrink and fade. Its offsets in its own units (it is scaled: Big Cooldown Size times the
-- pop), its seconds kept at the display's text size
local function OutBack(t)
	local y = t - 1
	return 1 + 2.9 * y * y * y + 1.9 * y * y
end

function Cds.Place(ic)
	local now = GetTime()
	local sc, x, flare, alpha = 1, ic.toX, 0, 1
	if ic.popAt then
		local t = (now - ic.popAt) / T.cdPop
		if t < 1 then
			sc = math.max(0.05, OutBack(t))
			flare = 0.7 * (1 - t)
		else
			ic.popAt = nil
		end
	end
	if ic.glideAt then
		local t = (now - ic.glideAt) / T.cdGlide
		if t < 1 then
			x = ic.fromX + (ic.toX - ic.fromX) * Anim.easing.outCubic(t)
		else
			ic.glideAt = nil
		end
	end
	if ic.endAt then
		local t = math.min(1, (now - ic.endAt) / T.cdEnd)
		sc, alpha, flare = 1 - 0.4 * t, 1 - t, 0.85 * (1 - t)
		ic.flare:SetVertexColor(1, 1, 1)
	else
		ic.flare:SetVertexColor(SB.GOLD[1], SB.GOLD[2], SB.GOLD[3])
	end
	ic.x = x
	local k = ic.k
	ic:SetScale(k * sc)
	ic.top:SetScale(1 / k)
	ic:SetAlpha(alpha)
	ic:ClearAllPoints()
	if ic.row == "track" then
		-- (2.1.24, Tracked Spells) hung under the cast bar's place (`above`: its painted foot), clear of a cast
		ic:SetPoint("TOP", S.ui.cast.strip.fill, "BOTTOM", x / sc, -(ic.above / (k * sc) + (T.trackDrop + T.cdRim) / sc))
	else
		-- (2.1.20: its rim's depth under it too, so the rim stands on the bar's top, never over it; 2.1.73: on its row's
		-- frame -- over the health bar, or at the Designer's place: Cds.Anchor)
		ic:SetPoint("BOTTOM", S.ui.cdRow, "BOTTOM", x / sc, T.cdRim / sc)
	end
	ic.flare:SetAlpha(flare)
end

local function CdStep(ic)
	Cds.Place(ic)
end

-- an icon's moves run (Lua each frame until the last of them ends), or laid in place
function Cds.Move(ic)
	local now, last = GetTime(), 0
	if ic.popAt then
		last = math.max(last, ic.popAt + T.cdPop - now)
	end
	if ic.glideAt then
		last = math.max(last, ic.glideAt + T.cdGlide - now)
	end
	if ic.endAt then
		last = math.max(last, ic.endAt + T.cdEnd - now)
	end
	if last > 0 then
		Anim:Drive(ic, CdStep, last + 0.02, "linear")
	else
		Cds.Place(ic)
	end
end

-- the row above the health bar, centred: every one up, the most important first, each its own icon -- a new one pops
-- in at its place, the others glide to theirs; one leaving stays where it is for its end. (Big Cooldown Size, the
-- user's video of 2026-10-12: "i need a slider to resize the Big Cooldown icons above my HP bar") Each icon scaled
-- from its made size, its rim, sweep and the gap with it; its seconds kept at the display's text size (over a larger
-- icon they fit inside it, not over the next one's), the row's place over the bar unchanged
-- (2.1.20, the crest) the swing badge's half width on the row, in the display's units, while the crest holds it (Over
-- The Personal Display, the swing badge on), else nil: the row centred as before
function Cds.Crest()
	if not (Db().swingOver == true and SwingOn() and SB and SB.T and SB.PlateScale) then
		return nil
	end
	-- (2.1.73: the badge or the row at a place of the Designer's: each where it was put, the row centred)
	if Places.Get("swing") or Places.Get("cooldowns") then
		return nil
	end
	return SB.T.badge * SB.PlateScale() / 2
end

-- (2.1.73) the row's frame round its `n` icons at their size `k`: its foot over the health bar's painted top (the
-- rims stand there, the lift over them scaled with the icons), or at the Designer's place
function Cds.Anchor(ui)
	local row = ui and ui.cdRow
	if not row then
		return
	end
	local n, k = ui.cdN or 0, ui.cdK or 1
	local half = Cds.Crest()
	local w = math.max(1, n) * (T.cdIcon + 2 * T.cdRim + T.cdGap) - T.cdGap
	if half and n > 0 then
		w = 2 * math.abs(Cds.X(n, n, k)) + T.cdIcon + 2 * T.cdRim   -- (the crest: the outermost icon's reach both ways)
	end
	row:SetSize(math.max(1, w * k), (T.cdIcon + 2 * T.cdRim) * k)
	local fill = ui.health.strip.fill
	local place = Places.Get("cooldowns")
	if place then
		Places.Lay(row, fill, place)
	else
		row:ClearAllPoints()
		row:SetPoint("BOTTOM", fill, "TOP", 0, Dress.Reach(ui.health) + T.cdLift * k)
	end
end

-- the i-th of n icons' place on the row (its own units: Big Cooldown Size scales it): centred, or (the crest) beside
-- the badge -- the first on its right, the second on its left, and so on
function Cds.X(i, n, k)
	local step = T.cdIcon + 2 * T.cdRim + T.cdGap
	local half = Cds.Crest()
	if not half then
		return (i - (n + 1) / 2) * step
	end
	local slot, side = math.floor((i - 1) / 2), (i % 2 == 1) and 1 or -1
	return side * ((half + T.crestGap) / k + T.cdIcon / 2 + T.cdRim + slot * step)
end

-- one row's icons laid (`row` "track": Tracked Spells' row under the bars, centred, no crest; nil: Big Cooldowns'),
-- `above` the painted reach their place hangs on (the health bar's over its fill; the cast bar's under it)
local function LayRow(list, n, k, above, row)
	local motion = not Anim.reduceMotion
	local now = GetTime()
	local step = T.cdIcon + 2 * T.cdRim + T.cdGap
	for i = 1, #list do
		local e = list[i]
		if i > n then
			Cds.Release(e)
		else
			local ic = e.icon
			local x = row and (i - (n + 1) / 2) * step or Cds.X(i, n, k)
			if not ic then
				ic = Cds.Take()
				e.icon = ic
				ic:SetIcon(SpellIcon(e.spell))
				Cds.Ember(ic, e.ember == true)
				ic.toX, ic.x, ic.glideAt, ic.endAt = x, x, nil, nil
				ic.popAt = motion and now or nil
				ic:SetAlpha(1)
				ic:Show()
			elseif x ~= ic.toX then
				if motion then
					ic.fromX, ic.toX, ic.glideAt = ic.x or x, x, now
				else
					ic.toX = x
				end
			end
			ic.k, ic.above, ic.row = k, above, row
			Cds.TimeFont(ic.secs, T.cdIcon * k)   -- (2.1.20: the debuffs' size for its size, their face as it is now)
			if e.dur > 0 then
				Anim:Timer(ic.timer, e.ends - e.start, false, e.start)
				ic.secs:SetShown(ic.timed and true or false)   -- (2.1.20: not Percent And Spell Text's)
			else
				Anim:StopTimer(ic.timer)
				ic.secs:Hide()
			end
			Cds.Move(ic)
		end
	end
end

function Cds.Icons()
	local ui = S.ui
	local k = math.max(12, math.min(40, Num(Db().cdSize) or T.cdIcon)) / T.cdIcon
	local above = Dress.Reach(ui.health)
	local _, below = Dress.Reach(ui.cast)
	ui.cdN, ui.cdK = math.min(#S.cdOrder, T.cdMax), k   -- (2.1.73: the row's frame round them -- Cds.Anchor)
	Cds.Anchor(ui)
	LayRow(S.cdOrder, math.min(#S.cdOrder, T.cdMax), k, above, nil)
	LayRow(S.trackOrder, math.min(#S.trackOrder, T.trackMax), k * T.trackShare, below, "track")
	-- (the size changed: the ones leaving keep their place at the new size)
	for _, e in ipairs(S.cds) do
		if e.leaving and e.icon then
			local tracked = e.row == "track"
			e.icon.k, e.icon.above = tracked and k * T.trackShare or k, tracked and below or above
		end
	end
end

-- the row again (the ones leaving out of it)
function Cds.Refresh()
	if not S.ui then
		return
	end
	wipe(S.cdOrder)
	wipe(S.trackOrder)
	for _, e in ipairs(S.cds) do
		if not e.leaving then
			local list = e.row == "track" and S.trackOrder or S.cdOrder
			list[#list + 1] = e
		end
	end
	table.sort(S.cdOrder, CdOrder)
	table.sort(S.trackOrder, Track.Order)
	Cds.Icons()
end

-- all put away at once (off, the preview's end); `which` "cd": Big Cooldowns' only, "track": Tracked Spells' only
function Cds.Off(which)
	for i = #S.cds, 1, -1 do
		local e = S.cds[i]
		local tracked = e.row == "track"
		if not which or (which == "track") == tracked then
			Cds.Release(e)
			table.remove(S.cds, i)
		end
	end
	Cds.Refresh()
end

--------------------------------------------------------------------------------
-- Tracked Spells (2.1.24; a player, S1lver, 2026-11-08: "is it possible to track specific spells like the cooldown
-- manager does. would love to see priest weakened soul near my char"; the user's picks of
-- BuildData/output/copychat_tracked_sketch: B, their own smaller row under the bars; a debuff's rim gold, like the
-- rest). The spells you tick (Tracked Spells, Big Cooldowns' tab) show in a row of Big Cooldowns' own icons under the
-- bars while they last on you, the oldest on the left, each with its seconds. Your class's list: TrackedSpells.lua
-- (Tools/group_spells_forever.py, from the client's own spell data: the short auras of your class that can land on
-- you, and the casts that put each on -- Weakened Soul by Power Word: Shield), Big Cooldowns' own spells left out.
-- How one is seen: an aura update of yours read plain (out of a fight) names it, with its own time -- another priest's
-- shield on you too; in a fight Forever hands those lists over secret, so a cast of yours that puts one on counts when
-- an aura update of yours with something added comes within T.trackLink (it landed on you, not on someone else), its
-- time then the data's. One ends at its time, or when its aura is seen going (Cds.Aura).
-- Nothing at login: the list read the first time it is needed; nothing made per event.
--------------------------------------------------------------------------------
local TRACKED = ns and ns.TrackedSpells or {}

-- the oldest on the left
function Track.Order(a, b)
	return a.start < b.start
end

-- your class's list, Big Cooldowns' own spells left out, and its aura and cast indexes (read once)
function Track.List()
	if S.trackList then
		return S.trackList
	end
	local _, class = UnitClass("player")
	local list, byAura, byCast = {}, {}, {}
	for _, row in ipairs(type(class) == "string" and not Secret(class) and TRACKED[class] or {}) do
		local big = false
		for _, cast in ipairs(row[5]) do
			big = big or CDS[cast] ~= nil
		end
		if not big then
			list[#list + 1] = row
			for _, id in ipairs(row[4]) do
				byAura[id] = row
			end
			for _, cast in ipairs(row[5]) do
				local l = byCast[cast]
				if not l then
					l = {}
					byCast[cast] = l
				end
				l[#l + 1] = row
			end
		end
	end
	S.trackList, S.trackByAura, S.trackByCast = list, byAura, byCast
	return list
end

-- the ticked ones (by their main spell) -- nil while none is
local function Picked()
	local t = Db().tracked
	return (type(t) == "table" and next(t) ~= nil) and t or nil
end

local function TrackOn()
	return On() and (Picked() ~= nil or Track.Names() ~= nil) and not S.preview
end

-- one up (again: its time from now). `secs` its length, `ends` its end when the game told it, `aura` its instance
function Track.Up(row, secs, ends, aura)
	local spell, now, byName = row[1], GetTime(), row.byName
	local entry
	for _, e in ipairs(S.cds) do
		if e.row == "track" and not e.leaving and e.byName == byName and (byName or e.spell == spell) then
			entry = e
		end
	end
	if not entry then
		entry = { spell = spell, row = "track", byName = byName }   -- (byName: Track By Name's, its name lowered)
		S.cds[#S.cds + 1] = entry
	end
	local dur = secs and secs > 0 and secs or row[3]
	ends = ends and ends > now and ends or now + dur
	entry.kind, entry.dur, entry.ends, entry.aura = row[2], dur, ends, aura
	entry.start = ends - dur
	entry.ember = false
	if entry.icon then
		Cds.Ember(entry.icon, false)
	end
	C_Timer.After(ends - now + 0.05, Cds.Expire)
	if ends - now > T.cdEmber then
		C_Timer.After(ends - now - T.cdEmber, Cds.EmberDue)
	end
end

-- (UNIT_SPELLCAST_SUCCEEDED, its spell ID plain) a cast that puts a tracked one on: waits for an aura of yours
function Track.Cast(spell)
	if not TrackOn() then
		return
	end
	Track.List()
	if S.trackByCast[spell] then
		S.trackWait.at, S.trackWait.spell = GetTime(), spell
	end
end

-- a plain number the game handed, else nil
local function PlainNum(v)
	return (not Secret(v) and type(v) == "number") and v or nil
end

-- (UNIT_AURA) a tracked one named in an update read plain (its own time), or a cast's, an update with something added
-- coming just after it
function Track.Aura(info)
	if type(info) ~= "table" or not TrackOn() then
		return
	end
	Track.List()
	local picked, wait, now = Picked() or Track.NONE, S.trackWait, GetTime()
	local waiting = wait.spell and now - wait.at <= T.trackLink
	local added, changed = info.addedAuras, false
	if Secret(added) then
		-- (in a fight: something was added, what is not told -- the cast waiting landed on you)
		if waiting then
			for _, row in ipairs(S.trackByCast[wait.spell] or {}) do
				if picked[row[1]] then
					Track.Up(row)
					changed = true
				end
			end
			wait.spell = nil
		end
	elseif type(added) == "table" and #added > 0 then
		for _, aura in ipairs(added) do
			local row = S.trackByAura[PlainNum(aura.spellId) or -1]
			if row and picked[row[1]] then
				Track.Up(row, PlainNum(aura.duration), PlainNum(aura.expirationTime), PlainNum(aura.auraInstanceID))
				changed = true
			end
		end
		wait.spell = nil   -- (the list told what landed: a cast on someone else puts nothing here)
	end
	if Track.Names() and Track.ByName() then
		changed = true
	end
	if changed then
		Cds.Refresh()
	end
end

-- the setting changed: the ones no longer ticked away
function Track.Changed()
	local picked = Picked()
	local gone = false
	for _, e in ipairs(S.cds) do
		if e.row == "track" and not e.leaving then
			local keep
			if e.byName then
				keep = Track.HasName(e.byName)
			else
				keep = picked and picked[e.spell]
			end
			if not keep then
				Cds.End(e)
				gone = true
			end
		end
	end
	-- (a name just added: one already on you shows now)
	if TrackOn() and Track.Names() and Track.ByName() then
		gone = true
	end
	if gone then
		Cds.Refresh()
	end
end

-- (the option: Tracked Spells' rows on the page) your class's list, a switch each with the spell's picture
local ROW_ICON = 18
function Track.Height()
	return math.max(1, #Track.List()) * W.ROW_HEIGHT
end

function Track.Build(canvas)
	local list = Track.List()
	if #list == 0 then
		W.Row(canvas, 0, W.ROW_HEIGHT, TEXT.trackNone, nil, nil)
		return
	end
	for i, row in ipairs(list) do
		local spell = row[1]
		local api = _G.C_Spell
		local okN, name = false, nil
		if api and api.GetSpellName then
			okN, name = pcall(api.GetSpellName, spell)
		end
		name = (okN and type(name) == "string" and not Secret(name)) and name or tostring(spell)
		local hint = W.Tr(row[2] == "d" and TEXT.trackDebuff or TEXT.trackBuff):format(row[3])
		local r = W.ToggleRow(canvas, (i - 1) * W.ROW_HEIGHT, name, hint, nil, function()
			local t = Db().tracked
			return type(t) == "table" and t[spell] == true
		end, function(v)
			local db = Db()
			if type(db.tracked) ~= "table" then
				db.tracked = {}
			end
			db.tracked[spell] = v and true or nil
			MelloUI:NotifySettingChanged("PersonalDisplay", "tracked", db.tracked)
		end, { indent = ROW_ICON + 6 })
		local box = W.IconBox(r, ROW_ICON, SpellIcon(spell))
		box:SetPoint("LEFT", r, "LEFT", 12, 0)
	end
end

--------------------------------------------------------------------------------
-- Track By Name (2.1.26; Naz on Discord: Fingers of Frost, a talent Forever's server adds, which the client's own
-- spell data -- Tracked Spells' list -- never holds; the user: "Track by name"). The names you add (db.trackNames, as
-- typed; a spell ID typed is kept as its spell's name) show in Tracked Spells' row while an aura of that name lasts on
-- you, a buff or a debuff, with its own time. Each aura update of yours asks the game for an aura of each name
-- (C_UnitAuras.GetAuraDataBySpellName): out of a fight it always answers; in one only for the spells it flags as never
-- secret, the rest answer nothing -- so nothing there ends one either, unless that name has been told in a fight
-- before (S.trackPlain: then nothing is its going), its time ends it otherwise. An aura with no time of its own (a
-- stance, a form) is not shown: the row is for what wears off. A ticked spell of the list showing the same aura wins.
--------------------------------------------------------------------------------
Track.NONE = {}   -- (an empty list, read only)
Track.FILTERS = { "HELPFUL", "HARMFUL" }

-- the names added, as typed (nil while none is)
function Track.Names()
	local t = Db().trackNames
	return (type(t) == "table" and #t > 0) and t or nil
end

function Track.HasName(key)
	for _, name in ipairs(Track.Names() or Track.NONE) do
		if type(name) == "string" and name:lower() == key then
			return true
		end
	end
	return false
end

-- an aura of that name on you, read plain: its data and its kind ("b" a buff, "d" a debuff) -- nil while the game
-- tells none (none there, or a secret one in a fight)
function Track.Find(name)
	local api = _G.C_UnitAuras
	local get = api and api.GetAuraDataBySpellName
	if type(get) ~= "function" then
		return nil
	end
	for i = 1, #Track.FILTERS do
		local ok, aura = pcall(get, "player", name, Track.FILTERS[i])
		if ok and type(aura) == "table" and not Secret(aura) and PlainNum(aura.spellId) then
			return aura, i == 1 and "b" or "d"
		end
	end
	return nil
end

-- every name asked: up (new, or its end moved), or ended when the game said plainly it is gone; true when the row
-- changed
function Track.ByName()
	Track.List()
	S.trackNameRows = S.trackNameRows or {}
	S.trackPlain = S.trackPlain or {}
	local picked, fight, changed = Picked() or Track.NONE, InCombatLockdown(), false
	for _, name in ipairs(Track.Names() or Track.NONE) do
		if type(name) == "string" and name ~= "" then
			local key = name:lower()
			local aura, kind = Track.Find(name)
			local spell = aura and PlainNum(aura.spellId)
			local dur, ends = aura and PlainNum(aura.duration), aura and PlainNum(aura.expirationTime)
			local listed = spell and S.trackByAura[spell]
			if fight and aura then
				S.trackPlain[key] = true
			end
			local entry
			for _, e in ipairs(S.cds) do
				if e.row == "track" and e.byName == key and not e.leaving then
					entry = e
				end
			end
			if aura and dur and dur > 0 and ends and not (listed and picked[listed[1]]) then
				local id = PlainNum(aura.auraInstanceID)
				if not (entry and math.abs(entry.ends - ends) < 0.05 and entry.aura == id) then
					local row = S.trackNameRows[key] or { byName = key }
					S.trackNameRows[key] = row
					row[1], row[2], row[3] = spell, kind, dur
					Track.Up(row, dur, ends, id)
					changed = true
				end
			elseif entry and not aura and (not fight or S.trackPlain[key]) then
				Cds.End(entry)
				changed = true
			end
		end
	end
	return changed
end

-- a typed name or spell ID: the name kept (an ID's spell name; a name as typed), nil when nothing was typed or the
-- name is in the list already
function Track.Resolve(typed)
	typed = type(typed) == "string" and typed:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if typed == "" then
		return nil
	end
	local id = tonumber(typed)
	if id then
		local api = _G.C_Spell
		local ok, name = false, nil
		if api and api.GetSpellName then
			ok, name = pcall(api.GetSpellName, id)
		end
		typed = (ok and type(name) == "string" and not Secret(name) and name ~= "") and name or typed
	end
	if Track.HasName(typed:lower()) then
		return nil
	end
	return typed
end

function Track.SaveNames(list)
	MelloUI:NotifySettingChanged("PersonalDisplay", "trackNames", #list > 0 and list or nil)
end

function Track.AddName(typed)
	local name = Track.Resolve(typed)
	if not name then
		return false
	end
	local list = {}
	for _, n in ipairs(Track.Names() or Track.NONE) do
		list[#list + 1] = n
	end
	list[#list + 1] = name
	Track.SaveNames(list)
	return true
end

function Track.RemoveName(i)
	local list = {}
	for j, n in ipairs(Track.Names() or Track.NONE) do
		if j ~= i then
			list[#list + 1] = n
		end
	end
	Track.SaveNames(list)
end

-- (the option: its rows on the page) the box to add a name, then a row per name with its picture and Remove
function Track.NamesHeight()
	return (1 + #(Track.Names() or Track.NONE)) * W.ROW_HEIGHT
end

-- (2.1.105: the box and the rows are W.SpellList's, as the Tracking reminder's)
function Track.BuildNames(canvas)
	W.SpellList(canvas, { label = TEXT.trackNameLabel, tip = TEXT.trackNameTip, hint = TEXT.trackNameHint,
		add = TEXT.trackNameAdd, remove = TEXT.trackNameRemove, rowTip = TEXT.trackNamed,
		names = function()
			return Track.Names() or Track.NONE
		end,
		added = Track.AddName, removed = Track.RemoveName, icon = SpellIcon, height = Track.NamesHeight })
end

-- (0.21.0, the user 2026-10-12: "the swing timer needs to hide if im using the new ones") the game's own swing timers
-- held off while the swing badge shows the swing (their CVar, the player's own value given back); MelloUI's Swing
-- Timers stand down by themselves (their RailsOn) and hold that CVar while they are on, so here only while they are off
local SWING_CVAR = "showSwingTimer"
local function HoldGameSwing()
	if not (M.db and MelloUI.HoldCVar) then
		return
	end
	local timers = MelloUI:GetModule("SwingTimers")
	local theirs = timers ~= nil and timers.isEnabled == true
	local function Hold()
		if theirs then
			-- (Swing Timers on: it holds them -- the player's own value, kept here while this held them, handed to it;
			-- never written back, or the game's would show beside the badge)
			if M.db.savedSwing ~= nil then
				if timers.db and timers.db.savedSwing == nil then
					timers.db.savedSwing = M.db.savedSwing
				end
				M.db.savedSwing = nil
			end
			return
		end
		MelloUI:HoldCVar(M.db, SWING_CVAR, "savedSwing", SwingOn(), "0")
	end
	if MelloUI.InCombat() and MelloUI.Kit and MelloUI.Kit.WhenOutOfCombat then
		MelloUI.Kit:WhenOutOfCombat(Hold, "Personal Display: the game's swing timers")
	else
		Hold()
	end
end

local function OnModule(name)
	if name == "SwingTimers" and On() then
		HoldGameSwing()
	end
end

-- the game's own display held off while this is on (its CVar, the player's own value given back); out of combat
local function HoldGame()
	if not (M.db and MelloUI.HoldCVar) then
		return
	end
	local function Hold()
		MelloUI:HoldCVar(M.db, GAME_CVAR, "savedGameDisplay", M.isEnabled, "0")
	end
	if MelloUI.InCombat() and MelloUI.Kit and MelloUI.Kit.WhenOutOfCombat then
		MelloUI.Kit:WhenOutOfCombat(Hold, "Personal Display: the game's own display")
	else
		Hold()
	end
end

local function Start()
	if not On() then
		return
	end
	local again = S.ui ~= nil
	local ui = Build()
	if not ui then
		return
	end
	Click.Make()   -- (2.1.21: while a click-cast addon is there; laid at the Place below)
	Click.Through()   -- (2.1.68: Click Through's wish, a profile's too)
	if again then
		-- (switched on again: what changed while it was off -- its border on the Look page, a profile's sizes; 2.1.65:
		-- its Percent Position, the percents' size and outline with it)
		Refit(ui)
		Pct.Style()
		LayStack(ui)
	end
	ui.holder:Show()
	ui.column.holder:Show()
	Events(true)
	if not S.hooked then
		S.hooked = true
		if rawget(_G, "JumpOrAscendStart") then
			hooksecurefunc("JumpOrAscendStart", OnJump)
		end
		-- (the zoom keys and the mouse wheel: CameraZoomIn / CameraZoomOut, the bindings')
		for _, name in ipairs({ "CameraZoomIn", "CameraZoomOut" }) do
			if rawget(_G, name) then
				hooksecurefunc(name, Zoom.Follow)
			end
		end
	end
	HoldGameCast(CastHeld())
	ChargeFrom()
	HoldGameSwing()
	Motion.Shown()
	Motion.HoldBanner()
	Refresh()
	Motion.SettleGo(MelloUI.InCombat(), true)
	Place()
	-- (with no zoom placed at yet, the one the camera comes to rest at)
	Zoom.FollowWorld()
end

--------------------------------------------------------------------------------
-- Preview (Core/Preview.lua, part "personal"): a made-up shield and casts on the solo scene's beats, plain amounts
--------------------------------------------------------------------------------

local function SampleHealth(pct)
	local ui = S.ui
	local power = S.previewPower or 100
	ui.health.bar:SetMinMaxValues(0, 100)
	ui.health.bar:SetValue(pct, EASE)
	Motion.Value(ui.health, 100, pct)
	Motion.Low(pct / 100)
	Motion.HealthMoment(pct / 100, S.samplePct ~= nil and pct > S.samplePct)
	S.samplePct = pct
	ui.health.text:SetFormattedText("%.0f%%", pct)
	Pct.Value(ui.health.value, math.floor(pct * T.sampleHealth / 100 + 0.5))   -- (2.1.70: a made-up amount)
	ui.power.bar:SetMinMaxValues(0, 100)
	ui.power.bar:SetValue(power, EASE)
	Motion.Value(ui.power, 100, power)
	Motion.Gain(100, power, nil)
	ui.power.text:SetFormattedText("%.0f%%", power)
	Pct.Value(ui.power.value, math.floor(power * T.samplePower / 100 + 0.5))
end

-- (the preview's own cast ended: a real one begun after the preview's stop left running)
local function PreviewCastOut()
	if S.preview then
		CastOut("land")
	end
end

local function SampleCast(spec)
	if spec then
		CastShow(spec[1], spec[2], false, SpellIcon(spec[3]))
		C_Timer.After(spec[2], PreviewCastOut)
	end
end

local function OnPreview(beat, _, n)
	if beat == "stop" then
		if S.preview then
			S.preview = false
			ShieldOff(true)
			CastOut()
			SB.Off()
			Cds.Off()
			Motion.LocEnd()
			S.previewPower, S.powerLast, S.lowWas = nil, nil, nil
			Refresh()
			if MelloUI.InCombat() then
				Motion.Settle(true)
			end
		end
		return
	end
	local P = MelloUI.Preview
	if not (On() and S.ui and P and P:Plays(PREVIEW_PART)) then
		return
	end
	if beat == "start" then
		S.preview = true
		ShieldOff(true)
		S.previewHealth, S.previewPower, S.powerLast, S.lowWas = SAMPLE.health, SAMPLE.power, nil, nil
		S.snap = true
		SampleHealth(S.previewHealth)
		S.snap = false
		Motion.SettleGo(false, true)
	elseif beat == "pull" then
		Motion.Settle(true)
		Cds.Start(SAMPLE.cooldowns.pull)
		if SwingOn() then
			SB.Start("main", SAMPLE.swing)
			SB.Start("off", SAMPLE.swing * 2)
		end
		S.previewParts = SAMPLE.parts
		Shield.Apply(SAMPLE.shield)
		SampleCast(SAMPLE.casts.pull)
	elseif beat == "hit" then
		local hurt = n == SAMPLE.crit and SAMPLE.critHurt or SAMPLE.hurt
		S.previewHealth = math.max(20, (S.previewHealth or SAMPLE.health) - hurt)
		S.previewPower = math.max(0, math.min(100, (S.previewPower or SAMPLE.power) + SAMPLE.gain - (SAMPLE.spend[n] or 0)))
		SampleHealth(S.previewHealth)
		if n == SAMPLE.crit then
			Motion.Heavy()
		end
		if SAMPLE.avoid[n] then
			Motion.Word(SAMPLE.avoid[n])
		end
		if n == SAMPLE.stun[1] and Motion.On("stun") then
			Motion.LocStart(nil, SAMPLE.stun[2], rawget(_G, "LOSS_OF_CONTROL_DISPLAY_STUN"))
		end
		local left = SAMPLE.hits[n]
		if left == 0 then
			Shield.Break()
		elseif left and S.shieldOn then
			Shield.Hit(left)
		end
		if SAMPLE.cooldowns[n] then
			Cds.Start(SAMPLE.cooldowns[n])
		end
		if n == SAMPLE.again then
			S.previewParts = SAMPLE.againParts
			Shield.Apply(SAMPLE.againAmount)
		end
		SampleCast(SAMPLE.casts[n])
		if SwingOn() then
			if SAMPLE.outcomes[n] then
				SB.Outcome(SAMPLE.outcomes[n][1], SAMPLE.outcomes[n][2])
			end
			SB.Start("main", SAMPLE.swing)
			if n % 2 == 0 then
				SB.Start("off", SAMPLE.swing * 2)
			end
		end
	elseif beat == "kill" then
		if S.shieldOn then
			Shield.Break()
		end
		SampleHealth(SAMPLE.health)
		Motion.Settle(false)
	end
end

--------------------------------------------------------------------------------
-- (2.1.20, the Animations page) each moment's Play (Core/Config.lua's CONFIG.Play, Preview:Once): played on the
-- display with plain sample numbers, as the preview's (your own health and power may be secret), the live ones read
-- again after it. Heal Light From Your Character plays Heal Effects' made-up heal
--------------------------------------------------------------------------------

local Moment = { LAST = 1.8, STEP = 0.1, at = 0 }

-- the moment over (a later play's due wins): the live numbers back, unless a preview scene took the display since
function Moment.End()
	if not S.momentOn or GetTime() < Moment.at - 0.05 then
		return
	end
	S.momentOn = nil
	local P = MelloUI.Preview
	if P and P:On() then
		return
	end
	S.preview = false
	S.previewPower, S.powerLast, S.lowWas, S.samplePct = nil, nil, nil, nil
	CastOut()
	Refresh()
end

-- the display there to play on: true, else it says why
function Moment.Ready()
	local ui = S.ui
	if not (On() and ui and ui.loc and ui.holder:IsVisible()) then
		MelloUI:Announce(TEXT.momentNone, "info")
		return false
	end
	return true
end

-- the sample numbers held for `seconds` (the live updates wait: S.preview)
function Moment.Start(seconds)
	S.preview, S.momentOn = true, true
	Moment.at = GetTime() + seconds
	C_Timer.After(seconds, Moment.End)
end

-- the bars at `health` % and `power` % at once, then at `health2` / `power2` a step later (what the moment shows)
function Moment.Bars(health, power, health2, power2)
	S.previewPower, S.samplePct = power, nil
	S.snap = true
	SampleHealth(health)
	S.snap = false
	Moment.next = { health2, power2 }
	C_Timer.After(Moment.STEP, Moment.Second)
end

function Moment.Second()
	local n = Moment.next
	Moment.next = nil
	if n and S.momentOn then
		S.previewPower = n[2]
		SampleHealth(n[1])
	end
end

-- a play of the bars' numbers: from health / power to health2 / power2
local function BarsPlay(health, power, health2, power2, extra)
	return function()
		if not Moment.Ready() then
			return false
		end
		Moment.Start(Moment.LAST)
		Moment.Bars(health, power, health2, power2)
		if extra then
			C_Timer.After(Moment.STEP, extra)
		end
		return true, Moment.LAST
	end
end

function Moment.SettleBack()
	Motion.SettleGo(MelloUI.InCombat())
end

Moment.PLAYS = {
	cast = function()
		if not Moment.Ready() then
			return false
		end
		local spec = SAMPLE.casts[7]
		Moment.Start(spec[2] + 1)
		SampleCast(spec)
		return true, spec[2] + 1
	end,
	chunk = BarsPlay(90, 70, 62, 70),
	lead = BarsPlay(45, 70, 80, 70),
	heavy = BarsPlay(85, 70, 55, 70, function() Motion.Heavy() end),
	spend = BarsPlay(100, 90, 100, 50),
	gain = BarsPlay(100, 25, 100, 70),
	avoid = function()
		if not Moment.Ready() then
			return false
		end
		Motion.Word("DODGE")
		return true, T.word + 0.4
	end,
	settle = function()
		if not Moment.Ready() then
			return false
		end
		Motion.SettleGo(true)
		C_Timer.After(1.2, Moment.SettleBack)
		return true, 2.4
	end,
	heal = function()
		local hf = MelloUI.modules.HealFlight
		local fn = hf and type(hf.Plays) == "table" and hf.Plays.heal
		if type(fn) ~= "function" then
			MelloUI:Announce(TEXT.momentHeal, "info")
			return false
		end
		return fn()
	end,
}

--------------------------------------------------------------------------------
-- The configurator's stage (2.1.73, the Personal Display Designer: docs/plans/personal-designer.md; the user,
-- 2026-11-22: "the personal nameplate section needs its own preview window like we already have for unitframes and
-- nameplates", then "everything at once" and "drag to move now"): the 'personal' wide kind of Core/ConfigPreview.lua,
-- the Unit & Group Frames designer's Personal. A copy of the display made by its own build (Make) and laid by its
-- own code -- the bars in the look they wear, the percents, the cast bar part way, the shield column beside them, the
-- swing badge and three big cooldowns, all at once; the values made up (no unit is read but your own power's kind).
-- The cast bar, the percents, the badge and the cooldowns' row dragged, put on a spot and sized: their places the
-- display's own (Places), the live display following them; the shield column picked (its place Edit Layout's). Made
-- with the page, never at login.
--------------------------------------------------------------------------------

do
	local CP = MelloUI.ConfigPreview
	local Fin = MelloUI.Safe.Finite
	local Stage = {
		HEALTH = 72, POWER = 55, CAST = 0.45, CAST_LEFT = "1.2", SHIELD = 0.6, SHIELD_TEXT = "600", SWING = 0.6,
		WEAPON = "Interface\\Icons\\INV_Sword_04",   -- (the nameplates' stage's)
		CDS = { 871, 1719, 2565 }, CD_SECS = { "12", "8", "" },   -- (the preview's: Shield Wall, Recklessness, Shield Block)
		PAD = 10, COL_GAP = 28, ROOM_TOP = 8, ROOM_BOTTOM = 22,
		MOVES = { cast = true, text = true, swing = true, cooldowns = true },
		SIZES = { swing = { min = 12, max = 64, step = 1 }, cooldowns = { min = 12, max = 40, step = 1 } },
		homes = {}, retry = setmetatable({}, { __mode = "k" }), parts = nil,
		TEXT = { off = "The Personal Display is off: switch it on to see it here." },
	}
	-- each part's region on the sample, and whether it shows (its own switch)
	Stage.FIELDS = {
		cast = function(f) return f.ui.cast.strip.fill end,
		text = function(f) return f.ui.health.text end,
		swing = function(f) return f.swing end,
		cooldowns = function(f) return f.ui.cdRow end,
		shield = function(f) return f.ui.column.strip end,
	}
	Stage.ON = {
		cast = function() return true end,
		text = function() return Db().text ~= false end,
		swing = function() return SwingOn() end,
		cooldowns = function() return CdsOn() end,
		shield = function() return Db().shield ~= false end,
	}

	function Stage.SpellName(spell, fallback)
		local Text = MelloUI.Safe.Text
		local api = rawget(_G, "C_Spell")
		local get = api and api.GetSpellName or rawget(_G, "GetSpellInfo")
		local ok, name = false, nil
		if get then
			ok, name = pcall(get, spell)
		end
		return (ok and Text(name)) or fallback
	end

	function Stage.Main(stage)
		local f = CreateFrame("Frame", nil, stage.holder)
		f:SetSize(300, 150)
		f:EnableMouse(false)
		f.stage = stage   -- (Stage.Again repaints it while a place is unread)
		local ui = Make(f, true)
		if not ui then
			return f
		end
		f.ui = ui
		ui.holder:SetPoint("CENTER", f, "CENTER", 0, 0)
		local col = ui.column
		col.holder:SetAlpha(1)
		col.holder:ClearAllPoints()
		col.holder:SetPoint("LEFT", ui.holder, "RIGHT", Stage.COL_GAP, 0)
		-- the badge: Core/SwingBadge.lua's look on a ring of its own (as the nameplates' stage draws it)
		f.swing = W.RoundIcon(ui.float, (SB and SB.T and SB.T.badge) or 24, nil)
		f.swing:EnableMouse(false)
		f.swing:SetKit(W.KitFor("unitframes"))
		f.swing:SetIcon(Stage.WEAPON)
		f.swing:SetFrameLevel(ui.float:GetFrameLevel() + 12)
		f.cds = {}
		for i, spell in ipairs(Stage.CDS) do
			local ic = Cds.New(ui.float)
			ic:SetIcon(SpellIcon(spell))
			ic.secs:SetText(Stage.CD_SECS[i])
			f.cds[i] = ic
		end
		return f
	end

	-- the made-up values, each part shown with its switch
	function Stage.Values(f)
		local ui = f.ui
		local h, p = Stage.HEALTH, Stage.POWER
		PaintHealth(ui.health.bar)
		ui.health.bar:SetMinMaxValues(0, 100)
		ui.health.bar:SetValue(h)
		local okT, _, token = pcall(UnitPowerType, "player")
		local cr, cg, cb = MelloUI.Colours.Power(okT and not Secret(token) and type(token) == "string" and token or nil)
		if cr then
			ui.power.bar:SetStatusBarColor(cr, cg, cb)
		else
			Paint(ui.power.bar, "combatResource")
		end
		ui.power.bar:SetMinMaxValues(0, 100)
		ui.power.bar:SetValue(p)
		local textOn = Stage.ON.text()
		ui.health.text:SetText(h .. "%")
		ui.power.text:SetText(p .. "%")
		ui.health.text:SetShown(textOn)
		ui.power.text:SetShown(textOn)
		Pct.Value(ui.health.value, math.floor(h * T.sampleHealth / 100 + 0.5))
		Pct.Value(ui.power.value, math.floor(p * T.samplePower / 100 + 0.5))
		local cast = ui.cast
		cast.strip:Show()
		cast.strip:SetAlpha(1)
		cast.bar:SetMinMaxValues(0, 1)
		cast.bar:SetValue(Stage.CAST)
		local spell = SAMPLE.casts.pull
		cast.name:SetText(Stage.SpellName(spell[3], spell[1]))
		cast.time:SetText(Stage.CAST_LEFT)
		local g = ui.gild
		if g and g.icon then
			pcall(g.icon.icon.SetTexture, g.icon.icon, SpellIcon(spell[3]))
		end
		local col = ui.column
		col.holder:SetShown(Stage.ON.shield())
		col.bar:SetValue(Stage.SHIELD)
		col.amount:SetText(Stage.SHIELD_TEXT)
		f.swing:SetShown(Stage.ON.swing())
		if SB and SB.SampleFill then
			SB.SampleFill(f.swing, Stage.SWING)   -- (its ring as a fight's, filled part of the way)
		end
		local on = Stage.ON.cooldowns()
		ui.cdN = on and #f.cds or 0
		ui.cdK = math.max(12, math.min(40, Num(Db().cdSize) or T.cdIcon)) / T.cdIcon
		ui.cdRow:SetShown(on)
		for _, ic in ipairs(f.cds) do
			ic:SetShown(on)
		end
	end

	-- the badge and the cooldowns on the sample, as Host.Here and Cds.Place lay them on the live display
	function Stage.LayExtras(f)
		local ui = f.ui
		local fill = ui.health.strip.fill
		local k, point, rel, x, y = Host.Spot(ui)
		f.swing:SetScale(k)
		W.RoundIconRefit(f.swing)
		f.swing:ClearAllPoints()
		f.swing:SetPoint(point, fill, rel, x / k, y / k)
		local n, ck = ui.cdN or 0, ui.cdK or 1
		for i, ic in ipairs(f.cds) do
			ic:SetScale(ck)
			ic.top:SetScale(1 / ck)
			ic:ClearAllPoints()
			ic:SetPoint("BOTTOM", ui.cdRow, "BOTTOM", Cds.X(i, n, ck), T.cdRim)
			Cds.TimeFont(ic.secs, T.cdIcon * ck)
		end
	end

	-- a region's centre and size against the health bar's fill's centre, in its units (nil: not laid yet)
	function Stage.Rect(f, r)
		local box = f.ui.health.strip.fill
		local okR, rx, ry = pcall(r.GetCenter, r)
		local okB, bx, by = pcall(box.GetCenter, box)
		local okS, w, h = pcall(r.GetSize, r)
		rx, ry, bx, by, w, h = Fin(rx), Fin(ry), Fin(bx), Fin(by), Fin(w), Fin(h)
		if not (okR and okB and okS and rx and ry and bx and by and w and h) then
			return nil
		end
		local k = (Fin(r:GetEffectiveScale()) or 1) / (Fin(box:GetEffectiveScale()) or 1)
		return rx * k - bx, ry * k - by, w * k, h * k
	end

	-- the parts' homes, read off the sample laid at the code's own places (Places.off): their centres (the badge's
	-- size its width, the cooldowns' Big Cooldown Size); true while one is unread
	function Stage.Homes(f)
		local unread = false
		for key in pairs(Stage.MOVES) do
			local x, y, w = Stage.Rect(f, Stage.FIELDS[key](f))
			if x then
				local home = Stage.homes[key] or {}
				home.point, home.x, home.y = "CENTER", math.floor(x + 0.5), math.floor(y + 0.5)
				home.size = (key == "swing" and math.floor(w + 0.5))
					or (key == "cooldowns" and math.floor((Num(Db().cdSize) or T.cdIcon) + 0.5)) or nil
				Stage.homes[key] = home
			else
				unread = true
			end
		end
		return unread
	end

	-- the sample's size round everything it shows, the bars' holder set in it (PAD round the outermost); true unread
	function Stage.Fit(f)
		local ui = f.ui
		local Rect = MelloUI.Safe.ScreenRect   -- (screen pixels: each part's own scale in them)
		local hl, hb, hr, ht = Rect(ui.holder)
		local fs = Fin(f:GetEffectiveScale())
		if not (hl and fs and fs > 0) then
			return true
		end
		local minX, minY, maxX, maxY = 0, 0, hr - hl, ht - hb
		local list = { ui.health.strip, ui.power.strip, ui.druid[1].strip, ui.cast.strip, ui.column.holder, f.swing,
			ui.cdRow, ui.health.text, ui.power.text, ui.gild and ui.gild.icon or nil }
		for i = 1, #list do
			local r = list[i]
			if r and r:IsShown() then
				local l, b, rt, t = Rect(r)
				if l then
					minX, minY = math.min(minX, l - hl), math.min(minY, b - hb)
					maxX, maxY = math.max(maxX, rt - hl), math.max(maxY, t - hb)
				end
			end
		end
		-- (back in the sample's units)
		minX, minY, maxX, maxY = minX / fs, minY / fs, maxX / fs, maxY / fs
		f:SetSize(maxX - minX + 2 * Stage.PAD, maxY - minY + 2 * Stage.PAD)
		ui.holder:ClearAllPoints()
		ui.holder:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", Stage.PAD - minX, Stage.PAD - minY)
		return false
	end

	-- a place not read yet: the stage painted again on the next frame, a few times at most (the nameplates' Again)
	function Stage.Again(f)
		local n = (Stage.retry[f] or 0) + 1
		Stage.retry[f] = n
		local stage = f.stage
		if n <= 5 and type(stage) == "table" and stage.Repaint then
			MelloUI.Schedule:NextFrame(Stage.retry, function()
				stage:Repaint()
			end)
		end
	end

	-- every paint: the look and the values, the homes read at the code's own places, then the places laid -- the
	-- live display's own code both times
	function Stage.Paint(f)
		local ui = f and f.ui
		if not ui then
			return
		end
		Refit(ui)   -- (Height; the look: Dress.Apply)
		Stage.Values(f)
		Places.off = true
		LayStack(ui)
		Stage.LayExtras(f)
		local unread = Stage.Homes(f)
		Places.off = false
		LayStack(ui)
		Stage.LayExtras(f)
		if Stage.Fit(f) or unread then
			Stage.Again(f)
		end
	end

	function Stage.Room(stage)
		local w, h = Fin(stage:GetWidth()) or 0, Fin(stage:GetHeight()) or 0
		local bottom = stage.opts and stage.opts.captionBelow and 8 or Stage.ROOM_BOTTOM
		return 8, Stage.ROOM_TOP, w - 16, h - Stage.ROOM_TOP - bottom
	end

	function Stage.Part(key, label, text)
		local part = { key = key, label = label, drag = false, text = text,
			region = function(f)
				local r = f and f.ui and Stage.ON[key]() and Stage.FIELDS[key](f)
				return r or nil
			end }
		if Stage.MOVES[key] then
			part.drag, part.size = nil, Stage.SIZES[key]
			part.sizeRow = key == "cooldowns" or nil   -- (Big Cooldown Size: its own row on the tab)
			part.box = function(f)
				return f.ui.health.strip.fill
			end
			part.store = { get = function()
				local place = Places.Get(key)
				if not place then
					return nil
				end
				local t = {}
				for k, v in pairs(place) do
					t[k] = v
				end
				if key == "cooldowns" then
					t.size = Num(Db().cdSize) or T.cdIcon
				elseif key == "swing" and not Num(t.size) then
					t.size = Stage.homes.swing and Stage.homes.swing.size
				end
				return t
			end, set = function(_, t)
				Places.Set(key, t)
			end }
			part.home = function()
				return Stage.homes[key]
			end
			part.homeLabel = "Its own place"
		end
		return part
	end

	function Stage.Parts()
		if not Stage.parts then
			Stage.parts = {
				Stage.Part("cast", "Cast"),
				Stage.Part("text", "Text", true),
				Stage.Part("swing", "Swing badge"),
				Stage.Part("cooldowns", "Big cooldowns"),
				Stage.Part("shield", "Shield column"),   -- (picked, never dragged: its place is Edit Layout's)
			}
		end
		return Stage.parts
	end

	function Stage.Empty()
		return not On() and Stage.TEXT.off or nil
	end

	if CP and CP.Register then
		CP.Register("personal", {
			place = "wide", height = 230, maxScale = 1.5,
			picks = { personal = true }, first = "personal",
			watch = { PersonalDisplay = true, BarTextures = true, UIModifications = true, Tweaks = true,
				SwingTimers = true, DarkMode = true, CooldownText = true },
			Main = Stage.Main, Paint = Stage.Paint, Room = Stage.Room, parts = Stage.Parts, Empty = Stage.Empty,
		})
	end
	Host.Stage = Stage   -- (the tests' way in)
end

--------------------------------------------------------------------------------
-- The module
--------------------------------------------------------------------------------

M = MelloUI:RegisterModule("PersonalDisplay", {
	title = "Personal Display",
	desc = "Your health, power and cast bars under your character, with a shield bar beside them. Place it in Edit Layout. Replaces the game's personal resource display.",
	icon = "Interface\\Icons\\Spell_Holy_PowerWordShield",
	flavour = "Health, power, casts and shields, right by your character.",
	slash = "personal",
	enabledByDefault = false,
	-- the player's own game setting, given back when off: never in a profile. (The camera zoom the display was placed
	-- at, zoomRef, goes with the place, so it is the profile's)
	keep = { "savedGameDisplay", "savedSwing", "savedLoc" },
	defaults = { width = 160, height = 10, shield = true, text = true, zoom = true, hideCastBar = true,
		healFrom = true, swing = true, swingOver = false, cooldowns = true, cdSize = 16, textFont = "shared",
		chunk = true, lead = true, heavy = true, spend = true, gain = true, avoid = true, lowHealth = true,
		stun = true, settle = true, classColour = false, castMotion = true, fiveSecond = true, druidForms = true,
		textPlace = "beside", clickThrough = false, followJump = true,
		textSize = 100, textColour = "palette:text" },   -- (2.1.70: the text's size, a percentage; its colour)
	options = {
		{ type = "toggle", key = "shield", name = "Shield Column",
		  desc = "A bar beside your character for all your shields, each in its school's colour. It drains as they take hits." },
		{ type = "toggle", key = "hideCastBar", name = "Hide The Game's Cast Bar",
		  desc = "Hides the game's cast bar; your casts show on the display." },
		{ type = "toggle", key = "healFrom", name = "Heal Light From Your Character", play = "heal",
		  desc = "Your heals' light starts from your character instead of the cast bar." },
		{ type = "toggle", key = "swing", name = "Swing Badge",
		  desc = "Your swing timer as a small badge on your target's nameplate." },
		-- (2.1.19; the user, 2026-11-08: "The Swing Badge, should also have the option to be shown over the Personal
		-- Nameplate, a checkbox will do" -- this display, their pick)
		{ type = "toggle", key = "swingOver", parent = "swing", name = "Over The Personal Display",
		  desc = "The swing badge stands centred above the display instead of on your target's nameplate." },
		{ type = "toggle", key = "cooldowns", name = "Big Cooldowns",
		  desc = "Your big defensive cooldowns (Shield Wall, Evasion, Ice Block...) as icons above the health bar." },
		-- (2.1.24; a player, S1lver, 2026-11-08: "would love to see priest weakened soul near my char" -- the user's
		-- pick B: their own smaller row under the bars)
		{ type = "canvas", key = "tracked", name = "Tracked Spells",
		  heightAt = function()
			return Track.Height()
		  end,
		  search = "track tracked spells auras buffs debuffs weakened soul forbearance renew shield cooldown manager",
		  desc = "Tick your class's spells to see them in a row under the bars while they last on you, each with its seconds. Nothing is ticked at first.",
		  build = function(canvas)
			Track.Build(canvas)
		  end },
		-- (2.1.26; Naz on Discord: Fingers of Frost, a talent Forever's server adds -- the client's own spell data, the
		-- list above, never holds it; the user: "Track by name") any buff or debuff on you, by its name
		{ type = "canvas", key = "trackNames", name = "Track By Name",
		  heightAt = function()
			return Track.NamesHeight()
		  end,
		  search = "track tracked name spell buff debuff proc talent fingers of frost custom own add",
		  desc = "Type a buff or debuff's name (or its spell ID) to see it in the Tracked Spells row while it lasts on you, like a talent's proc. In a fight the game tells only some spells; those it keeps hidden show out of a fight.",
		  build = function(canvas)
			Track.BuildNames(canvas)
		  end },
		{ type = "toggle", key = "text", name = "Percent And Spell Text",
		  desc = "Health and power percent, spell names and times." },
		-- (2.1.65; Wolvegrimm, Discord 2026-11-21: "actual numbers on the health and main power bar just like the new
		-- Druid bars have" -- the user: the percents on the bars, as an option)
		{ type = "dropdown", key = "textPlace", name = "Percent Position",
		  search = "percent number numbers text value on inside bar bars health power position place",
		  desc = "Where the health and power percents stand: beside the bars, centred on them like Druid Forms' numbers, or beside them with the amounts themselves centred on the bars.",
		  values = {
			{ value = "beside", label = "Beside The Bars" },
			{ value = "bars", label = "On The Bars" },
			-- (2.1.70; Wolvegrimm, Discord 2026-11-22: "actual values inside the bar and % besides it")
			{ value = "number", label = "Number On The Bars, Percent Beside" },
		  } },
		{ type = "dropdown", key = "textFont", name = "Text Font", values = MelloUI.FontFaces,
		  desc = "The font of the display's text. Shared: the interface font." },
		-- (2.1.70; the user, 2026-11-22: "give me a size slider on the personal nameplate, a colour picker for the Color
		-- of the personal nameplate text") every text of the display (StyleText)
		{ type = "slider", key = "textSize", name = "Text Size", min = 50, max = 200, step = 5,
		  format = function(v) return string.format("%d%%", v) end,
		  desc = "The size of the display's text: the percents, the amounts, the spell's name and time, and Druid Forms' numbers." },
		{ type = "colour", key = "textColour", name = "Text Colour",
		  desc = "The colour of the display's text. Its first colour is the palette's text colour, which follows the palette." },
		-- (2.1.60; #12, a player: "show the Rage, Energy and Mana each druid form would give you before you shift")
		{ type = "toggle", key = "druidForms", name = "Druid Forms",
		  search = "druid form forms shapeshift cat bear mana energy rage",
		  desc = "For a druid: one more row under the power bar, split in two, shows the two powers it does not show right now, each with its number. Energy and rage in caster form, mana and rage in cat form, mana and energy in bear form." },
		{ type = "toggle", key = "classColour", name = "Class Colours",
		  desc = "The health bar in your class colour instead of green." },
		{ type = "slider", key = "width", name = "Width", min = 100, max = 260, step = 5,
		  desc = "How wide the bars are." },
		{ type = "slider", key = "height", name = "Height", min = 5, max = 16, step = 1,
		  desc = "How tall the health bar is; the others follow." },
		{ type = "slider", key = "cdSize", name = "Big Cooldown Size", min = 12, max = 40, step = 1,
		  desc = "The size of the Big Cooldowns' icons." },
		{ type = "toggle", key = "zoom", name = "Follow Camera Zoom",
		  desc = "The display stays by your character as you zoom the camera." },
		{ type = "toggle", key = "castMotion", name = "Cast Motion", play = "cast",
		  desc = "The cast bar opens, flashes on a landed cast and drops when interrupted." },
		{ type = "toggle", key = "chunk", name = "Damage Chunk", play = "chunk",
		  desc = "The health a hit took stays lit for a moment before it drains." },
		{ type = "toggle", key = "lead", name = "Heal Lead", play = "lead",
		  desc = "A heal lights the health it gives at once; the bar then fills into it." },
		{ type = "toggle", key = "heavy", name = "Heavy Hit", play = "heavy",
		  desc = "A critical or crushing blow on you flashes the bars red." },
		{ type = "toggle", key = "spend", name = "Power Spent", play = "spend",
		  desc = "The power an ability costs stays lit for a moment, so you see the cost." },
		{ type = "toggle", key = "gain", name = "Power Gained", play = "gain",
		  desc = "New power lights up ahead of the bar before it fills." },
		-- (2.1.60; a German player: "in WoW Forever there is the five-second rule ... can we fit it into the resource
		-- bar?"; its name theirs: "Mana Regen Pause" -- the five-second rule a players' word, kept for the search)
		{ type = "toggle", key = "fiveSecond", name = "Mana Regen Pause",
		  search = "five second rule 5sr fsr mana regeneration regen spirit pause",
		  desc = "After a spell costs you mana, Spirit stops regenerating your mana for five seconds. A light runs along the power bar for that time, and the bar lights up when regeneration starts again." },
		{ type = "toggle", key = "avoid", name = "Dodge, Parry, Block", play = "avoid",
		  desc = "Your dodge, parry or block flicks its word off the health bar." },
		{ type = "toggle", key = "lowHealth", name = "Low Health",
		  desc = "The health bar turns ember under 35% health." },
		{ type = "toggle", key = "stun", name = "Loss Of Control",
		  desc = "While you are stunned, feared or silenced, the bars turn red and a line counts down its time. Replaces the game's own banner." },
		{ type = "toggle", key = "settle", name = "Combat Settle", play = "settle",
		  desc = "The bars rise into place when a fight starts and settle lower and slimmer after it. (To fade them out of combat: the Fader.)" },
		-- (2.1.114; the user, 2026-12-03: "some people like to have it static, as well as the Shield Bar")
		{ type = "toggle", key = "followJump", name = "Follow Your Jump",
		  search = "jump hop static still follow lift shield column bar personal nameplate",
		  desc = "The bars and the Shield Column lift with your character when you jump. Off: they stay still." },
		-- (2.1.68; Slayristo on Discord: "Clique interacts with the Personal Bar, so accidentally wasting mana at the
		-- wrong click when just moving screen around ... if Click through Frames is possible option that would be
		-- great") the click-cast button over the bars lets the pointer through (Click.Through)
		{ type = "toggle", key = "clickThrough", name = "Click Through",
		  search = "click through clickthrough clique click cast casting healbot mouse camera drag pass ignore",
		  desc = "Clicks and camera drags over the bars pass through to the world. With a click-cast addon like Clique, the bars no longer cast, target you or open your menu. Edit Layout still moves the display." },
		{ type = "button", name = "Preview", text = "Play",
		  hint = "a shield going up, hit, low and broken, casts, and the bars in the fight",
		  desc = "Plays a short sample fight on the display.",
		  onClick = function() M.Preview() end },
	},
})
M.Plays = Moment.PLAYS   -- (2.1.20, the Animations page: the rows' Play)

function M.Preview()
	if not On() then
		return
	end
	local P = MelloUI.Preview
	if P and P.Slash then
		P.Slash(PREVIEW_PART)
	end
end

function M:SlashTest()
	M.Preview()
end

-- /mello personal secrets: what this client hands over plain or secret for the display
local function Kind(ok, v)
	if not ok then
		return TEXT.failed:format(tostring(v))
	end
	if Secret(v) then
		return TEXT.secret
	end
	if v == nil then
		return TEXT.none
	end
	return TEXT.plain .. " (" .. tostring(v) .. ")"
end

local function SecretsLog()
	MelloUI:ClearLog()
	local function Read(label, fn, ...)
		if type(fn) ~= "function" then
			MelloUI:Print("  %-28s not on this client", label)
			return
		end
		local ok, v = pcall(fn, ...)
		MelloUI:Print("  %-28s %s", label, Kind(ok, v))
	end
	MelloUI:Print("Personal Display: the player's values now")
	Read("UnitHealth", UnitHealth, "player")
	Read("UnitHealthMax", UnitHealthMax, "player")
	Read("UnitHealthPercent (curve)", rawget(_G, "UnitHealthPercent"), "player", true, Curve())
	Read("UnitPower", UnitPower, "player")
	Read("UnitPowerPercent (curve)", rawget(_G, "UnitPowerPercent"), "player", nil, false, Curve())
	Read("UnitGetTotalAbsorbs", rawget(_G, "UnitGetTotalAbsorbs"), "player")
	Read("IsFalling", rawget(_G, "IsFalling"))
	Read("GetCameraZoom", rawget(_G, "GetCameraZoom"))
	MelloUI:Print("Follow Camera Zoom: placed at zoom %s, scaled by %.2f now", tostring(Num(Db().zoomRef) or "?"),
		Zoom.Factor())
	MelloUI:Print("Read while it ran: the shield %s, the cast's times %s", S.reads.shield or "not yet",
		S.reads.cast or "not yet (cast something with a cast time)")
	MelloUI:Print("The shield's last reads, oldest first:")
	for _, line in ipairs(S.reads.path) do
		MelloUI:Print("  %s", line)
	end
	-- (the user's pick B of prd_multishield, 2026-10-12: a part for each shield -- spells, talents, items -- needs each
	-- one's own amount and spell; read here, in a fight and out of it, before it is built)
	MelloUI:Print("The shields' own auras known now (%d), as the game hands them:", #S.shieldIDs)
	local api = _G.C_UnitAuras
	local get = api and api.GetAuraDataByAuraInstanceID
	for _, id in ipairs(S.shieldIDs) do
		local ok, aura = false, nil
		if type(get) == "function" then
			ok, aura = pcall(get, "player", id)
		end
		if not ok or Secret(aura) or type(aura) ~= "table" then
			MelloUI:Print("  aura %s: %s", tostring(id), Kind(ok, aura))
		else
			local points, parts = aura.points, {}
			if Secret(points) then
				parts[1] = "secret"
			elseif type(points) == "table" then
				for i = 1, #points do
					parts[#parts + 1] = Kind(true, points[i])
				end
			end
			MelloUI:Print("  aura %s: spell %s, name %s, amounts [%s], school kept %s", tostring(id), Kind(true, aura.spellId),
				Kind(true, aura.name), table.concat(parts, ", "), tostring(S.school[id]))
		end
	end
	if #S.shieldIDs == 0 then
		MelloUI:Print("  (none: put a shield up, then type this again -- in a fight and out of it)")
	end
	MelloUI:ShowLog(TEXT.secrets)
end

-- /mello shield (/mello personal shield; 2.1.0, fr-19 -- the user's sixth report, 2026-11-01: "when i place a shield
-- onto myself in combat, the colour turns blue and there is no spell icon"): the column as it stands and how it came
-- to it, in MelloUI's copy window, so one paste settles the next report. Read only.
function Shield.Log()
	local SCHOOL = { [-1] = "not known yet (the plain colour)", [0] = "no school (the plain colour)", "holy", "fire",
		"nature", "frost", "shadow", "arcane" }
	local SECRECY = { [0] = "never secret", "always secret", "secret in a fight (as the restrictions say)" }
	local READ = { lists = "UNIT_AURA's own lists (plain)", list = "the client's list of your buffs",
		index = "each buff by its index", none = "nothing told an instance (every list secret)" }
	local function Call(fn, ...)
		if type(fn) ~= "function" then
			return "not on this client"
		end
		local ok, v = pcall(fn, ...)
		if not ok then
			return "refused"
		end
		return Secret(v) and TEXT.secret or tostring(v)
	end
	local function SpellText(spell)
		local name = Call(_G.C_Spell and _G.C_Spell.GetSpellName or rawget(_G, "GetSpellInfo"), spell)
		local secrets = _G.C_Secrets
		local aura = Num(secrets and type(secrets.GetSpellAuraSecrecy) == "function"
			and select(2, pcall(secrets.GetSpellAuraSecrecy, spell)) or nil)
		local cast = Num(secrets and type(secrets.GetSpellCastSecrecy) == "function"
			and select(2, pcall(secrets.GetSpellCastSecrecy, spell)) or nil)
		return string.format("%s (%d, %s; its aura %s, its cast %s)", name, spell,
			SPELLS[spell] and "a shield" or "not a shield", SECRECY[aura] or "?", SECRECY[cast] or "?")
	end
	MelloUI:ClearLog()
	local ui = S.ui
	local db = Db()
	MelloUI:Print("Personal Display %s, its Shield Column %s; in a fight: %s.", On() and "on" or "off",
		db.shield == false and "off" or "on", Call(InCombatLockdown))
	if not ui then
		MelloUI:Print("The display is not made yet (it is made when it is turned on).")
	else
		local col = ui.column
		local up = S.shieldOn and (S.partsOn and string.format("up, in %d band(s)", #S.shieldIDs)
			or "up, its own bar: the plain colour, no icon (no shield of yours told)") or "down"
		MelloUI:Print("The column: %s; the total %s; shown %s.", up, Call(UnitGetTotalAbsorbs, "player"),
			Call(col.holder.GetAlpha, col.holder))
	end
	MelloUI:Print("Your shields known (%d), bottom up:", #S.shieldIDs)
	for i, id in ipairs(S.shieldIDs) do
		local icon = S.icon[id]
		local iconText
		if Secret(icon) then
			iconText = "the aura's own (secret: the game draws it)"
		elseif icon == nil then
			iconText = "none known (the question mark)"
		else
			iconText = "known (" .. tostring(icon) .. ")"
		end
		local spell = S.spell[id]
		MelloUI:Print("  %d. %s: %s, %s; icon %s%s", i, id < 0 and "no instance (your cast's own band)"
			or ("aura " .. id), SCHOOL[S.school[id]] or tostring(S.school[id]),
			S.guess[id] and "told by what came around it" or "read from its aura", iconText,
			spell and ("; " .. SpellText(spell)) or "")
		if id > 0 then
			-- (what the client hands for it now: its data, whether its filter calls it yours)
			local okD, aura = Parts.Data(id)
			local data
			if not okD then
				data = "refused"
			elseif Secret(aura) then
				data = "secret (the table itself)"
			elseif aura == nil then
				data = "nothing"
			else
				local sp = Parts.Read(aura, "spellId")
				data = Secret(sp) and "a table, its spell secret" or ("a table, its spell " .. tostring(sp))
			end
			local mine = Parts.Is(id, "HELPFUL|PLAYER")
			MelloUI:Print("       its data now: %s; cast by you: %s", data,
				mine == nil and "not told" or tostring(mine))
		end
	end
	local waiting = 0
	for _ in pairs(S.fresh) do
		waiting = waiting + 1
	end
	MelloUI:Print("Waiting: %s; buffs of yours not told yet: %d.", S.castSpell and string.format(
		"your cast of %s, %.2f s ago", SpellText(S.castSpell), GetTime() - S.castAt) or "no cast of a shield", waiting)
	MelloUI:Print("Your buffs were read last through: %s.", READ[S.lastRead] or "nothing yet")
	local api = _G.C_UnitAuras
	local okL, ids = pcall(api and api.GetUnitAuraInstanceIDs or error, "player", "HELPFUL")
	MelloUI:Print("The client's list of your buffs now: %s.", not okL and "refused or missing"
		or Secret(ids) and "secret" or type(ids) == "table" and "answers" or "nothing")
	local L = S.log
	MelloUI:Print("The shield's events, oldest first (the time, since the one before, the event, what it held -> your "
		.. "shields known / not known yet after it):")
	local last
	for k = L.n - 1, 0, -1 do
		local i = (L.pos - 1 - k) % L.size + 1
		local at, arg = L.at[i], L.arg[i]
		local held = arg == nil and "" or (type(arg) == "number" and L.kind[i] == "UNIT_SPELLCAST_SUCCEEDED"
			and SpellText(arg)) or (READ[arg] or tostring(arg))
		MelloUI:Print("  %9.2f  +%.2f  %s  %s -> %d / %d", at, last and at - last or 0, L.kind[i], held, L.known[i],
			L.unknown[i])
		last = at
	end
	if L.n == 0 then
		MelloUI:Print("  (none yet: put a shield up, then type this again)")
	end
	MelloUI:Print("The column's last notes, oldest first:")
	for _, line in ipairs(S.reads.path) do
		MelloUI:Print("  %s", line)
	end
	MelloUI:ShowLog(TEXT.shieldLog)
end

-- (/mello personal druid; the German player: "my druid is not that far yet -- can we build in a test, so I see how
-- it looks?") the form bars shown for any class: caster, cat and bear form in turn with made-up amounts (the power
-- bar's own one, then the other two's), each this long, then your own again. The display's own preview flag holds
-- the live reads off meanwhile
Druid.SAMPLE = {
	{ "MANA", 70, 100, 0 },     -- caster form: mana; energy and rage
	{ "ENERGY", 60, 70, 0 },    -- cat form: energy; mana and rage
	{ "RAGE", 45, 70, 100 },    -- bear form: rage; mana and energy
}
Druid.STEP = 2.5

function Druid.Test()
	local ui = S.ui
	if not (On() and ui and ui.holder:IsVisible()) then
		MelloUI:Announce(TEXT.momentNone, "info")
		return
	end
	S.druidTest, S.preview, S.druidStep = true, true, 0
	LayStack(ui)
	Place()
	-- (2.1.61) the player frame's own row with it, for any class (Modules/UnitFramesOwn.lua)
	if MelloUI.Units and MelloUI.Units.FormsTest then
		MelloUI.Units.FormsTest(true)
	end
	Druid.TestStep()
end

function Druid.TestStep()
	local ui = S.ui
	if not (S.druidTest and ui) then
		return
	end
	S.druidStep = S.druidStep + 1
	local step = Druid.SAMPLE[S.druidStep]
	if not step then
		S.druidTest, S.preview, S.druidStep = false, false, nil
		S.powerToken, S.powerLast = nil, nil
		if MelloUI.Units and MelloUI.Units.FormsTest then
			MelloUI.Units.FormsTest(false)
		end
		LayStack(ui)
		Place()
		Refresh()
		return
	end
	local token = step[1]
	Druid.Fill(ui.power.bar, token, 100, step[2])
	Motion.Value(ui.power, 100, step[2], true)   -- (its pale layers with it, not the last real amount)
	ui.power.text:SetFormattedText("%.0f%%", step[2])
	Pct.Value(ui.power.value, math.floor(step[2] * T.samplePower / 100 + 0.5))
	local i = 0
	for _, other in ipairs(Druid.POWERS) do
		if other ~= token and i < 2 then
			i = i + 1
			Druid.Fill(ui.druid[1].halves[i], other, 100, step[2 + i])
			Druid.Number(ui.druid[1].nums[i], step[2 + i])
		end
	end
	C_Timer.After(Druid.STEP, Druid.TestStep)
end

M.SlashWords = { secrets = SecretsLog, shield = Shield.Log, druid = Druid.Test }   -- (2.1.60: druid, Druid Forms' look)

-- Edit Layout's plates: the display made when it opens (its movers with it), never at login
local function MoverSource()
	if On() then
		Build()
	end
end

function M:OnInit(db)
	self.db = db
	MelloUI:AddMoverSource(MoverSource)
end

function M:OnAddonLoaded(db)
	self.db = db
end

-- the Bar Texture set or switched: the fills again (the Unit Frames page's Personal Display pick's for the bars and the
-- column, as Group Frames wear the Raid Frames pick's; the cast bars' for the cast)
local function UnitFill()
	local ui = S.ui
	if ui then
		local fill = W.BarFill("personal")
		ui.health.bar:SetStatusBarTexture(fill)
		ui.power.bar:SetStatusBarTexture(fill)
		for _, half in ipairs(ui.druid[1].halves) do   -- (2.1.61: Druid Forms' row)
			half:SetStatusBarTexture(fill)
		end
		ui.column.bar:SetStatusBarTexture(fill)
		ui.column.loss:SetStatusBarTexture(fill)
		Parts.Fill(fill)
		for _, b in ipairs(ui.motionBars) do
			b.ghost:SetStatusBarTexture(fill)
			b.lead:SetStatusBarTexture(fill)
		end
		ui.loc:SetStatusBarTexture(fill)
	end
end

local function CastFill()
	if S.ui then
		S.ui.cast.bar:SetStatusBarTexture(W.BarFill("castbars"))
	end
end

-- Oldschool > Borders' Personal Resource Border changed, or the painted reskin switched (the kit's 'border' on the
-- bus, Kit:PersonalLook's): every part in the new look
-- (2.1.58) "frameset" too: a new Oldschool frame set is the display's new painting (MelloUI_Oldschool's Kit.Sets lays
-- its pictures on the same notice, first: its listener is older than this one)
local function OnBorder(kind)
	local ui = S.ui
	if (kind == "personal" or kind == "frameset") and ui then
		Dress.Apply(ui)
		LayStack(ui)
		Place()
	end
end

function M:OnEnable(db)
	self.db = db or self.db
	MelloUI:On("preview", OnPreview, OWNER)
	MelloUI:On("editlayout", OnEditLayout, OWNER)
	MelloUI:On("module", OnModule, OWNER)
	MelloUI:On("border", OnBorder, OWNER)
	MelloUI:On("palette", Motion.Paint, OWNER)
	MelloUI:On("shade", function(area)
		if area == "personal" then
			Gilded.Shade(S.ui)
		end
	end, OWNER)
	if not S.watching then
		-- (once: their owners' own listeners on the bus; with nothing made they do nothing)
		S.watching = true
		W.OnBarTexture("personal", UnitFill, OWNER .. ": the bars' fill")
		W.OnBarTexture("castbars", CastFill, OWNER .. ": the cast bar's fill")
	end
	HoldGame()
	-- (0.21.3; the user's /reload, 2026-10-13: the bars two seconds after the
	-- rest -- they waited for the login's settling seconds) at login in the
	-- frame after it is switched on, as the party frames
	if MelloUI.LoggingIn and MelloUI:LoggingIn() then
		C_Timer.After(0, function()
			if M.isEnabled then
				Start()
			end
		end)
	else
		Start()
	end
end

function M:OnDisable()
	MelloUI:Off(OWNER)
	Events(false)
	Cds.Off()
	HoldGame()
	HoldGameCast(false)
	ChargeFrom()
	HoldGameSwing()
	S.preview = false
	Motion.Off()
	ShieldOff()
	local ui = S.ui
	if ui then
		Anim:StopTimer(ui.cast.bar)
		S.casting = false
		Anim:Stop(ui.cast.strip, "alpha")
		ui.cast.strip:SetAlpha(0)
		ui.cast.strip:Hide()
		Anim:Stop(ui.holder, "drive")
		Zoom.following = false
		Perf.SetScript(S.zoomFrame, "OnUpdate", nil)
		S.editing, S.editFrom, S.editRef, S.editLast = false, nil, nil, nil
		HopDone()
		ui.holder:Hide()
		ui.column.holder:Hide()
	end
	Click.Lay()   -- (2.1.21: the click-cast button away with the display, out of a fight)
end

-- (2.1.9: a colour picked on Look > Colours: your class's on the health bar, your power's)
MelloUI:On("colours", function()
	local ui = S.ui
	if not (ui and M.isEnabled) then
		return
	end
	S.lowCurves = nil
	Motion.Paint()
	PaintHealth(ui.health.bar)
	S.lowWas = nil
	Refresh()
end, "Personal Display: the picked colours")

function M:OnSettingChanged(key, _, db)
	self.db = db or self.db
	local ui = S.ui
	if not ui then
		return
	end
	if key == "width" or key == "height" or key == "druidForms" then
		if key == "height" then
			Refit(ui)
		end
		LayStack(ui)   -- (2.1.60: Druid Forms' bars laid or put away there, Druid.Mark)
		Place()
		if key == "druidForms" then
			Druid.Update()
		end
	elseif key == "zoom" then
		Place()
		Zoom.Follow()
	elseif key == "hideCastBar" then
		HoldGameCast(CastHeld())
	elseif key == "healFrom" then
		ChargeFrom()
	elseif key == "swing" then
		Events(true)   -- (the swing badge's host or not)
		HoldGameSwing()
		Cds.Refresh()   -- (2.1.20: the crest's middle kept for the badge, or not)
	elseif key == "swingOver" then
		-- (2.1.19) the badge laid again: over the display or on the plate; (2.1.20) the cooldowns beside it, or centred
		if SB and SB.Lay then
			SB.Lay()
		end
		Cds.Refresh()
	elseif key == "shield" then
		if Db().shield == false then
			ShieldOff()
		else
			Refresh()
		end
	elseif key == "text" then
		Refresh()
		Cds.Refresh()
	elseif key == "cooldowns" then
		if not CdsOn() then
			Cds.Off("cd")   -- (2.1.24: Tracked Spells' row stays)
		end
	elseif key == "tracked" or key == "trackNames" then
		Track.Changed()
	elseif key == "cdSize" then
		Cds.Icons()
	elseif key == "chunk" or key == "lead" or key == "spend" or key == "gain" then
		Motion.Shown()
		Refresh()
	elseif key == "lowHealth" or key == "classColour" then
		if key == "classColour" then
			S.lowCurves = nil
			Motion.Paint()
		end
		PaintHealth(ui.health.bar)
		S.lowWas = nil
		Refresh()
	elseif key == "fiveSecond" then
		if not Motion.On("fiveSecond") then
			Motion.FiveOff(false)
		end
	elseif key == "stun" then
		if not Motion.On("stun") then
			Motion.LocEnd()
		end
		Motion.HoldBanner()
	elseif key == "settle" then
		Motion.SettleGo(MelloUI.InCombat(), true)
	elseif key == "textFont" or key == "textSize" or key == "textColour" then   -- (2.1.70: the size and colour too)
		for fs, size in pairs(S.texts) do
			StyleText(fs, size)
		end
	elseif key == "textPlace" then
		-- (2.1.65, Percent Position) the two percents in their size and outline there, laid there; (2.1.70) the
		-- amounts shown or hidden with them, read again
		Pct.Style()
		Pct.Lay(ui)
		if not S.preview then
			Health()
			Power()
		end
	elseif key == "clickThrough" then
		Click.Through()   -- (2.1.68: in a fight, set at its end)
	elseif key == "parts" then
		-- (2.1.73, the Designer's places) the bars and the cast bar, the percents, the badge and the cooldowns again
		LayStack(ui)
		Place()
		if SB and SB.Lay then
			SB.Lay()
		end
		Cds.Refresh()
	end
end

-- the state (the Fader reads the cast from it), the timings, the swing badge's host and the big cooldowns (the tests)
M.S = S
M.T = T
M.Host = Host
M.Track = Track   -- (2.1.24: Tracked Spells, for the tests)
M.Cds = Cds
M.Motion = Motion
