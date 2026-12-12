--------------------------------------------------------------------------------
-- MelloUI Oldschool - the notice's moment line as a banner (2.1.117; the brain's GO for concept sheet 5,
-- 2026-12-08: "Level banner: today's behaviour stays. It is the level line's Oldschool dress and steps aside while the
-- Level Up Card shows. A new reputation standing wears it too, as it wears the line today."
-- docs/plans/hud-moments-feed.md)
--
-- The concept's "Level 60 Reached": the oxblood plate with its glowing gold edges, its tails and finials
-- (Kit.BookMoments' "level" banner), the gold disc in its laurel on the left with the level in dark numerals, the
-- title in the concept's serif and cream-gold on the plate (Kit.BookMoments.Words: "Level 60 Reached" in its own
-- case), the wide gold rays behind the whole banner, opening once and standing while the line does (the brain,
-- 2026-12-08: the concept draws "the wide gold rays behind the LEVEL banner"). The line's second line (the quests
-- here, a standing's faction) under the banner. A new standing: the same banner, its title the standing, the laurel's disc without a
-- number.
--
-- How: the notice's provider MelloUI.NoticeDress (Core/Notice.lua, Moment.Dress), asked at each moment's line -- on
-- for the level's and a standing's line while Oldschool's effects are (Kit:IsOn("effects"), as the quest moments'
-- dress). Its pieces hang on the notice's own frame, so its hold, fade and sound stay the notice's; the banner plays
-- in once (Reduce Motion: at once) and is held as the line is.
-- Its place is its own (the user's pick, 2026-12-09: "Level-up banner: Own place"): "Level-up banner" on MelloUI's
-- one mover (Edit Layout's plate, the store, the profiles), an empty frame where it plays, by default in the quest
-- banners' column under them as concept sheet 5 stacks it (MelloUI:PlayPoint, the game screen's top: the quest
-- moments' line and the concept's 86 units between two banners' middles), at its scale: 1 is the concept's size, the
-- banner 430 units tip to tip as the quest banners' 425 beside it (no longer the notice's place or scale). Made at the first such line (nothing
-- at login). Faces by the Design Standard's roles (LevelUpTitle, LevelUpMedallionNumber, LevelUpSection), through
-- MelloUI:SetFace: a player's own font pick wins.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BM = Kit and Kit.BookMoments
local Design = MelloUI and MelloUI.Design
if not (BM and Design) then
	return   -- (no art: the line as the notice draws it)
end

local max = math.max
local Num = MelloUI.Safe.Number

local L = {
	KINDS = { level = true, standing = true },
	DUR = 1.4,              -- its play-in
	TITLE_PAD = 18,         -- the title's room past its words, at its right
	SUB_GAP = 4,            -- the banner's foot to the second line
	MIN_W = 300,            -- the banner's least width
	RAYS_W = 1.15,          -- the rays' width, of the banner's (the concept's: they reach past its plate's ends)
	RAYS_H = 3.4,           -- their height, of the banner's (the concept's: a banner's height above and below it)
	RAYS_A = 0.9,           -- their strength once open (they stand: the concept's)
	TITLE_INK = "SectionAccentText",   -- the plate's words: the concept's cream-gold (FADB8A; the cloth's accent F2D18E)
	KEY = "MelloUILevelBanner",        -- its place in the mover's store
	HOME_Y = 218,           -- its middle under the game screen's top: the quest moments' line (132) and the concept's 86
	PLATE_W = 430,          -- Edit Layout's plate: the concept's banner tip to tip (sheet 5: 602 x 97 px at 1.4 px a
	PLATE_H = 69,           -- unit)
}
local V = {}                -- the pieces, made at the first line
local Dress = {}

local function Seg(t, a, b)
	if t <= a then
		return 0
	elseif t >= b then
		return 1
	end
	return (t - a) / (b - a)
end
local function OutCubic(p) local q = 1 - p return 1 - q * q * q end
local function OutBack(p)
	local s = 1.70158
	local q = p - 1
	return 1 + q * q * ((s + 1) * q + s)
end

local function Build(host)
	if V.f then
		V.f:SetParent(host)
		return
	end
	local f = CreateFrame("Frame", nil, host)
	f:SetSize(1, 1)
	V.f = f
	-- the sunburst behind (the frame's own texture: under its children)
	V.rays = f:CreateTexture(nil, "BACKGROUND")
	V.rays:SetBlendMode("ADD")
	V.banner = BM.Banner(f, "level", "ARTWORK", 0)
	-- the medallion and the words above the banner
	local top = CreateFrame("Frame", nil, f)
	top:SetAllPoints(f)
	top:SetFrameLevel(V.banner.f:GetFrameLevel() + 4)
	V.top = top
	V.medal = top:CreateTexture(nil, "ARTWORK", nil, 1)
	V.numberHolder = CreateFrame("Frame", nil, top)   -- (the number pops by its holder's scale)
	V.numberHolder:SetSize(1, 1)
	V.number = V.numberHolder:CreateFontString(nil, "OVERLAY")
	V.title = top:CreateFontString(nil, "OVERLAY")
	V.sub = top:CreateFontString(nil, "OVERLAY")
	for _, fs in ipairs({ V.number, V.title, V.sub }) do
		fs:SetWordWrap(false)
	end
	V.title:SetJustifyH("LEFT")
	V.number:SetJustifyH("CENTER")
	V.sub:SetJustifyH("CENTER")
end

-- its own place: an empty frame on the one mover, made with the first banner or at Edit Layout's open (never at
-- login); its plate while Oldschool's effects are
local function Home(f)
	f:ClearAllPoints()
	MelloUI:PlayPoint(f, "CENTER", "TOP", 0, -L.HOME_Y)
	return true
end

local function PlaceOn()
	return Kit:IsOn("effects") and Design:Ready() and true or false
end

local function PlaceFrame()
	local f = V.place
	if f then
		return f
	end
	f = CreateFrame("Frame", "MelloUILevelBannerPlace", UIParent)
	f:SetSize(L.PLATE_W, L.PLATE_H)
	f:EnableMouse(false)
	Home(f)
	V.place = f
	V.entry = MelloUI:RegisterMover(f, f, { key = L.KEY, anchor = "CENTER", default = Home, min = 0.5, max = 2,
		base = 1, label = "Level-up banner", page = "Animations", category = "text", placeholder = true,
		when = PlaceOn })
	return f
end

-- where it plays and its size: its place (saved, or its plate dragged now), else its own at 100 % -> frame, scale
local function Where()
	local f, entry = PlaceFrame(), V.entry
	if not ((entry and entry.moving) or MelloUI:RestorePosition(L.KEY, f)) then
		Home(f)
		Kit:SetFrameScale(f, 1)
	end
	local k = Num(f:GetScale())
	return f, (k and k > 0) and k or 1
end

if MelloUI.AddMoverSource then
	MelloUI:AddMoverSource(function()
		if PlaceOn() then
			Where()   -- (Edit Layout's plate where it plays now)
		end
	end)
end

-- the moment at its time t (seconds into its play-in)
local function Step(_, share)
	local t = share * L.DUR
	local b, w, h = V.banner, V.w, V.h
	-- the rays: open once the medallion has landed, and stand
	local rp = 0.55 + 0.45 * OutCubic(Seg(t, 0.2, 0.9))
	if w then
		V.rays:SetSize(w * L.RAYS_W * rp, h * L.RAYS_H * rp)
	end
	V.rays:SetAlpha(L.RAYS_A * Seg(t, 0.22, 0.45))
	-- the banner unrolls out from the medallion
	b:Open(OutCubic(Seg(t, 0.12, 0.62)))
	b:SetAlpha(Seg(t, 0.06, 0.2))
	-- the medallion drops in and lands
	local ms = 1.45 - 0.45 * OutCubic(Seg(t, 0, 0.32))
	V.medal:SetSize(V.ms * ms, V.ms * ms)
	V.medal:SetAlpha(Seg(t, 0, 0.14))
	-- the number pops on the disc, the title and the second line come in
	local np = Seg(t, 0.26, 0.52)
	V.number:SetAlpha(np)
	V.numberHolder:SetScale(max(0.01, OutBack(np)))
	V.title:SetAlpha(Seg(t, 0.42, 0.72))
	V.sub:SetAlpha(Seg(t, 0.7, 1.0))
	if w then
		V.f:SetWidth(w)
	end
end

-- (the provider's three: Core/Notice.lua's Moment.Dress)
function Dress.On(m)
	return L.KINDS[m.kind] == true and Kit:IsOn("effects") and Design:Ready()
end

function Dress.Show(host, m)
	Build(host)
	local W = MelloUI.Widgets
	local level = m.kind == "level" and tonumber(m.value) or nil
	-- the words in the standard's roles (the title on the oxblood plate: crimson cloth's, in the concept's serif and
	-- cream-gold; the number on the gold disc: a brass face's deep ink; the second line over the world, outlined)
	if BM.Words(V.title, "LevelUpTitle", "CC", "level") then
		Design:Paint(V.title, "CC", L.TITLE_INK)
	else
		Design:Text(V.title, "LevelUpTitle", "CC", "HeadingText")
	end
	V.title:SetText(level and W.Tr("Level %d Reached"):format(level) or (m.text or ""))
	Design:Text(V.number, "LevelUpMedallionNumber", "BP", "PrimaryText")
	V.number:SetText(level and tostring(level) or "")
	Design:Text(V.sub, "LevelUpSection", "OW", "PrimaryText")
	V.sub:SetText(m.sub or "")
	V.sub:SetShown(m.sub ~= nil)
	-- the banner as wide as its words
	local b = V.banner
	local left, right = b:Room()
	local tw = MelloUI.Safe.Number(V.title:GetUnboundedStringWidth()) or 200
	local w, h = b:Lay(max(L.MIN_W, left + tw + L.TITLE_PAD + right))
	V.w, V.h = w, h
	-- at its own place's middle and scale (a child of the notice's frame for its hold and fade: its scale over it)
	local place, k = Where()
	local hk = Num(host:GetScale())
	V.f:SetScale(k / ((hk and hk > 0) and hk or 1))
	V.f:ClearAllPoints()
	V.f:SetPoint("CENTER", place, "CENTER", 0, 0)
	V.f:SetSize(w, h)
	b.f:ClearAllPoints()
	b.f:SetPoint("TOPLEFT", V.f, "TOPLEFT")
	local mx, my = b:Medal()
	V.ms = BM.Piece(V.medal, "medal_level", BM.ACROSS.medal_level)
	V.medal:ClearAllPoints()
	V.medal:SetPoint("CENTER", V.f, "TOPLEFT", mx, -my)
	V.numberHolder:ClearAllPoints()
	V.numberHolder:SetPoint("CENTER", V.f, "TOPLEFT", mx, -my)
	V.number:ClearAllPoints()
	V.number:SetPoint("CENTER", V.numberHolder, "CENTER", 0, 0)
	local ct, cb = b:Rows("plate")
	V.title:ClearAllPoints()
	V.title:SetPoint("LEFT", V.f, "TOPLEFT", left, -(ct + cb) / 2)
	V.sub:ClearAllPoints()
	V.sub:SetPoint("TOP", V.f, "TOPLEFT", left + (w - left - right) / 2, -(h + L.SUB_GAP))
	V.rays:SetTexture(MelloUI.FrameFX.Art("rays_gold.tga"))
	V.rays:ClearAllPoints()
	V.rays:SetPoint("CENTER", V.f, "TOPLEFT", w / 2, -h / 2)
	V.f:Show()
	b:Show()
	if MelloUI.Anim.reduceMotion then
		Step(nil, 1)
	else
		Step(nil, 0)
		MelloUI.Anim:Drive(V.f, Step, L.DUR, "linear")
	end
	return 0   -- (the notice's frame keeps no width for it: the banner stands at its own place)
end

function Dress.Hide()
	if V.f then
		MelloUI.Anim:Stop(V.f, "drive")
		V.f:Hide()
	end
end

MelloUI.NoticeDress = Dress
MelloUI.NoticeDressPieces = V   -- (the tests')
