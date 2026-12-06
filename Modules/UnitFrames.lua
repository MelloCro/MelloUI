--------------------------------------------------------------------------------
-- MelloUI - Unit Frames
--
-- Layout tweaks for the player, target and focus frames:
--   * names centred above the health bar
--   * transparent name band (the reaction coloured strip behind target names)
--   * no red combat flash / status glow around the frames
--   * adjustable frame art opacity
--   (the player frame's Fade Out Of Combat, 0.14.0, is the Fader's since
--   0.17.0: Core/Fader.lua and Modules/Fader.lua, its settings carried over)
--   * (one-look D5, 2026-10-15) the party members' level on the name line,
--     the soft name band behind the player's, pet's, target of target's and
--     party's names, Level Up and XP Gain (Tweaks' since one look C13b), the frames' parts for the frame
--     effects (M:PartsOf / M:CoverOf / M:RingOf) and the Reminder widget's
--     anchor (M:ReminderAnchor) -- moved here from the Unit Frames Kit
--     (UnitFramePanel), which fills its painted ring, orb and stand-in
--     dressing in through M:SetSkinHooks
--   * the party and raid frames' names in the chosen form under a cover
--
-- Combined with Dark Mode, Bar Textures (class / reaction health colour) and
-- Bar Text this gives the flat "RougeUI" look.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("UnitFrames")
local hooksecurefunc = Perf.hooksecurefunc
-- (0.17.0) a write back onto a game region, counted for /melloperf
local WriteBack = MelloUI.Perf.WriteBack or function() end
local Shared = Perf.Shared or function(_, fn) return fn end
-- MelloUI.Safe (Core.lua): secret values asked for first
local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number

local M = MelloUI:RegisterModule("UnitFrames", {
	title = "Unit Frames",
	slash = "player",   -- (0.21.3: /mello player level; from the Unit Frames Kit since one-look D5)
	desc = "Centred names, a clear name band and no combat flash for player, target and focus; the party's levels and the names' soft bands.",
	icon = "Interface\\Icons\\INV_Misc_GroupLooking",
	flavour = "Player, target and focus, centred and calm.",
	group = "Frames and bars", navOrder = 1,
	-- (2.1.6: the Unit Frames area's switch -- MelloUI.Area, Core.lua's Areas: off, nothing of MelloUI's on these frames)
	tweak = { label = "Unit Frames", desc = "MelloUI on the unit frames: yours, your target's, focus's and pet's, with everything on them (values, portraits, buffs, incoming heals, effects). Off: the game's own frames, untouched.", order = 5 },
	-- (one look C13, the user's yes to the audit's drops, 2026-10-15: the names
	-- centred and the target's and focus's name band transparent while this
	-- module is on, the frame art at its full opacity -- MelloUI's choices,
	-- no rows; Core.lua's MERGES drops the old keys)
	keep = { "savedToT" },   -- (the player's own value of the game's Target of Target setting: MelloUI:HoldCVar's note)
	defaults = {
		targetOfTarget = true,
		nameFormat = "both",   -- set by UI Modifications' "Show Names As" (one setting for every name)
		hideCombatGlow = true,
		hideStatusGlow = true,
		hidePvPBadge = true,
		hideHealNumbers = false,
		nameFont = "shared",
		frames = true,
		partyFlip = false,
		druidForms = true,
		detachTargetCast = false,
	},
	options = {
		-- (2026-10-20, the user: the game's frames as they are, in the set's borders, one picture each; the Frames section)
		{ type = "toggle", key = "frames", name = "MelloUI Frames",
		  desc = "The unit frames in MelloUI's look: a gold portrait ring, a level badge and gold-lined borders. Off: the game's own art." },
		-- (2.1.13; the user, 2026-11-07: "we are missing the unitframe of target of target in every single theme") M.ToTChanged
		{ type = "toggle", key = "targetOfTarget", name = "Target of Target",
		  desc = "Shows who your target is targeting, under the target frame, and who your focus is targeting, under the focus frame. This is the game's own Target of Target setting. A change here takes effect after a /reload." },
		-- (1.2.4; the user, 2026-10-26: "to have the option to flip the party frames horizontally, i like to have them
		-- on the right side of the screen and not the left side") Party.Flip
		{ type = "toggle", key = "partyFlip", name = "Flip Horizontally",
		  desc = "Mirrors the party frames for a party on the right of the screen: portraits on the right." },
		-- (2.1.61; a player: "could we also have rage & energy bar on the player unit frames with numbers?", the user's
		-- pick A of druid_bars_sketch: one row, split in two) Modules/UnitFramesOwn.lua's Forms
		{ type = "toggle", key = "druidForms", name = "Druid Forms",
		  search = "druid form forms shapeshift cat bear mana energy rage",
		  desc = "For a druid: one more row under your power bar, split in two, shows the two powers it does not show right now. Energy and rage in caster form, mana and rage in cat form, mana and energy in bear form. Their numbers follow Bar Values." },
		-- (2.1.95; the user, 2026-11-28: "an option to detach the target cast bar and move it freely") MelloUI.TargetCast,
		-- Modules/CastBars.lua: MelloUI's own bar for the target's casts, moved in Edit Layout
		{ type = "toggle", key = "detachTargetCast", name = "Detach Cast Bar",
		  search = "target cast bar castbar detach move free spell bar",
		  desc = "Your target's cast bar on its own, away from the target frame. Move it in Edit Layout (Target Cast Bar)." },
		{ type = "header", name = "Names" },
		{ type = "dropdown", key = "nameFont", name = "Name Font", values = MelloUI.FontFaces,
		  desc = "The font of names on the unit frames and party portraits. Shared: the interface font." },
		{ type = "header", name = "Glows" },
		{ type = "toggle", key = "hideCombatGlow", name = "Hide Combat Flash",
		  desc = "Hides the threat glow on the unit frames. Off: a soft halo round each frame's own shape while it has threat, amber when close to pulling, red while holding the enemy." },
		{ type = "toggle", key = "hideStatusGlow", name = "Hide Status Glow",
		  desc = "Hides the resting and combat glow around your portrait, and your pet's attack glow." },
		-- (the user, 2026-10-09: "remove that awfull diamond icon and its border
		-- and background from the frames": the game's honour badge while
		-- flagged for PvP)
		{ type = "toggle", key = "hidePvPBadge", name = "Hide PvP Badge",
		  desc = "Hides the PvP badge beside the portraits." },
		-- (1.2.4; the user, 2026-10-28: "we are currently lacking the option to hide the incoming heals numbers on my
		-- own Player Unitframe") HealNumbers below
		{ type = "toggle", key = "hideHealNumbers", name = "Hide Heal Numbers",
		  desc = "Your portrait no longer shows the green numbers of the heals you take. Damage, misses and mana gains still show." },
		{ type = "header", name = "Frame Art" },
		-- (one-look D5: the two below moved from the Unit Frames Kit, keys and
		-- rows kept -- Core.lua's MERGES carries a saved "off"; no header row
		-- of their own: in the schema they sit under Frame Art, on the page
		-- each has its one row, Core/ConfigLayout.lua)
	},
})

-- (fr-17) the player frame on the screen -- MelloUI's own while it stands in (MelloUI.Units, Modules/UnitFramesOwn.lua),
-- else the game's -- its name and level, and the game's update hooks through it; a world without that file (a test's
-- chosen files): the game's frame and a plain hook. On the module: its main chunk takes no new local
function M.ScreenPlayer()
	local U = MelloUI.Units
	return U and U.Player() or _G.PlayerFrame
end
function M.ScreenPlayerName()
	local U = MelloUI.Units
	return U and U.PlayerName() or _G.PlayerName
end
function M.ScreenPlayerLevel()
	local U = MelloUI.Units
	return U and U.PlayerLevel() or _G.PlayerLevelText
end
-- (fr-17 stage 2) the target frame on the screen and its target of target -- MelloUI's own while they stand in
-- (Modules/UnitFramesTarget.lua), else the game's
function M.ScreenTarget()
	local U = MelloUI.Units
	return U and U.Target() or rawget(_G, "TargetFrame")
end
function M.ScreenToT()
	local U = MelloUI.Units
	return U and U.TargetToT() or rawget(_G, "TargetFrameToT")
end
-- (fr-17 stage 3) the focus frame on the screen and its focus target (the same file), else the game's
function M.ScreenFocus()
	local U = MelloUI.Units
	return U and U.Focus() or rawget(_G, "FocusFrame")
end
function M.ScreenFocusToT()
	local U = MelloUI.Units
	return U and U.FocusToT() or rawget(_G, "FocusFrameToT")
end
-- (fr-17 stage 4) the pet frame on the screen and its parts by the game's global names (Modules/UnitFramesPet.lua), else
-- the game's
function M.ScreenPet()
	local U = MelloUI.Units
	return U and U.Pet() or rawget(_G, "PetFrame")
end
local PET_GLOBALS = { texture = "PetFrameTexture", portrait = "PetPortrait", name = "PetName", health = "PetFrameHealthBar",
	mana = "PetFrameManaBar", healthMask = "PetFrameHealthBarMask", flash = "PetFrameFlash", attack = "PetAttackModeTexture" }
function M.PetPart(key)
	local U = MelloUI.Units
	if U and U.PetPart then
		return U.PetPart(key)
	end
	return rawget(_G, PET_GLOBALS[key])
end
-- (the frames of ours that stand in, besides the player's: the target's and the focus's kinds, the pet's -- each
-- started and stopped with the module)
local function OwnKinds()
	local U = MelloUI.Units
	return U and { U.T, U.F, U.PetKind } or {}
end
function M.UnitsHook(fname, fn)
	local U = MelloUI.Units
	if U then
		U.Hook(fname, fn)
	elseif type(rawget(_G, fname)) == "function" then
		hooksecurefunc(fname, fn)
	end
end

--------------------------------------------------------------------------------
-- The name's form (user, 2026-09-22): after the game has set a frame's name
-- (UnitFrame_Update for the player, target, focus, pet and target-of-target
-- frames), the text is set again in the chosen form; the party and raid
-- frames' names (one-look D5) wear it on a cover of ours (Compact, below).
-- Nameplates are the Nameplates module's (their compact frames are skipped
-- here). Post-hooks only.
--------------------------------------------------------------------------------

local function IsNamePlateFrame(frame)
	local options = frame.optionTable
	if options and (options == NamePlateEnemyFrameOptions or options == NamePlateFriendlyFrameOptions or options == NamePlatePlayerFrameOptions) then
		return true
	end
	local parent = frame.GetParent and frame:GetParent()
	local name = parent and parent.GetName and parent:GetName()
	return type(name) == "string" and name:sub(1, 9) == "NamePlate"
end

-- The form the names are put in, or nil while the game's own text stands
-- ("both", the default: the full name; or the module off)
local function NameMode()
	local db = M.isEnabled and M.db
	local mode = db and db.nameFormat or "both"
	if mode == "both" then
		return nil
	end
	return mode
end

-- The target of target's name (0.17.0; the user's FPS in combat,
-- docs/plans/fps-portrait-fix.md): its frame runs UnitFrame_Update on EVERY
-- frame (its OnUpdate), so a form written on the game's name was undone by
-- the game each frame and written again here, a text laid out twice a
-- frame. There a COVER of ours shows the form: a string on the name's rect,
-- in its font and colour (copied when the game changes them), the game's
-- name hidden under it by its alpha, which the game never sets. Its text is
-- set only when it changes; the game's own writes land on its hidden name.
-- Back to the full name (or the module off): the cover hidden, the game's
-- name shown again. (One-look D5: the party and raid frames' names wear one
-- too, Compact below; there the game's name is parked, not faded.)
-- Keyed by the frame AND by its name region (two kinds of keys, no clash):
-- the name's hooks find the cover by the name (a parked name's parent is
-- our holder, not its frame)
local nameCovers = setmetatable({}, { __mode = "k" })   -- [frame] / [name] = { fs, text, park, home, parked }
-- (the party and raid frames' names: its fields further down, used only when
-- called -- the functions above them run after the whole file has loaded)
local Compact = {}

local function EveryFrame(frame)
	return frame.frameType == "TargetofTarget"
end

local function CopyNameLook(name)
	local c = name and nameCovers[name]
	if not c then
		return
	end
	-- (one-look D6: the shared cover's copy, Core/Shade.lua -- the font, the
	-- justify (the raid frames' Legacy layout justifies the name left, the
	-- others centre it: the game sets it in its frame setup only), the
	-- shadow, its last colour handed back -- then the name's colour, kept by
	-- the cover so a Font Style copy hands it back too)
	MelloUI.Shade:CoverFont(c.fs)
	local okC, r, g, b, a = pcall(name.GetTextColor, name)
	if okC and type(r) == "number" and type(g) == "number" and type(b) == "number" then
		MelloUI.Shade:CoverColour(c.fs, r, g, b, type(a) == "number" and a or 1)
	end
end

local function NameCover(frame)
	local c = nameCovers[frame]
	if c then
		return c
	end
	local name = frame.name
	-- (a party or raid frame's cover on its frame: its name gets parked in a
	-- holder of ours)
	local compact = Compact.Is(frame)
	local parent = compact and frame or (name.GetParent and name:GetParent() or frame)
	-- (one-look D6: the one cover maker, Shade:Cover -- the name's rect, draw
	-- layer and sublevel, font, justify and shadow, no wrap; its colour set
	-- with SetTextColor, the unit frames' names'. A compact frame's is made
	-- hidden: shown only once the game's name is parked, Compact.Park --
	-- never the form over a full name still seen)
	local fs = MelloUI.Shade:Cover(parent, name, { hidden = compact, textColour = true })
	if not fs then
		return nil
	end
	c = { fs = fs, text = nil }
	nameCovers[frame] = c
	nameCovers[name] = c
	CopyNameLook(name)
	hooksecurefunc(name, "SetTextColor", CopyNameLook)
	hooksecurefunc(name, "SetFontObject", CopyNameLook)
	hooksecurefunc(name, "SetFont", CopyNameLook)
	-- (set in the game's frame setup only, CompactUnitFrame.lua's
	-- DefaultCompactUnitFrameSetup / its mini frame's: never per update)
	hooksecurefunc(name, "SetJustifyH", CopyNameLook)
	return c
end

-- the form on a per-frame name's cover (text set only when it changed)
local function CoverName(frame, unit, mode)
	local c = NameCover(frame)
	if not c then
		return
	end
	local text = MelloUI:UnitNameAs(unit, mode)
	-- (asked for secret first: a secret text cannot be compared, set as it is)
	local secret = Secret(text)
	if not secret and text == nil then
		return
	end
	if secret or c.text ~= text then
		c.text = not secret and text or nil
		c.fs:SetText(text)
	end
	local okA, a = pcall(frame.name.GetAlpha, frame.name)
	if not c.fs:IsShown() or not okA or Secret(a) or a ~= 0 then
		c.fs:Show()
		frame.name:SetAlpha(0)
	end
end

-- the full name back on a per-frame name: the cover away
local function UncoverName(frame)
	local c = nameCovers[frame]
	if c and c.fs:IsShown() then
		c.fs:Hide()
		c.text = nil
		frame.name:SetAlpha(1)
	end
end

local function ApplyNameFormat(frame, unit, mode)
	if EveryFrame(frame) then
		CoverName(frame, unit, mode)
		return
	end
	local text = MelloUI:UnitNameAs(unit, mode)
	if Secret(text) or text ~= nil then
		WriteBack("UnitFrames: a name's form written over the game's")
		pcall(frame.name.SetText, frame.name, text)
	end
end

-- The cheap tests first (the review, 2026-09-24): the target of target runs
-- UnitFrame_Update on every frame (its OnUpdate, 41 a second in /melloperf)
-- and at the default form there is nothing to do, so the form is asked
-- before the nameplate test (a parent's name read and cut) -- as the
-- Nameplates module's own name hook already does.
local function OnUnitFrameUpdate(frame)
	local mode = NameMode()
	if not (mode and frame and frame.name) then
		return
	end
	local unit = frame.overrideName or frame.unit
	if unit and not IsNamePlateFrame(frame) then
		ApplyNameFormat(frame, unit, mode)
	end
end

-- (one-look D5: the party and raid frames' names are no longer set again
-- after the game's CompactUnitFrame_UpdateName -- it runs on every health
-- update, so the form was written over the game's name every tick, hard
-- rule 1. A cover shows the form now: Compact, below; its post-hook is on
-- CompactUnitFrame_SetUnit, a roster change, never per update)
local nameHooked = false
local function InstallNameHooks()
	if nameHooked then
		return
	end
	nameHooked = true
	if type(UnitFrame_Update) == "function" then
		-- (fr-17: ours too -- MelloUI.Units, Modules/UnitFramesOwn.lua)
		M.UnitsHook("UnitFrame_Update", OnUnitFrameUpdate)
	end
	if type(CompactUnitFrame_SetUnit) == "function" then
		hooksecurefunc("CompactUnitFrame_SetUnit", Compact.OnSetUnit)
	end
end

-- Every frame again in the given form (a setting changed, the module
-- off): the known unit frames, the text set directly, no game code run; the
-- compact party / raid members (their pets too, and every raid frame the
-- game has made: CompactRaidFrame<n> counts up past 40 with pets) handed to
-- their covers (Compact: swept out of combat).
local function RefreshNames(mode)
	local frames = { M.ScreenPlayer(), M.ScreenTarget(), M.ScreenFocus(), M.ScreenPet(), M.ScreenToT(), M.ScreenFocusToT() }
	for i = 1, 5 do
		frames[#frames + 1] = _G["CompactPartyFrameMember" .. i]
		frames[#frames + 1] = _G["CompactPartyFramePet" .. i]
	end
	-- (the game's own frames only: rawget, a table, and a bound well past a
	-- 40-man raid with its pets)
	for n = 1, 120 do
		local f = rawget(_G, "CompactRaidFrame" .. n)
		if type(f) ~= "table" then
			break
		end
		frames[#frames + 1] = f
	end
	for g = 1, 8 do
		for i = 1, 5 do
			frames[#frames + 1] = _G["CompactRaidGroup" .. g .. "Member" .. i]
		end
	end
	for _, frame in ipairs(frames) do
		if Compact.Is(frame) then
			-- (never set here: the cover's, out of combat)
			Compact.seen[frame] = true
		elseif frame and frame.name and frame.unit then
			if EveryFrame(frame) then
				-- (the per-frame names: a cover, or none for the full name)
				if mode == "both" then
					UncoverName(frame)
				else
					pcall(CoverName, frame, frame.overrideName or frame.unit, mode)
				end
			else
				local text = MelloUI:UnitNameAs(frame.overrideName or frame.unit, mode)
				if Secret(text) or text ~= nil then
					pcall(frame.name.SetText, frame.name, text)
				end
			end
		end
	end
	Compact.Due()
	Compact.Listen()
end

local hiddenParent = CreateFrame("Frame", "MelloUIUnitFramesHidden", UIParent)
hiddenParent:Hide()

local originalParents = setmetatable({}, { __mode = "k" })
local originalNameLayout = setmetatable({}, { __mode = "k" })
local hooksInstalled = false

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function TargetLikeFrames()
	return { M.ScreenTarget(), M.ScreenFocus() }   -- (fr-17: the target and focus frames on the screen)
end

local function SetHidden(region, hidden)
	if not region or not region.SetParent then
		return
	end
	if hidden then
		if region:GetParent() ~= hiddenParent then
			originalParents[region] = region:GetParent()
			region:SetParent(hiddenParent)
		end
	elseif region:GetParent() == hiddenParent then
		region:SetParent(originalParents[region] or UIParent)
	end
end

--------------------------------------------------------------------------------
-- Names
--------------------------------------------------------------------------------

local function RememberName(fs)
	if originalNameLayout[fs] then
		return
	end
	local point, relativeTo, relativePoint, x, y = fs:GetPoint(1)
	-- (the width only when it reads plain: a secret one is never kept or compared)
	originalNameLayout[fs] = {
		point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x, y = y,
		width = Num(fs:GetWidth()), justify = fs:GetJustifyH(),
	}
end

local function CenterName(fs, container)
	if not fs or not container then
		return
	end
	RememberName(fs)
	fs:ClearAllPoints()
	fs:SetPoint("BOTTOM", container, "TOP", 0, 1)
	fs:SetWidth(container:GetWidth() or 124)
	fs:SetJustifyH("CENTER")
end

local function RestoreName(fs)
	local saved = fs and originalNameLayout[fs]
	if not saved then
		return
	end
	fs:ClearAllPoints()
	if saved.point then
		fs:SetPoint(saved.point, saved.relativeTo, saved.relativePoint, saved.x or 0, saved.y or 0)
	end
	local w = Num(saved.width)
	if w and w > 0 then
		fs:SetWidth(w)
	end
	fs:SetJustifyH(saved.justify or "LEFT")
end

--------------------------------------------------------------------------------
-- The frames' parts placed (2026-10-20, the user: "i also want user to be
-- able to click and move stuff around, for example draging the name, the hp
-- text etc"; docs/plans/preview-drag.md): the Unit & Group Frames designer
-- stage's places for the player's, target's, focus's and pet's name and the
-- first three's values -- ONE setting, `parts`: [frame][part] = { point, x,
-- y, size, show }, on the frame (the name) or on its bar (a value); none: the
-- frame's own place. The name is laid as Centre Names lays it (on a change,
-- never per update), the values by Bar Text (M.PartPlace), the
-- configurator's copies alike (Core/ConfigPreview.lua: Copy.Paint, Bar
-- Text's PreviewPlace) -- the preview is the frame.
--   M.PartPlace(frame, part) -> place | nil
--   M.SetPartPlace(frame, part, place | nil)   one write, one 'setting'
--   M.LayPlace(fs, box, place)   a text at a place (its spot's column its
--                                justify, its size, shown or not)
--   M.UnlayPlace(fs)             its own size and alpha back
--------------------------------------------------------------------------------
local Places = { FRAMES = { player = true, target = true, focus = true, pet = true },
	sizes = setmetatable({}, { __mode = "k" }), laid = setmetatable({}, { __mode = "k" }),
	-- (2.1.116; seen in the client 2026-12-06: with the Interface text's face changed, a name with a size of its own
	-- kept the old face until a /reload -- a text given a size stands on a family of that one face) the font object a
	-- text rode before its first own size (false: none of its own), the face it wore from that object at its last
	-- lay, and the size it was given: Places.OnFonts gives it the object's face again when the fonts change
	objects = setmetatable({}, { __mode = "k" }), faces = setmetatable({}, { __mode = "k" }),
	given = setmetatable({}, { __mode = "k" }) }

-- a font object's or a text's face and flags (nil while one reads secret or is missing)
function Places.Font(from)
	local ok, path, _, flags = pcall(from.GetFont, from)
	if not ok or Secret(path) or Secret(flags) or type(path) ~= "string" then
		return nil
	end
	return path, type(flags) == "string" and flags or ""
end

-- the fonts changed: a placed text still in its font object's face (never one with a face picked for it: Names Font,
-- Values Font -- their own code lays those again) takes the object's face and flags as they are now, at its own size
function Places.OnFonts()
	for fs in pairs(Places.laid) do
		local object, face, size = Places.objects[fs], Places.faces[fs], Places.given[fs]
		if object and face and size then
			local now, nowFlags = Places.Font(fs)
			local path, flags = Places.Font(object)
			if now == face and path and (path ~= face or flags ~= nowFlags) then
				MelloUI:SetFace(fs, path, size, flags)
				Places.faces[fs] = path
			end
		end
	end
end
MelloUI:On("fonts", Places.OnFonts, "UnitFrames: placed texts' faces")

function M.PartPlace(frame, part)
	local db = M.db or MelloUI:GetModuleDB("UnitFrames")
	local all = db and db.parts
	local own = type(all) == "table" and all[frame]
	local t = type(own) == "table" and own[part]
	return type(t) == "table" and t or nil
end

function M.SetPartPlace(frame, part, place)
	local db = M.db or MelloUI:GetModuleDB("UnitFrames")
	if not (db and Places.FRAMES[frame] and type(part) == "string") then
		return
	end
	-- (a fresh table each write: the saved one is never changed in place)
	local all = {}
	for f, parts in pairs(type(db.parts) == "table" and db.parts or {}) do
		if type(parts) == "table" then
			local copy = {}
			for k, v in pairs(parts) do
				copy[k] = v
			end
			all[f] = copy
		end
	end
	local own = all[frame] or {}
	if type(place) == "table" then
		local t = {}
		for k, v in pairs(place) do
			t[k] = v
		end
		own[part] = t
	else
		own[part] = nil
	end
	all[frame] = next(own) and own or nil
	MelloUI:NotifySettingChanged("UnitFrames", "parts", all)
end

function M.LayPlace(fs, box, place)
	local point = type(place.point) == "string" and place.point or "CENTER"
	fs:ClearAllPoints()
	fs:SetPoint(point, box, point, Num(place.x) or 0, Num(place.y) or 0)
	fs:SetJustifyH(point:find("LEFT") and "LEFT" or (point:find("RIGHT") and "RIGHT") or "CENTER")
	M.LayLook(fs, place)
end

-- (the configurator walk's round 2, 2026-11-04) a place's size and shown alone: a value whose spot gave way to Bar
-- Text's Position and Offsets (M.DropPartSpots) keeps what the stage set of it
function M.LayLook(fs, place)
	local size = Num(place.size)
	if size then
		local font, was, flags = fs:GetFont()
		if font then
			if Places.sizes[fs] == nil then
				Places.sizes[fs] = Num(was) or false
				-- (its font object before the first own size; a family of MelloUI:SetFace's is no font object of its
				-- own: a face its owner gave it, and its owner lays it again)
				local okO, object = pcall(fs.GetFontObject, fs)
				local IsFamily = rawget(MelloUI, "IsFaceFamily")
				Places.objects[fs] = okO and not Secret(object) and type(object) == "table"
					and not (IsFamily and IsFamily(object)) and object or false
			end
			MelloUI:SetFace(fs, font, size, flags)
			local object = Places.objects[fs]
			Places.faces[fs] = object and not Secret(font) and Places.Font(object) == font and font or nil
			Places.given[fs] = size
		end
	end
	fs:SetAlpha(place.show == false and 0 or 1)
	Places.laid[fs] = true
end

-- (the configurator walk's round 2, 2026-11-04: Values' Position and Offsets did nothing while a value had a spot
-- dragged on the stage) those rows are one setting for every frame, so a change of them drops every frame's dragged
-- spot (point, x, y) of the parts listed ({ health = true, power = true }), their size and shown kept: what was done
-- last counts. One write, none when no spot was there
function M.DropPartSpots(list)
	local db = M.db or MelloUI:GetModuleDB("UnitFrames")
	local parts = db and db.parts
	if type(parts) ~= "table" then
		return
	end
	local all, changed = {}, false
	for f, own in pairs(parts) do
		if type(own) == "table" then
			local copy = {}
			for k, v in pairs(own) do
				if type(v) == "table" and list[k] and (v.point ~= nil or v.x ~= nil or v.y ~= nil) then
					local t = {}
					for kk, vv in pairs(v) do
						if kk ~= "point" and kk ~= "x" and kk ~= "y" then
							t[kk] = vv
						end
					end
					copy[k] = next(t) and t or nil
					changed = true
				else
					copy[k] = v
				end
			end
			all[f] = next(copy) and copy or nil
		end
	end
	if changed then
		MelloUI:NotifySettingChanged("UnitFrames", "parts", all)
	end
end

function M.UnlayPlace(fs)
	if not Places.laid[fs] then
		return
	end
	Places.laid[fs] = nil
	local size = Places.sizes[fs]
	Places.sizes[fs] = nil
	Places.objects[fs], Places.faces[fs], Places.given[fs] = nil, nil, nil
	if size then
		local font, _, flags = fs:GetFont()
		if font then
			MelloUI:SetFace(fs, font, size, flags)
		end
	end
	fs:SetAlpha(1)
end

-- a frame's name at its place, or as the module lays it (Centre Names; the
-- game's own while the module is off or for the pet)
function Places.Name(fs, frame, key, on, container)
	local place = on and M.PartPlace(key, "name")
	if place then
		RememberName(fs)
		M.LayPlace(fs, frame, place)
		return
	end
	M.UnlayPlace(fs)
	if on and container then
		CenterName(fs, container)
	else
		RestoreName(fs)
	end
end

local function PlayerNameContainer()
	local pf = M.ScreenPlayer()
	local content = pf and pf.PlayerFrameContent
	local main = content and content.PlayerFrameContentMain
	return main and main.HealthBarsContainer
end

local function ApplyNames()
	-- the kit's unit frame skin owns the names while it covers the frames
	-- (it centres them on its name plates): leave them to it
	if MelloUI.Kit and MelloUI.Kit:IsCovered("unitframes") then
		return
	end
	local on = M.isEnabled
	local playerName = M.ScreenPlayerName()
	if playerName then
		Places.Name(playerName, M.ScreenPlayer(), "player", on, PlayerNameContainer())
	end
	for _, frame in ipairs(TargetLikeFrames()) do
		local main = frame and frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain
		if main and main.Name then
			Places.Name(main.Name, frame, frame.unit == "focus" and "focus" or "target", on, main.HealthBarsContainer)
		end
	end
	-- (the pet's name: the game's place until it is moved)
	local pet = M.ScreenPet()
	local petName = pet and rawget(pet, "name")
	if petName and petName.GetObjectType then
		Places.Name(petName, pet, "pet", on, nil)
	end
end

--------------------------------------------------------------------------------
-- Name band, glows, frame art
--------------------------------------------------------------------------------

local hookedBands = setmetatable({}, { __mode = "k" })

local function ApplyReputationColor()
	local hide = M.isEnabled
	for _, frame in ipairs(TargetLikeFrames()) do
		local main = frame and frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain
		local band = main and main.ReputationColor
		if band then
			band:SetAlpha(hide and 0 or 1)
			if not hookedBands[band] then
				hookedBands[band] = true
				-- Blizzard recolours the band on every target change with
				-- SetVertexColor(r, g, b, a), which also resets its alpha.
				hooksecurefunc(band, "SetVertexColor", function(self)
					if M.isEnabled then
						self:SetAlpha(0)
					end
				end)
			end
		end
	end
end

local function CombatFlashTextures()
	local list = {}
	local pf = M.ScreenPlayer()
	if pf and pf.PlayerFrameContainer then
		list[#list + 1] = pf.PlayerFrameContainer.FrameFlash
	end
	for _, frame in ipairs(TargetLikeFrames()) do
		if frame and frame.TargetFrameContainer then
			list[#list + 1] = frame.TargetFrameContainer.Flash
		end
	end
	list[#list + 1] = M.PetPart("flash")
	if PartyFrame then
		for i = 1, 4 do
			local member = PartyFrame["MemberFrame" .. i]
			if member then
				list[#list + 1] = member.Flash
				if member.PetFrame then
					list[#list + 1] = member.PetFrame.Flash
				end
			end
		end
	end
	return list
end

local function StatusGlowTextures()
	local list = {}
	local pf = M.ScreenPlayer()
	local content = pf and pf.PlayerFrameContent
	local main = content and content.PlayerFrameContentMain
	if main then
		list[#list + 1] = main.StatusTexture
	end
	list[#list + 1] = M.PetPart("attack")
	return list
end

-- the PvP badge: the honour diamond (PrestigePortrait, its rank PrestigeBadge)
-- and the faction icon, on the player, target and focus frames (their
-- GetPvPIndicatorElements' regions)
local function PvPBadgeTextures()
	local list = {}
	local pf = M.ScreenPlayer()
	local content = pf and pf.PlayerFrameContent
	local ctx = content and content.PlayerFrameContentContextual
	if ctx then
		list[#list + 1] = ctx.PrestigePortrait
		list[#list + 1] = ctx.PrestigeBadge
		list[#list + 1] = ctx.PVPIcon
	end
	for _, frame in ipairs(TargetLikeFrames()) do
		local tc = frame and frame.TargetFrameContent
		local tctx = tc and tc.TargetFrameContentContextual
		if tctx then
			list[#list + 1] = tctx.PrestigePortrait
			list[#list + 1] = tctx.PrestigeBadge
			list[#list + 1] = tctx.PvpIcon
		end
	end
	return list
end

local function ApplyGlows()
	local hidePvP = M.isEnabled and M.db.hidePvPBadge
	for _, tex in ipairs(PvPBadgeTextures()) do
		SetHidden(tex, hidePvP)
	end
	-- (1.2.4: the game's threat indicator -- its combat flash -- never shown while the module is on; unticked, the
	-- threat halo fits the frames in its place: Core/FrameHalo.lua)
	for _, tex in ipairs(CombatFlashTextures()) do
		SetHidden(tex, M.isEnabled)
	end
	local halo = rawget(MelloUI, "FrameHalo")
	if halo and halo.Threat then
		halo.Threat(M.isEnabled and not M.db.hideCombatGlow)
	end
	local hideStatus = M.isEnabled and M.db.hideStatusGlow
	for _, tex in ipairs(StatusGlowTextures()) do
		SetHidden(tex, hideStatus)
	end
end

--------------------------------------------------------------------------------
-- The status glows kept HIDDEN, not only parked or faded (user, 2026-09-24:
-- the game-side switch-offs that survived the adversarial review). The
-- player's resting / combat glow and the pet's attack-mode glow pulse from
-- their frames' OnUpdate for as long as the texture is SHOWN
-- (PlayerFrame_OnUpdate, PetFrameMixin:OnUpdate: an IsShown() test, then a
-- SetAlpha / SetVertexColor every frame), wherever it is parked and however
-- faded, and every pulse went through the kit's fade hooks (/melloperf
-- 2026-09-24: "MelloUIUnitFramesHidden.<child>:SetAlpha every frame", some
-- 80 hook calls a second while resting or in combat). Hidden, the test fails
-- and the pulse stops. Held while Hide Status Glow is on, or while the kit's
-- unit frame skin covers the frames (it fades them anyway): a post-hook on
-- the texture's Show / SetShown hides it again after the game shows it. Let
-- go, it is shown as the game would have it (resting or in combat; the
-- pet's while it attacks), so a kit switched off with Hide Status Glow off
-- does not leave it hidden until the next rest / combat change (the review's
-- restore gap). Texture regions only (never protected, Hide works in
-- combat), post-hooks, no field of the game's written. The threat flashes
-- are not held: the game recolours them on its threat timer whether they
-- show or not, so hiding them would only add a call (the review).
--------------------------------------------------------------------------------

local glowHooked = setmetatable({}, { __mode = "k" })
local glowHeld = false

-- v, or nil when v is secret: MelloUI.Safe (Core.lua), one set for the addon
local Plain = MelloUI.Safe.Value

local function GlowHeldWanted()
	if M.isEnabled and M.db and M.db.hideStatusGlow then
		return true
	end
	local Kit = MelloUI.Kit
	return Kit and Kit.IsCovered and Kit:IsCovered("unitframes") or false
end

-- after the game's Show / SetShown: hidden again while held (one test when not)
local OnGlowShown = Shared("Show / SetShown on the status glows", function(tex)
	if glowHeld then
		tex:Hide()
	end
end)

-- Shown again as the game would show it now (PlayerFrame_UpdateStatus:
-- resting or in combat; PetFrame: while the pet attacks). Read-only
-- questions; a pet whose state cannot be asked waits for its next
-- PET_ATTACK_START.
local function ReleaseGlows()
	-- (fr-17: the player frame on the screen -- MelloUI.Units -- read without the module's own helper: this function
	-- stands alone too)
	local units = MelloUI.Units
	local pf = units and units.Player() or PlayerFrame
	local content = pf and pf.PlayerFrameContent
	local main = content and content.PlayerFrameContentMain
	local status = main and main.StatusTexture
	if status and status.SetShown then
		local isResting = _G.IsResting
		local resting = type(isResting) == "function" and Plain(isResting())
		status:SetShown((resting or Plain(pf.inCombat)) and true or false)
	end
	local petAttacking = _G.IsPetAttackActive
	-- (fr-17 stage 4: the pet frame's attack glow on the screen -- MelloUI's own while it stands in)
	local glow = units and units.PetPart and units.PetPart("attack") or _G.PetAttackModeTexture
	if glow and type(petAttacking) == "function" then
		local ok, attacking = pcall(petAttacking)
		if ok and Plain(attacking) then
			glow:Show()
		end
	end
end

function M:HoldStatusGlows()
	local hold = GlowHeldWanted()
	local was = glowHeld
	glowHeld = hold
	if hold then
		for _, tex in ipairs(StatusGlowTextures()) do
			if tex and tex.Hide then
				if not glowHooked[tex] then
					glowHooked[tex] = true
					hooksecurefunc(tex, "Show", OnGlowShown)
					hooksecurefunc(tex, "SetShown", OnGlowShown)
				end
				tex:Hide()
			end
		end
	elseif was then
		ReleaseGlows()
	end
end

-- the kit's unit frame skin coming on or going off (UnitFramePanel's
-- Kit:Cover / Kit:Uncover) holds or lets go, the module on or off
if MelloUI.Kit and MelloUI.Kit.OnCover then
	MelloUI.Kit:OnCover(function(group)
		if group == "unitframes" then
			M:HoldStatusGlows()
		end
	end)
end

--------------------------------------------------------------------------------
-- Hide Heal Numbers (1.2.4): every number on your portrait -- a hit, a heal, a
-- mana gain, a miss's word -- is one text of the game's (PlayerFrame's
-- HitIndicator.HitText), written on UNIT_COMBAT by CombatFeedback_OnCombatEvent
-- (its Show at every event), then faded in and out by the frame's OnUpdate
-- while it is shown. After a heal (UNIT_COMBAT's event "HEAL": a plain string
-- on Forever and retail; a secret one is left as the game shows it) the text
-- the game has just shown is hidden before it draws, and its OnUpdate leaves it
-- be; the next hit, miss or gain the game shows itself. A post-hook on the
-- game's function, made with the option's first switch-on: one Hide a heal,
-- never a frame. A text region: Hide works in combat. Your portrait only (the
-- pet's frame calls the same function). (In a do-block: no top-level local.)
--   M:HealNumbers()   the hook made once the option is on (the switch-on, the setting)
--------------------------------------------------------------------------------

do
	local hooked = false

	local function HealHidden()
		return M.isEnabled and M.db and M.db.hideHealNumbers and true or false
	end

	local OnFeedback = Shared("CombatFeedback_OnCombatEvent on your portrait", function(frame, event)
		if frame ~= M.ScreenPlayer() or not HealHidden() or Secret(event) or event ~= "HEAL" then
			return
		end
		local text = frame.feedbackText
		if text and text.Hide then
			WriteBack("UnitFrames: a heal's number hidden on your portrait")
			text:Hide()
		end
	end)

	function M:HealNumbers()
		if hooked or not HealHidden() or type(_G.CombatFeedback_OnCombatEvent) ~= "function" then
			return
		end
		hooked = true
		hooksecurefunc("CombatFeedback_OnCombatEvent", OnFeedback)
	end
end

--------------------------------------------------------------------------------
-- Hooks
--------------------------------------------------------------------------------

-- The unit frames are protected: their regions are anchored out of combat
-- only (a vehicle swap in a fight re-anchors the name; audit 2026-09-22).
-- (Kit.lua loads before this file, so its combat queue is always there:
-- audit 2026-09-24, a dead guard gone)
local function OutOfCombat(fn)
	MelloUI.Kit:WhenOutOfCombat(fn)
end

--------------------------------------------------------------------------------
-- The party and raid frames' names: a cover (one-look D5; the build plan's
-- section 6 step 13). The game's CompactUnitFrame_UpdateName runs on every
-- health update (CompactUnitFrame.lua: UpdateHealth -> UpdateName, through
-- the healthDirty OnUpdate) and sets the name's text, its SetVertexColor and
-- Show each time; the form used to be written back after it, every tick. Now
-- a string of ours stands on the name's rect (NameCover: its font, size,
-- justify and shadow copied when the game changes them) with the form, set on
-- our own events only -- a member set (the CompactUnitFrame_SetUnit
-- post-hook), UNIT_NAME_UPDATE, GROUP_ROSTER_UPDATE, PLAYER_ENTERING_WORLD --
-- its colour copied from the game's name then. The game's name is PARKED,
-- not faded: this client's SetVertexColor puts a region's alpha back (Kit.lua's
-- Faded_OnSetAlpha, MerchantPanel; the target's ReputationColor above), and
-- the game calls it every update. Parked = moved into a hidden holder of ours,
-- a child of its own frame (the same scale; never the shared
-- MelloUIUnitFramesHidden, UIParent's child), where the game's writes land
-- unseen. Region:SetParent is protected (SimpleScriptRegionAPIDocumentation:
-- CheckAllowChangeParent), so parking and unparking run out of combat, one
-- keyed job: a member who joins in a fight shows the game's full name until
-- it ends. The game's party and raid frames only (by their names: the
-- Settings panel's preview frame, the arena's and the nameplates' are left to
-- the game). Back to the full name, or the module off: unparked, the cover
-- hidden. One cover and one holder per frame, ever; nothing made while the
-- form is the full name. (one-look D6, 2026-10-15: the user's probe B found a
-- plate NAME's SetAlpha(0) held while the mob was hit -- the game's per-update
-- SetText / SetVertexColor / Show never put it back -- so the nameplates' cover
-- hides the game's glyphs by alpha, Modules/Nameplates.lua; the alpha reset
-- noted here was seen on other regions and is not re-checked for these names:
-- they stay parked. Both covers come from MelloUI.Shade:Cover.)
--------------------------------------------------------------------------------

Compact.KEY = "Unit Frames: compact names"
Compact.seen = setmetatable({}, { __mode = "k" })   -- [frame] = true: a party / raid frame met
Compact.PREFIXES = { "CompactPartyFrame", "CompactRaidFrame", "CompactRaidGroup" }

-- a party or raid frame of the game's (a compact unit frame with a name, not
-- forbidden, not a nameplate's, named as the game names its party / raid ones)
function Compact.Is(frame)
	if type(frame) ~= "table" then
		return false
	end
	-- (asked first: a forbidden frame -- an instance's nameplate -- is never read)
	if frame.IsForbidden then
		local okF, forbidden = pcall(frame.IsForbidden, frame)
		if not okF or Secret(forbidden) or forbidden then
			return false
		end
	end
	if type(rawget(frame, "optionTable")) ~= "table" or type(rawget(frame, "name")) ~= "table" then
		return false
	end
	local okN, n = false, nil
	if frame.GetName then
		okN, n = pcall(frame.GetName, frame)
	end
	if not okN or Secret(n) or type(n) ~= "string" or IsNamePlateFrame(frame) then
		return false
	end
	for _, prefix in ipairs(Compact.PREFIXES) do
		if n:sub(1, #prefix) == prefix then
			return true
		end
	end
	return false
end

-- the form on the cover (our own regions only: safe in combat); false when
-- there is no form to show (no unit, no name to give)
function Compact.Text(frame, c, mode)
	local unit = rawget(frame, "unit")
	if Secret(unit) or type(unit) ~= "string" then
		return false
	end
	local text = MelloUI:UnitNameAs(unit, mode)
	local secret = Secret(text)
	if not secret and text == nil then
		return false
	end
	if secret or c.text ~= text then
		c.text = not secret and text or nil
		c.fs:SetText(text)
	end
	-- (the game's colour as it is now, handed on untouched: a secret one too)
	local name = frame.name
	local ok, r, g, b, a = pcall(name.GetVertexColor, name)
	if ok then
		pcall(c.fs.SetVertexColor, c.fs, r, g, b, a)
	end
	return true
end

-- the game's name into the holder, the cover shown (out of combat)
function Compact.Park(frame, c)
	if not c.park then
		local park = CreateFrame("Frame", nil, frame)
		park:SetAllPoints(frame)
		park:Hide()
		c.park = park
	end
	local name = frame.name
	if not c.home then
		local okH, home = pcall(name.GetParent, name)
		c.home = okH and home or frame
	end
	if pcall(name.SetParent, name, c.park) then
		c.parked = true
		c.fs:Show()
	else
		-- (refused -- CheckAllowChangeParent: the game's full name stays seen,
		-- so the cover stays hidden; the next sweep tries again)
		c.fs:Hide()
	end
end

-- the game's name back on its own parent, the cover hidden (out of combat)
function Compact.Unpark(frame, c)
	local name = frame.name
	if pcall(name.SetParent, name, c.home or frame) then
		c.parked = nil
		c.fs:Hide()
		c.text = nil
	end
end

-- every frame met, as the form is now (out of combat: Compact.Due)
function Compact.Sweep()
	local mode = NameMode()
	for frame in pairs(Compact.seen) do
		local c = nameCovers[frame]
		if mode and Compact.Is(frame) and type(rawget(frame, "unit")) == "string" then
			-- (none where the frame makes no font string, Shade:Cover: that
			-- frame skipped, the game's full name stays)
			c = c or NameCover(frame)
			if c and Compact.Text(frame, c, mode) then
				if not c.parked then
					Compact.Park(frame, c)
				end
			elseif c and c.parked then
				Compact.Unpark(frame, c)
			end
		elseif c and c.parked then
			Compact.Unpark(frame, c)
		end
	end
end

function Compact.Due()
	MelloUI.Kit:WhenOutOfCombat(Compact.Sweep, Compact.KEY)
end

-- a member set (a roster change, a frame's unit given or taken): its text at
-- once on a parked cover, else a sweep out of combat
Compact.OnSetUnit = Shared("CompactUnitFrame_SetUnit: a party / raid name's cover", function(frame)
	if not (NameMode() and Compact.Is(frame)) then
		return
	end
	Compact.seen[frame] = true
	local c = nameCovers[frame]
	if c and c.parked and Compact.Text(frame, c, NameMode()) then
		return
	end
	Compact.Due()
end)

Compact.OnEvent = Shared("OnEvent of the party / raid names' covers", function(_, event, unit)
	if event == "UNIT_NAME_UPDATE" then
		if Secret(unit) or type(unit) ~= "string" then
			return
		end
		local mode = NameMode()
		local due = false
		for frame in pairs(Compact.seen) do
			local c = nameCovers[frame]
			if c and c.parked and rawget(frame, "unit") == unit and not (mode and Compact.Text(frame, c, mode)) then
				due = true
			end
		end
		-- (one sweep for them all, after the walk)
		if due then
			Compact.Due()
		end
	else
		Compact.Due()
	end
end, "event")

-- its events while a form is chosen (and the module on)
function Compact.Listen()
	local on = M.isEnabled and NameMode() ~= nil
	if not (on or Compact.frame) then
		return
	end
	if not Compact.frame then
		Compact.frame = CreateFrame("Frame")
		Perf.SetScript(Compact.frame, "OnEvent", Compact.OnEvent)
	end
	if on then
		Compact.frame:RegisterEvent("UNIT_NAME_UPDATE")
		Compact.frame:RegisterEvent("GROUP_ROSTER_UPDATE")
		Compact.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	else
		Compact.frame:UnregisterAllEvents()
	end
end

local function InstallHooks()
	if hooksInstalled then
		return
	end
	hooksInstalled = true
	-- Blizzard re-anchors the player name when switching to / from vehicle art.
	-- (fr-17: through MelloUI.Units -- the game's frame kept away is skipped, ours runs it as it lays its art)
	M.UnitsHook("PlayerFrame_UpdatePlayerNameTextAnchor", function()
		if M.isEnabled and M.ScreenPlayerName() then
			OutOfCombat(function()
				local playerName = M.ScreenPlayerName()
				if M.isEnabled and playerName then
					originalNameLayout[playerName] = nil
					CenterName(playerName, PlayerNameContainer())
				end
			end)
		end
	end)
	-- Art swaps (vehicle, alternate power) re-show textures; re-apply then.
	for _, name in ipairs({ "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt" }) do
		M.UnitsHook(name, function()
			if M.isEnabled then
				OutOfCombat(function()
					if M.isEnabled then
						ApplyGlows()
					end
				end)
			end
		end)
	end
end

--------------------------------------------------------------------------------
-- The painted skin's hooks (one-look D5). The Unit Frames Kit (UnitFramePanel;
-- MelloUI_Oldschool after the split) dresses the frames in the painted kit and
-- hands its pieces in here once, at its load:
--   M:SetSkinHooks{ RingOf, OrbOf, PartyCircle, DressStandIn, PlateOf, Twin }
--     RingOf(portrait)       -> the frame set's ring round it while shown
--     OrbOf(circle, number)  -> the kit's orb on a level circle, and its disc
--     PartyCircle(frame)     -> a party member's painted level circle and
--                               its number
--     DressStandIn(frame)    a party stand-in dressed as a member while the
--                            skin is on
--     PlateOf(frame)         (2.1.58) the frame's painting while a frame set
--                            dresses it: the picture, its plate and edge
--                            (shares of it), as M:PlateOf answers
--     Twin(frame)            (2.1.109) true while a frame set dresses a
--                            target-like frame in the player's painting
--                            mirrored (Frames.Twin: its parts laid to match)
-- Each answers nil (or does nothing) while the skin is off; without the skin
-- (the modern look) none is there.
--------------------------------------------------------------------------------

local Skin = { NAMES = { "RingOf", "OrbOf", "PartyCircle", "DressStandIn", "PlateOf", "Twin" } }

function M:SetSkinHooks(hooks)
	if type(hooks) ~= "table" then
		return
	end
	for _, key in ipairs(Skin.NAMES) do
		if type(hooks[key]) == "function" then
			Skin[key] = hooks[key]
		end
	end
end

-- the painted skin dresses these frames now (its Kit:Cover groups:
-- "unitframes" the player, target, focus, pet and their targets;
-- "partyframes" the party)
local function Covered(group)
	local Kit = MelloUI.Kit
	return Kit ~= nil and Kit:IsCovered(group or "unitframes")
end

--------------------------------------------------------------------------------
-- The names' soft band (one-look D5; the user's pick 6C, "Soft band, the
-- name's line": docs/plans/onelook-b-sketches/ufparts.md). Behind the
-- player's, the pet's, the targets' targets' and each party member's name,
-- the soft dark band the nameplates and the notice wear (MelloUI.Shade:Band at
-- the soft text look's strength, Shade.TEXT; feather 8), on the name's own
-- fixed line -- one length per frame kind, so the ends line up (a party
-- member's runs on to its level: Party, below). Anchors only: no measure of
-- the text, no SetText hook, no work per frame; shown and hidden with the
-- name (post-hooks on its Show / Hide / SetShown). Under the frame's art
-- (BACKGROUND -8 on the frame that holds it). None on the target and focus:
-- their reaction strip backs the name. Shown while the module is on, the
-- painted skin does not dress the frame (its own band then, UnitFramePanel's
-- NameShade) and Text Shade is on (Look > General > Text, the one switch of
-- the shade behind MelloUI's text -- the user, 2026-10-16: "i switched it
-- off, but the shade behind the names is still here"). Made out of combat:
-- the player's, pet's and targets' targets' at the module's switch-on, a
-- party member's with its level.
--------------------------------------------------------------------------------

-- Each band inside its name's plate (the user, 2026-10-16: "make sure that
-- the shade ... does not leave its designated place": the player's ran 8 past
-- its plate's right end): its middle the name's box grown by its kind's pads,
-- its soft ends (feather) and its whole height (the texture fades over it) on
-- the plate's border at most. The plates measured on client 70425's art (c60,
-- 2x), in the frame's units: the player's 87-212 x -26.5..-46.75 (its name
-- 116 x 12 centred on 149, -37), the pet's and targets' targets' 46-116.5 x
-- -3.5..-18.5 (their names 68 x 10 at 44, -6 and 44, -5), a party member's
-- 47-116.5 x -5.5..-20.5 (its name from 46, -7, 12 high, on to its level at
-- 101); the left ends under the portrait's ring.
local NameBand = { of = setmetatable({}, { __mode = "k" }),
	LOOK = { colour = "innerPanel", feather = 8, layer = "BACKGROUND", sublevel = -8 },
	PADS = { player = { x = -5, y = 3.5 }, pet = { x = -3.5, y = 2.5 }, tot = { x = -3.5, y = 1.5 },
		party = { x = 4, y = 1.5 } } }

-- Text Shade (Tweaks' textShade, Notice.lua's reader: on unless switched off)
function NameBand.TextShade()
	local look = MelloUI.CentreLook
	return not look or look.Setting("textShade") and true or false
end

function NameBand.Sync(entry)
	local want = (M.isEnabled and entry.shown and not Covered(entry.group) and NameBand.TextShade()) and true or false
	if entry.band:IsShown() ~= want then
		entry.band:SetShown(want)
	end
end

function NameBand.All()
	for _, entry in pairs(NameBand.of) do
		NameBand.Sync(entry)
	end
end

function NameBand.Shown(fs, on)
	local entry = NameBand.of[fs]
	if entry then
		entry.shown = on
		NameBand.Sync(entry)
	end
end

NameBand.OnShow = Shared("Show on a unit frame's name: its band", function(fs)
	NameBand.Shown(fs, true)
end)
NameBand.OnHide = Shared("Hide on a unit frame's name: its band", function(fs)
	NameBand.Shown(fs, false)
end)
NameBand.OnSetShown = Shared("SetShown on a unit frame's name: its band", function(fs, on)
	-- (asked for secret first: a secret answer counts as shown)
	NameBand.Shown(fs, Secret(on) or (on and true or false))
end)

-- the band behind the name `fs` on `host` (once per name), to `right` (the
-- line's other end: a party member's level) or the name's own box, by `pad`
-- (NameBand.PADS: its frame kind's); `group` the skin's cover group it steps
-- aside for
function NameBand.Make(fs, host, group, right, pad)
	if type(fs) ~= "table" or type(fs.SetText) ~= "function" or type(host) ~= "table" then
		return nil
	end
	local entry = NameBand.of[fs]
	if entry then
		return entry
	end
	local Soft = MelloUI.Shade
	if not (Soft and Soft.Band and Soft.TEXT) then
		return nil
	end
	NameBand.LOOK.alpha = Soft.TEXT.alpha
	local band = Soft:Band(host, NameBand.LOOK)
	if not band then
		return nil
	end
	pad = pad or NameBand.PADS.player
	if right then
		band:Anchor(fs, right, pad.x, pad.y)
	else
		band:Anchor(fs, pad.x, pad.y)
	end
	entry = { fs = fs, band = band, group = group or "unitframes" }
	NameBand.of[fs] = entry
	local okS, shown = pcall(fs.IsShown, fs)
	entry.shown = not okS or Secret(shown) or (shown and true or false)
	hooksecurefunc(fs, "Show", NameBand.OnShow)
	hooksecurefunc(fs, "Hide", NameBand.OnHide)
	hooksecurefunc(fs, "SetShown", NameBand.OnSetShown)
	NameBand.Sync(entry)
	return entry
end

-- the player's, the pet's and the targets' targets' bands (out of combat)
function NameBand.Frames()
	local pf = M.ScreenPlayer()
	local container = pf and pf.PlayerFrameContainer
	local playerName = M.ScreenPlayerName()
	if playerName and container then
		NameBand.Make(playerName, container, nil, nil, NameBand.PADS.player)
	end
	local pet = M.ScreenPet()
	if pet then
		NameBand.Make(M.PetPart("name") or pet.name, pet, nil, nil, NameBand.PADS.pet)
	end
	for _, frame in ipairs(TargetLikeFrames()) do
		local tot = frame and frame.totFrame
		if tot and tot.Name then
			NameBand.Make(tot.Name, tot, nil, nil, NameBand.PADS.tot)
		end
	end
end

-- (the configurator's frame sample, Core/ConfigPreview.lua's copies of the
-- game's frames: the same band behind its name, made once per name -- no
-- hooks, the sample shows and hides it -- and whether the frames show theirs;
-- `kind` the copy's frame, NameBand.PADS: "player", "pet")
function M:PreviewNameBand(fs, host, kind)
	local Soft = MelloUI.Shade
	if type(fs) ~= "table" or type(host) ~= "table" or not (Soft and Soft.Band and Soft.TEXT) then
		return nil
	end
	NameBand.LOOK.alpha = Soft.TEXT.alpha
	local band = Soft:Band(host, NameBand.LOOK)
	if band then
		local pad = NameBand.PADS[kind] or NameBand.PADS.player
		band:Anchor(fs, pad.x, pad.y)
	end
	return band
end

function M:NameBandShows()
	return (self.isEnabled and not Covered("unitframes") and NameBand.TextShade()) and true or false
end

--------------------------------------------------------------------------------
-- The party members' level on the name line (one-look D5; the user's pick
-- 6C, "On the name line": ufparts.md). No circle: the member's level at the
-- end of its name's line, one column for the whole group (its right edge 101
-- in, left of the game's role icon), in the palette's text colour with the
-- soft text shadow (Shade.TEXT). Its font is the NAME's as it is now (face,
-- size, flags: Party.Font -- the user's screenshot of 2026-10-15, "17" in
-- the font object's size 10 beside a name Group Frames had sized 7), and its
-- middle the name's (Party.Place: read from the name's own anchor, so a name
-- Group Frames moved takes the level along on its line); both laid again
-- whenever the line is laid (the member made or swept, Group Frames' parts
-- laid: M:PartyLine) and, for the font, on the bus's 'fonts' (a face, a size,
-- the Outline: one listener, the next frame). A level the player moved or
-- sized in Group Frames keeps what Group Frames gave it. Every member's name
-- box 19 shorter so the two never meet, a two-digit level 3 px clear of a long
-- name (57 -> 38 on client 70338, 55 -> 36 on 70425; the user's screenshot,
-- 2026-10-16: "Fellaria24" at 15), set again after the game sets its own (UpdateNameTextAnchors, which
-- every To*Art calls right after its Name:SetWidth -- a state change, never
-- per frame), at once, in a fight too (fr-15). The name's band runs on to the level. Made on
-- the member's first show, out of combat; the level read on its show and on
-- UNIT_LEVEL / GROUP_ROSTER_UPDATE (one event frame for every member); a
-- preview's stand-in (ours, no unit) says its sample's level. Away while the
-- painted skin dresses the party (its level circle then: UnitFramePanel's
-- PartyLevel) or the module is off, the game's name width back. Group Frames
-- (when on) lays it as a part the player can move, its region through
-- M:PartyLevelText(member) (nothing written on the game's frame). Of the
-- game's only the level, the name's font and its anchor are read (pcall +
-- Safe: a secret answer leaves the level as it was, or on the game's line).
--------------------------------------------------------------------------------

local Party = { of = setmetatable({}, { __mode = "k" }), hooked = setmetatable({}, { __mode = "k" }),
	alone = setmetatable({}, { __mode = "k" }),   -- [member] = true: Group Frames parted its name and level
	SHORTER = 19, X = 101, Y = -12, H = 12, KEY = "Unit Frames: party levels",
	-- (Party.Place) an anchor point's side of the box, the member's edge the
	-- level hangs from on that side, and where a box's middle lies from its
	-- point on that side, in its heights
	SIDE = { TOPLEFT = "TOP", TOP = "TOP", TOPRIGHT = "TOP", LEFT = "MID", CENTER = "MID", RIGHT = "MID",
		BOTTOMLEFT = "BOTTOM", BOTTOM = "BOTTOM", BOTTOMRIGHT = "BOTTOM" },
	EDGE = { TOP = "TOPLEFT", MID = "LEFT", BOTTOM = "BOTTOMLEFT" },
	MIDDLE = { TOP = -0.5, MID = 0, BOTTOM = 0.5 } }

-- the level and the band wanted on the party now
function Party.Wanted()
	return M.isEnabled and not Covered("partyframes")
end

function Party.Shadow(number)
	local s = MelloUI.Palette.innerPanel
	local T = MelloUI.Shade and MelloUI.Shade.TEXT
	if not (s and T) then
		return
	end
	number:SetShadowColor(s[1], s[2], s[3], T.shadow)
	number:SetShadowOffset(T.shadowX, T.shadowY)
end

function Party.Repaint()
	for _, made in pairs(Party.of) do
		Party.Shadow(made.number)
	end
end

-- the level now (none: hidden)
function Party.Update(frame)
	local made = Party.of[frame]
	if not made then
		return
	end
	local level
	if Party.Wanted() then
		local unit = rawget(frame, "unit")
		if not Secret(unit) and type(unit) == "string" then
			local okE, there = pcall(UnitExists, unit)
			if okE and not Secret(there) and there == true then
				local okL, lv = pcall(UnitLevel, unit)
				level = okL and Num(lv) or nil
			end
		else
			-- (a preview's stand-in, ours: no unit -- its sample's level, Core/ConfigPreview.lua)
			local s = rawget(frame, "sample")
			level = type(s) == "table" and Num(s.level) or nil
		end
	end
	if level then
		made.number:SetText(level > 0 and tostring(level) or "??")
	end
	made.number:SetShown(level ~= nil)
end

-- the name box: the game's less SHORTER while wanted, the game's own else;
-- never while the skin lays the name (a text region: in a fight too,
-- Party.OnAnchors)
function Party.Width(frame)
	local made = Party.of[frame]
	local name = rawget(frame, "Name")
	if not (made and type(name) == "table") or Covered("partyframes") then
		return
	end
	local okW, w = pcall(name.GetWidth, name, true)
	w = okW and Num(w) or nil
	if not w then
		return
	end
	-- (first met before we ever narrowed it: the game's)
	made.gameW = made.gameW or w
	local want = Party.Wanted() and math.max(1, made.gameW - Party.SHORTER) or made.gameW
	if math.abs(w - want) > 0.01 then
		name:SetWidth(want)
	end
end

-- The party frames in the game's own sharp art (the user, 2026-10-16: "the Party Frames Borders are still very low
-- resolution even on 100% size, make them the same as we have on the Player Unitframe"). The member frame's own art
-- (UI-HUD-UnitFrame-Party-PortraitOn) is 1x; client 70425 has the party frame in the player frame's style at 2x --
-- its "Character" art (UI-HUD-UnitFrame-CharacterFrameOnParty-PortraitOn), which no game setting switches on. Laid
-- as the game's own PartyMemberFrameMixin:ToCharacterStyleArt lays it -- the frame art, the combat flash and status
-- glow (ArtLayoutInfo.Character's offsets), the player's portrait mask -- but the bars in the art's own holes as
-- measured on it (Party.HOLES: the game's unused Character numbers put them 2 px high and 3 px wide, and its health
-- mask names an atlas the client has not -- the user's screenshot, 2026-10-16: "the HP and mana bar, they are
-- misaligned"), each bar's mask its own rect (nothing cut, nothing past the hole); the bars' fills stay as the game
-- and Bar Textures have them.
-- While wanted (the module on, the painted skin not dressing the party), a member in its player art (never the
-- vehicle's), out of combat; laid again after the game lays its art again (ToPlayerArt: a post-hook, the sweep
-- out of combat); the game's own layout (ArtLayoutInfo.Player) back when no longer wanted. Kept per member here
-- (Party.art), nothing written as a key on the game's frames. A preview's stand-in (ours) the same
Party.art = setmetatable({}, { __mode = "k" })
Party.sweepList = {}   -- (Party.Sweep's scratch: the made members and stand-ins, one pass)
-- the art's holes, from the frame's top left (the art at the game's 1, -2): measured on client 70425's art
-- (ui-hud-unitframe-characterframeonparty-portraiton-c60-2x, 240 x 98 px for its 120 x 49): the health hole's inner
-- edges 92-227 x 38-54 px, the mana hole's 92-227 x 61-70 px; the portrait's ring hole 13-77 x 14-77 px (its centre
-- 23.5, -24.5 on the frame): the game's portrait (37 at 7, -6, its centre 2 px right of it) on it at 5, -6 (the user,
-- 2026-10-16: "that gap on the left side"), at 7, -6 again in the game's own art
Party.HOLES = { health = { x = 47, y = -21, w = 68, h = 8.5 }, mana = { x = 47, y = -32.5, w = 68, h = 5 },
	portrait = { x = 5, y = -6 }, gamePortrait = { x = 7, y = -6 } }
Party.ART = {
	Character = { frame = "UI-HUD-UnitFrame-CharacterFrameOnParty-PortraitOn",
		flash = "UI-HUD-UnitFrame-CharacterFrameOnParty-PortraitOn-InCombat",
		status = "UI-HUD-UnitFrame-CharacterFrameOnParty-PortraitOn-Status", portrait = "UI-HUD-UnitFrame-Player-Portrait-Mask" },
	Player = { frame = "UI-HUD-UnitFrame-Party-PortraitOn", flash = "ui-hud-unitframe-party-portraiton-incombat",
		status = "ui-hud-unitframe-party-portraiton-status", portrait = "CircleMask",
		health = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Mask", mana = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana-Mask" },
}

-- (retail, never shipped: the user's screenshot 2026-10-24, the party in the game's own art) a client without the
-- sharp art (retail has none of the CharacterFrameOnParty atlases): the Character layout under MelloUI Frames'
-- picture only, the game's own atlases beneath it (the same 120 x 49 art; the player's portrait mask)
function Party.Sharp()
	return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(Party.ART.Character.frame) ~= nil or false
end

-- (1.2.4, the Default skin -- the user's pick 8A, 2026-10-29: "the unitframes and party unitframes need to have the
-- default forever look") under the Default skin the members wear the game's own party frame (ToPlayerArt's: the
-- small ring, the name on its row, the thin bars), never the sharp art; `frame`: a member or stand-in in that art now
-- (not its vehicle's, not the health-only art) -- the art Flip Horizontally mirrors then
function Party.GameArt(frame)
	local skin = rawget(MelloUI, "Skin")
	if not (skin and skin.IsDefault()) then
		return false
	end
	return frame == nil or (rawget(frame, "state") ~= "vehicle" and not rawget(_G, "UNIT_FRAME_SHOW_HEALTH_ONLY"))
end

function Party.ArtOf(style)
	if style ~= "Character" or Party.Sharp() then
		return Party.ART[style]
	end
	local P = Party.ART.Player
	return { frame = P.frame, flash = P.flash, status = P.status, portrait = Party.ART.Character.portrait }
end

-- (retail, the user's own play while WoW Forever is down -- 2026-10-24, never shipped: its PartyMemberFrameMixin has
-- no ArtLayoutInfo, its ToPlayerArt the Player numbers inline) client 70425's table, the parts of it read here
Party.LAYOUT = {
	Player = { Health = { Width = 70, Height = 10, OffsetX = 45, OffsetY = -19, OffsetXMask = -29, OffsetYMask = 3 },
		Mana = { Width = 74, OffsetX = 41, OffsetY = -30, OffsetXMask = 14, OffsetYMask = -26 },
		Flash = { OffsetX = 1, OffsetY = -2 }, Status = { OffsetX = 1, OffsetY = -2 } },
	Character = { Health = { Width = 70, Height = 10, OffsetX = 45, OffsetY = -19, OffsetXMask = -29, OffsetYMask = 3 },
		Mana = { Width = 69, OffsetX = 46, OffsetY = -30, OffsetXMask = 17, OffsetYMask = -28 },
		Flash = { OffsetX = 1, OffsetY = -2 }, Status = { OffsetX = 1, OffsetY = -2 } },
}

-- the game's layout of a style (its own table; client 70425's where the game has no table at all -- retail)
function Party.Layout(style)
	local mixin = rawget(_G, "PartyMemberFrameMixin")
	local own = type(mixin) == "table" and mixin.ArtLayoutInfo
	local info = (type(own) == "table" and own[style]) or (type(mixin) == "table" and own == nil and Party.LAYOUT[style])
	if type(info) == "table" and type(info.Health) == "table" and type(info.Mana) == "table" then
		return info
	end
	return nil
end

-- a member laid in a style: `style` "Character" (the sharp art) or "Player" (the game's own) -- out of combat
function Party.Lay(frame, style)
	local L, A = Party.Layout(style), Party.ArtOf(style)
	local tex, hc, mana = rawget(frame, "Texture"), rawget(frame, "HealthBarContainer"), rawget(frame, "ManaBar")
	if not (L and A and type(tex) == "table" and type(hc) == "table" and type(mana) == "table") then
		return false
	end
	local own = style == "Player"   -- (the game's own sizes: its atlases' -- its ToPlayerArt)
	tex:SetAtlas(A.frame, true)
	local flash = rawget(frame, "Flash")
	if type(flash) == "table" and L.Flash then
		flash:SetAtlas(A.flash, true)
		flash:SetPoint("TOPLEFT", frame, "TOPLEFT", L.Flash.OffsetX, L.Flash.OffsetY)
	end
	local overlay = rawget(frame, "PartyMemberOverlay")
	local status = type(overlay) == "table" and rawget(overlay, "Status")
	if type(status) == "table" and L.Status then
		status:SetAtlas(A.status, true)
		status:SetPoint("TOPLEFT", frame, "TOPLEFT", L.Status.OffsetX, L.Status.OffsetY)
	end
	local pm = rawget(frame, "PortraitMask")
	if type(pm) == "table" then
		pm:SetAtlas(A.portrait)
	end
	-- (the portrait on the art's ring: its mask follows it, anchored on it)
	local portrait = rawget(frame, "Portrait")
	if type(portrait) == "table" then
		local at = own and Party.HOLES.gamePortrait or Party.HOLES.portrait
		portrait:ClearAllPoints()
		portrait:SetPoint("TOPLEFT", frame, "TOPLEFT", at.x, at.y)
	end
	local bar = rawget(hc, "HealthBar")
	local hm, mm = rawget(hc, "HealthBarMask"), rawget(mana, "ManaBarMask")
	-- (the fills its masks dress: the health bar's, its max-health-loss bar's, the mana bar's)
	local fills = {}
	for _, b in ipairs({ bar, rawget(hc, "TempMaxHealthLoss"), mana }) do
		if type(b) == "table" and type(b.GetStatusBarTexture) == "function" then
			fills[#fills + 1] = b:GetStatusBarTexture()
		end
	end
	for _, t in ipairs(fills) do
		MelloUI.Widgets.SoftEndsOwn(t, not own)
	end
	if own then
		-- (the game's own: its template's 70 x 10 bar and 74 x 7 mana bar, its masks at its offsets)
		local H, P = L.Health, L.Mana
		if type(bar) == "table" then
			bar:SetSize(H.Width, H.Height)
		end
		hc:SetSize(H.Width, H.Height)
		hc:SetPoint("TOPLEFT", frame, "TOPLEFT", H.OffsetX, H.OffsetY)
		if type(hm) == "table" then
			hm:SetAtlas(A.health, true)
			hm:ClearAllPoints()
			hm:SetPoint("TOPLEFT", H.OffsetXMask, H.OffsetYMask)
		end
		mana:SetSize(P.Width, 7)
		mana:SetPoint("TOPLEFT", frame, "TOPLEFT", P.OffsetX, P.OffsetY)
		if type(mm) == "table" then
			mm:SetAtlas(A.mana, true)
			mm:ClearAllPoints()
			mm:SetPoint("TOPLEFT", frame, "TOPLEFT", P.OffsetXMask, P.OffsetYMask)
		end
		return true
	end
	local HH, MH = Party.HOLES.health, Party.HOLES.mana
	if type(bar) == "table" then
		bar:SetSize(HH.w, HH.h)
	end
	hc:SetSize(HH.w, HH.h)
	hc:SetPoint("TOPLEFT", frame, "TOPLEFT", HH.x, HH.y)
	mana:SetSize(MH.w, MH.h)
	mana:SetPoint("TOPLEFT", frame, "TOPLEFT", MH.x, MH.y)
	-- (each mask the bar's own rect and every bar's soft ends -- W.SoftMask, the same mask as every bar's: the
	-- fill shows exactly in its hole, its edges dimmed, in the game's own mask slot)
	for _, pair in ipairs({ { hm, type(bar) == "table" and bar or hc }, { mm, mana } }) do
		local mask, over = pair[1], pair[2]
		if type(mask) == "table" then
			MelloUI.Widgets.SoftMask(mask, over)
		end
	end
	return true
end

-- a member's art as wanted now (out of combat): the sharp art on a member in its player art, the game's back else
function Party.Art(frame)
	local want = Party.Wanted() and rawget(frame, "state") ~= "vehicle" and not rawget(_G, "UNIT_FRAME_SHOW_HEALTH_ONLY")
		and Party.Layout("Character") ~= nil and (Party.Sharp() or (M.Frames ~= nil and M.Frames.On()))
		and not Party.GameArt()
	-- (each lay told on the bus: Dark Mode shades the art again)
	if want then
		if not Party.art[frame] and Party.Lay(frame, "Character") then
			Party.art[frame] = true
			MelloUI:Fire("partyart", frame)
		end
	elseif Party.art[frame] then
		Party.art[frame] = nil
		if rawget(frame, "state") ~= "vehicle" then
			Party.Lay(frame, "Player")
			MelloUI:Fire("partyart", frame)
		end
	end
	Party.Sharpen(frame)
	-- (MelloUI Frames: its picture on the sharp art, the game's on its own; made below)
	if M.Frames then
		M.Frames.Party(frame)
	end
end

-- (1.2.4, fr-07 -- the user, 2026-10-29: "just use the ingame Art from forever, make sure it stays sharp at 200%
-- scale") the Default skin's party picture sharp: the game's own (UI-HUD-UnitFrame-Party-PortraitOn) has a 1x
-- member only, on both clients; Forever draws the very same picture for the party's Character style with a 2x
-- member too (UiTextureAtlasMember 43919, ui-hud-unitframe-characterframeonparty-portraiton-c60-2x: 240 x 98 px at
-- 1, 451 on uiunitframe2xc60, 2048 x 1024 -- the party's own drawing at 1x, the same layout to half a pixel). A
-- member (or stand-in) in the game's party art wears it on the game's own picture, as its file and coordinates
-- (mirrored under Flip Horizontally; Party.FlipCoords leaves it to Party.SharpLay); the game laying its atlas again
-- (ToPlayerArt) meets the next pass; the game's atlas back when no longer wanted. The effects read it as the party's
-- picture (Frames.GameShown: Party.sharp). On retail (no such member) only from the local, never-shipped
-- MelloUI_ForeverArt (the retail copy's Forever pictures: Modules/Nameplates.lua M.ForeverArt) when its TOC says it
-- holds the piece (## X-PartyFrame), else the game's own art stays
Party.SHARP = { atlas = "ui-hud-unitframe-party-portraiton", file = 8036209,
	coords = { 1 / 2048, 241 / 2048, 451 / 1024, 549 / 1024 },
	retail = { file = "Interface\\AddOns\\MelloUI_ForeverArt\\PartyFrame", coords = { 0, 240 / 256, 0, 98 / 128 } } }
-- [the game's picture] = the atlas ours stands for (lower case; a party member's, and the player frame's own sharp
-- pictures -- fr-12, Frames.SHARP)
Party.sharp = setmetatable({}, { __mode = "k" })

-- the sharp picture this client has: its file and coordinates (left, right, top, bottom), or nil. Asked once the
-- login is over (every addon loaded by then)
function Party.SharpArt()
	local S = Party.SHARP
	if S.can == nil then
		local can = false
		if Party.Sharp() then
			can = S
		elseif MelloUI.Retail and C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.GetAddOnMetadata then
			local okL, loaded = pcall(C_AddOns.IsAddOnLoaded, "MelloUI_ForeverArt")
			local okM, piece = pcall(C_AddOns.GetAddOnMetadata, "MelloUI_ForeverArt", "X-PartyFrame")
			can = (okL and loaded == true and okM and piece ~= nil and piece ~= "") and S.retail or false
		end
		if not _G.IsLoggedIn() then
			return can and can.file, can and can.coords
		end
		S.can = can
	end
	return S.can and S.can.file, S.can and S.can.coords
end

-- ours laid again on its picture, mirrored (on) or not; false when the picture is no longer ours (an atlas laid)
function Party.SharpLay(tex, on)
	local okA, atlas = pcall(tex.GetAtlas, tex)
	local file, c = Party.SharpArt()
	if not file or (okA and not Secret(atlas) and type(atlas) == "string" and atlas ~= "") then
		return false
	end
	if on then
		tex:SetTexCoord(c[2], c[1], c[3], c[4])
	else
		tex:SetTexCoord(c[1], c[2], c[3], c[4])
	end
	return true
end

-- a member's picture as wanted now (out of combat): the sharp one on the game's party picture under the Default
-- skin, the game's atlas back else
function Party.Sharpen(frame)
	local tex = rawget(frame, "Texture")
	if type(tex) ~= "table" or type(tex.GetAtlas) ~= "function" then
		return
	end
	local okA, atlas = pcall(tex.GetAtlas, tex)
	atlas = (okA and not Secret(atlas) and type(atlas) == "string" and atlas ~= "") and atlas:lower() or nil
	-- (laid as its sheet by Flip Horizontally: Party.FlipCoords's record)
	local rec = Party.flip.coords[tex]
	local sheet = atlas == nil and type(rec) == "table" and type(rec.atlas) == "string" and rec.atlas:lower() or nil
	local S = Party.SHARP
	local file = Party.SharpArt()
	if file and Party.Wanted() and Party.GameArt(frame) and not Party.art[frame]
		and (atlas == S.atlas or sheet == S.atlas or (atlas == nil and Party.sharp[tex])) then
		if sheet then
			Party.flip.coords[tex] = nil
		end
		tex:SetTexture(file)
		Party.sharp[tex] = S.atlas
		Party.SharpLay(tex, Party.Flipped(frame))
	elseif Party.sharp[tex] then
		Party.sharp[tex] = nil
		if atlas == nil then
			tex:SetAtlas(Party.ART.Player.frame)
		end
	end
end

-- the game laid a member's art again (its ToPlayerArt): ours again, out of combat
Party.OnArt = Shared("ToPlayerArt on a party member: the sharp art again", function(frame)
	Party.art[frame] = nil
	Party.Due()
end)

-- the member's band on its name alone (`alone`: Group Frames has moved its
-- name or its level, the line's two ends no longer one line -- else the band
-- would stretch between them or turn inside out), else from the name on to
-- its level; anchors only, set again only when it changes
function Party.Band(frame, alone)
	alone = alone and true or false
	local made = Party.of[frame]
	local name = made and made.entry and rawget(frame, "Name")
	if not name or made.alone == alone then
		return
	end
	made.alone = alone
	local P = NameBand.PADS.party
	if alone then
		made.entry.band:Anchor(name, P.x, P.y)
	else
		made.entry.band:Anchor(name, made.number, P.x, P.y)
	end
end

-- the level on its name's line: its right edge on the group's one column
-- (X), its middle the name's and its box the name's height -- from the name's
-- own anchor on the member (the game's 46,-6 / 49,-6, the zh clients' -4, a
-- place Group Frames gave it) -- so in the name's font the two share a
-- baseline; the game's line (Y) for a name anchored anywhere else or read
-- secret. Anchors only: no text measured.
function Party.Place(frame, made)
	local edge, y, h = "TOPLEFT", Party.Y, Party.H
	local name = rawget(frame, "Name")
	if type(name) == "table" then
		local okP, point, rel, relPoint, _, py = pcall(name.GetPoint, name, 1)
		local okH, nh = pcall(name.GetHeight, name)
		py, nh = okP and Num(py) or nil, okH and Num(nh) or nil
		local side = okP and not Secret(point) and type(point) == "string" and Party.SIDE[point]
		local onto = okP and not Secret(relPoint) and type(relPoint) == "string" and Party.SIDE[relPoint]
		if side and onto and py and nh and nh > 0 and not Secret(rel) and rel == frame then
			edge, y, h = Party.EDGE[onto], py + Party.MIDDLE[side] * nh, nh
		end
	end
	local number = made.number
	number:ClearAllPoints()
	number:SetPoint("RIGHT", frame, edge, Party.X, y)
	number:SetHeight(h)
end

--------------------------------------------------------------------------------
-- The names' own face (one look C11, Q2: UnitFrames.nameFont, a face from
-- MelloUI.FontFaces): the player's, the pet's, the target's and the focus's,
-- their targets' (each cover copies it: NameCover's SetFont hook) and the
-- party portraits' (their level follows: Party.Font; a level Group Frames
-- moved, Party.Face). Only the face: a name keeps its size and flags -- its
-- font object's as the Fonts module has them, a party name Group Frames moved
-- its part's. Set on the setting change, on 'fonts' and as the party's members
-- are swept; never per update: the game sets a name's text, never its font
-- (ugf-audit.md section 12). Back to Shared: the face, size and flags of the
-- name's own font object (kept before its first face, in a weak table) as the
-- Fonts module has them now, a moved party name at its size -- by SetFont,
-- never SetFontObject, which would put the object's alpha and colour back on a
-- name MelloUI hides (a short name's cover, a part hidden in Group Frames);
-- a name once given a face follows 'fonts' from then on. The module off: every
-- name back. A picked face takes its own size correction (MelloUI:FaceSize);
-- the painted skin's bands measure the name again (Shade:SourceFont).
--------------------------------------------------------------------------------
-- (on the module: Unit Frames' main chunk takes no new local -- onelook/partylevel2 F11; the tests
-- reach it there too, onelook/partfont)
M.NameFace = {
	of = setmetatable({}, { __mode = "k" }),      -- [name] = the font object it had before a face
	sized = setmetatable({}, { __mode = "k" }),   -- [party member] = its name moved in Group Frames (M:PartyLine)
	KEY = "Unit Frames: the names' face",
}

-- a font's face, size and flags (nil for a secret or none)
function M.NameFace.Read(font)
	local ok, path, size, flags = pcall(font.GetFont, font)
	size = ok and Num(size) or nil
	if not (size and size > 0) or Secret(path) or type(path) ~= "string" then
		return nil
	end
	if Secret(flags) or type(flags) ~= "string" then
		flags = ""
	end
	return path, size, flags
end

-- one name in the face picked, or back to its own (`sized`: a party name
-- Group Frames moved -- its size is its part's)
function M.NameFace.Set(fs, sized)
	if type(fs) ~= "table" or type(fs.SetFont) ~= "function" then
		return
	end
	local face = M.isEnabled and M.db and MelloUI:FaceOf(M.db.nameFont) or nil
	local object = M.NameFace.of[fs]
	if not object then
		if not face then
			return   -- (never given a face: the game's own, untouched)
		end
		local ok, o = pcall(fs.GetFontObject, fs)
		object = ok and not Secret(o) and type(o) == "table" and o or rawget(_G, "GameFontNormalSmall")
		if type(object) ~= "table" then
			return
		end
		M.NameFace.of[fs] = object
	end
	-- (its object's face, size and flags as they are now: the Interface text's
	-- face and size and the Outline follow; a moved party name's own size)
	local path, size, flags = M.NameFace.Read(object)
	if sized then
		local _, own, ownFlags = M.NameFace.Read(fs)
		if own then
			size, flags = own, ownFlags
		end
	end
	if not (path and size) then
		return
	end
	if face then
		if not sized then
			size = MelloUI:FaceSize(size, face, path)
		end
		path = face
	end
	MelloUI:SetFace(fs, path, size, flags)
	local Shade = MelloUI.Shade
	if Shade and Shade.SourceFont then
		Shade:SourceFont(fs)
	end
end

-- a level Group Frames moved: its name's face at its own size and flags
function Party.Face(frame, made)
	local name = rawget(frame, "Name")
	local face = type(name) == "table" and M.NameFace.Read(name)
	local _, size, flags = M.NameFace.Read(made.number)
	if face and size then
		pcall(made.number.SetFont, made.number, face, size, flags)
	end
end

-- every name as the setting is now (out of combat); 'fonts' followed once a
-- face was picked
function M.NameFace.All()
	local face = M.isEnabled and M.db and MelloUI:FaceOf(M.db.nameFont)
	if not face and next(M.NameFace.of) == nil then
		return
	end
	M.NameFace.Set(M.ScreenPlayerName())
	local pet = M.ScreenPet()
	if pet then
		M.NameFace.Set(M.PetPart("name") or pet.name)
	end
	for _, frame in ipairs(TargetLikeFrames()) do
		local main = frame and frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain
		M.NameFace.Set(main and main.Name)
		local tot = frame and frame.totFrame
		M.NameFace.Set(tot and tot.Name)
	end
	for _, frame in ipairs(Party.Members()) do
		M.NameFace.Set(rawget(frame, "Name"), M.NameFace.sized[frame])
	end
	for frame, made in pairs(Party.of) do
		if made.moved then
			Party.Face(frame, made)
		else
			Party.Font(frame, made)
		end
	end
	if not M.NameFace.listening then
		M.NameFace.listening = true
		MelloUI:On("fonts", M.NameFace.Later, M.NameFace.KEY)
	end
end

function M.NameFace.Later()
	MelloUI.Kit:WhenOutOfCombat(M.NameFace.All, M.NameFace.KEY)
end

-- the name's font on the level as it is now (its font object's, the Fonts
-- module's, a size Group Frames gave the name): face, size, flags and text
-- scale; a secret or refused answer leaves the level's as it is. The colour
-- stays the palette's (SetFont keeps it).
function Party.Font(frame, made)
	local name = rawget(frame, "Name")
	if type(name) ~= "table" then
		return
	end
	local ok, face, size, flags = pcall(name.GetFont, name)
	size = ok and Num(size) or nil
	if not (size and size > 0) or Secret(face) or type(face) ~= "string" then
		return
	end
	if Secret(flags) or type(flags) ~= "string" then
		flags = ""
	end
	local number = made.number
	number:SetFont(face, size, flags)
	local okS, scale = pcall(name.GetTextScale, name)
	scale = okS and Num(scale) or nil
	if scale and scale > 0 then
		pcall(number.SetTextScale, number, scale)
	end
end

-- the level at its own place, in the name's font, right-justified, seen
-- (made; swept; the line laid by Group Frames with the level at its default
-- -- after its part reset, or a stand-in of its own with every part laid)
function Party.Home(frame, made)
	Party.Place(frame, made)
	made.number:SetJustifyH("RIGHT")
	Party.Font(frame, made)
	made.number:SetAlpha(1)
end

-- the fonts changed (the bus's 'fonts'): each level the player did not size
-- in Group Frames in its name's font again, on the next frame (after the
-- lines' own restyle, as Shade's measures)
function Party.Refont()
	for frame, made in pairs(Party.of) do
		if not made.moved then
			Party.Font(frame, made)
		end
	end
end

function Party.OnFonts()
	local Kit = MelloUI.Kit
	if Kit and Kit.NextFrame then
		Kit:NextFrame(Party.KEY, Party.Refont)
	else
		Party.Refont()
	end
end

-- the member's level and band, made once (out of combat)
function Party.Make(frame)
	local made = Party.of[frame]
	if made then
		return made
	end
	local name = rawget(frame, "Name")
	if type(name) ~= "table" or type(name.SetText) ~= "function" or not frame.CreateFontString then
		return nil
	end
	local number = frame:CreateFontString(nil, "OVERLAY")
	-- (a font to start from: the name's object; Party.Home then copies the
	-- name's font as it is, and the palette's colour goes on after this)
	local okO, object = pcall(name.GetFontObject, name)
	if okO and not Secret(object) and type(object) == "table" then
		number:SetFontObject(object)
	elseif _G.GameFontNormalSmall then
		number:SetFontObject(_G.GameFontNormalSmall)
	end
	number:SetWordWrap(false)
	local W = MelloUI.Widgets
	if W and W.Paint then
		W.Paint(number, "text", "text")
	end
	Party.Shadow(number)
	made = { number = number }
	Party.of[frame] = made
	Party.Home(frame, made)
	made.entry = NameBand.Make(name, frame, "partyframes", number, NameBand.PADS.party)   -- (its band's entry)
	-- (Group Frames may have parted the line before the member was made)
	made.alone = false
	Party.Band(frame, Party.alone[frame])
	Party.Listen()
	Party.Update(frame)
	return made
end

-- the party's members on the screen: the game's (the pool's active ones) while they show; while Group Frames' own
-- party and raid frames stand in (fr-16: the game's never show then -- MelloUI.GroupFrames:HidesGame) the members of
-- its portrait party instead, while those are the choice (MelloUI.GroupFrames:PartyMember): dressed as the game's were
function Party.Members()
	local pf = PartyFrame
	local pool = type(pf) == "table" and pf.PartyMemberFramePool
	local list = {}
	local gf = MelloUI.GroupFrames
	if gf and gf.HidesGame and gf:HidesGame("party") then
		for i = 1, 4 do
			local own = gf.PartyMember and gf:PartyMember(i)
			if own then
				list[#list + 1] = own
			end
		end
		return list
	end
	if type(pool) == "table" and type(pool.EnumerateActive) == "function" then
		for frame in pool:EnumerateActive() do
			list[#list + 1] = frame
		end
	end
	return list
end

-- every member: hooked, made when shown and wanted, then every level, band
-- and name box as wanted now, and each level the player did not move on its
-- name's line in its font (the game may have laid the name again: its art
-- changed) (out of combat: Party.Due)
function Party.Sweep()
	for _, frame in ipairs(Party.Members()) do
		Party.Hook(frame)
		Party.Art(frame)
		if Party.Wanted() and not Party.of[frame] then
			local okS, shown = pcall(frame.IsShown, frame)
			if not okS or Secret(shown) or shown then
				Party.Make(frame)
			end
		end
	end
	-- (1.2.4: a stand-in -- Group Frames' solo frame, a preview's -- in its art as wanted now too: the skin switched
	-- under it; a member of the pool asked again changes nothing. Listed first: a lay is told on the bus)
	local list = Party.sweepList
	wipe(list)
	for frame in pairs(Party.of) do
		list[#list + 1] = frame
	end
	for _, frame in ipairs(list) do
		Party.Art(frame)
	end
	wipe(list)
	-- (one look C11: a member's name in the names' face, before its level
	-- copies it)
	for _, frame in ipairs(Party.Members()) do
		M.NameFace.Set(rawget(frame, "Name"), M.NameFace.sized[frame])
	end
	for frame, made in pairs(Party.of) do
		Party.Update(frame)
		Party.Width(frame)
		if not made.moved then
			Party.Place(frame, made)
			Party.Font(frame, made)
		end
	end
	NameBand.All()
	-- (1.2.4: last, every part as laid now -- mirrored or back)
	Party.FlipAll()
end

function Party.Due()
	MelloUI.Kit:WhenOutOfCombat(Party.Sweep, Party.KEY)
end

Party.OnShow = Shared("OnShow on a party member: its level", function(frame)
	if Party.of[frame] then
		Party.Update(frame)
	elseif Party.Wanted() then
		Party.Due()
	end
end, "script")

-- the game laid the name again (its art changed): its own width just set
-- (read now: the width set, never the box its anchors may give), the name box
-- ours again at once -- in a fight too (fr-15: the game lays its art again at
-- every roster change, in a fight as well, and the full width stood until it
-- ended; the name is a text region, which the game never protects) -- the rest
-- of the member out of combat
Party.OnAnchors = Shared("UpdateNameTextAnchors on a party member: its name box", function(frame)
	local made = Party.of[frame]
	local name = rawget(frame, "Name")
	if made and type(name) == "table" then
		local okW, w = pcall(name.GetWidth, name, true)
		w = okW and Num(w) or nil
		if w then
			made.gameW = w
		end
		Party.Width(frame)
		Party.Due()
	end
end)

-- a member's two post-hooks, once
function Party.Hook(frame)
	if Party.hooked[frame] then
		return
	end
	Party.hooked[frame] = true
	Perf.HookScript(frame, "OnShow", Party.OnShow)
	if type(frame.UpdateNameTextAnchors) == "function" then
		hooksecurefunc(frame, "UpdateNameTextAnchors", Party.OnAnchors)
	end
	if type(frame.ToPlayerArt) == "function" then
		hooksecurefunc(frame, "ToPlayerArt", Party.OnArt)
	end
	-- (1.2.4: the mouseover highlight -- a post-hook of its own, MelloUI.FrameHover)
	if MelloUI.FrameHover then
		MelloUI.FrameHover.Attach(frame)
	end
end

Party.OnEvent = Shared("OnEvent of the party levels", function()
	for frame in pairs(Party.of) do
		Party.Update(frame)
	end
end, "event")

-- the levels' events while the module is on and a level is made; the
-- palette's listener with the first one
function Party.Listen()
	local on = M.isEnabled and next(Party.of) ~= nil
	if not (on or Party.frame) then
		return
	end
	if not Party.frame then
		Party.frame = CreateFrame("Frame")
		Perf.SetScript(Party.frame, "OnEvent", Party.OnEvent)
		MelloUI:On("palette", Party.Repaint, Party.KEY)
		MelloUI:On("fonts", Party.OnFonts, Party.KEY)
	end
	if on then
		Party.frame:RegisterEvent("UNIT_LEVEL")
		Party.frame:RegisterEvent("GROUP_ROSTER_UPDATE")
	else
		Party.frame:UnregisterAllEvents()
	end
end

--------------------------------------------------------------------------------
-- Flip Horizontally (1.2.4; the user, 2026-10-26: "to have the option to flip the party frames horizontally, i like to
-- have them on the right side of the screen and not the left side"). A member in its sharp art (Party.art) mirrored
-- across its middle: every part's anchors -- the game's (its art, combat flash, status glow, portrait, name, bars,
-- icons, alternate power bar, pet, buffs), ours (the level, the name's band) and the places Group Frames gave them --
-- turned round (TOPLEFT x <-> TOPRIGHT -x), the art's pictures flipped (their texture coordinates; MelloUI Frames'
-- own picture through Frames.flip), the name and the level justified the other way. Whoever lays a part again (the
-- game's ToPlayerArt and UpdateNameTextAnchors, Party.Lay and Place, Group Frames' Parts:Lay) lays it the game's way
-- round: what was laid since our last mirror is mirrored again and our own stale points dropped (the game's SetPoint
-- without ClearAllPoints leaves them). The bars still fill from the left, as the target frame's (the heal prediction's
-- segments follow the fill). Out of combat (Party.Sweep, M:DressStandIn); what we wrote is kept here per region,
-- nothing written as a key on the game's frames.
--------------------------------------------------------------------------------
Party.MIRROR = { LEFT = "RIGHT", RIGHT = "LEFT", TOPLEFT = "TOPRIGHT", TOPRIGHT = "TOPLEFT", BOTTOMLEFT = "BOTTOMRIGHT",
	BOTTOMRIGHT = "BOTTOMLEFT", TOP = "TOP", BOTTOM = "BOTTOM", CENTER = "CENTER" }
-- the member's parts mirrored: its own, its overlay's, ours (Party.FlipParts)
Party.FLIP_PARTS = { "Texture", "Flash", "Portrait", "Name", "HealthBarContainer", "ManaBar", "PowerBarAlt",
	"NotPresentIcon", "ReadyCheck", "PetFrame", "AuraFrameContainer" }
Party.FLIP_OVERLAY = { "Status", "LeaderIcon", "GuideIcon", "PVPIcon", "Disconnect", "RoleIcon" }
Party.flip = {
	points = setmetatable({}, { __mode = "k" }),   -- [region] = the points we wrote: { p, rel, rp, x, y, ... }
	coords = setmetatable({}, { __mode = "k" }),   -- [texture] = the 8 coordinates we wrote
	justify = setmetatable({}, { __mode = "k" }),  -- [font string] = the justification we wrote
	frames = setmetatable({}, { __mode = "k" }),   -- [member] = true while mirrored
	list = {}, set = {}, keep = {},                -- (one pass's scratch)
}

-- a member mirrored now: the setting on, the level and band wanted, its sharp art laid (the Default skin: the game's
-- own art)
function Party.Flipped(frame)
	return (M.db and M.db.partyFlip and Party.Wanted() and (Party.art[frame] or Party.GameArt(frame))) and true or false
end

function Party.FlipNear(a, b)
	return a == b or (type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.01)
end

-- whether a point is one we wrote on the region (its record `rec`)
function Party.FlipOurs(rec, p, rel, rp, x, y)
	if not rec then
		return false
	end
	local Near = Party.FlipNear
	for i = 1, #rec, 5 do
		if rec[i] == p and rec[i + 1] == rel and rec[i + 2] == rp and Near(rec[i + 3], x) and Near(rec[i + 4], y) then
			return true
		end
	end
	return false
end

-- a point on a flat list (p, rel, rp, x, y, ...)
function Party.FlipPush(list, p, rel, rp, x, y)
	local n = #list
	list[n + 1], list[n + 2], list[n + 3], list[n + 4], list[n + 5] = p, rel, rp, x, y
end

-- the flat points set on the region, mirrored or as they are; the record kept when mirrored
function Party.FlipWrite(r, pts, mirror)
	local rec = mirror and {} or nil
	r:ClearAllPoints()
	for i = 1, #pts, 5 do
		local p, rel, rp, x, y = pts[i], pts[i + 1], pts[i + 2], pts[i + 3], pts[i + 4]
		if mirror then
			p, rp, x = Party.MIRROR[p] or p, Party.MIRROR[rp] or rp, -x
			Party.FlipPush(rec, p, rel, rp, x, y)
		end
		r:SetPoint(p, rel, rp, x, y)
	end
	Party.flip.points[r] = rec
end

-- one part: the points laid since our last mirror mirrored (on), or ours turned back the game's way (off); a part
-- anchored on anything but the member, its overlay or another of its parts, or read secret, is left as it is (a point
-- on no frame named is on the part's parent)
function Party.FlipRegion(r, on, frame)
	if type(r) ~= "table" or type(r.GetNumPoints) ~= "function" then
		return
	end
	local F = Party.flip
	local rec, keep = F.points[r], F.keep
	local okN, n = pcall(r.GetNumPoints, r)
	n = okN and Num(n) or nil
	if not n then
		return
	end
	wipe(keep)
	local stale = false
	for i = 1, n do
		local ok, p, rel, rp, x, y = pcall(r.GetPoint, r, i)
		if not ok or Secret(p) or Secret(rel) or Secret(rp) or Secret(x) or Secret(y) or type(p) ~= "string" then
			return
		end
		if rel == nil then
			local okP, parent = pcall(r.GetParent, r)
			rel = okP and parent or nil
		end
		x, y = Num(x) or 0, Num(y) or 0
		if Party.FlipOurs(rec, p, rel, rp, x, y) then
			stale = true
		elseif rel ~= nil and (rel == frame or F.set[rel]) then
			Party.FlipPush(keep, p, rel, rp, x, y)
		else
			return
		end
	end
	if on then
		if #keep > 0 then
			Party.FlipWrite(r, keep, true)
		end
	elseif #keep > 0 then
		if stale then
			Party.FlipWrite(r, keep, false)
		end
		F.points[r] = nil
	elseif rec then
		Party.FlipWrite(r, rec, true)   -- (ours mirrored back: the game's way round)
		F.points[r] = nil
	end
end

-- a text's justification the other way round (on), or back (off)
function Party.FlipJustify(fs, on)
	if type(fs) ~= "table" or type(fs.GetJustifyH) ~= "function" then
		return
	end
	local F = Party.flip
	local ok, j = pcall(fs.GetJustifyH, fs)
	if not ok or Secret(j) or type(j) ~= "string" then
		return
	end
	local ours = F.justify[fs] == j
	if on and not ours then
		local m = Party.MIRROR[j] or j
		fs:SetJustifyH(m)
		F.justify[fs] = m
	elseif not on then
		if ours then
			fs:SetJustifyH(Party.MIRROR[j] or j)
		end
		F.justify[fs] = nil
	end
end

-- (1.2.4) an atlas's piece on its sheet -- the sheet's file and the piece's coordinates, the game's own answer --
-- or nil
function Party.SheetOf(atlas)
	local CT = rawget(_G, "C_Texture")
	local ok, info = false, nil
	if type(CT) == "table" and type(CT.GetAtlasInfo) == "function" then
		ok, info = pcall(CT.GetAtlasInfo, atlas)
	end
	if not (ok and type(info) == "table") then
		return nil
	end
	local file = info.file or info.filename
	local l, r, t, b = Num(info.leftTexCoord), Num(info.rightTexCoord), Num(info.topTexCoord), Num(info.bottomTexCoord)
	if file == nil or Secret(file) or not (l and r and t and b) then
		return nil
	end
	return file, l, r, t, b
end

-- a picture flipped left for right (on), or back (off). An atlas (the game's own pictures, the Default skin's party:
-- 1.2.4) is laid as its sheet's file and its piece's coordinates turned, as the game's NineSlice crops an atlas --
-- never coordinates written after SetAtlas, which the client and the simulator read in two spaces; turned back, the
-- atlas again; the game laying its atlas again (ToPlayerArt) is met by the next pass. A file: its coordinates as laid
-- since ours, the upper and lower left corners swapped for the right ones
function Party.FlipCoords(tex, on)
	if type(tex) ~= "table" or type(tex.GetTexCoord) ~= "function" then
		return
	end
	-- (fr-07: the Default skin's sharp picture mirrors itself)
	if Party.sharp[tex] and Party.SharpLay(tex, on) then
		return
	end
	local F = Party.flip
	local okA, atlas = pcall(tex.GetAtlas, tex)
	atlas = (okA and not Secret(atlas) and type(atlas) == "string" and atlas ~= "") and atlas or nil
	local had = F.coords[tex]
	had = type(had) == "table" and had.atlas or nil
	if on and atlas then
		local file, l, r, t, b = Party.SheetOf(atlas)
		if file then
			tex:SetTexture(file)
			tex:SetTexCoord(r, l, t, b)
			F.coords[tex] = { atlas = atlas }
			return
		end
	elseif had then
		if not on then
			if not atlas then
				tex:SetAtlas(had)
			end
			F.coords[tex] = nil
		end
		return
	end
	local ok, a, b, c, d, e, f, g, h = pcall(tex.GetTexCoord, tex)
	if not ok then
		return
	end
	for i = 2, 9 do
		local v = select(i, ok, a, b, c, d, e, f, g, h)
		if Secret(v) or type(v) ~= "number" then
			return
		end
	end
	local rec, Near = F.coords[tex], Party.FlipNear
	local ours = rec and Near(rec[1], a) and Near(rec[2], b) and Near(rec[3], c) and Near(rec[4], d)
		and Near(rec[5], e) and Near(rec[6], f) and Near(rec[7], g) and Near(rec[8], h)
	if on and not ours then
		tex:SetTexCoord(e, f, g, h, a, b, c, d)
		F.coords[tex] = { e, f, g, h, a, b, c, d }
	elseif not on then
		if ours then
			tex:SetTexCoord(e, f, g, h, a, b, c, d)
		end
		F.coords[tex] = nil
	end
end

-- a part on the pass's scratch list
function Party.FlipAdd(r)
	local F = Party.flip
	if type(r) == "table" then
		F.list[#F.list + 1] = r
		F.set[r] = true
	end
end

-- a member's parts (the scratch list, and the set of what its parts may hang on)
function Party.FlipParts(frame)
	local F = Party.flip
	wipe(F.list)
	wipe(F.set)
	for _, key in ipairs(Party.FLIP_PARTS) do
		Party.FlipAdd(rawget(frame, key))
	end
	local overlay = rawget(frame, "PartyMemberOverlay")
	if type(overlay) == "table" then
		F.set[overlay] = true   -- (laid over the whole member: its parts hang on it)
		for _, key in ipairs(Party.FLIP_OVERLAY) do
			Party.FlipAdd(rawget(overlay, key))
		end
	end
	local made = Party.of[frame]
	if made then
		Party.FlipAdd(made.number)
		Party.FlipAdd(made.entry and made.entry.band and made.entry.band.mid)
	end
	return F.list, overlay
end

-- a member mirrored or turned back as wanted now (out of combat)
function Party.Flip(frame)
	local on = Party.Flipped(frame)
	local F = Party.flip
	if not on and not F.frames[frame] then
		return
	end
	F.frames[frame] = on or nil
	local list, overlay = Party.FlipParts(frame)
	for _, r in ipairs(list) do
		Party.FlipRegion(r, on, frame)
	end
	local made = Party.of[frame]
	Party.FlipJustify(rawget(frame, "Name"), on)
	Party.FlipJustify(made and made.number, on)
	Party.FlipCoords(rawget(frame, "Texture"), on)
	Party.FlipCoords(rawget(frame, "Flash"), on)
	Party.FlipCoords(type(overlay) == "table" and rawget(overlay, "Status") or nil, on)
	-- (MelloUI Frames' picture: flipped as it is laid)
	if M.Frames then
		M.Frames.Party(frame)
	end
end

-- every member and stand-in in its sharp art, and every one mirrored before (out of combat)
function Party.FlipAll()
	for frame in pairs(Party.art) do
		Party.Flip(frame)
	end
	for frame in pairs(Party.flip.frames) do
		if not Party.art[frame] then
			Party.Flip(frame)
		end
	end
	-- (the Default skin: every member and stand-in made, in the game's own art)
	if Party.GameArt() then
		for frame in pairs(Party.of) do
			if not (Party.art[frame] or Party.flip.frames[frame]) then
				Party.Flip(frame)
			end
		end
	end
end

-- (Group Frames' party Designer, MelloUI_GroupFrames/GroupDesignerPage.lua) whether the party portraits are mirrored,
-- and a part's place turned round -- the Designer shows and takes a mirrored member's places as they stand and keeps
-- them the game's way round (nil: nil; a new table)
function M:PartyFlipped()
	return (self.isEnabled and self.db and self.db.partyFlip and Party.Wanted()) and true or false
end

function M:MirrorPlace(t)
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in pairs(t) do
		out[k] = v
	end
	if type(out.point) == "string" then
		out.point = Party.MIRROR[out.point] or out.point
	end
	if tonumber(out.x) then
		out.x = -tonumber(out.x)
	end
	return out
end

M.Compact, M.Party, M.NameBand = Compact, Party, NameBand   -- (the tests)

-- (Group Frames' "Level" part, MelloUI_GroupFrames/GroupParts.lua) a party
-- member's level text, once made, else nil
function M:PartyLevelText(frame)
	local made = type(frame) == "table" and Party.of[frame]
	return made and made.number or nil
end

-- (Group Frames, GroupParts.lua's Parts:Lay) a party member's name line as
-- the player laid it: the band on the name alone while its name or its level
-- is moved, else on to its level (kept for a member made later); a level the
-- player did not move at its own place on the name's line in the name's font
-- (the name just laid: moved, sized; its part reset; a frame of Group Frames'
-- own, every part laid at its default) -- one the player moved keeps Group
-- Frames' place and size
function M:PartyLine(frame, nameMoved, levelMoved)
	if type(frame) ~= "table" then
		return
	end
	local alone = (nameMoved or levelMoved) and true or nil
	Party.alone[frame] = alone
	M.NameFace.sized[frame] = nameMoved and true or nil   -- (laid in the names' face by Group Frames)
	local made = Party.of[frame]
	if made then
		if not levelMoved then
			Party.Home(frame, made)
		end
		made.moved = levelMoved and true or nil
	end
	Party.Band(frame, alone)
	-- (1.2.4: the parts just laid the game's way round, mirrored again)
	if Party.flip.frames[frame] or Party.Flipped(frame) then
		if InCombatLockdown() then
			Party.Due()
		else
			Party.Flip(frame)
		end
	end
end

-- the party members' parts as their skin is now: the painted skin coming or
-- going (Kit:Cover / Kit:Uncover, the bus's 'cover'), the module on or not
-- (a listener at load: the skin's switch is followed with the module off too)
MelloUI:On("cover", function(group)
	if group == "unitframes" or group == "partyframes" then
		NameBand.All()
	end
	if group == "partyframes" then
		Party.Due()
	end
end, "Unit Frames: name bands and party levels")
-- (Text Shade switched, a profile loaded: the bands as it wants them)
MelloUI:On("setting", function(module, key)
	if module == "Tweaks" and key == "textShade" then
		NameBand.All()
	end
end, "Unit Frames: name bands and Text Shade")
MelloUI:On("restart", NameBand.All, "Unit Frames: name bands and Text Shade")
-- (fr-16) Group Frames hid or gave back the game's party frames: its members dressed as they show now (Party.Members)
MelloUI:On("groupframes", function(what)
	if what == "game" then
		Party.Due()
	end
end, "Unit Frames: party levels")

--------------------------------------------------------------------------------
-- The frames' parts (one-look D5: from the Unit Frames Kit, which fills in
-- its painted pieces through M:SetSkinHooks)
--   M:RingOf(portrait) -> the kit's ring round it while the skin is on, else
--       nil (HealerFrames' debuff glow hugs its rim: Kit:RingRim)
--   M:PartsOf(frame) -> portrait, health, mana, name, circle, number: a
--       portrait-and-bars frame's parts -- the player frame's, a party
--       member's (the game's pool, or a stand-in built like one:
--       ConfigPreview's MakeParty, Group Frames' solo frame) -- read from the
--       game's own keys; the level badge's circle and number the player
--       frame's, a party member's the painted skin's (none without it: its
--       level on the name line stands clear of the frame effects); nil for
--       any other frame. MelloUI.FrameFX splits such a frame's effects
--       (FX.Split: a round form on the ring, the square one on the bars)
--   M:CoverOf(frame, portrait, circle, number) -> ring, orb, disc, number:
--       what stands over a frame effect there (Core/FrameFX.lua draws copies
--       of them over its light -- the user, 2026-10-09: "dont cut anything,
--       just place the effect under"): the portrait's ring (the kit's, else
--       the game's frame art, its ring drawn in it) and the level badge's
--       orb (the kit's, else the game's circle), its disc and its number
--   M:DressStandIn(frame) a party stand-in (ours, the game's member frame's
--       keys and geometry) dressed as a member: its level and band, and the
--       painted skin's dressing while that is on
--   M:ReminderAnchor() -> region, side, reach, far | nil: where the Reminder
--       widget (Core/Reminders.lua) hangs (user, 2026-09-26: "left of the
--       player ring", Above and Right as options, its own mover when the
--       player frame is hidden)
--     region  the player's portrait (PlayerFrame.PlayerFrameContainer.PlayerPortrait)
--     side    the ring's free side, away from the bars and the name: "LEFT"
--     reach   how far the frame's art stands past `region`'s edges, in UI
--             units of region's scale: 4 on the portrait (the ring round
--             it), 13 while the game's PvP badge shows (its circle over the
--             ring's left rim); add it to the gap. Read at each call (ask
--             again at each raise)
--     far     the frame's other end, for the "Right" place: the health bar;
--             nil when there is none
--   nil while the player frame is hidden: the widget takes its own mover
--   then. The kit coming or going is told on the bus's 'cover' (area
--   "unitframes"): anchor again then. Reads no size and makes nothing (no
--   garbage per call).
--------------------------------------------------------------------------------

local REACH = { ring = 4, badge = 13 }   -- the game's ring round its 60 px portrait / its PvP badge circle, past the portrait

-- the player frame's health bar
local function FarEnd(main)
	local bars = main and main.HealthBarsContainer
	return bars and bars.HealthBar or nil
end

function M:RingOf(portrait)
	if not (portrait and Skin.RingOf) then
		return nil
	end
	return Skin.RingOf(portrait)
end

function M:PartsOf(frame)
	if type(frame) ~= "table" then
		return nil
	end
	if frame == M.ScreenPlayer() then
		local c = frame.PlayerFrameContainer
		local content = frame.PlayerFrameContent
		local main = content and content.PlayerFrameContentMain
		local bars = main and main.HealthBarsContainer
		local area = main and main.ManaBarArea
		-- (retail: MelloUI Frames' stand-in circle, Frames.Circle)
		return c and c.PlayerPortrait, bars and bars.HealthBar, area and area.ManaBar, M.ScreenPlayerName(),
			main and (rawget(main, "LevelBackgroundCircle") or (M.Frames and M.Frames.Circle(main, "player"))),
			M.ScreenPlayerLevel()
	end
	-- (a party member's shape: no other frame has these three -- the compact
	-- and Group Frames' buttons no portrait, the pets and target of target no
	-- health bar container)
	local bars = rawget(frame, "HealthBarContainer")
	local health = type(bars) == "table" and rawget(bars, "HealthBar") or nil
	local portrait, mana = rawget(frame, "Portrait"), rawget(frame, "ManaBar")
	if not (portrait and health and mana) then
		return nil
	end
	-- (0.21.3: the painted level circle and number -- the frame effects laid
	-- under them as under the player's: the user's screenshot of 2026-10-13)
	local circle, number
	if Skin.PartyCircle then
		local ok, c, n = pcall(Skin.PartyCircle, frame)
		if ok then
			circle, number = c, n
		end
	end
	return portrait, health, mana, rawget(frame, "Name"), circle, number
end

function M:CoverOf(frame, portrait, circle, number)
	if type(frame) ~= "table" then
		return nil
	end
	local ring = self:RingOf(portrait)
	if not ring then
		local c = rawget(frame, "PlayerFrameContainer")
		ring = (type(c) == "table" and rawget(c, "FrameTexture")) or rawget(frame, "Texture")
	end
	local orb, disc = circle, nil
	-- (MelloUI Frames' badge over the game's circle, unseen under it: the badge is what stands over the light -- the
	-- user's screenshot of 2026-10-20, a heal's light over the level)
	local badge = circle and M.Frames and M.Frames.Over(circle)
	if badge then
		orb = badge
	end
	if circle and Skin.OrbOf then
		local o, d = Skin.OrbOf(circle, number)
		if o then
			orb, disc = o, d
		end
	end
	return ring, orb, disc, number
end

function M:DressStandIn(frame)
	if type(frame) ~= "table" then
		return
	end
	if Party.Wanted() then
		Party.Make(frame)
	end
	Party.Update(frame)
	-- (a stand-in of Group Frames' may be a secure button of its own: its
	-- name's box out of combat)
	if InCombatLockdown() then
		Party.Due()
	else
		Party.Width(frame)
		Party.Art(frame)
		Party.Flip(frame)
	end
	local made = Party.of[frame]
	if made and made.entry then
		NameBand.Sync(made.entry)
	end
	if Skin.DressStandIn then
		Skin.DressStandIn(frame)
	end
end

function M:ReminderAnchor()
	local pf = M.ScreenPlayer()
	if not pf then
		return nil
	end
	-- (a secret or refused answer counts as shown)
	local ok, shown = pcall(pf.IsShown, pf)
	if ok and not Secret(shown) and not shown then
		return nil
	end
	local content = pf.PlayerFrameContent
	local main = content and content.PlayerFrameContentMain
	local container = pf.PlayerFrameContainer
	local portrait = container and container.PlayerPortrait
	if not portrait then
		return nil
	end
	-- the game's PvP badge over the ring's left rim: the widget clears it
	-- (a secret or refused answer: the ring's reach)
	local reach = REACH.ring
	local badge = main and main.PvpBackgroundCircle
	if badge then
		local okB, on = pcall(badge.IsShown, badge)
		if okB and not Secret(on) and on then
			reach = REACH.badge
		end
	end
	return portrait, "LEFT", reach, FarEnd(main)
end


-- (/mello player level, /mello player xp) Level Up's and XP Gain's plays to
-- see them: Tweaks' (one look C13b: they moved there), these words their
-- doorway as before
M.SlashWords = {
	level = function()
		local T = MelloUI.modules.Tweaks
		if T and T.SlashLevel then
			T.SlashLevel()
		end
	end,
	xp = function()
		local T = MelloUI.modules.Tweaks
		if T and T.SlashXP then
			T.SlashXP()
		end
	end,
}

--------------------------------------------------------------------------------
-- Module lifecycle
--------------------------------------------------------------------------------

local function ApplyAll()
	OutOfCombat(function()
		ApplyNames()
		M.NameFace.All()
		ApplyReputationColor()
		ApplyGlows()
	end)
	M:HoldStatusGlows()   -- textures: at once, in combat too
end

-- (one-look D5) the names' bands and the party's levels as the module is now:
-- made out of combat on the switch-on, shown or hidden at once
local function ApplyParts()
	if M.isEnabled then
		OutOfCombat(NameBand.Frames)
	end
	NameBand.All()
	Party.Due()
	Party.Listen()
end

function M:OnInit(db)
	self.db = db
end

local coverWatched = false

-- switched on after the login's PLAYER_ENTERING_WORLD (Core's start-up pass
-- over the login's first frames): that event as it came, to the names'
-- covers' frame (XP Gain's: Tweaks', one look C13b)
function M:OnLoginWorld(...)
	MelloUI:ReplayWorld(Compact.frame, ...)
end

--------------------------------------------------------------------------------
-- MelloUI Frames (2026-10-20, the user: "look at how the original unitframe looks like, take the new art, recreate
-- it exactly how it looks like just with the new borders, make it a single texture and apply it ... you always
-- forget the Party Frames"). The frame pictures of the player, target, focus, their targets of target and the party
-- members, redrawn on the game's own layout in Batch 25's art (Tools/make_icons.py UF_FRAMES: one picture each, the
-- game's ring, slots and borders where the game has them), the level circles the set's badge, and the target's and
-- focus's elite, boss and rare dragons Batch 29's (UF_DRAGONS: round the ring as the game's curl round its own).
-- Each stands exactly where the game's picture stands -- its frame, draw layer and sublevel, its rect -- shown while
-- that one shows (post-hooks on its Show / Hide / SetShown: the vehicle's art, a battle pet's level) and the game's
-- unseen meanwhile (alpha, written once each way, never on a per-frame path). While MelloUI Frames is on and the
-- painted skin leaves the frames (Kit's cover "unitframes"); a party member's while its sharp art is laid (Party.Art).
--------------------------------------------------------------------------------
local Frames = {
	DIR = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Icons\\",
	-- [kind] = { file, the picture's share of its file across and down; `at`: its middle that far from the top left
	-- of the frame's own picture -- the ring's centre on it -- and that size, not on the game picture's rect }
	ART = {
		-- (1.2.4, the frames' bold landings -- Core/FrameFXBold.lua: the user, 2026-10-26, "across the whole unitframe
		-- border, that means also on the top border where the name is") `plate`: its gold rim round the name and the
		-- bars, `edge` its outer edge, as shares of the picture (left, top, right, bottom): M:PlateOf; `cut` its plate's
		-- plain parts (Frames.CUT: M:PlateCut)
		player = { "uf_frame_player", 396 / 512, 142 / 256, plate = { 140 / 396, 26 / 142, 387 / 396, 115.5 / 142 },
			edge = { 140 / 396, 22 / 142, 391 / 396, 120 / 142 }, cut = "player" },
		res = { "uf_frame_player_res", 396 / 512, 148 / 256, plate = { 140 / 396, 26.5 / 148, 388 / 396, 135.5 / 148 },
			edge = { 140 / 396, 23 / 148, 391 / 396, 140 / 148 }, cut = "res" },
		target = { "uf_frame_target", 388 / 512, 136 / 256 },
		small = { "uf_frame_small", 240 / 256, 98 / 128, plate = { 88 / 240, 9.5 / 98, 231 / 240, 72.5 / 98 },
			edge = { 88 / 240, 6 / 98, 234 / 240, 77 / 98 }, cut = "party" },
		badge = { "uf_badge", 1, 1 },
		-- (the dragon round the target's ring: its art 256 texels for 128 units, the ring's centre 159.25 x 33.75 units
		-- into the target's picture, as on its 2x art, 318.5 x 67.5 px)
		elite = { "uf_boss_elite", 1, 1, at = { 159.25, -33.75, 128 } },
		boss = { "uf_boss_boss", 1, 1, at = { 159.25, -33.75, 128 } },
		rare = { "uf_boss_rare", 1, 1, at = { 159.25, -33.75, 128 } },
		-- (2.1.109, the twin -- Frames.Twin, below) the target's and the focus's frame as the player's mirror: the
		-- player's picture drawn flipped (`flip`) at the player's place mirrored on the frame (`lay`: its point on the
		-- art's holder, x, y and its size -- not the game picture's rect), and the dragons round that ring: its centre
		-- 178.5 x 50 into the frame (the player's 53.5 x 50 mirrored on 232), 52 across for the target picture's 49.5
		twin = { "uf_frame_player", 396 / 512, 142 / 256, flip = true, lay = { "TOPRIGHT", -17, -14.5, 198, 71 } },
		twinElite = { "uf_boss_elite", 1, 1, at = { 178.5, -50, 134.5 } },
		twinBoss = { "uf_boss_boss", 1, 1, at = { 178.5, -50, 134.5 } },
		twinRare = { "uf_boss_rare", 1, 1, at = { 178.5, -50, 134.5 } },
	},
	-- [a target-like frame's kind] = the twin's
	TWIN = { target = "twin", elite = "twinElite", boss = "twinBoss", rare = "twinRare" },
	cover = setmetatable({}, { __mode = "k" }),    -- [the game's picture] = ours
	kind = setmetatable({}, { __mode = "k" }),     -- [the game's picture] = the kind it wears (false: none)
	shown = setmetatable({}, { __mode = "k" }),    -- [the game's picture] = whether ours shows (its alpha 0 then)
	dressed = setmetatable({}, { __mode = "k" }),  -- [ours] = the kind laid on it
	copies = setmetatable({}, { __mode = "k" }),   -- [a preview's copy of a frame] = its kind (M:PreviewFrames)
	anchor = setmetatable({}, { __mode = "k" }),   -- [the game's picture] = the picture an `at` kind is laid from
	flip = setmetatable({}, { __mode = "k" }),     -- [the game's picture] = true: ours flipped (a mirrored party member)
	flipped = setmetatable({}, { __mode = "k" }),  -- [ours] = true: laid flipped
	mirrored = setmetatable({}, { __mode = "k" }), -- [a plate's or edge's shares] = their mirror image (M:PlateOf)
	covered = false,
}

function Frames.On()
	-- (1.2.4, the Default skin -- MelloUI.Skin: the game's own frame pictures)
	local skin = rawget(MelloUI, "Skin")
	return M.isEnabled and M.db and M.db.frames ~= false and not Frames.covered and not (skin and skin.IsDefault())
end
-- (the skin switched: the frame pictures in its look, the party members in their art -- the game's own under the
-- Default skin -- out of combat)
MelloUI:On("skin", function()
	if M.isEnabled then
		Frames.Lay()
		Party.Due()
	end
end, Frames)

local function Shown(region)
	local ok, shown = pcall(region.IsShown, region)
	return ok and not Secret(shown) and shown == true
end

-- the boss picture's kind by its atlas: the rare's silver, the boss's winged gold, the elite's gold
function Frames.BossKind(region)
	if type(region) ~= "table" then
		return false
	end
	local ok, atlas = pcall(region.GetAtlas, region)
	atlas = ok and not Secret(atlas) and type(atlas) == "string" and atlas:lower() or ""
	if atlas:find("silver", 1, true) or atlas:find("rare", 1, true) then
		return "rare"
	end
	return atlas:find("winged", 1, true) and "boss" or "elite"
end

-- (retail, the user's own play while WoW Forever is down -- 2026-10-24, never shipped) the level circle: the game's
-- (Forever's frames, Camelot: the level text in it), else -- retail prints the level on the name's line -- a stand-in
-- of ours on the rect Forever's stands on (its template's 39 x 39, the frame's corner), on the level text's layer
-- (ours a sublevel under it: Frames.Make) and drawing nothing itself; while the badge shows on it the level text sits
-- in it in Forever's font, as Camelot's OnLoad lays it, its own anchors back after (Frames.Seat; the names are
-- Centre Names', Places.Name)
Frames.CIRCLE = { size = 39, player = { "BOTTOMLEFT", 13, 7 }, target = { "BOTTOMRIGHT", -13, 7 } }
Frames.stand = setmetatable({}, { __mode = "k" })   -- [the frame's content] = our stand-in
Frames.seat = setmetatable({}, { __mode = "k" })    -- [our stand-in] = { level = text, held = its anchors, font }

function Frames.Circle(main, kind)
	if type(main) ~= "table" then
		return nil
	end
	local game = rawget(main, "LevelBackgroundCircle")
	if game or Frames.stand[main] then
		return game or Frames.stand[main]
	end
	local level = kind == "player" and M.ScreenPlayerLevel() or rawget(main, "LevelText")
	if type(level) ~= "table" or type(main.CreateTexture) ~= "function" then
		return nil
	end
	local okL, layer, sub = pcall(level.GetDrawLayer, level)
	if not (okL and type(layer) == "string" and not Secret(layer)) then
		layer, sub = "OVERLAY", 0
	end
	local at = Frames.CIRCLE[kind]
	local stand = main:CreateTexture(nil, layer, nil, Num(sub) or 0)
	stand:SetSize(Frames.CIRCLE.size, Frames.CIRCLE.size)
	stand:SetPoint(at[1], main, at[1], at[2], at[3])
	Frames.stand[main] = stand
	local ctx = kind == "player" and rawget(M.ScreenPlayer().PlayerFrameContent, "PlayerFrameContentContextual")
	Frames.seat[stand] = { level = level, role = ctx and rawget(ctx, "RoleIcon") or nil }
	return stand
end

-- a region's anchors as they are (to give back)
function Frames.Points(region)
	local points = {}
	for i = 1, region:GetNumPoints() do
		local point, rel, relPoint, x, y = region:GetPoint(i)
		points[i] = { point, rel, relPoint, x, y }
	end
	return points
end

function Frames.Put(region, points)
	region:ClearAllPoints()
	for _, p in ipairs(points) do
		region:SetPoint(p[1], p[2], p[3], p[4], p[5])
	end
end

-- the level text seated in the stand-in while its badge shows, back after; out of combat
-- (the texts of a unit button: once the fight is over, as wanted then)
function Frames.Seat(stand, want)
	local seat = Frames.seat[stand]
	if not seat or (seat.held ~= nil) == want then
		return
	end
	if InCombatLockdown() then
		MelloUI.Schedule:WhenOutOfCombat(function()
			Frames.Seat(stand, Frames.shown[stand] == true)
		end, stand)
		return
	end
	local level = seat.level
	if want then
		local ok, at = pcall(Frames.Points, level)
		if not ok then
			return
		end
		seat.held = { level = at, font = level:GetFontObject() }
		level:ClearAllPoints()
		level:SetPoint("CENTER", stand, "CENTER", 0, -0.5)
		local font = rawget(_G, "WhiteLargeNumberFont") or rawget(_G, "NumberFont_GameLarge")
		if font then
			level:SetFontObject(font)
		end
		if seat.role then
			Frames.OnRoles()
		end
		return
	end
	local held = seat.held
	seat.held = nil
	Frames.Put(level, held.level)
	if held.font then
		level:SetFontObject(held.font)
	end
	-- (the game's rule back: the level hidden while its role icon shows in that place)
	if seat.role then
		local ok, on = pcall(seat.role.IsShown, seat.role)
		if ok and not Secret(on) and on then
			level:Hide()
		end
	end
end

-- (retail, the user's screenshot 2026-10-24: "the level text is missing from the Player unitframes") retail shows your
-- group role in a dungeon where its level text stood and hides the level then (PlayerFrame_UpdateRolesAssigned; Forever
-- never shows that icon): while the level sits in our badge, away from the icon, it is shown again after -- a write on
-- the game's role update, never per frame; the vehicle's art keeps it hidden
Frames.OnRoles = Shared("PlayerFrame_UpdateRolesAssigned (MelloUI Frames' level in its badge)", function()
	for _, seat in pairs(Frames.seat) do
		if seat.role and seat.held and rawget(M.ScreenPlayer(), "state") ~= "vehicle" then
			seat.level:Show()
		end
	end
end)

-- (retail, the user's screenshot 2026-10-24: "the health bars on the Unitframes are still a bit off aswell as the power
-- bar") MelloUI Frames' pictures have their slots where Forever's frames hold the bars -- its Camelot code lays them
-- (PlayerFrame_UpdateHealthBarVisuals / UpdateManaBarVisuals, TargetFrameMixin:OnLoad / UpdateHealthBarVisuals,
-- TargetOfTargetMixin:OnLoad, PetFrameMixin:OnLoad) -- and retail lays them its own way (the player's health bar 5 higher,
-- 2 further left, 19 high). While a frame wears our picture on retail: Camelot's numbers, written as its code writes them
-- (`clear`: its ClearAllPoints first, else that one point replaced); each region's own anchors and size back when the
-- picture goes (MelloUI Frames off), forgotten when the game lays other art there (the vehicle's: its own numbers then);
-- out of combat. Rows: { region, width, height, clear, point, relative, relativePoint, x, y }
-- (the user's dump, 2026-10-24: the boxes at Forever's numbers, the fill still over the slots -- Forever's health bar is
-- 20 high, 3 above its box, its mask the slot's shape; retail's mask cuts no such slot) the player's and target's health
-- bars the slot itself (the box's own rect) and their bars' masks MelloUI's soft one (W.SoftMask, as the party's sharp
-- art has them) on the inside of the bar's slot in our picture (the user's screenshot, 2026-10-24: "the separation line
-- between Hp and mana is not visible", the target's power bar -- Camelot's 134 wide, 4 past its box on each side --
-- "spilling out"): Frames.SOFT's insets from the bar's TOPLEFT and BOTTOMRIGHT, measured on uf_frame_player(_res) /
-- uf_frame_target (2 texels a unit; the player's picture at 17,-14.5 on its 232 x 100 frame, the target's 388 x 136
-- texels on retail's 192 x 67 art at 20,-16.5), rounded inward; the game's mask atlas, size and anchors back after
Frames.BARS = {
	player = { { "hc", 124, 15, false, "TOPLEFT", "parent", "TOPLEFT", 87, -46 },
		{ "health", 124, 15, true, "TOPLEFT", "hc", "TOPLEFT", 0, 0 },
		{ "mana", 124, 10, false, "TOPLEFT", "parent", "TOPLEFT", 87, -61 },
		-- (the class bar while there is one -- retail's AlternatePowerBar, 124 x 9 at 85,-73 -- at the other bars'
		-- x, in the class-resource picture's third slot; `opt`: none, no row)
		{ "alt", 124, 9, false, "TOPLEFT", "parent", "TOPLEFT", 87, -73, opt = true } },
	target = { { "health", 126, 15, true, "TOPLEFT", "hc", "TOPLEFT", 0, 0 },
		{ "hc", 126, 15, false, "BOTTOMRIGHT", "container", "LEFT", 147, -9 },
		{ "mana", 134, nil, true, "TOPRIGHT", "hc", "BOTTOMRIGHT", 4, -1 },
		{ "strip", nil, nil, true, "TOPRIGHT", "main", "TOPRIGHT", -82, -26 } },
	tot = { { "health", nil, nil, true, "BOTTOMRIGHT", "self", "RIGHT", -5, -3 },
		{ "hmask", nil, nil, true, "TOPLEFT", "health", "TOPLEFT", -26, 3 },
		{ "mana", 74, 7, true, "TOPLEFT", "health", "BOTTOMLEFT", -2, -2 } },
	pet = { { "health", nil, nil, true, "BOTTOMLEFT", "portrait", "RIGHT", 3, -4 },
		{ "hmask", nil, nil, true, "TOPLEFT", "health", "TOPLEFT", -26, 3 },
		{ "mana", nil, nil, true, "TOPLEFT", "health", "BOTTOMLEFT", -2, -2 } },
	-- (2.1.109: Frames.Twin) a target-like frame of ours as the player's twin -- the player's own numbers
	-- (Modules/UnitFramesOwn.lua's P.Build: the portrait 60 at 24,-19; the health bar's box 124 x 15 at 87,-46, its
	-- bar 20 high 3 above it; the mana bar 124 x 10 at 87,-61; the values 2 in from their bar's ends; the crown at
	-- 86,-10 and the PvP badge at 25,-50) from the frame's other side. The type band, unseen while the module is on,
	-- stays where the client's build has it (the numeric threat hangs on it). `again`: what the game's code lays its
	-- own way again at each target (TargetFrameMixin:UpdateHealthBarVisuals)
	-- `art`: in MelloUI Frames' picture alone (the painted skin's frame set lays the bars and their masks on its holes)
	twin = { { "portrait", 60, 60, true, "TOPRIGHT", "container", "TOPRIGHT", -24, -19 },
		{ "hc", 124, 15, true, "TOPRIGHT", "main", "TOPRIGHT", -87, -46, again = true },
		{ "health", 124, 20, true, "TOPLEFT", "hc", "TOPLEFT", 0, 3, art = true },
		{ "mana", 124, 10, true, "TOPRIGHT", "main", "TOPRIGHT", -87, -61, art = true },
		{ "hright", nil, nil, true, "RIGHT", "hc", "RIGHT", -2, 0, opt = true },
		{ "mtext", nil, nil, true, "CENTER", "mana", "CENTER", 0, 0, opt = true },
		{ "mright", nil, nil, true, "RIGHT", "mana", "RIGHT", -2, 0, opt = true },
		{ "leader", nil, nil, true, "TOPRIGHT", "ctx", "TOPRIGHT", -86, -10, opt = true },
		{ "guide", nil, nil, true, "TOPRIGHT", "ctx", "TOPRIGHT", -86, -10, opt = true },
		{ "pvp", nil, nil, true, "TOP", "ctx", "TOPRIGHT", -25, -50, opt = true } },
}
-- (2.1.109) the twin's masks, the player's own as P.Build lays them (the bars' two, the same shape either way round):
-- { mask, its atlas, width, height, what it hangs on, x, y from that one's TOPLEFT }
-- (2.1.112; players on Discord, 2026-12-02: "After the last update, target portraits disapeared") the PORTRAIT's mask
-- is not among them any more: it stays the frame's own round one, hung on the portrait's corners as the frame was
-- built, so it follows the portrait to its new place and size by itself. 2.1.109 gave it the player's mask turned
-- left for right by its texture coordinates (SetTexCoord 1, 0, 0, 1): the simulator draws that, and it draws no
-- portraits at all, so what the game made of it was never seen before the release. RULE: a portrait's mask is not
-- re-made, and no mask is turned by its coordinates, until the game itself has shown it
Frames.TWIN_MASKS = {
	{ "hmask", "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Health-Mask", 128, 32, "health", -2, 6, again = true, art = true },
	{ "mmask", "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana-Mask", 128, 16, "mana", -2, 2, art = true },
}
-- (the twin's rows under a frame set: all but the bars')
Frames.BARS.twinSet = {}
for _, row in ipairs(Frames.BARS.twin) do
	if not row.art then
		Frames.BARS.twinSet[#Frames.BARS.twinSet + 1] = row
	end
end
Frames.SOFT = {
	player = { { "hmask", "health", 1.5, -1, -1.5, 1.5 }, { "mmask", "mana", 1.5, -2, -1.5, 0 } },
	res = { { "hmask", "health", 1.5, -0.5, -1, 1.5 }, { "mmask", "mana", 1.5, -1.5, -1, 0.5 },   -- (the class bar's art)
		{ "altmask", "alt", 1.5, -0.5, -1, 0.5 } },   -- (its third slot: 88.5-210 x -73.5..-81.5)
	target = { { "hmask", "health", 3, -1, -3.5, 1.5 }, { "mmask", "mana", 7, -1, -7.5, 1.5 } },
}
Frames.bars = setmetatable({}, { __mode = "k" })   -- [frame] = { regions = { [region] = as the game had it }, masks = ... }
Frames.ART_KINDS = { player = true, res = true, target = true, small = true, twin = true }
Frames.owner = setmetatable({}, { __mode = "k" })  -- [a frame's picture] = the frame (Frames.LayOne)

--------------------------------------------------------------------------------
-- The twin (2.1.109; the user's screenshot of the two frames side by side, 2026-12-01: "people are noticing that the
-- target and player unitframes are not pixel perfect in the modern look"). MelloUI Frames' pictures were drawn on the
-- game's own layout, and the game's target frame is not its player frame's mirror: its picture 4 narrower and 3 less
-- high, 2 further in and 1.5 further down; its ring 2.5 smaller; its health bar 2 higher and its mana bar 1. So while
-- MelloUI Frames dresses them, the target's and the focus's frame of ours (Modules/UnitFramesTarget.lua) wear the
-- player's picture flipped at the player's place mirrored (ART.twin, its dragons ART.twinElite ...), and their parts
-- stand where the player's stand, from the other side, in the player's masks (BARS.twin, TWIN_MASKS: Frames.Bars).
-- Their parts are ours -- never protected -- so they are laid in a fight too: the game's code, run on ours, lays the
-- health bar's box and mask its own way again at each target, and ours follow it (Frames.OnClassification). Each part
-- as it was first found comes back when MelloUI Frames goes (the Default skin, the painted skin, the switch). The
-- game's own target frame (ours not standing) keeps the game's layout and the target's picture; so does retail, whose
-- frames are laid their own way (BARS.target). The configurator's copies follow (M:PreviewTwin: Core/ConfigPreview.lua)
--

-- Under the painted skin (Oldschool's frame sets, Modules/KitSets.lua of MelloUI_Oldschool) the same frames wear the
-- player's PAINTING mirrored, and the set lays the bars on its holes itself: there Unit Frames lays the rest alone --
-- the portrait, the health bar's box (the values hang on it), the crown and the badge (BARS.twinSet) -- told by the
-- skin as its set comes and goes (M:LayTwins; its hook Twin(frame)). One of the two holds a frame's parts at a time:
-- the skin covers the frames before its set is laid, and takes the set off before it uncovers them.
--------------------------------------------------------------------------------

-- (2.1.112; players on Discord, 2026-12-02: "After the last update, target portraits disapeared", "the target frame
-- headshots are missing"; the user: "Modern is also missing them") THE TWIN IS OFF, in every look: the target's and
-- the focus's frame are laid as up to 2.1.108 -- the game's layout, the target's own picture or painting. With the
-- twin their portrait was gone in the game, in Modern and in Oldschool alike; the Default skin, which never had the
-- twin, kept it. The simulator showed the twin right but draws no portraits, and no real game was looked at before
-- 2.1.109. What of the twin's lay loses the portrait is NOT known: its mask, re-made into the player's and turned by
-- its texture coordinates, is the one thing of it only the game can get wrong, and is left alone now (TWIN_MASKS) --
-- unproven. Not on again until a real game has shown the portrait with it, in Modern and in Oldschool (the painted
-- skin asks M:TwinWanted). docs/plans/unitframe-twins.md
Frames.TWIN_WANTED = false

function M:TwinWanted()
	return Frames.TWIN_WANTED == true
end

-- whether MelloUI Frames lays target-like frames as the player's twin now
function Frames.TwinOn()
	return (Frames.TWIN_WANTED and Frames.On() and not Frames.Retail()) and true or false
end

-- how `frame` is laid as the player's twin now -- "art": in MelloUI Frames' picture; "set": in the painted skin's
-- frame set -- or false: not a target-like frame of ours, or neither dresses it
function Frames.Twin(frame)
	local U = MelloUI.Units
	if not Frames.TWIN_WANTED or not (U and U.mine and U.mine[frame] and rawget(frame, "TargetFrameContainer") ~= nil)
		or Frames.Retail() then
		return false
	end
	if Frames.On() then
		return "art"
	end
	if M.isEnabled and Skin.Twin then
		local ok, on = pcall(Skin.Twin, frame)
		if ok and on then
			return "set"
		end
	end
	return false
end

function M:PreviewTwin()
	return Frames.TwinOn()
end

-- (the painted skin: its frame set laid on the target-like frames, or taken off them -- their parts as wanted now)
function M:LayTwins()
	for _, frame in ipairs(TargetLikeFrames()) do
		if type(frame) == "table" then
			Frames.Bars(frame)
		end
	end
end

-- retail's frames: the player's has no level circle (Forever's Camelot templates add one)
function Frames.Retail()
	local pf = M.ScreenPlayer()
	local content = type(pf) == "table" and rawget(pf, "PlayerFrameContent")
	local main = content and rawget(content, "PlayerFrameContentMain")
	return type(main) == "table" and rawget(main, "LevelBackgroundCircle") == nil
end

-- a frame's bars and what they hang from, by the rows' names
function Frames.BarParts(frame)
	if frame == M.ScreenPlayer() then
		local content = rawget(frame, "PlayerFrameContent")
		local main = content and rawget(content, "PlayerFrameContentMain")
		local hc = main and rawget(main, "HealthBarsContainer")
		local area = main and rawget(main, "ManaBarArea")
		local mana = area and rawget(area, "ManaBar")
		-- (the class bar the game has on now: its own key on the player frame, read only)
		local alt = rawget(frame, "activeAlternatePowerBar")
		alt = type(alt) == "table" and alt or nil
		return "player", { hc = hc, health = hc and rawget(hc, "HealthBar"), hmask = hc and rawget(hc, "HealthBarMask"),
			mana = mana, mmask = mana and rawget(mana, "ManaBarMask"), alt = alt, altmask = alt and rawget(alt, "PowerBarMask") }
	end
	if frame == rawget(_G, "PetFrame") or frame == M.ScreenPet() then
		return "pet", { portrait = M.PetPart("portrait"), health = M.PetPart("health"),
			hmask = M.PetPart("healthMask"), mana = M.PetPart("mana") }
	end
	local c = rawget(frame, "TargetFrameContainer")
	if c then
		local content = rawget(frame, "TargetFrameContent")
		local main = content and rawget(content, "TargetFrameContentMain")
		local hc = main and rawget(main, "HealthBarsContainer")
		local mana = main and rawget(main, "ManaBar")
		-- (2.1.109: the twin's -- the portrait and its mask, the values, the crown and the PvP badge)
		local ctx = content and rawget(content, "TargetFrameContentContextual")
		return "target", { container = c, main = main, hc = hc, health = hc and rawget(hc, "HealthBar"),
			hmask = hc and rawget(hc, "HealthBarMask"), mana = mana, mmask = mana and rawget(mana, "ManaBarMask"),
			strip = main and rawget(main, "ReputationColor"), portrait = rawget(c, "Portrait"),
			hright = hc and rawget(hc, "RightText"),
			mtext = mana and rawget(mana, "ManaBarText"), mright = mana and rawget(mana, "RightText"), ctx = ctx,
			leader = ctx and rawget(ctx, "LeaderIcon"), guide = ctx and rawget(ctx, "GuideIcon"),
			pvp = ctx and rawget(ctx, "PvpIcon") }
	end
	local health = rawget(frame, "HealthBar")
	return "tot", { self = frame, health = health, hmask = type(health) == "table" and rawget(health, "HealthBarMask") or nil,
		mana = rawget(frame, "ManaBar") }
end

-- each row's region with what it hangs from (none missing), or nil
function Frames.BarRows(kind, parts)
	local rows = {}
	for _, row in ipairs(Frames.BARS[kind]) do
		local r = parts[row[1]]
		local rel = type(r) == "table" and type(r.SetPoint) == "function"
			and (row[6] == "parent" and r:GetParent() or parts[row[6]]) or nil
		if type(rel) == "table" then
			rows[#rows + 1] = { r, rel, row }
		elseif not row.opt then
			return nil
		end
	end
	return rows
end

-- a mask as the game had it, kept the first time ours is laid on it (false: its anchors refused)
function Frames.HoldMask(held, mask)
	if held.masks[mask] then
		return true
	end
	local okP, points = pcall(Frames.Points, mask)
	local okA, atlas = pcall(mask.GetAtlas, mask)
	if not okP then
		return false
	end
	held.masks[mask] = { points = points, w = mask:GetWidth(), h = mask:GetHeight(),
		atlas = okA and not Secret(atlas) and type(atlas) == "string" and atlas ~= "" and atlas or nil }
	return true
end

-- (2.1.109) the twin's masks on a frame's parts: { mask, what it hangs on, its row } each (none missing); under a frame
-- set (`mode` "set") none: the set cuts the bars' masks to its holes itself
function Frames.TwinMasks(parts, mode)
	local list = {}
	for _, row in ipairs(Frames.TWIN_MASKS) do
		local mask, rel = parts[row[1]], parts[row[5]]
		if type(mask) == "table" and type(rel) == "table" and type(mask.SetAtlas) == "function"
			and not (row.art and mode == "set") then
			list[#list + 1] = { mask, rel, row }
		end
	end
	return list
end

-- a frame's parts as the game had them (`art`: the game's own art is there -- other art, the vehicle's, laid its own),
-- its fills' soft ends off; a twin given back: the game's code lays the health bar's box and mask for the unit there
-- now, as it does at each target (ours is not on then: Frames.OnClassification leaves it), the name as wide as its box
function Frames.BarsBack(frame, held, art)
	if art then
		for r, at in pairs(held.regions) do
			if at.w then
				r:SetWidth(at.w)
			end
			if at.h then
				r:SetHeight(at.h)
			end
			Frames.Put(r, at.points)
		end
		for mask, at in pairs(held.masks) do
			if at.atlas then
				mask:SetAtlas(at.atlas, true)
			end
			mask:SetSize(at.w, at.h)
			Frames.Put(mask, at.points)
		end
	end
	for _, fill in ipairs(held.fills) do
		MelloUI.Widgets.SoftEndsOwn(fill, false)
	end
	if held.twin and art and type(frame.CheckClassification) == "function" then
		pcall(frame.CheckClassification, frame)
		ApplyNames()
	end
end

-- the frame's bars as wanted now (`again`: the game laid its own again -- ToPlayerArt, a new target -- ours written
-- again: a twin's `again` rows and masks alone, the rest of it is never the game's to lay)
function Frames.Bars(frame, again)
	-- (2.1.109) a twin's parts are ours, never protected: laid, and given back, in a fight too
	local mode = Frames.Twin(frame)
	local twin = mode and true or false
	local held = Frames.bars[frame]
	local ours = twin or (held and held.twin) or false
	if InCombatLockdown() and not ours then
		MelloUI.Schedule:WhenOutOfCombat(function()
			Frames.Bars(frame, true)
		end, frame)
		return
	end
	local worn, art = false, false
	if ours then
		-- (its one picture, asked without a list: this runs at each target; a frame set's painting is on while the
		-- skin says so)
		local c = rawget(frame, "TargetFrameContainer")
		local tex = type(c) == "table" and rawget(c, "FrameTexture") or nil
		if tex then
			worn, art = mode == "set" or Frames.shown[tex] == true, Shown(tex)
		end
	else
		for _, pair in ipairs(Frames.Regions(frame)) do
			if pair[1] and Frames.ART_KINDS[pair[2]] then
				worn = worn or Frames.shown[pair[1]] == true
				art = art or Shown(pair[1])
			end
		end
	end
	local want = worn and (twin or Frames.Retail())
	-- (a twin laid the other way -- for the picture, now for a frame set, or back: all of it given back first)
	if held and (not want or (held.twin and held.mode ~= mode)) then
		Frames.bars[frame] = nil
		-- (a twin's frame has no other art: its parts back whatever the painted skin did with its picture)
		Frames.BarsBack(frame, held, art or held.twin)
		-- (the give-back runs the frame's own CheckClassification: a hook of it may have laid the frame anew)
		held = Frames.bars[frame]
	end
	if not want then
		return
	end
	if held and not again then
		return
	end
	-- (a twin laid before: what the game's code laid again alone, from the lists made the first time)
	local only = (twin and held and held.rows) and true or false
	local rows, soft, masks
	if only then
		rows, soft, masks = held.rows, held.soft, held.tmasks
	else
		local kind, parts = Frames.BarParts(frame)
		if twin then
			kind = mode == "set" and "twinSet" or "twin"
		end
		rows = Frames.BarRows(kind, parts)
		if not rows then
			return
		end
		local alt = frame == M.ScreenPlayer() and rawget(frame, "PlayerFrameContainer")
		alt = alt and rawget(alt, "AlternatePowerFrameTexture")
		soft = Frames.SoftOf((alt and Shown(alt)) and "res" or kind, parts)
		masks = twin and Frames.TwinMasks(parts, mode) or Frames.NO_MASKS
	end
	-- (each region's own as the game had it, taken the first time it is laid: a class bar that comes later too)
	held = held or { regions = {}, masks = {}, fills = {} }
	Frames.bars[frame] = held
	for _, e in ipairs(rows) do
		local r, row = e[1], e[3]
		if not held.regions[r] then
			local ok, points = pcall(Frames.Points, r)
			if not ok then
				return
			end
			held.regions[r] = { points = points, w = row[2] and r:GetWidth() or nil, h = row[3] and r:GetHeight() or nil }
		end
	end
	for _, pair in ipairs(soft) do
		local mask = pair[1]
		local had = held.masks[mask]
		if not Frames.HoldMask(held, mask) then
			return
		end
		if not had then
			local okF, fill = pcall(pair[2].GetStatusBarTexture, pair[2])
			if okF and type(fill) == "table" then
				held.fills[#held.fills + 1] = fill
			end
		end
	end
	for _, e in ipairs(masks) do
		if not Frames.HoldMask(held, e[1]) then
			return
		end
	end
	if twin then
		held.twin, held.mode, held.rows, held.soft, held.tmasks = true, mode, rows, soft, masks
	end
	for _, e in ipairs(rows) do
		local r, rel, row = e[1], e[2], e[3]
		if not only or row.again then
			if row[2] then
				r:SetWidth(row[2])
			end
			if row[3] then
				r:SetHeight(row[3])
			end
			if row[4] then
				r:ClearAllPoints()
			end
			r:SetPoint(row[5], rel, row[7], row[8], row[9])
		end
	end
	for _, pair in ipairs(soft) do
		local mask, bar, at = pair[1], pair[2], pair[3]
		MelloUI.Widgets.SoftMask(mask, bar)
		mask:ClearAllPoints()
		mask:SetPoint("TOPLEFT", bar, "TOPLEFT", at[3], at[4])
		mask:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", at[5], at[6])
	end
	-- (2.1.109) the twin's masks: the player's own atlas at its size and place
	for _, e in ipairs(masks) do
		local mask, rel, row = e[1], e[2], e[3]
		if not only or row.again then
			mask:SetAtlas(row[2], true)
			mask:SetSize(row[3], row[4])
			mask:ClearAllPoints()
			mask:SetPoint("TOPLEFT", rel, "TOPLEFT", row[6], row[7])
		end
	end
	for _, fill in ipairs(held.fills) do
		MelloUI.Widgets.SoftEndsOwn(fill, true)
	end
	-- (a twin first laid: its name as wide as the box it is centred on now -- Centre Names reads the box's width)
	if twin and not only then
		ApplyNames()
	end
end
Frames.NO_MASKS = {}

-- a kind's soft masks: { mask, its bar, its row } each (none missing; none for a kind without them)
function Frames.SoftOf(kind, parts)
	local list = {}
	for _, row in ipairs(Frames.SOFT[kind] or {}) do
		local mask, bar = parts[row[1]], parts[row[2]]
		if type(mask) == "table" and type(bar) == "table" and type(bar.GetStatusBarTexture) == "function" then
			list[#list + 1] = { mask, bar, row }
		end
	end
	return list
end

Frames.OnPlayerArt = Shared("PlayerFrame_ToPlayerArt (MelloUI Frames' bars, the Default skin's sharp pictures)", function()
	local pf = M.ScreenPlayer()
	if Frames.bars[pf] then
		Frames.Bars(pf, true)
	end
	-- (fr-12: the game laid its pictures' atlases again -- the frame's, the glow's)
	Frames.SharpPlayer()
end)
-- (fr-12: the vehicle's art -- the game lays the glow's atlas again; the vehicle's own picture stays as laid)
Frames.OnVehicleArt = Shared("PlayerFrame_ToVehicleArt (the Default skin's sharp pictures)", function()
	Frames.SharpPlayer()
end)

-- a frame's pictures and the kind each wears
function Frames.Regions(frame)
	if frame == M.ScreenPlayer() then
		local c, content = rawget(frame, "PlayerFrameContainer"), rawget(frame, "PlayerFrameContent")
		local main = content and content.PlayerFrameContentMain
		return { { c and c.FrameTexture, "player" }, { c and c.AlternatePowerFrameTexture, "res" },
			{ Frames.Circle(main, "player"), "badge" } }
	end
	local c, content = rawget(frame, "TargetFrameContainer"), rawget(frame, "TargetFrameContent")
	if c then
		local main = content and content.TargetFrameContentMain
		-- (2.1.109: a twin wears the player's picture, its dragon laid from the frame's own corner)
		if Frames.Twin(frame) == "art" then
			return { { c.FrameTexture, "twin" }, { Frames.Circle(main, "target"), "badge" },
				{ c.BossPortraitFrameTexture, Frames.TWIN[Frames.BossKind(c.BossPortraitFrameTexture)], c } }
		end
		return { { c.FrameTexture, "target" }, { Frames.Circle(main, "target"), "badge" },
			{ c.BossPortraitFrameTexture, Frames.BossKind(c.BossPortraitFrameTexture), c.FrameTexture } }
	end
	-- (the pet's -- PetFrameTexture, the target of target's art -- and a target of target's)
	return { { frame == rawget(_G, "PetFrame") and rawget(_G, "PetFrameTexture") or rawget(frame, "FrameTexture"), "small" } }
end

Frames.OnShown = Shared("Show / Hide on a frame picture MelloUI Frames stands on", function(region)
	Frames.Follow(region)
end)

-- whether a text of the frame's regions (...) is drawn on that layer and sublevel
function Frames.TextAt(layer, sub, ...)
	for i = 1, select("#", ...) do
		local r = select(i, ...)
		if r.GetObjectType and r:GetObjectType() == "FontString" then
			local l2, s2 = r:GetDrawLayer()
			if l2 == layer and (Num(s2) or 0) == sub then
				return true
			end
		end
	end
	return false
end

-- ours on a game picture: made once, in its frame at its layer and sublevel; its Show / Hide followed from then on
function Frames.Make(region)
	local okP, parent = pcall(region.GetParent, region)
	if not (okP and type(parent) == "table" and parent.CreateTexture) then
		return nil
	end
	local okL, layer, sub = pcall(region.GetDrawLayer, region)
	if not (okL and type(layer) == "string" and not Secret(layer)) then
		layer, sub = "BACKGROUND", 0
	end
	sub = Num(sub) or 0
	-- (a text of its frame on its very layer and sublevel -- the party member's name, the target's level -- stays
	-- over ours, as over the game's picture: ours a sublevel lower then; read once, as it is made)
	local okT, text = pcall(Frames.TextAt, layer, sub, parent:GetRegions())
	if okT and text then
		sub = math.max(-8, sub - 1)
	end
	local ours = parent:CreateTexture(nil, layer, nil, sub)
	ours:Hide()
	-- (1.2.4, lk-11) the frame's art under Dark Mode, as the game's picture it stands on: the kit's shade, the Unit
	-- Frames area's brightness (Modules/DarkMode.lua)
	if MelloUI.Kit and MelloUI.Kit.RegisterTexture then
		MelloUI.Kit:RegisterTexture(ours)
	end
	Frames.cover[region] = ours
	Frames.Watch(region)
	return ours
end

-- (the user's retail screenshot, 2026-10-24: the class-resource frame in the game's own art) a game picture's Show /
-- Hide followed from the first time it is given a kind -- not only once ours is made on it: one the game shows later
-- (the class-resource art, shown when the class bar comes) is covered then
Frames.watched = setmetatable({}, { __mode = "k" })
function Frames.Watch(region)
	if Frames.watched[region] then
		return
	end
	Frames.watched[region] = true
	for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
		hooksecurefunc(region, method, Frames.OnShown)
	end
end

-- its picture and place for a kind (laid again only when the kind changes, or the picture's flip: a party member
-- mirrored, Party.Flip)
function Frames.Dress(ours, region, kind)
	local art = Frames.ART[kind]
	-- (2.1.109: a kind drawn flipped -- the twin's -- turns the picture's own flip round)
	local flip = (Frames.flip[region] or false) ~= (art.flip or false)
	if Frames.dressed[ours] == kind and (Frames.flipped[ours] or false) == flip then
		return
	end
	Frames.dressed[ours] = kind
	Frames.flipped[ours] = flip or nil
	ours:ClearAllPoints()
	local at, from, lay = art.at, Frames.anchor[region], art.lay
	if at and from then
		ours:SetSize(at[3], at[3])
		ours:SetPoint("CENTER", from, "TOPLEFT", at[1], at[2])
	elseif lay then
		-- (2.1.109: at its own place on the art's holder, which is the frame's rect)
		ours:SetSize(lay[4], lay[5])
		ours:SetPoint(lay[1], ours:GetParent(), lay[1], lay[2], lay[3])
	else
		ours:SetAllPoints(region)
	end
	-- (2026-10-21) laid: the level badge from its copy for its size (MelloUI.Icons), the frames' pictures as they are
	if flip then
		MelloUI.Icons.Set(ours, Frames.DIR .. art[1], nil, art[2], 0, 0, art[3])
	else
		MelloUI.Icons.Set(ours, Frames.DIR .. art[1], nil, 0, art[2], 0, art[3])
	end
end

-- ours shown while wanted and the game's picture shows; the game's unseen meanwhile
function Frames.Follow(region)
	local kind = Frames.kind[region]
	local want = (kind and Frames.On() and Shown(region)) and true or false
	local ours = Frames.cover[region]
	if want and not ours then
		ours = Frames.Make(region)
		want = ours ~= nil
	end
	if ours then
		if want then
			Frames.Dress(ours, region, kind)
		end
		ours:SetShown(want)
	end
	if (Frames.shown[region] or false) ~= want then
		Frames.shown[region] = want
		region:SetAlpha(want and 0 or 1)
	end
	if Frames.seat[region] then
		Frames.Seat(region, want)
	end
	-- (retail: the frame's bars where our picture has their slots, Frames.Bars; 2.1.109: a twin's parts, laid or
	-- given back)
	local owner = Frames.owner[region]
	if owner and (Frames.Retail() or Frames.bars[owner] or Frames.Twin(owner)) then
		Frames.Bars(owner)
	end
end

function Frames.Set(region, kind, from)
	if type(region) == "table" and region.SetAlpha then
		Frames.kind[region] = kind or false
		Frames.anchor[region] = from
		if kind then
			Frames.Watch(region)
		end
		Frames.Follow(region)
	end
end

-- ours on a game picture while it shows (the frame effects lay it over their light: M:CoverOf), else nil
function Frames.Over(region)
	return Frames.shown[region] and Frames.cover[region] or nil
end

function Frames.LayOne(frame)
	for _, pair in ipairs(Frames.Regions(frame)) do
		if pair[1] and Frames.ART_KINDS[pair[2]] then
			Frames.owner[pair[1]] = frame
		end
		Frames.Set(pair[1], pair[2], pair[3])
	end
end

-- a party member's picture: ours while its sharp art is laid (Party.Art; the game's own art has another shape)
function Frames.Party(member)
	local tex = rawget(member, "Texture")
	if type(tex) == "table" then
		Frames.flip[tex] = Party.Flipped(member) or nil
	end
	Frames.Set(tex, Party.art[member] and "small" or false)
end

-- a plate's shares (left, top, right, bottom) mirrored left for right: made once each
function Frames.Mirrored(shares)
	if type(shares) ~= "table" then
		return shares
	end
	local m = Frames.mirrored[shares]
	if not m then
		m = { 1 - shares[3], shares[2], 1 - shares[1], shares[4] }
		Frames.mirrored[shares] = m
	end
	return m
end

-- (1.2.4, the Default skin -- the user, 2026-10-29: "its healing animations need to fit that specific unitframe") the
-- game's own frame pictures, measured on the Forever client's art (1.60.1's c60 set: a texel a unit), from the
-- picture's top left: its size; its ring's middle and size round the gold's dark rim (the effects' ring, as FX.Split
-- reads one round a portrait); its plate's gold rim round the name and the bars; that plate's outer edge (left, top,
-- right, bottom). The game's portrait is not in its ring's middle on every frame -- the player's 2 units right of it,
-- a party member's 2.5, the target of target's and the pet's 1.5 right and down; the target's and focus's in it --
-- so the effects take the ring from the picture. The same names draw retail's art on the retail client (its layout
-- the same sizes); a picture not listed (a vehicle's, a rare's) leaves FX.Split's reading as it was. `cut`: its plate's
-- plain parts (Frames.CUT: M:PlateCut)
Frames.GAME = {
	["ui-hud-unitframe-party-portraiton"] = { 120, 49, ring = { 22, 22, 42 }, plate = { 35, 4, 117, 38 },
		edge = { 35, 4, 117, 39 }, cut = "party" },
	["ui-hud-unitframe-player-portraiton"] = { 198, 71, ring = { 35, 34, 67 }, plate = { 57, 12, 195, 61 },
		edge = { 57, 11, 196, 61 }, cut = "gamePlayer" },
	["ui-hud-unitframe-player-portraiton-classresource"] = { 198, 74, ring = { 35, 34, 67 }, plate = { 57, 12, 195, 69 },
		edge = { 57, 11, 196, 71 }, cut = "gameRes" },
	["ui-hud-unitframe-target-portraiton"] = { 194, 68, ring = { 158, 32, 65 }, plate = { 2, 8, 135, 55 },
		edge = { 1, 8, 135, 57 } },
	["ui-hud-unitframe-target-minusmob-portraiton"] = { 163, 57, ring = { 135, 27, 55 }, plate = { 1, 7, 115, 47 },
		edge = { 1, 7, 115, 49 } },
}
-- (the target of target's and the pet's picture: the party's own layout, measured the same to the texel)
Frames.GAME["ui-hud-unitframe-targetoftarget-portraiton"] = Frames.GAME["ui-hud-unitframe-party-portraiton"]
-- (1.2.4, fr-10 / fr-11: the meter's tab on the party's and the player's plate end, Modules/Meter.lua) a plate's plain
-- parts, in texels of its picture drawn two a unit (W x H; MelloUI Frames' pictures and Forever's sharp c60 members --
-- the party's 2x twin, uiunitframe2xc60's player pictures -- measured): a bar slot's fill, the top and bottom rims'
-- runs (a rim the same all along), the free end's rim run (the same all down) and its two corners -- each a box (left,
-- right, top, bottom). The game's own party picture and its sharp twin are cut as MelloUI Frames' (their one layout)
Frames.CUT = {
	party = { 240, 98, fill = { 150, 152, 44, 48 }, top = { 150, 152, 6, 13 }, bottom = { 150, 152, 70, 77 },
		edge = { 227, 234, 16, 29 }, topEnd = { 227, 234, 6, 13 }, bottomEnd = { 227, 234, 70, 77 } },
	player = { 396, 142, fill = { 250, 252, 78, 86 }, top = { 250, 252, 22, 29 }, bottom = { 250, 252, 113, 120 },
		edge = { 384, 391, 34, 47 }, topEnd = { 384, 391, 22, 29 }, bottomEnd = { 384, 391, 113, 120 } },
	res = { 396, 148, fill = { 250, 252, 78, 86 }, top = { 250, 252, 23, 30 }, bottom = { 250, 252, 133, 140 },
		edge = { 384, 391, 34, 47 }, topEnd = { 384, 391, 23, 30 }, bottomEnd = { 384, 391, 133, 140 } },
	gamePlayer = { 396, 142, fill = { 250, 252, 78, 86 }, top = { 250, 252, 22, 29 }, bottom = { 250, 252, 115, 122 },
		edge = { 385, 392, 34, 47 }, topEnd = { 385, 392, 22, 29 }, bottomEnd = { 385, 392, 115, 122 } },
	gameRes = { 396, 148, fill = { 250, 252, 78, 86 }, top = { 250, 252, 22, 29 }, bottom = { 250, 252, 134, 141 },
		edge = { 385, 392, 34, 47 }, topEnd = { 385, 392, 22, 29 }, bottomEnd = { 385, 392, 134, 141 } },
}
-- [an entry] = { plate, edge, ring } as shares of its picture (the ring: x, y, its size of the width), and mirrored
Frames.gameShares = {}

function Frames.GameShares(e)
	local s = Frames.gameShares[e]
	if not s then
		local w, h = e[1], e[2]
		local function Box(q)
			return { q[1] / w, q[2] / h, q[3] / w, q[4] / h }
		end
		s = { Box(e.plate), Box(e.edge), { e.ring[1] / w, e.ring[2] / h, e.ring[3] / w } }
		s.mirror = { Frames.Mirrored(s[1]), Frames.Mirrored(s[2]), { 1 - s[3][1], s[3][2], s[3][3] } }
		Frames.gameShares[e] = s
	end
	return s
end

-- a frame's game pictures, two at most (the player's art and its class resource art; a target of target's or the
-- pet's; a party member's or a stand-in's): read, nothing made
function Frames.GamePictures(frame)
	if frame == M.ScreenPlayer() then
		local c = rawget(frame, "PlayerFrameContainer")
		return c and rawget(c, "FrameTexture"), c and rawget(c, "AlternatePowerFrameTexture")
	end
	local c = rawget(frame, "TargetFrameContainer")
	if type(c) == "table" then
		return rawget(c, "FrameTexture")
	end
	return frame == rawget(_G, "PetFrame") and rawget(_G, "PetFrameTexture") or rawget(frame, "FrameTexture"),
		rawget(frame, "Texture")
end

-- a game picture's measured shares while it shows (Frames.GAME's by its atlas -- a mirrored party member's the one
-- Party.FlipCoords laid as its sheet, the Default skin's sharp party picture the one it stands for; a secret or
-- unlisted one: nil) and that atlas (lower case: its Frames.GAME key)
function Frames.GameShown(tex)
	if type(tex) ~= "table" or type(tex.GetAtlas) ~= "function" or not Shown(tex) then
		return nil
	end
	local ok, atlas = pcall(tex.GetAtlas, tex)
	if not (ok and not Secret(atlas) and type(atlas) == "string" and atlas ~= "") then
		local rec = Party.flip.coords[tex]
		atlas = (type(rec) == "table" and rec.atlas) or Party.sharp[tex]
	end
	atlas = type(atlas) == "string" and atlas:lower() or nil
	local e = atlas and Frames.GAME[atlas]
	if not e then
		return nil
	end
	return Frames.GameShares(e), atlas
end

-- the game's own picture `frame` wears now, while the Default skin shows it -- the picture, its plate, edge and ring
-- (shares of it: Frames.GAME's; a party member Flip Horizontally mirrors, mirrored) and its atlas (Frames.GAME's key)
-- -- or nil. Its atlas read, never written
function Frames.GameOf(frame)
	local skin = rawget(MelloUI, "Skin")
	if not (skin and skin.IsDefault()) then
		return nil
	end
	local a, b = Frames.GamePictures(frame)
	local tex = a
	local s, atlas = Frames.GameShown(a)
	if not s then
		tex = b
		s, atlas = Frames.GameShown(b)
	end
	if not s then
		return nil
	end
	if Party.flip.frames[frame] then
		s = s.mirror
	end
	return tex, s[1], s[2], s[3], atlas
end

-- (1.2.4, the frames' bold landings) a frame's picture of ours with a plate -- the picture, its plate's rim and outer
-- edge (shares of it: ART's plate, edge) -- or nil: FX.Split's plate (its border lit on that rim, the bold parts on
-- the whole frame) and the afterimages' copy (Core/FrameFXBold.lua). The Default skin: the game's own picture
-- (Frames.GameOf), its ring's shares a fourth answer, its atlas a fifth
function M:PlateOf(frame)
	if type(frame) ~= "table" then
		return nil
	end
	-- (2.1.58: Oldschool's frame set's painting, where one dresses the frame -- the effects light its own rim)
	if Skin.PlateOf then
		local ok, pic, plate, edge = pcall(Skin.PlateOf, frame)
		if ok and pic then
			return pic, plate, edge
		end
	end
	if not Frames.On() then
		return Frames.GameOf(frame)
	end
	local regions = Party.art[frame] and { { rawget(frame, "Texture"), "small" } } or Frames.Regions(frame)
	for _, pair in ipairs(regions) do
		local ours = pair[1] and Frames.Over(pair[1])
		local art = ours and Frames.ART[Frames.dressed[ours]]
		if art and art.plate then
			-- (1.2.4: a mirrored party member's picture flipped, its plate on the other side)
			if Frames.flipped[ours] then
				return ours, Frames.Mirrored(art.plate), Frames.Mirrored(art.edge)
			end
			return ours, art.plate, art.edge
		end
	end
	return nil
end

-- (1.2.4, fr-10 / fr-11: the meter's values in a tab on a frame's plate end, Modules/Meter.lua -- the user's pick A,
-- 2026-10-30, for the party; "you forgot the DPS meter numbers on the Player Unitframe", for yours) a party member's,
-- a stand-in's or the player's plate as its picture shows it now: the picture, its plate's outer edge (shares of it:
-- left, top, right, bottom; mirrored while Flip Horizontally mirrors the member), whether mirrored, the file that
-- picture is drawn from with its place there (left, right, top, bottom; never mirrored) and its plate's plain parts
-- in it (Frames.CUT), so the tab is cut from the very same rims. Else nil, and true while the painted skin draws the
-- frame itself (its bars have no picture of a plate to read). Read, nothing written
function M:PlateCut(frame)
	local tex, _, edge, _, atlas = self:PlateOf(frame)
	if not (tex and edge) then
		return nil, Covered(frame == M.ScreenPlayer() and "unitframes" or "partyframes")
	end
	local mirrored = Party.flip.frames[frame] and true or false
	if Frames.On() then
		local art = Frames.ART[Frames.dressed[tex]]
		local cut = art and Frames.CUT[art.cut]
		if not cut then
			return nil
		end
		return tex, edge, mirrored, Frames.DIR .. art[1], 0, art[2], 0, art[3], cut
	end
	-- (the Default skin: the game's own picture -- its sharp one while laid -- the party's twin, the player's own 2x
	-- member: Frames.SharpOf -- else the game's atlas)
	local e = atlas and Frames.GAME[atlas]
	local cut = e and Frames.CUT[e.cut]
	if not cut then
		return nil
	end
	local file, c = Frames.SharpOf(tex)
	if file then
		return tex, edge, mirrored, file, c[1], c[2], c[3], c[4], cut
	end
	local get = C_Texture and C_Texture.GetAtlasInfo
	local ok, info = false, nil
	if get then
		ok, info = pcall(get, atlas)
	end
	if ok and type(info) == "table" and info.file and Num(info.leftTexCoord) and Num(info.rightTexCoord)
		and Num(info.topTexCoord) and Num(info.bottomTexCoord) then
		return tex, edge, mirrored, info.file, info.leftTexCoord, info.rightTexCoord, info.topTexCoord,
			info.bottomTexCoord, cut
	end
	return nil
end

-- (after 2.0.0, fr-12; the user's pick, after fr-07's party: "Default's player frame drawn from the 2x art so it
-- stays sharp")
-- under the Default skin the player frame's own pictures wear their sharp member, as the party's do: the game's 1x
-- c60 pictures drawn from the very same element's Forever c60-2x member on uiunitframe2xc60 (fileID 8036209, 2048 x
-- 1024, the party's sheet; the client's UiTextureAtlasMember rows -- the same drawing at two texels a unit, measured
-- against the 1x members in output/fr12_sketch), laid as its file and coordinates on the game's own picture, its size,
-- place, layer and shown state the game's: the frame (43920), its class-resource twin (43921), the vehicle's (43923),
-- the rest / combat glow (43994) and the level circle (43926). The other states keep the game's own picture (the
-- vehicle's glow and the threat flash have no c60 member; the threat flash stays hidden while the module is on). Only
-- on the Forever client (Party.Sharp: its c60 party atlases), while the module is on; the game's atlas back else. The
-- effects and the meter's tab read a sharp picture as the atlas it stands for (Party.sharp: Frames.GameShown,
-- Frames.SharpOf). Laid at once -- texture writes, never protected -- as the game lays its atlases again (ToPlayerArt /
-- ToVehicleArt: an art swap, never per frame) and at each lay (the login, a skin switch, the module on / off)
Frames.SHARP = {
	["ui-hud-unitframe-player-portraiton"] = { "UI-HUD-UnitFrame-Player-PortraitOn",
		{ 1203 / 2048, 1599 / 2048, 1 / 1024, 143 / 1024 } },
	["ui-hud-unitframe-player-portraiton-classresource"] = { "UI-HUD-UnitFrame-Player-PortraitOn-ClassResource",
		{ 805 / 2048, 1201 / 2048, 1 / 1024, 149 / 1024 } },
	["ui-hud-unitframe-player-portraiton-vehicle"] = { "UI-HUD-UnitFrame-Player-PortraitOn-Vehicle",
		{ 1 / 2048, 405 / 2048, 1 / 1024, 169 / 1024 } },
	["ui-hud-unitframe-player-portraiton-status"] = { "UI-HUD-UnitFrame-Player-PortraitOn-Status",
		{ 1 / 2048, 397 / 2048, 171 / 1024, 313 / 1024 } },
	["ui-hud-unitframe-smallcircle"] = { "UI-HUD-UnitFrame-SmallCircle",
		{ 1951 / 2048, 2029 / 2048, 171 / 1024, 249 / 1024 } },
}
-- the player frame's pictures that may wear one, by their keys from PlayerFrame (read, never written)
Frames.SHARP_AT = { { "PlayerFrameContainer", "FrameTexture" }, { "PlayerFrameContainer", "AlternatePowerFrameTexture" },
	{ "PlayerFrameContainer", "VehicleFrameTexture" }, { "PlayerFrameContent", "PlayerFrameContentMain", "StatusTexture" },
	{ "PlayerFrameContent", "PlayerFrameContentMain", "LevelBackgroundCircle" } }

-- one picture as wanted: its sharp member while wanted and its atlas has one (laid again after the game laid its
-- atlas), the game's atlas back when it no longer is
function Frames.SharpOne(tex, want)
	if type(tex) ~= "table" or type(tex.GetAtlas) ~= "function" then
		return
	end
	local okA, atlas = pcall(tex.GetAtlas, tex)
	atlas = (okA and not Secret(atlas) and type(atlas) == "string" and atlas ~= "") and atlas:lower() or nil
	local had = Party.sharp[tex]
	local s = Frames.SHARP[atlas or had or ""]
	if want and s then
		if atlas then
			local c = s[2]
			tex:SetTexture(Party.SHARP.file)
			tex:SetTexCoord(c[1], c[2], c[3], c[4])
			Party.sharp[tex] = atlas
		end
	elseif had then
		Party.sharp[tex] = nil
		local back = Frames.SHARP[had]
		if atlas == nil and back then
			tex:SetAtlas(back[1])
		end
	end
end

function Frames.SharpPlayer()
	local pf = M.ScreenPlayer()
	if type(pf) ~= "table" then
		return
	end
	local skin = rawget(MelloUI, "Skin")
	local want = (M.isEnabled and skin and skin.IsDefault() and Party.Sharp()) and true or false
	for _, path in ipairs(Frames.SHARP_AT) do
		local t = pf
		for _, key in ipairs(path) do
			t = type(t) == "table" and rawget(t, key) or nil
		end
		Frames.SharpOne(t, want)
	end
end

-- the sharp picture laid on a game picture -- its file and coordinates (left, right, top, bottom) -- or nil
function Frames.SharpOf(tex)
	local atlas = Party.sharp[tex]
	local s = atlas and Frames.SHARP[atlas]
	if s then
		return Party.SHARP.file, s[2]
	end
	if atlas then
		return Party.SharpArt()
	end
	return nil
end

function Frames.Lay()
	Frames.SharpPlayer()
	for _, frame in ipairs({ M.ScreenPlayer(), M.ScreenTarget(), M.ScreenFocus(), M.ScreenToT(),
		M.ScreenFocusToT(), M.ScreenPet() }) do
		if type(frame) == "table" then
			Frames.LayOne(frame)
		end
	end
	for member in pairs(Party.art) do
		Frames.Party(member)
	end
	for copy, key in pairs(Frames.copies) do
		Frames.LayCopy(copy, key)
	end
end

-- (the target's and focus's boss picture: the game lays it as the unit's classification is read)
Frames.OnClassification = Shared("CheckClassification on the target / focus frame (MelloUI Frames' wing)", function(frame)
	if Frames.On() then
		Frames.LayOne(frame)
	end
	-- (retail's CheckClassification lays the health bar again at each target: ours again, Frames.Bars; 2.1.109: a
	-- twin's box -- under the painted skin's frame set too, where MelloUI Frames is not on)
	if Frames.bars[frame] then
		Frames.Bars(frame, true)
	end
end)

-- (each target-like frame on the screen hooked once: the game's, or ours -- fr-17 -- standing in; again as ours comes)
Frames.classHooked = setmetatable({}, { __mode = "k" })
function Frames.HookClassification()
	for _, frame in ipairs(TargetLikeFrames()) do
		if type(frame) == "table" and type(frame.CheckClassification) == "function" and not Frames.classHooked[frame] then
			Frames.classHooked[frame] = true
			hooksecurefunc(frame, "CheckClassification", Frames.OnClassification)
		end
	end
end

function Frames.Start()
	Frames.HookClassification()
	if not Frames.hooked then
		Frames.hooked = true
		-- (retail: the level in its badge past the role icon, the player's bars after the game lays them)
		-- (fr-17: through MelloUI.Units -- the game's frame kept away skipped, ours as it lays its art)
		M.UnitsHook("PlayerFrame_UpdateRolesAssigned", Frames.OnRoles)
		M.UnitsHook("PlayerFrame_ToPlayerArt", Frames.OnPlayerArt)
		M.UnitsHook("PlayerFrame_ToVehicleArt", Frames.OnVehicleArt)
	end
	Frames.Lay()
end
-- (0.25.0; the user, 2026-10-20: "the preview should ALWAYS represent the actual look of it") the configurator's
-- copy of a game frame (Core/ConfigPreview.lua Copy.Make: its art, level circle and boss picture as the game's) wears
-- what the real frame wears: the same kinds on its pictures, laid with the real frames and as the switch moves
function Frames.LayCopy(f, key)
	local art = rawget(f, "art")
	-- (2.1.109: the target's copy the player's twin while the real frames are; its parts follow, Copy.Shape)
	local twin = key == "target" and Frames.TwinOn()
	Frames.Set(art, key == "player" and "player" or (key == "pet" and "small") or (twin and "twin") or "target")
	Frames.Set(rawget(f, "circle"), "badge")
	local boss = rawget(f, "boss")
	if boss then
		local kind = Frames.BossKind(boss)
		Frames.Set(boss, twin and Frames.TWIN[kind] or kind, twin and f or art)
	end
end

function M:PreviewFrames(f, key)
	if type(f) ~= "table" then
		return
	end
	Frames.copies[f] = key
	Frames.LayCopy(f, key)
end

M.Frames = Frames   -- (the tests, the dumps)

-- (fr-17) the player frame of ours stands in from the login's own frame, before any module dresses a frame
-- (Modules/UnitFramesOwn.lua); on and off with the module after that
function M:OnLoginFrame()
	local U = MelloUI.Units
	if U then
		U.P.Start(true)
		-- (stage 2: the target frame and its target of target; stage 3: the focus's; stage 4: the pet's)
		for _, kind in pairs(OwnKinds()) do
			kind.Start(true)
		end
	end
end

function M:OnEnable(db)
	self.db = db
	local U = MelloUI.Units
	if U then
		-- (the login's pass of the modules -- its frames, or a module first switched on in it: nothing to ask)
		local login = (MelloUI:LoggingIn() or MelloUI.initializingModules) and true or false
		U.P.Start(login)
		for _, kind in pairs(OwnKinds()) do
			kind.Start(login)
		end
	end
	InstallHooks()
	InstallNameHooks()
	RefreshNames(db.nameFormat or "both")
	if not coverWatched and MelloUI.Kit then
		coverWatched = true
		MelloUI.Kit:OnCover(function(group, covered)
			if group == "unitframes" and not covered and M.isEnabled then
				ApplyNames()
			end
			-- (MelloUI Frames give way to the painted skin's frames, and come back)
			if group == "unitframes" then
				Frames.covered = covered and true or false
				Frames.Lay()
			end
			-- (the painted skin takes the party or leaves it: the art as wanted then)
			if group == "partyframes" then
				Party.Due()
			end
		end)
		-- (the party's members as the game makes them: a post-hook, the
		-- pool's members swept out of combat -- their levels made on a
		-- member's first show)
		local pf = PartyFrame
		if pf and type(pf.InitializePartyMemberFrames) == "function" then
			hooksecurefunc(pf, "InitializePartyMemberFrames", Party.Due)
		end
		-- (fr-17) the player frame of ours come or gone after the switch (a fight held it): the look on the frame
		-- that stands now
		MelloUI:On("units", function()
			if M.isEnabled then
				RefreshNames(M.db.nameFormat or "both")
				ApplyAll()
				ApplyParts()
				Frames.HookClassification()
				Frames.Lay()
			end
		end, M)
	end
	ApplyAll()
	ApplyParts()
	M:HealNumbers()
	-- (MelloUI Frames: the painted skin's cover as it stands now, then laid)
	local K = MelloUI.Kit
	Frames.covered = (type(K) == "table" and type(K.IsOn) == "function" and K:IsOn("unitframes")) and true or false
	Frames.Start()
	M.CastDetach()
end

-- (2.1.95) Detach Cast Bar: the target's cast bar MelloUI's own while the row is on (Modules/CastBars.lua)
function M.CastDetach()
	local cast = MelloUI.TargetCast
	if cast then
		cast.Set(M.isEnabled and M.db and M.db.detachTargetCast == true)
	end
end

function M:OnDisable()
	-- (fr-17: ours away, the game's player frame given back -- out of a fight)
	local U = MelloUI.Units
	if U then
		U.P.Stop()
		for _, kind in pairs(OwnKinds()) do
			kind.Stop()
		end
	end
	RefreshNames("both")   -- the game's full names back (first: the covers' release never waits on the rest)
	ApplyParts()
	ApplyAll()
	Frames.Lay()   -- (isEnabled is false: the game's art back)
	M.CastDetach()
end

--------------------------------------------------------------------------------
-- The target of target's switch (2.1.13; the user, 2026-11-07: "we are missing the unitframe of target of target in
-- every single theme", then "Yes, switch it on"). Ours shows only with the game's frame (Modules/UnitFramesTarget.lua),
-- and the game's only with its setting on: showTargetOfTarget, for the focus's target too.
-- Written at PLAYER_LOGOUT only (a /reload fires it too), never while playing: CVAR_UPDATE is synchronous, so a write
-- from here would run the game's own callback in MelloUI's taint (TargetOfTargetMixin:OnTargetOfTargetCVarChanged: the
-- frame's OnUpdate set, its rule run). In the next fight that rule would compare a secret value and be refused its
-- Show, every frame. Read at the next load, the game's frame takes the setting clean.
-- The game's own box (Options > Gameplay > Combat) is the same setting: ticked there, the row follows, so nothing is
-- put back at the logout. Unit Frames off: the player's own value back at the logout (MelloUI:HoldCVar's note).
--------------------------------------------------------------------------------

do
	local CVAR = "showTargetOfTarget"

	local function Want(db)
		return db.targetOfTarget == false and "0" or "1"
	end

	-- (the row changed: nothing written now)
	function M.ToTChanged(db)
		if MelloUI:CVarText(CVAR) ~= Want(db) then
			MelloUI:AskReload("Target of Target: type /reload to apply the change.")
		end
	end

	local frame = CreateFrame("Frame")
	frame:RegisterEvent("PLAYER_LOGOUT")
	frame:RegisterEvent("CVAR_UPDATE")
	Perf.SetScript(frame, "OnEvent", Shared("the target of target's switch", function(_, event, name, value)
		if event == "PLAYER_LOGOUT" then
			local db = MelloUI.db and MelloUI:GetModuleDB("UnitFrames")
			if db then
				MelloUI:HoldCVar(db, CVAR, "savedToT", MelloUI:IsModuleEnabled("UnitFrames") and true or false, Want(db))
			end
			return
		end
		if Secret(name) or Secret(value) or name ~= CVAR then
			return
		end
		-- (the game's own box: only while its window shows, so a load's or another addon's write is not the player's)
		local panel, db = rawget(_G, "SettingsPanel"), M.db
		local on = value == "1"
		if M.isEnabled and db and panel and panel:IsShown() and (db.targetOfTarget ~= false) ~= on then
			MelloUI:NotifySettingChanged("UnitFrames", "targetOfTarget", on)
		end
	end, "script"))
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	if key == "targetOfTarget" then
		M.ToTChanged(db)
		return
	end
	if key == "detachTargetCast" then
		M.CastDetach()
		return
	end
	if key == "nameFormat" then
		RefreshNames(value or "both")
		return
	end
	if key == "frames" then
		Frames.Lay()
		-- (a client without the sharp party art lays its layout only under the picture: retail, Party.ArtOf)
		if not Party.Sharp() then
			Party.Due()
		end
		return
	end
	if key == "partyFlip" then
		Party.Due()
		return
	end
	if key == "hideHealNumbers" then
		M:HealNumbers()   -- (off: the hook stays, asking one question a UNIT_COMBAT)
		return
	end
	if key == "parts" then
		-- (the names; the values are Bar Text's, on the bus's 'setting')
		ApplyNames()
		return
	end
	ApplyAll()
end
