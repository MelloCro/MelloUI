--------------------------------------------------------------------------------
-- MelloUI Book - the Character page's Titles and Equipment Sets views
--
-- (2.1.116; the user in game, 2026-12-04: "Titles and Equipment sets should be their own pages where the stats are")
-- The tabs over the right page (BookCharacter.lua) switch it between the stats (the six boxes) and a list: the game's
-- Titles pane and its Equipment Manager (Camelot PaperDollFrame.lua: PaperDollTitlesPane_Update, GearSetButton_*,
-- PaperDollEquipmentManagerPane_Update). Each list lies on ChatGPT's redraw of the page (docs/plans/
-- book-art-oldschool.md): one panel where the six boxes are, its scroll groove, and on the sets' page its three
-- buttons, its name field and its New Set button, all painted; the panel alone is cut from the redraw and laid over
-- the boxes. Only live text, icons and the states' pieces (Book.Piece: the gold band of a picked line, the brass knob)
-- on it; the buttons are Book.Button on the painted plates, the field a plain EditBox on the painted slot (the user,
-- 2026-12-04: "you again improvised and created the buttons yourself instead of having chatgpt make them").
--   Titles: "No Title" and every known title, by name; the one worn marked; a click wears it (SetCurrentTitle).
--   Equipment Sets: each set's icon and name, the worn one marked, its lost pieces counted in red; a click picks it,
--     a double click wears it, a drag takes it to a bar (as the game's); Equip and Save for the picked one when it is
--     not worn, Delete for it (Save and Delete asked first: MelloUI:Confirm); a name and New Set make a set of the
--     worn gear (the shirt and the tabard left out, the main hand's icon: as the game's New Set).
--   The slots a set leaves out (the game's slot.ignored, PaperDollFrame_IgnoreSlotsForSet): picking a set marks the
--     ones it leaves out, the name field's focus starts a new set's (the shirt and the tabard: the game's New Set),
--     the flyout's Ignore / Include (BookFlyout.lua) change them and offer Save again; Save and New keep the marks as
--     shown; the view or the page closed clears them.
--
--   Lists.Build(book)   once, with the page
--   Lists.Show(view)    "titles", "sets", anything else: none (the stats)
--   Lists.View()        the view shown (nil: none)
--   Lists.Refresh()     the shown list read again (the page's events)
--   Lists.PageShown(on) the page shown or hidden (the marks and the flyout's arrows)
--   Lists.CanMark() / Lists.Marked(slot) / Lists.Mark(slot, on)   the marks (BookFlyout.lua)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Lists)")
local W = MelloUI.Widgets
local Safe = MelloUI.Safe
local Book = MelloUI.Book
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Lists = {}
Book.Lists = Lists

local floor, max, min = math.floor, math.max, math.min

-- picture px of the trimmed painting, measured on ChatGPT's redraws 2026-12-04 (their notes in
-- Workspace/BuildData/output/ai_art/book_oldschool/): the panel cut (its carved border x 739 .. 1279, y 270 .. 912,
-- a few px of parchment round it fading out), each page's own picture of it (CUT_W x CUT_H at the top left of a
-- CANVAS square)
local PANEL = { 735, 265, 1281, 916 }
local CUT_W, CUT_H, CANVAS = 546, 651, 1024
local MEDIA = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\"
local COVER = { titles = MEDIA .. "character_list.tga", sets = MEDIA .. "character_sets.tga" }
-- the list: inside the panel's inner border, left of the scroll groove; down to the border (titles) or to the
-- buttons (sets)
local LIST_X0, LIST_Y0, LIST_X1 = 761, 291, 1240
local LIST_Y1 = { titles = 890, sets = 782 }
-- the painted scroll groove (its slot x 1248 .. 1259) and how far down it runs on each page
local GROOVE_X0, GROOVE_X1 = 1247, 1260
local GROOVE_Y = { titles = { 290, 894 }, sets = { 289, 776 } }
-- the sets' painted controls: three buttons, the name field, the New Set button (each plate's rim)
local FOOT = {
	{ "equip", { 761, 791, 916, 832 }, "Equip" },
	{ "save", { 931, 791, 1085, 832 }, "Save" },
	{ "delete", { 1102, 791, 1257, 832 }, "Delete" },
	{ "new", { 1113, 845, 1257, 890 }, "New Set" },
}
local FIELD = { 777, 851, 1089, 886 }   -- the field's dark face, inside its rim
local ROW_H = 32           -- px a row
local ICON = 26            -- px a set's icon
local HINT_A = 0.5         -- the empty field's hint
local HOVER_A = 0.45       -- a line under the pointer: the band, fainter

local view, frame, cover, list, bar, empty, inkDown
local rows = {}
local data = {}            -- the list shown: { id, name, icon, worn, lost }
local offset = 0
local selectedSet          -- the set picked in the sets' list
local foot = {}            -- the sets' buttons and the new set's name
local marks = {}           -- [slot] = true: left out of the set's save, as shown on the slots
local newSet               -- a new set's name being typed (the game's New Set open)
local dirty                -- a mark changed since the set was picked (Save offered again, as the game's)

local function U(px)
	return Book.U(px)
end

local function Colour(name)
	local c = rawget(_G, name)
	if c and c.GetRGB then
		return c:GetRGB()
	end
	return 1, 1, 1
end

local function ListHeight()
	return (LIST_Y1[view] or LIST_Y1.titles) - LIST_Y0
end

--------------------------------------------------------------------------------
-- the rows (one set for both lists, as many as the list holds)
--------------------------------------------------------------------------------

local Draw

local function Picked()
	for _, d in ipairs(data) do
		if d.id == selectedSet then
			return d
		end
	end
end

-- the marks drawn on the slots and the flyout's list read again
local function MarksShown()
	if Book.Flyout then
		Book.Flyout.Marks()
	end
end

-- the game's list of slots left out of the next save, from the marks
local function ApplyMarks()
	C_EquipmentSet.ClearIgnoredSlotsForSave()
	for slot in pairs(marks) do
		C_EquipmentSet.IgnoreSlotForSave(slot)
	end
end

-- a set picked: the slots it leaves out (PaperDollFrame_IgnoreSlotsForSet)
local function LoadMarks(id)
	wipe(marks)
	local ok, slots = pcall(C_EquipmentSet.GetIgnoredSlots, id)
	for slot, ignored in pairs(ok and type(slots) == "table" and slots or {}) do
		if ignored == true then
			marks[slot] = true
		end
	end
	ApplyMarks()
	dirty = nil
	MarksShown()
end

-- the game's New Set: the shirt and the tabard left out
local function NewMarks()
	wipe(marks)
	marks[4], marks[19] = true, true
	ApplyMarks()
	dirty = nil
	MarksShown()
end

local function ClearMarks()
	local had = next(marks) or newSet or dirty
	wipe(marks)
	newSet, dirty = nil, nil
	if had then
		C_EquipmentSet.ClearIgnoredSlotsForSave()
	end
	MarksShown()
end

function Lists.CanMark()
	return view == "sets" and (selectedSet ~= nil or newSet == true)
end

function Lists.Marked(slot)
	return marks[slot] == true
end

function Lists.Mark(slot, on)
	if not Lists.CanMark() then
		return
	end
	if on then
		C_EquipmentSet.IgnoreSlotForSave(slot)
	else
		C_EquipmentSet.UnignoreSlotForSave(slot)
	end
	marks[slot] = on and true or nil
	dirty = true
	MarksShown()
	Draw()
end

local function Row_OnClick(self)
	local d = self.data
	if not d then
		return
	end
	MelloUI:PlayUISound("click")
	if view == "titles" then
		SetCurrentTitle(d.id)
		for _, x in ipairs(data) do
			x.worn = x.id == d.id
		end
	else
		selectedSet, newSet = d.id, nil
		LoadMarks(d.id)
	end
	Draw()
end

local function Row_OnDoubleClick(self)
	local d = self.data
	if view == "sets" and d then
		C_EquipmentSet.UseEquipmentSet(d.id)
	end
end

local function Row_OnDragStart(self)
	local d = self.data
	if view == "sets" and d then
		C_EquipmentSet.PickupEquipmentSet(d.id)
	end
end

-- (the band under the pointer lies under the text: the HIGHLIGHT layer draws over it and washed the name out)
local function Row_OnEnter(self)
	self.hover:Show()
	local d = self.data
	if view == "sets" and d then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if not pcall(GameTooltip.SetEquipmentSet, GameTooltip, d.id) then
			GameTooltip:SetText(d.name or "")
		end
		GameTooltip:Show()
	end
end

local function Row_OnLeave(self)
	self.hover:Hide()
	GameTooltip_Hide()
end

local function MakeRow(i)
	local r = CreateFrame("Button", nil, list)
	r:SetHeight(U(ROW_H))
	r:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * U(ROW_H))
	r:SetPoint("RIGHT", list, "RIGHT", 0, 0)
	r:RegisterForDrag("LeftButton")
	r.sel = Book.Piece(r, "band", "BACKGROUND")
	r.sel:SetAllPoints()
	r.sel:Hide()
	r.hover = Book.Piece(r, "band", "BACKGROUND", 1)
	r.hover:SetAllPoints()
	r.hover:SetAlpha(HOVER_A)
	r.hover:Hide()
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(U(ICON), U(ICON))
	r.icon:SetPoint("LEFT", U(4), 0)
	r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.text = Book.Text(r, "GameFontHighlight", "ink")
	r.text:SetJustifyH("LEFT")
	r.text:SetJustifyV("MIDDLE")
	r.text:SetWordWrap(false)
	r.note = Book.Text(r, "GameFontHighlightSmall", "ink")
	r.note:SetPoint("RIGHT", -U(8), 0)
	r.note:SetJustifyH("RIGHT")
	r.worn = r:CreateTexture(nil, "ARTWORK")
	r.worn:SetSize(U(20), U(20))
	r.worn:SetPoint("RIGHT", -U(8), 0)
	r.worn:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
	Perf.SetScript(r, "OnClick", Row_OnClick)
	Perf.SetScript(r, "OnDoubleClick", Row_OnDoubleClick)
	Perf.SetScript(r, "OnDragStart", Row_OnDragStart)
	Perf.SetScript(r, "OnEnter", Row_OnEnter)
	Perf.SetScript(r, "OnLeave", Row_OnLeave)
	rows[i] = r
	return r
end

local function DrawRow(r, d)
	local sets = view == "sets"
	r.icon:SetShown(sets)
	if sets then
		r.icon:SetTexture(d.icon or 134400)
	end
	r.text:ClearAllPoints()
	if sets then
		r.text:SetPoint("LEFT", r.icon, "RIGHT", U(8), 0)
	else
		r.text:SetPoint("LEFT", r, "LEFT", U(10), 0)
	end
	r.text:SetPoint("RIGHT", r, "RIGHT", -U(sets and 96 or 34), 0)
	r.text:SetText(d.name)
	r.sel:SetShown((sets and d.id == selectedSet) or (not sets and d.worn) or false)
	r.worn:SetShown(d.worn and true or false)
	if sets and not d.worn and d.lost and d.lost > 0 then
		r.note:SetText(Lang.F("%d missing", d.lost))
		r.note:SetTextColor(inkDown[1], inkDown[2], inkDown[3])
		r.note:Show()
	else
		r.note:Hide()
	end
end

-- the rows from `data` at `offset`; the knob's range (shown only when the list runs past the panel); the sets'
-- buttons as the game's (Equip and Save only for a picked set not worn)
function Draw()
	local n = max(1, floor(ListHeight() / ROW_H))
	local top = max(0, #data - n)
	offset = max(0, min(offset, top))
	for i = 1, max(n, #rows) do
		local r = rows[i] or MakeRow(i)
		local d = i <= n and data[offset + i] or nil
		r.data = d
		r:SetShown(d ~= nil)
		if d then
			DrawRow(r, d)
		end
	end
	bar:SetMinMaxValues(0, top)
	bar:SetValue(offset)
	bar:SetShown(top > 0)
	empty:SetShown(view == "sets" and #data == 0)
	if view == "sets" then
		local d = Picked()
		foot.equip:SetEnabled(d ~= nil and not d.worn)
		foot.save:SetEnabled(d ~= nil and (not d.worn or dirty == true))
		foot.delete:SetEnabled(d ~= nil)
	end
end

--------------------------------------------------------------------------------
-- the data (the game's own reads)
--------------------------------------------------------------------------------

local function ReadTitles()
	wipe(data)
	local current = Safe.Number(GetCurrentTitle())
	if not (current and current > 0 and current <= GetNumTitles() and IsTitleKnown(current)) then
		current = -1
	end
	local known = {}
	for id = 1, GetNumTitles() do
		if IsTitleKnown(id) then
			local name, isTitle = GetTitleName(id)
			if isTitle and Safe.Text(name) then
				known[#known + 1] = { id = id, name = strtrim(name), worn = id == current }
			end
		end
	end
	table.sort(known, function(a, b)
		return a.name < b.name
	end)
	data[1] = { id = -1, name = PLAYER_TITLE_NONE or Tr("No Title"), worn = current == -1 }
	for _, t in ipairs(known) do
		data[#data + 1] = t
	end
end

local function ReadSets()
	wipe(data)
	local still = false
	for _, id in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
		local name, icon, _, worn, _, _, _, lost = C_EquipmentSet.GetEquipmentSetInfo(id)
		if name then
			data[#data + 1] = { id = id, name = name, icon = icon, worn = worn, lost = Safe.Number(lost) }
			still = still or id == selectedSet
		end
	end
	table.sort(data, function(a, b)
		return a.name < b.name
	end)
	if not still and selectedSet then
		selectedSet = nil
		if not newSet then
			ClearMarks()
		end
	end
end

function Lists.Refresh()
	if not frame then
		return
	end
	if view == "titles" then
		ReadTitles()
	elseif view == "sets" then
		ReadSets()
	else
		return
	end
	Draw()
end

--------------------------------------------------------------------------------
-- the sets' buttons: Equip, Save, Delete (the picked set), New Set (the name typed, or "Set N")
--------------------------------------------------------------------------------

local function Equip()
	if selectedSet then
		C_EquipmentSet.UseEquipmentSet(selectedSet)
	end
end

local function Save()
	local d = Picked()
	if not d then
		return
	end
	local id = d.id
	MelloUI:Confirm({
		text = Lang.F("Save your worn gear into the set %s?", d.name),
		accept = "Save",
		onAccept = function()
			-- (the slots marked are what it leaves out: the set's own, as changed in the flyout; laid again, in case
			-- another window changed the game's list meanwhile)
			ApplyMarks()
			C_EquipmentSet.SaveEquipmentSet(id)
			dirty = nil
		end,
	})
end

local function Delete()
	local d = Picked()
	if not d then
		return
	end
	local id = d.id
	MelloUI:Confirm({
		text = Lang.F("Delete the set %s?", d.name),
		accept = "Delete",
		onAccept = function()
			C_EquipmentSet.DeleteEquipmentSet(id)
		end,
	})
end

local function New()
	local box = foot.name
	local name = strtrim(box:GetText() or "")
	if name == "" then
		local n = C_EquipmentSet.GetNumEquipmentSets() + 1
		name = Lang.F("Set %d", n)
		while C_EquipmentSet.GetEquipmentSetID(name) do
			n = n + 1
			name = Lang.F("Set %d", n)
		end
	elseif C_EquipmentSet.GetEquipmentSetID(name) then
		MelloUI:Announce(Lang.F("There is a set named %s already.", name))
		return
	end
	box:SetText("")
	box:ClearFocus()
	-- (the slots marked are left out: a new set's start with the shirt and the tabard, as the game's own New Set, the
	-- flyout may have changed them; New Set pressed without the field: those two; its icon: the main hand's)
	if not newSet then
		NewMarks()
	end
	ApplyMarks()
	C_EquipmentSet.CreateEquipmentSet(name, GetInventoryItemTexture("player", 16) or 134400)
	ClearMarks()
end

-- the name field taken: a new set is being made (the game's New Set): nothing picked, its marks
local function StartNew()
	if view ~= "sets" or newSet then
		return
	end
	selectedSet, newSet = nil, true
	NewMarks()
	Draw()
end

local DO = { equip = Equip, save = Save, delete = Delete, new = New }

-- the field's hint while it is empty and not typed in
local function Field_Hint(box)
	box.hint:SetShown(box:GetText() == "" and not box:HasFocus())
end

local function BuildFoot(book)
	foot.all = {}
	for _, b in ipairs(FOOT) do
		local key = b[1]
		local btn = Book.Button(frame, b[2], b[3], DO[key])
		btn.key = key
		foot[key] = btn
		foot.all[#foot.all + 1] = btn
	end
	local box = CreateFrame("EditBox", nil, frame)
	Book.Rect(box, FIELD[1], FIELD[2], FIELD[3], FIELD[4], book)
	box:SetFontObject(W.FontObject("GameFontHighlight"))
	box:SetTextInsets(U(8), U(8), 0, 0)
	box:SetAutoFocus(false)
	box:SetMaxLetters(32)
	box.hint = Book.Text(box, "GameFontHighlight", "plate")
	box.hint:SetPoint("LEFT", U(8), 0)
	box.hint:SetAlpha(HINT_A)
	box.hint:SetText(Tr("Name of a new set"))
	Perf.SetScript(box, "OnEnterPressed", function()
		MelloUI:PlayUISound("click")
		New()
	end)
	Perf.SetScript(box, "OnEscapePressed", box.ClearFocus)
	Perf.SetScript(box, "OnTextChanged", Field_Hint)
	Perf.SetScript(box, "OnEditFocusGained", function(self)
		Field_Hint(self)
		StartNew()
	end)
	Perf.SetScript(box, "OnEditFocusLost", Field_Hint)
	foot.name = box
	foot.all[#foot.all + 1] = box
end

--------------------------------------------------------------------------------
-- the view's frame: the page's panel picture over the six boxes, the list, the knob in the groove
--------------------------------------------------------------------------------

local function OnWheel(_, delta)
	offset = offset - delta * 3
	Draw()
end

function Lists.Build(book)
	if frame then
		return
	end
	inkDown = { MelloUI.QuestInk.InkOf(Colour("RED_FONT_COLOR")) }
	frame = CreateFrame("Frame", nil, book)
	frame:SetAllPoints(book)
	frame:SetFrameLevel(book:GetFrameLevel() + 4)
	frame:Hide()
	cover = frame:CreateTexture(nil, "BACKGROUND")
	Book.Rect(cover, PANEL[1], PANEL[2], PANEL[3], PANEL[4], book)
	cover:SetTexCoord(0, CUT_W / CANVAS, 0, CUT_H / CANVAS)
	-- (the panel takes the mouse, so the stats' rows under it give no tooltips while a list is up; at the view's own
	-- level, under its buttons and field: at theirs it took their clicks -- the user in game, 2026-12-04: "the buttons
	-- Equip, save, delete, new set they dont work")
	frame.block = CreateFrame("Frame", nil, frame)
	frame.block:SetAllPoints(cover)
	frame.block:SetFrameLevel(frame:GetFrameLevel())
	frame.block:EnableMouse(true)
	frame.block:EnableMouseWheel(true)
	Perf.SetScript(frame.block, "OnMouseWheel", OnWheel)
	list = CreateFrame("Frame", nil, frame)
	list:SetPoint("TOPLEFT", book, "TOPLEFT", U(LIST_X0), -U(LIST_Y0))
	list:SetWidth(U(LIST_X1 - LIST_X0))
	list:SetHeight(U(ListHeight()))
	list:EnableMouseWheel(true)
	Perf.SetScript(list, "OnMouseWheel", OnWheel)
	bar = Book.ScrollBar(frame, function(v)
		if v ~= offset then
			offset = v
			Draw()
		end
	end)
	empty = Book.Text(list, "GameFontHighlight", "ink")
	empty:SetPoint("TOP", 0, -U(24))
	empty:SetWidth(U(LIST_X1 - LIST_X0 - 40))
	empty:SetJustifyH("CENTER")
	empty:SetText(Tr("No equipment sets yet: type a name below and press New Set."))
	empty:Hide()
	BuildFoot(book)
end

function Lists.Show(v)
	local was = view
	view = (v == "titles" or v == "sets") and v or nil
	if not frame then
		return
	end
	frame:SetShown(view ~= nil)
	if was == "sets" and view ~= "sets" then
		ClearMarks()
	elseif view == "sets" and was ~= "sets" and selectedSet then
		LoadMarks(selectedSet)
	end
	if Book.Flyout then
		Book.Flyout.Arrows(view == "sets")
	end
	if not view then
		foot.name:ClearFocus()
		return
	end
	if view ~= was then
		offset = 0
	end
	cover:SetTexture(COVER[view])
	for _, c in ipairs(foot.all) do
		c:SetShown(view == "sets")
	end
	list:SetHeight(U(ListHeight()))
	local g = GROOVE_Y[view]
	Book.Rect(bar, GROOVE_X0, g[1], GROOVE_X1, g[2], Book.frame)
	Lists.Refresh()
end

function Lists.View()
	return view
end

-- the page shown again: a picked set's marks and the arrows back; hidden: the marks cleared (as the game's pane's
-- hide), the flyout closed
function Lists.PageShown(on)
	if on then
		if view == "sets" and selectedSet then
			LoadMarks(selectedSet)
		end
		if Book.Flyout then
			Book.Flyout.Arrows(view == "sets")
		end
	else
		if Book.Flyout then
			Book.Flyout.Hide()
		end
		if view == "sets" then
			ClearMarks()
		end
	end
end
