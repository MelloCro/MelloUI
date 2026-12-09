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

--------------------------------------------------------------------------------
-- (2.1.117) The Book look (the design overhaul's CB0; the user, 2026-12-09: "Cast bar concept is the look"): the
-- player's bar (both Edit Mode looks), the overlay one and the pet's on ChatGPT's CB1 pieces, used as made (cut by
-- Tools/make_book_cast.py into Media/Cast, their numbers Media/CastBook.lua: ns.CastBookData). The target's and focus'
-- bars hang under their unit frames, which this overhaul leaves alone: they keep the frame set's painting (SetBar),
-- and so does the Personal Display's bar (its own file; the user: "No").
-- The bar's own rect is the painting's trough: the painting stands round it (the spell's window at its left, the band
-- with the name and the time over it, the brass caps at its right), three textures of the bar's BACKGROUND (its ends
-- whole, its plain middle drawn out: Kit.BookHud's LayThree). The game's border, background, text box, shield, flash
-- and fill faded; over the fill our tint-map fill in the cast's colour (the Design Standard's cast fills), clipped
-- by a frame whose right edge is the game's own fill's: it follows the value with no Lua. The fill is the Bar
-- Textures module's to pick (Modules/BarTextures.lua): ours only while the cast bars follow the Shared Bar Texture,
-- as a look's fill stands there (BarTextures' SetLookFill); a picture picked for the Cast Bars, or the game's art,
-- wins -- then the game's fill shows in our trough (looked at again at every cast). The colour is picked
-- when the game sets its fill (SetStatusBarTexture: casting, channelling, done, interrupted; failed from the
-- unit's own event); the spark rides on the game's spark, the shield follows the game's, the spell's picture is
-- the game's (Icon:SetTexture, as the game sets it on every cast), the name and the time the game's own texts moved
-- into the band (put back as the game had them when the look goes). Nothing per frame, nothing at login.
--------------------------------------------------------------------------------
local CB = { list = {}, DATA = ns.CastBookData, on = false }
CB.KIND = { player = "big", overlay = "big", pet = "small" }
if CB.DATA and Kit.BookHud then
	Kit.BookHud.AddSheet("Interface\\AddOns\\MelloUI_Oldschool\\Media\\Cast\\parts", CB.DATA.sheet[1], CB.DATA.sheet[2],
		CB.DATA.parts)
end
-- the game's own font objects for the bar's text, by its look (CastingBarMixin:SetLook): put back by name
CB.FONT = { CLASSIC = "GameFontHighlightSmall", UNITFRAME = "SystemFont_Shadow_Small", OVERLAY = "GameFontNormalLarge" }
CB.TIME_FONT = "GameFontHighlightLarge"
-- the game's fill atlases (CastingBarTypeInfo) to the Design Standard's cast fills
CB.FILLS = {
	{ "channel", "Channelled spell" },
	{ "interrupted", "Interrupted cast" },
	{ "full%-", "Completed cast" },
}

function CB.Ready()
	return CB.DATA and Kit.BookHud and MelloUI.Design and true or false
end

local Plain = MelloUI.Safe.Finite   -- (a size the game handed out: plain and finite, or nil)

local function ReadSize(obj)
	local okW, w = pcall(obj.GetWidth, obj)
	local okH, h = pcall(obj.GetHeight, obj)
	return okW and Plain(w), okH and Plain(h)
end

-- the fill's colour: the state the game last set, failed told apart by the unit's event
function CB.Paint(e)
	local name = e.state or "Normal casting"
	if name == "Interrupted cast" and e.failed then
		name = "Failed cast"
	end
	local r, g, b = MelloUI.Design:Fill("cast", name)
	for i = 1, 3 do
		e.fill[i]:SetVertexColor(r or 1, g or 1, b or 1)
	end
end

-- ours or the one the player picked (above): the Book's while the cast bars follow the shared texture
function CB.OwnFill()
	local textures = MelloUI:GetModule("BarTextures")
	local db = textures and textures.isEnabled and textures.db
	return not db or db.castbarsTexture == nil or db.castbarsTexture == "shared"
end

function CB.ShowFill(e)
	local own = CB.on and e.laid and CB.OwnFill() or false
	e.clip:SetShown(own)
	if e.status then
		if own then
			Kit:Fade(e.status)
		else
			Kit:Unfade(e.status)
		end
	end
end

-- the game set its fill: its atlas read for the state (a secret keeps the cast's gold; a picture that is not one of
-- the game's cast bar atlases -- Bar Textures putting its own back -- changes nothing)
function CB.OnFill(e, atlas)
	if not CB.on then
		return
	end
	local state = "Normal casting"
	if type(atlas) == "string" and not Secret(atlas) then
		if not atlas:find("^ui%-castingbar") then
			return
		end
		for _, f in ipairs(CB.FILLS) do
			if atlas:find(f[1]) then
				state = f[2]
				break
			end
		end
	end
	e.state = state
	CB.Paint(e)
	CB.ShowFill(e)
end

-- ours follow the game's spark and shield (shown or not, read whole or taken as hidden)
local function Shown(region)
	local ok, shown = pcall(region.IsShown, region)
	return ok and not Secret(shown) and shown and true or false
end

function CB.Follow(e)
	if not CB.on then
		return
	end
	e.spark:SetShown(e.bar.Spark and Shown(e.bar.Spark) or false)
	e.shield:SetShown(e.bar.BorderShield and Shown(e.bar.BorderShield) or false)
end

-- the game's texts into the band: the name at its left, the time at its right, in the standard's roles; their own
-- anchors read first (after the game's SetLook), to be put back
function CB.Texts(e, k)
	local d, bar = CB.DATA[e.kind], e.bar
	local band = d.band
	local y = -(band[2] + band[4]) / 2 * k
	local right = -(d.w - band[3]) * k   -- (the band's right end from the painting's: its middle is drawn out)
	local text, time = bar.Text, bar.CastTimeText
	if text then
		e.textPoints = e.textPoints or MelloUI.Safe.Points(text)
		e.textWidth = e.textWidth or Plain(select(2, pcall(text.GetWidth, text)))
		text:ClearAllPoints()
		text:SetPoint("LEFT", e.span, "TOPLEFT", band[1] * k, y)
		text:SetPoint("RIGHT", e.span, "TOPRIGHT", right - d.time * k, y)
		text:SetJustifyH("LEFT")
		MelloUI.Design:Text(text, "CastBarSpellName", "DS", "PrimaryText")
	end
	if time then
		e.timePoints = e.timePoints or MelloUI.Safe.Points(time)
		time:ClearAllPoints()
		time:SetPoint("RIGHT", e.span, "TOPRIGHT", right, y)
		time:SetJustifyH("RIGHT")
		MelloUI.Design:Text(time, "CastBarTime", "DS", "PrimaryText")
	end
end

function CB.PutBack(e)
	local bar = e.bar
	local text, time = bar.Text, bar.CastTimeText
	if text and e.textPoints then
		text:ClearAllPoints()
		for _, pt in ipairs(e.textPoints) do
			text:SetPoint(unpack(pt, 1, 5))
		end
		if e.textWidth then
			text:SetWidth(e.textWidth)
		end
		text:SetJustifyH("CENTER")
		local look = bar.look
		text:SetFontObject(CB.FONT[(not Secret(look)) and look or "CLASSIC"] or CB.FONT.CLASSIC)
	end
	if time and e.timePoints then
		time:ClearAllPoints()
		for _, pt in ipairs(e.timePoints) do
			time:SetPoint(unpack(pt, 1, 5))
		end
		time:SetJustifyH("LEFT")
		time:SetFontObject(CB.TIME_FONT)
	end
	e.textPoints, e.textWidth, e.timePoints = nil, nil, nil
end

function CB.ShowPaint(e, on)
	for i = 1, 3 do
		e.frame[i]:SetShown(on)
	end
end

-- the painting laid round the bar at the bar's height (its trough the bar's rect), the parts on it
function CB.Lay(e)
	local bar = e.bar
	if not CB.on then
		CB.ShowPaint(e, false)
		e.clip:Hide()
		e.top:Hide()
		e.icon:Hide()
		if e.laid then
			e.laid = nil
			CB.PutBack(e)
		end
		return
	end
	local d = CB.DATA[e.kind]
	local w, h = ReadSize(bar)
	h = h or (e.known and e.known.h)
	w = w or (e.known and e.known.w)
	if not (w and h and h > 0) then
		return
	end
	local t = d.trough
	local k = h / (t[4] - t[2])            -- UI units a drawn unit of the piece at this bar's height
	e.span:ClearAllPoints()
	e.span:SetPoint("TOPLEFT", bar, "TOPLEFT", -t[1] * k, t[2] * k)
	e.span:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", (d.w - t[3]) * k, -(d.h - t[4]) * k)
	Kit.BookHud.LayThree(e.frame, d.piece, e.span, d.h * k)
	CB.ShowPaint(e, true)
	-- the spell's window
	local ic = d.icon
	e.icon:ClearAllPoints()
	e.icon:SetPoint("TOPLEFT", e.span, "TOPLEFT", ic[1] * k, -ic[2] * k)
	e.icon:SetPoint("BOTTOMRIGHT", e.span, "TOPLEFT", ic[3] * k, -ic[4] * k)
	e.icon:Show()
	-- the fill over the trough, clipped at the game's fill's right edge
	Kit.BookHud.LayThree(e.fill, "cast_fill", e.fillHost, h)
	-- the spark and the shield
	local sp = CB.DATA.spark
	e.spark:SetSize(sp[1] * h, sp[2] * h)
	local sh = d.shield
	e.shield:ClearAllPoints()
	e.shield:SetPoint("CENTER", e.span, "TOPLEFT", sh[1] * k, -sh[2] * k)
	e.shield:SetSize(sh[3] * k, sh[3] * k * CB.DATA.shield_aspect)
	e.top:Show()
	CB.Texts(e, k)
	e.laid = true
	CB.Paint(e)
	CB.ShowFill(e)
	CB.Follow(e)
end

function CB.Make(bar, kind, known)
	Replace(bar.Border, { as = "CastBarFX" })
	Replace(bar.Background, { as = "CastBarFX" })
	Replace(bar.TextBorder, { as = "CastBarFX" })
	Replace(bar.BorderShield, { as = "CastBarFX" })
	Replace(bar.Flash, { as = "CastBarFX" })
	Replace(bar.DropShadow, { as = "CastBarFX" })
	local BH = Kit.BookHud
	local e = { bar = bar, kind = kind, known = known, frame = {}, fill = {} }
	-- the painting: the bar's own regions, under its fill (span: the painting's rect, for anchors only)
	e.span = CreateFrame("Frame", nil, bar)
	e.span:EnableMouse(false)
	for i = 1, 3 do
		e.frame[i] = bar:CreateTexture(nil, "BACKGROUND", nil, 2)
	end
	-- the spell's picture in the window, as the game sets it
	e.icon = bar:CreateTexture(nil, "ARTWORK", nil, 1)
	e.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	if bar.Icon then
		local ok, tex = pcall(bar.Icon.GetTexture, bar.Icon)
		if ok and tex then
			pcall(e.icon.SetTexture, e.icon, tex)
		end
		hooksecurefunc(bar.Icon, "SetTexture", function(_, file)
			pcall(e.icon.SetTexture, e.icon, file)
		end)
	end
	-- the fill: a frame clipped at the game's fill's right edge, our fill on the bar's whole rect inside it
	local status = bar:GetStatusBarTexture()
	e.clip = CreateFrame("Frame", nil, bar)
	e.clip:EnableMouse(false)
	e.clip:SetClipsChildren(true)
	e.clip:SetPoint("TOPLEFT", bar, "TOPLEFT")
	e.clip:SetPoint("BOTTOMRIGHT", status or bar, "BOTTOMRIGHT")
	e.fillHost = CreateFrame("Frame", nil, e.clip)
	e.fillHost:SetAllPoints(bar)
	for i = 1, 3 do
		e.fill[i] = e.fillHost:CreateTexture(nil, "ARTWORK")
	end
	e.status = status
	-- the spark and the shield over the fill
	e.top = CreateFrame("Frame", nil, bar)
	e.top:EnableMouse(false)
	e.top:SetAllPoints(bar)
	e.spark = e.top:CreateTexture(nil, "OVERLAY")
	BH.Whole(e.spark, "cast_spark")
	if bar.Spark then
		e.spark:SetPoint("CENTER", bar.Spark, "CENTER")
	end
	e.spark:SetBlendMode("ADD")
	e.shield = e.top:CreateTexture(nil, "OVERLAY", nil, 1)
	BH.Whole(e.shield, "cast_shield")
	for _, f in ipairs({ e.clip, e.top }) do
		f:SetFrameLevel(bar:GetFrameLevel() + 1)
	end
	e.top:SetFrameLevel(bar:GetFrameLevel() + 2)
	CB.ShowPaint(e, false)
	e.clip:Hide()
	e.top:Hide()
	e.icon:Hide()
	CB.list[#CB.list + 1] = e
	-- the game's state: its fill picture, the unit's failed cast, its spark and shield shown or hidden
	hooksecurefunc(bar, "SetStatusBarTexture", function(_, atlas)
		CB.OnFill(e, atlas)
	end)
	e.events = CreateFrame("Frame")
	e.events:SetScript("OnEvent", function(_, event)
		e.failed = event == "UNIT_SPELLCAST_FAILED"
		if CB.on then
			CB.Paint(e)
		end
	end)
	for _, region in ipairs({ bar.Spark, bar.BorderShield }) do
		hooksecurefunc(region, "Show", function() CB.Follow(e) end)
		hooksecurefunc(region, "Hide", function() CB.Follow(e) end)
		hooksecurefunc(region, "SetShown", function() CB.Follow(e) end)
	end
	local function Again()
		e.textPoints, e.textWidth, e.timePoints = nil, nil, nil   -- (the game laid its texts again: read them anew)
		CB.Lay(e)
	end
	if bar.SetLook then
		hooksecurefunc(bar, "SetLook", Again)
	end
	Perf.HookScript(bar, "OnShow", function()
		if CB.on and not e.laid then
			CB.Lay(e)
		end
	end)
	return e
end

-- the look on or off for every Book bar: the game's fill and spark faded or back, the unit's events heard or not
function CB.All()
	for _, e in ipairs(CB.list) do
		local unit = e.bar.unit
		if CB.on then
			if e.bar.Spark then
				Kit:Fade(e.bar.Spark)
			end
			if type(unit) == "string" and not Secret(unit) then
				for _, ev in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_START",
					"UNIT_SPELLCAST_CHANNEL_START" }) do
					e.events:RegisterUnitEvent(ev, unit)
				end
			end
		else
			Kit:Unfade(e.bar.Spark)
			e.events:UnregisterAllEvents()
		end
		CB.Lay(e)
		CB.ShowFill(e)
	end
end

local function SkinCastBar(bar, known, which)
	if not bar or skin.bars[bar] then
		return
	end
	if not (bar.Border and bar.GetStatusBarTexture) then
		return
	end
	skin.bars[bar] = true
	local first = #skin.reps + 1
	-- (2.1.117) the Book look's bars: ChatGPT's CB1 painting round them (CB.Make); every effect faded as below
	local book = CB.Ready() and CB.KIND[which]
	if book then
		CB.Make(bar, book, known)
	end
	-- the frame set's painting round the bar: its Border and Background faded there (SetBar.Make). No kit piece of
	-- the bar's own: its rep false, so the kit's sweep passes the bar by
	if not book and Kit.Sets and Kit.Sets.Data() then
		SetBar.Make(bar, known)
	end
	repOf[bar] = false
	if not book then
		Replace(bar.Flash, { as = "ui-castingbar-full-glow-standard" })
		Replace(bar.DropShadow, { as = "castbar_shadow_embedded" })
	end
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
	if bar.TextBorder and not book then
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
		SkinCastBar(getter(), KNOWN[key], key)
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
	CB.on = CB.Ready()
	CB.All()       -- (2.1.117: the Book look's bars)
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
	CB.on = false
	CB.All()       -- (2.1.117: the Book look's pieces put away, the game's texts back where the game had them)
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
