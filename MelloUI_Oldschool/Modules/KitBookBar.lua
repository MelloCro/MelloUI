--------------------------------------------------------------------------------
-- MelloUI Oldschool - the action bars in the Book's look, AS CHATGPT PAINTED THEM (2.1.117;
-- docs/plans/design-overhaul.md, the build order's action bars). The user, 2026-12-07: "And i want those concepts to
-- be like that in the game", and of the builds made from small pieces: "you keep insisting on Recreating the Artwork
-- Chat GPT Creates instead of just using the thing that he made for you".
--
-- The art is ChatGPT's own, ordered for the bars from the whole-screen concept and cut by Tools/make_book_bar.py
-- (Media/Bar, its numbers Media/BarBook.lua): nothing of it is drawn or coloured here.
--   The frame (Modules/KitBackdrop.lua's DrawBook lays it round a group's outline):
--     Kit.BookBar.Block(tex, which)        a corner whole: "tl" / "tr" / "bl" / "br" (its brass cap, the two rails'
--                                          first px, the stone's rounded corner), "itl" / "itr" / "ibl" / "ibr" an
--                                          inner corner (the rail's turn with its rivet; named by the empty quadrant)
--     Kit.BookBar.Run(side, len, k) -> n   a side between two blocks, len screen px at k screen px a file px: the
--                                          painted rail of that side ("top" / "bottom" / "left" / "right") in whole
--                                          stretches from rivet to rivet -- as many as the run holds at the painted
--                                          spacing, fitted to it; past the painted rail's end it runs back (turned
--                                          over: no seam). n pieces, each laid by
--     Kit.BookBar.Piece(tex, side, i) -> its screen px along the run
--     Kit.BookBar.Stone(tex, x0, y0, x1, y1, k)   the frame's stone from the screen's origin (y down), one copy after
--                                          the other turned over
--   A button's slot (the brass edge with its notched corners, its dark ground):
--     Kit:BookSlot(button, on, background) -> bool   on a skinned action button (its kit rim, Kit.repOf[button].object):
--                                          the painted slot stands in for the rim as a library border does (rim.
--                                          libraryBorder and rim.standIn, the rim at alpha 0: Kit.lua's Slot_Update
--                                          hands it the states, Button Border lays nothing on it meanwhile) -- the edge over the icon in the rim's layer, lit under the
--                                          pointer, pressed, and the checked painting while the game checks the
--                                          button; `background`: the group's Button Background -- "stone": the painted
--                                          ground under the icon too (the kit's stone in the empty slot stands down),
--                                          another value: the kit's own, as picked; the icon in the edge's opening
--                                          (rim.ownOpening, Kit:SlotPlaceIcon). Off: the rim as itself again.
--   The experience bar's trough (the dark trough in its brass rails, a brass point either end):
--     Kit.BookBar.NewTrough(host, layer, sub) -> g ; Kit.BookBar.LayTrough(g, rel[, ticks]) -> bool
--                                          round `rel` (the bar's own rect: the fill's) so the painting's OPENING
--                                          stands on it -- the rails above and below it, the points past its ends;
--                                          `ticks`: the painting with ten marks; false while rel has no height.
--                                          Kit.BookBar.ShowTrough(g, on)
--     Kit.BookBar.Fill() -> file, gain, colours   the fill painted for that trough, the neutral strip whole (its
--                                          light line, its dark edges, its rounded ends: the user, 2026-12-08, "how
--                                          it masks the edges, and gives the texture this 3d round shape, i want that
--                                          exact texture"): the file a status bar wears and how the game's colour
--                                          goes on it -- the Bar Textures module's look fill (M:SetLookFill)
-- Nothing at load but the tables.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local BH = Kit and Kit.BookHud
local DATA = ns.BarBookData
if not (BH and BH.On() and DATA) then
	return
end
local MEDIA = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\Bar\\"
local BB = { data = DATA, media = MEDIA }
Kit.BookBar = BB
local Secret = MelloUI.Safe.IsSecret
local F = DATA.frame
local FRAME, STONE = MEDIA .. "frame", MEDIA .. "stone"
local FW, FH = F.sheet[1], F.sheet[2]

-- (the slots and the experience bar's parts by BH.Whole; the frame's blocks too)
BH.AddSheet(MEDIA .. "parts", DATA.parts.sheet[1], DATA.parts.sheet[2], DATA.parts.boxes)
BH.AddSheet(FRAME, FW, FH, F.parts)

--------------------------------------------------------------------------------
-- The frame
--------------------------------------------------------------------------------
function BB.Block(tex, which)
	BH.Whole(tex, "bf_" .. which)
end

function BB.Stone(tex, x0, y0, x1, y1, k)
	local w, h = F.stone[1] * k, F.stone[2] * k
	tex:SetTexture(STONE, "MIRROR", "MIRROR")
	tex:SetTexCoord(x0 / w, x1 / w, y0 / h, y1 / h)
end

local AXIS = { top = "across", bottom = "across", left = "down", right = "down" }
-- a run's pieces: [3i - 2], [3i - 1] = the strip's px it shows, from .. to (from past to: turned over), [3i] = its
-- screen px along the run
local PLAN = {}
local SHORT = 0.75   -- a run under this share of a rivet's stretch: a window of the rail as painted, not a stretch sized

function BB.Run(side, len, k)
	local axis = AXIS[side]
	local cuts, rivets = F.cuts[axis], F.rivets[axis]
	local n = #cuts - 1
	local whole = cuts[n + 1]
	local want = len / k   -- (file px at the painted size)
	if want <= 0 then
		return 0
	end
	if want < cuts[2] * SHORT then
		-- too short for a rivet's whole stretch: the rail as painted, unsized -- round a rivet where one has room with
		-- air either side, between two rivets else
		local mid = want >= 12 and (rivets[2] or rivets[1]) or cuts[2]
		local a = math.max(0, math.min(whole - want, mid - want / 2))
		PLAN[1], PLAN[2], PLAN[3] = a, a + want, len
		return 1
	end
	-- as many stretches as the run holds at the painted spacing: along the strip, then back, and so on
	local count = math.max(1, math.floor(want * n / whole + 0.5))
	local passes, rest = math.floor(count / n), count % n
	local px = passes * whole
	if rest > 0 then
		px = px + ((passes % 2 == 0) and cuts[rest + 1] or (whole - cuts[n - rest + 1]))
	end
	local fit = len / px
	local i = 0
	for p = 0, passes - 1 do
		i = i + 1
		if p % 2 == 0 then
			PLAN[3 * i - 2], PLAN[3 * i - 1] = 0, whole
		else
			PLAN[3 * i - 2], PLAN[3 * i - 1] = whole, 0
		end
		PLAN[3 * i] = whole * fit
	end
	if rest > 0 then
		i = i + 1
		if passes % 2 == 0 then
			PLAN[3 * i - 2], PLAN[3 * i - 1] = 0, cuts[rest + 1]
			PLAN[3 * i] = cuts[rest + 1] * fit
		else
			PLAN[3 * i - 2], PLAN[3 * i - 1] = whole, cuts[n - rest + 1]
			PLAN[3 * i] = (whole - cuts[n - rest + 1]) * fit
		end
	end
	return i
end

function BB.Piece(tex, side, i)
	local p = F.parts["bf_" .. side]
	local a, b = PLAN[3 * i - 2], PLAN[3 * i - 1]
	tex:SetTexture(FRAME)
	if AXIS[side] == "across" then
		tex:SetTexCoord((p[1] + a) / FW, (p[1] + b) / FW, p[2] / FH, p[4] / FH)
	else
		tex:SetTexCoord(p[1] / FW, p[3] / FW, (p[2] + a) / FH, (p[2] + b) / FH)
	end
	return PLAN[3 * i]
end

--------------------------------------------------------------------------------
-- The experience bar's trough
--------------------------------------------------------------------------------
do
	local X = DATA.xp
	local Number = MelloUI.Safe.Number

	function BB.NewTrough(host, layer, sub)
		return BH.NewThree(host, layer, sub)
	end

	function BB.LayTrough(g, rel, ticks)
		local h = Number(rel:GetHeight()) or 0
		if h <= 0 then
			return false
		end
		-- (the opening's shares are of the trough's height: l, t, r, b)
		local high = h / (1 - X.open[2] - X.open[4])
		BH.LayThree(g, ticks and "bxp_ticks" or "bxp_trough", rel, high, X.open[1] * high, (X.open[2] - X.open[4]) * high / 2)
		return true
	end

	function BB.ShowTrough(g, on)
		BH.ShowThree(g, on)
	end

	local FILL = X.fill and (MEDIA .. "fill") or nil
	local COLOURS = X.fill and X.fill.tint and { experience = X.fill.tint } or nil

	function BB.Fill()
		return FILL, X.fill and X.fill.gain, COLOURS
	end
end

--------------------------------------------------------------------------------
-- A button's slot
--------------------------------------------------------------------------------
do
	local Perf = MelloUI.Perf:Scope("KitBookBar")
	local slots = setmetatable({}, { __mode = "k" })   -- [rim] = its slot
	local S = DATA.slot
	-- the icon's rect in the slot's square: the edge's opening, reaching a little under its inner bevel (shares of the
	-- square: l, t, r, b)
	local UNDER = 0.012
	local OPENING = { S.opening[1] - UNDER, S.opening[2] - UNDER, S.opening[3] - UNDER, S.opening[4] - UNDER }
	-- the game's icons carry a dark border of their own; the concept's stand in the slot edge to edge: that share of
	-- the picture trimmed a side while the slot is on (the game never sets an action icon's coordinates itself)
	local TRIM = 0.07
	-- (the user, 2026-12-08: "the action bar cooldown swipe ... it looks awfull") the button's cooldowns swipe the
	-- slot's face alone, in its shape: the cooldown on the icon's own rect, Media/Bar/swipe.tga's part of the slot's
	-- square that the icon covers (its texture range: OPENING, the icon's), white on the edge's opening with its notched
	-- corners, nothing on the brass. The template's swipe is a square 3 px inside the icon: the icon's own rim stayed
	-- bright round it (and Cooldown Text sizes its number by the cooldown's width: the face's now). GAME:
	-- ActionButtonTemplate.xml's own swipe colours and inset, put back when the slot goes; a colour written again after
	-- the texture (SetSwipeTexture leaves the swipe white), after which Cooldown Text's darkness follows as it follows
	-- the game's own writes. Laid once a switch, never in a fight (Kit:WhenOutOfCombat)
	local SWIPE, SOLID = MEDIA .. "swipe", "Interface\\Buttons\\WHITE8X8"
	local GAME = { cooldown = { 0, 0, 0, 0.64 }, lossOfControlCooldown = { 0.17, 0, 0, 0.64 }, inset = 3 }
	local FACE = { low = { x = OPENING[1], y = OPENING[2] }, high = { x = 1 - OPENING[3], y = 1 - OPENING[4] } }
	local WHOLE = { low = { x = 0, y = 0 }, high = { x = 1, y = 1 } }
	local Slot = {}
	Slot.__index = Slot
	-- (ActionButtons.lua's Light While Pressed stands down on a slot that paints its own pressed state)
	Slot.paintsPress = true

	local function Sweeps(s)
		local on = s.on and true or false
		if s.swept == on then
			return
		end
		if InCombatLockdown() then
			Kit:WhenOutOfCombat(function()
				Sweeps(s)
			end, s)
			return
		end
		s.swept = on
		local b = s.button
		for _, key in ipairs({ "cooldown", "lossOfControlCooldown" }) do
			local cd, c = b[key], GAME[key]
			if type(cd) == "table" and cd.SetSwipeTexture and cd.SetSwipeColor then
				cd:ClearAllPoints()
				local icon = type(b.icon) == "table" and b.icon or nil
				local range = cd.SetTexCoordRange
				if on and icon and range then
					cd:SetAllPoints(icon)
					cd:SetSwipeTexture(SWIPE)
					range(cd, FACE.low, FACE.high)
				elseif on then
					cd:SetAllPoints(s.rim)   -- (no texture range: the slot's square, the mask whole)
					cd:SetSwipeTexture(SWIPE)
				else
					if icon then
						cd:SetPoint("TOPLEFT", icon, "TOPLEFT", GAME.inset, -GAME.inset)
						cd:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -GAME.inset, GAME.inset)
					else
						cd:SetAllPoints(b)
					end
					cd:SetSwipeTexture(SOLID)
					if range then
						range(cd, WHOLE.low, WHOLE.high)
					end
				end
				cd:SetSwipeColor(c[1], c[2], c[3], c[4])
			end
		end
	end

	function Slot:SetShown(on)
		self.shown = on and true or false
		self.edge:SetShown(self.shown)
		self.ground:SetShown(self.shown and self.grounded or false)
	end

	-- (Kit.lua's Slot_Update: the rim's states, its checked flag read just before -- rim.lastChecked)
	function Slot:SetLit(hover, pressed, disabled)
		local state = pressed and "pressed" or self.rim.lastChecked and "checked" or hover and "lit" or "edge"
		if state ~= self.state then
			self.state = state
			BH.Whole(self.edge, "bslot_" .. state)
		end
		local grey = disabled and true or false
		self.edge:SetDesaturated(grey)
		self.ground:SetDesaturated(grey)
	end

	local Follow = Perf.Shared("Show / Hide on a rim the Book's slot stands in for", function(rim)
		local s = slots[rim]
		if s and rim.libraryBorder == s then
			s:SetShown(rim:IsShown())
		end
	end)

	local function Take(rim, s)
		local was = rim.libraryBorder
		if was and was ~= s and was.SetShown then
			was:SetShown(false)
		end
		rim.libraryBorder = s
		rim.standIn = s          -- (Kit:ButtonLibraryBorder lays no border of Button Border's on it meanwhile)
		rim.ownOpening = OPENING
		rim:SetAlpha(0)
		s.state = nil
		s:SetShown(rim:IsShown())
		s:SetLit(rim.hover, rim.pressed, rim.lastDisabled)
		if rim.icon then
			rim.icon:SetTexCoord(TRIM, 1 - TRIM, TRIM, 1 - TRIM)
			if rim:IsShown() then
				Kit:SlotPlaceIcon(rim)
			end
		end
	end

	-- the kit's stone in the empty slot: out while the painted ground is there; after, as Button Background has it
	local function Stone(s, background)
		local stone = Kit.slotStoneOf and Kit.slotStoneOf[s.button]
		local tex = stone and stone.tex
		if not tex then
			return
		end
		if s.grounded then
			s.stoneOut = true
			tex:SetAlpha(0)
		elseif s.stoneOut then
			s.stoneOut = nil
			Kit:SetButtonBackground(s.button, background or "stone")
		end
	end

	function Kit:BookSlot(button, on, background)
		local rep = button and Kit.repOf and Kit.repOf[button]
		local rim = type(rep) == "table" and rep.object
		if type(rim) ~= "table" or not rim.base then
			return false
		end
		local s = slots[rim]
		if on then
			if not s then
				local owner = rim.owner or button
				local layer, sub = "ARTWORK", 2
				local ok, l, sl = pcall(rim.GetDrawLayer, rim)
				if ok and not Secret(l) and type(l) == "string" then
					layer, sub = l, (not Secret(sl) and tonumber(sl)) or 0
				end
				s = setmetatable({ rim = rim, button = button }, Slot)
				-- (the ground under the icon -- an action button's is BACKGROUND 0 --, the edge where the rim stood)
				s.ground = owner:CreateTexture(nil, "BACKGROUND", nil, -2)
				s.ground:SetAllPoints(rim)
				BH.Whole(s.ground, "bslot_empty")
				s.ground:Hide()
				s.edge = owner:CreateTexture(nil, layer, nil, sub)
				s.edge:SetAllPoints(rim)
				s.edge:Hide()
				slots[rim] = s
				Perf.hooksecurefunc(rim, "Show", Follow)
				Perf.hooksecurefunc(rim, "Hide", Follow)
				Perf.hooksecurefunc(rim, "SetShown", Follow)
				if Kit.RegisterTexture then
					Kit:RegisterTexture(s.ground)   -- (Dark Mode's shade)
					Kit:RegisterTexture(s.edge)
				end
			end
			s.on = true
			s.grounded = background == "stone"
			if rim.libraryBorder ~= s then
				Take(rim, s)
			else
				s:SetShown(rim:IsShown())
			end
			Stone(s, background)
			Sweeps(s)
		elseif s and s.on then
			s.on = false
			s.grounded = false
			s:SetShown(false)
			Stone(s, background)
			Sweeps(s)
			if rim.standIn == s then
				rim.standIn = nil
			end
			if rim.libraryBorder == s then
				rim.libraryBorder = nil
				rim.ownOpening = nil
				rim:SetAlpha(1)
				if rim.icon then
					rim.icon:SetTexCoord(0, 1, 0, 1)
					if rim:IsShown() then
						Kit:SlotPlaceIcon(rim)
					end
				end
				-- (the look Button Border names, if a library style: laid on the rim again)
				if Kit.SetButtonBorder and Kit.BorderValue then
					Kit:SetButtonBorder(button, Kit:BorderValue("button"))
				end
			end
		end
		return true
	end
end
