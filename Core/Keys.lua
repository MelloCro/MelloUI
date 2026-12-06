--------------------------------------------------------------------------------
-- MelloUI - Keys: the game's keys and buttons that open MelloUI's own windows
--
-- (2.1.116, out of MelloUI_Map/Map.lua for the book: docs/plans/universal-book.md, "one shared helper both use, not a
-- second copy") A window of MelloUI's that stands in for a game window takes the keys the player bound to the game's
-- action: override bindings on a frame of its own, never the player's own bindings changed; set out of a fight (the
-- bindings are locked in one: done as it ends); set again when the player binds other keys; given back when the
-- window goes off. The game's button that opens the game's window gets a cover: an own click catcher over it, one
-- level up, nothing of the game's button changed.
--
--   local keys = MelloUI.Keys.New({ { "TOGGLEWORLDMAP", "MELLOUI_MAP_TOGGLE" }, ... })
--       pairs: the game's binding action, and the command (a Bindings.xml of the addon's) its keys run instead; a
--       third field true claims the action: while this holder holds its keys, every other holder leaves that
--       action's keys to it (2.1.116: the book's Quest Log takes L from MelloUI's map, which has it back as the book
--       stops standing in)
--   keys:Take(on)            take the keys (true) or give them back (false)
--   keys.bound, keys.boundCmd the keys held now, sorted, and each one's command (the tests and the dumps)
--
--   local cover = MelloUI.Keys.Cover(button, { onClick = fn, onEnter = fn, lay = fn })
--       a click catcher over the game's `button` (made the first time it is asked for); lay(cover, button) places it
--       (default: over the whole button); cover:SetShown(on)
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf and MelloUI.Perf:Scope("MelloUI (Keys)")

local Keys = {}
MelloUI.Keys = Keys

local function SetScript(frame, script, fn)
	if Perf and Perf.SetScript then
		Perf.SetScript(frame, script, fn)
	else
		frame:SetScript(script, fn)
	end
end

local Holder = {}
Holder.__index = Holder
local holders = {}   -- every holder made (a claimed action's keys are its claimer's alone)

-- the holder holding its keys now that claims `action` (a pair's third field), or nil
local function Claimer(action)
	for _, h in ipairs(holders) do
		if h.on then
			for _, pair in ipairs(h.pairs) do
				if pair[3] and pair[1] == action then
					return h
				end
			end
		end
	end
	return nil
end

-- the keys to take now, sorted, and each one's command into `cmd`
function Holder:Now(out, cmd)
	wipe(out)
	wipe(cmd)
	for _, pair in ipairs(self.pairs) do
		local by = Claimer(pair[1])
		local keys = (by == nil or by == self) and { GetBindingKey(pair[1]) } or {}
		for _, key in ipairs(keys) do
			if type(key) == "string" and key ~= "" and not cmd[key] then
				out[#out + 1] = key
				cmd[key] = pair[2]
			end
		end
	end
	table.sort(out)
	return out
end

local function Same(a, b, ca, cb)
	if #a ~= #b then
		return false
	end
	for i = 1, #a do
		if a[i] ~= b[i] or ca[a[i]] ~= cb[b[i]] then
			return false
		end
	end
	return true
end

function Holder:Apply()
	local f = self.frame
	if InCombatLockdown() then
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	f:UnregisterEvent("PLAYER_REGEN_ENABLED")
	local want, cmd = self.want, self.cmd
	if self.on then
		self:Now(want, cmd)
	else
		wipe(want)
		wipe(cmd)
	end
	if self.applied and Same(want, self.bound, cmd, self.boundCmd) then
		return
	end
	ClearOverrideBindings(f)
	local bound, boundCmd = wipe(self.bound), wipe(self.boundCmd)
	for _, key in ipairs(want) do
		SetOverrideBinding(f, false, key, cmd[key])
		bound[#bound + 1] = key
		boundCmd[key] = cmd[key]
	end
	self.applied = true
end

function Holder:Take(on)
	self.on = on and true or false
	if not self.frame then
		local f = CreateFrame("Frame")
		local holder = self
		SetScript(f, "OnEvent", function(_, event)
			if event == "PLAYER_REGEN_ENABLED" or event == "UPDATE_BINDINGS" then
				holder:Apply()
			end
		end)
		self.frame = f
	end
	if self.on then
		self.frame:RegisterEvent("UPDATE_BINDINGS")
	else
		self.frame:UnregisterEvent("UPDATE_BINDINGS")
	end
	self.applied = false
	self:Apply()
	-- (a holder that claims actions: the others laid again, leaving them to it or taking them back)
	if self.claims then
		for _, h in ipairs(holders) do
			if h ~= self and h.frame then
				h.applied = false
				h:Apply()
			end
		end
	end
end

function Keys.New(pairs)
	local h = setmetatable({ pairs = pairs, on = false, bound = {}, want = {}, cmd = {}, boundCmd = {} }, Holder)
	for _, pair in ipairs(pairs) do
		if pair[3] then
			h.claims = true
		end
	end
	holders[#holders + 1] = h
	return h
end

--------------------------------------------------------------------------------
-- the cover over a game button
--------------------------------------------------------------------------------

local function CoverLevel(cover)
	local button = cover.gameButton
	if button then
		cover:SetFrameLevel((button:GetFrameLevel() or 0) + 2)
	end
end

local function Cover_OnLeave()
	GameTooltip:Hide()
end

function Keys.Cover(button, opts)
	if not button then
		return nil
	end
	local cover = CreateFrame("Button", nil, button)
	cover.gameButton = button
	cover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	if opts.onClick then
		SetScript(cover, "OnClick", opts.onClick)
	end
	if opts.onEnter then
		SetScript(cover, "OnEnter", opts.onEnter)
		SetScript(cover, "OnLeave", Cover_OnLeave)
	end
	SetScript(cover, "OnShow", CoverLevel)
	-- (a game frame that lifts the button by its levels: the cover one over it again after each)
	;(Perf and Perf.hooksecurefunc or hooksecurefunc)(button, "SetFrameLevel", function()
		CoverLevel(cover)
	end)
	cover.Lay = function(self)
		self:ClearAllPoints()
		if opts.lay then
			opts.lay(self, button)
		else
			self:SetAllPoints(button)
		end
		CoverLevel(self)
	end
	cover:Lay()
	return cover
end
