--------------------------------------------------------------------------------
-- MelloUI - Buffs & Debuffs
--
-- MelloUI's own buff and debuff rows (user, 2026-09-23: "both, 5 then 4" --
-- the target frame, enemy nameplates and your own buffs), drawn by the
-- game's AuraContainer: MelloUI names the unit and the kind of aura and
-- styles each button once, the game fills and updates the rows itself. No
-- aura is ever read here, so the rows keep working in combat, when the
-- game hides aura data from addons (/mello auras on this client,
-- 2026-09-23: the whole container API is there; a dispel border goes
-- through AddDispelTypeTexture).
--
--   * your buffs: buffs, then debuffs on their own row, where the game's
--     buff bar stands, or beside the column under the minimap (Attach To
--     The Minimap Column, below), or under the player frame in the target
--     rows' look (Attach To The Player Frame, 0.20.1); right-click cancels
--     a buff; the weapon buffs first on the first line (MelloUI's own
--     buttons, 0.20.1: Weapon below). The game's buff and debuff bars are hidden with
--     the game's own visibility driver (out of combat only) and come back
--     while Edit Mode is open, so they can still be moved there.
--   * target: debuffs, then buffs, in the game's own aura place under the
--     target frame. The game's row is made invisible, not hidden, so the
--     target frame's layout (the cast bar under the auras) stays the game's.
--   * enemy nameplates: your debuffs, with the plate's own debuff filter, in
--     the place of the game's debuff row (invisible, still laid out, so the
--     Nameplates module's crowd-control icon keeps its place above it).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Area = MelloUI.Area   -- (2.1.6: the target's rows and those on the player frame are the Unit Frames area's, the
                            -- nameplates' rows the Nameplates area's)

-- (fr-17) the player frame on the screen -- MelloUI's own while it stands in (MelloUI.Units, Modules/UnitFramesOwn.lua),
-- else the game's -- and the game's update hooks through it (a world without that file: the game's frame, a plain hook)
local function ScreenPlayer()
	local U = MelloUI.Units
	return U and U.Player() or _G.PlayerFrame
end
local Perf = MelloUI.Perf:Scope("Auras")
local hooksecurefunc = Perf.hooksecurefunc

-- (2.1.30) where your rows stand, from the two switches: the player frame first (it wins over the column), then the
-- minimap column, else free (the game's buff bar's place, moved in Edit Layout)
local function AnchorOf(db)
	db = db or {}
	if db.playerFrame then
		return "frame"
	elseif db.playerColumn then
		return "minimap"
	end
	return "free"
end

-- (2.1.30) Move Them: Edit Layout opened on your rows' plate, its eye on (a kept "hidden" let go), so they are
-- there to drag (the plate is the game's Buffs', which the rows hang from while free)
local function MoveThem()
	local entry = BuffFrame and MelloUI.MoverEntry and MelloUI:MoverEntry(BuffFrame) or nil
	local EL = MelloUI.EditLayout
	local K = type(EL) == "table" and EL.Picker or nil
	if entry and K and K.ShowEntry then
		K.ShowEntry(entry)
	end
	MelloUI:StartEditLayout("configurator", entry and entry.key or nil)
end

local M = MelloUI:RegisterModule("Auras", {
	title = "Buffs & Debuffs",
	desc = "Your own buff and debuff rows on the target frame, enemy nameplates and at your buffs, drawn by the game so they keep working in combat.",
	icon = "Interface\\Icons\\Spell_Holy_WordFortitude",
	flavour = "Buffs and debuffs in rows of your own, drawn by the game itself, so they never go dark in a fight.",
	-- (one look Q9, the user 2026-10-15: no master switch -- the three rows'
	-- own switches, Your Buffs And Debuffs, Target Frame and Enemy Nameplates,
	-- are the switches; Core.lua's MERGES turns them off for a save whose
	-- master was off, so nothing changes on screen for it)
	tweak = { label = "Buffs & Debuffs", desc = "MelloUI's own rows of buffs and debuffs: yours in place of the game's buff bar, the target's under its frame, your debuffs on enemy nameplates.", order = 1, always = true },
	-- (one look, the user's A, 2026-10-16) its switches: the installer's
	-- Buffs & Debuffs switch writes the three together, a setup that turns the
	-- feature off turns the three off, and Everything Off holds them off
	-- (Core/Installer.lua's "rows" kind, Core.lua's FreshProfileText).
	-- Auras.qolFolded: the master's fold done (MERGES; no default, so a
	-- profile's text made since carries it, and one from before is folded)
	switches = { "player", "target", "nameplates" },
	defaults = {
		player = true,
		-- (your rows' layout: set by Unit Frames > Buffs & Debuffs > Layout's
		-- rows, Tweaks' Buff Layout, while these rows show -- 0.19.9)
		playerSize = 30,
		playerPerRow = 12,
		playerSpacing = 6,
		playerGrow = "left",
		playerNewRows = "down",
		playerColumn = true,
		playerFrame = false,
		playerFrameSize = 22,   -- (the target rows' size)
		playerFrameGrow = "right",
		-- (2.1.10: Separate Debuffs: the debuffs' own block, its own layout)
		separateDebuffs = false,
		debuffSize = 30,
		debuffPerRow = 12,
		debuffSpacing = 6,
		debuffGrow = "left",
		debuffNewRows = "down",
		target = true,
		targetSize = 22,
		targetOnlyMine = false,
		nameplates = true,
		nameplateSize = 20,
		nameplateOnlyMine = true,   -- (2.1.19) the row is "your debuffs": the game's plate filter shows everyone's
		textFont = "shared",
		timePlace = "below",        -- (2.1.54) your rows' time: under the icon, above it or on it
		plateTimePlace = "middle",  -- (2.1.54) the nameplates' debuffs' time: on the icon, as before, or above or under it
		-- (2.1.54) the type borders (DISPEL): your rows' and the target's debuffs as before, the rest until picked
		dispelPlayer = true, untypedPlayer = false, buffTypePlayer = false,
		dispelTarget = true, untypedTarget = false, buffTypeTarget = false, stealableTarget = false,
		dispelPlates = false, untypedPlates = false,
	},
	options = {
		{ type = "header", name = "Your Buffs" },
		{ type = "toggle", key = "player", name = "Your Buffs And Debuffs",
		  desc = "MelloUI's own rows for your buffs and debuffs, in place of the game's. Right-click a buff to cancel it." },
		-- (2.1.30; the user, 2026-11-09: "First you enable them, then you can choose where to anchor them, Anchor to
		-- Minimap, Anchor to UnitFrame or Free") one choice over Attach To The Minimap Column and Attach To The Player
		-- Frame (their keys kept: read by `get`, written by OnSettingChanged)
		{ type = "dropdown", key = "playerAnchor", name = "Anchor",
		  values = { { value = "minimap", label = "Minimap" }, { value = "frame", label = "Unit Frame" },
			{ value = "free", label = "Free" } },
		  get = function(db) return AnchorOf(db) end,
		  desc = "Where your buffs and debuffs stand. Minimap: beside the minimap, moving with it. Unit Frame: under your player frame. Free: anywhere, moved in Edit Layout." },
		{ type = "button", name = "Move Them", text = "Edit Layout",
		  hint = "drag your buffs and debuffs",
		  desc = "Opens Edit Layout, with your buffs and debuffs shown so you can drag them where you want.",
		  onClick = function() MoveThem() end },
		{ type = "dropdown", key = "playerFrameGrow", parent = "playerFrame", name = "Direction",
		  values = { { value = "right", label = "Left To Right" }, { value = "left", label = "Right To Left" } },
		  desc = "Which way your icons run under the player frame." },
		{ type = "slider", key = "playerFrameSize", parent = "playerFrame", name = "Icon Size On The Frame", min = 14, max = 36, step = 1,
		  desc = "The size of your buff and debuff icons under the player frame." },
		-- (2.1.30; the user, 2026-11-09: "i want a automatic Splitting of Buffs Container and Debuff container ... the
		-- sizing, spacing, per row, grow, New rows should be a thing that people can adjust separatelly") your debuffs
		-- always a block of their own (Separate Debuffs gone), their rows on the page beside the buffs'
		{ type = "slider", key = "debuffSize", name = "Debuff Icon Size", min = 15, max = 60, step = 1,
		  search = "debuffs apart place position move rows",
		  desc = "The size of your debuff icons." },
		{ type = "slider", key = "debuffSpacing", name = "Debuff Spacing", min = 5, max = 15, step = 1,
		  desc = "The space between your debuff icons." },
		{ type = "slider", key = "debuffPerRow", name = "Debuffs Per Row", min = 1, max = 16, step = 1,
		  desc = "How many debuffs fit in a row before a new row starts." },
		{ type = "dropdown", key = "debuffGrow", name = "Debuff Grow",
		  values = { { value = "left", label = "Left" }, { value = "right", label = "Right" } },
		  desc = "Which way a row of debuffs grows." },
		{ type = "dropdown", key = "debuffNewRows", name = "Debuff New Rows",
		  values = { { value = "down", label = "Down" }, { value = "up", label = "Up" } },
		  desc = "Which way new rows of debuffs go." },
		-- (2.1.54; the user, 2026-11-15: "colour the Borders depending on the Debuff / Buff Type") DISPEL's settings
		{ type = "toggle", key = "dispelPlayer", name = "Debuff Type Borders",
		  search = "dispel magic curse poison disease bleed colour color border type",
		  desc = "A border in your debuffs' type colour: Magic blue, Curse purple, Disease orange, Poison green, Bleed red." },
		{ type = "toggle", key = "untypedPlayer", parent = "dispelPlayer", name = "Untyped Debuffs Too",
		  desc = "A border on your debuffs that have no type too, such as physical ones." },
		-- (2.1.54; the user, 2026-11-16, of their own buffs with Anchor: Free: "the free anchor buffs are not affected")
		{ type = "toggle", key = "buffTypePlayer", name = "Buff Type Borders",
		  search = "dispel magic colour color border type buff",
		  desc = "A border in your buffs' type colour too, such as blue for Magic ones." },
		{ type = "header", name = "Target" },
		{ type = "toggle", key = "target", name = "Target Frame",
		  desc = "Your target's debuffs and buffs under the target frame, in MelloUI's look." },
		{ type = "slider", key = "targetSize", parent = "target", name = "Icon Size", min = 14, max = 36, step = 1,
		  desc = "The size of your target's buff and debuff icons." },
		{ type = "toggle", key = "targetOnlyMine", parent = "target", name = "Only My Debuffs",
		  desc = "Only the debuffs you put on your target." },
		{ type = "toggle", key = "dispelTarget", parent = "target", name = "Debuff Type Borders",
		  search = "dispel magic curse poison disease bleed colour color border type",
		  desc = "A border in your target's debuffs' type colour: Magic blue, Curse purple, Disease orange, Poison green, Bleed red." },
		{ type = "toggle", key = "untypedTarget", parent = "dispelTarget", name = "Untyped Debuffs Too",
		  desc = "A border on your target's debuffs that have no type too, such as physical ones." },
		{ type = "toggle", key = "buffTypeTarget", parent = "target", name = "Buff Type Borders",
		  search = "dispel purge steal spellsteal magic colour color border type",
		  desc = "A border in your target's buffs' type colour, so you see the Magic buffs you can purge or steal." },
		{ type = "toggle", key = "stealableTarget", parent = "buffTypeTarget", name = "Only Stealable",
		  desc = "Only the buffs a mage can steal get their border." },
		{ type = "header", name = "Nameplates" },
		{ type = "toggle", key = "nameplates", name = "Enemy Nameplates",
		  desc = "Your debuffs on enemy nameplates, in MelloUI's look." },
		{ type = "slider", key = "nameplateSize", parent = "nameplates", name = "Icon Size", min = 12, max = 32, step = 1,
		  desc = "The size of your debuff icons on nameplates." },
		-- (2.1.19; the user, 2026-11-08: "Your Debuffs show debuffs from everybody, make a checkbox on them to ONLY show
		-- your own debuffs on the nameplates")
		{ type = "toggle", key = "nameplateOnlyMine", parent = "nameplates", name = "Only My Debuffs",
		  desc = "Only the debuffs you put on enemies. Off: every debuff the game shows on their nameplates." },
		-- (2.1.54; the user, 2026-11-15: "i also want the same option for the Nameplates") their own Timer Position
		{ type = "dropdown", key = "plateTimePlace", parent = "nameplates", name = "Timer Position",
		  values = { { value = "middle", label = "On The Icon" }, { value = "above", label = "Above The Icon" },
			{ value = "below", label = "Under The Icon" } },
		  search = "time timer duration left above below under",
		  desc = "Where the time left stands on the debuff icons on enemy nameplates." },
		{ type = "toggle", key = "dispelPlates", parent = "nameplates", name = "Debuff Type Borders",
		  search = "dispel magic curse poison disease bleed colour color border type",
		  desc = "A border in the debuffs' type colour on enemy nameplates: Magic blue, Curse purple, Disease orange, Poison green, Bleed red." },
		{ type = "toggle", key = "untypedPlates", parent = "dispelPlates", name = "Untyped Debuffs Too",
		  desc = "A border on the nameplates' debuffs that have no type too, such as physical ones." },
		{ type = "dropdown", key = "textFont", name = "Buff Numbers Font", values = MelloUI.FontFaces,
		  desc = "The font of timers and stacks on MelloUI's buffs and debuffs. Shared: the numbers font." },
		-- (2.1.54; BaQstein, Discord 2026-11-15: "more settings for the buff and debuff timer. I would love to put them
		-- above the icon") your rows' and your debuffs' block's time; the rows under the player frame keep theirs on the icon
		{ type = "dropdown", key = "timePlace", name = "Timer Position",
		  values = { { value = "below", label = "Under The Icon" }, { value = "above", label = "Above The Icon" },
			{ value = "middle", label = "On The Icon" } },
		  search = "time timer duration left above below under",
		  desc = "Where the time left stands on your buff and debuff icons." },
	},
})

local function Try(fn, ...)
	local ok = pcall(fn, ...)
	return ok
end

M.AnchorOf, M.MoveThem = AnchorOf, MoveThem


-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret

-- the client's aura container there to be made: asked once (its probe is a
-- frame), and only once a row is wanted (one look Q9: the module is on for
-- everyone, so with all three rows off nothing at all is made)
local function Available()
	if M.available == nil then
		M.available = (AnchorUtil and AnchorUtil.FlowLayoutAxis and AuraContainerSortMethod and AuraContainerSortDirection
			and pcall(CreateFrame, "AuraContainer", nil, nil, "CustomAuraContainerTemplate")) and true or false
	end
	return M.available
end

--------------------------------------------------------------------------------
-- Buttons: set up once, when the container makes each one
--------------------------------------------------------------------------------

-- The texts sized to the icon (user, 2026-09-23: the game's number font at
-- its own size dwarfed a 20 px nameplate icon): the time a little under half
-- the icon, the stacks a little smaller, the game's number face, outlined
local texts = setmetatable({}, { __mode = "k" })   -- [button] = { time, count }

-- (one look C11: their own face, Buff Numbers Font; Shared the game's number face)
local function NumberFace()
	local db = M.db or MelloUI:GetModuleDB("Auras")
	return MelloUI:FaceOf(db and db.textFont)
		or NumberFontNormal and NumberFontNormal.GetFont and NumberFontNormal:GetFont() or "Fonts\\ARIALN.TTF"
end

-- (2.1.20) an icon's time in the middle of it, as the rows draw it -- the face, its size for the icon's, the outline:
-- the one rule, the Personal Display's Big Cooldowns' too (the user, 2026-11-08: "the duration text is looking the
-- same as it does on the debuffs")
function M.TimeFont(fs, size)
	Try(fs.SetFont, fs, NumberFace(), math.max(8, math.floor(size * 0.46 + 0.5)), "OUTLINE")
end

local function SizeTexts(button, size)
	local t = texts[button]
	if not t then
		return
	end
	-- (2.1.117) on the Book's rings, while Buff Numbers Font follows the UI ("shared"), the Design Standard's roles
	-- (BuffDuration, BuffStackCount: Noto Sans, outlined, light over the world); a face the player picked wins
	local Design = MelloUI.Design
	local db = M.db or MelloUI:GetModuleDB("Auras")
	local roles = t.bookOn and Design and Design:Ready() and (not db or db.textFont == nil or db.textFont == "shared")
	if roles and t.outside then
		Design:Text(t.time, "BuffDuration", "OW", "PrimaryText")
	elseif t.outside then
		Try(t.time.SetFont, t.time, NumberFace(), 11, "OUTLINE")
	else
		M.TimeFont(t.time, size)
	end
	if roles then
		Design:Text(t.count, "BuffStackCount", "OW", "PrimaryText")
	else
		Try(t.count.SetFont, t.count, NumberFace(), math.max(8, math.floor(size * 0.4 + 0.5)), "OUTLINE")
	end
end

-- (2.1.54; BaQstein: "put them above the icon") an icon's time on its place: a row with a Timer Position of its own
-- (`timeKey`: yours and your debuffs' block "timePlace", the nameplates' "plateTimePlace" -- the user: "i also want the
-- same option for the Nameplates") where its setting puts it -- under, above or on the icon, the setting's default
-- while it holds none -- the other rows' where they keep it (on the icon); outside the icon at the small fixed size, on
-- it at the icon's (SizeTexts)
local TIME_DEFAULT = { timePlace = "below", plateTimePlace = "middle" }
local function LayTime(button)
	local t = texts[button]
	if not t then
		return
	end
	local place = "middle"
	if t.timeKey then
		place = M.db and M.db[t.timeKey]
		if place ~= "below" and place ~= "above" and place ~= "middle" then
			place = TIME_DEFAULT[t.timeKey] or "below"
		end
	end
	local time = t.time
	time:ClearAllPoints()
	if place == "below" then
		time:SetPoint("TOP", button, "BOTTOM", 0, -2)
	elseif place == "above" then
		time:SetPoint("BOTTOM", button, "TOP", 0, 2)
	else
		time:SetPoint("CENTER", button, "CENTER", 0, 0)
	end
	t.outside = place ~= "middle"
end

-- (2.1.54; the user, 2026-11-15: "colour the Borders depending on the Debuff / Buff Type") the type borders' settings by
-- place: your rows (and the player frame's, your debuffs' block), the target's, the nameplates'. Debuff Type Borders
-- (Magic blue, Curse purple, Disease orange, Poison green, Bleed red: the game's own borders), Untyped Debuffs Too (the
-- game's border for a debuff with no type), Buff Type Borders (the target's buffs by their type, Only Stealable: those a
-- mage can steal). Off on the nameplates and for buffs and untyped debuffs until picked: nothing changes by itself
local DISPEL = {
	player = { debuffs = "dispelPlayer", untyped = "untypedPlayer", buffs = "buffTypePlayer" },
	target = { debuffs = "dispelTarget", untyped = "untypedTarget", buffs = "buffTypeTarget", stealable = "stealableTarget" },
	plates = { debuffs = "dispelPlates", untyped = "untypedPlates" },
}

-- (the user's pick "D, colour wheels" of BuildData/output/aura_border_sketch) the border: the game's white debuff outline
-- (classic's buff frame's, its rounded square), kept as it is by the engine (PreserveAsset) and tinted by the type's
-- colour on Look > Colours (MelloUI.Colours.Dispel: a pick, else the game's), set out from the icon by a margin its size
local TINT = "Interface\\Buttons\\UI-Debuff-Overlays"
local TINT_COORDS = { 0.296875, 0.5703125, 0, 0.515625 }

-- the type colours as the engine takes them (customDispelColorMap), made again only when a colour changed
local dispelColours
local function DispelColours()
	if dispelColours then
		return dispelColours
	end
	local Colours, map = MelloUI.Colours, {}
	for _, d in ipairs(Colours and Colours.DISPELS or {}) do
		local r, g, b = Colours.Dispel(d.key)
		if r and CreateColor then
			map[d.key] = CreateColor(r, g, b, 1)
		end
	end
	dispelColours = map
	return map
end

-- the engine's options for a border of `kind`'s debuffs (helpful false) or buffs (true), as the settings are now
local function DispelOptions(kind, helpful)
	local db = M.db or MelloUI:GetModuleDB("Auras") or {}
	local keys = DISPEL[kind] or DISPEL.player
	local style = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
	local o = { style = style and style.PreserveAsset, showWhenHarmful = false, showWhenHelpful = false,
		showWithoutDispelType = false, customDispelColorMap = DispelColours() }
	if helpful then
		o.showWhenHelpful = keys.buffs ~= nil and db[keys.buffs] == true
		local filter = Enum and Enum.CustomAuraButtonDispelTypeStealableFilter
		if o.showWhenHelpful and keys.stealable and db[keys.stealable] == true and filter then
			o.stealableFilter = filter.Stealable
		end
	else
		o.showWhenHarmful = db[keys.debuffs] == true
		o.showWithoutDispelType = o.showWhenHarmful and keys.untyped ~= nil and db[keys.untyped] == true
	end
	return o
end

-- a button's type borders where its frame is: over the Aura Border's rim or border style it wears (the frame taking the
-- type's colour, never a second frame round it -- the user, 2026-11-16, of the outline round a rim: "doesent look
-- right"), else round its icon's plain black edge (set out by about a tenth of its size, 2 at the least: the sketch's)
-- (2.1.117) a type border's art for the look its button wears: on the Book's ring its painted band (white: the engine
-- tints it, PreserveAsset), else the game's outline
local function DressBand(tex, book)
	if book then
		MelloUI.Kit.BookAura.Piece(tex, "band")
	else
		tex:SetTexture(TINT)
		tex:SetTexCoord(TINT_COORDS[1], TINT_COORDS[2], TINT_COORDS[3], TINT_COORDS[4])
	end
end

-- every button whose look changed to or from the Book's ring: its type borders in the new art, handed to the button
-- again with it (out of combat: the rows are protected -- LayDispel)
local BandsNow = Perf.Shared("Buffs & Debuffs: the type borders' art", function()
	for button, t in pairs(texts) do
		local d = t.dispel
		local book = t.bookOn and true or false
		if d and d.book ~= book then
			d.book = book
			for _, part in ipairs({ { d.harm, false }, { d.help, true } }) do
				Try(button.RemoveDispelTypeTexture, button, part[1])
				DressBand(part[1], book)
				Try(button.AddDispelTypeTexture, button, part[1], DispelOptions(d.kind, part[2]))
			end
		end
	end
end, "callback")

local function LayBorders(button)
	local t = texts[button]
	local d = t and t.dispel
	if not d then
		return
	end
	if d.book ~= (t.bookOn and true or false) then
		MelloUI.Kit:WhenOutOfCombat(BandsNow, "Auras: the type borders' art")
	end
	local at = t.frameAt
	local pad = math.max(2, math.floor((t.size or 30) * 0.09 + 0.5))
	for _, tex in ipairs({ d.harm, d.help }) do
		tex:ClearAllPoints()
		if at then
			tex:SetAllPoints(at)
		else
			tex:SetPoint("TOPLEFT", button, "TOPLEFT", -pad, pad)
			tex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", pad, -pad)
		end
	end
end

-- a button's type borders on the settings now: each border handed to the button again with its new options (out of
-- combat: the rows are protected)
local function LayDispel(button)
	local t = texts[button]
	local d = t and t.dispel
	if not d then
		return
	end
	for _, part in ipairs({ { d.harm, false }, { d.help, true } }) do
		Try(button.RemoveDispelTypeTexture, button, part[1])
		Try(button.AddDispelTypeTexture, button, part[1], DispelOptions(d.kind, part[2]))
	end
end

-- (OnSettingChanged: a key of DISPEL's)
local DISPEL_KEY = {}
for _, keys in pairs(DISPEL) do
	for _, k in pairs(keys) do
		DISPEL_KEY[k] = true
	end
end

local DispelSettingChanged = Perf.Shared("Buffs & Debuffs: the type borders' settings", function()
	for b in pairs(texts) do
		LayDispel(b)
	end
end, "callback")

-- a type colour picked on Look > Colours (the bus's "colours"): the colours made again, every border handed them
local DispelColoursChanged = Perf.Shared("Buffs & Debuffs: the type colours", function()
	dispelColours = nil
	MelloUI.Kit:WhenOutOfCombat(DispelSettingChanged, "Auras: type borders")
end, "callback")

-- Aura Border (user, 2026-09-23: one border per kind for every window, UI
-- Modifications' Aura Border): the plain black edge the buttons had, or a
-- thin rim the buttons wear round the icon (its edge 2 px under the rim's
-- inner edge, as the side tabs'), the debuff colour above it at the icon's
-- edge. Every button made is kept, so a new choice reaches all of them.
-- (2.1.117) `t`: a button's texts. Oldschool's "book" (the Book's brass rings, Kit.BookAura: MelloUI_Oldschool's
-- KitBookAuras.lua) is your rows' alone (t.book: your buffs, your separate debuffs, their weapon buffs); the player
-- frame's, the target's and the nameplates' rows keep Thin under it, as they do where the Book's art is missing
local function AuraLook(t)
	local Kit = MelloUI.Kit
	local look = Kit and Kit.BorderValue and Kit:BorderValue("aura") or "black"
	if look == "book" and not (t and t.book and Kit.BookAura) then
		look = "thin"
	end
	return look
end

-- The UI shade (0.14.0; the ui-shade-plan memory: a soft dark shade that
-- follows each element's shape; the Buffs area in Dynamic UI) on your rows
-- and the target's: each button is its own element, drawn by the button
-- itself at BACKGROUND -8, under its edge and its icon -- the rim's own
-- shadow, or a soft square round the black edge (the square's body
-- stretched to the icon and its edge), made for the look in use only. The
-- buttons are the game's protected aura buttons: only our own textures on
-- them are hooked (a partner follows its piece's Show / Hide), never a
-- script of the button (a shade frame of their own would follow the
-- button's). Not on the nameplates' rows (a plate's sizes read secret, and
-- the plates have their own shade). Made once per button at the shade's
-- pace (Kit:ShadeElement), fitted again when the size or the look changes.
-- The reach stays inside the row's gap: a row's buttons are siblings at one
-- frame level, and draw layers order regions only inside one frame, so a
-- partner reaching past the gap would lie over its neighbour's rim and icon
-- (review, 2026-09-26). The room is the gap less how far this button's
-- piece stands past the button, less how far the neighbour's does (at least
-- 1: its black edge, or the dispel border over a rim), less 1; a piece's
-- own reach is cut to it, and no partner is made with less than MIN_REACH
-- (the target's close rows, a rim that fills the gap).
local SQUARE = "shade/square"
local ROUND = "shade/round"   -- (2.1.117: the Book's ring)
local MIN_REACH = 1   -- UI units

-- the widest reach of a shadow shape, painted px (nil: none in the sheet)
local function PadOf(Kit, name)
	local e = Kit:ShadowShape(name)
	local pad = e and e.pad
	if type(pad) ~= "table" then
		return nil, e
	end
	local m = math.max(tonumber(pad[1]) or 0, tonumber(pad[2]) or 0, tonumber(pad[3]) or 0, tonumber(pad[4]) or 0)
	return m > 0 and m or nil, e
end

-- a partner's scale: the piece's own, its reach cut to the room (a made one
-- with no room left keeps a hair's reach: a scale of 0 is no scale to
-- Kit:ShadowFit); made once it has a reach worth having, fitted again
-- whenever the scale changed (one still to make takes it then)
local NO_ROOM = 0.05  -- UI units
local function FitPartner(Kit, so, key, tex, natural, pad, over, gap)
	local room = gap - over - math.max(over, 1) - 1
	local s = natural
	if natural * pad > room then
		s = math.max(room, NO_ROOM) / pad
	end
	local o = so[key]
	if o.scale ~= s then
		o.scale = s
		Kit:ShadowFit(tex, s)
	end
	if not o.added and s * pad >= MIN_REACH then
		o.added = true
		so.el:Add(tex, o)
	end
end

-- `rimSide`, `piece`: the rim drawn at that side (its piece), else the black
-- edge
local function ShadeButton(button, t, rimSide, piece)
	local Kit = MelloUI.Kit
	if not (t.shade and Kit.ShadeElement and Kit.ShadowShape) then
		return
	end
	local so = t.shadeOpts
	if not so then
		so = { el = Kit:ShadeElement(button, "buffs", { host = button }), edge = { shape = SQUARE }, rim = {},
			book = { shape = ROUND } }
		t.shadeOpts = so
	end
	local gap = t.gap or 0
	-- (2.1.117, the user's game: "attempt to perform boolean test on a secret boolean value") the ring is a region under
	-- the engine's aura button, which hands its regions a secret Shown: never read back, our own flag says it (BookLook
	-- sets it before this call, UnBook clears it as it hides the ring)
	if t.ring and t.bookOn then
		-- (2.1.117) the Book's ring: the round shade's body (its picture less its reach) at the ring's outer edge
		local pad, e = PadOf(Kit, ROUND)
		local size = e and type(e.size) == "table" and tonumber(e.size[1])
		local inner = pad and size and size - (tonumber(e.pad[1]) or 0) - (tonumber(e.pad[3]) or 0)
		local outer = rimSide and rimSide * MelloUI.Kit.BookAura.data.ring
		if inner and inner > 0 and outer then
			FitPartner(Kit, so, "book", t.ring, outer / inner, pad, (outer - t.size) / 2, gap)
		end
		return
	end
	if rimSide then
		local pad = PadOf(Kit, MelloUI.Kept.pieceNameOf[t.rim])
		if pad and piece and piece.w > 0 then
			FitPartner(Kit, so, "rim", t.rim, rimSide / piece.w, pad, (rimSide - t.size) / 2, gap)
		end
		return
	end
	-- the square's body (its picture less its reach) at the icon and its edge
	local pad, e = PadOf(Kit, SQUARE)
	local size = e and type(e.size) == "table" and tonumber(e.size[1])
	local inner = pad and size and size - (tonumber(e.pad[1]) or 0) - (tonumber(e.pad[3]) or 0)
	if inner and inner > 0 then
		FitPartner(Kit, so, "edge", t.edge, (t.size + 2) / inner, pad, 1, gap)
	end
end

-- (2.1.117; the user's pick B of aura_rows_concept_take1: docs/plans/buffs-book.md) the Book's brass ring: ChatGPT's
-- painted ring at take B's size round the button (Kit.BookAura), the icon round inside it (a mask, set once: nothing
-- on the button changes per update), the ring's painted shade over the icon's edge, the count in the icon's corner;
-- the type band lies over the ring (LayBorders); all our own textures on the button, none of the game's touched
local function BookLook(button, t, Kit)
	local BA = Kit.BookAura
	if t.rim then
		t.rim:Hide()
	end
	if t.lib then
		t.lib:SetShown(false)
	end
	t.edge:Hide()
	if not t.ring then
		t.ring = t.over:CreateTexture(nil, "OVERLAY", nil, 3)
		BA.Piece(t.ring, "ring")
		t.inShade = t.over:CreateTexture(nil, "OVERLAY", nil, 1)
		BA.Piece(t.inShade, "shade")
		t.mask = button:CreateMaskTexture()
		t.mask:SetTexture(BA.MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	end
	local side = BA.Side(t.size)
	t.ring:ClearAllPoints()
	t.ring:SetPoint("CENTER", button, "CENTER")
	t.ring:SetSize(side, side)
	t.ring:Show()
	t.inShade:SetAllPoints(t.ring)
	t.inShade:Show()
	local d = BA.Icon(t.size)
	t.icon:ClearAllPoints()
	t.icon:SetPoint("CENTER", button, "CENTER")
	t.icon:SetSize(d, d)
	t.mask:SetAllPoints(t.icon)
	if not t.masked then
		t.icon:AddMaskTexture(t.mask)
		t.masked = true
	end
	t.count:ClearAllPoints()
	t.count:SetPoint("BOTTOMRIGHT", t.icon, "BOTTOMRIGHT", -1, 0)
	t.frameAt = t.ring
	if not t.bookOn then
		t.bookOn = true
		SizeTexts(button, t.size)
	end
	ShadeButton(button, t, side)
end

-- the Book's ring taken off again (another Aura Border picked): the icon square at the button's size, the count where
-- it stood
local function UnBook(button, t)
	if not t.bookOn then
		return
	end
	t.bookOn = nil
	t.ring:Hide()
	t.inShade:Hide()
	if t.masked then
		t.icon:RemoveMaskTexture(t.mask)
		t.masked = nil
	end
	t.icon:ClearAllPoints()
	t.icon:SetAllPoints(button)
	t.count:ClearAllPoints()
	t.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -1)
	-- (the standard's colour and shadow off the texts again: their font object's, by name)
	t.time:SetFontObject("NumberFontNormal")
	t.count:SetFontObject("NumberFontNormal")
	SizeTexts(button, t.size)
end

local function ApplyAuraLook(button)
	local t = texts[button]
	local Kit = MelloUI.Kit
	if not (t and Kit and Kit.Slot) then
		return
	end
	local look = AuraLook(t)
	if look == "book" then
		BookLook(button, t, Kit)
		return
	end
	UnBook(button, t)
	local kind = Kit.buttonLooks and Kit.buttonLooks.rimKind[look]
	-- (0.19.8) a style of the border library's (Single rail, Backdrop:
	-- Modules/KitBorders.lua), at a button's weight, its opening 2 px over the
	-- icon's edge as the thin rims' inner edge is; on an anchor of its own
	-- (an empty texture: the button is the game's, protected, no hook on it)
	local style = not kind and Kit.BorderStyles and Kit.BorderStyles[look] and look
	if style then
		if t.rim then
			t.rim:Hide()
		end
		t.edge:Hide()
		if not t.lib then
			t.libAt = t.over:CreateTexture(nil, "OVERLAY", nil, 3)
			t.lib = Kit:NewBorder({ rect = t.libAt, owner = t.over, place = "on", layer = "OVERLAY", sub = 3 })
		end
		t.lib:Lay(style, "light")
		local x, y = t.lib:Inset()
		t.libAt:ClearAllPoints()
		t.libAt:SetPoint("CENTER", button, "CENTER")
		t.libAt:SetSize(t.size - 4 + 2 * x, t.size - 4 + 2 * y)
		t.lib:SetShown(true)
		t.frameAt = t.libAt   -- (2.1.54: the type borders lie over it -- LayBorders)
		ShadeButton(button, t)
		return
	end
	if t.lib then
		t.lib:SetShown(false)
	end
	if not kind then
		if t.rim then
			t.rim:Hide()
		end
		t.edge:Show()
		t.frameAt = nil
		ShadeButton(button, t)
		return
	end
	local base = "buttons/" .. kind
	-- a plain texture in the look's normal state: the aura buttons are the
	-- game's protected buttons, whose scripts may not be hooked (Kit:Slot
	-- follows the button's hover and press through HookScript: "Cannot
	-- assign script handler for 'onenter' (cannot replace a forbidden script
	-- handler)", user 2026-09-23, and the rest of the button's set-up was
	-- lost with it), so the rim does not light on hover
	if not t.rim then
		t.rim = t.over:CreateTexture(nil, "OVERLAY", nil, 3)
		t.rim.kitScale = Kit.scale
	end
	if MelloUI.Kept.pieceNameOf[t.rim] ~= base .. "_normal" then
		Kit:Apply(t.rim, base .. "_normal")
	end
	local p = Kit:Piece(base .. "_normal")
	local l, r = Kit:Insets(base .. "_normal", 1)
	local share = (p and l) and (p.w - l - r) / p.w or 0.8
	t.rim:ClearAllPoints()
	t.rim:SetPoint("CENTER", button, "CENTER")
	local side = (t.size - 4) / share
	t.rim:SetSize(side, side)
	t.rim:Show()
	t.edge:Hide()
	t.frameAt = t.rim   -- (2.1.54: the type borders lie over it -- LayBorders)
	-- (the rim drawn at its own size: its shadow at that scale)
	ShadeButton(button, t, side, p)
end

-- o: size, swipe (a cooldown spiral), durationBelow (the time under the
-- icon, else in its middle), rawSeconds (the time as the bare number of
-- seconds: MelloUI.Anim:RawSeconds), compactTime (the time with no space
-- before its letter, "59m": MelloUI.Anim:CompactDuration), timeColours (2.1.19: the numbers coloured by the time
-- left, MelloUI.Anim:TimeLeftColours), dispel (the type borders' place, "player", "target" or "plates": DISPEL),
-- cancel (right-click cancels), tooltip (anchor), shade (the UI shade:
-- ShadeButton)
local function InitButton(button, o)
	Try(button.SetSize, button, o.size, o.size)
	local edge = button:CreateTexture(nil, "BACKGROUND")
	edge:SetPoint("TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", 1, -1)
	edge:SetColorTexture(0, 0, 0, 0.9)
	local icon = button:CreateTexture(nil, "BORDER")
	icon:SetAllPoints(button)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	Try(button.SetIcon, button, icon)
	local cooldown
	if o.swipe then
		cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
		cooldown:SetAllPoints(button)
		Try(cooldown.SetDrawEdge, cooldown, false)
		-- the time is the row's own text: no second countdown on the swirl,
		-- neither the game's numbers nor Cooldown Timers' (its opt-out mark)
		Try(cooldown.SetHideCountdownNumbers, cooldown, true)
		cooldown.noCooldownCount = true
		Try(button.SetDurationCooldown, button, cooldown)
	end
	-- the borders above the spiral (2026-10-21, the user: "check the target buffs and debuffs for wierd border
	-- overlap"): a rim lies over the icon's edge and the dispel border round it, and the spiral, a frame over the
	-- button's own textures, swept across both. They are this frame's, between the spiral and the texts (the game
	-- takes a dispel border of any frame under the button: AuraContainerUtil.ValidateInboundScriptObject)
	local over = CreateFrame("Frame", nil, button)
	over:SetAllPoints(button)
	over:SetFrameLevel((cooldown or button):GetFrameLevel() + 1)
	-- the texts above the spiral and the borders
	local layer = CreateFrame("Frame", nil, button)
	layer:SetAllPoints(button)
	layer:SetFrameLevel((cooldown or button):GetFrameLevel() + 2)
	local count = layer:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -1)
	Try(button.SetApplicationCount, button, count, {})
	local time = layer:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	-- (0.20.1, the user: "the debuffs on the nameplates should not have "s" for seconds or minutes, just pure
	-- seconds") the core's bare-seconds formatter where the row asks for it (the game's own "4s" / "2m" elsewhere)
	-- (0.20.1, the user: "make it 59m on both" -- the target's rows and the rows on the player frame)
	local Anim = MelloUI.Anim
	local fmt = Anim and ((o.rawSeconds and Anim:RawSeconds()) or (o.compactTime and Anim:CompactDuration()))
	-- (2.1.19) coloured by the time left where the row asks: the game's own colouring, on its own time
	local colours = o.timeColours and Anim and Anim:TimeLeftColours() or nil
	Try(button.SetDurationText, button, time, { textFormatter = fmt or nil, textColor = colours })
	-- (gap: the room between two buttons of the row, the shade's reach kept in it)
	-- (timeKey: the Timer Position it follows -- LayTime; a row whose time stood under its icons follows Your Buffs')
	texts[button] = { time = time, count = count, timeKey = o.timeKey or (o.durationBelow and "timePlace" or nil), edge = edge, size = o.size, shade = o.shade,
		gap = o.shade and math.min(o.spacing or 0, o.lineSpacing or o.spacing or 0) or nil, over = over,
		icon = icon, book = o.book }   -- (2.1.117: book, a row that may wear the Book's ring -- AuraLook)
	LayTime(button)
	SizeTexts(button, o.size)
	ApplyAuraLook(button)
	if o.dispel and button.AddDispelTypeTexture then
		-- (2.1.54) two type borders, both the game's, coloured by the engine (the aura's type can read secret): one for
		-- debuffs, one for buffs -- an aura is one or the other, so one shows at most -- each on its place's settings
		local book = texts[button].bookOn and true or false   -- (2.1.117: on the Book's ring its band)
		local function Border()
			local border = over:CreateTexture(nil, "OVERLAY", nil, 5)   -- above an Aura Border rim
			DressBand(border, book)
			return border
		end
		local d = { kind = o.dispel, harm = Border(), help = Border(), book = book }
		texts[button].dispel = d
		LayBorders(button)
		Try(button.AddDispelTypeTexture, button, d.harm, DispelOptions(d.kind, false))
		Try(button.AddDispelTypeTexture, button, d.help, DispelOptions(d.kind, true))
	end
	if o.cancel then
		Try(button.SetCancelAuraButtons, button, "RightButtonUp")
	end
	Try(button.SetTooltipAnchorPoint, button, o.tooltip or "ANCHOR_BOTTOMLEFT", 0, 0)
end

-- A container on `parent` for `unit`, its groups { key, filter, max } in order,
-- each on a line of its own; o: the button look and the flow (anchor, gx, gy,
-- line = the longest line, spacing)
if MelloUI.Kit and MelloUI.Kit.OnBorderChanged then
	MelloUI.Kit:OnBorderChanged("aura", function()
		for button in pairs(texts) do
			ApplyAuraLook(button)
			LayBorders(button)   -- (2.1.54: the type borders over the frame the new look wears)
		end
	end)
end

local function NewContainer(parent, unit, groups, o)
	local c = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
	c:SetSize(1, 1)
	c:SetFlowLayoutAnchorPoint(o.anchor)
	c:SetFlowLayoutAxis(AnchorUtil.FlowLayoutAxis.Horizontal)
	c:SetFlowLayoutMaximumLineSize(o.line)
	c:SetFlowLayoutGrowthDirection(o.gx, o.gy)
	c:SetFlowLayoutPadding(0, 0, 0, 0)
	c.melloGroups = {}
	for _, g in ipairs(groups) do
		c:AddAuraGroup(g.key, g.filter, {
			maxFrameCount = g.max,
			sortMethod = AuraContainerSortMethod.Default,
			sortDirection = AuraContainerSortDirection.Normal,
			layout = {
				elementSpacing = o.spacing,
				lineSpacing = o.lineSpacing or o.spacing,
				groupSpacing = o.spacing,
				groupLineSpacing = o.lineSpacing or o.spacing,
				forceNewLine = true,
			},
			initializeFrame = function(button)
				InitButton(button, o)
			end,
		})
		c.melloGroups[#c.melloGroups + 1] = g.key
	end
	c.melloLook = o
	if unit then
		c:SetUnit(unit)
	end
	return c
end

-- A size setting changed: every button the container has made so far
local function Resize(c, size, line)
	if not c then
		return
	end
	c.melloLook.size = size
	if line then
		Try(c.SetFlowLayoutMaximumLineSize, c, line)
	end
	for _, key in ipairs(c.melloGroups) do
		local ok, n = pcall(c.GetAuraGroupFrameCount, c, key)
		for i = 1, (ok and not Secret(n) and n) or 0 do
			local okF, b = pcall(c.GetAuraGroupFrame, c, key, i)
			if okF and b then
				Try(b.SetSize, b, size, size)
				SizeTexts(b, size)
				if texts[b] then
					texts[b].size = size
					ApplyAuraLook(b)   -- the rim round the new size
					LayBorders(b)      -- (2.1.54) the type borders' margin for it
				end
			end
		end
	end
	Try(c.UpdateAllAuras, c)
end

--------------------------------------------------------------------------------
-- The game's own rows: invisible (alpha), kept so while we show ours
--------------------------------------------------------------------------------

local veiled = setmetatable({}, { __mode = "k" })
local veilHooked = setmetatable({}, { __mode = "k" })

local function Veil(frame, on)
	if not frame then
		return
	end
	if on then
		veiled[frame] = true
		if not veilHooked[frame] then
			veilHooked[frame] = true
			hooksecurefunc(frame, "SetAlpha", function(f, a)
				if veiled[f] and a ~= 0 then
					f:SetAlpha(0)
				end
			end)
		end
		frame:SetAlpha(0)
	elseif veiled[frame] then
		veiled[frame] = nil
		frame:SetAlpha(1)
	end
end

--------------------------------------------------------------------------------
-- Your buffs
--------------------------------------------------------------------------------

local playerRows
-- (0.17.0: the Fader's Buffs & Debuffs element fades these rows too)
M.PlayerRows = function()
	-- (0.20.1: the rows on the player frame while they stand in for these)
	local framed = rawget(M, "FrameRows") and M.FrameRows()
	return framed or playerRows
end
local gameBarsHidden = false
local pendingBars = nil
local inEditMode = false
local combatWatcher = CreateFrame("Frame")

local function GameBars(hide)
	if gameBarsHidden == hide then
		return
	end
	if InCombatLockdown() then
		pendingBars = hide
		combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	pendingBars = nil
	for _, f in ipairs({ BuffFrame, DebuffFrame }) do
		if f then
			if hide then
				RegisterStateDriver(f, "visibility", "hide")
			else
				RegisterStateDriver(f, "visibility", "show")
				UnregisterStateDriver(f, "visibility")
			end
			Veil(f, hide)
		end
	end
	gameBarsHidden = hide
end

Perf.SetScript(combatWatcher, "OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	if pendingBars ~= nil then
		GameBars(pendingBars)
	end
end)

local function PlayerLine()
	return (M.db.playerSize + (M.db.playerSpacing or 6)) * M.db.playerPerRow
end

--------------------------------------------------------------------------------
-- Weapon buffs (0.20.1; players: "some buffs are not showing at all, for
-- example the shaman enhancements to weapons"; /mello auras, 2026-10-10:
-- Forever keeps two enchants a weapon, a Temporary one -- a stone, an oil, a
-- poison -- and an Imbue -- a shaman's weapon --, and lists both in
-- C_Item.GetWeaponEnchantInfo, the call the game's own buff bar reads; the
-- aura container's item enchantments read C_PaperDollInfo's one temporary
-- enchant a slot, so an imbue never reached the rows). MelloUI's own buttons
-- in the rows' look, one for every timed weapon buff the game's bar shows,
-- first on the rows' first line (the user's pick, "First on the buff rows",
-- as the game's bar has them): the rows move over by as many icons, out of
-- combat only (a weapon buff that comes in a fight overlaps the first icon
-- until it ends). No right-click cancel (the game's is protected).
--------------------------------------------------------------------------------

local Weapon = { n = 0, list = {}, sets = setmetatable({}, { __mode = "k" }),
	shiftOf = setmetatable({}, { __mode = "k" }), cornerOf = setmetatable({}, { __mode = "k" }),
	gxOf = setmetatable({}, { __mode = "k" }) }
local WEAPON_KEY = "Auras: the rows moved over for the weapon buffs"   -- its key in the combat queue

-- the rows' move along their first line for the weapon buttons standing first on it (`corner` the flow's, `gx`
-- the line's direction), noted for the buttons; 0 with none (the place as it always was)
function Weapon.DX(c, corner, gx)
	local n = Weapon.n
	Weapon.shiftOf[c], Weapon.cornerOf[c], Weapon.gxOf[c] = n, corner, gx
	if n == 0 then
		return 0
	end
	local look = c.melloLook
	return gx * n * ((look.size or 0) + (look.spacing or 0))
end

--------------------------------------------------------------------------------
-- Attach To The Minimap Column (the minimap column's layout E, user,
-- 2026-09-25: "the buffs lined up left of the map's top edge, growing
-- leftwards, debuffs on a line under them"). The rows' top corner stands
-- ATTACH_GAP UI units beside the column under the minimap, level with the
-- map's top: left of it, growing leftwards; right of it, growing rightwards,
-- when the column stands in the screen's left half, so they never run off
-- the screen. The column is MinimapPanel's contract (M:ColumnPart("frame"):
-- the painted frame's outer left and right edges on the screen, the round
-- ring's rim or the square border, whatever the map's size; the rows' end
-- icon clear of the rim), and the rows follow it on the bus's 'column'. The
-- place is read on the screen and set against UIParent, never anchored to
-- the game's minimap (nothing of ours hangs from an Edit Mode system), and
-- the rows (their right-click cancels a buff: protected) move only out of
-- combat, through the kit's combat queue. Off, or while the column is not
-- MelloUI's (the Minimap Kit off), the rows stand on the game's buff bar's
-- place, set as they always were.
--------------------------------------------------------------------------------

local ATTACH_GAP = 13   -- UI units between the rows and the column
local PLACE_KEY = "Auras: your rows by the minimap column"   -- its key in the combat queue
local Num = MelloUI.Safe.Number
local placedSide, placedX, placedY   -- the place by the column ("left" / "right"); nil on the game's place

-- the rows' flow: away from the column while attached (side), else the
-- Grow setting; New Rows down or up (0.19.9). Its corner and directions.
local function FlowOf(side)
	local right = (side or M.db.playerGrow) == "right"
	local up = M.db.playerNewRows == "up"
	return (up and "BOTTOM" or "TOP") .. (right and "LEFT" or "RIGHT"), right and 1 or -1, up and 1 or -1
end

-- the game's buff bar's place (the rows' place before the column): the
-- flow's corner on the bar's same corner
local function GamePlace(c)
	local corner, gx = FlowOf(nil)
	c:ClearAllPoints()
	c:SetPoint(corner, BuffFrame or UIParent, corner, Weapon.DX(c, corner, gx), 0)
	Weapon.Lay()
end

-- the flow set (only when it changed: the container lays its rows again)
local flowNow
local function Flow(c, side)
	local corner, gx, gy = FlowOf(side)
	local key = corner .. gx .. gy
	if key == flowNow then
		return
	end
	flowNow = key
	Try(c.SetFlowLayoutAnchorPoint, c, corner)
	Try(c.SetFlowLayoutGrowthDirection, c, gx, gy)
	Try(c.UpdateAllAuras, c)
end

-- MinimapPanel while the column is MelloUI's (the module on), else nil
local function ColumnOwner()
	local mm = MelloUI:GetModule("MinimapPanel")
	if mm and mm.isEnabled and mm.ColumnPart and Minimap then
		return mm
	end
	return nil
end

-- where the rows' top corner goes: x, y in the rows' own units from the
-- screen's bottom left, and the side; nil when any size or place reads
-- secret or cannot be read
local function ColumnPlace(mm, c)
	local ok, l, _, r = pcall(mm.ColumnPart, mm, "frame")
	-- (level with the map's shown part: its Width x Height, 0.15.0)
	local map = mm.MapFrame and mm:MapFrame() or Minimap
	local okM, _, mb, _, mh = pcall(map.GetRect, map)
	local okS, ms = pcall(map.GetEffectiveScale, map)
	local okR, rs = pcall(c.GetEffectiveScale, c)
	l, r = ok and Num(l), ok and Num(r)
	mb, mh, ms = okM and Num(mb), okM and Num(mh), okS and Num(ms)
	rs = okR and Num(rs)
	-- which half of the screen the column stands in: MinimapPanel's one
	-- answer (Services' tray asks it too), from the edges read here
	local okD, column = false, nil
	if l and r and mm.ColumnSide then
		okD, column = pcall(mm.ColumnSide, mm, l, r)
	end
	if not (l and r and mb and mh and ms and rs and okD and column) or rs <= 0 then
		return nil
	end
	local y = (mb + mh) * ms / rs
	if column == "left" then
		return r / rs + ATTACH_GAP, y, "right"
	end
	return l / rs - ATTACH_GAP, y, "left"
end

local function Near(a, b)
	return b ~= nil and math.abs(a - b) < 0.01
end

-- the rows put in their place (run out of combat by the kit's queue): by
-- the column while attached and it can be read (moved only when the place
-- changed; kept where they are while it cannot be read), else the game's
local function PlaceNow()
	local c = playerRows
	if not c then
		return
	end
	local mm = M.isEnabled and M.db.playerColumn and ColumnOwner()
	if mm then
		local x, y, side = ColumnPlace(mm, c)
		if x then
			if side ~= placedSide or not Near(x, placedX) or not Near(y, placedY) or Weapon.shiftOf[c] ~= Weapon.n then
				Flow(c, side)
				c:ClearAllPoints()
				local corner, gx = FlowOf(side)
				c:SetPoint(corner, UIParent, "BOTTOMLEFT", x + Weapon.DX(c, corner, gx), y)
				placedSide, placedX, placedY = side, x, y
				Weapon.Lay()
			end
			return
		elseif placedSide then
			return
		end
	end
	placedSide, placedX, placedY = nil, nil, nil
	Flow(c, nil)
	GamePlace(c)
end

-- The rows placed. Never attached and not asked to be: the game's buff
-- bar's place at once, as it always was set. Else through the combat queue
-- (at once out of combat); rows made in a fight (a reload in combat) stand
-- on the game's place meanwhile.
local function PlacePlayer()
	if not playerRows then
		return
	end
	if placedSide == nil and not (M.isEnabled and M.db.playerColumn) then
		GamePlace(playerRows)
		return
	end
	-- (the rows are the game's protected aura frames: their point count can
	-- read secret to our code, so it is tested for a secret first; user,
	-- 2026-09-25: "Auras.lua:492: attempt to compare a secret number value")
	local okN, n = pcall(playerRows.GetNumPoints, playerRows)
	if okN and not Secret(n) and n == 0 then
		GamePlace(playerRows)
	end
	MelloUI.Kit:WhenOutOfCombat(PlaceNow, PLACE_KEY)
end

-- (0.19.9) the Buff Layout's spacing, grow or new rows changed: the rows'
-- groups spaced again (their durations under each line: 10 more between
-- lines), the line's length, and placed again with their flow (out of combat)
local function SpaceRows(c, spacing)
	local layout = { elementSpacing = spacing, lineSpacing = spacing + 10, groupSpacing = spacing,
		groupLineSpacing = spacing + 10, forceNewLine = true }
	for _, key in ipairs(c.melloGroups) do
		Try(c.SetAuraGroupLayout, c, key, layout)
	end
	c.melloLook.spacing, c.melloLook.lineSpacing = spacing, spacing + 10
	for button, t in pairs(texts) do
		if t.shade and button:GetParent() == c then
			t.gap = spacing   -- (the shade's reach between two buttons: the smaller room)
		end
	end
end

local function Relayout()
	local c = playerRows
	if not c then
		return
	end
	SpaceRows(c, M.db.playerSpacing or 6)
	Resize(c, M.db.playerSize, PlayerLine())
	placedX = nil   -- (placed again: its corner may have changed)
	MelloUI.Kit:WhenOutOfCombat(PlaceNow, PLACE_KEY)
end

-- your rows stand by the minimap column (their Grow follows it then)
function M.Attached()
	return (playerRows and placedSide ~= nil) and true or false
end

-- the column re-laid (the bus's 'column') or the Minimap Kit switched: the
-- rows follow while they are attached or asked to be
local function FollowColumn()
	if playerRows and M.isEnabled and (M.db.playerColumn or placedSide) then
		PlacePlayer()
	end
end

--------------------------------------------------------------------------------
-- Separate Debuffs (2.1.10; BaQstein, Discord 2026-11-06: "settings for Buffs and debuffs seperatly. I want them at
-- different postion and row settings", buffs left of the totems, debuffs right of them). Off, the debuffs are the line
-- under the buffs in one container. On, a second container holds them and the first's debuff group is off; its size,
-- spacing, line and flow its own. It hangs from the game's Debuffs bar, as the rows hang from its Buffs bar, so Edit
-- Layout's plate moves it and the place is the layout's (nothing of ours stored). Protected as the rows are (right-click):
-- made, shown and placed out of combat. Never with Attach To The Player Frame: those rows hold both.
-- (2.1.30; the user, 2026-11-09: "i want a automatic Splitting of Buffs Container and Debuff container") always, while
-- your rows stand (Separate Debuffs gone: its key unread), by the minimap or free
--------------------------------------------------------------------------------
local Apart = { KEY = "Auras: your debuffs' own block", split = false }

function Apart.Line()
	return ((M.db.debuffSize or 30) + (M.db.debuffSpacing or 6)) * (M.db.debuffPerRow or 12)
end

function Apart.FlowOf()
	local right = M.db.debuffGrow == "right"
	local up = M.db.debuffNewRows == "up"
	return (up and "BOTTOM" or "TOP") .. (right and "LEFT" or "RIGHT"), right and 1 or -1, up and 1 or -1
end

function Apart.Place()
	local c = Apart.rows
	if not c then
		return
	end
	local corner, gx, gy = Apart.FlowOf()
	local key = corner .. gx .. gy
	if key ~= Apart.flowNow then
		Apart.flowNow = key
		Try(c.SetFlowLayoutAnchorPoint, c, corner)
		Try(c.SetFlowLayoutGrowthDirection, c, gx, gy)
		Try(c.UpdateAllAuras, c)
	end
	c:ClearAllPoints()
	c:SetPoint(corner, DebuffFrame or UIParent, corner, 0, 0)
end

function Apart.Relayout()
	local c = Apart.rows
	if not c then
		return
	end
	SpaceRows(c, M.db.debuffSpacing or 6)
	Resize(c, M.db.debuffSize or 30, Apart.Line())
	MelloUI.Kit:WhenOutOfCombat(Apart.Place, Apart.KEY)
end

-- the block on or off: the rows' own debuff group the other way, only when it changed
function Apart.Set(want)
	if want ~= Apart.split and playerRows then
		Apart.split = want
		Try(playerRows.SetAuraGroupEnabled, playerRows, "debuffs", not want)
		Try(playerRows.UpdateAllAuras, playerRows)
	end
	if want and not Apart.rows then
		local corner, gx, gy = Apart.FlowOf()
		local spacing = M.db.debuffSpacing or 6
		local ok, c = pcall(NewContainer, UIParent, "player", { { key = "debuffs", filter = "HARMFUL", max = 16 } },
			{ size = M.db.debuffSize or 30, durationBelow = true, compactTime = true, dispel = "player", cancel = true, book = true,
				tooltip = "ANCHOR_BOTTOMLEFT", anchor = corner, gx = gx, gy = gy, line = Apart.Line(),
				spacing = spacing, lineSpacing = spacing + 10, shade = true })
		if not ok then
			MelloUI:Notice("Buffs & Debuffs: your debuffs' block could not be made (%s).", tostring(c))
			return
		end
		Apart.rows, Apart.flowNow = c, corner .. gx .. gy
		c:SetFrameStrata("LOW")
		if DebuffFrame and MelloUI.EditLayoutCover then
			MelloUI:EditLayoutCover(DebuffFrame, Apart.cover)
		end
	end
	local c = Apart.rows
	if c then
		Apart.Place()
		Try(c.SetEnabled, c, want)
		c:SetShown(want)
	end
end

-- (the tests', the Fader's Buffs & Debuffs element)
M.DebuffRows = function()
	return Apart.rows
end

--------------------------------------------------------------------------------
-- Attach To The Player Frame (0.20.1, the user: "an option under UnitFrames ->
-- Player to attach their own buffs and debuffs to their unitframe, mimicing
-- the behaviour of how buffs and debuffs are working on the Target
-- Unitframe ... the same formating of the timers"): a container of its own
-- in the target rows' look (the spiral, the time on the icon, the game's
-- formatting; debuffs, then buffs, then the weapon buffs), parented to the
-- player frame as the target's are to the target frame, hung under its art
-- as the game hangs the target's (Blizzard_UnitFrame TargetFrame.lua
-- AnchorAuraContainer: 9 up from the art's bottom); Direction (the user,
-- 2026-10-10: "it needs a anchoring position, from left to right or right
-- to left"): from the bars' left end rightwards (the health bars' left, read
-- against the art: clear of the portrait ring and the level orb), or from
-- 5 in of the art's right end leftwards. Icon Size On The Frame (the user:
-- "the size is a bit off": the target's 22 by default, not the buff bar's
-- 30). Made on the first ask; the rows (their right-click cancels a buff:
-- protected) placed and their flow set out of combat only, then they
-- follow the frame.
--------------------------------------------------------------------------------

local frameRows
local FRAME_PLACE_KEY = "Auras: your rows on the player frame"   -- its key in the combat queue
local FRAME = { IN = 5, UP = 9, BARS = 85 }   -- the game's AURA_START_X / AURA_START_Y; the bars' left (PlayerFrame.xml)

-- the health bars' left end from the art's left (a plain read; the template's 85 while either reads secret)
local function BarsIn(pf, art)
	local content = pf.PlayerFrameContent
	local main = content and content.PlayerFrameContentMain
	local bars = main and main.HealthBarsContainer
	if bars and bars.GetLeft and art.GetLeft then
		local okB, bl = pcall(bars.GetLeft, bars)
		local okA, al = pcall(art.GetLeft, art)
		bl, al = okB and Num(bl), okA and Num(al)
		if bl and al then
			return bl - al
		end
	end
	return FRAME.BARS
end

-- (2.1.65; Wolvegrimm, Discord, 2026-11-21, a druid's frame with Anchor: Unit Frame: "Buffs attached to frame collide
-- with new Druid Energy and Rage Bars" -- "It sits on top of the new bars") the rows hang under the frame's real
-- bottom: as much lower as its bars reach below its power bar now (MelloUI.Units: a row under the power bar -- Druid
-- Forms' -- in every look, the painted frame's longer painting with it; none on the game's frame), so they keep the
-- place under the power bar they have on a frame without such a row
local function Below()
	local U = MelloUI.Units
	local n = U and U.PlayerBelow and U.PlayerBelow()
	return (type(n) == "number" and n > 0) and n or 0
end

local function PlaceOnFrame()
	-- (fr-17: laid on the player frame on the screen -- MelloUI's own while it stands in; its parent stays the game's
	-- frame, which ours stands on and which is never faded)
	local c, pf = frameRows, ScreenPlayer()
	if not (c and pf) then
		return
	end
	local container = pf.PlayerFrameContainer
	local art = (container and container.FrameTexture) or pf
	local right = M.db.playerFrameGrow ~= "left"
	Try(c.SetFlowLayoutAnchorPoint, c, right and "TOPLEFT" or "TOPRIGHT")
	Try(c.SetFlowLayoutGrowthDirection, c, right and 1 or -1, -1)
	c:ClearAllPoints()
	local up = FRAME.UP - Below()
	if right then
		c:SetPoint("TOPLEFT", art, "BOTTOMLEFT", BarsIn(pf, art) + Weapon.DX(c, "TOPLEFT", 1), up)
	else
		c:SetPoint("TOPRIGHT", art, "BOTTOMRIGHT", -FRAME.IN + Weapon.DX(c, "TOPRIGHT", -1), up)
	end
	Try(c.UpdateAllAuras, c)
	Weapon.Lay()
end

local function SetFrameRows(on)
	if on and not frameRows and PlayerFrame then
		local ok, c = pcall(NewContainer, PlayerFrame, "player", {
			{ key = "debuffs", filter = "HARMFUL", max = 16 },
			{ key = "buffs", filter = "HELPFUL", max = 40 },
		}, { size = M.db.playerFrameSize or 22, swipe = true, compactTime = true, dispel = "player", cancel = true,
			tooltip = "ANCHOR_BOTTOMRIGHT",
			anchor = M.db.playerFrameGrow == "left" and "TOPRIGHT" or "TOPLEFT", gx = M.db.playerFrameGrow == "left" and -1 or 1,
			gy = -1, line = 170, spacing = 3, shade = true })
		if not ok then
			MelloUI:Notice("Buffs & Debuffs: your rows on the player frame could not be made (%s).", tostring(c))
			return
		end
		frameRows = c
		-- (fr-17) the player frame of ours come or gone: laid on the one that stands now; (2.1.65) a row under its
		-- power bar come, gone or moved (a druid's form row, the painted look switched): under its bottom again
		local function Again()
			if frameRows and frameRows:IsShown() then
				MelloUI.Kit:WhenOutOfCombat(PlaceOnFrame, FRAME_PLACE_KEY)
			end
		end
		MelloUI:On("units", Again, "Auras: your rows on the player frame")
		MelloUI:On("units:bars", Again, "Auras: your rows on the player frame")
	end
	if frameRows then
		if on then
			MelloUI.Kit:WhenOutOfCombat(PlaceOnFrame, FRAME_PLACE_KEY)
		end
		Try(frameRows.SetEnabled, frameRows, on and true or false)
		frameRows:SetShown(on and true or false)
	end
end

-- (0.20.1: the rows under the player frame while they are shown)
function M.FrameRows()
	return (frameRows and frameRows:IsShown()) and frameRows or nil
end

-- The weapon buttons (see Weapon above): the rows shown now (the player frame's, else yours), every timed weapon
-- buff the game's bar lists read into reused entries, a button each (made on its first need, a set per rows, in
-- their look: InitButton through the few container-button calls it makes), the time run by the engine.
local WEAPON_SLOTS = { "MainHand", "OffHand", "Ranged" }
local WEAPON_INV = { MainHand = "INVSLOT_MAINHAND", OffHand = "INVSLOT_OFFHAND", Ranged = "INVSLOT_RANGED" }
local WEAPON_INV_DEFAULT = { MainHand = 16, OffHand = 17, Ranged = 18 }

local WeaponButton = {}
function WeaponButton:SetIcon(tex) self.melloIcon = tex end
function WeaponButton:SetDurationCooldown() end
function WeaponButton:SetApplicationCount(fs) self.melloCount = fs end
function WeaponButton:SetDurationText(fs, opts) self.melloTime, self.melloFormat = fs, opts and opts.textFormatter end
function WeaponButton:SetTooltipAnchorPoint(anchor) self.melloTip = anchor end

-- (0.20.3; the user, 2026-10-11, over a shaman's weapon buff: "GameTooltip:SetOwner(): Anchoring disallowed as
-- dependent object would inherit forbidden aspects: UntrustedLayoutScriptExecution") a weapon button stands in the
-- rows, an AuraContainer whose layout runs as an untrusted script: the tooltip may hang from nothing in it. It is the
-- screen's, laid where the button's anchor would lay it (the button's rect read plainly; else at the cursor): the
-- tooltip's point, and where on the button (its share across, up)
Weapon.TIP = { ANCHOR_BOTTOMLEFT = { "TOPRIGHT", 0, 0 }, ANCHOR_BOTTOMRIGHT = { "TOPLEFT", 1, 0 },
	ANCHOR_TOP = { "BOTTOM", 0.5, 1 } }

local function WeaponButton_OnEnter(b)
	local tip = Weapon.TIP[b.melloTip or "ANCHOR_BOTTOMLEFT"] or Weapon.TIP.ANCHOR_BOTTOMLEFT
	local us = Num(UIParent:GetEffectiveScale())
	if not (us and us > 0) then
		return
	end
	local x, y
	local l, bottom, r, t = MelloUI.Safe.ScreenRect(b)
	if l then
		x, y = (l + (r - l) * tip[2]) / us, (bottom + (t - bottom) * tip[3]) / us
	else
		local cx, cy = GetCursorPosition()
		x, y = (Num(cx) or 0) / us, (Num(cy) or 0) / us
	end
	GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint(tip[1], UIParent, "BOTTOMLEFT", x, y)
	pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", b.melloInv)
	GameTooltip:Show()
end
local function WeaponButton_OnLeave()
	GameTooltip:Hide()
end

function Weapon.Rows()
	return M.FrameRows() or ((playerRows and playerRows:IsShown()) and playerRows) or nil
end

-- every timed weapon buff into Weapon.list (entries reused); their count
function Weapon.Read()
	local CI, E = rawget(_G, "C_Item"), rawget(_G, "Enum")
	local ws = type(E) == "table" and E.WeaponSlot
	local list, n = Weapon.list, 0
	if not (type(CI) == "table" and CI.GetWeaponEnchantInfo and type(ws) == "table") then
		return 0
	end
	local okV, enchantIcon = false, nil
	if C_CVar and C_CVar.GetCVarBool then
		okV, enchantIcon = pcall(C_CVar.GetCVarBool, "displayTemporaryEnchantIcon")
	end
	enchantIcon = okV and not Secret(enchantIcon) and enchantIcon == true
	for _, name in ipairs(WEAPON_SLOTS) do
		local id = ws[name]
		local ok, enchants = false, nil
		if id ~= nil then
			ok, enchants = pcall(CI.GetWeaponEnchantInfo, id)
		end
		if ok and type(enchants) == "table" and not Secret(enchants) then
			for _, e in ipairs(enchants) do
				local has, left = e.hasEnchant, e.timeLeft
				if not Secret(has) and has == true and not Secret(left) and type(left) == "number" and left > 0 then
					n = n + 1
					local t = list[n] or {}
					list[n] = t
					t.inv = rawget(_G, WEAPON_INV[name]) or WEAPON_INV_DEFAULT[name]
					t.left = left / 1000
					local charges, iconID = e.charges, e.enchantIconID
					t.charges = (not Secret(charges) and type(charges) == "number" and charges > 0) and charges or nil
					local okT, tex = pcall(_G.GetInventoryItemTexture, "player", t.inv)
					tex = okT and not Secret(tex) and tex or nil
					if enchantIcon and not Secret(iconID) and type(iconID) == "number" and iconID > 0 then
						tex = iconID
					end
					t.icon = tex or 134400   -- (the question mark while the item reads nothing)
				end
			end
		end
	end
	return n
end

-- a rows' set of buttons: a holder of ours on the rows (their alpha, show and Edit Mode hiding follow), made on its
-- first need
function Weapon.SetOf(c)
	local set = Weapon.sets[c]
	if not set then
		local holder = CreateFrame("Frame", nil, c)
		holder:SetAllPoints(c)
		set = { holder = holder, buttons = {} }
		Weapon.sets[c] = set
	end
	return set
end

function Weapon.Button(set, k, c)
	local b = set.buttons[k]
	if not b then
		b = CreateFrame("Button", nil, set.holder)
		for name, fn in pairs(WeaponButton) do
			b[name] = fn
		end
		InitButton(b, c.melloLook)
		b:EnableMouse(true)
		b:SetScript("OnEnter", WeaponButton_OnEnter)
		b:SetScript("OnLeave", WeaponButton_OnLeave)
		set.buttons[k] = b
	end
	return b
end

-- the time left run by the engine (a duration and its text binding, made once a button), in the rows' format, or
-- the short one ("59m") where the rows keep the game's
function Weapon.Time(b, seconds)
	local util = rawget(_G, "C_DurationUtil")
	if not (type(util) == "table" and util.CreateDuration and util.CreateDurationTextBinding and b.melloTime) then
		return
	end
	if not b.melloDuration then
		local okD, d = pcall(util.CreateDuration)
		local okB, bind = pcall(util.CreateDurationTextBinding)
		if not (okD and d and okB and bind) then
			return
		end
		pcall(bind.SetFontString, bind, b.melloTime)
		local fmt = b.melloFormat or (MelloUI.Anim and MelloUI.Anim:CompactDuration())
		if fmt then
			pcall(bind.SetFormatter, bind, fmt)
		end
		pcall(bind.SetExpiredText, bind, "")
		pcall(bind.SetZeroDurationText, bind, "")
		b.melloDuration, b.melloBinding = d, bind
	end
	pcall(b.melloDuration.SetTimeFromStart, b.melloDuration, GetTime(), seconds)
	pcall(b.melloBinding.SetDuration, b.melloBinding, b.melloDuration)
	pcall(b.melloBinding.SetEnabled, b.melloBinding, true)
end

-- the buttons on the rows' first line from its flow corner, the rows moved over by Weapon.DX when they were placed
-- (a weapon buff that came in a fight overlaps the first icon until the rows move at its end)
function Weapon.Lay()
	local c = Weapon.Rows()
	local set = c and Weapon.sets[c]
	local corner = c and Weapon.cornerOf[c]
	if not (set and corner) then
		return
	end
	local look = c.melloLook
	local step = (look.size or 0) + (look.spacing or 0)
	local gx, shift = Weapon.gxOf[c] or 1, Weapon.shiftOf[c] or 0
	for k = 1, Weapon.n do
		local b = set.buttons[k]
		if b then
			b:ClearAllPoints()
			b:SetPoint(corner, c, corner, -gx * (shift - k + 1) * step, 0)
		end
	end
end

-- the rows placed again with their new shift (out of combat: the kit's queue)
function Weapon.Replace()
	if M.FrameRows() then
		PlaceOnFrame()
	elseif playerRows and playerRows:IsShown() then
		PlacePlayer()
	end
end

function Weapon.Update()
	local c = Weapon.Rows()
	local n = c and Weapon.Read() or 0
	for rows, set in pairs(Weapon.sets) do
		local upTo = rows == c and n or 0
		for k, b in ipairs(set.buttons) do
			if k > upTo then
				b:Hide()
			end
		end
	end
	if c and n > 0 then
		local set = Weapon.SetOf(c)
		local size = c.melloLook.size
		for k = 1, n do
			local e, b = Weapon.list[k], Weapon.Button(set, k, c)
			b.melloInv = e.inv
			if b.melloIcon then
				b.melloIcon:SetTexture(e.icon)
			end
			if b.melloCount then
				b.melloCount:SetText(e.charges or "")
			end
			Weapon.Time(b, e.left)
			local t = texts[b]
			if t and t.size ~= size then
				Try(b.SetSize, b, size, size)
				SizeTexts(b, size)
				t.size = size
				ApplyAuraLook(b)
			end
			b:Show()
		end
	end
	if n ~= Weapon.n then
		Weapon.n = n
		MelloUI.Kit:WhenOutOfCombat(Weapon.Replace, WEAPON_KEY)
	end
	Weapon.Lay()
end

-- the rows on or off: the weapon buffs' events with them (on the module's own event frame, below: nothing made)
function Weapon.Switch(on)
	local f = Weapon.events
	if f then
		if on then
			f:RegisterEvent("WEAPON_ENCHANT_CHANGED")
			pcall(f.RegisterEvent, f, "WEAPON_SLOT_CHANGED")
			f:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
		else
			f:UnregisterEvent("WEAPON_ENCHANT_CHANGED")
			pcall(f.UnregisterEvent, f, "WEAPON_SLOT_CHANGED")
			f:UnregisterEvent("UNIT_INVENTORY_CHANGED")
		end
	end
	Weapon.Update()
end

-- the rows' icons sized or spaced anew: the buttons with them, the rows moved over by the new step
function Weapon.Resized()
	Weapon.Update()
	if Weapon.n > 0 then
		MelloUI.Kit:WhenOutOfCombat(Weapon.Replace, WEAPON_KEY)
	end
end

M.WeaponCount = function()
	return Weapon.n
end

-- (1.2.4) Edit Layout: the rows stand in for the game's Buffs (hidden for them), so its plate lies over them --
-- dragged, it moves the game's buff bar, which the rows hang from (GamePlace); attached to the minimap column or the
-- player frame, the plate is locked and says what they move with (MelloUI:EditLayoutCover)
local COVER_TEXT = {
	label = "Your buffs & debuffs",
	buffs = "Your buffs",   -- (2.1.30: the debuffs their own plate beside it)
	column = "They stand by the minimap and move with it (Buffs & Debuffs: Anchor, Minimap). Set Anchor to Free to move them.",
	frame = "They hang under your player frame and move with it (Buffs & Debuffs: Anchor, Unit Frame). Set Anchor to Free to move them.",
	debuffs = "Your debuffs",
}

-- the rows shown now (the player frame's or these), and whether they are the player frame's
local function ShownRows()
	local framed = rawget(M, "FrameRows") and M.FrameRows()
	local c = framed or playerRows
	if not (M.isEnabled and c) then
		return nil
	end
	local ok, shown = pcall(c.IsShown, c)
	if not ok or Secret(shown) or not shown then
		return nil
	end
	return c, framed ~= nil
end

-- the rows' rect: the container's, grown round its shown buttons and (these rows, not the player frame's) to their
-- whole room -- a line long, two rows high, out from the corner they grow from -- so the plate can be taken hold of
-- with no aura up (screen px)
local function RowsRect(c, framed, debuffs)
	local Rect = MelloUI.Safe.ScreenRect
	local l, b, r, t = Rect(c)
	if l and not framed then
		local corner, gx, gy
		local size, spacing, line
		if debuffs then
			corner, gx, gy = Apart.FlowOf()
			size, spacing, line = M.db.debuffSize or 30, M.db.debuffSpacing or 6, Apart.Line()
		else
			corner, gx, gy = FlowOf(placedSide)
			size, spacing, line = M.db.playerSize or 30, M.db.playerSpacing or 6, PlayerLine()
		end
		local okS, s = pcall(c.GetEffectiveScale, c)
		s = okS and not Secret(s) and s or 1
		local w, h = line * s, (2 * size + spacing + 10) * s
		local x = corner:find("LEFT") and l or r
		local y = corner:find("TOP") and t or b
		local rl, rb = gx > 0 and x or x - w, gy > 0 and y or y - h
		l, b, r, t = math.min(l, rl), math.min(b, rb), math.max(r, rl + w), math.max(t, rb + h)
	end
	for i = 1, select("#", c:GetChildren()) do
		local child = select(i, c:GetChildren())
		local ok, shown = pcall(child.IsShown, child)
		if ok and not Secret(shown) and shown then
			local cl, cb, cr, ct = Rect(child)
			if cl then
				if l then
					l, b, r, t = math.min(l, cl), math.min(b, cb), math.max(r, cr), math.max(t, ct)
				else
					l, b, r, t = cl, cb, cr, ct
				end
			end
		end
	end
	return l, b, r, t
end

-- (2.1.10) your rows off: the game's own bar stands, and its plate with it (a covered bar's plate went with the rows)
local function GameBarShown(entry)
	local frame = entry and entry.frame
	if not frame or (M.isEnabled and M.db.player) then
		return false
	end
	local ok, shown = pcall(frame.IsShown, frame)
	return (ok and not Secret(shown) and shown) and true or false
end

-- the debuffs' block standing now
local function ApartShown()
	local c = Apart.rows
	if not (M.isEnabled and c) then
		return nil
	end
	local ok, shown = pcall(c.IsShown, c)
	return (ok and not Secret(shown) and shown) and c or nil
end

-- (2.1.10) the plate of the game's Debuffs over the debuffs' block: dragged, it moves the bar the block hangs from
Apart.cover = {
	label = COVER_TEXT.debuffs, page = "Auras",
	visible = function(entry)
		return ApartShown() ~= nil or GameBarShown(entry)
	end,
	-- (2.1.30) its eye's default in Edit Layout's Elements list: shown while the block stands (it hangs free)
	shows = function()
		return ApartShown() ~= nil
	end,
	box = function()
		local c = ApartShown()
		if c then
			return RowsRect(c, false, true)
		end
		return nil
	end,
	locked = function()
		return nil
	end,
}

local coverSpec = {
	label = COVER_TEXT.label, page = "Auras",
	visible = function(entry)
		return ShownRows() ~= nil or GameBarShown(entry)
	end,
	-- (2.1.30; the user: "if they are set to Free, then the Edit Layout Should Automatically have them Visible and not
	-- first hidden for the player to have to enable them") the eye's default: shown while the rows stand free -- the
	-- game's Buffs is on Edit Mode's show-list, whose default follows the game's own bar, hidden for the rows. By the
	-- minimap or on the player frame they move with those: hidden until asked for
	shows = function()
		local c, framed = ShownRows()
		return c ~= nil and not framed and placedSide == nil
	end,
	box = function()
		local c, framed = ShownRows()
		if c then
			return RowsRect(c, framed)
		end
		return nil
	end,
	locked = function()
		local c, framed = ShownRows()
		if not c then
			return nil
		end
		return (framed and COVER_TEXT.frame) or (placedSide ~= nil and COVER_TEXT.column) or nil
	end,
}

-- (2.1.6) the target's rows and the nameplates' on: their switch and their area's (MelloUI.Area) -- an area off is
-- the game's own, untouched; your own rows stay (on the player frame: in their own place then)
local function TargetOn()
	return (M.isEnabled and M.db.target and Area.On("unitframes")) and true or false
end
local function PlatesOn()
	return (M.isEnabled and M.db.nameplates and Area.On("nameplates")) and true or false
end

local function SetPlayer(on)
	on = on and not inEditMode
	-- (0.20.1) Attach To The Player Frame: those rows in place of these
	local onFrame = on and M.db.playerFrame and Area.On("unitframes") and true or false
	-- (2.1.30) the plate named for what stands under it: the frame's rows hold both, these the buffs alone
	coverSpec.label = (on and not onFrame) and COVER_TEXT.buffs or COVER_TEXT.label
	if BuffFrame and MelloUI.EditLayoutCover then
		MelloUI:EditLayoutCover(BuffFrame, coverSpec)
	end
	SetFrameRows(onFrame)
	local rows = on and not onFrame
	if rows and not playerRows then
		local ok, c = pcall(NewContainer, UIParent, "player", {
			{ key = "buffs", filter = "HELPFUL", max = 40 },
			{ key = "debuffs", filter = "HARMFUL", max = 16 },
		}, { size = M.db.playerSize, durationBelow = true, compactTime = true, dispel = "player", cancel = true, book = true,
			tooltip = "ANCHOR_BOTTOMLEFT",
			anchor = (FlowOf(nil)), gx = select(2, FlowOf(nil)), gy = select(3, FlowOf(nil)), line = PlayerLine(),
			spacing = M.db.playerSpacing or 6, lineSpacing = (M.db.playerSpacing or 6) + 10, shade = true })
		if not ok then
			MelloUI:Notice("Buffs & Debuffs: your buff rows could not be made (%s).", tostring(c))
			return
		end
		playerRows = c
		flowNow = nil
	end
	if playerRows then
		PlacePlayer()
		playerRows:SetFrameStrata("LOW")
		Try(playerRows.SetEnabled, playerRows, rows and true or false)
		playerRows:SetShown(rows and true or false)
	end
	Apart.Set(rows and true or false)   -- (2.1.30: your debuffs always their own block beside the rows)
	GameBars(on and true or false)
	Weapon.Switch(on and true or false)
end

--------------------------------------------------------------------------------
-- Target
--------------------------------------------------------------------------------

local targetRows

local function GameTargetRow()
	if TargetFrame and TargetFrame.GetAuraContainer then
		local ok, c = pcall(TargetFrame.GetAuraContainer, TargetFrame)
		if ok then
			return c
		end
	end
	return nil
end

local function TargetFilter()
	return M.db.targetOnlyMine and "HARMFUL|PLAYER" or "HARMFUL"
end

-- (2.1.90; sh4dd0w, Discord 2026-11-26: "the tooltips while mouse overing are all over the place, when target has both
-- buffs and debuffs. Also the target frame itself gets in the way of hovering a buff/debuff") An aura button always
-- hands the mouse on to what lies under it (the game's forbidden aspect AlwaysPropagateInput, its children's too). Under
-- ours lie the game's own row -- invisible, still laid, in its own order (a friend's buffs first) with its own
-- tooltips -- and the target frame. Two frames of ours take the pointer there, never a click: one over the game's row,
-- one under ours. They are the target frame's children (an aura container's child would hand the mouse on too), and
-- nothing is written on a frame of the game.
-- (2.1.92; the user's login, 2026-11-27: "Error in module 'Auras' (OnEnable): Frame:SetAllPoints(): Anchoring
-- disallowed as dependent object would inherit forbidden aspects: UntrustedLayoutScriptExecution") An aura container
-- with a group carries the forbidden aspect UntrustedLayoutScriptExecution, which goes on to whatever is anchored to it
-- (ours to the game's row, the covers to ours), and the game refuses to anchor a frame that did not take that aspect
-- when it was made: the covers are made from the game's own template for it (Blizzard_CustomAuraContainer.lua, at
-- AddForbiddenAspects: "they can inherit DisableUntrustedLayoutScriptsTemplate on those frames at the point of
-- creation"). A client without that template, or a refused anchor: no covers, the rows as before 2.1.90.
local TargetCover = {}

function TargetCover.New()
	local ok, f = pcall(CreateFrame, "Frame", nil, TargetFrame, "DisableUntrustedLayoutScriptsTemplate")
	if not ok or not f then
		return nil
	end
	if f.SetMouseMotionEnabled then
		f:SetMouseMotionEnabled(true)   -- (the motion alone: a click goes on to the target frame, as before)
	end
	f:Hide()
	return f
end

-- game: the game's row; level: just under our buttons, above every button of the game's
function TargetCover.Lay(on, game, level)
	if on and not TargetCover.tried then
		TargetCover.tried = true
		local own, over = TargetCover.New(), TargetCover.New()
		if own and over and pcall(own.SetAllPoints, own, targetRows) then
			TargetCover.own, TargetCover.game = own, over
		end
	end
	local own, over = TargetCover.own, TargetCover.game
	if not own then
		return
	end
	local covered = false
	if on then
		own:SetFrameLevel(level)
		over:SetFrameLevel(level)
		over:ClearAllPoints()
		covered = game and pcall(over.SetAllPoints, over, game) and true or false
	end
	own:SetShown(on and true or false)
	over:SetShown(covered)
end

local function SetTarget(on)
	local game = GameTargetRow()
	if on and not targetRows and TargetFrame then
		local ok, c = pcall(NewContainer, TargetFrame, "target", {
			{ key = "debuffs", filter = TargetFilter(), max = 16 },
			{ key = "buffs", filter = "HELPFUL", max = 16 },
		}, { size = M.db.targetSize, swipe = true, compactTime = true, dispel = "target", tooltip = "ANCHOR_BOTTOMRIGHT",
			anchor = "TOPLEFT", gx = 1, gy = -1, line = 170, spacing = 3, shade = true })
		if not ok then
			MelloUI:Notice("Buffs & Debuffs: the target rows could not be made (%s).", tostring(c))
			return
		end
		targetRows = c
	end
	if targetRows then
		targetRows:ClearAllPoints()
		if game then
			targetRows:SetPoint("TOPLEFT", game, "TOPLEFT", 0, 0)
			targetRows:SetFrameLevel(game:GetFrameLevel() + 10)
		else
			targetRows:SetPoint("TOPLEFT", TargetFrame, "BOTTOMLEFT", 6, -4)
		end
		Try(targetRows.SetEnabled, targetRows, on and true or false)
		targetRows:SetShown(on and true or false)
		TargetCover.Lay(on and true or false, game, math.max(targetRows:GetFrameLevel() - 1, 0))
	end
	Veil(game, on and true or false)
end

-- (2.1.109; the user's film, 2026-12-01: "On the unitframes, not all debuffs and buffs show their tooltips" -- after a
-- switch from one target straight to the next, an icon answers with another aura's tooltip or with none; the icons
-- themselves are right) /melloaura tips: what the game's mouse makes of the target's rows -- every button of ours with
-- its place as the game tells it, whether the mouse counts as on it, which frames have the mouse and which one owns
-- the aura tooltip. Typed with the mouse held on an icon. Read only; a secret is told as "secret". /melloaura tips
-- 1 .. 5: one plain nudge of the rows each, to see which makes the game place its buttons' mouse again.
do
	local function Told(v)
		if Secret(v) then
			return "secret"
		elseif type(v) == "number" then
			return string.format(v == math.floor(v) and "%d" or "%.2f", v)
		end
		return tostring(v)
	end

	-- one call on a frame that may refuse it: its answers, "error" where it threw, nil where there is no such call
	local function Ask(obj, method, ...)
		local okF, fn = pcall(function()
			return obj[method]
		end)
		if not okF or type(fn) ~= "function" then
			return nil
		end
		local ok, a, b, c, d = pcall(fn, obj, ...)
		if not ok then
			return "error"
		end
		return a, b, c, d
	end

	local function Place(obj)
		local l, b, w, h = Ask(obj, "GetRect")
		return string.format("left %s, bottom %s, %s x %s", Told(l), Told(b), Told(w), Told(h))
	end

	local function Field(t, key)
		local ok, v = pcall(function()
			return t[key]
		end)
		return ok and v or nil
	end

	local function Buttons(fn)
		for _, key in ipairs(targetRows.melloGroups) do
			local n = Ask(targetRows, "GetAuraGroupFrameCount", key)
			for i = 1, (type(n) == "number" and not Secret(n)) and n or 0 do
				local b = Ask(targetRows, "GetAuraGroupFrame", key, i)
				if type(b) == "table" then
					fn(b, key, i)
				end
			end
		end
	end

	local function Lines()
		local out = {}
		local function Add(fmt, ...)
			out[#out + 1] = string.format(fmt, ...)
		end
		local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("MelloUI", "Version")
		local okS, secret = pcall(C_Secrets and C_Secrets.ShouldAurasBeSecret or error)
		Add("MelloUI %s: the target's rows and the mouse. In a fight: %s; auras secret now: %s", tostring(version),
			tostring(InCombatLockdown() and true or false), okS and Told(secret) or "?")
		if not targetRows then
			Add("The target's rows are not made (Buffs & Debuffs > Target off, or no target frame).")
			return out
		end
		local x, y = GetCursorPosition()
		local scale = UIParent:GetEffectiveScale()
		Add("The mouse: %s, %s (the screen's units %s, %s)", Told(x), Told(y), Told(x / scale), Told(y / scale))
		local game = GameTargetRow()
		Add("Our rows: shown %s, level %s, scale %s, %s", Told(Ask(targetRows, "IsShown")), Told(Ask(targetRows, "GetFrameLevel")),
			Told(Ask(targetRows, "GetEffectiveScale")), Place(targetRows))
		Add("The game's row: %s, alpha %s, level %s, %s", game and "there" or "none", Told(game and Ask(game, "GetAlpha")),
			Told(game and Ask(game, "GetFrameLevel")), game and Place(game) or "-")
		for _, c in ipairs({ { "under our rows", TargetCover.own }, { "over the game's row", TargetCover.game } }) do
			local f = c[2]
			Add("Our cover %s: %s", c[1], f and string.format("shown %s, level %s, %s", Told(Ask(f, "IsShown")),
				Told(Ask(f, "GetFrameLevel")), Place(f)) or "not made")
		end
		-- who is who, to name the frames the mouse is on
		local who = { [targetRows] = "our rows", [TargetFrame] = "the target frame" }
		if game then
			who[game] = "the game's row"
		end
		if TargetCover.own then
			who[TargetCover.own], who[TargetCover.game] = "our cover under our rows", "our cover over the game's row"
		end
		Buttons(function(b, key, i)
			who[b] = string.format("our %s %d", key, i)
		end)
		local okF, foci = pcall(rawget(_G, "GetMouseFoci") or error)
		local has = {}
		if okF and type(foci) == "table" then
			Add("The mouse is on %d frames (the game's list, the topmost first):", #foci)
			for n, f in ipairs(foci) do
				has[f] = n
				Add("  %d. %s (%s, %s)", n, who[f] or "another frame", Told(Ask(f, "GetObjectType")), Told(Ask(f, "GetDebugName")))
			end
		else
			Add("The mouse's frames could not be read.")
		end
		local tip = rawget(_G, "AuraButtonTooltip")
		local owner = tip and Ask(tip, "GetOwner") or nil
		local line = rawget(_G, "AuraButtonTooltipTextLeft1")
		Add("The aura tooltip: shown %s, owner %s, first line: %s", Told(tip and Ask(tip, "IsShown")),
			type(owner) == "table" and (who[owner] or "another frame") or Told(owner), Told(line and Ask(line, "GetText")))
		local gameLine = rawget(_G, "GameTooltipTextLeft1")
		Add("The game's tooltip: shown %s, first line: %s", Told(Ask(GameTooltip, "IsShown")), Told(gameLine and Ask(gameLine, "GetText")))
		Add("Our buttons (those shown, under the mouse or owning the tooltip):")
		Buttons(function(b, key, i)
			local shown, over = Ask(b, "IsShown"), Ask(b, "IsMouseOver")
			local owns = tip and Ask(tip, "IsOwned", b)
			if not (shown == false and over == false and not has[b] and owns ~= true) then
				local _, data = Ask(b, "GetAuraInstance")
				local t = texts[b]
				Add("  %s %d: shown %s, the mouse on it %s, in the mouse's list %s, owns the tooltip %s; its place %s; its icon %s; its aura %s (id %s)",
					key, i, Told(shown), Told(over), has[b] and ("yes, " .. has[b]) or "no", Told(owns), Place(b),
					t and t.edge and Place(t.edge) or "-", Told(type(data) == "table" and Field(data, "name") or nil),
					Told(type(data) == "table" and Field(data, "auraInstanceID") or nil))
			end
		end)
		for _, filter in ipairs({ "HARMFUL", "HELPFUL" }) do
			Add("The target's %s auras, as the game lists them:", filter)
			for i = 1, 40 do
				local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "target", i, filter)
				if not ok or type(a) ~= "table" then
					break
				end
				Add("  %d. %s (id %s, spell %s)", i, Told(Field(a, "name")), Told(Field(a, "auraInstanceID")), Told(Field(a, "spellId")))
			end
		end
		return out
	end

	-- the nudges: each plain (nothing secret in it), on our own container only
	local NUDGES = {
		{ "the rows anchored again", function()
			local game = GameTargetRow()
			targetRows:ClearAllPoints()
			if game then
				targetRows:SetPoint("TOPLEFT", game, "TOPLEFT", 0, 0)
			else
				targetRows:SetPoint("TOPLEFT", TargetFrame, "BOTTOMLEFT", 6, -4)
			end
		end },
		{ "the rows hidden and shown", function()
			targetRows:Hide()
			targetRows:Show()
		end },
		{ "the rows' scale changed a hair", function()
			local ok, s = pcall(targetRows.GetScale, targetRows)
			targetRows:SetScale((ok and not Secret(s) and s == 1) and 1.0001 or 1)
		end },
		{ "the rows told to read the auras again", function()
			targetRows:UpdateAllAuras()
		end },
		{ "every button sized again", function()
			local size = targetRows.melloLook.size
			Buttons(function(b)
				pcall(b.SetSize, b, size + 0.01, size + 0.01)
				pcall(b.SetSize, b, size, size)
			end)
		end },
	}

	-- arg: nil / "" the report's lines; "1" .. "5" a nudge, its one line
	function M.TargetTips(arg)
		local nudge = NUDGES[tonumber(arg or "") or 0]
		if not nudge then
			return Lines()
		end
		if not targetRows then
			return { "The target's rows are not made." }
		end
		local ok, err = pcall(nudge[2])
		return { ok and ("Done: " .. nudge[1] .. ". Hold the mouse on the icons again.")
			or ("Refused: " .. nudge[1] .. " (" .. tostring(err) .. ").") }
	end
end

--------------------------------------------------------------------------------
-- Enemy nameplates
--------------------------------------------------------------------------------

local plateRows = setmetatable({}, { __mode = "k" })   -- [nameplate unit frame] = container

local function GameDebuffRow(uf)
	local auras = uf and uf.AurasFrame
	return auras and auras.DebuffListFrame, auras
end

-- The plate's own debuff filter (this client's: HARMFUL|INCLUDE_NAME_PLATE_ONLY, Blizzard_NamePlateAuras -- everyone's
-- debuffs the game shows on plates); (2.1.19) Only My Debuffs: that filter with PLAYER, the engine's own sort (no
-- aura's source read: it can be secret)
local function PlateFilter(auras)
	local f = auras and auras.debuffFilterString
	if not (type(f) == "string" and not Secret(f) and f ~= "") then
		return "HARMFUL|PLAYER"
	end
	if M.db and M.db.nameplateOnlyMine ~= false and not f:find("PLAYER", 1, true) then
		f = f .. "|PLAYER"
	end
	return f
end

local function ClearPlate(uf)
	local c = plateRows[uf]
	if c then
		Try(c.SetEnabled, c, false)
		c:Hide()
	end
	Veil((GameDebuffRow(uf)), false)
end

local function FillPlate(uf, unit)
	if not (PlatesOn() and uf and unit) then
		ClearPlate(uf)
		return
	end
	local okA, enemy = pcall(UnitCanAttack, "player", unit)
	if not okA or Secret(enemy) or not enemy then
		ClearPlate(uf)
		return
	end
	local row, auras = GameDebuffRow(uf)
	local c = plateRows[uf]
	if not c then
		local ok, made = pcall(NewContainer, uf, nil, {
			{ key = "debuffs", filter = PlateFilter(auras), max = 8 },
		-- (2.1.19; the user, 2026-11-08: "should have its "Clock Icon" timer removed, and the Duration Numbers should
		-- be colored depending on the duration left") no sweep, the numbers by the time left
		}, { size = M.db.nameplateSize, swipe = false, rawSeconds = true, timeColours = true, dispel = "plates", timeKey = "plateTimePlace", tooltip = "ANCHOR_TOP",
			anchor = "BOTTOMLEFT", gx = 1, gy = 1, line = 150, spacing = 2 })
		if not ok then
			return   -- the game's row stays
		end
		c = made
		plateRows[uf] = c
	end
	c:ClearAllPoints()
	if row then
		c:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
		local okL, level = pcall(row.GetFrameLevel, row)
		if okL and not Secret(level) and level then
			c:SetFrameLevel(level + 2)
		end
	else
		c:SetPoint("BOTTOMLEFT", uf, "TOPLEFT", 0, 4)
	end
	Try(c.SetUnit, c, unit)
	Try(c.SetEnabled, c, true)
	-- the game hands the same token (nameplate1 ...) to the next mob: the
	-- container sees no new unit, so it is told to look again
	Try(c.UpdateAllAuras, c)
	c:Show()
	Veil(row, true)
end

local function PlateOf(unit)
	local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
	if ok and plate and not (plate.IsForbidden and plate:IsForbidden()) then
		return plate.UnitFrame
	end
	return nil
end

local function AllPlates(fn)
	local ok, plates = pcall(C_NamePlate.GetNamePlates)
	if ok and type(plates) == "table" then
		for _, plate in ipairs(plates) do
			if plate.UnitFrame and not (plate.IsForbidden and plate:IsForbidden()) then
				fn(plate.UnitFrame, plate.UnitFrame.unit or plate.namePlateUnitToken)
			end
		end
	end
end

local function SetNameplates(on)
	AllPlates(function(uf, unit)
		if on then
			FillPlate(uf, unit)
		else
			ClearPlate(uf)
		end
	end)
end

--------------------------------------------------------------------------------
-- Events, Edit Mode, lifecycle
--------------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
Weapon.events = eventFrame   -- (0.20.1: the weapon buffs' events, while your rows show)
Perf.SetScript(eventFrame, "OnEvent", function(_, event, unit)
	if event == "WEAPON_ENCHANT_CHANGED" or event == "WEAPON_SLOT_CHANGED" or event == "UNIT_INVENTORY_CHANGED" then
		Weapon.Update()
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		local uf = PlateOf(unit)
		if uf then
			FillPlate(uf, unit)
		end
	elseif event == "NAME_PLATE_UNIT_REMOVED" then
		local uf = PlateOf(unit)
		if uf then
			ClearPlate(uf)
		end
	elseif event == "PLAYER_TARGET_CHANGED" then
		-- a new target is still "target" to the container: it follows the
		-- unit's aura changes, not who the unit is (user, 2026-09-23: the
		-- last target's buffs stayed), so it is told to look again
		if targetRows and targetRows:IsShown() then
			Try(targetRows.UpdateAllAuras, targetRows)
		end
	end
end)

local editHooked = false

-- (through the kit's one Edit Mode registration, the bus's 'editmode';
-- audit, 2026-09-24) and the column under the minimap (the bus's 'column',
-- told after it was laid again; the Minimap Kit switched on or off). Taken
-- at the first enable, never at login for a player without this module.
-- (2.1.30; the user, with Anchor Free: "Debuffs (hidden)" in Edit Layout) at Edit Layout's first open after 2.1.30, both
-- plates' eyes on while your rows stand free -- an eye kept hidden from before (Mello's profile hid the game's Debuffs,
-- whose plate is now your debuffs') let go once; the player's own choices after that stay
local function ShowPlatesOnce(showing)
	local db = M.db
	if not (showing and M.isEnabled and db and db.player) or db.platesShown then
		return
	end
	local EL = MelloUI.EditLayout
	local K = type(EL) == "table" and EL.Picker or nil
	if not (K and K.ShowEntry and MelloUI.MoverEntry) then
		return
	end
	for _, f in ipairs({ BuffFrame or false, DebuffFrame or false }) do
		local entry = f and MelloUI:MoverEntry(f)
		local spec = entry and entry.covered and (f == BuffFrame and coverSpec or Apart.cover)
		if spec and spec.shows and spec.shows(entry) then
			K.ShowEntry(entry)
		end
	end
	db.platesShown = true
end

local function WatchEditMode()
	if editHooked then
		return
	end
	editHooked = true
	MelloUI:On("editlayout", ShowPlatesOnce, M)
	MelloUI:On("editmode", function(entering)
		inEditMode = entering
		if M.isEnabled and M.db.player then
			SetPlayer(not entering)
		end
	end, M)
	MelloUI:On("column", FollowColumn, M)
	MelloUI:On("colours", DispelColoursChanged, M)   -- (2.1.54: the type borders' tint, Look > Colours)
	MelloUI:On("module", function(name)
		if name == "MinimapPanel" then
			FollowColumn()
		end
	end, M)
end

local function ApplyAll()
	local db = M.db
	SetPlayer(M.isEnabled and db.player)
	SetTarget(TargetOn())
	SetNameplates(PlatesOn())
end

-- the events a kind of rows needs, only while its switch is on (one look Q9:
-- with the three switches the only ones, all three off is nothing at all --
-- no rows, no events)
local function Events()
	if PlatesOn() then
		eventFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
		eventFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
	else
		eventFrame:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
		eventFrame:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
	end
	if TargetOn() then
		eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
	else
		eventFrame:UnregisterEvent("PLAYER_TARGET_CHANGED")
	end
end

function M:OnEnable(db)
	self.db = db
	if (db.player or db.target or db.nameplates) and not Available() then
		MelloUI:Notice("Buffs & Debuffs: this client has no aura container, so the game's own rows stay.")
		return
	end
	WatchEditMode()
	Events()
	ApplyAll()
end

function M:OnDisable()
	eventFrame:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
	eventFrame:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
	eventFrame:UnregisterEvent("PLAYER_TARGET_CHANGED")
	SetPlayer(false)
	SetTarget(false)
	SetNameplates(false)
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	if not M.isEnabled then
		return
	end
	if key == "player" then
		SetPlayer(value)
	elseif key == "playerFrame" then
		-- (the rows are protected -- right-click cancels a buff --: shown or hidden out of combat only)
		MelloUI.Kit:WhenOutOfCombat(function()
			SetPlayer(M.isEnabled and M.db.player)
		end, FRAME_PLACE_KEY .. ": switched")
	elseif key == "target" then
		SetTarget(TargetOn())
		Events()
	elseif key == "nameplates" then
		SetNameplates(PlatesOn())
		Events()
	elseif key == "playerColumn" then
		PlacePlayer()
	elseif key == "playerAnchor" then
		-- (2.1.30) the one choice written to the two switches it stands for, each through the settings' path
		local frame, column = value == "frame", value == "minimap"
		if (db.playerFrame and true or false) ~= frame then
			MelloUI:NotifySettingChanged("Auras", "playerFrame", frame)
		end
		if (db.playerColumn and true or false) ~= column then
			MelloUI:NotifySettingChanged("Auras", "playerColumn", column)
		end
	elseif key == "playerSize" or key == "playerPerRow" then
		Resize(playerRows, db.playerSize, PlayerLine())
		Weapon.Resized()
	elseif key == "debuffSize" or key == "debuffPerRow" then
		Resize(Apart.rows, db.debuffSize, Apart.Line())
	elseif key == "debuffSpacing" or key == "debuffGrow" or key == "debuffNewRows" then
		Apart.Relayout()
	elseif key == "playerFrameSize" then
		Resize(frameRows, db.playerFrameSize)
		Weapon.Resized()
	elseif key == "playerFrameGrow" then
		MelloUI.Kit:WhenOutOfCombat(PlaceOnFrame, FRAME_PLACE_KEY)
	elseif key == "playerSpacing" or key == "playerGrow" or key == "playerNewRows" then
		Relayout()
	elseif key == "targetSize" then
		Resize(targetRows, db.targetSize)
	elseif key == "nameplateSize" then
		for _, c in pairs(plateRows) do
			Resize(c, db.nameplateSize)
		end
	elseif key == "textFont" then
		for b, t in pairs(texts) do
			SizeTexts(b, t.size)
		end
	elseif DISPEL_KEY[key] then
		-- (2.1.54) every icon made so far: its type borders on the settings now (the rows are protected: out of combat)
		MelloUI.Kit:WhenOutOfCombat(DispelSettingChanged, "Auras: type borders")
	elseif key == "timePlace" or key == "plateTimePlace" then
		-- (2.1.54) every icon made so far: its time on its new place, at its size there (our own font strings: in a
		-- fight too)
		for b, t in pairs(texts) do
			LayTime(b)
			SizeTexts(b, t.size)
		end
	elseif key == "nameplateOnlyMine" then
		-- (2.1.19) every plate's row on its new filter
		for uf, c in pairs(plateRows) do
			local _, auras = GameDebuffRow(uf)
			Try(c.SetAuraGroupFilterString, c, "debuffs", PlateFilter(auras))
			Try(c.UpdateAllAuras, c)
		end
	elseif key == "targetOnlyMine" and targetRows then
		Try(targetRows.SetAuraGroupFilterString, targetRows, "debuffs", TargetFilter())
		Try(targetRows.UpdateAllAuras, targetRows)
	end
end

-- (2.1.6) an area's switch moved (MelloUI.Area): its rows on, or the game's back -- your rows on the player frame
-- out of combat (they are protected: right-click cancels a buff)
Area.Listen("unitframes", function()
	if not M.isEnabled then
		return
	end
	SetTarget(TargetOn())
	Events()
	MelloUI.Kit:WhenOutOfCombat(function()
		SetPlayer(M.isEnabled and M.db.player)
	end, FRAME_PLACE_KEY .. ": the Unit Frames area")
end, "Auras: the Unit Frames area")
Area.Listen("nameplates", function()
	if M.isEnabled then
		SetNameplates(PlatesOn())
		Events()
	end
end, "Auras: the Nameplates area")

MelloUI:Profile("Auras", "events", eventFrame)
