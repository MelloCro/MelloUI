--------------------------------------------------------------------------------
-- MelloUI - Action Bar Panel
--
-- The action bars (main bar, the multi bars, stance / pet / possess bars),
-- the micro menu, the bag bar and the experience / reputation / honour bars
-- dressed in the painted kit (Modules/Kit.lua) on the game's own layout.
-- The rule book's fixed looks and the user's picks (kit_raw/actionbar_catalog.png,
-- 2026-09-21: X2 M1, "no custom icons on the micro bar"):
--   R1  every action-style button: the slot rim on its NormalTexture, sized
--       to the bar's pitch so neighbours share a gem, the icon filling the
--       opening, empty slots on stone, the equipped border tinting the rim
--       green; the bar's own frame art lies under the rims and is faded
--   X2  the main bar's gryphon end caps → the rail's orb caps at their height
--   M1  a micro button's plate → the cog plate, the game's glyph on it
--   P1  the status bars' frame → the bracket with the caps outside the bar,
--       the fill behind it on the whole width
-- Bars are re-laid by Edit Mode (UpdateGridLayout): the rims re-size to the
-- new pitch from that post-hook, out of combat. Covers the Dark Mode groups
-- "actionbars", "micromenu", "bagbar" and "statusbars". The UI shade's Action
-- Bars area (0.14.0): the backdrops' outline, the end caps, the status bars'
-- brackets, and the rims where no backdrop covers a bar (below Replace).
-- (onelook stage D4) The backdrops themselves and Hide Page Arrows are the
-- core's (Modules/ActionBars.lua: the switches, the members, the fits, the
-- layout); this skin is their painted dressing (DRESSING: the gems' drawer,
-- Modules/KitBackdrop.lua, in its looks per group, the holders' shade, the
-- micro spacing before each layout and the rims' shade after it).
-- /abdump [bar|micro|bags|xp|icons|backdrops|states] [frames|reps].
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("ActionBarPanel")
local hooksecurefunc, C_Timer = Perf.hooksecurefunc, Perf.C_Timer
local Shared = Perf.Shared or function(_, fn) return fn end
local Kit = MelloUI.Kit
-- the core's action bars (Modules/ActionBars.lua, loaded just before this
-- file): the backdrops and the page arrows, dressed from here
local Bars = MelloUI:GetModule("ActionBars")
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local bracketOf = MelloUI.Kept.bracketOf
local glyphStoneOf = MelloUI.Kept.glyphStoneOf
local pieceNameOf = MelloUI.Kept.pieceNameOf
local repOf = MelloUI.Kept.repOf
local slotStoneOf = MelloUI.Kept.slotStoneOf

-- The looks a group of buttons can take (action bars, micro menu, bag bar;
-- the rims are UI Modifications' Button Border, every window's). No "None"
-- since 0.18.5: each element's backdrop has its own switch (the core's
-- ELEMENTS, Modules/ActionBars.lua).
local BACKDROP_VALUES = {
	-- (2.1.117; the user's pick "HUD A" of docs/plans/hud-trade-oldschool.md) the Character Book's iron rail and
	-- brass caps, on its own stone (KitBackdrop.lua's DrawBook)
	{ value = "book", label = "Book" },
	{ value = "red", label = "Red gems" },
	{ value = "iron", label = "Iron gems" },
}
-- (0.19.8, the border library's stage 3; the user, 2026-10-06: "go with
-- recommended" of MelloUI-BuildData/output/bar_group_border_sketch) and every
-- style of the border library (Modules/KitBorders.lua) but its Backdrop: the
-- red and iron gems are that look here, with their own L joint (DrawLibrary)
for _, look in ipairs(Kit.squareLooks or {}) do
	if look.style ~= "backdrop" then
		BACKDROP_VALUES[#BACKDROP_VALUES + 1] = { value = look.value, label = look.label }
	end
end
local BACKGROUND_VALUES = Kit.buttonLooks.backgrounds

-- The groups (user, 2026-09-23: the action bars first, then "onto the micro
-- bar and bag buttons next"): each its own four choices
local GROUPS = {
	{ id = "bars", title = "Action Bars", keys = { backdrop = "barBackdrop", background = "barBackground", buttonBackground = "buttonBackground" } },
	{ id = "micro", title = "Micro Menu", keys = { backdrop = "microBackdrop", background = "microBackground", buttonBackground = "microButtonBackground" } },
	{ id = "bags", title = "Bag Bar", keys = { backdrop = "bagBackdrop", background = "bagBackground", buttonBackground = "bagButtonBackground" } },
}

-- (the elements that can wear a backdrop, their switches and Hide Page
-- Arrows: the core's since onelook stage D4, Modules/ActionBars.lua)
local defaults = {}
local options = {}
for _, g in ipairs(GROUPS) do
	defaults[g.keys.backdrop] = "book"
	defaults[g.keys.background], defaults[g.keys.buttonBackground] = "stone", "stone"
	if g.id ~= "bars" then
		options[#options + 1] = { type = "subheader", name = g.title }
	end
	local what = g.id == "bars" and "the action bars'" or (g.id == "micro" and "the micro menu's" or "the bag bar's")
	-- (the buttons' rim: UI Modifications' Button Border, every window's)
	options[#options + 1] = { type = "dropdown", key = g.keys.backdrop, name = "Backdrop", values = BACKDROP_VALUES,
		desc = "The border of " .. what .. " backdrop: the Book's iron rail with brass caps (on the Book's stone when the background is Stone), red or iron gems, or a border style. Turn the backdrop on in Bars." }
	options[#options + 1] = { type = "dropdown", key = g.keys.background, name = "Backdrop Background", values = BACKGROUND_VALUES,
		desc = "What shows behind the buttons inside the backdrop." }
	options[#options + 1] = { type = "dropdown", key = g.keys.buttonBackground, name = "Button Background", values = BACKGROUND_VALUES,
		desc = "What an empty button shows." }
end

local M = MelloUI:RegisterModule("ActionBarPanel", {
	title = "Action Bars Kit",
	desc = "The action bars, micro menu, bag bar and experience bars dressed in the painted kit on the game's own layout.",
	window = { label = "Action bars", desc = "The action, stance and pet bars, micro menu, bag bar and experience bars in the painted art.", tab = "HUD" },
	enabledByDefault = true,
	defaults = defaults,
	options = options,
})

local skin = nil
local active = false
local hooked = false
local HookStatusManager   -- (fr-18: below, before Hook)
local SkinCaps            -- (fr-18b: below SkinBar)

local BAR_NAMES = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
	"MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar" }
local BAG_BUTTONS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
	"CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton" }

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret
local Finite = MelloUI.Safe.Finite

-- (fr-18) the game's frame by its global name, or MelloUI's own standing in for it (the status bars, the bag bar and
-- its buttons: MelloUI.OwnBars, Modules/OwnBars.lua)
local function OwnG(name)
	local OB = MelloUI.OwnBars
	local own = OB and OB.Frame(name)
	if own then
		return own
	end
	return _G[name]
end

-- (2.1.49) MelloUI's gamepad bars' buttons (the core's Modules/OwnPadBars.lua: its holder, once built), dressed as the
-- bars are
local function PadBars()
	local OB = MelloUI.OwnBars
	local P = OB and rawget(OB, "Pad")
	local h = type(P) == "table" and rawget(P, "header") or nil
	return type(h) == "table" and type(rawget(h, "actionButtons")) == "table" and h or nil
end

local function Replace(region, opts)
	if not region then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Action bars: no kit piece mapped for %s", tostring(key))
		end
		return nil
	end
	skin.reps[#skin.reps + 1] = rep
	if active then
		rep:Enable()
	end
	return rep
end

--------------------------------------------------------------------------------
-- The shade (0.14.0: the whole UI's soft shade, Modules/KitShade.lua, the
-- Action Bars area). What stands against the world casts it: each backdrop's
-- rails and gems (each piece its own part of the nine's shadow, ShadePiece),
-- the end caps, the status bars' brackets, and where no backdrop covers a
-- bar (its backdrop off, a bar standing apart) its buttons' rims. A
-- group's shadows lie on its shade frame: BACKGROUND strata, kept there (the
-- game lifts the bars to TOOLTIP while a spell is dragged), level 0 whatever
-- its bar's, under the end caps and every backdrop (the status bars' too: no
-- shadow of this area falls on another bar's art). Rims' shadows lie on a
-- frame of the bar's own like it, shown only while no backdrop covers the
-- bar. Made as the parts are dressed (the bars show from the login), the
-- rims' the first time they are wanted (a bar shown only in a fight: while
-- it is hidden), never in a fight: a layout there runs again after it.
--------------------------------------------------------------------------------

local SHADE_AREA = "actionbars"
-- (level: KitShade lays the shade frame at the root's level plus this, never
-- under 0: so at 0, whatever the bar's level)
local SHADE_OPTS = { strata = "BACKGROUND", level = -10000 }
local CAP_OPTS = { drawn = true }   -- the end caps: drawn to the gryphon's height, not at their kitScale

-- the roots whose shade frame draws shadows (a group's anchor bar, the bar
-- with the end caps, a status bar's container): kept at level 0. `anchor`: a
-- frame of ours the shade frame lies on (the backdrop, a cap's holder, the
-- trough's holder), read when the root's element is made (its first call):
-- never the bar itself, an Edit Mode system
local shadeRoots = {}
local function Shade(root, drawsHere, anchor)
	if drawsHere then
		shadeRoots[root] = true
	end
	SHADE_OPTS.anchor = anchor
	local el = Kit:ShadeElement(root, SHADE_AREA, SHADE_OPTS)
	SHADE_OPTS.anchor = nil
	return el
end

-- a shade frame of ours at level 0 and kept there (a frame the game
-- re-levels takes its children's levels along; fixed where the client can)
local function KeepLow(f)
	if f:GetFrameLevel() ~= 0 then
		f:SetFrameLevel(0)
	end
	if not f.melloLevelFixed and f.SetFixedFrameLevel then
		f.melloLevelFixed = true
		f:SetFixedFrameLevel(true)
	end
end

-- every shade frame that draws shadows back at level 0, after a layout (one
-- made here with its first shadow: never while the area is off, and only out
-- of combat, a bar being protected). One the shade makes as the area is
-- switched on lies at level 0 already, fixed there from the next layout.
local function KeepShadesLow()
	if not Kit:ShadeOn(SHADE_AREA) or InCombatLockdown() then
		return
	end
	for root in pairs(shadeRoots) do
		KeepLow(Shade(root):Host())
	end
end

-- [root] = true while a shown backdrop covers that element (every member of
-- a drawn backdrop): the core's, filled by each layout (Modules/ActionBars.lua)
local covered = Bars.kept.covered

-- A rim drawn at another size than its partner was made at (a micro
-- button's, sized to the bag slots; an action button's at Edit Mode's new
-- Icon Size or Padding): its shadow reaches as far (UI units per painted px;
-- the fit reads its button's scale against the rim frame's again)
local function RimRefit(rep)
	local rim = rep and rep.object
	if not (rim and rim.kitShadow and pieceNameOf[rim]) then
		return
	end
	local w = MelloUI.Safe.Call(rim, "GetWidth")
	local pw = Kit:Size(pieceNameOf[rim], 1)
	if type(w) == "number" and w > 0 and pw and pw > 0 then
		Kit:ShadowFit(rim, w / pw)
	end
end

-- A bar Edit Mode shows only in a fight (Bar Visible: In Combat): hidden at
-- every layout, which all run out of combat, so its rims are shaded while it
-- is hidden (any other hidden bar -- the unused ones, the pet bar with no
-- pet -- the first time it shows)
local function ShowsInCombat(bar)
	local v = bar.visibility
	return not Secret(v) and v == "InCombat"
end

-- A bar's (the micro menu's, the bag bar's) rims as its outline: their
-- shadows on a frame of the bar's own at BACKGROUND level 0, shown while no
-- backdrop covers it (and hidden with the bar, its child); made the first
-- time the bar is shown or wanted in a fight, out of combat (a bar can be
-- protected: a layout in a fight is run again after it, the core's Layout), its
-- rims' partners with it
local function ShadeRims(root, buttons)
	local rs = skin.rims[root]
	if not (active and not covered[root] and #buttons > 0) then
		if rs then
			rs.host:Hide()
		end
		return
	end
	if not rs then
		if InCombatLockdown() or not (root:IsShown() or ShowsInCombat(root)) then
			return
		end
		local host = CreateFrame("Frame", nil, root)
		host.ignoreInLayout = true   -- (never part of the bar's size: see NewFrame)
		host:EnableMouse(false)
		host:SetFrameStrata("BACKGROUND")
		if host.SetFixedFrameStrata then
			host:SetFixedFrameStrata(true)
		end
		-- (on the first button's rim, never on the bar, an Edit Mode system;
		-- only its level counts: the partners lie on their rims)
		local first = buttons[1]
		local firstRep = repOf[first]
		local at = firstRep and rawget(firstRep, "object")
		host:SetAllPoints((type(at) == "table" and at.GetObjectType) and at or first)
		rs = { host = host, opts = { host = host, drawn = true } }
		skin.rims[root] = rs
		local el = Shade(root, nil, host)
		for _, button in ipairs(buttons) do
			if repOf[button] then
				el:Add(repOf[button], rs.opts)
			end
		end
	end
	KeepLow(rs.host)
	rs.host:Show()
end

--------------------------------------------------------------------------------
-- Action bars
--------------------------------------------------------------------------------

-- The bar's button pitch { x, y }: the first button's size plus the bar's
-- padding (Edit Mode's), secret-safe.
local function BarPitch(bar, button)
	local ok, w, h = pcall(button.GetSize, button)
	if not ok or Secret(w) or Secret(h) or not (w and w > 0 and h and h > 0) then
		return nil
	end
	local pad = tonumber(bar.buttonPadding) or 0
	if Secret(pad) then
		pad = 0
	end
	return { w + pad, h + pad }
end

local BarButtons = Bars.BarButtons   -- (a bar's buttons: the core's one reader)

local function RefitBar(bar)
	local entry = skin.bars[bar]
	if not (active and entry) then
		return
	end
	local first = entry.buttons[1]
	local pitch = first and BarPitch(bar, first)
	if pitch then
		for _, button in ipairs(entry.buttons) do
			local rep = repOf[button]
			if rep and rep.SetPitch then
				rep:SetPitch(pitch[1], pitch[2])
				RimRefit(rep)   -- (a shaded rim's shadow at its new size and its button's scale)
			end
		end
	end
end

-- (Bar / Button Background -> the tile behind the buttons or in an empty
-- button: Kit.buttonLooks.backgroundPiece, read where it is drawn --
-- Modules/KitBackdrop.lua and Kit:SetButtonBackground)

local GROUP = {}          -- id -> group
local KEY_GROUP = {}      -- setting key -> group, role
for _, g in ipairs(GROUPS) do
	GROUP[g.id] = g
	for role, key in pairs(g.keys) do
		KEY_GROUP[key] = { group = g, role = role }
	end
end

local function Setting(g, role)
	return M.db and M.db[g.keys[role]]
end

-- A group's skinned buttons (registered as they are skinned)
local function GroupButtons(g)
	return skin and skin.groups[g.id] and skin.groups[g.id].buttons or {}
end

-- Button Background: the texture in a button's opening where it shows no
-- icon (the stone by default), swapped on every button of the group at once
-- (Kit:SetButtonBackground)
-- (2.1.117) The action bars' buttons in the Book's slot as ChatGPT painted it (Kit:BookSlot, Modules/KitBookBar.lua)
-- while the bars' Backdrop is the Book's: the painted edge in the rim's place, and the painted ground in the empty
-- slot while Button Background is Stone (another value keeps the player's pick).
-- With them the button's texts in the Design Standard's roles (docs/DESIGN-STANDARD.md, the action bars' rows: the
-- key Noto Sans SemiBold 10, a count Bold 11, a macro's name Regular 10; outlined, as texts over a picture are) --
-- on the template's own font objects again when the slots go.
local BOOK_TEXTS = { { "HotKey", "ActionBarKeybind", "NumberFontNormalSmallGray" }, { "Count", "ActionBarStackCount", "NumberFontNormal" },
	{ "Name", "ActionBarMacroName", "GameFontHighlightSmallOutline" } }
local bookTyped = setmetatable({}, { __mode = "k" })   -- [button] = true: its texts wear the roles

local function TypeBookTexts(button, on)
	local Design = MelloUI.Design
	on = (on and Design and Design:Ready()) and true or false
	if (bookTyped[button] or false) == on then
		return
	end
	bookTyped[button] = on or nil
	for _, t in ipairs(BOOK_TEXTS) do
		local fs = button[t[1]]
		if type(fs) == "table" and fs.SetFontObject then
			if on then
				Design:Type(fs, t[2], "OUTLINE")
			else
				fs:SetFontObject(t[3])
			end
		end
	end
end

local function ApplyBookSlots()
	if not (skin and Kit.BookSlot) then
		return
	end
	local g = GROUP.bars
	local on = (active and Setting(g, "backdrop") == "book") or false
	local background = Setting(g, "buttonBackground") or "stone"
	for _, button in ipairs(GroupButtons(g)) do
		if Kit:BookSlot(button, on, background) then
			TypeBookTexts(button, on)
		end
	end
end

local function ApplyButtonBackground(g, value)
	if not skin then
		return
	end
	for _, button in ipairs(GroupButtons(g)) do
		Kit:SetButtonBackground(button, value)
	end
	if g.id == "bars" then
		ApplyBookSlots()   -- (the painted ground stands for the stone)
	end
end

local function AddToGroup(id, button)
	local list = skin.groups[id].buttons
	list[#list + 1] = button
end

local function SkinBar(bar)
	if not bar or skin.bars[bar] then
		return
	end
	local buttons = BarButtons(bar)
	if #buttons == 0 then
		return
	end
	skin.bars[bar] = { buttons = buttons }
	local pitch = BarPitch(bar, buttons[1])
	-- the thin rim on each button, in the look every window's Button Border
	-- names (UI Modifications)
	for _, button in ipairs(buttons) do
		Kit:SkinActionButton(button, Replace, pitch, { as = Kit:ButtonRimRule() })
		AddToGroup("bars", button)
	end
	if active then
		ApplyBookSlots()   -- (a bar skinned after the look came on)
	end
	if bar.UpdateGridLayout then
		hooksecurefunc(bar, "UpdateGridLayout", function()
			Kit:WhenOutOfCombat(function() RefitBar(bar) end)
		end)
	end
	-- the bar's own art (the main bar's frame, the gryphons, the page arrows,
	-- the pooled dividers between its buttons)
	if bar.BorderArt then
		Replace(bar.BorderArt, { as = "UI-HUD-ActionBar-Frame" })
	end
	local function FadeDividers()
		for _, key in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do
			local pool = bar[key]
			if pool then
				for divider in pool:EnumerateActive() do
					if repOf[divider] == nil then
						repOf[divider] = true
						for _, region in ipairs({ divider:GetRegions() }) do
							if region:GetObjectType() == "Texture" then
								Replace(region, { as = Kit:ArtKey(region) })
							end
						end
					end
				end
			end
		end
	end
	if bar.UpdateDividers then
		hooksecurefunc(bar, "UpdateDividers", function()
			if active then
				Kit:WhenOutOfCombat(FadeDividers)
			end
		end)
	end
	FadeDividers()
	SkinCaps(bar)
	-- the page arrows' art (hidden or shown: the core's Hide Page Arrows)
	local page = bar.ActionBarPageNumber
	if page then
		for key, art in pairs({ UpButton = "ui-hud-actionbar-pageuparrow-up", DownButton = "ui-hud-actionbar-pagedownarrow-up" }) do
			local button = page[key]
			if button and button.GetNormalTexture and button:GetNormalTexture() then
				Replace(button:GetNormalTexture(), { as = art, button = button,
					alsoFade = { button:GetPushedTexture(), button:GetHighlightTexture(), button:GetDisabledTexture() } })
			end
		end
	end
end

-- the end caps: on holders at the BACKGROUND strata (under every bar and
-- the status bars, whatever their strata and level — user, 2026-09-21:
-- the caps behind all the bars), following the caps' rects and the
-- EndCaps frame's show / hide (Edit Mode's 'hide bar art'). (fr-18b) Once a bar;
-- the game's own caps while MelloUI's own Action Bar 1 stands in (they are
-- Edit Mode systems of their own inside the game's bar, which keeps them).
-- (fr-18c, the sim proof: the orbs stayed while MelloUI's Action Bar 1 faded)
-- While MelloUI's own Action Bar 1 stands in, the game's end caps take its
-- alpha (its fade, Bar Visible, its art: Modules/OwnActionBars.lua) and say
-- so on the bus ('ownbars:caps'); the holders and their shadows -- frames of
-- ours on the game's bar -- take that alpha with them
function SkinCaps(bar)
	if not bar or skin.capsOf[bar] then
		return
	end
	skin.capsOf[bar] = true
	do
		local caps = bar.EndCaps
		if not caps then
			return
		end
		local reps = {}   -- { rep, cap }
		local left, right = caps.LeftEndCap, caps.RightEndCap
		if left and left.Texture then
			local rep = Replace(left.Texture, { as = "ui-hud-actionbar-gryphon-left", parent = bar, level = 0, strata = "BACKGROUND" })
			if rep then
				reps[#reps + 1] = { rep = rep, cap = left }
			end
		end
		if right and right.Texture then
			local rep = Replace(right.Texture, { as = "ui-hud-actionbar-gryphon-right", parent = bar, level = 0, strata = "BACKGROUND" })
			if rep then
				reps[#reps + 1] = { rep = rep, cap = right }
			end
		end
		-- each orb shows only while its gryphon would: the EndCaps frame, the
		-- cap frame itself AND its texture (player report, 2026-09-23: "the
		-- new gryphons Icons dont want to Hide in edit mode" -- Edit Mode's
		-- Hide Bar Art did not only hide the EndCaps frame, so the orbs,
		-- which followed that frame alone, stayed)
		local function Wanted(cap)
			if not caps:IsShown() then
				return false
			end
			if cap.IsShown and not cap:IsShown() then
				return false
			end
			if cap.Texture and cap.Texture.IsShown and not cap.Texture:IsShown() then
				return false
			end
			return true
		end
		local function Sync()
			if active then
				for _, entry in ipairs(reps) do
					entry.rep:SetShown(Wanted(entry.cap))
				end
			end
		end
		local function Watch(obj)
			if obj then
				for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
					if type(obj[method]) == "function" then
						hooksecurefunc(obj, method, Sync)
					end
				end
			end
		end
		Watch(caps)
		for _, entry in ipairs(reps) do
			Watch(entry.cap)
			Watch(entry.cap.Texture)
		end
		-- (the bar's own updates of its art -- Edit Mode's Hide Bar Art applied, UpdateEndCaps -- end in the EndCaps
		-- frame's SetShown, watched above. (fr-18c, the sim proof) No hook on the bar itself: two keys on the game's
		-- Action Bar 1 while MelloUI's own stands in for it)
		skin.capSync[#skin.capSync + 1] = Sync
		-- the caps stand against the world at the bar's ends: their shadows
		-- on the bar's shade frame, under them and the backdrop
		local el = Shade(bar, true, reps[1] and rawget(reps[1].rep, "object"))
		for _, entry in ipairs(reps) do
			el:Add(entry.rep, CAP_OPTS)
		end
		-- (fr-18c) the end caps' alpha while MelloUI's own Action Bar 1 stands in: the orbs and their shadows with it
		MelloUI:On("ownbars:caps", function(alpha)
			alpha = tonumber(alpha) or 1
			for _, entry in ipairs(reps) do
				local object = rawget(entry.rep, "object")
				if object and object.SetAlpha then
					object:SetAlpha(alpha)
				end
			end
			el:SetAlpha(alpha)
		end, "Oldschool: the gryphon orbs with the end caps")
	end
end

--------------------------------------------------------------------------------
-- The backdrops' painted dressing (user, 2026-09-23, sketched on the bars:
-- "make a backdrop border behind the action bar ... the whole action bar
-- only has 4 gems and they are on the backdrop ... a concrete texture which
-- stands behind the actionbar buttons"). The backdrops themselves -- each
-- element's switch, the groups, the status bars' fit, the holders and the
-- layout -- are the core's since onelook stage D4 (Modules/ActionBars.lua);
-- with the skin on, the core draws them through the gems' drawer
-- (Modules/KitBackdrop.lua: the nine's rails along each side, a gem on each
-- outer corner, the L joint in each inner one, the background through the
-- whole shape from the screen's origin) in each group's looks picked here,
-- its rails' and gems' shadows on the leader's shade frame (DRESSING).
--------------------------------------------------------------------------------

-- Backdrop -> the border piece: the slot rim with heavier top and bottom rails
-- (Tools/build_kit.py heavy_frame), its gems red or iron (one geometry)
local FRAME_PIECES = { red = "deco/barframe_red", iron = "deco/barframe_iron" }
local FRAME_PIECE = FRAME_PIECES.red

-- The choices as the Configurator shows them, in its picture rows too
-- (label, and the piece a preview is drawn with)
M.choices = {
	barBackdrop = {
		{ value = "book", label = "Book", file = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Hud\\bar_preview" },
		{ value = "red", label = "Red gems", piece = FRAME_PIECES.red },
		{ value = "iron", label = "Iron gems", piece = FRAME_PIECES.iron },
	},
	barBackground = BACKGROUND_VALUES,
}
-- (0.19.8: the border library's styles, drawn as the library draws them, Kit:BorderPicture)
for _, look in ipairs(Kit.squareLooks or {}) do
	if look.style ~= "backdrop" then
		local c = M.choices.barBackdrop
		c[#c + 1] = { value = look.value, label = look.label, style = look.style, piece = look.piece }
	end
end
-- the buttons' own backing: the same textures
M.choices.buttonBackground = M.choices.barBackground
-- The look a group's backdrop takes (Kit:DrawBackdrop's gems' frame or
-- border library style, and its background), for the core's drawer: one
-- table per group, made at load and filled again each time it is asked
local LOOK = {}
for _, g in ipairs(GROUPS) do
	LOOK[g.id] = {}
end
local function LookOf(id)
	local g = GROUP[id] or GROUP.bars
	local look = LOOK[g.id]
	-- (the gems' frame, or a border library style: its outline the frame's
	-- all the same, DrawLibrary)
	local value = Setting(g, "backdrop")
	look.piece = FRAME_PIECES[value] or FRAME_PIECE
	look.styleId = not FRAME_PIECES[value] and value or nil   -- (2.1.117: "book" too, KitBackdrop.lua's DrawBook)
	look.background = Setting(g, "background") or "stone"
	return look
end

-- a frame the game protects (the micro menu and its container in a fight:
-- the spacing waits for the fight's end)
local function Protected(f)
	local ok, v = pcall(f.IsProtected, f)
	return ok and not Secret(v) and v and true or false
end

--------------------------------------------------------------------------------
-- The micro menu matched to the bag bar (user, 2026-09-23: "make the microbar
-- buttons match the bag button slots in size and have the same distance to
-- borders as the Bag buttons are"): each micro rim is the bag slots' size and
-- the buttons are spaced as the bag slots are. Both measured without their
-- Edit Mode Size, so at the same Size the two bars match.
-- Never through the game's own layout (hard rule 1, 0.19.8): its padding
-- (childXPadding -5: 32 px buttons 27 apart) stays the game's and its Layout
-- is never run from here (set and run from here, it laid the menu out
-- tainted, as Cooldown Tweaks' RefreshLayout tainted the Cooldown Manager).
-- The game lays the menu out with its padding; a post-hook on its Layout
-- moves each button by its column and row to our pitch and sizes the menu to
-- them, before MicroMenuContainer:Layout reads that size. The game's points
-- and size, kept in tables of ours, go back when the reskin goes off.
--------------------------------------------------------------------------------

local microPad = nil   -- { x, y }: our padding, while the reskin spaces the menu
local microPlaced = setmetatable({}, { __mode = "k" })   -- [button] = { x, y, gameX, gameY }: its offsets as set here, and as the game laid them
local microSized = nil   -- { w, h, gameW, gameH }: the menu's size as set here, and as the game laid it
local microLaid = nil    -- the game's last full layout of the menu (its oldGridSettings table: read, never written)
local MICRO_KEY = "Action bars: micro spacing"   -- (Kit:WhenOutOfCombat's key)

-- The bag slots' size and the gap between them, in the bag bar's own units
-- (Edit Mode Size 100 %)
local function BagMetrics()
	local bar = OwnG("BagsBar")
	if not (bar and bar:IsShown()) then
		return nil
	end
	local size, lefts, tops = nil, {}, {}
	for _, name in ipairs(BAG_BUTTONS) do
		local b = OwnG(name)
		if b and b:IsShown() and repOf[b] then
			local ok, w, l, t = pcall(function() return b:GetWidth(), b:GetLeft(), b:GetTop() end)
			if ok and w and l and t and not (Secret(w) or Secret(l) or Secret(t)) and w > 0 then
				if name == "MainMenuBarBackpackButton" or not size then
					size = w
				end
				lefts[#lefts + 1], tops[#tops + 1] = l, t
			end
		end
	end
	if not size then
		return nil
	end
	local function Pitch(list)
		table.sort(list)
		local best
		for i = 2, #list do
			local d = list[i] - list[i - 1]
			if d > 1 and (not best or d < best) then
				best = d
			end
		end
		return best
	end
	local pitch = Pitch(lefts) or Pitch(tops) or size
	-- already at Size 100 %: a button's width and its neighbours' distance
	-- are read in the bar's own units, which its Edit Mode scale does not
	-- change (multiplied by that scale they made the micro menu grow with
	-- the bag bar -- user, 2026-09-23: "when i scale the bags, the micromenu
	-- also scaled with it")
	return size, math.max(0, pitch - size)
end

local function Near(a, b)
	return a ~= nil and b ~= nil and math.abs(a - b) < 0.01
end

-- An offset the game laid at its pitch (the button's size and its padding),
-- at ours: the same column (row) counted from the menu's corner; and that count
local function Respace(offset, size, gamePad, pad)
	local pitch = size + gamePad
	if pitch <= 0 then
		return offset, 0
	end
	local n = math.floor(math.abs(offset) / pitch + 0.5)
	return (offset < 0 and -n or n) * (size + pad), n
end

-- The container sized to the menu as MicroMenuContainerMixin:Layout sizes it
-- (the menu's size times its scale), and only while the menu is its child
local function FitMicroContainer(menu, w, h)
	local container = MicroMenuContainer
	if not container or menu:GetParent() ~= container then
		return
	end
	local scale = Finite(MelloUI.Safe.Call(menu, "GetScale")) or 1
	local cw, ch = math.max(w * scale, 1), math.max(h * scale, 1)
	local ok, ow, oh = pcall(container.GetSize, container)
	if not (ok and Near(Finite(ow), cw) and Near(Finite(oh), ch)) then
		container:SetSize(cw, ch)
	end
end

-- The menu's shown buttons (its children, as varargs: no table per pass) at
-- the pitch of `px`, `py` from the game's (`gx`, `gy`): the furthest column
-- and row, and whether any button moved. `relaid`: every point is the game's
local function SpaceButtons(gx, gy, px, py, relaid, ...)
	local cols, rows, wrote = 0, 0, false
	for i = 1, select("#", ...) do
		local button = select(i, ...)
		if button.layoutIndex and button:IsShown() then
			local ok, point, rel, relPoint, x, y = pcall(button.GetPoint, button, 1)
			x, y = ok and Finite(x), ok and Finite(y)
			local okS, w, h = pcall(button.GetSize, button)
			w, h = okS and Finite(w), okS and Finite(h)
			if x and y and w and h and point and not (Secret(point) or Secret(rel) or Secret(relPoint)) then
				local done = microPlaced[button]
				local ax, ay = x, y   -- (the game's offsets: where it stands, unless put there from here)
				if done and not relaid and Near(done[1], x) and Near(done[2], y) then
					ax, ay = done[3], done[4]
				end
				local tx, col = Respace(ax, w, gx, px)
				local ty, row = Respace(ay, h, gy, py)
				cols, rows = math.max(cols, col), math.max(rows, row)
				if not (Near(tx, x) and Near(ty, y)) then
					button:SetPoint(point, rel, relPoint, tx, ty)
					wrote = true
				end
				if microPad then
					done = done or {}
					done[1], done[2], done[3], done[4] = tx, ty, ax, ay
					microPlaced[button] = done
				end
			end
		end
	end
	return cols, rows, wrote
end

-- Every shown button of the menu at our pitch (none set: back at the
-- game's), the menu sized to them; only what differs is written. A full
-- layout by the game since the last pass (a new oldGridSettings) left every
-- point the game's; else a button still where it was put here has its game
-- offsets in microPlaced. `fit`: the container sized too, for a pass outside
-- the game's layout (in it, MicroMenuContainer:Layout reads the menu's size
-- right after the hook). True when it wrote anything.
local SpaceMicroLater
local function SpaceMicro(fit)
	local menu = MicroMenu
	if not (menu and (microPad or microSized)) then
		return false
	end
	-- (a protected one in a fight: after it. The container is in the main
	-- bar's anchors: Camelot's MAIN_ACTION_BAR_RELATIVE_TO)
	if InCombatLockdown() and (Protected(menu) or (fit and MicroMenuContainer and Protected(MicroMenuContainer))) then
		Kit:WhenOutOfCombat(SpaceMicroLater, MICRO_KEY)
		return false
	end
	local gx, gy = Finite(menu.childXPadding) or 0, Finite(menu.childYPadding) or 0   -- (the game's own)
	local px, py = gx, gy
	if microPad then
		px, py = microPad[1], microPad[2]
	end
	local laid = menu.oldGridSettings
	local relaid = laid ~= nil and laid ~= microLaid
	microLaid = laid
	local cols, rows, wrote = SpaceButtons(gx, gy, px, py, relaid, menu:GetChildren())
	local ok, mw, mh = pcall(menu.GetSize, menu)
	mw, mh = ok and Finite(mw), ok and Finite(mh)
	if mw and mh then
		local done = microSized
		local gw, gh = mw, mh
		if done and not relaid and Near(done[1], mw) and Near(done[2], mh) then
			gw, gh = done[3], done[4]
		end
		-- (the game's size is its buttons' extent: each column and row further at our pitch)
		local tw, th = gw + cols * (px - gx), gh + rows * (py - gy)
		if not (Near(tw, mw) and Near(th, mh)) then
			menu:SetSize(tw, th)
			wrote = true
		end
		if microPad then
			done = done or {}
			done[1], done[2], done[3], done[4] = tw, th, gw, gh
			microSized = done
		end
		if fit then
			FitMicroContainer(menu, tw, th)
		end
	end
	if not microPad then
		wipe(microPlaced)
		microSized = nil
	end
	return wrote
end
SpaceMicroLater = function()
	SpaceMicro(true)
end

-- After each of the game's own layouts of the menu (Edit Mode, a button
-- shown or hidden, the vehicle bar's override): the spacing again. Counted
-- (MelloUI.Perf.WriteBack): laid on a change, never per frame
local OnMicroLayout = Shared("Layout on the micro menu (its spacing)", function()
	if SpaceMicro(false) then
		MelloUI.Perf.WriteBack("ActionBarPanel: the micro menu's spacing")
	end
end)

local function MatchMicroToBags()
	local menu = MicroMenu
	if not (active and skin and skin.micro and menu) then
		return
	end
	local size, gap = BagMetrics()
	if not size then
		return
	end
	-- in the micro menu's units at its Size 100 % (MicroMenu:UpdateScale:
	-- normalScale = Edit Mode Size, times the game rule's feature scale,
	-- which the micro buttons keep)
	local normal = menu.normalScale and menu.normalScale > 0 and menu.normalScale or 1
	local feature = menu:GetScale() / normal
	if not feature or feature <= 0 then
		feature = 1
	end
	local S, G = size / feature, gap / feature
	local bw, bh
	for _, button in ipairs(GroupButtons(GROUP.micro)) do
		local rep = repOf[button]
		if rep and rep.SetPitch then
			rep:SetPitch(S, S)
			RimRefit(rep)   -- (a shaded rim's shadow reaches as far at its new size)
		end
		if not bw then
			local ok, w, h = pcall(button.GetSize, button)
			if ok and w and h and not (Secret(w) or Secret(h)) then
				bw, bh = w, h
			end
		end
	end
	if not bw then
		return
	end
	local px, py = S + G - bw, S + G - bh
	if microPad and Near(microPad[1], px) and Near(microPad[2], py) then
		return
	end
	microPad = microPad or {}
	microPad[1], microPad[2] = px, py
	Kit:WhenOutOfCombat(SpaceMicroLater, MICRO_KEY)
end

-- The game's spacing back (the reskin off): its points and size, where the
-- buttons and the menu still stand as they were put here
local function RestoreMicroSpacing()
	if not microPad then
		return
	end
	microPad = nil
	Kit:WhenOutOfCombat(SpaceMicroLater, MICRO_KEY)
end

-- Every bar's rims shaded or not (ShadeRims): after a layout, which says
-- what the backdrops cover
local RIM_GROUPS = { "micro", "bags" }   -- (the action bars: each bar its own)
local function SyncRims()
	for bar, entry in pairs(skin.bars) do
		ShadeRims(bar, entry.buttons)
	end
	for _, id in ipairs(RIM_GROUPS) do
		local root = Bars.Anchor(id)
		if root and skin[id] then
			ShadeRims(root, GroupButtons(GROUP[id]))
		end
	end
end

-- the rims' shade put away (the skin off)
local function HideRims()
	if not skin then
		return
	end
	for _, rs in pairs(skin.rims) do
		rs.host:Hide()
	end
end

-- a backdrop's holder (the core's): its rails' and gems' shadows on the
-- root's shade frame, the bars' area (made once per holder)
local function ShadeHolder(f, root)
	if not f.shade then
		f.shade = Shade(root, true, f)
	end
end

-- behind each of the core's layouts: every bar's rims shaded where no
-- backdrop covers it, the shade frames back at level 0
local function AfterLayout()
	SyncRims()
	KeepShadesLow()
end

-- The skin's dressing of the core's backdrops (Modules/ActionBars.lua,
-- M.SetDressing): the gems' drawer in each group's looks, the holders'
-- shade, the micro menu matched to the bag bar before the measure, the rims'
-- shade after the drawing. Made once at load.
-- (2.1.107; the user: "the edge of the artwork should match the width of the action bars") how far a status bar's
-- bracket reaches past its container either side -- its caps' arms, in the container's units -- for the core's fit of
-- the bar to the action bars beside it (Modules/ActionBars.lua, M.StatusReach); nil while no bracket is on it
local function StatusReach(container)
	local rep = skin and skin.statusRep and skin.statusRep[container]
	if rep and rep.GetArms then
		return rep:GetArms()
	end
	return nil
end

local DRESSING = { drawer = "gems", Look = LookOf, Holder = ShadeHolder, Before = MatchMicroToBags, After = AfterLayout,
	StatusReach = StatusReach }

-- A micro button's glyph follow-ups while it cannot be seen (Tweaks' Hide
-- Micro Menu parks the menu under a hidden frame, where IsShown() stays
-- true): the game keeps re-setting the buttons' state atlases (every
-- QUEST_LOG_UPDATE runs UpdateMicroButtons: SetNormal / SetPushed ->
-- SetHighlightAtlas on each), and re-anchoring invisible textures was all
-- that did (the 2026-09-24 review). [button] = its refit, run once when the
-- button shows again (its OnShow: the menu moved back for Edit Mode or the
-- option off; Edit Mode's opening as well, a frame later).
local microStale = setmetatable({}, { __mode = "k" })

local RefitStaleMicro = Shared("OnShow on micro buttons", function(button)
	local refit = microStale[button]
	if refit then
		microStale[button] = nil
		refit()
	end
end, "script")

local function RefitStaleMicros()
	for button, refit in pairs(microStale) do
		if button:IsVisible() then
			microStale[button] = nil
			refit()
		end
	end
end

-- A micro button's window open, a bag slot's bag open: their active state
-- (0.15.0, the active look on every button that can be active). Neither has
-- a checked flag: the game shows a region of the button while it is (a micro
-- button's PushedBackground, SetPushed / SetNormal, the button's state set
-- first; a bag slot's SlotHighlightTexture, UpdateBagButtonHighlight: the
-- bag slots are item buttons, no check buttons), so the rim reads that
-- region and its own Show / Hide read the rim again. [region] = the rim's rep.
local openRep = setmetatable({}, { __mode = "k" })

local Open_OnShown = Shared("Show / Hide on a micro button's pushed background or a bag slot's highlight", function(region)
	local rep = openRep[region]
	if rep and active then
		rep:SetState()
	end
end)

-- the rim's checked() for the region (nil: the button has none)
local function OpenReader(region)
	if not (region and region.IsShown) then
		return nil
	end
	return function()
		return region:IsShown() and true or false
	end
end

-- ... and the rim read again as the game shows or hides it
local function FollowOpen(region, rep)
	if region and region.Show and openRep[region] == nil then
		openRep[region] = rep
		hooksecurefunc(region, "Show", Open_OnShown)
		hooksecurefunc(region, "Hide", Open_OnShown)
		hooksecurefunc(region, "SetShown", Open_OnShown)
	end
end

local function SkinMicroMenu()
	local menu = MicroMenu
	if not menu or skin.micro then
		return
	end
	skin.micro = true
	if menu.BorderArt then
		Replace(menu.BorderArt, { as = "UI-HUD-ActionBar-Frame" })
	end
	if menu.BackgroundArt then
		Replace(menu.BackgroundArt, { as = "MicroMenuBackgroundArt" })
	end
	-- every button in a SQUARE thin rim a little inside the bar's PITCH (the
	-- distance between neighbouring buttons: the game's plates overlap, 32 px
	-- wide buttons 27 px apart); the gems on the backdrop round the bar (user,
	-- 2026-09-23: the micro bar like the action bars); the game's glyph
	-- fitted inside
	local shown = {}
	for _, button in ipairs({ menu:GetChildren() }) do
		if button.Background and button:IsShown() then
			local okL, left = pcall(button.GetLeft, button)
			if okL and left and not Secret(left) then
				shown[#shown + 1] = left
			end
		end
	end
	table.sort(shown)
	local spacing = nil
	for i = 2, #shown do
		local d = shown[i] - shown[i - 1]
		if d > 1 and (not spacing or d < spacing) then
			spacing = d   -- the smallest gap between neighbours: the pitch
		end
	end
	for _, button in ipairs({ menu:GetChildren() }) do
		if button.Background and repOf[button] == nil then
			local ok, w = pcall(button.GetSize, button)
			local step = spacing or ((ok and not Secret(w) and w and w > 0) and w or nil)
			local pitch = step and { step * 0.94, step * 0.94 } or nil   -- until MatchMicroToBags sizes it
			-- the glyph (the normal texture) fitted into the rim's opening the
			-- way an action button's icon is (user, 2026-09-22: "they don't
			-- fit"); its other states and the character button's portrait
			-- follow it
			local glyph = button.GetNormalTexture and button:GetNormalTexture() or nil
			-- the character button has no atlas glyph: its portrait is the
			-- icon fitted into the opening (user, 2026-09-22: the stone for
			-- it too)
			local isPortrait = false
			if not glyph and button.Portrait then
				glyph, isPortrait = button.Portrait, true
			end
			-- the character button's portrait shadow art (atlas-sized, centred)
			-- would show outside the rim: faded with the plate
			local rep = Replace(button.Background, { as = "MicroButtonRim", button = button, rect = button,
				pitch = pitch, icon = glyph, checked = OpenReader(button.PushedBackground),
				alsoFade = { button.PushedBackground, button.Shadow, button.PushedShadow } })
			repOf[button] = rep or false
			if rep then
				AddToGroup("micro", button)
				Kit:RegisterButtonRim(button)
				-- its window opened or closed: the active look follows
				FollowOpen(button.PushedBackground, rep)
			end
			if rep and glyph then
				-- the state textures that follow the glyph, and which atlas
				-- setter moves each
				local others, states = {}, {}
				for _, entry in ipairs({
					{ "SetPushedAtlas", button.GetPushedTexture and button:GetPushedTexture() },
					{ "SetHighlightAtlas", button.GetHighlightTexture and button:GetHighlightTexture() },
					{ "SetDisabledAtlas", button.GetDisabledTexture and button:GetDisabledTexture() },
					{ "portrait", (not isPortrait) and button.Portrait or nil },
				}) do
					local tex = entry[2]
					if tex and tex ~= glyph then
						others[#others + 1] = tex
						states[entry[1]] = tex
					end
				end
				-- Only what the game moved is anchored again (the 2026-09-24
				-- review: each SetNormal / SetPushed re-sets the highlight
				-- atlas alone, yet every state texture, the glyph and the
				-- stone were re-anchored on some 13 buttons per quest log
				-- update): a texture still on the glyph, a glyph still in the
				-- rim's opening, is left as it is (its anchors read, not set)
				local function OnGlyph(tex)
					if tex:GetNumPoints() == 2 then
						local _, rel1 = tex:GetPoint(1)
						local _, rel2 = tex:GetPoint(2)
						if rel1 == glyph and rel2 == glyph then
							return
						end
					end
					tex:ClearAllPoints()
					tex:SetAllPoints(glyph)
				end
				local function Follow()
					for _, tex in ipairs(others) do
						OnGlyph(tex)
					end
				end
				-- the glyph in the rim's opening (Kit:SlotPlaceIcon anchors
				-- it by two points to the rim)
				local function Placed()
					if glyph:GetNumPoints() ~= 2 then
						return false
					end
					local _, rel1 = glyph:GetPoint(1)
					local _, rel2 = glyph:GetPoint(2)
					return rel1 == rep.object and rel2 == rep.object
				end
				Follow()
				-- setting a button's state texture anchors it to fill the
				-- button again, and the game sets the glyph atlas after load
				-- (LoadMicroButtonTextures: the spellbook button on its
				-- update, the guild one on a tabard change; the game menu
				-- one on every net-stats tick): the glyph back into the rim's
				-- opening after each (user, 2026-09-22: "they still don't
				-- fit"). The character button re-anchors its portrait (its
				-- glyph) on press and release (CharacterMicroButtonMixin:
				-- SetPushed / SetNormal): the same, after those. A button
				-- that cannot be seen is done once it shows (all of it).
				local Refit
				function Refit()
					if not (active and rep.object) then
						return
					end
					if not rep.object:IsVisible() then
						microStale[button] = Refit
						return
					end
					local current = button:GetNormalTexture()
					local moved = false
					if current and current ~= glyph then
						glyph = current   -- a new texture object: the rim follows it
						rep.object.icon = current
						moved = true
					end
					if moved or not Placed() then
						Kit:SlotPlaceIcon(rep.object)
					end
					Follow()
					if moved and glyphStoneOf[button] then
						glyphStoneOf[button]:ClearAllPoints()
						glyphStoneOf[button]:SetAllPoints(glyph)   -- the stone stays on the new glyph
					end
				end
				-- a pushed / highlight / disabled atlas set moves that texture
				-- alone (the game's SetNormal / SetPushed set the highlight
				-- atlas: the one texture a quest log update moves)
				local function StateHook(tex)
					return function()
						if not (active and rep.object) then
							return
						end
						if not rep.object:IsVisible() then
							microStale[button] = Refit
							return
						end
						OnGlyph(tex)
					end
				end
				for _, m in ipairs({ "SetNormalAtlas", "SetNormalTexture", "SetPushedAtlas", "SetHighlightAtlas", "SetDisabledAtlas" }) do
					if type(button[m]) == "function" then
						hooksecurefunc(button, m, states[m] and StateHook(states[m]) or Refit)
					end
				end
				-- only the character button's own SetPushed / SetNormal move a
				-- texture of ours (its portrait); the others' only set the
				-- highlight atlas, seen above
				if isPortrait then
					for _, m in ipairs({ "SetPushed", "SetNormal" }) do
						if type(button[m]) == "function" then
							hooksecurefunc(button, m, Refit)
						end
					end
				end
				Perf.HookScript(button, "OnShow", RefitStaleMicro)
				-- the stone in the rim's opening under the glyph, as an empty
				-- action slot has it (user, 2026-09-22: "a background to those
				-- icons"); a region of the button under the ARTWORK glyph, on
				-- the glyph's rect (the opening), shown and hidden with the rim
				local stone = button:CreateTexture(nil, "BACKGROUND", nil, 1)
				stone.kitScale = Kit.scale
				Kit:Apply(stone, "tiles/stone")
				stone:SetAllPoints(glyph)
				Kit:Retile(stone)
				stone:SetShown(rep.object:IsShown())
				local enable1, disable1 = rep.onEnable, rep.onDisable
				rep.onEnable = function(...)
					if enable1 then
						enable1(...)
					end
					stone:Show()
					Kit:Retile(stone)
				end
				rep.onDisable = function(...)
					if disable1 then
						disable1(...)
					end
					stone:Hide()
				end
				if Kit.RegisterTexture then
					Kit:RegisterTexture(stone)   -- Dark Mode's shade
				end
				glyphStoneOf[button] = stone
				local enable0 = rep.onEnable
				rep.onEnable = function(...)
					if enable0 then
						enable0(...)   -- the glyph into the opening
					end
					Follow()   -- the game may have re-anchored the portrait while the skin was off
				end
				local disable0 = rep.onDisable
				rep.onDisable = function(...)
					if disable0 then
						disable0(...)
					end
					-- the game's anchors: the state textures fill the button,
					-- the portrait sits 7 px in (its XML)
					for _, tex in ipairs(others) do
						tex:ClearAllPoints()
						if tex == button.Portrait then
							tex:SetPoint("TOPLEFT", button, "TOPLEFT", 7, -7)
							tex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -7, 7)
						else
							tex:SetAllPoints(button)
						end
					end
					if isPortrait then
						-- (the slot's own onDisable put the icon's saved points
						-- back; the game's 7 px inset is what those were)
						glyph:ClearAllPoints()
						glyph:SetPoint("TOPLEFT", button, "TOPLEFT", 7, -7)
						glyph:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -7, 7)
					end
				end
			end
		end
	end
	-- (the backdrop follows the bar: the core watches it, Modules/ActionBars.lua;
	-- the rims follow every window's Button Border: registered as they are made)
	-- the spacing kept through the game's own layouts (MatchMicroToBags)
	if type(menu.Layout) == "function" then
		hooksecurefunc(menu, "Layout", OnMicroLayout)
	end
end

local function SkinBagBar()
	local bar = OwnG("BagsBar")
	if not bar or skin.bags == bar then
		return
	end
	skin.bags = bar   -- (fr-18: the bar dressed -- MelloUI's own, or the game's while it is the one on the screen)
	if bar.BorderArt then
		Replace(bar.BorderArt, { as = "UI-HUD-ActionBar-Frame" })
	end
	for _, name in ipairs(BAG_BUTTONS) do
		local button = OwnG(name)
		if button and button.icon and button.GetNormalTexture then
			local ok, w, h = pcall(button.GetSize, button)
			local pitch = (ok and not Secret(w) and w and w > 0) and { w, h } or nil
			-- the thin rim in the bag bar's Button Border look; the gems on the
			-- backdrop round the bar (user, 2026-09-23). Its bag open is the
			-- game's highlight region shown: the rim's checked state, the
			-- highlight faded (the active look stands in for it)
			local open = button.SlotHighlightTexture
			if type(open) ~= "table" then
				open = nil   -- (a slot without one: no open state, nothing faded)
			end
			local rep = Kit:SkinActionButton(button, Replace, pitch, { as = Kit:ButtonRimRule(), checked = OpenReader(open),
				alsoFade = open and { open } or nil })
			if rep then
				AddToGroup("bags", button)
				FollowOpen(open, rep)
			end
		end
	end
	-- the fold's arrow (the game's BagBarExpandToggle, shown by Tweaks'
	-- Collapse Arrow): the flat arrow on its rect, following the game's turns
	local OB = MelloUI.OwnBars
	local toggle = (OB and OB.Frame("BagBarExpandToggle")) or rawget(_G, "BagBarExpandToggle")
	local normal = toggle and toggle.GetNormalTexture and toggle:GetNormalTexture()
	if normal then
		Replace(normal, { as = "bag-arrow", button = toggle, rect = toggle,
			alsoFade = { toggle:GetPushedTexture(), toggle:GetHighlightTexture() } })
	end
end

--------------------------------------------------------------------------------
-- Status bars (P1 on each container's frame; the shown bar's fill behind it)
--------------------------------------------------------------------------------

local function SkinStatusContainer(container)
	if not (container and container.BarFrameTexture) or skin.status[container] then
		return
	end
	skin.status[container] = true
	-- the fill is a LOW-strata status bar under the MEDIUM container: the
	-- bracket as the container's OVERLAY regions (over the fill, as the
	-- game's hollow frame art was), the trough on a holder at LOW one level
	-- under the status bar
	local shown = container.GetShownBar and container:GetShownBar()
	local fill = shown and shown.StatusBar
	if not fill then
		for _, bar in pairs(container.bars or {}) do
			fill = fill or bar.StatusBar
		end
	end
	local under = CreateFrame("Frame", nil, container)
	under:EnableMouse(false)
	under:SetAllPoints(container)
	under:SetFrameStrata(fill and fill:GetFrameStrata() or "LOW")
	under:SetFrameLevel(math.max((fill and fill:GetFrameLevel() or 1) - 1, 0))
	local rep = Replace(container.BarFrameTexture, { as = "UI-HUD-ExperienceBar-Frame", parent = container, rect = container,
		layer = "OVERLAY", sublevel = 1, troughParent = under, troughLayer = "ARTWORK", troughSub = 0 })
	-- (0.20.1: kept for ResyncStatus, below)
	skin.statusUnder = skin.statusUnder or {}
	skin.statusRep = skin.statusRep or {}
	skin.statusUnder[container], skin.statusRep[container] = under, rep or false
	local textures = MelloUI:GetModule("BarTextures")
	local function Flag(on)
		for _, bar in pairs(container.bars or {}) do
			if bar.StatusBar then
				bracketOf[bar.StatusBar] = on or nil
				if textures and textures.RefreshMask then
					textures:RefreshMask(bar.StatusBar)
				end
			end
		end
	end
	if rep then
		-- (inside an action bars backdrop it stays as it is, frame and trough,
		-- the backdrop's outline round the group: user, 2026-10-07, "this is
		-- how the bars usually look")
		rep.onEnable = function() Flag(true) end
		rep.onDisable = function() Flag(false) end
		if active then
			Flag(true)
		end
		Perf.HookScript(container, "OnSizeChanged", function()
			if active then
				Kit:WhenOutOfCombat(function()
					rep:Refit()
					if skin.bookTroughs then
						skin.bookTroughs()   -- (2.1.117: the painted trough round the bar's new size)
					end
				end)
			end
		end)
		-- the bracket's shadow on the container's shade frame (BACKGROUND,
		-- level 0: under the trough, the fill and the action bars' backdrops,
		-- over the world)
		Shade(container, true, under):Add(rep)
	end
	for _, bar in pairs(container.bars or {}) do
		if bar.StatusBar and bar.StatusBar.Background then
			Replace(bar.StatusBar.Background, { as = "UI-HUD-ExperienceBar-Background" })
		end
	end
	-- (a member of the backdrops, its own switch, fitted to the others: the
	-- core's, which watches it)
end

-- The container's pooled segment dividers → ticks (re-acquired on every
-- UpdateDividers: skinned once per divider frame)
local function SkinDividers(container)
	local pool = container.HorizontalDividersPool
	if not pool then
		return
	end
	for divider in pool:EnumerateActive() do
		if divider.BarDividerTexture and repOf[divider] == nil then
			repOf[divider] = Replace(divider.BarDividerTexture, { as = "UI-HUD-ExperienceBar-Divider" }) or false
		end
	end
end

-- (2.1.117) The status bars in the Book's trough as ChatGPT painted it (Kit.BookBar's, Modules/KitBookBar.lua) while
-- the bars' Backdrop is the Book's: the painted trough under the fill, its opening on the bar's own rect, and the
-- kit's bracket, its trough and the segment ticks standing down (ChatGPT's ruling on its painting, 2026-12-08: the
-- trough without marks is the look). The fill is the strip ChatGPT painted for that trough, in the game's colour
-- (Kit.BookBar.Fill, handed to the Bar Textures module as the status bars' look fill: a picture the player picked
-- for the Experience & Reputation Bars themselves still wins there).
local function ApplyBookTroughs()
	local BB = Kit.BookBar
	if not (skin and skin.statusUnder and BB) then
		return
	end
	local on = (active and Setting(GROUP.bars, "backdrop") == "book") or false
	local textures = MelloUI:GetModule("BarTextures")
	if textures and textures.SetLookFill then
		if on then
			textures:SetLookFill("statusbars", BB.Fill())
		else
			textures:SetLookFill("statusbars", nil)
		end
	end
	skin.statusBook = skin.statusBook or {}
	for container, under in pairs(skin.statusUnder) do
		local r = skin.statusRep[container]
		local g = skin.statusBook[container]
		if r and (on or g) then
			if not g then
				g = BB.NewTrough(under, "ARTWORK", 1)
				skin.statusBook[container] = g
			end
			local laid = (on and BB.LayTrough(g, container)) or false
			BB.ShowTrough(g, laid)
			if laid or g.stoodIn then
				g.stoodIn = laid or nil
				r:SetShown(not laid)
				if r.trough then
					r.trough:SetAlpha(laid and 0 or 1)
				end
				local pool = container.HorizontalDividersPool
				if pool then
					for divider in pool:EnumerateActive() do
						local tick = repOf[divider]
						if tick then
							tick:SetShown(not laid)
						end
					end
				end
			end
		end
	end
end

-- (0.20.1, the user: the experience and reputation bars "again" in the ornate bracket, the reputation's fill hidden,
-- until a /reload) the game swaps the bar each of its two containers shows as bars come and go (a reputation watched,
-- a level gained: StatusTrackingManager UpdateBarsShown -> SetShownBar -> ApplyPendingBarToShow), each container with
-- bars of its own; the skin was laid once. Out of combat, after each swap: the trough's holder one level under the bar
-- shown now (its strata too), and the Progress Bar Border put back where a container lost it.
local STATUS_RESYNC_KEY = "Action bars: the status bars resynced"   -- its key in the combat queue
local function ResyncStatus()
	if not (active and skin and skin.statusUnder) then
		return
	end
	for container, under in pairs(skin.statusUnder) do
		local shown = container.GetShownBar and container:GetShownBar()
		local fill = shown and shown.StatusBar
		if fill then
			local okS, strata = pcall(fill.GetFrameStrata, fill)
			local okL, level = pcall(fill.GetFrameLevel, fill)
			if okS and okL and not Secret(strata) and not Secret(level) and type(level) == "number" then
				if under:GetFrameStrata() ~= strata then
					under:SetFrameStrata(strata)
				end
				local want = math.max(level - 1, 0)
				if under:GetFrameLevel() ~= want then
					under:SetFrameLevel(want)
				end
			end
		end
		local r = skin.statusRep[container]
		local style = r and r.SetBar and r.borderGroup and Kit:BorderValue(r.borderGroup)
		local now = r and (r.libraryStyle or (type(r.base) == "string" and r.base:gsub("^bars/", "")))
		-- (a library style noted while its bracket's caps still show: laid again)
		local capL = r and r.libraryStyle and r.strip and r.strip.capL
		local capsOn = capL and (capL:IsShown() or (capL:GetAlpha() or 0) > 0)
		if style and (now ~= style or capsOn) then
			r:SetBar(style)
		end
	end
	ApplyBookTroughs()   -- (a border laid again: put away again for the painted trough)
end

local dividersHooked = setmetatable({}, { __mode = "k" })   -- [status container] = true: UpdateDividers hooked
local shownHooked = setmetatable({}, { __mode = "k" })      -- [status container] = true: ApplyPendingBarToShow hooked
local function SkinStatusBars()
	local manager = OwnG("StatusTrackingBarManager")
	if not manager then
		return
	end
	local containers = {}
	for _, container in ipairs(manager.barContainers or {}) do
		containers[#containers + 1] = container
	end
	for _, name in ipairs({ "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }) do
		local c = OwnG(name)
		if c then
			containers[#containers + 1] = c
		end
	end
	for _, container in ipairs(containers) do
		SkinStatusContainer(container)
		SkinDividers(container)
		-- (0.20.1: a new bar shown in the container: ResyncStatus, out of combat)
		if container.ApplyPendingBarToShow and not shownHooked[container] then
			shownHooked[container] = true
			hooksecurefunc(container, "ApplyPendingBarToShow", function()
				if active then
					Kit:WhenOutOfCombat(ResyncStatus, STATUS_RESYNC_KEY)
				end
			end)
		end
		if container.UpdateDividers and not dividersHooked[container] then
			dividersHooked[container] = true
			hooksecurefunc(container, "UpdateDividers", function(c)
				if active then
					Kit:WhenOutOfCombat(function()
						SkinDividers(c)
						ApplyBookTroughs()   -- (new ticks stand down with the others)
					end)
				end
			end)
		end
	end
end

-- The check buttons the kit leaves in the game's own art (0.15.0): the extra
-- action button and the vehicle bar's. A toggled ability there wears the
-- active look while the game checks it, as on every bar (Kit's rule
-- "ActionButtonActiveLook", in place of the button's checked art; where it
-- has none, an agreed addition). Nothing is drawn until one is checked.
local ACTIVE_ONLY = { "ExtraActionButton1", "OverrideActionBarButton1", "OverrideActionBarButton2", "OverrideActionBarButton3",
	"OverrideActionBarButton4", "OverrideActionBarButton5", "OverrideActionBarButton6" }

local activeLookOf = setmetatable({}, { __mode = "k" })   -- [action button] = its active look's rep (false: none)
local function SkinActiveOnly()
	for _, name in ipairs(ACTIVE_ONLY) do
		local button = rawget(_G, name)   -- (the game's button, or nothing: never a stand-in for an unknown name)
		if type(button) == "table" and button.SetChecked and activeLookOf[button] == nil then
			local art = button.GetCheckedTexture and button:GetCheckedTexture() or nil
			activeLookOf[button] = Replace(art or button.icon or button, { as = "ActionButtonActiveLook", button = button, icon = button.icon,
				noFade = art == nil }) or false
		end
	end
end

--------------------------------------------------------------------------------
-- Build / lifecycle
--------------------------------------------------------------------------------

local function Build()
	if not skin then
		skin = { reps = {}, bars = {}, status = {}, capSync = {}, groups = {}, rims = {}, capsOf = {} }
		for _, g in ipairs(GROUPS) do
			skin.groups[g.id] = { buttons = {} }
		end
	end
	-- each part on its own, so one failing part reports and the rest builds
	local function Try(label, fn, ...)
		local ok, err = pcall(fn, ...)
		if not ok then
			MelloUI:Print("Action bars: %s failed: %s", label, tostring(err))
		end
	end
	-- (fr-18b) the bars that stand now (MelloUI's own action bars while they stand in), and the game's end caps
	for _, name in ipairs(BAR_NAMES) do
		Try(name, SkinBar, OwnG(name))
	end
	Try("gamepad bars", SkinBar, PadBars())
	Try("end caps", SkinCaps, rawget(_G, "MainActionBar"))
	Try("micro menu", SkinMicroMenu)
	Try("bag bar", SkinBagBar)
	Try("status bars", SkinStatusBars)
	Try("extra and vehicle buttons", SkinActiveOnly)
end

-- (Hide Page Arrows: the core's, Modules/ActionBars.lua, whatever the look)

local function Activate()
	if active then
		return
	end
	active = true
	Build()
	for _, rep in ipairs(skin.reps) do
		rep:Enable()
	end
	for bar in pairs(skin.bars) do
		RefitBar(bar)
	end
	for _, sync in ipairs(skin.capSync) do
		sync()
	end
	-- the core's backdrops in the painted look, laid out now (the micro
	-- spacing, the backdrops, the rims' shade)
	Bars.SetDressing(DRESSING)
	for _, g in ipairs(GROUPS) do
		local value = Setting(g, "buttonBackground")
		if value and value ~= "stone" then
			ApplyButtonBackground(g, value)   -- the chosen backing (the buttons were skinned on stone)
		end
	end
	ApplyBookSlots()
	skin.bookTroughs = ApplyBookTroughs   -- (for a status bar's size hook, made before it)
	ApplyBookTroughs()
	for _, group in ipairs({ "actionbars", "micromenu", "bagbar", "statusbars" }) do
		Kit:Cover(group)
	end
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	ApplyBookSlots()   -- (off: the rims as themselves before they are put away)
	ApplyBookTroughs()
	for _, rep in ipairs(skin.reps) do
		rep:Disable()
	end
	HideRims()
	RestoreMicroSpacing()
	for _, group in ipairs({ "actionbars", "micromenu", "bagbar", "statusbars" }) do
		Kit:Uncover(group)
	end
	-- the core's backdrops back in MelloUI's own look (laid out a moment
	-- later, on the same holders)
	Bars.SetDressing(nil)
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	-- a group's choice, live
	local owner = KEY_GROUP[key]
	if not owner then
		return
	end
	local g, role = owner.group, owner.role
	if role == "buttonBackground" then
		ApplyButtonBackground(g, value)
	elseif active then
		Bars.Layout()             -- its gems or its background (on every backdrop it leads)
		if g.id == "bars" and role == "backdrop" then
			ApplyBookSlots()      -- (the Book's backdrop brings the Book's slots and its trough)
			ApplyBookTroughs()
		end
	end
end

-- For the Configurator's picture rows (PickerGroups, Core/Config.lua). The
-- groups there are to pick from: { id, title, sections = { { key, title,
-- kind, choices } } }, in order.
function M:PickerGroups()
	local out = {}
	for _, g in ipairs(GROUPS) do
		out[#out + 1] = { id = g.id, title = g.title, sections = {
			{ key = g.keys.backdrop, title = "Backdrop", kind = "frame", choices = M.choices.barBackdrop },
			{ key = g.keys.background, title = "Backdrop Background", kind = "tile", choices = M.choices.barBackground },
			{ key = g.keys.buttonBackground, title = "Button Background", kind = "tile", choices = M.choices.buttonBackground },
		} }
	end
	return out
end

-- the status bars' manager's passes hooked (fr-18: per manager -- MelloUI's own, or the game's while its bars are
-- the ones on the screen)
local managerHooked = setmetatable({}, { __mode = "k" })
local function StatusPass()
	if active then
		Kit:WhenOutOfCombat(function()
			SkinStatusBars()
			ResyncStatus()   -- (0.20.1)
			for container in pairs(skin.status) do
				for _, rep in ipairs(skin.reps) do
					if rep.kind == "bar" and rep.rect == container then
						rep:Refit()
					end
				end
			end
		end)
	end
end

function HookStatusManager()
	local manager = OwnG("StatusTrackingBarManager")
	if type(manager) ~= "table" or managerHooked[manager] then
		return
	end
	managerHooked[manager] = true
	for _, method in ipairs({ "LayoutBars", "UpdateBarsShown" }) do
		if type(manager[method]) == "function" then
			hooksecurefunc(manager, method, StatusPass)
		end
	end
end

local function Hook()
	if hooked then
		return
	end
	hooked = true
	-- Edit Mode opened: Tweaks brings a hidden micro menu back for it; its
	-- buttons' glyphs fitted once, a frame later (after that move). Told
	-- through the kit's one Edit Mode registration (the bus's 'editmode',
	-- audit 2026-09-24). (Edit Mode closed, the bag bar folded, the UI scale
	-- changed: the backdrops laid out again by the core, Modules/ActionBars.lua)
	MelloUI:On("editmode", function(entering)
		if entering and active and next(microStale) then
			C_Timer.After(0, RefitStaleMicros)
		end
	end, M)
end

-- the status bars appear and stack at runtime (a reputation watched, a level gained): skin whatever the manager lays
-- out (its passes hooked: StatusPass). (fr-18) MelloUI's own status bars or bag bar came or went: the ones that stand
-- now dressed (out of combat), their manager's passes hooked
local ownListening = false
local function OwnBarsListen()
	HookStatusManager()
	if ownListening then
		return
	end
	ownListening = true
	MelloUI:On("ownbars", function(part)
		HookStatusManager()
		if active then
			Kit:WhenOutOfCombat(function()
				SkinBagBar()
				SkinStatusBars()
				ResyncStatus()
				-- (fr-18b) MelloUI's own action bars: their buttons' rims and their art, as the game's had
				if part == "actions" or part == "special" then
					for _, name in ipairs(BAR_NAMES) do
						SkinBar(OwnG(name))
					end
					SkinBar(PadBars())
					for bar in pairs(skin.bars) do
						RefitBar(bar)
					end
				end
			end, "Action bars: the bars of ours dressed")
		end
	end, "Action Bars Kit: the bars of ours")
end

function M:OnEnable(db)
	self.db = db
	-- the one Action Bar Border choice of earlier the same day, split in two
	local old = db.border
	if old ~= nil then
		db.barBackdrop = (old == "backdrop" and "red") or (old == "backdrop_iron" and "iron") or "none"
		db.border = nil
	end
	-- (0.18.5) Backdrop None became each element's switch off (the core's
	-- MigrateBackdrops, Modules/ActionBars.lua, reads it first): the gems back
	-- on red for when one is switched on again
	for _, g in ipairs(GROUPS) do
		if db[g.keys.backdrop] == "none" then
			db[g.keys.backdrop] = "red"
		end
	end
	-- the groups' own button borders gave way to UI Modifications' Button
	-- Border, every window's (read from here once by its migration, which
	-- runs first): the old keys go
	db.buttonBorder, db.microBorder, db.bagBorder = nil, nil, nil
	Hook()
	OwnBarsListen()
	Kit:WhenOutOfCombat(Activate)
end

function M:OnDisable()
	Deactivate()
end

--------------------------------------------------------------------------------
-- /abdump [bar|micro|bags|xp] [frames|reps]: the art of the main bar (or
-- the micro menu, the bag bar, the main status bar); /abdump backdrops: the
-- backdrops' members, groups and fits. Opens the copy window.
--------------------------------------------------------------------------------
SLASH_MELLOABDUMP1 = "/abdump"
SlashCmdList.MELLOABDUMP = function(msg)
	msg = (msg or ""):lower()
	local which, mode = msg:match("^(%a*)%s*(%a*)$")
	if which == "frames" or which == "reps" then
		which, mode = "", which
	end
	MelloUI:ClearLog()
	if which == "icons" then
		-- every bar button's icon, background and rim, as they are drawn now
		-- (user, 2026-09-23: after dragging a spell the icons and the
		-- backgrounds of a whole bar and the stance bar were gone)
		local function Num(v)
			return (type(v) == "number" and not Secret(v)) and string.format("%.1f", v) or tostring(v)
		end
		local function Region(label, r)
			if not r then
				return label .. " none"
			end
			local okW, w, h = pcall(r.GetSize, r)
			local masks = r.GetNumMaskTextures and r:GetNumMaskTextures() or 0
			local tex = r.GetTexture and r:GetTexture()
			return string.format("%s shown=%s vis=%s a=%s %sx%s masks=%d tex=%s", label, tostring(r:IsShown()), tostring(r:IsVisible()),
				Num(r:GetAlpha()), okW and Num(w) or "?", okW and Num(h) or "?", masks, tostring(tex))
		end
		for _, prefix in ipairs({ "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "StanceButton" }) do
			for i = 1, 12 do
				local button = OwnG(prefix .. i)
				if button and button:IsShown() then
					local rep = repOf[button]
					local stone = slotStoneOf[button]
					MelloUI:Print("%s: shown a=%s eff=%s %s L%d", button:GetName(), Num(button:GetAlpha()), Num(button:GetEffectiveAlpha()),
						button:GetFrameStrata(), button:GetFrameLevel())
					MelloUI:Print("    %s", Region("icon", button.icon))
					MelloUI:Print("    %s", Region("stone", stone and stone.tex))
					MelloUI:Print("    %s", Region("rim", rep and rep.object))
				end
			end
		end
		for _, e in ipairs(Bars.ELEMENTS) do
			local f = Bars.kept.holders[e.key]
			if f then
				MelloUI:Print("backdrop %s: shown=%s %s L%d", e.key, tostring(f:IsShown()), f:GetFrameStrata(), f:GetFrameLevel())
				-- its shade frame: under every backdrop
				local host = f.shade and f.shade:Host()
				if host then
					MelloUI:Print("shade %s: shown=%s %s L%d", e.key, tostring(host:IsVisible()), host:GetFrameStrata(), host:GetFrameLevel())
				end
			end
		end
		for root, rs in pairs(skin and skin.rims or {}) do
			MelloUI:Print("rim shade %s: shown=%s %s L%d", root:GetName() or "?", tostring(rs.host:IsVisible()), rs.host:GetFrameStrata(), rs.host:GetFrameLevel())
		end
		MelloUI:ShowLog("abdump icons")
		return
	end
	if which == "backdrops" then
		-- the members (screen rects, switches), their groups and leaders, the
		-- pieces each holder draws, the status bars' fits: the core's
		Bars.DumpBackdrops()
		MelloUI:ShowLog("abdump backdrops")
		return
	end
	if which == "states" then
		-- every action button's rim against the button's own state (user,
		-- 2026-09-22: rims that looked pressed at rest)
		for _, prefix in ipairs({ "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }) do
			for i = 1, 12 do
				local button = OwnG(prefix .. i)
				local rep = button and repOf[button]
				local rim = rep and rep.object
				if rim and rim.state and button:IsShown() then
					local okS, state = pcall(button.GetButtonState, button)
					local okC, checked = pcall(button.GetChecked, button)
					local okO, over = pcall(button.IsMouseOver, button)
					local okE, enabled = pcall(button.IsEnabled, button)
					local hk = button.HotKey and button.HotKey.GetText and button.HotKey:GetText() or ""
					if rim.state ~= "normal" then
						MelloUI:Print("%s [%s]: rim %s (hover=%s pressed=%s) | button state=%s checked=%s mouseover=%s enabled=%s",
							button:GetName(), tostring(hk), tostring(rim.state), tostring(rim.hover), tostring(rim.pressed),
							okS and tostring(state) or "?", okC and tostring(checked) or "?", okO and tostring(over) or "?", okE and tostring(enabled) or "?")
					end
				end
			end
		end
		MelloUI:ShowLog("abdump states")
		return
	end
	local roots = { bar = OwnG("MainActionBar"), micro = MicroMenu, bags = OwnG("BagsBar"), xp = OwnG("MainStatusTrackingBarContainer") }
	local root = roots[which ~= "" and which or "bar"]
	if root == MicroMenu and root then
		-- every micro button: the rim's own rect against the glyph's (the
		-- glyph should sit inside the rim's opening, user 2026-09-22)
		for _, button in ipairs({ root:GetChildren() }) do
			local rep = repOf[button]
			local rim = rep and rep.object
			local glyph = button.GetNormalTexture and button:GetNormalTexture()
			if rim and glyph then
				local rl, rb, rw, rh = rim:GetRect()
				local gl, gb, gw, gh = glyph:GetRect()
				local n = glyph:GetNumPoints()
				local p1, rel1 = glyph:GetPoint(1)
				MelloUI:Print("%s: rim %s..%s x %s..%s (%sx%s)  glyph %s..%s x %s..%s (%sx%s)  glyph points=%d first=%s to %s  atlas=%s",
					button:GetName() or "?", rl and math.floor(rl) or "?", rl and math.floor(rl + rw) or "?", rb and math.floor(rb) or "?", rb and math.floor(rb + rh) or "?",
					rw and math.floor(rw) or "?", rh and math.floor(rh) or "?",
					gl and math.floor(gl) or "?", gl and math.floor(gl + gw) or "?", gb and math.floor(gb) or "?", gb and math.floor(gb + gh) or "?",
					gw and math.floor(gw) or "?", gh and math.floor(gh) or "?",
					n or 0, tostring(p1), tostring(rel1 == rim and "rim" or rel1 == button and "button" or rel1 and rel1:GetName() or rel1),
					tostring(glyph.GetAtlas and glyph:GetAtlas()))
			end
		end
	end
	if not root then
		MelloUI:Print("%s: no such frame (bar, micro, bags, xp)", which)
	else
		MelloUI:Print("== %s  %s L%d %s", root:GetName() or "?", root:GetFrameStrata(), root:GetFrameLevel(), root:IsShown() and "shown" or "hidden")
		Kit:DumpWindow(root, skin, mode ~= "" and mode or nil)
		if root == OwnG("MainStatusTrackingBarContainer") then
			-- (0.20.1) both containers: the bar shown, its fill's strata and level against the trough's holder, the
			-- border the container wears against the Progress Bar Border's
			for _, c in ipairs({ root, OwnG("SecondaryStatusTrackingBarContainer") }) do
				local sb = c.GetShownBar and c:GetShownBar()
				local fill = sb and sb.StatusBar
				local under = skin and skin.statusUnder and skin.statusUnder[c]
				local r = skin and skin.statusRep and skin.statusRep[c]
				MelloUI:Print("%s: %s alpha=%.2f shownIndex=%s | fill %s L%s alpha=%.2f shown=%s | trough holder %s L%s | "
					.. "border %s (wanted %s) caps alpha %.2f shown %s off %s lib shown %s",
					c:GetName() or "?", c:IsShown() and "shown" or "hidden", c:GetAlpha(), tostring(c.shownBarIndex),
					fill and fill:GetFrameStrata() or "-", fill and tostring(fill:GetFrameLevel()) or "-", fill and fill:GetAlpha() or 0,
					tostring(fill and fill:IsShown()), under and under:GetFrameStrata() or "-", under and tostring(under:GetFrameLevel()) or "-",
					tostring(r and (r.libraryStyle or r.base)), tostring(r and r.borderGroup and Kit:BorderValue(r.borderGroup)),
					r and r.strip and r.strip.capL:GetAlpha() or -1, tostring(r and r.strip and r.strip.capL:IsShown()),
					tostring(r and r.strip and r.strip.capsOff), tostring(r and r.libraryBorder and r.libraryBorder.shown))
			end
			-- (0.20.1) a write that put a bar's hidden bracket caps back on under its library border, and who made it
			local w = Kit.capWrite
			if w then
				MelloUI:Print("bracket caps written back %d times, last %.1f s ago, by: %s", w.n, GetTime() - (w.at or 0),
					tostring(w.stack):gsub("\n", " | "))
			else
				MelloUI:Print("bracket caps: never written back")
			end
			MelloUI:Print("status container skinned: %s; bars: %d; manager containers: %d; container %s L%d alpha=%.2f", tostring(skin and skin.status[root]),
				root.bars and #root.bars or 0, StatusTrackingBarManager and StatusTrackingBarManager.barContainers and #StatusTrackingBarManager.barContainers or -1,
				root:GetFrameStrata(), root:GetFrameLevel(), root:GetAlpha())
			local shown = root.GetShownBar and root:GetShownBar()
			local sb = shown and shown.StatusBar
			if sb then
				local tex = sb:GetStatusBarTexture()
				local r, g, b, a = tex:GetVertexColor()
				local l, sl = tex:GetDrawLayer()
				local okT, file = pcall(tex.GetTexture, tex)
				local okA, atlas = pcall(tex.GetAtlas, tex)
				MelloUI:Print("shown bar %s L%d alpha=%.2f; StatusBar %s L%d alpha=%.2f shown=%s; fill %s/%s alpha=%.2f rgb=%.2f %.2f %.2f a=%.2f tex=%s atlas=%s min/max/val=%s/%s/%s",
					shown:GetName() or "?", shown:GetFrameLevel(), shown:GetAlpha(), sb:GetFrameStrata(), sb:GetFrameLevel(), sb:GetAlpha(), tostring(sb:IsShown()),
					tostring(l), tostring(sl), tex:GetAlpha(), r or 0, g or 0, b or 0, a or 0, okT and tostring(file) or "?", okA and tostring(atlas) or "?",
					tostring(select(1, sb:GetMinMaxValues())), tostring(select(2, sb:GetMinMaxValues())), tostring(sb:GetValue()))
			end
		end
		if root == MainActionBar and ActionButton1 and ActionButton2 then
			local ok1, l1 = pcall(ActionButton1.GetLeft, ActionButton1)
			local ok2, l2 = pcall(ActionButton2.GetLeft, ActionButton2)
			if ok1 and ok2 and l1 and l2 and not Secret(l1) and not Secret(l2) then
				MelloUI:Print("button pitch x=%.1f padding=%s", l2 - l1, tostring(MainActionBar.buttonPadding))
			end
		end
	end
	MelloUI:ShowLog("abdump " .. msg)
end

-- What this module keeps beside the game's frames (hard rule 1: weak-keyed
-- tables, never keys on the frames), for the dumps and the tests: read only
M.kept = { activeLookOf = activeLookOf, dividersHooked = dividersHooked }
