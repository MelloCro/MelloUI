--------------------------------------------------------------------------------
-- MelloUI - Fonts
--
-- Replaces the font used by every global font object (GameFontNormal,
-- SystemFont_*, NumberFont*, ChatFont*, ...) and the chat windows with the
-- chosen font, optionally scaled. Original fonts are remembered so the module
-- can be switched off again without a reload.
--
-- Available fonts: the four fonts shipped with the game, any font registered
-- with LibSharedMedia-3.0 by another addon (MelloUI.SharedMedia, Core/SharedMedia.lua: a pack loading after MelloUI
-- too, 2.1.32), and custom .ttf files listed in Media\CustomFonts.lua.
--
-- Not covered: floating combat text in the world and the 3D name text above
-- characters. Those are read from the Fonts folder at startup and cannot be
-- changed by an addon at runtime.
--------------------------------------------------------------------------------

local ADDON_NAME, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Fonts")
local hooksecurefunc = Perf.hooksecurefunc

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua): what
-- MelloUI:StyleFont reads from a font object and takes from its callers
local SafeText = MelloUI.Safe.Text
local SafeNumber = MelloUI.Safe.Number
local SM = MelloUI.SharedMedia

local DEFAULT_FONT = "Fonts\\FRIZQT__.TTF"

local BUILTIN_FONTS = {
	{ value = DEFAULT_FONT,            label = "Friz Quadrata (default)" },
	{ value = "Fonts\\ARIALN.TTF",     label = "Arial Narrow" },
	{ value = "Fonts\\MORPHEUS.TTF",   label = "Morpheus" },
	{ value = "Fonts\\SKURRI.TTF",     label = "Skurri" },
}

local function BuildFontList()
	local list = {}
	local seen = {}
	-- (`own`: a face's name, shown as it is in every language -- Core.lua's Languages section; the default's "(default)" is
	-- looked up)
	local function Add(value, label, own)
		if value and not seen[value] then
			seen[value] = true
			list[#list + 1] = { value = value, label = label or value, own = own ~= false or nil }
		end
	end

	for i, entry in ipairs(BUILTIN_FONTS) do
		Add(entry.value, entry.label, i > 1)
	end

	-- Custom fonts dropped into Media\Fonts and listed in Media\CustomFonts.lua.
	if type(MelloUI_CustomFonts) == "table" then
		for _, entry in ipairs(MelloUI_CustomFonts) do
			if type(entry) == "table" and entry.file then
				Add("Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Fonts\\" .. entry.file, entry.name or entry.file)
			end
		end
	end

	-- Fonts shared by other addons through LibSharedMedia-3.0 (MelloUI.SharedMedia: the reader)
	for _, entry in ipairs(SM.List("font")) do
		Add(entry.value, entry.label)
	end

	table.sort(list, function(a, b)
		if a.value == DEFAULT_FONT then return true end
		if b.value == DEFAULT_FONT then return false end
		return a.label:lower() < b.label:lower()
	end)
	return list
end

-- (one look C11, Q2) the faces a part of a frame picks for its own text:
-- MelloUI.FontFaces, the one table every part's Font row hands its schema --
-- "Shared" (the face the text wears without one: today's), then this list,
-- made at load, as the roles' own lists, and made again in place when a
-- SharedMedia pack registers fonts later (2.1.32: the packs load after MelloUI,
-- the bus's "sharedmedia"); MelloUI:FaceOf(value) is the one resolver -- the face's path, nil for
-- "shared", nothing, or a face no longer listed (a font file taken out of
-- Media\Fonts: the text keeps its shared face). A part's face works with this
-- module on or off: it is the part's own setting.
local roleLists = {}   -- every role's list (BuildRoleList's), refilled with the faces
local knownFonts = nil   -- (Semibold's, below: dropped when the faces are refilled)
do
	local known = {}
	local faces = { { value = "shared", label = "Shared" } }
	MelloUI.FontFaces = faces
	local function Fill()
		local fresh = BuildFontList()
		wipe(known)
		for _, entry in ipairs(fresh) do
			known[entry.value] = true
		end
		SM.Into(faces, 1, fresh)
		for _, list in ipairs(roleLists) do
			SM.Into(list, 1, fresh)
		end
		knownFonts = nil
	end
	Fill()
	-- (a pack's font asked for before the bus has refilled the lists: the reader knows it already)
	function MelloUI:FaceOf(value)
		if type(value) == "string" and (known[value] or SM.Known("font", value)) then
			return value
		end
		return nil
	end
	MelloUI:On("sharedmedia", function(kinds)
		if kinds.font then
			Fill()
		end
	end, "Fonts' faces")
end

-- The game draws its text with four faces; every font object descends from
-- one of them, and each role gets its own choice here (user, 2026-09-21):
--   text    Friz Quadrata  interface text: windows, buttons, tooltips, quest
--                          log, nameplate names, character names in the world
--   chat    Arial Narrow   chat windows and the numbers: bar values, cooldown
--                          counts, stack counts, damage on unit frames
--   title   Morpheus       window titles, quest and item names in dialogs,
--                          mail and book text
--   damage  Skurri         floating combat text in the world
-- "Keep the game's" leaves a role on its own face. The world faces (names
-- above characters, floating combat text) are read once at start-up: a
-- change there shows after /reload.
local ROLES = {
	-- (2.1.116; seen in the client 2026-12-06: with the game's face in the name -- "Chat & numbers (Arial Narrow)" --
	-- a row outgrew its half of the page in a wide face and took a line of its own, the row before it left with an
	-- empty half. The names as the size sliders have them; which of the game's faces a role replaces is in the
	-- comment above)
	{ key = "fontText",   match = "frizqt",   name = "Interface text",
	  desc = "The font of window text, buttons, tooltips and names. Names over characters change after a /reload." },
	{ key = "fontChat",   match = "arialn",   name = "Chat & numbers",
	  desc = "The font of numbers: cooldowns, stacks and counts." },
	{ key = "fontTitle",  match = "morpheus", name = "Titles & headers",
	  desc = "The font of window titles, dialog headings, mail and books." },
	{ key = "fontDamage", match = "skurri",   name = "Game numbers",
	  desc = "The font of damage numbers over enemies and hit numbers on portraits. The game's own numbers change after a /reload." },
}

local KEEP = "default"

local function RoleFor(path)
	local lower = type(path) == "string" and path:lower() or ""
	for _, role in ipairs(ROLES) do
		if lower:find(role.match, 1, true) then
			return role.key
		end
	end
	return "fontText"
end

local function BuildRoleList()
	local list = { { value = KEEP, label = "Keep the game's" } }
	for _, entry in ipairs(BuildFontList()) do
		list[#list + 1] = entry
	end
	roleLists[#roleLists + 1] = list
	return list
end

-- Each role has its own size slider (user, 2026-09-22); `scale`, the old
-- single slider, is folded into them once and taken out (MigrateScale).
-- The player's own size only (0.19.4, the options audit: Size Title and
-- Size Text took over Scale Title and Scale Text, which a Font Style also
-- used for its faces' correction, FaceFactor below; MelloUI:MergeSettings
-- carries an old save). The damage numbers have no size here: the game
-- sizes its text around you itself (Scale Damage, gone in 0.19.4).
local SCALE_KEY = { fontText = "sizeText", fontChat = "scaleChat", fontTitle = "sizeTitle" }
local IS_ROLE = {}   -- [roleKey] = true, filled from ROLES
-- The title role's default is the kit's face (user, 2026-09-22: "make it
-- Enchanted Land as default"); the other roles keep the game's.
local TITLE_DEFAULT = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Fonts\\EnchantedLand.ttf"

-- Font Styles (user, 2026-09-23: "make all 6 as presets in the Fonts
-- options"): the six pairings of the font study (themed, readability first),
-- each a face for the titles, the interface text and the chat and numbers,
-- with sizes that give every body face the same x-height as the game's own
-- and the titles a size like Enchanted Land's. The damage numbers keep their
-- own choice. Choosing a style sets those six options; changing any of them
-- afterwards shows Custom.
local FONT_DIR = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Fonts\\"
local NUMBERS = "NotoSans\\NotoSans_Condensed-Bold.ttf"   -- narrow, clear figures, in every style
local STYLES = {
	-- (2026-10-20, the user's pick for the modern look: one font for everything, "to fit this theme") Fredoka's round
	-- letters, the icon set's soft cartoon shapes in type; the default (below). Its text sized as Noto Sans (the
	-- same x-height and width, measured), its titles at Cinzel's 0.7 (the same capital height, measured)
	-- (`damage`: the one style that sets the damage numbers too -- one face for everything, the user's Combat Text in
	-- it, 2026-10-20)
	{ value = "fredoka", paper = "Fredoka\\Fredoka-SemiBold.ttf", label = "Fredoka", title = "Fredoka\\Fredoka-SemiBold.ttf",
	  titleScale = 0.7, text = "Fredoka\\Fredoka-Medium.ttf", textScale = 1, damage = "Fredoka\\Fredoka-SemiBold.ttf",
	  desc = "MelloUI's own round letters, made to fit its icons. The default." },
	{ value = "scriptorium", paper = "Alegreya\\Alegreya-SemiBold.ttf", label = "Scriptorium", title = "Cinzel\\Cinzel-Bold.ttf", titleScale = 0.7,
	  text = "Alegreya\\Alegreya-Regular.ttf", textScale = 1.1, desc = "Carved capitals over a warm book face." },
	{ value = "chronicle", paper = "SourceSerif4\\SourceSerif4-SemiBold.ttf", label = "Chronicle", title = "AlegreyaSC\\AlegreyaSC-Bold.ttf", titleScale = 0.75,
	  text = "SourceSerif4\\SourceSerif4-Regular.ttf", textScale = 1.05, desc = "Small capitals over the most readable book face." },
	{ value = "oldtome", paper = "Spectral\\Spectral-SemiBold.ttf", label = "Old Tome", title = "IMFellEnglish\\IMFellEnglish-Regular.ttf", titleScale = 0.8,
	  text = "Spectral\\Spectral-Regular.ttf", textScale = 1.2, desc = "Aged print, like an old book." },
	{ value = "warband", paper = "CrimsonPro\\CrimsonPro-SemiBold.ttf", label = "Warband", title = "PirataOne\\PirataOne-Regular.ttf", titleScale = 0.85,
	  text = "CrimsonPro\\CrimsonPro-SemiBold.ttf", textScale = 1.25, desc = "Bold blackletter: the boldest look." },
	{ value = "clarity", paper = "NotoSans\\NotoSans-SemiBold.ttf", label = "Clarity", title = "Cinzel\\Cinzel-Bold.ttf", titleScale = 0.7,
	  text = "NotoSans\\NotoSans-Regular.ttf", textScale = 1, desc = "Plain letters: the easiest to read at small sizes." },
	{ value = "gothic", paper = "Alegreya\\Alegreya-SemiBold.ttf", label = "Gothic", title = "EnchantedLand.ttf", titleScale = 1,
	  text = "Alegreya\\Alegreya-Regular.ttf", textScale = 1.1, desc = "Gothic titles over a book face." },
}
local STYLE = {}
local styleValues = { { value = "custom", label = "Custom" } }
for _, s in ipairs(STYLES) do
	STYLE[s.value] = s
	styleValues[#styleValues + 1] = { value = s.value, label = s.label }
end

-- A face's own size correction in a role (0.19.4, the options audit): the
-- styles' titleScale for a title face, textScale for an interface text face;
-- 1 for a face no style names (the game's, Enchanted Land, the numbers' and
-- every other role's). Applied whenever the face is in use, as the kit's 1.5
-- is; the player's size (SCALE_KEY) comes on top, except on text with a size
-- of its own (the Quest Tracker's headers, Combat Text, the chat's borrowed
-- interface face), which takes the face's correction alone.
local FACE_FACTOR = { fontTitle = {}, fontText = {} }
for _, s in ipairs(STYLES) do
	local title, text = FACE_FACTOR.fontTitle, FACE_FACTOR.fontText
	title[FONT_DIR .. s.title] = title[FONT_DIR .. s.title] or s.titleScale
	text[FONT_DIR .. s.text] = text[FONT_DIR .. s.text] or s.textScale
end

-- The correction of a face in a role; a path nil, "" or "Keep the game's":
-- the role's default face (the title's Enchanted Land, the game's
-- elsewhere: both 1). For the installer's samples and MelloUI:MergeSettings
-- too (MelloUI.FontFaceFactor).
-- (2.1.116; the user, 2026-12-06: "scale the font texts everywhere") The correction goes by the face's FAMILY where
-- no style names the file itself: every weight and italic of one face stands at about one x-height (measured from
-- the files: Spectral 0.450 of the em in Regular, 0.456 in Bold, 0.472 in Bold Italic), but only the one cut a
-- style uses had a correction -- a profile on Spectral Bold drew a sixth smaller than the style's Spectral Regular,
-- and its titles in a book face a quarter larger than a style's. By family: the styles' own numbers, and for the
-- faces no style uses in that role, interface text by Noto Sans' x-height over the face's (the styles' own measure,
-- to the nearest 0.05) and titles in the styles' own range (a book face as IM Fell English, capitals as Cinzel).
local FAMILY_FACTOR = {
	fontText = { fredoka = 1, notosans = 1, alegreya = 1.1, alegreyasc = 1.05, sourceserif4 = 1.05, spectral = 1.2,
		crimsonpro = 1.25, ebgaramond = 1.25, imfellenglish = 1.15, cinzel = 0.9, pirataone = 0.95 },
	fontTitle = { fredoka = 0.7, cinzel = 0.7, alegreyasc = 0.75, imfellenglish = 0.8, pirataone = 0.85, spectral = 0.8,
		alegreya = 0.8, ebgaramond = 0.8, crimsonpro = 0.85, sourceserif4 = 0.75, notosans = 0.7, uncialantiqua = 0.65 },
}

-- a face's family: its folder under MelloUI's Fonts ("...\Fonts\Spectral\Spectral-Bold.ttf" -> "spectral"); nil
-- for a file of its own (the game's, a pack's, Enchanted Land)
-- (read once a path: asked on every 'fonts' Fire, and string work makes garbage)
local familyOf = {}
local function FamilyOf(path)
	local family = familyOf[path]
	if family == nil then
		family = path:lower():gsub("/", "\\"):match("\\media\\fonts\\([^\\]+)\\[^\\]+$") or false
		familyOf[path] = family
	end
	return family
end

local function FaceFactor(roleKey, path)
	if type(path) ~= "string" then
		return 1
	end
	local byPath = FACE_FACTOR[roleKey]
	local f = byPath and byPath[path]
	if type(f) ~= "number" then
		local byFamily, family = FAMILY_FACTOR[roleKey], FamilyOf(path)
		f = byFamily and family and byFamily[family]
	end
	return type(f) == "number" and f or 1
end
MelloUI.FontFaceFactor = FaceFactor

-- (one look C11) a size made for the face `from`, for the face `face`: a text
-- that takes its size from its font object (the role face's correction in it,
-- as the Fonts module sets it) in a face of its own (MelloUI:FaceOf) -- that
-- face's own correction in place of the object's face's (role: "fontText")
function MelloUI:FaceSize(size, face, from, role)
	role = role or "fontText"
	local k = FaceFactor(role, face) / FaceFactor(role, from)
	if math.abs(k - 1) < 0.001 then
		return size
	end
	return math.max(6, math.floor(size * k + 0.5))
end

-- What a style sets: { key = value }. The sizes back to 100%: the faces
-- bring their own correction (FaceFactor)
local function StyleSettings(s)
	return {
		fontTitle = FONT_DIR .. s.title, sizeTitle = 1,
		fontText = FONT_DIR .. s.text, sizeText = 1,
		fontChat = FONT_DIR .. NUMBERS, scaleChat = 1,
		fontChatText = FONT_DIR .. s.text,
		fontChatParchment = FONT_DIR .. s.paper,
		fontDamage = s.damage and (FONT_DIR .. s.damage) or nil,
	}
end

-- The styles and what one sets, for the installer: its Fresh start writes a
-- chosen style's faces and sizes with the style itself (here they are filled
-- in only when the style is picked while this module is on)
MelloUI.FontStyles = STYLES
MelloUI.FontStyleSettings = function(value)
	local s = STYLE[value]
	return s and StyleSettings(s) or nil
end

local defaults = { outline = "OUTLINE", style = "custom" }
local styleDesc = { "A preset that sets every font and text size at once. Change any font afterwards and the style shows Custom." }
for _, s in ipairs(STYLES) do
	styleDesc[#styleDesc + 1] = s.label .. ": " .. s.desc
end
local options = {
	{ type = "header", name = "Fonts" },
	-- the row says it is a preset (user, 2026-09-24: "needs a comment to let
	-- the user know that this is a Font Style Preset and changes everything
	-- at once"): the grey hint beside its name, the tooltip in full
	{ type = "dropdown", key = "style", name = "Font Style", hint = "preset: changes every font at once", values = styleValues, desc = table.concat(styleDesc, "\n") },
}
for _, role in ipairs(ROLES) do
	IS_ROLE[role.key] = true
	defaults[role.key] = role.key == "fontTitle" and TITLE_DEFAULT or KEEP
	if SCALE_KEY[role.key] then
		defaults[SCALE_KEY[role.key]] = 1
	end
	options[#options + 1] = { type = "dropdown", key = role.key, name = role.name, values = BuildRoleList(), desc = role.desc }
end
-- Chat text (user, 2026-09-23: the Font Decisions should take over the chat's
-- messages and its input box): the chat windows, the chat's font objects
-- (the input box) and the whisper windows (they copy the chat) in a face of
-- their own. By default the interface text's face (user, 2026-09-24: the
-- chat stayed in the numbers' narrow face under a Custom style, /chatink),
-- else the chat & numbers one. A Font Style sets it to its reading face.
defaults.fontChatText = KEEP
do
	local values = BuildRoleList()
	values[1] = { value = KEEP, label = "Same as Interface text" }
	options[#options + 1] = { type = "dropdown", key = "fontChatText", name = "Chat text", values = values,
		desc = "The font of chat messages, the chat's input line and whisper windows." }
end
-- Chat on parchment (user, 2026-09-24: the chat's font did not fit the
-- parchment): the chat windows and the whisper windows lying on their
-- parchment sheet take a face of their own, a semibold serif by default --
-- dark ink on the paper's grain reads best with some weight -- and a size
-- of their own; back to the chat's the moment the sheet goes.
-- (user, 2026-09-24: "make sure that the chat also respects the Font
-- Changes and should be included into Font Style"): the same as Chat text
-- until chosen; each Font Style sets its reading face's semibold cut
defaults.fontChatParchment = KEEP
defaults.scaleChatParchment = 1
do
	local values = BuildRoleList()
	values[1] = { value = KEEP, label = "Chat text, semibold" }
	options[#options + 1] = { type = "dropdown", key = "fontChatParchment", name = "Chat on parchment", values = values,
		desc = "The font of chat and whispers on parchment. A heavier cut reads better on paper." }
end
-- (2026-10-20) the Fredoka style is what a player who never chose gets: its faces and sizes are the defaults (a
-- player's own choice, saved, stays theirs)
do
	defaults.style = "fredoka"
	for key, value in pairs(StyleSettings(STYLE.fredoka)) do
		defaults[key] = value
	end
end
options[#options + 1] = { type = "subheader", name = "Size and outline" }
options[#options + 1] = { type = "slider", key = "sizeText", name = "Interface text size", min = 0.7, max = 1.5, step = 0.05, percent = true,
	desc = "The size of the interface text. Text with its own size (Quest Tracker, Combat Text, chat, timers) keeps it." }
options[#options + 1] = { type = "slider", key = "scaleChat", name = "Chat & numbers size", min = 0.7, max = 1.5, step = 0.05, percent = true,
	desc = "The size of the chat text and of numbers." }
options[#options + 1] = { type = "slider", key = "sizeTitle", name = "Titles & headers size", min = 0.7, max = 1.5, step = 0.05, percent = true,
	desc = "The size of titles and headers. The Quest Tracker and Combat Text keep their own sizes." }
options[#options + 1] = { type = "slider", key = "scaleChatParchment", name = "Chat on parchment size", min = 0.7, max = 1.5, step = 0.05, percent = true,
	desc = "The size of chat and whisper text on parchment, relative to the chat's size." }
options[#options + 1] = { type = "dropdown", key = "outline", name = "Outline", values = {
		{ value = "NONE", label = "Keep original" },
		{ value = "OUTLINE", label = "Thin outline" },
		{ value = "THICKOUTLINE", label = "Thick outline" },
	},
	desc = "An outline on light text. Dark text on parchment keeps its look." }

local M = MelloUI:RegisterModule("Fonts", {
	title = "Fonts",
	desc = "One font per role: interface text, chat and numbers, titles, damage numbers; plus size and outline.",
	icon = "Interface\\Icons\\INV_Scroll_03",
	flavour = "One font for all of Azeroth. Pick it, scale it, outline it.",
	group = "The look", navOrder = 3,
	tweak = { label = "Custom Fonts", desc = "MelloUI's fonts and text sizes for the whole interface. Off: the game's own fonts.", order = 11 },
	enabledByDefault = true,   -- every role "default" changes nothing; UI Modifications drives the switch
	keep = { "paperFollows" },   -- a one-time step that was done: never in a profile
	defaults = defaults,
	options = options,
})

-- The face chosen for a role, or nil to keep the game's.
-- (1.2.4, the Default skin -- MelloUI.Skin, docs/plans/default-skin.md: Fredoka is Modern's face; under the Default
-- skin a role in one of Fredoka's cuts shows the game's own face -- any other face of the player's choosing stays
-- theirs)
local function ChosenFont(roleKey, db)
	db = db or M.db
	local value = db and db[roleKey]
	local Skin = rawget(MelloUI, "Skin")
	if type(value) == "string" and value:find("\\Fredoka\\", 1, true) and Skin and Skin.IsDefault() then
		return nil
	end
	if type(value) == "string" and value ~= "" and value ~= KEEP then
		return value
	end
	return nil
end

-- The correction of the face a role draws in now (FaceFactor): all a text
-- with a size of its own takes from this module
local function FaceScale(roleKey)
	return FaceFactor(roleKey, ChosenFont(roleKey))
end

-- The chat text's face, nil to keep the game's, and the size factor that
-- face needs: its own choice; else the interface text's face with that
-- face's correction (a Font Style sizes its reading face to the game's
-- x-height with it; the chat's size stays its own, never Interface text
-- size's: 0.19.4); else the chat & numbers face
-- (2.1.117, the Design Standard -- docs/DESIGN-STANDARD.md: Noto Sans is what is read at a glance, the chat with it,
-- and "Fredoka leaves the Oldschool look's default"; the user, 2026-12-08, of the chat in the Book's frame still in
-- Fredoka: "didnt chatGPT already decide on which font you are going to use on the chat") a look's own chat face
-- (M:SetChatStandard, Oldschool's painted chat) stands in for the default: a chat face nobody chose -- none, or one
-- of Fredoka's cuts, the default style's -- is the look's; any other face is the player's own pick and stays. The
-- third value: the look's face is the one in force.
local function ChatTextFont()
	local face, factor
	local own = ChosenFont("fontChatText")
	if own then
		face, factor = own, 1
	else
		local text = ChosenFont("fontText")
		if text then
			face, factor = text, FaceScale("fontText")
		else
			face, factor = ChosenFont("fontChat"), 1
		end
	end
	local standard = M.chatStandard
	if standard and (face == nil or face:find("\\Fredoka\\", 1, true)) then
		return standard, 1, true
	end
	return face, factor
end

-- A face's semibold cut, when the font list has one ("...-Regular.ttf" ->
-- "...-SemiBold.ttf"): the chat's face on the parchment by default
local function Semibold(path)
	if type(path) ~= "string" then
		return nil
	end
	local semi = path:gsub("%-Regular%.ttf$", "-SemiBold.ttf")
	if semi == path then
		return nil
	end
	if not knownFonts then
		knownFonts = {}
		for _, entry in ipairs(BuildFontList()) do
			knownFonts[entry.value] = true
		end
	end
	return knownFonts[semi] and semi or nil
end

-- (2.1.116; the user, 2026-12-06: "use Italic where it makes sense") A face's italic cut of the same weight, when
-- the font list has one ("Spectral-Bold.ttf" -> "Spectral-BoldItalic.ttf", "...-Regular.ttf" -> "...-Italic.ttf");
-- nil for a face with none (Fredoka, Cinzel, the game's own) or one that is italic already. MelloUI's hints -- the
-- muted lines that say what to do or that a list is empty (the widgets' own muted fonts, Core/Widgets.lua) -- wear it
local italicOf = {}   -- [path] = its italic cut or false (read once a path; dropped with knownFonts)
local function Italic(path)
	if type(path) ~= "string" then
		return nil
	end
	if not knownFonts then
		knownFonts = {}
		for _, entry in ipairs(BuildFontList()) do
			knownFonts[entry.value] = true
		end
		wipe(italicOf)
	end
	local italic = italicOf[path]
	if italic == nil then
		italic = false
		if not path:find("Italic%.ttf$") then
			local cut = path:gsub("%-Regular%.ttf$", "-Italic.ttf")
			if cut == path then
				cut = path:gsub("%.ttf$", "Italic.ttf")
			end
			italic = cut ~= path and knownFonts[cut] and cut or false
		end
		italicOf[path] = italic
	end
	return italic or nil
end
MelloUI.FontItalic = Italic

-- (2.1.117) a text on the italic cut of the face it wears now, at its size (MelloUI:SetFace: its other alphabets from
-- `object`, nil: its own font object's) -> true; false where its face has none or reads secret (left upright).
-- MelloUI's tooltip hints (Core/Widgets.lua, W.TipHint) lean so
function MelloUI.LeanFace(fs, object)
	local ok, path, size, flags = pcall(fs.GetFont, fs)
	path, size = ok and SafeText(path), ok and SafeNumber(size)
	local italic = path and size and size > 0 and Italic(path)
	if not italic then
		return false
	end
	return MelloUI:SetFace(fs, italic, size, ok and SafeText(flags) or "", object) and true or false
end

--------------------------------------------------------------------------------
-- Font object discovery
--------------------------------------------------------------------------------

-- [fontObject] = { path, size, flags } captured before the first change.
local originals = setmetatable({}, { __mode = "k" })
local fontObjects = nil  -- list of { object = Font, name = string }
local chatObjects = setmetatable({}, { __mode = "k" })   -- the chat's own font objects (ChatFontNormal, ...): Chat text

local function IsFontObject(value)
	if type(value) ~= "table" or type(value.GetObjectType) ~= "function" or type(value.SetFont) ~= "function" then
		return false
	end
	local ok, objectType = pcall(value.GetObjectType, value)
	return ok and objectType == "Font"
end

local Remember   -- (below)

local function DiscoverFontObjects()
	if fontObjects then
		return fontObjects
	end
	fontObjects = {}
	for name, value in pairs(_G) do
		-- MelloUI's own font objects are left as they are made: the voice-over
		-- window's are dark ink on parchment, coloured per line, and the font
		-- object itself is white -- so the outline was forced onto them and
		-- the letters came out as smudges (player report, 2026-09-23: "the
		-- font shadow default on the overlay for voiceover looks absolutely
		-- wretched")
		if type(name) == "string" and not name:find("^MelloUI") and IsFontObject(value) then
			fontObjects[#fontObjects + 1] = { object = value, name = name }
			if name:find("^ChatFont") then
				chatObjects[value] = true
			end
		end
	end
	-- every one read before any is changed (the first ApplyAll / RestoreAll
	-- asks): a family's members as the game made them, and which members two
	-- objects share (Font families, below). The light fonts first, then the
	-- dark ink ones, the chat's last: a member they share is a light font's
	-- (the outline and the face most of its sharers want)
	local function Pass(object)
		if chatObjects[object] then
			return 3
		end
		local ok, r, g, b = pcall(object.GetTextColor, object)
		r, g, b = ok and SafeNumber(r), ok and SafeNumber(g), ok and SafeNumber(b)
		return (r and g and b and 0.299 * r + 0.587 * g + 0.114 * b < 0.5) and 2 or 1
	end
	for pass = 1, 3 do
		for _, entry in ipairs(fontObjects) do
			if Pass(entry.object) == pass then
				Remember(entry.object)
			end
		end
	end
	return fontObjects
end

--------------------------------------------------------------------------------
-- Font families (users' report, 2026-10-02: Chinese in the chat drawn as
-- boxes with this module on)
--
-- The game's fonts are font FAMILIES: a face per alphabet (Latin, Korean,
-- Simplified and Traditional Chinese, Cyrillic), and the client draws each
-- letter in its alphabet's member -- a Chinese name in an English client in
-- the Chinese face. SetFont with one file, the game's own included, makes a
-- font that one face, and the letters it lacks are boxes (the test card in
-- game: a family made with CreateFontFamily, or a family with only its Latin
-- member changed, keeps them). So:
--   a game font object  its Latin member takes the face, and its Cyrillic one
--                       when the face has Cyrillic letters (the game's own
--                       Cyrillic member draws them spaced out); every member
--                       the size and the outline; nothing else is touched.
--                       Many game fonts SHARE their members (one inherits
--                       another's): such a font follows the one it shares
--                       with, and takes a family of its own only when it
--                       wants another face, size or outline (the chat's font
--                       beside the numbers' one, a dark ink font), with its
--                       own alignment, indent, spacing, colour and shadow put
--                       back (the first cut gave every sharing font one with
--                       the chat's left alignment: the Game Menu's buttons
--                       and the cast bar's text went left -- user, 2026-10-02)
--   a frame of the chat a family of our own (a chat window, a whisper window
--                       and its answer box): the face for Latin (and
--                       Cyrillic), the chat font's own faces for the other
--                       alphabets, each member's shadow and colour as the
--                       chat font's; made once per face, size, flags and
--                       shadow (FitLineFonts asks after every redraw: a
--                       lookup, nothing made)
-- A client without families (no GetFontObjectForAlphabet / CreateFontFamily)
-- keeps SetFont. (Korean letters are boxes in this client with or without
-- MelloUI: it has no Korean face.)
--------------------------------------------------------------------------------

local Family = {
	ALPHABETS = { "roman", "korean", "simplifiedchinese", "traditionalchinese", "russian" },
	-- faces with Cyrillic letters: the fonts MelloUI ships (read from their
	-- files, 2026-10-02) and the game's Arial Narrow (its own Cyrillic member)
	CYRILLIC = { "notosans", "alegreya", "ebgaramond", "sourceserif4", "spectral", "prototype", "arialn" },
	made = setmetatable({}, { __mode = "k" }),      -- [base members][face][size][flags][1 shadow / 2 none] = family
	owner = setmetatable({}, { __mode = "k" }),     -- [member] = the game font object it was first read from
	count = 0,
}

function Family.Cyrillic(path)
	local lower = type(path) == "string" and path:lower() or ""
	for _, name in ipairs(Family.CYRILLIC) do
		if lower:find(name, 1, true) then
			return true
		end
	end
	return false
end

-- a font's members as they are now, by alphabet: { member, path, size,
-- flags }; nil for a font of one face (a member the font hands out for every
-- alphabet is that one face: kept once, as Latin), or a client without
-- families
-- (2.1.70; 轻风细雨 on Discord, a Simplified Chinese client: titles too large, Chinese letters in boxes) an alphabet
-- whose member is another's (a client whose Latin member is its Chinese face: one member for both) is kept, marked
-- `shared`: it was dropped, so a family made here had no Chinese member and drew the Chinese in the Latin face, as
-- boxes. One member for every alphabet is still a font of one face
function Family.Read(object)
	if type(object) ~= "table" or type(object.GetFontObjectForAlphabet) ~= "function" then
		return nil
	end
	local list, count, distinct = nil, {}, 0
	for _, alphabet in ipairs(Family.ALPHABETS) do
		local ok, member = pcall(object.GetFontObjectForAlphabet, object, alphabet)
		if ok and type(member) == "table" and member ~= object and type(member.GetFont) == "function" then
			local okF, path, size, flags = pcall(member.GetFont, member)
			path = okF and SafeText(path) or nil
			size = okF and SafeNumber(size) or nil
			if path and size then
				list = list or {}
				if not count[member] then
					distinct = distinct + 1
				end
				count[member] = (count[member] or 0) + 1
				list[alphabet] = { member = member, path = path, size = size, flags = okF and SafeText(flags) or "" }
			end
		end
	end
	-- (one member only: a font of one face)
	if not (list and list.roman) or distinct < 2
		or not (list.korean or list.simplifiedchinese or list.traditionalchinese or list.russian) then
		return nil
	end
	for _, m in pairs(list) do
		m.shared = count[m.member] > 1 or nil
	end
	return list
end

-- each member's shadow and colour, read when a family is made from them
-- (only then: most fonts never need them)
function Family.Looks(members)
	for _, m in pairs(members) do
		if not m.shadow then
			local member = m.member
			local okO, x, y = pcall(member.GetShadowOffset, member)
			local okS, sr, sg, sb, sa = pcall(member.GetShadowColor, member)
			local okC, r, g, b, a = pcall(member.GetTextColor, member)
			m.shadow = { okO and SafeNumber(x) or 0, okO and SafeNumber(y) or 0, okS and SafeNumber(sr) or 0,
				okS and SafeNumber(sg) or 0, okS and SafeNumber(sb) or 0, okS and SafeNumber(sa) or 0 }
			m.colour = { okC and SafeNumber(r) or 1, okC and SafeNumber(g) or 1, okC and SafeNumber(b) or 1,
				okC and SafeNumber(a) or 1 }
		end
	end
end

-- the file a member takes: the face for Latin, and for Cyrillic when the face
-- (not the game's own Latin face) has those letters; else its own.
-- (2.1.117; measured in the test client, 2026-12-07) Another face of ours as
-- the Cyrillic member of a face without those letters does not work: the
-- client draws such a text with the Latin member then, its Cyrillic as boxes
-- (Cinzel with Alegreya or Noto Sans for Cyrillic); only the game's own
-- Cyrillic file is drawn as a member. A text that must change its face for
-- Cyrillic is given the other face by its owner (MelloUI.Design, by the text)
function Family.FileFor(alphabet, own, face, roman)
	if alphabet == "roman" then
		return face
	end
	if alphabet == "russian" and face ~= roman and Family.Cyrillic(face) then
		return face
	end
	return own
end

-- a game font object's members: the face, the size share and the flags. (2.1.70) A member shared by Latin and another
-- alphabet keeps its own file: the face on it would draw the other alphabet's letters as boxes
function Family.Set(members, face, scale, FlagsOf)
	local roman = members.roman.path
	for alphabet, m in pairs(members) do
		pcall(m.member.SetFont, m.member, m.shared and m.path or Family.FileFor(alphabet, m.path, face, roman),
			math.max(6, math.floor(m.size * scale + 0.5)), FlagsOf(m.flags))
	end
end

function Family.Restore(members)
	for _, m in pairs(members) do
		pcall(m.member.SetFont, m.member, m.path, m.size, m.flags)
	end
end

-- (2.1.116; proven in the client 2026-12-06 on families made for it) A family draws its Latin in its Latin member's
-- face and height only until the family ITSELF is sized or faced: after SetFontHeight it keeps the face it had,
-- whatever its members are given later, and SetFontObject does not move it either. The game sizes its own
-- UserScaledFont families so at login (TextSizeManager, its text size setting), so the game's popups, the Social
-- window, Add Friend and the chat's settings stayed in the game's face under any chosen one. Such a font is told by
-- its own face or height not being its Latin member's after the members were set (nor, on a client that writes in
-- another alphabet, that alphabet's member's). What moves it: a family copied ONTO it (CopyFontObject): it takes
-- that family's Latin and follows it, and keeps its own members for the other alphabets (a single face copied or set
-- on it would leave it that one face, its other alphabets boxes) -- Family.Own with `copy`.
-- Most of them SHARE their members with another font (UserScaledFontGameNormal with GameFontNormal), and whether
-- one is held shows only once those members were set: so every font is applied first, then each is asked
-- (Family.Stuck, ApplyAll), and a held one stays marked (original.held) for every later apply.
Family.HOME = ({ koKR = "korean", zhCN = "simplifiedchinese", zhTW = "traditionalchinese", ruRU = "russian" })[
	type(GetLocale) == "function" and GetLocale() or ""] or "roman"

function Family.Held(object, members)
	local ok, path, size = pcall(object.GetFont, object)
	path, size = ok and SafeText(path) or nil, ok and SafeNumber(size) or nil
	if not (path and size) then
		return false
	end
	path = path:lower()
	for i = 1, 2 do
		local m = members[i == 1 and "roman" or Family.HOME]
		if m then
			local okM, own, height = pcall(m.member.GetFont, m.member)
			own, height = okM and SafeText(own) or nil, okM and SafeNumber(height) or nil
			-- (a face that cannot be read is not proof of anything: left as it is)
			if not (own and height) or (own:lower() == path and math.abs(height - size) <= 0.05) then
				return false
			end
		end
	end
	return true
end

-- a font that does not draw in what it was given, every font applied: one that took a family of its own
-- (SetFontObject) and does not draw in it, or one that follows its members and does not draw in them
function Family.Stuck(object, original)
	local fam = original.own and original.family
	if not fam then
		return Family.Held(object, original.members)
	end
	local ok, path, size = pcall(object.GetFont, object)
	local okF, want, height = pcall(fam.GetFont, fam)
	path, size = ok and SafeText(path) or nil, ok and SafeNumber(size) or nil
	want, height = okF and SafeText(want) or nil, okF and SafeNumber(height) or nil
	if not (path and size and want and height) then
		return false
	end
	return path:lower() ~= want:lower() or math.abs(height - size) > 0.05
end

local function Slot(t, k)
	local v = t[k]
	if not v then
		v = {}
		t[k] = v
	end
	return v
end

-- a family of our own from a base's members: the face on Latin (and
-- Cyrillic), `size` for Latin and each other member at its own share of it,
-- the flags on all, each member's shadow and colour as the base's (noShadow:
-- none), and the region's own alignment, wrapped-line indent and line
-- spacing (the chat window keeps them on its font object: a font object's
-- own is centred -- the chat's lines came out centred, user 2026-10-02).
-- nil without families. (2.1.70) `even`: every member at `size` (MelloUI's
-- own texts, Glyph.Set) -- not at the base's share: GameFontNormal's, the
-- usual base, is 15 Chinese to 12 Latin, so a Chinese title came out at 1.25
-- times its size, and lines measured by the Latin size overlapped (the
-- game's own families keep about 1.0 from 15 up)
function Family.Make(base, face, size, flags, noShadow, justifyH, justifyV, indent, spacing, even)
	if type(CreateFontFamily) ~= "function" or not (base and base.roman) or type(face) ~= "string" then
		return nil
	end
	size = math.max(6, math.floor((tonumber(size) or base.roman.size) + 0.5))
	flags = flags or ""
	-- (false: left unset -- the font's default, which a region using it does
	-- not take over its own: Family.Own)
	if justifyH ~= false then
		justifyH = type(justifyH) == "string" and justifyH or "LEFT"
	end
	if justifyV ~= false then
		justifyV = type(justifyV) == "string" and justifyV or "MIDDLE"
	end
	indent = indent and true or false
	spacing = type(spacing) == "number" and spacing or 0
	local slot = Slot(Slot(Slot(Family.made, base), face), size)
	slot = Slot(Slot(Slot(Slot(Slot(Slot(slot, flags), justifyH), justifyV), indent), spacing), even and true or false)
	local kind = noShadow and 2 or 1
	if slot[kind] then
		return slot[kind]
	end
	Family.Looks(base)
	local list = {}
	for _, alphabet in ipairs(Family.ALPHABETS) do
		local m = base[alphabet]
		if m then
			list[#list + 1] = { alphabet = alphabet, file = Family.FileFor(alphabet, m.path, face, base.roman.path),
				height = even and size or math.max(6, math.floor(size * m.size / base.roman.size + 0.5)), flags = flags }
		end
	end
	Family.count = Family.count + 1
	local ok, fam = pcall(CreateFontFamily, "MelloUIFontFamily" .. Family.count, list)
	if not (ok and type(fam) == "table") then
		return nil
	end
	if justifyH then
		pcall(fam.SetJustifyH, fam, justifyH)
	end
	if justifyV then
		pcall(fam.SetJustifyV, fam, justifyV)
	end
	pcall(fam.SetIndentedWordWrap, fam, indent)
	pcall(fam.SetSpacing, fam, spacing)
	for _, alphabet in ipairs(Family.ALPHABETS) do
		local m = base[alphabet]
		local okM, member = pcall(fam.GetFontObjectForAlphabet, fam, alphabet)
		if m and okM and type(member) == "table" then
			local sh, c = m.shadow, m.colour
			pcall(member.SetShadowOffset, member, sh[1], sh[2])
			pcall(member.SetShadowColor, member, sh[3], sh[4], sh[5], noShadow and 0 or sh[6])
			pcall(member.SetTextColor, member, c[1], c[2], c[3], c[4])
			if justifyH then
				pcall(member.SetJustifyH, member, justifyH)
			end
			if justifyV then
				pcall(member.SetJustifyV, member, justifyV)
			end
			pcall(member.SetIndentedWordWrap, member, indent)
			pcall(member.SetSpacing, member, spacing)
		end
	end
	slot[kind] = fam
	return fam
end

Remember = function(object)
	if originals[object] then
		return originals[object]
	end
	local ok, path, size, flags = pcall(object.GetFont, object)
	if not ok or not path then
		return nil
	end
	local members = Family.Read(object)
	local shared = false
	if members then
		-- (its Latin member another font's already: it follows that one)
		local first = Family.owner[members.roman.member]
		shared = first ~= nil and first ~= object
		for _, m in pairs(members) do
			if not Family.owner[m.member] then
				Family.owner[m.member] = object
			end
		end
	end
	originals[object] = { path = path, size = size or 12, flags = flags or "", members = members, shared = shared,
		owner = shared and Family.owner[members.roman.member] or nil }
	return originals[object]
end

-- the chat font's members as the game made them: the base of the chat's own
-- families
function Family.ChatBase()
	local chat = _G.ChatFontNormal
	local original = chat and Remember(chat)
	return original and original.members
end

-- a font object's own look, as the game made it: what a family put on it
-- would replace (read once, the first time it needs a family)
function Family.Look(object)
	local okC, r, g, b, a = pcall(object.GetTextColor, object)
	local okO, x, y = pcall(object.GetShadowOffset, object)
	local okS, sr, sg, sb, sa = pcall(object.GetShadowColor, object)
	local okH, jh = pcall(object.GetJustifyH, object)
	local okV, jv = pcall(object.GetJustifyV, object)
	local okI, indent = pcall(object.GetIndentedWordWrap, object)
	local okP, spacing = pcall(object.GetSpacing, object)
	return { colour = okC and SafeNumber(r) and { r, g, b, SafeNumber(a) or 1 } or nil,
		offset = okO and SafeNumber(x) and SafeNumber(y) and { x, y } or nil,
		shadow = okS and SafeNumber(sr) and { sr, sg, sb, SafeNumber(sa) or 1 } or nil,
		justifyH = okH and SafeText(jh) or nil, justifyV = okV and SafeText(jv) or nil,
		indent = okI and indent == true, spacing = okP and SafeNumber(spacing) or nil }
end

-- a font object that shares its members and wants another face, size or
-- outline than the one it shares with: a family of its own, made with its
-- own alignment, indent and spacing, and its colour and shadow put back after
-- (2.1.116) `copy`: the family copied onto the font (a family the game sized itself: Family.Held)
function Family.Own(object, original, face, size, flags, copy)
	if type(object[copy and "CopyFontObject" or "SetFontObject"]) ~= "function" then
		return false
	end
	original.look = original.look or Family.Look(object)
	local l = original.look
	-- its alignment as read, but a default one (CENTER, MIDDLE: what a font
	-- object reads with none set) left unset: set, it is handed to every
	-- region using the font that has none of its own -- the chat's edit box
	-- began its text mid-line (2026-10-03, ChatFontNormal)
	local jh = (l.justifyH and l.justifyH ~= "CENTER") and l.justifyH or false
	local jv = (l.justifyV and l.justifyV ~= "MIDDLE") and l.justifyV or false
	local fam = Family.Make(original.members, face, size, flags, false, jh, jv, l.indent, l.spacing)
	if not fam then
		return false
	end
	if copy then
		pcall(object.CopyFontObject, object, fam)
	else
		pcall(object.SetFontObject, object, fam)
	end
	original.family = fam   -- (Family.Stuck: what it should draw in now)
	if l.colour then
		pcall(object.SetTextColor, object, l.colour[1], l.colour[2], l.colour[3], l.colour[4])
	end
	if l.offset then
		pcall(object.SetShadowOffset, object, l.offset[1], l.offset[2])
	end
	if l.shadow then
		pcall(object.SetShadowColor, object, l.shadow[1], l.shadow[2], l.shadow[3], l.shadow[4])
	end
	if jh then
		pcall(object.SetJustifyH, object, jh)
	end
	if jv then
		pcall(object.SetJustifyV, object, jv)
	end
	if l.spacing then
		pcall(object.SetSpacing, object, l.spacing)
	end
	pcall(object.SetIndentedWordWrap, object, l.indent and true or false)
	return true
end

-- A text's face, the family side of Core.lua's MelloUI:SetFace (2.1.1; a player on a Russian client, 2026-11-05:
-- "Combat text, enter to the zone, and other titels are looks like Squares"). SetFont with one file makes a text that
-- one face, and the letters it lacks draw as boxes: MelloUI's own faces have no Korean or Chinese and most no
-- Cyrillic, nor has the game's own Latin file (the game's other alphabets live in its font objects' other members).
-- A family of the face (Family.Make, once per face, size and flags) on that object's members: the face for Latin
-- (and Cyrillic where it has those letters), the game's own faces for the other alphabets. Put on by SetFontObject,
-- which brings the family's colour, shadow, alignment and alpha, so the text's own are read first and put back (a
-- name hidden by its alpha stays hidden). The face is tried first on one unseen string of ours (SetFont answers false
-- while the file is not read yet), never on the text: a face SetFont put on a text stays over any font object. A
-- text whose look reads secret, or a client without families: SetFont, as before.
local Glyph = {
	bases = setmetatable({}, { __mode = "k" }),    -- [font object] = its members (or false)
	baseOf = setmetatable({}, { __mode = "k" }),   -- [a family made here] = the members it was made on
}

-- the members a text's family takes its other alphabets from: a family of ours, the ones it was made on (never a
-- family of a family: one more each time a text is styled again); a game object's own as first remembered
-- (StyleFont's strings), else as they read now; GameFontNormal's for none (read once: never remembered from here,
-- which would change whose members a sharing font follows)
-- (2.1.70; 轻风细雨, a Simplified Chinese client: some titles in boxes) a font of one face (a font object of one file,
-- MelloUI's or the client's) has no other alphabets to give: GameFontNormal's members then, else the client's own
-- standard font for them (Glyph.Standard) -- before, such a text took SetFont with the face alone, its Chinese boxes
function Glyph.Base(object)
	local normal = _G.GameFontNormal
	object = type(object) == "table" and object or normal
	if type(object) ~= "table" then
		return nil
	end
	if Glyph.baseOf[object] then
		return Glyph.baseOf[object]
	end
	local original = originals[object]
	local members = original and original.members
	if not members then
		members = Glyph.bases[object]
		if members == nil then
			members = Family.Read(object) or false
			Glyph.bases[object] = members
		end
	end
	if members then
		return members
	end
	if object ~= normal and type(normal) == "table" then
		local m = Glyph.Base(normal)
		if m then
			return m
		end
	end
	return Glyph.Standard()
end

-- the client's standard font (STANDARD_TEXT_FONT: a Chinese client's own Chinese face) for every alphabet but Latin,
-- read once; nil without one or without GameFontNormal (whose shadow and colour the family takes)
function Glyph.Standard()
	if Glyph.standard ~= nil then
		return Glyph.standard or nil
	end
	local path = SafeText(rawget(_G, "STANDARD_TEXT_FONT"))
	local normal = _G.GameFontNormal
	if not (path and type(normal) == "table") then
		Glyph.standard = false
		return nil
	end
	local list = {}
	for _, alphabet in ipairs(Family.ALPHABETS) do
		list[alphabet] = { member = normal, path = path, size = 12, flags = "" }
	end
	Glyph.standard = list
	return list
end

-- a text's own look (nil when any of it reads secret: it keeps SetFont)
function Glyph.Look(fs)
	local Secret = MelloUI.Safe.IsSecret
	local look = {}
	local okC, r, g, b, a = pcall(fs.GetTextColor, fs)
	local okO, x, y = pcall(fs.GetShadowOffset, fs)
	local okS, sr, sg, sb, sa = pcall(fs.GetShadowColor, fs)
	local okH, jh = pcall(fs.GetJustifyH, fs)
	local okV, jv = pcall(fs.GetJustifyV, fs)
	local okP, spacing = pcall(fs.GetSpacing, fs)
	local okI, indent = pcall(fs.GetIndentedWordWrap, fs)
	local okA, alpha = pcall(fs.GetAlpha, fs)
	for _, v in ipairs({ r, g, b, a, x, y, sr, sg, sb, sa, jh, jv, spacing, indent, alpha }) do
		if Secret(v) then
			return nil
		end
	end
	look.alpha = okA and type(alpha) == "number" and alpha or nil
	if okC and type(r) == "number" then
		look.colour = { r, g, b, type(a) == "number" and a or 1 }
	end
	if okO and type(x) == "number" and type(y) == "number" then
		look.offset = { x, y }
	end
	if okS and type(sr) == "number" then
		look.shadow = { sr, sg, sb, type(sa) == "number" and sa or 1 }
	end
	look.justifyH = okH and type(jh) == "string" and jh or nil
	look.justifyV = okV and type(jv) == "string" and jv or nil
	look.spacing = okP and type(spacing) == "number" and spacing or nil
	look.indent = okI and type(indent) == "boolean" and indent or nil
	return look
end

function Glyph.Back(fs, look)
	local c, o, s = look.colour, look.offset, look.shadow
	if c then
		pcall(fs.SetTextColor, fs, c[1], c[2], c[3], c[4])
	end
	if o then
		pcall(fs.SetShadowOffset, fs, o[1], o[2])
	end
	if s then
		pcall(fs.SetShadowColor, fs, s[1], s[2], s[3], s[4])
	end
	if look.justifyH then
		pcall(fs.SetJustifyH, fs, look.justifyH)
	end
	if look.justifyV then
		pcall(fs.SetJustifyV, fs, look.justifyV)
	end
	if look.spacing then
		pcall(fs.SetSpacing, fs, look.spacing)
	end
	if look.indent ~= nil then
		pcall(fs.SetIndentedWordWrap, fs, look.indent)
	end
	if look.alpha then
		pcall(fs.SetAlpha, fs, look.alpha)
	end
end

-- (2.1.117; measured in the game, 2026-12-07) Can the client read the face's file? A FONT OBJECT's SetFont tells: it
-- faults on a file the client cannot read ("Invalid font asset") and takes every file it can. A text's own SetFont
-- does not tell: it answers false for every file no text has worn yet, a good one too, and goes on answering false
-- until some text wears a font object of that file -- then every text takes the file at once. Until 2.1.117 the
-- question was put to a text of our own, so each face of MelloUI's that the player's font pick had not brought in
-- was refused for good: the Talk Scroll's and the tooltip's faces, the Book's italic (20 asks over two seconds all
-- false, the same file on a font object drawn at once).
--   Glyph.Readable(face, size, flags) -> ok   the probe (a font object of our own) holds the face after it
--   Glyph.Wear()   our own unseen text wears the probe: the file it holds is one a text's own SetFont takes now
function Glyph.Readable(face, size, flags)
	if type(face) ~= "string" or type(CreateFont) ~= "function" then
		return false
	end
	local probe = Glyph.probe
	if not probe then
		probe = CreateFont("MelloUIFaceProbe")
		Glyph.probe = probe
	end
	local ok, set = pcall(probe.SetFont, probe, face, math.max(6, math.floor((tonumber(size) or 12) + 0.5)),
		type(flags) == "string" and flags or "")
	return ok and set ~= false
end

function Glyph.Wear()
	local worn = Glyph.worn
	if not worn then
		worn = UIParent:CreateFontString(nil, "BACKGROUND")
		worn:Hide()
		Glyph.worn = worn
	end
	pcall(worn.SetFontObject, worn, Glyph.probe)
end

-- (`object` nil: the text's own font object -- a game string's own other alphabets)
function Glyph.Set(fs, face, size, flags, object)
	if object == nil then
		local okO, own = pcall(fs.GetFontObject, fs)
		object = okO and not MelloUI.Safe.IsSecret(own) and type(own) == "table" and own or nil
	end
	local readable = Glyph.Readable(face, size, flags)
	local base = readable and type(fs.SetFontObject) == "function" and Glyph.Base(object)
	local fam, look
	if base then
		-- (2.1.70: every alphabet at the text's own size -- Family.Make's `even`)
		fam = Family.Make(base, face, size, flags, false, false, false, false, 0, true)
		if fam then
			Glyph.baseOf[fam] = base
		end
		look = fam and Glyph.Look(fs)
	end
	if not look then
		-- (no family, or the text's look unreadable: the text's own SetFont, which takes the file once worn)
		if not readable then
			return false
		end
		Glyph.Wear()
		local ok, set = pcall(fs.SetFont, fs, face, size, flags)
		return ok and set ~= false
	end
	pcall(fs.SetFontObject, fs, fam)
	Glyph.Back(fs, look)
	return true
end
MelloUI.FaceGlyphs = Glyph.Set

-- (2.1.116; the user, 2026-12-06: "so that it actually changes the font setting where you want them to appear") a
-- text given a face here stands on a family of that one face and size: no font, size or Outline setting reaches it
-- again until its owner gives it a face anew. For the owner that only took the text's outline off (the ink on
-- parchment, QuestInk.lua) and wants the text's own font object back:
--   MelloUI.IsFaceFamily(object) -> true for a family made here: never a font object for a text to go back to
--   MelloUI.FaceObject(fs, object) -> ok   the text on `object` again, following it from now on, its own colour,
--       shadow, alignment and alpha kept as Glyph.Set keeps them; false where its look reads secret (nothing done)
function Glyph.Mine(object)
	return Glyph.baseOf[object] ~= nil
end

function Glyph.Object(fs, object)
	if type(object) ~= "table" or type(fs.SetFontObject) ~= "function" then
		return false
	end
	local look = Glyph.Look(fs)
	if not look then
		return false
	end
	pcall(fs.SetFontObject, fs, object)
	Glyph.Back(fs, look)
	return true
end
MelloUI.IsFaceFamily = Glyph.Mine
MelloUI.FaceObject = Glyph.Object
M.Glyph = Glyph   -- (the tests)

-- The face for a font object: its role's choice, else its own.
local function FontFor(object)
	local original = Remember(object)
	if not original then
		return nil
	end
	if chatObjects[object] then
		return ChatTextFont() or original.path
	end
	return ChosenFont(RoleFor(original.path)) or original.path
end

--------------------------------------------------------------------------------
-- Applying
--------------------------------------------------------------------------------

local function IsPlainNumber(v)
	return type(v) == "number" and not (issecretvalue and issecretvalue(v))
end

-- Dark text (quest text, spellbook names, dialog boxes, tooltips on parchment)
-- is drawn as ink on a light background. A black outline around it just
-- turns the letters into blobs, so those font objects keep their own flags.
local function IsDarkFont(object)
	local ok, r, g, b = pcall(object.GetTextColor, object)
	if not ok or not IsPlainNumber(r) or not IsPlainNumber(g) or not IsPlainNumber(b) then
		return false
	end
	local luminance = 0.299 * r + 0.587 * g + 0.114 * b
	return luminance < 0.5
end

local function EffectiveFlags(object, originalFlags)
	local outline = M.db and M.db.outline
	if outline and outline ~= "NONE" and not IsDarkFont(object) then
		return outline
	end
	return originalFlags
end

-- The scale of a role: its face's correction times its own slider.
local function ScaleFor(roleKey)
	local db = M.db
	local value = db and tonumber(db[SCALE_KEY[roleKey] or ""])
	return FaceScale(roleKey) * (value or 1)
end

local function ApplyToObject(object)
	local original = Remember(object)
	if not original then
		return
	end
	local scale = ScaleFor(chatObjects[object] and "fontChat" or RoleFor(original.path))
	local size = math.max(6, math.floor(original.size * scale + 0.5))
	local face = FontFor(object)
	local flags = EffectiveFlags(object, original.flags)
	-- a family: its members (Font families, above), else one face
	if original.members and not original.shared then
		Family.Set(original.members, face, scale, function(own)
			return EffectiveFlags(object, own)
		end)
		-- (2.1.116) a family the game sized itself keeps its own Latin face whatever its members wear: a family of
		-- the face copied onto it (Family.Stuck, told after every font was applied: ApplyAll)
		if original.held then
			original.own = Family.Own(object, original, face, size, flags, true) or nil
		end
		return
	end
	if original.members and original.held then
		-- (the same for one that shares its members: it follows neither them nor a family set on it)
		original.own = Family.Own(object, original, face, size, flags, true) or nil
		if original.own then
			return
		end
	elseif original.members then
		-- sharing its members: it follows the font it shares them with, which
		-- changes them, unless it wants another face, size or outline
		local owner = original.owner
		local oo = owner and Remember(owner)
		if not original.own and oo and FontFor(owner) == face
			and ScaleFor(chatObjects[owner] and "fontChat" or RoleFor(oo.path)) == scale
			and EffectiveFlags(owner, oo.flags) == flags then
			return
		end
		original.own = Family.Own(object, original, face, size, flags) or nil
		if original.own then
			return
		end
	end
	pcall(object.SetFont, object, face, size, flags)
end

local function RestoreObject(object)
	local original = originals[object]
	if not original then
		return
	end
	if original.members and not original.shared then
		Family.Restore(original.members)
		-- (a family the game sized itself, Family.Stuck: the game's face copied back onto it)
		if original.own then
			Family.Own(object, original, original.path, original.size, original.flags, true)
		end
	elseif original.members then
		-- (a sharer back with its owner's members, unless it took a family of
		-- its own: that one in the game's faces then)
		if original.own then
			Family.Own(object, original, original.path, original.size, original.flags, original.held)
		end
	else
		pcall(object.SetFont, object, original.path, original.size, original.flags)
	end
end

--------------------------------------------------------------------------------
-- Parchment panels
--
-- Some Blizzard panels inherit a light font object (SystemFont_Large, ...) and
-- then recolour the individual FontString to dark ink. The font object check
-- above cannot see that, so those panels are walked after they update and any
-- dark FontString under them drops the forced outline again.
--------------------------------------------------------------------------------

-- [fontString] = { object = Font or nil } once we changed its flags.
local parchmentStrings = setmetatable({}, { __mode = "k" })

-- event: EventRegistry callback name; hook: global function to hooksecurefunc.
-- roots: frames to walk. all: strip every FontString, not only dark ones
-- (quest text switches to light colours with the Quest Text Contrast setting,
-- but is still parchment text and reads better without an outline).
local PARCHMENT_PANELS = {
	{
		event = "PlayerSpellsFrame.SpellBookFrame.DisplayedSpellsChanged",
		roots = function()
			return PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame
		end,
	},
	{
		hook = "QuestInfo_Display",
		all = true,
		roots = function()
			return QuestInfoFrame, QuestInfoObjectivesFrame, QuestInfoSpecialObjectivesFrame,
				QuestInfoTimerFrame, QuestInfoRequiredMoneyFrame, QuestInfoRewardsFrame,
				MapQuestInfoRewardsFrame
		end,
	},
}

local function FixParchmentString(fs, all)
	if not all and not IsDarkFont(fs) then
		return
	end
	local entry = parchmentStrings[fs]
	if not entry then
		local ok, object = pcall(fs.GetFontObject, fs)
		entry = { object = ok and object or nil }
		parchmentStrings[fs] = entry
	end
	if entry.object then
		-- Re-link to the (already retargeted) font object so path and size
		-- follow the current settings, then drop the outline only.
		pcall(fs.SetFontObject, fs, entry.object)
	end
	local ok, path, size, flags = pcall(fs.GetFont, fs)
	if ok and path and flags and flags ~= "" then
		pcall(fs.SetFont, fs, path, size, "")
	end
end

local function WalkParchment(frame, depth, all)
	if depth > 12 then
		return
	end
	if frame.GetRegions then
		for _, region in ipairs({ frame:GetRegions() }) do
			if region.GetObjectType and region:GetObjectType() == "FontString" then
				FixParchmentString(region, all)
			end
		end
	end
	if frame.GetChildren then
		for _, child in ipairs({ frame:GetChildren() }) do
			WalkParchment(child, depth + 1, all)
		end
	end
end

local function RestoreParchmentStrings()
	for fs, entry in pairs(parchmentStrings) do
		if entry.object then
			pcall(fs.SetFontObject, fs, entry.object)
		end
	end
	wipe(parchmentStrings)
end

local function WalkPanel(panel, shownOnly)
	for _, root in ipairs({ panel.roots() }) do
		if not shownOnly or not root.IsShown or root:IsShown() then
			WalkParchment(root, 0, panel.all)
		end
	end
end

local function ApplyParchmentPanels()
	if not M.isEnabled or not M.db or M.db.outline == "NONE" then
		-- Nothing to strip; let earlier fixes follow their font objects again.
		RestoreParchmentStrings()
		return
	end
	for _, panel in ipairs(PARCHMENT_PANELS) do
		WalkPanel(panel, false)
	end
end

-- One panel redrew itself: walk only that panel, and only while it is shown.
local function OnParchmentPanelUpdated(panel)
	if M.isEnabled and M.db and M.db.outline ~= "NONE" then
		WalkPanel(panel, true)
	end
end

local function HookParchmentPanels()
	for _, panel in ipairs(PARCHMENT_PANELS) do
		if not panel.hooked then
			local function Update()
				OnParchmentPanelUpdated(panel)
			end
			if panel.event and EventRegistry then
				EventRegistry:RegisterCallback(panel.event, Update, M)
				panel.hooked = true
			elseif panel.hook and type(_G[panel.hook]) == "function" then
				hooksecurefunc(panel.hook, Update)
				panel.hooked = true
			end
		end
	end
end

local chatHooked = false

local chatBaseOf = setmetatable({}, { __mode = "k" })   -- [chat frame] = the font size the player chose for it
-- The chat windows follow the chat role (their own face is Arial Narrow).
-- A chat window's size is the game's own chat font size (its menu's Font
-- Size, kept in the game's chat settings: GetChatWindowInfo, read each time)
-- times the chat role's slider. (1.2.4, the user 2026-10-28: the size picked
-- in the menu did not survive a /reload -- the size the window showed at its
-- first read here stood in for the game's, and the game's chat settings can
-- land after that read.) The size last set from the menu or here stands in
-- while the game's settings give none.
local function ChatBaseSize(frame, original)
	local okI, id = pcall(frame.GetID, frame)
	id = okI and SafeNumber(id) or nil
	if id and id >= 1 and id <= (NUM_CHAT_WINDOWS or 10) and type(GetChatWindowInfo) == "function" then
		local ok, _, size = pcall(GetChatWindowInfo, id)
		size = ok and SafeNumber(size) or nil
		if size and size > 0 then
			return size
		end
	end
	if chatBaseOf[frame] then
		return chatBaseOf[frame]
	end
	return original and original.size or 14
end

-- Is the chat on its parchment sheet (its lines in ink, Chat.lua)? (2.1.21) the Chat module's own answer -- the
-- painted chat's sheet or the Game Windows view's (M.WindowsInked); the painted chat's alone without that module
local function ChatOnParchment()
	local chat = MelloUI.modules.Chat
	if chat and type(chat.WindowsInked) == "function" then
		return chat.WindowsInked() and true or false
	end
	local Kit = MelloUI.Kit
	return (MelloUI.QuestInk ~= nil and Kit and Kit.IsCovered and Kit:IsCovered("chat")
		and Kit.ParchmentOn and Kit:ParchmentOn("chat")) and true or false
end

-- A chat window's face and size on the stone (the chat's) or on the paper
-- (Chat on parchment and its size)
local function ChatWindowFace(frame, original, onPaper)
	local face, factor, standard = ChatTextFont()
	local size = ChatBaseSize(frame, original) * ScaleFor("fontChat") * (factor or 1)
	if onPaper then
		-- (a look's own chat face is its face on the paper too: the standard's face follows what a text is for, never
		-- the material it stands on)
		face = ChosenFont("fontChatParchment") or (standard and face) or Semibold(face) or face
		size = size * (tonumber(M.db and M.db.scaleChatParchment) or 1)
	end
	-- (no face chosen: the game's chat face -- the chat font object's as the game made it; a chat window is first
	-- read after the font objects took their faces, so its own first read can be ours: 1.2.4, the Default skin)
	local chat = _G.ChatFontNormal
	local base = chat and Remember(chat)
	return face or (base and base.path) or original.path, math.max(6, math.floor(size + 0.5))
end

-- a chat window whose lines are ink (Chat.lua took its outline off: the
-- Chat module's inkFontOf), or nil
local function InkFont(frame)
	local chat = MelloUI:GetModule("Chat")
	return chat and chat.inkFontOf and chat.inkFontOf[frame]
end

local function ApplyChatWindow(frame)
	local original = Remember(frame)
	if not original then
		return
	end
	local _, _, flags = frame:GetFont()
	-- in ink on the paper (Chat.lua took its outline off): none, whatever
	-- the frame reports
	local inked = InkFont(frame) ~= nil
	if inked then
		flags = ""
	end
	local face, size = ChatWindowFace(frame, original, frame ~= _G.COMBATLOG and ChatOnParchment())
	M:ChatFace(frame, face, size, flags or original.flags, inked)
end

-- The chat windows' edit boxes LEFT, as the game has them (user, 2026-10-03,
-- /chdump edit: the line typed began mid-box, the box at CENTER): a box's
-- text font is a copy of ChatFontNormal, which takes a family of its own
-- here (Font families) -- a font made at runtime brings a CENTER of its own,
-- where the game's XML fonts leave it unset -- and the box took it over. Set
-- after each pass over the fonts (a later change of ChatFontNormal hands it
-- down again) and on each whisper window's box as it opens. Every chat
-- window's, the whisper windows' too (CHAT_FRAMES)
function Family.EditBoxesLeft()
	for _, name in ipairs(CHAT_FRAMES or {}) do
		local frame = _G[name]
		local box = frame and frame.editBox
		if box and box.SetJustifyH then
			pcall(box.SetJustifyH, box, "LEFT")
		end
	end
end

local function ApplyChatWindows()
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local frame = _G["ChatFrame" .. i]
		if frame and frame.GetFont then
			ApplyChatWindow(frame)
		end
	end
	Family.EditBoxesLeft()
	if not Family.whisperHooked and type(FCF_OpenTemporaryWindow) == "function" then
		Family.whisperHooked = true
		hooksecurefunc("FCF_OpenTemporaryWindow", Family.EditBoxesLeft)
	end
	if not chatHooked and type(FCF_SetChatWindowFontSize) == "function" then
		chatHooked = true
		hooksecurefunc("FCF_SetChatWindowFontSize", function(_, chatFrame, fontSize)
			if chatFrame and chatFrame.GetFont then
				if tonumber(fontSize) then
					chatBaseOf[chatFrame] = tonumber(fontSize)   -- the game's size, chosen by the player
				end
				if M.isEnabled then
					ApplyChatWindow(chatFrame)
					-- (the chat's family on: the whisper windows follow, Chat.lua)
					MelloUI:Fire("fonts")
				end
			end
		end)
	end
	-- (1.2.4) the game's chat settings landing after this pass (the real
	-- client can bring them after the login): its own handler lays each window
	-- at its stored size in one face (ChatFrameOverrides' UPDATE_CHAT_WINDOWS);
	-- the chat's faces and the role's size go back over it. Made at the first
	-- pass, never when the file loads
	if not Family.chatWatch then
		local watch = CreateFrame("Frame")
		Family.chatWatch = watch
		watch:RegisterEvent("UPDATE_CHAT_WINDOWS")
		Perf.SetScript(watch, "OnEvent", function()
			if M.isEnabled then
				ApplyChatWindows()
				MelloUI:Fire("fonts")
			end
		end)
	end
end

-- For Chat.lua: the chat windows again (the parchment switched), and the
-- face and size a whisper window takes after a chat window, on the stone or
-- on the paper
function M:RefreshChatWindows()
	ApplyChatWindows()
end

function M:ChatWindowFont(frame, onPaper)
	local original = frame and Remember(frame)
	if not original then
		return nil
	end
	return ChatWindowFace(frame, original, onPaper)
end

-- (1.2.4, the installer; the user's pick B of BuildData/output/chat_room_sketch, 2026-10-27: "the text too big for
-- the window" -- this client starts a new character's chat at 18) the game's own chat text size of every chat window,
-- as the tab menu's Font Size stores it (SetChatWindowSize: the setting alone, never the game's chat code), the
-- windows laid again at it. `size`: one size, or { [window] = size } (a revert's). Returns the sizes the changed
-- windows had ({ [window] = size }: what puts them back).
function M:SetChatTextSize(size)
	local before = {}
	if type(SetChatWindowSize) ~= "function" or type(GetChatWindowInfo) ~= "function" then
		return before
	end
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local want = type(size) == "table" and size[i] or (type(size) ~= "table" and size or nil)
		local ok, _, was = pcall(GetChatWindowInfo, i)
		was = ok and SafeNumber(was) or nil
		local frame = _G["ChatFrame" .. i]
		if not (was and was > 0) and frame and frame.GetFont then
			-- (no size in the setting: the window's own, as the game drew it)
			local okF, _, fontSize = pcall(frame.GetFont, frame)
			was = okF and SafeNumber(fontSize) or nil
			was = was and math.floor(was + 0.5) or nil
		end
		want = tonumber(want)
		if was and was > 0 and want and was ~= want and pcall(SetChatWindowSize, i, want) then
			before[i] = was
			if frame and frame.GetFont then
				chatBaseOf[frame] = want   -- (the game's size now, as its menu's choice would be)
				if not self.isEnabled then
					local okF, face, _, flags = pcall(frame.GetFont, frame)
					if okF and face then
						pcall(frame.SetFont, frame, face, want, flags)
					end
				end
			end
		end
	end
	if next(before) then
		if self.isEnabled then
			ApplyChatWindows()
		end
		MelloUI:Fire("fonts")
	end
	return before
end

-- The chat's face on one of its frames (a chat window, a whisper window, its
-- answer box: Chat.lua too, with this module on or off): a family of our own
-- (Font families, above), the game's faces kept for the other alphabets; one
-- face by SetFont where the client has no families. True when a family was
-- put on.
function M:ChatFamily(face, size, flags, noShadow, justifyH, justifyV, indent, spacing)
	return Family.Make(Family.ChatBase(), face, size, flags, noShadow, justifyH, justifyV, indent, spacing)
end

-- whether the client has families (and the chat font is one)
function M:HasFamilies()
	return type(CreateFontFamily) == "function" and Family.ChatBase() ~= nil
end

function M:ChatFace(region, face, size, flags, noShadow)
	if not (region and face and size) then
		return false
	end
	-- (the region's alignment, indent and spacing kept: the chat window's
	-- are LEFT and indented, on the copy of its font object the game made
	-- for it -- ChatFrameOverrides.lua's OnLoad)
	local okH, justifyH = pcall(region.GetJustifyH, region)
	local okV, justifyV = pcall(region.GetJustifyV, region)
	local okI, indent = pcall(region.GetIndentedWordWrap, region)
	local okS, spacing = pcall(region.GetSpacing, region)
	local fam = type(region.SetFontObject) == "function"
		and self:ChatFamily(face, size, flags, noShadow, okH and SafeText(justifyH), okV and SafeText(justifyV),
			okI and indent == true, okS and SafeNumber(spacing))
	if fam then
		local okO, now = pcall(region.GetFontObject, region)
		if not (okO and now == fam) then
			pcall(region.SetFontObject, region, fam)
		end
		return true
	end
	pcall(region.SetFont, region, face, size, flags or "")
	return false
end

local function RestoreChatWindows()
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local frame = _G["ChatFrame" .. i]
		local original = frame and originals[frame]
		if original then
			local _, _, flags = frame:GetFont()
			M:ChatFace(frame, original.path, ChatBaseSize(frame, original), flags or original.flags, InkFont(frame) ~= nil)
		end
	end
	Family.EditBoxesLeft()   -- (ChatFontNormal keeps a family of its own: its CENTER still there)
end

-- The old single Font Size slider, folded into the role sizes once and taken out
-- of the save (0.15.0: its default is gone, so the 1 every older save holds
-- would otherwise go into every profile and the settings backup). At the
-- first load (OnInit) and whenever the fonts are applied (a profile loaded
-- with an old slider in it).
local function MigrateScale(db)
	local old = tonumber(db.scale)
	db.scale = nil
	if not old or math.abs(old - 1) < 0.001 then
		return
	end
	for _, key in pairs(SCALE_KEY) do
		if math.abs((tonumber(db[key]) or 1) - 1) < 0.001 then
			db[key] = old
		end
	end
end

--------------------------------------------------------------------------------
-- For MelloUI's own strings
--
-- A string another module sizes itself (the Route's tracking notice, its
-- arrow and marker texts) is not drawn through a game font object, so the
-- retargeting above never reaches it (user, 2026-09-24: "The Tracking Notice
-- and the Arrow Text should respect the Changes in Font Changing"). Such a
-- string is handed to MelloUI:StyleFont (below), which gives it its role's
-- face, size factor and outline and follows every change; it keeps its own
-- base size and look.
--------------------------------------------------------------------------------

-- The face, size factor and flags for a string of the given role whose own
-- face and flags (without this module) are fallbackPath and fallbackFlags.
-- Off, or a role on "Keep the game's", gives the string's own face back; the
-- size factor and the Outline apply as they do to the game's font objects.
function M:FaceFor(roleKey, fallbackPath, fallbackFlags)
	if not (self.isEnabled and self.db) then
		return fallbackPath, 1, fallbackFlags
	end
	local outline = self.db.outline
	local flags = (outline and outline ~= "NONE") and outline or fallbackFlags
	return ChosenFont(roleKey) or fallbackPath, ScaleFor(roleKey), flags
end

-- A game font object's own face, size and flags, as they were before this
-- module changed it: the base for a string that started from that object.
function M:BaseFont(object)
	local original = object and Remember(object)
	if original then
		return original.path, original.size, original.flags
	end
	return nil
end

-- fn() runs after every change of the fonts (a face, a size, the Outline, a
-- Font Style) and when the module is switched on or off: an alias of the
-- bus's 'fonts' topic (audit, 2026-09-24, rank 5), fired once the fonts are
-- applied; one that raises goes to the error handler, the others still run.
function M:OnFontsChanged(fn)
	if type(fn) == "function" then
		MelloUI:On("fonts", fn)
	end
end

local function FireFontsChanged()
	MelloUI:Fire("fonts")
end

-- (2.1.117) A look's own chat face (ChatTextFont): `face` a font file -- the Design Standard's ChatText, handed over
-- by Oldschool's painted chat while it is laid -- or nil for none. The chat's font objects, its windows and their
-- edit boxes again, then the bus's 'fonts' (the Chat View and the whisper window follow)
function M:SetChatStandard(face)
	face = (type(face) == "string" and face ~= "") and face or nil
	if M.chatStandard == face then
		return
	end
	M.chatStandard = face
	if self.isEnabled and self.db then
		for object in pairs(chatObjects) do
			ApplyToObject(object)
		end
		ApplyChatWindows()
		FireFontsChanged()
	end
end

-- (2.1.117) Does a look's own title face stand (the Design Standard's window title on Oldschool's painted windows,
-- KitBookWindow.lua)? Yes while the Titles & headers face is nobody's choice -- its default, or one of Fredoka's cuts
-- (the default style's), or this module off; any other face, the game's own among them, is the player's own pick and
-- wins.
function M:TitleStandardOn()
	if not (self.isEnabled and self.db) then
		return true
	end
	local value = self.db.fontTitle
	if value == nil or value == TITLE_DEFAULT then
		return true
	end
	return type(value) == "string" and value:find("\\Fredoka\\", 1, true) ~= nil
end

-- Is the look's chat face the one in force: one handed over, this module on, and no chat face of the player's own?
function M:ChatStandardOn()
	if not (self.isEnabled and self.db and M.chatStandard) then
		return false
	end
	local _, _, standard = ChatTextFont()
	return standard == true
end

--------------------------------------------------------------------------------
-- MelloUI:StyleFont: the one font path for MelloUI's own strings (audit #12,
-- 2026-09-25: lifted from the Route's own copy, which every new text would
-- otherwise have copied again)
--
-- MelloUI:StyleFont(fs, role, object, size, flags, outline)
--   fs       a FontString (or anything with SetFont, an EditBox). Kept in a
--            weak registry and re-applied at every 'fonts' Fire until it is
--            collected; styling it again replaces its entry where it stands.
--   role     "fontText", "fontChat", "fontTitle" or "fontDamage": the role
--            whose face and size slider the text follows. nil (or any other
--            value) takes the role of the object's own face, as the game's
--            font objects do (Friz Quadrata -> fontText, Arial Narrow ->
--            fontChat, Morpheus -> fontTitle, Skurri -> fontDamage).
--   object   the game font object the text starts from (GameFontNormal, ...):
--            its face, size and flags as they were before this module
--            changed them are the text's base. nil (or not a font object):
--            fs leaves the registry and keeps the font it has.
--   size     the text's own base size, in the object's terms (nil: the
--            object's), times the role's size slider
--   flags    the text's own base flags (nil: the object's; "": none)
--   outline  what the Outline setting does to the text:
--            nil    it follows it (the default, as the game's light fonts):
--                   Thin or Thick replaces the base flags while this module
--                   is on; "Keep original", or the module off, keeps them
--            false  never outlined: the base flags without OUTLINE or
--                   THICKOUTLINE, whatever the Outline says (ink on
--                   parchment, a soft text on its own shade)
--            true   always outlined: the Outline's own while it forces one,
--                   else a thin OUTLINE, with the module on or off (an
--                   "Outlined Text" switch: style the text again on a flip)
--   faceOnly what the role's size does to the text: nil, the face's
--            correction times the role's size slider; true, nothing (its
--            size is another setting's); "own", the face's correction
--            alone (a text with a size slider of its own: 0.19.4)
--   face     a part's own face (one look C11: its Font row's value, read by
--            MelloUI:FaceOf): it takes the place of the role's, with this
--            module on or off; nil or "shared", the role's as above
-- The font is set at once and again at every 'fonts' Fire (a face, a size,
-- the Outline, a Font Style, the module on or off). The listener is taken
-- when this file loads, so it runs before every listener taken later (the
-- files after this one, every window at its first open): such a listener
-- already measures the new size. Off, or a role on "Keep the game's", a text
-- has its base face and size exactly; a face the client cannot load leaves
-- it on its base face. Nothing is made per Fire. Defined here, after Core:
-- a file loaded before this one calls it at run time, never at file scope.
--------------------------------------------------------------------------------

do
	local styled = setmetatable({}, { __mode = "k" })   -- [fs] = { role, object, size, flags, outline, face }

	-- flags without their outline words, and an outline word joined to what
	-- is left: kept, so a Fire makes no string
	local bare, joined = {}, {}

	local function Bare(flags)
		local b = bare[flags]
		if b == nil then
			local words = {}
			for word in flags:gmatch("[^%s,]+") do
				if word:find("MONOCHROME", 1, true) then
					words[#words + 1] = "MONOCHROME"
				elseif not word:find("OUTLINE", 1, true) and word ~= "THICK" then
					words[#words + 1] = word
				end
			end
			b = table.concat(words, ",")
			bare[flags] = b
		end
		return b
	end

	local function Outlined(word, rest)
		if rest == "" then
			return word
		end
		local byWord = joined[rest]
		if not byWord then
			byWord = {}
			joined[rest] = byWord
		end
		local s = byWord[word]
		if not s then
			s = word .. "," .. rest
			byWord[word] = s
		end
		return s
	end

	-- the face, size and flags a text has without this module: its font
	-- object's own (as before this module changed it), with the text's own
	-- size and flags where it sets them
	local function Base(entry)
		local object = entry.object
		local path, size, flags
		local original = Remember(object)
		if original then
			path, size, flags = original.path, original.size, original.flags
		else
			local ok, p, s, f = pcall(object.GetFont, object)
			if ok then
				path, size, flags = p, s, f
			end
		end
		return SafeText(path), entry.size or SafeNumber(size), entry.flags or SafeText(flags) or ""
	end

	local function Apply(fs, entry)
		local basePath, baseSize, baseFlags = Base(entry)
		if not (basePath and baseSize) then
			return
		end
		local path, factor, forced = basePath, 1, nil
		local db = M.isEnabled and M.db
		if db then
			local role = entry.role
			if not IS_ROLE[role] then
				role = RoleFor(basePath)
			end
			path = ChosenFont(role) or basePath
			if entry.faceOnly == "own" then
				factor = FaceScale(role)   -- (a size of its own: the face's correction alone)
			elseif entry.faceOnly then
				factor = 1   -- (its size is another setting's: Your Damage's, Numbers Over Enemies)
			else
				factor = tonumber(ScaleFor(role)) or 1
			end
			local outline = db.outline
			forced = (outline and outline ~= "NONE") and outline or nil
		end
		-- (a part's own face: its own correction in place of the role face's,
		-- with this module on or off; a text sized by another setting --
		-- faceOnly true -- keeps its size exactly)
		local own = MelloUI:FaceOf(entry.face)
		if own then
			path = own
			if entry.faceOnly ~= true then
				local role = IS_ROLE[entry.role] and entry.role or RoleFor(basePath)
				factor = factor * FaceFactor(role, own) / (db and FaceScale(role) or 1)
			end
		end
		local flags
		if entry.outline == nil then
			flags = forced or baseFlags
		elseif entry.outline then
			-- (2.1.85: "thick", a caller's own wish -- Your Damage's Number Outline; the player's forced outline first)
			flags = Outlined((forced and forced ~= "") and forced or (entry.outline == "thick" and "THICKOUTLINE" or "OUTLINE"),
				Bare(baseFlags))
		else
			flags = Bare(baseFlags)
		end
		-- the base size as it is at 100%, so the module off changes nothing
		local size = baseSize
		if math.abs(factor - 1) > 0.001 then
			size = math.max(6, math.floor(baseSize * factor + 0.5))
		end
		-- a face the client cannot load (a font file gone) leaves the text on its own; either way the other
		-- alphabets kept (MelloUI:SetFace, 2.1.1: a Russian zone name in boxes)
		if not Glyph.Set(fs, path, size, flags or "", entry.object) then
			Glyph.Set(fs, basePath, size, flags or "", entry.object)
		end
	end

	local function Refresh()
		for fs, entry in pairs(styled) do
			Apply(fs, entry)
		end
	end
	MelloUI:On("fonts", Refresh, "Fonts own strings")

	function MelloUI:StyleFont(fs, role, object, size, flags, outline, faceOnly, face)
		if not fs then
			return
		end
		if type(object) ~= "table" then
			styled[fs] = nil
			return
		end
		local entry = styled[fs]
		if not entry then
			entry = {}
			styled[fs] = entry
		end
		entry.role, entry.object, entry.size, entry.flags = role, object, SafeNumber(size), SafeText(flags)
		entry.faceOnly = faceOnly == "own" and "own" or (faceOnly and true or nil)
		entry.face = face
		if outline == nil then
			entry.outline = nil
		else
			entry.outline = outline == "thick" and "thick" or (outline and true or false)
		end
		Apply(fs, entry)
	end
end

local function ApplyAll()
	MigrateScale(M.db)
	for _, entry in ipairs(DiscoverFontObjects()) do
		ApplyToObject(entry.object)
	end
	-- (2.1.116) every font applied: one the game sized itself does not draw in what it was given (Family.Held) --
	-- marked, and applied again its own way; a marked one is never asked again
	for _, entry in ipairs(fontObjects) do
		local original = originals[entry.object]
		if original and original.members and not original.held and Family.Stuck(entry.object, original) then
			original.held = true
			ApplyToObject(entry.object)
		end
	end
	-- the kit's title plates follow the title role: its face (the game's
	-- own for "Keep the game's") and its size slider (set per string, not
	-- through a font object)
	if MelloUI.Kit and MelloUI.Kit.SetTitleFace then
		MelloUI.Kit:SetTitleFace(ChosenFont("fontTitle") or false)
	end
	if MelloUI.Kit and MelloUI.Kit.SetTitleSizeFactor then
		MelloUI.Kit:SetTitleSizeFactor(ScaleFor("fontTitle"), FaceScale("fontTitle"))
	end
	ApplyChatWindows()
	HookParchmentPanels()
	ApplyParchmentPanels()
	FireFontsChanged()
end

local function RestoreAll()
	for _, entry in ipairs(DiscoverFontObjects()) do
		RestoreObject(entry.object)
	end
	if MelloUI.Kit and MelloUI.Kit.SetTitleFace then
		MelloUI.Kit:SetTitleFace(nil)   -- the kit's default face with the module off
	end
	if MelloUI.Kit and MelloUI.Kit.SetTitleSizeFactor then
		-- (the kit's default face at its own correction: Fredoka's 0.7 since 2026-10-20)
		local k = FaceFactor("fontTitle", MelloUI.Kit.defaultTitleFont)
		MelloUI.Kit:SetTitleSizeFactor(k, k)
	end
	RestoreChatWindows()
	RestoreParchmentStrings()
	FireFontsChanged()   -- isEnabled is already false: the strings take their own fonts back
end

--------------------------------------------------------------------------------
-- World fonts (read by the client itself, so they must be set early)
--------------------------------------------------------------------------------

-- The world faces follow their roles: names above characters are interface
-- text, the floating combat text is the damage face.
local WORLD_FONT_GLOBALS = {
	fontText = { "UNIT_NAME_FONT", "NAMEPLATE_FONT" },
	fontDamage = { "DAMAGE_TEXT_FONT" },
}

local worldOriginals = {}

-- (2.1.12; WeskerWang, Discord 2026-11-07, a Chinese client: the floating texts over the world in squares, "XP: 97" and a
-- dodge among them) the engine reads ONE file for these, no family (Family above): a face without the client's letters
-- draws boxes, and no font MelloUI ships has Chinese or Korean ones. So on those clients they stay the game's; on a Russian
-- one only a face with Cyrillic letters is taken. MelloUI's own strings keep the chosen face (their families: MelloUI:SetFace)
local WORLD_NO_FACE = { zhCN = true, zhTW = true, koKR = true }

local function WorldFaceFits(face)
	local locale = type(GetLocale) == "function" and GetLocale() or nil
	if WORLD_NO_FACE[locale] then
		return false
	end
	return locale ~= "ruRU" or Family.Cyrillic(face)
end

-- (2.1.39) another addon's one-file texts (Questie's tracker lines: Core/QuestieLook.lua): the face a role draws in now
-- while this module is on (nil: the game's own), and whether a face has the client's letters (as the world's texts)
MelloUI.FaceFits = WorldFaceFits
function MelloUI.FontFace(roleKey)
	return M.isEnabled and ChosenFont(roleKey) or nil
end

local function ApplyWorldFonts(db)
	for roleKey, globals in pairs(WORLD_FONT_GLOBALS) do
		local face = ChosenFont(roleKey, db)
		for _, name in ipairs(globals) do
			if worldOriginals[name] == nil and type(_G[name]) == "string" then
				worldOriginals[name] = _G[name]
			end
			if face and WorldFaceFits(face) then
				_G[name] = face
			elseif worldOriginals[name] then
				_G[name] = worldOriginals[name]
			end
		end
	end
end

-- A font object in the game's own numbers face (its DAMAGE_TEXT_FONT as the
-- game had it): the base of a string drawn as the numbers over the enemies
-- (0.17.0: Your Damage, the user's pick "one font for every number over
-- enemies"), styled with the "fontDamage" role -- the Game Numbers Font face
-- while one is chosen, the game's own on "Keep the game's" or this module off.
-- Made on the first ask.
local gameNumbers = nil
function MelloUI:GameNumbersFont()
	if not gameNumbers and type(CreateFont) == "function" then
		local face = worldOriginals.DAMAGE_TEXT_FONT or rawget(_G, "DAMAGE_TEXT_FONT")
		gameNumbers = CreateFont("MelloUIGameNumbersFont")
		if type(face) == "string" and face ~= "" then
			pcall(gameNumbers.SetFont, gameNumbers, face, 14, "")
		elseif _G.GameFontHighlight then
			gameNumbers:CopyFontObject(_G.GameFontHighlight)
		end
	end
	return gameNumbers
end

local function RestoreWorldFonts()
	for name, value in pairs(worldOriginals) do
		_G[name] = value
	end
end

--------------------------------------------------------------------------------
-- Module lifecycle
--------------------------------------------------------------------------------

-- a Font Style named whose faces were never written (picked while this module was off: OnSettingChanged runs only
-- while it is on; or a face the style took on later -- 2026-10-20, the Fredoka style's damage numbers): written now,
-- so the style's name never stands over other faces (0.19.4)
local function FillStyle(db)
	local st = STYLE[db.style]
	if not st then
		return
	end
	local set, stale = StyleSettings(st), false
	for k, v in pairs(set) do
		if k:sub(1, 4) == "font" and db[k] ~= v then
			stale = true
		end
	end
	if stale then
		for k, v in pairs(set) do
			db[k] = v
		end
	end
end

-- (the world faces at the earliest moment: the game reads them as the world loads, so a style's faces are filled in
-- first -- else the floating combat text took the old face for one more load, the user's test of 2026-10-20)
function M:OnAddonLoaded(db)
	self.db = db
	FillStyle(db)
	ApplyWorldFonts(db)
end

function M:OnInit(db)
	self.db = db
	MigrateScale(db)
end

function M:OnEnable(db)
	self.db = db
	-- Chat on parchment had its own fixed default for a day (Source Serif 4
	-- SemiBold); it follows the chat's font and the Font Style now: the old
	-- default, never chosen, gives way once
	if not db.paperFollows then
		if db.fontChatParchment == FONT_DIR .. "SourceSerif4\\SourceSerif4-SemiBold.ttf" then
			local st = STYLE[db.style]
			db.fontChatParchment = st and (FONT_DIR .. st.paper) or KEEP
		end
		db.paperFollows = true
	end
	FillStyle(db)
	ApplyWorldFonts(db)
	ApplyAll()
end

function M:OnDisable()
	RestoreAll()
	RestoreWorldFonts()
end

function M:OnSettingChanged(key, value, db)
	self.db = db
	if key == "style" then
		local s = STYLE[value]
		if s then
			for k, v in pairs(StyleSettings(s)) do
				db[k] = v
			end
			ApplyAll()
			ApplyWorldFonts(db)
			MelloUI:Print("Font Style: %s. The names above characters follow after /reload.", s.label)
			if MelloUI.RefreshConfig then
				MelloUI:RefreshConfig()
			end
		end
		return
	end
	-- a font or size changed by hand: the style no longer describes it
	local s = STYLE[db.style]
	if s then
		local want = StyleSettings(s)[key]
		if want ~= nil and want ~= db[key] then
			db.style = "custom"
			if MelloUI.RefreshConfig then
				MelloUI:RefreshConfig()
			end
		end
	end
	ApplyAll()
	if key == "fontText" or key == "fontDamage" then
		ApplyWorldFonts(db)
		MelloUI:Print("The names above characters and the floating combat text follow after /reload.")
	end
end

MelloUI:Profile("Fonts", "parchment panel walk", OnParchmentPanelUpdated)

-- (1.2.4) the skin switched (MelloUI.Skin): the faces again -- under the Default skin the Fredoka style is the game's
-- own faces (ChosenFont); the names over characters follow at the next load, as for any face
MelloUI:On("skin", function()
	if M.isEnabled and M.db then
		ApplyAll()
		ApplyWorldFonts(M.db)
	end
end, M)

-- What this module keeps beside the game's frames (hard rule 1: weak-keyed
-- tables, never keys on the frames), for the dumps and the tests: read only
M.kept = { chatBaseOf = chatBaseOf }

--------------------------------------------------------------------------------
-- /fontdump: every text on screen by the face it really draws in (2.1.116; the
-- user, 2026-12-06: "so that it actually changes the font setting where you
-- want them to appear"). The roles' chosen faces first, then each face found on
-- a shown text with how many texts wear it, their sizes, the game font object
-- they ride on and a few of the frames that hold them: a face that is no
-- role's is a text the Fonts page does not reach. `/fontdump all` counts the
-- hidden texts too. Read only: nothing is changed, nothing kept on a frame.
--------------------------------------------------------------------------------
do
	local D = { SAMPLES = 6, SNIP = 22, UP = 6, DEEP = 40 }
	local Secret = MelloUI.Safe.IsSecret

	function D.File(path)
		return (path:gsub("^.*[\\/]", ""))
	end

	-- the nearest named frame at or above a region (its name; "?" when none within D.UP steps)
	function D.Owner(region)
		local at, steps = region, 0
		while at and steps <= D.UP do
			local okN, name = pcall(at.GetName, at)
			name = okN and SafeText(name) or nil
			if name and name ~= "" then
				return steps == 0 and name or (name .. " +" .. steps)
			end
			local okP, parent = pcall(at.GetParent, at)
			at = okP and not Secret(parent) and type(parent) == "table" and parent or nil
			steps = steps + 1
		end
		return "?"
	end

	-- the window a region stands in: its highest named frame under the screen ("?" when none has a name)
	function D.Root(region)
		local at, root = region, nil
		local okR, own = pcall(region.GetName, region)
		own = okR and SafeText(own) or nil
		if own and own ~= "" then
			root = own
		end
		for _ = 1, D.DEEP do
			local okP, parent = pcall(at.GetParent, at)
			at = okP and not Secret(parent) and type(parent) == "table" and parent or nil
			if not at or at == UIParent or at == WorldFrame then
				break
			end
			local okN, name = pcall(at.GetName, at)
			name = okN and SafeText(name) or nil
			if name and name ~= "" then
				root = name
			end
		end
		return root or "?"
	end

	function D.Add(faces, region, all)
		if not all then
			local okV, vis = pcall(region.IsVisible, region)
			if not okV or Secret(vis) or not vis then
				return
			end
		end
		local ok, path, size = pcall(region.GetFont, region)
		path, size = ok and SafeText(path) or nil, ok and SafeNumber(size) or nil
		if not path then
			return
		end
		local key = path:lower():gsub("/", "\\")
		local face = faces[key]
		if not face then
			face = { path = path, n = 0, sizes = {}, objects = {}, owners = {}, nOwners = 0, roots = {} }
			faces[key] = face
		end
		face.n = face.n + 1
		local root = D.Root(region)
		face.roots[root] = (face.roots[root] or 0) + 1
		if size then
			local s = math.floor(size + 0.5)
			face.sizes[s] = (face.sizes[s] or 0) + 1
		end
		local okO, object = pcall(region.GetFontObject, region)
		local oname = "(set on the text itself)"
		if okO and not Secret(object) and type(object) == "table" and object.GetName then
			local okN, n = pcall(object.GetName, object)
			oname = okN and SafeText(n) or "(a font object without a name)"
		end
		face.objects[oname] = (face.objects[oname] or 0) + 1
		if face.nOwners < D.SAMPLES then
			local owner = D.Owner(region)
			if not face.owners[owner] then
				local okT, text = false, nil
				if region.GetText then
					okT, text = pcall(region.GetText, region)
				end
				text = okT and SafeText(text) or ""
				text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("%s+", " ")
				face.owners[owner] = text:sub(1, D.SNIP)
				face.nOwners = face.nOwners + 1
			end
		end
	end

	function D.Counts(t, most)
		local list = {}
		for k, n in pairs(t) do
			list[#list + 1] = { k = k, n = n }
		end
		table.sort(list, function(a, b)
			if a.n ~= b.n then
				return a.n > b.n
			end
			return tostring(a.k) < tostring(b.k)
		end)
		local out = {}
		for i = 1, math.min(#list, most) do
			out[#out + 1] = tostring(list[i].k) .. " x" .. list[i].n
		end
		if #list > most then
			out[#out + 1] = "+" .. (#list - most) .. " more"
		end
		return table.concat(out, ", ")
	end

	function D.Report(all)
		local L = {}
		local function add(...)
			L[#L + 1] = string.format(...)
		end
		add("MelloUI %s fonts: Custom Fonts %s, Font Style %s, Outline %s", tostring(MelloUI.version),
			M.isEnabled and "on" or "OFF", tostring(M.db and M.db.style), tostring(M.db and M.db.outline))
		add("")
		add("THE ROLES AND THEIR FACES")
		local role = {}   -- [face path, lower] = "Interface text, Chat text"
		local function Role(name, path)
			add("  %-24s %s", name, path and D.File(path) or "the game's own")
			if path then
				local key = path:lower()
				role[key] = role[key] and (role[key] .. ", " .. name) or name
			end
		end
		for _, r in ipairs(ROLES) do
			Role(r.name:gsub(" %(.+%)$", ""), M.isEnabled and ChosenFont(r.key) or nil)
		end
		local chat = M.isEnabled and ChatTextFont() or nil
		Role("Chat text", chat)
		local paper = M.isEnabled and (ChosenFont("fontChatParchment") or Semibold(chat)) or nil
		Role("Chat on parchment", paper)
		local faces, frames, texts = {}, 0, 0
		local function Regions(...)
			for i = 1, select("#", ...) do
				local r = select(i, ...)
				if type(r) == "table" and not Secret(r) and r.GetFont and r:GetObjectType() == "FontString" then
					D.Add(faces, r, all)
				end
			end
		end
		-- (one frame's texts, through pcall: a frame the client keeps to itself raises at the first ask)
		local function Walk(f)
			if f:IsForbidden() then
				return
			end
			frames = frames + 1
			-- (a frame that is a text of its own: an edit box, a chat window, a message frame)
			if f.GetFont then
				D.Add(faces, f, all)
			end
			Regions(f:GetRegions())
		end
		local f = EnumerateFrames()
		while f do
			pcall(Walk, f)
			f = EnumerateFrames(f)
		end
		local list = {}
		for key, face in pairs(faces) do
			face.role = role[key]
			texts = texts + face.n
			list[#list + 1] = face
		end
		table.sort(list, function(a, b)
			if (a.role ~= nil) ~= (b.role ~= nil) then
				return a.role ~= nil
			end
			return a.n > b.n
		end)
		add("")
		add("%s: %d texts in %d faces (%d frames walked)", all and "EVERY TEXT, HIDDEN ONES TOO" or "THE TEXTS SHOWN NOW",
			texts, #list, frames)
		local told = false
		for _, face in ipairs(list) do
			if not face.role and not told then
				told = true
				add("")
				add("NOT ONE OF THE CHOSEN FACES (texts the Fonts page does not reach, or a face of their own on purpose)")
			end
			add("")
			add("  %s  x%d  %s", D.File(face.path), face.n, face.role and ("= " .. face.role) or "")
			add("    sizes: %s", D.Counts(face.sizes, 8))
			add("    rides on: %s", D.Counts(face.objects, 6))
			add("    windows: %s", D.Counts(face.roots, 12))
			for owner, text in pairs(face.owners) do
				add("    in %s%s", owner, text ~= "" and ('  "' .. text .. '"') or "")
			end
		end
		return table.concat(L, "\n")
	end

	M.FontDump = D   -- (the tests' way in; M.FontDump.last: the last report's text)
	SLASH_MELLOFONTDUMP1 = "/fontdump"
	SlashCmdList.MELLOFONTDUMP = function(msg)
		D.last = D.Report(strtrim(msg or ""):lower() == "all")
		MelloUI:ShowText("Fonts", D.last)
	end
end
