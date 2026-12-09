--------------------------------------------------------------------------------
-- MelloUI Oldschool - your buffs and debuffs on the Book's brass rings (2.1.117; the user's pick B of the concept
-- aura_rows_concept_take1: "2. Buffs and debuffs: B" -- round brass rings, round icons, the time under the icon, the
-- count in its corner). Plan: docs/plans/buffs-book.md.
-- The art is ChatGPT's painting of take B's ring as pieces (Tools/make_book_auras.py; Media/Auras/rings.tga, its
-- numbers Media/AurasBook.lua, ns.AurasBookData): the ring, the debuff's band (white: the engine tints it in the
-- aura's type colour, as it tints the game's type border) and the ring's shade on the icon, each the same square.
-- One more value of Aura Border ("book", the first and Oldschool's default: KitPainted.lua's kind), drawn by Auras'
-- ApplyAuraLook (Modules/Auras.lua) on YOUR rows only -- your buffs, your separate debuffs, their weapon buffs; the
-- player frame's, the target's and the nameplates' rows keep Thin (the Design Standard leaves unit frames and
-- nameplates as they are).
--   Kit.BookAura.Piece(tex, name)   a piece of the sheet on a texture ("ring", "band", "shade")
--   Kit.BookAura.Side(size)         the square's side round a button of `size` units (the ring's outer edge at fit)
--   Kit.BookAura.Icon(size)         the round icon's diameter in that square (just past the ring's opening)
--   Kit.BookAura.MASK               the round mask the icon wears (the game's portrait mask)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local DATA = ns.AurasBookData
if not (Kit and DATA and Kit.auraLooks) then
	return
end
local FILE = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Auras\\" .. DATA.file

local BA = { data = DATA, MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask" }
Kit.BookAura = BA

-- the value, first among Aura Border's (the picker draws it: Kit:ChoicePicture's `book`, KitWindowPainted.lua)
table.insert(Kit.auraLooks, 1, { value = "book", label = "Book rings", book = true })

function BA.Piece(tex, name)
	local p = DATA.parts[name]
	if not (tex and p) then
		return
	end
	local W, H = DATA.sheet[1], DATA.sheet[2]
	tex:SetTexture(FILE)
	tex:SetTexCoord(p[1] / W, p[3] / W, p[2] / H, p[4] / H)
end

function BA.Side(size)
	return (tonumber(size) or 30) * DATA.fit / DATA.ring
end

function BA.Icon(size)
	return BA.Side(size) * DATA.icon
end
