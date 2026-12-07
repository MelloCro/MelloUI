--------------------------------------------------------------------------------
-- MelloUI Book - the Currency page
--
-- (2.1.116; docs/plans/book-currency.md, its parity list docs/plans/book-character-parity.md section F) The user,
-- 2026-12-04: "Ok, onto the Currency now, currency also has an option to Show on Backpack, that already works with
-- our own backpack so make sure that it works." The game's Currency tab (Camelot Blizzard_TokenUI.lua / .xml) on the
-- book's Currency spread, as the sketch the user picked ("Yes, build it"): one painted background (currency.tga: the
-- Reputation spread with the Currency ribbon lit, the right page's bar plate and third checkbox painted out, its
-- divider moved up, the name plate painted out 2026-12-05 for the carved names), live text, the game's icons and
-- the book's own pieces (the fold list's, BookTree.lua).
--
--   The list (the book's fold list): every row of C_CurrencyInfo's list in the game's order -- a top heading (its
--     plate; a click folds it), a sub-heading (the smaller plate, its own fold button), a currency (its name, its
--     count, its icon, the book's tick when it shows on the backpack; name, count and icon dim at 0, as the game
--     greys the two). The account mark (account-wide or transferable, its tooltip) on the picked row and the one under
--     the pointer. A click picks; the game's chat link click links it; the game's watch click puts it on or off the
--     backpack; a click that leaves it not picked shows the game's currency tooltip, the pointer leaving hides it.
--   The details: the name (carved in the parchment, else engraved), its icon and amount under it, the description, "Maximum" (a cap),
--     "This Week" (a weekly cap), the transfer loss or "Account Currency"; Unused and Show on Backpack as the game's
--     checkboxes (only for a discovered currency: else greyed, the painted boxes being on the page); the game's prompt
--     when none is picked.
--   Show on Backpack: the game's SetCurrencyBackpack, kept to what the backpack in use shows (MelloUI's bag window:
--     its foot's 10; the game's bags: its own count, read without its methods), the game's message past it; MelloUI's
--     bag window told on the bus ("currency:backpack") lays its foot again at once. The game's own BackpackTokenFrame
--     :Update is a Blizzard layout call the book never makes (CLAUDE.md rule 1): it follows CURRENCY_DISPLAY_UPDATE.
--   Not here: the Transfer button and its window (whether Forever has a currency that moves between characters is
--     not known; the user's own Currency tab answers it).
--   Its life: built on its first show; heard only while it shows; the first currency picked as it shows when none
--     is, the pick kept by name (a fold above it moves its place) and dropped when it leaves the list, cleared as the
--     page hides. The game's Currency key (TOGGLECURRENCY) opens it, and does nothing while the list is empty, as the
--     game's (Page.KeyDead: BookFight.lua's toggle).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Perf = MelloUI.Perf:Scope("MelloUI_Book (Currency)")
local Safe = MelloUI.Safe
local Num = Safe.Number
local Book = MelloUI.Book
local Lang = MelloUI.Lang
local Tr = Lang and Lang.T or function(s)
	return s
end

local Page = { key = "currency", art = "currency" }
Book.Pages = Book.Pages or {}
Book.Pages.currency = Page

local max, floor, ceil = math.max, math.floor, math.ceil

--------------------------------------------------------------------------------
-- where things are on the painting (picture px of the trimmed 1469 x 1002 background: currency.tga, made
-- 2026-12-04 from reputation.tga; docs/plans/book-currency.md); the list's places and pieces are the fold list's
--------------------------------------------------------------------------------

local Tree = Book.Tree
local Atlas, Ink = Tree.Atlas, Tree.Ink
local INDENT, ROW_W, ROW_H, DIM_A = Tree.INDENT, Tree.ROW_W, Tree.ROW_H, Tree.DIM_A
-- a currency's row from its right end (px from the row's left): the backpack tick (the game's 16 units) at the far
-- right, the icon (the game's 20) before it, the count before that, the account mark before the count
local TICK_X1, TICK_W, TICK_H = ROW_W - 6, 27, 24
local ICON_X1, ICON = TICK_X1 - TICK_W - 4, 34
local COUNT_X1 = ICON_X1 - ICON - 8
local NAME_GAP, MARK_GAP = 10, 6
local MARK = 20                          -- the account mark, in the book's units (the game's 23 x 22 at 0.9)
-- the picked currency: its name's room (carved, else engraved live), its icon and amount under it, the text's room, the prompt
local NAME = { 795, 241, 1224, 283 }
local SUB_Y, SUB_ICON, SUB_GAP = 304, 16, 4
local TEXT_X, TEXT_Y, TEXT_W, DESC_LINES = 792, 360, 440, 6
local EMPTY_Y = 520
local GAP_ROWS, GAP_ROW, GAP_LINE = 8, 2, 4   -- (in the book's units: the game's side pane's)
local QUESTION = 134400                  -- (the game's question mark: a currency without an icon)
-- the picked currency's name carved in the parchment where the game's dark plate was (plates_paint_out.py painted it
-- out; the user, 2026-12-05: "Expend that to Player vs Player, Currency and Statistics tab aswell", of the Reputation
-- and Skills pages' carved names): ChatGPT's carvings the Spellbook's way, one cell each in currency_names.tga
-- (book_spec_titles/cut_plates.py, Book.Carving); a name without one (another language, a currency Forever adds)
-- engraved live in NAME
local NAME_X = 1009.5   -- (the old plate's middle: the Spellbook names' notch)
local CARVED = { file = "Interface\\AddOns\\MelloUI_Book\\Media\\Oldschool\\currency_names.tga", w = 2048, h = 64,
	y = 239, cellH = 46, cells = {
		["Darkmoon Prize Ticket"] = { 403, 0, 393, -196.5 }, ["Honor Points"] = { 1155, 0, 277, -138.5 },
		["Merchant's Favor"] = { 798, 0, 355, -177.5 }, ["Rank Points"] = { 1434, 0, 259, -129.5 },
		["Tarnished Undermine Real"] = { 0, 0, 401, -200.5 },
	} }

local function U(px)
	return Book.U(px)
end

local function G(name, fallback)
	local v = rawget(_G, name)
	return type(v) == "string" and v ~= "" and v or Tr(fallback)
end

local function Call(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, a, b, c = pcall(fn, ...)
	if ok then
		return a, b, c
	end
	return nil
end

local function Say(fmt, ...)
	local ok, s = pcall(string.format, fmt, ...)
	return ok and s or ""
end

local function CI()
	return rawget(_G, "C_CurrencyInfo") or {}
end

local function Big(n)
	return Safe.Text(Call(BreakUpLargeNumbers, n)) or tostring(n)
end

--------------------------------------------------------------------------------
-- the data: the game's list and its rules (Blizzard_TokenUI.lua: the element factory and indent, TokenEntryMixin)
--------------------------------------------------------------------------------

local data = {}            -- the rows: { index, name, kind, depth, collapsed, and a currency's count, icon, watched,
                           -- account, transfer, loss; the fold list's pick, folds }
local pick = {}            -- the game's selectedToken and selectedID: the picked currency's name, its place now
local needsPick = false    -- the first currency to be picked as the page shows (the game's needsInitialSelection)
Page.Data, Page.pick = data, pick   -- (the tests and the dumps)

local function Size()
	return Num(Call(CI().GetCurrencyListSize)) or 0
end

local function Info(index)
	local t = Call(CI().GetCurrencyListInfo, index)
	return type(t) == "table" and t or nil
end

-- the share of a transfer lost, in whole percent (the game's: 100 - transferPercentage, rounded up)
local function Loss(t)
	local pct = Num(t.transferPercentage)
	return pct and ceil(100 - pct) or 0
end

-- a row of the game's list: a top heading (depth 0), a sub-heading (deeper), a currency (indented by its depth)
local function RowOf(index, t)
	local depth = Num(t.currencyListDepth) or 0
	local d = { index = index, name = Safe.Text(t.name) or "" }
	if t.isHeader then
		d.kind, d.depth, d.folds = depth == 0 and "group" or "sub", depth == 0 and 1 or 2, depth == 0
		d.collapsed = t.isHeaderExpanded ~= true
	else
		d.kind, d.depth, d.pick = "currency", depth <= 1 and 2 or 3, true
		d.count = Num(t.quantity) or 0
		d.icon = Num(t.iconFileID)
		d.watched = t.isShowInBackpack == true
		d.account = t.isAccountWide == true
		d.transfer = t.isAccountTransferable == true
		d.loss = d.transfer and Loss(t) or 0
	end
	return d
end

-- the list read again; the pick's place found again by its name (a fold above it moves it; the game kept the old
-- place and showed another currency's details)
local function ReadAll()
	wipe(data)
	local found
	for index = 1, Size() do
		local t = Info(index)
		if t then
			local d = RowOf(index, t)
			data[#data + 1] = d
			if not found and pick.name and d.kind == "currency" and d.name == pick.name then
				found = index
			end
		end
	end
	if found then
		pick.index = found
	end
end

-- (the game's ClearSelectionIfMissing: a pick whose name left the list dropped)
local function Missing()
	if not pick.name then
		return
	end
	for index = 1, Size() do
		local t = Info(index)
		if t and Safe.Text(t.name) == pick.name then
			return
		end
	end
	pick.name, pick.index = nil, nil
end

-- (the game's SelectFirstCurrencyIfNoneSelected)
local function PickFirst()
	if pick.index then
		return
	end
	for index = 1, Size() do
		local t = Info(index)
		if t and not t.isHeader then
			pick.name, pick.index = Safe.Text(t.name), index
			return
		end
	end
end

-- the account's data the list needs (none with this client's filter: the game's spinner otherwise)
local function Ready()
	local ci = CI()
	return Call(ci.DoesCurrentFilterRequireAccountCurrencyData) ~= true
		or Call(ci.IsAccountCharacterCurrencyDataReady) == true
end

--------------------------------------------------------------------------------
-- Show on Backpack: the game's call, kept to the backpack in use, MelloUI's bag window told
--------------------------------------------------------------------------------

-- how many show on the backpack now (the game's GetNumWatchedTokens counts the backpack's row, which its Update may
-- lay first: counted here from the game's list instead)
function Page.NumWatched()
	local n = 0
	while n < 100 and Call(CI().GetBackpackCurrencyInfo, n + 1) ~= nil do
		n = n + 1
	end
	return n
end

-- how many the backpack in use shows: MelloUI's bag window its foot's; the game's bags their width over the token's
-- (BackpackTokenFrameMixin:GetMaxTokensWatched, read here: the game's own writes a key on its frame)
function Page.MaxWatched()
	local bag = MelloUI:GetModule("BagWindow")
	local CU = bag and rawget(bag, "Currencies")
	local limit = CU and CU.Limit and CU.Limit()
	if limit then
		return limit
	end
	local width = 50
	local xml = rawget(_G, "C_XMLUtil")
	local info = xml and Call(xml.GetTemplateInfo, "BackpackTokenTemplate")
	if type(info) == "table" and (Num(info.width) or 0) > 0 then
		width = Num(info.width)
	end
	local f = rawget(_G, "BackpackTokenFrame")
	local w = f and Num(Call(f.GetWidth, f)) or 0
	if w <= 1 then
		w = Num(Call(rawget(_G, "ContainerFrame_GetApproximateWidth"))) or 0
	end
	return max(floor(w / width), 1)
end

local Changed

-- (the game's SetTokenWatched) past the limit: its message, nothing set (false)
function Page.SetWatched(index, on)
	if on then
		local most = Page.MaxWatched()
		if Page.NumWatched() >= most then
			local ef = rawget(_G, "UIErrorsFrame")
			if ef then
				Call(ef.AddExternalErrorMessage, ef, Say(G("TOO_MANY_WATCHED_TOKENS",
					"You may only watch %d currencies at a time"), most))
			end
			return false
		end
	end
	Call(CI().SetCurrencyBackpack, index, on)
	MelloUI:Fire("currency:backpack")
	Changed()
	return true
end

--------------------------------------------------------------------------------
-- the rows: the book's fold list with the Currency page's own parts on them (the count, the icon, the tick, the
-- account mark)
--------------------------------------------------------------------------------

local L

local function Update()
	ReadAll()
	L.Draw()
end
Page.Update = Update

function Changed()
	Missing()
	Update()
end

local function Selected()
	return pick.index or 0
end

local function Fold(d)
	Call(CI().ExpandCurrencyList, d.index, d.collapsed)
	Changed()
end

-- (the game's ShowCurrencyTooltip)
local function Tip(row, d)
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	Call(GameTooltip.SetCurrencyToken, GameTooltip, d.index)
	if d.transfer and d.loss > 0 then
		Call(GameTooltip_AddNormalLine, GameTooltip, Say(G("CURRENCY_TRANSFER_LOSS", "Amount Lost in Transfer: %d%%"),
			d.loss))
	end
	Call(rawget(_G, "GameTooltip_AddBlankLineToTooltip"), GameTooltip)
	local before = tonumber(Call(GameTooltip.NumLines, GameTooltip))
	Call(rawget(_G, "GameTooltip_AddInstructionLine"), GameTooltip, G("CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION",
		"<Click to view options>"))
	-- (2.1.117: the click's line leans, as every tooltip's hint -- W.TipLeanLast -- when the game's call added it)
	if before and (tonumber(Call(GameTooltip.NumLines, GameTooltip)) or 0) > before then
		MelloUI.Widgets.TipLeanLast(GameTooltip)
	end
	GameTooltip:Show()
end

-- (the game's TokenEntryMixin:OnClick) the chat link click links it; the watch click puts it on or off the backpack;
-- else it is picked. Picked: no tooltip; still not: the game's tooltip
local function Pick(d, row)
	local linked = false
	if Call(IsModifiedClick, "CHATLINK") then
		local link = Call(CI().GetCurrencyListLink, d.index)
		linked = link ~= nil and Call(HandleModifiedItemClick, link) == true
	end
	if not linked then
		if Call(IsModifiedClick, "TOKENWATCHTOGGLE") then
			Page.SetWatched(d.index, not d.watched)
		else
			pick.name, pick.index = d.name, d.index
		end
	end
	if pick.name == d.name then
		GameTooltip_Hide()
	else
		Tip(row, d)
	end
	Changed()
end

local function Leave(row)
	if GameTooltip:IsOwned(row) then
		GameTooltip_Hide()
	end
end

local function Account_OnEnter(self)
	local d = self.row.data
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	Book.TipLine(d and d.transfer and G("ACCOUNT_TRANSFERRABLE_CURRENCY", "Account Transferable")
		or G("ACCOUNT_LEVEL_CURRENCY", "Account Currency"), "NORMAL_FONT_COLOR")
	GameTooltip:Show()
	L.Enter(self.row)
end

local function Account_OnLeave(self)
	GameTooltip_Hide()
	L.Leave(self.row)
end

local function Extras(r)
	local c = r.content
	r.count = Book.Text(c, "GameFontHighlight", "ink")
	r.count:SetJustifyH("RIGHT")
	r.count:SetPoint("RIGHT", c, "TOPLEFT", U(COUNT_X1), -U(ROW_H / 2))
	r.icon = c:CreateTexture(nil, "ARTWORK")
	Book.Rect(r.icon, ICON_X1 - ICON, (ROW_H - ICON) / 2, ICON_X1, (ROW_H + ICON) / 2, c)
	r.tick = Atlas(c, "tick", "ARTWORK", 1)
	Book.Rect(r.tick, TICK_X1 - TICK_W, (ROW_H - TICK_H) / 2 - 1, TICK_X1, (ROW_H + TICK_H) / 2 - 1, c)
	-- (the game's mark takes the pointer, the row keeps the click)
	r.account = CreateFrame("Frame", nil, c)
	r.account:SetSize(MARK, MARK)
	r.account:SetPoint("RIGHT", r.count, "LEFT", -U(MARK_GAP), 0)
	r.account:EnableMouse(true)
	Book.PassClicks(r.account)   -- (now, or as a fight ends: BookFight.lua)
	r.account.row = r
	r.account.mark = r.account:CreateTexture(nil, "OVERLAY")
	r.account.mark:SetAllPoints()
	Perf.SetScript(r.account, "OnEnter", Account_OnEnter)
	Perf.SetScript(r.account, "OnLeave", Account_OnLeave)
end

local function DrawExtras(r, d, sel, over)
	local cur = d.kind == "currency"
	local mark = cur and (d.account or d.transfer) and (d.index == sel or over) or false
	r.count:SetShown(cur)
	r.icon:SetShown(cur)
	r.tick:SetShown(cur and d.watched)
	r.account:SetShown(mark)
	if not cur then
		return
	end
	local a = d.count > 0 and 1 or DIM_A
	r.count:SetText(Big(d.count))
	r.count:SetAlpha(a)
	r.ink:SetAlpha(a)
	MelloUI.Icons.Set(r.icon, d.icon or QUESTION, U(ICON))
	r.icon:SetAlpha(a)
	if mark then
		r.account.mark:SetAtlas(d.account and "warbands-icon" or "warbands-transferable-icon")
	end
	-- (the name up to the count, as the game's: the mark before it when shown)
	local stop = COUNT_X1 - (Num(r.count:GetStringWidth()) or 0) / U(1) - NAME_GAP
	if mark then
		stop = stop - MARK / U(1) - MARK_GAP
	end
	Book.Rect(r.ink, INDENT[d.depth] + 6, 0, stop, ROW_H, r.content)
end

local DrawDetails

L = Tree.New({
	data = data,
	Selected = Selected,
	Pick = Pick,
	Fold = Fold,
	Extras = Extras,
	DrawExtras = DrawExtras,
	Leave = Leave,
	nudge = true,   -- (the game's rows and top headings: pressed, their content 1 px right and down)
	OnDraw = function()
		DrawDetails()
	end,
})
Page.list = L   -- (the tests and the dumps)
Page.PadFirst = L.PadFirst   -- (the pad's first stop, BookPad: the picked row, else the top one)

--------------------------------------------------------------------------------
-- the picked currency (the game's TokenDetailFrame): name, icon and amount, description, the rows, the two boxes
--------------------------------------------------------------------------------

local P = {}
Page.parts = P   -- (the tests and the dumps)
local boxes = {}
local INK_GREEN

local function Wrapped(holder)
	local fs = Book.Text(holder, "GameFontHighlight", "ink")
	fs:SetWidth(U(TEXT_W))
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(true)
	if fs.SetSpacing then
		fs:SetSpacing(U(4))
	end
	return fs
end

-- the shown parts one under another from the text's top, each with its gap above
local function Stack()
	local above
	for _, item in ipairs(P.column) do
		local fs, gap = item[1], item[2]
		if fs:IsShown() then
			fs:ClearAllPoints()
			if above then
				fs:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap)
			else
				fs:SetPoint("TOPLEFT", Book.frame, "TOPLEFT", U(TEXT_X), -U(TEXT_Y))
			end
			above = fs
		end
	end
end

-- (the game's AddRow: its label, then its value in the highlight colour: on the parchment the darker title ink)
local function Row(label, value)
	return Ink(label .. ": |cnHIGHLIGHT_FONT_COLOR:" .. value .. "|r")
end

-- a box's click on the picked currency (nothing picked: nothing done)
local function OnPicked(fn)
	return function(on)
		if not pick.index then
			return false
		end
		return fn(pick.index, on)
	end
end

local function BuildDetails(holder)
	P.name = Book.Text(holder, "Fancy20Font", "engraved")
	Book.Rect(P.name, NAME[1], NAME[2], NAME[3], NAME[4])
	P.name:SetJustifyH("CENTER")
	P.name:SetJustifyV("MIDDLE")
	P.name:SetWordWrap(false)
	P.carving = Book.Carving(holder, CARVED, P.name)
	P.carved = P.carving.art
	-- its icon and amount, centred under the plate as one
	P.sub = CreateFrame("Frame", nil, holder)
	P.sub:SetHeight(SUB_ICON)
	P.sub:SetPoint("CENTER", Book.frame, "TOPLEFT", U((NAME[1] + NAME[3]) / 2), -U(SUB_Y))
	P.subIcon = P.sub:CreateTexture(nil, "ARTWORK")
	P.subIcon:SetSize(SUB_ICON, SUB_ICON)
	P.subIcon:SetPoint("LEFT")
	P.amount = Book.Text(P.sub, "GameFontHighlight", "ink")
	P.amount:SetPoint("LEFT", P.subIcon, "RIGHT", SUB_GAP, 0)
	P.desc = Wrapped(holder)
	if P.desc.SetMaxLines then
		P.desc:SetMaxLines(DESC_LINES)
	end
	P.max = Wrapped(holder)
	P.week = Wrapped(holder)
	P.line = Wrapped(holder)
	P.column = { { P.desc, 0 }, { P.max, GAP_ROWS }, { P.week, GAP_ROW }, { P.line, GAP_LINE } }
	P.empty = Wrapped(holder)
	P.empty:SetJustifyH("CENTER")
	P.empty:SetPoint("CENTER", Book.frame, "TOPLEFT", U((NAME[1] + NAME[3]) / 2), -U(EMPTY_Y))
	P.empty:SetText(G("TOKEN_DETAIL_SELECT_PROMPT", "Select a currency to view its details."))
	-- (the game's InactiveCurrencyCheckboxMixin: the pick found again by its name -- ReadAll; and
	-- BackpackCurrencyCheckboxMixin: past the limit nothing set, no sound, the box as it was)
	boxes.unused = Tree.Check(holder, 1, G("UNUSED", "Unused"), G("TOKEN_MOVE_TO_UNUSED",
		"Moves this currency to the bottom of your list under the unused heading. Useful for currencies you are no "
		.. "longer interested in tracking."), OnPicked(function(index, on)
			Call(CI().SetCurrencyUnused, index, on)
			Changed()
		end))
	boxes.backpack = Tree.Check(holder, 2, G("SHOW_ON_BACKPACK", "Show on Backpack"), G("TOKEN_SHOW_ON_BACKPACK",
		"Checking this option will allow you to track this currency type on your backpack.\n\nYou can also shift click "
		.. "a currency to add or remove it from your backpack."), OnPicked(Page.SetWatched))
	P.boxes = boxes
end

local function Empty()
	for _, part in ipairs({ P.name, P.carved, P.sub, P.desc, P.max, P.week, P.line }) do
		part:Hide()
	end
	P.empty:Show()
	Tree.SetCheck(boxes.unused, false, false)
	Tree.SetCheck(boxes.backpack, false, false)
end

function DrawDetails()
	local t = pick.index and Info(pick.index)
	if not (t and not t.isHeader) then
		Empty()
		return
	end
	P.empty:Hide()
	local name = Safe.Text(t.name)
	P.name:SetText(name or "")
	Book.Fit(P.name, U(NAME[3] - NAME[1] - 12))
	Book.Carve(P.carving, name, NAME_X)
	MelloUI.Icons.Set(P.subIcon, Num(t.iconFileID) or QUESTION, SUB_ICON)
	P.amount:SetText(Big(Num(t.quantity) or 0))
	P.sub:SetWidth(SUB_ICON + SUB_GAP + (Num(P.amount:GetStringWidth()) or 0))
	P.sub:Show()
	local desc = Safe.Text(Call(CI().GetCurrencyDescription, Num(t.currencyID) or 0)) or ""
	P.desc:SetText(Ink(desc))
	P.desc:SetShown(desc ~= "")
	local most = Num(t.maxQuantity) or 0
	P.max:SetShown(most > 0)
	if most > 0 then
		P.max:SetText(Row(G("CURRENCY_DETAIL_TOTAL_CAP_LABEL", "Maximum"), Big(most)))
	end
	local weekly = Num(t.maxWeeklyQuantity) or 0
	local week = t.canEarnPerWeek == true and weekly > 0
	P.week:SetShown(week)
	if week then
		P.week:SetText(Row(G("CURRENCY_DETAIL_WEEKLY_CAP_LABEL", "This Week"),
			Big(Num(t.quantityEarnedThisWeek) or 0) .. " / " .. Big(weekly)))
	end
	-- the transfer loss (a currency that moves between characters) or "Account Currency" in green
	P.line:Hide()
	if t.isAccountTransferable then
		local loss = Loss(t)
		if loss > 0 then
			Book.Ink(P.line, "text")
			P.line:SetText(Ink(Say(G("CURRENCY_TRANSFER_LOSS", "Amount Lost in Transfer: %d%%"), loss)))
			P.line:Show()
		end
	elseif t.isAccountWide then
		P.line:SetText(G("ACCOUNT_LEVEL_CURRENCY", "Account Currency"))
		P.line:SetTextColor(INK_GREEN[1], INK_GREEN[2], INK_GREEN[3])
		P.line:Show()
	end
	Stack()
	local found = t.discovered == true
	Tree.SetCheck(boxes.unused, found, t.isTypeUnused == true)
	Tree.SetCheck(boxes.backpack, found, t.isShowInBackpack == true)
end

--------------------------------------------------------------------------------
-- the page's life
--------------------------------------------------------------------------------

local spinner

-- (the game's loading state: a spinner in the list's place while the account's data comes in)
local function Loading(on)
	if on and not spinner then
		local ok, s = pcall(CreateFrame, "Frame", nil, Page.frame, "SpinnerTemplate")
		if not ok then
			s = Book.Text(Page.frame, "GameFontNormal", "ink")
			s:SetText(G("RETRIEVING_DATA", "Retrieving data"))
		end
		s:SetPoint("CENTER", Book.frame, "TOPLEFT", U(Tree.MIDDLE[1]), -U(Tree.MIDDLE[2]))
		spinner = s
		P.spinner = s   -- (the tests and the dumps)
	end
	if spinner then
		spinner:SetShown(on)
	end
end

function Page.Build(holder)
	local GREEN = rawget(_G, "GREEN_FONT_COLOR")
	INK_GREEN = { MelloUI.QuestInk.InkOf(Tree.RGB(GREEN)) }
	L.Build(holder)
	BuildDetails(holder)
end

Page.EVENTS = { "CURRENCY_DISPLAY_UPDATE", "ACCOUNT_CHARACTER_CURRENCY_DATA_RECEIVED", "UNIT_NAME_UPDATE",
	"PLAYER_PVP_RANK_CHANGED" }

function Page.Wants(event, unit)
	if event == "UNIT_NAME_UPDATE" or event == "PLAYER_PVP_RANK_CHANGED" then
		if unit and unit ~= "player" and event == "UNIT_NAME_UPDATE" then
			return nil
		end
		return "name"
	end
	return "list"
end

function Page.Refresh(what)
	if what == "all" or what.list then
		local ready = Ready()
		Loading(not ready)
		if not ready then
			wipe(data)
			L.Draw()
		else
			if needsPick then
				needsPick = false
				PickFirst()
			end
			Changed()
		end
	end
	if what == "all" or what.name then
		Book.UpdateName()
	end
end

function Page.OnShow()
	needsPick = true
	Page.Refresh("all")
end

function Page.OnHide()
	L.hovered = nil
	pick.name, pick.index = nil, nil   -- (the game's: the pick cleared for the next open)
end

-- (the game's ToggleTokenFrame: its key does nothing while the list is empty)
function Page.KeyDead()
	return Size() <= 0
end
