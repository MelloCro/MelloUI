--------------------------------------------------------------------------------
-- MelloUI - Quest Moments, the painted reskin's part (2.1.59)
--
-- The user, 2026-11-17: "all of the animations that we added recently must have ther oldschool look aswell, like the
-- new quest animations"; the moments keep their motions (Core/QuestMoments.lua: the item to the tracker, the ring
-- closes, the drop onto its place). (2.1.59-2.1.116 they wore the frame set's ring and plaques, the sketch's "A for
-- all 3"; the design overhaul below replaced every one of them, and that drawing is gone.)
-- The lights are Oldschool's painted ones (MelloUI.FrameFX.Art).
--
-- How: the provider MelloUI.QuestMoments.dress, asked at each moment's start -- on while the painted effects are
-- (Kit:IsOn("effects"), as the lights' art goes) and the moments' art is there (Kit.BookMoments). It steps the moment
-- itself, each a function of its time, with the core's pieces and helpers (MelloUI.QuestMoments.__, read only) and a
-- few pieces of its own, made at the first dressed moment (nothing at login). Sizes in UIParent units.
--
-- (2.1.117, the design overhaul: concept sheet 5, the brain's GO of 2026-12-08, docs/plans/hud-moments-feed.md)
-- Quest Complete and Quest Accepted on ChatGPT's banner, one look for every frame set (Kit.BookMoments, its art in
-- Media/Moments): the medallion (green enamel and the tick; crimson and the "!") drops onto the banner's left, the
-- banner unrolls out from behind it, "Quest Complete" / "Quest Accepted" draws together on the crimson cloth (the
-- core's letters lifted over the banner, in the standard's QuestMomentTitle), the quest's name opens on the
-- parchment in dark ink (QuestMomentCaption, its own case), faint rays behind once; the "Ready to turn in" line left
-- out. The core's motion, lengths and Reduce Motion kept.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Q = MelloUI.QuestMoments
local H = Q and Q.__
local Kit = MelloUI.Kit
if not (H and Kit and MelloUI.FrameFX) then
	return   -- (a MelloUI without the provider: the moments as it draws them)
end

local B = H.B
local Seg, OutCubic, InCubic, InOutCubic, OutBack, Spring = H.Seg, H.OutCubic, H.InCubic, H.InOutCubic, H.OutBack,
	H.Spring
local Put, PutText, SX, SY = H.Put, H.PutText, H.SX, H.SY
local max, min, sin, cos, pi = math.max, math.min, math.sin, math.cos, math.pi
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"   -- a round icon's mask (Widgets' own)

local D = {
	HEAD = 18,                  -- the bright head of an arc drawing in
	WORD = 13, BROW = 12.5,     -- the core's letters' sizes before the standard's face is set on them
	ITEM_DOWN = 4,              -- the item's medallion under the line
	FLY_X = 430, FLY_Y = 70,    -- the flight's bend: its control point from the medallion
	-- (2.1.117) the quest's banner: its least width, the room past the words, how far apart the cloth's letters start
	-- before they draw together
	BAN_MIN = 330, BAN_PAD = 24, BAN_SPREAD = 7,
	-- (the concept: no rays behind a quest's banner, a thin light on its foot) the light over the plate's lower gold
	-- edge, spilling under it: its width and height of the banner's, its strength once standing
	FOOT_W = 0.62, FOOT_H = 0.3, FOOT_A = 0.55,
	TITLE_INK = "SectionAccentText",   -- the cloth's words: the concept's cream-gold (F8DF8F; the cloth's accent F2D18E)
	-- (2.1.117, MOP1: measured against the quest banner, its rims 54 units, at about 4.41 of the concept's px a unit)
	-- the ring's outer edge across by moment; the count's plate (its width, its middle under the ring's); the ribbon
	-- (its width, its rod over the ring's middle); the badge (across, its middle under the ring's in the ring's radii);
	-- the objective's ring on the banner (from the left finial's tip, under the banner's top); the most segments given
	-- a clamp each (more: the channel one even gauge); the ring's size at the end of its flight (of its own)
	RING = { progress = 81, objective = 71.5 },
	PLATE_W = 71.5, PLATE_DOWN = 37.5,
	RIBBON_W = 182.5, RIBBON_UP = 3.7,
	BADGE = 21.5, BADGE_DOWN = 0.79,
	SEAT_X = 76, SEAT_Y = 27.2,
	CLAMPS = 12,
	FLY_TO = 0.26,
	WELL_OVER = 1.03,   -- the picture and its round mask past the well's painted edge (the rim covers it)
	MARK = 0.62,        -- the core's mark in the well while no emblem is painted, of the well across
}
local Dress = {}
local Design = MelloUI.Design

local function Bez(q, a, c, b)
	return (1 - q) * (1 - q) * a + 2 * (1 - q) * q * c + q * q * b
end

--------------------------------------------------------------------------------
-- The pieces (made at the first dressed moment)
--------------------------------------------------------------------------------

-- the lights over the ring (on the core's top frame): the halo opening, the star
local function Build()
	if D.flare then
		return
	end
	local Art = MelloUI.FrameFX.Art
	D.flare = B.over:CreateTexture(nil, "OVERLAY", nil, 3)
	D.flare:SetTexture(Art("halo_white.tga"))
	D.flare:SetBlendMode("ADD")
	Kit:Paint(D.flare, "selectedTrim", "vertex")
	D.flare:Hide()
	D.star = B.over:CreateTexture(nil, "OVERLAY", nil, 5)
	D.star:SetTexture(Art("star_gold.tga"))
	D.star:SetBlendMode("ADD")
	D.star:Hide()
end

-- the core's lights in Oldschool's painted art, its count arcs over the icon, once (Off takes them back)
local function Wear()
	if D.worn then
		return
	end
	D.worn = true
	local Art = MelloUI.FrameFX.Art
	B.rays:SetTexture(Art("rays_gold.tga"))
	B.halo:SetTexture(Art("halo_white.tga"))
	B.head:SetTexture(Art("spark_gold.tga"))
	for i = 1, Q.SPARKS do
		B.sparks[i]:SetTexture(Art("spark_gold.tga"))
	end
	local level = B.root:GetFrameLevel()
	B.ring:SetFrameLevel(level + 2)
	B.swipe:SetFrameLevel(level + 3)
end

--------------------------------------------------------------------------------
-- (2.1.117) Quest Complete and Quest Accepted on the banner (Kit.BookMoments)
--------------------------------------------------------------------------------

-- the game's own word where the client has one (its language), else ours
local function Word(global, fallback)
	local v = MelloUI.Safe.Text(rawget(_G, global))
	if v and v ~= "" and not v:find("%", 1, true) then
		return v
	end
	return MelloUI.Widgets.Tr(fallback)
end

-- (2.1.117) the core's letters, each measured alone, add up wider than their word (in the test client's game 77 units
-- for "Complete" set as one at 73): spread across the gaps, the settled word read as letter-spaced beside the
-- concept, which sets it tight. Their widths shared out to the word's own, as one text measures it.
local function Tight(word)
	local n, first = B.nLetters or 0, B.letters[1]
	if n < 2 or not first then
		return
	end
	local sum = 0
	for i = 1, n do
		sum = sum + (B.letters[i].w or 0)
	end
	local ch = first:GetText()
	local whole = H.Measure(first, word)
	first:SetText(ch)
	if sum > 0 and whole > 0 and whole < sum then
		local k = whole / sum
		for i = 1, n do
			B.letters[i].w = B.letters[i].w * k
		end
	end
end

-- the banner's pieces (made at the first banner moment): the banner over the core's lights, the medallion, its mark
-- and the cloth's letters over the banner (the core's letters and sparks are lifted onto `top` for the moment)
local function BuildBanner()
	if D.bn then
		return
	end
	local root = B.root
	local level = root:GetFrameLevel()
	D.bn = Kit.BookMoments.Banner(root, "quest", "ARTWORK", 0)
	D.bn.f:SetFrameLevel(level + 1)
	D.bn.f:Hide()
	local top = CreateFrame("Frame", nil, root)
	top:SetAllPoints(root)
	top:SetFrameLevel(level + 6)
	D.btop = top
	D.bmedal = top:CreateTexture(nil, "ARTWORK", nil, 1)
	D.bmedal:Hide()
	D.bmark = top:CreateTexture(nil, "ARTWORK", nil, 3)
	D.bmark:Hide()
	-- the thin light on the plate's foot (over the banner, under the medallion and the words)
	D.bfoot = top:CreateTexture(nil, "BACKGROUND")
	D.bfoot:SetTexture(MelloUI.FrameFX.Art("rays_gold.tga"))
	D.bfoot:SetBlendMode("ADD")
	D.bfoot:Hide()
	D.clipLevel = B.titleClip:GetFrameLevel()
	D.countLevel = B.clip:GetFrameLevel()
end

-- the core's letters and sparks over the banner, its title's clip too (and for the ring's moments its name and the
-- count's clip, over the banner and the count's plate); Unlift puts them back as the core made them
local function Lift()
	for i = 1, (B.nLetters or 0) do
		B.letters[i]:SetParent(D.btop)
	end
	for i = 1, #B.sparks do
		B.sparks[i]:SetParent(D.btop)
	end
	B.titleClip:SetFrameLevel(D.btop:GetFrameLevel() + 1)
	B.name:SetParent(D.btop)
	B.clip:SetFrameLevel(D.btop:GetFrameLevel() + 1)
	D.lifted = true
end

local function Unlift()
	if not D.lifted then
		return
	end
	D.lifted = nil
	for i = 1, #B.letters do
		B.letters[i]:SetParent(B.root)
	end
	for i = 1, #B.sparks do
		B.sparks[i]:SetParent(B.root)
	end
	B.titleClip:SetFrameLevel(D.clipLevel)
	B.name:SetParent(B.root)
	B.clip:SetFrameLevel(D.countLevel)
	local W = MelloUI.Widgets
	W.Paint(B.title, "text", "text")
	W.Paint(B.sheen, "selectedTrim", "text")
	W.Paint(B.name, "text", "text")
	W.Paint(B.old, "text", "text")
	W.Paint(B.new, "text", "text")
end

-- the quest's name on the parchment (dark ink, its own case, in the concept's serif) and the banner as wide as its words
local function LayBanner(rec)
	local BMk = Kit.BookMoments
	if BMk.Words(B.title, "QuestMomentCaption", "LP", "caption") then
		Design:Paint(B.title, "LP", "PrimaryText")
		BMk.Words(B.sheen, "QuestMomentCaption", "LP", "caption")
		Design:Paint(B.sheen, "LP", "HoverText")
	else
		Design:Text(B.title, "QuestMomentCaption", "LP", "PrimaryText", nil, rec.title)
		Design:Text(B.sheen, "QuestMomentCaption", "LP", "HoverText", nil, rec.title)
	end
	B.titleW = H.Measure(B.title, rec.title or "")
	B.sheen:SetText(rec.title or "")
	local lw = 0
	for i = 1, (B.nLetters or 0) do
		lw = lw + B.letters[i].w
	end
	local bn = D.bn
	local left, right = bn:Room()
	D.bw, D.bh = bn:Lay(max(D.BAN_MIN, left + max(lw, B.titleW) + D.BAN_PAD + right))
end

local function StartBanner(rec)
	BuildBanner()
	local BMk = Kit.BookMoments
	local taken = rec.kind == "accepted"
	D.banner = true
	D.mx, D.my = B.cx0, B.cy0
	-- the cloth's words: the core's letters (so they draw together as the core's do), as the concept writes them
	-- ("Quest Complete": ours, as the game's QUEST_COMPLETE says "Quest Completed"; "Quest Accepted" the game's) in
	-- its serif and cream-gold (BMk.Words; without the standard's stand-in, the standard's title face)
	local title = taken and Word("QUEST_ACCEPTED", "Quest Accepted") or MelloUI.Widgets.Tr("Quest Complete")
	H.Letters(title, D.BROW, "selectedTrim")
	local r, g, b = Design:Ink("CC", D.TITLE_INK)
	for i = 1, B.nLetters do
		local fs = B.letters[i]
		local ch = fs:GetText()
		if not BMk.Words(fs, "QuestMomentTitle", "CC", "title") then
			Design:Text(fs, "QuestMomentTitle", "CC", "HeadingText", nil, ch)
		elseif r then
			fs:SetTextColor(r, g, b, 1)
		end
		fs.w = H.Measure(fs, ch)
	end
	Tight(title)
	Lift()
	LayBanner(rec)
	local medal, mark = taken and "medal_quest" or "medal_done", taken and "mark_quest" or "mark_done"
	D.ms = BMk.Piece(D.bmedal, medal, BMk.ACROSS[medal])
	D.markSide = BMk.Piece(D.bmark, mark, BMk.ACROSS[mark])
	H.SeedSparks(16, 110, 240, 0.5, 1.0, 10, 18)
end

local function StepBanner(t)
	local out = Q.OUT[B.kind] or Q.OUT.quest
	local A0 = 1 - InCubic(Seg(t, out, out + 0.6))
	local bn, bw, bh = D.bn, D.bw, D.bh
	local cx, cy = D.mx, D.my - Q.QUEST_DOWN
	local left, top = cx - bw / 2, cy + bh / 2
	-- a thin light on the plate's lower gold edge once the medallion has landed, drawn out from the middle (the
	-- concept's: no rays behind a quest's banner)
	local pt, pb = bn:Rows("plate")
	local rA = D.FOOT_A * Seg(t, 0.32, 0.6) * (1 - Seg(t, out - 0.5, out + 0.1))
	local rw = bw * D.FOOT_W * (0.35 + 0.65 * OutCubic(Seg(t, 0.3, 0.95)))
	B.rays:Hide()
	Put(D.bfoot, cx, top - pb, rw, bh * D.FOOT_H, rA)
	-- the banner unrolls out from behind the medallion
	bn.f:ClearAllPoints()
	bn.f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", SX(left), SY(top))
	bn:Open(OutCubic(Seg(t, 0.22, 0.66)))
	local ba = Seg(t, 0.2, 0.34) * A0
	bn:SetAlpha(ba)
	bn.f:SetShown(ba > 0.003)
	-- the medallion drops in and lands on its seat; a wave of painted light where it lands
	local mx, my = bn:Medal()
	local px, py = left + mx, top - my
	local land = 0.44
	local cs = 1.55 - 0.55 * OutCubic(Seg(t, 0.12, land))
	local ma = Seg(t, 0.12, 0.3) * A0
	local m = D.bmedal
	m:ClearAllPoints()
	m:SetPoint("CENTER", UIParent, "BOTTOMLEFT", SX(px), SY(py))
	m:SetSize(D.ms * cs, D.ms * cs)
	m:SetAlpha(ma)
	m:SetShown(ma > 0.003)
	local wp = Seg(t, land - 0.02, 1.05)
	local ws = D.ms * 1.3 * (1 + 1.2 * OutCubic(wp))
	Put(B.halo, px, py, ws, ws, 0.7 * (1 - wp) * Seg(t, land - 0.02, land + 0.04) * A0, -wp)
	-- the mark pops in the medallion
	local qp = Seg(t, 0.36, 0.72)
	local qs = D.markSide * OutBack(qp, 2.6) * cs
	local mk = D.bmark
	if qp > 0 and qs > 1 then
		mk:ClearAllPoints()
		mk:SetPoint("CENTER", m, "CENTER", 0, 0)
		mk:SetSize(qs, qs)
		mk:SetAlpha(qp * A0)
		mk:Show()
	else
		mk:Hide()
	end
	H.DrawSparks(t - land, px, py, D.ms / 2 + 4, 120, A0)
	-- "Quest Complete" draws together on the cloth; the quest's name opens on the parchment
	local rl, rr = bn:Room()
	local wx = left + rl + (bw - rl - rr) / 2
	local ct, cb = bn:Rows("cloth")
	H.PutLetters(wx, top - (ct + cb) / 2, D.BAN_SPREAD * (1 - OutCubic(Seg(t, 0.5, 1.05))),
		OutCubic(Seg(t, 0.5, 0.8)) * A0)
	H.PutTitle(t, wx, top - (pt + pb) / 2, A0)
end

--------------------------------------------------------------------------------
-- (2.1.117) Progress and objective on the ring (MOP1: concept_progress_take1; the brain's GO, the user's "Yey",
-- 2026-12-08; docs/plans/hud-moments-feed.md)
-- The painted ring round the item's or creature's own picture (the game's icon, or the portrait of the creature
-- where one of that name is at hand; else ChatGPT's emblem for the objective's kind, never an invented picture), its
-- channel lit as far as the count with a brass clamp between the segments; the progress moment's count on the
-- parchment plate under it and the crimson cloth and finials behind it, then the ring alone on its flight to the
-- tracker; the objective done: the quest banner, the ring whole on its left with the green badge and its tick at its
-- foot, the objective's name on the crimson, its count and then "Complete" on the parchment. The core's motion and
-- lengths, the flight, Reduce Motion (a step at the settled time) kept; the frame set's ring and plaque stand down.
--------------------------------------------------------------------------------

local PORTRAIT_UNITS = { "target", "softenemy", "mouseover", "focus" }
local PLATES = 40   -- the nameplates' units looked through for a creature of the objective's name

-- the game's portrait of a creature of this name at hand (the one just slain is mostly the target): true when laid
local function Portrait(tex, name)
	local Text = MelloUI.Safe.Text
	if not Text(name) or name == "" or type(SetPortraitTexture) ~= "function" then
		return false
	end
	local function Try(unit)
		local ok, there = pcall(UnitExists, unit)
		if not (ok and MelloUI.Safe.Value(there)) then
			return false
		end
		local okName, uname = pcall(UnitName, unit)
		if not (okName and Text(uname) == name) then
			return false
		end
		tex:SetTexCoord(0, 1, 0, 1)
		return (pcall(SetPortraitTexture, tex, unit))
	end
	for _, unit in ipairs(PORTRAIT_UNITS) do
		if Try(unit) then
			return true
		end
	end
	for i = 1, PLATES do
		if Try("nameplate" .. i) then
			return true
		end
	end
	return false
end

-- the objective's words on the crimson as the game writes its line, without the count ("Mottled Boar slain"; the
-- concept's "Boars slain"): a kill in the game's own format (a plain one: its one %s), anything else by its name
-- -> the words, the creature's own name. (The game's kill line names the creature, "Mottled Boar"; the quest log's
-- line, read where no message came, already has the words, "Mottled Boar slain": kept, never doubled.)
local function Named(rec)
	local name = rec.name or ""
	if rec.icon ~= "kill" then
		return name, name
	end
	local fmt = MelloUI.Safe.Text(rawget(_G, "ERR_QUEST_ADD_KILL_SII"))
	-- (the count after a colon, or a full-width one)
	local head = fmt and (fmt:match("^(.-)%s*:%s*%%d") or fmt:match("^(.-)%s*\239\188\154%s*%%d"))
	if not head or select(2, head:gsub("%%", "")) ~= 1 or not head:find("%s", 1, true) then
		return name, name
	end
	local at = head:find("%s", 1, true)
	local pre, post = head:sub(1, at - 1), head:sub(at + 2)
	if (pre ~= "" or post ~= "") and name:sub(1, #pre) == pre and (post == "" or name:sub(-#post) == post)
		and #name > #pre + #post then
		return name, name:sub(#pre + 1, #name - #post)
	end
	return pre .. name .. post, name
end

-- the ring's pieces (made at the first ring moment): the ribbon under the ring, the count's plate over its foot; the
-- ring a frame of its own, placed and scaled whole (its well, the picture in a round mask, the ring over its edge, the
-- lit ring swept in by the game's radial sweep or whole, the clamps and the badge over it)
local function BuildRing()
	if D.rf then
		return
	end
	BuildBanner()
	local BMk = Kit.BookMoments
	local root = B.root
	local level = root:GetFrameLevel()
	local low = CreateFrame("Frame", nil, root)
	low:SetAllPoints(root)
	low:SetFrameLevel(level + 1)
	D.rribbon = low:CreateTexture(nil, "ARTWORK", nil, 0)
	D.rribbon:Hide()
	-- (MOP1: the count's plate lies over the ring's foot; the count's clip over it, Lift)
	local front = CreateFrame("Frame", nil, root)
	front:SetAllPoints(root)
	front:SetFrameLevel(level + 6)
	D.rplate = front:CreateTexture(nil, "ARTWORK", nil, 2)
	D.rplate:Hide()
	-- (MOP1: the ring over the objective banner's left end -- the banner's frame one over the root, its clip and tail
	-- one over that; the lit ring one over the ring, the clamps and the badge one over the lit ring)
	local rf = CreateFrame("Frame", nil, root)
	rf:SetFrameLevel(level + 3)
	rf:Hide()
	D.rf = rf
	D.rbase = rf:CreateTexture(nil, "ARTWORK", nil, 0)
	D.rbase:SetTexture(BMk.RingFile("base"))
	D.rmask = rf:CreateMaskTexture()
	D.rmask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	D.rmask:SetPoint("CENTER", rf, "CENTER", 0, 0)
	D.rpic = rf:CreateTexture(nil, "ARTWORK", nil, 2)
	D.rpic:SetPoint("CENTER", rf, "CENTER", 0, 0)
	D.rpic:AddMaskTexture(D.rmask)
	D.rdim = rf:CreateTexture(nil, "ARTWORK", nil, 4)
	D.rdim:SetTexture(BMk.RingFile("dim"))
	D.rfull = rf:CreateTexture(nil, "ARTWORK", nil, 6)
	D.rfull:SetTexture(BMk.RingFile("lit"))
	for _, t in ipairs({ D.rbase, D.rdim, D.rfull }) do
		t:SetAllPoints(rf)
	end
	local lit = CreateFrame("Cooldown", nil, rf)
	lit:SetAllPoints(rf)
	lit:SetFrameLevel(rf:GetFrameLevel() + 1)
	lit:EnableMouse(false)
	lit:SetDrawEdge(false)
	lit:SetDrawBling(false)
	lit:SetHideCountdownNumbers(true)
	lit:SetReverse(true)
	lit:SetSwipeTexture(BMk.RingFile("lit"))
	lit:SetSwipeColor(1, 1, 1, 1)   -- (the painting as made: SetSwipeTexture leaves the swipe white)
	lit:Hide()
	D.rlit = lit
	local top = CreateFrame("Frame", nil, rf)
	top:SetAllPoints(rf)
	top:SetFrameLevel(rf:GetFrameLevel() + 2)
	D.rclamps = {}
	for i = 1, D.CLAMPS do
		local c = top:CreateTexture(nil, "ARTWORK")
		c:SetTexture(BMk.RingFile("clamp"))
		c:Hide()
		D.rclamps[i] = c
	end
	D.rbadge = top:CreateTexture(nil, "OVERLAY")
	D.rbadge:Hide()
end

-- the picture in the well: an item's icon, a creature's portrait, else the emblem for the objective's kind
local function LayPicture(rec, well)
	local BMk = Kit.BookMoments
	local pic, icon = D.rpic, rec.icon
	if type(icon) == "number" or (type(icon) == "string" and icon:find("^Interface\\Icons")) then
		MelloUI.Icons.Set(pic, icon, well, 0.06, 0.94, 0.06, 0.94)
		pic:SetSize(well, well)
		return
	end
	-- (the portrait is laid by the game, not through SetTexture: an icon held there before is let go first)
	MelloUI.Icons.Release(pic)
	if icon == "kill" and Portrait(pic, (select(2, Named(rec)))) then
		pic:SetSize(well, well)
		return
	end
	local emblem = BMk.EMBLEM[icon] or BMk.EMBLEM.quest_mark
	if Kit.BookHud.Piece(emblem) then
		BMk.Piece(pic, emblem, well)
		return
	end
	-- (no emblem painted yet) the core's own mark for the objective's kind, smaller in the dark well
	local mark = type(icon) == "string" and icon or "quest_mark"
	MelloUI.Icons.Set(pic, H.ICONS .. mark, well * D.MARK)
	pic:SetSize(well * D.MARK, well * D.MARK)
end

-- the ring's channel lit to `share` of the circle (from its top, clockwise): the game's sweep held there (the core's
-- way), the lit ring whole at the full circle
local function Lit(share)
	local s = D.rlit
	if share >= 0.9995 then
		s:Hide()
		D.rfull:Show()
		return
	end
	D.rfull:Hide()
	if share <= 0.0005 then
		s:Hide()
		return
	end
	s:Pause()
	s:SetCooldown(GetTime() - 100 * share, 100)
	s:Show()
end

local function StartRing(rec)
	BuildRing()
	local BMk = Kit.BookMoments
	local kind = rec.kind
	-- French labels need a little more vertical breathing room between the objective name and its count.
	local lang = MelloUI.Lang
	D.frRowGap = kind == "objective" and lang and lang:Want() == "frFR" and 3 or 0
	local d = B.data or rec
	D.ringOn = kind
	local across = D.RING[kind]
	local side, well, cin, cout = BMk.Ring(across)
	D.rside, D.rwell, D.rin, D.rout = side, well, cin, cout
	-- the lights' sizes as the medallion's were (the picture's radius)
	D.hr = well / 2
	D.rf:SetSize(side, side)
	-- the well where the painting has it (a hair off the square's middle), the picture a little past its edge, under
	-- the ring's inner rim
	local at = BMk.RING.wellAt or { 0, 0 }
	for _, r in ipairs({ D.rmask, D.rpic }) do
		r:ClearAllPoints()
		r:SetPoint("CENTER", D.rf, "CENTER", at[1] * side, at[2] * side)
	end
	D.rmask:SetSize(well * D.WELL_OVER, well * D.WELL_OVER)
	LayPicture(rec, well * D.WELL_OVER)
	D.rbase:Show()
	D.rdim:Show()
	-- a clamp at each segment's start, the first at the top where the count starts
	local of = d.of or 1
	local n = (of >= 2 and of <= D.CLAMPS) and of or 0
	local cl = (cout - cin) * BMk.RING.clamp
	local mid = (cin + cout) / 2
	for i = 1, D.CLAMPS do
		local c = D.rclamps[i]
		if i <= n then
			local a = (i - 1) / n * 2 * pi
			c:ClearAllPoints()
			c:SetPoint("CENTER", D.rf, "CENTER", sin(a) * mid, cos(a) * mid)
			c:SetSize(cl, cl)
			c:SetRotation(-a)
			c:Show()
		else
			c:Hide()
		end
	end
	D.rbadgeSide = BMk.Piece(D.rbadge, "prog_badge", D.BADGE)
	D.rbadge:Hide()
	-- the count in the concept's figures, dark ink on the parchment
	for _, fs in ipairs({ B.old, B.new }) do
		if BMk.Count(fs, "LP") then
			Design:Paint(fs, "LP", "PrimaryText")
		else
			Design:Text(fs, "QuestMomentTitle", "LP", "PrimaryText")
		end
	end
	D.countW = H.Measure(B.new, d.to .. " / " .. d.of)
	if kind == "objective" then
		-- the banner; the objective's name on the crimson (the concept's serif, cream-gold), "Complete" on the parchment
		-- in dark ink (the core's letters, as they swap in for the count)
		D.banner = nil
		if BMk.Words(B.name, "QuestMomentTitle", "CC", "name") then
			local r, g, b = Design:Ink("CC", D.TITLE_INK)
			if r then
				B.name:SetTextColor(r, g, b, 1)
			end
		else
			Design:Text(B.name, "QuestMomentTitle", "CC", "HeadingText")
		end
		D.name = (Named(rec))
		D.nameW = H.Measure(B.name, D.name)
		local done = Word("COMPLETE", "Complete")
		H.Letters(done, D.WORD, "selectedTrim")
		for i = 1, B.nLetters do
			local fs = B.letters[i]
			local ch = fs:GetText()
			if BMk.Words(fs, "QuestMomentCaption", "LP", "word") then
				Design:Paint(fs, "LP", "PrimaryText")
			else
				Design:Text(fs, "QuestMomentCaption", "LP", "PrimaryText", nil, ch)
			end
			fs.w = H.Measure(fs, ch)
		end
		Tight(done)
		local wordW = 0
		for i = 1, B.nLetters do
			wordW = wordW + B.letters[i].w
		end
		Lift()
		local bn = D.bn
		local left, right = bn:Room()
		D.bw, D.bh = bn:Lay(max(D.BAN_MIN, left + max(D.nameW, wordW, D.countW) + D.BAN_PAD + right))
		D.rribbon:Hide()
		D.rplate:Hide()
		H.SeedSparks(14, 110, 240, 0.45, 0.9, 10, 17)
		return
	end
	-- the progress moment: the ribbon behind, the count's plate under the ring
	Lift()
	D.rribW, D.rribH = BMk.Wide(D.rribbon, "prog_ribbon", D.RIBBON_W)
	D.rplW, D.rplH = BMk.Wide(D.rplate, "prog_plate", D.PLATE_W)
	B.name:Hide()
	H.Letters("", D.WORD, "selectedTrim")
	H.SeedSparks(8, 60, 120, 0.3, 0.6, 8, 13)
end

-- the ring at (x, y) at a scale, alpha a
local function PutRing(x, y, scale, a)
	local f = D.rf
	if a <= 0.003 then
		f:Hide()
		return
	end
	scale = max(0.05, scale)
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", SX(x) / scale, SY(y) / scale)
	f:SetScale(scale)
	f:SetAlpha(a > 1 and 1 or a)
	f:Show()
end

-- the badge at the ring's foot, landing (its share cb of the way)
local function PutBadge(cb, a)
	local bd = D.rbadge
	local s = D.rbadgeSide * OutBack(cb, 2.4)
	if cb <= 0 or s <= 0.5 or a <= 0.003 then
		bd:Hide()
		return
	end
	bd:ClearAllPoints()
	bd:SetPoint("CENTER", D.rf, "CENTER", 0, -D.RING.objective / 2 * D.BADGE_DOWN)
	bd:SetSize(s, s)
	bd:SetAlpha(cb * a)
	bd:Show()
end

-- the progress and the objective moment on the ring (done: the objective's -- its ring closes); a function of t
local function StepRing(t, done)
	local d = B.data
	local out = Q.OUT[B.kind]
	local exit = done and Seg(t, out, out + 0.45) or 0
	local A0 = 1 - InCubic(exit)
	local hr = D.hr
	-- where the ring stands: the progress moment's in the line's middle, the objective's on the banner's left
	local mx, my, left, top
	if done then
		left, top = B.cx0 - D.bw / 2, B.cy0 + D.bh / 2 + 10 * OutCubic(exit)
		mx, my = left + D.SEAT_X, top - D.SEAT_Y
	else
		mx, my = B.cx0, B.cy0 - D.ITEM_DOWN
	end
	-- the progress moment's flight: from its place to the tracker's line, smaller as it goes, a few lights behind it
	local fx, fy, fs = mx, my, 1
	local flyP = (not done and B.toX) and Seg(t, Q.FLY, Q.FLY + Q.FLY_T) or 0
	local fe = InOutCubic(flyP)
	if flyP > 0 then
		local cx, cy = mx + D.FLY_X, my + D.FLY_Y
		fx, fy = Bez(fe, mx, cx, B.toX), Bez(fe, my, cy, B.toY)
		fs = 1 - (1 - D.FLY_TO) * fe
		for i = 1, Q.TRAIL do
			local q = InOutCubic(max(0, flyP - i * 0.028))
			local s = 28 * (1 - i / 8)
			Put(B.trail[i], Bez(q, mx, cx, B.toX), Bez(q, my, cy, B.toY), s, s, flyP < 1 and 0.5 * (1 - i / 7) or 0)
		end
	else
		for i = 1, Q.TRAIL do
			B.trail[i]:Hide()
		end
	end
	local arrived = (not done and B.toX) and Seg(t, Q.FLY + Q.FLY_T, Q.FLY + Q.FLY_T + 0.55) or 0
	-- no line to fly to: it leaves in place
	if not done and not B.toX then
		exit = Seg(t, out - 0.9, out - 0.45)
		A0 = 1 - InCubic(exit)
	end
	-- the bloom behind, once
	local bs = hr * 2 * (1.3 + (done and 2.2 or 2) * OutCubic(Seg(t, 0, 0.55)))
	Put(B.glow, mx, my, bs, bs, 0.8 * Seg(t, 0, 0.06) * (1 - Seg(t, 0.1, 0.7)) * A0)
	-- the ring: a spring in, then the flight's size
	local sc = (0.45 + 0.55 * Spring(Seg(t, 0, 0.34))) * fs
	PutRing(fx, fy, sc, Seg(t, 0, 0.14) * A0 * (1 - min(1, arrived * 1.5)))
	-- the channel lit: the counted segments, the new one drawn in with its bright head
	local fill = InOutCubic(Seg(t, 0.34, 0.64))
	local of = max(1, d.of or 1)
	local share = min(1, (d.from + fill) / of)
	Lit(share)
	local ringA = Seg(t, 0.1, 0.3) * A0 * (1 - fe)
	if fill > 0 and fill < 1 and ringA > 0.003 then
		local a = share * 2 * pi
		local r = (D.rin + D.rout) / 2 * sc
		Put(B.head, fx + sin(a) * r, fy + cos(a) * r, D.HEAD, D.HEAD, ringA)
	else
		B.head:Hide()
	end
	local cp = Seg(t, B.rollAt or 0.52, (B.rollAt or 0.52) + 0.32)
	if done then
		local bn = D.bn
		-- the new segment flashes as it lands
		local la = (d.from + 0.5) * 2 * pi / of
		local lr = (D.rin + D.rout) / 2
		Put(B.land, mx + sin(la) * lr, my + cos(la) * lr, 30, 30, fill >= 1 and 0.9 * (1 - Seg(t, 0.64, 1.0)) * A0 or 0)
		-- the ring whole: painted rays behind for a moment, a halo opens, a star, sparks thrown out, the badge lands
		local rp, rfade = Seg(t, 0.58, 1.0), 1 - Seg(t, 1.0, 1.7)
		local rs = hr * 6.4 * (0.6 + 0.4 * OutCubic(rp))
		Put(B.rays, mx, my, rs, rs, 0.55 * rp * rfade * A0, -t * 0.3)
		local f = Seg(t, 0.62, 1.15)
		local s1 = hr * 2.6 * (1 + 0.9 * OutCubic(f))
		Put(D.flare, mx, my, s1, s1, (1 - f) * A0, -f)
		local ss = hr * 3.2 * OutBack(Seg(t, 0.62, 0.9), 2)
		Put(D.star, mx, my, ss, ss, 0.9 * (1 - Seg(t, 0.8, 1.3)) * A0)
		H.DrawSparks(t - 0.62, mx, my, D.RING.objective / 2, 140, A0)
		PutBadge(Seg(t, 0.72, 1.0), A0)
		-- the banner unrolls out from behind the ring (and folds back into it on the way out); the name on the crimson,
		-- the count on the parchment rolling in after its segment, turning into "Complete"
		local unf = OutCubic(Seg(t, 0.12, 0.48)) * (1 - InCubic(exit))
		bn.f:ClearAllPoints()
		bn.f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", SX(left), SY(top))
		bn:Open(unf)
		local ba = Seg(t, 0.1, 0.24) * A0
		bn:SetAlpha(ba)
		bn.f:SetShown(ba > 0.003)
		local rl, rr = bn:Room()
		local wx = left + rl + (D.bw - rl - rr) / 2
		local ct, cb = bn:Rows("cloth")
		local pt, pb = bn:Rows("plate")
		local slide = 10 * (1 - OutCubic(Seg(t, 0.22, 0.5)))
		local wordsA = Seg(t, 0.26, 0.48) * A0
		B.name:SetText(D.name or "")
		local rowGap = D.frRowGap or 0
		PutText(B.name, "CENTER", wx - slide, top - (ct + cb) / 2 + rowGap, wordsA)
		local swap = Seg(t, 0.98, 1.26)
		local py = top - (pt + pb) / 2 - rowGap
		B.clip:SetAlpha(wordsA * (1 - swap))
		H.Roll(cp, wx - slide - D.countW / 2, py, d.from .. " / " .. d.of, d.to .. " / " .. d.of)
		H.PutLetters(wx, py - 4 * (1 - OutCubic(swap)), 0, swap * A0)
		return
	end
	D.rbadge:Hide()
	-- the ribbon behind the ring and the count on its plate under it, gone as the ring leaves for the tracker
	local chipA = Seg(t, 0.3, 0.5) * (1 - Seg(t, Q.FLY - 0.05, Q.FLY + 0.15)) * A0
	local ribA = Seg(t, 0.1, 0.3) * (1 - Seg(t, Q.FLY - 0.05, Q.FLY + 0.15)) * A0
	local rs = 0.8 + 0.2 * OutCubic(Seg(t, 0.1, 0.4))
	local rod = Kit.BookMoments.RING.rod or 0.5
	Put(D.rribbon, mx, my + D.RIBBON_UP - D.rribH * rs * (0.5 - rod), D.rribW * rs, D.rribH * rs, ribA)
	local cy = my - D.PLATE_DOWN
	Put(D.rplate, mx, cy, D.rplW, D.rplH, chipA)
	B.clip:SetAlpha(chipA)
	H.Roll(cp, mx - D.countW / 2, cy, d.from .. " / " .. d.of, d.to .. " / " .. d.of)
	-- arriving: a painted ring of light on the tracker's line, a soft light along it, a few sparks
	if arrived > 0 and B.toX then
		local s = 44 * (1 + 1.1 * OutCubic(arrived))
		Put(D.flare, B.toX, B.toY, s, s, 1 - arrived, -arrived * 1.2)
		Put(B.streak, B.toX + 60, B.toY, 190 * OutCubic(arrived), 13, 0.9 * (1 - arrived))
		H.DrawSparks(t - Q.FLY - Q.FLY_T, B.toX, B.toY, 0, 60, 1)
	else
		D.flare:Hide()
		B.streak:Hide()
		H.DrawSparks(-1, 0, 0, 0, 0, 0)
	end
end

local function HideRing()
	if not D.rf then
		return
	end
	D.ringOn = nil
	D.rf:Hide()
	D.rlit:Hide()
	D.rribbon:Hide()
	D.rplate:Hide()
	D.rbadge:Hide()
end

--------------------------------------------------------------------------------
-- The provider
--------------------------------------------------------------------------------

-- (2.1.117) the banner's art is there and the standard's faces with it
local function Banners()
	return Kit.BookMoments ~= nil and Design and Design:Ready()
end

-- (2.1.117) the ring's art is there and the banner's with it: progress and objective on MOP1's ring
local function Rings()
	local BMk = Kit.BookMoments
	return BMk ~= nil and BMk.RING ~= nil and Banners()
end

local function Ringed(kind)
	return (kind == "progress" or kind == "objective") and Rings()
end

function Dress.On()
	if not Kit:IsOn("effects") then
		return false
	end
	-- (the banner for the quest's two, MOP1's ring for the other two; without their art the core draws its own)
	return (Q.Crest(B.kind) and Banners() or Ringed(B.kind)) and true or false
end

function Dress.Hide()
	-- (2.1.117) the banner's pieces, and the core's letters, sparks and title given back
	if D.bn then
		D.bn.f:Hide()
		D.bmedal:Hide()
		D.bmark:Hide()
		D.bfoot:Hide()
		Unlift()
	end
	D.banner = nil
	HideRing()
	if D.flare then
		D.flare:Hide()
		D.star:Hide()
	end
end

function Dress.Off()
	if not D.worn then
		return
	end
	D.worn = nil
	H.OwnLights()
	local level = B.root:GetFrameLevel()
	B.ring:SetFrameLevel(level + 1)
	B.swipe:SetFrameLevel(level + 2)
	H.Face(B.name, Q.NAME)
	H.Face(B.old, Q.COUNT)
	H.Face(B.new, Q.COUNT)
end

function Dress.Start(rec)
	Build()
	Wear()
	local kind = rec.kind
	if Q.Crest(kind) and Banners() then
		StartBanner(rec)
		return
	end
	StartRing(rec)
end

-- the progress and the objective moment on MOP1's ring (done: the objective's, its ring closes)
function Dress.Medal(t, done)
	StepRing(t, done)
end

-- the quest's (taken or done) on the banner
function Dress.Quest(t)
	StepBanner(t)
end

-- (2.1.117) a quest taken folding into the one playing: its newest title on the parchment, the banner as wide again
function Dress.Title(rec)
	if D.banner then
		LayBanner(rec)
	end
end

Q.dress = Dress
Q.painted = D   -- (the tests')
