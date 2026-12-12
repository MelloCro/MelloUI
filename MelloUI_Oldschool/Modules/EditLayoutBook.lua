--------------------------------------------------------------------------------
-- MelloUI Oldschool - Edit Layout's dock and right-click box in the Book's style (2.1.117; the user's picks "4. Edit
-- Layout dock: 1" and "4. Edit Layout box: 3" of
-- Workspace/BuildData/masters/gilded_chronicle/production/editlayout_chrome_concept_take1, the plan
-- docs/plans/buffs-book.md; the plates stay plain)
--
-- ChatGPT's paintings, used as made (ORDER ED1, cut by Tools/make_book_editlayout.py into Media/EditLayout:
-- ns.EditLayoutBookData), while Oldschool's painted look dresses MelloUI's settings windows (Kit:IsOn("config"), the
-- area the dock's and the box's controls already follow: the Book's buttons, sliders and fields):
--   * the dock: the dark stone bar in its brass rail, as tall as the dock -- its own two ends, a span of its even
--     middle repeated between them (the last one cut), the brass diamonds at the middle of its top and foot. The
--     dock's group dividers fade out (take 1 draws none; their room stays, so the groups still read as groups), and
--     its clamp rect reaches up by the top diamond: flush with the screen's top it stands down by that much, the
--     diamond whole (the brain, 2026-12-09: "1-1 similarity to the concept");
--   * the box: the dark stone panel in its brass frame with the corner leaves -- its own top and foot bands (the
--     leaves, the diamonds) and a run of its even rows repeated between them as it grows. The frame stands round the
--     box's rect by take 3's room (BOX_OUT: the concept's rows 20 units in from the frame's sides and over its foot,
--     the first one 38 under its top, clear of the leaves), so Edit Layout's rows keep their places; the box's clamp
--     and hit rects grow by as much while it draws (the frame kept on the screen, a click on it no click outside).
-- Today's surface stands down while it draws (the dock's round plate, the box's panel fill and its hairlines) and
-- shows again when the look goes. Edit Layout's controls, its plates and every place are Edit Layout's
-- (Core/EditLayout.lua hands each frame over once, as it is made: MelloUI.EditLayoutDress).
--
-- Nothing at login: Edit Layout makes the dock and the box at its first open; the textures are made then, laid again
-- when the frame's size changes or the look switches.
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local Kit = MelloUI and MelloUI.Kit
local DATA = ns.EditLayoutBookData
if not (Kit and DATA) then
	return
end

local Perf = MelloUI.Perf:Scope("Oldschool EditLayout")
local Num = MelloUI.Safe.Number
local OWNER = "Oldschool: Edit Layout's dock and box"
local FILE = "Interface\\AddOns\\MelloUI_Oldschool\\Media\\EditLayout\\" .. DATA.file
local AREA = "config"
local SW, SH = DATA.sheet[1], DATA.sheet[2]
local P = DATA.parts
-- the box's frame round its rect, units: its sides, top and foot (take 3 measured on the concept: its rows' labels
-- 20 units in from the frame, its first row 38 under the frame's top, its buttons 20 over its foot -- Edit Layout's
-- are 12, 6 and 10 in from the box's rect)
local BOX_OUT = { side = 8, top = 32, foot = 10 }

local ED = { data = DATA, recs = setmetatable({}, { __mode = "k" }), BOX_OUT = BOX_OUT }   -- [frame] = its record
Kit.BookEditLayout = ED

function ED.On()
	return Kit:IsOn(AREA) and true or false
end

-- a texture of the record's (made on need, kept)
local function Tex(rec, i)
	local t = rec.tex[i]
	if not t then
		t = rec.frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(FILE)
		rec.tex[i] = t
	end
	return t
end

-- the sheet's px x0, y0 .. x1, y1 on texture i, w x h units, its top left x, y units from `rel`'s top left
local function Put(rec, i, x0, y0, x1, y1, w, h, x, y, rel, sub)
	local t = Tex(rec, i)
	t:SetDrawLayer("BACKGROUND", sub or -8)
	t:SetTexCoord(x0 / SW, x1 / SW, y0 / SH, y1 / SH)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", rel or rec.frame, "TOPLEFT", x, y)
	t:SetSize(math.max(w, 0.01), math.max(h, 0.01))
	t:Show()
	return i + 1
end

-- the dock: its ends, its span again and again between them, the two diamonds
local function LayDock(rec, w, h)
	local p = P.dock
	local x0, y0, x1, y1, endL, endR = p[1], p[2], p[3], p[4], p[5], p[6]
	local k = h / (y1 - y0)
	local span = (x1 - x0) - endL - endR
	local i = 1
	i = Put(rec, i, x0, y0, x0 + endL, y1, endL * k, h, 0, 0)
	i = Put(rec, i, x1 - endR, y0, x1, y1, endR * k, h, w - endR * k, 0)
	local from, to = endL * k, w - endR * k
	local x = from
	while x < to - 0.01 do
		local len = math.min(span * k, to - x)
		i = Put(rec, i, x0 + endL, y0, x0 + endL + len / k, y1, len, h, x, 0)
		x = x + len
	end
	for _, name in ipairs({ "dock_top", "dock_foot" }) do
		local d = P[name]
		local dw, dh = (d[3] - d[1]) * k, (d[4] - d[2]) * k
		local top = name == "dock_top" and d[6] * k or -(h - d[6] * k)
		i = Put(rec, i, d[1], d[2], d[3], d[4], dw, dh, w / 2 + d[5] * k - dw / 2, top, nil, -7)
	end
	return i
end

-- the box: its top band, its run again and again, its foot band -- round the box's rect by BOX_OUT
local function LayBox(rec, w, h)
	local p = P.box
	local x0, y0, x1, y1, topPx, footPx, over, under = p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8]
	local ox, oy = -BOX_OUT.side, BOX_OUT.top
	w, h = w + 2 * BOX_OUT.side, h + BOX_OUT.top + BOX_OUT.foot
	local k = w / (x1 - x0)
	local run = (y1 - y0) - topPx - footPx
	local i = 1
	i = Put(rec, i, x0, y0, x1, y0 + topPx, w, topPx * k, ox, oy + over * k)
	i = Put(rec, i, x0, y1 - footPx, x1, y1, w, footPx * k, ox, oy - (h - (footPx - under) * k))
	local from, to = (topPx - over) * k, h - (footPx - under) * k
	local y = from
	while y < to - 0.01 do
		local len = math.min(run * k, to - y)
		i = Put(rec, i, x0, y0 + topPx, x1, y0 + topPx + len / k, w, len, ox, oy - y)
		y = y + len
	end
	return i
end

-- the box's clamp and hit rects round its frame while it draws (Edit Layout sets neither)
local function Reach(frame, on)
	local s, t, f = 0, 0, 0
	if on then
		s, t, f = BOX_OUT.side, BOX_OUT.top, BOX_OUT.foot
	end
	frame:SetClampRectInsets(-s, s, t, -f)
	frame:SetHitRectInsets(-s, -s, -t, -f)
end

-- the dock's clamp rect up by its top diamond (what stands past the dock's top, at the dock's height), 0 when off
function ED.DockRise(h)
	local d = P.dock_top
	return d[6] * h / (P.dock[4] - P.dock[2])
end

local function DockReach(frame, on, h)
	frame:SetClampRectInsets(0, 0, on and ED.DockRise(h) or 0, 0)
end

-- today's surface: the dock's round plate, the box's panel fill and hairlines
local function Surface(frame, kind)
	local list = {}
	if kind == "dock" then
		local plate = frame.plate
		if type(plate) == "table" then
			for _, s in ipairs({ plate.edgeShape, plate.fillShape }) do
				for _, t in ipairs(s and s.discs or {}) do
					list[#list + 1] = t
				end
				for _, t in ipairs(s and s.rects or {}) do
					list[#list + 1] = t
				end
			end
		end
	else
		list[#list + 1] = frame.panelFill
		for _, t in ipairs(frame.panelEdges or {}) do
			list[#list + 1] = t
		end
	end
	return list
end

function ED.Lay(frame)
	local rec = ED.recs[frame]
	if not rec then
		return
	end
	local on = ED.On()
	local w, h = Num(frame:GetWidth()), Num(frame:GetHeight())
	if not (w and h and w > 0 and h > 0) then
		on = false
	end
	local used = 1
	if on then
		used = (rec.kind == "dock" and LayDock or LayBox)(rec, w, h)
	end
	for i = used, #rec.tex do
		rec.tex[i]:Hide()
	end
	for _, t in ipairs(rec.surface) do
		t:SetShown(not on)
	end
	-- (the dock's dividers -- made after the dock is handed over, so read here; Edit Layout shows and places them at
	-- each layout, which ends in a size change: faded, they keep their room)
	local dividers = rec.kind == "dock" and rawget(frame, "dividers")
	if type(dividers) == "table" then
		for _, t in ipairs(dividers) do
			t:SetAlpha(on and 0 or 1)
		end
	end
	if rec.kind == "box" and rec.on ~= on then
		Reach(frame, on)
	elseif rec.kind == "dock" then
		DockReach(frame, on, h)
	end
	rec.on = on
end

function ED.Again()
	for frame in pairs(ED.recs) do
		ED.Lay(frame)
	end
end

local Resized = Perf.Shared("OnSizeChanged / OnShow on Edit Layout's dock and box (the Book's look)", function(frame)
	ED.Lay(frame)
end, "script")

-- Edit Layout hands the dock ("dock") and the box ("box") over as it makes them
function ED.Dress(kind, frame)
	if ED.recs[frame] then
		return
	end
	ED.recs[frame] = { frame = frame, kind = kind, tex = {}, surface = Surface(frame, kind), on = false }
	Perf.HookScript(frame, "OnSizeChanged", Resized)
	Perf.HookScript(frame, "OnShow", Resized)
	if not ED.heard then
		ED.heard = true
		MelloUI:On("look:" .. AREA, ED.Again, OWNER)
	end
	ED.Lay(frame)
end

MelloUI.EditLayoutDress = ED
