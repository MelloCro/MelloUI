--------------------------------------------------------------------------------
-- MelloUI - Trade Kit
--
-- (user, 2026-09-24: "do all of them, then we are done with the UI
-- reskin"): the trade window (TradeFrame, a ButtonFrameTemplate window of
-- Blizzard_UIPanels_Game, Mainline/TradeFrame.xml on this client: the two
-- sides, each with six items to trade and the "will not be traded" slot,
-- the money boxes, Trade / Cancel) dressed in the painted kit (Modules/
-- Kit.lua) on the game's own layout, as every other window is
-- (docs/WINDOW-RULES.md): every kit piece stands in for one of the game's
-- art regions, on that region's rectangle, the game's art faded in its
-- place.
--
--   the window shell     outer double rail with gem corners, the page stone,
--                        the ring with the player's portrait at the class
--                        medallion's size on the dark disc (2b), the title
--                        plate on the rail, the close button
--                        (Kit:SkinWindowShell)
--   the title, the two   the plate reads Trade (2c); the two players' names,
--   names                in the title face, full size on the band under the
--                        plate, each over its own column -- the player's
--                        between the two rings, the other player's right of
--                        theirs (0.20.1, the user's pick: the close inside
--                        the plate left their name ~45); put back on disable
--   the other player's   the recipient's own portrait corner (RecipientOverlay:
--   portrait             the metal ring over their portrait) -> the kit's ring,
--                        their portrait at the medallion size on the disc (2b)
--   the item lists       the four item insets (six items, the enchant slot)
--                        as list boxes L1: single rail, stone under the
--                        palette's inner panel (2e); the window's big inset
--                        behind them faded (one box per list, never two)
--   the item rows        each row's name plate (UI-QuestItemNameFrame) -> a
--                        card in the main window's tone (2e's row stripe),
--                        a fixed dark red (a meaning colour, under every
--                        palette) while the game paints the plate red (the
--                        other player's item you cannot use)
--   the item buttons     the Button Border rim hugging the icon (the icon and
--                        the button untouched: the rim is ours), the quality
--                        border kept on the icon; the empty-slot square faded
--   the divider          the metal rail between the two sides (!UI-Frame-
--                        LeftTile + its bottom corner) -> the pane divider
--                        (common-framedivider: the single rail's edge)
--   money                the coin plate (B2, the bags' money strip) on each
--                        money box; the small insets' art faded (the plate is
--                        the box); the gold / silver / copper boxes get the
--                        edit plate (S1) where this client lets an addon reach
--                        them (the game marks the player's input forbidden)
--   Trade / Cancel       the red plates (B1), labels readable (QI.noInk)
--
-- Left as the game's: the acceptance highlights (the green glow over a side
-- that has accepted: the game's state, shown and hidden by it), the item
-- change alert flipbook, the enchant slot's scroll picture, the warning icon
-- on Trade, the texts.
--
-- Taint: nothing of the game's is replaced or re-scripted, no trade function
-- is ever called. The skin is made and kept from post-hooks (TradeFrame_Update,
-- HookScript, the regions' own SetVertexColor, the buttons' Enable /
-- Disable); what it keeps about the game's frames lives in weak side tables.
-- The item buttons are never moved or resized: the rims are our own textures
-- round their icons. Switching the module off disables every replacement and
-- puts the portraits, the names and their font back: the window is the
-- game's again.
--
-- The Book's look (2.1.117, concept sheet 3's Trade window; docs/plans/
-- windows-sheet3.md): with the shared painted window shell (Kit.BookWindow)
-- and the goods pieces (Kit.BookGoods) loaded, the window wears them instead
-- of the kit (Book, below): the shell's frame with the player's portrait in
-- its ring, the other player's in a second ring where the game draws it, the
-- two names on the crimson cloth, each side's insets on the dark list panel
-- with an item card under each row and the brass square on its button, the
-- parchment money plates, the iron divider with its swap medallion, Trade on
-- the green plate and Cancel on the crimson, the green glow and tick round a
-- side that accepted (shown from the game's own TradeHighlight frames,
-- TradeFrame_SetAcceptState). The same post-hooks, no keys written onto the
-- game's frames.
--
-- /tradedump [frames | reps | regions]: what the window is made of on this
-- client and what the skin dressed, in the copy window.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
-- frames made in a game window: Core's maker, so the game's gamepad
-- navigation never walks an open window for each one (MelloUI.Safe.CreateFrame)
local CreateFrame = MelloUI.Safe.CreateFrame
local Perf = MelloUI.Perf:Scope("TradePanel")
local hooksecurefunc = Perf.hooksecurefunc
-- a handler made once and run for many asks, wrapped once: its time stays
-- on this file's own /melloperf row (review, 2026-09-24)
local Shared = Perf.Shared or function(_, fn) return fn end
local Kit = MelloUI.Kit
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local fontSavedOf = MelloUI.Kept.fontSavedOf
local pieceOf = MelloUI.Kept.pieceOf
local portraitSavedOf = MelloUI.Kept.portraitSavedOf
local repOf = MelloUI.Kept.repOf

local M = MelloUI:RegisterModule("TradePanel", {
	title = "Trade Kit",
	desc = "The trade window in the kit.",
	window = { label = "Trade", desc = "The trade window in the kit.", tab = "Windows",
		firstOpen = true },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local ITEMS = 7           -- MAX_TRADE_ITEMS: six to trade, the seventh the "will not be traded" (enchant) slot
local CARD_ALPHA = 0.85   -- WINDOW-RULES 2e: rows striped in the main window tone at about 0.85

-- the two sides, by the names the XML gives their parts
local SIDES = {
	{ key = "player", items = "TradePlayerItem", name = "TradeFramePlayerNameText", list = "TradePlayerItemsInset",
		enchant = "TradePlayerEnchantInset", label = "TradeFramePlayerEnchantText" },
	{ key = "recipient", items = "TradeRecipientItem", name = "TradeFrameRecipientNameText", list = "TradeRecipientItemsInset",
		enchant = "TradeRecipientEnchantInset", label = "TradeFrameRecipientEnchantText" },
}

local skin = nil          -- { reps = { every replacement }, followers = { { rep, region } }, ring, recipientRing, divider }
local active = false
local hooked = false

-- what this module made or looked at, kept OFF the game's frames (weak keys)
local done = setmetatable({}, { __mode = "k" })         -- [frame / region] = true: looked at once
local cards = {}                                        -- { tex (the plain face, painted mainWindow), source (the game's name plate), item, red, redTex (the fixed-red face, made on first red) }
local rims = {}                                         -- the item buttons' rims { rep, icon, button }
local fadedArt = {}                                     -- game art faded with no piece of its own on its rect
local insets = {}                                       -- the list boxes { inset, side, kind }
local names = {}                                        -- the two names on the plate { fs, points (the game's), side }
local moneyNotes = {}                                   -- [side key] = how its money box was dressed
local stats = { items = 0, cards = 0, insets = 0, plates = 0, edits = 0, buttons = 0 }

-- secret-safe reads, one set for the addon (MelloUI.Safe, Core.lua)
local Secret = MelloUI.Safe.IsSecret

-- A replacement the library knows; registered so enable / disable reach it.
local function Replace(region, opts)
	if not (region and skin) then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Trade kit: no kit piece mapped for %s", tostring(key))
		end
		return nil
	end
	skin.reps[#skin.reps + 1] = rep
	if active then
		rep:Enable()
	end
	return rep
end

-- the non-nil values given, as a list
local List = MelloUI.Kit.Panel.List

-- a frame's name, secret-safe (nil when it has none or it reads secret)
local NameOf = MelloUI.Kit.Panel.NameOf

-- a part by its key on the frame, else by the global name the XML gives it
-- ("$parent<suffix>"): the templates name some parts only
local Part = MelloUI.Kit.Panel.Part

local function IsTexture(obj)
	return obj ~= nil and obj.GetObjectType ~= nil and obj:GetObjectType() == "Texture"
end

-- Art faded while the kit is on with no piece on its own rect (the kit piece
-- that stands in for it sits elsewhere: the card for the slot's square, the
-- coin plate for a small inset's box, the list boxes for the big inset)
local function FadeArt(obj)
	if not obj or done[obj] then
		return
	end
	done[obj] = true
	fadedArt[#fadedArt + 1] = obj
	if active then
		Kit:Fade(obj)
	end
end

local function Window()
	return _G.TradeFrame
end

-- whether the window is shown right now (secret-safe: unreadable is "no")
local function IsOpen(f)
	local ok, shown = pcall(f.IsShown, f)
	return ok and not Secret(shown) and shown and true or false
end

-- The player's portrait: PortraitFrameTemplate's container (SetPortraitToUnit
-- draws into it), else an older window's own named texture.
local function Portrait(f)
	local pc = f and f.PortraitContainer
	return (pc and pc.portrait) or (f and f.portrait) or _G.TradeFramePortrait
end

-- an inset's art: its marble and its nine-slice pieces
local function InsetArt(inset)
	local list = List(inset and inset.Bg)
	if inset and inset.NineSlice then
		for _, region in ipairs({ inset.NineSlice:GetRegions() }) do
			if IsTexture(region) and not pieceOf[region] then
				list[#list + 1] = region
			end
		end
	end
	return list
end

--------------------------------------------------------------------------------
-- The item cards (WINDOW-RULES 2e: "too much small text over a plain brown
-- border is just an eye strain"). The game frames each row's name with its
-- name plate (TradeXItemNNameFrame, UI-QuestItemNameFrame) and paints the
-- other player's plate red for an item the player cannot use. The card
-- stands in for the plate: a texture of the row's own frame over the row's
-- rect, UNDER its name (BACKGROUND, below the name's sublevel; the list box's
-- panel is on a holder under the row's frame), in the palette's main window
-- tone -- a stripe a step lighter than the inner panel round it; a dark red
-- (#4E1812) while the game paints the plate red. That red is a FIXED meaning
-- colour, the same under every palette, as the game's own "can't use" red is
-- (a 0.14.0 build decision): Core's
-- MelloUI.Meaning.cannotUse, the one the merchant and the trainer read too.
--------------------------------------------------------------------------------
local CANNOT_USE = MelloUI.Meaning.cannotUse   -- #4E1812, an item the player cannot use

-- The card's two faces over the row's rect: the plain one painted by its
-- palette key once (Kit:Paint: a new palette paints it again), the red one
-- in the fixed red, made the first time the row turns red. One of the two
-- shows while the kit is on, none while it is off. (Two faces rather than
-- one texture moved between Kit:Paint and Kit:Unpaint: a change between red
-- and plain then costs nothing and leaves the Paint lists alone.)
local function PaintCard(entry)
	local red = entry.red
	local fixed = entry.redTex
	if red and not fixed then
		fixed = entry.item:CreateTexture(nil, "BACKGROUND", nil, -2)
		pieceOf[fixed] = true   -- ours: never faded as the game's art
		fixed:SetAllPoints(entry.item)
		fixed:SetColorTexture(CANNOT_USE[1], CANNOT_USE[2], CANNOT_USE[3], CARD_ALPHA)
		entry.redTex = fixed
	end
	entry.tex:SetShown(active and not red)
	if fixed then
		fixed:SetShown(active and red)
	end
end

-- red while the game's plate is clearly red ((0.9, 0, 0) on this window);
-- the plain white is not. nil: unreadable.
local function IsRed(r, g)
	if type(r) ~= "number" or type(g) ~= "number" or Secret(r) or Secret(g) then
		return nil
	end
	return r > 0.3 and g < 0.2
end

local function ReadTint(entry)
	local ok, r, g = pcall(entry.source.GetVertexColor, entry.source)
	if ok then
		local red = IsRed(r, g)
		if red ~= nil then
			entry.red = red
		end
	end
	PaintCard(entry)
end

local function SkinCard(item, plate)
	if not (item and plate and item.CreateTexture) or done[plate] then
		return
	end
	local tex = item:CreateTexture(nil, "BACKGROUND", nil, -2)
	pieceOf[tex] = true   -- ours: never faded as the game's art
	tex:SetAllPoints(item)
	Kit:Paint(tex, "mainWindow", "fill", CARD_ALPHA)
	-- (shown or not by PaintCard, from ReadTint just below)
	local entry = { tex = tex, source = plate, item = item, red = false }
	cards[#cards + 1] = entry
	ReadTint(entry)
	-- the plate is faded while the card stands in (Kit:Fade re-fades it after
	-- each SetVertexColor, which resets a texture's alpha on this client)
	FadeArt(plate)
	hooksecurefunc(plate, "SetVertexColor", function(_, r, g)
		local red = IsRed(r, g)
		if red ~= nil and red ~= entry.red then
			entry.red = red
			PaintCard(entry)
		end
	end)
	stats.cards = stats.cards + 1
end

--------------------------------------------------------------------------------
-- The item buttons (ItemButton: icon, count, the quality's IconBorder, the
-- UI-Quickslot2 NormalTexture, the pushed and highlight squares): every
-- window's Button Border rim round the icon, its inner edge 2 px over the
-- icon's (the merchant's tool buttons' recipe), the normal, pushed and
-- highlight squares faded (the rim carries hover and press). The rim is a
-- texture of our own on the button: the button and its icon are never moved
-- or resized, and the game's quality border stays on the icon, inside the
-- rim's opening.
--------------------------------------------------------------------------------
local FitIconRim = MelloUI.Kit.Panel.FitEntryRim

-- a new Button Border has a new opening: every rim fitted again
Kit:OnBorderChanged("button", function()
	for _, entry in ipairs(rims) do
		FitIconRim(entry)
	end
end)

local function UpdateRim(entry)
	local rim = entry.rep and entry.rep.object
	if active and rim and rim.Update then
		rim:Update()
	end
end

local function SkinItemButton(button)
	if not button or done[button] or repOf[button] ~= nil then
		return
	end
	done[button] = true
	local icon = button.icon or button.Icon or Part(button, nil, "IconTexture")
	if not icon then
		return
	end
	local normal = button.GetNormalTexture and button:GetNormalTexture()
	local extra = List(button.GetPushedTexture and button:GetPushedTexture(), button.GetHighlightTexture and button:GetHighlightTexture())
	-- the rim stands in for the normal square; without one the icon is only
	-- the rect it is keyed on, and it is not faded
	local rep = Replace(normal or icon, { as = Kit:ButtonRimRule(), button = button, parent = button, rect = icon,
		noFade = normal == nil, alsoFade = extra })
	repOf[button] = rep or false   -- the Kit's own "dressed" marker
	if not rep then
		return
	end
	local entry = { rep = rep, icon = icon, button = button }
	rims[#rims + 1] = entry
	Kit:RegisterButtonRim(button)
	FitIconRim(entry)
	for _, method in ipairs({ "Enable", "Disable", "SetEnabled" }) do
		if button[method] then
			hooksecurefunc(button, method, function()
				UpdateRim(entry)
			end)
		end
	end
	stats.items = stats.items + 1
end

-- One row (TradeItemTemplate: SlotTexture, the empty-slot square round the
-- button; NameFrame, the name plate; Name; the ItemButton): the square
-- faded, the card for the plate, the rim on the button. The enchant slot's
-- scroll picture (an unnamed ARTWORK texture of row 7) stays the game's.
local function SkinItem(item)
	if not item or done[item] then
		return
	end
	done[item] = true
	FadeArt(Part(item, "SlotTexture", "SlotTexture"))
	SkinCard(item, Part(item, "NameFrame", "NameFrame"))
	SkinItemButton(Part(item, "ItemButton", "ItemButton"))
end

--------------------------------------------------------------------------------
-- The list boxes (WINDOW-RULES 2e). Each side's two insets (the six items;
-- the enchant slot with its "will not be traded" line) are InsetFrameTemplates
-- at the window's own level (useParentLevel): dressed WITH their body
-- (Kit:SkinInset), the list-box stone under the palette's inner panel inside
-- the rail (the inset rule's `dim`). Their holders are kept AT the window's
-- level: the rows are frames one level up whose names are BACKGROUND
-- regions, and a holder tied with them could draw its stone over the names.
-- The window's own big inset (ButtonFrameTemplate's Inset, behind all of
-- them) is faded: a second box round the boxes would stack two rails.
--------------------------------------------------------------------------------
local function KeepUnder(f, inset)
	local rep = inset and repOf[inset]
	local holder = rep and rep.object
	if not (holder and holder.SetFrameLevel) then
		return
	end
	local ok, fl = pcall(f.GetFrameLevel, f)
	if ok and fl and not Secret(fl) then
		holder:SetFrameLevel(fl)
		-- the rail and stone are drawn by the skin frame inside the holder,
		-- which was given its own level when it was made: it goes down too
		if rep.skin and rep.skin.SetFrameLevel then
			rep.skin:SetFrameLevel(fl)
		end
	end
end

local function SkinListBox(f, inset, side, kind)
	if not inset or done[inset] then
		return
	end
	done[inset] = true
	Kit:SkinInset(inset, Replace, f, true)
	insets[#insets + 1] = { inset = inset, side = side, kind = kind }
	KeepUnder(f, inset)
	stats.insets = stats.insets + 1
end

--------------------------------------------------------------------------------
-- The divider between the two sides (TradeRecipientLeftBorder, the
-- !UI-Frame-LeftTile rail from under the other player's portrait down to the
-- window's foot, and TradeRecipientBotLeftCorner, its corner piece): the pane
-- divider (common-framedivider, the single rail's edge), its line centred on
-- the gap between the two sides' boxes (the tile's left edge is the player's
-- boxes' right edge; the other side's boxes start 9 px further: the XML's
-- 166 / 175), from the tile's top to the corner's foot (the outer rail covers
-- the end). The corner is faded with the tile.
--------------------------------------------------------------------------------
local GAP_MIDDLE = 4.5   -- UI px from the tile's left edge to the middle of the gap between the sides' boxes

local function SkinDivider(f)
	local border, corner = _G.TradeRecipientLeftBorder, _G.TradeRecipientBotLeftCorner
	if not border or skin.divider then
		return
	end
	local scale = Kit.scale * Kit.frameScale
	local piece = Kit.framePrefix .. "_l"
	local w = Kit:Size(piece, scale)
	local centre = Kit:RailInset(piece, "l", scale)
	if not (w and w > 0) then
		return
	end
	local sizer = CreateFrame("Frame", nil, f)
	sizer:EnableMouse(false)
	sizer:SetPoint("TOPLEFT", border, "TOPLEFT", GAP_MIDDLE - centre, 0)
	sizer:SetPoint("BOTTOMLEFT", corner or border, "BOTTOMLEFT", GAP_MIDDLE - centre, 0)
	sizer:SetWidth(w)
	-- level 2: over the boxes' holders (at the window's level) and the
	-- acceptance glows (+1), under the item buttons (+3); nothing of the
	-- game's at +2 lies in the gap
	skin.divider = Replace(border, { as = "common-framedivider", parent = f, rect = sizer, level = 2, alsoFade = List(corner) })
end

--------------------------------------------------------------------------------
-- The money boxes. The other player's (TradeRecipientMoneyBg, a
-- ThinGoldEdgeTemplate bar the game shows at 0.6, the coins on it, in a small
-- inset whose marble the game hides): the coin plate (B2, the bags' money
-- strip) on the bar's rect, on a holder of the WINDOW (the bar's own alpha
-- would dim it) one level over it -- the coins (a frame one level up too,
-- with no art of its own under them) stay readable on it; the inset's rail
-- faded. The player's (TradePlayerInputMoneyInset round the gold / silver /
-- copper input boxes): the same plate on the inset's rect; the game marks the
-- input frame forbidden to addons (TradeFrame_OnLoad: SetForbidden), so its
-- boxes keep their own art on the plate. On a client that lets them be
-- reached, the boxes get the edit plate S1 instead (their LEFT cap dropped:
-- that cap is the search glass, these are number boxes) and the inset's art
-- is only faded.
--------------------------------------------------------------------------------
local function Reachable(frame)
	if not frame then
		return false
	end
	local ok, forbidden = pcall(function() return frame:IsForbidden() end)
	if not ok or Secret(forbidden) or forbidden then
		return false
	end
	local okC = pcall(function() return frame:GetChildren() end)
	return okC
end

-- an edit box's three art pieces (Left / Middle / Right, by key or name)
local function EditArt(edit)
	local name = NameOf(edit)
	local function Get(key)
		local v = edit[key] or (name and _G[name .. key])
		return IsTexture(v) and v or nil
	end
	return Get("Left"), Get("Middle") or Get("Mid"), Get("Right")
end

local function SkinEdit(edit)
	if done[edit] or repOf[edit] ~= nil then
		return false
	end
	done[edit] = true
	local left, mid, right = EditArt(edit)
	if not (left and mid and right) then
		return false
	end
	local rect = CreateFrame("Frame", nil, edit)
	rect:EnableMouse(false)
	rect:SetPoint("TOPLEFT", left, "TOPLEFT")
	rect:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT")
	repOf[edit] = Replace(mid, { as = "common-search-border-middle", rect = rect, edit = edit, dropCap = "l", alsoFade = { left, right } }) or false
	if repOf[edit] then
		stats.edits = stats.edits + 1
		return true
	end
	return false
end

local function SkinMoney(f)
	-- the other player's bar
	local bar = _G.TradeRecipientMoneyBg
	for _, region in ipairs(InsetArt(_G.TradeRecipientMoneyInset)) do
		FadeArt(region)
	end
	local mid = Part(bar, "Middle", "Middle")
	if mid and not done[bar] then
		done[bar] = true
		if Replace(mid, { as = "common-coinbox-center", parent = f, rect = bar, level = 1, alsoFade = List(Part(bar, "Left", "Left"), Part(bar, "Right", "Right")) }) then
			stats.plates = stats.plates + 1
			moneyNotes.recipient = "coin plate (B2) on TradeRecipientMoneyBg"
		end
	elseif not bar then
		moneyNotes.recipient = "no TradeRecipientMoneyBg: not dressed"
	end
	-- the player's input
	local pinset = _G.TradePlayerInputMoneyInset
	local input = _G.TradePlayerInputMoneyFrame
	if not pinset or done[pinset] then
		return
	end
	done[pinset] = true
	local edits = 0
	if Reachable(input) then
		for _, child in ipairs({ input:GetChildren() }) do
			if child.GetObjectType and child:GetObjectType() == "EditBox" and SkinEdit(child) then
				edits = edits + 1
			end
		end
	end
	local art = InsetArt(pinset)
	if edits > 0 then
		for _, region in ipairs(art) do
			FadeArt(region)
		end
		moneyNotes.player = string.format("edit plates (S1) on %d input boxes, the inset's art faded", edits)
		return
	end
	local first = table.remove(art, 1)
	if first and Replace(first, { as = "common-coinbox-center", parent = f, rect = pinset, level = 1, alsoFade = art }) then
		stats.plates = stats.plates + 1
		moneyNotes.player = "coin plate (B2) on TradePlayerInputMoneyInset (the input boxes " .. (input and "forbidden to addons: their own art" or "not found") .. ")"
	end
end

--------------------------------------------------------------------------------
-- Trade / Cancel (UIPanelButtonTemplate): the red plates (B1). The labels
-- stay readable on them: the parchment ink never enters a button marked
-- QI.noInk (the ink's accepted marker; no parchment lies here today, but a
-- label on a red plate is never inked). Trade's disabled look follows the
-- game's Enable / Disable (the plate's disabled state).
--------------------------------------------------------------------------------
local function SkinButtons()
	local QI = MelloUI.QuestInk
	for _, bname in ipairs({ "TradeFrameTradeButton", "TradeFrameCancelButton" }) do
		local b = _G[bname]
		if b and not done[b] then
			done[b] = true
			if QI then
				QI.noInk[b] = true
			end
			if Kit:SkinRedButton(b, Replace) then
				stats.buttons = stats.buttons + 1
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The portraits (WINDOW-RULES 2b / 2c: an empty ring is a bug). The game
-- draws the player into the window's PortraitContainer (SetPortraitToUnit)
-- and the other player into RecipientOverlay.portrait, under that overlay's
-- own metal corner (UI-Frame-PortraitMetal-CornerTopLeft, the same atlas as
-- the window's corner): the kit's ring on both, each portrait brought to the
-- class medallion's size in its ring (Kit:FitPortrait, aspect kept) on the
-- dark disc (Kit:RingDisc; a round unit portrait covers it). Fitted again on
-- every show and update; put back on disable.
--
-- The other player's ring is made BEFORE the shell: a ring replacement tells
-- the window mover which ring the title plate runs behind, and the last one
-- made wins -- the window's own ring must be that one.
--------------------------------------------------------------------------------
local function RecipientParts(f)
	local o = f and f.RecipientOverlay
	return o, o and o.portrait, o and o.portraitFrame
end

local function FitPortraits()
	if not (active and skin) then
		return
	end
	local f = Window()
	local portrait = Portrait(f)
	if skin.ring and portrait then
		pcall(Kit.FitPortrait, Kit, portrait, skin.ring)
	end
	local _, rp = RecipientParts(f)
	if skin.recipientRing and rp then
		pcall(Kit.FitPortrait, Kit, rp, skin.recipientRing)
	end
end

local function SkinRecipientRing(f)
	local overlay, portrait, corner = RecipientParts(f)
	if not (overlay and portrait and corner) then
		return
	end
	local ring = Replace(corner, { as = "UI-Frame-PortraitMetal-CornerTopLeft", parent = overlay, center = portrait })
	skin.recipientCorner = corner
	if not ring then
		-- (0.20.1: a game window's portrait ring stays the game's, the other player's too -- the user's screenshot: its
		-- title bar stub lay over the plate right of the ring) its stubs cut away as on every window's corner
		-- (Kit:CornerCutMask), on with the look (Activate / Deactivate); never part of the overlay's layout
		local mask = Kit:CornerCutMask(overlay, corner)
		mask.ignoreInLayout = true
		skin.recipientCut = mask
		return
	end
	skin.recipientRing = ring
	ring.onEnable = function()
		pcall(Kit.FitPortrait, Kit, portrait, ring)
	end
	ring.onDisable = function()
		pcall(Kit.UnfitPortrait, Kit, portrait)
	end
	-- a region of the overlay, BACKGROUND under its ARTWORK portrait; never
	-- part of the overlay's layout (a ResizeLayoutFrame)
	local disc = Kit:RingDisc(ring, nil, overlay, 0)
	if disc then
		disc.ignoreInLayout = true
	end
	if active then
		ring.onEnable(ring)
	end
end

local function SkinPortrait(f, ring)
	local portrait = Portrait(f)
	if not (ring and portrait) then
		return
	end
	skin.ring = ring
	ring.onEnable = function()
		pcall(Kit.FitPortrait, Kit, portrait, ring)
	end
	ring.onDisable = function()
		pcall(Kit.UnfitPortrait, Kit, portrait)
	end
	-- (chains onto the fit above; a region of the portrait's own container,
	-- BACKGROUND under its OVERLAY portrait)
	Kit:RingDisc(ring, nil, f.PortraitContainer or ring.object:GetParent(), 0)
	if active then
		ring.onEnable(ring)
	end
end

--------------------------------------------------------------------------------
-- The title (WINDOW-RULES 2c: the title ON the plate, in the title face).
-- The game leaves this window's title container empty: its title is the two
-- players' names, TradeFramePlayerNameText / TradeFrameRecipientNameText,
-- strings of an unnamed HIGH strata frame on the title band. With the kit the
-- plate reads Trade (PlateTitle) and the two names, in Kit:TitleFont (which
-- follows the Fonts options and the Font Style), stand full size on the band
-- under the plate (0.20.1, the user's pick "Under the plate"), each over its
-- own column: the player's between the right of the player's ring and the left
-- of the other player's, the other player's between the right of their ring
-- and the window's right edge (the rings as laid out -- the game's corners,
-- Kit:CornerCutOf -- the XML's places until then). Their text stays the
-- game's; their points, width and font are put back on disable.
--------------------------------------------------------------------------------
local FALLBACK_X = { player = { 66, 158 }, recipient = { 242, 344 } }   -- the rings' edges and the window's width in the XML's layout

local function TitleRep()
	for _, rep in ipairs(skin and skin.reps or {}) do
		if rep.key == "TitleBar" then
			return rep
		end
	end
end

-- a region's left / right edge in UI px right of the window's left edge
-- (nil while not laid out or secret)
local function EdgeX(region, edge, f)
	if not (region and f) then
		return nil
	end
	local ok, x, left, rs, ws = pcall(function()
		return (edge == "left" and region:GetLeft() or region:GetRight()), f:GetLeft(), region:GetEffectiveScale(), f:GetEffectiveScale()
	end)
	if not (ok and x and left and rs and ws) or Secret(x) or Secret(left) or Secret(rs) or Secret(ws) or ws == 0 then
		return nil
	end
	return x * rs / ws - left
end

local function WindowWidth(f)
	local ok, w = pcall(f.GetWidth, f)
	if ok and w and not Secret(w) and w > 0 then
		return w
	end
	return nil
end

-- (0.20.1, "Under the plate") the plate's title: the window's own title string -- empty on the game's trade window --
-- reads Trade (the game's own word) while the look is on; its text given back after
local titleSaved = nil
local function PlateTitle(on)
	local f = Window()
	local tt = f and f.TitleContainer and f.TitleContainer.TitleText
	if not (tt and tt.SetText) then
		return
	end
	if on then
		if titleSaved == nil then
			local ok, t = pcall(tt.GetText, tt)
			titleSaved = (ok and type(t) == "string" and not Secret(t)) and t or ""
		end
		tt:SetText(type(_G.TRADE) == "string" and _G.TRADE or "Trade")
	elseif titleSaved ~= nil then
		tt:SetText(titleSaved)
		titleSaved = nil
	end
end

-- (0.20.1) a game portrait corner's ring: its left and right edges, in UI px right of the window's left edge (the
-- ring's centre and rim from the corner's own art, Kit:CornerCutOf) -- the rings stay the game's on a game window
local function CornerRingX(corner, f)
	local l = corner and EdgeX(corner, "left", f)
	if not l then
		return nil, nil
	end
	local c = Kit:CornerCutOf(corner)
	return l + c.x - c.outer, l + c.x + c.outer
end

local NAME_PAD = 6   -- each name's room: its stretch less this at both ends
local NAME_Y = -42   -- the band's middle under the plate, from the window's top, in the XML's layout (the money row at -58)

-- a region's top / bottom edge in UI px above the window's top edge (negative below it; nil while not laid out)
local function EdgeY(region, edge, f)
	if not (region and f) then
		return nil
	end
	local ok, y, top, rs, ws = pcall(function()
		return (edge == "top" and region:GetTop() or region:GetBottom()), f:GetTop(), region:GetEffectiveScale(), f:GetEffectiveScale()
	end)
	if not (ok and y and top and rs and ws) or Secret(y) or Secret(top) or Secret(rs) or Secret(ws) or ws == 0 then
		return nil
	end
	return y * rs / ws - top
end

-- (0.20.1, the user's pick "Under the plate": with the close inside the plate the other player's name had ~45 between
-- their ring and the close) The plate reads Trade; each name full size on the band under it, over its own column: in
-- the stretch from its ring to the column's end, halfway between the plate and the money row
local function PlaceNames()
	local rep = TitleRep()
	local f = Window()
	if not (active and f and rep and rep.strip and rep.object and rep.object:IsShown()) then
		return
	end
	local plateB = EdgeY(rep.strip, "bottom", f)
	local rowT = EdgeY(_G.TradePlayerInputMoneyInset, "top", f)
	local y = (plateB and rowT and plateB > rowT) and (plateB + rowT) / 2 or NAME_Y
	local ringR = skin.ring and skin.ring.tex
	local recR = skin.recipientRing and skin.recipientRing.tex
	local _, ownR = CornerRingX(f.NineSlice and f.NineSlice.TopLeftCorner, f)
	local recL, recRight = CornerRingX(skin.recipientCorner, f)
	local bounds = {
		player = { EdgeX(ringR, "right", f) or ownR or FALLBACK_X.player[1],
			EdgeX(recR, "left", f) or recL or FALLBACK_X.player[2] },
		recipient = { EdgeX(recR, "right", f) or recRight or FALLBACK_X.recipient[1], WindowWidth(f) or FALLBACK_X.recipient[2] },
	}
	for _, entry in ipairs(names) do
		local b = bounds[entry.side]
		local fs = entry.fs
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", f, "TOPLEFT", (b[1] + b[2]) / 2, y)
		-- (the game's widths, 80 and 100, are for its own small font: "Fairyelf Me...")
		fs:SetWidth(math.max(20, b[2] - b[1] - 2 * NAME_PAD))
		if not fontSavedOf[fs] then
			Kit:TitleFont(fs, true)
		end
	end
end

local function RestoreNames()
	for _, entry in ipairs(names) do
		local fs = entry.fs
		-- (2.1.117) the standard's type on a plate's name (Book.NameType): its colour and its shadow's offset back
		if entry.typed then
			entry.typed = nil
			local c, sh = entry.colour, entry.shadow
			if c then
				fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
			end
			if sh then
				fs:SetShadowOffset(sh[1], sh[2])
			end
			entry.colour, entry.shadow = nil, nil
		end
		Kit:TitleFont(fs, false)
		if entry.width then
			fs:SetWidth(entry.width)
		end
		if entry.points and #entry.points > 0 then
			fs:ClearAllPoints()
			for _, pt in ipairs(entry.points) do
				fs:SetPoint(unpack(pt))
			end
		end
	end
end

local function CollectNames()
	for _, side in ipairs(SIDES) do
		local fs = _G[side.name]
		if fs and not done[fs] then
			done[fs] = true
			local points = {}
			local okN, n = pcall(fs.GetNumPoints, fs)
			if okN and n and not Secret(n) then
				for i = 1, n do
					points[i] = { fs:GetPoint(i) }
				end
			end
			local okW, w = pcall(fs.GetWidth, fs)
			names[#names + 1] = { fs = fs, points = points, side = side.key,
				width = (okW and w and not Secret(w)) and w or nil }
		end
	end
end

local function PlaceTitle()
	local rep = TitleRep()
	if not (active and rep and rep.object and rep.object:IsShown()) then
		return
	end
	if rep.Refit then
		rep:Refit()
	end
	PlaceNames()
end

--------------------------------------------------------------------------------
-- (2.1.117; the brain's job of 2026-12-09, docs/plans/windows-sheet3.md: concept sheet 3's Trade window) The Book's
-- look, in the kit's place (Build below: the kit's dress stays for a client without the Book's art): the window on
-- the shared painted shell (Kit.BookWindow -- its frame, the player's portrait IN its ring, the painted close), its
-- controls on the shell's pieces (Kit:BookControl -- Trade on the green plate, Cancel on the crimson, their labels in
-- the standard's button face; each item button on the brass square; each side's two insets on the dark list panel),
-- and the goods pieces (Kit.BookGoods, Media/Goods, Tools/make_book_goods.py):
--   the other ring   the frame's own ring round the other player's portrait, where the game draws it (its metal
--                    corner faded)
--   the names        the two names on the crimson cloth, each beside its ring: strings of ours mirroring the game's
--                    (the game's faded where they stand), the standard's TradePlayerName, drawn smaller where a name
--                    is longer than its room (down to the shell's least title size, then cut)
--   the item cards   each row's name plate -> the item card (dark stone in its brass) from the slot to the row's end,
--                    lit under the pointer; the names in the standard's compact item face (the shell's o.wear)
--   the money        the parchment plate on each side's money box; the other player's amounts in ink (QuestInk)
--   the divider      the iron divider and its swap medallion between the sides, under the other player's ring
--   the glow, tick   the green light round a side that accepted and its tick at that side's top right (the game's
--                    own TradeHighlight frames shown and hidden by the game -> ours; theirs faded)
-- Nothing of the game's moved, sized or re-scripted (the shell fits the player's portrait in its ring, as it does on
-- every window with a face; put back on disable): post-hooks, HookScript, textures of ours.
--------------------------------------------------------------------------------
local Book = { faded = {}, inked = {}, cards = {}, glows = {}, names = {} }
-- in UI units from the window's top left (the game's layout, 344 x 446: TradeFrame.xml)
local BK = {
	NAME_GAP = 6,                       -- a name's room in from the rings and the close seat
	DIV_X = 170.5,                      -- the divider's middle: between the sides' insets (166 / 175)
	DIV_TOP = 61, DIV_FOOT = 418,       -- its top under the other player's ring (its foot ~59 down), its foot the insets'
	TICK_IN = 5,                        -- the tick's middle in from its side's panel's top right corner
	NAME_ROLE = "TradePlayerName", NAME_MATERIAL = "CC", NAME_INK = "PrimaryText",
	ITEM_ROLE = "ItemNameCompact",      -- the item names on their cards (the standard's compact item name)
	LABEL_ROLE = "ButtonLabel",         -- Trade's and Cancel's labels on their plates
}

function Book.On()
	return Kit.BookWindow ~= nil and Kit.BookGoods ~= nil
end

-- the game's art faded while the look is on
function Book.Fade(obj)
	if obj and not Book.faded[obj] then
		Book.faded[obj] = true
		Book.faded[#Book.faded + 1] = obj
		if Book.active then
			Kit:Fade(obj)
		end
	end
end

local function FadeAll(list)
	for _, obj in ipairs(list) do
		Book.Fade(obj)
	end
end

-- the textures among a frame's own regions; none of ours
local function TexturesOf(list, ...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if IsTexture(region) and not pieceOf[region] then
			list[#list + 1] = region
		end
	end
	return list
end

local function Textures(frame)
	if frame and frame.GetRegions then
		return TexturesOf({}, frame:GetRegions())
	end
	return {}
end

-- a rect of our own to lay a piece on (anchored by, never drawn)
local function Slot(host)
	local t = host:CreateTexture(nil, "BACKGROUND", nil, -8)
	t:Hide()
	return t
end

local function Scale(f)
	local ok, s = pcall(f.GetEffectiveScale, f)
	s = ok and MelloUI.Safe.Number(s)
	return (s and s > 0) and s or nil
end

-- each side's glow and tick while the game shows its accepted light
local LIGHT = { player = "TradeHighlightPlayer", recipient = "TradeHighlightRecipient" }
function Book.Glows()
	for key, g in pairs(Book.glows) do
		local h = _G[LIGHT[key]]
		local on = h ~= nil and IsOpen(h)
		g.glow:SetShown(on)
		g.tick:SetShown(on)
	end
end

-- (the brain's correction, 2026-12-09: "Names cut at 8 letters while the cloth has room ... so a 12-letter name
-- stands whole") a name longer than its stretch drawn smaller -- past the shell's title floor (BW.TITLE_MIN) down to
-- the size its first twelve letters fit at, never under half its size -- and only then cut
local NAME_WHOLE, NAME_LEAST = 12, 0.5
local function FitName(fs, room, text)
	if not (fs.SetTextScale and room and room > 0) then
		return
	end
	fs:SetTextScale(1)
	local ok, w = pcall(fs.GetUnboundedStringWidth, fs)
	if not (ok and not Secret(w) and w and w > room) then
		return
	end
	-- (its letters counted as the client draws them: a UTF-8 name's accented letters are one each)
	local letters = 0
	for _ in string.gmatch(text or "", "[%z\1-\127\194-\244][\128-\191]*") do
		letters = letters + 1
	end
	local least = Kit.BookWindow.TITLE_MIN or 0.7
	if letters > 0 then
		least = math.max(NAME_LEAST, math.min(least, room / (w * math.min(NAME_WHOLE, letters) / letters) * 0.98))
	end
	-- (a font's size snaps to whole pixels: measured again after each step, up to three)
	local scale = 1
	for _ = 1, 3 do
		scale = math.max(least, scale * room / w * 0.98)
		fs:SetTextScale(scale)
		ok, w = pcall(fs.GetUnboundedStringWidth, fs)
		if not (ok and not Secret(w) and w and w > room) or scale <= least then
			return
		end
	end
end

M.FitName = FitName   -- (read by the suite, f124/bookgoods)

-- the names on the cloth: each beside its ring, in the stretch to the next ring or the close seat (the shell's cloth
-- as its last lay put it, d:Cloth(): from the ring's brass to the close ring's edge, in the game window's units; and
-- our ring as laid)
function Book.Names()
	local d, ring, f = Book.dress, Book.ring, Window()
	if not (d and d.on and ring and f) then
		return
	end
	local left, right, top, foot = d:Cloth()
	local Rect = MelloUI.Safe.ScreenRect
	local scale = Scale(f)
	local fl = Rect(f)
	local ol, _, or_ = Rect(ring.tex)
	if not (left and scale and fl and ol and or_) then
		return
	end
	local y = -(top + foot) / 2
	local gap = BK.NAME_GAP
	local stretch = {
		player = { left + gap, (ol - fl) / scale - gap },
		recipient = { (or_ - fl) / scale + gap, right - gap },
	}
	local Design = MelloUI.Design
	for _, entry in ipairs(Book.names) do
		local s, fs = stretch[entry.side], entry.own
		local raw = entry.fs:GetText()
		local secret = Secret(raw)
		local text = (not secret and type(raw) == "string") and raw or ""
		if not entry.typed and Design and Design:Ready() then
			entry.typed = Design:Text(fs, BK.NAME_ROLE, BK.NAME_MATERIAL, BK.NAME_INK, nil, text)
		end
		if secret then
			entry.text = nil
			fs:SetText(raw)
		elseif text ~= entry.text then
			entry.text = text
			fs:SetText(text)
		end
		local room = s[2] - s[1]
		if room ~= entry.room or s[1] ~= entry.x or y ~= entry.y then
			entry.room, entry.x, entry.y = room, s[1], y
			fs:ClearAllPoints()
			fs:SetPoint("LEFT", f, "TOPLEFT", s[1], y)
			fs:SetPoint("RIGHT", f, "TOPLEFT", s[2], y)
		end
		FitName(fs, room, text)
	end
end

-- a card lit while the pointer is on its row's item
local function Pointer(card, button)
	Perf.HookScript(button, "OnEnter", function()
		card:Lit(Book.active)
	end)
	Perf.HookScript(button, "OnLeave", function()
		card:Lit(false)
	end)
end

function Book.Build(f)
	if Book.built then
		return
	end
	Book.built = true
	local G = Kit.BookGoods
	local overlay, rp, corner = RecipientParts(f)
	local tc = f.TitleContainer
	local trade, cancel = _G.TradeFrameTradeButton, _G.TradeFrameCancelButton
	-- the item names in the standard's face while the window shows (the shell's o.wear)
	local wear = {}
	for _, side in ipairs(SIDES) do
		for i = 1, ITEMS do
			local fs = _G[side.items .. i .. "Name"]
			if fs then
				wear[#wear + 1] = { fs = fs, role = BK.ITEM_ROLE }
			end
		end
	end
	-- the window: the shell, the player's portrait in its ring; no title (the game's window has none: the names)
	local art = List(f.NineSlice, f.Bg, f.TopTileStreaks, tc, _G.TradeRecipientBG, _G.TradeRecipientLeftBorder,
		_G.TradeRecipientBotLeftCorner, corner)   -- (the ones this client has: a nil would end the list)
	for _, region in ipairs(InsetArt(f.Inset or _G.TradeFrameInset)) do
		art[#art + 1] = region
	end
	local d = Kit.BookWindow.Dress(f, { which = "standard", face = Portrait(f), close = f.CloseButton or _G.TradeFrameCloseButton,
		green = { trade }, crimson = { cancel }, label = BK.LABEL_ROLE, art = art, wear = wear,
		-- (the brain's review, 2026-12-09: the bottom buttons stood on the painting's foot rail -- the page's foot 6.9 units
		-- over the window's lower edge, the game's buttons 4 to 5 over it) the painting's foot 6 units lower: the buttons
		-- on the stone, about 3 clear of the rail
		foot = 6 })
	if not d then
		Book.built = false
		return
	end
	Book.dress = d
	-- our own frame over the window's parts (the divider, the glows, the ticks, the names): under the other player's
	-- portrait (its overlay stands at level 550), never taking the mouse
	local front = CreateFrame("Frame", nil, f)
	front:SetAllPoints(f)
	front:EnableMouse(false)
	front.ignoreInLayout = true
	Book.front = front
	-- the other player's ring: on their portrait's own frame, under the portrait (ARTWORK 1; the game's corner, 2, faded)
	if overlay and rp then
		local ring = G.Ring(overlay, "ARTWORK", 0)
		ring.tex.ignoreInLayout = true   -- (the overlay is a ResizeLayoutFrame: never part of its size)
		Book.ring = ring
	end
	-- the names: ours on the cloth, the game's faded
	for _, side in ipairs(SIDES) do
		local fs = _G[side.name]
		if fs then
			local own = front:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			own:SetJustifyH("CENTER")
			own:SetWordWrap(false)
			Book.names[#Book.names + 1] = { side = side.key, fs = fs, own = own }
			Book.Fade(fs)
			hooksecurefunc(fs, "SetText", function()
				if Book.active then
					Book.Names()
				end
			end)
		end
	end
	-- the money: the plate on each box (the boxes' own art faded); the other player's amounts inked on it
	for _, name in ipairs({ "TradePlayerInputMoneyInset", "TradeRecipientMoneyInset" }) do
		local box = _G[name]
		if box then
			FadeAll(InsetArt(box))
			local m = G.Money(box, "BACKGROUND", 2)
			Book.money = Book.money or {}
			Book.money[#Book.money + 1] = { plate = m, box = box }
		end
	end
	FadeAll(Textures(_G.TradeRecipientMoneyBg))
	local mf = _G.TradeRecipientMoneyFrame
	for _, key in ipairs({ "GoldButton", "SilverButton", "CopperButton" }) do
		local b = mf and (mf[key] or _G["TradeRecipientMoneyFrame" .. key])
		local fs = b and b.GetFontString and b:GetFontString()
		if fs then
			Book.inked[#Book.inked + 1] = { fs = fs, role = "auto" }
		end
	end
	-- the game's accepted lights: ours in their place
	for _, hname in ipairs({ "TradeHighlightPlayer", "TradeHighlightRecipient", "TradeHighlightPlayerEnchant",
		"TradeHighlightRecipientEnchant" }) do
		FadeAll(Textures(_G[hname]))
	end
	-- each side
	for _, side in ipairs(SIDES) do
		local top, low = _G[side.list], _G[side.enchant]
		Kit:BookControl("inset", top)
		Kit:BookControl("inset", low)
		if top and low then
			-- its panel: the two insets as one (the glow's bright line on its edges, the tick at its top right)
			local panel = Slot(front)
			panel:SetPoint("TOPLEFT", top, "TOPLEFT")
			panel:SetPoint("BOTTOMRIGHT", low, "BOTTOMRIGHT")
			local glow = G.Glow(front, "ARTWORK", 0)
			glow:Lay(panel)
			glow:SetShown(false)
			local tick = G.Tick(front, "ARTWORK", 2)
			tick:SetPoint("CENTER", panel, "TOPRIGHT", -BK.TICK_IN, -BK.TICK_IN)
			tick:Hide()
			Book.glows[side.key] = { glow = glow, tick = tick }
		end
		-- the rows: the item card under each row's name, the brass square on its button
		for i = 1, ITEMS do
			local row = _G[side.items .. i]
			local button = Part(row, "ItemButton", "ItemButton")
			if row and button then
				FadeAll(List(Part(row, "SlotTexture", "SlotTexture"), Part(row, "NameFrame", "NameFrame")))
				local card = G.Card(row, "BACKGROUND", -2)   -- (under the row's name, BACKGROUND 0)
				Book.cards[#Book.cards + 1] = { card = card, row = row }
				Pointer(card, button)
				-- (the square's brass round the button, under its full-size icon: o.around)
				Kit:BookControl("square", button, { around = true })
			end
		end
	end
	-- the divider between the sides
	local rail = Slot(front)
	rail:SetPoint("TOP", f, "TOPLEFT", BK.DIV_X, -BK.DIV_TOP)
	rail:SetPoint("BOTTOM", f, "TOPLEFT", BK.DIV_X, -BK.DIV_FOOT)
	rail:SetWidth(1)
	Book.divider = G.Divider(front, "ARTWORK", 1)
	Book.divider:Lay(rail)
	-- Trade and Cancel on their plates
	Kit:BookControl("button", trade)
	Kit:BookControl("button", cancel)
	-- the game's own changes: a side's acceptance
	if type(rawget(_G, "TradeFrame_SetAcceptState")) == "function" then
		hooksecurefunc("TradeFrame_SetAcceptState", function()
			if Book.active then
				Book.Glows()
			end
		end)
	end
end

function Book.Levels()
	local f = Window()
	local ok, fl = pcall(f.GetFrameLevel, f)
	if ok and not Secret(fl) then
		Book.front:SetFrameLevel(fl + 6)   -- (over the rows, 1, and their item buttons, raised by two)
	end
end

function Book.Ink(on)
	local QI = MelloUI.QuestInk
	if not QI then
		return
	end
	for _, e in ipairs(Book.inked) do
		if on then
			QI.WatchColour(e.fs)
			QI.Ink(e.fs, e.role)
		else
			QI.Plain(e.fs, true)
		end
	end
end

-- (the names again a frame later: the shell lays the window after its show, our ring after the overlay's layout)
local BookLater = Shared("Book's names a frame later", function()
	if Book.active then
		Book.Names()
	end
end, "timer")

function Book.Refresh()
	if not Book.active then
		return
	end
	Kit:NextFrame(Book, BookLater)
	Book.Levels()
	for _, e in ipairs(Book.cards) do
		local ok, h = pcall(e.row.GetHeight, e.row)
		h = ok and MelloUI.Safe.Number(h)
		if h and h > 0 then
			e.card:Lay(e.row, h)
		end
	end
	for _, m in ipairs(Book.money or {}) do
		m.plate:Lay(m.box)
	end
	local _, rp = RecipientParts(Window())
	if Book.ring and rp then
		local ok, w = pcall(rp.GetWidth, rp)
		w = ok and MelloUI.Safe.Number(w)
		if w and w > 0 then
			Book.ring:Lay(rp, w)
		end
	end
	Book.Glows()
	Book.Names()
end

local function ShowOwn(on)
	Book.front:SetShown(on)
	for _, e in ipairs(Book.cards) do
		e.card:SetShown(on)
	end
	for _, m in ipairs(Book.money or {}) do
		m.plate:SetShown(on)
	end
	if Book.ring then
		Book.ring:SetShown(on)
	end
end

function Book.Activate(f)
	Book.Build(f)
	if not Book.dress then
		return false
	end
	Book.active = true
	for _, obj in ipairs(Book.faded) do
		Kit:Fade(obj)
	end
	ShowOwn(true)
	Book.dress:Enable()
	Book.Ink(true)
	for _, e in ipairs(Book.names) do
		e.typed, e.text, e.room = nil, nil, nil
	end
	Book.Refresh()
	return true
end

function Book.Deactivate()
	Book.active = false
	if not (Book.built and Book.dress) then
		return
	end
	Book.dress:Disable()
	ShowOwn(false)
	for _, obj in ipairs(Book.faded) do
		Kit:Unfade(obj)
	end
	Book.Ink(false)
end

--------------------------------------------------------------------------------
-- Building, switching on and off
--------------------------------------------------------------------------------
local function Build()
	local f = Window()
	if not f then
		return
	end
	skin = skin or { reps = {}, followers = {} }
	if skin.built then
		return
	end
	skin.built = true

	-- the other player's ring first (see above), then the shell: outer rail,
	-- one page stone, the player's ring, the title plate on the rail, the
	-- close button
	SkinRecipientRing(f)
	-- (0.20.1, as the merchant and the mailbox -- the user's pick "Mixed": the two sides' slots, the money boxes and
	-- Trade / Cancel fill the window to its edges -- the double rail lies round it, `outward`)
	local ring = Kit:SkinWindowShell(f, Replace, skin, { portrait = Portrait(f), bg = "UI-Background-Rock", outward = true })
	SkinPortrait(f, ring)
	CollectNames()

	-- the big inset faded, the other side's white wash with it (its list box
	-- is the dark panel now), then each side's boxes and rows
	for _, region in ipairs(InsetArt(f.Inset or _G.TradeFrameInset)) do
		FadeArt(region)
	end
	FadeArt(_G.TradeRecipientBG)
	for _, side in ipairs(SIDES) do
		SkinListBox(f, _G[side.list], side.key, "items")
		SkinListBox(f, _G[side.enchant], side.key, "enchant")
		for i = 1, ITEMS do
			SkinItem(_G[side.items .. i])
		end
	end
	SkinDivider(f)
	SkinMoney(f)
	SkinButtons()
end

-- Refresh's pass a frame later, once the window is laid out (made once:
-- Kit:NextFrame runs it once however often it was asked -- audit, 2026-09-24;
-- timed on this window's own /melloperf row, not the Kit's timer -- review)
local RefreshLater = Shared("Refresh a frame later", function()
	local f = Window()
	if active and f and f:IsShown() then
		FitPortraits()
		PlaceTitle()
		for _, entry in ipairs(rims) do
			FitIconRim(entry)
		end
	end
end, "timer")

-- After every show and every game refresh: what the game re-laid or
-- re-showed since (the portraits, the plate and the names, the cards' tints,
-- the rims' states, the boxes' levels).
local function Refresh()
	local f = Window()
	if Book.active then
		Book.Refresh()   -- (2.1.117: the Book's look)
		return
	end
	if not (active and skin and f) then
		return
	end
	for _, entry in ipairs(skin.followers) do
		entry.rep:SetShown(entry.region:IsShown())
	end
	for _, box in ipairs(insets) do
		KeepUnder(f, box.inset)
	end
	for _, entry in ipairs(cards) do
		ReadTint(entry)
	end
	for _, entry in ipairs(rims) do
		FitIconRim(entry)
		UpdateRim(entry)
	end
	FitPortraits()
	PlaceTitle()
	-- once laid out (a frame after it shows): the portraits, the title and
	-- the rims again -- one pass pending at a time
	Kit:NextFrame(skin, RefreshLater)
end

local function Activate()
	if active or not Window() then
		return
	end
	if Book.On() and Book.Activate(Window()) then
		-- (2.1.117) the Book's look in the kit's place
		active = true
		return
	end
	Build()
	if not skin then
		return
	end
	active = true
	for _, rep in ipairs(skin.reps) do
		rep:Enable()
	end
	for _, obj in ipairs(fadedArt) do
		Kit:Fade(obj)
	end
	for _, entry in ipairs(cards) do
		PaintCard(entry)
	end
	local corner, cut = skin.recipientCorner, skin.recipientCut
	if corner and cut then
		pcall(corner.AddMaskTexture, corner, cut)
	end
	PlateTitle(true)
	Refresh()
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	if Book.active then
		Book.Deactivate()
		return
	end
	if skin then
		for _, rep in ipairs(skin.reps) do
			rep:Disable()
		end
	end
	for _, obj in ipairs(fadedArt) do
		Kit:Unfade(obj)
	end
	for _, entry in ipairs(cards) do
		PaintCard(entry)   -- (off: both faces hidden)
	end
	local corner, cut = skin and skin.recipientCorner, skin and skin.recipientCut
	if corner and cut then
		pcall(corner.RemoveMaskTexture, corner, cut)
	end
	PlateTitle(false)
	-- (the rings' onDisable put the portraits back, the title plate its own
	-- string; the names are ours to put back)
	RestoreNames()
end

-- (user, 2026-09-24: "dress rarely used windows on first open") nothing of
-- the look is made while the window has never been shown this session: its
-- first show dresses it (the OnShow hook below), a window already open when
-- the module comes on (a reload with it open) at once. Once made, the skin
-- stays for the session and is only switched on and off.
local function Built()
	return (skin ~= nil and skin.built == true) or Book.built == true
end

local function Sync()
	local f = Window()
	if M.isEnabled and f then
		if Built() or IsOpen(f) then
			Activate()
		end
	else
		Deactivate()
	end
end

-- (geometry of the window's children changes here: out of combat only)
local function SyncSafe()
	Kit:WhenOutOfCombat(Sync)
end

-- The module switch and a dressed window go through SyncSafe, as always; the
-- first dress runs at once, in combat too, so the first frame the window
-- draws is already dressed. The dress makes frames and textures of our own
-- and moves only the game's textures and strings (the portraits, the two
-- names), never a protected frame -- the item buttons are never moved, the
-- forbidden money input is never reached: nothing in it is refused in combat.
local function SyncOrDress()
	if Built() then
		SyncSafe()
	else
		Sync()
	end
end

local function Hook()
	local f = Window()
	if hooked or not f then
		return
	end
	hooked = true
	Perf.HookScript(f, "OnShow", function()
		if M.isEnabled and not active then
			SyncOrDress()
		end
		Refresh()
	end)
	-- the game's own refresh (both portraits, both names, every row: on
	-- TRADE_SHOW / TRADE_UPDATE)
	if type(_G.TradeFrame_Update) == "function" then
		hooksecurefunc("TradeFrame_Update", Refresh)
	end
end

function M:OnEnable(db)
	self.db = db
	if Window() then
		Hook()
		SyncOrDress()
	end
end

function M:OnDisable()
	SyncSafe()
end

--------------------------------------------------------------------------------
-- /tradedump [frames | reps | regions]: with no mode, what the skin found and
-- dressed (every part, found or not, and its state: the shell, the portraits
-- against the medallion, the names on the plate and their font, the boxes,
-- every row, the divider, the money, the buttons) and the window's own
-- regions and children; the modes are Kit:DumpWindow's. Opens the copy window.
--------------------------------------------------------------------------------
local function Label(obj)
	if not obj then
		return "nil"
	end
	local n = NameOf(obj)
	if n then
		return n
	end
	local ok, d = pcall(function() return obj:GetDebugName() end)
	if ok and type(d) == "string" and not Secret(d) then
		return d
	end
	return "[unnamed]"
end

local function Found(label, obj, more)
	MelloUI:Print("  %-28s %s%s", label, obj and Label(obj) or "-- not found", more or "")
end

local function Shown(obj)
	local ok, s = pcall(obj.IsShown, obj)
	return (ok and not Secret(s)) and tostring(s) or "?"
end

local function Dressed(obj)
	return tostring(obj ~= nil and repOf[obj] ~= nil and repOf[obj] ~= false)
end

local function FadedState(obj)
	if not obj then
		return "-"
	end
	return Kit.faded[obj] and "faded" or (done[obj] and "known, not faded" or "untouched")
end

local function Num(v)
	return (type(v) == "number" and not Secret(v)) and string.format("%.0f", v) or "?"
end

local function Text(fs)
	local ok, t = pcall(fs.GetText, fs)
	return (ok and type(t) == "string" and not Secret(t)) and t or "?"
end

local function Face(fs)
	local ok, face, size = pcall(fs.GetFont, fs)
	if ok and type(face) == "string" and not Secret(face) then
		return string.format("%s %s", face:match("([^\\/]+)$") or face, Num(size))
	end
	return "?"
end

-- a region's rect relative to the window's top-left corner
local function RelRect(region, f)
	local l, r = EdgeX(region, "left", f), EdgeX(region, "right", f)
	local ok, top, ftop, rs, ws = pcall(function() return region:GetTop(), f:GetTop(), region:GetEffectiveScale(), f:GetEffectiveScale() end)
	if not (l and r and ok and top and ftop and rs and ws) or Secret(top) or Secret(ftop) or Secret(rs) or Secret(ws) or ws == 0 then
		return "(not laid out)"
	end
	return string.format("x %.0f..%.0f, top %.0f", l, r, top * rs / ws - ftop)
end

local function DumpPortrait(label, portrait, ring, f)
	if not portrait then
		Found(label, nil)
		return
	end
	local okT, file = pcall(portrait.GetTexture, portrait)
	local okS, w, h = pcall(portrait.GetSize, portrait)
	local rw
	if ring and ring.tex then
		local okW, v = pcall(ring.tex.GetWidth, ring.tex)
		rw = okW and v or nil
	end
	local medallion = (type(rw) == "number" and not Secret(rw)) and rw * 0.759 or nil
	Found(label, portrait, string.format(" file %s, size %s x %s, medallion %s, fitted %s, ring %s (%s), disc %s",
		(okT and not Secret(file)) and tostring(file) or "?", okS and Num(w) or "?", okS and Num(h) or "?",
		medallion and string.format("%.0f", medallion) or "?", tostring(portraitSavedOf[portrait] ~= nil),
		ring and "kit" or "none", (ring and ring.tex) and RelRect(ring.tex, f) or "-", tostring(ring ~= nil and ring.disc ~= nil)))
end

local function DumpShell(f)
	local okLv, lv = pcall(f.GetFrameLevel, f)
	MelloUI:Print("TradeFrame: shown %s, level %s, kit %s, reps %d, followers %d, faded art %d", Shown(f),
		okLv and Num(lv) or "?", active and "on" or "off", skin and #skin.reps or 0, skin and #skin.followers or 0, #fadedArt)
	Found("outer rail (NineSlice)", f.NineSlice, f.NineSlice and (" layout " .. tostring(f.NineSlice.layoutType)) or " (an older frame: no shell)")
	Found("page stone (Bg)", f.Bg, f.Bg and (" " .. FadedState(f.Bg)) or nil)
	local page
	for _, rep in ipairs(skin and skin.reps or {}) do
		if rep.key == "UI-Background-Rock" then
			page = rep
		end
	end
	local pageRect = page and (page.inner or page.object)
	Found("page picture", pageRect, pageRect and (" " .. RelRect(pageRect, f) .. ", shown " .. Shown(page.object)) or nil)
	DumpPortrait("player portrait", Portrait(f), skin and skin.ring, f)
	local _, rp = RecipientParts(f)
	DumpPortrait("other player's portrait", rp, skin and skin.recipientRing, f)
	local rep = TitleRep()
	Found("title plate", rep and rep.object, rep and (" shown " .. Shown(rep.object) .. ", " .. RelRect(rep.object, f)) or nil)
	local tt = f.TitleContainer and f.TitleContainer.TitleText
	Found("title container text", tt, tt and (" '" .. Text(tt) .. "' (this window's title is the two names)") or nil)
	for _, side in ipairs(SIDES) do
		local fs = _G[side.name]
		Found(side.key .. " name", fs, fs and string.format(" '%s', %s, face %s, title face %s", Text(fs), RelRect(fs, f), Face(fs),
			tostring(fontSavedOf[fs] ~= nil)) or nil)
	end
end

local function DumpParts(f)
	local main = f.Inset or _G.TradeFrameInset
	Found("big inset (faded)", main, main and (" art " .. FadedState(main.Bg) .. ", shown " .. Shown(main)) or nil)
	Found("other side's wash", _G.TradeRecipientBG, _G.TradeRecipientBG and (" " .. FadedState(_G.TradeRecipientBG)) or nil)
	for _, side in ipairs(SIDES) do
		for _, key in ipairs({ "list", "enchant" }) do
			local inset = _G[side[key]]
			Found(side.key .. " " .. key .. " box", inset, inset and string.format(" dressed %s, dim %s", Dressed(inset),
				tostring(repOf[inset] and repOf[inset].skin and repOf[inset].skin.dimFill ~= nil)) or nil)
		end
		for i = 1, ITEMS do
			local item = _G[side.items .. i]
			local card
			for _, entry in ipairs(cards) do
				if entry.item == item then
					card = entry
				end
			end
			local button = Part(item, "ItemButton", "ItemButton")
			local qb = button and button.IconBorder
			Found(side.key .. " row " .. i, item, item and string.format(" rim %s, card %s%s, square %s, quality border %s",
				Dressed(button), tostring(card ~= nil), card and (card.red and " (red: unusable)" or " (plain)") or "",
				FadedState(Part(item, "SlotTexture", "SlotTexture")), qb and ("shown " .. Shown(qb)) or "none") or nil)
		end
		local label = _G[side.label]
		Found(side.key .. " enchant label", label, label and (" '" .. Text(label) .. "'") or nil)
		MelloUI:Print("  %-28s %s", side.key .. " money", moneyNotes[side.key] or "not dressed")
	end
	Found("divider", _G.TradeRecipientLeftBorder, (skin and skin.divider) and (" -> pane divider, shown " .. Shown(skin.divider.object)) or " (not dressed)")
	Found("player money input", _G.TradePlayerInputMoneyFrame, " reachable " .. tostring(Reachable(_G.TradePlayerInputMoneyFrame)))
	Found("other player's money", _G.TradeRecipientMoneyFrame)
	for _, bname in ipairs({ "TradeFrameTradeButton", "TradeFrameCancelButton" }) do
		local b = _G[bname]
		local okE, enabled = false, nil
		if b then
			okE, enabled = pcall(b.IsEnabled, b)
		end
		Found("button", b, b and string.format(" red plate %s, enabled %s", Dressed(b), (okE and not Secret(enabled)) and tostring(enabled) or "?") or nil)
	end
	for _, hname in ipairs({ "TradeHighlightPlayer", "TradeHighlightRecipient", "TradeHighlightPlayerEnchant", "TradeHighlightRecipientEnchant" }) do
		Found("acceptance glow (game's)", _G[hname], _G[hname] and (" shown " .. Shown(_G[hname])) or nil)
	end
	MelloUI:Print("  tabs: none on this window (one page, one page picture: above)")
	MelloUI:Print("  inked strings: none (no parchment on this window)")
	MelloUI:Print("  rims %d, cards %d, list boxes %d, coin plates %d, edit plates %d, red plates %d",
		stats.items, stats.cards, stats.insets, stats.plates, stats.edits, stats.buttons)
end

local function DumpOwn(frame)
	for _, region in ipairs({ frame:GetRegions() }) do
		local kind = region:GetObjectType()
		local okL, layer = pcall(region.GetDrawLayer, region)
		local art = ""
		if kind == "Texture" then
			art = tostring(Kit:ArtKey(region) or "?") .. (pieceOf[region] and " (kit)" or "")
		elseif kind == "FontString" then
			art = "text: " .. Text(region):sub(1, 40)
		end
		local okA, alpha = pcall(region.GetAlpha, region)
		MelloUI:Print("  region %s %s %s %s alpha %s shown %s", kind, Label(region), okL and tostring(layer) or "?", art,
			(okA and not Secret(alpha)) and string.format("%.2f", alpha) or "?", Shown(region))
	end
	for _, child in ipairs({ frame:GetChildren() }) do
		-- (a forbidden child -- the player's money input -- answers nothing)
		local ok = pcall(function()
			local okLv, lv = pcall(child.GetFrameLevel, child)
			MelloUI:Print("  child %s %s level %s shown %s%s", tostring(child:GetObjectType()), Label(child),
				okLv and Num(lv) or "?", Shown(child), repOf[child] ~= nil and " (dressed)" or "")
		end)
		if not ok then
			MelloUI:Print("  child [forbidden to addons]")
		end
	end
end

SLASH_MELLOTRADEDUMP1 = "/tradedump"
SlashCmdList.MELLOTRADEDUMP = function(msg)
	msg = ((msg or ""):lower()):match("^%s*(.-)%s*$")
	local f = Window()
	MelloUI:ClearLog()
	if f and not Built() then
		-- (dressed on its first open: until then the game's window as it is)
		MelloUI:Print("/tradedump: TradeFrame is not dressed yet (%s)", M.isEnabled
			and "the kit dresses it the first time it opens this session: open a trade, then try again" or "the Trade Kit is off")
	end
	if not f then
		MelloUI:Print("/tradedump: no TradeFrame: not on this client (the module does nothing)")
	elseif msg == "" then
		DumpShell(f)
		DumpParts(f)
		MelloUI:Print("TradeFrame's own regions and children:")
		DumpOwn(f)
	else
		-- frames / reps / regions (the visible game textures): the Kit's dump
		Kit:DumpWindow(f, skin, msg ~= "regions" and msg or nil)
	end
	MelloUI:ShowLog("tradedump " .. msg)
end
