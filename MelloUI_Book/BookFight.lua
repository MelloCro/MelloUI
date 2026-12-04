--------------------------------------------------------------------------------
-- MelloUI Book - the book in a fight (2.1.116; docs/plans/book-fight-ready.md)
--
-- The user, 2026-12-04: "I couldnt activate my trinket from the character pane in combat". What only secure code may
-- do (use a worn item, click the game's micro buttons) lies over the book in secure buttons of their own
-- (Book.Secure), never on the book (a protected child makes its parent protected: the book opens, closes and moves by
-- plain code). They are children of one secure holder that shows exactly while the book does: out of a fight the
-- book's show and hide set it; in a fight only secure code does, so every way to close the book in one runs the secure
-- toggle (MelloUIBookToggle): its keys, its close button, Escape, the Character micro button. The slots' and the
-- close's covers stay up in a fight; the pages' doors hide in one.
-- (2.1.116, the Reputation page) A page's own covers (the Character page's slots) lie on a secure holder of that page
-- under the holder, shown while the book is on that page: out of a fight the page turn sets it, in one the secure
-- cover of the ribbon or the key that turned the page (one toggle a page the game's keys open: its Character key, its
-- Reputation key), so a slot's cover never lies over another page.
-- (the user, 2026-12-04, the trinket again: "can you please go and check how ellesmereUI makes its own buttons and
-- remember it"; memory ellesmereui-secure-buttons) EllesmereUI's own Forever spellbook makes what acts in a fight
-- before the fight and fixes it to its window, nothing measured. So here: the holder lies exactly where the book does
-- (its point, scale and size taken over out of a fight, open or closed: Seat), each cover lies on it as its part lies on
-- the book (Lay), and as a fight starts the book is made, closed, with its Character page if it never opened this
-- session (Book.Prepare): a book first opened in a fight, or on another page first, or moved while closed, has its
-- covers over its parts. In a fight the holder cannot move, so a book shown elsewhere is put where the holder is.
-- A cover is never left over nothing: plain code that closes the book in a fight while they are up waits for its end,
-- a hide by other code is undone next frame, and the book is not dragged then.
--
--   Book.Secure(target, setup[, opts])   a secure button over `target` while the book shows (made out of a fight; the
--                                        target placed by Book.Rect: its top left on the book, its size);
--                                        opts.fight: kept up in a fight; opts.template (SecureActionButtonTemplate);
--                                        opts.page: one of that page's (shown while the book is on it);
--                                        opts.over(target): a part of the target's own that takes the mouse over the
--                                        cover (a slot's Enchant Mark): a plain stand-in of it on the cover
--   Book.LaySecure()                     the holder where the book is now, every cover on it (out of a fight; open or
--                                        closed)
--   Book.Live()                          the holder shown with a cover up (in a fight: closed by secure code only)
--   Book.Raise()                         the book over the windows of its strata (out of a fight; then LaySecure)
--   Book.Pressed()                       a mouse press while it is open (GLOBAL_MOUSE_DOWN): on it, in front
--   Fight.Ready()                        the holder and the toggle the keys click (out of a fight, else as it ends)
--   Fight.Clicker(button[, page, turn])  a SecureHandlerClick button made to run the toggle: on `page` (nil: the
--                                        page shown); turn: only turns to it, never closes (a ribbon)
--   Fight.Page(key)                      the book turned to a page (out of a fight): the holder's page, the pages'
--                                        holders
--   Fight.Start()                        PLAYER_REGEN_DISABLED (the last moment before the lock): the book prepared
--                                        (Book.Prepare), its covers laid, Escape held if it is open
--   Fight.Shown(on)                      the book's OnShow / OnHide
--   Fight.Hold()                         Book.Hide asks: true = wait for the fight's end
--   Fight.Locked()                       the mover's lock: a reason while it may not move
--   Fight.Micro(cover, onEnter)          the Character micro button's plain cover: a secure one over it in a fight
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Book = MelloUI.Book
local Num = MelloUI.Safe.Number
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s) return s end

local Fight = {}
Book.Fight = Fight

local NAME = Book.TOGGLE_NAME   -- (Book.lua: its keys are made at load)

-- the toggle's snippet (restricted code; self, button, down): the holder shown or hidden; on its button's page (the
-- holder's "page"; the pages' holders shown for it alone), or turned to that page while open (a ribbon's never
-- closes). Its own override bindings are the fight's Escape: set when it opens the book in a fight, cleared when it
-- closes it; they click the Character toggle with the button "Close", which closes whatever page shows (the
-- Character key on another page turns to it, as the game's). A key the game keeps dead now (the Currency key while the
-- list is empty: its page's KeyDead, read by the PreClick out of a fight) does nothing
local SNIPPET = [[
	if self:GetAttribute("dead") then
		return
	end
	local h = self:GetFrameRef("covers")
	local page = self:GetAttribute("page") or h:GetAttribute("page")
	if h:IsShown() and (button == "Close" or not self:GetAttribute("turn") and page == h:GetAttribute("page")) then
		h:Hide()
		h:ClearBindings()
	else
		h:SetAttribute("page", page)
		for i = 1, self:GetAttribute("pages") or 0 do
			local p = self:GetFrameRef("page" .. i)
			if p:GetAttribute("key") == page then
				p:Show()
			else
				p:Hide()
			end
		end
		if not h:IsShown() then
			h:Show()
			if PlayerInCombat() then
				for i = 1, 2 do
					local key = h:GetAttribute("esc" .. i)
					if key then
						h:SetBindingClick(true, key, "]] .. NAME .. [[", "Close")
					end
				end
			end
		end
	end
]]
Fight.SNIPPET = SNIPPET

local secure = {}
Book.secureButtons = secure
local H, T, M          -- the holder, the Character toggle, the micro button's secure cover
local pages = {}       -- [key] = the page's own holder (a child of H), and in the snippet's order [1 ..]
local held = false     -- the book's Escape out of the game's walk of its windows (shell:HoldEscape)
local wasShown = false -- the book as a toggle click began (PreClick)
local wasPage          -- the holder's page then
local events

function Book.Secure(target, setup, opts)
	local o = { target = target, setup = setup, fight = opts and opts.fight or nil, template = opts and opts.template,
		page = opts and opts.page or nil, over = opts and opts.over or nil }
	secure[#secure + 1] = o
	return o
end

function Book.Live()
	if not (H and H:IsShown()) then
		return false
	end
	for _, o in ipairs(secure) do
		local b = o.button
		if o.fight and b and b:IsShown() then
			return true
		end
	end
	return false
end

local function Hold(on)
	local shell = Book.shell
	on = on and true or false
	if held == on or not (shell and shell.HoldEscape) then
		return
	end
	held = on
	shell:HoldEscape(on)
end

-- every cover down (out of a fight): the holder could not be put where the book is
local function PutAway()
	for _, o in ipairs(secure) do
		local b = o.button
		if b then
			UnregisterStateDriver(b, "visibility")
			b:Hide()
		end
	end
end

local function Near(a, b)
	a, b = Num(a), Num(b)
	return a ~= nil and b ~= nil and math.abs(a - b) < 0.01
end

-- the holder put exactly where the book is (out of a fight, open or closed): the book's own point on UIParent, its
-- scale and its size taken over (both are UIParent's children, so the same offsets at the same scale are the same
-- place); a book placed another way (more points, another frame) measured instead, where the game can say
function Fight.Seat()
	local f = Book.frame
	if not (H and f) or InCombatLockdown() then
		return false
	end
	local p, rel, rp, x, y = f:GetPoint(1)
	local one = (Num(f:GetNumPoints()) or 0) == 1 and p and (rel == nil or rel == UIParent)
	local left, bottom
	if not one then
		left, bottom = Num(f:GetLeft()), Num(f:GetBottom())
		if not (left and bottom) then
			return false
		end
	end
	H:SetFrameStrata(f:GetFrameStrata())
	H:SetScale(Num(f:GetScale()) or 1)
	H:ClearAllPoints()
	if one then
		H:SetPoint(p, UIParent, rp, Num(x) or 0, Num(y) or 0)
	else
		H:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
	end
	H:SetSize(Num(f:GetWidth()) or 0, Num(f:GetHeight()) or 0)
	return true
end

-- in a fight the holder cannot move: a book shown elsewhere (fitted to the screen as it opened) is put where the
-- holder lies, so its covers stay over its parts (the book is plain: it may move then)
local function ToHolder()
	local f = Book.frame
	if not (H and f) then
		return
	end
	local p, rel, rp, x, y = H:GetPoint(1)
	if not p then
		return
	end
	local fp, _, frp, fx, fy = f:GetPoint(1)
	local scale = Num(H:GetScale()) or 1
	if (Num(f:GetNumPoints()) or 0) == 1 and fp == p and frp == rp and Near(fx, x) and Near(fy, y)
		and Near(f:GetScale(), scale) then
		return
	end
	f:SetScale(scale)
	f:ClearAllPoints()
	f:SetPoint(p, rel, rp, x, y)
end

-- a cover's target there to lie over: shown (with the book, open or closed); a page's own (opts.page) once that page
-- is built (its page's holder shows it while the book is on that page)
local function There(o)
	if o.page then
		local page = Book.Pages[o.page]
		if not (page and page.frame) then
			return false
		end
	end
	return o.target:IsShown() and true or false
end

-- a cover laid as its target lies on the book (Book.Rect: its top left on the book, its size), on the holder that lies
-- exactly where the book is: nothing measured, so it holds while the book is closed, and in a fight
local function Lay(b, target)
	local p, rel, rp, x, y = target:GetPoint(1)
	if not p or rel ~= Book.frame or (Num(target:GetNumPoints()) or 0) ~= 1 then
		return false
	end
	b:ClearAllPoints()
	b:SetPoint(p, H, rp, Num(x) or 0, Num(y) or 0)
	b:SetSize(Num(target:GetWidth()) or 0, Num(target:GetHeight()) or 0)
	return true
end

-- (the user in game, 2026-12-04: "i think that the item slot button is overlayed on top of the cogwheel button"; under
-- the mouse on a cogwheel was the slot's cover, level 15, the cogwheel's own level higher: the book flattens its
-- layers, so a cover meets the mouse first over every part of the book, whatever their levels) a part of a target's
-- own that takes the mouse over its cover (opts.over: the slot's Enchant Mark) gets a plain stand-in on the cover,
-- over the part's click area (its hit rect), shown while the part shows, handing the part the mouse: its light, its
-- OnEnter and OnLeave (with their hooks: the game's ExecuteFrameScript), its clicks
local stands = {}   -- [part] = its stand-in
local RunScript = rawget(_G, "ExecuteFrameScript")

local function Pass(part, script)
	if RunScript then
		RunScript(part, script)
		return
	end
	local fn = part:GetScript(script)
	if fn then
		fn(part)
	end
end

local function Stand_OnEnter(self)
	self.part:LockHighlight()
	Pass(self.part, "OnEnter")
end

local function Stand_OnLeave(self)
	self.part:UnlockHighlight()
	Pass(self.part, "OnLeave")
end

local function Stand_OnClick(self, button)
	self.part:Click(button)
end

local function Stand_Follow(part)
	local s = stands[part]
	if s then
		s:SetShown(part:IsShown())
	end
end

local function Stand(cover, part)
	local s = stands[part]
	if not s then
		s = CreateFrame("Button", nil, cover)
		s.part = part
		s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		s:SetScript("OnEnter", Stand_OnEnter)
		s:SetScript("OnLeave", Stand_OnLeave)
		s:SetScript("OnClick", Stand_OnClick)
		part:HookScript("OnShow", Stand_Follow)
		part:HookScript("OnHide", Stand_Follow)
		stands[part] = s
	end
	local l, r, t, b = part:GetHitRectInsets()
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", part, "TOPLEFT", Num(l) or 0, -(Num(t) or 0))
	s:SetPoint("BOTTOMRIGHT", part, "BOTTOMRIGHT", -(Num(r) or 0), Num(b) or 0)
	s:SetFrameLevel(cover:GetFrameLevel() + 1)
	s:SetShown(part:IsShown())
end
Fight.stands = stands

-- the holder where the book is, every cover (made the first time) on it as its part lies on the book, each one level
-- over its target, whether the book is open or closed (the holder shows with it); the doors hide as a fight starts (a
-- state driver), the slots and the close stay
function Book.LaySecure()
	if InCombatLockdown() then
		return
	end
	local f = Book.frame
	if not (f and Fight.Ready()) then
		return
	end
	if not Fight.Seat() then
		PutAway()
		return
	end
	H:SetShown(f:IsShown())
	for _, o in ipairs(secure) do
		local b = o.button
		if There(o) then
			if not b then
				b = CreateFrame("Button", nil, o.page and pages[o.page] or H, o.template or "SecureActionButtonTemplate")
				b:RegisterForClicks("AnyUp")
				b:SetAttribute("useOnKeyDown", false)
				o.setup(b, o.target)
				o.button = b
			end
			b:SetFrameStrata(f:GetFrameStrata())
			b:SetFrameLevel(o.target:GetFrameLevel() + 3)
			local part = o.over and o.over(o.target)
			if part then
				Stand(b, part)
			end
			if not Lay(b, o.target) then
				UnregisterStateDriver(b, "visibility")
				b:Hide()
			elseif o.fight then
				b:Show()
			else
				RegisterStateDriver(b, "visibility", "[combat] hide; show")
			end
		elseif b then
			UnregisterStateDriver(b, "visibility")
			b:Hide()
		end
	end
end

--------------------------------------------------------------------------------
-- in front (the user, 2026-12-04: the trade window opened behind the book)
--------------------------------------------------------------------------------

-- over every window of its strata, as the game raises a window that opens or is clicked; out of a fight only (a fight
-- keeps the covers where they were laid, so the book keeps its level there too). Its covers are taken out of the
-- count first (put at the holder's level, under it: it rises past other windows only, never higher each time for
-- its own covers); the caller lays them over it again (Book.LaySecure)
function Book.Raise()
	local f = Book.frame
	if not f or InCombatLockdown() then
		return
	end
	if H then
		local low = H:GetFrameLevel()
		for _, o in ipairs(secure) do
			if o.button then
				o.button:SetFrameLevel(low)
			end
		end
	end
	f:Raise()
end

local function ParentOf(frame)
	return frame:GetParent()
end

-- the book itself or one of its parts: the frame the mouse is on, up its parents. A cover is not (it lies on the
-- holder: its click lands as pressed, nothing laid again under it meanwhile)
local function OnBook(frame)
	local f = Book.frame
	for _ = 1, 50 do
		if frame == f then
			return true
		elseif frame == nil or frame == UIParent then
			return false
		end
		local ok, parent = pcall(ParentOf, frame)
		frame = ok and parent or nil
	end
	return false
end

-- a mouse button pressed while the book is open (GLOBAL_MOUSE_DOWN, heard only then): on the book, it comes in front
-- of the windows over it, its covers laid over it again; anywhere else (a window over it), nothing
function Book.Pressed()
	if InCombatLockdown() then
		return
	end
	local ok, foci = pcall(rawget(_G, "GetMouseFoci") or error)
	if ok and type(foci) == "table" and OnBook(foci[1]) then
		Book.Raise()
		Book.LaySecure()
	end
end

--------------------------------------------------------------------------------
-- the toggle
--------------------------------------------------------------------------------

local function Toggle_PreClick(self)
	if self.dead and not InCombatLockdown() then
		self:SetAttribute("dead", self.dead() or nil)
	end
	wasShown = Book.frame and Book.frame:IsShown() or false
	wasPage = H:GetAttribute("page")
end

-- the book follows the holder, on the holder's page; when the two were apart (opened or closed by plain code in this
-- fight) and the press turned no page, it means the other way, unless covers are up over it (then it stays until the
-- next press); a ribbon's press only turns
local function Toggle_PostClick(self)
	if self:GetAttribute("dead") then
		return
	end
	local want, page = H:IsShown(), H:GetAttribute("page")
	if want == wasShown and page == wasPage and not self:GetAttribute("turn") then
		want = not wasShown
		if not want and Book.Live() then
			want = true
		end
	end
	if want then
		Fight.hideAfter = nil
		if wasShown and page ~= wasPage then
			MelloUI:PlayUISound("page")
		end
		Book.Show(page)
		if not InCombatLockdown() then
			H:SetShown(Book.frame and Book.frame:IsShown() or false)   -- (it may not stand in now)
		elseif Book.Live() then
			Hold(true)   -- (already open: its OnShow did not run)
		end
	else
		Book.Hide()
	end
end

function Fight.Clicker(b, page, turn)
	b:SetFrameRef("covers", H)
	for i, p in ipairs(pages) do
		b:SetFrameRef("page" .. i, p)
	end
	b:SetAttribute("pages", #pages)
	b:SetAttribute("page", page)
	b:SetAttribute("turn", turn and true or nil)
	b:SetAttribute("_onclick", SNIPPET)
	b:SetScript("PreClick", Toggle_PreClick)
	b:SetScript("PostClick", Toggle_PostClick)
end

-- the game menu's keys, for the snippet's Escape in a fight
local function EscKeys()
	local a, b = GetBindingKey("TOGGLEGAMEMENU")
	H:SetAttribute("esc1", a)
	H:SetAttribute("esc2", b)
	return a, b
end

local function Listen()
	if events then
		return
	end
	events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_REGEN_DISABLED")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			Fight.Start()
		else
			Fight.End()
		end
	end)
end

function Fight.Ready()
	Listen()
	if H then
		return true
	end
	if InCombatLockdown() or Fight.broken then
		return false   -- (made as the fight ends)
	end
	H = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
	H:Hide()
	local shown = Book.page and Book.page.key or "character"
	H:SetAttribute("page", shown)
	local keys = {}
	for key in pairs(Book.Pages) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	for i, key in ipairs(keys) do
		local p = CreateFrame("Frame", nil, H, "SecureHandlerBaseTemplate")
		p:SetAttribute("key", key)
		p:SetShown(key == shown)
		pages[key], pages[i] = p, p
	end
	-- (one toggle a page the game's keys open; a toggle that could not be made never takes the keys: the game's own
	-- window stays theirs, Book.Follow)
	local toggles = {}
	local ok, err = pcall(function()
		for page, name in pairs(Book.TOGGLES or { character = NAME }) do
			local t = CreateFrame("Button", name, UIParent, "SecureHandlerClickTemplate")
			t:EnableMouse(false)
			t:RegisterForClicks("AnyDown")   -- (a key's press, as the game's Character key)
			Fight.Clicker(t, page)
			t.dead = Book.Pages[page] and Book.Pages[page].KeyDead
			toggles[page] = t
		end
	end)
	if not ok then
		H, T, Fight.broken = nil, nil, true
		wipe(pages)
		geterrorhandler()(err)
		return false
	end
	T = toggles.character
	Fight.holder, Fight.toggle, Fight.toggles, Fight.pages = H, T, toggles, pages
	EscKeys()
	return true
end

-- the book turned to a page by plain code (out of a fight; in one the snippet that turned it did this): the holder's
-- page, that page's holder shown, the others hidden
function Fight.Page(key)
	if not H or InCombatLockdown() then
		return
	end
	H:SetAttribute("page", key)
	for k, p in pairs(pages) do
		if type(k) == "string" then
			p:SetShown(k == key)
		end
	end
end

--------------------------------------------------------------------------------
-- the book's show and hide, Book.Hide, the mover
--------------------------------------------------------------------------------

local function Keep()
	local f = Book.frame
	if f and not f:IsShown() and InCombatLockdown() and Book.Live() then
		f:Show()
	end
end

function Fight.Shown(on)
	if not H then
		return
	end
	if not InCombatLockdown() then
		H:SetShown(on and true or false)
		return
	end
	if on then
		ToHolder()
		if Book.Live() then
			Hold(true)
		end
	elseif not Book.Live() then
		Hold(false)
	elseif not Book.frame:IsShown() then
		-- (hidden by other code in a fight while its covers are up: back next frame; a parent's hide keeps it shown)
		MelloUI.Schedule:NextFrame("MelloUI_Book_keep", Keep)
	end
end

function Fight.Hold()
	if InCombatLockdown() and Book.Live() then
		Fight.hideAfter = true
		return true
	end
	return false
end

function Fight.Locked()
	if InCombatLockdown() and Book.Live() then
		return Tr("Not in a fight")
	end
	return nil
end

--------------------------------------------------------------------------------
-- the Character micro button in a fight: a secure cover over it (its plain one runs plain code)
--------------------------------------------------------------------------------

function Fight.Micro(cover, onEnter)
	Fight.cover, Fight.coverEnter = cover, onEnter
end

local function Micro_OnEnter(self)
	if Fight.coverEnter then
		Fight.coverEnter(self)
	end
end

local function MicroDown()
	if M then
		UnregisterStateDriver(M, "visibility")
		M:Hide()
	end
end

local function LayMicro()
	local cover = Fight.cover
	local button = cover and cover.gameButton
	local place = MelloUI.Reminders and MelloUI.Reminders.OverlayPlace
	if not (button and place and H and cover:IsVisible()) then
		MicroDown()
		return
	end
	if not M then
		M = CreateFrame("Button", nil, UIParent, "SecureHandlerClickTemplate")
		M:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		Fight.Clicker(M, "character")   -- (the game's button opens its Character tab)
		M:SetScript("OnEnter", Micro_OnEnter)
		M:SetScript("OnLeave", GameTooltip_Hide)
		Fight.micro = M
	end
	M:SetFrameStrata(button:GetFrameStrata())
	M:SetFrameLevel(button:GetFrameLevel() + 3)
	if place(M, button) then
		RegisterStateDriver(M, "visibility", "[combat] show; hide")
	else
		MicroDown()
	end
end

--------------------------------------------------------------------------------
-- the fight's start (PLAYER_REGEN_DISABLED: the last moment before its lock) and end
--------------------------------------------------------------------------------

-- (memory ellesmereui-secure-buttons: what acts in a fight is made before it) the book made now, closed, with its
-- Character page, if it never opened this session (Book.Prepare: only while it stands in for the game's window), and
-- its covers laid where it is, open or closed: a book first opened in this fight has them over its parts
function Fight.Start()
	if Book.Prepare then
		local ok, err = pcall(Book.Prepare)
		if not ok then
			geterrorhandler()(err)
		end
	end
	if not (H and Book.frame) then
		return
	end
	local a, b = EscKeys()
	Book.LaySecure()
	if Book.frame:IsShown() and Book.Live() then
		if a then
			SetOverrideBindingClick(H, true, a, NAME, "Close")
		end
		if b then
			SetOverrideBindingClick(H, true, b, NAME, "Close")
		end
		Hold(true)
	end
	LayMicro()
end

function Fight.End()
	if not H then
		Fight.Ready()
		return
	end
	ClearOverrideBindings(H)
	Hold(false)
	MicroDown()
	if Fight.hideAfter then
		Fight.hideAfter = nil
		Book.Hide()
	end
	local f = Book.frame
	H:SetShown(f and f:IsShown() or false)
	if f then
		Book.LaySecure()   -- (open or closed: the holder where the book is again, the covers on it)
	end
end
