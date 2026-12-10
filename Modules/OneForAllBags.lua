--------------------------------------------------------------------------------
-- MelloUI - OneForAll's marks in MelloUI's bag window (2.1.119; the user, 2026-12-08: "Your 'Worth adding' section is
-- all good changes" -- the upgrade arrows and junk marks of OneForAll in MelloUI's bags)
--
-- OneForAll marks the game's own bag windows (ContainerFrame1..13, ContainerFrameCombinedBags), Baganator's and
-- Bagnon's. MelloUI's bag window and bank stand in for the game's, so they had none. The same marks here, on every
-- item button MelloUI's bag window shows (MelloUI_API.BagButtons), each time it lays its slots out (the API's
-- BAG_BUTTONS_CHANGED) and when your gear changes, worked out by OneForAll itself (Core/OneForAll.lua's reads):
--   the arrow      top left: an upgrade you can wear now by its Gear Value (blue: only for another spec of one of its
--                  gear sets), while its Gear Value switch is on and its Gear Planner plans for you
--   the set mark   bottom left: the item is in one of its gear sets
--   the coin       top right: on its junk list, while its Sell Junk switch is on (its own coin is on the game's grey
--                  items; MelloUI's window already greys those)
-- Its pictures are its own (its Assets folder), drawn while it is loaded. The Addons page's switch (Use with MelloUI):
-- off, no marks. Nothing at login but the callback and one event.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Safe = MelloUI.Safe
local Finite, Text = Safe.Finite, Safe.Text
local ipairs, pcall, rawget = ipairs, pcall, rawget

local OB = {}
MelloUI.OneForAllBags = OB

local T = {
	ARROW = 15, SET = 13, COIN = 14,
	ASSET = "Interface\\AddOns\\OneForAll\\Assets\\",
	UP = "icon_arrow_up", SPEC = "icon_arrow_up_blue", SET_MARK = "icon_set_mark",
	COIN_ATLAS = "bags-junkcoin", COIN_FILE = "Interface\\MoneyFrame\\UI-GoldIcon",
	KEYS = { "melloOfaUp", "melloOfaSet", "melloOfaCoin" },
}
OB.T = T

local marked = setmetatable({}, { __mode = "k" })   -- [button] = true: a mark made on it once

local function OFA()
	local O = rawget(MelloUI, "OneForAll")
	return O and O.Addon() and O or nil
end

local function Mark(b, key, size, point, x, y)
	local t = b[key]
	if not t then
		t = b:CreateTexture(nil, "OVERLAY", nil, 7)
		t:SetSize(size, size)
		t:SetPoint(point, x, y)
		b[key] = t
		marked[b] = true
	end
	return t
end

local function Hide(b)
	for _, key in ipairs(T.KEYS) do
		if b[key] then
			b[key]:Hide()
		end
	end
end

local function Paint(O, b, bag, slot, junk)
	local okL, link = pcall(C_Container.GetContainerItemLink, bag, slot)
	local okI, id = pcall(C_Container.GetContainerItemID, bag, slot)
	link, id = okL and Text(link) or nil, okI and Finite(id) or nil
	if not id then
		Hide(b)
		return
	end
	local up = O.Upgrade(id, link)
	if up or b.melloOfaUp then
		local t = Mark(b, "melloOfaUp", T.ARROW, "TOPLEFT", 1, -1)
		if up then
			local file = up == "spec" and T.SPEC or T.UP
			if t.file ~= file then
				t:SetTexture(T.ASSET .. file)
				t.file = file
			end
		end
		t:SetShown(up ~= nil)
	end
	local set = link and O.InSet(link)
	if set or b.melloOfaSet then
		local t = Mark(b, "melloOfaSet", T.SET, "BOTTOMLEFT", 1, 1)
		if not t.file then
			t:SetTexture(T.ASSET .. T.SET_MARK)
			t.file = T.SET_MARK
		end
		t:SetShown(set and true or false)
	end
	local coin = junk and O.IsJunk(id)
	if coin or b.melloOfaCoin then
		local t = Mark(b, "melloOfaCoin", T.COIN, "TOPRIGHT", -1, -1)
		if not t.file then
			local ok = pcall(t.SetAtlas, t, T.COIN_ATLAS)
			if not ok or not t:GetAtlas() then
				t:SetTexture(T.COIN_FILE)
			end
			t.file = true
		end
		t:SetShown(coin and true or false)
	end
end

-- every shown item button of ours marked again; the count marked
function OB.Update()
	local api = MelloUI.PublicAPI and MelloUI.PublicAPI.BagButtons
	if not api then
		return 0
	end
	local O = OFA()
	local junk = O and O.Option("sellJunk") and true or false
	local on = O and (junk or O.Option("gearValue")) and true or false
	local n = 0
	for _, e in ipairs(api()) do
		local b = e.button
		if on then
			Paint(O, b, e.bag, e.slot, junk)
			n = n + 1
		elseif marked[b] then
			Hide(b)
		end
	end
	return n
end

if MelloUI.PublicAPI then
	MelloUI.PublicAPI.RegisterCallback("OneForAll bag marks", "BAG_BUTTONS_CHANGED", OB.Update)
end

-- (your gear changed: what is an upgrade changed with it)
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
f:SetScript("OnEvent", function()
	if OFA() then
		OB.Update()
	end
end)
