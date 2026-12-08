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
-- The Book's look (2.1.117, the user's pick "Trade A"): with the Character
-- Book's HUD look on (Kit.BookHud), the window wears the Book's art instead
-- of the kit (Book, below): the Book's iron frame on cracked stone, the red
-- banner with Trade, a brass ring with a name plate for each player, money
-- plates, a parchment panel per side with the Book's item slots and ink
-- rules, the brass rule over "will not be traded", the red Trade / Cancel
-- plates and a gold glow round a side that has accepted (shown from the
-- game's own TradeHighlight frames, TradeFrame_SetAcceptState). Its art is
-- Media/Hud (Tools/make_book_hud.py); the same post-hooks, no keys written
-- onto the game's frames.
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
-- (2.1.117; the user's pick "Trade A" of docs/plans/hud-trade-oldschool.md, 2026-12-07, its sketch approved) The
-- Book's look (Kit.BookHud: Media/Hud's pieces, Tools/make_book_hud.py) on the game's own layout, in the place of the
-- kit's (Build below: that look stays for a client without the Book's art):
--   the frame      trade.tga's nine round the window, its rail a little outside it, its stone between
--   the banner     the crimson cloth over the top rail, Trade on it (a string of our own, the title face)
--   the rings      the Book's ring in the top band for each side, its portrait in it (the game's place kept in
--                  Kit.portraitSavedOf, put back by Kit:UnfitPortrait), the name plate right of it with the game's
--                  name string on it (the title face; its place, width and font put back)
--   the money      a money plate under each side's coins (the player's boxes keep their own art: the game forbids
--                  them to addons)
--   the panels     each side's parchment over its two insets, an ink line under the first five rows, the brass rule
--                  over the seventh; the names inked by their game colours (QuestInk), "Will not be traded" faint
--   the slots      the Book's slot frame round each item button, its lit ring while the slot holds an item
--   the divider    the iron rail between the sides
--   the glow       the gold light round a side's panel while it has accepted (the game's highlight faded)
--   the buttons    Trade / Cancel on the Book's crimson plates (rest, under the mouse, pressed, off), the close the
--                  Book's painted one
-- The game's art under them faded. Nothing of the game's re-scripted: HookScript on its buttons, post-hooks of the
-- game's trade functions; every texture ours, on two frames of our own (`back` one level under the window: under its
-- rows and strings; `front` over the other player's portrait overlay).
--------------------------------------------------------------------------------
local Book = { faded = {}, inked = {}, slots = {}, buttons = {}, glows = {}, rings = {}, insets = {} }
-- the sketch's numbers, in UI units from the window's top left (the game's layout, 344 x 446)
local BK = {
	GROW = { 5, 5, 5, 3.3 },                    -- the frame's rail past the window (left, top, right, bottom)
	PANEL = { 162, 335 },                       -- a side's panel (the game's two insets as one; TradeFrame.xml)
	GLOW_CORNER = 16.7, GLOW_OUT = 2.7,         -- the glow's corner, and how far it stands round its panel
	DIV_X = 170.5, DIV_W = 8.6, DIV_Y = 8.3,    -- the divider's middle, its width, its ends in from the top and foot
	RING = 38.3, RING_Y = 8.3, FACE = 30.5,     -- a ring (its top under the window's), the portrait in it
	RING_X = { player = 6, recipient = 177 },
	PLATE_X = 36.7, PLATE_Y = 9.2, PLATE_W = 108, PLATE_H = 20,   -- the name plate, from its ring's top left
	BANNER_W = 190, BANNER_Y = 2.5, TITLE_Y = 1.7,   -- the banner's width and its middle over the window's top; the title
	LINE_W = 136, LINE_H = 2.5, LINE_DX = 1.7, LINE_DY = 3.5,   -- the ink line, its middle under a row's foot
	-- the brass rule, its middle over the seventh row: on the line between the two insets, over the game's "Will not
	-- be traded" (the sketch's lay of it, under that line, ran through the game's label)
	RULE_W = 150, RULE_H = 6.7, RULE_DX = -6, RULE_DY = 21,
	SLOT = { 2.96, 3.26, 2.96, 2.2 },           -- the slot frame round an item button (its well on the button)
	LIT = { 1, 0.75 },                          -- the lit ring round the slot frame
	MONEY_H = 20,
	BUTTON_H = 24,
	CLOSE = 26,
	NAME_PAD = 6,
}

function Book.On()
	local BH = Kit.BookHud
	return type(BH) == "table" and BH.On() and true or false
end

-- three regions for a piece cut in three (Kit.BookHud's)
local function Three(host, layer, sub)
	return Kit.BookHud.NewThree(host, layer, sub)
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

-- the textures among a frame's regions (all of them, or one draw layer's) added to list; none of ours
local function TexturesOf(list, layer, ...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if IsTexture(region) and not pieceOf[region] and (layer == nil or region:GetDrawLayer() == layer) then
			list[#list + 1] = region
		end
	end
	return list
end

local function Textures(frame)
	if frame and frame.GetRegions then
		return TexturesOf({}, nil, frame:GetRegions())
	end
	return {}
end

-- a place of our own to lay a three-slice on (anchored by, never drawn)
local function Slot(host)
	local t = host:CreateTexture(nil, "BACKGROUND", nil, -8)
	t:Hide()
	return t
end

-- a button of the game's on the Book's crimson plate: its own art faded, our plate under its label
local TB_REST = "tbtn_rest"
function Book.Plate(entry)
	local BH = Kit.BookHud
	local b = entry.button
	local okE, enabled = pcall(b.IsEnabled, b)
	local piece = (okE and not Secret(enabled) and not enabled) and "tbtn_off"
		or entry.down and "tbtn_pressed" or entry.over and "tbtn_lit" or TB_REST
	if piece == entry.piece then
		return
	end
	entry.piece = piece
	local rw, rh = BH.Px(TB_REST)
	local pw, ph = BH.Px(piece)
	local k = BK.BUTTON_H / rh
	BH.LayThree(entry.plate, piece, b, ph * k, (pw - rw) / 2 * k)
end

function Book.Button(b)
	if not b or Book.buttons[b] then
		return
	end
	local entry = { button = b, plate = Three(Book.back, "ARTWORK", 5) }
	Book.buttons[b] = entry
	Book.buttons[#Book.buttons + 1] = entry
	local fade = List(b.Left, b.Middle, b.Right)
	FadeAll(TexturesOf(fade, "HIGHLIGHT", b:GetRegions()))
	local QI = MelloUI.QuestInk
	if QI then
		QI.noInk[b] = true
	end
	local function On(key, value)
		return function()
			entry[key] = value
			if Book.active then
				Book.Plate(entry)
			end
		end
	end
	Perf.HookScript(b, "OnEnter", On("over", true))
	Perf.HookScript(b, "OnLeave", On("over", false))
	Perf.HookScript(b, "OnMouseDown", On("down", true))
	Perf.HookScript(b, "OnMouseUp", On("down", false))
end

-- the game's portrait in our ring (its place kept where Kit:FitPortrait keeps it: Kit:UnfitPortrait puts it back)
function Book.Face(portrait, ring)
	if not (portrait and ring) then
		return
	end
	if not Kit.portraitSavedOf[portrait] then
		local points = {}
		local okN, n = pcall(portrait.GetNumPoints, portrait)
		if not okN or Secret(n) then
			return
		end
		for i = 1, n do
			points[i] = { portrait:GetPoint(i) }
		end
		local okS, w, h = pcall(portrait.GetSize, portrait)
		if not okS or Secret(w) or Secret(h) then
			return
		end
		Kit.portraitSavedOf[portrait] = { points = points, w = w, h = h }
	end
	portrait:ClearAllPoints()
	portrait:SetPoint("CENTER", ring, "CENTER")
	portrait:SetSize(BK.FACE, BK.FACE)
end

function Book.Faces()
	local f = Window()
	local _, rp = RecipientParts(f)
	Book.Face(Portrait(f), Book.rings.player)
	Book.Face(rp, Book.rings.recipient)
end

-- each side's slots: the lit ring while it holds an item (the game's own answer, read safe)
local ITEM_INFO = { player = "GetTradePlayerItemInfo", recipient = "GetTradeTargetItemInfo" }
function Book.Slots()
	for _, s in ipairs(Book.slots) do
		local fn = rawget(_G, ITEM_INFO[s.side])
		local held = false
		if fn then
			local ok, _, texture = pcall(fn, s.id)
			held = ok and texture ~= nil and not Secret(texture)
		end
		s.lit:SetShown(held)
	end
end

-- each side's glow while it has accepted (the game's highlights, shown and hidden by the game)
function Book.Glows()
	for key, g in pairs(Book.glows) do
		local h = _G[key == "player" and "TradeHighlightPlayer" or "TradeHighlightRecipient"]
		g.t:SetShown(h ~= nil and IsOpen(h))
	end
end

function Book.Levels()
	local f = Window()
	local ok, fl = pcall(f.GetFrameLevel, f)
	if not ok or Secret(fl) then
		return
	end
	Book.back:SetFrameLevel(math.max(0, fl - 1))
	local overlay = f.RecipientOverlay
	local okO, ol = false, nil
	if overlay then
		okO, ol = pcall(overlay.GetFrameLevel, overlay)
	end
	Book.front:SetFrameLevel(math.max(fl, (okO and not Secret(ol)) and ol or 0) + 2)
end

function Book.Build(f)
	if Book.built then
		return
	end
	Book.built = true
	local BH = Kit.BookHud
	local back = CreateFrame("Frame", nil, f)
	back:SetAllPoints(f)
	back:EnableMouse(false)
	Book.back = back
	local front = CreateFrame("Frame", nil, f)
	front:SetAllPoints(f)
	front:EnableMouse(false)
	Book.front = front
	-- the frame
	local frame = BH.NewNine(back, "BACKGROUND", 0)
	frame.box:SetPoint("TOPLEFT", f, "TOPLEFT", -BK.GROW[1], BK.GROW[2])
	frame.box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", BK.GROW[3], -BK.GROW[4])
	Book.frame = frame
	-- the divider
	local div = Slot(back)
	div:SetPoint("TOP", f, "TOPLEFT", BK.DIV_X, -BK.DIV_Y)
	div:SetPoint("BOTTOM", f, "BOTTOMLEFT", BK.DIV_X, BK.DIV_Y)
	div:SetWidth(BK.DIV_W)
	BH.LayThreeDown(Three(back, "ARTWORK", 3), "divider", div, BK.DIV_W)
	-- the banner and its title
	local banner = front:CreateTexture(nil, "ARTWORK", nil, 3)
	BH.Whole(banner, "banner")
	local pw, ph = BH.Px("banner")
	banner:SetSize(BK.BANNER_W, BK.BANNER_W * ph / pw)
	banner:SetPoint("CENTER", f, "TOP", 0, BK.BANNER_Y)
	local title = front:CreateFontString(nil, "OVERLAY")
	title:SetFontObject("GameFontNormalLarge")
	title:SetPoint("CENTER", banner, "CENTER", 0, BK.TITLE_Y)
	title:SetText(type(_G.TRADE) == "string" and _G.TRADE or "Trade")
	Kit:TitleFont(title, true)
	Book.title = title
	-- the close: the Book's painted one over the game's (its art faded)
	local close = f.CloseButton or _G.TradeFrameCloseButton
	if close then
		local disc = front:CreateTexture(nil, "ARTWORK", nil, 4)
		BH.Whole(disc, "close")
		disc:SetSize(BK.CLOSE, BK.CLOSE)
		disc:SetPoint("CENTER", close, "CENTER")
		local lit = front:CreateTexture(nil, "ARTWORK", nil, 5)
		lit:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")   -- (the Book's own close's light)
		lit:SetBlendMode("ADD")
		lit:SetAllPoints(disc)
		lit:Hide()
		FadeAll(List(close.GetNormalTexture and close:GetNormalTexture(), close.GetPushedTexture and close:GetPushedTexture(),
			close.GetHighlightTexture and close:GetHighlightTexture(), close.GetDisabledTexture and close:GetDisabledTexture()))
		Perf.HookScript(close, "OnEnter", function() lit:SetShown(Book.active) end)
		Perf.HookScript(close, "OnLeave", function() lit:Hide() end)
	end
	-- the game's own frame, its insets, the other side's wash and rail, its portrait corner
	FadeAll(List(f.Bg, f.TopTileStreaks, _G.TradeRecipientBG, _G.TradeRecipientLeftBorder, _G.TradeRecipientBotLeftCorner))
	FadeAll(Textures(f.NineSlice))
	FadeAll(InsetArt(f.Inset or _G.TradeFrameInset))
	local _, _, corner = RecipientParts(f)
	Book.Fade(corner)
	for _, name in ipairs({ "TradePlayerInputMoneyInset", "TradeRecipientMoneyInset" }) do
		FadeAll(InsetArt(_G[name]))
	end
	local bar = _G.TradeRecipientMoneyBg
	FadeAll(List(Part(bar, "Left", "Left"), Part(bar, "Middle", "Middle"), Part(bar, "Right", "Right")))
	for _, hname in ipairs({ "TradeHighlightPlayer", "TradeHighlightRecipient", "TradeHighlightPlayerEnchant",
		"TradeHighlightRecipientEnchant" }) do
		FadeAll(Textures(_G[hname]))
	end
	-- each side
	for _, side in ipairs(SIDES) do
		local key = side.key
		-- the ring, the plate, the money
		local ring = front:CreateTexture(nil, "ARTWORK", nil, 1)
		BH.Whole(ring, "ring")
		ring:SetSize(BK.RING, BK.RING)
		ring:SetPoint("TOPLEFT", f, "TOPLEFT", BK.RING_X[key], -BK.RING_Y)
		Book.rings[key] = ring
		local plate = Slot(front)
		plate:SetPoint("TOPLEFT", ring, "TOPLEFT", BK.PLATE_X, -BK.PLATE_Y)
		plate:SetSize(BK.PLATE_W, BK.PLATE_H)
		BH.LayThree(Three(front, "ARTWORK", 2), "name", plate, BK.PLATE_H)
		Book.plates = Book.plates or {}
		Book.plates[key] = plate
		local money = key == "player" and _G.TradePlayerInputMoneyInset or bar
		if money then
			BH.LayThree(Three(back, "ARTWORK", 0), "money", money, BK.MONEY_H)
		end
		-- the panel over the two insets, its glow
		local top, foot = _G[side.list], _G[side.enchant]
		FadeAll(InsetArt(top))
		FadeAll(InsetArt(foot))
		if top and foot then
			-- (the Design Standard's art request 3: the tooltip's parchment tiled inside ChatGPT's inset outline;
			--  laid at its size by Book.Activate)
			local p = BH.NewInset(back, "BORDER", 0)
			p.box:SetPoint("TOPLEFT", top, "TOPLEFT")
			p.box:SetPoint("BOTTOMRIGHT", foot, "BOTTOMRIGHT")
			Book.insets[key] = p
			local g = BH.NewNine(back, "BORDER", 2)   -- (under the slots and lines: its middle is a faint light)
			g.box:SetPoint("TOPLEFT", top, "TOPLEFT", -BK.GLOW_OUT, BK.GLOW_OUT)
			g.box:SetPoint("BOTTOMRIGHT", foot, "BOTTOMRIGHT", BK.GLOW_OUT, -BK.GLOW_OUT)
			BH.LayNine(g, "glow", BH.NineScale("glow", BK.GLOW_CORNER))
			g.t:Hide()
			Book.glows[key] = g
		end
		-- the rows: the slot frames, the lines, the rule, the names
		for i = 1, ITEMS do
			local item = _G[side.items .. i]
			local button = Part(item, "ItemButton", "ItemButton")
			if item and button then
				FadeAll(List(Part(item, "SlotTexture", "SlotTexture"), Part(item, "NameFrame", "NameFrame"),
					button.GetNormalTexture and button:GetNormalTexture()))
				local frameTex = back:CreateTexture(nil, "ARTWORK", nil, 1)
				BH.Whole(frameTex, "slot")
				frameTex:SetPoint("TOPLEFT", button, "TOPLEFT", -BK.SLOT[1], BK.SLOT[2])
				frameTex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", BK.SLOT[3], -BK.SLOT[4])
				local lit = back:CreateTexture(nil, "ARTWORK", nil, 2)
				BH.Whole(lit, "slot_lit")
				lit:SetPoint("TOPLEFT", frameTex, "TOPLEFT", -BK.LIT[1], BK.LIT[2])
				lit:SetPoint("BOTTOMRIGHT", frameTex, "BOTTOMRIGHT", BK.LIT[1], -BK.LIT[2])
				lit:Hide()
				Book.slots[#Book.slots + 1] = { side = key, id = i, lit = lit }
				if i <= 5 then
					local line = Slot(back)
					line:SetPoint("LEFT", item, "BOTTOMLEFT", BK.LINE_DX, -BK.LINE_DY)
					line:SetSize(BK.LINE_W, BK.LINE_H)
					BH.LayThree(Three(back, "ARTWORK", 0), "line", line, BK.LINE_H)
				elseif i == ITEMS then
					local rule = Slot(back)
					rule:SetPoint("LEFT", item, "TOPLEFT", BK.RULE_DX, BK.RULE_DY)
					rule:SetSize(BK.RULE_W, BK.RULE_H)
					BH.LayThree(Three(back, "ARTWORK", 0), "brass", rule, BK.RULE_H)
				end
				local fs = _G[side.items .. i .. "Name"]
				if fs then
					Book.inked[#Book.inked + 1] = { fs = fs, role = "auto" }
				end
			end
		end
		local label = _G[side.label]
		if label then
			Book.inked[#Book.inked + 1] = { fs = label, role = "faded" }
		end
	end
	Book.Button(_G.TradeFrameTradeButton)
	Book.Button(_G.TradeFrameCancelButton)
	-- the game's own changes: an item in or out, a side's acceptance (with Trade's enabled state)
	local function Items()
		if Book.active then
			Book.Slots()
		end
	end
	for _, fname in ipairs({ "TradeFrame_UpdatePlayerItem", "TradeFrame_UpdateTargetItem" }) do
		if type(rawget(_G, fname)) == "function" then
			hooksecurefunc(fname, Items)
		end
	end
	if type(rawget(_G, "TradeFrame_SetAcceptState")) == "function" then
		hooksecurefunc("TradeFrame_SetAcceptState", function()
			if Book.active then
				Book.Glows()
				for _, entry in ipairs(Book.buttons) do
					Book.Plate(entry)
				end
			end
		end)
	end
end

-- (2.1.117, the Design Standard's "A static plate" and ChatGPT's ruling for trade's names) A name on its plate is
-- the standard's TradePlayerName: its face and size over the title face (Kit:TitleFont keeps the game's font, to hand
-- back), the primary ink of blackened iron ("it names a person"), no shadow; the game's string already stays on one
-- line and is cut with an ellipsis, and nothing shrinks it. What this changes of the game's string besides the font
-- -- its colour, its shadow's offset -- is kept in its entry for RestoreNames; a value the game keeps secret is left
-- as it is. Nothing where the standard does not answer.
function Book.NameType(entry)
	local Design = MelloUI.Design
	if entry.typed or not (type(Design) == "table" and Design.Ready and Design:Ready()) then
		return
	end
	local fs = entry.fs
	if not Design:Type(fs, "TradePlayerName") then
		return
	end
	entry.typed = true
	local r, g, b = Design:Ink("BI", "PrimaryText")
	local ok, gr, gg, gb, ga = pcall(fs.GetTextColor, fs)
	if r and ok and not (Secret(gr) or Secret(gg) or Secret(gb) or Secret(ga)) then
		entry.colour = { gr, gg, gb, ga }
		fs:SetTextColor(r, g, b, 1)
	end
	local okS, sx, sy = pcall(fs.GetShadowOffset, fs)
	if okS and not (Secret(sx) or Secret(sy)) then
		entry.shadow = { sx, sy }
		fs:SetShadowOffset(0, 0)
	end
end

-- the names on their plates (the game's strings: their places kept by CollectNames, put back by RestoreNames)
function Book.Names()
	for _, entry in ipairs(names) do
		local plate = Book.plates and Book.plates[entry.side]
		if plate then
			local fs = entry.fs
			fs:ClearAllPoints()
			fs:SetPoint("CENTER", plate, "CENTER")
			fs:SetWidth(BK.PLATE_W - 2 * BK.NAME_PAD)
			if not fontSavedOf[fs] then
				Kit:TitleFont(fs, true)
			end
			Book.NameType(entry)
		end
	end
end

function Book.Ink(on)
	local QI = MelloUI.QuestInk
	if not QI then
		return
	end
	for _, e in ipairs(Book.inked) do
		local fs = e.fs
		if on then
			QI.WatchColour(fs)
			QI.Ink(fs, e.role)
		else
			QI.Plain(fs)
			local r, g, b = QI.GameColour(fs)
			fs:SetTextColor(r, g, b)
		end
	end
end

function Book.Refresh()
	if not Book.active then
		return
	end
	Book.Levels()
	Book.Slots()
	Book.Glows()
	for _, entry in ipairs(Book.buttons) do
		Book.Plate(entry)
	end
	Book.Faces()
	Book.Names()
end

function Book.Activate(f)
	Book.Build(f)
	Book.active = true
	local BH = Kit.BookHud
	local ok, w = pcall(f.GetWidth, f)
	local d = BH.data.trade.frame
	if ok and not Secret(w) and w and w > 0 then
		BH.LayNine(Book.frame, "frame", (w + BK.GROW[1] + BK.GROW[3]) / d.w)
	end
	-- (a side's panel at its box's size; before the window has a place, at the game's own)
	for _, p in pairs(Book.insets) do
		local okW, pw = pcall(p.box.GetWidth, p.box)
		local okH, ph = pcall(p.box.GetHeight, p.box)
		if not (okW and okH) or Secret(pw) or Secret(ph) or not pw or not ph or pw <= 0 or ph <= 0 then
			pw, ph = BK.PANEL[1], BK.PANEL[2]
		end
		BH.LayInset(p, pw, ph)
	end
	for _, obj in ipairs(Book.faded) do
		Kit:Fade(obj)
	end
	CollectNames()
	Book.Ink(true)
	Book.back:Show()
	Book.front:Show()
	for _, entry in ipairs(Book.buttons) do
		entry.piece = nil
	end
	Book.Refresh()
end

function Book.Deactivate()
	Book.active = false
	if not Book.built then
		return
	end
	Book.back:Hide()
	Book.front:Hide()
	for _, obj in ipairs(Book.faded) do
		Kit:Unfade(obj)
	end
	local f = Window()
	local _, rp = RecipientParts(f)
	Kit:UnfitPortrait(Portrait(f))
	Kit:UnfitPortrait(rp)
	Book.Ink(false)
	RestoreNames()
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
	if Book.On() then
		-- (2.1.117) the Book's look in the kit's place
		active = true
		Book.Activate(Window())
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
