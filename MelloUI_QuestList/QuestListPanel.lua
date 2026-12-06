--------------------------------------------------------------------------------
-- MelloUI - Quest List: the page
--
-- The list as a page of the world map's quest log column, switched with the
-- log by a button on the column's top row. Shares its data and helpers with
-- QuestList.lua through ns.QuestList (QL).
--
-- (0.25.0, the user 2026-10-20: the Quest List "as a tab" of MelloUI's map,
-- which the game's M and L open in the game's map's place) The page has two
-- homes: the game's quest column (above), or a host of MelloUI's own map --
-- QL.Panel:Mount(host) lays the same page in it (the host's whole rect, the
-- map's own panel under it: no art of the log's, no switch), HostShow(on)
-- follows the map's tab, Unmount() takes it back to the game's column. Its
-- Current zone and continent then follow the map's view (QL.ViewMap).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
-- frames made in a game window: Core's maker, so the game's gamepad
-- navigation never walks an open window for each one (MelloUI.Safe.CreateFrame)
local CreateFrame = MelloUI.Safe.CreateFrame
local Perf = MelloUI.Perf:Scope("MelloUI_QuestList (QuestListPanel)")
local C_Timer = Perf.C_Timer
local QL = ns.QuestList
local M = QL.M

--------------------------------------------------------------------------------
-- Panel
--------------------------------------------------------------------------------

QL.Panel = {}
-- The rows, headers, search box and scroll bar are the quest log's (user,
-- 2026-09-27: the two lists "look like they belong together"): QuestInk's
-- Quest rows, the one row both lists share -- its numbers (QI.ROW), fonts,
-- spacing, columns, hover band and the Classic / Forever stamp
local QI = MelloUI.QuestInk
local ROW = QI.ROW
local bandOf = QI.bandOf   -- [row] = its hover band (QI.RowBand)
-- (onelook D8) the quest pages' headings, gems and rims: the core's (Modules/QuestPages.lua); nil only in a test
-- world that does not load it
local QP = MelloUI.QuestPages
-- The page's texts in ink only while it lies on the painted parchment (QI.onParchment: Oldschool's quest log page), so
-- in the game's quest column; in MelloUI's map (QL.Panel.host) it lies on the map's dark panel, its texts in the
-- palette's colours as the map's Quests tab's (2.1.65, the user: "quest list is very dark compared to the quests tab")
local function OnPaper()
	return QI.onParchment and not QL.Panel.host
end
local LEVEL_SHORTCUT = 4  -- the gear menu's level check: hide quests more than 4 (so 5 or more) levels above
local PIN_SIZE = 14        -- the map pin of the pinned quest, after its name
local PIN_GAP = 4          -- between the name and the pin
local PARTY_SIZE = 13      -- (2.1.54) the party's mark of a quest someone in your group has too, after the name
-- (0.19.9) a group's Done section's header; the header's progress bar's texture
local DONE_SECTION = "Done (%d)"
QL.doneOpen = QL.doneOpen or {}   -- (QuestList.lua's; here too for a panel loaded on its own)
local FLAT = "Interface\\AddOns\\MelloUI\\Media\\Textures\\Flat"
-- a quest row's height: the log's spacing round its two fonts as the list
-- was last laid (Update), the list view's extent and each row's own height
local rowHeight = QI.RowHeight(12, 12)
-- the groups the list shows, in the group dropdown's order (the module's
-- Show Quests For setting, db.filter)
local FILTERS = {
	{ key = "zone", label = "Current zone" }, { key = "continent", label = "Current continent" }, { key = "all", label = "All quests" },
	{ key = "class", label = "Class quests" }, { key = "dungeons", label = "Dungeons" }, { key = "raids", label = "Raids" },
	-- (2.1.52, stage 2: Attunements went with MelloUI's own quest data -- QuestieDB has no such mark)
	{ key = "events", label = "Events" },
}

-- (2.1.116, the book's Quest List too: MelloUI_Book/BookQuestList.lua) a header's fold, its sound: a group, or its
-- Done section (0.19.9: shut by default, opened here); -> open now
function QL.Panel.Fold(entry)
	local open
	if entry.sub then
		QL.doneOpen[entry.parent] = not QL.doneOpen[entry.parent] or nil
		open = QL.doneOpen[entry.parent] and true or false
	else
		QL.collapsed[entry.key] = not QL.collapsed[entry.key] or nil
		open = not QL.collapsed[entry.key]
	end
	MelloUI:PlayUISound(open and "option_on" or "option_off")
	return open
end

local function HeaderClick(self)
	local entry = self.entry
	if entry and entry.header then
		QL.Panel.Fold(entry)
		QL.Panel:Update()
	end
end

-- (2.1.116, the book's Quest List too) a quest's act: Alt hides it for this character or shows it again (0.19.5; the
-- list and the map laid again: QL.ToggleHidden), else its map pin set (through Route when it is on: pin, route and
-- notice in one) or taken off when it is the pinned one; the map's pins laid again
function QL.Panel.Act(entry, alt)
	local row = entry and entry.row
	if not row then
		return
	end
	if alt then
		QL.ToggleHidden(row)
		return
	end
	if QL.trackedQuestID == row[QL.F_ID] then
		QL.ClearWaypoint()
		MelloUI:PlayUISound("waypoint_clear")
	else
		-- (through Route its notice chimes instead: one sound, not two)
		local set, chimed = QL.SetWaypoint(row, entry.ready)
		if set and not chimed then
			MelloUI:PlayUISound("waypoint_set")
		end
	end
	if QL.RefreshPins then
		QL.RefreshPins()
	end
end

local function RowClick(self)
	if not (self.entry and self.entry.row) then
		return
	end
	if IsAltKeyDown() then
		QL.Panel.Act(self.entry, true)
		return
	end
	QL.Panel.Act(self.entry)
	QL.Panel:Update()
end

-- The quest's icon in colour at the tooltip's top right (user, 2026-09-23):
-- the dungeon or raid door for an instance quest, so the two tell apart at a
-- glance, else what it starts from ("!", swords, chest). Our own frame on the
-- tooltip, hidden again whenever the tooltip is cleared or hidden.
local TIP_ICON_SIZE = 52
local tipIcon

local function HideTipIcon()
	if tipIcon and tipIcon:IsShown() then
		tipIcon:Hide()
		if GameTooltip.SetPadding then
			GameTooltip:SetPadding(0, 0)
		end
	end
end

local function ShowTipIcon(row)
	if not tipIcon then
		tipIcon = CreateFrame("Frame", nil, GameTooltip)
		tipIcon:SetSize(TIP_ICON_SIZE, TIP_ICON_SIZE)
		tipIcon:SetPoint("TOPRIGHT", -7, -7)
		tipIcon.tex = tipIcon:CreateTexture(nil, "ARTWORK")
		tipIcon.tex:SetAllPoints()
		tipIcon:Hide()
		Perf.HookScript(GameTooltip, "OnHide", HideTipIcon)
		Perf.HookScript(GameTooltip, "OnTooltipCleared", HideTipIcon)
	end
	local dungeon = row[QL.F_DUNGEON]
	local key = (dungeon ~= 0 and QL.Data().dungeons[dungeon]) and (QL.IsRaid(dungeon) and "raid" or "dungeon")
		or QL.StarterKind(row)
	if not (key and QL.SetStarterIcon(tipIcon.tex, key)) then
		MelloUI.Widgets.Icon(tipIcon.tex, "quest_mark")
	end
	tipIcon.tex:SetDesaturated(false)
	tipIcon:Show()
	if GameTooltip.SetPadding then
		GameTooltip:SetPadding(TIP_ICON_SIZE + 4, 0)   -- keep the lines clear of it
	end
end

-- where a quest begins, in one line: its giver and zone, the item it begins with and where that is found, or the
-- dungeon or raid it begins in
local function BeginsAt(row)
	local giver = row[QL.F_GIVER]
	if giver == "" then
		return nil
	end
	local instance = QL.InstanceStart(row)
	if instance then
		local name = QL.DungeonShown(instance)
		if QL.IsItemStart(row) then
			return string.format("Item: %s, drops in %s", giver, name)
		end
		return string.format("From %s, inside %s", giver, name)
	end
	local zone = QL.ZoneShown(QL.ZoneOf(row))
	if QL.IsItemStart(row) then
		local how = row[QL.F_KIND] == QL.KIND_PICKUP and "picked up in " or "drops in "
		return "Item: " .. giver .. (zone and (", " .. how .. zone) or "")
	end
	return "From " .. giver .. (zone and (", " .. zone) or "")
end

-- (0.25.0, the user: "too much text, it only needs to show important stuff ... Required Level, Who/How to get it";
-- the lines' colours by name, QL.TipLine) the title in its difficulty colour, the level it needs (in that level's),
-- where it begins, how it stands now (a ready quest's turn-in NPC when it is another), its event, your other
-- characters' (QL.Record), one line of what a click does
-- (2.1.116, the book's Quest List too: its own anchor, and its own click line -- `clicks` false leaves the line out)
function QL.Panel.Tip(owner, e, anchor, clicks)
	if not e or not e.row then return end
	local row = e.row
	local tip, Line = GameTooltip, QL.TipLine
	tip:SetOwner(owner, anchor or "ANCHOR_LEFT")
	local r, g, b = QL.DifficultyColor(row[QL.F_LEVEL])
	tip:SetText(row[QL.F_TITLE], r, g, b)
	tip:AddLine(MelloUI.Widgets.Tr("Requires level %d"):format(row[QL.F_REQ]), QL.DifficultyColor(row[QL.F_REQ]))
	local begins = BeginsAt(row)
	if begins then
		Line(tip, begins, "text", true)
	end
	if e.completed then
		Line(tip, "Completed", "text")
	elseif e.onQuest and e.ready then
		local ender = row[QL.F_ENDER] or ""
		Line(tip, (ender ~= "" and not QL.SameEnder(row)) and ("Ready to turn in to " .. ender) or "Ready to turn in",
			"questGold", true)
	elseif e.onQuest then
		Line(tip, "In your quest log", "text")
	elseif e.available then
		Line(tip, "Available now", "questGold")
	elseif e.unmet then
		local why = QL.UnmetText(QL.Unmet(row))
		if why then
			Line(tip, why, "text", true)
		end
	end
	if row[QL.F_EVENT] ~= 0 and not (e.completed or e.onQuest) then
		Line(tip, "Only during " .. (QL.Data().events[row[QL.F_EVENT]] or "its event"), "text")
	end
	QL.RecordLines(tip, row[QL.F_ID])   -- (0.19.9: your other characters' -- done it, or in their log)
	if QL.Party then
		QL.Party.TipLines(tip, row[QL.F_ID])   -- (2.1.54: who in your group has it, how far: QuestListParty.lua)
	end
	-- (what a click does, one line)
	local pin
	if QL.trackedQuestID == row[QL.F_ID] then
		pin = "Click: remove the map pin"
	elseif (e.ready and QL.EndPoint(row)) or select(2, QL.GiverPoint(row)) then
		pin = "Click: map pin"
	elseif QL.InstanceStart(row) and QL.EntrancePoint(QL.InstanceStart(row)) then
		pin = "Click: route to the entrance"
	end
	local hide = e.hidden and "Alt-click: show again" or (not (e.completed or e.onQuest) and "Alt-click: hide" or nil)
	if (pin or hide) and clicks ~= false then
		Line(tip, (pin and hide) and (pin .. "   " .. hide) or pin or hide, "pinHint")
	end
	ShowTipIcon(row)
	tip:Show()
end

local function RowEnter(self)
	QL.Panel.Tip(self, self.entry)
end

QL.Panel.BeginsAt = BeginsAt   -- (2.1.116: the book's Quest List, its notice's "Where it begins")

local function Leave()
	GameTooltip:Hide()
end

-- The pool's buttons serve as headers and as rows. Their scripts are set
-- once, when a button is first set up (EnsureWidgets), and look at what it
-- shows now (audit, 2026-09-24, rank 18: each Init set them again, which
-- dropped every hook on the button, and the quest log's dresser hooked them
-- again after every Init). The painted skin's dresser of the rows
-- (QuestLogPanel, the kit) is told of the hover instead:
-- QL.Panel.OnRowHover(button, over), for headers and rows alike, after the
-- panel's own handling; nil while none listens. (The core's headings and rims,
-- MelloUI.QuestPages, are laid by the panel's own Init: QP.Header / QP.Row.)
local function EntryClick(self)
	local e = self.entry
	if e and e.header then
		HeaderClick(self)
	else
		RowClick(self)
	end
end

local function EntryEnter(self)
	local e = self.entry
	if e and e.row then
		RowEnter(self)
		-- the hover band UNDER the text (QI.RowBand), as the quest log's
		if bandOf[self] then
			bandOf[self]:Show()
		end
	end
	local hover = QL.Panel.OnRowHover
	if hover then
		hover(self, true)
	end
end

local function EntryLeave(self)
	local e = self.entry
	if e and e.row then
		Leave()
	end
	if bandOf[self] then
		bandOf[self]:Hide()
	end
	local hover = QL.Panel.OnRowHover
	if hover then
		hover(self, false)
	end
end

-- A button's art for what it shows (a header's plate and its lit copy; a
-- row has none: its hover is a band under its text, QI.RowBand): set when
-- it turns from one to the other and when the list is laid out afresh
-- (Update) -- not on every Init: a scroll inits the rows coming into view
-- with the art they already have (audit, 2026-09-24, rank 18). A layout
-- sets it again as before (a highlight the quest log's kit let go of comes
-- back at full alpha; the next layout puts it back).
local artLaid = 1   -- counts the layouts (Update)
local function NewArt(button, kind)
	if button.artKind == kind and button.artLaid == artLaid then
		return false
	end
	button.artKind, button.artLaid = kind, artLaid
	return true
end

-- One button pool serves headers and rows: its widgets and scripts are made
-- once (EnsureWidgets), its art when it turns from header to row or back and
-- on a fresh layout (NewArt), and everything else on each Init.
-- The quest log's look (user, 2026-09-23: "why is there a difference in
-- text between the Default Quest log, and the MelloUI Quest Module"; again
-- 2026-09-27): a header and a row are laid as the log lays its own (QuestInk's
-- Quest rows): a header by QI.RowHeader, a row's title and the line under it
-- in the log's two fonts at their own sizes as the Fonts module sets them
-- (QI.RowFonts, on every row, so a Fonts change reaches it), 8 under the
-- row's top and 3 apart, the icon in its column, the difficulty gem before
-- the title (0.24.0; pips and a stamp before).
local function EnsureWidgets(button)
	if button.title then
		return
	end
	-- a header's label, its count and its +/- (placed by QI.RowHeader)
	button.label = button:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
	if Game15Font_Shadow then
		button.label:SetFontObject(Game15Font_Shadow)
	end
	button.label:SetJustifyH("LEFT")
	button.label:SetWordWrap(false)
	button.count = button:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
	button.count:SetJustifyH("RIGHT")
	button.plus = button:CreateTexture(nil, "OVERLAY")
	-- where a header's plate lies (and its highlight, the kit's plate), as far
	-- right of the rows' left as the log's: a region, never drawn
	button.plateArea = button:CreateTexture(nil, "BACKGROUND")
	button.plateArea:Hide()
	-- (0.19.9) a header's progress, done of total: a thin bar along its plate's foot
	local bar = CreateFrame("StatusBar", nil, button)
	bar:SetStatusBarTexture(FLAT)
	bar:SetHeight(3)
	bar:SetPoint("BOTTOMLEFT", button.plateArea, "BOTTOMLEFT", 6, 2)
	bar:SetPoint("BOTTOMRIGHT", button.plateArea, "BOTTOMRIGHT", -6, 2)
	bar.track = bar:CreateTexture(nil, "BACKGROUND")
	bar.track:SetAllPoints(bar)
	bar.track:SetTexture(FLAT)
	MelloUI.Widgets.Paint(bar.track, "border", "vertex", 0.6)
	local fill = bar:GetStatusBarTexture()
	if fill then
		MelloUI.Widgets.Paint(fill, "selectedTrim", "vertex", 0.95)
	end
	bar:Hide()
	button.progress = bar
	-- a row's icon (placed on the title's line as the row is laid), its title
	-- and the line under it (their right ends by the columns, InitRow)
	button.check = button:CreateTexture(nil, "ARTWORK")
	button.check:SetSize(ROW.iconSize, ROW.iconSize)
	button.title = button:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormal")
	button.title:SetPoint("TOPLEFT", ROW.titleX, -ROW.top)
	button.title:SetJustifyH("LEFT")
	button.title:SetWordWrap(false)
	button.where = button:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
	button.where:SetPoint("TOPLEFT", button.title, "BOTTOMLEFT", 0, -ROW.gap)
	button.where:SetJustifyH("LEFT")
	button.where:SetWordWrap(false)
	-- the right slot, at the row's right edge: a region the lines are laid
	-- by, never drawn (the pips' too until 0.24.0) (the Classic / Forever stamp that stood
	-- in it went: the user, 2026-10-09)
	button.slot = button:CreateTexture(nil, "BACKGROUND")
	button.slot:Hide()
	-- the map pin of the pinned quest: right after its name on the title's line
	-- (InitRow; the user, 2026-10-20: on the icon's corner it covered the
	-- quest's icon -- "After the title")
	button.pin = button:CreateTexture(nil, "OVERLAY", nil, 1)
	button.pin:SetSize(PIN_SIZE, PIN_SIZE)
	-- (0.25.0) the gold pin with Route's red flag of MelloUI's icon set (the map's own pin atlas until then)
	MelloUI.Widgets.Icon(button.pin, "goal_pin")
	button.pin:Hide()
	-- (2.1.54) how many in your group have the quest: the party's mark and the count, after the name and the pin
	-- (InitRow; QuestListParty.lua)
	button.party = button:CreateTexture(nil, "OVERLAY", nil, 1)
	button.party:SetSize(PARTY_SIZE, PARTY_SIZE)
	MelloUI.Widgets.Icon(button.party, "chan_party")
	button.party:Hide()
	button.partyCount = button:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontHighlightSmall")
	button.partyCount:SetPoint("LEFT", button.party, "RIGHT", 2, 0)
	button.partyCount:Hide()
	-- its scripts, once (EntryClick above)
	Perf.SetScript(button, "OnClick", EntryClick)
	Perf.SetScript(button, "OnEnter", EntryEnter)
	Perf.SetScript(button, "OnLeave", EntryLeave)
end

-- The palette's colours (0.14.0: the palettes). A region painted once by its
-- key goes through Core's W.Paint (MelloUI.Widgets.Paint: the kit's one
-- registry, which paints it again on 'palette'); a string whose colour
-- follows its row (a header's, a quest's) takes the palette as it is when the
-- row is laid, and the list is laid again on a new palette (QL.Panel:Create).
-- A done quest's text (its title and line, a finished count; on the map a
-- finished zone's badge) is the text colour a step down, at DONE_ALPHA: small
-- text is never the muted text (the palette rule), and at 0.75 the text
-- colour still reads at about 5.4 : 1 on the inner panel (Ember).
QL.DONE_ALPHA = 0.75

local function KeyColour(fs, key, alpha)
	local c = MelloUI.Palette[key]
	fs:SetTextColor(c[1], c[2], c[3], alpha or 1)
end

-- A gold pulse over a frame: bright at once, gone within a second. Under
-- Reduce Motion it ends at once: no flash (Anim:PlayGroup; audit, 2026-09-24).
local function Pulse(owner, inset)
	local flash = owner.pulse
	if not flash then
		flash = owner:CreateTexture(nil, "OVERLAY", nil, 7)
		-- the palette's gold, by its key (W.Paint; the pulse stands on its
		-- own: a world without Core's widgets leaves it unpainted)
		local W = MelloUI.Widgets
		if W then
			W.Paint(flash, "selectedTrim", "fill", 1)
		end
		flash:SetBlendMode("ADD")
		flash:SetPoint("TOPLEFT", inset or 0, -(inset or 0))
		flash:SetPoint("BOTTOMRIGHT", -(inset or 0), inset or 0)
		flash:SetAlpha(0)
		flash.anim = flash:CreateAnimationGroup()
		local up = flash.anim:CreateAnimation("Alpha")
		up:SetOrder(1)
		up:SetFromAlpha(0)
		up:SetToAlpha(0.55)
		up:SetDuration(0.12)
		local down = flash.anim:CreateAnimation("Alpha")
		down:SetOrder(2)
		down:SetFromAlpha(0.55)
		down:SetToAlpha(0)
		down:SetDuration(0.9)
		Perf.SetScript(flash.anim, "OnFinished", function() flash:SetAlpha(0) end)
		owner.pulse = flash
	end
	flash.anim:Stop()
	if MelloUI.Anim then
		MelloUI.Anim:PlayGroup(flash.anim)
	else
		flash.anim:Play()
	end
end

local revealKey = nil     -- group header to pulse when it is laid out
local revealUntil = 0

local function InitHeader(button, entry)
	if button.title then
		QI.RowGem(button, button.title, nil, nil)   -- (a row's gem hidden on a header)
	end
	EnsureWidgets(button)
	button.entry = entry
	if revealKey == entry.key and GetTime() < revealUntil then
		revealKey = nil
		Pulse(button, 1)
		button:LockHighlight()
		C_Timer.After(1.5, function()
			button:UnlockHighlight()
		end)
	end
	-- the log's section header (QI.RowHeader: its height, its plate's place,
	-- label and +/-), with the list's count
	QI.RowHeader(button, button.label, button.plus, button.count, button.plateArea)
	button.check:Hide()
	button.title:Hide()
	button.where:Hide()
	button.label:Show()
	button.count:Show()
	button.plus:Show()
	button.pin:Hide()
	button.party:Hide()   -- (2.1.54: a quest row's party mark, never a header's)
	button.partyCount:Hide()
	if bandOf[button] then
		bandOf[button]:Hide()
	end
	if NewArt(button, "header") then
		button:SetNormalAtlas("common-button-list-collapseExpand")
		button:SetHighlightAtlas("common-button-list-collapseExpand", "ADD")
		-- (no alpha of our own on it: the core keeps the plate and its lit copy
		-- faded, QP.Header, and puts back any alpha written on them)
		-- both on the plate's place (QI.RowHeader)
		local normal, highlight = button:GetNormalTexture(), button:GetHighlightTexture()
		normal:ClearAllPoints()
		normal:SetAllPoints(button.plateArea)
		highlight:ClearAllPoints()
		highlight:SetAllPoints(button.plateArea)
	end
	-- (0.25.0) the fold buttons of MelloUI's icon set (the game's list +/- atlases until then)
	MelloUI.Widgets.Icon(button.plus, entry.collapsed and "btn_expand" or "btn_collapse")
	button.plus:SetSize(PIN_SIZE, PIN_SIZE)   -- (the pin's 14: the atlas' own size until then)
	button.label:SetText(entry.name)
	local bar = button.progress
	if entry.sub then
		-- (0.19.9) a group's Done section: its count in its name, no bar
		button.count:SetText("")
		bar:Hide()
	else
		-- (0.19.9, the user's pick B) done / total, its share and a bar
		local share = entry.total > 0 and entry.done / entry.total or 0
		button.count:SetText(string.format("%d/%d  %d%%", entry.done, entry.total, math.floor(share * 100 + 0.5)))
		KeyColour(button.count, "text", (entry.done == entry.total and entry.total > 0) and QL.DONE_ALPHA or 1)
		bar:SetMinMaxValues(0, math.max(1, entry.total))
		bar:SetValue(entry.done)
		bar:SetShown(entry.total > 0)
	end
	-- (0.24.0, the chat's look) the chat's heading on the header (the core's:
	-- the plate faded, the name in the title face, the hairline where no bar
	-- runs). The label is then only the heading's text, faded under it: no
	-- colour of the panel's on it -- on this client a text colour's alpha is
	-- the string's alpha (SetTextColor's Alpha aspect), and the colour laid on
	-- every Init put the faded label back under the heading: two names (in
	-- game, 2026-10-15). The panel's own colour only where no heading covers it
	if not (QP and QP.Header(button, button.plateArea, not OnPaper())) then
		KeyColour(button.label, "text")
	end
end

local function MouseOver(b)
	local ok, over = pcall(b.IsMouseOver, b)
	return ok and over == true
end

-- (2.1.116, the book's Quest List too) the line under a quest's name: who takes it back once it is ready, else who
-- gives it (found inside an instance), the zone before it where the list mixes zones; no coordinates (they ran under the
-- Classic / Forever logo: the tooltip has them)
function QL.Panel.Where(entry)
	local W, row = MelloUI.Widgets, entry.row
	local where
	if entry.ready and (row[QL.F_ENDER] or "") ~= "" then
		where = W.Tr("Turn in: %s"):format(row[QL.F_ENDER])
		if entry.showZone then
			local endZone = QL.EnderZoneName(row) or QL.ZoneShown(QL.ZoneOf(row))
			if endZone then
				where = endZone .. "  -  " .. where
			end
		end
	elseif row[QL.F_GIVER] ~= "" then
		where = QL.GiverLabel(row)
		if QL.InstanceStart(row) then
			where = where .. " - " .. W.Tr("found inside")
		end
		if entry.showZone then
			local giverZone = QL.ZoneShown(QL.ZoneOf(row))
			if giverZone then
				where = giverZone .. "  -  " .. where
			end
		end
	else
		where = entry.showZone and (QL.ZoneShown(row[QL.F_ZONE]) or "") or W.Tr("quest giver unknown")
	end
	return where
end

-- (2.1.116, the book's Quest List too) a quest's icon as its state says: the tick done before (greyed), the ? to hand in,
-- the grey ? still in the log, the ! to take, the grey ! not yet (its level), or what the quest begins from (swords,
-- chest, instance door); one hidden by hand greyed (0.19.5)
function QL.Panel.StateIcon(tex, entry)
	local W = MelloUI.Widgets
	if entry.completed then
		W.Icon(tex, "ql_completed")
		tex:SetDesaturated(true)
		tex:SetAlpha(0.7)
	elseif entry.onQuest then
		W.Icon(tex, entry.ready and "turnin_mark" or "voice_progress")
		tex:SetDesaturated(false)
		tex:SetAlpha(entry.ready and 1 or 0.85)
	else
		local starter = QL.StarterKind(entry.row)
		if starter and QL.SetStarterIcon(tex, starter) then
			tex:SetDesaturated(not entry.available)
			tex:SetAlpha(entry.available and 1 or 0.6)
		else
			W.Icon(tex, entry.available and "quest_mark" or "ql_notyet")
			tex:SetDesaturated(false)
			tex:SetAlpha(entry.available and 1 or 0.85)
		end
		if entry.hidden then
			tex:SetDesaturated(true)
			tex:SetAlpha(0.45)
		end
	end
end

local function InitRow(button, entry)
	EnsureWidgets(button)
	button.entry = entry
	button.label:Hide()
	button.count:Hide()
	button.plus:Hide()
	button.progress:Hide()
	button.title:Show()
	button.where:Show()
	if NewArt(button, "row") then
		-- no highlight of its own: its hover is the band under the text
		-- (QI.RowBand), as the quest log's (an additive glow over the text
		-- greyed the ink on parchment -- user, 2026-09-27)
		button:ClearNormalTexture()
		button:ClearHighlightTexture()
	end
	-- the quest log's two fonts and its spacing (the row's height from them,
	-- as the list was laid)
	local titleSize = QI.RowFonts(button.title, button.where)
	button:SetHeight(rowHeight)
	-- the icon in the icon column, on the title's line
	button.check:ClearAllPoints()
	button.check:SetPoint("CENTER", button, "TOPLEFT", ROW.iconX, -(ROW.top + titleSize / 2))
	-- the right slot on the title's line at the row's right edge, the lines'
	-- right end (the pips stood just left of it until 0.24.0: user,
	-- 2026-09-23 / 2026-09-27); the same column on every row (user,
	-- 2026-09-27: "fixed columns")
	button.slot:SetSize(1, titleSize)
	button.slot:ClearAllPoints()
	button.slot:SetPoint("TOPRIGHT", button, "TOPRIGHT", -ROW.edge, -ROW.top)
	-- the hover band (hidden but on the row under the mouse)
	QI.RowBand(button, titleSize):SetShown(MouseOver(button))
	local pinned = QL.trackedQuestID ~= nil and entry.row[QL.F_ID] == QL.trackedQuestID
	button.pin:SetShown(pinned)
	local row = entry.row
	local r, g, b = QL.DifficultyColor(QL.ColourLevel(row))
	-- the game's trivial grey (0.5) reads as near black over the list's
	-- shade (user, 2026-09-22: "why are the quest names so dark"): the
	-- panel lifts it; the colour still says trivial
	if r == g and g == b and r <= 0.5 then
		r, g, b = 0.72, 0.72, 0.72
	end
	-- "[12] Title", as the quest log writes it
	local levelText = row[QL.F_LEVEL] > 0 and string.format("[%d] ", row[QL.F_LEVEL]) or ""
	local stepText = entry.step and string.format("%d. ", entry.step) or ""
	button.title:SetText(stepText .. levelText .. row[QL.F_TITLE])
	-- Icon: tick = done before; yellow ? = in log and finished; grey ? = in log,
	-- not finished; yellow ! = can be picked up; grey ! = not yet (level).
	-- (0.25.0, MelloUI's icon set; the game's atlases, greyed for the states between, until then) the tick done
	-- before (greyed), the ? to hand in, the grey ? still in the log, the ! to take, the grey ! not yet (its level),
	-- or what the quest begins from (QL.Panel.StateIcon)
	button.check:Show()
	QL.Panel.StateIcon(button.check, entry)
	if entry.completed then
		KeyColour(button.title, "text", QL.DONE_ALPHA)   -- done: the text colour a step down
	elseif entry.onQuest then
		button.title:SetTextColor(r, g, b, 1)   -- (a row laid done before comes back to full)
	else
		button.title:SetTextColor(r, g, b, 1)
		if entry.hidden then
			-- (0.19.5: hidden by hand, listed while Show Hidden Quests is on)
			button.title:SetText(button.title:GetText() .. "  (hidden)")
			KeyColour(button.title, "text", QL.DONE_ALPHA)
		end
	end
	local where = QL.Panel.Where(entry)
	-- as a quest log objective line: its small round bullet (QI.RowBullet),
	-- in the text colour; a step down once done
	button.where:SetText(QI.RowBullet(button.where) .. where)
	KeyColour(button.where, "text", entry.completed and QL.DONE_ALPHA or 1)
	-- the difficulty (QuestInk; user, 2026-09-23): since 0.24.0 one gem before
	-- the title (the chat's look, the user's pick 2B: QI.RowGem, as the log's
	-- and the Quest Tracker's), five pips at the row's right before (they cut
	-- the titles short); a done quest has none. On every row since onelook D8
	-- (the parchment's only until then)
	local tier = nil
	local level = QL.ColourLevel(row)
	if not entry.completed and level > 0 then
		tier = QI.TierForQuest(row[QL.F_ID], level) or QI.TierOfColour(QL.DifficultyColor(level))
	end
	-- the title and the line under it short of the slot, on every row (the
	-- gem stands before the title: the title keeps the whole width)
	-- (a pinned row's name short of the pin's room; the line under it keeps the whole width)
	local pinRoom = pinned and (PIN_SIZE + PIN_GAP) or 0
	-- (2.1.54) the party's mark and how many in your group have it too (QuestListParty.lua), after the name and the pin
	local Finite = MelloUI.Safe.Finite
	local party = QL.Party and #QL.Party.On(row[QL.F_ID]) or 0
	local partyRoom = 0
	button.party:SetShown(party > 0)
	button.partyCount:SetShown(party > 0)
	if party > 0 then
		button.partyCount:SetText(party)
		KeyColour(button.partyCount, "text", entry.completed and QL.DONE_ALPHA or 1)
		partyRoom = PARTY_SIZE + 2 + (Finite(button.partyCount:GetStringWidth()) or 8) + PIN_GAP
	end
	button.title:SetPoint("TOPRIGHT", button.slot, "TOPLEFT", -6 - pinRoom - partyRoom, 0)
	button.where:SetPoint("TOPRIGHT", button.title, "BOTTOMRIGHT", pinRoom + partyRoom, -ROW.gap)
	QI.RowGem(button, button.title, titleSize, tier)
	if pinned or party > 0 then
		-- the pin, then the party's mark, right after the name as it shows (cut at the title's width when it is long)
		local w = Finite(button.title:GetStringWidth()) or 0
		local room = Finite(button.title:GetWidth())
		if room and room > 0 and w > room then
			w = room
		end
		if pinned then
			button.pin:ClearAllPoints()
			button.pin:SetPoint("LEFT", button.title, "LEFT", w + PIN_GAP, 0)
		end
		if party > 0 then
			button.party:ClearAllPoints()
			button.party:SetPoint("LEFT", button.title, "LEFT", w + PIN_GAP + pinRoom, 0)
		end
	end
	-- on the reskin's parchment: both lines in ink; a done quest faded
	if OnPaper() then
		local faded = entry.completed or tier == 1
		QI.Ink(button.title, faded and "faded" or "title")
		QI.Ink(button.where, faded and "faded" or "text")
	else
		QI.Plain(button.title)
		QI.Plain(button.where)
	end
	-- (0.24.0, the chat's look) the icon in the round rim, no heading (the core's)
	if QP then
		QP.Row(button)
	end
end

--------------------------------------------------------------------------------
-- Rebuilds asked for by events
--
-- QUEST_LOG_UPDATE arrives in bursts (a dozen times on a turn-in) and every
-- keystroke in the search box counts too: fold them into one rebuild, made
-- QUIET seconds after the last of them (MAX_WAIT at most after the first; a
-- keystroke's at most QUIET after the first, so the list follows the typing
-- as it always did).
-- QuestList.lua asks on each of its events: on every spell the player casts
-- (its hearthstone check) and on every QUEST_LOG_UPDATE, which comes for
-- each kill and item towards an objective. Most of those change nothing the
-- list or the map pins show, and a rebuild redrew every pin on the map
-- (/melloperf, 2026-09-24). What both show of the quests is summed up below
-- (in the log, ready, done; the level and the pinned quest): a rebuild asked
-- for by the quest log and the casts alone (heard here too while the panel
-- shows, the same events) lays the list out and redraws the pins only when
-- those sums moved. Any other ask (a zone, a level, a loading screen, a
-- quest handed in, whatever QuestList.lua asks on later) rebuilds both as
-- before. The search text is the list's alone: the pins are not redrawn
-- for it.
--------------------------------------------------------------------------------

local QUIET, MAX_WAIT = 0.15, 0.5
local updatePending = false
local firstAsked, lastAsked = 0, 0
local asks = 0           -- rebuilds asked for since the last one
local logAsks = 0        -- of them, by QUEST_LOG_UPDATE
local casts = 0          -- of them, by the player's casts
local searched = false   -- the search text changed since the last rebuild
local handedIn = false   -- a quest handed in since the last rebuild

-- What the list was last laid out from, for the quiet pass (Update below)
local laid = {}

-- The quest log's two fonts (the Fonts module) as the rows take them
-- (QI.RowFonts), as one key: their faces, sizes and outlines -- a change
-- lays the list again (a size changes the rows' height too). Each object's
-- key is made again only when its font changed: a key made on every ask
-- was garbage once the collector ran, and an unchanged rebuild makes none.
local fontKeys = {}   -- [font object] = { path, size, flags, key }
local IsSecret = MelloUI.Safe.IsSecret
local function FontKey(object)
	if object and object.GetFont then
		local ok, path, size, flags = pcall(object.GetFont, object)
		if ok and path and not (IsSecret(path) or IsSecret(size) or IsSecret(flags)) then
			local k = fontKeys[object]
			if not (k and k[1] == path and k[2] == size and k[3] == flags) then
				k = { path, size, flags, string.format("%s|%s|%s", tostring(path), tostring(size), tostring(flags)) }
				fontKeys[object] = k
			end
			return k[4]
		end
	end
	return "?"
end

local function ListFont()
	local title, line = QI.RowFontObjects()
	return string.format("%s/%s", FontKey(title), FontKey(line))
end

-- The quests' sums. The log is walked (how many quests, their ids and their
-- squares, the ready ones' ids: no list made), and every quest seen in it
-- stays watched once it left until its done flag lands (that can come a
-- moment after it left the log) or WATCH_WALKS walks have passed. When the
-- log cannot be read whole (a folded header hides its quests, or no calls
-- for it), the sums are unknown: every ask but a cast rebuilds, as before.
local WATCH_WALKS = 40
local walks = 0
local watched = {}   -- [questID] = the walk it was last seen in the log on
local landed = 0     -- watched quests found done
local sums = {}      -- the sums of the last walk

-- the log read by C_QuestLog, its size and a line's quest id: the Quest
-- List's one log walk (QuestList.lua, 0.14.0)
local LogCalls, LogSize, LogQuestID = QL.LogCalls, QL.LogSize, QL.LogQuestID

-- true when what the list and the pins show of the quests moved since the
-- last walk (the new sums kept for the next); nil when the log could not be
-- read whole and the level and the pinned quest are as they were
-- (2.1.7: one walk, each reader's sums its own, `into`: this page's while the game's map shows, MelloUI_Map's givers'
-- with this page unseen)
function QL.QuestsMoved(into)
	walks = walks + 1
	local count, ids, squares, ready = 0, 0, 0, 0
	local modern = LogCalls()
	local lines, quests = LogSize(modern)
	for i = 1, lines or 0 do
		local id = LogQuestID(modern, i)
		if id then
			count, ids, squares = count + 1, ids + id, squares + id * id
			if QL.IsReadyForTurnIn(id) then
				ready = ready + id
			end
			watched[id] = walks
		end
	end
	for id, walk in pairs(watched) do
		if walk ~= walks then
			if QL.IsCompleted(id) then
				watched[id] = nil
				landed = landed + 1
			elseif walks - walk > WATCH_WALKS then
				watched[id] = nil
			end
		end
	end
	local level = QL.Plain(UnitLevel("player"))
	local known = lines ~= nil and count >= quests
	local moved = level ~= into.level or QL.trackedQuestID ~= into.tracked
		or (known and (count ~= into.count or ids ~= into.ids or squares ~= into.squares or ready ~= into.ready
		or landed ~= into.landed))
	into.count, into.ids, into.squares, into.ready, into.landed = count, ids, squares, ready, landed
	into.level, into.tracked = level, QL.trackedQuestID
	if not (known or moved) then
		return nil
	end
	return moved
end

local function QuestsMoved()
	return QL.QuestsMoved(sums)
end

local watcher = CreateFrame("Frame")
-- (2.1.54) the group changed, or a member's quest log: the rows' party marks laid again once, a moment later (Questie's
-- group data for it comes a little after the game's event)
local partyDue = false
local function PartyChanged()
	if partyDue then
		return
	end
	partyDue = true
	C_Timer.After(1.5, function()
		partyDue = false
		QL.Panel:Update()
	end)
end
Perf.SetScript(watcher, "OnEvent", function(_, event, questID)
	if event == "GROUP_ROSTER_UPDATE" or event == "UNIT_QUEST_LOG_CHANGED" then
		if event == "GROUP_ROSTER_UPDATE" or questID ~= "player" then   -- (UNIT_QUEST_LOG_CHANGED's first: the unit)
			PartyChanged()
		end
	elseif event == "QUEST_TURNED_IN" then
		-- drawn again, and its done flag watched (it may land after this)
		handedIn = true
		questID = QL.Plain(questID)
		if type(questID) == "number" then
			watched[questID] = walks
		end
	elseif event == "QUEST_LOG_UPDATE" then
		logAsks = logAsks + 1
	else
		casts = casts + 1
	end
end)

local function Rebuild()
	local wait = math.min(lastAsked + QUIET, firstAsked + (searched and QUIET or MAX_WAIT)) - GetTime()
	if wait > 0.01 then
		C_Timer.After(wait, Rebuild)
		return
	end
	updatePending = false
	local pins = asks > logAsks + casts or handedIn
	local list = searched
	local logged = logAsks > 0
	asks, logAsks, casts, searched, handedIn = 0, 0, 0, false, false
	-- the map pin removed on the map itself: the row's pin goes too (the
	-- sums hold the pinned quest)
	QL.SyncTracked()
	local moved = QuestsMoved()
	if moved or (moved == nil and logged) then
		pins = true
	end
	if pins or ListFont() ~= laid.font then
		list = true
	end
	if list then
		QL.Panel:Update(true)
	end
	if pins and QL.RefreshPins then
		QL.RefreshPins()
	end
end

local function Ask()
	lastAsked = GetTime()
	if updatePending then
		return
	end
	updatePending = true
	firstAsked = lastAsked
	C_Timer.After(QUIET, Rebuild)
end

-- (0.19.9) the layer over the map is the core's (Core/MapLayer.lua: Route's
-- trails hang in it too, and the Quest List is an addon of its own): the
-- names this list's files use
QL.MapLayer = MelloUI.MapLayer
QL.STRATA_UP = MelloUI.STRATA_UP

--------------------------------------------------------------------------------
-- The page in the quest log's column (user, 2026-10-02: the Quest List as
-- "this huge window next to the World map" went; "the quest list merge with
-- the quest log" -- docs/plans/quest-list-in-log.md). The map's quest column
-- shows the quest log or the Quest List, switched by one button on the
-- column's top row where the game has its count box: "Quest List" over the
-- log, "Quest Log" over the list, the log's count it covers in its tooltip.
-- The list is a page of MelloUI's own in the layer over the map (above), over
-- the column's content, and each of its parts stands where the game's stands,
-- anchored to it: the search box on the game's, the switch on the count box,
-- the menu button on the gear, the page and its border on the log's scroll
-- frame and border, the scroll bar where the log has its own
-- (QI.RowScrollBar). Under the search row: the group dropdown (its text the
-- list's title) with the done count, a divider and the rows -- the log's own
-- rows (QuestInk's QI.ROW). It shows while the module is on, the list is
-- chosen (db.view) and the game shows its quest list: a quest's details (the
-- game hides its list for them) or a map without the quest log hide it, and
-- Back brings it again. While it shows, the game's list is faded (its alpha
-- 0, given back the moment the page goes): no log text through the page while
-- the map fades as the player moves. The game's frames get nothing else from
-- it: no key, no anchor of theirs, no script; post-hooks on their show and
-- hide.
--------------------------------------------------------------------------------

-- the column's frames: the quest log side panel and its list (the scroll
-- frame the search row, the count box, the gear and the border hang in)
local function Column()
	local qm = QuestMapFrame
	local qf = qm and qm.QuestsFrame
	return qm, (qf and qf.ScrollFrame) or QuestScrollFrame
end

-- the game shows its quest list (their own shown flags: the map's show and
-- hide reach the page through the layer)
local function ColumnShown()
	local qm, sf = Column()
	return qm ~= nil and sf ~= nil and qm:IsShown() and sf:IsShown()
end

local faded = false   -- the game's list faded under the page

-- the page, the switch and the fade as the module, the view and the column
-- say; `off`: the module is going off (its flag may not have moved yet)
function QL.Panel:Sync(off)
	local frame = self.frame
	if not frame then
		return
	end
	if frame.search and frame.search.Instructions then
		frame.search.Instructions:SetText(MelloUI.Widgets.Tr("Search quests"))
	end
	if self.host then
		-- (in MelloUI's map: shown with its tab; the game's list never faded)
		frame:SetShown((not off and M.isEnabled and self.hostShown) and true or false)
		frame.switch:Hide()
		if faded then
			faded = false
			local _, sf = Column()
			if sf then
				sf:SetAlpha(1)
			end
		end
		return
	end
	local column = (not off and M.isEnabled and ColumnShown()) and true or false
	local list = column and M.db.view == "list"
	frame:SetShown(list)
	local switch = frame.switch
	switch:SetShown(column)
	switch:SetText(MelloUI.Widgets.Tr(list and "Quest Log" or "Quest List"))
	local _, sf = Column()
	if sf and faded ~= list then
		faded = list
		sf:SetAlpha(list and 0 or 1)
	end
end

-- the column's show and hide (the map opening, a quest's details, Back)
local SyncColumn = Perf.Shared("the quest log column's show and hide (the Quest List's page)", function()
	QL.Panel:Sync()
end, "script")

local SwitchClick = Perf.Shared("OnClick on the Quest List's switch", function()
	M.db.view = M.db.view == "list" and "log" or "list"
	MelloUI:PlayUISound("tab")
	QL.Panel:Sync()
end, "script")

-- the log's count as the game's count box under the switch says it
local function LogCount()
	local fs = _G.QuestLogQuestCount
	local text = fs and fs.GetText and MelloUI.Safe.Text(fs:GetText())
	return (text and text ~= "") and text or nil
end

local SwitchEnter = Perf.Shared("OnEnter on the Quest List's switch", function(self)
	local count = LogCount()
	local more = count and ("\n" .. count) or ""
	if M.db.view == "list" then
		MelloUI.Widgets.ShowTooltip(self, "Quest Log", "Back to the quests you have taken." .. more, nil, "ANCHOR_RIGHT")
	else
		MelloUI.Widgets.ShowTooltip(self, "Quest List", "The quests you can pick up here: who gives them, where, "
			.. "and how many of them you have done." .. more, nil, "ANCHOR_RIGHT")
	end
end, "script")

local SwitchLeave = Perf.Shared("OnLeave on the Quest List's switch", function(self)
	if GameTooltip:GetOwner() == self then
		GameTooltip:Hide()
	end
end, "script")

-- the game's list lies under the page (faded): its wheel stops on the page
local Swallow = Perf.Shared("OnMouseWheel on the Quest List's page", function() end, "script")

-- the gear's options (user, 2026-09-23): what the quests start from (they apply to the map pins too), and the two
-- hides that stood as check boxes beside the side window's Filter button; (2.1.116) as one list, read by the gear's
-- menu here and by the book's options tray (MelloUI_Book/BookQuestList.lua): { label, start (a start kind's), get(),
-- set() }, made as asked (a menu or a tray opening)
function QL.Panel.Options()
	local Tr, out = MelloUI.Widgets.Tr, {}
	for _, k in ipairs(QL.START_KINDS) do
		out[#out + 1] = { label = QL.StarterIconMarkup(k.key, 18) .. " " .. Tr(k.label), start = true,
			get = function() return M.db[k.setting] ~= false end,
			set = function()
				MelloUI:NotifySettingChanged(M.name, k.setting, M.db[k.setting] == false)
			end }
	end
	-- the "Hide Quests More Than N Levels Above Me" setting at +4 (the red ones); off puts it back to no limit, any
	-- other value reads as off
	out[#out + 1] = { label = Tr("Hide quests 5+ levels above me"),
		get = function() return tonumber(M.db.levelAbove) == LEVEL_SHORTCUT end,
		set = function()
			MelloUI:NotifySettingChanged(M.name, "levelAbove", tonumber(M.db.levelAbove) ~= LEVEL_SHORTCUT and LEVEL_SHORTCUT or 0)
		end }
	out[#out + 1] = { label = Tr("Hide completed quests"),
		get = function() return M.db.hideCompleted and true or false end,
		set = function()
			MelloUI:NotifySettingChanged(M.name, "hideCompleted", not M.db.hideCompleted)
		end }
	-- (0.19.5) the quests hidden by hand, listed dimmed to Alt-click back
	out[#out + 1] = { label = Tr("Show hidden quests (%d)"):format(QL.HiddenCount()),
		get = function() return M.db.showHidden and true or false end,
		set = function()
			MelloUI:NotifySettingChanged(M.name, "showHidden", not M.db.showHidden)
		end }
	return out
end

local function MenuSetup(_, root)
	root:CreateTitle(MelloUI.Widgets.Tr("Quests that start from"))
	local divided = false
	for _, o in ipairs(QL.Panel.Options()) do
		if not o.start and not divided then
			divided = true
			root:CreateDivider()
		end
		root:CreateCheckbox(o.label, o.get, o.set)
	end
end

-- the group dropdown's list: the module's Show Quests For (2.1.116: the book's group plate opens it too)
local function GroupSetup(_, root)
	for _, f in ipairs(FILTERS) do
		root:CreateRadio(MelloUI.Widgets.Tr(f.label), function() return M.db.filter == f.key end, function()
			MelloUI:NotifySettingChanged(M.name, "filter", f.key)
		end)
	end
end
QL.Panel.GroupSetup, QL.Panel.FILTERS = GroupSetup, FILTERS

function QL.Panel:Create(host)
	if self.frame then
		return
	end
	if not host then
		local qm, sf = Column()
		if not (qm and sf) then
			return
		end
	end
	local layer = QL.MapLayer()
	local frame = CreateFrame("Frame", "MelloUIQuestListPanel", host or layer)
	self.frame = frame
	frame:Hide()   -- (Sync shows it)
	frame:EnableMouse(true)
	frame:EnableMouseWheel(true)
	Perf.SetScript(frame, "OnMouseWheel", Swallow)

	-- the list's area: the log's scroll frame, with its border. The page
	-- itself, the divider and the count are the page frame's OWN regions,
	-- under every frame of the page whatever its level (in the game, 2026-10-02:
	-- on a frame at the rows' and the dropdown's level, the kit's parchment,
	-- drawn as a region of that frame, covered the rows and the dropdown's
	-- plate -- "they are there and clickable, just dont see them")
	local list = CreateFrame("Frame", nil, frame)
	frame.list = list
	frame.bg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	if not pcall(frame.bg.SetAtlas, frame.bg, "QuestLog-main-background") then
		MelloUI.Widgets.Paint(frame.bg, "innerPanel", "fill", 1)
	end

	-- the search row: the box on the game's (typing searches every zone), the
	-- menu on the gear
	local search = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
	search:SetAutoFocus(false)
	if search.Instructions then
		search.Instructions:SetText(MelloUI.Widgets.Tr("Search quests"))
	end
	Perf.HookScript(search, "OnTextChanged", function(_, userInput)
		if userInput then
			searched = true
			Ask()
		end
	end)
	Perf.SetScript(search, "OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
		QL.Panel:Update()
	end)
	frame.search = search
	local okM, menu = pcall(CreateFrame, "DropdownButton", nil, frame, "UIPanelIconDropdownButtonTemplate")
	if not okM then
		menu = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
		menu:SetSize(94, 22)
		if menu.SetDefaultText then
			menu:SetDefaultText(MelloUI.Widgets.Tr("Filter"))
		end
	end
	menu:SetupMenu(MenuSetup)
	frame.menu = menu

	-- the switch on the count box: in the layer, not the page (it shows over
	-- the log too), over the page's border
	local switch = CreateFrame("Button", nil, layer, "UIPanelButtonTemplate")
	switch:SetText(MelloUI.Widgets.Tr("Quest List"))
	Perf.SetScript(switch, "OnClick", SwitchClick)
	Perf.HookScript(switch, "OnEnter", SwitchEnter)
	Perf.HookScript(switch, "OnLeave", SwitchLeave)
	switch:Hide()
	frame.switch = switch

	-- on the page, under the search row: the group the list shows (its text
	-- the list's title: the zone, "Dungeons", the search) and how many of its
	-- quests are done, then a divider
	frame.count = frame:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontNormalSmall")
	frame.count:SetPoint("RIGHT", list, "TOPRIGHT", -10, -21)
	frame.count:SetJustifyH("RIGHT")
	local group = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
	group:SetHeight(22)
	group:SetPoint("TOPLEFT", list, "TOPLEFT", 8, -10)
	group:SetPoint("RIGHT", frame.count, "LEFT", -8, 0)
	group:SetupMenu(GroupSetup)
	frame.group = group
	frame.divider = frame:CreateTexture(nil, "ARTWORK")
	frame.divider:SetPoint("TOPLEFT", list, "TOPLEFT", 4, -36)
	frame.divider:SetPoint("TOPRIGHT", list, "TOPRIGHT", -4, -36)
	frame.divider:SetHeight(8)
	if not pcall(frame.divider.SetAtlas, frame.divider, "QuestLog-frame-devider") then
		MelloUI.Widgets.Paint(frame.divider, "trim", "fill", 0.6)
		frame.divider:SetHeight(1)
	end

	-- the rows (headers and quests: one pool), the scroll bar where the log
	-- has its own
	frame.scrollBox = CreateFrame("Frame", nil, frame, "WowScrollBoxList")
	frame.scrollBox:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -46)
	frame.scrollBox:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT")
	frame.scrollBar = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
	QI.RowScrollBar(frame.scrollBar, frame.scrollBox)
	local view = CreateScrollBoxListLinearView()
	-- (a row's height from the log's fonts as they are when the list is laid:
	-- Update)
	view:SetElementExtentCalculator(function(_, entry)
		return entry.header and ROW.headerHeight or rowHeight
	end)
	view:SetElementFactory(function(factory, entry)
		if entry.header then
			factory("Button", InitHeader)
		else
			factory("Button", InitRow)
		end
	end)
	ScrollUtil.InitScrollBoxListWithScrollBar(frame.scrollBox, frame.scrollBar, view)
	-- the rows and the dropdown over the list frame and the kit's frames on
	-- the page (its parchment's painted edges), under the border (the
	-- template's level 100) and the switch
	local rowsLevel = frame:GetFrameLevel() + 3
	frame.scrollBox:SetFrameLevel(rowsLevel)
	group:SetFrameLevel(rowsLevel)
	frame.empty = frame:CreateFontString(nil, "OVERLAY", "MelloUIFont_GameFontDisable")
	frame.empty:SetPoint("CENTER", frame.scrollBox, "CENTER")
	frame.empty:SetWidth(240)
	frame.empty:Hide()

	-- the quest log's and the player's casts counted while the page shows
	-- (QuestList.lua asks only while the map shows, registered the same way);
	-- laid out afresh each time it shows, the sums taken then (the map draws
	-- its pins afresh on showing too)
	Perf.SetScript(frame, "OnShow", function()
		asks, logAsks, casts, searched, handedIn = 0, 0, 0, false, false
		watcher:RegisterEvent("QUEST_LOG_UPDATE")
		watcher:RegisterEvent("QUEST_TURNED_IN")
		watcher:RegisterEvent("GROUP_ROSTER_UPDATE")   -- (2.1.54: the party marks, PartyChanged)
		watcher:RegisterEvent("UNIT_QUEST_LOG_CHANGED")
		if watcher.RegisterUnitEvent then
			watcher:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		else
			watcher:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
		end
		QuestsMoved()
		QL.Panel:Update()
	end)
	Perf.HookScript(frame, "OnHide", function()
		watcher:UnregisterAllEvents()
		asks, logAsks, casts, searched, handedIn = 0, 0, 0, false, false
	end)
	-- a new palette: the rows laid again in it while the page shows (a hidden
	-- page is laid afresh on its next show). Only a palette TABLE the list
	-- was not laid in: 'palette' goes out for a Kit Colours change too, the
	-- palette unchanged
	MelloUI:On("palette", function()
		if laid.palette ~= MelloUI.Palette then
			QL.Panel:Update()
		end
	end, "Quest List panel")
	-- new fonts (the Fonts module: a face, a size, the outline): the rows laid
	-- again in them while the page shows -- their height comes from the
	-- fonts as the list was laid, and a row a scroll brings into view takes
	-- the fonts as they are now (no quest event need follow a size change)
	MelloUI:On("fonts", function()
		if laid.font ~= ListFont() then
			QL.Panel:Update()
		end
	end, "Quest List panel")

	self:Home(host)
end

-- where the page lies (above): the game's quest column (host nil: its scroll frame's rect, the log's art, the switch
-- on the count box; the page following the column's show and hide) or a host of MelloUI's own map (its whole rect:
-- the search row on top, the list under it, the map's own panel under all); false when the game's column is not there
function QL.Panel:Home(host)
	local frame = self.frame
	local list, search, menu, switch = frame.list, frame.search, frame.menu, frame.switch
	if host then
		self.host = host
		frame:SetParent(host)
		frame:ClearAllPoints()
		frame:SetAllPoints(host)
		search:ClearAllPoints()
		search:SetPoint("TOPLEFT", host, "TOPLEFT", 8, -4)
		search:SetPoint("RIGHT", host, "RIGHT", -34, 0)
		search:SetHeight(ROW.searchHeight)
		menu:ClearAllPoints()
		menu:SetPoint("LEFT", search, "RIGHT", 4, 0)
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -(ROW.searchHeight + 10))
		list:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -8, 0)
		frame.bg:Hide()
		if frame.border then
			frame.border:Hide()
		end
		switch:Hide()
		return true
	end
	local qm, sf = Column()
	if not (qm and sf) then
		return false
	end
	self.host = nil
	frame:SetParent(QL.MapLayer())
	frame:ClearAllPoints()
	local area = qm.ContentsAnchor or qm
	frame:SetPoint("TOPLEFT", area, "TOPLEFT")
	frame:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT")
	list:ClearAllPoints()
	list:SetAllPoints(sf)
	frame.bg:ClearAllPoints()
	frame.bg:SetAllPoints(sf.Background or list)
	frame.bg:Show()
	if not frame.border then
		local okB, border = pcall(CreateFrame, "Frame", nil, list, "QuestLogBorderFrameTemplate")
		frame.border = okB and border or nil
	end
	if frame.border then
		frame.border:Show()
	end
	search:ClearAllPoints()
	if sf.SearchBox then
		search:SetAllPoints(sf.SearchBox)
	else
		search:SetPoint("BOTTOMLEFT", sf, "TOPLEFT", 6, 7)
		search:SetSize(200, ROW.searchHeight)
	end
	menu:ClearAllPoints()
	if sf.SettingsDropdown then
		menu:SetPoint("CENTER", sf.SettingsDropdown, "CENTER")
	else
		menu:SetPoint("BOTTOMRIGHT", sf, "TOPRIGHT", 19, 7)
	end
	switch:ClearAllPoints()
	local box = _G.QuestLogCount
	if box then
		switch:SetAllPoints(box)
	else
		switch:SetSize(100, 20)
		switch:SetPoint("LEFT", search, "RIGHT", 3, 0)
	end
	switch:SetFrameLevel((frame.border or frame):GetFrameLevel() + 10)
	if not self.columnHooked then
		-- the page follows the column: its show and hide, the map's included
		self.columnHooked = true
		Perf.HookScript(qm, "OnShow", SyncColumn)
		Perf.HookScript(qm, "OnHide", SyncColumn)
		Perf.HookScript(sf, "OnShow", SyncColumn)
		Perf.HookScript(sf, "OnHide", SyncColumn)
	end
	return true
end

-- (MelloUI's map) the page laid in `host` (made there when it was never made: the game's map may never have loaded)
function QL.Panel:Mount(host)
	if not self.frame then
		self:Create(host)
	elseif self.host ~= host then
		self:Home(host)
	end
	self:Sync()
	self:Update(true)   -- (shown already: laid again off the paper, OnPaper; quiet, nothing else changed)
	return self.frame ~= nil
end

-- (MelloUI's map) shown or hidden with the map's tab; laid afresh on its show (its OnShow)
function QL.Panel:HostShow(on)
	self.hostShown = on and true or false
	self:Sync()
end

-- (MelloUI's map off) the page back to the game's column; kept hidden where it lies when that is not there
function QL.Panel:Unmount()
	if not (self.frame and self.host) then
		return
	end
	self.hostShown = false
	if self:Home(nil) then
		self:Sync()
		self:Update(true)   -- (shown there: laid again on the paper, OnPaper)
	else
		self.frame:Hide()
	end
end

function QL.Panel:Apply()
	if not self.frame then
		return
	end
	self:Sync()
	self:Update()
end

-- Turn a flat list of rows into header + row entries.
-- groupOf(row) -> key, name; groups are ordered by the level of their first quest.
local function BuildEntries(rows, groupOf, showZone)
	local db = M.db
	local groups, order = {}, {}
	local done, total = 0, 0
	local level = QL.Plain(UnitLevel("player")) or 60
	for _, row in ipairs(rows) do
		if QL.Eligible(row) and QL.StartShown(row) then
			local completed = QL.IsCompleted(row[QL.F_ID])
			total = total + 1
			if completed then
				done = done + 1
			end
			local key, name, sortLevel = groupOf(row)
			local group = groups[key]
			if not group then
				group = { key = key, name = name, rows = {}, done = 0, total = 0, level = sortLevel or row[QL.F_LEVEL], single = key == "single" }
				groups[key] = group
				order[#order + 1] = group
			end
			group.total = group.total + 1
			if completed then
				group.done = group.done + 1
			end
			if not (completed and db.hideCompleted) then
				local onQuest = not completed and QL.IsOnQuest(row[QL.F_ID])
				-- (what the game asks first -- another quest, a skill, a standing --
				-- keeps a quest from being one to pick up now: QL.Unmet)
				local unmet = not (completed or onQuest) and QL.Unmet(row) or nil
				group.rows[#group.rows + 1] = {
					row = row, completed = completed, onQuest = onQuest, showZone = showZone,
					ready = onQuest and QL.IsReadyForTurnIn(row[QL.F_ID]) or false,
					available = not onQuest and not unmet and row[QL.F_REQ] <= level,
					unmet = unmet,
					hidden = not (completed or onQuest) and QL.IsHidden(row[QL.F_ID]) or nil,
					step = (key:sub(1, 5) == "chain") and QL.chainStep and QL.chainStep[row] or nil,
				}
			end
		end
	end
	table.sort(order, function(a, b)
		if a.level ~= b.level then return a.level < b.level end
		return a.name < b.name
	end)
	-- Chain groups read top to bottom in chain order.
	for _, group in ipairs(order) do
		if group.key:sub(1, 5) == "chain" then
			table.sort(group.rows, function(a, b)
				if (a.step or 0) ~= (b.step or 0) then return (a.step or 0) < (b.step or 0) end
				return QL.ByLevel(a.row, b.row)
			end)
		end
	end
	local entries = {}
	for _, group in ipairs(order) do
		if #group.rows > 0 or not db.hideCompleted then
			entries[#entries + 1] = { header = true, key = group.key, name = group.name, done = group.done, total = group.total,
				collapsed = QL.collapsed[group.key] and true or false }
			if not QL.collapsed[group.key] then
				-- (0.19.9, the user's pick B) the quests left first; the done ones
				-- in a Done section under them, shut until opened (Hide
				-- Completed leaves them out above: no section)
				local nDone = 0
				for _, e in ipairs(group.rows) do
					if e.completed then
						nDone = nDone + 1
					else
						entries[#entries + 1] = e
					end
				end
				if nDone > 0 then
					local open = QL.doneOpen[group.key] and true or false
					entries[#entries + 1] = { header = true, sub = true, key = group.key .. "#done", parent = group.key,
						name = string.format(DONE_SECTION, nDone), done = nDone, total = nDone, collapsed = not open }
					if open then
						for _, e in ipairs(group.rows) do
							if e.completed then
								entries[#entries + 1] = e
							end
						end
					end
				end
			end
		end
	end
	return entries, done, total
end

function QL.Panel:Schedule()
	asks = asks + 1
	Ask()
end

-- Two lists hold the same when every header and row says the same (the
-- rows' quest data are shared tables, so the same quest is the same table)
local function SameEntries(a, b)
	if not (a and b) or #a ~= #b then
		return false
	end
	for i = 1, #a do
		local x, y = a[i], b[i]
		if x.header then
			if not (y.header and x.key == y.key and x.name == y.name and x.done == y.done and x.total == y.total
				and x.collapsed == y.collapsed) then
				return false
			end
		elseif y.header or x.row ~= y.row or x.completed ~= y.completed or x.onQuest ~= y.onQuest or x.ready ~= y.ready
			or x.available ~= y.available or x.unmet ~= y.unmet or x.showZone ~= y.showZone or x.step ~= y.step
			or x.hidden ~= y.hidden then
			return false
		end
	end
	return true
end

local inkLabels = nil   -- the page's own texts and their inks, listed once

--------------------------------------------------------------------------------
-- (2.1.52, stage 2; the user's pick A of the sketch, 2026-11-14: "A centred message") Without Questie the Quest List
-- has no quests (Core/QuestSource.lua: MelloUI has no quest data of its own). Its search row, its filter and its list
-- are not there then: the page says what it is for and what it needs -- the game's "!", a gold title, two lines and
-- Get Questie (the Addons page, on Questie's card). Nothing in the chat, no pop-up. Questie is there or not for the
-- whole session; the hint is made the first time the page shows without it.
--------------------------------------------------------------------------------

local HINT = {
	TOP = 44,        -- the "!" from the list's top
	ICON = 40,
	GAP = 12,        -- under the "!", under the lines
	LINE = 6,        -- between the title and the lines, and between the lines
	PAD = 2,         -- the texts' room at each side (the first line fits MelloUI's map's column in one line)
	BUTTON_H = 22,
	title = "The Quest List needs Questie",
	lines = { "It lists every quest of a zone from Questie's quest data.", "Get Questie, then type /reload." },
}
QL.HINT = HINT

local HintClick = Perf.Shared("OnClick on the Quest List's Get Questie", function()
	MelloUI:PlayUISound("click")
	MelloUI.Integrations.Open("Questie")
end, "script")

-- true while the hint stands in the list's place (the page then lays no list)
function QL.Panel:Hint()
	local frame = self.frame
	local QS = MelloUI.QuestSource
	if not QS or QS.Questie() then
		return false
	end
	local W = MelloUI.Widgets
	local hint = frame.hint
	if not hint then
		hint = CreateFrame("Frame", nil, frame)
		hint:SetAllPoints(frame.list)
		hint:SetFrameLevel(frame:GetFrameLevel() + 3)
		hint.icon = hint:CreateTexture(nil, "ARTWORK")
		hint.icon:SetSize(HINT.ICON, HINT.ICON)
		hint.icon:SetPoint("TOP", hint, "TOP", 0, -HINT.TOP)
		MelloUI.Icons.Set(hint.icon, "quest_mark", HINT.ICON)
		hint.title = W.Text(hint, "GameFontNormalLarge", HINT.title, "selectedTrim")
		hint.title:SetJustifyH("CENTER")
		hint.title:SetPoint("TOP", hint.icon, "BOTTOM", 0, -HINT.GAP)
		hint.lines = {}
		local above = hint.title
		for i, text in ipairs(HINT.lines) do
			local fs = W.Text(hint, "GameFontHighlight", text, "text")
			fs:SetJustifyH("CENTER")
			fs:SetWordWrap(true)
			fs:SetPoint("TOP", above, "BOTTOM", 0, -HINT.LINE)
			hint.lines[i], above = fs, fs
		end
		local b = W.Button(hint, MelloUI.Integrations.GetLabel("Questie"), 60, nil, { onClick = HintClick, height = HINT.BUTTON_H })
		b:SetWidth(math.max(60, math.floor((b:GetFontString():GetStringWidth() or 40) + 0.5) + 26))
		b:SetPoint("TOP", above, "BOTTOM", 0, -HINT.GAP)
		hint.button = b
		frame.hint = hint
	end
	-- the list's parts out of sight (the switch back to the game's log stays, in the game's column)
	for _, part in ipairs({ frame.search, frame.menu, frame.group, frame.count, frame.divider, frame.scrollBox,
		frame.scrollBar, frame.empty }) do
		part:Hide()
	end
	-- the texts as wide as the page is now (the game's column and MelloUI's map are not one width)
	local w = QL.Plain(frame.list:GetWidth())
	w = math.max(160, (type(w) == "number" and w or 300) - 2 * HINT.PAD)
	hint.title:SetWidth(w)
	for _, fs in ipairs(hint.lines) do
		fs:SetWidth(w)
	end
	-- in ink on the parchment, as the page's other texts
	local paper = OnPaper()
	if paper then
		QI.Ink(hint.title, "title")
	else
		QI.Plain(hint.title, true)
	end
	for _, fs in ipairs(hint.lines) do
		if paper then
			QI.Ink(fs, "text")
		else
			QI.Plain(fs, true)
		end
	end
	hint:Show()
	return true
end

-- `quiet` (a rebuild an event or a map change asked for): the list is laid
-- out again only when what it would show differs from what it shows (every
-- row's button set up anew and the kit's rows skinned again, for the same
-- list, was the bulk of a rebuild's time -- /melloperf, 2026-09-24). A
-- click, a filter, a setting or showing the panel always lay it out.
-- (2.1.116, the book's Quest List too: MelloUI_Book/BookQuestList.lua) what the list shows for the search `term`
-- (lower case, trimmed; "" for none) and the module's settings: its entries (BuildEntries: the headers and the rows),
-- its title (the group dropdown's), how many of its quests are done of how many, and the line an empty list shows
-- (nil when it has entries); nil while the quests are not read yet
function QL.Panel:Entries(term)
	if not QL.byZone then
		return nil
	end
	local db, data = M.db, QL.Data()
	QL.SyncTracked()

	local rows, title, groupOf, showZone

	local function ByZoneGroup(row)
		local zone = QL.ZoneOf(row)
		return "zone" .. zone, QL.ZoneShown(zone) or "Unknown zone"
	end
	local function DungeonLevel(id)
		-- Instances Wowhead has no level for (Forever's new ones) sort by
		-- their lowest quest instead.
		local lv = data.dungeonLevel and data.dungeonLevel[id]
		return (lv and lv[1] > 0) and lv[1] or nil
	end
	local function DungeonName(id)
		local name = QL.DungeonShown(id) or "Dungeon"
		local lv = data.dungeonLevel and data.dungeonLevel[id]
		if lv and lv[1] > 0 then
			-- the level range in the header's own colour (a grey code of its
			-- own before 0.14.0: small text is never the muted text)
			name = string.format("%s (%d-%d)", name, lv[1], lv[2] > 0 and lv[2] or lv[1])
		end
		return name
	end
	local function ByChainGroup(row)
		if row[QL.F_DUNGEON] ~= 0 and data.dungeons[row[QL.F_DUNGEON]] then
			return "dungeon" .. row[QL.F_DUNGEON], DungeonName(row[QL.F_DUNGEON]), DungeonLevel(row[QL.F_DUNGEON])
		end
		if row[QL.F_CHAIN] ~= 0 and data.chains[row[QL.F_CHAIN]] then
			return "chain" .. row[QL.F_CHAIN], data.chains[row[QL.F_CHAIN]]
		end
		return "single", "Single quests"
	end
	-- allRows is already sorted by level; filtering keeps that order.
	local function AllRows(include)
		if not include then
			return QL.allRows
		end
		local list = {}
		for _, row in ipairs(QL.allRows) do
			if include(row) then list[#list + 1] = row end
		end
		return list
	end

	if term ~= "" then
		local function Matches(row)
			local text = QL.searchText[row]
			return text ~= nil and text:find(term, 1, true) ~= nil
		end
		rows, title, showZone = AllRows(Matches), "Search: " .. term, false
		for _, row in ipairs(QL.eventRows) do
			if Matches(row) then rows[#rows + 1] = row end
		end
		table.sort(rows, QL.ByLevel)
		groupOf = function(row)
			if row[QL.F_EVENT] ~= 0 then
				return "event" .. row[QL.F_EVENT], data.events[row[QL.F_EVENT]] or "Event"
			end
			return ByZoneGroup(row)
		end
	elseif db.filter == "all" then
		rows, title, showZone, groupOf = AllRows(), "All quests", false, ByZoneGroup
	elseif db.filter == "continent" then
		local c, cname = QL.CurrentContinent()
		title = cname or "Unknown continent"
		rows, showZone, groupOf = AllRows(function(row) return c ~= nil and (data.zoneContinent[QL.ZoneOf(row)] == c) end), false, ByZoneGroup
	elseif db.filter == "class" then
		title, showZone = "Class quests", true
		rows = AllRows(function(row) return row[QL.F_CLASS] ~= 0 end)
		groupOf = function(row)
			if row[QL.F_CHAIN] ~= 0 and data.chains[row[QL.F_CHAIN]] then
				return "chain" .. row[QL.F_CHAIN], data.chains[row[QL.F_CHAIN]]
			end
			return ByZoneGroup(row)
		end
	elseif db.filter == "dungeons" or db.filter == "raids" then
		local wantRaid = db.filter == "raids"
		title, showZone = wantRaid and "Raids" or "Dungeons", true
		rows = AllRows(function(row)
			return row[QL.F_DUNGEON] ~= 0 and ((data.raids[row[QL.F_DUNGEON]] == true) == wantRaid)
		end)
		groupOf = function(row)
			return "dungeon" .. row[QL.F_DUNGEON], DungeonName(row[QL.F_DUNGEON]), DungeonLevel(row[QL.F_DUNGEON])
		end
	elseif db.filter == "events" then
		rows, title, showZone = QL.eventRows, "Holidays and world events", false
		groupOf = function(row)
			return "event" .. row[QL.F_EVENT], data.events[row[QL.F_EVENT]] or "Event"
		end
	else
		local areaID, name = QL.CurrentAreaID()
		title = name or "Unknown zone"
		rows, showZone, groupOf = areaID and QL.byZone[areaID] or {}, false, ByChainGroup
	end

	local entries, done, total = BuildEntries(rows, groupOf, showZone)
	local empty = nil
	if #entries == 0 then
		local filtered = false
		for _, k in ipairs(QL.START_KINDS) do
			filtered = filtered or db[k.setting] == false
		end
		empty = term ~= "" and "Nothing found." or (total == 0 and (filtered and "No quests match the filter."
			or "No quests known for this zone.") or "All completed.")
	end
	return entries, title, done, total, empty
end

function QL.Panel:Update(quiet)
	local frame = self.frame
	if not frame or not QL.byZone then
		return
	end
	-- laid while the page shows (the log shown instead: laid afresh as the
	-- page shows)
	if not frame:IsShown() then
		return
	end
	if self:Hint() then
		return   -- (2.1.52: no Questie, no quests -- the hint in the list's place)
	end
	local term = frame.search and frame.search:GetText() or ""
	term = term:lower():gsub("^%s+", ""):gsub("%s+$", "")
	local entries, title, done, total, empty = self:Entries(term)
	if not entries then
		return
	end
	-- besides the entries, a row's look follows the tracked quest (its pin),
	-- the level (the difficulty colours), the parchment (the ink and the
	-- stamp) and the quest log's fonts (the Fonts module)
	local level = QL.Plain(UnitLevel("player"))
	local paper = OnPaper() and true or false
	local font = ListFont()
	-- and the palette (the text colours: a pass after a switch lays it again)
	local palette = MelloUI.Palette
	if quiet and not (revealKey and GetTime() < revealUntil) and laid.title == title and laid.done == done
		and laid.total == total and laid.tracked == QL.trackedQuestID and laid.level == level and laid.paper == paper
		and laid.font == font and laid.palette == palette and SameEntries(laid.entries, entries) then
		return
	end
	laid.entries, laid.title, laid.done, laid.total, laid.tracked = entries, title, done, total, QL.trackedQuestID
	laid.level, laid.paper, laid.font, laid.palette = level, paper, font, palette
	rowHeight = QI.RowHeight(QI.RowFonts())
	-- the title on the group dropdown (kept over its selection's label)
	if frame.group.OverrideText then
		frame.group:OverrideText(title)
	end
	frame.count:SetText(MelloUI.Widgets.Tr("%d of %d done"):format(done, total))   -- (2.1.60: in German too)
	artLaid = artLaid + 1   -- (each row's art set again as it is laid: NewArt)
	frame.scrollBox:SetDataProvider(CreateDataProvider(entries), ScrollBoxConstants.RetainScrollPosition)
	if empty then
		frame.empty:SetText(MelloUI.Widgets.Tr(empty))
		frame.empty:Show()
	else
		frame.empty:Hide()
	end
	-- the page's own texts in ink on the parchment too (user, 2026-09-23: the
	-- count, the empty list's line)
	if not inkLabels then
		inkLabels = { { frame.count, "text" }, { frame.empty, "text" } }
	end
	for _, l in ipairs(inkLabels) do
		if l[1] then
			if paper then
				QI.Ink(l[1], l[2])
			else
				QI.Plain(l[1], true)
			end
		end
	end
end

-- Show one group (a dungeon, a raid, a chain) after a click elsewhere: the
-- column on the list, the list switched, the other groups folded, scrolled to
-- it, and the title and the group's header pulsed so the change is seen.
function QL.Panel:Reveal(key, filter)
	local frame = self.frame
	if M.db.view ~= "list" then
		M.db.view = "list"
		self:Sync()
	end
	if filter and M.db.filter ~= filter then
		M.db.filter = filter
		MelloUI:NotifySettingChanged(M.name, "filter", filter)
	end
	revealKey, revealUntil = key, GetTime() + 2
	self:Update()
	if not (frame and frame:IsShown()) then
		return false
	end
	local provider = frame.scrollBox.GetDataProvider and frame.scrollBox:GetDataProvider()
	local index = nil
	if provider and provider.Enumerate then
		for i, entry in provider:Enumerate() do
			if entry.header and entry.key == key then
				index = i
				break
			end
		end
	end
	if index and frame.scrollBox.ScrollToElementDataIndex then
		pcall(frame.scrollBox.ScrollToElementDataIndex, frame.scrollBox, index,
			ScrollBoxConstants and ScrollBoxConstants.AlignBegin or 0, 0)
	end
	-- the title row (the group dropdown and the count), not the whole page
	if not frame.titleArea then
		frame.titleArea = CreateFrame("Frame", nil, frame)
		frame.titleArea:SetPoint("TOPLEFT", frame.group, "TOPLEFT", -4, 3)
		frame.titleArea:SetPoint("BOTTOM", frame.group, "BOTTOM", 0, -3)
		frame.titleArea:SetPoint("RIGHT", frame.list, "RIGHT", -4, 0)
	end
	Pulse(frame.titleArea, 0)
	return index ~= nil
end

MelloUI:Profile("QuestList", "panel rebuild", QL.Panel.Update)
MelloUI:On("language", function()
	if QL.Panel.frame then
		QL.Panel:Sync()
	end
end, "QuestListPanel.Language")
