--------------------------------------------------------------------------------
-- MelloUI - Unit Frame Panel
--
-- The player, target, focus, pet and target-of-target frames dressed in the
-- painted kit (Modules/Kit.lua) on the game's own layout: the game's single
-- frame picture (UI-HUD-UnitFrame-*-PortraitOn: ring, name band, both bar
-- rims in one texture) is faded and kit pieces stand on the game's own
-- sub-rects, as regions / children of the frames they replace, so they follow
-- Edit Mode's scale and the game's art swaps (vehicle, elite / rare rings,
-- the minus-mob bar). Rules: docs/WINDOW-RULES.md + docs/plans/hud_kit_plan.md
-- section 1 (secure frames: geometry out of combat only; secret values: every
-- read guarded). User's picks (kit_raw/unitframe_catalog.png, 2026-09-21):
--   B3  the P1 bracket on each bar, capless on the ring side, the far gem cap
--       grown outward, the fill on the whole rect behind it
--   R1  window/portrait_ring with its OPENING on the game's portrait rect
--   L1  buttons/orb under the level number (and the PvP badge's circle)
--   N3  the tabs/top title plate on the name band -- retired 2026-10-03
--       (user: longer names did not fit it): the name centred on the band's
--       rect as before, the nameplates' soft shade behind it (below), on
--       every unit frame's name
--   the level orb's dark ground under the number, as the nameplates' (user,
--       2026-10-03: Kit:OrbDisc)
-- The game's elite / rare / boss rings are faded; the Elite / Rare / Rare
-- Elite / Boss marks (0.15.0, Modules/KitMarks.lua, the option `marks`) put
-- the target's and focus's ring and level orb in the unit's metal with a
-- crest on the ring's top gem instead (below). Bar Textures drops its shaped
-- mask on a bracketed bar (MelloUI.Kept.bracketOf) so the flat fill spans the rect
-- under the rails.
-- Covers the Dark Mode group "unitframes" while on (Kit:Cover).
-- The UI shade (0.14.0, Modules/KitShade.lua, its area "unitframes"): each
-- unit frame is one element whose shade lies under the whole frame (below).
-- (one-look D5) Level Up, XP Gain, the frames' parts (PartsOf / CoverOf /
-- RingOf), the stand-ins' dressing and the Reminder widget's anchor are the
-- Unit Frames module's (core, Modules/UnitFrames.lua); this skin fills its
-- painted ring, orb, bracket, party circle and dressing in through
-- UF:SetSkinHooks (below). Its own painted level circle (PartyLevel) and
-- hugging name band (NameShade) stay its look; the core's level on the name
-- line and its line band step aside while it covers the frames.
-- (one-look F1) M.PreviewCrest(texture, elite): the configurator preview's
-- Elite mark (Core/ConfigPreview.lua asks it; below).
-- /ufdump [player|target|focus|pet|tot|party|party1] [frames|reps] prints a frame's
-- art into the copy window.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("UnitFramePanel")
local hooksecurefunc = Perf.hooksecurefunc

-- (fr-17) the player frame on the screen -- MelloUI's own while it stands in (MelloUI.Units, Modules/UnitFramesOwn.lua),
-- else the game's -- and the game's update hooks through it (a world without that file: the game's frame, a plain hook)
local function ScreenPlayer()
	local U = MelloUI.Units
	return U and U.Player() or _G.PlayerFrame
end
local function UnitsHook(fname, fn)
	local U = MelloUI.Units
	if U then
		U.Hook(fname, fn)
	elseif type(rawget(_G, fname)) == "function" then
		hooksecurefunc(fname, fn)
	end
end
local function ScreenPlayerName()
	local U = MelloUI.Units
	return U and U.PlayerName() or _G.PlayerName
end
local function ScreenPlayerLevel()
	local U = MelloUI.Units
	return U and U.PlayerLevel() or _G.PlayerLevelText
end
-- (fr-17 stage 2) the target frame on the screen -- MelloUI's own while it stands in (Modules/UnitFramesTarget.lua)
local function ScreenTarget()
	local U = MelloUI.Units
	return U and U.Target() or rawget(_G, "TargetFrame")
end
-- (fr-17 stage 3) the focus frame on the screen -- MelloUI's own while it stands in (Modules/UnitFramesTarget.lua)
local function ScreenFocus()
	local U = MelloUI.Units
	return U and U.Focus() or rawget(_G, "FocusFrame")
end
-- (fr-17 stage 4) the pet frame on the screen and its parts by the game's global names -- MelloUI's own while it stands
-- in (Modules/UnitFramesPet.lua), else the game's
local function ScreenPet()
	local U = MelloUI.Units
	return U and U.Pet() or rawget(_G, "PetFrame")
end
local PET_GLOBALS = { texture = "PetFrameTexture", portrait = "PetPortrait", name = "PetName", health = "PetFrameHealthBar",
	mana = "PetFrameManaBar", healthMask = "PetFrameHealthBarMask", flash = "PetFrameFlash", attack = "PetAttackModeTexture" }
local function PetPart(key)
	local U = MelloUI.Units
	if U and U.PetPart then
		return U.PetPart(key)
	end
	return rawget(_G, PET_GLOBALS[key])
end
local Kit = MelloUI.Kit
-- (2.1.0) the ornate frame sets (Modules/KitSets.lua; nil in a test world without it): a frame's one picture
local Sets = Kit.Sets
-- (one-look D5) the core's Unit Frames module (loaded before this file; nil
-- in a test world without it): this skin's pieces handed to it, below
local UF = MelloUI:GetModule("UnitFrames")
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local bracketOf = MelloUI.Kept.bracketOf
local kitRingOn = MelloUI.Kept.kitRingOn
local pieceNameOf = MelloUI.Kept.pieceNameOf
local pieceOf = MelloUI.Kept.pieceOf
local portraitSavedOf = MelloUI.Kept.portraitSavedOf
local repOf = MelloUI.Kept.repOf

-- (0.19.8) Frame Backdrop's looks: none, the action bars' gems, or a border
-- library style (all but its Backdrop: the gems are that look here, as on
-- the bars)
local BACKDROP_LOOKS = { { value = "none", label = "None" }, { value = "red", label = "Red gems" },
	{ value = "iron", label = "Iron gems" } }
for _, look in ipairs(Kit.squareLooks or {}) do
	if look.style ~= "backdrop" then
		BACKDROP_LOOKS[#BACKDROP_LOOKS + 1] = { value = look.value, label = look.label }
	end
end

local M = MelloUI:RegisterModule("UnitFramePanel", {
	title = "Unit Frames Kit",
	desc = "The player, target, focus and pet frames dressed in the painted kit on the game's own layout.",
	-- (include: the option below sits under this row on UI Modifications' HUD tab)
	window = { label = "Unit frames", desc = "The player, target, focus, pet and party frames in the painted art.", tab = "HUD", include = true },
	enabledByDefault = true,
	defaults = { marks = true, barBackground = "kit", barBackgroundAlpha = 100, backdrop = "none", backdropBackground = "stone" },
	options = {
		{ type = "toggle", key = "marks", name = "Elite and Rare Marks",
		  desc = "The target's and focus's ring and level in gold for elites, silver for rares and bronze for bosses, with a small crest." },
		{ type = "dropdown", key = "barBackground", name = "Bar Background", values = {
			{ value = "kit", label = "Painted Trough" },
			{ value = "dark", label = "Dark" },
			{ value = "texture", label = "Bar Texture, Dark" },
			{ value = "none", label = "None" },
		  },
		  desc = "What shows behind the empty part of the unit frames' bars." },
		{ type = "slider", key = "barBackgroundAlpha", name = "Bar Background Opacity", min = 0, max = 100, step = 5,
		  format = function(v) return math.floor(v + 0.5) .. "%" end,
		  desc = "How solid the bars' background is. Lower lets the world show through." },
		{ type = "dropdown", key = "backdrop", name = "Frame Backdrop", values = BACKDROP_LOOKS,
		  desc = "A stone backdrop behind the player, target and focus frames, with a border of your choice." },
		{ type = "dropdown", key = "backdropBackground", name = "Frame Backdrop Background", values = Kit.buttonLooks.backgrounds,
		  desc = "What shows inside the unit frames' backdrop." },
		-- (Level Up and XP Gain: the Unit Frames module's since one-look D5)
	},
})

local skin = nil
local active = false
local hooked = false

local FRAMES = {
	player = function() return ScreenPlayer() end,
	target = function() return ScreenTarget() end,
	focus = function() return ScreenFocus() end,
	pet = function() return ScreenPet() end,
	tot = function() local tf = ScreenTarget() return tf and tf.totFrame end,
	party = function() return PartyFrame end,
	party1 = function() return PartyFrame and PartyFrame.GetPartyMemberFrame and PartyFrame:GetPartyMemberFrame(1) end,
}

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number

--------------------------------------------------------------------------------
-- The UI shade (0.14.0; the one shade system, Modules/KitShade.lua, its area
-- "unitframes"; user, 2026-09-26: on by default, outline pieces only). Each
-- unit frame is ONE element -- the player, the pet, the target, the focus,
-- the target of target, each party member with its pet -- drawn by a
-- shade frame one level under the frame the unit's art stands on: every
-- partner lies under the whole frame (a health bar's under the name band and
-- the ring, which are regions of frames below the bar's), over the world.
-- The shade frame is never anchored on an Edit Mode system: the player's,
-- target's and focus's element is rooted on their container (the frame
-- under their content, one level above the unit's button), the party
-- backdrop's on the backdrop; the pet frame (a system with no container,
-- its art on its own button; Edit Mode may move it off the player frame,
-- to UIParent) gets a shade frame of its own (KitShade's opts.host), its
-- child one level under it, anchored on its picture. The target of target
-- stands five levels over its target frame (the game's) and over that
-- frame's bottom edge, under its ring: its shade frame sits at the target
-- frame's own level, so its shade never lies on the target's art. Only the
-- pieces on the frame's outline get one: the portrait ring, the bars'
-- brackets (a bracket running capless into the ring fades
-- out softly on that side: the left on the player's, the right on the
-- mirrored target's), the level / PvP orbs, and the party backdrop's rail.
-- Never the trough, the ring's cover over the bars' ends (a crop) or a faded
-- picture. The party members lie on that backdrop's stone while Edit Mode
-- shows it: their own shade is put away then (never a dark halo on a
-- surface). Each unit's shade is made on its frame's FIRST SHOW, never
-- before (nothing built at login for a frame nobody sees: a focus never
-- set, the party pool's hidden members -- the game keeps four --, the
-- backdrop Edit Mode shows only when asked); its parts wait in order.
--------------------------------------------------------------------------------
local SHADE_AREA = "unitframes"
local DUE_KEY = "Unit frames: shade on first show"   -- (Kit:WhenOutOfCombat's key)
-- a square piece drawn at its rect's size, not at its kit scale (the ring
-- round its portrait, the orb on its circle): KitShade reads its shade's
-- scale from the width it is drawn at (one table for every such part)
local DRAWN = { drawn = true }

-- the unit frame's element (nil where the shade system is not loaded);
-- opts: KitShade's (read once, on the element's first ask)
local function ShadeOf(root, opts)
	if not (root and Kit.ShadeElement) then
		return nil
	end
	local ok, el = pcall(Kit.ShadeElement, Kit, root, SHADE_AREA, opts)
	return ok and el or nil
end

-- the pet frame's element: its own shade frame, a child of the pet's button
-- one level under it (hidden, scaled and moved with it wherever Edit Mode
-- puts it), anchored on its picture -- never on the pet frame itself (made
-- once, out of combat: MakeUnit's)
local function PetShade(pf, picture)
	if not (Kit.ShadeElement and pf and picture) then
		return nil
	end
	local host = CreateFrame("Frame", nil, pf)
	host:SetFrameLevel(math.max(pf:GetFrameLevel() - 1, 0))
	host:EnableMouse(false)
	host:SetAllPoints(picture)
	host.ignoreInLayout = true
	host.kitShadeHost = true
	return ShadeOf(pf, { host = host })
end

-- a drawn piece re-sized (a rect laid out after the piece was made, its
-- sizer): its shade reaches as far at the new size -- from the size set, no
-- read; nothing when the size is the same (Kit:ShadowFit). KitShade's
-- DrawnScale's measure (the piece's painted width, Kit:Size)
local Drawn_OnSetSize = Perf.Shared("SetSize on a unit frame's ring or orb: its shade", function(tex, w)
	w = Num(w)
	local pw = w and w > 0 and tex.kitShadow and pieceNameOf[tex] and Kit:Size(pieceNameOf[tex], 1)
	if pw and pw > 0 then
		Kit:ShadowFit(tex, w / pw)
	end
end)

-- one outline part added to a made element
local function AddPart(el, rep, drawn)
	if not el then
		return
	end
	if drawn then
		local tex = rawget(rep, "tex")
		if tex and not tex.melloShadeSized then
			tex.melloShadeSized = true
			hooksecurefunc(tex, "SetSize", Drawn_OnSetSize)
		end
		el:Add(rep, DRAWN)
	else
		el:Add(rep)
	end
end

-- A unit: its shade's element and parts, made on its frame's first show.
--   { watch = the frame whose first show makes it, root = the element's
--     root, picture = (the pet) its own shade frame's anchor, party = (a
--     party member) its shade frame put away with the backdrop, under = (a
--     target of target) the frame whose level its shade frame takes, el =
--     the element once made, made, due, n, [2i - 1] = rep, [2i] = drawn }
local function Unit(watch, root)
	if not (watch and root) then
		return nil
	end
	return { watch = watch, root = root, n = 0 }
end

-- one outline part of the unit: a rep (its strip, skin or texture);
-- `drawn` for a square piece fitted to its rect. Kept until the unit is made
local function Shade(u, rep, drawn)
	if not (u and rep) then
		return
	end
	if u.made then
		AddPart(u.el, rep, drawn)
		return
	end
	local n = u.n + 2
	u[n - 1], u[n], u.n = rep, drawn and true or false, n
end

-- The party backdrop (Edit Mode's "Show Party Frame Background") shown: the
-- members lie on its stone, so their shade frames are hidden and the
-- backdrop's rail carries the group's shade; hidden: each member's own.
-- Shade frames are ours (never protected): shown and hidden in a fight too.
local function PartyShadeSync()
	local bg = PartyFrame and PartyFrame.Background
	if not (skin and bg) then
		return
	end
	-- (a secret or refused answer: the backdrop counted as hidden, each
	-- member keeping its shade)
	local ok, shown = pcall(bg.IsShown, bg)
	local own = not (ok and not Secret(shown) and shown)
	for _, u in pairs(skin.party) do
		local el = u.el
		local host = el and el.host
		if host then
			host:SetShown(own)
		end
	end
end

-- the unit's element made and its parts added, in order (out of combat: a
-- shade frame is a unit frame's child)
local function MakeUnit(u)
	if u.made then
		return
	end
	u.made = true
	local el
	if u.picture then
		el = PetShade(u.root, u.picture)
	else
		local opts = nil
		local under = u.under
		if under then
			local okU, lu = pcall(under.GetFrameLevel, under)
			local okR, lr = pcall(u.root.GetFrameLevel, u.root)
			lu, lr = okU and Num(lu), okR and Num(lr)
			if lu and lr and lu - lr < -1 then
				opts = { level = lu - lr }
			end
		end
		el = ShadeOf(u.root, opts)
	end
	u.el = el
	-- (a member's shade frame first, so the backdrop's state reaches it
	-- before its parts are made)
	if el and u.party then
		el:Host()
	end
	for i = 1, u.n, 2 do
		AddPart(el, u[i], u[i + 1])
		u[i], u[i + 1] = nil, nil
	end
	u.n = 0
	if u.party then
		PartyShadeSync()
	end
end

-- the units shown for the first time, made (out of combat)
local function MakeDue()
	local list = skin and skin.due
	if not list then
		return
	end
	-- (each on its own: one unit's error never strands the rest)
	for i = 1, #list do
		local u = list[i]
		list[i] = nil
		local ok, err = pcall(MakeUnit, u)
		if not ok then
			geterrorhandler()(err)
		end
	end
end

local function Due(u)
	if u.made or u.due then
		return
	end
	u.due = true
	local list = skin.due
	list[#list + 1] = u
	Kit:WhenOutOfCombat(MakeDue, DUE_KEY)
end

-- a watched frame's show: its unit made the first time (after it, a lookup)
local Unit_OnShow = Perf.Shared("OnShow on a unit frame: its shade, the first time", function(frame)
	local u = skin and skin.units[frame]
	if u then
		skin.units[frame] = nil
		Due(u)
	end
end, "script")

-- the unit made now when its frame is seen (a secret or refused answer
-- too), else on its first show
local function Watch(u)
	if not u then
		return
	end
	local watch = u.watch
	local ok, seen = pcall(watch.IsVisible, watch)
	if ok and not Secret(seen) and not seen then
		skin.units[watch] = u
		Perf.HookScript(watch, "OnShow", Unit_OnShow)
	else
		Due(u)
	end
end

local function Replace(region, opts)
	if not region then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Unit frames: no kit piece mapped for %s", tostring(key))
		end
		return nil
	end
	skin.reps[#skin.reps + 1] = rep
	if active then
		rep:Enable()
	end
	return rep
end

local function Follow(rep, region)
	if not (rep and region) then
		return
	end
	local function Sync()
		if active then
			rep:SetShown(region:IsShown())
		end
	end
	hooksecurefunc(region, "Show", Sync)
	hooksecurefunc(region, "Hide", Sync)
	hooksecurefunc(region, "SetShown", Sync)
	skin.followers[#skin.followers + 1] = { rep = rep, region = region }
	Sync()
end

-- The game's frame picture and its decorative variants, faded (one rep each).
local function FadeArt(list)
	for _, entry in ipairs(list) do
		local region, key = entry[1], entry[2]
		if region then
			Replace(region, { as = key })
		end
	end
end

-- Bar Background (0.19.0; user, 2026-10-04: "i need a option to change the
-- unitframe background"): what lies in a bracket's opening under the fill,
-- the heals coming in (HealerFrames) and the rails -- the bracket's trough.
-- One look for every bracketed bar here (the player, target, focus, pet,
-- target of target, party members, the preview's stand-ins): "kit" the
-- painted trough as before, "dark" a flat innerPanel, "texture" the Bar
-- Texture's finish in mainWindow, "none" nothing; its opacity. Set on the
-- trough itself (MelloUI's region): a palette paint follows the palette and
-- the dark-mode shade, the painted trough the kit's colours.
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BACKGROUND_KEY = { dark = "innerPanel", texture = "mainWindow" }

local function TroughFile(look)
	if look == "texture" then
		local bt = MelloUI:GetModule("BarTextures")
		local file = bt and bt.PreviewTexture and bt.PreviewTexture("unitframes")
		return file or MelloUI.Widgets.BarFill()
	end
	return WHITE
end

local function DressTrough(rep)
	local trough = rep and rep.trough
	if not trough then
		return
	end
	local db = M.db or {}
	local look = db.barBackground
	local key = BACKGROUND_KEY[look]
	if key then
		Kit:Apply(trough, nil)   -- (no piece: out of the kit's colours and tiling)
		trough:SetTexture(TroughFile(look))
		trough:SetTexCoord(0, 1, 0, 1)
		Kit:Paint(trough, key, "vertex")
	elseif pieceNameOf[trough] ~= "bars/trough" then
		Kit:Unpaint(trough, "vertex")
		trough:SetVertexColor(1, 1, 1)
		Kit:Apply(trough, "bars/trough")
	end
	local alpha = Num(db.barBackgroundAlpha) or 100
	trough:SetAlpha(look == "none" and 0 or math.max(0, math.min(1, alpha / 100)))
end

local function DressTroughs()
	if not skin then
		return
	end
	for _, rep in ipairs(skin.reps) do
		if rep.kind == "bar" then
			DressTrough(rep)
		end
	end
end

-- the Bar Texture changed: the "texture" troughs take the new finish
local function OnBarSetting(module, key)
	if module == "BarTextures" and (key == "texture" or key == "unitframes") and M.db and M.db.barBackground == "texture" then
		DressTroughs()
		if Sets then
			Sets.LayUnits()   -- (2.1.0: the set pictures' holes)
		end
	end
end

-- (2.1.0; the user, 2026-11-03: "in some cases you will see the textures overlapping on the unitframes") a boxed look
-- of the Unit Frame Border row stands round the health bar, its top rail its depth above the bar: the name over the
-- bar rises by that depth, clear of it (the bracket, the row's default, has none above the bar): 0 without one
local function NameLift(bar)
	local rep = bar and repOf[bar]
	local border = rep and rep.libraryStyle and rep.libraryBorder
	if not (border and border.shown) then
		return 0
	end
	local _, y = border:Inset()
	return y or 0
end

-- the names over the bars placed again (a health bar's border changed, its onBarChanged; a health bar dressed)
local function PlaceNames()
	for _, entry in ipairs(skin and skin.names or {}) do
		entry.place()
	end
end

-- A bar's bracket (B3): regions of the bar itself in the layer over its
-- fill, fitted to `rect`; Bar Textures told to drop its mask.
local function SkinBar(bar, rect, picture, mirrored, health)
	if not (bar and rect and picture) or repOf[bar] ~= nil then
		return bar and repOf[bar] or nil
	end
	local layer, sublevel, troughLayer, troughSub = Kit:BracketLayers(bar)
	-- a health bar keeps its end gem red (UnitFrameHealthBar), the others are iron
	local key = (health and "UnitFrameHealthBar" or "UnitFrameBar") .. (mirrored and "Mirrored" or "")
	local rep = Replace(picture, { as = key, parent = bar, rect = rect, noFade = true,
		layer = layer, sublevel = sublevel, troughLayer = troughLayer, troughSub = troughSub })
	repOf[bar] = rep or false
	if not rep then
		return nil
	end
	DressTrough(rep)
	local textures = MelloUI:GetModule("BarTextures")
	rep.onEnable = function()
		bracketOf[bar] = true
		if textures and textures.RefreshMask then
			textures:RefreshMask(bar)
		end
	end
	rep.onDisable = function()
		bracketOf[bar] = nil
		if textures and textures.RefreshMask then
			textures:RefreshMask(bar)
		end
	end
	if active then
		rep.onEnable()
	end
	if health then
		rep.onBarChanged = PlaceNames
		PlaceNames()
	end
	-- the rect changes with the game's own re-layouts (the target's minus-mob bar)
	Perf.HookScript(rect, "OnSizeChanged", function()
		if active then
			Kit:WhenOutOfCombat(function() rep:Refit() end)
		end
	end)
	return rep
end

--------------------------------------------------------------------------------
-- (2.1.0) The frame sets (Oldschool > Borders' Frame Set: Modules/KitSets.lua; the user, 2026-11-01: "Our oldschool
-- unitframes do not have 1 texture borders like we did on default and modern ... more detail, more ornate, like
-- beutifull oldschool unitframes", "i want all 3 as choice"). While a set's numbers are there every frame wears ONE
-- picture -- its shape's painting (the player's, the target's and focus's mirrored, the small one on the targets of
-- target, the pet and the party), laid by Kit.Sets over its bars and under its texts -- in place of the ring, the
-- bars' brackets, the ring's cover over their ends and the tucks, none of which is made; the name centred on the
-- painting's plaque (no name shade: the plaque is dark), the level orb kept (its own badge on the ring's lower edge),
-- the marks a crest over the ring, the combo points round the ring's painted edge, Bar Background the holes' ground.
-- The frame's backdrop (Frame Backdrop) is not laid round a painting.
--------------------------------------------------------------------------------
local SetSkin = { entries = {} }

-- the paintings wanted: the sets' numbers loaded
function SetSkin.On()
	return Sets ~= nil and Sets.Data() ~= nil
end

-- a frame of MelloUI's own (its bars, masks and texts ours to lay): Units' frames, a party stand-in
function SetSkin.Own(frame, standIn)
	local U = MelloUI.Units
	return (standIn or (U and type(U.mine) == "table" and U.mine[frame])) and true or false
end

-- a hole's ground in Bar Background's look (as a bracket's trough was: DressTrough)
function SetSkin.Ground(tex)
	local db = M.db or {}
	local look = db.barBackground
	local key = BACKGROUND_KEY[look]
	if key then
		Kit:Apply(tex, nil)
		tex:SetTexture(TroughFile(look))
		tex:SetTexCoord(0, 1, 0, 1)
		Kit:Paint(tex, key, "vertex")
	elseif pieceNameOf[tex] ~= "bars/trough" then
		Kit:Unpaint(tex, "vertex")
		tex:SetVertexColor(1, 1, 1)
		Kit:Apply(tex, "bars/trough")
	end
	local alpha = Num(db.barBackgroundAlpha) or 100
	tex:SetAlpha(look == "none" and 0 or math.max(0, math.min(1, alpha / 100)))
end

-- Bar Textures told a fill lies in a hole now, or no longer (its own shape mask off or back, as under a bracket)
function SetSkin.Bracket(bar)
	local textures = MelloUI:GetModule("BarTextures")
	if textures and textures.RefreshMask then
		textures:RefreshMask(bar)
	end
end

-- a frame's picture: registered once (Kit.Sets keeps one per game picture), laid now while the skin is on
function SetSkin.Lay(args)
	local e = Sets and Sets.Unit(args)
	if not e then
		return nil
	end
	if not e.paintGround then
		e.paintGround, e.bracket = SetSkin.Ground, SetSkin.Bracket
		SetSkin.entries[#SetSkin.entries + 1] = e
	end
	if active then
		Sets.UnitShown(e, true)
	end
	return e
end

-- every picture with the skin (on) or put away and its frame's own given back (off)
function SetSkin.Shown(on)
	for _, e in ipairs(SetSkin.entries) do
		Sets.UnitShown(e, on)
	end
	-- (2.1.109: the twins' other parts with their paintings -- laid after them, given back after them)
	if UF and UF.LayTwins then
		UF:LayTwins()
	end
	if Sets and Sets.LevelsShown then
		Sets.LevelsShown(on)   -- (2.1.58: the level badges with the skin)
	end
	if Sets then
		Sets.PartyWorn(on and SetSkin.On())   -- (the portrait party's room: Group Frames' Vertical Spacing)
	end
	for portrait in pairs(SetSkin.round) do
		SetSkin.Round(portrait, on)   -- (2.1.58: the round portrait with the skin)
	end
end
SetSkin.round = setmetatable({}, { __mode = "k" })   -- [portrait] = { mask, on } (SetSkin.Round, below)

-- a picture laid again out of a fight (its game picture re-atlased: a target's classification, a party member's art)
function SetSkin.Relay(e)
	if e and active then
		Kit:WhenOutOfCombat(function()
			Sets.LayUnit(e)
		end, e)
	end
end

-- The ring's width and the portrait's size, as the client reads them back;
-- nothing where one is secret on this client
local function ReadFit(ring, portrait)
	local rw = ring.tex:GetWidth()
	local w, h = portrait:GetSize()
	if Secret(rw) or Secret(w) or Secret(h) then
		return nil
	end
	return rw, w, h
end

-- [portrait] = its refit, for the SetPortraitTexture hook (a side table: no
-- field of the game's portrait written)
local refits = setmetatable({}, { __mode = "k" })
-- (0.20.4) the round mask a ringed portrait gets besides the game's (SkinRing's RoundMask)
local ROUND_PORTRAIT_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- (2.1.58) the same under a frame set (v204/roundfade: "round whatever the game's mask"): the player's portrait keeps a
-- round mask of ours beside the game's while the set's painting dresses it -- a set's ring may not cover the corner the
-- game's mask leaves square -- one mask a portrait, made once, put on and taken off with the skin (SetSkin.Shown)
function SetSkin.Round(portrait, on)
	if not (portrait and portrait.AddMaskTexture and portrait.RemoveMaskTexture) then
		return
	end
	on = on and true or false
	local r = SetSkin.round[portrait]
	if on and not r then
		local mask = portrait:GetParent():CreateMaskTexture()
		mask:SetTexture(ROUND_PORTRAIT_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(portrait)
		r = { mask = mask, on = false }
		SetSkin.round[portrait] = r
	end
	if r and r.on ~= on then
		r.on = on
		pcall(on and portrait.AddMaskTexture or portrait.RemoveMaskTexture, portrait, r.mask)
	end
end
-- (0.19.0) [portrait] = the rep of the ring round it, for M:RingOf
local ringOf = setmetatable({}, { __mode = "k" })
-- (0.20.0) [level circle] = the kit's orb on it, for M:CoverOf
local orbOf = setmetatable({}, { __mode = "k" })
-- (0.19.8) a ring's piece changed (Portrait Ring, the border library's rings: Kit:LayPortraitRing) -- below
local RingChanged

-- The ring (R1) as a region in the faded picture's layer, its opening on the
-- portrait; the portrait (and a mask with its own anchors) then fitted to
-- the medallion size in the ring (rule 2b: 0.759 x the ring, so the class
-- medallion's disc fills the opening and a render sits under the rim), the
-- plain medallion variant asked of Class Icons. Returns the rep.
local function SkinRing(picture, portrait, mask, key)
	local rep = Replace(picture, { as = key or "UnitFramePortraitRing", rect = portrait, noFade = true })
	if not rep then
		return nil
	end
	ringOf[portrait] = rep
	local icons = MelloUI:GetModule("ClassIcons")
	-- the portrait (and a mask with its own anchors: the player's) fitted to
	-- the medallion size in the ring, 0.759 x the ring (rule 2b), the disc's
	-- edge tucked under the bezel — the user's choice on sight (2026-09-21;
	-- "the disc exactly the opening" was tried and put back). What the fit
	-- left is kept: the ring's width and the portrait's size as read back
	-- (a read-back compared with a read-back is exact)
	local fitRing, fitW, fitH
	local function Fit()
		pcall(Kit.FitPortrait, Kit, portrait, rep)
		if mask then
			pcall(Kit.FitPortrait, Kit, mask, rep)
		end
		fitRing, fitW, fitH = nil, nil, nil
		if portraitSavedOf[portrait] then
			local ok, rw, w, h = pcall(ReadFit, rep, portrait)
			if ok and rw then
				fitRing, fitW, fitH = rw, w, h
			end
		end
	end
	-- Still as the last fit left it: fitted (its mask too), the ring the
	-- same width, the portrait the same size. The size alone depends on the
	-- ring's width (Fit passes no mode: 0.759 x the ring whatever the
	-- texture, a render or the medallion), and the game never re-anchors a
	-- portrait (only its art swaps re-size it, which this sees)
	local function Fitted()
		if not (fitRing and portraitSavedOf[portrait]) or (mask and not portraitSavedOf[mask]) then
			return false
		end
		local ok, rw, w, h = pcall(ReadFit, rep, portrait)
		return ok and rw == fitRing and w == fitW and h == fitH
	end
	-- (0.20.4; the user, 2026-10-11, the game's own portrait -- Class Icons off -- square at its bottom right: "can you
	-- maks that corner or just make that portrait be round") the game's portrait mask leaves that corner square (its
	-- frame art covered it there; the ring does not): a round mask of ours on the portrait too while the ring is on,
	-- the two masks together round, taken off with the ring
	local round, roundOn = nil, false
	local function RoundMask(on)
		if on == roundOn or not (portrait.AddMaskTexture and portrait.RemoveMaskTexture) then
			return
		end
		if on and not round then
			round = portrait:GetParent():CreateMaskTexture()
			round:SetTexture(ROUND_PORTRAIT_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			round:SetAllPoints(portrait)
		end
		if round then
			roundOn = on
			pcall(on and portrait.AddMaskTexture or portrait.RemoveMaskTexture, portrait, round)
		end
	end
	rep.onEnable = function()
		kitRingOn[portrait] = true
		RoundMask(true)
		if icons and icons.RefreshPortraits then
			icons:RefreshPortraits({ portrait })
		end
		Fit()
	end
	rep.onDisable = function()
		kitRingOn[portrait] = nil
		RoundMask(false)
		pcall(Kit.UnfitPortrait, Kit, portrait)
		if mask then
			pcall(Kit.UnfitPortrait, Kit, mask)
		end
		if icons and icons.RefreshPortraits then
			icons:RefreshPortraits({ portrait })
		end
	end
	if active then
		rep.onEnable()
	end
	-- the game re-sizes the portrait with its art swaps and re-sets its
	-- texture on every portrait update: fitted again when that moved it.
	-- The target of target re-sets its portrait on EVERY frame (its
	-- OnUpdate runs UnitFrame_Update, 41 a second in /melloperf 2026-09-24,
	-- and Class Icons' medallion re-sets it once more): nothing is made per
	-- call (one fit function per portrait, queued as it is in combat) and a
	-- portrait still as its last fit left it costs three reads. `fitting`
	-- covers the fit's own SetSize coming back through the hook, and a fit
	-- already queued for the fight's end.
	local fitting = false
	local function RefitNow()
		if active then
			Fit()
		end
		fitting = false
	end
	local function Refit()
		if active and not fitting and not Fitted() then
			fitting = true
			Kit:WhenOutOfCombat(RefitNow)
		end
	end
	hooksecurefunc(portrait, "SetSize", Refit)
	hooksecurefunc(portrait, "SetTexture", Refit)
	refits[portrait] = Refit
	-- (0.19.8) the ring in the Portrait Ring's choice (the gem ring, or a ring style of the border library's)
	if Kit.PortraitRing then
		Kit:PortraitRing(rep, function()
			Refit()
			RingChanged()
		end)
	end
	return rep
end

-- The bars END UNDER THE RING'S RIM (user, 2026-09-21: "start on or end at
-- the border, the border covering a small portion"): the game runs a bar's
-- ring-side end into the ring's opening (the target's power bar 8 px past
-- its health bar, the DF art tucked it under its own ring), which would
-- draw over the portrait. Each bar's ring-side edge is re-anchored to a
-- point TUCK UI px under the rim's OUTER edge (2 px, so the fill stays
-- readable to its very end — user, 2026-09-21: an end hidden under the rim
-- hides the last per cent of health; the game's own start, 18 px under the
-- rim, did), its far edge
-- and height kept, relative to the frame its own anchor names (so it still
-- follows the game's re-anchoring of that frame); the bar's own anchors are
-- saved and put back on disable (part of the replaced element's geometry,
-- law 5). Re-applied after the game's art swaps.
local TUCK = 2
-- (2.1.3; a player, 2026-11-05: "the target's energy bar is now slightly offset to the left", "the player's own energy
-- bar and health bar are too close together", the party's too) the power bar under its health bar keeps BAR_GAP UI px
-- between the two (the game lays them touching: their brackets' gold rails met), and its far end where the health
-- bar's ends (the game's target power bar runs past it on the far side)
local BAR_GAP = 3
local tucked = {}          -- bars with saved anchors (re-anchored at least once)
local tuckable = {}        -- every bar registered (a hidden frame's bars get their first tuck later)

local tuckOf = setmetatable({}, { __mode = "k" })   -- [bar] = { points, w, h }: its place before the tuck
-- a bar's place before ours, kept for the untuck (read before anything here moves it)
local function KeepTuck(bar, w, h)
	if not tuckOf[bar] then
		local points = {}
		for i = 1, bar:GetNumPoints() do
			points[i] = { bar:GetPoint(i) }
		end
		tuckOf[bar] = { points = points, w = w, h = h }
		tucked[#tucked + 1] = bar
	end
end

-- (one function for every bar, called protected: nothing made per call)
-- (`above`: the health bar over a power bar, tucked first -- BAR_GAP)
local function TuckBarNow(bar, tex, mirrored, above)
	do
		local rl, rb, rw, rh = tex:GetRect()
		local piece = pieceOf[tex]
		if not (rl and piece and piece.box) then
			return
		end
		local l, b, w, h = bar:GetRect()
		if not l then
			return
		end
		local spaced = false
		local al, ab, aw = nil, nil, nil
		if above then
			al, ab, aw = above:GetRect()
		end
		if al and ab and aw then
			KeepTuck(bar, w, h)
			-- the far end at the health bar's, the top BAR_GAP under its bottom (the game's own place when that is lower)
			if mirrored then
				w = w + (l - al)
				l = al
			else
				w = al + aw - l
			end
			b = math.min(b, ab - BAR_GAP - h)
			spaced = true
		end
		-- the ring is ROUND: its outer edge at the bar's height, taken at the
		-- bar's edge farthest from the ring's centre so the whole end is under
		-- the rim (the bars follow the curve, as the painting has them)
		local cx, cy = rl + rw / 2, rb + rh / 2
		-- the ring's BODY radius (KitLayout `radius`: measured off the compass
		-- gems, which stick out past the body), else the box
		local radius = rw * (piece.radius or (piece.box[3] - piece.box[1]) / 2) / piece.w
		local dy = math.max(math.abs(b - cy), math.abs(b + h - cy))
		-- (past the ring's curve: no end to tuck -- a power bar is still spaced)
		local tuckX
		if dy < radius then
			local reach = math.sqrt(radius * radius - dy * dy)
			tuckX = mirrored and (cx - reach + TUCK) or (cx + reach - TUCK)
		elseif not spaced then
			return
		end
		KeepTuck(bar, w, h)
		local _, rel = bar:GetPoint(1)
		rel = rel or bar:GetParent()
		local pl, pb, _, ph = rel:GetRect()
		if not pl then
			return
		end
		local top = pb + ph
		local left, right = l, l + w
		if tuckX and mirrored then
			right = math.min(right, tuckX)
		elseif tuckX then
			left = math.max(left, tuckX)
		end
		if right - left < 4 then
			return
		end
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", rel, "TOPLEFT", left - pl, -(top - (b + h)))
		bar:SetPoint("BOTTOMRIGHT", rel, "TOPLEFT", right - pl, -(top - b))
	end
end

local function TuckBar(bar, ring, mirrored, above)
	local tex = ring and ring.tex
	if not (bar and tex) then
		return
	end
	local ok = pcall(TuckBarNow, bar, tex, mirrored, above)
	return ok
end

local retuckOf = setmetatable({}, { __mode = "k" })   -- [bar] = its tuck laid again
-- (`bars`: the health bar first, its power bar after it: spaced under it, BAR_GAP)
local function TuckBars(ring, bars, mirrored)
	if not ring then
		return
	end
	for i, bar in ipairs(bars) do
		if bar then
			local above = i == 2 and bars[1] or nil
			retuckOf[bar] = function()
				if active then
					TuckBar(bar, ring, mirrored, above)
				end
			end
			tuckable[#tuckable + 1] = bar
			TuckBar(bar, ring, mirrored, above)
		end
	end
end

local function UntuckBars()
	local kept = {}
	for _, bar in ipairs(tucked) do
		local saved = tuckOf[bar]
		if saved then
			local ok = pcall(function()
				bar:ClearAllPoints()
				for _, pt in ipairs(saved.points) do
					bar:SetPoint(unpack(pt, 1, 5))
				end
				bar:SetSize(saved.w, saved.h)
			end)
			if ok then
				tuckOf[bar] = nil
			else
				-- refused (the bars are protected; in combat): the game's
				-- anchors stay saved for the next untuck
				kept[#kept + 1] = bar
			end
		end
	end
	tucked = kept
end

-- (0.19.8) the frames' backdrops laid again whenever their bars are (their
-- shape moved with them) -- below
local LayoutFrameBackdrops

local function RetuckAll()
	for _, bar in ipairs(tuckable) do
		if retuckOf[bar] then
			retuckOf[bar]()
		end
	end
	LayoutFrameBackdrops()
end

-- The ring drawn OVER the bars' ring-side ends (user, 2026-09-21: the bars
-- start under the border and the border covers a little of them). The ring
-- is a region under the bar frames, so its own pixels are drawn once more
-- on a holder one level above the bars, cropped to the strip where the bars
-- meet it (the bars' vertical span, from their ring-side edge to the ring's
-- far edge) — a stacking cover like the rail junction covers, not a new
-- element. Follows the ring's tint. Re-laid with the bars.
local function RingCover(ring, bars, mirrored, container)
	if not (ring and ring.tex and container and #bars > 0) then
		return nil
	end
	local tex = ring.tex
	local holder = CreateFrame("Frame", nil, container)
	holder:EnableMouse(false)
	local cover = holder:CreateTexture(nil, "ARTWORK")
	pieceOf[cover] = true
	Kit:Apply(cover, pieceNameOf[tex])
	cover:SetAllPoints(holder)
	-- the crop, as fractions of the ring (Lay's), and the ring's piece on the
	-- cover: again when the ring wears another piece (an Elite / Rare mark's
	-- metal twin, the same shape): texture calls only, so in a fight too
	local fx0, fx1, fy0, fy1
	-- (1.2.4, lk-11) the ring's own tint, before Dark Mode's shade (the kit's base, Kit.tintBaseOf): the cover is a kit
	-- piece the kit shades itself -- the shaded colour copied was shaded twice (a quarter at Brightness 0.5); a secret
	-- one (neither kept nor shaded) as it is
	local function Tint()
		local r, g, b = tex:GetVertexColor()
		if Secret(r) or Secret(g) or Secret(b) then
			return r, g, b
		end
		local base = Kit.tintBaseOf[tex]
		if base then
			return base[1], base[2], base[3]
		end
		if Kit.__ and Kit.__.SHADED and Kit.__.SHADED[tex] then
			return 1, 1, 1
		end
		return r or 1, g or 1, b or 1
	end
	local function Crop()
		if pieceNameOf[cover] ~= pieceNameOf[tex] then
			Kit:Apply(cover, pieceNameOf[tex])
		end
		local piece = pieceOf[tex]
		if not (piece and fx0) then
			return
		end
		local u1, u2, v1, v2 = piece.uv[1], piece.uv[2], piece.uv[3], piece.uv[4]
		cover:SetTexCoord(u1 + (u2 - u1) * fx0, u1 + (u2 - u1) * fx1, v1 + (v2 - v1) * fy0, v1 + (v2 - v1) * fy1)
	end
	-- (laid protected: one function per cover, nothing made per call)
	local function Lay()
		local level = 0
		for _, bar in ipairs(bars) do
			level = math.max(level, bar:GetFrameLevel())
		end
		holder:SetFrameLevel(level + 1)
		local rl, rb, rw, rh = tex:GetRect()
		local top, bottom, edge
		for _, bar in ipairs(bars) do
			local l, b, w, h = bar:GetRect()
			top = math.max(top or -math.huge, b + h)
			bottom = math.min(bottom or math.huge, b)
			local e = mirrored and (l + w) or l
			if edge == nil then
				edge = e
			else
				edge = mirrored and math.max(edge, e) or math.min(edge, e)
			end
		end
		local cl, cr
		if mirrored then
			cl, cr = rl, math.min(edge, rl + rw)
		else
			cl, cr = math.max(edge, rl), rl + rw
		end
		local ct, cb = math.min(top, rb + rh), math.max(bottom, rb)
		if cr <= cl or ct <= cb then
			holder:Hide()
			return
		end
		holder:ClearAllPoints()
		holder:SetPoint("TOPLEFT", tex, "TOPLEFT", cl - rl, -(rb + rh - ct))
		holder:SetPoint("BOTTOMRIGHT", tex, "BOTTOMRIGHT", -(rl + rw - cr), cb - rb)
		fx0, fx1 = (cl - rl) / rw, (cr - rl) / rw
		fy0, fy1 = (rb + rh - ct) / rh, (rb + rh - cb) / rh
		Crop()
		cover:SetVertexColor(Tint())
		holder:Show()
	end
	local function Refit()
		if not (active and tex:IsShown()) then
			holder:Hide()
			return
		end
		local ok = pcall(Lay)
		if not ok then
			holder:Hide()
		end
	end
	for _, bar in ipairs(bars) do
		Perf.HookScript(bar, "OnSizeChanged", function()
			Kit:WhenOutOfCombat(Refit)
		end)
	end
	local function Paint()
		cover:SetVertexColor(Tint())
	end
	hooksecurefunc(tex, "SetVertexColor", function()
		if holder:IsShown() then
			pcall(Paint)
		end
	end)
	ring.cover = { holder = holder, Refit = Refit, Repiece = Crop }
	skin.covers[#skin.covers + 1] = ring.cover
	Refit()
	return ring.cover
end

local savedNameOf = setmetatable({}, { __mode = "k" })   -- [name] = { points, width, justify }: its place before the skin
-- The name centred on its band's rect (as a window's title on its plate;
-- the plate itself retired 2026-10-03, the soft shade behind the name
-- instead: NameShade): the game's anchors saved and put back on disable.
local function CenterName(fs, rect, bar)
	if not (fs and rect) then
		return
	end
	if not savedNameOf[fs] then
		local points = {}
		for i = 1, fs:GetNumPoints() do
			points[i] = { fs:GetPoint(i) }
		end
		savedNameOf[fs] = { points = points, width = fs:GetWidth(), justify = fs:GetJustifyH() }
	end
	local function Place()
		if not active then
			return
		end
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", rect, "CENTER", 0, NameLift(bar))   -- (`bar`: the health bar under it)
		local ok, w = pcall(rect.GetWidth, rect)
		if ok and not Secret(w) and w and w > 0 then
			fs:SetWidth(w)
		end
		fs:SetJustifyH("CENTER")
	end
	Place()
	skin.names[#skin.names + 1] = { fs = fs, place = Place }
end

local function RestoreNames()
	for _, entry in ipairs(skin.names) do
		local fs, saved = entry.fs, savedNameOf[entry.fs]
		if saved then
			fs:ClearAllPoints()
			for _, pt in ipairs(saved.points) do
				fs:SetPoint(unpack(pt))
			end
			if saved.width and saved.width > 0 then
				fs:SetWidth(saved.width)
			end
			fs:SetJustifyH(saved.justify or "LEFT")
			savedNameOf[fs] = nil
		end
	end
end

--------------------------------------------------------------------------------
-- The name shade (user, 2026-10-03: "most of the longer names dont fit into
-- the texture, why dont we just remove that texture and instead use the same
-- shadow effect under the names that we have behind the names on the
-- Nameplates. (For all Unitframes)"): the name plate (N3) is gone; behind
-- each unit frame's name -- the player's, the target's and the focus's,
-- their targets', the pet's, each party member's -- lies the shared soft band
-- (MelloUI.Shade) the nameplates have, as long as the name's text: hung on
-- the name's measure (Shade:Measure, an unseen copy of the name that the
-- engine sizes to its text; the text handed on from the name's own SetText
-- as it comes, a secret one too: nothing is read or compared). Where the
-- measure refuses a name, the band lies on the name's whole line. It draws
-- on the frame under the unit's art (the player's, target's and focus's
-- container; the others' own frame) at the bottom of its stack: under the
-- ring, the bars and the name. It is a readability band, as the notice's and
-- the nameplates' (0.19.4, the options audit): at the soft text look's
-- strength (MelloUI.Shade.TEXT), never the UI Shade's; it shows while the
-- skin is on and the game shows the name. Made once per name, with its
-- frame's dressing: no script, no work per frame.
--------------------------------------------------------------------------------

-- the nameplates' band: its full middle 4 past the text's ends, its soft ends
-- 20 long, 5 above and below the text; on the name's line (the measure
-- refused the name): its middle 10 inside the line's ends
local NAME_BAND = { colour = "innerPanel", feather = 20, layer = "BACKGROUND", sublevel = -8 }
local NAME_PAD = { x = 4, y = 5, lineX = -10 }

-- Text Shade (Look > General > Text: the one switch of the shade behind MelloUI's text -- the user, 2026-10-16;
-- Notice.lua's reader, on unless switched off)
local function TextShadeOn()
	local look = MelloUI.CentreLook
	return not look or look.Setting("textShade") and true or false
end

-- shown while the skin is on, the game shows the name and Text Shade is on
local function SyncNameShade(entry)
	local want = (active and entry.shown and TextShadeOn()) and true or false
	if entry.band:IsShown() ~= want then
		entry.band:SetShown(want)
	end
end

-- on the measure (it took the name's text) or on the name's line; anchored
-- again on a change only
local function HangNameShade(entry, measured)
	measured = measured and true or false
	if entry.measured ~= measured then
		entry.measured = measured
		if measured then
			entry.band:Anchor(entry.measure, NAME_PAD.x, NAME_PAD.y)
		else
			entry.band:Anchor(entry.fs, NAME_PAD.lineX, NAME_PAD.y)
		end
	end
end

-- the name's band on `host` (once per name; after CenterName, so a centred
-- name's measure hangs on its centre, a left-justified one's on its left)
local function NameShade(fs, host)
	local Soft = MelloUI.Shade   -- (the shared bands; Shade here is the UI shade's)
	if type(fs) ~= "table" or type(fs.SetText) ~= "function" or type(host) ~= "table" or not (skin and Soft)
		or skin.nameShades[fs] then
		return
	end
	-- (a readability band: the soft text look's strength, the notice's and the
	-- nameplates' name bands' too; 0.19.4)
	NAME_BAND.alpha = Soft.TEXT.alpha
	local band = Soft:Band(host, NAME_BAND)
	if not band then
		return
	end
	local okJ, justify = pcall(fs.GetJustifyH, fs)
	local point = (okJ and (justify == "LEFT" or justify == "RIGHT")) and justify or "CENTER"
	local entry = { fs = fs, band = band, measure = Soft:Measure(host, fs, point) }
	skin.nameShades[fs] = entry
	local okT, text = pcall(fs.GetText, fs)
	HangNameShade(entry, entry.measure and okT and Soft:MeasureText(entry.measure, text))
	local okS, shown = pcall(fs.IsShown, fs)
	entry.shown = not okS or Secret(shown) or (shown and true or false)
	hooksecurefunc(fs, "SetText", function(_, t)
		HangNameShade(entry, entry.measure and Soft:MeasureText(entry.measure, t))
	end)
	hooksecurefunc(fs, "SetFormattedText", function(_, ...)
		HangNameShade(entry, entry.measure and Soft:MeasureFormatted(entry.measure, ...))
	end)
	local function Shown(on)
		entry.shown = on
		SyncNameShade(entry)
	end
	hooksecurefunc(fs, "Show", function()
		Shown(true)
	end)
	hooksecurefunc(fs, "Hide", function()
		Shown(false)
	end)
	hooksecurefunc(fs, "SetShown", function(_, on)
		-- (asked for secret first: a secret answer counts as shown)
		Shown(Secret(on) or (on and true or false))
	end)
	SyncNameShade(entry)
end

-- every name's band: shown or hidden with the skin (its strength its own:
-- the UI Shade's bus is not its; 0.19.4)
local function SyncNameShades()
	if not skin then
		return
	end
	for _, entry in pairs(skin.nameShades) do
		SyncNameShade(entry)
	end
end

-- The level / PvP circle (L1): the orb under the frame's own text, following
-- the game's show / hide. `number`: the level text -- the level circle's orb
-- gets the nameplates' dark ground under it (user, 2026-10-03: "make it the
-- same as on the nameplates, circle with a black background";
-- Kit:OrbDisc, which also lifts the number over it: the two share OVERLAY).
-- Returns the rep.
local function SkinCircle(circle, number)
	if not circle then
		return nil
	end
	local rep = Replace(circle, { as = "UI-HUD-UnitFrame-SmallCircle" })
	orbOf[circle] = rep   -- (M:CoverOf)
	Follow(rep, circle)
	-- (2.1.58: under a frame set, its own level badge over the circle in the orb's place)
	if rep and Sets and Sets.Data() then
		Sets.Level(rep, circle, active)
	end
	if rep and number and Kit.OrbDisc then
		local okP, host = pcall(circle.GetParent, circle)
		Kit:OrbDisc(rep, okP and host or nil, number)
	end
	return rep
end

-- (0.20.2, the user: "can we remove the circle border and background from the PVP icon, and just place the icon on
-- the top side of the Level Border?") The PvP badge (this client's Camelot: PvpBackgroundCircle and its faction icon
-- PvpBackgroundIcon, shown and given its atlas by UnitFrameUtil.UpdateUnitPvPIndicator, which never anchors it): the
-- circle faded (no orb, no disc), the icon on the level orb's top edge -- raised PVP_LIFT so the level number stays
-- clear -- drawn over the orb and under the number (OVERLAY 6: the orb one over the circle's 4, the number at 7). Its
-- own anchors and layer back when the kit goes (PlacePvPIcons); kept beside the game's region, never on it.
local PVP_LIFT = 5   -- (the icon's units: its template's scale 0.8)
local pvpSaved = setmetatable({}, { __mode = "k" })   -- [icon] = { points, layer, sub } while it rides the orb

local function PvPOnLevel(circle, icon, level)
	if circle then
		FadeArt({ { circle, "UnitFrame-PvpBackgroundCircle" } })
	end
	if type(icon) == "table" and type(icon.SetPoint) == "function" and type(level) == "table" then
		skin.pvpIcons[#skin.pvpIcons + 1] = { icon = icon, level = level }
	end
end

local function PlacePvPIcons(on)
	for _, e in ipairs(skin and skin.pvpIcons or {}) do
		local icon = e.icon
		local saved = pvpSaved[icon]
		if on then
			if not saved then
				-- (2.1.106: MelloUI.Safe.Points -- the count tested too, never a loop's limit while secret)
				local points = MelloUI.Safe.Points(icon)
				if points then
					saved = { points = points }
					saved.layer, saved.sub = icon:GetDrawLayer()
					pvpSaved[icon] = saved
				end
			end
			if saved then
				icon:ClearAllPoints()
				icon:SetPoint("CENTER", e.level, "TOP", 0, PVP_LIFT)
				icon:SetDrawLayer("OVERLAY", 6)
			end
		elseif saved then
			icon:ClearAllPoints()
			for _, pt in ipairs(saved.points) do
				icon:SetPoint(unpack(pt))
			end
			icon:SetDrawLayer(saved.layer, saved.sub)
			pvpSaved[icon] = nil
		end
	end
end

-- (0.20.2, the user: "Skull not showing in Enemy Portrait, the area where the level shows is blank instead of a
-- skull showing") A target too high to tell (and a corpse) shows the game's skull where its level number was
-- (TargetFrameContentContextual.HighLevelTexture, CheckLevel's Show / Hide; Camelot: CENTER on the level circle). It is
-- a region of the contextual frame, under the main frame's level orb and its dark disc, which hid it. Its cover: the
-- same atlas at its own size over the disc, a region of the orb's frame at the level number's layer (OVERLAY 7),
-- shown and hidden with the game's (post-hooks on its Show / Hide / SetShown) while the kit is on; the game's left
-- as it is under the disc. Made once per frame, with the frame's dressing.
local SKULL_ATLAS = "UI-HUD-UnitFrame-Target-HighLevelTarget_Icon"

local function SkullOnOrb(skull, circle)
	if type(skull) ~= "table" or type(skull.IsShown) ~= "function" or type(circle) ~= "table" then
		return
	end
	local okP, host = pcall(circle.GetParent, circle)
	if not (okP and type(host) == "table" and host.CreateTexture) then
		return
	end
	local own = host:CreateTexture(nil, "OVERLAY", nil, 7)
	own:SetAtlas(SKULL_ATLAS, true)
	own:SetPoint("CENTER", circle, "CENTER", 0, 0)
	own:Hide()
	local function Sync()
		local ok, shown = pcall(skull.IsShown, skull)
		own:SetShown(active and ok and not Secret(shown) and shown == true)
	end
	for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
		if type(skull[method]) == "function" then
			hooksecurefunc(skull, method, Sync)
		end
	end
	skin.skulls[#skin.skulls + 1] = Sync
end

local function SyncSkulls()
	for _, sync in ipairs(skin and skin.skulls or {}) do
		sync()
	end
end

-- The player's name band rect: the target's reaction strip mirrored (same
-- size, anchored from the left edge as the target's is from the right).
local function PlayerBandRect(container)
	local tf = ScreenTarget()
	local band = tf and tf.TargetFrameContent and tf.TargetFrameContent.TargetFrameContentMain
		and tf.TargetFrameContent.TargetFrameContentMain.ReputationColor
	if not band then
		return nil
	end
	local ok, w, h = pcall(band.GetSize, band)
	if not ok or Secret(w) or Secret(h) or not (w and w > 0 and h and h > 0) then
		return nil
	end
	local okP, _, _, _, x, y = pcall(band.GetPoint, band, 1)
	if not okP or Secret(x) or Secret(y) then
		x, y = -75, -25
	end
	local f = CreateFrame("Frame", nil, container)
	f:EnableMouse(false)
	f:SetSize(w, h)
	f:SetPoint("TOPLEFT", container, "TOPLEFT", -x, y)
	return f
end

--------------------------------------------------------------------------------
-- The Elite / Rare / Rare Elite / Boss marks (0.15.0; user, 2026-09-28: the
-- approved sketch's style B): the target's and the focus's portrait ring in
-- the unit's metal with a crest on its top gem (a crown, a silver star, a
-- gold star, a skull), their level orb in the metal, and
-- their target of target's ring. One system with the nameplates' (Modules/
-- KitMarks.lua): the ring's and the orb's piece swapped for its baked twin of
-- the same shape, so nothing is laid out again and the shade follows; the
-- ring's cover over the bars' ends takes the twin too. Texture calls only: a
-- target changed in a fight is marked at once. Told by the events that change
-- what a frame shows -- a new target or focus, their target's target, a
-- changed classification, an encounter's boss units changed (a boss unit is
-- a boss) -- registered only while the kit and the option are on. The
-- player, pet and party frames show players: never marked.
--------------------------------------------------------------------------------
local TOT_UNIT = { target = "targettarget", focus = "focustarget" }
local marksFrame = nil   -- the events' frame (made the first time the marks are on)

-- the unit a target-style frame shows (the game's own field, else its name's)
local function MarkUnitOf(frame)
	local unit = frame.unit
	if type(unit) == "string" and not Secret(unit) and TOT_UNIT[unit] then
		return unit
	end
	return (frame == FocusFrame or frame == ScreenFocus()) and "focus" or "target"
end

-- (Kit.WearMark: the marks' system, Modules/KitMarks.lua, is loaded -- a
-- world without it, as a test's, shows no marks)
local function MarksOn()
	return active and Kit.WearMark ~= nil and M.db ~= nil and M.db.marks ~= false
end

-- one marked frame: its ring (and the ring's cover) and level orb in the
-- metal of what its unit is now; plain with the marks off or no unit
local function MarkUnit(entry)
	if not (entry and Kit.WearMark) then
		return
	end
	local kind = MarksOn() and Kit:MarkOf(entry.unit) or nil
	entry.kind = kind
	local ring = entry.ring
	if ring and ring.tex then
		Kit:WearMark(ring.tex, ring.ringPiece or ring.rule.piece, kind)
		if ring.cover then
			ring.cover.Repiece()
		end
	end
	local orb = entry.orb
	if orb and orb.tex then
		Kit:WearMark(orb.tex, orb.rule.piece, kind)
	end
	-- (2.1.58) a set's painting: its rank ring (elite, rare elite, rare, boss) over the ring
	if entry.set and Sets then
		Sets.Crest(entry.set, kind and Kit.MarkCrest and Kit:MarkCrest(kind) or nil, kind)
	end
end

-- every marked frame as its unit is now
local function MarkAll()
	local marks = skin and skin.marks
	if marks then
		for _, entry in pairs(marks) do
			MarkUnit(entry)
		end
	end
end

local function OnMarksEvent(_, event, unit)
	local marks = skin and skin.marks
	if not marks then
		return
	end
	if event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
		-- the boss units changed (a pull, a boss gone, the encounter over):
		-- a frame's unit may have become a boss or stopped being one. The
		-- burst at a pull marks once, a frame later
		Kit:NextFrame(MarkAll, MarkAll)
	elseif event == "PLAYER_TARGET_CHANGED" then
		MarkUnit(marks.target)
		MarkUnit(marks.targettarget)
	elseif event == "PLAYER_FOCUS_CHANGED" then
		MarkUnit(marks.focus)
		MarkUnit(marks.focustarget)
	elseif type(unit) == "string" and not Secret(unit) then
		if event == "UNIT_TARGET" then
			local tot = TOT_UNIT[unit]
			MarkUnit(tot and marks[tot])
		else
			MarkUnit(marks[unit])   -- UNIT_CLASSIFICATION_CHANGED
		end
	end
end

-- the events wanted while the kit and the option are on, none else; every
-- marked frame as its unit is now
local function MarksSync()
	if not skin then
		return
	end
	local on = MarksOn()
	if on and not marksFrame then
		marksFrame = CreateFrame("Frame")
		Perf.SetScript(marksFrame, "OnEvent", OnMarksEvent)
	end
	if marksFrame then
		if on then
			marksFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
			marksFrame:RegisterEvent("PLAYER_FOCUS_CHANGED")
			marksFrame:RegisterUnitEvent("UNIT_TARGET", "target", "focus")
			marksFrame:RegisterUnitEvent("UNIT_CLASSIFICATION_CHANGED", "target", "focus")
			marksFrame:RegisterEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
		else
			marksFrame:UnregisterAllEvents()
		end
	end
	MarkAll()
end

--------------------------------------------------------------------------------
-- The target's combo points outside the ring (a player's screenshot via the
-- user, 2026-10-04: "the combopoints are on top of the Portrait Border and
-- hide the artwork, can you move them a bit more to the right side so that
-- they appear outside of the borders"). The game's ComboFrame (Camelot's, at
-- the target frame's top right) lays its ComboPoint frames on an arc that
-- hugs the game's own portrait ring; the kit's ring (R1) is wider, so the arc
-- lay on its bezel. While the kit dresses the frame each point stands on its
-- own angle of the game's arc, out from the ring's centre past its rim: hung
-- on the ring itself, so wherever the game puts the ComboFrame (it anchors it
-- again on every update, ComboFrame_ApplyOverrides) the points stay round the
-- ring, and nothing here runs per update (the game never anchors a point).
-- Laid when the kit comes on and when the target frame shows (the ring's size
-- known then), again only when the ring's width changed; the game's own
-- anchors back when the kit goes off.
--------------------------------------------------------------------------------

local Combo = {
	GAP = 2,          -- UI px between the ring's rim and a point
	saved = nil,      -- [i] = the point's own anchor, as the game laid it
	angles = nil,     -- [i] = its angle on the game's arc
	width = nil,      -- the ring's width the points were laid for
}

-- the game's arc: the circle through three of its points (their centres in
-- the ComboFrame's top-right corner's terms, y up), and each point's angle on it
function Combo.Read(points)
	local saved, centres = {}, {}
	for i, p in ipairs(points) do
		local ok, pt, rel, rp, x, y = pcall(p.GetPoint, p, 1)
		local okS, w, h = pcall(p.GetSize, p)
		if not (ok and okS and pt == "TOPRIGHT" and rp == "TOPRIGHT" and not Secret(x) and not Secret(y)
			and not Secret(w) and not Secret(h) and type(x) == "number" and type(y) == "number"
			and type(w) == "number" and type(h) == "number") then
			return false
		end
		saved[i] = { pt, rel, rp, x, y }
		centres[i] = { x - w / 2, y - h / 2 }
	end
	local a, b, c = centres[2], centres[4], centres[6]
	if not (a and b and c) then
		return false
	end
	local d = 2 * (a[1] * (b[2] - c[2]) + b[1] * (c[2] - a[2]) + c[1] * (a[2] - b[2]))
	if math.abs(d) < 1e-6 then
		return false
	end
	local a2, b2, c2 = a[1] ^ 2 + a[2] ^ 2, b[1] ^ 2 + b[2] ^ 2, c[1] ^ 2 + c[2] ^ 2
	local ux = (a2 * (b[2] - c[2]) + b2 * (c[2] - a[2]) + c2 * (a[2] - b[2])) / d
	local uy = (a2 * (c[1] - b[1]) + b2 * (a[1] - c[1]) + c2 * (b[1] - a[1])) / d
	local angles = {}
	for i, ce in ipairs(centres) do
		angles[i] = math.atan2(ce[2] - uy, ce[1] - ux)
	end
	Combo.saved, Combo.angles = saved, angles
	return true
end

function Combo.Lay()
	local cf = _G.ComboFrame
	local points = cf and cf.ComboPoints
	local tf = ScreenTarget()
	local entry = skin and tf and skin.targets[tf]
	local ring = type(entry) == "table" and entry.ring
	if not (active and type(points) == "table" and ring and ring.tex) then
		return
	end
	local okW, w = pcall(ring.tex.GetWidth, ring.tex)
	if not okW or Secret(w) or type(w) ~= "number" or w <= 0 or w == Combo.width then
		return
	end
	if not (Combo.angles or Combo.Read(points)) then
		return   -- (the game's anchors unreadable: its own arc stays)
	end
	Combo.width = w
	for i, p in ipairs(points) do
		local okS, pw = pcall(p.GetWidth, p)
		local half = (okS and not Secret(pw) and type(pw) == "number") and pw / 2 or 6
		local r = w / 2 + half + Combo.GAP
		local t = Combo.angles[i]
		if t then
			p:ClearAllPoints()
			p:SetPoint("CENTER", ring.tex, "CENTER", r * math.cos(t), r * math.sin(t))
		end
	end
end

function Combo.Restore()
	local cf = _G.ComboFrame
	local points = cf and cf.ComboPoints
	if not (Combo.width and type(points) == "table" and Combo.saved) then
		return
	end
	Combo.width = nil
	for i, p in ipairs(points) do
		local a = Combo.saved[i]
		if a then
			p:ClearAllPoints()
			p:SetPoint(a[1], a[2], a[3], a[4], a[5])
		end
	end
end

--------------------------------------------------------------------------------
-- The frames
--------------------------------------------------------------------------------

-- (2.1.0) a target-style frame in the set's painting (the target's shape: the player's painting mirrored), its level
-- orb marked, the crest over its ring, the combo points round the ring's edge; its target of target in the small one
function SetSkin.TargetLike(frame, container, main, contextual, picture)
	local hc, mana = main.HealthBarsContainer, main.ManaBar
	-- (2.1.109: a frame of ours the player's twin -- the player's painting mirrored, Kit.Sets; its portrait and its
	-- health bar's box where the player's stand, Unit Frames' Frames.Twin. The game's own frame keeps the target's
	-- painting, fitted to the game's layout)
	-- (2.1.112: only while Unit Frames wants the twin at all -- M:TwinWanted, its Frames.TWIN_WANTED: off since the target's
	-- portrait was gone with it in the game; then the target's own painting on the game's layout, as up to 2.1.108)
	local own = SetSkin.Own(frame)
	local e = SetSkin.Lay({ frame = frame, region = picture, shape = "target", own = own,
		twin = (own and UF and UF.LayTwins and UF.TwinWanted and UF:TwinWanted()) and "player" or nil,
		bars = { { hc and hc.HealthBar, hc and hc.HealthBarMask, "health" }, { mana, mana and mana.ManaBarMask, "power" } },
		texts = { main.Name, main.LevelText } })
	if active and e and e.twin then
		UF:LayTwins()   -- (a frame dressed while the skin is on: the focus's, made later)
	end
	CenterName(main.Name, e and e.plaque)
	local level = SkinCircle(main.LevelBackgroundCircle, main.LevelText)
	PvPOnLevel(contextual and contextual.PvpBackgroundCircle, contextual and contextual.PvpBackgroundIcon,
		main.LevelBackgroundCircle)
	SkullOnOrb(contextual and contextual.HighLevelTexture, main.LevelBackgroundCircle)
	-- (Combo.Lay hangs the points round entry.ring.tex: the painting's ring edge, a frame of Kit.Sets')
	skin.targets[frame] = { ring = e and { tex = e.ring } or nil, set = e }
	local unit = MarkUnitOf(frame)
	skin.marks[unit] = { unit = unit, orb = level, set = e }
	-- the game re-atlases its picture on every target change (CheckClassification: the minus mob's), and lays the
	-- combo points again as it shows (made once each: nothing per target change)
	if frame.CheckClassification then
		hooksecurefunc(frame, "CheckClassification", function()
			SetSkin.Relay(e)
		end)
	end
	if frame == ScreenTarget() then
		Perf.HookScript(frame, "OnShow", function()
			if active then
				Kit:WhenOutOfCombat(Combo.Lay)
			end
		end)
	end
	local tot = frame.totFrame
	if tot and tot.FrameTexture and not skin.targets[tot] then
		skin.targets[tot] = true
		FadeArt({ { tot.FrameTexture, "UI-HUD-UnitFrame-TargetofTarget-PortraitOn" } })
		local health, totMana = tot.HealthBar, tot.ManaBar
		local te = SetSkin.Lay({ frame = tot, region = tot.FrameTexture, shape = "small", own = SetSkin.Own(tot),
			bars = { { health, health and health.HealthBarMask, "health" }, { totMana, totMana and totMana.ManaBarMask, "power" } },
			texts = { tot.Name } })
		CenterName(tot.Name, te and te.plaque)
		local totUnit = TOT_UNIT[unit]
		if totUnit then
			skin.marks[totUnit] = { unit = totUnit, set = te }
		end
	end
end

local function SkinPlayer()
	-- (fr-17: the player frame on the screen -- MelloUI's own while it stands in, else the game's; `skin.player` the
	-- frame dressed, so the other one, come later, is dressed too)
	local pf = ScreenPlayer()
	if not pf or skin.player == pf then
		return
	end
	local container = pf.PlayerFrameContainer
	local main = pf.PlayerFrameContent and pf.PlayerFrameContent.PlayerFrameContentMain
	local contextual = pf.PlayerFrameContent and pf.PlayerFrameContent.PlayerFrameContentContextual
	if not (container and main and container.FrameTexture) then
		return
	end
	skin.player = pf
	local picture = container.FrameTexture
	FadeArt({
		{ picture, "UI-HUD-UnitFrame-Player-PortraitOn" },
		{ container.VehicleFrameTexture, "UI-HUD-UnitFrame-Player-PortraitOn-Vehicle" },
		{ container.AlternatePowerFrameTexture, "UI-HUD-UnitFrame-Player-PortraitOn-ClassResource" },
		{ container.FrameFlash, "UI-HUD-UnitFrame-Player-PortraitOn-InCombat" },
		{ main.StatusTexture, "UI-HUD-UnitFrame-Player-PortraitOn-Status" },
		{ contextual and contextual.PlayerPortraitCornerIcon, "UI-HUD-UnitFrame-Player-PortraitOn-CornerEmbellishment" },
	})
	local playerName = ScreenPlayerName()
	if SetSkin.On() then
		-- (the frame set's painting: the name on its plaque, the level orb on the ring's edge)
		local hc, area = main.HealthBarsContainer, main.ManaBarArea
		local mana = area and area.ManaBar
		local e = SetSkin.Lay({ frame = pf, region = picture, shape = "player", own = SetSkin.Own(pf),
			bars = { { hc and hc.HealthBar, hc and hc.HealthBarMask, "health" }, { mana, mana and mana.ManaBarMask, "power" } },
			texts = { playerName, ScreenPlayerLevel() } })
		CenterName(playerName, e and e.plaque)
		SkinCircle(main.LevelBackgroundCircle, ScreenPlayerLevel())
		PvPOnLevel(main.PvpBackgroundCircle, main.PvpBackgroundIcon, main.LevelBackgroundCircle)
		SetSkin.Round(container.PlayerPortrait, active)
		return
	end
	-- (its shade: the outline's parts, under the whole frame)
	local u = Unit(pf, container)
	-- the name centred on the band's rect, its shade behind it
	local band = PlayerBandRect(container)
	CenterName(playerName, band, main.HealthBarsContainer and main.HealthBarsContainer.HealthBar)
	NameShade(playerName, container)
	skin.playerRing = SkinRing(picture, container.PlayerPortrait, container.PlayerPortraitMask)
	Shade(u, skin.playerRing, true)
	local health = main.HealthBarsContainer and main.HealthBarsContainer.HealthBar
	Shade(u, SkinBar(health, health, picture, false, true))
	local mana = main.ManaBarArea and main.ManaBarArea.ManaBar
	Shade(u, SkinBar(mana, mana, picture, false))
	skin.backdrops[pf] = { root = pf, ring = skin.playerRing, parts = { band, health, mana } }
	TuckBars(skin.playerRing, { health, mana }, false)
	RingCover(skin.playerRing, { health, mana }, false, container)
	Shade(u, SkinCircle(main.LevelBackgroundCircle, ScreenPlayerLevel()), true)
	PvPOnLevel(main.PvpBackgroundCircle, main.PvpBackgroundIcon, main.LevelBackgroundCircle)
	Watch(u)
end

-- A target-style frame (TargetFrame, FocusFrame): mirrored, the reaction
-- strip is the name band, its ring and level orb marked (above).
local function SkinTargetLike(frame)
	if not frame or (skin.targets[frame]) then
		return
	end
	local container = frame.TargetFrameContainer
	local main = frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain
	local contextual = frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentContextual
	if not (container and main and container.FrameTexture) then
		return
	end
	local picture = container.FrameTexture
	FadeArt({
		{ picture, "UI-HUD-UnitFrame-Target-PortraitOn" },
		{ container.Flash, "UI-HUD-UnitFrame-Target-PortraitOn-InCombat" },
		{ container.BossPortraitFrameTexture, "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold" },
	})
	if SetSkin.On() then
		SetSkin.TargetLike(frame, container, main, contextual, picture)
		return
	end
	-- (its shade: the outline's parts, under the whole frame; the brackets'
	-- soft ends on the right, the ring's side)
	local u = Unit(frame, container)
	if main.ReputationColor then
		Replace(main.ReputationColor, { as = "UI-HUD-UnitFrame-Target-PortraitOn-Type" })
		CenterName(main.Name, main.ReputationColor, main.HealthBarsContainer and main.HealthBarsContainer.HealthBar)
		NameShade(main.Name, container)
	end
	local ring = SkinRing(picture, container.Portrait)   -- its mask follows the portrait's anchors
	Shade(u, ring, true)
	skin.backdrops[frame] = { root = frame, ring = ring, parts = { main.ReputationColor, main.HealthBarsContainer, main.ManaBar } }
	local health = main.HealthBarsContainer and main.HealthBarsContainer.HealthBar
	Shade(u, SkinBar(health, health, picture, true, true))
	Shade(u, SkinBar(main.ManaBar, main.ManaBar, picture, true))
	TuckBars(ring, { health, main.ManaBar }, true)
	RingCover(ring, { health, main.ManaBar }, true, container)
	local level = SkinCircle(main.LevelBackgroundCircle, main.LevelText)
	Shade(u, level, true)
	PvPOnLevel(contextual and contextual.PvpBackgroundCircle, contextual and contextual.PvpBackgroundIcon,
		main.LevelBackgroundCircle)
	SkullOnOrb(contextual and contextual.HighLevelTexture, main.LevelBackgroundCircle)
	Watch(u)
	skin.targets[frame] = { ring = ring }
	-- its marks: the ring and the level orb in the unit's metal (the game's
	-- own elite / rare / boss ring, BossPortraitFrameTexture, stays faded)
	local unit = MarkUnitOf(frame)
	skin.marks[unit] = { unit = unit, ring = ring, orb = level }
	-- the game re-anchors the health container and re-atlases the art on
	-- every target change (CheckClassification): re-fit the brackets and
	-- re-lay the ring cover (the bars' positions moved)
	-- (each made once: nothing made per target change)
	local function Reclassify()
		RetuckAll()
		for _, rep in ipairs(skin.reps) do
			if rep.kind == "bar" and rep.object:GetParent() and rep.rect and rep.object:GetParent():IsShown() then
				rep:Refit()
			end
		end
		for _, cover in ipairs(skin.covers) do
			cover.Refit()
		end
	end
	local function Relay()
		RetuckAll()
		for _, cover in ipairs(skin.covers) do
			cover.Refit()
		end
		-- (the target's combo points round its ring, above: a lookup when laid)
		if frame == ScreenTarget() then
			Combo.Lay()
		end
	end
	if frame.CheckClassification then
		hooksecurefunc(frame, "CheckClassification", function()
			Kit:WhenOutOfCombat(Reclassify)
		end)
	end
	Perf.HookScript(frame, "OnShow", function()
		Kit:WhenOutOfCombat(Relay)
	end)
	-- the target of target: a small frame with the same parts
	local tot = frame.totFrame
	if tot and tot.FrameTexture and not skin.targets[tot] then
		skin.targets[tot] = true
		FadeArt({
			{ tot.FrameTexture, "UI-HUD-UnitFrame-TargetofTarget-PortraitOn" },
		})
		-- (its shade frame at the target frame's level: under that whole frame)
		local totU = Unit(tot, tot)
		totU.under = frame
		local totRing = SkinRing(tot.FrameTexture, tot.Portrait)
		Shade(totU, totRing, true)
		Shade(totU, SkinBar(tot.HealthBar, tot.HealthBar, tot.FrameTexture, false, true))
		Shade(totU, SkinBar(tot.ManaBar, tot.ManaBar, tot.FrameTexture, false))
		TuckBars(totRing, { tot.HealthBar, tot.ManaBar }, false)
		RingCover(totRing, { tot.HealthBar, tot.ManaBar }, false, tot)
		Watch(totU)
		NameShade(tot.Name, tot)
		-- (its ring marked as its unit is: it has no level orb)
		local totUnit = TOT_UNIT[unit]
		if totUnit then
			skin.marks[totUnit] = { unit = totUnit, ring = totRing }
		end
	end
end

local function SkinPet()
	-- (fr-17: the pet frame on the screen and its parts -- MelloUI's own while it stands in)
	local pf = ScreenPet()
	local art, health, mana = PetPart("texture"), PetPart("health"), PetPart("mana")
	if not pf or skin.pet or not (art and pf.Portrait) then
		return
	end
	skin.pet = true
	FadeArt({
		{ art, "UI-HUD-UnitFrame-TargetofTarget-PortraitOn" },
		{ PetPart("flash"), "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-InCombat" },
		{ PetPart("attack"), "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Status" },
	})
	if SetSkin.On() then
		-- (2.1.0) the set's small painting
		local name = PetPart("name") or pf.name
		local e = SetSkin.Lay({ frame = pf, region = art, shape = "small", own = SetSkin.Own(pf),
			bars = { { health, PetPart("healthMask"), "health" }, { mana, mana and mana.ManaBarMask, "power" } },
			texts = { name } })
		CenterName(name, e and e.plaque)
		return
	end
	-- (its shade: a shade frame of its own, anchored on its picture)
	local u = Unit(pf, pf)
	u.picture = art
	local petRing = SkinRing(art, pf.Portrait)
	Shade(u, petRing, true)
	Shade(u, SkinBar(health, health, art, false, true))
	Shade(u, SkinBar(mana, mana, art, false))
	TuckBars(petRing, { health, mana }, false)
	RingCover(petRing, { health, mana }, false, pf)
	Watch(u)
	NameShade(PetPart("name") or pf.name, pf)
end

--------------------------------------------------------------------------------
-- The party frames (PartyFrame's pooled PartyMemberFrameTemplate, 120 x 53:
-- the picture is a region of the member frame at ARTWORK 0 with the name
-- after it, the portrait at BACKGROUND; the ring goes to BACKGROUND above
-- the portrait, under the name, the name's shade under both; the bars as on the player
-- frame; the member's pet frame the same at half size). The frames are
-- re-acquired from the pool on every show: skinned from that hook.
--------------------------------------------------------------------------------

-- The name band's rect: the player's band geometry on the member frame
-- (user, 2026-09-21: the same name background as on the player frame) —
-- the band's height (the target's reaction strip, 18 px), centred on the
-- name's line, from the name's left edge to the health bar's right edge.
local function NameBandRect(frame, name, health)
	local okP, point, _, _, x, y = pcall(name.GetPoint, name, 1)
	if not okP or Secret(point) or point ~= "TOPLEFT" or Secret(x) or Secret(y) then
		return nil
	end
	local ok, nameH = pcall(name.GetHeight, name)
	nameH = (ok and not Secret(nameH) and nameH and nameH > 0) and nameH or 12
	local tf = ScreenTarget()
	local band = tf and tf.TargetFrameContent and tf.TargetFrameContent.TargetFrameContentMain
		and tf.TargetFrameContent.TargetFrameContentMain.ReputationColor
	local okB, bandH = pcall(function() return band and band:GetHeight() end)
	bandH = (okB and not Secret(bandH) and bandH and bandH > 0) and bandH or 18
	-- scaled to the frame: the party portrait (37) against the player's (60)
	local okR, ratio = pcall(function()
		local pp = ScreenPlayer().PlayerFrameContainer.PlayerPortrait
		local saved = portraitSavedOf[pp]
		local pw = saved and saved.w or pp:GetWidth()
		local mine = portraitSavedOf[frame.Portrait] and portraitSavedOf[frame.Portrait].w or frame.Portrait:GetWidth()
		return mine / pw
	end)
	if okR and ratio and not Secret(ratio) and ratio > 0 and ratio < 1 then
		bandH = bandH * ratio
	end
	bandH = bandH * 1.2       -- user, 2026-09-21: a fifth larger than the frame's proportion
	local f = CreateFrame("Frame", nil, frame)
	f:EnableMouse(false)
	-- the name's TOPLEFT (x, y) on the frame; the band centred on its line,
	-- at least as wide as the plate's two rune caps at that height (user,
	-- 2026-09-21: the caps must show, as on the player frame), else to the
	-- health bar's right edge
	local layout = MelloUI_KitLayout and MelloUI_KitLayout.pieces
	local mid = layout and layout[Kit:StripPieceName("tabs/top", "mid", "title")]
	local cap = layout and layout[Kit:StripPieceName("tabs/top", "cap_l", "title")]
	local needed = 0
	if mid and mid.box and cap then
		local scale = bandH / (mid.box[4] - mid.box[2])
		needed = 2 * cap.w * scale + 6
	end
	-- centred over the health bar (user, 2026-09-21: the name in the middle
	-- of the HP bar, the plate with it), on the name's line, as wide as the
	-- bar or the caps need
	local okW, hw = pcall(health.GetWidth, health)
	local width = needed
	if okW and hw and not Secret(hw) then
		width = math.max(needed, hw)
	end
	local okP2, _, _, _, _, hy = pcall(health.GetPoint, health, 1)
	hy = (okP2 and hy and not Secret(hy)) and hy or -19
	-- the band's centre line, from the health container's top
	local centreY = (y or 0) - nameH / 2
	f:SetPoint("CENTER", health, "TOP", 0, centreY - hy)
	f:SetSize(math.max(width, 1), bandH)
	return f
end

-- the party backdrop shown or hidden: the members' shade frames put away or
-- back (PartyShadeSync, above)
local PartyBackdrop_OnShowHide = Perf.Shared("OnShow / OnHide on the party backdrop: the members' shade", function()
	PartyShadeSync()
end, "script")

-- a member's name re-anchored or its art swapped: every name re-centred,
-- the bars re-tucked, the covers re-laid (made once: nothing per call)
local function RelayParty()
	RetuckAll()
	for _, entry in ipairs(skin.names) do
		entry.place()
	end
	for _, cover in ipairs(skin.covers) do
		cover.Refit()
	end
end
local Party_Relayout = Perf.Shared("UpdateNameTextAnchors / UpdateArt on a party member: the kit re-laid", function()
	if active then
		Kit:WhenOutOfCombat(RelayParty)
	end
end)

--------------------------------------------------------------------------------
-- The party members' level circle (0.21.3; the user's screenshot of
-- 2026-10-13: "the party unitframes dont show the circle with the level").
-- The game's party frame has no level region (PartyMemberFrameTemplate: the
-- portrait, the name, the bars, the icons), so one of our own: the player's
-- (PlayerFrame.xml: the 39-unit UI-HUD-UnitFrame-SmallCircle at the
-- portrait's lower left, its centre 21.5 left of the 60-unit portrait's and
-- 24.5 under it, the level in the player's level font) at the party
-- portrait's scale, dressed by the kit as the player's (SkinCircle: the
-- Level Orb and its dark ground). Made with the member's skin; shown only
-- while the skin is on and the member there; the level read on its show and
-- on UNIT_LEVEL / GROUP_ROSTER_UPDATE (one event frame for every member)
--------------------------------------------------------------------------------

local PartyLevel = { of = setmetatable({}, { __mode = "k" }), SIZE = 39, DX = -21.5, DY = -24.5, PORTRAIT = 60,
	FONT_MIN = 9 }

-- the member's circle and number, made once (side table, nothing on the
-- game's frame but the two regions)
function PartyLevel.Make(frame, portrait)
	local made = PartyLevel.of[frame]
	if made then
		return made.circle, made.number
	end
	local saved = portraitSavedOf[portrait]
	local okW, w = pcall(portrait.GetWidth, portrait)
	w = saved and saved.w or (okW and not Secret(w) and w) or 37
	local k = w > 0 and w / PartyLevel.PORTRAIT or 37 / PartyLevel.PORTRAIT
	-- (2.1.62) OVERLAY 4, the layer the game gives the player's level circle (PlayerFrame.xml), ARTWORK 2 before: a
	-- frame set's painting lies in OVERLAY -8 on a holder at this frame's own level, so the orb, the set's badge and
	-- the dark ground -- each in the circle's layer -- lay under its ring (the user's screenshot of 2026-11-20: "the
	-- level circle border ... not on the correct strata")
	local circle = frame:CreateTexture(nil, "OVERLAY", nil, 4)
	circle:SetAtlas("UI-HUD-UnitFrame-SmallCircle")
	circle:SetSize(PartyLevel.SIZE * k, PartyLevel.SIZE * k)
	circle:SetPoint("CENTER", portrait, "CENTER", PartyLevel.DX * k, PartyLevel.DY * k)
	local number = frame:CreateFontString(nil, "OVERLAY")
	number:SetFontObject("GameFontNormalSmall")
	number:SetPoint("CENTER", circle, "CENTER", 0, -0.5 * k)
	made = { circle = circle, number = number, k = k }
	PartyLevel.of[frame] = made
	PartyLevel.Watch()
	Perf.HookScript(frame, "OnShow", PartyLevel.OnShow)
	PartyLevel.Update(frame)
	return circle, number
end

-- the level now, in the player's level font and colour at the member's
-- scale; hidden with the skin off, no member, or no level to say
function PartyLevel.Update(frame)
	local made = PartyLevel.of[frame]
	if not made then
		return
	end
	local unit = rawget(frame, "unit")
	local level
	if active and type(unit) == "string" then
		local okE, there = pcall(UnitExists, unit)
		if okE and there == true then
			local okL, lv = pcall(UnitLevel, unit)
			level = okL and Num(lv) or nil
		end
	elseif active then
		-- (a preview's stand-in, ours: no unit -- its sample's level, Core/ConfigPreview.lua)
		local s = rawget(frame, "sample")
		level = type(s) == "table" and Num(s.level) or nil
	end
	if level then
		local src = ScreenPlayerLevel()
		local okF, font, size, flags = pcall(src and src.GetFont or error, src)
		if okF and font and Num(size) then
			made.number:SetFont(font, math.max(PartyLevel.FONT_MIN, size * made.k), flags)
		end
		local okC, r, g, b = pcall(src and src.GetTextColor or error, src)
		if okC and Num(r) and Num(g) and Num(b) then
			made.number:SetTextColor(r, g, b)
		end
		made.number:SetText(level > 0 and tostring(level) or "??")
	end
	made.circle:SetShown(level ~= nil)
	made.number:SetShown(level ~= nil)
end

function PartyLevel.All()
	for frame in pairs(PartyLevel.of) do
		PartyLevel.Update(frame)
	end
end

PartyLevel.OnShow = Perf.Shared("OnShow on a party member: its level circle", function(frame)
	PartyLevel.Update(frame)
end, "script")

-- one event frame for every member's level, made with the first circle
function PartyLevel.Watch()
	if PartyLevel.events then
		return
	end
	local f = CreateFrame("Frame")
	f:RegisterEvent("UNIT_LEVEL")
	f:RegisterEvent("GROUP_ROSTER_UPDATE")
	Perf.SetScript(f, "OnEvent", PartyLevel.All)
	PartyLevel.events = f
end

-- (2.1.0) a party member (and its pet) in the set's small painting, mirrored with the party (Flip Horizontally); its
-- level circle as before. `standIn`: one of Group Frames' (MelloUI's own)
function SetSkin.Member(frame, picture, standIn)
	local hc, mana = frame.HealthBarContainer, frame.ManaBar
	local function Flipped()
		return UF and UF.PartyFlipped and UF:PartyFlipped() or false
	end
	local e = SetSkin.Lay({ frame = frame, region = picture, shape = "small", own = SetSkin.Own(frame, standIn),
		flip = Flipped, bars = { { hc.HealthBar, hc.HealthBarMask, "health" }, { mana, mana.ManaBarMask, "power" } },
		texts = { frame.Name } })
	CenterName(frame.Name, e and e.plaque)
	Shade(skin.party[frame], SkinCircle(PartyLevel.Make(frame, frame.Portrait)), true)
	local pet = frame.PetFrame
	if pet and pet.Texture and pet.Portrait and pet.HealthBar then
		FadeArt({
			{ pet.Texture, "UI-HUD-UnitFrame-Party-PortraitOn" },
			{ pet.Flash, "UI-HUD-UnitFrame-Party-PortraitOn-InCombat" },
		})
		SetSkin.Lay({ frame = pet, region = pet.Texture, shape = "small", own = SetSkin.Own(pet, standIn), flip = Flipped,
			bars = { { pet.HealthBar, pet.HealthBar.HealthBarMask, "health" } } })
	end
	-- the game swaps the member's art (player / vehicle) and lays its name again: laid again (each hook once)
	local function Again()
		SetSkin.Relay(e)
		if active then
			Kit:WhenOutOfCombat(RelayParty)
		end
	end
	if frame.UpdateNameTextAnchors then
		hooksecurefunc(frame, "UpdateNameTextAnchors", Again)
	end
	if frame.UpdateArt then
		hooksecurefunc(frame, "UpdateArt", Again)
	end
end

local function SkinPartyMember(frame, standIn)
	if not frame or skin.party[frame] then
		return
	end
	local picture = frame.Texture
	local portrait = frame.Portrait
	if not (picture and portrait and frame.HealthBarContainer and frame.ManaBar) then
		return
	end
	if SetSkin.On() then
		local overlay = frame.PartyMemberOverlay
		skin.party[frame] = Unit(frame, frame)
		skin.party[frame].party = true
		FadeArt({
			{ picture, "UI-HUD-UnitFrame-Party-PortraitOn" },
			{ frame.VehicleTexture, "UI-HUD-UnitFrame-Party-PortraitOn-Vehicle" },
			{ frame.Flash, "UI-HUD-UnitFrame-Party-PortraitOn-InCombat" },
			{ overlay and overlay.Status, "UI-HUD-UnitFrame-Party-PortraitOn-Status" },
		})
		SetSkin.Member(frame, picture, standIn)
		Watch(skin.party[frame])
		return
	end
	-- (its shade: the member and its pet one element, under the member's
	-- frame, made on its first show -- the pool keeps four members, the
	-- empty ones hidden; skin.party keeps it for the backdrop's switch)
	local u = Unit(frame, frame)
	u.party = true
	skin.party[frame] = u
	local overlay = frame.PartyMemberOverlay
	FadeArt({
		{ picture, "UI-HUD-UnitFrame-Party-PortraitOn" },
		{ frame.VehicleTexture, "UI-HUD-UnitFrame-Party-PortraitOn-Vehicle" },
		{ frame.Flash, "UI-HUD-UnitFrame-Party-PortraitOn-InCombat" },
		{ overlay and overlay.Status, "UI-HUD-UnitFrame-Party-PortraitOn-Status" },
	})
	local health = frame.HealthBarContainer.HealthBar
	local band = frame.Name and NameBandRect(frame, frame.Name, frame.HealthBarContainer)
	if band then
		CenterName(frame.Name, band, health)
	end
	NameShade(frame.Name, frame)
	local ring = SkinRing(picture, portrait, nil, "UnitFramePortraitRingParty")
	Shade(u, ring, true)
	Shade(u, SkinBar(health, health, picture, false, true))
	Shade(u, SkinBar(frame.ManaBar, frame.ManaBar, picture, false))
	TuckBars(ring, { health, frame.ManaBar }, false)
	RingCover(ring, { health, frame.ManaBar }, false, frame)
	-- (0.21.3) its level circle, as the player's (PartyLevel, above)
	Shade(u, SkinCircle(PartyLevel.Make(frame, portrait)), true)
	-- the member's pet: the same at half size (its name has no shade: the pet's
	-- frame shows none)
	local pet = frame.PetFrame
	if pet and pet.Texture and pet.Portrait and pet.HealthBar then
		FadeArt({
			{ pet.Texture, "UI-HUD-UnitFrame-Party-PortraitOn" },
			{ pet.Flash, "UI-HUD-UnitFrame-Party-PortraitOn-InCombat" },
		})
		local petRing = SkinRing(pet.Texture, pet.Portrait, nil, "UnitFramePortraitRingParty")
		Shade(u, petRing, true)
		Shade(u, SkinBar(pet.HealthBar, pet.HealthBar, pet.Texture, false, true))
		TuckBars(petRing, { pet.HealthBar }, false)
		RingCover(petRing, { pet.HealthBar }, false, pet)
	end
	-- (made on its first show: its shade frame first, put away while the
	-- party backdrop stands -- MakeUnit)
	Watch(u)
	-- the game re-anchors the name and swaps the art (player / vehicle):
	-- re-centre, re-tuck, re-fit (one handler for every member)
	if frame.UpdateNameTextAnchors then
		hooksecurefunc(frame, "UpdateNameTextAnchors", Party_Relayout)
	end
	if frame.UpdateArt then
		hooksecurefunc(frame, "UpdateArt", Party_Relayout)
	end
end

-- (a party member's replica -- Core/ConfigPreview.lua's, the preview's
-- stand-ins: the game's member frame's keys and geometry -- dressed as a
-- member while the look is on: 0.17.0, the user: "not a 1-1 replica". Once
-- per frame; the skin's switch off and on takes it along with the members.
-- One-look D5: the core's UF:DressStandIn asks it through the skin's hooks,
-- at the end of this file)

-- (fr-16) the game's party left alone while Group Frames' party frames stand in (MelloUI.GroupFrames:LeavesGame):
-- nothing of it dressed or hooked -- the user's errors of 2026-10-31 came of writes on its members' regions; ours are
-- dressed through DressStandIn. Given back, the game's are dressed then (Build's groupframes listener)
local function GameLeftAlone()
	local gf = MelloUI.GroupFrames
	return gf and gf.LeavesGame and gf:LeavesGame("party") or false
end

local function SkinParty()
	local pf = PartyFrame
	if not pf or GameLeftAlone() then
		return
	end
	if pf.PartyMemberFramePool then
		for frame in pf.PartyMemberFramePool:EnumerateActive() do
			SkinPartyMember(frame)
		end
	end
	if pf.Background and not skin.partyBackground then
		skin.partyBackground = true
		local bg = pf.Background
		local extra = {}
		for _, key in ipairs({ "Center", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner" }) do
			if bg[key] then
				extra[#extra + 1] = bg[key]
			end
		end
		-- its child, so it shows, hides and fades with it (the opacity slider)
		local rep = Replace(bg, { as = "PartyFrameBackground", parent = bg, rect = bg, level = 0, noFade = true, alsoFade = extra })
		-- its rail's shade (outside only) under the whole party, hidden with
		-- it (its own element: the party frame is an Edit Mode system), made
		-- on its first show (Edit Mode's setting is off by default); the
		-- members' own shade put away while it shows (PartyShadeSync)
		local u = Unit(bg, bg)
		Shade(u, rep)
		Perf.HookScript(bg, "OnShow", PartyBackdrop_OnShowHide)
		Perf.HookScript(bg, "OnHide", PartyBackdrop_OnShowHide)
		Watch(u)
		PartyShadeSync()
	end
	if not skin.partyHooked and pf.InitializePartyMemberFrames then
		skin.partyHooked = true
		hooksecurefunc(pf, "InitializePartyMemberFrames", function()
			if active then
				Kit:WhenOutOfCombat(SkinParty)
			end
		end)
	end
end

local function Build()
	if not skin then
		-- (units / due: the shade's units waiting for a first show, and those
		-- shown, made out of combat; marks: the marked frames by their unit)
		-- nameShades: [name] = its shade (NameShade)
		-- backdrops: [frame] = its Frame Backdrop's parts (0.19.8, LayoutFrameBackdrops)
		skin = { reps = {}, followers = {}, targets = {}, names = {}, covers = {}, party = {}, units = {}, due = {}, marks = {},
			nameShades = {}, backdrops = {}, pvpIcons = {}, skulls = {} }
		-- (taken with the first dressing, once)
		MelloUI:On("setting", OnBarSetting, "Unit Frames Kit bar background")
		MelloUI:On("setting", function(module, key)
			if module == "Tweaks" and key == "textShade" then
				SyncNameShades()
			end
		end, "Unit Frames Kit name shades")
		MelloUI:On("restart", SyncNameShades, "Unit Frames Kit name shades")
		-- (fr-16) the game's party frames given back by Group Frames: dressed now (SkinParty left them alone till then)
		MelloUI:On("groupframes", function(what)
			if what == "game" and active and not GameLeftAlone() then
				Kit:WhenOutOfCombat(SkinParty)
			end
		end, "Unit Frames Kit: the game's party back")
	end
	SkinPlayer()
	SkinTargetLike(ScreenTarget())
	SkinTargetLike(ScreenFocus())
	SkinPet()
	SkinParty()
end

-- (0.19.8) a ring in another piece (Portrait Ring): the metal twins of the
-- new ring, the bars' ends tucked under its rim again, the covers cut from
-- it (each portrait was fitted to the new opening by its own Refit)
--------------------------------------------------------------------------------
-- The frame backdrop (0.19.8, the border library's stage 3: "one backdrop
-- round a unit frame"; the user, 2026-10-06: "Do them now"): the player's,
-- the target's and the focus's frame on a backdrop of its own, drawn by the
-- kit's one backdrop system (Modules/KitBackdrop.lua, the action bars'): the
-- outline round the ring's round body and the name band and bars beside it
-- (one shape: inner corners where the bars meet the ring), the background
-- through it, its border the gems' frame (red / iron, the L joint inside) or
-- a border library style (its inner corners mitred). Off by default. On a
-- holder of the frame's own, in the BACKGROUND strata (behind all of the
-- frame), at the gems' frame's scale of an action button at the frame's own
-- scale; laid out of combat, again whenever the frame's bars are (RetuckAll:
-- a target change, the game's art swaps, the ring's style). Its rails cast
-- no shadow of their own: the frame's shade lies on its stone.
--------------------------------------------------------------------------------
local BACKDROP_GEMS = { red = "deco/barframe_red", iron = "deco/barframe_iron" }
local BACKDROP_UNITS = 45   -- the gems' frame's scale: an action button's (45 units, 97 piece px) at the frame's scale
local BACKDROP_GAP = 0.12   -- of that button: stone between the frame's parts and the rails (the action bars' gap)
local SafeScreenRect = MelloUI.Safe.ScreenRect

local function LayFrameBackdrop(e, value, bg)
	local f, root = e.holder, e.root
	local gems = BACKDROP_GEMS[value]
	local styleId = not gems and value or nil
	if value == "none" or (styleId and not (Kit.BorderStyles and Kit.BorderStyles[styleId])) or not Kit.DrawBackdrop then
		if f then
			f:Hide()
		end
		return
	end
	local eff = MelloUI.Safe.Finite(MelloUI.Safe.Call(root, "GetEffectiveScale"))
	local tex = e.ring and e.ring.tex
	local piece = tex and pieceOf[tex]
	local l, b, r, t = SafeScreenRect(tex)
	if not (eff and eff > 0 and piece and piece.radius and l) then
		return
	end
	-- the ring's round body as a square (its studs and gems stand out of it)
	local cx, cy = (l + r) / 2, (b + t) / 2
	local half = (r - l) * piece.radius / piece.w
	-- the name band and the bars as one rect
	local pl, pb, pr, pt
	for _, region in ipairs(e.parts) do
		local al, ab, ar, at = SafeScreenRect(region)
		if al then
			pl, pb = math.min(pl or al, al), math.min(pb or ab, ab)
			pr, pt = math.max(pr or ar, ar), math.max(pt or at, at)
		end
	end
	local ks = BACKDROP_UNITS * eff / 97
	local gap = BACKDROP_GAP * BACKDROP_UNITS * eff
	e.pads = e.pads or { {}, {}, {}, {} }
	local ring, bars = e.pads[3], e.pads[4]
	ring[1], ring[2], ring[3], ring[4] = cx - half, cy - half, cx + half, cy + half
	local pads = e.padList or {}
	e.padList = pads
	pads[1] = Kit:BackdropPad(ring, ks, gap, e.pads[1])
	pads[2] = nil
	if pl then
		bars[1], bars[2], bars[3], bars[4] = pl, pb, pr, pt
		pads[2] = Kit:BackdropPad(bars, ks, gap, e.pads[2])
	end
	if not f then
		f = Kit:BackdropHolder(root)
		e.holder = f
	end
	if not Kit:DrawBackdrop(f, pads, gems or BACKDROP_GEMS.red, bg, ks, styleId) then
		f:Hide()
	end
end

local BACKDROP_KEY = "Unit frames: backdrops"   -- (Kit:WhenOutOfCombat's key: one layout waits at a time)
function LayoutFrameBackdrops()
	if not skin then
		return
	end
	local value = active and M.db and M.db.backdrop or "none"
	if value ~= "none" and InCombatLockdown() then
		-- (a holder on a protected frame, laid where the frame stands: after the fight)
		Kit:WhenOutOfCombat(LayoutFrameBackdrops, BACKDROP_KEY)
		return
	end
	local bg = M.db and M.db.backdropBackground or "stone"
	for _, e in pairs(skin.backdrops) do
		LayFrameBackdrop(e, value, bg)
	end
end

function RingChanged()
	if not active then
		return
	end
	MarkAll()
	RetuckAll()
	for _, cover in ipairs(skin and skin.covers or {}) do
		cover.Repiece()
		cover.Refit()
	end
end

local function Activate()
	if active then
		return
	end
	active = true
	-- (2.1.109: the frames covered FIRST, before anything of the skin is built or laid -- at the cover Unit Frames
	-- gives its own layout of the target and the focus back, MelloUI Frames' twin, and a frame set keeps each bar's
	-- place as it finds it when it is first laid, in Build or below: the game's then)
	Kit:Cover("unitframes")
	Kit:Cover("partyframes")
	Build()
	for _, rep in ipairs(skin.reps) do
		rep:Enable()
	end
	PlacePvPIcons(true)
	SyncSkulls()
	for _, entry in ipairs(skin.followers) do
		entry.rep:SetShown(entry.region:IsShown())
	end
	-- (the marks as the targets are now, their events on)
	MarksSync()
	for _, entry in ipairs(skin.names) do
		entry.place()
	end
	SyncNameShades()
	RetuckAll()
	for _, cover in ipairs(skin.covers) do
		cover.Refit()
	end
	-- (2.1.0) the frame sets' pictures with the skin
	SetSkin.Shown(true)
	Combo.Lay()
	PartyLevel.All()   -- (0.21.3: the party members' level circles back)
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	for _, rep in ipairs(skin.reps) do
		rep:Disable()
	end
	PlacePvPIcons(false)
	SyncSkulls()
	RestoreNames()
	SyncNameShades()
	UntuckBars()
	for _, cover in ipairs(skin.covers) do
		cover.holder:Hide()
	end
	-- (the frames' backdrops put away: `active` is off, so the layout hides them)
	LayoutFrameBackdrops()
	-- (the plain pieces back, the marks' events off)
	MarksSync()
	Combo.Restore()
	SetSkin.Shown(false)
	Kit:Uncover("unitframes")
	Kit:Uncover("partyframes")
	PartyLevel.All()   -- (0.21.3: the party members' level circles away: the game's frame has none)
end

local function Hook()
	if hooked then
		return
	end
	hooked = true
	-- a render put on a ringed portrait (the C-side SetPortraitTexture, which
	-- the texture's own SetTexture hook does not see): fit it again (a lookup
	-- for any other portrait; the refit itself leaves a fitted one at once)
	if type(SetPortraitTexture) == "function" then
		hooksecurefunc("SetPortraitTexture", function(texture)
			local refit = texture and refits[texture]
			if refit then
				refit()
			end
		end)
	end
	-- the player's art swaps (vehicle / class resource) re-anchor its bars
	-- and its name: refit the brackets, re-centre the names (made once:
	-- nothing per call)
	local function RelayPlayer()
		RetuckAll()
		for _, rep in ipairs(skin.reps) do
			if rep.kind == "bar" then
				rep:Refit()
			end
		end
		for _, entry in ipairs(skin.names) do
			entry.place()
		end
		for _, cover in ipairs(skin.covers) do
			cover.Refit()
		end
	end
	local function ArtSwapped()
		if active then
			Kit:WhenOutOfCombat(RelayPlayer)
		end
	end
	-- (fr-17: through MelloUI.Units -- the game's frame kept away skipped, ours as it lays its art)
	for _, fname in ipairs({ "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt", "PlayerFrame_UpdateArt", "PlayerFrame_UpdatePlayerNameTextAnchor" }) do
		UnitsHook(fname, ArtSwapped)
	end
	-- (2.1.0) a new frame set: the names on the new plaques, the combo points round the new ring; the party mirrored
	-- or back (Flip Horizontally): its pictures with it
	if Sets then
		Sets.OnChange(function()
			if active and skin then
				for _, entry in ipairs(skin.names) do
					entry.place()
				end
				Kit:WhenOutOfCombat(Combo.Lay)
			end
		end)
		MelloUI:On("setting", function(module, key)
			if module == "UnitFrames" and key == "partyFlip" and active then
				Kit:WhenOutOfCombat(Sets.LayUnits, "Unit Frames Kit: the set pictures flipped")
			end
		end, "Unit Frames Kit: the set pictures flipped")
	end
	-- (fr-17) the player frame of ours come or gone later (a fight held it, Unit Frames switched): the skin laid on
	-- the frame that stands now
	MelloUI:On("units", function()
		if active then
			Kit:WhenOutOfCombat(function()
				Deactivate()
				Activate()
			end)
		end
	end, "Unit Frames Kit: the player frame of ours")
end

--------------------------------------------------------------------------------
-- The skin's fills for Unit Frames (core, one-look D5): Modules/UnitFrames.lua
-- owns the frames' parts (M:PartsOf / CoverOf / RingOf), the stand-ins'
-- dressing and the Reminder widget's anchor; while this skin is on it hands
-- its painted pieces in (each nil while the skin is off or the piece hidden):
--   RingOf(portrait)       the kit's ring texture round a portrait (a unit
--                          frame's, a party member's, a stand-in's):
--                          HealerFrames' debuff glow hugs its rim, the frame
--                          effects split on it (Kit:RingRim)
--   OrbOf(circle, number)  the kit's orb on a level circle (L1) and its dark
--                          disc (Kit:OrbDisc): what stands over a frame effect
--   PlayerRing()           the player's kit ring (the Reminder widget hangs
--                          beside it, reach 0: its rect is the whole ring)
--   FarEnd(health)         the kit's bracket strip on the player's health bar
--                          (its rect reaches the far cap's gem)
--   PartyCircle(frame)     a party member's painted level circle and number
--                          (PartyLevel: the frame effects laid under them)
--   DressStandIn(frame)    a party stand-in dressed as a member
--------------------------------------------------------------------------------

if UF and UF.SetSkinHooks then
	UF:SetSkinHooks({
		RingOf = function(portrait)
			local rep = active and portrait and ringOf[portrait]
			local tex = rep and rep.tex
			if not (tex and pieceOf[tex]) then
				-- (2.1.58: a frame set's ring, where its painting dresses the frame)
				return active and Sets and portrait and Sets.RingOf(portrait) or nil
			end
			-- (a secret or refused answer counts as shown)
			local ok, shown = pcall(tex.IsShown, tex)
			if ok and not Secret(shown) and not shown then
				return nil
			end
			return tex
		end,
		OrbOf = function(circle, number)
			local rep = active and circle and orbOf[circle]
			if not (rep and rep.tex) then
				return nil
			end
			local disc
			if Kit.OrbDisc then
				local okP, host = pcall(circle.GetParent, circle)
				disc = Kit:OrbDisc(rep, okP and host or nil, number)
			end
			-- (2.1.58: a frame set's level badge in the orb's place)
			return (Sets and Sets.LevelOf(rep)) or rep.tex, disc
		end,
		PlateOf = function(frame)
			if active and Sets then
				return Sets.PlateOf(frame)
			end
			return nil
		end,
		-- (2.1.109) a target-like frame in the player's painting mirrored: Unit Frames lays its portrait and its
		-- health bar's box to match
		Twin = function(frame)
			return (active and Sets and Sets.TwinOf(frame)) and true or false
		end,
		PlayerRing = function()
			local ring = active and skin and skin.playerRing
			local tex = ring and ring.tex
			if tex and pieceOf[tex] and tex:IsShown() then
				return tex
			end
			return nil
		end,
		FarEnd = function(health)
			local rep = active and health and repOf[health]
			local strip = rep and rawget(rep, "strip")
			if strip and strip:IsShown() then
				return strip
			end
			return nil
		end,
		PartyCircle = function(frame)
			local made = active and PartyLevel.of[frame]
			if made then
				return made.circle, made.number
			end
			return nil
		end,
		DressStandIn = function(frame)
			if active and skin then
				SkinPartyMember(frame, true)
			end
		end,
	})
end

--------------------------------------------------------------------------------
-- The configurator's Elite mark (Core/ConfigPreview.lua's unit frame preview,
-- one look stage F: the kit's mark put on there by this module, not by the
-- engine): the kit's elite crest on the preview's texture while this module
-- runs (its marks live on the painted skin's ring), dimmed with Marks off;
-- hidden else. Settings only, no unit read.
--   M.PreviewCrest(texture, elite) -> true when shown
--------------------------------------------------------------------------------

function M.PreviewCrest(texture, elite)
	if type(texture) ~= "table" then
		return false
	end
	local piece = elite and M.isEnabled and M.db and Kit and Kit.MarkCrest and Kit:MarkCrest("elite")
	if not piece then
		texture:Hide()
		return false
	end
	if pieceNameOf[texture] ~= piece then
		Kit:Apply(texture, piece)   -- look-ok: the preview of the kit's elite mark (only while the unit frames wear the kit)
	end
	texture:SetAlpha(M.db.marks == false and 0.4 or 1)   -- (0.4: a part whose setting is off, a gated row's alpha)
	texture:Show()
	return true
end

--------------------------------------------------------------------------------
-- Module lifecycle
--------------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
Perf.SetScript(eventFrame, "OnEvent", function(self, event)
	if event == "PLAYER_ENTERING_WORLD" then
		self:UnregisterEvent(event)
		if M.isEnabled then
			Kit:WhenOutOfCombat(Activate)
		end
	end
end)

function M:OnEnable(db)
	self.db = db
	Hook()
	-- the frames exist at load; their portraits and bars are laid out once
	-- the player is in the world (a toggle from the options is already there)
	local pf = ScreenPlayer()
	local portrait = pf and pf.PlayerFrameContainer and pf.PlayerFrameContainer.PlayerPortrait
	local ok, w = pcall(function() return portrait and portrait:GetWidth() end)
	if ok and w and not Secret(w) and w > 0 then
		Kit:WhenOutOfCombat(Activate)
	else
		eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
	end
end

function M:OnDisable()
	eventFrame:UnregisterAllEvents()
	-- the bars are protected: their anchors go back out of combat
	Kit:WhenOutOfCombat(Deactivate)
end

function M:OnSettingChanged(key)
	if key == "marks" then
		MarksSync()
	elseif key == "barBackground" or key == "barBackgroundAlpha" then
		DressTroughs()
		if Sets then
			Sets.LayUnits()   -- (2.1.0: the set pictures' holes)
		end
	elseif key == "backdrop" or key == "backdropBackground" then
		LayoutFrameBackdrops()
	end
end

------------------------------------------------------------------------------------
-- /uftest: how to see a full party / raid without a group. Edit Mode's own
-- "Party Frames" / "Raid Frames" boxes fill the frames with the player as
-- every member; forcing them from addon code runs Blizzard's Edit Mode path
-- tainted and it trips on a secret value (CompactUnitFrame_UpdateHealthColor:
-- "attempt to compare a secret number while tainted by MelloUI"), so the
-- command only tells the way.
--------------------------------------------------------------------------------
SLASH_MELLOUFTEST1 = "/uftest"
SlashCmdList.MELLOUFTEST = function()
	MelloUI:Print("Test party / raid frames: Esc > Edit Mode, then tick 'Party Frames' and / or 'Raid Frames' in the Edit Mode window.")
	MelloUI:Print("The raid's size: click the raid frames > 'View Raid Size' (10 / 25 / 40). Untick them or leave Edit Mode when done.")
	MelloUI:Print("(An addon cannot switch these itself: Blizzard's Edit Mode code would run tainted and error on this client's secret values.)")
end

--------------------------------------------------------------------------------
-- /ufdump [player|target|focus|pet|tot|party|party1] [frames|reps|names]: the
-- frame's art (regions by default); /ufdump own: MelloUI's own unit frames,
-- what stands where (Units.Dump). Opens the copy window. Secret-safe
-- (Kit:DumpWindow guards every read). "names" (2026-10-03, a player's party
-- frame showed two names over each other): every line of text under the
-- frame, six frames deep -- its frame, the text, shown / seen, its alpha, its
-- draw layer, where it lies on the screen and what it hangs on; a name
-- shade's measure is marked (it must never be seen: alpha 0).
--------------------------------------------------------------------------------
local function DumpNames(root)
	local measures = {}
	for name, entry in pairs(skin and skin.nameShades or {}) do
		if entry.measure then
			measures[entry.measure] = name
		end
	end
	local function Show(v)
		if Secret(v) then
			return "<secret>"
		end
		return tostring(v)
	end
	local function Label(f)
		local ok, n = pcall(f.GetDebugName, f)
		if ok and type(n) == "string" and not Secret(n) then
			return (n:gsub("^UIParent%.", ""))
		end
		return tostring(f:GetName() or f)
	end
	local count = 0
	-- one region: a line of text with something in it is printed
	local function Line(f, r)
		if r.GetObjectType and r:GetObjectType() == "FontString" then
			local okT, text = pcall(r.GetText, r)
			if okT and text ~= nil and (Secret(text) or text ~= "") then
				count = count + 1
				local okA, alpha = pcall(r.GetAlpha, r)
				-- (what is seen: its own alpha times its frame's -- a measure's frame is at 0)
				local okE, frameAlpha = pcall(f.GetEffectiveAlpha, f)
				if okA and okE and not Secret(alpha) and not Secret(frameAlpha) and type(frameAlpha) == "number" then
					alpha = string.format("%.2f (seen %.2f)", alpha, alpha * frameAlpha)
				end
				local layer, sub = r:GetDrawLayer()
				local l, b, rr, t
				if MelloUI.Safe.ScreenRect then
					l, b, rr, t = MelloUI.Safe.ScreenRect(r)
				end
				local okP, point, rel = pcall(r.GetPoint, r, 1)
				MelloUI:Print("%s  \"%s\"  %s%s  alpha %s  %s %s  at %s  on %s %s%s", Label(f), Show(text),
					r:IsShown() and "shown" or "hidden", r:IsVisible() and " seen" or "",
					okA and Show(alpha) or "?", tostring(layer), tostring(sub),
					l and string.format("%.0f,%.0f-%.0f,%.0f", l, b, rr, t) or "?",
					okP and tostring(point) or "?", okP and rel and Label(rel) or "-",
					measures[r] and "  [a name shade's measure]" or "")
			end
		end
	end
	local Walk
	local function Regions(f, ...)
		for i = 1, select("#", ...) do
			Line(f, (select(i, ...)))
		end
	end
	local function Children(depth, ...)
		for i = 1, select("#", ...) do
			Walk((select(i, ...)), depth)
		end
	end
	Walk = function(f, depth)
		if depth > 6 or not f.GetRegions then
			return
		end
		Regions(f, f:GetRegions())
		Children(depth + 1, f:GetChildren())
	end
	Walk(root, 0)
	MelloUI:Print("%d lines of text", count)
end

SLASH_MELLOUFDUMP1 = "/ufdump"
SlashCmdList.MELLOUFDUMP = function(msg)
	msg = (msg or ""):lower()
	local which, mode = msg:match("^(%w*)%s*(%a*)$")
	if which == "frames" or which == "reps" or which == "names" then
		which, mode = "", which
	end
	which, mode = which or "", mode or ""
	MelloUI:ClearLog()
	if which == "heals" then
		-- (0.19.0) incoming heals and the debuff glow on every frame (HealerFrames)
		local healer = MelloUI:GetModule("HealerFrames")
		if healer and healer.Dump then
			healer:Dump(function(...) MelloUI:Print(...) end)
		end
		MelloUI:ShowLog("ufdump heals")
		return
	end
	if which == "own" then
		-- (2.1.103; the user: "ufdump own: no such frame" -- 2.1.99's DrawnAt lines were never reachable) MelloUI's own
		-- unit frames: what stands where, the game's holders, the events let go, and with a frame moved, every picture
		-- drawn where the game's target of target stood (Units.Dump, Modules/UnitFramesOwn.lua and its other frames')
		local U = MelloUI.Units
		if U and U.Dump then
			U.Dump(function(line) MelloUI:Print("%s", tostring(line)) end)
		else
			MelloUI:Print("own: MelloUI's own unit frames are not loaded")
		end
		MelloUI:ShowLog("ufdump own")
		return
	end
	local keys = which ~= "" and { which } or { "player", "target" }
	for _, key in ipairs(keys) do
		local getter = FRAMES[key]
		local frame = getter and getter()
		if not frame then
			MelloUI:Print("%s: no such frame (player, target, focus, pet, tot, party, party1; or own, heals)", key)
		else
			local ok, w, h = pcall(frame.GetSize, frame)
			MelloUI:Print("== %s (%s) %s x %s  %s L%d %s", key, frame:GetName() or "?", ok and not Secret(w) and string.format("%.0f", w) or "?",
				ok and not Secret(h) and string.format("%.0f", h) or "?", frame:GetFrameStrata(), frame:GetFrameLevel(), frame:IsShown() and "shown" or "hidden")
			-- its mark (Elite / Rare ...: the metal twin its ring wears)
			local mark = skin and skin.marks[key == "tot" and "targettarget" or key]
			if mark then
				MelloUI:Print("mark: %s, ring %s", tostring(mark.kind or "none"), tostring(mark.ring and mark.ring.tex and pieceNameOf[mark.ring.tex]))
			end
			if mode == "names" then
				DumpNames(frame)
			else
				Kit:DumpWindow(frame, skin, mode ~= "" and mode or nil, function(m, Rect)
					if m == "reps" then
						-- the portraits and their masks, to check the ring's centring
						local container = frame.PlayerFrameContainer or frame.TargetFrameContainer or frame
						local portrait = container.PlayerPortrait or container.Portrait
						local mask = container.PlayerPortraitMask or container.PortraitMask
						if portrait then
							Rect("portrait", portrait)
						end
						if mask then
							Rect("portrait mask", mask)
						end
						-- the bars' and the ring cover's levels (the cover must be above)
						local main = frame.PlayerFrameContent and frame.PlayerFrameContent.PlayerFrameContentMain
							or frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain or frame
						local health = main.HealthBarsContainer and main.HealthBarsContainer.HealthBar or main.HealthBar
						local mana = main.ManaBarArea and main.ManaBarArea.ManaBar or main.ManaBar
						for _, entry in ipairs({ { "health bar", health }, { "power bar", mana } }) do
							if entry[2] then
								Rect(entry[1], entry[2], string.format("%s L%d", entry[2]:GetFrameStrata(), entry[2]:GetFrameLevel()))
							end
						end
						for _, cover in ipairs(skin and skin.covers or {}) do
							if cover.holder:GetParent() == (frame.PlayerFrameContainer or frame.TargetFrameContainer or frame) then
								Rect("ring cover", cover.holder, string.format("%s L%d %s", cover.holder:GetFrameStrata(), cover.holder:GetFrameLevel(), cover.holder:IsShown() and "shown" or "hidden"))
							end
						end
					end
					return false
				end)
			end
		end
	end
	MelloUI:ShowLog("ufdump " .. msg)
end

-- What this module keeps beside the game's frames (hard rule 1: weak-keyed
-- tables, never keys on the frames), for the dumps and the tests: read only
M.kept = { retuckOf = retuckOf, savedNameOf = savedNameOf, tuckOf = tuckOf }
