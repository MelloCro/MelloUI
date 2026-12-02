--------------------------------------------------------------------------------
-- MelloUI - Nameplates
--
-- Large crowd-control icon above the name on enemy nameplates, and a quest
-- marker on enemies you still need for a quest (Forever's default nameplates
-- have no quest icon at all).
--
-- Forever shows crowd-control auras on NPC nameplates in a small list to the
-- right of the health bar (CrowdControlListFrame) and loss-of-control effects
-- on player nameplates in a similar spot (LossOfControlFrame). This module
-- moves both above the name / debuff row and scales them up.
--
-- Blizzard must be showing crowd control on nameplates for this to have any
-- effect: Options > Nameplates > enemy NPC auras > Crowd Control.
--
-- The plate names (one-look D6; the Plate section below RestoreAll): the
-- soft band behind each name above its bar, as long as the name (Name Shade,
-- moved from the Nameplate Kit: the user's 2026-09-25 plate band; bar plates
-- only and part of Nameplate Tweaks since 2026-10-15); Show Names As as a
-- cover of ours, never a write on the game's name; one name watch and one
-- crowd budget for everything made on a plate. The Nameplate Kit (Oldschool)
-- plugs in with SetNamePlacer, WatchName and FollowName.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Nameplates")
-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number
local hooksecurefunc, C_Timer = Perf.hooksecurefunc, Perf.C_Timer

local BASE_ITEM_SIZE = 25 -- NamePlateConstants.AURA_ITEM_HEIGHT
local BASE_LOC_SIZE = 30  -- LossOfControlFrame size in XML

local M = MelloUI:RegisterModule("Nameplates", {
	title = "Nameplates",
	desc = "Large crowd-control icon above the name and a quest marker on enemy nameplates.",
	icon = "Interface\\Icons\\Ability_Hunter_SniperShot",
	flavour = "Know who is stunned, who is your quest target, and who is about to be a problem.",
	group = "Frames and bars", navOrder = 2,
	-- (2.1.6: the Nameplates area's switch -- MelloUI.Area, Core.lua's Areas: off, nothing of MelloUI's on a plate)
	tweak = { label = "Nameplates", desc = "MelloUI on the nameplates: the large CC icon, quest markers, the threat line, combo points, name shading, your debuffs, cooldown timers, impact effects, the swing badge and party markers. Off: the game's own plates, untouched.", order = 4 },
	-- (2.1.39) a step done once, never in a profile: Questie's own plate icons switched off (QuestieIconsOff)
	keep = { "questieIconsOff" },
	defaults = {
		nameFormat = "both",   -- set by UI Modifications' "Show Names As" (one setting for every name)
		bigCC = true,
		ccSize = 45,
		ccGap = 4,
		questIcon = true,
		questIconSize = 22,
		threatLine = true,
		threatColours = false,   -- (2.1.53) the health bar coloured by threat and your role
		threatPet = false,       -- (2.1.102) the threat line and colours in your fights with your pet out, solo too
		-- (2.1.53) its three colours, each a colour wheel's (W.ColourValue), starting on the meaning colours
		threatSafeColour = "meaning:threatSafe", threatCloseColour = "meaning:threatClose",
		threatAggroColour = "meaning:threatAggro",
		comboPoints = true,
		comboSize = 90,
		comboX = 0, comboY = 0,   -- (2.1.19) the row moved off the bar's top edge
		swingSize = 100,          -- (2.1.19) the swing badge on your target's plate, a percentage
		hover = true,   -- (1.2.4: the mouseover highlight, MelloUI.FrameHover)
		-- (2.1.24, the Nameplate Designer's stage 2) the enemy plates' own width and height, off: the game's
		plateSize = false, plateWidth = 166, plateHeight = 12,
		-- (2.1.53) the cast bar's own height, 0: the game's
		castHeight = 0,
		castTimer = false,   -- (2.1.107: the seconds left on a cast, off at first)
		-- (2.1.70) the game's health numbers on the plates: their size, 0 the game's; the percent beside the bar
		healthTextSize = 0, healthPercentBeside = false,
		-- (2.1.72) the percent's own size (0: the number's) and the names' (0: the game's)
		healthPctSize = 0, nameSize = 0,
		-- (2.1.88) players' names in their class colour: the enemies' switch and the friendly players' own
		classNames = false, allyClassNames = false,
		-- (the band behind the names: Text Shade's, Look > General > Text -- the
		-- user, 2026-10-16; Name Shade's key dropped by Core.lua's MERGES)
	},
	options = {
		-- (2.1.24; the user, 2026-11-08: "everything should be moveable ... resizing, height width etc")
		{ type = "toggle", key = "plateSize", name = "Own Plate Size",
		  desc = "The enemy plates take the width and height set here instead of the game's." },
		{ type = "slider", key = "plateWidth", parent = "plateSize", name = "Plate Width", min = 60, max = 300, step = 2,
		  desc = "The whole plate's width: the health bar and the level badge's room beside it." },
		{ type = "slider", key = "plateHeight", parent = "plateSize", name = "Plate Height", min = 4, max = 40, step = 1,
		  desc = "The health bar's height." },
		-- (2.1.53; the user, 2026-11-15: "i have no options to resize the height of the Cast bar") the preview's cast
		-- bar and every enemy plate's alike (M.CastHeight); the wheel on the preview's cast bar sets it too
		{ type = "slider", key = "castHeight", name = "Cast Bar Height", min = 0, max = 30, step = 1,
		  format = function(v) v = math.floor(v + 0.5) return v == 0 and "Game's" or string.format("%d px", v) end,
		  desc = "The height of the cast bar on enemy nameplates. Game's: the height the game gives it." },
		-- (2.1.107; Wolvegrimm, Discord 2026-11-24: "think we can have cast timer on target nameplate as well?") the
		-- seconds left on a cast at the right end of the plate's cast bar (M.CastTime), off at first
		{ type = "toggle", key = "castTimer", name = "Cast Timer",
		  desc = "The seconds left on a cast, at the right end of the cast bar on enemy nameplates." },
		-- (2.1.70; Wolvegrimm, Discord 2026-11-22: "is there a way to have nameplate numbers be smaller? I like to have
		-- really small plates and the numbers are taking most of it", and "actual values inside the bar and % besides
		-- it") the game's own health numbers on every plate (M.LayHealthText)
		{ type = "slider", key = "healthTextSize", name = "Health Text Size", min = 0, max = 24, step = 1,
		  format = function(v) v = math.floor(v + 0.5) return v == 0 and "Game's" or string.format("%d px", v) end,
		  desc = "The size of the health numbers on the nameplates. Game's: the size the game gives them, the name's." },
		{ type = "toggle", key = "healthPercentBeside", name = "Percent Beside The Bar",
		  desc = "When the game shows both the health number and the percent on the nameplates (its Nameplates options), the number stands in the middle of the bar and the percent beside it, right of the level." },
		-- (2.1.72; Wolvegrimm, Discord 2026-11-22: "have the % and total value inside the bar but move them separately
		-- ... I also like to have 100% smaller than the actual values", "if we could also select the size of the names")
		{ type = "slider", key = "healthPctSize", name = "Percent Size", min = 0, max = 24, step = 1,
		  format = function(v) v = math.floor(v + 0.5) return v == 0 and "Number's" or string.format("%d px", v) end,
		  desc = "The size of the health percent on the nameplates. Number's: the health number's size." },
		{ type = "slider", key = "nameSize", name = "Name Size", min = 0, max = 24, step = 1,
		  format = function(v) v = math.floor(v + 0.5) return v == 0 and "Game's" or string.format("%d px", v) end,
		  desc = "The size of the names on the nameplates. Game's: the size the game gives them." },
		-- (2.1.88; the user, 2026-11-25: "Where is the option in the configurator to have the names on nameplates in
		-- class colour?", "Yes add it") the enemies' switch and the friendly players' own (M.Opt("classNames", kind)),
		-- off by default; drawn by the names' cover (Plate.ClassColour), the game's own colour never written
		{ type = "toggle", key = "classNames", name = "Class Coloured Player Names",
		  desc = "Enemy players' names on their nameplates in their class colour. NPCs keep the game's colours." },
		{ type = "toggle", key = "allyClassNames", name = "Friendly Players: Class Coloured Names",
		  desc = "Friendly players' names on their nameplates in their class colour." },
		{ type = "header", name = "Crowd Control" },
		{ type = "toggle", key = "bigCC", name = "Large CC Icon Above Name",
		  desc = "A large crowd-control icon above the name. Needs the game's Crowd Control nameplate option on." },
		{ type = "slider", key = "ccSize", parent = "bigCC", name = "CC Icon Size", min = 30, max = 120, step = 5,
		  format = function(v) return string.format("%d px", v) end,
		  desc = "The size of the crowd-control icon." },
		{ type = "slider", key = "ccGap", parent = "bigCC", name = "Gap Above Name", min = 0, max = 30, step = 1,
		  format = function(v) return string.format("%d px", v) end,
		  desc = "The space between the name and the crowd-control icon." },
		{ type = "toggle", key = "hover", name = "Mouseover Highlight",
		  desc = "A crisp outline on the plate under your mouse." },
		{ type = "header", name = "Quest Icon" },
		{ type = "toggle", key = "questIcon", name = "Quest Icon",
		  desc = "A quest marker on enemies you still need for a quest." },
		{ type = "slider", key = "questIconSize", parent = "questIcon", name = "Quest Icon Size", min = 12, max = 40, step = 1,
		  format = function(v) return string.format("%d px", v) end,
		  desc = "The size of the quest marker." },
		{ type = "header", name = "Threat" },
		{ type = "toggle", key = "threatLine", name = "Threat Line",
		  desc = "In group fights, a thin line on an enemy's bar showing how close it is to turning on you. For tanks, it turns red when you lose a mob." },
		-- (2.1.53; the user, 2026-11-15: "i need a checkbox to enable Custom Threat Nameplate Healthbar colours depending
		-- on the Role") M.THREAT_TINT
		-- (2.1.102; Wolvegrimm on Discord: "can we have threat mechanics like the line and color for classes that have
		-- pets? essentially make it so we are always in a group") Threat.HasPet
		{ type = "toggle", key = "threatPet", name = "With Your Pet",
		  desc = "Your pet counts as a group: the threat line and the threat colours show in your fights while your pet is out, solo too. You see the mobs about to leave your pet for you, and the ones that have." },
		{ type = "toggle", key = "threatColours", name = "Threat Colours By Role",
		  desc = "In group fights, an enemy's health bar takes a colour by its threat on you and your role. Tanks see the mobs they hold, are losing and have lost; healers and damage dealers see the mobs about to turn on them and the ones that have." },
		-- (2.1.53; the user's pick A of the Threat Colours Picks sketch, one colour a state for every role, then "Yes, add
		-- wheels")
		{ type = "colour", key = "threatSafeColour", parent = "threatColours", name = "Safe Colour",
		  desc = "Threat Colours By Role: a mob that is safe. For a tank, one it holds; for a healer or damage dealer, one nowhere near turning on them." },
		{ type = "colour", key = "threatCloseColour", parent = "threatColours", name = "Close Colour",
		  desc = "Threat Colours By Role: a mob a tank is losing, or one close to turning on a healer or damage dealer." },
		{ type = "colour", key = "threatAggroColour", parent = "threatColours", name = "Aggro Colour",
		  desc = "Threat Colours By Role: a mob a tank has lost, or one that has turned on a healer or damage dealer." },
		{ type = "header", name = "Combo Points" },
		{ type = "toggle", key = "comboPoints", name = "Combo Points",
		  desc = "Rogues and cat druids: your combo points on your target's nameplate." },
		{ type = "slider", key = "comboSize", parent = "comboPoints", name = "Combo Point Size", min = 50, max = 150, step = 5,
		  format = function(v) return string.format("%d%%", v) end,
		  desc = "The size of each combo point." },
		-- (2.1.19; the user, 2026-11-08: "the combo points need to be moveable") off the health bar's top edge
		{ type = "slider", key = "comboX", parent = "comboPoints", name = "Horizontal Offset", min = -100, max = 100, step = 1,
		  desc = "Moves the combo points left or right on the nameplate." },
		{ type = "slider", key = "comboY", parent = "comboPoints", name = "Vertical Offset", min = -50, max = 50, step = 1,
		  desc = "Moves the combo points up or down on the nameplate. The name moves out of their way." },
		-- (2.1.52; the configurator pass in the test VM, 2026-11-14: once the combo points were dragged on the Nameplate
		-- Designer's preview its place is theirs, and the two Offset sliders stood awake and moved nothing) what those
		-- two rows ask (Core/ConfigLayout.lua's `when`): the combo points stand at the code's own place, at your offsets
		-- -- false while the preview has given them a place. Read only, never a row of its own (L.unplaced), never saved
		{ type = "toggle", key = "comboAtOffsets", name = "Combo Points At Their Offsets",
		  get = function(db)
			local parts = db and db.parts
			return not (type(parts) == "table" and type(parts.combo) == "table")
		  end,
		  set = function() end,
		  desc = "Whether the combo points stand at their own place (the Offset sliders), not at one given on the preview." },
		-- (2.1.19; the user, 2026-11-08: "let users scale them from 50% - 200%") the badge Core/SwingBadge.lua lays on
		-- your target's plate (the Swing Timers' or the Personal Display's)
		{ type = "header", name = "Swing Badge" },
		{ type = "slider", key = "swingSize", name = "Swing Badge Size", min = 50, max = 200, step = 5,
		  format = function(v) return string.format("%d%%", v) end,
		  desc = "The size of your swing timer's weapon badge on your target's nameplate, or over the Personal Display." },
	},
})

local function Active()
	return M.isEnabled and M.db and M.db.bigCC
end

-- the combo points on the target's plate (their section below; the name's
-- lift is read by the crowd-control icon's offset before it)
local Combo = {}
-- the plate names' one table (one-look D6: the band behind the names, Show
-- Names As's cover, the names' watch and the crowd budget; its section below
-- RestoreAll)
local Plate = {}

--------------------------------------------------------------------------------
-- The names' form on nameplates (user, 2026-09-22) is drawn by a cover of
-- ours since one-look D6 (the Plate section below): the game's name text is
-- never written (it was set again after every CompactUnitFrame_UpdateName,
-- that is on every health update of every plate: hard rule 1). The unit
-- frames are Unit Frames'.
--------------------------------------------------------------------------------

-- a plate setup option (NamePlateSetupOptions: plain numbers), else fallback
local function SetupOption(key, fallback)
	local opts = NamePlateSetupOptions
	return (opts and Num(opts[key])) or fallback
end

-- The game's own anchors for a plate's name, `lift` units higher: as the
-- game's UpdateAnchors lays them for its setup style and the plate's
-- name-only state (Blizzard_NamePlateUnitFrame.lua:741-790; the name's own
-- anchors read secret here, so they are laid again from the plain options,
-- never read). Everything is decided before the name's anchors are cleared.
-- A name inside the bar (a name-only one too: the game lays it LEFT/RIGHT
-- inside the container) is left to the game, and so is a name-only answer
-- read secret. The look that holds the name registers with SetNamePlacer;
-- M:PlaceName below is the one seam (the combo points lift the name there).
function M:LayGameName(uf, lift)
	local name = uf and uf.name
	local container = uf and uf.HealthBarsContainer
	local styles = NamePlateConstants and NamePlateConstants.NAME_ANCHOR_STYLES
	if not (name and container and styles) then
		return
	end
	local style = SetupOption("unitNameAnchorStyle", styles.InsideHealthBar)
	if style == styles.InsideHealthBar then
		return
	end
	lift = lift or 0
	-- a name-only plate (a friendly player's): the game's :742, :748-749
	if type(uf.IsShowOnlyName) == "function" then
		local ok, only = pcall(uf.IsShowOnlyName, uf)
		if not ok or Secret(only) then
			return
		end
		if only == true then
			name:ClearAllPoints()
			name:SetJustifyH("CENTER")
			name:SetPoint("BOTTOMLEFT", container, "TOPLEFT", 4, 2 + lift)
			name:SetPoint("BOTTOMRIGHT", container, "TOPRIGHT", -4, 2 + lift)
			return
		end
	end
	local y = SetupOption("healthBarToNameAboveSpacing", 2) + lift
	name:ClearAllPoints()
	if style == styles.CenteredAboveHealthBar then
		name:SetJustifyH("CENTER")
		name:SetPoint("BOTTOM", container, "TOP", 0, y)
		return
	end
	local opts = NamePlateSetupOptions
	name:SetJustifyH(opts and opts.nameJustificationWhenAboveHealthBar or "LEFT")
	name:SetPoint("BOTTOMLEFT", container, "TOPLEFT", 0, y)
	-- the right end (the game's :772-788): on the level frame while it shows
	-- (it stands in for the game's displayLevelFrame and 'RIGHT' test, whose
	-- anchor reads secret), else on the container's right with the health
	-- text inside the bar (Camelot's setting), else left of the health text
	local lf = uf.PlayerLevelDiffFrame
	local hbText = container.healthBar and container.healthBar.Text
	local inside = opts and opts.healthTextInsideBarWhenNameAboveHealthBar
	if lf and MelloUI.Safe.Call(lf, "IsShown") then
		name:SetPoint("RIGHT", lf, "RIGHT", 0, 0)
	elseif not Secret(inside) and inside == true then
		name:SetPoint("RIGHT", container, "RIGHT", 0, 0)
	elseif hbText then
		name:SetPoint("RIGHT", hbText, "LEFT", -2, 0)
	end
end

-- A plate's name laid again with its lift (the combo points): where the look
-- that holds the name lays it (its placer answers true), else on the game's
-- own anchors. true while that look holds it.
function M:PlaceName(uf)
	-- (2.1.24) the place the Nameplate Designer gave it: there, over any look's own (the combo points' lift aside)
	-- (2.1.83: its kind's)
	local place = M.PartPlace("name", M.For(uf))
	if place and uf and uf.name and uf.HealthBarsContainer then
		M.LayPart(uf.name, uf.HealthBarsContainer, place)
		local point = type(place.point) == "string" and place.point or "CENTER"
		uf.name:SetJustifyH(point:find("LEFT") and "LEFT" or (point:find("RIGHT") and "RIGHT") or "CENTER")
		-- (2.1.87, GitHub issue 67: the alpha is Plate.NameAlpha's -- this wrote 1 on a name a cover had hidden, at
		-- every target change through the combo points' lift: the full name under the cover's first name)
		M.nameHidden[uf.name] = (place.show == false) or nil
		Plate.NameAlpha(uf)
		return true
	end
	if uf and uf.name and M.nameHidden[uf.name] then
		M.nameHidden[uf.name] = nil
		Plate.NameAlpha(uf)   -- (its place taken back: seen again, unless a cover stands for it)
	end
	local placer = Plate.placer
	if placer and placer(uf) then
		return true
	end
	M:LayGameName(uf, M:NameLift(uf))
	return false
end

-- the look that holds the plates' names (the Nameplate Kit's CentreName):
-- fn(uf) lays the name and answers true while it holds it; nil: none
function M:SetNamePlacer(fn)
	Plate.placer = type(fn) == "function" and fn or nil
end

--------------------------------------------------------------------------------
-- The parts' places (2.1.24, the Nameplate Designer: docs/plans/nameplate-designer.md; the user's picks of
-- BuildData/output/nameplate_designer_sketch, C A A B): what the designer's stage sets for a part -- { point, x, y,
-- show } on the plate's health bar's same point (Unit Frames' places) -- laid on the live plates and on the stage
-- alike; none: the code's own place, as before (nothing moves for anyone who never drags). A part's size stays its own
-- option's (CC Icon Size, Quest Icon Size): the stage reads and writes it through the place
--------------------------------------------------------------------------------
M.PART_SIZE = { cc = "ccSize", quest = "questIconSize", cast = "castHeight",   -- (2.1.53: the cast bar's height)
	healthtext = "healthTextSize",   -- (2.1.70: the health numbers' size)
	healthpct = "healthPctSize", name = "nameSize" }   -- (2.1.72: the percent's own, the names')
-- (2.1.52; the configurator pass in the test VM, 2026-11-14: two switches hid one part -- the preview's Show and the
-- module's own; the user: "Yes, go ahead") a part with a switch of the module's own is shown and hidden by that
-- switch alone: the preview offers no Show row and no Hide for it (Stage.Part), its row on the part's tab the one. A
-- `show` kept in such a part's place from before (hidden on the preview) goes over to its switch once: M.FoldShow
M.PART_SHOW = { cc = "bigCC", quest = "questIcon", threat = "threatLine", combo = "comboPoints" }
M.nameHidden = setmetatable({}, { __mode = "k" })   -- [a plate's name] = true while its place hides it

-- (2.1.83; a player on Discord, 2026-11-24: "when setting up nameplates and i click enemies tab. and then click the
-- name to edit or move, the name is also effecting friendly names. i would think if im under enemy tab should only
-- effect enemies. also i dont see a setting for general npc nameplates or only friendly nameplates?"; the user: "we
-- need a preview window for friendly npc and friendly player nameplates", then "Start at default") Three kinds of
-- plate, each with its own places and sizes:
--   "enemy"  everything that is no friend (a neutral too): the places and options there were before this
--   "npc"    a friendly NPC's: its places in npcParts, its sizes the enemy's option names with the prefix
--            (nameSize -> npcNameSize)
--   "ally"   a friendly player's: allyParts, allyNameSize ...
-- The friendly kinds start with nothing set: the game's own plate (the user's pick), so the Enemies' places and
-- sizes are no longer laid on them. A plate's kind is the game's own answer for it (its unit frame's IsFriend and
-- IsPlayer: Blizzard_NamePlateUnitFrame.lua UpdateIsFriend / UpdateIsPlayer), asked as the plate is laid and kept for
-- the plate while an answer reads secret or is refused (a plate never read: an enemy's, as before); forgotten when
-- the plate leaves (the game hands the frame to another unit).
--   M.kind                   the kind whose places and sizes are read now: set for the plate being laid (M.For) and
--                            by the designer's stage for its sample; every reader takes a kind of its own too
--   M.KindOf(uf), M.For(uf)  -> kind
--   M.KindKey(key, kind)     -> a kind's saved name for an option or "parts"
--   M.Opt(key[, kind, db])   -> a kind's size option
M.KINDS = { "enemy", "npc", "ally" }
M.KIND_PREFIX = { npc = "npc", ally = "ally" }
M.KIND_OPTS = { "plateSize", "plateWidth", "plateHeight", "castHeight", "healthTextSize", "healthPercentBeside",
	"healthPctSize", "nameSize", "castTimer" }   -- (2.1.107: Cast Timer)
M.kind = "enemy"
M.kindOf = setmetatable({}, { __mode = "k" })   -- [unit frame] = its kind as last read plain

-- (each name made once and kept: it is asked for with every plate that comes, and a name put together anew is
-- garbage a plate -- the suite's v140/nameplates N3)
local kindKeys = { npc = {}, ally = {} }
function M.KindKey(key, kind)
	kind = kind or M.kind
	local p = M.KIND_PREFIX[kind]
	if not p then
		return key
	end
	local made = kindKeys[kind]
	local name = made[key]
	if not name then
		name = p .. key:sub(1, 1):upper() .. key:sub(2)
		made[key] = name
	end
	return name
end

M.BASE_KEY = {}   -- [a kind's saved name] = { the enemy's name, the kind }
for _, kind in ipairs(M.KINDS) do
	for _, key in ipairs(M.KIND_OPTS) do
		M.BASE_KEY[M.KindKey(key, kind)] = { key, kind }
	end
	M.BASE_KEY[M.KindKey("parts", kind)] = { "parts", kind }
end

function M.Opt(key, kind, db)
	db = db or M.db or MelloUI:GetModuleDB("Nameplates")
	return db and db[M.KindKey(key, kind)]
end

function M.KindOf(uf)
	if type(uf) ~= "table" then
		return "enemy"
	end
	local friend, player = uf.IsFriend, uf.IsPlayer
	if type(friend) ~= "function" or type(player) ~= "function" then
		return M.kindOf[uf] or "enemy"
	end
	local okF, isFriend = pcall(friend, uf)
	if not okF or Secret(isFriend) then
		return M.kindOf[uf] or "enemy"
	end
	local kind = "enemy"
	if isFriend == true then
		local okP, isPlayer = pcall(player, uf)
		if not okP or Secret(isPlayer) then
			return M.kindOf[uf] or "enemy"
		end
		kind = isPlayer == true and "ally" or "npc"
	end
	M.kindOf[uf] = kind
	return kind
end

function M.For(uf)
	M.kind = M.KindOf(uf)
	return M.kind
end

-- (2.1.101; Wolvegrimm's pet name back after a fight, a revive -- HookUnitFrame's UpdateIsFriend / UpdateIsPlayer) the
-- plate laid again when its kind changed, or when its name is not as its kind's Designer place has it (a hidden name
-- seen: the unit cleared and set again on the same frame). Not before the game knows the friend answer (its isFriend
-- unset: OnUnitSet's IsPlayer comes first), nor without a Designer layout; a secret answer keeps the kind it had
M.KindCheck = Perf.Shared("UpdateIsFriend / UpdateIsPlayer on a nameplate (its kind)", function(uf)
	if type(uf) ~= "table" or rawget(uf, "isFriend") == nil or not M.HasLayout() then
		return
	end
	local was = M.kindOf[uf]
	local kind = M.KindOf(uf)
	local place = M.PartPlace("name", kind)
	local hide = place ~= nil and place.show == false
	local name = uf.name
	if was ~= kind or (name and (M.nameHidden[name] == true) ~= hide) then
		local ok, err = pcall(M.Relay, uf, true)
		if not ok then
			MelloUI:Notice("Nameplates: a plate's kind change failed: %s", tostring(err))
		end
	end
end)

-- the friendly kinds' options: the enemy's eight, each under its kind's name (made here, after the module's own:
-- one schema for the three), new with 2.1.83. Their rows: Core/ConfigLayout.lua, the designer's Friendly NPCs and
-- Friendly players
do
	local LABEL = { npc = "Friendly NPCs", ally = "Friendly Players" }
	local DESC = {
		plateSize = "These plates take the width and height set here instead of the game's.",
		castHeight = "The height of the cast bar on these nameplates. Game's: the height the game gives it.",
		castTimer = "The seconds left on a cast, at the right end of the cast bar on these nameplates.",
	}
	local base = {}
	for _, o in ipairs(M.options) do
		if o.key then
			base[o.key] = o
		end
	end
	for _, kind in ipairs({ "npc", "ally" }) do
		for _, key in ipairs(M.KIND_OPTS) do
			local o, copy = base[key], {}
			for k, v in pairs(o or {}) do
				copy[k] = v
			end
			copy.key = M.KindKey(key, kind)
			copy.parent = o and o.parent and M.KindKey(o.parent, kind) or nil
			copy.name = LABEL[kind] .. ": " .. tostring(o and o.name or key)
			copy.desc = DESC[key] or (o and o.desc)
			M.options[#M.options + 1] = copy
			M.defaults[copy.key] = M.defaults[key]
		end
		-- (2.1.83; the user: "some option for the health bar 'Hide when full HP'") Hide At Full Health, a friendly
		-- kind's own (M.LayFull, below)
		local full = M.KindKey("hideFull", kind)
		M.options[#M.options + 1] = { type = "toggle", key = full, name = LABEL[kind] .. ": Hide At Full Health",
			desc = "At full health only the name shows. The health bar shows as soon as they are hurt, and goes again once they are back at full health." }
		M.defaults[full] = false
		M.BASE_KEY[full] = { "hideFull", kind }
	end
	-- (2.1.88) Class Coloured Player Names: the friendly players' own switch, under its kind's name as the others
	M.BASE_KEY[M.KindKey("classNames", "ally")] = { "classNames", "ally" }
end

function M.PartPlace(key, kind)
	local db = M.db or MelloUI:GetModuleDB("Nameplates")
	local all = db and db[M.KindKey("parts", kind)]
	local t = type(all) == "table" and all[key]
	return type(t) == "table" and t or nil
end

-- (2.1.52) the places read once at the module's start and whenever they are written whole (a profile): a part of
-- M.PART_SHOW hidden by its place's `show` is hidden by its switch from then on, its place kept without the flag
function M.FoldShow()
	local db = M.db or MelloUI:GetModuleDB("Nameplates")
	local all = db and db.parts   -- (the enemy's: the only store that ever held the old form)
	if type(all) ~= "table" then
		return
	end
	local found = false
	for key in pairs(M.PART_SHOW) do
		local t = all[key]
		if type(t) == "table" and t.show ~= nil then
			found = true
		end
	end
	-- (2.1.53) a size kept in the cast bar's place from before (the preview's wheel) goes over to Cast Bar Height once
	local cast = all.cast
	local castSize = type(cast) == "table" and Num(cast.size)
	if not (found or castSize) then
		return
	end
	local fresh = {}
	for k, v in pairs(all) do
		fresh[k] = v
	end
	if castSize then
		local copy = {}
		for k, v in pairs(cast) do
			if k ~= "size" then
				copy[k] = v
			end
		end
		fresh.cast = copy
		local size = math.floor(castSize + 0.5)
		if (Num(db.castHeight) or 0) <= 0 and size ~= math.floor(M.CastHeight("enemy") + 0.5) then
			MelloUI:NotifySettingChanged("Nameplates", "castHeight", size)
		end
	end
	for key, switch in pairs(M.PART_SHOW) do
		local t = all[key]
		if type(t) == "table" and t.show ~= nil then
			local copy = {}
			for k, v in pairs(t) do
				if k ~= "show" then
					copy[k] = v
				end
			end
			fresh[key] = copy
			if t.show == false and db[switch] ~= false then
				MelloUI:NotifySettingChanged("Nameplates", switch, false)
			end
		end
	end
	MelloUI:NotifySettingChanged("Nameplates", "parts", fresh)
end

-- (a fresh table each write: the saved one is never changed in place; a size goes to the part's own option)
function M.SetPartPlace(key, t, kind)
	local db = M.db or MelloUI:GetModuleDB("Nameplates")
	if not db then
		return
	end
	kind = kind or M.kind
	-- (2.1.83) a kind's own size option and its own places
	local sizeKey = M.PART_SIZE[key] and M.KindKey(M.PART_SIZE[key], kind)
	local partsKey = M.KindKey("parts", kind)
	if type(t) == "table" and sizeKey and Num(t.size) then
		-- (2.1.53) only a size that changed: a drag carries the part's size along, and the cast bar's height left at
		-- the game's (Cast Bar Height 0) stays the game's
		local size = math.floor(Num(t.size) + 0.5)
		local now = key == "cast" and M.CastHeight(kind) or Num(db[sizeKey])
		if size ~= (now and math.floor(now + 0.5)) then
			MelloUI:NotifySettingChanged("Nameplates", sizeKey, size)
		end
	end
	-- (2.1.70; the user: "make it so that people can move, enable and disable the Nameplate Text on the preview") the
	-- health numbers placed or shown while the game shows none of them: the game's own number and percent switched on
	if (key == "healthtext" or key == "healthpct") and type(t) == "table" and t.show ~= false then
		M.ShowHealthText()
	end
	local all = {}
	for k, v in pairs(type(db[partsKey]) == "table" and db[partsKey] or {}) do
		all[k] = v
	end
	if type(t) == "table" then
		local copy = {}
		for k, v in pairs(t) do
			if k ~= "size" or not sizeKey then
				copy[k] = v
			end
		end
		all[key] = copy
	else
		all[key] = nil
	end
	MelloUI:NotifySettingChanged("Nameplates", partsKey, next(all) and all or nil)
end

-- a place laid on a region: its point on the box's same point; `scale` the region's own (its offsets given unscaled)
function M.LayPart(region, box, place, scale)
	local point = type(place.point) == "string" and place.point or "CENTER"
	local s = (Num(scale) and scale > 0) and scale or 1
	region:ClearAllPoints()
	region:SetPoint(point, box, point, (Num(place.x) or 0) / s, (Num(place.y) or 0) / s)
end

-- (2.1.24, stage 2) the plates' layout is MelloUI's to keep after the game's: a part placed, or Own Plate Size on
function M.HasLayout()
	local db = M.db
	if db == nil then
		return false
	end
	for _, kind in ipairs(M.KINDS) do   -- (2.1.83: any kind's)
		local parts = db[M.KindKey("parts", kind)]
		if (type(parts) == "table" and next(parts) ~= nil) or M.Opt("plateSize", kind, db) == true
			or (Num(M.Opt("castHeight", kind, db)) or 0) > 0 or (Num(M.Opt("healthTextSize", kind, db)) or 0) > 0
			or M.Opt("healthPercentBeside", kind, db) == true or (Num(M.Opt("healthPctSize", kind, db)) or 0) > 0
			or (Num(M.Opt("nameSize", kind, db)) or 0) > 0 or (kind ~= "enemy" and M.Opt("hideFull", kind, db) == true) then
			return true
		end
	end
	return false
end

-- (2.1.53; the user, 2026-11-15: "the CastBar shown in the Preview does not match in actual Combat, the castbar is
-- hidden behind the Nameplate, that should not be the case ever, how it looks in the preview should reflect how it
-- looks in game") the cast bar is MelloUI's to lay while Own Plate Size is on, the cast bar has a place or its own
-- height (`db`: the stage's, else the module's); else the game lays it, and the preview draws the game's layout
function M.OwnCast(db, kind)
	db = db or M.db
	return type(db) == "table" and (M.Opt("plateSize", kind, db) == true
		or (Num(M.Opt("castHeight", kind, db)) or 0) > 0 or M.PartPlace("cast", kind) ~= nil)
end

-- the cast bar's height: Cast Bar Height, at least 3; 0 the game's (NamePlateSetupOptions.castBarHeight)
function M.CastHeight(kind)
	local v = Num(M.Opt("castHeight", kind))
	if v and v > 0 then
		return math.max(3, v)
	end
	return SetupOption("castBarHeight", 6)
end

-- (2.1.53) the cast bar where MelloUI lays it: ONE path for the live plate's (the game's castBar, its Icon and its
-- Text) and the preview's sample (f.cast, f.castIcon, f.castText) -- on its place on the health bar `box`, else under
-- it; as wide as the bar `w` less its icon, `h` high; the icon left of it as high as the bar, the spell's name inside
-- it. (Before, the live plate laid the game's container on the place, `h` high, and the game's bar stood on its icon
-- inside the container, its 10 units up: over the health bar.)
function M.LayCast(bar, icon, text, box, place, h, w)
	bar:ClearAllPoints()
	if place then
		M.LayPart(bar, box, place)
		bar:SetSize(math.max(10, w - h - 1), h)
	else
		local y = -(SetupOption("castBarToHealthBarSpacing", 2) + 4)
		bar:SetPoint("TOPLEFT", box, "BOTTOMLEFT", h + 1, y)
		bar:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 0, y)
		bar:SetHeight(h)
	end
	if icon then
		icon:ClearAllPoints()
		icon:SetPoint("RIGHT", bar, "LEFT", -1, 0)
		icon:SetSize(h, h)
	end
	if text then
		text:ClearAllPoints()
		text:SetPoint("LEFT", bar, "LEFT", 3, 0)
	end
end

-- (2.1.53) the game's own cast bar layout on its container `box` (Blizzard_NamePlateCastingBar.lua
-- ApplyStyleAndAnchoring, never called; its heights ApplyFrameOptions'): the live plate's anchors given back when
-- MelloUI stops laying it, and the preview's sample while the game lays it. `border`: the classic style's frame (the
-- sample has none: the box's centre, the border's width)
function M.GameCast(bar, icon, text, box, border)
	local opts = rawget(_G, "NamePlateSetupOptions")
	local classic = type(opts) == "table" and opts.useClassicCastBar
	local inside = type(opts) == "table" and opts.spellNameInsideCastBar
	classic = not Secret(classic) and classic == true
	inside = not Secret(inside) and inside == true
	bar:ClearAllPoints()
	bar:SetHeight(SetupOption("castBarHeight", 6))
	icon:ClearAllPoints()
	icon:SetSize(SetupOption("castIconWidth", 10), SetupOption("castIconHeight", 10))
	text:ClearAllPoints()
	if classic then
		local hs, vs = SetupOption("horizontalScale", 1), SetupOption("verticalScale", 1)
		bar:SetPoint("TOPLEFT", box, "TOPLEFT", 20.75 * hs, 0.5 * vs)
		bar:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3.5 * hs, 0.5 * vs)
		if border then
			icon:SetPoint("CENTER", border, "LEFT", 11.5 * hs, 0)
		else
			icon:SetPoint("CENTER", box, "CENTER", -SetupOption("castBarBorderWidth", 128) / 2 + 11.5 * hs, 0)
		end
		text:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, -1 * vs)
		text:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, -1 * vs)
		return
	end
	if inside then
		bar:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
		bar:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
		icon:SetPoint("LEFT", bar, "LEFT", 0, 0)
	else
		icon:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, 0)
		bar:SetPoint("BOTTOM", icon, "TOP", 0, 0)
		bar:SetPoint("LEFT", box, "BOTTOMLEFT", 0, 0)
		bar:SetPoint("RIGHT", box, "BOTTOMRIGHT", 0, 0)
	end
	text:SetPoint("LEFT", icon, "RIGHT", 2, 0)
end

-- the game's container's height for its layout (ApplyFrameOptions': the bar, and the icon's row under it unless the
-- name is inside the bar)
function M.GameCastRoom()
	local opts = rawget(_G, "NamePlateSetupOptions")
	local inside = type(opts) == "table" and opts.spellNameInsideCastBar
	inside = not Secret(inside) and inside == true
	return SetupOption("castBarHeight", 6) + (inside and 0 or SetupOption("castIconHeight", 10))
end

-- (2.1.24, stage 2) the game's own parts at their places, after its UpdateAnchors: the level badge and the raid
-- marker (scaled to their size), the debuff and buff rows (MelloUI's debuff row hangs on the game's: it follows), the
-- plate's width and height (Own Plate Size) and the cast bar. Widget calls on the plate's own regions only (never a
-- field of the game's written, never its layout asked for); a part whose place is taken back gets the game's own
-- anchors again (Blizzard_NamePlateUnitFrame.lua UpdateAnchors, Camelot's level frame: LEFT 5 off the bar's RIGHT)
-- (2.1.29; the user, of the elite icon over a plate's name: "what is it attached to?" -- "Own part") the elite / rare
-- icon (the game's ClassificationFrame, 20 units) a part of its own
M.GAME_PARTS = { level = { "PlayerLevelDiffFrame", 15 }, raid = { "RaidTargetFrame", 22 },
	debuffs = { "DebuffListFrame", nil, true }, buffs = { "BuffListFrame", nil, true },
	elite = { "ClassificationFrame", 20 } }
-- (2.1.29) the game hangs the elite icon on the raid marker and its buffs on the elite icon (Blizzard_NamePlates.xml):
-- the one before placed (or moved so), a part with no place of its own stays where the game lays it beside the bar
M.HUNG_ON = { elite = "raid", buffs = "elite" }
function M.Moved(key)
	local on = M.HUNG_ON[key]
	return on ~= nil and (M.PartPlace(on) ~= nil or M.Moved(on))
end
M.laidGame = setmetatable({}, { __mode = "k" })   -- [a game region] = true while a place lays it
M.barsLaid = setmetatable({}, { __mode = "k" })   -- [unit frame] = true while its bars are held here

local function GameHome(key, region, uf, hb)
	region:ClearAllPoints()
	if key == "level" then
		region:SetPoint("LEFT", hb, "RIGHT", 5, 0)
	elseif key == "raid" then
		region:SetPoint("RIGHT", hb, "LEFT", 0, 0)
	elseif key == "debuffs" then
		local get = C_CVar and C_CVar.GetCVar
		local ok, pad = false, nil
		if get then
			ok, pad = pcall(get, "nameplateDebuffPadding")
		end
		region:SetPoint("LEFT", hb, "LEFT", 0, 0)
		region:SetPoint("BOTTOM", uf.name or hb, "TOP", 0, (ok and tonumber(pad)) or 0)
	elseif key == "buffs" then
		region:SetPoint("RIGHT", uf.ClassificationFrame or hb, "LEFT", -5, 0)
	elseif key == "elite" then
		region:SetPoint("RIGHT", uf.RaidTargetFrame or hb, "LEFT", 0, 0)
	end
end

-- (2.1.29) a hung part's home on the bar while the part it hangs on is moved: where the game's chain lays it with the
-- raid marker at home (its 22 units; the elite icon's 20 and the buffs' gap of 5)
local BAR_HOME = { elite = -22, buffs = -(22 + 20 + 5) }
local function BarHome(key, region, hb)
	region:ClearAllPoints()
	region:SetPoint("RIGHT", hb, "LEFT", BAR_HOME[key] or 0, 0)
end

-- the level badge's room on the bar's right (the game keeps the bar short of it while it shows), 0 when it has a place
local function LevelRoom(uf)
	local lf = uf.PlayerLevelDiffFrame
	if not lf or M.PartPlace("level") or MelloUI.Safe.Call(lf, "IsShown") ~= true then
		return 0
	end
	local ok, w = pcall(lf.GetWidth, lf)
	return ((ok and Num(w)) or 15) + 5
end

-- (2.1.58) the health bar's height as the plates lay it -- Own Plate Size's Plate Height while it is on, else the
-- game's own (NamePlateSetupOptions.healthBarHeight): plain numbers, never a plate's size read back (those read
-- secret). Oldschool's frame set sizes its nameplate painting by it (MelloUI_Oldschool/Modules/NameplatePanel.lua)
-- (2.1.83: a kind's -- one named, a plate's (its unit frame handed in), else the enemy's)
function M.BarHeight(kind)
	kind = type(kind) == "table" and M.KindOf(kind) or (type(kind) == "string" and kind) or "enemy"
	local h = M.Opt("plateSize", kind) == true and Num(M.Opt("plateHeight", kind))
	if h then
		return h
	end
	return SetupOption("healthBarHeight", 20)
end

-- the bars: Own Plate Size's width (the whole plate: the bar and the level badge's room) and height, and the cast
-- bar -- the health bar held on the frame where it stood (over the game's cast bar room), the game's cast bar itself
-- laid as the preview lays its sample (M.LayCast: its place, else under the health bar; Cast Bar Height), its
-- container left where the game put it (shown or hidden by the place's Show); none of those set: the game's own
-- anchors again
function M.LayBars(uf, hb)
	local container = uf.CastBarsContainer
	if not container then
		return
	end
	local cb = container.castBar
	local db = M.db
	local kind = M.For(uf)   -- (2.1.83: this plate's kind, for every reader under here)
	local own = M.Opt("plateSize") == true
	local place = M.PartPlace("cast")
	local inset = SetupOption("insetWidth", 12)
	local gap = SetupOption("castBarToHealthBarSpacing", 2)
	if not M.OwnCast(db, kind) then
		if M.barsLaid[uf] then
			M.barsLaid[uf] = nil
			container:ClearAllPoints()
			container:SetPoint("BOTTOMLEFT", uf, "BOTTOMLEFT", inset, 0)
			container:SetPoint("BOTTOMRIGHT", uf, "BOTTOMRIGHT", -inset, 0)
			container:SetAlpha(1)
			if cb and cb.Icon and cb.Text then
				M.GameCast(cb, cb.Icon, cb.Text, container, cb.Border)
			end
			hb:ClearAllPoints()
			hb:SetPoint("BOTTOMLEFT", container, "TOPLEFT", 0, gap)
			hb:SetPoint("BOTTOMRIGHT", container, "TOPRIGHT", -LevelRoom(uf), gap)
			hb:SetHeight(SetupOption("healthBarHeight", 20))
		end
		return
	end
	M.barsLaid[uf] = true
	local ok, ufW = pcall(uf.GetWidth, uf)
	local w = (own and Num(M.Opt("plateWidth"))) or ((ok and Num(ufW)) and (ufW - 2 * inset)) or 166
	local h = (own and Num(M.Opt("plateHeight"))) or SetupOption("healthBarHeight", 20)
	local barW = math.max(10, w - LevelRoom(uf))
	hb:ClearAllPoints()
	hb:SetPoint("BOTTOMLEFT", uf, "BOTTOM", -w / 2, SetupOption("castBarHeight", 16) + gap)
	hb:SetSize(barW, h)
	-- (the container along the frame's bottom at the plate's width and the game's own height for it: the cast bar no
	-- longer stands in it, it only carries the place's Show)
	container:ClearAllPoints()
	container:SetPoint("BOTTOMLEFT", uf, "BOTTOM", -w / 2, 0)
	container:SetSize(w, M.GameCastRoom())
	container:SetAlpha(place and place.show == false and 0 or 1)
	if not cb then
		return
	end
	M.LayCast(cb, cb.Icon, cb.Text, hb, place, M.CastHeight(), barW)
	-- never under the health bar's own parts (the threat line, the combo points, the rims: a few levels over it)
	local okC, lc = pcall(cb.GetFrameLevel, cb)
	local okH, lh = pcall(hb.GetFrameLevel, hb)
	lc, lh = okC and Num(lc), okH and Num(lh)
	if lc and lh and lc < lh + M.CAST_OVER then
		cb:SetFrameLevel(lh + M.CAST_OVER)
	end
end
M.CAST_OVER = 14   -- (levels over the health bar: past the threat line's 5 and the combo points' 8-12)

-- (2.1.70; Wolvegrimm, Discord 2026-11-22) the game's health numbers on a plate -- its health bar's Text (the one
-- shown when the game shows the number or the percent alone), RightText (the number) and LeftText (the percent): the
-- game swaps the two names, Blizzard_NamePlateHealthBar.lua OnLoad -- at Health Text Size (0: the game's,
-- NamePlateSetupOptions.healthBarFontHeight, as its ApplyFrameOptions sets them) and, Percent Beside The Bar, the
-- number in the middle of the bar and the percent beside it, right of the level badge while it shows there. Laid
-- after the game's UpdateAnchors (M.LayGameParts: an add, an option or style change, never per update); both taken
-- back: the game's own height and anchors again (GameTextHome)
-- (2.1.70, the same day; the user: "make it so that people can move, enable and disable the Nameplate Text on the
-- preview") the numbers a part of the Nameplate Designer's ("healthtext"): placed, the number (and the single text) on
-- its place on the bar, the percent right of the number (beside the bar with Percent Beside The Bar); hidden, all three
-- unseen (alpha); its size Health Text Size
M.textLaid = setmetatable({}, { __mode = "k" })   -- [unit frame] = "size" | "beside" | "placed" while laid here
M.INFO_CVAR = "nameplateInfoDisplay"   -- (the game's: NamePlateConstants.INFO_DISPLAY_CVAR, a bit for each thing shown)

-- what the game shows of its health numbers (its Nameplates options): the number, the percent, and true when it shows
-- neither (then both are answered: what switching them on shows)
function M.HealthBits()
	local C = rawget(_G, "C_CVar")
	local get = type(C) == "table" and C.GetCVarBitfield
	if type(get) ~= "function" then
		return true, true, false
	end
	local consts = rawget(_G, "NamePlateConstants")
	local cvar = type(consts) == "table" and type(consts.INFO_DISPLAY_CVAR) == "string" and consts.INFO_DISPLAY_CVAR
		or M.INFO_CVAR
	local E = rawget(_G, "Enum")
	local D = type(E) == "table" and E.NamePlateInfoDisplay
	local okN, n = pcall(get, cvar, (type(D) == "table" and Num(D.CurrentHealthValue)) or 2)
	local okP, p = pcall(get, cvar, (type(D) == "table" and Num(D.CurrentHealthPercent)) or 1)
	n = okN and not Secret(n) and n == true
	p = okP and not Secret(p) and p == true
	if not (n or p) then
		return true, true, true
	end
	return n, p, false
end

-- the game's number and percent switched on while it shows neither (its own setting, steered: never in a fight)
function M.ShowHealthText()
	local _, _, none = M.HealthBits()
	local C = rawget(_G, "C_CVar")
	local set = type(C) == "table" and C.SetCVarBitfield
	if not none or type(set) ~= "function" or InCombatLockdown() then
		return
	end
	local consts = rawget(_G, "NamePlateConstants")
	local cvar = type(consts) == "table" and type(consts.INFO_DISPLAY_CVAR) == "string" and consts.INFO_DISPLAY_CVAR
		or M.INFO_CVAR
	local E = rawget(_G, "Enum")
	local D = type(E) == "table" and E.NamePlateInfoDisplay
	pcall(set, cvar, (type(D) == "table" and Num(D.CurrentHealthValue)) or 2, true)
	pcall(set, cvar, (type(D) == "table" and Num(D.CurrentHealthPercent)) or 1, true)
end

-- the game's anchors for the three (Blizzard_NamePlateUnitFrame.lua UpdateAnchors: the percent at the bar's right,
-- the number left of it, the single text left of that; over the bar, or over its top while the name stands above it
-- with the numbers outside). TextSpot: the percent's own spot (point, the bar's point, x, y) -- (2.1.72) the number's
-- while the percent stands on a place of its own
local function TextSpot()
	local styles = NamePlateConstants and NamePlateConstants.NAME_ANCHOR_STYLES
	local opts = rawget(_G, "NamePlateSetupOptions")
	local style = styles and SetupOption("unitNameAnchorStyle", styles.InsideHealthBar)
	local inside = type(opts) == "table" and opts.healthTextInsideBarWhenNameAboveHealthBar
	local classic = type(opts) == "table" and opts.useClassicHealthBar
	inside = not Secret(inside) and inside == true
	classic = not Secret(classic) and classic == true
	if styles and style == styles.AboveHealthBar and not inside then
		return "BOTTOMRIGHT", "TOPRIGHT", -4, 2, true
	end
	return "RIGHT", "RIGHT", -4, (styles and style == styles.CenteredAboveHealthBar and classic) and -0.5 or 0, false
end
M.TextSpot = TextSpot

local function GameTextHome(bar, single, value, pct)
	local p, rp, x, y, top = TextSpot()
	for _, fs in ipairs({ single, value, pct }) do
		fs:ClearAllPoints()
	end
	pct:SetPoint(p, bar, rp, x, y)
	if top then
		value:SetPoint("BOTTOMRIGHT", pct, "BOTTOMLEFT", -2, 0)
		single:SetPoint("BOTTOMRIGHT", value, "BOTTOMLEFT", 2, 0)
		return
	end
	value:SetPoint("RIGHT", pct, "LEFT", -2, 0)
	single:SetPoint("RIGHT", value, "LEFT", 2, 0)
end

-- (2.1.72; Wolvegrimm, Discord 2026-11-22: "have the % and total value inside the bar but move them separately ... I
-- also like to have 100% smaller than the actual values") the number and the percent two parts of the Nameplate
-- Designer's: "healthtext" the number (and the single text: the number or the percent shown alone), "healthpct" the
-- percent -- each on its own place, shown or hidden on its own, the percent at Percent Size (0: the number's). The
-- game's anchors laid first while anything moves, then each where it goes: the number on its place, else centred
-- (Percent Beside The Bar), else -- the percent gone to its own place -- on the percent's spot at the bar's right; the
-- percent on its place, else beside the bar, else right of a placed number
function M.LayHealthText(uf)
	local hb = uf and uf.HealthBarsContainer
	local bar = hb and hb.healthBar
	local single, value, pct = bar and bar.Text, bar and bar.RightText, bar and bar.LeftText
	if not (single and value and pct) then
		return
	end
	M.For(uf)   -- (2.1.83: this plate's kind)
	local size = math.floor((Num(M.Opt("healthTextSize")) or 0) + 0.5)
	local psize = math.floor((Num(M.Opt("healthPctSize")) or 0) + 0.5)
	local beside = M.Opt("healthPercentBeside") == true
	local place, pplace = M.PartPlace("healthtext"), M.PartPlace("healthpct")
	local was = M.textLaid[uf]
	local game = SetupOption("healthBarFontHeight", 16)
	if size <= 0 and psize <= 0 and not beside and not place and not pplace then
		if was then
			M.textLaid[uf] = nil
			for _, fs in ipairs({ single, value, pct }) do
				fs:SetTextHeight(game)
				fs:SetAlpha(1)
			end
			if was ~= "size" then
				GameTextHome(bar, single, value, pct)
			end
		end
		return
	end
	local moved = (place or pplace or beside) and true or false
	M.textLaid[uf] = moved and "moved" or "size"
	local h = size > 0 and size or game
	single:SetTextHeight(h)
	value:SetTextHeight(h)
	pct:SetTextHeight(psize > 0 and psize or h)
	local a = (place and place.show == false) and 0 or 1
	single:SetAlpha(a)
	value:SetAlpha(a)
	pct:SetAlpha((pplace and pplace.show == false) and 0 or 1)
	if not moved then
		if was == "moved" then
			GameTextHome(bar, single, value, pct)
		end
		return
	end
	GameTextHome(bar, single, value, pct)
	if place then
		M.LayPart(value, bar, place)
		M.LayPart(single, bar, place)
	elseif beside then
		single:ClearAllPoints()
		single:SetPoint("CENTER", bar, "CENTER", 0, 0)
		value:ClearAllPoints()
		value:SetPoint("CENTER", bar, "CENTER", 0, 0)
	elseif pplace then
		local p, rp, x, y = TextSpot()
		value:ClearAllPoints()
		value:SetPoint(p, bar, rp, x, y)
	end
	if pplace then
		M.LayPart(pct, bar, pplace)
	elseif beside then
		pct:ClearAllPoints()
		pct:SetPoint("LEFT", M.BesideOf(uf, bar), "RIGHT", 3, 0)
	elseif place then
		pct:ClearAllPoints()
		pct:SetPoint("LEFT", value, "RIGHT", 2, 0)
	end
end

-- what the percent stands beside: the level badge while it shows on the bar's right, else the bar
function M.BesideOf(uf, bar)
	local lf = uf.PlayerLevelDiffFrame
	return (lf and not M.PartPlace("level") and MelloUI.Safe.Call(lf, "IsShown") == true) and lf or bar
end

-- (2.1.72) the swing badge's neighbour on your target's plate (Core/SwingBadge.lua): the percent while it stands beside
-- the bar there (the badge steps past it -- Wolvegrimm: "The new Nameplate life % outside the bar gets hidden by the
-- Swing Timer"), else nil (the badge beside the level badge, as before)
function M:BesideAnchor(uf)
	local bar = uf and uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar
	local pct = bar and bar.LeftText
	M.For(uf)   -- (2.1.83: this plate's kind)
	if pct and M.Opt("healthPercentBeside") == true and not M.PartPlace("healthpct") and M.textLaid[uf] == "moved" then
		return pct
	end
	return nil
end

-- (2.1.72; Wolvegrimm: "if we could also select the size of the names it would be great!") Name Size on a plate's name,
-- its cover (Show Names As) and its measure (the band behind it), after the game's UpdateAnchors (M.LayGameParts: its
-- ApplyFrameOptions set the game's height just before); 0 after a size: the game's height again
M.nameLaid = setmetatable({}, { __mode = "k" })   -- [unit frame] = true while a Name Size is on its name
function M.LayNameSize(uf)
	local name = uf and uf.name
	if not name then
		return
	end
	M.For(uf)   -- (2.1.83: this plate's kind)
	local size = math.floor((Num(M.Opt("nameSize")) or 0) + 0.5)
	if size <= 0 and not M.nameLaid[uf] then
		return
	end
	M.nameLaid[uf] = size > 0 or nil
	local h = size > 0 and size or SetupOption("healthBarFontHeight", 16)
	for _, fs in ipairs({ name, Plate.coverOf[name] or false, Plate.measureOf[uf] or false }) do
		if fs and fs.SetTextHeight then
			fs:SetTextHeight(h)
		end
	end
end

--------------------------------------------------------------------------------
-- Hide At Full Health (2.1.83; the user, 2026-11-24, of what players ask for a lot: "the option if the friendly is on
-- full hp only its name shows, but when he takes damage dynamically his hp bar shows, some option for the health bar
-- 'Hide when full HP'"). A friendly kind's own switch (npcHideFull, allyHideFull): the plate's health bar -- its
-- container: the bar, its frame and its numbers -- and the level badge beside it are unseen while the unit is at full
-- health. A unit's health reads secret on this client, so nothing is compared: the game's own UnitHealthPercent hands
-- the health through a step curve of ours (1 under full health, 0 at it) and its answer, secret or not, is given to
-- the regions as their alpha (Region:SetAlpha takes one). Asked as the plate is laid and at the unit's UNIT_HEALTH /
-- UNIT_MAXHEALTH -- nothing per frame, the two events heard only while a switch is on. The switch off, the plate
-- another kind's or gone to another unit: alpha 1 again. A client without the curve or the reader: the bar stays.
--------------------------------------------------------------------------------
M.FULL = { curve = nil, laid = setmetatable({}, { __mode = "k" }), units = {}, listening = false }

function M.FullCurve()
	local F = M.FULL
	if F.curve == nil then
		F.curve = false
		local CU, E = rawget(_G, "C_CurveUtil"), rawget(_G, "Enum")
		local step = type(E) == "table" and type(E.LuaCurveType) == "table" and E.LuaCurveType.Step
		if type(CU) == "table" and type(CU.CreateCurve) == "function" and step ~= nil
			and type(rawget(_G, "UnitHealthPercent")) == "function" then
			local ok, curve = pcall(CU.CreateCurve)
			if ok and curve and pcall(curve.SetType, curve, step) and pcall(curve.AddPoint, curve, 0, 1)
				and pcall(curve.AddPoint, curve, 1, 0) then
				F.curve = curve
			end
		end
	end
	return F.curve or nil
end

function M.FullWanted(kind)
	return M.KIND_PREFIX[kind] ~= nil and M.Opt("hideFull", kind) == true
end

-- any friendly kind's switch on: the health events are wanted
function M.FullOn()
	local db = M.db
	if not (db and M.isEnabled) then
		return false
	end
	for kind in pairs(M.KIND_PREFIX) do
		if M.Opt("hideFull", kind, db) == true then
			return true
		end
	end
	return false
end

-- the level badge fades with the bar unless its own place hides it
local function FullBadge(uf, kind)
	local lf = uf.PlayerLevelDiffFrame
	local place = M.PartPlace("level", kind)
	return (lf and not (place and place.show == false)) and lf or nil
end

-- the alpha now: the unit's health through the curve (never read here). true when it was given
function M.FullAlpha(uf, unit, kind)
	local curve = M.FullCurve()
	local hb = uf.HealthBarsContainer
	if not (curve and hb) then
		return false
	end
	local ok, a = pcall(UnitHealthPercent, unit, true, curve)
	if not ok or not pcall(hb.SetAlpha, hb, a) then
		return false
	end
	local lf = FullBadge(uf, kind)
	if lf then
		pcall(lf.SetAlpha, lf, a)
	end
	return true
end

function M.FullOff(uf)
	local F = M.FULL
	local unit = F.laid[uf]
	if not unit then
		return
	end
	F.laid[uf] = nil
	if F.units[unit] == uf then
		F.units[unit] = nil
	end
	local hb = uf.HealthBarsContainer
	if hb then
		hb:SetAlpha(1)
	end
	local lf = FullBadge(uf, M.kindOf[uf])
	if lf then
		lf:SetAlpha(1)
	end
end

function M.LayFull(uf)
	local F = M.FULL
	if not (uf and uf.HealthBarsContainer) then
		return
	end
	local kind = M.For(uf)
	local unit = uf.unit
	if Secret(unit) or type(unit) ~= "string" then
		unit = nil
	end
	if unit and M.FullWanted(kind) and M.FullAlpha(uf, unit, kind) then
		local was = F.laid[uf]
		if was and was ~= unit and F.units[was] == uf then
			F.units[was] = nil
		end
		F.laid[uf], F.units[unit] = unit, uf
		return
	end
	M.FullOff(uf)
end

-- the two health events heard while a switch is on (`on` false: the module going off -- every bar seen again)
function M.FullListen(on)
	local F = M.FULL
	local frame = Plate.frame
	local want = on ~= false and M.FullOn()
	if frame and want ~= F.listening then
		F.listening = want
		if want then
			frame:RegisterEvent("UNIT_HEALTH")
			frame:RegisterEvent("UNIT_MAXHEALTH")
		else
			frame:UnregisterEvent("UNIT_HEALTH")
			frame:UnregisterEvent("UNIT_MAXHEALTH")
		end
	end
	if not want then
		for uf in pairs(F.laid) do
			M.FullOff(uf)
		end
	end
end

--------------------------------------------------------------------------------
-- (2.1.107; Wolvegrimm, Discord 2026-11-24: "think we can have cast timer on target nameplate as well?") Cast Timer:
-- the seconds left on a cast at the right end of a plate's cast bar, each kind's own switch (castTimer; off at first).
-- A text of MelloUI's own on a frame of its own on the game's cast bar (seen and unseen with it; nothing of the game's
-- written). The time is the cast's duration object (UnitCastingDuration / UnitChannelDuration), asked as the cast
-- starts, is pushed back or its plate comes; what it has left is written into the text as the game hands it out -- a
-- secret number where casts are secret: never read, compared or counted with, SetFormattedText takes it. One clock
-- for all the plates casting, ten times a second, only while one is; the cast events are heard only while a switch
-- is on. A client that will not hand the time out: the text stays empty, said once in the log.
--------------------------------------------------------------------------------
M.CastTime = {
	EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_DELAYED",
		"UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
		"UNIT_SPELLCAST_CHANNEL_STOP" },
	STARTS = { UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_DELAYED = true,
		UNIT_SPELLCAST_CHANNEL_UPDATE = true },
	HEARS = {}, NONE = {},
	STEP = 0.1,     -- s between two writes
	GIVE_UP = 5,    -- writes refused in a row with none ever taken: this client does not hand the time out
	INSET = 3,      -- the text's distance from the bar's right end
	FONT = "SystemFont_NamePlateCastBar",   -- (the game's own for the cast bar's text)
	of = setmetatable({}, { __mode = "k" }),   -- [the game's cast bar] = { text, dur }
	active = {},                               -- [unit] = its cast bar's entry while it casts
	listening = false, clock = nil, since = 0, fails = 0, worked = false, refused = false,
}
do
	local T = M.CastTime
	for _, e in ipairs(T.EVENTS) do
		T.HEARS[e] = true
	end

	-- a kind's switch is on
	function T.On()
		local db = M.db
		if not (M.isEnabled and db) then
			return false
		end
		for _, kind in ipairs(M.KINDS) do
			if M.Opt("castTimer", kind, db) == true then
				return true
			end
		end
		return false
	end

	-- what is left of the cast written (one function for every text, called protected: nothing made a tick)
	function T.Write(e)
		e.text:SetFormattedText("%.1f", e.dur:GetRemainingDuration())
	end

	function T.Stop(unit)
		if type(unit) ~= "string" or Secret(unit) then
			return
		end
		local e = T.active[unit]
		if e then
			T.active[unit] = nil
			e.dur = nil
			e.text:SetText("")
		end
	end

	-- a write the game refused: that text empty; with none ever taken, after a few the timer is given up (said once)
	function T.Failed(unit, err)
		T.Stop(unit)
		T.fails = T.fails + 1
		if not T.worked and T.fails >= T.GIVE_UP and not T.refused then
			T.refused = true
			MelloUI:Notice("Nameplates: the cast timer cannot read a cast's time on this client: %s", tostring(err))
		end
	end

	-- the clock: every text written again, a text no longer seen let go; asleep with nothing casting
	function T.Tick(_, elapsed)
		T.since = T.since + (Num(elapsed) or 0)
		if T.since < T.STEP then
			return
		end
		T.since = 0
		local any = false
		for unit, e in pairs(T.active) do
			local seen = e.text:IsVisible()
			if not Secret(seen) and seen == false then
				T.Stop(unit)
			else
				local ok, err = pcall(T.Write, e)
				if ok then
					T.worked, any = true, true
				else
					T.Failed(unit, err)
				end
			end
		end
		if not any then
			T.clock:Hide()
		end
	end

	-- the game's cast bar of a nameplate unit, and its unit frame (nil: no plate of that unit, a forbidden one)
	function T.Bar(unit)
		if type(unit) ~= "string" or Secret(unit) or not unit:find("^nameplate") then
			return nil
		end
		local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
		if not ok or type(plate) ~= "table" or (plate.IsForbidden and plate:IsForbidden()) then
			return nil
		end
		local uf = plate.UnitFrame
		local container = type(uf) == "table" and uf.CastBarsContainer or nil
		local cb = type(container) == "table" and container.castBar or nil
		if type(cb) ~= "table" then
			return nil
		end
		return cb, uf
	end

	-- the game's own layout keeps the spell's name inside the bar: its classic bar, or its "name inside" option
	function T.GameInside()
		local opts = rawget(_G, "NamePlateSetupOptions")
		local classic = type(opts) == "table" and opts.useClassicCastBar
		local inside = type(opts) == "table" and opts.spellNameInsideCastBar
		return (not Secret(classic) and classic == true) or (not Secret(inside) and inside == true)
	end

	-- the text where the spell's name is: inside the bar at its right end (MelloUI's layout, M.LayCast, and the
	-- game's with the name inside), else under the bar's right end, on the name's row -- the game's thin bar runs on
	-- under the level badge, which would stand over a text inside it. ONE path for the live plates and the preview's
	-- sample
	function T.Place(text, bar, inside)
		text:ClearAllPoints()
		if inside then
			text:SetPoint("RIGHT", bar, "RIGHT", -T.INSET, 0)
		else
			-- (the name's row: the game's icon stands under the bar, its name beside it at the icon's middle)
			text:SetPoint("RIGHT", bar, "BOTTOMRIGHT", -T.INSET, -SetupOption("castIconHeight", 10) / 2)
		end
	end

	-- a cast bar's text: made the first time a cast is timed on it, on a frame of ours over the bar; placed as each
	-- cast starts (the kind's layout may have changed)
	function T.Entry(cb, kind)
		local e = T.of[cb]
		if not e then
			local holder = CreateFrame("Frame", nil, cb)
			holder:SetAllPoints(cb)
			-- (2.1.108: by the widget set's text maker, as every text of MelloUI's -- the plate code makes no font
			-- string of its own, the suite's onelook/nameband N2s; its face the game's own for a cast bar's text)
			local text = MelloUI.Widgets.Text(holder, T.FONT)
			text:SetJustifyH("RIGHT")
			text:SetJustifyV("MIDDLE")
			e = { text = text }
			T.of[cb] = e
		end
		T.Place(e.text, cb, M.OwnCast(nil, kind) or T.GameInside())
		return e
	end

	-- a unit's cast timed from now: its plate's kind wants it and the game names a cast or a channel of it
	function T.Start(unit)
		if T.refused then
			return
		end
		local cb, uf = T.Bar(unit)
		local kind = cb and M.KindOf(uf)
		if not cb or M.Opt("castTimer", kind) ~= true then
			T.Stop(unit)
			return
		end
		local ok, dur = pcall(rawget(_G, "UnitCastingDuration"), unit)
		if not ok or (not Secret(dur) and dur == nil) then
			ok, dur = pcall(rawget(_G, "UnitChannelDuration"), unit)
		end
		if not ok or (not Secret(dur) and dur == nil) then
			T.Stop(unit)
			return
		end
		local e = T.Entry(cb, kind)
		e.dur = dur
		T.active[unit] = e
		local okW, err = pcall(T.Write, e)
		if not okW then
			T.Failed(unit, err)
			return
		end
		T.worked = true
		if not T.clock then
			T.clock = CreateFrame("Frame")
			Perf.SetScript(T.clock, "OnUpdate", T.Tick)
		end
		T.since = 0
		T.clock:Show()
	end

	-- the cast events heard while a switch is on (`on` false: the module going off); the plates casting now timed,
	-- or every text let go
	function T.Listen(on)
		local frame = Plate.frame
		local want = on ~= false and T.On()
		if frame and want ~= T.listening then
			T.listening = want
			for _, event in ipairs(T.EVENTS) do
				if want then
					pcall(frame.RegisterEvent, frame, event)
				else
					frame:UnregisterEvent(event)
				end
			end
		end
		if not want then
			for unit in pairs(T.active) do
				T.Stop(unit)
			end
			return
		end
		-- (a switch turned: the ones timed now asked again, each by its kind's switch; the plates shown too)
		for unit in pairs(T.active) do
			T.Start(unit)
		end
		local ok, list = pcall(C_NamePlate.GetNamePlates)
		for _, plate in ipairs(ok and type(list) == "table" and list or T.NONE) do
			local unit = type(plate) == "table" and plate.namePlateUnitToken
			if type(unit) == "string" and not Secret(unit) and not T.active[unit] then
				T.Start(unit)
			end
		end
	end
end

function M.LayGameParts(uf)
	local hb = uf and uf.HealthBarsContainer
	if not hb then
		return
	end
	M.LayBars(uf, hb)
	M.LayHealthText(uf)
	M.LayNameSize(uf)   -- (2.1.72)
	M.For(uf)   -- (2.1.83: this plate's kind, for the places under here)
	local auras = uf.AurasFrame
	for key, def in pairs(M.GAME_PARTS) do
		local region = def[3] and (auras and auras[def[1]]) or uf[def[1]]
		local place = M.PartPlace(key)
		if region and place then
			local s = (def[2] and Num(place.size)) and place.size / def[2] or 1
			if def[2] then
				region:SetScale(s)
			end
			M.LayPart(region, hb, place, s)
			region:SetAlpha(place.show == false and 0 or 1)
			M.laidGame[region] = true
		elseif region and M.Moved(key) then
			if def[2] then
				region:SetScale(1)
			end
			region:SetAlpha(1)
			BarHome(key, region, hb)
			M.laidGame[region] = true
		elseif region and M.laidGame[region] then
			M.laidGame[region] = nil
			if def[2] then
				region:SetScale(1)
			end
			region:SetAlpha(1)
			GameHome(key, region, uf, hb)
		end
	end
	M.LayFull(uf)   -- (2.1.83: Hide At Full Health, after the parts' own alpha)
end

--------------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------------

local hookedAuras = setmetatable({}, { __mode = "k" })
local hookedUnitFrames = setmetatable({}, { __mode = "k" })

local function GetUnitFrame(aurasFrame)
	return aurasFrame and aurasFrame:GetParent()
end

-- Vertical offset from the top of the health bar container to the bottom of
-- the crowd-control icon: name row + debuff row (if any) + gap.
local function IsPlainNumber(v)
	return type(v) == "number" and not (issecretvalue and issecretvalue(v))
end

local function ComputeOffset(unitFrame)
	local offset = 0
	local name = unitFrame.name
	if name and name:IsShown() then
		-- The name's measured height can be a secret value (it derives from
		-- the unit's name text); fall back to the font size, then a constant.
		local height = name:GetHeight()
		if not IsPlainNumber(height) then
			local _, size = name:GetFont()
			height = IsPlainNumber(size) and size or 12
		end
		offset = offset + height + 2
	end
	local auras = unitFrame.AurasFrame
	local debuffs = auras and auras.DebuffListFrame
	if debuffs and debuffs:IsShown() then
		local hasChildren = false
		for _, child in ipairs({ debuffs:GetChildren() }) do
			if child:IsShown() then
				hasChildren = true
				break
			end
		end
		if hasChildren then
			local scale = auras.auraItemScale
			if not IsPlainNumber(scale) then
				scale = 1
			end
			offset = offset + BASE_ITEM_SIZE * scale + 2
		end
	end
	-- (the name lifted over the combo points: the icon rises with it)
	return offset + (M.db.ccGap or 0) + M:NameLift(unitFrame)
end

local function AnchorCC(unitFrame)
	local auras = unitFrame and unitFrame.AurasFrame
	if not auras or not unitFrame.HealthBarsContainer then
		return
	end
	local offset = ComputeOffset(unitFrame)
	-- (2.1.24) the place the Nameplate Designer gave it, else above the name and the debuff row
	local place = M.PartPlace("cc", M.For(unitFrame))   -- (2.1.83: the enemies' place on enemies' plates alone)
	local cc = auras.CrowdControlListFrame
	if cc then
		-- the list is scaled (ResizeCCList): an offset on it is in its own,
		-- scaled units, so it is given unscaled to land where it is meant to
		local s = cc:GetScale()
		if not IsPlainNumber(s) or s <= 0 then
			s = 1
		end
		if place then
			M.LayPart(cc, unitFrame.HealthBarsContainer, place, s)
		else
			cc:ClearAllPoints()
			cc:SetPoint("BOTTOM", unitFrame.HealthBarsContainer, "TOP", 0, offset / s)
		end
		cc:SetAlpha((place and place.show == false) and 0 or 1)
	end
	local loc = auras.LossOfControlFrame
	if loc then
		if place then
			M.LayPart(loc, unitFrame.HealthBarsContainer, place)
		else
			loc:ClearAllPoints()
			loc:SetPoint("BOTTOM", unitFrame.HealthBarsContainer, "TOP", 0, offset)
		end
	end
end

-- The crowd-control icons at the chosen size: the whole LIST is scaled, not
-- its icons. Sized icon by icon, the list's height had to be written into the
-- game's own `fixedHeight` field and its Layout() called from here, so the
-- game's nameplate layout then ran on a value MelloUI wrote -- the one field of
-- ours the game reads (found 2026-09-23, after the study of how the careful
-- addons stay out of taint). Scaling the list is a widget call: every field of
-- the game's stays its own, and the game lays the list out itself.
local function ResizeCCList(auras)
	local cc = auras.CrowdControlListFrame
	if not cc then
		return
	end
	-- the game draws the icons at its own item scale inside the list
	local itemScale = auras.auraItemScale
	if not IsPlainNumber(itemScale) or itemScale <= 0 then
		itemScale = 1
	end
	cc:SetScale((M.db.ccSize or 45) / BASE_ITEM_SIZE / itemScale)
end

local function ResizeLossOfControl(auras)
	local loc = auras.LossOfControlFrame
	if loc then
		loc:SetScale((M.db.ccSize or 45) / BASE_LOC_SIZE)
	end
end

local function StyleAuras(auras)
	if not auras then
		return
	end
	ResizeCCList(auras)
	ResizeLossOfControl(auras)
	AnchorCC(GetUnitFrame(auras))
end

local function HookAuras(auras)
	if not auras or hookedAuras[auras] then
		return
	end
	hookedAuras[auras] = true
	if type(auras.RefreshList) == "function" then
		hooksecurefunc(auras, "RefreshList", function(self, listFrame)
			if not Active() then
				return
			end
			if listFrame == self.CrowdControlListFrame then
				ResizeCCList(self)
			end
			-- Debuff row height changed, so the icon above it may need to move.
			AnchorCC(GetUnitFrame(self))
		end)
	end
	if type(auras.RefreshLossOfControl) == "function" then
		hooksecurefunc(auras, "RefreshLossOfControl", function(self)
			if Active() then
				ResizeLossOfControl(self)
				AnchorCC(GetUnitFrame(self))
			end
		end)
	end
end

local function HookUnitFrame(unitFrame)
	if not unitFrame or hookedUnitFrames[unitFrame] then
		return
	end
	hookedUnitFrames[unitFrame] = true
	-- (UpdateAnchors runs on an add, an option or style change, a name-only
	-- flip and the debuff-padding CVar -- Blizzard_NamePlateUnitFrame.lua:246,
	-- :585, :137 -- never per frame)
	if type(unitFrame.UpdateAnchors) == "function" then
		hooksecurefunc(unitFrame, "UpdateAnchors", function(self)
			M.Relay(self)
		end)
	end
	-- (the plate names: the realm display -- a unit set, a friend or player
	-- change, the realm-name CVar, :140 :164 :275 :315 :630-644, never per
	-- update -- and the unit cleared on a removal, ClearUnit: never per update)
	if type(unitFrame.UpdateNameRealmDisplay) == "function" then
		hooksecurefunc(unitFrame, "UpdateNameRealmDisplay", Plate.OnRealm)
	end
	if type(unitFrame.OnUnitCleared) == "function" then
		hooksecurefunc(unitFrame, "OnUnitCleared", Plate.Cleared)
	end
	-- (2.1.101; Wolvegrimm on Discord: "Trying to hide my pet's name, but it appears after some fights ... Even when NPC
	-- names is set to off. It seems to always show back up after I revive it") the plate's friend and player answers
	-- settled after its layout: the game sets a new unit's IsPlayer, lays the plate out (read then, the friend answer
	-- not set yet: an enemy's place, its name shown), and only then its IsFriend -- again at a faction change
	-- (UNIT_FACTION) -- with no layout after either (Blizzard_NamePlateUnitFrame.lua OnUnitSet, UpdateIsFriend)
	if type(unitFrame.UpdateIsFriend) == "function" then
		hooksecurefunc(unitFrame, "UpdateIsFriend", M.KindCheck)
	end
	if type(unitFrame.UpdateIsPlayer) == "function" then
		hooksecurefunc(unitFrame, "UpdateIsPlayer", M.KindCheck)
	end
end

-- a plate's own parts laid again after the game laid it out (its UpdateAnchors), or after a change of the Nameplate
-- Designer's (`again`: also a place taken back, the name and the game's parts put on the game's anchors). (2.1.29; the
-- user: "every nameplate that was visible during the changes didnt change in real time, only after hidding them") one
-- pass for both, so a change lays a shown plate as its next show would
function M.Relay(uf, again)
	-- (the game laid the name again: lifted again over the combo points, then the plate names' parts on it -- after
	-- the lift, so a cover's justify is read back after the name's last layout)
	Combo.Relaid(uf)
	local kind = M.For(uf)   -- (2.1.83: this plate's kind)
	if again or M.PartPlace("name", kind) then
		M:PlaceName(uf)   -- (2.1.24: the place the Nameplate Designer gave it, before the names' parts)
	end
	Plate.Relaid(uf)
	if Active() or M.PartPlace("cc", kind) then
		AnchorCC(uf)
	end
	if again or M.HasLayout() then
		M.LayGameParts(uf)   -- (2.1.24, stage 2: the game's own parts at their places, the plate's size)
	end
end

-- (2.1.29) every shown plate through the pass its layout runs (M.Relay), one at a time: a plate that fails is told
-- and the others are laid all the same. `again`: a Designer change (a place taken back too; the name's pass after).
-- (2.1.30; the user, after a /reload: "the nameplates reset back to normal, instead of staying modified how i edited
-- them") else the module come on: the login's start-up pass switches it on a few frames after the world, so the
-- plates shown by then had their NAME_PLATE_UNIT_ADDED before it and kept the game's layout until shown again
function M.LayShown(again)
	local ok, list = pcall(C_NamePlate.GetNamePlates)
	for _, plate in ipairs(ok and type(list) == "table" and list or {}) do
		local uf = type(plate) == "table" and plate.UnitFrame
		if uf and not (plate.IsForbidden and plate:IsForbidden()) then
			HookUnitFrame(uf)
			local laid, err = pcall(M.Relay, uf, again)
			if laid and again then
				laid, err = pcall(Plate.Seen, uf)
			end
			local tell = not laid and geterrorhandler and geterrorhandler()
			if tell then
				tell(err)
			end
		end
	end
end

local function StyleUnitFrame(unitFrame)
	if not unitFrame or (unitFrame.IsForbidden and unitFrame:IsForbidden()) then
		return
	end
	HookUnitFrame(unitFrame)
	HookAuras(unitFrame.AurasFrame)
	StyleAuras(unitFrame.AurasFrame)
end

local function StylePlate(plate)
	if plate and not (plate.IsForbidden and plate:IsForbidden()) then
		StyleUnitFrame(plate.UnitFrame)
	end
end

local function ApplyAll()
	if C_NamePlate and C_NamePlate.GetNamePlates then
		for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
			StylePlate(plate)
		end
	end
end

-- The game's own gap between the health bars and its crowd-control lists:
-- 5 px, plus the level frame's width and gap while that frame shows on the
-- bars' right (the game's UpdateAnchors, Blizzard_NamePlateUnitFrame.lua).
-- Every read can be secret on a plate: then the plain 5 px.
local function GameCCGap(unitFrame)
	local level = unitFrame.PlayerLevelDiffFrame
	if not level then
		return 5
	end
	local okS, shown = pcall(level.IsShown, level)
	if not okS or Secret(shown) or not shown then
		return 5
	end
	local okP, _, _, relativePoint, x = pcall(level.GetPoint, level, 1)
	local okW, width = pcall(level.GetWidth, level)
	if not (okP and okW) or Secret(relativePoint) or relativePoint ~= "RIGHT"
		or not IsPlainNumber(x) or not IsPlainNumber(width) then
		return 5
	end
	return 5 + width + math.abs(x)
end

-- Put back what MelloUI changed: the lists' scales and the game's own anchor
-- for them. Never by running the game's UpdateAnchors from here: a layout
-- function of the game's, run by an addon, taints the plate (hard rule 1).
-- The game lays the plate again itself whenever it next needs to (a new
-- unit on it, an option), and the hook above then stays out (not Active).
local function RestoreAll()
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then
		return
	end
	for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
		local unitFrame = plate and not (plate.IsForbidden and plate:IsForbidden()) and plate.UnitFrame
		local auras = unitFrame and unitFrame.AurasFrame
		local bars = unitFrame and unitFrame.HealthBarsContainer
		if auras then
			local scale = IsPlainNumber(auras.auraItemScale) and auras.auraItemScale or 1
			local gap = bars and GameCCGap(unitFrame)
			local cc = auras.CrowdControlListFrame
			if cc then
				cc:SetScale(1)
				if bars then
					cc:ClearAllPoints()
					cc:SetPoint("LEFT", bars, "RIGHT", gap, 0)
				end
			end
			local loc = auras.LossOfControlFrame
			if loc then
				loc:SetScale(scale)
				if bars then
					loc:ClearAllPoints()
					loc:SetPoint("LEFT", bars, "RIGHT", gap, 0)
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The plate names (one-look D6): the soft band behind each name above its
-- bar, as long as the name (the user's 2026-09-25 plate band; 2026-10-15: bar
-- plates only, none on friendly players' name-only plates, part of Nameplate
-- Tweaks), and Show Names As as a cover, never a write on the game's name.
-- The game sets a plate's name on every health update (CompactUnitFrame.lua
-- :737, :827-891: UpdateName -- SetText :858, its SetVertexColor, Show :890 /
-- Hide :842); UNIT_NAME_UPDATE only marks the health dirty (:125-127). Each
-- add runs the name's SetFontObject (Blizzard_NamePlateUnitFrame.lua:225) and
-- UpdateAnchors (:246), then SetUpFrame's UpdateAll (Blizzard_NamePlateBase.lua
-- :29-35, :62-70; Blizzard_NamePlateUnitFrame.lua:213-247); a name-only plate
-- is laid at :561-587; the hit test hangs on the name's TOPLEFT (:589-612); the
-- health text follows the name's IsShown (Blizzard_NamePlateHealthBar.lua
-- :46-73). So the game's name is never shown, hidden or written here: only
-- its glyphs are hidden (Plate.HIDE) while a cover of ours shows the form.
--   The band: MelloUI.Shade's soft band (the 09-25 look), anchored once on an
--   unseen measure of the name (Shade:Measure: the engine sizes it to the
--   text, nothing is read), fed on events only -- our NAME_PLATE_UNIT_ADDED,
--   UNIT_NAME_UPDATE then the game's next Show, the plate's
--   UpdateNameRealmDisplay. No SetText hook.
--   The watch: Show, Hide and SetShown on the name, the only Lua run per game
--   update (a table read or two when nothing changed).
--   The cover: Shade:Cover on the name's rect in its look; the game's glyphs
--   hidden on an add, after its UpdateAnchors and after a Font Style change,
--   never per update; undone when the plate's unit is cleared
--   (OnUnitCleared, a removal), so a pooled frame never carries a hidden name
--   to its next unit, nor to the Settings' preview plate (which takes a frame
--   from the same pool without our add).
--   The crowd: one budget, MAKE_PER_FRAME plates a frame, and one hold queue
--   (the next-frame queue), shared with the Nameplate Kit's Whole plate partners.
-- Nothing is made at login or per event; every part is Core/Shade.lua's; no
-- size or position is read here.
--------------------------------------------------------------------------------

Plate.MAKE_PER_FRAME = 6
-- the band's middle 4 past the text's ends and 5 above and below
Plate.PAD_X, Plate.PAD_Y = 4, 5
-- The measure stands on the name's BOTTOM, whose bottom edge every layout sets
-- (Above's BOTTOMLEFT :770, Classic's BOTTOM :767, name-only :748-749, the
-- kit's CentreName): with the name's own font height its box is the name's
-- line. Its middle is the glyphs' middle while the name is centred (justify
-- CENTER: Camelot's Overrides L3 for Above, the name-only and Classic layouts
-- and every placer), the assumption here (the base game's Above default is
-- LEFT). 'CENTER' is the one-constant fallback.
Plate.POINT = "BOTTOM"
Plate.KEY = "Nameplates plate parts"
-- the band's look (Shade:Band's options, read once a band; alpha set to the
-- soft text look's at each making: a readability band, as the notice's)
Plate.LOOK = { colour = "innerPanel", feather = 20, layer = "BACKGROUND", sublevel = -8, pixel = true }
Plate.MEASURE = { pixel = true, smooth = true }
Plate.COVER = { pixel = true }
-- How the game's glyphs are hidden under a cover: "alpha" -- the user's probe
-- B, 2026-10-15: SetAlpha(0) on a plate's name holds while the mob is hit, the
-- game's per-update SetText / SetVertexColor / Show never set it back;
-- "gradient" (SetAlphaGradient); false: no cover (Show Names As then stays
-- off the plates)
Plate.HIDE = "alpha"
Plate.GRADIENT_START, Plate.GRADIENT_LENGTH = 0, 1
-- by unit frame (weak keys: nothing written on the game's frames)
Plate.bandOf = setmetatable({}, { __mode = "k" })      -- its band
Plate.measureOf = setmetatable({}, { __mode = "k" })   -- its name's measure
Plate.measured = setmetatable({}, { __mode = "k" })    -- true: the measure holds the name's text
Plate.textOf = setmetatable({}, { __mode = "k" })      -- the last plain text fed
Plate.formOf = setmetatable({}, { __mode = "k" })      -- the cover's form (plain or secret)
Plate.at = setmetatable({}, { __mode = "k" })          -- true: met (in Plate.plates)
Plate.live = setmetatable({}, { __mode = "k" })        -- true: holds a unit, seen while on
Plate.slotAt = setmetatable({}, { __mode = "k" })      -- the frame's time its making slot was taken
Plate.jobs = setmetatable({}, { __mode = "k" })        -- its held jobs (one small array, made once)
Plate.queued = setmetatable({}, { __mode = "k" })      -- true: in the hold queue
-- by name region
Plate.watched = setmetatable({}, { __mode = "k" })     -- true: its 3 watch hooks are on
Plate.ownerOf = setmetatable({}, { __mode = "k" })     -- its unit frame
Plate.shown = setmetatable({}, { __mode = "k" })       -- shown by the game as last seen
Plate.stale = setmetatable({}, { __mode = "k" })       -- true: fed again at the game's next Show
Plate.coverOf = setmetatable({}, { __mode = "k" })     -- its cover (made once)
Plate.coverOn = setmetatable({}, { __mode = "k" })     -- its cover while it covers the name
Plate.coverShown = setmetatable({}, { __mode = "k" })  -- true: its cover shown (ours, never read back)
Plate.hidden = setmetatable({}, { __mode = "k" })      -- true: its glyphs hidden by us
Plate.tinted = setmetatable({}, { __mode = "k" })      -- true: its SetVertexColor hook is on
Plate.classOn = setmetatable({}, { __mode = "k" })     -- true: its cover wears its class colour (the game's not copied)
-- by cover
Plate.looked = setmetatable({}, { __mode = "k" })      -- true: it wears retail's Forever look (Plate.Look)
Plate.plates = {}      -- every plate frame met, once
Plate.followers = {}   -- FollowName's functions
Plate.queue, Plate.queueN, Plate.queueFrom = {}, 0, 1
Plate.madeCount = 0
Plate.listening = false

-- the names' part runs while the module does
function Plate.On()
	return (M.isEnabled and M.db ~= nil) and true or false
end

-- the band behind the names: Text Shade's (Tweaks' textShade, Look > General
-- > Text: the one switch of the shade behind MelloUI's text -- the user,
-- 2026-10-16; Notice.lua's reader, on unless switched off)
function Plate.Shade()
	local look = MelloUI.CentreLook
	return not look or look.Setting("textShade") and true or false
end

-- the names stand above the bars (not inside them)
function Plate.Above()
	local styles = NamePlateConstants and NamePlateConstants.NAME_ANCHOR_STYLES
	if type(styles) ~= "table" or styles.InsideHealthBar == nil then
		return false
	end
	return SetupOption("unitNameAnchorStyle", styles.InsideHealthBar) ~= styles.InsideHealthBar
end

-- a name-only plate (an answer read secret or refused counts as one: no band)
function Plate.NameOnly(uf)
	local fn = uf.IsShowOnlyName
	if type(fn) ~= "function" then
		return false
	end
	local ok, only = pcall(fn, uf)
	if not ok or Secret(only) then
		return true
	end
	return only == true
end

-- the band is wanted on this plate: the module on, Text Shade on, the name
-- above a bar
function Plate.Want(uf)
	return Plate.On() and Plate.Shade() and Plate.Above() and not Plate.NameOnly(uf)
end

-- a form other than the full name is chosen (Show Names As)
function Plate.FormWanted()
	if not Plate.On() then
		return false
	end
	local f = M.db.nameFormat
	return f ~= nil and f ~= "both"
end

-- the frame that draws the name: the band lies under it, the cover beside it
function Plate.Host(uf)
	local name = uf.name
	local ok, host = pcall(name.GetParent, name)
	if ok and type(host) == "table" and host.CreateTexture then
		return host
	end
	return uf
end

-- The watch: the name's show and hide (once per name, kept as the plates
-- recycle). Made by Make, Cover and M:WatchName only.
function Plate.Watch(uf)
	local name = uf and uf.name
	if not name or Plate.watched[name] then
		return
	end
	Plate.watched[name] = true
	Plate.ownerOf[name] = uf
	-- (asked for secret first: a secret or refused answer counts as shown)
	local ok, v = pcall(name.IsShown, name)
	Plate.shown[name] = (not ok or Secret(v) or v) and true or false
	hooksecurefunc(name, "Show", Plate.OnShow)
	hooksecurefunc(name, "Hide", Plate.OnHide)
	hooksecurefunc(name, "SetShown", Plate.OnSetShown)
end

-- every function FollowName gave, with the plate (no garbage)
function Plate.Follow(uf)
	local list = Plate.followers
	for i = 1, #list do
		list[i](uf)
	end
end

-- the name shown or hidden by the game: the band, the cover and the
-- followers on a change only (every health update Shows the name again)
function Plate.Shown(name, v)
	if Plate.shown[name] == v then
		return
	end
	Plate.shown[name] = v
	local uf = Plate.ownerOf[name]
	if not uf then
		return
	end
	if Plate.On() then
		Plate.Sync(uf)
		Plate.CoverShow(uf)
	end
	-- (the kit's marks follow the name with the module off too)
	Plate.Follow(uf)
end

Plate.OnShow = Perf.Shared("Show on a nameplate's name (the names' watch)", function(name)
	if Plate.stale[name] then
		Plate.stale[name] = nil
		Plate.Renamed(Plate.ownerOf[name])
	end
	Plate.Shown(name, true)
end)
Plate.OnHide = Perf.Shared("Hide on a nameplate's name (the names' watch)", function(name)
	Plate.Shown(name, false)
end)
Plate.OnSetShown = Perf.Shared("SetShown on a nameplate's name (the names' watch)", function(name, v)
	-- (asked for secret first: a secret answer counts as shown)
	Plate.Shown(name, Secret(v) or (v and true or false))
end)

-- The name's text to its measure (the form while the cover shows it): a
-- secret handed on, never compared; a plain one only when it changed
function Plate.Feed(uf)
	local m = Plate.measureOf[uf]
	if not m then
		return
	end
	local name = uf.name
	local text
	if Plate.coverOn[name] then
		text = Plate.formOf[uf]
	else
		local ok, t = pcall(name.GetText, name)
		if not ok then
			Plate.measured[uf] = false
			Plate.Sync(uf)
			return
		end
		text = t
	end
	if not Secret(text) then
		if text == nil or text == "" then
			Plate.measured[uf], Plate.textOf[uf] = false, nil
			Plate.Sync(uf)
			return
		end
		if Plate.measured[uf] and Plate.textOf[uf] == text then
			Plate.Sync(uf)
			return
		end
	end
	local taken = MelloUI.Shade:MeasureText(m, text)
	Plate.measured[uf] = taken
	Plate.textOf[uf] = (taken and not Secret(text)) and text or nil
	Plate.Sync(uf)
end

-- a name changed (UNIT_NAME_UPDATE, then the game's Show): its form and text
function Plate.Renamed(uf)
	if uf and Plate.On() and Plate.live[uf] then
		Plate.Cover(uf)
		Plate.Feed(uf)
	end
end

-- The crowd's budget (review, 2026-09-25: a reload among many plates made
-- every plate's parts in one frame): MAKE_PER_FRAME plates a frame (GetTime:
-- the frame's time) get their parts made; one plate takes one slot however
-- many of its parts are made in that frame. The rest wait in one queue, swept
-- on the next frames (Plate.Later). Showing, hiding and feeding what is
-- there already are never held back.
function Plate.MayMake(uf)
	local now = GetTime()
	if Plate.slotAt[uf] == now then
		return true
	end
	if Plate.madeAt ~= now then
		Plate.madeAt, Plate.madeCount = now, 0
	end
	if Plate.madeCount >= Plate.MAKE_PER_FRAME then
		return false
	end
	Plate.madeCount = Plate.madeCount + 1
	Plate.slotAt[uf] = now
	return true
end

-- fn(uf) run once in a later frame's sweep (the plate queued once, the job
-- once; no table made per hold)
function Plate.Hold(uf, fn)
	local list = Plate.jobs[uf]
	if not list then
		list = {}
		Plate.jobs[uf] = list
	end
	local have = false
	for i = 1, #list do
		if list[i] == fn then
			have = true
			break
		end
	end
	if not have then
		list[#list + 1] = fn
	end
	if not Plate.queued[uf] then
		Plate.queued[uf] = true
		Plate.queueN = Plate.queueN + 1
		Plate.queue[Plate.queueN] = uf
	end
	Plate.Later()
end

-- the sweep on the next frame: the core's next-frame queue (Core/Schedule.lua
-- since one look D1; the kit's old name where that is not loaded)
function Plate.Later()
	local queue = MelloUI.Schedule or MelloUI.Kit
	queue:NextFrame(Plate.KEY, Plate.Sweep)
end

-- the held plates in order, up to the ones queued when it started, until
-- this frame's slots are spent (then on from there the next frame); a plate's
-- jobs run once each in order (one held again is queued anew); drained, the
-- queue starts again at its first place
function Plate.Sweep(key)
	if key ~= Plate.KEY then
		return
	end
	local last, i = Plate.queueN, Plate.queueFrom
	while i <= last do
		local uf = Plate.queue[i]
		if uf then
			if not Plate.MayMake(uf) then
				Plate.queueFrom = i
				Plate.Later()
				return
			end
			Plate.queue[i], Plate.queued[uf] = nil, nil
			local list = Plate.jobs[uf]
			for _ = 1, list and #list or 0 do
				local fn = table.remove(list, 1)
				fn(uf)
			end
		end
		i = i + 1
	end
	Plate.queueFrom = i
	if Plate.queueFrom > Plate.queueN then
		Plate.queueN, Plate.queueFrom = 0, 1
	end
end

-- a held plate seen again, while it still holds its unit
function Plate.Retry(uf)
	if Plate.live[uf] then
		Plate.Seen(uf)
	end
end

-- The band and the name's measure, made once per plate frame (with a slot)
-- and kept as the plates recycle; the band anchored once on the measure
function Plate.Make(uf)
	Plate.Watch(uf)
	local Shade = MelloUI.Shade
	local host = Plate.Host(uf)
	local m = Plate.measureOf[uf] or Shade:Measure(host, uf.name, Plate.POINT, Plate.MEASURE)
	Plate.measureOf[uf] = m
	Plate.LOOK.alpha = Shade.TEXT.alpha
	local band = Shade:Band(host, Plate.LOOK)
	if not band then
		return
	end
	Plate.bandOf[uf] = band
	band:SetShown(false)
	if m then
		band:Anchor(m, Plate.PAD_X, Plate.PAD_Y)
	end
	Plate.measured[uf] = false
end

-- the band shown while the plate holds a unit, the band is wanted, the
-- measure holds the name's text and the game shows the name (on a change only)
function Plate.Sync(uf)
	local band = Plate.bandOf[uf]
	if not band then
		return
	end
	local want = (Plate.live[uf] and Plate.measured[uf] == true and Plate.shown[uf.name] == true
		and not M.nameHidden[uf.name] and Plate.Want(uf)) and true or false
	if band:IsShown() ~= want then
		band:SetShown(want)
	end
end

-- (2.1.87, GitHub issue 67: "Names on nameplates overlap") A plate name's glyphs have two reasons to be unseen and one
-- alpha: a cover of ours draws the name's form in their place (Plate.hidden), and the Nameplate Designer hid the name
-- (M.nameHidden, its place's show). Both are settled here, through the two writers Plate.Hide and Plate.Reveal (no
-- other line sets anything on the game's name): unseen while either holds. A name the Designer hid shows no cover and
-- no band.
-- Before, M:PlaceName wrote 1 whenever it laid a placed name again -- a target change, through the combo points'
-- lift -- and the full name stood under the cover's first name until the plate's next layout; a name the Designer
-- hid still showed its cover. Never per update: a layout, a target change, a setting.
function Plate.NameAlpha(uf)
	local name = uf and uf.name
	if not name then
		return
	end
	if Plate.hidden[name] then
		Plate.Hide(name)     -- (covered: hidden again, the cover's way)
	else
		Plate.Reveal(name)   -- (seen as far as the Designer shows it)
	end
	Plate.CoverShow(uf)
	Plate.Sync(uf)
end

-- The form on this plate (Show Names As), or nil while the game's full name
-- stands: a secret returned as it is; the full name (no surname) gives nil.
-- (Each asked for secret first: the form and the full name come from two
-- calls, NameUtil's, and their secrecy can differ.)
function Plate.Form(uf)
	-- (retail's Forever look, M.ForeverArt.NameOn: every name above a bar covered, centred and outlined)
	local forever = M.ForeverArt.NameOn()
	local wanted = Plate.FormWanted()
	-- (2.1.88) Class Coloured Player Names: a player's whole name covered too, to wear its class colour
	local classed = false
	if not forever then
		local r = Plate.ClassColour(uf)
		classed = Secret(r) or r ~= nil
	end
	if not (wanted or forever or classed) then
		return nil
	end
	local unit = uf.unit
	if Secret(unit) or type(unit) ~= "string" then
		return nil
	end
	local text = MelloUI:UnitNameAs(unit, wanted and M.db.nameFormat or "both")
	if not Secret(text) and text == nil then
		return nil
	end
	if forever or classed then
		return text
	end
	local full = MelloUI:UnitNameAs(unit, "both")
	if Secret(text) or Secret(full) or text ~= full then
		return text
	end
	return nil
end

-- (2.1.88; the user, 2026-11-25: "Where is the option in the configurator to have the names on nameplates in class
-- colour?", "Yes add it") Class Coloured Player Names: the colour a player's name wears on its plate -- the enemies'
-- switch, the friendly players' own (M.Opt("classNames", kind)) -- or nil: the switch off, not a player, a class the
-- game does not tell. The game sets its name's colour again with every health update, so nothing is written on it:
-- the name's cover is drawn in this colour and stops copying the game's (Plate.classOn, Plate.OnColour). The colours
-- are MelloUI.Colours' (the player's own picks on Look > Colours first, else the game's); a secret class handed on.
function Plate.ClassWanted()
	local db = Plate.On() and M.db
	return db and (db.classNames == true or db.allyClassNames == true) or false
end

function Plate.ClassColour(uf)
	if not Plate.ClassWanted() or M.Opt("classNames", M.KindOf(uf)) ~= true then
		return nil
	end
	local unit = uf.unit
	if Secret(unit) or type(unit) ~= "string" then
		return nil
	end
	local okP, player = pcall(UnitIsPlayer, unit)
	if not okP or Secret(player) or not player then
		return nil
	end
	local okC, _, class = pcall(UnitClass, unit)
	if not okC then
		return nil
	end
	return MelloUI.Colours.Class(class)
end

-- the game's glyphs hidden under the cover (true when it took) and back
function Plate.Hide(name)
	local how = Plate.HIDE
	if how == "alpha" then
		return (pcall(name.SetAlpha, name, 0))
	elseif how == "gradient" then
		return (pcall(name.SetAlphaGradient, name, Plate.GRADIENT_START, Plate.GRADIENT_LENGTH))
	end
	return false
end

function Plate.Reveal(name)
	if Plate.HIDE == "gradient" then
		if type(name.ClearAlphaGradient) == "function" then
			pcall(name.ClearAlphaGradient, name)
		else
			pcall(name.SetAlphaGradient, name, 1024, 1)
		end
	end
	-- (2.1.87: back as far as the Nameplate Designer shows the name -- one it hid stays unseen: Plate.NameAlpha's rule.
	-- The Designer's own hide is this alpha in every way of hiding)
	pcall(name.SetAlpha, name, M.nameHidden[name] and 0 or 1)
end

-- The cover's own look over its copy of the game's name. Shade copies the game's font, justify and shadow onto a
-- cover (at its making, after the game lays the plate out again -- Relaid's CoverFont -- and at a Font Style
-- change); retail's Forever look (M.ForeverArt.NameOn) then centres and outlines it again, after every copy and
-- whenever a cover goes on. Else a plate the game laid out again while covered (retail: every plate at each
-- UpdateNamePlateOptions -- VARIABLES_LOADED, DISPLAY_SIZE_CHANGED, the plate size and style CVars) kept the game's
-- left, plain name for every unit its pooled frame took on (the user, 2026-10-28: "2 mobs in the same frame having
-- their names in 2 different spots"). The look gone (the Classic style), the game's copy back. `copied`: the game's
-- look was just put on. Our own font string only; Forever's own plates (NameOn false): the copy as it is
function Plate.Look(fs, copied)
	if copied then
		Plate.looked[fs] = nil
	end
	if M.ForeverArt.NameOn() then
		if not Plate.looked[fs] then
			M.ForeverArt.NameLook(fs)
			Plate.looked[fs] = true
		end
	elseif Plate.looked[fs] then
		Plate.looked[fs] = nil
		MelloUI.Shade:CoverFont(fs)
	end
end

-- The cover on a plate's name with its form (`form` given, or asked now);
-- `again`: the glyphs hidden again (an add, a layout). No form, or no way to
-- hide the glyphs: uncovered. The cover is made once per name (with a slot:
-- else held), its colour copied from the name when it first covers it and
-- then at each of the game's SetVertexColor (hooked once per name)
function Plate.Cover(uf, again, form)
	local name = uf.name
	if not Secret(form) and form == nil then
		form = Plate.Form(uf)
	end
	if (not Secret(form) and form == nil) or not Plate.HIDE then
		Plate.Uncover(uf)
		return
	end
	local fs = Plate.coverOf[name]
	if not fs then
		if not Plate.MayMake(uf) then
			Plate.Hold(uf, Plate.Recover)
			return
		end
		fs = MelloUI.Shade:Cover(Plate.Host(uf), name, Plate.COVER)
		if not fs then
			return
		end
		Plate.Look(fs, true)
		Plate.coverOf[name] = fs
		Plate.coverShown[name] = true
		Plate.Watch(uf)
		if not Plate.tinted[name] then
			Plate.tinted[name] = true
			hooksecurefunc(name, "SetVertexColor", Plate.OnColour)
		end
	end
	Plate.formOf[uf] = form
	MelloUI.Shade:CoverText(fs, form)
	-- (the game's colour read BEFORE its glyphs are hidden, its alpha never
	-- taken: on a font string SetAlpha is the vertex colour's alpha, so a
	-- hidden name reads a = 0 -- the user's probe, 2026-10-15: the cover drew
	-- "Spider" at alpha 0. The cover is shown and hidden, never faded)
	local first = not Plate.coverOn[name]
	local okC, r, g, b
	if first then
		okC, r, g, b = pcall(name.GetVertexColor, name)
	end
	if again or not Plate.hidden[name] then
		Plate.hidden[name] = Plate.Hide(name) or nil
	end
	if Plate.hidden[name] then
		if first then
			Plate.coverOn[name] = fs
			Plate.Look(fs)
			-- (the game's colour as it was, handed on untouched: a secret too)
			if okC then
				MelloUI.Shade:CoverColour(fs, r, g, b, 1)
			end
		end
		-- (2.1.88) Class Coloured Player Names: the cover in its class colour while it wears one (the game's no
		-- longer copied: Plate.OnColour), back in the game's when it no longer does (a pooled frame's next unit, the
		-- switch off)
		local cr, cg, cb = Plate.ClassColour(uf)
		if Secret(cr) or cr ~= nil then
			Plate.classOn[name] = true
			MelloUI.Shade:CoverColour(fs, cr, cg, cb, 1)
		elseif Plate.classOn[name] then
			Plate.classOn[name] = nil
			local okG, gr, gg, gb = pcall(name.GetVertexColor, name)
			if okG then
				MelloUI.Shade:CoverColour(fs, gr, gg, gb, 1)
			end
		end
	else
		-- (refused: the game's name stays as it is, uncovered)
		Plate.coverOn[name] = nil
	end
	Plate.CoverShow(uf)
end

-- a held cover made, then the measure on its form
function Plate.Recover(uf)
	if Plate.live[uf] and Plate.On() then
		Plate.Cover(uf, true)
		Plate.Feed(uf)
	end
end

-- the cover away and the game's glyphs back (the band then on the full name)
function Plate.Uncover(uf)
	local name = uf.name
	local was = Plate.coverOn[name]
	Plate.coverOn[name] = nil
	Plate.classOn[name] = nil
	Plate.formOf[uf] = nil
	Plate.CoverShow(uf)
	if Plate.hidden[name] then
		Plate.Reveal(name)
		Plate.hidden[name] = nil
	end
	if was then
		Plate.Feed(uf)
	end
end

-- the cover shown while it covers the name and the game shows the name (on a
-- change only; our own state, never read back)
function Plate.CoverShow(uf)
	local name = uf.name
	local fs = name and Plate.coverOf[name]
	if not fs then
		return
	end
	local want = (Plate.coverOn[name] ~= nil and Plate.shown[name] == true and not M.nameHidden[name]) and true or false
	if Plate.coverShown[name] ~= want then
		Plate.coverShown[name] = want
		fs:SetShown(want)
	end
end

-- the game's colour on a covered name (every health update, on names that
-- ever had a cover): handed to the cover, set there only on a change
Plate.OnColour = Perf.Shared("SetVertexColor on a covered nameplate name", function(name, r, g, b)
	local fs = Plate.coverOn[name]
	-- (2.1.88: a cover in its class colour keeps it -- one table read more on this path, nothing written)
	if fs and not Plate.classOn[name] then
		-- (the colour only: the cover stays opaque, as in Plate.Cover)
		MelloUI.Shade:CoverColour(fs, r, g, b, 1)
	end
end)

-- after a Font Style copy of a cover (Shade's RefontAll, a frame after the
-- change; never per update): the glyphs hidden again, or uncovered where
-- that is refused
function Plate.Refont(fs, name)
	-- (retail's Forever look: centred and outlined again after the copy of the game's)
	if fs then
		Plate.Look(fs, true)
	end
	if Plate.coverOn[name] and Plate.On() then
		Plate.hidden[name] = Plate.Hide(name) or nil
		local uf = Plate.ownerOf[name]
		if not Plate.hidden[name] then
			-- (refused now after an earlier hide: the glyphs back here, since
			-- Uncover reveals only what it knows is hidden)
			Plate.Reveal(name)
			if uf then
				Plate.Uncover(uf)
			end
		end
	end
end
Plate.COVER.refont = Plate.Refont

-- The plate pass: a plate's parts as the settings want them, made with a
-- slot (else held), the measure fed now or at the name's next Show
function Plate.Seen(uf)
	local name = uf and uf.name
	if not name then
		return
	end
	if uf.IsForbidden then
		local okF, forbidden = pcall(uf.IsForbidden, uf)
		if not okF or Secret(forbidden) or forbidden then
			return
		end
	end
	if not Plate.at[uf] then
		Plate.at[uf] = true
		Plate.plates[#Plate.plates + 1] = uf
	end
	if not Plate.On() then
		Plate.Off(uf)
		return
	end
	Plate.live[uf] = true
	-- (every plate's layout hook, first: a style change or a name-only flip
	-- makes the band on its UpdateAnchors)
	HookUnitFrame(uf)
	local want = Plate.Want(uf)
	local form = Plate.Form(uf)
	local formOn = Secret(form) or form ~= nil
	if not (want or formOn or Plate.bandOf[uf] or Plate.coverOf[name]) then
		return
	end
	local needBand = want and not Plate.bandOf[uf]
	local needCover = Plate.HIDE and formOn and not Plate.coverOf[name]
	if (needBand or needCover) and not Plate.MayMake(uf) then
		-- (a cover made already goes on now, only the band waits: a pooled
		-- frame never shows the full name until the sweep)
		if not needCover then
			Plate.Cover(uf, true, form)
		end
		-- (a band there already is fed now: it never shows the last unit's text)
		Plate.Feed(uf)
		Plate.Hold(uf, Plate.Retry)
		Plate.Sync(uf)
		Plate.CoverShow(uf)
		return
	end
	if needBand then
		Plate.Make(uf)
	end
	Plate.Cover(uf, true, form)
	if Plate.bandOf[uf] or Plate.coverOn[name] then
		if Plate.shown[name] then
			Plate.Feed(uf)
		else
			Plate.stale[name] = true
		end
	end
	Plate.Sync(uf)
end

-- a plate's band hidden and its cover off (the module off, the unit cleared)
function Plate.Off(uf)
	local band = Plate.bandOf[uf]
	if band and band:IsShown() then
		band:SetShown(false)
	end
	Plate.Uncover(uf)
end

-- the plate's unit cleared (the game's ClearUnit on a removal,
-- Blizzard_NamePlateBase.lua:42-47 -> OnUnitCleared; never per update): the
-- cover off and the glyphs back, the band hidden, the text forgotten
Plate.Cleared = Perf.Shared("OnUnitCleared on a nameplate (the names' undo)", function(uf)
	if not (uf and Plate.at[uf]) then
		return
	end
	Plate.live[uf] = nil
	local hid = false
	if uf.name then
		Plate.stale[uf.name] = nil
		-- (2.1.87: a name the Nameplate Designer hid goes back to seen with the rest, laid again at the frame's next
		-- unit -- a pooled frame carries no hidden name to the Settings' preview plate)
		hid = M.nameHidden[uf.name] == true
		M.nameHidden[uf.name] = nil
	end
	Plate.Off(uf)
	if hid then
		Plate.NameAlpha(uf)
	end
	Plate.measured[uf], Plate.textOf[uf] = false, nil
end)

-- our NAME_PLATE_UNIT_ADDED (after the game's driver and its post-hooks): the
-- one core plate-add path
function Plate.Added(plate)
	local uf = type(plate) == "table" and plate.UnitFrame
	if type(uf) == "table" then
		Plate.Seen(uf)
	end
end

-- every plate shown now, the ones put away hidden, the event as wanted
function Plate.All()
	local ok, list = pcall(C_NamePlate.GetNamePlates)
	if ok and type(list) == "table" then
		for _, base in ipairs(list) do
			if type(base) == "table" and base.UnitFrame then
				Plate.Seen(base.UnitFrame)
			end
		end
	end
	local plates = Plate.plates
	for i = 1, #plates do
		Plate.Sync(plates[i])
		Plate.CoverShow(plates[i])
	end
	Plate.Listen()
end

-- Text Shade switched (Tweaks', the one switch of the shade behind MelloUI's
-- text: another module's key, so the bus's): the bands as it wants them; a
-- profile restarts the module (its OnEnable lays them). Nothing made or run on
-- any other setting
function Plate.OnSetting(module, key)
	if module == "Tweaks" and key == "textShade" and Plate.On() then
		Plate.All()
	end
end
MelloUI:On("setting", Plate.OnSetting, "Nameplates names")
-- (2.1.88) a class colour picked on Look > Colours: the names that wear one, again
MelloUI:On("colours", function()
	if Plate.ClassWanted() then
		Plate.All()
	end
end, "Nameplates class names")

-- the module off (or restarting: OnDisable runs with isEnabled still true,
-- Core's RestartEach): every plate's parts away
function Plate.Stop()
	local plates = Plate.plates
	for i = 1, #plates do
		Plate.live[plates[i]] = nil
		Plate.Off(plates[i])
	end
	Plate.Listen()
end

-- after the game laid a plate out (UpdateAnchors only): the measure in the
-- name's new font; a covered name's cover too, its glyphs hidden again (the
-- layout's SetFontObject may have put them back); a band now wanted made (a
-- style change, a name-only flip). An existing band is not fed here: during
-- an add the text is still the last unit's (Seen feeds after the game's
-- UpdateAll)
function Plate.Relaid(uf)
	if not Plate.at[uf] then
		return
	end
	local m = Plate.measureOf[uf]
	if m then
		MelloUI.Shade:MeasureFont(m)
	end
	if not (Plate.On() and Plate.live[uf]) then
		return
	end
	local name = uf.name
	local fs = Plate.coverOn[name]
	if fs then
		MelloUI.Shade:CoverFont(fs)
		-- (retail's Forever look again over the copy: the game's re-lay just put its left, plain name on)
		Plate.Look(fs, true)
		Plate.hidden[name] = Plate.Hide(name) or nil
		if not Plate.hidden[name] then
			-- (refused now after an earlier hide: the glyphs back, as in Refont)
			Plate.Reveal(name)
			Plate.Uncover(uf)
		end
	end
	if Plate.Want(uf) and not Plate.bandOf[uf] then
		if Plate.MayMake(uf) then
			Plate.Make(uf)
			if Plate.shown[name] then
				Plate.Feed(uf)
			else
				Plate.stale[name] = true
			end
		else
			Plate.Hold(uf, Plate.Retry)
		end
	end
	Plate.Sync(uf)
end

-- the realm display changed (the game's UpdateNameRealmDisplay, whose own
-- UpdateName has set the text): the measure fed
Plate.OnRealm = Perf.Shared("UpdateNameRealmDisplay on a nameplate (the names' text)", function(uf)
	local name = uf and uf.name
	if not (name and Plate.On() and Plate.live[uf] and (Plate.bandOf[uf] or Plate.coverOn[name])) then
		return
	end
	if Plate.shown[name] then
		Plate.Feed(uf)
	else
		Plate.stale[name] = true
	end
end)

-- UNIT_NAME_UPDATE on a plate's unit: the game sets the text at its next
-- UpdateName and Shows the name; that Show feeds it (OnShow)
function Plate.OnNameUpdate(unit)
	if Secret(unit) or type(unit) ~= "string" or unit:sub(1, 9) ~= "nameplate" then
		return
	end
	local ok, base = pcall(C_NamePlate.GetNamePlateForUnit, unit)
	local uf = ok and type(base) == "table" and base.UnitFrame
	if type(uf) == "table" and Plate.live[uf] and uf.name then
		Plate.stale[uf.name] = true
	end
end

-- UNIT_NAME_UPDATE while a band or a form is wanted (on a change only)
function Plate.Listen()
	local want = (Plate.On() and (Plate.Shade() or Plate.FormWanted() or M.ForeverArt.NameOn() or Plate.ClassWanted()))
		and true or false
	if want == Plate.listening or not Plate.frame then
		return
	end
	Plate.listening = want
	if want then
		Plate.frame:RegisterEvent("UNIT_NAME_UPDATE")
	else
		Plate.frame:UnregisterEvent("UNIT_NAME_UPDATE")
	end
end

-- For the look that holds the names (the Nameplate Kit) and the dumps: the
-- name's watch (works with the module off), the frame that draws the name,
-- whether the game shows it, a function told of each show or hide change
-- (fn(uf), appended once), the crowd's budget and hold queue, and whether a
-- cover is on
function M:WatchName(uf)
	Plate.Watch(uf)
end

function M:NameHost(uf)
	return Plate.Host(uf)
end

function M:NameShownOn(uf)
	return (uf and uf.name and Plate.shown[uf.name]) or false
end

function M:FollowName(fn)
	if type(fn) ~= "function" then
		return
	end
	local list = Plate.followers
	for i = 1, #list do
		if list[i] == fn then
			return
		end
	end
	list[#list + 1] = fn
end

function M:MayMakeOnPlate(uf)
	return Plate.MayMake(uf)
end

function M:HoldPlate(uf, fn)
	Plate.Hold(uf, fn)
end

function M:IsNameCovered(uf)
	return uf ~= nil and uf.name ~= nil and Plate.coverOn[uf.name] ~= nil
end

-- (2.1.75) a plate that shows only the name (Plate.NameOnly; Core/FrameHover.lua: no outline round a bare name)
function M:IsNameOnly(uf)
	return uf ~= nil and Plate.NameOnly(uf)
end

--------------------------------------------------------------------------------
-- Quest icon
--------------------------------------------------------------------------------

-- (0.25.0, the user's pick: "skull and bag", MelloUI's icon set) the icon by what the quest wants from the mob: the
-- skull to slay it, the loot bag for an item it drops, the ! when the line says neither -- on its soft dark shade, the
-- icon set's own shape (MelloUI.Shade:Lift; 1.0, the user 2026-10-20: the round glow behind it read as "some kind of
-- round border") (the game's 1x AvailableQuestIcon until then)
local QUEST_ICON = { kill = "kill", loot = "loot", quest = "quest_mark" }

-- an unfinished objective line's kind: the mob's name in it or "slain" a kill, a count else an item
local function ObjectiveKind(text, name)
	if type(text) ~= "string" then
		return "quest"
	end
	if (name and text:find(name, 1, true)) or text:find("slain", 1, true) then
		return "kill"
	end
	return text:match("%d+%s*/%s*%d+") and "loot" or "quest"
end
local LINE_QUEST_OBJECTIVE = (Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestObjective) or 8
local LINE_QUEST_TITLE = (Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestTitle) or 17

local function QuestActive()
	-- (2.1.0; the user, 2026-10-31: "Polestar takes priority") not while another addon puts its own quest icon there
	local O = MelloUI.Overlaps
	return M.isEnabled and M.db and M.db.questIcon and not (O and O.By("nameplateQuest"))
end

-- Does the unit's tooltip list an unfinished objective of one of our quests? Its kind (QUEST_ICON's key), or false
local function IsQuestTarget(unit)
	if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then
		return false
	end
	local ok, result = pcall(function()
		if UnitIsPlayer(unit) or not UnitCanAttack("player", unit) then
			return false
		end
		local data = C_TooltipInfo.GetUnit(unit)
		if not data or type(data.lines) ~= "table" then
			return false
		end
		local okN, name = pcall(UnitName, unit)
		if not okN or type(name) ~= "string" or MelloUI.Safe.IsSecret(name) then
			name = nil
		end
		local sawTitle = false
		local sawObjective = false
		for _, line in ipairs(data.lines) do
			if line.type == LINE_QUEST_TITLE then
				sawTitle = true
			elseif line.type == LINE_QUEST_OBJECTIVE then
				sawObjective = true
				local text = line.leftText
				if type(text) == "string" then
					local cur, total = text:match("(%d+)%s*/%s*(%d+)")
					if cur and total then
						if tonumber(cur) < tonumber(total) then
							return ObjectiveKind(text, name)
						end
					else
						local pct = text:match("(%d+)%%")
						if pct then
							if tonumber(pct) < 100 then
								return "quest"
							end
						else
							return ObjectiveKind(text, name)
						end
					end
				else
					return "quest"
				end
			end
		end
		-- A quest title without any objective lines still means the mob is
		-- relevant. If objectives were listed and none was unfinished (6/6,
		-- 100%), the quest is done for this mob and the icon must go.
		return (sawTitle and not sawObjective) and "quest" or false
	end)
	return ok and type(result) == "string" and result or false
end

-- each plate's quest icon, keyed by the game's unit frame: kept here, never
-- as a key on the game's frame (hard rule 1); weak, so a frame the game
-- drops takes its entry along
local questIcons = setmetatable({}, { __mode = "k" })

-- the Nameplate Kit's left gem cap on a plate it dresses (MelloUI.Kept.bracketLeftOf,
-- set by NameplatePanel), or nil
local function BracketLeft(unitFrame)
	local caps = MelloUI.Kit and MelloUI.Kit.bracketLeftOf
	return caps and caps[unitFrame]
end

local function GetQuestIcon(unitFrame)
	local icon = questIcons[unitFrame]
	if not icon then
		-- on a layer frame above the health bar: the unit frame's own regions
		-- draw under its children, so the Nameplate Kit's gem cap (a region
		-- of the bar, standing outside it) hid the icon (user, 2026-09-23)
		local layer = CreateFrame("Frame", nil, unitFrame)
		layer:SetAllPoints(unitFrame)
		layer:EnableMouse(false)
		local hb = unitFrame.HealthBarsContainer and unitFrame.HealthBarsContainer.healthBar
		local ok, level = pcall(function() return (hb or unitFrame):GetFrameLevel() end)
		if ok and IsPlainNumber(level) then
			layer:SetFrameLevel(level + 5)
		end
		icon = layer:CreateTexture(nil, "OVERLAY")
		icon:Hide()
		questIcons[unitFrame] = icon
	end
	local size = M.db.questIconSize or 22
	icon:SetSize(size, size)
	-- (2.1.24) the place the Nameplate Designer gave it
	local place = M.PartPlace("quest", "enemy")
	icon:SetAlpha((place and place.show == false) and 0 or 1)
	if place and unitFrame.HealthBarsContainer then
		M.LayPart(icon, unitFrame.HealthBarsContainer, place)
		return icon
	end
	icon:ClearAllPoints()
	-- beside the Nameplate Kit's left gem cap while it dresses the plate
	-- (the cap stands outside the bar), else beside the raid mark / bar
	local anchor = BracketLeft(unitFrame) or unitFrame.RaidTargetFrame or unitFrame.HealthBarsContainer
	if anchor then
		icon:SetPoint("RIGHT", anchor, "LEFT", -2, 0)
	end
	return icon
end

local function GetPlateUnit(plate)
	local unitFrame = plate.UnitFrame
	local unit = (unitFrame and unitFrame.unit) or plate.namePlateUnitToken or plate.unitToken
	if not unit and plate.GetUnit then
		local ok, value = pcall(plate.GetUnit, plate)
		if ok then
			unit = value
		end
	end
	return unit
end

local function UpdateQuestIcon(plate)
	if not plate or (plate.IsForbidden and plate:IsForbidden()) then
		return
	end
	local unitFrame = plate.UnitFrame
	if not unitFrame then
		return
	end
	if not QuestActive() then
		local icon = questIcons[unitFrame]
		if icon then
			icon:Hide()
			MelloUI.Shade:Lift(icon, nil)
		end
		return
	end
	local unit = GetPlateUnit(plate)
	local kind = unit and IsQuestTarget(unit)
	local icon = GetQuestIcon(unitFrame)
	if kind and icon.kind ~= kind then
		icon.kind = kind
		MelloUI.Widgets.Icon(icon, QUEST_ICON[kind])
	end
	icon:SetShown(kind and true or false)
	MelloUI.Shade:Lift(icon, kind and QUEST_ICON[kind] or nil, M.db.questIconSize or 22)
end

local function UpdateAllQuestIcons()
	if C_NamePlate and C_NamePlate.GetNamePlates then
		for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
			UpdateQuestIcon(plate)
		end
	end
end

local questRescanPending = false

local function ScheduleQuestRescan()
	if questRescanPending then
		return
	end
	questRescanPending = true
	C_Timer.After(0.3, function()
		questRescanPending = false
		if QuestActive() then
			UpdateAllQuestIcons()
		end
	end)
end

--------------------------------------------------------------------------------
-- The threat line (0.16.0; user, 2026-09-30: threat_sketch look D without the
-- number, pulled into 0.16.0): a thin bar along an enemy plate's health bar
-- filling to the pull (MelloUI.Threat, Core/Threat.lua: one reader with the
-- Threat widget), gold while safe, amber when close, red when the mob is on
-- you -- for a tank, red when it is not. Only in a group fight, only on the
-- plates of mobs whose list the player is on. Where the game keeps the numbers
-- secret the bar takes the secret value itself (StatusBar:SetValue draws it;
-- nothing here reads it) and its colour follows the state while that is open,
-- gold otherwise (user, 2026-09-30: "i dont want anything else, just the
-- progress bar": the "!" went). Made on a plate's first threat (a crowd out of a fight makes none),
-- kept in a table of this file's (nothing written on the game's frame).
-- UNIT_THREAT_LIST_UPDATE lays the plate it names; UNIT_THREAT_SITUATION_UPDATE,
-- the fight's start and end every plate. A StatusBar: the engine fills it
-- (every size under a plate reads secret). Where it lies (user, 2026-09-30:
-- pick C of threat_sketch/threat_castbar_looks.jpg -- the game keeps the
-- cast bar's place right under the health bar, so a line there was covered
-- by every cast): in the groove of the Nameplate Kit's lower rail, as wide
-- as the bar, the bracket its outline; without the kit, along the bar's own
-- bottom edge with a thin dark edge above it. Never under the cast bar.
--------------------------------------------------------------------------------

local Threat = MelloUI.Threat
local W = MelloUI.Widgets
local THREAT_H = 3
local WHITE = "Interface\\Buttons\\WHITE8X8"
local threatLines = setmetatable({}, { __mode = "k" })   -- [the plate's UnitFrame] = its line
local PLATE_UNITS = {}
for i = 1, 40 do
	PLATE_UNITS[i] = "nameplate" .. i
end

-- (retail, never shipped: the user's own play while WoW Forever is down, 2026-10-24: "The Threat Bar is not needed on
-- the Nameplates on retail, but the widget warning stays if you have aggro") the retail client (MelloUI.Retail): no
-- threat line on the plates; the widget column's warning (Modules/Widgets.lua) reads MelloUI.Threat on its own and
-- stays
function M.ThreatLineHere()
	return not MelloUI.Retail
end

-- (2.1.53: the threat line, or Threat Colours By Role)
local function ThreatOn()
	return M.isEnabled and M.db ~= nil and (M.db.threatLine ~= false or M.db.threatColours == true)
		and M.ThreatLineHere()
end

-- a group fight: the player in combat, in a party or a raid; (2.1.102, With Your Pet) or with the pet out
local function GroupFight()
	local ok, fighting = pcall(UnitAffectingCombat, "player")
	return ok and fighting == true
		and (Threat.Grouped() or (M.db ~= nil and M.db.threatPet == true and Threat.HasPet()))
end

local function ThreatLine(uf)
	local line = threatLines[uf]
	if line then
		return line
	end
	line = CreateFrame("Frame", nil, uf)
	line:EnableMouse(false)
	local hb = uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar
	local ok, level = pcall(function() return (hb or uf):GetFrameLevel() end)
	if ok and IsPlainNumber(level) then
		line:SetFrameLevel(level + 5)
	end
	local bar = CreateFrame("StatusBar", nil, line)
	bar:SetStatusBarTexture(WHITE)
	bar:SetMinMaxValues(0, 100)   -- (the game's scaledPercentage, as it comes)
	bar:SetHeight(THREAT_H)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(bar)
	bg:SetTexture(WHITE)
	W.Paint(bg, "innerPanel", "vertex", 0.85)
	-- (without the kit: a thin dark edge between it and the bar's fill)
	local edge = bar:CreateTexture(nil, "BORDER")
	edge:SetTexture(WHITE)
	edge:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 0)
	edge:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 0)
	edge:SetHeight(1)
	W.Paint(edge, "mainWindow", "vertex", 1)
	line.bar, line.hb, line.edge = bar, hb, edge
	threatLines[uf] = line
	return line
end

-- in the Kit's lower rail while it dresses the plate (hanging from the bar's
-- bottom into the rail's groove), else along the bar's own bottom edge;
-- anchored again on a change only
local function HangThreat(uf, line)
	local hb = line.hb or uf
	local rail = BracketLeft(uf) ~= nil
	-- (2.1.24) the place the Nameplate Designer gave it, as wide as the bar
	local place = M.PartPlace("threat", "enemy")
	if line.hbAt == hb and line.rail == rail and line.placeAt == place then
		return
	end
	line.hbAt, line.rail, line.placeAt = hb, rail, place
	local bar = line.bar
	bar:ClearAllPoints()
	if place and uf.HealthBarsContainer then
		M.LayPart(bar, uf.HealthBarsContainer, place)
		local ok, w = pcall(hb.GetWidth, hb)
		bar:SetWidth((ok and Num(w)) or 100)
		bar:SetAlpha(place.show == false and 0 or 1)
		line.edge:SetShown(true)
		return
	end
	bar:SetAlpha(1)
	if rail then
		bar:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, 0)
		bar:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, 0)
	else
		bar:SetPoint("BOTTOMLEFT", hb, "BOTTOMLEFT", 0, 0)
		bar:SetPoint("BOTTOMRIGHT", hb, "BOTTOMRIGHT", 0, 0)
	end
	line.edge:SetShown(not rail)
end

-- (2.1.53; the user, 2026-11-15: "i need a checkbox to enable Custom Threat Nameplate Healthbar colours depending on
-- the Role") Threat Colours By Role: in a group fight, the health bar of an enemy whose list you are on takes a colour
-- by the threat (MelloUI.Threat's state, the threat line's; your role decides what counts as safe: Threat.Role), in
-- the colour its state wears (M.THREAT_TINT: the user's pick A of the Threat Colours Picks sketch, one colour a state
-- for every role; then "Yes, add wheels": each a colour option, W.ColourValue's string, starting on MelloUI.Meaning's
-- threatSafe, threatClose and threatAggro). A COVER over the game's fill, never a colour
-- written on the game's bar: the game colours its bar again on its threat events (CompactUnitFrame_UpdateHealthColor,
-- UNIT_THREAT_LIST_UPDATE with considerSelectionInCombatAsHostile), so a colour of ours there would be undone and
-- written back on each (hard rule 1). Our texture lies over the fill in the fill's own art (its atlas or file, read
-- plain), cut to the fill's rect by a mask on it (the engine moves the fill with the value, a secret one too) and by
-- the fill's own masks; made on a plate's first colour, kept in this file's table (nothing on the game's frame),
-- written only on a change
M.THREAT_TINT = { safe = "threatSafeColour", close = "threatCloseColour", aggro = "threatAggroColour" }
M.THREAT_KEYS = { threatSafeColour = true, threatCloseColour = true, threatAggroColour = true }
M.GAME_BAR_ATLAS = "UI-HUD-CoolDownManager-Bar"   -- (the game's own fill: Blizzard_NamePlates.xml)
local tints = setmetatable({}, { __mode = "k" })   -- [the plate's UnitFrame] = { tex, fill, masks, art, r, g, b, shown }
M.tints = tints   -- (the tests' and /npdump's: read only)

local function TintOf(uf)
	local t = tints[uf]
	if t then
		return t
	end
	local hbar = uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar
	local fill = hbar and hbar.GetStatusBarTexture and hbar:GetStatusBarTexture()
	if not (fill and hbar.CreateMaskTexture) then
		return nil
	end
	local okL, layer, sub = pcall(fill.GetDrawLayer, fill)
	if not okL or Secret(layer) or type(layer) ~= "string" then
		layer, sub = "ARTWORK", 0
	end
	local tex = hbar:CreateTexture(nil, layer, nil, math.min(7, (Num(sub) or 0) + 1))
	tex:SetAllPoints(hbar)
	local crop = hbar:CreateMaskTexture()
	crop:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	crop:SetPoint("TOPLEFT", fill, "TOPLEFT")
	crop:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
	tex:AddMaskTexture(crop)
	t = { tex = tex, fill = fill, masks = { [crop] = true }, shown = true }
	tints[uf] = t
	return t
end

-- the fill's art as it is now: its atlas, else its file, else the game's own
local function TintArt(fill)
	local okA, atlas = pcall(fill.GetAtlas, fill)
	if okA and not Secret(atlas) and type(atlas) == "string" and atlas ~= "" then
		return atlas, true
	end
	local okT, file = pcall(fill.GetTexture, fill)
	if okT and not Secret(file) and (type(file) == "string" or type(file) == "number") then
		return file, false
	end
	return M.GAME_BAR_ATLAS, true
end

local function TintHide(uf)
	local t = tints[uf]
	if t and t.shown then
		t.shown = false
		t.tex:Hide()
	end
end

-- a plate's colour for a threat state (nil: the cover hidden)
local function TintPlate(uf, state)
	local key = state and M.THREAT_TINT[state]
	if not key then
		TintHide(uf)
		return
	end
	local t = TintOf(uf)
	if not t then
		return
	end
	-- (the fill's own masks: a bar shape, soft ends -- added once each)
	local okN, n = pcall(t.fill.GetNumMaskTextures, t.fill)
	for i = 1, (okN and Num(n)) or 0 do
		local okM, mask = pcall(t.fill.GetMaskTexture, t.fill, i)
		if okM and mask and not t.masks[mask] then
			t.masks[mask] = true
			pcall(t.tex.AddMaskTexture, t.tex, mask)
		end
	end
	local art, isAtlas = TintArt(t.fill)
	if t.art ~= art then
		t.art = art
		if isAtlas then
			t.tex:SetAtlas(art)
		else
			t.tex:SetTexture(art)
		end
	end
	local v = M.db[key]
	if type(v) ~= "string" then
		v = M.defaults and M.defaults[key]
	end
	local r, g, b = W.ColourValue(v)
	if t.r ~= r or t.g ~= g or t.b ~= b then
		t.r, t.g, t.b = r, g, b
		t.tex:SetVertexColor(r, g, b)
	end
	if not t.shown then
		t.shown = true
		t.tex:Show()
	end
end

local function HideThreat(uf)
	local line = threatLines[uf]
	if line then
		line:Hide()
	end
	TintHide(uf)
end

-- one plate as the fight stands now (tank, fight: read once for all plates)
local function ThreatPlate(uf, unit, tank, fight)
	if not (fight and ThreatOn() and unit) then
		HideThreat(uf)
		return
	end
	local ok, hostile = pcall(UnitCanAttack, "player", unit)
	if not ok or hostile ~= true then
		HideThreat(uf)
		return
	end
	local status, fraction, tanking, value = Threat.Read("player", unit)
	-- (a value there: plain, or secret -- asked for secret before the nil test)
	local hasValue = Secret(value) or value ~= nil
	if status == false or (status == nil and not hasValue) then
		HideThreat(uf)
		return
	end
	local state = Threat.State(status, fraction, tank)
	TintPlate(uf, M.db.threatColours == true and state or nil)
	if M.db.threatLine == false then
		local off = threatLines[uf]
		if off then
			off:Hide()
		end
		return
	end
	local line = ThreatLine(uf)
	HangThreat(uf, line)
	local r, g, b = Threat.Colour(state or "safe")
	local bar = line.bar
	if tank and tanking then
		bar:SetValue(100)
	elseif hasValue then
		bar:SetValue(value)
	else
		bar:SetValue(0)
	end
	bar:SetStatusBarColor(r, g, b)
	line:Show()
end

local function ThreatUnit(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	local uf = plate and not (plate.IsForbidden and plate:IsForbidden()) and plate.UnitFrame
	if uf then
		ThreatPlate(uf, unit, Threat.Role() == "TANK", GroupFight())
	end
end

local function ThreatAll()
	local tank, fight = Threat.Role() == "TANK", GroupFight()
	for i = 1, #PLATE_UNITS do
		local unit = PLATE_UNITS[i]
		local plate = C_NamePlate.GetNamePlateForUnit(unit)
		local uf = plate and not (plate.IsForbidden and plate:IsForbidden()) and plate.UnitFrame
		if uf then
			ThreatPlate(uf, unit, tank, fight)
		end
	end
end

local function HideAllThreat()
	for uf in pairs(threatLines) do
		HideThreat(uf)
	end
	for uf in pairs(tints) do
		TintHide(uf)
	end
end

local THREAT_EVENTS = { "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_REGEN_DISABLED",
	"PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE", "UNIT_PET" }

local QUEST_EVENTS = {
	"QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN",
	"QUEST_WATCH_UPDATE", "UNIT_QUEST_LOG_CHANGED", "PLAYER_ENTERING_WORLD",
}

--------------------------------------------------------------------------------
-- Combo points on the target's plate (0.18.5; user, 2026-10-04: look A of
-- BuildData/output/combo_sketch, sketch 2): a rogue's, and a druid's in Cat
-- Form, five points in a row centred on the target plate's health bar, half
-- over its top edge, empty sockets from the moment a hostile mob is targeted
-- (the plate's height never jumps; the user's pick). The game's own art by
-- atlas ELEMENT (the client picks its style: Camelot's bronze rim and red ball
-- for a rogue, the druid's grey sockets), so the reskin changes nothing here:
-- the same art in both looks. Layers as the game's templates
-- (Blizzard_UnitFrame/Mainline/RogueComboPointBar.xml, DruidComboPointBar.xml):
-- the shadow under the socket, the socket empty or lit, the point on it, the
-- frame glow over all when all five are lit (at 1.3 of its size, the sketch's,
-- so it shows round the socket); each piece at its atlas's size scaled to the
-- socket. The count can be secret (GetComboPoints:
-- SecretWhenUnitPowerRestricted) and is never read here: each lit socket,
-- point and glow is a StatusBar's fill on the range its point covers -- (i - 1,
-- i), the glow (4, 5) -- handed the count with SetValue, so the engine shows
-- the bar empty or full. One row, made on the first target that needs it and
-- moved between plates, kept in this table (nothing written on the game's
-- frames). The plate's name rises to clear it (M:NameLift: the look that
-- holds the name, SetNamePlacer, else M:LayGameName), the crowd-control icon
-- with it (ComputeOffset); the debuff rows and the raid mark hang on the name
-- (the game's UpdateAnchors) and rise too. The game's own combo bars for
-- plates (ClassNameplateBarRogue / Druid) are not loaded in this client
-- (Blizzard_NamePlates.toc: ExcludeLoadGameType camelot): no CVar to steer.
-- The target frame's ComboFrame (CVar comboPointLocation) is UnitFramePanel's.
-- (1.2.0, animations round 4; the user 2026-10-22, "all of them" to BuildData/
-- output/animation_previews/round4_anims.html) Its motion, only on the
-- player's own power event and only while the count reads plain (a secret
-- count: no motion, as before), never on a new target: a point gained pops in
-- (a copy of its point's art over it, bigger and settling, a small flash), the
-- fifth sends a glint across the row, and a finisher (the count to 0 from more)
-- sweeps copies of the spent points down into the plate's health bar, which
-- flashes gold. Copies of ours over the row's own pieces (nothing of the row's
-- written but its value), on one frame over them; one Anim:Drive while any
-- moves; Reduce Motion: none of it.
--------------------------------------------------------------------------------

Combo.ART = {
	ROGUE = { shadow = "uf-roguecp-bg-shadow", empty = "uf-roguecp-bg-dis", lit = "uf-roguecp-bg",
		point = "uf-roguecp-icon-red", glow = "uf-roguecp-frame-glow" },
	DRUID = { shadow = "UF-DruidCP-BG-Shadow", empty = "UF-DruidCP-BG-Dis", lit = "UF-DruidCP-BG-Active",
		point = "UF-DruidCP-Icon", glow = "UF-DruidCP-Ring-Glow" },
}
Combo.N = 5
Combo.GLOW = 1.3        -- the glow's size over its scaled atlas (the sketch's)
Combo.GAP = 1 / 16      -- between two sockets, of a socket (the sketch's 1 px at 16)
Combo.DROP = 1 / 16     -- the shadow under its socket, of a socket (the sketch's)
Combo.CAT = 1           -- GetShapeshiftFormID's Cat Form (DRUID_CAT_FORM)
Combo.LEVEL = 8         -- over the health bar: over the kit's bracket rail and the threat line
Combo.lifted = setmetatable({}, { __mode = "k" })   -- [a plate's UnitFrame] = its name's lift
-- (1.2.0) the motion: the pop's length and growth, the glint's, the spend's (each point a STAGGER after the one past
-- it), the bar's gold flash; the count last read plain (nil: secret or none); the pieces (made at the first motion)
Combo.FX = { POP = 0.28, POP_K = 1.6, GLINT = 0.45, SPEND = 0.3, STAGGER = 0.05, DROP = 0.8, WASH = 0.6, WASH_A = 0.45,
	FLASH = "Interface\\AddOns\\MelloUI\\Media\\FrameFX\\glow_white",   -- onelook-allow: a moment's light, both looks
	SHEEN = "Interface\\AddOns\\MelloUI\\Media\\FrameFX\\Light\\sheen",   -- onelook-allow: a moment's light, both looks
	WHITE = "Interface\\Buttons\\WHITE8X8", last = nil, popAt = {}, spendAt = {}, glintAt = nil, washAt = nil,
	job = {} }

-- the player's class when it has combo points (ROGUE or DRUID), else false
function Combo.Class()
	if Combo.class == nil then
		local _, class = UnitClass("player")
		class = MelloUI.Safe.Text(class)
		Combo.class = (class == "ROGUE" or class == "DRUID") and class or false
	end
	return Combo.class
end

-- whether the row belongs on the target's plate now: the option on, a rogue
-- or a druid in Cat Form, a target the player can attack (a value read
-- secret counts as no)
function Combo.Wanted()
	local class = Combo.Class()
	if not (class and M.isEnabled and M.db and M.db.comboPoints ~= false) then
		return false
	end
	if class == "DRUID" then
		local okF, form = pcall(GetShapeshiftFormID)
		if not okF or Num(form) ~= Combo.CAT then
			return false
		end
	end
	local ok, hostile = pcall(UnitCanAttack, "player", "target")
	return ok and not Secret(hostile) and hostile == true
end

-- the target's plate's UnitFrame, or nil
function Combo.TargetFrame()
	local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, "target")
	if not ok or Secret(plate) or type(plate) ~= "table" or (plate.IsForbidden and plate:IsForbidden()) then
		return nil
	end
	local uf = plate.UnitFrame
	return uf and uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar and uf or nil
end

-- (1.2.0) the target's plate's UnitFrame, or nil: the one lookup, the Personal Display's swing badge's too (its
-- health bar at uf.HealthBarsContainer.healthBar, its level box uf.PlayerLevelDiffFrame)
function M:TargetPlate()
	return Combo.TargetFrame()
end

-- a StatusBar whose fill is `atlas`, shown full from `lo` + 1 on (the
-- engine compares the count it is handed: nothing here does)
function Combo.Bar(row, atlas, lo)
	local bar = CreateFrame("StatusBar", nil, row)
	bar:SetStatusBarTexture(atlas)
	bar:SetMinMaxValues(lo, lo + 1)
	bar:SetValue(lo)
	bar:EnableMouse(false)
	return bar
end

-- a row of five sockets in `art` on `parent`, hidden (the target's plate's,
-- and the configurator's stage sample's: a rogue's)
function Combo.Build(art, parent)
	local row = CreateFrame("Frame", nil, parent)
	row:EnableMouse(false)
	row:Hide()
	row.shadow, row.empty, row.lit, row.point, row.glow = {}, {}, {}, {}, {}
	for i = 1, Combo.N do
		row.shadow[i] = row:CreateTexture(nil, "BACKGROUND")
		row.shadow[i]:SetAtlas(art.shadow)
		row.empty[i] = row:CreateTexture(nil, "BORDER")
		row.empty[i]:SetAtlas(art.empty)
		row.lit[i] = Combo.Bar(row, art.lit, i - 1)
		row.point[i] = Combo.Bar(row, art.point, i - 1)
		row.glow[i] = Combo.Bar(row, art.glow, Combo.N - 1)
	end
	row.art = art
	return row
end

function Combo.Make()
	local row = Combo.Build(Combo.ART[Combo.Class()], UIParent)
	Combo.row = row
	return row
end

-- the socket's size: a share of the plate's health bar height (the setup
-- option: a plate's own sizes read secret), the user's Combo Point Size
function Combo.Socket()
	return SetupOption("healthBarHeight", 12) * (Num(M.db.comboSize) or 90) / 100
end

-- the name's lift over a row of `s`: from the bar's top to the sockets' top,
-- less the game's gap under the name and a pixel (the sketch's 5 at 16);
-- (2.1.19) the row moved up `y` lifts it as much more, moved down less
function Combo.NameLift(s, y)
	return math.max(0, s / 2 + (y or 0) - SetupOption("healthBarToNameAboveSpacing", 2) - 1)
end

-- (2.1.19) the row's offsets off the bar's top edge (Horizontal / Vertical Offset)
function Combo.Offset()
	local db = M.db
	return (db and Num(db.comboX)) or 0, (db and Num(db.comboY)) or 0
end

-- a piece at its atlas's size times f (s x s where the client gives none),
-- centred x units from the row's left edge, y up
function Combo.Piece(region, row, atlas, f, s, x, y)
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	local w, h = info and Num(info.width), info and Num(info.height)
	if w and h then
		region:SetSize(w * f, h * f)
	else
		region:SetSize(s, s)
	end
	region:ClearAllPoints()
	region:SetPoint("CENTER", row, "LEFT", x, y)
end

-- the row's pieces for a socket of s, laid again only when s changed
function Combo.Lay(row, s)
	if row.size == s then
		return
	end
	row.size = s
	local art = row.art
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(art.empty)
	local base = info and Num(info.width)
	local f = (base and base > 0) and s / base or 1
	local gap = s * Combo.GAP
	row:SetSize(Combo.N * s + (Combo.N - 1) * gap, s)
	for i = 1, Combo.N do
		local x = (i - 1) * (s + gap) + s / 2
		Combo.Piece(row.shadow[i], row, art.shadow, f, s, x, -s * Combo.DROP)
		Combo.Piece(row.empty[i], row, art.empty, f, s, x, 0)
		Combo.Piece(row.lit[i], row, art.lit, f, s, x, 0)
		Combo.Piece(row.point[i], row, art.point, f, s, x, 0)
		Combo.Piece(row.glow[i], row, art.glow, f * Combo.GLOW, s * Combo.GLOW, x, 0)
	end
end

-- the name of a plate laid again with its lift: the one seam, M:PlaceName
-- (the look that holds the name through its placer, else the game's own
-- anchors with the lift)
function Combo.PlaceName(uf)
	M:PlaceName(uf)
end

-- a plate's name lifted by `lift` (0: back down), the crowd-control icon
-- with it; nothing done when the lift is the same
function Combo.Lift(uf, lift)
	if (Combo.lifted[uf] or 0) == lift then
		return
	end
	Combo.lifted[uf] = lift > 0 and lift or nil
	Combo.PlaceName(uf)
	if Active() then
		AnchorCC(uf)
	end
end

-- after the game laid a plate out again (UpdateAnchors: an acquire, an option
-- change; never per frame): its name lifted again
function Combo.Relaid(uf)
	if Combo.lifted[uf] then
		Combo.PlaceName(uf)
	end
end

-- the row onto the target's plate (its plate before: the name back down)
function Combo.Attach(uf)
	local row = Combo.row or Combo.Make()
	local hb = uf.HealthBarsContainer.healthBar
	if Combo.at ~= uf then
		local old = Combo.at
		Combo.at = uf
		HookUnitFrame(uf)   -- (its layout hook: the lift kept through the game's)
		row:SetParent(uf)
		local ok, level = pcall(hb.GetFrameLevel, hb)
		level = ((ok and Num(level)) or 0) + Combo.LEVEL
		row:SetFrameLevel(level)
		for i = 1, Combo.N do
			-- (the game's template layers: the lit socket, its point, the glow over all)
			row.lit[i]:SetFrameLevel(level + 1)
			row.point[i]:SetFrameLevel(level + 2)
			row.glow[i]:SetFrameLevel(level + 3)
		end
		if old then
			Combo.Lift(old, 0)
		end
	end
	local s = Combo.Socket()
	-- (2.1.24) the place the Nameplate Designer gave it: there, the name not lifted (the player placed them both)
	local place = M.PartPlace("combo", "enemy")
	if place then
		M.LayPart(row, uf.HealthBarsContainer, place)
		Combo.Lay(row, s)
		Combo.Lift(uf, 0)
		row:SetAlpha(place.show == false and 0 or 1)
		row:Show()
		return
	end
	-- (2.1.19) at the user's offsets, on every attach (cheap: a target change, an option)
	local x, y = Combo.Offset()
	row:ClearAllPoints()
	row:SetPoint("CENTER", hb, "TOP", x, y)
	Combo.Lay(row, s)
	Combo.Lift(uf, Combo.NameLift(s, y))
	row:SetAlpha(1)
	row:Show()
end

function Combo.Detach()
	local uf = Combo.at
	Combo.at = nil
	if Combo.row then
		Combo.row:Hide()
	end
	if uf then
		Combo.Lift(uf, 0)
	end
end

-- the count handed to the bars (plain or secret alike: never compared here); `moment`: the player's own power event
-- -- with a plain count, its change plays (Combo.Moment)
function Combo.Count(moment)
	local row = Combo.row
	if not (row and Combo.at) then
		return
	end
	local ok, n = pcall(GetComboPoints, "player", "target")
	if not ok then
		return
	end
	if not Secret(n) and type(n) ~= "number" then
		n = 0
	end
	for i = 1, Combo.N do
		row.lit[i]:SetValue(n)
		row.point[i]:SetValue(n)
		row.glow[i]:SetValue(n)
	end
	local FX = Combo.FX
	local last = FX.last
	FX.last = (not Secret(n)) and n or nil
	if moment and last and FX.last and FX.last ~= last then
		Combo.Moment(last, FX.last)
	end
end

-- the motion's pieces, on one frame over the row's (made at the first motion): a point's copy and a flash a socket,
-- a copy for its spend, the glint, the bar's flash
function Combo.FXMake(row)
	local FX = Combo.FX
	local Lights = MelloUI.FrameFX
	local f = CreateFrame("Frame", nil, row)
	f:SetAllPoints(row)
	f:EnableMouse(false)
	row.fx, row.pop, row.flash, row.spend = f, {}, {}, {}
	for i = 1, Combo.N do
		row.pop[i] = f:CreateTexture(nil, "OVERLAY", nil, 1)
		row.flash[i] = f:CreateTexture(nil, "OVERLAY", nil, 2)
		-- (2.1.59) the look's own glow (MelloUI.FrameFX.Light: Oldschool's painted one, the Default skin's)
		if type(Lights) == "table" and Lights.Light then
			Lights.Light(row.flash[i], "glow_white.tga")
		else
			row.flash[i]:SetTexture(FX.FLASH)
		end
		row.flash[i]:SetBlendMode("ADD")
		row.spend[i] = f:CreateTexture(nil, "OVERLAY", nil, 1)
	end
	row.glint = f:CreateTexture(nil, "OVERLAY", nil, 3)
	row.glint:SetTexture(FX.SHEEN)
	row.glint:SetBlendMode("ADD")
	-- (the bar's flash on the row itself, under its sockets: over the bar, never over a socket)
	row.wash = row:CreateTexture(nil, "BACKGROUND", nil, -8)
	row.wash:SetTexture(FX.WHITE)
	row.wash:SetBlendMode("ADD")
	MelloUI.Look.Paint(row.wash, "selectedTrim", "vertex")
	for _, t in ipairs({ row.glint, row.wash }) do
		t:Hide()
	end
end

-- a socket's middle on the row (as Combo.Lay lays it)
function Combo.At(row, i)
	local s = row.size or 12
	return (i - 1) * (s + s * Combo.GAP) + s / 2, s
end

-- the count went from `last` to `n` (both plain): the points gained pop, the fifth glints, a finisher's spend
function Combo.Moment(last, n)
	local row = Combo.row
	if not row or MelloUI.Anim.reduceMotion then
		return
	end
	if not row.fx then
		Combo.FXMake(row)
	end
	local FX, now = Combo.FX, GetTime()
	row.fx:SetFrameLevel(row.glow[1]:GetFrameLevel() + 1)
	if n > last then
		for i = last + 1, math.min(n, Combo.N) do
			FX.popAt[i] = now
			row.pop[i]:SetAtlas(row.art.point)
		end
		if n >= Combo.N then
			FX.glintAt = now
		end
	elseif n == 0 then
		for i = 1, math.min(last, Combo.N) do
			FX.spendAt[i] = now + (last - i) * FX.STAGGER
			row.spend[i]:SetAtlas(row.art.point)
		end
		local hb = Combo.at and Combo.at.HealthBarsContainer and Combo.at.HealthBarsContainer.healthBar
		if hb then
			row.wash:ClearAllPoints()
			row.wash:SetAllPoints(hb)
			FX.washAt = now
		end
	end
	Combo.FXStep()
	MelloUI.Anim:Drive(FX.job, Combo.FXStep, FX.WASH + FX.STAGGER * Combo.N + 0.1, "linear")
end

-- one frame of every piece under way, from the times they began
function Combo.FXStep()
	local row, FX = Combo.row, Combo.FX
	if not (row and row.fx) then
		return
	end
	local now = GetTime()
	for i = 1, Combo.N do
		local x, s = Combo.At(row, i)
		local pop, flash = row.pop[i], row.flash[i]
		local p = FX.popAt[i] and (now - FX.popAt[i]) / FX.POP
		if p and p < 1 then
			local k = 1 + (FX.POP_K - 1) * (1 - MelloUI.Anim.easing.outCubic(p))
			pop:ClearAllPoints()
			pop:SetPoint("CENTER", row, "LEFT", x, 0)
			pop:SetSize(s * k, s * k)
			pop:SetAlpha(1 - p * p)
			pop:Show()
			flash:ClearAllPoints()
			flash:SetPoint("CENTER", row, "LEFT", x, 0)
			flash:SetSize(s * 2, s * 2)
			flash:SetAlpha(0.8 * (1 - p))
			flash:Show()
		else
			FX.popAt[i] = nil
			pop:Hide()
			flash:Hide()
		end
		local spend = row.spend[i]
		local q = FX.spendAt[i] and (now - FX.spendAt[i]) / FX.SPEND
		if q and q < 1 then
			q = q < 0 and 0 or q
			spend:ClearAllPoints()
			spend:SetPoint("CENTER", row, "LEFT", x, -s * FX.DROP * MelloUI.Anim.easing.outCubic(q))
			spend:SetSize(s * (1 - 0.6 * q), s * (1 - 0.6 * q))
			spend:SetAlpha(1 - q)
			spend:Show()
		else
			FX.spendAt[i] = nil
			spend:Hide()
		end
	end
	local g = FX.glintAt and (now - FX.glintAt) / FX.GLINT
	if g and g < 1 then
		local w = row.size or 12
		local x0 = Combo.At(row, 1) - w / 2
		local x1 = Combo.At(row, Combo.N) + w / 2
		row.glint:ClearAllPoints()
		row.glint:SetPoint("CENTER", row, "LEFT", x0 + (x1 - x0) * g, 0)
		row.glint:SetSize(w, w * 1.6)
		row.glint:SetAlpha(0.9 * math.sin(g * math.pi))
		row.glint:Show()
	else
		FX.glintAt = nil
		row.glint:Hide()
	end
	local wsh = FX.washAt and (now - FX.washAt - FX.SPEND * 0.6) / FX.WASH
	if wsh and wsh < 1 then
		wsh = wsh < 0 and 0 or wsh
		row.wash:SetAlpha(FX.WASH_A * (wsh > 0 and (1 - wsh) or 0))
		row.wash:Show()
	else
		FX.washAt = nil
		row.wash:Hide()
	end
end

-- the row where it belongs now: on the target's plate with the count, or away
function Combo.Update()
	local uf = Combo.Wanted() and Combo.TargetFrame()
	if not uf then
		Combo.Detach()
		return
	end
	Combo.Attach(uf)
	Combo.Count()
end

-- the name's lift on a plate (0 where the row is not): for the crowd-control
-- icon's offset and the look that holds the name (SetNamePlacer)
function M:NameLift(uf)
	return Combo.lifted[uf] or 0
end

--------------------------------------------------------------------------------
-- Forever's plate art on retail (retail, never shipped: the user's own play while WoW Forever is down, 2026-10-24:
-- "i want the Forever Look ... i would like the textures from Forever art"). Forever draws its plates' rimmed bar
-- background and the target's yellow border from its own "c60" art, which retail's client lacks (it has the plain
-- modern pictures under the same names). With the local copy of Forever's pictures in place
-- (Interface\AddOns\MelloUI_ForeverArt: Tools/retail_forever_art.py, copied by Tools/sync_retail.ps1, never in the
-- repo), each plate's background is covered by Forever's on the very rect the game lays (Blizzard_NamePlateUnitFrame:
-- the bar's TOPLEFT -2,3 to BOTTOMRIGHT 6,-6, the same on both clients) and the target's border by Forever's yellow
-- on Forever's offsets from that background (Camelot's SELECTED_BORDER_OFFSETS -3,2 / 0,2), tinted as the game tints
-- its own (the target's white, the focus's orange: post-hook on its SetVertexColor). The game's two at alpha 0
-- meanwhile (written once each way; the game only shows, hides and tints them as the target or focus changes), ours
-- shown as the game shows its own (post-hooks on Show / Hide / SetShown). Only on a client without Forever's art
-- (Forever's own plates stay the game's), not on the Classic style (its border is another picture), while the
-- module is on. Made once per plate frame, at its first add.
-- The user's "yes, do both" (the same day): the name and the level as Camelot lays them --
--   the name   with the name above the bar, every plate's name is the plate names' cover (Plate.Form: Show Names
--              As's form, else the full name), centred and outlined (NamePlateSetupOptions'
--              nameJustificationWhenAboveHealthBar CENTER, useOutlinedFontWhenAboveHealthBar), so the band, which
--              stands on the name's middle, sits under it as on Forever
--   the level  a badge of ours where Camelot's NameplateLevelFrame stands: right of the bar (5 past it, 3 above, 2
--              below, 28 wide), Forever's plate under the unit's level in the game's difficulty colours (its
--              GetDifficultyColor: C_QuestLog.GetTrivialRange and the *_DIFFICULTY_COLOR colours; a unit you
--              cannot attack in UNIT_LEVEL_NON_ATTACKABLE's), a skull for a level the game does not show (0 or
--              less); its target / focus outline shown and tinted with the game's border (Follow, OnTint). Not on
--              a name-only plate, nor an object's. Set at the plate's add and at UNIT_LEVEL / PLAYER_LEVEL_UP
--------------------------------------------------------------------------------
M.ForeverArt = {
	DIR = "Interface\\AddOns\\MelloUI_ForeverArt\\",
	BG = { file = "PlateBarBG", coords = { 0, 264 / 512, 0, 38 / 64 } },
	SELECTED = { file = "PlateSelected", coords = { 0, 264 / 512, 0, 1 }, at = { -3, 2, 0, 2 }, tint = true },
	LEVEL = { file = "PlateLevel", coords = { 0, 30 / 32, 0, 30 / 32 } },
	LEVEL_SELECTED = { file = "PlateLevelSelected", coords = { 0, 56 / 64, 0, 44 / 64 } },
	SKULL = { file = "PlateLevelSkull", coords = { 0, 52 / 64, 0, 52 / 64 } },
	BADGE = { width = 28, gap = 5, top = 3, bottom = -2, skull = 16, outline = { -3, 3, 3, -4 } },
	CLASSIC = 6,   -- Enum.NamePlateStyle.Classic
	badge = setmetatable({}, { __mode = "k" }),     -- [unit frame] = its badge { frame, text, selected, skull }
	badgeOf = setmetatable({}, { __mode = "k" }),   -- [the game's target border] = the plate's badge
	cover = setmetatable({}, { __mode = "k" }),   -- [the game's texture] = ours
	faded = setmetatable({}, { __mode = "k" }),   -- [the game's texture] = true while ours stands for it
}

-- the retail client (MelloUI.Retail) without Forever's art of its own, and the pictures there: the local
-- MelloUI_ForeverArt (made from the WoW Forever export, never shipped) loaded -- without it the game's own art stays.
-- Asked once the login is over (every addon loaded by then)
function M.ForeverArt.Can()
	local F = M.ForeverArt
	if F.can == nil then
		local ok, info = false, nil
		if MelloUI.Retail and C_Texture and C_Texture.GetAtlasInfo then
			ok, info = pcall(C_Texture.GetAtlasInfo, "UI-HUD-CoolDownManager-Selected-yellow")
		end
		local loaded = C_AddOns and C_AddOns.IsAddOnLoaded
		local okA, art = false, false
		if ok and info == nil and loaded then
			okA, art = pcall(loaded, "MelloUI_ForeverArt")
		end
		local can = okA and art == true
		if not _G.IsLoggedIn() then
			return can
		end
		F.can = can
	end
	return F.can
end

function M.ForeverArt.Want()
	if not (M.isEnabled and M.ForeverArt.Can()) then
		return false
	end
	local ok, style = pcall(GetCVar, "nameplateStyle")
	return tonumber(ok and style or nil) ~= M.ForeverArt.CLASSIC
end

-- the plates' names in Forever's look (the cover, Plate.Form): the art wanted and the names above the bars
function M.ForeverArt.NameOn()
	return M.ForeverArt.Want() and Plate.Above()
end

-- a name cover centred and outlined (its face and size the game's, as copied)
function M.ForeverArt.NameLook(fs)
	pcall(fs.SetJustifyH, fs, "CENTER")
	local ok, file, size, flags = pcall(fs.GetFont, fs)
	if not ok or Secret(file) or type(file) ~= "string" or Secret(size) then
		return
	end
	flags = (not Secret(flags) and type(flags) == "string") and flags or ""
	if not flags:find("OUTLINE", 1, true) then
		MelloUI:SetFace(fs, file, size, flags ~= "" and (flags .. ",OUTLINE") or "OUTLINE")
	end
end

local function ArtShown(region)
	local ok, shown = pcall(region.IsShown, region)
	return ok and not Secret(shown) and shown == true
end

-- ours as the game's own shows now, the game's unseen meanwhile
function M.ForeverArt.Follow(region)
	local F = M.ForeverArt
	local ours = F.cover[region]
	if not ours then
		return
	end
	local want = F.Want() and ArtShown(region)
	ours:SetShown(want)
	if (F.faded[region] or false) ~= want then
		F.faded[region] = want or nil
		region:SetAlpha(want and 0 or 1)
	end
	local badge = F.badgeOf[region]
	if badge then
		badge.selected:SetShown(want)
	end
end

M.ForeverArt.OnShown = Perf.Shared("Show / Hide on a plate's background or target border (Forever's art)", function(region)
	M.ForeverArt.Follow(region)
end)

M.ForeverArt.OnTint = Perf.Shared("SetVertexColor on a plate's target border (Forever's art)", function(region, r, g, b)
	local ours = M.ForeverArt.cover[region]
	if ours and not (Secret(r) or Secret(g) or Secret(b)) then
		ours:SetVertexColor(r, g, b)
		local badge = M.ForeverArt.badgeOf[region]
		if badge then
			badge.selected:SetVertexColor(r, g, b)
		end
	end
end)

-- ours on a game texture of the plate (its frame, layer and sublevel), made once; `bg` the background the border
-- hangs from
function M.ForeverArt.Make(region, look, bg)
	local F = M.ForeverArt
	if F.cover[region] then
		return F.cover[region]
	end
	local okP, parent = pcall(region.GetParent, region)
	if not (okP and type(parent) == "table" and parent.CreateTexture) then
		return nil
	end
	local okL, layer, sub = pcall(region.GetDrawLayer, region)
	if not (okL and type(layer) == "string" and not Secret(layer)) then
		layer, sub = "BACKGROUND", 0
	end
	local ours = parent:CreateTexture(nil, layer, nil, Num(sub) or 0)
	ours:Hide()
	-- (on the plate's pixel grid, as the game rounds its own parts at the plate's making: v180/nameplatepixels)
	if ours.SetRoundLayoutToNearestPixel then
		pcall(ours.SetRoundLayoutToNearestPixel, ours, true)
	end
	ours:SetTexture(F.DIR .. look.file)
	ours:SetTexCoord(look.coords[1], look.coords[2], look.coords[3], look.coords[4])
	if look.at and bg then
		ours:SetPoint("TOPLEFT", bg, "TOPLEFT", look.at[1], look.at[2])
		ours:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", look.at[3], look.at[4])
	else
		ours:SetAllPoints(region)
	end
	F.cover[region] = ours
	for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
		hooksecurefunc(region, method, F.OnShown)
	end
	if look.tint then
		local okC, r, g, b = pcall(region.GetVertexColor, region)
		if okC then
			F.OnTint(region, r, g, b)
		end
		hooksecurefunc(region, "SetVertexColor", F.OnTint)
	end
	return ours
end

-- a plate added: its background and target border covered (made at its frame's first add)
function M.ForeverArt.Lay(plate)
	local F = M.ForeverArt
	if not (plate and F.Want()) then
		return
	end
	if plate.IsForbidden and plate:IsForbidden() then
		return
	end
	local uf = plate.UnitFrame
	local bars = uf and uf.HealthBarsContainer
	local bar = bars and bars.healthBar
	local bg, selected = bar and bar.bgTexture, bar and bar.selectedBorder
	if not (bg and selected) then
		return
	end
	if F.Make(bg, F.BG) then
		F.Follow(bg)
		if F.Make(selected, F.SELECTED, bg) then
			local badge = F.MakeBadge(uf, bar)
			if badge then
				F.badgeOf[selected] = badge
				local okC, r, g, b = pcall(selected.GetVertexColor, selected)
				if okC and not (Secret(r) or Secret(g) or Secret(b)) then
					badge.selected:SetVertexColor(r, g, b)
				end
			end
			F.Follow(selected)
		end
	end
	F.Level(uf)
end

-- a piece of Forever's art on a texture of ours, on the plate's pixel grid
function M.ForeverArt.Paint(tex, look)
	if tex.SetRoundLayoutToNearestPixel then
		pcall(tex.SetRoundLayoutToNearestPixel, tex, true)
	end
	tex:SetTexture(M.ForeverArt.DIR .. look.file)
	tex:SetTexCoord(look.coords[1], look.coords[2], look.coords[3], look.coords[4])
end

-- the level badge of a plate (Camelot's NameplateLevelFrame's place and parts), made once
function M.ForeverArt.MakeBadge(uf, bar)
	local F = M.ForeverArt
	if F.badge[uf] then
		return F.badge[uf]
	end
	local B = F.BADGE
	local f = CreateFrame("Frame", nil, uf)
	if f.SetRoundLayoutToNearestPixel then
		pcall(f.SetRoundLayoutToNearestPixel, f, true)
	end
	f:EnableMouse(false)
	local okL, level = pcall(bar.GetFrameLevel, bar)
	if okL and not Secret(level) and type(level) == "number" then
		f:SetFrameLevel(level + 5)
	end
	f:SetPoint("TOPLEFT", bar, "TOPRIGHT", B.gap, B.top)
	f:SetPoint("BOTTOMLEFT", bar, "BOTTOMRIGHT", B.gap, B.bottom)
	f:SetWidth(B.width)
	local plate = f:CreateTexture(nil, "BACKGROUND")
	plate:SetAllPoints(f)
	F.Paint(plate, F.LEVEL)
	-- (Camelot's SystemFont_NamePlateLevel where the client has it: a font object named only where it is defined)
	local font = "GameFontNormalSmall"
	for _, name in ipairs({ "SystemFont_NamePlateLevel", "SystemFont_NamePlate" }) do
		if rawget(_G, name) then
			font = name
			break
		end
	end
	local text = MelloUI.Widgets.Text(f, font)
	text:SetJustifyH("CENTER")
	text:SetJustifyV("MIDDLE")
	text:SetPoint("CENTER", plate, "CENTER", 0, 0)
	local selected = f:CreateTexture(nil, "OVERLAY")
	selected:SetPoint("TOPLEFT", f, "TOPLEFT", B.outline[1], B.outline[2])
	selected:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", B.outline[3], B.outline[4])
	F.Paint(selected, F.LEVEL_SELECTED)
	selected:Hide()
	local skull = f:CreateTexture(nil, "OVERLAY")
	skull:SetSize(B.skull, B.skull)
	skull:SetPoint("CENTER", plate, "CENTER", 0, 0)
	F.Paint(skull, F.SKULL)
	skull:Hide()
	f:Hide()
	local badge = { frame = f, text = text, selected = selected, skull = skull }
	F.badge[uf] = badge
	return badge
end

-- the colour of a level against yours (Camelot's NameplateLevelFrameMixin:GetDifficultyColor)
function M.ForeverArt.LevelColour(diff)
	local okR, range = pcall(C_QuestLog.GetTrivialRange)
	range = okR and Num(range) or 5
	local name
	if diff < -range then
		name = "TRIVIAL_DIFFICULTY_COLOR"
	elseif diff <= -3 then
		name = "EASY_DIFFICULTY_COLOR"
	elseif diff <= 2 then
		name = "FAIR_DIFFICULTY_COLOR"
	elseif diff <= 4 then
		name = "DIFFICULT_DIFFICULTY_COLOR"
	else
		name = "IMPOSSIBLE_DIFFICULTY_COLOR"
	end
	return rawget(_G, name)
end

-- a plate's badge as its unit is now (Camelot's CompactUnitFrame_UpdatePlayerLevelDiff)
function M.ForeverArt.Level(uf)
	local F = M.ForeverArt
	local badge = uf and F.badge[uf]
	if not badge then
		return
	end
	local unit = uf.unit
	local show = F.Want() and type(unit) == "string" and not Secret(unit) and not Plate.NameOnly(uf)
	if show and UnitIsGameObject then
		local okO, object = pcall(UnitIsGameObject, unit)
		show = not (okO and not Secret(object) and object)
	end
	if not show then
		badge.frame:Hide()
		return
	end
	local okL, level = pcall(UnitEffectiveLevel, unit)
	if not okL then
		badge.frame:Hide()
		return
	end
	local colour = rawget(_G, "UNIT_LEVEL_NON_ATTACKABLE") or rawget(_G, "HIGHLIGHT_FONT_COLOR")
	local plain = Num(level)
	if Secret(level) or not plain then
		-- (a secret level handed to the text as it is: no colour or skull told from it)
		badge.skull:Hide()
		pcall(badge.text.SetText, badge.text, level)
		badge.text:Show()
	else
		local okA, attack = pcall(UnitCanAttack, "player", unit)
		local okP, mine = pcall(UnitEffectiveLevel, "player")
		mine = okP and Num(mine) or nil
		if okA and not Secret(attack) and attack and mine then
			colour = F.LevelColour(plain - mine) or colour
		end
		badge.skull:SetShown(plain <= 0)
		badge.text:SetShown(plain > 0)
		badge.text:SetText(plain)
	end
	if colour and colour.GetRGB then
		badge.text:SetTextColor(colour:GetRGB())
	end
	badge.frame:Show()
end

-- every plate's badge as its unit is now (the player's level, a switch)
function M.ForeverArt.Levels()
	for uf in pairs(M.ForeverArt.badge) do
		M.ForeverArt.Level(uf)
	end
end

-- every plate's covers as wanted now (the module switched, the style changed)
function M.ForeverArt.All()
	local F = M.ForeverArt
	for region in pairs(F.cover) do
		F.Follow(region)
	end
	F.Levels()
	if F.Want() and C_NamePlate and C_NamePlate.GetNamePlates then
		for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
			F.Lay(plate)
		end
	end
end

--------------------------------------------------------------------------------
-- Events & lifecycle
--------------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
-- (the plate names' UNIT_NAME_UPDATE is registered on it while wanted: Plate.Listen)
Plate.frame = eventFrame
Perf.SetScript(eventFrame, "OnEvent", function(_, event, unit, power)
	-- (2.1.107) Cast Timer: a plate's cast timed from its start (a pushback too) to its end (heard only while a switch
	-- is on)
	if M.CastTime.HEARS[event] then
		if M.CastTime.STARTS[event] then
			M.CastTime.Start(unit)
		else
			M.CastTime.Stop(unit)
		end
		return
	end
	-- (2.1.83) Hide At Full Health: the unit's bar seen or unseen as its health is now (heard only while a switch is on)
	if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
		local uf = not Secret(unit) and type(unit) == "string" and M.FULL.units[unit] or nil
		if uf then
			M.FullAlpha(uf, unit, M.kindOf[uf])
		end
		return
	end
	if event == "NAME_PLATE_UNIT_ADDED" then
		local plate = C_NamePlate.GetNamePlateForUnit(unit)
		if Active() then
			StylePlate(plate)
		elseif M.HasLayout() and plate and not (plate.IsForbidden and plate:IsForbidden()) and plate.UnitFrame then
			-- (2.1.24) the parts' places kept after the game's own layout, Big CC off too
			HookUnitFrame(plate.UnitFrame)
			local kind = M.For(plate.UnitFrame)   -- (2.1.83: this plate's kind)
			if M.PartPlace("name", kind) then
				M:PlaceName(plate.UnitFrame)
			end
			if M.PartPlace("cc", kind) then
				AnchorCC(plate.UnitFrame)
			end
		end
		if M.HasLayout() and plate and plate.UnitFrame and not (plate.IsForbidden and plate:IsForbidden()) then
			-- (2.1.101; Wolvegrimm: a pet's hidden name back) the styled plates' name place came only from the layout
			-- hook, which a new frame's first unit never passes (its hooks are made at this add): its kind's checked here
			if Active() then
				M.KindCheck(plate.UnitFrame)
			end
			M.LayGameParts(plate.UnitFrame)
		end
		if QuestActive() then
			UpdateQuestIcon(plate)
		end
		if ThreatOn() then
			ThreatUnit(unit)
		end
		if Combo.on then
			Combo.Update()   -- (the target's plate may come after the target)
		end
		-- (retail: Forever's plate art over the game's, M.ForeverArt)
		M.ForeverArt.Lay(plate)
		-- (1.2.4: the mouseover highlight, MelloUI.FrameHover)
		if MelloUI.FrameHover then
			MelloUI.FrameHover.Plate(plate, unit)
		end
		-- (2.1.107, Cast Timer: a plate that comes in the middle of its unit's cast)
		if M.CastTime.listening then
			M.CastTime.Start(unit)
		end
		-- (the plate names: the one core plate-add path, after the game's driver
		-- and its post-hooks; last, so nothing above waits on it)
		Plate.Added(plate)
	elseif event == "NAME_PLATE_UNIT_REMOVED" then
		M.CastTime.Stop(unit)   -- (2.1.107: the frame goes to another unit)
		if MelloUI.FrameHover then
			MelloUI.FrameHover.PlateGone(unit)
		end
		local plate = C_NamePlate.GetNamePlateForUnit(unit)
		if plate and plate.UnitFrame and questIcons[plate.UnitFrame] then
			questIcons[plate.UnitFrame]:Hide()
		end
		if plate and plate.UnitFrame then
			M.FullOff(plate.UnitFrame)   -- (2.1.83: its bar seen again before the frame goes to another unit)
			M.kindOf[plate.UnitFrame] = nil   -- (2.1.83: the frame goes to another unit)
			HideThreat(plate.UnitFrame)
			if plate.UnitFrame == Combo.at then
				Combo.Detach()
			end
			-- (the plate names undone: its OnUnitCleared hook does it too, when
			-- the game's driver ran first and the frame is already put away)
			Plate.Cleared(plate.UnitFrame)
		end
	elseif event == "UNIT_LEVEL" then
		-- (retail's Forever look: the plate's level badge, M.ForeverArt)
		local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
		if ok and type(plate) == "table" and plate.UnitFrame then
			M.ForeverArt.Level(plate.UnitFrame)
		end
	elseif event == "PLAYER_LEVEL_UP" then
		M.ForeverArt.Levels()
	elseif event == "UNIT_POWER_FREQUENT" then
		-- (the player's; only a combo point change: energy ticks pass by)
		if Secret(power) or power == nil or power == "COMBO_POINTS" then
			Combo.Count(true)
		end
	elseif event == "PLAYER_TARGET_CHANGED" or event == "UPDATE_SHAPESHIFT_FORM" then
		Combo.Update()
	elseif event == "UNIT_THREAT_LIST_UPDATE" then
		-- (a plate's mob: that plate; the target's or a boss's plate has its
		-- own nameplateN event too)
		if not Secret(unit) and type(unit) == "string" and unit:sub(1, 9) == "nameplate" then
			ThreatUnit(unit)
		end
	elseif event == "UNIT_THREAT_SITUATION_UPDATE" or event == "PLAYER_REGEN_DISABLED" or event == "GROUP_ROSTER_UPDATE" then
		ThreatAll()
	elseif event == "PLAYER_REGEN_ENABLED" then
		HideAllThreat()
	elseif event == "UNIT_PET" then
		-- (2.1.102, With Your Pet: a pet called or sent away in a fight)
		if not Secret(unit) and unit == "player" then
			ThreatAll()
		end
	elseif event == "UNIT_NAME_UPDATE" then
		Plate.OnNameUpdate(unit)
	else
		ScheduleQuestRescan()
		if event == "PLAYER_ENTERING_WORLD" and Combo.on then
			Combo.Update()
		end
	end
end)

-- the combo points' events while the row is wanted at all (the option on, a
-- class with combo points): the target, the player's power (a unit event),
-- a druid's form; off: the row away
local COMBO_EVENTS = { "PLAYER_TARGET_CHANGED", "UPDATE_SHAPESHIFT_FORM" }
function Combo.Register(on)
	on = (on and Combo.Class()) and true or false
	if Combo.on == on then
		return
	end
	Combo.on = on
	for _, event in ipairs(COMBO_EVENTS) do
		if not on then
			eventFrame:UnregisterEvent(event)
		elseif event ~= "UPDATE_SHAPESHIFT_FORM" or Combo.Class() == "DRUID" then
			eventFrame:RegisterEvent(event)
		end
	end
	if on then
		eventFrame:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
	else
		eventFrame:UnregisterEvent("UNIT_POWER_FREQUENT")
		Combo.Detach()
	end
end

local function RegisterThreatEvents(register)
	for _, event in ipairs(THREAT_EVENTS) do
		if register then
			eventFrame:RegisterEvent(event)
		else
			eventFrame:UnregisterEvent(event)
		end
	end
	if not register then
		HideAllThreat()
	end
end

local function RegisterQuestEvents(register)
	for _, event in ipairs(QUEST_EVENTS) do
		if register then
			if event == "UNIT_QUEST_LOG_CHANGED" then
				eventFrame:RegisterUnitEvent(event, "player")
			else
				eventFrame:RegisterEvent(event)
			end
		else
			eventFrame:UnregisterEvent(event)
		end
	end
end

local function HideAllQuestIcons()
	if C_NamePlate and C_NamePlate.GetNamePlates then
		for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
			local unitFrame = plate and not (plate.IsForbidden and plate:IsForbidden()) and plate.UnitFrame
			if unitFrame and questIcons[unitFrame] then
				questIcons[unitFrame]:Hide()
			end
		end
	end
end

function M:OnInit(db)
	self.db = db
	-- (2.1.0) another addon took the quest icon over or gave it back (MelloUI.Overlaps): each plate's again
	MelloUI:On("overlap", function(job)
		if job == "nameplateQuest" and M.isEnabled and M.db and M.db.questIcon then
			UpdateAllQuestIcons()
		end
	end, "Nameplates: quest icon")
end

-- (0.19.8) switched on after the login's PLAYER_ENTERING_WORLD (Core's
-- start-up pass over the login's first frames): that event as it came
function M:OnLoginWorld(...)
	MelloUI:ReplayWorld(eventFrame, ...)
end

-- (2.1.39; the user, 2026-11-10: "Questie Icons on the nameplates should not enable by their own, disable them, we use
-- our own icons how they already are set in the Nameplate Preview") Questie's own quest icons over the plates
-- switched off once, while MelloUI's Quest Icon is on: its profile's nameplateEnabled, which Questie reads as each
-- plate comes (one already drawn goes with its plate). The one setting of another addon's MelloUI writes, at the
-- user's word, once: remembered (questieIconsOff), so a player who switches them on again in Questie keeps them
function M.QuestieIconsOff()
	local db = M.db
	local I = rawget(MelloUI, "Integrations")   -- (2.1.44: never while Questie's switch on the Addons page is off)
	if not (M.isEnabled and db and db.questIcon) or db.questieIconsOff or (I and not I.Use("Questie")) then
		return false
	end
	local Q = rawget(_G, "Questie")
	local qdb = type(Q) == "table" and rawget(Q, "db")
	local profile = type(qdb) == "table" and qdb.profile
	if type(profile) ~= "table" then
		return false
	end
	if profile.nameplateEnabled ~= false then
		profile.nameplateEnabled = false
	end
	db.questieIconsOff = true
	return true
end

function M:OnEnable(db)
	self.db = db
	M.FoldShow()   -- (2.1.52: a part hidden on the preview before is hidden by its own switch now)
	M.QuestieIconsOff()
	eventFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
	eventFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
	M.FullListen()   -- (2.1.83: Hide At Full Health's two events while a switch is on)
	M.CastTime.Listen()   -- (2.1.107: Cast Timer's cast events while a switch is on)
	-- (retail's Forever look: the plates' level badges, M.ForeverArt)
	if M.ForeverArt.Can() then
		eventFrame:RegisterEvent("UNIT_LEVEL")
		eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
	end
	RegisterQuestEvents(true)
	RegisterThreatEvents(ThreatOn())
	-- (the plate names: every plate shown now through the budget,
	-- UNIT_NAME_UPDATE as wanted)
	Plate.All()
	M.ForeverArt.All()
	if db.bigCC then
		ApplyAll()
	end
	if M.HasLayout() then
		M.LayShown(false)   -- (2.1.30: the plates shown before the module came on)
	end
	if db.questIcon then
		UpdateAllQuestIcons()
	end
	Combo.Register(db.comboPoints ~= false)
	if Combo.on then
		Combo.Update()   -- (no target at login: nothing made)
	end
end

-- (Kit.lua loads before this file, so its combat queue is always there:
-- audit 2026-09-24, a dead guard gone)
local function OutOfCombat(fn)
	MelloUI.Kit:WhenOutOfCombat(fn)
end

function M:OnDisable()
	-- (the names first: an error below must never leave a name hidden)
	Plate.Stop()
	M.FullListen(false)   -- (2.1.83: every bar Hide At Full Health holds seen again)
	M.CastTime.Listen(false)   -- (2.1.107: every cast timer let go)
	eventFrame:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
	eventFrame:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
	eventFrame:UnregisterEvent("UNIT_LEVEL")
	eventFrame:UnregisterEvent("PLAYER_LEVEL_UP")
	RegisterQuestEvents(false)
	RegisterThreatEvents(false)
	Combo.Register(false)
	OutOfCombat(RestoreAll)
	HideAllQuestIcons()
	M.ForeverArt.All()   -- (isEnabled is false: the game's own art back)
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	if key == "hover" then
		if MelloUI.FrameHover then
			MelloUI.FrameHover.Refresh()
		end
		return
	end
	-- (2.1.88: Class Coloured Player Names, either kind's switch: every plate's cover as it is wanted now)
	if key == "nameFormat" or key == "classNames" or key == "allyClassNames" then
		Plate.All()
		return
	end
	-- (2.1.53: either switch keeps the threat events; a threat colour picked: the plates coloured again)
	if key == "threatLine" or key == "threatColours" or key == "threatPet" or M.THREAT_KEYS[key] then
		RegisterThreatEvents(ThreatOn())
		if ThreatOn() then
			ThreatAll()
		end
		return
	end
	if key == "questIcon" or key == "questIconSize" then
		if db.questIcon then
			M.QuestieIconsOff()   -- (2.1.39: Questie's own plate icons off, once, as at the login)
			UpdateAllQuestIcons()
		else
			HideAllQuestIcons()
		end
		return
	end
	if key == "comboPoints" or key == "comboSize" or key == "comboX" or key == "comboY" then
		Combo.Register(db.comboPoints ~= false)
		Combo.Update()
		return
	end
	-- (2.1.83) a friendly kind's option or places: handled as the enemy's of the same name
	local base = M.BASE_KEY[key]
	local bkey = base and base[1] or key
	if bkey == "hideFull" then
		M.FullListen()
		M.LayShown(true)   -- (every shown plate's bar as its kind's switch says now)
		return
	end
	if bkey == "castTimer" then
		M.CastTime.Listen()   -- (2.1.107: the cast events as the switches say now, the plates casting timed or let go)
		return
	end
	if bkey == "healthTextSize" or bkey == "healthPercentBeside" or bkey == "healthPctSize" or bkey == "nameSize" then
		M.LayShown(true)   -- (2.1.70: every shown plate's numbers, a setting taken back the game's again)
		-- (2.1.72) the swing badge beside the percent, or back beside the level badge
		local sb = MelloUI.SwingBadge
		if sb and sb.Lay then
			sb.Lay()
		end
		return
	end
	if key == "swingSize" then
		-- (2.1.19) the swing badge laid again at its new size (Core/SwingBadge.lua)
		local sb = MelloUI.SwingBadge
		if sb and sb.Lay then
			sb.Lay()
		end
		return
	end
	if bkey == "parts" or bkey == "plateSize" or bkey == "plateWidth" or bkey == "plateHeight" or bkey == "castHeight" then
		-- (2.1.52: places written whole -- a profile's -- may hold a `show` of a part its own switch shows: folded
		-- into that switch; it writes the places again without it, and this pass runs once more for them)
		if key == "parts" then
			M.FoldShow()
		end
		-- (2.1.24, the Nameplate Designer) every plate's parts at their places again: the names, the CC icons, the
		-- game's own parts and the plate's size (stage 2), the quest icons, the combo points, the threat lines, the
		-- swing badge
		-- (2.1.29) each shown plate through the pass its layout runs and its name's
		M.LayShown(true)
		if db.questIcon then
			UpdateAllQuestIcons()
		end
		Combo.Update()
		if ThreatOn() then
			ThreatAll()
		end
		local sb = MelloUI.SwingBadge
		if sb and sb.Lay then
			sb.Lay()
		end
		return
	end
	if db.bigCC then
		OutOfCombat(ApplyAll)
	else
		OutOfCombat(RestoreAll)
	end
end

MelloUI:Profile("Nameplates", "events", eventFrame)
MelloUI:Profile("Nameplates", "quest icon rescan", UpdateAllQuestIcons)
MelloUI:Profile("Nameplates", "cc anchoring", AnchorCC)
MelloUI:Profile("Nameplates", "plate names", Plate.Seen)

-- What the plate names keep beside the game's frames (weak-keyed tables,
-- never keys on the frames), for the dumps (/npdump) and the tests: read only
M.kept = { nameBandOf = Plate.bandOf, nameMeasureOf = Plate.measureOf, nameMeasured = Plate.measured,
	nameShown = Plate.shown, nameCoverOf = Plate.coverOf, nameCoverOn = Plate.coverOn, nameHidden = Plate.hidden,
	plateSlotAt = Plate.slotAt, nameHide = Plate.HIDE }

--------------------------------------------------------------------------------
-- The configurator's stage (one look stage G, the user's yes to np-audit.md,
-- point 2: "an enemy-plate stage that picks but never drags", chips Normal |
-- Your target; nameplates_looks.jpg's A, the flat stage): the 'nameplate'
-- wide kind of Core/ConfigPreview.lua, the Nameplates designer's Enemies. A
-- sample of the game's enemy plate laid as the game lays it (Blizzard_
-- NamePlateUnitFrame.lua UpdateAnchors: the bar's ground -2, 3 / 6, -6 round
-- the bar, the target's border -1, 1 / -3, 3 round the ground, the level
-- badge 5 right of the bar, the CC list 5 right of it; the name above the bar
-- in the setup's style) with MelloUI's parts on it as this module and Auras
-- lay them, from the saved settings now: the CC icon above the name and the
-- debuff row (ComputeOffset's sum), the quest icon left of the bar, the name's
-- soft band, the threat line along the bar's bottom and the combo points on
-- its top edge (your target), your debuffs over the name. The module off: the
-- game's own plate (no part of ours, the CC icon small at the game's place).
-- Every part is picked, never moved (`drag = false`: each place is the game's
-- or a slider). Made with the page, never at login; no unit is read (the
-- names, the level, the icons and the numbers are made up).
--------------------------------------------------------------------------------

do
	local CP = MelloUI.ConfigPreview
	local Fin = MelloUI.Safe.Finite
	local Stage = {
		NAME = "Defias Pillager", LEVEL = "17",
		CC = "Interface\\Icons\\Ability_Sap",
		WEAPON = "Interface\\Icons\\INV_Sword_04",   -- (2.1.19: the swing badge's weapon)
		-- (2.1.24, stage 2) the enemy's buffs, its cast (the spell, how far along), the parts' sizes as the game makes them
		BUFFS = { "Interface\\Icons\\Ability_Warrior_BattleShout", "Interface\\Icons\\Spell_Frost_FrostArmor02" },
		CAST_ICON = "Interface\\Icons\\Spell_Shadow_ShadowBolt", CAST_NAME = "Shadow Bolt", CAST_FILL = 0.6,
		CAST_TIME = "1.2",   -- (2.1.107: Cast Timer's sample, the seconds left of a 3 s cast at CAST_FILL)
		RAID = 22, BUFF = 18, BUFF_GAP = 5,
		ELITE = 20, ELITE_ATLAS = "nameplates-icon-elite-gold",   -- (2.1.29: the game's ClassificationFrame, its elite icon)
		SWING_FILL = 0.6,   -- (2.1.20: how far its ring is filled -- SwingBadge.SampleFill)
		-- (2.1.70) the game's health numbers: the made-up number, the percent (the fill's), the game's height for them
		HP_NUM = "385", HP_PCT = "72%", HP_H = 10,
		-- (2.1.19: the numbers coloured by the time left, as the plates' rows -- Rupture's under 5 s, red)
		DEBUFFS = { { "Interface\\Icons\\Ability_Rogue_Garrote", "12", 12 }, { "Interface\\Icons\\Ability_Rogue_Rupture", "4", 4 } },
		-- the game's (NamePlateConstants; the fallbacks its values on this client)
		PLATE_W = 190, INSET = 12, BAR_H = 12, AURA = 25, LEVEL_W = 15, LEVEL_GAP = 5, CC_GAP = 5,
		BG = { -2, 3, 6, -6 }, BORDER = { -1, 1, -3, 3 },
		FILL = 0.72, THREAT_FILL = 0.55, LIT = 3, SPACING = 2, PAD = 6, QUEST_GAP = 2,
		HOSTILE = { reaction = 2, fraction = 0.72, area = "nameplates" },   -- (Bar Textures' sample: plain values)
		STATES = { { key = "normal", label = "Normal" }, { key = "target", label = "Your target" } },
		-- (2.1.83; the user: "we need a preview window for friendly npc and friendly player nameplates") the friendly
		-- kinds' samples: a guard and a made-up player, their bars in the friendly reaction's colour. The parts of the
		-- enemy's sample that no friendly plate has (the threat line, the combo points, the CC icon, the quest icon,
		-- your debuffs, its buffs, the elite icon, the swing badge) stay hidden on them
		KIND = {
			npc = { name = "Stormwind Guard", level = "30", sample = { reaction = 5, fraction = 0.72, area = "nameplates" },
				castName = "Holy Light", castIcon = "Interface\\Icons\\Spell_Holy_HolyBolt" },
			ally = { name = "Lina Brightwater", level = "17", class = "PRIEST",   -- (2.1.88: its class, for its name's colour)
				sample = { reaction = 5, fraction = 0.72, area = "nameplates" },
				castName = "Flash Heal", castIcon = "Interface\\Icons\\Spell_Holy_FlashHeal" },
		},
		MEDAL_MAX = 44,   -- the Party Markers medallion on the friendly player's sample, at most this large
		TEXT = { off = "The Nameplates switch is off: the game's own plate, none of MelloUI's parts on it.",
			pick = "Click a part to pick it; its settings open beside it." },
		parts = nil,   -- (the part list, made once)
	}
	Stage.ROOM_TOP = 34    -- the state chips' row
	Stage.ROOM_BOTTOM = 22 -- the caption's

	function Stage.Const(key, fallback)
		local c = rawget(_G, "NamePlateConstants")
		return (type(c) == "table" and Num(c[key])) or fallback
	end

	function Stage.Text(parent, font, layer)
		local t = parent:CreateFontString(nil, layer or "OVERLAY")
		local obj = rawget(_G, font)
		t:SetFontObject(type(obj) == "table" and obj or GameFontHighlightSmall)
		return t
	end

	-- (2.1.19) the colour a number of seconds left takes on the plates' rows: Anim:TimeLeftColours' steps, plain here
	-- (the sample's made-up times)
	function Stage.TimeColour(seconds)
		local m = MelloUI.Meaning
		if not seconds then
			return nil
		end
		return (seconds < 5 and m.cooldownSoon) or (seconds < 60 and m.cooldownSeconds)
			or (seconds < 3600 and m.cooldownMinutes) or m.cooldownHours
	end

	function Stage.Icon(parent, file, layer)
		local t = parent:CreateTexture(nil, layer or "ARTWORK")
		t:SetTexture(file)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		return t
	end

	function Stage.Main(stage, pick)
		local f = CreateFrame("Frame", nil, stage.holder)
		f:SetSize(240, 120)
		f:EnableMouse(false)
		f.stage = stage   -- (2.1.24: Stage.Again repaints it while a home is unread)
		f.kind = Stage.KIND[pick] and pick or "enemy"   -- (2.1.83: the kind of plate this sample is)
		local who = Stage.KIND[f.kind]
		f.bar = CreateFrame("Frame", nil, f)
		f.bar:SetFrameLevel(f:GetFrameLevel() + 2)
		f.bg = f.bar:CreateTexture(nil, "BACKGROUND")
		f.bg:SetAtlas("UI-HUD-CoolDownManager-Bar-BG")
		f.fill = f.bar:CreateTexture(nil, "ARTWORK")
		f.fill:SetPoint("TOPLEFT", f.bar, "TOPLEFT")
		f.fill:SetPoint("BOTTOMLEFT", f.bar, "BOTTOMLEFT")
		f.deselected = f.bar:CreateTexture(nil, "OVERLAY")
		f.deselected:SetAtlas("ui-hud-nameplates-deselected-overlay")
		f.deselected:SetPoint("TOPLEFT", f.bar, "TOPLEFT", 0, 1)
		f.deselected:SetPoint("BOTTOMRIGHT", f.bar, "BOTTOMRIGHT", 0, -1)
		f.border = f.bar:CreateTexture(nil, "OVERLAY", nil, 1)
		f.border:SetAtlas("UI-HUD-Nameplates-Selected")
		local b, o = Stage.BG, Stage.BORDER
		f.bg:SetPoint("TOPLEFT", f.bar, "TOPLEFT", b[1], b[2])
		f.bg:SetPoint("BOTTOMRIGHT", f.bar, "BOTTOMRIGHT", b[3], b[4])
		f.border:SetPoint("TOPLEFT", f.bg, "TOPLEFT", o[1], o[2])
		f.border:SetPoint("BOTTOMRIGHT", f.bg, "BOTTOMRIGHT", o[3], o[4])
		local c = rawget(_G, "NAMEPLATE_BORDER_TARGET_COLOR")
		if type(c) == "table" and c.r then
			f.border:SetVertexColor(c.r, c.g, c.b)
		end
		f.level = f.bar:CreateTexture(nil, "ARTWORK")
		f.level:SetAtlas("ui-hud-nameplates-levelindicator")
		f.levelText = Stage.Text(f.bar, "SystemFont_NamePlateLevel")
		f.levelText:SetPoint("CENTER", f.level, "CENTER")
		f.levelText:SetText(who and who.level or Stage.LEVEL)
		-- (the threat line: its look as ThreatLine makes it, gold while safe)
		f.threat = CreateFrame("StatusBar", nil, f.bar)
		f.threat:SetFrameLevel(f.bar:GetFrameLevel() + 5)
		f.threat:SetStatusBarTexture(WHITE)
		f.threat:SetMinMaxValues(0, 1)
		f.threat:SetValue(Stage.THREAT_FILL)
		f.threat:SetHeight(THREAT_H)
		f.threat:SetPoint("BOTTOMLEFT", f.bar, "BOTTOMLEFT")
		f.threat:SetPoint("BOTTOMRIGHT", f.bar, "BOTTOMRIGHT")
		local tbg = f.threat:CreateTexture(nil, "BACKGROUND")
		tbg:SetAllPoints(f.threat)
		tbg:SetTexture(WHITE)
		W.Paint(tbg, "innerPanel", "vertex", 0.85)
		local edge = f.threat:CreateTexture(nil, "BORDER")
		edge:SetTexture(WHITE)
		edge:SetPoint("BOTTOMLEFT", f.threat, "TOPLEFT")
		edge:SetPoint("BOTTOMRIGHT", f.threat, "TOPRIGHT")
		edge:SetHeight(1)
		W.Paint(edge, "mainWindow", "vertex", 1)
		-- (the combo points: the rogue's sockets, three lit)
		f.combo = Combo.Build(Combo.ART.ROGUE, f.bar)
		f.combo:SetPoint("CENTER", f.bar, "TOP", 0, 0)
		local level = f.bar:GetFrameLevel() + Combo.LEVEL
		f.combo:SetFrameLevel(level)
		for i = 1, Combo.N do
			f.combo.lit[i]:SetFrameLevel(level + 1)
			f.combo.point[i]:SetFrameLevel(level + 2)
			f.combo.glow[i]:SetFrameLevel(level + 3)
			f.combo.lit[i]:SetValue(Stage.LIT)
			f.combo.point[i]:SetValue(Stage.LIT)
			f.combo.glow[i]:SetValue(Stage.LIT)
		end
		-- (the parts over the bar: the quest icon's layer, as GetQuestIcon's)
		f.top = CreateFrame("Frame", nil, f)
		f.top:SetAllPoints(f)
		f.top:SetFrameLevel(f.bar:GetFrameLevel() + 5)
		f.quest = f.top:CreateTexture(nil, "OVERLAY")
		MelloUI.Widgets.Icon(f.quest, QUEST_ICON.kill)   -- (the stage's enemy: a mob to slay)
		f.quest:SetPoint("RIGHT", f.bar, "LEFT", -Stage.QUEST_GAP, 0)
		f.name = Stage.Text(f.top, "SystemFont_NamePlate")
		local name = W.Tr(who and who.name or Stage.NAME)
		f.name:SetText(name)
		Plate.LOOK.alpha = MelloUI.Shade.TEXT.alpha
		f.band = MelloUI.Shade:Band(f.top, Plate.LOOK)
		if f.band then
			-- (2.1.19) on a measure of the text, as the live plates' band (Plate.Make): the name's box spans the bar now
			f.measure = MelloUI.Shade:Measure(f.top, f.name, Plate.POINT, Plate.MEASURE)
			if f.measure then
				MelloUI.Shade:MeasureText(f.measure, name)
			end
			f.band:Anchor(f.measure or f.name, Plate.PAD_X, Plate.PAD_Y)
		end
		f.debuffs = CreateFrame("Frame", nil, f.top)
		f.debuffs.icons, f.debuffs.times = {}, {}
		for i, d in ipairs(Stage.DEBUFFS) do
			f.debuffs.icons[i] = Stage.Icon(f.debuffs, d[1])
			local t = Stage.Text(f.debuffs, "NumberFontNormalSmall")
			t:SetPoint("BOTTOMRIGHT", f.debuffs.icons[i], "BOTTOMRIGHT", 1, 0)
			t:SetText(d[2])
			f.debuffs.times[i] = t
		end
		f.cc = Stage.Icon(f.top, Stage.CC)
		-- (2.1.83) the friendly player's sample: Party Markers' class medallion over the name, as its own sample draws it
		if f.kind == "ally" then
			local pm = MelloUI:GetModule("PartyMarkers")
			if pm and pm.SampleMake then
				f.medallion = pm.SampleMake(f.top)
				f.medalRing = f.medallion.ring
			end
		end
		-- (2.1.24, the Nameplate Designer's stage 2) the game's own parts: the raid marker left of the bar, its buffs
		-- left of that, the cast bar under the bar (an icon, its fill, the spell's name)
		f.raid = f.top:CreateTexture(nil, "OVERLAY")
		f.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8")
		-- (2.1.29) the elite icon left of the raid marker's room, as the game hangs it
		f.elite = f.top:CreateTexture(nil, "OVERLAY")
		f.elite:SetAtlas(Stage.ELITE_ATLAS)
		f.buffs = CreateFrame("Frame", nil, f.top)
		f.buffs.icons = {}
		for i, file in ipairs(Stage.BUFFS) do
			f.buffs.icons[i] = Stage.Icon(f.buffs, file)
		end
		f.cast = CreateFrame("StatusBar", nil, f.bar)
		local castFill = f.cast:CreateTexture(nil, "ARTWORK")
		castFill:SetTexture(WHITE)
		W.Paint(castFill, "selectedTrim", "vertex", 1)
		f.cast:SetStatusBarTexture(castFill)
		f.cast:SetMinMaxValues(0, 1)
		f.cast:SetValue(Stage.CAST_FILL)
		local cbg = f.cast:CreateTexture(nil, "BACKGROUND")
		cbg:SetAllPoints(f.cast)
		cbg:SetTexture(WHITE)
		W.Paint(cbg, "innerPanel", "vertex", 0.9)
		f.castIcon = f.cast:CreateTexture(nil, "ARTWORK", nil, 1)
		f.castIcon:SetTexture(who and who.castIcon or Stage.CAST_ICON)
		f.castText = Stage.Text(f.cast, "SystemFont_NamePlateCastBar")
		f.castText:SetText(W.Tr(who and who.castName or Stage.CAST_NAME))
		-- (2.1.107) Cast Timer's sample: the seconds left, at the bar's right end as on the live plates (M.CastTime)
		f.castTime = Stage.Text(f.cast, M.CastTime.FONT)
		f.castTime:SetText(Stage.CAST_TIME)
		-- (2.1.53) the game's cast bar container, for the game's own layout (M.GameCast); laid each paint
		f.castBox = CreateFrame("Frame", nil, f.bar)
		f.castBox:EnableMouse(false)
		-- (2.1.19) the swing badge right of the level box, as Core/SwingBadge.lua lays it on your target's plate
		local sb = MelloUI.SwingBadge
		f.swing = MelloUI.Widgets.RoundIcon(f.top, (sb and sb.T and sb.T.badge) or 24, nil)
		f.swing:EnableMouse(false)
		f.swing:SetKit(MelloUI.Widgets.KitFor("unitframes"))
		f.swing:SetIcon(Stage.WEAPON)
		-- (2.1.70; the user: "make it so that people can move, enable and disable the Nameplate Text on the preview")
		-- the game's health numbers on a frame of their own, round the number: the part's region (dragged, sized, faded
		-- when hidden); the percent hangs on the number or beside the bar and fades with it; the game's single text
		-- (the number or the percent shown alone) laid as the live plates', never shown here
		f.hp = CreateFrame("Frame", nil, f.top)
		f.hp:EnableMouse(false)
		f.hpNum = Stage.Text(f.hp, "SystemFont_NamePlate")
		f.hpOne = Stage.Text(f.hp, "SystemFont_NamePlate")
		f.hpOne:SetText("")
		-- (2.1.72; Wolvegrimm: "move them separately") the percent a part of its own: its frame round it, the region
		f.hpP = CreateFrame("Frame", nil, f.top)
		f.hpP:EnableMouse(false)
		f.hpPct = Stage.Text(f.hpP, "SystemFont_NamePlate")
		f.hpPct:SetText(Stage.HP_PCT)
		-- (2.1.72, Name Size) the name's own height, for Name Size's 0
		local _, nameH = f.name:GetFont()
		f.nameH = Fin(nameH)
		return f
	end

	-- (2.1.70) the health numbers as the live plates lay them before a place (M.LayHealthText): what the game shows of
	-- them (both while it shows neither: what showing the part switches on), Health Text Size and (2.1.72) Percent Size,
	-- the game's anchors or Percent Beside The Bar's; each part's frame round its text (its home read off it; a place
	-- laid by Stage.Places, then Stage.HealthRelate)
	function Stage.LayHealth(f, db, ours)
		local num, pct = M.HealthBits()
		local size = ours and math.floor((Num(M.Opt("healthTextSize", f.kind, db)) or 0) + 0.5) or 0
		local psize = ours and math.floor((Num(M.Opt("healthPctSize", f.kind, db)) or 0) + 0.5) or 0
		local h = size > 0 and size or SetupOption("healthBarFontHeight", Stage.HP_H)
		f.hpNum:SetText(num and Stage.HP_NUM or Stage.HP_PCT)
		local both = num and pct and true or false
		f.hpPct:SetShown(both)
		f.hpP:SetShown(both)
		for _, t in ipairs({ f.hpNum, f.hpPct, f.hpOne }) do
			if t.SetTextHeight then   -- (the game's call on the live plates' numbers: the sample's the same)
				t:SetTextHeight((t == f.hpPct and psize > 0) and psize or h)
			end
		end
		local beside = ours and M.Opt("healthPercentBeside", f.kind, db) == true
		f.hp.beside = beside
		GameTextHome(f.bar, f.hpOne, f.hpNum, f.hpPct)
		if beside then
			f.hpOne:ClearAllPoints()
			f.hpOne:SetPoint("CENTER", f.bar, "CENTER", 0, 0)
			f.hpNum:ClearAllPoints()
			f.hpNum:SetPoint("CENTER", f.bar, "CENTER", 0, 0)
			f.hpPct:ClearAllPoints()
			f.hpPct:SetPoint("LEFT", M.PartPlace("level") and f.bar or f.level, "RIGHT", 3, 0)
		end
		f.hp:ClearAllPoints()
		f.hp:SetPoint("TOPLEFT", f.hpNum, "TOPLEFT")
		f.hp:SetPoint("BOTTOMRIGHT", f.hpNum, "BOTTOMRIGHT")
		f.hpP:ClearAllPoints()
		f.hpP:SetPoint("TOPLEFT", f.hpPct, "TOPLEFT")
		f.hpP:SetPoint("BOTTOMRIGHT", f.hpPct, "BOTTOMRIGHT")
	end

	-- a part's frame laid on its place (Stage.Places): the frame its text's size, the text on it
	local function OnFrame(frame, text, also)
		local w = Fin(text:GetStringWidth()) or 20
		local h = Fin(text:GetStringHeight()) or Stage.HP_H
		frame:SetSize(math.max(1, w), math.max(1, h))
		text:ClearAllPoints()
		text:SetPoint("CENTER", frame, "CENTER", 0, 0)
		if also then
			also:ClearAllPoints()
			also:SetPoint("CENTER", frame, "CENTER", 0, 0)
		end
	end

	-- (2.1.70, 2.1.72) the numbers after every part is on its place -- the live plates' layout (M.LayHealthText): the
	-- number (and the single text) on its frame while placed, else on the percent's spot at the bar's right once the
	-- percent has a place of its own; the percent on its frame while placed, else right of a placed number (unless
	-- beside the bar)
	function Stage.HealthRelate(f)
		local place = not f.noPlaces and f.hp:IsShown() and M.PartPlace("healthtext")
		local pplace = not f.noPlaces and f.hpP:IsShown() and M.PartPlace("healthpct")
		if place then
			OnFrame(f.hp, f.hpNum, f.hpOne)
		elseif pplace and not f.hp.beside then
			local p, rp, x, y = M.TextSpot()
			f.hpNum:ClearAllPoints()
			f.hpNum:SetPoint(p, f.bar, rp, x, y)
		end
		if pplace then
			OnFrame(f.hpP, f.hpPct)
		elseif place and not f.hp.beside then
			f.hpPct:ClearAllPoints()
			f.hpPct:SetPoint("LEFT", f.hpNum, "RIGHT", 2, 0)
		end
	end

	-- the saved table the rows write (a module never switched on has no db)
	function Stage.DB(name)
		return MelloUI:GetModuleDB(name) or Stage.EMPTY
	end
	Stage.EMPTY = {}

	-- a module running (its switch on and enabled)
	function Stage.Running(name)
		local m = MelloUI.modules and MelloUI.modules[name]
		return m ~= nil and m.isEnabled and true or false
	end

	-- (2.1.83) a sample painted as its kind: M.kind is the sample's for the pass (the places' and sizes' readers follow
	-- it) and what it was after it, also when the paint raises
	function Stage.Paint(f, pick, values, ctx)
		local was = M.kind
		M.kind = f.kind or "enemy"
		local ok, err = pcall(Stage.PaintKind, f, pick, values, ctx)
		M.kind = was
		if not ok then
			error(err, 0)
		end
	end

	function Stage.PaintKind(f)
		local db = Stage.DB("Nameplates")
		local ours = Stage.Running("Nameplates")
		local kind = f.kind or "enemy"
		local enemy = kind == "enemy"
		local who = Stage.KIND[kind]
		-- (2.1.24, the user's pick A: the preview shows everything at once -- your target's parts too, no chips)
		local target = true
		local barW = Stage.Const("NAME_PLATE_WIDTH", Stage.PLATE_W) - 2 * Stage.Const("HORIZONTAL_INSET", Stage.INSET)
		local barH = SetupOption("healthBarHeight", Stage.BAR_H)
		-- (2.1.24, stage 2) Own Plate Size: the whole plate's width (the bar and the level badge's room), its height
		if ours and M.Opt("plateSize", kind, db) == true then
			barW = math.max(10, (Num(M.Opt("plateWidth", kind, db)) or barW)
				- (M.PartPlace("level") and 0 or Stage.LEVEL_GAP + Stage.LEVEL_W))
			barH = Num(M.Opt("plateHeight", kind, db)) or barH
		end
		-- the health bar as Bar Textures answers for the plates (its fill and colour while it works on them; the
		-- game's own atlas otherwise), a hostile NPC's reaction colour
		local bt = MelloUI:GetModule("BarTextures")
		local file, active
		if bt and bt.PreviewTexture then
			file, active = bt.PreviewTexture("nameplates")
		end
		if file then
			f.fill:SetTexture(file)
		else
			f.fill:SetAtlas("UI-HUD-CoolDownManager-Bar")
		end
		local r, g, b
		local sample = who and who.sample or Stage.HOSTILE   -- (2.1.83: a friendly kind's bar in the friendly colour)
		if active and bt.PreviewHealthColor then
			r, g, b = bt.PreviewHealthColor(nil, sample)
		end
		if not r then
			r, g, b = MelloUI.Colours.Reaction(sample.reaction)
		end
		if r then
			f.fill:SetVertexColor(r, g, b)
		end
		f.fill:SetWidth(barW * Stage.FILL)
		f.border:SetShown(target)
		f.deselected:SetShown(not target)
		f.level:SetSize(Stage.LEVEL_W, Stage.LEVEL_W)
		f.level:ClearAllPoints()
		f.level:SetPoint("LEFT", f.bar, "RIGHT", Stage.LEVEL_GAP, 0)
		-- the combo points (your target, the option on) at their offsets: the name lifted over them
		local s = barH * (Num(db.comboSize) or 90) / 100
		local combo = enemy and ours and target and db.comboPoints ~= false
		local cx, cy = Num(db.comboX) or 0, Num(db.comboY) or 0
		if combo then
			f.combo:ClearAllPoints()
			f.combo:SetPoint("CENTER", f.bar, "TOP", cx, cy)
			Combo.Lay(f.combo, s)
		end
		f.combo:SetShown(combo)
		local lift = combo and Combo.NameLift(s, cy) or 0
		-- (2.1.19) the swing badge (your target, a swing badge in use: the Swing Timers' or the Personal Display's) right
		-- of the level box at its size
		-- (scaled whole, as the plate's badge is: SB.Attach's SetScale -- sized instead, its rim and weapon stayed at the
		-- made size inside a bigger box; the user's shot, 2026-11-08)
		local sb = MelloUI.SwingBadge
		local swing = enemy and ours and target and sb and sb.Active and sb.Active() ~= nil and true or false
		local k = (sb and sb.PlateScale and sb.PlateScale()) or 1
		local gap = (sb and sb.T and sb.T.badgeGap) or 4
		local badge = ((sb and sb.T and sb.T.badge) or 24) * k
		f.swing:SetShown(swing)
		if swing then
			f.swing:SetScale(k)
			MelloUI.Widgets.RoundIconRefit(f.swing)
			if sb.SampleFill then
				sb.SampleFill(f.swing, Stage.SWING_FILL)   -- (2.1.20: its ring as a fight's, filled part of the way)
			end
			f.swing:ClearAllPoints()
			-- (in its own units: the plate's gap, scaled with it; 2.1.72: past the percent while it stands beside the
			-- bar, as on your target's plate -- Core/SwingBadge.lua, NP:BesideAnchor)
			local pctBeside = ours and M.Opt("healthPercentBeside", kind, db) == true and not M.PartPlace("healthpct")
			f.swing:SetPoint("LEFT", pctBeside and f.hpPct or f.level, "RIGHT", gap, 0)
		end
		local swingW = swing and (gap * k + badge) or 0
		f.threat:SetShown(enemy and ours and target and db.threatLine ~= false)
		f.threat:ClearAllPoints()   -- (2.1.24: its own place each paint -- a designer place lays it after)
		f.threat:SetPoint("BOTTOMLEFT", f.bar, "BOTTOMLEFT")
		f.threat:SetPoint("BOTTOMRIGHT", f.bar, "BOTTOMRIGHT")
		-- the name, in the setup's style (LayGameName's), and its soft band
		local styles = rawget(_G, "NamePlateConstants")
		styles = type(styles) == "table" and styles.NAME_ANCHOR_STYLES
		local y = SetupOption("healthBarToNameAboveSpacing", 2) + lift
		f.name:ClearAllPoints()
		if styles and SetupOption("unitNameAnchorStyle", -1) == styles.CenteredAboveHealthBar then
			f.name:SetJustifyH("CENTER")
			f.name:SetPoint("BOTTOM", f.bar, "TOP", 0, y)
		else
			local opts = rawget(_G, "NamePlateSetupOptions")
			local j = type(opts) == "table" and opts.nameJustificationWhenAboveHealthBar
			f.name:SetJustifyH((j == "CENTER" or j == "RIGHT") and j or "LEFT")
			f.name:SetPoint("BOTTOMLEFT", f.bar, "TOPLEFT", 0, y)
			-- (2.1.19; the user, 2026-11-08: centred in game, not here) its right end as the game's (LayGameName's
			-- :772-788): the level box's right while it shows, else the bar's (the sample has no health text) -- only
			-- its text wide, Camelot's CENTER justification had nothing to centre across
			if f.level:IsShown() then
				f.name:SetPoint("RIGHT", f.level, "RIGHT", 0, 0)
			else
				f.name:SetPoint("RIGHT", f.bar, "RIGHT", 0, 0)
			end
		end
		if f.band then
			f.band:SetShown(ours and Plate.Shade())
		end
		-- (2.1.72) Name Size on the sample's name and its measure (the band behind it), as M.LayNameSize on a plate's
		local nsize = ours and math.floor((Num(M.Opt("nameSize", kind, db)) or 0) + 0.5) or 0
		local nh = nsize > 0 and nsize or f.nameH
		if nh and f.name.SetTextHeight then
			f.name:SetTextHeight(nh)
			if f.measure and f.measure.SetTextHeight then
				f.measure:SetTextHeight(nh)
			end
		end
		-- (2.1.88) Class Coloured Player Names on a player's sample (the friendly player's: the enemy's sample is a
		-- mob): its name in its class colour while its kind's switch is on, as its plate's; else its own colour back
		do
			local shown = Stage.KIND[kind]
			local nr, ng, nb
			if ours and shown and shown.class and M.Opt("classNames", kind, db) == true then
				nr, ng, nb = MelloUI.Colours.Class(shown.class)
			end
			if nr and not f.nameOwn then
				f.nameOwn = { f.name:GetTextColor() }
			end
			if nr then
				f.name:SetTextColor(nr, ng, nb)
			elseif f.nameOwn then
				f.name:SetTextColor(f.nameOwn[1], f.nameOwn[2], f.nameOwn[3])
			end
		end
		local nameH = Fin(f.name:GetStringHeight()) or 12
		-- your debuffs (Auras' row: its size; the game's row: the game's) over the name, their numbers while a
		-- timer draws them (Auras' own, or Cooldown Timers on the game's)
		local auras = Stage.DB("Auras")
		local mine = Stage.Running("Auras") and auras.nameplates ~= false
		local size = mine and (Num(auras.nameplateSize) or 20) or Stage.AURA
		local timers = mine or (Stage.Running("CooldownText") and Stage.DB("CooldownText").nameplates ~= false)
		local row = f.debuffs
		row:SetShown(enemy)   -- (2.1.83: your debuffs stand on enemies)
		row:ClearAllPoints()
		row:SetPoint("BOTTOMLEFT", f.bar, "TOPLEFT", 0, y + nameH + Stage.SPACING)
		row:SetSize(#row.icons * (size + Stage.SPACING), size)
		for i, icon in ipairs(row.icons) do
			icon:SetSize(size, size)
			icon:ClearAllPoints()
			icon:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", (i - 1) * (size + Stage.SPACING), 0)
			row.times[i]:SetShown(timers)
			-- (2.1.19) Auras' row: the numbers by the time left (the cooldown timers' colours, the plate's own
			-- curve's steps); the game's row: its own white
			local c = mine and Stage.TimeColour(Stage.DEBUFFS[i][3]) or nil
			if c then
				row.times[i]:SetTextColor(c[1], c[2], c[3])
			else
				W.Paint(row.times[i], "text", "text")
			end
		end
		-- the CC icon: above the name and the debuff row (ComputeOffset's sum), else small at the game's place
		local big = enemy and ours and db.bigCC ~= false
		local cc = big and (Num(db.ccSize) or 45) or Stage.AURA
		f.cc:SetSize(cc, cc)
		f.cc:SetShown(enemy)   -- (2.1.83: the CC icon is the enemies')
		f.cc:ClearAllPoints()
		local above
		if big then
			above = nameH + 2 + Stage.AURA + 2 + (Num(db.ccGap) or 4) + lift
			f.cc:SetPoint("BOTTOM", f.bar, "TOP", 0, above)
			above = above + cc
		else
			f.cc:SetPoint("LEFT", f.bar, "RIGHT", Stage.LEVEL_GAP + Stage.LEVEL_W + swingW + Stage.CC_GAP, 0)
			above = y + nameH + Stage.SPACING + (enemy and size or 0)
		end
		-- (2.1.83) the friendly player's medallion over the name, by Party Markers' own settings
		if f.medallion then
			local pm = MelloUI:GetModule("PartyMarkers")
			if pm and pm.SamplePaint then
				above = math.max(above, y + nameH + pm.SamplePaint(f.medallion, f.name, Stage.MEDAL_MAX))
			end
		end
		-- (2.1.24, stage 2) the raid marker left of the bar, its buffs left of that, the cast bar under the bar, as the
		-- game lays them
		f.raid:SetSize(Stage.RAID, Stage.RAID)
		f.raid:ClearAllPoints()
		f.raid:SetPoint("RIGHT", f.bar, "LEFT", 0, 0)
		local bs = Stage.BUFF
		f.buffs:SetSize(#f.buffs.icons * (bs + Stage.SPACING) - Stage.SPACING, bs)
		for i, icon in ipairs(f.buffs.icons) do
			icon:SetSize(bs, bs)
			icon:ClearAllPoints()
			icon:SetPoint("LEFT", f.buffs, "LEFT", (i - 1) * (bs + Stage.SPACING), 0)
		end
		-- (2.1.29) the elite icon where the game's chain lays it with the raid marker at home (left of the marker's
		-- room on the bar), the buffs left of it -- the live plates' rule while the marker is moved (BarHome)
		f.elite:SetSize(Stage.ELITE, Stage.ELITE)
		f.elite:SetShown(enemy)   -- (2.1.83: the elite icon and its buffs on the enemy's sample)
		f.buffs:SetShown(enemy)
		f.elite:ClearAllPoints()
		f.elite:SetPoint("RIGHT", f.bar, "LEFT", -Stage.RAID, 0)
		f.buffs:ClearAllPoints()
		f.buffs:SetPoint("RIGHT", f.elite, "LEFT", -Stage.BUFF_GAP, 0)
		-- (2.1.53; the user: "how it looks in the preview should reflect how it looks in game") the cast bar by the live
		-- plates' own two paths: MelloUI's layout while it is MelloUI's to lay (M.LayCast; its place laid in
		-- Stage.Places), else the game's on its container under the bar -- the bar's width and the level badge's room
		if ours and M.OwnCast(db, kind) then
			M.LayCast(f.cast, f.castIcon, f.castText, f.bar, nil, M.CastHeight(kind), barW)
		else
			local castGap = SetupOption("castBarToHealthBarSpacing", 2)
			local room = M.PartPlace("level") and 0 or Stage.LEVEL_GAP + Stage.LEVEL_W
			f.castBox:ClearAllPoints()
			f.castBox:SetPoint("TOPLEFT", f.bar, "BOTTOMLEFT", 0, -castGap)
			f.castBox:SetPoint("TOPRIGHT", f.bar, "BOTTOMRIGHT", room, -castGap)
			f.castBox:SetHeight(M.GameCastRoom())
			M.GameCast(f.cast, f.castIcon, f.castText, f.castBox, nil)
		end
		-- (2.1.107) Cast Timer's sample while this kind's switch is on, placed as the live plates' (M.CastTime.Place)
		M.CastTime.Place(f.castTime, f.cast, (ours and M.OwnCast(db, kind)) or M.CastTime.GameInside())
		f.castTime:SetShown(M.Opt("castTimer", kind, db) == true)
		-- the quest icon (the option on), left of the bar (of the raid marker's room, as the live plates')
		local quest = enemy and ours and db.questIcon ~= false
		local qs = Num(db.questIconSize) or 22
		f.quest:SetSize(qs, qs)
		f.quest:SetShown(quest)
		f.quest:ClearAllPoints()
		f.quest:SetPoint("RIGHT", f.raid, "LEFT", -Stage.QUEST_GAP, 0)
		Stage.LayHealth(f, db, ours)   -- (2.1.70: the game's health numbers)
		-- the sample's own size round what shows (the stage fits it), the bar placed in it
		local left = Stage.PAD + (quest and qs + Stage.QUEST_GAP or 0) + 2
		local right = Stage.PAD + Stage.LEVEL_GAP + Stage.LEVEL_W + swingW + ((big or not enemy) and 0 or Stage.CC_GAP + cc)
		local bottom = Stage.PAD - Stage.BG[4] - Stage.BORDER[4]
		local top = Stage.PAD + math.max(above, (barH / 2) + (combo and (s / 2 + cy) or 0), (big or not quest) and 0 or qs / 2,
			swing and badge / 2 or 0)
		f.bar:SetSize(barW, barH)
		f.bar:ClearAllPoints()
		f.bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", left, bottom)
		f:SetSize(left + barW + right, bottom + barH + top)
		-- (2.1.71; the user, 2026-11-22: "our nameplates in the nameplate preview dont match the actual nameplate look
		-- depending on the selected theme or modifications") the look the live plates wear: Dark Mode's shade on the
		-- bar's backing (its own call, as on a plate's), and a look's dress laid again on the sample as it is now (the
		-- Nameplate Kit's frame set painting: its CP.OnDress puts `dressLay` on the sample)
		local dm = MelloUI:GetModule("DarkMode")
		if dm and dm.PreviewShade then
			dm.PreviewShade("nameplates", f.bg)
		end
		f.barH = barH
		if f.dressLay then
			f.dressLay(f)
		end
		if Stage.Places(f, k, left, right, top, bottom, barW, barH) then
			Stage.Again(f)
		end
	end

	-- (2.1.24, the Nameplate Designer) the homes read off the parts as laid now (their own places: each centre on the
	-- bar's), then the places the designer gave them laid (none while the stage reads homes: f.noPlaces) and the sample
	-- grown round wherever they stand. true while a home could not be read yet (the sample not laid out)
	function Stage.Places(f, k, left, right, top, bottom, barW, barH)
		local unread = false
		local homes = Stage.HomesOf(f.kind)   -- (2.1.83: each kind's sample its own homes)
		for key, field in pairs(Stage.MOVES) do
			local r = f[field]
			if r and r:IsShown() then
				local x, y, w, h = Stage.Rect(f, r)
				if x then
					local home = homes[key] or {}
					home.point, home.x, home.y = "CENTER", math.floor(x + 0.5), math.floor(y + 0.5)
					local side = Stage.SIZE_OF[key]
					home.size = side and math.floor((side == "h" and h or w) + 0.5) or nil
					homes[key] = home
				else
					unread = true
				end
			end
		end
		if f.levelScaled then
			f.levelScaled = nil
			f.levelText:SetTextScale(1)   -- (its own size again; a sized badge sets it below)
		end
		for key, field in pairs(Stage.MOVES) do
			local place, r = (not f.noPlaces) and M.PartPlace(key), f[field]
			if place and r and r:IsShown() then
				M.LayPart(r, f.bar, place, key == "swing" and k or 1)
				local size = Num(place.size)
				if key == "name" then
					local point = type(place.point) == "string" and place.point or "CENTER"
					r:SetJustifyH(point:find("LEFT") and "LEFT" or (point:find("RIGHT") and "RIGHT") or "CENTER")
				elseif (key == "level" or key == "raid" or key == "elite") and size then
					r:SetSize(size, size)
					-- (2.1.108) the level's number grows with its badge, as on a plate (the level frame's scale there)
					if key == "level" and f.levelText and f.levelText.SetTextScale then
						f.levelText:SetTextScale(size / M.GAME_PARTS.level[2])
						f.levelScaled = true
					end
				elseif key == "cast" then
					-- (2.1.53: the live plates' one path; its height Cast Bar Height's)
					M.LayCast(r, f.castIcon, f.castText, f.bar, place, M.CastHeight(f.kind), barW)
				elseif key == "threat" then
					r:SetWidth(barW)
				end
			end
		end
		Stage.HealthRelate(f)   -- (2.1.70, 2.1.72: the numbers after every part is on its place)
		for _, field in pairs(Stage.BOUNDS) do
			local r = f[field]
			if r and r:IsShown() then
				local x, y, w, h = Stage.Rect(f, r)
				if x then
					left = math.max(left, Stage.PAD - (x - w / 2 + barW / 2))
					right = math.max(right, Stage.PAD + (x + w / 2 - barW / 2))
					top = math.max(top, Stage.PAD + (y + h / 2 - barH / 2))
					bottom = math.max(bottom, Stage.PAD - (y - h / 2 + barH / 2))
				end
			end
		end
		f.bar:ClearAllPoints()
		f.bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", left, bottom)
		f:SetSize(left + barW + right, bottom + barH + top)
		return unread
	end

	-- a home not read yet: the stage painted again on the next frame, a few times at most (Unit Frames' UFS.Again)
	Stage.retry = setmetatable({}, { __mode = "k" })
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

	-- the room under the state chips, over the caption
	function Stage.Room(stage)
		local w, h = Fin(stage:GetWidth()) or 0, Fin(stage:GetHeight()) or 0
		-- (the caption under the stage in the configurator's left column, layout C: no room for it inside)
		local bottom = stage.opts and stage.opts.captionBelow and 8 or Stage.ROOM_BOTTOM
		return 8, Stage.ROOM_TOP, w - 16, h - Stage.ROOM_TOP - bottom
	end

	-- the parts; one that does not show (its option off, the module off) takes no click (a hidden region keeps its
	-- rect). (2.1.24, the Nameplate Designer, the user's picks C A A B) the ones in Stage.MOVES dragged, put on a spot,
	-- sized and shown or hidden: their places are the module's (M.PartPlace), laid on the live plates alike; the rest
	-- picked, never moved, until the designer's next stage (docs/plans/nameplate-designer.md)
	-- (stage 2: the game's own parts too -- the level badge, the raid marker, the debuff and buff rows, the cast bar --
	-- and the combo points and the threat line; the health bar's size is Own Plate Size's)
	-- (2.1.70: the game's health numbers too)
	Stage.MOVES = { name = "name", cc = "cc", quest = "quest", swing = "swing", level = "level", raid = "raid",
		debuffs = "debuffs", buffs = "buffs", cast = "cast", combo = "combo", threat = "threat", elite = "elite",
		healthtext = "hp", healthpct = "hpP" }   -- (2.1.72: the percent its own part)
	-- what the sample grows round: the parts, the cast bar's icon (beside its bar, or under it in the game's layout),
	-- (2.1.70) the health numbers' percent (beside the number or the bar) and (2.1.71) a look's dress round the bar
	-- (the Nameplate Kit's painting: its place, `dressBox`, while laid)
	Stage.BOUNDS = { "castIcon", "hpPct", "dressBox", "medallion" }   -- (2.1.83: the friendly player's medallion)
	for _, field in pairs(Stage.MOVES) do
		Stage.BOUNDS[#Stage.BOUNDS + 1] = field
	end
	Stage.SIZES = { cc = { min = 16, max = 80, step = 1 }, quest = { min = 10, max = 48, step = 1 },
		level = { min = 8, max = 40, step = 1 }, raid = { min = 8, max = 48, step = 1 }, cast = { min = 4, max = 30, step = 1 },
		elite = { min = 8, max = 48, step = 1 }, healthtext = { min = 6, max = 24, step = 1 },
		healthpct = { min = 6, max = 24, step = 1 }, name = { min = 6, max = 24, step = 1 } }   -- (2.1.72)
	-- which side of a part its size is (its home's): the width of the icons, the cast bar's and the numbers' height
	Stage.SIZE_OF = { cc = "w", quest = "w", level = "w", raid = "w", cast = "h", elite = "w", healthtext = "h",
		healthpct = "h", name = "h" }   -- (2.1.72: the percent's and the name's height)
	Stage.homes = {}   -- [kind] = { [part] = its home on that kind's sample }
	function Stage.HomesOf(kind)
		kind = kind or "enemy"
		local homes = Stage.homes[kind]
		if not homes then
			homes = {}
			Stage.homes[kind] = homes
		end
		return homes
	end

	-- (2.1.83: `kind`, the sample's -- its places, its sizes and its homes)
	function Stage.Part(key, label, field, text, kind)
		kind = kind or "enemy"
		local part = { key = key, label = label, drag = false, text = text,
			region = function(f)
				local r = f[field]
				return r and r:IsShown() and r or nil
			end }
		if Stage.MOVES[key] then
			-- (2.1.52: no Show row and no Hide for a part its module's own switch shows -- M.PART_SHOW)
			part.drag, part.hide, part.size = nil, not M.PART_SHOW[key] and true or nil, Stage.SIZES[key]
			-- (2.1.52; the configurator pass, 2026-11-14: two Size sliders on the CC icon and on the Quest icon) a size
			-- that is an option of the module's (M.PART_SIZE) has that option's own row on the part's tab: the preview
			-- makes no second one (the wheel on the preview sizes it all the same)
			part.sizeRow = M.PART_SIZE[key] and true or nil
			part.box = function(f)
				return f.bar
			end
			part.store = { get = function()
				local place = M.PartPlace(key, kind)
				if not place then
					return nil
				end
				local t = {}
				for k, v in pairs(place) do
					t[k] = v
				end
				local sizeKey = M.PART_SIZE[key]
				if sizeKey then
					local db = Stage.DB("Nameplates")
					local homes = Stage.HomesOf(kind)
					-- (2.1.53: Cast Bar Height's 0 is the game's height: its home's)
					local v = Num(db[M.KindKey(sizeKey, kind)])
					t.size = (v and v > 0) and v or (homes[key] and homes[key].size)
				end
				return t
			end, set = function(_, t)
				M.SetPartPlace(key, t, kind)
			end }
			part.home = function()
				return Stage.HomesOf(kind)[key]
			end
			part.homeLabel = "Its own place"
		end
		return part
	end

	-- (2.1.83) a friendly kind's parts: what the game's friendly plate has, each the kind's own; the friendly player's
	-- with Party Markers' medallion and its role ring (picked, never dragged: their own Size and Gap)
	Stage.kindParts = {}
	function Stage.Parts(pick)
		local kind = Stage.KIND[pick] and pick or nil
		if kind then
			local list = Stage.kindParts[kind]
			if not list then
				list = {
					Stage.Part("name", "Name", "name", true, kind),
					Stage.Part("health", "Health bar", "bg", nil, kind),
					Stage.Part("healthtext", "Health number", "hp", nil, kind),
					Stage.Part("healthpct", "Health percent", "hpP", nil, kind),
					Stage.Part("cast", "Cast bar", "cast", nil, kind),
					Stage.Part("raid", "Raid marker", "raid", nil, kind),
					Stage.Part("level", "Level badge", "level", nil, kind),
				}
				if kind == "ally" then
					list[#list + 1] = Stage.Part("role", "Role ring", "medalRing", nil, kind)
					list[#list + 1] = Stage.Part("medallion", "Medallion", "medallion", nil, kind)
				end
				Stage.kindParts[kind] = list
			end
			return list
		end
		if not Stage.parts then
			Stage.parts = {
				Stage.Part("name", "Name", "name", true),
				Stage.Part("health", "Health bar", "bg"),
				Stage.Part("healthtext", "Health number", "hp"),   -- (2.1.70: the game's health numbers)
				Stage.Part("healthpct", "Health percent", "hpP"),   -- (2.1.72: the percent its own part)
				Stage.Part("threat", "Threat line", "threat"),
				Stage.Part("combo", "Combo points", "combo"),
				Stage.Part("cc", "CC icon", "cc"),
				Stage.Part("quest", "Quest icon", "quest"),
				Stage.Part("debuffs", "Your debuffs", "debuffs"),
				Stage.Part("swing", "Swing badge", "swing"),   -- (2.1.19)
				-- (2.1.24, stage 2: the game's own parts)
				Stage.Part("cast", "Cast bar", "cast"),
				Stage.Part("buffs", "Its buffs", "buffs"),
				Stage.Part("raid", "Raid marker", "raid"),
				Stage.Part("elite", "Elite icon", "elite"),   -- (2.1.29)
				Stage.Part("level", "Level badge", "level"),
			}
		end
		return Stage.parts
	end

	-- (2.1.24) a region's centre and size in the sample's units against the bar's centre, or nil while unread
	function Stage.Rect(f, r)
		local okR, rx, ry = pcall(r.GetCenter, r)
		local okB, bx, by = pcall(f.bar.GetCenter, f.bar)
		local okS, w, h = pcall(r.GetSize, r)
		rx, ry, bx, by, w, h = Fin(rx), Fin(ry), Fin(bx), Fin(by), Fin(w), Fin(h)
		if not (okR and okB and okS and rx and ry and bx and by and w and h) then
			return nil
		end
		local k = (Fin(r:GetEffectiveScale()) or 1) / (Fin(f.bar:GetEffectiveScale()) or 1)
		return rx * k - bx, ry * k - by, w * k, h * k
	end

	-- (2.1.24, the user's pick A) every two parts on one spot outlined: one frame round each, made the first time
	Stage.clash = {}
	function Stage.Refresh(stage)
		local f = stage and stage.main
		if not (f and f.bar) then
			return
		end
		local list = {}
		for _, part in ipairs(Stage.Parts(f.kind)) do
			local r = (part.key ~= "health" and part.key ~= "threat" and part.key ~= "combo" and part.key ~= "role")
				and part.region(f) or nil
			local place = Stage.MOVES[part.key] and M.PartPlace(part.key, f.kind)
			if r and not (place and place.show == false) then
				local x, y, w, h = Stage.Rect(f, r)
				if x then
					list[#list + 1] = { r = r, l = x - w / 2, rt = x + w / 2, b = y - h / 2, t = y + h / 2 }
				end
			end
		end
		local hit = {}
		for i = 1, #list do
			for j = i + 1, #list do
				local a, b = list[i], list[j]
				if a.l < b.rt - 0.5 and b.l < a.rt - 0.5 and a.b < b.t - 0.5 and b.b < a.t - 0.5 then
					hit[a.r], hit[b.r] = true, true
				end
			end
		end
		local c = MelloUI.Meaning.partClash
		for r, frame in pairs(Stage.clash) do
			frame:SetShown(hit[r] == true)
		end
		for r in pairs(hit) do
			local frame = Stage.clash[r]
			if not frame then
				frame = CreateFrame("Frame", nil, f.top)
				frame:SetFrameLevel(f.top:GetFrameLevel() + 20)
				frame:SetPoint("TOPLEFT", r, "TOPLEFT", -2, 2)
				frame:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 2, -2)
				for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
					{ "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false } }) do
					local t = frame:CreateTexture(nil, "OVERLAY")
					t:SetTexture(WHITE)
					t:SetVertexColor(c[1], c[2], c[3])
					t:SetPoint(side[1], frame, side[1])
					t:SetPoint(side[2], frame, side[2])
					if side[3] then
						t:SetHeight(1)
					else
						t:SetWidth(1)
					end
				end
				Stage.clash[r] = frame
			end
			frame:Show()
		end
	end

	function Stage.Empty()
		return not Stage.Running("Nameplates") and Stage.TEXT.off or nil
	end

	if CP and CP.Register then
		CP.Register("nameplate", {
			place = "wide", height = 230, maxScale = 1.5,
			-- (2.1.83: a sample a kind of plate -- the enemy's, a friendly NPC's, a friendly player's)
			picks = { enemy = true, npc = true, ally = true }, first = "enemy",
			watch = { Nameplates = true, Auras = true, CooldownText = true, BarTextures = true, UIModifications = true,
				PartyMarkers = true,   -- (2.1.83: the friendly player's medallion)
				Tweaks = true,   -- (Tweaks: Text Shade, the band behind the name -- 2026-10-16)
				SwingTimers = true, PersonalDisplay = true,   -- (2.1.19: the swing badge's hosts)
				DarkMode = true },   -- (2.1.71: its shade on the bar's backing)
			-- (2.1.24, the user's pick A: everything at once -- no Normal / Your target chips; parts dragged now: the
			-- engine's own caption; the overlaps outlined after each paint)
			Main = Stage.Main, Paint = Stage.Paint, Room = Stage.Room, parts = Stage.Parts, Empty = Stage.Empty,
			Refresh = Stage.Refresh,
		})
	end
	M.Stage = Stage
end
