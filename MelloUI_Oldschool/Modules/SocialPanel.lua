--------------------------------------------------------------------------------
-- MelloUI - Social Panel
--
-- The social window (FriendsFrame: Contacts with its Friends / Ignore /
-- Recent Allies top tabs, the Raid pane, Quick Join; this client's Camelot
-- FriendsFrame.xml, the classic Blizzard_RaidUI raid pane) dressed in the
-- painted kit (Modules/Kit.lua) on the game's own layout, by the rule
-- book's fixed looks:
--   the window shell (outer rail, one page stone, the Battle.net icon at
--   the medallion size on the disc in the ring, title plate, close), the
--   inset rail, bottom and top tabs, the Battle.net band on the header
--   plate, friend rows' hover as the plate's hover look (shown on hover
--   only, as the game's highlight is), the selected friend or ignored name
--   in the kit's active look (its locked highlight), pending-invite headers on the
--   category plate, online / offline dividers, the invite icon button on
--   the cog, red buttons, dropdowns, check boxes and scroll bars by the
--   sweep; the ignore list window the same; the raid pane's group boxes per
--   the user's G pick (kit_raw/social_catalog.png), its raid info popup's
--   column headers GC1 and rows' hover.
-- The client's newer social window (SocialUIFrame, Blizzard_SocialUI: side
-- tabs from a pool, pages of friend cards in scroll boxes) the same way:
-- the shell wrapped outward, side tabs, the band, cards on the list plate,
-- headers on the category plate, dividers, search field, and the pages
-- kept inside the double rail (0.20.1).
-- Covers the Dark Mode group "social". /socdump [frames|reps].
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
-- frames made in a game window: Core's maker, so the game's gamepad
-- navigation never walks an open window for each one (MelloUI.Safe.CreateFrame)
local CreateFrame = MelloUI.Safe.CreateFrame
local Perf = MelloUI.Perf:Scope("SocialPanel")
local hooksecurefunc = Perf.hooksecurefunc
-- one handler for every frame it is hooked on, wrapped once (user,
-- 2026-09-24: the shared handlers)
local Shared = Perf.Shared or function(_, fn) return fn end
local Kit = MelloUI.Kit
-- what the kit keeps beside the game's frames (Kit.lua: weak-keyed, never keys on them)
local repOf = MelloUI.Kept.repOf

local M = MelloUI:RegisterModule("SocialPanel", {
	title = "Social Panel Kit",
	desc = "The social window (contacts, raid, quick join) dressed in the painted kit on the game's own layout.",
	window = { label = "Social window", desc = "Contacts, raid and quick join in the kit.", tab = "Windows", order = 10,
		firstOpen = true },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local skin = nil
local active = false
local hooked = false

local function IsActive()
	return active
end

local function Replace(region, opts)
	if not region then
		return nil
	end
	local rep, key = Kit:Replace(region, opts)
	if not rep then
		if key then
			MelloUI:Notice("Social panel: no kit piece mapped for %s", tostring(key))
		end
		return nil
	end
	skin.reps[#skin.reps + 1] = rep
	if active then
		rep:Enable()
	end
	return rep
end

--------------------------------------------------------------------------------
-- Dressing in steps (/melloperf, 2026-09-24: the window's first open cost
-- 26 ms in one frame: every page, the ignore list window, the raid pane and
-- each friend row's hover plate were made in its OnShow, most of them
-- hidden). The first open now dresses what that first frame shows: the
-- shell, the tabs, the page on show and the controls on it. The rest (the
-- other pages, the ignore list and raid info windows, popups, a row's invite
-- and summon buttons while the game hides them, the rows' hover plates) is
-- made after it, a few ms per frame while the game is idle, and at once
-- where a part shows (or a row is hovered) before its turn: nothing ever
-- shows the game's look for a frame, and the finished window is the same.
-- The sweep (`Kit:SweepControls`) walks what is shown; a hidden part is
-- swept when it shows or in its idle turn.
--------------------------------------------------------------------------------

local IDLE_BUDGET = 2       -- ms of parts per idle frame (one part may run past it)

local swept = setmetatable({}, { __mode = "k" })     -- [frame] = GetTime() of its last sweep
local pending = setmetatable({}, { __mode = "k" })   -- [frame] = depth: a hidden part not swept yet
local jobs = setmetatable({}, { __mode = "k" })      -- [frame] = what is still to be made for it
local queued = setmetatable({}, { __mode = "k" })    -- [frame] = true while it waits in the queue
local watched = setmetatable({}, { __mode = "k" })   -- [frame] = true: its OnShow makes what it waits for
local pages = setmetatable({}, { __mode = "k" })     -- [page] = { depth, dress }: re-swept on every show
local rowBoxes = setmetatable({}, { __mode = "k" })  -- [scroll box] = true: its rows are ours (SkinFriendRow...)
local secure = setmetatable({}, { __mode = "k" })    -- [frame] = true: a secure frame, swept once, in an idle turn (the raid's members)
local queue, head = {}, 1                            -- the parts, in the order they are made when idle
local openedAt = nil                                 -- GetTime() of the window's last open
local idle = CreateFrame("Frame")
local idling = false

local SweepShown, DressPage, Run, IdleTick

local function StartIdle()
	if not idling and active and head <= #queue then
		idling = true
		Perf.SetScript(idle, "OnUpdate", IdleTick)
	end
end

local function Queue(frame, job)
	if job then
		jobs[frame] = job
	end
	if not queued[frame] then
		queued[frame] = true
		queue[#queue + 1] = frame
	end
	StartIdle()
end

-- The kit gives some parts their onEnable after making them (a search box's
-- text inset past the plate's cap): the parts a step made are switched on
-- once more after it, as the first open's all are (Dress), and, as there, the
-- plates that follow the game's art (a tab's plain and open plates) are then
-- shown as that art is: Enable shows every plate, and the game shows or hides
-- a header tab's art through SetShown, which runs none of the kit's Show /
-- Hide hooks (review, 2026-09-24: a tab made after the first open showed both
-- of its plates for the session). `n`, `f`: the reps and followers before it.
local function EnableFrom(n, f)
	if active then
		local reps = skin.reps
		for i = n + 1, #reps do
			reps[i]:Enable()
		end
		local followers = skin.followers
		for i = f + 1, #followers do
			local entry = followers[i]
			entry.rep:SetShown(entry.region:IsShown())
		end
	end
end

-- a part's OnShow (hooked once, one handler for all): what it waits for is
-- made now, in the frame it shows; a page is swept again on every show (its
-- pooled rows and tabs come and go)
local PartShown = Shared("OnShow on a hidden part", function(frame)
	if not (active and skin and (skin.built or skin.socialBuilt)) then
		return
	end
	local n, f = #skin.reps, #skin.followers
	Run(frame)
	if pages[frame] then
		DressPage(frame)
	end
	EnableFrom(n, f)
end, "script")

local function Watch(frame)
	if not watched[frame] then
		watched[frame] = true
		Perf.HookScript(frame, "OnShow", PartShown)
	end
end

-- a hidden part: made on its first show, or in its idle turn (a page: its
-- own dress, then the sweep of what it shows)
local function Later(frame, depth, job)
	if depth then
		local d = pending[frame]
		pending[frame] = d and math.min(d, depth) or depth
	end
	local page = pages[frame]
	if page and page.dress and not job and depth then
		job = page.dress
	end
	-- (never a hook on a secure frame, the raid's member buttons: they hold
	-- no control, their idle turn is enough)
	if not watched[frame] and not (frame.IsProtected and frame:IsProtected()) then
		Watch(frame)
	end
	Queue(frame, job)
end

-- what a part waits for, made now; in an idle turn one step at a time (a
-- page's sweep waits for the next turn after its own dress)
function Run(frame, idleTurn)
	queued[frame] = nil
	local job = jobs[frame]
	if job then
		jobs[frame] = nil
		job(frame)
		if idleTurn and pending[frame] then
			Queue(frame)
			return
		end
	end
	local depth = pending[frame]
	if depth then
		SweepShown(frame, pages[frame] and pages[frame].depth or depth)
	end
end

-- the kit's sweep over `frame`'s own children only (at the kit's depth
-- limit it classifies them and walks no further): the walk below it is ours,
-- into the shown children only
local function Classify(frame)
	Kit:SweepControls(frame, Replace, skin, nil, 8)
end

local function Walk(depth, now, ...)
	for i = 1, select("#", ...) do
		local child = select(i, ...)
		-- (as the kit's sweep: never into a scroll bar, never past depth 8).
		-- A list whose rows are dressed by the row skin below is swept once,
		-- in an idle turn: the row skin makes all a row shows. A secure frame
		-- (a raid member's button) holds no control (its own look, if any, is
		-- its parent's sweep's): swept once, in its idle turn, never in the
		-- frame the window opens in (review, 2026-09-24: the raid's 40 members
		-- were 1.3 ms of the Raid tab's first open, and 1 ms of one idle turn)
		if depth <= 8 and not (child.Track and child.Track.Thumb) and not secure[child] then
			if swept[child] == nil and not pages[child] and child.IsProtected and child:IsProtected() then
				secure[child] = true
				pending[child] = depth
				Queue(child)
			elseif child:IsShown() and not rowBoxes[child] then
				if pages[child] then
					DressPage(child)
				else
					SweepShown(child, depth, now)
				end
			elseif swept[child] == nil then
				Later(child, depth)
			end
		end
	end
end

function SweepShown(frame, depth, now)
	now = now or GetTime()
	if swept[frame] == now then
		return
	end
	swept[frame] = now
	pending[frame] = nil
	Classify(frame)
	Walk(depth + 1, now, frame:GetChildren())
end

-- a page: its own dress (each step made once; cheap once made), then the
-- sweep of what it shows. `depth` is the page's in the kit's sweep: 1 under
-- the window, 0 for the raid pane and the raid info window, which were
-- swept on their own
function DressPage(page)
	local p = pages[page]
	if p.dress then
		p.dress(page)
	end
	SweepShown(page, p.depth)
end

-- the idle turns: a few ms of parts per frame while the window is open (on
-- again at its next open: nothing of it runs while it is closed, WINDOW-RULES
-- 2f), never in the frame it opened in, never in a fight (on again when it
-- ends). A page (its own dress, or the sweep of all it holds: the raid pane's
-- is ~2.7 ms) is the largest part: it starts a frame, it never follows other
-- parts in one (review, 2026-09-24: small parts to just under the budget,
-- then the raid pane, made one idle frame 5.8 ms)
function IdleTick()
	local sf = _G.SocialUIFrame
	local open = (FriendsFrame and FriendsFrame:IsShown()) or (sf and sf:IsShown())
	if not (active and skin and (skin.built or skin.socialBuilt)) or head > #queue or not open then
		idling = false
		Perf.SetScript(idle, "OnUpdate", nil)
		if head > #queue then
			queue, head = {}, 1
		end
		return
	end
	if InCombatLockdown() then
		idling = false
		Perf.SetScript(idle, "OnUpdate", nil)
		idle:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	if GetTime() == openedAt then
		return
	end
	local t0 = debugprofilestop()
	local ran = false
	while head <= #queue do
		local frame = queue[head]
		if ran and queued[frame] and pages[frame] then
			break
		end
		queue[head] = false
		head = head + 1
		if queued[frame] then
			ran = true
			local n, f = #skin.reps, #skin.followers
			Run(frame, true)
			EnableFrom(n, f)
			if debugprofilestop() - t0 >= IDLE_BUDGET then
				break
			end
		end
	end
end

Perf.SetScript(idle, "OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	StartIdle()
end)

--------------------------------------------------------------------------------
-- Rows
--------------------------------------------------------------------------------

-- A plate that stands in for a row's highlight: the hover look, shown while
-- the mouse is over the row (the game's highlight texture draws itself on
-- hover; a replacement region must be shown by hand). Made on the row's
-- first hover or in an idle turn (it shows on hover only): the row's
-- OnEnter makes it before the frame the highlight would show in. The game's
-- highlight is faded at once all the same: the game locks it on the selected
-- friend / ignored name (LockHighlight), where it draws without a hover
-- (review, 2026-09-24: the stock bar showed on the first frame, and all
-- fight long, until the plate was made); the plate's own fade takes over
-- once it is made.
local plates = setmetatable({}, { __mode = "k" })    -- [row] = its hover plate
local plateOf = setmetatable({}, { __mode = "k" })   -- [row] = the highlight a plate is still to be made for (faded by hand while on)
local hovered = setmetatable({}, { __mode = "k" })   -- [row] = true while the mouse is over it

local function SyncPlate(row)
	local rep = plates[row]
	if active and rep then
		rep.object:SetShown(hovered[row] == true)
	end
end

local function MakePlate(row)
	local highlight = plateOf[row]
	if not (highlight and active) then
		return
	end
	plateOf[row] = nil
	local rep = Replace(highlight, { as = "FriendsRowHighlight", rect = row, button = row })
	repOf[row] = rep or false
	if not rep then
		-- (no piece for it, the tuning's "leave this one alone": the game's own)
		Kit:Unfade(highlight)
		return
	end
	plates[row] = rep
	local enable = rep.Enable
	rep.Enable = function(self)
		enable(self)
		SyncPlate(row)
	end
	SyncPlate(row)
end

local RowEnter = Shared("OnEnter on a list row", function(row)
	hovered[row] = true
	MakePlate(row)
	SyncPlate(row)
end, "script")
local RowLeave = Shared("OnLeave on a list row", function(row)
	hovered[row] = nil
	SyncPlate(row)
end, "script")

-- The selected friend or ignored name: the game locks the row's highlight
-- (FriendsFrame_FriendButtonSetSelection, IgnoreList_SetButtonSelected:
-- LockHighlight / UnlockHighlight), and that highlight is faded under the
-- kit, so nothing showed which one was selected (review, 2026-09-28). The
-- row wears the active look while it is locked (Kit:SetActive, 0.15.0: the
-- one look for whatever is selected); a recycled row gets its state from
-- the game's own Lock / Unlock in its update.
local locked = setmetatable({}, { __mode = "k" })   -- [row] = true while the game locks its highlight

local function SyncLocked(row)
	Kit:SetActive(row, active and locked[row] == true, row, "rect")
end

local RowLock = Shared("LockHighlight on a list row", function(row)
	locked[row] = true
	SyncLocked(row)
end)
local RowUnlock = Shared("UnlockHighlight on a list row", function(row)
	locked[row] = nil
	SyncLocked(row)
end)
-- (0.20.1) the new social window's cards and rows say it in one call (SetHighlightLocked(locked))
local RowLocked = Shared("SetHighlightLocked on a list row", function(row, on)
	locked[row] = on and true or nil
	SyncLocked(row)
end)

local function HoverPlate(row, highlight)
	if not (row and highlight) or repOf[row] ~= nil then
		return
	end
	repOf[row] = false
	plateOf[row] = highlight
	if active then
		Kit:Fade(highlight)
	end
	Perf.HookScript(row, "OnEnter", RowEnter)
	Perf.HookScript(row, "OnLeave", RowLeave)
	if row.LockHighlight and row.UnlockHighlight then
		hooksecurefunc(row, "LockHighlight", RowLock)
		hooksecurefunc(row, "UnlockHighlight", RowUnlock)
		if row.SetHighlightLocked then
			hooksecurefunc(row, "SetHighlightLocked", RowLocked)
		end
		-- (locked before it was dressed: the first open's selected friend)
		locked[row] = MelloUI.Safe.Call(row, "IsHighlightLocked") and true or nil
		SyncLocked(row)
	end
	Queue(row, MakePlate)
end

-- the invite button (shown by the game for a Battle.net friend in the game):
-- on the cog, made when it shows
local function MakeInvite(invite)
	if repOf[invite] == nil and invite:GetNormalTexture() then
		repOf[invite] = Replace(invite:GetNormalTexture(), { as = "friendslist-invitebutton-default-normal", button = invite, noFade = true }) or false
	end
end

-- the summon button (hidden unless a recruit can be summoned): the sweep
-- gives it its look by its art. While hidden it carries the kit's "nothing to
-- do" mark, so the sweep passes it; on its first show (or in its idle turn)
-- the mark goes and the sweep of its row makes its look
local function Unclaim(button)
	if repOf[button] == false then
		repOf[button] = nil
		local row = button:GetParent()
		if row then
			Classify(row)
		end
	end
end

-- A friends list element (FriendsListButtonTemplate rows, pending-invite
-- headers, the online / offline divider, invite rows).
local function SkinFriendRow(row)
	if repOf[row] ~= nil then
		return
	end
	if row.BG and row.RightArrow then
		repOf[row] = Replace(row.BG, { as = "FriendsPendingHeader", rect = row, alsoFade = { row.Flash } }) or false
		return
	end
	local highlight = row.highlight or (row.GetHighlightTexture and row:GetHighlightTexture())
	if highlight and row.name then
		HoverPlate(row, highlight)
		local invite = row.travelPassButton
		if invite and invite.GetNormalTexture and invite:GetNormalTexture() and repOf[invite] == nil then
			if invite:IsShown() then
				MakeInvite(invite)
			else
				Later(invite, nil, MakeInvite)
			end
		end
		local summon = row.summonButton
		if summon and repOf[summon] == nil then
			if summon:IsShown() then
				Classify(row)
			else
				repOf[summon] = false
				Later(summon, nil, Unclaim)
			end
		end
		return
	end
	-- a divider: one texture, the online / offline line
	local regions = { row:GetRegions() }
	if #regions == 1 and regions[1]:GetObjectType() == "Texture" then
		repOf[row] = Replace(regions[1], { as = "UI-FriendsFrame-OnlineDivider", rect = row }) or false
		return
	end
	repOf[row] = false
end

local function SkinListRow(row)
	local highlight = row.GetHighlightTexture and row:GetHighlightTexture()
	HoverPlate(row, highlight)
end

--------------------------------------------------------------------------------
-- The window's parts
--------------------------------------------------------------------------------

-- A tab the game hides (by game mode, or the header's recruit tab) carries
-- the kit's "nothing to do" mark while hidden, so neither this nor the sweep
-- makes its two plates yet; they are made on its first show or in its idle
-- turn
local function MakeTab(tab)
	if repOf[tab] == false then
		repOf[tab] = nil
		Kit:SkinPanelTab(tab, Replace, skin)
	end
end

local function SkinTab(tab)
	if repOf[tab] ~= nil then
		return
	end
	if tab:IsShown() then
		Kit:SkinPanelTab(tab, Replace, skin)
	else
		repOf[tab] = false
		Later(tab, nil, MakeTab)
	end
end

local BOTTOM_TABS = { "FriendsFrameTab1", "FriendsFrameTab2", "FriendsFrameTab3", "FriendsFrameTab4" }

local function SkinBottomTabs()
	for _, name in ipairs(BOTTOM_TABS) do
		local tab = _G[name]
		if tab then
			SkinTab(tab)
		end
	end
end

-- the header (Contacts): its top tabs (they come and go: again on every
-- show) and the Battle.net band
local function SkinHeader(header)
	local system = header.TabSystem
	if system then
		for _, tab in ipairs({ system:GetChildren() }) do
			if tab.Left then
				SkinTab(tab)
			end
		end
	end
	local bnet = header.BattlenetFrame
	if bnet then
		local bg = Kit:FirstTexture(bnet)
		if bg and repOf[bnet] == nil then
			repOf[bnet] = Replace(bg, { as = "battlenet-friends-main", rect = bnet }) or false
		end
	end
end

local function SkinFriendsList(list)
	if list.ScrollBox then
		rowBoxes[list.ScrollBox] = true
		Kit:HookScrollBoxRows(list.ScrollBox, SkinFriendRow, IsActive, true)
	end
end

local function SkinIgnoreList(ignore)
	if skin.ignore then
		return
	end
	skin.ignore = true
	-- (2.1.117) on the Book list with the Friends window: the shell's small painting (a window of its own beside it,
	-- 273 x 292), the friends' emblem, the list on the shell's dark list panel; the Unignore button by the sweep
	local book = skin.friendsBook and { emblem = "friends", frame = "small" } or nil
	Kit:SkinWindowShell(ignore, Replace, skin, { noRing = true, bg = "UI-Background-Rock", book = book })
	skin.book = skin.friendsBook
	if ignore.Inset and not (book and Kit:BookControl("inset", ignore.Inset, { under = ignore.ScrollBox })) then
		Kit:SkinInset(ignore.Inset, Replace, ignore, true)
	end
	if ignore.ScrollBox then
		rowBoxes[ignore.ScrollBox] = true
		Kit:HookScrollBoxRows(ignore.ScrollBox, SkinListRow, IsActive, true)
	end
end

-- A box lying on the dimmed inset (a raid group's five names) takes the main
-- window's tone over its stone: a step lighter than the inner panel around
-- it, as WINDOW-RULES 2e stripes rows (user, 2026-09-24: "too much small text
-- over a plain brown border is just an eye strain"). Its palette KEY (the
-- kit paints it by the key, and again for a new palette; a table taken at
-- load would be out of date).
local BOX_TONE = "mainWindow"

-- The raid pane: the group boxes (G), made again on every show (the raid UI
-- makes them when it loads, in a raid)
local function SkinRaidGroups()
	for i = 1, 8 do
		local group = _G["RaidGroup" .. i]
		if group and repOf[group] == nil then
			local outline = Kit:FirstTexture(group)
			repOf[group] = outline and Replace(outline, { as = "UI-RaidFrame-GroupOutline", rect = group,
				dim = 0.85, dimColor = BOX_TONE }) or false
		end
	end
end

-- (2.1.117) on the Book list with the Friends window: the raid info window (a window of its own beside the raid
-- page, 345 x 250) on the shell's small painting, as Ready Check and the Colour Picker: the friends' emblem in the
-- ring (it is the Friends window's), the title on the cloth (the header band's string mirrored), the close button on
-- the seat, the two column labels on the Book's header grooves; the game's dark border, header band, header and
-- footer art and the labels' tabs faded. Its rows, the Extend button and the scroll bar as the Friends window's.
local RAID_LABELS = { "RaidInfoInstanceLabel", "RaidInfoIDLabel" }

local function BookRaidInfo(info)
	local BW = Kit.BookWindow
	if not (skin.friendsBook and BW and BW.data.frames.small) then
		return false
	end
	local art = {}
	for _, region in ipairs({ info.Border or false, info.Header or false, _G.RaidInfoDetailHeader or false,
		_G.RaidInfoDetailFooter or false }) do
		if region then
			art[#art + 1] = region
		end
	end
	for _, name in ipairs(RAID_LABELS) do
		for _, part in ipairs({ "Left", "Middle", "Right" }) do
			if _G[name .. part] then
				art[#art + 1] = _G[name .. part]
			end
		end
	end
	local hd = info.Header
	local d = BW.Dress(info, { which = "small", emblem = "friends", quiet = true, title = hd and hd.Text,
		close = _G.RaidInfoCloseButton, art = art })
	if not d then
		return false
	end
	skin.reps[#skin.reps + 1] = d
	if active then
		d:Enable()
	end
	-- the header band across the two labels (a frame of ours one level under them), the groove between them (the
	-- second label's; the first stands at the band's start, as sheet 3's first column)
	local first, second = _G[RAID_LABELS[1]], _G[RAID_LABELS[2]]
	if first and second then
		local band = CreateFrame("Frame", nil, info)
		band:EnableMouse(false)
		band:SetPoint("TOPLEFT", first, "TOPLEFT")
		band:SetPoint("BOTTOMRIGHT", second, "BOTTOMRIGHT")
		local ok, level = pcall(first.GetFrameLevel, first)
		if ok and type(level) == "number" then
			band:SetFrameLevel(math.max(level - 1, 0))
		end
		Kit:BookControl("headrow", band)
		Kit:BookControl("header", second)
	end
	return true
end

-- The raid info popup: column headers GC1, rows' hover, header and footer
local function SkinRaidInfo(info)
	if skin.raidInfo then
		return
	end
	skin.raidInfo = true
	if BookRaidInfo(info) then
		if info.ScrollBox then
			rowBoxes[info.ScrollBox] = true
			Kit:HookScrollBoxRows(info.ScrollBox, SkinListRow, IsActive, true)
		end
		return
	end
	for _, name in ipairs({ "RaidInfoInstanceLabel", "RaidInfoIDLabel" }) do
		local label = _G[name]
		local middle = label and _G[name .. "Middle"]
		if label and middle then
			Replace(middle, { as = "ColumnDisplayButton", rect = label, alsoFade = { _G[name .. "Left"], _G[name .. "Right"] } })
		end
	end
	if info.ScrollBox then
		rowBoxes[info.ScrollBox] = true
		Kit:HookScrollBoxRows(info.ScrollBox, SkinListRow, IsActive, true)
	end
	for _, key in ipairs({ "RaidInfoDetailHeader", "RaidInfoDetailFooter" }) do
		if _G[key] then
			Replace(_G[key], { as = "UI-RaidInfo-Header" })
		end
	end
end

-- a window's page: its own dress and its depth in the kit's sweep
local function Page(frame, depth, dress)
	if frame then
		pages[frame] = { depth = depth, dress = dress }
		Watch(frame)
	end
end

local function Pages(ff)
	Page(ff.FriendsTabHeader, 1, SkinHeader)
	Page(FriendsListFrame, 1, SkinFriendsList)
	Page(ff.IgnoreListWindow, 1, SkinIgnoreList)
	Page(_G.RecentAlliesFrame, 1)
	Page(_G.QuickJoinFrame, 1)
	Page(_G.RecruitAFriendFrame, 1)
	Page(RaidFrame, 0, SkinRaidGroups)
	Page(RaidInfoFrame, 0, SkinRaidInfo)
end

-- the raid pane and its info window (the pane is the window's only while the
-- raid tab has claimed it): swept on their own, as they always were
local function SkinRaidPages()
	for _, frame in ipairs({ RaidFrame, RaidInfoFrame }) do
		if frame and pages[frame] then
			if frame:IsVisible() then
				DressPage(frame)
			elseif swept[frame] == nil then
				Later(frame, pages[frame].depth)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The new social window (0.20.1, the user's screenshots: "a new window added
-- in recent patch"). This client's patch put SocialUIFrame (Blizzard_SocialUI)
-- in the old window's place: a portrait window with large side tabs on its
-- right -- Friends, Recent Allies, Quick Join, Friend Requests, Recruit A
-- Friend, Raid: one content frame each, made when it loads, shown one at a
-- time -- the Battle.net bar over them, the ignore list and the raid info in
-- side windows. Dressed by the same rule book and the same steps as the old
-- window (both stay hooked: the one that shows is dressed): the shell (outer
-- rail, one page stone, the title plate, the close; the game's portrait ring);
-- the side tabs (Kit:SkinSideTab, after every RefreshTabs: the game pools and
-- lays them again on each show); the Battle.net band on the header plate, the
-- bar's own backdrop and the page's two fades faded; each content frame's
-- section lines the divider, its list's cards on the list's plain plate with
-- the friend row's hover and the active look while the game locks a card
-- (SetHighlightLocked), its headers on the category plate; the search box,
-- dropdowns, red buttons, check boxes and scroll bars by the sweep. With the
-- double rail that lies over the content, each content frame is laid inside
-- the rails (its two corners nudged by the overlap: Kit:RailEdges -- its own
-- paddings keep its parts off them) and the bar's menu button moved in
-- (Kit:ClearRails); the game's own places back without the kit.
--------------------------------------------------------------------------------
local SOCIAL_CONTENT = { "FriendsList", "RecentAlliesList", "QuickJoinFrame", "FriendRequestsList", "RecruitAFriendFrame",
	"RaidFrame" }
local ScreenRect = MelloUI.Safe.ScreenRect
local faded = {}   -- the game's art faded under the kit here (the window's fades, the bar's backdrop)

local function FadeArt(region)
	if region and repOf[region] == nil then
		repOf[region] = false
		faded[#faded + 1] = region
		if active then
			Kit:Fade(region)
		end
	end
end

-- a list element: a header on the category plate, a card on the plain plate (hover and selected as a row's)
local function SkinCard(row)
	if repOf[row] ~= nil then
		return
	end
	local highlight = row.GetHighlightTexture and row:GetHighlightTexture()
	local normal = row.GetNormalTexture and row:GetNormalTexture()
	if row.CollapseButton and normal then
		repOf[row] = Replace(normal, { as = "common-button-list-collapseExpand", rect = row, button = row,
			alsoFade = { highlight } }) or false
		Kit:SkinCollapseButton(row.CollapseButton, Replace)
		return
	end
	local bg = row.Background
	if bg and highlight then
		local key = Kit:ArtKey(bg)
		Replace(bg, { as = (key and Kit:RuleFor(key)) and key or "friends-card-default", rect = row })
		HoverPlate(row, highlight)
		-- its buttons (invite, accept, decline, summon) by the sweep
		Classify(row)
		return
	end
	repOf[row] = false
end

-- the window's rail (the double rail's parts: the edges' measure)
local socialRail = nil

local function LaySocialEdges()
	local sf = _G.SocialUIFrame
	if not (sf and skin and skin.socialBuilt and Kit.RailEdges) then
		return
	end
	local fight = InCombatLockdown()
	local rail = active and socialRail or nil
	local l, r, b
	if rail then
		l, r, b = Kit:RailEdges(rail)
	end
	for _, key in ipairs(SOCIAL_CONTENT) do
		local cf = sf[key]
		-- (the raid page holds secure buttons: never laid in a fight -- again on its next show)
		if cf and not (fight and cf.IsProtected and cf:IsProtected()) then
			Kit:Nudge(cf, "railsTL", 0, 0)
			Kit:Nudge(cf, "railsBR", 0, 0)
			local L, B, R = ScreenRect(cf)
			if L and (l or r or b) then
				local s = MelloUI.Safe.Number(cf:GetEffectiveScale()) or 1
				if l and L < l then
					Kit:Nudge(cf, "railsTL", (l - L) / s, 0, "TOPLEFT")
				end
				local dx = (r and R > r) and (r - R) / s or 0
				local dy = (b and B < b) and (b - B) / s or 0
				if dx ~= 0 or dy ~= 0 then
					Kit:Nudge(cf, "railsBR", dx, dy, "BOTTOMRIGHT")
				end
			end
		end
	end
	local controls = sf.BattleNetBar and sf.BattleNetBar.ControlsContainer
	if controls and controls.BattleNetMenuButton then
		Kit:ClearRails(rail, controls.BattleNetMenuButton)
	end
end

-- a content frame: its section lines, its list's elements (as they come), its place inside the rails
local function SkinSocialContent(cf)
	for _, key in ipairs({ "TopDivider", "BottomDivider" }) do
		local line = cf[key]
		if line and repOf[line] == nil then
			-- (2.1.117: on the Book list, the window shell's painted rule)
			repOf[line] = (Kit.BookControl and Kit:BookControl("rule", line))
				or Replace(line, { as = "perks-divider-short", rect = line }) or false
		end
	end
	local box = cf.ScrollBox
	if box and not rowBoxes[box] then
		rowBoxes[box] = true
		Kit:HookScrollBoxRows(box, SkinCard, IsActive, true)
	end
	LaySocialEdges()
end

-- the side tabs: the game's pool, laid again on each show
local function SkinSocialTabs(sf)
	local pool = sf and sf.socialTabPool
	if not (skin and pool and pool.EnumerateActive) then
		return
	end
	for tab in pool:EnumerateActive() do
		Kit:SkinSideTab(tab, Replace)
	end
end

-- the side windows: the ignore list (a ButtonFrameTemplate window: the shell without a ring, its inset, its rows'
-- hover and selection) and the raid info (its rows')
local function SkinSocialIgnore(ignore)
	if skin.socialIgnore then
		return
	end
	skin.socialIgnore = true
	-- (2.1.117) on the Book list with the social window: the shell's small painting (320 x 292 at the game's scale),
	-- the friends' emblem, the list on the shell's dark list panel; Block / Remove by the sweep
	local BW = Kit.BookWindow
	local book = BW and BW.dressOf[_G.SocialUIFrame] and BW.data.frames.small and { emblem = "friends", frame = "small" } or nil
	local keep = skin.book
	Kit:SkinWindowShell(ignore, Replace, skin, { noRing = true, bg = "UI-Background-Rock", book = book })
	skin.book = keep
	if ignore.Inset and not (book and Kit:BookControl("inset", ignore.Inset, { under = ignore.ScrollBox })) then
		Kit:SkinInset(ignore.Inset, Replace, ignore, true)
	end
	if ignore.ScrollBox then
		rowBoxes[ignore.ScrollBox] = true
		Kit:HookScrollBoxRows(ignore.ScrollBox, SkinListRow, IsActive, true)
	end
end

-- (2.1.117) the social window's raid info on the Book list: the small painting standing over its top (o.above: the
-- column labels lie at its very top), its title ours (the game's box has none: RAID_INFO), the close seat on its
-- close; its rock bands, their metal edges, the black fill and the border faded: its two column labels (its own
-- texts) on the painting's stone under the banner (a band of ours would be a frame over them: the window's regions lie
-- under its children; seen in the VM's game, turn 14), the list on the dark list panel (a frame of ours between the
-- two bands, under the rows)
local function BookSocialRaidInfo(info)
	local BW = Kit.BookWindow
	if skin.socialRaidBook ~= nil then
		return skin.socialRaidBook
	end
	skin.socialRaidBook = false
	if not (BW and BW.dressOf[_G.SocialUIFrame] and BW.data.frames.small) then
		return false
	end
	local art = { info.Border }
	for i = 1, select("#", info:GetRegions()) do
		local region = select(i, info:GetRegions())
		if region:IsObjectType("Texture") then
			art[#art + 1] = region
		end
	end
	local d = BW.Dress(info, { which = "small", emblem = "friends", quiet = true, above = true,
		titleText = _G.RAID_INFO, close = info.CloseButton, art = art })
	if not d then
		return false
	end
	skin.socialRaidBook = true
	skin.reps[#skin.reps + 1] = d
	if active then
		d:Enable()
	end
	local top, bottom = info.TopInset, info.BottomInset
	if top and bottom and info.ScrollBox then
		local list = CreateFrame("Frame", nil, info)
		list:EnableMouse(false)
		list:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
		list:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
		Kit:BookControl("inset", list, { under = info.ScrollBox })
	end
	return true
end

-- (2.1.117) the social window's two Battle.net notices (the broadcast's field; the "Battle.net unavailable" note:
-- dialog-bordered layout frames beside it) on its side windows' small painting, as the ignore list: the friends'
-- emblem (the note's own icon faded under it), their heading on the banner (the game's faded), the broadcast's field
-- on the Book's field (the game's input border faded with the rest, back with the look), Update / Cancel by the sweep.
-- The note's heading is a sentence the small cloth cuts (seen in the VM's game, turn 15) and its text's first line
-- says it again: the cloth carries the game's short "Blizzard Services" (BATTLENET_OPTIONS_LABEL) instead
local NOTICE_INPUT = { "TopLeftBorder", "TopRightBorder", "TopBorder", "BottomLeftBorder", "BottomRightBorder",
	"BottomBorder", "LeftBorder", "RightBorder", "MiddleBorder" }

local function SkinSocialNotice(notice)
	skin.socialNotice = skin.socialNotice or {}
	if skin.socialNotice[notice] ~= nil then
		return
	end
	skin.socialNotice[notice] = false
	local BW = Kit.BookWindow
	if not (BW and BW.dressOf[_G.SocialUIFrame] and BW.data.frames.small) then
		return
	end
	local header = notice.Header
	local title = notice.Title or (header and header.HeaderText)
	local holder = header and header.IconHolder
	local art = {}
	for _, region in ipairs({ notice.Border or false, title or false, holder and holder.Icon or false }) do
		if region then
			art[#art + 1] = region
		end
	end
	local e = notice.EditBox
	for _, key in ipairs(e and NOTICE_INPUT or {}) do
		if e[key] then
			art[#art + 1] = e[key]
		end
	end
	local short = header and _G.BATTLENET_OPTIONS_LABEL
	-- (the broadcast's Update is its main action: on the crimson plate, as New Channel's Okay -- the brain, 2026-12-09;
	-- the plates' words ours in the standard's serif, not the game's yellow: the overhaul review)
	local d = BW.Dress(notice, { which = "small", emblem = "friends", quiet = true, title = not short and title or nil,
		titleText = short or nil, art = art, crimson = notice.UpdateButton and { notice.UpdateButton } or nil,
		label = "DialogueOption" })
	if not d then
		return
	end
	skin.socialNotice[notice] = true
	skin.reps[#skin.reps + 1] = d
	if active then
		d:Enable()
	end
	if e then
		Kit:BookControl("field", e)
	end
end

local function SkinSocialRaidInfo(info)
	BookSocialRaidInfo(info)
	if info.ScrollBox and not rowBoxes[info.ScrollBox] then
		rowBoxes[info.ScrollBox] = true
		Kit:HookScrollBoxRows(info.ScrollBox, SkinListRow, IsActive, true)
	end
end

local function BuildSocial(sf)
	if skin.socialBuilt then
		return
	end
	skin.socialBuilt = true
	openedAt = GetTime()
	local first = #skin.reps + 1
	local pc = sf.PortraitContainer
	-- (2.1.117) on the Book list, as the old window above (no bottom tabs here: its tabs stand at its side)
	Kit:SkinWindowShell(sf, Replace, skin, { portrait = pc and pc.portrait, bg = "UI-Background-Rock",
		book = { emblem = "friends" } })
	for i = first, #skin.reps do
		if skin.reps[i].key == "NineSlicePanelTemplate" then
			socialRail = skin.reps[i]
		end
	end
	FadeArt(sf.TopFade)
	FadeArt(sf.BottomFade)
	-- the Battle.net bar: the band behind the BattleTag on the header plate (it comes and goes with the game's)
	local bar = sf.BattleNetBar
	if bar then
		FadeArt(bar.Background)
		local controls = bar.ControlsContainer
		-- (2.1.117) the menu button on the window shell's brass square (its status dropdown by the sweep)
		if controls and controls.BattleNetMenuButton and Kit.BookControl then
			Kit:BookControl("square", controls.BattleNetMenuButton)
		end
		local band = controls and controls.BattleNetBackground
		if band and repOf[band] == nil then
			local rep = Replace(band, { as = "battlenet-friends-main", rect = band })
			repOf[band] = rep or false
			if rep then
				skin.followers[#skin.followers + 1] = { rep = rep, region = band }
			end
		end
	end
	SkinSocialTabs(sf)
	for _, key in ipairs(SOCIAL_CONTENT) do
		Page(sf[key], 1, SkinSocialContent)
	end
	Page(sf.IgnoreListFrame, 1, SkinSocialIgnore)
	Page(sf.RaidInfoFrame, 1, SkinSocialRaidInfo)
	Page(sf.BattleNetBroadcastFrame, 1, SkinSocialNotice)
	Page(sf.BattleNetUnavailableNoticeFrame, 1, SkinSocialNotice)
	SweepShown(sf, 0)
	LaySocialEdges()
end

-- The look of what the window shows now; what it hides waits (above).
local function Build()
	local ff = FriendsFrame
	if not ff then
		return
	end
	if not skin then
		skin = { reps = {}, followers = {} }
	end
	if skin.built then
		return
	end
	skin.built = true
	openedAt = GetTime()
	-- (2.1.117) on the Book list: the shared window shell on ChatGPT's painting (sheet 6's Friends List: its emblem in
	-- the ring, the list on stone), the bottom tabs standing on its stone; no ring rep then (the painting has its own)
	local tabs = {}
	for _, name in ipairs(BOTTOM_TABS) do
		tabs[#tabs + 1] = _G[name]
	end
	local ring = Kit:SkinWindowShell(ff, Replace, skin, { portrait = FriendsFrameIcon, bg = "UI-Background-Rock",
		book = { emblem = "friends", tabs = tabs } })
	-- (the windows of its own beside it -- the ignore list, the raid info -- go on the shell with it)
	skin.friendsBook = skin.book
	if ring and FriendsFrameIcon then
		-- 2b: the icons the game swaps in per tab (the two heads, the raid
		-- helm) at the class medallion's size, on the dark disc, as every
		-- other window's portrait (the spell book, the bags, the guild, the
		-- group finder); re-fitted on every swap. They were blown up to 1.3 x
		-- the medallion (2026-09-21, the heads read small), which made this
		-- the one window whose icon was 0.99 x the ring: wider than the ring's
		-- metal itself, so it no longer sat in its opening (user, 2026-09-24:
		-- "there is a rule for this on the size so that it fits"). An icon
		-- that does not cover the opening sits on the disc, it is not grown.
		local function Fit()
			pcall(Kit.FitPortrait, Kit, FriendsFrameIcon, ring)
		end
		ring.onEnable = Fit
		ring.onDisable = function()
			pcall(Kit.UnfitPortrait, Kit, FriendsFrameIcon)
		end
		Kit:RingDisc(ring, nil, ff, 0)   -- chains onto the fit above
		if active then
			Fit()
		end
		hooksecurefunc(FriendsFrameIcon, "SetTexture", function()
			if active then
				Fit()
			end
		end)
	end
	-- the lists (friends, recent allies, quick join, the raid) on the dark
	-- list stone, under the palette's inner panel (the inset rule's `dim`,
	-- WINDOW-RULES 2e: nothing else here lays a panel over it, so it is not
	-- doubled); the ignore list's inset the same (SkinIgnoreList)
	if ff.Inset then
		Kit:SkinInset(ff.Inset, Replace, ff, true)
	end
	SkinBottomTabs()
	Pages(ff)
	-- the page on show and every control shown; the rest waits
	SweepShown(ff, 0)
	SkinRaidPages()
end

-- Dressed on the window's first open (user, 2026-09-24: "dress rarely used
-- windows on first open"): the social window exists from login, but nothing
-- of the look is built while it has never been shown. Its OnShow (Hook)
-- builds what it shows before the first frame is drawn, the rest in the
-- frames after (Dressing in steps), and it then stays built for the session,
-- switched with the module. In combat too: the skin adds frames and textures
-- of ours and fits the tab icon in the ring; the raid pane's secure member
-- buttons are never touched, its group boxes only get a card of ours (the
-- idle turns wait for the fight to end; a part that shows is made at once).
local function Dress()
	local ff, sf = FriendsFrame, _G.SocialUIFrame
	if not (active and (ff or sf)) then
		return
	end
	-- (0.20.1) the window that shows: the old one or the client's new one (BuildSocial), each built on its first open
	if ff and ff:IsShown() and not (skin and skin.built) then
		Build()
	end
	if sf and sf:IsShown() and not (skin and skin.socialBuilt) then
		skin = skin or { reps = {}, followers = {} }
		BuildSocial(sf)
	end
	if not skin then
		return
	end
	for _, obj in ipairs(faded) do
		Kit:Fade(obj)
	end
	for _, rep in ipairs(skin.reps) do
		rep:Enable()
	end
	for _, entry in ipairs(skin.followers) do
		entry.rep:SetShown(entry.region:IsShown())
	end
	-- the rows' highlights whose plates are still to be made (HoverPlate)
	for _, highlight in pairs(plateOf) do
		Kit:Fade(highlight)
	end
	-- the selected row's look back (HoverPlate)
	for row in pairs(locked) do
		SyncLocked(row)
	end
	StartIdle()
end

-- (0.20.1) the new social window's show: built on the first, its tabs (laid again by the game), what it shows swept
-- and its edges laid on the next
local SocialShown = Shared("OnShow of the social window", function()
	if not active then
		return
	end
	openedAt = GetTime()
	if skin and skin.socialBuilt then
		local n, f = #skin.reps, #skin.followers
		local sf = _G.SocialUIFrame
		SkinSocialTabs(sf)
		SweepShown(sf, 0)
		EnableFrom(n, f)
		LaySocialEdges()
		StartIdle()
	else
		Dress()
	end
end, "script")
-- the game laid its side tabs again (each show, a system's status): dressed as they come
local SocialTabs = Shared("RefreshTabs of the social window", function(sf)
	if active and skin and skin.socialBuilt then
		local n, f = #skin.reps, #skin.followers
		SkinSocialTabs(sf)
		EnableFrom(n, f)
	end
end)

local socialHooked = false
local function HookSocial()
	local sf = _G.SocialUIFrame
	if socialHooked or not sf then
		return
	end
	socialHooked = true
	Perf.HookScript(sf, "OnShow", SocialShown)
	if type(sf.RefreshTabs) == "function" then
		hooksecurefunc(sf, "RefreshTabs", SocialTabs)
	end
end

local function Hook()
	HookSocial()
	local ff = FriendsFrame
	if hooked or not ff then
		return
	end
	hooked = true
	Perf.HookScript(ff, "OnShow", function()
		if not active then
			return
		end
		openedAt = GetTime()
		if skin and skin.built then
			-- tabs and pooled frames come and go with the window: what it
			-- shows is swept again on show (its pages again as they show)
			local n, f = #skin.reps, #skin.followers
			SkinBottomTabs()
			SweepShown(ff, 0)
			SkinRaidPages()
			EnableFrom(n, f)
			StartIdle()
		else
			Dress()
		end
	end)
end

local function Activate()
	if active then
		return
	end
	active = true
	Dress()
	Kit:Cover("social")
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	if skin then
		for _, rep in ipairs(skin.reps) do
			rep:Disable()
		end
	end
	for _, obj in ipairs(faded) do
		Kit:Unfade(obj)
	end
	LaySocialEdges()   -- (the game's own places back)
	for _, highlight in pairs(plateOf) do
		Kit:Unfade(highlight)
	end
	for row in pairs(locked) do
		SyncLocked(row)   -- (off: the game's own highlight is back)
	end
	Kit:Uncover("social")
end

-- (0.20.1: the new social window's addon, Blizzard_SocialUI, loads with the game's interface -- not on demand -- so
-- its window is there when this module comes on)
function M:OnEnable(db)
	self.db = db
	if FriendsFrame or _G.SocialUIFrame then
		Hook()
		Activate()
	end
end

function M:OnDisable()
	Deactivate()
end

--------------------------------------------------------------------------------
-- /socdump [frames|reps]: the window's art. Opens the copy window.
--------------------------------------------------------------------------------
SLASH_MELLOSOCDUMP1 = "/socdump"
SlashCmdList.MELLOSOCDUMP = function(msg)
	msg = (msg or ""):lower()
	MelloUI:ClearLog()
	-- (0.20.1) the new social window when this client has it, the old one otherwise
	local sf = _G.SocialUIFrame
	local frame = sf or FriendsFrame
	if not frame then
		MelloUI:Print("No social window.")
	else
		if not (skin and (sf and skin.socialBuilt or not sf and skin.built)) then
			MelloUI:Print("Social window not dressed yet (it is dressed on its first open): the game's own art only.")
		end
		Kit:DumpWindow(frame, skin, msg ~= "" and msg or nil)
	end
	MelloUI:ShowLog("socdump " .. msg)
end
