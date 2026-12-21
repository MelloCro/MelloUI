--------------------------------------------------------------------------------
-- MelloUI Map - the Route Planner page (2.1.127, Pathfinding 2.0 Beta)
--
-- The user, 2026-12-20: "perhaps a 'routing' section of the map sidebar tabs for managing and queueing routes would
-- be beneficial". The column beside the map (MapQuestLog's mode "route", its rail button under the Guild's) shows
-- what Route has (Route's M:RoutingState) and does what a button or a row asks (M:RoutingAct):
--   Now            the destination, the trip's stop (n of m); Clear, Add To Stops, Next Stop
--   Your stops     the stops you add (Ctrl-Shift-click on the map, /route add): a click shows one on the map, a right
--                  click its menu (Start From Here, Move Up, Move Down, Take Out); Go, Quickest Order, Clear
--                  Go Round (the first again after the last); a name and Save As Route
--   Saved routes   (2.1.127) your stops kept under a name: a click leads them, a right click its menu (Load Into
--                  Stops, Going Round, Share With Group, Forget)
--   Quests         your tracked quests with a place and those ready to hand in, done in the quickest order; Pick-Ups
--                  Nearby adds the quests you could take on the way
--   Nearest        (2.1.127) MelloUI's Services: a click goes to the nearest repair, mailbox..., a right click adds it
--                  to your stops
--   New flight masters  (2.1.127) the ones on your continent you have not found, nearest first
--   Your group     where each group member with MelloUI is heading: a click goes there too, a right click its menu
--   Recent places  the last places you were routed to: a click goes there again, a right click adds it to your stops
-- Laid again when Route says its state changed (the bus's "route:routing" and "route:trip", heard while the page
-- shows) and the version it gives differs from the page's.
--   Routing.There() -> bool              Route is there with Pathfinding 2.0 Beta on (the rail shows its button)
--   Routing.Page(pane, width, Look) -> h  the page's rows laid on `pane`, its height
--   Routing.PageShown(on)                the page shown or hidden (its watch started or stopped)
--   Routing.FirstRow()                   (the pad) the page's first control
--   Routing.onChange                     (MapQuestLog) lays the page again
--------------------------------------------------------------------------------
local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Finite = MelloUI.Safe.Finite
local ipairs, type, tostring = ipairs, type, tostring

local Routing = {}
ns.Routing = Routing

local T = { ROW = 24, NUM = 22, BUTTON_H = 20, GAP = 4, OWNER = "Map Routing page", NAME_H = 20, NAME_MAX = 40 }
-- (2.1.127) Nearest's buttons: a Services kind each (Restock: a vendor with food and drink)
local SERVICES = { { "Repair", "repair" }, { "Mailbox", "mailbox" }, { "Innkeeper", "innkeeper" },
	{ "Flight Master", "flight" }, { "Bank", "banker" }, { "Auction House", "auction" }, { "Class Trainer", "classtrainer" },
	{ "Restock", "vendor" } }
local P = { heads = {}, rows = {}, texts = {}, buttons = {}, version = nil, nh = 0, nr = 0, nt = 0, nb = 0 }

local function Route()
	local R = MelloUI:GetModule("Route", true)
	return (R and R.isEnabled and R.RoutingState and R.RoutingAct) and R or nil
end

function Routing.There()
	local R = Route()
	return R ~= nil and R.CanChase ~= nil and R:CanChase() and true or false
end

local function Act(what, arg)
	local R = Route()
	if R then
		MelloUI:PlayUISound("click")
		R:RoutingAct(what, arg)
		if Routing.onChange then
			Routing.onChange()
		end
	end
end

local function Glide(mapID, x, y)
	local A = MelloUI.Map
	if A and A.Glide and mapID then
		A:Glide(mapID, x, y)
	end
end

--------------------------------------------------------------------------------
-- the parts, kept and used again each time the page is laid
--------------------------------------------------------------------------------

local function Head(pane, Look)
	P.nh = P.nh + 1
	local h = P.heads[P.nh]
	if not h then
		h = Look(CreateFrame("Frame", nil, pane))
		P.heads[P.nh] = h
	end
	return h
end

local function Text(pane)
	P.nt = P.nt + 1
	local t = P.texts[P.nt]
	if not t then
		t = MelloUI.Widgets.Text(pane, "GameFontHighlight", nil, "mutedText")
		t:SetJustifyH("LEFT")
		t:SetWordWrap(true)
		P.texts[P.nt] = t
	end
	return t
end

-- (a right click: its `alt`, 2.1.127 -- Nearest's: to your stops)
local function ButtonClick(self, button)
	if button == "RightButton" then
		if self.alt then
			Act(self.alt, self.arg)
		end
		return
	end
	if self.what == "save" then
		Act("save", P.name and P.name:GetText() or nil)
		if P.name then
			P.name:SetText("")
			P.name:ClearFocus()
		end
		return
	end
	Act(self.what, self.arg)
end

local function Button(pane, text, what, arg, alt)
	local W = MelloUI.Widgets
	P.nb = P.nb + 1
	local b = P.buttons[P.nb]
	if not b then
		b = W.Button(pane, text, 80, nil, { height = T.BUTTON_H })
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", ButtonClick)
		P.buttons[P.nb] = b
	end
	b:SetText(W.Tr(text))
	if W.FitButton then
		W.FitButton(b)
	end
	b.what, b.arg, b.alt = what, arg, alt
	return b
end

-- (2.1.127) the name a route is saved under (Enter saves, as Save As Route)
local function NameBox(pane)
	local box = P.name
	if not box then
		box = CreateFrame("EditBox", nil, pane, "InputBoxTemplate")
		box:SetAutoFocus(false)
		box:SetHeight(T.NAME_H)
		box:SetMaxLetters(T.NAME_MAX)
		box:SetScript("OnEnterPressed", function(self)
			Act("save", self:GetText())
			self:SetText("")
			self:ClearFocus()
		end)
		box:SetScript("OnEscapePressed", box.ClearFocus)
		P.name = box
	end
	return box
end

-- a row's menu (its right click): { { text, what, arg }, ... }
local function Menu(title, items)
	local MU = rawget(_G, "MenuUtil")
	if not (MU and MU.CreateContextMenu) then
		return
	end
	local W = MelloUI.Widgets
	MU.CreateContextMenu(UIParent, function(_, root)
		root:CreateTitle(title)
		for _, it in ipairs(items) do
			root:CreateButton(W.Tr(it[1]), function()
				Act(it[2], it[3])
			end)
		end
	end)
end

local function RowEnter(self)
	if self.tip then
		MelloUI.Widgets.ShowTooltip(self, self.name:GetText() or "", self.tip)
	end
end

local function RowClick(self, button)
	local e = self.entry
	if not e then
		return
	end
	local W = MelloUI.Widgets
	if button == "RightButton" then
		if e.kind == "stop" then
			Menu(self.name:GetText() or "", { { "Start From Here", "stop", e.i }, { "Move Up", "up", e.i },
				{ "Move Down", "down", e.i }, { "Remove Stop", "remove", e.i } })
		elseif e.kind == "saved" then
			Menu(e.title, { { "Go", "savedGo", e.i }, { "Load Into Stops", "savedLoad", e.i },
				{ e.loop and "Going Round: On" or "Going Round: Off", "savedLoop", e.i },
				{ "Share With Group", "savedShare", e.i }, { "Forget This Route", "savedForget", e.i } })
		elseif e.kind == "flight" then
			Menu(e.title, { { "Go There", "flight", e.i }, { "Add To Stops", "flightStop", e.i } })
		elseif e.kind == "group" then
			Menu(e.who, { { "Go There Too", "group", e.who }, { "Meet Halfway", "meet", e.who } })
		elseif e.kind == "recent" then
			Menu(self.name:GetText() or "", { { "Go There", "recent", e.i }, { "Add To Stops", "recentStop", e.i },
				{ "Forget Recent Places", "recentClear" } })
		end
		return
	end
	if e.kind == "stop" then
		MelloUI:PlayUISound("click")
		Glide(e.mapID, e.mx, e.my)
	elseif e.kind == "group" then
		Act("group", e.who)
	elseif e.kind == "recent" then
		Act("recent", e.i)
	elseif e.kind == "saved" then
		Act("savedGo", e.i)
	elseif e.kind == "flight" then
		Act("flight", e.i)
	end
	W.TipLeave(self)
end

local function Row(pane)
	local W = MelloUI.Widgets
	P.nr = P.nr + 1
	local row = P.rows[P.nr]
	if not row then
		row = CreateFrame("Button", nil, pane)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		row:SetHeight(T.ROW)
		row.num = W.Text(row, "GameFontHighlightSmall", nil, "selectedTrim")
		row.num:SetPoint("LEFT", row, "LEFT", 2, 0)
		row.num:SetWidth(T.NUM)
		row.num:SetJustifyH("RIGHT")
		row.name = W.Text(row, "GameFontHighlight", nil, "text")
		row.name:SetPoint("LEFT", row.num, "RIGHT", 8, 0)
		row.name:SetPoint("RIGHT", row, "RIGHT", -4, 0)
		row.name:SetJustifyH("LEFT")
		row.name:SetWordWrap(false)
		row:SetScript("OnEnter", RowEnter)
		row:SetScript("OnLeave", W.TipLeave)
		row:SetScript("OnClick", RowClick)
		row.plate = W.RowPlate(row)
		P.rows[P.nr] = row
	end
	return row
end

-- the markup a label may carry (an icon), out of a row's name: the number stands in its place
local function Bare(text)
	text = type(text) == "string" and text or ""
	return (text:gsub("|T.-|t%s*", ""):gsub("|A.-|a%s*", ""))
end

--------------------------------------------------------------------------------
-- the page
--------------------------------------------------------------------------------

function Routing.Page(pane, width, Look)
	local W = MelloUI.Widgets
	for _, list in ipairs({ P.heads, P.rows, P.texts, P.buttons }) do
		for _, f in ipairs(list) do
			f:Hide()
		end
	end
	P.nh, P.nr, P.nt, P.nb = 0, 0, 0, 0
	if P.name then
		P.name:Hide()
	end
	local R = Route()
	local st = R and R:RoutingState()
	P.version = st and st.version or nil
	local y = 0
	local function Heading(text)
		local h = Head(pane, Look)
		h.label:SetText(text)
		h:ClearAllPoints()
		h:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -y)
		h:SetWidth(width)
		h:Show()
		y = y + (Finite(h:GetHeight()) or 28) + 2
	end
	local function Line(text)
		local t = Text(pane)
		t:SetText(text)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, -y)
		t:SetWidth(width - 8)
		t:Show()
		y = y + (Finite(t:GetStringHeight()) or 14) + 6
	end
	-- buttons side by side, onto a new line when the width runs out
	local function Buttons(list)
		local x = 4
		for _, spec in ipairs(list) do
			local b = Button(pane, spec[1], spec[2], spec[3], spec[4])
			local bw = Finite(b:GetWidth()) or 80
			if x > 4 and x + bw > width then
				x, y = 4, y + T.BUTTON_H + T.GAP
			end
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", pane, "TOPLEFT", x, -y)
			b:Show()
			x = x + bw + T.GAP
		end
		y = y + T.BUTTON_H + 8
	end
	local function Entry(num, text, tip, entry)
		local row = Row(pane)
		row.entry, row.tip = entry, tip
		row.num:SetText(num or "")
		row.name:SetText(text)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -y)
		row:SetWidth(width)
		row:Show()
		y = y + T.ROW
	end
	if not st or not st.on then
		Line(W.Tr("Routing is part of Pathfinding 2.0 Beta: switch it on in Route > Route > Beta."))
		return y + 4
	end
	-- now
	Heading(W.Tr("Now"))
	if st.dest then
		local where = st.trip and W.Tr("Stop %d of %d"):format(st.trip.at, st.trip.n) or nil
		if where and st.trip.loop then
			where = where .. " · " .. W.Tr("going round")
		end
		Line(st.dest .. (where and ("\n" .. where) or ""))
		local list = { { "Clear", "clear" } }
		if not st.trip then
			list[#list + 1] = { "Add To Stops", "queue" }
		elseif st.trip.at < st.trip.n then
			list[#list + 1] = { "Next Stop", "next" }
		end
		Buttons(list)
	else
		Line(W.Tr("Nothing routed. Pick a place on the map, or a stop or recent place below."))
	end
	-- your stops
	Heading(W.Tr("Your stops: %d"):format(#st.stops))
	if #st.stops == 0 then
		Line(W.Tr("Ctrl-Shift-click on the map to add a stop, or type /route add 45.2 63.8."))
	else
		local tip = W.Tr("Click: show it on the map\nRight-click: start from here, move it, take it out")
		for i, s in ipairs(st.stops) do
			Entry(tostring(i), s.name, tip, { kind = "stop", i = i, mapID = s.mapID, mx = s.mx, my = s.my })
		end
		y = y + 4
		Buttons({ { "Go", "go" }, { "Go Round", "goLoop" }, { "Quickest Order", "best" }, { "Clear", "stopsClear" } })
		-- (2.1.127) kept under a name
		local box = NameBox(pane)
		local b = Button(pane, "Save As Route", "save")
		local bw = Finite(b:GetWidth()) or 100
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", pane, "TOPLEFT", 10, -y)
		box:SetWidth(math.max(60, width - bw - 22))
		box:Show()
		b:ClearAllPoints()
		b:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -4, -y)
		b:Show()
		y = y + T.BUTTON_H + 8
	end
	-- (2.1.127) saved routes
	if #st.saved > 0 then
		Heading(W.Tr("Saved routes"))
		local tip = W.Tr("Click: go through it\nRight-click: load it into your stops, go round, share it, forget it")
		for i, r in ipairs(st.saved) do
			local text = W.Tr("%s (%d stops)"):format(r.name, r.n) .. (r.loop and (" · " .. W.Tr("going round")) or "")
			Entry("", text, tip, { kind = "saved", i = i, title = r.name, loop = r.loop })
		end
		y = y + 6
	end
	-- quests
	Heading(W.Tr("Quests"))
	local lines = {}
	if st.quests > 0 then
		lines[#lines + 1] = W.Tr("%d tracked quests with a place to go."):format(st.quests)
	end
	if st.turnIns > 0 then
		lines[#lines + 1] = W.Tr("%d quests ready to hand in."):format(st.turnIns)
	end
	if #lines > 0 then
		Line(table.concat(lines, "\n"))
	else
		Line(W.Tr("Track some quests, and they can be done here in the quickest order."))
	end
	local list = { { st.pickups and "Pick-Ups Nearby: On" or "Pick-Ups Nearby: Off", "pickups" } }
	if #lines > 0 or st.pickups then
		table.insert(list, 1, { "Do Them In The Quickest Order", "quests" })
	end
	Buttons(list)
	-- (2.1.127) the nearest of MelloUI's Services
	if st.services then
		Heading(W.Tr("Nearest"))
		Line(W.Tr("Click: go to the nearest one. Right-click: add it to your stops."))
		local svc = {}
		for i, k in ipairs(SERVICES) do
			svc[i] = { k[1], "service", k[2], "serviceStop" }
		end
		Buttons(svc)
	end
	-- (2.1.127) flight masters not found yet
	if #st.flights > 0 then
		Heading(W.Tr("New flight masters"))
		local tip = W.Tr("Click: go there\nRight-click: add it to your stops")
		for i, f in ipairs(st.flights) do
			Entry("", f.name or "?", tip, { kind = "flight", i = i, title = f.name or "" })
		end
		y = y + 6
	end
	-- your group
	if #st.group > 0 then
		Heading(W.Tr("Your group"))
		local tip = W.Tr("Click: go there too\nRight-click: meet halfway")
		for _, h in ipairs(st.group) do
			Entry("", h.name .. ": " .. Bare(h.label), tip, { kind = "group", who = h.name })
		end
		y = y + 6
	end
	-- recent places
	if #st.recent > 0 then
		Heading(W.Tr("Recent places"))
		local tip = W.Tr("Click: go there again\nRight-click: add it to your stops")
		for i, r in ipairs(st.recent) do
			Entry("", Bare(r.label), tip, { kind = "recent", i = i })
		end
	end
	return y + 4
end

function Routing.FirstRow()
	local b = P.buttons[1]
	if b and b:IsShown() then
		return b
	end
	local r = P.rows[1]
	return r and r:IsShown() and r or nil
end

-- (while the page shows, Route's word that something changed) laid again when its state did
local function Watch()
	local R = Route()
	local v = R and R:RoutingState().version or nil
	if v ~= P.version and Routing.onChange then
		Routing.onChange()
	end
end

function Routing.PageShown(on)
	on = on and true or false
	if on == P.shown then
		return
	end
	P.shown = on
	if on then
		MelloUI:On("route:routing", Watch, T.OWNER)
		MelloUI:On("route:trip", Watch, T.OWNER)
	else
		MelloUI:Off(T.OWNER)
	end
end
