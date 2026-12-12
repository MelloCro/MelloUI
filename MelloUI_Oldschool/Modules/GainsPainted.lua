--------------------------------------------------------------------------------
-- MelloUI Oldschool - Gains' lines as the concept draws them (2.1.117; the user's answer "As concept" to concept
-- sheet 5's feed, 2026-12-08: docs/plans/hud-moments-feed.md)
--
-- Each line on the feed's painted band (the dark slate between two gold rules, Kit.BookMoments.Band), a picture at
-- its left and a sentence beside it, as the concept's four lines:
--   an item         "You receive: [Thorium Bar] x3" -- the item's icon in the brass frame (the frame, the icon on its
--                   well, the frame's ring over it), its name in brackets in its quality colour
--   money           "You receive: 25 (gold) 14 (silver) 61 (copper)" -- the coin pile, the painted coins in the line
--   reputation      the game's "Reputation with Thorium Brotherhood increased by 250." -- the shield
--   experience      the game's "You gain 18,750 experience." -- the XP badge, "XP" on it
-- and what Gains has that the concept does not draw, in the same dress: a bought item ("Bought: [Item] x5", its
-- icon), a currency ("You receive: [Honor] x120", the currency's own icon in the frame), a skill (the game's "Your
-- skill in Defense has increased to 57.", the open book on its blue plate: the sheet draws no skill line, the user
-- picked it from ChatGPT's four, 2026-12-09).
--
-- How: Gains' dress (Modules/Gains.lua, M.dress), asked at each line -- on while Oldschool's effects are
-- (Kit:IsOn("effects")) and the Design Standard is here. Its parts lie on Gains' own pooled lines (made once per
-- line, at its first dressed fill: nothing per gain), so the place, mover, hold, fade and slide stay Gains'. The look
-- switched or the fonts changed: the lines shown laid again (Gains' M.Redress, on the bus's look:effects and fonts).
--
-- The sentence at the concept's size, on the player's own face (the brain, 2026-12-08: "Text size: the concept's
-- (about 17 at its scale), the D.Sized way so the player's own face wins"; "i want 1-1 similatiry to the concept!"
-- outranks the standard's 13 to 15 here): its font object's face (MelloUI's copy of GameFontHighlight: the player's
-- font pick) G.UP units over that object's size -- the concept's capitals are 12.1 units high, 17 units of the face
-- at the game's own 12. Its inks over the world (OW): the lead ("You receive:") as a heading, the rest the primary
-- text. The game's meanings as the standard gives them for dark stone (the band under the words; its "Dark" set,
-- which is what the concept paints: the item's quality, the experience's violet); the reputation's lavender the
-- game's own colour for that line in the chat (the player's faction-change colour), brightened as the standard
-- brightens the game's colours over the world (its party channel AAAAFF to C1C1FF), G.LIFT of the way to white. The
-- badge's "XP" in the standard's NumericValueLarge.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BM = Kit and Kit.BookMoments
local Design = MelloUI and MelloUI.Design
local Gains = MelloUI and MelloUI.modules and MelloUI.modules.Gains
if not (BM and BM.FEED and Design and Gains) then
	return   -- (no art: every line as Gains draws it)
end

local format, floor, type, tostring = string.format, math.floor, type, tostring
local Num, Text = MelloUI.Safe.Number, MelloUI.Safe.Text

local G = {
	PITCH = 52,            -- one line's slot (the concept's 52 units)
	ICON_X = 26,           -- the picture's middle, from the line's left
	TEXT_X = 62,           -- the sentence's left (the frame's right and 14 units)
	BAND_X = -20,          -- the band's left (its soft end): solid from under the frame on
	TEXT_PAD = 10,         -- the sentence's room ends this far inside the band's solid part
	ICON_CROP = 0.07,      -- an icon's own border cut away, in the well
	MATERIAL = "OW",
	GAME = "DS",           -- the game's meanings: as on the band's dark stone
	FONT = "GameFontHighlight",   -- the sentence's font object (the player's font pick)
	UP = 5,                -- units over that object's size: the concept's 17 at the game's own 12
	LIFT = 0.5,            -- the chat's faction colour, this share of the way to white (the concept's lavender)
	CHAT = { reputation = "COMBAT_FACTION_CHANGE" },
	ROLE = { item = "ItemGain", bought = "ItemGain", currency = "ItemGain", money = "MoneyGain", skill = "SkillGain",
		reputation = "ReputationGain", experience = "ExperienceGain" },
	STATE = { skill = "Skill gain", reputation = "Reputation gain", experience = "Experience gain" },
	PICTURE = { money = "feed_coins", reputation = "feed_shield", experience = "feed_xp", skill = "feed_skill" },
	FRAMED = { item = true, bought = true, currency = true },
	UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark",
}

local Dress = {}

function Dress.On()
	return Kit:IsOn("effects") and Design:Ready() and true or false
end

function Dress.Pitch()
	return G.PITCH
end

-- the words: MelloUI's own through the configurator's languages, the game's own sentences in the player's language
local function Tr(text)
	local W = MelloUI.Widgets
	return (W and W.Tr and W.Tr(text)) or text
end

-- one of the game's sentences with its numbers taken as text ("%d" -> "%s", a numbered one too), else ours
local gameFmt = {}
local function GameFmt(name, fallback)
	local f = gameFmt[name]
	if not f then
		local s = Text(_G[name])
		if s and s ~= "" then
			f = s:gsub("%%(%d*%$?)d", "%%%1s")
		else
			f = Tr(fallback)
		end
		gameFmt[name] = f
	end
	return f
end

local function Big(n)
	local f = _G.BreakUpLargeNumbers
	if type(f) == "function" then
		local ok, s = pcall(f, n)
		if ok and Text(s) then
			return s
		end
	end
	return tostring(n)
end

local function Hex(r, g, b)
	return format("|cff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

-- the picture of an item (the sample's own, else the game's by its id)
local function ItemIcon(row)
	if row.icon then
		return row.icon
	end
	local id = Num(row.id)
	local C = _G.C_Item
	local f = (type(C) == "table" and C.GetItemIconByID) or _G.GetItemIcon
	if id and type(f) == "function" then
		local ok, icon = pcall(f, id)
		if ok and icon ~= nil and not MelloUI.Safe.IsSecret(icon) then
			return icon
		end
	end
	return G.UNKNOWN
end

-- a line's parts, made at its first dressed fill
local function Parts(row)
	local P = row.gainsDress
	if P then
		return P
	end
	P = {}
	P.band = row:CreateTexture(nil, "BACKGROUND", nil, 0)
	BM.Band(P.band)
	local F = BM.FEED
	-- (the band's rules about the line's middle)
	local mid = (F.rules[1] + F.rules[2]) / 2
	P.band:SetPoint("TOPLEFT", row, "LEFT", G.BAND_X, mid)
	P.frame = row:CreateTexture(nil, "ARTWORK", nil, 0)
	BM.Piece(P.frame, "feed_frame", BM.ACROSS.feed_frame)
	P.frame:SetPoint("CENTER", row, "LEFT", G.ICON_X, 0)
	local W = BM.WELL
	P.icon = row:CreateTexture(nil, "ARTWORK", nil, 1)
	P.icon:SetPoint("TOPLEFT", P.frame, "TOPLEFT", W[1], -W[2])
	P.icon:SetPoint("BOTTOMRIGHT", P.frame, "BOTTOMRIGHT", -W[3], W[4])
	P.icon:SetTexCoord(G.ICON_CROP, 1 - G.ICON_CROP, G.ICON_CROP, 1 - G.ICON_CROP)
	P.ring = row:CreateTexture(nil, "ARTWORK", nil, 2)
	BM.Piece(P.ring, "feed_ring", BM.ACROSS.feed_ring)
	P.ring:SetPoint("CENTER", P.frame, "CENTER")
	P.picture = row:CreateTexture(nil, "ARTWORK", nil, 0)
	P.picture:SetPoint("CENTER", row, "LEFT", G.ICON_X, 0)
	P.xp = row:CreateFontString(nil, "OVERLAY")
	P.xp:SetPoint("CENTER", P.picture, "CENTER", 0, 0)
	Design:Shadow(P.xp, G.MATERIAL)
	P.text = row:CreateFontString(nil, "OVERLAY")
	P.text:SetPoint("LEFT", row, "LEFT", G.TEXT_X, 0)
	-- (as wide as the band's solid part; as high as its words, about the line's middle: the rules' middle)
	P.text:SetWidth(G.BAND_X + F.w - F.solid[2] - G.TEXT_PAD - G.TEXT_X)
	P.text:SetJustifyH("LEFT")
	P.text:SetWordWrap(true)
	if P.text.SetMaxLines then
		P.text:SetMaxLines(2)
	end
	Design:Shadow(P.text, G.MATERIAL)
	row.gainsDress = P
	return P
end

-- the sentence on its font object's face (the player's pick), G.UP over that object's size; set again only when the
-- fonts changed. Its size, or nil (no font object to read: the standard's role then)
local sized = setmetatable({}, { __mode = "k" })   -- [a line's text] = the fonts' stamp it was set at
local stamp = 0
local function Sized(fs)
	local base = _G[MelloUI.Widgets.FontObject(G.FONT)]
	local ok, face, size = false, nil, nil
	if type(base) == "table" and base.GetFont then
		ok, face, size = pcall(base.GetFont, base)
	end
	size = ok and Num(size)
	face = ok and Text(face)
	if not (face and size and size > 0) then
		return nil
	end
	size = size + G.UP
	if sized[fs] ~= stamp and MelloUI:SetFace(fs, face, size, Design:Flag(G.MATERIAL), base) then
		sized[fs] = stamp
	end
	return size
end

-- a kind's colour: the reputation's from the chat's own colour for its line, brightened; the others the standard's
local function KindInk(kind)
	local chat = G.CHAT[kind]
	local info = chat and type(_G.ChatTypeInfo) == "table" and _G.ChatTypeInfo[chat]
	if type(info) == "table" then
		local r, g, b = Num(info.r), Num(info.g), Num(info.b)
		if r and g and b then
			local k = G.LIFT
			return r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k
		end
	end
	if chat then
		return Design:Ink(G.MATERIAL, "FocusText")   -- (no chat colour yet: the standard's light blue)
	end
	return Design:Game("state", G.STATE[kind], G.GAME)
end

-- the money as the concept writes it: each coin that has a part, its number before it
local function MoneyWords(copper, size)
	local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
	local out, n = {}, 0
	local function Add(v, coin)
		n = n + 1
		out[n] = Big(v) .. " " .. BM.Coin(coin, size)
	end
	if g > 0 then
		Add(g, "coin_gold")
	end
	if s > 0 then
		Add(s, "coin_silver")
	end
	if c > 0 or n == 0 then
		Add(c, "coin_copper")
	end
	return table.concat(out, "  ")
end

-- the lead of an item's or the money's line ("You receive:") in the heading's ink
local function Lead(text)
	local r, g, b = Design:Ink(G.MATERIAL, "HeadingText")
	return r and (Hex(r, g, b) .. text .. "|r") or text
end

-- what the line says, and in which colour (the sentence's size, for the coins)
local function Words(row, kind, size)
	local count = Num(row.count) or 0
	if kind == "item" or kind == "bought" or kind == "currency" then
		local name = (kind == "currency" and Text(row.plain)) or Text(row.label) or ""
		local r, g, b
		if kind ~= "currency" then
			r, g, b = Design:Game("quality", Num(row.quality) or 1, G.GAME)
		end
		if not r then
			r, g, b = Design:Ink(G.MATERIAL, "PrimaryText")
		end
		local lead = Lead(kind == "bought" and Tr("Bought:") or Tr("You receive:"))
		local words = lead .. " " .. Hex(r, g, b) .. "[" .. name .. "]|r"
		if count > 1 then
			words = words .. " x" .. Big(count)
		end
		return words, "PrimaryText"
	elseif kind == "money" then
		return Lead(Tr("You receive:")) .. "  " .. MoneyWords(count, size + 1), "PrimaryText"
	elseif kind == "reputation" then
		return format(GameFmt("FACTION_STANDING_INCREASED", "Reputation with %s increased by %s."), Text(row.label) or "",
			Big(count))
	elseif kind == "experience" then
		return format(GameFmt("COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED", "You gain %s experience."), Big(count))
	end
	-- a skill: its new value while Show Skill Values is on
	local name = Text(row.label) or ""
	local db = Gains.db
	if row.rank and (not db or db.values ~= false) then
		return format(GameFmt("SKILL_RANK_UP", "Your skill in %s has increased to %s."), name, Big(row.rank))
	end
	return format(Tr("Your skill in %s has increased."), name)
end

function Dress.Fill(row)
	local kind = row.kind
	if not kind then
		return
	end
	local P = Parts(row)
	P.band:Show()
	-- the picture
	if G.FRAMED[kind] then
		P.frame:Show()
		P.ring:Show()
		P.icon:SetTexture(kind == "currency" and (row.icon or G.UNKNOWN) or ItemIcon(row))
		P.icon:Show()
		P.picture:Hide()
	else
		P.frame:Hide()
		P.ring:Hide()
		P.icon:Hide()
		local piece = G.PICTURE[kind]
		if piece then
			BM.Piece(P.picture, piece, BM.ACROSS[piece])
			P.picture:Show()
		else
			P.picture:Hide()
		end
	end
	if kind == "experience" then
		Design:Write(P.xp, "NumericValueLarge", Text(_G.XP) or "XP", Design:Flag(G.MATERIAL))
		local r, g, b = Design:Game("state", G.STATE.experience, G.MATERIAL)
		if r then
			P.xp:SetTextColor(r, g, b, 1)
		end
		P.xp:Show()
	else
		P.xp:Hide()
	end
	-- the sentence: at the concept's size on the player's face; without a font object to read, the standard's role
	local role = G.ROLE[kind] or "ItemGain"
	local size = Sized(P.text)
	local words, ink = Words(row, kind, size or select(2, Design:Role(role)))   -- (Dress.On: the standard is here)
	if size then
		P.text:SetText(words)
	else
		Design:Write(P.text, role, words, Design:Flag(G.MATERIAL))
	end
	local r, g, b
	if ink then
		r, g, b = Design:Ink(G.MATERIAL, ink)
	else
		r, g, b = KindInk(kind)
	end
	if r then
		P.text:SetTextColor(r, g, b, 1)
	end
	P.text:Show()
end

function Dress.Bare(row)
	local P = row.gainsDress
	if not P then
		return
	end
	P.band:Hide()
	P.frame:Hide()
	P.icon:Hide()
	P.ring:Hide()
	P.picture:Hide()
	P.xp:Hide()
	P.text:Hide()
end

Gains.dress = Dress
-- the look switched: the lines shown in the dress or out of it
MelloUI:On("look:effects", function()
	Gains.Redress()
end, "GainsPainted")
-- the fonts changed (a face picked, a size): the lines' texts set again
MelloUI:On("fonts", function()
	stamp = stamp + 1
	Gains.Redress()
end, "GainsPainted: the lines' text size")
MelloUI.GainsDress = { G = G, Dress = Dress }   -- (the tests')
