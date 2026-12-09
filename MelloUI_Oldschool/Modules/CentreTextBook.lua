--------------------------------------------------------------------------------
-- MelloUI Oldschool - the big texts in the middle of the screen in the Book's style (2.1.117; the user's pick
-- "3. Zone text: 4" of Workspace/BuildData/masters/gilded_chronicle/production/timers_zone_concept_take1, the plan
-- docs/plans/buffs-book.md)
--
-- Oldschool's dress of the zone text and the centre texts (MelloUI.CentreDress, the provider Core/Notice.lua's zone
-- text section names): while Oldschool's effects are on (Kit:IsOn("effects"), as the moment's line's banner) and the
-- Design Standard is here, the soft band and the gold rule stand down on every one of them, and
--   * the zone's name, the subzone's name and the PvP lines wear the standard's serif (the chapter heading's face,
--     Alegreya Bold: the concept's letters) at the game's own sizes (32 / 26 / 22), always -- whatever the player's
--     Titles face (the user, 2026-12-09: "Always concept");
--   * the red errors, the yellow info lines, raid warnings and boss emotes keep the interface text's face (Font
--     Style applying) -- the concept shows none of them; they follow the same look otherwise;
--   * the zone lines as concept 4 draws them: no outline, a deep dark shadow under the letters (the standard's
--     picture caption, PC: warm light text over a picture); the centre texts as the standard's text over the world
--     (OW): a thin dark outline round each letter and a dark shadow under it;
--   * the zone's name in the concept's gold and the subzone's in its ivory (the user, 2026-12-09: "Yes, like
--     concept"), laid after the game's own colour at each zone change (CD.Ink, from Core/Notice.lua); the PvP lines
--     keep the game's colours (they say whose ground it is), as the centre texts do (an error's red); the game keeps
--     its places, its sizes and its fading;
--   * either PvP line ("(Contested Territory)", "(Horde Territory)" ...) has a brass flourish each side (ChatGPT's
--     pieces, ORDER ZT1, cut by Tools/make_book_zone.py into Media/Zone: ns.ZoneBookData), laid by anchors on its
--     text (as wide as its text while styled), on the zone frame's own holder: they fade and hide with it. Not cut
--     yet: no flourishes.
-- The dress is the look's own: it stands in with Text Shade (Tweaks textShade) on or off (the user's game, 2.1.117:
-- with Text Shade off they saw only the game's zone text); Text Shade is the soft band, shadow and rule under an
-- undressed text (Look.Wanted, Core/Notice.lua).
--
-- Nothing at login: the dress is a table and three bus listeners; the flourishes are made with the first PvP line
-- shown (two textures a line).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local Look = MelloUI and MelloUI.CentreLook
if not (Kit and Look) then
	return
end

local OWNER = "Oldschool: the centre texts"

local CD = {
	-- the faces of the zone lines: the standard's chapter heading (a zone entered is a chapter begun), the PvP line
	-- its compact one -- the face only; the size is the game's
	ROLE = { zone = "ChapterHeading", subzone = "ChapterHeading", pvp = "ChapterHeadingCompact" },
	MATERIAL = "OW",   -- the centre texts: the standard's text over the world, outlined, a dark shadow under it
	WORLD = "PC",      -- the zone lines (concept 4): no outline, the deep dark shadow
	-- the zone lines' inks (concept 4: the name gold, the subzone ivory). The standard has no gold or ivory text role by
	-- name: its text over the world's nearest to the concept's letters (measured on the sheet: the name #F3BF2F ->
	-- WarningText #FFD36D, the subzone #F8EEC9 -> HoverText #FFF4D5). A PvP line has none: the game's colour stays
	INK = { zone = "WarningText", subzone = "HoverText" },
	INK_MATERIAL = "OW",
	DATA = ns.ZoneBookData,
	marks = setmetatable({}, { __mode = "k" }),   -- [a zone line's record] = { left, right }
}
MelloUI.CentreDress = CD

function CD.On()
	local Design = MelloUI.Design
	return Kit:IsOn("effects") and Design ~= nil and Design:Ready() and true or false
end

function CD.Text(rec, fs, kind)
	local Design = MelloUI.Design
	local role = CD.ROLE[kind]
	-- (a zone line always in the standard's serif, the player's own Titles face or not: "Always concept")
	local face = role and rec.size and Design:Role(role) or nil
	local material = face and CD.WORLD or CD.MATERIAL
	if face then
		-- (out of Font Style's list first: its refresh would put the game's face back)
		MelloUI:StyleFont(fs)
		MelloUI:SetFace(fs, face, rec.size, Design:Flag(material), rec.object or nil)
	elseif rec.object then
		-- a centre text through Font Style, outlined, in the interface text's face; a zone line only when the
		-- standard lacks its role, then in the Titles face (the zone font object's own role is the Interface text's)
		MelloUI:StyleFont(fs, role and "fontTitle" or nil, rec.object, nil, nil, true)
	else
		return false
	end
	Design:Shadow(fs, material)
	return true
end

-- a flourish: the piece's art on the line's holder, `point` of it on the text's `rel` (its gap away)
local function Flourish(line, part, point, rel, dx)
	local D = CD.DATA
	local p = D.parts[part]
	local tex = line.holder:CreateTexture(nil, "ARTWORK")
	tex:SetTexture("Interface\\AddOns\\MelloUI_Oldschool\\Media\\Zone\\" .. D.file)
	tex:SetTexCoord(p[1] / D.sheet[1], p[3] / D.sheet[1], p[2] / D.sheet[2], p[4] / D.sheet[2])
	local size = line.size or 22
	tex:SetSize(D.mark.w * size, D.mark.h * size)
	tex:SetPoint(point, line.fs, rel, dx * D.mark.gap * size, D.mark.y * size)
	return tex
end

-- the subzone's line holds the zone's own name (2.1.117, the user's game: "Searing Gorge" in ivory): out of a subzone
-- onto the zone's open ground the game writes the zone's name there (ZoneText_OnEvent: no subzone, or one of its name)
local function ZoneNamed()
	local Text = MelloUI.Safe.Text
	local zone, sub = Text(_G.GetZoneText()), Text(_G.GetSubZoneText())
	return sub ~= nil and (sub == "" or sub == zone)
end

-- a zone line in its ink (Notice.lua: after the game's handler has laid its colours, and as the dress goes on). The
-- game's colour is never read, compared or written back: the game lays it again at every zone change, ours after it
function CD.Ink(line)
	local name = CD.INK[line.kind == "subzone" and ZoneNamed() and "zone" or line.kind]
	local r, g, b
	if name then
		r, g, b = MelloUI.Design:Ink(CD.INK_MATERIAL, name)
	end
	if r and line.fs then
		line.fs:SetTextColor(r, g, b, 1)
	end
end

function CD.Marks(line, shown)
	local m = CD.marks[line]
	if not m then
		if not (shown and line.kind == "pvp" and CD.DATA and line.holder) then
			return
		end
		m = { Flourish(line, "left", "RIGHT", "LEFT", -1), Flourish(line, "right", "LEFT", "RIGHT", 1) }
		CD.marks[line] = m
	end
	for i = 1, #m do
		m[i]:SetShown(shown and true or false)
	end
end

-- the dress switched (the look's effects), the standard's faces arrived, or the player's fonts changed: every made
-- text styled again (Look.Again: a text not made yet waits for its first show)
local function Again()
	Look.Again()
end
MelloUI:On("look:effects", Again, OWNER)
MelloUI:On("design", Again, OWNER)
MelloUI:On("fonts", Again, OWNER)
