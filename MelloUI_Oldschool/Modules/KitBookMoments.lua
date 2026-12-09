--------------------------------------------------------------------------------
-- MelloUI Oldschool - the moments' painted art (2.1.117; the brain's GO for concept sheet 5, 2026-12-08:
-- docs/plans/hud-moments-feed.md, docs/plans/design-overhaul.md)
--
-- ChatGPT's paintings of the moments' banners and medallions, used as made (Media/Moments, cut by
-- Tools/make_book_moments.py; their numbers Media/MomentsBook.lua, ns.MomentsBookData), for the parts that wear them:
-- the quest moments' dress (QuestMomentsPainted.lua: Quest Complete, Quest Accepted) and the notice's moment line
-- (MomentLinePainted.lua: the level, a new standing).
--   Kit.BookMoments.Banner(host, which[, layer, sub]) -> b   a banner ("quest": the crimson cloth over the parchment
--                                     plate; "level": the oxblood plate with its glowing edges), its forked tails and
--                                     brass finials at both ends -- its two ends whole, between them whole copies of
--                                     its even middle (every second one turned over, so each meets the next), drawn
--                                     out or pressed by the least that fills the width
--     b:Lay(w) -> w, h                  w units from finial tip to finial tip (no shorter than its two ends), at the
--                                     painting's own height
--     b.f                               the frame the caller places (its TOPLEFT on the left finial's tip and the top)
--     b:Medal() -> x, y                 where the medallion's middle goes: x from the left tip, y under the top
--     b:Room() -> left, right           the words' room: from the left tip, in from the right tip
--     b:Rows(part) -> top, foot         "cloth", "plate": that band's upper and lower row under the top
--     b:Open(share)                     unrolled from the medallion out to `share` (0..1) of the room: the right end
--                                     rides the unrolling edge (1: the whole banner)
--     b:SetAlpha(a), b:Hide(), b:Show()
--   Kit.BookMoments.Piece(tex, name, across[, share]) -> size   a medallion or a mark whole on `tex` ("medal_quest",
--                                     "medal_done", "medal_level", "mark_quest", "mark_done"), its measured part
--                                     (DATA.share's: a medallion's ring, the laurel's width, the "!"'s height, the
--                                     tick's width) `across` units: the texture's size set, returned
--   Kit.BookMoments.ACROSS[name]      each piece's measured part in units (the concept's at 1.4 px a unit)
--   The feed's (GainsPainted.lua: the concept's feed lines): the pieces "feed_frame" (the brass icon frame whole),
--     "feed_ring" (its ring alone, the well clear: laid over the item's icon), "feed_coins", "feed_shield", "feed_xp",
--     "coin_gold", "coin_silver", "coin_copper" by Piece as above, and
--   Kit.BookMoments.Band(tex) -> w, h  the feed line's band whole on `tex` (its slate and two gold rules), its size set
--   Kit.BookMoments.FEED              the band's numbers: w, h, rules (the rules' rows from its top), solid (where it
--                                     stands solid: from its left, in from its right), in units
--   Kit.BookMoments.WELL              the icon frame's well: units in from its square's left, top, right and bottom
--   Kit.BookMoments.Coin(name, size) -> escape   a coin in a line of text (|T...|t), `size` units high
--   Kit.BookMoments.Words(fs, role, material, part) -> ok   a banner's words as the concept writes them: in a serif
--                                     with small letters (the standard's stand-in of the role's face, Design:StandIn:
--                                     Alegreya of Cinzel's weight) at the concept's size BM.WORDS[part] ("title",
--                                     "caption", "level"), the material's flag and shadow; false: the caller writes
--                                     it in the role
-- Nothing at load but the tables: every texture is made by the part that first lays it.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.MomentsBookData
if not (BH and BH.On() and DATA) then
	return
end
local format = string.format
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Moments\\"
local BM = { data = DATA, media = MEDIA, ACROSS = DATA.across }
Kit.BookMoments = BM

BH.AddSheet(MEDIA .. "parts", DATA.sheet[1], DATA.sheet[2], DATA.parts)

--------------------------------------------------------------------------------
-- A banner
--------------------------------------------------------------------------------
local Banner = {}
Banner.__index = Banner

-- (DATA.banners[which]: file, size -- the file's px; rows -- its first and last row; tips -- the left and the right
-- finial's tip; ends -- the left and the right end's px from the tips, kept whole; h -- the drawn height in units;
-- medal, room, cloth, plate -- units at that height)
function BM.Banner(host, which, layer, sub)
	local d = DATA.banners[which]
	if not d then
		return nil
	end
	local f = CreateFrame("Frame", nil, host)
	f:SetSize(1, 1)
	-- the unrolling part (the left end and the middle) clipped; the right end rides its edge, outside the clip
	local clip = CreateFrame("Frame", nil, f)
	clip:SetClipsChildren(true)
	clip:SetPoint("TOPLEFT", f, "TOPLEFT")
	local tail = CreateFrame("Frame", nil, f)
	tail:SetSize(1, 1)
	local b = setmetatable({ d = d, f = f, clip = clip, tail = tail, g = {}, layer = layer or "ARTWORK",
		sub = sub or 0, file = MEDIA .. d.file, k = d.h / (d.rows[2] - d.rows[1]), w = 0 }, Banner)
	return b
end

function Banner:Part(i, parent)
	local t = self.g[i]
	if not t then
		t = parent:CreateTexture(nil, self.layer, nil, self.sub)
		t:SetTexture(self.file)
		self.g[i] = t
	end
	t:ClearAllPoints()
	t:Show()
	return t
end

function Banner:Lay(w)
	local d, k = self.d, self.k
	local W, H = d.size[1], d.size[2]
	local x0, x1 = d.tips[1], d.tips[2]
	local a, b = d.ends[1], d.ends[2]
	local h = d.h
	local la, lb = a * k, b * k
	w = math.max(w or 0, la + lb)
	local own = (x1 - x0 - a - b) * k
	local mid = w - la - lb
	-- an odd count of whole copies of the middle, the one drawn out or pressed least (Kit.BookHud's LayBanner: the
	-- standard's 4.8 -- a copy drawn out 1.75 at the most, pressed to 0.50)
	local n = 1
	if mid > own then
		local f, best = mid / own, nil
		for c = 1, math.ceil(f) + 2, 2 do
			local cost = f >= c and f / c or 1.15 * c / f
			if f / c > 1.75 or f / c < 0.5 then
				cost = cost + 10
			end
			if not best or cost < best then
				best, n = cost, c
			end
		end
	end
	local v0, v1 = d.rows[1] / H, d.rows[2] / H
	local uL, uA, uB, uR = x0 / W, (x0 + a) / W, (x1 - b) / W, x1 / W
	self.f:SetSize(w, h)
	self.clip:SetSize(w - lb, h)
	local l = self:Part(1, self.clip)
	l:SetTexCoord(uL, uA, v0, v1)
	l:SetSize(la, h)
	l:SetPoint("TOPLEFT", self.f, "TOPLEFT")
	local last = l
	for i = 1, n do
		local t = self:Part(2 + i, self.clip)
		if i % 2 == 1 then
			t:SetTexCoord(uA, uB, v0, v1)
		else
			t:SetTexCoord(uB, uA, v0, v1)
		end
		t:SetSize(mid / n, h)
		t:SetPoint("TOPLEFT", last, "TOPRIGHT")
		last = t
	end
	for i = n + 3, #self.g do
		self.g[i]:Hide()
	end
	local r = self:Part(2, self.tail)
	r:SetTexCoord(uB, uR, v0, v1)
	r:SetSize(lb, h)
	r:SetPoint("TOPLEFT", self.clip, "TOPRIGHT")
	self.tail:SetSize(lb, h)
	self.w = w
	self:Open(1)
	return w, h
end

function Banner:Open(share)
	local d, k = self.d, self.k
	local from = d.medal[1]
	local full = self.w - d.ends[2] * k
	share = share < 0 and 0 or (share > 1 and 1 or share)
	local cw = from + (full - from) * share
	self.clip:SetWidth(cw > 1 and cw or 1)
end

function Banner:Medal()
	return self.d.medal[1], self.d.medal[2]
end

function Banner:Room()
	return self.d.room[1], self.d.room[2]
end

function Banner:Rows(part)
	local r = self.d[part]
	return r[1], r[2]
end

function Banner:SetAlpha(a)
	self.f:SetAlpha(a)
end

function Banner:Hide()
	self.f:Hide()
end

function Banner:Show()
	self.f:Show()
end

--------------------------------------------------------------------------------
-- A medallion or a mark, whole
--------------------------------------------------------------------------------
function BM.Piece(tex, name, across, share)
	BH.Whole(tex, name)
	local s = across / (share or DATA.share[name] or 1)
	tex:SetSize(s, s)
	return s
end

--------------------------------------------------------------------------------
-- The feed's band and coins
--------------------------------------------------------------------------------
BM.FEED = DATA.feed
BM.WELL = DATA.well

function BM.Band(tex)
	local d = DATA.feed
	tex:SetTexture(MEDIA .. d.file)
	tex:SetTexCoord(0, d.px[1] / d.size[1], 0, d.px[2] / d.size[2])
	tex:SetSize(d.w, d.h)
	return d.w, d.h
end

local coinCode = {}   -- ["name size"] = its escape, made on its first ask
function BM.Coin(name, size)
	local key = name .. " " .. size
	local code = coinCode[key]
	if not code then
		local p = DATA.parts[name]
		if not p then
			return ""
		end
		-- (the square's soft edge with it: the measured coin `size` high)
		local s = math.floor(size / (DATA.share[name] or 1) + 0.5)
		code = format("|T%sparts:%d:%d:0:0:%d:%d:%d:%d:%d:%d|t", MEDIA, s, s, DATA.sheet[1], DATA.sheet[2], p[1], p[3],
			p[2], p[4])
		coinCode[key] = code
	end
	return code
end

--------------------------------------------------------------------------------
-- The banners' words
--------------------------------------------------------------------------------
-- (the brain, 2026-12-08: "Quest Complete" as the concept writes it, "in the concept's letter case") The concept
-- writes its banners' words in a serif with small letters, which Cinzel, the standard's title face, has none of
-- (its small letters are small capitals): the standard's own stand-in for Cinzel, at the concept's size -- its
-- capitals measured on sheet 5 at 1.4 px a unit (the titles' 17.9 units, the quest's name's 12), Alegreya's
-- capitals 0.649 of its size. One more of the exceptions the user's "i want 1-1 similatiry to the concept!" makes
-- (docs/plans/hud-moments-feed.md).
BM.WORDS = { title = 27.5, caption = 18.5, level = 27.5 }

function BM.Words(fs, role, material, part)
	local Design = MelloUI.Design
	local face = fs and Design and Design:StandIn(role)
	local size = BM.WORDS[part]
	if not (face and size) then
		return false
	end
	local ok = MelloUI:SetFace(fs, face, size, Design:Flag(material))
	Design:Shadow(fs, material)
	return ok and true or false
end

--------------------------------------------------------------------------------
-- (2.1.117; the brain's GO for MOP1, the user's "Yey", 2026-12-08) The progress ring and its pieces
--------------------------------------------------------------------------------
-- DATA.ring (nil until its art is cut): files -- Media/Moments/<file>.tga, each the same square round the ring: base
-- (the ring with its dark well), dim (the ring alone, the well clear), lit (the same ring lit, the well clear), and
-- clamp (the brass clamp upright in a square of its own, so it turns whole); share (the ring's outer edge across, of
-- the square's side), well (the well across, of the side), channel (its inner and outer radius, of the side), clamp
-- (the clamp's square, in channel widths). DATA.progress: progress.tga and its pieces -- prog_plate (the count's
-- parchment plate), prog_ribbon (the crimson cloth and finials behind the ring), prog_badge (the green tick badge),
-- emblem_kill, emblem_use, emblem_explore, emblem_loot, emblem_quest (the well's picture where the game gives none).
--   Kit.BookMoments.RING               DATA.ring (nil: no ring art)
--   Kit.BookMoments.Ring(across) -> side, well, inner, outer   a ring `across` units at its outer edge: its square's
--                                     side, the well's diameter, the channel's radii
--   Kit.BookMoments.RingFile(which)   the file of "base", "dim", "lit" or "clamp"
--   Kit.BookMoments.Wide(tex, name, across) -> w, h   a wide piece whole (prog_plate, prog_ribbon), its measured width
--                                     `across` units: the texture's size set, returned
--   Kit.BookMoments.EMBLEM[mark]      the emblem for the core's mark of an objective ("kill", "obj_use", ...)
--   Kit.BookMoments.Count(fs, material) -> ok   a count ("2 / 6") as the concept writes it: the standard's title face
--                                     (its figures as tall as its capitals) at BM.WORDS.count
BM.RING = DATA.ring
if DATA.ring and DATA.progress then
	BH.AddSheet(MEDIA .. "progress", DATA.progress.sheet[1], DATA.progress.sheet[2], DATA.progress.parts)
else
	BM.RING = nil
end
BM.EMBLEM = { kill = "emblem_kill", obj_use = "emblem_use", obj_explore = "emblem_explore", loot = "emblem_loot",
	quest_mark = "emblem_quest" }
-- (MOP1, measured against the quest banner at about 4.4 of its px a unit) the objective's name on the crimson, the
-- word "Complete" on the parchment, the count on its plate: Alegreya's capitals 0.649 of its size, Cinzel's figures
-- 0.7 of its
BM.WORDS.name = 20.5
BM.WORDS.word = 17
BM.WORDS.count = 17

function BM.Ring(across)
	local r = DATA.ring
	local side = across / r.share
	return side, side * r.well, side * r.channel[1], side * r.channel[2]
end

function BM.RingFile(which)
	return MEDIA .. DATA.ring.files[which]
end

function BM.Wide(tex, name, across)
	BH.Whole(tex, name)
	local p = BH.Piece(name)
	local w = across / (DATA.share[name] or 1)
	local h = w * (p[4] - p[2]) / (p[3] - p[1])
	tex:SetSize(w, h)
	return w, h
end

function BM.Count(fs, material)
	local Design = MelloUI.Design
	local face = fs and Design and Design:Role("QuestMomentTitle")
	if not face then
		return false
	end
	local ok = MelloUI:SetFace(fs, face, BM.WORDS.count, Design:Flag(material))
	Design:Shadow(fs, material)
	return ok and true or false
end
