--------------------------------------------------------------------------------
-- MelloUI - Cast Bar Panel
--
-- The cast bars (the player's PlayerCastingBarFrame in both Edit Mode looks,
-- the overlay one, the pet's, the target's and focus' spell bars) dressed in
-- Oldschool's frame set (Modules/KitSets.lua) on the game's own layout: the
-- bar's Border and Background faded under the set's ONE painting round the
-- fill (SetBar), the text box under the standalone bar a header plate (T1:
-- the 12 px under the bar), every glow / flake / wisp effect faded and its
-- animation stopped. The painting's ends stand INSIDE the bar's width: the bar
-- is narrowed by their reach after each of the game's SetLook calls, so the
-- whole still reads the game's width (208 / 150).
-- (2.1.116: the kit's bracket with its gem caps, the look before the frame
-- sets, is gone from here -- since 2.1.58 the sets load before this file and
-- every bar took the set's painting; the bracket's branch could not run.)
-- Rules: docs/WINDOW-RULES.md 2d, docs/plans/hud_kit_plan.md section 1.
-- (No shade of its own, 2.1.116: a set's painting is one texture with its shading in it, and the text plate is the
-- flat header plate, which has no shade partner -- the calls left from the bracket made nothing.)
-- Covers the Dark Mode group "castbar" while on. /cbdump [player|pet|target|
-- focus|overlay] [frames|reps] prints a bar's art into the copy window.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("CastBarPanel")
local hooksecurefunc = Perf.hooksecurefunc
local Kit = MelloUI.Kit
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local repOf = MelloUI.Kept.repOf

local M = MelloUI:RegisterModule("CastBarPanel", {
	title = "Cast Bars Kit",
	desc = "The cast bars dressed in the painted kit on the game's own layout.",
	window = { label = "Cast bars", desc = "The cast bars in the painted art.", tab = "HUD" },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local skin = nil
local active = false

local BARS = {
	player = function() return PlayerCastingBarFrame end,
	pet = function() return PetCastingBarFrame end,
	target = function() return TargetFrame and TargetFrame.spellbar end,
	-- (2.1.95) the target's own, detached (Unit Frames' Detach Cast Bar: Modules/CastBars.lua), built as the game's
	targetOwn = function() return rawget(_G, "MelloUITargetCastBar") end,
	focus = function() return FocusFrame and FocusFrame.spellbar end,
	overlay = function() return OverlayPlayerCastingBarFrame end,
}

-- The sizes the templates state, for the bars whose rects read SECRET under
-- a unit frame (TargetSpellBarTemplate: 150 x 10, the text box 12 px under)
local KNOWN = {
	target = { w = 150, h = 10, box = 12 },
	targetOwn = { w = 150, h = 10, box = 12 },
	focus = { w = 150, h = 10, box = 12 },
}

-- the effect regions (parentKeys), all faded; their animation groups stopped
local FX_KEYS = { "InterruptGlow", "ChargeGlow", "EnergyGlow", "Flakes01", "Flakes02", "Flakes03", "BaseGlow", "WispGlow",
	"Sparkles01", "Sparkles02", "Shine", "StandardGlow", "CraftGlow", "ChannelShadow", "ChargeFlash" }
-- (not InterruptSparkAnim: the game fills an interrupted bar in that
-- animation's OnFinished, which a Stop never reaches; audit 2026-09-22)
local ANIM_KEYS = { "FlashLoopingAnim", "FlashAnim", "StageFlash", "StageFinish", "StandardFinish", "CraftingFinish",
	"ChannelFinish", "InterruptGlowAnim" }

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret

local function Replace(region, opts)
	if not region then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Cast bars: no kit piece mapped for %s", tostring(key))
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

local narrowedBars = setmetatable({}, { __mode = "k" })   -- [cast bar] = true: narrowed from that width
local narrowOf = setmetatable({}, { __mode = "k" })   -- [cast bar] = { width, icon }: its game width and icon points before SetBar.Lay

local function Widen(bar)
	local saved = narrowOf[bar]
	if not saved then
		return
	end
	local ok = pcall(function()
		bar:SetWidth(saved.width)
		if bar.Icon and saved.icon then
			bar.Icon:ClearAllPoints()
			for _, pt in ipairs(saved.icon) do
				bar.Icon:SetPoint(unpack(pt, 1, 5))
			end
		end
	end)
	if ok then
		narrowOf[bar], narrowedBars[bar] = nil, nil
	end
end

local stopHooked = setmetatable({}, { __mode = "k" })   -- [animation group] = true: Play hooked to stop it

--------------------------------------------------------------------------------
-- (2.1.58) The frame set's cast bar (Oldschool > Borders' Frame Set: Modules/KitSets.lua; the user, 2026-11-17: "all
-- generated as 1 texture, which are scalable horizontally and Vertically"): while a set's numbers are there the bar
-- wears its painting -- ONE texture round the fill as a region of the bar in the bracket's layer (over the fill, under
-- the text), its ends whole at the bar's height, its plain middle stretched:
-- the game's border and background faded, a dark
-- ground in the painting's hole and its icon window, the spell's icon in that window. The bar is
-- narrowed by the painting's reach either side, so the whole reads the game's width; both put back when the skin goes.
--------------------------------------------------------------------------------
local SetBar = { list = {} }   -- [i] = { bar, strip, known }

-- the painting laid round the bar at its game width (out of a fight: the player's bar is an Edit Mode system)
function SetBar.Lay(entry)
	local bar, strip, known = entry.bar, entry.strip, entry.known
	if not active then
		strip:Hide()
		Widen(bar)
		return
	end
	local set = Kit.Sets.Data()
	local okH, h = pcall(bar.GetHeight, bar)
	h = (okH and not Secret(h) and type(h) == "number" and h > 0) and h or (known and known.h)
	local saved = narrowOf[bar]
	local w = saved and saved.width
	if not w then
		local okW, gw = pcall(bar.GetWidth, bar)
		w = (okW and not Secret(gw) and type(gw) == "number" and gw > 0) and gw or (known and known.w)
	end
	if not (set and h and w) then
		return
	end
	-- (the reach for this height first: a piece's numbers at this scale)
	local p = set.cast
	local s = h / (p.hole[4] - p.hole[2])
	local arms = (p.hole[1] + p.w - p.hole[3]) * s
	local fill = math.max(w - arms, 20)
	if narrowOf[bar] == nil then
		narrowOf[bar] = { width = w }
	end
	narrowedBars[bar] = true
	bar:SetWidth(fill)
	strip:Ground(true)
	strip:Lay(set, "cast", bar, h, fill)
	-- the spell's icon in the painting's window (its own anchors kept the first time, put back by Widen)
	local icon = bar.Icon
	local x0, y0, x1, y1 = strip:Icon()
	if icon and x0 then
		-- (2.1.106; the user's error, a target's cast: "'for' limit must be a number" -- the icon's anchor count came
		-- back secret) its own anchors read whole or not at all (MelloUI.Safe.Points), else the ones read when the bar
		-- was dressed. With neither the icon stays where the game has it this time: never moved without a way back
		if not narrowOf[bar].icon then
			narrowOf[bar].icon = MelloUI.Safe.Points(icon) or entry.iconPoints
		end
		if narrowOf[bar].icon then
			icon:ClearAllPoints()
			icon:SetPoint("TOPLEFT", bar, "TOPLEFT", x0, -y0)
			icon:SetPoint("BOTTOMRIGHT", bar, "TOPLEFT", x1, -y1)
		end
	end
end

-- the bar dressed in the set: its border and background faded (one rep each), the pieces made (shown on the skin's
-- Activate); laid again after the game's SetLook, on its first show and at a new set
function SetBar.Make(bar, known)
	Replace(bar.Border, { as = "CastBarFX" })
	Replace(bar.Background, { as = "CastBarFX" })
	local layer, sublevel = Kit:BracketLayers(bar)
	-- (2.1.106: the icon's own anchors read now, before any cast holds them secret; nil when they already are)
	local entry = { bar = bar, strip = Kit.Sets.Strip(bar, layer, sublevel), known = known,
		iconPoints = bar.Icon and MelloUI.Safe.Points(bar.Icon) or nil }
	SetBar.list[#SetBar.list + 1] = entry
	local function Again()
		if active then
			Kit:WhenOutOfCombat(function()
				narrowedBars[bar] = nil
				SetBar.Lay(entry)
			end, entry)
		end
	end
	if bar.SetLook then
		hooksecurefunc(bar, "SetLook", Again)
	end
	Perf.HookScript(bar, "OnShow", Again)
	if active then
		Kit:WhenOutOfCombat(function()
			SetBar.Lay(entry)
		end, entry)
	end
end

function SetBar.All()
	for _, entry in ipairs(SetBar.list) do
		SetBar.Lay(entry)
	end
end

local function SkinCastBar(bar, known)
	if not bar or skin.bars[bar] then
		return
	end
	if not (bar.Border and bar.GetStatusBarTexture) then
		return
	end
	skin.bars[bar] = true
	local first = #skin.reps + 1
	-- the frame set's painting round the bar: its Border and Background faded there (SetBar.Make). No kit piece of
	-- the bar's own: its rep false, so the kit's sweep passes the bar by
	if Kit.Sets and Kit.Sets.Data() then
		SetBar.Make(bar, known)
	end
	repOf[bar] = false
	Replace(bar.Flash, { as = "ui-castingbar-full-glow-standard" })
	Replace(bar.DropShadow, { as = "castbar_shadow_embedded" })
	for _, key in ipairs(FX_KEYS) do
		Replace(bar[key], { as = "CastBarFX" })
	end
	-- the effects' animations set alpha through the animation system, past
	-- the fade hook: stopped as soon as the game plays them
	for _, key in ipairs(ANIM_KEYS) do
		local anim = bar[key]
		if anim and anim.Play and not stopHooked[anim] then
			stopHooked[anim] = true
			hooksecurefunc(anim, "Play", function(a)
				if active then
					a:Stop()
				end
			end)
		end
	end
	-- T1: the text box's lower part (from the bar's bottom to the box's
	-- bottom) as the header plate, following the game's show / hide of the box
	if bar.TextBorder then
		local sizer = CreateFrame("Frame", nil, bar)
		sizer:EnableMouse(false)
		sizer:SetPoint("TOPLEFT", bar, "BOTTOMLEFT")
		sizer:SetPoint("BOTTOMRIGHT", bar.TextBorder, "BOTTOMRIGHT")
		local plate = Replace(bar.TextBorder, { as = "ui-castingbar-textbox", rect = sizer,
			fitHeight = known and known.box, fitWidth = known and known.w })
		Follow(plate, bar.TextBorder)
	end
	-- the bar is hidden at load and its regions have no rect until it first
	-- shows: fit this bar's pieces again whenever it shows
	local last = #skin.reps
	Perf.HookScript(bar, "OnShow", function()
		if active then
			Kit:WhenOutOfCombat(function()
				for i = first, last do
					local piece = skin.reps[i]
					if piece and piece.Refit then
						piece:Refit()
					end
				end
			end)
		end
	end)
end

local function Build()
	if not skin then
		skin = { reps = {}, followers = {}, bars = {} }
		-- (2.1.0) a new frame set: the bars in its painting, narrowed again for its reach
		if Kit.Sets then
			Kit.Sets.OnChange(function()
				if active then
					Kit:WhenOutOfCombat(SetBar.All, "Cast bars: the frame set")
				end
			end)
		end
	end
	for key, getter in pairs(BARS) do
		SkinCastBar(getter(), KNOWN[key])
	end
end

local function Activate()
	if active then
		return
	end
	active = true
	Build()
	for _, rep in ipairs(skin.reps) do
		rep:Enable()
	end
	for _, entry in ipairs(skin.followers) do
		entry.rep:SetShown(entry.region:IsShown())
	end
	SetBar.All()   -- (2.1.0: the frame set's pieces)
	Kit:Cover("castbar")
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	for _, rep in ipairs(skin.reps) do
		rep:Disable()
	end
	SetBar.All()   -- (2.1.0: the frame set's pieces put away, the bars' widths back)
	Kit:Uncover("castbar")
end

--------------------------------------------------------------------------------
-- Module lifecycle
--------------------------------------------------------------------------------

-- (2.1.95) the target's own cast bar, built when its row first comes on: dressed then, its pieces on with the skin
MelloUI:On("targetcast", function()
	if not skin then
		return
	end
	local before = #skin.reps
	SkinCastBar(BARS.targetOwn(), KNOWN.targetOwn)
	if active then
		for i = before + 1, #skin.reps do
			skin.reps[i]:Enable()
		end
		Kit:WhenOutOfCombat(SetBar.All, "Cast bars: the frame set")
	end
end, "Cast bars: the target's own bar")

function M:OnEnable(db)
	self.db = db
	if PlayerCastingBarFrame then
		Kit:WhenOutOfCombat(Activate)
	end
end

function M:OnDisable()
	Kit:WhenOutOfCombat(Deactivate)
end

--------------------------------------------------------------------------------
-- /cbdump [player|pet|target|focus|overlay] [frames|reps]: a bar's art
-- (regions by default). Opens the copy window.
--------------------------------------------------------------------------------
SLASH_MELLOCBDUMP1 = "/cbdump"
SlashCmdList.MELLOCBDUMP = function(msg)
	msg = (msg or ""):lower()
	local which, mode = msg:match("^(%a*)%s*(%a*)$")
	if which == "frames" or which == "reps" then
		which, mode = "", which
	end
	local keys = which ~= "" and { which } or { "player", "target" }
	MelloUI:ClearLog()
	for _, key in ipairs(keys) do
		local getter = BARS[key]
		local bar = getter and getter()
		if not bar then
			MelloUI:Print("%s: no such bar (player, pet, target, focus, overlay)", key)
		else
			local ok, w, h = pcall(bar.GetSize, bar)
			MelloUI:Print("== %s (%s) %s x %s  %s L%d %s look=%s", key, bar:GetName() or "?", ok and not Secret(w) and string.format("%.0f", w) or "?",
				ok and not Secret(h) and string.format("%.0f", h) or "?", bar:GetFrameStrata(), bar:GetFrameLevel(), bar:IsShown() and "shown" or "hidden", tostring(bar.look))
			Kit:DumpWindow(bar, skin, mode ~= "" and mode or nil)
		end
	end
	MelloUI:ShowLog("cbdump " .. msg)
end

-- What this module keeps beside the game's frames (hard rule 1: weak-keyed
-- tables, never keys on the frames), for the dumps and the tests: read only
M.kept = { narrowOf = narrowOf, narrowedBars = narrowedBars, stopHooked = stopHooked,
	setBars = SetBar.list }
