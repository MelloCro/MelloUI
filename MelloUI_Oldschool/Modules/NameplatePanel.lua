--------------------------------------------------------------------------------
-- MelloUI - Nameplate Panel
--
-- The nameplates (Blizzard_NamePlates: each NamePlateN's UnitFrame with its
-- health bar, cast bar and level indicator; Camelot's own health bar has no
-- border lines, only its backing) dressed in the painted kit
-- (Modules/Kit.lua) on the game's own layout, by the user's picks
-- (kit_raw/nameplate_catalog.png, 2026-09-21):
--   NP1 = P1: the health bar's backing -> the gem-capped bracket as the
--   bar's regions above the fill, the caps OUTSIDE the bar, the bar set in
--   by the arms after each of the game's own re-anchors (UpdateAnchors: the
--   fill cannot be re-anchored, so the bar ends where the gems begin); the
--   trough under the fill.
--   NC2: the cast bar's background -> the single rail at the raid frames'
--   0.8 with the stone body, as the bar's regions; its optional border faded.
--   Fixed: the level indicator's circle -> the orb (as the unit frames'
--   level circle), the level number on a dark disc inside the orb's ring
--   (0.15.0: the palette's inner panel, readable on any art and colour); the
--   name, texts, icons, target highlight, aggro FX and auras stay the game's
--   (the Nameplates tweak module keeps working).
--   Marks (0.15.0; Modules/KitMarks.lua, the option `marks`): an elite's,
--   rare's, rare elite's or boss's plate wears a metal line over its name
--   with a crest on it (since 2026-10-05: the user's look E; the plate
--   itself not in the metal any more), the game's own elite / rare icon
--   faded meanwhile.
-- Every size under a nameplate reads secret on this client: the brackets
-- are fitted from NamePlateSetupOptions, never from the frames.
-- Name Shade (0.13.7): the soft band behind the name is the Nameplates
-- module's since one-look D6 (its plate names, under Nameplate Tweaks; the
-- key stays this module's until stage G). This file keeps three things: the
-- Whole plate partners (a shadow partner under each piece, Kit:Shadow, while
-- the UI Shade's Nameplates area is on: Kit:ShadeOn("nameplates"), at its
-- Shade Strength), the name's place on the bracket (registered as the core's
-- placer, M:PlaceName) and the marks, on the core's name watch (FollowName).
-- Covers the group "nameplates". /npdump [frames|reps] (the target's plate).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("NameplatePanel")
local hooksecurefunc = Perf.hooksecurefunc
local Kit = MelloUI.Kit
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local bracketLeftOf = MelloUI.Kept.bracketLeftOf
local pieceNameOf = MelloUI.Kept.pieceNameOf

local SHADE_STRENGTH = 0.7   -- the Shade Strength slider's default

local M = MelloUI:RegisterModule("NameplatePanel", {
	title = "Nameplate Kit",
	desc = "Nameplates dressed in the painted kit: the health bar in the bracket, the cast bar on the single rail, the level circle on the orb.",
	-- (include: the options below sit under this row on UI Modifications' HUD tab)
	window = { label = "Nameplates", desc = "The nameplates' bars in the painted art.", tab = "HUD", include = true },
	enabledByDefault = true,
	-- (one look stage G, Q12: Name Shade is the Nameplates module's; the kit's
	-- own is the shade that follows its plate, plateShade -- its Whole plate
	-- until then; Core.lua's MERGES carries it)
	defaults = { plateShade = false, marks = true },
	options = {
		{ type = "toggle", key = "plateShade", name = "Whole Plate Shade",
		  desc = "The UI Shade follows the painted plate's whole shape." },
		{ type = "toggle", key = "marks", name = "Elite and Rare Marks",
		  desc = "Elites, rares and bosses get a metal crest over their name." },
	},
})

local skin = nil
local active = false

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number

local function Replace(region, opts)
	if not region then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Nameplates: no kit piece mapped for %s", tostring(key))
		end
		return nil
	end
	skin.reps[#skin.reps + 1] = rep
	if active then
		rep:Enable()
	end
	return rep
end

local function Option(key, fallback)
	local opts = NamePlateSetupOptions
	local v = opts and opts[key]
	if type(v) == "number" and not Secret(v) then
		return v
	end
	return fallback
end

-- The health bar set in by the bracket's arms (UpdateAnchors runs on every
-- acquire and option change, in combat too -- it is not a protected frame).
-- Its anchors are the game's own two (Blizzard_NamePlateUnitFrame.lua,
-- UpdateAnchors: TOPLEFT and BOTTOMRIGHT on the health container, offsets
-- from its setup options -- plain values), laid from those options, never
-- read back: a frame on a nameplate answers its anchors SECRET, and the
-- read-back gave up there, the bar keeping its whole width under the
-- bracket's caps (user, 2026-10-04: "the nameplate texture sometimes spills
-- under the border"; the name's anchors went the same way, CentreName).
-- (One table: the bars inset since the game's last layout, weak keys --
-- nothing written onto the game's bar.)
local Inset = { done = setmetatable({}, { __mode = "k" }) }
local NpSet   -- (2.1.58) the frame set's nameplate: below, after the bracket's own tables

-- the game's offsets of the bar on its container: TOPLEFT x, y, BOTTOMRIGHT x, y
function Inset.GamePoints()
	local opts = NamePlateSetupOptions
	local classic = opts and opts.useClassicHealthBar
	if classic and not Secret(classic) then
		local h, v = Option("horizontalScale", 1), Option("verticalScale", 1)
		return 3.5 * h, 0.5 * v, -20.75 * h, 0.5 * v
	end
	return 0, 0, 0, 0
end

-- the bar on its container, the bracket's arms in from each end and `m` in
-- from its top and bottom (0, 0, 0: the game's own)
function Inset.Lay(hb, container, armL, armR, m)
	local x1, y1, x2, y2 = Inset.GamePoints()
	hb:ClearAllPoints()
	hb:SetPoint("TOPLEFT", container, "TOPLEFT", x1 + armL, y1 - m)
	hb:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", x2 - armR, y2 + m)
end

-- Pixel perfect (user, 2026-10-04: "the nameplate texture sometimes spills
-- under the border", "i want it to be pixel perfect"): the bracket's solid
-- outline is fitted to the bar's height, so the fill's top and bottom lay ON
-- the rails' outer rows -- the art's soft edge -- and a pixel's rounding
-- showed the fill past them. The fill is set in by half the thinner rail
-- (its edges at the rails' centres, under solid metal) and the bracket
-- thickened by the same twice, so the border keeps its size and place.
-- The bracket's own fallback height (a plate's size can read secret) is
-- the bar's set-in height too.
function Inset.Margin(rep, h)
	local mid = rep.base and Kit.StripPieceName and Kit:Piece(Kit:StripPieceName(rep.base, "mid"))
	local box, open = mid and mid.box, mid and mid.open
	if not (box and open and box[4] > box[2]) then
		return 0
	end
	local rail = math.min(open[2] - box[2], box[4] - open[4])
	return math.max(rail, 0) / 2 * h / (box[4] - box[2])
end

-- (0.20.1, the user: "can we adjust the cast bar on the enemy and player nameplates to fit the width of the
-- nameplates?") The game lays the cast bar on the whole plate and sets only the health bar in (by the level frame on
-- its right, Blizzard_NamePlateUnitFrame.lua UpdateAnchors): the cast bar laid under the health bar at its width, as
-- far below it as the game's own layout puts it (the health bar's margin in its container, the game's spacing,
-- less the classic cast bar's half pixel), its height the game's (castBarHeight, SetHeight). From plain values, never
-- read back (a frame on a nameplate answers its anchors secret), after each of the game's UpdateAnchors (this file's
-- hook); the game's own anchoring back with the kit off (ApplyStyleAndAnchoring's, its next layout lays it again).
local CastFit = {}
-- (2.1.53) the cast bar the Nameplates module lays -- Own Plate Size, a place on its Designer's preview or its own
-- height: its M.LayCast, the preview's and the plates' one path -- is that module's, never fitted here
function CastFit.Theirs()
	local np = MelloUI:GetModule("Nameplates")
	return np ~= nil and type(np.OwnCast) == "function" and np.OwnCast() == true
end
function CastFit.Lay(uf, hb, rep)
	local cb = uf.CastBarsContainer and uf.CastBarsContainer.castBar
	if not (active and cb and hb) or CastFit.Theirs() then
		return
	end
	local m = (rep and type(rep.thicken) == "number" and not Secret(rep.thicken)) and rep.thicken / 2 or 0
	-- (the setup options read once, nothing made per layout)
	local opts = rawget(_G, "NamePlateSetupOptions")
	local spacing, vs = opts and opts.castBarToHealthBarSpacing, opts and opts.verticalScale
	spacing = (type(spacing) == "number" and not Secret(spacing)) and spacing or 0
	vs = (type(vs) == "number" and not Secret(vs)) and vs or 1
	local gap = m + spacing - 0.5 * vs
	cb:ClearAllPoints()
	cb:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -gap)
	cb:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, -gap)
end
function CastFit.Unlay(uf)
	local cb = uf.CastBarsContainer and uf.CastBarsContainer.castBar
	local parent = cb and cb:GetParent()
	if not parent or CastFit.Theirs() then
		return
	end
	cb:ClearAllPoints()
	local opts = NamePlateSetupOptions
	local classic = opts and opts.useClassicCastBar
	if classic and not Secret(classic) then
		local h, v = Option("horizontalScale", 1), Option("verticalScale", 1)
		cb:SetPoint("TOPLEFT", parent, "TOPLEFT", 20.75 * h, 0.5 * v)
		cb:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -3.5 * h, 0.5 * v)
	else
		cb:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
		cb:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
	end
end

-- refit: the bracket refitted here (the game's layout refits it itself, just after)
local function InsetHealthBar(hb, rep, container, refit)
	-- once per game layout (the game's next UpdateAnchors clears it: a second
	-- pass would inset the bar twice)
	if not (active and rep.GetArms and container) or Inset.done[hb] then
		return
	end
	local armL, armR = rep:GetArms()
	if Secret(armL) or Secret(armR) or type(armL) ~= "number" or type(armR) ~= "number" then
		return
	end
	local h = Option("healthBarHeight", 12)
	local m = Inset.Margin(rep, h)
	-- (2.1.58: the frame set's painting -- the bar at the game's own size, the painting round it: no arms, no set-in)
	if NpSet.Worn(rep.melloPlate) then
		armL, armR, m = 0, 0, 0
	end
	Inset.done[hb] = true
	Inset.Lay(hb, container, armL, armR, m)
	rep.thicken, rep.fitHeight = 2 * m, h - 2 * m
	if refit then
		rep:Refit()
	end
end

--------------------------------------------------------------------------------
-- One pixel grid for the whole plate (user, 2026-10-04: "the Actual
-- Healthbar, the Border, the Round border, its background, the level text
-- and the name text are all separate entities and moving independently,
-- the Default one is static, and everything moves unified"). The game's
-- plate rounds its layout to the nearest pixel, every frame and region of
-- it, once, at its making (Blizzard_NamePlateUnitFrame.lua OnLoad:
-- PixelUtil.SetRoundLayoutToNearestPixelRecursively); what MelloUI adds to a
-- plate later -- the bracket and its trough, the level ring and its disc,
-- the name shade, the marks -- kept its own sub-pixel layout and
-- slid against the game's rounded parts as the plate moved. The plate's
-- tree is rounded again after the game lays it out (UpdateAnchors: its
-- acquire and option changes, never per frame), walked by varargs (no
-- table made), only what is not rounded yet set; a value read secret is
-- left alone.
--------------------------------------------------------------------------------
local Round = { DEPTH = 6 }

function Round.One(r)
	local ok, on = pcall(r.GetRoundLayoutToNearestPixel, r)
	if ok and not Secret(on) and on == false then
		pcall(r.SetRoundLayoutToNearestPixel, r, true)
	end
end

function Round.Regions(...)
	for i = 1, select("#", ...) do
		Round.One((select(i, ...)))
	end
end

function Round.Children(depth, ...)
	for i = 1, select("#", ...) do
		Round.Tree((select(i, ...)), depth)
	end
end

-- a call's results when it went through, else none
function Round.Ok(ok, ...)
	if ok then
		return ...
	end
end

-- (a forbidden frame -- the plate's aura icons, Blizzard_AuraContainerFrameProviders
-- -- is never touched: any call on it from our code raises, 2026-10-04)
function Round.Tree(frame, depth)
	if not (frame and frame.GetRoundLayoutToNearestPixel) then
		return
	end
	local okF, forbidden = pcall(frame.IsForbidden, frame)
	if not okF or Secret(forbidden) or forbidden then
		return
	end
	-- (nor a protected one: no secure frame's layout from here -- the hard rules)
	local okP, protected = pcall(frame.IsProtected, frame)
	if not okP or Secret(protected) or protected then
		return
	end
	Round.One(frame)
	if frame.GetRegions then
		Round.Regions(Round.Ok(pcall(frame.GetRegions, frame)))
	end
	if depth < Round.DEPTH and frame.GetChildren then
		Round.Children(depth + 1, Round.Ok(pcall(frame.GetChildren, frame)))
	end
end

local nameSpanOf = setmetatable({}, { __mode = "k" })   -- [unit frame] = the frame its name is centred in
local centredStyle = setmetatable({}, { __mode = "k" })   -- [name] = the style whose anchors to put back
-- The name centred on the bracket (user, 2026-09-22: it sat to the right):
-- the game centres it on the whole health container, but with the classic
-- bar style it insets the bar itself unevenly (3.5 px left, 20.75 px right,
-- room for the level circle) and the bracket sits on the bar. Only the
-- name-above-the-bar layout is touched; the game's anchors are kept for
-- the restore.
local function CentreName(uf, hb, rep)
	local name = uf.name
	if not (active and name and rep.GetArms) then
		return
	end
	-- (2.1.24) a name the Nameplate Designer placed: its place, never centred here (the core lays it)
	local plates = MelloUI:GetModule("Nameplates")
	-- (2.1.83: the plate's own kind's -- an enemy's, a friendly NPC's, a friendly player's)
	if plates and plates.PartPlace and plates.PartPlace("name", plates.KindOf and plates.KindOf(uf) or nil) then
		centredStyle[name] = nil
		plates:PlaceName(uf)
		return
	end
	-- the game's layout comes from its setup options (plain values); the
	-- name's own anchors read SECRET on this client (user, 2026-09-22,
	-- /npdump: "first=? to ?", so the earlier read-then-move never ran)
	local styles = NamePlateConstants and NamePlateConstants.NAME_ANCHOR_STYLES
	local style = Option("unitNameAnchorStyle", styles and styles.InsideHealthBar or 1)
	if not styles or style == styles.InsideHealthBar then
		return   -- the name inside the bar: the game's
	end
	-- (2.1.58, the test in a real client: at a taller plate the name sat on the frame set's top rail) the frame set's
	-- painting: the name centred over the whole painting (socket and all), its foot a gap over the painting's top
	local set = NpSet.of[uf]
	if set and set.laid then
		local span = nameSpanOf[uf]
		if not span then
			span = CreateFrame("Frame", nil, uf)
			span:EnableMouse(false)
			nameSpanOf[uf] = span
		end
		local lift = plates and plates.NameLift and plates:NameLift(uf) or 0
		local y = Option("healthBarToNameAboveSpacing", 2) - 1 + lift
		centredStyle[name] = style
		span:ClearAllPoints()
		span:SetPoint("TOPLEFT", set.strip.box, "TOPLEFT", 0, 0)
		span:SetPoint("RIGHT", set.strip.box, "RIGHT", 0, 0)
		name:ClearAllPoints()
		name:SetPoint("BOTTOMLEFT", span, "TOPLEFT", 0, y)
		name:SetPoint("BOTTOMRIGHT", span, "TOPRIGHT", 0, y)
		name:SetJustifyH("CENTER")
		return
	end
	-- the artwork's ends: the bracket's two caps (they stand outside the
	-- bar); the name spans them, centred, so it sits on the painted
	-- middle whatever the arms and the bar's own insets are
	local strip = rep.strip
	local capL, capR = strip and strip.capL, strip and strip.capR
	if not (capL and capR) then
		return
	end
	-- the name stands on the mid's painted rail, not on the caps' canvas top:
	-- the gems reach above the rail by a share of the bracket's scale, so a
	-- fixed nudge (-10, user 2026-09-22) fitted one plate size only and sank
	-- the name into the bar on the small ones (user, 2026-09-23: size 1)
	local mid = Kit:Piece(Kit:StripPieceName(strip.base, "mid", strip.state))
	local railTop = (mid and mid.box and mid.box[2] or 14) * (strip.scale or 1)
	-- (0.18.5: raised over the target's combo points where the Nameplates
	-- module lays them, M:NameLift)
	local lift = plates and plates.NameLift and plates:NameLift(uf) or 0
	local y = Option("healthBarToNameAboveSpacing", 2) - railTop + lift
	centredStyle[name] = style   -- what to put back (the style's own anchors)
	-- the span the name is centred on: from the left cap to the level
	-- orb's outer edge where the game shows the orb (it stands past the
	-- right cap; user, 2026-09-22: "centre it on the bracket plus orb"),
	-- else to the right cap. A helper frame carries the span (its top is
	-- the cap's top, its right the orb's right: no edge set twice).
	local span = nameSpanOf[uf]
	if not span then
		span = CreateFrame("Frame", nil, uf)
		span:EnableMouse(false)
		nameSpanOf[uf] = span
	end
	-- (0.16.0: the level circle sits on the right cap's diamond, HangLevel:
	-- the bracket is the whole plate, gem to gem)
	span:ClearAllPoints()
	span:SetPoint("TOPLEFT", capL, "TOPLEFT", 0, 0)
	span:SetPoint("RIGHT", capR, "RIGHT", 0, 0)
	name:ClearAllPoints()
	name:SetPoint("BOTTOMLEFT", span, "TOPLEFT", 0, y)
	name:SetPoint("BOTTOMRIGHT", span, "TOPRIGHT", 0, y)
	name:SetJustifyH("CENTER")
end

-- The game's anchors for the style back (as UpdateAnchors lays them; the
-- game's next UpdateAnchors on the plate lays them itself anyway): the
-- Nameplates module's one place for them (M:LayGameName), with its lift
-- where the target's combo points stand (0.18.5).
local function UncentreName(uf)
	local name = uf.name
	if not (name and centredStyle[name]) then
		return
	end
	centredStyle[name] = nil
	local plates = MelloUI:GetModule("Nameplates")
	if plates and plates.LayGameName then
		plates:LayGameName(uf, plates.NameLift and plates:NameLift(uf) or 0)
	end
end

local bracketRepOf = setmetatable({}, { __mode = "k" })   -- [unit frame] = its health bar's bracket rep

--------------------------------------------------------------------------------
-- (2.1.58) The frame set's nameplate (Oldschool > Borders' Frame Set: Modules/KitSets.lua; the user, 2026-11-17:
-- "Unitframe, Personal Resource, Nameplates, Chat Oldschool ... all generated as 1 texture, which are scalable
-- horizontally and Vertically", "dont cut them off"): while a set's numbers are there the health bar wears its
-- painting -- ONE texture round the bar (Sets.Strip, kind "np"), its ends whole at the bar's height, its plain middle
-- stretched, the level in its round socket at the end -- in the bracket's place (its three pieces and
-- its trough at alpha 0; the name stays the bracket's machinery). The bar keeps the game's own size, as in the modern look (the
-- user, 2026-11-17, Modern's plate beside Oldschool's: "the size does not match"): the painting stands round it, its
-- socket over the level's room. Anchors only: every size under a plate reads secret, the depth is the plate's own
-- height as the Nameplates module lays it (Own Plate Size's or the game's)
--------------------------------------------------------------------------------
NpSet = { of = setmetatable({}, { __mode = "k" }), LENGTH = 1000 }   -- [unit frame] = { strip, hb, rep, laid }
local levelOrbOf   -- [unit frame] = its level orb's rep (made below, with the level circle)

-- (2.1.108; Lively on Discord, 2026-12-01: "was just editing the nameplates of enemies and noticed the level badge cant
-- be moved. I can resize it which works and moves it out of the border. when I went to move the number back in it
-- doesn't actually do anything") The Nameplate Designer gave this plate's level badge a place of its own (its kind's:
-- Modules/Nameplates.lua's PartPlace): the level frame is the Nameplates module's to lay then -- its place and its
-- size, the frame's scale -- so its parts stay on their template places inside it and move and grow with it, as the
-- designer's sample shows. Hung on the kit's art (the painting's socket, the bracket's gem) they stood still when the
-- frame moved, and the frame's scale pushed them off the art.
function NpSet.LevelPlaced(uf)
	local np = MelloUI:GetModule("Nameplates")
	if not (np and type(np.PartPlace) == "function" and type(np.KindOf) == "function") then
		return false
	end
	return np.PartPlace("level", np.KindOf(uf)) ~= nil
end

function NpSet.Data()
	return active and Kit.Sets and Kit.Sets.Data() or nil
end

-- the bar's height as the plates lay it (the Nameplates module's: Own Plate Size's Plate Height, else the game's)
function NpSet.Depth()
	local np = MelloUI:GetModule("Nameplates")
	local h = np and type(np.BarHeight) == "function" and np.BarHeight() or nil
	return (type(h) == "number" and not Secret(h) and h > 0) and h or Option("healthBarHeight", 12)
end

function NpSet.Make(uf, hb, rep, layer, sublevel)
	if not Kit.Sets or NpSet.of[uf] then
		return
	end
	local strip = Kit.Sets.Strip(hb, layer, sublevel)
	strip:Ground(true)
	-- (the user, 2026-11-17: "the old targeting red borders highlight needs to be removed and a new one added, i want
	-- outer glow on the nameplates of the targeted mob matching the shape of each nameplate type") the target's glow:
	-- the painting's outline glowing, cut and scaled with it (Sets.Strip's Glow)
	NpSet.of[uf] = { strip = strip, hb = hb, rep = rep, target = strip:Glow(hb, "BACKGROUND", -6) }
	local hover = Kit.Sets and MelloUI.FrameHover and MelloUI.FrameHover.plates and MelloUI.FrameHover.plates.of[uf]
	if hover then
		NpSet.Hover(uf, hover)
	end
end

-- (Mouseover Highlight, MelloUI.FrameHover: its frame on this plate, shown and hidden by it) the painting's glow in
-- the hover colour in that frame, its pixel lines put out while the painting dresses the plate
function NpSet.Hover(uf, o)
	local e = NpSet.of[uf]
	if not (e and o) then
		return
	end
	if not e.hoverFrame then
		e.hoverFrame = o
		e.hover = e.strip:Glow(o, "BACKGROUND", 0)
	end
	NpSet.HoverLook(e)
end

-- the hover frame's own lines (every region of it but the glow's) seen or put out
local function HoverLines(e, a, ...)
	for i = 1, select("#", ...) do
		local r = select(i, ...)
		if r ~= e.hover.t and r ~= e.hover.box then
			r:SetAlpha(a)
		end
	end
end

function NpSet.HoverLook(e)
	if not e.hoverFrame then
		return
	end
	e.strip:GlowState(e.hover, e.laid and "hover" or nil)
	HoverLines(e, e.laid and 0 or 1, e.hoverFrame:GetRegions())
end

-- whether the painting dresses this plate now (the bar then keeps the game's own size: no bracket arms)
function NpSet.Worn(uf)
	local e, set = NpSet.of[uf], NpSet.Data()
	return (e and set and set.np) and true or false
end

-- the bracket's own pieces shown (no set) or put out (the set's painting in their place)
function NpSet.Pieces(rep, shown)
	local strip = rep and rep.strip
	if strip then
		local a = shown and 1 or 0   -- (each piece by name: no list made per call)
		if strip.capL then
			strip.capL:SetAlpha(a)
		end
		if strip.mid then
			strip.mid:SetAlpha(a)
		end
		if strip.capR then
			strip.capR:SetAlpha(a)
		end
	end
	-- (the user's picture, 2026-11-17: "what are these lines inside of the nameplate, behind the HP bar?") the bracket's
	-- trough with its pieces: its rim lines showed in the painting's see-through hole wherever health was missing; the
	-- painting's own ground (Sets.Strip's Ground) is the bar's ground there
	local trough = rep and rep.trough
	if trough then
		trough:SetAlpha(shown and 1 or 0)
	end
end

function NpSet.Lay(uf)
	local e = NpSet.of[uf]
	if not e then
		return false
	end
	local set = NpSet.Data()
	e.laid = set ~= nil and e.strip:Lay(set, "np", e.hb, NpSet.Depth(), NpSet.LENGTH) or false
	if not e.laid then
		e.strip:Hide()
	end
	NpSet.Pieces(e.rep, not e.laid)
	NpSet.HoverLook(e)
	-- (the target's glow as the game's own highlight stands now: a plate laid after its Show)
	local sel = e.hb.selectedBorder
	local okS, shown = false, nil
	if e.laid and sel then
		okS, shown = pcall(sel.IsShown, sel)
	end
	e.strip:GlowState(e.target, (okS and not Secret(shown) and shown) and "target" or nil)
	-- (the level into the painting's socket now: the level circle may have been hung before the painting was laid;
	-- 2.1.108: never a badge the designer placed)
	local lf = uf.PlayerLevelDiffFrame
	if e.laid and lf and lf.playerLevelDiffIcon and not NpSet.LevelPlaced(uf) then
		NpSet.Level(uf, lf.playerLevelDiffIcon, lf.playerLevelDiffText, lf.selectedBorder)
	end
	return e.laid
end

-- the level number in the painting's socket (the kit's orb put out there), true when laid so
function NpSet.Level(uf, icon, text, ring)
	local e = NpSet.of[uf]
	local x0, y0, x1, y1, at
	if e and e.laid then
		x0, y0, x1, y1, at = e.strip:Badge()
	end
	local orb = levelOrbOf and levelOrbOf[uf]
	if orb and orb.tex then
		orb.tex:SetAlpha(x0 and 0 or 1)
	end
	if not x0 then
		return false
	end
	icon:ClearAllPoints()
	icon:SetPoint("TOPLEFT", e.hb, at, x0, -y0)
	icon:SetPoint("BOTTOMRIGHT", e.hb, at, x1, -y1)
	if text then
		text:ClearAllPoints()
		text:SetPoint("CENTER", icon, "CENTER", 0, 0)
	end
	if ring then
		ring:ClearAllPoints()
		ring:SetPoint("TOPLEFT", icon, "TOPLEFT", -2, 2)
		ring:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 2, -2)
	end
	return true
end
--------------------------------------------------------------------------------
-- (2.1.71; the user, 2026-11-22: "our nameplates in the nameplate preview dont match the actual nameplate look
-- depending on the selected theme or modifications") The Nameplate Designer's sample (Modules/Nameplates.lua's
-- 'nameplate' kind) in this kit's dress, by the live plates' own pieces: the frame set's painting round its health
-- bar (Sets.Strip, kind "np", at the bar's height as the Nameplates module lays it -- NpSet.Lay's numbers), the level
-- number in its socket (NpSet.Level's), your target's glow (the sample shows your target), the game's art under it
-- put out. The kit off, or a set with no nameplate: the sample's own, the game's art. Dressed through the preview's
-- one seam (CP.OnDress: as the sample is made, and again when this module or a border kind changes), laid after each
-- of the sample's paints (its `dressLay`, called by the stage's Paint: the sample's size is laid there)
--------------------------------------------------------------------------------
local Sample = { of = setmetatable({}, { __mode = "k" }) }   -- [sample] = { strip, target }

-- the game's art of the sample (its backing, the dimming band, the target outline, the level circle) seen or put out
function Sample.Art(f, a)
	f.bg:SetAlpha(a)
	f.deselected:SetAlpha(a)
	f.border:SetAlpha(a)
	f.level:SetAlpha(a)
end

function Sample.Lay(f)
	local e = Sample.of[f]
	local set = NpSet.Data()
	local laid = false
	if e and set and set.np then
		laid = e.strip:Lay(set, "np", f.bar, f.barH or NpSet.Depth(), NpSet.LENGTH) and true or false
	end
	if e then
		if not laid then
			e.strip:Hide()
		end
		e.strip:GlowState(e.target, laid and "target" or nil)
	end
	-- (the painting's place, which the sample grows round: its ends reach past the bar)
	f.dressBox = laid and e.strip.box or nil
	Sample.Art(f, laid and 0 or 1)
	if not laid then
		return
	end
	local x0, y0, x1, y1, at = e.strip:Badge()
	if x0 then
		f.level:ClearAllPoints()
		f.level:SetPoint("TOPLEFT", f.bar, at, x0, -y0)
		f.level:SetPoint("BOTTOMRIGHT", f.bar, at, x1, -y1)
	end
end

function Sample.Dress(f)
	if type(f) ~= "table" or not (f.bar and f.bg and f.level) then
		return
	end
	local e = Sample.of[f]
	if active and Kit.Sets then
		if not e then
			local strip = Kit.Sets.Strip(f.bar)
			strip:Ground(true)
			e = { strip = strip, target = strip:Glow(f.bar, "BACKGROUND", -6) }
			Sample.of[f] = e
		end
		f.dressLay = Sample.Lay
		Sample.Lay(f)
		return
	end
	f.dressLay, f.dressBox = nil, nil
	if e then
		e.strip:Hide()
		e.strip:GlowState(e.target, nil)
	end
	Sample.Art(f, 1)
end
M.Sample = Sample   -- (the tests)

do
	local CP = MelloUI.ConfigPreview
	if CP and CP.OnDress then
		CP.OnDress("nameplate", Sample.Dress, { owner = "NameplatePanel", topics = { "border" } })
	end
end

-- A plate's name laid again where the kit lays it (CentreName, with the
-- Nameplates module's lift): true while the kit holds the name, false when
-- the game's own anchors do (the kit off, a plate it has not dressed, the
-- name inside the bar). For the Nameplates module's combo points (0.18.5).
function M:PlaceName(uf)
	local rep = uf and bracketRepOf[uf]
	local hb = uf and uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar
	if not (active and rep and hb and uf.name) then
		return false
	end
	CentreName(uf, hb, rep)
	return centredStyle[uf.name] ~= nil
end

-- the bracket's units per the units of `region`'s frame (its scale against
-- the frame the region is drawn on: the level frame, the name's), 1 where a
-- scale raises or reads secret
local function StripRatio(strip, region)
	local okB, sb = pcall(strip.GetEffectiveScale, strip)
	local okP, parent = pcall(region.GetParent, region)
	local okO, so = false, nil
	if okP and type(parent) == "table" then
		okO, so = pcall(parent.GetEffectiveScale, parent)
	end
	if okB and okO and not Secret(sb) and not Secret(so) and type(sb) == "number" and type(so) == "number" and so > 0 then
		return sb / so
	end
	return 1
end

-- The level circle ON the right cap's diamond, covering it (user, 2026-09-30:
-- "the circle where the level is ... should be on top of the right diamond
-- exactly to cover it up"). The game's level frame stays where the game
-- lays it (its own layout reads that frame's anchor to size the bar); only
-- its parts move, which the game lays once from its template and never again
-- (Blizzard_NamePlates/Camelot/Blizzard_NamePlateLevelFrame.xml): the circle
-- centred on the diamond at the orb's size (the kit's orb and its disc
-- follow it, the skull hangs on it), the number on the circle, the target
-- ring round the circle as the template has it round the frame. The
-- template's places back when the kit comes off. The diamond's centre:
-- GEM_R of the right cap's width in from its right end (bars/frame_cap_r,
-- measured: its widest column), at the cap's middle height.
local GEM_R = 0.24

local function HangLevel(uf, on)
	local lf = uf.PlayerLevelDiffFrame
	local icon = lf and lf.playerLevelDiffIcon
	if not icon then
		return
	end
	local text, ring = lf.playerLevelDiffText, lf.selectedBorder
	if on and NpSet.LevelPlaced(uf) then
		-- (2.1.108) a badge with a place of its own: its parts on the template's places inside the level frame (below),
		-- which the Nameplates module lays. The kit's orb is the badge there -- but for the frame set's painting, whose
		-- socket is the badge: the number alone moves then, as the designer's sample shows it
		local orb, e = levelOrbOf[uf], NpSet.of[uf]
		if orb and orb.tex then
			orb.tex:SetAlpha((e and e.laid) and 0 or 1)
		end
		on = false
	end
	if on and NpSet.Level(uf, icon, text, ring) then
		return
	end
	local bracket = bracketRepOf[uf]
	local strip = bracket and bracket.strip
	local h = strip and strip.height
	if on and strip and strip.capR and type(strip.wr) == "number" and type(h) == "number" and h > 0 then
		local ratio = StripRatio(strip, icon)
		icon:ClearAllPoints()
		-- (0.20.1, the user: "the level circle should move a bit more to the right", then "is still covering the
		-- health bar") a library Nameplate Border has no gem to sit on: the circle stands past the bar's right end,
		-- in the level frame's own room, its left edge on the bar's end (over the border's right rail, which joins it)
		local lib = bracket.libraryStyle and bracket.libraryBorder
		if lib then
			icon:SetPoint("LEFT", bracket.rect, "RIGHT", 0, 0)
		else
			icon:SetPoint("CENTER", strip.capR, "RIGHT", -strip.wr * GEM_R * ratio, 0)
		end
		icon:SetSize(h * ratio, h * ratio)
		if text then
			text:ClearAllPoints()
			text:SetPoint("CENTER", icon, "CENTER", 0, 0)
		end
		if ring then
			ring:ClearAllPoints()
			ring:SetPoint("TOPLEFT", icon, "TOPLEFT", -3, 4)
			ring:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 3, -4)
		end
		return
	end
	-- the template's places
	icon:ClearAllPoints()
	icon:SetPoint("TOPLEFT", lf, "TOPLEFT", 0, 0)
	icon:SetPoint("BOTTOMRIGHT", lf, "BOTTOMRIGHT", 0, 0)
	if text then
		text:ClearAllPoints()
		text:SetPoint("CENTER", lf, "CENTER", 0, 0)
	end
	if ring then
		ring:ClearAllPoints()
		ring:SetPoint("TOPLEFT", lf, "TOPLEFT", -3, 4)
		ring:SetPoint("BOTTOMRIGHT", lf, "BOTTOMRIGHT", 3, -4)
	end
end

NpSet.Hang = HangLevel   -- (2.1.108: the settings' listener, made before this function, and the tests)

local orbScaleOf = setmetatable({}, { __mode = "k" })   -- [unit frame] = its level orb's scale
levelOrbOf = setmetatable({}, { __mode = "k" })   -- [unit frame] = its level orb's rep (declared with NpSet, above)
-- The level circle as tall as the bracket, gem to gem (user, 2026-09-23:
-- "cap the level circle to the bar height"): the game grows its level frame
-- faster than the bar with each nameplate size, so the orb dwarfed the bar
-- on the large sizes. Sized from the bracket's own height (a plain number,
-- where a plate's frames read secret), across any scale between the bar and
-- the level frame; again on each of the game's layouts (each scale read on
-- its own pcall, no closure: no garbage per layout, backlog B11).
local function FitLevelOrb(uf)
	local orb, bracket = levelOrbOf[uf], bracketRepOf[uf]
	local strip = bracket and bracket.strip
	local tex = orb and orb.tex
	local h = strip and strip.height
	if not (tex and type(h) == "number" and h > 0) then
		return
	end
	local ratio = StripRatio(strip, tex)
	tex:SetSize(h * ratio, h * ratio)
	HangLevel(uf, active)
	-- the orb's scale (UI units per painted px), for its shadow partner's
	-- reach on "Whole plate" (the name shade, below)
	local piece = pieceNameOf[tex] and Kit:Piece(pieceNameOf[tex])
	if piece and piece.w > 0 then
		orbScaleOf[uf] = h * ratio / piece.w
		Kit:ShadowFit(tex, orbScaleOf[uf])
	end
end

--------------------------------------------------------------------------------
-- The name shade (user, 2026-09-25, sketches A and B): the band behind each
-- plate's name is the Nameplates module's since one-look D6 (its plate names:
-- one band as long as the name, on the core's measure, in both looks, under
-- Nameplate Tweaks). This file keeps the Whole plate partners: a shadow
-- partner (Kit:Shadow) under each of the plate's own pieces -- the bracket's
-- caps and rail, the level orb, a mark's pieces -- so the UI Shade follows
-- the plate's shape: round the orb, a diamond round each end gem, a soft rim
-- along the rail. Made once per plate frame when the setting first asks for
-- them (a crowd's a few plates a frame: the core's one budget and hold queue)
-- and kept as the plates recycle. Anchors only: every size under a plate
-- reads secret. The partners follow their pieces. No script, no per-frame
-- work: their strength (the UI Shade's) is one pass over the dressed plates,
-- on the bus's 'shade'.
--------------------------------------------------------------------------------

local PARTNER = { colour = "innerPanel" }   -- Kit:Shadow's options (read once: one table for all)

-- the kit's shade: Whole Plate Shade on (one look Q12), else none of its own
-- (the name's band is the Nameplates module's Name Shade)
local function ShadeMode()
	return (M.db and M.db.plateShade == true) and "plate" or "off"
end

-- (0.16.0: the UI Shade's Shade Strength, one for the whole UI: the Whole
-- plate partners'; 0.19.4: never the name band's)
local function ShadeStrength()
	local v = Kit.ShadeStrength and Kit:ShadeStrength()
	v = Num(v)
	if not v then
		return SHADE_STRENGTH
	end
	return v < 0 and 0 or v > 1 and 1 or v
end

--------------------------------------------------------------------------------
-- The marks (0.15.0; the mark on top since 2026-10-05: the user's pick of
-- MelloUI-BuildData/output/rank_sketch, look E -- "dont recolor the
-- nameplates themselves ... just the metal line with the icon on it" -- a
-- boss's line the ornate one, winged at both ends; docs/plans/
-- rank-marks-top.md): an elite's, rare's, rare elite's or boss's plate wears
-- a metal line over its name with the crest on its middle (Kit:MarkTop: an
-- elite's gold, crowned and winged; a rare's silver with a star; a rare
-- elite's silver line with gold ends and a gold crest on silver wings; a
-- boss's red-bronze scrollwork with a skull, wings on the line's ends). The
-- plate itself is never in the metal (its left cap and level orb plain since
-- 2026-10-05). One system with the unit frames' marks (Modules/KitMarks.lua:
-- Kit:MarkOf). The pieces are made on the plate's first marked unit (a crowd
-- of plain units makes none), on the name's frame: the crest, the line in two
-- halves stretched between its two ends and the crest, a boss's beads on the
-- halves' middles; hung by the name's top corners while the kit centres the
-- name on the bracket (the name then spans it), else by the health bar's; and
-- sized from the bracket's height (a plain number; every size under a plate
-- reads secret). The game's own elite / rare icon is faded meanwhile (one
-- mark a plate). Told by the game's own plate added (a recycled plate is
-- marked again), UNIT_CLASSIFICATION_CHANGED and INSTANCE_ENCOUNTER_ENGAGE_UNIT
-- (an encounter's boss units changed: a boss unit is a boss), registered only
-- while the kit and the option are on.
--------------------------------------------------------------------------------
-- The mark's geometry, in bracket heights (the sketch's numbers on the user's
-- plate, whose bracket is about 33 px): the pieces are painted at unit px per
-- sketch px (Tools/kit_marks.py TOP_UNIT: the crest's disc, 19 across, is 64
-- painted); the ends `inset` in from the name's span (the health bar's:
-- insetBar), the line's middle `lift` over the name's top (the bar's:
-- liftBar), the crest's middle `crest` over the line's, a boss's bead `bead`
-- out from its half's middle
local TOP = { ref = 33, unit = 64 / 19, inset = 36 / 33, insetBar = 6 / 33, lift = 6 / 33, liftBar = 10 / 33,
	crest = 1 / 33, bead = 6 / 33 }
-- the pieces in the order they draw (the line under its ends, the beads and
-- the crest), and the ones that get a shade partner (not the thin line)
local TOP_PARTS = { "lineL", "lineR", "beadL", "beadR", "endL", "endR", "crest" }
local TOP_SUB = { lineL = 0, lineR = 0, beadL = 1, beadR = 1, endL = 2, endR = 2, crest = 3 }
local TOP_SHADED = { "beadL", "beadR", "endL", "endR", "crest" }
-- the game's own icons for what the mark says (Blizzard_NamePlateClassificationFrame)
local GAME_MARKS = { ["nameplates-icon-elite-gold"] = true, ["nameplates-icon-elite-silver"] = true,
	["UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Star"] = true }

-- (Kit.WearMark: the marks' system, Modules/KitMarks.lua, is loaded -- a
-- world without it, as a test's, shows no marks)
local function MarksOn()
	return active and Kit.WearMark ~= nil and M.db ~= nil and M.db.marks ~= false
end

local markFaded = setmetatable({}, { __mode = "k" })   -- [icon] = true: the game's mark held at alpha 0
-- the game's own elite / rare icon faded while the mark says it (put back
-- when the mark goes; a PvP icon in its place is left alone)
local function GameMark(uf, ours)
	local frame = uf.ClassificationFrame
	local icon = type(frame) == "table" and frame.classificationIndicator
	if type(icon) ~= "table" then
		return
	end
	if ours then
		local atlas = frame.classificationAtlasElement
		ours = type(atlas) == "string" and not Secret(atlas) and GAME_MARKS[atlas] or false
	end
	if ours then
		if not markFaded[icon] then
			markFaded[icon] = true
			icon:SetAlpha(0)
		end
	elseif markFaded[icon] then
		markFaded[icon] = nil
		icon:SetAlpha(1)
	end
end

-- what the mark hangs on, with its ends' inset and the line's lift: the name
-- while the kit centres it on the bracket (it spans the bracket then), else
-- the health bar
local function TopBase(uf)
	local name = uf.name
	if name and centredStyle[name] ~= nil then
		return name, TOP.inset, TOP.lift
	end
	local container = uf.HealthBarsContainer
	return container and container.healthBar, TOP.insetBar, TOP.liftBar
end

local topOf = setmetatable({}, { __mode = "k" })   -- [unit frame] = its top parts (the marks)
-- the mark's pieces hung (again only when what they hang on or the bracket's
-- height changed): the ends by the base's top corners, the crest by its top
-- middle, the line's halves between the ends and the crest, a boss's beads on
-- the halves' middles
local function HangTop(uf)
	local top = topOf[uf]
	local h = top and top.h
	if not h then
		return
	end
	local base, inset, lift = TopBase(uf)
	if not base or (top.base == base and top.hungAt == h) then
		return
	end
	top.base, top.hungAt = base, h
	local y, dy, p = lift * h, TOP.crest * h, top.parts
	for _, key in ipairs(TOP_PARTS) do
		p[key]:ClearAllPoints()
	end
	p.endL:SetPoint("CENTER", base, "TOPLEFT", inset * h, y)
	p.endR:SetPoint("CENTER", base, "TOPRIGHT", -inset * h, y)
	p.crest:SetPoint("CENTER", base, "TOP", 0, y + dy)
	p.lineL:SetPoint("LEFT", p.endL, "CENTER", 0, 0)
	p.lineL:SetPoint("RIGHT", p.crest, "CENTER", 0, -dy)
	p.lineR:SetPoint("LEFT", p.crest, "CENTER", 0, -dy)
	p.lineR:SetPoint("RIGHT", p.endR, "CENTER", 0, 0)
	p.beadL:SetPoint("CENTER", p.lineL, "CENTER", -TOP.bead * h, 0)
	p.beadR:SetPoint("CENTER", p.lineR, "CENTER", TOP.bead * h, 0)
end

local markOf = setmetatable({}, { __mode = "k" })   -- [unit frame] = the kit's mark it wears
-- the mark shows while the kit and the option are on, the plate's unit is
-- marked and the game shows the name (the beads with a boss's line only).
-- Run on the name's show and hide changes (the Nameplates module's name
-- watch, FollowName) and the mark's changes only, never per update; without
-- that module the marks stay hidden
local function SyncTop(uf)
	local top = topOf[uf]
	if not top then
		return
	end
	local np = MelloUI:GetModule("Nameplates")
	local marked = MarksOn() and markOf[uf] ~= nil
	-- (2.1.58: a frame set's plate shows the rank on its socket -- the top mark away, the game's own icon still faded)
	local set = NpSet.of[uf]
	if set and set.laid then
		for _, key in ipairs(TOP_PARTS) do
			if top.parts[key]:IsShown() then
				top.parts[key]:Hide()
			end
		end
		GameMark(uf, marked)
		return
	end
	local want = (marked and top.pieces ~= nil and (np and np:NameShownOn(uf))) and true or false
	local beads = want and top.pieces.bead ~= nil
	for _, key in ipairs(TOP_PARTS) do
		local tex = top.parts[key]
		local on = want
		if key == "beadL" or key == "beadR" then
			on = beads
		end
		if tex:IsShown() ~= on then
			tex:SetShown(on)
		end
	end
	GameMark(uf, want)
end

-- The game picks its icon in its own UNIT_CLASSIFICATION_CHANGED handler (the
-- plate's ClassificationFrame), which may run after ours and would show its
-- icon beside the mark; a raid mark taken off brings it back too. So the
-- fade is looked at again each time the game has picked it (hooked once, on
-- the plate's first mark: a plate without one has nothing to fade)
local markPlateOf = setmetatable({}, { __mode = "k" })   -- [classification frame] = its unit frame (hooked once)
local OnGameClassification = Perf.Shared("UpdateClassificationIndicator on a nameplate (its mark)", function(frame)
	local uf = markPlateOf[frame]
	if uf then
		SyncTop(uf)
	end
end)
local function WatchGameMark(uf)
	local frame = uf.ClassificationFrame
	if type(frame) == "table" and not markPlateOf[frame] and type(frame.UpdateClassificationIndicator) == "function" then
		markPlateOf[frame] = uf
		hooksecurefunc(frame, "UpdateClassificationIndicator", OnGameClassification)
	end
end

-- the plate's pieces that get a partner: the bracket's caps and rail, the
-- orb, a mark's pieces (once the plate has them: its `top`)
local function PlatePieces(uf)
	local strip = bracketRepOf[uf] and bracketRepOf[uf].strip
	local orb = levelOrbOf[uf] and levelOrbOf[uf].tex
	if strip then
		return strip.capL, strip.mid, strip.capR, orb, topOf[uf]
	end
	return nil, nil, nil, orb, topOf[uf]
end

-- does the plate still lack a part its mode wants (partners only: on Whole
-- plate, a partner; the band is the Nameplates module's)?
local function Lacks(uf, mode)
	if mode == "off" then
		return false
	end
	if mode ~= "plate" or not Kit:ShadeOn("nameplates") then
		return false
	end
	local capL, mid, capR, orb, top = PlatePieces(uf)
	if (capL and not capL.kitShadow) or (mid and not mid.kitShadow) or (capR and not capR.kitShadow)
		or (orb and not orb.kitShadow) then
		return true
	end
	if top then
		for _, key in ipairs(TOP_SHADED) do
			if not top.parts[key].kitShadow then
				return true
			end
		end
	end
	return false
end

-- A crowd's shades are made a few plates a frame (review, 2026-09-25: the
-- first Whole plate, or a reload among many plates, made every plate's band
-- and partners -- up to 7 textures and 19 hooks a plate -- in one frame):
-- through the core's one budget and hold queue (one-look D6: the Nameplates
-- module's MayMakeOnPlate / HoldPlate, shared with its name bands), a held
-- plate's partners made in a later frame's sweep. Showing, hiding and the
-- strength of what is there already are never held back.
local function ShadePiece(tex, plate, strength, make, scale)
	if not tex then
		return
	end
	if tex.kitShadow then
		Kit:ShadowSet(tex, plate, strength)
	elseif plate and make then
		PARTNER.alpha, PARTNER.scale = strength or ShadeStrength(), scale
		Kit:Shadow(tex, PARTNER)
	end
end

local Held   -- (below: a held plate's partners)

-- The plate's shade as the setting has it: the partners when Whole plate is
-- first chosen (this frame, or held for the core's sweep). `strength`: the UI
-- Shade's, set on the partners already there too (the bus's 'shade'); nil
-- leaves it. The name band is the Nameplates module's
local function ShadePlate(uf, strength)
	local mode = ShadeMode()
	local make = true
	local np = MelloUI:GetModule("Nameplates")
	if Lacks(uf, mode) and np and not np:MayMakeOnPlate(uf) then
		make = false
		np:HoldPlate(uf, Held)
	end
	-- the partners: Whole plate, and the UI Shade's Nameplates area on
	local plate = mode == "plate" and Kit:ShadeOn("nameplates")
	local capL, mid, capR, orb, top = PlatePieces(uf)
	ShadePiece(capL, plate, strength, make)
	ShadePiece(mid, plate, strength, make)
	ShadePiece(capR, plate, strength, make)
	ShadePiece(orb, plate, strength, make, orbScaleOf[uf])
	if top then
		for _, key in ipairs(TOP_SHADED) do
			ShadePiece(top.parts[key], plate, strength, make, top.scale)
		end
	end
	-- (what was just made, on the plate's one pixel grid: One pixel grid, above)
	if make and active then
		Round.Tree(uf, 0)
	end
end

-- a held plate's partners, in the core's sweep (which took the plate's slot
-- for it); with the kit off meanwhile, nothing (Activate goes over every
-- plate again)
function Held(uf)
	if active and Lacks(uf, ShadeMode()) then
		ShadePlate(uf, ShadeStrength())
	end
end

-- after the game laid the plate out: the partners' reach at the bracket's
-- new scale (the orb's: FitLevelOrb; the name band's measure is the
-- Nameplates module's, re-fonted by its own layout hook)
local function FitShade(uf)
	local capL, mid, capR = PlatePieces(uf)
	if capL and capL.kitShadow then
		Kit:ShadowFit(capL)
		Kit:ShadowFit(mid)
		Kit:ShadowFit(capR)
	end
end

local function ShadeAll(strength)
	if not skin then
		return
	end
	for _, uf in ipairs(skin.plates) do
		ShadePlate(uf, strength)
	end
end

-- The mark's pieces at the bracket's height (its own plain number, across
-- any scale between the bracket and the name's frame): each at its painted
-- size times the bracket's height over the sketch's (TOP.ref) and the
-- paint's unit; the line's halves as tall as their piece (their length is
-- their anchors'); the shade partners with them; hung again
local function FitTop(uf)
	local top = topOf[uf]
	local strip = bracketRepOf[uf] and bracketRepOf[uf].strip
	local h = strip and strip.height
	if not (top and top.pieces and type(h) == "number" and h > 0) then
		return
	end
	h = h * StripRatio(strip, top.parts.crest)
	local k = h / TOP.ref / TOP.unit
	for _, key in ipairs(TOP_PARTS) do
		local tex = top.parts[key]
		local piece = pieceNameOf[tex] and Kit:Piece(pieceNameOf[tex])
		if piece then
			if key == "lineL" or key == "lineR" then
				tex:SetHeight(piece.h * k)
			else
				tex:SetSize(piece.w * k, piece.h * k)
				if tex.kitShadow then
					Kit:ShadowFit(tex, k)
				end
			end
		end
	end
	top.h, top.scale = h, k
	HangTop(uf)
end

-- the unit the plate shows now (the game's own field; none on a plate put
-- away)
local function PlateUnit(uf)
	local unit = uf.unit
	if type(unit) == "string" and not Secret(unit) then
		return unit
	end
	return nil
end

-- The plate's mark as its unit is now (`unit`: the plate just added; else
-- the plate's own): its pieces made on the plate's first marked unit (and
-- shaded as the plate is), wearing that unit's kind; the left cap and the
-- level orb plain (they wore the metal until 2026-10-05: a plate dressed
-- before is given its plain pieces back). Nothing made for a plain unit,
-- nothing made per call once a plate has its mark
local function MarkPlate(uf, unit)
	if not Kit.WearMark then
		return
	end
	local kind = MarksOn() and Kit:MarkOf(unit or PlateUnit(uf)) or nil
	markOf[uf] = kind
	-- (2.1.58) under a frame set the rank stands on the plate's level socket (the set's small rank socket); the top
	-- mark below stays away there
	local set = NpSet.of[uf]
	if set then
		set.strip:Rank(kind)
	end
	local strip = bracketRepOf[uf] and bracketRepOf[uf].strip
	if strip then
		Kit:WearMark(strip.capL, Kit:StripPieceName(strip.base, "cap_l", strip.state), nil)
	end
	local orb = levelOrbOf[uf]
	if orb and orb.tex then
		Kit:WearMark(orb.tex, orb.rule.piece, nil)
	end
	local top = topOf[uf]
	local made = false
	if kind and not top and uf.name then
		-- (the marks need only the name's watch: the Nameplates module's)
		local np = MelloUI:GetModule("Nameplates")
		if np then
			np:WatchName(uf)
		end
		local host = (np and np:NameHost(uf)) or uf
		top = { parts = {} }
		for _, key in ipairs(TOP_PARTS) do
			local tex = host:CreateTexture(nil, "ARTWORK", nil, TOP_SUB[key])
			tex:Hide()
			top.parts[key] = tex
		end
		topOf[uf] = top
		made = true
		WatchGameMark(uf)
	end
	if not top then
		return
	end
	local pieces = kind and Kit:MarkTop(kind)
	if pieces and top.pieces ~= pieces then
		top.pieces = pieces
		local p = top.parts
		Kit:Apply(p.crest, pieces.crest)
		Kit:Apply(p.lineL, pieces.line)
		Kit:Apply(p.lineR, pieces.line)
		Kit:Apply(p.endL, pieces.endL)
		Kit:Apply(p.endR, pieces.endR)
		if pieces.bead then
			Kit:Apply(p.beadL, pieces.bead)
			Kit:Apply(p.beadR, pieces.bead)
		end
		FitTop(uf)
	end
	HangTop(uf)
	SyncTop(uf)
	if made then
		ShadePlate(uf)   -- (its partners on Whole plate, as the plate's other pieces)
	end
end

-- every dressed plate as its unit is now
local function MarkAll()
	if skin then
		for _, uf in ipairs(skin.plates) do
			MarkPlate(uf)
		end
	end
end

local plateDressed = setmetatable({}, { __mode = "k" })   -- [unit frame] = true: dressed
-- UNIT_CLASSIFICATION_CHANGED: a shown plate's unit changed what it is;
-- INSTANCE_ENCOUNTER_ENGAGE_UNIT: the boss units changed (a pull, a boss
-- gone, the encounter over), so a plate's unit may have become a boss or
-- stopped being one (the burst at a pull marks once, a frame later)
local function OnMarksEvent(_, event, unit)
	if event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
		if active then
			Kit:NextFrame(MarkAll, MarkAll)
		end
		return
	end
	if not active or type(unit) ~= "string" or Secret(unit) or not unit:find("^nameplate") then
		return
	end
	local ok, base = pcall(C_NamePlate.GetNamePlateForUnit, unit)
	local uf = ok and type(base) == "table" and base.UnitFrame
	if type(uf) == "table" and plateDressed[uf] then
		MarkPlate(uf, unit)
	end
end

-- the event wanted while the kit and the option are on, none else; every
-- dressed plate as its unit is now
local marksFrame = nil   -- (made the first time the marks are on)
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
			marksFrame:RegisterEvent("UNIT_CLASSIFICATION_CHANGED")
			marksFrame:RegisterEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
		else
			marksFrame:UnregisterEvent("UNIT_CLASSIFICATION_CHANGED")
			marksFrame:UnregisterEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
		end
	end
	MarkAll()
end

-- the Nameplate Border swapped live (Kit:ApplyBorder -> rep:SetBar, then
-- this): the new bracket's partners at its new scale, its left cap marked,
-- the mark at the new bracket's height
local function OnBarChanged(rep)
	local uf = rep.melloPlate
	if uf then
		FitLevelOrb(uf)   -- (0.20.1: the circle on the new border's end, or the bracket's gem)
		FitShade(uf)
		MarkPlate(uf)
		FitTop(uf)
	end
end

local function SkinUnitFrame(uf)
	if not uf or plateDressed[uf] then
		return
	end
	plateDressed[uf] = true
	local container = uf.HealthBarsContainer
	local hb = container and container.healthBar
	if hb and hb.bgTexture then
		local layer, sublevel, troughLayer, troughSub = Kit:BracketLayers(hb)
		-- the game's dimming band over every plate that is not the target
		-- (deselectedOverlay, a soft dark middle) read as a mask on the kit's
		-- flat fill; the target is the gold iron here, so it is faded with
		-- the backing (user, 2026-09-22)
		local rep = Replace(hb.bgTexture, { as = "NamePlateHealthBarBG", parent = hb, rect = hb,
			layer = layer, sublevel = sublevel, troughLayer = troughLayer, troughSub = troughSub,
			fitHeight = Option("healthBarHeight", 12), alsoFade = { hb.deselectedOverlay } })
		if rep then
			bracketRepOf[uf] = rep
			rep.melloPlate, rep.onBarChanged = uf, OnBarChanged
			NpSet.Make(uf, hb, rep, layer, sublevel)
			-- the target / focus highlight: the game's white outline around the
			-- bar (selectedBorder) is faded, and the bracket's own iron shines
			-- gold instead while the game shows it (user, 2026-09-21)
			local sel = hb.selectedBorder
			if sel then
				Replace(sel, { as = "UI-HUD-Nameplates-Selected" })
				-- (run on every Show / Hide / SetShown of every plate's highlight:
				-- the three pieces coloured directly, no list made per call;
				-- a shown state that reads secret counts as not shown)
				local function Shine()
					local strip = rep.strip
					if not strip then
						return
					end
					local shown = sel:IsShown()
					local on = active and not Secret(shown) and shown
					-- (2.1.58: under a frame set the painting's outer glow is the target's mark -- the old tint gone)
					local set = NpSet.of[uf]
					if set and set.laid then
						set.strip:GlowState(set.target, on and "target" or nil)
						on = false
					elseif set then
						set.strip:GlowState(set.target, nil)
					end
					local r, g, b = 1, 1, 1
					if on then
						r, g, b = 1, 0.5, 0   -- the full orange-gold the iron can take (user, 2026-09-21: "increase it more", twice)
					end
					strip.capL:SetVertexColor(r, g, b)
					strip.mid:SetVertexColor(r, g, b)
					strip.capR:SetVertexColor(r, g, b)
				end
				hooksecurefunc(sel, "Show", Shine)
				hooksecurefunc(sel, "Hide", Shine)
				hooksecurefunc(sel, "SetShown", Shine)
				local enable0, disable0 = rep.onEnable, rep.onDisable
				rep.onEnable = function(...)
					if enable0 then
						enable0(...)
					end
					Shine()
				end
				rep.onDisable = function(...)
					if disable0 then
						disable0(...)
					end
					local strip = rep.strip
					if strip then
						strip.capL:SetVertexColor(1, 1, 1)
						strip.mid:SetVertexColor(1, 1, 1)
						strip.capR:SetVertexColor(1, 1, 1)
					end
					local set = NpSet.of[uf]
					if set then
						set.strip:GlowState(set.target, nil)
					end
				end
			end
			hooksecurefunc(uf, "UpdateAnchors", function()
				Inset.done[hb] = nil   -- the game re-anchored the bar from scratch
				if uf.name then
					centredStyle[uf.name] = nil   -- the game re-anchored the name too
				end
				InsetHealthBar(hb, rep, container)
				rep:Refit()
				NpSet.Lay(uf)
				CastFit.Lay(uf, hb, rep)
				CentreName(uf, hb, rep)
				FitLevelOrb(uf)
				FitShade(uf)
				FitTop(uf)
				HangTop(uf)
				-- (every part on the plate on the game's one pixel grid)
				if active then
					Round.Tree(uf, 0)
				end
			end)
			local enable = rep.onEnable
			rep.onEnable = function(...)
				if enable then
					enable(...)
				end
				InsetHealthBar(hb, rep, container, true)
				NpSet.Lay(uf)
				CastFit.Lay(uf, hb, rep)
				CentreName(uf, hb, rep)
				FitShade(uf)
				HangTop(uf)
				Round.Tree(uf, 0)
				-- the bracket's left edge, for what stands beside the bar (the
				-- Nameplates module's quest icon goes left of the gem cap)
				bracketLeftOf[uf] = rep.strip and rep.strip.capL or nil
			end
			local disable = rep.onDisable
			rep.onDisable = function(...)
				if disable then
					disable(...)
				end
				bracketLeftOf[uf] = nil
				NpSet.Lay(uf)   -- (the kit off: the painting put away, the bracket's pieces back)
				CastFit.Unlay(uf)
				UncentreName(uf)
				HangTop(uf)
				-- the game's anchors back (its own layout, no arms, no margin)
				if Inset.done[hb] and container then
					Inset.done[hb] = nil
					Inset.Lay(hb, container, 0, 0, 0)
				end
				rep.thicken, rep.fitHeight = nil, Option("healthBarHeight", 12)
			end
			if active then
				InsetHealthBar(hb, rep, container, true)
				NpSet.Lay(uf)
				CastFit.Lay(uf, hb, rep)
				CentreName(uf, hb, rep)
				bracketLeftOf[uf] = rep.strip and rep.strip.capL or nil
			end
		end
	end
	local cb = uf.CastBarsContainer and uf.CastBarsContainer.castBar
	if cb and cb.Background then
		-- (2.1.53: the Nameplates module's own height while it lays the bar)
		local np = CastFit.Theirs() and MelloUI:GetModule("Nameplates")
		local fit = np and type(np.CastHeight) == "function" and np.CastHeight(np.KindOf and np.KindOf(uf) or nil)
			or Option("castBarHeight", 16)
		Replace(cb.Background, { as = "NamePlateCastBarBackground", rect = cb, alsoFade = { cb.Border }, fitHeight = fit })
	end
	local lf = uf.PlayerLevelDiffFrame
	if lf and lf.playerLevelDiffIcon then
		levelOrbOf[uf] = Replace(lf.playerLevelDiffIcon, { as = "ui-hud-nameplates-levelindicator", rect = lf.playerLevelDiffIcon })
		FitLevelOrb(uf)
		-- the level number's dark ground (the unit frames' too: Kit:OrbDisc)
		if Kit.OrbDisc then
			Kit:OrbDisc(levelOrbOf[uf], lf)
		end
		local orb = levelOrbOf[uf]
		if orb then
			local enable, disable = orb.onEnable, orb.onDisable
			orb.onEnable = function(...)
				if enable then
					enable(...)
				end
				HangLevel(uf, true)
			end
			orb.onDisable = function(...)
				if disable then
					disable(...)
				end
				HangLevel(uf, false)
			end
		end
		-- the game's target ring around the level circle: faded (the bar's
		-- gold iron is the highlight — user, 2026-09-21)
		if lf.selectedBorder then
			Replace(lf.selectedBorder, { as = "ui-hud-nameplates-levelindicator-selected" })
		end
	end
	-- the Whole plate partners, made with the dress (or a frame or so later
	-- in a crowd: ShadePlate) and kept as the plate recycles
	skin.plates[#skin.plates + 1] = uf
	ShadePlate(uf)
	-- (the dressed plate on the game's one pixel grid)
	if active then
		Round.Tree(uf, 0)
	end
end

local function SkinAll()
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then
		return
	end
	local ok, plates = pcall(C_NamePlate.GetNamePlates)
	if ok and type(plates) == "table" then
		for _, base in ipairs(plates) do
			if base.UnitFrame then
				SkinUnitFrame(base.UnitFrame)
			end
		end
	end
end

-- UI Shade switched or its strength moved: the bus's 'shade' for the
-- Nameplates area (Modules/KitShade.lua; the area has no switch of its own
-- since 0.16.0). The Whole plate partners follow it and its strength; the
-- name bands keep their own (the Nameplates module's)
local function OnShade(area)
	if area == "nameplates" and active then
		ShadeAll(ShadeStrength())
	end
end

-- (one-look D6, at load: the Nameplates module loads first, MelloUI.toc) the
-- name's place on the bracket is the core's placer, and the marks follow the
-- core's name watch
do
	local np = MelloUI:GetModule("Nameplates")
	if np and np.SetNamePlacer then
		np:SetNamePlacer(function(uf)
			return M:PlaceName(uf)
		end)
		np:FollowName(SyncTop)
	end
end

local function Build()
	if skin then
		return
	end
	skin = { reps = {}, followers = {}, plates = {} }
	-- (taken with the first dressing, once)
	MelloUI:On("shade", OnShade, "Nameplate Kit shade")
	-- (2.1.108) the Nameplate Designer placed a part, or took its place back (a kind's "parts"): each dressed plate's
	-- level hung again -- on the kit's art, or left to its own place (HangLevel)
	MelloUI:On("setting", function(module, key)
		if active and module == "Nameplates" and type(key) == "string" and key:lower():sub(-5) == "parts" then
			for uf in pairs(levelOrbOf) do
				NpSet.Hang(uf, true)
			end
		end
	end, "Nameplate Kit: the level badge's own place")
	SkinAll()
	if NamePlateDriverFrame then
		hooksecurefunc(NamePlateDriverFrame, "OnNamePlateAdded", function(driver, unit)
			if not active then
				return
			end
			local ok, base = pcall(driver.GetNamePlateForUnit, driver, unit)
			if ok and base and base.UnitFrame then
				SkinUnitFrame(base.UnitFrame)
				-- (a recycled plate too: the last unit's marks go)
				MarkPlate(base.UnitFrame, unit)
			end
		end)
	end
end

local function Activate()
	if active then
		return
	end
	active = true
	local built = skin ~= nil
	Build()
	for _, rep in ipairs(skin.reps) do
		rep:Enable()
	end
	SkinAll()
	Kit:Cover("nameplates")
	if built then
		-- the shade as the settings are now (a profile load switches the
		-- module off and on again; a new build made it so already)
		ShadeAll(ShadeStrength())
	end
	-- (the marks as the plates' units are now, their event on)
	MarksSync()
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	for _, rep in ipairs(skin.reps) do
		rep:Disable()
	end
	-- (the marks hidden, the marks' event off)
	MarksSync()
	Kit:Uncover("nameplates")
end

function M:OnEnable(db)
	self.db = db
	Activate()
	-- (2.1.58) a new frame set, or the plates' size changed (Own Plate Size, its width and height): every dressed
	-- plate in its painting again, at the bar's height now
	if Kit.Sets and not NpSet.hooked then
		NpSet.hooked = true
		local function Again()
			if not active then
				return
			end
			for uf, e in pairs(NpSet.of) do
				local container = uf.HealthBarsContainer
				Inset.done[e.hb] = nil
				InsetHealthBar(e.hb, e.rep, container, true)
				NpSet.Lay(uf)
				CastFit.Lay(uf, e.hb, e.rep)
				CentreName(uf, e.hb, e.rep)
				FitLevelOrb(uf)
			end
		end
		Kit.Sets.OnChange(Again)
		if MelloUI.FrameHover then
			MelloUI.FrameHover.dressPlate = NpSet.Hover
		end
		local SIZE = { plateSize = true, plateWidth = true, plateHeight = true }
		MelloUI:On("setting", function(module, key)
			if module == "Nameplates" and SIZE[key] then
				Again()
			end
		end, "Nameplate Panel: the frame set at the plates' size")
	end
end

function M:OnDisable()
	Deactivate()
end

function M:OnSettingChanged(key)
	if key == "plateShade" then
		ShadeAll(nil)
	elseif key == "marks" then
		MarksSync()
	end
end

--------------------------------------------------------------------------------
-- /npdump [frames|reps]: the target's nameplate. Opens the copy window.
--------------------------------------------------------------------------------
SLASH_MELLONPDUMP1 = "/npdump"
SlashCmdList.MELLONPDUMP = function(msg)
	msg = (msg or ""):lower()
	MelloUI:ClearLog()
	local ok, base = pcall(C_NamePlate.GetNamePlateForUnit, "target")
	if not (ok and base and base.UnitFrame) then
		MelloUI:Print("No nameplate on the target (target something with a nameplate first).")
	else
		local uf = base.UnitFrame
		local name = uf.name
		local hb = uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar
		if name then
			-- the name against the bracket (user, 2026-09-22: centred on the
			-- artwork?); every measurement on a nameplate can be refused
			-- (restricted regions) or secret: pcall'd and checked
			local function Centre(region)
				local okR, l, _, w = pcall(region.GetRect, region)
				if okR and l and w and not Secret(l) and not Secret(w) then
					return string.format("%.0f", l + w / 2)
				end
				return "unreadable"
			end
			local okN, n = pcall(name.GetNumPoints, name)
			n = (okN and not Secret(n)) and n or 0
			local okP, point, rel = pcall(name.GetPoint, name, 1)
			local relName = "?"
			if okP and rel and not Secret(rel) then
				relName = (rel == hb and "healthBar") or (rel == uf.HealthBarsContainer and "container") or (rel.GetName and rel:GetName()) or "unnamed"
			end
			local okJ, justify = pcall(name.GetJustifyH, name)
			local okT, text = pcall(name.GetText, name)
			MelloUI:Print("name %s: centre x=%s (%d points, first=%s to %s)  bar centre x=%s  justify=%s  centred by us=%s",
				(okT and not Secret(text)) and string.format("%q", tostring(text)) or "(secret)", Centre(name), n,
				tostring(okP and not Secret(point) and point or "?"), relName,
				hb and Centre(hb) or "?", tostring(okJ and not Secret(justify) and justify or "?"), tostring(centredStyle[name] ~= nil))
			-- (one-look D6: the band and the cover are the Nameplates module's)
			local np = MelloUI:GetModule("Nameplates")
			local k = np and np.kept
			local band = k and k.nameBandOf and k.nameBandOf[uf]
			if band then
				MelloUI:Print("name shade: %s, %s", band:IsShown() and "shown" or "hidden",
					k.nameMeasured[uf] and "as long as the name" or "no text measured: no band")
			end
			if k and k.nameCoverOf then
				local cover = k.nameCoverOn[name]
				local okC, ctext = false, nil
				if cover then
					okC, ctext = pcall(cover.GetText, cover)
				end
				MelloUI:Print("name cover: %s%s (hide: %s)", cover and "covered" or "not covered",
					cover and (okC and not Secret(ctext) and string.format(", %q", tostring(ctext)) or ", (secret)") or "",
					tostring(k.nameHide))
			end
			local strip = bracketRepOf[uf] and bracketRepOf[uf].strip
			local top = topOf[uf]
			MelloUI:Print("mark: %s (cap %s, on top: %s)", tostring(markOf[uf] or "none"), tostring(strip and pieceNameOf[strip.capL]),
				top and string.format("%s, %s, %.2f", tostring(pieceNameOf[top.parts.crest]),
					top.parts.crest:IsShown() and "shown" or "hidden", top.scale or 0) or "none")
			for _, rep in ipairs(skin and skin.reps or {}) do
				if hb and rep.region == hb.bgTexture and rep.strip and rep.strip.capL then
					local okL, cl = pcall(rep.strip.capL.GetLeft, rep.strip.capL)
					local okR, rl, _, rw = pcall(rep.strip.capR.GetRect, rep.strip.capR)
					if okL and okR and cl and rl and rw and not Secret(cl) and not Secret(rl) and not Secret(rw) then
						MelloUI:Print("bracket caps: %.0f..%.0f, centre x=%.0f", cl, rl + rw, (cl + rl + rw) / 2)
					else
						MelloUI:Print("bracket caps: unreadable on this plate")
					end
				end
			end
		end
		Kit:DumpWindow(uf, skin, msg ~= "" and msg or nil)
	end
	MelloUI:ShowLog("npdump " .. msg)
end

-- What this module keeps beside the game's frames (hard rule 1: weak-keyed
-- tables, never keys on the frames), for the dumps and the tests: read only.
-- (one-look D6: the name band's tables are the Nameplates module's, aliased
-- here under their old names)
do
	local np = MelloUI:GetModule("Nameplates")
	local k = np and np.kept
	M.kept = { bracketRepOf = bracketRepOf, centredStyle = centredStyle,
		levelOrbOf = levelOrbOf, markFaded = markFaded, markOf = markOf, markPlateOf = markPlateOf,
		nameMeasureOf = k and k.nameMeasureOf, nameMeasured = k and k.nameMeasured, nameShadeOf = k and k.nameBandOf,
		nameShown = k and k.nameShown, nameSpanOf = nameSpanOf, orbScaleOf = orbScaleOf, plateDressed = plateDressed,
		topOf = topOf }
end
