--------------------------------------------------------------------------------
-- MelloUI - Kit window, the painted reskin's part (one look, stage I: cut from
-- Modules/KitWindow.lua, which loads before it)
--
-- The painted dressing of an own window -- the page stone and the outer rail,
-- the ring (or the game's corner), the title plate -- handed to the shell as
-- Kit.__.ShellDress (Kit:OwnWindow runs it through shell:Kit: now while the
-- kit dresses the window, else at the first switch on); Kit:ChoicePicture, a
-- look choice's picture for the picture rows (W.PictureRow / W.PictureMenu);
-- and the nudges the painted skins move the game's controls with (Kit:Nudge,
-- Kit:ClearRails, Kit:AlignBeside, Kit:TitleWords, Kit:Shrink).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI.Kit
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local pieceNameOf = MelloUI.Kept.pieceNameOf
local pieceOf = MelloUI.Kept.pieceOf
local Num = MelloUI.Safe.Number
local Perf = MelloUI.Perf:Scope("Kit window painted")
local Secret = MelloUI.Safe.IsSecret

local PLATE_FIT, ROUND_MASK = Kit.__.ShellPlateFit, Kit.__.RoundMask   -- (KitWindow.lua's)
-- the game's portrait corner (ring.game: a window standing in for a game window, the bag window), one frame level
-- over its portrait (KitWindow.lua's LEVEL_GAME_PORTRAIT, 9)
local LEVEL_GAME_CORNER = 10
local GAME_CORNER_ATLAS = "UI-Frame-PortraitMetal-CornerTopLeft"
local GAME_CORNER_X, GAME_CORNER_Y = -13, 16   -- NineSliceLayouts' PortraitFrameTemplate TopLeftCorner

-- the short plate's title on its painted box, in the title face (2c), and
-- back on the plain plate (the rep's onEnable / onDisable)
local function Plate_OnEnable(rep)
	local fs = rep.melloTitle
	if fs and rep.strip then
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", rep.strip, "CENTER", 0, Kit:StripTextOffset(rep.strip))
		Kit:TitleFont(fs, true)
	end
end

local function Plate_OnDisable(rep)
	local fs = rep.melloTitle
	if fs then
		Kit:TitleFont(fs, false)
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", rep.melloPlate, "CENTER", 0, 0)
	end
end

--------------------------------------------------------------------------------
-- MelloUI's own windows on the Book's painting (2.1.117; docs/plans/own-windows-book.md, lever (a) of
-- docs/plans/overhaul-census.md). OPT-IN: a window NAMED in BOOK (its frame's name) wears Kit.BookWindow's dress --
-- the shell's painting (BOOK's `which`), its ring (a painted emblem where BOOK names one, else the window's own icon
-- as the ring's face: never empty), its title on the cloth, the close on the seat -- in place of the three steps
-- below; the old shell's anchors (the rock, the tint, the plate's box and edges, the close's own art) faded under it.
-- Any frame not named -- the configurator, the Book, the Backpack, MelloUI's map, every other -- takes the three
-- steps exactly as before. BOOK_READY (Kit.OwnBook.ready) is the switch: on since 2026-12-09, after the VM's game
-- showed the medallion whole, the titles clear and the question's main answer on crimson (CHECK minimap 8; the
-- suite's part f124/ownbook turns it off for its O1 and on again).
--   Kit.OwnBook.names[frameName] = { which = "dialog" | "small" | "standard", emblem = (a painted emblem's name) }
--   Kit.OwnBook.Of(frame) -> d     the Book dress of a named own window (nil: today's dress)
--------------------------------------------------------------------------------
local BOOK_READY = true
local OB = { ready = BOOK_READY, dressOf = setmetatable({}, { __mode = "k" }), names = {
	-- (in the order a player meets them)
	-- (2.1.117: the emblems ChatGPT painted for them, one sheet: own_window_emblems_take1, cut by
	-- Tools/make_book_window.py as the parts' "window_emblem_<name>"; the installer keeps MelloUI's crest)
	-- (MelloUI:Confirm as the game's popups: their dialog painting, "!" medallion and parchment card -- DialogPanel's
	-- BOOK_CARD -- the question in dark ink in the popups' serif, OwnQuestion)
	MelloUIConfirmDialog = { which = "dialog", emblem = "alert", card = { 6, 6, 6, 8 }, above = true, question = true },
	MelloUIRestockList = { which = "small", emblem = "restock" },   -- (hud1's offer panel beside it: the small)
	MelloUICopyFrame = { which = "standard", emblem = "copy" },      -- (/mellolog and the copy boxes)
	MelloUIFightHistory = { which = "standard", emblem = "fight" },
	-- (not the Dungeon Call list: its shell is covered by its own dress, MelloUI_DungeonCall's DungeonCallLook.lua)
	MelloUIRoadRecorder = { which = "small", emblem = "road" },
	MelloUIInstallerFrame = { which = "standard" },
} }
Kit.OwnBook = OB

-- the window's entry in BOOK while the Book shell is loaded (Oldschool's Book look) and the switch is on
local function BookSpec(shell)
	local BW = Kit.BookWindow
	if not (OB.ready and BW and BW.Dress and shell.frame) then
		return nil
	end
	local ok, name = pcall(shell.frame.GetName, shell.frame)
	return ok and type(name) == "string" and OB.names[name] or nil
end

-- (spec.question, MelloUI:Confirm) the question's panel (the window's W.Panel child, its panelFill) faded and its text
-- in dark ink on the parchment card, in the popups' serif (the dress's own o.wear, role PopupQuestion at its own size --
-- the standard's popup question, ChatGPT's "Alegreya SemiBold (600)"; the player's own face wins); the dialog's
-- content laid again once at that first show (its shell's OnKit listeners: the question's height with the new face)
-- (the first of a frame's children that has `key`; the first of its regions of `kind`: once, at the first show)
local function ChildWith(frame, key, ...)
	for i = 1, select("#", ...) do
		local child = select(i, ...)
		if rawget(child, key) then
			return child
		end
	end
	return nil
end

local function RegionOf(kind, ...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if region:GetObjectType() == kind then
			return region
		end
	end
	return nil
end

local function OwnQuestion(shell, on)
	local d = OB.dressOf[shell.frame]
	local q = shell.bookQuestion
	if not q and on then
		local body = ChildWith(shell.frame, "panelFill", shell.frame:GetChildren())
		q = body and { body = body, text = RegionOf("FontString", body:GetRegions()) }
		if not (q and q.text and d) then
			return
		end
		shell.bookQuestion = q
		d.o.wear = { { fs = q.text, role = "PopupQuestion" } }
		q.relay = true
	end
	if not q then
		return
	end
	local QI = MelloUI.QuestInk
	local parts = { q.body.panelFill }
	for _, edge in ipairs(rawget(q.body, "panelEdges") or {}) do
		parts[#parts + 1] = edge
	end
	for _, part in ipairs(parts) do
		if on then
			Kit:Fade(part)
		else
			Kit:Unfade(part)
		end
	end
	if QI and QI.InkText then
		if on then
			QI.InkText(q.text)
		elseif QI.PlainText then
			QI.PlainText(q.text)
		end
	end
	if on and q.relay then
		q.relay = false
		d:Wear(1)
		for _, fn in ipairs(shell.onKit) do
			pcall(fn, shell, true)   -- (this one among them: its relay already done)
		end
	end
end

-- the shell's own close button on the painting's seat (the painting draws the close there; the button that takes
-- the click must stand under it): after each lay of the dress, and after the shell lays its close again
local function BookClose(shell)
	local d, close = OB.dressOf[shell.frame], shell.close
	if not (d and d.on and close) then
		return
	end
	local x, y, radius = d:Seat()
	if x and radius then
		close:ClearAllPoints()
		close:SetSize(radius * 2, radius * 2)
		close:SetPoint("CENTER", shell.frame, "TOPLEFT", x, -y)
	end
end

-- the window's content on the painting's stone page, under its ring and cloth: the shell's Inset answers the page
-- (its left in from the window's, its top under the ring's foot) while the dress is on; the old shell's own numbers
-- when the page lies inside them, or with the dress off. (d.frame.d.page and the lay's d.g / d.t read as the dress's
-- own d:Ring does; a public d:Page() asked of the shell, docs/plans/own-windows-book.md.)
local PAGE_GAP = 4
local function BookPage(d)
	local fr = d and d.on and d.frame
	local page = fr and type(fr.d) == "table" and fr.d.page
	if not page then
		return nil
	end
	local _, ry, _, brass = d:Ring()
	if not (ry and brass and d.g and d.t) then
		return nil
	end
	return page[1] - d.g + PAGE_GAP, math.max(page[2] - d.t, ry + brass) + PAGE_GAP
end

local function BookInset(shell, inset)
	shell.Inset = function(sh, edge, top)
		local e, t = inset(sh, edge, top)
		local left, under = BookPage(OB.dressOf[sh.frame])
		if left and e and t then
			return math.max(e, left), math.min(t, -under)
		end
		return e, t
	end
end

-- (the window's own lays again -- its shell's OnKit listeners, this dress's own skipped -- when the page moved: the
-- first lay of the dress comes after the window laid its content)
local function Relay(shell, own)
	local left, under = BookPage(OB.dressOf[shell.frame])
	local at = left and (left .. "/" .. under) or "off"
	if shell.bookAt == at or shell.relaying then
		return
	end
	shell.bookAt, shell.relaying = at, true
	for _, fn in ipairs(shell.onKit) do
		if fn ~= own then
			local ok, err = pcall(fn, shell, shell.kit)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end
	shell.relaying = false
end

-- (spec.question) the dialog's main answer on the crimson plate, the others on the dark one (the shell's W.Button in a
-- Book dress, Kit:BookControl; the plate is chosen as the dress's controls are built, at its first enable): the main
-- answer is the dialog's gold W.Button (W.Button's opts.gold, the module's main action, which outlines it:
-- melloOutline), named in the dress's o.crimson before the dress goes on -- at the dialog's first show, once its
-- buttons are made
local function GoldButtons(crimson, ...)
	for i = 1, select("#", ...) do
		local b = select(i, ...)
		local named = false
		for j = 1, #crimson do
			named = named or crimson[j] == b
		end
		if rawget(b, "melloFill") and rawget(b, "melloOutline") and not named then
			crimson[#crimson + 1] = b
		end
	end
end

-- (the brain, 2026-12-09, with shell-opus's popup sizes in DialogPanel.lua) MelloUI:Confirm's answers as a game popup's
-- beside it: the word on a plate in DialogueOption (the player's face and the game's text size on top: BW.Face), the
-- plate as high as the game popup's -- its button's own height (read off the game's first popup, never typed) where
-- sheet 4's plate over that word (Kit.BookWindow.data.popup, the shell's numbers) asks less, else that -- centred on our
-- own button (o.plateRoom; a plate lower than the button is room under 0)
local function GamePopupButtonHeight()
	local popup = rawget(_G, "StaticPopup1")
	local b = popup and rawget(popup, "button1") or rawget(_G, "StaticPopup1Button1")
	if not (b and b.GetHeight) then
		return nil
	end
	local ok, h = pcall(b.GetHeight, b)
	h = ok and Num(h)
	return h and h > 0 and h or nil
end

local function QuestionPlateRoom(_, h)
	local BW = Kit.BookWindow
	local popup = BW and BW.data.popup
	local _, word = BW.Face("DialogueOption")
	local plate = popup and word and popup.word > 0 and word * popup.plate / popup.word or nil
	local want = math.max(plate or 0, GamePopupButtonHeight() or 0)
	if want <= 0 then
		return 0, 0, 0
	end
	local half = (want - h) / 2
	return half, half, 0
end

-- (each question's words on the plates: a label changed at the same width -- "OK" to "Yes" -- moves no size, so the
-- answer's plate is drawn again as its own button takes the word; once a button, at the question's show)
local worded = setmetatable({}, { __mode = "k" })
local function Reword(b)
	local c = Kit.repOf[b]
	if type(c) == "table" and c.on then
		c:Update()
	end
end
local function WordHooks(...)
	for i = 1, select("#", ...) do
		local b = select(i, ...)
		if not worded[b] and rawget(b, "melloFill") then
			worded[b] = true
			hooksecurefunc(b, "SetText", Reword)
		end
	end
end

local function BookDress(K, shell, spec)
	local frame = shell.frame
	-- the old shell's own anchors, shown while the kit dresses the window: faded under the painting
	-- (the calm ground too: a flat ground laid from the window's top, it would cover the cloth's foot and the title; the
	-- painting's stone page is the window's ground, its W.Panel bodies stay dark; a card window's card is its ground)
	local art = { shell.bg, shell.tint, shell.plateFill, shell.close, shell.calm }
	for _, edge in ipairs(shell.plateEdges or {}) do
		art[#art + 1] = edge
	end
	local emblem = spec.emblem
	local d = K.BookWindow.Dress(frame, {
		which = spec.which, emblem = emblem, close = shell.close, title = shell.title, art = art,
		-- (the ring never empty: a painted emblem, else the window's own icon in it)
		face = not emblem and shell.plainEmblem or nil, portrait = emblem and shell.plainEmblem or nil,
		card = spec.card, above = spec.above, crimson = spec.question and {} or nil,
		label = spec.question and "DialogueOption" or nil, plateRoom = spec.question and QuestionPlateRoom or nil,
	})
	if not d then
		return
	end
	OB.dressOf[frame] = d
	shell.book = d
	-- (one of the shell's reps: on and off with the window's look; the question's from its first show)
	if spec.question then
		shell.reps[#shell.reps + 1] = {
			Enable = function()
				if shell.bookShown then
					d:Enable()
				end
			end,
			Disable = function()
				d:Disable()
			end,
		}
	else
		BookInset(shell, shell.Inset)
		shell.reps[#shell.reps + 1] = d
		if shell.kit and not shell.covered then
			d:Enable()
		end
	end
	local Again
	function Again()
		if spec.question and not shell.bookShown and frame:IsShown() then
			shell.bookShown = true
			GoldButtons(d.o.crimson, frame:GetChildren())
			if shell.kit and not shell.covered then
				d:Enable()
			end
		end
		BookClose(shell)
		if spec.question then
			WordHooks(frame:GetChildren())
			OwnQuestion(shell, d.on)
		else
			Relay(shell, Again)
		end
	end
	-- (after the dress's own lay: its hooks came first, at its first enable)
	Perf.HookScript(frame, "OnSizeChanged", Again)
	Perf.HookScript(frame, "OnShow", Again)
	shell:OnKit(Again)
	Again()
end

-- Keybind Mode's bar (MelloUIKeybindBar: a W.Panel, no shell): the small painting without a seat (it has no close),
-- a key in its ring, its title on the cloth; dressed at its first start (a post-hook on MelloUI.KeybindMode.Start),
-- on and off with the own windows' look ("config")
local KEY_ICON = "Interface\\Icons\\INV_Misc_Key_03"
local function KeybindBook()
	local bar = rawget(_G, "MelloUIKeybindBar")
	local BW = Kit.BookWindow
	if not (OB.ready and bar and BW and BW.Dress) or OB.dressOf[bar] then
		return
	end
	-- (2.1.117) ChatGPT's painted key in the ring ("window_emblem_keybind"); the game's key icon only where the piece
	-- is missing (the ring never empty)
	local BH = Kit.BookHud
	local emblem = BH and BH.Piece and BH.Piece("window_emblem_keybind") and "keybind" or nil
	local face = bar:CreateTexture(nil, "ARTWORK")
	pieceOf[face] = true   -- (ours: not among the bar's own regions the dress fades)
	if emblem then
		face:Hide()
	else
		MelloUI.Icons.Set(face, KEY_ICON, 64)
		local mask = bar:CreateMaskTexture()
		mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(face)
		face:AddMaskTexture(mask)
	end
	-- (its panel's fill and edges, the bar's own regions: faded under the painting)
	local d = BW.Dress(bar, { which = "small", emblem = emblem, face = not emblem and face or nil, title = bar.title,
		art = { bar } })
	if not d then
		return
	end
	OB.dressOf[bar] = d
	local function Follow(on)
		face:SetShown((on and not emblem) and true or false)
		if on then
			d:Enable()
		else
			d:Disable()
		end
	end
	Follow(Kit:IsOn("config"))
	MelloUI:On("look:config", Follow, "Keybind Mode's Book dress")
end
local KM = rawget(MelloUI, "KeybindMode")
if type(KM) == "table" and KM.Start then
	hooksecurefunc(KM, "Start", KeybindBook)
end

--------------------------------------------------------------------------------
-- The kit's dressing (through shell:Kit: now, or at the first switch on)
--------------------------------------------------------------------------------

-- the page stone in the rock's place, the outer double rail (its
-- shell registration: the rail Edit Layout lights while the window is
-- dragged, Kit.shells[frame].outer, and its shade)
local function DressFrame(K, shell)
	-- (a window named for the Book's painting: its dress instead of the three steps)
	local spec = BookSpec(shell)
	if spec then
		return BookDress(K, shell, spec)
	end
	local frame = shell.frame
	-- (a painted window -- the configurator, opts.painting -- has no rock: its painting is the page)
	if shell.bg then
		shell.page = shell:Replace(shell.bg, { as = "UI-Background-Rock", parent = frame, rect = frame, inset = K:OuterRailInset(), alsoFade = { shell.tint } })
		-- (the window's own choice in the stone's place, opts.background)
		shell:SetBackground()
	end
	-- (body = false: the page stone above is the window's one background)
	local ok, rail = pcall(shell.Replace, shell, shell:Anchor(frame, "BORDER"), { as = "NineSlicePanelTemplate", parent = frame, rect = frame,
		body = false, skip = shell.ringAt == "tl" and "tl" or nil })
	if not ok then
		error(rail, 0)
	end
	if rail then
		shell.rail = rail
		shell.bounds[#shell.bounds + 1] = rail.object
	end
end

-- the ring in place of the plain emblem, its disc in the palette's inner
-- panel, the emblem on the disc (sized by the kit: no size of its own)
local function DressRing(K, shell)
	if shell.book then
		return   -- (the Book's painting has its own ring)
	end
	if shell.gameCorner then
		-- (ring.game: the game's own corner art where the game puts it, shown with the painted look; the emblem is
		-- the crest's own, the game's portrait: shell.plainEmblem)
		local holder = CreateFrame("Frame", nil, shell.frame)
		holder:SetFrameLevel(shell.frame:GetFrameLevel() + LEVEL_GAME_CORNER)
		holder:EnableMouse(false)
		holder:SetAllPoints(shell.frame)
		local corner = holder:CreateTexture(nil, "OVERLAY")
		if pcall(corner.SetAtlas, corner, GAME_CORNER_ATLAS, true) then
			corner:SetPoint("TOPLEFT", shell.frame, "TOPLEFT", GAME_CORNER_X, GAME_CORNER_Y)
			-- (its rail stubs cut as on the game's windows, and the kit's rail cut at the ring: Kit:CutGameCorner)
			if holder.CreateMaskTexture and corner.AddMaskTexture then
				corner:AddMaskTexture(K:CornerCutMask(holder, corner))
			end
			if shell.rail and rawget(shell.rail, "outerCut") == nil then
				K:CutRailAtRing(shell.rail, corner)
			end
			shell.gameCornerTex = corner   -- (the plate behind it: DressPlate)
		else
			corner:Hide()
		end
		shell.gameCornerArt = holder
		shell:OnKit(function(sh, on)
			sh.gameCornerArt:SetShown(on)
		end)
		holder:SetShown(shell.kit)
		return
	end
	-- (`own`: an own window's corner ring; a game window's corner stays the game's, Kit:Replace)
	local rep = shell:Replace(shell.plainEmblem, { as = shell.ringAt == "top" and "MelloUI-Crest" or "UI-Frame-PortraitMetal-CornerTopLeft",
		rect = shell.crest, own = true })
	if not rep then
		return
	end
	shell.ring = rep
	local holder = rep.object
	local disc = K:RingDisc(rep, "innerPanel", holder, 6)
	local emblem = holder:CreateTexture(nil, "ARTWORK", nil, 1)
	pieceOf[emblem] = true
	emblem:SetTexture(shell.emblemTexture)
	emblem:SetAllPoints(disc or rep.tex)
	local mask = holder:CreateMaskTexture()
	mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(emblem)
	emblem:AddMaskTexture(mask)
	shell.emblem, shell.disc = emblem, disc
end

-- the plate: the short one under the crest, or the standard one on the rail
-- (its title carried by the rule, 2c)
local function DressPlate(K, shell)
	if shell.book then
		return   -- (the title on the Book's cloth)
	end
	local plate = shell.plate
	local rep
	if shell.plateKind == "rail" then
		plate.TitleText = shell.title
		rep = shell:Replace(shell.plateFill, { as = "TitleBar", parent = plate, rect = plate, fitHeight = PLATE_FIT, alsoFade = shell.plateEdges })
		if rep and rep.object then
			shell.bounds[#shell.bounds + 1] = rep.object
		end
		-- (0.20.1, a stand-in for a game window: the bag window) the plate behind the game's corner, as a game
		-- window's (Kit:RegisterShell's)
		if rep and shell.gameCornerTex then
			K:TitleBehindGameCorner(rep, shell.gameCornerTex, shell.rail, true)
		end
	else
		rep = shell:Replace(shell.plateFill, { as = "MelloUI-TitlePlate", parent = plate, rect = plate, fitHeight = PLATE_FIT, alsoFade = shell.plateEdges })
		if rep then
			rep.melloTitle, rep.melloPlate = shell.title, plate
			rep.onEnable, rep.onDisable = Plate_OnEnable, Plate_OnDisable
			if shell.kit then
				Plate_OnEnable(rep)
			end
		end
	end
	shell.plateRep = rep
end

-- (Kit:OwnWindow runs them through shell:Kit when it builds a window)
Kit.__.ShellDress = { Frame = DressFrame, Ring = DressRing, Plate = DressPlate }

--------------------------------------------------------------------------------
-- Kit:ChoicePicture: a look choice's picture (0.15.0; the Dynamic UI picker's
-- previews, moved here with its window gone): what the choice looks like
-- where it goes, on a small tile -- a picture row's box and its flyout's
-- tiles (W.PictureRow / W.PictureMenu, Core/Widgets.lua). The kinds, as the
-- choices' owners name them (Kit.borderKinds' `preview`, a panel's
-- PickerGroups section `kind`):
--   rim    the rim round a spell icon on the stone, as on the bar (a choice
--          with no rim piece: the icon on the stone, its plain edge)
--   bar    a progress bar in that bracket, a sample fill two thirds along
--   frame  the border piece round the stone (a rail family: a small
--          nine-slice of it); none: the stone darkened, "None"
--   tile   a swatch of the background; Dark: the palette's inner panel;
--          none: "None"
--   Kit:ChoicePicture(tile, kind, choice)
--     tile    the caller's: tile.pic (the picture's square frame), tile.none
--             (a FontString reading "None"), tile.layers (a table, its
--             slots filled here, LAYER_* below), tile.size (the picture's
--             side; TILE when nil)
--     choice  nil: the tile shows nothing
-- A tile's parts are made once and kept: drawn again with another choice (a
-- pooled tile, a row's box after a pick) it makes nothing but a bar strip or
-- a rail family's nine-slice the first time one is shown on it.
--------------------------------------------------------------------------------

local TILE = 52            -- a picture's side when the tile names none (the flyout's tiles)
local NONE_DIM = 0.45      -- the "None" frame's stone, darkened to this much of its light
local SAMPLE_ICON = "Interface\\Icons\\INV_Sword_04"

-- A tile's textures by what they wear. A texture that once wore a kit piece
-- stays the kit's (Dark Mode's brightness follows its every tint), so the
-- slots that wear kit pieces never wear anything else, and what is not the
-- kit's -- the sample icon, the bar's gold fill, the Dark swatch -- has a
-- slot of its own that never wears a piece.
local LAYER_BACK = 1       -- the stone, or a background's swatch (kit pieces)
local LAYER_PIECE = 2      -- a frame's border piece
local LAYER_RIM = 3        -- a rim's piece
local LAYER_OWN = 4        -- the icon, the fill or the Dark swatch (never a kit piece)

-- the tile's texture `i` over the whole picture (made the first time, kept;
-- what it wore for another choice let go -- a palette fill, a kit piece --
-- so a new palette or Kit Colours leaves what it wears now)
local function Layer(tile, i, level)
	local t = tile.layers[i]
	if not t then
		t = tile.pic:CreateTexture(nil, "ARTWORK", nil, level or 0)
		tile.layers[i] = t
	else
		Kit:Unpaint(t)
		if pieceNameOf[t] then
			Kit:Apply(t, nil)
		end
	end
	t:SetDrawLayer("ARTWORK", level or 0)
	t:ClearAllPoints()
	t:SetAllPoints(tile.pic)
	t:SetTexCoord(0, 1, 0, 1)
	t:SetVertexColor(1, 1, 1, 1)
	t:Show()
	return t
end

-- the stone a rim, a bar or a frame lies on
local function Stone(tile)
	local back = Layer(tile, LAYER_BACK, 0)
	back.kitScale, back.kitOwnScale = Kit.scale, true
	Kit:Apply(back, "tiles/stone")
	Kit:Retile(back)
	return back
end

-- the icon a rim is shown round: the first action button's, as on the bar
-- (a secret answer, or none: a sample sword)
local function SampleIcon()
	local icon = GetActionTexture and GetActionTexture(1)
	if Secret(icon) then
		return SAMPLE_ICON
	end
	return icon or SAMPLE_ICON
end

-- a rail family's small nine-slice on the tile, one per family made and kept
-- (a pooled tile shows other families after)
local function Nine(tile, choice, size)
	local nines = rawget(tile, "melloNines")   -- (fields of our own, never a method)
	if not nines then
		nines = {}
		rawset(tile, "melloNines", nines)
	end
	local key = choice.prefix .. (choice.gem and "|gem|" or "|") .. tostring(choice.scale or 1)
	local skin = nines[key]
	if not skin then
		skin = Kit:NineSlice(tile.pic, { prefix = choice.prefix, scale = Kit.scale * (choice.scale or 1) * 0.5 * size / TILE,
			gems = false, body = false, corners = choice.gem and "gem" or nil })
		nines[key] = skin
	end
	skin:Show()
end

function Kit:ChoicePicture(tile, kind, choice)
	local pic = tile.pic
	if not tile.layers then
		tile.layers = {}
	end
	local layers = tile.layers
	for i = LAYER_BACK, LAYER_OWN do
		local t = layers[i]   -- (a slot is made when first worn: they may have gaps)
		if t then
			t:Hide()
		end
	end
	local nines = rawget(tile, "melloNines")
	if nines then
		for _, skin in pairs(nines) do
			skin:Hide()
		end
	end
	local strip = rawget(tile, "melloStrip")
	if strip then
		strip:Hide()
	end
	local setStrip = rawget(tile, "melloSetStrip")   -- (2.1.59: the frame set's bar frame, drawn by the choice before)
	if setStrip then
		setStrip:Hide()
	end
	local bookIcon = rawget(tile, "melloBookIcon")   -- (2.1.117: the Book's ring's round icon, drawn by the choice before)
	if bookIcon then
		bookIcon:Hide()
	end
	tile.none:Hide()
	if self.BorderPictureOff then
		self:BorderPictureOff(tile)   -- (a border of the library's, drawn by the choice shown before)
		self:BorderBarPictureOff(tile)
	end
	if not choice then
		return
	end
	local size = tonumber(tile.size) or TILE
	if kind == "set" and self.Sets then
		-- (2.1.58) a frame set (Modules/KitSets.lua): its small frame's painting on the stone
		Stone(tile)
		self.Sets.Picture(Layer(tile, LAYER_OWN, 1), pic, choice, size)
		return
	end
	if kind == "rim" and choice.book and self.BookAura then
		-- (2.1.117) the Book's brass ring round a round spell icon on stone, as your buff rows wear it (Kit.BookAura,
		-- Modules/KitBookAuras.lua): the ring's outer edge 0.8 of the tile, the icon round by a mask of the tile's own
		Stone(tile)
		local BA = self.BookAura
		local side = size * 0.8 / BA.data.ring
		local ring = Layer(tile, LAYER_RIM, 2)
		BA.Piece(ring, "ring")
		ring:ClearAllPoints()
		ring:SetPoint("CENTER", pic, "CENTER")
		ring:SetSize(side, side)
		if not bookIcon then
			bookIcon = pic:CreateTexture(nil, "ARTWORK", nil, 1)
			local mask = pic:CreateMaskTexture()
			mask:SetTexture(BA.MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetAllPoints(bookIcon)
			bookIcon:AddMaskTexture(mask)
			rawset(tile, "melloBookIcon", bookIcon)
		end
		bookIcon:SetTexture(SampleIcon())
		bookIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		bookIcon:ClearAllPoints()
		bookIcon:SetPoint("CENTER", pic, "CENTER")
		bookIcon:SetSize(side * BA.data.icon, side * BA.data.icon)
		bookIcon:Show()
	elseif kind == "rim" and choice.style and self.BorderPicture then
		-- (0.19.8) a style of the border library's (Modules/KitBorders.lua):
		-- drawn by it round the sample icon, at a button's weight
		Stone(tile)
		local icon = Layer(tile, LAYER_OWN, 1)
		icon:SetTexture(SampleIcon())
		icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		self:BorderPicture(tile, choice, icon)
	elseif kind == "rim" then
		-- the rim round a spell icon on stone, as on the bar
		Stone(tile)
		local icon = Layer(tile, LAYER_OWN, 1)
		icon:SetTexture(SampleIcon())
		local p = choice.piece and self:Piece(choice.piece)
		if p and p.open then
			icon:ClearAllPoints()
			icon:SetPoint("TOPLEFT", pic, "TOPLEFT", size * p.open[1] / p.w, -size * p.open[2] / p.h)
			icon:SetPoint("BOTTOMRIGHT", pic, "BOTTOMRIGHT", -size * (p.w - p.open[3]) / p.w, size * (p.h - p.open[4]) / p.h)
		elseif not choice.piece then
			-- no rim of the kit's (the auras' plain edge): the stone's edge
			-- round the icon
			icon:ClearAllPoints()
			icon:SetPoint("TOPLEFT", pic, "TOPLEFT", 2, -2)
			icon:SetPoint("BOTTOMRIGHT", pic, "BOTTOMRIGHT", -2, 2)
		end
		icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		if choice.piece then
			self:Apply(Layer(tile, LAYER_RIM, 2), choice.piece)
		end
	elseif kind == "bar" and choice.set and self.Sets and self.Sets.Data() and self.Sets.Data().plate then
		-- (2.1.59) Progress Bar Border's Frame Set: the set's own bar frame round a sample fill, on stone
		Stone(tile)
		local set = self.Sets.Data()
		local p = set.plate
		local depth = size * 0.2
		local s = depth / (p.hole[4] - p.hole[2])
		local l, r = p.hole[1] * s, (p.w - p.hole[3]) * s
		local hole = rawget(tile, "melloSetHole")
		if not hole then
			hole = pic:CreateTexture(nil, "BACKGROUND")   -- (no picture: the frame's hole)
			rawset(tile, "melloSetHole", hole)
		end
		hole:ClearAllPoints()
		hole:SetPoint("LEFT", pic, "LEFT", 3 + l, 0)
		hole:SetPoint("RIGHT", pic, "RIGHT", -(3 + r), 0)
		hole:SetHeight(depth)
		if not setStrip then
			setStrip = self.Sets.Strip(pic, "ARTWORK", 3)
			rawset(tile, "melloSetStrip", setStrip)
		end
		setStrip:Lay(set, "plate", hole, depth, size - 6 - l - r)
		local fill = Layer(tile, LAYER_OWN, 1)
		fill:ClearAllPoints()
		fill:SetPoint("TOPLEFT", hole, "TOPLEFT")
		fill:SetPoint("BOTTOMLEFT", hole, "BOTTOMLEFT")
		fill:SetWidth((size - 6 - l - r) * 0.66)
		self:Paint(fill, "selectedTrim", "fill", 1)
	elseif kind == "bar" and choice.style and self.BorderBarPicture then
		-- (0.19.8) a style of the border library's round a sample fill
		Stone(tile)
		local fill = Layer(tile, LAYER_OWN, 1)
		self:Paint(fill, "selectedTrim", "fill", 1)
		self:BorderBarPicture(tile, choice, fill, size)
	elseif kind == "bar" and not (choice.bar or choice.style) then
		-- (0.21.0, the Personal Resource Border's None) no frame: the stone darkened, as a frame row's None
		local back = Stone(tile)
		back:SetVertexColor(NONE_DIM, NONE_DIM, NONE_DIM)
		tile.none:Show()
	elseif kind == "bar" and self.Strip then
		-- a progress bar in that bracket: a fill two thirds along, on stone
		Stone(tile)
		local base = "bars/" .. (choice.bar or "frame")
		if not strip then
			strip = self:Strip(pic, base, { scale = self.scale, layer = "ARTWORK", sublevel = 2 })
			rawset(tile, "melloStrip", strip)
		elseif strip.SetBase then
			strip:SetBase(base)
		end
		local yoff = strip:FitBox(size * 0.36)
		strip:ClearAllPoints()
		strip:SetPoint("LEFT", pic, "LEFT", 2, yoff)
		strip:SetPoint("RIGHT", pic, "RIGHT", -2, yoff)
		strip:SetHeight(strip.height)
		strip:FitCaps(size - 4)
		strip:Show()
		-- (the fill in the palette's gold: a sample, not a bar's meaning)
		local fill = Layer(tile, LAYER_OWN, 1)
		fill:ClearAllPoints()
		fill:SetPoint("LEFT", pic, "LEFT", 4, 0)
		fill:SetSize((size - 8) * 0.66, size * 0.36 * 0.5)
		self:Paint(fill, "selectedTrim", "fill", 1)
	elseif kind == "frame" and choice.style and self.BorderPicture then
		-- (0.19.8) a style of the border library's round the stone (its studs on)
		Stone(tile)
		self:BorderPicture(tile, choice, nil)
	elseif kind == "frame" then
		-- the border piece itself: its corner gems and rim round the stone
		local back = Stone(tile)
		if choice.prefix and self.NineSlice then
			-- a rail family (the minimap's square borders): a small nine-slice
			-- of it round the stone, as it is laid on the real frame
			Nine(tile, choice, size)
		elseif choice.file then
			-- (2.1.116) a picture of its own (the minimap's Chart frame: its tile, made with its art) over the stone
			local t = Layer(tile, LAYER_PIECE, 2)
			t:SetTexture(choice.file)
		elseif choice.piece then
			self:Apply(Layer(tile, LAYER_PIECE, 2), choice.piece)
		else
			-- no border: the stone darkened (a dim of the art's light, as the
			-- kit's `dim`; the recoloured stone keeps its palette's hue)
			back:SetVertexColor(NONE_DIM, NONE_DIM, NONE_DIM)
			tile.none:Show()
		end
	else
		-- a swatch of the background
		if choice.piece then
			local back = Layer(tile, LAYER_BACK, 0)
			back.kitScale, back.kitOwnScale = self.scale * 0.5, true   -- a swatch: more of the tile than the UI's resolution would show
			self:Apply(back, choice.piece)
			self:Retile(back)
		elseif choice.value == "dark" then
			-- the Dark background: the palette's inner panel
			self:Paint(Layer(tile, LAYER_OWN, 0), "innerPanel", "fill", 0.88)
		else
			tile.none:Show()
		end
	end
end

--------------------------------------------------------------------------------
-- Nudges (0.20.1; the user's picks 2026-10-10: a control the game parks at its window's edge, under the double rail
-- that lies over the content, "Move them inward"; a search field and the filter button beside it on one centre and
-- one height). A game region moved off its own anchors by offsets the kit sets, one per reason (`key`), summed; its
-- anchors as the game left them kept here -- never on its frame -- and put back when its last nudge goes. A game
-- function that anchors it again: Kit:NudgeTaken(region) takes its new anchors as the game's (the caller lays its
-- nudges again after).
--   Kit:Nudge(region, key, dx, dy, point)   the offset for `key` (0, 0: gone); `point`: that one anchor alone (the
--                                           region's edge on that side moves: it grows or shrinks)
--   Kit:NudgeTaken(region)
--   Kit:ClearRails(windowRep, region, move, axis, point, key)
--                                           `region` measured against the window's rails (a railOver look's: the
--                                           rails over the content), `move` (region; or the root of its anchor chain)
--                                           nudged in by its overlap and RAIL_GAP; returns the nudge (dx, dy).
--                                           `axis`: "x" sideways only, "y" up only (nil: both); `point`: that one
--                                           anchor of `move` alone (a region hung by two corners, "y": its bottom edge
--                                           up off the bottom rail, the region shorter, its top kept); `key`: the
--                                           nudge's own key ("rails" by default) -- a second call on one region with
--                                           another key adds to the first (a scroll bar moved in sideways, then
--                                           shortened off the bottom rail)
--   Kit:RailEdges(windowRep)                the rails' inner edges in screen units -- the left rail's right, the right
--                                           rail's left, the bottom rail's top (nil each without it; all nil when the
--                                           rails do not lie over the content or are not shown): ClearRails' measure,
--                                           for a panel whose content has a margin of its own; RAIL_GAP as Kit.RAIL_GAP
--   Kit:AlignBeside(region, beside, move)   `region`'s centre line onto `beside`'s, by nudging `move` (region; or
--                                           the root of its anchor chain)
--   Kit:Shrink(region, key, dw, dh)         a region the game sizes itself (one anchor and its own size) `dw` / `dh`
--                                           narrower / shorter for `key` (0, 0: gone); its size as the game set it
--                                           kept here and put back when its last shrink goes
--   Kit:ShrinkTaken(region, side)           a game function sized it again: its new size taken as the game's
--                                           (`side` "w" / "h": the game set that side alone -- the professions'
--                                           schematic, its width per recipe -- the other kept as the game's)
--------------------------------------------------------------------------------
local nudges = setmetatable({}, { __mode = "k" })   -- [region] = { points = the game's anchors, offs = { [key] = { dx, dy, point } } }
local shrinks = setmetatable({}, { __mode = "k" })  -- [region] = { w, h = the game's size, offs = { [key] = { dw, dh } } }
local RAIL_GAP = 4
Kit.RAIL_GAP = RAIL_GAP

local function PointsOf(region)
	local points = {}
	for i = 1, region:GetNumPoints() do
		local p = { region:GetPoint(i) }
		if Secret(p[4]) or Secret(p[5]) then
			return nil
		end
		points[i] = p
	end
	return points
end

local function NudgeLay(region, n)
	region:ClearAllPoints()
	for _, p in ipairs(n.points) do
		local dx, dy = 0, 0
		for _, o in pairs(n.offs) do
			if not o[3] or o[3] == p[1] then
				dx, dy = dx + o[1], dy + o[2]
			end
		end
		region:SetPoint(p[1], p[2], p[3], (p[4] or 0) + dx, (p[5] or 0) + dy)
	end
end

function Kit:Nudge(region, key, dx, dy, point)
	dx, dy = dx or 0, dy or 0
	local n = nudges[region]
	if not n then
		if dx == 0 and dy == 0 then
			return
		end
		local points = PointsOf(region)
		if not points then
			return
		end
		n = { points = points, offs = {} }
		nudges[region] = n
	end
	n.offs[key] = (dx ~= 0 or dy ~= 0) and { dx, dy, point } or nil
	NudgeLay(region, n)
	if not next(n.offs) then
		nudges[region] = nil
	end
end

function Kit:NudgeTaken(region)
	local n = nudges[region]
	local points = n and PointsOf(region)
	if points then
		n.points = points
		NudgeLay(region, n)
	end
end

-- (a region's edges in screen units: left, bottom, right, top; nil where unreadable)
local ScreenRect = MelloUI.Safe.ScreenRect

function Kit:RailEdges(rep)
	local parts = rep and rep.rule and rep.rule.railOver and rep.skin
	local r, b, l = parts and rawget(parts, "r"), parts and rawget(parts, "b"), parts and rawget(parts, "l")
	if not (r and r:IsVisible()) then
		return nil
	end
	local _, _, lr = ScreenRect(l or r)
	local rl = ScreenRect(r)
	local _, _, _, bt = ScreenRect(b or r)
	return l and lr or nil, rl, b and bt or nil
end

function Kit:ClearRails(rep, region, move, axis, point, key)
	move, key = move or region, key or "rails"
	self:Nudge(move, key, 0, 0)   -- (measured where the game puts it)
	local lr, rl, bt = self:RailEdges(rep)
	if not ((lr or rl or bt) and region:IsVisible()) then
		return 0, 0
	end
	local L, B, R = ScreenRect(region)
	if not L then
		return 0, 0
	end
	local dx, dy = 0, 0
	if axis ~= "y" then
		if rl and R > rl - RAIL_GAP then
			dx = (rl - RAIL_GAP) - R
		elseif lr and L < lr + RAIL_GAP then
			dx = (lr + RAIL_GAP) - L
		end
	end
	if axis ~= "x" and bt and B < bt + RAIL_GAP then
		dy = (bt + RAIL_GAP) - B
	end
	local s = Num(move:GetEffectiveScale()) or 1
	self:Nudge(move, key, dx / s, dy / s, point)
	return dx / s, dy / s
end

function Kit:AlignBeside(region, beside, move)
	move = move or region
	self:Nudge(move, "beside", 0, 0)
	local _, b1, _, t1 = ScreenRect(region)
	local _, b2, _, t2 = ScreenRect(beside)
	if not (t1 and t2) then
		return
	end
	local s = Num(move:GetEffectiveScale()) or 1
	self:Nudge(move, "beside", 0, ((t2 + b2) / 2 - (t1 + b1) / 2) / s)
end

-- One title on the plate (0.20.1; the user's screenshots, 2026-10-11: the macro window's and the tabard designer's
-- plates empty). A window that writes its title into a string of its own (the macro window's unnamed "Create Macros",
-- the tabard designer's TabardFrameNameText: the vendor's name), not the title container's TitleText, had that string
-- moved onto the plate -- but it stays a region of the window, under the plate that rides the rail. The words go into
-- the container's TitleText instead, the string every window's plate shows in the title face (its own text kept and
-- put back off; read again on every call: a vendor's name changes), and the strays give way. The caller refits the
-- plate after.
--   Kit:TitleWords(window, strays, on, fallback)   strays: the window's other title strings (the container's own left
--                                        out); `fallback`: words for a window that writes none anywhere (this client's
--                                        stable: the stable master's name, as the merchant's and the trainer's windows)
Kit.titleSavedOf = setmetatable({}, { __mode = "k" })    -- [container TitleText] = { text = its own } while written
Kit.titleStraysOf = setmetatable({}, { __mode = "k" })   -- [window] = { [string] = true } faded while on

function Kit:TitleWords(window, strays, on, fallback)
	local tc = window and window.TitleContainer
	local own = tc and tc.TitleText
	if not on then
		for fs in pairs(Kit.titleStraysOf[window] or {}) do
			Kit:Unfade(fs)
		end
		Kit.titleStraysOf[window] = nil
		local saved = own and Kit.titleSavedOf[own]
		if saved then
			own:SetText(saved.text or "")
			Kit.titleSavedOf[own] = nil
		end
		return
	end
	if not own then
		return
	end
	local function TextOf(fs)
		local ok, text = pcall(fs.GetText, fs)
		if ok and not Secret(text) and type(text) == "string" and text ~= "" then
			return text
		end
	end
	-- the container's own words stand unless they are ours (written before: taken again from the strays)
	if Kit.titleSavedOf[own] or not TextOf(own) then
		local words
		for _, fs in ipairs(strays or {}) do
			words = words or TextOf(fs)
		end
		if not words and type(fallback) == "string" and not Secret(fallback) and fallback ~= "" then
			words = fallback
		end
		if words then
			if not Kit.titleSavedOf[own] then
				local ok, text = pcall(own.GetText, own)
				Kit.titleSavedOf[own] = { text = (ok and not Secret(text)) and text or nil }
			end
			own:SetText(words)
		end
	end
	local faded = Kit.titleStraysOf[window] or {}
	Kit.titleStraysOf[window] = faded
	for _, fs in ipairs(strays or {}) do
		if fs ~= own and not faded[fs] then
			faded[fs] = true
			Kit:Fade(fs)
		end
	end
end

local function ShrinkLay(region, n)
	local sw, sh = 0, 0
	for _, o in pairs(n.offs) do
		sw, sh = sw + o[1], sh + o[2]
	end
	region:SetSize(math.max(1, n.w - sw), math.max(1, n.h - sh))
end

function Kit:Shrink(region, key, dw, dh)
	dw, dh = dw or 0, dh or 0
	local n = shrinks[region]
	if not n then
		if dw == 0 and dh == 0 then
			return
		end
		local okW, w = pcall(region.GetWidth, region)
		local okH, h = pcall(region.GetHeight, region)
		if not (okW and okH) or Secret(w) or Secret(h) or not (w and h) then
			return
		end
		n = { w = w, h = h, offs = {} }
		shrinks[region] = n
	end
	n.offs[key] = (dw ~= 0 or dh ~= 0) and { dw, dh } or nil
	ShrinkLay(region, n)
	if not next(n.offs) then
		shrinks[region] = nil
	end
end

function Kit:ShrinkTaken(region, side)
	local n = shrinks[region]
	if not n then
		return
	end
	local okW, w = pcall(region.GetWidth, region)
	local okH, h = pcall(region.GetHeight, region)
	if okW and okH and not Secret(w) and not Secret(h) and w and h then
		-- (`side`: the game set that one alone; the other is still ours, its game size kept)
		if side ~= "h" then
			n.w = w
		end
		if side ~= "w" then
			n.h = h
		end
		ShrinkLay(region, n)
	end
end

