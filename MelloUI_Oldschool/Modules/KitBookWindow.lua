--------------------------------------------------------------------------------
-- MelloUI Oldschool - the shared window shell on ChatGPT's painting (2.1.117; docs/plans/window-shell.md,
-- docs/plans/design-overhaul.md; the user: "Version A", "i want 1-1 similatiry to the concept!", "keep to the concept")
--
-- ONE dress for the game's windows in Oldschool's look: ChatGPT's painting of the concept's window (sheet 2 A's
-- Merchant window, emptied: Media/Window, cut by Tools/make_book_window.py; its numbers Media/WindowBook.lua,
-- ns.WindowBookData) on a frame of our own under the game's window -- the iron rail with its straps, the brass corner
-- brackets, the crimson banner, the medallion ring and the close seat, the cracked stone -- laid at one density
-- (Kit.BookHud's sheet with columns: its middle cut short or turned over and back for the window's width, its even
-- stone again for its length); the window's emblem in the ring (ChatGPT's, over the game's portrait, faded); the
-- window's title on the cloth (the game's own text, mirrored: the game's string is faded where it stands); the
-- painted close button on the seat, over the game's close button (its art faded), lit and pushed in with it. Of the
-- game's own parts only art is faded: nothing of the game's is moved, sized, re-scripted or written to.
--   Kit.BookWindow.Dress(f, o) -> d   a window's dress (made by Kit:SkinWindowShell's `book`; its parts at the first
--        enable): `o` = { emblem = (a name: the parts' "window_emblem_<name>"; nil, a ring with none), portrait =
--        (the game's portrait, faded), close = (the game's close button), title = (the game's title string),
--        titleText = (our own title, already translated, where the game's window has no title string: Split Stack's),
--        tabs =
--        { tab, ... } (bottom tabs the game hangs under the window: the painting's foot goes under the lowest one
--        that shows), art = { region, ... } (the game's frame art to fade), which = (the painting: "standard";
--        "small", the same at a second density for the small panels; "dialog", the confirm dialog's, no banner, its
--        medallion in the top middle; "small_bare", the small density's bare frame -- the rail, its brass corner
--        brackets and the stone, no cloth, ring or seat (no title, emblem or face drawn; a close button worn where the
--        game put it): its rails' outer edges on the window's, d:Page() the stone's insets, o.side and o.foot to stand
--        it further out), face = (the game's portrait shown IN the ring instead of an emblem -- a face
--        the window is about, the ready check's initiator: its own picture fitted to the ring's dark inside, put
--        back on disable as Kit:UnfitPortrait puts a portrait back), card = { left, top, right, bottom } (the parchment card under the window's text,
--        units in from its edges), above = (the painting over the window's top: the cloth's foot, or a dialog's
--        medallion's lower edge BW.MEDAL_IN under it; a painting with a close seat then holds the game's close
--        button on its seat, put back where the game had it on disable), foot = (units more painting under the
--        window: its even page laid further, as for a longer window -- room under a window's last row), side =
--        (units of painting past the window's left and right edges: the close button's place no longer decides
--        them), onScreen =
--        (a notice or toast the game hangs at the screen's edge: the painting's overhang goes inward where its
--        drawing would cross the play area's edge, at most till its rail meets the card), quiet = (no hook on the game's window or title: a popup's),
--        stack = (a popup the game stacks under another of its kind, its top on the other's foot: its painting under
--        the paintings and texts of those above it, so a medallion standing over its top tucks under the popup above
--        instead of covering its buttons), wear = { { fs = (a game's text), role = (a Design role), size = (units:
--        the concept's size instead of the role's) }, ... } (the game's texts in the role's face and size while the
--        window shows: set at each show, before the game lays the window; the game's font object put back by its name
--        on hide and disable; a player's own Interface text face wins, at that size), wearHost = (the frame whose own show and
--        hide carry o.wear -- a popup, whose painting may show a frame after it: the faces on before the game lays it;
--        nil: the window's, or a quiet dress's painting's), fits = (fn(d) -> false where the
--        window's content no longer fits what the game laid: the worn size steps down, o.wearSteps or BW.WEAR_STEPS,
--        and past the last the game's own font object stands again), wearSteps = { units under the size, ... },
--        label = (a Design role: the text buttons' labels ours on their plates in its face -- the game's faded, as a
--        button swaps its label's font object at each state), labelSize = (fn(plate) -> units: the label's size on a
--        plate `plate` units high, brass to brass; nil: the role's), inks = { (a game's label on the stone), ... } (in
--        the standard's light ink while dressed, BW.INK), plateRoom = (fn(button, h) -> up, down, side:
--        units a text button's plate may stand past the button over it, under it and at its sides; nil: none) }
--        No close button: the painting "<which>_noseat" where one is cut (the cloth ending in its tail, no seat: the
--        small frame's), the rails' outer edges on the window's.
--     d.key = "BookWindow"; d:Enable(); d:Disable(); d:SetShown(on); d:Lay()   a rep as Kit:Replace's are: the
--        panel's Activate / Deactivate reach it through its skin.reps
--     (a window's own pieces beside the painting's -- Kit.BookGoods' second ring, its names on the cloth: the
--     painting's parts in units from the GAME WINDOW's top left, x right and y down, as the last lay put them; nil
--     while the dress is off, before its first lay, or where the painting has none. Anchor to the window:
--     SetPoint("CENTER", f, "TOPLEFT", x, -y). Laid again with the window: call them from a hook on d:Lay's
--     window, its OnSizeChanged, never per frame)
--     d:Ring() -> x, y, inside, brass      the medallion ring's middle, the radius of its dark inside and of its brass
--     d:Cloth() -> left, right, top, foot  the cloth a title may use: from the ring's brass to the close ring's edge
--                                          (or a seatless cloth's tail), and its upper and lower row
--     d:Seat() -> x, y, radius             the close button's ring as drawn on its seat
--     d:Page() -> left, top, right, foot   the painting's stone page from the window's edges, units inward (these
--                                          four are insets, not points; negative: the page past that edge)
--   Kit.BookWindow.Frame(host, which[, layer, sub]) -> fr   a window's frame painting (a painting cut in two at its
--        medallion -- "<which>_l" / "_r", the dialog's -- laid as two halves meeting in the window's middle)
--     fr:Lay(rect, w, h) -> true    the rails' outer edges on rect's, w by h units
--     fr:Ring() -> x, y, inside, brass   the medallion ring's middle from rect's left and under its top, the radius of
--                                   its dark inside and of its brass, units (a dialog's medallion; nil: none)
--     fr:Seat() -> x, y, inside, brass   the close seat's the same way (x from rect's LEFT, at the last lay's width;
--                                   nil: none)
--     fr:Banner() -> top, foot     the cloth's upper and lower row under rect's top (nil: none)
--     fr:Tail() -> x               a painting without a seat: the cloth's right end from rect's LEFT (nil: none)
--     fr:Quads() -> { texture, ... }, fr:Hide(), fr:SetAlpha(a)
--   Kit.BookWindow.CloseAt(f, close) -> in, down   the close button's middle in from f's right and under its top,
--                                   units: measured on the screen (to an eighth), the client's own where it cannot be
--   Kit.BookWindow.Host(f[, o]) -> h   a Book host without a painting (its controls on the Book's pieces): h:Enable(),
--                                   h:Disable(), as a dress's; o.crimson, o.green as the dress's
--   (a dress's or host's o.crimson / o.green = { button, ... }: text buttons on the crimson / green plate, the others on
--   the dark; green only once window_plate_green_* is cut, the dark until then)
-- Nothing at load but the tables: every texture is made by the dress that first lays it. Dark Mode shades the
-- painting (Kit:RegisterTexture).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.WindowBookData
if not (BH and BH.On() and BH.Sheet and BH.Part and DATA) then
	return
end
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Window\\"
local Perf = MelloUI.Perf:Scope("BookWindow")
local hooksecurefunc = Perf.hooksecurefunc
local C_Timer = Perf.C_Timer
local CreateFrame = MelloUI.Safe.CreateFrame
local Number = MelloUI.Safe.Number
local Secret = MelloUI.Safe.IsSecret
local pieceOf = MelloUI.Kept.pieceOf
local portraitSavedOf = MelloUI.Kept.portraitSavedOf
local closeHeldOf = MelloUI.Kept.bookCloseHeldOf   -- [close button] = its game anchors while a dress holds it (o.above)

local BW = {
	data = DATA, media = MEDIA,
	CLOSE = 1.07,                     -- the close button's ring across, of the seat's brass: a little over it, so the
	                                  -- seat's own ring lies wholly under the button's -- one ring (Kit.BookLoot.CLOSE)
	CLOSE_IN = 14, CLOSE_DOWN = 11,   -- the game's close button's middle in from the window's right and under its top
	                                  -- where it cannot be measured: this client's own (Camelot's 24 x 24 at TOPRIGHT
	                                  -- -2, 1)
	FOOT = 3.5,                       -- the painting's rail under the window's lower edge (no bottom tab showing)
	ABOVE = 1.5,                      -- o.above: the cloth's foot over the window's top
	MEDAL_IN = 5,                     -- o.above, a dialog's medallion: its lower edge under the dialog's top, on the
	                                  -- card's top (a popup's text starts 16 under the dialog's top: ~10 of parchment
	                                  -- over it, as sheet 4 has)
	COVER_IN = 9,                     -- o.cover: parchment at a covered region's sides (a popup's 290 text 15 in from its
	                                  -- 320: 9 in from the card's edge, 6 in)
	DIALOG_OUT = 4,                   -- a dialog's painting past its sides: its text (15 in) clear of the card's edge
	FACE = 1,                         -- o.face: the portrait across, of the ring's dark inside (the game's portrait is
	                                  -- round in its square: its disc on the ring's)
	TAB_ROOM = 2,                     -- the lowest bottom tab's foot over the stone's lower edge
	TITLE_ROLE = "WindowTitle",       -- the Design Standard's role for a window's title, on the crimson cloth (CC)
	SMALL_TITLE_ROLE = "SmallWindowTitle", -- its role on the small painting (Split Stack, Ready Check, Colour Picker:
	                                  -- sheet 4; seen in the VM's game, 2026-12-09, "Split Stack" cut at 20 px)
	SMALL = { small = true, dialog = true, small_bare = true }, -- the paintings of small windows
	TITLE_MATERIAL = "CC",
	TITLE_INK = "HeadingText",
	TITLE_GAP = 6,                    -- the title's room in from the ring's brass and the seat's
	TITLE_MIN = 0.7,                  -- a title longer than its cloth drawn smaller to fit, down to this share (Split
	                                  -- Stack's on its 172-unit box); past it, cut as any line
	WEAR_STEPS = { 0, 1, 2 },         -- o.wear: units under the role's size, tried in turn while the content does not fit
	LABEL_PAD = 10,                   -- o.label: the label's room in from its plate's caps, units
	-- (the controls) the brass box over the game's control: a text field's and a dropdown's, units past its edges
	FIELD_PAD = 3, DROP_PAD = 2,
	TICK = 0.82, TICK_CLASSIC = 0.62, -- a check box's brass square of its normal art's side (the classic box's art
	                                  -- has a wide clear rim round its box)
	ARROW = 13,                       -- a scroll bar's arrow box across, units
	SQUARE_OUT = 2,                   -- a square button's o.around = true: its brass this far past the button, under
	                                  -- its icon (the painted rim ~3.9 units at 40: the icon covers its inner part)
	PTAB = 23,                        -- a text tab's brass body deep, units (sheet 2 A's Merchant tab at the window's
	                                  -- 336 units); its sides PTAB_IN in from the tab's (the game stands its tabs 3
	                                  -- apart: PanelTemplates_AnchorTabs)
	PTAB_IN = 3,
	PTAB_RULE = 3.1,                  -- the rule over a dress's tab row (o.tabs): its middle this far under the tabs'
	                                  -- top, where a selected tab's joint meets it
	DIVIDER = 3,                      -- the groove between two column headers, units across (its dark line ~1.3)
	dressOf = setmetatable({}, { __mode = "k" }),   -- [window] = its dress (BW.Dress): its controls' Book look
}
Kit.BookWindow = BW

BH.AddSheet(MEDIA .. (DATA.parts_file or "parts"), DATA.sheet[1], DATA.sheet[2], DATA.parts)   -- (its name carries
-- its content's hash: Tools/make_book_window.py)
if DATA.parts2 then   -- (the pieces cut later: the text tab)
	BH.AddSheet(MEDIA .. DATA.parts2_file, DATA.sheet2[1], DATA.sheet2[2], DATA.parts2)
end

--------------------------------------------------------------------------------
-- A window's frame
--------------------------------------------------------------------------------
local Frame = {}
Frame.__index = Frame

function BW.Frame(host, which, layer, sub)
	which = which or "standard"
	local d = DATA.frames[which]
	if d then
		return setmetatable({ d = d, w = d.wide, sheet = BH.Sheet(host, layer, sub, d, MEDIA .. d.file) }, Frame)
	end
	-- a painting cut in two halves at its medallion's middle (the dialog's: "<which>_l", "<which>_r"), each laid half
	-- the window wide, so the medallion stays whole in the middle at any width; the right half on a frame of ours
	-- standing at the window's middle
	local l, r = DATA.frames[which .. "_l"], DATA.frames[which .. "_r"]
	if not (l and r) then
		return nil
	end
	local half = CreateFrame("Frame", nil, host)
	half:EnableMouse(false)
	return setmetatable({ d = l, w = l.wide + r.wide, half = half, sheet = BH.Sheet(host, layer, sub, l, MEDIA .. l.file),
		sheet2 = BH.Sheet(host, layer, sub, r, MEDIA .. r.file) }, Frame)
end

function Frame:Lay(rect, w, h)
	self.w = w
	if not self.sheet2 then
		return self.sheet:Lay(rect, 0, nil, w, h)
	end
	local wl = w / 2
	self.half:ClearAllPoints()
	self.half:SetPoint("TOPLEFT", rect, "TOPLEFT", wl, 0)
	self.half:SetSize(math.max(w - wl, 1), math.max(h, 1))
	local a = self.sheet:Lay(rect, 0, nil, wl, h)
	local b = self.sheet2:Lay(self.half, 0, nil, w - wl, h)
	return a and b
end

-- (never squashed or crowded: the brain, 2026-12-08, of the world refresh notice's crushed frame) the least rect a
-- painting is laid on at its one density, units: across, its two columns whole (Kit.BookHud's Across: a narrower one
-- laid its right column over its left); down, its band to its lower line and its foot whole (Sheet:LayCols: a shorter
-- one drew its band alone, drawn out or pressed into the rect -- the medallion an oval). A split painting: each half
BW.Least = function(d)
	local c, b = d.cols, d.box
	return (c[1] - c[2] + b[3] - b[1]) * d.unit, (d.line + d.fade - b[2] + b[4] - d.foot) * d.unit
end

function Frame:Least()
	local w, h = BW.Least(self.d)
	if self.sheet2 then
		local w2, h2 = BW.Least(self.sheet2.data)
		w, h = 2 * math.max(w, w2), math.max(h, h2)
	end
	return w, h
end

-- the textures it laid (each marked ours by the dress)
function Frame:Quads()
	local list = {}
	for _, s in ipairs({ self.sheet, self.sheet2 }) do
		for _, key in ipairs({ "quads", "feet" }) do
			for _, t in ipairs(s[key]) do
				list[#list + 1] = t
			end
		end
	end
	return list
end

-- (the medallion ring; a dialog's medallion seat in its middle; nil: none)
function Frame:Ring()
	local r, m = self.d.ring, self.d.medal
	if r then
		return r[1], r[2], r[3], r[4]
	elseif m then
		return self.w / 2 + (m[1] - self.d.wide), m[2], m[3], m[4]
	end
	return nil
end

function Frame:Seat()
	local s = self.d.seat
	if not s then
		return nil
	end
	return self.w - s[1], s[2], s[3], s[4]
end

function Frame:Tail()
	local t = self.d.tail
	if not t then
		return nil
	end
	return self.w - t
end

function Frame:Banner()
	local b = self.d.banner
	if not b then
		return nil
	end
	return b[1], b[2]
end

function Frame:Hide()
	self.sheet:Hide()
	if self.sheet2 then
		self.sheet2:Hide()
	end
end

function Frame:SetAlpha(a)
	self.sheet:SetAlpha(a)
	if self.sheet2 then
		self.sheet2:SetAlpha(a)
	end
end

--------------------------------------------------------------------------------
-- Where the game's parts stand (read on the screen; secrets never read)
--------------------------------------------------------------------------------
local function Scale(f)
	local ok, scale = pcall(f.GetEffectiveScale, f)
	scale = ok and Number(scale)
	return (scale and scale > 0) and scale or nil
end

-- (2.1.117; the brain, 2026-12-09: "a dressed notice, toast or coin is whole on the screen wherever the game hangs
-- it") how far `textures` (those shown) stand past the play area's left and right edges (MelloUI:PlayArea: with
-- Offhand the game's screen, never the UI's whole), in `unitOf`'s units: left, right (0 where inside); nil where
-- nothing is placed or readable
function BW.Past(textures, unitOf)
	local Rect = MelloUI.Safe.ScreenRect
	local us, scale = Scale(UIParent), Scale(unitOf)
	if not (us and scale) then
		return nil
	end
	local pl, _, pw = MelloUI:PlayArea()
	pl, pw = Number(pl), Number(pw)
	if not (pl and pw) then
		return nil
	end
	local L, R = pl * us, (pl + pw) * us
	local minL, maxR
	for _, tex in ipairs(textures) do
		local okV, shown = pcall(tex.IsShown, tex)
		local l, _, r = Rect(tex)
		if okV and shown == true and l and r then
			minL, maxR = math.min(minL or l, l), math.max(maxR or r, r)
		end
	end
	if not minL then
		return nil
	end
	return math.max(0, L - minL) / scale, math.max(0, maxR - R) / scale
end

-- the sweep's replace for a window the shell dresses whole (Kit:SweepControls(f, BW.NoPiece, skin)): the shell's kinds
-- only (Kit:BookControl, asked first by the kit's dressers), a control it has no kind for kept as the game made it --
-- never the kit's old pieces on a Book window
function BW.NoPiece()
	return nil
end

-- (2.1.117, minimap-opus's ask through the brain) MelloUI's own W.Button inside a Book dress: the dress's window plate
-- (crimson where the dress's o.crimson names it) while the dress is on; its flat and brass parts stand down meanwhile
-- and come back when the dress is off. The widget's look asks here (MelloUI.Widgets.FlatShell): true while held. A
-- button found in no dress is asked again only after a new dress is made (BW.made), never walked at every hover
BW.made = 0
local flatAsked = MelloUI.Kept.bookFlatAsked   -- [button] = BW.made when it was found in no dress
function BW.FlatShell(b)
	local c = Kit.repOf[b]
	if c then
		return c.key == "BookControl" and c.o and c.o.flat and c.on and true or false
	end
	if c ~= false or flatAsked[b] == BW.made then
		return false
	end
	flatAsked[b] = BW.made
	c = Kit:BookControl("button", b, { flat = true })
	return c and c.on or false
end
if MelloUI.Widgets then
	MelloUI.Widgets.FlatShell = BW.FlatShell
end

function BW.CloseAt(f, close)
	local Rect = MelloUI.Safe.ScreenRect
	local scale = close and Scale(f)
	if scale then
		local l, _, r, t = Rect(f)
		local cl, cb, cr, ct = Rect(close)
		if l and cl and r > l and cr > cl then
			local inX, down = (r - (cl + cr) / 2) / scale, (t - (cb + ct) / 2) / scale
			if inX > 0 and inX < 40 and down > -10 and down < 40 then
				return math.floor(inX * 8 + 0.5) / 8, math.floor(down * 8 + 0.5) / 8
			end
		end
	end
	return BW.CLOSE_IN, BW.CLOSE_DOWN
end

-- how far the lowest bottom tab that shows hangs under the window's lower edge, units (nil: none shows)
local function Below(f, tabs)
	if not tabs then
		return nil
	end
	local scale = Scale(f)
	local Rect = MelloUI.Safe.ScreenRect
	local _, fb = Rect(f)
	if not (scale and fb) then
		return nil
	end
	local low
	for _, tab in ipairs(tabs) do
		local ok, shown = pcall(tab.IsShown, tab)
		if ok and shown and not Secret(shown) then
			local _, tb = Rect(tab)
			if tb then
				local depth = math.floor((fb - tb) / scale * 8 + 0.5) / 8
				if not low or depth > low then
					low = depth
				end
			end
		end
	end
	return low
end

--------------------------------------------------------------------------------
-- A window's dress
--------------------------------------------------------------------------------
local Dress = {}
Dress.__index = Dress

local function Mark(list)
	for _, t in ipairs(list) do
		pieceOf[t] = true
	end
end

-- the painting's rails round the window: how far it stands past a side, over the top and under the foot, so its
-- seat lies on the game's close button and its foot under the bottom tabs that show
-- (a window without a close button, or a painting without a seat: the rails' outer edges on the window's; o.above:
-- the painting standing over the window's top so the cloth's foot is BW.ABOVE over it, for a window whose own parts
-- start at its top: Split Stack)
local function Box(dr)
	local d = dr.frame.d
	local g, t = 0, 0
	if d.seat and dr.close then
		-- (held on the seat, o.above: the place the game gave it, measured before)
		local inX, down
		if dr.heldAt then
			inX, down = dr.heldAt[1], dr.heldAt[2]
		else
			inX, down = BW.CloseAt(dr.f, dr.close)
		end
		g, t = d.seat[1] - inX, d.seat[2] - down
	end
	if dr.o.above and d.banner then
		t = d.banner[2] + BW.ABOVE
	elseif dr.o.above and d.medal then
		t = d.medal[2] + d.medal[4] - BW.MEDAL_IN
	end
	if d.medal then
		g = BW.DIALOG_OUT
	end
	-- (o.side: the painting's overhang past the window's sides, whatever its close button's place -- a frame of ours
	-- round a picture the rails must keep off, the zone map's; o.above then holds the close button on the seat)
	local side = Number(dr.o.side)
	if side then
		g = side
	end
	local below = Below(dr.f, dr.tabs)
	local b = (d.seat and dr.close) and BW.FOOT or 0
	if below and below > 0 then
		b = math.max(b, below + BW.TAB_ROOM + d.page[4])
	end
	-- (o.foot: more of the painting under the window, its even page laid further)
	local foot = Number(dr.o.foot)
	if foot and foot > 0 then
		b = b + foot
	end
	return g, t, b
end

-- (a title longer than its room on the cloth: drawn smaller, down to BW.TITLE_MIN)
local function FitTitle(fs, room)
	if not (fs.SetTextScale and room and room > 0) then
		return
	end
	-- (a font's size snaps to whole pixels: measured again after each step, up to three)
	local scale = 1
	fs:SetTextScale(scale)
	for _ = 1, 3 do
		local ok, w = pcall(fs.GetUnboundedStringWidth, fs)
		if not (ok and not Secret(w) and w and w > room) or scale <= BW.TITLE_MIN then
			return
		end
		scale = math.max(BW.TITLE_MIN, scale * room / w * 0.98)
		fs:SetTextScale(scale)
	end
end
BW.FitTitle = FitTitle

-- (o.wear, o.label; the brain's GO, 2026-12-08: a popup's text and labels in the standard's serif) a role's face and
-- size for a text: the Design Standard's, or the player's own Interface text face at that size (the Fonts module's
-- pick while it is theirs: any but none and Fredoka's cuts, the default style's; "default", the game's own, read from
-- `object`), `less` units under the role's size (or under `base`: a size of the window's concept), the size by the
-- game's text size (TextSizeManager's scale)
-- -> face, size; nil: no standard
function BW.Face(role, text, object, less, base)
	local Design = MelloUI.Design
	if not (Design and Design:Ready()) then
		return nil
	end
	local face, size = Design:Role(role, text)
	if not face then
		return nil
	end
	size = (base or size) - (less or 0)
	local fonts = MelloUI.GetModule and MelloUI:GetModule("Fonts")
	local own = fonts and fonts.isEnabled and fonts.db and fonts.db.fontText
	if type(own) == "string" and own ~= "" and not own:find("\\Fredoka\\", 1, true) then
		if own == "default" then
			local ok, path = pcall(function()
				return object:GetFont()
			end)
			own = (ok and type(path) == "string" and not Secret(path)) and path or nil
		end
		if own then
			size = MelloUI.FaceSize and MelloUI:FaceSize(size, own, face) or size
			face = own
		end
	end
	local manager = rawget(_G, "TextSizeManager")
	local ok, scale = pcall(function()
		return manager:GetScale()
	end)
	if ok and type(scale) == "number" and not Secret(scale) and scale > 0 then
		size = size * scale
	end
	return face, size
end

-- a game's text in a face of ours (BW.Wear) and back on its own font object, BY NAME (never the object a getter
-- answered: memory editbox-own-font-object), its own line spacing with it; a text whose object has no name is never
-- touched
BW.wornOf = setmetatable({}, { __mode = "k" })   -- [a game's text] = { name = its font object's, spacing = its own }

-- a text's font object's NAME (nil: none, or a secret)
local function FontObjectName(fs)
	local ok, object = pcall(fs.GetFontObject, fs)
	local okN, name = true, object
	if type(object) ~= "string" then
		okN, name = pcall(function()
			return object:GetName()
		end)
	end
	return (ok and okN and type(name) == "string" and not Secret(name)) and name or nil
end

function BW.Wear(fs, face, size, flags, spacing)
	local w = BW.wornOf[fs]
	if w == nil then
		local name = FontObjectName(fs)
		local okS, gap = pcall(fs.GetSpacing, fs)
		w = name and { name = name, spacing = (okS and type(gap) == "number" and not Secret(gap)) and gap or 0 } or false
		BW.wornOf[fs] = w
	end
	if not w then
		return false
	end
	w.on = true
	if spacing and fs.SetSpacing then
		fs:SetSpacing(spacing)
	end
	return MelloUI:SetFace(fs, face, size, flags or "")
end

-- (o.inks; the overhaul review, 2026-12-09: "the labels ... in the game's yellow, where the concept writes cream") the
-- game's labels standing on the painting's stone in the standard's light ink (BW.INK: dark stone's), their font
-- object's colour and shadow back by its NAME on disable; a text whose object has no name is never touched
BW.INK = { "DS", "SecondaryText" }
-- (2.1.117, hud2's ask through the brain: "the states read the wrong way round") a text tab's letters as sheet 2 A
-- writes them -- the open tab near-white, a closed one pale gold, the nearest of the standard's inks on the tab's iron
-- plate (BI: an iron plate with a brass edge): PrimaryText EEE5D6 (the concept's F5F3E6), SelectedText FFE0A0 (its
-- F8E69C); lit under the pointer the plate's HoverText, greyed its DisabledText
BW.PTAB_MATERIAL = "BI"
BW.PTAB_INK = { selected = "PrimaryText", rest = "SelectedText", lit = "HoverText", off = "DisabledText" }
BW.inkedOf = setmetatable({}, { __mode = "k" })   -- [a game's label] = its font object's name (false: none)

function BW.Ink(fs, on)
	local Design = MelloUI.Design
	if on then
		if BW.inkedOf[fs] == nil then
			BW.inkedOf[fs] = FontObjectName(fs) or false
		end
		if BW.inkedOf[fs] and Design and Design:Ready() then
			Design:Paint(fs, BW.INK[1], BW.INK[2])
		end
	elseif BW.inkedOf[fs] then
		fs:SetFontObject(BW.inkedOf[fs])
	end
end

function BW.Unwear(fs)
	local w = BW.wornOf[fs]
	if not (w and w.on) then
		return
	end
	w.on = false
	fs:SetFontObject(w.name)
	if fs.SetSpacing then
		fs:SetSpacing(w.spacing)
	end
end

-- the title on the cloth: the Design Standard's window title (its face and size) while the player's Titles face is
-- nobody's choice; the player's own face (the kit's title face) where they picked one (Fonts:TitleStandardOn)
function Dress:Title()
	local fs, game = self.title, self.gameTitle
	if not fs then
		return
	end
	local text = (game and MelloUI.Safe.Text(game:GetText())) or self.o.titleText or ""
	local Design = MelloUI.Design
	local fonts = MelloUI.GetModule and MelloUI:GetModule("Fonts")
	local standard = Design and Design:Ready()
		and not (fonts and fonts.TitleStandardOn and not fonts:TitleStandardOn())
	if standard then
		local role = BW.SMALL[self.o.which or "standard"] and BW.SMALL_TITLE_ROLE or BW.TITLE_ROLE
		if self.ownFace ~= false then
			self.ownFace = false
			Kit:TitleFont(fs, false)
			Design:Type(fs, role, Design:Flag(BW.TITLE_MATERIAL), nil, text)
		end
		Design:Write(fs, role, text, Design:Flag(BW.TITLE_MATERIAL))
	else
		if self.ownFace ~= true then
			self.ownFace = true
			fs:SetFontObject("GameFontNormalLarge")
			Kit:TitleFont(fs, true)
		end
		fs:SetText(text)
	end
	if Design and Design:Ready() then
		Design:Paint(fs, BW.TITLE_MATERIAL, BW.TITLE_INK)
	end
	FitTitle(fs, self.titleRoom)
end

-- (o.stack) a popup the game hangs under another one (its top on the other's foot): the engine draws a frame's
-- children with that frame whatever their level -- seen in the VM's game, 2026-12-09, the lower popup's medallion
-- over the upper one's Cancel, both backs at level 0 under popups at 1 -- so while it hangs under a shown popup of
-- ours its painting stands on our stack host (UIParent's child at level 0: drawn under every popup, moved there by
-- hand in the VM it went under the one above), whole, its top tucked under the popup above; on its own, on the popup
-- again (drawn with it, over a window of the same strata)
function Dress:Stack()
	local f = self.f
	local depth, cur = 0, f
	-- (a hidden popup stays anchored where it hung: it hangs under nothing)
	local okS, me = pcall(f.IsShown, f)
	if okS and me == true then
		for _ = 1, 8 do
			local okP, _, rel = pcall(cur.GetPoint, cur, 1)
			local up = okP and rel and BW.dressOf[rel]
			local okV, shown = false, nil
			if up then
				okV, shown = pcall(rel.IsShown, rel)
			end
			if not (up and up.o.stack and up.on and okV and shown == true) then
				break
			end
			depth, cur = depth + 1, rel
		end
	end
	self.depth = depth
	local back, tie = self.back, self.tie
	local hosted = depth > 0
	local want = hosted and BW.StackHost() or tie
	if back:GetParent() ~= want then
		back:SetParent(want)
	end
	local okT, strata = pcall(f.GetFrameStrata, f)
	if okT and strata and back:GetFrameStrata() ~= strata then
		back:SetFrameStrata(strata)
	end
	if hosted then
		back:SetFrameLevel(0)
		local okE, fs = pcall(f.GetEffectiveScale, f)
		local hs = want:GetEffectiveScale()
		if okE and Number(fs) and hs > 0 and math.abs(back:GetScale() - fs / hs) > 1e-4 then
			back:SetScale(fs / hs)
		end
	else
		if back:GetScale() ~= 1 then
			back:SetScale(1)
		end
		local okL, low = pcall(f.GetFrameLevel, f)
		if okL and not Secret(low) then
			back:SetFrameLevel(math.max(0, low - 1))
		end
	end
	back:SetShown(self.on and tie:IsVisible())
end

-- (o.stack) our host of the paintings of popups hung under another (made at the first)
function BW.StackHost()
	local host = BW.stackHost
	if not host then
		host = CreateFrame("Frame", nil, UIParent)
		host:EnableMouse(false)
		host:SetAllPoints(UIParent)
		host:SetFrameStrata("DIALOG")
		host:SetFrameLevel(0)
		BW.stackHost = host
	end
	return host
end

-- (o.stack) every popup of the stack laid again a frame after one of them showed or hid: the game moves the ones
-- under it without a size change
function BW.Restack()
	for _, d in pairs(BW.dressOf) do
		if d.on and d.o.stack then
			d:Lay()
		end
	end
end

-- (one lay at a time; seen in the VM's game, 2026-12-09, on the logout popup: the client lays a frame again from
-- inside a lay -- a size read mid-lay fires our OnSizeChanged there -- and the inner lay, on the popup as the game had
-- it for a moment (1 unit wide), left the outer one's pieces half its own. A lay asked while one runs runs after it,
-- on the sizes then; and a frame later the window's size is asked once more, a change no event told laid too)
function Dress:Lay()
	if not (self.on and self.built) then
		return
	end
	if self.laying then
		self.again = true
		return
	end
	self.laying = true
	for _ = 1, 3 do
		self.again = false
		local ok, err = pcall(self.LayOnce, self)
		if not ok then
			geterrorhandler()(err)
			break
		end
		if not self.again then
			break
		end
	end
	self.laying = false
	if not self.verifying then
		self.verifying = true
		C_Timer.After(0, self.verify)
	end
end

function Dress:LayOnce()
	if self.o.stack then
		self:Stack()
	end
	local f = self.f
	local ok, w, h = pcall(f.GetSize, f)
	w, h = ok and Number(w) or 0, ok and Number(h) or 0
	-- (under 2 units: not laid out yet -- the game's popup for a moment as it is made; its real size lays it)
	if w < 2 or h < 2 then
		self.laidW, self.laidH = nil, nil
		return
	end
	self.laidW, self.laidH = w, h
	local g, t, b = Box(self)
	-- (o.stack, hung under another popup: its medallion's foot on its own top, so all of the medallion lies under the
	-- popup above -- BW.MEDAL_IN would leave a brass tip on the seam)
	if (self.depth or 0) > 0 and self.frame.d.medal then
		t = t + BW.MEDAL_IN
	end
	-- (a window smaller than its painting's least rect, or its card's: our painting stands larger than the game's
	-- window -- wider at both sides, longer under its foot -- never the painting pressed; the game's window as it is)
	local fr = self.frame
	local lw, lh = fr:Least()
	if w + 2 * g < lw then
		g = (lw - w) / 2
	end
	if h + t + b < lh then
		b = lh - h - t
	end
	local card = self.o.card
	-- (o.cover: regions the card covers with BW.COVER_IN of parchment at their sides and under them -- a popup's wide
	-- text, as wide as the popup; its progress bar at its foot: the card and the painting stand wider and longer, the
	-- game's popup as it is)
	local wider, lower = 0, 0
	if self.card and card and self.o.cover then
		local Rect = MelloUI.Safe.ScreenRect
		local scale = Scale(f)
		local fl, fb, fr2 = Rect(f)
		for _, r in ipairs(scale and fl and fb and fr2 and self.o.cover or {}) do
			local okV, vis = pcall(r.IsVisible, r)
			local rl, rb, rr = Rect(r)
			if okV and vis == true and rl and rb and rr and rr > rl then
				wider = math.max(wider, card[1] + BW.COVER_IN - (rl - fl) / scale, card[3] + BW.COVER_IN - (fr2 - rr) / scale)
				lower = math.max(lower, card[4] + BW.COVER_IN - (rb - fb) / scale)
			end
		end
		wider, lower = math.floor(wider * 8 + 0.5) / 8, math.floor(lower * 8 + 0.5) / 8
		g = g + wider
	end
	self.wider, self.lower = wider, lower
	local cardH
	if self.card and card then
		local _, least = BW.Least(DATA.frames.card)
		cardH = math.max(h - card[2] - card[4] + lower, least)
		b = math.max(b, card[2] + cardH + card[4] - h)
	end
	local back = self.back
	-- (o.onScreen: a notice or a toast the game hangs at the screen's edge -- under a chat standing there: the
	-- painting's overhang past the window goes inward on a side where its drawing would cross the play area's edge
	-- (BW.Past) -- at most till its rail's inner edge meets the parchment card (with no card: the window's edge), so
	-- the rail never lies over the card; the game's window never moved, the painting laid narrower at its one density,
	-- never pressed. self.g is the left overhang (the ring's, seat's and cloth's places count from it), self.gr the
	-- right)
	local gl, gr = g, g
	local floorL, floorR = 0, 0
	if self.o.onScreen and self.card and card then
		local fr0 = self.frame
		local pl0 = fr0.d.page
		local pr0 = (fr0.sheet2 and fr0.sheet2.data or fr0.d).page
		floorL = pl0 and math.min(g, pl0[1] - (card[1] - wider)) or 0
		floorR = pr0 and math.min(g, pr0[3] - (card[3] - wider)) or 0
	end
	for pass = 1, 2 do
		if gl ~= self.g or gr ~= self.gr or t ~= self.t or b ~= self.b then
			self.g, self.gr, self.t, self.b = gl, gr, t, b
			back:ClearAllPoints()
			back:SetPoint("TOPLEFT", f, "TOPLEFT", -gl, t)
			back:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", gr, -b)
		end
		fr:Lay(back, w + gl + gr, h + t + b)
		if pass == 2 or not self.o.onScreen then
			break
		end
		local overL, overR = BW.Past(fr:Quads(), f)
		if not (overL and (overL > 0 or overR > 0)) then
			break
		end
		gl, gr = math.max(math.min(floorL, gl), gl - overL), math.max(math.min(floorR, gr), gr - overR)
	end
	g = gl
	Mark(fr:Quads())
	local rx, ry, inside, ring = fr:Ring()
	if self.emblem and rx then
		self.emblem:Lay(back, inside * 2, rx, -ry, "TOPLEFT")
	end
	-- o.face: the game's portrait in the ring (its anchors and size kept once, as Kit:FitPortrait keeps them)
	local face = self.o.face
	if face and rx then
		if not portraitSavedOf[face] then
			local points = {}
			for i = 1, face:GetNumPoints() do
				points[i] = { face:GetPoint(i) }
			end
			local okS, fw, fh = pcall(face.GetSize, face)
			portraitSavedOf[face] = { points = points, w = okS and Number(fw) or 0, h = okS and Number(fh) or 0 }
		end
		local s = inside * 2 * BW.FACE
		face:ClearAllPoints()
		face:SetPoint("CENTER", back, "TOPLEFT", rx, -ry)
		face:SetSize(s, s)
	end
	local sx, sy, _, seat = fr:Seat()
	if self.closeArt and sx then
		self.closeArt:Lay(back, seat * 2 * BW.CLOSE, sx, -sy, "TOPLEFT")
		if self.o.above then
			self:HoldClose(sx - g, sy - t)
		end
	elseif self.closeArt then
		-- (a painting without a seat -- a popup's, the game's close button shown on some: ours on the game's button,
		-- where the game put it)
		local close = self.o.close
		local okS, shown = pcall(close.IsShown, close)
		shown = okS and shown == true
		self.closeArt:SetShown(shown)
		if shown then
			local inX, down = BW.CloseAt(f, close)
			local okW, cw = pcall(close.GetWidth, close)
			cw = okW and Number(cw) or 24
			self.closeArt:Lay(back, cw * BW.CLOSE, g + w - inX, -(t + down), "TOPLEFT")
		end
	end
	-- the parchment card under the window's text (o.card = { left, top, right, bottom }: units in from the window's
	-- edges): on the stone, under everything of the window's
	if cardH then
		local cl, ct, cr = card[1] - wider, card[2], card[3] - wider
		self.cardRect:ClearAllPoints()
		self.cardRect:SetPoint("TOPLEFT", f, "TOPLEFT", cl, -ct)
		self.cardRect:SetSize(math.max(w - cl - cr, 1), cardH)
		self.card:Lay(self.cardRect, 0, nil, w - cl - cr, cardH)
		Mark(self.card.quads)
		Mark(self.card.feet)
	end
	local title = self.title
	local top, foot = fr:Banner()
	if self.o.quiet then
		self:Title()
	end
	-- (its right end: the seat's brass, or a seatless painting's cloth tail)
	local tail = fr:Tail()
	local right = (sx and sx - seat * BW.CLOSE) or tail
	title:SetShown(top ~= nil and rx ~= nil and right ~= nil)
	if top and rx and right then
		local y = -(top + foot) / 2
		title:ClearAllPoints()
		title:SetPoint("LEFT", back, "TOPLEFT", rx + ring + BW.TITLE_GAP, y)
		title:SetPoint("RIGHT", back, "TOPLEFT", right - BW.TITLE_GAP, y)
		local room = right - rx - ring - 2 * BW.TITLE_GAP
		if room ~= self.titleRoom then
			self.titleRoom = room
			FitTitle(title, room)
		end
	end
	local out = self.out
	out.l, out.r, out.b = g, g, b
	Kit.outwardOf[f] = out
	self:Plates()
end

-- (the painting's parts for a window's own pieces, in the game window's units: see the head of this file)
function Dress:Ring()
	local fr, g, t = self.on and self.frame, self.g, self.t
	if not (fr and g and t) then
		return nil
	end
	local x, y, inside, brass = fr:Ring()
	if not x then
		return nil
	end
	return x - g, y - t, inside, brass
end

-- (2.1.117, minimap-opus's ask through the brain) the painting's stone page from the window's edges, units inward:
-- left, top, right, foot (negative: the page reaches past the window's edge there); nil until the dress is on and laid
function Dress:Page()
	local fr, g, t, b = self.on and self.frame, self.g, self.t, self.b
	if not (fr and g and t and b) then
		return nil
	end
	local pl = fr.d.page
	local pr = (fr.sheet2 and fr.sheet2.data or fr.d).page
	if not (pl and pr) then
		return nil
	end
	return pl[1] - g, pl[2] - t, pr[3] - (self.gr or g), pl[4] - b
end

function Dress:Seat()
	local fr, g, t = self.on and self.frame, self.g, self.t
	if not (fr and g and t) then
		return nil
	end
	local x, y, _, seat = fr:Seat()
	if not x then
		return nil
	end
	return x - g, y - t, seat * BW.CLOSE
end

function Dress:Cloth()
	local fr, g, t = self.on and self.frame, self.g, self.t
	if not (fr and g and t) then
		return nil
	end
	local top, foot = fr:Banner()
	local rx, _, _, brass = fr:Ring()
	local sx, _, _, seat = fr:Seat()
	local right = (sx and sx - seat * BW.CLOSE) or fr:Tail()
	if not (top and rx and right) then
		return nil
	end
	return rx + brass - g, right - g, top - t, foot - t
end

-- (o.plateRoom) the text buttons' plates laid again: their room follows the window's lay
function Dress:Plates()
	if not self.o.plateRoom then
		return
	end
	for _, c in ipairs(self.controls) do
		if c.kind == "button" then
			c:Update()
		end
	end
end

-- (o.wear) the game's texts in their roles' faces at step `step` of o.wearSteps or BW.WEAR_STEPS (1: the role's own
-- size, or the entry's own: t.size); nil, or past the last step: the game's own font objects again
function Dress:Wear(step)
	local steps = self.o.wearSteps or BW.WEAR_STEPS
	if step and step > #steps then
		step = nil
	end
	self.step = step
	local Design = MelloUI.Design
	for _, t in ipairs(self.o.wear or {}) do
		local fs = t.fs
		local face, size
		if step and self.on then
			local w = BW.wornOf[fs]
			face, size = BW.Face(t.role, MelloUI.Safe.Text(fs:GetText()), (w and rawget(_G, w.name)) or fs, steps[step],
				t.size)
		end
		if face then
			local _, _, _, gap = Design:Role(t.role)
			BW.Wear(fs, face, size, "", gap)
		else
			BW.Unwear(fs)
		end
	end
end

-- (o.fits) the worn size stepped down while the window's content does not fit what the game laid; then the plates
function Dress:Fit()
	local fits = self.o.fits
	if not (fits and self.on and self.step) then
		return
	end
	local stepped = false
	while self.step and not fits(self) do
		self:Wear(self.step + 1)
		stepped = true
	end
	if stepped then
		self:Plates()
	end
end

-- the close button's states, from the game's own (each hook made once, on the button: a post-hook)
local function HookClose(dr, close)
	local function State(key, value)
		return function()
			dr[key] = value
			if dr.on and dr.closeArt then
				local okE, enabled = pcall(close.IsEnabled, close)
				dr.closeArt:State(dr.over, dr.down, okE and not Secret(enabled) and not enabled)
			end
		end
	end
	Perf.HookScript(close, "OnEnter", State("over", true))
	Perf.HookScript(close, "OnLeave", State("over", false))
	Perf.HookScript(close, "OnMouseDown", State("down", true))
	Perf.HookScript(close, "OnMouseUp", State("down", false))
	Perf.HookScript(close, "OnHide", function()
		dr.over, dr.down = false, false
	end)
end

-- the textures of a frame (its own regions)
local function Textures(frame, into)
	if not (frame and frame.GetRegions) then
		return into
	end
	local function Add(...)
		for i = 1, select("#", ...) do
			local region = select(i, ...)
			if region.GetObjectType and region:GetObjectType() == "Texture" and not pieceOf[region] then
				into[#into + 1] = region
			end
		end
	end
	Add(frame:GetRegions())
	return into
end

function Dress:Build()
	if self.built then
		return
	end
	self.built = true
	local f, o = self.f, self.o
	-- (o.stack, a game popup: its painting on a frame of ours that follows the popup's show and hide -- the painting
	-- itself moves onto our stack host while the popup hangs under another: Dress:Stack)
	local host = f
	if o.stack then
		local tie = CreateFrame("Frame", nil, f)
		tie:EnableMouse(false)
		tie.ignoreInLayout = true
		tie:SetAllPoints(f)
		local function Restack()
			C_Timer.After(0, BW.Restack)
		end
		Perf.SetScript(tie, "OnShow", Restack)
		Perf.SetScript(tie, "OnHide", function()
			if self.back:GetParent() ~= tie then
				self.back:Hide()
			end
			Restack()
		end)
		self.tie = tie
		host = tie
	end
	local back = CreateFrame("Frame", nil, host)
	back:EnableMouse(false)
	-- (never part of a layout frame's size: a popup is one, and counted the painting round it as its content -- seen
	-- in the VM's game, 2026-12-09: each lay of the game's made it 8 units wider, a two-button popup 1104 wide)
	back.ignoreInLayout = true
	self.back = back
	-- (no close button: the painting without a seat, where one is cut -- an empty seat is not the concept)
	local which = o.which or "standard"
	if not o.close and DATA.frames[which .. "_noseat"] then
		which = which .. "_noseat"
	end
	self.frame = BW.Frame(back, which, "BACKGROUND", 0)
	-- (an emblem only where the painting has a ring for it: none on the bare frame)
	if o.emblem and self.frame and self.frame:Ring() and BH.Piece("window_emblem_" .. o.emblem) then
		self.emblem = BH.Part(back, "window_emblem_" .. o.emblem, DATA.share.emblem, "BACKGROUND", 2)
		pieceOf[self.emblem.tex] = true
	end
	local close = o.close
	if close then
		self.closeArt = BH.Part(back, "window_close", DATA.share.close, "ARTWORK", 2)
		pieceOf[self.closeArt.tex] = true
		HookClose(self, close)
	end
	-- the title: ours on the cloth, the game's text mirrored
	self.title = back:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	self.title:SetJustifyH("CENTER")
	self.title:SetWordWrap(false)
	self.gameTitle = o.title
	-- the parchment card (o.card): on the stone, its rect a frame of ours
	if o.card and DATA.frames.card then
		self.cardRect = CreateFrame("Frame", nil, back)
		self.cardRect:EnableMouse(false)
		self.card = BH.Sheet(back, "BORDER", 0, DATA.frames.card, MEDIA .. DATA.frames.card.file)
	end
	-- (o.quiet: no hook on the game's window or its title -- a popup's; the title read at each lay, the lay carried
	-- by our own frame's scripts below)
	if o.title and not o.quiet then
		local function Mirror()
			if self.on then
				self:Title()
			end
		end
		hooksecurefunc(o.title, "SetText", Mirror)
		if o.title.SetFormattedText then
			hooksecurefunc(o.title, "SetFormattedText", Mirror)
		end
	end
	-- the game's art under it: faded while the dress is on
	local art = self.art
	for _, region in ipairs(o.art or {}) do
		if region.GetObjectType and region:GetObjectType() == "Texture" then
			art[#art + 1] = region
		else
			Textures(region, art)
		end
	end
	if close then
		for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
			local tex = close[get] and close[get](close)
			if tex then
				art[#art + 1] = tex
			end
		end
	end
	art[#art + 1] = o.portrait
	art[#art + 1] = o.title
	-- laid again as the window changes: its size, a bottom tab shown or hidden, the window shown
	local function Again()
		if self.on then
			self:Lay()
		end
	end
	-- (its size: what the game laid -- o.fits asked; shown: o.wear's faces first, the game lays the window after its
	-- show; hidden: the game's own font objects again)
	local function Sized()
		if self.on then
			self:Lay()
			self:Fit()
		end
	end
	local function Shown()
		if self.on then
			self:Shown()
		end
	end
	-- (a frame after a lay: the window's size as laid, else laid again)
	self.verify = function()
		self.verifying = false
		if not self.on then
			return
		end
		local okS, w, h = pcall(f.GetSize, f)
		w, h = okS and Number(w), okS and Number(h)
		if w and h and w >= 2 and h >= 2 and (w ~= self.laidW or h ~= self.laidH) then
			self:Lay()
		end
	end
	if o.fits then
		self.fitLater = function()
			self:Fit()
		end
	end
	if o.quiet then
		Perf.SetScript(back, "OnSizeChanged", Sized)
		Perf.SetScript(back, "OnShow", Shown)
	else
		Perf.HookScript(f, "OnSizeChanged", Sized)
		Perf.HookScript(f, "OnShow", Shown)
	end
	if o.wear then
		-- (o.wearHost: the faces on at ITS show, before the game lays the window -- a popup's painting on the stack
		-- host shows a frame after the popup, so its show came after the game's layout and the faces outgrew what the
		-- game laid: seen in the VM's game, 2026-12-09, every question stepped down to 16 or the game's own 12)
		if o.wearHost then
			Perf.HookScript(o.wearHost, "OnShow", function()
				if self.on then
					self:WearShown()
				end
			end)
		end
		Perf.HookScript(o.wearHost or (o.quiet and back) or f, "OnHide", function()
			self:Wear(nil)
		end)
	end
	for _, tab in ipairs(self.tabs or {}) do
		Perf.HookScript(tab, "OnShow", Again)
		Perf.HookScript(tab, "OnHide", Again)
	end
end

function Dress:Enable()
	if self.on then
		return
	end
	self.on = true
	self:Build()
	for _, region in ipairs(self.art) do
		Kit:Fade(region)
	end
	local ok, fl = pcall(self.f.GetFrameLevel, self.f)
	if ok and not Secret(fl) then
		self.back:SetFrameLevel(math.max(0, fl - 1))
	end
	self.back:Show()
	self.g, self.gr = nil, nil
	self:Title()
	for _, fs in ipairs(self.o.inks or {}) do
		BW.Ink(fs, true)
	end
	local host = self.o.wear and self.o.wearHost
	local okH, up = false, nil
	if host then
		okH, up = pcall(host.IsVisible, host)
	end
	if okH and up == true then
		self:WearShown()
	end
	local okV, shown = pcall(self.f.IsVisible, self.f)
	if okV and shown == true then
		self:Shown()
	else
		self:Lay()
	end
	for _, c in ipairs(self.controls) do
		c:Enable()
	end
end

-- the window shown (or dressed while it shows): o.wear's faces on at their first step -- the game lays the window
-- after its show, so whether they fit is asked a frame later (and again at each size the game gives it) -- then laid
function Dress:Shown()
	if self.o.wear and not self.o.wearHost then
		self:WearShown()
	end
	self:Lay()
end

-- o.wear's faces on at their first step, whether they fit asked a frame later
function Dress:WearShown()
	self:Wear(1)
	if self.fitLater then
		C_Timer.After(0, self.fitLater)
	end
end

function Dress:Disable()
	if not self.on then
		return
	end
	self.on = false
	if self.back then
		self.back:Hide()
	end
	for _, region in ipairs(self.art) do
		Kit:Unfade(region)
	end
	for _, c in ipairs(self.controls) do
		c:Disable()
	end
	for _, fs in ipairs(self.o.inks or {}) do
		BW.Ink(fs, false)
	end
	if self.o.wear then
		self:Wear(nil)
	end
	if self.o.face and Kit.UnfitPortrait then
		Kit:UnfitPortrait(self.o.face)
	end
	self:HoldClose(nil)
	Kit.outwardOf[self.f] = nil
end

-- (2.1.117; the brain, 2026-12-09: "the shell itself holding the window's close button on the painted seat when laid
-- higher") o.above lays the painting higher than the close rule would, so its seat stands over the game's close
-- button: the button is held on the seat (its middle at x, y units from the window's top left, its size its own),
-- its game anchors kept once and put back by HoldClose(nil) -- the dress's disable. A protected button, or one whose
-- anchors read as secrets, stays where the game put it (the painted seat then empty of a working button: never in a
-- fight's lockdown)
function Dress:HoldClose(x, y)
	local close = self.close
	if not close then
		return
	end
	if x == nil then
		local points = closeHeldOf[close]
		if points and self.heldAt then
			closeHeldOf[close] = nil
			close:ClearAllPoints()
			for _, pt in ipairs(points) do
				close:SetPoint(unpack(pt))
			end
		end
		self.heldAt, self.heldX, self.heldY = nil, nil, nil
		return
	end
	local okP, protected = pcall(close.IsProtected, close)
	if okP and protected then
		return
	end
	if not self.heldAt then
		local points = MelloUI.Safe.Points(close)
		if not points then
			return
		end
		local inX, down = BW.CloseAt(self.f, close)
		self.heldAt = { inX, down }
		closeHeldOf[close] = closeHeldOf[close] or points
	end
	if x ~= self.heldX or y ~= self.heldY then
		self.heldX, self.heldY = x, y
		close:ClearAllPoints()
		close:SetPoint("CENTER", self.f, "TOPLEFT", x, -y)
	end
end

-- whether the window's book names this button for the crimson plate (book.crimson)
function Dress:Crimson(button)
	for _, b in ipairs(self.o.crimson or {}) do
		if b == button then
			return true
		end
	end
	return false
end

-- the plate a text button wears: "crimson" (o.crimson), "green" (o.green, once its plate is cut; else the dark), or
-- "dark"
function Dress:Plate(button)
	if self:Crimson(button) then
		return "crimson"
	end
	for _, b in ipairs(self.o.green or {}) do
		if b == button and BH.Piece("window_plate_green_rest") then
			return "green"
		end
	end
	return "dark"
end

-- (a rep's follower call: the window's own show and hide carry the dress; nothing to do)
function Dress:SetShown()
end

function BW.Dress(f, o)
	if not f then
		return nil
	end
	o = o or {}
	local tabs
	for _, tab in ipairs(o.tabs or {}) do
		tabs = tabs or {}
		tabs[#tabs + 1] = tab
	end
	local d = setmetatable({ key = "BookWindow", object = f, f = f, o = o, close = o.close, tabs = tabs, art = {},
		out = {}, controls = {}, on = false, built = false }, Dress)
	BW.dressOf[f] = d
	BW.made = BW.made + 1
	return d
end

--------------------------------------------------------------------------------
-- A Book host without a painting (docs/plans/window-shell.md §13.2): a frame whose controls wear the Book's pieces
-- while the host is on, for another file's dress (the damage meter's) to call the kinds as a Book window does:
--   local h = Kit.BookWindow.Host(win)            -- once, at the window's first Book dress
--   Kit:BookControl("drop", win.SessionDropdown)   -- nil where the control has a rep already: keep the old dress
--   h:Enable() / h:Disable()                       -- with the caller's own dress
-- h.key = "BookHost", h.controls (a control made while the host is on is on at once). A frame with a dress of its own
-- (a Book window) answers that dress. Nothing of the frame's is written: the host is ours (BW.dressOf, weak keys).
--------------------------------------------------------------------------------
local Host = {}
Host.__index = Host

function Host:Enable()
	if self.on then
		return
	end
	self.on = true
	for _, c in ipairs(self.controls) do
		c:Enable()
	end
end

function Host:Disable()
	if not self.on then
		return
	end
	self.on = false
	for _, c in ipairs(self.controls) do
		c:Disable()
	end
end

Host.Crimson = Dress.Crimson    -- o.crimson = { button, ... }: a text button on the crimson plate
Host.Plate = Dress.Plate      -- o.green = { button, ... }: a text button on the green plate
Host.SetShown = Dress.SetShown

function BW.Host(f, o)
	if not f then
		return nil
	end
	local d = BW.dressOf[f]
	if d then
		return d
	end
	d = setmetatable({ key = "BookHost", object = f, f = f, o = o or {}, controls = {}, on = false }, Host)
	BW.dressOf[f] = d
	BW.made = BW.made + 1
	return d
end

--------------------------------------------------------------------------------
-- Kit:SkinWindowShell's `book` (a window on the Book list): this dress in place of the rail, the rock, the ring,
-- the title plate and the close button's art -- one rep among the panel's (skin.reps; skin.book), enabled and
-- disabled with the others. `opts.book` = { emblem = , face = , tabs = { tab, ... }, frame = (the painting:
-- "standard"), crimson = , title = , above = , foot = , keep = { region, ... } }; face = the game's portrait region shown IN the ring (Dress's o.face; true: the window's own,
-- PortraitContainer.portrait or .portrait), not faded then; `opts.portrait` as the shell's. Returns nil (no ring
-- rep: the painting has its own ring).
--------------------------------------------------------------------------------
function Kit:BookShell(frame, skin, opts)
	local book = opts.book
	local tc = frame.TitleContainer
	local portrait = opts.portrait or (frame.PortraitContainer and frame.PortraitContainer.portrait)
	local face = book.face
	if face == true then
		face = (frame.PortraitContainer and frame.PortraitContainer.portrait) or frame.portrait or opts.portrait
	end
	-- (2.1.117; the brain's asks, 2026-12-09) book.above: the painting over the window's top, the shell holding the
	-- close button on its seat; book.foot: units more painting under the window; book.title: the game's title string
	-- where it is not the TitleContainer's (the tabard's TabardFrameNameText); book.keep = { region, ... }: the
	-- template's regions the dress leaves standing (the petition's and the registrar's parchment page on `Bg`)
	local kept = {}
	for _, region in ipairs(book.keep or {}) do
		kept[region] = true
	end
	-- (a list without holes: a window lacking one of the template's keys still has the others faded)
	local art = {}
	for _, region in ipairs({ frame.NineSlice or false, frame.Bg or false, frame.TopTileStreaks or false, tc or false }) do
		if region and not kept[region] then
			art[#art + 1] = region
		end
	end
	local d = BW.Dress(frame, {
		emblem = book.emblem, face = face or nil, which = book.frame, tabs = book.tabs, close = frame.CloseButton,
		crimson = book.crimson,
		portrait = portrait ~= face and portrait or nil,
		title = book.title or (tc and tc.TitleText),
		above = book.above, foot = book.foot,
		art = art,
	})
	if d then
		skin.reps[#skin.reps + 1] = d
		skin.book = d
	end
	return nil
end

--------------------------------------------------------------------------------
-- The controls (stage 2; docs/plans/window-shell.md §12): a Book window's controls on ChatGPT's painted pieces
-- (Media/Window/parts.tga) in place of the kit's. The dressers ask here first (Kit:SkinRedButton, SkinSearchBox,
-- SkinCheckButton, SkinSideTab, SkinScrollBar, SweepControls' dropdowns; a panel for a part of its own); a control
-- whose window wears no Book dress keeps its old dress. Only art: the game's textures of the control are faded, ours
-- drawn on the control itself (under its text and icon), its place, size, scripts and text the game's; its look
-- follows the game's states (the pointer, a press, enabled, ticked, selected, shown).
--   Kit:BookControl(kind, obj[, o]) -> c   nil: obj is in no Book window (or no such kind). Kinds:
--     "button"  a text button: the dark plate (the crimson one where the window's book names it: book.crimson)
--     "field"   a text field (a search box)          "drop"   a dropdown (WowStyle1's and the filter's)
--     "square"  a square button (the Battle.net menu; o.around = true or units: the brass round the button, its
--               outer edge that far past it (BW.SQUARE_OUT), the icon over its inner part -- an item button, whose
--               icon fills it; o.icon: its normal texture IS its icon -- the bank's sort button: the normal,
--               pushed and disabled pictures kept, only the game's highlight faded)
--     "tick"    a check box (o.key: its art's key)
--     "ptab"    a text tab under the window (PanelTabButtonTemplate: Kit:SkinPanelTab asks for it, the text steadied
--               on its middle there): the plate at rest, lit under the pointer, the selected one (the game's active
--               art shown: sheet 2 A's lit warm brown plate) with its joint up to the window as painted (o.top: a
--               tab standing on a panel, its joint turned down); greyed where it cannot be used. A dress's tabs (o.tabs) get the list's rule
--               across the window over their row, the selected one's joint on it (sheet 2 A). Where the client
--               cannot draw the plate's sheet (SetTexture answers false) the game's own art stays
--     "headrow" a table's column header row (the auction house's results): sheet 3's header band across it, under
--               its column headers
--     "header"  a column header (ColumnDisplayButtonShortTemplate): its column art and highlight faded, the groove
--               on its left edge (none for the row's first), the sort arrow ours over the game's while it shows (up
--               while the game turns its own over: drawn pointing down)
--     "tab"     a side tab                            "rule"   a list's rule line (a texture)
--     "scroll"  a MinimalScrollBar: its track, its thumb, its two arrows
--     "light"   a list row's light (o.hover: the row's own highlight art), lit by the panel: c:Light(hover, selected);
--               o.ink: the row's name (a font string), the light as strong as keeps that name's colour at 4.5:1 on
--               it (BW.LightAlpha: its colour code, else its font's colour, read at each c:Light)
--     "arrow"   a side arrow (o.turn: 1 right, -1 left): the scroll bar's arrow box turned a quarter
--     "inset"   a list's inset: the dark list panel one level under the list (o.under: the list)
--     "coin"    a round button on a coin of the HUD sheet painted whole with its glyph (o.piece: "round_fold", the
--               Book's stone in its brass ring with ChatGPT's double chevron), its states the button's; o.turn: a
--               quarter turn (1: the piece's top to the right) or a function (the control, whether o.watch's first
--               window shows) answering one; o.watch: frames whose show and hide turn it again; o.over: a window it
--               stands beside, drawn with it while it shows; the button's own art faded (its states and its textures)
--     "bar"     a progress bar's trough and fill on the widget rows' paintings (Kit.BookHud's "w_trough" and
--               "w_fill_gold", Kit.BookWidget's sheet): obj the game's trough texture, o.fill the game's fill
--               texture; ours lie over theirs (theirs faded) and follow their show, hide and length -- the fill's
--               round ends whole, the fill unseen while shorter than its two ends together
--   o.free = true             a control in no Book window (a game frame of its own: the world refresh notice's
--                             minimize button): made though no dress holds it, enabled and disabled by its caller
--   c:Enable(), c:Disable()   with the window's dress (d.controls); c is Kit.repOf[obj] (c.key "BookControl")
--   c:Also(region)            a texture the game handed the control later, faded with the rest
--------------------------------------------------------------------------------
do
	local dressOf, share = BW.dressOf, DATA.share
	local K = {}
	local STATES = { "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture",
		"GetCheckedTexture", "GetDisabledCheckedTexture" }

	local function Size(obj)
		local ok, w, h = pcall(obj.GetSize, obj)
		w, h = ok and Number(w), ok and Number(h)
		if w and h and w > 0 and h > 0 then
			return w, h
		end
		return nil
	end

	local function DressFor(obj)
		if next(dressOf) == nil then
			return nil
		end
		local f = obj
		for _ = 1, 14 do
			if not f then
				return nil
			end
			if dressOf[f] then
				return dressOf[f]
			end
			local ok, up = pcall(f.GetParent, f)
			f = ok and up or nil
		end
		return nil
	end

	local function Off(obj)
		if not obj.IsEnabled then
			return false
		end
		local ok, on = pcall(obj.IsEnabled, obj)
		return ok and not Secret(on) and not on
	end

	-- ours: marked (no sweep takes it for the game's), shaded by Dark Mode, shown and hidden with the control
	local function Own(c, t)
		pieceOf[t] = true
		if Kit.RegisterTexture then
			Kit:RegisterTexture(t)
		end
		c.tex[#c.tex + 1] = t
		return t
	end

	local function Three(c, host, layer, sub)
		local g = BH.NewThree(host, layer, sub)
		for i = 1, 3 do
			Own(c, g[i])
		end
		return g
	end

	local function Part(c, host, kind, shareKey, layer, sub)
		local p = BH.Part(host, kind, share[shareKey] or 1, layer, sub)
		Own(c, p.tex)
		return p
	end

	-- the game's art to fade (never ours)
	local function Fade(c, ...)
		for i = 1, select("#", ...) do
			local t = select(i, ...)
			if t and not pieceOf[t] then
				c.fade[#c.fade + 1] = t
			end
		end
	end

	local function FadeStates(c, b)
		for _, get in ipairs(STATES) do
			if b[get] then
				Fade(c, b[get](b))
			end
		end
	end

	-- a frame's textures in one draw layer (a button's highlight art)
	local function FadeLayer(c, frame, layer)
		local function Add(...)
			for i = 1, select("#", ...) do
				local region = select(i, ...)
				if region.GetObjectType and region:GetObjectType() == "Texture" and region:GetDrawLayer() == layer then
					Fade(c, region)
				end
			end
		end
		Add(frame:GetRegions())
	end

	local function Hook(obj, script, fn)
		local ok, has = pcall(obj.HasScript, obj, script)
		if ok and has then
			Perf.HookScript(obj, script, fn)
		end
	end

	-- the pointer's states on one of a control's frames (s = { obj = }), the control drawn again on each
	local function Pointer(c, s)
		local function Set(key, value)
			return function()
				s[key] = value
				c:Update()
			end
		end
		local obj = s.obj
		Hook(obj, "OnEnter", Set("over", true))
		Hook(obj, "OnLeave", Set("over", false))
		Hook(obj, "OnMouseDown", Set("down", true))
		Hook(obj, "OnMouseUp", Set("down", false))
		-- (hidden under the pointer -- a popup's Cancel clicked -- it gets no OnLeave or OnMouseUp: at rest again now, or
		-- the next popup on the same button came up lit, the VM's game 2026-12-09)
		Hook(obj, "OnHide", function()
			if s.over or s.down then
				s.over, s.down = false, false
				c:Update()
			end
		end)
		Hook(obj, "OnEnable", c.again)
		Hook(obj, "OnDisable", c.again)
	end

	-- a piece greyed where its sheet has no state for it (a check box, an arrow box that cannot be used)
	local function Grey(p, off)
		p.tex:SetDesaturated(off and true or false)
		p.tex:SetAlpha(off and 0.55 or 1)
	end

	local function Again(c, obj, ...)
		for i = 1, select("#", ...) do
			hooksecurefunc(obj, (select(i, ...)), c.again)
		end
	end

	-- (o.label) a plate's label: our own text in the role's face on the plate, where the game's (faded) stood; its ink
	-- the standard's for the plate's material at the button's state
	local LABEL_INK = { rest = "PrimaryText", lit = "HoverText", pressed = "PressedText", off = "DisabledText" }

	local function Label(c, state, w, dy, plate)
		local fs, game = c.label, c.game
		-- (a secret label is shown as it is, never compared: written each time)
		local raw = game:GetText()
		local secret = Secret(raw)
		local text = (not secret and type(raw) == "string") and raw or ""
		-- (o.labelSize: the label's size by the plate drawn, brass to brass -- the concept's share of it)
		local sized = c.d.o.labelSize
		local face, size = BW.Face(c.d.o.label, not secret and text or nil, game, nil, sized and plate and sized(plate))
		local Design = MelloUI.Design
		local material = c.colour == "crimson" and "CC" or "DS"
		if face and (face ~= c.face or size ~= c.size) then
			c.face, c.size, c.room = face, size, nil
			MelloUI:SetFace(fs, face, size, Design:Flag(material))
		end
		if secret then
			c.text, c.room = nil, nil
			fs:SetText(raw)
		elseif text ~= c.text then
			c.text, c.room = text, nil
			fs:SetText(text)
		end
		Design:Paint(fs, material, LABEL_INK[state])
		-- (the engine gives the game's label its alpha back as the button changes its font object -- lit, pressed --
		-- with no SetAlpha our fade hears: the game's yellow "Okay" behind ours after a click, the VM's game 2026-12-09)
		if Kit.faded[game] then
			game:SetAlpha(0)
		end
		if dy ~= c.dy then
			c.dy = dy
			fs:ClearAllPoints()
			fs:SetPoint("CENTER", c.obj, "CENTER", 0, dy)
		end
		local room = w and w - 2 * BW.LABEL_PAD
		if room and room ~= c.room then
			c.room = room
			BW.FitTitle(fs, room)
		end
	end

	-- a text button (o.plateRoom: its plate past the button as far as the window gives it room)
	K.button = {
		Build = function(c)
			local b = c.obj
			-- (o.flat: MelloUI's W.Button, the template's art already gone -- its own parts stand down in its look)
			if not (c.o and c.o.flat) then
				Fade(c, b.Left, b.Middle, b.Right, b.Center)
				FadeStates(c, b)
				FadeLayer(c, b, "HIGHLIGHT")
			end
			c.colour = c.d:Plate(b)
			c.three = Three(c, b, "BACKGROUND", 1)
			c.s = { obj = b }
			Pointer(c, c.s)
			local game = c.d.o.label and MelloUI.Design and MelloUI.Design:Ready() and b.GetFontString
				and b:GetFontString()
			if game then
				c.game = game
				Fade(c, game)
				-- (and a frame later: the engine switches the font object after the scripts our redraw runs from)
				c.refade = function()
					if Kit.faded[game] then
						game:SetAlpha(0)
					end
				end
				c.label = b:CreateFontString(nil, "OVERLAY", nil, 7)
				c.label:SetWordWrap(false)
				c.label:SetJustifyH("CENTER")
				pieceOf[c.label] = true
			end
		end,
		Update = function(c)
			local s, b = c.s, c.obj
			local w, h = Size(b)
			local state = Off(b) and "off" or s.down and "pressed" or s.over and "lit" or "rest"
			local name = "window_plate_" .. c.colour .. "_" .. state
			local up, down, side = 0, 0, 0
			local room = c.d.o.plateRoom
			if room and h then
				up, down, side = room(b, h)
			end
			if h and (name ~= c.name or h ~= c.h or up ~= c.roomUp or down ~= c.roomDown or side ~= c.roomSide) then
				c.name, c.h, c.roomUp, c.roomDown, c.roomSide = name, h, up, down, side
				BH.LayThree(c.three, name, b, (h + up + down) / share["plate_" .. c.colour], side, (up - down) / 2)
			end
			if c.label then
				Label(c, state, w and w + 2 * side, (up - down) / 2, h and h + up + down)
				C_Timer.After(0, c.refade)
			end
		end,
	}

	-- a text field: the brass box a little past the game's on every side, the game's glass and text on it (o.host: the
	-- frame it is drawn on where obj is only its rect -- Split Stack's amount, a frame of ours on the box; o.layer,
	-- o.sub: its layer there)
	K.field = {
		Build = function(c)
			local e, o = c.obj, c.o or {}
			Fade(c, e.Background)
			-- (the game's box art by its parentKey, else by the box's global name and the key: this client names the
			-- Common-Input-Border boxes' art globally -- SendMailNameEditBoxLeft / Middle / Right -- and a money box's
			-- `left` / `right` with its Middle by name alone; with only Left / Middle / Right read, the game's border
			-- stood round ours: the user's double To and Subject boxes in Send Mail, 2026-12-09. Only read: nothing
			-- written on the game's frames)
			local okName, name = pcall(e.GetName, e)
			name = okName and type(name) == "string" and name or nil
			for _, keys in ipairs({ { "Left", "left" }, { "Middle", "middle", "Mid" }, { "Right", "right" } }) do
				local t
				for _, key in ipairs(keys) do
					t = t or e[key]
				end
				for _, key in ipairs(name and not t and keys or {}) do
					t = t or _G[name .. key]
				end
				if type(t) == "table" and t.GetObjectType and t:GetObjectType() == "Texture" then
					Fade(c, t)
				end
			end
			c.three = Three(c, o.host or e, o.layer or "BACKGROUND", o.sub or 1)
			-- (what is typed stands on the dark field: never in a parchment's ink -- an edit box's text is a font string
			-- of its own the ink's walk reached, dark on dark in the VM's game, 2026-12-09; one inked already gets its
			-- colour back)
			local QI = MelloUI.QuestInk
			if QI and e.GetRegions then
				QI.noInk[e] = true
				local function OutOfInk(...)
					for i = 1, select("#", ...) do
						local r = select(i, ...)
						if r.GetObjectType and r:GetObjectType() == "FontString" and QI.inkOn[r] then
							-- (the walk's: the colour the game last gave it; else the one before the ink)
							if QI.colourWatched and QI.colourWatched[r] then
								pcall(QI.PlainText, r)
							else
								pcall(QI.Plain, r, true)
							end
						end
					end
				end
				OutOfInk(e:GetRegions())
			end
		end,
		Update = function(c)
			local _, h = Size(c.obj)
			if h and h ~= c.h then
				c.h = h
				BH.LayThree(c.three, "window_field", c.obj, (h + 2 * BW.FIELD_PAD) / share.field, BW.FIELD_PAD)
			end
		end,
	}

	-- a dropdown: its own arrow on the piece's cap (the game's faded; its text still ends where the game's arrow is)
	K.drop = {
		Build = function(c)
			local b = c.obj
			Fade(c, b.Background, b.Arrow)
			c.three = Three(c, b, "BACKGROUND", 1)
			c.s = { obj = b }
			Pointer(c, c.s)
		end,
		Update = function(c)
			local s, b = c.s, c.obj
			local _, h = Size(b)
			local name = (s.over or s.down) and "window_drop_lit" or "window_drop_rest"
			if h and (name ~= c.name or h ~= c.h) then
				c.name, c.h = name, h
				BH.LayThree(c.three, name, b, (h + 2 * BW.DROP_PAD) / share.drop, BW.DROP_PAD)
			end
			local off = Off(b)
			for i = 1, 3 do
				c.three[i]:SetDesaturated(off)
			end
		end,
	}

	-- a square button (its icon the game's, on the brass square)
	K.square = {
		Build = function(c)
			local b, o = c.obj, c.o or {}
			if o.icon then
				Fade(c, b.GetHighlightTexture and b:GetHighlightTexture())
			else
				FadeStates(c, b)
			end
			local out = o.around == true and BW.SQUARE_OUT or tonumber(o.around) or 0
			c.out = out
			c.part = Part(c, b, "window_square", "square", "BACKGROUND", 1)
			c.s = { obj = b }
			Pointer(c, c.s)
		end,
		Update = function(c)
			local w, h = Size(c.obj)
			if w then
				c.part:Lay(c.obj, math.min(w, h) + 2 * c.out)
			end
			c.part:State(c.s.over, c.s.down, Off(c.obj))
			Grey(c.part, Off(c.obj))
		end,
	}

	-- a check box: empty or ticked, lit under the pointer, greyed where it cannot be used
	K.tick = {
		Build = function(c)
			local b = c.obj
			FadeStates(c, b)
			c.part = Part(c, b, "window_tick", "tick", "ARTWORK", 1)
			c.s = { obj = b }
			Pointer(c, c.s)
			Again(c, b, "SetChecked")
			Hook(b, "OnClick", c.again)
			Hook(b, "OnShow", c.again)
		end,
		Update = function(c)
			local b = c.obj
			local ok, checked = pcall(b.GetChecked, b)
			c.part:Wear((ok and not Secret(checked) and checked) and "window_ticked" or "window_tick")
			local art = b.GetNormalTexture and b:GetNormalTexture()
			local w, h = Size(art or b)
			if w then
				local k = (c.o and c.o.key == "UI-CheckBox-Up") and BW.TICK_CLASSIC or BW.TICK
				c.part:Lay(art or b, math.min(w, h) * k)
			end
			c.part:State(c.s.over, false, false)
			Grey(c.part, Off(b))
		end,
	}

	-- a side tab: its own square (O4), lit under the pointer, the warm gold face while selected (its icon the game's).
	-- Selected: o.checked() where given, else the game's SelectedTexture shown (a side tab), else a CheckButton's
	-- checked state (the guild bank's tabs: its checked light faded, ours instead; heard from SetChecked and a click)
	local function TabSelected(c)
		local t, o = c.obj, c.o
		local ok, on
		if o and o.checked then
			ok, on = pcall(o.checked, t)
		elseif t.SelectedTexture then
			ok, on = pcall(t.SelectedTexture.IsShown, t.SelectedTexture)
		elseif t.GetChecked then
			ok, on = pcall(t.GetChecked, t)
		end
		return (ok and not Secret(on) and on) and true or false
	end

	K.tab = {
		Build = function(c)
			local t = c.obj
			Fade(c, t.Background, t.SelectedTexture, t.TabGlow, t.HighlightTexture)
			c.part = Part(c, t, "window_tab", "tab", "BACKGROUND", 1)
			c.s = { obj = t }
			Pointer(c, c.s)
			if t.SelectedTexture then
				Again(c, t.SelectedTexture, "Show", "Hide", "SetShown")
			elseif t.GetChecked then
				Fade(c, t.GetCheckedTexture and t:GetCheckedTexture())
				Again(c, t, "SetChecked")
				Hook(t, "OnClick", c.again)
				Hook(t, "OnShow", c.again)
			end
		end,
		Update = function(c)
			local t = c.obj
			local selected = TabSelected(c)
			c.part:Wear(selected and "window_tabsel" or "window_tab")
			local w, h = Size(t)
			if w then
				c.part:Lay(t, math.min(w, h))
			end
			c.part:State(not selected and c.s.over, false, false)
		end,
	}

	-- (a text tab's letters in the standard's ink for its state: BW.PTAB_INK)
	local function PaintTab(c)
		local Design = MelloUI.Design
		if Design and Design:Ready() then
			Design:Paint(c.ink, BW.PTAB_MATERIAL, BW.PTAB_INK[c.inkState])
		end
	end

	-- a text tab under the window (see the kinds above)
	K.ptab = {
		Build = function(c)
			local t = c.obj
			c.three = Three(c, t, "BACKGROUND", 1)
			local _, file = BH.Piece("window_btab_rest")
			local okT, set = pcall(c.three[1].SetTexture, c.three[1], file)
			if not okT or set == false then
				c.missing = true
				BH.ShowThree(c.three, false)
				return
			end
			-- (2.1.117: a chat window's tab too, ChatTabArtTemplate -- the chat settings window's: its ActiveLeft, its
			-- Highlight pieces and its new-message glow)
			Fade(c, t.Left, t.Middle, t.Right, t.LeftActive, t.MiddleActive, t.RightActive, t.LeftHighlight,
				t.MiddleHighlight, t.RightHighlight, t.ActiveLeft, t.ActiveMiddle, t.ActiveRight, t.HighlightLeft,
				t.HighlightMiddle, t.HighlightRight, t.glow)
			FadeLayer(c, t, "HIGHLIGHT")
			c.s = { obj = t }
			Pointer(c, c.s)
			local active = t.LeftActive or t.ActiveLeft
			if active then
				Again(c, active, "Show", "Hide", "SetShown")
			end
			-- (its letters in the standard's ink for its state, BW.PTAB_INK: the game's own text painted at each change
			-- the shell hears and again a frame later -- the engine sets the button's state font after the scripts it
			-- runs, the select's SetDisabledFontObject after its OnDisable -- never per frame)
			local text = t.Text
			if text and text.SetTextColor then
				c.ink = text
				c.repaint = function()
					if c.on and c.inkState then
						PaintTab(c)
					end
				end
			end
			-- (the first of a dress's tabs to be dressed draws the rule over their row, on the painting's frame)
			local d = c.d
			if d.tabs and d.back and not d.tabRule then
				for _, tb in ipairs(d.tabs) do
					if tb == t then
						local rel = CreateFrame("Frame", nil, d.back)
						rel:SetHeight(1)
						d.tabRule = { rel = rel, three = Three(c, rel, "ARTWORK", 1) }
						c.rule = d.tabRule
					end
				end
			end
		end,
		Update = function(c)
			if c.missing then
				BH.ShowThree(c.three, false)
				return
			end
			local t = c.obj
			local act = t.LeftActive or t.ActiveLeft
			local okA, shown = false, false
			if act then
				okA, shown = pcall(act.IsShown, act)
			end
			local selected = okA and not Secret(shown) and shown == true
			local off = not selected and Off(t)
			local state = selected and "selected" or (c.s.over and not off) and "lit" or "rest"
			local w, h = Size(t)
			if c.ink then
				c.inkState = off and "off" or state
				PaintTab(c)
				C_Timer.After(0, c.repaint)
			end
			if h and (state ~= c.name or w ~= c.w or h ~= c.h) then
				c.name, c.w, c.h = state, w, h
				local body = math.min(BW.PTAB, h)
				local depth = body / share.btab
				BH.LayThree(c.three, "window_btab_" .. state, t, depth, (depth - body) / 2 - BW.PTAB_IN, 0,
					state == "selected" and (c.o and c.o.top) or false)
			end
			local rule = c.rule
			if rule and h then
				-- (across the window, its middle PTAB_RULE under this tab's top: from the window's foot, measured)
				local Rect = MelloUI.Safe.ScreenRect
				local f = c.d.f
				local scale = Scale(f)
				local _, fb = Rect(f)
				local _, _, _, tt = Rect(t)
				if scale and fb and tt then
					local y = math.floor(((tt - fb) / scale - BW.PTAB_RULE) * 8 + 0.5) / 8
					if y ~= rule.y then
						rule.y = y
						rule.rel:ClearAllPoints()
						rule.rel:SetPoint("LEFT", f, "BOTTOMLEFT", 0, y)
						rule.rel:SetPoint("RIGHT", f, "BOTTOMRIGHT", 0, y)
						local _, ruleDepth = BH.Size("window_rule")
						BH.LayThree(rule.three, "window_rule", rule.rel, ruleDepth)
					end
				end
			end
			for i = 1, 3 do
				c.three[i]:SetDesaturated(off and true or false)
				c.three[i]:SetAlpha(off and 0.55 or 1)
			end
		end,
		-- (off: the game's state font for the tab's state again, by its name, and its colour and shadow read from that
		-- object -- the client keeps a colour of ours through SetFontObject to the object the text already has: the
		-- VM's game, 2026-12-09)
		Undo = function(c)
			local fs, t = c.ink, c.obj
			if not (fs and c.inkState) then
				return
			end
			c.inkState = nil
			local okE, enabled = pcall(t.IsEnabled, t)
			local get = (okE and enabled == false) and t.GetDisabledFontObject
				or (c.s and c.s.over and t.GetHighlightFontObject) or t.GetNormalFontObject
			local okF, object = false, nil
			if get then
				okF, object = pcall(get, t)
			end
			local okN, name = false, nil
			if okF and object then
				okN, name = pcall(object.GetName, object)
			end
			if not (okN and type(name) == "string" and not Secret(name)) then
				return
			end
			fs:SetFontObject(name)
			local okC, r, g, b, a = pcall(object.GetTextColor, object)
			if okC and Number(r) and Number(g) and Number(b) then
				fs:SetTextColor(r, g, b, Number(a) or 1)
			end
			local okS, sr, sg, sb, sa = pcall(object.GetShadowColor, object)
			if okS and Number(sr) and Number(sg) and Number(sb) then
				fs:SetShadowColor(sr, sg, sb, Number(sa) or 1)
			end
			local okO, ox, oy = pcall(object.GetShadowOffset, object)
			if okO and Number(ox) and Number(oy) then
				fs:SetShadowOffset(ox, oy)
			end
		end,
	}

	-- a table's column header row (see the kinds above)
	K.headrow = {
		Build = function(c)
			c.three = Three(c, c.obj, "BACKGROUND", 1)
		end,
		Update = function(c)
			local _, h = Size(c.obj)
			if h and h ~= c.h then
				c.h = h
				BH.LayThree(c.three, "window_header", c.obj, h / share.header)
			end
		end,
	}

	-- a column header (see the kinds above)
	K.header = {
		Build = function(c)
			local b = c.obj
			Fade(c, b.Left, b.Middle, b.Right, b.GetHighlightTexture and b:GetHighlightTexture())
			-- (the groove laid down an empty region on the header's left edge)
			c.edge = b:CreateTexture(nil, "BACKGROUND")
			c.edge:SetPoint("TOP", b, "TOPLEFT")
			c.edge:SetPoint("BOTTOM", b, "BOTTOMLEFT")
			c.edge:SetWidth(1)
			c.edge:SetAlpha(0)
			pieceOf[c.edge] = true
			c.groove = Three(c, b, "BORDER", 1)
			local arrow = b.Arrow
			if arrow then
				Fade(c, arrow)
				c.arrow = Part(c, b, "window_sort_down", "sort", "OVERLAY", 1)
				Again(c, arrow, "Show", "Hide", "SetShown", "SetTexCoord")
			end
			Hook(b, "OnShow", c.again)
		end,
		Update = function(c)
			local b = c.obj
			local _, h = Size(b)
			if h and h ~= c.h then
				c.h = h
				BH.LayThreeDown(c.groove, "window_divider", c.edge, BW.DIVIDER)
			end
			-- (the row's first column: no groove at the row's start)
			local Rect = MelloUI.Safe.ScreenRect
			local okP, parent = pcall(b.GetParent, b)
			local bl = Rect(b)
			local pl = okP and Rect(parent)
			local scale = Scale(b)
			BH.ShowThree(c.groove, h ~= nil and not (bl and pl and scale and (bl - pl) / scale < 1))
			local arrow = c.arrow and b.Arrow
			if arrow then
				local okS, shown = pcall(arrow.IsShown, arrow)
				shown = okS and not Secret(shown) and shown == true
				c.arrow:SetShown(shown)
				if shown then
					local okT, _, uly, _, lly = pcall(arrow.GetTexCoord, arrow)
					local up = okT and Number(uly) and Number(lly) and uly > lly
					c.arrow:Wear(up and "window_sort_up" or "window_sort_down")
					local aw = Size(arrow)
					if aw then
						c.arrow:Lay(arrow, aw)
					end
				end
			end
		end,
	}

	-- a list row's light (o.hover: the game's highlight art, faded): the pale light while the panel says the pointer
	-- is on the row, the gold one while it says the row is selected (c:Light(hover, selected)); on a row narrower than
	-- the light's two ends together their inner parts cut so they meet (BH.FitThree: one density, no brighter middle)
	K.light = {
		Build = function(c)
			local row = c.obj
			Fade(c, unpack(c.o and c.o.hover or {}))
			c.three = Three(c, row, "BACKGROUND", 2)
			Hook(row, "OnSizeChanged", c.again)
		end,
		Update = function(c)
			local name = c.selected and "window_light_selected" or c.hover and "window_light_hover" or nil
			local w, h = Size(c.obj)
			if name and h then
				if name ~= c.name or h ~= c.h or w ~= c.w then
					c.name, c.h, c.w = name, h, w
					BH.LayThree(c.three, name, c.obj, h)
					BH.FitThree(c.three, name, c.obj, h, w)
				end
				BH.ShowThree(c.three, true)
				-- (o.ink: as strong as the row's name keeps its contrast on it)
				local ink = c.o and c.o.ink
				if ink then
					local r, g, b = BW.TextColour(ink)
					local a = r and BW.LightAlpha(r, g, b) or BW.LIGHT_UNDER[1][1]
					if a ~= c.alpha then
						c.alpha = a
						for _, t in ipairs(c.three) do
							t:SetAlpha(a)
						end
					end
				end
			else
				BH.ShowThree(c.three, false)
			end
		end,
	}

	-- (2.1.117; the brain, 2026-12-09, after the trainer's rows: "per-row alpha for the row light") the light's alpha
	-- under a name of a colour: the strongest of BW.LIGHT_UNDER's steps that keeps the name at BW.LIGHT_RATIO on what
	-- the light makes of the list's panel there (each step: its alpha and the luminance under it, measured on the art:
	-- f124/bookgoods G11), and the contrast reached (the last step's where none reaches it)
	BW.LIGHT_UNDER = { { 0.3, 0.1034 }, { 0.25, 0.0798 }, { 0.2, 0.0596 }, { 0.15, 0.0429 }, { 0.1, 0.0292 } }
	BW.LIGHT_RATIO = 4.5
	local function Linear(v)
		return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
	end
	function BW.LightAlpha(r, g, b)
		local name = 0.2126 * Linear(r) + 0.7152 * Linear(g) + 0.0722 * Linear(b)
		local ratio, a = 1, nil
		for _, step in ipairs(BW.LIGHT_UNDER) do
			local under
			a, under = step[1], step[2]
			ratio = (math.max(name, under) + 0.05) / (math.min(name, under) + 0.05)
			if ratio >= BW.LIGHT_RATIO then
				return a, ratio
			end
		end
		return a, ratio
	end
	-- a text's colour as drawn: the colour code it opens with, else its font's (0-1); nil for a secret or no text
	function BW.TextColour(fs)
		if not (fs and fs.GetText) then
			return nil
		end
		local okT, text = pcall(fs.GetText, fs)
		if not okT or Secret(text) then
			return nil
		end
		if type(text) == "string" then
			local hr, hg, hb = text:match("^|c%x%x(%x%x)(%x%x)(%x%x)")
			if hr then
				return tonumber(hr, 16) / 255, tonumber(hg, 16) / 255, tonumber(hb, 16) / 255
			end
		end
		local ok, r, g, b = pcall(fs.GetTextColor, fs)
		r, g, b = ok and Number(r), ok and Number(g), ok and Number(b)
		if r and g and b then
			return r, g, b
		end
		return nil
	end

	-- a list's rule line: the painted rule along it, shown while the game's line shows
	K.rule = {
		Build = function(c)
			local line = c.obj
			local layer, sub = line:GetDrawLayer()
			c.three = Three(c, line:GetParent(), layer or "ARTWORK", math.min((sub or 0) + 1, 7))
			Fade(c, line)
			Again(c, line, "Show", "Hide", "SetShown")
		end,
		Update = function(c)
			if not c.laid then
				c.laid = true
				local _, depth = BH.Size("window_rule")
				BH.LayThree(c.three, "window_rule", c.obj, depth)
			end
			local ok, shown = pcall(c.obj.IsShown, c.obj)
			BH.ShowThree(c.three, (ok and not Secret(shown) and shown) and true or false)
		end,
	}

	-- a MinimalScrollBar: the track and the thumb standing on the game's, an arrow box on each step button
	K.scroll = {
		Build = function(c)
			local bar = c.obj
			local track, thumb = bar.Track, bar.Track.Thumb
			Fade(c, track.Begin, track.Middle, track.End, thumb.Begin, thumb.Middle, thumb.End)
			c.track = Three(c, track, "ARTWORK", 1)
			c.thumb = Three(c, thumb, "ARTWORK", 2)
			c.ts = { obj = thumb }
			Pointer(c, c.ts)
			c.arrows = {}
			for i, b in ipairs({ bar.Back or false, bar.Forward or false }) do
				if b then
					Textures(b, c.fade)
					local p = Part(c, b, "window_arrow", "arrow", "ARTWORK", 1)
					p:Wear("window_arrow", i == 2)
					local s = { obj = b }
					Pointer(c, s)
					c.arrows[#c.arrows + 1] = { part = p, s = s }
				end
			end
		end,
		Update = function(c)
			local bar = c.obj
			if not c.laid then
				c.laid = true
				BH.LayThreeDown(c.track, "window_track", bar.Track, (BH.Size("window_track")))
				c.name = nil
			end
			-- the thumb lit under the pointer, darker while dragged
			local name = "window_thumb_" .. (c.ts.down and "pressed" or c.ts.over and "lit" or "rest")
			if name ~= c.name then
				c.name = name
				BH.LayThreeDown(c.thumb, name, bar.Track.Thumb, (BH.Size(name)))
			end
			for _, a in ipairs(c.arrows) do
				a.part:Lay(a.s.obj, BW.ARROW)
				a.part:State(a.s.over, a.s.down, Off(a.s.obj))
			end
		end,
	}

	-- a side arrow (Split Stack's left / right): the scroll bar's arrow box turned a quarter (o.turn: 1 pointing right,
	-- -1 left), its states the button's; the game's art faded
	K.arrow = {
		Build = function(c)
			FadeStates(c, c.obj)
			Textures(c.obj, c.fade)
			c.part = Part(c, c.obj, "window_arrow", "arrow", "ARTWORK", 1)
			c.part:Wear("window_arrow", false, c.o and c.o.turn or 1)
			c.s = { obj = c.obj }
			Pointer(c, c.s)
		end,
		Update = function(c)
			local w, h = Size(c.obj)
			if w then
				c.part:Lay(c.obj, math.min(w, h))
			end
			c.part:State(c.s.over, c.s.down, Off(c.obj))
		end,
	}

	-- (2.1.117; the brain, 2026-12-09, of the world refresh notice's minimize button: "dress it as a small brass coin
	-- with ChatGPT's arrow") a round button on a coin painted whole (o.piece, Kit.BookHud's "round_fold"), its states
	-- the button's, turned by o.turn (a number or a function of the control), again on o.watch's show and hide
	BW.COIN_OVER = 3   -- (o.over) the coin's frame this many levels over the window it is drawn with (its dress under)
	local function RegionShown(r)
		local ok, on = pcall(r.IsShown, r)
		return ok and on == true
	end

	-- (o.over: a window the button stands beside whose dress reaches under it -- the notice's painting under its
	-- minimize button. The engine draws a frame's children with that frame, so a coin on the button went under the
	-- painting (the simulator, 2026-12-09): while that window shows, the coin is drawn on a frame of ours in ITS tree,
	-- over its dress, shown while the button shows; while it is hidden, on the button again)
	K.coin = {
		Build = function(c)
			FadeStates(c, c.obj)
			Textures(c.obj, c.fade)
			c.host = CreateFrame("Frame", nil, c.obj)
			c.host:EnableMouse(false)
			c.host.ignoreInLayout = true
			c.host:SetAllPoints(c.obj)
			c.part = BH.Part(c.host, c.o.piece, BH.ROUND_SHARE, "ARTWORK", 1)
			Own(c, c.part.tex)
			c.s = { obj = c.obj }
			Pointer(c, c.s)
			-- (the button's, o.over's and o.watch's show and hide as their scripts tell them: an OnHide may run
			-- before the frame counts as hidden)
			c.seen = {}
			local function Track(f)
				Hook(f, "OnShow", function()
					c.seen[f] = true
					c:Update()
				end)
				Hook(f, "OnHide", function()
					c.seen[f] = false
					c:Update()
				end)
			end
			Track(c.obj)
			if c.o.over then
				Track(c.o.over)
			end
			for _, f in ipairs(c.o.watch or {}) do
				if f ~= c.o.over then
					Track(f)
				end
			end
		end,
		Update = function(c)
			local function Open(f)
				local v = c.seen[f]
				if v == nil then
					return RegionShown(f)
				end
				return v
			end
			local over = c.o.over
			local onTop = over ~= nil and Open(over)
			local want = onTop and over or c.obj
			if c.host:GetParent() ~= want then
				c.host:SetParent(want)
			end
			if onTop then
				local ok, level = pcall(over.GetFrameLevel, over)
				if ok and Number(level) then
					c.host:SetFrameLevel(level + BW.COIN_OVER)
				end
			end
			c.host:SetShown(Open(c.obj))
			local w, h = Size(c.obj)
			if w then
				-- (2.1.117; the brain: "a dressed notice, toast or coin is whole on the screen wherever the game hangs
				-- it") on the button's middle, or moved inward where its drawing would cross the play area's edge
				-- (the world refresh notice's button hangs at a chat standing at the screen's edge) -- by no more than
				-- the coin stands past the button, so the button's own rect stays under it
				local across = math.min(w, h)
				c.part:Lay(c.obj, across, 0, 0)
				local overL, overR = BW.Past({ c.part.tex }, c.obj)
				if overL and (overL > 0 or overR > 0) then
					local room = math.max(0, (across / c.part.share - across) / 2)
					c.part:Lay(c.obj, across, math.min(overL, room) - math.min(overR, room), 0)
				end
			end
			-- (a function of the control and whether the first watched window -- else o.over -- shows)
			local turn = c.o.turn
			if type(turn) == "function" then
				local first = (c.o.watch and c.o.watch[1]) or over
				turn = turn(c, first ~= nil and Open(first))
			end
			c.part:Wear(c.o.piece, false, turn)
			c.part:State(c.s.over, c.s.down, Off(c.obj))
		end,
	}

	-- (2.1.117; the brain, 2026-12-09: "the widget rows now have ChatGPT's painted trough and fills") a progress bar on
	-- the widget rows' paintings: the trough over the game's trough texture (obj), the gold fill over the game's fill
	-- (o.fill), anchored to theirs -- the game's length (written each frame while a bar runs) carries ours with no
	-- write of ours; the fill unseen while shorter than its two round ends together (WidgetRowPainted's rule). The
	-- pieces are Kit.BookWidget's (its sheet added to Kit.BookHud at its load), shared, never copied; without them the
	-- game's bar stays as it is
	BW.BAR_FILL = 8.5 / 13   -- the painted fill's depth in the trough's (the widget's WGT6: 8.5 sat in 13)
	K.bar = {
		Build = function(c)
			local t, f = c.obj, c.o and c.o.fill
			if not (f and BH.Piece("w_trough") and BH.Piece("w_fill_gold")) then
				return
			end
			local host = t:GetParent()
			Fade(c, t, f)
			c.trough = Three(c, host, "BORDER", -2)
			c.fill = Three(c, host, "BORDER", -1)
			Again(c, t, "Show", "Hide", "SetShown")
			Again(c, f, "Show", "Hide", "SetShown")
			-- (the length: read where the game writes it, drawn again only when the fill passes its ends' length)
			hooksecurefunc(f, "SetWidth", function(_, w)
				local long = (Number(w) or 0) >= (c.ends or 0)
				if long ~= c.long then
					c.long = long
					c:Update()
				end
			end)
		end,
		Update = function(c)
			if not c.trough then
				return
			end
			local t, f = c.obj, c.o.fill
			local _, h = Size(t)
			if h and h ~= c.h then
				c.h = h
				BH.LayThree(c.trough, "w_trough", t, h)
				local fh = h * BW.BAR_FILL
				BH.LayThree(c.fill, "w_fill_gold", f, fh)
				local p = BH.Piece("w_fill_gold")
				c.ends = (p[7] + p[8]) * fh / (p[4] - p[2])
				c.long = (Size(f) or 0) >= c.ends
			end
			BH.ShowThree(c.trough, RegionShown(t))
			BH.ShowThree(c.fill, RegionShown(f) and c.long == true)
		end,
	}

	-- a list's inset: the dark list panel (O6) laid on a frame of ours over the inset's rect, one level under the list
	-- (o.under: the list; the inset stands over it in the client, and a stone at its level hides every row), the
	-- inset's own art faded (no such kind while the parts lack the panel)
	K.inset = DATA.frames.list and {
		Build = function(c)
			local inset, data = c.obj, DATA.frames.list
			Fade(c, inset.Bg)
			if inset.NineSlice then
				Textures(inset.NineSlice, c.fade)
			end
			local ok, parent = pcall(inset.GetParent, inset)
			local holder = CreateFrame("Frame", nil, ok and parent or inset)
			holder.ignoreInLayout = true   -- (never part of a layout frame's size: see Dress:Build)
			holder:SetAllPoints(inset)
			-- an inset standing in another strata than its parent (the help window's MEDIUM inset in its HIGH browser):
			-- the holder in the inset's, so the panel lies where the inset's own art lay, under the browser's page
			local okS, strata = pcall(inset.GetFrameStrata, inset)
			local okH, own = pcall(holder.GetFrameStrata, holder)
			if okS and okH and strata and not Secret(strata) and strata ~= own then
				holder:SetFrameStrata(strata)
			end
			c.holder = holder
			c.tex[#c.tex + 1] = holder
			c.sheet = BH.Sheet(holder, "BACKGROUND", 1, data, MEDIA .. data.file)
			Again(c, inset, "Show", "Hide", "SetShown")
		end,
		Update = function(c)
			local inset, under = c.obj, c.o and c.o.under or c.obj
			local ok, level = pcall(under.GetFrameLevel, under)
			if ok and level and not Secret(level) then
				c.holder:SetFrameLevel(math.max(level - (under == inset and 0 or 1), 0))
			end
			local w, h = Size(inset)
			if w and (w ~= c.w or h ~= c.h or not c.laid) then
				c.w, c.h, c.laid = w, h, true
				c.sheet:Lay(c.holder, 0, nil, w, h)
			end
			local okS, shown = pcall(inset.IsShown, inset)
			c.holder:SetShown((okS and not Secret(shown) and shown) and true or false)
		end,
	}

	local Control = {}
	Control.__index = Control

	function Control:Enable()
		if self.on then
			return
		end
		self.on = true
		if not self.built then
			self.built = true
			K[self.kind].Build(self)
			Hook(self.obj, "OnSizeChanged", function()
				self.h, self.name, self.laid = nil, nil, nil
				self:Update()
			end)
		end
		for _, t in ipairs(self.fade) do
			Kit:Fade(t)
		end
		for _, t in ipairs(self.tex) do
			t:Show()
		end
		if self.label then
			self.label:Show()
		end
		self.h, self.name, self.laid = nil, nil, nil
		self:Update()
		self:Flat()
	end

	function Control:Disable()
		if not self.on then
			return
		end
		self.on = false
		for _, t in ipairs(self.tex) do
			t:Hide()
		end
		if self.label then
			self.label:Hide()
		end
		for _, t in ipairs(self.fade) do
			Kit:Unfade(t)
		end
		if self.built and K[self.kind].Undo then
			K[self.kind].Undo(self)
		end
		self:Flat()
	end

	-- (o.flat) MelloUI's W.Button: its own look asked again, which stands its parts down while held and back after
	function Control:Flat()
		local look = self.o and self.o.flat and self.obj.melloLook
		if look then
			look(self.obj)
		end
	end

	function Control:Update()
		if self.on then
			K[self.kind].Update(self)
		end
	end

	-- (a rep's follower call: the control's own show and hide carry ours)
	function Control:SetShown()
	end

	-- a row light's state, as the panel reads it (the pointer on the row or its controls, the row selected)
	function Control:Light(hover, selected)
		self.hover, self.selected = hover and true or false, selected and true or false
		self:Update()
	end

	-- a texture the game handed the control later (a check box's new checked art): faded with the rest
	function Control:Also(region)
		for _, t in ipairs(self.fade) do
			if t == region then
				return
			end
		end
		if pieceOf[region] then
			return
		end
		self.fade[#self.fade + 1] = region
		if self.on then
			Kit:Fade(region)
		end
	end

	function Kit:BookControl(kind, obj, o)
		-- (o.flat: MelloUI's own W.Button, which the kit's sweep passes by -- repOf false -- taken by the shell all the same)
		local rep = obj and Kit.repOf[obj]
		if not (obj and K[kind]) or (rep ~= nil and not (rep == false and o and o.flat and obj.melloFill)) then
			return nil
		end
		local d = DressFor(obj)
		if not (d or (o and o.free)) then
			return nil
		end
		local c = setmetatable({ key = "BookControl", kind = kind, obj = obj, d = d, o = o, fade = {}, tex = {},
			on = false, built = false }, Control)
		c.again = function()
			c:Update()
		end
		Kit.repOf[obj] = c
		if d then
			d.controls[#d.controls + 1] = c
			if d.on then
				c:Enable()
			end
		end
		return c
	end
end
