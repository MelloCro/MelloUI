--------------------------------------------------------------------------------
-- MelloUI - Chat Panel
--
-- The chat windows (ChatFrame1..10, FloatingChatFrameTemplate; their tabs,
-- minimized tabs, edit boxes, side button frames and the menu / channel /
-- voice buttons) dressed in the painted kit (Modules/Kit.lua) on the game's
-- own layout, by the rule book's fixed looks and the user's picks
-- (kit_raw/chat_catalog.png, 2026-09-21):
--   CH1: the single rail around the window's body in place of the eight
--   border pieces, as regions of the chat frame in their BORDER layer; the
--   body is the list-box stone in place of the game's flat black, at the
--   alpha slider's value and held there (no brightening under the mouse;
--   the Chat module's Background Opacity sets that value for every window,
--   through the game's own function, with Chat Tweaks off too); the rail is
--   always at full alpha.
--   NO CHAT FADE (user, 2026-09-21): the tabs, the side button frame, the
--   edit box and the minimized tabs are held at full alpha too.
--   CT2: the tabs on TB6 (the single rail with the stone card, lit while
--   open, the text held centred), the minimized tabs the same.
--   Fixed: the edit box on the S1 plate with its focused look, the side
--   buttons (voice, minimize / maximize) on the cog plate under the game's
--   glyphs (K2); the column's chat menu, Channels and Friends in the round
--   glyph look (0.17.0, pick C: SkinColumnButton); scroll-to-bottom on the arrow, the scroll
--   bar T2-H1-S1 by the sweep. Left as the game's: the resize grabber, the
--   dock's overflow arrow, the new-message glow and flash FX, the combat
--   log's filter bar.
-- Covers the Dark Mode / Chat tweak group "chat": the Chat module's art
-- toggles act only while this module is off. /chdump [n] [frames|reps],
-- /chdump tabs, /chdump shade.
-- THE SHADE (0.14.0): the pieces on a chat window's outline get the kit's
-- soft shade (Modules/KitShade.lua, area "chat"; below, "The shade").
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("ChatPanel")
local hooksecurefunc = Perf.hooksecurefunc
local Kit = MelloUI.Kit
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local repOf = MelloUI.Kept.repOf
local steadyingOf = MelloUI.Kept.steadyingOf

local M = MelloUI:RegisterModule("ChatPanel", {
	title = "Chat Panel Kit",
	desc = "The chat windows (frame, tabs, edit box, buttons) dressed in the painted kit on the game's own layout.",
	window = { label = "Chat windows", desc = "The chat windows, tabs and input line in the painted art.", tab = "HUD" },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local skin = nil
local active = false

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret

local function Replace(region, opts)
	if not region then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Chat panel: no kit piece mapped for %s", tostring(key))
		end
		return nil
	end
	skin.reps[#skin.reps + 1] = rep
	if active then
		rep:Enable()
	end
	return rep
end

-- The border pieces of a FloatingBorderedFrame (the chat window, its side
-- button frame): `<name>TopLeftTexture` and the seven others around
-- `<name>Background`.
local BORDER_PIECES = { "TopLeftTexture", "TopRightTexture", "BottomLeftTexture", "BottomRightTexture",
	"LeftTexture", "RightTexture", "TopTexture", "BottomTexture" }

-- No chat fade (user, 2026-09-21): the game dims the tabs, the side button
-- frame, the edit box and the window's own textures when the mouse is away
-- (UIFrameFadeIn / Out, FCFTab_UpdateAlpha, the edit box's inactive 0.35).
-- Every frame given here is held at full alpha while the module is on: a
-- post-hook on its SetAlpha puts 1 back (the game's fades set alpha every
-- frame through the same method). The rail itself never follows an alpha.
-- The chat's and the whisper windows' ink follows the chat reskin and its
-- parchment (QuestInk's rule, user 2026-09-23)
local function InkFollows()
	local QI = MelloUI.QuestInk
	if not QI then
		return
	end
	for _, name in ipairs({ "chat", "whisper" }) do
		if QI.surfaces[name] then
			QI.RefreshSurface(name)
		end
	end
end

--------------------------------------------------------------------------------
-- The shade (0.14.0, the whole UI's soft shade: Kit:ShadeElement, area
-- "chat", which covers the whisper popups too -- Modules/Chat.lua). Only the
-- pieces on a chat window's outline against the world get a partner:
--   the window's rail: its family's nine, outside only (nothing under the
--     see-through stone or the parchment inside it), drawn one level under
--     the chat frame, under every part of the window. The rail keeps full
--     alpha under the Background Opacity, and so does its shade;
--   the button column's rail (menu, channel and voice buttons, beside the
--     window): the same nine, its side toward the window open, cut by a
--     mask at the window rail's outer edge. The column reaches about ten
--     units past the window's rail, so its outer rail is on the outline;
--     the cut keeps its shade off the window (the window's own shade and
--     stone are there). It follows the game's FCF_SetButtonSide. The
--     window's own shade stays whole under the column: the window's rail
--     shows through the column's see-through stone there, and its shade
--     with it (opening that side would drop the window's corner shade);
-- The tabs, a minimized window's card and the edit box are the
-- Configurator's flat controls (0.19.1), which wear no shade; the side
-- buttons sit inside the column's rail: inner pieces, no partner.
-- Each element's shade is made when its frame is first seen, while the
-- reskin is on (chat windows never opened add nothing, nor a column that
-- Hide Chat Buttons keeps hidden); after that the partners follow their
-- pieces (the reskin off hides them with its replacements). Nothing polls,
-- nothing is made per frame.
-- A chat window is an Edit Mode system: its shade is drawn by a frame of
-- ours anchored to the window's grown backdrop (BackdropRect, on the
-- window's Background region), never to the window itself.
--------------------------------------------------------------------------------

local SHADE_AREA = "chat"
local shade = {
	pending = setmetatable({}, { __mode = "k" }),   -- [root] = { obj, opts or false, ... }: made at its first show
	made = setmetatable({}, { __mode = "k" }),      -- [root] = its element, once made
	hooked = setmetatable({}, { __mode = "k" }),    -- [root] = true: its OnShow hooked
	anchor = setmetatable({}, { __mode = "k" }),    -- [chat window] = the rect its shade frame lies on
	rail = setmetatable({}, { __mode = "k" }),      -- [chat window] = its rail (the ChatFrameBorder replacement)
	cut = setmetatable({}, { __mode = "k" }),       -- [button column] = { kind, root, cf, rep, opts, mask }: its shade's mask
	-- a cut's mask: the plain white square, clamped (nothing outside it), and
	-- how far it reaches past the shade on its free sides (UI units; a
	-- shade reaches about 13 at the kit's scale)
	MASK = "Interface\\Buttons\\WHITE8X8",
	REACH = 96,
}
local Border   -- (Border Opacity: below, before the bordered frames)

-- the element of a root: a chat window's drawn by its own shade frame (one
-- level under the window, as the kit's shade frames are, on the rect)
local function ShadeElement(root)
	local rect = shade.anchor[root]
	if not rect then
		return Kit:ShadeElement(root, SHADE_AREA)
	end
	local host = CreateFrame("Frame", nil, root)
	host:SetFrameLevel(math.max(root:GetFrameLevel() - 1, 0))
	host:EnableMouse(false)
	host:SetAllPoints(rect)
	host.ignoreInLayout = true
	host.kitShadeHost = true
	return Kit:ShadeElement(root, SHADE_AREA, { host = host })
end

-- The open side of a button column's shade: toward its window ("left", the
-- game's default, puts the column left of the window)
function shade.ColumnOpen(cf)
	return cf and cf.buttonSide == "right" and "l" or "r"
end

-- A cut's mask laid (again), on its window's rail (rep.skin: the rail's
-- outer edge): a button column's, from well past the column up to the
-- rail's outer edge on the column's side.
function shade.LayCut(rec)
	local mask, rail = rec.mask, shade.rail[rec.cf]
	local railSkin = rail and rail.skin
	if not (mask and railSkin) then
		return
	end
	local R = shade.REACH
	mask:ClearAllPoints()
	if rec.opts.open == "r" then
		mask:SetPoint("TOPRIGHT", railSkin, "TOPLEFT", 0, R)
		mask:SetPoint("BOTTOMLEFT", railSkin, "BOTTOMLEFT", -R, -R)
	else
		mask:SetPoint("TOPLEFT", railSkin, "TOPRIGHT", 0, R)
		mask:SetPoint("BOTTOMRIGHT", railSkin, "BOTTOMRIGHT", R, -R)
	end
end

-- a root's waiting parts made, as one element of its own (only while the
-- reskin is on: else they wait for a show while it is); a column's mask
-- made first, on the element's shade frame (a mask works on
-- the textures of the frame that made it)
local function MakeShade(root)
	local list = shade.pending[root]
	if not (list and active) then
		return
	end
	shade.pending[root] = nil
	local el = shade.made[root] or ShadeElement(root)
	shade.made[root] = el
	local rec = shade.cut[root]
	if rec and not rec.mask then
		local host = el:Host()
		if host and host.CreateMaskTexture then
			local mask = host:CreateMaskTexture()
			mask:SetTexture(shade.MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			rec.mask, rec.opts.mask = mask, mask
			shade.LayCut(rec)
		end
	end
	for i = 1, #list, 2 do
		el:Add(list[i], list[i + 1] or nil)
	end
	-- (a rail's shade: at the rail's Border Opacity)
	local rail = Border.rails[root]
	if rail then
		Border.Lay(root, rail)
	end
end

local Shade_OnShow = Perf.Shared("OnShow on a chat window or button column: its first shade", function(root)
	MakeShade(root)
end, "script")

local function Seen(frame)
	local ok, seen = pcall(frame.IsVisible, frame)
	return ok and not Secret(seen) and seen and true or false
end

-- one part of a root's shade: made now when the root is seen, else at its
-- first show (a shared hook, once per root)
local function ShadeLater(root, obj, opts)
	if not (root and obj and Kit.ShadeElement) then
		return
	end
	local list = shade.pending[root]
	if not list then
		list = {}
		shade.pending[root] = list
	end
	list[#list + 1] = obj
	list[#list + 1] = opts or false
	if not shade.hooked[root] then
		shade.hooked[root] = true
		Perf.HookScript(root, "OnShow", Shade_OnShow)
	end
	if Seen(root) then
		MakeShade(root)
	end
end

-- the reskin on again: every root seen whose shade still waits
local function ShadeSeen()
	for root in pairs(shade.pending) do
		if Seen(root) then
			MakeShade(root)
		end
	end
end

-- A part whose shade a mask cuts (a button column's rail beside its
-- window, `cf`), made at its root's first show
function shade.Cut(kind, root, cf, rep, open)
	if not (root and cf and rep) or shade.cut[root] then
		return
	end
	local rec = { kind = kind, root = root, cf = cf, rep = rep, opts = { open = open } }
	shade.cut[root] = rec
	ShadeLater(root, rep, rec.opts)
end

-- The game moved a window's button column to its other side
-- (FCF_SetButtonSide, by the window's place on the screen): its shade opens
-- toward the window again and its cut moves with it (a shade not made yet
-- is made so)
function shade.ColumnMoved(cf)
	local column = cf and cf.buttonFrame
	local rec = column and shade.cut[column]
	if not rec then
		return
	end
	local open = shade.ColumnOpen(cf)
	if rec.opts.open == open then
		return
	end
	rec.opts.open = open
	shade.LayCut(rec)
	local colSkin = rec.rep.skin
	local nine = colSkin and colSkin.kitShadeNine
	if nine and Kit.ShadowFit then
		Kit:ShadowFit(nine, nil, open)
	end
end

local alphaing = setmetatable({}, { __mode = "k" })   -- [chat frame] = true while its alpha is put back here
local fadeHeld = setmetatable({}, { __mode = "k" })   -- [chat frame] = true: SetAlpha hooked
local function NoFade(frame)
	if not frame or fadeHeld[frame] then
		return
	end
	fadeHeld[frame] = true
	hooksecurefunc(frame, "SetAlpha", function(f, a)
		-- (0.17.0: the Fader's fade of the chat's line is not undone here)
		local Fader = MelloUI.Fader
		local view = MelloUI.ChatView   -- (the chat view keeps the game's chat out of sight under it)
		if active and a ~= 1 and not alphaing[f] and not (Fader and Fader:Holds(f)) and not (view and view.hiding) then
			alphaing[f] = true
			f:SetAlpha(1)
			alphaing[f] = nil
		end
	end)
	skin.noFade[#skin.noFade + 1] = frame
	if active then
		frame:SetAlpha(1)
	end
end

-- The window's background: the stone tile in place of the game's flat
-- translucent black (user, 2026-09-21), at the alpha slider's value,
-- `chatFrame.oldAlpha`, held there instead of brightening under the mouse
-- (the game sets every chat texture's alpha by name; the stone reads the
-- remembered value after each of those calls).
-- The chat window's backdrop -- stone, rails and the parchment sheet -- lies
-- on a rect GROWN past the window's body, so the painted edge of the sheet
-- ends outside the text: the client lays every line out on the window's full
-- width, so the text cannot be set in to fit the sheet (tried, the lines were
-- cut) -- the sheet is fitted round the text instead (user, 2026-09-23: "grow
-- the backdrop"). Much sideways, little up and down: the tabs sit right above
-- the window and the input box right below, so the sheet takes the WIDE
-- strokes, deep on the sides and shallow top and bottom. The window keeps
-- Edit Mode's size and place; only its drawn backdrop reaches further.
local GROW_SIDE, GROW_TOP, GROW_BOTTOM = 22, 5, 4
local grown = setmetatable({}, { __mode = "k" })
-- [chat window] = the holds of its stones (its body and its button column):
-- the one hold each, re-run after the game's FCF_SetWindowAlpha
local holds = setmetatable({}, { __mode = "k" })

local function BackdropRect(cf, background)
	local rect = grown[background]
	if not rect then
		rect = CreateFrame("Frame", nil, cf)
		rect:EnableMouse(false)
		rect:SetPoint("TOPLEFT", background, "TOPLEFT", -GROW_SIDE, GROW_TOP)
		rect:SetPoint("BOTTOMRIGHT", background, "BOTTOMRIGHT", GROW_SIDE, -GROW_BOTTOM)
		grown[background] = rect
	end
	return rect
end

local function StoneBackground(cf, background, frame)
	if not background or repOf[background] ~= nil then
		return
	end
	local rect = frame == cf and BackdropRect(cf, background) or background
	local rep = Replace(background, { as = "ChatFrameBody", rect = rect, parent = frame })
	repOf[background] = rep or false
	if not (rep and rep.tex) then
		return
	end
	-- the parchment laid on the stone, just inside the body (the chat's rails
	-- stand outside it), its edge painted (user, 2026-09-23: "lets make it on
	-- chat and dps meter aswell"); one sublevel above the stone, and as
	-- see-through as the stone at the alpha slider's value. The chat window's
	-- own body only, not the button column beside it. (Setting the lines in
	-- to fit the sheet was tried: this client lays every line out on the
	-- window's full width and its text container only clips them -- the
	-- lines were cut, user 2026-09-23.)
	local sheet
	if Kit.ParchmentSheet and frame == cf then
		local layer, sub = rep.tex:GetDrawLayer()
		sheet = Kit:ParchmentSheet(frame, frame, { rect = rect, margin = 4, wide = true, layer = layer, sublevel = math.min((sub or 0) + 1, 7),
			area = "chat", alive = function() return active end })
		if sheet then
			rep.sheet = sheet
		end
	end
	-- no eye strain (user, 2026-09-24: "too much small text over a plain
	-- brown border is just an eye strain" / "apply the eye strain rule to all
	-- existing windows"; WINDOW-RULES 2e): on the stone look (the chat's
	-- parchment off) the window's body lies under the palette's inner panel,
	-- a region of the chat frame on the sheet's rect and sublevel (the two
	-- never show together: Kit:SetParchment switches one against the other),
	-- at the alpha slider's value as the stone. The chat window's own body
	-- only; the button column beside it holds no text. The Chat module's
	-- "Hide Window Background" acts only while this reskin is off, and the
	-- panel is gone with the reskin, so the two never meet.
	local dim
	if Kit.StoneDim and frame == cf then
		local layer, sub = rep.tex:GetDrawLayer()
		dim = Kit:StoneDim(frame, { rect = rect, margin = 2, layer = layer, sublevel = math.min((sub or 0) + 1, 7),
			area = "chat", alive = function() return active end })
		rep.dim = dim
	end
	local function Hold()
		local wanted = cf.oldAlpha
		if active and wanted and not Secret(wanted) then
			rep.tex:SetAlpha(wanted)
			if sheet then
				sheet:SetAlpha(wanted)
			end
			if dim then
				dim:SetAlpha(wanted)
			end
		end
	end
	hooksecurefunc(background, "SetAlpha", Hold)
	local list = holds[cf]
	if not list then
		list = {}
		holds[cf] = list
	end
	list[#list + 1] = Hold
	local enable, disable = rep.onEnable, rep.onDisable
	rep.onEnable = function(...)
		if enable then
			enable(...)
		end
		if sheet then
			sheet:SetShown(Kit:ParchmentOn("chat"))
		end
		if dim then
			dim:SetShown(not Kit:ParchmentOn("chat"))
		end
		Hold()
		InkFollows()
	end
	-- the sheet and the panel are the chat frame's own regions, not the
	-- replacement's: they go and come with the chat reskin by hand
	rep.onDisable = function(...)
		if disable then
			disable(...)
		end
		if sheet then
			sheet:Hide()
		end
		if dim then
			dim:Hide()
		end
		InkFollows()
	end
	if sheet and not active then
		sheet:Hide()
	end
	if dim and not active then
		dim:Hide()
	end
	-- the slider: FCF_SetWindowAlpha sets the textures first and remembers
	-- the value after, so the holds are re-run once the value is known --
	-- every stone of that window, its button column's too (only the body's
	-- was, so the column kept the old value until the next fade). The Chat
	-- module's Background Opacity comes through this same function.
	if not skin.alphaHooked and FCF_SetWindowAlpha then
		skin.alphaHooked = true
		hooksecurefunc("FCF_SetWindowAlpha", function(f)
			local held = active and f and holds[f]
			if held then
				for i = 1, #held do
					held[i]()
				end
			end
		end)
	end
	if active then
		Hold()
	end
end

--------------------------------------------------------------------------------
-- Border Opacity (user, 2026-10-04: "we have a background opacity slider for
-- the chat, can we also make a Border opacity aswell?"): the Chat module's
-- borderAlpha on the painted rail of every chat window and of its button
-- column, and on their shade with it (each rail's own shade frame: a window's
-- holds its rail's shade only, a column's its own). The rails are ours: one
-- write a piece when the value changes, a rail is made or its shade is.
-- (One table: the rails, by the frame they border.)
--------------------------------------------------------------------------------
Border = { rails = setmetatable({}, { __mode = "k" }) }

function Border.Alpha()
	local db = MelloUI:GetModuleDB("Chat")
	local a = db and db.borderAlpha
	if type(a) ~= "number" or Secret(a) then
		return 1
	end
	return math.max(0, math.min(1, a))
end

-- (2.1.58) The frame set's chat frame (Oldschool > Borders' Frame Set: Modules/KitSets.lua; the user, 2026-11-17:
-- "Unitframe, Personal Resource, Nameplates, Chat Oldschool ... all generated as 1 texture, which are scalable
-- horizontally and Vertically"): while a set's numbers are there the chat window wears its painting -- ONE texture
-- round the window's grown backdrop, its corner ornaments whole, its sides stretched -- in the rail's place (its pieces
-- put out, at Border Opacity's 0), at Border Opacity itself. Made with the rail, laid on the skin's Activate and at a
-- new set
local SetFrame = { list = setmetatable({}, { __mode = "k" }) }   -- [chat window] = { window, rect }
SetFrame.RAIL = 9   -- (units: the painting's side, about the kit's window rail)

function SetFrame.On()
	return active and Kit.Sets ~= nil and Kit.Sets.Data() ~= nil
end

-- (2.1.58, the test in a real client: the chat players see is MelloUI's Chat View -- MelloUI_Chat's window,
-- MelloUIChatView, over the game's chat -- so the set's frame stands round that window too: on a frame of its own over
-- the window's parts, as MelloUI's rims stand (MelloUI.Rims), never written into the view's code. Made when the view is
-- there, laid with the rails. The user, with a picture: "You forgot to skin the Whisper Window" -- MelloUI_Chat's
-- whisper window, MelloUIWhispers, the same way: made when it is built (its bus 'whisperwindow'); a child of the
-- window, so it shows, hides and slides out with it)
SetFrame.OWN = { "MelloUIChatView", "MelloUIWhispers" }

-- the window by its name, its set frame made the first time; nil while the window is not built
function SetFrame.Own(name)
	local frame = rawget(_G, name)
	if not (frame and Kit.Sets) then
		return nil
	end
	if not SetFrame.list[frame] then
		local holder = CreateFrame("Frame", nil, frame)
		holder:SetAllPoints(frame)
		holder:EnableMouse(false)
		holder:SetFrameLevel(frame:GetFrameLevel() + 60)
		SetFrame.list[frame] = { window = Kit.Sets.Window(holder, "OVERLAY", 7), rect = frame, view = true }
	end
	return frame
end

-- (2.1.117; the user's pick HUD A of docs/plans/hud-trade-oldschool.md, 2026-12-07: "I like the A Version of Chat,
-- HUD, and Objective Tracker, however ... no chrimson Cloth on chat and Quest Tracker"; of its sketch: "dont place the
-- channel names on top, we have them on the left side of the chat"; then, the same day: "And i want those concepts to
-- be like that in the game", and of a frame rebuilt from small pieces: "you keep insisting on Recreating the Artwork
-- Chat GPT Creates instead of just using the thing that he made for you") MelloUI's Chat View in ChatGPT's painted
-- frame (Kit.BookChat, KitBookChat.lua: the painting itself, its caps and junctions whole) in the frame set's place:
-- the stone band under the rail of tabs (a tab's middle on the band's, the inner rim on the rail's divider -- the
-- band wider with the rail unfolded) and under the button row, the page between -- the parchment page while the
-- chat's Parchment is on, the dark one without. On the view's own frame, in its BORDER layer: under every part of the
-- view, over its fill and its parchment. At Border Opacity. Laid with the rails, at the view's size change (a watcher
-- of our own, as the rims') and after its LayFrame (the rail folded, the skin followed). The view's own lines stand
-- down meanwhile, the line you type in and the lines' foot take the page's room (View.SetFramed).
local BookChat = { IN = 3 }   -- (units: the page's top and right edge in from the view's edge)
-- (units, as the concept has them: the line you type in from the page's side and over its lower edge, the lines' foot
-- over that edge)
BookChat.BOX = { side = 7, foot = 7, lines = 8 }

-- the Chat View (MelloUI_Chat) while it is loaded
function BookChat.View()
	local View = MelloUI.ChatView
	return type(View) == "table" and View or nil
end

function BookChat.On()
	local BH = Kit.BookHud
	local View = BookChat.View()
	return active and type(BH) == "table" and BH.On() and Kit.BookChat ~= nil and View ~= nil and not View.topLaid
end

-- (the user in the game, 2026-12-07: "And the buttons on the chat need a new look"; 2026-12-08: "dont ever use icons
-- that are not generated by ChatGPT") the view's round buttons WHOLE as ChatGPT painted them in the concept (ring, face
-- and glyph one picture: Kit:BookCoin's `whole`, Media/Chat/parts.tga) while it wears the frame, by the button's glyph:
-- a rail tab's, a row button's (the channel letters in their painted colours), Copy Chat's. A glyph with no painting
-- keeps the coin under its own glyph. Walked when the frame comes or goes, and when the view's skin is laid again
-- (View.Rims: a rim made by the switch); a tab made later takes it as it gets its rim (View.KitRim)
BookChat.TAB = { chat_general = "b_chat_tab_general", chat_combat = "b_chat_tab_combat", chat_loot = "b_chat_tab_loot",
	chan_guild = "b_chat_tab_guild", chat_whispers = "b_chat_tab_whisper", chat_channels = "b_chat_tab_hash" }
BookChat.ROW = { chan_say = "b_chat_row_s", chan_party = "b_chat_row_p", chan_raid = "b_chat_row_r",
	chan_instance = "b_chat_row_i", chan_guild = "b_chat_row_g", chan_yell = "b_chat_row_y",
	chan_whisper = "b_chat_row_w", chan_emote = "b_chat_row_e", chat_channels = "b_chat_row_hash",
	chat_friends = "b_chat_row_people", chat_history = "b_chat_row_chart", chat_settings = "b_chat_row_gear",
	copy = "b_chat_copy" }

-- a count on a button's rim (View.SetCount's dark disc): the concept's red badge in its brass rim, or the view's again
function BookChat.Badge(b, on)
	local disc, holder = b.countDisc, b.countFrame
	if not (disc and holder) or (BookChat.badged[disc] or false) == on then
		return
	end
	BookChat.badged[disc] = on or nil
	local BH = Kit.BookHud
	disc:ClearAllPoints()
	if on and BH.Piece("icon_b_chat_badge") then
		local side = BH.ButtonSide((BH.Size("icon_b_chat_badge")))
		disc:SetPoint("CENTER", holder, "CENTER", 0, 0)
		disc:SetSize(side, side)
		disc:SetDrawLayer("ARTWORK", 1)   -- (a painting, not a shade: a layer under the number's)
		BH.Icon(disc, "b_chat_badge", side)
	else
		disc:SetDrawLayer("OVERLAY", 5)
		disc:SetAllPoints(holder)
		disc:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
		disc:SetTexCoord(0, 1, 0, 1)
		MelloUI.Widgets.Paint(disc, "innerPanel", "vertex", 0.95)
	end
end
BookChat.badged = setmetatable({}, { __mode = "k" })   -- [a count's disc] = true: the badge

function BookChat.Coin(b, on, map)
	if type(b) ~= "table" then
		return
	end
	local BH = Kit.BookHud
	local whole = on and map and map[b.glyphName] or nil
	if whole and not BH.Piece("icon_" .. whole) then
		whole = nil
	end
	Kit:BookCoin(b, on, whole, whole and (BH.Size("icon_" .. whole)) or nil)
	BookChat.Badge(b, on)
end

function BookChat.Coins(on, again)
	local View = BookChat.View()
	if not (View and Kit.BookCoin) or (BookChat.coinsOn == on and not again) then
		return
	end
	BookChat.coinsOn = on
	for _, b in ipairs(View.buttons or {}) do
		BookChat.Coin(b, on, BookChat.ROW)
	end
	for _, t in pairs(View.tabs or {}) do
		BookChat.Coin(t.button, on, BookChat.TAB)
	end
	if View.whisperTab then
		BookChat.Coin(View.whisperTab.button, on, BookChat.TAB)
	end
end

-- a button of the view's that got its rim after the walk: a rail's tab (its parent the rail), a row's button
function BookChat.Late(b)
	local View = BookChat.View()
	if not (BookChat.coinsOn and View and type(b) == "table" and b.GetParent) then
		return
	end
	local parent = b:GetParent()
	if parent == View.rail then
		BookChat.Coin(b, true, BookChat.TAB)
	elseif parent == View.frame or b.glyphName == "copy" then
		BookChat.Coin(b, true, BookChat.ROW)
	end
end

-- the fold handle on the inner rim: the concept's small brass plate with its arrow, pointing the way a click folds
-- (the painting points right: unfold), lit under the pointer
function BookChat.Fold(on)
	local View = BookChat.View()
	local fold = View and View.fold
	if not fold then
		return
	end
	local BH = Kit.BookHud
	local art = BookChat.foldArt
	if not on then
		if art then
			art:Hide()
			BookChat.foldLight:Hide()
		end
		return
	end
	if not art then
		art = fold:CreateTexture(nil, "ARTWORK", nil, 1)
		art:SetPoint("CENTER", fold, "CENTER", 0, 0)
		art:SetSize(BH.Size("chat_fold"))
		local light = fold:CreateTexture(nil, "ARTWORK", nil, 2)
		light:SetAllPoints(art)
		light:SetBlendMode("ADD")
		light:SetAlpha(0.5)
		light:Hide()
		BookChat.foldArt, BookChat.foldLight = art, light
		Perf.HookScript(fold, "OnEnter", Perf.Shared("OnEnter on the chat's fold handle (its painted plate lit)", function()
			BookChat.foldLight:SetShown(BookChat.foldArt:IsShown())
		end, "script"))
		Perf.HookScript(fold, "OnLeave", Perf.Shared("OnLeave on the chat's fold handle (its painted plate lit)", function()
			BookChat.foldLight:Hide()
		end, "script"))
	end
	local unfolded = View.RailW() > (View.RAIL_ICONS_W or 44)
	BH.Whole(art, "chat_fold", unfolded)
	BH.Whole(BookChat.foldLight, "chat_fold", unfolded)
	art:Show()
end

-- the line you type in on the concept's dark box in its brass line (cut in three, its ends whole), in the flat
-- field's place: laid as the box shows (nothing made for a window never typed in), put away with the frame
BookChat.boxes = setmetatable({}, { __mode = "k" })   -- [edit box] = its three regions
function BookChat.Box(edit)
	local g = BookChat.boxes[edit]
	local rep = repOf[edit]
	if BookChat.laid then
		local BH = Kit.BookHud
		if not g then
			g = BH.NewThree(edit, "BACKGROUND", 1)
			BookChat.boxes[edit] = g
		end
		local _, h = BH.Size("chat_input")
		BH.LayThree(g, "chat_input", edit, h)
		BH.ShowThree(g, true)
		if rep then
			rep:SetShown(false)
		end
	elseif g and g[1]:IsShown() then
		Kit.BookHud.ShowThree(g, false)
		if rep and active then
			rep:SetShown(true)
		end
	end
end
BookChat.BoxShown = Perf.Shared("OnShow on a chat edit box (the Book's box under it)", BookChat.Box, "script")

function BookChat.Boxes()
	for edit in pairs(BookChat.boxes) do
		BookChat.Box(edit)
	end
	-- (a line being typed in while the frame comes)
	local View = BookChat.View()
	local box = BookChat.laid and View and View.on and rawget(_G, "ChatFrame1EditBox")
	if box and box:IsShown() then
		BookChat.Box(box)
	end
end

-- the frame away, the view's own lines and buttons back
--------------------------------------------------------------------------------
-- (2.1.117; the user, 2026-12-08, of the chat in the Book's frame still in the round default face: "what is this
-- font that you are using? didnt chatGPT already decide on which font you are going to use on the chat and melloui
-- whisper window?") The Design Standard's chat type while the Book's frame is laid (docs/DESIGN-STANDARD.md, "Chat
-- and speech bubbles": Noto Sans -- lines Regular, a speaker's name SemiBold, a count Bold; a window's title Cinzel):
--   * the chat's face itself is the standard's ChatText face, handed to the Fonts module (M:SetChatStandard: the
--     chat's windows, its font objects and its edit boxes take it, at the player's own chat size);
--   * every text of the Chat View and the whisper window asks its role here (View.SetTyped -> BookChat.Role): the
--     role's face, its size as a share of the chat text's (the player's chat size still sizes it all).
-- A chat face of the player's own choosing (Look > Fonts) wins: Fonts' ChatStandardOn says no and every text is as
-- the chat's font has it. Names of ours beside the standard's roles (BookChat.OWN: the role whose face it takes, its
-- size -- none: the size its font object gives it): a round channel button's letter, a person in the whisper
-- window's list, the open talk's name, the reply line's hint.
-- ChatGPT's ruling on the list (2026-12-08, asked with it): lines Noto Sans Regular 14, a speaker SemiBold 14, a
-- channel tag Regular 12, a time Regular 11, the rail's tab names SemiBold 12 ("12 instead of 10"), the line typed
-- Regular 14, its channel SemiBold 13, a count Bold 10, a round channel button's letter Bold 14; the whisper window:
-- its title Cinzel SemiBold 16, the open talk's name Alegreya Bold 18 ("preserves the serif heading hierarchy of the
-- approved concept"), a name in the list SemiBold 13, the last line and the level line Regular 12, times Regular 11,
-- a bubble's text and the reply as the chat's; "Existing explicit player font and size choices still take
-- precedence". (The reply's hint leans, as the concept draws it and every hint does: the user's rule.)
--------------------------------------------------------------------------------
BookChat.OWN = { ChatButtonLetter = { "ChatUnreadCount", 14 }, ChatListName = { "ChatPlayerName", 13 },
	ChatTalkName = { "DialogueSpeaker", 18 }, ChatTabLabel = { "ChatTabLabel", 12 },
	ChatReplyHint = { "HintText", 12 } }

function BookChat.Role(role)
	local Design = MelloUI.Design
	if not (BookChat.typed and Design and Design:Ready()) then
		return nil
	end
	local fonts = MelloUI:GetModule("Fonts")
	if not (fonts and fonts.ChatStandardOn and fonts:ChatStandardOn()) then
		return nil
	end
	local own = BookChat.OWN[role]
	local face, size = Design:Role(own and own[1] or role)
	if not face then
		return nil
	end
	if own then
		size = own[2]
	end
	if not BookChat.base then
		local _, base = Design:Role("ChatText")
		BookChat.base = base or 14
	end
	return face, size and size / BookChat.base or nil, size
end

-- the standard's chat face to the Fonts module and its roles to the view (on), or both taken back
function BookChat.Typed(on)
	local Design = MelloUI.Design
	on = (on and Design and Design:Ready()) and true or false
	if (BookChat.typed or false) == on then
		return
	end
	BookChat.typed = on
	local fonts = MelloUI:GetModule("Fonts")
	if fonts and fonts.SetChatStandard then
		fonts:SetChatStandard(on and (Design:Role("ChatText")) or nil)
	end
	local View = BookChat.View()
	if View and View.SetTyped then
		View.SetTyped(on and BookChat.Role or nil)
	end
end

function BookChat.Off()
	local View = BookChat.View()
	if BookChat.frame then
		BookChat.frame:Hide()
	end
	local was = BookChat.laid
	BookChat.laid = false
	BookChat.Typed(false)
	if View and View.SetFramed then
		View.SetFramed(false)
	end
	BookChat.Coins(false)
	if was then
		BookChat.Fold(false)
		BookChat.Boxes()
	end
	BookChat.Whisper.Off()   -- (its whisper window's frame goes with it)
	return false
end

-- the painted frame round the view (or put away); true while it wears it
function BookChat.Lay()
	local View = BookChat.View()
	local frame = View and View.frame
	if not frame or BookChat.laying then
		return BookChat.laid or false
	end
	if not BookChat.On() then
		return BookChat.Off()
	end
	local BH, BC = Kit.BookHud, Kit.BookChat
	if not BookChat.frame then
		BookChat.frame = BC.Frame(frame, "BORDER", 1)
		BookChat.o, BookChat.pad = {}, {}
		-- (the view is MelloUI's own frame: its size change hooked, no frame or script of ours)
		Perf.HookScript(frame, "OnSizeChanged", Perf.Shared("OnSizeChanged of the chat view (its Book frame laid again)",
			BookChat.Lay, "script"))
		hooksecurefunc(View, "LayFrame", BookChat.Lay)
		-- (the view's own functions: a new tab's rim, the skin's rims laid again, a count first shown)
		Perf.hooksecurefunc(View, "KitRim", BookChat.Late)
		Perf.hooksecurefunc(View, "Rims", function()
			if BookChat.coinsOn then
				BookChat.Coins(true, true)
			end
		end)
		Perf.hooksecurefunc(View, "SetCount", function(b)
			if BookChat.coinsOn and type(b) == "table" then
				BookChat.Badge(b, true)
			end
		end)
		-- (the chat's Parchment switched: the other page)
		MelloUI:On("parchment", function(area)
			if area == "chat" and BookChat.laid then
				BookChat.Lay()
			end
		end, "ChatPanel Book frame")
	end
	BookChat.laying = true
	local row = View.ROW_H or 34
	local o = BookChat.o
	o.tabX, o.rowY, o.inset = View.TAB_X or 22, row / 2, BookChat.IN
	o.gap = View.RailW() - (View.RAIL_ICONS_W or 44)
	local m = BookChat.frame:Chat(frame, Kit:ParchmentOn("chat") and "page" or "dark", o)
	BookChat.frame:SetAlpha(Border.Alpha())
	BookChat.laid = true
	if m and View.SetFramed then
		-- the line you type in on the page: its box BOX.side in from the page's sides and BOX.foot over its lower edge
		-- (the box's art stands on the edit box's middle), the lines' foot BOX.lines over that edge
		local B = BookChat.BOX
		local _, art = BH.Size("chat_input")
		local edit = rawget(_G, "ChatFrame1EditBox")
		local high = edit and MelloUI.Safe.Number(edit:GetHeight()) or 32
		local pad = BookChat.pad
		pad.boxL = m.paperL - View.RailW() + B.side
		pad.boxR = m.paperR + B.side + 1.5
		pad.boxB = m.paperB + B.foot - (high - art) / 2 - row
		pad.foot = m.paperB + B.lines - (row + 10)
		pad.fold = true
		pad.bar = m.paperR + 1   -- (the lines' bar on the page, clear of its edge)
		pad.outL, pad.outT, pad.outR, pad.outB = m.outL, m.outT, m.outR, m.outB
		View.SetFramed(true, pad)
	end
	BookChat.Coins(true)
	BookChat.Fold(true)
	BookChat.Boxes()
	BookChat.Typed(true)
	BookChat.laying = false
	-- (its whisper window stands on this frame: laid again when the frame's top is another -- the other page's)
	if m and BookChat.Whisper.top ~= m.outT then
		BookChat.Whisper.Lay()
	end
	return true
end

--------------------------------------------------------------------------------
-- (2.1.117; the user, 2026-12-08: "continue with chat and melloui whisper window") MelloUI's whisper window
-- (MelloUI_Chat/ChatWhispers.lua: MelloUIWhispers, the drawer over the Chat View) as ChatGPT's concept has it, while
-- the view wears the Book's frame: the painted whisper frame round it (Kit.BookChat's Whisper: the stone header band
-- under the title, the dark body under the people and the talk), as wide as the chat's frame and standing on it; the
-- header's medallion before the title and the concept's round close; the chosen person on the concept's plate, each
-- one's class picture in its brass ring, an unread count on the red badge (BookChat.Badge); the person's name in the
-- title face, a person's five actions whole as painted; the talk in the concept's bubbles (theirs brown, yours red),
-- their small picture in a ring; the answer on the concept's box; the brass divider and the header's hairline. Dark
-- whatever the chat's paper (the window's own provision: WV.SetFramed). Every part is made at the window's first lay
-- in this look, laid after the window's own lays (post-hooks of its Restyle, Head, LayList and LayTalk) and put away
-- with the frame.
--------------------------------------------------------------------------------
BookChat.Whisper = {
	-- (units, measured on the concept: the medallion's middle and the title's left from the left rail's inner edge, the
	-- close button's middle from the right one's; an action's middle from the right rail, and from one to the next)
	MEDAL_X = 20, TITLE_X = 39.5, CLOSE_X = 14, ACT_X = 13.5, ACT_STEP = 25.8,
	HEAD = 45,        -- the person's header as tall as drawn (the window's own: 40)
	TITLE = 16, NAME = 18,   -- the title's and the person's name's size as drawn (the title face's sliders still scale them)
	HOLE = 20,        -- a class picture inside its ring: the ring's opening and a little under its band
	FACE_RING = 20,   -- the ring round their small picture by a bubble
	BOX = { left = 7, right = 2.5, foot = 3 },   -- the answer's box: from the divider, the right rail, the lower one
	bubbles = setmetatable({}, { __mode = "k" }),   -- [a bubble of the window] = { nine, ring }
}

-- the whisper window while it is built (MelloUI_Chat's, with its frame provision)
function BookChat.Whisper.Window()
	local View = BookChat.View()
	local WV = View and View.Whispers
	if type(WV) == "table" and WV.frame and WV.SetFramed and WV.GEO then
		return WV, WV.frame
	end
	return nil
end

-- a title-face text of the window at the concept's size (`size`), or back at its own (nil): the size the kit keeps
-- for it (Kit.fontSavedOf), so the title face's own sliders go on scaling it
function BookChat.Whisper.Size(fs, size)
	local BW = BookChat.Whisper
	BW.sizes = BW.sizes or {}
	Kit:TitleFont(fs, true)
	local saved = Kit.fontSavedOf and Kit.fontSavedOf[fs]
	if not saved then
		return
	end
	BW.sizes[fs] = BW.sizes[fs] or saved[2]
	saved[2] = size or BW.sizes[fs]
	Kit:TitleFont(fs, true)
end

-- A title-face text of the window at the concept's size: in its role's face (the Design Standard's: the title
-- Cinzel, the open talk's name Noto Sans) while the standard types the chat -- the kit's title face let go of it --
-- and in the kit's title face (BW.Size) while the player's own chat face is in force. `object`: the font object the
-- window made it from (what it goes back to before the title face takes it again).
function BookChat.Whisper.Text(fs, role, size, object)
	local BW = BookChat.Whisper
	BW.roled = BW.roled or {}
	local face = BookChat.Role(role)
	if face then
		if not BW.roled[fs] then
			BW.roled[fs] = true
			if Kit.fontSavedOf and Kit.fontSavedOf[fs] then
				BW.Size(fs, nil)
				Kit:TitleFont(fs, false)
			end
		end
		MelloUI:SetFace(fs, face, size, "")
		return
	end
	BW.Unrole(fs, object)
	BW.Size(fs, size)
end

function BookChat.Whisper.Unrole(fs, object)
	local BW = BookChat.Whisper
	if BW.roled and BW.roled[fs] then
		BW.roled[fs] = nil
		fs:SetFontObject(object)
	end
end

-- the title and the open talk's name (the window's fonts changed, a lay)
function BookChat.Whisper.Texts()
	local BW = BookChat.Whisper
	local WV = BW.laid and BW.Window()
	if not WV then
		return
	end
	BW.Text(WV.title, "SmallWindowTitle", BW.TITLE, "MelloUIFont_GameFontNormal")
	BW.Text(WV.name, "ChatTalkName", BW.NAME, "MelloUIFont_GameFontNormalLarge")
end

-- the answer box's own iron field under the concept's box: put out again after the field's own look
function BookChat.Whisper.Field()
	local BW = BookChat.Whisper
	local WV = BW.laid and BW.Window()
	local field = WV and WV.box and WV.box.melloField
	if field then
		MelloUI.Widgets.FlatShown(field, false)
	end
end

-- the close button: the concept's one over the Book's, lit under the pointer
function BookChat.Whisper.Close()
	local BW = BookChat.Whisper
	local WV = BW.laid and BW.Window()
	if WV then
		WV.close.melloPlate:SetAlpha(0)
		BW.closeLight:SetShown(WV.close:IsMouseOver())
	end
end

-- a person's class picture in the concept's ring (the ring over the picture, the kit's rim put out)
function BookChat.Whisper.Face(face, on)
	local BW = BookChat.Whisper
	if type(face) ~= "table" or not face.kitRim then
		return
	end
	Kit:BookCoin(face, on, "b_chat_ring", (Kit.BookHud.Size("icon_b_chat_ring")), true)
	if on and face.icon then
		face.icon:ClearAllPoints()
		face.icon:SetPoint("CENTER", face, "CENTER", 0, 0)
		face.icon:SetSize(BW.HOLE, BW.HOLE)
	end
end

-- the people: every shown one's ring, the chosen one's plate
function BookChat.Whisper.List()
	local BW = BookChat.Whisper
	local WV = BW.laid and BW.Window()
	if not WV then
		return
	end
	local chosen = nil
	for _, row in ipairs(WV.rows) do
		if row:IsShown() then
			BW.Face(row.face, true)
			if row.conv ~= nil and row.conv == WV.current then
				chosen = row
			end
		end
	end
	if chosen then
		BW.plate:Lay(chosen, "chat_plate")
	end
	BW.plate:SetShown(chosen ~= nil)
end

-- the talk: each shown bubble on the concept's (yours red, theirs brown), their small picture in a ring
function BookChat.Whisper.Talk()
	local BW = BookChat.Whisper
	local WV = BW.laid and BW.Window()
	if not WV then
		return
	end
	local BH, BC = Kit.BookHud, Kit.BookChat
	for _, b in ipairs(WV.bubbles) do
		local e = BW.bubbles[b]
		local shown = b.text:IsShown()
		if shown and not e then
			e = { nine = BC.Nine(WV.talk, "BACKGROUND", 2), ring = WV.talk:CreateTexture(nil, "ARTWORK", nil, 1) }
			local side = BH.ButtonSide(BW.FACE_RING)
			e.ring:SetSize(side, side)
			e.ring:SetPoint("CENTER", b.face, "CENTER", 0, 0)
			BH.Icon(e.ring, "b_chat_ring", side)
			BW.bubbles[b] = e
		end
		if e then
			if shown then
				e.nine:Lay(b.ground, b.mine and "chat_bubble_me" or "chat_bubble_them")
			end
			e.nine:SetShown(shown)
			e.ring:SetShown(shown and b.face:IsShown())
		end
	end
end

-- the person's header: the five actions whole as painted, on the concept's places from the right rail
function BookChat.Whisper.Head()
	local BW = BookChat.Whisper
	local WV = BW.laid and BW.Window()
	local Chat = MelloUI:GetModule("Chat")
	local list = Chat and Chat.Whisper and Chat.Whisper.ACTIONS
	local acts = WV and WV.shim and WV.shim.actions
	if not (acts and list) then
		return
	end
	local across = Kit.BookHud.Size("icon_b_chat_act_copy")
	local x = -(BW.m.railR + BW.ACT_X) + WV.GEO.button / 2   -- (a button's right edge: its middle on its place)
	for i = #list, 1, -1 do
		local id = list[i]
		local b = acts[id]
		if b then
			Kit:BookCoin(b, true, "b_chat_act_" .. id, across)
			if b.wanted then
				b:ClearAllPoints()
				b:SetPoint("RIGHT", WV.head, "RIGHT", x, 0)
				x = x - BW.ACT_STEP
			end
		end
	end
end

-- the parts, made once on the window
function BookChat.Whisper.Make(WV, f)
	local BW = BookChat.Whisper
	local BH, BC = Kit.BookHud, Kit.BookChat
	BW.frame = BC.Frame(f, "BORDER", 1)
	BW.o = {}
	BW.medal = f:CreateTexture(nil, "ARTWORK", nil, 1)
	BW.divider = f:CreateTexture(nil, "ARTWORK", nil, 1)
	BC.Upright(BW.divider, "chat_divider")
	BW.hair = f:CreateTexture(nil, "ARTWORK", nil, 1)
	BH.Whole(BW.hair, "chat_hair")
	BW.box = BH.NewThree(f, "ARTWORK", 1)
	local close = WV.close
	BW.closeArt = close:CreateTexture(nil, "OVERLAY", nil, 1)
	BW.closeArt:SetPoint("CENTER", close, "CENTER", 0, 0)
	BW.closeLight = close:CreateTexture(nil, "OVERLAY", nil, 2)
	BW.closeLight:SetAllPoints(BW.closeArt)
	BW.closeLight:SetBlendMode("ADD")
	BW.closeLight:Hide()
	-- (the chosen person's plate: on a frame of the list's, under its rows, cut at the list's edge as they are)
	local host = CreateFrame("Frame", nil, WV.list)
	host:SetAllPoints(WV.list)
	host:SetFrameLevel(WV.list:GetFrameLevel())
	host:EnableMouse(false)
	BW.plate = BC.Nine(host, "BACKGROUND", 1)
	BW.plate:SetShown(false)
	local look = Perf.Shared("a state of the whisper window's close button (the concept's one over it)", BW.Close,
		"script")
	for _, script in ipairs({ "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp" }) do
		Perf.HookScript(close, script, look)
	end
	local field = Perf.Shared("focus on the whisper window's answer box (the concept's box under it)", BW.Field,
		"script")
	for _, script in ipairs({ "OnEditFocusGained", "OnEditFocusLost", "OnShow" }) do
		Perf.HookScript(WV.box, script, field)
	end
	-- (the window is MelloUI's own: its size change and its own lays hooked, no frame or script of ours on it)
	Perf.HookScript(f, "OnSizeChanged", Perf.Shared("OnSizeChanged of the whisper window (its Book frame laid again)",
		BW.Lay, "script"))
	Perf.hooksecurefunc(WV, "Restyle", BW.Lay)
	Perf.hooksecurefunc(WV, "LayList", BW.List)
	Perf.hooksecurefunc(WV, "LayTalk", BW.Talk)
	Perf.hooksecurefunc(WV, "Head", BW.Head)
	Perf.hooksecurefunc(WV, "Fonts", BW.Texts)
end

-- the window's fixed parts on the frame's measures `m`
function BookChat.Whisper.Parts(WV, f, m)
	local BW = BookChat.Whisper
	local BH, G = Kit.BookHud, WV.GEO
	local mid = -G.title / 2
	local side = BH.ButtonSide((BH.Size("icon_b_chat_medal")))
	BW.medal:ClearAllPoints()
	BW.medal:SetPoint("CENTER", f, "TOPLEFT", m.railL + BW.MEDAL_X, mid)
	BW.medal:SetSize(side, side)
	BH.Icon(BW.medal, "b_chat_medal", side)
	BW.medal:Show()
	WV.title:ClearAllPoints()
	WV.title:SetPoint("LEFT", f, "TOPLEFT", m.railL + BW.TITLE_X, mid)
	BW.Text(WV.title, "SmallWindowTitle", BW.TITLE, "MelloUIFont_GameFontNormal")
	local close = WV.close
	close:ClearAllPoints()
	close:SetPoint("CENTER", f, "TOPRIGHT", -(m.railR + BW.CLOSE_X), mid)
	side = BH.ButtonSide((BH.Size("icon_b_chat_close")))
	BW.closeArt:SetSize(side, side)
	BH.Icon(BW.closeArt, "b_chat_close", side)
	BH.Icon(BW.closeLight, "b_chat_close", side)
	BW.closeLight:SetAlpha(0.5)   -- (BH.Icon leaves a texture whole)
	BW.closeArt:Show()
	BW.Close()
	-- the people from the left rail to the divider, under the header's line
	local _, wide = BH.Size("chat_divider")
	WV.list:ClearAllPoints()
	WV.list:SetPoint("TOPLEFT", f, "TOPLEFT", m.railL, -(m.body + 0.5))
	WV.list:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", G.list + 2 - wide / 2, 1)
	BW.divider:ClearAllPoints()
	BW.divider:SetPoint("TOP", f, "TOPLEFT", G.list + 2, -m.line)
	BW.divider:SetPoint("BOTTOM", f, "BOTTOMLEFT", G.list + 2, 0)
	BW.divider:SetWidth(wide)
	BW.divider:Show()
	-- the person's header, its hairline, the name in the title face
	local _, thin = BH.Size("chat_hair")
	WV.head:SetHeight(BW.HEAD)
	BW.hair:ClearAllPoints()
	BW.hair:SetPoint("TOPLEFT", WV.head, "BOTTOMLEFT", 6, 0)
	BW.hair:SetPoint("TOPRIGHT", WV.head, "BOTTOMRIGHT", -(m.railR + 3), 0)
	BW.hair:SetHeight(thin)
	BW.hair:Show()
	BW.Text(WV.name, "ChatTalkName", BW.NAME, "MelloUIFont_GameFontNormalLarge")
	-- the answer on the concept's box
	local B = BW.BOX
	local _, high = BH.Size("chat_reply")
	WV.box:ClearAllPoints()
	WV.box:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", G.list + 2 + B.left, B.foot)
	WV.box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(m.railR + B.right), B.foot)
	BH.LayThree(BW.box, "chat_reply", WV.box, high)
	BH.ShowThree(BW.box, true)
	BW.Field()
end

-- the frame and every part away, the window's own look back
function BookChat.Whisper.Off()
	local BW = BookChat.Whisper
	if not BW.laid then
		return false
	end
	BW.laid, BW.top = false, nil
	BW.frame:Hide()
	BW.medal:Hide()
	BW.divider:Hide()
	BW.hair:Hide()
	BW.closeArt:Hide()
	BW.closeLight:Hide()
	BW.plate:SetShown(false)
	Kit.BookHud.ShowThree(BW.box, false)
	for _, e in pairs(BW.bubbles) do
		e.nine:SetShown(false)
		e.ring:Hide()
	end
	local WV, f = BW.Window()
	if WV then
		local G = WV.GEO
		WV.close.melloPlate:SetAlpha(1)
		WV.head:SetHeight(G.head)
		BW.Unrole(WV.title, "MelloUIFont_GameFontNormal")
		BW.Size(WV.title, nil)       -- (the window gave it the title face itself)
		BW.Unrole(WV.name, "MelloUIFont_GameFontNormalLarge")
		BW.Size(WV.name, nil)
		Kit:TitleFont(WV.name, false)
		WV.box:ClearAllPoints()
		WV.box:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", G.boxL, G.boxB)
		WV.box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -G.boxR, G.boxB)
		if WV.box.melloField then
			MelloUI.Widgets.FlatShown(WV.box.melloField, true)
		end
		for _, row in ipairs(WV.rows) do
			Kit:BookCoin(row.face, false)
		end
		for _, b in pairs(WV.shim.actions or {}) do
			Kit:BookCoin(b, false)
		end
		-- (the window's own lay again: its title, close, people and header on their places, its lines and grounds back)
		WV.SetFramed(false)
	end
	return false
end

-- the painted frame round the whisper window (or put away); true while it wears it
function BookChat.Whisper.Lay()
	local BW = BookChat.Whisper
	local WV, f = BW.Window()
	if not f or BW.laying then
		return BW.laid or false
	end
	if not (BookChat.laid and BookChat.frame and BookChat.frame.laid) then
		return BW.Off()
	end
	if not BW.frame then
		BW.Make(WV, f)
	end
	BW.laying = true
	local cm, o = BookChat.frame.m, BW.o
	-- (as wide as the chat's frame under it: its rails over the chat's)
	o.titleY, o.inset, o.outL, o.outR = WV.GEO.title / 2, 0, cm.outL, cm.outR
	local m = BW.frame:Whisper(f, o)
	if not m then
		BW.laying = false   -- (no size yet -- built, not opened: laid at its size change)
		return BW.laid or false
	end
	BW.frame:SetAlpha(Border.Alpha())
	BW.laid, BW.m, BW.top = true, m, cm.outT
	-- (the window stands on the chat's frame: its lower rail on the chat's upper one; the drawer's room for the frame)
	WV.SetFramed(true, cm.outT + m.outB - 2, math.max(m.outL, m.outR, m.outT) + 2, m.outB)
	BW.Parts(WV, f, m)
	BW.laying = false
	if WV.open then
		BW.Head()
		BW.List()
		BW.Talk()
	end
	return true
end

function SetFrame.Lay(frame)
	local e = SetFrame.list[frame]
	if not e then
		return false
	end
	local View = BookChat.View()
	-- (2.1.117: the Book's frame in its place, BookChat -- round the view, and round its whisper window)
	if View and BookChat.On() and (frame == View.frame or (View.Whispers and frame == View.Whispers.frame)) then
		e.window:Hide()
		return false
	end
	if SetFrame.On() then
		return e.window:Lay(Kit.Sets.Data(), e.rect, SetFrame.RAIL)
	end
	e.window:Hide()
	return false
end

-- one rail (and its shade, once made)
function Border.Lay(frame, rep, a)
	a = a or Border.Alpha()
	local set = SetFrame.Lay(frame)
	local pieces = rep.skin and rep.skin.all
	for i = 1, pieces and #pieces or 0 do
		pieces[i]:SetAlpha(set and 0 or a)
	end
	local e = SetFrame.list[frame]
	if e then
		e.window.t:SetAlpha(a)
	end
	local el = shade.made[frame]
	local host = el and el.Host and el:Host()
	if host then
		host:SetAlpha(a)
	end
end

function Border.Add(frame, rep)
	Border.rails[frame] = rep
	Border.Lay(frame, rep)
end

function Border.LayAll()
	local a = Border.Alpha()
	for frame, rep in pairs(Border.rails) do
		Border.Lay(frame, rep, a)
	end
	-- (2.1.58) MelloUI's own chat windows (the Chat View, the whisper window) in the set's frame too, at Border Opacity
	for _, name in ipairs(SetFrame.OWN) do
		local frame = SetFrame.Own(name)
		if frame then
			SetFrame.Lay(frame)
			SetFrame.list[frame].window.t:SetAlpha(a)
		end
	end
	BookChat.Lay()   -- (2.1.117: the Chat View in the Book's frame)
	BookChat.Whisper.Lay()   -- (and its whisper window, once built)
end

-- A bordered frame: the single rail (CH1) on the background's rect in place
-- of the eight border pieces, in the chat frame's own BORDER layer.
local function SkinBordered(frame, prefix, cf)
	local background = _G[prefix .. "Background"]
	local corner = _G[prefix .. "TopLeftTexture"]
	if not (background and corner) or repOf[corner] ~= nil then
		return
	end
	local others = {}
	for i = 2, #BORDER_PIECES do
		others[#others + 1] = _G[prefix .. BORDER_PIECES[i]]
	end
	local rep = Replace(corner, { as = "ChatFrameBorder", rect = frame == cf and BackdropRect(cf, background) or background, parent = frame, alsoFade = others })
	repOf[corner] = rep or false
	if rep and frame == cf and Kit.Sets then
		SetFrame.list[frame] = { window = Kit.Sets.Window(frame, "BORDER", 1), rect = BackdropRect(cf, background) }
	end
	if rep then
		Border.Add(frame, rep)
	end
	if rep and Kit.RegisterShell and frame == cf then
		-- its rail on the kit's list of dressed windows: the rail Edit Layout
		-- lights while the chat is dragged, and its shade (a chat window has
		-- no header: its plate in Edit Layout covers the whole window)
		Kit:RegisterShell(frame, { outer = rep })
	end
	-- the window's rail on its outline (the button column's: SkinChatFrame)
	if rep and frame == cf then
		shade.anchor[cf], shade.rail[cf] = BackdropRect(cf, background), rep
		ShadeLater(cf, rep)
	end
	return rep
end

-- A chat tab (ChatTabTemplate: the plain set at BACKGROUND, the active set
-- at BORDER shown by FCFTab_UpdateColors, highlights at HIGHLIGHT; the art
-- bottom-anchored in the 32 px tab, the text 5 px under its centre) on TB6:
-- the plain card on the art's rows, the lit card while the active set
-- shows, the text held centred on the card.
local TAB_TOP_INSET = 8

-- A chat window's tab in front of the window's backdrop: the backdrop now
-- reaches up past the window's top (BackdropRect) and its top rail and stone
-- drew over the tabs' feet (user, 2026-09-23: "adjust the tabs on the top to
-- be infront of the background"). A higher frame level did not hold: the chat
-- windows are top-level frames, and a click lifts the window over its tabs
-- inside the client, past any hook ("didnt work", the same day). So the tab
-- goes one STRATA above its window -- nothing on the window's strata can
-- then come over it -- and is put back there whenever something sets its
-- strata or level again. Neither is protected state: the game's tab code is
-- left to itself.
local STRATA_ORDER = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local STRATA = {}
for i, name in ipairs(STRATA_ORDER) do
	STRATA[name] = i
end
local tabsInFront = setmetatable({}, { __mode = "k" })
local raisingTab = false

-- The highest strata of any chat window: a docked window's tab (Loot, a new
-- window) sits on the DOCK's selected window, not over its own frame, which
-- can be a strata lower ("general and combat log work, but loot and any other
-- created window do not", user 2026-09-23) -- so every tab goes above them all.
local function ChatStrataTop()
	local top = 0
	for _, owner in pairs(tabsInFront) do
		local ok, strata = pcall(owner.GetFrameStrata, owner)
		if ok and STRATA[strata] and STRATA[strata] > top then
			top = STRATA[strata]
		end
	end
	local dock = GENERAL_CHAT_DOCK and GENERAL_CHAT_DOCK.primary
	if dock and dock.GetFrameStrata then
		local strata = dock:GetFrameStrata()
		if STRATA[strata] and STRATA[strata] > top then
			top = STRATA[strata]
		end
	end
	return top > 0 and top or 2
end

-- The tabs of docked windows past the first ones (Loot, a new window) are
-- children of the dock's SCROLL frame, the strip that scrolls tabs when there
-- are many; what a scroll frame holds is drawn with the scroll frame itself,
-- so their own strata did nothing (/chdump tabs: the scroll frame at LOW,
-- level 2, under the chat window's LOW 5 -- user, 2026-09-23). The scroll
-- frame goes above the chat windows with them; back with the reskin off.
local dockHooked = false

local function DockInFront(above)
	local strip = GENERAL_CHAT_DOCK and GENERAL_CHAT_DOCK.scrollFrame
	if not (strip and strip.SetFrameStrata) then
		return
	end
	if not dockHooked then
		dockHooked = true
		hooksecurefunc(strip, "SetFrameStrata", function()
			if active and not raisingTab then
				raisingTab = true
				pcall(strip.SetFrameStrata, strip, STRATA_ORDER[math.min(ChatStrataTop() + 1, #STRATA_ORDER)])
				raisingTab = false
			end
		end)
	end
	if strip:GetFrameStrata() ~= above then
		strip:SetFrameStrata(above)
	end
end

-- (one function for every tab: a closure made per call was garbage at each
-- show of a window or a tab)
local function RaiseTab(tab)
	local above = STRATA_ORDER[math.min(ChatStrataTop() + 1, #STRATA_ORDER)]
	if tab:GetFrameStrata() ~= above then
		tab:SetFrameStrata(above)
	end
	DockInFront(above)
end

local function TabInFront(tab, cf)
	if raisingTab or not (active and tab and cf) then
		return
	end
	raisingTab = true
	pcall(RaiseTab, tab)
	raisingTab = false
end

local function KeepTabInFront(tab, cf)
	if not (tab and cf) or tabsInFront[tab] then
		return
	end
	tabsInFront[tab] = cf
	-- a new window can raise the chat windows' top strata: every tab again
	for other, owner in pairs(tabsInFront) do
		if other ~= tab then
			TabInFront(other, owner)
		end
	end
	hooksecurefunc(tab, "SetFrameLevel", function(self) TabInFront(self, cf) end)
	hooksecurefunc(tab, "SetFrameStrata", function(self) TabInFront(self, cf) end)
	Perf.HookScript(tab, "OnShow", function(self) TabInFront(self, cf) end)
	Perf.HookScript(cf, "OnShow", function() TabInFront(tab, cf) end)
	TabInFront(tab, cf)
end

-- (`cf`: the window the tab stands on; nil for a minimized window's card,
-- standing alone)
local function SkinTab(tab, cf)
	if not (tab and tab.Left and tab.Middle and tab.Right) or repOf[tab] ~= nil then
		return
	end
	repOf[tab] = false
	local sizer = CreateFrame("Frame", nil, tab)
	sizer:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, -TAB_TOP_INSET)
	sizer:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 0)
	local plain = Replace(tab.Left, { as = "uiframe-tab-left", rect = sizer, parent = tab, button = tab,
		alsoFade = { tab.Middle, tab.Right, tab.HighlightLeft, tab.HighlightMiddle, tab.HighlightRight } })
	local open = nil
	if tab.ActiveLeft then
		open = Replace(tab.ActiveLeft, { as = "uiframe-activetab-left", rect = sizer, parent = tab,
			alsoFade = { tab.ActiveMiddle, tab.ActiveRight } })
	end
	repOf[tab] = plain or open or false
	if open then
		local function Follow()
			if active then
				open:SetShown(tab.ActiveLeft:IsShown())
			end
		end
		hooksecurefunc(tab.ActiveLeft, "Show", Follow)
		hooksecurefunc(tab.ActiveLeft, "Hide", Follow)
		local enable = open.onEnable
		open.onEnable = function(...)
			if enable then
				enable(...)
			end
			Follow()
		end
		Follow()
	end
	-- the text centred on the card (the game anchors it 5 px under the
	-- tab's centre, on its own art); re-applied after the game's SetPoint
	-- calls, only while a card is on
	local text = tab.Text or (tab.GetFontString and tab:GetFontString())
	if text and (plain or open) then
		local function Steady()
			if steadyingOf[tab] or not active then
				return
			end
			steadyingOf[tab] = true
			text:SetPoint("CENTER", sizer, "CENTER", 0, 0)
			steadyingOf[tab] = nil
		end
		hooksecurefunc(text, "SetPoint", Steady)
		local rep = plain or open
		local enable, disable = rep.onEnable, rep.onDisable
		rep.onEnable = function(...)
			if enable then
				enable(...)
			end
			Steady()
		end
		rep.onDisable = function(...)
			if disable then
				disable(...)
			end
			text:SetPoint("CENTER", tab, "CENTER", 0, -5)
		end
		Steady()
	end
	-- (the card is the Configurator's flat tab, 0.19.1: no shade)
end

-- A small icon button (menu, channel, voice, minimize, maximize): the cog
-- plate under the game's glyph.
local function SkinIconButton(button)
	if not (button and button.GetNormalTexture and button:GetNormalTexture()) or repOf[button] ~= nil then
		return
	end
	local normal = button:GetNormalTexture()
	if button.Icon then
		-- the channel button: its normal texture IS a plate (the round
		-- `chatframe-button-up` atlas) with the glyph on `Icon`; the plate is
		-- replaced by the cog on its rect, its pushed / highlight art faded
		repOf[button] = Replace(normal, { button = button,
			alsoFade = { button.GetPushedTexture and button:GetPushedTexture(), button.GetHighlightTexture and button:GetHighlightTexture() } }) or false
	else
		repOf[button] = Replace(normal, { as = "ChatIconButton", button = button, noFade = true }) or false
	end
end

-- The column's three game buttons (0.17.0; the user's pick C of
-- BuildData/output/chat_menu_sketch: "the game's own column, dressed"): the
-- chat menu, Channels and Friends in the whisper header's look -- the kit's
-- round rim (ChatColumnButton) on a rect of ours centred in the column, the
-- palette's inner-panel disc in its opening and our glyph on it (the rim's
-- icon: Kit:Slot fits it) -- over the game's button, which keeps every click,
-- menu and tooltip (the rim lights with the button's own hover and press).
-- The game's own art faded; the friends count raised over the disc. Each
-- follows its button's show and hide (regions and a frame of it).
local COLUMN_SIZE = 22
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- hidden: art of the game's that its animations bring back (the Friends
-- button's quick-join picture, its flash and count: the toast animations
-- set their alpha in the engine, past a fade -- user, 2026-10-04: "there are
-- two borders and backgrounds under the Social button", "remove the old
-- one"). The game never shows or hides them itself, so they are hidden while
-- ours shows and shown again with the game's look: one write each, no fight.
local function SkinColumnButton(button, art, glyph, fade, count, hidden)
	if not (button and art) or repOf[button] ~= nil then
		return
	end
	local W = MelloUI.Widgets
	local rect = CreateFrame("Frame", nil, button)
	rect:SetSize(COLUMN_SIZE, COLUMN_SIZE)
	rect:SetPoint("CENTER")
	rect:EnableMouse(false)
	local icon = button:CreateTexture(nil, "ARTWORK", nil, 2)
	W.Glyph(icon, glyph)
	W.Paint(icon, "text", "vertex")
	local disc = button:CreateTexture(nil, "ARTWORK", nil, 1)
	disc:SetTexture(ROUND_MASK)
	disc:SetAllPoints(icon)
	W.Paint(disc, "innerPanel", "vertex", 0.95)
	local layer, sub
	if count then
		layer, sub = count:GetDrawLayer()
	end
	local function Ours(on)
		icon:SetShown(on)
		disc:SetShown(on)
		if count then
			count:SetDrawLayer(on and "OVERLAY" or (layer or "BORDER"), on and 7 or (sub or 0))
		end
		for _, region in ipairs(hidden or {}) do
			region:SetShown(not on)
		end
	end
	Ours(false)
	local rep = Replace(art, { as = "ChatColumnButton", button = button, rect = rect, icon = icon, alsoFade = fade })
	repOf[button] = rep or false
	if not rep then
		return
	end
	local enable, disable = rep.onEnable, rep.onDisable
	rep.onEnable = function(...)
		if enable then
			enable(...)
		end
		Ours(true)
	end
	rep.onDisable = function(...)
		if disable then
			disable(...)
		end
		Ours(false)
	end
	Ours(active)
end

local function SkinEditBox(edit)
	if not edit or repOf[edit] ~= nil then
		return
	end
	local name = edit:GetName()
	local mid = name and _G[name .. "Mid"]
	if not mid then
		repOf[edit] = false
		return
	end
	-- the edit field: the flat one (0.19.1, the Configurator's search box
	-- look; no shade, as the Configurator's)
	repOf[edit] = Replace(mid, { as = "UI-ChatInputBorder-Mid2", rect = edit, parent = edit, edit = edit,
		alsoFade = { _G[name .. "Left"], _G[name .. "Right"], edit.focusLeft, edit.focusMid, edit.focusRight } }) or false
	-- (2.1.117: in the Chat View's painted frame the concept's box stands for the flat field, BookChat.Box)
	Perf.HookScript(edit, "OnShow", BookChat.BoxShown)
end

local chatSkinned = setmetatable({}, { __mode = "k" })   -- [chat frame] = true: dressed
local function SkinChatFrame(cf)
	if not cf or chatSkinned[cf] then
		return
	end
	chatSkinned[cf] = true
	local name = cf:GetName()
	SkinBordered(cf, name, cf)
	StoneBackground(cf, _G[name .. "Background"], cf)
	if cf.buttonFrame then
		local column = SkinBordered(cf.buttonFrame, name .. "ButtonFrame")
		StoneBackground(cf, _G[name .. "ButtonFrameBackground"], cf.buttonFrame)
		SkinIconButton(cf.buttonFrame.minimizeButton)
		NoFade(cf.buttonFrame)
		shade.Cut("column", cf.buttonFrame, cf, column, shade.ColumnOpen(cf))
	end
	SkinTab(_G[name .. "Tab"], cf)
	KeepTabInFront(_G[name .. "Tab"], cf)
	NoFade(_G[name .. "Tab"])
	SkinEditBox(cf.editBox)
	NoFade(cf.editBox)
	local toBottom = cf.ScrollToBottomButton
	if toBottom and toBottom.GetNormalTexture and toBottom:GetNormalTexture() and repOf[toBottom] == nil then
		repOf[toBottom] = Replace(toBottom:GetNormalTexture(), { as = "minimal-scrollbar-arrow-returntobottom", button = toBottom }) or false
	end
	Kit:SweepControls(cf, Replace, skin)
end

-- A minimized chat window (FloatingChatFrameMinimizedTemplate, made by
-- FCF_MinimizeFrame on the first minimize): the same card, its maximize
-- button on the cog plate.
local function SkinMinimized(cf)
	-- (rawget: the frame only exists once the game made it; a world whose
	-- globals answer every name must not hand a stand-in here)
	local min = cf and rawget(_G, cf:GetName() .. "Minimized")
	if not min or repOf[min] ~= nil then
		return
	end
	SkinTab(min)
	NoFade(min)
	SkinIconButton(_G[min:GetName() .. "MaximizeButton"])
end

-- Every chat window the game has: the whisper windows it opens on the fly are
-- ChatFrame11, 12, ... and listed only in CHAT_FRAMES. The hooks below ran
-- this for each new whisper window, but the loop stopped at NUM_CHAT_WINDOWS,
-- so a whisper tab never got the kit (user, 2026-09-23). Read only.
local function ChatFrames()
	local list = {}
	if type(CHAT_FRAMES) == "table" then
		for _, name in pairs(CHAT_FRAMES) do
			local cf = type(name) == "string" and _G[name]
			if cf then
				list[#list + 1] = cf
			end
		end
	end
	if #list == 0 then
		for i = 1, (NUM_CHAT_WINDOWS or 10) do
			list[#list + 1] = _G["ChatFrame" .. i]
		end
	end
	return list
end

local function SkinAll()
	for _, cf in ipairs(ChatFrames()) do
		SkinChatFrame(cf)
		SkinMinimized(cf)
	end
	-- the column's three (the Chat module's Chat Buttons shows them)
	-- (rawget: the game's own buttons, or nothing -- never a stand-in from a
	-- world whose globals answer every name)
	local menu, channel, social = rawget(_G, "ChatFrameMenuButton"), rawget(_G, "ChatFrameChannelButton"),
		rawget(_G, "QuickJoinToastButton")
	if menu and menu.GetNormalTexture then
		SkinColumnButton(menu, menu:GetNormalTexture(), "chat",
			{ menu:GetPushedTexture(), menu:GetDisabledTexture(), menu:GetHighlightTexture() })
	end
	if channel and channel.GetNormalTexture then
		SkinColumnButton(channel, channel:GetNormalTexture(), "channels",
			{ channel.Icon, channel:GetPushedTexture(), channel:GetHighlightTexture() })
	end
	if social and social.FriendsButton then
		local hidden = {}
		for _, key in ipairs({ "QueueButton", "FlashingLayer", "QueueCount" }) do
			if social[key] and social[key].SetShown then
				hidden[#hidden + 1] = social[key]
			end
		end
		SkinColumnButton(social, social.FriendsButton, "friends", nil, social.FriendCount, hidden)
	end
	for _, key in ipairs({ "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton" }) do
		SkinIconButton(_G[key])
	end
end

-- The Chat module's Background Opacity while Chat Tweaks is off (user,
-- 2026-09-26: with Reskin only a new character's stone and parchment stayed
-- at the game's faint default): Chat's own code, run from here; it does
-- nothing while Chat Tweaks is on, which applies it alone
local function ChatAlpha(on)
	local chat = MelloUI:GetModule("Chat")
	if chat and chat.ReskinAlpha then
		chat.ReskinAlpha(on)
	end
end

local function Build()
	if skin then
		return
	end
	skin = { reps = {}, followers = {}, noFade = {} }
	SkinAll()
	-- windows and minimized tabs made later: after the game's own setup
	if FCF_MinimizeFrame then
		hooksecurefunc("FCF_MinimizeFrame", function(cf)
			if active then
				SkinMinimized(cf)
			end
		end)
	end
	-- a button column moved to the window's other side: its shade follows
	local setSide = "FCF_SetButtonSide"
	if type(_G[setSide]) == "function" then
		hooksecurefunc(setSide, shade.ColumnMoved)
	end
	for _, fn in ipairs({ "FCF_OpenNewWindow", "FCF_OpenTemporaryWindow", "FCF_DockFrame", "FCF_UnDockFrame" }) do
		if _G[fn] then
			-- (a whisper window: the opacity too, as Chat Tweaks does it)
			local whisper = fn == "FCF_OpenTemporaryWindow"
			hooksecurefunc(fn, function()
				if active then
					SkinAll()
					if whisper then
						ChatAlpha(true)
					end
				end
			end)
		end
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
	for _, frame in ipairs(skin.noFade) do
		frame:SetAlpha(1)
	end
	for tab, cf in pairs(tabsInFront) do
		TabInFront(tab, cf)
	end
	-- (a shade that waited while the reskin was off)
	ShadeSeen()
	Border.LayAll()   -- (the frame set's frame, or the rails; the Chat View built after this: its 'drawn', OnEnable)
	Kit:Cover("chat")
	InkFollows()
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	for _, rep in ipairs(skin.reps) do
		rep:Disable()
	end
	for _, e in pairs(SetFrame.list) do
		e.window:Hide()
	end
	BookChat.Lay()   -- (2.1.117: inactive -- the Book's frame put away, the view's own lines back)
	BookChat.Whisper.Lay()
	-- the tabs back on their window's strata, the dock's tab strip on the
	-- dock's (TabInFront stays off while inactive)
	for tab, cf in pairs(tabsInFront) do
		pcall(tab.SetFrameStrata, tab, cf:GetFrameStrata())
	end
	local dock = GENERAL_CHAT_DOCK
	if dock and dock.scrollFrame and dock.GetFrameStrata then
		pcall(dock.scrollFrame.SetFrameStrata, dock.scrollFrame, dock:GetFrameStrata())
	end
	Kit:Uncover("chat")
	InkFollows()
end

function M:OnEnable(db)
	self.db = db
	if ChatFrame1 then
		Activate()
	end
	if active then
		ChatAlpha(true)
	end
	-- the Chat module's Border Opacity (its setting, on the bus): the rails
	MelloUI:On("setting", function(module, key)
		if module == "Chat" and key == "borderAlpha" then
			Border.LayAll()
		end
	end, "ChatPanel border opacity")
	-- (2.1.58) MelloUI's Chat View come on (MelloUI_Chat/ChatView.lua's 'drawn' "chat"; first built after this panel
	-- at login): its window in the frame set's painting too -- no timed retry (v140/chat: no timer in this file)
	MelloUI:On("drawn", function(what)
		if what == "chat" and active then
			Border.LayAll()
		end
	end, "ChatPanel frame set")
	-- (2.1.58) the whisper window built (its first open): in the set's frame as well
	MelloUI:On("whisperwindow", function()
		if active then
			Border.LayAll()
		end
	end, "ChatPanel frame set")
	-- (2.1.58) a new frame set: the chat windows in its painting
	if Kit.Sets and not SetFrame.hooked then
		SetFrame.hooked = true
		Kit.Sets.OnChange(function()
			if active then
				Border.LayAll()
			end
		end)
	end
end

function M:OnDisable()
	Deactivate()
	ChatAlpha(false)
	MelloUI:Off("ChatPanel border opacity", "setting")
	MelloUI:Off("ChatPanel frame set", "drawn")
	MelloUI:Off("ChatPanel frame set", "whisperwindow")
end

--------------------------------------------------------------------------------
-- /chdump [n] [frames|reps]: a chat window's art (n = 1 by default). Opens
-- the copy window. Also /chdump tabs, shade, edit (below).
--------------------------------------------------------------------------------
SLASH_MELLOCHDUMP1 = "/chdump"
-- /chdump tabs: every chat tab against its window and the dock -- parent,
-- strata, level, shown -- for the tabs that stayed behind the backdrop
local function DumpTabs()
	local function Describe(label, f)
		if not f then
			MelloUI:Print("%s: none", label)
			return
		end
		local parent = f.GetParent and f:GetParent()
		local pname = parent and (parent:GetName() or parent:GetDebugName()) or "none"
		MelloUI:Print("%s: parent %s, strata %s, level %d, shown %s, visible %s", label, tostring(pname),
			tostring(f:GetFrameStrata()), f:GetFrameLevel(), tostring(f:IsShown()), tostring(f:IsVisible()))
	end
	local dock = GENERAL_CHAT_DOCK
	Describe("dock", dock)
	if dock then
		Describe("dock primary", dock.primary)
		Describe("dock scrollFrame", dock.scrollFrame)
		Describe("dock scroll child", dock.scrollFrame and dock.scrollFrame.GetScrollChild and dock.scrollFrame:GetScrollChild())
	end
	MelloUI:Print("chat windows' top strata: %s, active %s", tostring(STRATA_ORDER[ChatStrataTop()]), tostring(active))
	for _, name in ipairs(CHAT_FRAMES or {}) do
		local cf = _G[name]
		local tab = _G[name .. "Tab"]
		if cf and tab then
			Describe(name, cf)
			Describe("   " .. name .. "Tab", tab)
			MelloUI:Print("      kept in front: %s", tostring(tabsInFront[tab] ~= nil))
		end
	end
end

-- /chdump shade: each chat window's and button column's shade (made, or
-- waiting for its first show) and the frame that draws it against its own
local function DumpShade()
	MelloUI:Print("chat shade: on %s, strength %.2f, partners made %d, reskin active %s",
		tostring(Kit.ShadeOn and Kit:ShadeOn(SHADE_AREA)), Kit.ShadeStrength and Kit:ShadeStrength() or 0,
		Kit.shadeState and Kit.shadeState.made[SHADE_AREA] or 0, tostring(active))
	local function One(label, root)
		if not root then
			return
		end
		local el = shade.made[root]
		local host = el and el.host
		local rec = shade.cut[root]
		if host then
			MelloUI:Print("%-24s made: drawn at %s %d (its frame %s %d), shown %s%s", label, tostring(host:GetFrameStrata()),
				host:GetFrameLevel(), tostring(root:GetFrameStrata()), root:GetFrameLevel(), tostring(host:IsVisible()),
				rec and (", open " .. tostring(rec.opts.open) .. ", cut " .. (rec.mask and "on" or "none")) or "")
		elseif el then
			MelloUI:Print("%-24s made, nothing drawn yet", label)
		else
			MelloUI:Print("%-24s %s", label, shade.pending[root] and "waiting for its first show" or "none")
		end
	end
	for _, cf in ipairs(ChatFrames()) do
		local name = cf:GetName() or "?"
		One(name, cf)
		One(name .. "ButtonFrame", cf.buttonFrame)
	end
end

-- /chdump edit: the main window's edit box and what the game lays its text
-- by (ChatFrameEditBoxMixin:UpdateHeader: the text's left inset is 15 + the
-- header's width + its suffix's; a header measured wider than half the box
-- is cut to half, the suffix shown -- the text then starts mid-line); every
-- read guarded (a secret or refused one prints "?")
local function DumpEdit()
	local cf = DEFAULT_CHAT_FRAME
	local box = cf and cf.editBox
	if not box then
		MelloUI:Print("no edit box")
		return
	end
	local Num = MelloUI.Safe.Number
	local function N(obj, method, ...)
		if not (obj and obj[method]) then
			return "-"
		end
		local ok, v = pcall(obj[method], obj, ...)
		v = ok and Num(v) or nil
		return v and string.format("%.1f", v) or "?"
	end
	local function T(obj, method)
		local ok, v = pcall(obj[method], obj)
		return ok and type(v) == "string" and not MelloUI.Safe.IsSecret(v) and v or "?"
	end
	local function Points(obj)
		local out = {}
		for i = 1, obj:GetNumPoints() do
			local ok, p, rel, rp, x, y = pcall(obj.GetPoint, obj, i)
			if ok then
				local rn = rel and (rel.GetName and rel:GetName() or rel.GetDebugName and rel:GetDebugName()) or "?"
				out[#out + 1] = string.format("%s>%s:%s(%s,%s)", tostring(p), tostring(rn), tostring(rp),
					tostring(Num(x) or "?"), tostring(Num(y) or "?"))
			end
		end
		return table.concat(out, " ")
	end
	local function Font(fs)
		local ok, face, size, flags = pcall(fs.GetFont, fs)
		local okO, object = pcall(fs.GetFontObject, fs)
		local oname = okO and object and object.GetName and object:GetName() or "?"
		return string.format("%s %s %s (object %s)", ok and tostring(face) or "?", ok and tostring(Num(size) or "?") or "?",
			ok and tostring(flags) or "?", tostring(oname))
	end
	local okI, l, r, t, b = pcall(box.GetTextInsets, box)
	MelloUI:Print("edit box %s: width %s, shown %s, insets L %s R %s T %s B %s, justify %s, chat type %s, language %s",
		tostring(box:GetName()), N(box, "GetWidth"), tostring(box:IsShown()), okI and tostring(Num(l) or "?") or "?",
		okI and tostring(Num(r) or "?") or "?", okI and tostring(Num(t) or "?") or "?", okI and tostring(Num(b) or "?") or "?",
		T(box, "GetJustifyH"), tostring(box:GetAttribute("chatType")), tostring(box.language))
	MelloUI:Print("  its font: %s", Font(box))
	local header = _G[box:GetName() .. "Header"]
	local suffix = _G[box:GetName() .. "HeaderSuffix"]
	if header then
		MelloUI:Print("  header \"%s\": width %s (string %s), left %s right %s, shown %s, points %s",
			T(header, "GetText"), N(header, "GetWidth"), N(header, "GetStringWidth"), N(header, "GetLeft"),
			N(header, "GetRight"), tostring(header:IsShown()), Points(header))
		MelloUI:Print("  header font: %s", Font(header))
	end
	if suffix then
		MelloUI:Print("  suffix \"%s\": shown %s, width %s, points %s", T(suffix, "GetText"), tostring(suffix:IsShown()),
			N(suffix, "GetWidth"), Points(suffix))
	end
	local lang = box.languageHeader
	if lang then
		MelloUI:Print("  the game's language header: shown %s, width %s", tostring(lang:IsShown()), N(lang, "GetWidth"))
	end
	local Chat = MelloUI:GetModule("Chat")
	MelloUI:Print("  Chat module on %s, Chat Buttons %s (the language you speak at the line's right end)",
		tostring(Chat and Chat.isEnabled), tostring(Chat and Chat.db and Chat.db.chatButtons))
end

SlashCmdList.MELLOCHDUMP = function(msg)
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if msg:find("^edit") then
		MelloUI:ClearLog()
		DumpEdit()
		MelloUI:ShowLog("chdump edit")
		return
	end
	if msg:find("^tab") then
		MelloUI:ClearLog()
		DumpTabs()
		MelloUI:ShowLog("chdump tabs")
		return
	end
	if msg:find("^shade") then
		MelloUI:ClearLog()
		DumpShade()
		MelloUI:ShowLog("chdump shade")
		return
	end
	-- (2.1.116) /chdump bubbles: the chat bubbles, dressed or the game's (ChatBubblePanel's report)
	if msg:find("^bubble") then
		MelloUI:ClearLog()
		local cb = MelloUI:GetModule("ChatBubblePanel")
		if cb and cb.Dump then
			cb.Dump()
		else
			MelloUI:Print("The Chat Bubble Kit is not loaded.")
		end
		MelloUI:ShowLog("chdump bubbles")
		return
	end
	local n = tonumber(msg:match("^(%d+)")) or 1
	local what = msg:match("%a+")
	MelloUI:ClearLog()
	local cf = _G["ChatFrame" .. n]
	if not cf then
		MelloUI:Print("No chat window %d.", n)
	else
		Kit:DumpWindow(cf, skin, what)
		local tab = _G[cf:GetName() .. "Tab"]
		if tab then
			Kit:DumpWindow(tab, skin, what)
		end
		if cf.editBox then
			Kit:DumpWindow(cf.editBox, skin, what)
		end
	end
	MelloUI:ShowLog("chdump " .. msg)
end

-- What this module keeps beside the game's frames (hard rule 1: weak-keyed
-- tables, never keys on the frames), for the dumps and the tests: read only
M.kept = { alphaing = alphaing, chatSkinned = chatSkinned, fadeHeld = fadeHeld }
