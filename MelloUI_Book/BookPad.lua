--------------------------------------------------------------------------------
-- MelloUI Book with a controller (2.1.116; docs/plans/book-gamepad.md)
--
-- The user, 2026-12-05: "this book feature should be built with full controller support in mind", then "Yes" to the
-- plan's stages. Stage 1: the book in the game's Gamepad UI (the cover). Stage 2: the pages' own buttons (A, X, Y,
-- the trays, the viewer, the strip of prompts), the Character page's first. Stage 3: the fold lists. Stage 4: the
-- Spellbook (BookSpells.lua: its spells cast, its chapters on LB / RB, its pages turned at their edges).
--
-- The pad's own say for the book (MelloUI.Gamepad's window options, G.Extend, on whatever way the book opened):
--   shoulders  LB / RB: a page's own (page.PadShoulders(): the Character page's tray pages or its stats side's
--              views), else the shown window's ribbons (top to bottom); the ribbons themselves never stops
--   target     A's button for a control: the page's own (page.PadTarget(c): a slot's secure cover while a spell waits
--              for an item), else a door's secure cover (a bookmark of a page the book has not got)
--   press      A's work done by the page (page.PadPress(c): a slot's tray)
--   first      the page's own first stop (page.PadFirst(): the open tray's first piece, the head slot), else the top
--              left on the page
--   back       B in the plain mode: the page's open step first (page.PadStep(): the tray), else the book closed
--   part       (stage 3) the page (and the open tray) a part of its own: a move from it stays on it while a stop
--              lies that way, the bookmarks only past its edge
--   edge       (stage 4) a move about to leave the page: the page's own say first (page.PadEdge(c, dir) -> true: the
--              Spellbook's page turned, as the game's spellbook turns at its edges)
--
-- The book reads the pad itself while it shows in the Gamepad UI (G.Own, its navigation walking the book: `nav`):
--   A          the navigation's (the page's press first), X and Y the page's for the focus (page.PadKeys(c) ->
--              { A = words or false, X = { words, fn }, Y = { words, fn } }), B a step back or the book closed
--   the cover  (the map's way, MelloUI_Map/MapGamepad.lua; the user's pick there, "Cover the game's map") the game's
--              radial opens the GAME's Character window (ToggleCharacter) and Spellbook (its micro button's click)
--              from its own code. MelloUI may not close or send those elsewhere (that taints the game's frame manager,
--              and its next pad click on its own windows is blocked), so the book opens over the game's window at
--              once, on the page of what the game shows, and the game's window is kept unseen (its alpha 0, written
--              again only when the game set its own; given back when the book goes) with a plain catcher over it that
--              takes the mouse. `over`: the game's window focused under it is no reason to give the pad back. B is the
--              game's own close button's click (a binding click: the game's secure click), so the game's window and
--              the book close together -- while a step is open (a tray) B closes the step; the book's close button with
--              the mouse clicks the game's close the same way (G.ClickThrough). A fight: the book steps aside as one
--              starts (the pad cannot be MelloUI's in one; the game's own pad window works there) and covers again
--              after it, if the game's window is still open. The book closed another way while it covers (its key,
--              Escape, a door): the game's window shown again, it is still open. Controller Forever's spell setup
--              window (X on a spell opens it while that addon is in use): the book steps aside while it shows and
--              covers again after it.
--   plain      the book opened another way (its key) with no game window under it: the same keys, B a step back or
--              the book closed
--   the viewer X on a slot or a stat row (the game's Character Viewer): the left stick pans, the right one zooms and
--              turns, Y resets, B back to where it was
--   the strip  the prompts under the book (MelloUI.Gamepad's G.Strip, the map's look): A, X, Y and B for the focus
--
--   Pad.Refresh()   which game window the book covers now (the newest shown with a page of the book's), or none
--   /run MelloUI.Book.Pad.Dump()
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Pad)")
local Shared = Perf.Shared
local Book = MelloUI.Book
local Finite = MelloUI.Safe.Finite
local pcall, type, ipairs, rawget = pcall, type, ipairs, rawget

local Pad = { order = {} }
Book.Pad = Pad

local T = {
	LOOK = 0.25,   -- s between two looks at the game's window while covered (its alpha, the catcher's place)
	STRIP_GAP = 4, -- px between the book's foot and the strip of prompts
}
Pad.T = T

local function G()
	return rawget(MelloUI, "Gamepad")
end

local function Word(global, fallback)
	local w = rawget(_G, global)
	local Lang = MelloUI.Lang
	local s = type(w) == "string" and w ~= "" and w or fallback
	return (Lang and Lang.T and Lang.T(s)) or s
end

-- the pad holds the book now (it is on top of MelloUI's windows the pad drives)
local function Holding()
	local g = G()
	return g ~= nil and g.Holder ~= nil and Book.frame ~= nil and g.Holder() == Book.frame
end

-- the shown page's open step (a function that closes it: the Character page's tray), or nil
local function Step()
	local page = Book.page
	local close = page and page.PadStep and page.PadStep()
	return type(close) == "function" and close or nil
end

--------------------------------------------------------------------------------
-- The pad's own say for the book (any way it opened)
--------------------------------------------------------------------------------

-- the shown window's ribbons on LB / RB (one spec a list, kept: the scan asks at every move)
local specs = setmetatable({}, { __mode = "k" })
local function RibbonSpec(list)
	local spec = specs[list]
	if spec then
		return spec
	end
	spec = { vertical = true, skip = {} }
	function spec.step(step)
		local page = Book.page
		local at
		for i, r in ipairs(list) do
			if page and r.key == page.key then
				at = i
			end
		end
		local to = list[(at or 0) + step]
		if not to then
			return false
		end
		Book.Turn(to.key)
		return true
	end
	specs[list] = spec
	return spec
end

local function Shoulders()
	local page = Book.page
	if not page then
		return nil
	end
	local list = Book.Ribbons(page.window or "character")
	local spec = page.PadShoulders and page.PadShoulders()
	if not spec and list and #list >= 2 then
		spec = RibbonSpec(list)
		spec.first, spec.last = list[1].button, list[#list].button
	end
	-- (the ribbons no stops, whatever LB / RB turn now: they stay the same stops as the focus moves)
	if spec and list then
		spec.skip = spec.skip or {}
		for _, r in ipairs(list) do
			spec.skip[r.button] = true
		end
	end
	return spec
end

-- A's button for a control: the page's own (a slot's cover while a spell waits), else a door's secure cover (a control
-- with no click of its own that the book has a cover over)
local function Target(c)
	local page = Book.page
	local name = page and page.PadTarget and page.PadTarget(c)
	if name then
		return name
	end
	if c:GetScript("OnClick") then
		return nil
	end
	local cover = Book.CoverOf and Book.CoverOf(c)
	return cover and cover:GetName() or nil
end

local function PressOn(c)
	local page = Book.page
	return page ~= nil and page.PadPress ~= nil and page.PadPress(c) == true
end

local function OnPage(c, holder)
	local f = c
	while f do
		if f == holder then
			return true
		end
		f = f:GetParent()
	end
	return false
end

-- the page's own first stop (page.PadFirst), else the top left one on the page's holder (never the bookmarks over
-- it: a page turned is read from its top); a row within a few pixels of the top counts as the top, its left first
local function First(scope)
	-- (back from a question over the book, the More list: where the focus was, not the page's first again)
	local was = Pad.lastFocus
	if was and was:IsVisible() then
		return was
	end
	local page = Book.page
	local f = page and page.PadFirst and page.PadFirst()
	if f then
		return f
	end
	local holder, g = page and page.frame, G()
	if not (holder and g and g.Controls) then
		return nil
	end
	local best
	for _, c in ipairs(g.Controls(scope)) do
		if c.melloPadT and OnPage(c, holder) then
			if not best or c.melloPadT > best.melloPadT + 4
				or (c.melloPadT > best.melloPadT - 4 and c.melloPadL < best.melloPadL) then
				best = c
			end
		end
	end
	return best
end

-- (stage 3) the page a part of its own (MelloUI.Gamepad's `part`), the open tray counted in it: a move from the page
-- stays on it while a stop lies that way (RIGHT from the left page's list: the right page's boxes, not a bookmark
-- above them); the bookmarks only past the page's edge
local function Part(c)
	local page, F = Book.page, Book.Flyout
	if page and page.frame and (OnPage(c, page.frame) or (F and F.Holds and F.Holds(c))) then
		return "page"
	end
	return nil
end
Pad.Part = Part   -- (the tests)

local function Edge(c, dir)
	local page = Book.page
	return page ~= nil and page.PadEdge ~= nil and page.PadEdge(c, dir) == true
end

-- B (the plain mode, and the cover while a step is open): the step closed, else the book (not while it covers: B is
-- the game's close button's click then)
function Pad.Back()
	local close = Step()
	if close then
		close()
		return true
	end
	if not Pad.game then
		Book.Hide()
	end
	return true
end

local BookShown, BookHidden   -- (below)

function Pad.Window(frame)
	local g = G()
	if g and g.Extend then
		g.Extend(frame, { shoulders = Shoulders, target = Target, press = PressOn, first = First, back = Pad.Back,
			part = Part, edge = Edge })
	end
	Perf.HookScript(frame, "OnShow", BookShown)
	Perf.HookScript(frame, "OnHide", BookHidden)
end

--------------------------------------------------------------------------------
-- The cover: the game's window the book stands over in the Gamepad UI
--------------------------------------------------------------------------------

-- the game's windows the book covers, each with its close button (B's click) and the page it shows now
local GAMES = {
	{ "CharacterFrame", "CharacterFrameCloseButton" },
	{ "PlayerSpellsFrame", "PlayerSpellsFrameCloseButton" },
	{ "ProfessionsFrame", "ProfessionsFrameCloseButton" },   -- (2.1.116: the Professions window, BookProfessions.lua)
	{ "LegacySystemFrame", "LegacySystemFrameCloseButton" },   -- (2.1.116: the Legacy window, BookLegacy.lua)
	{ "CommunitiesFrame", "CommunitiesFrameCloseButton" },   -- (2.1.116: Guild & Communities, BookGuild.lua)
	{ "LFGParentFrame", "LFGParentFrameCloseButton" },       -- (2.1.116: the Group Finder, BookGroupFinder.lua)
	{ "CollectionsJournal", "CollectionsJournalCloseButton" },   -- (2.1.116: Collections, BookCollections.lua)
}

local function CloseOf(game)
	for _, g in ipairs(GAMES) do
		if game and rawget(_G, g[1]) == game then
			return rawget(_G, g[2]) and g[2] or nil
		end
	end
	return nil
end

-- the book's page for what the game's window shows now (reads only), or nil
local function PageFor(game)
	if game == rawget(_G, "CharacterFrame") then
		for _, tab in ipairs(Book.GAME_TABS or {}) do
			local sub = rawget(_G, tab[1])
			if Book.Pages[tab[2]] and sub and sub:IsShown() then
				return tab[2]
			end
		end
		return nil
	elseif game == rawget(_G, "PlayerSpellsFrame") then
		-- (its Spellbook or its Talents: Book.lua's SpellsPage, inspecting another player left to the game's)
		local key = Book.SpellsPage and Book.SpellsPage(game)
		if key and Book.Pages[key] then
			return key
		end
	elseif game == rawget(_G, "ProfessionsFrame") then
		-- (its Overview or a profession's recipes: the book's page shows the same, BookProfessions.lua)
		return Book.Pages.professions and "professions" or nil
	elseif game == rawget(_G, "LegacySystemFrame") then
		-- (its three tabs: the book's Legacy window on the same view, page.FromGame as it covers)
		return Book.Pages.legacy and "legacy" or nil
	elseif game == rawget(_G, "CommunitiesFrame") then
		-- (the guild or a community it shows: the book's Guild window turns to the same club, BookGuild.lua)
		return Book.Pages.guild and "guild" or nil
	elseif game == rawget(_G, "LFGParentFrame") then
		-- (the page it shows: the book's Group Finder turns to the same ribbon, BookGroupFinder.lua)
		return Book.Pages.groupfinder and "groupfinder" or nil
	elseif game == rawget(_G, "CollectionsJournal") then
		-- (the tab it shows: the book's Collections turns to the same ribbon, BookCollections.lua)
		return Book.Pages.collections and "collections" or nil
	end
	return nil
end

local function Up(strata)
	local up = MelloUI.STRATA_UP
	return type(up) == "table" and up[strata] or "DIALOG"
end

-- the game's window unseen while covered: its alpha 0, written again only when the game set its own; the LAST value
-- kept to give back. MelloUI's own Windows Fade In (UI Modifications: MelloUI.Anim fades every game panel in as it
-- opens, writing its alpha each frame for 0.2 s -- seen in wowsim, 2026-12-05: the covered window would show through
-- it, and its first step, 0.16, was given back) is stopped on it, where it was going kept instead
local function Unseen(game)
	local Anim = MelloUI.Anim
	local to = Anim and Anim.Target and Anim:Target(game, "alpha")
	if to then
		Anim:Stop(game, "alpha")
		Pad.alpha = Finite(to) or 1
	end
	local a = Finite(game:GetAlpha())
	if a and a > 0 then
		if not to then
			Pad.alpha = a
		end
		game:SetAlpha(0)
	end
end

local function Seen(game)
	local a = Pad.alpha
	Pad.alpha = nil
	if game and a then
		game:SetAlpha(a)
	end
end

-- the catcher over the game's window (its mouse: nothing of the unseen window takes a click), where it is now
local function Catch(game)
	local c = Pad.catcher
	local l, b, r, t = MelloUI.Safe.ScreenRect(game)
	local s = Finite(c:GetEffectiveScale())
	if not (l and s and s > 0 and r > l and t > b) then
		c:Hide()
		return
	end
	c:ClearAllPoints()
	c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l / s, b / s)
	c:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", r / s, t / s)
	c:Show()
end

-- (2.1.116, stage 5; the user, 2026-12-05: "Use Forever's setup") Controller Forever's spell setup window shows (X on a
-- spell through Own Bars' question, or its own menu): it opens in the screen's middle, under the book's cover, so the
-- book steps aside while it shows (the game's Spellbook seen beside it, as Controller Forever lays the two) and covers
-- again as it closes, the focus where it was. Its window looked at by the cover's ticker and on the bus's
-- "controllerforever:setup" (it opened); its show and hide hooked once seen. Looked at a frame later: X's press is
-- still running in the navigation then
local function Later()
	C_Timer.After(0, Pad.Refresh)
end
local SetupChanged = Shared("OnShow and OnHide on Controller Forever's setup window (the book steps aside for it)",
	Later, "script")

local function Aside()
	local C = MelloUI.ControllerForever
	local f = C and C.Setup and C.Setup()
	if f and not Pad.setupHooked then
		Pad.setupHooked = true
		Perf.HookScript(f, "OnShow", SetupChanged)
		Perf.HookScript(f, "OnHide", SetupChanged)
	end
	return f ~= nil
end

local lookIn = 0
local Cover_OnUpdate = Shared("OnUpdate on the book's cover of the game's window (only while it covers)",
	function(_, elapsed)
		lookIn = lookIn - (elapsed or 0)
		if lookIn > 0 then
			return
		end
		lookIn = T.LOOK
		local game = Pad.game
		if not game then
			return
		end
		if Aside() then
			Pad.Refresh()
			return
		end
		Unseen(game)
		Catch(game)
		local g, close = G(), Book.close
		if g and close and g.ClickThrough then
			g.ClickThrough(close, rawget(_G, CloseOf(game) or ""))   -- (laid again where the close now stands)
		end
	end, "script")

-- B's binding: the game's close button's own click while the book covers its window and no step is open, else B's
-- own name (a step back, or the book closed)
local function BKey(game)
	local close = CloseOf(game)
	if close and not Step() then
		return "click:" .. close
	end
	return "BACK"
end

-- the keys the book takes: the navigation's names, X and Y the page's, B as BKey; the ones that would reach the game's
-- window under it bound to nothing (its jumps to other windows on the triggers, its UI focus switch)
local function Keys(game)
	local keys = {
		PADDUP = "UP", PADDDOWN = "DOWN", PADDLEFT = "LEFT", PADDRIGHT = "RIGHT", PAD1 = "A",
		PAD2 = BKey(game), PAD3 = "X", PAD4 = "Y",
		PADLSTICK = "NONE", PADRSTICK = "NONE",
		PADLSHOULDER = "NONE", PADRSHOULDER = "NONE",   -- (LB / RB the ribbons: MelloUI.Gamepad binds them)
		PADBACK = "NONE", PADLTRIGGER = "NONE", PADRTRIGGER = "NONE",
	}
	local ok, a, b = pcall(GetBindingKey, "TOGGLEUIFOCUS")
	for _, key in ipairs({ ok and a or false, ok and b or false }) do
		if type(key) == "string" and key ~= "" and not keys[key] then
			keys[key] = "NONE"
		end
	end
	return keys
end
Pad.Keys = Keys

-- X and Y: the page's for the focused control
function Pad.Key(name)
	local g, page = G(), Book.page
	local keys = page and page.PadKeys and g and page.PadKeys(g.Current())
	local k = keys and keys[name]
	if type(k) == "table" and type(k[2]) == "function" then
		k[2]()
	end
end

local function Press(name, down)
	if not down then
		return
	end
	if name == "BACK" then
		Pad.Back()
	elseif name == "X" or name == "Y" then
		Pad.Key(name)
	end
end

local function Spec(game)
	return { keys = Keys(game), press = Press, over = game ~= nil, nav = Book.frame }
end

local function MakeCatcher()
	if Pad.catcher then
		return
	end
	local c = CreateFrame("Frame", nil, UIParent)
	c:EnableMouse(true)
	c:Hide()
	Pad.catcher = c
	Pad.ticker = CreateFrame("Frame")
end

local Uncover   -- (below)

local function Cover(game, page)
	local f = Book.frame
	local fresh = Pad.game ~= game
	if fresh and Pad.game then
		Uncover(false)   -- (the other game window given back first)
	end
	local turn = fresh or page ~= Pad.gamePage
	Pad.game, Pad.gamePage = game, page
	if turn or not (f and f:IsShown()) then
		Pad.busy = true
		-- (a page with views of its own on the game's window's tab: the Legacy window's, BookLegacy.lua)
		local p = fresh and Book.Pages[page]
		if p and p.FromGame then
			p.FromGame(game)
		end
		Book.Show(turn and page or nil)
		Pad.busy = nil
	end
	f = Book.frame
	if not (f and f:IsShown()) then
		Pad.game, Pad.gamePage = nil, nil
		return
	end
	if not fresh then
		return
	end
	MakeCatcher()
	local strata = Up(game:GetFrameStrata())
	Pad.strata = Pad.strata or f:GetFrameStrata()
	f:SetFrameStrata(strata)
	Pad.catcher:SetFrameStrata(strata)
	Pad.catcher:SetFrameLevel(1)
	Book.Raise()
	Book.LaySecure()
	Unseen(game)
	Catch(game)
	lookIn = T.LOOK
	Perf.SetScript(Pad.ticker, "OnUpdate", Cover_OnUpdate)
	local g = G()
	if g then
		Pad.plain, Pad.viewing = nil, nil
		g.Own(f, Spec(game))
		if Book.close and g.ClickThrough then
			g.ClickThrough(Book.close, rawget(_G, CloseOf(game) or ""))
		end
	end
end

-- the cover gone (`hide`: the book closed too); the game's window seen again, the book at its own strata, driven as
-- any window again
Uncover = function(hide)
	local game = Pad.game
	Pad.game, Pad.gamePage, Pad.viewing = nil, nil, nil
	if Pad.ticker then
		Perf.SetScript(Pad.ticker, "OnUpdate", nil)
	end
	if Pad.catcher then
		Pad.catcher:Hide()
	end
	Seen(game)
	local f, g = Book.frame, G()
	if g and Book.close and g.ClickThrough then
		g.ClickThrough(Book.close, nil)
	end
	if f then
		if g then
			g.Own(f, nil)
		end
		if Pad.strata and not InCombatLockdown() then
			f:SetFrameStrata(Pad.strata)
			Pad.strata = nil
			Book.LaySecure()
		end
		if hide and f:IsShown() then
			f:Hide()
		end
	end
end

-- the book shown in the Gamepad UI with no game window under it (its own key): it reads the pad itself the same way;
-- off as it hides or the mode goes
local function PlainMode()
	local f, g = Book.frame, G()
	local on = f ~= nil and f:IsShown() and g ~= nil and g.On() and not Pad.game
	if on and not Pad.plain then
		Pad.plain = true
		g.Own(f, Spec(nil))
	elseif not on and Pad.plain then
		Pad.plain, Pad.viewing = nil, nil
		if g and f then
			g.Own(f, nil)
		end
	end
end

-- which game window the book covers now: the newest shown that has a page of the book's (out of a fight, in the
-- Gamepad UI, while the book stands in for the game's windows); none: the plain mode while the book shows
function Pad.Refresh()
	if InCombatLockdown() then
		-- (asked in a fight -- the book opened by its key, a game window shown: looked at again as it ends)
		Pad.resume = true
		Pad.events:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	local want, page
	local g = G()
	if g and g.On() and Book.standing and not Aside() then
		local order = Pad.order
		for i = #order, 1, -1 do
			local game = order[i]
			if game:IsShown() then
				page = PageFor(game)
				if page then
					want = game
					break
				end
			end
		end
	end
	if want then
		Cover(want, page)
	else
		if Pad.game then
			Uncover(true)
		end
		PlainMode()
	end
end

local function Listed(game)
	for i, g in ipairs(Pad.order) do
		if g == game then
			return i
		end
	end
	return nil
end

local GameShown = Shared("OnShow on the game's Character window or Spellbook (the book covers it in the Gamepad UI)",
	function(game)
		local at = Listed(game)
		if at then
			table.remove(Pad.order, at)
		end
		Pad.order[#Pad.order + 1] = game
		Pad.Refresh()
	end, "script")

local GameHidden = Shared("OnHide on the game's Character window or Spellbook (the book's cover goes with it)",
	function(game)
		local at = Listed(game)
		if at then
			table.remove(Pad.order, at)
		end
		if Pad.game == game then
			Uncover(true)
		end
		Pad.Refresh()
	end, "script")

-- the book opened (its key, a door, the cover itself): the plain mode where there is no game window to cover
BookShown = Shared("OnShow on the book (the pad: the plain mode in the Gamepad UI)", function()
	if not Pad.busy then
		Pad.Refresh()
	end
end, "script")

-- the book closed another way while it covers (its key, Escape, a door to another game window): the game's window
-- seen again (it is still open); the plain mode off
BookHidden = Shared("OnHide on the book (its cover of the game's window goes)", function()
	if not Aside() then
		Pad.lastFocus = nil   -- (opened again: on the page's first; stepped aside for Controller Forever's setup: kept)
	end
	if Pad.game then
		Uncover(false)
	end
	PlainMode()
	if Pad.strip then
		Pad.strip:Set(nil)
	end
end, "script")

local hooked = {}
local function HookGames()
	for _, g in ipairs(GAMES) do
		local game = rawget(_G, g[1])
		if game and not hooked[game] then
			hooked[game] = true
			Perf.HookScript(game, "OnShow", GameShown)
			Perf.HookScript(game, "OnHide", GameHidden)
			if game:IsShown() then
				GameShown(game)
			end
		end
	end
end

-- the Gamepad UI on (at the login in it, switched to, the game's Spellbook loaded): the game's windows hooked; the
-- mode switched either way: the cover as the mode now asks (off: gone)
-- (the game's code turning its Character window to another tab while it is open: the book turns with it)
local toggleHooked = false
local function Ready()
	local g = G()
	if not (g and g.On()) then
		Pad.Refresh()
		return
	end
	HookGames()
	if not toggleHooked and type(rawget(_G, "ToggleCharacter")) == "function" then
		toggleHooked = true
		hooksecurefunc("ToggleCharacter", function()
			if Pad.game then
				Pad.Refresh()
			end
		end)
	end
	Pad.Refresh()
end
Pad.Ready = Ready

--------------------------------------------------------------------------------
-- Steps (a tray), the viewer, the strip
--------------------------------------------------------------------------------

-- (a page's step opened or closed: the Character page's tray, BookFlyout.lua) B a step back or the game's close again;
-- a step closed with the focus in it: the focus back on what opened it (`from`: the tray's slot)
function Pad.Steps(on, from)
	if not Holding() then
		return
	end
	local g = G()
	if Pad.game and not Pad.viewing and not InCombatLockdown() and g.OwnKey then
		g.OwnKey("PAD2", BKey(Pad.game))
	end
	if not on and from and g.Refocus then
		local cur = g.Current()
		if not (cur and cur:IsVisible()) then
			g.Refocus(from)
		end
	end
	Pad.Prompts()
end

-- the viewer: the sticks to the page's view (view.sticks(lx, ly, rx, ry, elapsed)), Y its reset, B back
local VIEW_KEYS = {
	PADDUP = "NONE", PADDDOWN = "NONE", PADDLEFT = "NONE", PADDRIGHT = "NONE", PAD1 = "NONE", PAD2 = "BACK",
	PAD3 = "NONE", PAD4 = "RESET", PADLSTICK = "NONE", PADRSTICK = "NONE", PADLSHOULDER = "NONE",
	PADRSHOULDER = "NONE", PADBACK = "NONE", PADLTRIGGER = "NONE", PADRTRIGGER = "NONE",
}

local function ViewerLeave()
	if not Pad.viewing then
		return
	end
	Pad.viewing = nil
	local g, f = G(), Book.frame
	local from = Pad.viewFrom
	Pad.viewFrom = nil
	if g and f and f:IsShown() and not InCombatLockdown() then
		g.Own(f, Spec(Pad.game))
		if g.Refocus then
			g.Refocus(from)   -- (back where X was pressed, as the game's)
		end
	end
	Pad.Prompts()
end

local function ViewerSpec(view)
	local keys = {}
	for k, v in pairs(VIEW_KEYS) do
		keys[k] = v
	end
	local ok, a, b = pcall(GetBindingKey, "TOGGLEUIFOCUS")
	for _, key in ipairs({ ok and a or false, ok and b or false }) do
		if type(key) == "string" and key ~= "" and not keys[key] then
			keys[key] = "NONE"
		end
	end
	local dead = (G().T and G().T.DEAD) or 0.25
	local function Axis(v)
		v = Finite(v) or 0
		return (v > dead or v < -dead) and v or 0
	end
	return {
		keys = keys,
		press = function(name, down)
			if not down then
				return
			end
			if name == "BACK" then
				ViewerLeave()
			elseif name == "RESET" and view.reset then
				view.reset()
			end
		end,
		sticks = function(lx, ly, rx, ry, elapsed)
			lx, ly, rx, ry = Axis(lx), Axis(ly), Axis(rx), Axis(ry)
			if (lx ~= 0 or ly ~= 0 or rx ~= 0 or ry ~= 0) and view.sticks then
				view.sticks(lx, ly, rx, ry, Finite(elapsed) or 0)
			end
		end,
		over = Pad.game ~= nil,
	}
end

function Pad.Viewer(view)
	local g, f = G(), Book.frame
	if not (view and g and f and Holding()) or InCombatLockdown() then
		return
	end
	Pad.viewFrom = g.Current()
	Pad.viewing = view
	g.Own(f, ViewerSpec(view))
	Pad.Prompts()
end

-- the strip of prompts under the book while the pad holds it: A, X, Y and B for the focus (the viewer's own)
function Pad.Prompts(c)
	local f, g = Book.frame, G()
	if not (f and g and g.Strip) then
		return
	end
	if not Holding() then
		if Pad.strip then
			Pad.strip:Set(nil)
		end
		return
	end
	if not Pad.strip then
		-- (the user in game: "the gamepad button legend does not fit the window") under the book's own foot, as wide as
		-- the book: the ribbons and the picture's clear margin left out
		local l, r, b = Book.Edges()
		Pad.strip = g.Strip(f)
		Pad.strip:SetPoint("TOPLEFT", f, "BOTTOMLEFT", l, b - T.STRIP_GAP)
		Pad.strip:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -r, b - T.STRIP_GAP)
	end
	local list
	if Pad.viewing then
		list = {
			{ "PADLSTICK", Word("FRAME_ACTION_PAN", "Pan") },
			{ "PADRSTICK", Word("ACTION_LABEL_ZOOM_SLASH_ROTATE", "Zoom / Rotate") },
			{ "PAD4", Word("ACTION_LABEL_RESET_VIEW", "Reset View") },
			{ "PAD2", Word("BACK", "Back") },
		}
	else
		c = c or g.Current()
		local page = Book.page
		local keys = page and page.PadKeys and page.PadKeys(c) or {}
		local a = keys.A
		if a == nil then
			a = c and Word("ACTION_LABEL_SELECT", "Select") or false
		end
		list = {
			{ "PAD1", a or nil },
			{ "PAD3", type(keys.X) == "table" and keys.X[1] or nil },
			{ "PAD4", type(keys.Y) == "table" and keys.Y[1] or nil },
			{ "PAD2", Step() and Word("BACK", "Back") or Word("CLOSE", "Close") },
		}
	end
	Pad.strip:Set(list)
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

-- (BookFight.lua's Fight.Start, first: PLAYER_REGEN_DISABLED, the last moment before the fight's lock) the book steps
-- aside, the game's own pad window works in a fight; covers again after it. The viewer left either way
function Pad.FightStarts()
	if Pad.viewing then
		ViewerLeave()
	end
	if Pad.game then
		Pad.resume = true
		Uncover(true)
		Pad.events:RegisterEvent("PLAYER_REGEN_ENABLED")
	end
end

Pad.events = CreateFrame("Frame")
Perf.SetScript(Pad.events, "OnEvent", function(self, event, name)
	if event == "PLAYER_REGEN_ENABLED" then
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		if Pad.resume then
			Pad.resume = nil
			Pad.Refresh()
		end
	elseif event == "ADDON_LOADED" then
		if name == "Blizzard_PlayerSpells" or name == "Blizzard_Professions" or name == "Blizzard_LegacySystem"
			or name == "Blizzard_Communities" or name == "Blizzard_GroupFinder_VanillaStyle"
			or name == "Blizzard_Collections" then
			Ready()
		end
	elseif event == "PLAYER_LOGIN" then
		Ready()
	end
end)
Pad.events:RegisterEvent("ADDON_LOADED")
Pad.events:RegisterEvent("PLAYER_LOGIN")
MelloUI:On("gamepad", Ready, "MelloUI_Book: the book over the game's windows in the Gamepad UI")
MelloUI:On("controllerforever:setup", Later,
	"MelloUI_Book: the book steps aside for Controller Forever's setup window")
MelloUI:On("gamepad:nav", function()
	Pad.Prompts()
end, "MelloUI_Book: the pad's prompts under the book (the pad taken or given back)")
MelloUI:On("gamepad:focus", function(c)
	if not Holding() then
		return
	end
	Pad.lastFocus = c
	local page = Book.page
	if page and page.PadFocus then
		page.PadFocus(c)   -- (the Character page: the focus off its open tray closes it)
	end
	Pad.Prompts(c)
end, "MelloUI_Book: the pad's prompts under the book (the focus moved)")

function Pad.Dump(out)
	out = out or print
	local g = G()
	out(("Book with the pad: covering %s (page %s), plain %s, viewer %s, the pad the book's %s, the game's alpha kept "
		.. "%s, shown game windows %d"):format(Pad.game and (Pad.game:GetName() or "?") or "no",
		tostring(Pad.gamePage or "-"), tostring(Pad.plain or false), tostring(Pad.viewing ~= nil), tostring(Holding()),
		tostring(Pad.alpha), #Pad.order))
	if Pad.game or Pad.plain then
		local keys = {}
		for key, what in pairs(Keys(Pad.game)) do
			keys[#keys + 1] = key .. "=" .. what
		end
		table.sort(keys)
		out("  keys: " .. table.concat(keys, " "))
	end
	local c = g and g.Current and g.Current()
	local page = Book.page
	local k = c and page and page.PadKeys and page.PadKeys(c)
	if k then
		out(("  focus: A %s, X %s, Y %s, step %s"):format(tostring(k.A), tostring(type(k.X) == "table" and k.X[1]),
			tostring(type(k.Y) == "table" and k.Y[1]), tostring(Step() ~= nil)))
	end
end
