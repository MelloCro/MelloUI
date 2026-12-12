--------------------------------------------------------------------------------
-- MelloUI - Kit window: the own-window shell (audit item 8, the configurator
-- build of 2026-09-25)
--
-- One shell for every window MelloUI makes itself (the configurator first,
-- the installer next; WINDOW-RULES 6): the look switch between the kit and
-- the plain palette look, the outer rail and the page stone, the emblem as a
-- crest on the top rail or in the corner ring, the title plate, the drag
-- strip and the window mover, the fit to the screen, Escape and the open /
-- close sounds. Nothing is made at load: a window is dressed when it is
-- built, which is its first open (WINDOW-RULES 2f).
--
--   local shell = MelloUI.Kit:OwnWindow(frame, {
--     area = "config",       Kit:IsOn(area) picks the look; 'look:<area>'
--                            switches it (the listener taken here)
--     ring = { at = "top" | "tl", texture = path, scale = 1.25 },
--                            "top": the crest centred on the outer rail's
--                            middle line (MelloUI-Crest); "tl": the standard
--                            corner ring (UI-Frame-PortraitMetal-CornerTopLeft,
--                            the plate behind it, 2c); the emblem on the ring's
--                            disc, never an empty ring (2b). x, y (a "tl"
--                            ring, the kit look): its centre from the top left
--                            (else the game's portrait's, CORNER_X / _Y) -- a
--                            bigger ring set higher so its gems cover the rail
--                            and the plate where they are cut (the bags')
--     plate ="crest" | "rail", title = "MelloUI", plateWidth = 200,
--                            "crest": the short plate under the crest
--                            (MelloUI-TitlePlate); "rail": the standard plate
--                            riding the outer rail (TitleBar, 2c)
--     calm = true,           the cleaner look (0.15.0, Background A): ONE flat
--                            `mainWindow` ground over the page, the kit's
--                            stone left only as a band CALM_BAND wide inside
--                            the rail (shell.calm); the window's panels
--                            (W.Panel) lie on that ground
--     background = fn | value,  the page stone's piece in the kit look (0.19.4,
--                            the options audit: the bags' Window Background
--                            on the bag window): a Window Background value
--                            (Kit.buttonLooks.backgrounds: a tile repeated at
--                            the UI's one density, or "dark", the palette's
--                            inner panel) or a function answering one, read
--                            when the kit dresses the page, at every switch
--                            on and show, and on shell:SetBackground(). It
--                            stands in for the stone on the stone's own
--                            texture (one surface); nil: the kit's own stone
--     close = true,          a close button on the top right corner
--     escape = true,         Escape closes it (UISpecialFrames: the frame
--                            must be named); held while a question of
--                            MelloUI:Confirm is shown
--     mover = { key, anchor, default, save, reset, min, max, base, plainDrag,
--               label, page, group, placeholder, resize, locked },
--                            MelloUI:RegisterMover(frame, shell.grab, ...)
--                            with the crest kept on the screen with it; no
--                            default: centred. label / page / group /
--                            placeholder / resize: its plate in Edit Layout
--                            (its name, the page "All options >" opens, "tool"
--                            for a window never on a plate), as Core takes them
--     grabBottom = -70,      the drag strip, from the top edge down to this y
--                            (the painted look's; the modern look's: the
--                            strip's, or brand.grab)
--     brand = "block" | "row" | { shape = "block" | "row", grab = -48,
--             close = { x, y } },
--                            the modern look's header is a brand at the head
--                            of the window's side column, not the strip:
--                            "block" (the configurator) the emblem's rim
--                            centred in the column, the title under it;
--                            "row" (Fight History) the rim at the column's
--                            left, the title beside it, a hairline under
--                            them. The column is handed later
--                            (shell:Brand). grab: the drag band's bottom in
--                            the modern look (default the strip's); close:
--                            the close's right edge and middle from the
--                            window's top right (default the strip's place)
--     inset = 8,             the modern look's content inset (default FLAT.IN,
--                            the small windows' one inset): the strip's ends
--                            sit on it, shell:Inset answers it
--     painting = { modern = spec, default = spec, oldschool = spec },
--                            (1.2.4, the configurator: docs/plans/configurator-shell.md) the window's whole ground ONE
--                            painting a look -- its areas, their lines and the brand's ring painted in -- in place of
--                            the stone, the calm ground, the crest and the plate: spec = { file, coords = { l, r, t,
--                            b }, ring = { x, y, size } (the emblem's centre in the painted ring, from the top left,
--                            and its size), title = { x, y, size } (the title's left and middle, its size), grab (the
--                            drag band's foot, under the top), the caller's own fields kept }. The edge per look: the
--                            gold rim (Modern) or the game's tooltip border (Default), MelloUI.Rims; the kit's outer
--                            rail (Oldschool: its dressing's Frame, no page stone). shell:Look() -> "modern" |
--                            "default" | "oldschool", shell:PaintingSpec() its spec; the OnKit listeners run at a
--                            Default / Modern switch too (MelloUI.Skin), `on` unchanged
--     bare = true,           (2.1.116, MelloUI_Book; the user, 2026-12-04: "the windows are 1 background with the stats
--                            and functionality on top") with painting: the painting is the whole window, its edge
--                            and corners painted in -- no rim, no shade band and no kit rail round it
--     cover = true,          (2.1.116, MelloUI_Book's backpack: docs/plans/backpack-oldschool.md) another dressing
--                            stands in for the kit's while the kit's look is on (shell:Cover): the kit's dressing
--                            not made, its anchors hidden, the close and the drag band the cover's to lay
--     fit = true,            scaled down to fit the screen (never up, not
--                            while the mover holds the user's scale), on
--                            every show and UI scale change
--     sounds = true,         MelloUI:PlayUISound "window_open" / "window_close"
--                            on a real open and close (not when only the UI
--                            is hidden and shown again, Alt+Z)
--   })
-- The frame is the caller's (named, sized, parented to UIParent); set its
-- own OnShow / OnHide scripts BEFORE this call (SetScript drops hooks). The
-- shell's show hook runs after the frame's own OnShow script.
--
-- Fields: shell.frame, shell.kit (true while the kit look is on), shell.area,
-- shell.crest (the crest's / corner ring's square, both looks; hidden in the
-- modern one), shell.emblem (the kit's, on the ring's disc; made with the
-- kit), shell.plainEmblem (the crest's emblem: the region the kit's ring
-- replaces, DressRing; under ring.game the bag's portrait), shell.disc,
-- shell.ring (the ring's rep), shell.plate (the plate's frame),
-- shell.plateRep, shell.title (FontString), shell.grab, shell.close,
-- shell.rail (the outer rail's rep), shell.page (the page stone's rep; both
-- made with the kit), shell.mover (Core's entry),
-- shell.reps, shell.replace (fn(region, opts) for Kit helpers that take a
-- replace function), shell.skin ({ reps, followers } for Kit helpers),
-- shell.bounds (what is kept on the screen with the frame); the modern look's
-- (made the first time it shows): shell.ground, shell.groundEdges,
-- shell.shade (the band: UI Shade's Windows area and strength, ShadeWindow),
-- shell.rim (the emblem's), shell.brandLine (a row's hairline, on
-- shell.brandHolder), shell.brandShape ("block" / "row" / nil: the strip),
-- shell.brandColumn, shell.inset, shell.paintedOnly (the kit's anchors).
-- Methods:
--   shell:Replace(region, opts)  Kit:Replace, the rep recorded for the switch
--   shell:Anchor(parent, layer)  THE invisible region to hand to Replace where
--                                a widget has none
--   shell:Kit(fn, ...)           fn(Kit, ...) now while the kit look is on,
--                                else at the next switch on (dressing that
--                                needs the kit); an error in it is reported
--                                and the window is built on without it
--   shell:Plain(region)          a plain-look-only region: hidden while the
--                                kit look is on
--   shell:OnKit(fn)              fn(shell, on) after every switch (a shared fn)
--   shell:SetKit(on)             the look switched now while it is shown; a
--                                hidden window reads Kit:IsOn(area) again on
--                                its next show
--   shell:Fit()   shell:SetEscape(on)
--   shell:Cover(on[, grab])      (2.1.116) another dressing stands in for the
--                                kit's while the kit's look is on (on), or
--                                the kit's back (off): covered, the kit's
--                                reps are off, its dressing waits in the
--                                queue, its anchors (shell:Painted) hide,
--                                the close stays where the cover lays it,
--                                the drag band reaches `grab` (a negative
--                                y) and nothing reaches past the edges
--                                (Overhang). shell.covered: the state
--   shell:SetBackground(value)   the page's piece (opts.background) laid
--                                again: `value` a new choice, nil the
--                                window's own read again (a window without
--                                one: nothing)
--   shell:EscapeSteps(fn)        Escape in steps: fn() undoes one of the
--                                window's own pieces (true), else it closes
--   shell:HoldEscape(on)         the window's Escape held while a piece of it
--                                that Escape closes first is open (a picture
--                                row's flyout, W.PictureMenu): its setting
--                                kept, its name back a frame after
--   Kit:ShellOf(frame)           the shell a window has (nil: none; nothing
--                                made)
--   shell:Inset(edge, top)       -> edge, top: the content's side inset and
--                                top (a negative y) in the look on show: the
--                                caller's own (`edge`, `top`: its painted
--                                look's, under the corner ring and the plate)
--                                while the kit dresses the window, else the
--                                modern look's (opts.inset; under the strip,
--                                or the inset itself with a brand column).
--                                Lay the content with it at build and in an
--                                OnKit
--   shell:Brand(column)          -> room: the brand (opts.brand) laid at the
--                                head of `column` (a region of the window: the
--                                side list's box) in the modern look; room:
--                                how far below the column's top its own
--                                content starts there. The brand stands over
--                                the column's level (a column in a body panel
--                                hides nothing of it)
--   shell:Branded()              true while the brand stands at its column's
--                                head (the modern look; under the game's
--                                window frame it is the frame's)
--   shell:PortraitFoot()         how far under the top the game frame's
--                                portrait reaches (0 in the other looks)
-- (lk-12) shell.game: true while the game's window frame dresses it;
-- shell.gameWin: that frame (MelloUI.Skin.Window, made at its first need)
-- The switch: the plain look is the window's own regions, which the kit's
-- replacements fade while they are enabled; switched off, every recorded rep
-- is disabled and they come back. Colours are palette keys (Kit:Paint), so a
-- new palette paints them again. Sounds only through MelloUI:PlayUISound.
-- The look while the kit does not dress the window is MelloUI's own, the
-- modern shell (onelook stage B, the user's pick C "the brand column",
-- 2026-10-15; docs/plans/onelook-b-sketches/shell.md): no title bar -- one
-- flat `mainWindow` ground in a 1 px `border` edge, a soft shade round it
-- (MelloUI.Shade:Band), the emblem in the kit's round rim on its dark disc
-- (W.GlyphButton: W.RoundIcon's roundslot rim, its round shade), the title
-- in the title face (Kit:TitleFont) in the palette's gold, the close
-- (W.CloseButton). A window with a side column wears the brand at the
-- column's head (opts.brand, shell:Brand); one without wears the strip: a
-- band FLAT.STRIP high, the rim at its left end, the title beside it, the
-- close at its right end, both ends on the content inset, the content from
-- FLAT.TOP. The drag band runs full width from the top; nothing pokes out
-- of the window (no overhang). The kit's anchors (the rock, the tint, the
-- calm ground, the plate's box, the crest) hide in it (shell.paintedOnly).
--
-- The game's window frame (lk-12, 2026-10-29; the user's pick 6A of default_windows_sketch: "all of the custom windows
-- that we made ... needs to have its default look but retain the functionality"): under the Default skin, while the kit
-- does not dress the window, the shell wears the game's portrait window (MelloUI.Skin.Window: the bronze metal, the
-- round portrait at the top left with what the window's rim shows, the title on the bar, the close on the game's
-- place) round the modern look's flat ground (the palette's: the game's grey under Default); the modern look's edge
-- lines, rim and gold rim stand down (shell.game; shell:Branded() false: a brand column's head is the content's). The
-- content lies where the painted look lays it under its corner ring (shell:Inset: the caller's painted top) on the
-- modern look's one inset. A Default / Modern switch lays it again (MelloUI.Skin's follower), the window's OnKit
-- listeners with it.
--
-- The painted dressing (the outer rail and page stone, the ring, the plate),
-- Kit:ChoicePicture (a look choice's picture for the picture rows, W.PictureRow
-- / W.PictureMenu) and the nudges are the painted reskin's (one look, stage I:
-- MelloUI_Oldschool/Modules/KitWindowPainted.lua, the dressing handed over as Kit.__.ShellDress).
-- And, for the own windows' questions (the end of the file):
--   MelloUI:Confirm({ text, accept, cancel, onAccept, onCancel })
--------------------------------------------------------------------------------

local ADDON_NAME, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Kit window")
local Shared = Perf.Shared
local C_Timer = Perf.C_Timer   -- (an Escape hold ends a frame later: the confirm dialog's, a flyout's)
local Kit = MelloUI.Kit
local Num = MelloUI.Safe.Number
local W = MelloUI.Widgets   -- (Core/Widgets.lua loads before this file)

local TEXTURE_PATH = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Textures\\"
local LOGO = TEXTURE_PATH .. "LogoIcon.tga"                    -- the round emblem of the logo
local ROCK = "Interface\\FrameGeneral\\UI-Background-Rock"      -- the page stone's region (the kit's stone replaces it)
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local PAGE_INSET = 6         -- the tint inside the frame's edge (the calm ground's rect too while the kit is off: hidden then)
local CALM_BAND = 14         -- the stone left round the calm ground, inside the rail (opts.calm)
local PLAIN_CORNER = 62      -- a game window's portrait (ring.game: the bag window's)
local CORNER_X, CORNER_Y = 26, -24   -- a game window's portrait centre from its top left (PortraitFrameTemplate: 62 px at -5, 7)
-- the rock's rect (the region the kit's page stone replaces; it shows only if the stone is missing): from under the
-- game window's title bar (2 in with the portrait, 7 without, 21 down, 2 in at the bottom)
local GAME_BG_TOP, GAME_BG_IN, GAME_BG_IN_NOPORTRAIT, GAME_BG_EDGE = 21, 2, 7, 2
-- The modern look (onelook stage B, the user's pick C "the brand column", 2026-10-15; the round-3 build notes of
-- docs/plans/onelook-b-sketches/shell.md), in UI units from the window's top left:
--   IN      the small windows' one content inset: the body, the question's panel, the strip's two ends
--   STRIP   the strip (a window without a side column): the rim, the title and the close on its middle line
--   RIM     the strip's rim; GAP the rim to the title (the title at IN + RIM + GAP: 37)
--   TOP     the content's top under the strip (its body panel's edge is the one rule: no hairline)
--   SHADE   the window's soft shade (MelloUI.Shade:Band): a rectangle round the rectangular window; its alpha at
--           UI Shade's default strength, in the Windows area (Shell:ShadeWindow)
--   block   the configurator's brand: a rim `rim` across, its middle `rimY` under the column's top, the title's
--           middle `titleY` under it; the column's own content from `room` (the search box at 126, the rows at 154
--           as before, the column from 16)
--   row     Fight History's brand row: a rim `rim` across at the column's left, its middle `rimY` under the
--           column's top, the title `gap` past it, a hairline `line` under the column's top; its content from `room`
local FLAT = {
	IN = 8, STRIP = 28, RIM = 22, GAP = 7, TOP = 30,
	SHADE = { colour = "innerPanel", alpha = 0.6, feather = 18, featherY = 18, sublevel = -8 },
	GROUND = -7,   -- (the ground's BACKGROUND sublevel: over the shade's, under every region of the window's own)
	block = { rim = 56, rimY = 40, titleY = 86, room = 106 },
	row = { rim = 32, rimY = 17, gap = 8, line = 40, room = 48 },
	RIM_OPTS = { shade = "windows" },   -- (W.GlyphButton's: the rim's round shade partner, in the windows' shade)
}
local PLATE_FIT = 20         -- the plate's fit height (a game window's title container); its painted part 1.5 x that
local PLATE_OVERLAP = 8      -- the short plate reaches this far up over the crest's bottom (the approved sketch)
local GRAB_BOTTOM = -40      -- the drag strip's bottom edge when none is given
local FIT_MARGIN = 16        -- a window scaled to fit leaves this much of the screen free
-- frame levels over the window's own
local LEVEL_GRAB, LEVEL_CREST, LEVEL_PLATE, LEVEL_CLOSE = 1, 4, 7, 8
-- (ring.game: the game's portrait over the title plate, the game's corner art over its portrait's edge -- the
-- painted dressing's, one level over it -- as the game's PortraitFrameBaseTemplate, its NineSlice above the
-- PortraitContainer's 400; 0.20.1, the user: the backpack "still too big and not fitting inside its border")
local LEVEL_GAME_PORTRAIT = 9
-- (the portrait's circle mask, the template's CircleMask: 2 in from each side, its bottom 4 up)
local GAME_MASK_IN, GAME_MASK_UP = 2, 4
-- (the two the painted dressing shares, MelloUI_Oldschool/Modules/KitWindowPainted.lua)
Kit.__.ShellPlateFit, Kit.__.RoundMask = PLATE_FIT, ROUND_MASK

-- the game's window frame on show: the Default skin (MelloUI.Skin, read when asked)
local function SkinDefault()
	local Skin = rawget(MelloUI, "Skin")
	return (type(Skin) == "table" and Skin.IsDefault and Skin.IsDefault()) and true or false
end

local shells = setmetatable({}, { __mode = "k" })   -- [frame] = its shell
-- the confirm dialog's shell while its question holds the other shells'
-- Escape (MelloUI:Confirm, the end of the file)
local escapeHold = nil
local Shell = {}
Shell.__index = Shell

--------------------------------------------------------------------------------
-- The shared handlers (one for every shell)
--------------------------------------------------------------------------------

-- Show and hide come also when only the parent does: the UI hidden and
-- shown again (Alt+Z, a cinematic) with the window still open. That is no
-- close and no open: no sound. In an OnHide the window is never visible, so
-- a hide with the window still shown (IsShown) is the parent's; the show
-- that follows it is the parent's too. (The look, the fit and the place are
-- checked on every show: the same answers when nothing changed.)
local Shell_OnShow = Shared("OnShow on a kit own window", function(frame)
	local shell = shells[frame]
	if shell then
		local reshown = shell.parentHidden
		shell.parentHidden = false
		shell:Showing(not reshown)
		-- (UI Shade's settings read again: a profile loaded while it was hidden)
		shell:ShadeWindow()
		if shell.stepper then
			shell.stepper:Show()
		end
	end
end, "script")

local Shell_OnHide = Shared("OnHide on a kit own window", function(frame)
	local shell = shells[frame]
	if not shell then
		return
	end
	if frame:IsShown() and not frame:IsVisible() then
		shell.parentHidden = true
		return
	end
	shell.parentHidden = false
	-- (its Escape stand-in put away quietly: no step asked)
	local stepper = shell.stepper
	if stepper and stepper:IsShown() then
		stepper.quiet = true
		stepper:Hide()
		stepper.quiet = nil
	end
	if shell.sounds then
		MelloUI:PlayUISound("window_close")
	end
end, "script")

local Close_OnClick = Shared("OnClick on a kit own window's close button", function(button)
	local shell = shells[button:GetParent()]
	if shell then
		shell.frame:Hide()
	end
end, "script")

-- the mover's default place: centred on the screen
local function Centre(frame)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
end

-- a new UI scale: every shown shell that fits fitted again (one listener
-- for all of them, taken with the first)
local scaleListening = false
local function Shells_OnScale(reason)
	if reason ~= "uiscale" then
		return
	end
	for frame, shell in pairs(shells) do
		if shell.fit and frame:IsShown() then
			shell:Fit()
		end
	end
end

-- UI Shade's Windows area switched or its strength moved: every modern
-- window's soft shade with it (one listener, taken with the first shade)
local shadeListening = false
local function Shells_OnShade(area)
	if area ~= "windows" then
		return
	end
	for _, shell in pairs(shells) do
		if shell.shade then
			shell:ShadeWindow()
		end
	end
end

--------------------------------------------------------------------------------
-- The shell's methods
--------------------------------------------------------------------------------

function Shell:Replace(region, opts)
	if not (region and Kit.Replace) then   -- (Kit:Replace: the painted engine's)
		return nil
	end
	local rep = Kit:Replace(region, opts)
	if rep then
		self.reps[#self.reps + 1] = rep
		if self.kit and not self.covered then
			rep:Enable()
		end
	end
	return rep
end

function Shell:Anchor(parent, layer)
	local tex = parent:CreateTexture(nil, layer or "BACKGROUND")
	tex:SetAllPoints(parent)
	tex:SetColorTexture(0, 0, 0, 0) -- ratchet-ok: the shell's invisible anchor
	return tex
end

-- (an error in dressing is reported and the window is built on without it,
-- now as from the queue)
local function Reported(ok, ...)
	if not ok then
		geterrorhandler()((...))
		return nil
	end
	return ...
end

function Shell:Kit(fn, ...)
	if self.kit and not self.covered then
		return Reported(pcall(fn, Kit, ...))
	end
	local q = self.queue
	q[#q + 1] = { n = select("#", ...), fn, ... }
end

function Shell:Plain(region)
	if region then
		self.plains[#self.plains + 1] = region
		region:SetShown(not self.kit)
	end
	return region
end

function Shell:OnKit(fn)
	for i = 1, #self.onKit do
		if self.onKit[i] == fn then
			return
		end
	end
	self.onKit[#self.onKit + 1] = fn
end

-- the dressing asked for while the kit look was off, now it is on (each
-- once; an error is reported and the rest still run)
function Shell:RunQueue()
	local q = self.queue
	if #q == 0 then
		return
	end
	self.queue = {}
	for i = 1, #q do
		local item = q[i]
		Reported(pcall(item[1], Kit, unpack(item, 2, item.n + 1)))
	end
end

-- the crest (or corner ring) and the plate where the look puts them (laid in
-- the modern look too, the crest hidden there: the plate's frame holds the
-- title)
function Shell:Lay()
	local frame, crest = self.frame, self.crest
	if crest then
		local size, x, y, point
		if self.ringAt == "top" then
			size = self.ringSize
			x, y, point = 0, self.kit and Kit:RailMiddle() or 0, "TOP"
		elseif self.gameCorner then
			-- (a window standing in for a game window: the game's portrait, its size and place, in both looks)
			size, x, y, point = PLAIN_CORNER, CORNER_X, CORNER_Y, "TOPLEFT"
		else
			size = self.ringSize
			x, y, point = self.ringX or CORNER_X, self.ringY or CORNER_Y, "TOPLEFT"
		end
		crest:SetSize(size, size)
		MelloUI.Icons.Fit(self.plainEmblem, size)   -- (its emblem's copy for that size; none for the game's art)
		crest:ClearAllPoints()
		crest:SetPoint("CENTER", frame, point, x, y)
		self.crestTop, self.crestLeft = y + size / 2, point == "TOPLEFT" and (size / 2 - x) or 0
		if self.plateKind == "crest" and self.plate then
			self.plate:ClearAllPoints()
			self.plate:SetPoint("TOP", frame, "TOP", 0, y - size / 2 + PLATE_OVERLAP)
		end
	end
	-- the calm ground: the page stone's rect (inside the kit's outer rail)
	-- less the band
	local calm = self.calm
	if calm then
		local l, r, t, b = PAGE_INSET, PAGE_INSET, PAGE_INSET, PAGE_INSET
		if self.kit then
			local ins = Kit:OuterRailInset()
			l, r, t, b = ins[1], ins[2], ins[3], ins[4]
		end
		calm:ClearAllPoints()
		calm:SetPoint("TOPLEFT", frame, "TOPLEFT", l + CALM_BAND, -(t + CALM_BAND))
		calm:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(r + CALM_BAND), b + CALM_BAND)
	end
end

-- the close button as the look has it: the kit's on the plate's line, the
-- plate's height; the modern look's at its own size on the header's middle
-- line, its right edge on the content inset (a brand row: where opts.brand
-- puts it)
function Shell:LayClose()
	local close = self.close
	if not close or (self.kit and self.covered) then
		return   -- (covered: where the cover lays it)
	end
	close:ClearAllPoints()
	if self.game then
		-- (the game's window frame: on the template's close's middle, at its own size)
		close:SetSize(self.closeSize, self.closeSize)
		MelloUI.Skin.WindowClose(close, self.frame)
	elseif self.kit then
		close:SetSize(PLATE_FIT, PLATE_FIT)
		close:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -2, -1)
		-- (0.20.1) a plate on the rail takes it inside, left of its right cap, as a game window's (its Refit)
		local rep = self.plateRep
		local strip = rep and rep.strip
		if strip and strip:IsShown() then
			rep:Refit()
		end
	else
		close:SetSize(self.closeSize, self.closeSize)
		local at = self.brandClose
		local x = at and tonumber(at[1]) or -self.inset
		local y = at and tonumber(at[2]) or -FLAT.STRIP / 2
		close:SetPoint("RIGHT", self.frame, "TOPRIGHT", x, y)
	end
end

-- a painted-look-only region (the kit's anchors: the rock its page stone
-- replaces, the tint, the calm ground, the plate's box, the crest): shown
-- only while the kit dresses the window
function Shell:Painted(region)
	if region then
		self.paintedOnly[#self.paintedOnly + 1] = region
		region:SetShown(self.kit and not self.covered)
	end
	return region
end

-- a modern-look-only region (its edge lines, the rim, a brand row's hairline): hidden while the kit or the game's
-- window frame dresses the window
function Shell:Modern(region)
	if region then
		self.modernOnly[#self.modernOnly + 1] = region
		region:SetShown(not self.kit and not self.game)
	end
	return region
end

-- The modern look's own parts, made the first time it shows (a window opened
-- in the painted look makes none until a switch): the flat ground in its
-- edge, the soft shade round the window, the emblem in the kit's round rim on
-- its dark disc (mouse off: it never lights or takes a drag), a brand row's
-- hairline. The ground is a plain-look region (shell:Plain): hidden with the
-- kit, the game's window frame's ground too; the rest modern-look-only
-- (shell:Modern); the shade also with UI Shade's Windows area (ShadeWindow).
function Shell:BuildModern()
	if self.modernBuilt then
		return
	end
	self.modernBuilt = true
	local frame = self.frame
	local ground = W.Solid(frame, "BACKGROUND", "mainWindow", 1)
	ground:SetDrawLayer("BACKGROUND", FLAT.GROUND)
	ground:SetAllPoints(frame)
	self.ground = self:Plain(ground)
	-- (1.2.0, the user's pick C of gilded_windows_sketch) the edge the windows' gold hairline (the seam where a
	-- snapped window meets it), the gold rim round the window (MelloUI.Rims: the modern look's, none while the kit
	-- or the game's window frame dresses the window)
	self.groundEdges = W.HairEdges(frame)
	for i = 1, #self.groundEdges do
		self:Modern(self.groundEdges[i])
	end
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.Add then
		local shell = self
		Rims:Add(frame, { kind = "window", shown = function() return not shell.kit and not shell.game end })
	end
	local shade = MelloUI.Shade and MelloUI.Shade:Band(frame, FLAT.SHADE)
	if shade then
		shade:Anchor(frame)
		self.shade = shade
		self:ShadeWindow()
		if not shadeListening then
			shadeListening = true
			MelloUI:On("shade", Shells_OnShade, "Kit own windows")
		end
	end
	if self.emblemTexture then
		local spec = self.brandShape and FLAT[self.brandShape]
		local rim = W.GlyphButton(frame, spec and spec.rim or FLAT.RIM, nil, FLAT.RIM_OPTS)
		rim:SetFrameLevel(frame:GetFrameLevel() + LEVEL_CREST)
		rim:EnableMouse(false)
		rim:SetIcon(self.emblemTexture)
		rim:SetCrop(0)   -- (the whole emblem: a round picture, not a spell icon's trimmed square)
		local C = self.bagPortrait ~= nil and rawget(_G, "C_Container")
		if type(C) == "table" and C.SetBagPortraitTexture then
			-- (ring.bag: the bag's own portrait, as the game's bag window draws it; the game's art: no icon of ours)
			MelloUI.Icons.Release(rim.icon)
			pcall(C.SetBagPortraitTexture, rim.icon, self.bagPortrait)
		end
		rim:SetKit(Kit)
		self.rim = self:Modern(rim)
	end
	if self.brandShape == "row" then
		-- (on a holder of its own over the column, LevelBrand: a region of the
		-- window itself would lie under the column's body, a child frame)
		local holder = CreateFrame("Frame", nil, frame)
		holder:SetFrameLevel(frame:GetFrameLevel() + LEVEL_CREST)
		holder:EnableMouse(false)
		local line = W.HairSolid(holder, "ARTWORK")
		line:SetHeight(1)
		self.brandHolder = holder
		self.brandLine = self:Modern(line)
	end
end

-- (lk-12) The game's window frame, made the first time it shows (MelloUI.Skin.Window), the portrait filled with what
-- the window's rim shows (never empty): the bag's own portrait for a bag window (ring.bag, as the game's bag window
-- draws it), else the emblem (MelloUI.Icons: the game's picture for one of the set's icons under Default)
function Shell:BuildGame()
	if self.gameWin then
		return
	end
	local Skin = rawget(MelloUI, "Skin")
	if not (type(Skin) == "table" and Skin.Window) then
		return
	end
	-- (2.1.54) a window with no ring of its own (the Level Up Card: its seal in that corner) wears the game's window
	-- without a portrait
	local win = Skin.Window(self.frame, not self.ringAt and { portrait = false } or nil)
	self.gameWin = win
	local tex = win.portrait
	if tex then
		local C = self.bagPortrait ~= nil and rawget(_G, "C_Container")
		local set = false
		if type(C) == "table" and C.SetBagPortraitTexture then
			pcall(C.SetBagPortraitTexture, tex, self.bagPortrait)
			local ok, file = pcall(tex.GetTexture, tex)
			set = ok and file ~= nil
		end
		-- (the emblem where the game set no picture: never an empty portrait)
		if not set then
			MelloUI.Icons.Set(tex, self.emblemTexture or LOGO, Skin.WINDOW.portrait.size)
		end
	end
end

-- the frame levels the title's plate and the close were made at (back from over the game's frame)
function Shell:LevelOwn()
	local base = self.frame:GetFrameLevel()
	if self.plate then
		self.plate:SetFrameLevel(base + LEVEL_PLATE)
	end
	if self.close then
		self.close:SetFrameLevel(base + LEVEL_CLOSE)
	end
end

-- The game's window frame laid: the title on its bar in the title face, the title's plate and the close over the
-- frame's metal (as the template's TitleContainer and close over its NineSlice)
function Shell:LayGame()
	local Skin = rawget(MelloUI, "Skin")
	local frame, title = self.frame, self.title
	local over = frame:GetFrameLevel() + Skin.WINDOW.level
	if self.plate then
		self.plate:SetFrameLevel(over + 1)
	end
	if self.close then
		self.close:SetFrameLevel(over + 2)
	end
	if title then
		Kit:TitleFont(title, true)
		Skin.WindowTitle(title, frame)
	end
end

-- the look's parts shown as it has them: the modern-look-only ones, the game's window frame
function Shell:ShowLook()
	local modern = not self.kit and not self.game
	for i = 1, #self.modernOnly do
		self.modernOnly[i]:SetShown(modern)
	end
	if self.gameWin then
		self.gameWin:SetShown(self.game and true or false)
	end
end

function Shell:Branded()
	return self.brandShape ~= nil and not self.kit and not self.game
end

-- how far under the window's top the game's window frame's portrait reaches (with a little room): content of the
-- window's left that starts higher lies under it; 0 in the other looks (a window with no ring: the title bar's foot)
function Shell:PortraitFoot()
	if not self.game then
		return 0
	end
	local T = MelloUI.Skin.WINDOW
	return self.ringAt and T.clear or T.bar
end

-- MelloUI.Skin's follower (the own windows'): a Default / Modern switch while the window shows lays it again in the
-- new look (a hidden one reads it on its next show: Showing)
function Shell.SkinFollow(shell, isDefault)
	if shell.kit or not shell.frame:IsShown() or (shell.game or false) == (isDefault and true or false) then
		return
	end
	shell:Switch(false)
	if shell.fit then
		shell:Fit()
	end
end

-- the window's soft shade as UI Shade has it, as the rim's round shade
-- partner: shown in the modern look while the Windows area's shade is on
-- (Kit:ShadeOn), at FLAT.SHADE's alpha scaled by the shade's strength (that
-- alpha at the default strength)
function Shell:ShadeWindow()
	local shade = self.shade
	if not shade then
		return
	end
	local on = not self.kit and not (Kit.ShadeOn and not Kit:ShadeOn("windows"))
	shade:SetShown(on)
	local settings = Kit.shadeSettings
	local default = settings and Num(settings.default)
	if on and default and default > 0 and Kit.ShadeStrength then
		local alpha = FLAT.SHADE.alpha * Kit:ShadeStrength() / default
		if shade.alpha ~= alpha then
			shade:SetStrength(alpha)
		end
	end
end

-- the brand's parts over its column: a column in the window's body (a child
-- frame, or deeper) stands over the window's own regions and its low
-- children, so the rim and a row's hairline go one level over it, the title's
-- plate and the close kept over them (raised only, never lowered)
function Shell:LevelBrand(column)
	local base = Num(self.frame:GetFrameLevel()) or 0
	local owner = column.GetFrameLevel and column or (column.GetParent and column:GetParent())
	local level = math.max(base + LEVEL_CREST, (owner and Num(owner:GetFrameLevel()) or base) + 1)
	if self.rim then
		self.rim:SetFrameLevel(level)
	end
	if self.brandHolder then
		self.brandHolder:SetFrameLevel(level)
	end
	local plate, close = self.plate, self.close
	local top = level
	if plate then
		top = Num(plate:GetFrameLevel()) or level
		if top <= level then
			top = level + 1
			plate:SetFrameLevel(top)
		end
	end
	if close and (Num(close:GetFrameLevel()) or 0) <= top then
		close:SetFrameLevel(top + 1)
	end
end

-- The modern look laid: the emblem's rim and the title on the strip, or at
-- the head of the brand's column (none yet: left where they are, until
-- shell:Brand hands it), the title in the title face
function Shell:LayModern()
	local frame, rim, title = self.frame, self.rim, self.title
	local shape = self.brandShape
	local column = self.brandColumn
	local spec = shape and FLAT[shape]
	if spec and not column then
		return
	end
	if spec then
		self:LevelBrand(column)
	end
	if rim then
		rim:ClearAllPoints()
	end
	if title then
		title:ClearAllPoints()
		Kit:TitleFont(title, true)
	end
	if shape == "block" then
		if rim then
			rim:SetPoint("CENTER", column, "TOP", 0, -spec.rimY)
		end
		if title then
			title:SetJustifyH("CENTER")
			title:SetPoint("CENTER", column, "TOP", 0, -spec.titleY)
		end
	elseif shape == "row" then
		if rim then
			rim:SetPoint("CENTER", column, "TOPLEFT", spec.rim / 2, -spec.rimY)
		end
		if title then
			title:SetJustifyH("LEFT")
			title:SetPoint("LEFT", column, "TOPLEFT", (rim and spec.rim + spec.gap or 0), -spec.rimY)
			title:SetPoint("RIGHT", column, "TOPRIGHT", 0, -spec.rimY)
		end
		local holder, line = self.brandHolder, self.brandLine
		if holder then
			holder:ClearAllPoints()
			holder:SetAllPoints(column)
		end
		if line then
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", column, "TOPLEFT", 0, -spec.line)
			line:SetPoint("TOPRIGHT", column, "TOPRIGHT", 0, -spec.line)
		end
	else
		local inset, mid = self.inset, -FLAT.STRIP / 2
		if rim then
			rim:SetPoint("LEFT", frame, "TOPLEFT", inset, mid)
		end
		if title then
			title:SetJustifyH("LEFT")
			title:SetPoint("LEFT", frame, "TOPLEFT", inset + (rim and FLAT.RIM + FLAT.GAP or 0), mid)
			title:SetPoint("RIGHT", frame, "TOPRIGHT", -(inset + (self.close and self.closeSize + FLAT.GAP or 0)), mid)
		end
	end
end

-- the drag band: full width from the top, down to the look's grab line (the
-- painted look's opts.grabBottom; the strip's foot, or opts.brand's grab; a
-- painting's spec.grab)
function Shell:LayGrab()
	local grab = self.grab
	grab:ClearAllPoints()
	grab:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, 0)
	local foot = self.kit and (self.covered and self.coverGrab or self.grabBottom) or self.flatGrab
	if self.game then
		foot = -MelloUI.Skin.WINDOW.bar   -- (the game's window frame: its title bar)
	end
	if self.painting then
		foot = -(tonumber(self:PaintingSpec().grab) or -GRAB_BOTTOM)
	end
	grab:SetPoint("BOTTOMRIGHT", self.frame, "TOPRIGHT", 0, foot)
end

--------------------------------------------------------------------------------
-- A painted window (opts.painting, 1.2.4: the configurator; docs/plans/configurator-shell.md): one painting a look as
-- the whole ground, the emblem in its painted ring and the title beside it, the edge as the look has it
--------------------------------------------------------------------------------

-- the look on show: the kit's while it dresses the window, else the skin's (MelloUI.Skin)
function Shell:Look()
	if self.kit then
		return "oldschool"
	end
	local Skin = rawget(MelloUI, "Skin")
	return (Skin and Skin.IsDefault()) and "default" or "modern"
end

function Shell:PaintingSpec()
	local p = self.painting
	return p and (p[self:Look()] or p.modern) or nil
end

-- made with the window (its first open): the ground, the brand on a holder over the window's columns, the rim (none
-- while the kit dresses it: its rail is the edge then), the soft shade round it
function Shell:BuildPainting()
	local frame = self.frame
	local ground = frame:CreateTexture(nil, "BACKGROUND", nil, FLAT.GROUND)
	ground:SetAllPoints(frame)
	self.ground = ground
	local holder = CreateFrame("Frame", nil, frame)
	holder:SetFrameLevel(frame:GetFrameLevel() + LEVEL_CREST)
	holder:EnableMouse(false)
	holder:SetAllPoints(frame)
	self.brandHolder = holder
	local emblem = holder:CreateTexture(nil, "ARTWORK")
	self.emblem = emblem
	local title = holder:CreateFontString(nil, "OVERLAY", W.FontObject("GameFontNormalHuge"))
	title:SetJustifyH("LEFT")
	title:SetWordWrap(false)
	title:SetText(self.titleText or "")
	Kit:Paint(title, "selectedTrim", "text")
	self.title = title
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.Add and not self.bare then
		local shell = self
		Rims:Add(frame, { shown = function() return not shell.kit end })
	end
	local shade = not self.bare and MelloUI.Shade and MelloUI.Shade:Band(frame, FLAT.SHADE)
	if shade then
		shade:Anchor(frame)
		self.shade = shade
		if not shadeListening then
			shadeListening = true
			MelloUI:On("shade", Shells_OnShade, "Kit own windows")
		end
	end
	-- (a Default / Modern switch: laid again, the window's own parts with it)
	local Skin = rawget(MelloUI, "Skin")
	if Skin and Skin.Follow then
		Skin.Follow(self, Shell.SkinSwitched)
	end
end

-- the painting, the emblem and the title as the look on show has them (the title's face the look's: the kit's title
-- face with the kit, else MelloUI's copy of the game font, the game's own under Default; its size the spec's)
function Shell:LayPainting()
	local spec = self:PaintingSpec()
	local ground = self.ground
	if not (spec and ground) then
		return
	end
	if self.groundFile ~= spec.file then
		self.groundFile = spec.file
		ground:SetTexture(spec.file)
	end
	local c = spec.coords or { 0, 1, 0, 1 }
	ground:SetTexCoord(c[1], c[2], c[3], c[4])
	local ring, emblem = spec.ring, self.emblem
	if ring and emblem then
		local size = ring.size or 58
		emblem:ClearAllPoints()
		emblem:SetSize(size, size)
		emblem:SetPoint("CENTER", self.frame, "TOPLEFT", ring.x, -ring.y)
		MelloUI.Icons.Set(emblem, self.emblemTexture or LOGO, size)
	end
	local title, at = self.title, spec.title
	if title and at then
		Kit:TitleFont(title, false)
		title:SetFontObject(W.FontObject("GameFontNormalHuge"))
		if self.kit then
			Kit:TitleFont(title, true)
		end
		local ok, face, _, flags = pcall(title.GetFont, title)
		if ok and type(face) == "string" and at.size then
			MelloUI:SetFace(title, face, at.size, type(flags) == "string" and flags or "")
		end
		title:ClearAllPoints()
		title:SetPoint("LEFT", self.frame, "TOPLEFT", at.x, -at.y)
	end
end

-- (2.1.116, MelloUI_Book's pages) another painting for the same window, the same size: laid now when it is built
-- (else at its first open)
function Shell:SetPainting(painting)
	self.painting = painting
	if self.paintingBuilt then
		self:LayPainting()
	end
end

-- MelloUI.Skin's follower (the painted windows'): Default <-> Modern -- the look laid again, the window's listeners told
-- (the kit's look unchanged)
function Shell.SkinSwitched(shell)
	if not shell.paintingBuilt then
		return
	end
	shell:LayPainting()
	shell:LayGrab()
	for i = 1, #shell.onKit do
		local ok, err = pcall(shell.onKit[i], shell, shell.kit)
		if not ok then
			geterrorhandler()(err)
		end
	end
end

function Shell:Inset(edge, top)
	if self.kit then
		return edge, top
	end
	if self.game then
		-- (the game's window frame: the content under its portrait as the painted look has it under its corner ring,
		-- never over the title bar; the modern look's one inset at the sides)
		return self.inset, math.min(tonumber(top) or -FLAT.TOP, -FLAT.TOP)
	end
	return self.inset, self.brandShape and -self.inset or -FLAT.TOP
end

function Shell:Brand(column)
	self.brandColumn = column
	if self:Branded() then
		self:LayModern()
		self:LayClose()
	end
	local spec = self.brandShape and FLAT[self.brandShape]
	return spec and spec.room or 0
end

-- the look switched (the shell's own state, then its listeners): the kit's, else the game's window frame under the
-- Default skin (lk-12), else the modern look
function Shell:Switch(on)
	self.kit = on
	self.game = (not on and not self.painting and SkinDefault()) or false
	self:Lay()
	local reps, painted = self.reps, self.paintedOnly
	if not self.game then
		self:LevelOwn()
	end
	-- (2.1.116: covered, another dressing stands in for the kit's -- its reps off, its anchors hidden: shell:Cover)
	if on and not self.covered then
		-- (the kit's anchors shown first: its reps and its dressing stand on them)
		for i = 1, #painted do
			painted[i]:SetShown(true)
		end
		for i = 1, #reps do
			reps[i]:Enable()
		end
		for _, entry in ipairs(self.skin.followers) do
			entry.rep:SetShown(entry.region:IsShown())
		end
		self:RunQueue()
		-- (a choice made while the kit look was off)
		self:SetBackground()
	else
		for i = 1, #reps do
			reps[i]:Disable()
		end
		for i = 1, #painted do
			painted[i]:SetShown(false)
		end
		if not on and not self.painting then
			self:BuildModern()
			-- (after the plates' own switch -- off, the title and the close back where they found them: 0.20.1)
			if self.game then
				self:BuildGame()
				self:LayGame()
			else
				self:LayModern()
			end
		end
	end
	self:LayPainting()
	self:LayGrab()
	self:LayClose()
	for i = 1, #self.plains do
		self.plains[i]:SetShown(not on)
	end
	self:ShowLook()
	self:ShadeWindow()
	local Rims = rawget(MelloUI, "Rims")
	if type(Rims) == "table" and Rims.Lay then
		Rims:Lay()   -- (its rim: the modern look's only)
	end
	for i = 1, #self.onKit do
		local ok, err = pcall(self.onKit[i], self, on)
		if not ok then
			geterrorhandler()(err)
		end
	end
end

function Shell:SetKit(on)
	on = on and true or false
	if on == self.kit or not self.frame:IsShown() then
		return
	end
	self:Switch(on)
	if self.fit then
		self:Fit()
	end
end

-- (2.1.116, MelloUI_Book's backpack) another dressing stands in for the kit's while the kit's look is on, or the kit's
-- back; `grab`: the drag band's foot meanwhile (a negative y). Laid again now while the kit's look is on
function Shell:Cover(on, grab)
	on = on and true or false
	self.coverGrab = tonumber(grab) or self.coverGrab
	if on == (self.covered or false) then
		self:LayGrab()
		return
	end
	self.covered = on
	if self.kit then
		self:Switch(true)
	end
end

-- The page's piece (opts.background) laid on the kit's page stone: the
-- picture's own SetPiece (the one the bank's page takes the same choice
-- through), which repeats a tile at the UI's one density and lays it again
-- as the page shows or changes size; "dark" painted by its palette key (a
-- new palette paints it again). `value`: a new choice (a value or a function
-- answering one); nil: the window's choice read again. A window that has
-- none keeps the kit's stone (nothing done), as does a page not made yet
-- (the kit's dressing reads it then).
function Shell:SetBackground(value)
	if value ~= nil then
		self.background = value
	end
	local page, choice = self.page, self.background
	if choice == nil or not (page and page.SetPiece) then
		return
	end
	if type(choice) == "function" then
		choice = Reported(pcall(choice))
	end
	page:SetPiece(type(choice) == "string" and choice or nil)
end

-- on every show: the look as Kit:IsOn answers now (a switch made while it
-- was hidden), the fit, the sound (`opened`: a real open, not the UI shown
-- again around the open window)
function Shell:Showing(opened)
	local want = Kit:IsOn(self.area) and true or false
	-- (lk-12: a Default / Modern switch made while it was hidden, the game's window frame with it)
	local game = not want and not self.painting and SkinDefault()
	if want ~= self.kit or game ~= self.game then
		self:Switch(want)
	elseif want then
		-- (a choice made while it was hidden: a profile loaded, ...)
		self:SetBackground()
	end
	if self.fit then
		self:Fit()
	end
	if self.sounds and opened then
		MelloUI:PlayUISound("window_open")
	end
end

-- how far the window's dressing reaches past its edges (left, right, top,
-- bottom, in its own units): the outer rail with the kit, the crest or the
-- corner ring, the plate riding the rail; the game's window frame's corners;
-- nothing in the modern look (its shade is no part to keep on the screen)
function Shell:Overhang()
	if self.game then
		local out = MelloUI.Skin.WINDOW.out
		return out[1], out[2], out[3], out[4]
	end
	if not self.kit or self.covered then
		return 0, 0, 0, 0
	end
	local out = Kit:OuterRailOutset()
	local l, r, t, b = out, out, out, out
	if self.crest then
		t = math.max(t, self.crestTop or 0)
		l = math.max(l, self.crestLeft or 0)
	end
	local rep = self.plateRep
	if self.kit and self.plateKind == "rail" and rep and rep.strip then
		local lift = Kit:TitleOnRail(rep.strip)
		t = math.max(t, lift + (rep.strip.height or 0) / 2)
	end
	return l, r, t, b
end

-- the largest scale at which the window and its dressing fit the screen
-- (nil: nothing to measure yet); Fit's, and the settings window's own scale
-- slider's ceiling (Suggestion 1, point 7, 2026-11-04)
function Shell:Room()
	local frame = self.frame
	local okS, sw, sh = pcall(UIParent.GetSize, UIParent)
	sw, sh = okS and Num(sw), okS and Num(sh)
	local w, h = Num(frame:GetWidth()), Num(frame:GetHeight())
	if not (sw and sh and w and h and sw > 0 and sh > 0 and w > 0 and h > 0) then
		return nil
	end
	local l, r, t, b = self:Overhang()
	return math.min((sw - FIT_MARGIN) / (w + l + r), (sh - FIT_MARGIN) / (h + t + b))
end

-- scaled down to fit the screen with its dressing (never up, and not while
-- the mover holds a scale the user gave it), then kept on the screen with
-- its crest
function Shell:Fit()
	local frame = self.frame
	local key = self.mover and self.mover.key
	local pos = key ~= nil and MelloUI:GetPosition(key)
	local room = not (pos and pos.scale) and self:Room()
	if room then
		local fit = math.min(1, room)
		local scale = Num(frame:GetScale()) or 1
		if math.abs(scale - fit) > 0.001 then
			Kit:SetFrameScale(frame, fit)
		end
	end
	MelloUI:FitOnScreen(frame, self.bounds)
end

-- a window's name put in UISpecialFrames (once) or taken out
local function Special(name, on)
	local list = UISpecialFrames
	if not name or type(list) ~= "table" then
		return
	end
	for i = #list, 1, -1 do
		if list[i] == name then
			if on then
				return
			end
			table.remove(list, i)
		end
	end
	if on then
		tinsert(list, name)
	end
end

-- the name a window stands in the list by: its Escape stand-in's when it has steps (EscapeSteps), else its own
local function EscName(shell)
	local stepper = shell.stepper
	return stepper and stepper:GetName() or shell.frame:GetName()
end

-- (while a question holds Escape, another shell's setting is only
-- recorded: its name comes back when the question closes; the same while
-- the shell's own hold is on)
function Shell:SetEscape(on)
	on = on and true or false
	self.escape = on
	Special(EscName(self), on and not self.escapeHeld and not (escapeHold and escapeHold ~= self))
end

-- Escape in steps (Suggestion 1, point 4, 2026-11-04): a window whose own pieces Escape undoes first, one a press
-- (the configurator's cog panel, its search's text, a picked part), stands in the list by a stand-in frame of its own,
-- shown while the window shows. The game's walk hides the stand-in, which asks the window's steps: one undone, it
-- shows again and the window stays; none left, the window hides as before. A piece in the list itself (a flyout)
-- still holds the window's Escape (HoldEscape: the stand-in's name out meanwhile), so a press is one step.
--   shell:EscapeSteps(fn)   fn() -> true when it undid one
local StepperHidden = Shared("OnHide on a window's Escape stand-in", function(stepper)
	-- (put away with the window, or a parent's hide: no step)
	if stepper.quiet or stepper:IsShown() then
		return
	end
	local shell = stepper.shell
	local frame = shell.frame
	if not frame:IsShown() then
		return
	end
	local ok, undone = pcall(shell.steps)
	if not ok then
		geterrorhandler()(undone)
	end
	if ok and undone then
		stepper:Show()
	else
		frame:Hide()
	end
end, "script")

function Shell:EscapeSteps(fn)
	self.steps = fn
	if self.stepper or not self.frame:GetName() then
		return
	end
	-- (the window's own name out of the list: its stand-in's in its place)
	Special(self.frame:GetName(), false)
	local stepper = CreateFrame("Frame", self.frame:GetName() .. "EscapeSteps", UIParent)
	stepper.shell = self
	stepper:Hide()
	Perf.SetScript(stepper, "OnHide", StepperHidden)
	self.stepper = stepper
	if self.frame:IsShown() then
		stepper:Show()
	end
	self:SetEscape(self.escape)
end

-- A piece of the window that Escape closes first (a picture row's flyout,
-- W.PictureMenu, in UISpecialFrames itself) holds the window's Escape while
-- it is open, as a question holds every shell's (MelloUI:Confirm, below):
-- the window's name out of the list, its setting kept, and back a frame
-- after the hold ends -- never inside the game's walk of the list, which
-- would still find it there and close the window with its flyout. A hold
-- taken again within that frame keeps it out.
local released = setmetatable({}, { __mode = "k" })   -- [shell] = true: its hold ends at the next frame

local function EndHolds()
	for shell in pairs(released) do
		released[shell] = nil
		shell.escapeHeld = nil
		Special(EscName(shell), shell.escape and not (escapeHold and escapeHold ~= shell))
	end
end

function Shell:HoldEscape(on)
	if on then
		released[self] = nil
		self.escapeHeld = true
		Special(EscName(self), false)
	elseif self.escapeHeld and not released[self] then
		released[self] = true
		C_Timer.After(0, EndHolds)
	end
end

--------------------------------------------------------------------------------
-- Kit:OwnWindow
--------------------------------------------------------------------------------

-- the shell a window already has (nil for none; nothing is made): a piece
-- that opens over a window finds its window's shell whatever its caller
-- passed (a picture row's flyout, W.PictureMenu)
function Kit:ShellOf(frame)
	return frame and shells[frame] or nil
end

function Kit:OwnWindow(frame, opts)
	if not frame then
		return nil
	end
	if shells[frame] then
		return shells[frame]
	end
	opts = opts or {}
	local shell = setmetatable({
		frame = frame, area = opts.area, kit = self:IsOn(opts.area) and true or false,
		reps = {}, queue = {}, plains = {}, onKit = {}, bounds = {}, paintedOnly = {}, modernOnly = {}, game = false,
		fit = opts.fit and true or false, sounds = opts.sounds and true or false,
		background = opts.background, covered = opts.cover and true or false,
		-- (the modern look's: its content inset, the drag band of each look)
		inset = tonumber(opts.inset) or FLAT.IN, grabBottom = opts.grabBottom or GRAB_BOTTOM, flatGrab = -FLAT.STRIP,
	}, Shell)
	local brand = opts.brand
	if brand then
		local spec = type(brand) == "table" and brand or {}
		local shape = type(brand) == "table" and brand.shape or brand
		shell.brandShape = shape == "row" and "row" or "block"
		shell.flatGrab = tonumber(spec.grab) or shell.flatGrab
		shell.brandClose = type(spec.close) == "table" and spec.close or nil
	end
	shell.skin = { reps = shell.reps, followers = {} }
	shell.replace = function(region, ropts)
		return shell:Replace(region, ropts)
	end
	shells[frame] = shell
	-- (2.1.49) the pad drives it while it shows in the Gamepad UI (MelloUI.Gamepad: D-pad, A, B closes it)
	local Pad = rawget(MelloUI, "Gamepad")
	if Pad then
		Pad.Window(frame, { shell = shell })
	end
	local base = frame:GetFrameLevel()
	if opts.painting then
		return self:OwnPaintedWindow(shell, opts)
	end
	-- (lk-12) the game's window frame while the kit is off under the Default skin
	shell.game = not shell.kit and SkinDefault()

	-- the page: the game's rock, the region the kit's page stone replaces
	-- (DressFrame; it shows only if the stone is missing)
	local bg = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
	bg:SetTexture(ROCK, "REPEAT", "REPEAT")
	bg:SetHorizTile(true)
	bg:SetVertTile(true)
	local bgIn = (opts.ring and opts.ring.at == "tl") and GAME_BG_IN or GAME_BG_IN_NOPORTRAIT
	bg:SetPoint("TOPLEFT", frame, "TOPLEFT", bgIn, -GAME_BG_TOP)
	bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -GAME_BG_EDGE, GAME_BG_EDGE)
	-- (its palette tint, the painted look's only)
	local tint = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	tint:SetPoint("TOPLEFT", frame, "TOPLEFT", PAGE_INSET, -PAGE_INSET)
	tint:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAGE_INSET, PAGE_INSET)
	self:Paint(tint, "mainWindow", "fill", 0.45)
	shell.bg, shell.tint = shell:Painted(bg), shell:Painted(tint)
	-- the calm ground over them both (sublevel 3: over the kit's stone too,
	-- a region in the rock's layer and sublevel), laid by the look (Lay);
	-- the painted look's only (the modern look's ground is its own)
	if opts.calm then
		local calm = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
		self:Paint(calm, "mainWindow", "fill", 1)
		shell.calm = shell:Painted(calm)
	end

	-- the drag strip across the top (under the crest and the plate, which
	-- take no mouse), down to the look's grab line (LayGrab)
	local grab = CreateFrame("Frame", nil, frame)
	grab:SetFrameLevel(base + LEVEL_GRAB)
	grab:EnableMouse(true)
	shell.grab = grab
	shell:LayGrab()

	-- the crest (or the corner ring) and its emblem (the region the kit's ring replaces; under ring.game the bag's
	-- portrait)
	local ring = opts.ring
	if ring then
		shell.ringAt = ring.at == "tl" and "tl" or "top"
		-- ring.game (a window standing in for a game window: the bag window): the game's own portrait corner, its
		-- art, its portrait's size and place, with the painted look -- no ring of ours (the user, 2026-10-10: the game
		-- windows' top-left portraits stay the game's; "you did not make that change on the backpack"); the modern
		-- look's strip wears its portrait in the kit's rim (onelook stage B; waiting for the user's yes)
		shell.gameCorner = (ring.game and shell.ringAt == "tl") and true or nil
		shell.ringSize = (self:Size("window/portrait_ring")) * (ring.scale or 1)
		shell.ringX, shell.ringY = tonumber(ring.x), tonumber(ring.y)
		shell.emblemTexture = ring.texture or LOGO
		shell.bagPortrait = ring.bag   -- (the modern look's rim wears the bag's portrait too)
		local crest = CreateFrame("Frame", nil, frame)
		crest:SetFrameLevel(base + (shell.gameCorner and LEVEL_GAME_PORTRAIT or LEVEL_CREST))
		crest:EnableMouse(false)
		local emblem = crest:CreateTexture(nil, "ARTWORK")
		emblem:SetAllPoints(crest)
		MelloUI.Icons.Set(emblem, shell.emblemTexture, shell.gameCorner and PLAIN_CORNER or shell.ringSize)   -- (2026-10-21: the copy for its size)
		if shell.gameCorner then
			-- (a bag's own portrait as the game's bag window draws it, C_Container.SetBagPortraitTexture: ring.bag)
			local C = rawget(_G, "C_Container")
			if ring.bag ~= nil and type(C) == "table" and C.SetBagPortraitTexture then
				MelloUI.Icons.Release(emblem)
				pcall(C.SetBagPortraitTexture, emblem, ring.bag)
			end
			-- (the game's portrait: round, its circle mask where the template has it)
			local mask = crest:CreateMaskTexture()
			mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetPoint("TOPLEFT", emblem, "TOPLEFT", GAME_MASK_IN, 0)
			mask:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMRIGHT", -GAME_MASK_IN, GAME_MASK_UP)
			emblem:AddMaskTexture(mask)
		end
		shell.crest, shell.plainEmblem = shell:Painted(crest), emblem
		shell.bounds[#shell.bounds + 1] = crest
	end

	-- the plate and the title on it; its palette box the region the kit's plate replaces (DressPlate)
	if opts.plate then
		shell.plateKind = opts.plate == "rail" and "rail" or "crest"
		local plate = CreateFrame("Frame", nil, frame)
		plate:SetFrameLevel(base + LEVEL_PLATE)
		plate:EnableMouse(false)
		if shell.plateKind == "rail" then
			-- a game window's title container
			plate:SetPoint("TOPLEFT", frame, "TOPLEFT", 58, -1)
			plate:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -24, -1)
			plate:SetHeight(PLATE_FIT)
		else
			plate:SetSize(opts.plateWidth or 200, PLATE_FIT * 1.5)
		end
		local fill = plate:CreateTexture(nil, "BACKGROUND")
		fill:SetAllPoints(plate)
		self:Paint(fill, "raisedPanel", "fill", 1)
		shell.plateFill, shell.plateEdges = fill, W.Edges(plate, "trim")   -- (four 1 px lines, the widget set's)
		-- (the modern look: no box, the title on its strip or brand)
		shell:Painted(fill)
		for i = 1, #shell.plateEdges do
			shell:Painted(shell.plateEdges[i])
		end
		local title = plate:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
		title:SetPoint("CENTER", plate, "CENTER", 0, 0)
		title:SetWordWrap(false)
		title:SetText(opts.title or "")
		self:Paint(title, "selectedTrim", "text")
		shell.plate, shell.title = plate, title
	end
	shell:Lay()

	if opts.close then
		-- (0.15.0: the widget set's flat close, "all flat", both looks; on the
		-- title plate's line, the plate's height)
		local close = W.CloseButton(frame, shell)
		close:SetFrameLevel(base + LEVEL_CLOSE)
		Perf.SetScript(close, "OnClick", Close_OnClick)
		shell.close = close
		shell.closeSize = Num(close:GetWidth()) or PLATE_FIT   -- (the widget's own size: the modern look's)
		Kit.ownClose[frame] = close
		shell:LayClose()
	end

	-- show and hide (before the mover, whose hooks come after)
	Perf.HookScript(frame, "OnShow", Shell_OnShow)
	Perf.HookScript(frame, "OnHide", Shell_OnHide)

	-- the look follows its area; the fit follows the UI scale
	if opts.area then
		MelloUI:On("look:" .. opts.area, function(on)
			shell:SetKit(on)
		end, shell)
	end
	if shell.fit and not scaleListening then
		scaleListening = true
		MelloUI:On("scale", Shells_OnScale, "Kit own windows")
	end
	if opts.escape then
		shell:SetEscape(true)
	end

	-- the mover (Core's one registry: its place, and its plate in Edit
	-- Layout), before the kit's dressing
	local mover = opts.mover
	if mover then
		shell.mover = MelloUI:RegisterMover(frame, grab, {
			key = mover.key, anchor = mover.anchor, default = mover.default or Centre, save = mover.save, reset = mover.reset,
			min = mover.min, max = mover.max, base = mover.base, plainDrag = mover.plainDrag, with = shell.bounds,
			label = mover.label, page = mover.page, group = mover.group, placeholder = mover.placeholder,
			resize = mover.resize, locked = mover.locked,
		})
	end

	-- the kit's dressing: now, or at the first switch on (the painted reskin's, MelloUI_Oldschool/Modules/KitWindowPainted.lua; none
	-- without it)
	local dress = Kit.__.ShellDress
	if dress then
		shell:Kit(dress.Frame, shell)
		if ring then
			shell:Kit(dress.Ring, shell)
		end
		if opts.plate then
			shell:Kit(dress.Plate, shell)
		end
	end
	if not shell.kit then
		shell:BuildModern()
		if shell.game then
			shell:BuildGame()
			shell:LayGame()
		else
			shell:LayModern()
		end
		shell:ShowLook()
	end
	-- (lk-12: a Default / Modern switch lays it again)
	local Skin = rawget(MelloUI, "Skin")
	if type(Skin) == "table" and Skin.Follow then
		Skin.Follow(shell, Shell.SkinFollow)
	end
	return shell
end

-- Kit:OwnWindow's painted window (opts.painting): the drag band, the shows and hides, the look's listener, the fit,
-- Escape, the mover, then the painting and the kit's dressing (the outer rail alone: the painting is the page)
function Kit:OwnPaintedWindow(shell, opts)
	local frame = shell.frame
	shell.painting = opts.painting
	shell.bare = opts.bare and true or false
	shell.titleText = opts.title
	shell.emblemTexture = opts.emblem or LOGO
	local grab = CreateFrame("Frame", nil, frame)
	grab:SetFrameLevel(frame:GetFrameLevel() + LEVEL_GRAB)
	grab:EnableMouse(true)
	shell.grab = grab
	Perf.HookScript(frame, "OnShow", Shell_OnShow)
	Perf.HookScript(frame, "OnHide", Shell_OnHide)
	if opts.area then
		MelloUI:On("look:" .. opts.area, function(on)
			shell:SetKit(on)
		end, shell)
	end
	if shell.fit and not scaleListening then
		scaleListening = true
		MelloUI:On("scale", Shells_OnScale, "Kit own windows")
	end
	if opts.escape then
		shell:SetEscape(true)
	end
	local mover = opts.mover
	if mover then
		shell.mover = MelloUI:RegisterMover(frame, grab, {
			key = mover.key, anchor = mover.anchor, default = mover.default or Centre, save = mover.save, reset = mover.reset,
			min = mover.min, max = mover.max, base = mover.base, plainDrag = mover.plainDrag, with = shell.bounds,
			label = mover.label, page = mover.page, group = mover.group, placeholder = mover.placeholder,
			resize = mover.resize, locked = mover.locked,
		})
	end
	shell:BuildPainting()
	shell.paintingBuilt = true
	local dress = Kit.__.ShellDress
	if dress and not shell.bare then
		shell:Kit(dress.Frame, shell)
	end
	shell:LayPainting()
	shell:LayGrab()
	return shell
end

--------------------------------------------------------------------------------
-- MelloUI:Confirm: the addon's one question dialog
--
--   MelloUI:Confirm({
--     text = "Replace ...?",   the question
--     accept = "Replace",      the accept button's label ("OK" when none)
--     cancel = "Cancel",       the cancel button's label ("Cancel" when none)
--     onAccept = fn,           fn() once the accept button closed it
--     onCancel = fn,           fn() once the cancel button, Escape or a newer
--                              question closed it (optional)
--     choices = { { label = "...", onClick = fn }, ... },
--                              one of several (2026-10-21, the guide addons):
--                              a column of buttons in the accept button's
--                              place, fn() once its button closed it; the
--                              cancel button under them (optional)
--     pad = { keys = { KEY = name }, press = fn },
--                              (2.1.49) answered by the pad's buttons in the
--                              Gamepad UI (Bind to Action Bar's "press the
--                              combination"): MelloUI.Gamepad reads those
--                              keys for it while it shows (G.Own), fn(name,
--                              down, say) -> "done" (accepted), "cancel" or
--                              nil (asked on; say(text) words it anew); the
--                              cancel button alone (optional)
--   })
-- One dialog for all of MelloUI's questions (one system per job): an own
-- window on the shell above -- the corner ring with the emblem, "MelloUI"
-- on the plate on the rail, Escape (which cancels), the fit, the sounds, the
-- calm ground (0.15.0); in the modern look the strip (it has no side column:
-- the emblem's rim, "MelloUI", no close) and the panel on the one inset
-- (ConfirmLay) -- a UIParent child at DIALOG strata, the question on
-- the dark inner panel (W.Panel, 2e) in the palette's text colour, the two
-- buttons the widget set's flat ones (the accept one the main action's
-- gold). Made on its first question, never at login (2f). One question at a
-- time: a second call replaces the one shown, which counts as cancelled.
-- Escape is the question's alone while it is shown: the window it was asked
-- from stays open (the other shells' Escape held, below).
-- It never uses the game's popups (StaticPopup_Show, StaticPopupDialogs):
-- with the Gamepad UI on, their gamepad handler and binding stack would run
-- as MelloUI's code, and the game then blocks its own protected calls (the
-- "blocked" popup, the Escape freeze). The D-pad does not reach this dialog
-- (it is not a game panel; the cursor does), so nothing is asked here on its
-- own while the Gamepad UI is on (the installer's alt question waits).
--------------------------------------------------------------------------------

local CONFIRM_TITLE = "MelloUI"
local CONFIRM_W = 420
local CONFIRM_Y = 120          -- its centre this far above the screen's
local CONFIRM_TOP = -64        -- the question's panel under the corner ring
local CONFIRM_EDGE = 28        -- the panel's margin in the window (on the calm ground, clear of its band)
local CONFIRM_PAD = 14         -- the question's margin in the panel
local CONFIRM_BODY = 64        -- the panel's least height
local CONFIRM_FOOT = 66        -- the band of the buttons under the panel
local CONFIRM_BUTTON_W, CONFIRM_BUTTON_H, CONFIRM_BUTTON_Y = 120, 24, 28
local CONFIRM_GAP = 12         -- between the two buttons
-- (the modern look, pick C: no side column, so the strip; the panel on the one inset from FLAT.TOP, the same 14
-- from the panel to the buttons: a 64 high question stands 150 high, 194 painted)
local CONFIRM_FLAT_FOOT = 56
local CONFIRM_CHOICE_W, CONFIRM_ROW = 240, 6   -- a choice's least width; between the choices

-- the dialog's parts (made on the first question; the choice buttons on the first question with choices) and the
-- question shown
local confirm = { frame = nil, shell = nil, body = nil, text = nil, accept = nil, cancel = nil, choices = {}, opts = nil }

-- The game's Escape hides every shown UISpecialFrames window at once
-- (CloseSpecialWindows, after the game's own dialogs had their turn), so the
-- window a question was asked from (the configurator, the Restock List)
-- would close with it, where the game's popup took the key alone. While a
-- question is shown the other shells' names leave the list (their setting
-- kept: a SetEscape meanwhile is only recorded), and they come back a frame
-- after it closes: never inside the game's walk of the list, which would
-- still find them there and hide them all the same.
local function HoldEscape()
	if escapeHold then
		return
	end
	escapeHold = confirm.shell
	for _, shell in pairs(shells) do
		if shell ~= escapeHold and shell.escape then
			Special(EscName(shell), false)
		end
	end
end

local function ReleaseEscape()
	-- (a question shown again meanwhile holds on)
	if not escapeHold or confirm.opts then
		return
	end
	escapeHold = nil
	for _, shell in pairs(shells) do
		if shell.escape and not shell.escapeHeld then
			Special(EscName(shell), true)
		end
	end
end

-- the question answered: the answer's own function FIRST, the dialog closed after it (a question the answer asks in
-- turn is the one shown then: the dialog stays, with the new question).
-- (2.1.58) Until then the dialog was hidden before the answer ran, and in this client hiding the clicked button's
-- window ends that click's permission: what the game allows only from the player's own click (Discard's delete,
-- DeleteCursorItem) was refused in onAccept. Seen in the test client, 2026-11-17, real clicks, MelloUI's code alone:
-- the bin's own click threw a white item away, the same item through the question got "Interface action failed
-- because of an AddOn" (ADDON_ACTION_BLOCKED); with the answer first it goes. The user's picture: a white scroll,
-- "the game did not let MelloUI throw ... away" at every try -- no white item could ever go through the question.
-- An answer that throws still closes the dialog: its error is handed to the game's handler after.
local ConfirmSecureOff   -- (below)

local function Answer(accepted, index)   -- index: the choice picked (opts.choices)
	local opts = confirm.opts
	confirm.opts = nil
	ConfirmSecureOff()
	local fn
	if opts then
		local choice = index and type(opts.choices) == "table" and opts.choices[index]
		if type(choice) == "table" then
			fn = choice.onClick
		elseif accepted then
			fn = opts.onAccept
		else
			fn = opts.onCancel
		end
	end
	local ok, err = true, nil
	if type(fn) == "function" then
		ok, err = pcall(fn)
	end
	-- (a question asked meanwhile holds the dialog and the escape)
	if not confirm.opts then
		confirm.frame:Hide()
	end
	C_Timer.After(0, ReleaseEscape)
	if not ok then
		geterrorhandler()(err)
	end
end

local Accept_OnClick = Shared("OnClick on the confirm dialog's accept button", function()
	Answer(true)
end, "script")

local Cancel_OnClick = Shared("OnClick on the confirm dialog's cancel button", function()
	Answer(false)
end, "script")

local Choice_OnClick = Shared("OnClick on a confirm dialog's choice button", function(self)
	Answer(true, self.choiceIndex)
end, "script")

-- Escape (UISpecialFrames) hides it: the question cancelled. A hide while it
-- stays shown is the parent's (Alt+Z, a cinematic): the question waits.
local Confirm_OnHide = Shared("OnHide on the confirm dialog", function(frame)
	if frame:IsShown() or not confirm.opts then
		return
	end
	Answer(false)
end, "script")

-- a button's label, the button widened for a long one
local function Label(button, text)
	button:SetText(MelloUI.Lang.T(text))
	local fs = button:GetFontString()
	local w = fs and Num(fs:GetStringWidth())
	button:SetWidth(math.max(CONFIRM_BUTTON_W, (w or 0) + 2 * CONFIRM_PAD))
end

-- The dialog laid for the look on show and the question in it (at every
-- question, and the shell's OnKit): the panel under the corner ring and the
-- rail's plate (painted), or under the strip on the one inset (the modern
-- look); the question's width in it, the panel as tall as the question, the
-- buttons the same 14 under it, the window round them
local function ConfirmLay(sh)
	local f, body, text = confirm.frame, confirm.body, confirm.text
	local edge, top = sh:Inset(CONFIRM_EDGE, CONFIRM_TOP)
	local foot = sh.kit and CONFIRM_FOOT or CONFIRM_FLAT_FOOT
	body:ClearAllPoints()
	body:SetPoint("TOPLEFT", f, "TOPLEFT", edge, top)
	body:SetPoint("TOPRIGHT", f, "TOPRIGHT", -edge, top)
	text:SetWidth(CONFIRM_W - 2 * (edge + CONFIRM_PAD))
	local h = Num(text:GetStringHeight()) or 0
	local height = math.max(CONFIRM_BODY, h + 2 * CONFIRM_PAD)
	body:SetHeight(height)
	local y = foot - CONFIRM_FOOT + CONFIRM_BUTTON_Y
	-- one of several: the choices a column in the accept button's place, the cancel button centred under them
	local list = confirm.opts and type(confirm.opts.choices) == "table" and confirm.opts.choices or nil
	local rows = list and #list or 0
	for i, b in ipairs(confirm.choices) do
		b:ClearAllPoints()
		b:SetPoint("BOTTOM", f, "BOTTOM", 0, y + (rows - i + 1) * (CONFIRM_BUTTON_H + CONFIRM_ROW))
		b:SetShown(i <= rows)
	end
	local padded = confirm.opts and confirm.opts.pad and true or false   -- (the pad answers it: no accept button)
	confirm.accept:SetShown(rows == 0 and not padded)
	confirm.accept:ClearAllPoints()
	confirm.accept:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -CONFIRM_GAP / 2, y)
	confirm.cancel:ClearAllPoints()
	if rows > 0 or padded then
		confirm.cancel:SetPoint("BOTTOM", f, "BOTTOM", 0, y)
	else
		confirm.cancel:SetPoint("BOTTOMLEFT", f, "BOTTOM", CONFIRM_GAP / 2, y)
	end
	f:SetHeight(-top + height + foot + rows * (CONFIRM_BUTTON_H + CONFIRM_ROW))
end

local function BuildConfirm()
	local f = CreateFrame("Frame", "MelloUIConfirmDialog", UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetSize(CONFIRM_W, -CONFIRM_TOP + CONFIRM_BODY + CONFIRM_FOOT)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, CONFIRM_Y)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:Hide()
	-- (its own script before the shell's hooks: SetScript drops hooks)
	Perf.SetScript(f, "OnHide", Confirm_OnHide)
	local shell = Kit:OwnWindow(f, { area = "config", ring = { at = "tl" }, plate = "rail", title = CONFIRM_TITLE,
		escape = true, fit = true, sounds = true, calm = true })
	-- the question on the dark inner panel on the calm ground (the eye strain
	-- rule; one surface, one panel)
	local body = W.Panel(f)
	local text = W.Text(body, "GameFontHighlight", nil, "text")
	text:SetJustifyH("CENTER")
	text:SetJustifyV("MIDDLE")
	text:SetPoint("CENTER", body, "CENTER", 0, 0)
	-- accept on the left, cancel on the right (as the game's dialogs); the
	-- accept one the main action
	local accept = W.Button(f, "", CONFIRM_BUTTON_W, shell, { height = CONFIRM_BUTTON_H, onClick = Accept_OnClick, gold = true })
	local cancel = W.Button(f, "", CONFIRM_BUTTON_W, shell, { height = CONFIRM_BUTTON_H, onClick = Cancel_OnClick })
	confirm.frame, confirm.shell, confirm.body, confirm.text = f, shell, body, text
	confirm.accept, confirm.cancel = accept, cancel
	ConfirmLay(shell)
	-- (a look switched while a question shows, or at its show)
	shell:OnKit(ConfirmLay)
end

-- (2.1.116, MelloUI_Book's More: the game's Use of a worn item, from the pad's Y) a choice that acts securely
-- (choice.secure = { attribute = value, ... }: a SecureActionButtonTemplate's, type "item" and item "13" -- the worn
-- trinket's use, which plain code may not do): a secure button of the dialog's own (MelloUIConfirmSecure, made at the
-- first such question) laid over that choice's row, set out of a fight. The mouse clicks it; the pad's A on the row
-- clicks it too (the dialog's `target`, MelloUI.Gamepad); its click answers the question as the row's would. On
-- UIParent, not in the dialog (a dialog with a protected child could not be hidden in a fight); hidden with the
-- question, and as a fight starts (the row then does nothing). Never laid in a fight
local function ConfirmSecure_PostClick(self)
	if confirm.opts and self.index then
		Answer(true, self.index)
	end
end

local function ConfirmSecure_OnEnter(self)
	local row = self.row
	local fn = row and row:GetScript("OnEnter")
	if fn then
		fn(row)
	end
end

local function ConfirmSecure_OnLeave(self)
	local row = self.row
	local fn = row and row:GetScript("OnLeave")
	if fn then
		fn(row)
	end
end

local function ConfirmSecure_OnEvent(self)
	self:Hide()   -- (PLAYER_REGEN_DISABLED: the last moment before the fight's lock)
	self.row, self.index = nil, nil
end

ConfirmSecureOff = function()
	local s = confirm.secure
	if not s or InCombatLockdown() then
		return
	end
	for k in pairs(s.set) do
		s:SetAttribute(k, nil)
	end
	wipe(s.set)
	s.row, s.index = nil, nil
	s:Hide()
end

local function ConfirmTarget(c)
	local s = confirm.secure
	if s and s.row == c and s:IsShown() then
		return s:GetName()
	end
	return nil
end

local function ConfirmSecure(opts)
	ConfirmSecureOff()
	local at
	for i, choice in ipairs(type(opts.choices) == "table" and opts.choices or {}) do
		if type(choice) == "table" and type(choice.secure) == "table" then
			at = i
			break
		end
	end
	if not at or InCombatLockdown() then
		return
	end
	local s = confirm.secure
	if not s then
		s = CreateFrame("Button", "MelloUIConfirmSecure", UIParent, "SecureActionButtonTemplate")
		s:RegisterForClicks("AnyUp")
		-- (acts on the release it hears: without it the client takes an addon button's click for a key press and,
		-- with the game's ActionButtonUseKeyDown on, a release-only button did nothing -- f124/secureclick B1)
		s:SetAttribute("useOnKeyDown", false)
		-- (one strata over the question's: the dialog is toplevel and raised at each question, and the client puts a
		-- raised toplevel frame's children over any other frame of its strata whatever their levels -- in DIALOG the
		-- row took the click, answered the question and nothing secure ran: seen in the test client 2026-12-09,
		-- f124/secureclick B2. Shown only while a question shows a secure choice: hidden at every answer, Escape,
		-- the next question and a fight's start)
		s:SetFrameStrata("FULLSCREEN_DIALOG")
		s.set = {}
		s:SetScript("PostClick", ConfirmSecure_PostClick)
		s:SetScript("OnEnter", ConfirmSecure_OnEnter)
		s:SetScript("OnLeave", ConfirmSecure_OnLeave)
		s:SetScript("OnEvent", ConfirmSecure_OnEvent)
		s:RegisterEvent("PLAYER_REGEN_DISABLED")
		s:Hide()
		confirm.secure = s
		local Pad = rawget(MelloUI, "Gamepad")
		if Pad and Pad.Extend then
			Pad.Extend(confirm.frame, { target = ConfirmTarget })
		end
	end
	local row = confirm.choices[at]
	for k, v in pairs(opts.choices[at].secure) do
		s:SetAttribute(k, v)
		s.set[k] = true
	end
	s:ClearAllPoints()
	s:SetAllPoints(row)
	s:SetFrameLevel(row:GetFrameLevel() + 5)
	s.row, s.index = row, at
	s:Show()
end

-- the pad's own reading of a question (opts.pad) for MelloUI.Gamepad, else nil (driven as any window)
-- (and its text said anew while it shows: fn's third argument, say(text) -- a question that counts, the bag window's
-- Split Stack)
local function Say(text)
	if confirm.frame and confirm.frame:IsShown() then
		confirm.text:SetText(MelloUI.Lang.T(text) or "")
		ConfirmLay(confirm.shell)
		confirm.shell:Fit()
	end
end

local function PadSpec(pad)
	if type(pad) ~= "table" or type(pad.keys) ~= "table" or type(pad.press) ~= "function" then
		return nil
	end
	return { keys = pad.keys, press = function(name, down)
		local said = pad.press(name, down, Say)
		if said == "done" then
			Answer(true)
		elseif said == "cancel" then
			Answer(false)
		end
	end }
end

function MelloUI:Confirm(opts)
	if type(opts) ~= "table" then
		return
	end
	if not confirm.frame then
		BuildConfirm()
	end
	local f = confirm.frame
	local Pad = rawget(MelloUI, "Gamepad")
	if Pad and Pad.Own then
		Pad.Own(f, PadSpec(opts.pad))
	end
	local replaced = confirm.opts
	confirm.opts = opts
	HoldEscape()
	confirm.text:SetText(MelloUI.Lang.T(opts.text) or "")
	Label(confirm.accept, opts.accept or "OK")
	Label(confirm.cancel, opts.cancel or "Cancel")
	-- (one of several: its buttons made on the first such question, then kept; all as wide as the widest label)
	local widest = CONFIRM_CHOICE_W
	for i, choice in ipairs(type(opts.choices) == "table" and opts.choices or {}) do
		local b = confirm.choices[i]
		if not b then
			b = W.Button(f, "", CONFIRM_CHOICE_W, confirm.shell, { height = CONFIRM_BUTTON_H, onClick = Choice_OnClick, gold = true })
			b.choiceIndex = i
			confirm.choices[i] = b
		end
		Label(b, type(choice) == "table" and choice.label or "")
		widest = math.max(widest, b:GetWidth())
	end
	for i = 1, type(opts.choices) == "table" and #opts.choices or 0 do
		confirm.choices[i]:SetWidth(widest)
	end
	-- the panel as tall as the question
	ConfirmLay(confirm.shell)
	if f:IsShown() then
		confirm.shell:Fit()
	else
		f:Show()
	end
	f:Raise()
	ConfirmSecure(opts)   -- (a choice that acts securely: its secure button over its row, laid after)
	-- the question it took the place of: cancelled (after, so a question
	-- its answer asks in turn comes last); the same one asked again stays
	if replaced and replaced ~= opts and type(replaced.onCancel) == "function" then
		replaced.onCancel()
	end
end
