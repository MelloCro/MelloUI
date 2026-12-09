--------------------------------------------------------------------------------
-- MelloUI - Chat Settings Kit (2.1.117; the brain, 2026-12-09: batch 3's last window, "the chat settings window as a
-- new dress", a new module of its own)
--
-- The game's chat settings window (ChatConfigFrame, Blizzard_ChatFrame: 745 x 605 at TOPLEVEL, a DialogBorder and a
-- DialogHeader, no close button -- its Okay and Cancel close it) in the Book look, on the shared window shell
-- (KitBookWindow.lua's dress, called, never edited here) as sheet 6's settings window shows it:
--   the frame        the standard painting without a seat (standard_noseat: the banner ending in its tail, as the
--                    window has no close button), the chat emblem in the ring, the window's own title ("Chat 10
--                    Config", the game's, mirrored as it changes) on the cloth; the border and the header band faded
--   the two boxes    the category list and the settings box on the Book's dark list panel (the "inset" control),
--                    under their content; their own backdrops faded
--   the categories   each on the shell's row light: lit under the pointer, the selected one (the game's locked
--                    highlight) lit as selected, its light as strong as keeps its name readable (o.ink)
--   the tabs         the chat windows' tabs over the box on the Book's text tabs (ptab, standing on the panel)
--   the rows         each check row's backdrop faded (the rows lie on the panel as the concept's list), its check box
--                    on the Book's tick; the colour swatches the game's (their colour is the setting)
--   buttons, scroll  the sweep's: Okay on the crimson plate, the others on the dark, the combat log's scroll bars
-- The game's frames keep their place, size, scripts and text; nothing of theirs is moved or re-scripted. Post-hooks
-- only (the game's row makers, the category click, a button's highlight lock); our state in weak side tables. Dressed
-- on the window's first show, never at login. Off: every piece hidden, the game's art faded back in.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("ChatConfigPanel")
local Kit = MelloUI.Kit
local Secret = MelloUI.Safe.IsSecret

-- (the shared folder's rule: a window whose new dress is not whole keeps its old one -- here the game's own -- until
-- it is seen whole in the game; seen whole in the VM's game on its four pages, turn 16, 2026-12-09 06:22)
local BOOK_READY = true

local M = MelloUI:RegisterModule("ChatConfigPanel", {
	title = "Chat Settings Kit",
	new = "2.1.117",
	desc = "The chat settings window in the Book look.",
	window = { label = "Chat settings", desc = "The chat settings window in the Book look.", tab = "Windows",
		firstOpen = true, new = "2.1.117" },
	enabledByDefault = true,
	defaults = {},
	options = {},
})

local CATEGORIES = 7          -- ChatConfigCategoryFrameButton1..7 (the XML's)
local ROW_MAKERS = { "ChatConfig_CreateCheckboxes", "ChatConfig_CreateTieredCheckboxes", "ChatConfig_CreateColorSwatches" }

local skin = nil              -- { reps = {}, book = the dress, lights = { [button] = control } }
local active = false
local hooked = false
local done = setmetatable({}, { __mode = "k" })       -- [game frame] = true: dressed once
local locked = setmetatable({}, { __mode = "k" })     -- [category button] = true while the game locks its highlight
local over = setmetatable({}, { __mode = "k" })       -- [category button] = true while the pointer is on it

local function Window()
	return _G.ChatConfigFrame
end

local function Shown(obj)
	local ok, s = pcall(obj.IsShown, obj)
	return ok and not Secret(s) and s == true
end

-- a control of the shell's, kept with the skin (enabled now when the dress is on)
local function Keep(c)
	if c then
		skin.reps[#skin.reps + 1] = c
		if active then
			c:Enable()
		end
	end
	return c
end

-- (the game's locked highlight: read where the client answers it -- a lock made before our hook -- else heard)
local function Locked(b)
	local ok, on = pcall(b.IsHighlightLocked, b)
	if ok and not Secret(on) and on ~= nil then
		return on and true or false
	end
	return locked[b] or false
end

local function Light(b)
	local c = skin and skin.lights[b]
	if c then
		c:Light(over[b], Locked(b))
	end
end

-- a category button (or the combat log's filter row: the same highlight lock) on the row light, made once a button
local function DressCategory(b)
	if not b or done[b] then
		return
	end
	done[b] = true
	local c = Kit:BookControl("light", b, { hover = { b.Highlight or (b.GetHighlightTexture and b:GetHighlightTexture()) },
		ink = b.NormalText or (b.GetFontString and b:GetFontString()) })
	if not Keep(c) then
		return
	end
	skin.lights[b] = c
	Perf.HookScript(b, "OnEnter", function()
		over[b] = true
		Light(b)
	end)
	Perf.HookScript(b, "OnLeave", function()
		over[b] = false
		Light(b)
	end)
	hooksecurefunc(b, "LockHighlight", function()
		locked[b] = true
		Light(b)
	end)
	hooksecurefunc(b, "UnlockHighlight", function()
		locked[b] = false
		Light(b)
	end)
	Light(b)
end

-- a box's own backdrop (its NineSlice) faded while the dress is on: its content on the Book's list panel
local function FadeBox(frame)
	local nine = frame.NineSlice
	if nine then
		Keep({ key = "ChatConfigBox", Enable = function() Kit:Fade(nine) end, Disable = function() Kit:Unfade(nine) end })
	end
end

-- one check row (ChatConfigCheckboxTemplate and its kin: a bordered box, its check box, a swatch): the box's border
-- faded, the check box on the Book's tick
local function DressRow(row)
	if not row or done[row] then
		return
	end
	done[row] = true
	FadeBox(row)
	local check = row.CheckButton
	if check then
		Keep(Kit:BookControl("tick", check))
	end
end

-- every row a maker made in `frame` (the game names them <frame>Checkbox<i> / <frame>Swatch<i>)
local function DressRows(frame)
	if not (active and frame and frame.GetName) then
		return
	end
	local name = frame:GetName()
	if not name or Secret(name) then
		return
	end
	for _, kind in ipairs({ "Checkbox", "Swatch" }) do
		for i = 1, 200 do
			local row = _G[name .. kind .. i]
			if not row then
				break
			end
			DressRow(row)
		end
	end
end

-- the tabs over the box (ChatConfigFrameChatTabManager's, one a chat window), as many as the game shows
local function DressTabs()
	local f = Window()
	local manager = f and f.ChatTabManager or _G.ChatConfigFrameChatTabManager
	for _, t in ipairs(manager and manager.Tabs or {}) do
		if not done[t] then
			done[t] = true
			Keep(Kit:BookControl("ptab", t, { top = true }))
		end
	end
end

-- the boxes inside the window (each settings page's own: a header box, a border box, the combat log's groups) found
-- by a walk -- once a frame -- their backdrops faded, a row's check box ticked; the two outer boxes are the insets'
local WALK_DEPTH = 7
local Walk
local function Visit(depth, ...)
	for i = 1, select("#", ...) do
		local child = select(i, ...)
		if not done[child] and child ~= skin.cat and child ~= skin.box then
			if child.CheckButton and child.NineSlice then
				DressRow(child)
			elseif child.NineSlice then
				done[child] = true
				FadeBox(child)
			end
		end
		if depth < WALK_DEPTH then
			Walk(child, depth + 1)
		end
	end
end
Walk = function(frame, depth)
	Visit(depth, frame:GetChildren())
end

local function Pass()
	local f = Window()
	if not (active and f) then
		return
	end
	Walk(f, 1)
	DressTabs()
	for i = 1, CATEGORIES do
		DressCategory(_G["ChatConfigCategoryFrameButton" .. i])
	end
	Kit:SweepControls(f, Kit.BookWindow.NoPiece, skin)
end

local function Build()
	local f = Window()
	local BW = Kit.BookWindow
	if skin or not (f and BW and Kit.BookControl and BW.data.frames.standard) then
		return
	end
	skin = { reps = {}, lights = {} }
	-- (above: the painting over the window's top, so its ring clears the chat windows' tabs at the top left)
	local d = BW.Dress(f, { which = "standard", emblem = "chat", title = f.Header and f.Header.Text, above = true,
		crimson = { _G.ChatConfigFrameOkayButton }, art = { f.Border, f.Header } })
	if not d then
		skin = nil
		return
	end
	skin.book = d
	skin.reps[#skin.reps + 1] = d
	-- the two boxes on the dark list panel, under their content (the settings frames stand on the box's level)
	local cat, box = _G.ChatConfigCategoryFrame, _G.ChatConfigBackgroundFrame
	skin.cat, skin.box = cat, box
	if cat then
		Keep(Kit:BookControl("inset", cat, { under = _G.ChatConfigCategoryFrameButton1 or cat }))
	end
	if box then
		Keep(Kit:BookControl("inset", box, { under = _G.ChatConfigChatSettings or box }))
	end
	-- the rows the game makes (each category's first show, a chat window's switch)
	for _, maker in ipairs(ROW_MAKERS) do
		if type(_G[maker]) == "function" then
			hooksecurefunc(maker, function(frame)
				DressRows(frame)
			end)
		end
	end
	if type(_G.ChatConfigCategory_OnClick) == "function" then
		hooksecurefunc("ChatConfigCategory_OnClick", Pass)
	end
	-- the combat log's filters: a scroll list whose rows lock their highlight as the categories do
	local filters = _G.ChatConfigCombatSettingsFilters
	if filters and filters.ScrollBox and Kit.HookScrollBoxRows then
		Kit:HookScrollBoxRows(filters.ScrollBox, DressCategory, function() return active end, true)
	end
end

-- rows made before the dress (the window's first show makes them): found by their makers' frames
local ROW_FRAMES = { "ChatConfigChatSettingsLeft", "ChatConfigChannelSettingsLeft", "ChatConfigOtherSettingsCombat",
	"ChatConfigOtherSettingsPVP", "ChatConfigOtherSettingsSystem", "ChatConfigOtherSettingsCreature",
	"ChatConfigOtherSettingsAdditionalColors", "ChatConfigTextToSpeechChannelSettingsLeft" }

local function Activate()
	if active or not Window() then
		return
	end
	Build()
	if not skin then
		return
	end
	active = true
	for _, rep in ipairs(skin.reps) do
		rep:Enable()
	end
	for _, name in ipairs(ROW_FRAMES) do
		DressRows(_G[name])
	end
	Pass()
end

local function Deactivate()
	if not active then
		return
	end
	active = false
	for _, rep in ipairs(skin and skin.reps or {}) do
		rep:Disable()
	end
end

local function Sync()
	local f = Window()
	if BOOK_READY and M.isEnabled and f and (skin or Shown(f)) then
		Activate()
	else
		Deactivate()
	end
end

local function Hook()
	local f = Window()
	if hooked or not f then
		return
	end
	hooked = true
	-- the first show dresses it there and then (nothing in this window is protected)
	Perf.HookScript(f, "OnShow", function()
		if M.isEnabled and not active then
			Sync()
		end
		Pass()
	end)
end

function M:OnEnable(db)
	self.db = db
	Hook()
	Kit:WhenOutOfCombat(Sync)
end

function M:OnDisable()
	Kit:WhenOutOfCombat(Sync)
end

-- (the suite: f124/bookchatconfig)
M.Test = { Skin = function() return skin end, Sync = Sync, Activate = Activate, Deactivate = Deactivate,
	Ready = function(on) BOOK_READY = on end }
