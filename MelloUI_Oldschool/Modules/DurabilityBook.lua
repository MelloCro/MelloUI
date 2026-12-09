--------------------------------------------------------------------------------
-- MelloUI Oldschool - the durability figure in the Book's style (2.1.117; the user's pick "2. Durability figure: A" of
-- Workspace/BuildData/masters/gilded_chronicle/production/concept_durability_DF0, the plan
-- docs/plans/durability-battleground-book.md)
--
-- The game's DurabilityFrame (Blizzard_DurabilityFrame: eleven tinted textures, the figure shown while a piece of your
-- gear is worn or broken) as ChatGPT painted it (ORDERS DF1 and DF2, cut by Tools/make_book_durability.py into
-- Media/Durability: ns.DurabilityBookData), while Oldschool's effects are on (Kit:IsOn("effects")):
--   * the iron knight on his dark stone plaque, as tall as the game's frame (75), at its top right (where the game
--     lays its figure: the frame only widens to the left for a weapon), the game's eleven textures faded under it;
--   * a worn armour slot (the game's yellow) as that slot's plates of the gold knight, a broken one (red) as the red
--     knight's, over the iron (the game's own alert states, GetInventoryAlertStatus, read where the game reads them:
--     after its SetAlerts);
--   * the sword in his right fist while the main hand holds something, the shield on his left arm while the off hand
--     holds an armour piece -- a second sword there, mirrored, while it holds a weapon (C_PaperDollInfo
--     .OffhandHasWeapon, the game's own test) -- each iron, gold or red by its slot's state; the fists laid again
--     over a held sword's grip. (The ranged slot this client's figure keeps has no piece: the game shows it only
--     while it alerts, which no item here does.)
-- Our frame is a child of the game's: it shows, hides, moves and scales with it (Edit Mode and Edit Layout move the
-- game's frame). Off (another look, the effects off): the game's own figure again.
-- Clear of the minimap (the brain, 2026-12-09: "by default the opaque plaque must NOT cover the minimap's Book
-- frame"): at the game's own place (hung on the game's right container, which stands at a fixed height from the
-- screen's top whatever the minimap draws) the plaque stands under what the minimap's look draws (MinimapPanel's
-- DrawnRect: the Book frame, Services' rows, their brackets) when it would cover it; the game's frame is never moved
-- (its container is laid by the game's secure code). A place of the player's or a layout's keeps the plaque on the
-- frame. Laid again on the game's SetAlerts and show, the column laid again, Edit Layout closed, a layout put.
--
-- Nothing at login: one post-hook on the frame's SetAlerts and the bus; the plaque and its pieces are made the first
-- time the figure shows in this look.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local DATA = ns.DurabilityBookData
local frame = _G.DurabilityFrame
if not (Kit and DATA and type(frame) == "table" and type(frame.SetAlerts) == "function") then
	return
end

local Perf = MelloUI.Perf:Scope("Oldschool Durability")
local Safe = MelloUI.Safe
local Num = Safe.Number
local OWNER = "Oldschool: the durability figure"
local FILE = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Durability\\" .. DATA.file
-- the game's own (DurabilityFrame.lua, 1.60.1): its textures by slot, the alert states' order
local GAME = { "DurabilityHead", "DurabilityShoulders", "DurabilityChest", "DurabilityWaist", "DurabilityLegs",
	"DurabilityFeet", "DurabilityWrists", "DurabilityHands", "DurabilityWeapon", "DurabilityShield",
	"DurabilityOffWeapon", "DurabilityRanged" }
local HANDS, WEAPON, OFF_HAND = 8, 9, 10           -- INVENTORY_ALERT_STATUS_SLOTS' hands, main hand and off hand
local MAIN_SLOT, OFF_SLOT = 16, 17                  -- the inventory's (INVSLOT_MAINHAND, INVSLOT_OFFHAND)
local STATE = { [1] = "worn", [2] = "broken" }      -- GetInventoryAlertStatus: 0 none, 1 worn (yellow), 2 broken (red)
-- the pieces' draw sublevels on ARTWORK: the base, the slots, a sword, the fists over its grip, the shield
local LEVEL = { base = 0, slot = 1, sword = 2, hands = 3, shield = 4 }
local GAP = 2                                       -- units between the minimap's drawn foot and the plaque

local DF = { data = DATA, on = false }
Kit.BookDurability = DF

function DF.On()
	return Kit:IsOn("effects") and true or false
end

-- a slot's alert state: "worn", "broken" or nil
local function State(index)
	local ok, v = pcall(rawget(_G, "GetInventoryAlertStatus"), index)
	return STATE[ok and Num(v) or 0]
end

-- whether an inventory slot holds an item
local function Holds(slot)
	local ok, id = pcall(GetInventoryItemID, "player", slot)
	return ok and id ~= nil
end

local function OffhandWeapon()
	local P = rawget(_G, "C_PaperDollInfo")
	local ok, yes = pcall(P and P.OffhandHasWeapon)
	return ok and yes == true
end

-- a piece's texture (laid later: Lay)
local function Piece(rec, name, level)
	local t = rec.holder:CreateTexture(nil, "ARTWORK", nil, level)
	t:SetTexture(FILE)
	t:Hide()
	rec.tex[name] = t
	return t
end

-- a piece laid from the data (px on the plaque, its scale) at k units a px; left, top: another place (px); mirrored:
-- flipped
local function Lay(t, part, left, top, mirrored)
	local S, k = DATA.sheet, DATA.k
	local x0, y0, x1, y1, pl, pt, scale = part[1], part[2], part[3], part[4], part[5], part[6], part[7]
	local u0, u1 = x0 / S[1], x1 / S[1]
	if mirrored then
		u0, u1 = u1, u0
	end
	t:SetTexCoord(u0, u1, y0 / S[2], y1 / S[2])
	t:SetSize((x1 - x0) * scale * k, (y1 - y0) * scale * k)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", t:GetParent(), "TOPLEFT", (left or pl) * k, -(top or pt) * k)
end

local function Build()
	local rec = { tex = {} }
	local holder = CreateFrame("Frame", nil, frame)
	holder:SetFrameLevel(frame:GetFrameLevel() + 1)
	holder:SetSize(DATA.plaque[1] * DATA.k, DATA.plaque[2] * DATA.k)
	holder:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	rec.down = 0
	rec.holder = holder
	local P = DATA.parts
	Lay(Piece(rec, "base", LEVEL.base), P.base)
	rec.tex.base:Show()
	-- one texture a slot (its worn or broken piece put on it as it alerts)
	rec.slots = {}
	for i, slot in ipairs(DATA.slots) do
		rec.slots[i] = Piece(rec, "slot_" .. slot, slot == "hands" and LEVEL.hands or LEVEL.slot)
	end
	rec.sword = Piece(rec, "sword", LEVEL.sword)
	rec.offSword = Piece(rec, "offSword", LEVEL.sword)
	rec.shield = Piece(rec, "shield", LEVEL.shield)
	rec.fists = Piece(rec, "fists", LEVEL.hands)
	Lay(rec.fists, P.hands_iron)
	rec.game = {}
	for _, name in ipairs(GAME) do
		local region = rawget(_G, name)
		if region then
			rec.game[#rec.game + 1] = region
		end
	end
	DF.rec = rec
	return rec
end

-- the game's frame at the game's own place: hung on its right container alone (Edit Mode's default; a place of
-- Edit Layout's or a layout's hangs it on UIParent)
local function AtHome()
	local points = Safe.Points(frame)
	local box = rawget(_G, "RightManagedFrameContainer")
	return box ~= nil and points ~= nil and #points == 1 and points[1][2] == box
end

-- how far the plaque stands under the frame's top: at home, under what the minimap draws when it would cover it
local function Drop()
	local mp = AtHome() and MelloUI:GetModule("MinimapPanel")
	if not (mp and mp.isEnabled and mp.DrawnRect) then
		return 0
	end
	local l, b, r, t = mp:DrawnRect()
	local _, _, fr, ft = Safe.ScreenRect(frame)
	local ok, s = pcall(frame.GetEffectiveScale, frame)
	s = ok and Safe.Finite(s)
	if not (l and fr and s and s > 0) then
		return 0
	end
	local w, h = DATA.plaque[1] * DATA.k * s, DATA.plaque[2] * DATA.k * s
	if fr - w >= r or fr <= l or ft - h >= t or ft <= b then
		return 0
	end
	return math.ceil((ft - b) / s) + GAP
end

local function Place(rec)
	local down = Drop()
	if down ~= rec.down then
		rec.down = down
		rec.holder:ClearAllPoints()
		rec.holder:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -down)
	end
end

-- the figure as the game's alerts have it now
local function Show(rec)
	local P = DATA.parts
	for i, slot in ipairs(DATA.slots) do
		local state = State(i)
		local t = rec.slots[i]
		local part = state and P[slot .. "_" .. state]
		if part then
			Lay(t, part)
			t:Show()
		else
			t:Hide()
		end
	end
	-- the main hand's sword (its state the weapon slot's), the fists over its grip
	local main = Holds(MAIN_SLOT) or State(WEAPON) ~= nil
	local mainState = State(WEAPON) or "iron"
	if main then
		Lay(rec.sword, P["sword_" .. mainState])
	end
	rec.sword:SetShown(main)
	-- the off hand: a shield, or a weapon (a second sword, mirrored, its grip on the left fist)
	local off = Holds(OFF_SLOT) or State(OFF_HAND) ~= nil
	local offState = State(OFF_HAND) or "iron"
	local weapon = off and OffhandWeapon()
	if weapon then
		local part, grip, f = P["sword_" .. offState], DATA.grips[offState], DATA.fists
		local w = (part[3] - part[1]) * part[7]
		Lay(rec.offSword, part, f[3] - (w - grip[1]), f[4] - grip[2], true)
	elseif off then
		Lay(rec.shield, P["shield_" .. offState])
	end
	rec.offSword:SetShown(weapon)
	rec.shield:SetShown(off and not weapon)
	-- (the iron fists over a sword's grip where the hands are not worn or broken: theirs are laid at the same level)
	rec.fists:SetShown((main or weapon) and State(HANDS) == nil)
end

-- the look on or off, after the game's SetAlerts (and at a switch); made the first time the figure shows in it
local function Apply()
	local on = DF.On()
	local rec = DF.rec
	if not rec then
		local ok, shown = pcall(frame.IsShown, frame)
		if not (on and ok and Safe.Value(shown)) then
			return
		end
		rec = Build()
	end
	if on ~= DF.on then
		DF.on = on
		rec.holder:SetShown(on)
		for _, region in ipairs(rec.game) do
			if on then
				Kit:Fade(region)
			else
				Kit:Unfade(region)
			end
		end
	end
	if on then
		Place(rec)
		Show(rec)
	end
end
DF.Apply = Apply

-- the minimap column laid again, Edit Layout closed, a layout put: the plaque's place again
local function Again()
	if DF.on and DF.rec then
		Place(DF.rec)
	end
end
DF.Again = Again

Perf.hooksecurefunc(frame, "SetAlerts", Apply)
Perf.HookScript(frame, "OnShow", Apply)   -- (Edit Mode's preview shows it without an alert)
MelloUI:On("look:effects", Apply, OWNER)
MelloUI:On("column", Again, OWNER)
MelloUI:On("editlayout", Again, OWNER)
MelloUI:On("editmodelayout", Again, OWNER)
