--------------------------------------------------------------------------------
-- MelloUI Book - the Character page's equipment flyout
--
-- (2.1.116; the user, 2026-12-04: "when you click on equipment sets, usually a arrow appears next to the equiped
-- gear, and you can click it and it gives you options to switch the piece with something you already have in your
-- bags"; the plan docs/plans/book-flyout.md, everything the game's does in docs/plans/book-character-parity.md B3)
-- The game's flyout (Camelot EquipmentFlyout.lua, PaperDollFrame.lua) the book's way: its own frame and art, the
-- game's EquipmentFlyoutFrame never called (its functions write keys on the game's frames, the EquipmentManager_*
-- ones the game's EQUIPMENTMANAGER_* tables: CLAUDE.md rule 1).
--   Alt over a slot (the game's SHOWITEMFLYOUT) opens the slot's tray while Alt is held; with Equipment Sets shown an
--   arrow beside each slot (not Ammo) opens it and keeps it open until clicked again. The columns' arrows sit on
--   their outer edge (the painted Wrist and Trinket 2 slots touch the weapon row: no room on the model's side), the
--   weapons' above them; the left column's tray opens to the right, the right column's to the left, the weapons' up.
--   The tray: Place in Bags (a worn piece), Ignore / Include this slot (a set picked, or a new set's name being
--   typed), then what fits the slot from the bags and the other worn slots (GetInventoryItemsForSlot, by place), 5 a
--   row, 4 rows a page, Previous / Next past 20. A click wears the piece (in a fight only the main hand, off hand and
--   ranged, as the game's), Place in Bags takes the worn one off into the first free plain bag slot, Ignore / Include
--   marks the slot for the set's save (BookLists.lua keeps the marks). A tray kept open closes after a click.
--   Art (flyout.tga, its note in Workspace/BuildData/output/ai_art/book_oldschool/book_flyout_pieces.json): every
--   item in the Character page's own slot frame, Previous / Next on its own tab plate (memory book-one-frame);
--   ChatGPT's arrows, tray, action pictures and gold ring. Made on first use; hears BAG_UPDATE and
--   UNIT_INVENTORY_CHANGED only while a tray shows; Alt let go comes with the page's MODIFIER_STATE_CHANGED.
--
--   Flyout.Show(slot[, lock]) / Flyout.Hide() / Flyout.Toggle(slot)   slot: a book slot button (BookCharacter.lua)
--   Flyout.SlotEnter(slot)  a slot's OnEnter (Alt held: its tray)
--   Flyout.Modifier()       the page's MODIFIER_STATE_CHANGED
--   Flyout.Arrows(on)       the arrows, shown with the Equipment Sets view (BookLists.lua)
--   Flyout.Marks()          the slots' leave-out marks drawn again (BookLists.lua, the marks changed)
--   Flyout.TipOwner()       a slot's tooltip anchored at the tray while one shows (true), as the game's
--   Flyout.Nine(frame, k)   the tray's painting on a frame (the Spellbook's spell flyout shares it: BookSpells.lua)
--   Flyout.Open()           the slot whose tray shows, or nil; Flyout.Holds(c): c is a part of the tray
--   Flyout.PadFirst() / Flyout.PadShoulders()   the pad (BookPad.lua): the tray's first piece; its pages on LB / RB
--   Flyout.List(id, out)    the tray's entries for slot id, the specials first        (the tests)
--   Flyout.Use(loc)         a click on an entry of the open tray                        (the tests)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Flyout)")
local Num = MelloUI.Safe.Number
local Book = MelloUI.Book

local Flyout = {}
Book.Flyout = Flyout

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

-- the atlas (picture px: the book's textures are 1:1 with its painting)
local ART = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\flyout.tga"
local ART_W, ART_H = 512, 512
local PIECE = {
	tray = { 0, 0, 349, 96 }, slot = { 0, 98, 87, 176 }, ring = { 89, 98, 180, 179 }, plate = { 182, 98, 345, 142 },
	into = { 347, 98, 422, 166 }, ignore = { 0, 181, 75, 249 }, undo = { 77, 181, 152, 249 },
	side = { 154, 181, 188, 237 }, side_lit = { 190, 181, 224, 237 }, side_open = { 226, 181, 260, 237 },
	side_down = { 262, 181, 296, 237 },
	up = { 0, 251, 64, 276 }, up_lit = { 66, 251, 130, 276 }, up_open = { 132, 251, 196, 276 },
	up_down = { 198, 251, 262, 276 },
}
local CORNER = 22            -- the tray's corners kept whole (its brass caps), the rails and middle stretched
local ITEM_W, ITEM_H = 87, 78
local WELL = { 6, 6, 81, 74 } -- the slot frame's dark well, where the icon goes
local GAP, PAD, NAV_H = 8, 20, 54
local PER_ROW, ROWS = 5, 4
local PER_PAGE = PER_ROW * ROWS
local FRAME_OUT = 6           -- the painted slot frame round a book slot's rect
local SIDE_GAP, UP_GAP = 4, 8 -- the frame to a column's arrow; a weapon's top to its arrow
local SIDE_W, SIDE_H, UP_W, UP_H = 34, 56, 64, 25
local RING_PAD = 2            -- the ring's glow round the slot frame
local PLATE_RIM = { 4, 1, 159, 43 }  -- the tab plate's painted rim inside its cut (the Stats plate, 155 x 42)
local MARK_A = 0.55           -- the leave-out picture over a slot the set leaves out
local QUALITY_EDGE = 4        -- as the book's slots
local EDGE = 0.07             -- an icon's own painted edge, trimmed

-- the game's places (Constants.lua; GetInventoryItemsForSlot's keys) and its three special entries
local LOC_PLAYER, LOC_BAGS, LOC_BANK = 0x100000, 0x200000, 0x400000
local PLACE_IN_BAGS, IGNORE, UNIGNORE = 0xFFFFFFFF, 0xFFFFFFFE, 0xFFFFFFFD
local SPECIAL = { [PLACE_IN_BAGS] = "into", [IGNORE] = "ignore", [UNIGNORE] = "undo" }
local SPECIAL_TIP = {
	[PLACE_IN_BAGS] = { "EQUIPMENT_MANAGER_PLACE_IN_BAGS", "Place In Bags" },
	[IGNORE] = { "EQUIPMENT_MANAGER_IGNORE_SLOT", "Ignore This Slot" },
	[UNIGNORE] = { "EQUIPMENT_MANAGER_UNIGNORE_SLOT", "Include This Slot" },
}
local AMMO = 0
local IN_FIGHT = { [16] = true, [17] = true, [18] = true }   -- (the game's INVSLOTS_EQUIPABLE_IN_COMBAT)

local tray, ring, prev, next_
local items = {}
local plates = {}
local arrows
local list, found = {}, {}
local open                    -- the slot whose tray shows
local locked                  -- opened by its arrow: stays until the arrow is clicked again
local page = 1
local pages = 1               -- the open tray's pages
local arrowsOn = false

local function G(name, fallback)
	local v = rawget(_G, name)
	return v ~= nil and v or fallback
end

local function Colour(name)
	local c = rawget(_G, name)
	if c and c.GetRGB then
		return c:GetRGB()
	end
	return 1, 1, 1
end

local function Art(t, name, mirror)
	local p = PIECE[name]
	t:SetTexture(ART)
	local x0, x1 = p[1] / ART_W, p[3] / ART_W
	if mirror then
		x0, x1 = x1, x0
	end
	t:SetTexCoord(x0, x1, p[2] / ART_H, p[4] / ART_H)
end

-- the slot frame for an item another page shows (the PvP page's rewards): its piece on t; its size and its dark well
-- (picture px of the piece)
function Flyout.Slot(t)
	Art(t, "slot")
end
Flyout.SLOT_W, Flyout.SLOT_H, Flyout.WELL = ITEM_W, ITEM_H, WELL

--------------------------------------------------------------------------------
-- what the tray lists (the game's EquipmentFlyout_Show with PaperDollFrameItemFlyout_PostGetItems)
--------------------------------------------------------------------------------

-- a place GetInventoryItemsForSlot gave: worn (or a bank slot), or a bag and its slot (EquipmentManager_GetLocationData,
-- by arithmetic)
local function Decode(loc)
	local bags = floor(loc / LOC_BAGS) % 2 == 1
	local bank = floor(loc / LOC_BANK) % 2 == 1
	local low = loc % LOC_PLAYER
	if bags then
		local bag = floor(low / 256)
		if bank then
			bag = bag + G("ITEM_INVENTORY_BANK_BAG_OFFSET", G("NUM_TOTAL_EQUIPPED_BAG_SLOTS", 4))
		end
		return true, bag, low % 256
	end
	return false, nil, low
end
Flyout.Decode = Decode

local function Marking()
	local L = Book.Lists
	return L and L.CanMark and L.CanMark()
end

function Flyout.List(id, out)
	wipe(out)
	wipe(found)
	local get = rawget(_G, "GetInventoryItemsForSlot")
	if get then
		pcall(get, id, found)
	end
	for loc in pairs(found) do
		-- (the piece worn in this slot left out)
		if type(loc) == "number" and loc - id ~= LOC_PLAYER then
			out[#out + 1] = loc
		end
	end
	table.sort(out)       -- by place: worn, the backpack, the bags, the bank, its bags
	if Marking() then
		table.insert(out, 1, Book.Lists.Marked(id) and UNIGNORE or IGNORE)
	end
	if GetInventoryItemTexture("player", id) ~= nil then
		table.insert(out, 1, PLACE_IN_BAGS)
	end
	return out
end

--------------------------------------------------------------------------------
-- what a click does (the game's PaperDollFrameItemFlyoutButton_OnClick and its EquipmentManager_* steps, our own)
--------------------------------------------------------------------------------

local function Fail(name, fallback)
	MelloUI:Announce(G(name, fallback), "fail")
end

-- a plain bag's first free slot (the game's: only bags of type 0)
local function FreeSlot(bag)
	local C = C_Container
	local ok, _, kind = pcall(C.GetContainerNumFreeSlots, bag)
	if not ok or Num(kind) ~= 0 then
		return nil
	end
	local first
	local ok2, free = pcall(C.GetContainerFreeSlots, bag)
	for _, s in ipairs(ok2 and free or {}) do
		s = Num(s)
		if s then
			first = min(first or s, s)
		end
	end
	return first
end

local function AtBank()
	local P, E = rawget(_G, "C_PlayerInteractionManager"), rawget(_G, "Enum")
	local banker = E and E.PlayerInteractionType and E.PlayerInteractionType.Banker
	if not (P and P.IsInteractingWithNpcOfType and banker) then
		return false
	end
	local ok, on = pcall(P.IsInteractingWithNpcOfType, banker)
	return ok and on == true
end

local function BankBags()
	local B, E = rawget(_G, "C_Bank"), rawget(_G, "Enum")
	if B and B.FetchNumPurchasedBankTabs and E and E.BankType then
		local ok, n = pcall(B.FetchNumPurchasedBankTabs, E.BankType.Character)
		if ok and Num(n) then
			return n
		end
	end
	return G("NUM_BANKBAGSLOTS", 0)
end

-- the worn piece into the first free plain bag slot: the backpack, the bags, the bank's while it is open
local function PutAway(id)
	if not GetInventoryItemID("player", id) then
		return
	end
	ClearCursor()
	PickupInventoryItem(id)
	if not CursorHasItem() then
		return
	end
	if FreeSlot(0) then
		PutItemInBackpack()
		return
	end
	local bags = G("NUM_TOTAL_EQUIPPED_BAG_SLOTS", G("NUM_BAG_SLOTS", 4))
	for bag = 1, bags do
		if FreeSlot(bag) then
			PutItemInBag(bag + G("CONTAINER_BAG_OFFSET", 30))
			return
		end
	end
	if AtBank() then
		for bag = bags + 1, bags + BankBags() do
			local s = FreeSlot(bag)
			if s then
				C_Container.PickupContainerItem(bag, s)
				return
			end
		end
	end
	ClearCursor()
	Fail("ERR_EQUIPMENT_MANAGER_BAGS_FULL", "Equipment swap failed. Inventory is full.")
end

-- the piece at `loc` into slot `id`: from a bag, or swapped with another worn slot
local function Wear(loc, id)
	local bags, bag, slot = Decode(loc)
	ClearCursor()
	if not bags and slot == id then
		return
	end
	if bags then
		C_Container.PickupContainerItem(bag, slot)
	else
		PickupInventoryItem(slot)
	end
	if not CursorHasItem() then
		return
	end
	local can = C_PaperDollInfo and C_PaperDollInfo.CursorCanGoInSlot
	if not (can and can(id)) or IsInventoryItemLocked(id) then
		ClearCursor()
		return
	end
	PickupInventoryItem(id)
end

local Fill

function Flyout.Use(loc)
	local slot = open
	if not (slot and loc) then
		return
	end
	local id = slot.id
	if loc == IGNORE or loc == UNIGNORE then
		MelloUI:PlayUISound("check_on")
		Book.Lists.Mark(id, loc == IGNORE)
	else
		local fight = UnitAffectingCombat("player")
		if fight and not G("INVSLOTS_EQUIPABLE_IN_COMBAT", IN_FIGHT)[id] then
			Fail("ERR_CLIENT_LOCKED_OUT", "You can't do that right now.")
			return
		end
		if loc == PLACE_IN_BAGS then
			PutAway(id)
		else
			Wear(loc, id)
		end
	end
	if locked then
		Flyout.Hide()
	elseif tray and tray:IsShown() then
		Fill()
	end
end

--------------------------------------------------------------------------------
-- the tray's entries: the book's slot frame, the icon in its well, the quality's edge, count and cooldown
--------------------------------------------------------------------------------

local function TipOwner()
	if tray and tray:IsShown() then
		GameTooltip:SetOwner(tray, "ANCHOR_RIGHT", 6, -tray:GetHeight() - 6)
		return true
	end
end
Flyout.TipOwner = TipOwner

local function Item_OnEnter(self)
	local loc = self.loc
	if not loc then
		return
	end
	local tip = SPECIAL_TIP[loc]
	if tip then
		TipOwner()
		GameTooltip:SetText(G(tip[1], tip[2]), Colour("HIGHLIGHT_FONT_COLOR"))
		GameTooltip:Show()
		return
	end
	-- (the side of the game's screen it stands on: the tooltip away from the edge, as the game's)
	local left, _, width = MelloUI:PlayArea()
	local right = (self:GetRight() or 0) * self:GetEffectiveScale() / UIParent:GetEffectiveScale()
	GameTooltip:SetOwner(self, right < left + width / 2 and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
	local bags, bag, slot = Decode(loc)
	if bags then
		GameTooltip:SetBagItem(bag, slot)
	else
		GameTooltip:SetInventoryItem("player", slot)
	end
	local compare = rawget(_G, "GameTooltip_ShowCompareItem")
	if compare then
		pcall(compare, GameTooltip)
	end
	GameTooltip:Show()
end

local function Item_OnClick(self)
	local loc = self.loc
	if not loc then
		return
	end
	if IsModifiedClick() and not SPECIAL[loc] then
		local bags, bag, slot = Decode(loc)
		local link
		if bags then
			link = C_Container.GetContainerItemLink(bag, slot)
		else
			link = GetInventoryItemLink("player", slot)
		end
		if link then
			HandleModifiedItemClick(link)
		end
		return
	end
	Flyout.Use(loc)
end

local function Crop(t)
	local aspect = (WELL[3] - WELL[1]) / (WELL[4] - WELL[2])
	local h = (1 - 2 * EDGE) / max(aspect, 1)
	local w = (1 - 2 * EDGE) * min(aspect, 1)
	t:SetTexCoord(0.5 - w / 2, 0.5 + w / 2, 0.5 - h / 2, 0.5 + h / 2)
end

local function MakeItem(i)
	local b = CreateFrame("Button", nil, tray)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.frame = b:CreateTexture(nil, "BACKGROUND")
	b.frame:SetAllPoints()
	Art(b.frame, "slot")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	Book.Rect(b.icon, WELL[1], WELL[2], WELL[3], WELL[4], b)
	b.edges = {}
	local e = Book.U(QUALITY_EDGE)
	for k, side in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, -e, "h" }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, e, "h" },
		{ "TOPLEFT", "BOTTOMLEFT", e, 0, "v" }, { "TOPRIGHT", "BOTTOMRIGHT", -e, 0, "v" } }) do
		local t = b:CreateTexture(nil, "OVERLAY", nil, 2)
		t:SetPoint(side[1], b.icon)
		t:SetPoint(side[2], b.icon)
		if side[5] == "h" then
			t:SetHeight(e)
		else
			t:SetWidth(e)
		end
		t:Hide()
		b.edges[k] = t
	end
	b.glow = b:CreateTexture(nil, "OVERLAY", nil, 1)
	b.glow:SetAllPoints(b.icon)
	b.glow:SetAtlas("bags-glow-white")
	b.glow:SetBlendMode("ADD")
	b.glow:Hide()
	b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cooldown:SetAllPoints(b.icon)
	b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.count:SetPoint("BOTTOMRIGHT", b.icon, -2, 2)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b.icon)
	hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	hl:SetBlendMode("ADD")
	Perf.SetScript(b, "OnEnter", Item_OnEnter)
	Perf.SetScript(b, "OnLeave", GameTooltip_Hide)
	Perf.SetScript(b, "OnClick", Item_OnClick)
	items[i] = b
	return b
end

local function Quality(b, q)
	local qc = q and q >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] or nil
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

local function DrawItem(b, loc)
	b.loc = loc
	local special = SPECIAL[loc]
	if special then
		Art(b.icon, special)
		b.icon:SetVertexColor(1, 1, 1)
		Quality(b, nil)
		b.count:SetText("")
		b.cooldown:Hide()
		return
	end
	local bags, bag, slot = Decode(loc)
	local tex, count, q, dur, most, start, duration, enable
	if bags then
		local info = C_Container.GetContainerItemInfo(bag, slot)
		if info then
			tex, count, q = info.iconFileID, info.stackCount, info.quality
		end
		start, duration, enable = C_Container.GetContainerItemCooldown(bag, slot)
		dur, most = C_Container.GetContainerItemDurability(bag, slot)
	else
		tex = GetInventoryItemTexture("player", slot)
		count = GetInventoryItemCount("player", slot)
		q = GetInventoryItemQuality("player", slot)
		start, duration, enable = GetInventoryItemCooldown("player", slot)
		dur, most = GetInventoryItemDurability(slot)
	end
	b.icon:SetTexture(tex or (open and open.emptyTexture))
	Crop(b.icon)
	if Num(most) and Num(dur) == 0 then
		b.icon:SetVertexColor(Colour("RED_FONT_COLOR"))
	else
		b.icon:SetVertexColor(1, 1, 1)
	end
	Quality(b, Num(q))
	count = Num(count)
	b.count:SetText(count and count > 1 and count or "")
	if CooldownFrame_Set and start then
		CooldownFrame_Set(b.cooldown, start, duration, enable)
	else
		b.cooldown:Hide()
	end
end

--------------------------------------------------------------------------------
-- the tray: where it opens, its size, the page shown
--------------------------------------------------------------------------------

local function ArrowPlace(slot)
	local r = slot.rect
	if slot.side == "L" then
		return r[1] - FRAME_OUT - SIDE_GAP - SIDE_W, (r[2] + r[4]) / 2 - SIDE_H / 2
	elseif slot.side == "R" then
		return r[3] + FRAME_OUT + SIDE_GAP, (r[2] + r[4]) / 2 - SIDE_H / 2
	end
	return (r[1] + r[3]) / 2 - UP_W / 2, r[2] - UP_GAP - UP_H
end

-- the tray's painting on `frame` at `k` times the picture (1: the gear tray's; the Spellbook's spell flyout 0.8): its
-- corners whole, its rails and middle stretched, each piece fixed to the frame's edges, so it follows the frame's size
-- (the spell flyout's is set by secure code in a fight); the nine textures
function Flyout.Nine(frame, k)
	local p, c = PIECE.tray, CORNER
	local xs, ys = { p[1], p[1] + c, p[3] - c, p[3] }, { p[2], p[2] + c, p[4] - c, p[4] }
	local cu = Book.U(c * (k or 1))
	local nine = {}
	for j = 1, 3 do
		for i = 1, 3 do
			local t = frame:CreateTexture(nil, "BACKGROUND")
			t:SetTexture(ART)
			t:SetTexCoord(xs[i] / ART_W, xs[i + 1] / ART_W, ys[j] / ART_H, ys[j + 1] / ART_H)
			local h0, h1 = i == 3 and "RIGHT" or "LEFT", i == 1 and "LEFT" or "RIGHT"
			local v0, v1 = j == 3 and "BOTTOM" or "TOP", j == 1 and "TOP" or "BOTTOM"
			t:SetPoint("TOPLEFT", frame, v0 .. h0, i == 2 and cu or i == 3 and -cu or 0, j == 2 and -cu or j == 3 and cu or 0)
			t:SetPoint("BOTTOMRIGHT", frame, v1 .. h1, i == 1 and cu or i == 2 and -cu or 0,
				j == 1 and -cu or j == 2 and cu or 0)
			nine[#nine + 1] = t
		end
	end
	return nine
end

local function ArrowLook(a)
	local state = ""
	if a.held then
		state = "_down"
	elseif locked and open == a.slot then
		state = "_open"
	elseif a.over then
		state = "_lit"
	end
	Art(a.face, (a.slot.side == "F" and "up" or "side") .. state, a.slot.side == "R")
end

local function ArrowLooks()
	for _, a in ipairs(arrows or {}) do
		ArrowLook(a)
	end
end

function Fill()
	local slot = open
	if not slot then
		return
	end
	Flyout.List(slot.id, list)
	local total = #list
	if total == 0 then
		tray:Hide()
		return
	end
	pages = ceil(total / PER_PAGE)
	page = max(1, min(page, pages))
	local first = (page - 1) * PER_PAGE
	local n = page == pages and total - first or PER_PAGE
	-- (past the first page the tray keeps a full page's size: the bar under it stays put)
	local shown = page == 1 and n or PER_PAGE
	local cols, rows = min(shown, PER_ROW), ceil(shown / PER_ROW)
	local w = 2 * PAD + cols * ITEM_W + (cols - 1) * GAP
	local h = 2 * PAD + rows * ITEM_H + (rows - 1) * GAP + (pages > 1 and NAV_H or 0)
	local r = slot.rect
	local x, y
	if slot.side == "L" then
		x, y = r[3] + FRAME_OUT + SIDE_GAP, r[2] - PAD + FRAME_OUT
	elseif slot.side == "R" then
		x, y = r[1] - FRAME_OUT - SIDE_GAP - w, r[2] - PAD + FRAME_OUT
	else
		local ax, ay = ArrowPlace(slot)
		x, y = ax, ay - 2 - h
	end
	Book.Rect(tray, x, y, x + w, y + h)
	for i = 1, max(n, #items) do
		local b = items[i] or MakeItem(i)
		if i <= n then
			local cx = PAD + ((i - 1) % PER_ROW) * (ITEM_W + GAP)
			local cy = PAD + floor((i - 1) / PER_ROW) * (ITEM_H + GAP)
			Book.Rect(b, cx, cy, cx + ITEM_W, cy + ITEM_H, tray)
			DrawItem(b, list[first + i])
			b:Show()
			if b:IsMouseOver() then
				Item_OnEnter(b)
			end
		else
			b.loc = nil
			b:Hide()
		end
	end
	local nav = pages > 1
	local pw, ph = PIECE.plate[3] - PIECE.plate[1], PIECE.plate[4] - PIECE.plate[2]
	local ny = h - PAD - ph + 4
	for k, px in ipairs({ PAD, w - PAD - pw }) do
		Book.Rect(plates[k], px + PLATE_RIM[1], ny + PLATE_RIM[2], px + PLATE_RIM[3], ny + PLATE_RIM[4], tray)
		plates[k]:SetShown(nav)
	end
	prev:SetEnabled(page > 1)
	next_:SetEnabled(page < pages)
	Book.Rect(ring, r[1] - FRAME_OUT - RING_PAD, r[2] - FRAME_OUT - RING_PAD, r[3] + FRAME_OUT + RING_PAD,
		r[4] + FRAME_OUT + RING_PAD)
	tray:Show()
	ArrowLooks()
end

local function Turn(delta)
	page = page + delta
	Fill()
end

local function Refill()
	if tray and tray:IsShown() then
		Fill()
	end
end

local function Tray_OnEvent()
	MelloUI.Schedule:NextFrame("MelloUI_Book (Flyout)", Refill)
end

local function Tray_OnShow(self)
	self:RegisterEvent("BAG_UPDATE")
	self:RegisterEvent("UNIT_INVENTORY_CHANGED")
	if Book.Pad and Book.Pad.Steps then
		Book.Pad.Steps(true)   -- (the pad's B closes the tray now)
	end
end

local function Tray_OnHide(self)
	self:UnregisterAllEvents()
	local was = open
	open, locked = nil, nil
	ArrowLooks()
	if GameTooltip:IsOwned(self) then
		GameTooltip_Hide()
	end
	if Book.Pad and Book.Pad.Steps then
		Book.Pad.Steps(false, was)   -- (the pad: B the book's again, the focus back on the slot)
	end
end

local function Build()
	if tray then
		return
	end
	-- (on the Character page's own holder: turned away from with it)
	local book = Book.Pages.character.frame or Book.frame
	tray = CreateFrame("Frame", nil, book)
	tray:SetFrameLevel(book:GetFrameLevel() + 40)
	tray:EnableMouse(true)
	tray:SetClampedToScreen(true)
	tray:Hide()
	tray.nine = Flyout.Nine(tray, 1)
	-- Previous and Next: each on a holder of its own (the button's lit and pressed pieces are laid from it, so they
	-- move with it), the tab plate round the button's painted rim
	local rim = { 0, 0, PLATE_RIM[3] - PLATE_RIM[1], PLATE_RIM[4] - PLATE_RIM[2] }
	local pw, ph = PIECE.plate[3] - PIECE.plate[1], PIECE.plate[4] - PIECE.plate[2]
	for k, step in ipairs({ -1, 1 }) do
		local holder = CreateFrame("Frame", nil, tray)
		local plate = holder:CreateTexture(nil, "BORDER")
		Art(plate, "plate")
		Book.Rect(plate, -PLATE_RIM[1], -PLATE_RIM[2], pw - PLATE_RIM[1], ph - PLATE_RIM[2], holder)
		holder.button = Book.Button(holder, rim, k == 1 and G("PREV", "Previous") or G("NEXT", "Next"), function()
			Turn(step)
		end, nil, nil, holder)
		holder.button:SetAllPoints()
		plates[k] = holder
	end
	prev, next_ = plates[1].button, plates[2].button
	ring = tray:CreateTexture(nil, "OVERLAY")
	Art(ring, "ring")
	Perf.SetScript(tray, "OnEvent", Tray_OnEvent)
	Perf.SetScript(tray, "OnShow", Tray_OnShow)
	Perf.SetScript(tray, "OnHide", Tray_OnHide)
end

--------------------------------------------------------------------------------
-- opening and closing (the game's EquipmentFlyout_UpdateFlyout, EquipmentFlyout_OnUpdate, the popout's click)
--------------------------------------------------------------------------------

function Flyout.Show(slot, lock)
	if not (slot and slot.id ~= AMMO and Book.frame) then
		return
	end
	Build()
	if open ~= slot then
		page = 1
	end
	open, locked = slot, lock and true or nil
	Fill()
end

function Flyout.Hide()
	if tray then
		tray:Hide()
	end
end

function Flyout.Open()
	return tray and tray:IsShown() and open or nil
end

-- c is a part of the tray (a piece, Previous, Next)
function Flyout.Holds(c)
	local f = c
	while f and tray do
		if f == tray then
			return true
		end
		f = f:GetParent()
	end
	return false
end

-- (the pad, BookPad.lua; docs/plans/book-gamepad.md: the game's flyout with a pad -- the D-pad walks the pieces, A
-- wears one, LB / RB turn its pages, B closes it) the tray's first piece; its pages on the shoulders (Previous and
-- Next their coins' places, no stops), the focus on the first piece of the page turned to
function Flyout.PadFirst()
	local b = tray and tray:IsShown() and items[1]
	return b and b:IsShown() and b or nil
end

local padSpec
function Flyout.PadShoulders()
	if not (tray and tray:IsShown() and pages > 1) then
		return nil
	end
	if not padSpec then
		padSpec = { skip = {}, focus = Flyout.PadFirst }
		function padSpec.step(step)
			local to = page + step
			if to < 1 or to > pages then
				return false
			end
			Turn(step)
			return true
		end
	end
	padSpec.first, padSpec.last = prev, next_
	padSpec.skip[prev], padSpec.skip[next_] = true, true
	return padSpec
end

function Flyout.Toggle(slot)
	MelloUI:PlayUISound("check_on")
	if locked and open == slot and tray:IsShown() then
		Flyout.Hide()
	else
		Flyout.Show(slot, true)
	end
end

local function Alt()
	return IsModifiedClick("SHOWITEMFLYOUT") and true or false
end

function Flyout.SlotEnter(slot)
	if slot.id == AMMO then
		return
	end
	local mine = tray and tray:IsShown() and open == slot
	if Alt() and not mine then
		Flyout.Show(slot)
	elseif mine and not locked and not Alt() then
		Flyout.Hide()
	end
end

function Flyout.Modifier()
	if Alt() then
		local page_ = Book.Pages.character
		for _, b in ipairs(page_ and page_.slots or {}) do
			if b.hovered and b:IsVisible() then
				Flyout.SlotEnter(b)
				return
			end
		end
	elseif tray and tray:IsShown() and not locked then
		Flyout.Hide()
	end
end

--------------------------------------------------------------------------------
-- the arrows (with Equipment Sets shown) and the slots' leave-out marks
--------------------------------------------------------------------------------

local function Arrow_OnEnter(self)
	self.over = true
	ArrowLook(self)
end

local function Arrow_OnLeave(self)
	self.over, self.held = nil, nil
	ArrowLook(self)
end

local function Arrow_OnMouseDown(self)
	self.held = true
	ArrowLook(self)
end

local function Arrow_OnMouseUp(self)
	self.held = nil
	ArrowLook(self)
end

local function Arrow_OnClick(self)
	Flyout.Toggle(self.slot)
end

local function MakeArrows()
	arrows = {}
	local page_ = Book.Pages.character
	for _, slot in ipairs(page_ and page_.slots or {}) do
		if slot.id ~= AMMO and slot.rect then
			local a = CreateFrame("Button", nil, page_.frame or Book.frame)
			a.slot = slot
			local Pad = rawget(MelloUI, "Gamepad")
			if Pad and Pad.Skip then
				Pad.Skip(a)   -- (no stop: the pad's A on the slot opens its tray, as the game's)
			end
			local x, y = ArrowPlace(slot)
			local w, h = SIDE_W, SIDE_H
			if slot.side == "F" then
				w, h = UP_W, UP_H
			end
			Book.Rect(a, x, y, x + w, y + h)
			a:SetFrameLevel(slot:GetFrameLevel())
			a.face = a:CreateTexture(nil, "ARTWORK")
			a.face:SetAllPoints()
			Perf.SetScript(a, "OnEnter", Arrow_OnEnter)
			Perf.SetScript(a, "OnLeave", Arrow_OnLeave)
			Perf.SetScript(a, "OnMouseDown", Arrow_OnMouseDown)
			Perf.SetScript(a, "OnMouseUp", Arrow_OnMouseUp)
			Perf.SetScript(a, "OnClick", Arrow_OnClick)
			ArrowLook(a)
			arrows[#arrows + 1] = a
		end
	end
end

function Flyout.Arrows(on)
	arrowsOn = on and true or false
	if arrowsOn and not arrows and Book.frame then
		MakeArrows()
	end
	for _, a in ipairs(arrows or {}) do
		a:SetShown(arrowsOn and a.slot:IsShown())
	end
	if not arrowsOn and locked then
		Flyout.Hide()
	end
	Flyout.Marks()
end

function Flyout.Marks()
	local L = Book.Lists
	local page_ = Book.Pages.character
	for _, b in ipairs(page_ and page_.slots or {}) do
		local on = L and L.Marked and L.Marked(b.id) or false
		if on and not b.leaveOut then
			b.leaveOut = b:CreateTexture(nil, "OVERLAY", nil, 4)
			b.leaveOut:SetAllPoints()
			Art(b.leaveOut, "ignore")
			b.leaveOut:SetAlpha(MARK_A)
		end
		if b.leaveOut then
			b.leaveOut:SetShown(on)
		end
	end
	Refill()
end
