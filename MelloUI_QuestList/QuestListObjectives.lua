--------------------------------------------------------------------------------
-- MelloUI - Quest List: objective marks (0.19.5)
--
-- Where the quests in your log are done, on the zone map (the user,
-- 2026-10-06, of Questie and Carbonite: each objective's places shown; their
-- pick: C's behaviour with D's marks of BuildData/output/objective_marks_
-- sketch). For each quest in the log that is not complete, each objective not
-- done yet that has places on the open zone map (MelloUI.QuestObjectives, the
-- Companion's data: asked for with the map's first refresh that has a quest
-- to show, as Route asks for it when it routes):
--   its area   (1.2.0; the user's look A of BuildData/output/animation_
--              previews/map_marks.html, "the custom area circles on the map
--              needs a big rework") the shape of its places, MelloUI.
--              QuestAreas': a lone place a circle, places near each other
--              one smooth area, a gold edge with its glow inside; drawn on
--              the map's canvas (it pans and zooms with it), the edge one
--              size on the screen (O.Zoom); objectives with the same places
--              (Gold Dust and Large Candle: the same kobolds) one area, their
--              marks side by side. Shown at every zoom (the convex outline
--              and a faint ring a place, zoomed out only, until then)
--   its spots  zoomed in (the map's zoom past ZOOMED), a dot per place in the
--              area: the bead of MelloUI's icon set, DOT_PX on the screen at
--              every zoom (O.Zoom, on the map's zoom: its zoom percent and
--              canvas scale, read only)
--   its mark   one mark per area (each loop of its edge: the middle of its
--              places), the Quest List's marks, kind "objective": one size on
--              the screen at every zoom; the objective's kind (MelloUI's icon
--              set: the skull, the bag's pin, the gauntlet's, the compass's)
--              with its progress under it ("4/8"), moved clear of the giver
--              marks and of each other; hover: the quest, the objective and
--              its progress, what drops it and how often; click: a waypoint
--              there (Route's)
-- A done objective shows nothing; a done quest only its hand-in "?" (the
-- giver marks). Laid with the giver marks on the map's refresh and on the
-- log's changes while the map shows; nothing per frame, nothing at login.
-- The motion (1.2.0, the same sketch, "all eight"; MelloUI.QuestAreas, one
-- engine: one-shot, Reduce Motion the end at once):
--   new        an area never drawn before this session (the first open, a
--              quest taken) is drawn round from its mark and its marks pop
--              in, the nearest to you first (POP_STEP a map width, POP_MAX)
--   hover      a mark lifts, its area stays lit and the others step back
--   progress   (a lay while the map stayed open on this zone: the game's
--              refresh on the log's change, or ours) an objective's count
--              up: its marks swell with a ring of light, the count rises into
--              place, its area swells once
--   done       (the same) an objective gone while its quest stays: a tick is
--              drawn on each of its marks, which then shrink away (marks of
--              the lay before, O.ghosts); its area drawn back into them
-- The minimap (step 2, below): the same marks near you, drawn in Route's
-- minimap layer (Route.WantMinimap: one minimap system).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = (ns and ns.MelloUI) or _G.MelloUI
local QL = ns.QuestList
local Finite = MelloUI.Safe.Finite
local Secret = MelloUI.Safe.IsSecret

local O = { dots = {}, ndots = 0, zoomedIn = nil, asked = false, painter = nil, scale = nil, groups = {},
	seen = {}, counts = {}, last = {}, now = {}, lastMap = nil, hidden = true, ghosts = {}, areaOf = {}, joinOf = {} }
QL.Objectives = O

local DOT_PX = 12               -- a place's dot on the screen (10 until the bead, 0.25.0)
-- (0.25.0, the user's pick) a place's dot: the bead of MelloUI's icon set, white and grey in its dark outline (the
-- white takes the tint); the flat MapDot until then
local MAP_DOT = MelloUI.Widgets.IconPath("map_dot")
local ZOOMED = 0.5              -- the map's zoom percent from which the places show as dots
local NEAR = 0.024              -- map units: a mark closer than this to another is moved
local SEG_PX = 5                -- (1.2.0) the areas' edge in stretches about this long on the screen (its points taken
                                -- every so many: MelloUI.QuestAreas' STEP yards apart)
local SIDE_PX = 15              -- marks of objectives sharing an area: this far either side of its middle
local MARK = 20                 -- a mark's icon (O.Dress)
local POP_STEP, POP_MAX = 0.5, 0.45   -- s a map width from you before a new mark pops, at most
local DIM = 0.35                -- the other areas' alpha while a mark is hovered (their marks: DIM_MARK)
local DIM_MARK = 0.55
-- (0.25.0, the user's picks: MelloUI's icon set) a mark by the data's kind: kill the standalone skull (with its soft
-- shade), use the gauntlet's pin, collect the bag's pin, explore the compass's pin (the widget glyphs sword, cog,
-- bag and flag on a dark disc in a gold ring until then)
local OBJ_ICON = { [1] = "kill", [2] = "obj_use", [3] = "pin_collect", [4] = "obj_explore" }

-- (2.1.68, Focused Quest Only; Lively on Discord: "a way to focus on a single quest area on the map at a time like in
-- the base version ... so my map isn't loaded with all my quests at a single time") the one quest to mark, or nil for
-- every quest. The game's own map draws the area of the quest it super-tracks alone (Blizzard_SharedMapDataProviders/
-- QuestBlobDataProvider.lua: the quest whose page its quest log shows, else C_SuperTrack's); here the quest followed
-- (MelloUI.QuestActs.Followed: the game's super-track, as the Quest Tracker lights its mark and Route follows it, or
-- Route's own pin for the quest while that holds the game's tracking), while it is in the log. The one reader for
-- every place the marks are drawn: the game's zone map and the minimap (LogQuests below), MelloUI's map
-- (MapObjectives' LogQuests); with the switch off or no quest followed, nil: every quest as before
function O.Focus()
	local M = QL.M
	if not (M.db and M.db.objectiveFocusedOnly) then
		return nil
	end
	local Acts = rawget(MelloUI, "QuestActs")
	if not (Acts and Acts.Followed) then
		return nil
	end
	local ok, id = pcall(Acts.Followed)
	id = ok and Finite(id) or nil
	if not (id and id > 0 and C_QuestLog and C_QuestLog.GetLogIndexForQuestID) then
		return nil
	end
	local okL, index = pcall(C_QuestLog.GetLogIndexForQuestID, id)
	return (okL and Finite(index)) and id or nil
end

-- The quests in the log to show: not complete, and (Only The Tracked Quests)
-- watched -- or (Focused Quest Only, O.Focus) the one followed; their ids in a
-- list made once and reused
local quests = {}
-- (2.1.74, `ready`: the ones ready to turn in instead -- the game's turn-in point of a quest Questie has no places for)
local function LogQuests(trackedOnly, ready)
	wipe(quests)
	ready = ready and true or false
	if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then
		return quests
	end
	local focus = O.Focus()
	local okN, n = pcall(C_QuestLog.GetNumQuestLogEntries)
	n = okN and QL.Plain(n) or 0
	for i = 1, type(n) == "number" and n or 0 do
		local ok, info = pcall(C_QuestLog.GetInfo, i)
		if ok and type(info) == "table" and not QL.Plain(info.isHeader) and not QL.Plain(info.isHidden) then
			local id = QL.Plain(info.questID)
			if type(id) == "number" and id > 0 and (QL.IsReadyForTurnIn(id) and true or false) == ready then
				local watched = true
				if focus then
					watched = id == focus
				elseif trackedOnly and C_QuestLog.GetQuestWatchType then
					local okW, watch = pcall(C_QuestLog.GetQuestWatchType, id)
					watched = okW and not Secret(watch) and watch ~= nil
				end
				if watched then
					quests[#quests + 1] = id
				end
			end
		end
	end
	return quests
end

-- (2.1.52, stage 2) the objectives' places are Questie's (Core/QuestSource.lua), and these marks -- on the game's map
-- and the minimap -- are laid only in MelloUI's look: with Questie's switch off Questie's own icons show, without
-- Questie there are no quests at all
-- (a world without the quest source -- a test's: the places are whatever MelloUI.QuestObjectives hands out)
-- (2.1.77; the user: "i want people without questie to have those visible since the game itself shows them") the
-- minimap's areas and points as MelloUI's map has them: also without Questie at all, the game's own (QS.Marks).
-- (2.1.78) the game's own world map too (O.Add): its blue areas are held off there with Hide The Game's Quest Areas
-- (O.GameMarks), so without Questie it showed nothing at all
local function MarksReady()
	local QS = MelloUI.QuestSource
	if QS == nil then
		return true
	end
	if QS.Marks then
		return QS.Marks()
	end
	return QS.Look()   -- (a quest source without Marks: the suite's 2.1.51 copy)
end

-- (1.2.0) world yards to a map's 0..1: the client's own answer at three points by a place (one ask a point
-- otherwise; the edge's points lie off the map at its borders, where the zone map's own check refuses them), kept by
-- map and continent: { x0, y0, dx/dwx, dy/dwx, dx/dwy, dy/dwy }, or false
local affine = {}
local function Affine(mapID, cont, wx, wy)
	local key = mapID .. ":" .. cont
	local a = affine[key]
	if a ~= nil then
		return a
	end
	a = false
	if C_Map.GetMapPosFromWorldPos and CreateVector2D then
		local function At(x, y)
			local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, cont, CreateVector2D(x, y), mapID)
			if not ok then
				return nil
			end
			local mx, my = QL.VectorXY(pos)
			return Finite(mx), Finite(my)
		end
		local x0, y0 = At(wx, wy)
		local x1, y1 = At(wx + 50, wy)
		local x2, y2 = At(wx, wy + 50)
		if x0 and y0 and x1 and y1 and x2 and y2 then
			a = { x0 - wx * (x1 - x0) / 50 - wy * (x2 - x0) / 50, y0 - wx * (y1 - y0) / 50 - wy * (y2 - y0) / 50,
				(x1 - x0) / 50, (y1 - y0) / 50, (x2 - x0) / 50, (y2 - y0) / 50 }
			if a[3] == 0 and a[5] == 0 then
				a = false
			end
		end
	end
	-- (no answer at a place: asked again at the next one)
	if a then
		affine[key] = a
	end
	return a
end

local function MapXY(a, wx, wy)
	return a[1] + a[3] * wx + a[5] * wy, a[2] + a[4] * wx + a[6] * wy
end

-- The areas' layer: one frame on the canvas (it pans and zooms with it; no
-- frames for the navigation to walk), just above the map's own art and
-- under its pins, as Route's trail (Route.LayerAboveArt: one rule for both).
-- On the canvas itself the map's tiles, frames of their own, drew over the
-- areas (0.19.5, the user's first look).
function O.Layer(canvas)
	local f = O.layer
	if not f then
		f = CreateFrame("Frame", nil, canvas)
		f:SetAllPoints(canvas)
		f:EnableMouse(false)
		O.layer = f
	end
	local R = MelloUI.Route
	if R and R.LayerAboveArt then
		R.LayerAboveArt(f, canvas)
	end
	return f
end

-- the map's pins cleared: the dots, the areas out of sight (kept for the next lay: what is gone is seen then)
function O.Clear()
	for i = 1, O.ndots do
		O.dots[i]:Hide()
	end
	O.ndots, O.zoomedIn = 0, nil
	if O.painter then
		O.painter:Hide()
	end
end

-- a place's dot: the palette's pale gold (its text) in the texture's black
-- ring (the user, 2026-10-06: "colored dots with black outline"; one piece,
-- crisp at its size: two round masks stacked came out blurred), on the layer
-- at the place (sized and shown by O.Zoom)
local function Dot(layer, W, H, x, y, fill)
	local n = O.ndots + 1
	O.ndots = n
	local dot = O.dots[n]
	if not dot then
		dot = layer:CreateTexture(nil, "ARTWORK", nil, 1)
		MelloUI.Icons.Set(dot, MAP_DOT)   -- (2026-10-21: the copy for its size, fitted as O.Zoom sizes it)
		O.dots[n] = dot
	end
	dot:SetVertexColor(fill[1], fill[2], fill[3], 1)
	dot:ClearAllPoints()
	dot:SetPoint("CENTER", layer, "TOPLEFT", x * W, -y * H)
end

-- The map's zoom: zoomed in the dots, DOT_PX on the screen (the canvas's
-- units: DOT_PX / its scale, as Route's trail); the areas one size on the
-- screen (MelloUI.QuestAreas' painter:Scale) and their edge in stretches of
-- about SEG_PX (both written when the zoom moved by a tenth: a zoom's
-- steps); the dots' shown state written only when it changes, their size at
-- every step
function O.Zoom(map)
	if not map then
		return
	end
	local okZ, z = pcall(map.GetCanvasZoomPercent, map)
	local okS, s = pcall(map.GetCanvasScale, map)
	z, s = okZ and Finite(z) or nil, okS and Finite(s) or nil
	local zoomedIn = (z and z >= ZOOMED) and true or false
	if zoomedIn ~= O.zoomedIn then
		O.zoomedIn = zoomedIn
		for i = 1, O.ndots do
			O.dots[i]:SetShown(zoomedIn)
		end
	end
	if s and s > 0 then
		if zoomedIn then
			local size = DOT_PX / s
			for i = 1, O.ndots do
				O.dots[i]:SetSize(size, size)
				MelloUI.Icons.Fit(O.dots[i], size)
			end
		end
		if O.painter and not (O.scale and math.abs(s - O.scale) < O.scale * 0.1) then
			O.scale = s
			O.painter:Scale(1 / s)
			for _, g in ipairs(O.groups) do
				local stride = O.Stride(g, s)
				if stride ~= g.stride then
					g.stride = stride
					O.painter:Area(g.key, g.shape, g.project, stride, nil, nil, nil, g.role)
				end
			end
		end
	end
end

-- an area's edge points taken every `stride`th: a stretch about SEG_PX on the screen at the canvas's scale `s`
function O.Stride(g, s)
	local px = (g.perStep or 0) * (s or 1)
	return px > 0 and math.max(1, math.ceil(SEG_PX / px)) or 1
end

-- a mark's spot moved clear of the marks laid so far (givers first): down,
-- right, up, left in turn, a little further each round
local placed = {}
local function Clear(x, y)
	local function Free(px, py)
		for _, m in ipairs(placed) do
			local dx, dy = px - m[1], py - m[2]
			if dx * dx + dy * dy < NEAR * NEAR then
				return false
			end
		end
		return true
	end
	if Free(x, y) then
		return x, y
	end
	for round = 1, 4 do
		local d = NEAR * round
		for _, o in ipairs({ { 0, d }, { d, 0 }, { 0, -d }, { -d, 0 } }) do
			if Free(x + o[1], y + o[2]) then
				return x + o[1], y + o[2]
			end
		end
	end
	return x, y
end

-- Each open objective of a quest with places: fn(index, entry, line) -- an
-- objective done shows nothing; one no line names shows only when no line
-- named any (another language: every place rather than none) or when it is
-- an area to explore (the zone map's marks and the minimap's alike)
local function EachOpen(questID, fn)
	local QO = MelloUI.QuestObjectives
	local data = QO.Of(questID)
	if not data then
		return
	end
	local lines = QO.Lines(questID)
	local itemLine = QO.ItemLine(data, lines)
	local anyMatched = false
	for _, entry in ipairs(data) do
		if QO.Match(entry, lines, itemLine) then
			anyMatched = true
			break
		end
	end
	for index, entry in ipairs(data) do
		local t = QO.Match(entry, lines, itemLine)
		local open = (t and not t[2]) or (not t and (entry[1] == 4 or not anyMatched))
		if open and #entry > 4 then
			fn(index, entry, t)
		end
	end
end

-- the player's place on the map (0..1), or nil: the new marks' pop goes out from it
local function Me(mapID)
	if not (C_Map.GetPlayerMapPosition) then
		return nil
	end
	local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
	if not ok then
		return nil
	end
	local x, y = QL.VectorXY(pos)
	return Finite(x), Finite(y)
end

-- The objective marks of the zone map shown (QL.Provider:LayPins, after the
-- givers: their marks are in Marks.list already)
function O.Add(map, mapID)
	O.Clear()
	local painter = O.painter
	-- (a lay while this map stayed open: the game's own refresh on the log's change, or ours: what changed moves)
	local live = not O.hidden and O.lastMap == mapID
	O.hidden = false
	O.last, O.now = O.now, O.last
	wipe(O.now)
	wipe(O.areaOf)
	wipe(O.joinOf)
	local list = LogQuests(QL.M.db.objectiveTrackedOnly)
	local canvas = map:GetCanvas()
	local W, H = QL.Plain(canvas:GetWidth()), QL.Plain(canvas:GetHeight())
	if #list == 0 or not MarksReady() or not (Finite(W) and Finite(H) and W > 0 and H > 0) then
		if painter then
			painter:Begin()
			O.Gone(map, mapID, live)
		end
		O.lastMap = mapID
		return
	end
	local layer = O.Layer(canvas)   -- (the areas drawn on their layer, the same size as the canvas)
	if not painter then
		painter = MelloUI.QuestAreas.Painter(layer, "BORDER")
		O.painter = painter
	end
	painter:Begin()
	local QA = MelloUI.QuestAreas
	local palette = MelloUI.Look.Palette()
	wipe(placed)
	for _, m in ipairs(QL.MarkList()) do
		if m.x and m.y then
			placed[#placed + 1] = { m.x, m.y }
		end
	end
	-- the open objectives by their shape: one area a shape, its objectives' marks side by side
	local byShape, order = {}, {}
	for _, questID in ipairs(list) do
		EachOpen(questID, function(index, entry, t)
			local xs, ys, key = QA.Places(entry)
			local a = #xs > 0 and Affine(mapID, entry[4], xs[1], ys[1])
			local shape = a and QA.Ask(key, xs, ys)   -- (2.1.50: built across frames when big; laid again when ready)
			if shape then
				local g = byShape[shape]
				if not g then
					g = QA.Keep({ key = key, shape = shape, a = a, objs = {} }, xs, ys, entry[4])
					byShape[shape] = g
					order[#order + 1] = g
					-- the places' dots (zoomed in), those on the map
					for i = 1, #xs do
						local x, y = MapXY(a, xs[i], ys[i])
						if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
							Dot(layer, W, H, x, y, palette.text)
						end
					end
				end
				g.objs[#g.objs + 1] = { questID, index, entry, t }
			end
		end)
	end
	-- (the edge's 10-yard points taken every `stride`th: a stretch about SEG_PX on the screen)
	local step, perStep = QA.T.STEP, nil
	local okS, scale = pcall(map.GetCanvasScale, map)
	scale = okS and Finite(scale) or 1
	wipe(O.groups)
	local meX, meY = Me(mapID)
	-- (2.1.43, the user's pick B) the areas that touch: one outline at rest, each objective's own area while one of its
	-- marks is hovered (QA.Join, QA.Lit: as on MelloUI's map)
	local joins = QA.Join(order)
	local function Lay(g)
		local a = g.a
		if not perStep then
			local x1 = MapXY(a, 0, 0)
			local x2 = MapXY(a, step, 0)
			local x3 = MapXY(a, 0, step)
			perStep = math.max(math.abs(x2 - x1), math.abs(x3 - x1)) * W   -- canvas units a STEP
		end
		g.perStep = perStep
		g.project = function(x, y)
			local mx, my = MapXY(a, x, y)
			return mx * W, -my * H
		end
		g.stride = O.Stride(g, scale)
		O.groups[#O.groups + 1] = g
		local area = painter:Area(g.key, g.shape, g.project, g.stride, nil, nil, nil, g.role)
		area.role = g.role
		QA.Rest(area, nil, DIM)
		return area
	end
	for _, j in ipairs(joins) do
		j.a = j.members[1].a
		local area = Lay(j)
		O.areaOf[j.key] = area
		local fresh = not O.seen[j.key]
		O.seen[j.key] = true
		if fresh then
			QA.TraceIn(area, QA.T.TRACE, 0)
		end
		for _, g in ipairs(j.members) do
			O.joinOf[g.key] = j.key
		end
	end
	for _, g in ipairs(order) do
		local a = g.a
		local area = Lay(g)
		local fresh = not O.seen[g.key]
		O.seen[g.key] = true
		local delay = 0
		-- each objective's count: up since the lay before (a live one) -- its marks' moment, once an objective
		local bumps = {}
		for j, o in ipairs(g.objs) do
			local id, t = o[1] * 100 + o[2], o[4]
			local have, before = t and t[7], O.counts[o[1] * 100 + o[2]]
			O.counts[id] = have
			bumps[j] = (live and have and before and have > before) and before or false
		end
		for _, m in ipairs(g.shape.marks) do
			local mx, my = MapXY(a, m[1], m[2])
			if mx >= 0 and mx <= 1 and my >= 0 and my <= 1 then
				mx, my = Clear(mx, my)
				placed[#placed + 1] = { mx, my }
				local d = meX and math.sqrt((mx - meX) ^ 2 + (my - meY) ^ 2) or 0
				local pop = fresh and math.min(POP_MAX, d * POP_STEP) or nil
				if pop and (delay == 0 or pop < delay) then
					delay = pop
				end
				for j, o in ipairs(g.objs) do
					local questID, index, entry, t = o[1], o[2], o[3], o[4]
					local id = questID * 100 + index
					local data = { x = mx, y = my, questID = questID, index = index, kind = entry[1], name = entry[2],
						line = t, mapID = mapID, area = g.key, dx = (j - (#g.objs + 1) / 2) * 2 * SIDE_PX, pop = pop,
						bump = bumps[j] or nil }
					QL.Marks.Add("objective", data)
					local seen = O.now[id]
					if not seen then
						seen = { area = g.key, quest = questID }
						O.now[id] = seen
					end
					seen[#seen + 1] = data
				end
			end
		end
		O.areaOf[g.key] = area
		if fresh then
			QA.TraceIn(area, QA.T.TRACE, delay)
		end
	end
	-- the progress: an area whose count went up swells once
	for _, seen in pairs(O.now) do
		local d = seen[1]
		local area = d and d.bump and O.areaOf[O.joinOf[seen.area] or seen.area]   -- (a joined one's: its outline)
		if area then
			QA.Swell(area)
		end
	end
	O.Gone(map, mapID, live)
	O.lastMap = mapID
	O.Zoom(map)   -- (the dots shown or not, the edge's width, as the map is zoomed now)
end

-- The objectives gone since the lay before (a live lay only: the log changed while this map showed): each mark of a
-- done one gets its tick and shrinks away on a ghost (the marks are laid again from scratch), its area drawn back
-- into it while no objective keeps it; then the areas no lay drew go
function O.Gone(map, mapID, live)
	local painter = O.painter
	local QA = MelloUI.QuestAreas
	if live then
		local n = 0
		for id, was in pairs(O.last) do
			if not O.now[id] then
				local stays = C_QuestLog.IsOnQuest and select(2, pcall(C_QuestLog.IsOnQuest, was.quest))
				for _, d in ipairs(was) do
					if stays == true then
						n = n + 1
						O.Ghost(map, n, d)
					end
				end
				local area = painter.areas[was.area]
				if area and area.gen ~= painter.gen and not area.hold then
					area.hold = true
					area.frame:Show()
					QA.TraceOut(area, QA.T.GONE, O.AreaGone)
				end
			end
		end
	end
	painter:End()
end

function O.AreaGone(area)
	area.hold = nil
	if O.painter.areas[area.key] == area and area.gen ~= O.painter.gen then
		MelloUI.QuestAreas.Release(O.painter, area)
	end
end

-- a ghost: a gone mark's last look, on its own anchor on the canvas, in the marks' clip (made on the first need)
function O.Ghost(map, n, d)
	local clip = QL.Marks.clip
	local canvas = map:GetCanvas()
	local W, H = QL.Plain(canvas:GetWidth()), QL.Plain(canvas:GetHeight())
	if not (clip and W and H) then
		return
	end
	local g = O.ghosts[n]
	if not g then
		g = { anchor = canvas:CreateTexture(nil, "BACKGROUND") }
		g.anchor:SetSize(1, 1)
		g.f = CreateFrame("Frame", nil, clip)
		g.f:SetSize(MARK, MARK)
		g.f:EnableMouse(false)
		g.icon = g.f:CreateTexture(nil, "ARTWORK")
		g.icon:SetPoint("CENTER")
		O.ghosts[n] = g
	end
	g.anchor:ClearAllPoints()
	g.anchor:SetPoint("CENTER", canvas, "TOPLEFT", d.x * W, -d.y * H)
	g.f:SetFrameStrata(clip:GetFrameStrata())
	g.f:SetFrameLevel(clip:GetFrameLevel() + 20)
	g.f:ClearAllPoints()
	g.f:SetPoint("CENTER", g.anchor, "CENTER", d.dx or 0, 0)
	local icon = OBJ_ICON[d.kind] or "goal_pin"
	MelloUI.Widgets.Icon(g.icon, icon)
	g.icon:SetSize(MARK, MARK)
	g.f:Show()
	MelloUI.QuestAreas.MarkTick(g.f, g.icon, MARK, O.GhostDone)
end

function O.GhostDone(f)
	f:Hide()
end

-- (QuestListMap's Marks.End, a mark laid and shown) its moment: a new one's pop, a count's swell and its number risen
-- into place; `same`: the button held this very mark before (its moves under way go on), else it is set at rest
function O.Moment(b, data, same)
	local QA = MelloUI.QuestAreas
	if data.pop then
		QA.MarkPop(b, b.Icon, MARK, data.pop)
	elseif data.bump then
		QA.MarkBump(b, b.Icon, MARK)
		local Anim = MelloUI.Anim
		if Anim and b.Label:IsShown() then
			Anim:From(b.Label, "y", -7, 0.25, "outCubic")
			b.Label:SetAlpha(0)
			Anim:To(b.Label, "alpha", 1, 0.2)
		end
	elseif not same then
		QA.MarkStill(b, b.Icon, MARK)
	end
end

-- (QuestListMap's MarkEnter / MarkLeave) a mark hovered: it lifts, its area stays lit and the other areas and their
-- marks step back; left: all back
function O.Hover(b, on)
	local Anim = MelloUI.Anim
	local data = b.data
	if not (Anim and data and data.area) then
		return
	end
	MelloUI.QuestAreas.MarkLift(b, b.Icon, MARK, on)
	local key = on and data.area or nil
	if O.painter then
		local QA = MelloUI.QuestAreas
		O.painter:Each(function(area)
			if not area.hold then
				-- (2.1.43) a joined objective's own area shown lit inside its outline, the outline stepped back (QA.Lit)
				QA.Fade(area, key, DIM, 0.15)
			end
		end)
	end
	for _, m in ipairs(QL.Marks.buttons) do
		if m ~= b and m.kind == "objective" and m:IsShown() and m.data then
			Anim:To(m, "alpha", (key == nil or m.data.area == key) and 1 or DIM_MARK, 0.15)
		end
	end
end

-- the mark's look: its kind's icon on its lift (a pin's glow, the skull's soft shade: MelloUI.Shade:Lift, the soft
-- round shade under the skull alone until then), its progress under it
function O.Dress(b, data)
	local gold = MelloUI.Look.Palette(nil, true).selectedTrim   -- (2.1.41: the label's words, never dimmed by Dark Mode)
	b:SetSize(MARK, MARK)
	b.Bg:Hide()
	b.Icon:ClearAllPoints()
	b.Icon:SetPoint("CENTER")
	b.Icon:SetSize(MARK, MARK)
	b.Icon:SetDesaturated(false)
	b.Icon:SetAlpha(1)
	local icon = OBJ_ICON[data.kind] or "goal_pin"
	MelloUI.Widgets.Icon(b.Icon, icon)
	b.Icon:Show()
	MelloUI.Shade:Lift(b.Icon, icon, MARK)
	local t = data.line
	local have, need = t and t[7], t and t[8]
	b.Label:ClearAllPoints()
	b.Label:SetPoint("TOP", b, "BOTTOM", 0, 1)
	if need and need > 1 then
		b.Label:SetText(string.format("%d/%d", have or 0, need))
		b.Label:SetTextColor(gold[1], gold[2], gold[3], 1)
		b.Label:Show()
	else
		b.Label:Hide()
	end
end

-- "about 1 in 3" from a drop chance in percent
local function Chance(pct)
	if not pct or pct <= 0 or pct >= 95 then
		return nil
	end
	return MelloUI.Widgets.Tr("about 1 in %d"):format(math.max(2, math.floor(100 / pct + 0.5)))
end

local FROM = { "From", "In", "Sold by" }   -- a creature drops it, an object holds it, a vendor sells it
-- (2.1.39, the user's pick B) the name's colour: a creature a foe's red, a vendor a friend's green, an object the text's
local FROM_COLOUR = { [1] = "foe", [3] = "friend" }

-- the objective's line with its count ("3/20") in the colour of how it stands: red until done, green once done
local function Counted(text, t)
	local have, need = t and t[7], t and t[8]
	if type(text) ~= "string" or not (have and need and need > 0) then
		return text
	end
	local count = string.format("%d/%d", have, need)
	local a, b = text:find(count, 1, true)
	if not a then
		return text
	end
	return text:sub(1, a - 1) .. QL.TipPaint(count, have >= need and "friend" or "foe") .. text:sub(b + 1)
end

-- the mark's tooltip (QuestListMap's MarkEnter, kind "objective"; the minimap's marks, O.MiniEnter); `hints`: its click
-- line (only where the mark takes the click); `after`: (2.1.0) the quest of the lines above (marks stacked on the
-- minimap, one after another): the same quest's title not again, another's under a gap
function O.Tip(tip, data, Line, hints, after)
	local W = MelloUI.Widgets
	local row = QL.RowByID()[data.questID]
	local title = row and row[QL.F_TITLE]
	if not title then   -- (2.1.74: a quest Questie lacks has no row: the game's own title)
		local own = O.GameTitle(data.questID)
		title = own ~= "" and own or data.name
	end
	if not after then
		QL.TipTitle(tip, title)
	elseif after ~= data.questID then
		Line(tip, " ", "text")
		Line(tip, title, "selectedTrim")
	end
	local t = data.line
	Line(tip, Counted((t and t[6]) or data.name, t), "text")
	local sources = MelloUI.QuestObjectives.Sources(data.questID)
	for _, s in ipairs(sources and sources[data.index] or {}) do
		-- (2.1.39) the levels in their difficulty colour, as the quests' own
		local levels = s[3] > 0 and (" " .. QL.TipPaint(s[3] == s[4] and W.Tr("(level %d)"):format(s[3])
			or W.Tr("(level %d-%d)"):format(s[3], s[4]), QL.DifficultyColor(s[4]))) or ""
		local chance = Chance(s[5])
		local name = FROM_COLOUR[s[1]] and QL.TipPaint(s[2], FROM_COLOUR[s[1]]) or s[2]
		Line(tip, string.format("%s %s%s%s", W.Tr(FROM[s[1]] or "From"), name, levels, chance and (", " .. chance) or ""), "text", true)
	end
	-- (2.1.54) who in your group has the quest, with this objective's count (QuestListParty.lua; Questie's group data
	-- counts the objectives in the quest log's order: the log line's own index, t[3], not the data's)
	if QL.Party then
		QL.Party.TipLines(tip, data.questID, t and t[3] or nil)
	end
	-- (2.1.104; the user: "when i mouseover a completed quest with questie, it usualy shows me more details, but if i
	-- mouseover a objective on the map and press shift for details, it does not do that") Questie's Hold Shift on our
	-- marks: with Shift held the quest's details (O.Details); on the map, where its tooltip is drawn again as Shift
	-- goes down or up (MelloUI_Map/Map.lua's PinTipAgain), a line saying so
	if row and IsShiftKeyDown() then
		O.Details(tip, row, Line)
	elseif row and hints then
		Line(tip, W.Tr("Hold Shift for details."), "pinHint")
	end
	if hints then
		Line(tip, W.Tr("Click to set a waypoint here."), "pinHint")
	end
end

-- (2.1.104) a quest's details under its objective, as Questie's Shift shows them: its level (its difficulty colour), the
-- dungeon it is done in, who takes it back and where, its place in its chain and the quest after it, your other
-- characters' (QL.RecordLines). Short: the Quest List's own row tooltip keeps to what matters (the user, 0.25.0)
function O.Details(tip, row, Line)
	local W = MelloUI.Widgets
	local level = row[QL.F_LEVEL]
	if type(level) == "number" and level > 0 then
		local r, g, b = QL.DifficultyColor(level)
		tip:AddLine(W.Tr("Level %d"):format(level), r, g, b)
	end
	local dungeon = row[QL.F_DUNGEON]
	local inside = type(dungeon) == "number" and dungeon ~= 0 and QL.DungeonShown(dungeon)
	if inside then
		Line(tip, W.Tr("Inside %s"):format(inside), "text", true)
	end
	local ender = row[QL.F_ENDER]
	if type(ender) == "string" and ender ~= "" then
		local zone = QL.EnderZoneName(row)
		Line(tip, zone and W.Tr("Turn in to %s, %s"):format(ender, zone) or W.Tr("Turn in to %s"):format(ender), "text", true)
	end
	local step, total, nextRow = QL.ChainInfo(row)
	if step and total and total > 1 then
		Line(tip, W.Tr("Part %d of %d of its chain"):format(step, total), "text")
		local nextTitle = nextRow and nextRow[QL.F_TITLE]
		if nextTitle then
			Line(tip, W.Tr("Next: %s"):format(nextTitle), "text", true)
		end
	end
	QL.RecordLines(tip, row[QL.F_ID])
end

-- the mark's click: a waypoint (Route's, when it is on) at the mark
function O.Click(data)
	local set, chimed = QL.RouteToPoint(data.mapID, data.x, data.y, data.name)
	if set and not chimed then
		MelloUI:PlayUISound("waypoint_set")
	end
end

-- The log's progress while the map shows: the marks laid again once, half a
-- second after the last QUEST_LOG_UPDATE of a burst (a dozen on a turn-in);
-- one function and one flag, nothing made per event
local queued = false
local function Relay()
	queued = false
	QL.RefreshPins()
end

-- (2.1.50) a quest area built across frames is ready (MelloUI.QuestAreas.Ask): the zone map and the minimap again, as
-- for the log's change (O.LogChanged is below: looked up when the bus calls)
if MelloUI.On then
	MelloUI:On("questareas:ready", function()
		O.LogChanged()
	end, "Quest List: quest areas ready")
end

function O.LogChanged()
	O.MiniSoon()
	if queued or not (QL.M.isEnabled and QL.M.db.objectiveMarks and WorldMapFrame and WorldMapFrame:IsShown()) then
		return
	end
	queued = true
	C_Timer.After(0.5, Relay)
end

-- (2.1.68) the quest followed changed (QuestList.lua's SUPER_TRACKING_CHANGED): with Focused Quest Only on, the zone
-- map and the minimap marked again as for the log's change (O.Focus); with it off nothing changes, nothing is laid
function O.FocusChanged()
	local db = QL.M.db
	if db and db.objectiveFocusedOnly then
		O.LogChanged()
	end
end

--------------------------------------------------------------------------------
-- The game's own quest areas and markers (0.19.5; the user, 2026-10-06, on a
-- character where the game showed them too: "hide the blizzard one on the
-- world map"): off while the objective marks are on and Hide The Game's Quest
-- Areas is, through the game's own Quest Objectives setting -- the questPOI
-- CVar, which its world map's blue areas, its quest markers and its tracker's
-- quest buttons ask (MelloUI:HoldCVar: the player's value kept in the
-- module's savedQuestPOI, never in a profile, and given back when they go).
-- Written out of combat (at the fight's end: Kit:WhenOutOfCombat)
-- (2.1.78; players with Questie off, 2026-11-23: "minimap is showing default
-- quest objectives (the blue circles, not skinned in melloui markers)") the
-- minimap's blue areas are not the CVar's: they are its always-on Quest POIs
-- tracking (Enum.MinimapTrackingFilter.QuestPOIs), held off the same way
-- (MelloUI:HoldTracking, heldMinimapQuestPOIs) while MelloUI's own marks are
-- on the minimap (O.MiniWanted, MarksReady)
-- (2.1.80; the user, 2026-11-24, of the game's Preset option Show Quest POIs &
-- Blobs -- that CVar -- unticked in their game: "ticking that actually gave me
-- more Pois and drew the areas") the CVar is more than the game's drawing: with
-- it off the client hands out fewer quests' places and no area. So it is no
-- longer held off: it is held ON while the marks read the game's places
-- (O.GameReads; MelloUI.QuestObjectives.Hold), and the game's own markers and
-- areas on its map are covered instead (O.GameCover) while Hide The Game's
-- Quest Areas is on
--------------------------------------------------------------------------------
function O.GameMarksWanted()
	local M = QL.M
	return (M.isEnabled and M.db and M.db.objectiveMarks and M.db.hideGameObjectives) and true or false
end

-- another addon marks the quests on the game's world map (MelloUI.Overlaps): MelloUI lays none there, and leaves the
-- game's own to that addon
function O.WorldAside()
	local OV = MelloUI.Overlaps
	return (OV and OV.By("worldMapObjectives")) and true or false
end

function O.GameMiniWanted()
	return (O.GameMarksWanted() and O.MiniWanted() and MarksReady()) and true or false
end

-- the marks read the game's places: on, and laid by MelloUI (MarksReady: Questie's places in MelloUI's look with the
-- game's for the quests it lacks, or the game's alone without Questie)
function O.GameReads()
	local M = QL.M
	return (M.isEnabled and M.db and M.db.objectiveMarks and MarksReady()) and true or false
end

local QUEST_POIS = Enum and Enum.MinimapTrackingFilter and Enum.MinimapTrackingFilter.QuestPOIs or 65536

-- The game's own quest markers and areas on its world map, covered while `on` -- the switch that draws them stays on.
-- Widget state alone: no pool call, no key written on the game's frames, no script of the game's run by MelloUI.
--   its markers  (its quest provider's QuestPinTemplate pins, acquired anew at each of its refreshes) unseen and deaf:
--                alpha 0, no mouse -- after each of its refreshes (a post-hook on that provider's RefreshAllData);
--                with the cover off the same pass gives them back (a pooled pin keeps what it was given)
--   its areas    (its one QuestBlobPinTemplate pin) drawn empty after each of its refreshes (DrawNone: no area, so
--                no tooltip of one either; a post-hook on that pin's Refresh); with the cover off its next refresh
--                draws again
-- The two are found once among the map's providers (by the game's own mixin functions, none called) and hooked once,
-- at the first cover: with Hide The Game's Quest Areas off nothing is looked for
local cover = { on = false, touched = false, provider = nil, blob = nil, PIN = "QuestPinTemplate",
	BLOB = "QuestBlobPinTemplate" }
O.cover = cover

local function CoverPin(pin, on)
	pin:SetAlpha(on and 0 or 1)
	pin:EnableMouse(not on)
end

function cover.Pins()
	if not (cover.on or cover.touched) then
		return
	end
	local map = rawget(_G, "WorldMapFrame")
	if not (map and map.EnumeratePinsByTemplate) then
		return
	end
	-- (EnumeratePinsByTemplate hands back a generic-for triple; a map without the template's pool raises)
	local ok, f, state, init = pcall(map.EnumeratePinsByTemplate, map, cover.PIN)
	if not ok or type(f) ~= "function" then
		return
	end
	local on = cover.on
	for pin in f, state, init do
		pcall(CoverPin, pin, on)
	end
	if on then
		cover.touched = true
	end
end

function cover.Blob(pin)
	if cover.on and type(pin) == "table" and pin.DrawNone then
		pcall(pin.DrawNone, pin)
	end
end

function cover.Find()
	local map = rawget(_G, "WorldMapFrame")
	local list = map and map.dataProviders
	if type(list) ~= "table" then
		return
	end
	local mixin = rawget(_G, "QuestDataProviderMixin")
	local get = type(mixin) == "table" and mixin.GetPinTemplate or nil
	for provider in pairs(list) do
		if type(provider) == "table" then
			-- (the game's quest provider: its mixin's own GetPinTemplate; one made from it with its own -- asked then,
			-- and only one that has the mixin's ShouldShowQuest)
			local mine = provider.GetPinTemplate
			if not cover.provider and type(mine) == "function" and type(provider.RefreshAllData) == "function"
				and type(provider.ShouldShowQuest) == "function" then
				local is = mine == get
				if not is then
					local ok, name = pcall(mine, provider)
					is = ok and name == cover.PIN
				end
				if is then
					cover.provider = provider
					hooksecurefunc(provider, "RefreshAllData", cover.Pins)
				end
			end
			local pin = provider.pin
			if not cover.blob and type(pin) == "table" and pin.pinTemplate == cover.BLOB
				and type(pin.Refresh) == "function" and pin.DrawNone then
				cover.blob = pin
				hooksecurefunc(pin, "Refresh", cover.Blob)
			end
		end
	end
end

function O.GameCover(on)
	on = on and true or false
	if not (on or cover.touched) then
		cover.on = false
		return   -- (never covered: nothing looked for, nothing to give back)
	end
	local found = cover.provider and cover.blob
	if on and not found then
		pcall(cover.Find)   -- (a map not there yet at login: looked for again at its next show, O.GameCoverShown)
	end
	if cover.on == on and found then
		return
	end
	cover.on = on
	cover.Pins()
	cover.Blob(cover.blob)
end

-- the game's map shows or changes map (the Quest List's own provider's refresh): the two looked for again where they
-- were not there before
function O.GameCoverShown()
	if cover.on and not (cover.provider and cover.blob) then
		O.GameCover(true)
	end
end

local function GameMarksNow()
	local M = QL.M
	if not M.db then
		return
	end
	local QO = MelloUI.QuestObjectives
	if QO and QO.Hold then
		QO.Hold(M.db, O.GameReads())
	end
	O.GameCover(O.GameMarksWanted() and not O.WorldAside())
	if MelloUI.HoldTracking then
		MelloUI:HoldTracking(M.db, QUEST_POIS, "heldMinimapQuestPOIs", O.GameMiniWanted())
	end
end

function O.GameMarks()
	local M = QL.M
	if not (M.db and MelloUI.HoldCVar) then
		return
	end
	MelloUI.Kit:WhenOutOfCombat(GameMarksNow, "Quest List: the game's quest areas")
end

--------------------------------------------------------------------------------
-- The minimap (0.19.5, step 2; the sketch's D marks, C's behaviour): the same
-- marks near you, drawn in Route's minimap layer (Route.WantMinimap: one
-- minimap system; Route off, none) while Objective Marks and On The Minimap
-- are on and an open objective has places:
--   the areas    (1.2.0; the user's picks of BuildData/output/animation_
--                previews/map_marks.html: look A, on the minimap too, "all
--                eight") each open objective's area as on the maps
--                (MelloUI.QuestAreas: the same shapes), worked out half a
--                second after the log's last change, never at login (the
--                first: MINI.WAIT seconds after it), never a tick; their
--                places carried to Route's yards by Route:WorldYards (an
--                affine of three of its answers a continent)
--   a tick       (Route's minimap tick) the areas round you drawn under
--                Route's trail (2.1.49: the edge and its glow, as on the
--                maps, clipped to the map's round or square), a dot a place,
--                a mark per area loop (the maps' marks; objectives
--                sharing an area side by side) -- the objective's kind -- and,
--                for the three nearest a little beyond the edge (within
--                MINI.BEYOND of its radius), a smaller mark on its edge with a
--                gold chevron outside, turned toward them. (1.2.0) A mark
--                nearing the edge grows smaller over MINI.RIM px into its
--                edge size and slides onto the edge as it passes it, its
--                chevron coming in; one far beyond fades out (from MINI.FADE
--                of the reach): all of it from the distance, no state, no
--                extra work a tick. (2.1.0, qu-07) Hover only: a mark takes
--                the mouse's motion, never its clicks (the minimap's ping,
--                wheel and buttons go through, as a zone badge leaves its
--                click to the map); its tooltip the maps' marks' own (O.Tip),
--                every objective whose mark is under the cursor (O.MiniEnter)
--   moments      (1.2.0) after the first build: an area new since then drawn
--                round from its marks; a count up: its marks swell with a
--                ring (the next tick that shows them); an objective done while
--                its quest stays: a tick drawn on each of its marks, which
--                shrink away (ghosts), its area drawn back into them; you
--                stepping into an area: its edge swells once, its marks lift
--                once
--------------------------------------------------------------------------------
-- (2.1.49; the user, 2026-11-12: "Minimap quest icons dont match the Map Quest icons, the minimap should show the exact
-- same way as the Big Map does") as MelloUI's map draws them, at the minimap's size: the areas with their glow inside
-- (QuestAreas' painter; a dab that would cross the map's edge left out: MINI.GLOW_FIT of its radius must lie on the
-- map), the marks in the map's pictures (QuestAreas.KIND_ICON), a dot a place (the map's map_dot, MINI.DOT px: the
-- map's DOT_SIZE as MINI.MARK is its MARK_SIZE) under the marks; and laid once the Quest List comes on at the login
-- (QuestList.lua's OnEnable: with QuestieDB it waits for the quests' rows and missed the login's log events)
local MINI = { WAIT = 10, BEYOND = 1.7, MARK = 14, EDGE_MARK = 12, OWNER = "Quest List objectives",
	SEG_PX = 6, SIDE_PX = 8, RIM = 10, FADE = 0.85, DOT = 8, GLOW_FIT = 0.6 }
O.MINI = MINI
O.mini = { points = {}, n = 0, areas = {}, leaving = {}, ghosts = {}, ghostFrames = {}, counts = {}, of = {}, seen = {},
	queued = false, built = false, painter = nil, holder = nil, readyAt = (GetTime and GetTime() or 0) + MINI.WAIT,
	dots = {}, ndots = 0, dotHolder = nil }

-- (2.1.74) a mark of the game's own point (MiniBuild): the quest's title and its open line for the marks' tooltip (O.Tip
-- reads them as an objective's), its turn-in mark once it is ready
O.TURNIN = "turnin_mark"
O.GAME_READY = "Ready to turn in"

function O.GameTitle(questID)
	local ok, title = pcall(C_QuestLog.GetTitleForQuestID, questID)
	return ok and MelloUI.Safe.Text(title) or ""
end

function O.GameLine(questID, done)
	if done then
		return { "", true, 0, nil, nil, MelloUI.Widgets.Tr(O.GAME_READY) }
	end
	local lines = MelloUI.QuestObjectives.Lines(questID)
	for _, t in ipairs(type(lines) == "table" and lines or {}) do
		if not t[2] then
			return t
		end
	end
	return nil
end

function O.MiniWanted()
	local M, R, OV = QL.M, MelloUI.Route, MelloUI.Overlaps
	-- (2.1.0; the user, 2026-10-31: "Polestar takes priority") not while another addon marks them on the minimap
	return (M.isEnabled and M.db and M.db.objectiveMarks and M.db.objectiveMinimap and R and R.WantMinimap
		and not (OV and OV.By("minimapObjectives"))) and true or false
end

-- the places again (the log changed, a switch moved): soon, once
function O.MiniSoon()
	local mini = O.mini
	if not O.MiniWanted() then
		mini.n = 0
		wipe(mini.areas)
		local R = MelloUI.Route
		if R and R.WantMinimap then
			R.WantMinimap(MINI.OWNER, nil)
		end
		return
	end
	if mini.queued then
		return
	end
	mini.queued = true
	C_Timer.After(math.max(0.5, mini.readyAt - GetTime()), O.MiniBuild)
end

-- world yards to Route's (Route:WorldYards, linear: three answers by a place), kept by continent with its way back:
-- { cont, x0, y0, ax, ay, bx, by, inverse { ... } }, or false
local yardsOf = {}
local function Yards(R, wcont, wx, wy)
	local a = yardsOf[wcont]
	if a then
		return a
	end
	local c0, x0, y0 = R:WorldYards(wcont, wx, wy)
	local c1, x1, y1 = R:WorldYards(wcont, wx + 50, wy)
	local c2, x2, y2 = R:WorldYards(wcont, wx, wy + 50)
	if not (c0 and c0 == c1 and c0 == c2 and x0 and x1 and x2) then
		return false
	end
	local ax, ay, bx, by = (x1 - x0) / 50, (y1 - y0) / 50, (x2 - x0) / 50, (y2 - y0) / 50
	local det = ax * by - bx * ay
	if det == 0 then
		return false
	end
	a = { cont = c0, x0 - wx * ax - wy * bx, y0 - wx * ay - wy * by, ax, ay, bx, by,
		-- the way back: Route's yards to world yards
		ix = { by / det, -bx / det }, iy = { -ay / det, ax / det } }
	yardsOf[wcont] = a
	return a
end

local function Carry(a, x, y)
	return a[1] + a[3] * x + a[5] * y, a[2] + a[4] * x + a[6] * y
end

local function Back(a, rx, ry)
	local dx, dy = rx - a[1], ry - a[2]
	return a.ix[1] * dx + a.ix[2] * dy, a.iy[1] * dx + a.iy[2] * dy
end

function O.MiniBuild()
	local mini, R = O.mini, MelloUI.Route
	local QA = MelloUI.QuestAreas
	mini.queued = false
	local live = mini.built
	local was = {}
	for _, g in ipairs(mini.areas) do
		was[g.key] = g
	end
	wipe(mini.areas)
	local of, byShape = {}, {}
	if O.MiniWanted() and MarksReady() and QA then
		mini.built = true
		for _, questID in ipairs(LogQuests(QL.M.db.objectiveTrackedOnly)) do
			EachOpen(questID, function(index, entry, t)
				local xs, ys, key = QA.Places(entry)
				local a = #xs > 0 and Yards(R, entry[4], xs[1], ys[1])
				local shape = a and QA.Ask(key, xs, ys)   -- (2.1.50: as the zone map's)
				if shape then
					local g = byShape[shape]
					if not g then
						g = QA.Keep({ key = key, shape = shape, a = a, objs = {} }, xs, ys, a.cont)
						-- its box in Route's yards (the tick draws the areas near you only)
						local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
						for _, loop in ipairs(shape.loops) do
							for i = 1, #loop - 1, 2 do
								local rx, ry = Carry(a, loop[i], loop[i + 1])
								if rx < x0 then x0 = rx end
								if rx > x1 then x1 = rx end
								if ry < y0 then y0 = ry end
								if ry > y1 then y1 = ry end
							end
						end
						g.x0, g.y0, g.x1, g.y1 = x0, y0, x1, y1
						-- (2.1.49) its places in Route's yards: a dot each, as on the map (QA.Places' lists are reused)
						local places = {}
						for i = 1, entry.game and 0 or #xs do   -- (2.1.74: the game's traced places, no dots)
							places[2 * i - 1], places[2 * i] = Carry(a, xs[i], ys[i])
						end
						g.places = places
						g.fresh = live and not mini.seen[key]
						mini.seen[key] = true
						byShape[shape] = g
						mini.areas[#mini.areas + 1] = g
					end
					g.objs[#g.objs + 1] = { questID, index, entry, t }
					of[questID * 100 + index] = true
				end
			end)
		end
	end
	-- gone since the last build (the points still as they were): a done objective's marks get their tick (ghosts, the
	-- shown ones), its area drawn back into them
	if live then
		for id, seen in pairs(mini.of) do
			if not of[id] then
				local ok, on = pcall(C_QuestLog.IsOnQuest, seen.quest)
				for _, p in ipairs(seen) do
					if ok and on == true and p.shownAt then
						mini.ghosts[#mini.ghosts + 1] = { cont = p.cont, x = p.x, y = p.y, dx = p.dx, kind = p.kind,
							fresh = true }
					end
				end
				-- (a joined one's own area was never drawn: nothing to draw back; its outline is laid anew)
				local g = was[seen.area]
				if g and not g.join and not byShape[g.shape] and not g.leaving then
					g.leaving = true
					mini.leaving[#mini.leaving + 1] = g
				end
			end
		end
	end
	-- (2.1.43, the user's pick B; "The minimap icons need to match in both look and functionality") the areas that touch:
	-- one outline, as on the maps; a joined objective's own area drawn only while one of its marks is hovered
	mini.joins = QA and QA.Join(mini.areas) or {}
	for _, j in ipairs(mini.joins) do
		local a = j.members[1].a
		j.a = a
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for _, loop in ipairs(j.shape.loops) do
			for i = 1, #loop - 1, 2 do
				local rx, ry = Carry(a, loop[i], loop[i + 1])
				if rx < x0 then x0 = rx end
				if rx > x1 then x1 = rx end
				if ry < y0 then y0 = ry end
				if ry > y1 then y1 = ry end
			end
		end
		j.x0, j.y0, j.x1, j.y1 = x0, y0, x1, y1
		j.fresh = live and not mini.seen[j.key]
		mini.seen[j.key] = true
		for _, g in ipairs(j.members) do
			g.fresh = false
		end
	end
	-- the points: a mark a loop of each area, its objectives' side by side
	mini.n = 0
	wipe(mini.of)
	for _, g in ipairs(mini.areas) do
		for j, o in ipairs(g.objs) do
			local questID, index, entry, t = o[1], o[2], o[3], o[4]
			local id = questID * 100 + index
			local have = t and t[7]
			local before = mini.counts[id]
			mini.counts[id] = have
			local bump = (live and have and before and have > before) and true or nil
			local seen = { quest = questID, area = g.key }
			mini.of[id] = seen
			for _, m in ipairs(g.shape.marks) do
				local rx, ry = Carry(g.a, m[1], m[2])
				mini.n = mini.n + 1
				local p = mini.points[mini.n]
				if not p then
					p = {}
					mini.points[mini.n] = p
				end
				p.cont, p.x, p.y, p.kind, p.area, p.icon = g.cont, rx, ry, entry[1], g, nil
				-- (2.1.0) its objective, for its tooltip (O.Tip's data, as the maps' marks have it)
				p.questID, p.index, p.name, p.line = questID, index, entry[2], t
				p.dx = (j - (#g.objs + 1) / 2) * 2 * MINI.SIDE_PX
				p.bump, p.pop, p.shownAt = bump, g.fresh or nil, nil
				seen[#seen + 1] = p
			end
		end
	end
	-- (2.1.74; docs/plans/game-quest-areas.md) the quests Questie has no places for: a mark at the game's own point
	-- (QO.GameWorld) -- its open objective's kind; ready to turn in, the turn-in mark -- no area, as MelloUI's map
	local QO = MelloUI.QuestObjectives
	if O.MiniWanted() and MarksReady() and QO and QO.GameWorld then
		for pass = 1, 2 do
			local done = pass == 2
			for _, questID in ipairs(LogQuests(QL.M.db.objectiveTrackedOnly, done)) do
				local cont, wx, wy, kind = QO.GameWorld(questID, done)
				local a = cont and Yards(R, cont, wx, wy)
				if a then
					local rx, ry = Carry(a, wx, wy)
					mini.n = mini.n + 1
					local p = mini.points[mini.n]
					if not p then
						p = {}
						mini.points[mini.n] = p
					end
					p.cont, p.x, p.y, p.kind, p.area, p.icon = a.cont, rx, ry, kind, nil, done and O.TURNIN or nil
					p.questID, p.index, p.name, p.line = questID, 0, O.GameTitle(questID), O.GameLine(questID, done)
					p.dx, p.bump, p.pop, p.shownAt = 0, nil, nil, nil
				end
			end
		end
	end
	if R and R.WantMinimap then
		R.WantMinimap(MINI.OWNER, (mini.n > 0 or #mini.leaving > 0 or #mini.ghosts > 0) and O.MiniDraw or nil)
	end
end

-- (2.1.0, qu-07; the user, 2026-10-31: "mousing over the quest icons on the minimap, does not show the quest objective
-- like it does on the map") a mark hovered: the maps' marks' tooltip (O.Tip, no click line: the click is the
-- minimap's), the hovered mark's objective first, then every other one whose shown mark is under the cursor too (marks
-- stacked on the small map), each once; one list reused
local under = {}
function O.MiniEnter(f)
	local p = f.point
	if not (p and p.questID) then
		return
	end
	wipe(under)
	under[p.questID * 100 + p.index] = true
	-- (2.1.43; the user: "The minimap icons need to match in both look and functionality") as a map's mark: it lifts,
	-- its own area lit (a joined one's drawn inside its outline), the other areas and their marks stepped back
	local mini = O.mini
	mini.hoverKey = p.area and p.area.key or nil
	mini.hoverFrame = f
	MelloUI.QuestAreas.MarkLift(f, f.icon, f.atSize or MINI.MARK, true)
	local tip, Line = GameTooltip, QL.TipLine
	tip:SetOwner(f, "ANCHOR_CURSOR")
	O.Tip(tip, p, Line, false)
	local after = p.questID
	for i = 1, mini.n do
		local q = mini.points[i]
		local qf = q.frame
		if q ~= p and q.on and q.questID and qf and qf:IsShown() and qf:IsMouseOver() then
			local id = q.questID * 100 + q.index
			if not under[id] then
				under[id] = true
				O.Tip(tip, q, Line, false, after)
				after = q.questID
			end
		end
	end
	tip:Show()
end

-- (the mark's own tooltip only: left, or hidden under the cursor) and its lift and lit area, all back
function O.MiniLeave(f)
	if GameTooltip:GetOwner() == f then
		GameTooltip:Hide()
	end
	local mini = O.mini
	if mini.hoverFrame == f then
		mini.hoverKey, mini.hoverFrame = nil, nil
		MelloUI.QuestAreas.MarkLift(f, f.icon, f.atSize or MINI.MARK, false)
	end
end

-- a mark of a point (its own frame, kept with the point: a moment stays with its mark), `size` big, made the first
-- time it is needed: its kind's icon (as on the map) on its lift (MelloUI.Shade:Lift) -- placed by Route.MarkPlace;
-- (2.1.0) the mouse's motion only (O.MiniEnter), where the client splits it from the clicks (else none, as before)
local function MiniMark(p, kind, size)
	local f = p.frame
	if not f then
		local R = MelloUI.Route
		f = CreateFrame("Frame", nil, R.MinimapFrame())
		f:SetFrameLevel(R.MinimapFrame():GetFrameLevel() + 2)
		f.icon = f:CreateTexture(nil, "ARTWORK")
		f.icon:SetPoint("CENTER")
		f.point = p
		if f.SetMouseClickEnabled then
			f:EnableMouse(true)
			f:SetMouseClickEnabled(false)
			f:SetScript("OnEnter", O.MiniEnter)
			f:SetScript("OnLeave", O.MiniLeave)
			f:SetScript("OnHide", O.MiniLeave)
		end
		p.frame = f
	end
	local want = p.icon or kind   -- (2.1.74: a picture of its own -- the game's turn-in point's)
	if f.kind ~= want then
		f.kind = want
		local icon = p.icon or MelloUI.QuestAreas.KIND_ICON[kind] or "goal_pin"   -- (2.1.49: MelloUI's map's pictures)
		MelloUI.Widgets.Icon(f.icon, icon)
		MelloUI.Shade:Lift(f.icon, icon, MINI.MARK)
	end
	-- (its icon's size: not while a moment drives it)
	if f.atSize ~= size and not (MelloUI.Anim and MelloUI.Anim:IsRunning(f, "drive")) then
		f.atSize = size
		f.icon:SetSize(size, size)
	end
	return f
end

local function Chevron(p)
	local chev = p.chev
	if not chev then
		local Route = MelloUI.Route
		chev = Route.MinimapFrame():CreateTexture(nil, "OVERLAY", nil, 3)
		chev:SetTexture(Route.TRAIL.CHEVRON)   -- (0.25.0: the set's gold arrow, its own colour)
		chev:SetSize(16, 8)
		p.chev = chev
	end
	return chev
end

-- the areas' projection and clip a tick: their upvalues set before each area (no function made a tick)
local mA, mHW, mHH, mRound, mR, mRX, mRY, mCont, mPPY
local function MiniProject(x, y)
	local a = mA
	local gx, gy = MelloUI.Route.MinimapOffset(a[1] + a[3] * x + a[5] * y, a[2] + a[4] * x + a[6] * y)
	return gx + mHW, gy - mHH
end

local function MiniClip(ax, ay, bx, by)
	local Route = MelloUI.Route
	ax, ay, bx, by = ax - mHW, ay + mHH, bx - mHW, by + mHH
	if mRound then
		ax, ay, bx, by = Route.ClipToCircle(ax, ay, bx, by, mR)
	else
		ax, ay, bx, by = Route.ClipToSquare(ax, ay, bx, by, mRX, mRY)
	end
	if not ax then
		return nil
	end
	return ax + mHW, ay - mHH, bx + mHW, by - mHH
end

-- the areas' holder: under Route's own layer (its trail over them), moved with it (Route.MinimapShift)
local function MiniPainter()
	local mini = O.mini
	if not mini.painter then
		local mm = MelloUI.Route.MinimapFrame()
		local h = CreateFrame("Frame", nil, mm:GetParent() or mm)   -- (the minimap: Route's layer's parent)
		h:SetAllPoints(mm)
		h:SetFrameLevel(math.max(0, mm:GetFrameLevel() - 1))
		h:EnableMouse(false)
		mini.holder = h
		mini.painter = MelloUI.QuestAreas.Painter(h, "ARTWORK")   -- (2.1.49: the glow too, as on the maps)
	end
	return mini.painter
end

-- (2.1.49) a glow dab of radius r at x, y (the holder's units from its TOPLEFT) on the map's round or square: its
-- MINI.GLOW_FIT part inside (the dab's soft rim may reach under the border)
local function MiniFits(x, y, r)
	x, y, r = x - mHW, y + mHH, r * MINI.GLOW_FIT
	if mRound then
		return x * x + y * y <= (mR - r) * (mR - r) and r < mR
	end
	return math.abs(x) <= mRX - r and math.abs(y) <= mRY - r
end

-- (2.1.49) the dots: a place each (MelloUI's map's map_dot) on a frame of their own between the areas and the marks,
-- made at their first draw, placed only when moved half a pixel or more (Route.MarkPlace's rule)
local function MiniDot(i, frame)
	local mini = O.mini
	local t = mini.dots[i]
	if not t then
		local h = mini.dotHolder
		if not h then
			h = CreateFrame("Frame", nil, frame)
			h:SetAllPoints(frame)
			h:SetFrameLevel(frame:GetFrameLevel() + 1)
			h:EnableMouse(false)
			mini.dotHolder = h
		end
		t = h:CreateTexture(nil, "ARTWORK")
		MelloUI.Widgets.Icon(t, "map_dot")
		t:SetSize(MINI.DOT, MINI.DOT)
		mini.dots[i] = t
	end
	return t
end

local function MiniDots(frame, cont, px, py, reach, round, R, RX, RY)
	local mini, Offset = O.mini, MelloUI.Route.MinimapOffset
	local m, n = MINI.DOT / 2, 0
	for _, g in ipairs(mini.areas) do
		local places = g.places
		if places and g.cont == cont and g.x1 >= px - reach and g.x0 <= px + reach and g.y1 >= py - reach
			and g.y0 <= py + reach then
			for i = 1, #places - 1, 2 do
				local gx, gy = Offset(places[i], places[i + 1])
				local on
				if round then
					on = gx * gx + gy * gy <= (R - m) * (R - m)
				else
					on = math.abs(gx) <= RX - m and math.abs(gy) <= RY - m
				end
				if on then
					n = n + 1
					local t = MiniDot(n, frame)
					local ax, ay = t.atX, t.atY
					if not ax or (gx - ax) * (gx - ax) + (gy - ay) * (gy - ay) >= 0.25 then
						t.atX, t.atY = gx, gy
						t:ClearAllPoints()
						t:SetPoint("CENTER", frame, "CENTER", gx, gy)
					end
					if not t:IsShown() then
						t:Show()
					end
				end
			end
		end
	end
	for i = n + 1, mini.ndots do
		mini.dots[i]:Hide()
	end
	mini.ndots = n
end

local function MiniAreaGone(area)
	local mini = O.mini
	area.hold = nil
	for i = #mini.leaving, 1, -1 do
		if mini.leaving[i].key == area.key then
			table.remove(mini.leaving, i)
		end
	end
	if mini.painter.areas[area.key] == area and area.gen ~= mini.painter.gen then
		MelloUI.QuestAreas.Release(mini.painter, area)
	end
end

local function MiniGhostDone(f)
	f:Hide()
	f.ghost = nil
end

-- a ghost's frame: one of the pool (free when its tick is over)
local function GhostFrame(parent)
	local mini = O.mini
	for _, f in ipairs(mini.ghostFrames) do
		if not f.ghost and not f:IsShown() then
			return f
		end
	end
	local f = CreateFrame("Frame", nil, parent)
	f:SetFrameLevel(parent:GetFrameLevel() + 3)
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetPoint("CENTER")
	mini.ghostFrames[#mini.ghostFrames + 1] = f
	return f
end

-- one area drawn this tick (near you), its moments: a new one drawn round, a leaving one drawn back, you stepping in
local function MiniArea(painter, g, px, py, reach)
	if not (g.cont == mCont and g.x1 >= px - reach and g.x0 <= px + reach and g.y1 >= py - reach
		and g.y0 <= py + reach) then
		if g.leaving then
			g.leaving = "far"   -- (out of sight: let go at once)
		end
		return
	end
	local QA = MelloUI.QuestAreas
	mA = g.a
	local stride = math.max(1, math.floor(MINI.SEG_PX / (QA.T.STEP * mPPY) + 0.5))
	-- (the loops near you only: the reach round you, in the shape's world yards)
	local box = g.cullBox
	if not box then
		box = {}
		g.cullBox = box
	end
	local x1, y1 = Back(g.a, px - reach, py - reach)
	local x2, y2 = Back(g.a, px + reach, py - reach)
	local x3, y3 = Back(g.a, px - reach, py + reach)
	local x4, y4 = Back(g.a, px + reach, py + reach)
	box[1], box[2] = math.min(x1, x2, x3, x4), math.min(y1, y2, y3, y4)
	box[3], box[4] = math.max(x1, x2, x3, x4), math.max(y1, y2, y3, y4)
	local area = painter:Area(g.key, g.shape, MiniProject, stride, MiniClip, box, MiniFits, g.role)
	area.role = g.role
	QA.Rest(area, O.mini.hoverKey, DIM)
	if g.fresh and area.new then
		g.fresh = false
		QA.TraceIn(area, QA.T.TRACE)
	end
	if g.leaving and not area.hold then
		area.hold = true
		QA.TraceOut(area, QA.T.GONE, MiniAreaGone)
	end
	-- (1.2.0) you in it: its edge swells once and its marks lift, as you step in (the inside: world yards)
	local inside = false
	if px >= g.x0 and px <= g.x1 and py >= g.y0 and py <= g.y1 then
		local wx, wy = Back(g.a, px, py)
		for _, loop in ipairs(g.shape.loops) do
			if QA.Inside(wx, wy, loop) then
				inside = not inside
			end
		end
	end
	if inside and not g.inside and g.wasNear then
		QA.Swell(area)
		g.stepIn = true
	end
	g.inside, g.wasNear = inside, true
end

function O.MiniDraw(cont, round, R, RX, RY)
	local mini, Route = O.mini, MelloUI.Route
	local QA = MelloUI.QuestAreas
	local frame = Route.MinimapFrame()
	local painter = frame and QA and MiniPainter()
	if painter then
		painter:Begin()
	end
	if cont and frame and painter then
		local Offset, m = Route.MinimapOffset, MINI.MARK / 2 + 1
		local beyond = (round and R or math.max(RX, RY)) * MINI.BEYOND
		local v = Route.mmView
		-- the areas round you: drawn thin, clipped to the map's shape
		local w, h = frame:GetWidth(), frame:GetHeight()
		mHW, mHH, mRound, mR, mRX, mRY = (w or 0) / 2, (h or 0) / 2, round, R, RX, RY
		mCont, mPPY = cont, v.ppy or 1
		local reach = math.max(R, RX, RY) / (v.ppy or 1) + QA.T.RADIUS
		-- (2.1.43) the lone areas and the joined outlines; a joined objective's own one while its mark is hovered
		local hover = mini.hoverKey
		for _, g in ipairs(mini.areas) do
			if not g.join or g.key == hover then
				MiniArea(painter, g, v.px, v.py, reach)
			end
		end
		for _, j in ipairs(mini.joins or mini.areas) do
			if j.role == "join" then
				MiniArea(painter, j, v.px, v.py, reach)
			end
		end
		for i = #mini.leaving, 1, -1 do
			local g = mini.leaving[i]
			MiniArea(painter, g, v.px, v.py, reach)
			if g.leaving == "far" then
				table.remove(mini.leaving, i)
			end
		end
		-- (2.1.49) the places' dots, as on the map
		MiniDots(frame, cont, v.px, v.py, reach, round, R, RX, RY)
		-- the marks: inside, or among the three nearest beyond the edge
		local e1, e2, e3, d1, d2, d3 = nil, nil, nil, math.huge, math.huge, math.huge
		for i = 1, mini.n do
			local p = mini.points[i]
			p.on = false
			if p.cont == cont then
				local gx, gy = Offset(p.x, p.y)
				gx = gx + (p.dx or 0)
				local room   -- px from the edge's limit, inside (> 0) or past it
				if round then
					room = (R - m) - math.sqrt(gx * gx + gy * gy)
				else
					room = math.min(RX - m - math.abs(gx), RY - m - math.abs(gy))
				end
				p.gx, p.gy, p.room = gx, gy, room
				if room >= 0 then
					p.on = true
				else
					local d = math.sqrt(gx * gx + gy * gy)
					p.d = d
					if d <= beyond then
						if d < d1 then
							e3, d3, e2, d2, e1, d1 = e2, d2, e1, d1, p, d
						elseif d < d2 then
							e3, d3, e2, d2 = e2, d2, p, d
						elseif d < d3 then
							e3, d3 = p, d
						end
					end
				end
			end
		end
		if e1 then e1.on = true end
		if e2 then e2.on = true end
		if e3 then e3.on = true end
		for i = 1, mini.n do
			local p = mini.points[i]
			local f = p.frame
			if p.on then
				local gx, gy, room = p.gx, p.gy, p.room
				local size, alpha
				if room >= 0 then
					-- (nearing the edge: smaller over RIM px into the edge's size)
					local s = math.min(1, room / MINI.RIM)
					size = MINI.EDGE_MARK + (MINI.MARK - MINI.EDGE_MARK) * s * s * (3 - 2 * s)
					alpha = 1
				else
					local k = Route.MinimapEdge(gx, gy, round, R, RX, RY, m)
					local over = p.d * (1 - k)
					gx, gy = gx * k, gy * k
					size = MINI.EDGE_MARK
					local a = math.min(1, over / MINI.RIM)
					local arrow = a * a * (3 - 2 * a)
					local fade = (p.d - MINI.FADE * beyond) / ((1 - MINI.FADE) * beyond)
					fade = fade < 0 and 0 or (fade > 1 and 1 or fade)
					alpha = 1 - fade * fade * (3 - 2 * fade)
					local chev = Chevron(p)
					local kc = Route.MinimapEdge(p.gx, p.gy, round, R, RX, RY, 3)
					chev:ClearAllPoints()
					chev:SetPoint("CENTER", frame, "CENTER", p.gx * kc, p.gy * kc)
					chev:SetRotation(math.atan2(p.gy, p.gx) + math.pi / 2)   -- (the art's V points down)
					chev:SetAlpha(alpha * arrow)
					chev:Show()
				end
				f = MiniMark(p, p.kind, size)
				Route.MarkPlace(f, size, frame, "CENTER", gx, gy)
				-- (2.1.43, as on the maps) a mark hovered: the other areas' marks step back
				if hover and p.area and p.area.key ~= hover then
					alpha = alpha * DIM_MARK
				end
				if not (MelloUI.Anim and MelloUI.Anim:IsRunning(f, "drive")) then
					f:SetAlpha(alpha)
				end
				-- its moments: a new area's pop, a count's ring, you stepping into its area
				if p.pop then
					p.pop = nil
					QA.MarkPop(f, f.icon, size, 0)
				elseif p.bump then
					p.bump = nil
					QA.MarkBump(f, f.icon, size)
				elseif p.area and (p.area.join or p.area).stepIn then   -- (a joined one's: you in its outline)
					QA.MarkBump(f, f.icon, size, true)
				end
				p.shownAt = true
			else
				p.shownAt = nil
				if f then
					f:Hide()
				end
			end
			if (not p.on or (p.room or 0) >= 0) and p.chev then
				p.chev:Hide()
			end
		end
		for _, g in ipairs(mini.areas) do
			g.stepIn = nil
		end
		for _, j in ipairs(mini.joins or mini.areas) do
			j.stepIn = nil
		end
		-- the done marks' ghosts: their tick and their way out, where their mark stood
		for i = #mini.ghosts, 1, -1 do
			local gh = mini.ghosts[i]
			if gh.cont == cont then
				local f = gh.frame
				if not f then
					f = GhostFrame(frame)
					gh.frame = f
					f.ghost = true
					local icon = QA.KIND_ICON[gh.kind] or "goal_pin"
					MelloUI.Widgets.Icon(f.icon, icon)
					f.icon:SetSize(MINI.MARK, MINI.MARK)
				end
				local gx, gy = Offset(gh.x, gh.y)
				Route.MarkPlace(f, MINI.MARK, frame, "CENTER", gx + (gh.dx or 0), gy)
				f:Show()
				if gh.fresh then
					gh.fresh = false
					QA.MarkTick(f, f.icon, MINI.MARK, MiniGhostDone)
				end
				if not f.ghost then
					f:Hide()
					table.remove(mini.ghosts, i)
				end
			end
		end
	else
		for i = 1, mini.n do
			local p = mini.points[i]
			if p.frame then
				p.frame:Hide()
			end
			if p.chev then
				p.chev:Hide()
			end
		end
		for _, f in ipairs(mini.ghostFrames) do
			f:Hide()
			f.ghost = nil
		end
		wipe(mini.ghosts)
		for i = 1, mini.ndots do
			mini.dots[i]:Hide()
		end
		mini.ndots = 0
	end
	if painter then
		painter:End()
	end
	-- (the points past the list's end: their frames out of sight)
	for i = mini.n + 1, #mini.points do
		local p = mini.points[i]
		if p.frame then
			p.frame:Hide()
		end
		if p.chev then
			p.chev:Hide()
		end
	end
end
