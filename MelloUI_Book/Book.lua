--------------------------------------------------------------------------------
-- MelloUI Book (2.1.116; docs/plans/universal-book.md, the art docs/plans/book-art-oldschool.md)
--
-- The user, 2026-12-04: one window of MelloUI's own in place of the game's, bookmarks on top for its pages, ribbons
-- down the side for each page's sub pages; "the Games own windows are turned off and pressing the Corresponding
-- hotkey, opens our tab instead"; "its just important that the gear, stats, and functionality stays and functions
-- like the default one does". On by default (the module's switch on the Windows page, the Character pick).
--
-- Stage 1 (this file, BookCharacter.lua, BookReputation.lua): the Character and Reputation pages, Oldschool's book
-- (the one painted background the user saved, 2026-12-04). The keys bound to the game's Character Info
-- (TOGGLECHARACTER0), its Reputation (TOGGLECHARACTER2) and the Character micro button open the book while the
-- Oldschool look dresses MelloUI's own windows (Kit area "copy"); the Modern and Default looks keep the game's window
-- until their skins are picked. The pages not built yet: their bookmarks and ribbons open the
-- game's window for them (its micro button, clicked by a secure button), out of a fight.
--
-- The book itself is a plain window (Kit:OwnWindow, painting + bare: the picture is the whole window). What only
-- secure code may do (use a worn item, click the game's micro buttons) lies over it in secure buttons of their own,
-- laid over their places out of a fight (Book.Secure, BookFight.lua): nothing protected ever hangs on the book. The
-- slots' covers stay up in a fight (a trinket is used from the book in one), so in a fight the book opens and closes
-- by one secure toggle (MelloUIBookToggle: its keys, its close, Escape, the micro button) and is not dragged.
--
-- Its pages (2.1.116: Character, Reputation, Skills, PvP, Currency, Statistics): each one painting of the same frame
-- (only its two pages and its lit ribbon differ, the frame, the close and the tabs pixel for pixel the same: the user,
-- 2026-12-04, "i dont want windows resizing all the time when im switching categories and tabs"), its parts on a
-- holder of its own, built on its first show. A built page's ribbon turns to it; the game's keys open the book on
-- theirs (TOGGLECHARACTER0 the Character page, TOGGLECHARACTER2 the Reputation page, TOGGLECHARACTER4 the PvP page,
-- TOGGLECURRENCY the Currency page, dead while its list is empty as the game's; Skills has no key on this client, nor
-- Statistics: the game's Statistics key opens Legacy Challenges on Forever), as does the game's own code opening its
-- window on that tab (the game's backpack currencies open the Currency tab so).
--
-- (2.1.116, the Spellbook: docs/plans/book-spellbook.md) The book's windows: a bookmark each along the top
-- (Character, Spellbook: Book.WINDOWS), each with its own ribbons on a holder of its own; a page belongs to one
-- (page.window, the Character window's by default) and a bookmark turns to its window's page last shown. The
-- Spellbook window (BookSpells.lua): its keys (TOGGLESPELLBOOK; TOGGLEPETBOOK on its Pet chapter), the Spellbook micro
-- button's cover and the game's code opening its Spellbook (SpellbookOpened) open the book there. The Quest Log
-- window (BookQuestLog.lua): L (claimed from MelloUI's map while the book stands in: MelloUI.Keys), the Quest Log micro
-- button's cover, a quest opened from MelloUI's Quest Tracker (Book.OpenQuest); other addons' calls to the game's
-- quest log stay the game's. The Legacy window (BookLegacy.lua): its key (TOGGLELEGACYSYSTEM), the Legacy micro button's
-- cover, the game's code opening its Legacy window (ToggleLegacySystemUI, ToggleLegacyChallenges, ShowLegacyChallenge),
-- all only once Legacy is unlocked; its bookmark greyed with the game's words until then (page.deadMark).
--
--   MelloUI.Book.Toggle([key]) / Show([key]) / Hide()   (key: a page, "character" by default)
--   Book.OpenQuest(questID) -> true   the Quest Log at that quest's letter (false while the book does not stand in)
--   Book.SetPage(key)   the book turned to that page (built on its first show; its secure parts follow: BookFight.lua)
--   Book.Pages[key] = { key, art, Build(holder), EVENTS, Wants(event, ...), Refresh(what), OnShow(), OnHide(), frame }
--   Book.U(px), Book.Rect(region, x0, y0, x1, y1)  the painting's pixels (1469 x 1002) in the book's units
--   Book.Text(parent, font, role)  role "ink" (dark ink, parchment), "plate" (a dark plate), "title" (the banner),
--                                  "engraved" (cut into the parchment: MelloUI.QuestInk's Engrave)
--   Book.Ink(fs, role), Book.Tip(frame, text)
--   Book.Carving(parent, set, live), Book.Carve(c, name, cx)   a name carved in the parchment, else live text
--   Book.Secure(target, setup[, opts])   a secure button over `target` while the book shows (BookFight.lua)
--   Book.Piece / Book.Over / Book.Button   the painted controls' states (ChatGPT's states picture)
--   Book.Slices / Book.Nine   a picture laid in three slices at any width, or in nine at any size
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Book)")
local W = MelloUI.Widgets
local Kit = MelloUI.Kit

local Book = rawget(MelloUI, "Book") or {}
MelloUI.Book = Book
Book.Pages = Book.Pages or {}
-- the secure toggles the book's keys click, one for each page a key of the game's opens (BookFight.lua makes them)
Book.TOGGLE_NAME = "MelloUIBookToggle"
Book.TOGGLE = "CLICK " .. Book.TOGGLE_NAME .. ":LeftButton"
Book.TOGGLES = { character = Book.TOGGLE_NAME, reputation = "MelloUIBookReputation", pvp = "MelloUIBookPvP" }
Book.TOGGLES.currency = "MelloUIBookCurrency"
-- (2.1.116, the Spellbook window: its key, and the pet book key on its Pet chapter, "page:chapter")
Book.TOGGLES.spellbook = "MelloUIBookSpellbook"
Book.TOGGLES["spellbook:pet"] = "MelloUIBookPetbook"
-- (2.1.116, the Talents window: its key, BookTalents.lua)
Book.TOGGLES.talents = "MelloUIBookTalents"
-- (2.1.116, the Professions window: its key, BookProfessions.lua)
Book.TOGGLES.professions = "MelloUIBookProfessions"
-- (2.1.116, the Quest Log window: its key, BookQuestLog.lua)
Book.TOGGLES.questlog = "MelloUIBookQuestLog"
-- (2.1.116, the Legacy window: its key, BookLegacy.lua)
Book.TOGGLES.legacy = "MelloUIBookLegacy"
-- the book's windows: a bookmark each along the top, its own ribbons down the side (its pages: page.window, the
-- Character window's by default), the page it opens on first
Book.WINDOWS = { character = "character", spellbook = "spellbook", talents = "talents", professions = "professions",
	questlog = "questlog", legacy = "legacy" }
Book.last = {}   -- [window] = the page of it last shown (a bookmark turns back to it)
-- (2.1.116, the Guild window: its key, its bookmark, BookGuild.lua)
Book.TOGGLES.guild = "MelloUIBookGuild"
Book.WINDOWS.guild = "guild"
-- (2.1.116, the Group Finder window: its key on Create Listing, the Who key on the Who List, its bookmark,
-- BookGroupFinder.lua)
Book.TOGGLES["groupfinder:listing"] = "MelloUIBookGroupFinder"
Book.TOGGLES["groupfinder:who"] = "MelloUIBookWho"
Book.WINDOWS.groupfinder = "groupfinder"
-- (2.1.116, the Collections window: its key on the ribbon shown last, the Mounts, Pets, Toy Box and Appearances keys
-- on theirs, its bookmark, BookCollections.lua)
Book.TOGGLES.collections = "MelloUIBookCollections"
Book.TOGGLES["collections:mounts"] = "MelloUIBookMounts"
Book.TOGGLES["collections:pets"] = "MelloUIBookPets"
Book.TOGGLES["collections:toys"] = "MelloUIBookToys"
Book.TOGGLES["collections:appearances"] = "MelloUIBookAppearances"
Book.WINDOWS.collections = "collections"

local function Tr(s)
	return W.Tr(s)
end

--------------------------------------------------------------------------------
-- the painting and its measure
--------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\"
local PIC_W, PIC_H, CANVAS_W, CANVAS_H = 1469, 1002, 2048, 1024
local BODY_PX = 1364            -- the book without its ribbons, in the picture
local K = 800 / BODY_PX         -- the book's body 800 units wide (the game's own Character window is 631)
Book.K = K
local GRAB_PX = 212             -- the drag band: the top down to the banner's foot
-- (2026-12-05, the user in game: "the gamepad button legend does not fit the window") the book's own edges in the
-- picture, its frame's outer edges at its foot (the ribbons and the picture's clear margin left out): what lies under
-- the book lines up with these, not with the whole picture
local EDGE_L, EDGE_R, EDGE_B = 8, 1373, 994

-- a page's painting (its page.art: Media/Oldschool/<art>.tga, the same canvas and trim for every page)
local paintings = {}
local function Painting(art)
	local p = paintings[art]
	if not p then
		local spec = { file = MEDIA .. "Oldschool\\" .. art .. ".tga", coords = { 0, PIC_W / CANVAS_W, 0, PIC_H / CANVAS_H },
			grab = GRAB_PX * K }
		p = { oldschool = spec, modern = spec, default = spec }
		paintings[art] = p
	end
	return p
end

-- the book's own edges as insets from its frame's left, right and bottom, in units
function Book.Edges()
	return EDGE_L * K, (PIC_W - EDGE_R) * K, (PIC_H - EDGE_B) * K
end

function Book.U(px)
	return px * K
end

function Book.Rect(region, x0, y0, x1, y1, rel)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", rel or Book.frame, "TOPLEFT", x0 * K, -y0 * K)
	region:SetSize((x1 - x0) * K, (y1 - y0) * K)
end

-- (2.1.116; the user, 2026-12-06: "Place the Character model ... as well as in Appearences, the character model onto
-- the pedastal") a character on the Character spread's dais (the Character page, Appearances): its model frame laid
-- over the arch DAIS_DROP lower, the game's framing putting the feet on the middle of the dais's top face (painted
-- 736 to 780; the feet were about 30 above its back rim), the mouse kept off the slots under it
local DAIS_DROP = 52
function Book.OnDais(model, x0, y0, x1, y1)
	Book.Rect(model, x0, y0 + DAIS_DROP, x1, y1 + DAIS_DROP)
	model:SetHitRectInsets(0, 0, 0, DAIS_DROP * K)
end

function Book.Ink(fs, role)
	local QI = MelloUI.QuestInk
	if QI and QI.Ink then
		QI.Ink(fs, role or "text")
	end
end

-- (2.1.116; the user, 2026-12-05, after the backpack's ivory names: "Yes, book too") a text on the book's dark painted
-- plates, ribbons, bookmarks and banner in the plates' light inks (QuestInk's INK, fixed as the parchment's inks are:
-- the palette's paint taken off it): "plate" a name (ivory), "title" the banner's name (cream), "lit" a picked or lit
-- one (light gold), "faint" a hint (grey)
local LIGHT = { plate = "plate", title = "plateTitle", lit = "plateLit", faint = "plateFaint" }
function Book.Light(fs, which)
	local QI = MelloUI.QuestInk
	local c = fs and QI and QI.INK and QI.INK[LIGHT[which] or "plate"]
	if c then
		Kit:Unpaint(fs, "text")
		fs:SetTextColor(c[1], c[2], c[3])
	end
end

-- a text of the book's: the font object MelloUI's font pick sets (W.Text), its colour by where it lies
function Book.Text(parent, font, role)
	local fs
	if role == "ink" then
		fs = W.Text(parent, font)
		Book.Ink(fs, "text")
	elseif role == "engraved" then
		fs = W.Text(parent, font)
		local QI = MelloUI.QuestInk
		if QI and QI.Engrave then
			QI.Engrave(fs)
		else
			Book.Ink(fs, "title")
		end
	elseif role == "title" then
		fs = W.Text(parent, font)
		Book.Light(fs, "title")
		Kit:TitleFont(fs, true)
	else
		fs = W.Text(parent, font)
		Book.Light(fs, "plate")
	end
	return fs
end

-- a name on a painted plate or strip that is wider than it (Primary Attributes, another language's longer word):
-- written smaller to fit, down to 70 %; still too wide, its short form when it has one (the game's "Account
-- Collections" on a bookmark: "Collections"; its tooltip keeps the full name), else cut as before. Fitted again when
-- the fonts change.
local fitted, fitting = {}, false
local function Width(fs)
	local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
	return type(w) == "number" and w or 0
end

-- smaller until it fits, never under 70 %; measured again at each step (the game rounds the scaled font's size up,
-- so one step worked out from the width can still be a little too wide); true when it fits
local function Shrink(fs, width)
	fs:SetTextScale(1)
	local scale, w = 1, Width(fs)
	while w > width and scale > 0.7 do
		scale = math.max(0.7, math.min(scale - 0.05, scale * width / w))
		fs:SetTextScale(scale)
		w = Width(fs)
	end
	return w <= width
end

local function Refit(fs)
	local fit = fitted[fs]
	if not (fit and fs.SetTextScale and fit.width > 0) then
		return
	end
	if fit.short then
		fs:SetText(fit.text)
	end
	if not Shrink(fs, fit.width) and fit.short then
		fs:SetText(fit.short)
		Shrink(fs, fit.width)
	end
end

-- fs's text as it is now fitted into `width`; `short`: the shorter name for when even 70 % is too wide
function Book.Fit(fs, width, short)
	if not fitting then
		fitting = true
		MelloUI:On("fonts", function()
			for f in pairs(fitted) do
				Refit(f)
			end
		end, "MelloUI_Book (names fitted to their plates)")
	end
	local fit = fitted[fs] or {}
	fit.width, fit.text, fit.short = width, fs:GetText(), short
	fitted[fs] = fit
	Refit(fs)
end

-- a name carved in the parchment (the Spellbook's page names, the Reputation and Skills pages' picked name: carved
-- by ChatGPT, cut by BuildData/output/book_spec_titles/cut_titles.py and cut_plates.py), else its live text there.
-- set = { file, w, h (the texture's size), y, cellH (every cell's painting y and height), cells = { [name] = { atlas
-- x, atlas y, width, x from the middle } } }; live: the text shown instead (its words and fit the page's own)
function Book.Carving(parent, set, live)
	local art = parent:CreateTexture(nil, "ARTWORK")
	art:Hide()
	return { art = art, set = set, live = live }
end

-- `name` (a plain string: Safe.Text) carved with its middle at painting x `cx`, else the live text shown; the
-- carvings are English, so only while the game speaks it (another language, a name without a carving: the live
-- text). The texture is loaded at the first carving shown. -> the cell, or nil
function Book.Carve(c, name, cx)
	local loc = type(GetLocale) == "function" and GetLocale() or nil
	local cell = (loc == "enUS" or loc == "enGB") and type(name) == "string" and c.set.cells[name] or nil
	if cell then
		local s = c.set
		if not c.loaded then
			c.art:SetTexture(s.file)
			c.loaded = true
		end
		c.art:SetTexCoord(cell[1] / s.w, (cell[1] + cell[3]) / s.w, cell[2] / s.h, (cell[2] + s.cellH) / s.h)
		local x = cx + cell[4]
		Book.Rect(c.art, x, s.y, x + cell[3], s.y + s.cellH)
	end
	c.art:SetShown(cell ~= nil)
	c.live:SetShown(cell == nil)
	return cell
end

-- a tooltip line in one of the game's own text colours ("NORMAL_FONT_COLOR": its gold, else its white)
function Book.TipLine(line, colour)
	local c = _G[colour or "HIGHLIGHT_FONT_COLOR"]
	if c and c.GetRGB then
		local r, g, b = c:GetRGB()
		GameTooltip:AddLine(line, r, g, b, true)
	else
		GameTooltip:AddLine(line, nil, nil, nil, true)
	end
end

-- (2.1.117; the user, 2026-12-07: what a click does "in italic to separate it from the actual important information")
-- a tooltip line that says what to press: as Book.TipLine, leaning (MelloUI.Widgets.TipHint)
function Book.TipHint(line, colour)
	Book.TipLine(line, colour)
	MelloUI.Widgets.TipLeanLast(GameTooltip)
end

local function Tip_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.tipTitle or "")
	if self.tipLine then
		Book.TipLine(self.tipLine, self.tipColour)
	end
	GameTooltip:Show()
end

function Book.Tip(frame, title, line)
	frame.tipTitle, frame.tipLine = title, line
	Perf.SetScript(frame, "OnEnter", Tip_OnEnter)
	Perf.SetScript(frame, "OnLeave", GameTooltip_Hide)
end

--------------------------------------------------------------------------------
-- the painted controls' states (the user, 2026-12-04: "you again improvised and created the buttons yourself instead
-- of having chatgpt make them for you to fit the theme, stop doing that"): every button, field and scroll groove is
-- painted on the page's picture; their states are ChatGPT's states picture (book_states.png, its note beside it),
-- each piece scaled to the painted control it lies on, in states.tga (512 x 128): a tab plate lit (picked, and fainter
-- under the pointer), the plate pressed, the brass scroll knob, the soft gold band of a list's picked line.
--   Book.Piece(parent, name[, layer, sub]) -> texture   a piece (lit, pressed, knob, band)
--   Book.Over(texture, rect[, rel])   a plate's piece over the painted plate at rect (picture px from rel's top
--                                     left, the book's by default), glow and all
--   Book.Button(parent, rect, label, onClick[, title, line, rel]) -> b   a painted plate made a button: its label
--                                     live text, lit under the pointer, pressed while held, faded when disabled;
--                                     b:SetPicked(on) keeps it lit (a tab's page shown); rect from rel's top left
--------------------------------------------------------------------------------

local STATES = MEDIA .. "Oldschool\\states.tga"
local STATES_W, STATES_H = 512, 128
local PIECE = { lit = { 0, 0, 165, 55 }, pressed = { 169, 0, 324, 42 }, knob = { 328, 0, 340, 44 },
	band = { 0, 64, 480, 104 } }
local PLATE_W, PLATE_H = 155, 42   -- the painted plate the lit and pressed pieces were scaled to
local HOVER_A, OFF_A = 0.6, 0.4

function Book.Piece(parent, name, layer, sub)
	local p = PIECE[name]
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetTexture(STATES)
	t:SetTexCoord(p[1] / STATES_W, p[3] / STATES_W, p[2] / STATES_H, p[4] / STATES_H)
	t.melloPiece = name
	return t
end

function Book.Over(t, rect, rel)
	local p = PIECE[t.melloPiece]
	local w = (p[3] - p[1]) * (rect[3] - rect[1]) / PLATE_W
	local h = (p[4] - p[2]) * (rect[4] - rect[2]) / PLATE_H
	local cx, cy = (rect[1] + rect[3]) / 2, (rect[2] + rect[4]) / 2
	Book.Rect(t, cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2, rel)
end

-- (2.1.116, the user on Dungeon Info's chips: "the raids and my items button seem to be stretched too much") a picture
-- laid in three slices at any width: its two ends at the picture's own aspect, a strip of its middle stretched between
-- them; one object answering Show / Hide / SetShown / SetAlpha / IsShown as a texture does
local Slices = {}
Slices.__index = Slices
function Slices:SetShown(on)
	self.shown = on and true or false
	for i = 1, #self do
		self[i]:SetShown(self.shown and not self[i].melloFlat)
	end
end
function Slices:Show()
	self:SetShown(true)
end
function Slices:Hide()
	self:SetShown(false)
end
function Slices:SetAlpha(a)
	for i = 1, #self do
		self[i]:SetAlpha(a)
	end
end
function Slices:IsShown()
	return self.shown ~= false
end
-- a piece laid: one with no width or no height kept hidden while it is (a texture given 0 takes its file's size and
-- smears its edge texels that far -- the Legacy road's lines, 2026-12-06, the user: "there are these lines at the
-- first and last reward"), the group's own show kept
function Slices:Lay(t, x0, y0, x1, y1, rel)
	Book.Rect(t, x0, y0, x1, y1, rel)
	t.melloFlat = x1 <= x0 or y1 <= y0
	t:SetShown(self.shown ~= false and not t.melloFlat)
end

-- tex the file (texW x texH), piece { x0, y0, x1, y1 } the picture in it, cap each end's width, mid { m0, m1 } the strip
-- of its middle stretched (nil: all between the ends), all in its px
function Book.Slices(parent, layer, sub, tex, texW, texH, piece, cap, mid)
	local g = setmetatable({ piece = piece, cap = cap }, Slices)
	local m0, m1 = mid and mid[1] or piece[1] + cap, mid and mid[2] or piece[3] - cap
	local u = { piece[1], piece[1] + cap, m0, m1, piece[3] - cap, piece[3] }
	for i = 1, 3 do
		local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
		t:SetTexture(tex)
		t:SetTexCoord(u[2 * i - 1] / texW, u[2 * i] / texW, piece[2] / texH, piece[4] / texH)
		g[i] = t
	end
	return g
end

-- laid at (x0, y0)-(x1, y1) (picture px from rel's top left): the picture's whole height there, its ends as wide as
-- that height makes them (at most half the width each)
function Book.LaySlices(g, x0, y0, x1, y1, rel)
	local p = g.piece
	local cw = math.min(g.cap * (y1 - y0) / (p[4] - p[2]), (x1 - x0) / 2)
	g:Lay(g[1], x0, y0, x0 + cw, y1, rel)
	g:Lay(g[2], x0 + cw, y0, x1 - cw, y1, rel)
	g:Lay(g[3], x1 - cw, y0, x1, y1, rel)
end

-- (2.1.116, the Legacy page: its challenge cards and the reward road) a picture laid in nine slices at any size: its
-- corners at one scale, its edges stretched along them, its middle both ways; cap = { left, top, right, bottom } in its
-- px (0 where a side has no edge: the road's sides, so it stretches only along its length; no piece made there, each
-- piece keeping its row and column). The same object as Book.Slices' (Show / Hide / SetShown / SetAlpha / IsShown)
function Book.Nine(parent, layer, sub, tex, texW, texH, piece, cap)
	local g = setmetatable({ piece = piece, cap = cap }, Slices)
	local u = { piece[1], piece[1] + cap[1], piece[3] - cap[3], piece[3] }
	local v = { piece[2], piece[2] + cap[2], piece[4] - cap[4], piece[4] }
	for row = 1, 3 do
		for col = 1, 3 do
			if u[col + 1] > u[col] and v[row + 1] > v[row] then
				local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
				t:SetTexture(tex)
				t:SetTexCoord(u[col] / texW, u[col + 1] / texW, v[row] / texH, v[row + 1] / texH)
				t.melloRow, t.melloCol = row, col
				g[#g + 1] = t
			end
		end
	end
	return g
end

-- laid at (x0, y0)-(x1, y1) (picture px from rel's top left), its corners and edges k picture px a texel (never more
-- than half the size each way)
function Book.LayNine(g, x0, y0, x1, y1, k, rel)
	local c = g.cap
	local l, r = math.min(c[1] * k, (x1 - x0) / 2), math.min(c[3] * k, (x1 - x0) / 2)
	local t, b = math.min(c[2] * k, (y1 - y0) / 2), math.min(c[4] * k, (y1 - y0) / 2)
	local xs, ys = { x0, x0 + l, x1 - r, x1 }, { y0, y0 + t, y1 - b, y1 }
	for i = 1, #g do
		local p = g[i]
		local row, col = p.melloRow, p.melloCol
		g:Lay(p, xs[col], ys[row], xs[col + 1], ys[row + 1], rel)
	end
end

local function ButtonLook(b)
	local on = b:IsEnabled() and true or false
	b.text:SetAlpha(on and 1 or OFF_A)
	b.down:SetShown(on and b.held or false)
	b.lit:SetShown(not (on and b.held) and (b.picked or (on and b.over)) or false)
	b.lit:SetAlpha(b.picked and 1 or HOVER_A)
end

local function Button_OnEnter(self)
	self.over = true
	ButtonLook(self)
	if self.tipTitle then
		Tip_OnEnter(self)
	end
end

local function Button_OnLeave(self)
	self.over, self.held = nil, nil
	ButtonLook(self)
	GameTooltip_Hide()
end

local function Button_OnMouseDown(self)
	if self:IsEnabled() then
		self.held = true
		ButtonLook(self)
	end
end

local function Button_OnMouseUp(self)
	self.held = nil
	ButtonLook(self)
end

local function Button_OnClick(self)
	MelloUI:PlayUISound("click")
	self.onClick(self)
end

local function Button_SetPicked(self, on)
	self.picked = on and true or nil
	ButtonLook(self)
end

function Book.Button(parent, rect, label, onClick, title, line, rel)
	local b = CreateFrame("Button", nil, parent)
	Book.Rect(b, rect[1], rect[2], rect[3], rect[4], rel)
	b.lit = Book.Piece(b, "lit", "ARTWORK", 1)
	Book.Over(b.lit, rect, rel)
	b.down = Book.Piece(b, "pressed", "ARTWORK", 2)
	Book.Over(b.down, rect, rel)
	b.text = Book.Text(b, "GameFontNormal", "plate")
	b.text:SetPoint("CENTER")
	b.text:SetWordWrap(false)
	b.text:SetText(Tr(label))
	Book.Fit(b.text, Book.U(rect[3] - rect[1] - 24))
	b.onClick, b.tipTitle, b.tipLine = onClick, title, line
	b.SetPicked = Button_SetPicked
	Perf.SetScript(b, "OnEnter", Button_OnEnter)
	Perf.SetScript(b, "OnLeave", Button_OnLeave)
	Perf.SetScript(b, "OnMouseDown", Button_OnMouseDown)
	Perf.SetScript(b, "OnMouseUp", Button_OnMouseUp)
	Perf.SetScript(b, "OnClick", Button_OnClick)
	Perf.SetScript(b, "OnEnable", ButtonLook)
	Perf.SetScript(b, "OnDisable", ButtonLook)
	ButtonLook(b)
	return b
end

-- a Book.Button wider or narrower than the painted plate (PLATE_W x PLATE_H): its lit and pressed pieces in three
-- slices instead, so their notched ends keep their shape (Dungeon Info's chips, feet and back plate)
local CAPS = { lit = 24, pressed = 18 }
function Book.SliceButton(b, rect, rel)
	local s = (rect[4] - rect[2]) / PLATE_H
	local cy = (rect[2] + rect[4]) / 2
	for key, name in pairs({ lit = "lit", down = "pressed" }) do
		local p = PIECE[name]
		b[key]:Hide()
		local g = Book.Slices(b, "ARTWORK", key == "lit" and 1 or 2, STATES, STATES_W, STATES_H, p, CAPS[name])
		local over, half = ((p[3] - p[1]) - PLATE_W) * s / 2, (p[4] - p[2]) * s / 2   -- (the lit piece's glow past the plate)
		Book.LaySlices(g, rect[1] - over, cy - half, rect[3] + over, cy + half, rel)
		b[key] = g
	end
	ButtonLook(b)
	return b
end

-- the search field on a page's painted search plate (the Spellbook's, the Talents'): rect the plate (picture px), the
-- magnifier at its left, `hint` while it is empty and not typed in; onSearch(box) a quarter second after the typing
-- stops, on Enter, and on Escape (the text cleared first)
local function Search_Now(box)
	box.soon = nil
	box.onSearch(box)
end

local function Search_OnTextChanged(self, user)
	self.hint:SetShown(self:GetText() == "" and not self:HasFocus())
	if user and not self.soon then
		self.soon = true
		C_Timer.After(0.25, self.later)
	end
end

local function Search_OnFocusGained(self)
	self.hint:Hide()
end

local function Search_OnFocusLost(self)
	self.hint:SetShown(self:GetText() == "")
end

local function Search_OnEnterPressed(self)
	self:ClearFocus()
	Search_Now(self)
end

local function Search_OnEscapePressed(self)
	self:SetText("")
	self:ClearFocus()
	Search_Now(self)
end

function Book.SearchBox(holder, r, hint, onSearch)
	local box = CreateFrame("EditBox", nil, holder)
	Book.Rect(box, r[1] + 46, r[2] + 4, r[3] - 22, r[4] - 4)
	box:SetFrameLevel(holder:GetFrameLevel() + 20)
	box:SetFontObject(W.FontObject("GameFontHighlight"))
	box:SetAutoFocus(false)
	box:SetMaxLetters(40)
	box.icon = holder:CreateTexture(nil, "OVERLAY")
	box.icon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
	local cy = (r[2] + r[4]) / 2
	Book.Rect(box.icon, r[1] + 20, cy - 10, r[1] + 40, cy + 10)
	box.icon:SetVertexColor(0.8, 0.8, 0.8)
	box.hint = W.Text(box, "GameFontHighlight")
	Book.Light(box.hint, "faint")
	box.hint:SetPoint("LEFT", 0, 0)
	box.hint:SetText(hint)
	box.onSearch = onSearch
	box.later = function()
		Search_Now(box)
	end
	Perf.SetScript(box, "OnTextChanged", Search_OnTextChanged)
	Perf.SetScript(box, "OnEditFocusGained", Search_OnFocusGained)
	Perf.SetScript(box, "OnEditFocusLost", Search_OnFocusLost)
	Perf.SetScript(box, "OnEnterPressed", Search_OnEnterPressed)
	Perf.SetScript(box, "OnEscapePressed", Search_OnEscapePressed)
	return box
end

-- a list's scroll knob in its painted groove (the brass knob as a slider's thumb), every list of the book's: the
-- caller lays it over the groove (Book.Rect), gives it its range (SetMinMaxValues, SetValue) and shows it only when the
-- list runs past its room; onValue(step) as the player drags it
function Book.ScrollBar(parent, onValue)
	local bar = CreateFrame("Slider", nil, parent)
	bar:SetOrientation("VERTICAL")
	bar:SetValueStep(1)
	bar:SetObeyStepOnDrag(true)
	local p = PIECE.knob
	local knob = Book.Piece(bar, "knob", "OVERLAY")
	knob:SetSize(Book.U(p[3] - p[1]), Book.U(p[4] - p[2]))
	bar:SetThumbTexture(knob)
	Perf.SetScript(bar, "OnValueChanged", function(_, v)
		onValue(math.floor(v + 0.5))
	end)
	return bar
end

--------------------------------------------------------------------------------
-- the bookmarks along the top and the ribbons down the side (the painting's order: the concept's, see the plan)
--------------------------------------------------------------------------------

-- key, picture px x0, x1 (top 10, bottom 128; the picked one 2 .. 133; the name strip's middle at 95), the game's name
-- (its global, then its English), the game's micro button for the door, a short name for a strip too narrow for it
local TABS = {
	{ "character", 80, 218, "CHARACTER_BUTTON", "Character" },
	{ "spellbook", 230, 365, "SPELLBOOK", "Spellbook", "SpellbookMicroButton" },
	{ "talents", 375, 505, "TALENTS", "Talents", "TalentMicroButton" },
	{ "professions", 515, 648, "PROFESSIONS_BUTTON", "Professions", "ProfessionMicroButton" },
	{ "questlog", 657, 792, "QUESTLOG_BUTTON", "Quest Log", "QuestLogMicroButton" },
	{ "legacy", 800, 930, "LEGACY_BUTTON", "Legacy", "LegacyMicroButton" },
	{ "guild", 940, 1070, "GUILD", "Guild", "GuildMicroButton" },
	{ "groupfinder", 1078, 1210, nil, "Group Finder", "LFDMicroButton" },
	{ "collections", 1218, 1350, "COLLECTIONS", "Collections", "CollectionsMicroButton", "Collections" },
}
-- key, picture px top, bottom, the name strip's middle (x 1335 .. 1462), the game's name (global, English), a short name
local RIBBONS = {
	{ "character", 228, 338, 308, "CHARACTER", "Character" },
	{ "reputation", 340, 430, 414, "REPUTATION", "Reputation" },
	{ "skills", 442, 530, 517, "SKILLS", "Skills" },
	{ "pvp", 545, 632, 619, "PVP", "PvP", "PvP" },
	{ "currency", 650, 737, 722, "CURRENCY", "Currency" },
	{ "statistics", 752, 840, 824, "STATISTICS", "Statistics" },
}
-- (2.1.116, the page turn: BookTurn.lua) the bookmarks' order (the windows) and the ribbons' (the Character window's
-- pages): which way a page turns and how many leaves
Book.TAB_AT, Book.TAB_LIST, Book.RIBBON_AT = {}, {}, {}
for i, t in ipairs(TABS) do
	Book.TAB_AT[t[1]], Book.TAB_LIST[i] = i, t[1]
end
for i, r in ipairs(RIBBONS) do
	Book.RIBBON_AT[r[1]] = i
end

local function Name(global, fallback)
	local v = global and rawget(_G, global)
	return type(v) == "string" and v ~= "" and v or Tr(fallback)
end

local NOT_YET = "Opens the game's window for this page: the book's own comes later. Not in a fight."

-- a page the book has not got yet: the game's window by its micro button (a secure click), the book closed. The
-- game's Character window it opens stays the game's (Book.dooring: GameOpened leaves it be while the click runs)
local function Door_PreClick()
	Book.dooring = true
end

local function Door_PostClick()
	Book.dooring = nil
	Book.Hide()
end

local function GameDoor(b, buttonName)
	b:SetAttribute("type", "click")
	b:SetAttribute("clickbutton", rawget(_G, buttonName))
	b:SetScript("PreClick", Door_PreClick)
	b:SetScript("PostClick", Door_PostClick)
end

-- the ribbons' names: the picked page's in the picked colour (the lit ribbon is painted on each page's picture); the
-- bookmarks' names: the shown window's (its bookmark lit on the picture)
local ribbons, marks = {}, {}
-- (2.1.116, the Legacy window: page.deadMark) a window whose doors the game keeps shut for now: its bookmark's name
-- greyed, the game's words why in its tooltip, its click nothing (its secure cover's too: its "dead", as the keys')
local deadMarks = {}
local function DrawDeadMarks()
	for _, m in pairs(deadMarks) do
		local dead = m.page.KeyDead() == true
		m.strip:SetAlpha(dead and 0.5 or 1)
		local line = dead and m.page.DeadTip and m.page.DeadTip() or nil
		for _, b in ipairs(m.buttons) do
			b.tipLine, b.tipColour = line, line and "RED_FONT_COLOR" or nil
		end
	end
end
-- (the pad's LB / RB, BookPad.lua) the Character window's built ribbons top to bottom: { key, button }
local ribbonList = {}
function Book.Ribbons(win)
	if (win or "character") == "character" then
		return ribbonList
	end
	return nil
end
local function PickRibbons()
	local picked = Book.page and Book.page.key
	for key, strip in pairs(ribbons) do
		Book.Light(strip, key == picked and "lit" or "plate")
	end
	local win = Book.page and Book.page.window or "character"
	for key, strip in pairs(marks) do
		Book.Light(strip, key == win and "lit" or "plate")
	end
	DrawDeadMarks()
end

-- a built page's ribbon clicked by plain code (no secure cover over it: the fight's first open): the page turned
function Book.Turn(key)
	if Book.frame and Book.frame:IsShown() and not (Book.page and Book.page.key == key) then
		if not Book.SetPage(key) then
			MelloUI:PlayUISound("page")   -- (no leaf turned, with its own sound: the plain click, as before)
		end
	end
end

-- a window's bookmark clicked by plain code: its page last shown (its first)
function Book.OpenWindow(win)
	Book.Turn(Book.last[win] or Book.WINDOWS[win])
end

local function Strip(parent, text, x, y, width, picked, short)
	local fs = W.Text(parent, "GameFontNormalSmall")
	Book.Light(fs, picked and "lit" or "plate")
	fs:SetPoint("CENTER", Book.frame, "TOPLEFT", x * K, -y * K)
	fs:SetWidth(width * K)
	fs:SetWordWrap(false)
	fs:SetJustifyH("CENTER")
	fs:SetText(text)
	Book.Fit(fs, width * K, short and Tr(short))
	return fs
end

local function Marker(parent, x0, y0, x1, y1, title, line)
	local b = CreateFrame("Button", nil, parent)
	Book.Rect(b, x0, y0, x1, y1)
	b:SetFrameLevel(parent:GetFrameLevel() + 20)
	Book.Tip(b, title, line)
	return b
end

-- the windows' own holders on the book (a window's ribbons on it: shown with its pages)
local winFrames = {}
local function WindowFrame(f, win)
	local w = winFrames[win]
	if not w then
		w = CreateFrame("Frame", nil, f)
		w:SetAllPoints(f)
		winFrames[win] = w
	end
	return w
end
Book.WindowFrame = function(win)
	return Book.frame and WindowFrame(Book.frame, win)
end

local function BuildMarkers(f)
	for _, t in ipairs(TABS) do
		local key = t[1]
		local name = Name(t[4], t[5])
		-- (a window of the book's: the bookmark turns to it, its page last shown; in a fight too, by its secure
		-- cover. The bookmark of the shown window is lit on the picture: every bookmark's place the resting one's)
		local window = Book.WINDOWS[key] and Book.Pages[Book.WINDOWS[key]] and key
		local b = Marker(f, t[2], 10, t[3], 128, name, not window and Tr(NOT_YET) or nil)
		local strip = Strip(b, name, (t[2] + t[3]) / 2, 95, t[3] - t[2] - 26, false, t[7])
		if window then
			marks[key] = strip
			local page = Book.Pages[Book.WINDOWS[window]]
			local m = page.deadMark and page.KeyDead and { page = page, strip = strip, buttons = { b } } or nil
			deadMarks[key] = m
			b:SetScript("OnClick", function()
				if not (m and page.KeyDead()) then
					Book.OpenWindow(window)
				end
			end)
			Book.Secure(b, function(s)
				s:RegisterForClicks("LeftButtonUp")
				Book.Fight.Clicker(s, Book.WINDOWS[window], true, { window = window })
				Book.Tip(s, name)
				if m then
					s.dead = page.KeyDead
					m.buttons[#m.buttons + 1] = s
					DrawDeadMarks()
				end
			end, { fight = true, template = "SecureHandlerClickTemplate" })
		elseif t[6] and rawget(_G, t[6]) then
			local door = t[6]
			Book.Secure(b, function(s)
				GameDoor(s, door)
				Book.Tip(s, name, Tr(NOT_YET))
			end)
		end
	end
	local charRibbons = WindowFrame(f, "character")
	for _, r in ipairs(RIBBONS) do
		local key = r[1]
		local name = Name(r[5], r[6])
		local built = Book.Pages[key] ~= nil
		local b = Marker(charRibbons, 1335, r[2], 1462, r[3], name, not built and Tr(NOT_YET) or nil)
		ribbons[key] = Strip(b, name, 1398, r[4], 112, false, r[7])
		if built then
			ribbonList[#ribbonList + 1] = { key = key, button = b }
			-- (a page of the book's: its secure cover turns to it, in a fight too, the page's own covers with it --
			-- BookFight.lua; the plain button only while no cover is laid)
			b:SetScript("OnClick", function()
				Book.Turn(key)
			end)
			Book.Secure(b, function(s)
				s:RegisterForClicks("LeftButtonUp")
				Book.Fight.Clicker(s, key, true)
				Book.Tip(s, name)
			end, { fight = true, template = "SecureHandlerClickTemplate", window = "character" })
		elseif rawget(_G, "CharacterMicroButton") then
			Book.Secure(b, function(s)
				GameDoor(s, "CharacterMicroButton")
				Book.Tip(s, name, Tr(NOT_YET))
			end, { window = "character" })
		end
	end
	PickRibbons()
	-- the painted close button
	local close = CreateFrame("Button", nil, f)
	Book.Rect(close, 1286, 132, 1340, 186)
	close:SetFrameLevel(f:GetFrameLevel() + 20)
	close:SetScript("OnClick", function()
		Book.Hide()
	end)
	close.melloClose = true   -- (the pad's B: no stop, the B coin under it -- MelloUI.Gamepad)
	Book.close = close
	Book.Tip(close, Name("CLOSE", "Close"))
	local hl = close:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
	hl:SetBlendMode("ADD")
	-- (its secure cover: the toggle, in a fight too, with the slots' covers)
	Book.Secure(close, function(s)
		s:RegisterForClicks("LeftButtonUp")
		Book.Fight.Clicker(s)
		Book.Tip(s, Name("CLOSE", "Close"))
		s:HookScript("OnEnter", function()
			close:LockHighlight()
		end)
		s:HookScript("OnLeave", function()
			close:UnlockHighlight()
		end)
	end, { fight = true, template = "SecureHandlerClickTemplate" })
end

--------------------------------------------------------------------------------
-- the window: made on its first open
--------------------------------------------------------------------------------

local events
local pending = {}

local function Flush()
	local page = Book.page
	if not (page and Book.frame and Book.frame:IsShown()) then
		wipe(pending)
		return
	end
	if next(pending) then
		page.Refresh(pending)
		wipe(pending)
	end
end

local function OnEvent(_, event, ...)
	if event == "GLOBAL_MOUSE_DOWN" then
		Book.Pressed()
		return
	end
	local page = Book.page
	if not page then
		return
	end
	local a, b, c = page.Wants(event, ...)
	if a then
		pending[a] = true
		if b then pending[b] = true end
		if c then pending[c] = true end
		MelloUI.Schedule:NextFrame("MelloUI_Book", Flush)
	end
end

-- the character's name on the crimson banner, on every page (the game's window has it as its title on each tab:
-- UnitPVPName, its PvP rank or title with it); each page asks for it as it shows and on the name's events
local NAME = { 400, 150, 970, 206 }
local nameText

function Book.UpdateName()
	if not nameText then
		return
	end
	local ok, name = pcall(UnitPVPName, "player")
	if not ok or name == nil then
		name = UnitName("player")
	end
	nameText:SetText(name)   -- (SetText takes a secret as it is)
end

local function BuildName(f)
	nameText = Book.Text(f, "GameFontNormalLarge", "title")
	Book.Rect(nameText, NAME[1], NAME[2], NAME[3], NAME[4])
	nameText:SetJustifyH("CENTER")
	nameText:SetJustifyV("MIDDLE")
end

-- a page's events heard (while it shows) or not
local function Listen(page, on)
	wipe(pending)
	for _, e in ipairs(page.EVENTS) do
		if on then
			pcall(events.RegisterEvent, events, e)
		else
			pcall(events.UnregisterEvent, events, e)
		end
	end
end

local function Book_OnShow()
	local page = Book.page
	Listen(page, true)
	pcall(events.RegisterEvent, events, "GLOBAL_MOUSE_DOWN")   -- (a click on it brings it in front: Book.Pressed)
	page.OnShow()
	Book.Fight.Shown(true)
	Book.Raise()
	Book.LaySecure()
end

-- (closed: the secure holder hides its covers with it; they stay laid for its next open, a fight's too)
-- (2.1.116; check_panels' new-ticker: one ticker for the book) the book's clock: fn() every second for each key set,
-- the ticker only while one is; a page sets its own as it shows and takes it away as it hides (the PvP page's season,
-- the Quest Log's time left). Book.Clock(key, nil) takes it away (the last one stops the ticker at once)
local clocks, clock = {}, nil
local function Clock_Tick()
	for _, fn in pairs(clocks) do
		fn()
	end
end

function Book.Clock(key, fn)
	clocks[key] = fn
	if fn and not clock and C_Timer and C_Timer.NewTicker then
		clock = C_Timer.NewTicker(1, Clock_Tick)
	elseif clock and next(clocks) == nil then
		clock:Cancel()
		clock = nil
	end
end

local function Book_OnHide()
	events:UnregisterAllEvents()
	wipe(pending)
	Book.Fight.Shown(false)
	local page = Book.page
	if page and page.OnHide then
		page.OnHide()
	end
end

-- a page's own holder on the book (its parts hidden with it while another page shows), the page built on it the
-- first time it shows
local function PageFrame(page)
	if not page.frame then
		local holder = CreateFrame("Frame", nil, Book.frame)
		holder:SetAllPoints(Book.frame)
		holder:SetFrameLevel(Book.frame:GetFrameLevel() + 1)
		page.frame = holder
		page.Build(holder)
	end
	return page.frame
end

-- the page's window: its ribbons shown (the other windows' hidden), the page kept as that window's last; the banner's
-- name hidden on a page with a title of its own (the Spellbook's)
local function WindowFollow(page)
	local win = page.window or "character"
	for w, frame in pairs(winFrames) do
		frame:SetShown(w == win)
	end
	Book.last[win] = page.key
	if nameText then
		nameText:SetShown(not page.ownTitle)
	end
end

-- (2.1.116, the page turn: BookTurn.lua) the painting laid, the one before it kept with the moment it changed, so a
-- turn this frame starts from the old picture
function Book.PaintArt(art)
	if Book.art ~= art then
		Book.artBefore, Book.artAt, Book.art = Book.art, GetTime(), art
	end
	Book.shell:SetPainting(Painting(art))
end

-- the book turned to a page: the one shown put away (its events, its OnHide), the new one built if need be, its
-- painting, the ribbons' names, its events and OnShow while the book is open; its secure parts follow (out of a
-- fight; in one the secure cover or key that turned it already did: BookFight.lua). Open: the leaf turns over it
-- (BookTurn.lua; the old page's frame held above it while its words fade) -> true when it did, with its sound
function Book.SetPage(key)
	local page, f = Book.Pages[key], Book.frame
	if not (page and f) or (Book.page == page and page.frame) then
		return false
	end
	local old, open = Book.page, f:IsShown()
	local Leaf = Book.Leaf
	if Leaf then
		Leaf.Land()   -- (a turn under way landed first)
	end
	local turn = open and old and old ~= page and Leaf and Leaf.Wanted() or false
	if old and old ~= page then
		if open then
			Listen(old, false)
		end
		if old.frame and not (turn and Leaf.Hold(old.frame)) then
			old.frame:Hide()
		end
		if open and old.OnHide then
			old.OnHide()
		end
	end
	Book.page = page
	PageFrame(page):Show()
	Book.PaintArt(page.art)
	PickRibbons()
	WindowFollow(page)
	if open then
		Listen(page, true)
		page.OnShow()
	end
	Book.Fight.Page(key)
	if open then
		Book.LaySecure()
	end
	return turn and Leaf.Page(old, page) or false
end

-- (2.1.116) a ribbon's view or a page of a list turned inside the shown page: the leaf turns the way the views' order
-- says (a list of keys, or numbers: BookTurn.lua's Leaf.Direction) -> true; TurnView plays the plain click when none
-- does, TurnLeaf leaves the sound to its caller (the Toy Box keeps the game's own)
function Book.TurnLeaf(page, was, now, order)
	local Leaf = Book.Leaf
	return Leaf and Leaf.View(page, Leaf.Direction(was, now, order)) or false
end

function Book.TurnView(page, was, now, order)
	if not Book.TurnLeaf(page, was, now, order) then
		MelloUI:PlayUISound("page")
	end
end

-- (2.1.116) the shown page's painting laid again: a page whose view changes its picture (the Professions window's
-- Overview and recipes: page.art set first)
function Book.Repaint()
	if Book.frame and Book.page then
		Book.PaintArt(Book.page.art)
	end
end

function Book.Build(key)
	if Book.frame then
		return Book.frame
	end
	Book.page = Book.Pages[key or "character"] or Book.Pages.character
	local f = CreateFrame("Frame", "MelloUIBookFrame", UIParent)
	f:SetSize(PIC_W * K, PIC_H * K)
	-- (the game's Character window's strata, so a window the game opens over it -- the trade window, the bags, a
	-- vendor -- comes in front as over the game's; not toplevel, which the game would raise in a fight too, over the
	-- covers a fight keeps where they were laid: raised by Book.Raise instead, out of a fight, as it opens and when
	-- clicked; its layers flattened as a toplevel window's are)
	f:SetFrameStrata("MEDIUM")
	f:SetFlattensRenderLayers(true)
	f:EnableMouse(true)
	f:Hide()
	Book.frame = f
	Book.art = Book.page.art
	Book.shell = Kit:OwnWindow(f, { area = "copy", painting = Painting(Book.page.art), bare = true, escape = true, fit = true,
		sounds = true, mover = { key = "MelloUIBook", label = Name("CHARACTER_BUTTON", "Character"), plainDrag = "always",
		locked = function()
			return Book.Fight.Locked()   -- (not dragged in a fight while its covers are up)
		end,
		default = function(frame)
			MelloUI:PlayPoint(frame, "CENTER")
		end } })
	-- (the pad's own say for the book: BookPad.lua)
	if Book.Pad and Book.Pad.Window then
		Book.Pad.Window(f)
	end
	BuildMarkers(f)
	BuildName(f)
	events = CreateFrame("Frame")
	Perf.SetScript(events, "OnEvent", OnEvent)
	PageFrame(Book.page)
	WindowFollow(Book.page)
	Book.Fight.Page(Book.page.key)
	Perf.HookScript(f, "OnShow", Book_OnShow)
	Perf.HookScript(f, "OnHide", Book_OnHide)
	-- (moved or scaled: the secure buttons laid again where it is now, put away while it is closed; they draw nothing,
	-- and while it is dragged the mouse is held, so they need no hiding meanwhile)
	Perf.HookScript(f, "OnSizeChanged", Book.LaySecure)
	hooksecurefunc(f, "StopMovingOrSizing", Book.LaySecure)
	MelloUI:On("scale", Book.LaySecure, "MelloUI_Book")
	return f
end

-- (BookFight.lua, as a fight starts: the last moment before its lock) the book made if it never opened this session,
-- closed, with every page whose covers stay up in a fight (Page.fightCovers: the Character page's slots), so a book
-- first opened in that fight, or turned there from another page, has them: what acts in a fight is made before it
-- (EllesmereUI's own spellbook; memory ellesmereui-secure-buttons). Only while it stands in for the game's window.
function Book.Prepare()
	if InCombatLockdown() or not Book.standing then
		return false
	end
	Book.Build()
	for _, page in pairs(Book.Pages) do
		if page.fightCovers and not page.frame then
			PageFrame(page):SetShown(page == Book.page)
		end
	end
	return true
end

--------------------------------------------------------------------------------
-- when the book stands in for the game's window: the module on, the Oldschool look on MelloUI's own windows, the
-- game's Character window allowed (its game rule)
--------------------------------------------------------------------------------

local M
-- (the game's Character keys and any the player gave the book's own binding: the secure toggle, so the book opens and
-- closes in a fight with its covers)
local keys = MelloUI.Keys.New({ { "TOGGLECHARACTER0", Book.TOGGLE },
	{ "TOGGLECHARACTER2", "CLICK " .. Book.TOGGLES.reputation .. ":LeftButton" },
	{ "TOGGLECHARACTER4", "CLICK " .. Book.TOGGLES.pvp .. ":LeftButton" },
	{ "TOGGLECURRENCY", "CLICK " .. Book.TOGGLES.currency .. ":LeftButton" }, { "MELLOUI_BOOK_CHARACTER", Book.TOGGLE },
	{ "TOGGLESPELLBOOK", "CLICK " .. Book.TOGGLES.spellbook .. ":LeftButton" },
	{ "TOGGLEPETBOOK", "CLICK " .. Book.TOGGLES["spellbook:pet"] .. ":LeftButton" },
	{ "TOGGLETALENTS", "CLICK " .. Book.TOGGLES.talents .. ":LeftButton" },
	{ "TOGGLEPROFESSIONBOOK", "CLICK " .. Book.TOGGLES.professions .. ":LeftButton" },
	{ "TOGGLEGUILDTAB", "CLICK " .. Book.TOGGLES.guild .. ":LeftButton" },
	{ "TOGGLEGROUPFINDER", "CLICK " .. Book.TOGGLES["groupfinder:listing"] .. ":LeftButton" },
	{ "TOGGLEWHOTAB", "CLICK " .. Book.TOGGLES["groupfinder:who"] .. ":LeftButton" },
	{ "TOGGLECOLLECTIONS", "CLICK " .. Book.TOGGLES.collections .. ":LeftButton" },
	{ "TOGGLECOLLECTIONSMOUNTJOURNAL", "CLICK " .. Book.TOGGLES["collections:mounts"] .. ":LeftButton" },
	{ "TOGGLECOLLECTIONSPETJOURNAL", "CLICK " .. Book.TOGGLES["collections:pets"] .. ":LeftButton" },
	{ "TOGGLECOLLECTIONSTOYBOX", "CLICK " .. Book.TOGGLES["collections:toys"] .. ":LeftButton" },
	{ "TOGGLECOLLECTIONSWARDROBE", "CLICK " .. Book.TOGGLES["collections:appearances"] .. ":LeftButton" },
	-- (L: claimed from MelloUI's map, which holds it while it is on, for as long as the book stands in; M stays the
	-- map's -- decided 2026-12-04, docs/plans/universal-book.md)
	{ "TOGGLEQUESTLOG", "CLICK " .. Book.TOGGLES.questlog .. ":LeftButton", true },
	{ "TOGGLELEGACYSYSTEM", "CLICK " .. Book.TOGGLES.legacy .. ":LeftButton" } })
Book.keys = keys
local cover

function Book.Active()
	if not Book.on then
		return false
	end
	if not Kit:IsOn("copy") then
		return false
	end
	local rules = rawget(_G, "C_GameRules")
	local rule = rules and rules.IsGameRuleActive and Enum and Enum.GameRule and Enum.GameRule.CharacterPanelDisabled
	if rule then
		local ok, off = pcall(rules.IsGameRuleActive, rule)
		if ok and off == true then
			return false
		end
	end
	return true
end

-- key: the page to open on (nil: the one it shows)
function Book.Show(key)
	if not Book.Active() then
		return
	end
	local f = Book.frame or Book.Build(key)
	local turned = false
	if key then
		turned = Book.SetPage(key)
	end
	f:Show()
	return turned
end

function Book.Hide()
	if Book.frame then
		if Book.Fight and Book.Fight.Hold() then
			return   -- (in a fight with its covers up: as it ends; the toggle closes it now)
		end
		Book.frame:Hide()
	end
end

-- as the game's ToggleCharacter(tab): open on that page; open on it already, closed; open on another, turned to it
function Book.Toggle(key)
	key = type(key) == "string" and key or "character"
	local f = Book.frame
	if not (f and f:IsShown()) then
		Book.Show(key)
	elseif Book.page and Book.page.key == key then
		Book.Hide()
	else
		Book.SetPage(key)
	end
end

local function MicroClick()
	Book.Toggle("character")
end

-- a micro button's tooltip as the game's (its name and key)
local function MicroTip(self, text, action)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local fn = rawget(_G, "MicroButtonTooltipText")
	if type(fn) == "function" then
		local ok, s = pcall(fn, text, action)
		if ok and type(s) == "string" then
			text = s
		end
	end
	GameTooltip:SetText(text)
	GameTooltip:Show()
end

local function CoverTip(self)
	MicroTip(self, Name("CHARACTER_BUTTON", "Character Info"), "TOGGLECHARACTER0")
end

-- (2.1.116) the Spellbook micro button: the book's Spellbook window
local function SpellMicroClick()
	Book.Toggle("spellbook")
end

local function SpellCoverTip(self)
	MicroTip(self, Name("SPELLBOOK_BUTTON", "Spellbook"), "TOGGLESPELLBOOK")
end
local spellCover

-- (2.1.116) the Talents micro button: the book's Talents window; before the first talent point the game's button is
-- disabled and its click does nothing (its tooltip says when talents come), so does the cover's
local function TalentMicroClick()
	local page = Book.Pages.talents
	if page and page.KeyDead and page.KeyDead() then
		return
	end
	Book.Toggle("talents")
end

local function TalentCoverTip(self)
	local button = rawget(_G, "TalentMicroButton")
	local page = Book.Pages.talents
	if button and button.disabledTooltip and page and page.KeyDead and page.KeyDead() then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(Name("TALENTS_BUTTON", "Talents"))
		Book.TipLine(button.disabledTooltip, "RED_FONT_COLOR")
		GameTooltip:Show()
		return
	end
	MicroTip(self, Name("TALENTS_BUTTON", "Talents"), "TOGGLETALENTS")
end
local talentCover

-- (2.1.116) the Professions micro button: the book's Professions window (its Overview, or the open profession's
-- recipes); while the game's rule shuts the window the click does nothing, as the game's disabled button
local function ProfessionMicroClick()
	local page = Book.Pages.professions
	if page and page.KeyDead and page.KeyDead() then
		return
	end
	Book.Toggle("professions")
end

local function ProfessionCoverTip(self)
	MicroTip(self, Name("PROFESSIONS_BUTTON", "Professions"), "TOGGLEPROFESSIONBOOK")
end
local professionCover

-- (2.1.116) the Quest Log micro button: the book's Quest Log; while the game's rules shut the log (the world map or
-- the button disabled) the click does nothing, as the game's
local function QuestMicroClick()
	local page = Book.Pages.questlog
	if page and page.KeyDead and page.KeyDead() then
		return
	end
	Book.Toggle("questlog")
end

local function QuestCoverTip(self)
	local button = rawget(_G, "QuestLogMicroButton")
	local page = Book.Pages.questlog
	if button and button.disabledTooltip and page and page.KeyDead and page.KeyDead() then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(Name("QUESTLOG_BUTTON", "Quest Log"))
		Book.TipLine(button.disabledTooltip, "RED_FONT_COLOR")
		GameTooltip:Show()
		return
	end
	MicroTip(self, Name("QUESTLOG_BUTTON", "Quest Log"), "TOGGLEQUESTLOG")
end
local questCover

-- (2.1.116) the Legacy micro button: the book's Legacy window (nothing while Legacy is locked, as the game's disabled
-- button; its tooltip the game's words why: BookLegacy.lua)
local function LegacyMicroClick()
	local page = Book.Pages.legacy
	if page and page.MicroClick then
		page.MicroClick()
	end
end

local function LegacyCoverTip(self)
	local page = Book.Pages.legacy
	if page and page.CoverTip then
		page.CoverTip(self)
	end
end
local legacyCover

-- (2.1.116) the Guild micro button: the book's Guild window; where the game's button is disabled (Battle.net away, the
-- clubs restricted, a trial account) or its window would not open, the click does nothing and the tooltip says why
local function GuildMicroClick()
	local page = Book.Pages.guild
	if page and page.KeyDead and page.KeyDead() then
		-- (the clubs off altogether: the game's own button opens its Guild Finder there; so does this one)
		local club, toggle = rawget(_G, "C_Club"), rawget(_G, "ToggleGuildFrame")
		if club and club.IsEnabled and club.IsEnabled() == false and type(toggle) == "function"
			and not InCombatLockdown() then
			Book.dooring = true   -- (its window opened by this door: not turned back into the book, BookGuild.lua)
			pcall(toggle)
			Book.dooring = nil
		end
		return
	end
	Book.Toggle("guild")
end

local function GuildCoverTip(self)
	local button = rawget(_G, "GuildMicroButton")
	local page = Book.Pages.guild
	if button and button.disabledTooltip and page and page.KeyDead and page.KeyDead() then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(Name("GUILD_AND_COMMUNITIES", "Guild & Communities"))
		Book.TipLine(button.disabledTooltip, "RED_FONT_COLOR")
		GameTooltip:Show()
		return
	end
	MicroTip(self, Name("GUILD_AND_COMMUNITIES", "Guild & Communities"), "TOGGLEGUILDTAB")
end
local guildCover

-- (2.1.116) the Group Finder micro button: the book's Group Finder window on the ribbon shown last; where the game's
-- button is off (another Group Finder style, the premade groups not usable, a Neutral character) nothing, the tooltip
-- the game's reason
local function GroupFinderMicroClick()
	local page = Book.Pages.groupfinder
	if page and page.KeyDead and page.KeyDead() then
		return
	end
	Book.Toggle("groupfinder")
end

local function GroupFinderCoverTip(self)
	local button = rawget(_G, "LFDMicroButton")
	local page = Book.Pages.groupfinder
	if button and button.disabledTooltip and page and page.KeyDead and page.KeyDead() then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(Name("DUNGEONS_BUTTON", "Group Finder"))
		Book.TipLine(button.disabledTooltip, "RED_FONT_COLOR")
		GameTooltip:Show()
		return
	end
	MicroTip(self, Name("DUNGEONS_BUTTON", "Group Finder"), "TOGGLEGROUPFINDER")
end
local groupFinderCover

-- (2.1.116) the Collections micro button: the book's Collections window on the ribbon shown last; where the game's
-- button is off (the game rule, nothing collected with "only show collected items") nothing, the tooltip the game's
-- reason
local function CollectionsMicroClick()
	local page = Book.Pages.collections
	if page and page.KeyDead and page.KeyDead() then
		return
	end
	Book.Toggle("collections")
end

local function CollectionsCoverTip(self)
	local page = Book.Pages.collections
	if page and page.KeyDead and page.KeyDead() then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(Name("COLLECTIONS", "Account Collections"))
		Book.TipLine(Name("COLLECTIONS_JOUNRAL_DISABLED_TOOLTIP", "You have not collected anything yet."),
			"RED_FONT_COLOR")
		GameTooltip:Show()
		return
	end
	MicroTip(self, Name("COLLECTIONS", "Account Collections"), "TOGGLECOLLECTIONS")
end
local collectionsCover

-- the keys and the micro button's cover follow whether the book stands in now
function Book.Follow()
	local on = Book.Active()
	-- (the toggle the keys click: made out of a fight, else as it ends; one that could not be made leaves the keys and
	-- the button to the game's own window)
	if on and not Book.Fight.Ready() and Book.Fight.broken then
		on = false
	end
	Book.standing = on
	keys:Take(on)
	local button = rawget(_G, "CharacterMicroButton")
	if on and button and not cover then
		cover = MelloUI.Keys.Cover(button, { onClick = MicroClick, onEnter = CoverTip })
		Book.Fight.Micro(cover, CoverTip)   -- (in a fight a secure cover over it: BookFight.lua)
	end
	if cover then
		cover:SetShown(on)
	end
	local spellButton = rawget(_G, "SpellbookMicroButton")
	if on and spellButton and Book.Pages.spellbook and not spellCover then
		spellCover = MelloUI.Keys.Cover(spellButton, { onClick = SpellMicroClick, onEnter = SpellCoverTip })
		Book.Fight.Micro(spellCover, SpellCoverTip, "spellbook")
	end
	if spellCover then
		spellCover:SetShown(on)
	end
	local talentButton = rawget(_G, "TalentMicroButton")
	if on and talentButton and Book.Pages.talents and not talentCover then
		talentCover = MelloUI.Keys.Cover(talentButton, { onClick = TalentMicroClick, onEnter = TalentCoverTip })
		Book.Fight.Micro(talentCover, TalentCoverTip, "talents")
	end
	if talentCover then
		talentCover:SetShown(on)
	end
	local professionButton = rawget(_G, "ProfessionMicroButton")
	if on and professionButton and Book.Pages.professions and not professionCover then
		professionCover = MelloUI.Keys.Cover(professionButton, { onClick = ProfessionMicroClick,
			onEnter = ProfessionCoverTip })
		Book.Fight.Micro(professionCover, ProfessionCoverTip, "professions")
	end
	if professionCover then
		professionCover:SetShown(on)
	end
	local questButton = rawget(_G, "QuestLogMicroButton")
	if on and questButton and Book.Pages.questlog and not questCover then
		questCover = MelloUI.Keys.Cover(questButton, { onClick = QuestMicroClick, onEnter = QuestCoverTip })
		Book.Fight.Micro(questCover, QuestCoverTip, "questlog")
	end
	if questCover then
		questCover:SetShown(on)
	end
	local legacyButton = rawget(_G, "LegacyMicroButton")
	if on and legacyButton and Book.Pages.legacy and not legacyCover then
		legacyCover = MelloUI.Keys.Cover(legacyButton, { onClick = LegacyMicroClick, onEnter = LegacyCoverTip })
		Book.Fight.Micro(legacyCover, LegacyCoverTip, "legacy")
	end
	if legacyCover then
		legacyCover:SetShown(on)
	end
	local guildButton = rawget(_G, "GuildMicroButton")
	if on and guildButton and Book.Pages.guild and not guildCover then
		guildCover = MelloUI.Keys.Cover(guildButton, { onClick = GuildMicroClick, onEnter = GuildCoverTip })
		Book.Fight.Micro(guildCover, GuildCoverTip, "guild")
	end
	if guildCover then
		guildCover:SetShown(on)
	end
	local lfdButton = rawget(_G, "LFDMicroButton")
	if on and lfdButton and Book.Pages.groupfinder and not groupFinderCover then
		groupFinderCover = MelloUI.Keys.Cover(lfdButton, { onClick = GroupFinderMicroClick, onEnter = GroupFinderCoverTip })
		Book.Fight.Micro(groupFinderCover, GroupFinderCoverTip, "groupfinder")
	end
	if groupFinderCover then
		groupFinderCover:SetShown(on)
	end
	local collectionsButton = rawget(_G, "CollectionsMicroButton")
	if on and collectionsButton and Book.Pages.collections and not collectionsCover then
		collectionsCover = MelloUI.Keys.Cover(collectionsButton, { onClick = CollectionsMicroClick,
			onEnter = CollectionsCoverTip })
		Book.Fight.Micro(collectionsCover, CollectionsCoverTip, "collections")
	end
	if collectionsCover then
		collectionsCover:SetShown(on)
	end
	if not on then
		Book.Hide()
	end
	-- (the Gamepad UI: the book over the game's window, or not, as it now stands in: BookPad.lua)
	if Book.Pad and Book.Pad.Refresh then
		Book.Pad.Refresh()
	end
end

-- the game's own code opening its Character window on a tab the book has a page for (whatever tab it was asked for:
-- the game's window shown with that tab is what counts): an enchant, a stone or a kit waiting for its item (the game's
-- ENCHANT_SPELL_SELECTED: ShowCharacterFrameIfMatchesContext, Camelot/CharacterFrame.lua), a reputation link, another
-- addon's ToggleCharacter. The book in its place, out of a fight: the game's window closed through the game's own
-- HideUIPanel (its secure panel delegate), the book opened on that page or turned to it and brought in front. In a
-- fight the game's window stays (an addon may not close it then); while the book does not stand in (Book.standing),
-- the game's window is the one; a ribbon's door opening the game's window for a page the book has not got leaves it.
local GAME_TABS = { { "PaperDollFrame", "character" }, { "ReputationFrame", "reputation" }, { "SkillsFrame", "skills" },
	{ "PVPRankFrame", "pvp" }, { "TokenFrame", "currency" }, { "StatisticsFrame", "statistics" } }
Book.GAME_TABS = GAME_TABS   -- (BookPad.lua: the page the book covers the game's window on)

local function GameOpened()
	-- (the Gamepad UI: the game's window left to the player, as every game panel MelloUI would close there)
	if Book.dooring or not Book.standing or InCombatLockdown() or MelloUI.Safe.GamepadUI() then
		return
	end
	local game = rawget(_G, "CharacterFrame")
	if not (game and game:IsShown()) then
		return
	end
	for _, tab in ipairs(GAME_TABS) do
		local sub, key = rawget(_G, tab[1]), tab[2]
		if Book.Pages[key] and sub and sub:IsShown() then
			HideUIPanel(game)
			if Book.frame and Book.frame:IsShown() then
				Book.SetPage(key)
				Book.Raise()
				Book.LaySecure()
			else
				Book.Show(key)
			end
			return
		end
	end
end

-- (2.1.116) the game's own code opening its Spellbook (PlayerSpellsUtil: the Trainer's "open spellbook", Settings'
-- Assisted Combat button, another addon's call; its keys and micro button are the book's already): the book in its
-- place on its Spellbook window, out of a fight, as GameOpened does for the Character window. The game's window that
-- holds the Spellbook also holds Talents (BookTalents.lua, its Talents window): the tab it shows counts. Another
-- player's talents (inspect) and a talent build's link stay the game's window (its IsInspecting)
local function SpellsPage(game)
	local book, talents = game.SpellBookFrame, game.TalentsFrame
	if book and book:IsShown() then
		return "spellbook"
	end
	if talents and talents:IsShown() then
		local ok, inspecting = pcall(game.IsInspecting or error, game)
		return (ok and not inspecting) and "talents" or nil
	end
	return nil
end
Book.SpellsPage = SpellsPage   -- (BookPad.lua: the page the book covers the game's window on)

local function SpellbookOpened()
	if Book.dooring or not Book.standing or InCombatLockdown() or MelloUI.Safe.GamepadUI() then
		return
	end
	local game = rawget(_G, "PlayerSpellsFrame")
	if not (game and game:IsShown()) then
		return
	end
	local key = SpellsPage(game)
	if not (key and Book.Pages[key]) then
		return
	end
	HideUIPanel(game)
	if Book.frame and Book.frame:IsShown() then
		Book.SetPage(key)
		Book.Raise()
		Book.LaySecure()
	else
		Book.Show(key)
	end
end

local SPELL_OPENERS = { "ToggleSpellBookFrame", "OpenToSpellBookTab", "OpenToSpellBookTabAtSpell",
	"OpenToSpellBookTabAtCategory", "TogglePlayerSpellsFrame", "OpenToClassTalentsTab", "ToggleClassTalentFrame",
	"ToggleClassTalentOrSpecFrame" }

M = MelloUI:RegisterModule("Book", {
	title = "Book",
	new = "2.1.116",
	desc = "MelloUI's own Character window, Spellbook, Talents, Professions, Quest Log, Legacy, Guild, Group Finder and Collections in place of the game's: their keys and buttons open the book. Your gear, your hero and every stat on one spread, durability on each piece and your item level, your reputations, skills, PvP, currencies and statistics on pages of their own, your spells in chapters, one for each skill line, your quests as letters from the people who gave them, your Legacy rewards, challenges and trees, your guild's hall and roster, the Group Finder and the Who List, and your mounts, pets, toys and appearances on a stage. With the Oldschool look for now; the Modern and Default looks keep the game's windows until theirs are ready.",
	flavour = "Your gear and stats in one book.",
	enabledByDefault = true,   -- (the user, 2026-12-04: on by default, a switch gives the game's window back)
	-- (2.1.116) the Quest Log's Show Objectives (its cog): the book's own, never the game's CVar (BookQuestLog.lua);
	-- Collections' ribbon shown last and Show Character, the book's own (the game's CVars fire synchronous events:
	-- BookCollections.lua)
	defaults = { questObjectives = true, collView = "mounts", collRider = true, pageTurn = true },
	-- (2.1.116, the page turn: BookTurn.lua; its row on the Animations page)
	options = {
		{ type = "toggle", key = "pageTurn", name = "Page Turn", play = "turn", new = "2.1.116",
		  search = "book page turn flip leaf riffle character window spellbook animation",
		  desc = "Turning to another page in the book turns a real page: it lifts at the corner and lays over to the other side, with the sound of a page. Jumping past other bookmarks flips through up to three pages. Off: the page changes at once." },
	},
})
Book.M = M
-- (the Animations page's Play: the book opened and turned to the next bookmark)
M.Plays = {
	turn = function()
		if not Book.Leaf then
			return false
		end
		return Book.Leaf.Play()   -- (true and its seconds both)
	end,
}

function M:OnEnable(db)
	self.db = db
	Book.on = true
	if not Book.listening then
		Book.listening = true
		MelloUI:On("look:copy", Book.Follow, "MelloUI_Book")
		if type(rawget(_G, "ToggleCharacter")) == "function" then
			hooksecurefunc("ToggleCharacter", GameOpened)
		end
		local util = rawget(_G, "PlayerSpellsUtil")
		for _, name in ipairs(SPELL_OPENERS) do
			if type(util) == "table" and type(util[name]) == "function" then
				hooksecurefunc(util, name, SpellbookOpened)
			end
		end
		if type(rawget(_G, "TogglePlayerSpellsFrame")) == "function" then
			hooksecurefunc("TogglePlayerSpellsFrame", SpellbookOpened)   -- (the global the Trainer calls)
		end
		if Book.Pages.legacy and Book.Pages.legacy.Hook then
			Book.Pages.legacy.Hook()   -- (the game's Legacy window's openers: BookLegacy.lua)
		end
	end
	Book.Follow()
end

function M:OnDisable()
	Book.on = false
	Book.Follow()
end

function M:OnSettingChanged(_, _, db)
	self.db = db
end

BINDING_NAME_MELLOUI_BOOK_CHARACTER = "Open or close MelloUI's Character book"
if MelloUI.Lang and MelloUI.Lang.BindingLabel then
	MelloUI.Lang:BindingLabel("BINDING_NAME_MELLOUI_BOOK_CHARACTER", BINDING_NAME_MELLOUI_BOOK_CHARACTER)
end
