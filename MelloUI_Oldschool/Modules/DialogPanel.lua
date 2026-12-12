--------------------------------------------------------------------------------
-- MelloUI - Dialogs Kit
--
-- The game's popup dialogs (StaticPopup1..4: the world refresh notice, a
-- confirmation, "Release spirit", ...) in the painted kit (user, 2026-09-24:
-- "this window popus up every now and then, can we reskin this aswell"):
-- the single rail with its stone round the dialog, the game's own box faded,
-- its buttons on the kit's red plates. With the Parchment option for dialogs
-- (Dynamic UI Modification, Parchment: Dialogs; "and also add a parchment to
-- it") a parchment sheet with the painted edge lies on the stone and the
-- message is dark ink by the parchment rule, set for the sheet's darker
-- paper (QuestInk's sheet inks, 4.5 : 1). The dialogs' size, place and
-- behaviour stay the game's; nothing of theirs is replaced.
--
-- The guild invitation too (user, 2026-09-24: "can we also reskin the Guild
-- Invite popup"): a client that asks with a popup dialog is covered above;
-- one with its own invitation window (GuildInviteFrame: the guild's tabard,
-- the inviter's and the guild's names, Join / Decline) gets the same dress,
-- the tabard left as the game draws it. That window may be made only when an
-- invitation comes (GUILD_INVITE_REQUEST): it is dressed then.
--
-- /dialogdump [n | guild]: what a dialog is made of (its regions and
-- children), to fit the skin to a client whose dialog differs.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
-- frames made in a game window: Core's maker, so the game's gamepad
-- navigation never walks an open window for each one (MelloUI.Safe.CreateFrame)
local CreateFrame = MelloUI.Safe.CreateFrame
local Perf = MelloUI.Perf:Scope("DialogPanel")
local C_Timer = Perf.C_Timer
local Kit = MelloUI.Kit
local Secret = MelloUI.Safe.IsSecret
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local pieceOf = MelloUI.Kept.pieceOf

local M = MelloUI:RegisterModule("DialogPanel", {
	title = "Dialogs Kit",
	desc = "The game's popup dialogs on the kit's stone and rail with red plate buttons, and a parchment sheet if you choose one.",
	window = { label = "Popup dialogs", desc = "The game's popup dialogs (confirmations, the world refresh notice, Release spirit ...) on the kit's stone and rail, with red plate buttons.", tab = "Windows" },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local MAX_POPUPS = 4
local AREA = "dialog"
local active = false
local reps = {}                                         -- every replacement (the buttons), for enable / disable
local skins = setmetatable({}, { __mode = "k" })        -- [dialog] = { nine, sheet }
local fadedArt = setmetatable({}, { __mode = "k" })     -- [dialog] = { the game's art we faded }

local function Replace(region, opts)
	local rep = Kit and Kit.Replace and Kit:Replace(region, opts)
	if rep then
		reps[#reps + 1] = rep
		if active then
			rep:Enable()
		end
	end
	return rep
end

-- the dialogs that are not popups: their frame's name and their buttons'
local OTHER_DIALOGS = {
	{ name = "GuildInviteFrame", buttons = { "GuildInviteFrameJoinButton", "GuildInviteFrameDeclineButton" } },
	-- the world refresh notice ("The world around you will refresh in 8
	-- Minutes"; user, 2026-09-24, /fstack): a toast of its own, its dark box
	-- (a Center piece and its border) under the text and the arrow icon
	{ name = "ShardTransferImminentFrame", buttons = {}, toast = true },
	-- (2.1.117) the play time alert: the same toast (SocialToastTemplate, its one text sized as the notice's)
	{ name = "TimeAlertFrame", buttons = {}, toast = true },
	-- (2.1.117; the brain, 2026-12-09: "BNToastFrame: dress it in the notice's class") the Battle.net toast (a friend
	-- online, an invitation): the same template with an icon, up to three lines and a close button, its box the
	-- game's fixed 250 x 50 or 63 -- dressed round its box ("box"), in the Book look only (no other look had it)
	{ name = "BNToastFrame", buttons = {}, toast = "box", book = true },
	-- (2.1.117; the brain, 2026-12-09, the overhaul census's row 21) the Role poll ("Select Your Role", RolePoll.xml: a
	-- 306 x 160 DialogBorderTemplate box, its title an unnamed string, three role buttons, Accept, a close button): a
	-- window, not a popup -- the shell's small painting ("small"), in the Book look only
	{ name = "RolePollPopup", buttons = { "RolePollPopupAcceptButton" }, window = "small", book = true },
}
local otherButtons = {}   -- [dialog name] = its buttons' names
local toastNames = {}     -- [dialog name] = true: a toast whose box is its text's height and 20 (the game's, each
                          -- frame); "box": one dressed round its own box
local windowNames = {}    -- [dialog name] = the shell's painting: a window of its own (the Role poll)
for _, d in ipairs(OTHER_DIALOGS) do
	otherButtons[d.name] = d.buttons
	toastNames[d.name] = d.toast
	windowNames[d.name] = d.window
end

local function Dialogs()
	local list = {}
	for i = 1, MAX_POPUPS do
		local f = _G["StaticPopup" .. i]
		if f then
			list[#list + 1] = f
		end
	end
	local BW = Kit and Kit.BookWindow
	local book = BW ~= nil and BW.data.frames.dialog_l ~= nil
	for _, d in ipairs(OTHER_DIALOGS) do
		local f = _G[d.name]
		if f and f.GetChildren and (book or not d.book) then
			list[#list + 1] = f
		end
	end
	return list
end

-- art that is the dialog's content, not its box: the guild's tabard and
-- emblem, an alert icon
local function IsContent(region)
	local name = region.GetName and region:GetName()
	if type(name) == "string" and (name:find("Tabard") or name:find("Emblem") or name:find("Icon")) then
		return true
	end
	return false
end

-- The game's dialog box: its border and background, whatever this client
-- makes them of -- a nine-slice child (Border, NineSlice or one with a
-- layout), a background child, and the dialog's own textures in its
-- BACKGROUND and BORDER layers (the icon, the text and the buttons are in
-- higher layers or are frames of their own, and stay)
local CONTENT = { "ProgressBarBorder", "ProgressBarFill", "ProgressBarSpacer" }
local function GameArt(dialog)
	local list, seen = {}, {}
	-- (the progress bar a popup may carry -- its textures in the BACKGROUND layer -- is content: never faded with the
	-- box, so a download or a wait keeps its bar; seen in the simulator, 2026-12-09)
	for _, key in ipairs(CONTENT) do
		if dialog[key] then
			seen[dialog[key]] = true
		end
	end
	local function Add(obj)
		if obj and not seen[obj] and obj ~= skins[dialog] and not (skins[dialog] and obj == skins[dialog].nine) then
			seen[obj] = true
			list[#list + 1] = obj
		end
	end
	for _, key in ipairs({ "Border", "NineSlice", "BG", "Bg", "Background", "DialogBG" }) do
		Add(dialog[key])
	end
	for _, child in ipairs({ dialog:GetChildren() }) do
		local name = child.GetName and child:GetName()
		-- (1.2.1) a plain frame only: the text box the game asks a name in
		-- (a pet's, a note's) has a nine-slice of its own (the tooltip
		-- backdrop's layoutType) and was faded with the box (a player's
		-- report: "when renaming hunter pets, the input field just isn't
		-- there"); an input or a button is never the box's art
		if child:GetObjectType() == "Frame"
			and (child.layoutType or (type(name) == "string" and (name:find("Border$") or name:find("NineSlice$")))) then
			Add(child)
		end
	end
	for _, region in ipairs({ dialog:GetRegions() }) do
		if region:GetObjectType() == "Texture" and not pieceOf[region] and not IsContent(region) then
			local layer = region:GetDrawLayer()
			if layer == "BACKGROUND" or layer == "BORDER" then
				Add(region)
			end
		end
	end
	return list
end

local function DialogButtons(dialog)
	local list = {}
	local name = dialog:GetName()
	for i = 1, 4 do
		local b = dialog["button" .. i] or (name and _G[name .. "Button" .. i])
		if b then
			list[#list + 1] = b
		end
	end
	for _, key in ipairs({ "extraButton", "ExtraButton", "JoinButton", "DeclineButton" }) do
		if dialog[key] then
			list[#list + 1] = dialog[key]
		end
	end
	for _, bname in ipairs(name and otherButtons[name] or {}) do
		if _G[bname] then
			list[#list + 1] = _G[bname]
		end
	end
	return list
end

-- A dialog's button on the kit's red plate. Kit:SkinRedButton knows the
-- game's two button layouts (Left / Middle / Right, or a Center piece);
-- this client builds a popup's buttons otherwise (user, 2026-09-24: the
-- logout dialog's Cancel kept the game's flat red bar), so a button it
-- does not know gets the plate laid on its own rect, its own textures (the
-- bar, its pushed and highlight looks) faded under it.
local dialogButtons = setmetatable({}, { __mode = "k" })   -- [button] = true: a dialog's button (its text is not inked)
local labelLayers = setmetatable({}, { __mode = "k" })     -- [label] = { its own layer, sublevel }: raised over the plate

local function SkinDialogButton(button)
	dialogButtons[button] = true
	-- the exception to the parchment rule (user, 2026-09-24: "maybe we can
	-- add exception to button text"): a button's label is on its red plate,
	-- not on the paper -- the ink's walk never enters the button (the flag
	-- QuestInk's Walk honours, as the tracker's headers use it), and a label
	-- inked already gets its own colour back
	local QI = MelloUI.QuestInk
	if QI then
		QI.noInk[button] = true
	end
	for _, region in ipairs({ button:GetRegions() }) do
		if region:GetObjectType() == "FontString" and QI and QI.inkOn[region] and QI.PlainText then
			pcall(QI.PlainText, region)
		end
	end
	-- (the Book look: the Book's dark plate, ChatGPT's, on any button of a dialog in the Book's dialog frame)
	if Kit.BookControl and Kit:BookControl("button", button) then
		return
	end
	if Kit.SkinRedButton then
		local ok, rep = pcall(Kit.SkinRedButton, Kit, button, Replace)
		if ok and rep then
			return
		end
	end
	-- the plate goes on the button's LOWEST texture (it is drawn in that
	-- texture's layer): on one above the label it covered it (user,
	-- 2026-09-24: the logout dialog's Cancel stayed unreadable, no ink on it)
	local anchor, extra, anchorRank = nil, {}, 99
	local RANK = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
	for _, region in ipairs({ button:GetRegions() }) do
		if region:GetObjectType() == "Texture" and not pieceOf[region] then
			local rank = RANK[region:GetDrawLayer()]
			if rank and rank < anchorRank then
				if anchor then
					extra[#extra + 1] = anchor
				end
				anchor, anchorRank = region, rank
			else
				extra[#extra + 1] = region
			end
		end
	end
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
		local tex = button[get] and button[get](button)
		if tex and tex ~= anchor then
			extra[#extra + 1] = tex
		end
	end
	if anchor then
		Replace(anchor, { as = "_128-RedButton-Center", rect = button, button = button, alsoFade = extra })
	end
	-- and the label on top of everything the button draws, while dressed
	local label = button.GetFontString and button:GetFontString()
	if label and label.GetDrawLayer then
		local layer, sub = label:GetDrawLayer()
		labelLayers[label] = { layer, sub }
		if active then
			pcall(label.SetDrawLayer, label, "OVERLAY", 7)
		end
	end
end

-- the labels raised while the dialogs are dressed, back when they are not
local function RaiseLabels(on)
	for label, was in pairs(labelLayers) do
		if on then
			pcall(label.SetDrawLayer, label, "OVERLAY", 7)
		elseif was[1] then
			pcall(label.SetDrawLayer, label, was[1], was[2] or 0)
		end
	end
end

-- the kit on one dialog, made once: the rail and stone under it (a frame one
-- level below the dialog, so its text and icon stay over it), the parchment
-- sheet on the stone, the buttons on the red plates
local BookItemBox = setmetatable({}, { __mode = "k" })   -- [a popup's ItemFrame] = our frame round its name
local BOOK_CARD = { 6, 6, 6, 8 }      -- the Book's parchment card in from the dialog's edges, units: its top on the
                                      -- medallion's lower edge, ~10 over the text the game sets 16 under the dialog's
                                      -- top; its sides 9 clear of the text (15 in; the painting stands 4 past the
                                      -- sides: BW.DIALOG_OUT) -- sheet 4's margins, at any text's length

-- the Book look (Oldschool's; docs/plans/window-shell.md §13): ChatGPT's painted dialog frame (Kit.BookWindow's
-- "dialog": the rail, the brass brackets, the stone, the medallion with its "!" over the top middle, the painting
-- standing over the dialog's top so the medallion clears the text) and the parchment card under the text and the
-- buttons; the accept button on the Book's crimson plate, the others on the dark. No hook of its own on the dialog
-- (quiet: our frame carries the lay)
local function BookOn()
	local BW = Kit and Kit.BookWindow
	return BW ~= nil and BW.data.frames.dialog_l ~= nil
end

-- (the brain's GO, 2026-12-08: sheet 4's popup in the standard's serif) a popup's question in PopupQuestion (sheet
-- 4's heavier cut, Alegreya SemiBold: ChatGPT's word for its own concept, 2026-12-09), its
-- buttons' labels ours in DialogueOption on taller plates -- the game's frame, its sizes and its layout never touched:
-- the face goes on as the popup shows, before the game lays it, and steps down (the shell's BW.WEAR_STEPS, then the
-- game's own) where what the game laid does not hold it; a plate stands past its button only where the card has room
-- (the user, 2026-12-09, of the logout countdown in their game: "the font is instanely big" -- sheet 4's sizes at
-- the painting's medallion filled the card) the question at the standard's own size for its role (PopupQuestion), a
-- plate's word at the button role's (DialogueOption), the plate as high as that word needs with sheet 4's padding
-- (Kit.BookWindow.data.popup's plate over its word, make_book_window.py's measure: PopupPlate) round the game's button
-- where the popup's spacing gives it the room (the button never resized; what the room lacks, the plate lacks, its
-- word as much smaller); the player's own text face and the game's text size on top (BW.Face)
local BOOK_FOOT = 12          -- the lowest of a popup's content at least this over its lower edge (the game lays 16
                              -- under its buttons; the card's foot is 8 in)
local BOOK_PLATE = 5          -- (no measured popup) a plate's room over and under its button
local BOOK_PLATE_SIDE = 3     -- and past its sides (the game's buttons stand 10 apart: 4 between two plates)
local BOOK_CLEAR = 2          -- a plate this clear of the stone's edge and of the content over it
-- what the game lays down a popup, one under the other (GameDialog's SetupElementAnchoring), and the line over its
-- extra button
local LAID = { "Text", "SubText", "ItemFrame", "insertedFrame", "MoneyFrame", "MoneyInputFrame", "Dropdown",
	"EditBox", "GamepadSequence", "ButtonContainer", "Separator", "ExtraButton" }
local Number = MelloUI.Safe.Number

local function Bottom(r)
	if type(r) ~= "table" or not (r.IsShown and r.GetBottom) then
		return nil
	end
	local okS, shown = pcall(r.IsShown, r)
	local okB, b = pcall(r.GetBottom, r)
	return (okS and shown == true and okB) and Number(b) or nil
end

-- a plate's height brass to brass, units: sheet 4's plate over its word, at the button role's size as drawn (the
-- player's face and the game's text size in it); nil: no measure or no standard
local function PopupPlate()
	local BW = Kit.BookWindow
	local popup = BW.data.popup
	local _, word = BW.Face("DialogueOption")
	if not (popup and word and popup.word > 0) then
		return nil
	end
	return word * popup.plate / popup.word
end

-- the content still on the card: the lowest of it BOOK_FOOT over the popup's lower edge
local function BookFits(d)
	local dialog = d.f
	local bottom = Bottom(dialog)
	if not bottom then
		return true
	end
	for _, key in ipairs(LAID) do
		local b = Bottom(dialog[key])
		if b and b < bottom + BOOK_FOOT - 0.5 then
			return false
		end
	end
	return true
end

-- a plate's room past its button: over it to the lowest content laid over it, under it to the lower of the card's
-- foot and the stone's (the painting's page: sheet 4's plates hang past the card onto the stone), at its sides to the
-- card's sides;
-- the plate's height (PopupPlate) shared over and under as the room allows, what it lacks the plate lacks; up to
-- BOOK_PLATE_SIDE at the sides
local function BookPlateRoom(dialog, button, h)
	local okD, dl, db, dw, dh = pcall(dialog.GetRect, dialog)
	local okB, l, b, w = pcall(button.GetRect, button)
	dl, db, dw, dh = okD and Number(dl), okD and Number(db), okD and Number(dw), okD and Number(dh)
	l, b, w = okB and Number(l), okB and Number(b), okB and Number(w)
	if not (dl and db and dw and dh and l and b and w) then
		return 0, 0, 0
	end
	local top = b + h
	local over = db + dh - BOOK_CARD[2]
	for _, key in ipairs(LAID) do
		local r = dialog[key]
		local rb = r ~= button and Bottom(r)
		if rb and rb >= top - 0.5 and rb < over then
			over = rb
		end
	end
	local BW = Kit.BookWindow
	local d = BW.dressOf[dialog]
	local foot = BOOK_CARD[4]
	if d then
		local _, _, _, stone = d:Page()
		foot = math.min(foot, stone or foot)
	end
	local plate = PopupPlate()
	local want = plate and math.max(0, plate - h) or 2 * BOOK_PLATE
	local roomUp = math.max(0, over - top - BOOK_CLEAR)
	local roomDown = math.max(0, b - (db + foot) - BOOK_CLEAR)
	local up = math.min(roomUp, math.max(want / 2, want - roomDown))
	local down = math.min(roomDown, want - up)
	local side = math.min(l - (dl + BOOK_CARD[1]), dl + dw - BOOK_CARD[3] - (l + w)) - BOOK_CLEAR
	return up, down, math.max(0, math.min(BOOK_PLATE_SIDE, side))
end

--------------------------------------------------------------------------------
-- (the Book look; the user, 2026-12-08, of the world refresh notice: "this message also needs to be modified") the
-- game's text-sized toasts (toastNames: SocialToastTemplate's world refresh notice and play time alert -- one text 10
-- in and 230 wide, the box its height and 20, set by the game each frame) dressed round their TEXT, never their box:
--   several lines   the dialog's painting and parchment card (Kit.BookWindow's "dialog", its "!" medallion whole on
--                   the top rail) laid round a frame of ours standing TOAST_PAD round the text -- sheet 4's popup
--                   margins with BOOK_CARD, larger than the game's box where the text asks; the text in the parchment's
--                   dark ink (QuestInk's body ink on a sheet)
--   one line        (the notice folded to "World refresh in 10 Minutes") the feed's band whole (Kit.BookMoments.Band:
--                   the slate between two gold rules, the feed's one-line painting), its solid part under the text,
--                   its soft left end under the game's minimize button as a feed line's picture; the text in the
--                   band's light ink (the standard's over-the-world PrimaryText and shadow, as the feed's lines)
-- A "box" toast (the Battle.net toast: an icon, up to three lines and a close button in the game's fixed 250 x 50 or
-- 63) wears the same card round its box (BOX_PAD), the friends' medallion on the top rail, its lines in the parchment's
-- ink (QuestInk's, their colour codes too: a name's blue), its icon in the widget rows' portrait ring (Kit.BookWidget's
-- "icon_w_ring", shared through Kit.BookHud's sheets).
-- The world refresh notice's minimize button (a button of its own beside the notice) stands on the Book's brass coin
-- with ChatGPT's double chevron (the window shell's "coin": Kit.BookHud's "round_fold"), pointing at the notice to
-- fold it away while it is open, away from the button to bring it back while it is folded away; made at the button's
-- first show.
-- The game's toast keeps its size, place, text and click: our frames take no mouse; the text's colour and shadow put
-- back as the toast was when the dress is off.
--------------------------------------------------------------------------------
local TOAST_PAD = { 15, 16, 15, 18 }   -- our box round the toast's text, units (a popup's text 15 in, 16 under its top;
                                       -- under the last line the card's 8 and 10 of parchment)
local BOX_PAD = { 8, 8, 8, 8 }         -- a "box" toast: our box round the game's, units (its icon 4 in: the card's 6
                                       -- in leaves 6 of parchment beside its ring)
local BOX_LINES = { "TopLine", "MiddleLine", "BottomLine", "DoubleLine" }
local BOX_RING = 0.95                  -- the ring's width over the icon's (its opening, Kit.BookWidget.RING of it, round
                                       -- the picture of the icon, the text clear at its right)
local MINIMIZE = { ShardTransferImminentFrame = "ShardTransferImminentMinimizeButton" }   -- [toast] = its button
local STRIP_PAD = 10                   -- the one-line text this far inside the band's solid part
local STRIP_MATERIAL = "OW"            -- the band's words: as the feed's (GainsPainted's MATERIAL)
local toasts = setmetatable({}, { __mode = "k" })   -- [toast's text] = its dress

local Toast = {}
Toast.__index = Toast

-- a colour or shadow the toast had before the dress (nil where a getter answers a secret: the template's then)
local function Read(fs, get)
	local ok, a, b, c, d = pcall(fs[get], fs)
	if not ok then
		return nil
	end
	a, b, c, d = Number(a), Number(b), Number(c), Number(d)
	return a and { a, b, c, d } or nil
end

-- one line of text (the folded notice): its string no taller than one and a half of its font's size
local function OneLine(fs)
	local okN, n = pcall(function() return fs:GetNumLines() end)
	n = okN and Number(n)
	if n then
		return n <= 1
	end
	local okH, sh = pcall(fs.GetStringHeight, fs)
	local okF, _, size = pcall(fs.GetFont, fs)
	sh, size = okH and Number(sh), okF and Number(size)
	return sh ~= nil and size ~= nil and size > 0 and sh < size * 1.6
end

function Toast:Ink(look)
	local QI, Design = MelloUI.QuestInk, MelloUI.Design
	self.saved = self.saved or {}
	for _, fs in ipairs(self.texts) do
		if look and not self.saved[fs] then
			self.saved[fs] = { colour = Read(fs, "GetTextColor"), shadow = Read(fs, "GetShadowColor"),
				offset = Read(fs, "GetShadowOffset") }
		end
		if QI then
			QI.PlainText(fs)
		end
		if look == "card" and QI then
			QI.onSheet[fs] = true
			if self.kind == "box" then
				-- (a box toast's lines are written once a toast: their colour codes inked for the paper too)
				QI.InkText(fs)
			else
				QI.WatchColour(fs, function() return "text" end)
				QI.Ink(fs, "text")
			end
		elseif look == "strip" and Design and Design:Ready() then
			Design:Paint(fs, STRIP_MATERIAL, "PrimaryText")
		elseif not look and self.saved[fs] and self.kind ~= "box" then
			-- (a box toast's colours are the game's last, put back by QuestInk)
			local s = self.saved[fs]
			if s.colour then
				fs:SetTextColor(s.colour[1], s.colour[2], s.colour[3])
			end
			if s.shadow then
				fs:SetShadowColor(s.shadow[1], s.shadow[2], s.shadow[3], s.shadow[4] or 1)
			end
			if s.offset then
				fs:SetShadowOffset(s.offset[1], s.offset[2] or 0)
			end
		end
	end
end

-- the look its text asks for now: laid again only when it changes (the game sets the box each frame; our box follows
-- the text's height, and its size change asks)
function Toast:Lay()
	local look = self.on and ((self.band and OneLine(self.text)) and "strip" or "card") or nil
	if look == self.look then
		return
	end
	self.look = look
	if look == "card" then
		self.d:Enable()
	else
		self.d:Disable()
	end
	if self.strip then
		self.strip:SetShown(look == "strip")
	end
	if self.ring then
		self.ring:SetShown(look == "card")
	end
	self:Ink(look)
end

-- the minimize button's coin: on with the dress once the button has shown (nothing made before it is needed)
function Toast:Coin()
	local c = self.coin
	if not c then
		return
	end
	local okS, shown = pcall(self.minimize.IsShown, self.minimize)
	if self.on and (c.built or (okS and shown == true)) then
		c:Enable()
	elseif not self.on then
		c:Disable()
	end
end

function Toast:Enable()
	self.on = true
	local okL, level = pcall(self.f.GetFrameLevel, self.f)
	if okL and Number(level) then
		self.box:SetFrameLevel(level)
		if self.strip then
			self.strip:SetFrameLevel(math.max(0, level - 1))
		end
		if self.over then
			self.over:SetFrameLevel(level + 1)
		end
	end
	self:Lay()
	self:Coin()
end

function Toast:Disable()
	self.on = false
	self:Lay()
	self:Coin()
end

local function IsText(fs)
	return fs ~= nil and fs.GetObjectType ~= nil and fs:GetObjectType() == "FontString"
end

-- our frame on the toast: no mouse, never part of a layout frame's size (see KitBookWindow's Dress:Build)
local function Own(toast)
	local f = CreateFrame("Frame", nil, toast)
	f:EnableMouse(false)
	f.ignoreInLayout = true
	return f
end

local function BookToast(toast, kind)
	local name = toast:GetName()
	local texts = {}
	if kind == "box" then
		for _, key in ipairs(BOX_LINES) do
			if IsText(toast[key]) then
				texts[#texts + 1] = toast[key]
			end
		end
	elseif IsText(toast.Text or (name and _G[name .. "Text"])) then
		texts[1] = toast.Text or _G[name .. "Text"]
	end
	local text = texts[1]
	if not text then
		return nil
	end
	local t = setmetatable({ f = toast, text = text, texts = texts, kind = kind, on = false }, Toast)
	local box = Own(toast)
	if kind == "box" then
		box:SetPoint("TOPLEFT", toast, "TOPLEFT", -BOX_PAD[1], BOX_PAD[2])
		box:SetPoint("BOTTOMRIGHT", toast, "BOTTOMRIGHT", BOX_PAD[3], -BOX_PAD[4])
	else
		box:SetPoint("TOPLEFT", text, "TOPLEFT", -TOAST_PAD[1], TOAST_PAD[2])
		box:SetPoint("BOTTOMRIGHT", text, "BOTTOMRIGHT", TOAST_PAD[3], -TOAST_PAD[4])
	end
	t.box = box
	-- (its own close button -- SocialToastCloseButtonTemplate, the play time alert's -- under the Book's ring, as a
	-- popup's: the shell lays it where the game put the button, the game's art faded under it)
	-- (onScreen: whole on the screen where the game hangs the toast -- under a chat at the screen's edge)
	t.d = Kit.BookWindow.Dress(box, { which = "dialog", emblem = kind == "box" and "friends" or "alert", quiet = true,
		above = true, card = BOOK_CARD, close = toast.CloseButton, onScreen = true })
	if not t.d then
		return nil
	end
	-- (the notice's minimize button on the Book's coin: Toast:Coin)
	local minimize = name and MINIMIZE[name] and _G[MINIMIZE[name]]
	if minimize then
		t.minimize = minimize
		t.coin = Kit:BookControl("coin", minimize, { free = true, piece = "round_fold", watch = { toast }, over = toast,
			turn = function(_, open)
				return open and 1 or -1
			end })
		Perf.HookScript(minimize, "OnShow", function()
			t:Coin()
		end)
	end
	local BH = Kit.BookHud
	local icon = toast.IconTexture
	if kind == "box" then
		-- (its icon in the widget rows' portrait ring, on a frame of ours over the toast's own layers)
		if icon and BH and BH.Piece("icon_w_ring") then
			t.over = Own(toast)
			t.over:SetAllPoints(toast)
			t.ring = t.over:CreateTexture(nil, "ARTWORK")
			pieceOf[t.ring] = true
			BH.Whole(t.ring, "icon_w_ring")
			local iw = Number(icon:GetWidth()) or 40
			t.ring:SetSize(iw * BOX_RING, iw * BOX_RING)
			t.ring:SetPoint("CENTER", icon, "CENTER", 0, 0)
			t.ring:Hide()
			if Kit.RegisterTexture then
				Kit:RegisterTexture(t.ring)   -- (Dark Mode's shade)
			end
		end
		Perf.SetScript(box, "OnSizeChanged", function()
			t:Lay()
		end)
		for _, fs in ipairs(texts) do
			toasts[fs] = t
		end
		return t
	end
	t.strip = Own(toast)
	t.strip:SetAllPoints(toast)
	t.strip:Hide()
	local BM = Kit.BookMoments
	if BM and BM.Band and BM.FEED then
		t.band = t.strip:CreateTexture(nil, "BACKGROUND", nil, 0)
		BM.Band(t.band)
		pieceOf[t.band] = true
		local F = BM.FEED
		-- (the rules' middle on the line's middle)
		t.band:SetPoint("TOPLEFT", text, "LEFT", -(STRIP_PAD + F.solid[1]), (F.rules[1] + F.rules[2]) / 2)
	end
	local function Again()
		t:Lay()
	end
	Perf.SetScript(box, "OnSizeChanged", Again)
	Perf.SetScript(box, "OnShow", Again)
	toasts[text] = t
	return t
end

local ITEM_NAME_BOX = { -6, 2, 4, -2 }   -- the field round the item's name: its left, top, right, foot from the name's
                                        -- rect (the game's 103 x 38; its brown box stood about the icon's 37 high)

local function BookItemName(item)
	local text = item and item.Text
	if not (text and item.NameFrame and Kit.BookControl) or BookItemBox[item] then
		return
	end
	local box = CreateFrame("Frame", nil, item)
	box:SetPoint("TOPLEFT", text, "TOPLEFT", ITEM_NAME_BOX[1], -ITEM_NAME_BOX[2])
	box:SetPoint("BOTTOMRIGHT", text, "BOTTOMRIGHT", ITEM_NAME_BOX[3], -ITEM_NAME_BOX[4])
	box.Background = item.NameFrame
	BookItemBox[item] = box
	local QI = MelloUI.QuestInk
	if QI then
		QI.noInk[text] = true
		if QI.inkOn[text] then
			if QI.colourWatched and QI.colourWatched[text] then
				pcall(QI.PlainText, text)
			else
				pcall(QI.Plain, text, true)
			end
		end
	end
	Kit:BookControl("field", box, { host = item, layer = "BACKGROUND" })
end

local function ShowSkin(skin, on)
	if skin.book then
		if on then
			skin.book:Enable()
		else
			skin.book:Disable()
		end
		return
	end
	skin.nine:SetShown(on)
	if not on and skin.sheet then
		skin.sheet:Hide()
	end
end

-- a window among the dialogs (the Role poll): the shell's painting round it, the friends' medallion in its ring (a
-- group's question), the window's own title -- its first string, unnamed in the template -- on the banner over the
-- window's top (the role buttons stand right under it), Accept on the crimson plate, the close button on its seat;
-- the role buttons and their round check buttons stay the game's
local function FirstString(...)
	for i = 1, select("#", ...) do
		local region = select(i, ...)
		if region:GetObjectType() == "FontString" then
			return region
		end
	end
	return nil
end

local function TitleOf(dialog)
	return FirstString(dialog:GetRegions())
end

-- the Role poll's three role buttons on the Book's painted role medallions (2.1.117): Kit:BookRole(tex, role) --
-- hud1's, KitBookWidget.lua, shared with Dungeon Call's card, never a second set -- laid after the game sets each
-- button's icon (RolePollPopupRoleButton_Enable / _Disable, post-hooked: RolePollPopup_Show sets all three before it
-- shows the poll); the game's greyed icon (a role the class cannot take, or not one it suggests: permDisabled,
-- isRecommended -- read, never written) the medallion desaturated, as no greyed painting exists; false from the call
-- (no art) or the look off: the game's own icon again, as the game set it. The round radio checks stay the game's
-- (no concept draws the poll's)
local ROLE_OF = { RolePollPopupRoleButtonTank = "TANK", RolePollPopupRoleButtonHealer = "HEALER",
	RolePollPopupRoleButtonDPS = "DAMAGER" }
local roleWorn = setmetatable({}, { __mode = "k" })   -- [role button] = true while it wears the medallion

local function RoleDim(button)
	return (button.permDisabled or not button.isRecommended) and true or false
end

local function RoleMedal(button)
	local ok, name = pcall(button.GetName, button)
	local role = ok and type(name) == "string" and not Secret(name) and ROLE_OF[name]
	local tex = role and button.GetNormalTexture and button:GetNormalTexture()
	if not tex then
		return
	end
	if active and Kit.BookRole then
		local okR, laid = pcall(Kit.BookRole, Kit, tex, role)
		if okR and laid then
			roleWorn[button] = true
			tex:SetDesaturated(RoleDim(button))
			return
		end
	end
	if roleWorn[button] then
		roleWorn[button] = nil
		tex:SetDesaturated(false)
		local okA, atlas = pcall(rawget(_G, "GetIconForRoleEnum"), button.role, RoleDim(button))
		if okA and type(atlas) == "string" then
			local kit = rawget(_G, "TextureKitConstants")
			button:SetNormalAtlas(atlas, kit and kit.IgnoreAtlasSize)
		end
	end
end

-- every role button again: the look switched (on: only once the game set them; off: those wearing a medallion)
local function RoleMedals()
	for name in pairs(ROLE_OF) do
		local button = _G[name]
		if button and (roleWorn[button] or button.isRecommended ~= nil) then
			RoleMedal(button)
		end
	end
end
local roleHooked = false

local function BookWindowDialog(dialog, which)
	local name = dialog:GetName()
	if name == "RolePollPopup" and not roleHooked then
		roleHooked = true
		for _, fn in ipairs({ "RolePollPopupRoleButton_Enable", "RolePollPopupRoleButton_Disable" }) do
			if type(_G[fn]) == "function" then
				hooksecurefunc(fn, RoleMedal)
			end
		end
		RoleMedals()
	end
	local accept = dialog.acceptButton or (name and _G[name .. "AcceptButton"])
	local d = Kit.BookWindow.Dress(dialog, { which = which, emblem = "friends", quiet = true, above = true,
		title = TitleOf(dialog), crimson = { accept }, close = dialog.CloseButton, label = "DialogueOption" })
	if not d then
		return nil
	end
	skins[dialog] = { book = d }
	for _, button in ipairs(DialogButtons(dialog)) do
		pcall(SkinDialogButton, button)
	end
	ShowSkin(skins[dialog], active)
	return skins[dialog]
end

local function Dress(dialog)
	if skins[dialog] then
		return skins[dialog]
	end
	if BookOn() then
		local name = dialog:GetName()
		if toastNames[name] then
			local t = BookToast(dialog, toastNames[name])
			if not t then
				return nil
			end
			skins[dialog] = { book = t }
			ShowSkin(skins[dialog], active)
			return skins[dialog]
		end
		if windowNames[name] then
			return BookWindowDialog(dialog, windowNames[name])
		end
		-- the accept button (button1: Yes, Okay, Accept) on the crimson plate, the others on the dark (sheet 4)
		local accept = dialog.button1 or (name and _G[name .. "Button1"])
		local o = { which = "dialog", emblem = "alert", quiet = true, above = true, stack = true, card = BOOK_CARD,
			crimson = { accept }, close = dialog.CloseButton }
		-- (a game popup -- StaticPopup1..4 -- its question and buttons in the standard's serif; the guild invitation
		-- keeps its own)
		local text = dialog.Text or (name and _G[name .. "Text"])
		if type(name) == "string" and name:find("^StaticPopup%d") and text and text.GetObjectType
			and text:GetObjectType() == "FontString" then
			-- (at its role's own size; the second line -- "This cannot be undone" -- in the standard's secondary text)
			o.wear = { { fs = text, role = "PopupQuestion" } }
			local sub = dialog.SubText
			if sub and sub.GetObjectType and sub:GetObjectType() == "FontString" then
				o.wear[2] = { fs = sub, role = "SecondaryText" }
			end
			o.wearHost = dialog   -- (the question worn at the popup's own show, before the game lays it)
			-- (a plate the room cut short: its word as much smaller; the size handed back is the role's before the
			-- game's text size, which BW.Face puts on)
			o.labelSize = function(plate)
				local full, Design = PopupPlate(), MelloUI.Design
				local base = Design and Design:Ready() and select(2, Design:Role("DialogueOption"))
				if not (full and base and full > 0) then
					return nil
				end
				return base * math.min(1, plate / full)
			end
			-- (a wide text -- the game's 360 in a popup as wide -- stands past the card, a progress bar at the popup's
			-- foot under it: the card and the painting wider, longer)
			o.cover = { text, dialog.SubText, dialog.ProgressBarBorder }
			o.fits = BookFits
			o.label = "DialogueOption"
			o.plateRoom = function(button, h)
				return BookPlateRoom(dialog, button, h)
			end
		end
		local d = Kit.BookWindow.Dress(dialog, o)
		if not d then
			return nil
		end
		skins[dialog] = { book = d }
		for _, button in ipairs(DialogButtons(dialog)) do
			pcall(SkinDialogButton, button)
		end
		-- a popup's text box (a name, a note, the word to type) in the Book's field
		local box = dialog.EditBox or dialog.editBox or (name and _G[name .. "EditBox"])
		if box and Kit.BookControl then
			Kit:BookControl("field", box)
		end
		-- (the overhaul review, 2026-12-09: "the item popup's name box is the game's plain brown box on the parchment")
		-- the item's name on the Book's field where the game's brown box (ItemFrame.NameFrame, faded as the field's
		-- own) stood: our frame round the name, the field drawn on the item frame under the name; the name in the
		-- game's colour for the item's quality, never the parchment's ink
		BookItemName(dialog.ItemFrame)
		-- (the gold, silver and copper boxes too: an input is dark on every material, as the standard says)
		local mi = dialog.MoneyInputFrame or (name and _G[name .. "MoneyInputFrame"])
		for _, key in ipairs({ "gold", "silver", "copper" }) do
			local e = mi and mi[key]
			if e and Kit.BookControl then
				Kit:BookControl("field", e)
			end
		end
		ShowSkin(skins[dialog], active)
		return skins[dialog]
	end
	if not (Kit and Kit.NineSlice) then
		return nil
	end
	local ok, nine = pcall(Kit.NineSlice, Kit, dialog, { prefix = "window/single", scale = Kit.scale * (Kit.frameScale or 1.6),
		gems = false, body = true, level = -1 })
	if not (ok and nine) then
		return nil
	end
	local sheet = Kit.ParchmentSheet and Kit:ParchmentSheet(nine, nine, { area = AREA, fine = true, margin = 2,
		alive = function() return active end })
	-- no eye strain (user, 2026-09-24: "too much small text over a plain
	-- brown border is just an eye strain" / "apply the eye strain rule to all
	-- existing windows"; WINDOW-RULES 2e): a dialog is its message, so on the
	-- stone look (the dialogs' parchment off) the stone inside the rail lies
	-- under the palette's inner panel -- a region of our skin between the
	-- stone and the sheet, under the dialog's text (the skin is a level below
	-- the dialog); Kit:SetParchment switches it against the sheet
	local dim = Kit.StoneDim and Kit:StoneDim(nine, { area = AREA, alive = function() return active end })
	skins[dialog] = { nine = nine, sheet = sheet, dim = dim }
	for _, button in ipairs(DialogButtons(dialog)) do
		pcall(SkinDialogButton, button)
	end
	nine:SetShown(active)
	return skins[dialog]
end

local function FadeArt(dialog)
	fadedArt[dialog] = fadedArt[dialog] or {}
	local faded = fadedArt[dialog]
	for _, obj in ipairs(GameArt(dialog)) do
		Kit:Fade(obj)
		faded[obj] = true
	end
	-- (the Book's medallion carries the "!" on every popup (sheet 4): the game's own alert triangle -- showAlert --
	-- would be a second one on the parchment; a gear or an icon of the popup's own stays)
	-- (as GameDialogMixin:SetupAlertIcon chooses: the plain triangle wins over a gear or an icon of its own)
	local icon = dialog.AlertIcon
	if icon and skins[dialog] and skins[dialog].book then
		local info, data = dialog.dialogInfo, dialog.data
		local plain = type(info) == "table" and (info.showAlert or (dialog.which == "GENERIC_CONFIRMATION"
			and type(data) == "table" and data.showAlert)) and true or false
		if plain and not faded[icon] then
			Kit:Fade(icon)
			faded[icon] = true
		elseif not plain and faded[icon] then
			Kit:Unfade(icon)
			faded[icon] = nil
		end
	end
end

-- (the brain, 2026-12-09: "the widget rows now have ChatGPT's painted trough and fills") a popup's progress bar on the
-- widget rows' painted trough and gold fill (the window shell's "bar", the game's faded under them; its length the
-- game's), made at the first show of a popup that carries one
local function BookBar(dialog)
	local border, fill = dialog.ProgressBarBorder, dialog.ProgressBarFill
	if not (border and fill) or Kit.repOf[border] ~= nil then
		return
	end
	local ok, shown = pcall(border.IsShown, border)
	if ok and shown == true then
		Kit:BookControl("bar", border, { fill = fill })
	end
end

local function UnfadeArt(dialog)
	for obj in pairs(fadedArt[dialog] or {}) do
		Kit:Unfade(obj)
	end
	fadedArt[dialog] = nil
end

-- the dialogs' text on the parchment: a QuestInk surface (on while the
-- dialogs are dressed and their parchment is on), its strings on a sheet
local function InkOn()
	return active and (BookOn() or (Kit.ParchmentOn and Kit:ParchmentOn(AREA))) or false
end

local surfaceMade = false
local function Surface()
	local QI = MelloUI.QuestInk
	if not QI then
		return
	end
	if not surfaceMade then
		surfaceMade = true
		-- a button's label stays in its own colour on its red plate (user,
		-- 2026-09-24: the inked Cancel was "hard to read")
		-- (2.1.117) the dialogs themselves, where the walk up from a text stops: a toast is a button of its own (the
		-- game's ContainedAlertFrame), and its text was taken for a button's label -- never inked, white on the paper
		local function Root(p)
			local name = p.GetName and p:GetName()
			return name ~= nil and (toastNames[name] or otherButtons[name] ~= nil or name:find("^StaticPopup%d$") ~= nil)
		end
		local function Skip(fs)
			-- a toast's text in the Book look: its dress inks it (the parchment's or the band's, as it lies)
			if toasts[fs] and BookOn() then
				return true
			end
			local p = fs.GetParent and fs:GetParent()
			for _ = 1, 3 do
				-- (a window among the dialogs -- the Role poll -- stands on the stone, its title on the shell's banner:
				-- no parchment ink anywhere in it)
				local wn = p and p.GetName and p:GetName()
				if wn and windowNames[wn] then
					return true
				end
				if not p or Root(p) then
					break
				end
				-- one of the dialog's buttons, or any button at all (this
				-- client may keep a popup's buttons in a container of their
				-- own, their labels not where the buttons were found)
				-- (a money frame's gold, silver and copper are buttons: their numbers on the parchment in its ink)
				local pn = p.GetName and p:GetName()
				local money = type(pn) == "string" and pn:find("MoneyFrame%a+Button$") ~= nil
				if not money and (dialogButtons[p] or (p.GetObjectType and p:GetObjectType() == "Button")) then
					return true
				end
				p = p.GetParent and p:GetParent()
			end
			return QI.DefaultSkip(fs)
		end
		-- a toast is written in the game's system blue, which means nothing on
		-- it: the body ink (user, 2026-09-24, of the world refresh notice: "the
		-- text is blue, probably because its a blizzard message")
		local function PlainInk(fs)
			local p = fs.GetParent and fs:GetParent()
			local name = p and p.GetName and p:GetName()
			return name ~= nil and toastNames[name] == true
		end
		QI.Surface(AREA, { on = InkOn, sheet = true, skip = Skip, plainInk = PlainInk, roots = function() return unpack(Dialogs()) end })
	else
		QI.RefreshSurface(AREA)
	end
end

local function Activate()
	if active then
		return
	end
	active = true
	for _, dialog in ipairs(Dialogs()) do
		local skin = Dress(dialog)
		if skin then
			ShowSkin(skin, true)
			FadeArt(dialog)
		end
	end
	for _, rep in ipairs(reps) do
		rep:Enable()
	end
	RaiseLabels(true)
	RoleMedals()
	if Kit.SetParchment then
		Kit:SetParchment(AREA, Kit:ParchmentOn(AREA))
	end
	Surface()
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	for _, dialog in ipairs(Dialogs()) do
		local skin = skins[dialog]
		if skin then
			ShowSkin(skin, false)
		end
		UnfadeArt(dialog)
	end
	for _, rep in ipairs(reps) do
		rep:Disable()
	end
	RaiseLabels(false)
	RoleMedals()
	Surface()
end

-- a dialog shown: dressed (a client may make its frames late), its art
-- faded again (the game re-lays its border on every show), its text inked
local hookedDialogs = setmetatable({}, { __mode = "k" })
local HookDialogs
local invites = CreateFrame("Frame")
Perf.SetScript(invites, "OnEvent", function()
	-- the invitation window is made (or shown) by the game now: hooked and
	-- dressed a moment later, once it exists
	C_Timer.After(0, function()
		HookDialogs()
		local f = _G.GuildInviteFrame
		if active and f and skins[f] == nil and f:IsShown() then
			local skin = Dress(f)
			if skin then
				ShowSkin(skin, true)
				FadeArt(f)
			end
		end
	end)
end)
pcall(invites.RegisterEvent, invites, "GUILD_INVITE_REQUEST")
pcall(invites.RegisterEvent, invites, "ADDON_LOADED")

local hooked = false
local function Hook()
	if hooked then
		return
	end
	hooked = true
	HookDialogs()
end

-- every dialog there is now watched once (the invitation window may come
-- later: GUILD_INVITE_REQUEST / ADDON_LOADED call this again)
function HookDialogs()
	for _, dialog in ipairs(Dialogs()) do
		if not hookedDialogs[dialog] then
			hookedDialogs[dialog] = true
			Perf.HookScript(dialog, "OnShow", function(self)
				if not active then
					return
				end
				local skin = Dress(self)
				if skin then
					ShowSkin(skin, true)
					FadeArt(self)
					if skin.book then
						BookBar(self)
					end
				end
				local QI = MelloUI.QuestInk
				if QI and surfaceMade then
					QI.RefreshSurface(AREA)
				end
			end)
		end
	end
end

-- (Kit.lua loads before this file, so its combat queue is always there:
-- audit 2026-09-24, a dead guard gone)
function M:OnEnable()
	Hook()
	Kit:WhenOutOfCombat(Activate)
end

function M:OnDisable()
	Deactivate()
end

--------------------------------------------------------------------------------
-- /dialogdump [n]: dialog n (1 by default) -- its regions and children, what
-- the skin faded and made; opens the copy window
--------------------------------------------------------------------------------
SLASH_MELLODIALOGDUMP1 = "/dialogdump"
SlashCmdList.MELLODIALOGDUMP = function(msg)
	local n = tonumber(msg) or 1
	local dialog = _G["StaticPopup" .. n]
	local label = "StaticPopup" .. n
	if msg == "guild" then
		dialog, label = _G.GuildInviteFrame, "GuildInviteFrame"
	elseif not tonumber(msg) and msg ~= "" and type(_G[msg]) == "table" and _G[msg].GetRegions then
		-- any frame by its name (the world refresh notice: ShardTransferImminentFrame)
		dialog, label = _G[msg], msg
	end
	MelloUI:ClearLog()
	if not dialog then
		MelloUI:Print("/dialogdump: no %s on this client%s", label,
			msg == "guild" and " (a guild invitation comes as a popup dialog here, dressed with the others)" or "")
		MelloUI:ShowLog("dialogdump")
		return
	end
	MelloUI:Print("%s: shown %s, size %.0f x %.0f, level %d, strata %s; kit %s, parchment %s", label, tostring(dialog:IsShown()),
		dialog:GetWidth(), dialog:GetHeight(), dialog:GetFrameLevel(), tostring(dialog:GetFrameStrata()),
		active and "on" or "off", tostring(Kit.ParchmentOn and Kit:ParchmentOn(AREA)))
	for _, region in ipairs({ dialog:GetRegions() }) do
		local kind = region:GetObjectType()
		local layer = region.GetDrawLayer and region:GetDrawLayer() or "?"
		local art = kind == "Texture" and (Kit:ArtKey(region) or "?") or (kind == "FontString" and ("text: " .. tostring(region:GetText()):sub(1, 40)) or "")
		MelloUI:Print("  region %s %s %s alpha %.2f shown %s", kind, tostring(layer), tostring(art), region:GetAlpha(), tostring(region:IsShown()))
	end
	for _, child in ipairs({ dialog:GetChildren() }) do
		MelloUI:Print("  child %s %s layout %s level %d alpha %.2f shown %s", tostring(child:GetObjectType()),
			tostring(child:GetName() or child:GetDebugName()), tostring(child.layoutType), child:GetFrameLevel(), child:GetAlpha(), tostring(child:IsShown()))
	end
	local faded = 0
	for _ in pairs(fadedArt[dialog] or {}) do
		faded = faded + 1
	end
	MelloUI:Print("  kit: dressed %s, game art faded %d, buttons %d", tostring(skins[dialog] ~= nil), faded, #DialogButtons(dialog))
	MelloUI:ShowLog("dialogdump")
end
