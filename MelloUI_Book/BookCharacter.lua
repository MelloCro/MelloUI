--------------------------------------------------------------------------------
-- MelloUI Book - the Character page
--
-- The book's first page (docs/plans/universal-book.md; parity list docs/plans/book-character-parity.md): the hero,
-- 16 gear slots in the painted columns and the weapon row under the arch, the six stat boxes on the parchment page,
-- Titles and Equipment Sets on the two plates above them. Everything here is live content laid on the page's one
-- painted background (the user, 2026-12-04: "1 background with the stats and functionality on top"): the game's
-- item icons, its text, the model. Nothing is drawn: no frame, bar or plate of MelloUI's own.
--
-- The slots are plain buttons on the book (made on its first open, as the rest of the page); a right click uses the
-- item as the game's slot does (UseInventoryItem is protected) through a secure button over each slot (Book.Secure,
-- made out of a fight and kept up in one: BookFight.lua). The page is made as a fight starts if the book never showed
-- it (fightCovers: Book.Prepare), so the slots' covers are there for a book first opened in a fight. While the page is
-- hidden it hears nothing.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Safe = MelloUI.Safe
local Num = Safe.Number
local Book = MelloUI.Book
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s) return s end

local Page = { key = "character", art = "character", fightCovers = true }
Book.Pages = Book.Pages or {}
Book.Pages.character = Page

local floor, max, min = math.floor, math.max, math.min

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background, measured 2026-12-04;
-- Book.Rect turns them into the book's units)
--------------------------------------------------------------------------------

local COL_L = { 126, 199 }
local COL_R = { 578, 651 }
local ROWS_Y = { { 282, 349 }, { 362, 423 }, { 435, 497 }, { 509, 571 }, { 583, 643 }, { 655, 715 }, { 727, 791 },
	{ 804, 866 } }
local FOOT = { { 215, 829, 295, 902 }, { 315, 829, 395, 902 }, { 417, 829, 500, 902 }, { 520, 829, 570, 902 } }

-- the game's slots in its own order: left column, right column, the weapon row (PaperDollFrame.xml)
local SLOTS = {
	{ "HeadSlot", "L", 1 }, { "NeckSlot", "L", 2 }, { "ShoulderSlot", "L", 3 }, { "BackSlot", "L", 4 },
	{ "ChestSlot", "L", 5 }, { "ShirtSlot", "L", 6 }, { "TabardSlot", "L", 7 }, { "WristSlot", "L", 8 },
	{ "HandsSlot", "R", 1 }, { "WaistSlot", "R", 2 }, { "LegsSlot", "R", 3 }, { "FeetSlot", "R", 4 },
	{ "Finger0Slot", "R", 5 }, { "Finger1Slot", "R", 6 }, { "Trinket0Slot", "R", 7 }, { "Trinket1Slot", "R", 8 },
	{ "MainHandSlot", "F", 1 }, { "SecondaryHandSlot", "F", 2 }, { "RangedSlot", "F", 3 }, { "AmmoSlot", "F", 4 },
}

local MODEL = { 238, 296, 548, 832 }     -- the arch and its pedestal
-- the three round buttons: each painted disc, its gold rim included (measured: x 300 .. 346, y 274 .. 320 the first)
local TURN = { { 299, 273, 349, 321 }, { 368, 273, 418, 321 }, { 437, 273, 487, 321 } }
local LEVEL = { 220, 224, 565, 264 }     -- the plate over the arch
-- the three tab plates over the right page (ChatGPT's redraw of them pasted into the painting, 2026-12-04: the user,
-- "we are missing the stats category on top next to titles and Equipment Sets"), each painted plate's rim
local TABS = {
	{ "stats", { 753, 218, 908, 260 }, "Stats", "Your stats, on this page." },
	{ "titles", { 923, 218, 1074, 260 }, "Titles", "Your titles, on this page: a click wears one." },
	{ "sets", { 1088, 218, 1244, 260 }, "Equipment Sets",
		"Your equipment sets, on this page: pick, wear, save, delete or make one." },
}

-- the six boxes: x0, x1, top, bottom, the header plate's middle
local BOX = {
	L1 = { 742, 1005, 285, 455, 288 }, L2 = { 742, 1005, 480, 655, 483 }, L3 = { 742, 1005, 680, 885, 685 },
	R1 = { 1020, 1275, 285, 548, 288 }, R2 = { 1020, 1275, 575, 698, 578 }, R3 = { 1020, 1275, 720, 885, 725 },
}
local LINE = 25            -- px a row
local HEAD_W = 140         -- px the header plate holds
local QUALITY_EDGE = 4     -- px the quality's edge round a slot's icon (about 3 px on the user's screen)
-- Enchant Marks on the book's slots: the game window's 18 units on its 37-unit slots, as large on the book's; each on
-- the model's side of its column (the right column's at the top: its durability is at the bottom left), the weapons'
-- at their top right
local MARK_SIZE = 20
local MARK_CORNER = { L = "BOTTOMRIGHT", R = "TOPLEFT", F = "TOPRIGHT" }
-- how far past its edges a mark takes the click, left, right, top, bottom (the user in game, 2026-12-04: "the cogwheel
-- icons are hard to click on"): drawn as it was, its click grown most toward the model (nothing there takes a click
-- but the model's turn), 3 into the 4 units left of the gap to the next slot, 4 into its own slot's corner; a weapon's
-- 7 into the 9 left to the next weapon, 8 up toward the pedestal
local MARK_GRAB = { L = { 4, 10, 4, 3 }, R = { 10, 4, 3, 4 }, F = { 4, 7, 8, 4 } }
local PAD_X, PAD_TOP, PAD_BOTTOM = 18, 28, 10

--------------------------------------------------------------------------------
-- the slots
--------------------------------------------------------------------------------

local slots = {}
Page.slots = slots

local function SlotRect(side, i)
	if side == "F" then
		local r = FOOT[i]
		return r[1], r[2], r[3], r[4]
	end
	local col = side == "L" and COL_L or COL_R
	return col[1], ROWS_Y[i][1], col[2], ROWS_Y[i][2]
end

local function SlotID(name)
	local info = C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo
	local ok, id, tex
	if info then
		ok, id, tex = pcall(info, name)
	end
	if not (ok and Num(id)) and GetInventorySlotInfo then
		ok, id, tex = pcall(GetInventorySlotInfo, name)
	end
	if ok and Num(id) then
		return id, tex
	end
end

local Slot = {}

function Slot.Tooltip(self)
	-- (while a flyout tray shows, at the tray: as the game's EquipmentFlyout_SetTooltipAnchor)
	if not (Book.Flyout and Book.Flyout.TipOwner()) then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	end
	local ok, shown = pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", self.id, nil, true)
	local has = ok and shown
	if not has then
		GameTooltip:SetText(_G[self.slotName:upper()] or self.slotName)
	end
	GameTooltip:Show()
end

local function Slot_OnEnter(self)
	self.hovered = true
	if Book.Flyout then
		Book.Flyout.SlotEnter(self)
	end
	Slot.Tooltip(self)
end

local function Slot_OnLeave(self)
	self.hovered = nil
	GameTooltip_Hide()
end

-- a spell waiting for its item (an enchant, a sharpening stone; the user, 2026-12-04: "I wanted to select a piece of
-- gear to put enchantment on"): the game's slot gives it the item by PickupInventoryItem, forbidden to plain code
-- then; the slot's secure cover gives it (its "target-slot", any click: SecureTemplates' item targeting), and plain
-- code leaves the item where it is
local function Targeting()
	local fn = rawget(_G, "SpellIsTargeting")
	return fn ~= nil and fn() == true
end

-- left click picks the item up (or puts the cursor's item in), modified clicks link, try on or socket, as the
-- game's slot does; the right click's use is the secure part (type2 "item")
local function Slot_PostClick(self, button)
	local was = self.targeting   -- (the secure cover: a spell waited as its click began)
	self.targeting = nil
	if was or Targeting() then
		return
	end
	if IsModifiedClick() then
		if button == "RightButton" and IsModifiedClick("SOCKETITEM") and SocketInventoryItem then
			SocketInventoryItem(self.id)
			return
		end
		local link = GetInventoryItemLink("player", self.id)
		if link then
			HandleModifiedItemClick(link)
		end
		return
	end
	if button == "LeftButton" then
		PickupInventoryItem(self.id)
	end
end

local function Slot_OnDragStart(self)
	if not Targeting() then
		PickupInventoryItem(self.id)
	end
end

local function Slot_PreClick(self)
	self.targeting = Targeting()
end

-- the secure button over a slot (Book.Secure): its right click uses the worn item ("/use <slot>"), any click gives a
-- waiting spell the slot's item ("target-slot"), the rest as the slot's own
local function SlotSecure(s, slot)
	s.id, s.slotName, s.slot = slot.id, slot.slotName, slot
	s:RegisterForDrag("LeftButton")
	s:SetAttribute("type2", "item")
	s:SetAttribute("item", tostring(slot.id))
	s:SetAttribute("target-slot", slot.id)
	for _, mod in ipairs({ "shift-", "ctrl-", "alt-" }) do
		s:SetAttribute(mod .. "type2", "none")
	end
	s:SetScript("PreClick", Slot_PreClick)
	s:SetScript("PostClick", Slot_PostClick)
	s:SetScript("OnDragStart", Slot_OnDragStart)
	s:SetScript("OnReceiveDrag", Slot_OnDragStart)
	s:SetScript("OnEnter", function(self)
		Slot_OnEnter(self.slot)
	end)
	s:SetScript("OnLeave", function(self)
		self.slot.hovered = nil
		GameTooltip_Hide()
	end)
end

-- (the user, 2026-12-04: "i think that the item slot button is overlayed on top of the cogwheel button") the slot's
-- Enchant Mark, which takes the mouse over the slot's secure cover (Book.Secure's over: its stand-in on the cover)
local function MarkOver(slot)
	local marks = rawget(MelloUI, "EnchantMarks")
	return marks and marks.Mark and marks.Mark(slot) or nil
end

local function BuildSlots(book)
	for i, s in ipairs(SLOTS) do
		local id, empty = SlotID(s[1])
		if id then
			local b = CreateFrame("Button", nil, book)
			b.id, b.slotName, b.emptyTexture, b.index, b.side = id, s[1], empty, i, s[2]
			local x0, y0, x1, y1 = SlotRect(s[2], s[3])
			b.rect = { x0, y0, x1, y1 }   -- (the painted slot: the flyout's arrow and tray are laid from it)
			Book.Rect(b, x0 + 1.5, y0 + 1.5, x1 - 1.5, y1 - 1.5)
			b:SetFrameLevel(book:GetFrameLevel() + 10)
			b.aspect = (x1 - x0) / (y1 - y0)
			b:RegisterForClicks("AnyUp")
			b:RegisterForDrag("LeftButton")
			b:SetScript("OnClick", Slot_PostClick)
			b:SetScript("OnDragStart", Slot_OnDragStart)
			b:SetScript("OnReceiveDrag", Slot_OnDragStart)
			b:SetScript("OnEnter", Slot_OnEnter)
			b:SetScript("OnLeave", Slot_OnLeave)
			slots[#slots + 1] = b
			-- (kept up in a fight, on the page's own secure holder: BookFight.lua)
			Book.Secure(b, SlotSecure, { fight = true, page = "character", over = MarkOver })
		end
	end
end

-- the icon cut to the slot's shape from its middle (the painted slots are a little wider than tall), the icon's own
-- painted edge trimmed as the game's buttons trim it
local EDGE = 0.07
local function Crop(tex, aspect)
	local h = (1 - 2 * EDGE) / max(aspect, 1)
	local w = (1 - 2 * EDGE) * min(aspect, 1)
	local cx, cy = 0.5, 0.5
	tex:SetTexCoord(cx - w / 2, cx + w / 2, cy - h / 2, cy + h / 2)
end

local function DressSlot(b)
	if b.icon then
		return
	end
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	Crop(b.icon, b.aspect)
	-- the item's quality (the user in game, 2026-12-04: the game's thin outline is "hard to notice"): an edge of
	-- QUALITY_EDGE px in the quality's colour round the icon, and the game's own inner glow in it
	b.edges = {}
	local e = Book.U(QUALITY_EDGE)
	for i, side in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, -e, "h" }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, e, "h" },
		{ "TOPLEFT", "BOTTOMLEFT", e, 0, "v" }, { "TOPRIGHT", "BOTTOMRIGHT", -e, 0, "v" } }) do
		local t = b:CreateTexture(nil, "OVERLAY", nil, 2)
		t:SetPoint(side[1])
		t:SetPoint(side[2])
		if side[5] == "h" then
			t:SetHeight(e)
		else
			t:SetWidth(e)
		end
		t:Hide()
		b.edges[i] = t
	end
	b.glow = b:CreateTexture(nil, "OVERLAY", nil, 1)
	b.glow:SetAllPoints()
	b.glow:SetAtlas("bags-glow-white")
	b.glow:SetBlendMode("ADD")
	b.glow:Hide()
	b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cooldown:SetAllPoints()
	b.dura = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	b.dura:SetPoint("BOTTOMLEFT", 2, 2)
	b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.count:SetPoint("BOTTOMRIGHT", -2, 2)
	b.fits = b:CreateTexture(nil, "OVERLAY", nil, 1)
	b.fits:SetAllPoints()
	b.fits:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	b.fits:SetBlendMode("ADD")
	b.fits:Hide()
	-- the game's shade on a piece the waiting enchant (or an open scrapper, ...) can't take: ContextShade
	b.context = b:CreateTexture(nil, "OVERLAY", nil, 3)
	b.context:SetAllPoints()
	b.context:Hide()
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	hl:SetBlendMode("ADD")
end

local function Colour(name)
	local c = rawget(_G, name)
	if c and c.GetRGB then
		return c:GetRGB()
	end
	return 1, 1, 1
end

-- the quality's edge and glow in the game's colour of it (ITEM_QUALITY_COLORS), or none (common and poor: none, as
-- the game's own outline)
local function ShowQuality(b, qc)
	for _, t in ipairs(b.edges) do
		if qc then
			t:SetColorTexture(qc.r, qc.g, qc.b)
		end
		t:SetShown(qc and true or false)
	end
	if qc then
		b.glow:SetVertexColor(qc.r, qc.g, qc.b)
	end
	b.glow:SetShown(qc and true or false)
end

-- the game's item context (an enchant, a stone or a kit waiting for its item; the scrapper open; ...): a piece it can't
-- take shaded as the game's own slot shades it (ItemButtonTemplate.lua's ItemContextOverlay: black at 0.8 over the
-- button), by the game's own rule (ItemButtonUtil.GetItemContextMatchResultForItem, ItemUtil.lua); none while nothing
-- asks for an item, none on an empty slot
local CONTEXT_SHADE = 0.8
local where
local function ContextShade(b)
	if not b.context then
		return
	end
	local util, loc = rawget(_G, "ItemButtonUtil"), rawget(_G, "ItemLocation")
	local off = false
	if util and util.GetItemContextMatchResultForItem and util.ItemContextMatchResult and loc and loc.CreateEmpty then
		where = where or loc:CreateEmpty()
		where:SetEquipmentSlot(b.id)
		local ok, res = pcall(util.GetItemContextMatchResultForItem, where)
		off = ok and res == util.ItemContextMatchResult.Mismatch
	end
	if off then
		b.context:SetColorTexture(Colour("BLACK_FONT_COLOR"))
		b.context:SetAlpha(CONTEXT_SHADE)
	end
	b.context:SetShown(off)
end

local function ContextChanged()
	for _, b in ipairs(slots) do
		ContextShade(b)
	end
end

-- heard while the page shows, as the game's own slots hear it (ItemButtonMixin:PostOnShow / PostOnHide)
local contextOwner = {}
local function HearContext(on)
	local util = rawget(_G, "ItemButtonUtil")
	if not (util and util.Event and util.Event.ItemContextChanged and util.RegisterCallback) then
		return
	end
	if on then
		pcall(util.RegisterCallback, util.Event.ItemContextChanged, ContextChanged, contextOwner)
	else
		pcall(util.UnregisterCallback, util.Event.ItemContextChanged, contextOwner)
	end
end

function Page.UpdateSlot(b)
	DressSlot(b)
	local id = b.id
	local tex = GetInventoryItemTexture("player", id)
	if tex then
		b.icon:SetTexture(tex)
		b.icon:SetDesaturated(IsInventoryItemLocked(id) and true or false)
		if GetInventoryItemBroken("player", id) or GetInventoryItemEquippedUnusable("player", id) then
			b.icon:SetVertexColor(Colour("RED_FONT_COLOR"))
		else
			b.icon:SetVertexColor(1, 1, 1)
		end
		local q = Num(GetInventoryItemQuality("player", id))
		ShowQuality(b, q and q >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] or nil)
		local start, duration, enable = GetInventoryItemCooldown("player", id)
		if CooldownFrame_Set then
			CooldownFrame_Set(b.cooldown, start, duration, enable)
		end
		local count = Num(GetInventoryItemCount("player", id))
		b.count:SetText((b.slotName == "AmmoSlot" and count and count > 0) and (count > 999 and "*" or count) or "")
	else
		b.icon:SetTexture(b.emptyTexture)
		b.icon:SetDesaturated(false)
		b.icon:SetVertexColor(1, 1, 1)
		ShowQuality(b, nil)
		b.cooldown:Hide()
		b.count:SetText("")
	end
	-- durability on the slot (the user, 2026-12-04: each slot and a summary): green, yellow under 50 %, red under 25 %
	local f = tex and Book.Stats.Durability(id)
	if f then
		b.dura:SetFormattedText("%d%%", floor(f * 100 + 0.5))
		b.dura:SetTextColor(Colour(f < 0.25 and "RED_FONT_COLOR" or f < 0.5 and "YELLOW_FONT_COLOR" or "GREEN_FONT_COLOR"))
		b.dura:Show()
	else
		b.dura:Hide()
	end
	ContextShade(b)
	if b.hovered then
		Slot.Tooltip(b)
	end
end

local function UpdateSlots()
	for _, b in ipairs(slots) do
		Page.UpdateSlot(b)
	end
end

-- the slots the cursor's item fits light up (the game's CURSOR_CHANGED)
local function UpdateFits()
	local can = C_PaperDollInfo and C_PaperDollInfo.CursorCanGoInSlot
	local holding = CursorHasItem and CursorHasItem()
	for _, b in ipairs(slots) do
		if b.fits then
			b.fits:SetShown(holding and can and can(b.id) or false)
		end
	end
end

-- the ranged and ammo slots only for those who have them (C_PaperDollInfo)
function Page.SlotShown(b)
	local info = C_PaperDollInfo
	if b.slotName == "RangedSlot" and info and info.IsRangedSlotShown then
		return info.IsRangedSlotShown() ~= false
	end
	if b.slotName == "AmmoSlot" and info and info.AmmoNeeded then
		return info.AmmoNeeded() ~= false
	end
	return true
end

function Page.ShowSlots()
	for _, b in ipairs(slots) do
		b:SetShown(Page.SlotShown(b))
	end
end

--------------------------------------------------------------------------------
-- the hero: the model on the pedestal (left drag turns, the wheel zooms, the buttons turn and reset), an item
-- dropped on it is worn
--------------------------------------------------------------------------------

local model
local TURN_STEP = math.pi / 8

local function Model_OnUpdate(self)
	local x = GetCursorPosition()
	if self.dragX then
		self.rotation = self.rotation + (x - self.dragX) / 120
		self:SetRotation(self.rotation)
	end
	self.dragX = x
end

local function Model_OnMouseDown(self, button)
	if button == "LeftButton" then
		if CursorHasItem() then
			local can = C_PaperDollInfo and C_PaperDollInfo.CanAutoEquipCursorItem
			if not can or can() then
				AutoEquipCursorItem()
			end
			return
		end
		self.dragX = nil
		self:SetScript("OnUpdate", Model_OnUpdate)
	end
end

local function Model_OnMouseUp(self)
	self:SetScript("OnUpdate", nil)
	self.dragX = nil
end

local function Model_OnWheel(self, delta)
	self.zoom = max(0, min(0.9, (self.zoom or 0) + delta * 0.1))
	self:SetPortraitZoom(self.zoom)
end

local function ResetModel()
	model.rotation, model.zoom = 0, 0
	model:SetRotation(0)
	model:SetPortraitZoom(0)
end

local function BuildModel(book)
	model = CreateFrame("PlayerModel", nil, book)
	Book.Rect(model, MODEL[1], MODEL[2], MODEL[3], MODEL[4])
	model.rotation = 0
	model:EnableMouse(true)
	model:EnableMouseWheel(true)
	model:SetScript("OnMouseDown", Model_OnMouseDown)
	model:SetScript("OnMouseUp", Model_OnMouseUp)
	model:SetScript("OnHide", Model_OnMouseUp)
	model:SetScript("OnMouseWheel", Model_OnWheel)
	model:SetScript("OnReceiveDrag", function()
		if CursorHasItem() then
			AutoEquipCursorItem()
		end
	end)
	-- the three painted round buttons: turn left, turn right, back to the front
	local actions = {
		{ function() model.rotation = model.rotation - TURN_STEP; model:SetRotation(model.rotation) end, "Turn left" },
		{ function() model.rotation = model.rotation + TURN_STEP; model:SetRotation(model.rotation) end, "Turn right" },
		{ ResetModel, "Reset" },
	}
	for i, a in ipairs(actions) do
		local b = CreateFrame("Button", nil, book)
		local r = TURN[i]
		Book.Rect(b, r[1], r[2], r[3], r[4])
		-- (the user in game, 2026-12-04: only a small part in the middle took the click -- the model's frame reaches up
		-- over the buttons' lower half: the buttons above it, the whole painted disc theirs)
		b:SetFrameLevel(model:GetFrameLevel() + 5)
		b:SetScript("OnClick", function()
			MelloUI:PlayUISound("click")
			a[1]()
		end)
		Book.Tip(b, Tr(a[2]))
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
		hl:SetBlendMode("ADD")
	end
end

local function UpdateModel()
	if model then
		model:SetUnit("player")
		model:SetRotation(model.rotation or 0)
		model:SetPortraitZoom(model.zoom or 0)
	end
end

--------------------------------------------------------------------------------
-- the name on the banner and the level line on the plate
--------------------------------------------------------------------------------

local levelText

local function UpdateLevel()
	local level = UnitLevel("player")
	local className, classFile = UnitClass("player")
	local colour = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
	local code = colour and colour.colorStr or "ffffffff"
	local spec
	local si = C_SpecializationInfo
	if si and si.GetSpecialization and si.GetSpecializationInfo then
		local ok, index = pcall(si.GetSpecialization)
		if ok and Num(index) then
			local ok2, _, name = pcall(si.GetSpecializationInfo, index)
			spec = ok2 and Safe.Text(name)
		end
	end
	local text
	-- (on Forever a class has one spec, named as the class: "Level 49 Warrior Warrior" -- then the line without it)
	if spec and spec == className then
		spec = nil
	end
	if spec and PLAYER_LEVEL then
		local ok, s = pcall(string.format, PLAYER_LEVEL, level, code, spec, className or "")
		text = ok and s
	end
	if not text and PLAYER_LEVEL_NO_SPEC then
		local ok, s = pcall(string.format, PLAYER_LEVEL_NO_SPEC, level, code, className or "")
		text = ok and s
	end
	levelText:SetText(text or "")
end

--------------------------------------------------------------------------------
-- the stat boxes
--------------------------------------------------------------------------------

local boxes = {}

local function BoxRow(box, i)
	local row = box.rows[i]
	if row then
		return row
	end
	row = CreateFrame("Frame", nil, box.frame)
	row:SetHeight(Book.U(LINE))
	row.label = Book.Text(row, "GameFontHighlight", "ink")
	row.label:SetPoint("LEFT")
	row.label:SetWordWrap(false)
	row.value = Book.Text(row, "GameFontHighlight", "ink")
	row.value:SetPoint("RIGHT")
	row.value:SetJustifyH("RIGHT")
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(Book.U(20), Book.U(20))
	row.icon:SetPoint("LEFT")
	row:EnableMouse(true)
	row:SetScript("OnEnter", function(self)
		local r = self.data
		if not r then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(r.label or "")
		for _, line in ipairs(r.lines or {}) do
			Book.TipLine(line, "NORMAL_FONT_COLOR")
		end
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", GameTooltip_Hide)
	box.rows[i] = row
	return row
end

local function MakeBox(book, key)
	local b = BOX[key]
	local box = { key = key, rows = {} }
	box.frame = CreateFrame("Frame", nil, book)
	Book.Rect(box.frame, b[1] + PAD_X, b[3] + PAD_TOP, b[2] - PAD_X, b[4] - PAD_BOTTOM)
	box.head = Book.Text(book, "GameFontNormal", "plate")
	box.head:SetPoint("CENTER", book, "TOPLEFT", Book.U((b[1] + b[2]) / 2), -Book.U(b[5]))
	box.head:SetWidth(Book.U(HEAD_W))
	box.head:SetJustifyH("CENTER")   -- (the user, 2026-12-04: "the Header text here, it needs to be centered")
	box.head:SetWordWrap(false)
	boxes[key] = box
	return box
end

local INK_UP, INK_DOWN

local function WriteValue(fs, r)
	if r.secret ~= nil then
		pcall(fs.SetFormattedText, fs, r.fmt or "%s", r.secret)
	else
		fs:SetText(r.text or "")
	end
	if r.mood == 1 then
		fs:SetTextColor(INK_UP[1], INK_UP[2], INK_UP[3])
	elseif r.mood == -1 then
		fs:SetTextColor(INK_DOWN[1], INK_DOWN[2], INK_DOWN[3])
	else
		Book.Ink(fs, "text")
	end
end

-- a group in a box: one row a line; `columns` 2 lays it in two columns (the Resistances in the small box)
local function FillBox(box, group, columns)
	box.head:SetText(group.name)
	Book.Fit(box.head, Book.U(HEAD_W))
	local w = box.frame:GetWidth()
	local colW = columns == 2 and (w - Book.U(10)) / 2 or w
	local avail = box.frame:GetHeight()
	local perCol = columns == 2 and math.ceil(#group.rows / 2) or #group.rows
	local line = min(Book.U(LINE), perCol > 0 and avail / perCol or Book.U(LINE))
	for i, r in ipairs(group.rows) do
		local row = BoxRow(box, i)
		local col = columns == 2 and ((i - 1) % 2) or 0
		local n = columns == 2 and floor((i - 1) / 2) or (i - 1)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", box.frame, "TOPLEFT", col * (colW + Book.U(10)), -n * line)
		row:SetSize(colW, line)
		row.data = r
		row.icon:SetShown(r.icon ~= nil)
		row.label:ClearAllPoints()
		if r.icon then
			row.icon:SetAtlas(r.icon)
			row.label:SetPoint("LEFT", row.icon, "RIGHT", Book.U(4), 0)
		else
			row.label:SetPoint("LEFT")
		end
		row.label:SetText(r.label or "")
		Book.Ink(row.label, "text")
		WriteValue(row.value, r)
		-- the label gives way to its value (Ranged Attack Power beside a four-figure number): it ends at the value's
		-- left by an anchor, the game's own sum (a value written from a secret has a secret width: the user's fight,
		-- 2026-12-04, "attempt to perform arithmetic on a secret number value"); a plain width: the label also
		-- written smaller to fit (Book.Fit), rather than cut
		row.label:SetPoint("RIGHT", row.value, "LEFT", -Book.U(6), 0)
		local vw = Num(row.value:GetStringWidth())
		if vw then
			Book.Fit(row.label, max(colW - (r.icon and Book.U(24) or 0) - vw - Book.U(6), Book.U(20)))
		elseif row.label.SetTextScale then
			row.label:SetTextScale(1)
		end
		row:Show()
	end
	for i = #group.rows + 1, #box.rows do
		box.rows[i]:Hide()
		box.rows[i].data = nil
	end
end

local function UpdateStats()
	local groups = Book.Stats.Groups()
	local general, attributes, weapons, modifiers, resistances, defense =
		groups[1], groups[2], groups[3], groups[4], groups[5], groups[6]
	FillBox(boxes.L1, general)
	FillBox(boxes.L2, attributes)
	FillBox(boxes.L3, weapons)
	FillBox(boxes.R3, defense)
	-- (the tall box: the one of the two with more rows -- Stats.Arrange)
	local tall, small, columns = Book.Stats.Arrange(modifiers, resistances)
	FillBox(boxes.R1, tall)
	FillBox(boxes.R2, small, columns)
end

--------------------------------------------------------------------------------
-- the tabs: Stats, Titles, Equipment Sets (the painted plates over the right page, Book.Button: lit while their page
-- shows). Titles and Equipment Sets show their list where the six boxes are (BookLists.lua; the user in game,
-- 2026-12-04: "Titles and Equipment sets should be their own pages where the stats are"); Stats the boxes again.
--------------------------------------------------------------------------------

local tabs = {}

local function PickTabs()
	local shown = Book.Lists.View() or "stats"
	for key, b in pairs(tabs) do
		b:SetPicked(key == shown)
	end
end

function Page.SetView(key)
	Book.Lists.Show(key ~= "stats" and key or nil)
	PickTabs()
end

local function BuildTabs(book)
	for _, tab in ipairs(TABS) do
		local key = tab[1]
		tabs[key] = Book.Button(book, tab[2], tab[3], function()
			Page.SetView(key)
		end, Tr(tab[3]), Tr(tab[4]))
	end
	PickTabs()
end

--------------------------------------------------------------------------------
-- the page's life: built on its first show, heard only while shown, one refresh for a burst of events
--------------------------------------------------------------------------------

function Page.Build(book)
	INK_UP = { MelloUI.QuestInk.InkOf(Colour("GREEN_FONT_COLOR")) }
	INK_DOWN = { MelloUI.QuestInk.InkOf(Colour("RED_FONT_COLOR")) }
	levelText = Book.Text(book, "GameFontNormal", "plate")
	Book.Rect(levelText, LEVEL[1], LEVEL[2], LEVEL[3], LEVEL[4])
	levelText:SetJustifyH("CENTER")
	levelText:SetJustifyV("MIDDLE")
	BuildSlots(book)
	-- Enchant Marks (Reminders' cogs on the game's character window, its one system): on the book's slots too
	local marks = rawget(MelloUI, "EnchantMarks")
	if marks then
		local buttons, corners, grab = {}, {}, {}
		for _, b in ipairs(slots) do
			buttons[b.id], corners[b.id], grab[b.id] = b, MARK_CORNER[b.side], MARK_GRAB[b.side]
		end
		marks.Attach("book", Book.frame, buttons, corners, MARK_SIZE, grab)
	end
	BuildModel(book)
	for key in pairs(BOX) do
		MakeBox(book, key)
	end
	Book.Lists.Build(book)
	BuildTabs(book)
end

Page.EVENTS = {
	"PLAYER_EQUIPMENT_CHANGED", "ITEM_LOCK_CHANGED", "UPDATE_INVENTORY_ALERTS", "UNIT_INVENTORY_CHANGED",
	"BAG_UPDATE_COOLDOWN", "CURSOR_CHANGED", "UPDATE_INVENTORY_DURABILITY", "MERCHANT_UPDATE", "UNIT_MODEL_CHANGED",
	"UNIT_NAME_UPDATE", "PLAYER_PVP_RANK_CHANGED", "PLAYER_LEVEL_UP", "KNOWN_TITLES_UPDATE",
	"EQUIPMENT_SETS_CHANGED", "MODIFIER_STATE_CHANGED",
}
for _, e in ipairs(Book.Stats.EVENTS) do
	Page.EVENTS[#Page.EVENTS + 1] = e
end

function Page.Refresh(what)
	if what == "all" or what.slots then
		UpdateSlots()
		UpdateFits()
	end
	if what == "all" or what.model then
		UpdateModel()
	end
	if what == "all" or what.name then
		Book.UpdateName()   -- (the banner's, every page's: Book.lua)
		UpdateLevel()
	end
	if what == "all" or what.stats then
		UpdateStats()
	end
	-- (the list shown, if one: the titles and the sets change with the same events)
	Book.Lists.Refresh()
end

-- which part an event asks for (Book.lua batches them into one Refresh a frame later)
function Page.Wants(event, unit)
	if unit and unit ~= "player" and (event:find("^UNIT_")) then
		return nil
	end
	if event == "CURSOR_CHANGED" then
		UpdateFits()
		return nil
	end
	if event == "MODIFIER_STATE_CHANGED" then
		-- (Alt over a slot opens its flyout, let go closes one not kept open: BookFlyout.lua)
		if Book.Flyout then
			Book.Flyout.Modifier()
		end
		for _, b in ipairs(slots) do
			if b.hovered then
				Slot.Tooltip(b)
			end
		end
		return nil
	end
	if event == "PLAYER_REGEN_DISABLED" then
		return nil
	end
	if event == "PLAYER_REGEN_ENABLED" then
		return "stats"   -- (the rows read plain again after a fight: BookStats.lua's header)
	end
	if event == "UNIT_MODEL_CHANGED" then
		return "model"
	end
	if event == "UNIT_NAME_UPDATE" or event == "PLAYER_PVP_RANK_CHANGED" or event == "PLAYER_LEVEL_UP"
		or event == "KNOWN_TITLES_UPDATE" then
		return "name"
	end
	if event == "PLAYER_EQUIPMENT_CHANGED" then
		return "slots", "stats", "model"
	end
	if event == "ITEM_LOCK_CHANGED" or event == "UPDATE_INVENTORY_ALERTS" or event == "UNIT_INVENTORY_CHANGED"
		or event == "BAG_UPDATE_COOLDOWN" or event == "MERCHANT_UPDATE" then
		return "slots"
	end
	if event == "UPDATE_INVENTORY_DURABILITY" then
		return "slots", "stats"
	end
	return "stats"
end

-- (the page turned away from while the book stays open: told as a hide, the marks' list closed)
local function MarksChanged()
	local marks = rawget(MelloUI, "EnchantMarks")
	if marks and Book.frame then
		marks.Changed(Page.frame and not Page.frame:IsShown() and Page.frame or Book.frame)
	end
end

function Page.OnShow()
	Page.ShowSlots()
	HearContext(true)
	Book.Lists.PageShown(true)
	Page.Refresh("all")
	MarksChanged()
end

function Page.OnHide()
	HearContext(false)
	Book.Lists.PageShown(false)
	MarksChanged()
end
