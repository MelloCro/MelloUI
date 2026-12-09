--------------------------------------------------------------------------------
-- MelloUI - Notice
--
-- One on-screen notice for all of MelloUI (user, 2026-09-25): the line in
-- the upper third of the screen that says a route was set or finished, a
-- service was remembered, a dungeon's quests were listed. It used to be the
-- Route module's own frame, which the Services bar and the Quest List
-- borrowed; it is Core's now, so it works with Route off.
--
--   MelloUI:Announce(text, kind[, mute])
--       kind: "track" (a new destination), "arrive", "learn", "fail",
--       "info" or "silent" (as info, never a sound); anything else is info.
--       mute: true leaves the sound out (a caller's own sound switch). One
--       line at a time: a new one replaces the one shown
--       and is held 4 s, then fades over 1.5 s (Anim: at once under Reduce
--       Motion). Its text colour is a palette colour per kind, its sound one
--       of Core's UI sounds per kind (PlayUISound, so Custom Sounds sees it).
--       No garbage per call beyond the caller's text.
--   MelloUI:AnnounceSounds(kind[, mute])
--       true when that call would play its sound now (a caller with a
--       sound of its own plays it only when not: one chime, not two).
--   MelloUI:AnnounceWait(text[, kind[, opts]]) / MelloUI:AnnounceDone(text)
--       (0.15.0) a line held for as long as its caller waits on something
--       (Route's "Loading navigation..." while the roads go in), never a
--       sound: shown like any other, but not faded after 4 s. Done fades
--       it as a hold's end does, while it is still the line shown; a new
--       line, or the notices switched off, takes its place as ever. A plain
--       text only. Sent to the chat instead: said there once.
--       (1.2.0) opts (read at the call): share (0..1) puts
--       a loading bar under the text with the share done right of it, icon
--       a picture in the gold ring left of both (look B of BuildData/output/
--       route_loading_sketch).
--   MelloUI:AnnounceProgress(text, share)
--       (1.2.0) the bar of the held line `text` to `share`, while it is the
--       line shown; nothing is made per call.
--   MelloUI:AnnounceMoment(text[, sub])
--       (1.2.0) a moment's line (Level Up's): `text` in gold, a gold rule
--       drawn out from its middle under it, `sub` smaller under the rule in
--       the body text's colour; held and faded as any line, its sound
--       info's. Sent to the chat instead: the two as one line.
--   MelloUI:AnnounceMomentOf(kind, value, text[, sub])
--       (2.1.117) AnnounceMoment's line that says what it is ("level" with
--       the level, "standing" with the faction's name), so a look may dress
--       it as its own (MelloUI.NoticeDress, at Moment.Dress below).
--   MelloUI:AskReload(text)
--       (fr-16) a change a /reload finishes: `text` said once a session --
--       Announce's info line, and in the chat too (the line fades, the chat
--       keeps it) unless the notices go there already. Never a Reload button:
--       the game blocks a reload MelloUI's code asks for (0.19.9's in-game
--       test, "MelloUI blocked by the game: Reload()"); the player's own
--       /reload is allowed. Edit Mode's saved layout and Group Frames on
--       again after the game's party frames were in use say theirs here.
--
-- The settings are Tweaks' rows beside Chat Notices (read when used, a
-- missing one as its default, so they hold with Tweaks off):
--   noticeOnScreen  On-screen Notices (on): off, nothing is shown or played
--   noticeToChat    Send To Chat Instead (off): the line goes to the chat
--                   through MelloUI:Print, past Chat Notices' filter
--                   (0.19.4, the options audit: the player chose the chat
--                   for it, so with Chat Notices off it showed nowhere)
--   noticeOutline   Outlined Text (off): the text outlined; off, soft text
--   noticeSounds    Notice Sounds (on)
--   textShade       Text Shade (on; 0.16.0: one for the zone text, the
--                   centre texts and the Route's arrow and marker): the
--                   game's zone text in the same
--                   look (the "Zone text" section below)
--                   (and, the same switch) the game's errors, info lines,
--                   raid warnings and boss emotes in the same look
--                   (Core/CentreText.lua, on the zone text's look core)
--
-- The look: the text in the interface face at about 20 (MelloUI:StyleFont,
-- so Font Style and the size slider apply), not outlined, with a soft shadow,
-- over MelloUI.Shade's soft band (Core/Shade.lua) sized to the text by its
-- anchors. Its place: TOP of the screen, 180 below the top (just under the
-- Route arrow's default place), on MelloUI's one mover and position store
-- (key "notice", "Centre notices"): while Edit Layout shows, a sample line
-- stands there on its plate to drag, its Reset puts it back, and it is kept
-- on the screen. Its layer: (1.2.0, the user 2026-10-21: the world map, HIGH
-- as the notice was, covered "Loading navigation..." and "Tracking ...") the
-- tooltip's, TOOLTIP, over every window. One look whatever the reskin
-- (onelook stage E): the band, the palette's colours and shadow (the zone text section keeps Text Shade's
-- own switch: a dressing of the game's texts, not a part of MelloUI's).
--
-- Nothing is made at login: the frame, the shade and the mover entry come
-- with the first notice (or Edit Layout's first open). At load it takes
-- three bus listeners only ('setting', 'editlayout', 'restart': its own
-- settings changed, Edit Layout shown or not -- Core's
-- MelloUI:EditingLayout() says which). The zone text section below adds its hooks on
-- the game's zone text frames at load, and makes nothing until they show
-- (the game shows them at every login: see there).
--------------------------------------------------------------------------------

local _, ns = ...
local MelloUI = ns.MelloUI
local Perf = MelloUI.Perf:Scope("Notice")
local C_Timer = Perf.C_Timer

local Secret = MelloUI.Safe.IsSecret
local Num = MelloUI.Safe.Number
local Call = MelloUI.Safe.Call
local Anim = MelloUI.Anim
local GameLook = MelloUI.Look   -- (the palette's colours, outline and shadow)
-- (a line in the language in use: the widget set's Tr, which loads the language's table first)
local function Tr(text)
	local W = MelloUI.Widgets
	return W and W.Tr and W.Tr(text) or text
end

local OWNER = "Notice"
local KEY = "notice"            -- its place in the store
local HOLD, FADE = 4, 1.5       -- seconds held at full, then fading
local SIZE = 20                 -- the text's base size, in its font object's terms
local HEIGHT = 48               -- the frame's height (the mover's grab)
-- the look every soft-shaded text shares (MelloUI.Shade.TEXT: the band's
-- colour, strength, soft ends and padding, the text's shadow)
local TEXT = MelloUI.Shade.TEXT
local PAD_X, PAD_Y = TEXT.padX, TEXT.padY   -- the shade's full part past the text (10, 12)
local FEATHER = TEXT.feather                -- the shade's soft ends (36)
local SHADOW_ALPHA = TEXT.shadow            -- innerPanel at 0.85
local MAX_TEXT = 1100           -- a longer line is cut ("...")
local MIN_WIDTH = 120
local GUESS_WIDTH = 400         -- a width that cannot be read (a secret text)
local function PreviewText()
	return Tr("Notices show here. Drag to move.")
end

local function MomentSub(sub)
	if type(sub) == "table" and type(sub.key) == "string" then
		return Tr(sub.key):format(unpack(sub.args or {}))
	end
	return type(sub) == "string" and Tr(sub) or nil
end
-- (2.1.54) the one reading of a moment's second line: the Level Up Card's quests line too (Tweaks' Level.Sub hands
-- it a key and its numbers since the languages)
MelloUI.MomentSub = MomentSub

local function MomentText(source, args)
	local translated = Tr(source)
	if args and #args > 0 then
		local ok, formatted = pcall(string.format, translated, unpack(args))
		if ok then
			return formatted
		end
	end
	return translated
end

-- (1.2.0) a held line's badge and loading bar (AnnounceWait's opts; the user
-- picked look B, 2026-10-21): the caller's picture in the gold ring
-- (W.RoundIcon's plain look) left of the text, a slim track under the text
-- (W.Panel's track, as the swing bars': the Bar Texture's fill in the
-- palette's gold, soft ends) and the share done right of the track, the band
-- behind them all. Made with the first such line, hidden for any other.
local Loader = { RING = 34, RING_GAP = 8,   -- the ring's size, the ring to the text
	BAR_GAP = 6, BAR_H = 4,                -- the text's foot to the track, the track's height
	PCT_SIZE = 14, PCT_GAP = 8,            -- the share's size, the track to the share
	TRACK_ALPHA = 0.85, MIN_TRACK = 40,
	PAD_Y = PAD_Y - 2,                     -- the band's full part above and below them
	OWNER = "Notice bar",                  -- (its Bar Texture listeners: not the notice's own 'setting')
	PCT = {} }                             -- [n] = "n%", made once each
local HELD = {}   -- a held line with no badge or bar
-- (1.2.0, animations round 3; the user 2026-10-22, "yes to all" to BuildData/output/animation_previews/more_anims.html:
-- Level Up's notice) a moment's line: the text in gold, a gold rule under it drawn out from its middle (RULE seconds,
-- outCubic; at once under Reduce Motion) RULE_K of the text's width, its second line under the rule at SUB_SIZE in
-- the body text's colour, the band behind them all. Made with the first such line, hidden for any other
local Moment = { GAP = 5, RULE_H = 2, RULE_K = 0.8, RULE = 0.4, RULE_ALPHA = 0.85, SUB_SIZE = 15, SUB_GAP = 5,
	full = 1, line = {} }   -- (line: the one moment asked for, reused)
-- the text's palette colour and Core's UI sound, per kind. Only the two
-- brightest text colours: over snow or sand, under the shade, trim and
-- mutedText read at about 1.4 : 1, so learn and fail take the body text's
-- colour and are told apart by their sounds
local COLOUR = { track = "selectedTrim", arrive = "selectedTrim", learn = "text", fail = "text",
	info = "text", silent = "text", moment = "selectedTrim" }
local SOUND = { track = "notice_track", arrive = "notice_arrive", learn = "notice_learn", fail = "notice_fail",
	info = "notice_learn", moment = "notice_learn" }

local DEFAULTS = { noticeOnScreen = true, noticeToChat = false, noticeOutline = false, noticeSounds = true,
	textShade = true }

-- a setting of the notice (Tweaks' db, as MelloUI:Notice reads Chat Notices)
local function Setting(key)
	local db = MelloUI.db
	local modules = db and db.modules
	local tweaks = type(modules) == "table" and modules.Tweaks or nil
	local v
	if type(tweaks) == "table" then
		v = tweaks[key]
	end
	if v == nil then
		return DEFAULTS[key]
	end
	return v and true or false
end

-- shown on the screen at all (on, and not sent to the chat)
local function OnScreen()
	return Setting("noticeOnScreen") and not Setting("noticeToChat")
end

-- the sample line wanted: Edit Layout shows (Core's read) and the notice is
-- shown on the screen
local function WantPreview()
	return MelloUI:EditingLayout() and OnScreen()
end

local frame, text, font   -- made with the first notice (frame.shade: its band)
-- (wait: the text of a line held by AnnounceWait while it is shown, else nil;
-- bar: true while that line shows its loading bar)
local state = { holds = 0, kind = "info", preview = false, entry = nil, wait = nil, bar = false,
	message = nil, moment = false, waitSource = nil, waitOpts = nil }

-- where it stands with no place saved: top centre, under the Route arrow -- of the game's screen (2.1.53, the rule
-- of MelloUI:PlayPoint: Offhand's main screen, never the gap between two screens)
local function Home(f)
	MelloUI:PlayPoint(f, "TOP", "TOP", 0, -180)
end

-- the saved place (kept on the screen), else the default; left alone while
-- it is being dragged
local function Place()
	local entry = state.entry
	if entry and entry.moving then
		return
	end
	if not MelloUI:RestorePosition(KEY, frame) then
		Home(frame)
		MelloUI:FitOnScreen(frame)
	end
end

-- the text's colour (its kind's) and its shadow, from the palette as it is
-- now
local function Paint()
	if not text then
		return
	end
	local r, g, b = GameLook.RoleColour(COLOUR[state.kind] == "selectedTrim" and "gold" or "text")
	text:SetTextColor(r, g, b, 1)
	GameLook.Shadow(text, SHADOW_ALPHA)
	if Loader.fill then
		Loader.fill:SetStatusBarColor(GameLook.RoleColour("gold"))
		r, g, b = GameLook.RoleColour("text")
		Loader.pct:SetTextColor(r, g, b, 1)
		GameLook.Shadow(Loader.pct, SHADOW_ALPHA)
	end
	if Moment.sub then
		r, g, b = GameLook.RoleColour("text")
		Moment.sub:SetTextColor(r, g, b, 1)
		GameLook.Shadow(Moment.sub, SHADOW_ALPHA)
	end
end

-- the font: the interface face at SIZE (the share's at its own), outlined
-- only with Outlined Text
local function Style()
	if text and font and MelloUI.StyleFont then
		local outline = GameLook.Outline(Setting("noticeOutline"))
		MelloUI:StyleFont(text, "fontText", font, SIZE, "", outline)
		if Loader.pct then
			MelloUI:StyleFont(Loader.pct, "fontText", font, Loader.PCT_SIZE, "", outline)
		end
		if Moment.sub then
			MelloUI:StyleFont(Moment.sub, "fontText", font, Moment.SUB_SIZE, "", outline)
		end
	end
end

-- the badge, the track and the share, on a group the band lies behind
function Loader.Make()
	if Loader.group then
		return
	end
	local W = MelloUI.Widgets
	local group = CreateFrame("Frame", nil, frame)
	group:SetPoint("CENTER")
	group:SetSize(1, 1)
	group:Hide()
	local badge = W.RoundIcon(group, Loader.RING)
	badge:EnableMouse(false)   -- (a picture in a rim)
	badge:SetPoint("LEFT", group, "LEFT", 0, 0)
	local track = CreateFrame("Frame", nil, group)
	W.Panel(track, { on = true, alpha = Loader.TRACK_ALPHA })
	track:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -Loader.BAR_GAP)
	track:SetHeight(Loader.BAR_H)
	local fill = CreateFrame("StatusBar", nil, track)
	fill:SetPoint("TOPLEFT", track, "TOPLEFT", 1, -1)
	fill:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", -1, 1)
	fill:SetStatusBarTexture(W.BarFill())
	W.SoftEnds(fill)   -- (every bar's ends soft: the user, 2026-10-16)
	fill:SetMinMaxValues(0, 1)
	fill:SetValue(0)
	local pct = group:CreateFontString(nil, "OVERLAY")
	if font then
		pct:SetFontObject(font)
	end
	pct:SetShadowOffset(TEXT.shadowX, TEXT.shadowY)
	pct:SetPoint("RIGHT", text, "BOTTOMRIGHT", 0, -(Loader.BAR_GAP + Loader.BAR_H / 2))
	Loader.group, Loader.badge, Loader.track, Loader.fill, Loader.pct = group, badge, track, fill, pct
	Loader.shown = -1
	-- a Bar Texture chosen or switched: the fill dressed again (and painted:
	-- a new texture comes white)
	W.OnBarTexture(nil, function()
		fill:SetStatusBarTexture(W.BarFill())
		Paint()
	end, Loader.OWNER)
	Style()
	Paint()
end

-- the share done: the fill, and its number when that changed
function Loader.Set(share)
	share = Num(share) or 0
	share = share < 0 and 0 or share > 1 and 1 or share
	Loader.fill:SetValue(share)
	local n = math.floor(share * 100 + 0.5)
	if n ~= Loader.shown then
		Loader.shown = n
		local s = Loader.PCT[n]
		if not s then
			s = n .. "%"
			Loader.PCT[n] = s
		end
		Loader.pct:SetText(s)
	end
end

-- the line's layout: a held one with its badge and bar when it asked for
-- them, any other the text alone. The sizes follow in Measure (Loader.Fit).
function Loader.Lay(held)
	local on = held ~= nil and held.share ~= nil
	state.bar = on
	text:ClearAllPoints()
	if not on then
		if Loader.group then
			Loader.group:Hide()
		end
		text:SetPoint("CENTER")
		frame.shade:Anchor(text, PAD_X, PAD_Y)
		return
	end
	Loader.Make()
	local icon = held.icon
	Loader.badge:SetShown(icon ~= nil)
	if icon ~= nil then
		Loader.badge:SetIcon(icon)
	end
	Loader.group:Show()
	frame.shade:Anchor(Loader.group, PAD_X, Loader.PAD_Y)
	Loader.Set(held.share)
end

-- the group round the badge, the text (`w` wide) and the bar: the text right
-- of the ring, the column of text and track centred on it, the track short
-- of the text's end by the widest share; -> the group's width
function Loader.Fit(w)
	local pct = Loader.pct
	local shown = pct:GetText()
	pct:SetText("100%")
	local pw = Num(Call(pct, "GetUnboundedStringWidth")) or Num(Call(pct, "GetStringWidth")) or 0
	pct:SetText(shown)
	local th = Num(Call(text, "GetStringHeight")) or SIZE
	local ring = Loader.badge:IsShown() and Loader.RING + Loader.RING_GAP or 0
	local col = th + Loader.BAR_GAP + Loader.BAR_H
	local h = math.max(ring > 0 and Loader.RING or 0, col)
	Loader.group:SetSize(ring + w, h)
	text:ClearAllPoints()
	text:SetPoint("TOPLEFT", Loader.group, "TOPLEFT", ring, -(h - col) / 2)
	local tw = w - pw - Loader.PCT_GAP
	Loader.track:SetWidth(tw > Loader.MIN_TRACK and tw or Loader.MIN_TRACK)
	return ring + w
end

-- a moment's pieces: the rule (the palette's gold, W.Solid: painted again with the palette) and the second line, on a
-- group the band lies behind
function Moment.Make()
	if Moment.group then
		return
	end
	local group = CreateFrame("Frame", nil, frame)
	group:SetPoint("CENTER")
	group:SetSize(1, 1)
	group:Hide()
	local rule = MelloUI.Widgets.Solid(group, "OVERLAY", "selectedTrim", Moment.RULE_ALPHA)
	rule:SetHeight(Moment.RULE_H)
	local sub = group:CreateFontString(nil, "OVERLAY")
	if font then
		sub:SetFontObject(font)
	end
	sub:SetJustifyH("CENTER")
	sub:SetWordWrap(false)
	sub:SetShadowOffset(TEXT.shadowX, TEXT.shadowY)
	Moment.group, Moment.rule, Moment.sub = group, rule, sub
	Style()
	Paint()
end

-- the line's layout: a moment's when it asked for one (after Loader.Lay, which lays any other); its sizes in Measure
-- (Moment.Fit)
function Moment.Lay(m)
	state.moment = m ~= nil
	if not m then
		if Moment.group then
			Moment.group:Hide()
		end
		return
	end
	Moment.Make()
	Moment.sub:SetText(m.sub or "")
	Moment.sub:SetShown(m.sub ~= nil)
	Moment.group:Show()
	frame.shade:Anchor(Moment.group, PAD_X, PAD_Y)
end

-- the group round the text (`w` wide), the rule and the second line, centred on each other; -> the group's width
function Moment.Fit(w)
	local sub = Moment.sub
	local th = Num(Call(text, "GetStringHeight")) or SIZE
	local sw, sh = 0, 0
	if sub:IsShown() then
		sw = Num(Call(sub, "GetUnboundedStringWidth")) or Num(Call(sub, "GetStringWidth")) or 0
		sh = (Num(Call(sub, "GetStringHeight")) or Moment.SUB_SIZE) + Moment.SUB_GAP
	end
	local gw = math.max(w, sw)
	Moment.group:SetSize(gw, th + Moment.GAP + Moment.RULE_H + sh)
	text:ClearAllPoints()
	text:SetPoint("TOP", Moment.group, "TOP", 0, 0)
	Moment.rule:ClearAllPoints()
	Moment.rule:SetPoint("TOP", text, "BOTTOM", 0, -Moment.GAP)
	sub:ClearAllPoints()
	sub:SetPoint("TOP", Moment.rule, "BOTTOM", 0, -Moment.SUB_GAP)
	Moment.full = math.max(1, w * Moment.RULE_K)
	return gw
end

-- the rule drawn out from its middle
function Moment.Step(_, share)
	Moment.rule:SetWidth(math.max(1, Moment.full * share))
end

-- (2.1.117) a look's own dress of a moment's line: a provider, as Quest Moments' Q.dress is. MelloUI_Oldschool's
-- Modules/MomentLinePainted.lua sets it (Oldschool's banner); none set, or not on: the line as this file draws it.
--   MelloUI.NoticeDress = { On(m) -> bool       asked at each moment's line (m: Moment.line -- kind, "level" |
--                                               "standing" | nil (AnnounceMoment's); value, the level or the
--                                               faction's name; text, the line; sub, its second line or nil)
--                           Show(host, m) -> w  its pieces on the notice's frame (`host`: they follow its place, its
--                                               hold and its fade), laid and played; the width it takes (the grab)
--                           Hide() }            its pieces put away (any other line)
-- Dressed, the line's own text, rule, second line and band stand down; the frame, its place, mover, hold, fade and
-- sound stay the notice's.
function Moment.Dress(m)
	local d = rawget(MelloUI, "NoticeDress")
	local use = m ~= nil and type(d) == "table" and d.On(m) == true
	local was = Moment.dressed
	if was and (not use or was ~= d) then
		was.Hide()
	end
	Moment.dressed, Moment.dressW = use and d or nil, nil
	text:SetAlpha(use and 0 or 1)
	frame.shade:SetShown(not use)
	if use then
		Moment.group:Hide()
		Moment.dressW = Num(d.Show(frame, m))
	end
end

-- the frame as wide as its text and shade (the mover's grab, the keep-on-
-- screen); the shade follows the text by its anchors, needing none of this
-- (a held line's badge and bar: their group, Loader.Fit)
local function Measure()
	if not text then
		return
	end
	text:SetWidth(0)
	local w = Num(Call(text, "GetUnboundedStringWidth")) or Num(Call(text, "GetStringWidth"))
	if w and w > MAX_TEXT then
		text:SetWidth(MAX_TEXT)
		w = MAX_TEXT
	end
	w = w or GUESS_WIDTH
	if Moment.dressed then
		-- (2.1.117) a dressed moment: the dress's own width
		w = Moment.dressW or w
		frame:SetWidth(w > MIN_WIDTH and w or MIN_WIDTH)
		return
	end
	if state.bar then
		w = Loader.Fit(w)
	elseif state.moment then
		w = Moment.Fit(w)
	end
	w = w + 2 * (PAD_X + FEATHER)
	frame:SetWidth(w > MIN_WIDTH and w or MIN_WIDTH)
end

local function Restyle()
	Style()
	Measure()
end

local function Build()
	if frame then
		return frame
	end
	frame = CreateFrame("Frame", "MelloUINotice", UIParent)
	frame:SetSize(MIN_WIDTH, HEIGHT)
	frame:SetFrameStrata("TOOLTIP")   -- (over every window: the top)
	frame:SetClampedToScreen(true)
	frame:Hide()
	text = frame:CreateFontString(nil, "OVERLAY")
	frame.text = text
	font = _G.GameFont_Gigantic or _G.NumberFont_Outline_Huge or _G.GameFontNormalHuge3 or _G.GameFontNormalHuge
	if font then
		text:SetFontObject(font)
	end
	text:SetPoint("CENTER")
	text:SetJustifyH("CENTER")
	text:SetWordWrap(false)
	text:SetShadowOffset(TEXT.shadowX, TEXT.shadowY)
	frame.shade = MelloUI.Shade:Band(frame, TEXT)
	frame.shade:Anchor(text, PAD_X, PAD_Y)
	Home(frame)
	-- styled and painted now (again at 'palette' and 'fonts', below)
	Restyle()
	Paint()
	MelloUI:On("palette", Paint, OWNER)
	MelloUI:On("fonts", Measure, OWNER)
	-- one mover entry: moved in Edit Layout, its place in the store, put back
	-- on each show (it sets no script of its own); "All options >" opens the
	-- page of the notice's settings (Tweaks')
	state.entry = MelloUI:RegisterMover(frame, frame, { key = KEY, anchor = "TOP", default = Home,
		min = 0.5, max = 2, base = 1, label = "Centre notices", page = "Tweaks", category = "text" })
	return frame
end

-- a line on the frame, at full, in its kind's colour (a held one's place
-- taken: AnnounceWait marks its own after this; `held`, its opts, lays it out
-- as one; `moment` as a moment's line, its rule drawn out)
local function Put(msg, kind, held, moment)
	Build()
	text:SetText(msg)
	state.kind, state.wait = kind, nil
	state.message, state.moment, state.momentSub, state.messageArgs = nil, false, nil, nil
	state.waitSource, state.waitOpts = nil, nil
	Loader.Lay(held)
	Moment.Lay(moment)
	Moment.Dress(moment)
	Paint()
	Measure()
	if moment and not Moment.dressed then
		Moment.Step(nil, 0)
		Anim:Drive(Moment, Moment.Step, Moment.RULE, "outCubic")
	end
	Anim:Stop(frame, "alpha")   -- one fading out comes back
	frame:SetAlpha(1)
	Place()
	frame:Show()
end

-- the end of a hold: the last one fades what is shown then (while Edit
-- Layout shows the sample line comes back instead, to drag)
local function Fade()
	state.holds = state.holds - 1
	if state.holds > 0 or state.wait or not (frame and frame:IsShown()) then
		return   -- (a held line stays until its AnnounceDone)
	end
	-- asked again here: Edit Layout may have come or gone during the hold
	state.preview = WantPreview()
	if state.preview then
		Put(PreviewText(), "info")
		return
	end
	state.message, state.moment, state.momentSub, state.messageArgs = nil, false, nil, nil
	Anim:FadeOut(frame, FADE, "linear")
end

local function HideNow()
	state.wait = nil
	state.message, state.moment, state.momentSub, state.messageArgs = nil, false, nil, nil
	state.waitSource, state.waitOpts = nil, nil
	if frame then
		Anim:Stop(frame, "alpha")
		frame:Hide()
		frame:SetAlpha(1)
	end
end

-- the sample line while Edit Layout shows, so its plate can be dragged
local function Preview()
	local on = WantPreview()
	if on == state.preview then
		return
	end
	state.preview = on
	if on then
		Put(PreviewText(), "info")
	elseif frame and frame:IsShown() and state.holds <= 0 and not state.wait then
		Anim:FadeOut(frame, FADE, "linear")
	end
	-- (1.2.4) under Edit Layout's dock, its Elements list and its box while it shows (FULLSCREEN_DIALOG): its sample
	-- sits where they open; over every window again after
	if frame then
		frame:SetFrameStrata(on and "FULLSCREEN" or "TOOLTIP")
	end
end
MelloUI:On("language", function()
	if state.waitSource and frame and frame:IsShown() then
		local source, opts, kind = state.waitSource, state.waitOpts, state.kind
		local translated = Tr(source)
		Put(translated, kind, opts or HELD)
		state.wait = translated
		state.waitSource, state.waitOpts = source, opts
	elseif state.message and frame and frame:IsShown() then
		local source, moment, sub, kind, args = state.message, state.moment, state.momentSub, state.kind, state.messageArgs
		local translated = moment and MomentText(source, args) or Tr(source)
		if moment then
			Moment.line.sub, Moment.line.text = MomentSub(sub), translated
			Put(translated, "moment", nil, Moment.line)
			state.message, state.moment, state.momentSub, state.messageArgs = source, true, sub, args
		else
			Put(translated, kind)
			state.message = source
		end
	elseif state.preview and frame and frame:IsShown() then
		Put(PreviewText(), "info")
	end
end, OWNER)

function MelloUI:Announce(msg, kind, mute)
	-- a secret text (a name the game protects) is asked about first: even
	-- comparing it with nil is refused; SetText and the chat take it as it is
	local secret = Secret(msg)
	local source = msg
	if (not secret and msg == nil) or not Setting("noticeOnScreen") then
		return
	end
	if not secret and type(msg) ~= "string" then
		msg = tostring(msg)
	elseif not secret then
		msg = Tr(msg)
	end
	if not COLOUR[kind] then
		kind = "info"
	end
	if Setting("noticeToChat") then
		self:Print(msg)   -- (not Notice: Chat Notices never mutes a line sent here)
	else
		Put(msg, kind)
		state.message, state.moment, state.momentSub, state.messageArgs = type(source) == "string" and source or nil, false, nil, nil
		state.holds = state.holds + 1
		C_Timer.After(HOLD, Fade)
	end
	local sound = SOUND[kind]
	if sound and not mute and Setting("noticeSounds") then
		self:PlayUISound(sound)
	end
end

-- A change a /reload finishes (see the top): its line once a session
local reloadAsked = {}   -- [text] = true once said
function MelloUI:AskReload(msg)
	if type(msg) ~= "string" or Secret(msg) or reloadAsked[msg] then
		return
	end
	reloadAsked[msg] = true
	self:Announce(msg, "info")
	if not Setting("noticeToChat") then
		self:Print(Tr(msg))
	end
end

-- A moment's line (see the top): held and faded as Announce's, info's sound
function MelloUI:AnnounceMoment(msg, sub, ...)
	if type(msg) ~= "string" or Secret(msg) or msg == "" or not Setting("noticeOnScreen") then
		return
	end
	local source = msg
	local args = { ... }
	msg = MomentText(msg, args)
	if type(sub) == "string" and (Secret(sub) or sub == "") then
		sub = nil
	end
	local translatedSub = MomentSub(sub)
	if Setting("noticeToChat") then
		self:Print(translatedSub and (msg .. " \194\183 " .. translatedSub) or msg)
	else
		local line = Moment.line
		line.sub, line.text, line.kind, line.value = translatedSub, msg, Moment.kind, Moment.value
		Put(msg, "moment", nil, line)
		state.message, state.moment, state.momentSub, state.messageArgs = source, true, sub, args
		state.holds = state.holds + 1
		C_Timer.After(HOLD, Fade)
	end
	if Setting("noticeSounds") then
		self:PlayUISound(SOUND.moment)
	end
end

-- (2.1.117) a moment's line that says what it is -- kind "level" (value: the level) or "standing" (value: the
-- faction's name) -- so a look may dress it as its own (Moment.Dress, MelloUI.NoticeDress); shown, held, faded and
-- sent to the chat as AnnounceMoment's
function MelloUI:AnnounceMomentOf(kind, value, msg, sub, ...)
	Moment.kind = type(kind) == "string" and kind or nil
	Moment.value = not Secret(value) and value or nil
	self:AnnounceMoment(msg, sub, ...)
	Moment.kind, Moment.value = nil, nil
end

-- A line held while its caller waits (see the top): no hold timer, no
-- sound; the chat gets it once when notices go there
function MelloUI:AnnounceWait(msg, kind, opts)
	if type(msg) ~= "string" or Secret(msg) or msg == "" or not Setting("noticeOnScreen") then
		return
	end
	local source = msg
	msg = Tr(msg)
	if Setting("noticeToChat") then
		self:Print(msg)
		return
	end
	Put(msg, COLOUR[kind] and kind or "info", type(opts) == "table" and opts or HELD)
	state.wait = msg
	state.message, state.moment, state.momentSub, state.messageArgs = nil, false, nil, nil
	state.waitSource, state.waitOpts = source, type(opts) == "table" and opts or HELD
end

-- The held line's bar, while that line is the one shown with its bar
function MelloUI:AnnounceProgress(msg, share)
	local wait = state.wait
	if wait == nil or not state.bar or type(msg) ~= "string" or Secret(msg) or wait ~= Tr(msg) then
		return
	end
	Loader.Set(share)
end

-- The wait is over: its line fades, as at a hold's end, while it is still
-- the one shown (another line or the sample in its place: left alone)
function MelloUI:AnnounceDone(msg)
	local wait = state.wait
	if wait == nil or type(msg) ~= "string" or Secret(msg) or wait ~= Tr(msg) then
		return
	end
	state.wait = nil
	state.waitSource, state.waitOpts = nil, nil
	if state.holds > 0 or not (frame and frame:IsShown()) then
		return
	end
	state.preview = WantPreview()
	if state.preview then
		Put(PreviewText(), "info")
		return
	end
	Anim:FadeOut(frame, FADE, "linear")
end

-- Whether MelloUI:Announce(text, kind, mute) would play a sound now: for a
-- caller with a click sound of its own, played only when the notice's is not
-- (one chime, not two; the Quest List's pins through Route)
function MelloUI:AnnounceSounds(kind, mute)
	return SOUND[COLOUR[kind] and kind or "info"] ~= nil and not mute and Setting("noticeOnScreen")
		and Setting("noticeSounds") or false
end

--------------------------------------------------------------------------------
-- Zone text (user, 2026-09-25: "that also needs to have the shading")
--
-- The game's zone change text takes the notice's look, so the two big texts
-- in the middle of the screen always look alike. Its four lines: the zone's
-- name (ZoneTextString), the PvP line under it (PVPInfoTextString), the
-- subzone's name (SubZoneTextString) and the PvP line under that
-- (PVPArenaTextString). Each line gets:
--   * the notice's soft band behind it (MelloUI.Shade: its colour, strength,
--     soft ends and side padding), one per line. A band lies on a frame of
--     ours made a child of the line's zone frame, so it takes the game's own
--     fade (FadingFrame's alpha) and hides with it; that frame draws in the
--     BACKGROUND strata, under both zone frames, so no band covers the other
--     frame's lines. It is anchored to its line (anchors only, no size read),
--     and while the look is on each line is as wide as its text (width 0:
--     the game's lines are 512 wide), so the band follows the text with no
--     code. A band shows only while its line has text. Its padding above and
--     below is about 0.4 of the line's text size: where two lines' bands
--     meet, their soft edges add up to about the strength of one, so the
--     stack reads as one shade.
--   * no outline unless the notice's Outlined Text is on (noticeOutline),
--     through MelloUI:StyleFont from the line's own font object: the game's
--     face and size, Font Style applying as it does to that object. The
--     shared font objects (ZoneTextFont, SubZoneTextFont, PVPInfoTextFont)
--     are never changed.
--   * the notice's soft text shadow.
--   * (1.2.0, animations round 4; the user 2026-10-22, "all of them" to
--     BuildData/output/animation_previews/round4_anims.html) a gold rule
--     under the lowest line with text, drawn out from its middle as the zone
--     text comes in (Rule.TIME; Reduce Motion: at once), as the moment
--     notices have (AnnounceMoment): a bar of ours in the palette's gold on
--     that line's holder (it fades with that zone frame), laid by anchors and
--     filled from its middle, so no size is read.
-- The game keeps its colours (they tell friendly, hostile, contested,
-- sanctuary), its places, its sizes and its fading.
--
-- (2.1.117) A look's own dress of the big texts, a provider as the moment's
-- line has (MelloUI.NoticeDress): Oldschool's take 4 of the zone text
-- (MelloUI_Oldschool/Modules/CentreTextBook.lua). While it is on, the band
-- and the gold rule stand down on every line it dresses -- the zone text's
-- and the centre texts' alike (Core/CentreText.lua) -- and it lays the
-- text's face and shadow, and marks of its own beside a line (the PvP
-- lines' flourishes). None set, or not on: the look below.
--   MelloUI.CentreDress = {
--     On() -> bool                  asked at each styling
--     Text(rec, fs, kind) -> bool   the text's face, flags and shadow; kind
--                                   "zone" | "pvp" | "subzone" (the zone
--                                   lines: rec.size their font object's size)
--                                   or "error" | "raid" (the centre texts);
--                                   rec.object the font object the game gave
--                                   it. false: not dressed (the look below)
--     Marks(line, shown)            a zone line's marks shown or hidden
--                                   (line.fs, line.holder, line.kind)
--     Ink(line)                     (optional) a dressed zone line's own
--                                   colour, laid after the game's (its
--                                   handler has run) and as the dress goes
--                                   on; never the game's read back }
-- MelloUI.CentreLook.Again() styles every made text again (a dress's switch
-- or its faces changed).
--
-- Setting: Tweaks textShade, Text Shade (on), read when used like
-- the notice's: the soft band, shadow and rule under an undressed line. Off,
-- and no look's dress on, is the game's own look: the bands hidden, each line
-- back on its font object, with its colour, shadow and width. (2.1.117, the
-- user's game: "Not Working, i only see the Default one") a look's dress is
-- the look's own (its switch the look's), so it stands in with Text Shade off
-- too: Look.Wanted().
--
-- Hooks only, never a script set on the game's frames: OnShow of
-- ZoneTextFrame and SubZoneTextFrame (the first show builds the bands), the
-- zone frame's OnEvent after the game's own handler (the lines' texts are
-- final then) and ZoneText_Clear. Nothing is made before the first zone text
-- shows (2 frames and 12 textures then), and nothing runs per frame.
-- The game shows the zone text at every login (its ZONE_CHANGED_NEW_AREA
-- then), so that first show, and the build, come with the login: once a
-- session, 2 frames, 4 bands of 3 textures, 4 font entries and one
-- 'palette' listener. This is the HUD's own text, and the HUD is dressed at
-- login (WINDOW-RULES 2f); left undressed there, the login's zone line would
-- show the game's heavy outline every time. No kit piece is made.
--------------------------------------------------------------------------------

local ZoneRefresh   -- the zone text's look again (its setting, the outline, a profile)

do
	local ZONE_OWNER = "Zone text"
	local ZONE_WIDTH = 512   -- the lines' width in the game's ZoneText.xml (1.60.1): given back with Off
	-- the lines, top to bottom: the string, its zone frame, the font object
	-- it inherits and that object's size in the game's fonts (GameFonts.xml);
	-- the band's padding above and below is Shade:LinePadY of that size (the
	-- stacked lines' rule, as the centre texts': 13, 9, 10, 9)
	local LINES = {
		{ name = "ZoneTextString", frame = "ZoneTextFrame", font = "ZoneTextFont", size = 32, kind = "zone" },
		{ name = "PVPInfoTextString", frame = "ZoneTextFrame", font = "PVPInfoTextFont", size = 22, kind = "pvp" },
		{ name = "SubZoneTextString", frame = "SubZoneTextFrame", font = "SubZoneTextFont", size = 26, kind = "subzone" },
		{ name = "PVPArenaTextString", frame = "SubZoneTextFrame", font = "PVPInfoTextFont", size = 22, kind = "pvp" },
	}
	for i = 1, #LINES do
		LINES[i].padY = math.floor(MelloUI.Shade:LinePadY(LINES[i].size) + 0.5)
	end
	local zoneFrame, subFrame = _G.ZoneTextFrame, _G.SubZoneTextFrame
	local built, styled = false, false
	local dressed = false   -- (2.1.117) a look's dress on the lines: no band, no rule
	-- the rule: a StatusBar of ours a holder (made with the bands), laid under its line from its left to its right end
	-- (anchors only, as the bands: no size read), its fill from the middle out (Center), K of it at full; GAP under
	-- the line, H tall; the one shown now
	local Rule = { K = 0.8, GAP = 6, H = 2, ALPHA = 0.85, TIME = 0.45, FILE = "Interface\\Buttons\\WHITE8X8", bars = {},
		on = nil }

	-- The look core, shared with the centre texts (Core/CentreText.lua: the
	-- error lines, raid warnings and boss emotes), so every big text in the
	-- middle of the screen takes the notice's look the same way. `rec` is
	-- the caller's own record of one text (a table it keeps), `fs` the text:
	-- a FontString, or the error frame itself (a MessageFrame takes the same
	-- font calls for all its lines). Nothing is written onto the game's
	-- objects; secret values are never compared or written back.
	--   Look.Keep(rec, fs, object)   what the game gave it, before the first
	--       change: its font object (`object` when none can be read), its
	--       shadow and the shadow's offset
	--   Look.On(rec, fs)   the notice's look: MelloUI:StyleFont from its own
	--       font object (the game's face and size, Font Style applying), no
	--       outline unless Outlined Text is on, the soft shadow
	--   Look.Off(rec, fs)  the game's own look again: back on its font object
	--       with its own colour kept, its shadow as it was
	--   Look.Shadow(fs)    the soft shadow's colour from the palette as it is
	--   Look.Setting(key)  a setting of the notice's (Tweaks' db, defaults
	--       when missing)
	--   (2.1.117) Look.On(rec, fs, kind) asks the look's dress first
	--       (MelloUI.CentreDress, above): dressed, rec.dressed is true and the
	--       caller's band stands down. Look.Again() styles every made text
	--       again (each user of the core adds its own to Look.again)
	local Look = { Setting = Setting, again = {} }
	MelloUI.CentreLook = Look

	-- the look's dress while it is on, else nil
	function Look.Dress()
		local d = rawget(MelloUI, "CentreDress")
		if type(d) == "table" and d.On() == true then
			return d
		end
		return nil
	end

	-- the texts styled at all: Text Shade on, or a look's dress on (Text Shade
	-- is the shade under an undressed text, never the look's own switch)
	function Look.Wanted()
		return Setting("textShade") and true or Look.Dress() ~= nil
	end

	function Look.Again()
		for _, again in pairs(Look.again) do
			again()
		end
	end

	-- the text back on its font object, its own colour kept across (the
	-- object's colour would replace the game's: a zone line's PvP status, a
	-- message's kind)
	local function OnObject(rec, fs)
		local r, g, b, a = Call(fs, "GetTextColor")
		r, g, b, a = Num(r), Num(g), Num(b), Num(a)
		if rec.object then
			fs:SetFontObject(rec.object)
		end
		if r and g and b then
			fs:SetTextColor(r, g, b, a or 1)
		end
	end

	-- the line has text; a secret one is asked about first (even comparing it
	-- is refused) and counts as text
	local function HasText(fs)
		local t = fs:GetText()
		if Secret(t) then
			return true
		end
		return t ~= nil and t ~= ""
	end

	-- each band shown while the look is on and its line has text
	local function Bands()
		for i = 1, #LINES do
			local line = LINES[i]
			local band = line.band
			if band then
				local want = styled and not line.dressed and Setting("textShade") and HasText(line.fs) or false
				if band:IsShown() ~= want then
					band:SetShown(want)
				end
			end
		end
	end

	-- (2.1.117) the dress's marks beside the lines: shown while dressed and the line has text (a dress no longer on
	-- takes its marks away)
	local function Marks()
		local d = rawget(MelloUI, "CentreDress")
		if not (type(d) == "table" and d.Marks) then
			return
		end
		for i = 1, #LINES do
			local line = LINES[i]
			if line.fs and line.holder then
				d.Marks(line, styled and line.dressed and HasText(line.fs) or false)
			end
		end
	end

	-- (2.1.117) the dress's own colours on its dressed lines, after the game's: its handler has laid them (the zone
	-- frame's OnEvent, after it) or the dress just went on. A line the dress has no ink for keeps the game's
	local function Inks()
		local d = rawget(MelloUI, "CentreDress")
		if not (type(d) == "table" and d.Ink) then
			return
		end
		for i = 1, #LINES do
			local line = LINES[i]
			if line.fs and line.dressed then
				d.Ink(line)
			end
		end
	end

	-- the soft shadow's colour, from the palette as it is now (a dressed
	-- text's shadow is its dress's: rec given, left alone)
	function Look.Shadow(fs, rec)
		if rec and rec.dressed then
			return
		end
		local s = MelloUI.Palette.innerPanel   -- look-ok: the zone text's shadow (a dressing of the game's text, Text Shade's own switch)
		fs:SetShadowColor(s[1], s[2], s[3], SHADOW_ALPHA)
	end

	local function ZonePaint()
		-- (the rule in the palette's gold, styled or not: it shows only while styled)
		local r, g, b = GameLook.RoleColour("gold")
		for _, bar in pairs(Rule.bars) do
			bar:SetStatusBarColor(r, g, b)
		end
		if not styled then
			return
		end
		for i = 1, #LINES do
			local fs = LINES[i].fs
			if fs then
				Look.Shadow(fs, LINES[i])
			end
		end
	end

	-- a frame of ours under the zone frame's lines, fading with it
	local function Holder(parent)
		local h = CreateFrame("Frame", nil, parent)
		h:SetAllPoints(parent)
		h:SetFrameStrata("BACKGROUND")
		return h
	end

	local function ZoneBuild()
		built = true
		local holders = {}
		for i = 1, #LINES do
			local line = LINES[i]
			local fs, parent = _G[line.name], _G[line.frame]
			if type(fs) == "table" and type(parent) == "table" and type(fs.SetWidth) == "function" then
				local holder = holders[parent]
				if not holder then
					holder = Holder(parent)
					holders[parent] = holder
				end
				line.fs, line.holder = fs, holder
				line.band = MelloUI.Shade:Band(holder, TEXT)   -- look-ok: the zone text's band (Text Shade's own switch)
				line.band:Anchor(fs, PAD_X, line.padY)
				line.band:SetShown(false)
				if not Rule.bars[holder] then
					local bar = CreateFrame("StatusBar", nil, holder)
					bar:SetStatusBarTexture(Rule.FILE)
					local style = _G.Enum and _G.Enum.StatusBarFillStyle
					if style and style.Center and bar.SetFillStyle then
						pcall(bar.SetFillStyle, bar, style.Center)
					end
					bar:SetMinMaxValues(0, 1)
					bar:SetValue(0)
					bar:SetHeight(Rule.H)
					bar:SetAlpha(Rule.ALPHA)
					bar:Hide()
					Rule.bars[holder] = bar
				end
			end
		end
		MelloUI:On("palette", ZonePaint, ZONE_OWNER)
		ZonePaint()
	end

	-- what the game gave a text, kept before it is first changed: its font
	-- object and its shadow (read secret-safe; a shadow that cannot be read
	-- is left to the font object). No size is read (a zone line's width is
	-- the XML's, ZONE_WIDTH)
	function Look.Keep(rec, fs, object)
		if rec.object ~= nil then
			return
		end
		local own = Call(fs, "GetFontObject")
		if type(own) == "table" then
			object = own
		end
		rec.object = type(object) == "table" and object or false
		local r, g, b, a = Call(fs, "GetShadowColor")
		r, g, b, a = Num(r), Num(g), Num(b), Num(a)
		if r and g and b then
			rec.shadow = { r, g, b, a or 1 }
		end
		local x, y = Call(fs, "GetShadowOffset")
		rec.sx, rec.sy = Num(x), Num(y)
	end

	-- the notice's look on a text (again: the outline may have changed); a
	-- look's dress first (kind: what the text is, for the dress)
	function Look.On(rec, fs, kind)
		local d = Look.Dress()
		if d and d.Text(rec, fs, kind) == true then
			rec.dressed = true
			return
		end
		if not Setting("textShade") then
			-- (styled for a dress that did not take this text: the game's own)
			Look.Off(rec, fs)
			return
		end
		if rec.dressed then
			-- (the dress went: its face off the text first)
			rec.dressed = false
			OnObject(rec, fs)
		end
		if rec.object and MelloUI.StyleFont then
			MelloUI:StyleFont(fs, nil, rec.object, nil, nil, Setting("noticeOutline"))
		end
		fs:SetShadowOffset(TEXT.shadowX, TEXT.shadowY)
		Look.Shadow(fs)
	end

	-- the game's own look again (a text never styled is left as it is)
	function Look.Off(rec, fs)
		if rec.object == nil then
			return
		end
		if MelloUI.StyleFont then
			MelloUI:StyleFont(fs)   -- out of Font Style's list
		end
		rec.dressed = false
		-- back on its font object, its own colour kept across
		OnObject(rec, fs)
		local sh = rec.shadow
		if sh then
			fs:SetShadowColor(sh[1], sh[2], sh[3], sh[4])
		end
		if rec.sx and rec.sy then
			fs:SetShadowOffset(rec.sx, rec.sy)
		end
	end

	function Rule.Step(_, share)
		if Rule.on then
			Rule.on:SetValue(Rule.K * share)
		end
	end

	-- the rule under the lowest line with text while the look is on (play: drawn out again), else away
	function Rule.Lay(play)
		local low
		if styled and not dressed and Setting("textShade") then
			for i = #LINES, 1, -1 do
				local line = LINES[i]
				if line.fs and line.holder and HasText(line.fs) then
					low = line
					break
				end
			end
		end
		for _, bar in pairs(Rule.bars) do
			bar:Hide()
		end
		Rule.on = low and Rule.bars[low.holder] or nil
		local bar = Rule.on
		if not bar then
			Anim:Stop(Rule, "drive")
			return
		end
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", low.fs, "BOTTOMLEFT", 0, -Rule.GAP)
		bar:SetPoint("TOPRIGHT", low.fs, "BOTTOMRIGHT", 0, -Rule.GAP)
		bar:Show()
		if play then
			Rule.Step(nil, 0)
			Anim:Drive(Rule, Rule.Step, Rule.TIME, "outCubic")
		elseif not Anim:IsRunning(Rule, "drive") then
			Rule.Step(nil, 1)
		end
	end

	-- the notice's look on every line (again: the outline may have changed)
	local function ZoneOn()
		for i = 1, #LINES do
			local line = LINES[i]
			local fs = line.fs
			if fs then
				Look.Keep(line, fs, _G[line.font])
				fs:SetWidth(0)
				Look.On(line, fs, line.kind)
			end
		end
		styled = true
		dressed = LINES[1].dressed == true
		Inks()
		Bands()
		Marks()
		Rule.Lay(false)
	end

	-- the game's own look again
	local function ZoneOff()
		styled = false
		for i = 1, #LINES do
			local line = LINES[i]
			local fs = line.fs
			if fs and line.object ~= nil then
				Look.Off(line, fs)
				fs:SetWidth(ZONE_WIDTH)
			end
		end
		dressed = false
		Bands()
		Marks()
		Rule.Lay(false)
	end

	-- the look as the setting wants it; again = style it again while on
	local function Sync(again)
		if Look.Wanted() then
			if not built then
				ZoneBuild()
			end
			if again or not styled then
				ZoneOn()
			else
				Bands()
				Marks()
			end
		elseif styled then
			ZoneOff()
		end
	end

	-- a zone frame shown (FadingFrame_Show): the first one builds
	local function OnZoneShow()
		if MelloUI.initialized then
			Sync(false)
			Rule.Lay(true)
		end
	end

	-- the lines' texts changed (the game's handler has run, or cleared them): the rule drawn out again
	local function OnZoneTexts()
		if styled then
			Inks()
			Bands()
			Marks()
			Rule.Lay(true)
		end
	end
	MelloUI.ZoneRule = Rule   -- (the tests')
	MelloUI.ZoneLines = LINES   -- (2.1.117: the tests', the dress's)

	local hooked = type(zoneFrame) == "table" and type(zoneFrame.HookScript) == "function"
		and type(subFrame) == "table" and type(subFrame.HookScript) == "function"
	if hooked then
		local shown = Perf.Shared("OnShow on the zone text frames", OnZoneShow, "script")
		Perf.HookScript(zoneFrame, "OnShow", shown)
		Perf.HookScript(subFrame, "OnShow", shown)
		Perf.HookScript(zoneFrame, "OnEvent", OnZoneTexts)
		if type(_G.ZoneText_Clear) == "function" then
			Perf.hooksecurefunc("ZoneText_Clear", OnZoneTexts)
		end
	end

	-- asked: the setting or the outline flipped (user), or a profile loaded
	-- (restart). Not made yet, it waits for the next zone text, unless the
	-- user switched it on while one shows
	function ZoneRefresh(user)
		if not built and not (user and hooked and MelloUI.initialized and (zoneFrame:IsShown() or subFrame:IsShown())) then
			return
		end
		Sync(true)
	end
	Look.again.zone = function()
		ZoneRefresh(false)
	end
end

-- what changed: its own settings (and the zone text's: its switch, the
-- outline both share)
MelloUI:On("setting", function(module, key)
	if module == "Tweaks" then
		if key == "noticeOutline" then
			if frame then
				Restyle()
			end
			ZoneRefresh(true)
		elseif key == "textShade" then
			ZoneRefresh(true)
		elseif key == "noticeOnScreen" or key == "noticeToChat" then
			if not OnScreen() then
				HideNow()
			end
			Preview()
		end
	end
end, OWNER)
-- Edit Layout shown, paused or closed: the sample line with it (made then,
-- at a player's open of it, when the notice was not yet)
MelloUI:On("editlayout", Preview, OWNER)
-- a profile load, or the settings arriving late at login (Core restarts the
-- modules then): any of it may have changed at once. A notice not made yet
-- stays unmade -- nothing is built at login. The zone text's look follows
-- too, once it was made.
MelloUI:On("restart", function()
	ZoneRefresh(false)
	if not frame then
		return
	end
	Restyle()
	if not OnScreen() then
		HideNow()
	end
	Preview()
end, OWNER)
