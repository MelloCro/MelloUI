--------------------------------------------------------------------------------
-- MelloUI - Design (2.1.117)
--
-- The Design Standard's one registry (docs/DESIGN-STANDARD.md; the user, 2026-12-07: "a permanent MelloUI Design
-- Standard, not merely a one-time visual overhaul", the fonts, sizes and colours "resolved centrally"). A text of
-- the Oldschool look asks here by what it is (its type role), what it stands on (its material) and what it means
-- (a colour role, or one of the game's own meanings); no module keeps a font, a size or a colour of its own.
--
-- The values are Oldschool's (MelloUI_Oldschool/Media/DesignStandard.lua, made from the document by
-- Tools/make_design_standard.py) and are handed over when that addon loads: without it nothing here answers and
-- every caller keeps the look it has (Modern and Default never ask).
--
--   Design.Register(data)                    Oldschool's data (once, at its load)
--   Design:Ready() -> bool                   the data is here
--   Design.Data() -> table                   the handed-over table itself, to read (the tests)
--   Design:Role(role[, text]) -> face, size, case, gap, across, down      a type role: the face's file, its size
--       in UI units (the standard's px at the game's own scale), "o" original / "t" title / "s" sentence / "u"
--       upper, the extra line spacing, "L" "C" "R", "T" "M" "B"; nil for a role the standard does not have.
--       `text`: what the role is to show -- a face without Cyrillic letters (Cinzel) hands a text with such
--       letters to its stand-in (the standard's 1.6: Alegreya of the same weight, for the whole text)
--   Design:StandIn(role) -> face, size      the whole path of the stand-in of a role's face (1.6: Alegreya of the
--       same weight for Cinzel) and the role's size; nil for a role whose face has none. (2.1.117: a moment's banner
--       words in the concept's letter case, which Cinzel has no small letters for)
--   Design:Type(fs, role[, flags, object, text]) -> ok    the role's face, size and line spacing on a text
--       (MelloUI:SetFace: its other alphabets stay); `flags` the font flag ("" by default: the material's is
--       Design:Flag's); `text` as above
--   Design:Write(fs, role, text[, flags, object]) -> ok    the text written in the role's type and case: the face
--       that can show it (1.6), capitals where the role or the stand-in asks. For a text that changes: the face
--       is put on again only when it is another one
--   Design:Align(fs, role)                   the role's alignment on a text
--   Design:Case(role, text) -> text          capitals where the role says upper (a name from the game or a player
--       is never a role of that kind), and for a Cyrillic text of a role whose face stands in for it (1.6: the
--       capitals keep what Cinzel's gave); a secret or a text that is no string comes back as it is
--   Design.Upper(text) -> text               a text in capitals: Latin with its accents, Cyrillic; escape sequences
--       (a colour, a picture, a link's data) are left as they are
--   Design:Ink(material, name) -> r, g, b    a colour role on a material ("LP", "PrimaryText"); PC answers as DS,
--       MC from the map's own names
--   Design:Game(kind, name, material) -> r, g, b    one of the game's meanings on a material: kind "quality" (name
--       the game's number 0-6 or its word), "class" (the class file, "PRIEST"), "reaction", "difficulty",
--       "channel", "money", "line", "state" (the document's names)
--   Design:Flag(material) -> flags           the font flag a material asks for ("" or "OUTLINE")
--   Design:Shadow(fs, material[, over])      the material's hard shadow on a text (`over`: one of the texts over a
--       changing fill, the document's 2.3)
--   Design:Paint(fs, material, name)         a colour role and the material's shadow on a text
--   Design:Text(fs, role, material, name[, object, text])   all of it: the role's type with the material's flag,
--       the colour role and the shadow (`text` as Design:Role's: it is not written)
--   Design:Fill(kind, name) -> r, g, b[, a]  "bars", "cast", "dividers" (with its alpha), "rows" (with its alpha)
--   Design:State(state) -> fill r, g, b, border r, g, b, the text's colour role     a control's state
--
-- Nothing at login but the table; a colour is read out of its "RRGGBB" on its first ask.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI

local Design = {}
MelloUI.Design = Design

local Secret = MelloUI.Safe.IsSecret

local data            -- Oldschool's, once handed over
local rgb = {}        -- ["RRGGBB"] = { r, g, b }, read on the first ask
local facePath = {}   -- [face id] = its file's whole path

-- the game's own keys for the document's names
local QUALITY = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Artifact" }
local CLASS = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
	SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
-- a material that takes another's colours (a picture's caption: dark stone's, on its own dark backing)
local INK_OF = { PC = "DS" }
local ACROSS = { L = "LEFT", C = "CENTER", R = "RIGHT" }
local DOWN = { T = "TOP", M = "MIDDLE", B = "BOTTOM" }

local function RGB(hex)
	if type(hex) ~= "string" then
		return nil
	end
	local c = rgb[hex]
	if not c then
		local r, g, b = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
		if not (r and g and b) then
			return nil
		end
		c = { r / 255, g / 255, b / 255 }
		rgb[hex] = c
	end
	return c[1], c[2], c[3]
end

function Design.Register(d)
	if type(d) ~= "table" or type(d.roles) ~= "table" or type(d.ink) ~= "table" then
		return
	end
	data = d
	wipe(facePath)
	MelloUI:Fire("design")
end

function Design:Ready()
	return data ~= nil
end

-- (the tests and the test client's fixture: the handed-over table itself, to read)
function Design.Data()
	return data
end

-- a face's whole path by its id (nil for an id the standard does not have)
local function Face(id)
	local face = facePath[id]
	if not face then
		local file = id and data.faces[id]
		if not file then
			return nil
		end
		face = data.fonts .. file
		facePath[id] = face
	end
	return face
end

-- (measured in the test client, 2026-12-07: a font family whose Cyrillic member is another face of ours is not
-- drawn by that member -- the Latin member draws the text, its Cyrillic as boxes; only the game's own Cyrillic file
-- is. So the stand-in is no member of the role's family: it is the face of the whole text, picked by the text.)
-- Does a role's face hand this text to its stand-in? The stand-in's id, or nil. A secret is never read.
local function StandIn(r, text)
	local other = data.standin and data.standin[r[1]]
	if other and not Secret(text) and type(text) == "string" and text:find("[\208-\211]") then
		return other
	end
	return nil
end

function Design:Role(role, text)
	local r = data and data.roles[role]
	if not r then
		return nil
	end
	local face = Face(StandIn(r, text) or r[1]) or Face(r[1])
	if not face then
		return nil
	end
	return face, r[2], r[3], r[4], r[5], r[6]
end

function Design:StandIn(role)
	local r = data and data.roles[role]
	local other = r and data.standin and data.standin[r[1]]
	local face = other and Face(other)
	if not face then
		return nil
	end
	return face, r[2]
end

local worn = setmetatable({}, { __mode = "k" })   -- [a text Design:Write dressed] = the face, size and flags on it

function Design:Type(fs, role, flags, object, text)
	local face, size, _, gap = self:Role(role, text)
	if not (face and fs) then
		return false
	end
	flags = type(flags) == "string" and flags or ""
	local ok = MelloUI:SetFace(fs, face, size, flags, object)
	if type(fs.SetSpacing) == "function" then
		fs:SetSpacing(gap or 0)
	end
	worn[fs] = ok and (face .. "\n" .. size .. "\n" .. flags) or nil
	return ok and true or false
end

function Design:Write(fs, role, text, flags, object)
	local face, size = self:Role(role, text)
	if not (face and fs) then
		return false
	end
	flags = type(flags) == "string" and flags or ""
	local ok = true
	if worn[fs] ~= face .. "\n" .. size .. "\n" .. flags then
		ok = self:Type(fs, role, flags, object, text)
	end
	fs:SetText(self:Case(role, text))
	return ok
end

function Design:Align(fs, role)
	local face, _, _, _, across, down = self:Role(role)
	if not (face and fs) then
		return
	end
	if ACROSS[across] and type(fs.SetJustifyH) == "function" then
		fs:SetJustifyH(ACROSS[across])
	end
	if DOWN[down] and type(fs.SetJustifyV) == "function" then
		fs:SetJustifyV(DOWN[down])
	end
end

-- A text in capitals. The game's own upper case knows plain Latin only (and goes byte by byte: never let loose on
-- a letter of two bytes), so: a-z; the accented Latin letters of the game's languages (U+00E0-U+00FE without the
-- division sign, the French oe, y with dots); Cyrillic (U+0430-U+045F). An escape sequence is no text: a colour
-- code, a line break, a picture, an atlas, a link's data stay as they are (a link's words are raised).
local function Raise(s)
	s = s:gsub("[a-z]+", string.upper)
	s = s:gsub("\195([\160-\182\184-\190])", function(c)
		return "\195" .. string.char(c:byte() - 32)
	end)
	s = s:gsub("\195\191", "\197\184")
	s = s:gsub("\197\147", "\197\146")
	s = s:gsub("\208([\176-\191])", function(c)
		return "\208" .. string.char(c:byte() - 32)
	end)
	s = s:gsub("\209([\128-\143])", function(c)
		return "\208" .. string.char(c:byte() + 32)
	end)
	s = s:gsub("\209([\144-\159])", function(c)
		return "\208" .. string.char(c:byte() - 16)
	end)
	return s
end

-- (an escape sequence's end by its letter: a picture's and an atlas's run to their closing pair)
local CLOSER = { T = "|t", A = "|a", K = "|k" }

function Design.Upper(text)
	if Secret(text) or type(text) ~= "string" then
		return text
	end
	if not text:find("|", 1, true) then
		return Raise(text)
	end
	local out, at, n = {}, 1, #text
	while at <= n do
		local bar = text:find("|", at, true)
		if not bar then
			out[#out + 1] = Raise(text:sub(at))
			break
		end
		if bar > at then
			out[#out + 1] = Raise(text:sub(at, bar - 1))
		end
		local kind = text:sub(bar + 1, bar + 1)
		local stop
		if kind == "c" then
			stop = bar + 9                                   -- |cAARRGGBB
		elseif kind == "H" then
			local _, e = text:find("|h", bar + 2, true)      -- |Hdata|h: the words after it are text again
			stop = e or n
		elseif CLOSER[kind] then
			local _, e = text:find(CLOSER[kind], bar + 2, true)
			stop = e or n
		else
			stop = bar + 1                                   -- |r, |n, |h, ||
		end
		out[#out + 1] = text:sub(bar, stop)
		at = stop + 1
	end
	return table.concat(out)
end

function Design:Case(role, text)
	local r = data and data.roles[role]
	if not r or Secret(text) or type(text) ~= "string" then
		return text
	end
	if r[3] == "u" or StandIn(r, text) then
		return Design.Upper(text)
	end
	return text
end

function Design:Ink(material, name)
	if not data then
		return nil
	end
	if material == "MC" then
		return RGB(data.mapInk[name])
	end
	local set = data.ink[INK_OF[material] or material]
	if not set then
		return nil
	end
	return RGB(set[name])
end

function Design:Game(kind, name, material)
	local set = data and data.game[kind]
	if not set then
		return nil
	end
	if kind == "quality" and type(name) == "number" then
		name = QUALITY[name]
	elseif kind == "class" then
		name = CLASS[name] or name
	end
	local row = set[name]
	if not row then
		return nil
	end
	return RGB(row[data.palette[material] or "Original"] or row.Original)
end

function Design:Flag(material)
	local s = data and data.shadow[material]
	return s and s[1] or ""
end

function Design:Shadow(fs, material, over)
	local s = data and ((over and data.over[over]) or data.shadow[material])
	if not (s and fs and type(fs.SetShadowColor) == "function") then
		return
	end
	local r, g, b = RGB(s[2])
	if not r or s[3] <= 0 then
		fs:SetShadowColor(0, 0, 0, 0)
		fs:SetShadowOffset(0, 0)
		return
	end
	fs:SetShadowColor(r, g, b, s[3] / 100)
	fs:SetShadowOffset(s[4], s[5])
end

function Design:Paint(fs, material, name)
	local r, g, b = self:Ink(material, name)
	if r and fs then
		fs:SetTextColor(r, g, b, 1)
	end
	self:Shadow(fs, material)
	return r ~= nil
end

function Design:Text(fs, role, material, name, object, text)
	local ok = self:Type(fs, role, self:Flag(material), object, text)
	self:Paint(fs, material, name or "PrimaryText")
	return ok
end

function Design:Fill(kind, name)
	local set = data and data[kind]
	local v = set and set[name]
	if type(v) == "table" then
		local r, g, b = RGB(v[1])
		return r, g, b, r and v[2] / 100 or nil
	end
	return RGB(v)
end

function Design:State(state)
	local s = data and data.states[state]
	if not s then
		return nil
	end
	local fr, fg, fb = RGB(s[1])
	local br, bg, bb = RGB(s[2])
	return fr, fg, fb, br, bg, bb, s[3]
end
